# M00 — Kursa Giriş ve Çalışma Ortamı: Slayt Metni ve Konuşmacı Notları

M00 destesinin (`M00-course-intro-setup.pptx`) slayt metinleri ve konuşmacı notları.

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. Kursa Giriş ve Çalışma Ortamı
<!-- type: cover -->

- MODÜL 00 · SEVİYE 0 — ÖN HAZIRLIK
- Kurs nasıl işler, bilgisayarınız ne durumda ve bütün lablarda kullanılacak araçlar nasıl kurulur?
- Süre
- Anlatım ~90 dk + lab ~115 dk
- Ön koşul
- Yok; temel bilgisayar kullanımı yeterli
- Çıktı
- "Hazırım" kontrol listesi (START_HERE.md)
- Hesaplar
- GitHub · Red Hat · Developer Sandbox
- Container
- Podman · linux-lab
- Sürüm kontrolü
- Git · kişisel not reposu
- Terminal ve editör
- shell · UTF-8 · LF · boşluk
- Bilgisayarınız
- işletim sistemi · CPU · RAM · disk

::: notes
Süre: 2 dk.
Kursun ilk modülüne hoş geldiniz. Bu modülde OpenShift'e henüz dokunmuyoruz; bütün kurs boyunca kullanacağımız zemini hazırlıyoruz.
Sağdaki katmanlar bugün aşağıdan yukarı kuracağımız şeyler: önce bilgisayarınızı tanıyacağız, sonra terminal ve editör, Git, Podman ve en üstte hesaplar.
Modülün sonunda START_HERE.md dosyasındaki "Hazırım" listesinin M00 maddeleri tamamlanmış olacak.
Soru: Bilgisayarınızda bugün terminal açıp bir komut çalıştırdığınız oluyor mu?
:::

## 2. Bu modülde neler öğreneceğiz?
<!-- type: cards -->

- Kursun haritası
- Seviyeler, modül akışı, repo düzeni ve kimlikler. (H1)
- Bilgisayarınızı tanıma
- Beş bilgiyi salt-okunur komutlarla bulup ortam seçme. (H2)
- Terminal, editör ve Git
- Kurulum; Git kimliği ve varsayılan dal ayarı. (H3)
- İlk commit
- Repo klonlama, commit oluşturma, GitHub'a gönderme. (H4)
- Red Hat ve Sandbox
- Ücretsiz hesap ve Developer Sandbox etkinleştirme. (H5)
- Podman ve linux-lab
- Test container'ı ve M01–M02'nin ortak Linux'u. (H6)

**Ana mesaj:** Kurallar baştan: bütçe sıfır, sırlar repoya girmez, önce oku sonra çalıştır. (H7)

::: notes
Süre: 2 dk.
Yedi öğrenme hedefimiz var. Altısı ekrandaki kartlarda, yedincisi alt satırda: lab güvenliği ve maliyet kuralları.
Her hedefin yanında H1, H2 gibi bir kısa ad var. Quizdeki sorular ve mini projenin ölçütleri bu adlara bağlı; neyi neden ölçtüğümüz böylece izlenebiliyor.
Soru: Bu altı karttan hangisini daha önce yaptınız, hangisi sizin için tamamen yeni?
:::

## 3. Yedi bölüm, beş lab
<!-- type: chevrons -->

*Her bölüm kısa bir anlatımla başlar ve bir uygulamayla biter.*

- Kurs haritası
- Tartışma: giriş noktanız
- Bilgisayar
- LAB-00-01
- Terminal ve editör
- LAB-00-02
- Git ve GitHub
- Demo + LAB-00-03
- Red Hat ve Sandbox
- LAB-00-04
- Podman ve kurallar
- LAB-00-05
- Hazırım
- Mini proje, quiz

**Ana mesaj:** Anlatım ~90 dakika, lab ~115 dakika: zamanın çoğu klavyede geçer.

::: notes
Süre: 1 dk.
Yedi bölüm var ve her birinin sonunda bir etkinlik bulunuyor. İlk bölüm bir tartışmayla, son bölüm mini proje ve quizle bitiyor; aradaki beş bölümün her biri bir labla kapanıyor.
Kurulum içeren lablarda indirme süreleri değişkendir. Sınıfta indirmeleri ders öncesinde başlatmak zaman kazandırır.
:::

## 4. Kurs haritası ve çalışma yöntemi
<!-- type: section -->

- BÖLÜM 01
- Kurs nasıl kurgulandı, materyal nasıl okunur, repo nasıl kullanılır?
- Beş seviye ve altı adımlı modül akışı
- Profiller ve giriş noktaları
- Lab okuma kuralları
- Takılınca izlenecek sıra
- Repo haritası, kimlikler, kanıt

::: notes
Süre: 1 dk.
Birinci bölümde kursun kendisini tanıyoruz. Materyali doğru okumayı bilmek, sonraki bütün labları hızlandırıyor.
Soru: Bu kursa hangi profilden geliyorsunuz ve kursun sonunda ne yapabilmek istiyorsunuz?
:::

## 5. Beş seviye, her biri bir capstone ile kapanır
<!-- type: ladder -->

*Her seviye bir öncekinin üzerine kurulur; atlanan basamak sonraki lablarda eksik olarak döner.*

- Seviye 0 · M00–M04
- Ön hazırlık
- Terminal, container image'ı, temel Kubernetes YAML'ı · CAP-00
- Seviye 1 · M05–M08
- Başlangıç
- OpenShift'te uygulama dağıtma, yayımlama, sorun giderme · CAP-01
- Seviye 2 · M09–M19
- Orta / Yönetici
- Küme yönetimi, ağ, depolama, sıfırdan kurulum · CAP-02
- Seviye 3 · M20–M31
- İleri
- OpenShift Virtualization, otomasyon, CI/CD, GitOps · CAP-03
- Seviye 4 · M32–M37
- Uzman
- Ölçekleme, güvenlik, gözlem, yedekleme ve kurtarma · CAP-04

**Ana mesaj:** Bugün en alttaki basamağın ilk adımındayız.

::: notes
Süre: 2 dk.
Kurs beş seviyeden oluşuyor. Her seviyenin sonunda bir capstone, yani o seviyenin bütün becerilerini birleştiren bir bitirme projesi var.
Seviye 0'da OpenShift yok: Linux, ağ, container ve Kubernetes temeli. Bu temel olmadan OpenShift'teki hataların çoğu anlaşılmıyor.
Soru: Sizin hedefiniz hangi seviye?
:::

## 6. Her modül aynı altı adımı izler
<!-- type: chevrons -->

- Kavram
- Slaytlar ve ders notu (README.md)
- Demo
- Konu canlı gösterilir
- Rehberli lab
- Her komutu açıklanmış, adım adım
- Challenge
- Yönlendirmesiz ek görev; yalnızca ipucu
- Quiz
- Kısa ölçme (quiz.md)
- Mini proje
- Modülü birleştiren küçük görev

**Ana mesaj:** Anlat, göster, yaptır, zorla, ölç, birleştir.

::: notes
Süre: 2 dk.
Bütün modüller bu ritmi izliyor. Kendi başınıza çalışıyorsanız demo adımının yerine ders notundaki örnekleri kendiniz çalıştırırsınız.
Challenge rehberli labdan sonra gelir: önce yolu birlikte yürürüz, sonra aynı yolu yardımsız yürürsünüz. Çözümler eğitmen notlarında.
Soru: Challenge'da takılırsanız ilk nereye bakarsınız? Birkaç slayt sonra bunun bir sırası olduğunu göreceğiz.
:::

## 7. Herkes aynı yerden başlamaz
<!-- type: table -->

*M00'ı her profil yapar: bütün labların dayandığı ortam burada hazırlanır.*

- Profil
- Önerilen giriş
- Hedef
- P1 — Yeni başlayan
- Seviye 0
- Seviye 1–2
- P2 — Yazılım geliştirici
- Seviye 0 (hızlı) veya Seviye 1
- Seviye 1, sonra M28–M30
- P3 — Sistem / ağ yöneticisi
- M03'ten itibaren
- Seviye 2–3
- P4 — Sanallaştırma yöneticisi
- Seviye 1 (hızlı), Seviye 2
- Seviye 3
- P5 — DevOps / platform mühendisi
- Seviye 2
- Seviye 3–4

**Ana mesaj:** Giriş noktası profile göre değişir; M00 herkes için ortaktır.

::: notes
Süre: 2 dk.
Profilinizi seçin ve hedef seviyenizi not edin. Sistem yöneticisiyseniz M01 ve M02'yi hızlı geçebilirsiniz, ama labların doğrulama adımlarını yine de yapın.
Sınıfta bu tablo, gruplama ve tempo için de kullanılıyor.
Soru: Kendinizi hangi profile yakın görüyorsunuz?
:::

## 8. Lab nasıl okunur?
<!-- type: diagram -->

*Komut blokları kopyalanmaya hazırdır; başlarında $ yoktur.*

- shell — üç işletim sisteminde aynı
- # Git sürümünü göster
- git --version
- # Podman ile test container'ı
- podman run --rm quay.io/podman/hello
- Örnek çıktı
- git version 2.x.y
- Örnek çıktı birebir eşleşmez: sürüm, tarih ve adlar değişir.
- shell
- Windows, macOS, Linux: üçünde de aynen çalışır
- bash
- yalnızca macOS / Linux
- powershell
- yalnızca Windows
- text
- komut değil: örnek çıktı ya da dosya içeriği
- Uyarı kutuları: beş tür, beş anlam
- Not
- ek bilgi
- İpucu
- kısayol
- Dikkat
- sık hata
- Uyarı (maliyet)
- ücretli
- Uyarı (yıkıcı)
- kalıcı siler

**Ana mesaj:** Komut kopyalanmadan önce okunur: ne yaptığı anlaşılmayan komut çalıştırılmaz.

::: notes
Süre: 3 dk.
Lablarda üç tür kod bloğu göreceksiniz. shell bloğu üç işletim sisteminde de aynen çalışır. bash bloğu yalnızca macOS ve Linux içindir, powershell bloğu yalnızca Windows içindir. text bloğu ise komut değildir; örnek çıktı ya da dosya içeriğidir, kopyalayıp çalıştırmayın.
Komutların başında dolar işareti yok; böylece doğrudan kopyalayabilirsiniz. "Örnek çıktı" başlıklı bloklar sizin ekranınızla birebir aynı olmayacak: sürüm numaraları, tarihler ve adlar değişir.
Sağ alttaki beş kutu türünü tanıyın. Özellikle iki uyarı kutusu önemli: maliyet uyarısı para harcatabilecek adımları, yıkıcı işlem uyarısı kalıcı olarak silen komutları işaretler.
Soru: Word ile kopyalanan bir komut neden bazen çalışmaz?
:::

## 9. Takılınca izlenecek sıra
<!-- type: flow -->

- 1 · Hata mesajı
- Sonuna kadar okunur; en önemli bilgi çoğu zaman son satırlardadır.
- 2 · Labın hata tablosu
- Her labın "Sık Karşılaşılan Hatalar" bölümü.
- 3 · Ders notu
- "Sorun Giderme" bölümü; kavramın kendisine dönmek.
- 4 · Arama
- Mesajın ayırt edici kısmı, kişisel bilgiler çıkarılarak; önce resmî doküman.
- 5 · Soru sorma
- Amaç, komut, tam hata mesajı, işletim sistemi ve CPU mimarisi birlikte.

**Ana mesaj:** İyi sorulmuş soru yarı yarıya çözülmüştür: komut ve tam hata mesajı olmadan yardım istenmez.

::: notes
Süre: 2 dk.
Takıldığınızda bu sırayı izleyin. Çoğu sorun ilk iki adımda çözülüyor: hata mesajını sonuna kadar okumak ve labın hata tablosuna bakmak.
Arama yaparken mesajın ayırt edici kısmını kullanın; kullanıcı adınız, IP adresiniz gibi kişisel bilgileri çıkarın.
Soru sorarken beş bilgiyi birlikte verin: ne yapmak istediniz, hangi komutu çalıştırdınız, tam hata mesajı, işletim sistemi ve CPU mimarisi. Son ikisini bir sonraki bölümde öğreneceğiz.
:::

## 10. Repo haritası ve kimlikler
<!-- type: diagram -->

*Her şeyin bir yeri ve kısa bir adı var; materyal birbirine bu adlarla başvurur.*

- openshift/
- kurs reposu
- START_HERE.md
- başlangıç + "Hazırım" listesi
- modules/MNN-slug/
- ders notu, lablar, quiz, slayt
- README.md · labs/ · quiz.md
- cheatsheet.md · instructor/
- environments/
- ortam profilleri ve kılavuzlar
- docs/glossary.md
- Türkçe–İngilizce sözlük
- evidence/
- gerçek çalıştırma kanıtları
- versions.yaml
- doğrulanmış sürümler, tarihli
- MNN
- modül
- örnek: M00, M07
- LAB-NN-NN
- modül labı
- örnek: LAB-00-03
- ENV-NN
- ortam profili
- örnek: ENV-00: Sandbox
- VM-NN
- sanal makine labı
- örnek: VM-01
- CAP-NN
- capstone
- örnek: CAP-00
- RB-NNN
- sorun giderme el kitabı
- örnek: RB-018

**Ana mesaj:** START_HERE.md ile başlayın; bir kimlik gördüğünüzde dosyasını bu haritada bulursunuz.

::: notes
Süre: 3 dk.
Soldaki ağaç kurs reposunun düzeni. START_HERE.md her zaman ilk açılacak dosya. Her modül modules klasörü altında aynı düzende duruyor: ders notu README.md, labs klasörü, quiz, hızlı not sayfası ve eğitmen klasörü.
evidence klasörü özel: bir labın gerçekten çalıştırıldığını gösteren, kişisel bilgilerden temizlenmiş çıktılar burada.
Sağdaki kimlikler materyalin ortak dili. LAB-00-03, M00'ın üçüncü labı demek; ENV-00 Developer Sandbox ortamı demek. Bir yerde bu adlardan birini gördüğünüzde dosyasını soldaki haritada bulursunuz.
Soru: LAB-07-02 hangi modülün kaçıncı labı?
:::

## 11. Bu lab gerçekten denendi mi?
<!-- type: compare -->

*Her lab ve modülün en altında doğrulama durumu yazar.*

- DOCUMENTED · yazıldı
- Adımlar yazılı ama henüz kimse sonuna kadar denemedi.
- Yazıldı
- Adımlar ve açıklamalar hazır
- Baştan sona denenmedi
- Gerçek ortamda henüz uçtan uca çalıştırılmadı
- Geri bildirim beklenir
- Gördüğünüz her farklılık materyali düzeltir
- FUNCTIONALLY_VERIFIED · doğrulandı
- Çalıştırdım; çıktıları evidence/ klasöründe.
- Çalıştırıldı
- Gerçek ortamda baştan sona
- Kanıtı var
- Çıktılar evidence/ altında
- Temizlenmiş
- Kişisel bilgilerden arındırılmış

**Ana mesaj:** M00 lablarının durumu şu an DOCUMENTED: gördüğünüz her farklılığı bildirin.

::: notes
Süre: 2 dk.
Bu kursta uydurma çıktı yok. Her labın sonunda bir kanıt durumu yazıyor. DOCUMENTED, labın yazıldığı ama henüz gerçek ortamda baştan sona çalıştırılmadığı anlamına geliyor. FUNCTIONALLY VERIFIED ise gerçekten çalıştırıldığı ve çıktılarının evidence klasöründe durduğu anlamına geliyor.
M00'ın lablarını ilk kez siz çalıştırıyorsunuz; beklenmedik bir çıktı görürseniz bu bir hata değil, materyalin düzeltilmesi için bir fırsat. Not alın ve bildirin.
Soru: Bir labın "çalışıyor" sayılması için sizce ne kanıtlanmalı?
:::

## 12. Bilgisayar ve ortam haritası
<!-- type: section -->

- BÖLÜM 02
- Bir araç kurmadan önce, hangi bilgisayara kurulduğu bilinmelidir.
- Kurs boyunca sorulacak beş bilgi
- CPU mimarisi: x86_64 ve arm64
- Ortam haritası ve ücret
- OpenShift Local gereksinimi
- Seviye 1 için iki yol

::: notes
Süre: 1 dk.
İkinci bölümde bilgisayarınızı tanıyacağız. Bölümün sonunda LAB-00-01 ile bir "makine kartı" dolduracaksınız.
Soru: Neden bir şey kurmadan önce bilgisayarı salt-okunur komutlarla inceliyoruz?
:::

## 13. Kurs boyunca sorulacak beş bilgi
<!-- type: cards -->

- İşletim sistemi
- Windows, macOS ya da Linux ve sürümü: kurulum yolu buna göre değişir.
- CPU mimarisi
- Program ve image, işlemcinin mimarisi için derlenmiş olmalıdır.
- RAM
- Sanal makine ve container'lar belleği paylaşır.
- Boş disk
- Image ve sanal makine diskleri gigabaytlarca yer kaplar.
- Donanım sanallaştırma
- İşlemci desteklese bile BIOS/UEFI'de kapalı olabilir.
- Yalnızca okuma
- LAB-00-01 hiçbir ayarı değiştirmez, hiçbir şey kurmaz.

**Ana mesaj:** Bu beş bilgi makine kartına yazılır; kurulum ve soru sorma her zaman bu karttan başlar.

::: notes
Süre: 2 dk.
Bu beş bilgi kurs boyunca tekrar tekrar karşınıza çıkacak. Podman'ı kurarken işletim sistemi ve mimari, OpenShift Local'ı düşünürken RAM, disk ve sanallaştırma desteği belirleyici.
Donanım sanallaştırması ilginç bir durum: işlemci desteklese bile BIOS veya UEFI ayarlarında kapalı olabiliyor. Bunu LAB-00-01'de kontrol edeceğiz, ama değiştirmeyeceğiz.
Soru: Kendi bilgisayarınızın RAM miktarını ezbere biliyor musunuz?
:::

## 14. CPU mimarisi: iki aile, tek komut
<!-- type: diagram -->

*Yanlış mimari için derlenmiş program ya hiç çalışmaz ya da yavaş öykünmeyle çalışır.*

- x86_64
- diğer adı amd64 · Windows'ta AMD64
- Çoğu Intel ve AMD bilgisayar
- Bazı image'lar yalnızca bu mimari için yayımlanır
- arm64
- diğer adı aarch64 · ARM64
- Apple Silicon (M serisi) Mac'ler
- Bazı yeni Windows dizüstüleri
- macOS / Linux
- uname -m
- Windows (PowerShell)
- $env:PROCESSOR_ARCHITECTURE
- AMD64

**Ana mesaj:** AMD64 bir mimari adıdır, üretici adı değildir: Intel işlemcide de AMD64 yazar.

::: notes
Süre: 3 dk.
Bilgisayarlar işlemci mimarisine göre iki aileye ayrılıyor. x86_64, çoğu Intel ve AMD işlemcinin mimarisi; Windows bunu AMD64 diye gösterir, Intel işlemcide de. arm64 ise Apple Silicon Mac'lerin ve bazı yeni Windows dizüstülerinin mimarisi.
Bu neden önemli? Container image'ları belirli bir mimari için derlenir. Yanlış mimarideki bir image ya hiç çalışmaz ya da öykünmeyle yavaş çalışır.
Alttaki pencerelerdeki komutlar mimariyi tek satırda gösterir. Pencerelerdeki çıktılar örnektir. M serisi bir Mac'te x86_64 görüyorsanız terminal Rosetta altında çalışıyor demektir.
Soru: Sizin bilgisayarınızda bu komut ne yazıyor?
:::

## 15. Hangi ortam, hangi modül?
<!-- type: ladder -->

*Seviye 0 ve Seviye 1 her zaman ücretsiz bir yolla tamamlanabilir.*

- Ücretsiz · bütün kurs
- Kendi bilgisayarınız
- Terminal, Git, Podman: kurs boyunca her gün.
- Ücretsiz · M01–M02
- linux-lab
- Podman ile açılan, herkes için aynı Linux.
- Ücretsiz · M04
- Yerel Kubernetes
- kind ile bilgisayarınızda küçük bir küme.
- Ücretsiz · M05–M08
- Developer Sandbox
- ENV-00: tarayıcıdan OpenShift, 30 gün.
- İsteğe bağlı · M06–M10
- OpenShift Local
- ENV-01: güçlü bir bilgisayarda ya da ücretli GCP VM'de.

**Ana mesaj:** GCP hiçbir zaman zorunlu değildir; ücretsiz yol her zaman vardır.

::: notes
Süre: 2 dk.
Basamaklar soldan sağa, kursta karşılaşacağınız sırayla dizildi. İlk dört basamak ücretsiz. Son basamak, OpenShift Local, isteğe bağlı: ya güçlü bir bilgisayarda ya da ücretli bir GCP sanal makinesinde çalışıyor.
linux-lab bu modülün sonunda kuracağımız, herkes için aynı olan küçük Linux ortamı; M01 ve M02'nin lablarını orada yapacağız.
Soru: Sizin bilgisayarınızla hangi basamaklara kadar çıkabilirsiniz? Bir sonraki slaytta bunu ölçeceğiz.
:::

## 16. OpenShift Local kendi bilgisayarınızda çalışır mı?
<!-- type: stats -->

*OpenShift preset'i için asgari değerler (crc.dev, 7 Aralık 2026).*

- fiziksel çekirdek
- En az; mantıksal iş parçacığı değil, fiziksel çekirdek
- 10,5
- GB boş bellek
- En az; toplam değil, boşta olan bellek
- GB depolama
- En az; sürüm başına önbellek ayrıca yer tutar
- 8 GB
- RAM yetmez
- 8 GB ya da daha az RAM'li dizüstü bu asgariyi karşılamaz
- Yetmiyorsa: Developer Sandbox ile ücretsiz devam
- İsteğe bağlı: GCP VM'de OpenShift Local (ücretli)
- Karar makine kartına gerekçesiyle yazılır

**Ana mesaj:** Bilgisayarınız yetmiyorsa bu bir engel değil; yol değişir, kurs aynı kalır.

::: notes
Süre: 2 dk.
OpenShift Local'ın OpenShift preset'i için asgari değerler bunlar: 4 fiziksel çekirdek, 10,5 GB boş bellek ve 35 GB disk. Dikkat edin: bellek için boşta olan miktar isteniyor, toplam değil.
8 GB RAM'li bir dizüstü bu asgariyi karşılamıyor. Böyle bir bilgisayarla Seviye 1'i Developer Sandbox ile ücretsiz yaparsınız. İsterseniz OpenShift Local'ı GCP'deki bir VM'de çalıştırabilirsiniz; bu kursun ENV-01 rehberi tam olarak bunu anlatıyor, ama ücretli ve isteğe bağlı.
Değerler crc.dev kurulum sayfasından 7 Aralık 2026'da alındı; güncel hali versions.yaml dosyasında.
Soru: Makine kartınıza bakın: bu dört kutudan hangileri sizin için yeşil?
:::

## 17. Seviye 1 için iki yol
<!-- type: compare -->

- ENV-00 · DEVELOPER SANDBOX
- Tarayıcıyı açtım, OpenShift karşımda.
- Ücretsiz
- Kurulum yok; tarayıcı yeterli
- Seviye 1 için yeterli
- Bütün Seviye 1 lablarında kullanılır
- Sınırlı yetki
- Yapılamayan adım lab içinde işaretlenir
- ENV-01 · GCP VM'DE OPENSHIFT LOCAL
- Kendi kümem var, cluster-admin benim.
- Ücretli
- Ödemeyi kullanan yapar; durmuş VM'de disk ücreti sürer
- Deneysel
- İç içe sanallaştırma: desteklenmeyen yapılandırma
- RHEL 10 host
- Tam yetkili, tek node'lu OpenShift 5.0 ve 4.22
- vs

**Ana mesaj:** Ücretsiz yol her zaman yeterlidir; ücretli yol daha fazla yetki ve deneme alanı verir.

::: notes
Süre: 2 dk.
Seviye 1 için iki yol var. Soldaki ücretsiz ve yeterli: Developer Sandbox. Sağdaki ücretli ve isteğe bağlı: GCP'de bir RHEL 10 VM'i ve içinde OpenShift Local.
Sağdaki yol size cluster-admin yetkisi verdiği için daha fazla şey denemenize izin veriyor. Ama iç içe sanallaştırma kullandığı için Red Hat bu yapılandırmayı desteklemiyor; bu yüzden deneysel etiketi taşıyor.
GCP yolunu seçerseniz maliyet kuralları geçerli: her oturum sonunda VM durdurulur.
Soru: Sizin için hangi yol uygun? Neden?
:::

## 18. LAB-00-01 — Bilgisayarınızı Tanıyın
<!-- type: lab -->

- LAB-00-01
- Bilgisayarınızı Tanıyın
- Süre
- 20 dk
- Ortam
- Kendi bilgisayarınız
- Yetki
- Normal kullanıcı
- Tür
- Rehberli; salt-okunur
- Bu labda
- Beş bilgiyi komutlarla bulma
- Sonuçları makine kartına yazma
- Kartı ortam gereksinimleriyle karşılaştırma
- Seviye 0 ve Seviye 1 için ortam seçme
- Başarı ölçütü: Kartın bütün satırları dolu, kişisel bilgi yok; seçilen ortam ve gerekçesi bir cümleyle yazılı.

**Ana mesaj:** Kartın bütün satırları dolu, kişisel bilgi yok; seçilen ortam ve gerekçesi bir cümleyle yazılı.

::: notes
Süre: 20 dk lab.
Lab dosyası: modules/M00-course-intro-setup/labs/LAB-00-01-discover-your-machine.md.
Komutlar yalnızca bilgi okuyor; hiçbir ayar değişmiyor. Windows, macOS ve Linux için ayrı başlıklar var; kendi sisteminizin başlığını izleyin.
Makine kartına seri numarası, kullanıcı adı veya IP adresi gibi kişisel bilgiler yazılmıyor. Kart mini projede yeniden kullanılacak.
:::

## 19. Terminal, shell ve editör
<!-- type: section -->

- BÖLÜM 03
- Komutların yazıldığı yer ve dosyaların düzenlendiği araç.
- Terminal ekrandır, shell tercümandır
- Hangi komut hangi shell'de çalışır?
- Editörde üç ayar

::: notes
Süre: 1 dk.
Üçüncü bölümde günlük çalışma araçlarımıza bakıyoruz: terminal, shell ve metin editörü.
Soru: Word ile bir YAML dosyası yazılırsa ne olur?
:::

## 20. Terminal ekrandır, shell tercümandır
<!-- type: diagram -->

*Terminal komutun yazıldığı penceredir; shell o metni yorumlayıp çalıştıran programdır.*

- Terminal penceresi
- kullanici@makine ~ %
- git --version
- git version 2.x.y
- istem (prompt) · komut · çıktı
- shell
- metni yorumlar, programı çalıştırır
- işletim sistemi
- dosya, süreç, ağ işlemlerini yapar
- Windows
- Windows Terminal
- PowerShell
- Windows + WSL2
- Linux sekmesi
- bash
- macOS
- Terminal uygulaması
- zsh
- Linux
- dağıtımın terminali
- genellikle bash

**Ana mesaj:** Linux komutları Linux shell'inde; git ve podman üç işletim sisteminde de aynıdır.

::: notes
Süre: 3 dk.
İki kavram sık karıştırılıyor. Terminal, komutu yazdığınız penceredir. Shell ise o pencerede yazdığınız metni yorumlayıp ilgili programı çalıştıran programdır. Shell de işi işletim sistemine yaptırır.
Alttaki dört kutu her sistemde varsayılanı gösteriyor. Windows'ta Windows Terminal ve PowerShell; WSL2 kurduysanız aynı terminalde bir Linux sekmesi ve bash; macOS'ta zsh; Linux'ta genellikle bash.
Kursun kuralı: Linux komutları her zaman bir Linux shell'inde çalıştırılır, yani linux-lab, WSL2 ya da bir Linux makinesi. git ve podman ise üç sistemde de aynıdır. Windows PowerShell'de gerçek curl programını çağırmak için curl.exe yazılır.
Soru: Şu an kullandığınız shell hangisi?
:::

## 21. Editörde doğru olması gereken üç ayar
<!-- type: flow -->

*Öneri: VS Code. Bu üç ayarı yapabilen her düz metin editörü olur.*

- files.encoding: utf8
- 1 · Kodlama: UTF-8
- Türkçe karakterler (ç, ğ, ı, İ, ö, ş, ü) bozulmaz.
- files.eol: \n
- 2 · Satır sonu: LF
- CRLF ile kaydedilen betik Linux'ta "bad interpreter" hatası verir.
- editor.insertSpaces: true
- 3 · Girinti: boşluk
- YAML sekme karakterine izin vermez; kursta 2 boşluk.

**Ana mesaj:** Word ve benzeri kelime işlemciler komut ve YAML için kullanılmaz.

::: notes
Süre: 2 dk.
Editör seçimi size kalmış; önerimiz VS Code. Önemli olan üç ayar.
Birincisi UTF-8 kodlama: Türkçe karakterlerin bozulmaması için. İkincisi LF satır sonu: Windows'ta varsayılan CRLF ile kaydedilen bir betik Linux'ta "bad interpreter" ya da garip bir dolar-r hatası verir. Üçüncüsü boşlukla girinti: YAML sekme karakterini kabul etmez; kursta iki boşluk kullanıyoruz.
Kartların altındaki satırlar VS Code ayar adları; LAB-00-02'de bunları birlikte ayarlayacağız.
Soru: Bir betiği Windows'ta yazıp Linux'a kopyaladığınızda hiç tuhaf bir hata aldınız mı?
:::

## 22. LAB-00-02 — Terminal, Editör ve Git Kurulumu
<!-- type: lab -->

- LAB-00-02
- Terminal, Editör ve Git Kurulumu
- Süre
- 25 dk + indirme
- Ortam
- Kendi bilgisayarınız
- Yetki
- Yerel yönetici (kurulum)
- Tür
- Rehberli
- Bu labda
- Terminali ve shell'i tanıma
- Editörü kurma; UTF-8, LF, boşluk ayarı
- Git'i kurma
- Git kimliğini ve varsayılan dalı ayarlama
- Başarı ölçütü: git --version sürüm yazar; git config --global --list ad ve e-postayı gösterir; editör UTF-8 ve LF ile kaydeder.

**Ana mesaj:** git --version sürüm yazar; git config --global --list ad ve e-postayı gösterir; editör UTF-8 ve LF ile kaydeder.

::: notes
Süre: 25 dk lab, indirme süresi hariç.
Lab dosyası: labs/LAB-00-02-terminal-editor-git-setup.md.
Kurumsal bilgisayarda yönetici yetkisi yoksa kurulum adımları BT onayı ister; bu durumda labın alternatif yolları bölümüne bakın.
Git kimliğinde kullandığınız e-posta commit'lerde görünür; herkese açık bir repo kullanacaksanız GitHub'ın noreply adresini tercih edebilirsiniz.
:::

## 23. Git ve GitHub temelleri
<!-- type: section -->

- BÖLÜM 04
- Sürüm kontrolü (version control): kim, neyi, ne zaman, neden değiştirdi?
- Git ile GitHub farkı
- Bir dosyanın dört duraklı yolculuğu
- Sırlar ve .gitignore
- Kimlik doğrulama
- Canlı demo

::: notes
Süre: 1 dk.
Dördüncü bölüm Git. Bütün kurs boyunca notlarınızı, YAML dosyalarınızı ve projelerinizi Git ile tutacaksınız.
Soru: rapor-son.docx, rapor-son-gercekten-son.docx… Bu sorunu daha önce nasıl çözdünüz?
:::

## 24. Git ve GitHub aynı şey değildir
<!-- type: compare -->

- GIT · program
- Sürüm kontrolünü yapar
- Her değişikliği kim, ne zaman, neden yaptı kaydeder
- Bilgisayarınızda çalışır
- İnternet olmadan da çalışır
- GitHub olmadan da olur
- GitLab, Bitbucket ya da hiçbiri
- GITHUB · hizmet
- Repoları barındırır
- Git repolarını internette tutar
- Yedek ve paylaşım
- Başka bilgisayardan klonlanır, ekiple paylaşılır
- Public ya da private
- Kimin görebileceğini siz seçersiniz
- vs

**Ana mesaj:** Git araçtır, GitHub o aracın repolarını tutan yerdir.

::: notes
Süre: 2 dk.
Git, bilgisayarınızda çalışan bir programdır. Her değişikliği bir commit olarak kaydeder: kim yaptı, ne zaman, hangi mesajla. İnternet gerektirmez.
GitHub ise Git repolarını internette barındıran bir hizmettir. Yedek ve paylaşım sağlar. Aynı işi GitLab veya Bitbucket da yapar.
Dört kısa tanım bu bölüm boyunca geçecek: repo, commit, dal yani branch ve uzak repo yani remote. Ayrıntıları ders notunun 4. bölümünde.
Soru: İnternet yokken commit yapabilir misiniz?
:::

## 25. Bir dosyanın Git'teki yolculuğu
<!-- type: diagram -->

*Dört durak, üç komut: dosya düzenlenir, hazırlanır, kaydedilir, gönderilir.*

- Çalışma klasörü
- dosya düzenlenir
- Hazırlık alanı
- staging
- Yerel repo
- anlık görüntü
- Uzak repo
- GitHub
- git add
- git commit
- git push
- git pull  ·  ilk kez: git clone <adres>
- Günlük akış: git pull → git status → git add → git commit -m "…" → git push

**Ana mesaj:** Emin olmadığınız her an git status çalıştırın: dosyanın hangi durakta olduğunu söyler.

::: notes
Süre: 3 dk.
Bir dosya Git'te dört durakta bulunabilir. Çalışma klasöründe düzenlersiniz. git add ile hazırlık alanına, yani sıradaki commit'e alırsınız. git commit ile yerel repoda kalıcı bir anlık görüntü olur. git push ile GitHub'daki uzak repoya gider.
Ters yönde git pull, uzak repodaki değişiklikleri size getirir; bir repoyu ilk kez almak için git clone kullanılır.
Üstteki satır günlük akış. En sık kullanacağınız komut git status: dosyanın hangi durakta olduğunu ve sıradaki adımı söyler.
Soru: git add yapıp commit etmediğiniz bir değişiklik GitHub'da görünür mü?
:::

## 26. Sırlar hiçbir repoya girmez
<!-- type: diagram -->

*Repo private olsa bile kural geçerlidir; ekran görüntüsüyle de paylaşılmaz.*

- Parola
- Token
- Pull secret
- kubeconfig
- SSH özel anahtarı
- Bulut kimlik bilgisi
- .gitignore
- *.env
- pull-secret*
- kubeconfig*
- GitHub reposu
- sır buraya ulaşmaz
- Sır bir kez commit edildiyse silmek yetmez: geçmişte durur. Sır geçersiz kılınır ve yenisi oluşturulur.

**Ana mesaj:** .gitignore yalnızca henüz commit edilmemiş dosyayı korur; sızan sır geçersiz kılınıp yenilenir.

::: notes
Süre: 3 dk.
Kursun en önemli güvenlik kuralı: sırlar hiçbir repoya girmez. Soldaki altısı bu kursta karşılaşacağınız sır türleri; özellikle OpenShift Local'ın pull secret'ı ve kümeye erişim veren kubeconfig dosyası.
.gitignore, eşleşen dosyaları Git'in görmezden gelmesini sağlar. Ama yalnızca henüz commit edilmemiş dosyayı korur. Bir sır bir kez commit edildiyse, sonradan silmek geçmişten silmez. Bu durumda yapılacak tek doğru şey sırrı geçersiz kılmak ve yenisini oluşturmaktır.
Demoda bunu kasıtlı bir hatayla göstereceğiz.
Soru: Private bir repoya sır koymak neden yine de risklidir?
:::

## 27. GitHub'a kimlik doğrulama: parola çalışmaz
<!-- type: cards -->

*GitHub, Git işlemlerinde hesap parolasıyla kimlik doğrulamayı kaldırmıştır.*

- Git Credential Manager
- İlk push'ta tarayıcıdan giriş; bilgiyi güvenli saklar. Windows için önerilen yol.
- Kişisel erişim belirteci
- PAT: süreli, yetkisi sınırlı token; parola yerine girilir. macOS ve Linux için.
- SSH anahtarı
- Açık anahtar GitHub'a eklenir, özel anahtar bilgisayarda kalır. İsteğe bağlı.

**Ana mesaj:** "Authentication failed" görürseniz parola yerine PAT ya da Credential Manager kullanın.

::: notes
Süre: 2 dk.
GitHub artık Git işlemlerinde hesap parolasını kabul etmiyor. Üç yol var.
Windows'ta Git ile birlikte gelen Git Credential Manager ilk push'ta tarayıcıyı açar ve girişi güvenli şekilde saklar. macOS ve Linux'ta kişisel erişim belirteci, yani PAT, oluşturup parola yerine girersiniz; süresini ve yetkisini sınırlı tutun. SSH anahtarı isteğe bağlı üçüncü yol.
Token da bir sırdır: ekranda gösterilmez, ekran görüntüsüne girmez, repoya yazılmaz.
Soru: Bir PAT'ye neden son kullanma tarihi verilir?
:::

## 28. LAB-00-03 — GitHub Hesabı, Kurs Reposu ve İlk Commit
<!-- type: lab -->

- LAB-00-03
- GitHub Hesabı, Kurs Reposu ve İlk Commit
- Süre
- 25 dk (+ 8 dk demo)
- Ortam
- Kendi bilgisayarınız + GitHub
- Yetki
- Normal kullanıcı
- Tür
- Rehberli
- Bu labda
- Demo: git init, commit, push ve .gitignore ile sır koruma
- GitHub hesabı ve kimlik doğrulama
- Kişisel not reposu: openshift-notlarim; ilk commit ve push
- .gitignore ile sırları dışarıda tutma
- Kurs reposunu klonlama
- Başarı ölçütü: Commit GitHub'da görünür; git status temiz; kurs reposunda git log -1 bir commit gösterir; hiçbir dosyada sır yok.

**Ana mesaj:** Commit GitHub'da görünür; git status temiz; kurs reposunda git log -1 bir commit gösterir; hiçbir dosyada sır yok.

::: notes
Süre: 8 dk demo + 25 dk lab.
Önce canlı demo: instructor/demo-script.md. Boş bir klasörden git init -b main ile repo, bir dosya, git status, add, commit ve push. Ardından kasıtlı hata: db.env adlı bir "parola" dosyası oluşturup .gitignore ile engelliyoruz ve git check-ignore -v ile kanıtlıyoruz. Token ekranda gösterilmez. Ağ yoksa push adımı atlanır.
Lab dosyası: labs/LAB-00-03-github-first-repo.md. Kişisel not reposunun adı openshift-notlarim; kurs boyunca notlarınız ve mini projeleriniz burada duracak.
:::

## 29. Red Hat hesabı ve Developer Sandbox
<!-- type: section -->

- BÖLÜM 05
- Tek hesap; kurulum gerektirmeyen ücretsiz OpenShift deneme ortamı.
- Red Hat hesabı ücretsizdir
- Tek giriş: indirmeler, pull secret, Sandbox
- Bireysel RHEL kullanımı için ücretsiz geliştirici aboneliği
- Bu modülde yalnızca etkinleştirme

::: notes
Süre: 1 dk.
Beşinci bölümde Red Hat hesabı açıyoruz. Aynı hesap ileride OpenShift Local için pull secret indirmekte ve bireysel RHEL kullanımında da işe yarayacak.
Soru: İlk kez bir OpenShift Web Console görmek için ne kadar kurulum gerekir sizce?
:::

## 30. Developer Sandbox: nedir, ne değildir?
<!-- type: compare -->

- NEDİR?
- Ücretsiz
- Kredi kartı istenmez; telefon numarası gerekir
- 30 gün erişim
- Süre dolunca yenilenebilir
- Paylaşımlı kümede ayrılmış alan
- Size ait bir proje (namespace)
- Seviye 1'in ana ortamı
- M05–M08 lablarının ücretsiz yolu
- NE DEĞİLDİR?
- cluster-admin yok
- Küme düzeyinde ayar ve Operator kurulumu yapılamaz
- Kalıcı değil
- Süre dolunca kapanır
- Üretim ortamı değil
- Gerçek veri konmaz
- Uzun çalışan Pod silinir
- 12 saat kesintisiz çalışan Pod'lar silinir

**Ana mesaj:** Önemli dosyalar (YAML, notlar) her zaman kendi Git reponuzda tutulur.

::: notes
Süre: 2 dk.
Developer Sandbox, Red Hat'in işlettiği paylaşımlı bir OpenShift kümesinde size ayrılmış bir alan. Ücretsiz, kredi kartı istemiyor; doğrulama için telefon numarası gerekiyor. Erişim 30 gün sürüyor.
Sınırlarını bilmek önemli: cluster-admin yetkiniz yok, kalıcı değil, üretim ortamı değil ve 12 saat kesintisiz çalışan Pod'lar siliniyor. Bu yüzden YAML dosyalarınızı ve notlarınızı her zaman kendi Git reponuzda tutun.
Soru: cluster-admin yetkisi olmadan hangi işleri yapamayız? Bir tahmin yürütün; M06'da göreceğiz.
:::

## 31. LAB-00-04 — Red Hat Hesabı ve Developer Sandbox
<!-- type: lab -->

- LAB-00-04
- Red Hat Hesabı ve Developer Sandbox
- Süre
- 15 dk + bekleme
- Ortam
- Tarayıcı, ENV-00
- Yetki
- Red Hat hesabı
- Tür
- Rehberli
- Bu labda
- Red Hat hesabı açma
- Developer Sandbox'ı etkinleştirme
- OpenShift Web Console'a giriş
- Kullanıcı adını ve atanmış projeyi bulma
- Başarı ölçütü: Web Console açılıyor; kullanıcı adı ve proje görünüyor; Sandbox'ın üç sınırı sayılabiliyor.

**Ana mesaj:** Web Console açılıyor; kullanıcı adı ve proje görünüyor; Sandbox'ın üç sınırı sayılabiliyor.

::: notes
Süre: 15 dk lab + etkinleştirme beklemesi.
Lab dosyası: labs/LAB-00-04-redhat-account-developer-sandbox.md.
Etkinleştirme bazen birkaç dakika sürer; beklerken bir sonraki bölümün ilk slaytına geçilebilir.
Sandbox'ta bu modülde yalnızca giriş yapıyor ve projeyi buluyoruz; uygulama dağıtmak M06'nın konusu.
:::

## 32. Podman, linux-lab, güvenlik ve maliyet
<!-- type: section -->

- BÖLÜM 06
- Herkes için aynı Linux ve kurs boyunca değişmeyen kurallar.
- Podman machine: Linux çekirdeği nereden gelir?
- linux-lab yaşam döngüsü
- Maliyet ve güvenlik kuralları

::: notes
Süre: 1 dk.
Altıncı bölümde Podman'ı kuruyoruz ve kursun kurallarını konuşuyoruz.
Soru: macOS ve Windows'ta Podman neden bir sanal makineye ihtiyaç duyar?
:::

## 33. Podman machine: Linux çekirdeği nereden gelir?
<!-- type: diagram -->

*Container Linux çekirdeğini kullanır; macOS ve Windows'ta çekirdek küçük bir VM'den gelir.*

- Linux
- container
- Podman
- Linux çekirdeği
- Ek VM gerekmez
- macOS
- Podman machine (Linux VM)
- podman machine init · start
- Güncel Podman (6.x) yalnızca Apple Silicon'u destekler
- Windows
- WSL2 (Linux)
- Windows 11
- WSL2 üzerinde çalışır
- Kurulum programı WSL'i kendisi kurmaz

**Ana mesaj:** Linux'ta Podman doğrudan çalışır; macOS ve Windows'ta önce Podman machine başlatılır.

::: notes
Süre: 3 dk.
Container'lar ayrı bir işletim sistemi değildir; Linux çekirdeğinin özelliklerini kullanan süreçlerdir. Linux'ta bu çekirdek zaten var, Podman doğrudan çalışır.
macOS ve Windows'ta Linux çekirdeği yok. Podman bunu küçük bir Linux sanal makinesiyle çözüyor: macOS'ta buna Podman machine deniyor ve podman machine init, ardından start ile başlatılıyor; Windows'ta WSL2 üzerinde çalışıyor.
İki güncel not: Podman 6.x macOS'ta yalnızca Apple Silicon'u destekliyor; Windows'ta Windows 11 gerekiyor ve kurulum programı WSL'i kendisi kurmuyor. Ayrıntılar LAB-00-05'te.
Soru: Bir container'ın içinde uname -r çalıştırsanız hangi çekirdeğin sürümünü görürsünüz?
:::

## 34. linux-lab: saniyeler içinde açılıp sıfırlanan Linux
<!-- type: diagram -->

*M01–M02 lablarında herkes aynı Linux'u kullanır; bozulursa dakikalar içinde baştan kurulur.*

- Henüz yok
- Çalışıyor
- Durduruldu
- podman run … linux-lab
- podman stop linux-lab
- podman start linux-lab
- içine girme
- podman exec -it linux-lab bash
- cat /etc/os-release
- Sıfırlama: Uyarı (yıkıcı işlem)
- podman rm -f linux-lab
- Container ve içindeki bütün dosyalar silinir; sonra baştan oluşturulur.

**Ana mesaj:** Durdurmak dosyaları korur; silmek hepsini götürür. Önemli notlar Git reponuzda durur.

::: notes
Süre: 3 dk.
linux-lab, Podman ile çalıştırdığımız küçük bir Linux container'ı. M01 ve M02'nin lablarında herkes aynı Linux'u kullansın diye var. Oluşturma komutunun tam hali LAB-00-05'te.
Üç durum var. podman run ile oluşturulur ve çalışır. podman stop ile durdurulur; dosyalar korunur. podman start ile aynı dosyalarla yeniden açılır. İçine girmek için podman exec kullanılır.
Sağdaki kırmızı kutu yıkıcı işlem: podman rm -f container'ı ve içindeki bütün dosyaları siler. Bu kötü bir şey değil; bir şeyi bozduğunuzda temiz bir Linux'a dakikalar içinde dönmenin yolu. Sadece önemli notlarınızı önceden Git reponuza alın.
Soru: linux-lab'ı durdurup bilgisayarınızı yeniden başlatsanız, içindeki dosyalar kaybolur mu?
:::

## 35. Kurs boyunca değişmeyen altı kural
<!-- type: cards -->

- Bütçe sıfır
- Seviye 0 ve 1'in her labı ücretsiz bir ortamla yapılabilir.
- Ödeme isteyen adımda durun
- Kredi kartı ya da ödeme bilgisi istenirse devam edilmez.
- Ücretli VM her oturum sonunda durur
- Durdurmak compute ücretini keser; disk ücreti sürer.
- Sırlar paylaşılmaz
- Repoya, sınıf kanalına, ekran görüntüsüne girmez.
- Önce oku, sonra çalıştır
- Okunmamış betik çalıştırılmaz; kursun kendi betikleri dahil.
- Güvenliği kapatmak çözüm değil
- Bir güvenlik özelliği engelliyorsa neden bulunur.

**Ana mesaj:** Kurumsal bilgisayarda politika aşılmaz: kurulum ve ayar için BT ekibinden onay alınır.

::: notes
Süre: 3 dk.
Üstteki üç turuncu kart maliyet, alttaki üç kırmızı kart güvenlik kuralı.
Bütçe sıfır: Seviye 0 ve 1 hiçbir zaman ödeme gerektirmiyor. Bir adım kredi kartı isterse durun; ücretli seçenekler her zaman "Uyarı (maliyet)" kutusuyla işaretli ve isteğe bağlı. Ücretli bir bulut VM'i kullanıyorsanız her oturum sonunda durdurun; durmuş VM'in diski silinene kadar ücret yazmaya devam eder.
Güvenlik tarafında: sırlar paylaşılmaz, paylaştığınız çıktılardan kullanıcı adı, e-posta ve IP'yi çıkarırsınız. Okumadığınız betiği çalıştırmazsınız. Bir güvenlik özelliği, örneğin SELinux, bir şeyi engelliyorsa kapatmak çözüm değildir; nedeni bulunur.
Kurumsal bilgisayarlarda yönetici yetkisi olmayabilir, proxy veya VPN github.com ve quay.io erişimini kesebilir. Politika aşılmaz; BT ekibinden yardım istenir ya da alternatif yol kullanılır.
Soru: Bu altı kuraldan hangisi size en zor gelecek?
:::

## 36. LAB-00-05 — Podman, linux-lab ve Hazırlık Kontrolü
<!-- type: lab -->

- LAB-00-05
- Podman, linux-lab ve Hazırlık Kontrolü
- Süre
- 30 dk + indirme
- Ortam
- Kendi bilgisayarınız
- Yetki
- Yerel yönetici (kurulum)
- Tür
- Rehberli + challenge
- Bu labda
- Elle ön kontroller
- Podman kurulumu; Podman machine
- Test container'ı çalıştırma
- linux-lab: oluşturma, girme, durdurma
- Ön kontrol betiği: önce elle, sonra otomasyon
- Başarı ölçütü: podman run --rm quay.io/podman/hello mesaj yazar; linux-lab içinde cat /etc/os-release çalışır.

**Ana mesaj:** podman run --rm quay.io/podman/hello mesaj yazar; linux-lab içinde cat /etc/os-release çalışır.

::: notes
Süre: 30 dk lab, indirme süresi hariç.
Lab dosyası: labs/LAB-00-05-podman-linux-lab-preflight.md.
Labın son adımı kursun ilk otomasyonu: aynı kontrolleri önce elle yapıyor, sonra bir ön kontrol betiğiyle yapıyoruz. Betiği çalıştırmadan önce okuyun; az önce konuştuğumuz kural.
Podman machine başlamıyorsa ilk bakılacak yer donanım sanallaştırması; bir sonraki bölümdeki sorun tablosunda var.
:::

## 37. "Hazırım" listesi ve kapanış
<!-- type: section -->

- BÖLÜM 07
- Ortam hazır mı? Bu soru, işin kendisinden önce gelir.
- En sık beş sorun
- "Hazırım" kontrol listesi
- Mini proje: hazırlık raporu
- Özet

::: notes
Süre: 1 dk.
Son bölümde ortamın gerçekten hazır olduğunu kontrol ediyoruz.
Soru: Yeni bir işte ilk gün size verilen kurulum listesinde en çok ne takılır?
:::

## 38. En sık beş sorun ve ilk bakılacak yer
<!-- type: table -->

- Belirti
- İlk bakılacak yer
- Podman machine başlamıyor, "virtualization" hatası
- BIOS/UEFI'de donanım sanallaştırma
- git push: "Authentication failed"
- Parola yerine PAT ya da Credential Manager
- "Please tell me who you are"
- git config --global --list: ad ve e-posta ayarlı mı?
- "bad interpreter" ya da $'\r' hatası
- Satır sonu: CRLF yerine LF
- macOS: "cannot connect to Podman"
- podman machine list: machine çalışıyor mu?

**Ana mesaj:** Hata mesajının son satırı çoğu zaman bu tablodaki satırlardan birine götürür.

::: notes
Süre: 2 dk.
Bu beş sorun M00'da en sık karşılaşılanlar. Her birinin ilk bakılacak yeri sağ sütunda.
İkisi Git ile ilgili: kimlik doğrulama hatası ve "Please tell me who you are". Biri editörle ilgili: satır sonu. İkisi Podman ile ilgili: sanallaştırma ve macOS'ta machine'in çalışmaması.
Ayrıntılı çözümler ders notunun sorun giderme bölümünde ve her labın hata tablosunda.
:::

## 39. "Hazırım" kontrol listesi: M00 maddeleri
<!-- type: cards -->

- Makine kartı
- Dolu ve ortam gereksinimleriyle karşılaştırıldı.
- Araçlar
- Terminal, editör, Git kurulu; Git kimliği ayarlı.
- GitHub
- Hesap açık; kurs reposu klonlandı; ilk commit gönderildi.
- Red Hat
- Hesap açık; Developer Sandbox etkin.
- Podman
- Kurulu; test container'ı çalıştı; linux-lab çalışıyor.
- Ağ ve ön kontrol
- Ağ erişimi denendi; ön kontrol sonucu iletildi.

**Ana mesaj:** Tek kaynak START_HERE.md: altı madde de işaretliyse M01'e hazırsınız.

::: notes
Süre: 2 dk.
START_HERE.md dosyasındaki "Hazırım" listesinin M00 maddeleri bunlar. Her birini kendiniz işaretleyin.
Sınıfta bu listeyi ders sonunda birlikte kontrol ediyoruz; eksik kalan madde varsa bir sonraki derse kadar tamamlanması gerekiyor, çünkü M01'in ilk labı linux-lab ile başlıyor.
Soru: Listede işaretleyemediğiniz bir madde var mı?
:::

## 40. Mini proje — Makine kartım ve hazırlık raporum
<!-- type: lab -->

- Mini proje
- Makine kartım ve hazırlık raporum
- Teslim
- Commit bağlantısı
- Yer
- Kişisel repo, hazirlik.md
- Ölçüt
- Eksiksizlik, sır içermeme, tutarlı gerekçe
- Bu labda
- Makine kartı
- Kurulu araç sürümleri ve editör
- Seçilen ortam ve gerekçesi
- Karşılaşılan bir sorun ve çözümü
- Başarı ölçütü: Dosyada parola, token, telefon numarası, seri numarası ya da IP adresi bulunmaz.

**Ana mesaj:** Dosyada parola, token, telefon numarası, seri numarası ya da IP adresi bulunmaz.

::: notes
Süre: 15–20 dk, ders sonrası da yapılabilir.
Mini proje bu modülde öğrendiğiniz her şeyi tek dosyada birleştiriyor: makine kartı, kurulu araçlar, seçtiğiniz ortam ve bir sorun-çözüm kaydı. Dosyayı kişisel reponuza commit edip bağlantısını teslim ediyorsunuz.
Değerlendirme ölçütleri instructor/rubric.md dosyasında: eksiksizlik, sır içermemek ve ortam seçiminin gerekçesinin tutarlı olması.
Teslimden önce dosyayı bir kez daha okuyun: seri numarası, IP adresi veya telefon numarası kalmasın.
:::

## 41. Özet: bugün neler oldu?
<!-- type: closing -->

- Kurs: beş seviye, altı adımlı modül akışı, kimliklerle çapraz başvuru
- Bilgisayar: beş bilgi, mimari ve seçilen ortam makine kartında
- Araçlar: terminal, editör (UTF-8, LF, boşluk), Git, Podman, linux-lab
- Hesaplar: GitHub ve Red Hat; Developer Sandbox etkin
- Kurallar: bütçe sıfır, sırlar repoya girmez, önce oku sonra çalıştır
- Sıradaki: quiz.md (10 soru), cheatsheet.md ve M01 Linux temelleri.

::: notes
Süre: 3 dk.
Bugün zemini kurduk. Kursun nasıl işlediğini, bilgisayarınızın ne durumda olduğunu öğrendik; terminal, editör, Git ve Podman'ı kurduk; GitHub ve Red Hat hesaplarını açtık; kuralları konuştuk.
Bir alışkanlık da kazandık: önce gözle, sonra değiştir; önce elle, sonra otomasyon. Bu alışkanlık kursun sonuna kadar her modülde tekrar edecek.
Quiz soruları: .gitignore'a eklemek gönderilmiş bir sırrı neden korumaz? Developer Sandbox hangi lablar için yeterli değildir? 8 GB RAM'li bir dizüstüyle Seviye 1 hangi ortamda yapılır?
Kaynaklar ders notunun son bölümünde, hepsi 7 Aralık 2026'da kontrol edildi.
:::
