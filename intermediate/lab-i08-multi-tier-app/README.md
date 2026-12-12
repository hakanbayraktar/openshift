# I08 — Veritabanlı Çok Katmanlı Uygulama

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `openssl`, tarayıcı; `applications/notes-app` (ön yüz + API + PostgreSQL 16) | 443 (Route, edge TLS) |

## Amaç

- Gerçek bir uygulamayı katman katman kurmak: veritabanı, API, ön yüz.
- Veritabanı parolasını Secret'ta tutup iki katmana aynı Secret'tan vermek.
- API'yi Git'ten S2I ile build edip veritabanına bağlamak.
- Readiness'ın, veritabanı yokken API'yi trafikten çektiğini görmek.
- Pod silinse de verinin PVC'de kaldığını doğrulamak.

## Ön Koşullar

- B08, B09, B10 ve B11 tamamlanmış olmalı (S2I, Secret, PVC, probe).

## Mimari ve Çalışma Modeli

Tarayıcı yalnız ön yüzü görür. Ön yüz `/api/*` isteklerini cluster içinde `notes-api` Service'ine iletir. API notları PostgreSQL'e yazar. Veritabanına Route yoktur; yalnız cluster içinden erişilir.

```mermaid
flowchart LR
    B["Tarayıcı"] -->|HTTPS| R["Route notes-frontend<br/>edge TLS"]
    R --> F["notes-frontend<br/>(S2I)"]
    F -->|/api/*| A["notes-api x2<br/>(S2I)"]
    A -->|5432| D["notes-db<br/>PostgreSQL 16"]
    D --- P[("PVC notes-db")]
    S["Secret notes-db"] -.-> A
    S -.-> D
```

## Adım Adım Uygulama Rehberi

### 1. Proje

```bash
cd ~/openshift/intermediate/lab-i08-multi-tier-app
```

```bash
oc new-project i08-notes
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

### 2. Veritabanı Katmanı

```bash
oc create secret generic notes-db --from-literal=USER=notes --from-literal=DATABASE=notes --from-literal=PASSWORD=$(openssl rand -hex 12)
```

Parola rastgele üretilir ve yalnız Secret'ta durur; ekrana basılmaz.

```bash
cat starter/notes-db.yaml
```

Tek dosyada üç nesne:

- `PersistentVolumeClaim notes-db`: 1 GiB disk.
- `Deployment notes-db`: Red Hat PostgreSQL 16 image'ı. `envFrom` ve `prefix: POSTGRESQL_` ile Secret'taki `USER` anahtarı `POSTGRESQL_USER` olur. `strategy: Recreate`: tek Pod'a bağlanabilen (ReadWriteOnce) disk, eski Pod kapanmadan yenisine verilmez.
- `Service notes-db`: 5432 portu, yalnız cluster içi.

```bash
oc apply -f starter/notes-db.yaml
```

```bash
oc rollout status deployment/notes-db --timeout=300s
```

```bash
oc get pvc,pods
```

Beklenen:

```text
NAME                             STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS                   VOLUMEATTRIBUTESCLASS   AGE
persistentvolumeclaim/notes-db   Bound    pvc-d85e9afb-919d-42c6-9a71-8c234da70658   79Gi       RWO            crc-csi-hostpath-provisioner   <unset>                 13s

NAME                            READY   STATUS    RESTARTS   AGE
pod/notes-db-74b6f48cb4-nndvq   1/1     Running   0          13s
```

OpenShift Local'ın depolama sağlayıcısı istenen 1 GiB yerine diskin tamamını gösterir; gerçek kümelerde `1Gi` görürsünüz.

```bash
oc exec deploy/notes-db -- env | grep ^POSTGRESQL_ | cut -d= -f1
```

Beklenen:

```text
POSTGRESQL_PASSWORD
POSTGRESQL_USER
POSTGRESQL_DATABASE
POSTGRESQL_VERSION
POSTGRESQL_PREV_VERSION
```

İlk üçü Secret'tan geldi. `cut` yalnız adları bırakır, değerleri göstermez.

```bash
oc exec deploy/notes-db -- psql -d notes -c 'select version();'
```

Beklenen (ilk satır):

```text
 PostgreSQL 16.16 on x86_64-redhat-linux-gnu, compiled by gcc (GCC) 11.5.0 20240719 (Red Hat 11.5.0-17), 64-bit
```

### 3. API Katmanı

```bash
oc new-app python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api -l app.kubernetes.io/part-of=notes-app
```

- `python:3.12-ubi9~<repo>`: Python 3.12 builder image'ıyla S2I build.
- `--context-dir`: Depoda kodun bulunduğu klasör.
- `-l app.kubernetes.io/part-of=notes-app`: Bütün nesnelere etiket; Console'un Topology görünümü bu etiketle katmanları tek grupta toplar.

Beklenen (son satırlar):

```text
--> Creating resources with label app.kubernetes.io/part-of=notes-app ...
    imagestream.image.openshift.io "notes-api" created
    buildconfig.build.openshift.io "notes-api" created
    deployment.apps "notes-api" created
    service "notes-api" created
--> Success
```

```bash
oc logs -f bc/notes-api
```

Build 1–3 dakika sürer. `Push successful` satırında log kendiliğinden biter.

```bash
oc rollout status deployment/notes-api --timeout=300s
```

```bash
oc exec deploy/notes-api -- curl -s --retry 5 --retry-connrefused localhost:8080/api/version
```

Beklenen:

```text
{"app": "notes-api", "version": "v1", "env": "local", "hostname": "notes-api-6d9df85995-shrkt", "store": "memory"}
```

`"store": "memory"`: API veritabanını bilmiyor; notları bellekte tutar, Pod yeniden başlayınca kaybolur. Logunda da bu yazar:

```bash
oc logs deploy/notes-api | grep WARNING
```

Beklenen:

```text
2026-12-12 10:06:55,943 WARNING notes_api: DATABASE_URL and POSTGRESQL_HOST are not set: using the in-memory store; notes are lost on restart and not shared between replicas
```

### 4. API'yi Veritabanına Bağlama

```bash
oc set env deployment/notes-api --from=secret/notes-db --prefix=POSTGRESQL_
```

```bash
oc set env deployment/notes-api POSTGRESQL_HOST=notes-db
```

İki ayrı komut gerekir: `--prefix` aynı komuttaki düz değişkenlere de eklenir ve `POSTGRESQL_POSTGRESQL_HOST` oluşur.

```bash
oc set env deployment/notes-api --list
```

Beklenen:

```text
# deployments/notes-api, container notes-api
# POSTGRESQL_DATABASE from secret notes-db, key DATABASE
# POSTGRESQL_PASSWORD from secret notes-db, key PASSWORD
# POSTGRESQL_USER from secret notes-db, key USER
POSTGRESQL_HOST=notes-db
```

Parola Deployment'a kopyalanmadı; Deployment yalnız Secret'a işaret ediyor.

```bash
oc set probe deployment/notes-api --readiness --get-url=http://:8080/readyz
```

`/readyz`, API veritabanına ulaşamazsa hata döner. Böylece veritabanı yokken API trafik almaz.

```bash
oc rollout status deployment/notes-api --timeout=300s
```

```bash
oc exec deploy/notes-api -- curl -s localhost:8080/api/version
```

Beklenen:

```text
{"app": "notes-api", "version": "v1", "env": "local", "hostname": "notes-api-847544cb6f-wmcp5", "store": "postgresql"}
```

### 5. Ön Yüz Katmanı ve Route

```bash
oc new-app python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/frontend --name=notes-frontend -l app.kubernetes.io/part-of=notes-app
```

```bash
oc logs -f bc/notes-frontend
```

```bash
oc rollout status deployment/notes-frontend --timeout=300s
```

```bash
oc create route edge notes-frontend --service=notes-frontend
```

`edge`: TLS router'da sonlanır, router'dan Pod'a HTTP gider (B06).

```bash
HOST=$(oc get route notes-frontend -o jsonpath='{.spec.host}')
```

```bash
curl -sk -X POST https://$HOST/api/notes -H 'Content-Type: application/json' -d '{"text": "first note"}'
```

Beklenen:

```text
{"id": 1, "text": "first note", "created_at": "2026-12-12T10:08:17Z"}
```

```bash
curl -sk -X POST https://$HOST/api/notes -H 'Content-Type: application/json' -d '{"text": "second note"}'
```

```bash
curl -sk https://$HOST/api/notes
```

Beklenen:

```text
[{"id": 1, "text": "first note", "created_at": "2026-12-12T10:08:17Z"}, {"id": 2, "text": "second note", "created_at": "2026-12-12T10:08:17Z"}]
```

İstek ön yüze geldi, ön yüz API'ye iletti, API PostgreSQL'e yazdı. Veritabanında görün:

```bash
oc exec deploy/notes-db -- psql -d notes -c 'select * from notes;'
```

Beklenen:

```text
 id |    text     |          created_at
----+-------------+-------------------------------
  1 | first note  | 2026-12-12 10:08:17.432702+00
  2 | second note | 2026-12-12 10:08:17.492702+00
(2 rows)
```

### 6. Tarayıcıda Uygulama

```bash
echo https://$HOST
```

Adresi tarayıcıda açın. Sertifika uyarısını geçin (OpenShift Local'ın kendi imzalı sertifikası). Bir not yazıp **Ekle**'ye basın.

```bash
oc scale deployment/notes-api --replicas=2
```

Sayfada **Sürümü 2 saniyede bir yenile** kutusunu işaretleyin ve 10 saniye bekleyin.

![notes-app: iki API Pod'u aynı veritabanını kullanıyor](images/01-notes-app.png)

1. Sürüm rozetleri: ön yüz `v1`, yanıtı veren API Pod'u, `store postgresql`.
2. İki komutla eklenen not ve tarayıcıdan eklenen üçüncü not.
3. `Yanıtlar`: İstekleri iki farklı API Pod'u karşıladı. Notlar ikisinde de aynı, çünkü veri Pod'da değil, veritabanında.

### 7. Aynısı Web Console'da

Komutla kurduğunuz üç katmanı Console'da görün. Önce Topology'nin katmanlar arasına ok çizmesi için bağlantıları not (annotation) olarak ekleyin:

```bash
oc annotate deployment/notes-frontend app.openshift.io/connects-to='[{"apiVersion":"apps/v1","kind":"Deployment","name":"notes-api"}]'
```

```bash
oc annotate deployment/notes-api app.openshift.io/connects-to='[{"apiVersion":"apps/v1","kind":"Deployment","name":"notes-db"}]'
```

Bu not yalnız görsel içindir; ağ trafiğine etkisi yoktur.

Console'da sol menüden **Workloads → Topology**'yi açın, üstten **Project: i08-notes**'u seçin.

![Topology: notes-app grubu](images/02-console-topology.png)

1. `notes-app` uygulama grubu. `-l app.kubernetes.io/part-of=notes-app` etiketi üç Deployment'ı tek kutuda topladı.
2. `connects-to` notunun çizdiği ok: `notes-api` → `notes-db`.
3. Route simgesi. Tıklayınca uygulama yeni sekmede açılır (6. adımdaki adres).

`notes-db` simgesindeki fil, `starter/notes-db.yaml` içindeki `app.openshift.io/runtime: postgresql` etiketinden gelir.

`notes-api` dairesine tıklayın, sağdaki panelde **Resources** sekmesini açın:

![notes-api kaynakları](images/03-console-api-resources.png)

1. **Pods**: Çalışan Pod ve **View logs** (`oc logs` karşılığı).
2. **Builds**: S2I BuildConfig'i, tamamlanan build ve **Start Build** (`oc start-build` karşılığı).
3. **Services**: `notes-api` Service'i, 8080 → 8080.

Son olarak sol menüden **Workloads → Secrets → notes-db**'yi açın ve sayfayı aşağı kaydırın:

![notes-db Secret'ı](images/04-console-secret.png)

1. Üç anahtar: `DATABASE`, `PASSWORD`, `USER`. Değerler gizlidir.
2. **Reveal values** değerleri açar. Bu projede yetkisi olan herkes parolayı görebilir; Secret şifreleme değil, erişim denetimidir.

### 8. Veritabanı Yokken

```bash
oc scale deployment/notes-db --replicas=0
```

30 saniye kadar bekleyin (readiness 10 saniyede bir, 3 hatada Pod'u hazır değil sayar).

```bash
oc get pods -l deployment=notes-api
```

Beklenen:

```text
NAME                         READY   STATUS    RESTARTS   AGE
notes-api-847544cb6f-t7kwn   0/1     Running   0          82s
notes-api-847544cb6f-wmcp5   0/1     Running   0          2m33s
```

Pod'lar çalışıyor ama hazır değil (`0/1`); Service onlara trafik göndermez.

```bash
curl -sk -w '\n%{http_code}\n' https://$HOST/api/notes
```

Beklenen:

```text
{"error": "notes-api unreachable", "api_url": "http://notes-api:8080"}
502
```

Ön yüz ayakta (sayfa açılır), ama arkasında hazır API yok.

```bash
oc scale deployment/notes-db --replicas=1
```

```bash
oc rollout status deployment/notes-db --timeout=200s
```

```bash
oc wait --for=condition=Available deployment/notes-api --timeout=120s
```

### 9. Veri Kalıcılığı

```bash
oc delete pod -l app=notes-db
```

```bash
oc rollout status deployment/notes-db --timeout=200s
```

```bash
curl -sk --retry 10 --retry-delay 3 --retry-all-errors -f https://$HOST/api/notes
```

Beklenen:

```text
[{"id": 1, "text": "first note", "created_at": "2026-12-12T10:08:17Z"}, {"id": 2, "text": "second note", "created_at": "2026-12-12T10:08:17Z"}, {"id": 3, "text": "third note from the browser", "created_at": "2026-12-12T10:49:27Z"}]
```

Veritabanı Pod'u ikinci kez yeniden açıldı (7. adımda ölçekleyerek, şimdi silerek); notlar PVC'de durduğu için hepsi yerinde.

### 10. Kendiniz Deneyin

1. `notes-db` Secret'ındaki `PASSWORD`'ü yeni rastgele bir değerle değiştirin (`oc set data`) ve yalnız `notes-api`'yi yeniden başlatın. Yeni Pod neden hazır olmuyor, uygulama neden hâlâ yanıt veriyor? Nedeni API logunda bulun. Hangi Deployment'ı da yeniden başlatmanız gerekiyor? Deneyip tahmininizi doğrulayın.
2. `notes-api`'deki `POSTGRESQL_HOST` değişkenini yanlış bir ada çevirin (`notes-database`). Uygulama neden kesintiye uğramıyor? `oc rollout status`, `oc get pods` ve API logu ile gösterin, sonra `oc rollout undo` ile geri dönün.
3. 8. adımda API yokken `502` aldınız. Bu kez `notes-frontend`'i sıfıra indirip aynı `curl` komutunu çalıştırın. Hangi kodu alıyorsunuz, yanıtı kim üretti: ön yüz mü, router mı? Yanıtın gövdesi ipucu verir. Bitince ön yüzü 1 kopyaya geri getirin.

## Temizlik

```bash
oc delete project i08-notes
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete all,pvc,secret -l app.kubernetes.io/part-of=notes-app
```

```bash
oc delete secret notes-db --ignore-not-found
```

`all` kategorisi Deployment, Service, Route, BuildConfig ve ImageStream'i kapsar. Etiketi `oc new-app -l` ve `notes-db.yaml` koydu; Route etiketi Service'ten aldı. Secret'ı elle açtığınız için etiketi yoktur.
