# notes-app

Bu klasör, kursun Seviye 1 örnek uygulaması `notes-app`'i içerir. Uygulama üç bileşenden oluşur: ön yüz (frontend), Python API ve PostgreSQL veritabanı. M07'de yalnızca API ile başlarsınız, M08'de ön yüzü ve veritabanını eklersiniz, CAP-01'de ise üç bileşeni birlikte yayımlarsınız.

## İçindekiler

1. [Bileşenler ve mimari](#1-bileşenler-ve-mimari)
2. [Klasör yapısı](#2-klasör-yapısı)
3. [API uç noktaları](#3-api-uç-noktaları)
4. [Ortam değişkenleri](#4-ortam-değişkenleri)
5. [Yerelde çalıştırma (container olmadan)](#5-yerelde-çalıştırma-container-olmadan)
6. [Podman ile build ve çalıştırma](#6-podman-ile-build-ve-çalıştırma)
7. [OpenShift: Git'ten S2I ile build](#7-openshift-gitten-s2i-ile-build)
8. [OpenShift: manifest, Kustomize ve Helm ile dağıtım](#8-openshift-manifest-kustomize-ve-helm-ile-dağıtım)
9. [v2 sürümü: kendi fork'unuzda kod değişikliği](#9-v2-sürümü-kendi-forkunuzda-kod-değişikliği)
10. [Kasıtlı hata senaryoları](#10-kasıtlı-hata-senaryoları)
11. [Temizlik](#11-temizlik)
12. [Sık hatalar](#12-sık-hatalar)
13. [Uygulamayı kullanan modüller](#13-uygulamayı-kullanan-modüller)
14. [Doğrulama durumu](#14-doğrulama-durumu)

## 1. Bileşenler ve mimari

| Bileşen | Klasör | Ne yapar | Bağımlılık |
|---|---|---|---|
| `notes-frontend` | [`frontend/`](frontend/) | Tek sayfalık arayüzü sunar; tarayıcıdan gelen `/api/*` isteklerini cluster içinde `notes-api` Service'ine iletir (proxy). Sayfada ön yüz ve API sürüm rozetleri görünür. | Yalnızca Python standart kütüphanesi |
| `notes-api` | [`api/`](api/) | Notları listeler, ekler, siler; sağlık (`/healthz`) ve hazır olma (`/readyz`) uç noktaları sunar. | `gunicorn`, `psycopg[binary]` (sürümleri [`api/requirements.txt`](api/requirements.txt) içinde sabit) |
| `notes-db` | (image) | Notları kalıcı olarak saklar. | `registry.redhat.io/rhel9/postgresql-16:9.9` |

Veritabanı yapılandırılmamışsa API, notları bellekte tutar (in-memory). Bu durumda açılışta bir uyarı satırı yazar; Pod yeniden başlayınca notlar kaybolur ve kopyalar (replica) arasında paylaşılmaz.

```mermaid
flowchart LR
  B[Tarayıcı] -- HTTPS --> R[Route notes-frontend<br/>edge TLS]
  R -- HTTP 8080 --> FS[Service notes-frontend]
  FS --> F[Pod: notes-frontend]
  F -- /api/* proxy<br/>http://notes-api:8080 --> AS[Service notes-api]
  AS --> A[Pod: notes-api<br/>gunicorn]
  A -- 5432 --> DS[Service notes-db]
  DS --> D[Pod: notes-db<br/>PostgreSQL 16]
  D --- P[(PVC notes-db)]
  CM1[ConfigMap notes-frontend] -.-> F
  CM2[ConfigMap notes-api] -.-> A
  S[Secret notes-db] -.-> A
  S -.-> D
```

Mermaid çizimini göremeyenler için aynı yapı:

```text
Tarayıcı --HTTPS--> Route (edge TLS) --> Service notes-frontend --> Pod notes-frontend
                                                                       |
                                                    /api/* proxy (cluster içi HTTP)
                                                                       v
                                         Service notes-api --> Pod notes-api (gunicorn)
                                                                       |
                                                                    5432/TCP
                                                                       v
                                         Service notes-db  --> Pod notes-db (PostgreSQL) --- PVC
ConfigMap notes-frontend -> frontend    ConfigMap notes-api -> API    Secret notes-db -> API + DB
```

Tasarım kararları:

- Her bileşen 8080 portunu dinler (veritabanı 5432). 1024'ün altındaki portlar kullanılmaz; OpenShift container'ları root olmayan, rastgele bir UID ile çalıştırır.
- Image'larda uygulama dizini root grubuna (GID 0) aittir ve grup izinleri sahibininkiyle aynıdır (`chmod g=u`). Böylece rastgele UID ile çalışan süreç de dosyalara erişebilir.
- Gizli olmayan ayarlar ConfigMap'ten, veritabanı kullanıcı adı ve parolası yalnızca Secret'tan ortam değişkeni olarak gelir. Repoda gerçek parola yoktur.
- Veritabanı dışarıya açılmaz; dışarıya açılan tek kaynak ön yüzün Route'udur.

## 2. Klasör yapısı

```text
notes-app/
├── api/                      # Python API (S2I ile veya Containerfile ile build edilir)
│   ├── notes_api/            # uygulama kodu (WSGI, standart kütüphane)
│   ├── tests/                # birim testleri (unittest)
│   ├── wsgi.py               # giriş noktası; yerelde: python3 wsgi.py
│   ├── gunicorn.conf.py      # container içindeki sunucu ayarları
│   ├── requirements.txt
│   └── Containerfile
├── frontend/                 # ön yüz sunucusu + statik sayfa
│   ├── app.py
│   ├── static/               # index.html, app.js, style.css
│   ├── tests/
│   └── Containerfile
├── deploy/
│   ├── manifests/            # düz YAML: oc apply -f ile
│   ├── kustomize/base/       # manifests/ ile aynı dosyalar + kustomization.yaml
│   ├── kustomize/overlays/   # dev ve test
│   ├── helm/notes-app/       # en küçük Helm chart'ı
│   └── examples/             # Secret örneği (yer tutucu değerlerle)
└── tests/                    # deploy/ tutarlılık testleri
```

> **Not:** `deploy/manifests/` ve `deploy/kustomize/base/` altındaki YAML dosyaları birebir aynıdır. Birini değiştirirseniz ötekini de değiştirin; `tests/test_deploy_consistency.py` farkı yakalar.

## 3. API uç noktaları

| Yöntem ve yol | Amaç | Başarılı yanıt |
|---|---|---|
| `GET /healthz` | Canlılık (liveness): süreç HTTP'ye yanıt veriyor mu? Veritabanına bakmaz. | `200 {"status": "ok"}` |
| `GET /readyz` | Hazır olma (readiness): veritabanı yapılandırılmışsa `SELECT 1` ile denetler; ısınma süresi dolmuş mu bakar. | `200 {"status": "ready", "store": "..."}`, değilse `503` |
| `GET /api/version` | Sürüm (`APP_VERSION`), ortam (`APP_ENV`), yanıt veren Pod'un adı ve depolama türü | `200` |
| `GET /api/notes` | Notları listeler | `200 [ ... ]` |
| `POST /api/notes` | Not ekler; gövde `{"text": "..."}`, `Content-Type: application/json` | `201` + not |
| `GET /api/notes/<id>` | Tek not | `200` veya `404` |
| `DELETE /api/notes/<id>` | Notu siler | `204` veya `404` |
| `GET /metrics` | Prometheus metrikleri: istek sayısı (`notes_api_http_requests_total`), süre histogramı (`notes_api_http_request_duration_seconds`), depolamanın durumu (`notes_api_store_up`), not sayısı (`notes_api_notes`). Bütün gunicorn worker'larının toplamıdır. | `200`, `text/plain` |

Hatalı istekler `400` (boş metin, geçersiz JSON), `405` (yanlış yöntem), `413` (16 KiB'tan büyük gövde) veya `415` (yanlış `Content-Type`) döner. Veritabanına ulaşılamazsa not uç noktaları `503` döner.

## 4. Ortam değişkenleri

### `notes-api`

| Değişken | Kaynak | Varsayılan | Açıklama |
|---|---|---|---|
| `PORT` | — | `8080` | Dinlenen port |
| `METRICS_DIR` | — | `/dev/shm/notes-api-metrics` | Worker'ların metrik dosyalarını paylaştığı klasör |
| `APP_VERSION` | (isteğe bağlı) | koddaki `DEFAULT_APP_VERSION` (`v1`) | `/api/version` çıktısındaki sürüm. Deploy dosyaları bunu bilerek ayarlamaz; bkz. [bölüm 9](#9-v2-sürümü-kendi-forkunuzda-kod-değişikliği). |
| `APP_ENV` | ConfigMap | `local` | Ortam adı (`dev`, `test`); sürüm rozetinde görünür |
| `LOG_LEVEL` | ConfigMap | `INFO` | `DEBUG`, `INFO`, `WARNING`, `ERROR` |
| `MAX_NOTE_LENGTH` | ConfigMap | `500` | Bir notun en fazla karakter sayısı |
| `DATABASE_URL` | Secret | — | `postgresql://kullanıcı:parola@sunucu:5432/veritabanı`. Ayarlanırsa `POSTGRESQL_*` değişkenlerinden önce gelir. |
| `POSTGRESQL_HOST` | ConfigMap | — | Veritabanı Service adı (`notes-db`). Ne bu ne de `DATABASE_URL` ayarlıysa bellek içi depo kullanılır. |
| `POSTGRESQL_PORT` | ConfigMap | `5432` | Veritabanı portu |
| `POSTGRESQL_USER` | Secret (`database-user`) | — | Veritabanı kullanıcısı |
| `POSTGRESQL_PASSWORD` | Secret (`database-password`) | — | Veritabanı parolası; loglara yazılmaz |
| `POSTGRESQL_DATABASE` | Secret (`database-name`) | — | Veritabanı adı |
| `DB_CONNECT_TIMEOUT` | ConfigMap | `3` | Bağlantı zaman aşımı (saniye) |
| `CORS_ALLOW_ORIGIN` | ConfigMap | — | Tarayıcı API'yi doğrudan (başka bir adresten) çağıracaksa ön yüzün adresi, ör. `https://notes-frontend-...` |
| `WEB_CONCURRENCY` | — | veritabanı varsa `2`, yoksa `1` | gunicorn işçi (worker) süreci sayısı. Bellek içi depoda her işçinin ayrı belleği olduğu için tek işçi kullanılır. |
| `GUNICORN_THREADS` | — | `4` | İşçi başına iş parçacığı |
| `FAULT_MODE` | (lab) | `none` | Kasıtlı hata: `readiness`, `errors`, `crash`; bkz. [bölüm 10](#10-kasıtlı-hata-senaryoları) |
| `STARTUP_DELAY_SECONDS` | (lab) | `0` | Açılıştan sonra bu kadar saniye `/readyz` `503` döner |

### `notes-frontend`

| Değişken | Kaynak | Varsayılan | Açıklama |
|---|---|---|---|
| `PORT` | — | `8080` | Dinlenen port |
| `METRICS_DIR` | — | `/dev/shm/notes-api-metrics` | Worker'ların metrik dosyalarını paylaştığı klasör |
| `API_URL` | ConfigMap | `http://notes-api:8080` | `/api/*` isteklerinin cluster içinde iletileceği adres (yapılandırılabilir API taban adresi) |
| `PUBLIC_API_BASE_URL` | ConfigMap | boş | Doluysa tarayıcı API'yi bu adresten doğrudan çağırır (ör. API'nin kendi Route'u). Bu durumda API'de `CORS_ALLOW_ORIGIN` ayarlanmalıdır. |
| `APP_VERSION` | (isteğe bağlı) | koddaki `DEFAULT_APP_VERSION` (`v1`) | Sayfadaki `frontend` rozeti |

### `notes-db` (PostgreSQL image'ı)

| Değişken | Kaynak | Açıklama |
|---|---|---|
| `POSTGRESQL_USER` | Secret (`database-user`) | Oluşturulacak kullanıcı |
| `POSTGRESQL_PASSWORD` | Secret (`database-password`) | Kullanıcının parolası |
| `POSTGRESQL_DATABASE` | Secret (`database-name`) | Oluşturulacak veritabanı |

Veri dizini `/var/lib/pgsql/data`'dır. Secret anahtar adları OpenShift'in `postgresql-persistent` şablonuyla aynıdır; aynı Secret hem API'yi hem veritabanını besler.

## 5. Yerelde çalıştırma (container olmadan)

Python 3.9 veya üstü yeterlidir; ek paket kurmanız gerekmez. Yerel sunucu standart kütüphanedeki geliştirme sunucusudur (`wsgiref`), bellek içi depoyla çalışır. gunicorn ve psycopg yalnızca container içinde kullanılır.

Birinci terminalde API'yi başlatın (repo kökünden):

```bash
cd applications/notes-app/api
PORT=18081 python3 wsgi.py
```

İkinci terminalde ön yüzü başlatın:

```bash
cd applications/notes-app/frontend
PORT=18082 API_URL=http://127.0.0.1:18081 python3 app.py
```

Üçüncü terminalde deneyin:

```bash
curl -s http://127.0.0.1:18081/healthz
curl -s http://127.0.0.1:18081/readyz
curl -s http://127.0.0.1:18081/api/version
curl -s -X POST -H 'Content-Type: application/json' -d '{"text":"ilk not"}' http://127.0.0.1:18081/api/notes
curl -s http://127.0.0.1:18081/api/notes
curl -s -i -X DELETE http://127.0.0.1:18081/api/notes/1
```

Ön yüzü tarayıcıda açın: `http://127.0.0.1:18082/`. Durdurmak için her terminalde `Ctrl+C`.

Örnek çıktı (2026-12-08, macOS, Python 3.9.6; `hostname` alanı makineye göre değişir):

```text
{"status": "ok"}
{"status": "ready", "store": "memory"}
{"app": "notes-api", "version": "v1", "env": "local", "hostname": "<makine-adı>", "store": "memory"}
{"id": 1, "text": "ilk not", "created_at": "2026-12-08T17:29:43Z"}
```

Birim testleri:

```bash
cd applications/notes-app/api && python3 -m unittest discover -s tests -v
cd ../frontend && python3 -m unittest discover -s tests -v
cd .. && python3 -m unittest discover -s tests -v
```

## 6. Podman ile build ve çalıştırma

Her bileşenin kendi `Containerfile`'ı vardır. Taban image'lar `registry.access.redhat.com` adresindendir; çekmek için oturum açmanız gerekmez.

| Bileşen | Taban image | Neden |
|---|---|---|
| `api` | `registry.access.redhat.com/ubi9/python-312:9.9` | OpenShift'teki S2I builder'ı (`python:3.12-ubi9`) ile aynı aile; `pip` ve sanal ortam hazır |
| `frontend` | `registry.access.redhat.com/ubi9/python-312-minimal:9.9` | Paket kurulmadığı için küçük taban yeterli |

Build (repo kökünden):

```bash
cd applications/notes-app
podman build -t localhost/notes-api:v1 api/
podman build -t localhost/notes-frontend:v1 frontend/
```

Yalnızca API, bellek içi depoyla ve OpenShift'teki gibi rastgele bir UID ile:

```bash
podman run --rm -d --name notes-api --user 12345:0 -p 18081:8080 localhost/notes-api:v1
curl -s http://127.0.0.1:18081/api/version
podman logs notes-api
podman stop notes-api
```

Üç bileşen birlikte (ortak ağ üzerinde container adlarıyla haberleşir):

```bash
DB_PASSWORD="$(openssl rand -base64 18)"
podman network create notes-net
podman run -d --name notes-db --network notes-net \
  -e POSTGRESQL_USER=notes -e POSTGRESQL_PASSWORD="$DB_PASSWORD" -e POSTGRESQL_DATABASE=notes \
  quay.io/sclorg/postgresql-16-c9s:latest
podman run -d --name notes-api --network notes-net -p 18081:8080 \
  -e POSTGRESQL_HOST=notes-db -e POSTGRESQL_USER=notes \
  -e POSTGRESQL_PASSWORD="$DB_PASSWORD" -e POSTGRESQL_DATABASE=notes \
  localhost/notes-api:v1
podman run -d --name notes-frontend --network notes-net -p 18082:8080 \
  -e API_URL=http://notes-api:8080 localhost/notes-frontend:v1
```

> **Not:** `quay.io/sclorg/postgresql-16-c9s`, Red Hat image'ının CentOS Stream tabanlı topluluk karşılığıdır; oturum açmadan çekilebilir ama Red Hat desteği yoktur. Red Hat image'ını kullanmak için önce `podman login registry.redhat.io` yapın ve image adı olarak `registry.redhat.io/rhel9/postgresql-16:9.9` yazın.

> **İpucu:** Veritabanı birkaç saniyede açılır. Bu sürede API'nin `/readyz` uç noktası `503` döner; bu beklenen davranıştır.

Temizlik:

```bash
podman rm -f notes-frontend notes-api notes-db
podman network rm notes-net
```

## 7. OpenShift: Git'ten S2I ile build

Kaynaktan imaja (Source-to-Image, S2I) build, kodu Git'ten alır ve OpenShift'in Python builder image'ı üzerinde image üretir. Repo herkese açık olduğu için kaynak Secret'ı gerekmez. Builder, `api/` klasöründeki `gunicorn.conf.py` dosyasını görünce uygulamayı gunicorn ile başlatır.

Yetki: projenizde `edit` rolü yeterlidir (Developer Sandbox'taki varsayılan rol). `cluster-admin` gerekmez.

### 7.1 Yalnızca API (M07)

```bash
oc new-app python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git \
  --context-dir=applications/notes-app/api \
  --name=notes-api
oc logs -f bc/notes-api
oc create route edge notes-api --service=notes-api --insecure-policy=Redirect
curl -s "https://$(oc get route notes-api -o jsonpath='{.spec.host}')/api/version"
```

`ConfigMap` ve `Secret` vermediğiniz için API bellek içi depoyla çalışır; `oc logs deployment/notes-api` çıktısında bunu söyleyen uyarı satırını görürsünüz.

> **Not:** `python:3.12-ubi9`, `openshift` projesindeki `python` ImageStream'inin bir etiketidir. OpenShift 4.22 ve 5.0'ın örnek (samples) içeriğinde bulunur. Kümenizde yoksa (`oc get istag -n openshift python:3.12-ubi9` hata verirse) builder image'ını doğrudan verin:
>
> ```bash
> oc new-app registry.access.redhat.com/ubi9/python-312:9.9~https://github.com/hakanbayraktar/openshift.git \
>   --context-dir=applications/notes-app/api --name=notes-api
> ```

### 7.2 Ön yüz

```bash
oc new-app python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git \
  --context-dir=applications/notes-app/frontend \
  --name=notes-frontend
oc create route edge notes-frontend --service=notes-frontend --insecure-policy=Redirect
```

Ön yüz varsayılan olarak `http://notes-api:8080` adresine iletir; API Service'iniz başka bir addaysa `oc set env deployment/notes-frontend API_URL=http://<service-adı>:8080` ile değiştirin.

## 8. OpenShift: manifest, Kustomize ve Helm ile dağıtım

Üç yol da aynı kaynakları üretir: `BuildConfig` ve `ImageStream` (iki bileşen için), `Deployment`, `Service`, `ConfigMap`, ön yüz için edge TLS'li `Route`, veritabanı için `PersistentVolumeClaim` (1 GiB, varsayılan StorageClass). Kaynak adları her yolda aynıdır (`notes-api`, `notes-frontend`, `notes-db`); bu yüzden bir projede aynı anda yalnızca bir yolu kullanın.

> **Uyarı:** Aynı projede daha önce `oc new-app` ile `notes-api` oluşturduysanız önce onu silin ([bölüm 11](#11-temizlik)). `oc new-app`'in Deployment seçicisi (selector) bu dosyalardakinden farklıdır ve seçici sonradan değiştirilemez.

### 8.1 Önce Secret

Secret hiçbir dağıtım yoluna dahil değildir; parolayı repoya koymamak için elle oluşturulur:

```bash
oc create secret generic notes-db \
  --from-literal=database-user=notes \
  --from-literal=database-password="$(openssl rand -base64 18)" \
  --from-literal=database-name=notes
```

Dosyayla çalışmak isterseniz [`deploy/examples/notes-db-secret.example.yaml`](deploy/examples/notes-db-secret.example.yaml) dosyasını repo dışına kopyalayıp yer tutucuları değiştirin.

### 8.2 Düz manifest'ler

```bash
oc apply -f applications/notes-app/deploy/manifests/
oc get builds -w
```

İlk build bitene kadar API ve ön yüz Pod'ları `ImagePullBackOff` gösterebilir: Deployment, henüz var olmayan `notes-api:latest` image'ını bekler. Build tamamlanınca image tetikleyicisi (`image.openshift.io/triggers` ek açıklaması) Deployment'ı yeni image'la günceller.

Adres:

```bash
echo "https://$(oc get route notes-frontend -o jsonpath='{.spec.host}')"
```

### 8.3 Kustomize: `dev` ve `test`

| | `dev` | `test` |
|---|---|---|
| `notes-api` ve `notes-frontend` kopya sayısı | 1 | 2 |
| `APP_ENV` | `dev` | `test` |
| `LOG_LEVEL` | `DEBUG` | `INFO` |
| `MAX_NOTE_LENGTH` | `500` | `280` |
| Secret adı | `notes-db` | `notes-db` |

Önce üretilecek YAML'ı görün, sonra uygulayın:

```bash
oc kustomize applications/notes-app/deploy/kustomize/overlays/dev
oc apply -k applications/notes-app/deploy/kustomize/overlays/dev
```

İki overlay'in farkını kümeye dokunmadan görmek için:

```bash
diff <(oc kustomize applications/notes-app/deploy/kustomize/overlays/dev) \
     <(oc kustomize applications/notes-app/deploy/kustomize/overlays/test)
```

> **Not:** Overlay'ler aynı kaynak adlarını kullanır; `dev` ve `test`'i aynı anda kurmak için iki ayrı proje gerekir (`-n <proje>`). Developer Sandbox'ta tek proje olduğundan overlay'leri sırayla deneyin. ConfigMap adı değişmediği için ConfigMap güncellendiğinde çalışan Pod'lar eski değerle devam eder; `oc rollout restart deployment/notes-api` ile yeniden başlatın.

### 8.4 Helm

```bash
helm template notes applications/notes-app/deploy/helm/notes-app | less
helm install notes applications/notes-app/deploy/helm/notes-app
helm upgrade notes applications/notes-app/deploy/helm/notes-app --set api.replicas=2
helm rollback notes 1
```

Sık kullanılan değerler ([`values.yaml`](deploy/helm/notes-app/values.yaml)): `api.replicas`, `frontend.replicas`, `appEnv`, `database.enabled` (`false` ise API bellek içi depoyla çalışır), `build.gitUri` (fork'unuz), `build.enabled` (`false` ise `api.image` ve `frontend.image` zorunludur). Chart Secret oluşturmaz; `database.secretName` ile var olan Secret'ın adını verirsiniz. PVC'de `helm.sh/resource-policy: keep` vardır; `helm uninstall` veriyi silmez.

## 9. v2 sürümü: kendi fork'unuzda kod değişikliği

M07'deki kanarya (canary) yayını ve mini proje için uygulamanın ikinci bir sürümü gerekir. Sürüm bilgisi koddan gelir; bu yüzden yeni bir build, yeni sürümü kendiliğinden gösterir.

1. GitHub'da bu repoyu kendi hesabınıza fork edin ve klonlayın.
2. `applications/notes-app/api/notes_api/__init__.py` dosyasında sürümü değiştirin:

   ```bash
   sed -i.bak 's/^DEFAULT_APP_VERSION = "v1"/DEFAULT_APP_VERSION = "v2"/' applications/notes-app/api/notes_api/__init__.py
   rm applications/notes-app/api/notes_api/__init__.py.bak
   git diff
   ```

   İsterseniz ön yüzde de aynı değişikliği `applications/notes-app/frontend/app.py` içindeki `DEFAULT_APP_VERSION` satırında yapın. Rozet `v1`'de mavi, `v2`'de yeşil görünür.
3. Testleri çalıştırın (sürümü sabit `v1` olarak beklemezler), sonra commit edip fork'unuza gönderin:

   ```bash
   (cd applications/notes-app/api && python3 -m unittest discover -s tests)
   git commit -am "feat: notes-api v2"
   git push
   ```

4. BuildConfig'i fork'unuza yönlendirip yeni build başlatın (`<kullanıcı>` yerine GitHub kullanıcı adınızı yazın):

   ```bash
   oc patch bc/notes-api --type=merge \
     -p '{"spec":{"source":{"git":{"uri":"https://github.com/<kullanıcı>/openshift.git"}}}}'
   oc start-build notes-api --follow
   curl -s "https://$(oc get route notes-api -o jsonpath='{.spec.host}')/api/version"
   ```

Kanarya için v2'yi ayrı bir ad altında build edip (`--name=notes-api-v2`) Route ağırlıklarıyla trafiği bölersiniz; adımlar LAB-07-07'dedir (LAB-07-06 ise aynı image'dan açılan `notes-blue` ve `notes-green` Deployment'larını kullanır).

> **İpucu:** Kod değiştirmeden hızlı deneme için `oc set env deployment/notes-api APP_VERSION=v2` de çalışır. Ancak ortam değişkeni koddaki değeri ezer; sonra kodla sürüm değiştirmek isterseniz `oc set env deployment/notes-api APP_VERSION-` ile değişkeni kaldırın.

## 10. Kasıtlı hata senaryoları

Sorun giderme lablarında (M07 geri dönüş, M08 probe ve `CrashLoopBackOff`) kullanılmak üzere API'de hata anahtarları vardır. Yalnızca kendi lab projenizde kullanın.

| Ayar | Etki | Gözlenecek belirti |
|---|---|---|
| `FAULT_MODE=readiness` | `/readyz` sürekli `503` döner | Pod `Running` ama `READY 0/1`; Service endpoint'i boş; Route `503` |
| `FAULT_MODE=errors` | Not uç noktaları `500` döner; sağlık uç noktaları sağlıklı kalır | Probe'lar geçer ama kullanıcı hata görür ("hatalı sürüm" senaryosu) |
| `FAULT_MODE=crash` | Süreç açılışta çıkış kodu 3 ile kapanır | `CrashLoopBackOff`; `oc logs --previous` çıktısında nedeni |
| `STARTUP_DELAY_SECONDS=20` | Açılıştan sonra 20 saniye `/readyz` `503` döner | Yavaş açılan uygulama; Recreate stratejisinde kesinti süresi uzar |

```bash
oc set env deployment/notes-api FAULT_MODE=readiness
oc get pods -w
oc set env deployment/notes-api FAULT_MODE-
```

## 11. Temizlik

`oc new-app` ile oluşturduklarınız (bölüm 7):

```bash
oc delete deployment,service,buildconfig,imagestream -l app=notes-api
oc delete deployment,service,buildconfig,imagestream -l app=notes-frontend
oc delete route notes-api notes-frontend --ignore-not-found
```

Manifest veya Kustomize ile kurduklarınız (bölüm 8):

```bash
oc delete -k applications/notes-app/deploy/kustomize/overlays/dev
oc delete secret notes-db
```

Helm ile kurduklarınız:

```bash
helm uninstall notes
oc delete secret notes-db
```

> **Uyarı (yıkıcı işlem):** `oc delete -k` ve `oc delete -f deploy/manifests/` PVC'yi de siler. Geri kazanma politikası (reclaim policy) StorageClass'a bağlıdır: `Delete` ise veri kalıcı olarak gider; OpenShift Local'daki varsayılan StorageClass `Retain` kullanır, PV `Released` durumunda kalır ve veri diskte durur (ayrıntı: M08 eğitmen notları §7.2). Her iki durumda da uygulama veriye artık erişemez. Helm kurulumunda PVC kalır; ayrıca `oc delete pvc notes-db` ile silmeniz gerekir.

Kalan bir şey olmadığını görmek için:

```bash
oc get all,buildconfig,imagestream,route,configmap,secret,pvc -l app.kubernetes.io/part-of=notes-app
oc get all,buildconfig,imagestream,route -l app=notes-api
```

## 12. Sık hatalar

| Belirti | Olası neden | Çözüm |
|---|---|---|
| Route `503 Application is not available` | Pod hazır değil (`/readyz` `503`) veya Service `targetPort` yanlış | `oc get pods`, `oc describe pod`, `oc get endpointslices -l kubernetes.io/service-name=notes-api` (boşsa hazır Pod yok) |
| API Pod'u `CreateContainerConfigError` | `notes-db` Secret'ı yok ya da anahtar adı yanlış | Bölüm 8.1'deki komutla Secret'ı oluşturun |
| `/readyz` `503`, logda `cannot connect to PostgreSQL` | Veritabanı Pod'u henüz açılmadı, Service adı veya parola yanlış | `oc logs deployment/notes-db`; ConfigMap'teki `POSTGRESQL_HOST` |
| Logda `POSTGRESQL_PORT looks like a Kubernetes service link` | Veritabanı Service'inin adı `postgresql`; Kubernetes `POSTGRESQL_PORT=tcp://...` değişkenini enjekte ediyor | Deployment'ta `enableServiceLinks: false` (bu dosyalarda var) veya Service'e başka ad |
| Notlar Pod yeniden başlayınca kayboluyor | Veritabanı yapılandırılmamış; bellek içi depo | `oc logs` içindeki `in-memory store` uyarısı; `POSTGRESQL_HOST` ayarlayın |
| `notes-db` Pod'u `ImagePullBackOff` | `registry.redhat.io` için kimlik yok (ör. OKD kümesi) | `oc describe pod`; kümenin pull secret'ı veya topluluk image'ı (bölüm 6 notu) |
| Build `Failed`, `ImageStreamTag python:3.12-ubi9 not found` | Kümede örnek ImageStream'ler yok | Bölüm 7.1'deki builder image'ını doğrudan veren komut |
| PVC `Pending` | Varsayılan StorageClass yok veya `WaitForFirstConsumer` | `oc describe pvc notes-db`; Pod oluşunca bağlanır |

## 13. Uygulamayı kullanan modüller

| Modül | Kullanım |
|---|---|
| M07 | LAB-07-04'ten itibaren `notes-api`: Git'ten S2I build, edge TLS'li Route, rollout/rollback, dağıtım stratejileri, v2 kanarya; mini proje |
| M08 | ConfigMap ve Secret, PVC ile PostgreSQL, probe'lar, istek ve limitler, HPA, Helm ve Kustomize (`deploy/`); mini proje |
| CAP-01 | Üç bileşenin Git'ten build edilip TLS'li Route ile yayımlanması ve dağıtım notları |
| M29 (ileride) | `deploy/kustomize` ve `deploy/helm` GitOps (Argo CD) uygulama kaynağı olarak |

## 14. Doğrulama durumu

| Parça | Durum | Ne yapıldı |
|---|---|---|
| `api/` kodu | `STATICALLY_VALIDATED` | 2026-12-08, macOS, Python 3.9.6: `python3 -m py_compile` temiz; 39 birim testi geçti (PostgreSQL yolu sahte sürücüyle); yerelde geliştirme sunucusu bellek içi depoyla çalıştırılıp tüm uç noktalar `curl` ile denendi |
| `frontend/` kodu | `STATICALLY_VALIDATED` | Aynı gün: 14 test geçti (statik dosyalar, `/config.js`, sahte API'ye proxy, API yokken `502`); yerelde API ile birlikte çalıştırıldı |
| `deploy/` YAML | `STATICALLY_VALIDATED` | Tüm dosyalar YAML olarak ayrıştırıldı (Ruby Psych 3.1.0); `manifests/` ile `kustomize/base/` birebir aynı (7 tutarlılık testi). `oc`, `kubectl`, kubeconform yüklü olmadığından şema doğrulaması ve `--dry-run` yapılmadı. |
| `deploy/helm` | `DOCUMENTED` | `helm` yüklü olmadığından `helm lint` / `helm template` çalıştırılmadı |
| `Containerfile`'lar | `DOCUMENTED` | Podman yüklü olmadığından build edilmedi; taban image etiketleri kayıt defteri API'sinden doğrulandı |
| OpenShift'te çalışma | `PLANNED` | Henüz hiçbir kümede çalıştırılmadı |

Doğrulanmalı:

- S2I build'in gerçek kümede (Sandbox ve OpenShift Local) çalışması; `openshift` projesinde `python:3.12-ubi9` etiketinin bulunması (4.22 ve 5.0 örnek içeriğinde var, kümede denenmedi).
- `registry.redhat.io/rhel9/postgresql-16:9.9` image'ının Sandbox ve OpenShift Local'de kümenin pull secret'ıyla çekilmesi ve `restricted-v2` SCC ile rastgele UID altında açılması (image ve `9.9` etiketi Red Hat katalog API'sinde var; kümede çalıştırılmadı).
- gunicorn 27'nin rastgele UID ile ve `worker_tmp_dir=/dev/shm` ayarıyla sorunsuz açılması.
- `ubi9/python-312-minimal` image'ında `python3` komutunun `PATH` üzerinde olması (image tanımında `/opt/app-root/bin` sanal ortamı var; çalıştırılmadı).
- Developer Sandbox kotasının üç bileşen + iki build + 1 GiB PVC için yeterli olması.

Kaynaklar (2026-12-08'de kontrol edildi):

- S2I Python builder'ın başlatma mantığı: <https://github.com/sclorg/s2i-python-container/blob/master/3.12/s2i/bin/run>
- OpenShift 4.22 ve 5.0 Python ImageStream etiketleri: <https://github.com/openshift/cluster-samples-operator/tree/release-5.0/assets/operator/ocp-x86_64/python/imagestreams>
- PostgreSQL 16 image'ı (etiketler, mimariler, ortam değişkenleri): <https://catalog.redhat.com/api/containers/v1/repositories/registry/registry.access.redhat.com/repository/rhel9/postgresql-16> ve <https://github.com/sclorg/postgresql-container>
- `postgresql-persistent` şablonu (probe komutları, Secret anahtarları): <https://github.com/openshift/cluster-samples-operator/tree/release-5.0/assets/operator/ocp-x86_64/postgresql/templates>
- Taban image etiketleri: `registry.access.redhat.com` kayıt defteri API'si (`/v2/ubi9/python-312/tags/list`, `/v2/ubi9/python-312-minimal/tags/list`)
- Paket sürümleri: <https://pypi.org/project/gunicorn/>, <https://pypi.org/project/psycopg/>
