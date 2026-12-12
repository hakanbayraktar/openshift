# B13 — ImageStream, Etiket ve Image Tetikleyicisi

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `quay.io/redhattraining/versioned-hello` (v1.0, v1.1) | 80 (Route) |

## Amaç

- Harici bir image'ı ImageStream'e almak (import).
- `prod` gibi bir takma ad etiketiyle hangi sürümün yayında olduğunu belirlemek.
- Image tetikleyicisiyle (image trigger) Deployment'ı etiket değişince kendiliğinden güncellemek.
- Etiketi geri çekerek eski sürüme dönmek.

## Ön Koşullar

- B05, B06 ve B07 tamamlanmış olmalı (Deployment, Service, Route, rollout).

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

### 4. Etiketten Çalışan Deployment

```bash
oc set image-lookup hello
```

Bu projedeki Pod'larda `image: hello:prod` yazıldığında, adın Docker Hub'da değil bu ImageStream'de aranmasını sağlar.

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

Deployment'a `hello:prod` yazdınız, ama içinde etiketin o anki özeti duruyor. Pod'lar her zaman tam olarak bu image ile açılır.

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

### 5. Etiketle Yeni Sürüme Geçiş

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
oc rollout status deployment/web --timeout=120s
```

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

### 6. Etiketle Geri Dönüş

```bash
oc tag hello:v1.0 hello:prod
```

```bash
oc rollout status deployment/web --timeout=120s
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

### 7. Aynısı Web Console'da

Console'da sol menüden **Builds → ImageStreams → hello**'yu açın (Project: `b13-images`) ve sayfayı **Tags** bölümüne kaydırın. Görüntü 5. adımdan sonraki durumu gösterir (`prod` → `v1.1`):

![hello ImageStream etiketleri](images/01-console-imagestream.png)

1. `hello:prod`: Kaynağı bir özet (`hello@sha256:834d…`). `oc tag` etiketi bir sürüme değil, o sürümün özetine bağladı.
2. `hello:v1.1`: Aynı özet. `prod` ile `v1.1` aynı image'ı gösteriyor; Deployment'taki tetikleyici bu değişikliği gördü ve rollout başlattı.

6. adımda `prod`'u `v1.0`'a geri aldığınızda `hello:prod` satırındaki özet `66e0…` olur.

## Temizlik

```bash
oc delete project b13-images
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete route/web service/web deployment/web is/hello --ignore-not-found
```
