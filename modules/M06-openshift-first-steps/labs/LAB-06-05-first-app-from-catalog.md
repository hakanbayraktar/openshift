# LAB-06-05 — Katalogdan İlk Uygulama

Bu labda Web Console'un yazılım kataloğundan (software catalog) hazır bir örnek uygulamayı dağıtır, uygulamanın dışarıdan erişilebilir adresine (`Route`) tarayıcı ve `curl` ile ulaşır, sonra Console'un arka planda sizin yerinize oluşturduğu bütün nesneleri `oc` ile bulur ve etiketle süzersiniz.

| | |
|---|---|
| **Modül** | M06 — OpenShift ile İlk Adımlar |
| **Seviye** | Seviye 1 |
| **Süre** | ~30 dk (build süresi dahil; build'in ilk çalışması birkaç dakika sürebilir) |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM; Console ve Route Mac'ten SOCKS tüneliyle) |
| **Gerekli yetki** | developer (kendi projeniz) |
| **Öğrenci başına ortam** | Kendi Sandbox'ı veya kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Console'da **Ecosystem → Software Catalog**'dan (veya Developer görünümünde **+Add**'den) bir örneği **dağıtabileceksiniz**.
- Uygulamanın `Route` adresine tarayıcıdan ve `curl` ile **erişebileceksiniz**.
- Katalog dağıtımının oluşturduğu kaynak zincirini (`BuildConfig`, `Build`, `ImageStream`, `Deployment`, `ReplicaSet`, `Pod`, `Service`, `Route`, Secret'lar) `oc get` ile **listeleyebilecek** ve etiketle **süzebileceksiniz**.
- Aynı uygulamayı (isteğe bağlı) `oc new-app` ile komut satırından **oluşturabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** ~23 dk (build ~2–5 dk, ölçülmedi) · **Temizlik:** 5 dk · challenge (isteğe bağlı) 10 dk
- **Uzun bekleme:** Build sırasında (Adım 3) ders notunun 5.7 bölümündeki diyagramı inceleyin.

## Ön Koşullar

- [ ] Ders notunun 5.7 bölümünü (katalogdan ilk uygulama) okudunuz.
- [ ] LAB-06-01 (Console turu) ve LAB-06-02 (`oc` girişi).
- [ ] Ön kontrol:

```bash
oc whoami
oc whoami --show-server
oc project -q
```

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | Katalogda `Httpd` örneğinin bulunduğu ve Sandbox'ta build'in çalıştığı doğrulanmalı. Build, `compute-build` kotasını kullanır. Route adresi internetten erişilebilir; kendi bilgisayarınızdan `curl` çalışır. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Adım 0'da `lab06-catalog` projesi oluşturulur. OpenShift Local'ın kurulum yapılandırması `openshift-samples`, `Build` ve `ImageRegistry` yeteneklerini açık tutar. Route adresi yalnızca VM'in içinden (ve SOCKS tünelli Mac tarayıcısından) çözülür; Adım 4'te yedek yol var. Adımlar GCP VM'de prova edilecek. |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | Route adresi doğrudan tarayıcınızda açılır (ad çözümlemesi doğrulanmalı). |

## Senaryo

Ekibiniz küçük bir tanıtım sayfasını hızlıca yayına almak istiyor. Elinizde bir Git deposu var ama container image'ı yok. OpenShift'in kataloğundaki `Httpd` örneği, Git'teki statik siteyi Red Hat'in Apache HTTP Server builder image'ı ile birleştirip image üretir (Source-to-Image, S2I), Deployment'ı kurar, Service ve Route'u oluşturur. Siz yalnızca formu doldurursunuz; bu labda arkada ne olduğunu da göreceksiniz. Build ve S2I ayrıntısı M07'dedir.

```mermaid
flowchart LR
    G["github.com/sclorg/httpd-ex"] --> BC["BuildConfig hello-httpd"]
    BI["ImageStream openshift/httpd<br/>(builder)"] --> BC
    BC -->|"Build hello-httpd-1"| IS["ImageStream hello-httpd"]
    IS --> D["Deployment hello-httpd"] --> P["Pod"]
    SVC["Service hello-httpd :8080"] --> P
    R["Route hello-httpd"] --> SVC
    U["Tarayıcı / curl"] --> R
```

Oluşturulacaklar: Yukarıdaki nesneler (adları `hello-httpd`) ve build tetikleme Secret'ları; ENV-01'de `lab06-catalog` projesi. Temizlikte hepsi silinir.

> **Not — Örnek seçimi:** Bu labda `Httpd` örneği kullanılır: build'i hızlıdır (derleme yok, yalnızca dosya kopyalama), iki ortamda da bulunması beklenir ve OpenShift'in standart S2I builder image'larından birini kullanır. Katalogda bulamazsanız veya build başarısız olursa Adım 2'deki **yedek yolu** (hazır image'dan dağıtım) uygulayın.

---

## Adımlar

### Adım 0 — Projeyi hazırlayın

**ENV-00:** Kendi projenizde kalın ve önceki denemelerden `hello-httpd` kalmadığını kontrol edin:

```bash
oc get all -l app=hello-httpd
```

**ENV-01:**

```bash
oc new-project lab06-catalog --display-name="LAB-06-05 Catalog"
oc get imagestream httpd -n openshift
```

**Açıklama:** ENV-00'da komut `No resources found` yazmalıdır. ENV-01'de yeni proje oluşturulur. `oc get imagestream httpd -n openshift`, örneğin kullanacağı builder image'ın paylaşımlı `openshift` projesinde bulunduğunu gösterir; bütün kimliği doğrulanmış kullanıcıların bu projedeki ImageStream'leri okuyabilmesi beklenir (doğrulanmalı). Bu komutu ENV-00'da da deneyebilirsiniz.

**Örnek çıktı (ENV-01, ikinci komut):**

```text
NAME    IMAGE REPOSITORY                                                         TAGS                         UPDATED
httpd   default-route-openshift-image-registry.apps-crc.testing/openshift/httpd   2.4-ubi9,2.4-ubi8,latest,…   2 weeks ago
```

**Doğrulama:** ENV-00: `No resources found`. ENV-01: `lab06-catalog` projesindesiniz ve `httpd` ImageStream'i var.

### Adım 1 — Katalogda örneği bulun

1. Console'da Project seçicide doğru projeyi seçin (ENV-00: `<KULLANICI>-dev`; ENV-01: `lab06-catalog`).
2. Sol menüden **Ecosystem → Software Catalog**. (Developer görünümünde: **+Add** → **Samples** veya **All services**.)
3. Sol taraftaki tür (**Type**) süzgecinden **Samples**'ı seçin veya arama kutusuna `httpd` yazın.
4. **Httpd** kartına tıklayın; açılan panelde açıklamayı okuyun ve **Create**'e tıklayın.

**Açıklama:** Katalog, örnekleri, builder image'ları, Helm chart'larını ve şablonları tek yerde toplar. Bir "sample", hazır bir Git deposunu bir builder image ile eşleştirir. Katalogdaki örneklerin bir kısmı Cluster Samples Operator'dan gelir; bu Operator 4.21–5.0 arasında "deprecated" olarak işaretlidir ama mevcuttur (ders notu 5.7).

**Doğrulama:** **Create Sample application** (veya benzeri adlı) form açıldı. Form ve kart adları doğrulanmalı.

### Adım 2 — Formu doldurun ve oluşturun

1. **Name:** `hello-httpd`
2. **Builder Image Version:** varsayılanı bırakın.
3. **Git Repo URL:** formda hazır gelen `https://github.com/sclorg/httpd-ex.git` adresini bırakın.
4. **Create**'e tıklayın. Console sizi **Topology**'ye götürür.

**Açıklama:** Form, girdiğiniz adla bir `BuildConfig`, bir `ImageStream`, bir `Deployment`, bir `Service` ve bir `Route` oluşturur ve ilk build'i başlatır. Örnek formlarında Route oluşturma genellikle varsayılan olarak açıktır (doğrulanmalı).

**Yedek yol (katalogda örnek yoksa veya build başarısız olursa):** Üst çubukta **+** → **Container images** → **Image name from external registry**: `registry.access.redhat.com/ubi10/httpd-24:10.3` → **Name:** `hello-httpd` → Route oluşturma seçeneği işaretli → **Create**. Bu yolda build ve `BuildConfig` oluşmaz; Adım 3'ü atlayıp Adım 4'e geçin. Sayfa Apache'nin varsayılan test sayfasını gösterir.

**Doğrulama:** Topology'de `hello-httpd` dairesi belirdi; dairenin sol alt köşesinde build simgesi var.

### Adım 3 — Build'i izleyin

Topology'de daireye tıklayın; sağdaki panelde **Resources** sekmesinde **Builds** bölümünde `hello-httpd-1` build'ini ve durumunu görün. **View logs** bağlantısıyla build logunu açın. Aynı anda terminalde:

```bash
oc get builds
oc logs -f bc/hello-httpd
```

**Açıklama:**

- `oc get builds`: Projedeki build'leri listeler; `STATUS` sütunu `Pending`, `Running`, `Complete` veya `Failed` olur.
- `oc logs -f bc/hello-httpd`: `BuildConfig`'in en son build'inin logunu canlı izler (`bc`, `buildconfig`'in kısa adıdır). Build bitince komut kendiliğinden sona erer.

**Örnek çıktı (kısaltılmış):**

```text
NAME            TYPE     FROM          STATUS    STARTED          DURATION
hello-httpd-1   Source   Git@1a2b3c4   Running   20 seconds ago
Cloning "https://github.com/sclorg/httpd-ex.git" ...
	Commit:	1a2b3c4 ...
---> Enabling s2i support in httpd24 image
---> Installing application source
...
Successfully pushed image-registry.openshift-image-registry.svc:5000/lab06-catalog/hello-httpd@sha256:...
Push successful
```

**Doğrulama:** `oc get builds` → `hello-httpd-1` `Complete`. Ardından Topology'deki daire koyu maviye döner (Pod çalışıyor).

### Adım 4 — Uygulamaya erişin

Önce Console'dan: Topology'de dairenin sağ üst köşesindeki **Open URL** (dışarı ok) simgesine tıklayın. Sonra terminalden:

```bash
oc get route hello-httpd
HOST=$(oc get route hello-httpd -o jsonpath='{.spec.host}')
TLS=$(oc get route hello-httpd -o jsonpath='{.spec.tls.termination}')
echo "host=$HOST tls=${TLS:-none}"
```

**Açıklama:** `oc get route` Route'un adresini (`HOST/PORT`) ve TLS türünü (`TERMINATION`) gösterir. İki `jsonpath` adresi ve TLS türünü değişkenlere alır; `${TLS:-none}` TLS boşsa `none` yazar.

TLS `none` ise:

```bash
curl -s "http://$HOST/" | head -n 15
```

TLS `edge` (veya başka bir değer) ise:

```bash
curl -sk "https://$HOST/" | head -n 15
```

**Açıklama:** `curl -s` ilerleme çubuğunu gizler; `| head -n 15` yalnızca ilk 15 satırı gösterir. `-k` sertifika doğrulamasını atlar; OpenShift Local'ın uygulama sertifikası kendinden imzalıdır, `-k` yalnızca lab ortamında kabul edilebilir. Sandbox'ta genel olarak güvenilen bir sertifika kullanılması beklenir; orada `-k` gerekmeyebilir.

**Örnek çıktı (sayfanın başı, kısaltılmış):**

```text
<!DOCTYPE html>
<html>
<head>
  <title>Welcome to your static httpd application on OpenShift</title>
...
```

**ENV-01'de `curl: (6) Could not resolve host` alırsanız:** Route adı VM'de çözülmüyordur. OpenShift Local'ın user-mode ağ kipinde Route adlarını VM'in `/etc/hosts` dosyasına otomatik eklediği kaynak koddan anlaşılmaktadır ama bu kurulumda doğrulanmalıdır (ENV-01 kılavuzu, Faz I). Adı geçici olarak `127.0.0.1`'e zorlayın:

```bash
getent hosts "$HOST"
curl -s --resolve "$HOST:80:127.0.0.1" "http://$HOST/" | head -n 15
```

**Açıklama:** `getent hosts` adın VM'de neye çözüldüğünü gösterir (boşsa çözülmüyor). `--resolve AD:PORT:IP`, `curl`'e bu adı yalnızca bu istek için verilen IP'ye göndermesini söyler; `/etc/hosts`'a dokunmaz. TLS'li Route için portu `443` yapıp `https://` ve `-k` kullanın. Mac tarayıcısından tünel üzerinden açmak için adın VM'de çözülmesi gerekir; gerekirse ENV-01 kılavuzu Faz I'deki `/etc/hosts` satırını ekleyin (sudo ister; işiniz bitince silin).

**Doğrulama:** Tarayıcıda ve `curl` çıktısında örnek sayfanın başlığı görünüyor.

### Adım 5 — Console sizin yerinize ne oluşturdu?

```bash
oc get all -l app=hello-httpd
oc get bc,build,is -l app=hello-httpd
oc get secret,configmap -l app=hello-httpd
oc get deployment hello-httpd -o jsonpath='{.metadata.labels}{"\n"}'
oc describe deployment hello-httpd | grep -i -A2 -E 'annotations|image'
```

**Açıklama:**

- `oc get all -l app=hello-httpd`: Pod, Service, Deployment, ReplicaSet ve OpenShift'te `all` kategorisine giren `BuildConfig`, `Build`, `ImageStream` ve `Route` türlerini listeler.
- `oc get bc,build,is -l ...`: Build zincirini ayrıca, kısa adlarla gösterir.
- `oc get secret,configmap -l ...`: `all` kategorisinde olmayan türler. Build'i Git sağlayıcısından tetiklemek için oluşturulan webhook Secret'larının bu etiketi taşıyıp taşımadığı doğrulanmalı; listede yoksa `oc get secret | grep hello-httpd` ile bakın.
- `{.metadata.labels}`: Console'un eklediği etiketler: `app`, `app.kubernetes.io/component`, `app.kubernetes.io/instance`, `app.kubernetes.io/name`, `app.kubernetes.io/part-of` gibi (doğrulanmalı). `app.kubernetes.io/part-of` Topology'deki uygulama grubunu belirler.
- `oc describe ... | grep ...`: Deployment'ın image'ının bir ImageStream'den geldiğini gösteren annotation'ları (ör. `image.openshift.io/triggers`) arar.

**Örnek çıktı (ilk komut, kısaltılmış):**

```text
NAME                               READY   STATUS      RESTARTS   AGE
pod/hello-httpd-1-build            0/1     Completed   0          4m
pod/hello-httpd-7c8d9f6b5-q9xzt    1/1     Running     0          2m

NAME                  TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)             AGE
service/hello-httpd   ClusterIP   10.217.4.211   <none>        8080/TCP,8443/TCP   4m

NAME                          READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/hello-httpd   1/1     1            1           4m

NAME                                    DESIRED   CURRENT   READY   AGE
replicaset.apps/hello-httpd-7c8d9f6b5   1         1         1       2m

NAME                                         TYPE     FROM   LATEST
buildconfig.build.openshift.io/hello-httpd   Source   Git    1

NAME                                     TYPE     FROM          STATUS     STARTED         DURATION
build.build.openshift.io/hello-httpd-1   Source   Git@1a2b3c4   Complete   4 minutes ago   1m30s

NAME                                         IMAGE REPOSITORY                                                   TAGS     UPDATED
imagestream.image.openshift.io/hello-httpd   image-registry.openshift-image-registry.svc:5000/lab06-catalog/hello-httpd   latest   2 minutes ago

NAME                                   HOST/PORT                                        PATH   SERVICES      PORT       TERMINATION   WILDCARD
route.route.openshift.io/hello-httpd   hello-httpd-lab06-catalog.apps-crc.testing              hello-httpd   8080-tcp                 None
```

**Yorum:** `hello-httpd-1-build` Pod'u build'i yapan Pod'dur ve iş bitince `Completed` durumunda kalır. İsteğin yolu: **Route → Service → Pod** (ayrıntı M07). Kendi cümlelerinizle her nesnenin görevini, ders notunun 5.7 tablosuyla karşılaştırarak yazın.

**Doğrulama:** Listede en az şu türler var: `BuildConfig`, `Build`, `ImageStream`, `Deployment`, `ReplicaSet`, `Pod`, `Service`, `Route`.

### Adım 6 — İsteğin yolu: Pod → Service → Route

```bash
oc get pods -l deployment=hello-httpd -o wide
oc get svc hello-httpd
oc get endpointslices -l kubernetes.io/service-name=hello-httpd
oc get routes
```

**Açıklama:** Üç halka: Pod (uygulamanın çalıştığı yer, IP'si), Service (sabit cluster içi adres; `EndpointSlice` Pod IP'sini gösterir), Route (cluster dışından gelen isteği Service'e yönlendiren adres). `deployment=hello-httpd` etiketi, Deployment'ın Pod'larına OpenShift'in eklediği etikettir (doğrulanmalı; çalışmazsa `-l app=hello-httpd` kullanın ve build Pod'unu göz ardı edin).

**Doğrulama:** `EndpointSlice`'taki IP, uygulama Pod'unun IP'siyle aynı.

### Adım 7 — (İsteğe bağlı) Aynı işi komut satırından

Console'un yaptığını `oc` ile tekrarlamak için **önce** Temizlik'i uygulayın (aynı adlar çakışır), sonra:

```bash
oc new-app httpd~https://github.com/sclorg/httpd-ex.git --name=hello-httpd -l course-lab=lab-06-05
oc logs -f bc/hello-httpd
oc expose service/hello-httpd -l course-lab=lab-06-05
oc get route hello-httpd
```

**Açıklama:**

- `oc new-app BUILDER~GIT_URL`: `~` işareti "bu Git deposunu bu builder image ile derle" demektir. `httpd`, `openshift` projesindeki builder ImageStream'idir. `--name` bütün nesnelerin adını, `-l` bütün nesnelere eklenecek etiketi belirler. `oc new-app` `BuildConfig`, `ImageStream`, `Deployment` ve `Service` oluşturur, **Route oluşturmaz**.
- `oc expose service/hello-httpd`: Service için TLS'siz bir Route oluşturur (M07). `-l` Route'a da aynı etiketi ekler.

**Doğrulama:** `oc get route hello-httpd` bir adres gösteriyor; Adım 4'teki `curl` aynı sayfayı döndürüyor.

---

## Doğrulama

| Kontrol | Komut / yer | Beklenen |
|---|---|---|
| Build | `oc get builds` | `hello-httpd-1` `Complete` (yedek yolda build yok) |
| Uygulama | `oc get deployment hello-httpd` | `READY 1/1` |
| Erişim | Tarayıcı ve `curl` (Adım 4) | Örnek sayfa başlığı |
| Kaynak zinciri | `oc get all -l app=hello-httpd` | `BuildConfig`, `Build`, `ImageStream`, `Deployment`, `ReplicaSet`, `Pod`, `Service`, `Route` |
| `all` dışı türler | `oc get secret -l app=hello-httpd` (veya `grep`) | Webhook Secret'ları (varsa) |
| İstek yolu | Adım 6 | Route → Service → Pod IP'si |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Katalogda **Samples** veya **Httpd** yok | Samples Operator yok/kapalı veya katalog süzgeci farklı | Arama kutusuna `httpd` yazın; yoksa Adım 2'deki yedek yol |
| Build `Failed`, logda `fatal: unable to access 'https://github.com/...'` | Cluster'dan GitHub'a erişim yok (kurumsal ağ, proxy) | Yedek yolu kullanın; ENV-01'de VM'den `curl -sI https://github.com` ile deneyin |
| Build `Pending` uzun süre | Sandbox'ta build kotası dolu veya node kapasitesi | `oc describe build hello-httpd-1`; `oc describe quota` |
| Build sonrası Pod `ImagePullBackOff` | İç registry erişimi veya ImageStream sorunu | `oc describe pod`; `oc get is hello-httpd`; ENV-01'de `oc get co image-registry` (kubeadmin) |
| `Application is not available` sayfası | Pod henüz hazır değil veya Route yanlış Service'e gidiyor | `oc get pods`; `oc describe route hello-httpd` |
| `curl: (6) Could not resolve host` (ENV-01) | Route adı VM'de çözülmüyor | Adım 4'teki `--resolve` yedeği |
| `curl: (60) SSL certificate problem` | Kendinden imzalı sertifika (ENV-01) | Lab ortamında `-k` |
| `AlreadyExists` (Adım 7) | Console'un oluşturduğu nesneler silinmedi | Önce Temizlik |
| `exceeded quota` (Sandbox) | Eski uygulamalar kotayı dolduruyor | `oc describe quota`; kullanmadıklarınızı silin |

## Temizlik

> **Uyarı (yıkıcı işlem):** Önce doğru projede olduğunuzu kontrol edin.

**Console'dan (önerilen, en eksiksiz yol):** Topology'de `hello-httpd` dairesine (veya etrafındaki uygulama grubuna) sağ tıklayın → **Delete application** (veya **Delete Deployment**) → onay penceresinde adı yazın. Uygulama grubunu silmek, Console'un oluşturduğu bağlı nesneleri birlikte siler (doğrulanmalı).

**`oc` ile:**

```bash
oc whoami
oc project -q
oc delete all -l app=hello-httpd
oc delete all -l course-lab=lab-06-05
oc get secret | grep hello-httpd
```

**Açıklama:**

- `oc delete all -l app=hello-httpd`: Console yolunun etiketli nesnelerini (Route, BuildConfig, Build ve ImageStream dahil) siler.
- `oc delete all -l course-lab=lab-06-05`: Adım 7'yi yaptıysanız `oc new-app` ile oluşturduklarınızı siler; yapmadıysanız `No resources found` yazar.
- `oc get secret | grep hello-httpd`: Webhook Secret'ları kaldıysa adlarını gösterir. Varsa tek tek silin: `oc delete secret AD`.

**ENV-01'de ek olarak:**

```bash
oc whoami --show-server
oc delete project lab06-catalog
```

ENV-01'de Faz I'deki `/etc/hosts` satırını eklediyseniz silin.

**Temizliği doğrulama:** `oc get all -l app=hello-httpd` ve `oc get secret | grep hello-httpd` sonuç döndürmüyor. ENV-01'de `lab06-catalog` projesi yok.

## Challenge

1. Topology'de uygulamayı 2 Pod'a çıkarın ve `curl` ile sayfayı birkaç kez isteyin. Hangi Pod'un yanıt verdiğini nasıl anlarsınız? (Sayfa Pod adını göstermiyor.)
2. Kendi GitHub hesabınızda `sclorg/httpd-ex` deposunu çatallayın (fork), `index.html` başlığını değiştirin ve uygulamayı **kendi deponuzdan** yeniden oluşturun (Console veya `oc new-app`). Değişikliğiniz göründü mü? Yeni bir commit'ten sonra build kendiliğinden başladı mı? Neden?
3. Adım 2'deki yedek yolla (`+ → Container images`) ikinci bir uygulama (`hello-image`) oluşturun ve `oc get all -l app=hello-image` çıktısını `hello-httpd` ile karşılaştırın. Hangi türler yok? Neden?

**İpucu 1:** `oc logs` ile Pod'ların erişim loglarına bakın. **İpucu 2:** `oc start-build hello-httpd`; webhook'lar Git sağlayıcısında tanımlanmadıkça build kendiliğinden başlamaz (M07). **İpucu 3:** Build yoksa `BuildConfig` ve `Build` olmaz.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 0–2 ~6 dk, Adım 3 build beklemesi ~3–5 dk (bu sırada 5.7 diyagramı), Adım 4 ~4 dk, Adım 5–6 ~8 dk, temizlik ~5 dk. Adım 7 isteğe bağlı +8 dk.
- **Ders öncesi:** Örneğin o gün iki ortamda da çalıştığını deneyin (GitHub erişimi, builder image, Samples). Çalışmıyorsa sınıfa baştan yedek yolu (`+ → Container images`) uygulatın.
- **Vurgulanacak noktalar:** (1) Console tek formla 8+ nesne oluşturdu; hepsi `oc get` ile görülebilir. (2) İstek yolu Route → Service → Pod. (3) `oc get all` webhook Secret'larını göstermez; temizlikte unutulur. (4) `oc new-app` Route oluşturmaz, `oc expose` gerekir.
- **Sınıfa sorular:** "Build Pod'u neden `Completed` durumunda kalıyor?" "Sayfayı Pod'dan değil Route'tan istediğimizde arada hangi bileşen var?" (router / Ingress Controller, M07).
- **Takılma noktaları:** ENV-01'de Route adının çözülmemesi; Sandbox'ta eski uygulamaların kotayı doldurması; build loguna bakmadan "uygulama açılmıyor" denmesi.
- **Kapsam notu:** Pod → Service → Route zinciri ve `oc get pods/svc/routes` bu labda **tanışma** düzeyindedir; Ingress Controller, TLS türleri ve NetworkPolicy M07'dedir.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: ENV-00 ve ENV-01, OpenShift Local 2.65.0 / OpenShift 5.0.0) |
| Ürün sürümleri | `httpd` builder ImageStream (`openshift` projesi; etiketler doğrulanmalı), `https://github.com/sclorg/httpd-ex`, yedek: `ubi10/httpd-24:10.3` |
| Kanıt | — (`evidence/LAB-06-05/` henüz yok) |
| Statik kontrol | Menü yolu (**Ecosystem → Software Catalog**) ve Quick create seçenekleri `openshift/console` kaynak kodundan; `oc new-app -l` bayrağı `openshift/oc` kaynak kodundan; Samples Operator durumu 5.0 sürüm notlarından; OpenShift Local yetenekleri `crc-org/snc` `install-config.yaml`'dan doğrulandı |
| Açık engeller | Bütün çıktılar örnektir. Doğrulanmalı: Sandbox ve OpenShift Local kataloğunda `Httpd` örneğinin adı ve formu; Route'un varsayılan oluşturulması ve TLS durumu; Console'un eklediği etiketler; webhook Secret'larının etiketi; **Delete application**'ın sildiği nesneler; `deployment=` Pod etiketi; Route adının VM'de çözülmesi; build süresi; `httpd` ImageStream etiketleri |

## Kaynaklar

- Katalog ve Quick create: <https://github.com/openshift/console/blob/release-5.0/frontend/packages/dev-console/console-extensions.json>, <https://github.com/openshift/console/blob/release-5.0/frontend/public/components/QuickCreate.tsx> — 2026-12-08
- Projeye bileşen ekleme (+Add, Samples): `openshift/openshift-docs`, `enterprise-5.0`, `modules/adding-to-a-project.adoc`, `modules/odc-adding-components-to-an-existing-project.adoc` — 2026-12-08
- Topology görünümü: `modules/odc-viewing-application-topology.adoc` — 2026-12-08
- Cluster Samples Operator'ın durumu: `modules/rn-ocp-release-notes-deprecated-removed-tables.adoc` (`enterprise-5.0`) — 2026-12-08
- `oc new-app` bayrakları: <https://github.com/openshift/oc/blob/release-5.0/pkg/cli/newapp/newapp.go> — 2026-12-08
- OpenShift Local yetenekleri: <https://github.com/crc-org/snc/blob/master/install-config.yaml> — 2026-12-08
- Route adlarının VM'de çözülmesi: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md), Faz I — 2026-12-07
- Örnek uygulama deposu: <https://github.com/sclorg/httpd-ex>
