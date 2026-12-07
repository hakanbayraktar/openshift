# M00 — Kursa Giriş ve Çalışma Ortamının Hazırlanması

Bu ders notu, kursun nasıl işlediğini anlatır ve kurs boyunca kullanacağınız çalışma ortamını adım adım hazırlamanızı sağlar.

> **Seviye:** Seviye 0 — Ön Hazırlık · **Süre:** ~3,5 saat (teori 90 dk + lab ~115 dk) · **Durum:** DOCUMENTED
> **Uyumlu ortamlar:** Öğrenci bilgisayarı (Windows / macOS / Linux), ENV-00 (yalnızca hesap etkinleştirme) · **Gerekli yetki:** Kendi bilgisayarınızda yerel yönetici (yalnızca kurulum adımlarında)
> **Ön koşul modül:** Yok

## İçindekiler

1. [Genel Bakış](#1-genel-bakış)
2. [Öğrenme Hedefleri](#2-öğrenme-hedefleri)
3. [Ön Koşullar](#3-ön-koşullar)
4. [Terimler](#4-terimler)
5. [Konu Anlatımı](#5-konu-anlatımı)
   - 5.1 Kursun yapısı · 5.2 Nasıl çalışılır · 5.3 Reponun kullanımı · 5.4 Bilgisayarınızı tanıyın · 5.5 Ortam haritası · 5.6 Terminal ve shell · 5.7 Metin editörü · 5.8 Git ve GitHub temelleri · 5.9 Red Hat hesabı ve Developer Sandbox · 5.10 Podman ve `linux-lab` · 5.11 Lab güvenliği ve maliyet kuralları · 5.12 "Hazırım" kontrol listesi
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

Bu kurs, hiçbir ön bilgi varsaymadan Linux, ağ ve container temellerinden başlar; Kubernetes ve OpenShift üzerinden sanallaştırma, platform mühendisliği, güvenlik ve felaket kurtarmaya kadar ilerler. Materyal hem kendi başınıza çalışmanız hem de eğitmen eşliğindeki sınıf dersleri için yazılmıştır.

M00, kursun "sıfırıncı günü"dür. Burada üç şey yaparsınız:

1. Kursun nasıl kurgulandığını, materyalin nasıl okunacağını ve reponun nasıl kullanılacağını öğrenirsiniz.
2. Kendi bilgisayarınızı tanır, hangi çalışma ortamının size uygun olduğuna karar verirsiniz.
3. Terminal, metin editörü, Git, GitHub hesabı, Red Hat hesabı, Developer Sandbox ve Podman'ı hazırlarsınız.

Modülün çıktısı tek bir belgedir: **"Hazırım" kontrol listesi** ([`START_HERE.md`](../../START_HERE.md)). Listenin bütün maddeleri işaretlendiğinde sonraki modüllere geçmeye hazırsınız demektir.

> **Not:** Bu modülde henüz Linux, container veya OpenShift öğretilmez. Kurduğunuz araçları yalnızca "çalışıyor mu" diye denersiniz. Container kavramının ayrıntısı M03'te, OpenShift M05'ten itibaren gelir.

## 2. Öğrenme Hedefleri

Bu modülün sonunda katılımcı:

- **H1** — Kursun seviyelerini, modül akışını (anlatım → demo → rehberli lab → challenge → quiz → mini proje) ve repo düzenini **açıklayabilir**.
- **H2** — Kendi bilgisayarının işletim sistemini, CPU mimarisini, RAM'ini, boş diskini ve sanallaştırma desteğini salt-okunur komutlarla **belirleyebilir** ve kurs ortamlarından hangisine uygun olduğunu **seçebilir**.
- **H3** — Terminal, metin editörü ve Git'i **kurabilir**; Git kimliğini **yapılandırabilir**.
- **H4** — Bir repoyu **klonlayabilir**, değişiklik yapıp commit **oluşturabilir** ve GitHub'a **gönderebilir**.
- **H5** — Red Hat hesabı açıp Developer Sandbox'ı **etkinleştirebilir**.
- **H6** — Podman'ı **kurabilir**, bir test container'ı **çalıştırabilir** ve kurs için `linux-lab` ortamını **başlatabilir**.
- **H7** — Lab güvenliği ve maliyet kurallarını **listeleyebilir**; hazırlık kontrol listesini eksiksiz **tamamlayabilir**.

### Hedef izlenebilirlik tablosu

| Hedef | Lab adımı | Quiz | Mini proje |
|---|---|---|---|
| H1 | — (README 5.1–5.3; sınıf tartışması) | `quiz.md` | — |
| H2 | `LAB-00-01` adım 1–6 | `quiz.md` | Makine kartı, ortam gerekçesi |
| H3 | `LAB-00-02` adım 1–6 | — | Araç sürümleri |
| H4 | `LAB-00-03` adım 4–8 | `quiz.md` | Commit bağlantısı |
| H5 | `LAB-00-04` adım 1–4 | `quiz.md` | — |
| H6 | `LAB-00-05` adım 3–7 | — | Araç sürümleri |
| H7 | `LAB-00-05` adım 8–9; README 5.11 | `quiz.md` | Sır içermeme ölçütü |

## 3. Ön Koşullar

- **Bilgi:** Yok. Bir bilgisayarı günlük işler için kullanabiliyor, dosya indirip program kurabiliyor olmanız yeterli.
- **Ortam:** Windows, macOS veya Linux çalışan bir bilgisayar; güncel bir web tarayıcısı; internet bağlantısı.
- **Yetki:** Kurulum adımları için bilgisayarınızda yönetici yetkisi (Windows'ta "Yönetici olarak çalıştır", macOS ve Linux'ta `sudo`). Kurumsal bir bilgisayar kullanıyorsanız bu yetkiniz olmayabilir; bölüm 5.11'deki "Kurumsal bilgisayar" notunu okuyun.
- **Hesaplar:** Bu modülde iki ücretsiz hesap açacaksınız: GitHub ve Red Hat. Developer Sandbox kaydı için bir telefon numarası gerekir. Hiçbir adımda kredi kartı istenmez.
- **Sürümler:** Araç ve ürün sürümleri repo kökündeki `versions.yaml` dosyasında doğrulama tarihleriyle tutulur. Bu ders notu araç sürüm numarası vermez; kurulum adımları resmî sayfadaki güncel kararlı sürümü indirmenizi ister. Tek istisna Intel işlemcili Mac'lerdir (bkz. bölüm 7).

## 4. Terimler

| Terim | Açıklama |
|---|---|
| terminal | Komut yazıp çıktısını gördüğünüz pencere. |
| shell (kabuk) | Terminalde yazdığınız komutu yorumlayıp çalıştıran program: `bash`, `zsh`, PowerShell. |
| komut satırı arayüzü (command line interface, CLI) | Bir programı komut yazarak kullanma biçimi; `git`, `podman`, ileride `oc`. |
| CPU mimarisi (CPU architecture) | İşlemcinin komut kümesi ailesi. Kursta iki mimari önemlidir: `x86_64` (diğer adıyla `amd64`) ve `arm64` (diğer adıyla `aarch64`). |
| donanım sanallaştırma (hardware virtualization) | İşlemcinin sanal makineleri hızlı çalıştırmak için sunduğu destek (Intel VT-x, AMD-V, Apple Silicon'da Hypervisor çerçevesi). |
| sanal makine (virtual machine, VM) | Bir bilgisayarın içinde yazılımla oluşturulmuş, kendi işletim sistemi olan ikinci bir bilgisayar. |
| iç içe sanallaştırma (nested virtualization) | Bir sanal makinenin içinde başka bir sanal makine çalıştırmak. |
| metin editörü (text editor) | Biçimsiz düz metin dosyası düzenleyen program; VS Code, Notepad++, nano, vim. |
| karakter kodlaması (encoding) | Karakterlerin dosyada nasıl saklandığı. Kursta her dosya UTF-8'dir. |
| satır sonu (line ending) | Satırın bittiğini gösteren görünmez karakter(ler): Linux/macOS'ta `LF`, Windows'ta `CRLF`. |
| sürüm kontrolü (version control) | Dosyalardaki değişikliklerin geçmişini tutan sistem; kursta Git. |
| repo (repository) | Git'in izlediği dosyaların ve bütün geçmişlerinin bulunduğu klasör. |
| commit | Repodaki değişikliklerin açıklamalı, kalıcı bir anlık görüntüsü. |
| dal (branch) | Commit'lerin bağımsız ilerleyen bir çizgisi; varsayılan dal genellikle `main`. |
| uzak repo (remote) | Reponun başka bir sunucudaki (ör. GitHub) kopyası; varsayılan adı `origin`. |
| kişisel erişim belirteci (personal access token, PAT) | GitHub'da parola yerine kullanılan, süreli ve yetkisi sınırlandırılabilen gizli anahtar. |
| sır (secret) | Parola, token, özel anahtar gibi paylaşılmaması gereken bilgi. |
| Developer Sandbox | Red Hat'in ücretsiz, süreli, paylaşımlı OpenShift deneme ortamı (kursta ENV-00). |
| Web Console | OpenShift'in tarayıcıdan kullanılan yönetim arayüzü. |
| container | Bir uygulamayı ve ihtiyaç duyduğu dosyaları birlikte paketleyip yalıtılmış biçimde çalıştıran hafif ortam. Ayrıntısı M03'te. |
| Podman | Container çalıştırmak için kullanacağımız açık kaynak araç. |
| Podman machine | macOS ve Windows'ta Podman'ın container'ları çalıştırmak için oluşturduğu küçük Linux sanal makinesi. |
| `linux-lab` | M01–M02'de kullanacağımız, Podman üzerinde çalışan hafif Linux ortamı. |
| ön kontrol (preflight) | Bir işe başlamadan önce gereksinimlerin karşılandığını doğrulayan salt-okunur kontroller. |

Kursun bütün terimleri için tek kaynak: [`docs/glossary.md`](../../docs/glossary.md).

---

## 5. Konu Anlatımı

### 5.1 Kursun yapısı

#### Seviyeler

Kurs beş seviyeden oluşur. Her seviye bir öncekinin üzerine kurulur ve bir bitirme projesiyle (capstone) kapanır.

| Seviye | Ad | Modüller | Seviye sonunda yapabilecekleriniz |
|---|---|---|---|
| Seviye 0 | Ön Hazırlık | M00–M04 | Terminalde rahat çalışırsınız; container image'ı oluşturup çalıştırırsınız; temel Kubernetes nesnelerini YAML ile tanımlarsınız. |
| Seviye 1 | Başlangıç | M05–M08 | OpenShift üzerinde bir uygulamayı dağıtır, yapılandırır, dışarıya açar ve temel sorunlarını giderirsiniz. |
| Seviye 2 | Orta / Yönetici | M09–M19 | Cluster'ı yönetir, ağ ve depolamayı yapılandırır, cluster'ı sıfırdan kurar ve yaşam döngüsünü işletirsiniz. |
| Seviye 3 | İleri | M20–M31 | OpenShift Virtualization ile sanal makine işletir; otomasyon, CI/CD, GitOps, geliştirici portalı ve SSO kurarsınız. |
| Seviye 4 | Uzman | M32–M37 | Platformu ölçekler, güvenli kılar, gözlemler, yedekler ve kurtarırsınız; müşteri tarzı bir platformu uçtan uca teslim edersiniz. |

#### Modül akışı

Her modül aynı altı adımı izler. Bu düzeni bir kez öğrendiğinizde her modülde nerede olduğunuzu bilirsiniz.

| Adım | Ne olur? | Nerede? |
|---|---|---|
| 1. Kavram anlatımı | Konu slaytlarla ve bu ders notuyla anlatılır. | `README.md`, slaytlar |
| 2. Eğitmen demosu | Eğitmen konuyu canlı gösterir. Kendi başınıza çalışıyorsanız ders notundaki örnekleri izleyin. | Sınıfta |
| 3. Rehberli lab | Adım adım, her komutu açıklanmış uygulama. | `labs/LAB-NN-NN-...md` |
| 4. Challenge | Labın sonunda, yönlendirme olmadan yapacağınız ek görev; yalnızca ipucu verilir. | Lab içindeki "Challenge" bölümü |
| 5. Quiz | 10–15 soruluk kısa ölçme. | `quiz.md` |
| 6. Mini proje | Modülü bir araya getiren küçük görev. | README "Mini Proje" bölümü |

#### Öğrenci profilleri ve giriş noktaları

Herkes kursa aynı yerden başlamak zorunda değildir. Kendinize en yakın profili seçin:

| Profil | Tanım | Önerilen giriş | Hedef |
|---|---|---|---|
| P1 — Yeni başlayan | Öğrenci, yeni mezun, kariyer değiştiren; Linux ve container deneyimi yok | Seviye 0 | Seviye 1–2 |
| P2 — Yazılım geliştirici | Uygulama yazıyor; container'ı az biliyor, platformu bilmiyor | Seviye 0 (hızlı geçiş) veya Seviye 1 | Seviye 1, sonra M28–M30 |
| P3 — Sistem / ağ yöneticisi | Linux veya Windows yönetiyor; Kubernetes bilmiyor | M03'ten itibaren | Seviye 2–3 |
| P4 — Sanallaştırma yöneticisi | VMware, RHV veya Hyper-V yönetiyor; sanal makineleri OpenShift'e taşıyacak | Seviye 1 (hızlı), Seviye 2 | Seviye 3 |
| P5 — DevOps / platform mühendisi | Kubernetes biliyor; OpenShift, sanallaştırma ve SRE derinliği istiyor | Seviye 2 | Seviye 3–4 |

Hangi profilde olursanız olun **M00'ı herkes yapar**; çünkü bütün labların dayandığı ortam burada hazırlanır.

#### Seviye tespit quizi

Her seviyenin başında bir seviye tespit quizi bulunur (`docs/assessments/`, hazırlanıyor). Yeterli puan alırsanız o seviyeyi atlayabilirsiniz. Atladığınız seviyenin ders notları yine de başvuru kaynağı olarak elinizin altındadır.

#### Bitirme projeleri (capstone)

| Proje | Seviye | Kısaca |
|---|---|---|
| CAP-00 | 0 | Küçük bir web uygulamasını `Containerfile` ile paketleme, registry'ye gönderme ve Kubernetes manifest'leriyle çalıştırma |
| CAP-01 | 1 | Ön yüz + API + veritabanından oluşan bir uygulamayı OpenShift'e dağıtma, yapılandırma ve Route ile yayımlama |
| CAP-02 | 2 | Bir cluster'ı sıfırdan kurup kiracılar için hazırlama ve işletmeye devretme |
| CAP-03 | 3 | VM ve container iş yüklerinin GitOps ile yönetildiği bir platform |
| CAP-04 | 4 | Müşteri tarzı tam platform: güvenlik, ölçekleme, izleme, yedekleme, DR tatbikatı |

Modüllerdeki mini projeler bilerek bu capstone'lara doğru birikir. Örneğin M00 mini projesinde oluşturacağınız kişisel not reposunu kurs boyunca kullanacaksınız.

### 5.2 Nasıl çalışılır

#### Kendi başınıza mı, sınıfta mı?

- **Kendi başınıza çalışıyorsanız:** Her modülde önce ders notunu baştan sona okuyun, sonra labları sırayla yapın. "Eğitmen demosu" adımını ders notundaki örnek komutlarla kendiniz tekrarlayın.
- **Sınıfta çalışıyorsanız:** Eğitmen anlatır ve gösterir, siz labı yaparsınız. Dersi kaçırırsanız ders notu ve lablar tek başına yeterlidir; materyal bunun için yazılmıştır.

#### Lab nasıl okunur?

Her lab aynı başlıkları taşır: Amaç, Seviye & Süre, Ön Koşullar, Uyumlu Ortamlar, Senaryo, Adımlar, Doğrulama, Sık Karşılaşılan Hatalar, Temizlik, Challenge, Eğitmen Notu ve Doğrulama Durumu.

- **Komut blokları** kopyalanıp yapıştırılmaya hazırdır. Başlarında `$` gibi bir istem işareti yoktur.
- Bloğun etiketi, komutun nerede çalışacağını gösterir:
  - `shell` etiketli bloklar üç işletim sisteminde de **aynen** çalışır: macOS/Linux terminalinde ve Windows PowerShell'de. Bunlar genellikle `git`, `podman`, `cd` ve `code` komutlarıdır.
  - `bash` etiketli bloklar yalnızca macOS/Linux terminalinde (veya `linux-lab`/WSL içinde) çalıştırılır.
  - `powershell` etiketli bloklar yalnızca Windows PowerShell'de çalıştırılır.
  - Etiket `text` ise o blok çalıştırılacak bir komut değildir (örnek çıktı, dosya içeriği).
- **"Örnek çıktı"** başlıklı bloklar, komutun çıktısının *neye benzeyeceğini* gösterir. Sizin çıktınızdaki sürüm numarası, tarih, ad ve boyutlar farklı olacaktır; bu normaldir. Gerçek bir çalıştırmadan alınmış çıktılar ayrıca belirtilir ve `evidence/` klasöründe saklanır.
- **Komutu kopyalamadan önce okuyun.** Her komutun altında ne yaptığı açıklanır. Ne yaptığını anlamadığınız bir komutu çalıştırmayın.

#### Uyarı kutuları

| Kutu | Anlamı |
|---|---|
| `> **Not:**` | Ek bilgi; okumadan geçmeyin ama acil değil. |
| `> **İpucu:**` | İşinizi kolaylaştıran kısayol veya alışkanlık. |
| `> **Dikkat:**` | Burada sık hata yapılır veya adımı atlamak sonraki adımları bozar. |
| `> **Uyarı (maliyet):**` | Bu adım para harcatabilir. Seviye 0–1'de böyle bir adım zorunlu değildir. |
| `> **Uyarı (yıkıcı işlem):**` | Bu komut bir şeyi kalıcı olarak siler veya değiştirir. Ne sileceğini anlamadan çalıştırmayın. |

#### Not tutma alışkanlığı

Kurs boyunca kendi notlarınızı tutun: çalıştırdığınız komutlar, aldığınız hatalar ve çözümleri, "bunu bilmiyordum" dediğiniz şeyler. M00'da bu notlar için kişisel bir GitHub reposu açacaksınız (`LAB-00-03`). Hatayı ve çözümünü yazmak, aynı sorunla ikinci kez karşılaştığınızda size saatler kazandırır.

#### Takıldığınızda izleyeceğiniz sıra

1. **Hata mesajını sonuna kadar okuyun.** Çoğu mesaj sorunun ne olduğunu açıkça söyler; genellikle en önemli bilgi son satırlardadır.
2. **Labın "Sık Karşılaşılan Hatalar" tablosuna bakın.**
3. **Ders notundaki "Sık Karşılaşılan Sorunlar" bölümüne bakın** (bu belgede bölüm 11).
4. **Arayın:** Hata mesajının ayırt edici kısmını, kullanıcı adı ve IP gibi kişisel bilgileri çıkararak arama motoruna yazın. Önce resmî dokümantasyondaki sonuçlara bakın.
5. **Soru sorun:** Eğitmeninize veya sınıf kanalına şunları birlikte yazın: ne yapmaya çalıştığınız, çalıştırdığınız komut, tam hata mesajı, işletim sisteminiz ve CPU mimariniz.

### 5.3 Reponun kullanımı

#### Dizin haritası

Kurs materyali tek bir Git reposunda durur. Önemli klasörler ve dosyalar:

| Yol | İçerik |
|---|---|
| `START_HERE.md` | Başlangıç rehberi ve "Hazırım" kontrol listesi |
| `modules/` | Kursun omurgası: her modül için bir klasör (`M00-...` – `M37-...`) |
| `modules/MNN-slug/README.md` | O modülün ders notu (bu dosya gibi) |
| `modules/MNN-slug/labs/` | O modülün labları |
| `modules/MNN-slug/quiz.md`, `cheatsheet.md` | Quiz soruları ve tek sayfalık komut özeti |
| `labs/vm/`, `labs/capstone/` | Modüller arası sanal makine labları ve bitirme projeleri |
| `environments/` | Ortam profilleri (`ENV-00`, `ENV-01`, ...) ve kurulum kılavuzları |
| `docs/glossary.md` | Türkçe–İngilizce terimler sözlüğü |
| `runbooks/` | Sorun giderme el kitapları (`RB-NNN`) |
| `scripts/` | Ön kontrol, sınıf ve temizlik betikleri |
| `evidence/` | Labların gerçekten çalıştırıldığını gösteren, kişisel bilgilerden arındırılmış çıktılar |
| `versions.yaml` | Doğrulanmış araç ve ürün sürümleri, doğrulama tarihleriyle |

> **Not:** Kurs modül modül yazılmaktadır. Bu tabloda adı geçen bazı klasör ve dosyalar henüz oluşturulmamış olabilir; "hazırlanıyor" diye işaretlenen bağlantılar ileride çalışır hale gelir.

#### Kimlikler (ID)

Kursta her şeyin kısa bir kimliği vardır. Çapraz başvurular bu kimliklerle yapılır ("bkz. `LAB-00-03`").

| Kimlik | Ne? | Örnek |
|---|---|---|
| `MNN` | Modül | `M00`, `M07` |
| `LAB-NN-NN` | Modül labı (modül numarası `M` olmadan + sıra) | `LAB-00-03` = M00'ın 3. labı |
| `ENV-NN` | Ortam profili | `ENV-00` = Developer Sandbox |
| `VM-NN` | Sanal makine labı | `VM-01` |
| `CAP-NN` | Bitirme projesi | `CAP-00` |
| `RB-NNN` | Sorun giderme el kitabı (runbook) | `RB-018` |

#### Kanıt durumları: "Bu lab gerçekten denendi mi?"

Her lab ve modülün en altında bir **doğrulama durumu** yazar. Öğrenci olarak bunun size söylediği şey şudur:

| Durum | Sizin için anlamı |
|---|---|
| `PLANNED` | Planlandı, henüz yazılmadı. |
| `DOCUMENTED` | Yazıldı, ama henüz gerçek bir ortamda baştan sona denenmedi. Bir adımda beklenmedik bir şey görürseniz büyük ihtimalle materyalde düzeltilecek bir yer bulmuşsunuzdur; eğitmeninize bildirin. |
| `STATICALLY_VALIDATED` | Komut ve dosyaların sözdizimi araçlarla denetlendi; yine de gerçek ortamda çalıştırılmadı. |
| `DEPLOYED` | Bir ortama uygulandı, ancak sonuç uçtan uca doğrulanmadı. |
| `FUNCTIONALLY_VERIFIED` | Gerçek bir ortamda baştan sona çalıştırıldı; çıktıları `evidence/` altında. |
| `FAILED` | Denendi, çalışmadı; nedeni kayıtlı. |
| `BLOCKED` | Bir engel var (donanım, bütçe, abonelik, erişim). |
| `UNSUPPORTED` | Bu ortamda desteklenmiyor. |
| `NOT_APPLICABLE` | Bu ortama uygulanamaz. |

### 5.4 Bilgisayarınızı tanıyın

Bir araç kurmadan önce, onu hangi bilgisayara kurduğunuzu bilmeniz gerekir. Kurs boyunca beş bilgi sürekli karşınıza çıkacak:

1. **İşletim sistemi ve sürümü.** Kurulum yolu işletim sistemine göre değişir. Bazı araçlar belirli bir sürümün altını desteklemez; örneğin OpenShift Local Windows'ta tam güncellenmiş Windows 11, macOS'ta macOS 15 veya üzerini ister (kaynak: bölüm 15).
2. **CPU mimarisi.** Bir programın veya container image'ının, işlemcinizin mimarisi için derlenmiş olması gerekir. Apple Silicon (M serisi) Mac'ler ve bazı yeni Windows dizüstüleri `arm64`, çoğu Intel/AMD bilgisayar `x86_64` mimarisindedir. Yanlış mimari için indirilen bir program ya hiç çalışmaz ya da yavaş bir öykünme (emulation) katmanında çalışır. İleride bazı image'ların yalnızca `x86_64` için yayımlandığını göreceksiniz; mimarinizi bilmek bu hataları tanımanızı sağlar.
3. **RAM.** Sanal makine ve container'lar belleği bilgisayarınızla paylaşır. OpenShift Local gibi araçlar çok bellek ister.
4. **Boş disk alanı.** Container image'ları ve sanal makine diskleri gigabaytlarca yer kaplar.
5. **Donanım sanallaştırma desteği.** Podman macOS ve Windows'ta küçük bir sanal makine çalıştırır; OpenShift Local da bir sanal makinedir. İşlemciniz destekliyor olsa bile bu özellik BIOS/UEFI ayarlarında kapalı olabilir.

**Neden salt-okunur keşif?** `LAB-00-01`'de kullanacağınız komutların hepsi yalnızca bilgi okur; hiçbir ayarı değiştirmez, hiçbir şey kurmaz. Bir sistemi tanımanın ilk kuralı, onu değiştirmeden önce gözlemlemektir. Bu alışkanlık ileride bir OpenShift cluster'ında sorun giderirken de geçerli olacak.

Komutların işletim sistemine göre özeti (ayrıntılı açıklamalar `LAB-00-01`'de):

| Bilgi | Windows (PowerShell) | macOS (Terminal) | Linux (terminal) |
|---|---|---|---|
| İşletim sistemi | `Get-CimInstance Win32_OperatingSystem` | `sw_vers` | `cat /etc/os-release` |
| CPU mimarisi | `$env:PROCESSOR_ARCHITECTURE` | `uname -m` | `uname -m` |
| İşlemci ve çekirdek | `Get-CimInstance Win32_Processor` | `sysctl -n machdep.cpu.brand_string`, `sysctl -n hw.physicalcpu` | `lscpu` |
| RAM | `Get-CimInstance Win32_ComputerSystem` | `sysctl -n hw.memsize` | `free -h` |
| Boş disk | `Get-PSDrive C` | `df -h ~` | `df -h ~` |
| Sanallaştırma | `systeminfo` (Hyper-V bölümü), Görev Yöneticisi | `sysctl kern.hv_support` | `grep -cwE 'vmx\|svm' /proc/cpuinfo`, `ls -l /dev/kvm` |

### 5.5 Ortam haritası

Kurs boyunca birden fazla çalışma ortamı kullanacaksınız. Her biri belirli modüller için seçilmiştir. Seviye 0 ve Seviye 1 her zaman **ücretsiz** bir yolla tamamlanabilir.

| Ortam | Nedir? | Hangi modüllerde? | Ücret |
|---|---|---|---|
| Kendi bilgisayarınız | Terminal, editör, Git, Podman | Bütün kurs boyunca | Ücretsiz |
| `linux-lab` | Podman üzerinde çalışan hafif Linux ortamı | M01–M02 | Ücretsiz |
| Yerel Kubernetes | Podman üzerinde küçük bir Kubernetes cluster'ı (ortam kararı M04'te verilecek) | M04 | Ücretsiz |
| **ENV-00** — Red Hat Developer Sandbox | Red Hat'in tarayıcıdan erişilen, paylaşımlı OpenShift ortamı | M05–M08 (Seviye 1'in ücretsiz ana yolu) | Ücretsiz, 30 günlük deneme |
| **ENV-01 (yerel)** — OpenShift Local | Tek düğümlü OpenShift'in kendi bilgisayarınızda bir sanal makine olarak çalışan sürümü | M06–M10 (isteğe bağlı) | Ücretsiz; güçlü bir bilgisayar gerektirir |
| **ENV-01 (GCP VM)** — Google Cloud'da Linux VM üzerinde OpenShift Local | Aynı OpenShift Local, bu kez buluttaki bir Linux sanal makinesinin içinde | M06–M10 (isteğe bağlı) | **Ücretli** — ödemeyi siz yaparsınız |
| 3 sunuculu GCP düzeni | KVM/libvirt ve KubeVirt/OpenShift Virtualization için | Seviye 3 ve sonrası | Ücretli; o seviyede ayrıca anlatılır |

#### OpenShift Local'ı nerede çalıştırabilirim?

OpenShift Local'ın kendi bilgisayarınızda çalışabilmesi için yüksek bir donanım gereksinimi vardır. Resmî dokümantasyona göre (crc.dev, 2026-12-07'de kontrol edildi) OpenShift ön ayarı (preset) en az **4 fiziksel CPU çekirdeği, 10,5 GB boş bellek ve 35 GB depolama alanı** ister. Kesin ve güncel değerler `versions.yaml` dosyasında tutulur. Dikkat edin: istenen, toplam bellek değil **boş** bellektir. Bu yüzden 8 GB veya daha az RAM'i olan bir dizüstü bilgisayar bu asgariyi karşılamaz.

Bu durumda iki yolunuz vardır:

1. **Seviye 1'i yalnızca Developer Sandbox (ENV-00) ile yapmak.** Bu yol ücretsizdir ve bütün Seviye 1 lablarında yeterlidir. ENV-00'da yapılamayan bir adım varsa lab içinde açıkça işaretlenir.
2. **OpenShift Local'ı Google Cloud (GCP) üzerindeki bir Linux sanal makinesine kurmak.** Bu yolda bilgisayarınız yalnızca tarayıcı ve SSH bağlantısı için kullanılır; ağır iş buluttaki sanal makinede yapılır. Kurulum kılavuzu: `environments/ENV-01-openshift-local/gcp-vm-install.md`.

   Kursun ana GCP host işletim sistemi **RHEL 10**'dur: GCP'nin "kendi aboneliğini getir" (bring your own subscription, BYOS) image'ı, Red Hat hesabınızla ücretsiz edindiğiniz **Red Hat Developer Subscription for Individuals** aboneliğiyle kaydedilir. RHEL 10 seçilmesinin bir nedeni de Red Hat'in sistem yöneticisi sertifikası sınavının (RHCSA, EX200) RHEL 10 tabanlı olmasıdır. RHEL 10 kullanılamazsa sırasıyla RHEL 9, ardından CentOS Stream yedek seçeneklerdir. GCP'nin kendi RHEL image'ları (BYOS olmayanlar) ayrıca lisans ücreti içerir; bu kursta kullanılmaz. Ayrıntılar kurulum kılavuzunda ve `versions.yaml` dosyasındadır.

> **Uyarı (maliyet):** GCP sanal makinesi **ücretli** bir seçenektir ve ödemeyi siz yaparsınız. Sanal makine **çalıştığı sürece** işlemci ve bellek (compute) için ücretlendirilir. Sanal makineyi durdurduğunuzda compute ücreti durur, ancak **diski için ücretlendirme durdurulmuş halde de sürer**; disk ancak silindiğinde ücret kesilir. Fiyatlar ve ücretsiz deneme kredisinin bu kullanıma uygunluğu kurulum kılavuzunda doğrulanarak verilecektir; bu ders notu fiyat vermez. Seviye 0 ve Seviye 1 için GCP **hiçbir zaman zorunlu değildir**; ücretsiz yol her zaman vardır.

> **Dikkat:** OpenShift Local'ın resmî dokümantasyonu iç içe sanallaştırmayı (nested virtualization) desteklemediğini açıkça söyler. GCP sanal makinesi içinde OpenShift Local çalıştırmak tam olarak böyle bir yapılandırmadır. Bu nedenle ENV-01 (GCP VM) yolu **desteklenmeyen / deneysel** bir yapılandırmadır: çalışabilir, ama Red Hat desteği kapsamında değildir ve beklenmedik sorunlar çıkabilir.

#### İki OpenShift sürümü: 4.22 ve 5.0

Bu kursta OpenShift'in iki sürüm çizgisi birlikte öğretilir: yaygın olarak kullanılan **OpenShift 4.22** ve yeni **OpenShift 5.0**. OpenShift Local'ın her sürümü belirli bir OpenShift sürümünü içerir:

| OpenShift Local sürümü | İçerdiği OpenShift sürümü |
|---|---|
| 2.64.0 | OpenShift Container Platform 4.22 |
| 2.65.0 | OpenShift Container Platform 5.0 |

OpenShift Local'da bir sürümden diğerine yerinde yükseltme (in-place upgrade) yoktur; farklı sürüme geçmek için kurulum silinip yeniden oluşturulur. Seviye 1 labları, iki sürümün farklı davrandığı yerlerde her ikisini de gösterir. Sürüm ayrıntıları `versions.yaml` dosyasındadır.

#### Zayıf bir bilgisayarla Seviye 0

Bilgisayarınız Podman'ı yerelde çalıştıramıyorsa (örneğin sanallaştırma kapalıysa ve açamıyorsanız, kurumsal kısıt varsa, bellek çok düşükse, Windows 10 veya Intel işlemcili bir Mac kullanıyorsanız) Seviye 0 lablarını şu yollardan biriyle yapabilirsiniz:

- **Windows'ta WSL2** içindeki bir Linux dağıtımı (ücretsiz).
- Halihazırda kullandığınız **herhangi bir Linux sanal makinesi** veya Linux bilgisayar (ücretsiz).
- Yukarıda anlatılan **GCP Linux sanal makinesi** (ücretli). 8 GB veya daha az RAM'li bir dizüstünüz varsa ve GCP yolunu zaten Seviye 1 için seçtiyseniz, Seviye 0 lablarını da aynı sanal makinenin içinde yapabilirsiniz.

Hangi yolu seçtiğinizi `LAB-00-01`'in sonunda makine kartınıza yazacak, gerekçesini mini projede açıklayacaksınız. Ortamların ayrıntılı karşılaştırması `LAB_ENVIRONMENTS.md` dosyasındadır (hazırlanıyor).

### 5.6 Terminal ve shell

**Terminal**, komut yazdığınız ve çıktısını gördüğünüz penceredir. **Shell** ise o pencerede yazdığınız metni yorumlayıp çalıştıran programdır. Terminal bir "ekran", shell onun arkasındaki "tercüman"dır. Komut beklerken shell'in satır başına yazdığı kısa metne **istem (prompt)** denir; genellikle kullanıcı adınızı, bilgisayar adınızı ve bulunduğunuz klasörü gösterir. Kurs materyalinde komutların başına istem yazılmaz.

| İşletim sistemi | Terminal | Varsayılan shell |
|---|---|---|
| Windows | Windows Terminal (Windows 11'de çoğunlukla hazır gelir) | PowerShell |
| Windows + WSL2 | Windows Terminal içinde Linux sekmesi | `bash` |
| macOS | Terminal uygulaması | `zsh` |
| Linux | Dağıtımın terminal uygulaması | Genellikle `bash` |

**Kurs kuralı:**

- Linux komutları (M01'den itibaren) her zaman bir Linux shell'inde çalışır: `linux-lab` içinde, WSL2 içinde veya Linux bilgisayarınızda.
- `git` ve `podman` komutları üç işletim sisteminde de aynıdır. Windows'ta bunları PowerShell'de çalıştırırsınız.
- İşletim sistemine göre değişen adımlar lablarda `#### Windows`, `#### macOS`, `#### Linux` alt başlıklarıyla ayrı verilir.
- macOS'taki `zsh` ile Linux'taki `bash` bu kursun Seviye 0 komutları için aynı davranır; fark olduğunda belirtilir.

> **Dikkat:** Windows PowerShell'de `curl` yazdığınızda, PowerShell sürümüne bağlı olarak gerçek `curl` programı yerine PowerShell'in kendi web komutu çalışabilir. Kursta Windows'ta gerçek programı çağırmak için `curl.exe` yazılır.

### 5.7 Metin editörü

Kurs boyunca YAML, Markdown, betik ve yapılandırma dosyaları düzenleyeceksiniz. Bunlar **düz metin** dosyalarıdır. Word gibi kelime işlemciler dosyaya görünmez biçim bilgisi ekler ve tırnak işaretlerini "akıllı tırnağa" çevirir; bu da YAML ve komutları bozar. Bu yüzden bir **metin editörü** kullanmalısınız.

**Öneri:** Visual Studio Code (VS Code). Ücretsizdir, üç işletim sisteminde çalışır, YAML ve Markdown'ı renklendirir, satır sonu ve kodlamayı durum çubuğunda gösterir. Başka bir editörü tercih ediyorsanız (Notepad++, Sublime Text, vim, nano...) onu kullanabilirsiniz; aşağıdaki üç ayarı yapabildiği sürece sorun yoktur.

> **Not:** VS Code varsayılan olarak kullanım verisi (telemetri) gönderir. İsterseniz ayarlardan `telemetry.telemetryLevel` değerini `off` yaparak kapatabilirsiniz. Eklentilerin kendi telemetri ayarları ayrıdır.

**Doğru ayarlanması gereken üç şey:**

1. **Karakter kodlaması: UTF-8.** Türkçe karakterlerin (ç, ğ, ı, İ, ö, ş, ü) bozulmaması için.
2. **Satır sonu: LF.** Linux'ta çalışacak dosyalarda satır sonu `LF` olmalıdır. Windows varsayılan olarak `CRLF` kullanır. Bir betik CRLF ile kaydedilirse Linux'ta `bad interpreter` veya `$'\r': command not found` gibi anlaşılması zor hatalar verir. **Windows'ta en sık karşılaşılan sorun budur.**
3. **Girinti: boşluk, sekme (Tab) değil.** YAML sekme karakterine izin vermez; girinti boşlukla yapılır. Kursta YAML için 2 boşluk kullanılır.

Bu ayarların VS Code'da nasıl yapılacağı `LAB-00-02`'dedir.

### 5.8 Git ve GitHub temelleri

#### Sürüm kontrolü neden gerekli?

Bir dosyanın `rapor-son.docx`, `rapor-son-gercekten-son.docx` diye çoğaldığını görmüşsünüzdür. **Sürüm kontrolü (version control)**, bu sorunu düzenli biçimde çözer: her değişikliği kimin, ne zaman ve neden yaptığını kaydeder; istediğiniz eski hale dönmenizi ve birden fazla kişinin aynı dosyalar üzerinde çalışmasını sağlar. Kurs materyalinin kendisi de Git'le yönetilir. İleride göreceğiniz GitOps yaklaşımında ise bir cluster'ın bütün yapılandırması bir Git reposunda durur; bu yüzden Git burada öğrenip kenara bırakacağınız bir araç değildir.

**Git**, sürüm kontrolünü yapan programdır ve bilgisayarınızda çalışır. **GitHub** ise Git repolarını internette barındıran bir hizmettir. Git, GitHub olmadan da çalışır; GitHub, repolarınızı yedeklemenizi ve başkalarıyla paylaşmanızı sağlar.

#### Temel kavramlar

- **Repo (repository):** Git'in izlediği bir klasör. Klasördeki gizli `.git` dizini bütün geçmişi tutar.
- **Commit:** Değişikliklerin açıklamalı bir anlık görüntüsü. Her commit'in benzersiz bir kimliği (hash), yazarı, tarihi ve mesajı vardır.
- **Hazırlık alanı (staging area):** Bir sonraki commit'e girecek değişiklikleri topladığınız ara bölge. `git add` dosyayı buraya koyar.
- **Dal (branch):** Commit'lerin bir çizgisi. Varsayılan dal kursta `main`'dir.
- **Uzak repo (remote):** Reponun başka bir yerdeki kopyası; klonladığınız reponun uzak adı varsayılan olarak `origin`'dir.

Bir dosyanın Git'teki yolculuğu dört yerden geçer:

```mermaid
flowchart LR
    A[Çalışma klasörü<br/>dosyayı düzenlersiniz] -- git add --> B[Hazırlık alanı<br/>staging]
    B -- git commit --> C[Yerel repo<br/>.git klasörü]
    C -- git push --> D[Uzak repo<br/>GitHub]
    D -- git pull / git clone --> A
```

#### Temel komutlar

| Komut | Ne yapar? |
|---|---|
| `git clone <adres>` | Uzak bir repoyu bütün geçmişiyle bilgisayarınıza kopyalar. |
| `git status` | Hangi dosyaların değiştiğini, hangilerinin hazırlık alanında olduğunu gösterir. En sık kullanacağınız komut budur; emin olmadığınız her an çalıştırın. |
| `git add <dosya>` | Dosyadaki değişikliği hazırlık alanına ekler. |
| `git commit -m "mesaj"` | Hazırlık alanındaki değişiklikleri bir commit olarak kaydeder. |
| `git log --oneline` | Commit geçmişini kısa biçimde listeler. |
| `git push` | Yerel commit'lerinizi uzak repoya gönderir. |
| `git pull` | Uzak repodaki yeni commit'leri alıp yerel dalınıza birleştirir. |

Günlük akış: `git pull` → dosyayı düzenle → `git status` → `git add` → `git commit` → `git push`.

#### `.gitignore`

Bazı dosyaların repoya hiç girmemesi gerekir: parola dosyaları, kubeconfig, geçici dosyalar, büyük çıktılar. Reponun kökündeki `.gitignore` dosyasına yazılan kalıplarla eşleşen dosyaları Git görmezden gelir. Örneğin `*.env` satırı, adı `.env` ile biten bütün dosyaları dışarıda bırakır.

> **Dikkat:** `.gitignore` yalnızca **henüz commit edilmemiş** dosyaları korur. Bir sırrı bir kez commit edip GitHub'a gönderdiyseniz, `.gitignore`'a eklemek onu geçmişten silmez. Bu durumda yapılacak ilk iş o sırrı (parolayı, token'ı) **geçersiz kılıp yenisini oluşturmaktır**.

#### GitHub'a kimlik doğrulama

GitHub, Git işlemlerinde hesap parolasıyla kimlik doğrulamayı kaldırmıştır. HTTPS üzerinden `git push` yaparken parolanız çalışmaz. Bunun yerine şu yollardan biri kullanılır:

| Yol | Nasıl çalışır? | Kursta kimin için? |
|---|---|---|
| Git Credential Manager (GCM) | İlk `push`'ta tarayıcıda GitHub'a giriş yaptırır ve kimlik bilgisini güvenli biçimde saklar. Windows için Git kurulumuyla birlikte gelir. | Windows (önerilen) |
| Kişisel erişim belirteci (PAT) | GitHub'da süreli, yalnızca seçtiğiniz repolara yetkili bir token oluşturursunuz; Git parola sorduğunda parolanız yerine bu token'ı yapıştırırsınız. | macOS ve Linux (önerilen) |
| SSH anahtarı | Bilgisayarınızda bir anahtar çifti oluşturup açık anahtarı GitHub'a eklersiniz. | İsteğe bağlı; SSH M01'de anlatılır |

macOS'ta Apple'ın Git'i, girdiğiniz token'ı Anahtar Zinciri'nde (Keychain) saklayan bir yardımcıyla gelir. Linux'ta token'ı bellekte geçici olarak tutan bir yardımcı ayarlanır. Ayrıntılar `LAB-00-03`'tedir.

#### Sır commit etmeme kuralı

Bu kursun değişmez kuralıdır: **parola, token, pull secret, kubeconfig, özel anahtar (private key) ve bulut kimlik bilgileri hiçbir zaman commit edilmez**, hiçbir repoya eklenmez, ekran görüntüsüyle de paylaşılmaz. Bir repo private bile olsa bu kural geçerlidir; private repolar da yanlışlıkla paylaşılabilir veya public yapılabilir.

### 5.9 Red Hat hesabı ve Developer Sandbox

#### Neden Red Hat hesabı?

Red Hat hesabı; Red Hat Developer programına, ürün indirmelerine, OpenShift Local için gereken pull secret'a ve Developer Sandbox'a tek bir girişle erişmenizi sağlar. Hesap ücretsizdir. Aynı hesap size ücretsiz **Red Hat Developer Subscription for Individuals** aboneliğini de verir; bu abonelikle bireysel öğrenme ve geliştirme için RHEL kullanabilirsiniz (kursun GCP host'u bu yolu kullanır, bkz. 5.5). Red Hat'in ürün ve abonelik haritasının ayrıntısı M05'te anlatılır; burada yalnızca hesabı açar ve Sandbox'ı etkinleştirirsiniz.

#### Developer Sandbox nedir?

Developer Sandbox (kursta **ENV-00**), Red Hat'in kurulum gerektirmeyen, ücretsiz OpenShift deneme ortamıdır. Tarayıcınızdan Web Console'a girer, uygulama dağıtır, `oc` komut satırı aracıyla çalışırsınız. Seviye 1'in (M05–M08) ücretsiz ana ortamı budur.

Resmî sayfaya göre (2026-12-07'de kontrol edildi):

- Ücretsizdir; **kredi kartı istenmez**.
- Erişim **30 gün** sürer.
- Kayıt için bir Red Hat hesabı ve **geçerli bir telefon numarası** gerekir. Red Hat, numaranın sahte hesapları engellemek için istendiğini ve başka amaçla kullanılmayacağını belirtir.
- Paylaşımlı, çok kiracılı (multi-tenant) bir OpenShift cluster'ında size ayrılmış bir alan verilir.
- Kesintisiz 12 saat çalışan Pod'lar silinir; uygulama tanımlarınız korunur ve yeni Pod başlatılabilir.

#### Developer Sandbox ne değildir?

- **cluster-admin yetkisi yoktur.** Cluster'ın tamamını yöneten işlemler (Operator kurmak, node'ları yönetmek, cluster ayarlarını değiştirmek) Sandbox'ta yapılamaz. Bu kursun Seviye 2 ve sonrasındaki yönetim labları için Sandbox yeterli değildir.
- **Kalıcı değildir.** Süre dolduğunda ortam kapanır. Önemli dosyalarınızı (YAML, notlar) her zaman kendi Git reponuzda tutun.
- **Üretim ortamı değildir.** Gerçek müşteri verisi, parola veya kişisel veri koymayın.

> **Not:** Sandbox'ı bu modülde etkinleştiriyorsunuz; ancak Sandbox'ı asıl kullanacağınız Seviye 1, kendi hızınızda çalışıyorsanız 30 günden daha sonra başlayabilir. Süre dolarsa resmî SSS sayfası, çalışmanızı dışa aktarıp yeni bir 30 günlük deneme başlatabileceğinizi belirtir (yeniden başlatmanın güncel koşulları doğrulanmalı). Etkinleştirme tarihinizi notlarınıza yazın.

### 5.10 Podman ve `linux-lab`

#### Podman nedir? (kısa tanım)

**Container**, bir uygulamayı ve ihtiyaç duyduğu dosyaları birlikte paketleyip bilgisayarınızın geri kalanından yalıtılmış biçimde çalıştıran hafif bir ortamdır. **Podman**, container çalıştırmak için kullanacağımız açık kaynak araçtır. Container'ın gerçekte ne olduğunu, sanal makineden farkını ve image kavramını M03'te ayrıntısıyla öğreneceksiniz. Bu modülde Podman'ı yalnızca kurar ve "çalışıyor mu" diye denersiniz.

#### Neden macOS ve Windows'ta "Podman machine" gerekiyor?

Container'lar Linux çekirdeğinin özelliklerini kullanır. Linux'ta Podman doğrudan çalışır. macOS ve Windows'ta ise Linux çekirdeği yoktur; bu yüzden Podman önce küçük bir Linux sanal makinesi oluşturur ve container'ları onun içinde çalıştırır. Bu sanal makineye **Podman machine** denir.

- **macOS:** `podman machine init` ile oluşturulur, `podman machine start` ile başlatılır. Podman'ın güncel ana sürüm çizgisi (6.x) **yalnızca Apple Silicon** Mac'leri destekler; Intel Mac'ler için bölüm 7'ye bakın.
- **Windows:** Podman machine, WSL2 (Windows Subsystem for Linux) üzerinde çalışır (Windows'un Pro/Enterprise/Education sürümlerinde Hyper-V de seçilebilir). Podman 6.0 ile Windows 10 desteği kaldırılmıştır; güncel Podman Windows 11 ve WSL'in güncel bir sürümünü ister. Podman kurulum programı WSL'i artık otomatik kurmaz.
- **Linux:** Podman machine gerekmez.

Bilgisayarınızı yeniden başlattığınızda Podman machine kapanır. macOS ve Windows'ta her çalışma oturumunun başında `podman machine start` komutunu çalıştırmanız gerekir.

#### `linux-lab` nedir?

M01 (Linux Temelleri) ve M02 (Ağ Temelleri) lablarında herkesin **aynı** Linux'u kullanması gerekir; oysa sınıftaki bilgisayarların çoğu Windows veya macOS'tur. Bu sorunu `linux-lab` çözer: Podman üzerinde çalışan, Red Hat ailesinden (`dnf`, `systemd`, `journald` kullanan) hafif bir Linux ortamı. Şimdilik onu "saniyeler içinde açılıp sıfırlanabilen küçük bir Linux makinesi" olarak düşünün; M03'te aslında bir container olduğunu ve içinin nasıl çalıştığını göreceksiniz.

`linux-lab` yaşam döngüsü (ayrıntılar `LAB-00-05`'te):

| İşlem | Komut | Ne olur? |
|---|---|---|
| İlk oluşturma | `podman run -d --name linux-lab --hostname linux-lab "$LINUX_LAB_IMAGE"` | Ortam oluşturulur ve arka planda başlar. |
| İçine girme | `podman exec -it linux-lab bash` | `linux-lab` içinde bir shell açılır; çıkmak için `exit`. |
| Durdurma | `podman stop linux-lab` | Ortam durur; içindeki dosyalar korunur. |
| Yeniden başlatma | `podman start linux-lab` | Durdurulmuş ortam aynı dosyalarla tekrar başlar. |
| Sıfırlama | `podman rm -f linux-lab` ve ardından ilk oluşturma komutu | Ortam silinir ve temiz haliyle yeniden oluşturulur; içindeki bütün dosyalar kaybolur. |

> **Uyarı (yıkıcı işlem):** `podman rm -f linux-lab`, `linux-lab`'i ve içinde oluşturduğunuz bütün dosyaları onay sormadan kalıcı olarak siler.

> **Dikkat:** `LINUX_LAB_IMAGE` değişkeninin değeri, yani `linux-lab` için kullanılacak image'ın adı henüz kesinleşmedi (**doğrulanmalı**). Kurs bu image'ı veya onu oluşturan `Containerfile`'ı `scripts/linux-lab/` altında sağlayacaktır (hazırlanıyor). Sınıftaysanız değeri eğitmeniniz verir.

Podman kuramıyorsanız `linux-lab` yerine Windows'ta WSL2 içindeki bir Linux dağıtımını veya herhangi bir Linux sanal makinesini (GCP sanal makinesi dahil) kullanabilirsiniz. Bu durumda M01–M02 lablarındaki komutlar büyük ölçüde aynıdır; dağıtım farkları (ör. Ubuntu'da `dnf` yerine `apt`) lablarda not olarak verilir.

### 5.11 Lab güvenliği ve maliyet kuralları

Bu kurs boyunca aşağıdaki kurallar hiç değişmez:

1. **Varsayılan bütçe sıfırdır.** Seviye 0 ve Seviye 1'in her labı ücretsiz bir ortamla yapılabilir. Bir adım kredi kartı, ödeme bilgisi veya ücretli abonelik istiyorsa durun; materyalde böyle bir zorunlu adım yoktur. Ücretli seçenekler (ör. GCP sanal makinesi) her zaman **Uyarı (maliyet)** kutusuyla işaretlenir ve isteğe bağlıdır.
2. **Sırlar paylaşılmaz.** Parola, token, pull secret, kubeconfig ve özel anahtarlar hiçbir repoya eklenmez, sınıf kanalına yazılmaz, ekran görüntüsüyle paylaşılmaz. Yardım isterken çıktınızda böyle bir bilgi varsa önce silin.
3. **Kişisel bilgilerinizi koruyun.** Hata mesajı veya çıktı paylaşırken kullanıcı adı, e-posta, seri numarası ve IP adresi gibi bilgileri çıkarın.
4. **Okumadığınız betiği çalıştırmayın.** İnternetten bulduğunuz bir komutu veya betiği, ne yaptığını anlamadan çalıştırmayın; bu kursun kendi betikleri dahil, önce içine bakın.
5. **Yıkıcı komutlara dikkat.** **Uyarı (yıkıcı işlem)** kutusuyla işaretli komutlar bir şeyi kalıcı olarak siler. Çalıştırmadan önce neyi sileceğini ve hangi bilgisayarda/ortamda olduğunuzu kontrol edin.
6. **Güvenlik özelliklerini kapatmak çözüm değildir.** Bir şey çalışmadığında güvenlik duvarını, virüs korumasını veya SELinux'u kapatmak yerine nedenini bulun.
7. **Bulut kaynaklarını kapatın.** Ücretli bir bulut sanal makinesi kullanıyorsanız her çalışma oturumunun sonunda durdurun. Durdurmak compute ücretini keser; diskin ücreti ise sanal makine silinene kadar sürer.

> **Dikkat — Kurumsal bilgisayar:** Şirketinizin verdiği bir bilgisayarda yönetici yetkiniz olmayabilir; program kurmak, WSL2'yi açmak veya BIOS'ta sanallaştırmayı etkinleştirmek BT (IT) onayı gerektirebilir. Kurumsal proxy veya VPN, `github.com`, `quay.io` ve `registry.access.redhat.com` gibi adreslere erişimi engelleyebilir. Şirket politikalarını aşmaya çalışmayın. Bunun yerine BT ekibinizden yardım isteyin, kişisel bir bilgisayar kullanın veya eğitmeninizle alternatif bir yol (WSL2, GCP sanal makinesi, sınıf ortamı) belirleyin.

### 5.12 "Hazırım" kontrol listesi

Modülün çıktısı olan kontrol listesi tek bir yerde tutulur: **[`START_HERE.md`](../../START_HERE.md)**. Listeyi oradan takip edin; her maddenin hangi labla yapılacağı orada yazılıdır. Sınıf eğitiminde eğitmeniniz ilk derste bu listeyi sizinle birlikte kontrol eder.

---

## 6. Mimari

Bu modülün sonunda kurulmuş olacak çalışma ortamı:

```mermaid
flowchart TB
    subgraph PC[Kendi bilgisayarınız]
        T[Terminal + shell]
        E[Metin editörü<br/>VS Code]
        G[Git]
        subgraph PM[Podman machine<br/>yalnızca macOS / Windows]
            LL[linux-lab<br/>M01–M02]
        end
        P[Podman] --> PM
    end
    G -- push / pull --> GH[(GitHub<br/>kurs reposu +<br/>kişisel not reposu)]
    B[Tarayıcı] --> SB[ENV-00<br/>Developer Sandbox<br/>Seviye 1]
    PC -. isteğe bağlı, ücretli .-> GCP[GCP Linux VM<br/>ENV-01 GCP VM]
```

- **Kendi bilgisayarınız** bütün kurs boyunca sizin "komut merkezinizdir": dosyaları burada düzenler, Git'i buradan kullanır, Podman'ı buradan yönetirsiniz.
- **Podman machine** yalnızca macOS ve Windows'ta vardır; Linux'ta `linux-lab` doğrudan bilgisayarınızda çalışır.
- **GitHub**, hem kurs reposunu hem de kendi notlarınızı tuttuğunuz kişisel repoyu barındırır.
- **Developer Sandbox** bu modülde yalnızca etkinleştirilir; asıl kullanımı Seviye 1'dedir.
- **GCP Linux sanal makinesi** isteğe bağlı ve ücretlidir (bkz. 5.5).

## 7. Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu

| Konu | Durum | Kaynak (2026-12-07) |
|---|---|---|
| Podman, macOS (Apple Silicon) | Resmî yol podman.io veya GitHub sürüm sayfasındaki kurulum paketidir. Homebrew ile kurulum topluluk tarafından bakıldığı için **önerilmez**. | podman.io kurulum sayfası |
| Podman, macOS (Intel) | Podman 6.0 ile Intel Mac desteği **kaldırıldı**. Seçenekler: Podman'ın 5.8.x bakım çizgisini kurmak (sürüm `versions.yaml` → `tools.podman.maintenance_line`; bu çizginin Intel Mac'te ne kadar süre güncelleme alacağı **doğrulanmalı**) veya Seviye 0'ı bir Linux sanal makinesinde (GCP VM dahil) yapmak. | Podman v6.0.0 sürüm notları |
| Podman, Windows | Güncel kılavuz Windows 11, açık donanım sanallaştırma ve WSL v2.5.1 veya üzerini ister. Kurulum programı WSL'i otomatik kurmaz. Hyper-V sağlayıcısı yalnızca Pro/Enterprise/Education sürümlerinde vardır. | Podman for Windows kılavuzu |
| Podman, Windows 10 | Podman 6.0 ile Windows 10 desteği **kaldırıldı**. Alternatif: WSL2 içindeki Linux dağıtımına Linux yöntemiyle Podman kurmak (**doğrulanmalı**) veya bir Linux sanal makinesi kullanmak. | Podman v6.0.0 sürüm notları |
| Podman, Linux | Dağıtımın paket yöneticisiyle (`dnf`, `apt-get`) kurulur; Podman machine gerekmez. | podman.io kurulum sayfası |
| `linux-lab` (systemd'li container) | Image adı, `arm64` desteği ve rootless Podman machine altında systemd davranışı **doğrulanmalı**. | — |
| OpenShift Local, işletim sistemi | Windows 11 (tam güncel; Home sürümü desteklenmez), macOS 15 veya üzeri (Apple Silicon dahil), RHEL/CentOS/Fedora'nın son iki sürümü. Ubuntu ve Debian **desteklenmez**. | crc.dev kurulum sayfası |
| OpenShift Local, mimari | OpenShift ve MicroShift ön ayarları AMD64/Intel 64 ve Apple Silicon'u destekler; OKD ön ayarı Apple Silicon'u desteklemez. | crc.dev kurulum sayfası |
| OpenShift Local, iç içe sanallaştırma | **Desteklenmez.** Bu nedenle ENV-01 (GCP VM) desteklenmeyen / deneysel bir yapılandırmadır. | crc.dev kurulum sayfası |
| OpenShift Local, sürümler | 2.64.0 → OpenShift 4.22; 2.65.0 → OpenShift 5.0. Yerinde yükseltme yok; silip yeniden kurulur. Kurs iki sürümü de öğretir. | `versions.yaml`, crc-org sürüm notları |
| ENV-01 (GCP VM) host işletim sistemi | Ana seçenek RHEL 10 (BYOS + ücretsiz Developer Subscription for Individuals); yedek RHEL 9, ardından CentOS Stream. GCP'nin BYOS olmayan RHEL image'ları lisans ücreti içerir. | `versions.yaml`, Google Cloud işletim sistemi image'ları dokümantasyonu |
| Developer Sandbox | Ücretsiz, 30 gün, telefon numarası gerekir, kredi kartı gerekmez. Türkiye'den kayıt ve SMS doğrulaması **doğrulanmalı**. | developers.redhat.com Developer Sandbox SSS |

Araç sürüm numaraları bilerek bu ders notuna yazılmamıştır; doğrulanmış sürümler `versions.yaml` dosyasındadır.

## 8. Uygulamalı Çalışma

Labları sırayla yapın; her lab bir öncekinin çıktısını kullanır.

| Lab | Başlık | Süre | Tür | Ortam | Yetki |
|---|---|---|---|---|---|
| [`LAB-00-01`](labs/LAB-00-01-discover-your-machine.md) | Bilgisayarınızı Tanıyın (salt-okunur keşif) | 20 dk | rehberli | Öğrenci bilgisayarı | Normal kullanıcı |
| [`LAB-00-02`](labs/LAB-00-02-terminal-editor-git-setup.md) | Terminal, Editör ve Git Kurulumu | 25 dk | rehberli | Öğrenci bilgisayarı | Yerel yönetici |
| [`LAB-00-03`](labs/LAB-00-03-github-first-repo.md) | GitHub Hesabı, Kurs Reposu ve İlk Commit | 25 dk | rehberli | Öğrenci bilgisayarı + GitHub | Normal kullanıcı |
| [`LAB-00-04`](labs/LAB-00-04-redhat-account-developer-sandbox.md) | Red Hat Hesabı ve Developer Sandbox | 15 dk | rehberli | Tarayıcı, ENV-00 | Red Hat hesabı |
| [`LAB-00-05`](labs/LAB-00-05-podman-linux-lab-preflight.md) | Podman, `linux-lab` ve Hazırlık Kontrolü | 30 dk | rehberli + challenge | Öğrenci bilgisayarı | Yerel yönetici (kurulum) |

Süreler planlama tahminidir; indirme süreleri internet hızınıza göre değişir.

## 9. Günlük Operasyon, Güvenlik, Performans, Yüksek Erişilebilirlik, Yedekleme

- **Günlük operasyon:** macOS ve Windows'ta her çalışma oturumunun başında `podman machine start`, sonunda isterseniz `podman machine stop` çalıştırın; çalışmayan bir Podman machine bellek tüketmez. Kurs reposunu her derse başlamadan önce `git pull` ile güncelleyin.
- **Güvenlik:** Bölüm 5.11'deki kurallar. Ek olarak GitHub hesabınızda iki adımlı doğrulamayı (2FA) açın ve oluşturduğunuz token'lara mutlaka bir son kullanma tarihi verin.
- **Performans:** Podman machine bilgisayarınızın belleğini kullanır. Bilgisayarınız yavaşlarsa kullanmadığınız zaman Podman machine'i durdurun.
- **Yüksek erişilebilirlik:** Bu modülde uygulanmaz; tek bir öğrenci bilgisayarında yüksek erişilebilirlik kavramı yoktur. Konu Seviye 2'de ele alınır.
- **Yedekleme:** Bu modüldeki tek "yedekleme" alışkanlığı, notlarınızı ve kendi dosyalarınızı düzenli olarak kişisel GitHub reponuza göndermektir. `linux-lab` ve Developer Sandbox geçicidir; içlerinde önemli bir şey saklamayın.

## 10. Otomasyon

Kursun ilkesi "önce elle, sonra otomasyon"dur. Bu modülde otomasyonun tek örneği **öğrenci ön kontrol betiğidir**:

- macOS ve Linux: `scripts/preflight/student-preflight.sh` (hazırlanıyor)
- Windows: `scripts/preflight/student-preflight.ps1` (hazırlanıyor)

Betik, `LAB-00-01` ve `LAB-00-05`'te elle yaptığınız kontrolleri (işletim sistemi, mimari, RAM, disk, sanallaştırma, Git, Podman, `linux-lab`, ağ erişimi) tek seferde tekrarlar ve her madde için `OK` veya gerekçesiyle birlikte `WARN` (uyarı) yazar. Betik **yalnızca okuma yapar**; hiçbir şey kurmaz veya değiştirmez. Önce kontrolleri elle yapmanızın nedeni, betik bir `WARN` verdiğinde bunun ne anlama geldiğini ve nasıl düzelteceğinizi bilmenizdir.

Terraform, Ansible ve GitOps bu modülde uygulanmaz; ilgili otomasyon konuları Seviye 2 ve 3'te gelir.

## 11. Sık Karşılaşılan Sorunlar ve Sorun Giderme

| Belirti | Olası neden | Teşhis komutu | Çözüm |
|---|---|---|---|
| Podman machine başlamıyor; "virtualization" veya "VT-x" içeren hata | BIOS/UEFI'de donanım sanallaştırma kapalı | Windows: `systeminfo` (Hyper-V bölümü) veya Görev Yöneticisi → Performans → CPU; Linux: `grep -cwE 'vmx\|svm' /proc/cpuinfo` | Bilgisayarı yeniden başlatıp BIOS/UEFI'de Intel VT-x / AMD-V (SVM) ayarını açın. Ayarın adı üreticiye göre değişir; kurumsal bilgisayarda BT ekibine danışın. |
| Windows'ta `podman machine init` WSL hatası veriyor | WSL2 kurulu değil veya eski | `wsl --status`, `wsl --version` | Yönetici PowerShell'de `wsl --install` veya `wsl --update`; ardından yeniden başlatın. |
| macOS'ta `podman run` "cannot connect to Podman" benzeri bir hata veriyor | Podman machine oluşturulmamış veya çalışmıyor | `podman machine list` | Hiç oluşturulmadıysa `podman machine init`, sonra `podman machine start`. |
| `git push` parola soruyor ve "Authentication failed" diyor | GitHub hesap parolası kullanılıyor | — | Parola yerine kişisel erişim belirteci (PAT) girin veya Git Credential Manager ile tarayıcıdan giriş yapın (`LAB-00-03`). |
| Commit'te "Please tell me who you are" hatası | Git kimliği ayarlanmamış | `git config --global --list` | `git config --global user.name "..."` ve `git config --global user.email "..."` (`LAB-00-02`). |
| Betik Linux'ta `bad interpreter` veya `$'\r': command not found` hatası veriyor | Dosya Windows satır sonuyla (CRLF) kaydedilmiş | VS Code durum çubuğunda "CRLF" yazısı; Linux'ta `file dosya.sh` | Editörde satır sonunu LF yapıp yeniden kaydedin; VS Code'da `files.eol` ayarı (`LAB-00-02`). |
| YAML dosyası "found character that cannot start any token" hatası veriyor | Girintide sekme karakteri var | Editörde boşlukları görünür yapın | Sekmeleri boşluğa çevirin; YAML için 2 boşluk girinti. |
| Türkçe karakterler `Ã§`, `Ä±` gibi bozuk görünüyor | Dosya UTF-8 dışında bir kodlamayla kaydedilmiş veya açılmış | VS Code durum çubuğunda kodlama | Dosyayı UTF-8 olarak yeniden kaydedin. |
| Mac'te `uname -m` `x86_64` diyor ama işlemci Apple M serisi | Terminal, Rosetta öykünme katmanında çalışıyor | `sysctl -n machdep.cpu.brand_string` | Terminal uygulamasının "Rosetta ile aç" seçeneğini kapatıp terminali yeniden açın; araçların `arm64` sürümünü kurun. |
| Image indirme veya `git clone` zaman aşımına uğruyor | Kurumsal proxy, VPN veya güvenlik duvarı | Windows: `curl.exe -sI https://quay.io`; macOS/Linux: `curl -sI https://quay.io` | Farklı bir ağda deneyin; kurumsal ağda BT ekibinden proxy bilgisi isteyin. |
| Developer Sandbox telefon doğrulamasında SMS gelmiyor | Ülke kodu yanlış seçilmiş, operatör kaynaklı gecikme veya bölgesel kısıt | — | Ülke kodunu (+90) ve numarayı kontrol edin, birkaç dakika bekleyip yeniden deneyin; sorun sürerse eğitmeninize bildirin (bölgesel davranış doğrulanmalı). |
| Kurumsal bilgisayarda kurulum programı "yönetici yetkisi gerekli" diyor | Yerel yönetici yetkiniz yok | — | BT ekibine başvurun. Yönetici gerektirmeyen seçenekler: VS Code "User" kurulumu, Git for Windows taşınabilir (Portable) sürümü. Podman ve WSL2 için genellikle yönetici gerekir; alternatif yolu eğitmeninizle belirleyin. |

## 12. Gerçek Hayat Senaryosu

Bir bankanın platform ekibine yeni katılan bir mühendis düşünün. İlk gününde ona bir dizüstü bilgisayar, bir GitHub hesabı daveti ve bir "işe başlama (onboarding) kontrol listesi" verilir: VPN, Git, editör, container aracı, `oc` istemcisi, şirket Git sunucusuna erişim ve test cluster'ı için giriş bilgisi. Mühendis listeyi tamamlarken iki sorunla karşılaşır: şirket proxy'si container image'larının indirilmesini engeller ve Windows bilgisayarında WSL2 BT politikasıyla kapatılmıştır. Ekip, bu sorunları her yeni gelenin yaşadığını fark eder ve kontrol listesini salt-okunur bir ön kontrol betiğine dönüştürür. Betik, eksik olanı ilk günün ilk saatinde gösterir; BT talebi o gün açılır.

M00'da yaptığınız iş bunun küçük bir modelidir: bilgisayarınızı tanır, araçlarınızı kurar, hesaplarınızı açar, sorunları kayda geçirir ve hazırlığınızı bir kontrol listesiyle doğrularsınız. Gerçek projelerde de "ortam hazır mı?" sorusu, işin kendisinden önce gelir.

## 13. Mini Proje

### "Makine kartım ve hazırlık raporum"

**Senaryo:** Eğitmeniniz, sınıfın her öğrencisinin hangi ortamda çalışacağını ve ilk dersten önce kimin desteğe ihtiyacı olduğunu bilmek istiyor. Sizden kısa bir hazırlık raporu istiyor.

**Görev:** `LAB-00-03`'te açtığınız kişisel reponuzda (önerilen ad: `openshift-notlarim`) `hazirlik.md` adlı bir dosya oluşturun, commit edip GitHub'a gönderin.

**Dosyada bulunması gerekenler:**

1. **Makine kartı:** İşletim sistemi ve sürümü, CPU mimarisi, işlemci ve fiziksel çekirdek sayısı, toplam RAM, boş disk, donanım sanallaştırma durumu (`LAB-00-01`'den).
2. **Kurulu araç sürümleri:** `git --version`, `podman --version` çıktıları ve kullandığınız editörün adı.
3. **Seçtiğiniz ortam ve gerekçesi:** Seviye 0 için nerede çalışacaksınız (yerel Podman + `linux-lab`, WSL2, Linux VM, GCP VM)? Seviye 1 için hangi ortamı (yalnızca ENV-00, ENV-00 + ENV-01 yerel, ENV-00 + ENV-01 GCP VM) kullanacaksınız? Neden? Gerekçeniz makine kartınızdaki değerlerle ve bölüm 5.5'teki gereksinimlerle tutarlı olmalı.
4. **Karşılaştığınız bir sorun ve çözümü:** Belirti, neden, ne yaptınız. Hiç sorun yaşamadıysanız "en çok neyi merak ettim / neyi anlamadım" sorusunu yanıtlayın.

**Teslim:** Commit'inizin GitHub bağlantısı. Reponuz private ise eğitmeninizin belirttiği yöntemle erişim verin (ör. eğitmeninizi collaborator olarak ekleyin).

**Kurallar:**

- Dosyada parola, token, telefon numarası, seri numarası, IP adresi veya Sandbox giriş bilgisi **bulunmamalıdır**.
- Markdown biçimi kullanın: başlıklar ve en az bir tablo.

Değerlendirme ölçütleri eğitmen tarafındadır; özetle eksiksizlik, sır içermeme ve gerekçenin tutarlılığına bakılır.

## 14. Değerlendirme

- **Quiz:** [`quiz.md`](quiz.md) — modülün 10 soruluk quizi bu dosyada yer alır.
- **Hızlı not sayfası:** [`cheatsheet.md`](cheatsheet.md) — keşif komutları, Git günlük akışı, `linux-lab` komutları ve en sık üç hata bu tek sayfada toplanır.
- **Mülakat soruları:** Bu modülde uygulanmaz; mülakat soruları Seviye 2 ve sonrasında verilir.
- **Hazırlık:** [`START_HERE.md`](../../START_HERE.md) kontrol listesinin tamamlanması.

## 15. Kaynaklar

Hepsi 2026-12-07 tarihinde kontrol edilmiştir.

- Podman kurulumu: <https://podman.io/docs/installation>
- Podman v6.0.0 sürüm notları (Intel Mac ve Windows 10 desteğinin kaldırılması): <https://github.com/containers/podman/releases/tag/v6.0.0>
- Google Cloud işletim sistemi image'ları ve RHEL BYOS: <https://docs.cloud.google.com/compute/docs/images/os-details>, <https://docs.cloud.google.com/compute/docs/instances/create-rhel-byos-vm>
- Red Hat Developer Subscription for Individuals SSS: <https://developers.redhat.com/articles/faqs-no-cost-red-hat-enterprise-linux>
- OpenShift Local sürüm notları: <https://github.com/crc-org/crc/releases/tag/v2.64.0>, <https://github.com/crc-org/crc/releases/tag/v2.65.0>
- Podman for Windows kılavuzu: <https://github.com/containers/podman/blob/main/docs/tutorials/podman-for-windows.md>
- `podman run` başvurusu (`--systemd` seçeneği dahil): <https://docs.podman.io/en/latest/markdown/podman-run.1.html>
- `podman machine init` başvurusu: <https://docs.podman.io/en/latest/markdown/podman-machine-init.1.html>
- WSL kurulumu: <https://learn.microsoft.com/en-us/windows/wsl/install>
- Hyper-V gereksinimleri ve `systeminfo` kontrolü: <https://learn.microsoft.com/en-us/virtualization/hyper-v-on-windows/reference/hyper-v-requirements>
- Git kurulumu: <https://git-scm.com/install/windows>, <https://git-scm.com/install/mac>, <https://git-scm.com/install/linux>
- Git Credential Manager kurulumu: <https://github.com/git-ecosystem/git-credential-manager/blob/main/docs/install.md>
- GitHub uzak repolar ve kimlik doğrulama: <https://docs.github.com/en/get-started/git-basics/about-remote-repositories>
- GitHub kişisel erişim belirteçleri: <https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens>
- GitHub commit e-posta adresi: <https://docs.github.com/en/account-and-profile/setting-up-and-managing-your-personal-account-on-github/managing-email-preferences/setting-your-commit-email-address>
- GitHub satır sonu ayarları: <https://docs.github.com/en/get-started/git-basics/configuring-git-to-handle-line-endings>
- VS Code kurulumu ve telemetri: <https://code.visualstudio.com/docs/setup/windows>, <https://code.visualstudio.com/docs/setup/mac>, <https://code.visualstudio.com/docs/configure/telemetry>
- Developer Sandbox: <https://developers.redhat.com/developer-sandbox>, SSS: <https://developers.redhat.com/developer-sandbox/FAQ>
- OpenShift Local gereksinimleri: <https://crc.dev/docs/installing/>

## 16. Kabul Kriterleri ve Doğrulama Durumu

- [ ] Tüm lablar en az bir kez sahibi tarafından çalıştırıldı ve arındırılmış çıktılar `evidence/` altına kaydedildi
- [ ] `linux-lab` image adı doğrulandı ve `LAB-00-05` güncellendi
- [ ] Ön kontrol betikleri (`scripts/preflight/`) eklendi ve `LAB-00-05` ile uyumlu
- [ ] Slayt taslağı, quiz ve cheat sheet üretildi
- [ ] Teknik ve Türkçe inceleme yapıldı
- [ ] `instructor/field-notes.md` sahibi tarafından dolduruldu ve maddeleri materyale işlendi

**Durum:** `DOCUMENTED` — yazıldı; henüz hiçbir lab gerçek bir ortamda baştan sona çalıştırılmadı.
