# M05 — Red Hat Ekosistemi ve OpenShift'e Giriş: Slayt Metni ve Konuşmacı Notları

M05 destesinin (`M05-redhat-ecosystem-openshift-intro.pptx`) slayt metinleri ve konuşmacı notları.

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. Red Hat Ekosistemi ve OpenShift'e Giriş
<!-- type: cover -->

- MODÜL 05 · SEVİYE 1 — BAŞLANGIÇ
- Hangi ürün ne işe yarar, hangisi ücretsiz, neyi nereden indirirsiniz ve OpenShift, Kubernetes'ten nasıl ayrılır.
- Süre
- Teori 120 dk + lab 60 dk
- Ön koşul
- M00 hesabı · M04 Kubernetes
- Ortam
- Tarayıcı · Sandbox · OpenShift Local
- Öğrenme ortamları
- Developer Sandbox · OpenShift Local
- Yönetilen hizmetler
- ROSA · ARO · OpenShift Dedicated
- OpenShift paketleri
- OKE · OCP · Platform Plus · OVE
- İşletim sistemleri
- RHEL · RHCOS
- Topluluk (upstream)
- Fedora · OKD · KubeVirt

::: notes
Süre: 2 dk.
M05'e hoş geldiniz. Bu modülde hiçbir şey kurmuyoruz; bir harita çiziyoruz: hangi ürün ne, hangisi ücretsiz, neyi nereden indirirsiniz. İkinci yarıda M04'teki Kubernetes'in OpenShift'te neyle genişletildiğini somut olarak göreceğiz.
Sağdaki katmanlar modülün özeti: altta topluluk projeleri, üstünde işletim sistemleri, sonra OpenShift paketleri, yönetilen hizmetler ve en üstte öğrenme ortamlarımız.
Süre yaklaşık üç saat: 120 dakika anlatım, 60 dakika lab. Bu modülün bilgileri 2026-12-07 tarihinde doğrulandı; ürün adları ve koşullar sık değişir.
Soru: OpenShift'in adını ilk duyduğunuzda aklınıza hangi başka Red Hat adları geldi?
:::

## 2. Ad ormanı: bu adların hepsi aynı haritada
<!-- type: diagram -->

*Bir ürün adı işletim sistemi, platform, hizmet veya topluluk projesi olabilir.*

- RHEL
- RHCOS
- Fedora CoreOS
- CentOS Stream
- OKD
- OKE
- OCP
- Platform Plus
- ROSA
- ARO
- OpenShift Virtualization
- KubeVirt
- RHV
- Developer Sandbox
- OpenShift Local
- işletim sistemi
- OpenShift paketi
- yönetilen hizmet
- topluluk
- öğrenme ortamı
- ömrü bitti
- sanallaştırma
- 1 · Hangisi ne?
- OS, platform, hizmet veya topluluk
- 2 · Hangisi ücretsiz?
- Ücretsiz, abonelik, deneme
- 3 · Nereden indirilir?
- oc, pull secret, ISO, crc
- 4 · Kubernetes'ten farkı?
- M04 manifest'i neden çalışır

**Ana mesaj:** Modülün amacı: her adı doğru kutuya koymak ve dört soruyu yanıtlamak.

::: notes
Süre: 3 dk.
OpenShift'i öğrenmeye başlayan herkes bir ad ormanına girer. Soldaki kutuda modülün konuştuğu adlar var; renkler türü gösteriyor: gri işletim sistemleri, kırmızı OpenShift paketleri, mor yönetilen hizmetler, yeşil topluluk projeleri, turkuaz öğrenme ortamları, mavi sanallaştırma, kırmızı RHV ise ömrünü tamamlamış ürün.
Sağdaki dört soru modülün iskeleti. Bir kurumda OpenShift konuşulduğunda ilk sorulanlar tam da bunlardır: OKD bize yeter mi, ROSA mı kendi veri merkezimiz mi, lisans ne kadar, pull secret'ı kim yönetecek?
Kapsam sınırı: bu modülde kurulum yapmıyoruz. oc kurulumu M06'da, Route M07'de, SCC ve Operator'lar M10'da, kurulum M18'de, OpenShift Virtualization M21-M26'da.
Soru: Bu adlardan hangisini bir toplantıda duyup anlamadan geçtiniz?
:::

## 3. Bu modülün sonunda neler yapabileceksiniz?
<!-- type: cards -->

- H1 · Tanımlama
- Ürünleri tek cümleyle tanımlar; upstream ilişkisini açıklar.
- H2 · Fark
- Kubernetes ile OpenShift farklarını karşılaştırır.
- H3 · Ücret
- Ücretsiz, abonelikli, deneme ve topluluğu ayırt eder.
- H4 · Portal
- Console, Customer Portal ve Catalog'da aradığını bulur.
- H5 · Pull secret
- Pull secret'ı açıklar; güvenli saklama kurallarını uygular.
- H6 · Seçim
- Senaryoya uygun ürün ve ortamı seçer, gerekçelendirir.

**Ana mesaj:** Her hedef bir labla ölçülür: H3-H5 LAB-05-01, H2 LAB-05-02, H6 LAB-05-03.

::: notes
Süre: 2 dk.
Altı öğrenme hedefi ve fiillere dikkat edin: tanımlar, karşılaştırır, ayırt eder, bulur, uygular, seçer.
İzlenebilirlik: H1 ve H6 vaka çalışmasında, H2 LAB-05-02'de, H3 ile H4 LAB-05-01'de, H5 LAB-05-01 ve güvenlik kurallarında ölçülür. Ders notundaki tabloda quiz ve mini proje bağlantıları da var.
Soru: Bu altı hedeften hangisi işinizde en çok işe yarayacak?
:::

## 4. Altı durak, üç lab
<!-- type: chevrons -->

*Önce haritayı çiziyoruz, sonra Kubernetes farkını görüyoruz, en sonda hesap ve ücret.*

- Upstream ve ürün
- Topluluk → Red Hat
- İşletim sistemi
- RHEL · RHCOS
- OpenShift ailesi
- Paketler · hizmetler
- Sanallaştırma
- RHV · Virtualization
- Kubernetes farkı
- SCC · Route
- Hesap ve ücret
- Portal · pull secret
- LAB-05-01
- Portallarda yön bulma
- 25 dk · tarayıcı
- LAB-05-02
- Manifest OpenShift'te
- 25 dk · Sandbox veya Local
- LAB-05-03
- Ürün seçimi vaka çalışması
- 15 dk · kâğıt

**Ana mesaj:** LAB-05-02 Kubernetes farkından, LAB-05-01 hesap bölümünden sonra yapılır.

::: notes
Süre: 1 dk.
Gündem altı durak: upstream-ürün haritası, işletim sistemleri, OpenShift ailesi, sanallaştırma, Kubernetes ile OpenShift farkı, hesap ve ücret rehberi. Altta üç lab: LAB-05-01 portallar 25 dakika, LAB-05-02 manifest'in OpenShift'te çalışması 25 dakika, LAB-05-03 vaka çalışması 15 dakika.
Sıra: Kubernetes farkından sonra LAB-05-02; hesap ve ücret bölümünden sonra LAB-05-01; modül sonunda LAB-05-03 ve mini proje.
Soru: Developer Sandbox'ınız hâlâ etkin mi? 30 günden fazla geçtiyse yeni bir deneme gerekir.
:::

## 5. Red Hat yazılımı değil, aboneliği satar
<!-- type: diagram -->

*Kaynak kod açıktır; ürün, test edilmiş sürüm, yama, sertifika ve destek demektir.*

- Topluluk (upstream)
- Kod açık; yeni özellik önce burada
- Red Hat
- Sürümü seçer, test eder, yamalar, sertifikalar
- Ürün (downstream)
- Abonelikle kullanılır
- Abonelik size dört şey verir
- Destek
- Sorunda Red Hat'e vaka açılır; ücretsiz ve denemede çoğu zaman yok.
- Yaşam döngüsü
- Her sürüm için yayımlanmış, tarihleri belli destek takvimi.
- Sertifikasyon
- Donanım, bulut ve yazılım ortaklarının ürünle çalıştığı onaylanır.
- Güncel içerik
- Güvenlik düzeltmeleri, imzalı paket ve image'lar, kimlikli registry.
- Kubernetes alt sürümü ~1 yıl yama alır; son üç alt sürüm sürdürülür. OpenShift 4.22 (EUS): bakım 2027-12-31, EUS ikinci dönem 2029-06-30.

**Ana mesaj:** Kurum, kodu değil; yıllarca süren yama, sertifika ve destek taahhüdünü alır.

::: notes
Süre: 3 dk.
Red Hat'in ürünlerinin hemen hepsi açık kaynak. Kod herkese açıksa Red Hat neyi satar? Cevap: yazılımı değil, aboneliği. Red Hat topluluk projesinden belirli bir sürümü alır, test eder, güvenlik düzeltmelerini uzun yıllar uygular, ortaklarla sertifikalar. Ortaya çıkan ürün abonelikle kullanılır.
Abonelik dört şey verir: destek, yaşam döngüsü, sertifikasyon, güncellenmiş içerik. Ücretsiz ve deneme aboneliklerinde destek vakası çoğu zaman açılamaz; buna kendi kendine destek denir.
Alttaki şerit: Kubernetes projesi her alt sürümü yaklaşık bir yıl yamalar, aynı anda son üç alt sürümü sürdürür. Bir yıldan uzun aynı sürümde kalmak ya da destek hattı isteyen kurum ticari dağıtıma yönelir. OpenShift 4.22 bir EUS sürümüdür; tarihler versions.yaml kaynaklıdır.
Soru: Kodu bedava varken bir kurum neden abonelik öder? Sınıftan üç neden alın.
:::

## 6. Her Red Hat ürününün bir topluluk karşılığı var
<!-- type: diagram -->

*Ok yönü: topluluk projesi, Red Hat'in test edip desteklediği ürüne dönüşür.*

- TOPLULUK (upstream)
- ORTA AKIŞ
- RED HAT ÜRÜNÜ (abonelik)
- Fedora Linux
- topluluk dağıtımı
- CentOS Stream
- orta akış (midstream)
- RHEL
- genel amaçlı işletim sistemi
- Fedora CoreOS
- FCOS
- CentOS Stream CoreOS
- SCOS · OKD node'ları
- RHCOS
- RHEL paketlerinden oluşur · OpenShift node işletim sistemi
- kardeş: doğrulanmadı
- RHCOS karşılığı
- Kubernetes + OKD
- OpenShift Container Platform
- OCP
- aynı kod tabanı
- KubeVirt
- CNCF projesi
- OpenShift Virtualization
- Operator olarak kurulur
- KubeVirt'e dayanır

**Ana mesaj:** FCOS ile RHCOS bağı resmî olarak doğrulanmadı; ikisi kardeş sistemdir.

::: notes
Süre: 5 dk.
Bu haritanın tamamı ders notunun 5.1 tablosundan. Birinci satır: Fedora Linux'tan CentOS Stream'e, oradan RHEL'e. CentOS Stream kendini Fedora ile RHEL arasında, RHEL geliştirmesinin hemen önünden giden orta akış olarak tanımlar.
İkinci ve üçüncü satır işletim sistemleri. CentOS Stream CoreOS, yani SCOS, OKD node'larının işletim sistemidir; RHCOS ise RHEL paketlerinden oluşur. Fedora CoreOS aynı teknolojileri kullanır, Ignition ve rpm-ostree. Ama FCOS'un RHCOS'un doğrudan upstream'i olduğunu söyleyen resmî bir ifade bulunamadı; bu yüzden turuncu kesik okla ve doğrulanmadı etiketiyle gösterdik. İkisini aynı teknolojiyi kullanan kardeş sistemler olarak düşünün.
Dördüncü satır: OKD, kendini Red Hat OpenShift'e güç veren Kubernetes topluluk dağıtımı olarak tanımlar. Beşinci satır: Red Hat'in SSS sayfası OpenShift Virtualization'ın upstream KubeVirt projesine dayandığını yazar.
Soru: Bir çiftte ok yönünü ters söylersek, örneğin RHEL'den Fedora'ya, ne yanlış olur?
:::

## 7. "OKD, OpenShift'in deneme sürümüdür" yanlıştır
<!-- type: compare -->

*İkisi aynı kod tabanına dayanır ama farklı şeylerdir: ayrı takvim, ayrı node işletim sistemi.*

- OKD · topluluk dağıtımı
- Destek
- Topluluk: Slack, e-posta grubu, GitHub; Red Hat aboneliği yok
- Node işletim sistemi
- SCOS; RHCOS değil
- Güncel sürüm
- OKD 5.0 (5.0.0-okd-scos.9); geliştirme adayı 5.1
- Pull secret
- Red Hat içeriğini Red Hat pull secret'ı ile çekmek: Hizmet Koşullarına aykırı
- OpenShift değerlendirmesi
- Süre
- 60 gün; son bitişten sonra 90 gün bekleme
- Kendi kendine destek: vaka açılamaz
- RHCOS
- Bitiş
- Bitişteki davranış doğrulanmadı
- ≠

**Ana mesaj:** OKD topluluk dağıtımıdır; OpenShift'in denemesi ise süreli bir değerlendirme aboneliğidir.

::: notes
Süre: 3 dk.
En sık yanılgı: OKD, OpenShift'in ücretsiz deneme sürümü değildir. OKD ayrı bir topluluk dağıtımıdır: kendi sürüm takvimi, kendi node işletim sistemi SCOS ve topluluk desteği var. okd.io'ya göre 2026-12-07 itibarıyla güncel sürüm 5.0, geliştirme adayı 5.1.
OpenShift'in denemesi ise 60 günlük, kendi kendine destekli bir değerlendirme aboneliği; aynı denemeyi son bitişten 90 gün sonra yeniden alabilirsiniz. Deneme bitince cluster'a ne olduğu resmî bir sayfada açıkça bulunamadı; doğrulanmadı.
Kırmızı bayrak: OKD'nin SSS sayfası, Red Hat'in yalnızca OpenShift için sunduğu içeriğe bir OKD cluster'ında Red Hat pull secret'ı ile erişmenin Hizmet Koşullarının ihlali olacağını yazar.
Soru: Bir arkadaşınız OKD'yi OpenShift'in bedava hali diye anlatsa ona hangi iki farkı söylerdiniz?
:::

## 8. RHEL genel amaçlıdır, RHCOS yalnızca OpenShift node'udur
<!-- type: compare -->

*Aynı Red Hat paketlerinden gelirler ama kullanım amaçları ve işletim biçimleri farklıdır.*

- RHEL · genel amaçlı
- Nerede
- Sunucu, sanal makine, iş istasyonu; M01 lab makineniz
- Paket
- dnf ile kurulur; servisler systemd ile
- Kayıt
- subscription-manager ile Red Hat'e kaydedilir
- Sürüm
- RHEL 10.3: Developer sayfasındaki en yeni sürüm
- RHCOS · OpenShift node'u
- Yalnızca OpenShift node'ları; tek desteklenen node işletim sistemi
- Güncelleme
- Paket paket değil, bütün görüntü olarak (rpm-ostree)
- Yönetim
- Machine Config Operator; ayar MachineConfig ile
- İlk kurulum
- Ignition dosyaları (M18)
- vs

**Ana mesaj:** RHEL'de "sunucuya gir, düzelt" refleksi vardır; RHCOS node'unda bu reflekse yer yok.

::: notes
Süre: 3 dk.
RHEL, sunucuların, sanal makinelerin ve iş istasyonlarının genel amaçlı işletim sistemi. M01'de lab makinenizde kullandığınız sistem bu: paketler dnf ile, servisler systemd ile, kayıt subscription-manager ile.
RHCOS ise yalnızca OpenShift node'ları için tasarlanmış, tek amaçlı bir container işletim sistemi. Resmî belgelere göre RHCOS OpenShift'in bir bileşeni olarak desteklenir ve bütün node türleri için desteklenen tek işletim sistemidir. Güncellemeler bütün görüntü olarak gelir, Machine Config Operator yönetir, ilk yapılandırma Ignition ile yapılır.
Kapsam: Ignition M18'de, MachineConfig M09 ve M19'da. Burada yalnızca fark önemli.
Soru: Bir RHCOS node'unda dnf install çalıştırmak neden iyi fikir değil? Cevabı sonraki slayttan doğrulayacağız.
:::

## 9. RHCOS güncellemesi: görüntü bütün olarak değişir
<!-- type: flow -->

*Paketler tek tek kurulmaz; işletim sistemi bir bütün olarak güncellenir.*

- rpm-ostree
- 1 · Yeni görüntü
- rpm-ostree yeni işletim sistemi görüntüsünü indirir.
- /etc · /boot · /var
- 2 · Diske yazma
- Görüntü diske yazılır; /etc, /boot ve /var yalnızca MCO içindir.
- yeni görüntü
- 3 · Açılış
- Node bir sonraki açılışta yeni sürümle başlar.
- MachineConfig
- 4 · MCO yönetir
- MCO yürütür; OS, cluster yükseltmesinin parçasıdır.

**Ana mesaj:** Node'a SSH ile girip paket kurmak desteklenen yol değil; ayarı MachineConfig ile yapın.

::: notes
Süre: 3 dk.
Değişmez işletim sistemi şu demek: paketleri tek tek kurmak yerine işletim sistemi görüntüsü bir bütün olarak güncellenir. Birinci adım: rpm-ostree yeni görüntüyü indirir. İkinci adım: diske yazar. Üçüncü adım: node bir sonraki açılışta yeni sürümle başlar. Bu işi OpenShift'teki Machine Config Operator yönetir; işletim sistemi güncellemesi cluster güncellemesinin bir parçasıdır.
/etc, /boot ve /var yazılabilir olsa da yalnızca Machine Config Operator tarafından değiştirilmek üzere tasarlanmıştır.
Uyarı: RHCOS node'una SSH ile girip dnf install ile paket kurmak, dosya değiştirmek ya da servis ayarlamak desteklenen yol değildir; değişiklikler bir sonraki güncellemede kaybolabilir veya MCO ile çakışabilir. Node yapılandırması MachineConfig nesneleriyle yapılır.
Soru: Yüz node'luk bir cluster'da değişmez işletim sisteminin işletme açısından avantajı ne olabilir?
:::

## 10. RHCOS'un taban RHEL sürümü OpenShift sürümüne bağlıdır
<!-- type: diagram -->

*Aynı cluster'da RHCOS 9.x ve 10.2 node'larını karıştırmayın: desteklenmez.*

- OpenShift 4.22
- Kubernetes 1.35
- RHCOS: RHEL 9.8 paketleri
- 4.22 sürüm notları
- OpenShift 5.0
- Kubernetes 1.36
- RHCOS: RHEL 10.2 paketleri
- yeni kurulumların varsayılanı
- Kullanımdan kalkıyor
- RHCOS 9.x desteği 5.0'da kullanımdan kaldırıldı (deprecated); 5.3'te çıkarılacak.
- RHCOS 9.x ve 10.2 node'larının aynı cluster'da karışık çalışması: desteklenmez
- RHCOS dışında bir node işletim sistemi: desteklenmez
- Elle paket kurma, dosya değiştirme: desteklenen yol değil

**Ana mesaj:** Node işletim sistemi cluster güncellemesiyle gelir; elle RHEL sürümü seçilmez.

::: notes
Süre: 2 dk.
RHCOS'un taban paketleri OpenShift sürümüne göre değişir: 4.22'de RHEL 9.8, 5.0'da RHEL 10.2; 5.0'da yeni kurulumların varsayılanı RHEL 10.2. Kubernetes sürümleri 4.22 için 1.35, 5.0 için 1.36.
4.x'ten 5.0'a yükseltilen cluster'larda node'lar ayrıca RHCOS 10.2'ye geçirilebilir; ama aynı cluster'da RHCOS 9.x ve 10.2 node'larının karışık çalışması desteklenmez. RHCOS 9.x desteği 5.0'da kullanımdan kaldırıldı ve 5.3'te çıkarılacak.
Alttaki üç kutu desteklenen yapılandırma tablosunun özeti: RHCOS dışında node işletim sistemi desteklenmez; elle paket kurmak desteklenen yol değildir.
Soru: Elinizdeki bir 4.22 cluster'ını 5.0'a taşımayı planlasanız node işletim sistemi açısından neyi kontrol edersiniz?
:::

## 11. Tek yazılım, iki sunum biçimi: kendi yönettiğiniz ve yönetilen
<!-- type: diagram -->

*Hepsi aynı OpenShift: aynı oc, aynı Web Console, aynı API'ler.*

- KENDİ YÖNETTİĞİNİZ · self-managed
- OKE
- Kubernetes Engine
- OCP
- Container Platform
- Platform Plus
- OCP + ek ürünler
- OVE
- Virtualization Engine
- YÖNETİLEN HİZMETLER · managed
- ROSA
- AWS üzerinde
- ARO
- Azure üzerinde
- OpenShift Dedicated
- Google Cloud
- IBM Cloud
- OpenShift on IBM Cloud
- Öğrenme ortamları (üretim için değil)
- Developer Sandbox (ENV-00) · OpenShift Local (ENV-01)

**Ana mesaj:** Fark yazılımda değil; paketin kapsamında ve cluster'ı kimin işlettiğinde.

::: notes
Süre: 3 dk.
OpenShift tek ürün değil, aynı platformun farklı biçimlerde sunulduğu bir aile. OpenShift 4.22 ve 5.0 belgeleri aileyi iki gruba ayırır.
Solda kendi yönettiğiniz paketler: OKE, OCP, Platform Plus ve OVE. Hepsi aynı OpenShift yazılımı; fark, abonelikle hangi özelliklerin kullanılabildiği. Sağda yönetilen hizmetler: ROSA AWS'de, ARO Azure'da, OpenShift Dedicated Google Cloud'da, bir de IBM Cloud'daki OpenShift. Bunlar ayrı ürünler değil, OpenShift'in yönetilen biçimleri.
En altta öğrenme ortamları: ürün değil, öğrenme ve geliştirme ortamı. İkisi de üretim için değil.
Uyarı: ROSA veya ARO'yu bir bulut portalında açmak ücretli kaynak oluşturmaktır. Kursun varsayılan bulut bütçesi sıfır; bu hizmetler kursta yalnızca anlatılır.
Soru: Bu sekiz adın hangisini daha önce bir iş ilanında veya toplantıda duydunuz?
:::

## 12. Kendi yönettiğiniz dört paket: ne dahil, ne değil?
<!-- type: cards -->

- OKE · Kubernetes Engine
- RHCOS üzerinde kurumsal Kubernetes çekirdeği. Source-to-Image, build, Pipelines ve geliştirici görünümü dahil değil.
- OCP · Container Platform
- Container uygulamaları geliştirmek ve ölçeklemek için eksiksiz operasyon ve geliştirici hizmetleri. Kursun ürünü.
- Platform Plus
- OCP üzerine kurulur; çoklu cluster yönetimi, gelişmiş güvenlik ve registry gibi ek ürünler. Tam içerik doğrulanmadı.
- OVE · Virtualization Engine
- Yalnızca VM çalıştırmak için sade paket: abone host'larda sınırsız VM, ama container uygulaması çalıştırılamaz.

**Ana mesaj:** Bu kursun anlattığı ürün OCP; diğer üçü karşılaştırma ve ileri modüller için anılır.

::: notes
Süre: 3 dk.
Dört paket. OKE: RHCOS üzerinde kurumsal Kubernetes'in güvenlik odaklı temel yetenekleri; geliştirici araçları, yani Source-to-Image, build'ler, Pipelines ve geliştirici konsol görünümü dahil değil. OCP: eksiksiz operasyon ve geliştirici hizmetleri; kursun anlattığı ürün. Platform Plus: OCP'nin üzerine kurulur, çoklu cluster yönetimi, gelişmiş güvenlik ve registry gibi ek ürünleri kapsar; ayrıntılı içerik listesi bu modülde doğrulanmadı. OVE: yalnızca VM çalıştırmak için sade paket; belgelere göre abone olunan host'larda sınırsız VM çalıştırabilirsiniz ama container olarak uygulama çalıştıramazsınız.
Fiyat vermiyoruz; ders notu da vermez. Bütün satırlar abonelik gerektirir.
Soru: Yalnızca VM çalıştıracak bir kurum için hangi paket mantıklı olabilir? Container uygulaması da gelecekse ne değişir?
:::

## 13. Yönetilen hizmetlerde cluster'ı kim işletir, fatura nasıl?
<!-- type: table -->

*Bunlar ayrı ürünler değil, OpenShift'in yönetilen biçimleridir.*

- Hizmet
- Kim işletir
- Faturalama
- Not
- ROSA (AWS)
- AWS ve Red Hat; yönetim Red Hat SRE ekibinde
- ROSA hizmet ücreti + AWS altyapı ücreti
- Barındırılan control plane (HCP) ve classic mimari
- ARO (Azure)
- Red Hat ve Microsoft birlikte
- Sizin Azure aboneliğinize kurulur, Azure faturasına eklenir
- Standard ve hosted control planes mimarileri
- OpenShift Dedicated
- Red Hat
- Bu modülde doğrulanmadı
- Google Cloud üzerinde yönetilen OpenShift
- OpenShift on IBM Cloud
- IBM Cloud
- IBM Cloud üzerinde yönetilen OpenShift

**Ana mesaj:** ROSA veya ARO açmak ücretli kaynak oluşturur; kursta yalnızca anlatılır.

::: notes
Süre: 3 dk.
Yönetilen hizmetlerde cluster'ı Red Hat ve bulut sağlayıcısı sizin adınıza kurar, günceller ve izler. ROSA: AWS ve Red Hat birlikte; yönetimi Red Hat SRE ekibi yapar; fatura ROSA hizmet ücreti artı AWS altyapı ücretleri. İki mimari var: barındırılan control plane ve classic.
ARO: Red Hat ve Microsoft birlikte geliştirir, işletir, destekler; cluster'lar sizin Azure aboneliğinize kurulur ve Azure faturanıza eklenir.
OpenShift Dedicated ve IBM Cloud'daki OpenShift için faturalama bu modülde doğrulanmadı; tabloda bunu açıkça yazdık.
ROSA ve ARO kısaltmadır; resmî adlar yukarıdaki gibi. Fiyat bilgisi yok.
Soru: ROSA hizmet ücreti ile AWS altyapı ücreti neden iki ayrı kalem olarak anılıyor olabilir?
:::

## 14. Kendi yönetmek mi, yönetilen hizmet mi?
<!-- type: compare -->

*İkisi de aynı OpenShift; fark, gece nöbetini ve yükseltmeyi kimin yaptığıdır.*

- Kendi yönettiğiniz
- İşletim
- Kurulum, güncelleme, yedekleme ve izleme sizin ekibinizde
- Kontrol
- Veri ve donanım kontrolü tamamen sizde
- Yer
- Kendi veri merkeziniz veya kendi bulut hesabınız
- Maliyet
- OpenShift aboneliği; fiyat bu derste verilmez
- Yönetilen (ROSA · ARO)
- Cluster'ı Red Hat ve bulut sağlayıcısı işletir
- Ekip
- 7/24 platform ekibi ihtiyacı azalır; siz uygulamaya odaklanırsınız
- Hizmet ücreti + altyapı ücreti
- Arayüz
- Aynı oc, aynı Web Console, aynı API'ler
- vs

**Ana mesaj:** Seçimi veri konumu, ekip büyüklüğü, bulut taahhütleri ve bağlantı gereksinimi belirler.

::: notes
Süre: 3 dk.
Kendi yönettiğiniz OpenShift'te kurulum, güncelleme, yedekleme ve izleme sizin ekibinizdedir; veri ve donanım kontrolü tamamen sizdedir. ROSA veya ARO'da cluster'ı Red Hat ve bulut sağlayıcısı işletir; siz hizmet ücreti ve altyapı ücreti ödersiniz, ama yedi yirmi dört bir platform ekibine ihtiyacınız azalır.
Her iki durumda da aynı oc, aynı Web Console, aynı API'ler kullanılır; uygulamanız taşınabilir.
Karar etkenleri: verinin nerede durması gerektiği, ekibin büyüklüğü, mevcut bulut taahhütleri, ağ gecikmesi ve bağlantı gereksinimleri. Gerçek hayat senaryosunda bunu tekrar kullanacağız.
Soru: Üç kişilik bir ekip için hangi sütun daha az risk taşır, neden?
:::

## 15. Developer Sandbox ve OpenShift Local: hangisi ne için?
<!-- type: table -->

*İkisi de OpenShift çalıştırır; ikisi de üretim için değildir.*

- Developer Sandbox (ENV-00)
- OpenShift Local (ENV-01)
- Nerede
- Red Hat'in paylaşımlı cluster'ında, tarayıcıdan
- Kendi makinenizde tek node'lu VM (kursta GCP VM)
- Süre
- 30 gün; bitmeden dışa aktarın, sonraki denemede içe aktarın
- Süre sınırı yok; paket sertifikaları 1 yıl sonra dolar
- Ücret
- Ücretsiz; kredi kartı yok; telefon doğrulaması
- İndirme ücretsiz; GCP VM ücretli
- Yetki
- Yalnızca kendi projeniz; cluster-admin yok
- developer ve kubeadmin (cluster-admin)
- Kısıt
- 12 saatlik Pod silinir; Linux VM 1 saat sonra kapanır
- Tek node; yükseltme yok; iç içe sanallaştırma desteklenmez
- Amaç
- Ücretsiz, taahhütsüz deneme
- Yalnızca yerel geliştirme ve test; üretim değil

**Ana mesaj:** Sandbox hızlı başlangıçtır; OpenShift Local cluster-admin ve yönetici deneyimi verir.

::: notes
Süre: 3 dk.
Sol sütun Developer Sandbox: Red Hat'in paylaşımlı, çok kiracılı cluster'ı, tarayıcıdan erişilir; 30 gün sürer, kredi kartı istemez, sahte hesapları önlemek için geçerli telefon numarası ister. Yetkiniz yalnızca kendi projenizde; cluster-admin yok. Kesintisiz 12 saat çalışan Pod'lar silinir ama uygulama tanımınız kalır ve yeni Pod açılır; Linux VM'ler 1 saat sonra kapatılır. Süre bitince verinin ne zaman silindiği yazılı değil; doğrulanmadı.
Sağ sütun OpenShift Local: kendi makinenizde tek node'lu VM. İndirme ücretsiz, Developer üyeliği ve pull secret ister. Resmî kullanım amacı yalnızca yerel geliştirme, deneme ve test. Tek node'dur, yükseltme yoktur: yeni sürüm demek sil ve yeniden kur demek.
Kursun GCP VM'i ücretlidir; işiniz bitince crc stop ve VM'i durdurmayı unutmayın.
Soru: Operator kurmayı denemek isteyen biri hangisini seçmeli, neden? (Sandbox'ta cluster-admin yok.)
:::

## 16. Red Hat Virtualization ömrünü tamamladı
<!-- type: timeline -->

*RHV, oVirt'e dayanan KVM tabanlı sanallaştırma yönetim ürünüydü; kursta kurulmaz.*

- Tam destek biter
- Full Support
- RHV 4.4 için Full Support sona erdi.
- Bakım desteği biter
- Maintenance Support
- Maintenance Support sona erdi.
- Ömür sonu (EOL)
- Extended life + EOL
- Uzatılmış evre ve ömür sonu aynı gün: RHV 4.4 ömrünü tamamladı.
- Şimdi
- şu an
- Taşıma zamanı
- OpenShift Virtualization
- Taşıma aracı: Migration Toolkit for Virtualization (M26).

**Ana mesaj:** RHV kullanan kurum için konu seçim değil, desteklenen platforma taşıma zorunluluğudur.

::: notes
Süre: 2 dk.
Red Hat Virtualization, oVirt projesine dayanan, KVM tabanlı geleneksel bir sanallaştırma yönetim ürünüydü. Red Hat'in resmî yaşam döngüsü verisine göre son sürüm RHV 4.4'ün tam desteği 2022-08-31'de, bakım desteği 2024-08-31'de bitti; uzatılmış ömür evresi ve ömür sonu 2026-08-31.
Doğrulama tarihimiz 2026-12-07, yani RHV 4.4 ömrünü tamamladı. RHV kullanan kurumların sanal makinelerini desteklenen bir platforma taşıması gerekir. Kurs, hedef platform olarak OpenShift Virtualization'ı, taşıma aracı olarak Migration Toolkit for Virtualization'ı ele alır; ikisi M21-M26'da.
Soru: Bir kurumun ömür sonu bir platformda çalışmaya devam etmesi hangi riskleri doğurur?
:::

## 17. VM'ler de OpenShift'te Kubernetes kaynağı olarak çalışır
<!-- type: diagram -->

*VM'ler ve container'lar aynı cluster'da, aynı ağ ve depolama kavramlarıyla yan yana durur.*

- OpenShift cluster
- Worker node · RHCOS + KVM
- Container
- Sanal makine
- Pod
- VM
- VirtualMachine kaynağı; çalışırken VirtualMachineInstance
- Aynı ağ ve depolama: Pod ağı, StorageClass, PVC
- KubeVirt tabanlı
- Upstream CNCF projesi
- Ayrı ürün değil
- OKE, OCP, OVE ve ROSA'ya dahil
- Operator ile kurulur
- Kurulum M22'de
- Bulut VM'inde iç içe sanallaştırma üzerinde OpenShift Virtualization desteklenmez; gerçek donanım gerekir.

**Ana mesaj:** OpenShift Virtualization ayrı ürün değil; OpenShift aboneliklerine dahildir.

::: notes
Süre: 3 dk.
Red Hat'in SSS sayfasına göre OpenShift Virtualization sanal makineleri OpenShift üzerinde Kubernetes kaynakları olarak çalıştırır. Upstream KubeVirt projesine dayanır, bu bir CNCF projesidir.
Ayrı bir ürün ya da ek paket değildir; kendi yönettiğiniz OpenShift aboneliklerine, OpenShift Virtualization Engine'e ve ROSA'ya dahildir. OKE ile OCP karşılaştırma tablosunda iki sütunda da dahil. OpenShift üzerine bir Operator olarak kurulur.
Kırmızı uyarı: OpenShift Virtualization gerçek donanım sanallaştırması ister. OpenShift Local zaten bir sanal makinedir; GCP VM'inin içinde çalışınca üç kat iç içe sanallaştırmaya düşer ve çalışmaz. Bulut VM'lerinde iç içe sanallaştırma üzerinde Red Hat desteği yoktur. Seviye 3 lablarının ortamları ayrıca planlanacak.
Soru: Kendi bilgisayarınızda sanallaştırma açık mı? Bunu nasıl kontrol edersiniz?
:::

## 18. vSphere veya RHV'den gelenler için kabaca karşılıklar
<!-- type: table -->

*Karşılıklar kabaca; davranışlar birebir aynı değildir (ayrıntı M21).*

- Geleneksel sanallaştırma
- OpenShift Virtualization
- Yönetim sunucusu (vCenter, RHV Manager)
- OpenShift API sunucusu ve Web Console
- Hipervizör host'u (ESXi, RHV host)
- Worker node (RHCOS + KVM)
- Sanal makine
- VirtualMachine kaynağı (çalışırken VirtualMachineInstance)
- Datastore / storage domain
- StorageClass ve PersistentVolumeClaim
- Port group / mantıksal ağ
- Pod ağı ve NetworkAttachmentDefinition
- Canlı taşıma (vMotion, live migration)
- Canlı taşıma (live migration)
- Şablon (template)
- Şablonlar ve instance type'lar

**Ana mesaj:** Tanıdık bir kavramı OpenShift adıyla eşleştirin; ayrıntıyı M21'de öğreneceksiniz.

::: notes
Süre: 2 dk.
Daha önce VMware vSphere veya RHV yönettiyseniz bu tablo bir başlangıç noktası. Yönetim sunucusunun karşılığı OpenShift API sunucusu ve Web Console. Hipervizör host'u worker node. Sanal makine bir VirtualMachine kaynağı; çalışırken VirtualMachineInstance. Datastore yerine StorageClass ve PVC. Ağ tarafında Pod ağı ve NetworkAttachmentDefinition ile ek ağlar. Canlı taşıma kavramı aynı adla var. Şablonlar için template ve instance type'lar.
Ama karşılıklar kabaca; davranışlar birebir aynı değil. Ayrıntı M21'de.
Soru: Sizin ortamınızda hangi kavramın karşılığını en çok merak ediyorsunuz?
:::

## 19. OpenShift = Kubernetes + platform
<!-- type: stack -->

*OpenShift, Kubernetes'in üstüne bir platform kurar ve bazı varsayılanları sıkılaştırır.*

- Güvenlik ve kimlik
- SCC: root yok, rastgele UID · yerleşik OAuth sunucusu
- Platform hizmetleri
- OLM + software catalog · izleme yığını · yerleşik registry
- Geliştirici araçları
- Web Console · oc · Project · Route · BuildConfig · ImageStream
- Kubernetes çekirdeği
- Pod · Deployment · Service · ConfigMap · Secret · PVC
- RHCOS + Operator'lar
- RHCOS node'ları; kurulum ve güncelleme cluster Operator'larıyla

**Ana mesaj:** M04'teki her manifest OpenShift'te çalışır; fark üstteki katmanlardadır.

::: notes
Süre: 3 dk.
M04'te öğrendiğiniz her şey OpenShift'te geçerlidir: Pod, Deployment, Service, ConfigMap, Secret, Job aynı API nesneleridir. OpenShift bunların üstüne bir platform kurar.
Aşağıdan yukarı: en altta RHCOS node'ları ve kurulum ile güncellemeyi yöneten cluster Operator'ları. Üstünde Kubernetes çekirdeği, M04'te gördüğünüz nesneler. Üstünde geliştirici araçları: Web Console, oc, Project, Route, BuildConfig, ImageStream. Üstünde platform hizmetleri: OLM ve software catalog, izleme yığını, yerleşik registry. En üstte güvenlik ve kimlik: SCC ile root olmayan rastgele UID ve yerleşik OAuth sunucusu.
Sonraki iki slaytta aynı farkları tablo olarak görüyoruz.
Soru: M04'te kind üzerinde kendiniz kurmak zorunda kaldığınız bir parça var mıydı? OpenShift'te hazır geliyor olabilir mi?
:::

## 20. Kubernetes ve OpenShift: kurulum, arayüz, komut
<!-- type: table -->

- Konu
- Upstream Kubernetes
- OpenShift
- Kurulum, güncelleme
- Dağıtıma göre; parçaları siz seçersiniz
- openshift-install uçtan uca kurar; Cluster Version Operator günceller
- Node işletim sistemi
- Herhangi bir Linux
- RHCOS (tek desteklenen)
- Web arayüzü
- Çekirdekte yok
- Web Console hazır; yönetici ve geliştirici görünümü tek arayüzde (4.19+)
- Komut satırı
- kubectl
- oc = kubectl + oc login, new-project, new-app, expose
- Çalışma alanı
- Namespace
- Project: namespace'in OpenShift görünümü

**Ana mesaj:** oc arşivinde kubectl de gelir; M04'teki komutlar oc ile de çalışır.

::: notes
Süre: 2 dk.
Kurulum ve güncelleme: upstream'de dağıtıma göre değişir, ağ, giriş ve izleme gibi parçaları siz seçersiniz. OpenShift'te openshift-install cluster'ı uçtan uca kurar; platform bileşenleri cluster Operator'ları olarak çalışır ve güncellemeyi Cluster Version Operator yönetir. M18 ve M19.
Node işletim sistemi RHCOS. Web Console hazır gelir; 4.19'dan beri yönetici ve geliştirici görünümleri tek arayüzde birleşmiştir, ayrı Developer görünümü varsayılan olarak kapalıdır. oc, kubectl'in bütün komutlarını içerir, üstüne oc login, oc new-project gibi eklemeler getirir. Project, namespace'in OpenShift görünümüdür; normal kullanıcı oc new-project ile kendi projesini isteyebilir, yönetici kapatabilir. M06.
Soru: Normal bir kullanıcı upstream Kubernetes'te genellikle namespace oluşturabilir mi?
:::

## 21. Kubernetes ve OpenShift: dışa açma, build, kimlik, destek
<!-- type: table -->

- Konu
- Upstream Kubernetes
- OpenShift
- Dışa açma
- Ingress + ayrı denetleyici veya Gateway API
- Route + yerleşik HAProxy router; Ingress'ten Route üretilir
- Build ve registry
- Çekirdekte yok; dış CI araçları
- BuildConfig, S2I, ImageStream; yerleşik registry
- Kimlik doğrulama
- Kullanıcı nesnesi yok; sertifika veya dış sağlayıcı
- Yerleşik OAuth; htpasswd, LDAP, OpenID Connect
- İzleme
- Ayrı kurulur (Prometheus vb.)
- Prometheus tabanlı yığın hazır; OpenShift Local'da kapalı
- Destek
- Topluluk; alt sürüm ~1 yıl yama alır
- Red Hat aboneliği; EUS sürümleri (ör. 4.22)

**Ana mesaj:** Route, build ve kimlik M07 ve M10'da; izleme M34'te ayrıntılı işlenir.

::: notes
Süre: 2 dk.
Dışa açma: upstream'de Ingress ve ayrıca kurulan bir denetleyici ya da Gateway API; OpenShift'te Route ve HAProxy tabanlı yerleşik Ingress Controller. Ingress nesneleri de desteklenir, OpenShift onlardan Route üretir. M07 ve M14.
Build ve registry: çekirdekte yok; OpenShift'te BuildConfig, Source-to-Image, ImageStream ve yerleşik registry; registry kurulumda kapatılabilir.
Kimlik: yerleşik OAuth sunucusu, htpasswd, LDAP ya da OpenID Connect ile bağlanır. İzleme: Prometheus tabanlı platform izleme yığını hazır gelir; OpenShift Local'da varsayılan olarak kapalı. Destek: Red Hat aboneliği, yayımlanmış yaşam döngüsü, EUS sürümleri.
Soru: Bu altı satırdan hangisi bir uygulama geliştiricinin günlük işini en çok değiştirir?
:::

## 22. Varsayılan güvenlik: root yok, rastgele UID
<!-- type: diagram -->

*SCC restricted-v2, container'ı projenin ayrılmış UID aralığından rastgele bir kullanıcıyla çalıştırır.*

- Pod isteği
- image'da USER satırı yok
- SCC
- restricted-v2 (varsayılan)
- UID aralığı
- projeye ayrılmış
- Container
- rastgele, root olmayan UID
- openshift.io/sa.scc.uid-range
- uid=1000680000
- Sıradan Pod: UID, projenin aralığından gelir (örnek: 1000680000); root (0) değildir.
- Root isteyen Pod: reddedilir (Forbidden). anyuid vermek sorunu çözmenin varsayılan yolu değildir.
- restricted-v3 (4.20+): hostUsers: false zorunlu; sıradan Pod'lara restricted-v2 uygulanır. Ayrıntı M10 ve M33.

**Ana mesaj:** Root isteyen Pod reddedilir; SCC'yi gevşetmek varsayılan çözüm değildir.

::: notes
Süre: 4 dk.
Varsayılan güvenlik farkı: Kubernetes'te Pod Security Admission var ve container image'da yazan kullanıcıyla, çoğu zaman root, çalışır. OpenShift'te buna ek olarak güvenlik bağlamı kısıtı, SCC, devreye girer; varsayılanı restricted-v2.
Akışı soldan sağa okuyun: Pod isteği gelir; image'da USER satırı yoksa, restricted-v2 devreye girer, projenize ayrılmış UID aralığına bakar ve container'ı bu aralıktan rastgele root olmayan bir UID ile çalıştırır. Aralık, projedeki openshift.io/sa.scc.uid-range ek açıklamasında yazar; lab çıktısındaki örnek uid=1000680000.
Root isteyen Pod reddedilir. Bu bir engel değil, bir korumadır. SCC'yi gevşetmek, örneğin anyuid vermek, varsayılan çözüm değildir.
Alttaki not: OpenShift 4.20'den beri restricted-v3 de bütün kimliği doğrulanmış kullanıcılara açık; Pod'un kullanıcı namespace'inde, hostUsers: false, çalışmasını zorunlu kılar. hostUsers: false yazmayan Pod ondan geçemez, bu yüzden sıradan Pod'lara restricted-v2 uygulanır. M03'teki rastgele UID bölümüyle bağlayın.
Soru: Bir image root kullanıcıyla dosya yazmaya çalışıyorsa OpenShift'te ne olur?
:::

## 23. Aynı image, iki cluster, iki farklı kullanıcı
<!-- type: compare -->

*LAB-05-02'de bu farkı kendi gözünüzle göreceksiniz.*

- kind · upstream Kubernetes
- Manifest
- M04'teki Deployment ve Service dosyası
- Kullanıcı
- agnhost image'ında USER satırı yok: container root (UID 0)
- Sonuç
- Varsayılan güvenlik: image'daki kullanıcı
- OpenShift
- Hiç değiştirmeden oc apply -f
- Rastgele UID, ör. 1000680000; proje aralığından
- SCC
- openshift.io/scc: restricted-v2 beklenir (Sandbox'ta doğrulanmadı)
- vs

**Ana mesaj:** Değişen tek şey, container'ın hangi kullanıcıyla çalıştığıdır.

::: notes
Süre: 2 dk.
Bu slayt LAB-05-02'nin özeti. M04'te yazdığınız Deployment ve Service dosyalarını hiç değiştirmeden oc apply ile OpenShift'e uygulayabilirsiniz; OpenShift'in API'si Kubernetes API'sini kapsar.
Değişen tek şey container'ın hangi kullanıcıyla çalıştığı: aynı agnhost image'ı kind cluster'ında root olarak, OpenShift'te 1000680000 gibi rastgele bir UID ile çalışır. Pod'un openshift.io/scc anotasyonunda hangi SCC'nin uygulandığı yazar; beklenen restricted-v2, ama Sandbox'ta henüz doğrulanmadı.
Soru: Çalışan bir Pod'un kullanıcısını hangi komutla öğrenirsiniz? (oc exec ... -- id)
:::

## 24. Route: M04'teki Ingress kavramının OpenShift karşılığı
<!-- type: diagram -->

*İstek tarayıcıdan Route adresine gider ve Service üzerinden bir Pod'a ulaşır.*

- Tarayıcı
- Route adresi
- Route
- Service'e işaret eder
- Router
- HAProxy tabanlı
- Service
- label selector
- Pod
- agnhost · rastgele UID
- Kubernetes
- Ingress + ayrıca kurulan denetleyici (veya Gateway API)
- OpenShift
- Route + HAProxy tabanlı yerleşik router (Ingress Operator); Ingress'ten Route üretilir
- apiVersion: route.openshift.io/v1
- LAB-05-02: Route oluşturun, adresi açın; yanıt bir web-... Pod adıdır.

**Ana mesaj:** Route + yerleşik router hazır gelir; Ingress'i ayrıca kurmanız gerekmez.

::: notes
Süre: 3 dk.
İsteğin yolculuğu LAB-05-02'de göreceğiniz akış: tarayıcınız Route adresine gider; OpenShift'in HAProxy tabanlı router'ı isteği karşılar; Route'un işaret ettiği Service'e iletir; Service label selector ile seçtiği Pod'lardan birine yönlendirir; Pod'daki container, rastgele UID ile çalışan agnhost, kendi Pod adını döndürür.
M04'teki Ingress kavramının OpenShift'teki karşılığı budur. Route ve yerleşik Ingress Controller hazır gelir; Ingress Operator yönetir. Ingress nesneleri de desteklenir ve OpenShift onlardan Route üretir. Route için apiVersion route.openshift.io/v1. Ayrıntı M07 ve M14'te.
Soru: Aynı adrese üç kez istek atarsanız Pod adı neden değişebilir?
:::

## 25. LAB-05-02 — Kubernetes Manifest'i OpenShift'te: İlk Bakış
<!-- type: lab -->

- LAB-05-02
- Kubernetes Manifest'i OpenShift'te: İlk Bakış
- Süre
- 25 dk (+10 dk challenge)
- Ortam
- ENV-00 Sandbox · ENV-01 Local
- Yetki
- developer, kendi projeniz
- Tür
- Rehberli
- Bu labda
- Projeyi hazırlayın (Console veya oc new-project)
- M04 Deployment ve Service dosyalarını uygulayın
- Pod'ların Running olduğunu görün
- Pod'un UID'sini bulun: root değil
- Route oluşturup adresi açın
- Project ve openshift.io API gruplarını listeleyin
- (İsteğe bağlı) Root isteyen Pod: Forbidden
- Başarı ölçütü: Pod'lar root olmayan UID ile çalışıyor; Route adresi bir web-... Pod adı döndürüyor; Project ve Route listelendi.

**Ana mesaj:** Pod'lar root olmayan UID ile çalışıyor; Route adresi bir web-... Pod adı döndürüyor; Project ve Route listelendi.

::: notes
Süre: 25 dk.
Lab dosyası: labs/LAB-05-02-sandbox-first-look-k8s-vs-openshift.md. İki yol var: ENV-00 Developer Sandbox'ta Web Console ile, ENV-01 OpenShift Local'da oc ile. cluster-admin gerekmez ve kullanılmaz.
Ön koşul: ENV-01'de cluster kapalıysa crc start birkaç dakika sürer; ders öncesinde başlatın. Sandbox'ta proje adınız kullanıcıadı-dev biçimindedir.
Eğitmen notu: root-pod.yaml adımı isteğe bağlı; en çok takılma noktası Forbidden hata mesajını okumak. Beklenen SCC restricted-v2; Sandbox'ta doğrulanmadı, farklı bir değer görürseniz not alın.
Temizlik: lab kaynakları kendi projenizde kalır; lab temizlik adımındaki silme komutlarını uygulayın.
Soru: Sandbox'ta kendi projenizin dışında bir kaynak görmeye çalışırsanız ne olur? (Forbidden: beklenen davranış.)
:::

## 26. Tek Red Hat hesabı, üç yol
<!-- type: diagram -->

*Bütün Red Hat sitelerinde tek giriş (sso.redhat.com); gerisi bu hesaba eklenir.*

- Red Hat hesabı
- M00 · LAB-00-04
- Developer programı
- ücretsiz üyelik
- Developer Sandbox
- 30 gün · ücretsiz · telefon doğrulaması
- RHEL aboneliği
- Individuals: 16 sistem, 1 yıl
- OpenShift Local
- ücretsiz indirme + pull secret
- Kişisel e-posta kullanın: şirket e-postası hesabı kurumsal Red Hat organizasyonuna bağlayabilir.

**Ana mesaj:** Hesap ve Developer üyeliği ücretsizdir; kurs boyunca her şey bu hesaba bağlanır.

::: notes
Süre: 3 dk.
Red Hat hesabı, bütün Red Hat sitelerinde, developers.redhat.com, console.redhat.com ve access.redhat.com, tek girişle kullandığınız kimlik. Red Hat Developer programı bu hesaba bağlanan ücretsiz üyelik: öğrenme materyalleri, dokümantasyon, Developer Sandbox ve birçok ürüne 1 yıllık abonelik içerir. M00'da LAB-00-04'te açtınız.
Buradan üç yol: Developer Sandbox, RHEL için Developer Subscription for Individuals ve OpenShift Local indirmesi ile pull secret.
Turuncu kutu önemli: şirket e-postanızla açılmış bir hesap şirketinizin Red Hat kurumsal organizasyonuna bağlı olabilir. O zaman şirketin aboneliklerini görür ama bireysel Developer aboneliği alamayabilirsiniz. Kurs için kişisel e-postayla ayrı hesap kullanın.
Soru: Hesabınız kişisel mi kurumsal mı? Portalda sağ üstteki hesap menüsünden nasıl anlarsınız?
:::

## 27. RHEL için ücretsiz abonelik: dört sınır
<!-- type: stats -->

*Developer Subscription for Individuals: RHEL ve bazı ek bileşenler, bedelsiz.*

- sistem sınırı
- Fiziksel veya sanal; kaydı silinen VM sınırdan düşer.
- 1 yıl
- abonelik süresi
- Bitişten 30 gün önce veya sonra yenilenir; yenilenmezse güncelleme gelmez.
- Birey
- yalnızca bireyler
- Kuruluş veya ekip için değil; devredilemez.
- destek vakası
- Kendi kendine destek: bilgi bankası ve tartışma grupları.
- Kullanım: demo, prototip, QA, küçük üretim, Cloud Access
- Ekipler için: Developer Subscription for Teams (satış temsilcisi ile)
- Sistemden silinen bir şey yok; yenilemezseniz yalnızca güncelleme kesilir

**Ana mesaj:** Küçük üretim, şirket üretimi demek değildir; kurum sistemleri kurumun aboneliğini ister.

::: notes
Süre: 2 dk.
Developer Subscription for Individuals, RHEL ve bazı ek bileşenleri kapsayan ücretsiz bir abonelik. Dört sınır: en fazla 16 sistem; 1 yıllık süre, bitişten 30 gün önce ya da sonra yenilenir, yenilemezseniz sisteminizden bir şey silinmez ama güncelleme alamazsınız; yalnızca bireyler içindir, kuruluşlar veya ekipler için değil; kendi kendine destek, destek vakası açılamaz.
İzin verilen kullanım demo, prototip, kalite güvence, küçük üretim ve bulut erişimi. Uyarı: küçük üretim ifadesi şirket üretim sistemleri için kullanabileceğiniz anlamına gelmez; hak bireyseldir ve bir kurum adına kullanılamaz. Ekipler için Developer Subscription for Teams var; uygun koşulları taşıyan Red Hat müşteri kurumlarına satış temsilcisi üzerinden sunulur.
Kursun GCP ana yolu RHEL PAYG image'ı kullanır; orada bu abonelik gerekmez. Kayıtlı sistem 16 sınırından düşer; kullanmadığınız VM'lerin kaydını silin.
Soru: Eğitim verdiğiniz bir sınıfta bu aboneliği kullanmak uygun olur mu? (Sonraki slaytlarda: doğrulanmadı.)
:::

## 28. Red Hat denemeleri: süre, destek, koşul
<!-- type: table -->

*Kaynak: redhat.com/en/products/trials, doğrulama 2026-12-07.*

- Deneme
- Süre
- Destek
- Koşul
- OpenShift Container Platform
- 60 gün
- Kendi kendine
- Hesap, koşulların kabulü; sonra 90 gün bekleme
- OpenShift Virtualization Engine
- Hesap; 90 gün bekleme
- OpenShift Dedicated
- Mevcut Google Cloud hesabı, tek cluster; 90 gün bekleme
- OpenShift on Developer Sandbox
- 30 gün
- Hesap, koşulların kabulü
- Red Hat Enterprise Linux

**Ana mesaj:** Bütün denemeler kendi kendine destekli ve süreli; bitişten sonra 90 gün beklenir.

::: notes
Süre: 2 dk.
Red Hat'in deneme sayfası şu denemeleri listeler: OpenShift Container Platform 60 gün; OpenShift Virtualization Engine 60 gün; OpenShift Dedicated 60 gün, mevcut bir Google Cloud hesabında tek deneme cluster'ı; OpenShift on Developer Sandbox 30 gün; RHEL 60 gün. Hepsi kendi kendine destekli. Daha önce kullandıysanız son bitişten sonra 90 gün beklemek gerekir; Sandbox için bu bekleme koşulu listede yok.
Tarihler ve koşullar sık değişir; ders öncesi haftada yeniden doğrulayın.
Soru: Deneme süreniz etkinleştirme anında başlıyorsa denemeyi ne zaman başlatmalısınız?
:::

## 29. 60 günlük OpenShift değerlendirmesinin yaşam döngüsü
<!-- type: timeline -->

*Resmî öneri: değerlendirme bitmeden cluster'ın abonelik ayarlarını gerçek bir aboneliğe geçirin.*

- Gün 0
- 1 · Başlangıç
- tam metin doğrulanmadı
- Yeni cluster kaydolur; 60 günlük abonelik bağlanır.
- Gün 1-60
- 2 · Kullanım
- Destek vakası açılamaz; dokümantasyon ve bilgi bankası kullanılır.
- Gün 60
- 3 · Bitiş
- doğrulanmadı
- İş yükü sürer mi, güncelleme gelir mi: bulunamadı.
- Bitişten +90 gün
- 4 · Yeniden
- Aynı deneme son bitişten 90 gün sonra yeniden etkinleştirilebilir.

**Ana mesaj:** OpenShift Dedicated denemesi farklıdır: tam aboneliğe geçmezse silinir (doğrulanmadı).

::: notes
Süre: 3 dk.
Developer programının indirme sayfası 60 günlük denemeyi dahili kullanım senaryosu testi için kendi kendine destekli abonelik olarak tanımlar. Cluster Manager belgelerine göre yeni kurulan bir OpenShift cluster'ı Cluster Manager'a kendiliğinden kaydedilir ve 60 günlük değerlendirme aboneliğine bağlanır; bu bilgi resmî sayfanın arama özetinden alındı, sayfa otomatik erişime kapalı olduğu için tam metin doğrulanmadı.
Deneme süresince destek vakası açamazsınız. Süre dolduğunda cluster'ın ve iş yüklerinin çalışmaya devam edip etmediği, güncelleme alıp alamayacağı resmî bir sayfada açıkça bulunamadı; doğrulanmadı. Resmî öneri değerlendirme bitmeden cluster'ın abonelik ayarlarını gerçek bir aboneliğe geçirmek. Aynı deneme son bitişten 90 gün sonra yeniden etkinleştirilebilir.
Uyarı: Red Hat bilgi bankası, OpenShift Dedicated deneme cluster'larının 60 gün sonunda tam aboneliğe geçirilmezse bütün kaynaklarıyla otomatik silindiğini belirtir; makale metni doğrulanmadı. Kursta kullanılmaz.
Soru: Gerçekten bir cluster kuracağımız modül hangisi? Denemeyi neden ona kadar başlatmamalıyız? (M18.)
:::

## 30. Beş site, beş ayrı iş
<!-- type: diagram -->

*Önce "ne arıyorum?" sorusunu sorun; menü adları değişir, soru değişmez.*

- console.redhat.com
- Hybrid Cloud Console
- Cluster listesi, kurulum, oc ve araç indirmeleri, pull secret, OpenShift Local
- access.redhat.com
- Customer Portal
- Bilgi bankası, yaşam döngüsü, destek vakası, abonelik, registry service account
- catalog.redhat.com
- Ecosystem Catalog
- Sertifikalı yazılım ve container image'ları, donanım, bulut sağlayıcıları
- developers.redhat.com
- Red Hat Developer
- Developer programı, RHEL ISO, Developer Sandbox, öğrenme materyalleri
- docs.redhat.com
- Red Hat Documentation
- Ürün belgeleri: OpenShift 4.22 ve 5.0 dahil

**Ana mesaj:** İndirme ve hesap: console · çözüm ve politika: access · sertifikalı mı: catalog.

::: notes
Süre: 4 dk.
Beş site, beş ayrı iş. console.redhat.com Hybrid Cloud Console: OpenShift Cluster Manager burada; cluster listesi, kurulum programı, oc ve diğer araçların indirme sayfası, pull secret, OpenShift Local indirmesi, abonelik ve envanter bilgileri.
access.redhat.com Customer Portal: bilgi bankası makaleleri, ürün indirmeleri, ürün yaşam döngüsü sayfaları, destek vakaları, abonelik yönetimi, registry service account'ları.
catalog.redhat.com Ecosystem Catalog: sertifikalı yazılımlar, container image'ları, sertifikalı donanım ve bulut sağlayıcıları. developers.redhat.com: Developer programı, RHEL ISO, Sandbox. docs.redhat.com: ürün belgeleri.
Pratik kural: bir şeyi indireceksem veya OpenShift ile ilgili hesap işi yapacaksam console; bir sorunun çözümünü ya da politika sayfasını arıyorsam access; bir image'ın veya ürünün sertifikalı olup olmadığını soruyorsam catalog.
Güvenlik: portallarda sağ üstteki hesap menüsü e-postanızı, hesap numaranızı ya da kuruluş kimliğinizi gösterebilir; ekran paylaşımında bu alanları görünür bırakmayın.
Soru: oc istemcisini indirmek için hangi siteye gidersiniz? Peki bir çözüm makalesi için?
:::

## 31. Red Hat registry'leri: hangisi kimlik ister?
<!-- type: diagram -->

*Kaynak: access.redhat.com/articles/RegistryAuthentication, doğrulama 2026-12-07.*

- registry.access.redhat.com
- gerekmez
- Kimlik doğrulamasız Red Hat image'ları; kursta UBI (ubi10/httpd-24, ubi-minimal)
- registry.redhat.io
- gerekir
- Red Hat ürün image'ları ve Operator katalog image'ları; Red Hat girişi veya service account
- registry.connect.redhat.com
- Üçüncü taraf (sertifikalı iş ortağı) image'ları
- quay.io
- pull secret
- OpenShift sürüm (release) image'ları; pull secret'ta kimlik bilgisi bulunur
- Registry service account: paylaşılan ortamda kişisel parola yerine; siz silene kadar geçerlidir (access.redhat.com/terms-based-registry).

**Ana mesaj:** Kimlik doğrulamasız işte registry.access.redhat.com'daki UBI image'larını kullanın.

::: notes
Süre: 3 dk.
Dört registry. registry.access.redhat.com kimlik doğrulaması gerektirmez; kursta kullandığınız UBI image'ları, ubi10/httpd-24 ve ubi10/ubi-minimal, buradan çekilir; M03 ve M04'te kullandınız. registry.redhat.io kimlik doğrulaması ister; Red Hat ürün image'ları ve OpenShift'in Operator katalog image'ları burada. registry.connect.redhat.com de kimlik ister; üçüncü taraf sertifikalı iş ortağı image'ları. quay.io OpenShift'in sürüm image'ları için kullanılır ve pull secret'ta kimlik bilgisi bulunur.
Paylaşılan ortamlarda, örneğin bir OpenShift cluster'ı ya da CI sunucusu, kişisel Red Hat parolanız yerine bir registry service account oluşturulması önerilir. Bu hesaplar siz silene kadar geçerlidir. Kursta ileri modüllerde kullanılacak; bu modülde yalnızca yerini öğreniyorsunuz.
Soru: podman pull registry.redhat.io/... komutu unauthorized verirse ilk ne yaparsınız?
:::

## 32. Pull secret bir paroladır: içeriği ve dört kuralı
<!-- type: diagram -->

*Hesabınıza özel kimlik bilgilerini içeren JSON dosyası; kurulum ve OpenShift Local ister.*

- Örnek çıktı · yalnızca anahtar adları, değer yok
- jq -r '.auths | keys[]' ~/pull-secret.txt
- cloud.openshift.com
- quay.io
- registry.connect.redhat.com
- registry.redhat.io
- cloud.openshift.com: Insights ve telemetri için
- console.redhat.com/openshift/install/pull-secret
- Hiçbir yere girmez
- Repo, sohbet, e-posta, ekran görüntüsü, evidence/
- Ev dizininde, izin 600
- Git çalışma ağacının dışında saklayın
- Ekrana basmayın
- cat ile yazdırmayın; paylaşımda açmayın
- Dosyayı paylaşmayın
- Eğitmen de istemez; hata mesajını paylaşın

**Ana mesaj:** Yardım isterken hata mesajını paylaşın; dosyanın kendisini asla.

::: notes
Süre: 3 dk.
Pull secret, hesabınıza özel kimlik bilgilerini içeren bir JSON dosyası. OpenShift belgelerindeki örneğe göre auths alanında dört adres için kimlik bilgisi var: cloud.openshift.com, quay.io, registry.connect.redhat.com, registry.redhat.io. cloud.openshift.com girdisi cluster'ın Red Hat'e uzaktan sağlık bilgisi, Insights ve telemetri, göndermesi için. Soldaki pencere jq ile auths altındaki anahtar adlarını listeler; kimlik değerlerini ekrana basmaz. Bu bir örnek çıktı; dosyayı cat ile açmak yerine böyle bakarsınız.
Hesapla ücretsiz alınır; nereden: Hybrid Cloud Console'da Cluster Manager'ın pull secret sayfası ve OpenShift Local indirme sayfası; ikisi de giriş ister. Kursta ENV-01'de crc start için gerekir; LAB-05-01'de yalnızca yerini bulursunuz, indirmez, kopyalamazsınız.
Dört kural: bir paroladır, repoya, sohbete, e-postaya, ekran görüntüsüne ve evidence dosyalarına girmez. Ev dizininde izin 600 ile, git çalışma ağacının dışında. cat ile ekrana basmayın. Yardım isterken hata mesajını paylaşın, dosyayı asla; eğitmen de sizden pull secret istemez.
Soru: Ekran görüntüsü alırken pull secret'ın görünmesini nasıl önlersiniz?
:::

## 33. Pull secret sızarsa üç adımda ne yapılır?
<!-- type: flow -->

*Sızdığını düşündüğünüz anda yeni bir pull secret isteyin; eskisinin güvende olduğunu varsaymayın.*

- solutions/6992996
- 1 · Yenileme isteyin
- Bilgi bankası: "How to request pull-secret rotation". Çözüm adımları giriş ister: doğrulanmadı.
- openshift-config
- 2 · Cluster'ı güncelleyin
- openshift-config içindeki pull-secret Secret'ını yalnızca cluster-admin değiştirir (M19).
- pull-secret-file
- 3 · OpenShift Local
- Yeni dosyayı crc config set pull-secret-file ile gösterin; yeniden başlatmada kullanımı doğrulanmalı.

**Ana mesaj:** OKD cluster'ında Red Hat pull secret ile Red Hat'e özgü içerik çekmek Hizmet Koşullarına aykırıdır.

::: notes
Süre: 2 dk.
Red Hat'in bilgi bankasında How to request pull-secret rotation, yani pull secret yenilemesi nasıl istenir, başlıklı bir makale var; adresi access.redhat.com/solutions/6992996. Makalenin sorun bölümü güvenlik nedeniyle yeni bir pull secret gerekmesi durumunu tanımlar; çözüm adımları giriş gerektirdiği için doğrulanmadı. Güvenli varsayım: sızdığını düşündüğünüz anda bu yolu izleyin.
Yeni pull secret'ı aldıktan sonra kendi kurduğunuz cluster'larda da güncelleyin: OpenShift'te cluster genelindeki pull secret, openshift-config namespace'indeki pull-secret Secret'ıdır ve onu yalnızca cluster-admin değiştirir. OpenShift Local'da yeni dosyayı crc config set pull-secret-file ile gösterirsiniz; mevcut instance'ın yeni dosyayı yeniden başlatmada kullanıp kullanmadığı doğrulanmalı.
Takeaway'deki uyarı: OKD SSS'ine göre Red Hat'e özgü içeriği OKD cluster'ında Red Hat pull secret'ınızla çekmek Hizmet Koşullarının ihlalidir.
Soru: Pull secret'ı yanlışlıkla bir git deposuna ittiniz. İlk üç hamleniz ne olur?
:::

## 34. Neyi nereden indirirsiniz? Bu modülde yalnızca yerleri
<!-- type: table -->

- İndirme
- Nereden
- Ne zaman
- RHEL ISO
- developers.redhat.com/products/rhel/download veya Customer Portal indirmeleri
- M01 (isteğe bağlı)
- oc ve kubectl
- Cluster Web Console → ? → Command Line Tools (önerilen); console.redhat.com/openshift/downloads; mirror.openshift.com
- M06
- openshift-install
- console.redhat.com/openshift/install; belirli sürüm için mirror.openshift.com
- M18
- RHCOS görüntüsü
- Kurulum programı bilir: openshift-install coreos print-stream-json
- OpenShift Local (crc)
- console.redhat.com/openshift/create/local; pull secret de burada
- ENV-01
- virtctl
- Console → ? → Command Line Tools; upstream: KubeVirt sürümleri
- M20, M22

**Ana mesaj:** Mimariyi uname -m ile öğrenin: x86_64 veya arm64 / aarch64. İndirme M06'da.

::: notes
Süre: 3 dk.
İndirme haritası. RHEL ISO: developers.redhat.com indirme sayfası ya da Customer Portal; 2026-12-07'de en yeni sürüm RHEL 10.3. oc: cluster'ın Web Console'unda soru işareti, Command Line Tools sayfası, cluster sürümüyle eşleşir, önerilen yol; ayrıca Hybrid Cloud Console indirme sayfası ve mirror.openshift.com. kubectl oc arşivinin içinde gelir.
openshift-install Hybrid Cloud Console'daki Cluster Type sayfasından: altyapıyı, işletim sistemini ve mimariyi seçersiniz. RHCOS dosyalarını kurulum programı kendisi bilir; coreos print-stream-json görüntü adreslerini listeler. OpenShift Local'ı console.redhat.com/openshift/create/local sayfasından indirirsiniz; pull secret de oradadır. virtctl, OpenShift Virtualization kurulu cluster'ın Console'undan ya da upstream KubeVirt sürümlerinden.
İndirme sayfaları işletim sistemi ve mimari sorar; kendi makinenizin mimarisini Linux ve macOS'ta uname -m ile öğrenirsiniz. LAB-05-01'de bunu yapacaksınız ama indirmeyi M06'ya bırakacaksınız.
Soru: Elinizdeki makinenin mimarisi nedir? oc için hangi paket gerekir?
:::

## 35. Software catalog: üç varsayılan Operator kataloğu
<!-- type: diagram -->

*Operator'lar Web Console'daki Ecosystem → Software Catalog üzerinden bulunur ve kurulur.*

- Eski adı OperatorHub; API adlarında ve birçok kaynakta hâlâ geçer. Katalog image'ları openshift-marketplace namespace'indedir.
- redhat-operators
- İçerik: Red Hat'in paketleyip dağıttığı Red Hat ürünleri
- Destek: Red Hat
- Konsol: Red Hat
- certified-operators
- İçerik: Bağımsız yazılım üreticilerinin (ISV) Red Hat ile paketlediği ürünler
- Destek: yazılım üreticisi
- Konsol: Certified
- community-operators
- İçerik: Topluluk deposundaki temsilcilerin bakımını yaptığı yazılımlar
- Destek: resmî destek yok
- Konsol: Community
- Eski belgelerdeki redhat-marketplace kataloğu 4.22 ve 5.0 tablosunda yok; 5.0'da katalog image'ları v5.0 etiketini kullanır.

**Ana mesaj:** Operator kurmak cluster-admin ister; Developer Sandbox'ta Operator kuramazsınız.

::: notes
Süre: 2 dk.
OpenShift'te Operator'ları Web Console'daki software catalog üzerinden bulur ve kurarsınız. Bu arayüz uzun yıllar OperatorHub adıyla anıldı; OpenShift 4.22 ve 5.0 belgelerinde menü yolu Ecosystem, Software Catalog.
Red Hat'in varsayılan tanımladığı üç katalog var, openshift-marketplace namespace'inde: redhat-operators Red Hat ürünleri, desteği Red Hat; certified-operators bağımsız yazılım üreticilerinin Red Hat ile birlikte paketlediği ürünler, desteği üretici; community-operators topluluk Operator'ları, resmî destek yok. Eski belgelerde dördüncü katalog olarak redhat-marketplace geçer; 4.22 ve 5.0 tablosunda yok. 5.0'da varsayılan katalog image'ları cluster sürümüyle eşleşen v5.0 etiketini kullanır.
Operator kurmak cluster-admin yetkisi ister; Developer Sandbox'ta kuramazsınız. Ayrıntı M10'da.
Soru: Bir veritabanı Operator'u bulsanız hangi katalogdan geldiğine göre destek beklentiniz nasıl değişir?
:::

## 36. Ücretsiz mi? Modülün en önemli tablosu
<!-- type: board -->

- Ücretsiz
- bedelsiz
- Red Hat hesabı, Developer programı
- Developer Subscription
- Developer Sandbox (30 gün)
- OpenShift Local indirmesi
- oc, kubectl, virtctl
- UBI image'ları
- Topluluk
- Red Hat desteği yok
- CentOS Stream, Fedora
- AlmaLinux, Rocky Linux
- OKD, FCOS, SCOS
- Upstream Kubernetes
- Upstream KubeVirt
- Değerlendirme
- süreli deneme
- RHEL: 60 gün
- OpenShift (OCP): 60 gün
- OpenShift Virt. Engine: 60 gün
- OpenShift Dedicated: 60 gün
- Windows Server 2025: 180 gün
- Abonelik
- abonelik gerekir
- RHEL (ticari)
- OCP, OKE, Platform Plus
- OpenShift Virtualization
- registry.redhat.io: Red Hat girişi
- Ücretli hizmet
- bulut faturası
- ROSA: hizmet + AWS ücreti
- ARO: Azure faturasına eklenir
- Kursun GCP lab VM'i

**Ana mesaj:** Doğrulama 2026-12-07; koşullar değişir, ders öncesi haftada yeniden doğrulayın.

::: notes
Süre: 5 dk.
Bu tablo modülün en önemli çıktısı. Beş kategori: ücretsiz, topluluk, değerlendirme, abonelik, ücretli hizmet.
Ücretsiz: Red Hat hesabı ve Developer programı; Developer Subscription for Individuals, ama yalnızca bireyler, 16 sistem, 1 yıl; Developer Sandbox 30 gün, kredi kartı yok; OpenShift Local indirmesi, Developer üyeliği ve pull secret ister; oc, kubectl ve virtctl; UBI image'ları kimlik doğrulamasız çekilir.
Topluluk: CentOS Stream, Fedora, AlmaLinux, Rocky Linux; OKD, Fedora CoreOS, SCOS; upstream Kubernetes ve KubeVirt. AlmaLinux ve Rocky RHEL ile uyumlu topluluk dağıtımlarıdır; Red Hat ürünü değildir. Değerlendirme: RHEL, OpenShift, OVE ve OpenShift Dedicated 60 gün; OpenShift bitişteki davranış doğrulanmadı; Windows Server 2025 değerlendirmesi Microsoft'tan, 180 gün.
Abonelik: ticari RHEL; OCP, OKE, Platform Plus; OpenShift Virtualization ayrı ürün değil, bu aboneliklere dahil. Ücretli hizmet: ROSA, ARO ve kursun GCP lab VM'i. RHV 4.4 bu tabloda yok çünkü ömrünü tamamladı: ömür sonu 2026-08-31.
Soru: Bu beş sütunda sizin kursta kullanacağınız kaynaklar hangileri?
:::

## 37. LAB-05-01 — Red Hat Portallarında Yön Bulma
<!-- type: lab -->

- LAB-05-01
- Red Hat Portallarında Yön Bulma
- Süre
- 25 dk (+10 dk challenge)
- Ortam
- Tarayıcı; terminal yalnızca 1. adım
- Yetki
- Kişisel Red Hat hesabı
- Tür
- Rehberli
- Bu labda
- Çalışma tablosunu ve mimari bilgisini hazırlayın
- Console: oc, OpenShift Local, kurulum programı
- Pull secret'ın yerini bulun: indirmeden
- Customer Portal: yaşam döngüsü, service account, abonelikler
- Ecosystem Catalog ve Red Hat Developer
- Gizlilik kontrolü: hesap bilgisini gizleyin
- Başarı ölçütü: 11 satırlık "nerede ne var" tablosu dolu; pull secret indirilmedi, kopyalanmadı; ekranda hesap bilgisi yok.

**Ana mesaj:** 11 satırlık "nerede ne var" tablosu dolu; pull secret indirilmedi, kopyalanmadı; ekranda hesap bilgisi yok.

::: notes
Süre: 25 dk.
Lab dosyası: labs/LAB-05-01-redhat-portals-tour.md. Dört sitede on bir sayfa bulacak ve kendi nerede ne var tablonuzu dolduracaksınız. Hiçbir şey indirmez, hiçbir kaynak oluşturmazsınız; pull secret'ın yalnızca yerini bulursunuz.
Hazırlık 3 dakika, uygulama 20 dakika, temizlik 2 dakika. Menü adları ve adresler sık değişir; tablodaki adresleri gerçek hesapla kontrol edin.
Eğitmen notu: en sık hata pull secret'ı indirmek ya da ekran görüntüsünde hesap bilgisini bırakmak; ikisini de baştan söyleyin. Kurumsal hesabı olan öğrenci başka şirketin aboneliklerini görebilir; kişisel hesap önerin.
Soru: Bir image'ın sertifikalı olup olmadığını nerede ararsınız? Bir çözüm makalesini? oc'u nereden indirirsiniz?
:::

## 38. Maliyet dürüstlüğü: neyi ücretsiz yaparsınız?
<!-- type: compare -->

*Fiyat vermiyoruz; yalnızca ücretsiz, abonelik veya bulut faturası düzeyinde konuşuyoruz.*

- Ücretsiz yol · Seviye 0-1
- Hesap ve Sandbox
- Red Hat hesabı, Developer Sandbox (ENV-00)
- Kendi bilgisayarınız
- Podman + kind (ENV-02); yetiyorsa OpenShift Local
- Her öğrenci kendisi
- Kendi hesabı, kendi Sandbox'ı, kendi pull secret'ı
- Sonuç
- Seviye 0 ve 1 ücretsiz yollarla tamamlanabilir
- Ücretli veya dikkat
- GCP VM (ENV-01 B)
- Makine, RHEL PAYG lisansı, disk faturalanır; işiniz bitince durdurun
- ROSA ve ARO
- Kursta yalnızca anlatılır; bütçe sıfır
- 60 günlük deneme
- Erken başlatmayın; M18'e kadar bekleyin
- Sınıf kullanımı
- Bireysel haklar; ücretli eğitimde kullanım doğrulanmadı
- vs

**Ana mesaj:** Ücretli kaynak açmadan önce izin alın; kursun varsayılan bulut bütçesi sıfırdır.

::: notes
Süre: 2 dk.
Seviye 0 ve Seviye 1 içeriği ücretsiz yollarla tamamlanabilir: Red Hat hesabı, Developer Sandbox, kendi bilgisayarınızda Podman ve kind, bilgisayarınız yetiyorsa OpenShift Local.
Kursun prova ortamı olan GCP VM'i ücretlidir: makine saatlik, RHEL PAYG lisansı saatlik, disk aylık faturalanır; ENV-01 kılavuzunda maliyet bölümü var. Tam OpenShift kurulumu M18, çok node'lu cluster'lar, OpenShift Virtualization M21-M26 ve bulut lablarında ücretli kaynak ya da güçlü fiziksel makine gerekebilir; ilgili modüllerde maliyet uyarısı ve onay adımıyla gelecek. ROSA ve ARO yalnızca anlatılır.
Sınıf kullanımı: Developer Subscription, Sandbox ve OpenShift denemeleri bireysel haklardır; koşullar eğitim veya sınıf kullanımını açıkça ele almaz. Bu yüzden her öğrenci kendi hesabını, Sandbox'ını ve pull secret'ını kullanır; eğitmen kendi hesabını öğrencilerle paylaşmaz. Ücretli, eğitmen eşliğinde bir eğitimde kullanımın koşullara uygunluğu doğrulanmadı.
Soru: Sınıfta tek bir pull secret'ı herkesle paylaşmak neden kabul edilmez?
:::

## 39. Sorun giderme: hesap ve Sandbox
<!-- type: table -->

- Belirti
- Olası neden
- Çözüm
- Doğrulama e-postası gelmiyor
- Spam klasörü, kurumsal filtre, yanlış adres
- Bekleyip yeniden gönderin; kişisel e-posta kullanın
- Sandbox etkinleşmiyor, SMS gelmiyor
- Yanlış ülke kodu, başta fazladan 0
- +90 seçin; numarayı 0 olmadan girin
- Sandbox "expired" diyor
- 30 gün doldu
- Yeni deneme başlatın; manifest'ler dosyada durur
- Başka şirketin adı görünüyor
- Hesap kurumsal organizasyona bağlı
- Kişisel e-postayla ayrı hesap açın
- Developer Subscription görünmüyor
- Katılım tamamlanmadı veya hesap kurumsal
- RHEL indirme sayfasından katılımı tamamlayın
- İpucu: önce e-posta, ülke kodu ve kurumsal organizasyon bilgisini kontrol edin.

**Ana mesaj:** Hesap sorunlarının çoğu e-posta ve telefon biçiminden veya kurumsal hesaptan çıkar.

::: notes
Süre: 1 dk.
Beş sık hesap sorunu. E-posta gelmiyorsa spam klasörüne ve kayıtlı adrese bakın. Sandbox SMS gelmiyorsa ülke kodunu ve numaranın başında fazladan sıfır olup olmadığını kontrol edin; Türkiye için artı doksan seçip numarayı sıfırsız girin; sorun sürerse Sandbox SSS sayfası. Sandbox expired diyorsa 30 gün dolmuştur; yeni deneme başlatın, manifest'leriniz dosyada durduğu sürece birkaç dakikalık iştir. Başka şirketin adını görüyorsanız hesap kurumsal organizasyona bağlıdır.
Soru: Bu beş sorundan hangisiyle karşılaştınız?
:::

## 40. Sorun giderme: pull secret, registry, yetki
<!-- type: table -->

- Belirti
- Olası neden
- Çözüm
- Pull secret sayfası açılmıyor
- Giriş yok, oturum bitti, kurumsal yetki kısıtı
- Çıkış yapıp girin; kişisel hesabı deneyin
- crc start pull secret'ı reddediyor
- Dosya eksik kopyalandı, JSON bozuk
- Yeniden indirin; içeriği ekrana basmayın
- registry.redhat.io: unauthorized
- Bu registry kimlik doğrulama ister
- podman login yapın veya registry.access.redhat.com UBI kullanın
- Sandbox'ta Forbidden
- Cluster geneli yetki isteyen işlem
- Beklenen davranış: yalnızca kendi projenizde çalışırsınız
- Hata mesajını paylaşın; pull secret içeriğini, token'ı ve parolayı asla paylaşmayın.

**Ana mesaj:** Forbidden bir hata değil, Sandbox'ın doğal sınırıdır; node ve Operator için ENV-01 gerekir.

::: notes
Süre: 1 dk.
Pull secret sayfası açılmıyorsa giriş yapılmamış, oturum bitmiş ya da kurumsal hesapta yetki kısıtı olabilir. crc start pull secret'ı reddediyorsa dosya eksik kopyalanmış ya da JSON bozuk olabilir; ENV-01 kılavuzunun F.2 adımındaki python3 denetimini kullanın ve içeriği ekrana basmayın. registry.redhat.io unauthorized veriyorsa bu registry kimlik doğrulaması ister; podman login yapın ya da kimliksiz iş için registry.access.redhat.com'daki UBI image'larını kullanın. Sandbox'ta Forbidden, cluster geneli yetki isteyen bir işlemde beklenen davranış.
Soru: Sandbox'ta bir node'u listelemeyi denesek ne olur, neden?
:::

## 41. Toplantıdaki üç soru: OKD, ROSA ve VM'ler
<!-- type: cards -->

*Orta ölçekli bir şirketin altyapı ekibi container platformu seçmek için görüş istiyor.*

- OKD ücretsiz; neden OpenShift?
- Aynı kod tabanı; OKD'de destek hattı yok, node'da SCOS var. Üretimde destek ve EUS gerekiyorsa OpenShift.
- Kendi veri merkezi mi, ROSA mı?
- Kendiniz işletirseniz kontrol sizde. ROSA veya ARO'da cluster'ı Red Hat ve bulut sağlayıcısı işletir.
- VM'ler de taşınır mı?
- OpenShift Virtualization OpenShift aboneliğine dahil. Yalnızca VM için OVE. RHV'de konu zorunluluktur.
- Lab, eğitim: OKD
- Destekli üretim: OpenShift
- Tam kontrol: kendi yönetim
- Az ekip yükü: ROSA, ARO
- Container + VM: OCP
- Yalnızca VM: OVE
- RHV: taşıma zorunlu

**Ana mesaj:** Doğru seçim "hangisi en iyi" ile değil, bu kurumun cevaplarıyla yapılır.

::: notes
Süre: 3 dk.
Durum: orta ölçekli bir şirketin altyapı ekibi container platformu seçmek için sizden görüş istiyor. Toplantıda üç soru var.
Bir: OKD ücretsiz, OpenShift'e neden para verelim? İkisi aynı kod tabanına dayanır ama OKD topluluk destekli: destek hattı yok, düğümlerde SCOS çalışır, sürüm takvimi topluluğa bağlı, Red Hat'e özgü Operator içeriğini Red Hat pull secret'ı ile kullanmak koşullara aykırı. Laboratuvar, eğitim ve topluluğa katkı için OKD; destekli üretim için OpenShift.
İki: kendi veri merkezi mi, ROSA gibi yönetilen hizmet mi? Kendiniz işletirseniz kurulum, güncelleme, yedekleme ve izleme sizin; veri ve donanım kontrolü sizde. ROSA veya ARO'da hizmet ve altyapı ücreti ödersiniz ama 7/24 platform ekibi ihtiyacı azalır.
Üç: VMware lisans yenilemesi yaklaşıyor, VM'ler de taşınabilir mi? OpenShift Virtualization ayrı ürün değil, aboneliğe dahil; yalnızca VM için OVE paketi var. RHV kullanan kurum için ise konu seçim değil zorunluluk.
Soru: Bu üç sorudan hangisinin cevabı sizin kurumunuzda en belirsiz?
:::

## 42. Ürün seçimi dört soruyla başlar
<!-- type: diagram -->

*Aynı dört etken OKD-OpenShift ve kendi-yönetilen kararlarında tekrar eder.*

- Destek
- Destek hattı, EUS ve yaşam döngüsü gerekli mi?
- Sertifika ve uyum
- Sertifikalı yazılım, denetim ve uyumluluk?
- İşletim
- Ekip büyüklüğü; kim 7/24 işletecek?
- Veri ve bağlantı
- Veri nerede durmalı; gecikme, bulut taahhüdü?
- Bu kurum için hangi ürün ve hangi işletim biçimi?
- Laboratuvar, eğitim, topluluk → OKD
- Destekli üretim → OpenShift
- İşletim yükünü azaltma → ROSA veya ARO

**Ana mesaj:** Tek cümle: destek, işletim sorumluluğu, veri konumu ve maliyet sorularının cevabı seçer.

::: notes
Süre: 2 dk.
Karar çerçevesi dört etken: destek ve yaşam döngüsü, sertifikalı yazılım ve uyumluluk, işletim kapasitesi yani ekip büyüklüğü, veri konumu ve bağlantı gereksinimleri. OKD-OpenShift kararında ilk iki etken ağır basar: üretimde destek ve EUS ihtiyacı, sertifikalı yazılım, denetim ve uyumluluk. Kendi veri merkezi ya da yönetilen hizmet kararında son ikisi: ekibin büyüklüğü, verinin nerede durması gerektiği, mevcut bulut taahhütleri, ağ gecikmesi.
Alttaki üç etiket ders notunun sonuçları: laboratuvar, eğitim ve topluluğa katkı için OKD; destekli üretim için OpenShift; işletim yükünü azaltmak için ROSA veya ARO.
Kök nokta: doğru ürünü seçmek hangisi en iyi sorusuyla değil, bu kurum için cevaplarla yapılır. LAB-05-03'te bu düşünme biçimini üç senaryoda uygulayacaksınız.
Soru: Kendi kurumunuzda bu dört sorunun cevabı nedir?
:::

## 43. Üç senaryo, üç karar
<!-- type: cards -->

*Her senaryo için ürün veya ortam seçin; en az iki gerekçe ve bir risk yazın.*

- Bütçesiz öğrenci
- Elif: 8 GB RAM'li dizüstü, kredi kartı yok. İki ayda Deployment, Service, Route ve build öğrenmek istiyor.
- VMware'den çıkan kurum
- Veri merkezinde 150 Linux ve 20 Windows VM. Destek şart, veri dışarı çıkmamalı; yeni uygulamalar da container.
- AWS'deki girişim
- Altı kişi, tamamı AWS'de, platform yöneticisi yok, gece nöbeti yok. Üç ayda canlıya çıkmalı.
- Seçenek örnekleri
- Developer Sandbox
- OpenShift Local
- Podman + kind
- OpenShift Virtualization
- OVE paketi
- RHV 4.4 (ömrü bitti)
- ROSA
- Kendi yönettiğiniz OCP
- OKD

**Ana mesaj:** Tek doğru cevap yok; değerlendirilen şey gerekçelerinizin doğruluğu ve tutarlılığı.

::: notes
Süre: 2 dk.
LAB-05-03'ün üç senaryosu. Elif: 8 GB RAM'li, 4 çekirdekli dizüstü, kredi kartı yok; iki ayda OpenShift'te uygulama dağıtmayı öğrenmek ve CV'sine proje eklemek istiyor. Lojistik şirketi: kendi veri merkezinde yaklaşık 150 Linux ve 20 Windows sanal makinesi, hepsi VMware'de, lisans yenilemesi 18 ay sonra; destek şart, veri dışarı çıkmamalı. Altı kişilik girişim: bütün altyapı AWS'de, ekipte platform yöneticisi yok, üç ayda ilk müşteriye canlı hizmet, gece nöbeti tutacak kimse yok.
Kurallar: yalnızca ders notunda doğrulanmış koşulları kullanın; emin olmadığınız koşulu doğrulanmalı diye işaretleyin; fiyat yazmayın.
Soru: Hangi senaryo ilk bakışta en kolay görünüyor? Neden yanıltıcı olabilir?
:::

## 44. LAB-05-03 — Vaka Çalışması: Hangi Ürün, Hangi Ortam?
<!-- type: lab -->

- LAB-05-03
- Vaka Çalışması: Hangi Ürün, Hangi Ortam?
- Süre
- 15 dk (+10 dk challenge)
- Ortam
- Kâğıt veya Markdown dosyası
- Yetki
- Gerekmez
- Tür
- Challenge: karar çalışması
- Bu labda
- decision-note.md şablonunu oluşturun
- Senaryo 1: bütçesiz öğrenci, 8 GB dizüstü
- Senaryo 2: VMware'den çıkan kurum
- Senaryo 3: AWS'de hızlı başlayan girişim
- Her senaryoda 2 gerekçe, 1 risk, seçilmeyen seçenek
- Başarı ölçütü: Her senaryoda en az iki gerekçe ve bir risk var; fiyat yok; doğrulanmamış koşullar işaretli; notta sır yok.

**Ana mesaj:** Her senaryoda en az iki gerekçe ve bir risk var; fiyat yok; doğrulanmamış koşullar işaretli; notta sır yok.

::: notes
Süre: 15 dk.
Lab dosyası: labs/LAB-05-03-product-selection-case-study.md. Okuma 3 dakika, yazma 10 dakika, kendi kendini kontrol 2 dakika; süreler tahminidir, ölçülmemiştir. Bireysel ya da 2-3 kişilik gruplarla çalışın. Ortam gerekmez.
Her senaryonun altında doğrulanmış bilgiler listelenmiş; dışında bir koşul kullanırsanız kaynağını yazın. Notta hesap bilgisi, e-posta ya da sır olmamalı.
Eğitmen notu: önce herkes kendi notunu yazsın, sonra gruplar seçimlerini karşılaştırsın. Ürün adlarının doğru kullanılmasına bakın: OKD'ye OpenShift'in deneme sürümü demek, OpenShift Virtualization'a ayrı ürün demek gibi hatalar sık görülür.
Soru: Seçmediğiniz seçeneği neden seçmediniz? Bu cümle gerekçenizi güçlendiriyor mu?
:::

## 45. Mini proje — Kişisel ürün haritanız
<!-- type: lab -->

- Mini proje
- Kişisel ürün haritanız
- Teslim
- ~/m05/urun-haritam.md
- Ölçüt
- Doğruluk · eksiksizlik · sır yok
- Bu labda
- Ürün aileleri: OS, paketler, hizmetler, sanallaştırma, ortamlar
- Her Red Hat ürünü için upstream karşılığı
- Kullanacağınız ücretsiz kaynaklar ve nedeni
- Tamamladığınız hesap adımları: yalnızca durum ve tarih
- En çok karıştırdığınız iki ürün ve fark
- Başarı ölçütü: Beş madde var; çiftler doğru; haritada e-posta, hesap numarası, telefon, pull secret, token, parola yok.

**Ana mesaj:** Beş madde var; çiftler doğru; haritada e-posta, hesap numarası, telefon, pull secret, token, parola yok.

::: notes
Süre: 3 dk.
Kendi sözcüklerinizle tek sayfalık bir ürün haritası hazırlayın; Markdown dosyası ya da elle çizilmiş şemanın fotoğrafı. Beş madde: ürün aileleri, her Red Hat ürünü için upstream karşılığı, kullanacağınız ücretsiz kaynaklar ve nedeni, tamamladığınız hesap ve abonelik adımları, en çok karıştırdığınız iki ürün ve aralarındaki fark.
Değerlendirme ölçütleri: doğruluk, eksiksizlik ve sır içermeme. Sır içeren bir harita içeriği ne kadar iyi olursa olsun geçmez: e-posta, hesap numarası, telefon, pull secret, token ve parola olmamalı.
Soru: Haritanızda hangi iki ürünü en çok karıştırıyorsunuz?
:::

## 46. Tartışma ve mülakat soruları: sınıfla birlikte
<!-- type: cards -->

- Neden para?
- Kubernetes ücretsizken kurum neden OpenShift'e para öder?
- OKD farkı
- OKD ile OpenShift arasındaki fark nedir?
- ROSA sorumluluğu
- ROSA ile kendi kurduğunuz OpenShift'te kim neyden sorumlu?
- Root yok
- OpenShift'te container'lar neden root olarak çalışmaz?
- Sızıntı
- Pull secret sızarsa ne yaparsınız?
- Ücretsiz mi?
- Bir ürün için ücretsiz, abonelik, deneme veya topluluk der misiniz?

**Ana mesaj:** Önce kendiniz yazın, sonra ikili konuşun; bilmiyorsanız ilgili slayta dönün: hepsi bu destede.

::: notes
Süre: 3 dk.
Altı soru, hepsi bir hedefe bağlı. Kubernetes ücretsizken neden OpenShift: abonelik, destek, yaşam döngüsü, sertifikasyon ve hazır platform bileşenleri. OKD ve OpenShift: aynı kod tabanı ama topluluk desteği, SCOS, ayrı takvim. ROSA ve kendi kurulum: işletim sorumluluğu. Root yok: restricted-v2 ve rastgele UID. Pull secret sızarsa: yenileme isteği, cluster'daki secret'ı güncelleme, adımlar doğrulanmadı. Ücretsiz mi: beş kategori.
Quiz: quiz.md ürün-tanım eşleştirme, upstream-ürün çiftleri, hangisi OpenShift'e özgü, bu ücretsiz mi sınıflandırması, hangi portalda bulunur, pull secret senaryosu ve kısa ürün seçimi içerecek; hazırlanıyor.
Soru: Hangi soru en çok tartışma çıkardı? Bir sonraki dersin başında o konuya dönün.
:::

## 47. Özet: M05'te neler öğrendik?
<!-- type: closing -->

- Upstream → ürün: Fedora → RHEL, SCOS → RHCOS, KubeVirt → OpenShift Virtualization
- OpenShift ailesi: OKE, OCP, Platform Plus, OVE; yönetilen ROSA, ARO, OpenShift Dedicated
- Kubernetes + platform: Web Console, oc, Project, Route, SCC restricted-v2, OAuth, izleme
- Hesap, deneme, portal, registry ve pull secret; "ücretsiz mi?" beş kategori
- Doğrulanmayanlar işaretli: FCOS bağı, deneme bitişi, pull secret yenileme adımları
- Sıradaki: quiz.md, cheatsheet.md ve M06: oc ve Web Console.

::: notes
Süre: 2 dk.
Bugün bir harita çizdik. Topluluk projeleri Red Hat ürünlerine dönüşür: Fedora'dan RHEL'e, SCOS ve RHCOS, OKD ve OpenShift, KubeVirt'ten OpenShift Virtualization'a. OpenShift ailesi kendi yönettiğiniz dört paket ve yönetilen hizmetlerden oluşur. OpenShift, Kubernetes'in üstüne platform kurar; manifest'leriniz aynen çalışır ama container root olmayan rastgele UID ile çalışır. Hesap, deneme, portal, registry ve pull secret konularında yeri ve güvenli kullanımı öğrendik; ücretsiz mi sorusu beş kategoriyle cevaplanır.
Doğrulanmayan noktalar işaretli: FCOS-RHCOS bağı, deneme bitişindeki davranış, pull secret yenileme adımları, OpenShift Dedicated ve IBM Cloud faturalaması, Sandbox verisinin silinme zamanı, sınıf kullanımı.
Durum: bu materyal DOCUMENTED aşamasında; lablar henüz sahibi tarafından çalıştırılıp doğrulanmadı.
Soru: Bu modülden yarın işinizde kullanacağınız tek şey ne?
:::

## 48. Kaynaklar
<!-- type: table -->

- Konu
- Kaynak
- Ne için
- OpenShift ürün paketleri
- docs.redhat.com ve openshift-docs (welcome/openshift-editions)
- OKE, OCP, Platform Plus, OVE; yönetilen hizmetler
- Yaşam döngüsü
- access.redhat.com/product-life-cycles
- RHV 4.4 tarihleri, ürün adları
- OKD
- okd.io ve okd.io/docs/project/scos-migration-faq
- Sürümler, SCOS, pull secret koşulu
- Hesap ve denemeler
- developers.redhat.com; redhat.com/en/products/trials
- Developer Subscription, Sandbox, denemeler
- Registry ve pull secret
- access.redhat.com/articles/RegistryAuthentication
- Registry'ler, service account
- Ders notu
- M05 README, bölüm 15
- Tam liste; doğrulama 2026-12-07
- Doğrulama 2026-12-07: ürün adları, koşullar ve adresler sık değişir; ders öncesi haftada yeniden doğrulayın.

**Ana mesaj:** Birincil kaynak resmî belgelerdir; doğrulanmamış noktalar ders notunda işaretlidir.

::: notes
Süre: 1 dk.
Kaynakların tam listesi ders notunun 15. bölümünde ve docs/references.md dosyasının M05 bölümünde. Doğrulama tarihi 2026-12-07. docs.redhat.com otomatik erişimde HTTP 403 döndürdüğü için OpenShift belge içerikleri openshift-docs deposunun enterprise-4.22 ve enterprise-5.0 dallarından doğrulandı.
Birincil kaynak resmî belgelerdir; blog ve forumlar yalnızca ek kaynak. Ürün adları, abonelik koşulları ve adresler sık değişir; ders öncesi haftada yeniden doğrulayın.
Soru: Takıldığınızda ilk hangi kaynağa bakacaksınız?
:::
