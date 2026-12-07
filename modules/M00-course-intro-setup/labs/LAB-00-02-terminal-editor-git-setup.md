# LAB-00-02 — Terminal, Editör ve Git Kurulumu

Bu labda kurs boyunca kullanacağınız terminali tanır, metin editörünü kurup YAML ve betikler için doğru ayarlar, Git'i kurar ve Git kimliğinizi yapılandırırsınız.

| | |
|---|---|
| **Modül** | M00 — Kursa Giriş ve Çalışma Ortamının Hazırlanması |
| **Seviye** | Seviye 0 |
| **Süre** | ~25 dk (indirme süresi hariç) |
| **Uyumlu ortamlar** | Öğrenci bilgisayarı (Windows / macOS / Linux) |
| **Gerekli yetki** | Yerel yönetici (Git ve editör kurulumu için; yönetici gerektirmeyen seçenekler ayrıca belirtilmiştir) |
| **Öğrenci başına ortam** | Kendi bilgisayarı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- İşletim sisteminizdeki terminali ve shell'i **tanıyabileceksiniz**.
- Bir metin editörünü **kurup** UTF-8, LF satır sonu ve boşlukla girinti kullanacak şekilde **yapılandırabileceksiniz**.
- Git'i **kurabilecek** ve Git kimliğinizi (ad, e-posta), varsayılan dal adını ve satır sonu davranışını **yapılandırabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** 20 dk · **Temizlik:** 2 dk
- **Uzun bekleme:** Editör ve Git kurulum dosyalarının indirilmesi; macOS'ta Xcode Komut Satırı Araçlarının kurulumu birkaç dakika ile on dakikadan fazla sürebilir.
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-00-01` tamamlandı; işletim sisteminizi ve CPU mimarinizi biliyorsunuz (doğru kurulum dosyasını seçmek için gerekir).
- [ ] Kurulum için yönetici yetkisi. Yoksa her adımdaki "Yönetici yetkiniz yoksa" notuna bakın.
- [ ] İnternet bağlantısı.

> **Dikkat — Kurumsal bilgisayar:** Şirket bilgisayarlarında program kurulumu BT politikasıyla kısıtlı olabilir. Politikayı aşmaya çalışmayın. Yönetici gerektirmeyen seçenekleri deneyin veya BT ekibinden yardım isteyin.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| Windows 10 / 11 | DOCUMENTED | Git for Windows kurulumu Git Credential Manager'ı varsayılan olarak içerir. |
| macOS | DOCUMENTED | Apple'ın Git'i Xcode Komut Satırı Araçlarıyla gelir; Homebrew ile de kurulabilir. |
| Linux | DOCUMENTED | Git dağıtımın paket yöneticisiyle kurulur; RHEL ailesinde paket sürümü daha eski olabilir. |

## Senaryo

Kurs boyunca YAML dosyaları, Markdown notları ve küçük betikler yazacak, bunları Git ile yöneteceksiniz. Bu labda bu iş için gereken üç aracı hazırlıyorsunuz: komut yazacağınız **terminal**, dosya düzenleyeceğiniz **metin editörü** ve değişiklikleri izleyecek **Git**. Labın sonunda editörünüzün Linux'ta sorun çıkarmayacak dosyalar ürettiğini ve Git'in sizi tanıdığını doğrulayacaksınız.

Oluşturulacaklar: kurulu editör, kurulu Git, `git config --global` ayarları, bir test dosyası (`editor-test.txt`, temizlikte silinir).

## Adımlar

### Adım 1 — Terminalinizi ve shell'inizi tanıyın

#### Windows

Windows 11'de **Terminal** uygulaması çoğunlukla hazır gelir; Başlat menüsüne `Terminal` yazarak açın. Yoksa **Windows PowerShell** kullanın. Açılan sekmede şu komutu çalıştırın:

```powershell
$PSVersionTable.PSVersion
```

**Açıklama:** `$PSVersionTable`, PowerShell'in kendi sürüm bilgilerini tutan değişkendir; `.PSVersion` yalnızca sürüm numarasını gösterir. Windows'la gelen PowerShell 5.1'dir; ayrıca kurulmuş PowerShell 7 de olabilir. Bu kurs için ikisi de yeterlidir.

**Örnek çıktı:**

```text
Major  Minor  Build  Revision
-----  -----  -----  --------
5      1      xxxxx  xxxx
```

#### macOS

Terminal uygulamasını açın ve çalıştırın:

```bash
echo $SHELL
```

**Açıklama:** `echo` verilen metni ekrana yazar. `$SHELL`, oturum açtığınızda başlayan shell'in yolunu tutan ortam değişkenidir. Güncel macOS'ta varsayılan shell `zsh`'tir.

**Örnek çıktı:**

```text
/bin/zsh
```

#### Linux

```bash
echo $SHELL
```

**Örnek çıktı:**

```text
/bin/bash
```

**Doğrulama:** Kullandığınız shell'in adını (PowerShell, `zsh` veya `bash`) biliyorsunuz.

> **İpucu:** Terminalde bir önceki komutu tekrar getirmek için **yukarı ok** tuşunu, yazdığınız komut veya dosya adını tamamlatmak için **Tab** tuşunu kullanın. Çalışan bir komutu durdurmak için `Ctrl + C`.

### Adım 2 — Metin editörünü kurun

Bu kurs VS Code'u önerir; başka bir düz metin editörü kullanıyorsanız bu adımı atlayıp Adım 3'teki ayarları kendi editörünüzde yapın.

#### Windows

1. <https://code.visualstudio.com/> adresinden Windows için kurulum dosyasını indirin. `LAB-00-01`'deki mimarinize uygun olanı seçin (`x64` veya `Arm64`).
2. Kurulum sırasında **Select Additional Tasks** ekranında **Add to PATH** seçeneğinin işaretli olduğunu kontrol edin. Bu seçenek, terminalde `code` yazarak editörü açabilmenizi sağlar.
3. Kurulum bitince yeni bir terminal açın.

> **Not — Yönetici yetkiniz yoksa:** VS Code'un **User** kurulum dosyası yönetici yetkisi istemez; yalnızca sizin kullanıcınız için kurulur. **System** kurulumu ise yönetici ister.

#### macOS

1. <https://code.visualstudio.com/> adresinden macOS sürümünü indirin.
2. İndirilen dosyayı açın ve **Visual Studio Code** uygulamasını **Applications (Uygulamalar)** klasörüne sürükleyin.
3. VS Code'u açın. `Cmd + Shift + P` ile komut paletini açın, `shell command` yazın ve `code` komutunu PATH'e ekleyen seçeneği çalıştırın.
4. Terminali kapatıp yeniden açın.

#### Linux

VS Code indirme sayfasında Fedora/RHEL için `.rpm`, Ubuntu/Debian için `.deb` paketi bulunur. Paketi indirip dağıtımınızın paket yöneticisiyle kurun veya dağıtımınızın deposundaki başka bir editörü (ör. `gedit`, `kate`) kullanın. Ayrıntılı ve güncel yol için VS Code'un Linux kurulum sayfasına bakın.

**Doğrulama:**

```shell
code --version
```

Beklenen: Birkaç satırlık sürüm bilgisi. Komut bulunamazsa terminali yeniden açın; hâlâ bulunamıyorsa editörü menüden açmanız da yeterlidir.

### Adım 3 — Editörü YAML ve betikler için ayarlayın

Ders notunun 5.7 bölümünde anlatılan üç ayarı yapacağız: UTF-8, LF satır sonu, boşlukla girinti.

1. VS Code'da `Ctrl + Shift + P` (macOS'ta `Cmd + Shift + P`) ile komut paletini açın.
2. `Preferences: Open User Settings (JSON)` yazıp seçin. Bir JSON dosyası açılır.
3. Dosyanın içeriğini şu ayarları içerecek şekilde düzenleyin. Dosyada başka ayarlar varsa onları silmeyin; bu satırları süslü parantezlerin içine ekleyin ve satırlar arasında virgül olduğundan emin olun.

```json
{
  "files.encoding": "utf8",
  "files.eol": "\n",
  "files.insertFinalNewline": true,
  "files.trimTrailingWhitespace": true,
  "editor.insertSpaces": true,
  "editor.renderWhitespace": "boundary",
  "[yaml]": {
    "editor.tabSize": 2
  }
}
```

**Açıklama:**

- `files.encoding`: Yeni dosyalar UTF-8 kodlamasıyla kaydedilir.
- `files.eol`: Yeni dosyalarda satır sonu `LF` (`\n`) olur. Bu, Windows'ta en çok sorun çıkaran ayardır.
- `files.insertFinalNewline`: Dosyanın sonuna bir satır sonu ekler; birçok Linux aracı bunu bekler.
- `files.trimTrailingWhitespace`: Satır sonlarındaki görünmez boşlukları siler.
- `editor.insertSpaces`: Tab tuşuna bastığınızda sekme yerine boşluk ekler.
- `editor.renderWhitespace`: Kelimeler arası tek boşluklar dışındaki boşlukları soluk noktalarla gösterir; girinti hatalarını görmenizi sağlar.
- `[yaml]` → `editor.tabSize`: YAML dosyalarında girinti 2 boşluktur.

4. `Ctrl + S` (macOS'ta `Cmd + S`) ile kaydedin.

> **Not:** İsterseniz aynı dosyaya `"telemetry.telemetryLevel": "off"` satırını ekleyerek VS Code'un kullanım verisi göndermesini kapatabilirsiniz.

> **Dikkat:** `files.eol` ayarı yalnızca **yeni** dosyaları etkiler. Var olan bir dosyanın satır sonunu değiştirmek için VS Code'un sağ alt köşesindeki durum çubuğunda yazan `CRLF` yazısına tıklayıp `LF` seçin ve dosyayı yeniden kaydedin.

**Doğrulama:** VS Code'da yeni bir dosya açın (`Ctrl/Cmd + N`). Sağ alttaki durum çubuğunda `UTF-8` ve `LF` yazmalıdır.

### Adım 4 — Git'i kurun

#### Windows

1. <https://git-scm.com/install/windows> adresinden mimarinize uygun (x64 veya ARM64) Git for Windows kurulum dosyasını indirip çalıştırın.
2. Kurulum ekranlarında varsayılan seçenekler bu kurs için uygundur. İki ekrana dikkat edin:
   - **Credential helper** ekranında **Git Credential Manager** seçili kalsın. `LAB-00-03`'te GitHub'a tarayıcıdan giriş yapmanızı bu sağlayacak.
   - **Satır sonu (line ending)** ekranında varsayılan seçenek bırakılabilir; Adım 5'te ayarı ayrıca yapacağız.
3. Kurulum bitince **yeni** bir terminal açın.

Alternatif olarak Git'in resmî sayfası şu `winget` komutunu da verir. Bu paket Git for Windows projesi tarafından bakılmaz ve en son sürümün biraz gerisinde olabilir:

```powershell
winget install --id Git.Git -e --source winget
```

**Açıklama:** `winget`, Windows'un paket yöneticisidir. `--id Git.Git` kurulacak paketin kimliği, `-e` (exact) kimliğin tam eşleşmesini, `--source winget` paketin hangi kaynaktan alınacağını belirtir.

> **Not — Yönetici yetkiniz yoksa:** Git'in resmî sayfasında yönetici gerektirmeyen **Portable** (taşınabilir) sürüm de bulunur. Bu durumda `git` komutunu taşınabilir sürümün klasöründeki `git-bash.exe` veya `git-cmd.exe` üzerinden kullanırsınız; eğitmeninize bildirin.

#### macOS

Apple'ın Git'ini kurmanın en kolay yolu Xcode Komut Satırı Araçlarıdır (Xcode Command Line Tools):

```bash
xcode-select --install
```

**Açıklama:** `xcode-select --install`, Apple'ın geliştirici komut satırı araçlarını (Git dahil) kuran pencereyi açar. Pencerede **Yükle (Install)** düğmesine basın; kurulum birkaç dakika sürebilir. Araçlar zaten kuruluysa komut bunu söyleyen bir hata mesajı verir; bu durumda doğrudan doğrulamaya geçin.

Homebrew kullanıyorsanız alternatif:

```bash
brew install git
```

#### Linux

Fedora, RHEL ailesi:

```bash
sudo dnf install -y git
```

Ubuntu, Debian:

```bash
sudo apt-get update
sudo apt-get install -y git
```

**Açıklama:** `sudo` komutu yönetici yetkisiyle çalıştırır ve parolanızı sorar. `dnf` (Fedora/RHEL) ve `apt-get` (Ubuntu/Debian) paket yöneticileridir. `apt-get update` paket listesini yeniler. `-y` "Emin misiniz?" sorusunu otomatik "evet" olarak yanıtlar.

**Doğrulama (üç işletim sistemi için de):**

```shell
git --version
```

**Örnek çıktı:**

```text
git version 2.xx.x
```

Beklenen: `git version` ile başlayan bir satır. Windows'ta "tanınmıyor" hatası alırsanız terminali kapatıp yeniden açın.

### Adım 5 — Git kimliğinizi ve temel ayarları yapılandırın

Git her commit'e bir yazar adı ve e-posta adresi yazar. Bunlar ayarlanmazsa ilk commit'inizde "Please tell me who you are" hatası alırsınız.

> **İpucu — E-posta gizliliği:** Commit'lerinizdeki e-posta adresi, repo public olursa herkes tarafından görülebilir. GitHub, bunun yerine kullanabileceğiniz bir "noreply" adresi sunar. Bu adresi `LAB-00-03`'te GitHub ayarlarınızdan (Settings → Emails) alabilirsiniz. Şimdilik kendi e-postanızı yazıp `LAB-00-03`'te değiştirebilirsiniz.

Aşağıdaki iki komutta tırnak içindeki değerleri **kendi bilgilerinizle** değiştirin:

```shell
git config --global user.name "Adınız Soyadınız"
git config --global user.email "eposta@ornek.com"
```

**Açıklama:** `git config` Git ayarlarını okur ve yazar. `--global` ayarın bu bilgisayardaki **bütün** repolar için geçerli olmasını sağlar; ayarlar ev klasörünüzdeki `.gitconfig` dosyasına yazılır. `user.name` ve `user.email` commit'lerde görünecek yazar bilgisidir.

Varsayılan dal adını `main` yapın:

```shell
git config --global init.defaultBranch main
```

**Açıklama:** `git init` ile yeni bir repo oluşturduğunuzda ilk dalın adı `main` olur. GitHub da varsayılan olarak `main` kullanır.

Satır sonu davranışını işletim sisteminize göre ayarlayın (GitHub'ın önerisi):

#### Windows

```powershell
git config --global core.autocrlf true
```

#### macOS

```bash
git config --global core.autocrlf input
```

#### Linux

```bash
git config --global core.autocrlf input
```

**Açıklama:** `core.autocrlf`, Git'in satır sonlarını nasıl dönüştüreceğini belirler. `true` (Windows): repoya kaydederken CRLF'yi LF'ye çevirir, dosyaları çalışma klasörüne çıkarırken LF'yi CRLF'ye çevirir. `input` (macOS/Linux): kaydederken CRLF'yi LF'ye çevirir, çıkarırken dokunmaz. Böylece repoda her zaman LF bulunur.

> **Not — `.gitattributes`:** Bir repo, kökündeki `.gitattributes` dosyasıyla bu kişisel ayarı dosya türü bazında geçersiz kılabilir. Kurs reposunda böyle bir dosya vardır: `* text=auto eol=lf` satırı bütün metin dosyalarının çalışma klasörünüzde de **LF** ile çıkmasını sağlar (Windows'ta `core.autocrlf true` olsa bile); `*.ps1 text eol=crlf` satırı ise yalnızca Windows PowerShell betiklerini CRLF ile çıkarır. Bu sayede kurs betikleri Linux'ta `bad interpreter` hatası vermez. `LAB-00-03`'te açacağınız kişisel reponuza da aynı iki satırı içeren bir `.gitattributes` dosyası eklemeniz önerilir.

**Doğrulama:**

```shell
git config --global --list
```

**Örnek çıktı:**

```text
user.name=Adınız Soyadınız
user.email=eposta@ornek.com
init.defaultbranch=main
core.autocrlf=input
```

Beklenen: Listede `user.name`, `user.email`, `init.defaultbranch` ve `core.autocrlf` satırları var. Listede başka satırlar da olabilir; bu normaldir.

### Adım 6 — Editörün doğru dosya ürettiğini test edin

Editörünüzün Türkçe karakterleri UTF-8, satır sonlarını LF olarak kaydettiğini doğrulayacağız.

1. Ev klasörünüzde bir çalışma klasörü oluşturun. Bu klasörü kurs boyunca kullanacaksınız:

```shell
mkdir ~/openshift-calisma
```

**Açıklama:** `mkdir` (make directory) klasör oluşturur. `~` ev klasörünüzü gösterir; bu komut PowerShell'de de aynı şekilde çalışır. Klasör zaten varsa hata verir; bu durumda devam edin.

2. VS Code'da yeni bir dosya açın, içine şu satırı yazın ve `~/openshift-calisma/editor-test.txt` olarak kaydedin:

```text
Türkçe karakter testi: çğıİöşü ÇĞIÖŞÜ
```

3. Kontrol edin:

#### Windows

```powershell
Get-Content -Encoding UTF8 ~/openshift-calisma/editor-test.txt
(Get-Content -Raw ~/openshift-calisma/editor-test.txt) -match "`r`n"
```

**Açıklama:** İlk komut dosyayı UTF-8 olarak okuyup ekrana yazar; Türkçe karakterler doğru görünmelidir. İkinci komut dosyanın içeriğini tek parça okur (`-Raw`) ve içinde CRLF (`` `r`n ``) olup olmadığını sorar. `False` yanıtı satır sonlarının LF olduğunu gösterir.

**Örnek çıktı:**

```text
Türkçe karakter testi: çğıİöşü ÇĞIÖŞÜ
False
```

#### macOS

```bash
cat ~/openshift-calisma/editor-test.txt
file ~/openshift-calisma/editor-test.txt
```

**Açıklama:** `file` komutu dosyanın türünü ve kodlamasını tahmin eder. Satır sonları CRLF olsaydı çıktıda `with CRLF line terminators` ifadesi görünürdü.

**Örnek çıktı:**

```text
Türkçe karakter testi: çğıİöşü ÇĞIÖŞÜ
/Users/kullanici/openshift-calisma/editor-test.txt: Unicode text, UTF-8 text
```

#### Linux

```bash
cat ~/openshift-calisma/editor-test.txt
file ~/openshift-calisma/editor-test.txt
```

**Örnek çıktı:**

```text
Türkçe karakter testi: çğıİöşü ÇĞIÖŞÜ
/home/kullanici/openshift-calisma/editor-test.txt: Unicode text, UTF-8 text
```

**Doğrulama:** Türkçe karakterler bozulmadan görünüyor; Windows'ta CRLF kontrolü `False`, macOS/Linux'ta `file` çıktısında `UTF-8` var ve `CRLF` ifadesi yok.

## Doğrulama

Lab başarıyla tamamlandıysa:

- [ ] `git --version` bir sürüm satırı yazdırıyor.
- [ ] `git config --global --list` çıktısında `user.name` ve `user.email` kendi bilgilerinizi, `init.defaultbranch` değeri `main`'i gösteriyor.
- [ ] Editörünüz yeni dosyaları UTF-8 ve LF ile kaydediyor (Adım 6 kontrolü geçti).
- [ ] Hangi shell'i kullandığınızı biliyorsunuz.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Kurulumdan sonra `git` veya `code` "tanınmıyor / command not found" | Terminal, kurulumdan önce açılmıştı ve PATH güncellenmedi | Terminali tamamen kapatıp yeniden açın. Windows'ta sorun sürerse oturumu kapatıp açın. |
| `xcode-select --install` "already installed" diyor | Araçlar zaten kurulu | Hata değildir; `git --version` ile doğrulayın. |
| `sudo: dnf: command not found` | Debian/Ubuntu tabanlı bir dağıtım kullanıyorsunuz | `apt-get` komutlarını kullanın. |
| VS Code ayar dosyası kaydedilince kırmızı altı çizili hata gösteriyor | JSON'da eksik virgül veya fazladan süslü parantez | Her ayar satırının sonunda (sonuncusu hariç) virgül olduğunu, dosyanın tek bir `{ ... }` bloğu olduğunu kontrol edin. |
| `editor-test.txt` Windows'ta `True` (CRLF var) veriyor | Dosya ayar yapılmadan önce oluşturuldu veya başka bir editörle kaydedildi | VS Code'da durum çubuğundaki `CRLF` yazısına tıklayıp `LF` seçin, yeniden kaydedin. |
| Türkçe karakterler `Ã§` gibi görünüyor | Dosya UTF-8 dışında bir kodlamayla kaydedildi veya okundu | VS Code'da durum çubuğundaki kodlamaya tıklayıp **Save with Encoding → UTF-8** seçin. |
| `git config --global --list` çıktısında `user.email` iki kez görünüyor | Komut farklı değerlerle iki kez çalıştırıldı veya sistem genelinde bir ayar var | `git config --global --show-origin --list` ile ayarın hangi dosyadan geldiğini görün; yanlış olanı `git config --global user.email "doğru-adres"` ile düzeltin. |

## Temizlik

Bu labda kurduğunuz araçlar (editör, Git) ve yaptığınız Git ayarları **kurs boyunca kullanılacağı için kaldırılmaz**. Bu, temizlik kuralının bilinçli bir istisnasıdır.

Yalnızca test dosyasını silin. `~/openshift-calisma` klasörünü silmeyin; sonraki lablarda kullanılacak.

#### Windows

```powershell
Remove-Item ~/openshift-calisma/editor-test.txt
```

#### macOS ve Linux

```bash
rm ~/openshift-calisma/editor-test.txt
```

**Açıklama:** `Remove-Item` (PowerShell) ve `rm` (macOS/Linux) dosyayı siler. Silinen dosya çöp kutusuna gitmez.

**Temizliği doğrulama:**

#### Windows

```powershell
Test-Path ~/openshift-calisma/editor-test.txt
```

Beklenen: `False`.

#### macOS ve Linux

```bash
ls ~/openshift-calisma
```

Beklenen: `editor-test.txt` listede yok (klasör boş olabilir).

> **Not:** Kursu bitirdikten sonra araçları kaldırmak isterseniz: Windows'ta **Ayarlar → Uygulamalar** menüsünden, macOS'ta VS Code'u Uygulamalar klasöründen çöp kutusuna taşıyarak, Linux'ta paket yöneticisiyle (`sudo dnf remove git` veya `sudo apt-get remove git`) kaldırabilirsiniz.

## Challenge

Aşağıdaki iki soruyu yalnızca `git config` komutunu kullanarak yanıtlayın:

1. `user.email` ayarınız tam olarak **hangi dosyada** saklanıyor? Dosyanın yolunu bulun.
2. Bilgisayarınızda Git'in kendi kurulumuyla gelen, sizin yazmadığınız bir ayar var mı (örneğin bir `credential.helper`)? Varsa hangi dosyadan geliyor?

**İpucu 1:** `git config` komutunun, bir ayarın kaynağını gösteren bir seçeneği var. `git config --help` çıktısında "origin" kelimesini arayın.
**İpucu 2:** `--global` yerine hiçbir kapsam seçeneği vermezseniz Git bütün ayar dosyalarını birlikte okur.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre:** İndirmeler zayıf ağda süreyi ikiye katlayabilir. Kurulum dosyalarını ders öncesinde yerel ağda veya USB bellekte hazır bulundurun (bkz. `instructor/notes.md`, "Ders öncesi ortam hazırlığı").
- macOS'ta `xcode-select --install` uzun sürebilir; bu bekleme sırasında Adım 3'ü (editör ayarları) yaptırın.
- En sık hata JSON ayar dosyasındaki eksik virgüldür. Ekranı yansıtıp birlikte düzenlemek hızlıdır.
- Windows'ta satır sonu konusu öğrencilere soyut gelir; M01'de CRLF'li bir betiğin Linux'ta nasıl hata verdiğini canlı göstermek kalıcı öğrenme sağlar.
- `user.email` için noreply adresini `LAB-00-03`'te göstereceğinizi söyleyin; burada zaman kaybetmeyin.
- Yönetici yetkisi olmayan öğrenciler için VS Code User kurulumu ve Portable Git yeterlidir; ancak `LAB-00-05`'teki Podman/WSL2 için genellikle yetki gerekir. Bu öğrencileri erkenden belirleyin.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-07 |
| Ortam | — (henüz çalıştırılmadı) |
| Ürün sürümleri | — (bkz. `versions.yaml`) |
| Kanıt | — (`evidence/LAB-00-02/` henüz yok) |

## Kaynaklar

- Git kurulumu: Windows <https://git-scm.com/install/windows>, macOS <https://git-scm.com/install/mac>, Linux <https://git-scm.com/install/linux> (2026-12-07)
- Git Credential Manager — Git for Windows ile birlikte gelmesi: <https://github.com/git-ecosystem/git-credential-manager/blob/main/docs/install.md> (2026-12-07)
- GitHub satır sonu ayarları: <https://docs.github.com/en/get-started/git-basics/configuring-git-to-handle-line-endings> (2026-12-07)
- GitHub commit e-posta adresi: <https://docs.github.com/en/account-and-profile/setting-up-and-managing-your-personal-account-on-github/managing-email-preferences/setting-your-commit-email-address> (2026-12-07)
- VS Code kurulumu: <https://code.visualstudio.com/docs/setup/windows>, <https://code.visualstudio.com/docs/setup/mac> (2026-12-07)
- VS Code telemetri: <https://code.visualstudio.com/docs/configure/telemetry> (2026-12-07)
