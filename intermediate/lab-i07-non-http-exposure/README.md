# I07 — HTTP Olmayan Uygulamayı Dışarı Açma: NodePort ve Passthrough

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `nc` (Ncat), `openssl`, `registry.redhat.io/rhel9/redis-7:9.7` | NodePort (30000–32767), Route (443) |

## Amaç

- HTTP konuşmayan bir uygulamaya (Redis) küme içinden ve `oc port-forward` ile bağlanmak.
- `NodePort` Service ile uygulamayı node'un bir portundan dışarı açmak.
- Passthrough Route ile TLS'li bir TCP uygulamasını router'ın 443 portundan, SNI ile yayınlamak.

## Ön Koşullar

- B05, B06 ve I03 tamamlanmış olmalı (Service, Route türleri, Pod inceleme).
- OpenShift Local'da komutları VM'de çalıştırın; VM'de `nc` ve `openssl` hazırdır. 4. adım (NodePort) node'a doğrudan ağ erişimi ister; Developer Sandbox'ta bu erişim olmadığı için o adımı atlayın.

## Mimari ve Çalışma Modeli

Route, router üzerinden çalışır ve router yalnızca 80 ve 443 portlarını dinler. Bir isteği doğru uygulamaya göndermek için ya HTTP'deki `Host` başlığına ya da TLS bağlantısının başındaki SNI (Server Name Indication) alanına bakar. Redis gibi düz TCP konuşan bir uygulamada ikisi de yoktur. Böyle uygulamalar ya `NodePort` Service ile node'un bir portundan açılır ya da TLS konuşuyorsa passthrough Route ile: router TLS'i açmadan, yalnızca SNI'ya bakarak bağlantıyı Pod'a geçirir.

```mermaid
flowchart LR
    C1["nc"] -->|"node IP : 3xxxx"| NP["Service redis-nodeport<br/>(NodePort)"] --> R1["Pod redis<br/>6379"]
    C2["nc --ssl<br/>SNI: redis-tls-..."] -->|"443"| RT["Router"] -->|"passthrough"| ST["Service redis-tls"] --> R2["Pod redis-tls<br/>6380 (TLS)"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje ve Redis

```bash
cd ~/openshift/intermediate/lab-i07-non-http-exposure
```

```bash
oc new-project i07-tcp
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

```bash
cat starter/redis.yaml
```

Red Hat'in Redis image'ı root olmadan, OpenShift'in atadığı rastgele kullanıcıyla çalışır. Service `redis`, 6379 portunu küme içine açar (`ClusterIP`). Hazırlık kontrolü HTTP değil `tcpSocket`: port bağlantı kabul ediyorsa Pod hazırdır.

```bash
oc apply -f starter/redis.yaml
```

```bash
oc rollout status deployment/redis --timeout=120s
```

### 2. Küme İçinden Bağlantı

Redis image'ında `redis-cli` istemcisi vardır:

```bash
oc exec deployment/redis -- redis-cli ping
```

`PONG`. Şimdi Service adıyla bağlanıp bir anahtar yazın:

```bash
oc exec deployment/redis -- redis-cli -h redis set mesaj merhaba
```

`OK`. `-h redis`: küme içindeki DNS, Service adını ClusterIP'ye çevirir. Aynı projedeki her Pod bu adla bağlanabilir.

### 3. Geliştirici Erişimi: `oc port-forward`

**İkinci bir terminal** açın ve bu komutu orada çalıştırın:

```bash
oc port-forward service/redis 16379:6379
```

Beklenen:

```text
Forwarding from 127.0.0.1:16379 -> 6379
Forwarding from [::1]:16379 -> 6379
```

Bilgisayarınızın 16379 portu, API sunucusu üzerinden Redis'in 6379 portuna bağlanır. Komut açık kaldıkça tünel çalışır. Birinci terminale dönün:

```bash
printf 'GET mesaj\r\n' | nc 127.0.0.1 16379
```

Beklenen:

```text
$7
merhaba
```

`printf` Redis protokolünde bir komut gönderir (`\r\n` satır sonu); `nc` yanıtı yazar: 7 baytlık `merhaba`. port-forward yalnızca sizin içindir ve `oc` oturumu ister; kullanıcılara açmak için değildir. İkinci terminalde `Ctrl+C` ile durdurun.

### 4. NodePort

```bash
cat starter/redis-nodeport.yaml
```

Aynı Pod'lara giden ikinci bir Service: `type: NodePort`. Kubernetes 30000–32767 aralığından bir port seçer ve bu portu **her node'da** açar.

```bash
oc apply -f starter/redis-nodeport.yaml
```

```bash
oc get service
```

Beklenen:

```text
NAME             TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)          AGE
redis            ClusterIP   10.217.5.48    <none>        6379/TCP         8s
redis-nodeport   NodePort    10.217.5.104   <none>        6379:30503/TCP   0s
```

`6379:30503`: node'un 30503 portu, Service'in 6379 portuna gider. Sizdeki numara farklı olacaktır; değişkene alın:

```bash
NODE_PORT=$(oc get service redis-nodeport -o jsonpath='{.spec.ports[0].nodePort}')
echo "$NODE_PORT"
```

Node'un adresi gerekir. OpenShift Local'da `crc ip` komutu bunu verir:

```bash
NODE_IP=$(crc ip)
echo "$NODE_IP"
```

`127.0.0.1`: OpenShift Local, NodePort'ları VM'in kendi adresine yönlendirir. Gerçek bir kümede burada node'lardan birinin IP adresini kullanırsınız.

```bash
printf 'PING\r\n' | nc "$NODE_IP" "$NODE_PORT"
```

`+PONG`.

```bash
printf 'GET mesaj\r\n' | nc "$NODE_IP" "$NODE_PORT"
```

`$7` ve `merhaba`: küme dışından, 2. adımda yazdığınız veriye ulaştınız. Gerçek bir bulut kümesinde `type: LoadBalancer` Service'e bulut sağlayıcısı bir dış adres verir; OpenShift Local'da böyle bir sağlayıcı yoktur, `EXTERNAL-IP` `<pending>` kalır.

### 5. TLS'li Redis

Passthrough'da TLS'i router değil uygulama sonlandırır; uygulamanın kendi sertifikası olmalıdır. Kendinden imzalı (self-signed) bir sertifika üretin:

```bash
openssl req -x509 -newkey rsa:2048 -nodes -keyout tls.key -out tls.crt -days 30 -subj "/CN=redis-tls"
```

`-x509`: imza isteği değil doğrudan sertifika üretir. `-nodes`: anahtarı parolasız yazar. `-subj "/CN=redis-tls"`: sertifikadaki ad. Çıktıdaki `+` ve `.` satırları anahtar üretimidir. Sertifikayı ve anahtarı bir TLS Secret'ına koyun:

```bash
oc create secret tls redis-tls --cert=tls.crt --key=tls.key
```

```bash
cat starter/redis-tls.yaml
```

Redis yalnızca TLS ile, 6380 portunda dinler (`--port 0` düz portu kapatır). Secret `/tls` dizinine bağlanır. `--tls-auth-clients no`: istemciden sertifika istenmez.

```bash
oc apply -f starter/redis-tls.yaml
```

```bash
oc rollout status deployment/redis-tls --timeout=120s
```

```bash
oc logs deployment/redis-tls --tail=1
```

`Ready to accept connections tls`.

### 6. Passthrough Route ve SNI

```bash
oc create route passthrough redis-tls --service=redis-tls
```

```bash
oc get route redis-tls
```

Beklenen:

```text
NAME        HOST/PORT                            PATH   SERVICES    PORT   TERMINATION   WILDCARD
redis-tls   redis-tls-i07-tcp.apps-crc.testing          redis-tls   tls    passthrough   None
```

```bash
HOST=$(oc get route redis-tls -o jsonpath='{.spec.host}')
```

Route'un adına, router'ın 443 portundan TLS ile bağlanın:

```bash
printf 'PING\r\n' | nc --ssl "$HOST" 443
```

`+PONG`. `--ssl`: Ncat bağlantıyı TLS ile açar ve SNI alanına `$HOST` adını yazar. Router bu adı görür, TLS'i açmadan bağlantıyı `redis-tls` Pod'una geçirir. Bağlantının ucundaki sertifikaya bakın:

```bash
openssl s_client -brief -connect "$HOST:443" -servername "$HOST" </dev/null 2>&1 | grep 'Peer certificate'
```

`Peer certificate: CN=redis-tls`: TLS'i Pod'daki Redis sonlandırdı. Şimdi aynı bağlantıyı SNI göndermeden açın:

```bash
openssl s_client -brief -connect "$HOST:443" -noservername </dev/null 2>&1 | grep 'Peer certificate'
```

`Peer certificate: CN=*.apps-crc.testing`: bu router'ın kendi sertifikasıdır. SNI olmadan router hangi Route'a gideceğini bilemez, bağlantı Redis'e ulaşmaz. Passthrough Route, yalnızca SNI gönderen TLS istemcileriyle çalışır.

### 7. Aynısı Web Console'da

Console'da sol menüden **Networking → Services → redis-nodeport**'u açın (Project: `i07-tcp`):

![redis-nodeport Service'i](images/01-console-nodeport.png)

1. **Type** `Node port`, **Location** `(all nodes): 30598`: Bu port her node'da açılır. Numara sizde farklı olur; 4. adımdaki `NODE_PORT` değişkeni aynı değeri okur.
2. **Hostname**: Cluster içinden erişim adı. Console "Accessible within the cluster only" yazsa da NodePort ayrıca dışarıdan erişilebilir.

Sol menüden **Networking → Routes → redis-tls**'i açıp **TLS Settings** bölümüne kaydırın:

![redis-tls Route'u](images/02-console-passthrough.png)

1. **Termination type** `passthrough`: Router TLS'i açmaz, SNI'ya bakıp bağlantıyı olduğu gibi Pod'a iletir. Bu yüzden **Certificate** ve **Key** alanları boştur; sertifika Pod'dadır (`redis-tls` Secret'ı).

### 8. Kendiniz Deneyin

1. `starter/redis-nodeport.yaml`'ı bir kopyaya alın, Service adını `redis-np2` yapın ve `nodePort` alanına önce `8080`, sonra `31379` yazarak uygulamayı deneyin. API hangisini reddediyor, hata mesajı ne diyor? Kabul edilen portla `PING` gönderin. Bitince `redis-np2`'yi silin.
2. Düz `redis` Service'ine edge bir Route (`redis-edge`) açın ve 6. adımdaki `nc --ssl` komutuyla `PING` gönderin. `+PONG` yerine ne geldi, yanıtı kim üretti? Edge ile passthrough arasındaki farkla açıklayın. Bitince Route'u silin.
3. Bu kez düz `redis` Service'ine passthrough bir Route (`redis-plain`) açın ve `openssl s_client` ile bağlanın. TLS el sıkışması (handshake) neden tamamlanmıyor; bağlantıyı router mı kapatıyor, Redis mi? Bitince Route'u silin.

## Temizlik

```bash
oc delete project i07-tcp
```

```bash
rm -f tls.crt tls.key
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete route redis-tls
```

```bash
oc delete -f starter/redis-tls.yaml -f starter/redis-nodeport.yaml -f starter/redis.yaml --ignore-not-found
```

```bash
oc delete secret redis-tls
```
