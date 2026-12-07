# M02 — Değerlendirme

Bu belge, M02 Ağ Temelleri modülünün öğrenme hedeflerini (H1–H7) ölçen soruları içerir. Cevaplar ve açıklamalar eğitmen dosyasındadır: `instructor/quiz-answers.md`.

**Süre:** ~45 dakika · **Soru sayısı:** 23
**Not:** Soru metninin başındaki "(H2)" gibi etiket, sorunun hangi öğrenme hedefini ölçtüğünü gösterir. Alt ağ hesaplarını önce elle yapın, sonra isterseniz `ipcalc` ile doğrulayın. Örnek çıktılar temsilidir; adresler dokümantasyon veya özel aralıklardandır.

## İçindekiler

- Bölüm A — Çoktan Seçmeli (7 soru)
- Bölüm B — Doğru / Yanlış, Gerekçesiyle (3 soru)
- Bölüm C — Komut Çıktısı Yorumlama (4 soru)
- Bölüm D — Komut Yazma (5 soru)
- Bölüm E — Alt Ağ Hesaplama (2 soru)
- Bölüm F — Sorun Giderme Senaryosu (2 soru)

---

## Bölüm A — Çoktan Seçmeli

**A1.** (H1) Aşağıdaki eşleşmelerden hangisi TCP/IP modelindeki katmanı ve tipik protokolü **doğru** verir?

- a) Taşıma katmanı: IP
- b) İnternet katmanı: TCP
- c) Taşıma katmanı: TCP ve UDP
- d) Bağlantı katmanı: DNS

**A2.** (H1) OpenShift'te bir `Route`, gelen isteği HTTP `Host` başlığına bakarak doğru uygulamaya iletir. Bu bileşen sektörde hangi katman numarasıyla anılır ve neden?

- a) L7; çünkü HTTP başlıklarını (uygulama katmanı verisini) okuyabilir.
- b) L4; çünkü yalnızca IP adresi ve porta bakar.
- c) L3; çünkü IP paketlerini yönlendirir.
- d) L2; çünkü MAC adreslerine göre çalışır.

**A3.** (H2) `192.168.10.77/26` adresinin ait olduğu alt ağın **ağ adresi** hangisidir?

- a) `192.168.10.0`
- b) `192.168.10.64`
- c) `192.168.10.76`
- d) `192.168.10.128`

**A4.** (H4) Bir uygulamanın `shop.example.test` adını hangi IP'ye çözdüğünü, `/etc/hosts` dosyasındaki satırlar da dahil olmak üzere görmek istiyorsunuz. Hangi komut doğru sonucu verir?

- a) `dig shop.example.test`
- b) `host shop.example.test`
- c) `getent ahosts shop.example.test`
- d) `dig +trace shop.example.test`

**A5.** (H5) Aşağıdakilerden hangisini bir DHCP sunucusu istemciye **vermez**?

- a) Varsayılan ağ geçidi
- b) DNS sunucusu adresi
- c) Kira (lease) süresi
- d) Hedef web sunucusunun TLS sertifikası

**A6.** (H6) `curl http://10.20.30.40:8080/` komutu **anında** `Failed to connect ... Connection refused` hatası veriyor. Bu en olası şekilde ne anlama gelir?

- a) Paketler yolda bir güvenlik duvarı tarafından sessizce düşürülüyor.
- b) DNS adı çözülemedi.
- c) Hedef makineye ulaşıldı ama 8080 portunda dinleyen bir program yok (makine bağlantıyı RST ile reddetti).
- d) Sunucunun TLS sertifikası süresi dolmuş.

**A7.** (H6) Bir `Route` adresine `curl -I` ile istek attığınızda `HTTP/1.1 503 Service Unavailable` alıyorsunuz. Bu durum ağ yolunun ve DNS'in sağlam olduğunu ve en olası sorunun nerede olduğunu gösterir?

- a) DNS kaydı yok; ad çözülemiyor.
- b) TCP üçlü el sıkışması tamamlanamıyor.
- c) İstek bir ara katmana (ör. router) ulaşmış, ama arkadaki uygulamaya ulaşamıyor veya uygulama hazır değil.
- d) İstemcinin varsayılan ağ geçidi yok.

---

## Bölüm B — Doğru / Yanlış (Gerekçesiyle)

Her ifade için "Doğru" veya "Yanlış" yazın ve **bir cümleyle gerekçelendirin**.

**B1.** (H3) `192.168.1.25` gibi özel bir adresle internete çıkan paketin kaynak adresi, ağ geçidindeki (modem veya bulut ağı) NAT sayesinde yolda değiştirilir.

**B2.** (H4) Bir DNS kaydını değiştirdiğinizde, TTL süresi dolmasa bile dünyadaki bütün çözümleyiciler hemen yeni değeri verir.

**B3.** (H7) Bir hedefe `ping` ile yanıt alamıyorsanız hedef makine kapalıdır veya ağ yolu kesiktir; sorun gidermeyi burada bitirebilirsiniz.

---

## Bölüm C — Komut Çıktısı Yorumlama

**C1.** (H3) Bir makinede `ip route` şu çıktıyı veriyor:

```text
default via 192.168.1.1 dev enp1s0 proto dhcp src 192.168.1.25 metric 100
192.168.1.0/24 dev enp1s0 proto kernel scope link src 192.168.1.25 metric 100
```

a) Varsayılan ağ geçidi nedir ve bu bilgi nereden öğrenilmiştir?
b) `192.168.1.77` adresine giden paket nasıl iletilir? `8.8.8.8` adresine giden paket nasıl iletilir?
c) `192.168.1.77` için iki kural da uyuyorsa çekirdek hangisini seçer ve neden?

**C2.** (H4) Aşağıdaki `dig example.com` çıktısının ilgili kısmını yorumlayın:

```text
;; ->>HEADER<<- opcode: QUERY, status: NOERROR, id: 41827
;; flags: qr rd ra; QUERY: 1, ANSWER: 2, AUTHORITY: 0, ADDITIONAL: 1

;; ANSWER SECTION:
example.com.            287     IN      A       104.20.23.154
example.com.            287     IN      A       172.66.147.243

;; SERVER: 169.254.169.254#53(169.254.169.254) (UDP)
```

a) Sorgu başarılı mı? Hangi alan söylüyor? Aynı sorgu `status: NXDOMAIN` ile dönseydi ne anlama gelirdi?
b) `287` neyi gösterir? Aynı sorguyu birkaç saniye sonra tekrarlarsanız bu değer büyük olasılıkla ne olur ve neden?
c) Yanıtı hangi çözümleyici verdi?

**C3.** (H6) Bir sunucuda `sudo ss -tlnp` şu çıktıyı veriyor (temsili, kısaltılmış):

```text
State   Recv-Q  Send-Q  Local Address:Port  Peer Address:Port  Process
LISTEN  0       5       127.0.0.1:8080      0.0.0.0:*         users:(("python3",pid=2211,fd=3))
LISTEN  0       128     0.0.0.0:22          0.0.0.0:*         users:(("sshd",pid=801,fd=7))
```

a) Hangi program hangi portu hangi adreste dinliyor?
b) Başka bir makineden `curl http://SUNUCU_IP:8080/` çalıştırırsanız ne olur ve neden? (Güvenlik duvarı sorun çıkarmıyor varsayın.)
c) Sunucudan kendisine `curl http://127.0.0.1:8080/` çalıştırırsanız ne beklersiniz?
d) 8080'in dışarıdan da erişilebilir olması için programın dinleme adresi ne olmalıdır ve bunun güvenlik açısından riski nedir?

**C4.** (H6, H1) Aşağıda `curl -v -o /dev/null https://example.com/` çıktısından seçilmiş satırlar var:

```text
* Host example.com:443 was resolved.
*   Trying 104.20.23.154:443...
* Connected to example.com (104.20.23.154) port 443
* TLSv1.3 (IN), TLS handshake, Certificate (11):
*  SSL certificate verify ok.
> GET / HTTP/2
> Host: example.com
< HTTP/2 200
```

a) Bu satırları bir web isteğinin yedi durağına eşleyin (2: DNS, 5: TCP bağlantısı, 6: TLS, 7: HTTP). Her satır hangi durağa aittir?
b) Sunucu kendinden imzalı bir sertifika sunsaydı hangi satırın yerine hangi hata görünürdü ve istek (`GET`) gönderilir miydi?

---

## Bölüm D — Komut Yazma

Yalnızca komutu yazın; modülde öğrendiğiniz araçları kullanın.

**D1.** (H3) Çekirdeğin `8.8.8.8` adresine paket gönderirken hangi ağ geçidini ve hangi arayüzü seçeceğini, paket göndermeden gösteren komutu yazın.

**D2.** (H4) Dört ayrı komut yazın:
a) `example.com` alan adının MX kaydını yalnızca değerleriyle (kısa biçimde) gösteren.
b) `8.8.8.8` adresinin ters (PTR) kaydını sorgulayan.
c) `example.com` için A kaydını doğrudan `8.8.8.8` çözümleyicisine soran.
d) `example.com` adının uygulamalar tarafından nasıl çözüldüğünü (`/etc/hosts` dahil) gösteren.

**D3.** (H6) İki komut yazın:
a) `http://127.0.0.1:8080/` adresinden gelen **yalnızca HTTP durum kodunu** yazdıran (gövde ve başlıklar ekrana basılmasın).
b) DNS kaydı henüz hazır olmayan `www.ornek.com` sitesini, `203.0.113.10` IP'sine yönlendirerek (doğru `Host` başlığı ve SNI ile) HTTPS üzerinden, ayrıntılı çıktıyla test eden.

**D4.** (H5) `enp1s0` arayüzünün DHCP'den aldığı bilgileri (adres, ağ geçidi, DNS vb.) NetworkManager üzerinden gösteren komutu yazın.

**D5.** (H6) Makinede dinlenen **TCP ve UDP** portlarını, sayısal olarak ve portları açan süreçlerle birlikte listeleyen komutu yazın.

---

## Bölüm E — Alt Ağ Hesaplama

**E1.** (H2) `192.168.50.200/27` için aşağıdakileri hesaplayın: blok boyu, ağ adresi, yayın adresi, ilk ve son kullanılabilir host, kullanılabilir host sayısı.

**E2.** (H2) Kısa yanıt verin:
a) `/21` ön ekinin noktalı ondalık maskesi nedir?
b) 50 host barındıracak bir alt ağ için en küçük ön ek hangisidir?
c) Bir `/20` bloğunun içine kaç tane `/24` alt ağ sığar?
d) `172.31.255.255` ve `172.32.0.1` adreslerinden hangisi özel (RFC 1918) aralıktadır?

---

## Bölüm F — Sorun Giderme Senaryosu

**F1.** (H7, H6) Bir meslektaşınız "Siteye erişemiyorum" diyor. `ping SUNUCU_IP` yanıt veriyor, `dig siteadi.test` doğru IP'yi gösteriyor, ama `curl http://siteadi.test:8080/` şu hatayı veriyor ve hata **saniyenin altında** geliyor:

```text
curl: (7) Failed to connect to siteadi.test port 8080 after 0 ms: Could not connect to server
```

a) Hangi katmanlar (IP, route, DNS) sağlam görünüyor; sorun nerede?
b) "Refused" ve "timeout" farkını kullanarak olası nedenleri sıralayın.
c) Sunucuda hangi iki komutla ilerlersiniz ve neye bakarsınız?

**F2.** (H7, H4) Bir kullanıcı "adresle açılmıyor ama IP ile açılıyor" diyor. Siz `dig shop.m02.test +short` ile `getent ahosts shop.m02.test` komutlarını çalıştırınca iki farklı IP görüyorsunuz: `dig` yeni IP'yi, `getent` eski IP'yi veriyor.

a) Bu fark nedenini nereye işaret eder?
b) Hangi dosyaya bakar ve ne yaparsınız?
c) Katmanlı teşhis sırasında bu sorun hangi durakta (1–7) ortaya çıkar?
