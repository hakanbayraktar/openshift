---
title: "M00 — Kursa Giriş ve Çalışma Ortamının Hazırlanması"
subtitle: "OpenShift Sıfırdan İleri Seviyeye"
module: "M00"
course: "OpenShift Eğitimi"
author: "Hakan Bayraktar"
lang: tr-TR
---

# M00 — Slayt Taslağı

Bu dosya, M00 slayt destesinin kaynağıdır: her `##` başlığı bir slayttır ve her slayt `::: notes` bloğunda konuşmacı notunu taşır. Sunum dosyası bu taslaktan üretilir; elle düzenlenmez. Bölüm–lab eşlemesi: `instructor/notes.md` bölüm 8.

## Kursa Giriş ve Çalışma Ortamının Hazırlanması
<!-- type: kapak -->

Kursun işleyişi, bilgisayarın tanınması ve bütün lablarda kullanılacak araçların kurulumu.

- **Seviye:** Seviye 0 — Ön Hazırlık
- **Süre:** Anlatım ~90 dk + lab ~115 dk
- **Ön koşul:** Yok; temel bilgisayar kullanımı yeterli
- **Çıktı:** "Hazırım" kontrol listesi (`START_HERE.md`)

::: notes
Hoş geldiniz deyin ve kendinizi kısaca tanıtın. Bu modülün kursun "sıfırıncı günü" olduğunu söyleyin: bugün Linux, container veya OpenShift öğretilmiyor; kursun nasıl işlediği anlatılıyor ve herkesin çalışma ortamı hazırlanıyor. Kurulan araçlar yalnızca "çalışıyor mu" diye denenecek. Tanışma turunu hedefler slaytından sonraki bölüm açılışında yapacaksınız; burada yalnızca el kaldırma sorusu sorun.
Süre: 2 dk
Soru: "Daha önce terminalde komut çalıştıran kaç kişi var?"
:::

## Bu modülün sonunda: kurs ve ortam
<!-- type: hedefler -->

- **H1** — Kursun seviyelerini, modül akışını ve repo düzenini açıklar
- **H2** — Bilgisayarın beş temel özelliğini salt-okunur komutlarla belirler, uygun kurs ortamını seçer
- **H7** — Lab güvenliği ve maliyet kurallarını listeler, hazırlık kontrol listesini tamamlar

::: notes
Hedefleri okumayın; her birini bir cümleyle günlük dile çevirin. H1: "Kursta kaybolmayacaksınız." H2: "Bilgisayarınızın neye yettiğini bileceksiniz." H7: "Para harcamadan ve parola sızdırmadan çalışacaksınız." Hedeflerin quiz ve mini projeyle birebir eşleştiğini, ders notunda izlenebilirlik tablosu olduğunu belirtin.
Süre: 1 dk
Soru: "Bu üç hedeften hangisi size en uzak geliyor?"
:::

## Bu modülün sonunda: araçlar ve hesaplar
<!-- type: hedefler -->

- **H3** — Terminal, metin editörü ve Git'i kurar; Git kimliğini yapılandırır
- **H4** — Bir repoyu klonlar, commit oluşturur ve GitHub'a gönderir
- **H5** — Red Hat hesabı açar, Developer Sandbox'ı etkinleştirir
- **H6** — Podman'ı kurar, test container'ı çalıştırır, `linux-lab` ortamını başlatır

::: notes
Bu dört hedefin her biri bir laba karşılık gelir: H3 LAB-00-02, H4 LAB-00-03, H5 LAB-00-04, H6 LAB-00-05. Kurulumların ders zamanını yediğini, bu yüzden bazı labların ders öncesi ödev olarak verilmiş olabileceğini hatırlatın. Ödev modeli kullandıysanız burada kimlerin hangi labı bitirdiğini el kaldırarak yoklayın.
Süre: 1 dk
Soru: "Bu araçlardan hangisi bilgisayarınızda zaten kurulu?"
:::

## Gündem: yedi bölüm, beş lab
<!-- type: gundem -->

- **Kurs haritası ve çalışma yöntemi** — Tartışma: profile göre giriş noktası
- **Bilgisayar ve ortam haritası** — Ardından LAB-00-01
- **Terminal, shell ve editör** — Ardından LAB-00-02
- **Git ve GitHub temelleri** — Canlı demo, ardından LAB-00-03
- **Red Hat hesabı ve Developer Sandbox** — Ardından LAB-00-04
- **Podman, `linux-lab`, güvenlik ve maliyet** — Ardından LAB-00-05
- **"Hazırım" listesi ve kapanış** — Mini proje, quiz

::: notes
Dersin ritmini anlatın: her bölümde kısa bir anlatım var, bölüm bir lab slaytıyla bitiyor ve o lab hemen yapılıyor. Slayt ve lab konu konu birlikte ilerliyor; "önce bütün teori, sonra bütün lablar" düzeni yok. Molaların yerini söyleyin. Tek oturumda toplam süre yaklaşık dört saattir; ödev modelinde ilk ders yaklaşık iki buçuk saat sürer.
Süre: 1 dk
Soru: "Ders öncesi ödev olarak hangi lablara başlayabildiniz?"
:::

## Kurs haritası ve çalışma yöntemi
<!-- type: bolum -->

Kurs nasıl kurgulandı, materyal nasıl okunur, repo nasıl kullanılır?

- Beş seviye ve altı adımlı modül akışı
- Profiller ve giriş noktaları
- Lab okuma kuralları, uyarı kutuları
- Repo haritası, kimlikler, kanıt durumları

> Bu kursa hangi profilden geliyorsunuz ve kursun sonunda ne yapabilmek istiyorsunuz?

::: notes
Tanışma turunu burada yapın: herkes adını, ne iş yaptığını ve kurstan beklentisini bir cümleyle söylesin. Yanıtları tahtaya profil tablosu olarak yazın; birkaç slayt sonra profil tablosunda geri döneceksiniz. Bu bölümün sonunda lab yok, kısa bir tartışma var.
Süre: 8 dk
Soru: "Bu kursa hangi profilden geliyorsunuz ve kursun sonunda ne yapabilmek istiyorsunuz?"
:::

## Beş seviye, her biri bir bitirme projesiyle kapanır
<!-- type: tablo widths=1.9,2.6,1.75,5.6 -->

Her seviye bir öncekinin üzerine kurulur.

| Seviye | Ad | Modüller | Seviye sonunda |
|---|---|---|---|
| Seviye 0 | Ön Hazırlık | M00–M04 | Terminal, container image'ı, temel Kubernetes YAML'ı |
| Seviye 1 | Başlangıç | M05–M08 | OpenShift'te uygulama dağıtma, yayımlama, sorun giderme |
| Seviye 2 | Orta / Yönetici | M09–M19 | Cluster yönetimi, ağ, depolama, sıfırdan kurulum |
| Seviye 3 | İleri | M20–M31 | OpenShift Virtualization, otomasyon, CI/CD, GitOps |
| Seviye 4 | Uzman | M32–M37 | Ölçekleme, güvenlik, gözlem, yedekleme ve kurtarma |

::: notes
Tabloyu satır satır okumayın. Seviye 0 ve 1'in her zaman ücretsiz bir yolla tamamlanabildiğini vurgulayın. Her seviyenin bir bitirme projesiyle (capstone) kapandığını söyleyin; yalnızca CAP-00 ve CAP-01'i örnek verin: CAP-00 küçük bir web uygulamasını paketleyip Kubernetes'te çalıştırmak, CAP-01 üç parçalı bir uygulamayı OpenShift'e dağıtmak. Her seviyenin başında seviye tespit quizi olacağını, yeterli puanla seviyenin atlanabileceğini ekleyin (quizler hazırlanıyor).
Süre: 3 dk
Soru: "Hedefiniz hangi seviye ve neden?"
:::

## Her modül aynı altı adımı izler
<!-- type: adimlar -->

1. **Kavram anlatımı** — Slaytlar ve ders notu (`README.md`)
2. **Demo** — Konu canlı gösterilir
3. **Rehberli lab** — Her komutu açıklanmış, adım adım uygulama
4. **Challenge** — Yönlendirmesiz ek görev; yalnızca ipucu var
5. **Quiz** — 10–15 soruluk kısa ölçme (`quiz.md`)
6. **Mini proje** — Modülü bir araya getiren küçük görev

::: notes
Bu düzeni bir kez öğrenen kişinin her modülde nerede olduğunu bileceğini söyleyin. Kendi başına çalışanlar için demo adımının karşılığı, ders notundaki örnek komutları kendilerinin tekrarlamasıdır. Dersi kaçıran biri için ders notu ve labların tek başına yeterli olacak biçimde yazıldığını belirtin. Mini projelerin bilerek bitirme projelerine doğru biriktiğini ekleyin: bugün açılacak kişisel not reposu kurs boyunca kullanılacak.
Süre: 2 dk
Soru: "Rehberli lab ile challenge arasındaki fark sizce neden önemli?"
:::

## Profiller: herkes aynı yerden başlamaz
<!-- type: tablo widths=4.4,4.25,3.2 -->

M00'ı her profil yapar; bütün labların dayandığı ortam burada hazırlanır.

| Profil | Önerilen giriş | Hedef |
|---|---|---|
| P1 — Yeni başlayan | Seviye 0 | Seviye 1–2 |
| P2 — Yazılım geliştirici | Seviye 0 (hızlı) veya Seviye 1 | Seviye 1, sonra M28–M30 |
| P3 — Sistem / ağ yöneticisi | M03'ten itibaren | Seviye 2–3 |
| P4 — Sanallaştırma yöneticisi | Seviye 1 (hızlı), Seviye 2 | Seviye 3 |
| P5 — DevOps / platform mühendisi | Seviye 2 | Seviye 3–4 |

::: notes
Tanışma turunda tahtaya yazdığınız yanıtları bu tabloyla eşleştirin. Herkes kendine en yakın profili seçsin. Kritik mesaj: hangi profilde olursa olsun M00 atlanmaz, çünkü sonraki bütün lablar bugün kurulan ortama dayanır. Zaman daralırsa bu slaytı kısa geçebilirsiniz.
Süre: 2 dk
Soru: "Kendinizi hangi profile yakın görüyorsunuz; giriş noktanız neresi?"
:::

## Lab nasıl okunur?

- Komut blokları kopyalanmaya hazırdır; başlarında `$` yoktur
- `shell` bloğu üç işletim sisteminde de aynen çalışır
- `bash` yalnızca macOS/Linux, `powershell` yalnızca Windows içindir
- `text` bloğu komut değildir: örnek çıktı ya da dosya içeriği
- "Örnek çıktı" birebir eşleşmez; sürüm, tarih ve adlar değişir

> Komut kopyalanmadan önce okunur: ne yaptığı anlaşılmayan komut çalıştırılmaz.

::: notes
Bir lab dosyasını ekranda açıp başlıklarını gösterin: Amaç, Ön Koşullar, Adımlar, Doğrulama, Sık Karşılaşılan Hatalar, Temizlik, Challenge. Blok etiketinin komutun nerede çalışacağını söylediğini örnekle gösterin. "Örnek çıktı" konusunda net olun: amaç çıktının neye benzeyeceğini göstermektir; sürüm numarası veya ad farkı hata değildir. Not tutma alışkanlığını burada anın: hata ve çözümünü yazmak, aynı sorunla ikinci karşılaşmada saatler kazandırır.
Süre: 2 dk
Soru: "Çıktınız örnek çıktıdan farklıysa ilk neye bakarsınız?"
:::

## Uyarı kutuları: beş tür, beş anlam
<!-- type: tablo widths=4.0,7.85 -->

| Kutu | Anlamı |
|---|---|
| Not | Ek bilgi; okunur ama acil değildir |
| İpucu | İşi kolaylaştıran kısayol ya da alışkanlık |
| Dikkat | Sık hata yapılan yer; atlanırsa sonraki adımlar bozulur |
| Uyarı (maliyet) | Bu adım para harcatabilir; Seviye 0–1'de zorunlu değildir |
| Uyarı (yıkıcı işlem) | Komut bir şeyi kalıcı olarak siler ya da değiştirir |

::: notes
Son iki kutunun üzerinde durun. "Uyarı (maliyet)" görülen yerde durulur: bu kursta Seviye 0 ve 1 için para harcatan zorunlu bir adım yoktur. "Uyarı (yıkıcı işlem)" görülen yerde komutun neyi sileceği ve hangi ortamda çalışıldığı kontrol edilir. Bugünkü labda bunun bir örneği gelecek: `linux-lab` ortamını silen komut.
Süre: 2 dk
Soru: "Hangi iki kutuyu gördüğünüzde durup düşünmeniz gerekir?"
:::

## Takılınca izlenecek sıra
<!-- type: adimlar -->

1. **Hata mesajı** — Sonuna kadar okunur; en önemli bilgi çoğu zaman son satırlardadır
2. **Labın hata tablosu** — "Sık Karşılaşılan Hatalar" bölümü
3. **Ders notu** — "Sık Karşılaşılan Sorunlar ve Sorun Giderme" bölümü
4. **Arama** — Mesajın ayırt edici kısmı, kişisel bilgiler çıkarılarak; önce resmî doküman
5. **Soru** — Amaç, komut, tam hata mesajı, işletim sistemi ve CPU mimarisi birlikte

::: notes
Bu slayt M00'ın gizli hedefidir: hata mesajını okuma alışkanlığı. Lablar sırasında yardım isteyen kişiye önce "Hata mesajı ne diyor?" diye soracağınızı şimdiden söyleyin. Soru sorarken beş bilginin birlikte verilmesini isteyin; "çalışmıyor" tek başına yeterli değildir. Paylaşılan çıktıdan kullanıcı adı, e-posta ve IP gibi bilgilerin çıkarılması gerektiğini ekleyin.
Süre: 2 dk
Soru: "İyi bir yardım talebinde hangi beş bilgi bulunur?"
:::

## Repo haritası: ne nerede durur?
<!-- type: tablo widths=4.6,7.25 -->

| Yol | İçerik |
|---|---|
| `START_HERE.md` | Başlangıç rehberi ve "Hazırım" kontrol listesi |
| `modules/MNN-slug/` | Modül: ders notu, lablar, quiz, hızlı not sayfası |
| `environments/` | Ortam profilleri ve kurulum kılavuzları |
| `docs/glossary.md` | Türkçe–İngilizce terimler sözlüğü |
| `evidence/` | Labların gerçekten çalıştırıldığını gösteren çıktılar |
| `versions.yaml` | Doğrulanmış sürümler ve doğrulama tarihleri |

::: notes
Repoyu tarayıcıda açıp bu altı yolu gösterin. Kursun modül modül yazıldığını, bazı klasörlerin henüz oluşmamış olabileceğini ve "hazırlanıyor" notunun bunu gösterdiğini söyleyin. Sürüm numaralarının ders notlarına bilerek yazılmadığını, tek kaynağın `versions.yaml` olduğunu vurgulayın. Repoyu LAB-00-03'te klonlayacaklar.
Süre: 2 dk
Soru: "Bir terimin Türkçe karşılığını nerede ararsınız?"
:::

## Kimlikler: her şeyin kısa bir adı var
<!-- type: tablo widths=2.6,4.4,4.85 -->

| Kimlik | Ne? | Örnek |
|---|---|---|
| `MNN` | Modül | `M00`, `M07` |
| `LAB-NN-NN` | Modül labı | `LAB-00-03`: M00'ın 3. labı |
| `ENV-NN` | Ortam profili | `ENV-00`: Developer Sandbox |
| `VM-NN` | Sanal makine labı | `VM-01` |
| `CAP-NN` | Bitirme projesi | `CAP-00` |
| `RB-NNN` | Sorun giderme el kitabı | `RB-018` |

::: notes
Çapraz başvuruların bu kimliklerle yapıldığını söyleyin: "bkz. LAB-00-03" görülen yerde ne aranacağı bellidir. Lab kimliğinde modül numarasının M harfi olmadan yazıldığına dikkat çekin. Sınıf kanalında soru sorarken de kimlik kullanılmasını isteyin: "LAB-00-05 Adım 3'te takıldım" gibi.
Süre: 1 dk
Soru: "LAB-07-02 hangi modülün kaçıncı labıdır?"
:::

## Kanıt durumu: bu lab gerçekten denendi mi?
<!-- type: iki-sutun -->

Her lab ve modülün en altında doğrulama durumu yazar.

### `DOCUMENTED` {amber}

- Yazıldı
- Gerçek ortamda baştan sona denenmedi
- Beklenmedik bir çıktı, materyalde düzeltilecek bir yer olabilir

### `FUNCTIONALLY_VERIFIED` {green}

- Gerçek ortamda baştan sona çalıştırıldı
- Çıktıları `evidence/` altında
- Kişisel bilgilerden arındırılmış

> M00 lablarının durumu şu an `DOCUMENTED`: görülen her farklılık bildirilir.

::: notes
Dokuz durum var ama sınıfta yalnızca bu ikisini anlatın; tam tablo ders notunda. Dürüst olun: M00 labları şu an DOCUMENTED durumunda, yani yazıldı ama henüz gerçek ortamda baştan sona denenmedi. Bu yüzden lablarda görülen her beklenmedik çıktı değerlidir; bildirilmesini isteyin. Sürüm ya da ad farkı normaldir; anlamca farklı bir sonuç ise materyalde düzeltilecek bir yer olabilir.
Süre: 2 dk
Soru: "Lab DOCUMENTED durumundaysa ve çıktınız örnekten farklıysa ne düşünürsünüz?"
:::

## Tartışma: giriş noktası ve hedef
<!-- type: quiz label="Tartışma" -->

- Profiliniz hangisi; kursa hangi seviyeden giriyorsunuz?
- Hedef seviyeniz için hangi bitirme projesini teslim etmeniz gerekir?
- Kendi başınıza mı çalışacaksınız, sınıfta mı; bu, demo adımını nasıl değiştirir?

> Bu bölümün labı yok. Sıradaki bölüm LAB-00-01 ile biter.

::: notes
İkişerli gruplarda iki dakika konuşsunlar, sonra iki üç kişiden yanıt alın. Yanıtları tahtadaki profil tablosuna işleyin. Giriş noktası M00'dan farklı olan kişilere M00'ın yine de herkes için zorunlu olduğunu hatırlatın. Bu bölümün sonunda lab yoktur; bir sonraki bölüm ilk labla bitecek.
Süre: 3 dk
Soru: "Profiliniz hangisi; kursa hangi seviyeden giriyorsunuz?"
:::

## Bilgisayar ve ortam haritası
<!-- type: bolum -->

Bir araç kurmadan önce, hangi bilgisayara kurulduğu bilinmelidir.

- Kurs boyunca sorulacak beş bilgi
- CPU mimarisi: `x86_64` ve `arm64`
- Kurs ortamları ve ücret durumu
- OpenShift Local gereksinimi, iki sürüm

> Neden bir şey kurmadan önce bilgisayarı salt-okunur komutlarla inceliyoruz?

::: notes
Soruyu sorun ve iki üç yanıt alın. Beklenen yanıtın özü: değiştirmeden gözlem yapılır; yanlış sürüm ya da yanlış mimari için kurulum önlenir; sorun gidermenin ilk kuralı da budur. Aynı alışkanlığın ileride bir OpenShift cluster'ında sorun giderirken de geçerli olacağını söyleyin. Ödev modelinde bu bölüm makine kartlarının kontrolüne dönüşür.
Süre: 1 dk
Soru: "Neden bir şey kurmadan önce bilgisayarı salt-okunur komutlarla inceliyoruz?"
:::

## Kurs boyunca sorulacak beş bilgi

- **İşletim sistemi ve sürümü** — kurulum yolu buna göre değişir
- **CPU mimarisi** — program ve image, işlemcinin mimarisi için derlenmiş olmalıdır
- **RAM** — sanal makine ve container'lar belleği paylaşır
- **Boş disk** — image ve sanal makine diskleri gigabaytlarca yer kaplar
- **Donanım sanallaştırma** — işlemci desteklese bile BIOS/UEFI'de kapalı olabilir

> LAB-00-01 komutları yalnızca bilgi okur: hiçbir ayarı değiştirmez, hiçbir şey kurmaz.

::: notes
Beş bilginin her birinin neden sorulduğunu birer cümleyle bağlayın. Sanallaştırma maddesinde durun: Podman macOS ve Windows'ta küçük bir sanal makine çalıştırır, OpenShift Local da bir sanal makinedir; bu özellik kapalıysa ikisi de çalışmaz. Kurumsal bilgisayarlarda BIOS ayarının BT ekibi dışında değiştirilmemesi gerektiğini şimdiden söyleyin. "Önce gözle, sonra değiştir" ilkesini vurgulayın.
Süre: 2 dk
Soru: "Bu beş bilgiden hangisini şu an ezbere biliyorsunuz?"
:::

## CPU mimarisi: iki aile
<!-- type: iki-sutun -->

### `x86_64` (diğer adı `amd64`)

- Çoğu Intel ve AMD bilgisayar
- Windows'ta `AMD64` yazar; Intel işlemcide de
- Bazı image'lar yalnızca bu mimari için yayımlanır

### `arm64` (diğer adı `aarch64`) {purple}

- Apple Silicon (M serisi) Mac'ler
- Bazı yeni Windows dizüstüleri
- Yanlış mimari: ya hiç çalışmaz ya da yavaş öykünmeyle çalışır

> `AMD64` bir mimari adıdır, üretici adı değildir.

::: notes
Bu ayrım kurs boyunca image ve araç indirmelerinde sürekli karşılarına çıkacak. En sık karışıklık: Windows'ta AMD64 yazısını "işlemcim AMD" diye yorumlamak. AMD64, x86_64 mimarisinin diğer adıdır ve Intel işlemcide de görünür. Öykünme (emulation) kavramını bir cümleyle açıklayın: başka mimari için derlenmiş program bir çeviri katmanında, yavaş çalışır.
Süre: 2 dk
Soru: "Bilgisayarınız sizce hangi mimaride; neye dayanarak söylüyorsunuz?"
:::

## Mimariyi öğrenmek tek komut
<!-- type: kod -->

```shell
# macOS / Linux
uname -m

# Windows (PowerShell)
$env:PROCESSOR_ARCHITECTURE
```

- `x86_64` = `AMD64`
- `arm64` = `aarch64` = `ARM64`
- M serisi Mac'te `x86_64` çıkıyorsa terminal Rosetta altındadır

::: notes
Komutu kendi terminalinizde çalıştırıp çıktıyı gösterin. Sınıfın dağılımını tahtaya adsız olarak yazın: kaç x86_64, kaç arm64. Apple Silicon Mac'te x86_64 çıkması bir tuzaktır: terminal Rosetta öykünme katmanında açılmıştır; bu durumda kurulan araçlar da yanlış mimaride olabilir. Diğer keşif komutlarının tamamı LAB-00-01'de, işletim sistemine göre ayrı başlıklarda duruyor.
Süre: 2 dk
Soru: "Komut sizde ne yazdı?"
:::

## Ortam haritası: hangi ortam, hangi modül?
<!-- type: tablo widths=4.9,3.2,3.75 -->

Seviye 0 ve Seviye 1 her zaman ücretsiz bir yolla tamamlanabilir.

| Ortam | Modüller | Ücret |
|---|---|---|
| Kendi bilgisayarı: terminal, Git, Podman | Bütün kurs | Ücretsiz |
| `linux-lab` | M01–M02 | Ücretsiz |
| Yerel Kubernetes | M04 | Ücretsiz |
| ENV-00 — Developer Sandbox | M05–M08 | Ücretsiz, 30 gün |
| ENV-01 — OpenShift Local (yerel) | M06–M10, isteğe bağlı | Ücretsiz; güçlü bilgisayar ister |
| ENV-01 — OpenShift Local (GCP VM) | M06–M10, isteğe bağlı | **Ücretli** |

::: notes
En önemli mesaj: ücretsiz yol her zaman vardır. Seviye 0 herkesin kendi bilgisayarında, Seviye 1 Developer Sandbox'ta yapılabilir. GCP sanal makinesi isteğe bağlıdır ve ücretlidir; hiç kimse ödemeye zorlanmaz. Yerel Kubernetes için ortam kararının M04'te verileceğini söyleyin. Seviye 3 ve sonrasındaki üç sunuculu düzen o seviyede ayrıca anlatılacak; bugün girmeyin.
Süre: 2 dk
Soru: "Seviye 1 için ücretsiz ana ortam hangisi?"
:::

## OpenShift Local kendi bilgisayarda çalışır mı?

- En az **4 fiziksel CPU çekirdeği**
- En az **10,5 GB boş bellek** — toplam değil, boş
- En az **35 GB depolama alanı**
- 8 GB ya da daha az RAM'li dizüstü bu asgariyi karşılamaz

> Kaynak: crc.dev kurulum sayfası (2026-12-07'de kontrol edildi). Güncel değerler `versions.yaml` dosyasındadır.

::: notes
Sayıların OpenShift ön ayarı (preset) için olduğunu ve resmî kurulum sayfasından alındığını söyleyin. "Boş bellek" ayrıntısına dikkat çekin: 16 GB RAM'li bir bilgisayarda bile tarayıcı ve diğer programlar açıkken 10,5 GB boş bellek bulunmayabilir. Bu asgariyi karşılamayan kişilerin bir şey kaybetmediğini hemen ekleyin; sıradaki slaytta iki yol var.
Süre: 2 dk
Soru: "8 GB RAM'li bir dizüstüyle Seviye 1'i nasıl yaparsınız?"
:::

## Seviye 1 için iki yol
<!-- type: iki-sutun -->

### ENV-00 — Developer Sandbox {green}

- Ücretsiz; kurulum yok
- Bütün Seviye 1 lablarında yeterli
- Yapılamayan adım lab içinde işaretlenir

### ENV-01 — GCP VM'de OpenShift Local {red}

- **Ücretli**; ödemeyi kullanan yapar
- VM durunca disk ücreti sürer
- İç içe sanallaştırma: desteklenmeyen, deneysel yapılandırma
- Ana host: RHEL 10, ücretsiz geliştirici aboneliğiyle

> GCP hiçbir zaman zorunlu değildir; ücretsiz yol her zaman vardır.

::: notes
İki yolu dengeli anlatın ama zorunlu olmadığını açıkça söyleyin. GCP yolunda maliyetin mantığını anlatın: sanal makine çalıştığı sürece işlemci ve bellek ücretlendirilir; durdurulunca bu ücret kesilir ama disk ücreti sanal makine silinene kadar sürer. Bu ders fiyat vermez; fiyatlar kurulum kılavuzunda doğrulanarak yazılacak. OpenShift Local'ın resmî dokümantasyonu iç içe sanallaştırmayı desteklemediğini söyler; GCP VM yolu bu yüzden deneyseldir. Host işletim sistemi olarak RHEL 10 seçildi: "kendi aboneliğini getir" (BYOS) image'ı, Red Hat hesabıyla gelen ücretsiz Developer Subscription for Individuals ile kaydedilir. Yedek sırası RHEL 9, ardından CentOS Stream.
Süre: 2 dk
Soru: "GCP sanal makinesini durdurduğunuzda hangi ücret devam eder?"
:::

## İki OpenShift sürümü birlikte: 4.22 ve 5.0

- Kurs iki sürüm çizgisini birlikte öğretir
- OpenShift Local 2.64.0 → OpenShift 4.22
- OpenShift Local 2.65.0 → OpenShift 5.0
- Yerinde yükseltme yok: kurulum silinir, yeniden oluşturulur
- Seviye 1 labları, iki sürümün ayrıştığı yerde ikisini de gösterir

::: notes
4.22'nin yaygın kullanılan, 5.0'ın yeni sürüm çizgisi olduğunu söyleyin. OpenShift Local'ın her sürümü belirli bir OpenShift sürümünü içerir; birinden diğerine geçmek için kurulum silinip yeniden yapılır. Bu bilgi bugün bir işlem gerektirmiyor; amaç, Seviye 1'de "hangi sürümdeyim?" sorusunun neden sorulacağını şimdiden duyurmak. Sürüm ayrıntılarının tek kaynağı `versions.yaml` dosyasıdır.
Süre: 1 dk
Soru: "İş yerinizde ya da çevrenizde hangi OpenShift sürümü kullanılıyor?"
:::

## LAB-00-01 — Bilgisayarınızı Tanıyın
<!-- type: lab -->

- **Süre:** 20 dk
- **Ortam:** Kendi bilgisayarı
- **Yetki:** Normal kullanıcı
- **Tür:** Rehberli; salt-okunur
- Beş bilgiyi komutlarla bulma
- Sonuçları "makine kartı"na yazma
- Kartı ortam gereksinimleriyle karşılaştırma
- Seviye 0 ve Seviye 1 için ortam seçme

> Kartın bütün satırları dolu, kişisel bilgi yok; seçilen ortam ve gerekçesi bir cümleyle yazılı.

::: notes
Labı başlatın: `labs/LAB-00-01-discover-your-machine.md`. Bu labın hiçbir şey kurmadığını ve hiçbir ayarı değiştirmediğini yüksek sesle söyleyin; yönetici yetkisi de gerekmez. Sınıfı dolaşın; en çok takılınan yerler Windows'ta sanallaştırma durumunu okumak ve Apple Silicon'da Rosetta altındaki terminaldir. Makine kartına seri numarası, bilgisayar adı, kullanıcı adı ve IP yazılmaması gerektiğini hatırlatın. Bitirenler challenge'a geçsin.
Süre: 1 dk
Soru: "Seçtiğiniz ortamı ve gerekçesini bir cümleyle söyler misiniz?"
:::

## Terminal, shell ve editör
<!-- type: bolum -->

Komutların yazıldığı yer ve dosyaların düzenlendiği araç.

- Terminal, shell ve istem (prompt)
- Hangi komut hangi shell'de çalışır?
- Neden düz metin editörü?
- Editörde üç ayar: UTF-8, LF, boşluk

> Word ile YAML dosyası yazılırsa ne olur?

::: notes
Soruyu sorun; beklenen yanıt: akıllı tırnak, görünmez biçim bilgisi, sekme ve satır sonu sorunları YAML'ı ve komutları bozar. Bu bölüm kısa; asıl iş LAB-00-02'de. Kurulum indirmeleri uzun sürebileceği için indirme sırasında "Takılınca izlenecek sıra" slaytını tekrar edebilirsiniz.
Süre: 1 dk
Soru: "Word ile YAML dosyası yazılırsa ne olur?"
:::

## Terminal ekrandır, shell tercümandır
<!-- type: tablo widths=3.2,5.15,3.5 -->

Terminal komutun yazıldığı penceredir; shell o metni yorumlayıp çalıştıran programdır.

| İşletim sistemi | Terminal | Varsayılan shell |
|---|---|---|
| Windows | Windows Terminal | PowerShell |
| Windows + WSL2 | Windows Terminal'de Linux sekmesi | `bash` |
| macOS | Terminal uygulaması | `zsh` |
| Linux | Dağıtımın terminal uygulaması | Genellikle `bash` |

::: notes
Kendi terminalinizi açıp istemi (prompt) gösterin: kullanıcı adı, bilgisayar adı, bulunulan klasör. Kurs materyalinde komutların başına istem yazılmadığını hatırlatın. Komut satırı arayüzü (CLI) terimini tanıtın: git, podman ve ileride oc birer CLI aracıdır. macOS'taki zsh ile Linux'taki bash'in Seviye 0 komutları için aynı davrandığını, fark olduğunda lablarda belirtileceğini söyleyin.
Süre: 2 dk
Soru: "Sizin bilgisayarınızda varsayılan shell hangisi?"
:::

## Kurs kuralı: hangi komut nerede çalışır?

- Linux komutları her zaman bir Linux shell'inde: `linux-lab`, WSL2 ya da Linux
- `git` ve `podman` üç işletim sisteminde aynıdır
- Windows'ta `git` ve `podman` PowerShell'de çalıştırılır
- Ayrışan adımlar lablarda Windows / macOS / Linux başlıklarıyla verilir

> Windows PowerShell'de gerçek programı çağırmak için `curl.exe` yazılır.

::: notes
Bu kural Windows kullananları rahatlatır: Linux öğrenmek için Windows'u silmek gerekmez; Linux komutları M01'den itibaren linux-lab içinde çalışacak. curl ayrıntısını açıklayın: PowerShell sürümüne bağlı olarak curl yazıldığında gerçek curl yerine PowerShell'in kendi web komutu çalışabilir; bu yüzden kursta Windows'ta curl.exe yazılır.
Süre: 2 dk
Soru: "Windows'ta bir Linux komutunu nerede çalıştırırsınız?"
:::

## Editörde doğru olması gereken üç ayar
<!-- type: adimlar -->

Öneri: VS Code. Bu üç ayarı yapabilen her düz metin editörü olur.

1. **Kodlama: UTF-8** — Türkçe karakterler (ç, ğ, ı, İ, ö, ş, ü) bozulmaz
2. **Satır sonu: LF** — CRLF ile kaydedilen betik Linux'ta `bad interpreter` hatası verir
3. **Girinti: boşluk** — YAML sekme karakterine izin vermez; kursta 2 boşluk

::: notes
Düz metin editörü ile kelime işlemci farkını bir cümleyle kurun. VS Code önerisinin gerekçesi: ücretsiz, üç işletim sisteminde çalışıyor, satır sonu ve kodlamayı durum çubuğunda gösteriyor. Başka editör kullanan kullanmaya devam edebilir. Satır sonu konusunu vurgulayın: Windows'ta en sık karşılaşılan sorun budur ve hata mesajı anlaşılması zor bir mesajdır. VS Code'un varsayılan olarak kullanım verisi (telemetri) gönderdiğini ve ayarlardan kapatılabildiğini not olarak ekleyin. Ayarların nasıl yapılacağı LAB-00-02'de.
Süre: 3 dk
Soru: "Windows'ta yazılan bir betik Linux'ta neden çalışmayabilir?"
:::

## LAB-00-02 — Terminal, Editör ve Git Kurulumu
<!-- type: lab -->

- **Süre:** 25 dk + indirme
- **Ortam:** Kendi bilgisayarı
- **Yetki:** Yerel yönetici (kurulum)
- **Tür:** Rehberli
- Terminali ve shell'i tanıma
- Editörü kurma; UTF-8, LF, boşluk ayarı
- Git'i kurma
- Git kimliğini ve varsayılan dalı ayarlama

> `git --version` sürüm yazar; `git config --global --list` ad ve e-postayı gösterir; editör UTF-8 ve LF ile kaydeder.

::: notes
Labı başlatın: `labs/LAB-00-02-terminal-editor-git-setup.md`. Uzun beklemeler: editör ve Git indirmeleri, macOS'ta Xcode Komut Satırı Araçları (birkaç dakikadan on dakikanın üstüne çıkabilir). Kurumsal bilgisayarda yönetici yetkisi olmayanlar için yönetici gerektirmeyen seçenekler labda yazılı; politikayı aşmayı önermeyin. Git kimliğinin bu labda ayarlanması şart: sonraki labda commit bunu ister.
Süre: 1 dk
Soru: "`git config --global --list` çıktınızda adınız ve e-postanız görünüyor mu?"
:::

## Git ve GitHub temelleri
<!-- type: bolum -->

Sürüm kontrolü (version control): kim, neyi, ne zaman, neden değiştirdi?

- Git ile GitHub farkı
- Bir dosyanın dört duraklı yolculuğu
- Günlük akış, `.gitignore`, kimlik doğrulama
- Canlı demo: ilk repo ve sır koruma

> `rapor-son.docx`, `rapor-son-gercekten-son.docx`… Bu sorunu daha önce nasıl çözdünüz?

::: notes
Dosya adlarıyla sürüm tutma örneği herkese tanıdık gelir; birkaç yanıt alın. Git'in burada öğrenilip kenara bırakılacak bir araç olmadığını söyleyin: kurs materyali Git'le yönetiliyor ve ileride görülecek GitOps yaklaşımında bir cluster'ın bütün yapılandırması bir Git reposunda duruyor. Bu bölüm bir canlı demoyla ve ardından LAB-00-03 ile bitiyor.
Süre: 1 dk
Soru: "Dosya sürümlerini bugüne kadar nasıl takip ettiniz?"
:::

## Git ve GitHub aynı şey değildir
<!-- type: iki-sutun -->

### Git

- Sürüm kontrolünü yapan program
- Bilgisayarda çalışır
- GitHub olmadan da çalışır

### GitHub {purple}

- Git repolarını internette barındıran hizmet
- Yedekleme ve paylaşım sağlar
- Repolar public ya da private olabilir

> Kısa tanımlar: repo, commit, dal (branch), uzak repo (remote) — ders notu bölüm 4.

::: notes
Dört kavramı sözlü olarak tanımlayın. Repo: Git'in izlediği klasör; gizli .git dizini bütün geçmişi tutar. Commit: değişikliklerin açıklamalı bir anlık görüntüsü; kimliği, yazarı, tarihi ve mesajı vardır. Dal: commit'lerin bir çizgisi; kursta varsayılan dal main. Uzak repo: reponun başka bir yerdeki kopyası; varsayılan adı origin.
Süre: 1 dk
Soru: "İnternet yokken commit oluşturabilir misiniz?"
:::

## Bir dosyanın Git'teki yolculuğu
<!-- type: adimlar -->

1. **Çalışma klasörü** — Dosya düzenlenir
2. **Hazırlık alanı (staging)** — `git add` ile sıradaki commit'e alınır
3. **Yerel repo** — `git commit` ile kalıcı anlık görüntü olur
4. **Uzak repo** — `git push` ile GitHub'a gönderilir

::: notes
Dört durağı soldan sağa anlatın ve dönüş yolunu sözle ekleyin: git pull ve git clone uzak repodan çalışma klasörüne getirir. Hazırlık alanı yeni başlayanların en çok karıştırdığı kavramdır: "bir sonraki commit'e girecekleri topladığım sepet" benzetmesini kullanın. Commit'in push edilene kadar yalnızca yerel bilgisayarda durduğunu vurgulayın.
Süre: 2 dk
Soru: "Commit ettiniz ama push etmediniz; değişiklik şu an nerede?"
:::

## Günlük akış: beş komut
<!-- type: kod -->

```shell
git pull
git status
git add notlar.md
git commit -m "Add notes"
git push
```

- `git status` en sık kullanılan komuttur
- Emin olunmayan her an çalıştırılır
- İlk kopyalama: `git clone <adres>`

::: notes
Sırayı anlatın: önce güncel hali al, dosyayı düzenle, durumu gör, hazırlık alanına ekle, commit oluştur, gönder. git status hiçbir şeyi değiştirmez; bu yüzden korkmadan, sık sık çalıştırılır. Commit mesajlarının kısa ve ne yapıldığını anlatan cümleler olması gerektiğini söyleyin. git log --oneline ile geçmişin kısa biçimde listelendiğini demoda göstereceksiniz.
Süre: 1 dk
Soru: "Hangi komut hiçbir şeyi değiştirmeden yalnızca durumu gösterir?"
:::

## Sırlar hiçbir repoya girmez

- Parola, token, pull secret, kubeconfig, özel anahtar, bulut kimlik bilgisi
- Repo private olsa bile kural geçerlidir
- Ekran görüntüsüyle de paylaşılmaz
- `.gitignore`: eşleşen dosyaları Git görmezden gelir, örnek `*.env`

> `.gitignore` yalnızca henüz commit edilmemiş dosyayı korur. Sızan sır geçersiz kılınır, yenisi oluşturulur.

::: notes
Bu, kursun değişmez kuralıdır; atlanamaz. Sır (secret) terimini tanımlayın: parola, token, özel anahtar gibi paylaşılmaması gereken bilgi. Private repoların da yanlışlıkla paylaşılabildiğini ya da public yapılabildiğini söyleyin. En kritik nokta alttaki kutudur: bir sır bir kez commit edilip gönderildiyse .gitignore'a eklemek onu geçmişten silmez; ilk iş o parolayı ya da token'ı geçersiz kılıp yenisini oluşturmaktır. Demoda bunu canlı göstereceksiniz.
Süre: 2 dk
Soru: "Parolanızı yanlışlıkla commit edip push ettiniz. `.gitignore`'a eklemek yeterli mi?"
:::

## GitHub'a kimlik doğrulama: parola çalışmaz
<!-- type: tablo widths=4.5,4.75,2.6 -->

GitHub, Git işlemlerinde hesap parolasıyla kimlik doğrulamayı kaldırmıştır.

| Yol | Nasıl çalışır? | Kimin için? |
|---|---|---|
| Git Credential Manager (GCM) | İlk `push`'ta tarayıcıdan giriş; bilgiyi güvenli saklar | Windows |
| Kişisel erişim belirteci (PAT) | Süreli, yetkisi sınırlı token; parola yerine girilir | macOS, Linux |
| SSH anahtarı | Açık anahtar GitHub'a eklenir | İsteğe bağlı |

::: notes
En sık görülen hata: git push sırasında GitHub hesap parolasını yazmak ve "Authentication failed" almak. Kişisel erişim belirtecini (personal access token, PAT) tanımlayın: parola yerine kullanılan, süreli ve yetkisi sınırlandırılabilen gizli anahtar. Token'a mutlaka son kullanma tarihi verilmesini ve hesapta iki adımlı doğrulamanın açılmasını önerin. Sınıf için seçtiğiniz kimlik doğrulama yöntemini burada duyurun; herkesin aynı yöntemi kullanması destek yükünü azaltır. SSH M01'de anlatılacak.
Süre: 1 dk
Soru: "`git push` 'Authentication failed' diyorsa ilk neden şüphelenirsiniz?"
:::

## Demo: ilk repo ve `.gitignore` ile sır koruma
<!-- type: demo -->

- **Süre:** 8 dk + sorular
- **Ortam:** Terminal + GitHub'da boş `m00-demo` reposu
- **Senaryo:** `instructor/demo-script.md`
- `git init -b main` ile boş klasörden repo
- Dosya → `git status` → `git add` → `git commit`
- `git push -u origin main` ile GitHub'a gönderme
- Kasıtlı hata: `db.env` adlı "parola" dosyası
- `.gitignore` ile engelleme, `git check-ignore -v` ile kanıt

> Token ekranda gösterilmez. Ağ yoksa push adımı atlanır; yerel adımlarla devam edilir.

::: notes
Adım adım senaryo `instructor/demo-script.md` dosyasında; komutları oradan izleyin. Demo öncesi kontrol: boş ve README'siz m00-demo reposu hazır, terminal yazı boyutu büyük, bildirimler kapalı, e-posta ve token ekranda görünmüyor. Lab aynı akışı clone ile yaptıracak; demo akışın init ile de kurulabildiğini ve .gitignore'un neyi koruyup neyi korumadığını gösterir. Push kimlik doğrulama hatası verirse bunu öğretim anına çevirin: hatayı birlikte okuyun. Demoyu şu cümleyle kapatın: .gitignore geçmişi temizlemez; sızan sır geçersiz kılınır.
Süre: 8 dk
Soru: "Şimdi `git add .` yazıp commit ve push yapsam ne olur?"
:::

## LAB-00-03 — GitHub Hesabı, Kurs Reposu ve İlk Commit
<!-- type: lab -->

- **Süre:** 25 dk
- **Ortam:** Kendi bilgisayarı + GitHub
- **Yetki:** Normal kullanıcı
- **Tür:** Rehberli
- GitHub hesabı ve kimlik doğrulama
- Kişisel not reposu: `openshift-notlarim`
- İlk commit ve `push`
- `.gitignore` ile sırları dışarıda tutma
- Kurs reposunu klonlama

> Commit GitHub'da görünür; `git status` temiz; kurs reposunda `git log -1` bir commit gösterir; hiçbir dosyada sır yok.

::: notes
Labı başlatın: `labs/LAB-00-03-github-first-repo.md`. Kurs reposunun adresini ve seçtiğiniz kimlik doğrulama yöntemini tahtaya yazın. En sık hatalar: parola ile push denemesi ve boş Git kimliği ("Please tell me who you are"). Önce ipucu verin: "Hata mesajı hangi yöntemin kaldırıldığını söylüyor?" Kişisel not reposunun kurs boyunca kullanılacağını, mini projenin de oraya yazılacağını hatırlatın. Challenge (pull request) ödeve kaydırılabilir.
Süre: 1 dk
Soru: "Commit'iniz GitHub'da görünüyor mu?"
:::

## Red Hat hesabı ve Developer Sandbox
<!-- type: bolum -->

Tek hesap; kurulum gerektirmeyen ücretsiz OpenShift deneme ortamı.

- Red Hat hesabı ücretsizdir
- Developer programı, indirmeler, pull secret, Sandbox için tek giriş
- Ücretsiz geliştirici aboneliğiyle bireysel RHEL kullanımı
- Bu modülde yalnızca etkinleştirme

> İlk kez bir OpenShift Web Console görmek için ne kadar kurulum gerekir sizce?

::: notes
Yanıt: hiç. Developer Sandbox tarayıcıdan açılır. Red Hat hesabının neye yaradığını sayın: Developer programı, ürün indirmeleri, OpenShift Local için gereken pull secret ve Sandbox. Aynı hesap ücretsiz Red Hat Developer Subscription for Individuals aboneliğini de verir; kursun GCP yolundaki RHEL host'u bunu kullanır. Red Hat'in ürün ve abonelik haritasının ayrıntısı M05'te; bugün yalnızca hesap açılıp Sandbox etkinleştiriliyor.
Süre: 2 dk
Soru: "İlk kez bir OpenShift Web Console görmek için ne kadar kurulum gerekir sizce?"
:::

## Developer Sandbox: nedir, ne değildir?
<!-- type: iki-sutun -->

### Nedir? {green}

- Ücretsiz; kredi kartı istenmez
- 30 gün erişim; telefon numarası gerekir
- Paylaşımlı cluster'da ayrılmış bir alan
- Seviye 1'in (M05–M08) ücretsiz ana ortamı

### Ne değildir? {red}

- cluster-admin yetkisi yok
- Kalıcı değil: süre dolunca kapanır
- Üretim ortamı değil: gerçek veri konmaz
- 12 saat kesintisiz çalışan Pod'lar silinir

> Önemli dosyalar (YAML, notlar) her zaman kendi Git reposunda tutulur.

::: notes
Bilgilerin resmî Sandbox sayfasından alındığını söyleyin (2026-12-07'de kontrol edildi). cluster-admin sınırını somutlaştırın: Operator kurmak, node yönetmek, cluster ayarlarını değiştirmek Sandbox'ta yapılamaz; bu yüzden Seviye 2 ve sonrasındaki yönetim labları için yeterli değildir. 30 gün konusunda dürüst olun: kendi hızında çalışan biri Seviye 1'e 30 günden sonra başlayabilir; resmî SSS sayfası yeni bir deneme başlatılabildiğini belirtiyor, güncel koşullar henüz doğrulanmadı. Herkes etkinleştirme tarihini notlarına yazsın.
Süre: 4 dk
Soru: "Developer Sandbox'ta neler yapamazsınız?"
:::

## LAB-00-04 — Red Hat Hesabı ve Developer Sandbox
<!-- type: lab -->

- **Süre:** 15 dk + bekleme
- **Ortam:** Tarayıcı, ENV-00
- **Yetki:** Red Hat hesabı
- **Tür:** Rehberli
- Red Hat hesabı açma
- Developer Sandbox'ı etkinleştirme
- OpenShift Web Console'a giriş
- Kullanıcı adını ve atanmış projeyi bulma

> Web Console açılıyor; kullanıcı adı ve proje görünüyor; Sandbox'ın üç sınırı sayılabiliyor.

::: notes
Labı başlatın: `labs/LAB-00-04-redhat-account-developer-sandbox.md`. Sandbox'ta hiçbir kaynak oluşturulmuyor; yalnızca girişin çalıştığı doğrulanıyor. Sık sorunlar: e-posta doğrulamasının atlanması (spam klasörüne baktırın) ve telefon doğrulamasında SMS'in gelmemesi. Numarayı +90 ile ve başında 0 olmadan girdirin. SMS bekleyen kişiyi bekletmeyin; LAB-00-05'e geçsin, sonra dönsün. Türkiye'den kayıt ve SMS davranışı henüz doğrulanmadı; gördüğünüz sorunu not alın.
Süre: 1 dk
Soru: "Web Console'da size atanmış projenin adı ne?"
:::

## Podman, `linux-lab`, güvenlik ve maliyet
<!-- type: bolum -->

Herkes için aynı Linux ve kurs boyunca değişmeyen kurallar.

- Podman ve Podman machine
- `linux-lab`: M01–M02'nin ortak Linux'u
- Maliyet ve güvenlik kuralları
- Kurumsal bilgisayar kısıtları

> macOS ve Windows'ta Podman neden bir sanal makineye ihtiyaç duyar?

::: notes
Soruyu sorun; yanıtı bir sonraki slaytta vereceksiniz. Çerçeveyi çizin: container kavramının ayrıntısı M03'te; bugün Podman yalnızca kurulup "çalışıyor mu" diye deneniyor. Kısa tanım yeterli: container, bir uygulamayı ve ihtiyaç duyduğu dosyaları birlikte paketleyip yalıtılmış biçimde çalıştıran hafif bir ortamdır; Podman onu çalıştıran açık kaynak araçtır. Güvenlik ve maliyet kuralları bu bölümdedir ve atlanamaz; indirme beklemelerinde anlatabilirsiniz.
Süre: 1 dk
Soru: "macOS ve Windows'ta Podman neden bir sanal makineye ihtiyaç duyar?"
:::

## Podman machine: Linux çekirdeği nereden gelir?
<!-- type: tablo widths=2.2,4.4,5.25 -->

Container'lar Linux çekirdeğinin özelliklerini kullanır.

| Sistem | Podman machine | Not |
|---|---|---|
| Linux | Gerekmez | Podman doğrudan çalışır |
| macOS | `podman machine init`, sonra `start` | Güncel Podman (6.x) yalnızca Apple Silicon'u destekler |
| Windows | WSL2 üzerinde çalışır | Windows 11 ister; kurulum programı WSL'i kendisi kurmaz |

::: notes
Bölüm açılışındaki sorunun yanıtı: macOS ve Windows'ta Linux çekirdeği yoktur; Podman önce küçük bir Linux sanal makinesi oluşturur ve container'ları onun içinde çalıştırır. Bilgisayar yeniden başlatılınca Podman machine kapanır; macOS ve Windows'ta her çalışma oturumunun başında podman machine start gerekir. Podman 6.0 ile Intel Mac ve Windows 10 desteği kaldırıldı; bu bilgisayarlar için alternatif yollar ders notunun 7. bölümünde ve labda yazılı: WSL2 içindeki Linux ya da bir Linux sanal makinesi.
Süre: 2 dk
Soru: "Bilgisayarı yeniden başlattıktan sonra `podman ps` hata veriyorsa ilk neye bakarsınız?"
:::

## `linux-lab`: saniyeler içinde açılıp sıfırlanan Linux
<!-- type: tablo widths=3.0,5.6,3.25 -->

M01–M02 lablarında herkes aynı Linux'u kullanır.

| İşlem | Komut | Dosyalar |
|---|---|---|
| İçine girme | `podman exec -it linux-lab bash` | — |
| Durdurma | `podman stop linux-lab` | Korunur |
| Yeniden başlatma | `podman start linux-lab` | Aynı dosyalarla açılır |
| Sıfırlama | `podman rm -f linux-lab` + yeniden oluşturma | **Hepsi kaybolur** |

::: notes
linux-lab'i şimdilik "küçük bir Linux makinesi" olarak tanıtın: Red Hat ailesinden, dnf ve systemd kullanan hafif bir ortam. Aslında bir container olduğunu M03'te görecekler. Sıfırlama satırında durun: podman rm -f onay sormadan siler; bu, uyarı kutularındaki yıkıcı işlem örneğidir. Dürüst olun: linux-lab için kullanılacak image'ın adı henüz kesinleşmedi; değeri sınıfta siz vereceksiniz. İlk oluşturma komutu labda yazılı. Podman kuramayanlar WSL2 ya da bir Linux sanal makinesi kullanabilir.
Süre: 2 dk
Soru: "Durdurmak ile sıfırlamak arasındaki fark nedir?"
:::

## Maliyet kuralları: varsayılan bütçe sıfır

- Seviye 0 ve Seviye 1'in her labı ücretsiz bir ortamla yapılabilir
- Kredi kartı ya da ödeme bilgisi isteyen adımda durulur
- Ücretli seçenek her zaman "Uyarı (maliyet)" kutusuyla işaretlidir ve isteğe bağlıdır
- Ücretli bulut sanal makinesi her oturum sonunda durdurulur
- Durdurmak compute ücretini keser; disk ücreti silinene kadar sürer

::: notes
Bu slayt ve sonraki slayt atlanamaz; zaman daralsa bile anlatın. Mesaj: bu kursta materyalin zorunlu kıldığı ücretli bir adım yoktur. Bir adım kredi kartı istiyorsa ya yanlış sayfadadırlar ya da isteğe bağlı bir yoldadırlar; dursunlar ve sorsunlar. Bulut kullananlar için alışkanlık: oturum bitince sanal makineyi durdurmak; işi tamamen bittiğinde silmek.
Süre: 2 dk
Soru: "Bir lab adımı kredi kartı isterse ne yaparsınız?"
:::

## Güvenlik kuralları: kurs boyunca değişmez

- Sırlar paylaşılmaz: repoya, sınıf kanalına, ekran görüntüsüne girmez
- Paylaşılan çıktıdan kullanıcı adı, e-posta ve IP çıkarılır
- Okunmamış betik çalıştırılmaz; kursun kendi betikleri dahil
- Yıkıcı komuttan önce: neyi siliyor, hangi ortamdayım?
- Güvenlik özelliğini kapatmak çözüm değildir; neden bulunur

::: notes
Her maddeyi bir örnekle bağlayın. Betik maddesi: ön kontrol betiği LAB-00-05'te çalıştırılacak; önce elle kontrol yapılacak, sonra betik açılıp okunacak. Son madde: bir şey çalışmadığında güvenlik duvarını, virüs korumasını ya da SELinux'u kapatmak sorunu gizler; kursta varsayılan çözüm olarak asla önerilmez. Yardım isterken çıktıda sır varsa önce silinmesi gerektiğini tekrar edin.
Süre: 2 dk
Soru: "İnternetten bulduğunuz bir kurulum betiğini çalıştırmadan önce ne yaparsınız?"
:::

## Kurumsal bilgisayar: politika aşılmaz

- Yönetici yetkisi olmayabilir: kurulum, WSL2 ve BIOS ayarı BT onayı ister
- Proxy ya da VPN `github.com`, `quay.io`, `registry.access.redhat.com` erişimini kesebilir
- Çözüm: BT ekibinden yardım, kişisel bilgisayar ya da alternatif yol
- Alternatif yollar: WSL2, Linux sanal makinesi, sınıf ortamı

::: notes
Net olun: şirket politikalarını aşmaya çalışmak bu kursun önerdiği bir yol değildir. Kurumsal bilgisayarla gelenleri şimdi belirleyin ve listeye alın; ders sonrasında takip edeceksiniz. Yönetici gerektirmeyen seçenekler var: VS Code'un kullanıcı kurulumu ve Git for Windows'un taşınabilir sürümü. Podman ve WSL2 için genellikle yönetici gerekir; bu kişilerle alternatif yolu birlikte belirleyin.
Süre: 1 dk
Soru: "Kurumsal bilgisayarla gelen var mı; yönetici yetkiniz var mı?"
:::

## LAB-00-05 — Podman, `linux-lab` ve Hazırlık Kontrolü
<!-- type: lab -->

- **Süre:** 30 dk + indirme
- **Ortam:** Kendi bilgisayarı
- **Yetki:** Yerel yönetici (kurulum)
- **Tür:** Rehberli + challenge
- Elle ön kontroller
- Podman kurulumu; Podman machine
- Test container'ı çalıştırma
- `linux-lab`: oluşturma, girme, durdurma
- Ön kontrol betiği: önce elle, sonra otomasyon

> `podman run --rm quay.io/podman/hello` mesaj yazar; `linux-lab` içinde `cat /etc/os-release` çalışır.

::: notes
Labı başlatın: `labs/LAB-00-05-podman-linux-lab-preflight.md`. Bu lab atlanamaz; M01 buna dayanır. Uzun bekleme podman machine init indirmesidir; maliyet ve güvenlik slaytlarını bu sırada anlatabilirsiniz. Sık hatalar: Windows'ta WSL kurulu değil, sanallaştırma BIOS'ta kapalı, macOS'ta podman machine start unutulmuş. linux-lab image değeri ya da ön kontrol betikleri henüz hazır değilse labdaki alternatif yolu ve elle kontrol tablosunu kullandırın. Temizlikte linux-lab durdurulur ama silinmez; M01'de kullanılacak.
Süre: 1 dk
Soru: "macOS ve Windows'ta `podman machine list` ne gösteriyor?"
:::

## "Hazırım" listesi ve kapanış
<!-- type: bolum -->

Ortam hazır mı? Bu soru, işin kendisinden önce gelir.

- En sık kurulum sorunları
- "Hazırım" kontrol listesi
- Mini proje: hazırlık raporu
- Özet, quiz, kaynaklar

> Yeni bir işte ilk gün size verilen kurulum listesinde en çok ne takılır?

::: notes
Gerçek hayat bağlantısını kurun: bir platform ekibine yeni katılan mühendise ilk gün bir işe başlama kontrol listesi verilir; VPN, Git, editör, container aracı, erişimler. En sık takılan yerler bugün görülenlerle aynıdır: proxy ve kapalı WSL2. İyi ekipler bu listeyi salt-okunur bir ön kontrol betiğine dönüştürür. Bugün yapılan iş bunun küçük bir modelidir.
Süre: 1 dk
Soru: "Yeni bir işte ilk gün size verilen kurulum listesinde en çok ne takılır?"
:::

## En sık beş sorun ve ilk bakılacak yer
<!-- type: tablo widths=5.6,6.25 -->

| Belirti | İlk bakılacak yer |
|---|---|
| Podman machine başlamıyor, "virtualization" hatası | BIOS/UEFI'de donanım sanallaştırma |
| `git push`: "Authentication failed" | Parola yerine PAT ya da GCM |
| "Please tell me who you are" | `git config --global --list` |
| `bad interpreter` ya da `$'\r'` hatası | Satır sonu: CRLF yerine LF |
| macOS: "cannot connect to Podman" | `podman machine list` |

::: notes
Bugün lablarda bu beş sorundan hangilerinin görüldüğünü sorun ve gerçek örnekler üzerinden gidin. Tam tablo ders notunun 11. bölümünde: teşhis komutu ve çözümüyle birlikte on iki satır. Her satırda aynı alışkanlığı gösterin: belirti, olası neden, teşhis, çözüm. Sınıfta gördüğünüz yeni hataları ders sonrasında saha notlarına yazın.
Süre: 1 dk
Soru: "Bugün bu sorunlardan hangisiyle karşılaştınız ve nasıl çözdünüz?"
:::

## "Hazırım" kontrol listesi: M00 maddeleri

Tek kaynak: `START_HERE.md`.

- Makine kartı dolu ve gereksinimlerle karşılaştırıldı
- Terminal, editör, Git kurulu; Git kimliği ayarlı
- GitHub hesabı açık; kurs reposu klonlandı; ilk commit gönderildi
- Red Hat hesabı açık; Developer Sandbox etkin
- Podman kurulu; test container'ı çalıştı; `linux-lab` çalışıyor
- Ağ erişimi denendi; ön kontrol sonucu iletildi

::: notes
START_HERE.md dosyasını ekranda açın ve listeyi sınıfla birlikte kontrol edin: her madde için el kaldırma. Listede M00 dışında iki madde daha var: oc aracı M06'da kurulacak, OpenShift Local ise isteğe bağlı. Maddeyi tamamlayamayan kişileri adsız notlarınıza alın; M01'den önce takip edin. Bütün maddeleri işaretleyen kişi sonraki modüle hazırdır.
Süre: 2 dk
Soru: "Listede işaretleyemediğiniz madde var mı; hangisi?"
:::

## Mini proje — Makine kartım ve hazırlık raporum
<!-- type: lab -->

- **Teslim:** Commit bağlantısı
- **Yer:** Kişisel repo, `hazirlik.md`
- **Ölçüt:** Eksiksizlik, sır içermeme, tutarlı gerekçe
- Makine kartı
- Kurulu araç sürümleri ve editör
- Seçilen ortam ve gerekçesi
- Karşılaşılan bir sorun ve çözümü

> Dosyada parola, token, telefon numarası, seri numarası ya da IP adresi bulunmaz.

::: notes
Mini projeyi tanıtın: LAB-00-03'te açılan kişisel repoya hazirlik.md adlı bir dosya yazılıp gönderilecek. Dört bölüm var: makine kartı, araç sürümleri, seçilen ortam ve gerekçesi, karşılaşılan bir sorun ve çözümü. Gerekçenin makine kartındaki değerlerle tutarlı olması gerekir. Hiç sorun yaşamayan kişi "en çok neyi merak ettim" sorusunu yanıtlar. Teslim tarihini söyleyin; mini proje ödeve kaydırılabilir. Private repo için erişim yöntemini belirtin.
Süre: 2 dk
Soru: "Raporunuzda hangi bilgiler kesinlikle bulunmamalı?"
:::

## Özet: bugün neler oldu?
<!-- type: ozet -->

- **Kurs** — Beş seviye, altı adımlı modül akışı, kimliklerle çapraz başvuru
- **Bilgisayar** — Beş bilgi, mimari ve seçilen ortam makine kartında
- **Araçlar** — Terminal, editör (UTF-8, LF, boşluk), Git, Podman, `linux-lab`
- **Hesaplar** — GitHub ve Red Hat; Developer Sandbox etkin
- **Kurallar** — Bütçe sıfır; sırlar repoya girmez; önce oku, sonra çalıştır
- **Alışkanlık** — Önce gözle, sonra değiştir; önce elle, sonra otomasyon

::: notes
Beş vurguyu tekrar edin: ücretsiz yol her zaman vardır; sırlar hiçbir repoya girmez; önce gözle sonra değiştir, önce elle sonra otomasyon; mimarinizi bilin; örnek çıktı birebir eşleşme beklemez. Sonraki modülü duyurun: M01 Linux Temelleri, linux-lab içinde çalışılacak. macOS ve Windows kullananlara her oturum başında podman machine start gerektiğini, herkese de derse başlamadan önce kurs reposunda git pull yapılmasını hatırlatın.
Süre: 1 dk
Soru: "Bugünden aklınızda kalan tek cümle ne?"
:::

## Quiz ve tartışma
<!-- type: quiz -->

- `.gitignore`'a eklemek, gönderilmiş bir sırrı neden korumaz?
- Developer Sandbox hangi lablar için yeterli değildir; neden?
- 8 GB RAM'li dizüstüyle Seviye 1 hangi ortamda yapılır?
- Hangisi repoya girmez: `hazirlik.md`, kubeconfig, `.gitignore`?

> Modül quizi: `quiz.md` — 10 soru. Hızlı not sayfası: `cheatsheet.md`.

::: notes
Dört soruyu sözlü tartışma olarak kullanın; her birinde önce sınıftan yanıt alın. Beklenen yanıtlar: sır geçmişte durur, geçersiz kılınıp yenisi oluşturulur; Sandbox'ta cluster-admin yoktur, Seviye 2 ve sonrasındaki yönetim labları yapılamaz; 8 GB ile ücretsiz yol ENV-00'dır; kubeconfig repoya girmez. Ardından modül quizini hatırlatın: quiz.md dosyasında on soru. Quizi ders sonunda ya da ödev olarak çözdürebilirsiniz.
Süre: 2 dk
Soru: "`.gitignore`'a eklemek, gönderilmiş bir sırrı neden korumaz?"
:::

## Kaynaklar
<!-- type: kaynak -->

Hepsi 2026-12-07 tarihinde kontrol edilmiştir; tam liste ders notu bölüm 15'te.

- **Podman kurulumu** — podman.io/docs/installation
- **Podman for Windows kılavuzu** — github.com/containers/podman (docs/tutorials)
- **Git kurulumu** — git-scm.com/install
- **GitHub kişisel erişim belirteçleri** — docs.github.com/en/authentication
- **Developer Sandbox ve SSS** — developers.redhat.com/developer-sandbox
- **OpenShift Local gereksinimleri** — crc.dev/docs/installing
- **WSL kurulumu** — learn.microsoft.com/en-us/windows/wsl/install
- **VS Code kurulumu ve telemetri** — code.visualstudio.com/docs

::: notes
Kaynakların hepsinin resmî dokümantasyon olduğunu ve tam adreslerin ders notunun 15. bölümünde durduğunu söyleyin. Arama yaparken önce bu resmî sayfalara bakılmasını önerin. Soruları alın, bir sonraki dersin tarihini ve o derse kadar yapılacakları söyleyin: eksik lablar, mini proje, quiz.
Süre: 1 dk
Soru: "Sormak istediğiniz ya da bugün açık kalan bir konu var mı?"
:::
