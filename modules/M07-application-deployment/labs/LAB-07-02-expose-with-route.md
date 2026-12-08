# LAB-07-02 — Route ile Dışarıya Açma

Bu labda LAB-07-01'deki `hello-web` uygulamasını önce TLS'siz (HTTP) bir Route ile, ardından HTTP isteklerini HTTPS'e yönlendiren edge TLS'li bir Route ile cluster dışına açarsınız. İsteğin Pod → Service → Route yolunu halka halka izler, "Application is not available" sayfasını bilerek üretirsiniz. Ek adımda projenizdeki NetworkPolicy'leri okur ve (ENV-01'de) etkilerini `curl` ile gösterirsiniz.

| | |
|---|---|
| **Modül** | M07 — Uygulama Dağıtımı |
| **Seviye** | Seviye 1 |
| **Süre** | ~35 dk (+10 dk NetworkPolicy ek adımı) |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM; Route'a VM'in içinden veya SOCKS tünelli Mac tarayıcısından erişilir) |
| **Gerekli yetki** | developer (kendi projeniz); ENV-01 ek adımında ikinci bir proje açılır (`self-provisioner`) |
| **Öğrenci başına ortam** | Kendi Sandbox projesi veya kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Bir Service'i `oc expose service` ile TLS'siz bir Route olarak **açabileceksiniz**.
- `oc create route edge --insecure-policy=Redirect` ile edge TLS'li bir Route **oluşturabilecek** ve HTTP isteğinin HTTPS'e yönlendiğini `curl` ile **gösterebileceksiniz**.
- Route YAML'ının alanlarını (`host`, `to`, `port`, `tls`) **okuyabileceksiniz**.
- İsteğin Pod → Service → `EndpointSlice` → Route yolunu **izleyebilecek** ve 503 sayfasının nedenini **açıklayabileceksiniz**.
- (Ek adım) Projedeki NetworkPolicy'leri **okuyabilecek** ve etkilerini **yorumlayabileceksiniz**; ENV-01'de etkisini `curl` ile **gösterebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** ~27 dk · **Temizlik:** 5 dk · **Ek adım (NetworkPolicy):** ~10 dk · challenge (isteğe bağlı) 10 dk

## Ön Koşullar

- [ ] Ders notunun 5.4 bölümünü okudunuz (ek adım için 5.4.7).
- [ ] LAB-07-01 tamamlandı ve temizlenmedi: `hello-web` Deployment ve Service, `m07-client` Pod'u var.
- [ ] (Ek-2 için, ENV-01) Kurs reposunun hazır lab dosyalarına erişiyorsunuz: `M07_FILES` değişkeni tanımlı (aşağıda).
- [ ] Ön kontrol:

```bash
oc whoami
oc project -q
oc get deployment,service -l app=hello-web
oc get pod m07-client
```

**Hızlı kurulum (LAB-07-01'i yapmadıysanız veya temizlediyseniz):**

```bash
APP_IMAGE=ghcr.io/hakanbayraktar/hello-web:v3
oc create deployment hello-web --image="$APP_IMAGE" --port=8080
oc expose deployment hello-web --port=8080
oc run m07-client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --labels=app=m07-client --restart=Never
oc rollout status deployment/hello-web --timeout=180s
```

**Açıklama:** LAB-07-01'in Adım 2, 4 ve 5'inin özetidir (Yol A' kurs image'ıyla). Cluster'ınız `ghcr.io`'ya erişemiyorsa ilk satırı Yol B olarak yazın: `APP_IMAGE=registry.access.redhat.com/ubi10/httpd-24:10.3`. ENV-01'de önce `oc new-project lab07-web` (veya `oc project lab07-web`) çalıştırın.

**Lab dosyaları (Ek-2 için):**

```bash
M07_FILES=~/openshift/modules/M07-application-deployment/labs/files
ls "$M07_FILES/lab-07-02"
```

**Açıklama:** `M07_FILES`, kurs reposundaki M07 manifest'lerinin klasörüdür. Repo bu makinede yoksa önce `git clone https://github.com/hakanbayraktar/openshift.git ~/openshift` ile klonlayın. Klonlayamıyorsanız (ör. VM'de `git` yok) değişkeni web adresi olarak tanımlayın: `M07_FILES=https://raw.githubusercontent.com/hakanbayraktar/openshift/main/modules/M07-application-deployment/labs/files`. `oc apply -f` web adresini de kabul eder; bu durumda `ls` çalışmaz, dosyayı `cat` yerine `curl -s` ile okursunuz. Dosyaların listesi: `labs/files/README.md`.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | Route adresi **internetten herkese açıktır**; lab bitince silin. Router sertifikasının genel olarak güvenilen bir sertifika olması beklenir (doğrulanmalı). Ek adımda NetworkPolicy'ler yalnızca okunur; `oc auth can-i create networkpolicies` sonucu doğrulanmalı. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | `curl` komutları VM'in içinde çalışır; Route adı `127.0.0.1`'e çözülür (gerekirse `--resolve`). Router sertifikası kendinden imzalıdır (`-k`). Ek adımda ikinci proje (`lab07-other`) açılır. Adımlar GCP VM'de prova edilecek. |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | Route adı doğrudan tarayıcıda açılır (ad çözümlemesi doğrulanmalı). |

## Senaryo

Ekibiniz `hello-web`'i müşteriye göstermek istiyor. Uygulama cluster içinde çalışıyor ama dışarıdan erişilemiyor. Önce hızlıca bir HTTP adresi açacak, sonra bunun yetmediğini (şifresiz) görüp kullanıcıları HTTPS'e yönlendiren bir edge Route kuracaksınız. Müşteri "sayfa açılmıyor" dediğinde nereye bakacağınızı da bu labda öğreneceksiniz.

```mermaid
flowchart LR
    U["curl / tarayıcı"] -->|"http://hello-web-…"| R1["Route hello-web<br/>(TLS yok)"]
    U -->|"https://hello-web-secure-…"| R2["Route hello-web-secure<br/>(edge, Redirect)"]
    R1 --> S["Service hello-web :8080"]
    R2 --> S
    S --> P["Pod hello-web"]
```

Oluşturulacaklar: `hello-web` (HTTP) ve `hello-web-secure` (edge) Route'ları; ek adımda ENV-01'de iki NetworkPolicy, `lab07-other` projesi ve içinde `other-client` Pod'u. Temizlikte ek adım nesneleri silinir; Route'lar LAB-07-03 için bırakılabilir.

---

## Adımlar

### Adım 1 — TLS'siz Route oluşturun

```bash
oc expose service hello-web
oc get route hello-web
ROUTE_HOST=$(oc get route hello-web -o jsonpath='{.spec.host}')
echo "$ROUTE_HOST"
```

**Açıklama:**

- `oc expose service hello-web`: Service için TLS'siz bir Route oluşturur. Route'un adı `hello-web` olur ve Service'in `app=hello-web` etiketini taşır.
- `oc get route`: `HOST/PORT` sütununda OpenShift'in ürettiği adresi görürsünüz: `<route>-<proje>.<uygulama-alan-adı>` (ders notu 5.4.2). `TERMINATION` boştur (TLS yok).
- `ROUTE_HOST=$(...)`: Adresi bir değişkene alır. Değişken adını bilerek `HOST` yapmıyoruz: zsh'de ve PowerShell'de `HOST` özel bir değişkendir.

**Örnek çıktı (ENV-01):**

```text
NAME        HOST/PORT                              PATH   SERVICES    PORT   TERMINATION   WILDCARD
hello-web   hello-web-lab07-web.apps-crc.testing          hello-web   8080                 None
hello-web-lab07-web.apps-crc.testing
```

**Doğrulama:** Route var ve bir host adı aldı.

### Adım 2 — Ortamınıza göre `curl` ayarı

Bu labdaki `curl` komutları ortam farklarını `CURL_OPTS` adlı bir dizi değişkeniyle taşır. **Birini** çalıştırın.

**ENV-00 (kendi bilgisayarınızda):**

```bash
CURL_OPTS=()
```

**ENV-01 (VM'in içinde):**

```bash
getent hosts "$ROUTE_HOST"
CURL_OPTS=(-k --resolve "$ROUTE_HOST:80:127.0.0.1" --resolve "$ROUTE_HOST:443:127.0.0.1")
```

**Açıklama:** `CURL_OPTS=(...)` bir dizi (array) tanımlar; `"${CURL_OPTS[@]}"` yazıldığında her öğe ayrı bir `curl` seçeneği olur (bash ve zsh'de aynı çalışır; dizi boşsa hiçbir şey eklenmez). ENV-01'de `getent hosts` adın VM'de neye çözüldüğünü gösterir; boş çıkarsa ad `/etc/hosts`'ta yoktur (ENV-01 kılavuzu, Faz I). `--resolve AD:PORT:IP` bu adı yalnızca bu istekler için `127.0.0.1`'e gönderir, `/etc/hosts`'a dokunmaz. `-k` OpenShift Local'ın kendinden imzalı router sertifikası için gerekir; yalnızca lab ortamında kabul edilir.

> **Not:** Yeni bir Route host'u için (Adım 4) ENV-01'de `CURL_OPTS`'u o host'la yeniden tanımlayacaksınız.

### Adım 3 — HTTP ile erişin ve Route'u inceleyin

```bash
curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "http://$ROUTE_HOST/"
curl "${CURL_OPTS[@]}" -s "http://$ROUTE_HOST/" | head -n 6
oc get route hello-web -o yaml
oc describe route hello-web
```

**Açıklama:**

- İlk iki komut isteği cluster **dışından**, router üzerinden gönderir; durum kodu ve yanıtın başı.
- `oc get route -o yaml`: `spec.host`, `spec.to` (hedef Service ve `weight: 100`), `spec.port.targetPort`, `spec.wildcardPolicy`; `status.ingress` altında Route'u kabul eden router (`routerName: default`) ve `Admitted` koşulu.
- `oc describe route`: Aynı bilginin özeti; en altta `Endpoints` satırı Route'un arkasındaki Pod IP:port'larını gösterir.

**Örnek çıktı (`oc get route -o yaml`, kısaltılmış):**

```yaml
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  labels:
    app: hello-web
  name: hello-web
spec:
  host: hello-web-lab07-web.apps-crc.testing
  port:
    targetPort: 8080
  to:
    kind: Service
    name: hello-web
    weight: 100
  wildcardPolicy: None
status:
  ingress:
  - conditions:
    - status: "True"
      type: Admitted
    host: hello-web-lab07-web.apps-crc.testing
    routerName: default
```

`oc expose service` Route'a her zaman `spec.port` yazar (`openshift/oc` `release-4.22`, `pkg/cli/expose/expose.go`). Değer Service'ten okunur: Service portunun adı yoksa (`oc expose deployment` tek portlu Service'te ad vermez) `targetPort` değeri (`8080`), adı varsa port adı (ör. `8080-tcp`) yazılır.

**Doğrulama:** İlk komut `200`; YAML'da `Admitted: True`.

Tarayıcıdan da deneyin: ENV-00'da adresi doğrudan; ENV-01'de Mac'te SOCKS tünelli tarayıcı profilinde `http://hello-web-lab07-web.apps-crc.testing` açın.

### Adım 4 — Edge TLS'li Route oluşturun

```bash
oc create route edge hello-web-secure --service=hello-web --insecure-policy=Redirect
oc get route hello-web-secure
SECURE_HOST=$(oc get route hello-web-secure -o jsonpath='{.spec.host}')
echo "$SECURE_HOST"
```

**Açıklama:** `oc create route edge AD --service=SERVİS` edge TLS'li bir Route oluşturur: TLS router'da sonlanır, Pod'a düz HTTP gider. Sertifika verilmediği için router cluster'ın varsayılan joker sertifikasını sunar. `--insecure-policy=Redirect`, `spec.tls.insecureEdgeTerminationPolicy: Redirect` yazar: bu adrese HTTP ile gelen istekler HTTPS'e yönlendirilir. `TERMINATION` sütununda `edge/Redirect` görürsünüz.

**ENV-01'de** `CURL_OPTS`'u yeni host için yeniden tanımlayın (ENV-00'da gerekmez):

```bash
CURL_OPTS=(-k --resolve "$SECURE_HOST:80:127.0.0.1" --resolve "$SECURE_HOST:443:127.0.0.1")
```

Şimdi deneyin:

```bash
curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "https://$SECURE_HOST/"
curl "${CURL_OPTS[@]}" -sI "http://$SECURE_HOST/"
curl "${CURL_OPTS[@]}" -sL -o /dev/null -w '%{http_code} %{url_effective}\n' "http://$SECURE_HOST/"
```

**Açıklama:**

- Birinci komut HTTPS ile ister; `200` beklenir.
- `curl -sI` yalnızca yanıt başlıklarını ister (HEAD). HTTP isteğine router bir yönlendirme (`302`) ve `location: https://...` başlığıyla yanıt verir.
- `-L` yönlendirmeyi izler; `%{url_effective}` son ulaşılan adresi yazar.

**Örnek çıktı:**

```text
200
HTTP/1.1 302 Found
content-length: 0
location: https://hello-web-secure-lab07-web.apps-crc.testing/
cache-control: no-cache

200 https://hello-web-secure-lab07-web.apps-crc.testing/
```

Yönlendirme kodu `302`'dir (`openshift/router` `release-4.22`, `haproxy-config.template`: `redirect … code 302`). Başlıkların tam listesi router sürümüne göre değişebilir.

**Doğrulama:** HTTPS `200`; HTTP isteği `3xx` ve `location: https://…`.

> **Uyarı (ENV-00):** Bu adres şu an internetten herkes tarafından açılabilir. Uygulamanızda kişisel veri olmadığından emin olun; lab bitince Route'u silin.

### Adım 5 — İsteğin yolunu izleyin ve 503'ü bilerek üretin

İsteğin geçtiği halkaları içten dışa doğrulayın:

```bash
oc get pods -l app=hello-web -o wide
oc get svc hello-web
oc get endpointslices -l kubernetes.io/service-name=hello-web
oc get routes
```

**Açıklama:** Pod (IP'si ve hazır olması) → Service (seçici, port) → `EndpointSlice` (hazır Pod IP'leri) → Route (host, hedef Service). Router isteği `EndpointSlice`'taki Pod IP'sine doğrudan gönderir (ders notu 5.4.1, bölüm 6 diyagramı).

Şimdi zincirin en iç halkasını koparın ve sonucu görün:

```bash
oc scale deployment/hello-web --replicas=0
oc get endpointslices -l kubernetes.io/service-name=hello-web
curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "https://$SECURE_HOST/"
curl "${CURL_OPTS[@]}" -s "https://$SECURE_HOST/" | grep -i -m1 'not available'
```

**Açıklama:** Kopya sayısı 0 olunca hazır Pod kalmaz, `EndpointSlice`'ın uç nokta listesi boşalır. Router'ın gönderecek bir Pod'u yoktur ve kendi hata sayfasını döndürür: HTTP **503** ve "Application is not available" başlıklı bir HTML sayfası.

**Örnek çıktı:**

```text
NAME              ADDRESSTYPE   PORTS     ENDPOINTS   AGE
hello-web-8xq2t   IPv4          <unset>   <unset>     12m
503
    <h1>Application is not available</h1>
```

Geri getirin:

```bash
oc scale deployment/hello-web --replicas=1
oc rollout status deployment/hello-web --timeout=120s
curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "https://$SECURE_HOST/"
```

**Doğrulama:** Kopya 0 iken `503`; geri getirince `200`. Gözleminizi bir cümleyle yazın: "Route 503 veriyorsa ilk bakacağım yer …".

---

### Ek adım (+10 dk) — Router → Pod yolunu koruyan NetworkPolicy'yi okuyun

Bu adım ders notunun 5.4.7 bölümüne dayanır.

#### Ek-1 — Politikaları okuyun (iki ortam)

```bash
oc get networkpolicy
oc auth can-i create networkpolicies
```

**ENV-00'da** politikalardan ikisinin ayrıntısına bakın:

```bash
oc describe networkpolicy allow-same-namespace
oc describe networkpolicy allow-from-openshift-ingress
```

**Açıklama:**

- `oc get networkpolicy`: Projedeki politikaları listeler. `POD-SELECTOR` sütunundaki `<none>` "projedeki bütün Pod'lar" demektir.
- `oc auth can-i create networkpolicies`: Politika oluşturma yetkinizi sorar (`yes`/`no`). Sandbox kullanıcısına verilen `edit` rolü NetworkPolicy yazma iznini içerdiği için RBAC'a göre `yes` beklenir; Sandbox'a özgü ek bir engel olup olmadığı **doğrulanmalı**. Sonucu `field-notes.md`'ye yazın.
- `oc describe networkpolicy AD`: "Allowing ingress traffic" bölümü kimin bağlanabileceğini söyler. `allow-same-namespace` → aynı projedeki bütün Pod'lar (`PodSelector: <none>`); `allow-from-openshift-ingress` → router'ın projesini işaretleyen namespace etiketini taşıyan projeler (`NamespaceSelector: network.openshift.io/policy-group=ingress`).

**Örnek çıktı (ENV-00, `oc get networkpolicy`, Sandbox şablonuna göre):**

```text
NAME                                              POD-SELECTOR   AGE
allow-from-codeready-workspaces-operator          <none>         20d
allow-from-console-namespaces                     <none>         20d
allow-from-dev-sandbox-managed-ns                 <none>         20d
allow-from-olm-namespaces                         <none>         20d
allow-from-openshift-ingress                      <none>         20d
allow-from-openshift-monitoring                   <none>         20d
allow-from-openshift-virtualization-namespaces    <none>         20d
allow-from-redhat-ods-app-to-mariadb              ...            20d
allow-from-redhat-ods-app-to-mm                   ...            20d
allow-same-namespace                              <none>         20d
```

Liste, Sandbox'ı işleten projenin herkese açık şablonundan (`ns_dev.yaml`, 10 politika) alınmıştır; canlı ortam farklı olabilir. Sandbox'ın `allow-from-openshift-ingress` politikası tek bir namespace seçicisi (`network.openshift.io/policy-group: ingress`) kullanır; Sandbox cluster'ında router host ağında çalışmadığı için bu yeterlidir. OpenShift Local'da durum farklıdır (Ek-2). **ENV-01'de** komut `No resources found` yazar: OpenShift Local'da yeni bir projede politika yoktur, yani projedeki Pod'lar her yerden bağlantı kabul eder.

**Yorum soruları (ENV-00 için, notlarınıza yanıtlayın):**

1. `m07-client`'tan `hello-web`'e `curl` (LAB-07-01 Adım 5) neden çalışıyor? Hangi politika izin veriyor?
2. Route'unuz neden çalışıyor? İstek Pod'a hangi projeden geliyor?
3. Başka bir kullanıcının Sandbox projesindeki bir Pod, `hello-web.<KULLANICI>-dev.svc:8080` adresine bağlanabilir mi? Neden?

> **Uyarı:** Sandbox'ta hazır gelen politikaları silmeyin ve değiştirmeyin.

#### Ek-2 — Etkisini gösterin (yalnızca ENV-01)

Önce başka bir projeden erişimin **açık** olduğunu görün:

```bash
oc new-project lab07-other
oc run other-client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --labels=app=other-client --restart=Never -n lab07-other
oc wait --for=condition=Ready pod/other-client -n lab07-other --timeout=120s
oc exec other-client -n lab07-other -- curl -s -m 5 -o /dev/null -w '%{http_code}\n' http://hello-web.lab07-web.svc:8080/
oc project lab07-web
```

**Açıklama:** `oc new-project` sizi yeni projeye geçirir; son satır sizi `lab07-web`'e geri götürür. `-n lab07-other` komutun hangi projede çalışacağını açıkça verir. `curl -m 5` en çok 5 saniye bekler. Politika olmadığı için `200` beklenir: başka projedeki bir Pod, Service'inize tam adıyla erişebiliyor.

Şimdi `lab07-web` projesine iki politika ekleyin. Politikalar kurs reposunda hazır dosyalardır (Ön Koşullar'daki `M07_FILES` değişkeni):

```bash
cat "$M07_FILES/lab-07-02/allow-same-namespace.yaml"
cat "$M07_FILES/lab-07-02/allow-from-openshift-ingress.yaml"
oc apply -f "$M07_FILES/lab-07-02/allow-same-namespace.yaml" -f "$M07_FILES/lab-07-02/allow-from-openshift-ingress.yaml"
oc get networkpolicy
```

**Dosyalardan alıntı (`spec` bölümleri):**

```yaml
# allow-same-namespace.yaml
spec:
  podSelector: {}
  policyTypes:
  - Ingress
  ingress:
  - from:
    - podSelector: {}
---
# allow-from-openshift-ingress.yaml
spec:
  podSelector: {}
  policyTypes:
  - Ingress
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          policy-group.network.openshift.io/ingress: ""
    - namespaceSelector:
        matchLabels:
          policy-group.network.openshift.io/host-network: ""
```

**Açıklama:**

- `cat DOSYA`: Uygulamadan önce dosyanın içeriğini okursunuz. İki dosya da `apiVersion: networking.k8s.io/v1`, `kind: NetworkPolicy` ve `course-lab: lab-07-02` etiketiyle başlar. `M07_FILES` bir web adresiyse `cat` yerine `curl -s "$M07_FILES/…"` kullanın.
- `oc apply -f DOSYA -f DOSYA`: İki dosyadaki nesneleri tek komutta oluşturur (yeniden çalıştırırsanız yalnızca farkı uygular).
- `podSelector: {}`: Politika projedeki **bütün** Pod'ları seçer. Seçilen Pod'lar artık yalnızca izin verilen bağlantıları kabul eder.
- `allow-same-namespace`: Aynı projedeki her Pod'dan gelen bağlantıya izin verir (`from: podSelector: {}`).
- `allow-from-openshift-ingress`: Router'ın bulunduğu projeden gelen bağlantılara izin verir. `from` altındaki iki madde **"veya"** ile bağlıdır. Birinci madde, OVN-Kubernetes için belgelerin önerdiği router projesi etiketidir. İkinci madde, router'ın node'un kendi ağında (host network) çalıştığı kurulumlar içindir: OVN-Kubernetes bu trafiği `openshift-host-network` adlı özel projeden geliyormuş gibi değerlendirir. OpenShift Local `platform: none` ile kurulur; Ingress Operator bu platformda router'ı varsayılan olarak **HostNetwork** yayınlama stratejisiyle çalıştırır (`crc-org/snc` `install-config.yaml`; `cluster-ingress-operator` `release-4.22`, `computeEffectivePublishingStrategy`). Bu yüzden ENV-01'de **ikinci madde gereklidir**; yalnızca birinci maddeyle Route `503` veya zaman aşımı verir. Ingress Operator kendi canary politikasında aynı nedenle iki seçiciyi birlikte kullanır. İki maddeyi birlikte yazmak her iki router biçimini de kapsar. Route'un bu politikalarla `200` vermesi canlı provada doğrulanacaktır.
- `course-lab: lab-07-02` etiketi temizlik içindir.

Etkiyi ölçün:

```bash
oc exec other-client -n lab07-other -- curl -s -m 5 -o /dev/null -w '%{http_code}\n' http://hello-web.lab07-web.svc:8080/
oc exec m07-client -- curl -s -m 5 -o /dev/null -w '%{http_code}\n' http://hello-web:8080/
curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "https://$SECURE_HOST/"
```

**Açıklama:** Üç farklı kaynaktan aynı uygulamaya istek: başka proje, aynı proje, router.

**Örnek çıktı:**

```text
000
command terminated with exit code 28
200
200
```

**Yorum:** Başka projeden gelen istek artık zaman aşımına uğruyor (`000`, `curl` çıkış kodu 28 = zaman aşımı; bağlantı reddedilmiyor, paketler sessizce düşürülüyor). Aynı projedeki istemci ve Route çalışmaya devam ediyor. Sandbox projenizdeki düzen budur.

> **Not:** Route `200` yerine `503` veya zaman aşımı verirse router trafiği iki namespace seçicisinin hiçbirine uymuyor demektir. Politikayı kendiniz yazdıysanız önce `host-network` maddesinin bulunduğunu kontrol edin. Önce politikaları silin (Temizlik, ENV-01 ek adım) ve durumu `field-notes.md`'ye yazın; ardından eğitmeninize bildirin.

Ek adımı hemen geri alın (LAB-07-03 politikasız çalışır):

```bash
oc delete networkpolicy -l course-lab=lab-07-02
oc whoami --show-server
oc delete project lab07-other
```

**Doğrulama:** Politikalar varken başka projeden `000`, aynı projeden ve Route'tan `200`; silindikten sonra `oc get networkpolicy` → `No resources found`.

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| HTTP Route | `curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "http://$ROUTE_HOST/"` | `200` |
| Edge Route | Aynı komut `https://$SECURE_HOST/` ile | `200` |
| Yönlendirme | `curl "${CURL_OPTS[@]}" -sI "http://$SECURE_HOST/"` | `3xx` + `location: https://…` |
| Route alanları | `oc get route hello-web-secure -o jsonpath='{.spec.tls}{"\n"}'` | `{"insecureEdgeTerminationPolicy":"Redirect","termination":"edge"}` |
| İstek yolu | Adım 5 | Kopya 0 → `503`; 1 → `200` |
| (Ek) NetworkPolicy | Ek-1 / Ek-2 | Politikalar okundu ve yorumlandı; ENV-01'de başka projeden `000`, Route `200` |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `curl: (6) Could not resolve host` | ENV-01: Route adı VM'de çözülmüyor; ENV-00: adres yanlış kopyalandı | ENV-01'de `CURL_OPTS`'taki `--resolve`'u kullanın; `echo "$ROUTE_HOST"` |
| `curl: (60) SSL certificate problem` | ENV-01'in kendinden imzalı sertifikası | ENV-01 `CURL_OPTS`'unda `-k` var mı? |
| ENV-01'de `CURL_OPTS` ile hâlâ çözülmüyor | `CURL_OPTS` eski host için tanımlı | Adım 4'teki gibi yeni host ile yeniden tanımlayın |
| Edge Route'a `http://` ile istek boş yanıt veya router hata sayfası | `--insecure-policy=Redirect` unutuldu (varsayılan `None`) | `oc delete route hello-web-secure` ve Adım 4'ü yeniden; veya `https://` kullanın |
| `503 Application is not available` | Hazır Pod yok veya Service seçicisi eşleşmiyor | Adım 5'teki halkaları sırayla kontrol edin |
| `oc expose deployment hello-web` ile Route bekliyorum ama Service oluştu | `oc expose` Deployment'tan Service, Service'ten Route üretir | `oc expose service hello-web` |
| `Error from server (AlreadyExists): routes.route.openshift.io "hello-web" already exists` | Önceki denemeden kalmış | `oc delete route hello-web` |
| Tarayıcıda hep aynı içerik, değişiklik görünmüyor | Tarayıcı önbelleği | Gizli pencere veya `curl` |
| (Ek-2) `oc new-project lab07-other` → `Forbidden` | ENV-00'dasınız veya `self-provisioner` yok | Ek-2 yalnızca ENV-01 içindir |
| (Ek-2) Politikadan sonra Route 503/zaman aşımı | Router trafiği seçicilere uymuyor; en sık neden `allow-from-openshift-ingress`'te `policy-group.network.openshift.io/host-network` maddesinin eksik olması (OpenShift Local'da router HostNetwork'tür) | `cat` ile dosyayı kontrol edin; hazır dosyayı yeniden uygulayın. Düzelmezse politikaları silin ve `field-notes.md`'ye yazın |
| (Ek-2) `oc apply -f` → `the path "/lab-07-02/…" does not exist` | `M07_FILES` tanımlı değil (yeni terminal) veya repo klonlanmamış | Ön Koşullar'daki "Lab dosyaları" bloğunu yeniden çalıştırın |

## Temizlik

> **LAB-07-03'e devam edecekseniz** `hello-web`, `hello-web-secure` ve `m07-client`'ı bırakın; yalnızca ek adım nesnelerinin silindiğini kontrol edin.

> **Uyarı (yıkıcı işlem):** Önce doğru projede olduğunuzu kontrol edin.

**Ek adım kalıntıları (ENV-01, Ek-2'nin sonunda yapmadıysanız):**

```bash
oc project -q
oc delete networkpolicy -l course-lab=lab-07-02
oc delete project lab07-other --ignore-not-found
```

**Labın Route'ları (LAB-07-03'e devam etmeyecekseniz):**

```bash
oc whoami
oc project -q
oc delete route hello-web hello-web-secure
oc get route -l app=hello-web
```

**Açıklama:** Route'lar `app=hello-web` etiketini taşıdığı için `oc delete all -l app=hello-web` de onları siler; burada Deployment ve Service'i LAB-07-03 için korumak amacıyla yalnızca Route'ları adıyla siliyoruz. Bütün M07 web lablarını bitirdiyseniz LAB-07-01'in Temizlik bölümünü uygulayın.

**Temizliği doğrulama:** `oc get route -l app=hello-web` → `No resources found`; `oc get networkpolicy -l course-lab=lab-07-02` → `No resources found`; ENV-01'de `oc get project lab07-other` → `NotFound`.

## Challenge

1. `/healthz` yoluna giden ayrı bir Route oluşturun (`oc expose service hello-web --name=hello-health --path=/healthz`). `/` isteği bu Route'ta ne döndürüyor? Neden? (Yol A' ve A: `hello-web`'in `/healthz`'i var; Yol B'de bu yol 404 verir.)
2. `hello-web-secure` Route'unun politikasını `Redirect`'ten `Allow`'a çevirin (`oc patch`). HTTP isteği şimdi ne döndürüyor? Üretimde hangisini seçersiniz?
3. Route'u Service yerine doğrudan Deployment'a açmaya çalışın: `oc create route edge bad --service=deployment/hello-web`. Ne oluyor? Route'un `spec.to.kind` alanı neden yalnızca `Service` olabilir?

**İpucu 1:** `--path` yalnızca o yolla başlayan istekleri bu Route'a yönlendirir. ENV-01'de yeni host için `CURL_OPTS`'u yeniden tanımlayın (Adım 4) veya bütün adları kapsayan `CURL_OPTS=(-k --connect-to ::127.0.0.1:)` biçimini kullanın. **İpucu 2:** `oc patch route hello-web-secure --type=merge -p '{"spec":{"tls":{"insecureEdgeTerminationPolicy":"Allow"}}}'`. **İpucu 3:** Hata mesajını okuyun; `oc explain route.spec.to`.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~6 dk, Adım 3 ~5 dk, Adım 4 ~7 dk, Adım 5 ~7 dk, temizlik ~3 dk; ek adım ~10 dk (Ek-1 4 dk, Ek-2 6 dk).
- **En çok takılınan yer:** ENV-01'de ad çözümlemesi ve yeni host için `CURL_OPTS`'u güncellemeyi unutmak. Adım 2'yi sınıfla birlikte yapın.
- **Vurgulanacak noktalar:** (1) Route bir Service'e işaret eder, Deployment'a değil. (2) Edge + Redirect varsayılan tercihtir. (3) 503 sayfası router'ındır, uygulamanın değil: router'ın gönderecek hazır Pod'u yoktur. (4) Sandbox'taki Route internete açıktır.
- **Sınıfa sorular:** "Kopya 0 iken 503'ü kim üretti: uygulama mı, router mı?" "Sandbox'ta başka bir öğrencinin Pod'u sizin Service'inize erişebilir mi?" Yanıtlar: `instructor/notes.md` bölüm 4.
- **Ek adım:** Zaman yoksa Ek-1'i 3 dakikalık sınıf tartışmasına çevirin; Ek-2'yi eğitmen ENV-01'de demo olarak göstersin. Ek-2'den önce demo ortamınızda Route'un politikalarla `200` verdiğini deneyin. OpenShift Local'da router HostNetwork kipindedir (`platform: none`); isterseniz sınıfta `host-network` maddesini geçici olarak çıkarıp Route'un bozulduğunu gösterin, sonra geri ekleyin: belgelerdeki tek seçicili örneğin her ortamda yetmediğinin en iyi kanıtıdır.
- **Kapsam notu:** NetworkPolicy burada yalnızca okuma ve tek bir etki gösterimi düzeyindedir; tasarım M14'tedir.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: ENV-00 ve ENV-01, OpenShift Local 2.64.0 / OpenShift 4.22.14) |
| Ürün sürümleri | `route.openshift.io/v1`, `networking.k8s.io/v1`, `agnhost:2.68.0` |
| Kanıt | — (`evidence/LAB-07-02/` henüz yok) |
| Statik kontrol | `oc expose` ve `oc create route edge` bayrakları (`--insecure-policy`, `--service`, `--path`, `--name`) ve Route'un Service etiketlerini taşıması `openshift/oc` `release-4.22` kaynağından; `insecureEdgeTerminationPolicy` değerleri ve varsayılanı Route API başvurusundan; NetworkPolicy örnekleri `nw-networkpolicy-multitenant-isolation.adoc` ve `openshift-host-network` namespace etiketi `cluster-network-operator` `release-4.22` kaynağından doğrulandı. Ek-2 politikaları `labs/files/lab-07-02/` altında; YAML ayrıştırıcısıyla okundu (2026-12-08), `oc apply --dry-run` ve kubeconform çalıştırılmadı |
| Açık engeller | Bütün çıktılar örnektir. Doğrulanmalı: yanıt başlıklarının tam listesi; Sandbox router sertifikası; Sandbox'ta `oc auth can-i create networkpolicies` sonucu (RBAC'a göre `yes`) ve canlı politika listesi; Ek-2 politikalarıyla Route'un canlı `200` vermesi; Route adının VM'de otomatik çözülmesi. Kaynakla kapandı: Redirect kodu `302` (router şablonu); `oc expose`'un `spec.port` yazması (`expose.go`); OpenShift Local router'ının HostNetwork olması (`platform: none` → varsayılan HostNetwork); Sandbox şablonunda 10 politika |

## Kaynaklar

- HTTP Route ve `host` alanı: `openshift/openshift-docs`, `enterprise-4.22`, `modules/nw-creating-a-route.adoc` — 2026-12-08
- Edge Route: `modules/nw-ingress-creating-an-edge-route-with-a-custom-certificate.adoc`; Route API (`insecureEdgeTerminationPolicy`): `rest_api/network_apis/route-route-openshift-io-v1.adoc` — 2026-12-08
- `oc expose`, `oc create route edge`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/expose/expose.go>, <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/create/routeedge.go> — 2026-12-08
- NetworkPolicy: `modules/nw-networkpolicy-about.adoc`, `modules/nw-networkpolicy-multitenant-isolation.adoc`, `modules/nw-networkpolicy-view-cli.adoc` — 2026-12-08
- `openshift-host-network` namespace'i: <https://github.com/openshift/cluster-network-operator/blob/release-4.22/bindata/network/ovn-kubernetes/common/openshift-host-network-ns.yaml> — 2026-12-08
- Router yayınlama stratejisi (platform `None` → HostNetwork): <https://github.com/openshift/cluster-ingress-operator/blob/release-4.22/pkg/operator/controller/ingress/controller.go>; Ingress Operator canary politikası (iki seçici): <https://github.com/openshift/cluster-ingress-operator/blob/release-4.22/pkg/manifests/assets/canary/networkpolicy-allow.yaml>; OpenShift Local kurulum yapılandırması: <https://github.com/crc-org/snc/blob/master/install-config.yaml> — 2026-12-08
- Redirect kodu: <https://github.com/openshift/router/blob/release-4.22/images/router/haproxy/conf/haproxy-config.template> — 2026-12-08
- Sandbox politikaları: <https://github.com/codeready-toolchain/host-operator/blob/master/deploy/templates/nstemplatetiers/base1ns/ns_dev.yaml> — 2026-12-08
- ENV-01'de Route adı çözümleme: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md), Faz G.5 ve Faz I
