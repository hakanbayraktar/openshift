# M02 — Ağ Temelleri: Slayt Metni ve Konuşmacı Notları

M02 destesinin (`M02-networking-fundamentals.pptx`) slayt metinleri ve konuşmacı notları.

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. Ağ Temelleri
<!-- type: cover -->

- MODÜL 02 · SEVİYE 0 — ÖN HAZIRLIK
- Tarayıcıya https://example.com yazınca ne olur? IP, alt ağ, routing, NAT, DNS, DHCP, port, HTTP ve TLS.
- Süre
- Teori ~120 dk + lab ~120 dk
- Ön koşul
- M00 ve M01 tamamlandı
- Ortam
- RHEL 10 (GCP PAYG) · yedek: linux-lab
- Uygulama
- HTTP · DNS · SSH · DHCP · TLS
- Taşıma
- TCP · UDP · portlar
- İnternet
- IP · ICMP · routing · NAT
- Bağlantı
- Ethernet · Wi-Fi · ARP · MAC
- Lab makinesi
- RHEL 10 · GCP VM veya yerel VM

::: notes
Süre: 2 dk.
M02'ye hoş geldiniz. Bu modül bir ağ uzmanlığı kursu değil: amacımız OpenShift'te karşınıza çıkacak hataları okuyabilecek kadar ağ bilmek.
Sağdaki katmanlar modülün iskeleti: aşağıdan yukarı bağlantı, internet, taşıma ve uygulama katmanları. Hepsini tek bir soru üzerinden öğreneceğiz: tarayıcıya https://example.com yazdığınızda ne olur?
Ana ortamımız GCP üzerindeki bir RHEL 10 makinesi. Lablar kendi makinenizde yapılır; paylaşımlı küme gerekmez.
Soru: Tarayıcıya adres yazıp Enter'a bastığınız anda arka planda ne olduğunu kendi cümlelerinizle anlatabilir misiniz? Cevapları tahtaya yazın; modül sonunda bu listeye döneceğiz.
:::

## 2. OpenShift'te sorunların çoğu ağdan çıkar
<!-- type: cards -->

*Pod logları temiz olabilir; kullanıcı yine de siteye ulaşamaz. Sorun yolda olabilir.*

- Hata ağdadır
- Adres çözülmez, port yanlıştır, sertifikaya güvenilmez ya da uygulama yanlış adreste dinler.
- OpenShift ağın üstünde
- Service, Route ve kurulum (M18) bu modüldeki temellerin üzerine kurulur.
- Tek soru, yedi durak
- https://example.com yazınca olanlar yedi durakta anlatılır; her durak bir labda gözlenir.

**Ana mesaj:** Bu temeli atmazsanız ileride her hata mesajı yabancı gelir; atarsanız birer ipucu olur.

::: notes
Süre: 3 dk.
OpenShift'te karşılaşacağınız sorunların büyük bölümü uygulamanın kendisinden değil ağdan gelir: bir ad çözülmez, bir port yanlış yazılmıştır, bir sertifikaya güvenilmez.
Service, Route ve kurulum konuları bu modüldeki kavramların üzerine kurulu. Temeli bugün atıyoruz.
Gerçek hayat senaryosunu en sonda göreceğiz: ekip bir saat Pod loglarında arıyor, sorun ise DNS'te.
Not: VLAN, köprü, bağ, MTU, sanal IP ve yük dengeleyici yalnızca adı geçen konular; ayrıntıları M12'de.
Soru: Sizce bir uygulama çalışıyor ama kullanıcı ulaşamıyorsa ilk nereye bakılır?
:::

## 3. Bu modülün sonunda neler yapabileceksiniz?
<!-- type: cards -->

- H1 · TCP/IP
- Katman ve protokolleri açıklar.
- H2 · CIDR
- Ağ, yayın, host aralığı hesaplar.
- H3 · Routing
- Paketin yolunu açıklar; rotayı okur.
- H4 · DNS
- dig ile sorgular; zinciri açıklar.
- H5 · DHCP
- Verdiği bilgileri listeler, gösterir.
- H6 · HTTP, TLS
- ss ve curl -v ile adımları ayırır.
- H7 · Teşhis
- Sorunu katman katman giderir.
- Mini proje
- İsteğin yedi durağını belgeler.

**Ana mesaj:** H1–H7 kısa adları quiz sorularına ve mini proje ölçütlerine bağlıdır.

::: notes
Süre: 2 dk.
Yedi hedef ve bir mini proje. Hedeflerin fiillerine dikkat edin: açıklar, hesaplar, okur, sorgular, ayırır, giderir. Hepsi terminalde, elle yapılacak işler.
H2 yani CIDR hesabı atlanamaz bir beceri; blok yöntemiyle elle hesaplayıp ipcalc ile doğrulayacağız.
H7, yani katmanlı teşhis, modülün asıl çıktısı: son labda bir arızayı kendi başınıza bulacaksınız.
Soru: Bu sekiz karttan hangisi size en yabancı geliyor?
:::

## 4. Altı bölüm, beş lab
<!-- type: chevrons -->

*Dört rehberli lab ve bir challenge; yedi durağın her biri bir labda gözlenir.*

- TCP/IP
- yedi durak
- IP, DHCP
- LAB-02-01
- Routing, NAT
- LAB-02-02
- DNS
- LAB-02-03
- Port, HTTP, TLS
- LAB-02-04
- Teşhis
- LAB-02-05
- Oturum 1 · ~2 sa 20 dk
- Adres, alt ağ, DHCP, routing, NAT · LAB-02-01 ve LAB-02-02
- Oturum 2 · ~2 sa 25 dk
- DNS, port, HTTP/TLS, katmanlı teşhis · LAB-02-03, 04, 05

**Ana mesaj:** Önerilen düzen iki oturum: IP ile NAT bir, DNS ile TLS ve teşhis iki.

::: notes
Süre: 1 dk.
Gündem altı bölüm. İlk bölüm lab içermiyor; yedi durağın haritasını çiziyor. Sonraki dört bölümün her biri bir labla bitiyor, altıncı bölümde challenge var.
Önerdiğimiz düzen iki oturum: ilkinde adresleme, DHCP, routing ve NAT; ikincisinde DNS, port, HTTP, TLS ve teşhis. LAB-02-02'deki image indirmesi ve eşli challenge tek uzun oturumda dikkat dağıtıyor.
Toplam yaklaşık dört buçuk saat; mola dahil.
:::

## 5. Labları nerede yapacağız?
<!-- type: compare -->

*Bu modül OpenShift kullanmaz; yalnızca makinede sudo ve internet erişimi gerekir.*

- ANA YOL · RHEL 10 MAKİNESİ
- Gerçek makine: sudo, Podman, tcpdump.
- GCP VM · PAYG imajı
- Depolar RHUI'den gelir; abonelik kaydı yok
- Yerel VM, BYOS, WSL2
- Paket için ücretsiz Developer Subscription
- AlmaLinux, Rocky, CentOS Stream 10
- Uyumlu; kayıt gerekmez
- YEDEK YOL · LINUX-LAB CONTAINER'I
- Her labda farklar ayrıca yazılı.
- M00'da hazırladığınız container
- Hızlı deneme için
- Kısıtlı ağ görünümü
- NetworkManager ve DHCP yok; DNS Podman'dan
- LAB-02-02 NAT adımları yapılmaz
- Eğitmen demosundan izlenir
- vs

**Ana mesaj:** Araçlar: sudo dnf install -y bind-utils traceroute ipcalc iputils iproute openssl python3

::: notes
Süre: 3 dk.
Ana yolumuz bir RHEL 10 makinesi. GCP'deki PAYG, yani kullandıkça öde imajında Red Hat lisansı saatlik ücrete dahil; paket depoları RHUI üzerinden gelir ve subscription-manager ile kayıt yapılmaz.
Kendi bilgisayarınızda yerel VM, BYOS imajı ya da WSL2 kullanıyorsanız ücretsiz Developer Subscription ile kayıt gerekir. AlmaLinux, Rocky ve CentOS Stream 10 kayıt istemez.
Yedek yol linux-lab container'ı; ağ görünümü kısıtlı olduğu için LAB-02-02'nin NAT gözlemleri orada yapılamaz.
Alttaki dnf komutu eksik araçları kurar: dig, traceroute, ipcalc, ping, ip, openssl, python3. curl RHEL 10'da zaten kurulu. Paket adları CentOS Stream 10 ve UBI 10 depolarında kontrol edildi; RHEL 10 depolarındaki adlar doğrulanmalı.
Soru: Sizin lab makineniz hangisi?
:::

## 6. TCP/IP ve yedi durak
<!-- type: section -->

- BÖLÜM 01
- Katmanlar, kapsülleme ve bir web isteğinin yolculuğu: modülün haritası.
- TCP/IP ve OSI katmanları
- Kapsülleme
- Yedi durak
- OpenShift'te aynı yol

::: notes
Süre: 1 dk.
Birinci bölüm: modülün haritasını çiziyoruz. Katmanları, kapsüllemeyi ve yedi durağı anlatacağım; ardından her durağı kendi bölümünde ayrıntılandıracağız.
Soru: Wi-Fi'den kabloya geçtiğinizde tarayıcınızın neden hiçbir şey bilmesi gerekmiyor?
:::

## 7. TCP/IP dört katman, OSI yedi katman
<!-- type: diagram -->

- OSI (7 katman)
- TCP/IP (4 katman)
- Protokoller · veri birimi · adres türü
- L7 Uygulama
- L6 Sunum
- L5 Oturum
- L4 Taşıma
- L3 Ağ
- L2 Veri bağlantısı
- L1 Fiziksel
- 4 · Uygulama
- HTTP · DNS · SSH · DHCP; TLS araya girer
- mesaj · adres: ad, URL
- Route ≈ L7
- 3 · Taşıma
- TCP · UDP
- segment, datagram · adres: port
- Service ≈ L4
- 2 · İnternet
- IP (IPv4, IPv6) · ICMP
- paket · adres: IP adresi
- 1 · Bağlantı
- Ethernet · Wi-Fi · ARP
- çerçeve · adres: MAC adresi

**Ana mesaj:** L4 yük dengeleyici IP ve porta, L7 yönlendirme HTTP başlığına bakar.

::: notes
Süre: 4 dk.
İki model yan yana. İnternetin gerçekten kullandığı model dört katmanlı TCP/IP; sektörde duyduğunuz L4, L7 gibi numaralar yedi katmanlı OSI modelinden geliyor.
Her katman yalnızca kendi işini yapar ve bir altındaki katmanın hizmetini kullanır: bağlantı katmanı aynı yerel ağdaki iletimi, internet katmanı ağlar arası yol bulmayı, taşıma katmanı hangi programa gidileceğini ve güvenilir teslimi, uygulama katmanı programların konuştuğu dili çözer.
Sağdaki sütun her katmanın tipik protokollerini, veri birimini ve adres türünü gösteriyor: MAC, IP, port, ad.
OpenShift bağlantısı: Route, HTTP başlıklarına baktığı için L7; Service ise IP ve porta göre çalıştığı için L4 düzeyindedir. Bunu M07 ve M14'te kullanacağız.
Zaman daralırsa OSI eşlemesini yalnızca 'L4 ve L7' ifadesiyle geçebilirsiniz.
Soru: 'L7 yönlendirme' dendiğinde hangi bilgiye bakılıyor olabilir?
:::

## 8. Her katman veriyi kendi başlığıyla sarar
<!-- type: diagram -->

*Karşı tarafta her katman kendi başlığını açar ve içini bir üst katmana verir.*

- Ethernet
- Bağlantı
- MAC adresleri
- IP
- İnternet
- IP adresleri
- TCP
- Taşıma
- portlar
- TLS
- Uygulama
- şifreleme
- HTTP isteği
- GET / Host: …
- yolda yönlendirici buraya bakar
- MAC her atlamada yenilenir
- Paket her yönlendiriciden geçtiğinde Ethernet başlığındaki MAC adresleri değişir.
- IP baştan sona aynı
- NAT olmadıkça kaynak ve hedef IP adresleri yol boyunca değişmez.
- Karşıda açılır
- Alıcıda her katman kendi başlığını açar; HTTP verisi uygulamaya kadar iner.

**Ana mesaj:** Yönlendirici yalnızca Ethernet ve IP başlığına bakar; HTTP isteğini okumaz.

::: notes
Süre: 3 dk.
Bir HTTP isteği gönderildiğinde her katman onu kendi başlığıyla sarar: önce TLS şifreler, TCP porta bağlı başlığını ekler, IP adresleri ekler, Ethernet MAC adreslerini ekler. Karşı tarafta bu işlem tersine döner.
Yolda bir yönlendirici yalnızca dıştaki iki başlığa bakar; içerideki HTTP isteğini okumaz. Paket her yönlendiriciden geçtiğinde MAC adresleri yenilenir, IP adresleri ise NAT olmadıkça aynı kalır.
Bu iki cümle ileride Service ve Route farkını anlamanızı kolaylaştıracak.
Soru: Bir yönlendirici HTTPS isteğinin hangi sayfayı istediğini görebilir mi? Cevap: hayır; üstelik TLS ile içerik zaten şifreli.
:::

## 9. Bir web isteğinin yolculuğu: yedi durak
<!-- type: diagram -->

*Bir adım başarısız olursa sonraki adımların hiçbiri gerçekleşmez.*

- Adres
- Benim bir adresim var mı?
- IP, maske, ağ geçidi, DNS; çoğunu DHCP verir.
- LAB-02-01
- Ad çözme
- example.com hangi IP?
- Önce /etc/hosts, sonra DNS çözümleyici.
- LAB-02-03
- Yakın mı?
- Hedef benim ağımda mı?
- Değilse paket ağ geçidine gider; MAC ARP ile bulunur.
- LAB-02-02
- Dışarı çık
- Dışarı nasıl çıkıyorum?
- Modem veya bulut ağı kaynak adresi değiştirir: NAT.
- Port
- Sunucuda hangi program?
- Hedef 443/TCP: üçlü el sıkışma.
- LAB-02-04
- Kimlik
- Karşımdaki o mu?
- TLS: sertifika doğrulanır, anahtarlarda anlaşılır.
- Sayfa
- Sayfayı ver
- Şifreli kanalda GET /, Host; durum kodu döner.

**Ana mesaj:** OpenShift adresi de aynı yolu izler: 2. durakta joker DNS, 7. durakta router Host'a bakar.

::: notes
Süre: 4 dk.
Bu slayt modülün haritası; tahtaya ya da duvara asın, her bölümde bir durağa geri döneceğiz.
Tarayıcıya https://example.com yazdınız. Bir: makinenizin bir adresi, maskesi, ağ geçidi ve DNS sunucusu var; bunları genellikle DHCP verdi. İki: example.com adı bir IP'ye çevrilir; önce /etc/hosts, sonra DNS. Üç: hedef kendi alt ağınızda değilse paket varsayılan ağ geçidine gider. Dört: ev modemi ya da bulut ağı özel kaynak adresinizi genel adresle değiştirir. Beş: tarayıcı hedefin 443 numaralı TCP portuna bağlanır. Altı: TLS el sıkışması, sunucunun kimliği doğrulanır. Yedi: şifreli kanaldan GET isteği gider, durum kodu ve sayfa döner.
Altta her durağın hangi labda gözlendiği yazıyor. Bir adım başarısız olursa sonrakilerin hiçbiri olmaz; sorun gidermede bu sırayı izlememizin nedeni bu.
OpenShift bağlantısı: uygulamam.apps.cluster.ornek.com adresine gittiğinizde de aynı yedi durak yaşanır. Fark, 2. durakta yanıtın joker DNS kaydından gelmesi ve 7. durakta isteği cluster'ın router'ının Host başlığına bakarak doğru uygulamaya iletmesi. Bunu M07'de göreceğiz.
Soru: Bu yedi durağın hangisinde 'Connection refused' alırsınız?
:::

## 10. IP adresleme, alt ağ ve DHCP
<!-- type: section -->

- BÖLÜM 02
- Adresi okumak, alt ağı elle hesaplamak ve adresin nereden geldiğini görmek.
- IPv4: 32 bit ve maske
- CIDR ve blok yöntemi
- Elle hesap, ipcalc ile doğrulama
- DHCP: DORA ve kira
- GCP VPC notu

::: notes
Süre: 1 dk.
İkinci bölüm modülün en çok yavaşlanan yeri: alt ağ hesabı. İkilik düzene girmeden blok yöntemiyle çalışacağız.
Bu bölüm atlanamaz; H2 hedefi buradan ölçülüyor.
Soru: Evinizdeki modemin verdiği adres hangi aralıktan, hiç baktınız mı?
:::

## 11. IPv4 adresi: 32 bit, ağ kısmı ve host kısmı
<!-- type: diagram -->

*Maskede 1 olan bitler ağı, 0 olan bitler host'u gösterir; /26 yirmi altı tane 1 demektir.*

- Adres
- Maske
- ağ: 26 bit (hangi alt ağ)
- host: 6 bit
- Bir oktetteki basamak değerleri
- 77  = 64 + 8 + 4 + 1  →  01001101
- 192 = 128 + 64  →  11000000

**Ana mesaj:** Ön ek uzunluğu CIDR gösterimidir: 255.255.255.192 maskesinde 26 tane 1 vardır, yani /26.

::: notes
Süre: 5 dk.
Bir IPv4 adresi 32 bitlik bir sayı. Okunsun diye sekizer bitlik dört oktete bölünüp ondalık yazılıyor: 192.168.10.77. Her oktet sıfırla 255 arasında; sekiz bitin alabileceği en büyük değer 255.
İkilik düzene korkmadan bakmak için tek bir tablo yeter: basamak değerleri 128, 64, 32, 16, 8, 4, 2, 1. 77 sayısı 64 artı 8 artı 4 artı 1; yani 01001101.
Adresin soldaki bitleri ağı, sağdaki bitleri o ağdaki cihazı gösterir. Sınırı maske söyler: maskede 1 olan bitler ağa, 0 olan bitler host'a ait. Burada 26 tane 1 var, bu yüzden 192.168.10.77/26 yazıyoruz.
Tahtada bir oktetin bitlerini sınıfla birlikte doldurun.
Soru: 192 sayısının ikilik karşılığı nedir? Cevap: 11000000.
:::

## 12. Hızlı CIDR tablosu
<!-- type: table -->

- Ön ek
- Maske
- Blok boyu
- Toplam adres
- Kullanılabilir host
- —
- 3. oktette 16

**Ana mesaj:** Toplam = 2^(32 − ön ek); kullanılabilir = toplam − 2 (ağ ve yayın adresi).

::: notes
Süre: 3 dk.
Bu tabloyu ezberlemenize gerek yok; iki kuraldan üretebilirsiniz. Toplam adres 2'nin 32 eksi ön ek kuvveti: /26 için 2 üzeri 6, yani 64. Kullanılabilir host sayısı toplamdan iki eksik, çünkü ilk adres ağ adresi, son adres yayın adresi ve ikisi de cihaza verilmez.
Son oktette blok boyu sütunu bir sonraki slaytın anahtarı: /26'da 64, /27'de 32, /28'de 16.
İstisnalar: /31 noktadan noktaya bağlantılarda iki adres de kullanılır; /32 tek bir host'u gösterir.
Soru: /24 içine kaç tane /26 sığar? Cevap: dört.
:::

## 13. Alt ağ hesabı: blok yöntemi, dört adım
<!-- type: flow -->

*İkilik AND işlemi yapmadan, dört adımda ağ ve yayın adresi.*

- 4. oktet = 192
- 1 · İlginç oktet
- Maskenin 255 olmayan ilk okteti.
- 256 − 192 = 64
- 2 · Blok boyu
- Blok boyu 256 eksi maskedeki değerdir.
- 0, 64, 128, 192
- 3 · Blokları sayın
- Adresin düştüğü bloğu bulun.
- ağ .64 · yayın .127
- 4 · Sonucu yazın
- Bloğun başı ağ; sonraki baş eksi 1 yayın adresi.

**Ana mesaj:** Önce elle hesaplayın, sonra ipcalc ile doğrulayın: sahada araç her zaman olmayabilir.

::: notes
Süre: 4 dk.
Blok yöntemi dört adım. Bir: maskenin 255 olmayan ilk oktetini bulun, ona ilginç oktet diyoruz. İki: o oktette 256 eksi maske değeri blok boyunu verir. Üç: sıfırdan başlayıp blok boyu kadar sayın ve adresinizin düştüğü bloğu bulun. Dört: bloğun başı ağ adresi, bir sonraki bloğun başından bir eksiği yayın adresi, aradakiler host.
Örnekle gidiyoruz: 192.168.10.77/26. Maske 255.255.255.192; ilginç oktet dördüncüsü; blok boyu 256 eksi 192, yani 64; bloklar 0, 64, 128, 192; 77 sayısı 64'ten 127'ye düşer.
Tamamen yeni başlayanlar burada yavaşlar; ikilik düzen yerine bu yöntemi kullanın.
Soru: /27'de blok boyu kaçtır ve 100 sayısı hangi bloğa düşer? Cevap: 32; 96–127.
:::

## 14. 192.168.10.77/26: sonuç
<!-- type: diagram -->

- Son oktet (0–255), blok boyu 64
- 0 – 63
- 64 – 127
- 128 – 191
- 192 – 255
- Ağ adresi
- İlk host
- Son host
- Yayın adresi
- Host sayısı
- 2^6 − 2 = 62
- AND ile doğrulama · 4. oktet · örnek
- 77  = 01001101
- 192 = 11000000
- AND = 01000000 = 64   → ağ adresi
- host bitleri 1 → 01111111 = 127   → yayın
- Neden iki eksik?
- İlk adres ağı adlandırır, son adres yayındır; ikisi de bir cihaza verilmez. 64 − 2 = 62.

**Ana mesaj:** Doğrulama: ipcalc 192.168.10.77/26 aynı sonucu verir; bu bir hesap örneğidir.

::: notes
Süre: 4 dk.
Aynı örneğin sonucu. Dördüncü oktet 0–63, 64–127, 128–191, 192–255 bloklarına bölünmüş; 77 ikinci bloğa düşüyor.
Bloğun başı ağ adresi: 192.168.10.64. Sonraki bloğun başı 128; bir eksiği 127, yani yayın adresi. İlk kullanılabilir host .65, son host .126; kullanılabilir host sayısı 2 üzeri 6 eksi 2, yani 62.
Sol altta aynı sonucu ikilik AND ile doğruluyoruz: 77 ile 192'nin AND'i 64. Host bitlerini 1 yapınca 127.
Tahtada öğrencilerle birlikte yapın; sonra ipcalc ile doğrulatın. Elle hesaplayıp araçla doğrulama alışkanlığı LAB-02-01 Adım 6'da kazanılıyor.
Soru: 192.168.10.100 aynı alt ağda mı? Cevap: evet, 64–127 bloğunda.
:::

## 15. İlginç oktet üçüncüyse ve "aynı alt ağda mı?" sorusu
<!-- type: diagram -->

- maske 255.255.240.0 · ilginç oktet: 3. · blok 16
- 10.1.1.5/28 ile 10.1.1.20
- /28 → blok boyu 16 · son oktet
- 0–15
- 16–31
- 32–47
- 48–63
- 3. oktet blokları; 37 → 32–47
- Ağ adresi
- Son host
- Yayın
- Kullanılabilir
- 2^12 − 2 = 4.094
- Farklı alt ağlar: aralarında yönlendirici olmadan konuşamazlar.
- Aynı blokta olsalardı paket doğrudan gider, ağ geçidi devreye girmezdi.

**Ana mesaj:** Makine kendi maskesini iki adrese de uygular: ağ adresleri aynıysa doğrudan, değilse ağ geçidine.

::: notes
Süre: 4 dk.
Sol tarafta ilginç oktetin üçüncü olduğu durum. 172.20.37.200/20: maske 255.255.240.0, blok boyu 16 ama üçüncü oktette. Bloklar 0, 16, 32, 48; 37 sayısı 32–47 bloğunda. Ağ adresi 172.20.32.0, yayın 172.20.47.255, son host 172.20.47.254. Dikkat: bu maskede dördüncü oktet tamamen host'a ait; kullanılabilir host sayısı 2 üzeri 12 eksi 2, yani 4.094.
Sağ tarafta bir makinenin her pakette sorduğu soru: hedef benim alt ağımda mı? Maskesini hem kendi adresine hem hedefe uygular. 10.1.1.5/28 ve 10.1.1.20: bloklar 0–15 ve 16–31; 5 birinci bloğa, 20 ikinci bloğa düşüyor. Farklı alt ağlar; aralarında yönlendirici olmadan konuşamazlar.
Sonraki bölümün konusu tam olarak bu: farklı ağdaysa paket ağ geçidine gider.
Soru: 10.1.1.5/28 ile 10.1.1.14/28 aynı alt ağda mı? Cevap: evet, ikisi de 0–15.
:::

## 16. Kurulumda üç adres bloğu seçilir
<!-- type: stats -->

*Üç blok CIDR olarak tanımlanır; ayrıntıları M09, M14 ve M18'de.*

- Node
- machineNetwork
- Node'ların bulunduğu ağ.
- Pod
- clusterNetwork
- Varsayılan 10.128.0.0/14; her node'a /23 verilir.
- Service
- serviceNetwork
- Varsayılan 172.30.0.0/16; sanal Service adresleri.
- Çakışma kurulumdan sonra düzeltilmesi çok zor bir hatadır
- Alıştırma: /14 bloğunun içine kaç tane /23 sığar?

**Ana mesaj:** Bloklar birbiriyle ve kurum ağlarıyla çakışmamalı; kurulumdan sonra düzeltmek çok zordur.

::: notes
Süre: 3 dk.
Bugün öğrendiğiniz CIDR doğrudan OpenShift kurulumunda karşınıza çıkacak. Kurulum sırasında üç adres bloğu tanımlanıyor: node'ların bulunduğu ağ, Pod'lara adres verilen ağ ve Service'lere sanal adres verilen ağ.
Pod ağının varsayılanı 10.128.0.0/14 ve her node'a bu bloktan bir /23 veriliyor. Service ağının varsayılanı 172.30.0.0/16. Değerleri OpenShift 4.22 ve 5.0 doküman kaynağından kontrol edilmiş durumda.
En önemli kural: bu üç blok birbiriyle ve kurumun mevcut ağlarıyla çakışmamalı. Çakışma kurulumdan sonra düzeltilmesi çok zor bir hata.
Alıştırma olarak ders notunun 5.2 sonundaki dokuzuncu soruyu sorun: /14 içine kaç /23 sığar? Yanıtı eğitmen dosyasında.
Soru: Sizin şirketinizin iç ağı hangi özel aralığı kullanıyor olabilir ve neden çakışma riski var?
:::

## 17. DHCP: adres dört mesajla alınır (DORA)
<!-- type: diagram -->

*Ağa bağlanan cihazın henüz adresi yoktur; ilk mesaj bu yüzden bir yayındır.*

- İstemci
- henüz adresi yok
- DHCP sunucusu
- ağ geçidi veya modem
- 1 · DISCOVER (yayın): sunucu var mı?
- 2 · OFFER: 192.168.1.25'i önerebilirim
- 3 · REQUEST: bu adresi istiyorum
- 4 · ACK: adres senin; kira süresi şu
- DORA
- Discover, Offer, Request, Acknowledge: dört mesajın baş harfleri.
- Kira
- Adres süresiz verilmez. Süre dolunca başkasına verilebilir.
- Yayın
- DHCP yerel ağdaki sunucuya (veya ağdaki aktarıcıya) dayanır.

**Ana mesaj:** DHCP adresi kiralar: istemci kira süresinin yarısında yenilemeye çalışır.

::: notes
Süre: 4 dk.
Bir cihaz ağa bağlandığında henüz adresi yok. DHCP ile adres alma dört mesajla olur ve baş harflerinden DORA diye anılır.
Discover: istemci herkese, yani yayın olarak, ağda bir DHCP sunucusu var mı diye sorar. Offer: sunucu bir adres önerir. Request: istemci teklifi kabul ettiğini ve bu adresi istediğini söyler. Acknowledge: sunucu onaylar ve kira süresini bildirir.
İlk mesaj yayın olduğu için DHCP normalde istemciyle aynı yerel ağdaki bir sunucuya dayanır. Bunu GCP bölümünde bir kez daha hatırlayacağız: orada yayın yok.
Adres kiralanır; istemci kira süresinin yaklaşık yarısında yenilemeyi dener. Uzun süre ağdan ayrılan cihazın adresi başkasına verilebilir.
Soru: DHCP sunucusu çalışmıyorsa yeni bağlanan bir cihaza ne olur? İpucu: bazı sistemler kendine 169.254 aralığından bir adres verir.
:::

## 18. DHCP istemciye ne verir?
<!-- type: diagram -->

- Bilgi
- Örnek
- Ne için?
- IP adresi
- durak 1
- Ağ maskesi
- yakın adresler
- Ağ geçidi
- dışarı çıkış
- DNS sunucusu
- ad çözme (durak 2)
- Arama listesi
- ev.lan
- kısa adlar
- Kira süresi
- 86400 sn
- yenileme zamanı
- örnek değerler; sizin makinenizde farklı olacaktır
- Dinamik
- Adres havuzdan verilir, değişebilir: dizüstü ve telefon.
- Statik
- Elle yazılır; DHCP sunucusu kapalıyken bile çalışır.
- Rezervasyon
- DHCP kullanılır ama bir MAC her zaman aynı IP'yi alır.
- RHEL 10 notu
- dhclient (dhcp-client) kaldırıldı; DHCP istemcisi NetworkManager içindedir.
- nmcli -f DHCP4 device show <arayüz>

**Ana mesaj:** Sunucular statik adres veya DHCP rezervasyonu kullanır; başka sistemler onlara adla bağlanır.

::: notes
Süre: 4 dk.
DHCP yalnızca IP adresi vermez; bir ağ ayarı paketi verir. Adres, maske, varsayılan ağ geçidi, DNS sunucuları, arama listesi ve kira süresi. Bunların ilk üçü yedi durağın 1. ve 3. duraklarının, DNS ise 2. durağın hammaddesi.
Üç kullanım biçimi var: dinamik, statik ve rezervasyon. Sunucuların adresi değişmemelidir, çünkü başka sistemler onlara adla ve DNS kaydıyla bağlanır; bu yüzden sunucularda statik adres ya da rezervasyon kullanılır.
RHEL 10 notu: eski dhclient aracını sağlayan dhcp-client paketi kaldırıldı; DHCP istemcisi NetworkManager'ın içinde. Eski bir kılavuzda dhclient görürseniz o eski sürüm içindir. Bu bilgi RHEL 10 dokümanından arama dizini üzerinden okundu; sayfaya otomatik erişim engellendiği için doğrulanmalı olarak işaretli.
OpenShift bağlantısı: kullanıcının sağladığı altyapıya kurulumda Red Hat, node adlarını ve adreslerini DHCP ile sabit eşleşmelerle vermeyi öneriyor; adresi değişen bir node cluster için ciddi sorun (M18).
Soru: Bir veritabanı sunucusuna dinamik adres vermek neden iyi fikir değil?
:::

## 19. Bulutta ağ: GCP VM'inde göreceğiniz farklar
<!-- type: diagram -->

- RHEL VM
- ip addr: /32 maske
- VPC ağ geçidi
- alt ağın ikinci adresi
- Bire bir NAT
- iç adres ↔ harici IP
- İnternet
- harici IPv4 adres
- Metadata DNS
- VM'ler çözümleyiciyi DHCP kirasıyla alır: hem iç adları (VM_ADI.ZONE.c.PROJE_ID.internal) hem genel adları çözer; /etc/resolv.conf'ta bu adresi görürsünüz.
- Yayın ve çoklu yayın yok
- VPC yalnızca tekli yayın destekler; DHCP keşfi ve serbest ARP fiziksel ağdaki gibi çalışmaz.
- /32 maske
- Alt ağın gerçek boyu arayüzde görünmez; aynı alt ağdaki VM'e giden trafik bile ağ geçidine gider.
- Ayrılmış adresler
- Alt ağın ilk, ikinci, sondan bir önceki ve son adresi VM'lere verilmez.

**Ana mesaj:** ip addr çıktısında /32 görmek hata değildir; GCP Linux VM'lerine böyle adres verir.

::: notes
Süre: 4 dk.
Lab makineniz GCP üzerindeyse ağ ev ya da ofis ağından birkaç önemli noktada farklı. Bu farkları bilmezseniz LAB-02-01 ve LAB-02-02 çıktılarını yanlış yorumlarsınız.
Birincisi yayın ve çoklu yayın yok: VPC yalnızca tekli yayını destekliyor. İkincisi Linux VM'lere /32 maskeli adres veriliyor; alt ağın gerçek boyu arayüzde görünmüyor. Gerçek maskeyi LAB-02-01 Adım 4'te metadata sunucusundan okuyacaksınız. Üçüncüsü, her alt ağın bazı adresleri VM'lere verilmiyor: ilk, ikinci, sondan bir önceki ve son adres.
DNS için VM'lere çözümleyici olarak metadata sunucusu 169.254.169.254 veriliyor. İç adlar VM_ADI.ZONE.c.PROJE_ID.internal biçiminde; burada ZONE bir bölge değil, europe-west1-b gibi bir zone.
Harici IP'de Google ağı, adresle VM'in iç adresi arasında bire bir NAT yapıyor; LAB-02-02'de harici adresin VM'in kendi arayüzünde görünüp görünmediğine kendiniz bakacaksınız.
İleriye bakış: bu kısıtlar yüzünden M12 ve M20'de NAT'lı ya da yönlendirilmiş sanal ağlar kullanacağız.
Soru: Yayın desteklenmediğinde DORA'nın ilk mesajı nasıl çalışır? Cevap: GCP kendi DHCP altyapısını sağlar; ağ kuralları fiziksel ağdaki gibi çalışmaz.
:::

## 20. LAB-02-01 — IP Adresleme, Subnetting ve DHCP Gözlemi
<!-- type: lab -->

- LAB-02-01
- IP Adresleme, Subnetting ve DHCP Gözlemi
- Süre
- 30 dk
- Ortam
- RHEL 10 + kendi bilgisayarınız
- Yetki
- Normal kullanıcı
- Tür
- Rehberli
- Bu labda
- Arayüzleri ve adresleri okuma (ip)
- Varsayılan ağ geçidi ve DNS sunucusu
- DHCP mi statik mi? (nmcli)
- Kendi bilgisayarınızda aynı bilgiler
- Alt ağı elle hesaplama, ipcalc ile doğrulama
- Alt ağ çalışma kâğıdı (ödeve kayabilir)
- Başarı ölçütü: Çalışma tablosu dolu; elle hesapla ipcalc aynı sonucu verdi; hiçbir ağ ayarı değiştirilmedi.

**Ana mesaj:** Çalışma tablosu dolu; elle hesapla ipcalc aynı sonucu verdi; hiçbir ağ ayarı değiştirilmedi.

::: notes
Süre: 30 dk lab.
Lab dosyası: labs/LAB-02-01-ip-addressing-subnetting-dhcp.md.
Lab hiçbir ağ ayarını değiştirmez; bütün komutlar yalnızca bilgi okur. Süre dağılımı: Adım 1–4 on dakika, Adım 5 yedi dakika, Adım 6 altı dakika, Adım 7 yedi dakika.
Adım 7, yani çalışma kâğıdı, zaman daralırsa ödeve kayabilir; Adım 6 sınıfta yapılmalı.
Eğitmen notu: GCP'de /32 görenler panik yapabilir, bölüm 5.9'a gönderin. Genel IP adresini hiçbir tabloya yazmamalarını hatırlatın; yalnızca özel adresler yazılır.
Öğrenciler kendi bilgisayarlarının adresini de bulacak: Windows'ta ipconfig /all, macOS ve Linux'ta ilgili komutlar.
:::

## 21. Routing ve NAT
<!-- type: section -->

- BÖLÜM 03
- Paket hedefe hangi yoldan gider ve adresi yolda neden değişir?
- Aynı ağ, farklı ağ
- ip route çıktısını okumak
- NAT: SNAT ve DNAT
- Linux bir yönlendirici olabilir

::: notes
Süre: 1 dk.
Üçüncü bölüm yedi durağın 3. ve 4. durakları: hedef yakın mı, değilse nasıl dışarı çıkıyoruz.
Soru: Evinizdeki bütün cihazların internetten tek bir adresle görünmesini ne sağlıyor?
:::

## 22. Hedef aynı ağda mı, farklı ağda mı?
<!-- type: diagram -->

- Hedef aynı alt ağda
- Dizüstü
- Komşu
- ARP: .40 kimde?
- MAC → doğrudan
- Yönlendirici devreye girmez
- Hedef başka ağda: ağ geçidine
- Ağ geçidi
- Yönlendirici
- sonraki atlama (hop)
- Hedef
- Ağ geçidinin MAC adresi ARP ile bulunur; her yönlendirici bir atlama sayılır.
- ip neigh
- öğrenilen IP–MAC eşleşmeleri (komşu tablosu); IPv6'da ARP yerine komşu keşfi

**Ana mesaj:** Hedef IP baştan sona aynı kalır; her atlamada yalnızca MAC adresi yenilenir.

::: notes
Süre: 4 dk.
Bir paket gönderilirken iki durum var. Hedef aynı alt ağdaysa gönderen ARP ile hedefin MAC adresini öğrenir: 192.168.1.40 kimde, MAC adresini söylesin. Çerçeve doğrudan ona gider; yönlendirici devreye girmez.
Hedef başka bir ağdaysa gönderen paketi varsayılan ağ geçidine yollar. Bunun için ağ geçidinin MAC adresini ARP ile öğrenir; IP başlığındaki hedef adres ise son hedef olarak kalır. Ağ geçidi paketi kendi routing tablosuna göre bir sonrakine iletir; her yönlendirici bir atlama.
Öğrenilen IP–MAC eşleşmeleri komşu tablosunda tutulur: ip neigh. IPv6'da ARP yerine komşu keşfi kullanılır, mantık aynıdır.
LAB-02-02 Adım 3'te kendi ağ geçidinizin MAC adresini bu tabloda göreceksiniz. Ağ geçidi ping'e yanıt vermese bile ARP, ICMP'den bağımsız çalıştığı için satır görünür.
Soru: İki makine aynı alt ağda değilse aralarında hangi cihaz gerekir? Cevap: bir yönlendirici.
:::

## 23. Routing tablosunu okumak: ip route
<!-- type: diagram -->

- default
-  via 192.168.1.1
-  dev enp1s0
-  proto dhcp
-  src 192.168.1.25
-  metric 100
- başka hiçbir kurala uymayanlar
- bu ağ geçidine gönder
- bu arayüzden çık
- DHCP'den öğrenildi
- kaynak adres
- düşük metrik tercih edilir
- örnek çıktı
- 192.168.1.0/24 dev enp1s0 proto kernel scope link src 192.168.1.25 metric 100
- ↑ kendi alt ağınız doğrudan bağlıdır (scope link): ağ geçidi gerekmez
- Rotayı kim ekledi? (proto)
- dhcp: DHCP öğretti · kernel: arayüze adres verilince · static: elle eklendi.
- En uzun ön ek kazanır
- Hem /24 hem default uyuyorsa /24 seçilir; yerel hedefte ağ geçidi kullanılmaz.
- ip route get 8.8.8.8
- Paketi göndermeden kararı gösterir: via ağ geçidi, dev arayüz, src kaynak adres.

**Ana mesaj:** Çekirdek en uzun ön eke sahip kuralı seçer: /24 kuralı, /0 olan default'tan özeldir.

::: notes
Süre: 4 dk.
Linux'ta routing tablosunu ip route gösterir. Satırı parça parça okuyalım.
default: başka hiçbir kurala uymayan bütün hedefler, yani 0.0.0.0/0. via: paketleri bu ağ geçidine gönder. dev: bu arayüzden çık. proto dhcp: rota DHCP'den öğrenildi; proto kernel çekirdeğin arayüze adres verilince kendiliğinden eklediği rota, proto static elle eklenen rota. src: bu rotayla giden paketlerde kullanılacak kaynak adres. metric: aynı hedefe birden çok rota varsa düşük metrik tercih edilir.
İkinci satır kendi alt ağınızın doğrudan bağlı olduğunu söylüyor: scope link, ağ geçidi gerekmez. Birinci satır geri kalan her şey için 192.168.1.1'e git diyor.
Çekirdek birden çok kural uyuyorsa en uzun ön eke sahip olanı seçer; /24 kuralı /0'dan daha özel. ip route get ile çekirdeğin kararını paketi göndermeden sorabilirsiniz.
Çıktı ders notundaki bir örnektir; sizin makinenizde adresler ve arayüz adı farklı olacak. GCP'de arayüz adı eth0 ya da ens4 gibi görünebilir ve /32 maskesi nedeniyle satırlar biraz farklı olabilir.
Soru: Ağ geçidi olmayan bir makinede hangi satır eksik olurdu? Cevap: default satırı; ping: Network is unreachable hatası alırsınız.
:::

## 24. NAT: adresi yolda değiştirmek
<!-- type: diagram -->

- Dizüstü
- 192.168.1.25 · port 51000
- Modem (NAT)
- iç 192.168.1.1 · dış 198.51.100.7
- Sunucu
- kaynak
- 192.168.1.25:51000
- hedef
- Bağlantı izleme tablosu: 192.168.1.25:51000 ↔ 198.51.100.7 (yanıt buna bakılarak geri çevrilir)
- SNAT / maskeleme (içeriden dışarı)
- Giden paketin kaynak adresi ve gerekirse portu modemin genel adresiyle değişir.
- DNAT / port yönlendirme (dışarıdan içeri)
- Genel adresin 8080 portu → 192.168.1.40:80. Kurala uymayan gelen bağlantı içeri giremez.

**Ana mesaj:** NAT yan etkiyle biraz koruma sağlar ama bir güvenlik duvarının yerini tutmaz.

::: notes
Süre: 4 dk.
Evinizdeki bütün cihazların 192.168.1.x gibi özel adresleri var ama internetten yalnızca modemin genel adresi görünüyor. Bunu NAT sağlıyor.
Adım adım: dizüstünüz 192.168.1.25 adresinden, kaynak portu 51000 ile 203.0.113.80'e bir paket gönderir. Modem paketin kaynak adresini kendi genel adresiyle, gerekirse portunu da değiştirir; buna SNAT ya da maskeleme denir. Modem bu eşleşmeyi bağlantı izleme tablosuna yazar. Sunucu yanıtı genel adrese gönderir; modem tabloya bakıp hedefi geri 192.168.1.25 yapar.
Ters yönde, internetten içerideki bir makineye ulaşmak için modemde port yönlendirme, yani DNAT tanımlanır: genel adresin 8080 portu içerideki 192.168.1.40'ın 80 portuna. Kurala uymayan gelen bağlantılar içeri giremez; NAT bu yüzden bir miktar koruma sağlar ama güvenlik duvarı değildir.
Not: bazı servis sağlayıcılar modeme de özel adres verip kendi tarafında NAT yapar, buna CGNAT denir. O durumda dışarıdan port yönlendirmeyle erişmek mümkün olmayabilir.
Adresler dokümantasyon aralıklarından seçilmiş örneklerdir.
Soru: Sunucu yanıtı neden doğrudan 192.168.1.25'e gönderemez? Cevap: özel adres internette yönlendirilmez.
:::

## 25. Container'dan internete: Linux bir yönlendiricidir
<!-- type: diagram -->

- Lab makinesi (RHEL 10)
- m02-a
- 10.89.0.x
- m02-b
- 10.89.0.y
- Podman köprüsü
- örn. 10.89.0.1/24
- Ağ arayüzü
- örn. enp1s0
- ip_forward=1 · MASQUERADE: kaynağı değiştir
- Ağ geçidi
- modem, bulut ağı
- İnternet
- example.com
- dış dünya yalnızca ana makinenin adresini görür
- Sanal köprü
- Podman bir köprü kurar; container'lar onun alt ağından özel adres alır.
- Aynı ağda ağ geçidi yok
- m02-a ile m02-b birbirine adıyla doğrudan ping atar.
- tcpdump ile gözlem
- Kaynak adres container'dan ana makineye dönüşürken görülür.

**Ana mesaj:** OpenShift'te de aynı fikir: Pod çıkışı node adresine, ClusterIP Pod adreslerine çevrilir.

::: notes
Süre: 4 dk.
Bir Linux makinesi iki koşulla yönlendirici gibi davranır: çekirdekte IP iletimi açıktır, yani net.ipv4.ip_forward 1, ve paketleri bir arayüzden diğerine geçirecek kurallar vardır. Container araçları tam olarak bunu yapar.
Podman ana makinede sanal bir köprü arayüzü oluşturur; container'lara bu köprünün alt ağından özel adresler verir ve dışarı çıkan trafiği ana makinenin adresine maskeler. Dışarıdan bakan yalnızca ana makinenin adresini görür.
LAB-02-02 Adım 6'da bunu kendi gözünüzle göreceksiniz. Container kavramının kendisi M03'te; şimdilik container'ı kendi ağ arayüzü olan hafif bir Linux ortamı diye düşünün.
OpenShift bağlantısı: Pod'ların küme dışına giden trafiği varsayılan olarak node'un adresine dönüştürülür; sabit çıkış adresi gerekirse egress IP özelliği kullanılır (M14). Service'in sanal adresi ClusterIP de bir tür hedef adres dönüşümüyle Pod adreslerine çevrilir. podman run -p 8080:80 ise küçük bir port yönlendirmedir.
Bu adım root olarak çalıştırılan Podman ile yapılır; çünkü köprü ve NAT kuralları yalnızca o zaman ana makinede görünür.
Soru: Container'ın internete çıktığında kaynak adresi ne olur? Cevap: ana makinenin adresi.
:::

## 26. LAB-02-02 — Routing ve NAT'ı Gözlemleme
<!-- type: lab -->

- LAB-02-02
- Routing ve NAT'ı Gözlemleme
- Süre
- 25 dk
- Ortam
- RHEL 10 makinesi
- Yetki
- sudo (Podman ağı, tcpdump)
- Tür
- Rehberli
- Bu labda
- Routing tablosunu okuma: ip route
- ip route get ile çekirdeğe sorma
- Komşu tablosu: ağ geçidinin MAC adresi
- tracepath ile yolu izleme
- Dışarıdan nasıl görünüyorsunuz? (NAT)
- Podman ağı: iki container, köprü, tcpdump
- Başarı ölçütü: ip route her parçasıyla açıklandı; ip neigh'de ağ geçidi var; tcpdump'ta kaynak adres dönüştü; temizlik yapıldı.

**Ana mesaj:** ip route her parçasıyla açıklandı; ip neigh'de ağ geçidi var; tcpdump'ta kaynak adres dönüştü; temizlik yapıldı.

::: notes
Süre: 25 dk lab.
Lab dosyası: labs/LAB-02-02-routing-and-nat.md. Süre, image indirme ve paket kurulum beklemesi hariç.
Ders öncesi herkesin makinesinde sudo podman pull registry.access.redhat.com/ubi10/ubi çalıştırılmış olmalı; yoksa molada başlatın.
Süre dağılımı: Adım 1–3 yedi dakika, Adım 4–5 beş dakika, Adım 6 on üç dakika. Adım 6'daki container içinde dnf beklemesi bir ya da üç dakika sürebilir; bu sırada GCP bire bir NAT notunu anlatın.
Container yolundaki öğrenciler için Adım 6'nın NAT gözlemi yapılamaz; eğitmen demosundan izlerler.
Lab sonunda sudo podman ps -a --filter name=m02- komutunun herkeste boş döndüğünü kontrol edin. Harici IP adresini hiçbir yere yazmamalarını hatırlatın.
:::

## 27. DNS
<!-- type: section -->

- BÖLÜM 04
- Alan adlarını IP adreslerine çeviren dağıtık sistem ve onu okumanın yolu: dig.
- Çözümleme zinciri
- Kayıt türleri ve joker kayıt
- TTL ve önbellek
- /etc/hosts: dig ile getent farkı
- dig çıktısını okumak

::: notes
Süre: 1 dk.
Dördüncü bölüm: DNS. Yedi durağın 2. durağı ve OpenShift kurulumunda en sık hata çıkan yer.
Bu bölümde atlanamayanlar: kayıt türleri, joker kayıt ve dig ile getent farkı.
Soru: Bir sitenin adresi değiştiğinde neden hemen herkes yeni adresi görmüyor?
:::

## 28. DNS sorgusunun yolu: stub, çözümleyici, kök, TLD, yetkili
<!-- type: diagram -->

- docs.redhat.com. adını sağdan sola okuyun:
- . (kök)
- com (TLD)
- redhat.com (alan)
- docs.redhat.com (ad)
- Uygulama
- adres ister
- Stub çözümleyici
- önce /etc/hosts, sonra resolv.conf
- Özyinelemeli çözümleyici
- önbellek · TTL
- Kök sunucular
- ".com için şunlara sor"
- TLD sunucuları
- "redhat.com için şunlara sor"
- Yetkili ad sunucusu
- kesin yanıt + TTL
- önbellekte varsa doğrudan yanıtlar

**Ana mesaj:** Yanıt TTL süresince önbelleğe alınır; sonraki sorgu kökten başlamaz.

::: notes
Süre: 5 dk.
DNS ağaç biçiminde dağıtılmış. Bir adı sağdan sola okuyun: docs.redhat.com. adı kök noktasıyla biter, sonra üst düzey alan com, sonra redhat.com alanı, sonra docs adı.
Bir sorgunun yolu: Bir, uygulama example.com'un adresini ister. İki, işletim sistemi önce yerel kaynaklara bakar, yani /etc/hosts, sonra /etc/resolv.conf'ta yazan çözümleyiciye sorar; makinenizdeki bu istemci kütüphanesine stub çözümleyici denir. Üç, özyinelemeli çözümleyici, yani ev modeminiz, kurumun DNS'i, bulut sağlayıcının DNS'i ya da 8.8.8.8 gibi genel bir sunucu, önbelleğinde yanıt yoksa sizin adınıza zinciri dolaşır: kök sunucular com için kime sorulacağını söyler, TLD sunucuları redhat.com için yetkili sunucuları söyler, yetkili sunucu kesin yanıtı verir. Yanıt TTL süresince önbelleğe alınır ve size döner.
Kök sunucuların sayısının az ama dağıtık olduğunu belirtin; LAB-02-03'ün isteğe bağlı dig +trace adımında bu zinciri canlı göreceksiniz.
Soru: Çözümleyici yanıtı önbelleğe almasaydı ne olurdu? Cevap: her sorgu kökten başlardı; DNS yavaş ve kırılgan olurdu.
:::

## 29. DNS kayıt türleri: sekiz temel kayıt
<!-- type: cards -->

*SRV servisin ad ve portunu, SOA alanın yönetim bilgisini tutar.*

- A
- Adın IPv4 adresi.
- AAAA
- Adın IPv6 adresi.
- CNAME
- Takma ad: başka bir adı gösterir.
- MX
- E-posta sunucusu ve önceliği.
- TXT
- Serbest metin: SPF, sahiplik.
- NS
- Alanın yetkili ad sunucuları.
- PTR
- Ters kayıt: IP'den ada.
- Joker (*)
- *.apps.ornek.com: tüm alt adlar.

**Ana mesaj:** CNAME bir adı gösterir, adres değil; çözümleyici zinciri A veya AAAA kaydına kadar izler.

::: notes
Süre: 4 dk.
Her kayıt bir ad, TTL, sınıf, tür ve değerden oluşur. Sekiz temel tür: A adın IPv4 adresi, AAAA IPv6 adresi. CNAME takma ad: bu ad aslında şu adın aynısı; çözümleyici zinciri izleyip sonunda bir A ya da AAAA kaydına ulaşır. Bir ad hem CNAME hem başka bir kayıt taşıyamaz.
MX e-postayı kabul eden sunucu ve önceliği, TXT serbest metin; SPF gibi e-posta doğrulaması ve alan sahipliği için. NS alanın yetkili ad sunucuları. PTR ters kayıt: IP'den ada.
Joker kayıt kırmızı çünkü OpenShift için kritik: *.apps.ornek.com gibi bir kayıt tanımlanmamış bütün alt adlara aynı yanıtı verir. Yeni bir Route için DNS'e dokunmak gerekmez.
SRV ve SOA'yı bir cümleyle anın: SRV servisin hangi ad ve portta olduğunu, SOA alanın yönetim bilgisini ve olumsuz yanıtların önbellek süresini tutar.
Soru: www.ornek.com bir CNAME ise dig bize hangi türde kayıtlar gösterir? Cevap: önce CNAME, sonra hedefin A kaydı.
:::

## 30. TTL ve önbellek: hız ile tutarlılık arasındaki bedel
<!-- type: diagram -->

- example.com.   300   IN   A   203.0.113.10
- TTL = önbellekte kalma süresi (sn)
- 300 sn: yanıt yeni alındı
- 0 sn: yeniden sorulur
- bu sürede çözümleyici yetkili sunucuya sormaz
- Kayıt değişti
- Eski yanıtı önbelleğe almış çözümleyiciler TTL dolana kadar eski IP'yi vermeye devam eder.
- Olumsuz önbellek
- NXDOMAIN yanıtı da önbelleğe alınır: kayıt eklendikten sonra bile bir süre hata görülebilir.
- Planlı değişiklik
- Değişiklikten önce TTL düşürülür; dig çıktısındaki TTL sütunu kalan süreyi gösterir.

**Ana mesaj:** "Kaydı değiştirdim ama herkes eski adresi görüyor": cevap TTL'dir.

::: notes
Süre: 3 dk.
Her yanıtın bir TTL değeri var, saniye cinsinden. Çözümleyici yanıtı bu süre kadar saklar ve aynı soruyu yetkili sunucuya yeniden sormaz. Bu DNS'i hızlı ve ölçeklenebilir yapar ama bir bedeli var.
Bedel: bir kaydı değiştirdiğinizde eski yanıtı önbelleğe almış çözümleyiciler TTL dolana kadar eski adresi vermeye devam eder. Planlı bir değişiklikten önce TTL'yi düşürmek yaygın bir uygulama.
İkinci tuzak: var olmayan bir ad için verilen NXDOMAIN yanıtı da önbelleğe alınır. Gerçek hayat senaryosunda bunu göreceğiz: joker kayıt geri eklendi ama bazı geliştiriciler birkaç dakika daha hata almaya devam etti.
LAB-02-03'te aynı sorguyu iki kez çalıştırıp TTL'nin azaldığını göreceksiniz; mini projede de aynı yorumu yazacaksınız.
Soru: TTL'i çok düşük tutmanın dezavantajı ne olur? Cevap: önbellek faydası azalır, yetkili sunucuya yük ve gecikme artar.
:::

## 31. Makinenizdeki üç dosya ve iki araç
<!-- type: diagram -->

- /etc/hosts
- Elle yazılan ad–IP eşleşmeleri; DNS'ten önce okunur. Unutulan satır saatler harcatır.
- /etc/nsswitch.conf
- Çözümleme sırası: hosts: files dns … ; files, dns'ten önce gelmelidir.
- /etc/resolv.conf
- nameserver, search, options. RHEL 10'da NetworkManager yazar; kalıcı ayar nmcli ile (M11).
- dig · host
- • Doğrudan DNS sunucusuna sorar
- • /etc/hosts dosyasına bakmaz
- • Teşhis aracıdır: durum, TTL, SERVER, bayraklar
- getent ahosts AD
- • Uygulamaların kullandığı libc çağrısı (getaddrinfo)
- • nsswitch.conf sırasını izler: /etc/hosts önce
- • Uygulamanın gerçekte gördüğü yanıt
- ≠

**Ana mesaj:** dig doğru IP verip uygulama başka yere gidiyorsa: grep AD /etc/hosts.

::: notes
Süre: 4 dk.
Üç dosya. /etc/hosts ad–IP eşleşmelerinin elle yazıldığı yerel dosya; varsayılan sırada DNS'e sorulmadan önce okunur. Test için çok kullanışlı ama unutulan bir satır saatler süren arıza aramalarına yol açar.
/etc/nsswitch.conf ad çözümlemenin sırasını belirler: hosts: files dns gibi. Önemli olan files'ın dns'ten önce gelmesi. RHEL 10'da bu dosyayı authselect yönetir; varsayılan satır burada doğrulanmadı, LAB-02-03'te kendi çıktınızla kontrol edeceksiniz.
/etc/resolv.conf hangi çözümleyiciye sorulacağını, search listesini ve seçenekleri tutar. RHEL 10'da genellikle NetworkManager yazar; elle yazdığınız satırlar yenilemede kaybolabilir.
Uyarı kutusu gibi okuyun: dig ve host /etc/hosts'a bakmaz. Uygulamaların gördüğünü öğrenmek için getent ahosts kullanın; o libc'nin getaddrinfo fonksiyonunu çağırır ve nsswitch sırasını izler. getent hosts da var ama önce IPv6 aradığı için yanıltabilir.
LAB-02-03 Adım 7'de bu farkı kendiniz göreceksiniz: /etc/hosts'a bir satır ekleyince getent ve curl etkilenir, dig etkilenmez.
Soru: dig doğru adresi veriyor ama uygulama başka bir adrese gidiyor. İlk neye bakarsınız?
:::

## 32. dig çıktısını okumak
<!-- type: diagram -->

- dig example.com (örnek)
- ;; ->>HEADER<<- opcode: QUERY, status: NOERROR
- ;; flags: qr rd ra; QUERY: 1, ANSWER: 2
- ;; QUESTION SECTION:
- ;example.com.            IN    A
- ;; ANSWER SECTION:
- example.com.   287   IN   A   104.20.23.154
- example.com.   287   IN   A   172.66.147.243
- ;; Query time: 12 msec
- ;; SERVER: 169.254.169.254#53 (UDP)
- status
- NOERROR başarılı · NXDOMAIN: ad yok · SERVFAIL: yanıt üretilemedi
- flags
- qr yanıt · rd özyineleme istendi · ra mümkün · aa yetkili yanıt
- ANSWER
- ad · TTL (sn) · IN · tür · değer; bir ada birden çok A olabilir
- SERVER
- Yanıtı veren çözümleyici; GCP VM'inde 169.254.169.254
- dig +short example.com
- dig example.com MX
- dig @8.8.8.8 example.com
- dig -x 8.8.8.8

**Ana mesaj:** dig +short ile yalnızca yanıt, dig @8.8.8.8 ile başka çözümleyici, dig -x ile ters sorgu.

::: notes
Süre: 4 dk.
dig example.com çıktısını dört yere bakarak okuyun. Bu bir örnek çıktı; adresler, süreler ve sürüm sizde farklı olacak.
Status satırı: NOERROR sorgu başarılı; NXDOMAIN böyle bir ad yok; SERVFAIL çözümleyici yanıt üretemedi, yetkili sunucuya ulaşamadı ya da DNSSEC hatası gibi.
Flags: qr bu bir yanıt, rd özyineleme istendi, ra sunucu özyineleme yapabiliyor. Yanıt yetkili sunucudan geliyorsa aa bayrağı da görünür; LAB-02-03'te bunu kendi çıktınızda göstereceksiniz.
ANSWER SECTION: ad, TTL saniye, sınıf IN, tür ve değer. Birden çok A kaydı olabilir. Query time ve SERVER satırları yanıtı kimin, ne kadar sürede verdiğini söyler; SERVER'daki 169.254.169.254 bir GCP VM'inin çözümleyicisi.
Alttaki dört komut: +short yalnızca yanıt, tür belirtmek, belirli bir sunucuya sormak ve ters sorgu.
Soru: status: NXDOMAIN gördüğünüzde hangi katmanın sorunlu olduğunu düşünürsünüz?
:::

## 33. OpenShift'in DNS adları
<!-- type: diagram -->

*Kurulumdan önce iki kayıt hazırlanır; küme içinde adlar kendiliğinden oluşur.*

- API adı
- api.<cluster>.<alan>
- Kurulumdan önce DNS'te hazırlanır.
- Joker kayıt
- *.apps.<cluster>.<alan>
- Yeni bir Route için DNS'e dokunmak gerekmez.
- Service adı
- <service>.<namespace>.svc.cluster.local
- Her Service adı küme içinde otomatik alır.
- Bir Route adı nasıl çözülür?
- app.apps.<küme>.<alan>
- tarayıcıya yazılan ad
- *.apps joker A kaydı
- DNS bu adı yakalar
- Router (Ingress Controller)
- Host başlığına bakar

**Ana mesaj:** OpenShift Local'da adlar api.crc.testing ve *.apps-crc.testing'dir (M06, M07, M14).

::: notes
Süre: 3 dk.
OpenShift'in DNS'e iki isteği var. Kurulumdan önce API için api.cluster.alan kaydı ve uygulamalar için joker *.apps.cluster.alan kaydı hazırlanmalı. Joker sayesinde yeni bir Route adı için DNS'e dokunmak gerekmiyor.
Alttaki akış bir Route adının yolunu gösteriyor: tarayıcıya yazılan ad joker kayda uyar, kayıt router'ın adresini verir, router da Host başlığına bakıp doğru uygulamaya iletir; ayrıntısı M07'de.
Küme içinde ise her Service otomatik olarak servis.namespace.svc.cluster.local biçiminde bir ad alır; adlandırılmış portlar için SRV kayıtları da oluşturulur.
OpenShift Local'da bu adlar api.crc.testing ve *.apps-crc.testing.
Bu adlar, gerçek hayat senaryosunda neden tek bir eksik joker kaydın bütün uygulamaları düşürdüğünü açıklıyor.
Soru: Bir Route oluşturdunuz ama adı çözülmüyor. DNS'te hangi kaydın eksik olduğundan şüphelenirsiniz?
:::

## 34. LAB-02-03 — dig ile DNS Sorguları
<!-- type: lab -->

- LAB-02-03
- dig ile DNS Sorguları
- Süre
- 25 dk
- Ortam
- RHEL 10 makinesi
- Yetki
- sudo (/etc/hosts)
- Tür
- Rehberli
- Bu labda
- resolv.conf ve nsswitch.conf okuma
- İlk dig sorgusu ve çıktıyı okuma
- Kayıt türleri: A, AAAA, CNAME, MX, TXT, NS, PTR
- NXDOMAIN yanıtı
- TTL, önbellek ve yetkili yanıt (aa)
- dig +trace (isteğe bağlı)
- /etc/hosts: dig ile getent farkı
- Başarı ölçütü: DNS tablosu dolu; /etc/hosts satırını getent görür, dig görmez; grep -c M02-LAB /etc/hosts sonucu 0.

**Ana mesaj:** DNS tablosu dolu; /etc/hosts satırını getent görür, dig görmez; grep -c M02-LAB /etc/hosts sonucu 0.

::: notes
Süre: 25 dk lab.
Lab dosyası: labs/LAB-02-03-dns-with-dig.md.
Süre dağılımı: Adım 1–2 altı dakika, Adım 3 yedi dakika, Adım 4–5 beş dakika, Adım 6 iki dakika, Adım 7 ve temizlik beş dakika. Zaman daralırsa Adım 6, yani dig +trace atlanabilir; kurumsal ağlar kök sunuculara doğrudan sorguyu engelleyebilir.
Bu lab /etc/hosts dosyasını değiştirir; değiştirmeden önce yedek alınır ve lab sonunda işaretli satırlar silinir. Lab sonunda herkese grep -c 'M02-LAB' /etc/hosts komutunu çalıştırtın; sonuç sıfır olmalı.
Eğitmen notu: bazı kurumsal çözümleyiciler NXDOMAIN yerine kendi reklam sayfalarının adresini döner; böyle olursa dig @8.8.8.8 ile karşılaştırtın.
:::

## 35. Port, HTTP ve TLS
<!-- type: section -->

- BÖLÜM 05
- Doğru programa ulaşmak, sayfayı istemek ve karşıdakinin kimliğini doğrulamak.
- Port ve soket
- Üçlü el sıkışma: refused ve timeout
- HTTP istek ve yanıt
- Host başlığı ve --resolve
- TLS, sertifika ve curl -v

::: notes
Süre: 1 dk.
Beşinci bölüm yedi durağın 5, 6 ve 7. durakları: port, TLS ve HTTP. Bu bölümde atlanamayanlar refused ile timeout farkı ve Host başlığı.
Soru: Aynı IP adresinde yüzlerce web sitesi nasıl barınabiliyor?
:::

## 36. IP makineyi, port programı seçer
<!-- type: diagram -->

- İstemci
- geçici (ephemeral) port 51734
- Sunucu 203.0.113.10
- SSH
- DNS
- HTTP
- HTTPS
- uygulama
- her port bir kapı: 0–65535
- TCP bağlantısı → :443
- Bağlantıyı tanımlayan beş değer (örnek)
- kaynak IP
- kaynak port
- hedef IP
- hedef port
- protokol
- TCP
- Port = programın kapısı
- IP makineyi seçer, port o makinedeki programı.
- Aynı porta binlerce istemci
- Her bağlantının kaynak IP/port çifti farklıdır.
- 1024 altı root ister
- Bu yüzden Pod'lar 8080, 8443 gibi portlarda dinler.

**Ana mesaj:** Bir bağlantıyı beş değer tanımlar; aynı portta binlerce istemci bu yüzden bağlanabilir.

::: notes
Süre: 4 dk.
Bir IP adresi sizi doğru makineye götürür; port ise o makinedeki doğru programa. Port 0 ile 65535 arasında bir sayı. Web sunucusu genellikle 80 ve 443'ü dinler; tarayıcınız bağlanırken kendi tarafında geçici bir port kullanır; Linux'ta varsayılan aralık 32768–60999.
Bir bağlantı kaynak IP, kaynak port, hedef IP, hedef port ve protokol değerleriyle benzersiz biçimde tanımlanır; her uca soket denir. Aynı sunucunun 443 portuna binlerce istemci aynı anda bağlanabilir, çünkü her bağlantının kaynak IP ve port çifti farklı.
Linux'ta 1024'ün altındaki portları dinlemek varsayılan olarak root yetkisi ister. Bu yüzden container'larda ve OpenShift'te uygulamalar 8080, 8443 gibi yüksek portlarda dinler; OpenShift container'ları varsayılan olarak root olmayan kullanıcıyla çalıştırır (M07, M08).
Örnek adresler dokümantasyon aralıklarından seçilmiştir.
Soru: Aynı tarayıcıdan aynı siteye iki sekme açtığınızda kaynak portlar aynı mı olur?
:::

## 37. 127.0.0.1 mi, 0.0.0.0 mı? Program hangi adreste dinler?
<!-- type: diagram -->

- 127.0.0.1:8080
- Yalnızca aynı makinedeki programlar bağlanabilir.
- 0.0.0.0:8080
- Makinenin bütün arayüzlerinden gelen herkes (güvenlik duvarı izin verirse).
- 192.168.1.25:8080
- Yalnızca bu adrese gelen bağlantılar.
- Container'da localhost
- Container içinde localhost container'ın kendisidir, ana makine değil (M03, M07).
- Lab sunucuları
- 127.0.0.1'de dinletin. Bulut VM'inde 0.0.0.0, sunucuyu internete açmak anlamına gelebilir.

**Ana mesaj:** "Çalışıyor ama dışarıdan erişilemiyor" sorununun en sık nedeni 127.0.0.1'de dinlemektir.

::: notes
Süre: 3 dk.
Bir program port açarken hangi adreste dinleyeceğini de seçer. 127.0.0.1'de dinleyen program yalnızca aynı makineden erişilebilir. 0.0.0.0, yani bütün arayüzler, makineye gelen herkesin bağlanabilmesi demek; güvenlik duvarı izin verirse. Belirli bir adreste dinlerse yalnızca o adrese gelen bağlantılar kabul edilir.
Uygulama kendi içinde çalışıyor ama dışarıdan erişilemiyor sorununun en sık nedeni uygulamanın 127.0.0.1'de dinlemesi. Container içinde localhost, container'ın kendisidir; ana makine değil. M03 ve M07'de bu tuzağa çok düşeceğiz.
Güvenlik tarafı: lab sunucularını 127.0.0.1'de dinletin. Bir bulut sanal makinesinde 0.0.0.0 onları internete açmak anlamına gelebilir. LAB-02-04'teki iki sunucu bu yüzden yalnızca 127.0.0.1'de dinler.
Dinleme adresini ss -tlnp çıktısındaki Local Address sütunundan okursunuz.
Soru: ss çıktısında 127.0.0.1:8080 görüyorsunuz ve başka makineden erişemiyorsunuz. Ne yaparsınız?
:::

## 38. Üçlü el sıkışma ve iki farklı hata
<!-- type: diagram -->

- İstemci
- curl
- Sunucu
- 203.0.113.10:443
- SYN: bağlanmak istiyorum
- SYN-ACK: tamam, ben de hazırım
- ACK: anlaştık
- Connection refused: anında
- SYN gider, makine RST ile hemen reddeder. Ağ yolu çalışıyor; portta program yok: servis sorunu.
- curl: (7) Failed to connect … port N
- Timeout: bekletir
- SYN gider, yanıt gelmez. Paket yolda kayboldu ya da güvenlik duvarı sessizce düşürdü: ağ yolu sorunu.
- curl: (28) … Timeout was reached

**Ana mesaj:** Refused hızlı gelir, timeout bekletir.

::: notes
Süre: 5 dk.
TCP bağlantısı üç mesajla kurulur: istemci SYN gönderir, bağlanmak istiyorum; sunucu SYN-ACK ile tamam, ben de hazırım der; istemci ACK ile anlaştık der. Bunun adı üçlü el sıkışma. HTTP, SSH ve Kubernetes API hep TCP üzerinden bu el sıkışmayla başlar.
Bu süreç iki farklı biçimde başarısız olabilir ve farkı sorun gidermede çok değerli. Connection refused: hedef makineye ulaşıldı ama o portta dinleyen program yok; makine hemen RST paketiyle reddetti. Ağ yolu çalışıyor, sorun servistedir. Timeout: SYN gönderildi, hiç yanıt gelmedi; paket yolda kayboldu ya da bir güvenlik duvarı sessizce düşürdü. Sorun ağ yolunda ya da güvenlik duvarında.
Dikkat: curl'ün son hata satırı refused ve bazı başka bağlantı hatalarında aynı: curl 7, Could not connect to server. Hatanın gerçekten refused olduğunu görmek için curl -v kullanın ve connect to … failed: Connection refused satırını arayın. Satırların tam metni curl sürümüne göre değişir.
Eğitmen notu: timeout mesajı seçenek verilmediğinde farklı olabilir; --connect-timeout kullanın.
Ek bilgi: UDP bağlantısızdır, el sıkışma yoktur; DNS sorguları, DHCP, NTP ve ses/video akışı UDP kullanır. ping ve tracepath ise ICMP kullanır; taşıma değil internet katmanı, portu yok.
Soru: Bir bağlantı hatası 30 saniye sonra geliyor. Servisten mi, ağdan mı şüphelenirsiniz? Cevap: ağ yolu ya da güvenlik duvarı.
:::

## 39. İyi bilinen portlar
<!-- type: table -->

- Port
- Protokol
- Servis
- Kursta nerede?
- TCP
- SSH
- M01
- UDP + TCP
- DNS
- Bu modül
- UDP
- DHCP (sunucu / istemci)
- HTTP
- NTP (saat eşitleme)
- M11
- HTTPS
- Kubernetes / OpenShift API sunucusu
- M06 (oc login …:6443)
- Machine Config Server (kurulumda node'lar)
- M18
- 2379–2380
- etcd
- M09
- Root olmayan uygulamaların HTTP / HTTPS portları
- M03, M07

**Ana mesaj:** TCP/UDP ayrımı: HTTP, SSH ve API TCP kullanır; DNS sorguları, DHCP ve NTP UDP kullanır.

::: notes
Süre: 3 dk.
İyi bilinen portlar tablosu; hepsini ezberlemenize gerek yok ama bu ondan fazlasını kursun ilerleyen modüllerinde göreceksiniz.
Bu modülün portları: 53 DNS, 67 ve 68 DHCP, 80 HTTP, 443 HTTPS. 22 SSH'ı M01'de kullandık. 123 NTP M11'de.
OpenShift'e ait olanlar: 6443 Kubernetes ve OpenShift API sunucusu; oc login https://api…:6443 komutunda gördüğünüz port. 22623 kurulum sırasında node'ların kullandığı Machine Config Server. 2379–2380 etcd. 8080 ve 8443, root olmayan uygulamaların sık kullandığı portlar.
Taşıma protokolü sütununa dikkat: DNS hem UDP hem TCP kullanır; büyük yanıtlarda TCP'ye geçer.
Soru: oc login komutunda hangi portu görüyorsunuz ve bu port hangi servise ait?
:::

## 40. HTTP: istek ve yanıt metindir
<!-- type: diagram -->

*İlk satır, başlıklar, boş satır ve gövde; sunucu hangi siteyi Host başlığından anlar.*

- istek (curl → sunucu)
- GET /index.html HTTP/1.1
- Host: www.ornek.com
- User-Agent: curl/8.12.1
- Accept: */*
- (boş satır: başlıklar bitti)
- yanıt (sunucu → curl)
- HTTP/1.1 200 OK
- Content-Type: text/html
- Content-Length: 1256
- <!doctype html> ...
- istek satırı: yöntem · yol · sürüm
- başlıklar: Host, User-Agent, Accept
- boş satır
- durum satırı: sürüm · kod · açıklama
- başlıklar: Content-Type, Content-Length
- gövde: sayfa içeriği

**Ana mesaj:** curl -I yalnızca başlıkları getirir (HEAD); curl -v bu metni satır satır gösterir.

::: notes
Süre: 4 dk.
HTTP metin tabanlı, istek–yanıt düzeninde çalışan bir protokol. İstemci bir istek gönderir, sunucu bir yanıt döner.
Sol pencere isteği gösteriyor: istek satırı yöntemi, yolu ve sürümü söyler; ardından başlıklar gelir. Host başlığına dikkat; bir sonraki slayttan sonra neden önemli olduğunu göreceğiz. Boş satır başlıkların bittiğini belirtir.
Sağ pencere yanıt: durum satırı sürüm, durum kodu ve açıklama; başlıklar; boş satır; gövde.
Bunlar ders notundaki örneklerdir; gerçek bir siteye gönderilmiş istek değil. Kendi makinenizde curl -v ile gerçeğini LAB-02-04 Adım 3'te göreceksiniz.
curl -I yalnızca başlıkları getirir; bu bir HEAD isteğidir.
Soru: Boş satır neden var? Cevap: başlıkların nerede bittiğini ayırt etmek için.
:::

## 41. HTTP yöntemleri ve durum kodu aileleri
<!-- type: diagram -->

*oc get pods arka planda bir GET, oc delete bir DELETE isteğidir (M04, M06).*

- GET
- Kaynağı oku
- HEAD
- Yalnızca başlıklar (curl -I)
- POST
- Yeni veri gönder
- PUT / PATCH
- Tamamen / kısmen güncelle
- DELETE
- Kaynağı sil
- 1xx
- Bilgi
- 101 Switching Protocols (WebSocket)
- 2xx
- Başarılı
- 200 OK · 201 Created · 204 No Content
- 3xx
- Yönlendirme
- 301 kalıcı · 302 geçici · 304 Not Modified
- 4xx
- İstemci hatası
- 400 hatalı istek · 401 kimlik · 403 yetki · 404 bulunamadı
- 5xx
- Sunucu hatası
- 500 iç hata · 502 · 503 kullanılamıyor · 504 zaman aşımı

**Ana mesaj:** 502, 503, 504: çoğu zaman bir ara katman arkadaki uygulamaya ulaşamıyordur.

::: notes
Süre: 4 dk.
Yöntemler: GET bir kaynağı okur; HEAD yalnızca başlıkları alır, curl -I bunu kullanır; POST yeni veri gönderir ya da oluşturur; PUT ve PATCH tamamen ya da kısmen günceller; DELETE siler.
Kubernetes ve OpenShift API'si de HTTP üzerinden çalışan bir REST API'dir: oc get pods arka planda bir GET, oc delete bir DELETE isteğidir. Bunu M04 ve M06'da kullanacağız.
Durum kodu aileleri: 2xx başarılı, 3xx yönlendirme, 4xx istemci hatası, 5xx sunucu hatası. 1xx bilgi amaçlı, WebSocket geçişindeki 101 gibi.
502, 503 ve 504 çoğu zaman bir ara katmanın, yani yük dengeleyicinin, ters vekil sunucunun ya da OpenShift router'ının arkadaki uygulamaya ulaşamadığını gösterir. OpenShift'te bir Route'un arkasında hazır Pod yoksa router'ın kendi 503 sayfasını görürsünüz (M07, M08).
Soru: 404 ile 503 arasındaki fark ne? Hangisinde sunucuya ulaşıldı? Cevap: ikisinde de bir HTTP yanıtı var, yani ağ çalışıyor; 404'te yol yanlış, 503'te arkadaki servis yok.
:::

## 42. Aynı IP, onlarca site: Host başlığı ve --resolve
<!-- type: diagram -->

- Host: a.ornek.com
- Host: b.ornek.com
- Host: c.ornek.com
- Tek IP
- 203.0.113.10 :443
- a.ornek.com sitesi
- b.ornek.com sitesi
- c.ornek.com sitesi
- sunucu siteyi Host başlığına bakarak seçer
- curl -v --resolve www.ornek.com:443:203.0.113.10 https://www.ornek.com/
- --resolve adı yalnızca bu komut için verilen IP'ye bağlar; DNS'e sorulmaz, ama Host başlığı ve SNI yine www.ornek.com gönderilir. DNS kaydı henüz hazır olmayan bir siteyi veya Route'u test etmenin standart yoludur.

**Ana mesaj:** OpenShift router'ı Route'ları aynı mantıkla ayırır: Host başlığı, HTTPS'te SNI (M07).

::: notes
Süre: 4 dk.
Tek bir IP adresinde yüzlerce web sitesi barınabilir. Sunucu hangi sitenin istendiğini IP'den değil, istekteki Host başlığından anlar. Buna ad tabanlı sanal barındırma denir. HTTPS'te aynı bilgi, şifreleme başlamadan önce TLS el sıkışmasındaki SNI alanında da gönderilir; böylece sunucu doğru sertifikayı seçebilir.
Alttaki komut bir DNS kaydı henüz hazır değilken siteyi test etmenin standart yolu: --resolve ad, port ve IP verir; curl DNS'e sormadan o IP'ye bağlanır ama Host başlığını ve SNI'yi doğru gönderir. Örnekteki adres dokümantasyon adresidir; komut gerçek bir siteye bağlanmaz.
OpenShift bağlantısı: router, cluster'daki bütün Route'lar için aynı IP'leri kullanır ve gelen isteği Host başlığına, HTTPS'te SNI'ye bakarak doğru uygulamaya iletir. Aynı IP'de onlarca site nasıl barınır sorusunun OpenShift'teki cevabı Route'tur.
LAB-02-04 Adım 4'te --resolve ile Host: shop.m02.test:8080 başlığını göndereceksiniz.
Soru: Sunucunun IP'sini biliyorsunuz ama sadece IP ile istek atıyorsunuz ve varsayılan sayfa geliyor. Neden?
:::

## 43. TLS el sıkışması: kimlik doğrulama ve anahtar anlaşması
<!-- type: diagram -->

- İstemci
- tarayıcı, curl
- Sunucu
- example.com :443
- ClientHello (SNI: example.com)
- ServerHello + sertifika
- istemci: zincir ve ad (SAN) doğrulanır
- şifreli: GET / (Host: example.com)
- şifreli: HTTP 200 + sayfa
- Gizlilik
- Aradaki kimse içeriği okuyamaz.
- Bütünlük
- İçerik yolda değiştirilirse fark edilir.
- Kimlik doğrulama
- Sunucunun gerçekten example.com olduğu sertifikayla doğrulanır.

**Ana mesaj:** HTTPS = HTTP + TLS: önce el sıkışma, sonra şifreli HTTP.

::: notes
Süre: 4 dk.
HTTPS, HTTP'nin TLS ile şifrelenmiş hali. TLS üç şey sağlar: gizlilik, bütünlük ve kimlik doğrulama.
El sıkışma: istemci ClientHello gönderir ve içinde SNI ile hangi ada bağlanmak istediğini söyler. Sunucu ServerHello ve sertifikasını gönderir. İstemci sertifika zincirini ve adı, yani SAN alanını doğrular; güvenmeye karar verirse şifreleme anahtarları üzerinde anlaşılır. Bundan sonra HTTP isteği ve yanıtı şifreli kanaldan gider.
Bu, yedi durağın 6. durağı. Yedinci durak şifreli kanal üzerindeki HTTP.
Sertifikaya güvenilmemesi şifreleme olmadığı anlamına gelmez; kimliğin doğrulanamadığı anlamına gelir. Bunu bir sonraki slaytta kendinden imzalı sertifika örneğinde göreceğiz.
Soru: SNI neden şifreleme başlamadan önce gönderiliyor? Cevap: sunucunun hangi sertifikayı göstereceğini seçebilmesi için.
:::

## 44. Sertifika zinciri ve güven
<!-- type: diagram -->

- Kök CA
- işletim sisteminin güven deposunda
- imzalar
- Ara CA
- kök tarafından imzalı
- Sunucu sertifikası
- ara CA tarafından imzalı
- RHEL: /etc/pki/ca-trust/; kuruma ait CA update-ca-trust ile eklenir (M11)
- Tarayıcı ve curl zinciri sunucudan köke doğru izler
- Sertifikanın önemli alanları
- Subject
- kime verildi: CN=example.com
- SAN
- geçerli adlar ve IP'ler (ad kontrolü burada)
- Issuer
- imzalayan CA
- notBefore / notAfter
- geçerlilik tarihleri
- Kendinden imzalı sertifika
- Subject ile issuer aynıdır; hiçbir tanınmış CA onaylamamıştır. Şifreleme vardır, kimlik doğrulanamaz.
- curl: (60) SSL certificate problem
- curl --cacert ca.pem https://…

**Ana mesaj:** curl -k doğrulamayı tamamen kapatır: doğrusu CA'yı --cacert ile göstermektir.

::: notes
Süre: 4 dk.
Sertifika, sunucunun açık anahtarını ve kimlik bilgilerini taşıyan, bir sertifika otoritesince imzalanmış belge. Önemli alanlar: Subject kime verildiği, SAN sertifikanın geçerli olduğu bütün adlar ve IP'ler, tarayıcılar ad kontrolünü SAN'da yapar; Issuer imzalayan CA; geçerlilik tarihleri.
Tarayıcınız ya da curl sunucu sertifikasından başlayarak imza zincirini yukarı doğru izler: sunucu sertifikasını bir ara CA, ara CA'yı bir kök CA imzalamıştır. Kök CA işletim sisteminizin güven deposundaysa zincir güvenilirdir. RHEL'de güven deposu /etc/pki/ca-trust/ altında; kuruma ait bir CA'yı güvenilir kılmak update-ca-trust ile yapılır, M11'de.
Kendinden imzalı sertifikada subject ile issuer aynıdır. Tarayıcı bağlantınız gizli değil uyarısı, curl ise SSL certificate problem hatası verir. Bu şifreleme olmadığı anlamına gelmez; kimliğin doğrulanamadığı anlamına gelir.
Uyarı: curl -k güven zincirini ve ad kontrolünü tamamen kapatır. Yalnızca ne yaptığınızı bildiğiniz bir lab ortamında, geçici olarak kullanın. oc login --insecure-skip-tls-verify aynı riski taşır.
OpenShift Local kendi ürettiği sertifikayı kullanır; bu yüzden güven uyarısı görürsünüz (M06). Route TLS sonlandırma türleri edge, passthrough ve reencrypt M07 ve M14'te.
Soru: Sertifika SAN listesinde olmayan bir adla bağlanırsanız ne olur?
:::

## 45. curl -v çıktısını yedi durağa ayırmak
<!-- type: diagram -->

- curl -v -o /dev/null https://example.com/ · örnek (kısaltılmış)
- * Host example.com:443 was resolved.
- * IPv4: 104.20.23.154, 172.66.147.243
- *   Trying 104.20.23.154:443...
- * Connected to example.com port 443
- * TLSv1.3 (OUT), TLS handshake, Client hello (1)
- * TLSv1.3 (IN), TLS handshake, Server hello (2)
- * TLSv1.3 (IN), TLS handshake, Certificate (11)
- *  subject: CN=example.com
- *  SSL certificate verify ok.
- > GET / HTTP/2
- > Host: example.com
- < HTTP/2 200
- Durak 2 · DNS
- was resolved: ad çözüldü
- Durak 5 · TCP
- Trying … Connected: 443 açık
- Durak 6 · TLS
- hello, Certificate, verify
- Durak 7 · HTTP
- > istek, < yanıt ve durum kodu

**Ana mesaj:** * curl'ün kendi notudur, > giden istek, < gelen yanıttır; hangi satırda durduğuna bakın.

::: notes
Süre: 5 dk.
curl -v bağlantının her adımını yazar; -o /dev/null sayfa içeriğini atar, böylece yalnızca ayrıntıları görürsünüz. Bu çıktı ders notundaki örnektir ve kısaltılmıştır; adresler, sertifika bilgileri ve sürümler sizde farklı olacak.
Renklere bakın. Mavi satırlar 2. durak: ad çözüldü, IP adresleri geldi. Yeşil satırlar 5. durak: Trying ile TCP bağlantısı deneniyor, Connected ile kuruldu. Sarı satırlar 6. durak: TLS el sıkışması, sertifika bilgileri ve doğrulama sonucu. Kırmızı satırlar 7. durak: giden HTTP isteği ve gelen yanıt.
Yıldızla başlayan satırlar curl'ün kendi açıklamaları; büyüktür işareti giden isteği, küçüktür işareti gelen yanıtı gösterir.
Sorun gidermede asıl soru şu: çıktı hangi satırda durdu? Resolved satırı yoksa DNS; Trying'den sonra Connected yoksa refused ya da timeout; TLS satırlarında hata varsa sertifika; HTTP yanıtı varsa artık ağ değil uygulama konuşuyor.
LAB-02-04 Adım 3'te bu çıktıyı kendi makinenizde işaretleyeceksiniz.
Soru: Çıktıda Trying satırı var ama Connected yok ve komut bekliyor. Hangi durak sorunlu?
:::

## 46. LAB-02-04 — Portlar, HTTP ve TLS: ss, curl, openssl
<!-- type: lab -->

- LAB-02-04
- Portlar, HTTP ve TLS: ss, curl, openssl
- Süre
- 25 dk
- Ortam
- RHEL 10 makinesi
- Yetki
- Normal kullanıcı (ss -p: sudo)
- Tür
- Rehberli
- Bu labda
- ss ile dinlenen portlar
- Yerel HTTP sunucusu (127.0.0.1:8080)
- curl -v çıktısını katmanlara ayırma
- --resolve ile Host başlığı
- refused ile timeout farkı
- example.com sertifikası: openssl s_client
- Kendinden imzalı sertifika: güven, ad uyuşmazlığı
- Başarı ölçütü: 200 ve 404 alındı; refused ile timeout farkı açıklandı; curl: (60) ve --cacert ile 200 görüldü; temizlik yapıldı.

**Ana mesaj:** 200 ve 404 alındı; refused ile timeout farkı açıklandı; curl: (60) ve --cacert ile 200 görüldü; temizlik yapıldı.

::: notes
Süre: 25 dk lab.
Lab dosyası: labs/LAB-02-04-ports-http-tls.md. Önce Demo A'yı (instructor/demo-script.md) on dakika gösterin.
Süre dağılımı: Adım 1 üç dakika, Adım 2–3 altı dakika, Adım 4 iki dakika, Adım 5 üç dakika, Adım 6 dört dakika, Adım 7 altı dakika, temizlik iki dakika.
Önkoşul: 8080 ve 8443 portları boş olmalı. İki test sunucusu da yalnızca 127.0.0.1'de dinler; makinenin dışından erişilemez.
Adım 7'de kendinden imzalı sertifika ve özel anahtar üretilir; anahtarı paylaşmayın, lab sonunda silin. ss çıktısında genel IP adresiniz görünebilir; paylaşmadan önce silin.
Zaman daralırsa Adım 6'nın openssl x509 kısmını demo olarak gösterin.
:::

## 47. Katmanlı teşhis
<!-- type: section -->

- BÖLÜM 06
- "Siteye erişemiyorum" sorununu yedi durağı izleyerek bulmak.
- Gözlem araçları
- Katmanlı teşhis akışı
- Üç klasik durum
- Gerçek hayat senaryosu
- LAB-02-05 ve mini proje

::: notes
Süre: 1 dk.
Son bölüm: öğrendiklerimizi sorun gidermede birleştiriyoruz. Yolculuğu bu kez tersten, nerede koptu sorusuyla izleyeceğiz.
Soru: Açılışta tahtaya yazdığınız cevap listesine geri dönelim; hangi durakları söylemiştik, hangilerini kaçırmıştık?
:::

## 48. Gözlem araçları: hangi soru, hangi komut?
<!-- type: table -->

- Soru
- Araç
- Örnek komut
- Adresim, maskem ne?
- ip addr
- ip -br addr
- Paketlerim nereye gidiyor?
- ip route
- ip route get 8.8.8.8
- Komşularımın MAC adresleri?
- ip neigh
- Hedefe ulaşabiliyor muyum?
- ping, tracepath
- ping -c 3 8.8.8.8
- Bu ad hangi IP?
- dig, host
- dig +short example.com
- Uygulama adı nasıl çözüyor?
- getent
- getent ahosts example.com
- Hangi portlar dinleniyor?
- ss
- sudo ss -tulnp
- Servis HTTP düzeyinde yanıt veriyor mu?
- curl
- curl -v http://127.0.0.1:8080/
- Sertifika kimin, ne zaman bitiyor?
- openssl s_client
- openssl s_client -connect example.com:443
- Kabloda gerçekte ne geçiyor?
- tcpdump
- sudo tcpdump -ni any port 53

**Ana mesaj:** ifconfig, netstat ve route eski net-tools'tandır; RHEL'de ip ve ss kullanılır.

::: notes
Süre: 3 dk.
Her sorunun bir aracı var. Bu tablo cheat sheet'in de omurgası.
Birkaç ayrıntı: ip -br kısa tek satırlık özet verir. ping -c 3 üç paket gönderip durur. ss'te t TCP, u UDP, l yalnızca dinleyenler, n sayısal, p süreci gösterir; başka kullanıcıların süreçleri için sudo gerekir. curl'de -v ayrıntılı, -I yalnızca başlıklar, -s sessiz, -o /dev/null gövdeyi at, --connect-timeout bağlantı için en fazla bekleme süresi.
Eski kılavuzlarda ifconfig, netstat ve route komutlarını göreceksiniz; onlar net-tools paketindendir ve RHEL'de yerlerini ip ile ss almıştır.
Uyarı: bu araçları yalnızca kendi makinenize, kendi lab ortamınıza ve test için herkese açık uç noktalara yöneltin. Başkasına ait sistemlerde port taraması kurallara ve çoğu ülkede yasalara aykırıdır.
tcpdump kabloda gerçekte ne geçtiğini gösterir; LAB-02-02'de NAT'ı onunla gözlemleyeceksiniz.
Soru: Bir ağ geçidi ping'e yanıt vermiyor. Ağ geçidinin MAC adresini hangi komutla yine de görebilirsiniz?
:::

## 49. Siteye erişilemiyor: beş soru, sırayla
<!-- type: diagram -->

- 1 · Adres ve ağ geçidi var mı?
- ip -br addr
- ip route
- evet
- Hayır
- Arayüz, DHCP veya statik ayar: nmcli device show
- 2 · Ad çözülüyor mu?
- getent ahosts AD
- dig AD
- Hayır / yanlış IP
- DNS veya /etc/hosts: resolv.conf, hosts
- 3 · Hedefe yol var mı?
- ip route get IP
- tracepath IP
- Routing, ağ geçidi veya güvenlik duvarı
- 4 · Port açık mı?
- curl -v
- ss -tlnp
- refused
- Servis yok, yanlış port veya yanlış adres
- timeout
- Güvenlik duvarı, yanlış IP veya yol
- 5 · HTTP ve TLS doğru mu?
- openssl s_client
- 4xx / 5xx
- Uygulama veya ara katman
- sertifika
- Ad uyuşmazlığı, süre, güvenilmeyen CA
- Ağ tarafı sağlam; sorun istemcide veya içerikte

**Ana mesaj:** ping yanıt vermese de 4. adımı deneyin: pek çok ağ ICMP'yi engeller.

::: notes
Süre: 5 dk.
Bu slayt modülün asıl çıktısı; LAB-02-05 boyunca ekranda kalsın. Siteye erişemiyorum dendiğinde rastgele komut denemek yerine yolculuğu baştan izleyin. Her adım bir öncekinin çalıştığını varsayar.
Bir: adresim ve ağ geçidim var mı? ip -br addr ve ip route. Yoksa arayüz, DHCP ya da statik ayar sorunu; nmcli device show ile bakın. İki: ad çözülüyor mu? getent ahosts ile dig çıktısını karşılaştırın. Çözülmüyorsa ya da yanlış IP geliyorsa DNS ya da /etc/hosts sorunu. Üç: hedefe yol var mı? ip route get, ping, tracepath. Yoksa routing, ağ geçidi ya da güvenlik duvarı.
Dört: port açık mı? curl -v ile bakın; refused ise servis çalışmıyor, yanlış portta ya da yanlış adreste dinliyor; sunucuda ss -tlnp. Timeout ise güvenlik duvarı, yanlış IP ya da yol sorunu. Beş: HTTP ve TLS yanıtı doğru mu? 4xx ya da 5xx uygulama ya da ara katman; sertifika hatası ad uyuşmazlığı, süresi dolmuş ya da güvenilmeyen CA; 200 ise ağ tarafı sağlam, sorun istemcide ya da içerikte.
Not: ping yanıt vermiyor diye hedef kapalı değildir; pek çok sunucu ve ağ ICMP'yi engeller. Üçüncü adımda ping başarısızsa dördüncü adımı yine deneyin.
Günlük operasyon kuralı: bir şeyi değiştirmeden önce mevcut durumu not edin: ip addr, ip route, /etc/resolv.conf, /etc/hosts. Bağlantı sorununu çözmek için güvenlik duvarını ya da SELinux'u kapatmayın; önce nedeni bulun.
Soru: Bu akışta hangi adımı atlayıp doğrudan beşinci adıma gitmek sizi yanıltabilir?
:::

## 50. Üç klasik şikâyet, üç teşhis yolu
<!-- type: board -->

- ping çalışıyor, site açılmıyor
- IP katmanı sağlam
- Sorun daha yukarıda
- curl -v: hangi satırda durdu?
- Port: servis çalışıyor mu?
- HTTP: yol veya Host başlığı
- TLS: sertifika
- IP ile açılıyor, adla açılmıyor
- ad çözümleme
- getent ahosts AD ile dig AD karşılaştırın
- Farklıysa /etc/hosts'a bakın
- DNS kaydı yok veya yanlış
- Çözümleyiciye ulaşılamıyor
- HTTPS: SNI ve sertifika da etken
- refused mı, timeout mu?
- port
- Refused: portta kimse yok
- Sunucuda ss -tlnp: hangi adres ve port?
- Timeout: yanıt hiç gelmedi
- Adres, rota, güvenlik duvarı
- Refused hızlı gelir, timeout bekletir

**Ana mesaj:** Rastgele komut denemeyin: yolculuğu baştan izleyin; her adım bir öncekini varsayar.

::: notes
Süre: 4 dk.
Sahada en sık duyacağınız üç şikâyet.
Birincisi: ping çalışıyor ama site açılmıyor. IP katmanı sağlam demektir; sorun daha yukarıda: port, HTTP ya da TLS. curl -v ile bağlantının hangi satırda durduğuna bakın.
İkincisi: IP ile açılıyor, adla açılmıyor. Sorun neredeyse her zaman ad çözümlemede: DNS kaydı yok ya da yanlış, /etc/hosts'ta unutulmuş bir satır var ya da çözümleyiciye ulaşılamıyor. getent ahosts AD ile dig AD çıktılarını karşılaştırın; farklıysa /etc/hosts'a bakın. HTTPS'te IP ile açılıp adla açılmama durumunda SNI ve sertifika da etken olabilir.
Üçüncüsü: refused ile timeout farkı. Refused: makineye ulaştınız, portta kimse yok; sunucuda ss -tlnp ile programın hangi adres ve portta dinlediğine bakın. Timeout: yanıt hiç gelmedi; adresin doğruluğunu, rotayı ve güvenlik duvarını kontrol edin.
Hatırlatıcı cümle: refused hızlı gelir, timeout bekletir.
Soru: Bir bağlantı hatası anında geliyorsa ilk nereye bakarsınız?
:::

## 51. Senaryo: Route adresi çözümlenmiyor
<!-- type: flow -->

*Ekip uygulamayı suçlar; platform mühendisi yedi durağı baştan izler.*

- 1 · Belirti
- Siteye ulaşılamıyor; Pod logları temiz.
- ip route
- 2 · 1. durak
- Ağ ve varsayılan rota tamam.
- dig ADI
- 3 · 2. durak
- NXDOMAIN: ad çözülmüyor, hepsinde.
- 4 · Kök neden
- Bakımda *.apps joker kaydı unutuldu.
- curl -v URL
- 5 · Çözüm
- Kayıt eklendi; önbellek temizlendi.

**Ana mesaj:** Sorun uygulamada değil 2. duraktaydı: katmanlı teşhis ekibin bir saatini kurtarırdı.

::: notes
Süre: 4 dk.
Gerçek bir senaryo. Bir yazılım ekibi yeni uygulamasını test cluster'ına dağıtıyor ve OpenShift'in verdiği siparis-test.apps.ocp-test.sirket.local adresini tarayıcıya yazıyor: bu siteye ulaşılamıyor. Ekip uygulamayı suçlayıp Pod loglarına bakıyor; loglar temiz.
Platform mühendisi bölüm 11'deki sırayı izliyor. Bir: geliştiricinin dizüstü ağa bağlı, varsayılan rota var. İki: dig siparis-test… sorgusu status NXDOMAIN veriyor; ad çözülmüyor, uygulamaya hiç istek gitmemiş, loglar bu yüzden temiz. Mühendis cluster'ın başka bir uygulamasını deniyor: console… adı da NXDOMAIN. Sorun tek bir Route'ta değil, bütün *.apps alanında.
Kurum DNS'ine bakınca haftalık bakımda DNS sunucusu taşınırken joker kaydın unutulduğu görülüyor. Kayıt eklenir. Hemen ardından bazı geliştiriciler hâlâ hata alır, çünkü çözümleyicileri NXDOMAIN yanıtını önbelleğe almıştır; birkaç dakika sonra geçer. Mühendis curl -v ile doğrular: DNS çözülüyor, 443'e bağlanılıyor, sertifika şirket CA'since imzalı, yanıt 200.
Ders: sorun uygulamada değil 2. duraktaydı. Route ve router'ın kendisi M07'de.
Soru: Pod loglarında neden hiçbir iz yoktu? Cevap: istek uygulamaya hiç ulaşmadı.
:::

## 52. LAB-02-05 — Challenge: "Siteye Erişemiyorum"
<!-- type: lab -->

- LAB-02-05
- Challenge: "Siteye Erişemiyorum"
- Süre
- 15 dk (seviye 2: +10)
- Ortam
- RHEL 10 makinesi
- Yetki
- sudo (/etc/hosts)
- Tür
- Challenge; adım adım çözüm yok
- Bu labda
- Siteyi kurun (eşli çalışma veya betik)
- Sağlıklı hali not edin: getent, ss, curl -v
- Arıza uygulanır; sağlık kontrolü 200 vermez
- Katman katman teşhis; kayıt tutun
- Düzeltin: beklenen doğru duruma dönün
- Kök nedeni tek cümleyle yazın
- Başarı ölçütü: curl 200 döndü; teşhis kaydında en az üç katman var; kök neden tek cümleyle yazıldı.

**Ana mesaj:** curl 200 döndü; teşhis kaydında en az üç katman var; kök neden tek cümleyle yazıldı.

::: notes
Süre: 15 dk lab, seviye 2 için 10 dk daha.
Lab dosyası: labs/LAB-02-05-site-unreachable-challenge.md. Senaryo: shop.m02.test:8080 adresindeki test sitesi dün akşama kadar çalışıyordu; geliştirici siteye erişemiyorum, uygulama çöktü herhalde diyor.
Bu bir challenge: adım adım çözüm verilmez. Beklenen doğru durum tablosu var: /etc/hosts'ta tam olarak 127.0.0.1 shop.m02.test # M02-LAB satırı; ~/m02-site/index.html dosyası; python3 http.server 8080 --bind 127.0.0.1 süreci; sağlık kontrolü 200. Tanım dışı değişiklik, örneğin siteyi başka porta taşımak, çözüm sayılmaz.
Sağlıklıyken getent ahosts, ss -tlnp ve curl -v çıktılarını bir kez kaydetmelerini isteyin; arızadan sonra karşılaştırmak çok kolaylaşır.
Eğitmen notu: ilk on dakikada çözemeyenlere ipucu 1'i, on ikinci dakikada ipucu 2'yi açtırın. Arıza kartlarını eşli çalışma için dağıtın. Kapanışta iki ya da üç teşhis kaydını sesli okutun; mesaj: belirti kök neden değildir.
:::

## 53. site-challenge.sh: kurulum, arıza, kontrol, geri alma
<!-- type: chevrons -->

*Betik yalnızca /etc/hosts içindeki M02-LAB satırlarına ve ~/m02-site dosyalarına dokunur.*

- setup
- Siteyi kurar; sonunda check çalışır.
- break
- Bir veya iki gizli arıza uygular.
- check
- Dört satırda OK veya FAIL yazar.
- status
- Durumu ipucu vermeden gösterir.
- reveal
- Arızaları gösterir; challenge biter.
- reset
- Her şeyi geri alır.
- Prova durumu: doğrulanmadı
- Betik repoda var ama henüz gerçek bir RHEL 10 makinesinde prova edilmedi. Prova edilene kadar sınıfta eşli çalışma yolu yedek olarak hazır tutulur.

**Ana mesaj:** Normal kullanıcıyla çalıştırın; arıza kısmını okumayın, betiği challenge bitince okuyun.

::: notes
Süre: 2 dk.
Betik kurs reposunda: scripts/m02/site-challenge.sh. Alt komutlar: setup sağlıklı kurulumu yapar ve sonunda check çalıştırır; break bir ya da iki gizli arıza uygular ve hangisini seçtiğini söylemez; check runbook satırlarını OK ya da FAIL olarak yazar; status ipucu vermeden durumu gösterir; reveal uygulanan arızaları gösterir ve challenge'ı bitirir; reset her şeyi geri alır.
Betik normal kullanıcıyla çalıştırılır, sudo ile değil; yalnızca /etc/hosts için kendisi sudo ister. Dosyayı çalıştırılabilir izinle gelmeyebileceği için bash DOSYA biçiminde çağırın.
Kapsamı sınırlı: /etc/hosts içindeki M02-LAB ile biten satırlar, ~/m02-site dizini, günlük, pid ve durum dosyaları, ve sizin kullanıcınıza ait http.server süreçleri.
Önemli: betik henüz gerçek bir RHEL 10 makinesinde prova edilmedi; doğrulanmalı. Dersten önce setup, break, check, reveal ve reset akışını kendi makinenizde bir kez çalıştırın. Prova edilene kadar sınıfta eşli çalışma yolunu yedek olarak hazır tutun.
Soru: Teşhis bitmeden reveal çalıştırmak neden challenge'ı bozar?
:::

## 54. Mini proje — Bir web isteğinin yolculuğu
<!-- type: lab -->

- Mini proje
- Bir web isteğinin yolculuğu
- Teslim
- m02-yolculuk.md
- Yer
- Kişisel repo (M00)
- Ölçüt
- Her durağın kanıtı ve yorumu
- Bu labda
- Durak 1: IP, ön ek, ağ geçidi, kaynak
- Durak 2: DNS yanıtı, çözümleyici, TTL (iki sorgu)
- Durak 3–4: ip route get, tracepath, NAT
- Durak 5: hedef port, TCP bağlantısı
- Durak 6: sertifika konusu, SAN, veren, tarihler
- Durak 7: durum kodu ve iki başlık
- Kapanış: durak bozulsaydı hangi hata?
- Başarı ölçütü: Her durağın kanıtı ve yorumu var; genel IP, kullanıcı, proje ve makine adı yer tutucuyla gizlenmiş.

**Ana mesaj:** Her durağın kanıtı ve yorumu var; genel IP, kullanıcı, proje ve makine adı yer tutucuyla gizlenmiş.

::: notes
Süre: 30 dk, ders sonrası da yapılabilir.
Görev: seçtiğiniz bir HTTPS sitesi için, örneğin docs.redhat.com ya da example.com, kendi lab makinenizden çıkan isteğin yedi durağını komut çıktılarıyla belgeleyin ve kısa bir Markdown raporu yazın. Raporu M00'da açtığınız kişisel repoya m02-yolculuk.md adıyla gönderin.
Her madde için komut, çıktının ilgili kısmı ve bir ya da iki cümlelik yorum. DNS durağında aynı sorguyu iki kez çalıştırıp TTL'nin nasıl değiştiğini yorumlayın. Kapanışta her durak için bu durak bozulsaydı hangi hatayı görürdüm sorusunu tek cümleyle cevaplayın.
Kurallar: raporda genel IP adresiniz, kullanıcı adınız, proje kimliğiniz ya da makine adınız görünmemeli; GENEL_IP, PROJE_ID gibi yer tutucularla değiştirin. Özel adresler kalabilir. Başkasına ait bir sistemde port taraması yapmayın; yalnızca bir HTTPS isteği gönderin.
Değerlendirme ölçütleri eğitmen dosyalarında; özetle her durağın kanıtına ve yorumun doğruluğuna bakılır.
:::

## 55. EX200 "temel ağ yönetimi" ile örtüşme
<!-- type: board -->

*EX200 RHEL 10 tabanlıdır; M02 yapılandırma yapmaz, adresleri ve DNS'i okumayı öğretir.*

- M02'de: okumak
- bu modülde öğrenilir
- Adres, maske, ağ geçidi, DNS okuma
- Ad çözümleme sırası: hosts, sonra DNS
- ip, ss, dig, getent, curl ile gözlem
- Kaynağı ayırt etme: DHCP mi statik mi
- M11'de: yapılandırmak
- RHCSA hedefleriyle işlenecek
- IPv4 ve IPv6 adreslerini yapılandırma (nmcli)
- Ad çözümlemeyi kalıcı yapılandırma
- Ağ servislerini açılışta başlatma
- firewalld ile erişimi kısıtlama

**Ana mesaj:** Önce okumayı öğrenin, sonra elle yapılandırın: nmcli ve firewalld M11'dedir.

::: notes
Süre: 2 dk.
RHCSA sınavı, yani EX200, RHEL 10 tabanlı ve temel ağ yönetimi başlığı altında şunları sayıyor: IPv4 ve IPv6 adreslerini yapılandırmak, ad çözümlemeyi yapılandırmak, ağ servislerinin açılışta başlamasını sağlamak ve firewalld ile ağ erişimini kısıtlamak.
Bu modülde yapılandırma yapmıyoruz; adreslerin, maskelerin, ağ geçidinin ve DNS'in ne olduğunu ve nasıl okunduğunu öğreniyoruz. Aynı konuların nmcli ile yapılandırılması, /etc/hosts ve çözümleyici ayarlarının kalıcı hale getirilmesi ve firewalld M11'de RHCSA hedefleriyle eşlenerek işlenecek. Sınav hedeflerinin resmi ve güncel listesi her zaman Red Hat'in EX200 sayfasıdır.
Soru: RHCSA'ya hazırlananlardan, nmcli ile hiç statik adres verenler var mı?
:::

## 56. Özet: M02'de neler öğrendik?
<!-- type: closing -->

- Yedi durak: adres, ad çözme, yakın mı, NAT, port, TLS, HTTP
- CIDR: blok yöntemi; /26 → 62 host; özel adresler ve OpenShift blokları
- Routing ve NAT: ip route, ağ geçidi, SNAT, DNAT, Podman köprüsü
- DNS ve DHCP: kayıt türleri, TTL, getent ile dig farkı, DORA
- Port, HTTP, TLS: refused ile timeout, Host başlığı, curl -v, sertifika
- Sıradaki: quiz.md, cheatsheet.md ve M03 container temelleri.

::: notes
Süre: 3 dk.
Bugün OpenShift'in altındaki ağ temelini kurduk. Açılışta tahtaya yazdığınız cevap listesine dönün: hangi durakları söylemiştiniz, hangilerini şimdi ekleyebilirsiniz?
Yedi durağı bir kez birlikte sayalım: adres, ad çözme, hedef yakın mı, NAT, port, TLS, HTTP. Bir adım başarısız olursa sonrakilerin hiçbiri olmaz; teşhis sırası da buradan geliyor.
Üç kalıcı cümle: refused hızlı gelir, timeout bekletir; dig /etc/hosts'a bakmaz, getent bakar; önce elle hesaplayın, sonra araçla doğrulayın.
Hatırlatma: field-notes.md dosyasını lab çalıştırırken doldurun; takıldığınız yerler materyale geri beslenecek.
Soru: Bir arkadaşınız size siteye erişemiyorum dese, ilk üç sorunuz ne olur?
:::

## 57. Kendinizi sınayın: altı soru
<!-- type: cards -->

*Quiz 23 sorudur (quiz.md); yanıtlar eğitmen dosyalarında.*

- Alt ağ hesabı
- 192.168.50.200/27: ağ ve yayın adresi nedir?
- Host başlığı
- Aynı IP'de onlarca site: sunucu hangisini seçer?
- ping var, site yok
- İlk üç komutunuz ne olur, hangi katmanı eler?
- dig ile uygulama
- dig doğru, uygulama başka IP'ye gidiyor: neden?
- refused ve timeout
- Hangisi hızlı gelir; hangisi neyin işareti?
- /20 ve /24
- Bir /20 içine kaç tane /24 sığar?

**Ana mesaj:** Mülakat soruları bu modülde yok; Seviye 2 ve sonrasında gelecek.

::: notes
Süre: 5 dk.
Altı tartışma sorusu; çiftler halinde ya da sınıfça cevaplayın. Her biri bir hedefi ölçüyor: alt ağ hesabı H2, Host başlığı H6, ping var site yok ve dig ile uygulama farkı H7 ve H4, refused ile timeout H6, /20 ile /24 H2.
Alıştırma setinde on soru var; yanıtlar instructor/challenge-solutions.md dosyasında. Quiz 23 sorudur ve modül klasöründe, yanıt anahtarı eğitmen dosyasında.
Soru: Hangi soruda takıldınız ve bunu hangi lab adımıyla tekrar edebilirsiniz?
:::

## 58. Kaynaklar
<!-- type: table -->

*Ders notu bölüm 15; hepsi 7 Aralık 2026'da kontrol edildi.*

- Konu
- Kaynak
- Özel IPv4 adresleri
- RFC 1918 · RFC 5737 (dokümantasyon) · RFC 6598 (CGNAT) · RFC 3927
- Ayrılmış alan adları
- RFC 2606 · RFC 6761 (example.com, .test)
- GCP VPC, alt ağlar, VM maskeleri
- docs.cloud.google.com/vpc/docs
- GCP iç DNS, IP adresleri
- docs.cloud.google.com/compute/docs/internal-dns
- OpenShift kurulum parametreleri
- openshift-docs, enterprise-4.22 ve enterprise-5.0
- OpenShift Local ağ ve DNS
- github.com/crc-org/docs (networking)
- Kubernetes Service ve Pod DNS
- kubernetes.io/docs/concepts/services-networking/dns-pod-service
- Podman ağı
- containers/podman basic_networking.md
- RHCSA EX200 hedefleri
- redhat.com, EX200 sınav sayfası

**Ana mesaj:** dhcp-client kaldırıldı bilgisi arama dizininden okundu: doğrulanmadı (ders notu bölüm 7).

::: notes
Süre: 1 dk.
Kaynakların tam listesi ve bağlantıları ders notunun 15. bölümünde; hepsi 7 Aralık 2026'da kontrol edildi.
Dürüstlük notu: RHEL 10'da dhcp-client paketinin kaldırıldığı bilgisi Red Hat dokümanından, otomatik erişim engellendiği için arama dizini üzerinden okundu; doğrulanmalı olarak işaretli. RHEL 10 depolarındaki paket adları da CentOS Stream 10 ve UBI 10 depolarında kontrol edildi, RHEL 10 üzerinde doğrulanmalı.
Ayrıca tüm lablar henüz gerçek bir RHEL 10 makinesinde baştan sona çalıştırılmadı; modülün durumu DOCUMENTED. field-notes.md dosyanız bu doğrulamayı besleyecek.
Teşekkürler; sıradaki modül M03 container temelleri.
:::
