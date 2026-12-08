# M02 — Ağ Temelleri

Bu ders notu, OpenShift'i anlamak için gereken ağ temellerini sıfırdan anlatır: bir web isteğinin bilgisayarınızdan çıkıp bir sunucuya ulaşana kadar geçtiği her durağı (IP adresi, alt ağ, yönlendirme, NAT, DNS, DHCP, port, HTTP ve TLS) tek tek inceler ve "siteye erişemiyorum" sorununu katman katman teşhis etmeyi öğretir.

> **Seviye:** Seviye 0 — Ön Hazırlık · **Süre:** ~4 saat (teori 120 dk + lab 120 dk) · **Durum:** DOCUMENTED · VM provası: geçti (2026-12-08)
> **Uyumlu ortamlar:** RHEL 10 makinesi (GCP VM, yerel sanal makine veya WSL2; RHEL uyumlu 10 sürümleri de olur) · yedek yol: `linux-lab` container · LAB-02-01'in bir bölümü için kendi bilgisayarınız (Windows / macOS / Linux)
> **Gerekli yetki:** Lab makinesinde `sudo` (paket kurma, `/etc/hosts` düzenleme, Podman ağı); kendi bilgisayarınızda normal kullanıcı. OpenShift yetkisi gerekmez.
> **Ön koşul modüller:** M00, M01

## İçindekiler

1. [Genel Bakış](#1-genel-bakış)
2. [Öğrenme Hedefleri](#2-öğrenme-hedefleri)
3. [Ön Koşullar](#3-ön-koşullar)
4. [Terimler](#4-terimler)
5. [Konu Anlatımı](#5-konu-anlatımı)
   - 5.1 TCP/IP modeli ve bir web isteğinin yolculuğu · 5.2 IP adresleme ve subnetting · 5.3 Routing ve NAT · 5.4 DNS · 5.5 DHCP · 5.6 Portlar ve protokoller · 5.7 HTTP/HTTPS ve TLS'e giriş · 5.8 Gözlem araçları · 5.9 Bulutta ağ: GCP VPC notu · 5.10 Bu modül ve RHCSA
6. [Mimari](#6-mimari)
7. [Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu](#7-desteklenen--desteklenmeyen-yapılandırmalar-ve-sürüm-uyumu)
8. [Uygulamalı Çalışma](#8-uygulamalı-çalışma)
9. [Günlük Operasyon, Güvenlik, Performans, Yüksek Erişilebilirlik, Yedekleme](#9-günlük-operasyon-güvenlik-performans-yüksek-erişilebilirlik-yedekleme)
10. [Otomasyon](#10-otomasyon)
11. [Sık Karşılaşılan Sorunlar ve Sorun Giderme](#11-sık-karşılaşılan-sorunlar-ve-sorun-giderme)
12. [Gerçek Hayat Senaryosu](#12-gerçek-hayat-senaryosu)
13. [Mini Proje](#13-mini-proje)
14. [Değerlendirme](#14-değerlendirme)
15. [Kaynaklar](#15-kaynaklar)
16. [Kabul Kriterleri ve Doğrulama Durumu](#16-kabul-kriterleri-ve-doğrulama-durumu)

---

## 1. Genel Bakış

OpenShift'te karşılaşacağınız sorunların büyük bölümü uygulamanın kendisinden değil, ağdan kaynaklanır: bir adres çözümlenmez, bir port yanlış yazılmıştır, bir sertifikaya güvenilmez ya da uygulama yanlış adreste dinler. OpenShift'in `Service`, `Route` ve kurulum (M18) konuları, bu modülde öğreneceğiniz temellerin üzerine kurulur. Bu temeli sağlam atmazsanız ileride her hata mesajı size yabancı gelir.

Bu modülün omurgası tek bir sorudur: **Tarayıcınıza `https://example.com` yazdığınızda ne olur?** Bölüm 5.1 bu yolculuğu yedi durağa ayırır; sonraki her bölüm bir durağı ayrıntılı anlatır. Modülün sonunda aynı yolculuğu tersten, yani bir arıza anında "nerede koptu?" sorusuyla izleyeceksiniz.

> **Not:** Bu modül bir ağ uzmanlığı kursu değildir. VLAN, köprü (bridge), bağ (bonding), MTU, sanal IP (VIP) ve yük dengeleyici (load balancer) konularının yalnızca adları geçer; ayrıntıları M12'dedir.

## 2. Öğrenme Hedefleri

Bu modülün sonunda katılımcı:

- **H1** — TCP/IP modelinin katmanlarını ve her katmandaki tipik protokolü **açıklayabilir**.
- **H2** — CIDR gösterimindeki bir adres için ağ adresini, yayın adresini ve kullanılabilir host aralığını **hesaplayabilir**.
- **H3** — Bir paketin varsayılan ağ geçidi ve NAT üzerinden izlediği yolu **açıklayabilir**; routing tablosunu **yorumlayabilir**.
- **H4** — `dig` ile A, AAAA, CNAME, MX, TXT, NS, PTR kayıtlarını **sorgulayabilir**; DNS çözümleme zincirini **açıklayabilir**.
- **H5** — DHCP'nin bir istemciye hangi bilgileri verdiğini **listeleyebilir** ve kendi makinesinde **gösterebilir**.
- **H6** — Dinlenen portları `ss` ile **listeleyebilir**; `curl -v` çıktısından HTTP isteğini, yanıt kodunu ve TLS el sıkışmasını **ayırt edebilir**.
- **H7** — "Siteye erişemiyorum" sorununu katman katman (IP → route → DNS → port → HTTP/TLS) **teşhis edebilir**.

### Hedef izlenebilirlik tablosu

| Hedef | Ders notu | Lab adımı | Quiz | Mini proje |
|---|---|---|---|---|
| H1 | 5.1 | — (sınıf sorusu); `LAB-02-04` Adım 3 (katmanları çıktıda ayırma) | `quiz.md` | Yolculuk raporu |
| H2 | 5.2 | `LAB-02-01` Adım 5–6 | `quiz.md` | — |
| H3 | 5.3 | `LAB-02-02` Adım 1–6 | `quiz.md` | Kendi IP ve ağ geçidiniz |
| H4 | 5.4 | `LAB-02-03` Adım 2–6 | `quiz.md` | DNS yanıtı ve TTL |
| H5 | 5.5 | `LAB-02-01` Adım 2–4 | `quiz.md` | — |
| H6 | 5.6, 5.7 | `LAB-02-04` Adım 1–7 | `quiz.md` | Port, sertifika, durum kodu |
| H7 | 11 | `LAB-02-05` | `quiz.md` | — |

## 3. Ön Koşullar

- **Bilgi:** M00 (çalışma ortamı) ve M01 (Linux temelleri). M01'den özellikle şunlara ihtiyacınız olacak: shell'de komut çalıştırma, pipe (`|`) ve `grep`, `sudo`, arka plan süreçleri (`&`, `jobs`, `kill`), metin dosyası düzenleme ve SSH ile bir makineye bağlanma.
- **Ortam (ana yol):** RHEL 10 çalışan bir makine ve bu makinede `sudo` yetkisi. Kurs sahibinin ortamı GCP üzerinde, Google'ın kullandıkça öde (pay-as-you-go, PAYG) imajından (`rhel-cloud/rhel-10`, RHEL 10.3) açılmış bir sanal makinedir; öğrenciler yerel bir RHEL 10 (veya AlmaLinux, Rocky Linux, CentOS Stream gibi RHEL uyumlu 10 sürümü) sanal makinesi, WSL2 içinde RHEL ya da kendi GCP sanal makinesini kullanabilir. **Abonelik kaydı ortama göre değişir:** GCP'nin PAYG RHEL imajında RHEL lisans bedeli makinenin kullanım ücretine dahildir ve paket depoları Google'ın RHUI (Red Hat Update Infrastructure) sunucularından gelir; bu yüzden `subscription-manager` ile kayıt **yapılmaz**. Kendi aboneliğinizi getirdiğiniz (bring your own subscription, BYOS) bir bulut imajında veya yerel bir RHEL sanal makinesinde ise paket kurabilmek için sistemi ücretsiz Red Hat Developer Subscription ile kaydetmeniz gerekir (M00 ve ortam kılavuzu). AlmaLinux, Rocky Linux ve CentOS Stream kayıt gerektirmez.
- **Ortam (yedek yol):** M00'da hazırladığınız `linux-lab` container'ı. Container yolunda bazı adımlar farklı davranır; her labda "Container yolunda farklılıklar" kutusu bulunur.
- **Araçlar:** Lab makinesinde şu paketler gerekir. Çoğu RHEL 10'da hazır gelir; eksikleri şöyle kurarsınız:

```bash
sudo dnf install -y bind-utils traceroute ipcalc iputils iproute openssl python3
```

**Açıklama:** `dnf install -y` paketleri onay sormadan kurar. `bind-utils` paketi `dig` ve `host` komutlarını; `iputils` `ping` ve `tracepath` komutlarını; `iproute` `ip` ve `ss` komutlarını; `traceroute` aynı adlı komutu; `ipcalc` alt ağ hesap makinesini sağlar. `curl` listede yoktur, çünkü RHEL 10'da temel sistemin parçası olarak her zaman kuruludur. Paket adları CentOS Stream 10 ve UBI 10 depolarında kontrol edilmiştir (2026-12-07). Komut RHEL 10.3 GCP PAYG sanal makinesinde (RHUI depoları) aynen çalıştı (2026-12-08): GCP imajında `iputils`, `iproute` ve `python3` hazır gelir; `bind-utils`, `traceroute`, `ipcalc` ve `openssl` komut satırı aracı kurulu gelmez.

Kurulumu doğrulayın:

```bash
for c in ip ss ping tracepath dig host curl openssl ipcalc python3; do command -v "$c" >/dev/null && echo "OK   $c" || echo "EKSİK $c"; done
```

**Açıklama:** Döngü her komut adı için `command -v` çalıştırır; komut bulunursa `OK`, bulunmazsa `EKSİK` yazar. Bütün satırlarda `OK` görmelisiniz.

- **Hesap/abonelik:** Ücretli bir şey gerekmez. GCP sanal makinesi kullanıyorsanız onun maliyeti M00'da açıklanan kurallara tabidir; bu modül yeni bir bulut kaynağı oluşturmaz.

## 4. Terimler

| Terim | Açıklama |
|---|---|
| protokol (protocol) | İki tarafın nasıl konuşacağını belirleyen kurallar kümesi: IP, TCP, DNS, HTTP. |
| TCP/IP modeli (TCP/IP model) | İnternetin dört katmanlı çalışma modeli: bağlantı, internet, taşıma, uygulama. |
| OSI modeli (OSI model) | Yedi katmanlı başvuru modeli; sektörde katman numaraları ("L4 yük dengeleyici") bu modelden gelir. |
| kapsülleme (encapsulation) | Her katmanın veriyi kendi başlığıyla sarması: HTTP verisi TCP segmentine, segment IP paketine, paket Ethernet çerçevesine konur. |
| paket (packet) | IP katmanındaki veri birimi; kaynak ve hedef IP adresini taşır. |
| IP adresi (IP address) | Bir ağ arayüzünün ağdaki adresi. IPv4'te 32 bit, IPv6'da 128 bit. |
| ağ maskesi (subnet mask, netmask) | IP adresinin hangi bitlerinin ağı, hangilerinin host'u gösterdiğini belirten 32 bitlik değer, ör. `255.255.255.0`. |
| CIDR gösterimi (Classless Inter-Domain Routing) | Maskeyi bit sayısıyla yazma biçimi: `192.168.1.0/24`. `/24` "ön ek uzunluğu" (prefix length) olarak okunur. |
| alt ağ (subnet) | Aynı ağ adresini paylaşan, birbirine yönlendirici olmadan ulaşabilen adresler grubu. |
| ağ adresi (network address) | Bir alt ağın ilk adresi; alt ağın kendisini adlandırır, bir cihaza verilmez. |
| yayın adresi (broadcast address) | Bir IPv4 alt ağının son adresi; alt ağdaki herkese gönderim için ayrılmıştır. |
| özel adres (private address) | İnternette yönlendirilmeyen, kurum ve evlerin içinde kullanılan adres aralıkları (RFC 1918). |
| geri döngü (loopback) | Makinenin kendisini gösteren adres: `127.0.0.1`, `::1`, adı `localhost`. |
| MAC adresi (MAC address) | Ağ kartının bağlantı katmanındaki donanım adresi, ör. `52:54:00:12:34:56`. |
| ARP / komşu tablosu (Address Resolution Protocol, neighbor table) | Aynı ağdaki bir IPv4 adresinin MAC adresini bulma yöntemi ve öğrenilen eşleşmelerin tablosu. |
| varsayılan ağ geçidi (default gateway) | Hedef kendi alt ağınızda değilse paketlerin gönderildiği yönlendirici. |
| routing (yönlendirme) | Bir paketin hedefe hangi yoldan gideceğine karar verme. |
| routing tablosu (routing table) | "Hangi hedef ağ için hangi ağ geçidi / arayüz" kurallarının listesi. |
| atlama (hop) | Paketin yolda geçtiği her yönlendirici. |
| NAT (network address translation, ağ adresi dönüştürme) | Paketin kaynak veya hedef adresinin yolda değiştirilmesi. |
| maskeleme (masquerade, SNAT) | İç ağdan çıkan paketlerin kaynak adresinin yönlendiricinin dış adresiyle değiştirilmesi. |
| port yönlendirme (port forwarding, DNAT) | Dış adresin bir portuna gelen bağlantının içerideki bir makineye aktarılması. |
| DNS (Domain Name System) | Alan adlarını IP adreslerine (ve tersine) çeviren dağıtık sistem. |
| DNS kaydı (DNS record) | Bir ad için tutulan tek bilgi satırı: tür (A, CNAME, MX…), değer, TTL. |
| çözümleyici (resolver) | Sizin adınıza DNS sorgusunu sonuna kadar götüren sunucu (özyinelemeli çözümleyici) ya da makinenizdeki istemci kütüphanesi (stub resolver). |
| yetkili ad sunucusu (authoritative name server) | Bir alan adının kayıtlarının asıl kaynağı olan sunucu. |
| TTL (time to live) | Bir DNS yanıtının önbellekte kaç saniye tutulabileceği. |
| joker kayıt (wildcard record) | `*.apps.ornek.com` gibi, tanımlanmamış bütün alt adlara aynı yanıtı veren kayıt. |
| ters DNS (reverse DNS, PTR) | IP adresinden ada gitme. |
| DHCP (Dynamic Host Configuration Protocol) | Ağa bağlanan cihaza IP adresi, maske, ağ geçidi ve DNS bilgisini otomatik veren protokol. |
| kira (lease) | DHCP'nin verdiği adresin geçerlilik süresi. |
| port | Bir makinedeki hangi programın konuşulduğunu belirten 0–65535 arası sayı. |
| soket (socket) | IP adresi + port + protokol üçlüsü; bir bağlantının ucu. |
| TCP / UDP | Taşıma katmanının iki ana protokolü: bağlantılı ve güvenilir (TCP), bağlantısız ve hafif (UDP). |
| üçlü el sıkışma (three-way handshake) | TCP bağlantısının kurulması: SYN → SYN-ACK → ACK. |
| HTTP durum kodu (HTTP status code) | Sunucunun yanıtındaki üç haneli sonuç kodu: 200, 404, 503… |
| TLS (Transport Layer Security) | Bağlantıyı şifreleyen ve sunucunun kimliğini doğrulayan protokol; HTTPS = HTTP + TLS. |
| sertifika (TLS certificate) | Bir sunucunun kimliğini ve açık anahtarını içeren, bir sertifika otoritesince imzalanmış belge. |
| sertifika otoritesi (certificate authority, CA) | Sertifika imzalayan, işletim sisteminin veya tarayıcının güvendiği kurum. |
| kendinden imzalı sertifika (self-signed certificate) | Kendi kendini imzalamış, hiçbir CA tarafından onaylanmamış sertifika. |
| SNI (Server Name Indication) | TLS el sıkışmasında istemcinin hangi ada bağlanmak istediğini söylediği alan. |
| SAN (Subject Alternative Name) | Sertifikanın geçerli olduğu ad ve IP adreslerinin listesi. |

Kursun bütün terimleri için tek kaynak: [`docs/glossary.md`](../../docs/glossary.md).

---

## 5. Konu Anlatımı

### 5.1 TCP/IP modeli ve bir web isteğinin yolculuğu

#### Neden katmanlar?

İki bilgisayarın konuşabilmesi için pek çok sorunun çözülmesi gerekir: Kabloda veya kablosuz ortamda bitler nasıl taşınır? Paket dünyanın öbür ucuna nasıl yol bulur? Kaybolan veri nasıl yeniden gönderilir? Tarayıcı sunucudan sayfayı nasıl ister? Bu soruların her biri ayrı bir **katmanda** çözülür. Her katman yalnızca kendi işini yapar ve bir altındaki katmanın hizmetini kullanır. Bu sayede Wi-Fi'den kabloya geçtiğinizde tarayıcınızın hiçbir şey bilmesi gerekmez.

#### TCP/IP modelinin dört katmanı

| Katman | Görevi | Tipik protokoller | Veri birimi | Adres türü |
|---|---|---|---|---|
| 4 — Uygulama (application) | Programların konuştuğu dil | HTTP, DNS, SSH, DHCP; TLS bu katmanla taşıma katmanı arasında durur | mesaj | ad (`example.com`), URL |
| 3 — Taşıma (transport) | Hangi programa gidileceği; güvenilir teslim | TCP, UDP | segment (TCP), datagram (UDP) | port |
| 2 — İnternet (internet) | Ağlar arası yol bulma | IP (IPv4, IPv6), ICMP | paket | IP adresi |
| 1 — Bağlantı (link) | Aynı fiziksel/yerel ağdaki iletim | Ethernet, Wi-Fi, ARP | çerçeve (frame) | MAC adresi |

#### OSI modeliyle eşleme

Sektörde sık duyacağınız "L4 yük dengeleyici", "L7 yönlendirme" gibi ifadelerdeki numaralar yedi katmanlı **OSI modelinden** gelir. İki model şöyle eşleşir:

| OSI katmanı | TCP/IP karşılığı | Örnek |
|---|---|---|
| 7 Uygulama, 6 Sunum, 5 Oturum | Uygulama | HTTP, DNS; TLS çoğu zaman 6. katman sayılır |
| 4 Taşıma | Taşıma | TCP, UDP — "L4 yük dengeleyici" IP ve porta bakar |
| 3 Ağ | İnternet | IP — "L3" yönlendirici |
| 2 Veri bağlantısı, 1 Fiziksel | Bağlantı | Ethernet, MAC, kablo — "L2" anahtar (switch) |

> **İpucu:** OpenShift'te `Route` (HAProxy tabanlı Ingress Controller) HTTP başlıklarına bakabildiği için bir **L7** bileşenidir; `Service` ise IP ve porta göre çalıştığı için **L4** düzeyindedir. Bu ayrım M07 ve M14'te önem kazanacak.

#### Kapsülleme

Bir HTTP isteği gönderildiğinde her katman veriyi kendi başlığıyla sarar; karşı tarafta her katman kendi başlığını açar ve içini bir üst katmana verir:

```text
[ Ethernet başlığı | IP başlığı | TCP başlığı | TLS kaydı | HTTP isteği ] 
   MAC adresleri    IP adresleri  portlar      şifreleme    GET / ...
   (bağlantı)       (internet)    (taşıma)     (uygulama)   (uygulama)
```

Yolda bir yönlendirici yalnızca dıştaki iki başlığa (Ethernet ve IP) bakar; içerideki HTTP isteğini okumaz. Paket her yönlendiriciden geçtiğinde Ethernet başlığı (MAC adresleri) yenilenir, IP adresleri ise NAT olmadıkça baştan sona aynı kalır.

#### Bir web isteğinin yolculuğu: yedi durak

Tarayıcınıza `https://example.com` yazdınız. Arka planda sırasıyla şunlar olur. Bu listeyi modül boyunca bir harita gibi kullanacağız:

| Durak | Soru | Ne olur? | Bölüm | Lab |
|---|---|---|---|---|
| 1 | Benim bir adresim var mı? | Makinenizin bir IP adresi, maskesi, ağ geçidi ve DNS sunucusu vardır. Bunları genellikle DHCP vermiştir. | 5.2, 5.5 | LAB-02-01 |
| 2 | `example.com` hangi IP? | Makineniz önce `/etc/hosts` dosyasına, sonra DNS çözümleyicisine sorar ve bir IP adresi alır. | 5.4 | LAB-02-03 |
| 3 | Hedef benim ağımda mı? | Hedef IP sizin alt ağınızda değilse paket varsayılan ağ geçidine gönderilir. Ağ geçidinin MAC adresi ARP ile bulunur. | 5.3 | LAB-02-02 |
| 4 | Dışarı nasıl çıkıyorum? | Ev modemi veya bulut ağı, özel kaynak adresinizi kendi genel adresiyle değiştirir (NAT). Paket internette yönlendiriciden yönlendiriciye ilerler. | 5.3 | LAB-02-02 |
| 5 | Sunucudaki hangi program? | Tarayıcı hedefin 443 numaralı TCP portuna bağlanır: üçlü el sıkışma. | 5.6 | LAB-02-04 |
| 6 | Karşımdaki gerçekten o mu? | TLS el sıkışması: sunucu sertifikasını gösterir, tarayıcı güvenip güvenmediğine karar verir, şifreleme anahtarları üzerinde anlaşılır. | 5.7 | LAB-02-04 |
| 7 | Sayfayı ver | Şifreli kanal üzerinden HTTP isteği (`GET /`, `Host: example.com`) gider, durum kodu ve sayfa döner. | 5.7 | LAB-02-04 |

Bir adım başarısız olursa sonraki adımların hiçbiri gerçekleşmez. Sorun giderirken bu sırayı izlemenizin nedeni budur (bölüm 11).

> **OpenShift'te karşılığı:** Bir OpenShift uygulamasına `https://uygulamam.apps.cluster.ornek.com` adresiyle eriştiğinizde aynı yedi durak yaşanır. Fark, 2. durakta yanıtın bir joker DNS kaydından (`*.apps…`) gelmesi ve 7. durakta isteği önce cluster'ın Ingress Controller'ının (router) karşılayıp `Host` başlığına bakarak doğru uygulamaya iletmesidir (M07).

### 5.2 IP adresleme ve subnetting

#### IPv4 adresinin yapısı

Bir IPv4 adresi **32 bitlik** bir sayıdır. Okunması kolay olsun diye 8 bitlik dört parçaya (oktet, octet) bölünüp her parça ondalık olarak yazılır: `192.168.10.77`. Her oktet 0 ile 255 arasındadır (8 bitin alabileceği en büyük değer 255'tir).

İkilik (binary) düzene korkmadan bakmak için tek bir tablo yeter: bir oktetteki bitlerin basamak değerleri soldan sağa şöyledir:

| Bit | 1. | 2. | 3. | 4. | 5. | 6. | 7. | 8. |
|---|---|---|---|---|---|---|---|---|
| Değer | 128 | 64 | 32 | 16 | 8 | 4 | 2 | 1 |

Örnek: `77 = 64 + 8 + 4 + 1` → `01001101`. Örnek: `192 = 128 + 64` → `11000000`.

#### Ağ kısmı, host kısmı ve maske

Bir IP adresinin soldaki bitleri **ağı** (hangi alt ağda olduğunu), sağdaki bitleri **host'u** (o alt ağdaki hangi cihaz olduğunu) gösterir. Sınırın nerede olduğunu **ağ maskesi** söyler: maskede `1` olan bitler ağa, `0` olan bitler host'a aittir.

```text
Adres  192.168.10.77   = 11000000.10101000.00001010.01001101
Maske  255.255.255.192 = 11111111.11111111.11111111.11000000
                         |<-------- ağ: 26 bit -------->||host: 6 bit|
```

Maskeyi bit sayısıyla yazmaya **CIDR gösterimi** denir: `255.255.255.192` maskesinde 26 tane `1` vardır, bu yüzden `192.168.10.77/26` yazılır.

#### Hızlı CIDR tablosu

| Ön ek | Maske | Son oktette blok boyu | Toplam adres | Kullanılabilir host |
|---|---|---|---|---|
| `/8` | `255.0.0.0` | — (1. oktette 1) | 16.777.216 | 16.777.214 |
| `/16` | `255.255.0.0` | — (2. oktette 1) | 65.536 | 65.534 |
| `/20` | `255.255.240.0` | — (3. oktette 16) | 4.096 | 4.094 |
| `/22` | `255.255.252.0` | — (3. oktette 4) | 1.024 | 1.022 |
| `/23` | `255.255.254.0` | — (3. oktette 2) | 512 | 510 |
| `/24` | `255.255.255.0` | 256 | 256 | 254 |
| `/25` | `255.255.255.128` | 128 | 128 | 126 |
| `/26` | `255.255.255.192` | 64 | 64 | 62 |
| `/27` | `255.255.255.224` | 32 | 32 | 30 |
| `/28` | `255.255.255.240` | 16 | 16 | 14 |
| `/29` | `255.255.255.248` | 8 | 8 | 6 |
| `/30` | `255.255.255.252` | 4 | 4 | 2 |
| `/32` | `255.255.255.255` | 1 | 1 | tek bir host (özel kullanım) |

İki kural tabloyu ezberlemeden üretmenizi sağlar:

- **Toplam adres = 2^(32 − ön ek).** `/26` için 2^6 = 64.
- **Kullanılabilir host = toplam − 2.** İlk adres ağ adresi, son adres yayın adresidir; ikisi de cihaza verilmez. (İstisnalar: `/31` noktadan noktaya bağlantılarda iki adresin ikisi de kullanılır; `/32` tek bir host'u gösterir.)

#### Adım adım hesap: blok yöntemi

İkilik düzende AND işlemi yapmadan da hesap yapabilirsiniz. Yöntem dört adımdır:

1. **İlginç okteti bulun:** Maskenin 255 olmayan ilk okteti.
2. **Blok boyunu bulun:** `256 − o oktetteki maske değeri`.
3. **Blokları sayın:** 0'dan başlayıp blok boyu kadar artırın; adresinizin o oktetteki değerinin hangi bloğa düştüğünü bulun.
4. **Sonucu yazın:** Bloğun başı = ağ adresi; bir sonraki bloğun başı − 1 = yayın adresi; aradakiler host'lar.

**Örnek 1 — `192.168.10.77/26`**

1. `/26` → maske `255.255.255.192`. İlginç oktet: 4. oktet (değeri 192).
2. Blok boyu: `256 − 192 = 64`.
3. Bloklar: `0, 64, 128, 192`. 77, **64–127** bloğuna düşer.
4. Sonuç:

| Alan | Değer |
|---|---|
| Ağ adresi | `192.168.10.64` |
| İlk kullanılabilir host | `192.168.10.65` |
| Son kullanılabilir host | `192.168.10.126` |
| Yayın adresi | `192.168.10.127` |
| Kullanılabilir host sayısı | 2^6 − 2 = **62** |

Aynı sonucu ikilik düzende doğrulayalım. Ağ adresi, adres ile maskenin bit bit **AND** işlemidir (iki bit de 1 ise 1, değilse 0):

```text
77  = 01001101
192 = 11000000
AND = 01000000 = 64   → ağ adresi 192.168.10.64
Host bitlerini (son 6 bit) 1 yapın: 01111111 = 127 → yayın adresi 192.168.10.127
```

**Örnek 2 — `172.20.37.200/20`**

1. `/20` → maske `255.255.240.0`. İlginç oktet: 3. oktet (değeri 240). Dikkat: 4. oktet bu maskede tamamen host'a aittir.
2. Blok boyu: `256 − 240 = 16` (3. oktette).
3. Bloklar: `0, 16, 32, 48, …`. 37, **32–47** bloğuna düşer.
4. Sonuç:

| Alan | Değer |
|---|---|
| Ağ adresi | `172.20.32.0` |
| İlk kullanılabilir host | `172.20.32.1` |
| Son kullanılabilir host | `172.20.47.254` |
| Yayın adresi | `172.20.47.255` |
| Kullanılabilir host sayısı | 2^12 − 2 = **4.094** |

> **İpucu:** Hesabınızı RHEL'de `ipcalc` ile kontrol edebilirsiniz: `ipcalc 172.20.37.200/20`. Önce elle hesaplayın, sonra araçla doğrulayın; sınavda ve sahada her zaman araç olmayabilir. LAB-02-01'de ikisini birlikte yapacaksınız.

#### İki adres aynı alt ağda mı?

Bir makine paket göndermeden önce şu soruyu sorar: "Hedef benim alt ağımda mı?" Yanıt için kendi maskesini hem kendi adresine hem hedef adrese uygular; iki ağ adresi aynıysa hedef "yakındır" ve paket doğrudan gönderilir, farklıysa paket ağ geçidine gider (bölüm 5.3).

Örnek: `10.1.1.5/28` ile `10.1.1.20`. `/28` → blok boyu 16 → bloklar `0–15`, `16–31`. 5 birinci bloğa, 20 ikinci bloğa düşer: **farklı alt ağlar**. Bu iki makine aralarında bir yönlendirici olmadan konuşamaz.

#### Özel ve özel amaçlı adres aralıkları

| Aralık | Ne için? | Kaynak |
|---|---|---|
| `10.0.0.0/8` | Özel ağ (kurum, bulut VPC'leri) | RFC 1918 |
| `172.16.0.0/12` (`172.16.0.0` – `172.31.255.255`) | Özel ağ | RFC 1918 |
| `192.168.0.0/16` | Özel ağ (ev modemleri) | RFC 1918 |
| `127.0.0.0/8` | Geri döngü (loopback); `127.0.0.1` = `localhost` | RFC 1122 |
| `169.254.0.0/16` | Yerel bağlantı (link-local): DHCP yanıt vermezse bazı sistemler kendine buradan adres verir; bulutlarda metadata sunucusu da bu aralıktadır | RFC 3927 |
| `100.64.0.0/10` | Operatör düzeyinde NAT (CGNAT) için paylaşımlı adres | RFC 6598 |
| `192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24` | Yalnızca dokümantasyon ve örnekler; internette yönlendirilmez | RFC 5737 |
| `0.0.0.0` | "Herhangi bir adres" (sunucularda "bütün arayüzlerde dinle" anlamında) | — |
| `255.255.255.255` | Yerel ağdaki herkese yayın | — |

**Özel adresler internette yönlendirilmez.** Evinizdeki `192.168.1.25` adresi milyonlarca evde aynı anda kullanılıyor olabilir; internete çıkarken bu adres NAT ile değiştirilir (bölüm 5.3). İnternette yönlendirilen adreslere **genel adres** (public address) denir.

> **Not:** Bu ders notundaki örnek genel adresler `203.0.113.x` gibi dokümantasyon aralıklarından seçilmiştir. Kendi makinenizde farklı değerler göreceksiniz.

#### IPv6'ya kısa bir bakış

IPv4'ün yaklaşık 4,3 milyar adresi internetin büyümesine yetmedi; NAT bu açığı yıllardır kapatıyor. **IPv6** adresleri 128 bittir ve 16 bitlik sekiz grup halinde onaltılık (hexadecimal) yazılır: `2001:0db8:0000:0000:0000:0000:0000:0001`. Yazımı kısaltmak için iki kural vardır: her gruptaki baştaki sıfırlar atılır (`0db8` → `db8`) ve art arda gelen sıfır gruplarının **tek bir** dizisi `::` ile gösterilir. Böylece adres `2001:db8::1` olur. Geri döngü adresi `::1`, yerel bağlantı adresleri `fe80::/10` ile başlar, `2001:db8::/32` dokümantasyona ayrılmıştır. Pek çok ağ bugün IPv4 ve IPv6'yı birlikte çalıştırır (çift yığın, dual-stack). Bu kursta örneklerin çoğu IPv4'tür; `ip -6 addr` komutuyla makinenizdeki IPv6 adreslerini görebilirsiniz.

#### Alıştırma seti

Aşağıdaki soruları önce elle, sonra `ipcalc` ile çözün. Yanıtlar eğitmendedir (`instructor/challenge-solutions.md`).

1. `192.168.50.200/27` için ağ adresi, yayın adresi, ilk/son host ve host sayısı nedir?
2. `10.45.200.17/12` için ağ adresi ve yayın adresi nedir? (İpucu: ilginç oktet hangisi?)
3. Bir `/20` bloğunun içine kaç tane `/24` alt ağ sığar?
4. `172.31.255.255` ve `172.32.0.1` adreslerinden hangisi özel aralıktadır?
5. `/21` ön ekinin noktalı ondalık maskesi nedir?
6. `10.1.1.5/28` ve `10.1.1.14/28` aynı alt ağda mı? Peki `10.1.1.5/28` ve `10.1.1.17/28`?
7. 50 host barındırması gereken bir alt ağ için en küçük ön ek hangisidir?
8. `192.168.1.0/24` bloğunu dört eşit alt ağa böldüğünüzde her birinin ön eki ve ağ adresi nedir?
9. OpenShift'in varsayılan Pod ağı `10.128.0.0/14`'tür ve her node'a `/23` verilir. Bu ağdan en fazla kaç node'a blok verilebilir ve her node'da en fazla kaç Pod IP adresi olur?
10. `2001:0db8:0000:0000:0001:0000:0000:0001` adresini en kısa biçimde yazın.

> **OpenShift'te karşılığı:** Bir OpenShift cluster'ı kurulurken üç adres bloğu CIDR olarak tanımlanır: node'ların bulunduğu ağ (`machineNetwork`), Pod'lara adres verilen ağ (`clusterNetwork`, varsayılan `10.128.0.0/14`, node başına `/23`) ve `Service`'lere sanal adres verilen ağ (`serviceNetwork`, varsayılan `172.30.0.0/16`). Bu blokların birbiriyle ve kurumun mevcut ağlarıyla **çakışmaması** gerekir; çakışma, kurulumdan sonra düzeltilmesi çok zor bir hatadır. Konu M09, M14 ve M18'de ayrıntılanır.

### 5.3 Routing ve NAT

#### Aynı ağda ve farklı ağda iletişim

Bir paket gönderilirken iki durum vardır:

1. **Hedef aynı alt ağda:** Gönderen, hedefin MAC adresini ARP ile öğrenir ("`10.0.0.7` kimde? MAC adresini söylesin") ve çerçeveyi doğrudan ona yollar. Yönlendirici devreye girmez.
2. **Hedef başka bir ağda:** Gönderen paketi **varsayılan ağ geçidine** yollar. Bunun için ağ geçidinin MAC adresini ARP ile öğrenir; IP başlığındaki hedef adres ise son hedef olarak kalır. Ağ geçidi paketi kendi routing tablosuna göre bir sonraki yönlendiriciye iletir. Bu, hedefe varana kadar tekrarlanır; her yönlendirici bir **atlama** (hop) sayılır.

Öğrenilen IP–MAC eşleşmeleri **komşu tablosunda** tutulur (`ip neigh`). IPv6'da ARP yerine "komşu keşfi" (Neighbor Discovery) kullanılır; mantık aynıdır.

#### Routing tablosunu okumak

Linux'ta routing tablosunu `ip route` gösterir.

```bash
ip route
```

**Örnek çıktı:**

```text
default via 192.168.1.1 dev enp1s0 proto dhcp src 192.168.1.25 metric 100
192.168.1.0/24 dev enp1s0 proto kernel scope link src 192.168.1.25 metric 100
```

Satırları şöyle okuyun:

| Parça | Anlamı |
|---|---|
| `default` | "Başka hiçbir kurala uymayan bütün hedefler" (`0.0.0.0/0`). Varsayılan rota. |
| `via 192.168.1.1` | Paketleri bu ağ geçidine gönder. |
| `dev enp1s0` | Bu ağ arayüzünden çık. |
| `proto dhcp` | Bu rota DHCP'den öğrenildi. `proto kernel`, çekirdeğin arayüze adres verildiğinde kendiliğinden eklediği rotadır. `proto static` elle eklenmiş rotadır. |
| `scope link` | Hedef doğrudan bu bağlantıda; ağ geçidi gerekmez. |
| `src 192.168.1.25` | Bu rotayla giden paketlerde kullanılacak kaynak adres. |
| `metric 100` | Aynı hedefe birden çok rota varsa düşük metrikli olan tercih edilir. |

İkinci satır, kendi alt ağınızın (`192.168.1.0/24`) **doğrudan bağlı** olduğunu söyler. Birinci satır "geri kalan her şey için `192.168.1.1`'e git" der.

Birden çok kural bir hedefe uyuyorsa çekirdek **en uzun ön eke** sahip olanı seçer (longest prefix match): `/24` kuralı, `/0` olan `default` kuralından daha özeldir ve kazanır. Çekirdeğin belirli bir hedef için hangi kararı vereceğini doğrudan sorabilirsiniz:

```bash
ip route get 8.8.8.8
```

**Örnek çıktı:**

```text
8.8.8.8 via 192.168.1.1 dev enp1s0 src 192.168.1.25 uid 1000
    cache
```

**Açıklama:** `ip route get`, paketi göndermeden yalnızca karar sürecini gösterir: `8.8.8.8` için `192.168.1.1` ağ geçidi ve `enp1s0` arayüzü kullanılacak.

#### NAT: adresi yolda değiştirmek

Evinizdeki bütün cihazların `192.168.1.x` gibi özel adresleri vardır, ama internetten yalnızca modeminizin genel adresi görünür. Bunu sağlayan **NAT**'tır:

1. Dizüstünüz (`192.168.1.25`) `203.0.113.80` adresindeki bir sunucuya, kaynak portu 51000 olan bir paket gönderir.
2. Modem paketin **kaynak adresini** kendi genel adresiyle (ör. `198.51.100.7`) ve gerekirse kaynak portunu da değiştirir. Bu işleme **SNAT** veya **maskeleme** (masquerade) denir. Modem bu eşleşmeyi bir bağlantı izleme tablosunda (connection tracking) not eder.
3. Sunucu yanıtı `198.51.100.7`'ye gönderir. Modem tablosuna bakar, yanıtın dizüstünüze ait olduğunu bilir ve hedef adresi geri `192.168.1.25` yapar.

Ters yönde, internetten içerideki bir makineye ulaşmak için modemde **port yönlendirme** (port forwarding, DNAT) tanımlanır: "Genel adresimin 8080 portuna gelen bağlantıları `192.168.1.40:80`'e ilet." Kurala uymayan gelen bağlantılar içeri giremez; NAT bu yüzden yan etki olarak bir miktar koruma da sağlar, ama bir güvenlik duvarının (firewall) yerini tutmaz.

> **Not:** Bazı internet servis sağlayıcıları, modeminize de özel bir adres (`100.64.0.0/10` aralığından) verip kendi tarafında bir NAT daha yapar (CGNAT). Bu durumda dışarıdan evinize port yönlendirmeyle erişmek mümkün olmayabilir.

#### Linux bir yönlendirici olabilir

Bir Linux makinesi iki koşulla yönlendirici gibi davranır: çekirdekte IP iletimi (`net.ipv4.ip_forward = 1`) açıktır ve paketleri bir arayüzden diğerine geçirecek kurallar vardır. Container araçları tam olarak bunu yapar: Podman, ana makinede sanal bir köprü (bridge) arayüzü oluşturur, container'lara bu köprünün alt ağından özel adresler verir ve dışarı çıkan trafiği ana makinenin adresine maskeler. LAB-02-02'de bunu kendi gözünüzle göreceksiniz.

> **OpenShift'te karşılığı:** Pod'ların küme dışına giden trafiği varsayılan olarak üzerinde çalıştıkları node'un adresine dönüştürülür; sabit bir çıkış adresi gerekiyorsa egress IP özelliği kullanılır (M14). `Service`'in sanal adresi (ClusterIP) de bir tür hedef adres dönüşümüyle arka plandaki Pod adreslerine çevrilir. Container'da port yayımlama (`podman run -p 8080:80`) ise küçük bir port yönlendirmedir (M03).

### 5.4 DNS

#### Neden DNS?

İnsanlar ad hatırlar (`docs.redhat.com`), ağlar sayı ile çalışır (IP adresi). DNS bu ikisi arasında çevirmenlik yapar. Ayrıca adresi değiştirmeyi kolaylaştırır: bir sunucunun IP'si değiştiğinde DNS kaydını güncellersiniz, kullanıcılar aynı adı kullanmaya devam eder.

#### Hiyerarşi ve çözümleme zinciri

DNS ağaç biçiminde dağıtılmıştır. Bir adı sağdan sola okuyun: `docs.redhat.com.` → kök (`.`), üst düzey alan (TLD) `com`, alan `redhat.com`, ad `docs`.

| Rol | Görevi |
|---|---|
| Kök sunucular (root) | "`.com` için şu sunuculara sor" der. |
| TLD sunucuları | "`redhat.com` için şu yetkili sunuculara sor" der. |
| Yetkili ad sunucusu (authoritative) | Kaydın asıl sahibidir; kesin yanıtı verir. |
| Özyinelemeli çözümleyici (recursive resolver) | Sizin adınıza bu zinciri dolaşır, yanıtı önbelleğe alır. Ev modeminiz, kurumunuzun DNS sunucusu, bulut sağlayıcının DNS'i veya `8.8.8.8` gibi genel çözümleyiciler. |
| Stub çözümleyici | Makinenizdeki istemci kütüphanesi; yalnızca `/etc/resolv.conf`'taki çözümleyiciye sorar. |

Bir sorgunun yolu:

1. Uygulama `example.com`'un adresini ister.
2. İşletim sistemi önce yerel kaynaklara bakar (`/etc/hosts`, bkz. aşağıda), sonra `/etc/resolv.conf`'ta yazan çözümleyiciye sorar.
3. Çözümleyicinin önbelleğinde yanıt yoksa kökten başlayıp TLD'ye, oradan yetkili sunucuya gider.
4. Yanıtı TTL süresince önbelleğe alır ve size döner.

#### Kayıt türleri

| Tür | Ne tutar? | Örnek |
|---|---|---|
| `A` | Adın IPv4 adresi | `example.com. 300 IN A 203.0.113.10` |
| `AAAA` | Adın IPv6 adresi | `example.com. 300 IN AAAA 2001:db8::10` |
| `CNAME` | Takma ad: "bu ad aslında şu adın aynısı" | `www.ornek.com. CNAME ornek.cdn-saglayici.net.` |
| `MX` | Alan adına gelen e-postayı kabul eden sunucu ve önceliği | `ornek.com. MX 10 mail.ornek.com.` |
| `TXT` | Serbest metin; e-posta doğrulama (SPF), alan sahipliği doğrulaması | `ornek.com. TXT "v=spf1 -all"` |
| `NS` | Alanın yetkili ad sunucuları | `ornek.com. NS ns1.ornek.com.` |
| `PTR` | Ters kayıt: IP'den ada | `10.113.0.203.in-addr.arpa. PTR web.ornek.com.` |
| `SRV` | Bir servisin hangi ad ve portta olduğu | `_https._tcp.ornek.com. SRV 0 5 443 web.ornek.com.` |
| `SOA` | Alanın yönetim bilgisi; olumsuz yanıtların önbellek süresi de buradan gelir | — |
| Joker (`*`) | Tanımlanmamış bütün alt adlara aynı yanıt | `*.apps.ornek.com. A 203.0.113.50` |

> **Not:** CNAME bir adresi değil, başka bir adı gösterir; çözümleyici zinciri izleyerek sonunda bir `A`/`AAAA` kaydına ulaşır. Bir ad hem CNAME hem başka bir kayıt taşıyamaz.

#### TTL ve önbellek

Her yanıtın bir **TTL** değeri vardır. Çözümleyici yanıtı bu süre kadar saklar ve aynı soruyu yeniden yetkili sunucuya sormaz. Bu, DNS'i hızlı ve ölçeklenebilir yapar ama bir bedeli vardır: bir kaydı değiştirdiğinizde eski yanıtı önbelleğe almış çözümleyiciler TTL dolana kadar eski adresi vermeye devam eder. "DNS kaydını değiştirdim ama herkes hâlâ eski adresi görüyor" şikâyetinin nedeni budur. Planlı bir değişiklikten önce TTL'yi düşürmek yaygın bir uygulamadır. Var olmayan bir ad için verilen "böyle bir ad yok" (NXDOMAIN) yanıtı da önbelleğe alınır (olumsuz önbellek).

#### Makinenizdeki DNS dosyaları

- **`/etc/hosts`**: Ad–IP eşleşmelerinin elle yazıldığı yerel dosya. DNS'e sorulmadan önce okunur (varsayılan sırada). Test için çok kullanışlıdır, ama unutulan bir satır saatler süren arıza aramalarına yol açar.
- **`/etc/nsswitch.conf`**: Ad çözümlemenin sırasını belirler. Ör. `hosts: files dns myhostname` satırı "önce dosyalar (`/etc/hosts`), sonra DNS, en son makinenin kendi adı" demektir. Kendi makinenizdeki gerçek değeri `grep '^hosts' /etc/nsswitch.conf` ile görürsünüz; RHEL 10'da bu dosyayı `authselect` yönetir ve varsayılan satır burada doğrulanmamıştır (LAB-02-03'te kendi çıktınızla kontrol edeceksiniz). Önemli olan, `files` kelimesinin `dns`'ten önce gelmesidir.
- **`/etc/resolv.conf`**: Hangi çözümleyiciye sorulacağı (`nameserver`), kısa adlara eklenecek alan adları (`search`) ve seçenekler (`options`). RHEL 10'da bu dosyayı genellikle NetworkManager yazar; elle değiştirdiğiniz satırlar bir sonraki bağlantı yenilemesinde kaybolabilir. Kalıcı DNS ayarı `nmcli` ile yapılır (M11).

> **Uyarı:** `dig` ve `host` komutları **`/etc/hosts` dosyasına bakmaz**; doğrudan DNS sunucusuna sorarlar. Uygulamaların gerçekte gördüğü yanıtı öğrenmek için `getent ahosts <ad>` kullanın; bu komut, uygulamaların çoğunun ad çözmek için kullandığı C kütüphanesi (libc) fonksiyonunu (`getaddrinfo`) kullanır ve `/etc/nsswitch.conf` sırasını izler. (`getent hosts` da vardır, ama önce IPv6 adresi aradığı için `/etc/hosts`'ta yalnızca IPv4 satırı olan bir ad için DNS'teki IPv6 yanıtını gösterebilir.) LAB-02-03'te bu farkı göreceksiniz.

#### `dig` çıktısını okumak

```bash
dig example.com
```

**Örnek çıktı** (adresler ve süreler sizde farklı olacaktır):

```text
; <<>> DiG 9.18.33 <<>> example.com
;; global options: +cmd
;; Got answer:
;; ->>HEADER<<- opcode: QUERY, status: NOERROR, id: 41827
;; flags: qr rd ra; QUERY: 1, ANSWER: 2, AUTHORITY: 0, ADDITIONAL: 1

;; QUESTION SECTION:
;example.com.                   IN      A

;; ANSWER SECTION:
example.com.            287     IN      A       104.20.23.154
example.com.            287     IN      A       172.66.147.243

;; Query time: 12 msec
;; SERVER: 169.254.169.254#53(169.254.169.254) (UDP)
;; WHEN: Mon Dec 07 10:15:02 UTC 2026
;; MSG SIZE  rcvd: 72
```

| Satır | Ne söyler? |
|---|---|
| `status: NOERROR` | Sorgu başarılı. `NXDOMAIN` = böyle bir ad yok; `SERVFAIL` = çözümleyici yanıt üretemedi (yetkili sunucuya ulaşamadı, DNSSEC hatası vb.). |
| `flags: qr rd ra` | `qr` bu bir yanıt; `rd` özyineleme istendi; `ra` sunucu özyineleme yapabiliyor. Yanıt yetkili sunucudan geliyorsa `aa` (authoritative answer) bayrağı da görünür. |
| `ANSWER SECTION` | Yanıt: ad, **TTL (saniye)**, sınıf (`IN` = internet), tür, değer. Bir ada birden çok `A` kaydı olabilir. |
| `SERVER` | Yanıtı veren çözümleyici. Örnekteki `169.254.169.254` bir GCP sanal makinesinin çözümleyicisidir (bölüm 5.9). |

Kısa yanıt için `dig +short example.com`, belirli bir tür için `dig example.com MX`, belirli bir sunucuya sormak için `dig @8.8.8.8 example.com`, ters sorgu için `dig -x 8.8.8.8` kullanılır.

> **OpenShift'te karşılığı:** Bir cluster kurulmadan önce iki kayıt hazırlanmalıdır: API için `api.<cluster>.<alan>` ve uygulamalar için joker `*.apps.<cluster>.<alan>`. Böylece `uygulamam.apps.…` gibi yeni bir `Route` adı için DNS'e dokunmak gerekmez. OpenShift Local'da bu adlar `api.crc.testing` ve `*.apps-crc.testing`'dir. Cluster içinde ise her `Service` otomatik olarak `<service>.<namespace>.svc.cluster.local` biçiminde bir ad alır; adlandırılmış portlar için `SRV` kayıtları da oluşturulur (M07, M14).

### 5.5 DHCP

#### Dört adım

Bir cihaz ağa bağlandığında henüz adresi yoktur. DHCP ile adres alma, baş harflerinden "DORA" diye anılan dört mesajla olur:

| Adım | Mesaj | Kimden kime | Anlamı |
|---|---|---|---|
| 1 | DISCOVER (keşif) | İstemci → herkes (yayın) | "Ağda bir DHCP sunucusu var mı?" |
| 2 | OFFER (teklif) | Sunucu → istemci | "Sana `192.168.1.25`'i önerebilirim, şu ayarlarla." |
| 3 | REQUEST (istek) | İstemci → sunucu | "Teklifini kabul ediyorum, bu adresi istiyorum." |
| 4 | ACK (onay) | Sunucu → istemci | "Tamam, adres senin; kira süren şu kadar." |

İlk mesaj bir **yayın** (broadcast) olduğu için DHCP normalde istemciyle aynı yerel ağdaki bir sunucuya (veya ağdaki bir DHCP aktarıcısına) dayanır.

#### Kira ve yenileme

DHCP adresi süresiz vermez, **kiralar**. İstemci kira süresinin yaklaşık yarısında kirayı yenilemeye çalışır. Ağdan uzun süre ayrılan bir cihazın adresi süre dolunca başkasına verilebilir.

#### DHCP'nin verdiği bilgiler

| Bilgi | Örnek | Ne için? |
|---|---|---|
| IP adresi | `192.168.1.25` | Durak 1 |
| Ağ maskesi | `255.255.255.0` | Hangi adreslerin "yakın" olduğu |
| Varsayılan ağ geçidi (router) | `192.168.1.1` | Dışarı çıkış (durak 3) |
| DNS sunucuları | `192.168.1.1` | Ad çözümleme (durak 2) |
| Alan adı / arama listesi | `ev.lan` | Kısa adların tamamlanması |
| Kira süresi | `86400` saniye | Ne zaman yenileneceği |

Ek olarak zaman sunucusu (NTP), MTU gibi seçenekler de verilebilir.

#### Dinamik, statik ve rezervasyon

- **Dinamik:** Adres havuzdan verilir, zamanla değişebilir. Dizüstü ve telefonlar için uygundur.
- **Statik:** Adres, maske, ağ geçidi ve DNS cihaza elle yazılır. DHCP sunucusu devre dışı kalsa bile çalışır.
- **Rezervasyon:** DHCP kullanılır, ama sunucu belirli bir MAC adresine her zaman aynı IP'yi verir.

Sunucuların adresi değişmemelidir; başka sistemler onlara adla ve DNS kaydıyla bağlanır. Bu yüzden sunucularda statik adres veya DHCP rezervasyonu kullanılır.

> **Not:** RHEL 10'da DHCP istemcisi NetworkManager'ın içindedir. Eski `dhclient` aracını sağlayan `dhcp-client` paketi RHEL 10'da kaldırılmıştır; bir kılavuzda `dhclient` komutu görürseniz eski bir sürüm için yazılmıştır. NetworkManager kullanılmayan özel durumlar için Red Hat'in önerdiği ayrı istemci `dhcpcd`'dir (bu kursta kullanılmaz). DHCP'den gelen bilgileri `nmcli -f DHCP4 device show <arayüz>` ile görürsünüz (LAB-02-01).

> **OpenShift'te karşılığı:** Kullanıcının sağladığı altyapıya (user-provisioned infrastructure) OpenShift kurulurken Red Hat, node'ların adlarını ve adreslerini DHCP ile, sabit eşleşmelerle (rezervasyon) vermeyi önerir. Bir node'un adresinin değişmesi cluster için ciddi bir sorundur (M18).

### 5.6 Portlar ve protokoller

#### Port ve soket

Bir IP adresi sizi doğru **makineye** götürür; **port** ise o makinedeki doğru **programa**. Port 0–65535 arasında bir sayıdır. Bir web sunucusu genellikle 80 (HTTP) ve 443 (HTTPS) portlarını **dinler** (listen); tarayıcınız bağlanırken kendi tarafında geçici bir port (ephemeral port, Linux'ta varsayılan olarak 32768–60999 arası) kullanır.

Bir bağlantı dört değerle benzersiz biçimde tanımlanır: kaynak IP, kaynak port, hedef IP, hedef port (ve protokol). Her uca **soket** denir. Aynı sunucunun 443 portuna binlerce istemci aynı anda bağlanabilir, çünkü her bağlantının kaynak IP/port çifti farklıdır.

Linux'ta 1024'ün altındaki portları dinlemek varsayılan olarak root yetkisi ister. Bu yüzden container'larda ve OpenShift'te uygulamalar genellikle 8080, 8443 gibi yüksek portlarda dinler (OpenShift container'ları varsayılan olarak root olmayan bir kullanıcıyla çalıştırır; M07, M08).

#### Dinleme adresi: `0.0.0.0` mı, `127.0.0.1` mi?

Bir program port açarken **hangi adreste** dinleyeceğini de seçer:

| Dinleme adresi | Kimler bağlanabilir? |
|---|---|
| `127.0.0.1:8080` (veya `[::1]:8080`) | Yalnızca aynı makinedeki programlar |
| `0.0.0.0:8080` (veya `[::]:8080`, `*:8080`) | Makinenin bütün arayüzlerinden gelen herkes (güvenlik duvarı izin verirse) |
| `192.168.1.25:8080` | Yalnızca bu adrese gelen bağlantılar |

> **Uyarı:** "Uygulama kendi içinde çalışıyor ama dışarıdan erişilemiyor" sorununun en sık nedeni, uygulamanın `127.0.0.1`'de dinlemesidir. Container içinde `localhost`, container'ın **kendisidir**; ana makine değildir. Bu, M03 ve M07'de sık karşılaşacağınız bir tuzaktır.

#### TCP ve UDP

| Özellik | TCP | UDP |
|---|---|---|
| Bağlantı | Önce bağlantı kurulur (el sıkışma) | Bağlantı yok; doğrudan gönderilir |
| Güvenilirlik | Kayıp veri yeniden gönderilir, sıra korunur | Kayıp ve sıra bozulması uygulamanın sorunudur |
| Yük | Daha fazla | Daha az, daha hızlı |
| Örnekler | HTTP/HTTPS, SSH, Kubernetes API | DNS sorguları (büyük yanıtlarda TCP), DHCP, NTP, video/ses akışı |

`ping` ve `tracepath`'in kullandığı **ICMP** ise taşıma değil internet katmanında çalışan bir hata/teşhis protokolüdür; portu yoktur.

#### Üçlü el sıkışma ve iki farklı hata

TCP bağlantısı üç mesajla kurulur:

1. İstemci → sunucu: **SYN** ("bağlanmak istiyorum").
2. Sunucu → istemci: **SYN-ACK** ("tamam, ben de hazırım").
3. İstemci → sunucu: **ACK** ("anlaştık").

Bu süreç iki farklı biçimde başarısız olabilir ve farkı sorun gidermede çok değerlidir:

| Belirti | `curl` mesajı | Ne oldu? | Ne anlama gelir? |
|---|---|---|---|
| **Connection refused** (bağlantı reddedildi) | Son satır: `curl: (7) Failed to connect to HOST port N after X ms: Could not connect to server` (eski 8.x sürümlerinde `Couldn't connect to server`). "Connection refused" sözcükleri yalnızca `-v` ile görünür: `connect to IP port N … failed: Connection refused` | Hedef makineye ulaşıldı, ama o portta dinleyen program yok; makine hemen bir **RST** paketiyle reddetti. | Ağ yolu çalışıyor. Sorun servistedir: program çalışmıyor, başka portta veya başka adreste dinliyor. |
| **Timeout** (zaman aşımı) | `curl: (28) Connection timed out after X milliseconds` (RHEL 10.3'teki `curl-8.12.1`, `--connect-timeout` verildiğinde; 2026-12-08 provası). Başka `curl` sürümlerinde `Failed to connect to HOST port N after X ms: Timeout was reached` biçiminde görünebilir; seçenek verilmezse bekleme çok uzar. | SYN gönderildi, hiç yanıt gelmedi. | Paket yolda kayboldu ya da bir güvenlik duvarı sessizce düşürdü, adres yanlış veya makine kapalı. Sorun ağ yolu veya güvenlik duvarındadır. |

`curl`'ün son hata satırı "refused" ve bazı başka bağlantı hatalarında aynıdır (`curl: (7) … Could not connect to server`). Hatanın gerçekten "refused" olduğunu görmek için `curl -v` kullanın ve `* connect to … failed: Connection refused` satırını arayın. Satırların tam metni `curl` sürümüne göre değişebilir.

> **İpucu:** "Refused hızlı gelir, timeout bekletir." Bir bağlantı hatası saniyeler sürdükten sonra geliyorsa önce ağ yolunu ve güvenlik duvarını, anında geliyorsa servisin kendisini şüpheli sayın.

#### İyi bilinen portlar

| Port | Protokol | Servis | Kursta nerede? |
|---|---|---|---|
| 22 | TCP | SSH | M01 |
| 53 | UDP + TCP | DNS | Bu modül |
| 67/68 | UDP | DHCP (sunucu/istemci) | Bu modül |
| 80 | TCP | HTTP | Bu modül |
| 123 | UDP | NTP (saat eşitleme) | M11 |
| 443 | TCP | HTTPS | Bu modül |
| 6443 | TCP | Kubernetes / OpenShift API sunucusu | M06'dan itibaren (`oc login https://api…:6443`) |
| 22623 | TCP | OpenShift Machine Config Server (kurulum sırasında node'lar kullanır) | M18 |
| 2379–2380 | TCP | etcd | M09 |
| 8080 / 8443 | TCP | Root olmayan uygulamaların sık kullandığı HTTP / HTTPS portları | M03, M07 |

### 5.7 HTTP/HTTPS ve TLS'e giriş

#### İstek ve yanıt

HTTP metin tabanlı, istek–yanıt düzeninde çalışan bir protokoldür. İstemci bir **istek** gönderir, sunucu bir **yanıt** döner.

```text
GET /index.html HTTP/1.1          ← istek satırı: yöntem, yol, sürüm
Host: www.ornek.com               ← başlıklar (headers)
User-Agent: curl/8.12.1
Accept: */*
                                  ← boş satır: başlıklar bitti
```

```text
HTTP/1.1 200 OK                   ← durum satırı: sürüm, durum kodu, açıklama
Content-Type: text/html
Content-Length: 1256
                                  ← boş satır
<!doctype html> ...               ← gövde (body)
```

#### Yöntemler

| Yöntem | Amaç |
|---|---|
| `GET` | Bir kaynağı oku |
| `HEAD` | Yalnızca başlıkları al (gövde yok); `curl -I` bunu kullanır |
| `POST` | Yeni veri gönder / oluştur |
| `PUT` / `PATCH` | Bir kaynağı tamamen / kısmen güncelle |
| `DELETE` | Bir kaynağı sil |

Kubernetes ve OpenShift API'si de HTTP üzerinden çalışan bir REST API'dir: `oc get pods` arka planda bir `GET` isteği, `oc delete` bir `DELETE` isteğidir (M04, M06).

#### Durum kodu aileleri

| Aile | Anlamı | Sık görülenler |
|---|---|---|
| `1xx` | Bilgi | `101 Switching Protocols` (WebSocket) |
| `2xx` | Başarılı | `200 OK`, `201 Created`, `204 No Content` |
| `3xx` | Yönlendirme | `301` kalıcı, `302` geçici yönlendirme; `304 Not Modified` |
| `4xx` | İstemci hatası | `400` hatalı istek, `401` kimlik doğrulama gerekli, `403` yetki yok, `404` bulunamadı |
| `5xx` | Sunucu hatası | `500` iç hata, `502` ağ geçidi arkadaki sunucudan geçersiz yanıt aldı, `503` servis kullanılamıyor, `504` ağ geçidi zaman aşımı |

> **İpucu:** `502`, `503` ve `504` çoğu zaman bir **ara katmanın** (yük dengeleyici, ters vekil sunucu, OpenShift router) arkasındaki uygulamaya ulaşamadığını gösterir. OpenShift'te bir `Route`'un arkasında hazır Pod yoksa router'ın kendi `503` sayfasını görürsünüz (M07, M08).

#### `Host` başlığı: aynı IP'de onlarca site

Tek bir IP adresinde yüzlerce web sitesi barınabilir. Sunucu hangi sitenin istendiğini IP'den değil, istekteki **`Host` başlığından** anlar. Buna ad tabanlı sanal barındırma (name-based virtual hosting) denir. HTTPS'te aynı bilgi, şifreleme başlamadan önce TLS el sıkışmasındaki **SNI** alanında da gönderilir; böylece sunucu doğru sertifikayı seçebilir.

`curl`'de bir adı DNS'e sormadan belirli bir IP'ye yönlendirip doğru `Host` başlığını ve SNI'yi göndermek için `--resolve` seçeneği kullanılır:

```bash
curl -v --resolve www.ornek.com:443:203.0.113.10 https://www.ornek.com/
```

**Açıklama:** `--resolve ad:port:IP`, yalnızca bu komut için "`www.ornek.com:443` = `203.0.113.10`" eşlemesi yapar. `curl` yine `Host: www.ornek.com` gönderir. DNS kaydı henüz hazır olmayan bir siteyi veya bir `Route`'u test etmenin standart yoludur. (Bu örnekteki adres dokümantasyon adresidir; komut gerçek bir siteye bağlanmaz.)

> **OpenShift'te karşılığı:** OpenShift router'ı (Ingress Controller) cluster'daki bütün `Route`'lar için aynı IP'leri kullanır ve gelen isteği `Host` başlığına (HTTPS'te SNI'ye) bakarak doğru uygulamaya iletir. "Aynı IP'de onlarca site nasıl barınır?" sorusunun OpenShift'teki yanıtı `Route`'tur (M07).

#### TLS ne sağlar?

HTTPS, HTTP'nin **TLS** ile şifrelenmiş halidir. TLS üç şey sağlar:

1. **Gizlilik:** Aradaki kimse içeriği okuyamaz.
2. **Bütünlük:** İçerik yolda değiştirilirse fark edilir.
3. **Kimlik doğrulama:** Konuştuğunuz sunucunun gerçekten `example.com` olduğunu sertifika sayesinde doğrularsınız.

#### Sertifika, CA ve güven zinciri

Sertifika, sunucunun açık anahtarını ve kimlik bilgilerini taşıyan, bir **sertifika otoritesince (CA)** imzalanmış bir belgedir. Önemli alanları:

| Alan | Anlamı |
|---|---|
| Subject (konu) | Sertifikanın kime verildiği, ör. `CN=example.com` |
| Subject Alternative Name (SAN) | Sertifikanın geçerli olduğu bütün adlar ve IP'ler. Tarayıcılar ad kontrolünü burada yapar. |
| Issuer (veren) | Sertifikayı imzalayan CA |
| Geçerlilik (`notBefore`, `notAfter`) | Hangi tarihler arasında geçerli olduğu |

Tarayıcınız veya `curl`, sunucunun sertifikasından başlayarak imza zincirini yukarı doğru izler: sunucu sertifikasını bir ara CA, ara CA'yı bir kök CA imzalamıştır. Kök CA işletim sisteminizin **güven deposunda** (trust store) varsa zincir güvenilirdir. RHEL'de güven deposu `/etc/pki/ca-trust/` altındadır; kuruma ait bir CA'yı güvenilir kılmak `update-ca-trust` ile yapılır (M11).

Bir **kendinden imzalı sertifikada** subject ile issuer aynıdır; onu hiçbir tanınmış CA onaylamamıştır. Tarayıcı bu yüzden "bağlantınız gizli değil" uyarısı, `curl` ise `SSL certificate problem: self-signed certificate` hatası verir. Bu, şifreleme olmadığı anlamına gelmez; **kimliğin doğrulanamadığı** anlamına gelir.

> **Uyarı:** `curl -k` (veya `--insecure`) sertifika doğrulamasını tamamen kapatır. Yalnızca ne yaptığınızı bildiğiniz bir lab ortamında, geçici olarak kullanın. Doğru çözüm, sertifikayı imzalayan CA'yı `--cacert` ile göstermek veya güven deposuna eklemektir.

> **OpenShift'te karşılığı:** OpenShift Local, uygulama adresleri için kendi ürettiği bir sertifika kullanır; tarayıcıda ve `curl`'de bu yüzden güven uyarısı görürsünüz (M06). `oc login --insecure-skip-tls-verify` seçeneği aynı riski taşır. `Route` nesnesinin TLS sonlandırma türleri (`edge`, `passthrough`, `reencrypt`) M07 ve M14'te anlatılır.

#### `curl -v` çıktısını katmanlara ayırmak

```bash
curl -v -o /dev/null https://example.com/
```

**Açıklama:** `-v` (verbose) bağlantının her adımını yazar; `-o /dev/null` sayfa içeriğini ekrana basmak yerine atar, böylece yalnızca ayrıntıları görürsünüz.

**Örnek çıktı** (kısaltılmıştır; adresler, sertifika bilgileri ve sürümler sizde farklı olacaktır):

```text
* Host example.com:443 was resolved.                              ← durak 2: DNS
* IPv6: 2606:4700:10::ac42:93f3, 2606:4700:10::6814:179a
* IPv4: 104.20.23.154, 172.66.147.243
*   Trying 104.20.23.154:443...                                   ← durak 5: TCP
* Connected to example.com (104.20.23.154) port 443
* ALPN: curl offers h2,http/1.1
* TLSv1.3 (OUT), TLS handshake, Client hello (1):                 ← durak 6: TLS
* TLSv1.3 (IN), TLS handshake, Server hello (2):
* TLSv1.3 (IN), TLS handshake, Certificate (11):
* SSL connection using TLSv1.3 / TLS_AES_256_GCM_SHA384
* Server certificate:
*  subject: CN=example.com
*  start date: ...
*  expire date: ...
*  subjectAltName: host "example.com" matched cert's "example.com"
*  issuer: C=US; O=...; CN=...
*  SSL certificate verify ok.
> GET / HTTP/2                                                    ← durak 7: HTTP isteği
> Host: example.com
> User-Agent: curl/8.12.1
> Accept: */*
>
< HTTP/2 200                                                      ← HTTP yanıtı
< content-type: text/html
```

`*` ile başlayan satırlar `curl`'ün kendi açıklamalarıdır; `>` giden istek, `<` gelen yanıttır. LAB-02-04'te bu çıktıyı kendi makinenizde işaretleyeceksiniz.

### 5.8 Gözlem araçları

| Soru | Araç | Örnek komut |
|---|---|---|
| Adresim, maskem ne? Arayüzüm açık mı? | `ip addr` | `ip -br addr` |
| Paketlerim nereye gidiyor? Ağ geçidim kim? | `ip route` | `ip route`, `ip route get 8.8.8.8` |
| Aynı ağdaki komşularımın MAC adresleri? | `ip neigh` | `ip neigh` |
| Hedefe ulaşabiliyor muyum (ICMP)? | `ping` | `ping -c 3 8.8.8.8` |
| Yol üzerindeki atlamalar neler? | `tracepath`, `traceroute` | `tracepath -n 8.8.8.8` |
| Hangi portlar dinleniyor, hangi bağlantılar açık? | `ss` | `sudo ss -tulnp` |
| Bu ad hangi IP? DNS ne diyor? | `dig`, `host` | `dig +short example.com` |
| Uygulamalar bu adı nasıl çözüyor (`/etc/hosts` dahil)? | `getent` | `getent ahosts example.com` |
| Servis HTTP düzeyinde yanıt veriyor mu? | `curl` | `curl -v http://127.0.0.1:8080/` |
| Sertifika kimin, ne zaman bitiyor? | `openssl s_client` | `openssl s_client -connect example.com:443 -servername example.com` |
| NetworkManager arayüzü nasıl yapılandırmış? | `nmcli` (salt okuma) | `nmcli device show` |
| Kabloda gerçekte ne geçiyor? | `tcpdump` | `sudo tcpdump -ni any port 53` |

Önemli seçeneklerin anlamı:

- `ip -br` (brief): tek satırlık özet. `ip -4` / `ip -6`: yalnızca IPv4 / IPv6.
- `ping -c 3`: üç paket gönderip durur (vermezseniz `Ctrl+C`'ye kadar sürer).
- `tracepath -n`, `traceroute -n`: adları çözmeye çalışmadan yalnızca IP göster (daha hızlı).
- `ss -t` TCP, `-u` UDP, `-l` yalnızca dinleyenler, `-n` sayısal (port adlarını çevirme), `-p` süreci göster (başka kullanıcıların süreçleri için `sudo` gerekir).
- `curl -v` ayrıntılı, `-I` yalnızca başlıklar, `-s` sessiz, `-o /dev/null` gövdeyi at, `-w '%{http_code}\n'` yalnızca durum kodunu yaz, `--connect-timeout 5` bağlantı için en fazla 5 saniye bekle.

> **Not:** `ifconfig`, `netstat` ve `route` komutlarını eski kılavuzlarda görebilirsiniz. Bunlar eski `net-tools` paketindendir; RHEL'de yerlerini `ip` ve `ss` almıştır. Bu kursta yalnızca `ip` ve `ss` kullanılır.

> **Uyarı:** Bu araçları yalnızca kendi makinenize, kendi lab ortamınıza ve testler için herkese açık olarak sunulan uç noktalara (genel DNS çözümleyicileri, `example.com` gibi) yönlendirin. Başkasına ait sistemlerde port taraması yapmak kurallara ve çoğu ülkede yasalara aykırıdır.

### 5.9 Bulutta ağ: GCP VPC notu

Kurs sahibinin lab makinesi gibi Google Cloud'da (GCP) çalışan bir sanal makine kullanıyorsanız, ağın ev veya ofis ağından birkaç önemli farkı vardır. Bu farkları bilmek hem LAB-02-01 ve LAB-02-02'deki çıktıları yorumlamanız hem de ileride M12 (altyapı ağı) ve M20 (KVM/libvirt) için önemlidir:

- **Yalnızca tekli yayın (unicast):** GCP VPC ağları IPv4 ve IPv6 tekli yayın adreslerini destekler; ağ içinde **yayın (broadcast) ve çoklu yayın (multicast) desteklenmez**. Yayına dayanan yöntemler (ör. DHCP keşfi, ARP ile serbest komşu keşfi) fiziksel bir ağdaki gibi çalışmaz.
- **Linux VM'de `/32` maske:** GCP, Linux sanal makinelerine DHCP ile `/32` maskeli bir adres verir; alt ağın gerçek boyu (ör. `/20`) arayüzde görünmez. Aynı alt ağdaki başka bir VM'e giden trafik bile ağ geçidinin MAC adresine gönderilir. `ip addr` çıktısında `/32` görmeniz bu yüzden normaldir.
- **Ağ geçidi ve ayrılmış adresler:** Her alt ağın ilk adresi (ağ), ikinci adresi (varsayılan ağ geçidi), sondan bir önceki adresi (Google'ın ileride kullanması için ayrılmış) ve son adresi (yayın) VM'lere verilmez.
- **DNS:** VM'ler DHCP kirasıyla çözümleyici olarak metadata sunucusunu (`169.254.169.254`) alır. Bu sunucu hem iç adları (zonal DNS biçiminde `VM_ADI.ZONE.c.PROJE_ID.internal`; burada `ZONE` bölge (region) değil, ör. `europe-west1-b` gibi bir zone'dur) hem de genel adları çözer. `/etc/resolv.conf` dosyanızda bu adresi göreceksiniz.
- **Harici IP ve NAT:** Bir VM'e harici IPv4 adresi verildiğinde Google'ın ağı bu adresle VM'in iç adresi arasında **bire bir NAT** (one-to-one NAT) yapar. LAB-02-02'de harici adresin VM'in kendi arayüzünde görünüp görünmediğini kendiniz kontrol edeceksiniz.

> **İleriye bakış:** Yayın ve katman 2 kısıtları, GCP'deki bir RHEL makinesinde sanal makineleri bir köprü üzerinden doğrudan VPC'ye bağlamayı zorlaştırır. M12 ve M20'de bu yüzden NAT'lı veya yönlendirilmiş sanal ağlar kullanılacaktır. Ayrıntılar o modüllerde, kaynaklarıyla birlikte verilecektir.

### 5.10 Bu modül ve RHCSA

RHCSA sınavı (EX200, RHEL 10 tabanlı) "temel ağ yönetimi" başlığı altında şu hedefleri sayar: IPv4 ve IPv6 adreslerini yapılandırmak, ad çözümlemeyi (hostname resolution) yapılandırmak, ağ servislerinin açılışta başlamasını sağlamak ve `firewalld` ile ağ erişimini kısıtlamak. Bu modülde yapılandırma **yapmıyorsunuz**; adreslerin, maskelerin, ağ geçidinin ve DNS'in ne olduğunu ve nasıl okunduğunu öğreniyorsunuz. Aynı konuların `nmcli` ile **yapılandırılması**, `/etc/hosts` ve çözümleyici ayarlarının kalıcı hale getirilmesi ve `firewalld` M11'de RHCSA hedefleriyle eşlenerek işlenecektir.

---

## 6. Mimari

Bir HTTPS isteğinin uçtan uca akışı (bölüm 5.1'deki yedi durak):

```mermaid
sequenceDiagram
    autonumber
    participant C as İstemci (curl / tarayıcı)
    participant H as /etc/hosts
    participant R as DNS çözümleyici
    participant A as Yetkili DNS sunucusu
    participant G as Ağ geçidi / NAT
    participant S as Web sunucusu :443

    C->>H: example.com için kayıt var mı?
    H-->>C: yok
    C->>R: example.com A? (UDP 53)
    alt önbellekte yok
        R->>A: example.com A? (kök → TLD → yetkili)
        A-->>R: 203.0.113.10, TTL 300
    end
    R-->>C: 203.0.113.10
    Note over C,G: Hedef kendi alt ağımda değil → paket ağ geçidine
    C->>G: SYN → 203.0.113.10:443 (kaynak 192.168.1.25)
    G->>S: SYN (kaynak NAT ile genel adrese çevrildi)
    S-->>G: SYN-ACK
    G-->>C: SYN-ACK
    C->>S: ACK (TCP bağlantısı kuruldu)
    C->>S: TLS ClientHello (SNI: example.com)
    S-->>C: ServerHello + sertifika
    Note over C: Sertifika zinciri ve ad (SAN) doğrulanır
    C->>S: HTTP GET / (Host: example.com) — şifreli
    S-->>C: HTTP 200 + sayfa — şifreli
```

Lab makinesinin kendi içindeki ağ bileşenleri (LAB-02-02'deki Podman köprüsüyle birlikte):

```mermaid
flowchart LR
    subgraph M["Lab makinesi (RHEL 10)"]
        P1["curl, dig, python3 http.server<br/>openssl s_server"]
        LO["lo<br/>127.0.0.1"]
        BR["Podman köprüsü<br/>ör. 10.89.0.1/24"]
        C1["container m02-a<br/>10.89.0.x"]
        C2["container m02-b<br/>10.89.0.y"]
        NIC["Ağ arayüzü<br/>ör. eth0 / enp1s0"]
        P1 --- LO
        C1 --- BR
        C2 --- BR
        BR -- "yönlendirme + maskeleme" --> NIC
    end
    NIC --> GW["Varsayılan ağ geçidi<br/>(ev modemi / bulut ağı)"]
    GW -- "NAT" --> NET(("İnternet"))
    NET --- DNS["DNS çözümleyiciler"]
    NET --- WEB["example.com :443"]
```

> **Not:** Diyagramlar bu dosyanın içinde Mermaid kaynağı olarak tutulur. GitHub bu blokları otomatik çizer.

## 7. Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu

Bu modül OpenShift kullanmaz; uyumluluk lab ortamıyla ilgilidir.

| Ortam | Durum | Bilinen farklar |
|---|---|---|
| RHEL 10 (GCP VM, PAYG imajı `rhel-cloud/rhel-10`) | Ana yol (kurs sahibinin ortamı), DOCUMENTED | Depolar RHUI'den gelir; `subscription-manager` kaydı yapılmaz. `/32` maske, metadata DNS (`169.254.169.254`), bire bir NAT; bölüm 5.9. |
| RHEL 10 (yerel sanal makine veya BYOS bulut imajı) | Uyumlu, DOCUMENTED | Paket kurmak için ücretsiz Developer Subscription ile kayıt gerekir. |
| AlmaLinux / Rocky Linux / CentOS Stream 10 | Uyumlu, DOCUMENTED | Paket adları aynıdır (CentOS Stream 10 depolarında kontrol edildi). Çıktılardaki sürüm numaraları farklı olabilir. |
| WSL2 içinde RHEL | Uyumlu, kısıtlı | Varsayılan ağ modu NAT'tır: Linux tarafı Windows'un arkasında ayrı bir sanal ağdadır; ağ geçidi Windows'tur. `/etc/resolv.conf` WSL tarafından üretilir. NetworkManager çalışmıyor olabilir, bu durumda `nmcli` adımları atlanır (doğrulanmalı). LAB-02-02'deki Podman adımları WSL2'de doğrulanmadı. |
| `linux-lab` container (yedek yol) | Kısıtlı | Container'ın kendi ağ ad alanı vardır: arayüz ve rota sayısı azdır, NetworkManager ve DHCP yoktur, DNS ayarı container çalışma ortamından (Podman) gelir. Rootless Podman'da container ağı varsayılan olarak `pasta` ile kurulur ve container ana makinenin adres bilgilerini kopyalayabilir. LAB-02-02'nin NAT gözlem adımları container içinde yapılamaz. Her labda farklar ayrıca belirtilmiştir. |

**RHEL 10 ile gelen ilgili değişiklik:** `dhcp-client` (`dhclient`) paketi kaldırılmıştır; DHCP istemcisi NetworkManager'ın kendi istemcisidir (`dhcp=internal`, varsayılan). NetworkManager dışı kullanım için önerilen alternatif `dhcpcd`'dir. Kaynak: RHEL 10 "Considerations in adopting RHEL 10", Networking bölümü (arama dizininde bölüm 18 olarak görünüyor) ve "Planning infrastructure services" sayfası. Bu sayfalara otomatik erişim engellendiği için içerik arama dizinindeki metinden okunmuştur; doküman metni doğrulanmalı. Davranış RHEL 10.3 GCP VM'de gözlendi (2026-12-08): `dhcp-client` kurulu değil ve RHUI depolarında bulunmuyor, `dhcpcd` depoda mevcut (kurulu değil), `/usr/sbin/dhclient` yok, `NetworkManager --print-config` çıktısında `# dhcp=internal` (varsayılan).

**Sürümler:** Bu modülde bir ürün sürümüne bağlı komut yoktur. Örnek çıktılardaki araç sürümleri (ör. `DiG 9.18.33`, `curl/8.12.1`) CentOS Stream 10 depolarındaki paketlerden alınmış temsili değerlerdir.

## 8. Uygulamalı Çalışma

Labları sırayla yapın.

| Lab | Başlık | Süre | Tür | Ortam | Yetki |
|---|---|---|---|---|---|
| [`LAB-02-01`](labs/LAB-02-01-ip-addressing-subnetting-dhcp.md) | IP Adresleme, Subnetting ve DHCP Gözlemi | 30 dk | rehberli | RHEL 10 makinesi + kendi bilgisayarınız | Normal kullanıcı |
| [`LAB-02-02`](labs/LAB-02-02-routing-and-nat.md) | Routing ve NAT'ı Gözlemleme | 25 dk | rehberli | RHEL 10 makinesi | `sudo` (Podman ağı, `tcpdump`) |
| [`LAB-02-03`](labs/LAB-02-03-dns-with-dig.md) | `dig` ile DNS Sorguları | 25 dk | rehberli | RHEL 10 makinesi | `sudo` (`/etc/hosts`) |
| [`LAB-02-04`](labs/LAB-02-04-ports-http-tls.md) | Portlar, HTTP ve TLS: `ss`, `curl`, `openssl` | 25 dk | rehberli | RHEL 10 makinesi | Normal kullanıcı (`ss -p` için `sudo`) |
| [`LAB-02-05`](labs/LAB-02-05-site-unreachable-challenge.md) | Challenge: "Siteye Erişemiyorum" | 15 dk | challenge (betikle veya eşli çalışma) | RHEL 10 makinesi | `sudo` (`/etc/hosts`) |

Bütün labların öğrenci başına ortamı kendi lab makinesidir (paylaşımlı küme gerekmez). Süreler planlama tahminidir; ölçülmemiştir.

## 9. Günlük Operasyon, Güvenlik, Performans, Yüksek Erişilebilirlik, Yedekleme

- **Günlük operasyon:** Bir ağ sorununa her zaman aynı sırayla bakın (bölüm 11). Bir şeyi değiştirmeden önce mevcut durumu (`ip addr`, `ip route`, `/etc/resolv.conf`, `/etc/hosts`) not edin; geri dönüş yolu hep elinizde olsun.
- **Güvenlik:**
  - Lab sunucularını yalnızca `127.0.0.1` adresinde dinletin. `0.0.0.0` makineyi bütün ağa açar; bir bulut sanal makinesinde bu, internete açmak anlamına gelebilir.
  - Ürettiğiniz özel anahtarları (`key.pem`) paylaşmayın, repoya koymayın; lab sonunda silin.
  - `curl -k` ve `--insecure-skip-tls-verify` yalnızca bilinçli, geçici kullanım içindir.
  - Bir bağlantı sorununu "çözmek" için güvenlik duvarını veya SELinux'u kapatmayın; önce nedeni bulun.
  - Başkasına ait sistemlerde tarama yapmayın (bölüm 5.8).
- **Performans:** DNS gecikmesi her isteğin önüne eklenir; `dig` çıktısındaki `Query time` değeri ve önbellekli/önbelleksiz sorgu farkı (LAB-02-03) bunu gösterir. Ayrıntılı ağ performansı (MTU, bant genişliği) M12'dedir.
- **Yüksek erişilebilirlik:** Bu modülde uygulanmaz. Bir ada birden çok `A` kaydı verilmesi gibi temel fikirler 5.4'te geçer; sanal IP ve yük dengeleyici M12'dedir.
- **Yedekleme:** Bu modülde uygulanmaz. Lablarda değiştirdiğiniz tek sistem dosyası `/etc/hosts`'tur; değiştirmeden önce yedeğini alır, lab sonunda işaretli satırları silersiniz.

## 10. Otomasyon

Bu modülde uygulanmaz. Kursun ilkesi "önce elle, sonra otomasyon"dur; ağ yapılandırmasının `nmcli` ile elle yapılması M11'de, Ansible ile otomasyonu M27'de gelir. LAB-02-05'te kullanılan yardımcı betik (`scripts/m02/site-challenge.sh`; alt komutlar `setup`, `break [1|2]`, `check`, `status`, `reveal`, `reset`) bir otomasyon örneği değil, yalnızca challenge için kasıtlı arıza oluşturan bir lab aracıdır. Betik RHEL 10.3 GCP VM'de prova edildi (2026-12-08, `evidence/LAB-02-05.md`); sınıfta eşli çalışma yolu yine de yedek olarak kullanılabilir.

## 11. Sık Karşılaşılan Sorunlar ve Sorun Giderme

### Katmanlı teşhis sırası

"Siteye erişemiyorum" dendiğinde rastgele komut denemek yerine yolculuğu baştan izleyin. Her adım bir öncekinin çalıştığını varsayar:

```mermaid
flowchart TD
    A["Siteye erişilemiyor"] --> B{"1. Adresim ve ağ geçidim var mı?<br/>ip -br addr · ip route"}
    B -- "Hayır" --> B1["Arayüz / DHCP / statik ayar sorunu<br/>nmcli device show"]
    B -- "Evet" --> C{"2. Ad çözülüyor mu?<br/>getent ahosts AD · dig AD"}
    C -- "Hayır / yanlış IP" --> C1["DNS veya /etc/hosts sorunu<br/>/etc/resolv.conf · /etc/hosts"]
    C -- "Evet" --> D{"3. Hedefe yol var mı?<br/>ip route get IP · ping · tracepath"}
    D -- "Hayır" --> D1["Routing / ağ geçidi / güvenlik duvarı"]
    D -- "Evet veya ICMP kapalı" --> E{"4. Port açık mı?<br/>curl -v · ss -tlnp (sunucuda)"}
    E -- "refused" --> E1["Servis çalışmıyor, yanlış port<br/>veya yanlış adreste dinliyor"]
    E -- "timeout" --> E2["Güvenlik duvarı / yanlış IP / yol"]
    E -- "bağlandı" --> F{"5. HTTP / TLS yanıtı doğru mu?<br/>curl -v · openssl s_client"}
    F -- "4xx / 5xx" --> F1["Uygulama veya ara katman sorunu<br/>yol, Host başlığı, arkadaki servis"]
    F -- "sertifika hatası" --> F2["Ad uyuşmazlığı, süre dolmuş,<br/>güvenilmeyen CA"]
    F -- "200" --> G["Ağ tarafı sağlam;<br/>sorun istemcide veya içerikte"]
```

> **Not:** `ping` yanıt vermiyor diye hedef kapalı değildir. Pek çok sunucu ve ağ ICMP'yi engeller. 3. adımda `ping` başarısızsa 4. adımı yine de deneyin.

### Üç klasik durum

**"`ping` çalışıyor ama site açılmıyor."** IP katmanı sağlam demektir. Sorun daha yukarıdadır: port (servis çalışmıyor, güvenlik duvarı portu kapatıyor), HTTP (yanlış yol, `Host` başlığı) veya TLS (sertifika). `curl -v` ile bağlantının hangi satırda durduğuna bakın.

**"IP ile açılıyor, adla açılmıyor."** Sorun neredeyse her zaman ad çözümlemededir: DNS kaydı yok veya yanlış, `/etc/hosts`'ta unutulmuş bir satır var ya da çözümleyiciye ulaşılamıyor. `getent ahosts AD` ile `dig AD` çıktılarını karşılaştırın: farklıysa `/etc/hosts`'a bakın. HTTPS'te IP ile açılıp adla açılmama durumunda SNI/sertifika da etkendir.

**"Connection refused" ile "timeout" farkı.** Refused: makineye ulaştınız, portta kimse yok → sunucuda `ss -tlnp` ile programın hangi adres ve portta dinlediğine bakın. Timeout: yanıt hiç gelmedi → adresin doğruluğunu, rotayı ve güvenlik duvarını kontrol edin (bölüm 5.6).

### Sorun tablosu

| Belirti | Olası neden | Teşhis komutu | Çözüm |
|---|---|---|---|
| `curl: (6) Could not resolve host` | Ad DNS'te yok, yazım hatası, çözümleyiciye ulaşılamıyor | `getent ahosts AD`, `dig AD`, `cat /etc/resolv.conf` | Adı kontrol edin; `dig @8.8.8.8 AD` ile başka bir çözümleyiciyi deneyin; `/etc/resolv.conf`'taki sunucuya ulaşılabildiğini doğrulayın. |
| `curl: (7) Failed to connect to HOST port N after X ms: Could not connect to server` (`-v` ile: `connect to … failed: Connection refused`) | Portta dinleyen yok; servis durmuş; yanlış port; servis yalnızca `127.0.0.1`'de dinliyor | Sunucuda `ss -tlnp`, `systemctl status SERVİS` | Servisi başlatın, doğru portu kullanın, dinleme adresini düzeltin. |
| `curl: (28) … timed out` | Güvenlik duvarı paketi düşürüyor; yanlış IP; rota yok | `ip route get IP`, `tracepath -n IP` | IP'yi doğrulayın; güvenlik duvarı kurallarını inceleyin (M11). |
| `curl: (60) SSL certificate problem` | Kendinden imzalı sertifika, güvenilmeyen CA, ad uyuşmazlığı, süresi dolmuş sertifika | `openssl s_client -connect AD:443 -servername AD` + `openssl x509 -noout -subject -issuer -dates` | CA'yı `--cacert` ile verin veya güven deposuna ekleyin; adın SAN'da olduğundan emin olun. `-k` kalıcı çözüm değildir. |
| `dig` doğru IP veriyor ama uygulama başka IP'ye gidiyor | `/etc/hosts`'ta eski satır | `getent ahosts AD`, `grep AD /etc/hosts` | Satırı silin. |
| `ping: connect: Network is unreachable` | Varsayılan rota yok | `ip route` | DHCP'yi veya statik ayarları kontrol edin (`nmcli device show`). |
| `ping` yanıt yok, ama `curl` çalışıyor | ICMP engellenmiş | — | Sorun değil; ICMP'ye güvenmeyin. |
| DNS kaydını değiştirdim, eski IP geliyor | Önbellekteki yanıtın TTL'si dolmadı | `dig AD` (TTL sütunu), `dig @YETKİLİ_SUNUCU AD` | TTL dolmasını bekleyin; değişikliklerden önce TTL'yi düşürün. |
| HTTP `503` | Ara katman (router, vekil) arkadaki uygulamaya ulaşamıyor | `curl -v`, uygulama logları | Arkadaki uygulamanın çalıştığını ve hazır olduğunu doğrulayın. |

## 12. Gerçek Hayat Senaryosu

**"Uygulama dağıtıldı, Route adresi çözümlenmiyor."**

Bir yazılım ekibi yeni uygulamasını şirketin test cluster'ına dağıtır ve OpenShift'in verdiği `https://siparis-test.apps.ocp-test.sirket.local` adresini tarayıcıya yazar: "Bu siteye ulaşılamıyor." Ekip önce uygulamayı suçlar ve Pod loglarını incelemeye başlar; loglar temizdir.

Platform ekibinden bir mühendis bölüm 11'deki sırayı izler:

1. **Adres ve ağ geçidi:** Geliştiricinin dizüstü bilgisayarı ağa bağlı, `ip route` (Windows'ta `route print`) varsayılan rotayı gösteriyor.
2. **Ad çözümleme:** `dig siparis-test.apps.ocp-test.sirket.local` → `status: NXDOMAIN`. Ad çözülmüyor. Uygulamaya hiç istek gitmemiş; Pod loglarının temiz olması bu yüzden.
3. Mühendis cluster'ın başka bir uygulamasını dener: `dig console-openshift-console.apps.ocp-test.sirket.local` → o da `NXDOMAIN`. Sorun tek bir `Route`'ta değil, bütün `*.apps` alanında.
4. Kurum DNS'ine bakıldığında, haftalık bakımda DNS sunucusu taşınırken `*.apps.ocp-test.sirket.local` joker kaydının unutulduğu görülür. Kayıt geri eklenir.
5. Hemen ardından bazı geliştiriciler hâlâ hata alır: çözümleyicileri `NXDOMAIN` yanıtını önbelleğe almıştır (olumsuz önbellek). Birkaç dakika sonra sorun kendiliğinden geçer.
6. Mühendis doğrulamayı `curl -v https://siparis-test.apps.ocp-test.sirket.local` ile yapar: DNS çözülüyor, TCP 443'e bağlanılıyor, sertifika şirket CA'sı tarafından imzalanmış, yanıt `200`.

**Ders:** Sorun uygulamada değil 2. duraktaydı. Katmanlı teşhis, ekibin bir saatini Pod loglarında kaybetmesini önleyebilirdi. Bu senaryodaki adımların her birini bu modülde öğrendiniz; `Route` ve router'ın kendisi M07'de gelecek.

## 13. Mini Proje

### "Bir web isteğinin yolculuğu"

**Görev:** Seçtiğiniz bir HTTPS sitesi için (ör. `https://docs.redhat.com` veya `https://example.com`) kendi lab makinenizden çıkan isteğin yedi durağını komut çıktılarıyla belgeleyin ve kısa bir Markdown raporu yazın. Raporu M00'da açtığınız kişisel reponuza `m02-yolculuk.md` adıyla gönderin.

**Raporda bulunması gerekenler** (her madde için kullandığınız komut + çıktının ilgili kısmı + bir-iki cümlelik yorum):

1. **Durak 1:** Lab makinenizin IP adresi ve ön eki, varsayılan ağ geçidi, bu bilgilerin nereden geldiği (DHCP / statik).
2. **Durak 2:** Sitenin DNS yanıtı (A ve varsa AAAA, CNAME zinciri), yanıtı veren çözümleyici ve TTL. Aynı sorguyu iki kez çalıştırıp TTL'nin nasıl değiştiğini yorumlayın.
3. **Durak 3–4:** `ip route get <sitenin IP'si>` çıktısı; ilk atlamanın ağ geçidiniz olduğunu gösteren bir `tracepath` çıktısı (yanıt vermeyen atlamalar olabilir; bunu yorumlayın); dışarıya hangi adresle çıktığınız ve NAT olup olmadığı.
4. **Durak 5:** Hedef port ve TCP bağlantısının kurulduğunu gösteren `curl -v` satırı.
5. **Durak 6:** Sertifikanın konusu (subject), SAN'daki ad, veren kurum (issuer) ve geçerlilik tarihleri.
6. **Durak 7:** HTTP durum kodu ve sunucunun döndüğü iki başlık.
7. **Kapanış:** "Bu durak bozulsaydı hangi hatayı görürdüm?" sorusunu her durak için tek cümleyle yanıtlayın.

**Kurallar:**

- Raporda genel IP adresiniz (ev modemi veya bulut harici IP'si), kullanıcı adınız, proje kimliğiniz veya makine adınız görünmemelidir. Bunları `<GENEL_IP>`, `<PROJE_ID>` gibi yer tutucularla değiştirin. Özel adresler (`10.x`, `192.168.x`) kalabilir.
- Başkasına ait bir sistemde port taraması yapmayın; yalnızca bir HTTPS isteği gönderin.

Değerlendirme ölçütleri eğitmen tarafındadır; özetle her durağın kanıtına ve yorumun doğruluğuna bakılır.

## 14. Değerlendirme

- **Quiz:** `quiz.md` — 23 soru.
- **Hızlı not sayfası:** `cheatsheet.md` — "hangi soru → hangi komut", CIDR tablosu, DNS kayıt türleri, iyi bilinen portlar, HTTP durum kodu aileleri, teşhis sırası.
- **Alıştırma seti:** Bölüm 5.2 sonundaki 10 soru.
- **Mülakat soruları:** Bu modülde uygulanmaz; Seviye 2 ve sonrasında verilir.

## 15. Kaynaklar

Hepsi 2026-12-07 tarihinde kontrol edilmiştir.

- Özel IPv4 adresleri — RFC 1918: <https://www.rfc-editor.org/rfc/rfc1918>
- Dokümantasyon adresleri — RFC 5737 (IPv4), RFC 3849 (IPv6): <https://www.rfc-editor.org/rfc/rfc5737>, <https://www.rfc-editor.org/rfc/rfc3849>
- Paylaşımlı adres alanı (CGNAT) — RFC 6598: <https://www.rfc-editor.org/rfc/rfc6598>
- Yerel bağlantı adresleri — RFC 3927: <https://www.rfc-editor.org/rfc/rfc3927>
- IANA özel amaçlı IPv4 adres kayıt defteri: <https://www.iana.org/assignments/iana-ipv4-special-registry/>
- Ayrılmış alan adları (`example.com`, `.test`) — RFC 2606, RFC 6761: <https://www.rfc-editor.org/rfc/rfc2606>, <https://www.rfc-editor.org/rfc/rfc6761>
- "Null MX" kaydı — RFC 7505: <https://www.rfc-editor.org/rfc/rfc7505>
- Google Cloud VPC ağları (tekli yayın, yayın/çoklu yayın desteği yok): <https://docs.cloud.google.com/vpc/docs/vpc>
- Google Cloud alt ağları (ayrılmış adresler, otomatik mod aralıkları): <https://docs.cloud.google.com/vpc/docs/subnets>
- Google Cloud VM ağ maskeleri (Linux'ta `/32`): <https://docs.cloud.google.com/vpc/docs/compute-instance-netmasks>
- Google Cloud iç DNS (metadata sunucusu, iç ad biçimi): <https://docs.cloud.google.com/compute/docs/internal-dns>
- Google Cloud IP adresleri (bire bir NAT): <https://docs.cloud.google.com/vpc/docs/ip-addresses>
- RHCSA EX200 sınav hedefleri (RHEL 10): <https://www.redhat.com/en/services/training/ex200-red-hat-certified-system-administrator-rhcsa-exam>
- RHEL 10 "Considerations in adopting RHEL 10" — Networking (dhcp-client kaldırılması): <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/considerations_in_adopting_rhel_10/networking> (otomatik erişimde HTTP 403; içerik arama dizininden okundu)
- RHEL 10 "Planning infrastructure services" (`dhcp-client` yerine `dhcpcd` / Kea önerisi): <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/plan-infrastructure_services> (arama dizininden okundu; doğrulanmalı)
- CentOS Stream 10 paket depoları (paket adları için dolaylı kaynak): <https://mirror.stream.centos.org/10-stream/>
- OpenShift kurulum yapılandırma parametreleri (`clusterNetwork`, `serviceNetwork`, `hostPrefix` varsayılanları), 4.22 ve 5.0 doküman kaynağı: <https://github.com/openshift/openshift-docs/blob/enterprise-4.22/modules/installation-configuration-parameters.adoc>, <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-configuration-parameters.adoc>
- OpenShift kullanıcı sağlamalı altyapı DNS gereksinimleri (`api`, `api-int`, `*.apps`): <https://github.com/openshift/openshift-docs/blob/enterprise-4.22/modules/installation-dns-user-infra.adoc>
- OpenShift Local ağ ve DNS adları (`crc.testing`, `apps-crc.testing`): <https://github.com/crc-org/docs/blob/main/modules/ROOT/pages/networking.adoc>
- Kubernetes `Service` ve Pod DNS kayıtları (SRV dahil): <https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/>
- WSL ağ modları: <https://learn.microsoft.com/en-us/windows/wsl/networking>
- Windows `ipconfig`: <https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/ipconfig>
- Podman ağ kavramları ve `containers.conf` varsayılanları: <https://github.com/containers/podman/blob/main/docs/tutorials/basic_networking.md>, <https://github.com/containers/common/blob/main/docs/containers.conf.5.md>

## 16. Kabul Kriterleri ve Doğrulama Durumu

- [ ] Tüm lablar en az bir kez sahibi tarafından RHEL 10 makinesinde çalıştırıldı ve arındırılmış çıktılar `evidence/` altına kaydedildi
- [ ] "Doğrulanmalı" diye işaretlenen maddeler ([`instructor/field-notes.md`](instructor/field-notes.md) sonundaki liste) gözlemlendi ve materyal güncellendi
- [ ] LAB-02-05 yardımcı betiği (`scripts/m02/site-challenge.sh`, arayüz: `setup | break [1|2] | check | status | reveal | reset`) gerçek bir RHEL 10 makinesinde prova edildi ve lab ile uyumlu (RHEL 10.3 GCP VM provası: geçti, 2026-12-08; sahibin kendi makinesinde denemesi bekliyor)
- [ ] Slayt taslağı, quiz ve cheat sheet üretildi
- [ ] Teknik ve Türkçe inceleme yapıldı
- [ ] [`instructor/field-notes.md`](instructor/field-notes.md) sahibi tarafından dolduruldu ve maddeleri materyale işlendi

**Durum:** `DOCUMENTED` · VM provası: geçti (2026-12-08). Beş lab RHEL 10.3 GCP VM'de baştan sona prova edildi; temizlenmiş çıktılar `evidence/LAB-02-01.md` … `LAB-02-05.md` altındadır. Bu prova sahibin kendi çalıştırması değildir; `FUNCTIONALLY_VERIFIED` için sahibin çalıştırması gerekir. Çalıştırılmayan yollar: yerel VM, WSL2, `linux-lab` container ve LAB-02-01 Adım 5 (kendi bilgisayarınız).
