# M02 — Quiz Cevap Anahtarı

Bu belge `quiz.md` sorularının doğru cevaplarını, çeldiricilerin neden yanlış olduğunu, ilgili ders notu bölümünü ve lab adımını verir. **Öğrencilere dağıtılmaz.**

## Hedef kapsama özeti

| Hedef | Sorular |
|---|---|
| H1 — TCP/IP katmanları ve protokoller | A1, A2, C4 |
| H2 — CIDR, ağ/yayın adresi, host aralığı | A3, E1, E2 |
| H3 — varsayılan ağ geçidi, NAT, routing tablosu | B1, C1, D1 |
| H4 — `dig`, kayıt türleri, çözümleme zinciri | A4, B2, C2, D2, F2 |
| H5 — DHCP'nin verdiği bilgiler | A5, D4 |
| H6 — `ss`, `curl -v`, HTTP kodu, TLS | A6, A7, C3, C4, D3, D5, F1 |
| H7 — katmanlı teşhis | B3, F1, F2 |

Her hedef en az iki soruyla ölçülür. Puanlama önerisi: A, B soru başına 1 puan (B'de gerekçe dahil); C ve D alt maddeleriyle birlikte soru başına 2 puan; E1 ve E2 soru başına 3 puan; F soru başına 4 puan. Alt ağ hesabında sonuca ek olarak **gösterilen yöntem** (blok boyu, bloğun bulunması) puanlanır.

> **Not:** Örnek çıktılar temsilidir. Eğitmen, sınıfa vermeden önce komutları kendi lab makinesinde bir kez çalıştırmalıdır.

---

## Bölüm A — Çoktan Seçmeli

**A1. Doğru: c)** TCP ve UDP taşıma katmanı protokolleridir (veri birimi segment/datagram, adres türü port).
Çeldiriciler: a) IP internet katmanındadır; b) TCP taşıma katmanındadır, internet katmanında IP ve ICMP vardır; d) DNS uygulama katmanıdır, bağlantı katmanında Ethernet, Wi-Fi ve ARP yer alır.
Hedef: H1 · Ders notu 5.1 ("TCP/IP modelinin dört katmanı").

**A2. Doğru: a)** `Route` (Ingress Controller/router) HTTP başlıklarını okuyabildiği için L7 bileşenidir. `Service` ise IP ve porta göre çalıştığı için L4 düzeyindedir.
Çeldiriciler: b) L4 yük dengeleyici yalnızca IP ve porta bakar, `Route`'un yaptığı `Host` tabanlı yönlendirmeyi yapamaz; c) L3 yönlendirici yalnızca IP başlığına bakar; d) L2 anahtar (switch) MAC adresine bakar.
Hedef: H1 · Ders notu 5.1 ("OSI modeliyle eşleme", İpucu kutusu).

**A3. Doğru: b)** `192.168.10.64`.
`/26` → maske `255.255.255.192`; ilginç oktet 4; blok boyu 256 − 192 = 64; bloklar 0, 64, 128, 192; 77 `64–127` bloğuna düşer. Ağ adresi `192.168.10.64`, yayın adresi `192.168.10.127`, host sayısı 62.
Çeldiriciler: a) `/24` ile düşünenin cevabıdır; c) `.76`, 77'nin bir eksiğidir (alakasız); d) `.128`, bir sonraki bloğun başıdır.
Hedef: H2 · Ders notu 5.2 ("Örnek 1") · LAB-02-01 adım 6–7.

**A4. Doğru: c)** `getent ahosts shop.example.test`.
`getent`, uygulamaların kullandığı sistem çağrısıyla (`getaddrinfo`) çözümler ve `/etc/nsswitch.conf` sırasını (önce `/etc/hosts`, sonra DNS) izler. `dig` ve `host` doğrudan DNS sunucusuna sorar, `/etc/hosts`'a bakmaz.
Çeldiriciler: a) ve b) `/etc/hosts` satırını göstermez; d) `dig +trace` kökten yetkili sunucuya zinciri izler, yine DNS'tir.
Hedef: H4 · Ders notu 5.4 ("Makinenizdeki DNS dosyaları", uyarı kutusu) · LAB-02-03.

**A5. Doğru: d)** TLS sertifikasını web sunucusu sunar; DHCP ile ilgisi yoktur. DHCP IP adresi, ağ maskesi, varsayılan ağ geçidi, DNS sunucuları, alan adı/arama listesi ve kira süresi verir.
Çeldiriciler: a), b), c) DHCP'nin verdiği bilgilerdir.
Hedef: H5 · Ders notu 5.5 ("DHCP'nin verdiği bilgiler") · LAB-02-01 adım 2–4.

**A6. Doğru: c)** Anında gelen `Connection refused`, hedef makineye ulaşıldığını ama o portta dinleyen program olmadığını gösterir; makine bağlantıyı RST ile reddeder. Ağ yolu çalışıyor, sorun servistedir (durmuş, yanlış port veya yalnızca `127.0.0.1`'de dinliyor).
Çeldiriciler: a) sessizce düşürme **timeout** üretir ve bekletir; b) DNS hatası `Could not resolve host` (curl 6) verir, burada IP ile bağlanılıyor; d) sertifika sorunu bağlantı kurulduktan sonra TLS aşamasında görülür (curl 60).
Hedef: H6 · Ders notu 5.6 ("Üçlü el sıkışma ve iki farklı hata") · LAB-02-04 adım 5.

**A7. Doğru: c)** `502`, `503`, `504` çoğu zaman bir ara katmanın (yük dengeleyici, ters vekil sunucu, OpenShift router) arkadaki uygulamaya ulaşamadığını gösterir. İstek HTTP yanıtı alındığı için DNS, TCP ve (varsa) TLS aşamaları geçilmiştir.
Çeldiriciler: a) DNS sorunu HTTP yanıtı gelmeden önce kesilir; b) yanıt geldiyse TCP el sıkışması tamamlanmıştır; d) ağ geçidi olmasaydı sunucuya hiç ulaşılamazdı.
Hedef: H6 · Ders notu 5.7 ("Durum kodu aileleri", İpucu kutusu).

---

## Bölüm B — Doğru / Yanlış

**B1. Doğru.** Özel adresler (RFC 1918) internette yönlendirilmez; ağ geçidi paketin kaynak adresini (ve gerekirse portunu) kendi genel adresiyle değiştirir (SNAT/maskeleme) ve eşleşmeyi bağlantı izleme tablosunda tutar; yanıt gelince hedef adresi geri çevirir.
Hedef: H3 · Ders notu 5.2 (özel aralıklar), 5.3 ("NAT: adresi yolda değiştirmek") · LAB-02-02.

**B2. Yanlış.** Çözümleyiciler yanıtı TTL süresi boyunca önbellekte tutar; TTL dolana kadar eski değeri vermeye devam edebilirler. "Kaydı değiştirdim ama herkes hâlâ eski adresi görüyor" şikâyetinin nedeni budur; planlı değişiklikten önce TTL düşürülür. `NXDOMAIN` yanıtı da önbelleğe alınır (olumsuz önbellek).
Hedef: H4 · Ders notu 5.4 ("TTL ve önbellek") · LAB-02-03.

**B3. Yanlış.** Pek çok sunucu ve ağ ICMP'yi engeller; `ping` yanıt vermiyor diye hedef kapalı değildir. 3. adımda `ping` başarısızsa 4. adımı (port, `curl -v`) yine de denemek gerekir. `ping` başarısız ama `curl` başarılıysa ağ çalışıyordur.
Hedef: H7 · Ders notu 11 (Not kutusu, sorun tablosu).

---

## Bölüm C — Komut Çıktısı Yorumlama

**C1.**
a) Varsayılan ağ geçidi `192.168.1.1`; `proto dhcp` bu rotanın DHCP'den öğrenildiğini gösterir (arayüz `enp1s0`, kaynak adres `192.168.1.25`).
b) `192.168.1.77`, kendi alt ağınızdadır (`192.168.1.0/24`, `scope link`): ağ geçidi kullanılmaz; hedefin MAC adresi ARP ile öğrenilir ve çerçeve doğrudan ona gönderilir. `8.8.8.8` hiçbir özel kurala uymaz; `default` kuralıyla `192.168.1.1` ağ geçidine gönderilir (ağ geçidinin MAC adresi ARP ile bulunur, IP başlığındaki hedef `8.8.8.8` olarak kalır).
c) `/24` kuralı seçilir: çekirdek **en uzun ön ekli** (en özel) kuralı seçer (longest prefix match); `default` `/0`'dır.
Hedef: H3 · Ders notu 5.3 ("Routing tablosunu okumak") · LAB-02-02 adım 1–6.

**C2.**
a) `status: NOERROR` sorgunun başarılı olduğunu gösterir. `NXDOMAIN` "böyle bir ad yok" demektir (ad yazım hatalı veya kayıt yok). Karıştırılmaması gereken: `SERVFAIL` çözümleyicinin yanıt üretemediğini gösterir.
b) `287` yanıtın **TTL** değeridir (saniye): çözümleyici yanıtı bu süre daha önbellekte tutabilir. Tekrarlanan sorgu çözümleyicinin önbelleğinden gelirse TTL azalarak gelir (ör. `277`), çünkü yanıt yetkili sunucudan değil önbellekten verilmektedir; önbellek süresi dolunca yeniden artar.
c) `SERVER` satırı: `169.254.169.254#53` (örnekte GCP VM'in metadata/çözümleyici sunucusu). Ayrıca `ANSWER: 2` iki `A` kaydı geldiğini, `ra` bayrağı sunucunun özyineleme yapabildiğini gösterir.
Hedef: H4 · Ders notu 5.4 ("`dig` çıktısını okumak", "TTL ve önbellek") · LAB-02-03 adım 2–6.

**C3.**
a) `python3` süreci (PID 2211) `127.0.0.1:8080` adresinde dinliyor; `sshd` (PID 801) `0.0.0.0:22` üzerinde, yani tüm arayüzlerde dinliyor.
b) `Connection refused`: 8080 yalnızca `127.0.0.1` (geri döngü) adresinde dinlediği için sunucunun dış adresindeki 8080'e gelen bağlantıyı kabul eden program yoktur; makine RST ile reddeder. Bu, "uygulama içeride çalışıyor ama dışarıdan erişilemiyor" sorununun en sık nedenidir.
c) Çalışır; geri döngü adresine aynı makineden bağlanılıyordur (`HTTP 200` veya uygulamanın yanıtı).
d) `0.0.0.0:8080` (tüm arayüzler) veya sunucunun belirli bir IP'si. Risk: servis bütün ağa (bulut VM'de internete) açılır; test servislerini `127.0.0.1`'de tutmak güvenli varsayılandır.
Hedef: H6 · Ders notu 5.6 ("Dinleme adresi: `0.0.0.0` mı, `127.0.0.1` mi?") · LAB-02-04 adım 1, 2 ve 5; LAB-02-05.

**C4.**
a) Eşleme:
- `* Host example.com:443 was resolved.` → **Durak 2** (DNS).
- `*   Trying 104.20.23.154:443...` ve `* Connected to ... port 443` → **Durak 5** (TCP bağlantısı, üçlü el sıkışma).
- `* TLSv1.3 (IN), TLS handshake, Certificate (11):` ve `* SSL certificate verify ok.` → **Durak 6** (TLS el sıkışması, sertifika doğrulama).
- `> GET / HTTP/2`, `> Host: example.com` ve `< HTTP/2 200` → **Durak 7** (HTTP isteği ve yanıtı).
b) `* SSL certificate verify ok.` satırı yerine `curl: (60) SSL certificate problem: self-signed certificate` hatası görünür (durak 6'da). Doğrulama başarısız olduğu için `GET` isteği **gönderilmez**; bağlantı HTTP aşamasına geçmeden kesilir. `curl -k` doğrulamayı kapatır; kalıcı çözüm değildir, doğrusu CA'yı `--cacert` ile göstermektir.
Hedef: H6, H1 · Ders notu 5.7 ("`curl -v` çıktısını katmanlara ayırmak"), 5.1 · LAB-02-04 adım 3 ve 6–7.

---

## Bölüm D — Komut Yazma

**D1.**
```bash
ip route get 8.8.8.8
```
Çıktıda `via` (ağ geçidi), `dev` (arayüz) ve `src` (kaynak adres) okunur. Kısmi puan: yalnızca `ip route` yazılmışsa tablo gösterilir ama belirli bir hedef için karar sorgulanmaz.
Hedef: H3 · Ders notu 5.3 · LAB-02-02.

**D2.**
```bash
dig +short example.com MX      # a
dig -x 8.8.8.8                 # b (+short de kabul edilir)
dig @8.8.8.8 example.com A     # c
getent ahosts example.com      # d
```
(c için `dig +short @8.8.8.8 example.com A` de doğrudur.) d) şıkkında `dig` ve `host` yanlış cevaptır: ikisi de `/etc/hosts`'a bakmaz.
Hedef: H4 · Ders notu 5.4, 5.8 · LAB-02-03.

**D3.**
```bash
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8080/
curl -v --resolve www.ornek.com:443:203.0.113.10 https://www.ornek.com/
```
`-s` ilerleme göstergesini, `-o /dev/null` gövdeyi gizler, `-w '%{http_code}\n'` yalnızca durum kodunu yazar. `--resolve ad:port:IP` o komut için DNS'i atlayıp adı verilen IP'ye eşler; `curl` yine doğru `Host` başlığını ve SNI'yi gönderir. (İkinci komut dokümantasyon adresine bağlanmaya çalışır; yalnızca sözdizimi sorulmaktadır.)
Hedef: H6 · Ders notu 5.7 ("`Host` başlığı"), 5.8 · LAB-02-04 adım 2–4.

**D4.**
```bash
nmcli -f DHCP4 device show enp1s0
```
RHEL 10'da DHCP istemcisi NetworkManager'ın içindedir; `dhclient` (`dhcp-client` paketi) kaldırılmıştır, bu yüzden `dhclient` yazan cevap yanlıştır. Çıktıda `ip_address`, `routers`, `domain_name_servers`, `expiry` gibi alanlar görülür.
Hedef: H5 · Ders notu 5.5 (Not kutusu) · LAB-02-01 adım 2–4.

**D5.**
```bash
sudo ss -tulnp
```
`-t` TCP, `-u` UDP, `-l` yalnızca dinleyenler, `-n` sayısal, `-p` süreç (başka kullanıcıların süreçleri için `sudo`). `netstat` eski araçtır, RHEL'de varsayılan kurulu değildir.
Hedef: H6 · Ders notu 5.8 · LAB-02-04 adım 1.

---

## Bölüm E — Alt Ağ Hesaplama

**E1.** `192.168.50.200/27`
1. `/27` → maske `255.255.255.224`; ilginç oktet 4 (değeri 224).
2. Blok boyu: 256 − 224 = **32**.
3. Bloklar: 0, 32, 64, 96, 128, 160, **192**, 224. 200, `192–223` bloğuna düşer.
4. Sonuç:

| Alan | Değer |
|---|---|
| Ağ adresi | `192.168.50.192` |
| İlk kullanılabilir host | `192.168.50.193` |
| Son kullanılabilir host | `192.168.50.222` |
| Yayın adresi | `192.168.50.223` |
| Kullanılabilir host sayısı | 2^5 − 2 = **30** |

Doğrulama: `ipcalc 192.168.50.200/27`. Yaygın hata: bloğu 200'den başlatıp (200–231) saymak veya host sayısından 2 çıkarmayı unutmak.
Hedef: H2 · Ders notu 5.2 (alıştırma 1) · LAB-02-01 adım 6–7.

**E2.**
a) `255.255.248.0` (3. oktette 256 − 8 = 248; blok boyu 8).
b) `/26` (2^6 − 2 = 62 ≥ 50; `/27` yalnızca 30 host verir).
c) 16 (`/20` → `/24`: 2^(24−20) = 16).
d) `172.31.255.255` özeldir (`172.16.0.0/12` aralığı `172.16.0.0`–`172.31.255.255`). `172.32.0.1` aralığın dışındadır, genel adrestir.
Hedef: H2 · Ders notu 5.2 ("Hızlı CIDR tablosu", "Özel ve özel amaçlı adres aralıkları", alıştırma seti).

---

## Bölüm F — Sorun Giderme Senaryosu

**F1.**
a) `ping` yanıt veriyor: IP ve routing çalışıyor (durak 1, 3–4). `dig` doğru IP'yi gösteriyor: DNS çalışıyor (durak 2). Sorun 5. duraktadır: TCP portu 8080.
b) Anında gelen `Connection refused`: hedefe ulaşıldı, o portta dinleyen program yok. Olası nedenler: servis durmuş, yanlış port, servis yalnızca `127.0.0.1`'de dinliyor. **Timeout** olsaydı ağ yolu veya güvenlik duvarını şüphelenirdik; "refused hızlı gelir, timeout bekletir".
c) Sunucuda: `ss -tlnp` (veya `sudo ss -tlnp`) ile 8080'in dinlenip dinlenmediğine, hangi adreste (`127.0.0.1` mi `0.0.0.0` mı) dinlendiğine bakılır; `systemctl status SERVİS` ile servisin çalıştığı doğrulanır. Çözüm sonrası `curl -s -o /dev/null -w '%{http_code}\n' URL` ile durum kodu kontrol edilir. `ss`/`curl` seçenekleri modülde anlatılan biçimle yazılmalıdır.
Hedef: H7, H6 · Ders notu 5.6, 11 ("Üç klasik durum", sorun tablosu) · LAB-02-05.

> **Not:** LAB-02-05 challenge çözümü bu belgede verilmez; `instructor/challenge-solutions.md` dosyasındadır. Bu soru, aynı teşhis mantığını ayrı bir örnekle ölçer.

**F2.**
a) `dig` doğrudan DNS'e sorar, `getent ahosts` sistem çözümleyicisini kullanır ve önce `/etc/hosts`'a bakar (`/etc/nsswitch.conf`: `hosts: files dns ...`). İki sonucun farklı olması, `/etc/hosts` dosyasında **eski bir satır** unutulduğunu gösterir; uygulamalar bu satırı kullanır, DNS yeni IP'yi verir.
b) `/etc/hosts` (örn. `grep shop.m02.test /etc/hosts`); önce yedek alınır, sonra ilgili satır silinir (`sudo` gerekir). Düzelttikten sonra `getent ahosts shop.m02.test` çıktısının `dig` ile aynı olduğu doğrulanır.
c) **Durak 2** (ad çözümleme). Teşhis akışında 2. adım ("Ad çözülüyor mu? `getent ahosts AD` · `dig AD`"): "yanlış IP" dalı DNS veya `/etc/hosts` sorununa gider.
Hedef: H7, H4 · Ders notu 5.4 (uyarı kutusu), 11 ("IP ile açılıyor, adla açılmıyor") · LAB-02-03 adım 7.

---

## Genel değerlendirme notları (eğitmen)

- **En sık yanlış kavramlar:** `dig` ile `getent`'in `/etc/hosts` konusundaki farkı (A4, F2); refused ile timeout (A6, F1); `ping` yanıtı yoksa hedefin kapalı sanılması (B3); bloğu ağ adresinden değil adresin kendisinden başlatmak (A3, E1); `0.0.0.0` ile `127.0.0.1` dinleme farkı (C3).
- **Eşik önerisi:** 23 sorudan puanlamaya göre en az %70; her hedeften en az bir doğru cevap. Eşiğin altındaki öğrenciye zayıf kaldığı hedefin labını tekrarlatın (hedef–lab tablosu: README bölüm 2).
- **Sorun giderme (F)** puanlamasında sonuçtan çok **sıra**ya bakın: IP → route → DNS → port → HTTP/TLS.
