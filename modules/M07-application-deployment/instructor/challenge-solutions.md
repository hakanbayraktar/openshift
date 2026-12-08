# M07 — Challenge Çözümleri ve Model Yanıtlar

Bu dosya M07 lablarının "Challenge" bölümlerinin çözümlerini, `LAB-07-07` challenge labının adım adım model çözümünü ve örnek yayın raporunu içerir. Öğrencilere dağıtılmaz; lab dosyalarında yalnızca ipuçları vardır.

> **Not — Doğrulama:** Komutlar `openshift/oc` `release-4.22` kaynağı ve `openshift-docs` `enterprise-4.22` ile doğrulandı; hiçbiri gerçek bir cluster'da çalıştırılmadı. Bütün çıktılar **örnektir**. "Doğrulanmalı" işaretli yanıtlar ilk canlı provada kontrol edilip `field-notes.md`'ye yazılmalıdır.

## İçindekiler

- [LAB-07-01 — Hazır Image'dan Dağıtım ve Service](#lab-07-01--hazır-imagedan-dağıtım-ve-service)
- [LAB-07-02 — Route ile Dışarıya Açma](#lab-07-02--route-ile-dışarıya-açma)
- [LAB-07-03 — Route TLS Sonlandırma Türleri](#lab-07-03--route-tls-sonlandırma-türleri)
- [LAB-07-04 — Git Kaynağından Build](#lab-07-04--git-kaynağından-build)
- [LAB-07-05 — Rollout, Rollback ve Ölçekleme](#lab-07-05--rollout-rollback-ve-ölçekleme)
- [LAB-07-06 — Dağıtım Stratejileri](#lab-07-06--dağıtım-stratejileri)
- [LAB-07-07 — Kanarya Yayını ve Geri Dönüş (model çözüm)](#lab-07-07--kanarya-yayını-ve-geri-dönüş-model-çözüm)

---

## LAB-07-01 — Hazır Image'dan Dağıtım ve Service

### Challenge 1 — Root isteyen image

```bash
oc create deployment root-nginx --image=docker.io/library/nginx:1.27
oc get pods -l app=root-nginx -w
oc logs deployment/root-nginx --previous
```

**Beklenen:** Pod `Error` → `CrashLoopBackOff`. Log:

```text
nginx: [emerg] mkdir() "/var/cache/nginx/client_temp" failed (13: Permission denied)
```

**Neden:** Resmî nginx image'ı root olarak başlayıp root'a ait `/var/cache/nginx` altına yazmayı ve 80 portunu dinlemeyi varsayar. OpenShift container'ı `restricted-v2` ile projeye özel rastgele bir UID ve GID 0 ile çalıştırır; bu UID'nin o dizine yazma izni yoktur (README 5.2).

**Doğru çözüm:** OpenShift'e hazır bir image kullanmak veya image'ı düzeltmek (yazılacak dizinleri `chgrp -R 0` + `chmod -R g=u`, port > 1024, `USER` root olmayan). Örnek:

```bash
oc delete all -l app=root-nginx
oc create deployment root-free-web --image=registry.access.redhat.com/ubi10/httpd-24:10.3 --port=8080
oc rollout status deployment/root-free-web --timeout=180s
oc delete all -l app=root-free-web
```

Örnek, kursun sabitlediği Apache image'ını (`versions.yaml`) kullanır: image yapılandırmasında `User: 1001`, açık portlar `8080/tcp` ve `8443/tcp`, varsayılan komut `/usr/bin/run-httpd` (registry'deki image yapılandırması, 2026-12-08). Root istemez, 1024'ün üstünde dinler ve rastgele UID ile çalışır.

> **Not — neden `ubi9/nginx-124` değil:** Red Hat'in nginx image'ı (`registry.access.redhat.com/ubi9/nginx-124:9.9`, 2026-12-08'de mevcut) da 8080'i dinler ve `User: 1001`'dir; ama bir S2I builder image'ı olduğu için varsayılan komutu `$STI_SCRIPTS_PATH/usage`'dır: doğrudan `oc create deployment` ile çalıştırılırsa kullanım metnini yazıp çıkar ve Pod `CrashLoopBackOff`'a düşer. Öğrenci nginx'te ısrar ederse ya S2I ile kullanması (`oc new-app nginx~GIT_URL`) ya da komutu açıkça vermesi gerekir; bu modülde Apache örneği yeterlidir. Docker Hub'daki `nginxinc/nginx-unprivileged` de 8080'de root olmadan çalışır ama hız sınırı vardır.

**Yanlış çözüm (öğrenci önerirse):** "`anyuid` SCC verelim." Bu modülde önerilmez; normal kullanıcının yetkisi de yoktur. SCC'ler M10/M14'te.

### Challenge 2 — Bozuk Service

```bash
oc create service clusterip broken-web --tcp=8080:9999
oc set selector service/broken-web app=hello-web
oc exec m07-client -- curl -s -m 5 http://broken-web:8080/; echo "exit=$?"
oc get endpointslices -l kubernetes.io/service-name=broken-web
oc get svc broken-web -o jsonpath='{.spec.ports}{"\n"}'
oc get pods -l app=hello-web -o jsonpath='{.items[0].spec.containers[0].ports}{"\n"}'
```

**Beklenen:** `curl: (7) Failed to connect to broken-web port 8080 … Connection refused`, çıkış kodu 7 (veya `exec` çıkış kodu 7 ile döner). `EndpointSlice` **dolu**: Pod IP'si var ama `PORTS` sütunu `9999`.

**Teşhis:** Seçici eşleşiyor (uç nokta var) ama `targetPort` (9999) Pod'un dinlediği portla (8080) uyuşmuyor. Route bu Service'e bağlansaydı router bağlantı kuramayacak ve `503` verecekti.

**Düzeltme:**

```bash
oc patch service broken-web --type=json -p '[{"op":"replace","path":"/spec/ports/0/targetPort","value":8080}]'
oc exec m07-client -- curl -s -o /dev/null -w '%{http_code}\n' http://broken-web:8080/
oc delete service broken-web
```

### Challenge 3 — `new-app -o yaml`

`-o yaml` verildiğinde `oc new-app` nesneleri **oluşturmaz**, yalnızca yazdırır. Çıktı bir `List`'tir; içinde `ImageStream`, `Deployment` ve `Service` bulunur. Kanıt: `oc get all -l app=preview` → `No resources found`. Bu, `oc new-app`'in ne üreteceğini görmenin ve YAML'ı Git'e almanın güvenli yoludur.

---

## LAB-07-02 — Route ile Dışarıya Açma

### Challenge 1 — Yol tabanlı Route

```bash
oc expose service hello-web --name=hello-health --path=/healthz
HH=$(oc get route hello-health -o jsonpath='{.spec.host}')
curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "http://$HH/healthz"
curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "http://$HH/"
oc delete route hello-health
```

ENV-01'de `CURL_OPTS=(-k --connect-to ::127.0.0.1:)` kullanın (LAB-07-02'deki `--resolve` biçimi yeni host'u kapsamaz).

**Beklenen:** `/healthz` → Yol A' ve A'da `200`, Yol B'de (httpd) `404` (uygulamanın yanıtı). `/` → `503`: bu host için yalnızca `/healthz` ile başlayan istekleri karşılayan bir Route var; `/` hiçbir Route'a uymadığı için router kendi "Application is not available" sayfasını döndürür (doğrulanmalı).

### Challenge 2 — `Redirect` → `Allow`

```bash
oc patch route hello-web-secure --type=merge -p '{"spec":{"tls":{"insecureEdgeTerminationPolicy":"Allow"}}}'
curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "http://$SECURE_HOST/"
oc patch route hello-web-secure --type=merge -p '{"spec":{"tls":{"insecureEdgeTerminationPolicy":"Redirect"}}}'
```

**Beklenen:** `Allow` ile HTTP isteği yönlendirilmeden `200` döner; içerik şifresiz taşınır. Üretimde **Redirect** seçilir: kullanıcı `http://` yazsa bile HTTPS'e geçer. `Allow` yalnızca bilinçli, geçici durumlar içindir (ör. eski bir istemcinin HTTPS desteği yok).

### Challenge 3 — Route'u Deployment'a açmak

```bash
oc create route edge bad --service=deployment/hello-web
oc explain route.spec.to.kind
```

**Beklenen:** Komut hata verir:

```text
error: cannot expose deployments.apps as routes
```

`--service` değeri `TÜR/AD` biçiminde de çözülür (tür verilmezse Service varsayılır); çözülen tür Service değilse `oc` Route'u oluşturmadan bu hatayı verir (`openshift/oc` `release-4.22`, `pkg/cli/create/routeedge.go`, `resolveServiceName`). `oc explain` çıktısı `kind` için yalnızca `Service` (ve geriye uyumluluk için boş değer) kabul edildiğini söyler. Neden: router trafiği bir Service'in `EndpointSlice`'ındaki hazır Pod'lara gönderir; Deployment'ın böyle bir uç nokta listesi yoktur. Doğru zincir: `oc expose deployment` → Service → `oc expose service` / `oc create route`.

---

## LAB-07-03 — Route TLS Sonlandırma Türleri

### Challenge 1 — TLS sunan uygulamaya edge Route

```bash
oc create route edge tls-app-edge --service=tls-app --port=https
EH=$(oc get route tls-app-edge -o jsonpath='{.spec.host}')
curl "${CURL_OPTS[@]}" -sk -w '\n%{http_code}\n' "https://$EH/hostname"
oc delete route tls-app-edge
```

**Beklenen:** Router TLS'i çözer ve Pod'un 8443 portuna **düz HTTP** gönderir; Pod ise TLS bekler. `agnhost` (Go HTTP sunucusu) bu durumda genellikle `400 Bad Request` ve `Client sent an HTTP request to an HTTPS server.` gövdesiyle yanıt verir; router'ın bu yanıtı aynen mi ileteceği yoksa `502`/`503` mü döndüreceği **doğrulanmalı**. Ders: edge'de Pod HTTP konuşmalıdır; TLS sunan Pod için passthrough veya re-encrypt seçilir.

### Challenge 2 — Düz HTTP uygulamaya re-encrypt Route

```bash
oc create route reencrypt hello-web-re --service=hello-web
RH=$(oc get route hello-web-re -o jsonpath='{.spec.host}')
curl "${CURL_OPTS[@]}" -sk -o /dev/null -w '%{http_code}\n' "https://$RH/"
oc delete route hello-web-re
```

**Beklenen:** Router Pod'un 8080 portuna TLS el sıkışması başlatır; Pod düz HTTP konuştuğu için el sıkışma başarısız olur ve router `503` (veya `502`) döndürür (doğrulanmalı). Ayrıca Pod'un service CA ile imzalı bir sertifikası da yoktur.

### Challenge 3 — Passthrough Route'a yol eklemek

```bash
oc patch route tls-app-passthrough --type=merge -p '{"spec":{"path":"/hostname"}}'
```

**Beklenen:** API isteği reddeder; passthrough Route'larda `path` desteklenmez. Hata satırı şunu içerir (`openshift/library-go` `release-4.22`, `pkg/route/validation/validation.go`):

```text
spec.path: Invalid value: "/hostname": passthrough termination does not support paths
```

Neden: router passthrough'da TLS'i çözmez, HTTP isteğinin yolunu göremez; yalnızca SNI'deki host adını görür.

### Challenge 4 — Dış ad için doğrulama (düşünme)

Adım 3'teki `--cacert` doğrulaması iki koşul sağlandığı için başarılıydı: istemci service CA'ya güveniyordu ve istenen ad (`tls-app.<proje>.svc`) sertifikadaki `DNS:` adlarından biriydi. Passthrough Route'un dış adı için ikisi de sağlanmaz: dışarıdaki istemci service CA'ya güvenmez ve sertifikada dış ad yoktur. Pod'un sertifikası dış adı da kapsasaydı (SAN) ve güvenilen bir CA tarafından imzalansaydı (ör. kurumsal CA veya ACME ile cert-manager), passthrough'da tarayıcı uyarısız bağlanırdı. Service serving certificate yalnızca iç adlar içindir; dış adlar için sertifika yönetimi M14'te.

---

## LAB-07-04 — Git Kaynağından Build

### Challenge 1 — Docker stratejisi

```bash
oc new-build https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --strategy=docker --name=notes-api-docker
```

**Beklenen:** Hata: `No Dockerfile was found in the repository and the requested build strategy is 'docker'`. `oc new-build` yalnızca `Dockerfile` adlı dosyayı tanır (`openshift/oc` `release-4.22`, `pkg/helpers/newapp/dockerfile/finder.go`); dizindeki dosyanın adı `Containerfile`. (Hata metninin istemci sürümüne göre küçük farkları olabilir.)

**Çözüm (YAML ile):** Hazır çözüm dosyası `labs/files/lab-07-04/notes-api-docker.yaml` (bir `ImageStream` ve bir `BuildConfig`; ikisi de `app: notes-api-docker` etiketli). Öğrencinin kendi yazdığı YAML'ı bu dosyayla karşılaştırın.

```bash
M07_FILES=~/openshift/modules/M07-application-deployment/labs/files
cat "$M07_FILES/lab-07-04/notes-api-docker.yaml"
oc apply -f "$M07_FILES/lab-07-04/notes-api-docker.yaml"
oc start-build notes-api-docker --follow
oc get builds
oc describe istag notes-api-docker:latest | grep -i 'size'
oc describe istag notes-api:latest | grep -i 'size'
```

**Dosyadan alıntı (`BuildConfig` `spec`'i):**

```yaml
spec:
  source:
    type: Git
    git:
      uri: https://github.com/hakanbayraktar/openshift.git
    contextDir: applications/notes-app/api
  strategy:
    type: Docker
    dockerStrategy:
      dockerfilePath: Containerfile
  output:
    to:
      kind: ImageStreamTag
      name: notes-api-docker:latest
```

**Açıklama:** `dockerfilePath` `contextDir`'e göredir (`builds-strategy-dockerfile-path.adoc`). Containerfile'ın `FROM` satırı `registry.access.redhat.com/ubi9/python-312:9.9`'dur; S2I builder'ı da aynı tabandır, bu yüzden boyutların yakın çıkması beklenir. Docker stratejisi BuildConfig'te tetikleyici tanımlanmadığı için build'i elle başlatırsınız. Sandbox'ta Docker stratejisi izni **doğrulanmalı**; reddedilirse `Forbidden` / `build strategy Docker is not allowed` benzeri bir mesaj beklenir.

**Temizlik:** `oc delete all -l app=notes-api-docker`

### Challenge 2 — Kendi fork'unuzdan build

```bash
oc patch bc/notes-api --type=merge -p '{"spec":{"source":{"git":{"uri":"https://github.com/<KULLANICI>/openshift.git"}}}}'
oc start-build notes-api --follow
oc rollout status deployment/notes-api --timeout=180s
curl "${CURL_OPTS[@]}" -s "https://$NOTES_HOST/api/version"; echo
oc get istag
```

**Beklenen:** `/api/version` → `"version": "v2"` (Deployment'ta `APP_VERSION` tanımlı değilse; tanımlıysa o değer koddakini ezer, `notes-app` README bölüm 9 İpucu). `notes-api:v1` eski digest'te kalır, `latest` yeni digest'e geçer, tetikleyici yeni bir rollout başlatır.

**Bonus — ImageStream ile geri dönüş:** `oc tag notes-api:v1 notes-api:latest` → `latest` eski image'a döner, tetikleyici Deployment'ı v1 image'ıyla yeniden dağıtır; ortam değişkenleri ve probe korunur. `rollout undo`'dan farkı: yalnızca image değişir.

**Geri alma:** BuildConfig'i kurs reposuna döndürün (`uri` → `https://github.com/hakanbayraktar/openshift.git`) ve `oc tag notes-api:v1 notes-api:latest` (veya yeni build).

### Challenge 3 — Webhook

```bash
oc describe bc notes-api | grep -A1 -i webhook
```

Adreste `<secret>` yazar. Gerçek değer `spec.triggers[].github.secret` alanındadır:

```bash
oc get bc notes-api -o jsonpath='{.spec.triggers[?(@.type=="GitHub")].github.secret}' | pbcopy
```

**Açıklama:** Değer doğrudan panoya kopyalanır (macOS `pbcopy`; Linux'ta `xclip -selection clipboard`); ekrana, sohbete veya rapora yazılmaz ve yalnızca GitHub'ın **Settings → Webhooks** formuna yapıştırılır. Daha iyi uygulama: sırrı bir Secret'ta tutup BuildConfig'te `secretReference` ile başvurmak (`builds-webhook-triggers.adoc`).

**Çalışır mı?** Üç koşul gerekir:

1. **Erişim:** GitHub'ın webhook isteği cluster'ın **API sunucusuna** gider. ENV-00'da API sunucusu internetten erişilebilir. ENV-01'de API sunucusu yalnızca VM'in içinden (`127.0.0.1`) erişilebilir; GitHub ulaşamaz, webhook **çalışmaz**.
2. **Kimliksiz çağrı izni:** GitHub isteği kimlik bilgisi olmadan gönderir. 4.22 belgesi ön koşul olarak `system:unauthenticated` grubunun ilgili projede `system:webhook` rolüne (veya cluster rolüne) erişimi olmasını ister (`modules/builds-using-github-webhooks.adoc`). Proje düzeyinde bu, bir RoleBinding ile verilir:

   ```bash
   oc policy add-role-to-group system:webhook system:unauthenticated -n "$(oc project -q)"
   ```

   **Güvenlik etkisi:** Bu bağlama ile adresteki sır, build'i tetiklemeye karşı **tek koruma** olur; adresi bilen herkes build başlatabilir. Sırrı paylaşmayın ve sızarsa hemen değiştirin (`instructor/notes.md` bölüm 5). Sandbox kullanıcısının (`edit` + `rbac-edit`) bu RoleBinding'i oluşturup oluşturamayacağı ve Sandbox'ta webhook'un uçtan uca çalışıp çalışmadığı **doğrulanmalı**.
3. **İçerik türü:** GitHub formunda **Content type** varsayılan `application/x-www-form-urlencoded`'dan `application/json`'a çevrilmelidir (aynı belge).

### Challenge 4 — Belirli bir commit

```bash
oc start-build notes-api --commit=<SHA> --follow
oc describe build notes-api-3 | grep -i -A2 'commit'
```

**Beklenen:** `oc describe build` çıktısında `Commit:` satırı verdiğiniz SHA'yı gösterir. Dikkat: bu build de `notes-api:latest`'i günceller ve tetikleyici eski kodu dağıtır. Sonra son commit'e dönmek için `oc start-build notes-api` çalıştırın.

---

## LAB-07-05 — Rollout, Rollback ve Ölçekleme

### Challenge 1 — Farklı image'lı revizyona dönmek

Önce her revizyonun image'ını okuyun; numarayı tahmin etmeyin:

```bash
oc rollout history deployment/notes-api
for r in $(oc rollout history deployment/notes-api | awk 'NR>2 {print $1}'); do echo "rev $r: $(oc rollout history deployment/notes-api --revision=$r | grep -i 'image:')"; done
```

**Açıklama:** `awk 'NR>2 {print $1}'` başlık satırlarını atlayıp revizyon numaralarını verir; döngü her revizyonun `Image:` satırını yazar.

**Örnek çıktı (LAB-07-04'te iki build, LAB-07-05 bitmiş):**

```text
rev 1:     Image:	 
rev 2:     Image:	image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api@sha256:4c3b...
rev 3:     Image:	image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api@sha256:9e1f...
rev 4:     Image:	image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api@sha256:9e1f...
rev 6:     Image:	image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api@sha256:9e1f...
rev 7:     Image:	image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api@sha256:9e1f...
```

Revizyon 1'in image'ı boştur: `oc new-app`'in yer tutucusudur (`" "`, LAB-07-04 Adım 7). Ona dönmek Pod üretmez; tetikleyici de hemen `latest`'i geri yazar. Aranan revizyon, image digest'i şimdikinden **farklı** olan ilk gerçek revizyondur (örnekte `2`; `V1_DIGEST` ile aynı digest):

```bash
oc rollout undo deployment/notes-api --to-revision=2
oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

Birkaç kez tekrar ederek image alanını izleyin.

**Beklenen:** `undo`, Deployment'ın image alanını o revizyonun eski digest'ine çevirir; kısa süre sonra image tetikleyicisi, container image'ının değiştiğini görüp alanı `notes-api:latest`'in gösterdiği digest ile geri yazar ve bir rollout daha başlar (`openshift-controller-manager` `release-4.22`, `pkg/image/trigger/annotations/annotations.go`; belge: "OpenShift attempts to update the object by using the image currently associated with the image stream tag"). Sonuçta eski image'da **kalınmaz**. Geri yazmanın ne kadar sürdüğü canlı provada ölçülmeli. Ayrıca o revizyonun şablonunda readiness probe ve `APP_VERSION` olmadığı için ikisi de kaybolur: `undo` şablonun tamamını geri alır.

**Kalıcı olarak eski image'da kalmak için iki yol:**

1. Tetikleyiciyi yalnızca image için duraklatıp `undo` yapmak:

   ```bash
   oc set triggers deployment/notes-api --from-image=notes-api:latest -c notes-api --manual
   oc rollout undo deployment/notes-api --to-revision=<N>
   ```

   Geri açmak (`--auto`) Deployment'ı hemen `latest`'e eşitler.

2. **Önerilen:** ImageStream'de `latest`'i eski image'a taşımak: `oc tag notes-api:v1 notes-api:latest`. Tetikleyici çalışır, yalnızca image değişir; probe ve ortam değişkenleri korunur.

**Geri alma:** `oc set triggers deployment/notes-api --from-image=notes-api:latest -c notes-api --auto`; probe'u yeniden ekleyin (LAB-07-05 Adım 1).

### Challenge 2 — Hesap

- `replicas: 10`, varsayılan %25: `maxSurge = ceil(2,5) = 3` → aynı anda en çok **13** Pod; `maxUnavailable = floor(2,5) = 2` → en az **8** hazır Pod.
- `maxSurge: 0` ve `maxUnavailable: 0` birlikte geçersizdir: ne fazladan Pod açılabilir ne de bir Pod kapatılabilir, geçiş hiç ilerleyemez. API bu birleşimi reddeder (`may not be 0 when maxSurge is 0`).

### Challenge 3 — Hazır olmayan sürüm

```bash
oc set env deployment/notes-api FAULT_MODE=readiness
oc get pods -l deployment=notes-api
oc describe pod <YENİ_POD> | grep -A3 -i 'readiness'
oc get endpointslices -l kubernetes.io/service-name=notes-api
oc rollout undo deployment/notes-api
```

**Beklenen:** Yeni Pod `Running` ama `READY 0/1`, `RESTARTS 0`; olaylarda `Readiness probe failed: HTTP probe failed with statuscode: 503`. `CrashLoopBackOff`'tan farkı: süreç çalışıyor, yalnızca trafik almaya hazır değil; kubelet yeniden başlatmaz (liveness probe yok). Uç nokta listesinde yeni Pod yok; kullanıcılar etkilenmedi. Rollout takılır; `undo` ile dönülür.

### Challenge 4 — Yeniden başlatma

`oc rollout restart` yeni bir revizyon oluşturur. `oc rollout history --revision=N` ile son iki şablon karşılaştırıldığında tek fark Pod şablonundaki `kubectl.kubernetes.io/restartedAt` annotation'ıdır. Kullanım: image ve yapılandırma aynı kalırken bütün Pod'ları kademeli yenilemek (ör. Secret değişti ve uygulama yeniden okumalı).

---

## LAB-07-06 — Dağıtım Stratejileri

### Challenge 1 — Yük dengeleme algoritması

```bash
count() { for i in $(seq 1 50); do curl "${CURL_OPTS[@]}" -s "https://$NOTES_ROUTE/api/version" | grep -o '"version": *"[^"]*"'; done | sort | uniq -c; }
oc set route-backends notes notes-blue=90 notes-green=10
count; count
oc annotate route/notes haproxy.router.openshift.io/balance=random --overwrite
count; count
oc annotate route/notes haproxy.router.openshift.io/balance=source --overwrite
count; count
oc annotate route/notes haproxy.router.openshift.io/balance-
```

**Açıklama:** `count` adlı küçük bir kabuk fonksiyonu 50 isteği sayar; her durumda iki kez çağrılır. Son komut annotation'ı kaldırır (adın sonundaki `-`).

**Beklenen:**

| Durum | Beklenen gözlem | Neden |
|---|---|---|
| (a) Annotation yok | Her tekrarda `45/5`'e çok yakın, tekrarlar arasında fark küçük | İki etkin hedef olduğu için router şablonu `balance roundrobin` yazar (`openshift/router` `release-4.22`, `haproxy-config.template`). Belgelerin "varsayılan `random`" ifadesi tek etkin hedefli Route için geçerlidir. Bu yüzden belgelerin önerdiği `balance=roundrobin` annotation'ı bu labda **hiçbir şeyi değiştirmez**. |
| (b) `random` | Ortalama yine ~90/10, ama tekrarlar arasında fark büyür (ör. `48/2`, `42/8`) | Ağırlıklı rastgele seçim; 50 istek küçük bir örneklemdir. |
| (c) `source` | Bütün istekler tek sürüme gider (çoğunlukla `v1`) | Kaynak IP'nin özeti (hash) ile seçim: aynı istemci IP'si hep aynı arka uca gider. Bir `curl` döngüsü tek IP'den gelir. |

**Doğrulanmalı (canlı prova):** Sınıfta gözlenen farkın büyüklüğü; router'ın kopya sayısının etkisi; Sandbox'ta router önündeki yük dengeleyicinin istemci IP'sini değiştirip değiştirmediği (değiştiriyorsa `source` ile de iki sürüm görülebilir). Öğrenci (a)'da birebir `45/5` görmezse: birden çok router kopyası veya iş parçacığı kendi sırasını tutar; Pod sayısı iki tarafta farklıysa ağırlık Pod'lara bölünür.

### Challenge 2 — Recreate'in gerçek nedeni

1. Uygulamanın iki sürümü **aynı anda çalışamıyorsa** (ör. veritabanı şemasını geriye uyumsuz değiştiren bir sürüm).
2. Pod'lar tek yazarlı (`ReadWriteOnce`) bir volume kullanıyorsa: eski Pod volume'u bırakmadan yeni Pod onu bağlayamaz (M08).

### Challenge 3 — Hızlı Rolling

```bash
oc patch deployment/notes-blue --type=merge -p '{"spec":{"strategy":{"rollingUpdate":{"maxSurge":"100%","maxUnavailable":0}}}}'
oc rollout restart deployment/notes-blue
oc get pods -l app=notes-blue -w
```

**Beklenen:** Bütün yeni Pod'lar (2) aynı anda açılır, kısa süre 4 Pod çalışır; hazır olunca eskiler kapanır. Geçiş, ısınma süresi kadar sürer (~10–15 sn), kesinti yoktur. Mavi-yeşile benzerliği: yeni sürüm tam kapasiteyle hazırlanır. Farkı: geçişi siz değil Deployment denetleyicisi yapar; eski Pod'lar silinir, "tek hamlede geri dönüş" yoktur; trafik bir süre iki sürüme karışık gider.

**Geri alma:** `oc patch deployment/notes-blue --type=merge -p '{"spec":{"strategy":{"rollingUpdate":{"maxSurge":"25%","maxUnavailable":"25%"}}}}'`

### Challenge 4 — Ağırlık 0

`oc set route-backends notes --zero` bütün ağırlıkları 0 yapar; router hiçbir arka uca istek göndermez ve bütün isteklere `503` döner. Kullanım: acil durumda bir uygulamanın trafiğini tamamen kesmek (ör. veri sızıntısı şüphesi, bakım). Geri almak: `oc set route-backends notes notes-blue=100`.

---

## LAB-07-07 — Kanarya Yayını ve Geri Dönüş (model çözüm)

Aşağıdaki komutlar, Görev 0'daki `CURL_OPTS`, `NOTES_HOST`, `count_versions` ve `count_codes` tanımlarından sonra çalıştırılır.

### Görev 1

```bash
oc set env deployment/notes-api APP_VERSION- FAULT_MODE-
oc scale deployment/notes-api --replicas=2
oc set probe deployment/notes-api --readiness --get-url=http://:8080/readyz --period-seconds=2
oc rollout status deployment/notes-api --timeout=180s
count_versions 10
```

Probe zaten varsa `oc set probe` aynı değerleri yeniden yazar; şablon değişmediği için yeni rollout başlamaz.

### Görev 2 (Yol B; Yol A'da yalnızca Git adresi ve `-e` farklı)

```bash
oc new-app python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api-v2 -e APP_VERSION=v2
oc logs -f bc/notes-api-v2
oc set probe deployment/notes-api-v2 --readiness --get-url=http://:8080/readyz --period-seconds=2
oc scale deployment/notes-api-v2 --replicas=2
oc rollout status deployment/notes-api-v2 --timeout=180s
oc exec deployment/notes-api-v2 -- curl -s http://localhost:8080/api/version
```

### Görev 3 — %10

```bash
oc set route-backends notes-api notes-api=90 notes-api-v2=10
oc set route-backends notes-api
count_versions 50
count_codes 50
```

**Örnek çıktı:**

```text
NAME              KIND     TO             WEIGHT
routes/notes-api  Service  notes-api      90 (90%)
routes/notes-api  Service  notes-api-v2   10 (10%)
     45 "version": "v1"
      5 "version": "v2"
     50 200
```

### Görev 4 — %50 ve %100

```bash
oc set route-backends notes-api notes-api=50 notes-api-v2=50
count_versions 50
oc set route-backends notes-api notes-api=0 notes-api-v2=100
count_versions 50
```

**Geri dönüş komutu (rapor sorusu 2):** `oc set route-backends notes-api notes-api=100 notes-api-v2=0`

### Görev 5 — Hatalı v3 %10

```bash
V2_IMG=$(oc get istag notes-api-v2:latest -o jsonpath='{.image.dockerImageReference}')
oc create deployment notes-api-v3 --image="$V2_IMG" --port=8080 --replicas=1
oc set env deployment/notes-api-v3 APP_VERSION=v3 FAULT_MODE=errors
oc set probe deployment/notes-api-v3 --readiness --get-url=http://:8080/readyz --period-seconds=2
oc expose deployment notes-api-v3 --port=8080
oc rollout status deployment/notes-api-v3 --timeout=180s
oc set route-backends notes-api notes-api-v2=90 notes-api-v3=10 notes-api=0
oc set route-backends notes-api
count_versions 50
count_codes 100
```

**Not:** Burada `notes-api-v2` birincil hedef (`spec.to`) olur; `notes-api` ağırlık 0 ile hazırda kalır. `oc set route-backends` listeyi yeniden yazdığı için `notes-api`'yi komuta yazmasaydınız Route'tan çıkarılırdı.

**Örnek çıktı (`count_codes 100`):** `91 200`, `9 500` → hata oranı ~%9 (beklenen ~%10).

### Görev 6 — Geri çekme

```bash
oc set route-backends notes-api notes-api-v2=100 notes-api=0
count_codes 100
oc delete all -l app=notes-api-v3
oc get all -l app=notes-api-v3
```

**Sıra önemlidir:** Önce Route'tan çıkarın, sonra silin. Gerekçe "o pay `503` alır" **değildir**: router, uç noktası olmayan (veya artık var olmayan) Service'leri ağırlık hesabından ve sunucu listesinden çıkarır; trafik kalan arka uçlara dağılır (`openshift/router` `release-4.22`, `pkg/router/template/router.go`, `calculateServiceWeights`). Asıl nedenler: (1) Önce silinirse Route'ta var olmayan bir Service'e başvuru kalır; `oc set route-backends notes-api` tablosu yanıltıcı olur ve ileride aynı adla yeni bir Service açılırsa (ör. bir sonraki `v3` denemesi) o Service hiç kimse bilinçli karar vermeden %10 trafik alır. (2) Pod'lar kapanırken onlara açık olan bağlantılar kısa süre hata verebilir; önce ağırlığı kaldırmak yeni istekleri hiç göndermez. Silme sırasında kısa süreli hata görülüp görülmediği **doğrulanmalı**.

### Örnek yayın raporu (model yanıt)

| Aşama | Zaman | Route ağırlıkları | Sürüm sayımı | Durum kodu sayımı | Karar ve gerekçe |
|---|---|---|---|---|---|
| Başlangıç | 14:02 | `notes-api 100 (100%)` | 10 × v1 | — | Başlangıç `v1`, 2 kopya, probe var |
| v2 %10 | 14:15 | `notes-api 90`, `notes-api-v2 10` | 45 v1 / 5 v2 (50) | 50 × 200 | Hata yok → devam |
| v2 %50 | 14:18 | `notes-api 50`, `notes-api-v2 50` | 26 v1 / 24 v2 (50) | 50 × 200 | Hata yok → devam |
| v2 %100 | 14:21 | `notes-api 0`, `notes-api-v2 100` | 50 v2 (50) | 50 × 200 | Tamamlandı; `v1` hazırda (ağırlık 0) |
| v3 %10 | 14:30 | `notes-api-v2 90`, `notes-api-v3 10`, `notes-api 0` | 46 v2 / 4 v3 (50) | 91 × 200 / 9 × 500 (100) | `/api/notes`'ta %9 hata → **geri dön** |
| Geri çekme | 14:32 | `notes-api-v2 100`, `notes-api 0` | — | 100 × 200 | `v3` Route'tan çıkarıldı ve silindi |

1. **Yol:** B (ortam değişkeni) seçildi, çünkü fork yoktu. Üretimde **A** doğrudur: sürüm koddan ve yeni image'dan gelmeli; ortam değişkeniyle "sürüm" değiştirmek image'ı değiştirmez, izlenebilirliği bozar.
2. **Geri dönüş komutu:** `oc set route-backends notes-api notes-api=100 notes-api-v2=0`
3. **v3'ün hatası:** `/healthz` ve `/readyz` sağlıklıydı, Pod `1/1 Running` idi. Hata yalnızca kullanıcı uç noktasında (`/api/notes`) `500` olarak görüldü; bunu durum kodlarını sayarak anladık. Sağlık kontrolleri sürecin ayakta ve trafik almaya hazır olduğunu ölçer; iş mantığının doğru sonuç ürettiğini ölçmez.
4. **Etki:** İsteklerin ~%9'u etkilendi (yalnızca not uç noktalarına gelenler). RollingUpdate ile doğrudan yayımlansaydı probe'lar geçtiği için geçiş tamamlanır ve isteklerin %100'ü hata alırdı.
5. **Otomasyon:** Route/uygulama metriklerinden hata oranı (HTTP 5xx oranı) ve gecikme izlenir; eşik aşılırsa ağırlık otomatik 0'a çekilir. Araçlar: OpenShift izleme yığını (Prometheus, M27), Argo Rollouts veya Service Mesh ile kademeli yayın (M28 ve ileri modüller).

### LAB-07-07 Challenge yanıtları

1. **`--adjust notes-api-v2=+15%`** (başlangıç 90/10): `oc` iki arka uçta göreli yüzdeyi birincil ile ikisinin toplamı üzerinden hesaplar: `10/100 + 0,15 = 0,25` → `notes-api-v2 25`, `notes-api 75` (`routebackends.go`, `Apply`). Üç veya daha fazla arka uçta diğer ağırlıklar da yeniden ölçeklenir; tabloyu her zaman kontrol edin.
2. **Tarayıcı ve çerez:** Router ilk yanıtta bir çerez bırakır ve tarayıcıyı aynı arka uca/Pod'a götürür (oturum yapışkanlığı). Kanaryada bu çoğunlukla **iyidir**: bir kullanıcı yayın sırasında sürümler arasında gidip gelmez. Kötü yanı: dağılımı tarayıcıyla ölçemezsiniz. Çerezsiz davranış için `haproxy.router.openshift.io/disable_cookies=true`.
3. **Kanarya ve veri:** Bellek içi depoda her Pod'un ayrı belleği vardır; kullanıcı not ekleyip listeyi istediğinde başka bir Pod'a (hatta başka bir sürüme) düşerse notunu göremez. Paylaşılan bir veritabanıyla (M08) veri tutarlı olur; ama yeni sorun doğar: iki sürüm aynı şemayı kullanmalıdır (geriye uyumlu şema değişiklikleri, "genişlet-daralt" yöntemi).
