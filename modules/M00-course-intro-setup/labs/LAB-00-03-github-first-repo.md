# LAB-00-03 — GitHub Hesabı, Kurs Reposu ve İlk Commit

Bu labda bir GitHub hesabı açar, kurs boyunca notlarınızı tutacağınız kişisel bir repo oluşturur, ilk commit'inizi GitHub'a gönderir ve kurs reposunu bilgisayarınıza klonlarsınız.

| | |
|---|---|
| **Modül** | M00 — Kursa Giriş ve Çalışma Ortamının Hazırlanması |
| **Seviye** | Seviye 0 |
| **Süre** | ~25 dk |
| **Uyumlu ortamlar** | Öğrenci bilgisayarı (Windows / macOS / Linux) + GitHub |
| **Gerekli yetki** | Normal kullanıcı |
| **Öğrenci başına ortam** | Kendi bilgisayarı ve kendi GitHub hesabı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Bir GitHub hesabı **açıp** güvenli kimlik doğrulamayı (Git Credential Manager veya kişisel erişim belirteci) **yapılandırabileceksiniz**.
- Bir repoyu **klonlayabilecek**, dosya ekleyip commit **oluşturabilecek** ve GitHub'a **gönderebileceksiniz** (`clone` → `status` → `add` → `commit` → `push`).
- `.gitignore` ile sır içerebilecek dosyaları repo dışında **tutabileceksiniz**.
- Kurs reposunu eğitmenin verdiği adresten **klonlayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 5 dk (hesap açma, e-posta doğrulama) · **Uygulama:** 18 dk · **Temizlik:** 2 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-00-02` tamamlandı: Git kurulu, `git config --global --list` adınızı ve e-postanızı gösteriyor.
- [ ] `LAB-00-01`'deki makine kartınız elinizde.
- [ ] Erişebildiğiniz bir e-posta adresi (GitHub doğrulama e-postası gönderir).
- [ ] **Kurs reposunun adresi.** Kurs reposu şu an **private** (yalnızca davet edilenler görebilir). Sınıftaysanız adresi ve erişim davetini eğitmeniniz verir; davet için eğitmeninize GitHub kullanıcı adınızı iletmeniz gerekir. Adres elinizde değilse Adım 8'i sonraya bırakıp diğer adımları yapın.

Ön kontrol:

```shell
git --version
git config --global user.name
```

Beklenen: Bir sürüm satırı ve adınız.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| Windows | DOCUMENTED | Git Credential Manager, Git for Windows ile gelir; ilk `push`'ta tarayıcıda giriş penceresi açılır. |
| macOS | DOCUMENTED | Apple'ın Git'i, girilen token'ı Anahtar Zinciri'nde saklayan `osxkeychain` yardımcısıyla gelir. |
| Linux | DOCUMENTED | Varsayılan bir kimlik bilgisi yardımcısı yoktur; bu labda token'ı bellekte geçici tutan yardımcı ayarlanır. |

## Senaryo

Kurs boyunca iki repo kullanacaksınız:

1. **Kurs reposu** — Eğitmenin yayımladığı materyal. Bunu yalnızca **okursunuz**: klonlar, her dersten önce `git pull` ile güncellersiniz. İçinde değişiklik yapmazsınız.
2. **Kişisel not reposu** — Sizin reponuz (önerilen ad: `openshift-notlarim`). Notlarınızı, makine kartınızı, mini projelerinizi ve kendi YAML dosyalarınızı buraya yazarsınız.

```mermaid
flowchart LR
    subgraph GitHub
        CR[(Kurs reposu<br/>eğitmenin)]
        PR[(openshift-notlarim<br/>sizin)]
    end
    subgraph PC[Bilgisayarınız: ~/openshift-calisma]
        CL[kurs reposu klonu<br/>yalnızca okuma + git pull]
        PL[openshift-notlarim klonu<br/>add / commit / push]
    end
    CR -- git clone / git pull --> CL
    PR -- git clone --> PL
    PL -- git push --> PR
```

Oluşturulacaklar: GitHub hesabı; GitHub'da `openshift-notlarim` reposu; (macOS/Linux'ta) bir kişisel erişim belirteci; `~/openshift-calisma/openshift-notlarim` ve kurs reposunun yerel klonları.

## Adımlar

### Adım 1 — GitHub hesabı açın

1. <https://github.com/signup> adresine gidin ve hesap oluşturma adımlarını izleyin.
2. **Kullanıcı adı** seçerken bunun commit'lerinizde ve repo adreslerinizde görüneceğini unutmayın; profesyonel bir ad seçin.
3. GitHub'ın gönderdiği doğrulama e-postasındaki adımı tamamlayın. E-posta doğrulanmadan bazı işlemler (ör. token oluşturma) yapılamaz.
4. GitHub sizden iki adımlı doğrulamayı (two-factor authentication, 2FA) etkinleştirmenizi isteyebilir. İstemese de etkinleştirmeniz önerilir: **Settings → Password and authentication**.

> **Not:** Zaten bir GitHub hesabınız varsa yenisini açmanız gerekmez.

**Doğrulama:** GitHub'a giriş yapabiliyorsunuz ve sağ üstteki profil resminize tıkladığınızda kullanıcı adınızı görüyorsunuz.

### Adım 2 — (Önerilen) E-posta adresinizi gizleyin

Commit'lere yazılan e-posta adresi, repo public olursa herkesçe görülebilir. GitHub bunun yerine bir "noreply" adresi sunar.

1. GitHub'da **Settings → Emails** sayfasına gidin.
2. **Keep my email addresses private** seçeneğini işaretleyin. Sayfada size özel noreply adresi gösterilir (`...@users.noreply.github.com` ile biter).
3. Bu adresi Git'e tanıtın (tırnak içini sayfada gördüğünüz adresle değiştirin):

```shell
git config --global user.email "sayfada-gorunen-noreply-adresi@users.noreply.github.com"
```

**Açıklama:** `LAB-00-02`'de ayarladığınız `user.email` değerini noreply adresiyle değiştirir. Bundan sonraki commit'lerde bu adres görünür.

**Doğrulama:**

```shell
git config --global user.email
```

Beklenen: Girdiğiniz noreply adresi.

### Adım 3 — GitHub'da kişisel reponuzu oluşturun

1. GitHub'da sağ üstteki **+** simgesine tıklayın → **New repository**.
2. **Repository name:** `openshift-notlarim`
3. **Visibility:** **Private** (önerilen). Notlarınızı yalnızca siz ve davet ettiğiniz kişiler görür.
4. **Add a README file** seçeneğini işaretleyin. Böylece repo boş olmaz ve doğrudan klonlanabilir.
5. **Create repository** düğmesine basın.

**Doğrulama:** Tarayıcıda `https://github.com/<kullanıcı-adınız>/openshift-notlarim` adresinde içinde `README.md` olan reponuzu görüyorsunuz.

### Adım 4 — Kimlik doğrulamayı hazırlayın

GitHub, Git işlemlerinde **hesap parolasını kabul etmez**. `git push` sırasında parolanızı girerseniz "Authentication failed" hatası alırsınız. İşletim sisteminize göre aşağıdaki yolu izleyin.

#### Windows

Bir şey yapmanız gerekmez. Git for Windows ile gelen **Git Credential Manager (GCM)**, Adım 7'deki ilk `push`'ta bir giriş penceresi açar; tarayıcıda GitHub'a giriş yapıp izin verirsiniz. GCM bu bilgiyi Windows'un kimlik bilgisi deposunda güvenle saklar.

#### macOS ve Linux

Bir **kişisel erişim belirteci (personal access token, PAT)** oluşturacaksınız. Git parola sorduğunda parolanız yerine bu token'ı gireceksiniz.

1. GitHub'da profil resminize tıklayın → **Settings** → sol menünün en altında **Developer settings**.
2. **Personal access tokens → Fine-grained tokens → Generate new token**.
3. **Token name:** `openshift-notlarim-push`
4. **Expiration:** 30 gün gibi kısa bir süre seçin. GitHub, token'lara mutlaka son kullanma tarihi verilmesini önerir.
5. **Repository access:** **Only select repositories** → `openshift-notlarim`.
6. **Permissions → Repository permissions → Contents:** **Read and write**.
7. **Generate token** düğmesine basın ve gösterilen token'ı kopyalayın.

> **Dikkat:** Token, parolanız kadar gizlidir. Bir parola yöneticisinde saklayın. **Hiçbir dosyaya, nota veya repoya yapıştırmayın**; ekran görüntüsünü paylaşmayın. Token'ı kaybederseniz aynı sayfadan silip yenisini oluşturursunuz.

Linux'ta, girdiğiniz token'ın her işlemde yeniden sorulmaması için Git'e token'ı **bir saat boyunca bellekte** tutmasını söyleyin (diske yazılmaz):

```bash
git config --global credential.helper 'cache --timeout=3600'
```

**Açıklama:** `credential.helper`, Git'in kimlik bilgilerini nereden alıp nerede saklayacağını belirler. `cache` yardımcısı bilgiyi yalnızca bellekte tutar; `--timeout=3600` süreyi saniye cinsinden (1 saat) verir.

macOS'ta bu ayara gerek yoktur: Apple'ın Git'i `osxkeychain` yardımcısıyla gelir ve token'ı Anahtar Zinciri'nde saklar. Kontrol etmek için:

```bash
git config --show-origin --get-all credential.helper
```

**Örnek çıktı (macOS):**

```text
file:/Library/Developer/CommandLineTools/usr/share/git-core/gitconfig    osxkeychain
```

> **Dikkat:** `credential.helper store` ayarını kullanmayın; token'ı ev klasörünüzde **düz metin** dosyasına yazar.

**Doğrulama:** Windows'ta yapılacak bir şey yok. macOS/Linux'ta token'ı oluşturdunuz ve güvenli bir yerde sakladınız.

### Adım 5 — Kişisel reponuzu klonlayın

Önce GitHub kullanıcı adınızı bir değişkene yazın. Tırnak içini **kendi kullanıcı adınızla** değiştirin.

#### Windows

```powershell
$GITHUB_USER = "kullanici-adiniz"
```

#### macOS ve Linux

```bash
GITHUB_USER="kullanici-adiniz"
```

**Açıklama:** Bu satır, `GITHUB_USER` adında bir shell değişkeni oluşturur. Sonraki komutlarda `$GITHUB_USER` yazılan yere bu değer konur. Değişken yalnızca bu terminal penceresinde geçerlidir; terminali kapatırsanız yeniden tanımlamanız gerekir.

Ardından çalışma klasörünüze geçip reponuzu klonlayın (bu komutlar üç işletim sisteminde de aynıdır):

```shell
cd ~/openshift-calisma
git clone "https://github.com/$GITHUB_USER/openshift-notlarim.git"
cd openshift-notlarim
```

**Açıklama:**

- `cd` (change directory) bulunduğunuz klasörü değiştirir. `~/openshift-calisma` klasörünü `LAB-00-02`'de oluşturmuştunuz; yoksa önce `mkdir ~/openshift-calisma` çalıştırın.
- `git clone <adres>` uzak repoyu bütün geçmişiyle kopyalar ve repo adında yeni bir klasör oluşturur. Klonlanan reponun uzak adı otomatik olarak `origin` olur.
- Repo private olduğu için klonlama sırasında kimlik doğrulama istenir: Windows'ta GCM tarayıcı penceresi açılır; macOS/Linux'ta `Username` için GitHub kullanıcı adınızı, `Password` için **Adım 4'teki token'ı** girin. Token yazarken ekranda hiçbir karakter görünmez; bu normaldir.

**Örnek çıktı:**

```text
Cloning into 'openshift-notlarim'...
remote: Enumerating objects: 3, done.
remote: Counting objects: 100% (3/3), done.
remote: Total 3 (delta 0), reused 0 (delta 0), pack-reused 0
Receiving objects: 100% (3/3), done.
```

**Doğrulama:**

```shell
git status
```

**Örnek çıktı:**

```text
On branch main
Your branch is up to date with 'origin/main'.

nothing to commit, working tree clean
```

Beklenen: `On branch main` ve `nothing to commit, working tree clean`.

### Adım 6 — Dosya ekleyin ve ilk commit'inizi oluşturun

Üç dosya ekleyeceksiniz: makine kartınız, sırları repo dışında tutacak bir `.gitignore` ve satır sonlarını sabitleyen bir `.gitattributes`.

1. Editörünüzle klasörü açın:

```shell
code .
```

**Açıklama:** `code` VS Code'u açar; `.` "bulunduğum klasör" anlamına gelir. `code` komutu çalışmıyorsa VS Code'u menüden açıp **File → Open Folder** ile `openshift-notlarim` klasörünü seçin.

2. Klasörde `makine-karti.md` adında yeni bir dosya oluşturun ve `LAB-00-01`'deki makine kartınızı içine yazın. Kartta seri numarası, bilgisayar adı, kullanıcı adı veya IP adresi olmadığından emin olun.

3. Klasörde `.gitignore` adında (başında nokta var) yeni bir dosya oluşturun ve şu satırları yazın:

```text
# Never commit secrets or credentials
*.env
.env.*
*.key
*.pem
id_rsa*
id_ed25519*
*kubeconfig*
pull-secret*
```

**Açıklama:** Her satır bir dosya adı kalıbıdır; `*` "herhangi bir karakter dizisi" anlamına gelir. Bu kalıplarla eşleşen dosyalar `git status` çıktısında görünmez ve yanlışlıkla commit edilemez. `id_rsa*` ve `id_ed25519*` SSH özel anahtarlarını, `.env.*` ise `.env.local` gibi ortam dosyalarını kapsar. `#` ile başlayan satır açıklamadır.

4. Klasörde `.gitattributes` adında yeni bir dosya oluşturun ve şu satırları yazın (kurs reposundaki ayarın aynısı; bkz. `LAB-00-02` Adım 5):

```text
* text=auto eol=lf
*.ps1 text eol=crlf
```

**Açıklama:** İlk satır, Git'in metin olarak tanıdığı bütün dosyaların hem repoda hem çalışma klasörünüzde LF satır sonuyla tutulmasını sağlar; işletim sisteminizdeki `core.autocrlf` ayarından bağımsızdır. İkinci satır yalnızca Windows PowerShell betiklerini CRLF ile çıkarır.

5. Dosyaları kaydedin ve terminale dönün. Önce durumu görün:

```shell
git status
```

**Örnek çıktı:**

```text
On branch main
Your branch is up to date with 'origin/main'.

Untracked files:
  (use "git add <file>..." to include in what will be committed)
    .gitattributes
    .gitignore
    makine-karti.md

nothing added to commit but untracked files present (use "git add" to track)
```

**Açıklama:** "Untracked files", Git'in henüz izlemediği yeni dosyalardır.

6. Dosyaları hazırlık alanına ekleyin ve tekrar bakın:

```shell
git add .gitattributes .gitignore makine-karti.md
git status
```

**Açıklama:** `git add`, belirtilen dosyaları bir sonraki commit'e girecek şekilde hazırlık alanına (staging area) koyar. Dosya adlarını tek tek yazmak, istemediğiniz bir dosyanın yanlışlıkla eklenmesini önler.

**Örnek çıktı:**

```text
On branch main
Your branch is up to date with 'origin/main'.

Changes to be committed:
  (use "git restore --staged <file>..." to unstage)
    new file:   .gitattributes
    new file:   .gitignore
    new file:   makine-karti.md
```

7. Commit oluşturun:

```shell
git commit -m "Add machine card and git settings"
```

**Açıklama:** `git commit`, hazırlık alanındaki değişiklikleri kalıcı bir anlık görüntü olarak kaydeder. `-m` commit mesajını komut satırında vermenizi sağlar. Mesaj, değişikliğin **ne** yaptığını kısaca anlatmalıdır. (Kendi reponuzda Türkçe mesaj da yazabilirsiniz.)

**Örnek çıktı:**

```text
[main 1a2b3c4] Add machine card and git settings
 3 files changed, 25 insertions(+)
 create mode 100644 .gitattributes
 create mode 100644 .gitignore
 create mode 100644 makine-karti.md
```

**Doğrulama:**

```shell
git log --oneline
```

**Örnek çıktı:**

```text
1a2b3c4 (HEAD -> main) Add machine card and git settings
9f8e7d6 (origin/main, origin/HEAD) Initial commit
```

Beklenen: En üstte sizin commit'iniz. `origin/main` henüz bir önceki commit'i gösteriyor; yani commit'iniz yalnızca bilgisayarınızda, GitHub'a henüz gönderilmedi.

### Adım 7 — Commit'inizi GitHub'a gönderin

```shell
git push
```

**Açıklama:** `git push`, yerel dalınızdaki yeni commit'leri uzak repoya (`origin`) gönderir. Kimlik doğrulama istenirse: Windows'ta GCM penceresinde GitHub'a giriş yapın; macOS/Linux'ta kullanıcı adınızı ve **token'ı** girin.

**Örnek çıktı:**

```text
Enumerating objects: 5, done.
Counting objects: 100% (5/5), done.
Writing objects: 100% (4/4), 650 bytes | 650.00 KiB/s, done.
Total 4 (delta 0), reused 0 (delta 0), pack-reused 0
To https://github.com/kullanici-adiniz/openshift-notlarim.git
   9f8e7d6..1a2b3c4  main -> main
```

**Doğrulama:**

```shell
git status
```

Beklenen: `Your branch is up to date with 'origin/main'.` Ayrıca tarayıcıda reponuzu yenilediğinizde `makine-karti.md`, `.gitignore` ve `.gitattributes` dosyalarını ve commit mesajınızı görmelisiniz.

### Adım 8 — Kurs reposunu klonlayın

Kurs reposunun adresini eğitmeniniz verir. Repo private olduğu sürece önce erişim daveti gerekir: GitHub size bir davet e-postası veya bildirimi gönderir; **daveti kabul etmeden** klonlama "Repository not found" hatası verir.

> **Not — Kendi başınıza çalışıyorsanız:** Kurs reposunun sahibi sizseniz veya repo public olduysa davet gerekmez; adresi doğrudan kullanın.

Adresi bir değişkene yazın. Tırnak içini **eğitmenin verdiği adresle** değiştirin:

#### Windows

```powershell
$COURSE_REPO_URL = "https://github.com/egitmenin-verdigi/repo-adresi.git"
```

#### macOS ve Linux

```bash
COURSE_REPO_URL="https://github.com/egitmenin-verdigi/repo-adresi.git"
```

Ardından klonlayın (üç işletim sisteminde aynı):

```shell
cd ~/openshift-calisma
git clone "$COURSE_REPO_URL"
```

**Açıklama:** `git clone`, kurs reposunu `~/openshift-calisma` altına, repo adını taşıyan bir klasöre kopyalar.

> **Dikkat — macOS ve Linux'ta private kurs reposu:** Adım 4'te oluşturduğunuz token yalnızca kendi reponuza yetkilidir. GitHub'ın dokümantasyonuna göre fine-grained token'lar, **collaborator** olarak eklendiğiniz başka bir kişinin reposuna erişemez. Bu durumda eğitmeninizin belirteceği yöntemi kullanın; seçenekler: (a) Git Credential Manager kurmak (tarayıcıdan giriş; kurulum yolu Kaynaklar'da), (b) yalnızca `repo` yetkili, **kısa süreli** bir klasik (classic) token oluşturmak — bu token erişebildiğiniz bütün repolara yetkili olduğu için süresini kısa tutun, (c) SSH anahtarı (SSH, M01'de anlatılır). Windows'ta GCM bu durumu kendiliğinden çözer.
>
> **Önce kayıtlı token'ı temizleyin:** Kimlik bilgisi yardımcıları kaydı repo yoluna göre değil **sunucuya** (`github.com`) göre tutar. Bu yüzden Git, Adım 5–7'de kaydedilen kişisel repo token'ınızı kurs reposu için de yeniden kullanır; sonuç, token sorulmadan gelen bir `Repository not found` hatası olabilir (bu davranış doğrulanmalı). Yeni yöntemi kullanmadan önce kayıtlı bilgiyi silin:
>
> ```bash
> printf "protocol=https\nhost=github.com\n\n" | git credential reject
> ```
>
> Alternatif olarak Git'e GitHub kimlik bilgilerini repo yoluna göre ayrı tutmasını söyleyebilirsiniz; bu durumda her repo için bilgi ayrıca sorulur ve saklanır (yardımcınızla davranışı doğrulanmalı):
>
> ```shell
> git config --global credential.https://github.com.useHttpPath true
> ```

Klasörün adını görün ve içine girin:

```shell
ls
```

**Örnek çıktı:**

```text
openshift          openshift-notlarim
```

```shell
cd openshift
git log -1 --oneline
git remote -v
```

**Açıklama:** Klasör adı kurs reposunun adıdır; yukarıdaki örnekte `openshift`. Sizin listenizde farklıysa `cd` komutunda o adı kullanın. `git log -1 --oneline` en son commit'i tek satırda gösterir. `git remote -v` uzak reponun adresini gösterir (`fetch` ve `push` için iki satır).

**Örnek çıktı:**

```text
a1b2c3d docs: add course intro module
origin    https://github.com/egitmenin-verdigi/repo-adresi.git (fetch)
origin    https://github.com/egitmenin-verdigi/repo-adresi.git (push)
```

**Doğrulama:** `git log -1 --oneline` bir commit satırı gösteriyor ve `START_HERE.md` dosyası klasörde var.

> **Dikkat:** Kurs reposunun klonunda dosya **değiştirmeyin**. Değiştirirseniz bir sonraki `git pull` çakışma (conflict) verebilir. Notlarınızı ve denemelerinizi `openshift-notlarim` reposuna yazın.

## Doğrulama

Lab başarıyla tamamlandıysa:

- [ ] GitHub'da `openshift-notlarim` reponuzda `makine-karti.md`, `.gitignore` ve `.gitattributes` dosyaları ve sizin commit'iniz görünüyor.
- [ ] `openshift-notlarim` klasöründe `git status` çıktısı `Your branch is up to date with 'origin/main'` ve `nothing to commit, working tree clean` diyor.
- [ ] Kurs reposunun klasöründe `git log -1 --oneline` bir commit gösteriyor.
- [ ] Hiçbir dosyada token, parola veya kişisel bilgi yok.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `remote: Support for password authentication was removed` veya `Authentication failed` | Parola olarak GitHub hesap parolası girildi | Parola yerine token girin (macOS/Linux) veya GCM penceresinden giriş yapın (Windows). |
| Yanlış token girdim, Git artık sormuyor ve hep hata veriyor | Yanlış bilgi kimlik bilgisi yardımcısında saklandı | Aşağıdaki komutla saklanan bilgiyi silin, sonra yeniden deneyin. |
| `remote: Repository not found` (token hiç sorulmadan) | Adres yanlış; repo private ve davet kabul edilmedi; ya da kimlik bilgisi yardımcısı, kişisel reponuz için kaydedilmiş ve kurs reposuna yetkisi olmayan token'ı yeniden kullanıyor (doğrulanmalı) | Adresi kontrol edin; GitHub bildirimlerinden daveti kabul edin; kayıtlı bilgiyi aşağıdaki `git credential reject` komutuyla silip doğru yöntemle yeniden deneyin (Adım 8 Dikkat kutusu). |
| `Author identity unknown` / `Please tell me who you are` | Git kimliği ayarlanmamış | `LAB-00-02` Adım 5. |
| `.gitignore` dosyası Windows Gezgini'nde görünmüyor | Gezgin, adı noktayla başlayan dosyaları gizli gösterebilir | Dosyayı VS Code'dan düzenleyin; `git status` dosyanın varlığını gösterir. |
| `git push` "rejected ... fetch first" diyor | GitHub'daki repoda sizin bilgisayarınızda olmayan bir commit var (ör. web arayüzünden README'yi düzenlediniz) | Önce `git pull`, sonra yeniden `git push`. |
| `fatal: destination path 'openshift-notlarim' already exists` | Aynı klasöre ikinci kez klonlamaya çalıştınız | Zaten klonlanmış; `cd openshift-notlarim` ile içine girin. |

Kimlik bilgisi yardımcısında saklanan yanlış GitHub bilgisini silmek için (macOS ve Linux terminalinde):

```bash
printf "protocol=https\nhost=github.com\n\n" | git credential reject
```

**Açıklama:** `git credential reject`, standart girdiden aldığı protokol ve sunucu bilgisine ait kayıtlı kimlik bilgisini, yapılandırılmış yardımcıdan siler. Bir sonraki işlemde Git kimlik bilgisini yeniden sorar. Windows'ta aynı işi **Denetim Masası → Kimlik Bilgileri Yöneticisi → Windows Kimlik Bilgileri** (Türkçe Windows'taki etiketler doğrulanmalı; İngilizce Windows'ta *Credential Manager → Windows Credentials*) altındaki `git:https://github.com` kaydını silerek yapın.

## Temizlik

Bu labda oluşturduğunuz iki repo klonu ve GitHub'daki `openshift-notlarim` reposu **kurs boyunca kullanılacağı için silinmez**. Bu, temizlik kuralının bilinçli bir istisnasıdır.

Yapmanız gerekenler:

1. Token'ı bir dosyaya veya nota yazdıysanız o dosyayı silin ve token'ı GitHub'da iptal edip (**Settings → Developer settings → Personal access tokens**) yenisini oluşturun.
2. Kurs reposunun klonunda değişiklik olmadığını doğrulayın:

```shell
cd ~/openshift-calisma/openshift
git status
```

Beklenen: `nothing to commit, working tree clean`. (Klasör adınız farklıysa `cd` komutunu ona göre düzenleyin.)

3. Challenge'da bir dal oluşturduysanız, birleştirdikten sonra hem yerel hem uzak dalı silin (çözüm dosyasında anlatılır).

## Challenge

Kişisel reponuzda bir **dal (branch)** açın, o dalda `README.md` dosyasına "Bu repo OpenShift kursu notlarımı içerir." cümlesini ekleyin, commit edip dalı GitHub'a gönderin. Ardından GitHub web arayüzünde bu dal için bir **pull request** açıp `main`'e birleştirin ve değişikliği bilgisayarınızdaki `main` dalına geri alın. Son olarak kullandığınız dalı yerelde ve GitHub'da silin.

**İpucu 1:** Yeni dal oluşturup ona geçmek için `git switch` komutunun bir seçeneği var.
**İpucu 2:** Yeni bir dalı ilk kez gönderirken Git size hangi komutu kullanmanız gerektiğini hata mesajında söyler; mesajı okuyun.
**İpucu 3:** Birleştirmeden sonra yerel `main` dalınız GitHub'ın gerisinde kalır; hangi komut uzak değişiklikleri alıyordu?

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Ders öncesi:** Kurs reposu private olduğu için öğrencilerin GitHub kullanıcı adlarını **ders öncesinde** toplayıp erişim davetlerini gönderin; davet kabulünü ilk derste kontrol edin. Kullanıcı adı listesini repoya koymayın.
- En sık hata, `push` sırasında GitHub parolasının girilmesidir. Hatayı önceden söyleyin; yine de yaşandığında `git credential reject` komutunu birlikte çalıştırın.
- macOS/Linux kullanan öğrencilerin private kurs reposunu klonlayabilmesi için sınıfta tek bir yöntemi standartlaştırın (bkz. `instructor/notes.md`, "Sık yapılan öğrenci hataları").
- Token ekranını yansıtırken kendi token'ınızı göstermeyin; demo için ayrı, hemen iptal edeceğiniz bir token kullanın.
- `.gitignore` konusunu `instructor/demo-script.md`'deki "parola dosyası" demosuyla bağlayın.
- Challenge, pull request kavramını ilk kez gösterir; zaman yoksa ödev olarak verin.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-07 |
| Ortam | — (henüz çalıştırılmadı) |
| Ürün sürümleri | — |
| Kanıt | — (`evidence/LAB-00-03/` henüz yok) |

## Kaynaklar

- GitHub uzak repolar ve HTTPS kimlik doğrulama: <https://docs.github.com/en/get-started/git-basics/about-remote-repositories> (2026-12-07)
- GitHub kişisel erişim belirteçleri ve fine-grained token sınırlamaları: <https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens> (2026-12-07)
- GitHub commit e-posta adresi ve gizlilik: <https://docs.github.com/en/account-and-profile/setting-up-and-managing-your-personal-account-on-github/managing-email-preferences/setting-your-commit-email-address> (2026-12-07)
- Git Credential Manager kurulumu (macOS, Linux): <https://github.com/git-ecosystem/git-credential-manager/blob/main/docs/install.md> (2026-12-07)
