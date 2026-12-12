# B14 — Job ve CronJob

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `registry.access.redhat.com/ubi10/ubi-minimal:10.3` | Yok |

## Amaç

- Bir kez çalışıp biten işleri Job ile çalıştırmak.
- `completions` ve `parallelism` ile işi birden çok Pod'a bölmek.
- Başarısız bir işin `backoffLimit` sonunda nasıl durduğunu görmek.
- Zamanlanmış işleri CronJob ile kurmak, elle tetiklemek ve askıya almak.

## Ön Koşullar

- B04 ve B05 tamamlanmış olmalı (Pod, Deployment, `oc logs`).

## Mimari ve Çalışma Modeli

Deployment Pod'ları sürekli çalışır halde tutar. Job ise Pod'un işini bitirip `0` koduyla çıkmasını bekler; istenen sayıda başarılı Pod olunca tamamlanır. CronJob, verilen zamanlamaya göre her seferinde yeni bir Job oluşturur.

```mermaid
flowchart LR
    C["CronJob tick<br/>*/1 * * * *"] -->|her dakika| J1["Job tick-29951160"]
    C --> J2["Job tick-29951161"]
    C --> J3["Job tick-29951162"]
    J3 --> P["Pod<br/>Completed"]
    M["oc create job --from"] -.-> JM["Job tick-manual"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje

```bash
cd ~/openshift/beginner/lab-b14-jobs-cronjobs
```

```bash
oc new-project b14-jobs
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

### 2. İlk Job

```bash
oc create job hello --image=registry.access.redhat.com/ubi10/ubi-minimal:10.3 -- sh -c 'echo Hello from a Job; sleep 3; echo done'
```

`--` sonrası container'ın çalıştıracağı komuttur.

```bash
oc wait --for=condition=Complete job/hello --timeout=180s
```

Job bitene kadar bekler. Image ilk kez indiriliyorsa biraz sürebilir.

```bash
oc get job hello
```

Beklenen:

```text
NAME    STATUS     COMPLETIONS   DURATION   AGE
hello   Complete   1/1           7s         7s
```

```bash
oc get pods -l batch.kubernetes.io/job-name=hello
```

Beklenen:

```text
NAME          READY   STATUS      RESTARTS   AGE
hello-m6j47   0/1     Completed   0          7s
```

Pod silinmez, `Completed` durumunda kalır; böylece logunu okuyabilirsiniz.

```bash
oc logs job/hello
```

Beklenen:

```text
Hello from a Job
done
```

### 3. İşi Pod'lara Bölme

```bash
cat starter/report-job.yaml
```

- `completions: 3`: Job, 3 Pod başarıyla bitince tamamlanır.
- `parallelism: 2`: Aynı anda en fazla 2 Pod çalışır.
- `restartPolicy: Never`: Hata olursa container yeniden başlatılmaz, yerine yeni Pod açılır.

```bash
oc apply -f starter/report-job.yaml
```

```bash
oc get pods -l batch.kubernetes.io/job-name=report
```

Beklenen:

```text
NAME           READY   STATUS    RESTARTS   AGE
report-9dbl6   1/1     Running   0          4s
report-tsj5n   1/1     Running   0          4s
```

İlk iki Pod birlikte çalışıyor; üçüncüsü bunlardan biri bitince açılır.

```bash
oc wait --for=condition=Complete job/report --timeout=120s
```

```bash
oc get pods -l batch.kubernetes.io/job-name=report
```

Beklenen:

```text
NAME           READY   STATUS      RESTARTS   AGE
report-9dbl6   0/1     Completed   0          17s
report-np5ds   0/1     Completed   0          8s
report-tsj5n   0/1     Completed   0          17s
```

`report-np5ds` 9 saniye sonra açıldı.

```bash
oc logs -l batch.kubernetes.io/job-name=report
```

Beklenen:

```text
report-9dbl6 started
report-9dbl6 done
report-np5ds started
report-np5ds done
report-tsj5n started
report-tsj5n done
```

### 4. Başarısız Job

```bash
cat starter/fail-job.yaml
```

Komut bir mesaj yazıp `exit 1` ile çıkıyor. `backoffLimit: 2`: iki yeniden denemeden sonra vazgeç.

```bash
oc apply -f starter/fail-job.yaml
```

```bash
oc wait --for=condition=Failed job/fail --timeout=180s
```

```bash
oc get pods -l batch.kubernetes.io/job-name=fail
```

Beklenen:

```text
NAME         READY   STATUS   RESTARTS   AGE
fail-hdgx9   0/1     Error    0          35s
fail-pr2n2   0/1     Error    0          4s
fail-srdgq   0/1     Error    0          24s
```

Bir ilk deneme ve iki yeniden deneme: 3 Pod. Denemeler arasındaki bekleme her seferinde uzar (10 s, 20 s).

```bash
oc describe job fail | sed -n '/Events:/,$p'
```

Beklenen:

```text
Events:
  Type     Reason                Age   From            Message
  ----     ------                ----  ----            -------
  Normal   SuccessfulCreate      35s   job-controller  Created pod: fail-hdgx9
  Normal   SuccessfulCreate      24s   job-controller  Created pod: fail-srdgq
  Normal   SuccessfulCreate      4s    job-controller  Created pod: fail-pr2n2
  Warning  BackoffLimitExceeded  0s    job-controller  Job has reached the specified backoff limit
```

```bash
oc logs fail-hdgx9
```

Pod adını kendi çıktınızdan alın. Beklenen:

```text
cannot connect to database
```

### 5. CronJob

```bash
cat starter/tick-cronjob.yaml
```

- `schedule: "*/1 * * * *"`: cron biçimi (dakika, saat, gün, ay, haftanın günü); her dakika.
- `timeZone`: Zamanlamanın hangi saat dilimine göre yorumlanacağı.
- `concurrencyPolicy: Forbid`: Önceki çalışma bitmediyse yenisini başlatma.
- `successfulJobsHistoryLimit: 3`: Başarılı Job'lardan yalnız son 3'ünü tut.

```bash
oc apply -f starter/tick-cronjob.yaml
```

```bash
oc get cronjob tick
```

Beklenen:

```text
NAME   SCHEDULE      TIMEZONE          SUSPEND   ACTIVE   LAST SCHEDULE   AGE
tick   */1 * * * *   Europe/Istanbul   False     0        <none>          0s
```

Dört dakika kadar bekleyin, sonra:

```bash
oc get jobs
```

Beklenen:

```text
NAME            STATUS     COMPLETIONS   DURATION   AGE
fail            Failed     0/1           5m23s      5m23s
hello           Complete   1/1           7s         5m47s
report          Complete   3/3           17s        5m40s
tick-29951160   Complete   1/1           4s         2m10s
tick-29951161   Complete   1/1           3s         70s
tick-29951162   Complete   1/1           3s         10s
```

- Job adındaki sayı, çalışmanın planlandığı an (1970'ten bu yana geçen dakika).
- Dört çalışma oldu ama 3 `tick` Job'u kaldı: en eskisi `successfulJobsHistoryLimit` yüzünden silindi.

```bash
oc logs job/tick-29951162
```

Job adını kendi çıktınızdan alın. Beklenen:

```text
tick: 2026-12-12 10:02:01
```

Saat UTC'dir: `timeZone` yalnız zamanlamayı etkiler, container'ın saat dilimini değiştirmez.

### 6. Elle Tetikleme ve Askıya Alma

```bash
oc create job tick-manual --from=cronjob/tick
```

CronJob'un şablonuyla hemen bir Job açar. Zamanlamayı beklemeden işi denemek için kullanılır.

```bash
oc wait --for=condition=Complete job/tick-manual --timeout=60s
```

```bash
oc logs job/tick-manual
```

Beklenen:

```text
tick: 2026-12-12 10:02:11
```

```bash
oc patch cronjob tick -p '{"spec":{"suspend":true}}'
```

```bash
oc get cronjob tick
```

Beklenen:

```text
NAME   SCHEDULE      TIMEZONE          SUSPEND   ACTIVE   LAST SCHEDULE   AGE
tick   */1 * * * *   Europe/Istanbul   True      0        13s             4m39s
```

`SUSPEND True`: Yeni Job açılmaz; mevcut Job'lar ve geçmiş yerinde kalır. Devam ettirmek için aynı komutu `false` ile çalıştırın.

### 7. Aynısı Web Console'da

Console'da sol menüden **Workloads → Jobs**'u açın (Project: `b14-jobs`):

![Job listesi](images/01-console-jobs.png)

1. `fail`: **Completions** `0 of 1`. Üç deneme de başarısız oldu, Job durdu (4. adım).
2. `report`: `3 of 3`, **Type** `Fixed completion count`. `completions: 3` olan Job (3. adım).

Sol menüden **Workloads → CronJobs → tick**'i açın ve sağ üstten **Actions**'a tıklayın:

![tick CronJob'ı](images/02-console-cronjob.png)

1. **Start Job**: `oc create job tick-manual --from=cronjob/tick` karşılığı. CronJob şablonundan hemen bir Job oluşturur.
2. **Schedule**, **Suspend** ve **Concurrency policy**: `starter/tick-cronjob.yaml`'daki alanlar. `Suspend: True` olunca yeni Job oluşmaz (6. adım).

## Temizlik

```bash
oc delete project b14-jobs
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete cronjob/tick job/hello job/report job/fail job/tick-manual --ignore-not-found
```

CronJob silinince onun açtığı `tick-...` Job'ları ve Pod'ları da silinir.
