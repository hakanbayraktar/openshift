# M00 — Eğitmen Notları

Bu dosya, M00'ı sınıfta anlatacak eğitmen için zaman planını, demo özetini, vurgulanacak noktaları, sınıf sorularını, sık öğrenci hatalarını, ders öncesi hazırlığı ve ders sonrası sıfırlamayı içerir. Öğrencilere dağıtılmaz.

## İçindekiler

1. Bölüm bazında zaman planı
2. Demo senaryosu
3. Vurgulanacak noktalar
4. Sınıfa sorulacak sorular
5. Sık yapılan öğrenci hataları
6. Ders öncesi ortam hazırlığı
7. Ders sonrası sıfırlama
8. Ek: README – plan – slayt eşlemesi

---

## 1. Bölüm bazında zaman planı

M00'ın planlanan süresi teori 90 dk + lab ~115 dk'dır. Kurulumlar ders zamanını öngörülemez biçimde uzattığı için iki model öneriyorum. **Önerilen model B'dir.**

### Model B (önerilen): LAB-00-01..04 ders öncesi ödev, ilk derste doğrulama + LAB-00-05

Ders öncesi (en az 3 gün önce) öğrencilere `START_HERE.md` bağlantısıyla birlikte `LAB-00-01`..`LAB-00-04` ödev olarak gönderilir. İlk ders:

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 10 dk | Açılış, tanışma, "hangi profildesiniz?" turu | S1 | Profil sorusunu tahtaya tablo olarak yazın. |
| 0:10 | 20 dk | Kurs haritası, nasıl çalışılır, repo kullanımı (README 5.1–5.3) | S1 | Kanıt durumlarında yalnızca `DOCUMENTED` ile `FUNCTIONALLY_VERIFIED` farkını anlatın. |
| 0:30 | 15 dk | Ödev kontrolü: makine kartları, ortam haritası (5.4–5.5) | S2 | Sınıfın mimari/RAM dağılımını tahtaya yazın (adsız). |
| 0:45 | 15 dk | Ödev kontrolü: Git ve GitHub (5.6–5.8) + demo | S3, S4 | Demo `demo-script.md`; ödevde push yapamayanlar burada belirlenir. |
| 1:00 | 5 dk | Ödev kontrolü: Sandbox (5.9) | S5 | "Web Console açılıyor mu?" el kaldırma. |
| 1:05 | 10 dk | Mola | | |
| 1:15 | 10 dk | Podman ve `linux-lab` (5.10) | S6 | |
| 1:25 | 30 dk | `LAB-00-05` | S6 | `podman machine init` indirmesi sırasında 5.11'i anlatın. |
| 1:55 | 10 dk | Güvenlik ve maliyet kuralları (5.11) — indirmede anlatılmadıysa | S6 | **Atlanamaz.** |
| 2:05 | 10 dk | "Hazırım" listesi, özet, mini proje tanıtımı, quiz hatırlatması | S7 | |
| 2:15 | 15 dk | Tampon: ödevde takılanlarla birebir yardım | | |

Toplam: ~2,5 saat.

### Model A: her şey sınıfta, tek oturum

| Saat | Süre | Bölüm | Slayt |
|---|---|---|---|
| 0:00 | 10 dk | Açılış, tanışma, profil turu | S1 |
| 0:10 | 25 dk | README 5.1–5.3 | S1 |
| 0:35 | 15 dk | README 5.4–5.5 | S2 |
| 0:50 | 20 dk | `LAB-00-01` | S2 |
| 1:10 | 10 dk | Mola | |
| 1:20 | 10 dk | README 5.6–5.7 | S3 |
| 1:30 | 25 dk | `LAB-00-02` (indirmeler sırasında 5.2'deki "takıldığınızda" sırasını tekrar edin) | S3 |
| 1:55 | 15 dk | README 5.8 + demo (8 dk) | S4 |
| 2:10 | 25 dk | `LAB-00-03` | S4 |
| 2:35 | 10 dk | Mola | |
| 2:45 | 7 dk | README 5.9 | S5 |
| 2:52 | 15 dk | `LAB-00-04` (SMS bekleyenleri LAB-00-05'e geçirin) | S5 |
| 3:07 | 10 dk | README 5.10–5.11 | S6 |
| 3:17 | 30 dk | `LAB-00-05` | S6 |
| 3:47 | 10 dk | README 5.12, özet, mini proje | S7 |

Toplam: ~4 saat (iki mola dahil). Zayıf ağda 30–45 dk tampon ekleyin.

### Zaman daralırsa

- **Atlanamaz:** 5.11 güvenlik ve maliyet kuralları; sır commit etmeme kuralı ve demo; `LAB-00-05` (M01 buna dayanır); "Hazırım" listesinin kontrolü.
- **Kısaltılabilir:** Capstone tablosu (yalnızca CAP-00 ve CAP-01'i söyleyin); kanıt durumları tablosu (iki durum yeter); profil tablosu.
- **Ödeve kaydırılabilir:** Bütün challenge'lar; mini proje; `LAB-00-03` challenge'ı (pull request).

### Uzun bekleme noktaları (anlatım yerleştirilebilir)

| Bekleme | Yaklaşık | Bu sırada anlatın |
|---|---|---|
| VS Code / Git indirme ve kurulumu | ağa bağlı | 5.2 "Takıldığınızda izleyeceğiniz sıra" |
| macOS `xcode-select --install` | birkaç dk – 10+ dk | Editör ayarları (LAB-00-02 Adım 3) |
| Windows `wsl --install` + yeniden başlatma | 5–15 dk | Bu öğrenciyi yeniden başlatmadan önce 5.8 Git kavramlarına yönlendirin |
| `podman machine init` (image indirme) | ağa bağlı | 5.11 güvenlik ve maliyet kuralları |
| Sandbox hazırlanması / SMS | değişken | `LAB-00-05`'e geçirme |

Süreler tahminidir; sahibin `field-notes.md` ölçümleriyle güncellenecektir.

---

## 2. Demo senaryosu

Ayrıntılı, adım adım senaryo: [`demo-script.md`](demo-script.md).

**Özet (8 dk):** Boş bir klasörde `git init -b main` → bir not dosyası → `git status` / `git add` / `git commit` → GitHub'daki boş repoya `git push -u origin main` → kasıtlı olarak bir `db.env` "parola" dosyası oluşturup `git status`'ta görünmesini gösterme → `.gitignore` ile engelleme ve `git check-ignore -v` ile kanıtlama.

**Demonun amacı:** Öğrenciler `LAB-00-03`'te aynı akışı `clone` ile yapacak. Demo, akışın `init` ile de kurulabileceğini ve `.gitignore`'un neyi koruyup neyi korumadığını gösterir.

**Yedek plan:** Ağ veya GitHub kimlik doğrulaması bozulursa demoyu yerel adımlarla (push hariç) sürdürün; push hatasını "parola yerine token" konusuna köprü olarak kullanın. Projeksiyon sorunu olursa demo komutlarını tahtaya yazın; öğrenciler `LAB-00-03`'te aynısını yapacak.

---

## 3. Vurgulanacak noktalar

1. **Ücretsiz yol her zaman vardır.** Seviye 0 öğrencinin bilgisayarında (veya WSL2/Linux VM'de), Seviye 1 Developer Sandbox'ta yapılabilir. GCP sanal makinesi isteğe bağlı ve ücretlidir; hiçbir öğrenci ödemeye zorlanmaz.
2. **Sırlar hiçbir repoya girmez.** `.gitignore` önler ama geçmişi temizlemez; sızan sır **geçersiz kılınır**.
3. **Önce gözle, sonra değiştir; önce elle, sonra otomasyon.** `LAB-00-01` salt-okunurdur; ön kontrol betiği, elle yapılan kontrollerden sonra çalıştırılır.
4. **Mimarinizi bilin.** `arm64` / `x86_64` farkı ileride image ve araç indirmelerinde sürekli karşılarına çıkacak.
5. **"Örnek çıktı" birebir eşleşme beklemez; `DOCUMENTED` lab henüz denenmemiştir.** Öğrencinin gördüğü farklılık, materyali iyileştirme fırsatıdır; bildirmeye teşvik edin.

---

## 4. Sınıfa sorulacak sorular

| Soru | Ne zaman | Beklenen yanıtın özü |
|---|---|---|
| "Bu kursa hangi profilden geliyorsunuz ve kursun sonunda ne yapabilmek istiyorsunuz?" | Açılış (S1) | P1–P5'ten biri; hedef seviye. Giriş noktasını profil tablosuyla eşleştirin. |
| "Bir lab `DOCUMENTED` durumundaysa ve sizin çıktınız örnekten farklıysa ne düşünmelisiniz?" | S1 | Sürüm/ad farkı normaldir; anlamca farklıysa materyalde düzeltilecek bir yer olabilir, bildirilmeli. |
| "Neden bilgisayarımıza bir şey kurmadan önce onu salt-okunur komutlarla inceliyoruz?" | S2 | Değiştirmeden gözlem; yanlış sürüm/mimari kurulumunu önleme; sorun gidermenin ilk kuralı. |
| "8 GB RAM'li bir dizüstüyle Seviye 1'i nasıl yaparsınız?" | S2 | ENV-00 (ücretsiz); isteğe bağlı GCP VM (ücretli, deneysel). OpenShift Local yerel asgarisini (10,5 GB **boş** bellek) karşılamaz. |
| "Word ile YAML dosyası yazarsak ne olur?" | S3 | Akıllı tırnak, görünmez biçim, sekme/CRLF; YAML ve komutlar bozulur. |
| "Parolanızı yanlışlıkla commit edip push ettiniz. `.gitignore`'a eklemek yeterli mi?" | S4 (demo sonunda) | Hayır; geçmişte duruyor. İlk iş parolayı/token'ı geçersiz kılıp yenisini oluşturmak. |
| "Developer Sandbox'ta neler yapamazsınız?" | S5 | cluster-admin işlemleri (Operator kurma, node yönetimi, cluster ayarları); 30 gün sonrası kalıcılık; üretim verisi. |
| "macOS ve Windows'ta Podman neden bir sanal makineye ihtiyaç duyuyor?" | S6 | Container'lar Linux çekirdeği özelliklerini kullanır; macOS/Windows'ta Linux çekirdeği yok. |
| "İnternetten bulduğunuz bir kurulum betiğini çalıştırmadan önce ne yaparsınız?" | S6 | Okur, kaynağını kontrol eder, ne değiştirdiğini anlar; yıkıcı/sudo komutlarını arar. |

---

## 5. Sık yapılan öğrenci hataları

Öğrenciye doğrudan çözümü söylemek yerine önce ipucu verin; hata mesajını **okumayı** alışkanlık haline getirmek M00'ın gizli hedeflerinden biridir.

| Belirti | Neden | Eğitmenin yaklaşımı (önce ipucu) |
|---|---|---|
| Windows'ta `podman machine init` WSL hatası | WSL kurulu değil; Podman kurulum programı artık WSL kurmuyor | "Hata mesajında hangi bileşenin adı geçiyor? `LAB-00-05` Adım 1b'ye bakın." Ardından yönetici PowerShell'de `wsl --install` + yeniden başlatma. |
| Görev Yöneticisi "Sanallaştırma: Devre dışı" / Podman machine sanallaştırma hatası | BIOS/UEFI'de VT-x/AMD-V kapalı | BIOS'a yalnızca öğrencinin kendi bilgisayarında ve onayıyla, birlikte girin. Kurumsal bilgisayarda BT'ye yönlendirin; ders içinde alternatif yol (WSL2 de sanallaştırma ister → Linux VM / sınıf ortamı) belirleyin. |
| Kurumsal bilgisayarda yönetici yetkisi yok | BT politikası | Politikayı aşmayı önermeyin. VS Code User kurulumu ve Portable Git mümkün; Podman/WSL2 için BT talebi veya alternatif yol. Öğrenciyi listeye alın ve ders sonrasında takip edin. |
| Image indirme / `git clone` zaman aşımı | Kurumsal proxy/VPN, sınıf ağı | macOS/Linux'ta `curl -sI https://quay.io`, Windows'ta `curl.exe -sI https://quay.io` ile birlikte test edin. Sınıf ağında sorun varsa önceden hazırladığınız yerel image arşivini (`podman load`) dağıtın. |
| `git push` → "Authentication failed" / "password authentication was removed" | GitHub hesap parolası girildi | "Hata mesajı hangi kimlik doğrulama yönteminin kaldırıldığını söylüyor?" Token/GCM'e yönlendirin; yanlış bilgi saklandıysa `git credential reject` (LAB-00-03). |
| macOS/Linux'ta private kurs reposu "Repository not found" (token sorulmadan) | Fine-grained token, collaborator olunan başkasının reposuna erişemez; kimlik bilgisi yardımcısı `github.com` için kaydedilmiş kişisel repo token'ını yeniden kullanır (doğrulanmalı) | Önce `git credential reject` ile kayıtlı bilgiyi sildirin (LAB-00-03 Adım 8). Sınıf için tek yöntem seçin (bkz. bölüm 6, "Kurs reposu erişimi") ve herkese aynı yöntemi uygulatın. |
| `Please tell me who you are` | `git config` kimliği boş | "Git commit'e ne yazmak istiyor olabilir?" → `LAB-00-02` Adım 5. |
| Intel Mac'te en son Podman paketi çalışmıyor / Windows 10'da Podman kurulamıyor | Podman 6.0 bu platformları desteklemiyor | Intel Mac: 5.8.x bakım çizgisi paketi; Windows 10: alternatif yol (`LAB-00-05`). Öğrenciyi `LAB-00-01` makine kartından önceden belirleyin. |
| macOS'ta `podman ps` "cannot connect" | `podman machine init`/`start` unutuldu veya bilgisayar yeniden başladı | "`podman machine list` ne diyor?" |
| `uname -m` Apple Silicon'da `x86_64` | Terminal Rosetta altında | Terminal uygulamasının "Bilgi Al" penceresini birlikte açın. Bu öğrencinin kurduğu araçların doğru mimaride olduğunu kontrol edin. |
| `AMD64`'ü "AMD işlemcim var" diye yorumlama | Mimari adı ile üretici adının karışması | `AMD64` = `x86_64` mimari adı; Intel'de de görünür. |
| Red Hat hesabında e-posta doğrulaması atlandı | Gelen kutusu/spam kontrol edilmedi | Spam klasörünü kontrol ettirin. |
| Sandbox telefon doğrulamasında SMS gelmiyor | Ülke kodu, numaranın başındaki `0`, operatör gecikmesi; bölgesel davranış doğrulanmalı | Numarayı `+90` ve başında `0` olmadan girdirin; bekleyen öğrenciyi `LAB-00-05`'e geçirin. Sorun kalıcıysa `field-notes.md`'ye yazın. |
| VS Code ayar JSON'unda kırmızı hata | Eksik virgül / fazladan parantez | Ekranı yansıtıp birlikte düzeltin; JSON sözdizimini M04'teki YAML ile karşılaştırma fırsatı. |
| Linux'ta `sudo podman` kullanımı | Alışkanlık | "İki ayrı container listesi" ipucu; rootless kavramı M03'te. |

---

## 6. Ders öncesi ortam hazırlığı

### 6.1 Bir hafta önce

- [ ] Öğrencilere duyuru gönderin: `START_HERE.md` bağlantısı, `LAB-00-01`..`LAB-00-04` ödevi (Model B), yanlarına şarj aleti ve **yönetici yetkisi olan** bir bilgisayar getirmeleri, kurumsal bilgisayar uyarısı.
- [ ] Öğrencilerden **GitHub kullanıcı adlarını** toplayın. Liste kişisel veridir: repoya, `evidence/`'a veya ortak kanala koymayın; kurs bitince silin.
- [ ] **Kurs reposu erişimi (K-02 — repo private):** Toplanan kullanıcı adlarına okuma erişimi daveti gönderin. Davetin süresi sınırlı olabilir (doğrulanmalı); ilk dersten 2–3 gün önce gönderin.
- [ ] **macOS/Linux kimlik doğrulama yöntemini seçin ve kendiniz deneyin.** Fine-grained token'lar collaborator olunan başkasının reposuna erişemez (GitHub dokümantasyonu). Seçenekler:
  - (a) Öğrencilere Git Credential Manager kurdurmak (macOS: GCM kurulum paketi veya Homebrew; Linux: ek yapılandırma gerekir) — Windows'la aynı deneyim.
  - (b) Yalnızca `repo` yetkili, 7–30 günlük klasik token — basit ama geniş yetkili; öğrenciye riski anlatın.
  - (c) Kurs reposunu bir GitHub organizasyonuna taşıyıp öğrencileri üye yapmak — fine-grained token'ın organizasyon için çalışması organizasyon ayarına bağlıdır (doğrulanmalı).
  - (d) Repo ileride public olursa (K-02) klonlama için kimlik doğrulama gerekmez.
  Seçtiğiniz yöntemi duyuruda yazın; sınıfta tek yöntem kullanılması destek yükünü azaltır.

### 6.2 Bir gün önce

- [ ] `LINUX_LAB_IMAGE` değerinin kesinleştiğini ve `scripts/linux-lab/` dosyalarının repoda olduğunu kontrol edin. Değilse `LAB-00-05` Adım 6–7'yi sınıfta yaptırmayın; alternatif yolu kullanın.
  - Not (yalnızca eğitmen, doğrulanmalı): Temel image adayı olarak `registry.access.redhat.com/ubi9/ubi-init` incelenmektedir; bu image kimlik doğrulamasız çekilebiliyor ve `amd64`/`arm64` için yayımlanıyor (2026-12-07'de registry manifest'inden kontrol edildi). Rootless Podman machine altında systemd davranışı ve M01 için gereken paketler henüz doğrulanmadı. Son karar ADR ile verilecek.
- [ ] `linux-lab` image'ını kendi bilgisayarınıza indirip yerel dağıtım için arşivleyin (hem `amd64` hem `arm64` öğrenci varsa her mimari için ayrı arşiv gerekir; çok mimarili arşiv davranışı doğrulanmalı):

```bash
podman pull "$LINUX_LAB_IMAGE"
podman save -o linux-lab.tar "$LINUX_LAB_IMAGE"
```

  Ağ sorunu yaşayan öğrenci arşivi USB'den alıp şu komutla yükler (ardından `LAB-00-05` Adım 6b'deki `podman run` komutuna geçer):

```bash
podman load -i linux-lab.tar
```

- [ ] Kurulum dosyalarını USB belleğe/yerel paylaşıma indirin: VS Code (Windows x64/Arm64, macOS), Git for Windows (x64/ARM64), Podman (Windows `.msi`, macOS `.pkg`). Her zaman resmî sayfalardan, en son kararlı sürüm. **İstisna:** Podman 6.0 Intel Mac ve Windows 10 desteğini kaldırdı (v6.0.0 sürüm notları). Intel Mac'li öğrenciler için 5.8.x bakım çizgisinin macOS paketini de indirin (`versions.yaml` → `tools.podman.maintenance_line`; destek süresi doğrulanmalı); Windows 10'lu öğrenciler için alternatif yolu (Linux VM / sınıf ortamı) önceden planlayın.
- [ ] Kendi Developer Sandbox hesabınızda `LAB-00-04`'ü baştan sona yapın; düğme adları, giriş yöntemi ve proje adı lab metniyle uyuşmuyorsa `field-notes.md`'ye yazın ve sınıfta düzeltmeyi duyurun.
- [ ] Demo için: GitHub'da **README'siz, boş, private** `m00-demo` reposu oluşturun; demo için ayrı, kısa süreli bir token (veya GCM oturumu) hazırlayın. Terminal yazı boyutunu büyütün; kişisel bildirimleri kapatın.
- [ ] Ön kontrol betikleri (`scripts/preflight/student-preflight.sh`, `.ps1`) repoda mı? Değilse öğrencilere `LAB-00-05` Adım 8 tablosunu kullandırın.

### 6.3 Ders günü, başlamadan önce

- [ ] Sınıf ağından şu adreslere erişimi test edin: `github.com`, `quay.io`, `registry.access.redhat.com`, `developers.redhat.com`, `sso.redhat.com`, `code.visualstudio.com`, `git-scm.com`, `podman.io`.
- [ ] Projeksiyonda kendi token'ınızın, e-postanızın veya Sandbox giriş komutunuzun görünmeyeceğinden emin olun.
- [ ] Yedek ortam: bilgisayarı uygun olmayan öğrenciler için eşleşme (pair) planı veya sınıf ortamı.

---

## 7. Ders sonrası sıfırlama

**Öğrenci bilgisayarlarında hiçbir şey sıfırlanmaz:** M00'da kurulan araçlar, `linux-lab` (durdurulmuş halde) ve iki repo klonu M01 ve sonrasında kullanılacak. Developer Sandbox'ta henüz kaynak oluşturulmadı.

Eğitmen tarafı:

- [ ] Demo reposunu silin veya arşivleyin: GitHub → `m00-demo` → **Settings → Danger Zone → Delete this repository**.

> **Uyarı (yıkıcı işlem):** Repo silme geri alınamaz olabilir; yalnızca demo reposunu sildiğinizi adından kontrol edin.

- [ ] Demo için oluşturduğunuz token'ı iptal edin (**Settings → Developer settings → Personal access tokens**).
- [ ] Yerel demo klasörünü silin:

```bash
rm -rf ~/m00-demo
```

> **Uyarı (yıkıcı işlem):** `rm -rf` klasörü içindekilerle birlikte, onay sormadan siler. Yolun `~/m00-demo` olduğunu kontrol edin.

- [ ] Sınıf ağında dağıttığınız `linux-lab.tar` arşivlerini toplayın veya silin.
- [ ] Hazırlığı tamamlayamayan öğrencilerin listesini (adsız notlarınızda) M01 öncesi takip için saklayın; kurs sonunda silin.
- [ ] **Sınıf sonunda (kurs bittiğinde):** Kurs reposu private ise öğrencilerin erişim davetlerini/collaborator yetkilerini kaldırın; toplanan GitHub kullanıcı adı listesini silin.
- [ ] Sınıfta gözlemlediğiniz yeni hataları ve süre sapmalarını `field-notes.md`'ye yazın.

---

## 8. Ek: README – plan – slayt eşlemesi

Modül planı (`M00` planı) ile README bölüm numaraları farklıdır: plan "Genel bakış"ı 1, konu başlıklarını 2–14 olarak numaralandırır; README ise şablon gereği konu başlıklarını 5. bölümün altında toplar. Slayt yazarı ve eğitmen için eşleme:

| Plan bölümü | README bölümü | Slayt | Ardından gelen lab |
|---|---|---|---|
| 1 Genel bakış | 1 | S1 | — |
| 2 Kursun yapısı | 5.1 | S1 | — |
| 3 Nasıl çalışılır | 5.2 | S1 | — |
| 4 Repo'nun kullanımı | 5.3 | S1 | — |
| 5 Bilgisayarınızı tanıyın | 5.4 | S2 | `LAB-00-01` |
| 6 Ortam haritası | 5.5 | S2 | `LAB-00-01` |
| 7 Terminal ve shell | 5.6 | S3 | `LAB-00-02` |
| 8 Metin editörü | 5.7 | S3 | `LAB-00-02` |
| 9 Git ve GitHub temelleri | 5.8 | S4 (+ demo) | `LAB-00-03` |
| 10 Red Hat hesabı ve Developer Sandbox | 5.9 | S5 | `LAB-00-04` |
| 11 Podman ve `linux-lab` | 5.10 | S6 | `LAB-00-05` |
| 12 Lab güvenliği ve maliyet kuralları | 5.11 | S6 | `LAB-00-05` |
| 13 Sorun giderme | 11 | S7 | — |
| 14 "Hazırım" kontrol listesi | 5.12 (+ `START_HERE.md`) | S7 | Mini proje |
