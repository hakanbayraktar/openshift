# B06 — Route ve TLS

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `openssl`, `ghcr.io/hakanbayraktar/hello-web:v3`, `agnhost:2.68.0` | Route (80, 443) |

## Amaç

- Bir Service'i Route ile cluster dışına HTTP olarak açmak.
- `edge` Route ile HTTPS eklemek ve düz HTTP isteğini HTTPS'e yönlendirmek.
- Kendi sertifikasıyla HTTPS konuşan bir uygulamayı `passthrough` ve `reencrypt` Route ile açmak ve aradaki farkı sertifikadan okumak.

## Ön Koşullar

- B05 tamamlanmış olmalı (Deployment, Service).
- OpenShift Local'da komutları VM'de çalıştırın: `*.apps-crc.testing` adları yalnızca VM'de çözülür. Developer Sandbox'ta kendi terminalinizden; Route adresleri internetten erişilebilir.

## Mimari ve Çalışma Modeli

Router, `*.apps` adlarına gelen trafiği Route'a göre doğru Service'e iletir. TLS'in nerede çözüldüğünü Route'un `termination` alanı belirler: `edge` router'da çözer ve Pod'a HTTP gönderir; `passthrough` hiç çözmez, şifreli trafiği Pod'a geçirir; `reencrypt` router'da çözer ve Pod'a yeniden şifreleyerek gönderir. Pod'un sertifikasını OpenShift'in servis sertifika otoritesi (service CA) üretir.

```mermaid
flowchart LR
    U["curl"] --> R["Router<br/>*.apps-crc.testing"]
    R -->|"HTTP"| W["Service web<br/>(Route web, web-edge)"]
    R -->|"TLS olduğu gibi"| T["Service tls-app<br/>(Route tls-app-pt)"]
    R -->|"yeni TLS"| T2["Service tls-app<br/>(Route tls-app-re)"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje ve Uygulama

```bash
cd ~/openshift/beginner/lab-b06-route-tls
```

```bash
oc new-project b06-route
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

B05'teki gibi bir Deployment ve Service açın:

```bash
oc create deployment web --image=ghcr.io/hakanbayraktar/hello-web:v3 --port=8080
```

```bash
oc expose deployment web --port=8080
```

```bash
oc rollout status deployment/web --timeout=120s
```

### 2. HTTP Route

```bash
oc expose service web
```

`oc expose service` Service için aynı adla bir Route açar. Adresi OpenShift üretir: `<route>-<proje>.<apps alanı>`.

```bash
oc get route web
```

Beklenen:

```text
NAME   HOST/PORT                        PATH   SERVICES   PORT   TERMINATION   WILDCARD
web    web-b06-route.apps-crc.testing          web        8080                 None
```

`TERMINATION` boş: TLS yok.

```bash
HOST=$(oc get route web -o jsonpath='{.spec.host}')
echo "$HOST"
```

```bash
curl -s "http://$HOST/"
```

Beklenen:

```text
Merhaba
version: v3
host: web-5d89f5499b-xsd6x
```

### 3. Edge Route

```bash
oc create route edge web-edge --service=web
```

TLS router'da sonlanır; router Pod'a düz HTTP ile gider.

```bash
EDGE=$(oc get route web-edge -o jsonpath='{.spec.host}')
echo "$EDGE"
```

```bash
curl -sk "https://$EDGE/"
```

Aynı yanıt, bu kez HTTPS ile. `-k` sertifikayı doğrulamadan kabul eder; OpenShift Local'ın sertifikası kendi imzalıdır. Router'ın gösterdiği sertifikaya bakın:

```bash
openssl s_client -connect "$EDGE:443" -servername "$EDGE" </dev/null 2>/dev/null | openssl x509 -noout -subject -issuer
```

Beklenen:

```text
subject=CN=*.apps-crc.testing
issuer=CN=ingress-operator@1793505428
```

Bu, router'ın bütün `*.apps-crc.testing` adları için kullandığı joker sertifikadır (wildcard certificate).

Aynı adrese düz HTTP ile gidin:

```bash
curl -s -o /dev/null -w '%{http_code}\n' "http://$EDGE/"
```

`503`: `edge` Route varsayılan olarak düz HTTP'yi kabul etmez. HTTP'yi HTTPS'e yönlendirin:

```bash
oc patch route web-edge --type=merge -p '{"spec":{"tls":{"insecureEdgeTerminationPolicy":"Redirect"}}}'
```

```bash
curl -s -o /dev/null -w '%{http_code} %{redirect_url}\n' "http://$EDGE/"
```

Beklenen:

```text
302 https://web-edge-b06-route.apps-crc.testing/
```

Router düz HTTP isteğini HTTPS adresine yönlendirir.

### 4. Kendi Sertifikası Olan Uygulama

```bash
cat starter/tls-app-service.yaml
```

`service.beta.openshift.io/serving-cert-secret-name` annotation'ı service CA'dan bu Service için bir sertifika ister.

```bash
oc apply -f starter/tls-app-service.yaml
```

```bash
oc get secret tls-app-cert
```

Beklenen:

```text
NAME           TYPE                DATA   AGE
tls-app-cert   kubernetes.io/tls   2      2s
```

`tls.crt` ve `tls.key`: sertifika ve anahtar. Secret görünmezse birkaç saniye bekleyip tekrar çalıştırın.

```bash
cat starter/tls-app-deployment.yaml
```

`agnhost netexec` bu Secret'ı `/etc/tls` altına bağlar ve 8443'te HTTPS sunar.

```bash
oc apply -f starter/tls-app-deployment.yaml
```

```bash
oc rollout status deployment/tls-app --timeout=120s
```

### 5. Passthrough Route

```bash
oc create route passthrough tls-app-pt --service=tls-app
```

Router TLS'i çözmez; bağlantıyı adına göre Pod'a olduğu gibi geçirir.

```bash
PT=$(oc get route tls-app-pt -o jsonpath='{.spec.host}')
echo "$PT"
```

```bash
curl -sk -w '\n' "https://$PT/hostname"
```

Yanıt Pod adıdır, ör. `tls-app-84c9c8648-xthqn`. `-w '\n'` yanıtın sonuna satır sonu ekler. Sertifikaya bakın:

```bash
openssl s_client -connect "$PT:443" -servername "$PT" </dev/null 2>/dev/null | openssl x509 -noout -subject -issuer
```

Beklenen:

```text
subject=CN=tls-app.b06-route.svc
issuer=CN=openshift-service-serving-signer@1793505384
```

İstemci router'ın değil Pod'un sertifikasını görür: TLS Pod'da sonlanıyor.

### 6. Re-encrypt Route

```bash
oc create route reencrypt tls-app-re --service=tls-app
```

Router istemciyle kendi sertifikasıyla konuşur, Pod'a yeni bir TLS bağlantısı açar. Pod'un sertifikası service CA imzalı olduğu için router ona ek ayar olmadan güvenir.

```bash
RE=$(oc get route tls-app-re -o jsonpath='{.spec.host}')
echo "$RE"
```

```bash
curl -sk -w '\n' "https://$RE/hostname"
```

Aynı Pod adı.

```bash
openssl s_client -connect "$RE:443" -servername "$RE" </dev/null 2>/dev/null | openssl x509 -noout -subject -issuer
```

`subject=CN=*.apps-crc.testing`: yine router'ın sertifikası. Aynı Pod'a iki Route, iki farklı sertifika.

### 7. Özet

```bash
oc get routes
```

Beklenen:

```text
NAME         HOST/PORT                               PATH   SERVICES   PORT    TERMINATION     WILDCARD
tls-app-pt   tls-app-pt-b06-route.apps-crc.testing          tls-app    https   passthrough     None
tls-app-re   tls-app-re-b06-route.apps-crc.testing          tls-app    https   reencrypt       None
web          web-b06-route.apps-crc.testing                 web        8080                    None
web-edge     web-edge-b06-route.apps-crc.testing            web        <all>   edge/Redirect   None
```

`TERMINATION` sütunu TLS'in nerede çözüldüğünü özetler. `web-edge`'in `PORT` değeri `<all>`: `oc create route` ile port vermediğiniz için Route Service'in bütün portlarına gider.

### 8. Aynısı Web Console'da

Console'da sol menüden **Networking → Routes**'u açın (Project: `b06-route`):

![Route listesi](images/01-console-routes.png)

1. **Location**: `web` için `http://`, diğer üçü için `https://`. Bağlantıya tıklayınca uygulama yeni sekmede açılır.
2. **Backend health** `1/1`: Route'un arkasındaki Service'te hazır Pod sayısı.

`web-edge`'e tıklayın ve sayfayı **TLS Settings** bölümüne kaydırın:

![web-edge TLS ayarları](images/02-console-route-tls.png)

1. **Termination type** `edge` ve **Insecure traffic** `Redirect`: 3. adımdaki `oc patch` sonucu. `passthrough` ve `reencrypt` Route'larında bu alanlar kendi türlerini gösterir.

**Create Route** düğmesi aynı Route'u form ile oluşturur. Formdaki **Secure Route** kutusu ve **TLS termination** seçimi, `oc create route edge|passthrough|reencrypt` komutlarının karşılığıdır.

### 9. Kendiniz Deneyin

1. `web` Service'inde olmayan bir portu hedefleyen (`--port=9090`) `web-bad` adlı bir edge Route açın. `curl -k` hangi HTTP kodunu döndürüyor? Route'un nereye gittiğini ve Service'in hangi portları sunduğunu hangi komutlarla karşılaştırarak hatayı bulursunuz? Developer Sandbox'ta temizlikte bu Route'u da silin.
2. `tls-app` Service'i için `tls-app-edge` adlı bir edge Route açın. Router Pod'a düz HTTP gönderir, Pod ise 8443'te yalnızca HTTPS konuşur. `curl -k` ne döndürüyor? Bu uygulama için hangi Route türleri doğrudur? Developer Sandbox'ta temizlikte bu Route'u da silin.
3. OpenShift Local'da `--hostname` ile adresi kendiniz seçerek (`merhaba-b06.apps-crc.testing`) `web` için bir edge Route açın ve `curl -k` ile deneyin. `openssl s_client` ile sertifikaya bakın: router'ın joker sertifikası bu adı da kapsıyor mu? `merhaba.b06.apps-crc.testing` gibi bir nokta daha içeren bir ad seçseydiniz `curl -k` olmadan ne olurdu?

## Temizlik

```bash
oc delete project b06-route
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete route web web-edge tls-app-pt tls-app-re
```

```bash
oc delete deployment,service web tls-app
```

```bash
oc delete secret tls-app-cert
```
