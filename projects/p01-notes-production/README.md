# P01 — Proje: Notlar Uygulamasını Üretime Hazırlama

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `openssl`; `applications/notes-app` (ön yüz + API + PostgreSQL 16) | 443 (Route, edge TLS), 80 (yalnız HTTPS'e yönlendirme) |

## Amaç

Bu projede `notes-app`'i lablarda öğrendiklerinizi birleştirerek baştan kurarsınız. İş bittiğinde uygulama şunları sağlar:

- İki image'ı da projenin kendi `Containerfile`'larından, cluster içinde build edilir (I09).
- Veritabanının parolası Secret'tadır, verisi kalıcı diskte (PVC) durur (B09, B10, I08).
- Her Pod'un probe'ları ve kaynak istekleri vardır (B11).
- Uygulama yalnız HTTPS'ten açılır; HTTP isteği HTTPS'e yönlendirilir (B06).
- API en az iki kopyayla çalışır, yük artınca HPA kopya ekler (B12).
- Veritabanına yalnız API bağlanabilir (NetworkPolicy, A04).
- Hepsi tek bir kabul testiyle (`verify.sh`) doğrulanır.

## Ön Koşullar

- I08 ve I09 tamamlanmış olmalı. A04 (NetworkPolicy) önerilir; gereken her şey burada da anlatılır.
- Yönetici yetkisi gerekmez; `developer` kullanıcısı yeterlidir.
- Developer Sandbox'ta da çalışır: Proje açma ve silme adımlarını atlayın, kendi projenizi kullanın.

## Mimari ve Çalışma Modeli

```mermaid
flowchart LR
    B["Tarayıcı"] -->|HTTPS| R["Route notes-frontend<br/>edge, HTTP → HTTPS"]
    R --> F["notes-frontend"]
    F -->|/api/*| A["notes-api x2..4<br/>HPA"]
    A -->|5432| D["notes-db<br/>PostgreSQL 16"]
    D --- P[("PVC notes-db")]
    S["Secret notes-db"] -.-> A
    S -.-> D
    N["NetworkPolicy<br/>yalnız notes-api → notes-db"] -.-> D
    BC1["BuildConfig notes-api<br/>Containerfile"] --> IS1["ImageStream notes-api"] -.->|tetikleyici| A
    BC2["BuildConfig notes-frontend<br/>Containerfile"] --> IS2["ImageStream notes-frontend"] -.->|tetikleyici| F
```

Projenin dosyaları:

| Dosya | İçerik |
|---|---|
| `manifests/db.yaml` | PVC, PostgreSQL Deployment'ı (`Recreate`), Service |
| `manifests/api.yaml` | API Deployment'ı (2 kopya, üç probe, image tetikleyicisi), Service |
| `manifests/frontend.yaml` | Ön yüz Deployment'ı, Service, edge Route (`Redirect`) |
| `manifests/hpa.yaml` | API için HPA: en az 2, en çok 4 kopya |
| `manifests/networkpolicy.yaml` | Veritabanına yalnız API Pod'larından 5432 |
| `verify.sh` | Kabul testi: 13 kontrol |

## Adım Adım Uygulama Rehberi

### 1. Proje ve Kaynak Kod

```bash
cd ~/openshift/projects/p01-notes-production
```

```bash
oc new-project p01-notes
```

Uygulamanın iki bileşenini çalışma klasörüne kopyalayın:

```bash
mkdir -p ~/p01 && cp -r ~/openshift/applications/notes-app/api ~/openshift/applications/notes-app/frontend ~/p01/
```

```bash
ls ~/p01/api/Containerfile ~/p01/frontend/Containerfile
```

İki bileşenin de `Containerfile`'ı hazır. I09'da API'ninkini siz yazmıştınız; bu kez ikisini de okuyun:

```bash
cat ~/p01/frontend/Containerfile
```

Ön yüz yalnız Python'un standart kütüphanesini kullanır; bu yüzden daha küçük `python-312-minimal` tabanından başlar. İkisinde de `chgrp 0` + `chmod g=u` satırı var: OpenShift Pod'u rastgele bir UID ile, grup `0` içinde çalıştırır (I09).

### 2. Image'ları Build Etmek

Her bileşen için bir binary Docker build tanımlayın. `-l` ile verilen etiket, Topology'de bileşenleri tek uygulama altında toplar:

```bash
oc new-build --name=notes-api --binary --strategy=docker -l app.kubernetes.io/part-of=notes-app
```

```bash
oc new-build --name=notes-frontend --binary --strategy=docker -l app.kubernetes.io/part-of=notes-app
```

Build, varsayılan olarak `Dockerfile` adını arar (I09'daki hata). İkisine de dosya adını söyleyin:

```bash
oc patch bc/notes-api -p '{"spec":{"strategy":{"dockerStrategy":{"dockerfilePath":"Containerfile"}}}}'
```

```bash
oc patch bc/notes-frontend -p '{"spec":{"strategy":{"dockerStrategy":{"dockerfilePath":"Containerfile"}}}}'
```

Kodu yükleyip build edin. API build'i yaklaşık 1 dakika, ön yüzünki daha kısa sürer:

```bash
oc start-build notes-api --from-dir=$HOME/p01/api --follow
```

```bash
oc start-build notes-frontend --from-dir=$HOME/p01/frontend --follow
```

```bash
oc get istag
```

Beklenen (özetler farklı olur):

```text
NAME                    IMAGE REFERENCE                                                                                                                                     UPDATED
notes-api:latest        image-registry.openshift-image-registry.svc:5000/p01-notes/notes-api@sha256:ea92531102ae3f04c8efc7996678443790ad3964f2e898287ad56e4e835bbcc8        About a minute ago
notes-frontend:latest   image-registry.openshift-image-registry.svc:5000/p01-notes/notes-frontend@sha256:fb567e7fb78e374e161839e892dfeaaa5df5a28f72afd7f21bd3fae825b4795a   54 seconds ago
```

İki image da projenin kendi ImageStream'inde. Deployment'lar bu etiketleri kullanacak.

### 3. Veritabanı

Parolayı rastgele üretip Secret'a koyun; kimse görmeden iki katmana dağıtılacak:

```bash
oc create secret generic notes-db --from-literal=USER=notes --from-literal=DATABASE=notes --from-literal=PASSWORD=$(openssl rand -hex 12)
```

```bash
oc label secret notes-db app.kubernetes.io/part-of=notes-app
```

```bash
cat manifests/db.yaml
```

Dikkat edilecekler:

- `strategy: Recreate`: Yeni Pod, eskisi kapanmadan açılmaz. İki PostgreSQL süreci aynı diski aynı anda kullanmamalıdır.
- `envFrom` + `prefix: POSTGRESQL_`: Secret'taki `USER` anahtarı container'a `POSTGRESQL_USER` olarak girer (I08).
- `check-container`: Image'ın kendi sağlık betiği. Readiness'ta veritabanının sorgu kabul ettiğini, liveness'ta sürecin yaşadığını (`--live`) denetler.

```bash
oc apply -f manifests/db.yaml
```

```bash
oc rollout status deployment/notes-db --timeout=300s
```

### 4. API ve Ön Yüz

```bash
cat manifests/api.yaml
```

Dikkat edilecekler:

- `image: notes-api:latest` ve `image.openshift.io/triggers`: Tetikleyici bu alanı ImageStream'deki güncel özetle doldurur. Yeni bir build bittiğinde Deployment kendiliğinden yeniden dağıtılır (B13).
- `enableServiceLinks: false`: Kubernetes her Service için `NOTES_DB_PORT=tcp://...` gibi değişkenler ekler. Bu kapatılmazsa `POSTGRESQL_PORT` gibi bir adla çakışma riski doğar.
- `replicas: 2` ve `maxUnavailable: 0`: Yeni sürüm dağıtılırken çalışan kopya sayısı ikinin altına düşmez.
- Üç probe: `startupProbe` açılışı bekler, `readinessProbe` (`/readyz`) veritabanı yoksa Pod'u trafikten çeker (I08), `livenessProbe` (`/healthz`) donan süreci yeniden başlatır.

```bash
oc apply -f manifests/api.yaml -f manifests/frontend.yaml
```

```bash
oc rollout status deployment/notes-api --timeout=300s
```

```bash
oc rollout status deployment/notes-frontend --timeout=300s
```

Dağıtım sırasında `notes-api` için kısa süreliğine ikinci bir ReplicaSet görebilirsiniz: Deployment önce `notes-api:latest` adıyla oluştu, tetikleyici hemen ardından image'ı gerçek özetle değiştirdi ve ikinci bir rollout başlattı.

```bash
oc get route notes-frontend
```

Beklenen:

```text
NAME             HOST/PORT                                   PATH   SERVICES         PORT   TERMINATION     WILDCARD
notes-frontend   notes-frontend-p01-notes.apps-crc.testing          notes-frontend   http   edge/Redirect   None
```

`edge/Redirect`: TLS router'da sonlanır, `http://` ile gelen istek `https://`'e yönlendirilir.

### 5. Ölçekleme ve Ağ İzolasyonu

```bash
cat manifests/hpa.yaml manifests/networkpolicy.yaml
```

- HPA, API'yi en az 2, en çok 4 kopyada tutar. CPU kullanımı isteğin (`requests.cpu: 50m`) %70'ini geçince kopya ekler. HPA, `requests` olmayan bir Pod için yüzde hesaplayamaz; bu yüzden `api.yaml`'da istek tanımlı (B12).
- NetworkPolicy `notes-db` Pod'larını seçer. Bir Pod herhangi bir politika tarafından seçildiği anda yalnız izin verilen trafik girebilir: Burada yalnız `notes-api` etiketli Pod'lardan 5432 portuna.

```bash
oc apply -f manifests/hpa.yaml -f manifests/networkpolicy.yaml
```

Politikanın etkisini kendiniz görün. API veritabanına bağlanabilir:

```bash
oc exec deployment/notes-api -- python3 -c 'import socket; socket.create_connection(("notes-db", 5432), 3); print("open")'
```

Beklenen:

```text
open
```

Ön yüz bağlanamaz:

```bash
oc exec deployment/notes-frontend -- python3 -c 'import socket; socket.create_connection(("notes-db", 5432), 3); print("open")'
```

Beklenen (son satırlar):

```text
TimeoutError: timed out
command terminated with exit code 1
```

Politika olmadan aynı komut `open` yazardı; bunu kabul testinden önce denedik.

### 6. Kabul Testi

`verify.sh`, projenin gereksinimlerini sırayla dener. Veritabanı Pod'unu da silip yeniden açtırdığı için yaklaşık 1 dakika sürer:

```bash
bash verify.sh
```

Beklenen:

```text
PASS  deployment/notes-db is available
PASS  deployment/notes-api is available
PASS  deployment/notes-frontend is available
PASS  buildconfig/notes-api uses the Docker strategy
PASS  buildconfig/notes-frontend uses the Docker strategy
PASS  https://notes-frontend-p01-notes.apps-crc.testing/ returns 200
PASS  http://notes-frontend-p01-notes.apps-crc.testing/ redirects to HTTPS
PASS  a new note is stored
PASS  the note is still there after the database Pod is replaced
PASS  hpa/notes-api keeps at least 2 replicas
PASS  notes-api has at least 2 ready Pods
PASS  notes-api can reach notes-db:5432
PASS  notes-frontend cannot reach notes-db:5432

All checks passed.
```

`FAIL` gören kontrolün açıklaması, ilgili adımı gösterir. Örneğin `redirects to HTTPS` başarısızsa Route'ta `insecureEdgeTerminationPolicy` eksiktir.

### 7. Aynısı Web Console'da

Console'da sol menüden **Workloads → Topology**'yi açın (Project: `p01-notes`):

![p01-notes Topology'de](images/01-console-topology.png)

1. `notes-app` uygulama grubu: Üç Deployment aynı `app.kubernetes.io/part-of` etiketini taşıyor.
2. `connects-to` notunun çizdiği oklar: ön yüz → API → veritabanı (I08).
3. Route simgesi: Uygulamayı yeni sekmede açar. Adres `https://` ile başlar.

Sol menüden **Networking → NetworkPolicies → notes-db-from-api**'yi açın ve **Ingress rules** bölümüne kaydırın:

![notes-db-from-api NetworkPolicy'si](images/02-console-networkpolicy.png)

1. **Target pods**: Politikanın koruduğu Pod'lar (`notes-db`).
2. **From**: İzin verilen kaynak; aynı projedeki `notes-api` Pod'ları.
3. **To ports**: Yalnız `TCP/5432`.

### 8. Kendiniz Deneyin

Aşağıdaki görevlerin çözümü verilmedi. Her birinden sonra `bash verify.sh` çalıştırın; kontrollerin hepsi yine `PASS` olmalı.

1. **Yeni sürüm:** `~/p01/api/notes_api/__init__.py` içinde `DEFAULT_APP_VERSION`'ı `v2` yapın, API'yi yeniden build edin. Deployment'a dokunmadan `https://<route>/api/version` çıktısının `v2` olduğunu ve yayın sırasında hazır API Pod sayısının hiç ikinin altına düşmediğini gösterin (`oc get deployment notes-api -w`).
2. **Yedek:** Veritabanının yedeğini `oc exec deployment/notes-db -- pg_dump -d notes` ile kendi makinenize bir dosyaya alın. `notes` tablosunu silin (`drop table notes;`), sonra yedeği `psql` ile geri yükleyip notların döndüğünü gösterin.
3. **Yük:** B12'deki yük üreticisini `notes-api` Service'ine yönlendirin ve HPA'nın kopya sayısını 4'e çıkardığını görün. Yük üreticisinin Pod'u veritabanına değil API'ye bağlandığı için NetworkPolicy onu engellemez; neden?

## Temizlik

```bash
oc delete project p01-notes
```

```bash
rm -rf ~/p01
```

Developer Sandbox'ta projeyi silmeyin; bu projenin nesnelerini silin. PVC'nin silinmesi veritabanındaki notları da siler:

```bash
oc delete all,pvc,hpa,networkpolicy,secret,bc,is -l app.kubernetes.io/part-of=notes-app
```
