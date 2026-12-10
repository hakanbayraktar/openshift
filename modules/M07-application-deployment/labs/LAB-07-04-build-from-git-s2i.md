# LAB-07-04 — Git Kaynağından Build: S2I, BuildConfig, ImageStream

Bu labda kurs reposundaki `notes-api` uygulamasını Containerfile yazmadan, kaynak koddan image üretme (Source-to-Image, S2I) yoluyla OpenShift'in içinde build edersiniz. Build logunu canlı izler, `oc new-app`'in oluşturduğu `BuildConfig`, `Build`, `ImageStream`, `Deployment` ve `Service` nesnelerini inceler, uygulamayı edge TLS'li bir Route ile açarsınız. Son olarak build'i yeniden başlatıp ImageStream'in değişince Deployment'ı kendiliğinden yeniden dağıttığını görürsünüz.

| | |
|---|---|
| **Modül** | M07 — Uygulama Dağıtımı |
| **Seviye** | Seviye 1 |
| **Süre** | ~45 dk (build süresi dahil) |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM) |
| **Gerekli yetki** | developer (kendi projeniz; `edit` rolü yeterli) |
| **Öğrenci başına ortam** | Kendi Sandbox projesi veya kendi OpenShift Local'ı; cluster'ın GitHub'a ve `registry.access.redhat.com`'a erişebilmesi gerekir |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Bir Git deposunu `oc new-app BUILDER~GIT_URL --context-dir` ile S2I kullanarak **build edip dağıtabileceksiniz**.
- Build logunu izleyerek S2I'nin adımlarını (kaynağı çekme, bağımlılık kurma, image'ı registry'ye gönderme) **açıklayabileceksiniz**.
- `BuildConfig`'in kaynak, strateji, çıktı ve tetikleyici alanlarını gizli değerleri açığa çıkarmadan **okuyabileceksiniz**.
- `ImageStream`'in etiketlerini ve geçmişini **inceleyebilecek**, bir sürüm etiketi (`v1`) **verebileceksiniz**.
- `oc start-build` ile yeni bir build **başlatabilecek** ve image tetikleyicisinin yeni bir rollout başlattığını **gösterebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 5 dk · **Uygulama:** ~35 dk (ilk build 3–8 dk sürebilir; provada ENV-01'de ilk build 1 dk 7 sn, ikincisi 56 sn sürdü; bekleme süresinde ders notunun 5.8 bölümünü okuyun) · **Temizlik:** 5 dk (LAB-07-05'e devam edecekseniz atlanır) · challenge (isteğe bağlı) 15–20 dk

## Ön Koşullar

- [ ] Ders notunun 5.7 ve 5.8 bölümlerini okudunuz.
- [ ] LAB-07-02'deki `CURL_OPTS` mantığını biliyorsunuz (bu labda yeniden tanımlanır).
- [ ] ENV-00'da kotanızda yer var: önceki labların uygulamalarını sildiniz (`hello-web` ve `tls-app`). Build Pod'u ayrı bir build kotası kullanır (M06 5.8.2).
- [ ] Ön kontrol:

```bash
oc whoami
oc project -q
oc get istag python:3.12-ubi9 -n openshift
```

> **İpucu:** Kurs reposu klonluysa `bash ~/openshift/scripts/m07/preflight.sh --project "$(oc project -q)"` aynı kontrolleri (builder etiketi, Git deposuna erişim, image'ların registry'de bulunması) tek seferde ve salt okunur yapar; `--help` ile seçenekleri görün. Proje henüz yoksa önce Adım 0'ı yapın.

**Açıklama:** Son komut, kursun kullandığı Python builder image'ının cluster'da paylaşımlı `openshift` projesinde bulunup bulunmadığını kontrol eder (ders notu 4.22/5.0 tablosu). Bir satır görmeniz beklenir. `NotFound` hatası alırsanız Adım 2'deki yedek komutu kullanacaksınız.

ENV-01'de LAB-07-01–03'ün temizliğinde `lab07-web` projesini sildiyseniz `oc project -q` şunu yazar: `error: you do not have rights to view project "lab07-web" specified in your config or the project doesn't exist`. Kubeconfig hâlâ silinen projeyi gösteriyordur; Adım 0'daki `oc new-project` bunu düzeltir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; son komut):**

```text
NAME               IMAGE REFERENCE                                                                                                                             UPDATED
python:3.12-ubi9   image-registry.openshift-image-registry.svc:5000/openshift/python@sha256:2c7a89f9f1e69f2a00036041ef744b45c8830bebcb2f7194f403ca93729bb0cc   5 weeks ago
```

OpenShift Local'da `IMAGE REFERENCE` sütunu dahili registry'deki kopyayı (`image-registry.openshift-image-registry.svc:5000/openshift/python@sha256:...`) gösterir: builder image'ı cluster'ın kendi registry'sine alınmıştır.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | Build Pod'u `compute-build` kotasını kullanır (değerler doğrulanmalı). `python:3.12-ubi9` builder etiketinin bulunması doğrulanmalı. Route internetten herkese açıktır. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | `Build` ve `ImageRegistry` yetenekleri açık. İlk build builder image'ını indirdiği için daha uzun sürer. VM'in internet erişimi gerekir. Adımlar GCP VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0). VM'de `git` kurulu değildir: `oc new-app` uyarı yazar ama build cluster'da yapıldığı için çalışır (Adım 2); Challenge 1'deki `oc new-build` ise farklı bir hata verir. |

## Senaryo

Ekibiniz `notes-api` adında küçük bir not servisi geliştiriyor. Geliştiriciler Containerfile bakımıyla uğraşmak istemiyor; "kodu Git'e koyalım, OpenShift image'ı kendisi üretsin" diyorlar. Bu labda bu akışı kurar, ilk sürüme `v1` etiketi verir ve "kod değişince ne olur?" sorusunu yeniden build ile yanıtlarsınız. Bu uygulamayı LAB-07-05, LAB-07-06 ve LAB-07-07'de de kullanacaksınız.

```mermaid
flowchart LR
    G["GitHub<br/>applications/notes-app/api"] --> BC["BuildConfig notes-api"]
    BLD["openshift/python:3.12-ubi9"] --> BC
    BC --> B["Build notes-api-1<br/>(build Pod'u)"]
    B --> IS["ImageStream notes-api:latest"]
    IS -->|"tetikleyici"| D["Deployment notes-api"]
    D --> S["Service notes-api :8080"]
    S --> R["Route notes-api (edge)"]
```

Oluşturulacaklar: `notes-api` adlı `ImageStream`, `BuildConfig`, `Build`'ler, `Deployment`, `Service` ve `Route`; `notes-api:v1` etiketi. Hepsi `app=notes-api` etiketini taşır.

---

## Adımlar

### Adım 0 — Projeyi hazırlayın

**ENV-00:** Kendi projenizde kalın ve önceki denemelerden kalıntı olmadığını kontrol edin:

```bash
oc get all,buildconfig,imagestream -l app=notes-api
oc describe quota | grep -E 'Name:|pods|requests.cpu|requests.memory'
```

**ENV-01 (VM'de):**

```bash
oc new-project lab07-notes --display-name="M07 notes labs"
```

**Açıklama:** ENV-00'da ilk komutun sonucu `No resources found` olmalıdır; kota satırlarında hem uygulama kotasını hem de build kotasını (`compute-build`) görürsünüz. ENV-01'de `oc new-project` yeni projeyi açar ve sizi oraya geçirir.

**Doğrulama:** `oc project -q` → ENV-00: `<KULLANICI>-dev`; ENV-01: `lab07-notes`.

![LAB-07-04 Ön kontrol ve Adım 0: builder etiketi ve lab07-notes](images/LAB-07-04-adim-0.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `developer`: Normal kullanıcıyla çalışıyorsunuz.
2. **2 numaralı çerçeve** — `python:3.12-ubi9 ... openshift/python@sha256:...`: Builder etiketi bu cluster'da var; Adım 2'de yedek komut gerekmez.
3. **3 numaralı çerçeve** — `Now using project "lab07-notes"`: Proje açıldı.
4. **4 numaralı çerçeve** — `lab07-notes`: Etkin proje.

Proje açıldıktan sonra ön kontrol betiğini çalıştırırsanız (İpucu) şuna benzer bir özet görürsünüz:

![LAB-07-04 İpucu: preflight.sh çıktısı](images/LAB-07-04-preflight.png)

**Görüntüde neye bakmalısınız?** (Betik salt okunurdur; hiçbir nesne oluşturmaz.)

1. **1 numaralı çerçeve** — `PASS project exists and is visible: lab07-notes`: Betik projeyi ve altındaki satırlarda Deployment, Service, Route ve BuildConfig oluşturma yetkinizi denetledi.
2. **2 numaralı çerçeve** — `builder ImageStreamTag openshift/python:3.12-ubi9 found`: Ön kontroldeki `oc get istag` ile aynı bilgi.
3. **3 numaralı çerçeve** — `context dir applications/notes-app/api found on branch main`: Git deposu ve build edilecek dizin erişilebilir. Bu ağ denetimleri betiği çalıştırdığınız makineden yapılır, cluster'dan değil.
4. **4 numaralı çerçeve** — `Summary: 19 pass, 0 warn, 0 fail`: Lab için engel yok.

### Adım 1 — Ortamınıza göre `curl` ayarı

**ENV-00 (kendi bilgisayarınızda):**

```bash
CURL_OPTS=()
```

**ENV-01 (VM'in içinde):**

```bash
CURL_OPTS=(-k --connect-to ::127.0.0.1:)
```

**Açıklama:** LAB-07-03'teki gibi: ENV-01'de bütün Route adlarını VM'deki router'a (`127.0.0.1`) gönderir ve kendinden imzalı sertifikayı kabul eder (`-k`). ENV-00'da ek seçenek gerekmez.

### Adım 2 — Uygulamayı Git'ten build edip dağıtın

```bash
oc new-app python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api
```

**Açıklama (ders notu 5.7.3):**

- `python:3.12-ubi9~GIT_URL`: `~` işaretinin solundaki builder image'ı (paylaşımlı `openshift` projesindeki `python` ImageStream'inin `3.12-ubi9` etiketi), sağındaki Git deposunu build eder.
- `--context-dir=applications/notes-app/api`: Deponun kökü yerine bu alt dizini build eder. Builder, bu dizindeki `requirements.txt`'i kurar ve `gunicorn.conf.py`'yi görünce uygulamayı `gunicorn` ile başlatır.
- `--name=notes-api`: Oluşan bütün nesnelerin adı.

Komutun çıktısını okuyun: hangi nesnelerin oluşturulduğunu (`imagestream`, `buildconfig`, `deployment`, `service`) ve build'in başladığını söyler.

ENV-01 VM'inde komut iki uyarıyla başlar: `warning: Cannot check if git requires authentication.` ve `warning: Cannot find git. ...`. VM'de `git` kurulu değildir; `oc new-app` depoyu yerelde inceleyemez ve verdiğiniz bilgilerle (builder, adres, `--context-dir`) devam eder. Kaynak kodu build Pod'u cluster'ın içinde çeker, bu yüzden uyarılar build'i etkilemez.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; kısaltılmış):**

```text
warning: Cannot check if git requires authentication.
warning: Cannot find git. Ensure that it is installed and in your path. Git is required to work with git repositories.
--> Found image d00ca8c (6 weeks old) in image stream "openshift/python" under tag "3.12-ubi9" for "python:3.12-ubi9"

    Python 3.12 
    ----------- 
    ...

    * A source build using source code from https://github.com/hakanbayraktar/openshift.git will be created
      * The resulting image will be pushed to image stream tag "notes-api:latest"
      * Use 'oc start-build' to trigger a new build

--> Creating resources ...
    imagestream.image.openshift.io "notes-api" created
    buildconfig.build.openshift.io "notes-api" created
    deployment.apps "notes-api" created
    service "notes-api" created
--> Success
    Build scheduled, use 'oc logs -f buildconfig/notes-api' to track its progress.
    Application is not exposed. You can expose services to the outside world by executing one or more of the commands below:
     'oc expose service/notes-api'
    Run 'oc status' to view your app.
```

![LAB-07-04 Adım 2: oc new-app ile S2I](images/LAB-07-04-adim-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — İki `warning:` satırı: VM'de `git` olmadığı için; zararsız.
2. **2 numaralı çerçeve** — `Found image ... in image stream "openshift/python" under tag "3.12-ubi9"`: `~`'in solundaki builder paylaşımlı projede bulundu.
3. **3 numaralı çerçeve** — Dört `created` satırı: ImageStream, BuildConfig, Deployment ve Service.
4. **4 numaralı çerçeve** — `Build scheduled`: İlk build hemen sıraya alındı; logu `oc logs -f buildconfig/notes-api` ile izlersiniz.

> **Builder etiketi yoksa** (`unable to locate any images in image streams … "python:3.12-ubi9"`): builder image'ını doğrudan verin ve durumu `field-notes.md`'ye yazın:
>
> ```bash
> oc new-app registry.access.redhat.com/ubi9/python-312:9.9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api
> ```

**Doğrulama:** `--> Success` satırı.

### Adım 3 — Build'i canlı izleyin

```bash
oc get builds
oc logs -f bc/notes-api
```

**Açıklama:**

- `oc get builds`: İlk build'i (`notes-api-1`) ve durumunu (`Pending`, `Running`) gösterir.
- `oc logs -f bc/notes-api`: BuildConfig'in son build'inin logunu canlı izler; build bitince komut kendiliğinden sona erer. Build birkaç dakika sürebilir. **Beklerken ders notunun 5.8 bölümünü okuyun.**

Logda şu aşamaları arayın (satırların tam metni builder sürümüne göre değişir):

| Aşama | Logda aranacak ifade |
|---|---|
| Kaynağı çekme | `Cloning "https://github.com/hakanbayraktar/openshift.git"` ve commit bilgisi |
| Builder image | `Trying to pull image-registry.openshift-image-registry.svc:5000/openshift/python@sha256:…` ve `STEP 1/9: FROM …` |
| `assemble` | `STEP 8/9: RUN /usr/libexec/s2i/assemble`, `---> Installing application source ...`, `---> Installing dependencies ...`, `Successfully installed gunicorn-…` |
| Image'ı kaydetme | `STEP 9/9: CMD /usr/libexec/s2i/run`, `COMMIT temp.builder.openshift.io/<proje>/notes-api-1:…` |
| Registry'ye gönderme | `Pushing image image-registry.openshift-image-registry.svc:5000/<proje>/notes-api:latest` ve `Push successful` |

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; kısaltılmış, commit yazarı satırları çıkarıldı):**

```text
Cloning "https://github.com/hakanbayraktar/openshift.git" ...
	Commit:	5ee9f50f919202c6779e50cde3fc69da4b4e8c45 (lab(m06): add console screenshots for steps 10, catalog app and login)
...
Trying to pull image-registry.openshift-image-registry.svc:5000/openshift/python@sha256:2c7a89f9f1e69f2a00036041ef744b45c8830bebcb2f7194f403ca93729bb0cc...
...
STEP 1/9: FROM image-registry.openshift-image-registry.svc:5000/openshift/python@sha256:2c7a89f9f1e69f2a00036041ef744b45c8830bebcb2f7194f403ca93729bb0cc
...
STEP 8/9: RUN /usr/libexec/s2i/assemble
---> Installing application source ...
---> Installing dependencies ...
...
Successfully installed gunicorn-27.0.1 psycopg-3.3.9 psycopg-binary-3.3.9 typing-extensions-4.16.0
...
STEP 9/9: CMD /usr/libexec/s2i/run
COMMIT temp.builder.openshift.io/lab07-notes/notes-api-1:f43bf5c4
...
Pushing image image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api:latest ...
...
Successfully pushed image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api@sha256:68c8694543d02693182b83170e541f1179be34e461d09e1fca8a7f2f87a52aa4
Push successful
```

Logda ayrıca `level=info msg="Not using native diff for overlay..."` ve `[notice] A new release of pip is available` satırlarını görürsünüz; ikisi de bilgi mesajıdır. Commit satırının altındaki `Author:` satırı commit'i yapan kişinin adını ve e-posta adresini gösterir; logu paylaşırken bu satırı çıkarın.

![LAB-07-04 Adım 3: S2I build logu](images/LAB-07-04-adim-3a.png)

**Görüntüde neye bakmalısınız?** (Log kısaltıldı.)

1. **1 numaralı çerçeve** — `Cloning "https://github.com/hakanbayraktar/openshift.git"`: Build Pod'u kaynağı cluster'ın içinden çekti; altındaki satır build edilen commit'tir.
2. **2 numaralı çerçeve** — `STEP 8/9: RUN /usr/libexec/s2i/assemble` ve iki `--->` satırı: S2I'nin `assemble` betiği kaynağı yerleştirip `requirements.txt`'teki paketleri kurdu.
3. **3 numaralı çerçeve** — `Pushing image .../lab07-notes/notes-api:latest`: Sonuç image dahili registry'ye gönderiliyor.
4. **4 numaralı çerçeve** — `Successfully pushed ...@sha256:68c8...` ve `Push successful`: Image'ın digest'i; `notes-api:latest` artık bunu gösterir.

Build bittikten sonra:

```bash
oc get builds
oc get pods
oc rollout status deployment/notes-api --timeout=180s
```

**Açıklama:** Build `Complete` olur. `oc get pods` listesinde iki tür Pod görürsünüz: `notes-api-1-build` (`Completed`; build Pod'u, logunu sonradan okuyabilmeniz için kalır) ve `notes-api-<hash>` (`Running`; uygulama). Build bitince ImageStream etiketi yeni image'a işaret etti, tetikleyici Deployment'ı güncelledi ve uygulama Pod'u başladı. `oc rollout status` uygulama Pod'u hazır olana kadar bekler.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME          TYPE     FROM          STATUS    STARTED              DURATION
notes-api-1   Source   Git@5ee9f50   Running   About a minute ago   
NAME                         READY   STATUS              RESTARTS   AGE
notes-api-1-build            0/1     Completed           0          66s
notes-api-5449bf5cc5-d7vm7   0/1     ContainerCreating   0          1s
Waiting for deployment "notes-api" rollout to finish: 0 of 1 updated replicas are available...
deployment "notes-api" successfully rolled out
```

Provada log biter bitmez çalıştırılan `oc get builds` build'i bir süre daha `Running` gösterdi: build Pod'u `Completed` olmuştu ama `Build` nesnesinin durumu birkaç saniye sonra güncellendi. Birkaç saniye sonra tekrarlarsanız `Complete` ve `DURATION` (`1m7s`) görürsünüz. Uygulama Pod'u build'in bitiminden yaklaşık 30 saniye sonra hazırdı (`oc new-app`'ten toplam 96 saniye).

![LAB-07-04 Adım 3: build bitti, uygulama Pod'u açılıyor](images/LAB-07-04-adim-3b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `notes-api-1 Source Git@5ee9f50`: `FROM` sütunu artık build edilen commit'in kısa adını taşır. Durum henüz `Running` (yukarıdaki açıklama).
2. **2 numaralı çerçeve** — `notes-api-1-build 0/1 Completed` ve `ContainerCreating`: Build Pod'u bitti; tetikleyici Deployment'ı güncelledi ve uygulama Pod'u açılıyor.
3. **3 numaralı çerçeve** — `successfully rolled out`: Uygulama hazır.

**Doğrulama:** Build `Complete`, uygulama Pod'u `1/1 Running`. Build `Failed` olursa Sık Karşılaşılan Hatalar'a bakın.

### Adım 4 — Oluşan nesneleri güvenli biçimde inceleyin

```bash
oc get bc,is,deployment,svc -l app=notes-api
oc describe bc notes-api
```

**Açıklama:**

- İlk komut `oc new-app`'in oluşturduğu dört nesneyi etiketle listeler.
- `oc describe bc notes-api`: BuildConfig'in özeti: kaynak (`URL`, `ContextDir`), strateji (`Strategy: Source`, `From Image: ImageStreamTag openshift/python:3.12-ubi9`), çıktı (`Output to: ImageStreamTag notes-api:latest`), tetikleyiciler ve build geçmişi. Webhook adreslerinde gizli değer yerine `<secret>` yazar.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `oc describe bc notes-api`, kısaltılmış):**

```text
Strategy:	Source
URL:		https://github.com/hakanbayraktar/openshift.git
ContextDir:	applications/notes-app/api
From Image:	ImageStreamTag openshift/python:3.12-ubi9
Volumes:	<none>
Output to:	ImageStreamTag notes-api:latest

Build Run Policy:	Serial
Triggered by:		Config, ImageChange
Webhook GitHub:
	URL:	https://api.crc.testing:6443/apis/build.openshift.io/v1/namespaces/lab07-notes/buildconfigs/notes-api/webhooks/<secret>/github
...
Build		Status		Duration	Creation Time
notes-api-1 	complete 	1m7s 		2026-12-10 14:06:17 +0000 UTC

Events:
  Type		Reason				Age	From			Message
  ----		------				----	----			-------
  Warning	BuildConfigTriggerFailed	97s	buildconfig-controller	error triggering Build for BuildConfig lab07-notes/notes-api: Internal error occurred: build config lab07-notes/notes-api has already instantiated a build for imageid image-registry.openshift-image-registry.svc:5000/openshift/python@sha256:2c7a...
```

En alttaki `BuildConfigTriggerFailed` uyarısı zararsızdır: BuildConfig oluşunca hem `ConfigChange` hem `ImageChange` tetikleyicisi ilk build'i başlatmak ister; ikincisi aynı builder image'ı için build zaten başlatıldığı için reddedilir. Tek bir build (`notes-api-1`) çalışır.

> **Uyarı — YAML'daki sırlar:** `oc get bc notes-api -o yaml` çıktısında webhook gizli değerleri açık yazılıdır (ders notu 5.7.4). Bu labda BuildConfig'i `-o yaml` ile **göstermeyin**. Ekran paylaşırken, not alırken veya `evidence/`'a çıktı koyarken bu komutu kullanmayın.

Belirli alanları `jsonpath` ile okuyun:

```bash
oc get bc notes-api -o jsonpath='{.spec.source.git.uri}{"  "}{.spec.source.contextDir}{"\n"}'
oc get bc notes-api -o jsonpath='{.spec.strategy.type}{"  "}{.spec.strategy.sourceStrategy.from.namespace}/{.spec.strategy.sourceStrategy.from.name}{"\n"}'
oc get bc notes-api -o jsonpath='{.spec.output.to.kind}{"  "}{.spec.output.to.name}{"\n"}'
oc get bc notes-api -o jsonpath='{range .spec.triggers[*]}{.type}{"\n"}{end}'
```

**Açıklama:** `jsonpath` yalnızca istediğiniz alanları yazar; gizli değerler ekrana gelmez. `{range …}{end}` bir listenin her öğesi için tekrar eder. Dört komut sırasıyla kaynağı, stratejiyi ve builder'ı, çıktıyı ve tetikleyici türlerini gösterir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
https://github.com/hakanbayraktar/openshift.git  applications/notes-app/api
Source  openshift/python:3.12-ubi9
ImageStreamTag  notes-api:latest
GitHub
Generic
ConfigChange
ImageChange
```

Builder'ı doğrudan verdiyseniz (yedek komut), `oc new-app` uzak registry'de bulduğu builder image'ı için projenizde ayrı bir `python-312` ImageStream'i oluşturur. Bu durumda strateji satırı `Source  <proje>/python-312:9.9` biçiminde olur (kaynak türü yine `ImageStreamTag`) ve tetikleyici listesinde yine `ImageChange` bulunur (`openshift/oc` `release-4.22`, `pkg/helpers/newapp/app/imagestreamlookup.go`). Bu ek ImageStream de `app=notes-api` etiketini taşır; `oc get is` listesinde `notes-api`'nin yanında görürsünüz.

Şimdi Deployment'ın image'ı nereden aldığına bakın:

```bash
oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
oc set triggers deployment/notes-api
```

**Açıklama:** Birinci komut container'ın image alanını yazar: dahili registry'deki image'ın **digest'li** adresi. İkinci komut, bayraksız haliyle, Deployment'taki tetikleyicileri tablo olarak gösterir: `image` türündeki `notes-api:latest (notes-api)` satırı ve `AUTO` sütunundaki `true`, "`notes-api:latest` değişince `notes-api` container'ını otomatik güncelle" demektir (ders notu 5.8.4).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api@sha256:68c8694543d02693182b83170e541f1179be34e461d09e1fca8a7f2f87a52aa4
NAME                   TYPE    VALUE                         AUTO
deployments/notes-api  config                                true
deployments/notes-api  image   notes-api:latest (notes-api)  true
```

Önemli olan `image` satırı ve `AUTO` sütunundaki `true`'dur. Deployment'taki digest, Adım 3'te build logunun son satırlarında gördüğünüz digest'in aynısıdır.

![LAB-07-04 Adım 4: BuildConfig alanları ve Deployment tetikleyicisi](images/LAB-07-04-adim-4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Kaynak: Git adresi ve `applications/notes-app/api` alt dizini.
2. **2 numaralı çerçeve** — `Source  openshift/python:3.12-ubi9`: S2I stratejisi ve builder.
3. **3 numaralı çerçeve** — `ImageStreamTag  notes-api:latest`: Build'in çıktısı.
4. **4 numaralı çerçeve** — Deployment'ın image alanı: dahili registry'deki image'ın digest'li adresi.
5. **5 numaralı çerçeve** — `image notes-api:latest (notes-api) true`: Otomatik image tetikleyicisi. Dört tetikleyici türü (`GitHub`, `Generic`, `ConfigChange`, `ImageChange`) BuildConfig'e, bu satır ise Deployment'a aittir.

**Doğrulama:** BuildConfig'in stratejisi `Source`, çıktısı `notes-api:latest`; Deployment'ın image alanı dahili registry'yi gösteriyor ve bir image tetikleyicisi var.

### Adım 5 — Route ile açın ve deneyin

```bash
oc create route edge notes-api --service=notes-api --insecure-policy=Redirect
NOTES_HOST=$(oc get route notes-api -o jsonpath='{.spec.host}')
echo "$NOTES_HOST"
curl "${CURL_OPTS[@]}" -s "https://$NOTES_HOST/api/version"
curl "${CURL_OPTS[@]}" -s "https://$NOTES_HOST/healthz"
curl "${CURL_OPTS[@]}" -s "https://$NOTES_HOST/readyz"
```

**Açıklama:**

- `oc create route edge notes-api --service=notes-api --insecure-policy=Redirect`: LAB-07-02'deki edge Route'un aynısı; `applications/notes-app/README.md` 7.1 ile aynı komut. Bir fark var: `oc new-app`'in oluşturduğu Service'in portunun adı (`8080-tcp`) olduğu için `oc create route` bu adı Route'a yazar (`oc get route notes-api` → `PORT` sütununda `8080-tcp`; LAB-07-02'de adsız portta `<all>` görmüştünüz). Bu ayrıntı LAB-07-07'de önem kazanacak.
- `/api/version`: Uygulamanın sürümünü (`version`), ortamını (`env`), yanıt veren Pod'un adını (`hostname`) ve depolama türünü (`store`) döndürür. Sonraki lablarda sürüm değişikliklerini bu alandan izleyeceksiniz.
- `/healthz`: Canlılık (liveness) uç noktası; süreç yanıt veriyorsa `200`.
- `/readyz`: Hazır olma (readiness) uç noktası; uygulama trafik almaya hazırsa `200`, değilse `503`. M08'de probe'lara bağlanacak.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
notes-api-lab07-notes.apps-crc.testing
{"app": "notes-api", "version": "v1", "env": "local", "hostname": "notes-api-5449bf5cc5-d7vm7", "store": "memory"}
{"status": "ok"}
{"status": "ready", "store": "memory"}
```

![LAB-07-04 Adım 5: edge Route ve uç noktalar](images/LAB-07-04-adim-5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `notes-api-lab07-notes.apps-crc.testing`: Route'un ürettiği adres.
2. **2 numaralı çerçeve** — `"version": "v1"`, `"hostname": "notes-api-5449bf5cc5-d7vm7"`, `"store": "memory"`: Sürüm, yanıt veren Pod ve depolama türü.
3. **3 numaralı çerçeve** — `{"status": "ok"}`: Canlılık uç noktası.
4. **4 numaralı çerçeve** — `{"status": "ready", ...}`: Hazır olma uç noktası.

Bir not ekleyip okuyun:

```bash
curl "${CURL_OPTS[@]}" -s -X POST -H 'Content-Type: application/json' -d '{"text":"ilk not"}' "https://$NOTES_HOST/api/notes"; echo
curl "${CURL_OPTS[@]}" -s "https://$NOTES_HOST/api/notes"; echo
oc logs deployment/notes-api | head -n 20
```

**Açıklama:** `-X POST` isteğin yöntemini, `-H` başlığı, `-d` gövdeyi verir. Uygulama veritabanı ayarlanmadığı için notları **bellekte** tutar (`"store": "memory"`); Pod yeniden başlayınca notlar kaybolur. Bu bilinçli bir sınırdır; kalıcı veritabanı M08'de. `oc logs` çıktısında gunicorn'un açılış satırlarını ve bellek içi depo uyarısını görürsünüz.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `oc logs` kısaltılmış):**

```text
{"id": 1, "text": "ilk not", "created_at": "2026-12-10T14:08:00Z"}
[{"id": 1, "text": "ilk not", "created_at": "2026-12-10T14:08:00Z"}]
---> Using gunicorn.conf.py
---> Serving application with gunicorn ...
[2026-12-10 14:07:54 +0000] [1] [INFO] Starting gunicorn 27.0.1
[2026-12-10 14:07:54 +0000] [1] [INFO] Listening at: http://0.0.0.0:8080 (1)
...
2026-12-10 14:07:54,292 INFO notes_api: notes-api v1 (env=local) starting on notes-api-5449bf5cc5-d7vm7; storage: in-memory (data is lost on restart and not shared between replicas)
2026-12-10 14:07:54,292 WARNING notes_api: DATABASE_URL and POSTGRESQL_HOST are not set: using the in-memory store; notes are lost on restart and not shared between replicas
...
10.217.0.2 - - [10/Dec/2026:14:08:00 +0000] "GET /api/version HTTP/1.1" 200 115 "-" "curl/8.12.1"
...
2026-12-10 14:08:00,492 INFO notes_api: created note id=1
10.217.0.2 - - [10/Dec/2026:14:08:00 +0000] "POST /api/notes HTTP/1.1" 201 67 "-" "curl/8.12.1"
```

Erişim satırlarındaki `10.217.0.2` istemcinin değil router'ın adresidir: Route üzerinden gelen istekler uygulamaya router'dan ulaşır.

**Doğrulama:** `/api/version` → `"version": "v1"`; `/healthz` ve `/readyz` → `200`; eklediğiniz not listede.

### Adım 6 — ImageStream'i inceleyin ve `v1` etiketi verin

```bash
oc get is notes-api
oc describe is notes-api
oc tag notes-api:latest notes-api:v1
oc get istag
```

**Açıklama (ders notu 5.8.2–5.8.3):**

- `oc get is`: ImageStream'in dahili registry adresini (`IMAGE REPOSITORY`) ve etiketlerini gösterir.
- `oc describe is`: Her etiketin şu anki digest'ini (`*` işaretli) ve geçmişini gösterir. Şu an `latest` altında tek satır var.
- `oc tag notes-api:latest notes-api:v1`: "`latest`'in **şu an** gösterdiği image'a `v1` adını ver." Sonra `latest` değişse bile `v1` aynı digest'te kalır.
- `oc get istag`: Etiketleri tek tek listeler. `notes-api:latest` ve `notes-api:v1` aynı digest'i göstermelidir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `oc tag` ve `oc get istag`):**

```text
Tag notes-api:v1 set to notes-api@sha256:68c8694543d02693182b83170e541f1179be34e461d09e1fca8a7f2f87a52aa4.
NAME               IMAGE REFERENCE                                                                                                                                  UPDATED
notes-api:latest   image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api@sha256:68c8694543d02693182b83170e541f1179be34e461d09e1fca8a7f2f87a52aa4   39 seconds ago
notes-api:v1       image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api@sha256:68c8694543d02693182b83170e541f1179be34e461d09e1fca8a7f2f87a52aa4   1 second ago
```

`oc describe is notes-api` bu anda `latest` altında tek satır gösterdi (`Unique Images: 1`, `Tags: 1`); `v1` verildikten sonra etiket sayısı 2 olur.

Digest'i not alın; Adım 7'de karşılaştıracaksınız:

```bash
V1_DIGEST=$(oc get istag notes-api:v1 -o jsonpath='{.image.metadata.name}')
echo "$V1_DIGEST"
```

**Açıklama:** `ImageStreamTag`'in `image.metadata.name` alanı image'ın digest'idir (`sha256:…`).

![LAB-07-04 Adım 6: ImageStream ve v1 etiketi](images/LAB-07-04-adim-6.png)

**Görüntüde neye bakmalısınız?** (`oc describe is` çıktısı görüntüde yok.)

1. **1 numaralı çerçeve** — `notes-api ... latest`: ImageStream'in tek etiketi şimdilik `latest`.
2. **2 numaralı çerçeve** — `Tag notes-api:v1 set to notes-api@sha256:68c8...`: `oc tag`, `latest`'in **o anki** digest'ine `v1` adını verdi.
3. **3 numaralı çerçeve** — `notes-api:latest` ve `notes-api:v1` aynı digest'i gösteriyor.
4. **4 numaralı çerçeve** — `V1_DIGEST` değişkenine alınan digest; Adım 7'de karşılaştıracaksınız.

**Doğrulama:** İki etiket aynı digest'i gösteriyor.

### Adım 7 — Yeniden build edin ve otomatik rollout'u izleyin

Önce şu anki revizyonlara ve ReplicaSet'lere bakın:

```bash
oc rollout history deployment/notes-api
oc get rs -l deployment=notes-api
oc rollout history deployment/notes-api --revision=1 | grep -i image
```

**Açıklama:**

- `oc rollout history`: Deployment'ın revizyonlarını listeler. Henüz tek bir build yapmış olsanız da genellikle **iki** revizyon görürsünüz.
- `oc get rs -l deployment=notes-api`: Deployment'ın ReplicaSet'lerini listeler. Biri `DESIRED 1` (çalışan uygulama), diğeri `DESIRED 0`'dır.
- `oc rollout history … --revision=1`: Birinci revizyonun Pod şablonunu yazar; `grep -i image` yalnızca image satırını bırakır. Image alanı **boştur** (tek bir boşluk karakteri).

**Neden iki revizyon var?** `oc new-app`, image tetikleyicisi olan container'ların image alanına geçici olarak tek bir boşluk (`" "`) yazar; amaç, tetikleyici gerçek image'ı yazdığında iki kez rollout olmamasıdır (`openshift/oc` `release-4.22`, `pkg/helpers/newapp/app/app.go`). Ancak Deployment denetleyicisi Deployment oluşur oluşmaz bu yer tutucu (placeholder) şablonla revizyon 1'i ve bir ReplicaSet açar. Boşluklu image ile Pod oluşturulamadığı için bu ReplicaSet hiç Pod üretmez (olaylarında `FailedCreate` görürsünüz: `oc get events --field-selector reason=FailedCreate`). İlk build bitip tetikleyici gerçek image'ı yazınca revizyon 2 oluşur. Bu yüzden revizyon numaralarına ezbere güvenmeyin; hangi revizyonun hangi image'ı taşıdığını her zaman `--revision=N` ile okuyun.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
deployment.apps/notes-api 
REVISION  CHANGE-CAUSE
1         <none>
2         <none>

NAME                   DESIRED   CURRENT   READY   AGE
notes-api-5449bf5cc5   1         1         1       39s
notes-api-dc974fc87    0         0         0       104s
    Image:	 
```

![LAB-07-04 Adım 7: iki revizyon ve yer tutucu ReplicaSet](images/LAB-07-04-adim-7a.png)

**Görüntüde neye bakmalısınız?** (Görüntünün son komutu `FailedCreate` olaylarını listeler.)

1. **1 numaralı çerçeve** — Revizyon `1` ve `2`: Tek build yaptığınız halde iki revizyon var.
2. **2 numaralı çerçeve** — `notes-api-dc974fc87 0 0 0`: Yer tutucu şablonun ReplicaSet'i; hiç Pod'u yok ve daha eski (`104s`).
3. **3 numaralı çerçeve** — `Image:` satırı boş: Revizyon 1'in image alanı tek bir boşluktur.
4. **4 numaralı çerçeve** — `Invalid value: " ": must not have leading or trailing whitespace`: Bu ReplicaSet'in neden Pod üretemediği.

Şimdi yeniden build edin:

```bash
oc start-build notes-api --follow
```

**Açıklama:**

- `oc start-build notes-api --follow`: BuildConfig'ten yeni bir build (`notes-api-2`) başlatır ve logunu izler. Kod değişmedi ama build yeniden yapılır; gerçek hayatta bunu Git'e yeni bir commit gönderdikten sonra yaparsınız (webhook ile otomatik de olabilir, ders notu 5.7.5). İkinci build, bağımlılık katmanları önbellekte olmadığı için ilki kadar sürebilir.

Build bittikten sonra:

```bash
oc get builds
oc describe is notes-api
oc get istag
oc rollout status deployment/notes-api --timeout=180s
oc rollout history deployment/notes-api
curl "${CURL_OPTS[@]}" -s "https://$NOTES_HOST/api/version"; echo
```

**Açıklama:**

- `oc describe is`: `latest` etiketinin altında artık iki satır var: `*` işaretli yeni digest ve altında öncekisi. Yeniden build edilen image, içindeki dosya zaman damgaları farklı olduğu için yeni bir digest alır (provada `sha256:68c8...` → `sha256:410d...`; kod aynıydı).
- Log biter bitmez çalıştırılan `oc get builds` yeni build'i birkaç saniye `Running` gösterebilir (Adım 3'teki gibi).
- `oc get istag`: `latest` yeni digest'i, `v1` hâlâ eskisini gösterir.
- `oc rollout history`: Yeni bir revizyon (yukarıdaki örnekte `3`) oluştu. Siz Deployment'a dokunmadınız: image tetikleyicisi `latest`'in değiştiğini gördü ve Deployment'ın image alanını güncelledi.
- `/api/version` yanıtındaki `hostname` yeni Pod'un adıdır; sürüm hâlâ `v1`'dir çünkü kod değişmedi.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `oc describe is` kısaltılmış, `oc rollout history` ve `curl`):**

```text
latest
  no spec tag

  * image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api@sha256:410dad18fdc25830b4bff107de38416b36def37dc78d76f719f12903fcd84a55
      1 second ago
    image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api@sha256:68c8694543d02693182b83170e541f1179be34e461d09e1fca8a7f2f87a52aa4
      About a minute ago

v1
  tagged from notes-api@sha256:68c8694543d02693182b83170e541f1179be34e461d09e1fca8a7f2f87a52aa4
...
deployment.apps/notes-api 
REVISION  CHANGE-CAUSE
1         <none>
2         <none>
3         <none>

{"app": "notes-api", "version": "v1", "env": "local", "hostname": "notes-api-5bc55857c8-dlj2c", "store": "memory"}
```

İkinci build 56 saniye sürdü (ilki 1 dk 7 sn); builder image'ı node'da artık hazırdı.

Karşılaştırın:

```bash
oc get istag notes-api:latest -o jsonpath='{.image.metadata.name}{"\n"}'
echo "$V1_DIGEST"
```

![LAB-07-04 Adım 7: yeniden build ve otomatik rollout](images/LAB-07-04-adim-7b.png)

**Görüntüde neye bakmalısınız?** (Build logu ve `oc describe is` kısaltıldı.)

1. **1 numaralı çerçeve** — `notes-api-2 ... Running`: Log bittiği anda build nesnesinin durumu henüz güncellenmemişti.
2. **2 numaralı çerçeve** — `notes-api:latest ...@sha256:410d...`: `latest` yeni image'a geçti; altındaki `v1` hâlâ `68c8...`.
3. **3 numaralı çerçeve** — Revizyon `3`: Siz Deployment'a dokunmadınız; tetikleyici yeni bir rollout başlattı.
4. **4 numaralı çerçeve** — `latest` digest'i.
5. **5 numaralı çerçeve** — `V1_DIGEST`: İki digest farklı.

**Doğrulama:** İki digest farklı; Deployment'ın revizyon sayısı bir arttı (örnekte 3); uygulama çalışıyor. Notlarınıza yazın: "Yeni build → ImageStreamTag değişti → tetikleyici → rollout."

> **Not:** Adım 5'te eklediğiniz not artık yok: yeni Pod'un belleği boş (provada `curl … /api/notes` → `[]`). Bellek içi deponun neden üretim için uygun olmadığını kendi gözünüzle gördünüz.

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| Build'ler | `oc get builds` | `notes-api-1` ve `notes-api-2` `Complete` |
| BuildConfig | `oc get bc notes-api -o jsonpath='{.spec.strategy.type}{"\n"}'` | `Source` |
| ImageStream etiketleri | `oc get istag` | `notes-api:latest` ve `notes-api:v1`; farklı digest'ler |
| Tetikleyici | `oc set triggers deployment/notes-api` | `notes-api:latest` image tetikleyicisi |
| Rollout geçmişi | `oc rollout history deployment/notes-api` | En az 3 revizyon (yer tutucu + iki build) |
| Uygulama | `curl "${CURL_OPTS[@]}" -s "https://$NOTES_HOST/api/version"` | `"version": "v1"` |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `oc new-app` → `unable to locate any images in image streams … "python:3.12-ubi9"` | Builder etiketi bu cluster'da yok | Adım 2'deki yedek komut; `oc get istag -n openshift \| grep python` ile mevcut etiketlere bakın |
| `oc new-app` → `error: … already exists` | Önceki denemeden kalmış nesneler | Temizlik bölümündeki komutlarla silip yeniden deneyin |
| Build `Failed`, logda `error: build error: … unable to access 'https://github.com/…'` | Cluster GitHub'a erişemiyor (ENV-01: VM'in internet erişimi) | VM'de `curl -sI https://github.com`; DNS ve proxy ayarları |
| Build `Failed`, logda `fatal: … not found` veya `context-dir` hatası | `--context-dir` yanlış yazıldı | `oc describe bc notes-api` ile `ContextDir`'i kontrol edin; nesneleri silip doğru yolla yeniden oluşturun |
| Build `Failed`, logda `pip` hatası | Python paket deposuna erişilemiyor | VM/cluster internet erişimi; `oc logs build/notes-api-1` ile tam hatayı okuyun |
| Build uzun süre `Pending` | Build kotası dolu (ENV-00) veya node kaynakları yetersiz (ENV-01) | `oc describe build notes-api-1` olayları; ENV-00'da `oc describe quota`; eski build Pod'larını silin |
| Build tamam ama uygulama Pod'u `CrashLoopBackOff` | Uygulama açılırken hata veriyor | `oc logs deployment/notes-api`; `FAULT_MODE` ayarlı mı (`oc set env deployment/notes-api --list`) |
| Route `503` | Pod hazır değil | `oc get pods`; `oc get endpointslices -l kubernetes.io/service-name=notes-api` |
| `oc tag` → `error: … not found` | `latest` etiketi henüz yok (build bitmedi) | Build'in `Complete` olmasını bekleyin |
| `oc start-build` sonrası yeni revizyon oluşmadı | Yeni image aynı digest'i aldı veya tetikleyici duraklatılmış | `oc describe is notes-api`; `oc set triggers deployment/notes-api` |
| `oc new-app` → `warning: Cannot check if git requires authentication.` / `Cannot find git` (ENV-01 VM) | VM'de `git` kurulu değil | Zararsız; build cluster'da yapılır. Devam edin |
| `oc describe bc` olaylarında `BuildConfigTriggerFailed ... has already instantiated a build for imageid ...` | İki tetikleyici (`ConfigChange`, `ImageChange`) aynı ilk build'i başlatmak istedi | Zararsız; `oc get builds` tek build gösteriyorsa sorun yok |
| `oc get builds` log bittiği halde `Running` diyor | `Build` nesnesinin durumu birkaç saniye geç güncellenir | Birkaç saniye bekleyip tekrarlayın |

## Temizlik

> **LAB-07-05'e devam edecekseniz** temizlik yapmayın: `notes-api` Deployment'ı, Route'u ve `notes-api:v1` etiketi sonraki lablarda kullanılır.

> **Uyarı (yıkıcı işlem):** Önce doğru projede olduğunuzu kontrol edin.

```bash
oc whoami
oc project -q
oc delete deployment,service,buildconfig,imagestream -l app=notes-api
oc delete route notes-api --ignore-not-found
oc get all,buildconfig,imagestream,route -l app=notes-api
```

**Açıklama:** `applications/notes-app/README.md` bölüm 11 ile aynı komutlar. BuildConfig silinince ona bağlı `Build`'ler ve build Pod'ları da silinir; ImageStream silinince dahili registry'deki image'lar zamanla budanır (pruning, yönetici işi, M12). Yedek builder komutunu kullandıysanız projede oluşan `python-312` ImageStream'i de `app=notes-api` etiketli olduğu için aynı komutla silinir (doğrulanmalı; provada yedek builder kullanılmadı). Son komut `No resources found` döndürmelidir.

> **Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10):** Bu komutlar LAB-07-07'nin Temizlik bölümünde (aynı komutlar) çalıştırıldı: `deployment`, `service`, `buildconfig` ve `imagestream` silindi, `route.route.openshift.io "notes-api" deleted` yazdı; son `oc get` ve ardından `oc get all,buildconfig,build,imagestream,route` → `No resources found`. Build'ler ve build Pod'ları BuildConfig'le birlikte gitti.

**Challenge 1'i yaptıysanız** `notes-api-docker` nesnelerini de silin (bu nesneler LAB-07-05'te kullanılmaz; LAB-07-05'e devam edecek olsanız da silebilirsiniz):

```bash
oc delete all -l app=notes-api-docker
oc get all -l app=notes-api-docker
```

**Açıklama:** `BuildConfig`, `Build` ve `ImageStream` OpenShift'te `all` kategorisindedir (ders notu 15, kaynaklar); bu yüzden `oc delete all -l app=notes-api-docker` ImageStream'i, BuildConfig'i, build'leri ve build Pod'larını siler. İkinci komut `No resources found` döndürmelidir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Warning: apps.openshift.io/v1 DeploymentConfig is deprecated in v4.14+, unavailable no sooner than v6.0+
buildconfig.build.openshift.io "notes-api-docker" deleted from lab07-notes namespace
build.build.openshift.io "notes-api-docker-1" deleted from lab07-notes namespace
imagestream.image.openshift.io "notes-api-docker" deleted from lab07-notes namespace
```

**Bütün M07 notes lablarını bitirdiyseniz ve ENV-01'deyseniz** projeyi silebilirsiniz:

```bash
oc whoami --show-server
oc delete project lab07-notes
```

ENV-00'da projenizi silmeyin.

## Challenge

1. **Docker stratejisi.** Aynı kodu S2I yerine dizindeki `Containerfile` ile build edin. `oc new-build https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --strategy=docker --name=notes-api-docker` komutunu deneyin ve hata mesajını okuyun (ENV-01 VM'inde `git` olmadığı için mesaj, `git` kurulu bir makinedekinden farklıdır; ikisini de yorumlayın). Sonra `notes-api-docker` adlı bir `ImageStream` ve `spec.strategy.dockerStrategy.dockerfilePath: Containerfile` içeren bir `BuildConfig`'i YAML ile oluşturup build'i başlatın (ders notu 5.7.6). İki image'ın build süresini ve `oc describe istag` çıktısındaki boyutunu karşılaştırın. (Sandbox'ta Docker stratejisi izni doğrulanmalı.)
2. **Kendi fork'unuzdan build.** Repoyu GitHub'da fork edin, `applications/notes-app/api/notes_api/__init__.py` dosyasında `DEFAULT_APP_VERSION`'u `v2` yapıp gönderin, BuildConfig'i fork'unuza yönlendirip yeni build başlatın (`applications/notes-app/README.md` bölüm 9). `/api/version` ne gösteriyor? `notes-api:v1` etiketi hangi image'da kaldı?
3. **Webhook.** `oc describe bc notes-api` çıktısındaki GitHub webhook adresini bulun. Adresteki `<secret>` yerine gelecek değeri ekrana basmadan nasıl elde edersiniz? Bu adresi GitHub'a eklemek ENV-00'da ve ENV-01'de çalışır mı? Neden?
4. **Belirli bir commit.** `oc start-build notes-api --commit=<SHA> --follow` ile reponun eski bir commit'ini build edin. `oc describe build` çıktısında hangi commit'in build edildiğini gösterin.

**İpucu 1:** `oc new-build` hangi dosya adını arıyor? YAML için ders notu 5.7.6: `ImageStream` ve `BuildConfig`'i bir dosyaya yazıp `oc apply -f DOSYA` ile uygulayın. Kendi dosyanızı yazdıktan sonra karşılaştırmak için hazır kopya: `labs/files/lab-07-04/notes-api-docker.yaml`. **İpucu 2:** `oc patch bc/notes-api --type=merge -p '{"spec":{"source":{"git":{"uri":"…"}}}}'`. **İpucu 3:** `jsonpath` ile `spec.triggers` içindeki `github.secret` alanı; ama nereye yazdığınıza dikkat edin. **İpucu 4:** Commit SHA'sını GitHub'daki geçmişten alın.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 0–1 ~5 dk, Adım 2 ~3 dk, Adım 3 ~8 dk (build beklemesi; bu sürede 5.8'i birlikte okuyun veya D4 demosundaki logu yorumlayın), Adım 4 ~7 dk, Adım 5 ~5 dk, Adım 6 ~4 dk, Adım 7 ~8 dk (ikinci build), temizlik — (LAB-07-05'e devam).
- **Ders öncesi:** Kendi ortamınızda `oc get istag python:3.12-ubi9 -n openshift`'i çalıştırın ve bir build'i baştan sona yapın; ilk build süresini not edin. Sandbox'ta build Pod'ları `compute-build` kotasını kullanır (istek toplamı 3 CPU / 14Gi; Sandbox şablonu `ns_dev.yaml`). Şablonda eşzamanlı build **sayısı** için ayrı bir sınır yoktur; kota kaynak bazlıdır, kota dolunca yeni build Pod'u kota açılana kadar oluşturulamaz.
- **En çok takılınan yer:** `--context-dir`'in yanlış yazılması ve build'in bitmesini beklemeden `oc tag` çalıştırmak. İkincisi için Adım 3'teki `oc get builds` → `Complete` kontrolünü vurgulayın.
- **Vurgulanacak noktalar:** (1) BuildConfig tarif, Build tek bir çalıştırma. (2) ImageStream registry değildir; işaretçi ve geçmiştir. (3) Yeni build → etiket değişir → tetikleyici → rollout zinciri. (4) `oc get bc -o yaml` gizli değer içerir. (5) Revizyon 1, `oc new-app`'in yer tutucu image'ı (`" "`) ile oluşur ve Pod üretmez; revizyon numarasına değil, `--revision=N` içeriğine bakılır (LAB-07-05 Challenge 1'de önemli).
- **Sınıfa sorular:** "Build Pod'u neden `Completed` olarak kalıyor?" "`v1` etiketi `latest`'ten farklı olarak neden değişmedi?"
- **Hızlı yol:** Build'ler sınıfta çok yavaşsa öğrencilerin bir kısmı Adım 7'yi atlayabilir; tetikleyici zincirini eğitmen D4 demosunda gösterir.
- Ayrıntılı zaman planı ve demo (D4): `instructor/notes.md`, `instructor/demo-script.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): ENV-01 yolu geçti (Adım 0–7; temizlik LAB-07-07'nin aynı komutlarıyla; Challenge 1 ve 3 çalıştırıldı). Challenge 1'deki `oc new-build` hata metni VM'de `git` olmadığı için belgedekinden farklı çıktı. Challenge 2 (fork) ve 4 (commit), yedek builder yolu ve ENV-00 prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `developer` |
| Ürün sürümleri | `build.openshift.io/v1`, `image.openshift.io/v1`, `apps/v1`, `route.openshift.io/v1`; builder `openshift/python:3.12-ubi9` (yedek `registry.access.redhat.com/ubi9/python-312:9.9`) |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-07-04-*.png`; özet: [`../evidence/README.md`](../evidence/README.md). Build logundaki `Author` satırı (kişisel e-posta) görüntülere ve metne alınmadı |
| Statik kontrol | `oc new-app` davranışı ve tetikleyici annotation'ı, `oc start-build` bayrakları, `oc new-build --strategy=docker`'ın yalnızca `Dockerfile` adını tanıması `openshift/oc` `release-4.22` kaynağından; `python:3.12-ubi9` etiketi `cluster-samples-operator` `release-4.22` ve `release-5.0`'dan; `dockerfilePath` belgeden; uygulama uç noktaları ve komutlar `applications/notes-app/README.md` ile hizalı |
| Provada kapanan maddeler | Build log satırlarının gerçek metni; yeniden build'in yeni digest üretmesi (`68c8…` → `410d…`); yer tutucu revizyon 1 ve ReplicaSet olay metni; build süreleri (1. build 1m7s, 2. build 56s); YAML'lı Docker build'i (58 sn) ve boyutlar (`401.9MB in 9 layers` / S2I `403.1MB in 5 layers`); webhook adreslerinde `<secret>`; `oc create route`'un adlı portu Route'a yazması (`8080-tcp`) |
| Provada farklı çıkan | `git`'siz VM'de Challenge 1'in `oc new-build` hatası "none of the arguments provided could be classified as a source code location" oldu ("No Dockerfile was found" görülemedi); Challenge metni ve çözüm anahtarı iki mesajı da anlatacak şekilde güncellendi. `--follow` bittikten hemen sonra `oc get builds` build'i kısa süre `Running` gösterdi |
| Açık engeller | Doğrulanmalı: Sandbox'ta builder etiketinin varlığı ve `compute-build` kotası; yedek builder ile oluşan `python-312` ImageStream'inin `app=notes-api` etiketini alması; Sandbox'ta Docker stratejisi izni; `git` kurulu bir makinede "No Dockerfile was found" metni |

## Kaynaklar

- `oc new-app` ile Git'ten build: `openshift/openshift-docs`, `enterprise-4.22`, `modules/cli-using-cli-new-app.adoc`; <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/newapp/newapp.go> — 2026-12-08
- S2I ve build başlatma: `modules/builds-strategy-s2i-build.adoc`, `modules/builds-basic-start-build.adoc`; `oc start-build`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/startbuild/startbuild.go> — 2026-12-08
- Docker stratejisi ve `dockerfilePath`: `modules/builds-strategy-docker-build.adoc`, `modules/builds-strategy-dockerfile-path.adoc`; `oc new-build`'in `Dockerfile` araması: <https://github.com/openshift/oc/blob/release-4.22/pkg/helpers/newapp/dockerfile/finder.go> — 2026-12-08
- Webhook tetikleyicileri: `modules/builds-webhook-triggers.adoc` — 2026-12-08
- ImageStream ve etiketleme: `modules/images-imagestream-use.adoc`, `modules/images-tag.adoc`; Deployment image tetikleyicisi: `modules/images-triggering-updates-imagestream-changes-kubernetes-cli.adoc` — 2026-12-08
- Python builder etiketleri: <https://github.com/openshift/cluster-samples-operator/blob/release-4.22/assets/operator/ocp-x86_64/python/imagestreams/python-rhel.json> — 2026-12-08
- Uygulama: [`applications/notes-app/README.md`](../../../applications/notes-app/README.md), bölüm 3, 4, 7.1, 9 ve 11
