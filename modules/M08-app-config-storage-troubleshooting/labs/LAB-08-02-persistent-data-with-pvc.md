# LAB-08-02 — PVC ile Kalıcı Veri: Veritabanı

Bu labda `notes-api`'ye kalıcı bir PostgreSQL veritabanı eklersiniz: bir PVC ister, neden önce `Pending` kaldığını okur, veritabanını `Recreate` stratejili bir Deployment olarak kurar, API'yi Secret'tan gelen kimlikle veritabanına bağlar ve Pod'lar silinip yeniden oluşturulduğunda notların durduğunu kanıtlarsınız.

| | |
|---|---|
| **Modül** | M08 — Uygulama Yapılandırması, Kalıcı Veri ve Temel Sorun Giderme |
| **Seviye** | Seviye 1 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM; yerel kurulum ikincil) |
| **Gerekli yetki** | developer (kendi projeniz) |
| **Öğrenci başına ortam** | Kendi Sandbox projesi veya kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Projenizdeki varsayılan StorageClass'ı, bağlama modunu ve depolama kotasını **okuyabileceksiniz**.
- Bir PVC **oluşturabilecek**, `Pending` → `Bound` geçişini event'lerden **açıklayabileceksiniz**.
- Bir veritabanı Deployment'ında neden `Recreate` stratejisi seçildiğini **gerekçelendirebileceksiniz**.
- Secret anahtarlarını farklı adlı ortam değişkenlerine `valueFrom.secretKeyRef` ile **bağlayabileceksiniz**.
- Pod yeniden oluşturulduğunda verinin kaldığını **doğrulayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** ~27 dk (veritabanı image'ının ilk çekilmesi 1–3 dk sürebilir) · **Temizlik:** 5 dk · Challenge (isteğe bağlı): 15 dk

## Ön Koşullar

- [ ] Ders notunun 5.2.3 ve 5.3 bölümlerini okudunuz.
- [ ] LAB-08-01 tamamlandı ve temizlenmedi: `notes-api` ConfigMap'ten ortam değişkeni alıyor, `notes-db` Secret'ı var.
- [ ] Kurs reposu `~/openshift` dizininde ve güncel (`git -C ~/openshift pull`).
- [ ] Ön kontrol:

```bash
oc whoami
oc project -q
oc get deployment notes-api
oc get configmap notes-api
oc get secret notes-db
oc set env deployment/notes-api --list
```

**Hızlı kurulum (LAB-08-01'i yapmadıysanız):** LAB-08-01'in "Başlangıç durumu" bölümündeki hızlı kurulumla `notes-api`'yi kurun, ardından:

```bash
oc create configmap notes-api --from-literal=APP_ENV=dev --from-literal=LOG_LEVEL=INFO --from-literal=MAX_NOTE_LENGTH=200
oc set env deployment/notes-api --from=configmap/notes-api
oc create secret generic notes-db \
  --from-literal=database-user=notes \
  --from-literal=database-password="$(openssl rand -base64 18)" \
  --from-literal=database-name=notes
oc rollout status deployment/notes-api --timeout=180s
```

Route ve `curl` değişkenlerini yeniden tanımlayın (yeni bir terminal açtıysanız da gerekir):

```bash
API_HOST=$(oc get route notes-api -o jsonpath='{.spec.host}')
CURL_OPTS=()
```

ENV-01'de ikinci satır yerine: `CURL_OPTS=(-k --resolve "$API_HOST:443:127.0.0.1")`.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | Varsayılan StorageClass'ın adı, bağlama modu ve `reclaimPolicy` değeri doğrulanmalı. `storage` kotası: en fazla 10 PVC, 80 GiB (şablona göre). `registry.redhat.io` image'ının kümenin pull secret'ıyla çekilmesi beklenir (doğrulanmalı). |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Sınıf `crc-csi-hostpath-provisioner`: `WaitForFirstConsumer`, `reclaimPolicy: Retain` (silinen PVC'lerin PV'leri `Released` kalır; temizlik `kubeadmin` işidir). Adımlar GCP VM'de prova edilecek. |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | GCP VM ile aynı. |

## Senaryo

Kullanıcılar şikâyetçi: API her güncellendiğinde notları kayboluyor (LAB-08-01, Adım 4'te siz de gördünüz). Ekip PostgreSQL kullanmaya karar verdi. Veritabanı tek kopya çalışacak, verisi kalıcı bir diskte duracak, kimliği daha önce hazırladığınız `notes-db` Secret'ından gelecek ve dışarıya açılmayacak.

```mermaid
flowchart LR
  R["Route notes-api"] --> AS["Service notes-api"] --> A["Pod notes-api"]
  A -->|"notes-db:5432"| DS["Service notes-db"] --> D["Pod notes-db<br/>PostgreSQL 16"]
  D --- P[("PVC notes-db<br/>1Gi RWO")]
  S["Secret notes-db"] -.->|"secretKeyRef"| A
  S -.->|"secretKeyRef"| D
  CM["ConfigMap notes-api<br/>+ POSTGRESQL_HOST/PORT"] -.-> A
```

Oluşturulacaklar: `notes-db` PVC'si, Deployment'ı ve Service'i; `notes-api` ConfigMap'ine iki anahtar; `notes-api` Deployment'ına üç Secret değişkeni. Hepsi sonraki lablarda (LAB-08-03, 04) kullanılır.

---

## Adımlar

### Adım 1 — Bellek içi deponun kaybını bir kez daha görün

```bash
curl "${CURL_OPTS[@]}" -s -X POST -H 'Content-Type: application/json' \
  -d '{"text":"bu not kaybolacak"}' "https://$API_HOST/api/notes"; echo
oc rollout restart deployment/notes-api
oc rollout status deployment/notes-api --timeout=180s
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/notes"; echo
```

**Açıklama:** Bir not ekler, API'yi yeniden başlatır ve notları listeler.

**Örnek çıktı:**

```text
{"id": 1, "text": "bu not kaybolacak", "created_at": "2026-12-08T11:02:10Z"}
deployment.apps/notes-api restarted
deployment "notes-api" successfully rolled out
[]
```

**Doğrulama:** Liste boş. Bu labın sonunda aynı deneme notu kaybetmeyecek.

### Adım 2 — Depolama ortamınızı okuyun

```bash
oc get storageclass
oc describe quota storage
oc get pvc
```

**Açıklama:**

- `oc get storageclass`: Cluster'daki depolama sınıfları. Varsayılanın adının yanında `(default)` yazar. `VOLUMEBINDINGMODE` (`Immediate` / `WaitForFirstConsumer`) ve `RECLAIMPOLICY` (`Delete` / `Retain`) sütunlarını not edin; birazdan PVC'nin davranışını bunlar belirleyecek.
- `oc describe quota storage`: Sandbox'taki depolama kotası (PVC sayısı ve toplam istek). ENV-01'de kota yoktur; komut `NotFound` verir, bu beklenen bir durumdur.
- `oc get pvc`: Projede hâlihazırda PVC var mı?

**Örnek çıktı (ENV-01):**

```text
NAME                                     PROVISIONER                        RECLAIMPOLICY   VOLUMEBINDINGMODE      ALLOWVOLUMEEXPANSION   AGE
crc-csi-hostpath-provisioner (default)   kubevirt.io.hostpath-provisioner   Retain          WaitForFirstConsumer   false                  12d
Error from server (NotFound): resourcequotas "storage" not found
No resources found in lab08-notes namespace.
```

**Doğrulama:** Varsayılan sınıfın adını, bağlama modunu ve geri kazanma ilkesini biliyorsunuz. Sandbox'ta gördüğünüz değerleri `field-notes.md`'ye yazın (doğrulanmalı).

> **Not:** Sandbox'ta `oc get storageclass` reddedilirse (`Forbidden`), sınıf bilgisini PVC oluşturduktan sonra `oc get pvc notes-db -o jsonpath='{.spec.storageClassName}'` ile görebilirsiniz.

### Adım 3 — PVC'yi isteyin

Önce dosyayı okuyun, sonra uygulayın:

```bash
cat ~/openshift/applications/notes-app/deploy/manifests/notes-db-pvc.yaml
oc apply -f ~/openshift/applications/notes-app/deploy/manifests/notes-db-pvc.yaml
oc get pvc notes-db
oc describe pvc notes-db
```

**Açıklama:** PVC 1 GiB, `ReadWriteOnce` ister ve `storageClassName` yazmaz, yani varsayılan sınıfı kullanır. `oc describe pvc` çıktısının sonundaki **Events** bölümü PVC'nin neden o durumda olduğunu söyler.

**Örnek çıktı (ENV-01):**

```text
persistentvolumeclaim/notes-db created
NAME       STATUS    VOLUME   CAPACITY   ACCESS MODES   STORAGECLASS                   VOLUMEATTRIBUTESCLASS   AGE
notes-db   Pending                                      crc-csi-hostpath-provisioner   <unset>                 3s
...
Events:
  Type    Reason                Age   From                         Message
  ----    ------                ----  ----                         -------
  Normal  WaitForFirstConsumer  3s    persistentvolume-controller  waiting for first consumer to be created before binding
```

**Yorum:** `Pending` burada bir hata değildir. Bağlama modu `WaitForFirstConsumer` olduğu için sağlayıcı, PVC'yi kullanacak Pod'un hangi node'a düşeceğini bekler; diski o node'da (veya o bölgede) oluşturur. Bağlama modu `Immediate` olan bir sınıfta PVC birkaç saniye içinde `Bound` olur.

**Doğrulama:** PVC var; durumu ve nedeni event'te yazıyor.

### Adım 4 — Veritabanı Deployment'ını okuyun ve kurun

```bash
cat ~/openshift/applications/notes-app/deploy/manifests/notes-db-deployment.yaml
```

Okurken şu dört yere dikkat edin:

| Alan | Değer | Neden |
|---|---|---|
| `spec.strategy.type` | `Recreate` | RWO volume'ü eski Pod bırakmadan yeni Pod bağlayamaz; RollingUpdate kilitlenebilir (ders notu 5.3.3) |
| `env[].valueFrom.secretKeyRef` | `database-user` → `POSTGRESQL_USER` vb. | Secret anahtar adı ile image'ın beklediği değişken adı farklı; `oc set env --from` bu eşlemeyi yapamaz |
| `volumeMounts` / `volumes` | `data` → `/var/lib/pgsql/data`, `claimName: notes-db` | PostgreSQL veri dizini kalıcı diskte |
| `readinessProbe` / `livenessProbe` | `exec: /usr/libexec/check-container` | Image'ın kendi denetim betiği; HTTP olmayan servislerde komut probe'u |

```bash
oc apply -f ~/openshift/applications/notes-app/deploy/manifests/notes-db-deployment.yaml
oc apply -f ~/openshift/applications/notes-app/deploy/manifests/notes-db-service.yaml
oc get pods -l app.kubernetes.io/name=notes-db -w
```

**Açıklama:** Deployment ve cluster içi Service'i oluşturur. `-w` (watch) Pod'un durum değişikliklerini canlı gösterir; `Running` ve `READY 1/1` görünce `Ctrl+C` ile çıkın. İlk açılışta image çekilir ve veritabanı ilklendirilir (`initdb`); bir iki dakika sürebilir.

**Örnek çıktı:**

```text
NAME                        READY   STATUS              RESTARTS   AGE
notes-db-6c7f9d8b54-tq2vx   0/1     Pending             0          1s
notes-db-6c7f9d8b54-tq2vx   0/1     ContainerCreating   0          4s
notes-db-6c7f9d8b54-tq2vx   0/1     Running             0          48s
notes-db-6c7f9d8b54-tq2vx   1/1     Running             0          61s
```

Şimdi PVC'ye bakın:

```bash
oc get pvc notes-db
oc describe pvc notes-db | tail -n 6
oc logs deployment/notes-db | tail -n 5
```

**Örnek çıktı (ilk komut):**

```text
NAME       STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS                   VOLUMEATTRIBUTESCLASS   AGE
notes-db   Bound    pvc-3f1c2a9e-8b7d-4c1e-9a55-0d6e2b4f7a10   1Gi        RWO            crc-csi-hostpath-provisioner   <unset>                 2m
```

**Doğrulama:** PVC `Bound`, bir PV'ye bağlı; `notes-db` Pod'u `1/1 Running`. Log'un sonunda PostgreSQL'in bağlantı kabul ettiğini söyleyen bir satır görürsünüz (metin image sürümüne göre değişir).

> **Not:** Pod `ImagePullBackOff` gösterirse `registry.redhat.io` için kimlik sorunu olabilir (`oc describe pod` event'i). Bu, ders notu 5.11'in ve `RB-019`'un konusudur; durumu `field-notes.md`'ye yazıp eğitmeninize bildirin. Pod `Pending`'de takılırsa `oc describe pod` event'ine ve PVC durumuna bakın.

### Adım 5 — API'yi veritabanına bağlayın

API'nin veritabanına bağlanması için beş değişken gerekir: sunucu ve port (gizli değil → ConfigMap), kullanıcı, parola ve veritabanı adı (gizli → Secret). Üç değişikliği tek rollout'ta toplamak için Deployment'ı önce **duraklatın**:

```bash
oc rollout pause deployment/notes-api
oc set data configmap/notes-api POSTGRESQL_HOST=notes-db POSTGRESQL_PORT=5432
oc set env deployment/notes-api --from=configmap/notes-api
```

**Açıklama:**

- `oc rollout pause`: Pod şablonundaki değişiklikler birikir ama rollout başlamaz. Birden çok değişikliği tek seferde uygulamanın yoludur.
- `oc set data configmap/notes-api …`: ConfigMap'e iki gizli olmayan anahtar ekler.
- `oc set env --from=configmap/notes-api`: LAB-08-01'de bu komut yalnızca üç anahtarı kopyalamıştı; yeni eklenen iki anahtarı Deployment'a getirmek için **yeniden** çalıştırıyorsunuz (ders notu 5.1.2).

Secret değişkenleri için bir yama dosyası yazın. Anahtar adları (`database-user`) ile değişken adları (`POSTGRESQL_USER`) farklı olduğu için `oc set env --from=secret/…` burada işe yaramaz:

```bash
cat > ~/m08/notes-api-db-env-patch.yaml <<'EOF'
spec:
  template:
    spec:
      containers:
        - name: notes-api
          env:
            - name: POSTGRESQL_USER
              valueFrom:
                secretKeyRef:
                  name: notes-db
                  key: database-user
            - name: POSTGRESQL_PASSWORD
              valueFrom:
                secretKeyRef:
                  name: notes-db
                  key: database-password
            - name: POSTGRESQL_DATABASE
              valueFrom:
                secretKeyRef:
                  name: notes-db
                  key: database-name
EOF
oc patch deployment/notes-api --patch-file=$HOME/m08/notes-api-db-env-patch.yaml
oc set env deployment/notes-api --list
```

**Açıklama:**

- `cat > dosya <<'EOF' … EOF`: Aradaki satırları dosyaya yazar (bash ve zsh'de çalışır; Windows PowerShell kullanıyorsanız dosyayı bir metin düzenleyiciyle oluşturun). Dosyada **parola yoktur**, yalnızca Secret'ın adı ve anahtarı vardır; Git'e girse bile sır sızmaz.
- `oc patch --patch-file`: Varsayılan yama türü stratejik birleştirmedir (`--type=strategic`). `containers` listesi `name` alanına göre birleştirilir, `env` listesi de değişken adına göre; böylece mevcut değişkenler silinmez, yalnızca üç yeni girdi eklenir.
- `--list` artık beş ConfigMap ve üç Secret kaynaklı değişken göstermelidir.

**Örnek çıktı (`--list`):**

```text
# deployments/notes-api, container notes-api
# APP_ENV from configmap notes-api, key APP_ENV
# LOG_LEVEL from configmap notes-api, key LOG_LEVEL
# MAX_NOTE_LENGTH from configmap notes-api, key MAX_NOTE_LENGTH
# POSTGRESQL_HOST from configmap notes-api, key POSTGRESQL_HOST
# POSTGRESQL_PORT from configmap notes-api, key POSTGRESQL_PORT
# POSTGRESQL_USER from secret notes-db, key database-user
# POSTGRESQL_PASSWORD from secret notes-db, key database-password
# POSTGRESQL_DATABASE from secret notes-db, key database-name
```

Şimdi rollout'u devam ettirin:

```bash
oc rollout resume deployment/notes-api
oc rollout status deployment/notes-api --timeout=180s
oc logs deployment/notes-api | grep -i storage
```

**Açıklama:** `oc rollout resume` biriken değişikliklerle **tek** bir yeni ReplicaSet açar. Log satırı API'nin hangi depoyu kullandığını yazar; parola yerine yalnızca sunucu, veritabanı ve kullanıcı adı görünür.

**Örnek çıktı (son satır):**

```text
... notes-api v1 (env=dev-2) starting on notes-api-84b6f7c9d-hx5nm; storage: postgresql (host=notes-db port=5432 dbname=notes user=notes)
```

**Doğrulama:** Log `storage: postgresql` diyor; `in-memory store` uyarısı yok.

### Adım 6 — Uygulama veritabanını kullanıyor mu?

```bash
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/readyz"; echo
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/version"; echo
curl "${CURL_OPTS[@]}" -s -X POST -H 'Content-Type: application/json' \
  -d '{"text":"bu not kalici"}' "https://$API_HOST/api/notes"; echo
curl "${CURL_OPTS[@]}" -s -X POST -H 'Content-Type: application/json' \
  -d '{"text":"ikinci kalici not"}' "https://$API_HOST/api/notes"; echo
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/notes"; echo
```

**Örnek çıktı:**

```text
{"status": "ready", "store": "postgresql"}
{"app": "notes-api", "version": "v1", "env": "dev-2", "hostname": "notes-api-84b6f7c9d-hx5nm", "store": "postgresql"}
{"id": 1, "text": "bu not kalici", "created_at": "2026-12-08T11:15:42Z"}
{"id": 2, "text": "ikinci kalici not", "created_at": "2026-12-08T11:15:44Z"}
[{"id": 1, ...}, {"id": 2, ...}]
```

Notları veritabanının kendisinde de görün:

```bash
oc exec deployment/notes-db -- bash -c 'psql -d "$POSTGRESQL_DATABASE" -c "SELECT id, text FROM notes ORDER BY id;"'
```

**Açıklama:** `psql`'i veritabanı container'ının içinde, yerel soket üzerinden çalıştırır. Tek tırnak içindeki `$POSTGRESQL_DATABASE` sizin terminalinizde değil, container'da açılır (Secret'tan gelen değer). Kullanıcı adı vermediğiniz hâlde bağlantı çalışır: image'da `PGUSER=postgres` ortam değişkeni tanımlıdır ve image'ın yapılandırması container içindeki yerel soket bağlantısını parolasız kabul eder (sclorg `postgresql-container` kaynağından doğrulandı; canlıda henüz görülmedi).

**Örnek çıktı:**

```text
 id |       text
----+-------------------
  1 | bu not kalici
  2 | ikinci kalici not
(2 rows)
```

**Doğrulama:** `/readyz` ve `/api/version` `postgresql` diyor; iki not hem API'de hem veritabanında görünüyor.

### Adım 7 — Kalıcılığı kanıtlayın

Önce API'yi, sonra veritabanı Pod'unu yeniden oluşturun:

```bash
oc rollout restart deployment/notes-api
oc rollout status deployment/notes-api --timeout=180s
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/notes"; echo
oc delete pod -l app.kubernetes.io/name=notes-db
oc get pods -l app.kubernetes.io/name=notes-db -w
```

**Açıklama:** `oc delete pod -l …` veritabanı Pod'unu siler; Deployment'ın ReplicaSet'i hemen yenisini oluşturur ve yeni Pod aynı PVC'yi bağlar. Yeni Pod `1/1 Running` olunca `Ctrl+C`. Bu sırada API'nin `/readyz` uç noktası birkaç saniye `503` döner (veritabanına ulaşamaz); LAB-08-03'te bu davranışı ayrıntılı inceleyeceksiniz.

```bash
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/notes"; echo
oc get pvc notes-db
```

**Örnek çıktı:**

```text
[{"id": 1, "text": "bu not kalici", ...}, {"id": 2, "text": "ikinci kalici not", ...}]
NAME       STATUS   VOLUME                                     CAPACITY   ACCESS MODES   ...
notes-db   Bound    pvc-3f1c2a9e-8b7d-4c1e-9a55-0d6e2b4f7a10   1Gi        RWO            ...
```

**Doğrulama:** İki not, hem API hem veritabanı Pod'u yeniden oluşturulduktan sonra duruyor. PVC aynı PV'ye (`VOLUME` sütunu değişmedi) bağlı.

### Adım 8 — `Recreate` stratejisini gözleyin

```bash
oc get deployment notes-db -o jsonpath='{.spec.strategy}{"\n"}'
oc rollout restart deployment/notes-db
oc get pods -l app.kubernetes.io/name=notes-db -w
```

**Açıklama:** `Recreate`'te eski Pod önce `Terminating` olur ve tamamen gider; ancak ondan sonra yeni Pod `Pending`/`ContainerCreating` olarak görünür. RollingUpdate'te (M07) bunun tersini görmüştünüz: önce yeni Pod gelir. Aradaki süre veritabanının kesinti süresidir. Yeni Pod `1/1` olunca `Ctrl+C`.

**Örnek çıktı:**

```text
{"type":"Recreate"}
deployment.apps/notes-db restarted
NAME                        READY   STATUS        RESTARTS   AGE
notes-db-6c7f9d8b54-8rmw2   1/1     Terminating   0          4m
notes-db-6c7f9d8b54-8rmw2   0/1     Terminating   0          4m
notes-db-7d4b9c6f85-w2n7c   0/1     Pending       0          0s
notes-db-7d4b9c6f85-w2n7c   0/1     ContainerCreating   0    1s
notes-db-7d4b9c6f85-w2n7c   1/1     Running       0          14s
```

**Doğrulama:** Eski ve yeni veritabanı Pod'u hiçbir an aynı anda `Running` değildi. Notlar hâlâ duruyor (`curl … /api/notes`).

> **Uyarı:** Bu Deployment'ı **asla** `--replicas=2` ile ölçeklemeyin. OpenShift Local tek node'dur ve RWO bir node sınırıdır; iki PostgreSQL süreci aynı veri dizinine yazıp veritabanını bozabilir (ders notu 5.3.3).

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| PVC bağlı | `oc get pvc notes-db` | `Bound`, `1Gi`, `RWO` |
| Veritabanı hazır | `oc get pods -l app.kubernetes.io/name=notes-db` | `1/1 Running` |
| API veritabanını kullanıyor | `curl … /api/version` | `"store": "postgresql"` |
| Secret değişkenleri | `oc set env deployment/notes-api --list` | Üç satır `from secret notes-db` |
| Kalıcılık | Adım 7 | Notlar API ve veritabanı Pod'u yenilendikten sonra duruyor |
| Strateji | `oc get deployment notes-db -o jsonpath='{.spec.strategy.type}'` | `Recreate` |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| PVC uzun süre `Pending`, event `waiting for first consumer` | `WaitForFirstConsumer`; henüz Pod yok | Adım 4'ü uygulayın; Pod zamanlanınca bağlanır |
| PVC `Pending`, event `no persistent volumes available … no storage class is set` | Varsayılan sınıf yok | `oc get storageclass`; eğitmene bildirin |
| `exceeded quota: storage` | Sandbox PVC kotası dolu | `oc get pvc`; kullanmadığınız PVC'leri silin (yıkıcı) |
| `notes-db` Pod'u `CreateContainerConfigError` | `notes-db` Secret'ı yok veya anahtar adı yanlış | `oc describe pod`; LAB-08-01 Adım 6 |
| `notes-db` Pod'u `ImagePullBackOff` | `registry.redhat.io` kimliği (ör. OKD) | `oc describe pod`; `notes-app` README bölüm 6 notu; eğitmene bildirin |
| `notes-db` Pod'u `CrashLoopBackOff`, logda veri dizini izin hatası | Depolama sağlayıcısı dizini rastgele UID'ye açmıyor | `oc logs --previous`; `field-notes.md`'ye yazın, eğitmene bildirin |
| `/readyz` `503`, logda `cannot connect to PostgreSQL` | Veritabanı henüz açılmadı, `POSTGRESQL_HOST` yanlış veya parola uyuşmuyor | `oc get pods`; `oc set env --list`; Secret'taki parolayı değiştirip `notes-db`'yi yeniden başlatmadıysanız parola uyuşmaz: image parolayı her container başlangıcında Secret'taki değere yeniden ayarlar, yani `oc rollout restart deployment/notes-db` ve ardından `oc rollout restart deployment/notes-api` (Challenge 3) |
| API logunda hâlâ `in-memory store` | `oc set env --from` yeniden çalıştırılmadı (yeni anahtarlar yok) veya rollout `pause`'da kaldı | `oc set env --list`; `oc rollout resume deployment/notes-api` |
| `error: unable to parse "...patch.yaml"` | Yama dosyasında girinti hatası | Dosyayı yeniden oluşturun; boşluk kullanın, sekme değil |
| `oc exec … psql`: `role "..." does not exist` / kimlik hatası | Image'ın yerel bağlantı ayarı beklenenden farklı | `-U "$POSTGRESQL_USER"` ekleyin; sonucu `field-notes.md`'ye yazın |
| Secret'taki `database-user` değiştirildikten sonra `notes-db` `CrashLoopBackOff`; `oc logs --previous` içinde `role "..." does not exist` | Image yeni kullanıcıyı yalnızca **boş** veri dizininde (ilk kurulumda) oluşturur; dolu PVC ile açılışta var olmayan rolün parolasını değiştirmeye çalışır ve çıkar | Secret'taki kullanıcı adını eski değerine döndürün, `oc rollout restart deployment/notes-db` |

## Temizlik

> **LAB-08-03'e devam edecekseniz** bu bölümü atlayın: `notes-db` ve bağlı `notes-api` sonraki iki labda kullanılır.

> **Uyarı (yıkıcı işlem):** Aşağıdaki `oc delete pvc` notlarınızı kalıcı olarak siler (ENV-00'da sınıfın `reclaimPolicy` değeri `Delete` ise). ENV-01'de PV `Released` durumunda kalır ama siz geri alamazsınız. Önce doğru projede olduğunuzu kontrol edin.

```bash
oc whoami
oc project -q
oc delete deployment notes-db
oc delete service notes-db
oc delete pvc notes-db
oc set env deployment/notes-api POSTGRESQL_HOST- POSTGRESQL_PORT- POSTGRESQL_USER- POSTGRESQL_PASSWORD- POSTGRESQL_DATABASE-
oc set data configmap/notes-api POSTGRESQL_HOST- POSTGRESQL_PORT-
rm -f ~/m08/notes-api-db-env-patch.yaml
```

**Açıklama:** Veritabanı nesnelerini ve PVC'yi siler; API'den veritabanı değişkenlerini ve ConfigMap'ten iki anahtarı kaldırır. API bellek içi depoya döner. Bütün modülü bırakıyorsanız ardından LAB-08-01'in Temizlik bölümünü uygulayın.

**Temizliği doğrulama:** `oc get deployment,service,pvc -l app.kubernetes.io/name=notes-db` → `No resources found`; `oc logs deployment/notes-api | grep -i storage` → `in-memory`.

**ENV-01 notu (eğitmen / `kubeadmin`):** `Retain` nedeniyle silinen PVC'lerin PV'leri birikir. Sınıflar arasında `oc get pv` ile `Released` olanları görüp silin (bkz. `instructor/notes.md`, sıfırlama).

## Challenge

1. **`oc set volume` ile PVC:** `notes-db-scratch` adlı bir deneme Deployment'ı oluşturun (`oc create deployment notes-db-scratch --image=registry.access.redhat.com/ubi10/httpd-24:10.3`) ve ona `oc set volume … --claim-size=100Mi --claim-mode=rwo` ile yeni bir PVC bağlayın. Oluşan PVC'nin adı, sınıfı ve erişim modu ne? Sonra Deployment'ı ve PVC'yi silin.
2. **RollingUpdate deneyi (düşünce deneyi + kanıt):** `notes-db`'nin stratejisi `RollingUpdate` olsaydı çok node'lu bir cluster'da `oc rollout restart` sırasında ne olurdu? Hangi event'i görürdünüz? Tek node'lu OpenShift Local'da neden belirti çıkmayabilir ama yine de tehlikelidir?
3. **Parolayı değiştirmek:** `notes-db` Secret'ındaki parolayı değiştirip iki Deployment'ı yeniden başlatırsanız ne olur? (Denemeden önce tahmin edin; denerseniz önce notlarınızı `curl … /api/notes > ~/m08/notes-backup.json` ile dışa alın.) PostgreSQL image'ı parolayı yalnızca ilk açılışta mı uygular?

**İpucu 1:** `oc set volume` PVC'yi `--claim-name` vermezseniz `pvc-` önekiyle rastgele adlandırır. **İpucu 2:** Ders notu 5.3.3; `Multi-Attach error`. **İpucu 3:** Image belgesi (`notes-app` README kaynakları) ve `oc logs deployment/notes-db`.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 5 dk, Adım 3 4 dk, Adım 4 8 dk (image çekme dahil), Adım 5 8 dk, Adım 6 3 dk, Adım 7 4 dk, Adım 8 3 dk.
- **En çok takılınan yer:** Adım 5'teki yama dosyası (girinti) ve `oc set env --from`'u yeniden çalıştırmayı unutmak. Yama dosyasını sınıfla birlikte satır satır okuyun: "Burada parola var mı?"
- **Vurgulanacak noktalar:** (1) `WaitForFirstConsumer`'da `Pending` normaldir. (2) Veritabanı = tek kopya + `Recreate` + PVC. (3) `oc rollout pause/resume` birden çok değişikliği tek rollout'ta toplar. (4) PVC verinin Pod'dan uzun yaşamasını sağlar ama yedek değildir.
- **Sınıfa sorular:** "PVC'yi silersek notlara ne olur? ENV-00'da ve ENV-01'de cevap aynı mı?" (`reclaimPolicy` farkı.) "Veritabanını iki kopyaya çıkarsak ne olurdu?"
- **Ortam:** `registry.redhat.io/rhel9/postgresql-16:9.9` image'ını ders öncesi bir kez çekin (ENV-01'de eğitmen kümesinde bir deneme Pod'u). Sandbox'ta image çekme süresini ve StorageClass bilgisini ilk provada not edin.
- **ENV-01 sıfırlama:** Silinen PVC'lerin `Released` PV'lerini `kubeadmin` ile temizleyin; yoksa VM diski dolar.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: ENV-00 ve ENV-01, OpenShift Local 2.64.0 / OpenShift 4.22.14) |
| Ürün sürümleri | `v1` `PersistentVolumeClaim`, `Secret`; `apps/v1` `Deployment`; `registry.redhat.io/rhel9/postgresql-16:9.9` |
| Kanıt | — (`evidence/LAB-08-02/` henüz yok) |
| Statik kontrol | OpenShift Local sınıfının adı, `WaitForFirstConsumer` ve `Retain` değeri `crc-org/snc` `release-4.22` ve `release-5.0` kaynağından; `oc patch --patch-file` ve varsayılan `strategic` türü `kubectl` 1.35 kaynağından; `oc set volume` PVC bayrakları `openshift/oc` `release-4.22` kaynağından; Sandbox depolama kotası `host-operator` şablonundan doğrulandı. `notes-app` manifest'leri `STATICALLY_VALIDATED` (YAML ayrıştırma, `notes-app` README bölüm 14) |
| Açık engeller | Bütün çıktılar örnektir. Doğrulanmalı: Sandbox'taki varsayılan StorageClass, bağlama modu ve `reclaimPolicy`; `oc get storageclass` izninin Sandbox'ta olup olmadığı; PostgreSQL image'ının Sandbox ve ENV-01'de çekilmesi ve rastgele UID ile hostpath volume'de açılması; log satırlarının tam metni. (`oc exec … psql`'in parolasız yerel bağlantısı image kaynağından doğrulandı: `PGUSER=postgres` + yerel soket.) |

## Kaynaklar

- Kalıcı depolamayı anlama: `openshift/openshift-docs`, `enterprise-4.22`, `storage/understanding-persistent-storage.adoc` — 2026-12-08
- `oc set volume`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/volume.go> — 2026-12-08
- `kubectl patch` (`--patch-file`, `--type`): <https://github.com/kubernetes/kubernetes/blob/release-1.35/staging/src/k8s.io/kubectl/pkg/cmd/patch/patch.go> — 2026-12-08
- OpenShift Local depolama sınıfı: <https://github.com/crc-org/snc/blob/release-4.22/kubevirt-hostpath-provisioner-csi/csi-sc.yaml> — 2026-12-08
- Sandbox kotası: <https://github.com/codeready-toolchain/host-operator/blob/master/deploy/templates/nstemplatetiers/base1ns/ns_dev.yaml> — 2026-12-08
- PostgreSQL image'ı (ortam değişkenleri, veri dizini): <https://github.com/sclorg/postgresql-container> — 2026-12-08
- `notes-app` manifest'leri: [`applications/notes-app/deploy/manifests/`](../../../applications/notes-app/deploy/manifests/)
