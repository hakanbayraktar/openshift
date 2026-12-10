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
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Sınıf `crc-csi-hostpath-provisioner`: `WaitForFirstConsumer`, `reclaimPolicy: Retain` (silinen PVC'lerin PV'leri `Released` kalır; temizlik `kubeadmin` işidir). Adım 1–8 ve Challenge 1 GCP VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0). |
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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
{"id": 1, "text": "bu not kaybolacak", "created_at": "2026-12-10T15:16:58Z"}
deployment.apps/notes-api restarted
Waiting for deployment "notes-api" rollout to finish: 1 old replicas are pending termination...
deployment "notes-api" successfully rolled out
[]
```

![LAB-08-02 Adım 1: bellek içi depo](images/LAB-08-02-adim-1.png)

**Görüntüde neye bakmalısınız?** (Provada yeniden başlatmadan önce notun gerçekten eklendiğini göstermek için bir `curl … /api/notes` daha çalıştırıldı.)

1. **1 numaralı çerçeve** — Not eklendi (`id: 1`).
2. **2 numaralı çerçeve** — Yeniden başlatmadan önce liste notu içeriyor.
3. **3 numaralı çerçeve** — Yeniden başlatmadan sonra liste boş: not eski Pod'un belleğindeydi.

> **Not — Provadan:** Bu adımı LAB-08-01'in son rollout'unun hemen ardından (aynı saniyede) çalıştırırsanız ilk `curl` `503 Application is not available` HTML sayfası döndürebilir: Deployment'ta henüz readiness probe yok ve yeni Pod portunu birkaç saniye sonra açar (LAB-08-01 Başlangıç durumu notu). Birkaç saniye bekleyip tekrarlayın.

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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ENV-01):**

```text
NAME                                     PROVISIONER                        RECLAIMPOLICY   VOLUMEBINDINGMODE      ALLOWVOLUMEEXPANSION   AGE
crc-csi-hostpath-provisioner (default)   kubevirt.io.hostpath-provisioner   Retain          WaitForFirstConsumer   false                  38d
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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ENV-01):**

```text
persistentvolumeclaim/notes-db created
NAME       STATUS    VOLUME   CAPACITY   ACCESS MODES   STORAGECLASS                   VOLUMEATTRIBUTESCLASS   AGE
notes-db   Pending                                      crc-csi-hostpath-provisioner   <unset>                 0s
...
Used By:       <none>
Events:
  Type    Reason                Age   From                         Message
  ----    ------                ----  ----                         -------
  Normal  WaitForFirstConsumer  0s    persistentvolume-controller  waiting for first consumer to be created before binding
```

![LAB-08-02 Adım 2 ve 3: depolama ortamı ve PVC isteği](images/LAB-08-02-adim-2-3.png)

**Görüntüde neye bakmalısınız?** (`cat` ile gösterilen PVC dosyası ve `describe` çıktısının bir kısmı yer kazanmak için gösterilmedi.)

1. **1 numaralı çerçeve** — Tek sınıf ve varsayılan: `crc-csi-hostpath-provisioner`, `Retain`, `WaitForFirstConsumer`, genişletme yok (`false`).
2. **2 numaralı çerçeve** — ENV-01'de `storage` kotası yok; `NotFound` beklenen sonuçtur.
3. **3 numaralı çerçeve** — PVC `Pending`, `VOLUME` ve `CAPACITY` boş.
4. **4 numaralı çerçeve** — Nedeni event'te: `WaitForFirstConsumer`, yani PVC'yi kullanacak bir Pod bekleniyor.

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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; aynı durumun tekrarlanan satırları teke indirildi):**

```text
NAME                       READY   STATUS    RESTARTS   AGE
notes-db-6998d788f-ff8sn   0/1     Pending   0          0s
notes-db-6998d788f-ff8sn   0/1     ContainerCreating   0          1s
notes-db-6998d788f-ff8sn   0/1     Running             0          18s
notes-db-6998d788f-ff8sn   1/1     Running             0          29s
```

![LAB-08-02 Adım 4: veritabanı Deployment'ı ve Service'i](images/LAB-08-02-adim-4a.png)

**Görüntüde neye bakmalısınız?** (İzleme `timeout 150` ile sınırlandı; siz `Ctrl+C` ile çıkarsınız.)

1. **1 numaralı çerçeve** — Pod `Pending` olarak doğdu; bu anda zamanlayıcı Pod'u node'a yerleştiriyor ve `WaitForFirstConsumer` sayesinde disk o node'da oluşturuluyor.
2. **2 numaralı çerçeve** — 18. saniyede `Running`, 29. saniyede `1/1`: image çekme 15,7 sn sürdü (`Successfully pulled image "registry.redhat.io/rhel9/postgresql-16:9.9" in 15.685s`), ilklendirme (`initdb`) ve readiness probe'u geri kalan süreyi aldı.

Şimdi PVC'ye bakın:

```bash
oc get pvc notes-db
oc describe pvc notes-db | tail -n 6
oc logs deployment/notes-db | tail -n 5
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ilk komut):**

```text
NAME       STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS                   VOLUMEATTRIBUTESCLASS   AGE
notes-db   Bound    pvc-c8cd796e-cebf-459d-81d8-65dd478b4bc3   79Gi       RWO            crc-csi-hostpath-provisioner   <unset>                 2m31s
```

> **Dikkat — `CAPACITY` 1Gi değil:** PVC 1 GiB istedi ama ENV-01'de `CAPACITY` sütunu `79Gi` gösterir. OpenShift Local'ın hostpath sağlayıcısı (provisioner) her PV'yi, verinin durduğu diskin toplam boyutuyla oluşturur; boyut sınırı uygulamaz. Yani bu sütun burada "size ayrılan alan"ı değil, paylaşılan diskin boyutunu söyler (provadaki VM'de 79 GiB; sizin değeriniz diskinize göre farklıdır). Kotalar ise PVC'nin **isteğini** (`spec.resources.requests.storage: 1Gi`) sayar. Sandbox gibi gerçek bir depolama sağlayıcısında `CAPACITY` istenen boyuta eşit veya biraz büyük olur.

![LAB-08-02 Adım 4: PVC bağlandı, veritabanı açıldı](images/LAB-08-02-adim-4b.png)

**Görüntüde neye bakmalısınız?** (`describe` çıktısının sütunları daraltıldı, uzun ileti kısaltıldı.)

1. **1 numaralı çerçeve** — PVC `Bound`, bir PV'ye (`pvc-c8cd…`) bağlı; erişim modu `RWO`. `CAPACITY` için yukarıdaki nota bakın.
2. **2 numaralı çerçeve** — Sağlayıcı diski Pod zamanlandıktan sonra oluşturdu: `ProvisioningSucceeded`.
3. **3 numaralı çerçeve** — Veritabanı ilk açılışta `initdb` için geçici bir sunucu açıp kapattı (`server stopped`), sonra asıl sunucuyu başlattı (`Starting server...`). Bu image sonraki logları dosyaya yazar (`redirecting log output to logging collector process`); bu yüzden `oc logs`'ta "bağlantı kabul ediyor" gibi bir satır görmezsiniz. Hazır olup olmadığını `READY 1/1` söyler.

**Doğrulama:** PVC `Bound`, bir PV'ye bağlı; `notes-db` Pod'u `1/1 Running`. Logun sonunda `Starting server...` ve logların dosyaya yönlendirildiğini söyleyen satırlar var.

> **Prova gözlemi (ENV-01):** Veritabanı Pod'u rastgele UID ile (`uid=1001290000`) çalıştı; `/var/lib/pgsql/data` dizini `drwxrwsr-x root 1001290000` (grup = `fsGroup`) ve içindeki `userdata` dizini Pod'un UID'sine ait. Hostpath volume'de izin sorunu çıkmadı.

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
- `--list` artık beş ConfigMap ve üç Secret kaynaklı değişken göstermelidir. Stratejik birleştirme yeni girdileri listenin **başına** ekler; bu yüzden Secret'tan gelen üç satır üstte görünür. Sıra işlevi etkilemez.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `--list`):**

```text
# deployments/notes-api, container notes-api
# POSTGRESQL_USER from secret notes-db, key database-user
# POSTGRESQL_PASSWORD from secret notes-db, key database-password
# POSTGRESQL_DATABASE from secret notes-db, key database-name
# APP_ENV from configmap notes-api, key APP_ENV
# LOG_LEVEL from configmap notes-api, key LOG_LEVEL
# MAX_NOTE_LENGTH from configmap notes-api, key MAX_NOTE_LENGTH
# POSTGRESQL_HOST from configmap notes-api, key POSTGRESQL_HOST
# POSTGRESQL_PORT from configmap notes-api, key POSTGRESQL_PORT
```

![LAB-08-02 Adım 5: değişiklikleri biriktirme](images/LAB-08-02-adim-5a.png)

**Görüntüde neye bakmalısınız?** (Yama dosyasını yazan `cat > … <<'EOF'` komutunun içeriği yukarıda; görüntüde tek satıra indirildi.)

1. **1 numaralı çerçeve** — `paused`: bundan sonraki değişiklikler rollout başlatmaz.
2. **2 numaralı çerçeve** — Yamanın eklediği üç Secret değişkeni; değerleri değil, Secret adı ve anahtarı yazıyor.
3. **3 numaralı çerçeve** — `oc set env --from`'u yeniden çalıştırdığınız için iki yeni ConfigMap anahtarı da geldi.

Şimdi rollout'u devam ettirin:

```bash
oc rollout resume deployment/notes-api
oc rollout status deployment/notes-api --timeout=180s
oc logs deployment/notes-api | grep -i storage
```

**Açıklama:** `oc rollout resume` biriken değişikliklerle **tek** bir yeni ReplicaSet açar. Log satırı API'nin hangi depoyu kullandığını yazar; parola yerine yalnızca sunucu, veritabanı ve kullanıcı adı görünür. Satır iki kez görünebilir: gunicorn'un iki işçi süreci (worker) uygulamayı ayrı ayrı yükler ve her biri bir satır yazar.

> **Dikkat — `Found 2 pods`:** `oc rollout status` biter bitmez `oc logs deployment/notes-api` çalıştırırsanız `Found 2 pods, using pod/…` satırını görebilirsiniz. O anda eski Pod henüz kapanmaktadır ve `oc logs deployment/…` iki Pod'dan birini seçer; provada seçilen eski Pod'du ve log `storage: in-memory` dedi. Birkaç saniye bekleyip komutu tekrarlayın; tek Pod kaldığında bu satır çıkmaz.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; birkaç saniye sonra):**

```text
2026-12-10 15:17:07,034 INFO notes_api: notes-api v1 (env=dev-2) starting on notes-api-677bb846b8-xcltb; storage: postgresql (host=notes-db port=5432 dbname=notes user=notes)
2026-12-10 15:17:07,071 INFO notes_api: notes-api v1 (env=dev-2) starting on notes-api-677bb846b8-xcltb; storage: postgresql (host=notes-db port=5432 dbname=notes user=notes)
```

![LAB-08-02 Adım 5: rollout'u sürdürme ve depo türü](images/LAB-08-02-adim-5b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `resumed`: biriken değişiklikler tek rollout'ta uygulandı.
2. **2 numaralı çerçeve** — Hemen çalıştırılan `oc logs` kapanmakta olan eski Pod'u seçti (`Found 2 pods`) ve `storage: in-memory` gösterdi. Bu bir hata değil, zamanlama meselesidir.
3. **3 numaralı çerçeve** — Birkaç saniye sonra tek Pod kaldı: `storage: postgresql (host=notes-db … user=notes)`. Parola logda yok.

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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
{"status": "ready", "store": "postgresql"}
{"app": "notes-api", "version": "v1", "env": "dev-2", "hostname": "notes-api-7dd685d97-slswm", "store": "postgresql"}
{"id": 1, "text": "bu not kalici", "created_at": "2026-12-10T15:13:38Z"}
{"id": 2, "text": "ikinci kalici not", "created_at": "2026-12-10T15:13:38Z"}
[{"id": 1, "text": "bu not kalici", …}, {"id": 2, "text": "ikinci kalici not", …}]
```

Notları veritabanının kendisinde de görün:

```bash
oc exec deployment/notes-db -- bash -c 'psql -d "$POSTGRESQL_DATABASE" -c "SELECT id, text FROM notes ORDER BY id;"'
```

**Açıklama:** `psql`'i veritabanı container'ının içinde, yerel soket üzerinden çalıştırır. Tek tırnak içindeki `$POSTGRESQL_DATABASE` sizin terminalinizde değil, container'da açılır (Secret'tan gelen değer). Kullanıcı adı vermediğiniz hâlde bağlantı çalışır: image'da `PGUSER=postgres` ortam değişkeni tanımlıdır ve image'ın yapılandırması container içindeki yerel soket bağlantısını parolasız kabul eder (sclorg `postgresql-container` kaynağından; provada canlı görüldü).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
 id |       text
----+-------------------
  1 | bu not kalici
  2 | ikinci kalici not
(2 rows)
```

![LAB-08-02 Adım 6: uygulama veritabanını kullanıyor](images/LAB-08-02-adim-6.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `/readyz` veritabanını denedi ve `ready` döndü.
2. **2 numaralı çerçeve** — `/api/version` `"store": "postgresql"` diyor.
3. **3 numaralı çerçeve** — Aynı iki not veritabanının tablosunda; `psql` kullanıcı adı ve parola sormadı.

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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
[{"id": 1, "text": "bu not kalici", …}, {"id": 2, "text": "ikinci kalici not", …}]
NAME       STATUS   VOLUME                                     CAPACITY   ACCESS MODES   ...
notes-db   Bound    pvc-c8cd796e-cebf-459d-81d8-65dd478b4bc3   79Gi       RWO            ...
```

![LAB-08-02 Adım 7: Pod'lar yeniden oluştu, veri kaldı](images/LAB-08-02-adim-7.png)

**Görüntüde neye bakmalısınız?** (Provada PV adını önceden görmek için bir `oc get pvc … -o custom-columns` komutu eklendi; izleme `timeout 60` ile sınırlandı.)

1. **1 numaralı çerçeve** — API yeniden oluşturulduktan sonra iki not duruyor.
2. **2 numaralı çerçeve** — Silmeden önce PVC'nin bağlı olduğu PV: `pvc-c8cd…`.
3. **3 numaralı çerçeve** — Yeni veritabanı Pod'u (`…-kbj5s`) 12 saniyede `1/1`: aynı PVC'yi bağladı, `initdb` gerekmedi.
4. **4 numaralı çerçeve** — Veritabanı Pod'u yenilendikten sonra da iki not duruyor.
5. **5 numaralı çerçeve** — PVC hâlâ aynı PV'ye bağlı.

**Doğrulama:** İki not, hem API hem veritabanı Pod'u yeniden oluşturulduktan sonra duruyor. PVC aynı PV'ye (`VOLUME` sütunu değişmedi) bağlı.

### Adım 8 — `Recreate` stratejisini gözleyin

```bash
oc get deployment notes-db -o jsonpath='{.spec.strategy}{"\n"}'
oc rollout restart deployment/notes-db
oc get pods -l app.kubernetes.io/name=notes-db -w
```

**Açıklama:** `Recreate`'te eski Pod önce `Terminating` olur ve tamamen gider; ancak ondan sonra yeni Pod `Pending`/`ContainerCreating` olarak görünür. RollingUpdate'te (M07) bunun tersini görmüştünüz: önce yeni Pod gelir. Aradaki süre veritabanının kesinti süresidir. Yeni Pod `1/1` olunca `Ctrl+C`.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; tekrarlanan satırlar teke indirildi):**

```text
{"type":"Recreate"}
deployment.apps/notes-db restarted
NAME                       READY   STATUS        RESTARTS   AGE
notes-db-6998d788f-kbj5s   1/1     Terminating   0          72s
notes-db-6998d788f-kbj5s   0/1     Completed     0          72s
notes-db-c68cb7c8d-cr6c6   0/1     Pending       0          0s
notes-db-c68cb7c8d-cr6c6   0/1     ContainerCreating   0          0s
notes-db-c68cb7c8d-cr6c6   0/1     Running             0          1s
notes-db-c68cb7c8d-cr6c6   1/1     Running             0          12s
```

![LAB-08-02 Adım 8: Recreate](images/LAB-08-02-adim-8.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Strateji `Recreate`.
2. **2 numaralı çerçeve** — Eski Pod önce `Completed` oldu (PostgreSQL düzgün kapandı), yeni Pod ancak ondan sonra `Pending` olarak doğdu.
3. **3 numaralı çerçeve** — Yeni Pod 12 saniyede hazır; veritabanının kesintisi yaklaşık 13 saniye sürdü.

**Doğrulama:** Eski ve yeni veritabanı Pod'u hiçbir an aynı anda `Running` değildi. Notlar hâlâ duruyor (`curl … /api/notes`).

> **Uyarı:** Bu Deployment'ı **asla** `--replicas=2` ile ölçeklemeyin. OpenShift Local tek node'dur ve RWO bir node sınırıdır; iki PostgreSQL süreci aynı veri dizinine yazıp veritabanını bozabilir (ders notu 5.3.3).

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| PVC bağlı | `oc get pvc notes-db` | `Bound`, `RWO`; `CAPACITY` ENV-01'de diskin boyutunu gösterir (provada `79Gi`), gerçek sağlayıcıda `1Gi` |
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
| `oc logs deployment/notes-api` önce `Found 2 pods, using pod/…` yazıyor ve log `in-memory` diyor | Rollout yeni bitti; eski Pod kapanırken `oc logs` onu seçti (provada görüldü) | Birkaç saniye bekleyip komutu tekrarlayın; `oc get pods -l deployment=notes-api` ile tek Pod kaldığını görün |
| `oc get pvc` `CAPACITY` sütununda `1Gi` yerine çok büyük bir değer (ör. `79Gi`) | ENV-01'in hostpath sağlayıcısı PV'yi diskin boyutuyla oluşturur | Beklenen davranış (Adım 4 notu); kota isteği (`1Gi`) sayar |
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
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): ENV-01 yolu geçti (Adım 1–8, Challenge 1). Adım 1 bir kez daha, insan hızında çalıştırıldı (ilk denemede bir önceki rollout'a çok yakın gönderilen istek `503` aldı). Challenge 2–3 ve Temizlik çalıştırılmadı (lab LAB-08-03'e devam etti; nesneler modül sonunda LAB-08-05'in Temizlik bölümüyle silindi, `lab08-notes` projesi LAB-08-06 gösterimi için bırakıldı; kalan `Released` PV'ler için `../evidence/README.md`). ENV-00 (Sandbox) prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `developer` |
| Ürün sürümleri | `v1` `PersistentVolumeClaim`, `Secret`; `apps/v1` `Deployment`; `registry.redhat.io/rhel9/postgresql-16:9.9` |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-08-02-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | OpenShift Local sınıfının adı, `WaitForFirstConsumer` ve `Retain` değeri `crc-org/snc` `release-4.22` ve `release-5.0` kaynağından; `oc patch --patch-file` ve varsayılan `strategic` türü `kubectl` 1.35 kaynağından; `oc set volume` PVC bayrakları `openshift/oc` `release-4.22` kaynağından; Sandbox depolama kotası `host-operator` şablonundan doğrulandı. `notes-app` manifest'leri `STATICALLY_VALIDATED` (YAML ayrıştırma, `notes-app` README bölüm 14) |
| Provada kapanan maddeler | `registry.redhat.io/rhel9/postgresql-16:9.9` kümenin pull secret'ıyla çekildi (15,7 sn); rastgele UID ile hostpath volume'de açıldı (`1/1` 29 sn); `oc exec … psql` parolasız çalıştı; API log satırının tam metni; `Recreate`'te eski Pod `Completed` olduktan sonra yeni Pod doğdu; PVC `Pending` → `Bound` event'leri |
| Provada farklı çıkan | `oc get pvc` `CAPACITY` sütunu `1Gi` değil `79Gi` (hostpath sağlayıcısı diskin boyutunu yazar); veritabanı logunda "bağlantı kabul ediyor" satırı yok (image logları dosyaya yönlendirir); `--list` çıktısında Secret değişkenleri üstte; rollout'un hemen ardından `oc logs deployment/…` eski Pod'u seçebilir (`Found 2 pods`). Metin bunlara göre düzeltildi |
| Açık engeller | Doğrulanmalı (ENV-00): Sandbox'taki varsayılan StorageClass, bağlama modu ve `reclaimPolicy`; `oc get storageclass` izni; PostgreSQL image'ının Sandbox'ta çekilmesi |

## Kaynaklar

- Kalıcı depolamayı anlama: `openshift/openshift-docs`, `enterprise-4.22`, `storage/understanding-persistent-storage.adoc` — 2026-12-08
- `oc set volume`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/volume.go> — 2026-12-08
- `kubectl patch` (`--patch-file`, `--type`): <https://github.com/kubernetes/kubernetes/blob/release-1.35/staging/src/k8s.io/kubectl/pkg/cmd/patch/patch.go> — 2026-12-08
- OpenShift Local depolama sınıfı: <https://github.com/crc-org/snc/blob/release-4.22/kubevirt-hostpath-provisioner-csi/csi-sc.yaml> — 2026-12-08
- Sandbox kotası: <https://github.com/codeready-toolchain/host-operator/blob/master/deploy/templates/nstemplatetiers/base1ns/ns_dev.yaml> — 2026-12-08
- PostgreSQL image'ı (ortam değişkenleri, veri dizini): <https://github.com/sclorg/postgresql-container> — 2026-12-08
- `notes-app` manifest'leri: [`applications/notes-app/deploy/manifests/`](../../../applications/notes-app/deploy/manifests/)
