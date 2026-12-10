# B08 — Git'ten S2I Build

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `https://github.com/hakanbayraktar/openshift.git`, builder `openshift/python` | Route (443) |

## Amaç

- Git deposundaki Python kodunu Containerfile yazmadan image'a çevirmek ve dağıtmak.
- BuildConfig, Build ve ImageStream arasındaki ilişkiyi görmek.
- Yeni bir build'in Deployment'ı kendiliğinden güncellediğini izlemek.

## Ön Koşullar

- B05, B06 ve B07 tamamlanmış olmalı (Deployment, Service, Route, rollout).
- Cluster GitHub'a erişebilmeli; OpenShift Local'da VM'in internet bağlantısı yeterlidir.

## Mimari ve Çalışma Modeli

Kaynaktan image üretme (Source-to-Image, S2I): bir builder image (burada Python) kaynak kodu Git'ten çeker, bağımlılıkları kurar ve sonucu yeni bir image olarak kaydeder. BuildConfig tariftir, her çalıştırması bir Build'dir. Build'in ürettiği image ImageStream'e yazılır; Deployment ImageStream'deki `latest` etiketini izler ve etiket değişince yeniden dağıtılır.

```mermaid
flowchart LR
    G["GitHub<br/>notes-app/api"] --> BC["BuildConfig notes-api"]
    PY["openshift/python<br/>(builder)"] --> BC
    BC --> B["Build notes-api-1<br/>(build Pod'u)"]
    B --> IS["ImageStream<br/>notes-api:latest"]
    IS -->|tetikleyici| D["Deployment notes-api"]
    D --> S["Service"] --> R["Route (edge)"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje ve Builder

```bash
cd ~/openshift/beginner/lab-b08-s2i-build
```

```bash
oc new-project b08-s2i
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

```bash
oc get istag python:latest -n openshift
```

Builder image'lar herkesin okuyabildiği `openshift` projesindedir. `python:latest` etiketi bu sürümde `python:3.12-ubi9` ile aynı image'ı gösterir.

### 2. Kaynaktan Build ve Dağıtım

```bash
oc new-app python~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api
```

- `python~URL`: `~` işaretinin solu builder, sağı Git deposu.
- `--context-dir`: Deponun kökü yerine bu alt dizin build edilir.
- `--name`: Oluşan bütün nesnelerin adı.

Çıktıda dört `created` satırı (ImageStream, BuildConfig, Deployment, Service) ve `Build scheduled` görürsünüz. OpenShift Local VM'inde `git` kurulu olmadığı için iki `warning:` satırı da çıkar; zararsızdır, kodu build Pod'u cluster içinden çeker.

```bash
oc logs -f bc/notes-api
```

Build logunu canlı izler, build bitince kendiliğinden kapanır (yaklaşık bir dakika). Aşamalar:

```text
Cloning "https://github.com/hakanbayraktar/openshift.git" ...
STEP 8/9: RUN /usr/libexec/s2i/assemble
---> Installing application source ...
---> Installing dependencies ...
Successfully installed gunicorn-27.0.1 psycopg-3.3.9 ...
Pushing image image-registry.openshift-image-registry.svc:5000/b08-s2i/notes-api:latest ...
Push successful
```

`assemble`, S2I'nin kaynağı yerleştirip `requirements.txt`'teki paketleri kuran betiğidir. Sonuç image cluster'ın dahili registry'sine gönderilir.

```bash
oc get builds
```

Beklenen:

```text
NAME          TYPE     FROM          STATUS     STARTED          DURATION
notes-api-1   Source   Git@64b55c2   Complete   55 seconds ago   51s
```

Log biter bitmez çalıştırırsanız birkaç saniye `Running` görebilirsiniz; tekrar deneyin. `FROM` sütunu build edilen commit'in kısa adıdır.

```bash
oc rollout status deployment/notes-api --timeout=180s
```

```bash
oc get pods
```

İki Pod: `notes-api-1-build` `Completed` (build Pod'u, logu okunabilsin diye kalır) ve `notes-api-...` `Running` (uygulama).

### 3. Oluşan Nesneler

```bash
oc get buildconfig,build,imagestream,deployment,service
```

`imagestream/notes-api` satırında `TAGS latest` görünür.

```bash
oc get istag
```

`notes-api:latest` etiketi dahili registry'deki image'ın `sha256` özetini (digest) gösterir.

```bash
oc set triggers deployment/notes-api
```

Beklenen:

```text
NAME                   TYPE    VALUE                         AUTO
deployments/notes-api  config                                true
deployments/notes-api  image   notes-api:latest (notes-api)  true
```

`image` satırı: `notes-api:latest` değişince `notes-api` container'ı otomatik güncellenir.

### 4. Route ve Deneme

```bash
oc create route edge notes-api --service=notes-api
```

```bash
oc get route notes-api
```

`PORT` sütununda `8080-tcp` yazar: `oc new-app` Service portuna bu adı verdi, Route da adı kopyaladı.

```bash
HOST=$(oc get route notes-api -o jsonpath='{.spec.host}')
echo "$HOST"
```

```bash
curl -sk "https://$HOST/api/version"
```

Beklenen:

```text
{"app": "notes-api", "version": "v1", "env": "local", "hostname": "notes-api-6d57dd6964-7q7cr", "store": "memory"}
```

### 5. Etiket ve Yeni Build

Şu anki image'a kalıcı bir ad verin:

```bash
oc tag notes-api:latest notes-api:v1
```

`v1`, `latest`'in şu an gösterdiği digest'e sabitlenir; `latest` değişse de `v1` yerinde kalır.

```bash
oc start-build notes-api --follow
```

Aynı BuildConfig'ten `notes-api-2` build'ini başlatır ve logunu izler. Gerçek hayatta bunu Git'e yeni commit gönderdikten sonra yaparsınız.

```bash
oc get istag
```

Beklenen:

```text
NAME               IMAGE REFERENCE                                                            UPDATED
notes-api:latest   image-registry.openshift-image-registry.svc:5000/b08-s2i/notes-api@sha256:4fef5c02...   7 seconds ago
notes-api:v1       image-registry.openshift-image-registry.svc:5000/b08-s2i/notes-api@sha256:99e96ae4...   52 seconds ago
```

Kod aynı olsa da yeni build yeni bir digest üretir; `latest` ona geçti, `v1` eskisinde kaldı.

```bash
oc rollout status deployment/notes-api --timeout=180s
```

```bash
oc rollout history deployment/notes-api
```

Üç revizyon: Deployment'a siz dokunmadınız, tetikleyici `latest`'in değiştiğini görüp yeni rollout başlattı. Revizyon 1, `oc new-app`'in image henüz yokken oluşturduğu boş şablondur ve hiç Pod üretmez.

```bash
curl -sk "https://$HOST/api/version"
```

`version` hâlâ `v1` (kod değişmedi), `hostname` yeni Pod'un adıdır.

## Temizlik

```bash
oc delete project b08-s2i
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin (BuildConfig ile birlikte build'ler, Route ile birlikte etiketli her şey gider):

```bash
oc delete all -l app=notes-api
```
