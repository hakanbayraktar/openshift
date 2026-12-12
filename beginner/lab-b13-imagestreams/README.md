# B13 — ImageStream, Etiket ve Image Tetikleyicisi

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `quay.io/redhattraining/versioned-hello` (v1.0, v1.1), `https://github.com/hakanbayraktar/openshift.git` (`notes-api`), builder `openshift/python` | 80 (Route `web`), 443 (Route `notes-api`, edge) |

## Amaç

- Harici bir image'ı ImageStream'e almak (import).
- `prod` gibi bir takma ad etiketiyle hangi sürümün yayında olduğunu belirlemek.
- Image tetikleyicisiyle (image trigger) Deployment'ı etiket değişince kendiliğinden güncellemek.
- Etiketi geri çekerek eski sürüme dönmek.
- Image arama (image lookup) kapalıyken kısa adın bambaşka bir image'a çözüldüğünü görmek ve düzeltmek.
- Tetikleyiciyi duraklatarak (manual) değişiklikleri dondurmak ve sonra kaçırılan değişikliği uygulamak.
- Probe'ları geçen ama kullanıcıya hata döndüren bir sürümü gerçek bir uç noktayla yakalayıp etiketle geri almak.
- Bir etiketi kaynaktan periyodik olarak içe aktarmak (scheduled import) ve neden yayın etiketi olmaması gerektiğini açıklamak.

## Ön Koşullar

- B05, B06 ve B07 tamamlanmış olmalı (Deployment, Service, Route, rollout).
- B08 (S2I build) tamamlanmış olmalı; 9. adımda aynı build akışı kullanılır.

## Mimari ve Çalışma Modeli

ImageStream, image'ın kendisini değil, image'lara verilen etiketleri (tag) tutar. Her etiket bir image özetini (digest, `sha256:...`) gösterir. Deployment'ın tetikleyicisi `hello:prod` etiketini izler: etiket başka bir özeti gösterdiği anda Deployment'ın image alanı yeni özetle değişir ve rollout başlar.

```mermaid
flowchart LR
    Q1["quay.io<br/>versioned-hello:v1.0"] -->|import| T1["hello:v1.0"]
    Q2["quay.io<br/>versioned-hello:v1.1"] -->|import| T2["hello:v1.1"]
    T1 -->|oc tag| P["hello:prod"]
    T2 -.->|oc tag| P
    P -->|tetikleyici| D["Deployment web"] --> R["Route web"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje

```bash
cd ~/openshift/beginner/lab-b13-imagestreams
```

```bash
oc new-project b13-images
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

### 2. Image'ları ImageStream'e Alma

```bash
oc import-image hello:v1.0 --from=quay.io/redhattraining/versioned-hello:v1.0 --confirm
```

```bash
oc import-image hello:v1.1 --from=quay.io/redhattraining/versioned-hello:v1.1 --confirm
```

- `hello:v1.0`: ImageStream `hello`, etiket `v1.0`. ImageStream yoksa oluşturulur.
- `--from`: Etiketin göstereceği harici image.
- `--confirm`: Yeni ImageStream oluşturmayı onaylar.

Image indirilmez; yalnızca bilgileri (özet, portlar, kullanıcı) okunur.

```bash
oc get is
```

Beklenen:

```text
NAME    IMAGE REPOSITORY                                                           TAGS        UPDATED
hello   default-route-openshift-image-registry.apps-crc.testing/b13-images/hello   v1.1,v1.0   Less than a second ago
```

```bash
oc get istag
```

Beklenen:

```text
NAME         IMAGE REFERENCE                                                                                                  UPDATED
hello:v1.0   quay.io/redhattraining/versioned-hello@sha256:66e0a9c7341e52de04c8cc0c611d6a6073de183f44a7c4af80eacf3ecb5a105e   2 seconds ago
hello:v1.1   quay.io/redhattraining/versioned-hello@sha256:834d5eb861cf528ff77388cd99132c426bcaea41d660048191c88e7c0a08fcb4   Less than a second ago
```

Her etiket (ImageStreamTag, `istag`) sabit bir özeti gösterir. Kaynakta `v1.0` etiketi sonradan başka bir image'a taşınsa bile buradaki `hello:v1.0` değişmez.

### 3. Yayın Etiketi

```bash
oc tag hello:v1.0 hello:prod
```

Beklenen:

```text
Tag hello:prod set to hello@sha256:66e0a9c7341e52de04c8cc0c611d6a6073de183f44a7c4af80eacf3ecb5a105e.
```

```bash
oc get istag
```

Beklenen:

```text
NAME         IMAGE REFERENCE                                                                                                  UPDATED
hello:prod   quay.io/redhattraining/versioned-hello@sha256:66e0a9c7341e52de04c8cc0c611d6a6073de183f44a7c4af80eacf3ecb5a105e   Less than a second ago
hello:v1.0   quay.io/redhattraining/versioned-hello@sha256:66e0a9c7341e52de04c8cc0c611d6a6073de183f44a7c4af80eacf3ecb5a105e   2 seconds ago
hello:v1.1   quay.io/redhattraining/versioned-hello@sha256:834d5eb861cf528ff77388cd99132c426bcaea41d660048191c88e7c0a08fcb4   Less than a second ago
```

`prod` ile `v1.0` aynı özeti gösteriyor. Yayındaki sürümü değiştirmek artık tek bir `oc tag` komutudur.

### 4. Sık Hata: image-lookup Olmadan

Bir ekip arkadaşınız ImageStream etiketini doğrudan Deployment'a yazıyor ve Pod'u bir türlü açılmıyor. Aynı hatayı siz de yapın:

```bash
oc create deployment nolookup --image=hello:prod --port=8080
```

Yaklaşık 30 saniye bekleyin:

```bash
oc get pods -l app=nolookup
```

Beklenen:

```text
NAME                        READY   STATUS             RESTARTS   AGE
nolookup-7c89948797-88bvh   0/1     ImagePullBackOff   0          30s
```

```bash
oc get events --field-selector involvedObject.kind=Pod,reason=Failed -o custom-columns=MSG:.message
```

Beklenen (kısaltılmış):

```text
MSG
Failed to pull image "hello:prod": unable to pull image or OCI artifact: pull image err: initializing source docker://quay.io/podman/hello:prod: reading manifest prod in quay.io/podman/hello: manifest unknown; ...
Error: ErrImagePull
Error: ImagePullBackOff
```

Node, `hello:prod` adını ImageStream'de değil, kendi kısa ad (short name) listesinde aradı ve `quay.io/podman/hello`'ya, yani bambaşka birinin public image'ına çevirdi. Bu kez `prod` etiketi orada olmadığı için çekme başarısız oldu; olsaydı Pod sessizce yabancı bir image ile açılırdı. Kısa adlar güvenlik açısından risklidir.

Adların bu projede önce ImageStream'de aranmasını açın:

```bash
oc set image-lookup hello
```

ImageStream'in `spec.lookupPolicy.local` alanını `true` yapar: bu projede `image: hello:...` yazıldığında ad önce `hello` ImageStream'inde aranır.

Mevcut Deployment'ı yeniden başlatmayı deneyin:

```bash
oc rollout restart deployment/nolookup
```

Yaklaşık bir dakika bekleyin:

```bash
oc get pods -l app=nolookup
```

Beklenen:

```text
NAME                        READY   STATUS             RESTARTS   AGE
nolookup-7455cbcbd8-54jdr   0/1     ImagePullBackOff   0          90s
nolookup-7c89948797-88bvh   0/1     ImagePullBackOff   0          2m1s
```

```bash
oc get pod -l app=nolookup -o jsonpath='{range .items[*]}{.spec.containers[0].image}{"\n"}{end}'
```

Beklenen:

```text
hello:prod
hello:prod
```

Yeniden başlatma işe yaramadı: yeni Pod'da da hâlâ `hello:prod` yazıyor. Lookup açıldıktan **sonra oluşturulan** Deployment ve Pod'larda ise ad özete (`quay.io/redhattraining/versioned-hello@sha256:...`) çevrilir ve Pod'lar çalışır. Güvenilir düzeltme nesneyi silip yeniden oluşturmaktır:

```bash
oc delete deployment nolookup
```

Doğru Deployment'ı bir sonraki adımda `web` adıyla oluşturacaksınız.

### 5. Etiketten Çalışan Deployment

Lookup artık açık: bu projede `image: hello:prod` yazıldığında ad, kısa ad listesinde değil `hello` ImageStream'inde aranır.

```bash
oc create deployment web --image=hello:prod --port=8080
```

```bash
oc set triggers deployment/web --from-image=hello:prod -c hello
```

- `--from-image=hello:prod`: İzlenecek etiket.
- `-c hello`: Image alanı güncellenecek container. `oc create deployment` container'a image adından türettiği `hello` adını verdi.

```bash
oc get deployment web -o jsonpath='{.metadata.annotations.image\.openshift\.io/triggers}{"\n"}'
```

Beklenen:

```text
[{"from":{"kind":"ImageStreamTag","name":"hello:prod"},"fieldPath":"spec.template.spec.containers[?(@.name==\"hello\")].image"}]
```

Tetikleyici Deployment'ın üzerinde bir annotation olarak durur.

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc get deployment web -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

Beklenen:

```text
quay.io/redhattraining/versioned-hello@sha256:66e0a9c7341e52de04c8cc0c611d6a6073de183f44a7c4af80eacf3ecb5a105e
```

Deployment'a `hello:prod` yazdınız, ama içinde etiketin o anki özeti duruyor (hem lookup hem tetikleyici adı özete çevirir). Pod'lar her zaman tam olarak bu image ile açılır.

```bash
oc expose deployment web
```

```bash
oc expose service web
```

```bash
HOST=$(oc get route web -o jsonpath='{.spec.host}')
```

```bash
curl -sf --retry 10 --retry-delay 1 --retry-all-errors http://$HOST/
```

Beklenen:

```text
Hi!
```

Yeni bir Route ilk saniyelerde `503` dönebilir; `--retry` seçenekleri hata gelince curl'ün 10 kez yeniden denemesini sağlar.

### 6. Etiketle Yeni Sürüme Geçiş

```bash
oc get rs
```

Beklenen:

```text
NAME            DESIRED   CURRENT   READY   AGE
web-b5df789b7   1         1         1       37s
```

```bash
oc tag hello:v1.1 hello:prod
```

Deployment'a dokunmadınız; yalnızca etiketi taşıdınız.

```bash
sleep 5; oc rollout status deployment/web --timeout=120s
```

`sleep 5`: Tetikleyicinin Deployment'ı güncellemesini bekler. Beklemezseniz `oc rollout status` henüz değişmemiş Deployment için hemen `successfully rolled out` yazabilir ve `curl` eski sürümü gösterir.

Beklenen:

```text
Waiting for deployment "web" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "web" rollout to finish: 1 old replicas are pending termination...
deployment "web" successfully rolled out
```

```bash
curl -sf --retry 10 --retry-delay 1 --retry-all-errors http://$HOST/
```

Beklenen:

```text
Hi! v1.1
```

```bash
oc describe is hello | sed -n '/^prod/,/^v1.0/p'
```

Beklenen:

```text
prod
  tagged from hello@sha256:834d5eb861cf528ff77388cd99132c426bcaea41d660048191c88e7c0a08fcb4

  * quay.io/redhattraining/versioned-hello@sha256:834d5eb861cf528ff77388cd99132c426bcaea41d660048191c88e7c0a08fcb4
      9 seconds ago
    quay.io/redhattraining/versioned-hello@sha256:66e0a9c7341e52de04c8cc0c611d6a6073de183f44a7c4af80eacf3ecb5a105e
      48 seconds ago
```

Etiketin geçmişi: `*` şu anki özet, altındaki satır bir önceki.

### 7. Etiketle Geri Dönüş

```bash
oc tag hello:v1.0 hello:prod
```

```bash
sleep 5; oc rollout status deployment/web --timeout=120s
```

```bash
curl -sf --retry 10 --retry-delay 1 --retry-all-errors http://$HOST/
```

Beklenen:

```text
Hi!
```

```bash
oc rollout history deployment/web
```

Beklenen:

```text
deployment.apps/web
REVISION  CHANGE-CAUSE
2         <none>
3         <none>
```

```bash
oc get rs
```

Beklenen:

```text
NAME             DESIRED   CURRENT   READY   AGE
web-5b7bf5c85f   0         0         0       36s
web-b5df789b7    1         1         1       74s
```

Yeni ReplicaSet açılmadı: v1.0 şablonu ilk ReplicaSet ile aynı olduğu için o yeniden kullanıldı ve 1. revizyon 3. revizyon oldu. B07'deki `oc rollout undo` ile aynı sonuç, ama bu kez kaynak etiket.

### 8. Değişiklik Dondurma (manual trigger)

Cuma akşamı değişiklik dondurma (change freeze) başladı, ama ekipten biri yine de `prod` etiketini taşıyabilir. Tetikleyiciyi duraklatın:

```bash
oc set triggers deployment/web --manual
```

```bash
oc get deployment web -o jsonpath='{.metadata.annotations.image\.openshift\.io/triggers}{"\n"}'
```

Beklenen:

```text
[{"from":{"kind":"ImageStreamTag","name":"hello:prod"},"fieldPath":"spec.template.spec.containers[?(@.name==\"hello\")].image","paused":true}]
```

Tetikleyici silinmedi; annotation'a `"paused":true` eklendi.

```bash
oc set triggers deployment/web
```

Beklenen:

```text
NAME             TYPE    VALUE               AUTO
deployments/web  config                      false
deployments/web  image   hello:prod (hello)  false
```

`AUTO` sütunu `false`: etiket değişse de Deployment'a dokunulmaz. Şu an `prod` 7. adımdaki geri dönüş sonrası `v1.0`'ı gösteriyor. Etiketi `v1.1`'e taşıyın:

```bash
oc tag hello:v1.1 hello:prod
```

Beklenen:

```text
Tag hello:prod set to hello@sha256:834d5eb861cf528ff77388cd99132c426bcaea41d660048191c88e7c0a08fcb4.
```

Yaklaşık 15 saniye bekleyin:

```bash
oc get deployment web -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

Beklenen:

```text
quay.io/redhattraining/versioned-hello@sha256:66e0a9c7341e52de04c8cc0c611d6a6073de183f44a7c4af80eacf3ecb5a105e
```

Etiket `834d…`'yi gösteriyor, Deployment hâlâ `66e0…` (v1.0) ile çalışıyor; `oc get rs` çıktısında da yeni bir rollout görmezsiniz. Dondurma bitti, tetikleyiciyi yeniden açın:

```bash
oc set triggers deployment/web --auto
```

Annotation'daki `"paused":true` kalktı. Kaçırılan değişiklik uygulanır, ama hemen değil: komuttan hemen sonra image hâlâ `66e0…` olabilir. ReplicaSet'leri izleyin:

```bash
oc get rs -w
```

`web-5b7bf5c85f` satırının `DESIRED` değeri 1 olunca `Ctrl+C` ile çıkın. Bu kısa bir süre alabilir.

```bash
oc get rs
```

Beklenen:

```text
NAME             DESIRED   CURRENT   READY   AGE
web-5b7bf5c85f   1         1         1       6m20s
web-b5df789b7    0         0         0       6m38s
```

v1.1 ReplicaSet'i yeniden açıldı; Deployment'ın image alanı artık `834d…`. `--manual` bir dondurma düğmesidir: etiket hareketleri birikir, `--auto` ile son durum uygulanır. `--auto` sonrası `oc rollout status` hemen "successfully rolled out" diyebilir; rollout henüz başlamamış olabileceği için ReplicaSet'lere bakın.

### 9. Kötü Sürüm: Probe Geçiyor, Kullanıcı 500 Alıyor

Yeni sürüm sorunsuz açıldı, sağlık kontrolleri yeşil, ama müşteriler not listesini göremiyor. Bunu B08'deki gerçek `notes-api` ile canlandırın. İki build olduğu için bu adım yaklaşık 5 dakika sürer.

```bash
oc new-build python~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api
```

`oc new-build`, `oc new-app`'ten farklı olarak yalnızca ImageStream ve BuildConfig oluşturur; Deployment'ı siz, etiketten yöneteceksiniz.

```bash
oc logs -f bc/notes-api
```

Build bitince log kapanır (yaklaşık 1,5 dakika). Bu image sağlam sürümdür, kalıcı bir ad verin:

```bash
oc tag notes-api:latest notes-api:v1
```

Şimdi hatalı bir sürüm üretin:

```bash
oc start-build notes-api --env=APP_VERSION=v2 --env=FAULT_MODE=errors --follow
```

- `--env`: S2I build'ine ortam değişkeni verir. S2I bu değişkenleri image'ın içine yazar; image hangi Deployment'ta çalışırsa çalışsın onlarla açılır.
- `FAULT_MODE=errors`: `notes-api`, `/api/notes` isteklerine 500 döner. Hatalı bir yayını canlandırır.

```bash
oc get istag notes-api:latest -o jsonpath='{.image.dockerImageMetadata.Config.Env}{"\n"}' | tr ',' '\n' | grep -E 'FAULT|APP_VERSION'
```

Beklenen:

```text
"APP_VERSION=v2"
"FAULT_MODE=errors"]
```

`jsonpath` image'ın ortam değişkenlerini tek satırda verir, `tr` virgülleri satır sonuna çevirir, `grep` ilgili iki satırı süzer. Değişkenler image'ın yapılandırmasında. Yayına önce sağlam sürümü alın:

```bash
oc tag notes-api:v1 notes-api:prod
```

```bash
oc set image-lookup notes-api
```

```bash
oc create deployment notes-api --image=notes-api:prod --port=8080
```

```bash
oc set triggers deployment/notes-api --from-image=notes-api:prod -c notes-api
```

```bash
oc rollout status deployment/notes-api --timeout=120s
```

```bash
oc expose deployment notes-api
```

```bash
oc create route edge notes-api --service=notes-api
```

```bash
HOST2=$(oc get route notes-api -o jsonpath='{.spec.host}')
```

`HOST` değişkeni `web` Route'unu tutuyor; onu ezmemek için `HOST2` kullanılıyor.

```bash
curl -sfk --retry 10 --retry-delay 1 --retry-all-errors "https://$HOST2/api/version"
```

Beklenen:

```text
{"app": "notes-api", "version": "v1", "env": "local", "hostname": "notes-api-66455f4d49-rqc8m", "store": "memory"}
```

```bash
curl -sk -o /dev/null -w '%{http_code}\n' "https://$HOST2/api/notes"
```

Beklenen:

```text
200
```

- `-k`: Edge Route'un sertifikası OpenShift Local'da kendinden imzalıdır; doğrulamayı atlar.
- `-o /dev/null -w '%{http_code}\n'`: Gövdeyi atar, yalnızca HTTP durum kodunu yazar.

Hatalı sürümü yayına alın:

```bash
oc tag notes-api:latest notes-api:prod
```

Beklenen:

```text
Tag notes-api:prod set to notes-api@sha256:12e08b1dba73288fda4a9ce05cfb992d79df01df6f28520ef0e541d19e9459c0.
```

```bash
sleep 5; oc rollout status deployment/notes-api --timeout=120s
```

Tetikleyicinin Deployment'ı güncellemesi birkaç saniye sürer. `sleep 5` olmadan `oc rollout status` henüz değişmemiş Deployment'a bakıp hemen `successfully rolled out` diyebilir; o anda eski sürüm hâlâ yayındadır.

Beklenen (kısaltılmış):

```text
deployment "notes-api" successfully rolled out
```

```bash
curl -sk "https://$HOST2/api/version"
```

Beklenen:

```text
{"app": "notes-api", "version": "v2", "env": "local", "hostname": "notes-api-654c4bc68c-nwf4f", "store": "memory"}
```

```bash
curl -sk -o /dev/null -w 'healthz %{http_code}\n' "https://$HOST2/healthz"
```

```bash
curl -sk -o /dev/null -w 'readyz %{http_code}\n' "https://$HOST2/readyz"
```

Beklenen:

```text
healthz 200
readyz 200
```

Rollout başarılı, yeni Pod `Running`, sağlık uç noktaları 200. Bunlara bağlı liveness ve readiness probe'ları (B11) da geçerdi. Şimdi kullanıcının çağırdığı uç nokta:

```bash
curl -sk "https://$HOST2/api/notes"
```

Beklenen:

```text
{"error": "simulated failure (FAULT_MODE=errors)"}
```

```bash
curl -sk -o /dev/null -w '%{http_code}\n' "https://$HOST2/api/notes"
```

Beklenen:

```text
500
```

Probe'ların geçmesi sürümün sağlıklı olduğu anlamına gelmez. Her yayından sonra gerçek bir iş uç noktasını kontrol edin. Geri dönüş yine tek komut:

```bash
oc tag notes-api:v1 notes-api:prod
```

```bash
sleep 5; oc rollout status deployment/notes-api --timeout=120s
```

```bash
curl -sk -o /dev/null -w '%{http_code}\n' "https://$HOST2/api/notes"
```

Beklenen:

```text
200
```

`/api/version` yeniden `"version": "v1"` döner.

```bash
oc describe is notes-api | sed -n '/^prod/,/^v1/p'
```

Beklenen:

```text
prod
  tagged from notes-api@sha256:46de29a0eae3f860c8f142778b08c199a3f6a3d91462527f5d506bd19bdfd573

  * image-registry.openshift-image-registry.svc:5000/b13-images/notes-api@sha256:46de29a0eae3f860c8f142778b08c199a3f6a3d91462527f5d506bd19bdfd573
      10 seconds ago
    image-registry.openshift-image-registry.svc:5000/b13-images/notes-api@sha256:12e08b1dba73288fda4a9ce05cfb992d79df01df6f28520ef0e541d19e9459c0
      21 seconds ago
    image-registry.openshift-image-registry.svc:5000/b13-images/notes-api@sha256:46de29a0eae3f860c8f142778b08c199a3f6a3d91462527f5d506bd19bdfd573
      29 seconds ago

v1
```

`prod`'un üç kaydı yayın geçmişidir: `v1` → hatalı `v2` → yeniden `v1`. Kimin hangi image'ı ne zaman yayına aldığını buradan okursunuz.

### 10. Kaynağı Periyodik İzleme

Bir üçüncü taraf image'ın etiketi kaynakta güncellendikçe sizin de haberiniz olsun istiyorsunuz:

```bash
oc tag quay.io/redhattraining/versioned-hello:v1.1 hello:upstream --scheduled
```

Beklenen:

```text
Tag hello:upstream set to import quay.io/redhattraining/versioned-hello:v1.1 periodically.
```

`--scheduled`: Etiket bir kez kopyalanmaz; kaynak belli aralıklarla yeniden okunur ve kaynak etiket başka bir image'a taşınırsa `hello:upstream` da onu izler.

```bash
oc describe is hello | grep -A1 '^upstream'
```

Beklenen:

```text
upstream
  updates automatically from registry quay.io/redhattraining/versioned-hello:v1.1
```

Komuttan hemen sonra `oc get istag hello:upstream` çalıştırırsanız ilk içe aktarma bitene kadar `NotFound` alabilirsiniz; birkaç saniye sonra tekrar deneyin.

Yayın etiketi (`prod`) böyle hareketli bir etiketi değil, sabit bir özeti göstermelidir. `oc tag hello:v1.1 hello:prod` özeti kopyalar; `upstream` ise kaynak değiştikçe kendiliğinden değişir ve ona bağlı bir tetikleyici sizden habersiz rollout başlatır.

### 11. Aynısı Web Console'da

Console'da sol menüden **Builds → ImageStreams → hello**'yu açın (Project: `b13-images`) ve sayfayı **Tags** bölümüne kaydırın. Görüntü 6. adımdan sonraki durumu gösterir (`prod` → `v1.1`):

![hello ImageStream etiketleri](images/01-console-imagestream.png)

1. `hello:prod`: Kaynağı bir özet (`hello@sha256:834d…`). `oc tag` etiketi bir sürüme değil, o sürümün özetine bağladı.
2. `hello:v1.1`: Aynı özet. `prod` ile `v1.1` aynı image'ı gösteriyor; Deployment'taki tetikleyici bu değişikliği gördü ve rollout başlattı.

Etiketi 7. adımda `v1.0`'a geri aldığınızda `hello:prod` satırındaki özet `66e0…` olur, 8. adımdan sonra yeniden `834d…`. 10. adımda eklediğiniz `upstream` etiketi de listede görünür; görüntüde yoktur.

### 12. Kendiniz Deneyin

1. `hello` ImageStream'inde `staging` adlı bir etiket açın ve onu izleyen ikinci bir Deployment (`web-staging`) kurun. `v1.0`'ı önce `staging`'e, sonra `oc tag hello:staging hello:prod` ile `prod`'a terfi ettirin. Her adımda yalnızca ilgili Deployment'ın rollout yaptığını `oc get rs` ile gösterin.
2. `oc run test --image=hello:v1.1 --restart=Never` ile bir Pod açın ve Pod'un `image` alanında ne yazdığını gösterin. Sonra `oc set image-lookup hello --enabled=false` ile lookup'ı kapatıp aynı denemeyi `test2` adıyla tekrarlayın. Fark nedir?
3. `notes-api` Deployment'ına `/readyz` üzerinden bir readiness probe ekleyin (B11). `FAULT_MODE=readiness` ile yeni bir build alıp `prod`'a etiketleyin. Rollout ve eski Pod ne durumda kalıyor? 9. adımdaki `FAULT_MODE=errors` sürümünden farkı nedir?

## Temizlik

```bash
oc delete project b13-images
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete route/web service/web deployment/web deployment/nolookup route/notes-api service/notes-api deployment/notes-api bc/notes-api is/hello is/notes-api --ignore-not-found
```
