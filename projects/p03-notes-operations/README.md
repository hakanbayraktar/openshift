# P03 — Proje: Notlar Uygulamasını İşletmek (İzleme, Alarm, Yedek ve Geri Yükleme)

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `python3`; kullanıcı iş yükü izleme (A11), P02'de çalışan notlar uygulaması | 443 (Route, edge TLS) |

## Amaç

Uygulama P02 ile otomatik dağıtılıyor. Bu projede onu **işletirsiniz**: Çalıştığını ölçer, bozulunca haber alır, veriyi yedekler ve bir kazadan sonra geri getirirsiniz.

- `notes-api`'nin `/metrics` uç noktasını Prometheus'a taratırsınız (ServiceMonitor).
- Uygulama ve yedek için dört alarm kuralı yazarsınız (PrometheusRule).
- Veritabanını her gece yedekleyen bir CronJob kurarsınız. İlk yedek başarısız olur; alarmdan yola çıkıp nedenini bulur ve düzeltirsiniz.
- Tablodaki bütün notları "yanlışlıkla" siler, yedekten geri yükler ve süreyi ölçersiniz.
- Her şey bir kabul testiyle (`verify.sh`) doğrulanır.

## Ön Koşullar

- P02 tamamlanmış ve `p02-notes` projesi çalışıyor olmalı. P02'nin temizlik adımını henüz yapmayın.
- Kullanıcı iş yükü izleme açık olmalı (A11 1. adım).
- Küme yöneticisi ister: Alarm sorgusu platformun `kube_job_*` metriklerini de okur. OpenShift Local'da `kubeadmin` ile çalışın.

## Mimari ve Çalışma Modeli

```mermaid
flowchart LR
    subgraph NS["Proje p02-notes"]
        API["notes-api × 2<br/>/metrics"]
        DB[("notes-db<br/>PostgreSQL")]
        CJ["CronJob notes-db-backup<br/>her gece 02:00"]
        PVC[("PVC notes-db-backup<br/>son 7 yedek")]
        RJ["Job notes-db-restore"]
    end
    SM["ServiceMonitor"] -.-> API
    API --> P["Prometheus<br/>user workload"]
    KSM["kube-state-metrics<br/>kube_job_*"] --> T
    P --> T["Thanos Ruler<br/>PrometheusRule notes-app"]
    T --> AL["Alarmlar<br/>Observe → Alerts"]
    CJ -->|pg_dump · gzip| PVC
    CJ --> DB
    PVC -->|gunzip · psql| RJ --> DB
```

| Alarm | Ne zaman | Kaynak |
|---|---|---|
| `NotesApiHighErrorRate` | Not isteklerinin %10'undan fazlası 1 dakika boyunca 5xx döner | `notes_api_http_requests_total` |
| `NotesStoreDown` | API 1 dakika boyunca veritabanına ulaşamaz | `notes_api_store_up` |
| `NotesBackupFailed` | Bir yedek Job'u başarısız olur | `kube_job_status_failed` (platform) |
| `NotesBackupTooOld` | Son başarılı yedek 26 saatten eski | `kube_job_status_completion_time` (platform) |

Son iki alarm uygulamanın değil, kümenin metriğini kullanır. Kullanıcı alarmlarını değerlendiren Thanos Ruler, platform metriklerini de okuyabilir; sorgu yine yalnız `p02-notes` ile sınırlanır.

## Adım Adım Uygulama Rehberi

### 1. Hazırlık

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

```bash
cd ~/openshift/projects/p03-notes-operations
```

```bash
oc project p02-notes
```

Uygulamanın adresini ve Prometheus sorgu fonksiyonunu (A11) tanımlayın:

```bash
H=https://$(oc get route notes-frontend -o jsonpath='{.spec.host}')
```

```bash
Q() { curl -sk -G -H "Authorization: Bearer $(oc whoami -t)" https://thanos-querier-openshift-monitoring.apps-crc.testing/api/v1/query --data-urlencode "query=$1" | python3 -c 'import json,sys; d=json.load(sys.stdin); [print(r["metric"], r["value"][1]) for r in d["data"]["result"]] or print("no data")'; }
```

```bash
curl -sk $H/api/notes | python3 -c 'import json,sys; print(len(json.load(sys.stdin)), "notes")'
```

Beklenen (sayı sizde farklı olabilir):

```text
6 notes
```

### 2. Metrikler ve Alarm Kuralları

```bash
cat manifests/servicemonitor.yaml
```

`app.kubernetes.io/name: notes-api` etiketli Service'i bulur ve `http` portundaki `/metrics`'i 15 saniyede bir tarar. P01'in Service'i bu etiketi ve port adını zaten taşıyor.

```bash
cat manifests/prometheusrule.yaml
```

- `NotesBackupFailed` için `for:` yok: Başarısız yedek beklemeden bildirilir.
- `NotesBackupTooOld` 26 saat bekler: Gece yedeği 24 saatte bir alınır, 2 saat pay bırakılır.

```bash
oc apply -f manifests/servicemonitor.yaml -f manifests/prometheusrule.yaml
```

Bir dakika sonra iki API Pod'unun da tarandığını görün:

```bash
Q 'up{namespace="p02-notes"}' | grep -o "'pod': '[a-z0-9-]*'.* [01]$"
```

Beklenen:

```text
'pod': 'notes-api-9586cdd79-7g6bf', 'prometheus': 'openshift-user-workload-monitoring/user-workload', 'service': 'notes-api'} 1
'pod': 'notes-api-9586cdd79-kjwvj', 'prometheus': 'openshift-user-workload-monitoring/user-workload', 'service': 'notes-api'} 1
```

### 3. Yedek CronJob'u

```bash
cat manifests/backup.yaml
```

- `schedule: "0 2 * * *"`: Her gece 02:00'de (UTC) çalışır. `concurrencyPolicy: Forbid` iki yedeğin üst üste binmesini engeller.
- `backoffLimit: 0`: Başarısız yedek tekrar denenmez. Hata hemen alarm olur; tekrar denemeleri sorunu gizlemez.
- `envFrom` + `prefix: DB_`: `notes-db` Secret'ındaki `USER`, `DATABASE`, `PASSWORD` `DB_USER`, `DB_DATABASE`, `DB_PASSWORD` olarak gelir. Parola manifest'te yazmaz.
- `pg_dump --clean --if-exists`: Dosya, tabloyu silip yeniden kuran komutlarla başlar. Geri yükleme veritabanını tam yedek anındaki haline getirir.
- Önce `.tmp` dosyasına yazılır, sonra yeniden adlandırılır. `trap` yarıda kalan dosyayı siler: Klasörde yalnız tam yedekler bulunur.
- En yeni 7 dosya tutulur, eskileri silinir.

```bash
oc apply -f manifests/backup.yaml
```

Yedekte görünsünler diye üç not ekleyin:

```bash
for i in 1 2 3; do curl -sk -X POST -H 'Content-Type: application/json' -d "{\"text\":\"p03-seed-$i\"}" $H/api/notes; echo; done
```

Gece 02:00'yi beklemeyin; CronJob'dan elle bir Job oluşturun:

```bash
oc create job notes-db-backup-1 --from=cronjob/notes-db-backup
```

```bash
oc wait --for=condition=Failed job/notes-db-backup-1 --timeout=120s; oc logs job/notes-db-backup-1
```

Beklenen:

```text
job.batch/notes-db-backup-1 condition met
pg_dump: error: connection to server at "notes-db" (10.217.5.247), port 5432 failed: timeout expired
```

Yedek başarısız oldu. Bu bölümün asıl konusu bu: Sorunu önce alarmdan öğrenin.

### 4. Alarm

```bash
for t in 1 2 3 4 5 6 7 8 9; do sleep 20; echo "t=$((t*20))s $(Q 'ALERTS{namespace="p02-notes"}' | grep -o "'alertname': '[A-Za-z]*', 'alertstate': '[a-z]*', 'job_name': '[a-z0-9-]*'" || echo none)"; done
```

Beklenen:

```text
t=20s none
t=40s none
t=60s none
t=80s none
t=100s 'alertname': 'NotesBackupFailed', 'alertstate': 'firing', 'job_name': 'notes-db-backup-1'
t=120s 'alertname': 'NotesBackupFailed', 'alertstate': 'firing', 'job_name': 'notes-db-backup-1'
t=140s 'alertname': 'NotesBackupFailed', 'alertstate': 'firing', 'job_name': 'notes-db-backup-1'
t=160s 'alertname': 'NotesBackupFailed', 'alertstate': 'firing', 'job_name': 'notes-db-backup-1'
t=180s 'alertname': 'NotesBackupFailed', 'alertstate': 'firing', 'job_name': 'notes-db-backup-1'
```

Bu çalıştırmada alarm 100 saniyede geldi: kube-state-metrics Job'u görür, platform Prometheus'u bunu tarar, Thanos Ruler kuralı değerlendirir. Her adım birkaç on saniye ekler.

Console'da **Observe → Alerts** (Project: `p02-notes`) sayfasında alarma tıklayın:

![NotesBackupFailed ayrıntısı](images/01-console-alert-backup-failed.png)

1. Özet hangi Job'un başarısız olduğunu söyler (`job_name` etiketi); açıklama ne yapılacağını söyler.

> **Not:** Görüntüler aynı arızanın başka bir denemesinden alındı; bu yüzden Job adı `notes-db-backup-3`.

### 5. Arıza Analizi ve Düzeltme

Job'un Pod'unun logu (Console: **Workloads → Jobs → notes-db-backup-1 → Pods → Logs**):

![Yedek Pod'unun logu](images/02-console-backup-pod-log.png)

1. Pod `Error` durumunda.
2. `pg_dump` veritabanına bağlanamadı: `timeout expired`. Bağlantı reddedilseydi (`connection refused`) sorun veritabanında olurdu; zaman aşımı, paketlerin yolda düştüğünü gösterir.

Paketleri ne düşürür? Projedeki NetworkPolicy'ler:

```bash
oc get networkpolicy
```

Beklenen:

```text
NAME                POD-SELECTOR                      AGE
notes-db-from-api   app.kubernetes.io/name=notes-db   68m
```

P01'de veritabanına yalnız `notes-api`'nin ulaşabileceğini yazdınız. Yedek Pod'u bu kurala takılıyor. Kuralı gevşetmek yerine yedek Pod'larına ayrı bir izin verin:

```bash
cat fix/networkpolicy-backup.yaml
```

```bash
oc apply -f fix/networkpolicy-backup.yaml
```

```bash
oc create job notes-db-backup-2 --from=cronjob/notes-db-backup
```

```bash
oc wait --for=condition=Complete job/notes-db-backup-2 --timeout=120s; oc logs job/notes-db-backup-2
```

Beklenen:

```text
job.batch/notes-db-backup-2 condition met
backup written: /backup/notes-20261212T154728Z.sql.gz (1020 bytes)
total 4
-rw-r--r--. 1 1001300000 1001300000 1020 Dec 12 15:47 notes-20261212T154728Z.sql.gz
```

Klasörde başarısız denemeden kalan yarım dosya yok; `trap` onu sildi. Başarısız Job'u silin. Metriği kaybolunca alarm da kapanır; bu birkaç saniye ile birkaç dakika arasında sürebilir:

```bash
oc delete job notes-db-backup-1
```

> **Not:** Bu NetworkPolicy, Argo CD'nin izlediği `p01-notes-production/manifests` klasöründe değil; elle uygulandı. Argo CD izlemediği nesneye dokunmaz. Gerçek bir projede yedek, izleme ve bu izin de Git'e girer.

### 6. Kaza

Bir yönetici yanlış veritabanına bağlanıp bütün notları siliyor:

```bash
oc exec deployment/notes-db -- psql -d notes -c 'DELETE FROM notes'
```

```bash
curl -sk $H/api/notes; echo
```

Beklenen:

```text
DELETE 9
[]
```

Uygulama çalışıyor, `NotesStoreDown` alarmı gelmez: Veritabanı ayakta, yalnız boş. Veri kaybını izleme değil yedek kurtarır.

### 7. Geri Yükleme

```bash
cat restore/restore-job.yaml
```

- `BACKUP_FILE` boşsa en yeni yedeği kullanır; belirli bir dosyayı geri yüklemek için tam yolunu verin.
- `ON_ERROR_STOP=1`: İlk hatada durur, yarım geri yüklemeyi başarılı saymaz.
- PVC salt okunur bağlanır: Geri yükleme yedeği değiştiremez.

Süreyi ölçerek geri yükleyin:

```bash
START=$(date +%s); oc apply -f restore/restore-job.yaml; oc wait --for=condition=Complete job/notes-db-restore --timeout=120s; echo "restore took $(( $(date +%s) - START ))s"
```

Beklenen:

```text
job.batch/notes-db-restore created
job.batch/notes-db-restore condition met
restore took 4s
```

```bash
oc logs job/notes-db-restore
```

Beklenen:

```text
restoring /backup/notes-20261212T154728Z.sql.gz
 set_config 
------------
 
(1 row)

 setval 
--------
      9
(1 row)

restore finished
```

`set_config` ve `setval` satırları dökümün içindeki komutların çıktısıdır: İkincisi, not numaralarının (`id`) kaldığı yerden devam etmesini sağlar.

```bash
curl -sk $H/api/notes | python3 -c 'import json,sys; n=json.load(sys.stdin); print(len(n), "notes"); print([x["text"] for x in n if x["text"].startswith("p03-seed")])'
```

Beklenen (bu çalıştırmada proje daha önce bir kez denendiği için tohum notlar iki kez var; sizde birer tane olur):

```text
9 notes
['p03-seed-1', 'p03-seed-2', 'p03-seed-3', 'p03-seed-1', 'p03-seed-2', 'p03-seed-3']
```

Yedekten sonraki her şey kaybolur. İki kavram:

- **RPO (Recovery Point Objective, kabul edilen veri kaybı):** Son yedekten kazaya kadar geçen süre. Gece yedeğiyle en kötü durumda neredeyse 24 saat.
- **RTO (Recovery Time Objective, kabul edilen kesinti süresi):** Burada ölçtüğünüz süre. Küçük bir tabloda saniyeler; gerçek veriyle çok daha uzun. Ölçmeden bilinmez, bu yüzden geri yükleme düzenli olarak denenir.

### 8. Kabul Testi

```bash
bash verify.sh
```

Beklenen:

```text
PASS  every notes-api Pod is scraped (up == 1)
PASS  prometheusrule/notes-app exists
PASS  no alert is firing in p02-notes
PASS  cronjob/notes-db-backup is scheduled
PASS  the newest backup job (job.batch/notes-db-backup-2) succeeded
PASS  no failed backup job is left
PASS  networkpolicy/notes-db-from-backup lets backups reach the database
PASS  job/notes-db-restore completed
PASS  the restored data contains the three seed notes
PASS  notes-frontend still cannot reach notes-db:5432

All checks passed.
```

`no alert is firing` kontrolü, silinen Job'un metriği düşene kadar en fazla 3 dakika bekler. Süre dolarsa birkaç dakika sonra testi yeniden çalıştırın.

### 9. Kendiniz Deneyin

1. **Veritabanı kesintisi:** `notes-db`'yi 0 kopyaya indirin. `NotesStoreDown` alarmının geldiğini ve `/readyz`'nin ne döndüğünü gösterin. Sonra 1 kopyaya geri getirin. Argo CD (P02) bu sırada ne yapıyor?
2. **Eski yedek:** `NotesBackupTooOld`'ın eşiğini geçici olarak 60 saniyeye indirin ve alarmın geldiğini gösterin. Eşiği geri alın.
3. **Belirli bir ana dönüş:** İki yedek arasında bir not ekleyin. `BACKUP_FILE` ile eski yedeği geri yükleyin ve notun kaybolduğunu gösterin. RPO'yu bu örnekle açıklayın.
4. **Kümenin dışına kopya:** Yedek PVC ile aynı kümede. `oc rsync` veya bir Job ile en yeni yedeği kümenin dışına kopyalayın. Küme tamamen kaybolursa bu proje neyi kurtarır, neyi kurtaramaz?

## Temizlik

Yalnız bu projenin nesnelerini silin; P02'nin uygulaması çalışmaya devam eder:

```bash
oc delete -f restore/restore-job.yaml -f fix/networkpolicy-backup.yaml -f manifests/
```

Yedek Job'ları CronJob'a bağlı olduğu için onunla birlikte silinir. Yedek PVC'si de silinir: Yedekleri saklamak istiyorsanız önce kopyalayın.

`p02-notes` projesinin tamamını kaldırmak için P02'nin temizlik adımını uygulayın.
