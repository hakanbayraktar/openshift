# M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node: Slayt Metni ve Konuşmacı Notları

M18 destesinin (`M18-cluster-installation-bare-metal.pptx`) slayt metinleri ve konuşmacı notları.

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node
<!-- type: cover -->

- MODÜL 18 · SEVİYE 2 — ORTA / YÖNETİCİ
- Installer'ın hiçbir altyapı kurmadığı yerde OpenShift: helper sunucu, Agent-based ISO, Assisted ve UPI karşılaştırması, doğrulama, devir ve teşhis.
- Süre
- Teori 245 dk · çekirdek lab 630 dk
- Ön koşul
- M16 · M01 · M02
- Ortam
- RHEL 10 helper · ENV-04 / 07 / 08
- Devir ve teşhis
- doğrulama · devir · teşhis
- Cluster
- 3 + 2 · SNO · compact
- Agent ISO
- install-config + agent-config
- Helper
- DNS · NTP · HTTP · HAProxy
- Plan
- envanter · IP · DNS · port matrisi

::: notes
Süre: 2 dk.
M18'e hoş geldiniz. M16'da haritayı çizdik, M17'de AWS'de installer'ın bizim yerimize DNS'i, ağı ve yük dengeleyiciyi kurduğunu gördük. Bu modülde o yardım tamamen kalkıyor: veri merkezinde installer'ın konuşacağı bir bulut API'si yok.
Sağdaki katmanlar modülün yolu. En altta plan: envanter, IP, DNS, port matrisi. Üstünde helper sunucu, sonra Agent-based ISO, sonra cluster, en üstte devir ve teşhis.
Süre planı bu deste: açılış 10 dk, S1-S12 teori bölümleri 245 dk, kapanış 20 dk; çekirdek lablar 630 dk, isteğe bağlı lablar 495 dk. Önerilen model üç gün. Bilgiler 2026-12-08 tarihinde 4.22 ve 5.0 belgelerinin kaynak dosyalarından doğrulandı; modül durumu DOCUMENTED, hiçbir lab sahibi tarafından henüz kanıtlanmadı.
Soru: Bir müşteri 'veri merkezine OpenShift kuracağız' dediğinde kurulum gününden önce ağ ekibinden neleri istersiniz? Yanıtları tahtaya yazın; üçüncü günün sonunda bu listeye döneceğiz.
:::

## 2. Kurulum gününden önce sorulan altı soru
<!-- type: diagram -->

*Kurulum başarısız olduğunda neredeyse her zaman DNS, zaman, yük dengeleyici veya ağ suçludur.*

- Kaç sunucu, hangi boyut?
- Rol, CPU, RAM, disk, MAC
- Hangi IP ve adlar?
- Makine ağı, api, api-int, *.apps
- DNS'e hangi kayıtlar?
- A, PTR, joker kayıt
- Yük dengeleyiciye hangi portlar?
- Nasıl kuracağız?
- Agent-based, Assisted, UPI
- "Tamam" neye bakılarak?
- Doğrulama ve devir kaydı
- Plan
- LAB-18-01
- Helper
- LAB-18-02..06
- SNO
- LAB-18-07
- 3 + 2
- LAB-18-08
- Sonrası
- LAB-18-11
- Teşhis
- LAB-18-13
- Modülün yolu: plan → helper → köprü SNO → asıl kurulum → doğrulama → teşhis

**Ana mesaj:** Bu modül, altı sorunun yanıtını elle kurarak ve ölçerek öğretir.

::: notes
Süre: 3 dk.
Bir kurumda 'OpenShift kuracağız' dendiğinde ilk toplantıda şu altı soru sorulur: kaç sunucu, hangi boyutta? Hangi IP'ler ve adlar? DNS'e hangi kayıtlar girecek? Yük dengeleyiciye hangi portlar açılacak? Kurulumu nasıl yapacağız: tek ISO ile mi, web arayüzüyle mi, elle mi? Ve bittiğinde 'tamam' demek için neye bakacağız?
Alttaki altı kutu modülün yolu ve her kutunun lab kimliği. Plan LAB-18-01; helper LAB-18-02 ile 06; SNO köprü kurulumu LAB-18-07; üç control plane artı iki worker LAB-18-08; kurulum sonrası LAB-18-11; teşhis LAB-18-13.
Vurgu: Installer bare metal'de altyapı kurmaz. Dört servis (DNS, zaman, dosya sunumu, yük dengeleme) bizim işimiz; hatanın büyük kısmı da orada çıkar.
Soru: Bu altı sorudan hangisini işinizde en çok duydunuz, hangisi genelde son dakikaya kalıyor?
:::

## 3. Bu modülün sonunda neler yapabileceksiniz?
<!-- type: cards -->

- H1 · Tasarlar
- Envanter, IP/DNS planı, port matrisi.
- H2 · Kurar
- Helper'da dört servisi kurar, ölçer.
- H3 · Yazar
- İki YAML dosyası; agent ISO üretir.
- H4 · Kurar
- SNO ve 3 + 2 cluster; compact farkı.
- H5 · Karşılaştırır
- Assisted ile aynı kurulumu yapar; karşılaştırır.
- H6 · Doğrular
- Kurulum sonrası sağlık kontrolü ve devir kaydı.
- H7 · Sorun giderir
- DNS, NTP, LB, ağ, disk, sertifika.
- H8 · Açıklar
- UPI, PXE ve bağlantısız kurulum gerekleri.

**Ana mesaj:** Ölçüm: ön kontrol raporu, cluster-validate çıktısı, devir kaydı, bozuk helper teşhisi.

::: notes
Süre: 3 dk.
Sekiz hedef; fiillere dikkat: tasarlar, kurar, yazar, karşılaştırır, doğrular, sorun giderir, açıklar.
İzlenebilirlik: H1 LAB-18-01'de; H2 LAB-18-02 ile 06'da; H3 ve H4 LAB-18-07, 08, 09'da; H5 LAB-18-10'da; H6 LAB-18-11 ve 12'de; H7 LAB-18-06 ve 13'te; H8 LAB-18-05, 14 ve 15'te ölçülür. Ders notundaki izlenebilirlik tablosunda quiz ve mini proje bağlantıları da var.
Dürüst kapsam: donanım gerektiren labların (08, 09, 10, 12) ortamı henüz kurulmadı; bu labları sahibin kayıtlı kanıtıyla veya akış şemasıyla izleyeceğiz. Uydurma çıktı göstermeyeceğiz.
Soru: Sekiz hedeften hangisi işinizde ilk gün işe yarayacak?
:::

## 4. Üç gün: helper, kurulum, doğrulama ve teşhis
<!-- type: chevrons -->

*Her gün bir sınıf içi kurulum bekleme süresi anlatımla doldurulur.*

- 1. gün · Helper ve plan
- S1-S3 · LAB-18-01..06 · yaklaşık 5 sa 40 dk
- 2. gün · Agent-based kurulum
- S4-S10 · LAB-18-07, 08, 14 · yaklaşık 6 sa
- 3. gün · Doğrulama ve teşhis
- S11-S12 · LAB-18-11, 12, 13 · yaklaşık 5 sa 30 dk
- Tek RHEL 10 makine yeter; kurulum yok
- SNO'yu siz kurarsınız; 3 + 2'yi eğitmen canlı yürütür
- Devir kaydı, day 2, bozuk helper challenge

**Ana mesaj:** Süreler eğitmen planındandır; gerçek süreler field-notes ile güncellenir.

::: notes
Süre: 2 dk.
Üç günlük model. Birinci gün helper: her öğrenci kendi RHEL 10 makinesinde DNS, zaman, dosya sunumu ve yük dengeleyiciyi kurar; kurulum yoktur, pull secret gerekmez. İkinci gün Agent-based kurulum: öğrenciler kendi tek node'lu cluster'larını kurar, eğitmen çok node'lu kurulumu canlı yürütür. Üçüncü gün doğrulama, ikinci gün işlemleri ve teşhis.
Slayt bölümleri S1'den S12'ye numaralı; her bölüm bir lab slaytıyla biter. Uzun kurulum beklemeleri sırasında anlatılacak bölümler (S5, S6, S8, S9, S10) önceden planlı.
Hazırlık hatırlatması: ikinci gün için herkesin pull secret'ı, ENV-04 VM'i ve SSH anahtarı hazır olmalı. OpenShift Local birinci günün sonunda durdurulmuş olmalı; HAProxy portlarını tutar.
Soru: Pull secret'ı ve VM'i yarına hazır olmayan var mı?
:::

## 5. Kursun bare metal referans mimarisi
<!-- type: diagram -->

- oc / tarayıcı
(dış istemci)
- helper · RHEL 10 · 192.168.100.10
- DNS :53
- NTP :123
- httpd :8080
- HAProxy 6443 22623 80 443
- internet
quay.io · registry.redhat.io
- tek L2 makine ağı · 192.168.100.0/24 · ağ geçidi 192.168.100.1
- master0 · .11
rendezvous host
- master1 · .12
- master2 · .13
- worker0 · .21
- worker1 · .22
- kurulum sırasında herkes → master0 :8090
- BMC ağı (isteğe bağlı): uzaktan güç · konsol · sanal medya

**Ana mesaj:** Kurulum, bu planın doğru ve eksiksiz yazılmasıyla başlar; installer bunların hiçbirini bilmez.

::: notes
Süre: 8 dk.
Bulutta 'üç control plane, iki worker' demek yeterlidir. Veri merkezinde her makinenin bir rafı, bir kablosu, bir MAC adresi ve bir IP'si vardır; installer bunları bilmez.
Yukarıdan aşağı okuyun. Helper makine 192.168.100.10: DNS, NTP, httpd 8080 ve HAProxy dört portla. httpd neden 80'de değil? HAProxy 80 ve 443'ü Ingress için tutuyor. Altta tek bir L2 makine ağı, 192.168.100.0/24. Üç control plane .11-.13; master0 aynı zamanda rendezvous host. İki worker .21-.22. Kurulum sırasında bütün host'lar master0'a 8090'dan bağlanır, bunu S5'te açacağız. BMC ağı isteğe bağlı: uzaktan güç, konsol ve sanal medya için.
Node'lar internete çıkar ve imajları quay.io ile registry.redhat.io'dan çeker; çıkamıyorsa kurulum bağlantısızdır, S12'de.
Bütün örnek değerler tek dosyadan gelir: labs/files/common/cluster.env.example. Kendi planınız cluster.env adıyla repodan dışarıda kalır.
Soru: Bu şemada tek arıza noktası hangi kutu? Üretimde ne yapardınız?
:::

## 6. Rol başına resmî asgari kaynaklar
<!-- type: table -->

*Bare metal'de 1 CPU, SMT kapalıyken bir fiziksel çekirdektir.*

- Rol
- CPU
- RAM
- Disk
- IOPS
- Control plane
- 16 GB
- 100 GB
- Compute (worker)
- 8 GB
- Bootstrap (yalnızca UPI)
- Agent-based önerisi, her node
- 8 vCPU
- 120 GB
- —
- etcd diski
- p99 fsync
- < 10 ms
- SSD / NVMe
- HDD yok
- Bare metal'de 1 CPU = 1 çekirdek (SMT kapalı)
- Control plane'de dönen disk (HDD) kullanılmaz
- etcd p99 fsync gecikmesi 10 ms altında

**Ana mesaj:** SNO 4 vCPU ile kurulur ama belge iş yüklerine "çok az pay" kaldığını söyler.

::: notes
Süre: 6 dk.
Resmî asgari kaynak tablosu iki dalda, yani 4.22 ve 5.0'da aynı. Control plane 4 CPU, 16 GB, 100 GB; compute 2 CPU, 8 GB, 100 GB; bootstrap yalnızca UPI'de, control plane ile aynı boyutta. Disk için 300 IOPS.
Agent-based belgesi daha yüksek bir öneri verir: her node için 8 vCPU, 16 GB, 120 GB. SNO 4 vCPU ile de kurulabilir ama belge bunu iş yükü için çok az pay bırakan bir değer olarak niteler.
En kritik satır sonuncusu: etcd diskinin 99. yüzdelik fsync gecikmesi 10 ms'nin altında olmalı; control plane'de dönen disk kullanılmaz. Kurulumun yavaşlığı ve etcd uyarılarının ilk nedeni genelde disktir.
SMT notu: SMT açıkken iş parçacığı × çekirdek × soket hesabı yapılır; LAB-18-01'de hesaplıyoruz.
Soru: Elinizde 2 × 960 GB SSD RAID 1 ve dört NVMe veri diski olan bir sunucu var. Hangi disk kök disk olmalı ve bunu nasıl kalıcı yazarsınız?
:::

## 7. İki topoloji, iki toplam: HA 3 + 2 ve compact
<!-- type: stats -->

- 16 vCPU
- HA 3 + 2 asgari
- 64 GB RAM · 500 GB disk. Agent-based önerisiyle 40 vCPU, 80 GB, 600 GB.
- 12 vCPU
- Compact 3 asgari
- 48 GB RAM · 300 GB disk. Agent-based önerisiyle 24 vCPU, 48 GB, 360 GB.
- 2 vCPU
- Helper · kurs tahmini
- 4 GB RAM · 50 GB disk. Helper için resmî asgari yoktur.
- CPU mimari düzeyi çelişkisi çözülmedi: x86-64-v3 doğrulayın; VM'de host-passthrough
- Hesap ENV-08 Faz A.2 ile aynıdır; helper toplama dahil değildir

**Ana mesaj:** Asgariyi değil, Agent-based önerisini baz alın; asgarinin altındaki node doğrulamada reddedilebilir.

::: notes
Süre: 5 dk.
Üç sayı kutusu. Beş makineli HA topolojisi için asgari toplam 16 vCPU, 64 GB RAM ve 500 GB disk; Agent-based önerisiyle bu 40 vCPU, 80 GB ve 600 GB'a çıkar. Üç makineli compact için 12 vCPU, 48 GB, 300 GB; önerilenle 24 vCPU, 48 GB, 360 GB. Helper ayrı: kursun tahmini 2 vCPU, 4 GB, 50 GB; bunun resmî bir asgarisi yok, tahmin olduğunu söyleyin.
Alttaki uyarı: 5.0 belgesi bir yerde x86-64-v2, aynı daldaki başka bir modül x86-64-v3 diyor; çelişki çözülmedi. Sunucularınızın v3'ü desteklediğinden emin olun, sanal makinede host-passthrough kullanın.
Compact'ta control plane iş yükü de taşıdığı için asgariden fazlası önerilir; S8'de topolojiyi ayrıntılandıracağız.
Soru: Müşterinin elinde yalnızca üç sunucu var. Asgari mi, önerilen mi hesapla gidersiniz? Neden?
:::

## 8. Envanterde olmazsa olmaz altı bilgi
<!-- type: diagram -->

*Agent ISO'su bir makineyi agent-config.yaml kaydıyla MAC adresi üzerinden eşleştirir.*

- Rol, ad, IP
- master0 · .11 gibi; PTR ile tutarlı
- MAC adresi ve NIC adı
- Eşleştirme anahtarı; RHCOS'taki ad ayrı
- Kök diskin kalıcı tanımı
- by-path, seri no veya WWN; /dev/sda değil
- CPU mimari düzeyi
- x86-64-v3 desteği doğrulanır
- BMC adresi
- Varsa: uzaktan güç, konsol, sanal medya
- Önyükleme sırası
- Önce disk, sonra ISO; yanlış sıra döngü yapar
- Örnek: master0 · 52:54:00:00:64:11 · enp1s0 · /dev/vda (sanal makine); fiziksel sunucuda /dev/disk/by-path/…

**Ana mesaj:** Eksik envanter, kurulum günü rafın başında çözülmeye çalışılır: LAB-18-01 bunu önceden yapar.

::: notes
Süre: 6 dk.
Her sunucu için altı bilgi. Rol, ad ve IP. MAC adresi: ISO bir makineyi agent-config.yaml'daki kaydıyla MAC üzerinden eşleştirir, ad üzerinden değil; arayüz adı RHCOS'ta farklı çıkabilir. Kök diskin kalıcı tanımı: fiziksel sunucuda /dev/sda gibi adlar açılıştan açılışa değişebilir; yanlış disk seçimi veri diskini siler. CPU mimari düzeyi. BMC adresi, varsa. Önyükleme sırası: önce disk, sonra ISO.
Alttaki örnek kutu sanal makine değerleri; fiziksel sunucuda by-path kullanın. MAC ve NIC adını öğrenme yöntemleri ENV-08 Faz A.3 ve A.6'da.
Hemen ardından LAB-18-01: grup çalışması, iki üç kişi. Adım 4'teki ağ çakışma betiğini herkes çalıştırsın; 10.88.0.0/16 Podman ağıyla çakışma dahil.
Soru: Bir sunucunun MAC adresini yanlış yazarsanız ISO ne yapar, hata nerede görünür?
:::

## 9. LAB-18-01 — Kurulum Planı: Envanter, IP/DNS ve Port Matrisi
<!-- type: lab -->

- LAB-18-01
- Kurulum Planı: Envanter, IP/DNS ve Port Matrisi
- Süre
- 45 dk
- Ortam
- Kâğıt veya herhangi bir Linux
- Yetki
- Yok
- Tür
- Rehberli, grup çalışması
- Bu labda
- Topoloji ve ağ varyantı (V1 / V2) seçimi
- Kaynak hesabı ve düğüm envanteri
- Ağ blokları ve çakışma testi betiği
- DNS kayıt listesi ve port matrisi
- Planı cluster.env dosyasına yazın
- Başarı ölçütü: Plan çalışma sayfası dolu; ağ blokları çakışmıyor; port matrisi ve cluster.env hazır.

**Ana mesaj:** Plan çalışma sayfası dolu; ağ blokları çakışmıyor; port matrisi ve cluster.env hazır.

::: notes
Süre: 45 dk lab.
Lab dosyası: labs/LAB-18-01-installation-plan-worksheet.md. Gruplar 2-3 kişi. Herkes Adım 4'teki ağ çakışma betiğini çalıştırsın. Challenge'ı ödeve bırakın.
Eğitmen notu: cluster.env dosyası .gitignore ile repodan dışarıda kalır; öğrencilere gerçek IP ve alan adı yazmamalarını hatırlatın, labda örnek değerler yeterli.
Soru: Planınızdaki hangi sayı sonradan değiştirilemez? (İpucu: cluster adı ve temel alan.)
:::

## 10. Helper: dört servis, bir makine
<!-- type: diagram -->

*Installer bare metal'de altyapı kurmaz; adlar, zaman ve dosyalar helper'dan gelir.*

- helper · RHEL 10 · 192.168.100.10
- DNS
- bind / named
- 53 UDP+TCP
- api, api-int, *.apps, node A + PTR
- LAB-18-02
- NTP
- chrony / chronyd
- 123 UDP
- Node'ların ortak zaman kaynağı
- LAB-18-03
- HTTP
- httpd
- 8080 TCP
- Ignition, PXE dosyaları, BMC ISO
- Yük dengeleyici
- haproxy
- 6443 · 22623
80 · 443
- API ve Ingress (V2)
- LAB-18-04
- DHCP / PXE
- dnsmasq · isteğe bağlı
- 67 UDP · 69 UDP
- Adres rezervasyonu, ağdan açılış
- LAB-18-05
- httpd 80'de değil 8080'de: HAProxy 80 ve 443'ü Ingress için tutar; bu yüzden mod_ssl de kurulmaz.

**Ana mesaj:** Port bağlantısı yoksa kurulum yoktur: bu tablo güvenlik duvarı kurallarının girdisidir.

::: notes
Süre: 5 dk.
Installer bare metal'de altyapı kurmaz; ama node'ların ilk açılıştan itibaren adlara, zamana ve bazen dosyalara ihtiyacı var. Bunları helper verir: tek bir RHEL 10 makinesi.
Beş kart soldan sağa: DNS bind ile 53; NTP chrony ile 123 UDP; httpd 8080'de Ignition, PXE dosyaları ve BMC sanal medyası için ISO sunar; HAProxy dört portla API ve Ingress dengeler; dnsmasq isteğe bağlı DHCP ve PXE içindir. Her kartın altında lab kimliği var.
httpd neden 8080? Aynı helper'da HAProxy 80 ve 443'ü Ingress için tutuyor. Aynı nedenle mod_ssl kurulmaz; onun ssl.conf dosyası 443'ü dinler.
Soru: Bu beş servisten hangisi çökerse kurulum hiç başlamaz, hangisi çökerse ancak ilerleyen aşamada fark edilir?
:::

## 11. Port matrisi: kim kime hangi portla ulaşır?
<!-- type: table -->

- Port
- Kimden → kime
- Ne için
- Dışarı açılır mı?
- 53 UDP+TCP
- node → helper
- DNS sorguları
- Hayır, yalnız makine ağı
- 123 UDP
- Zaman eşzamanlama
- Hayır
- Ignition, PXE dosyaları
- istemci, node → helper → CP
- Kubernetes API
- Evet (api)
- node → helper → CP
- Machine config server
- Asla; yalnız iç
- istemci, node → helper → router
- Ingress: Console, Route'lar
- Evet (*.apps)
- host → master0
- Assisted Service (kurulumda)
- Hayır; kurulum bitince kapanır

**Ana mesaj:** 22623 hiçbir zaman dışarı açılmaz; 8090 yük dengeleyiciden geçmez.

::: notes
Süre: 3 dk.
Sekiz satır, dört sütun. Node'lardan helper'a: DNS 53, zaman 123, dosya sunumu 8080. İstemciler ve node'lar helper üzerinden API'ye 6443, Ingress'e 443 ve 80 ile gider; HAProxy bunları control plane ve router node'larına iletir. 22623 machine config server'dır: node'lar Ignition'larının asıl içeriğini api-int üzerinden buradan alır; yalnız iç ağdan, dışarı asla.
8090 farklı: Agent-based kurulumda bütün host'lardan rendezvous host'a, yani master0'a. Bu trafik yük dengeleyiciden geçmez; kurulum bitince port kapanır.
Bu tablo helper'daki firewalld kurallarının ve LAB-18-01 port matrisi adımının girdisi. UPI'de bootstrap da 6443 ve 22623 havuzlarında yer alır.
Soru: Güvenlik ekibi 22623'ü de internete açmak istiyor, neden hayır dersiniz?
:::

## 12. DNS kayıt düzeni: üç ad, node kayıtları
<!-- type: table -->

- Kayıt
- Tür
- Hedef (V2)
- Kim çözer
- api.ocp.lab.example.com
- A + PTR
- 192.168.100.10 · HAProxy
- İstemciler ve node'lar
- api-int.ocp.lab.example.com
- Bütün node'lar
- *.apps.ocp.lab.example.com
- A · joker
- master0..2.ocp.lab.example.com
- Node'lar
- worker0..1.ocp.lab.example.com
- bootstrap.ocp.lab.example.com
- .19 · yalnız UPI
- Kurulum süresince
- api  dış istemci + node'lar · 6443
- api-int  yalnız node'lar · 6443 + 22623
- *.apps  Route'lar · 443 + 80

**Ana mesaj:** Cluster adı ve temel alan birinci gün kararıdır; kurulumdan sonra değişmez.

::: notes
Süre: 5 dk.
Üç ad bütün kurulumun omurgası: api, api-int ve joker apps. V2'de, yani kursun ana yolunda üçü de HAProxy adresine, 192.168.100.10'a çözülür. Node'lar için A ve PTR; bootstrap kaydı yalnız UPI'de ve kurulum süresince.
api ile api-int farkı: api dış istemciler için; api-int node'ların iç trafiği için ve 22623'ü de taşır. Joker kayıt apps altındaki her adı çözer; her Route bu alanda bir ad alır. Joker kayıt için PTR gerekmez.
Cluster adı ocp ve temel alan lab.example.com install-config'te yazılır; ikisinden bütün adlar türer ve kurulumdan sonra değiştirilemez.
Örnek BIND dosyaları labs/files/lab-18-02 altında: named.conf, forward.zone, reverse.zone; tek dosyalık alternatif dnsmasq. İkisinden yalnızca biri çalışır, çünkü ikisi de 53'ü ister.
Soru: apps için neden tek bir joker kayıt, her uygulama için ayrı kayıt değil?
:::

## 13. DNS için üç kural: PTR, worker adları, SRV
<!-- type: cards -->

- PTR süs değildir
- DHCP host adı vermiyorsa RHCOS adını ters DNS'ten alır; CSR'lar bu adla üretilir. Yanlış PTR: localhost ya da başka node'un adı.
- API worker adlarını çözer
- Çözemezse oc logs ve oc exec gibi API üzerinden node'a giden çağrılar başarısız olur.
- etcd için SRV gerekmez
- 4.4'ten beri gerekmiyor. Eski blog yazılarında görürseniz atlayın.

**Ana mesaj:** Yanlış PTR ile açılan node, CSR'ların tutmamasına yol açar; LAB-18-13 bunu üretir.

::: notes
Süre: 3 dk.
Üç kural, üçünü de ezberleyin. Bir: PTR kayıtları süs değil. Belgeye göre RHCOS host adını DHCP vermiyorsa ters DNS'ten alır ve sertifika imzalama istekleri bu adlarla üretilir. Yanlış PTR node'un localhost ya da başka bir node'un adıyla açılmasına yol açar. Agent-based'de agent-config.yaml'daki hostname alanı DHCP'yi ve ters DNS'i geçersiz kılar.
İki: API sunucusu worker adlarını çözebilmeli; yoksa oc logs ve oc exec başarısız olur. Üç: etcd için SRV kaydı gerekmez; 4.4'ten beri böyle, eski yazılarda görürseniz atlayın.
LAB-18-13'te yanlış PTR kartıyla bunu kasten üreteceğiz.
Soru: Bir node localhost adıyla açıldı. İlk bakacağınız yer neresi?
:::

## 14. Zaman, güvenlik duvarı ve SELinux: üç ayar, kapatmak yok
<!-- type: stack -->

- Zaman (chrony)
- allow 192.168.100.0/24; üst kaynak yoksa local stratum 10; node'lara additionalNTPSources
- Güvenlik duvarı
- firewall-cmd --permanent ile açılır, --reload ile etkinleşir
- SELinux enforcing
- haproxy_connect_any=1 · httpd için restorecon; kapatmak çözüm değil
- Dikkat
- Bağlantısızda
- Genel NTP havuzu yok: yerel NTP zorunlu.
- Bölge tuzağı
- Makine ağını bölgeye kaynak yapmak tüm trafiği o bölgeye taşır.
- Teşhis ipucu
- "SELinux'u kapatınca çalıştı" bir çözüm değil, ipucudur.

**Ana mesaj:** SELinux enforcing kalır: ausearch ile okuyun, boolean ve bağlamla çözün.

::: notes
Süre: 4 dk.
Üç ayar. Zaman: helper bir üst kaynağa eşzamanlanır ve makine ağına zaman sunar; üst kaynak yoksa local stratum 10 satırı sayesinde sunmaya devam eder. Node'lara bu kaynak agent-config'teki additionalNTPSources ile verilir. Bağlantısız sahada yerel NTP zorunlu, çünkü OpenShift varsayılan olarak genel havuzu kullanır.
Güvenlik duvarı: portlar --permanent ile açılır, --reload ile etkinleşir. Makine ağını başka bir bölgeye kaynak olarak bağlamayın: kaynak bağlaması arayüz bağlamasından önce gelir, node'ların bütün trafiği o bölgeye geçer ve DNS, NTP, HTTP kesilir; bu VM provasında gözlendi.
SELinux enforcing kalır. HAProxy için belgelenmiş ayar setsebool -P haproxy_connect_any=1; httpd için dosya bağlamları restorecon ile. 'SELinux'u kapatınca çalıştı' bir çözüm değil, bir teşhis ipucudur.
Soru: Bir dosyayı mv ile httpd dizinine taşıdınız ve 403 aldınız. Neden, ne yaparsınız?
:::

## 15. LAB-18-02 — Helper: DNS (BIND)
<!-- type: lab -->

- LAB-18-02
- Helper: DNS (BIND)
- Süre
- 60 dk
- Ortam
- RHEL 10 helper (crc-host)
- Yetki
- sudo
- Tür
- Rehberli
- Bu labda
- Helper adresi ve 53. port boş mu
- Paketleri kurun, yapılandırmayı yerleştirin
- named-checkzone ve SELinux bağlamları
- dig ile A, PTR ve joker kaydı tek tek doğrulayın
- Kayıt ekleme alıştırması: seri numarasını artırın
- Başarı ölçütü: verify-dns.sh hatasız; helper kendi DNS'ini kullanıyor; dış adlar çözülüyor.

**Ana mesaj:** verify-dns.sh hatasız; helper kendi DNS'ini kullanıyor; dış adlar çözülüyor.

::: notes
Süre: 60 dk lab.
Lab dosyası: labs/LAB-18-02-helper-dns-bind.md. En uzun helper labı. Her öğrenci kendi RHEL 10 makinesinde çalışır; paylaşımlı makinede yapılmaz, 53 numaralı port çakışır.
Atlanamaz: named-checkzone ve seri numarası alışkanlığı. crc-host'ta üst çözücü VM'in kendi çözücüsüdür; LAB'daki tek sed bu farkı ele alır. dnsmasq ile named aynı anda çalışmaz.
Soru: Seri numarasını artırmayı unutursanız dig ne gösterir?
:::

## 16. LAB-18-03 — Helper: NTP, HTTP, firewalld ve SELinux
<!-- type: lab -->

- LAB-18-03
- Helper: NTP, HTTP, firewalld ve SELinux
- Süre
- 40 dk
- Ortam
- RHEL 10 helper (crc-host)
- Yetki
- sudo
- Tür
- Rehberli
- Bu labda
- chronyd: makine ağına zaman sunun
- httpd 8080: dosya sunumu ve 403 deneyi
- restorecon ile SELinux bağlamını düzeltin
- firewalld: node'ların helper'a erişimi
- haproxy_connect_any boole değeri; betikle doğrulama
- Başarı ölçütü: verify-ntp.sh ve httpd erişimi geçti; SELinux enforcing; hiçbir servis kapatılmadı.

**Ana mesaj:** verify-ntp.sh ve httpd erişimi geçti; SELinux enforcing; hiçbir servis kapatılmadı.

::: notes
Süre: 40 dk lab.
Lab dosyası: labs/LAB-18-03-helper-ntp-http-firewalld-selinux.md. Atlanamaz: SELinux bağlamı (restorecon) ve 'SELinux kapatılmaz' kuralı. Adım 3'teki mv ile gelen 403 deneyi öğretici; herkes görsün.
crc-host'ta libvirt bölgesinde en düşük öncelikli bir reject kuralı var; betikler servisleri tek tek denetler. Güvenlik duvarının gerçek testi LAB-18-05 ve 07'de yapılır, çünkü helper ile istemci aynı makinede.
Soru: Hangi komut SELinux reddini okur? (ausearch -m avc -ts recent)
:::

## 17. Demo A · helper doğrulama turu
<!-- type: diagram -->

- bash · helper · komutlar (çıktı sınıfta canlı gösterilir)
- dig +short api.ocp.lab.example.com
- dig +short anything.apps.ocp.lab.example.com
- dig +short -x 192.168.100.11
- sudo ss -ltnup | grep -E ":(53|123|8080)"
- chronyc sources
- chronyc clients
- verify-dns.sh · verify-ntp.sh
- A / PTR / joker
- Üç sorgu, aynı adres
- Dinleyiciler
- ss ile 53, 123, 8080
- Zaman
- chronyc kaynak ve istemci
- Çıktılar sınıfta eğitmenin helper'ından canlı gösterilir; slaytta örnek çıktı yoktur.

**Ana mesaj:** Beklenen: üç ad helper adresine çözülür; dinleyiciler açık; chrony kaynak gösterir.

::: notes
Süre: 10 dk.
Demo A'nın ilk yarısı; ikinci yarı HAProxy istatistik sayfası, S3'ten sonra. Eğitmenin RHEL 10 helper'ı, LAB-18-02 ve 03 uygulanmış olsun.
Bir: dig ile api, rastgele bir apps adı ve ters sorgu; üçü de aynı adrese ve doğru ada çözülmeli. İki: ss ile 53, 123 ve 8080 dinleyicileri. Üç: chronyc sources ve clients. Dört: verify-dns.sh ile verify-ntp.sh; çıkış kodu 0.
Ekrana çıktıyı gerçek helper'dan alın; slaytta uydurma çıktı yok. Sınıfa şunu söyleyin: bu üç komut kurulum günü sabahı da çalıştırdığınız ilk üç komut.
Soru: dig api adresini verdi ama dig -x farklı bir ad döndü. Hangi dosyaya bakarsınız?
:::

## 18. İki yol: cluster içi VIP veya kullanıcı yönetimli yük dengeleyici
<!-- type: diagram -->

- V1 · platform: baremetal + VIP
- V2 · platform: none + HAProxy (kursun ana yolu)
- API VIP · Ingress VIP
- keepalived sağlıklı node'a taşır
- master0
- master1
- master2
- install-config · platform.baremetal.apiVIPs, ingressVIPs
- DNS · api, api-int → API VIP; *.apps → Ingress VIP
- Şart · VIP'ler machineNetwork içinde, aynı L2, boş adres
- Tek arıza noktası yok
- helper · HAProxy · 192.168.100.10
- install-config · platform: none (veya baremetal + UserManaged)
- DNS · üçü de HAProxy adresine çözülür
- Şart · Node'lar helper'a ulaşabilmeli
- Helper tek arıza noktasıdır (lab için kabul)

**Ana mesaj:** Kurs ana yol olarak V2'yi öğretir; üretimde V1 daha az parça demektir.

::: notes
Süre: 7 dk.
Üç control plane'in her birinde bir API sunucusu çalışır; istemci hangisine bağlanacak? Biri kapanırsa ne olacak? İki cevap var.
Solda V1: platform baremetal. Cluster apiVIPs ve ingressVIPs adreslerini kendi içinde keepalived ile sağlıklı bir node'a taşır. DNS'te api ve api-int API VIP'ine, apps Ingress VIP'ine çözülür. Şart: VIP'ler machineNetwork içinde, node'larla aynı L2'de ve boş adres olmalı. Tek arıza noktası yok. Tekil apiVIP ve ingressVIP alanları 4.21'den beri kullanımdan kaldırıldı; çoğul biçimi kullanın.
Sağda V2, kursun ana yolu: platform none, helper'daki HAProxy. Üç ad de HAProxy adresine çözülür. Neden ana yol? Helper'ı gerçekten kullanır, UPI ile aynı mantıktır, her ortamda prova edilebilir. Bedeli: helper tek arıza noktası; üretimde yedekli yük dengeleyici ya da V1.
SNO'da platform none ile yük dengeleyici gerekmez: üç ad da node'un adresine çözülür.
Soru: Anadolu Lojistik örneğinde DNS ekibi iki günde kayıt ekliyor ve tek arıza noktası istenmiyor: hangisini seçersiniz? (Model yanıt kapanışta.)
:::

## 19. Yük dengeleyici havuzları ve resmî gereksinimler
<!-- type: table -->

*Yalnızca katman 4: ham TCP; TLS açılmaz.*

- Havuz
- Port
- Hedef
- Sağlık kontrolü
- Kalıcılık
- API
- control plane
- GET /readyz
- Yok
- Machine config
- control plane · yalnız iç
- TCP
- Ingress
- router node'ları (compact: CP)
- Önerilir
- Rendezvous
- LB'den geçmez
- —
- mode tcp
- balance roundrobin · source
- option httpchk GET /readyz
- inter 10s fall 3 rise 2
- Kursun haproxy.cfg dosyasındaki ilgili satırlar

**Ana mesaj:** API sunucusu /readyz'i kapattıktan sonra en geç 30 saniyede havuzdan çıkmalı.

::: notes
Süre: 6 dk.
Resmî gereksinimler iki dalda aynı. Yalnızca katman 4: ham TCP, SSL passthrough; TLS'i yük dengeleyici açmaz, sertifika arka uçtaki API sunucusunun veya router'ın.
API: 6443 hem iç hem dış, control plane'e, sağlık kontrolü /readyz; 22623 yalnız iç, control plane'e. Durumsuz algoritma; API'de oturum kalıcılığı yapılandırılmaz. API sunucusu /readyz'i kapattıktan sonra en geç 30 saniyede havuzdan çıkarılmalı; belge 5 veya 10 saniyede bir yoklama, 2 başarıda sağlıklı, 3 başarısızlıkta sağlıksız değerlerini iyi denenmiş diye verir. Ingress: 443 ve 80, router Pod'ları çalıştıran node'lara; varsayılan worker, compact'ta control plane. Kalıcılık Ingress'te önerilir. Son satır: 8090 yük dengeleyiciden geçmez.
Kursun haproxy.cfg dosyası mode tcp, API'de roundrobin, Ingress'te source, option httpchk ile GET /readyz ve inter 10s fall 3 rise 2 kullanır; ayrıca yalnızca helper'dan erişilen bir istatistik sayfası (127.0.0.1:9000) ekler.
Soru: API'de oturum kalıcılığı neden yok, Ingress'te neden önerilir?
:::

## 20. Dinliyor ≠ sağlıklı: arka ucun DOWN'dan UP'a geçişi
<!-- type: diagram -->

- Kurulumdan önce
- HAProxy
:6443
- master0
- DOWN
- master1
- master2
- henüz node yok
- Sahte arka uç açıkken
- worker0 (sahte)
- UP
- ağ ad alanında worker0

**Ana mesaj:** HAProxy portu dinliyor diye arka uç sağlıklı değildir; LAB-18-04 geçişi gözünüzle gösterir.

::: notes
Süre: 4 dk.
Kurulumdan önce bütün arka uçlar DOWN görünür; bu hata değil, henüz node yok. HAProxy'nin portu dinlediğini ss ile görmek ve bağlantıyı kabul ettiğini görmek, arka ucun sağlıklı olduğunu kanıtlamaz.
LAB-18-04 bunu somutlaştırır: helper üzerinde ayrı bir ağ ad alanında sahte bir arka uç çalıştırıp bir sunucunun DOWN'dan UP'a geçişini istatistik sayfasında izlersiniz, sonra arka ucu düşürüp tekrar DOWN'ı görürsünüz. İstatistik sayfası yalnızca helper'dan açılır; tarayıcıda görmek için ssh -L 9000:127.0.0.1:9000 tüneli.
Kural: HAProxy yapılandırmasını haproxy -c ile denetleyin ve CONFIG-OK satırını görmeden reload yapmayın.
Soru: HAProxy açık, port dinliyor, ama oc login zaman aşımına uğruyor. Hangi üç şeye bakarsınız?
:::

## 21. Ön kontrol: kurulumdan önce her bağımlılığı ölç
<!-- type: diagram -->

*scripts/m18 altındaki betikler salt okunurdur; hiçbir şeyi değiştirmez.*

- verify-dns.sh
- api, api-int, rastgele *.apps, node A + PTR, dış ad özyinelemesi
- verify-lb.sh
- 6443 · 22623 · 443 · 80; --local ile servis ve SELinux; --readyz kurulum sonrası
- verify-ntp.sh
- Sunucudan zaman farkı; saati değiştirmez
- preflight-baremetal.sh
- Hepsi artı HTTP, Ignition, kurulum dizini statik kontrolü, boş IP
- çıkış kodu · hata yok (uyarı olabilir)
- çıkış kodu · en az bir kontrol başarısız
- çıkış kodu · kullanım hatası

**Ana mesaj:** Sıfır hata vermeden ISO üretilmez: preflight bir alışkanlıktır.

::: notes
Süre: 3 dk.
Kurulum ortasında saatlerce beklemekten, başlamadan önce her bağımlılığı ölçmek iyidir. Dört betik: verify-dns.sh adları ve kayıtları; verify-lb.sh portları ve, --local ile, HAProxy servisini, yapılandırmayı, SELinux boole değerini, güvenlik duvarını, kurulum sonrası --readyz ile API'yi ve Console'u; verify-ntp.sh zaman farkını, saati değiştirmeden; preflight-baremetal.sh hepsini ve ayrıca HTTP sunucusunu, Ignition dosyalarını, kurulum dizininin statik kontrolünü ve boş IP kontrolünü çalıştırır.
Çıkış kodları: 0 hata yok, uyarı olabilir; 1 en az bir kontrol başarısız; 2 kullanım hatası. LAB-18-06 bu betiği kasıtlı hatalarla çalıştırır.
Uyarı: adres çakışması denetimi ping'e dayanır; ping'e yanıt vermeyen ama IP'yi kullanan cihazlar olabilir. Bu bir ipucudur, kanıt değil.
Soru: Preflight 0 failed dedi ama kurulum yine başarısız oldu. Betik neyi ölçemiyor olabilir?
:::

## 22. LAB-18-04 — Helper: HAProxy ve Sahte Arka Uç
<!-- type: lab -->

- LAB-18-04
- Helper: HAProxy ve Sahte Arka Uç
- Süre
- 50 dk
- Ortam
- RHEL 10 helper; OpenShift Local durdurulmuş
- Yetki
- sudo
- Tür
- Rehberli
- Bu labda
- Portlar boş mu: 6443, 22623, 80, 443
- haproxy.cfg okuyun, haproxy -c ile denetleyin
- İstatistik sayfası (SSH tüneli)
- Ağ ad alanında sahte arka uç: DOWN → UP
- Arka ucu düşürün; betikle doğrulayın
- Başarı ölçütü: verify-lb.sh --local geçti; sahte arka uç UP görüldü, düşürülünce DOWN'a döndü.

**Ana mesaj:** verify-lb.sh --local geçti; sahte arka uç UP görüldü, düşürülünce DOWN'a döndü.

::: notes
Süre: 50 dk lab.
Lab dosyası: labs/LAB-18-04-helper-haproxy-load-balancer.md. Sahte arka uç (ağ ad alanı) adımında takılan olur; ikinci bir eğitmen veya asistan iyi olur. OpenShift Local çalışıyorsa 80, 443 ve 6443'ü tutar: önce crc stop.
Temizlikte sahte arka ucu kaldırın; yoksa LAB-18-06'da 192.168.100.21 ping uyarısı çıkar (ve bu uyarı çakışma denetiminin çalıştığını gösterir).
Soru: Adım 7'de arka ucu düşürünce istatistik sayfasında neyi, ne kadar sürede görürsünüz?
:::

## 23. Demo A · HAProxy istatistik sayfası
<!-- type: diagram -->

- bash · iş istasyonu · SSH tüneli
- ssh -L 9000:127.0.0.1:9000 <helper>
- # tarayıcı:
- http://127.0.0.1:9000/stats
- sudo haproxy -c -f /etc/haproxy/haproxy.cfg
- api · 6443
- DOWN → UP
- machine-config · 22623
- ingress-https · 443
- ingress-http · 80
- Sayfada her havuz ayrı bir blok olarak görünür; kurulumdan önce bütün sunucular DOWN, sahte arka uçla biri UP olur.

**Ana mesaj:** Beklenen: arka uçlar önce DOWN, sahte arka uçla UP; sayfa yalnızca helper'dan açılır.

::: notes
Süre: 10 dk.
Demo A'nın ikinci yarısı. Helper'da SSH tüneli açın, tarayıcıdan istatistik sayfasına bakın. Önce dört havuz: api 6443, machine-config 22623, ingress-https 443, ingress-http 80; hepsi DOWN. Sonra LAB-18-04'teki sahte arka ucu açın ve bir sunucunun UP'a döndüğünü gösterin; ardından arka ucu düşürüp tekrar DOWN. haproxy -c çıkış kodunu gösterin; CONFIG-OK olmadan reload yok.
Slayttaki DOWN → UP etiketleri akışı anlatır; gerçek ekranı sınıfta canlı gösterin.
Soru: Sunucu MAINT (resolution) görünüyor. İlk şüpheliniz ne? (Ad çözülmüyor: helper kendi DNS'ini kullanmıyor.)
:::

## 24. LAB-18-06 — Ön Kontrol: preflight-baremetal.sh
<!-- type: lab -->

- LAB-18-06
- Ön Kontrol: preflight-baremetal.sh
- Süre
- 30 dk
- Ortam
- RHEL 10 helper
- Yetki
- sudo
- Tür
- Rehberli + mini teşhis
- Bu labda
- Betiği tanıyın; temiz rapor alın
- Adres çakışmasını yakalayın
- Hata A: eksik api-int kaydı
- Hata B: SELinux bağlamı ve gizlenen 403
- Kanıtı saklayın (sır içermeyen)
- Başarı ölçütü: Temiz çalıştırmada 0 failed; her kasıtlı hata betik tarafından yakalandı ve geri alındı.

**Ana mesaj:** Temiz çalıştırmada 0 failed; her kasıtlı hata betik tarafından yakalandı ve geri alındı.

::: notes
Süre: 30 dk lab.
Lab dosyası: labs/LAB-18-06-preflight-checks.md. Herkes 0 failed görmeden günü bitirmesin; raporu rubriğe göre teslim alın. Hata A ve B üretim öncesi bir helper'da yapılır; cluster kurulduktan sonra yapmayın.
İsteğe bağlı ikinci LAB-18-05 (dnsmasq, DHCP ve PXE) ödev veya hızlı grup içindir ve yalnızca DHCP'si olmayan izole libvirt ağında yapılır.
Soru: Bir WARN ile bir FAIL arasındaki fark nedir; hangisinde ISO üretmezsiniz?
:::

## 25. İki dosya, iki sorumluluk: cluster ve makineler
<!-- type: diagram -->

- install-config.yaml
- v1 · CLUSTER
ad, temel alan
ağlar, platform
controlPlane / compute replicas
pull secret, SSH anahtarı
- agent-config.yaml
- v1beta1 · HOST'LAR
rendezvousIP
hostname, role, MAC
rootDeviceHints, networkConfig
additionalNTPSources
- openshift-install
agent create image
- agent.x86_64.iso
- auth/ · kubeconfig · kubeadmin parolası
- ISO, kurulum yapılandırmasını, keşif ajanını ve Assisted Service'i taşıyan geçici açılış görüntüsüdür; internete bağımlı olmadan çalışır.

**Ana mesaj:** install-config cluster'ı, agent-config makineleri anlatır; ikisi de tüketilir.

::: notes
Süre: 3 dk.
UPI'de bootstrap makinesini kurar, Ignition'ı HTTP ile sunar, her makinede coreos-installer çalıştırır, CSR'ları elle onaylarsınız. Agent-based Installer bu adımları otomatikleştirir ve yine de internete bağımlı değildir: Assisted Installer'ın avantajlarını bağlantısız ortama taşır.
İki girdi: install-config.yaml cluster'ı anlatır: ad, temel alan, ağlar, platform, makine sayıları, pull secret, SSH anahtarı. agent-config.yaml, apiVersion v1beta1, host'ları anlatır: rendezvousIP, her host'un adı, rolü, MAC adresi, kök diski, statik ağı, ek NTP kaynakları. Belgedeki bazı örnekler hâlâ v1alpha1 gösterir; derste v1beta1.
openshift-install agent create image iki dosyayı okur, doğrular, tüketir ve ISO üretir; aynı dizinde auth/ de oluşur. ISO her makineden açılır; Assisted Service yalnızca birinde, rendezvous host'ta çalışır.
Soru: Hangi bilgi hangi dosyaya girer: SSH anahtarı, MAC adresi, replicas, rendezvousIP?
:::

## 26. Dosyaları yazarken altı kural
<!-- type: diagram -->

- replicas = host sayısı
- controlPlane.replicas etcd üyesi; compute.replicas keşfedilecek worker sayısı
- SNO için platform: none
- Çok node'da baremetal, vsphere veya none; none'da OVNKubernetes
- rendezvousIP bir master'a ait
- hosts sayısı cp + compute toplamını aşamaz; role: master veya worker
- MAC benzersiz ve tanımlı
- Eşleştirme MAC ile yapılır; arayüz adı tutmak zorunda değil
- machineNetwork ≠ 10.88.0.0/16
- Podman köprüsüyle çakışırsa kurulum başarısız olur
- ISO makinesinde nmstatectl
- networkConfig blokları onunla denetlenir: dnf install /usr/bin/nmstatectl

**Ana mesaj:** Kural ihlali, ISO üretiminde değil çoğu zaman keşifte ya da kurulumda patlar: preflight'ı bekletmeyin.

::: notes
Süre: 3 dk.
Altı kural; hepsi resmî belgedendir. Bir: controlPlane.replicas etcd üye sayısıdır ve açacağınız control plane makine sayısına eşit olmalı; compute replicas, installer'ın kurulumu başlatmadan önce keşfetmeyi beklediği worker sayısı, tam o kadar worker'ı ISO ile açarsınız. İki: SNO için platform none zorunlu; none'da networkType OVNKubernetes. Üç: rendezvousIP bir master host'una ait olmalı; hosts listesi cp artı compute toplamını aşamaz. Dört: her arayüzün MAC adresi tanımlı ve benzersiz. Beş: machineNetwork, Podman'ın varsayılan köprü ağı 10.88.0.0/16 ile çakışmamalı. Altı: ISO'yu üreten makinede nmstatectl.
Not: agent-config'teki metadata.name yok sayılır; cluster adı install-config'ten gelir. Kurs dosyaları yine de ikisini aynı yazar.
BMC konusunda bir kesinlik yok: Agent-based platform none BMC istemez; baremetal yolunda isteğe bağlı olduğu kesin ifadeyle doğrulanmalı.
Soru: compute.replicas: 2 yazıp ISO ile yalnızca bir worker açarsanız ne olur?
:::

## 27. Dört komut, bir ISO, iki bekleme
<!-- type: flow -->

- agent create image
- 1 · agent create image
- İki dosyayı okur, doğrular, tüketir; ISO ve auth/ üretir.
- agent create pxe-files
- 2 · agent create pxe-files
- ISO yerine boot-artifacts/: vmlinuz, initrd, rootfs, isteğe bağlı iPXE.
- agent wait-for bootstrap-complete
- 3 · wait-for bootstrap-complete
- Rendezvous host yeniden başlar; control plane ayağa kalkar.
- agent wait-for install-complete
- 4 · wait-for install-complete
- ClusterOperator'lar hazır olana kadar bekler; Console adresini yazar.

**Ana mesaj:** 4.22 ve 5.0'da komutlar ve kurallar aynıdır; sürümü çalıştırdığınız program belirler.

::: notes
Süre: 2 dk.
Dört komut. agent create image ISO üretir. agent create pxe-files, ağdan açılış için boot-artifacts dizinine vmlinuz, initrd ve rootfs üretir. wait-for bootstrap-complete rendezvous host'un yeniden başlayıp control plane'in ayağa kalkmasını bekler. wait-for install-complete bütün ClusterOperator'lar hazır olana kadar bekler ve sonunda Console adresini ile kubeconfig yolunu yazar. Hepsine --dir ile kurulum dizinini verirsiniz.
4.22 ile 5.0 arasındaki fark: komutlar, dosya biçimleri ve kurallar aynı; fark node işletim sistemi, 4.22'de RHCOS 9.8, 5.0'da RHCOS 10.2. Hangi sürümü kuracağınızı hangi openshift-install programını çalıştırdığınız belirler. Aynalarda sürümler 4.22.24 ve 5.0.3.
Soru: Komutlardan hangisi kurulum dizinindeki dosyaları siler?
:::

## 28. Dosyalar tüketilir, ISO sırdır
<!-- type: diagram -->

*agent create image iki girdi dosyasını siler: önce yedek alın; yedek de sırdır.*

- pull secret
- install-config.yaml + yedeği
- agent.x86_64.iso · boot-artifacts/
- auth/kubeconfig · kubeadmin-password
- .openshift_install.log · parola içerir
- *.ign · mirror registry parolası
- ISO'nun kullanım penceresi hedef sürüm için doğrulanmalı: kuruluma başlayacağınız oturumda üretin.
- Destek kaydına kurulum dizinini olduğu gibi eklemeyin: auth/ çıkar, log yalnızca maskeli kopya.

**Ana mesaj:** Hiçbiri repoya, ekran görüntüsüne, sohbete veya evidence/ dizinine girmez.

::: notes
Süre: 2 dk.
Altı kutu, hepsi sır: pull secret; doldurulmuş install-config.yaml ve yedeği; agent ISO'su ve PXE dosyaları, çünkü pull secret ve cluster sertifikalarını taşırlar; auth dizini; .openshift_install.log, çünkü wait-for install-complete kubeadmin parolasını hem terminale hem bu log dosyasına açık metin yazar; Ignition dosyaları ve mirror registry parolası.
İki uyarı. Birincisi: agent create image girdi dosyalarını siler; yedek alın, yedek de pull secret içerir. İkincisi: Ignition sertifikalarının 24 saat kuralı UPI için belgeli; agent ISO'sunun kullanım penceresi hedef sürüm için doğrulanmalı, o yüzden ISO'yu kuruluma başlayacağınız oturumda üretin.
Destek kaydı: kurulum dizinini olduğu gibi eklemeyin; auth dizinini çıkarın ve log'un yalnızca parolası maskelenmiş kopyasını paylaşın; yöntem S12'de.
Soru: Ekran görüntüsü alırken bu altı şeyden hangisi kolayca görünür kalır?
:::

## 29. Demo B · agent dosyalarından ISO'ya
<!-- type: diagram -->

- bash · helper · ~/ocp-install/ocp · örnek akış
- # 1. yer tutucuları doldur (sır ekrana basılmaz)
- # 2. yedek al
- cp install-config.yaml install-config.yaml.bak
- cp agent-config.yaml agent-config.yaml.bak
- # 3. kurulum dizini ön kontrolü
- preflight-baremetal.sh --install-dir .
- # 4. ISO
- openshift-install agent create image --dir .
- # 5. dosyalar tüketildi mi?
- ls
- Yedek
- Girdiler tüketilecek
- Ön kontrol
- Yer tutucular, adlar, rendezvousIP
- ISO + auth/
- Çıktı sır sayılır
- Kanıt
- İki dosyanın yokluğu

**Ana mesaj:** Beklenen: ISO oluşur, auth/ oluşur, iki girdi dosyası tüketilmiş olur; yedek elimizdedir.

::: notes
Süre: 15 dk.
Demo B, helper'da, pull secret yerinde, openshift-install 5.0.3 ile. Yaklaşık 15 dakika; S4'ün 25 dakikalık toplamının içinde.
Adımlar: bir, yer tutucuları doldurun; pull secret ve SSH anahtarını ekrana basmadan. İki, iki dosyanın yedeğini alın. Üç, preflight'ı --install-dir ile çalıştırın; yer tutucu, ad, AgentConfig apiVersion, rendezvousIP, Podman ağı çakışması, dizinin git dışında olması, izinler statik kontrol edilir. Dört, agent create image. Beş, ls: iki girdi dosyasının yok olduğunu, agent.x86_64.iso ve auth dizininin geldiğini gösterin.
Kurulum dizini her zaman repo dışında; chmod 700 dizine, 600 log dosyasına. ISO'yu kuruluma başlayacağınız oturumda üretin.
Bu slaytta çıktı yok: komut akışı gösteriliyor, gerçek ekran sınıfta canlı. Belge çıktılarını uydurmayın.
Soru: ISO oluştu ama install-config.yaml yok. Ya yedek de yoksa ne olur?
:::

## 30. LAB-18-07 — Köprü: Agent-based Installer ile SNO
<!-- type: lab -->

- LAB-18-07
- Köprü: Agent-based Installer ile SNO
- Süre
- 120 dk (bekleme ~60, tahmin)
- Ortam
- ENV-04 (GCP VM) · deneysel
- Yetki
- sudo + cluster-admin
- Tür
- Rehberli
- Bu labda
- İki dosyayı satır satır okuyun
- Kurulum dizini, sırlar, yedek ve ön kontrol
- ISO üretin; sanal makineyi açın
- Kurulumu içeriden izleyin (TUI, journalctl)
- install-complete; doğrulama; beş node'a köprü
- Başarı ölçütü: oc get nodes tek Ready; clusterversion Available; ISO ve log sır olarak saklanmadı.

**Ana mesaj:** oc get nodes tek Ready; clusterversion Available; ISO ve log sır olarak saklanmadı.

::: notes
Süre: 120 dk lab.
Lab dosyası: labs/LAB-18-07-agent-based-sno-bridge.md. Öğrenci başına bir ENV-04 VM'i ve kendi pull secret'ı. Adım 2'den sonrası pull secret ister; kendi yönettiğiniz cluster için OpenShift aboneliği ya da 60 günlük değerlendirme gerekir, süre etkinleştirmeyle başlar.
ENV-04 bulut VM'i içinde iç içe sanallaştırmadır: deneysel, desteklenmiyor. Ücretlidir; açık kaldığı her saat ücretlenir, veri diski de VM durunca ücretlenir. Gün sonunda TERMINATED kontrolü zorunlu. Kota VM'i büyütmeye izin vermezse öğrenci eğitmenin kurulumunu izler.
ISO açıldıktan sonra S5 ve S6'yı anlatın; kurulum yaklaşık 60 dk, ölçülmedi. Yeni kurulan cluster'ı ilk 24 saat kapatmayın.
Soru: Kurulum 40. dakikada bekliyor. Hangi iki terminali açıp neye bakarsınız?
:::

## 31. Ayrı bootstrap yok: iskele master0'da kurulur
<!-- type: diagram -->

- master0 · rendezvous
- master1-2 + worker0-1
- Ortak adım
- Hepsi aynı ISO'dan açılır; ağ MAC ile kurulur
- IP = rendezvousIP: node 0, Assisted Service başlar
- Ajanlar :8090 ile kaydolur, donanımı bildirir
- Gereksinimler doğrulanır: CPU, bellek, disk, ağ, saat
- Beklenen host sayısı tamam: kurulum tetiklenir
- RHCOS bütün disklere yazılır
- Rendezvous dışı node'lar yeniden başlar
- Bootstrap rolünü üstlenir
- En son yeniden başlar; cluster'a katılır · CVO

**Ana mesaj:** Rendezvous host: Assisted Service, bootstrap ve en son yeniden başlayan node.

::: notes
Süre: 8 dk.
M16'da bootstrap'ın geçici iskele olduğunu gördünüz. Agent-based kurulumda ayrı bir bootstrap makinesi yok; iskele control plane host'larından birinde kurulur.
Dokuz adım, üç şerit. Bir: bütün makineler aynı ISO'dan açılır, ağlarını agent-config'teki NMState bloğuna göre MAC eşleşmesiyle kurarlar. İki: IP'si rendezvousIP olan host kendini node 0 ilan eder ve Assisted Service'i başlatır. Üç: her host'un ajanı TCP 8090 üzerinden rendezvous host'a kaydolur, donanımını bildirir. Dört: Assisted Service CPU, bellek, disk, ağ, saat gereksinimlerini doğrular. Beş: beklenen sayıda host, yani controlPlane artı compute replicas, gelince kurulumu tetikler. Altı: bütün disklere RHCOS yazılır. Yedi: rendezvous host dışındaki node'lar yeniden başlar ve kurulumu başlatır. Sekiz: rendezvous host bu sırada bootstrap rolünü üstlenir. Dokuz: diğer control plane'ler ayağa kalkınca o da yeniden başlar ve cluster'a katılır; kurulumun geri kalanı CVO'nun işidir.
Bu slayt iki yönde okunur: UPI'de bootstrap ayrı bir makineydi; burada rolün yeri master0.
Soru: Rendezvous host neden en son yeniden başlar? Önce başlasa ne olur?
:::

## 32. ISO içinde çalışan dört systemd birimi
<!-- type: diagram -->

- ISO içi systemd birimleri (rendezvous host)
- node-zero.service
-   Assisted Service'in çalışacağı node 0'ı belirle
- assisted-service.service
-   Assisted Service container'ı
- agent.service
-   her host'taki keşif ajanı
- start-cluster-installation.service
-   kurulumu tetikler
- TCP 8090
- Bütün host'lardan rendezvous host'a; LB'den geçmez
- ssh core@<rendezvous>
- ISO, SSH anahtarını taşır
- journalctl -u assisted-service -f
- Servisin kaydını izleyin
- İki terminal: biri wait-for bootstrap-complete, diğeri rendezvous host'a SSH.

**Ana mesaj:** Rendezvous host yeniden başlayıp diskten açılınca bu birimler yoktur; sonrası oc ile izlenir.

::: notes
Süre: 4 dk.
Birimlerin adları akışı anlatır. node-zero.service: Assisted Service'in çalışacağı node 0'ı belirle. assisted-service.service: Assisted Service container'ı. agent.service: her host'taki keşif ajanı. start-cluster-installation.service: kurulumu tetikler. Kaynak: openshift/installer deposunda data/data/agent/systemd/units, iki dalda aynı.
Bekleme sırasında iki terminal açın: birinde agent wait-for bootstrap-complete, diğerinde rendezvous host'a ssh core@<rendezvous-ip>; ISO install-config'teki SSH anahtarını taşır. sudo journalctl -u assisted-service -f ile servisin kaydını izleyin. Rendezvous host yeniden başlayıp diskten açıldıktan sonra bu birimler artık yoktur; bundan sonra cluster'ı oc ile izlersiniz.
Bekleme bölümü: SNO kurulumu çalışırken anlatılır.
Soru: Hangi portta takılırsanız host'lar kaydolmaz? Bunu hangi birimin kaydında görürsünüz?
:::

## 33. Kurulum günü: beş faz, iki bekleme
<!-- type: timeline -->

*Süreler tahmindir ve ölçülmedi; field-notes gerçek değerlerle güncellenir.*

- Faz 1
- ISO üret
- agent create image
- Dosyalar tüketilir; ISO ve auth/ oluşur.
- Faz 2
- Aç ve keşfet
- journalctl -u agent
- TUI denetler; host'lar kaydolur.
- Faz 3
- Disk yazımı
- wait-for bootstrap-complete
- RHCOS yazılır; node'lar yeniden başlar.
- Faz 4
- Bootstrap tamam
- oc get nodes
- master0 katılır · ~30-45 dk (tahmin).
- Faz 5
- Install complete
- wait-for install-complete
- CVO Operator'ları açar · ~30-45 dk (tahmin).

**Ana mesaj:** İki bekleme penceresi: S6 ve S8-S10 bu aralıklarda anlatılır.

::: notes
Süre: 5 dk.
Beş faz. Faz 1: ISO üretimi, birkaç dakika; dosyalar tüketilir. Faz 2: makineler ISO'dan açılır; konsolda ajan uygulaması, yani TUI, release image'ın bu host'tan çekilebildiğini denetler; host'lar kaydolur, Assisted Service doğrular. Faz 3: diske yazım ve yeniden başlatmalar; wait-for bootstrap-complete bu fazı izler. Faz 4: bootstrap tamam. Faz 5: CVO ClusterOperator'ları tek tek açar; install-complete.
Süreler: tek node'lu kurulum yaklaşık 60 dk, çok node'da bootstrap-complete yaklaşık 30-45 dk ve install-complete yaklaşık 30-45 dk; hepsi tahmin, ölçülmedi. Sınıfta gerçek süreleri ölçüp field-notes'a yazın.
Bu bekleme pencerelerinde S6 ve sonrasındaki bölümleri anlatırız; bu yüzden bu deste sırasını kurulum çizelgesine göre planlayın.
Soru: Hangi fazda takıldığınızı hangi komutla anlarsınız?
:::

## 34. Ajan konsolu ve tek node'da bootstrap-in-place
<!-- type: compare -->

- Ajan konsol uygulaması (TUI)
- Ne yapar
- ISO açılınca release image'ın çekilebildiğini denetler.
- Denetim geçerse
- Bir süre sonra kendiliğinden kapanır; kurulum sürer.
- Geçmezse
- Nedeni gösterir; NetworkManager ile ağı düzeltebilirsiniz.
- Etkileşirseniz
- Kurulumun sürmesi için elle çıkmanız gerekir.
- SNO · her şey tek makinede
- Tek node
- Hem rendezvous host hem tek control plane.
- Bootstrap-in-place
- Kendi üzerinde bootstrap yapar; akış aynı.
- Yük dengeleyici yok
- platform: none; üç ad node adresine çözülür.
- HA yok
- etcd tek üye; uç konum ve lab için.

**Ana mesaj:** Ağ sorunu algılanırsa TUI siz onaylayana kadar bekler: konsolu izleyin.

::: notes
Süre: 3 dk.
Konsolda ne görürsünüz? ISO açılınca ajan konsol uygulaması çalışır: release image'ın bu host'tan çekilebildiğini denetler. Geçerse bir süre sonra kendiliğinden kapanır ve kurulum sürer; geçmezse hata nedenini gösterir ve NetworkManager arayüzüyle ağ ayarını düzeltmenize izin verir. Belgeye göre TUI ile etkileşime girerseniz, örneğin ağ ekranını açarsanız, kurulumun sürmesi için elle çıkmanız gerekir; ağ sorunu algılarsa kurulum siz onaylayana kadar bekler.
SNO'da her şey tek makinede: tek node hem rendezvous host hem tek control plane; kendi üzerinde bootstrap yapar. Akış aynı, yalnızca diğer node'lar adımı boş. platform none zorunlu ve yük dengeleyici gerekmez.
SNO'nun HA'sı yoktur: etcd tek üyedir.
Soru: Kurulum 20 dakikadır TUI ekranında duruyor. Ne düşünürsünüz?
:::

## 35. Kurulumun ürettiği iki anahtar: kubeconfig ve kubeadmin
<!-- type: diagram -->

- auth/ ve log · parola maskeli
- ls auth/
- kubeadmin-password  kubeconfig
- # wait-for install-complete son satırı:
- user: "kubeadmin"
- password: "••••••••••••"
- # paylaşılacak log maskelenir:
- password: "<REDACTED>"
- auth/kubeconfig
- system:admin kimliği; sertifika tabanlı
- auth/kubeadmin-password
- Geçici kullanıcı; IdP sonrası kaldırılır
- Parola kasası
- Repoya, sohbete, ekran görüntüsüne girmez
- Parola yalnızca bu ekranda maskeli gösterilir; gerçek değer hiçbir slayta, repoya veya kanıt dizinine girmez.

**Ana mesaj:** Parola log dosyasına da yazılır: log da sırdır; paylaşılacaksa maskelenir.

::: notes
Süre: 5 dk.
agent create image (ABI) veya create ignition-configs (UPI) çalıştığında kurulum dizininde auth/kubeconfig, cluster-admin yetkili system:admin kimliği, sertifika tabanlı, ve auth/kubeadmin-password, geçici kubeadmin kullanıcısının parolası, oluşur. İkisi de cluster'ın anahtarı: parola kasasında saklanır; repoya, sohbete, ekran görüntüsüne girmez.
kubeadmin, gerçek bir kimlik sağlayıcısı yapılandırıldıktan sonra kaldırılır, M10 ve M31; oc delete secret kubeadmin -n kube-system. Parola .openshift_install.log dosyasına da yazıldığı için log dosyası da sırdır; --skip-password-print yalnızca create cluster komutunda var, agent wait-for install-complete'te yok.
Slayttaki parola kasıtlı maskeli. Destek paylaşımı için sed -E ile password satırını <REDACTED> yapıp grep -c ile en az bir satırın maskelendiğini doğrulayın; ardından gözle de bakın.
Soru: Kurulum dizinini yedeklediniz; yedeği nereye koyarsınız ve kim açabilir?
:::

## 36. Her node iki sertifika ister: önce istemci, sonra sunucu
<!-- type: diagram -->

- kubelet
(yeni node)
- 1 · istemci CSR · node-bootstrapper
- 2 · sunucu CSR · system:node:<ad>
- oc get csr
Approved, Issued
- API'ye bağlanmak ve API'nin node'a bağlanması için
- Agent-based ve Assisted
- Ajan onaylar; siz sonucu doğrularsınız
- UPI
- Siz onaylarsınız: önce istemci, sonra sunucu; ~1 saat içinde
- İkinci gün node ekleme
- oc adm node-image monitor bekleyenleri gösterir; ters DNS yoksa denetim atlanır

**Ana mesaj:** CSR'lar körü körüne onaylanmaz: istek sahibini ve adı kontrol edin.

::: notes
Süre: 5 dk.
Her node'un kubelet'i iki sertifika ister. Önce istemci sertifikası: API'ye bağlanmak için; istek node-bootstrapper kimliğinden gelir. Sonra sunucu sertifikası: API'nin node'a bağlanması için; istek system:node:<ad> adıyla gelir. oc get csr ile görünür ve onaylanınca imzalanır.
Kim onaylar? Agent-based ve Assisted'de kurulum sırasındaki CSR'ları ajan onaylar; siz yalnızca sonucu doğrularsınız: oc get csr boş veya hepsi Approved, Issued. UPI'de önce bekleyen istemci, sonra sunucu CSR'larını oc adm certificate approve ile siz onaylarsınız; makineler eklendikten sonra bir saat içinde onaylanmazsa işlem yinelenir. İkinci gün node eklemede oc adm node-image monitor bekleyen CSR'ları gösterir; ters DNS kaydı yoksa CSR denetimini atlar, o yüzden PTR yine önemli.
Körü körüne toplu onay yapmayın: istek sahibini ve adı kontrol edin.
Soru: UPI'de neden önce istemci, sonra sunucu CSR'ı? Ters sıra mümkün mü?
:::

## 37. Ignition sertifikalarının 24 saati
<!-- type: timeline -->

*Pratik sonuç: yeni kurduğunuz cluster'ı ilk gün kapatmayın.*

- T+0
- Dosyalar üretilir
- create ignition-configs; sertifikalar 24 saat geçerli.
- 12 saat
- Önerilen sınır
- Belge, 12 saat içinde kullanmayı önerir.
- 16-22 saat
- Sertifika döner
- Yenileme kurulumla çakışırsa kurulum başarısız olabilir.
- 24 saat
- Sertifika dolar
- Eski dosyayla kurulum yapılamaz; yeniden üretin.
- Sonrası
- Kapalı cluster açılırsa
- Kendiliğinden kurtarılır; bekleyen node-bootstrapper CSR'ları elle onaylanır.

**Ana mesaj:** "Dün ürettik, bugün devam edelim" diyen müşteriye cevap: dosyaları yeniden üretin.

::: notes
Süre: 5 dk.
Beş an. T artı sıfır: Ignition dosyaları üretildi; içlerindeki sertifikalar 24 saat geçerli. 12. saat: belgenin önerdiği kullanım sınırı. 16 ile 22. saat: 24 saatlik sertifika yenilenir; bu yenileme kurulumla çakışırsa kurulum başarısız olabilir, bu yüzden 12 saat önerisi. 24. saat: sertifikalar dolar. Sonrası: cluster ilk yenilemeden önce kapatılıp 24 saatten sonra açılırsa sertifikalar kendiliğinden kurtarılır, ama bekleyen node-bootstrapper CSR'larının elle onaylanması gerekir.
Pratik sonuç iki cümle: yeni kurduğunuz cluster'ı ilk gün kapatmayın; dosyaları yarın kullanacaksanız bugün üretmeyin. preflight-baremetal.sh --ignition 12 saatten eski dosya için uyarı verir. Kural UPI için belgeli; agent ISO'su için hedef sürümde doğrulanmalı.
Maliyet bağı: ENV-04 VM'i ücretli; öğrencilerle ilk gün cluster'ı açık bırakmayı konuşun.
Soru: Cuma akşamı yarıda kalan kurulum pazartesi sürdürülebilir mi? Neden?
:::

## 38. Statik ağ: agent-config.yaml içinde NMState
<!-- type: diagram -->

- agent-config.ha.yaml · master0 · kısaltılmış
- hosts:
-   - hostname: master0
-     role: master
-     interfaces:
-       - name: enp1s0
-         macAddress: "52:54:00:00:64:11"
-     rootDeviceHints:
-       deviceName: /dev/vda
-     networkConfig:
-       interfaces:
-         - name: enp1s0
-           ipv4:
-             dhcp: false
-             address:
-               - {ip: 192.168.100.11, prefix-length: 24}
-       dns-resolver: {config: {server: [192.168.100.10]}}
-       routes: 0.0.0.0/0 → 192.168.100.1
- MAC = eşleştirme anahtarı
- Ad değil MAC ile host bulunur
- rootDeviceHints
- VM'de /dev/vda; fiziksel: by-path
- dns-resolver
- Node'un DNS'i helper
- routes
- Varsayılan ağ geçidi, alt ağda

**Ana mesaj:** interfaces tablosu (ad + MAC) networkConfig varsa zorunludur ve eşleşmelidir.

::: notes
Süre: 8 dk.
Sahada DHCP yoksa, ya da kullanılmak istenmiyorsa, her host'un ağı agent-config.yaml içinde tanımlanır. Ekrandaki parça, kursun agent-config.ha.yaml dosyasındaki master0 kaydının kısaltılmışı; ekranda satır satır okuyun.
interfaces tablosu, ad artı MAC, networkConfig varsa zorunlu ve oradaki eşleşmelerle tutmalı; eşleştirme MAC ile yapılır, ad aygıtın gerçek adıyla aynı olmak zorunda değil. dns-resolver node'un kullanacağı DNS: helper'ı gösterir. routes varsayılan ağ geçidini verir; next-hop-address arayüzün alt ağında olmalı. NMState aynı biçimde bağlama, VLAN ve SR-IOV da tanımlayabilir; belgenin ayrı örnekleri var. DHCP kullanılıyorsa networkConfig boş bırakılabilir ama rendezvousIP yine yazılmalı.
Not: ISO'yu üreten makinede nmstatectl gerekir.
Soru: Rotanın next-hop adresi arayüzün alt ağında değilse ne olur, nerede görürsünüz?
:::

## 39. Kök disk seçimi: rootDeviceHints
<!-- type: diagram -->

- Sunucudaki diskler (örnek)
- /dev/sda
- 2 × 960 GB RAID 1 mantıksal birim
- /dev/nvme0n1
- 3,84 TB NVMe veri diski
- /dev/disk/by-path/…
- kalıcı yol: önerilen
- Eşleşme alanları (hepsine uyan ilk disk seçilir)
- deviceName
- serialNumber
- wwn
- hctl
- model *
- vendor *
- minSizeGigabytes
- rotational
- deviceName, serialNumber ve wwn birebir eşleşir; * ile işaretliler alt dize olabilir. WWN satıcı uzantıları desteklenmez.
- ISO ile açılan her makine seçilen diske RHCOS yazar ve o diskteki her şeyi siler.

**Ana mesaj:** Yanlış kök disk seçimi veri diskini siler: kurulum gününden önce iki kez kontrol edin.

::: notes
Süre: 7 dk.
Installer diskleri keşif sırasıyla inceler ve ipuçlarının hepsine uyan ilk diski seçer. Alanlar: deviceName, hctl, model, vendor, serialNumber, minSizeGigabytes, wwn, rotational. deviceName, serialNumber ve wwn birebir eşleşmeli; model ve vendor alt dize olabilir. Belge kalıcı by-path bağlantısını önerir, çünkü fiziksel sunucuda sda, sdb gibi adlar açılıştan açılışa değişebilir.
Soldaki diskler örnek: RAID denetleyicisinin mantıksal birimi ve veri NVMe diskleri karışırsa yanlış diske yazarsınız. Kırmızı kutu: ISO ile açılan her makine seçilen diske RHCOS yazar ve o diskteki her şeyi siler. Fiziksel sahada kök disk ipucunu ve sunucu etiketlerini kurulum gününden önce iki kez kontrol edin.
Anadolu Lojistik senaryosunda bu tam olarak soru: iki SSD RAID 1 ve dört NVMe veri diski; hangisi kök, nasıl yazılır?
Soru: RAID 1 mantıksal birimini deviceName ile mi, serialNumber ile mi seçersiniz?
:::

## 40. BMC: kolaylık mı, zorunluluk mu?
<!-- type: cards -->

- BMC nedir
- İşletim sisteminden bağımsız yönetim kartı: uzaktan güç, konsol, sanal medya. Dell iDRAC, HPE iLO gibi.
- Agent-based, platform none
- BMC istemez; yalnızca ISO'yu uzaktan takmak ve konsolu izlemek için kolaylık. baremetal yolunda isteğe bağlılık doğrulanmalı.
- TNF ve IPI
- İki node + fencing: iki Redfish kimlik bilgisi zorunlu, IPMI reddedilir. IPI sunucuları BMC ile açar.

**Ana mesaj:** BMC parolaları da sırdır; repoya ve kanıt dizinine girmez.

::: notes
Süre: 5 dk.
BMC, sunucunun işletim sisteminden bağımsız yönetim kartı: Dell iDRAC, HPE iLO gibi. Uzaktan güç, konsol ve sanal medya sağlar. Redfish, BMC'lerle HTTPS üzerinden konuşmak için standart API; IPMI'nin modern karşılığı.
Agent-based platform none, kursun ana yolu, BMC istemez; BMC yalnızca ISO'yu uzaktan takmak ve konsolu izlemek için kolaylık. Agent-based belgesindeki platform baremetal örneği yalnızca VIP'leri içerir, BMC bilgisi içermez; BMC'nin bu yolda isteğe bağlı olduğu kesin ifadeyle doğrulanmalı, dürüstçe söyleyin. Installer tarafından sağlanan bare metal, yani IPI, sunucuları BMC üzerinden açar ve bu modülde yalnızca kavram. İki node + fencing, TNF, topolojisinde fencing için tam iki Redfish kimlik bilgisi zorunlu; IPMI adresleri reddedilir.
ISO'yu makineye ulaştırmak: sanal makinede CD olarak; fiziksel sunucuda BMC sanal medyası veya USB, USB için syslinux paketindeki isohybrid --uefi komutuyla önyükleme kaydı eklenir; ağdan açılış için PXE, S10'da.
Soru: BMC ağını hangi ağa koyarsınız, makine ağı ile aynı L2'ye mi?
:::

## 41. LAB-18-08 — 3 Control Plane + 2 Worker: Agent-based Kurulum
<!-- type: lab -->

- LAB-18-08
- 3 Control Plane + 2 Worker: Agent-based Kurulum
- Süre
- 180 dk (bekleme ~75, tahmin)
- Ortam
- ENV-08 · ENV-07 (deneysel)
- Yetki
- sudo + cluster-admin
- Tür
- Rehberli, eğitmen yürütür
- Bu labda
- Planı install-config alanlarına, makineleri host kayıtlarına eşleyin
- Kurulum dizini, sırlar, yedek; ISO üretimi
- ISO'yu makinelere ulaştırın, TUI'yi tanıyın
- bootstrap-complete ve install-complete'i izleyin
- İlk erişim, hızlı doğrulama, medyayı çıkarın
- Başarı ölçütü: oc get nodes: 3 master + 2 worker Ready; clusteroperators hazır; HAProxy havuzları UP.

**Ana mesaj:** oc get nodes: 3 master + 2 worker Ready; clusteroperators hazır; HAProxy havuzları UP.

::: notes
Süre: 180 dk lab.
Lab dosyası: labs/LAB-18-08-agent-based-ha-install.md. Paylaşılamaz: bir helper artı beş makine; sınıfta eğitmen kurar, öğrenciler izler ve dosya hazırlığını kendi helper'larında yapar. Bugün yapılabilecek: Adım 1-3 herhangi bir RHEL 10 helper'da; Adım 4-5 pull secret ile; Adım 6 ve sonrası donanım ister.
Dürüst durum: ENV-08 ve ENV-07 ortamı henüz kurulmadı. Kurulana ve sahibin kayıtlı kanıtı gelene kadar Demo C yalnızca akış şemasıyla anlatılır; uydurma çıktı gösterilmez. ENV-07 tek host KVM'de platform none desteklenmiyor, yalnızca lab.
ISO sabah üretilmiş olmalı; makineleri öğle arasında açın.
Soru: Adım 12'de V1 (VIP) ile karşılaştırınca install-config'te hangi alanlar değişir?
:::

## 42. Demo C · çok node kurulumunu canlı izleme
<!-- type: timeline -->

*Canlı izleme paralel yürür: bekleme sırasında S8-S10 ve LAB-18-14 anlatılır.*

- Ekran 1
- Konsol TUI
- konsol
- Her makinede release image denetimi.
- Ekran 2
- Bootstrap tamam
- wait-for bootstrap-complete
- wait-for çıktısını birlikte yorumlayın.
- Ekran 3
- HAProxy havuzları
- SSH tüneli
- Arka uçlar UP olur; istatistik sayfası.
- Ekran 4
- master0 son reboot
- konsol / BMC
- Rendezvous host en son yeniden başlar.
- Ekran 5
- install-complete
- oc get co
- İlk oc get nodes ve oc get co.

**Ana mesaj:** Ortam henüz kurulmadı: kayıtlı kanıt gelene kadar bu slayt yalnızca akış şemasıdır.

::: notes
Süre: 180 dk.
Demo C 180 dakikalık paralel bir izlemedir (bekleme yaklaşık 75 dakika, tahmin); anlatım slaytları bunun içinde, S8 ile S10 arasında yapılır, bu yüzden süre toplamlara ayrı bir kalem olarak yazılır.
Eğitmen ortamı: ENV-07 veya ENV-08, henüz kurulmadı. Ortam yoksa bu slayt akış şemasıdır; sahibin kayıtlı kanıtı evidence/ altında gelince gerçek ekranlarla izlenir. Uydurma çıktı göstermeyin.
Gösterilecek beş an: konsolda TUI; wait-for bootstrap-complete çıktısı; HAProxy havuzlarında arka uçların UP olması; rendezvous host'un en son yeniden başlaması; install-complete ardından oc get nodes ve oc get co.
Soru: Hangi ekranda takılırsa kurulumu durdurup teşhise geçersiniz?
:::

## 43. Fark yalnızca iki satır, sonuç helper'a kadar uzanır
<!-- type: diagram -->

- Compact 3 · worker yok
- helper · HAProxy
- master0
CP + worker
router
- master1
CP + worker
router
- master2
CP + worker
router
- Ingress 443/80 → master0..2
İş yükü etcd ve API ile aynı node'da
- compute[0].replicas: 0 · mastersSchedulable
- HA · 3 + 2
- M0
CP
- M1
CP
- M2
CP
- W0
router
- W1
router
- Ingress 443/80 → worker0..1
İş yükü ayrı; API ve etcd korunur
- compute[0].replicas: 2

**Ana mesaj:** Compact'ta compute.replicas: 0 ve HAProxy 443/80 havuzu master0..2'yi gösterir.

::: notes
Süre: 8 dk.
Compact: üç control plane, worker yok, compute replicas sıfır. Control plane node'ları iş yükü de çalıştırır, mastersSchedulable; router Pod'ları da onlardadır. Bu yüzden HAProxy'nin 443 ve 80 havuzu master0 ile master2'yi göstermelidir; haproxy.cfg'de yorumlu Compact 3-node satırları var. Kurs dosyaları lab-18-09/install-config.compact.yaml ve agent-config.compact.yaml. Fark yalnızca iki satır ama sonucu büyük: uygulamalar etcd ve API ile aynı node'larda.
Sağda HA 3 artı N: worker'lar ayrı, Ingress hedefi worker'lar. Genel amaçlı üretim.
Kural çelişkisi: UPI'de bir worker desteklenmez, sıfır ya da en az iki. Agent-based belgesinin topoloji tablosu ise compact için 3 control plane ve sıfır ya da bir compute listeler ve HA için 3-5 control plane ve iki veya daha fazla worker önerir. Kuralı kullanırken hangi yöntemin belgesinden geldiğine bakın; kurs compact labında sıfır compute kullanır.
Soru: Compact cluster'da router node'ları kimler? HAProxy'de hangi satırı değiştirirsiniz?
:::

## 44. SNO, compact ve HA: ne zaman hangisi?
<!-- type: table -->

- SNO
- Compact 3
- HA 3 + N
- Makine
- 3 + N (kursta N = 2)
- platform
- none (zorunlu)
- none veya baremetal
- none, baremetal, vsphere
- Yük dengeleyici
- Gerekmez
- Ingress → master0..2
- Ingress → worker'lar
- Yüksek erişilebilirlik
- Yok, etcd tek üye
- 1 üye kaybına dayanır
- İş yükü yalıtımı
- Yok
- Var
- Ne zaman
- Uç konum, şube, lab
- Küçük saha, 3 sunucu
- Genel amaçlı üretim

**Ana mesaj:** Topoloji yöntemden bağımsız ikinci karardır; bu üçü Agent-based ile kurulabilir.

::: notes
Süre: 5 dk.
Üç topoloji, yedi satır. SNO: tek makine, platform none zorunlu, yük dengeleyici gerekmez, HA yok. Compact: üç makine, iş yükü control plane'de, Ingress hedefi master'lar, bir üye kaybına dayanır ama uygulama kaybı da platformu etkiler. HA 3 artı N: worker'lar ayrı, iş yükü yalıtımı var.
Uygulama notu: Agent-based topolojileri SNO, compact 3, HA (3-5 control plane artı worker) ve iki node artı arbiter; TNF yalnızca baremetal, external, none. Arbiter ve TNF 4.22 ve 5.0'da GA. Bu modülde yalnızca ilk üçü uygulanır.
Karar kuralı: küçük sahada üç sunucu varsa compact; tek sunucu varsa SNO ve yedeklilik uygulama düzeyinde; genel üretimde HA.
Soru: Bir mağaza zincirinin 200 şubesi için hangi topoloji? Neden?
:::

## 45. İkinci gün: worker ekleme akışı
<!-- type: flow -->

- seri no artır
- 1 · DNS + HAProxy
- A ve PTR kaydı, Ingress havuzu, güvenlik duvarı.
- oc adm node-image create
- 2 · ISO üret
- MAC ve isteğe bağlı statik ağ; geçerli pull secret gerekir.
- ISO'dan aç
- 3 · ISO ile aç
- Makine ISO'dan açılır; diske RHCOS yazılır.
- oc adm node-image monitor
- 4 · İzle, CSR onayla
- Bekleyen CSR'lar gösterilir: önce istemci, sonra sunucu.

**Ana mesaj:** Node eklenince Machine veya BareMetalHost nesnesi kendiliğinden oluşmaz.

::: notes
Süre: 7 dk.
Kurulum yönteminden bağımsız olarak, kurum içi bir cluster'a oc ile ISO üretip worker ekleyebilirsiniz; belgede iki dalda da var. Beş adım. Bir: yeni node'un DNS A ve PTR kayıtlarını, worker ise HAProxy Ingress havuzunu ve güvenlik duvarını ekleyin; DNS değişikliğinde seri numarasını artırmayı unutmayın. İki: nodes-config.yaml; isterseniz her node'u statik ağıyla ayrıntılı tanımlarsınız, isterseniz yalnızca MAC adresini verirsiniz, verilmeyen ayarlar hedef cluster'dan alınır. Üç: oc adm node-image create ISO üretir; doğru release image'ı çekebilmek için geçerli pull secret gerekir. Dört: makineyi ISO'dan açın. Beş: oc adm node-image monitor ekleme sürecini izler ve bekleyen CSR'ları gösterir; onay S6'daki sırayla.
Desteklenen platformlar baremetal, vsphere, nutanix ve none. Node eklendikten sonra Machine veya BareMetalHost nesnesi kendiliğinden oluşmaz; yönetim modeli bunu bilmeli.
Demo G, LAB-18-12'nin eğitmen ortamında yaklaşık 30 dakikalık gösterimidir (ISO üretimi birkaç dk, node katılımı 15-30 dk, tahmin); ortam henüz kurulmadı, kayıtlı kanıt beklenir.
Soru: Yeni worker eklendi ama Console açılmıyor. Hangi yeni kaydı unuttunuz?
:::

## 46. Assisted Installer: konsoldan kuruluma beş adım
<!-- type: flow -->

*Aynı motor (Assisted Service); fark servisin nerede çalıştığıdır.*

- 1 · Cluster tanımı
- Konsolda ad, alan, sürüm, topoloji.
- 2 · Discovery ISO
- Konsol ISO üretir; makineler onunla açılır.
- 3 · Host'lar kaydolur
- Host'lar konsola bağlanır; donanım, ağ, disk, saat doğrulanır.
- 4 · Rol ve ağ
- Roller ve ağ seçilir; kurulum başlatılır.
- 5 · kubeconfig
- kubeconfig ve parola konsoldan indirilir.

**Ana mesaj:** SaaS bağlantısız sahada kullanılamaz; 5.0 desteği ve ücret durumu doğrulanmalı.

::: notes
Süre: 5 dk.
Assisted Installer, Red Hat Hybrid Cloud Console'da çalışan bir kurulum hizmeti. Akış beş adım: konsolda cluster'ı tanımlarsınız; konsol bir discovery ISO üretir; makineleri onunla açarsınız, host'lar konsola kaydolur ve konsol her host için donanım, ağ, disk ve saat doğrulamalarını gösterir; rolleri ve ağı seçip kurulumu başlatırsınız; sonunda kubeconfig'i ve kubeadmin parolasını konsoldan indirirsiniz.
Agent-based ile aynı motoru, yani Assisted Service'i, kullanır; fark servisin nerede çalıştığı: Assisted Installer'da Red Hat'in bulutunda, Agent-based'de rendezvous host'ta. Bu yüzden SaaS bağlantısız sahada kullanılamaz. Kurum içinde çalışan Assisted Service ise multicluster engine ve Infrastructure Operator ile bir yönetim cluster'ı gerektirir.
Doğrulanamayanlar: SaaS hizmetinin 5.0'ı sunup sunmadığı (API erişimi kimlik doğrulaması istedi), hizmetin ücret durumu, güncel ürün belgesi, konsoldaki kullanıcı yönetimli ağ seçeneğinin platform none karşılığı olması. Konsol bir ücret ya da abonelik onayı isterse durun, onay alın.
Soru: Hangi müşteri için Assisted, hangisi için Agent-based?
:::

## 47. Agent-based, Assisted ve UPI yan yana
<!-- type: table -->

- Agent-based
- Assisted (SaaS)
- UPI
- Arayüz
- CLI + iki YAML
- Web konsolu
- CLI + elle adımlar
- Assisted Service
- Rendezvous host'ta
- Red Hat bulutunda
- Yok
- Bootstrap
- Rendezvous host
- Bir host
- Ayrı geçici makine
- İnternet
- Gerekmez (mirror ile)
- Gerekir
- Host doğrulaması
- ISO + Assisted Service
- Konsolda görsel
- Yok (ön kontrolünüz)
- CSR onayı
- Ajan
- Siz
- Tekrarlanabilirlik
- Yüksek (dosyalar)
- Orta (tıklama)
- Yüksek ama uzun

**Ana mesaj:** Bağlantısız sahada Agent-based ya da UPI; Assisted SaaS mümkün değildir.

::: notes
Süre: 5 dk.
T6 tablosu, yedi satır. Arayüz: Agent-based komut satırı ve iki YAML; Assisted web konsolu; UPI komut satırı ve elle adımlar. Assisted Service nerede: rendezvous host'ta, Red Hat bulutunda, ya da yok. Bootstrap: rendezvous host; bir host; UPI'de ayrı geçici makine. İnternet: Agent-based ve UPI mirror ile bağlantısız olabilir; Assisted SaaS internet ister. Host doğrulaması: ISO ve Assisted Service'te; konsolda görsel; UPI'de yok, sizin ön kontrolünüz. CSR onayı: ajan, ajan, siz. Tekrarlanabilirlik: Agent-based dosyalar sürüm kontrolünde, sırlar hariç, yüksek; Assisted tıklama, orta; UPI yüksek ama uzun.
Çok sayıda SNO kuran kurum, yani fabrika veya şube, Agent-based'i şablonla yapar: her saha için yalnızca ad, IP ve MAC değişir.
Soru: Bağlantısız bir hastane veri merkezi için hangi sütun? Neden?
:::

## 48. Demo D · Assisted Installer konsol turu
<!-- type: diagram -->

*ISO indirme ekranına kadar; kurulum başlatılmaz, indirme bağlantısı gösterilmez.*

- Cluster ayrıntıları
- ad, alan, sürüm
- Host keşfi
- discovery ISO
- Host doğrulama
- donanım, ağ, disk
- Ağ
- statik ağ, alt ağ
- Gözden geçir
- kurulum başlatılmaz
- Konsol ücret veya abonelik onayı isterse durun ve sahibin onayını alın.
- Discovery ISO bağlantısı sırdır; ekranda veya kayıtta gösterilmez.

**Ana mesaj:** Ekran adları beklenen adlardır: ilk provada gerçek adlar field-notes'a yazılır.

::: notes
Süre: 10 dk.
Yaklaşık 10 dakika; S9'un 20 dakikalık toplamının içinde. Tarayıcı ve Red Hat hesabı yeter. Cluster oluşturma sihirbazını gösterin: cluster ayrıntıları, host keşfi ve discovery ISO ekranı, host doğrulama durumları, statik ağ, gözden geçirme. Kurulum başlatılmadığı sürece hiçbir şey kurulmaz.
Dürüst not: konsol ekranlarının, düğme ve alan adlarının 2026-12 tarihli hâli doğrulanamadı; docs.redhat.com otomatik erişime kapalı, yalnızca açık kaynak assisted-service deposu incelendi. Slayttaki ekran adları beklenen adlardır; ilk provada gerçek adları field-notes'a yazın.
Discovery ISO indirme bağlantısı sırdır; ekranda göstermeyin. Konsol bir ücret ya da abonelik onayı isterse durun ve sahibinin onayını alın.
Soru: Host doğrulamasında kırmızı görürseniz Agent-based'deki hangi ön kontrole karşılık gelir?
:::

## 49. UPI: yedi adım, dördü Agent-based'de otomatik
<!-- type: diagram -->

- create manifests
- mastersSchedulable doğrulanır (3 + N: false)
- create ignition-configs
- bootstrap, master, worker.ign + auth/
- Ignition'ı helper'dan sun
- httpd 8080; curl ve sha512sum ile doğrula
- coreos-installer install
- --ignition-url ile: bootstrap, CP, worker sırası
- wait-for bootstrap-complete
- Bootstrap'ı LB ve DNS'ten çıkar, kapat
- oc get csr → approve
- Önce istemci, sonra sunucu CSR
- wait-for install-complete
- Parola log'a açık metin yazılır
- Turkuaz adımlar (3-6): ajan veya ISO ile Agent-based'de otomatik
- Ignition dosyalarını 12 saat içinde kullanın. En az bootstrap + 3 control plane + 2 compute (compact'ta 0).

**Ana mesaj:** UPI plan düzeyinde öğretilir: amaç, Agent-based'in neyi otomatikleştirdiğini görmektir.

::: notes
Süre: 7 dk.
UPI bare metal akışı yedi adım; kursta plan düzeyinde, LAB-18-14. Bir: create manifests; 3 artı N için cluster-scheduler-02-config.yml içinde mastersSchedulable false olduğunu doğrulayın; compact'ta bu değer true kalır. Bare metal UPI belgesinde control plane Machine veya compute MachineSet manifest'lerini silme adımı yok; o adım vSphere ve Nutanix gibi platformlara özgü. İki: create ignition-configs; bootstrap.ign, master.ign, worker.ign ve auth. Üç: Ignition dosyalarını helper'daki httpd'den sunun, curl ve sha512sum ile doğrulayın. Dört: her makineyi RHCOS canlı ISO'suyla açıp coreos-installer install komutunu --ignition-url ile çalıştırın; önce bootstrap, sonra control plane, sonra worker'lar. Beş: wait-for bootstrap-complete, ardından bootstrap'ı HAProxy havuzundan ve DNS'ten çıkarıp kapatın. Altı: bekleyen CSR'ları, önce istemci sonra sunucu, onaylayın. Yedi: wait-for install-complete; son satırda kubeadmin parolasını açık metin yazar ve aynı satırı log'a kaydeder. Hata durumunda openshift-install gather bootstrap.
Turkuaz adımlar 3-6: Agent-based bunları otomatikleştirir; farkı vurgulayın. Ignition dosyalarını üretildikten sonra 12 saat içinde kullanın. LAB-18-14 Adım 1-6 donanım istemez ve sahte pull secret ile yapılır; cat *.ign yasağını önceden söyleyin.
Soru: Agent-based'de hangi UPI adımı hiç yok?
:::

## 50. PXE ve iPXE: makine diski veya ISO'su olmadan açılır
<!-- type: diagram -->

- DHCP isteği
- Ağ kartı IP ister
- DHCP yanıtı
- IP + "şu dosyayla açıl"
- İlk program
- TFTP (PXE) veya HTTP (iPXE)
- vmlinuz + initrd
- Çekirdek ve initrd iner
- rootfs → RHCOS
- Canlı ortam açılır
- Agent-based: agent create pxe-files
- boot-artifacts/: agent.x86_64-vmlinuz, -initrd.img, -rootfs.img, isteğe bağlı .ipxe; bootArtifactsBaseURL ile aynı adres.
- UPI: coreos print-stream-json
- kernel, initramfs, rootfs dosyaları kullanılır; QCOW2 imajları desteklenmez.
- helper dnsmasq DHCP
- kurumun DHCP sunucusu
- iki DHCP: makineler rastgele birinden adres alır; kesinti

**Ana mesaj:** İkinci bir DHCP sunucusu ağı bozar: helper'da açmadan önce ağ ekibiyle konuşun.

::: notes
Süre: 6 dk.
ISO takmanın uygun olmadığı sahalarda, yani onlarca sunucu ve sanal medya yokken, makineler ağdan açılır. Akış: ağ kartıyla DHCP isteği; DHCP sunucusu bir IP ve şu dosyayla açıl yanıtı verir; istemci ilk programı TFTP ile, klasik PXE, veya HTTP ile, iPXE, indirir; çekirdek ve initrd iner; rootfs iner; RHCOS canlı ortamı açılır.
Agent-based'de dosyaları openshift-install agent create pxe-files üretir: boot-artifacts altında agent.x86_64-vmlinuz, agent.x86_64-initrd.img, agent.x86_64-rootfs.img ve isteğe bağlı agent.x86_64.ipxe. iPXE betiği kullanılacaksa dosyaların konduğu adres agent-config.yaml'daki bootArtifactsBaseURL ile aynı olmalı. UPI'de coreos print-stream-json çıktısındaki kernel, initramfs, rootfs kullanılır; QCOW2 imajları bu kurulum türü için desteklenmez.
Kırmızı uyarı: sahada zaten bir DHCP sunucusu varsa helper'da ikincisini açmayın; ağ ekibiyle rezervasyon ve PXE seçeneklerini o sunucuda tanımlayın. LAB-18-05 bu yüzden yalnızca DHCP'si olmayan izole bir libvirt ağında yapılır. Libvirt sanal makinelerinin ağ kartı ROM'u iPXE'dir.
Soru: Ağ ekibi DHCP'yi vermiyor. PXE'yi yine de kullanabilir misiniz?
:::

## 51. ISO ile mi, ağdan mı açalım?
<!-- type: table -->

- ISO (sanal medya, USB)
- PXE / iPXE
- Ne üretir
- agent create image → tek ISO
- agent create pxe-files → vmlinuz, initrd, rootfs
- Makineye nasıl gider
- CD, BMC sanal medya, USB (isohybrid --uefi)
- Ağ kartı; DHCP + TFTP veya HTTP
- Ek altyapı
- Yok
- DHCP, TFTP/HTTP, dosya sunumu
- Ne zaman
- Az sunucu, BMC sanal medya var
- Onlarca sunucu, sanal medya yok
- Dikkat
- ISO pull secret taşır: sırdır
- Dosyalar sırdır; ikinci DHCP yasak
- Küçültme
- minimalISO: rootfs ağdan iner
- bootArtifactsBaseURL ile aynı adres

**Ana mesaj:** İkisi de aynı Agent-based akışına çıkar; fark makineye nasıl ulaştığıdır.

::: notes
Süre: 7 dk.
Yedi satır. Ne üretir: ISO yolu agent create image ile tek bir ISO; PXE yolu agent create pxe-files ile vmlinuz, initrd ve rootfs. Makineye nasıl gider: ISO sanal makinede CD olarak, fiziksel sunucuda BMC sanal medyası veya USB; USB için isohybrid --uefi ile önyükleme kaydı. PXE'de ağ kartı, DHCP ve TFTP ya da HTTP. Ek altyapı: ISO'da yok; PXE'de DHCP, dosya sunumu. Ne zaman: az sunucu ve sanal medya varsa ISO; onlarca sunucu ve sanal medya yoksa PXE. Dikkat: ISO pull secret taşır, sırdır; PXE dosyaları da sırdır; ikinci DHCP yasak. Küçültme: minimalISO true ile rootfs'u içermeyen küçük ISO üretilir ve açılışta ağdan indirir; bootArtifactsBaseURL adresi tutarlı olmalı.
Uygulama LAB-18-05'te, isteğe bağlı, yalnızca izole libvirt ağında; gerçek PXE açılışı yok, dosyalar ve DHCP teklifleri doğrulandı (VM provası, kısmi).
Soru: Elinizde 40 sunucu var ve BMC sanal medya lisansı yok. Hangisini seçersiniz ve ilk neyi hazırlarsınız?
:::

## 52. Install complete deyince iş bitmez: sekiz kontrol
<!-- type: table -->

- Kontrol
- Komut
- Beklenen
- Kimlik ve API
- oc whoami · --show-server
- system:admin · api:6443
- Sürüm
- oc get clusterversion
- Available=True · Progressing=False
- Node'lar
- oc get nodes -o wide
- Hepsi Ready; adlar planla aynı
- Operator'lar
- oc get clusteroperators
- Hepsi True / False / False
- Machine config
- oc get machineconfigpools
- UPDATED=True · DEGRADED=False
- CSR
- oc get csr
- Pending yok
- Yük dengeleyici
- verify-lb.sh --readyz
- /readyz 200 · Console yanıt verir
- Saat
- chronyc sources (oc debug node)
- Helper kaynak olarak görünür

**Ana mesaj:** cluster-validate.sh bunların çoğunu salt okunur yapar; CSR bulursa onaylamaz, komutu yazar.

::: notes
Süre: 3 dk.
Install complete! cluster'ın sağlıklı olduğunu kanıtlamaz. Sekiz kontrol. Kimlik ve API: oc whoami system:admin, sunucu api adresi 6443. Sürüm: clusterversion Available true, Progressing false. Node'lar hepsi Ready, adlar ve IP'ler plana uygun, rol sayıları doğru. ClusterOperator'lar hepsi true, false, false. MachineConfigPool'lar updated true, degraded false. CSR: bekleyen yok. Yük dengeleyici: verify-lb.sh --readyz ile /readyz 200 ve Console yanıtı. Saat: oc debug node ile chronyc sources, helper kaynak olarak görünmeli.
Betik: scripts/m18/cluster-validate.sh --masters 3 --workers 2; compact için --workers 0, SNO için --masters 1 --workers 0. Yalnızca okur; bekleyen CSR bulursa onaylamaz, komutu yazar. KUBECONFIG kurulum dizinindeki cluster-admin kimliğini gösterir.
Soru: Operator'lardan biri Degraded ama oc çalışıyor. Devri yapar mısınız?
:::

## 53. Devir kaydı: işletme ekibine verilen sekiz şey
<!-- type: cards -->

- Sürüm ve kanal
- Hangi sürüm, hangi kanal.
- Topoloji ve ağ
- SNO, compact, HA; V1 veya V2.
- Adres planı
- Sır içermeyen; DNS ve LB sahibi.
- Kimlik nerede
- Kasa ve yer; parolanın kendisi değil.
- Kurulum dizini
- Tamamı kasada; log parola içerir.
- Doğrulama çıktısı
- Temizlenmiş cluster-validate çıktısı.
- Açık riskler
- Helper tek arıza noktası, deneme bitişi.
- Sonraki adımlar
- IdP, kubeadmin'i kaldır, etcd yedeği, 24 saat.

**Ana mesaj:** Devir kaydında parolanın nerede saklandığı yazılır; kendisi: ••••••••.

::: notes
Süre: 2 dk.
Sekiz madde: sürüm ve kanal; topoloji ve ağ varyantı; adres planı, sır içermeyen, DNS ve yük dengeleyicinin sahibi; kimlik bilgilerinin nerede saklandığı, kendisi değil; kurulum dizininin yedeği, tamamı kasada, log parola içerir; doğrulama çıktısı, temizlenmiş; bilinen riskler, örneğin helper tek arıza noktası ve deneme aboneliğinin bitiş tarihi; ilk 24 saat kuralı ve sonraki adımlar: kimlik sağlayıcısı, kubeadmin'in kaldırılması, ilk etcd yedeği; etcd yedeği ve felaket kurtarma M35'te.
LAB-18-11 bu kaydı hazırlar ve rubrikle teslim alınır. Mini projenin doğrulama raporu da bu kayıttır.
Soru: Devir kaydında hangi madde en sık atlanır, atlanınca ne olur?
:::

## 54. Demo E · kurulum sonrası doğrulama turu
<!-- type: diagram -->

- bash · helper · KUBECONFIG kurulum dizininde
- export KUBECONFIG=~/ocp-install/ocp/auth/kubeconfig
- oc get clusterversion        # True / False
- oc get nodes -o wide           # hepsi Ready
- oc get clusteroperators      # True / False / False
- oc get machineconfigpools    # UPDATED=True
- oc get csr                   # Pending yok
- cluster-validate.sh --masters 3 --workers 2
- # devir kaydı iskeleti
- Yalnızca okur
- Hiçbir şeyi değiştirmez
- CSR onaylamaz
- Komutu yazar, karar sizindir
- Parola yok
- Çıktı temizlenmiş saklanır

**Ana mesaj:** Beklenen sütunu her komut için sınıfa sorulur; gerçek çıktı eğitmenin cluster'ından gösterilir.

::: notes
Süre: 10 dk.
Demo E, eğitmenin cluster'ında veya OpenShift Local'da. Yaklaşık 10 dakika; S11'in 15 dakikalık toplamının içinde. Bir: KUBECONFIG'i kurulum dizinine ayarlayın. İki: clusterversion, nodes, clusteroperators, machineconfigpools, csr komutlarını sırayla çalıştırın; her birinde önce sınıfa beklenen sonucu söyletin. Üç: oc adm wait-for-stable-cluster ile kararlılığı gösterin; cluster-validate.sh çıktısı. Dört: devir kaydı iskeletini açın.
OpenShift Local üzerinde bazı ClusterOperator'lar kaynak tasarrufu için kapalı veya yönetim dışıdır; cluster-validate.sh bunları FAIL gösterebilir, bu beklenen bir fark. Cluster kurulumu yoksa sahibin kayıtlı kanıtı.
Slaytta çıktı yok; komutlar ve beklenen sonuçlar var. Çıktıyı canlı gösterin ve parolayı, kubeconfig içeriğini ekrana basmayın.
Soru: oc get csr'de Pending var. Onaylamadan önce neye bakarsınız?
:::

## 55. LAB-18-11 — Kurulum Sonrası Doğrulama ve Devir
<!-- type: lab -->

- LAB-18-11
- Kurulum Sonrası Doğrulama ve Devir
- Süre
- 45 dk
- Ortam
- Kurulu cluster; OpenShift Local kısmen
- Yetki
- cluster-admin
- Tür
- Rehberli
- Bu labda
- ClusterVersion, node'lar, ClusterOperator'lar
- Kararlılığı kanıtlayın
- MachineConfigPool'lar ve bekleyen CSR'lar
- etcd, API ve yük dengeleyici; betikle özet
- Kimlik bilgilerini saklayın; devir kaydını yazın
- Başarı ölçütü: cluster-validate.sh çıktısı temiz; devir kaydı rubrikle geçti; parola kayıtta yok.

**Ana mesaj:** cluster-validate.sh çıktısı temiz; devir kaydı rubrikle geçti; parola kayıtta yok.

::: notes
Süre: 45 dk lab.
Lab dosyası: labs/LAB-18-11-post-install-validation-handover.md. Öğrenciler kendi SNO'larında veya OpenShift Local'da çalışır; SNO'da --masters 1 --workers 0 ve verify-lb.sh atlanır. Devir kaydını rubriğe göre teslim alın; kayıtta gerçek IP, alan adı ve parola olmasın.
Bugün yapılabilecek kısım: pull secret yerleştirilip crc start tamamlanmışsa OpenShift Local üzerinde. Çok node'lu kısım donanım ister; henüz kurulmadı.
Soru: Devir kaydında kubeadmin için ne yazarsınız?
:::

## 56. Önce altyapı, sonra cluster
<!-- type: stack -->

- Altyapı
- DNS, NTP, yük dengeleyici, güvenlik duvarı: preflight ile dakikalar içinde ölçülür
- Ağ ve host
- MAC eşleşmesi, IP, TCP 8090, TUI: ssh core@host, journalctl -u agent
- Kurulum
- bootstrap-complete zaman aşımı: wait-for --log-level=debug, agent-gather
- Cluster
- oc get co, oc adm must-gather: hangi Operator Degraded?
- Neden bu sıra?
- Altın kural
- Kurulum hatalarının büyük kısmı DNS, saat, yük dengeleyici veya ağdandır.
- Yöntem
- baseline → değişiklik → diff → katman → düzeltme → 0 failed.
- Kayıtlar
- RB-001 kurulum teşhisi bu akışı girdi alır.

**Ana mesaj:** Üst katman bozukken alt katmanı aramayın: her katmanın tek bir kontrolü vardır.

::: notes
Süre: 4 dk.
Teşhisin altın kuralı: önce altyapı, sonra cluster. Dört katman. Altyapı: DNS, zaman, yük dengeleyici, güvenlik duvarı; preflight ile dakikalar içinde ölçülür. Ağ ve host: MAC eşleşmesi, IP, 8090, TUI; ssh core@host ve journalctl -u agent. Kurulum: bootstrap-complete zaman aşımı; agent wait-for bootstrap-complete --log-level=debug çıktısı, tipik hata Bootstrap failed to complete, context deadline exceeded; rendezvous host'tan agent-gather. Cluster: oc get co, oc adm must-gather.
Yöntem: baseline al, değişikliği yap, diff, katmanı bul, düzelt, 0 failed. Aynı yöntem M16'daki OpenShift Local teşhisinde de vardı. Kursun runbook'ları RB-001 kurulum teşhisi ve RB-002 bu modülün çıktılarını girdi olarak kullanır.
Soru: bootstrap-complete zaman aşımına uğradı. İlk beş kontrolünüz?
:::

## 57. Belirti, ilk şüpheli, bakılacak yer
<!-- type: table -->

- Belirti
- İlk şüpheli
- Bakılacak yer
- TUI'de release image denetimi kırmızı
- DNS, ağ geçidi, internet, pull secret
- dig @helper quay.io
- Host'lar rendezvous'a kaydolmuyor
- 8090 engelli, yanlış rendezvousIP, MAC
- journalctl -u agent
- Node localhost adıyla açıldı
- PTR yok veya yanlış; hostname boş
- dig -x <ip>
- bootstrap-complete zaman aşımı
- api-int, 22623/6443 havuzu, saat
- verify-dns · verify-lb --local
- Console açılmıyor, oc çalışıyor
- *.apps kaydı veya Ingress havuzu
- dig foo.apps · HAProxy stats
- x509: not yet valid
- Saat
- timedatectl · chronyc sources
- Kurulum yavaş, etcd uyarıları
- Disk gecikmesi, iç içe sanallaştırma
- Disk türü · etcd logları

**Ana mesaj:** Saat kayması ve süresi dolmuş sertifika aynı hatayı verir: önce saati kontrol edin.

::: notes
Süre: 6 dk.
Yedi belirti. TUI'de release image denetimi kırmızı: DNS, ağ geçidi, internet veya vekil, pull secret; dig @helper quay.io. Host'lar rendezvous host'a kaydolmuyor: 8090 engelli, rendezvousIP yanlış ya da MAC eşleşmesi tutmadı; ssh core@host ve journalctl -u agent. Node localhost adıyla açıldı: PTR yok ya da yanlış, hostname alanı boş. bootstrap-complete zaman aşımı: api-int çözülmüyor, 22623 veya 6443 havuzu yanlış, saat farkı. Console açılmıyor ama oc çalışıyor: apps kaydı veya Ingress havuzu; compact'ta hedef control plane olmalı. x509 not yet valid: saat. Kurulum yavaş, etcd uyarıları: disk gecikmesi ya da iç içe sanallaştırma.
LAB-18-13 bunların üçünü, yanlış PTR, kapalı arka uç ve saat kayması, helper'da üretir ve teşhis ettirir.
Soru: x509 hatasında saati mi, sertifikayı mı önce kontrol edersiniz?
:::

## 58. Başarısız kurulumda log toplama: dört adım
<!-- type: flow -->

- wait-for … --log-level=debug
- 1 · Debug kaydı
- wait-for çıktısını kaydedin.
- agent-gather -O
- 2 · agent-gather
- Rendezvous host'tan teşhis paketi; gerekirse her host'tan.
- oc adm must-gather
- 3 · must-gather
- Bootstrap tamam ama kurulum bitmiyorsa.
- password: "<REDACTED>"
- 4 · Paylaşmadan önce
- auth/ çıkar; log yalnızca maskelenmiş kopya.

**Ana mesaj:** wait-for install-complete parolayı log'a açık metin yazar; bunu kapatan seçenek yoktur.

::: notes
Süre: 5 dk.
Agent-based kurulumda log toplama, belgede dört adım, iki dalda aynı. Bir: wait-for bootstrap-complete çıktısını --log-level=debug ile kaydedin. İki: bootstrap ilerlemiyorsa rendezvous host'tan ssh core@node-ip agent-gather -O ile teşhis paketi alın; bazı host'lar kaydolamıyorsa paketi her host'tan almak yardımcı olur. Üç: bootstrap tamamlandı ama kurulum bitmiyorsa wait-for install-complete debug, KUBECONFIG ayarı, oc adm must-gather ve çıkan dizinin tar ile arşivlenmesi. Dört: destek kaydına kurulum dizinini olduğu gibi eklemeyin; auth dizinini tamamen çıkarın ve .openshift_install.log dosyasının yalnızca parolası maskelenmiş kopyasını paylaşın.
Kritik: wait-for install-complete ve agent wait-for install-complete komutları kubeadmin parolasını hem terminale hem log dosyasına açık metin yazar; bu davranışı kapatan bir seçenek yok, --skip-password-print yalnızca create cluster komutunda. Maskeleme için sed -E ile password satırı değiştirilir; asıl log değişmez; maskelenmiş kopyayı gözle de kontrol edin.
Soru: Destek mühendisi tüm kurulum dizinini istiyor. Ne gönderirsiniz?
:::

## 59. Demo F · helper'ı boz ve teşhis et
<!-- type: flow -->

- preflight > before.txt
- 1 · Baseline
- preflight çıktısını kaydedin: 0 failed.
- Kart 1
- 2 · Bir kart uygula
- Örneğin yanlış PTR (Kart 1).
- diff before after
- 3 · diff
- Önce ve sonra arasındaki farkı gösterin.
- dig -x <ip>
- 4 · Katmanı bul
- DNS katmanı: PTR kaydı.
- rndc reload
- 5 · Düzelt
- Seriyi artırın; 0 failed.

**Ana mesaj:** Hiçbir kartta SELinux veya güvenlik duvarı kapatılmaz; kart yalnızca kendi helper'ınızda uygulanır.

::: notes
Süre: 10 dk.
Eğitmenin helper'ı, yaklaşık 10 dakika. Yöntemi gösterin: baseline, kart, diff, katman, düzeltme. Bir: preflight'ı çalıştırın ve çıktıyı saklayın. İki: LAB-18-13'ten bir kart, örneğin Kart 1 yanlış PTR. Üç: preflight'ı yeniden çalıştırıp diff ile farkı gösterin. Dört: farkın hangi katmanı gösterdiğini söyletin. Beş: düzeltin, DNS seri numarasını artırıp yükleyin ve 0 failed'ı gösterin.
Uyarı: kartlar sistemi kasıtlı bozar; yalnızca kendi lab helper'ınızda, yedek ve geri alma adımlarıyla. Hiçbir kartta SELinux'u veya güvenlik duvarını kapatmayın. Kart 3A helper'ın saatini değiştirir: yalnızca ayrılmış bir helper VM'inde ve üzerinde başka cluster çalışmıyorken. crc-host'ta Kart 3B.
Soru: Hangi kartı en zor teşhis edersiniz? Neden?
:::

## 60. Bağlantısız kurulum: imajlar mirror registry'den gelir
<!-- type: diagram -->

- internet
quay.io
registry.redhat.io
- oc-mirror v2
(disk arşivi)
- ayrık ağa taşıma
(medya)
- mirror registry 3.0
Technology Preview
- iç ağ
- helper
yerel DNS · yerel NTP
yerel üst çözücü
- install-config.yaml
additionalTrustBundle
imageDigestSources
- agent ISO
ile açılan
node'lar
- cluster
- Eski oc adm release mirror ve imageContentSources kullanımdan kaldırıldı (4.21+).

**Ana mesaj:** Agent-based bu ortam için tasarlandı; Assisted SaaS bağlantısız sahada kullanılamaz.

::: notes
Süre: 6 dk.
Bağlantısız sahada üç şey değişir. Bir: release ve Operator imajlarını iç ağdaki bir mirror registry'ye kopyalarsınız: oc-mirror v2. Eski oc adm release mirror 4.21'den beri kullanımdan kaldırıldı. Üst şerit: internetten çekilen imajlar disk arşivine yazılır, medyayla ayrık ağa taşınır, mirror registry'ye yüklenir. İki: install-config.yaml'a mirror registry sertifikası, additionalTrustBundle, ve imaj kaynak eşlemesi, imageDigestSources, eklenir; eski imageContentSources alanı kullanımdan kaldırıldı; bu alanlar yalnızca mirror registry kullanıldığında zorunlu. Üç: yerel NTP, çünkü genel havuza erişim yok; yerel DNS üst çözücüsü; helper'ın verify-dns.sh --offline ile denetlenmesi.
Agent-based Installer bu ortam için tasarlandı; belgedeki temel örnek bağlantısız bir SNO'dur. Assisted Installer SaaS bağlantısız sahada kullanılamaz.
Mirror registry için ayrıca disk, sertifika ve bakım gerekir; kursun sınırlı uygulaması ENV-12'dedir ve komutları doğrulanmalı. Demo H, LAB-18-15 Bölüm B-C, isteğe bağlı ve yaklaşık 30 dakika; release aynalamasını çalıştırmayın.
Soru: Hastane veri merkezi internete yalnızca güncelleme penceresinde çıkıyor. Hangi parçalar sizde, hangileri vekilde?
:::

## 61. Mirror registry: GA hattı ve Teknoloji Önizlemesi
<!-- type: compare -->

- 2.0.x · desteklenen GA hattı
- Üretim
- Destek kapsamında; bayrakları 3.0'dan farklıdır.
- Disk
- Belge en az ~50 GB, sürüm akışı başına 1 TB'a kadar önerir.
- Sırlar
- Yönetici parolası ve auth.json sırdır.
- 3.0.0 · Teknoloji Önizlemesi (Technology Preview)
- Üretim SLA'sı yok
- LAB-18-15'te bu sürüm kullanılır; üretimde kullanılmaz.
- ENV-12
- Tek RHEL VM, yalnızca var olan disk; registry portu dışarı açılmaz.
- Aynalama
- Release aynalaması yalnızca kuru çalıştırma; yeni disk ücretli.

**Ana mesaj:** Teknoloji Önizlemesi: üretim SLA'sı yok; yeni disk veya VM açmadan önce sahibin onayı gerekir.

::: notes
Süre: 4 dk.
Mirror registry for Red Hat OpenShift iki hat. Desteklenen GA hattı 2.0.x; bayrakları farklı. LAB-18-15'te kullanılan 3.0.0 sürümü Teknoloji Önizlemesi, Technology Preview: üretim SLA'sı yok, üretimde kullanılmaz. Bunu hem slaytta hem sözlü olarak net söyleyin.
Maliyet ve disk: kursun onaylı bulut bütçesi sıfır. ENV-12 mevcut bir VM'de yalnızca var olan disk üzerinde çalışır; yeni disk, yeni VM veya daha büyük makine tipi ücretli kaynaktır ve sahibin açık onayını ister. Resmî doküman mirror registry için en az yaklaşık 50 GB, sürüm akışı başına 1 TB'a kadar disk önerir; bu yüzden release aynalamasını kuru çalıştırma dışında yapmayın. Registry portu bulut güvenlik duvarında açılmaz. Pull secret, registry yönetici parolası ve auth.json sırdır; VM'in iç alan adı bulut proje adını içerebilir, yerine mirror.lab.example.com kullanılır.
Komutlar ve belge sürümleri doğrulanmalı; ENV-12 provası yapılmadı.
Soru: 3.0.0'ı müşterinin üretim ağına kurar mısınız? Ne önerirsiniz?
:::

## 62. LAB-18-13 — Challenge: Bozuk Helper ve Kurulum Teşhisi
<!-- type: lab -->

- LAB-18-13
- Challenge: Bozuk Helper ve Kurulum Teşhisi
- Süre
- 60 dk (A ~35 · B ~25)
- Ortam
- RHEL 10 helper · kayıtlı kanıt
- Yetki
- sudo
- Tür
- Challenge, ikili
- Bu labda
- Baseline: preflight çıktısını saklayın
- Kart 1: yanlış PTR
- Kart 2: kapalı yük dengeleyici kapısı
- Kart 3: saat kayması (3A yalnız ayrılmış helper, 3B crc-host)
- Bölüm B: log toplama ve auth/ dışlama (kâğıt)
- Başarı ölçütü: Her kart için belirti, katman ve düzeltme yazıldı; diff boş; 0 failed.

**Ana mesaj:** Her kart için belirti, katman ve düzeltme yazıldı; diff boş; 0 failed.

::: notes
Süre: 60 dk lab.
Lab dosyası: labs/LAB-18-13-broken-helper-install-diagnosis-challenge.md. İkili çalışma. Kart 3A'yı yalnızca ayrılmış helper'larda kullandırın; crc-host'ta Kart 3B. Temizlikte diff boş olmalı. Zaman daralırsa Bölüm B'yi ödeve bırakın ama B5'i, log toplama ve auth dışlamayı, sınıfta mutlaka konuşun.
Hiçbir kartta SELinux veya güvenlik duvarı kapatılmaz; düzeltme olarak da. Yalnızca kendi lab helper'ınızda, yedek ve geri alma adımlarıyla.
Soru: Hangi kartta yanlış katmana baktınız? Neden?
:::

## 63. İsteğe bağlı altı lab: toplam 495 dk
<!-- type: table -->

*Çekirdek yol 630 dk; bunlar ödeve veya hızlı gruba kaydırılabilir.*

- Lab
- Konu
- Süre
- Ortam
- LAB-18-05
- DHCP ve PXE: dnsmasq
- 45 dk
- İzole libvirt ağı
- LAB-18-09
- Compact 3 node varyantı
- 120 dk
- ENV-08 · ENV-07
- LAB-18-10
- Assisted Installer
- 150 dk
- Tarayıcı · ENV-08
- LAB-18-12
- İkinci gün: worker ekleme, CSR
- 60 dk
- LAB-18-14
- UPI bare metal referans turu
- İş istasyonu
- LAB-18-15
- Bağlantısız: oc-mirror alt kümesi
- ENV-12 (onaylı)

**Ana mesaj:** LAB-18-14 Adım 1-6 donanım istemez; ortamı olmayan öğrencinin kurulum dosyası deneyimidir.

::: notes
Süre: 495 dk lab.
Altı isteğe bağlı lab, toplam 495 dakika; süreler tahmin. LAB-18-05 yalnızca DHCP'si olmayan izole libvirt ağında. LAB-18-09 compact farkı; Adım 1-3 kâğıt üzerinde bugün yapılabilir. LAB-18-10 Assisted: konsol turu yalnızca tarayıcı ve Red Hat hesabıyla; SaaS'ın ücret durumu doğrulanmalı, onay istenirse durun. LAB-18-12 ikinci gün; Adım 1-4 cluster'sız yapılabilir. LAB-18-14 UPI referans turu, Adım 1-6 uygulamalı yaklaşık 35 dk, Adım 7-12 okuma ve tartışma; Ignition dosyaları sırdır, saklanmaz, cat *.ign yasak. LAB-18-15 bağlantısız alt küme; ENV-12'de yalnızca var olan disk, yeni disk veya VM ücretli ve onay ister.
Ortamı olmayan öğrenci: 14'ün Adım 1-6'sı ve 15'in kâğıt kısmı yeterlidir.
Soru: Süreniz kısıtlıysa hangisini ödeve kaydırırsınız?
:::

## 64. Anadolu Lojistik: beş sunucu, DHCP yok
<!-- type: diagram -->

- Beş sunucu
- 32 çekirdek, 256 GB, iDRAC; 2 × SSD RAID 1 + 4 NVMe
- Tek VLAN
- 10.20.30.0/24; DHCP yok; kurumsal DNS iki günde
- Vekil ve NTP
- İnternet yalnızca HTTP vekille; kurum NTP'si var
- Dört kişi
- RHEL deneyimi iyi, Kubernetes az
- Model yaklaşım
- Yöntem
- Agent-based, 3 control plane + 2 worker
- DNS
- Kayıt listesini planda hemen talep edin
- Yük dengeleme
- V1: iki boş IP; tek arıza noktası yok
- Kök disk
- by-path ile RAID birimi; NVMe karışmasın
- install-config proxy; additionalNTPSources

**Ana mesaj:** Model yaklaşım: Agent-based, 3 + 2, V1 VIP; ama önce DNS talebini açın.

::: notes
Süre: 6 dk.
Kurgusal şirket Anadolu Lojistik: üç bölgede depo işleten bir lojistik firması. Satın alma beş fiziksel sunucu getirdi, her biri 32 çekirdek, 256 GB RAM, iki SSD RAID 1 ve dört NVMe veri diski, iDRAC. Küçük bir RHEL 10 sanal makinesi helper. Ağ ekibi tek VLAN ve 10.20.30.0/24 verdi; DHCP yok. Kurumsal DNS ağ ekibinde, kayıt eklemek değişiklik talebi ve iki gün. Node'lar internete yalnızca HTTP vekille çıkıyor. Kurum NTP'si var, internet NTP'si kapalı. Dört kişilik ekip, RHEL iyi, Kubernetes az.
Model yaklaşım özeti: Agent-based, 3 + 2. Kurumsal DNS süreci uzun olduğundan kayıt listesini plan aşamasında talep edin: api, api-int, apps ve beş node için A ve PTR. Helper'ın tek arıza noktası olmaması için V1: iki boş IP. Kök disk için by-path; RAID denetleyicisinin mantıksal birimi ve NVMe veri diskleri karışmasın. Vekil ve NTP install-config ve agent-config'e yazılır. Ayrıntılı yanıtlar instructor/challenge-solutions.md'de.
Sınıf çalışması: altı soruyu ikili gruplarda 5 dakika tartıştırın: yöntem, DNS talebi, V1 mi V2 mi, kök disk, vekil ve NTP, sabah ön kontrolleri.
Soru: Bu ekiple kurulumun ilk 24 saatinde neyi yanlış yaparsınız?
:::

## 65. Mini proje PRJ-03 adım 2: kurulum kaydı
<!-- type: diagram -->

- 1 · Kurulum kaydı
- Topoloji, V1/V2, adres planı, DNS, havuzlar, NTP, kök disk, sürüm ve gerekçeleri.
- 2 · Yapılandırma
- Sır içermeyen install-config ve agent-config; cluster.env örneği.
- 3 · Ön kontrol
- preflight çıktısı (temizlenmiş) ve her WARN/FAIL açıklaması.
- 4 · Doğrulama
- cluster-validate çıktısı ve devir kaydı; donanımsızlar kayıtlı kanıtı değerlendirir.

**Ana mesaj:** Teslim: sır, gerçek IP ve alan adı yok; en az bir kabul edilen risk ve azaltma yöntemi.

::: notes
Süre: 4 dk.
Mini proje PRJ-03'ün ikinci adımı; birinci adım M16'daki yöntem kararıydı. Dört görev. Bir: kurulum kaydı, M16'da seçtiğiniz yöntem ve topoloji için her kararın gerekçesi; LAB-18-01 çalışma sayfası ek. İki: yapılandırma dosyaları, yer tutucular yerinde; cluster.env örneği, gerçek değerler maskelenmiş. Üç: ön kontrol raporu ve her WARN veya FAIL satırının açıklaması. Dört: cluster kurabilenler için cluster-validate çıktısı ve devir kaydı; donanımı olmayan öğrenci sahibin kayıtlı kanıtı üzerinden doğrulama değerlendirmesi yapar, bir ve iki ve üç zorunlu.
Teslim kriterleri: hiçbir dosyada pull secret, parola, kubeconfig, gerçek IP veya alan adı yok; her sayı ve sürüm bu modüle veya resmî belgeye dayanıyor; en az bir kabul edilen risk ve azaltma yöntemi. Değerlendirme instructor/rubric.md'de. Üçüncü günde 30 dakikalık grup çalışmasıyla başlanır.
Soru: Kabul edeceğiniz tek risk hangisi olurdu?
:::

## 66. Tartışma ve mülakat soruları: sınıfla birlikte
<!-- type: cards -->

- DNS ve PTR
- Hangi kayıtlar zorunlu? PTR neden önemli?
- API ↔ Ingress LB
- API'de kalıcılık neden yok, Ingress'te neden önerilir? Hangi yol yoklanır?
- Bootstrap nerede
- Rendezvous host'un rolü ve 8090 nedir?
- İki dosya
- İki dosyanın iş bölümü? compute.replicas ne demek?
- bootstrap-complete
- Zaman aşımında ilk beş kontrolünüz?
- Agent ↔ Assisted
- Bağlantısız sahada hangisi, neden?

**Ana mesaj:** Önce kendiniz yazın, sonra ikili konuşun; takıldığınız yerde ilgili slayta dönün.

::: notes
Süre: 4 dk.
Altı soru ders notunun on mülakat sorusundan; hepsi bir hedefe bağlı. Bare metal'de zorunlu DNS kayıtları ve PTR. API'de oturum kalıcılığı neden yok, Ingress'te neden önerilir, sağlık kontrolü hangi yolu yoklar: /readyz. Agent-based'de bootstrap nerede çalışır, rendezvous host'un rolü ve 8090. İki dosya iş bölümü ve compute.replicas. Bootstrap-complete zaman aşımı: ilk beş kontrol; DNS, api-int, 22623 ve 6443 havuzu, saat, disk. Agent-based ile Assisted karşılaştırması.
Kalan dört ders notu sorusu: platform none ile baremetal farkı; compact ve 3+N'de Ingress hedefi; kurulumdan sonra worker ekleme; UPI'de CSR onayı. Model yanıtlar instructor/challenge-solutions.md'de. Quiz hedef eşlemeli: DNS kayıt türleri, port matrisi, V1/V2, Agent-based akış sırası, UPI sıralama, compact farkları.
Soru: Hangi soru en çok tartışma çıkardı? Üçüncü günün başında tahtadaki ağ ekibi listesine dönüp tamamlayın.
:::

## 67. Özet: M18'de neler öğrendik?
<!-- type: closing -->

- Kurulum helper'da başlar: DNS (A + PTR + joker), NTP, HAProxy, güvenlik duvarı
- Üç ad, dört port: api · api-int · *.apps; 6443, 22623 (yalnız iç), 443, 80
- İki dosya: install-config cluster, agent-config makineler; ikisi de tüketilir
- Rendezvous host bootstrap'tır, 8090 sunar, en son yeniden başlar
- Doğrulama ve devir kaydı bitiş çizgisidir; sır: auth/, ISO, log, parola
- Sıradaki: quiz.md, cheatsheet.md ve M19: cluster yaşam döngüsü.

::: notes
Süre: 4 dk.
Üç günde bare metal kurulumun yolunu çıkardık. Kurulum helper'da başlar: DNS ile A, PTR ve joker kayıt, zaman, HAProxy ve güvenlik duvarı; hatanın büyük kısmı burada çıkar. Üç ad ve dört port: api, api-int, apps; 6443, 22623 yalnız iç, 443, 80. İki dosya: install-config cluster'ı, agent-config makineleri tanımlar; ikisi de tüketilir, yedek alın. Rendezvous host hem Assisted Service'i sunar hem bootstrap rolünü üstlenir, 8090 portunu dinler ve en son yeniden başlar. Bitiş çizgisi doğrulama ve devir kaydıdır; sırlar: auth, ISO, log, parola; mirror registry 3.0 Teknoloji Önizlemesidir.
Doğrulanmayan noktalar işaretli: Assisted SaaS'ta 5.0, Assisted konsol ekran adları, agent ISO kullanım penceresi, platform baremetal'de BMC'nin isteğe bağlılığı, ENV-12 komutları. Durum: modül DOCUMENTED; LAB-18-02 ile 06 crc-host'ta VM provasında geçti ama hiçbir lab sahibi tarafından FUNCTIONALLY_VERIFIED değil. Donanım ortamları ENV-07 ve ENV-08 henüz kurulmadı.
Sıradaki modül M19: cluster yaşam döngüsü, yükseltme ve sertifika döngüsü.
Soru: Bu modülden yarın işinizde kullanacağınız tek şey ne? Tahtadaki ağ ekibi listesine geri dönün.
:::

## 68. Kaynaklar
<!-- type: table -->

- Konu
- Kaynak
- Ne için
- Agent-based
- openshift-docs · understanding-agent-install
- Akış, topoloji, öneriler
- Ağ ve DNS
- openshift-docs · agent-install-dns-none
- Kayıtlar, portlar
- Yük dengeleme
- openshift-docs · agent-install-load-balancing-none
- L4, /readyz, 8090
- UPI ve 24/12 saat
- openshift-docs · installation-process-details
- Ignition, CSR
- Node ekleme
- openshift-docs · nodes-nodes-adding-node-iso
- oc adm node-image
- Sürümler
- mirror.openshift.com · 4.22.24 · 5.0.3
- Programlar, release.txt
- Ders notu
- M18 README bölüm 15; architecture.md
- Tam liste, 2026-12-08

**Ana mesaj:** Birincil kaynak resmî belgelerdir; doğrulanmamış noktalar ders notunda işaretlidir.

::: notes
Süre: 2 dk.
Kaynakların tam listesi ders notunun 15. bölümünde, resmî doküman eşlemesi 17. bölümünde. Doğrulama tarihi 2026-12-08. docs.redhat.com otomatik erişime kapalı olduğu için OpenShift belge içerikleri openshift-docs deposunun enterprise-4.22 ve enterprise-5.0 dallarındaki kaynak dosyalardan, installer davranışı kaynak kodundan, sürümler mirror.openshift.com'dan doğrulandı.
Birincil kaynak resmî belgelerdir. Sürüm numaraları, abonelik koşulları ve adresler sık değişir: sınıftan önceki hafta bölüm 6.1'deki yeniden doğrulama listesini uygulayın.
Ders sonrası: ISO'lar, PXE dosyaları ve .ign dosyaları shred -u ile silinsin; GCP VM'leri TERMINATED olsun.
Soru: Takıldığınızda ilk hangi kaynağa bakacaksınız?
:::
