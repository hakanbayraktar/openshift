# LAB-02-04 — Portlar, HTTP ve TLS: `ss`, `curl`, `openssl`

Bu labda dinlenen portları `ss` ile listeler, yerel bir web sunucusu başlatıp `curl -v` çıktısını katmanlara ayırır, "connection refused" ile "timeout" farkını görür, gerçek bir sitenin TLS sertifikasını inceler ve kendinden imzalı bir sertifikayla kendi HTTPS sunucunuzu kurup güven sorununu çözersiniz.

| | |
|---|---|
| **Modül** | M02 — Ağ Temelleri |
| **Seviye** | Seviye 0 |
| **Süre** | ~25 dk |
| **Uyumlu ortamlar** | RHEL 10 makinesi (GCP VM / yerel VM / WSL2); yedek: `linux-lab` container |
| **Gerekli yetki** | Normal kullanıcı; Adım 1'de bütün süreçleri görmek için `sudo` |
| **Öğrenci başına ortam** | Kendi lab makinesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## Amaç

Bu lab sonunda:

- `ss` ile dinlenen TCP/UDP portlarını, dinleme adreslerini ve süreçleri **listeleyebileceksiniz**.
- `curl -v` çıktısında bağlantı kurma, HTTP isteği, durum kodu ve yanıt başlıklarını **ayırt edebileceksiniz**.
- `--resolve` ile `Host` başlığını DNS'e dokunmadan **test edebileceksiniz**.
- "Connection refused" ile "timeout" hatalarını **ayırt edip** her birinin ne anlama geldiğini **açıklayabileceksiniz**.
- `openssl s_client` ve `curl -v` ile bir sertifikanın konusunu, SAN'ını, veren kurumu ve geçerlilik tarihlerini **okuyabileceksiniz**.
- Kendinden imzalı bir sertifika **oluşturabilecek**, ona `--cacert` ile güvenmeyi ve ad uyuşmazlığı hatasını **gösterebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** 20 dk · **Temizlik:** 3 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-02-03` tamamlandı ve `/etc/hosts`'ta `M02-LAB` satırı kalmadı (`grep -c 'M02-LAB' /etc/hosts` → `0`).
- [ ] M02 ders notunun 5.6 (Portlar ve protokoller) ve 5.7 (HTTP/HTTPS ve TLS) bölümlerini okudunuz.
- [ ] M01'den: arka plan süreci başlatma (`&`) ve sonlandırma (`kill`, `pkill`).
- [ ] Araçlar: `ss`, `curl`, `openssl`, `python3`.
- [ ] Ön kontrol:

```bash
python3 --version
openssl version
curl --version | head -1
ss -tln | grep -E ':(8080|8443)\b' || echo "8080 ve 8443 boş"
```

Beklenen: Üç sürüm satırı ve `8080 ve 8443 boş`. Portlardan biri doluysa o portu kullanan programı kapatın veya eğitmeninize danışın.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 (yerel VM / GCP VM) | DOCUMENTED · GCP VM provası: geçti (2026-12-08) | GCP'de `ss -tn state established` çıktısında IAP ve metadata bağlantıları görünür (Adım 1). |
| WSL2 içinde RHEL | DOCUMENTED | Adım 5'teki zaman aşımı örneği Windows ağına bağlı olarak farklı bir hata verebilir. |
| `linux-lab` container | DOCUMENTED | Container içinde yalnızca container'ın süreçleri görünür (Adım 1'de `sshd` olmayabilir). `python3` ve `openssl`'in image'da bulunması doğrulanmalı. |

## Senaryo

Yolculuğun 5., 6. ve 7. duraklarındasınız: port, TLS ve HTTP. Önce makinenizde hangi kapıların açık olduğuna bakacak, sonra kendi küçük web sunucunuzu açıp `curl` ile konuşacaksınız. Ardından gerçek bir sitenin kimliğini kontrol edecek ve son olarak kendi sertifikanızı üretip OpenShift Local'da karşılaşacağınız "güvenilmeyen sertifika" durumunu önceden yaşayacaksınız.

Oluşturulacaklar: `~/m02-web/` (test sayfası), `~/m02-web.log`, `~/m02-tls/` (sertifika ve **özel anahtar**), `127.0.0.1:8080` (HTTP) ve `127.0.0.1:8443` (HTTPS) adreslerinde iki arka plan süreci. Temizlikte hepsi kaldırılır.

> **Uyarı:** İki sunucu da yalnızca `127.0.0.1` adresinde dinler; makinenin dışından erişilemez. Bir bulut sanal makinesinde test sunucularını `0.0.0.0`'da dinletmek, onları internete açmak anlamına gelebilir.

## Adımlar

### Adım 1 — Dinlenen portları listeleyin

```bash
sudo ss -tulnp
```

**Açıklama:** `ss` (socket statistics) soketleri listeler. `-t` TCP, `-u` UDP, `-l` yalnızca dinleyen (listening) soketler, `-n` port ve adresleri sayısal göster, `-p` soketi açan süreci göster. Başka kullanıcıların (ör. root) süreçlerini görmek için `sudo` gerekir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; sizinki farklı olabilir):**

```text
Netid State  Recv-Q Send-Q Local Address:Port Peer Address:PortProcess
udp   UNCONN 0      0          127.0.0.1:323       0.0.0.0:*    users:(("chronyd",pid=943,fd=4))
udp   UNCONN 0      0              [::1]:323          [::]:*    users:(("chronyd",pid=943,fd=5))
tcp   LISTEN 0      128          0.0.0.0:22        0.0.0.0:*    users:(("sshd",pid=2300,fd=7))
tcp   LISTEN 0      128             [::]:22           [::]:*    users:(("sshd",pid=2300,fd=8))
```

GCP'deki temiz bir RHEL 10.3 VM'inde dinleyen yalnızca bu dört soket vardır.

| Sütun | Anlamı |
|---|---|
| `Netid` | Protokol: `tcp` veya `udp`. |
| `State` | TCP'de `LISTEN` = bağlantı bekliyor. UDP bağlantısız olduğu için `UNCONN` görünür. |
| `Local Address:Port` | Hangi adreste ve portta dinlendiği. `0.0.0.0` / `[::]` = bütün arayüzler; `127.0.0.1` / `[::1]` = yalnızca makinenin kendisi. |
| `Peer Address:Port` | Dinleyen soketlerde karşı taraf henüz yoktur: `*`. |
| `Process` | Soketi açan program ve süreç numarası. |

Örnekte `sshd` 22 numaralı TCP portunda **bütün arayüzlerde** dinliyor (dışarıdan SSH ile bağlanabilmeniz bu sayede), saat eşitleme servisi `chronyd` ise 323 numaralı UDP portunda **yalnızca makinenin kendisinde** dinliyor. M01'de kurduğunuz bir web sunucusu hâlâ çalışıyorsa onu da (ör. 80 portunda) görürsünüz.

Şimdi kurulmuş bağlantılara bakın:

```bash
ss -tn state established
```

**Açıklama:** `state established` yalnızca kurulmuş TCP bağlantılarını gösterir.

**Örnek çıktı:**

```text
Recv-Q Send-Q   Local Address:Port    Peer Address:Port
0      0          10.128.0.5:22     198.51.100.7:53114
```

Bu, sizin SSH oturumunuzdur: yerel taraf 22 numaralı port, karşı taraf sizin bilgisayarınızın (NAT sonrası) adresi ve geçici bir port. README 5.6'daki "soket = IP + port" fikrinin canlı halidir.

> **Uyarı:** `Peer Address` sütununda genel IP adresiniz görünebilir. Bu çıktıyı paylaşmadan önce o adresi silin.

> **Not (GCP VM):** GCP'de bu liste tek satırdan uzundur. `gcloud compute ssh --tunnel-through-iap` ile bağlandıysanız 22 numaralı porta gelen bağlantıların karşı adresi sizin bilgisayarınız değil, Google'ın IAP aracılarıdır (`35.235.240.0/20` aralığı); IAP her oturum için birden çok bağlantı açabilir. Ayrıca `169.254.169.254:80` adresine giden bağlantılar GCP konuk ajanının metadata sunucusuyla konuşmasıdır (provada 15 SSH ve 5 metadata bağlantısı görüldü, 2026-12-08).

**Doğrulama:** `ss -tulnp` çıktısında en az bir `LISTEN` satırını okuyup "hangi program, hangi port, hangi adreste" sorusunu yanıtlayabiliyorsunuz.

### Adım 2 — Yerel bir HTTP sunucusu başlatın

Python'un yerleşik basit web sunucusunu kullanacaksınız. Önce bir test sayfası oluşturun, sonra sunucuyu arka planda başlatın:

```bash
mkdir -p ~/m02-web
echo '<h1>M02 test sayfasi</h1>' > ~/m02-web/index.html
python3 -m http.server 8080 --bind 127.0.0.1 --directory ~/m02-web > ~/m02-web.log 2>&1 &
sleep 1
ss -tlnp | grep ':8080'
```

**Açıklama:**

- `python3 -m http.server 8080` bulunduğu klasördeki dosyaları 8080 portundan HTTP ile sunar.
- `--bind 127.0.0.1` yalnızca makinenin kendisinden gelen bağlantıları kabul eder.
- `--directory ~/m02-web` sunulacak klasörü belirtir.
- `> ~/m02-web.log 2>&1` sunucunun ekrana yazacağı istek kayıtlarını bir dosyaya yönlendirir; `&` süreci arka plana alır.
- `sleep 1` sunucuya açılması için bir saniye verir. Kendi süreçlerinizi görmek için `ss -p`'de `sudo` gerekmez.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
LISTEN 0      5          127.0.0.1:8080      0.0.0.0:*    users:(("python3",pid=5259,fd=3))
```

**Doğrulama:** Çıktıda `127.0.0.1:8080` ve `python3` var.

### Adım 3 — `curl -v` ile konuşun ve çıktıyı katmanlara ayırın

```bash
curl -v http://127.0.0.1:8080/
```

**Açıklama:** `-v` (verbose) bağlantının her adımını gösterir. `*` ile başlayan satırlar `curl`'ün açıklamaları, `>` giden istek, `<` gelen yanıttır.

**Gerçek çıktı (RHEL 10.3, GCP VM, `curl-8.12.1`, Python 3.12.16, 2026-12-08):**

```text
*   Trying 127.0.0.1:8080...
* Connected to 127.0.0.1 (127.0.0.1) port 8080
* using HTTP/1.x
> GET / HTTP/1.1
> Host: 127.0.0.1:8080
> User-Agent: curl/8.12.1
> Accept: */*
>
* Request completely sent off
* HTTP 1.0, assume close after body
< HTTP/1.0 200 OK
< Server: SimpleHTTP/0.6 Python/3.12.16
< Date: Tue, 08 Dec 2026 06:32:50 GMT
< Content-type: text/html
< Content-Length: 26
< Last-Modified: Tue, 08 Dec 2026 06:32:49 GMT
<
<h1>M02 test sayfasi</h1>
* shutting down connection #0
```

`* HTTP 1.0, assume close after body` satırı, sunucu HTTP/1.0 ile yanıt verdiği için `curl`'ün bağlantıyı gövdeden sonra kapatacağını söyler.

Çıktıyı yedi durakla eşleyin (README 5.1):

| Satır(lar) | Durak | Açıklama |
|---|---|---|
| — | 2 (DNS) | Ad yerine doğrudan IP yazdığınız için DNS adımı yok. |
| `Trying …`, `Connected to …` | 5 (TCP) | Üçlü el sıkışma tamamlandı. |
| `> GET / HTTP/1.1` | 7 (HTTP isteği) | Yöntem `GET`, yol `/`, sürüm HTTP/1.1. |
| `> Host: 127.0.0.1:8080` | 7 | `Host` başlığı; adres yazdığınız için IP:port gönderildi. |
| `< HTTP/1.0 200 OK` | 7 (yanıt) | Durum kodu `200`. Python'un basit sunucusu HTTP/1.0 ile yanıt verir. |
| `< Content-type`, `< Content-Length` | 7 | Yanıt başlıkları: içerik türü ve boyutu (bayt). `26` = sayfadaki 25 karakter + `echo`'nun eklediği satır sonu. |
| Son satır | 7 | Yanıt gövdesi: sayfanın kendisi. |

Şimdi yalnızca durum kodunu alın; önce var olan, sonra var olmayan bir sayfa için:

```bash
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8080/
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8080/yok.html
```

**Açıklama:** `-s` sessiz çalışır, `-o /dev/null` gövdeyi atar, `-w '%{http_code}\n'` yalnızca durum kodunu yazar. Bu kalıp betiklerde ve sağlık kontrollerinde çok kullanılır.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
200
404
```

Yalnızca başlıkları görmek için `HEAD` yöntemini kullanın:

```bash
curl -I http://127.0.0.1:8080/
```

Sunucunun kayıt dosyasında bu isteklerin izini görün:

```bash
tail -n 4 ~/m02-web.log
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
127.0.0.1 - - [08/Dec/2026 06:32:50] "GET / HTTP/1.1" 200 -
127.0.0.1 - - [08/Dec/2026 06:32:50] code 404, message File not found
127.0.0.1 - - [08/Dec/2026 06:32:50] "GET /yok.html HTTP/1.1" 404 -
127.0.0.1 - - [08/Dec/2026 06:32:50] "HEAD / HTTP/1.1" 200 -
```

Sunucu tarafı da aynı hikâyeyi anlatıyor: istemci adresi, istek satırı, durum kodu. Son satır az önceki `curl -I` isteğidir; yöntemin `HEAD` olduğuna dikkat edin. (`tail -n 4` son dört satırı gösterdiği için Adım 3'ün başındaki `curl -v` isteğinin satırı listenin dışında kalır.)

**Doğrulama:** `curl -v` çıktısında TCP bağlantısını, istek satırını, `Host` başlığını ve durum kodunu gösterebiliyorsunuz; `200` ve `404` kodlarını aldınız.

### Adım 4 — `Host` başlığını DNS'siz test edin: `--resolve`

Bir adı DNS'e veya `/etc/hosts`'a eklemeden, yalnızca bu komut için bir IP'ye eşleyebilirsiniz:

```bash
curl -sv -o /dev/null --resolve shop.m02.test:8080:127.0.0.1 http://shop.m02.test:8080/ 2>&1 | grep -E '^(\* (Added|Connected)|> (GET|Host)|< HTTP)'
```

**Açıklama:**

- `--resolve shop.m02.test:8080:127.0.0.1`: "`shop.m02.test` adının 8080 portu için `127.0.0.1` kullan."
- `-sv` sessiz ama ayrıntılı; `curl` ayrıntıları standart hata akışına yazdığı için `2>&1` ile pipe'a yönlendirilir; `grep -E` yalnızca ilgili satırları süzer: `*` ile başlayan satırlardan yalnızca `Added` ve `Connected` olanları, giden istekten `GET` ve `Host` satırlarını, gelen yanıttan durum satırını (`< HTTP`). Desen bilerek bu kadar dar tutulmuştur; daha geniş bir desen `curl`'ün `* Host shop.m02.test:8080 was resolved.` gibi ek açıklama satırlarını da yakalar.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
* Added shop.m02.test:8080:127.0.0.1 to DNS cache
* Connected to shop.m02.test (127.0.0.1) port 8080
> GET / HTTP/1.1
> Host: shop.m02.test:8080
< HTTP/1.0 200 OK
```

Bağlantı `127.0.0.1`'e kuruldu, ama `Host` başlığı artık `shop.m02.test:8080`. Python'un basit sunucusu `Host` başlığına bakmaz; aynı sayfayı döner. OpenShift router'ı gibi ad tabanlı çalışan bir sunucu ise bu başlığa bakarak hangi uygulamaya gideceğine karar verir (README 5.7). M07'de bir `Route`'u DNS kaydı olmadan test ederken tam olarak bu komutu kullanacaksınız.

**Doğrulama:** Çıktıda `Host: shop.m02.test:8080` satırı var.

### Adım 5 — "Connection refused" ile "timeout" farkı

Önce kimsenin dinlemediği bir porta bağlanın:

```bash
time curl -sS http://127.0.0.1:8081/
```

**Açıklama:** `time` komutun ne kadar sürdüğünü ölçer. `-sS` ilerleme çubuğunu gizler ama hatayı gösterir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
curl: (7) Failed to connect to 127.0.0.1 port 8081 after 0 ms: Could not connect to server

real    0m0.007s
```

Son satırda "refused" kelimesi geçmez: `curl` 8.x bu hatayı `Could not connect to server` diye özetler (daha eski 8.x sürümlerinde `Couldn't connect to server`). Hatanın gerçekten "bağlantı reddedildi" olduğunu görmek için ayrıntılı çıktıya bakın:

```bash
curl -v http://127.0.0.1:8081/ 2>&1 | grep -i 'refused'
```

**Açıklama:** `-v` ayrıntıları standart hata akışına yazar; `2>&1` onu pipe'a yönlendirir; `grep -i 'refused'` büyük/küçük harf ayırmadan "refused" geçen satırı süzer.

**Örnek çıktı** (kaynak port ve satırın tam biçimi sürüme göre değişebilir):

```text
* connect to 127.0.0.1 port 8081 from 127.0.0.1 port 41862 failed: Connection refused
```

Şimdi yanıt vermeyen bir adrese bağlanın. `192.0.2.1` dokümantasyon için ayrılmış, internette yönlendirilmeyen bir adrestir (README 5.2); paketler yolda düşer:

```bash
time curl -sS --connect-timeout 5 http://192.0.2.1/
```

**Açıklama:** `--connect-timeout 5` bağlantının kurulması için en fazla 5 saniye bekler. Bu seçenek olmadan `curl` çok daha uzun bekleyebilir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
curl: (28) Connection timed out after 5002 milliseconds

real    0m5.011s
```

Mesajın metni `curl` sürümüne göre değişir (ör. `Failed to connect to 192.0.2.1 port 80 after 5002 ms: Timeout was reached`); önemli olan `(28)` kodu ve 5 saniyelik süredir.

| | Refused (`curl: (7)`) | Timeout (`curl: (28)`) |
|---|---|---|
| Süre | Anında | Zaman sınırı dolana kadar |
| Ne oldu? | Hedefe ulaşıldı; portta dinleyen yok, hedef RST ile reddetti | SYN'e hiç yanıt gelmedi |
| Nereye bakılır? | Sunucuda servis çalışıyor mu, doğru port ve adreste mi (`ss -tlnp`) | Adres doğru mu, rota var mı, güvenlik duvarı düşürüyor mu |

> **Not:** Bazı ağlarda ikinci komut zaman aşımı yerine anında `No route to host` (yine `curl: (7)`) verebilir: bu durumda yoldaki bir yönlendirici "bu adrese yol yok" diye haber vermiştir. Mesajı okumak, yalnızca hata koduna bakmaktan her zaman daha bilgilendiricidir.

**Doğrulama:** İki hatanın mesajını ve süresini tablonuza yazdınız ve hangisinin "servis sorunu", hangisinin "yol/güvenlik duvarı sorunu" işareti olduğunu söyleyebiliyorsunuz.

### Adım 6 — Gerçek bir sitenin TLS kimliğini inceleyin

Önce `curl -v` ile bir HTTPS isteğinin tamamına bakın:

```bash
curl -v -o /dev/null https://example.com/
```

Kendi çıktınızda şunları bulun (README 5.7'deki açıklamalı örnek):

1. `Host example.com:443 was resolved` ve `IPv4:` satırları → durak 2 (DNS)
2. `Connected to example.com (…) port 443` → durak 5 (TCP)
3. `TLS handshake` satırları ve `SSL connection using TLSv1.3 / …` → durak 6 (TLS)
4. `Server certificate:` altındaki `subject`, `subjectAltName`, `issuer`, `expire date` ve `SSL certificate verify ok` → sertifika doğrulandı
5. `> GET / HTTP/2` ve `> Host: example.com` → durak 7 (istek)
6. `< HTTP/2 200` → yanıt

Şimdi aynı sertifikayı `openssl` ile inceleyin:

```bash
openssl s_client -connect example.com:443 -servername example.com -brief < /dev/null
```

**Açıklama:**

- `openssl s_client` bir TLS istemcisidir; HTTP konuşmaz, yalnızca TLS bağlantısını kurar ve ayrıntılarını gösterir.
- `-connect AD:PORT` bağlanılacak adres; `-servername AD` TLS el sıkışmasında SNI olarak gönderilecek ad (aynı IP'de birden çok site olabileceği için önemlidir).
- `-brief` özet çıktı verir; `< /dev/null` el sıkışmasından sonra bağlantıyı hemen kapatır (yoksa komut sizden girdi bekler).

**Gerçek çıktı (RHEL 10.3, OpenSSL 3.5.9, 2026-12-08; değerler sizde farklı olabilir):**

```text
Connecting to 104.20.23.154
CONNECTION ESTABLISHED
Protocol version: TLSv1.3
Ciphersuite: TLS_AES_256_GCM_SHA384
Peer certificate: CN=example.com
Hash used: SHA256
Signature type: ecdsa_secp256r1_sha256
Verification: OK
Negotiated TLS1.3 group: X25519MLKEM768
DONE
```

`Negotiated TLS1.3 group: X25519MLKEM768`, anahtar değişiminde klasik X25519 ile kuantum sonrası ML-KEM algoritmasının birlikte kullanıldığını gösterir; RHEL 10'un OpenSSL 3.5 sürümü bunu varsayılan olarak dener. Bu labda yorumlamanız gerekmez. `-brief` çıktısı standart hataya (stderr) yazılır; pipe ile süzmek isterseniz `2>&1` ekleyin.

`Verification: OK`, sertifika zincirinin makinenizin güven deposundaki bir kök CA'ya kadar doğrulandığını gösterir.

Sertifikanın ayrıntılı alanlarını okuyun:

```bash
openssl s_client -connect example.com:443 -servername example.com < /dev/null 2>/dev/null \
  | openssl x509 -noout -subject -issuer -dates -ext subjectAltName
```

**Açıklama:** İlk komut sunucunun gönderdiği sertifikayı (PEM biçiminde) çıktıya yazar; `2>/dev/null` ayrıntı mesajlarını gizler. Satır sonundaki `\` komutun bir sonraki satırda devam ettiğini gösterir. İkinci komut, `openssl x509`, gelen sertifikayı çözümler: `-noout` sertifikanın kendisini yazdırmaz; `-subject`, `-issuer`, `-dates` ve `-ext subjectAltName` ilgili alanları yazdırır.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
subject=CN=example.com
issuer=C=US, O=SSL Corporation, CN=Cloudflare TLS Issuing ECC CA 3
notBefore=Nov 24 23:48:34 2026 GMT
notAfter=Feb 22 23:53:08 2027 GMT
X509v3 Subject Alternative Name:
    DNS:example.com, DNS:*.example.com
```

Tablonuza `subject`, SAN'daki adlar, `issuer` ve `notAfter` değerlerini yazın. SAN'da `*.example.com` gibi bir joker ad görürseniz, sertifika bir alt düzeydeki bütün adlar için geçerlidir; OpenShift'in `*.apps` alanı için kullanılan varsayılan sertifika da bu türdendir.

**Doğrulama:** Sertifikanın kime verildiğini, kimin imzaladığını ve ne zaman sona ereceğini kendi çıktınızdan söyleyebiliyorsunuz.

### Adım 7 — Kendi HTTPS sunucunuz: kendinden imzalı sertifika

#### 7a — Sertifika ve özel anahtar üretin

```bash
mkdir -p ~/m02-tls && chmod 700 ~/m02-tls
openssl req -x509 -newkey rsa:2048 -noenc -days 1 \
  -keyout ~/m02-tls/key.pem -out ~/m02-tls/cert.pem \
  -subj "/CN=localhost" -addext "subjectAltName=DNS:localhost,IP:127.0.0.1"
```

**Açıklama:**

- `chmod 700` klasöre yalnızca sizin erişmenizi sağlar; içine bir **özel anahtar** koyacaksınız.
- `openssl req -x509` bir sertifika isteği oluşturmak yerine doğrudan kendinden imzalı bir sertifika üretir.
- `-newkey rsa:2048` 2048 bitlik yeni bir RSA anahtar çifti oluşturur.
- `-noenc` özel anahtarı parolayla şifrelemez (lab için; gerçek ortamda anahtarlar korunur).
- `-days 1` sertifikayı 1 gün geçerli kılar.
- `-keyout` özel anahtarın, `-out` sertifikanın yazılacağı dosya.
- `-subj "/CN=localhost"` sertifikanın konusu; `-addext "subjectAltName=…"` sertifikanın geçerli olacağı adlar: `localhost` adı ve `127.0.0.1` adresi.

Komut anahtar üretirken ekrana `...+++++*..+...` gibi nokta ve artı işaretlerinden oluşan satırlar ve sonda `-----` yazar; bu, asal sayı aramasının ilerleme göstergesidir, hata değildir. `key.pem` dosyası kendiliğinden `-rw-------` (yalnızca siz) izinleriyle oluşur.

Sertifikayı inceleyin:

```bash
openssl x509 -in ~/m02-tls/cert.pem -noout -subject -issuer -dates -ext subjectAltName
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
subject=CN=localhost
issuer=CN=localhost
notBefore=Dec  8 06:32:55 2026 GMT
notAfter=Dec  9 06:32:55 2026 GMT
X509v3 Subject Alternative Name:
    DNS:localhost, IP Address:127.0.0.1
```

`subject` ile `issuer` aynı: sertifika kendi kendini imzalamış. Hiçbir CA bu kimliği onaylamadı.

#### 7b — HTTPS sunucusunu başlatın

```bash
openssl s_server -accept 127.0.0.1:8443 -cert ~/m02-tls/cert.pem -key ~/m02-tls/key.pem -www < /dev/null > ~/m02-tls/server.log 2>&1 &
sleep 1
ss -tlnp | grep ':8443'
```

**Açıklama:** `openssl s_server` basit bir TLS sunucusudur. `-accept 127.0.0.1:8443` yalnızca bu adreste ve portta dinler; `-cert` ve `-key` kullanılacak sertifika ve anahtar; `-www` her isteğe bağlantı bilgilerini içeren küçük bir HTML sayfasıyla yanıt verir. `< /dev/null` sürecin arka planda girdi beklememesini sağlar.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
LISTEN 0      4096       127.0.0.1:8443      0.0.0.0:*    users:(("openssl",pid=5293,fd=3))
```

#### 7c — Güven sorunu ve çözümü

Önce varsayılan ayarlarla bağlanın:

```bash
curl -sS https://localhost:8443/ -o /dev/null
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
curl: (60) SSL certificate problem: self-signed certificate
More details here: https://curl.se/docs/sslcerts.html
curl failed to verify the legitimacy of the server and therefore could not
establish a secure connection to it. To learn more about this situation and
how to fix it, please visit the webpage mentioned above.
```

Bağlantı kuruldu ve TLS el sıkışması başladı, ama `curl` sertifikayı makinenin güven deposundaki hiçbir CA'ya bağlayamadığı için durdu. Tarayıcıdaki "Bağlantınız gizli değil" uyarısının karşılığı budur.

Şimdi `curl`'e bu sertifikaya güvenmesini söyleyin:

```bash
curl -sS --cacert ~/m02-tls/cert.pem -o /dev/null -w '%{http_code}\n' https://localhost:8443/
```

**Açıklama:** `--cacert DOSYA` doğrulamada makinenin güven deposu yerine bu dosyadaki sertifika(lar)ı kullanır. Kendinden imzalı sertifika kendi CA'sı olduğu için doğrulama başarılı olur.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
200
```

> **Not:** `localhost` hem `::1` hem `127.0.0.1` adresine çözülür. `curl -v` ile bakarsanız `curl`'ün önce `[::1]:8443`'ü denediğini, orada dinleyen olmadığı için (`Connection refused`) `127.0.0.1:8443`'e geçtiğini görebilirsiniz. Adım 5'teki "refused"un küçük bir örneği.

#### 7d — Ad uyuşmazlığı

Aynı sunucuya, sertifikada **bulunmayan** bir adla bağlanın (`--resolve` ile adı yine `127.0.0.1`'e eşliyorsunuz):

```bash
curl -sS --cacert ~/m02-tls/cert.pem --resolve baska.m02.test:8443:127.0.0.1 https://baska.m02.test:8443/ -o /dev/null
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):** (son üç açıklama satırı kısaltıldı)

```text
curl: (60) SSL: no alternative certificate subject name matches target hostname 'baska.m02.test'
More details here: https://curl.se/docs/sslcerts.html
```

Sertifika güvenilir (`--cacert` verdiniz), ama `baska.m02.test` adı sertifikanın SAN listesinde yok. TLS yalnızca "bu sertifikayı güvendiğim biri imzaladı mı?" diye değil, "bu sertifika **bu ad** için mi?" diye de sorar.

Son olarak doğrulamayı tamamen kapatan seçeneği görün:

```bash
curl -sS -k --resolve baska.m02.test:8443:127.0.0.1 -o /dev/null -w '%{http_code}\n' https://baska.m02.test:8443/
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
200
```

> **Uyarı:** `-k` (`--insecure`) hem güven zincirini hem ad kontrolünü kapattı; artık ortadaki biri kendi sertifikasıyla araya girse bile `curl` fark etmez. Yalnızca bu tür bilinçli lab testlerinde kullanın. OpenShift Local'da ve `oc login --insecure-skip-tls-verify` seçeneğinde aynı uyarı geçerlidir (README 5.7).

**Doğrulama:** `curl: (60)` hatasını iki farklı nedenle (güvenilmeyen CA, ad uyuşmazlığı) aldınız ve `--cacert` ile `200` yanıtını aldınız.

## Doğrulama

Lab başarıyla tamamlandıysa:

- [ ] `ss -tulnp` çıktısında bir servisin protokolünü, portunu, dinleme adresini ve sürecini okuyabiliyorsunuz.
- [ ] `curl -v` çıktısında TCP bağlantısını, istek satırını, `Host` başlığını ve durum kodunu işaretlediniz; `200` ve `404` aldınız.
- [ ] `--resolve` ile `Host: shop.m02.test:8080` başlığını gönderdiniz.
- [ ] Kapalı port için anında `refused`, `192.0.2.1` için zaman aşımı (veya `No route to host`) aldınız ve farkı açıklayabiliyorsunuz.
- [ ] `example.com` sertifikasının konusunu, SAN'ını, veren kurumu ve bitiş tarihini yazdınız.
- [ ] Kendinden imzalı sertifikayla `curl: (60)` aldınız, `--cacert` ile `200` aldınız ve ad uyuşmazlığı hatasını gösterdiniz.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `OSError: [Errno 98] Address already in use` (`~/m02-web.log` içinde) | 8080 portunu başka bir süreç kullanıyor (önceki deneme dahil) | `ss -tlnp \| grep ':8080'` ile süreci bulun; kendi eski sunucunuzsa `pkill -f 'http.server 8080'` ve Adım 2'yi tekrarlayın. |
| `curl` 8080'e `curl: (7) … Could not connect to server` veriyor (`-v` ile `Connection refused`) | Sunucu başlamadı veya kapandı | `cat ~/m02-web.log` ile hatayı okuyun; `jobs` veya `ss -tlnp` ile sürecin yaşayıp yaşamadığına bakın. |
| `ss -tlnp` çıktısında `Process` sütunu boş | Başka bir kullanıcının süreci | `sudo ss -tlnp` kullanın. |
| `openssl s_client` komutu bitmiyor, imleç bekliyor | `< /dev/null` unutuldu; komut sizden girdi bekliyor | `Ctrl+C` ile çıkın ve komutu `< /dev/null` ile yeniden çalıştırın. |
| `openssl x509` "Could not find certificate" / "unable to load certificate" diyor | `s_client` bağlantı kuramadı (ağ, DNS veya proxy sorunu), bu yüzden pipe'a sertifika gelmedi | Önce `openssl s_client -connect example.com:443 -servername example.com -brief < /dev/null` ile bağlantıyı tek başına deneyin. |
| `openssl req` "Unknown option -noenc" diyor | Çok eski OpenSSL sürümü (3.0 öncesi) | `-noenc` yerine `-nodes` kullanın. RHEL 10'da OpenSSL 3.x bulunur. |
| `openssl s_server` başlamıyor, `server.log`'da "unable to bind socket" yazıyor | 8443 portu dolu | `ss -tlnp \| grep ':8443'`; eski süreci `pkill -f 's_server -accept 127.0.0.1:8443'` ile kapatın. |
| `curl --cacert …` yine `(60)` veriyor | Yanlış dosya verildi (ör. `key.pem`) veya sertifika 7a'dan sonra yeniden üretildi ama sunucu eski sertifikayla çalışıyor | `--cacert ~/m02-tls/cert.pem` yazdığınızdan emin olun; sertifikayı yenilediyseniz `s_server`'ı yeniden başlatın. |
| Adım 6'da `curl` beklenmedik bir adrese gidiyor veya zaman aşımına uğruyor | LAB-02-03'ten `/etc/hosts`'ta `example.com` satırı kaldı | `grep -n 'M02-LAB' /etc/hosts`; LAB-02-03 Adım 7c ile silin. |

## Temizlik

Arka plandaki iki sunucuyu durdurun ve oluşturulan dosyaları (özel anahtar dahil) silin:

```bash
pkill -f 'http.server 8080'
pkill -f 's_server -accept 127.0.0.1:8443'
rm -rf ~/m02-web ~/m02-web.log ~/m02-tls
```

**Açıklama:** `pkill -f DESEN` komut satırı desene uyan süreçlere sonlandırma sinyali (SIGTERM) gönderir. Desenler yalnızca bu labda başlattığınız iki süreci hedefleyecek kadar özeldir. `rm -rf` klasörleri içerikleriyle birlikte siler; `~/m02-tls` içindeki özel anahtar da silinir.

> **Uyarı (yıkıcı işlem):** `rm -rf` geri alınamaz. Komutu yazdığınız gibi, yalnızca bu üç yolla çalıştırın.

**Temizliği doğrulama:**

```bash
ss -tln | grep -E ':(8080|8443)\b' || echo "portlar boş"
ls -d ~/m02-web ~/m02-tls 2>/dev/null | wc -l
```

Beklenen: `portlar boş` ve `0`.

## Challenge

Rehbersiz ek görev:

1. `example.com` sunucusu kaç sertifikadan oluşan bir zincir gönderiyor? Zincirdeki her sertifikanın `subject` ve `issuer` değerini yazın ve hangisinin hangisini imzaladığını gösteren bir ok diyagramı çizin. Kök CA sertifikası zincirde var mı? Neden?
2. Kendinden imzalı sertifikanızı, `curl` `-k` olmadan ve yalnızca `--cacert` ile `https://shop.m02.test:8443/` adresine (`--resolve` kullanarak) `200` alacak şekilde yeniden üretin. Ne değiştirdiniz? Temizliği yeniden yapmayı unutmayın.

**İpucu 1:** `openssl s_client`'a sunucunun gönderdiği bütün sertifikaları yazdıran bir seçenek var (`man openssl-s_client` içinde "showcerts"). Çıktıdaki `s:` ve `i:` satırlarına bakın.
**İpucu 2:** Ad uyuşmazlığı hatası hangi alana bakılarak veriliyordu? 7a'daki `-addext` değerine virgülle yeni bir öğe eklenebilir.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1: 3 dk · Adım 2–3: 6 dk · Adım 4: 2 dk · Adım 5: 3 dk · Adım 6: 4 dk · Adım 7: 6 dk · Temizlik: 2 dk.
- **Atlanamaz:** Adım 4 (`Host` başlığı → Route'a hazırlık) ve Adım 5 (refused/timeout). Zaman daralırsa Adım 6'nın `openssl x509` kısmını demo olarak gösterin.
- **HTTP/1.0 sorusu:** Öğrenciler `curl`'ün `HTTP/1.1` isteyip `HTTP/1.0` yanıt aldığını fark edip sorabilir; Python'un basit sunucusunun varsayılanıdır, sorun değildir.
- **Özel anahtar disiplini:** 7a'da `chmod 700` ve temizlikteki silme işlemini vurgulayın. "Özel anahtar repoya girerse ne olur?" sorusunu sorun (M00'daki sır kuralı).
- **`-k` alışkanlığı:** Öğrencilerin hatayı `-k` ile "çözme" refleksi edinmemesi için 7d'nin sonundaki uyarıyı yüksek sesle okuyun.
- **Kurumsal proxy:** TLS'i inceleyen kurumsal proxy'lerin arkasında Adım 6'daki `issuer` kurumun kendi CA'sı olarak görünebilir. Bu, tartışma için iyi bir örnektir ("ortadaki biri" kurumun kendisidir).
- **Sınıf sorusu:** "Aynı IP'de onlarca site nasıl barınır?" sorusunu Adım 4'ten hemen önce sorun.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3, GCP VM (Adım 1–7, temizlik, challenge Görev 1–2). Yerel VM, WSL2 ve `linux-lab` yolları çalıştırılmadı. |
| Ürün sürümleri | `curl-8.12.1`, `openssl-3.5.9-1.el10_3`, Python 3.12.16, `iproute-7.0.0-2.el10` (`ss`) |
| Kanıt | `evidence/LAB-02-04.md` (VM provası; sahibin kendi çalıştırması değildir) |

## Kaynaklar

- Python `http.server` modülü — <https://docs.python.org/3/library/http.server.html> (2026-12-07)
- OpenSSL 3.x komut kılavuzları: `openssl-req`, `openssl-x509`, `openssl-s_client`, `openssl-s_server` — <https://docs.openssl.org/3.5/man1/> (2026-12-07)
- curl kılavuzu (`--resolve`, `--cacert`, `-k`, `-w`, `--connect-timeout`) — <https://curl.se/docs/manpage.html> (2026-12-07)
- curl SSL sertifika doğrulaması — <https://curl.se/docs/sslcerts.html> (2026-12-07)
- Dokümantasyon adresleri (`192.0.2.0/24`) — RFC 5737: <https://www.rfc-editor.org/rfc/rfc5737> (2026-12-07)
- CentOS Stream 10 depoları (`openssl` 3.5, `curl` 8.12, `python3` 3.12 sürümleri; örnek çıktılardaki sürümler buradan) — <https://mirror.stream.centos.org/10-stream/BaseOS/x86_64/os/Packages/> (2026-12-07)
