# LAB-17-02 — AWS Hesabını Hazırlama: IAM Kimliği, MFA, Bütçe Uyarısı, AWS CLI ve Kimlik Doğrulama

Bu labda bir AWS hesabını OpenShift kurulumuna hazırlarsınız: kök kullanıcıyı kilitler, bütçe uyarısı kurar, kurulum için ayrı bir IAM kullanıcısı (`ocp-installer`) açar, iş istasyonuna AWS CLI kurar ve kimliği salt okunur komutlarla doğrularsınız. Lab, kurulumun **hangi kimlikle** yapılacağına ve o kimliğin **neden** uzun ömürlü bir erişim anahtarı taşıdığına odaklanır.

| | |
|---|---|
| **Modül** | M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~45 dk |
| **Uyumlu ortamlar** | `ENV-10 (AWS IPI)` — rehber: [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../../environments/ENV-10-aws-bare-metal/aws-ipi.md) Faz 0 ve Faz A |
| **Gerekli yetki** | AWS'de kök kullanıcı (yalnızca A ve MFA adımları) ve ardından MFA'lı bir yönetici kimliği; iş istasyonunda normal kullanıcı (AWS CLI kullanıcı dizinine kurulur, `sudo` gerekmez). Cluster yetkisi gerekmez |
| **Öğrenci başına ortam** | Her öğrencinin **kendi** AWS hesabı. Paylaşılan hesap veya paylaşılan erişim anahtarı uygun değildir. Hesabı olmayan öğrenci A bölümünü yapar, B bölümünü eğitmenin ekranından izler |
| **Doğrulama durumu** | `DOCUMENTED` (gerçek bir AWS hesabında çalıştırılmadı; kursun AWS hesabı yok) |

> **Not — Bu lab ücret doğurur mu?** Bu labdaki adımların kendisi AWS'de **kaynak ücreti doğurmaz**: IAM kullanıcısı, erişim anahtarı, MFA ve bütçe tanımı ücretsizdir. Yine de yeni bir AWS hesabı açmak bir ödeme yöntemi ister ve hesap açıldıktan sonra yapılan her ücretli işlem faturaya yansır. Hesap açmak ve ödeme yöntemi tanımlamak **sahibin açık onayını** gerektirir (kursun varsayılan bütçesi 0).

> **Uyarı — Erişim anahtarı bir paradır:** Bu labda oluşturacağınız `ocp-installer` anahtarı hesabınızda her şeyi yapabilir. Sızarsa başkası sizin adınıza ücretli kaynak açabilir. Anahtarı sohbet kanalına, e-postaya, ekran görüntüsüne, bir repoya veya başka bir öğrenciye vermeyin. Hesap kimliğini (12 hane) de kanıt dosyalarında maskeleyin.

## Amaç

Bu lab sonunda:

- AWS kök kullanıcısının neden günlük işte kullanılmadığını **açıklayabilecek** ve kök kullanıcıyı MFA ile **kilitleyebileceksiniz**.
- OpenShift belgesinin istediği kurulum kimliğini (`AdministratorAccess`, programatik erişim, uzun ömürlü anahtar) **oluşturabileceksiniz**.
- MFA ile üretilen geçici oturum anahtarının kurulumda neden kullanılamadığını **açıklayabileceksiniz**.
- AWS CLI'yi kurup adlandırılmış bir profille **yapılandırabilecek**, kimliği salt okunur komutlarla **doğrulayabileceksiniz**.
- Bir bütçe uyarısı **kurabilecek** ve bunun neden harcamayı durdurmadığını **açıklayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** A bölümü (onay kaydı, AWS CLI kurulumu) ~15 dk · B bölümü (kök kullanıcı, bütçe, IAM kullanıcısı, profil, doğrulama) ~25 dk · ön kontrol betiği ~5 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 5.1–5.3 bölümlerini okudunuz; LAB-17-01'i yaptınız veya okudunuz.
- [ ] İş istasyonu hazır: kursun prova ortamı `crc-host` (RHEL, Google Cloud VM; ENV-01) veya başka bir Linux makinesi. Bu makine M17 boyunca kurulum ve imha için kullanılacak.
- [ ] Kurs reposu iş istasyonunda klonlu (`~/openshift` varsayılır).
- [ ] B bölümü için: ödeme yöntemi tanımlı bir AWS hesabı ve kök kullanıcı bilgileri. **Hesap açmak için sahibin onayı** gerekir.
- [ ] Ön kontrol:

```bash
uname -m
command -v curl unzip python3 dig || true
ls ~/openshift/scripts/m17/
```

**Açıklama:**

- `uname -m`: İşlemci mimarisi. `x86_64` bekleniyor; AWS CLI paketi buna göre seçilir.
- `command -v …`: Komutların yolunu yazar; eksik olanlar için satır çıkmaz. `|| true` eksik komut olduğunda bile satırın hata koduyla bitmemesi içindir.
- `ls ~/openshift/scripts/m17/`: Kursun AWS betiklerinin yerinde olduğunu gösterir.

**Örnek çıktı (doğrulanmadı):**

```text
x86_64
/usr/bin/curl
/usr/bin/unzip
/usr/bin/python3
/usr/bin/dig
aws-orphan-scan.sh  aws-preflight.sh
```

> **Not:** `unzip` veya `dig` yoksa RHEL'de `sudo dnf -y install unzip bind-utils` ile kurulur. Kendi makinenize paket kurmadan önce onayınızı verin.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-10 (AWS IPI)` — kendi AWS hesabı | DOCUMENTED | Hesap açmak ödeme yöntemi ve onay ister |
| AWS hesabı yok | Kısmi | Yalnızca A bölümü (onay kaydı, AWS CLI kurulumu, `aws --version`) |
| Developer Sandbox / OpenShift Local | Uygun değil | Konu bulut hesabıdır |
| Kurum hesabı (AWS Organizations, SCP) | Kısmi | SCP'ler izinleri kısıtlayabilir; `credentialsMode` açıkça seçilmelidir (README 5.9). Kurumun bulut ekibiyle önceden konuşun |

## Senaryo

Müşterinin AWS hesabı açıldı; şu an hesabı yalnızca kök kullanıcıyla yönetiyorlar ve "kurulumu da bununla yapalım" diyorlar. Siz önce kök kullanıcıyı kilitleyecek, harcama uyarısını kuracak, kurulum için ayrı ve yalnızca komut satırından kullanılan bir kimlik açacaksınız. İş istasyonunuz bu kimlikle çalışacak; kök kullanıcı bir daha yalnızca hesap ve faturalandırma işleri için açılacak.

```mermaid
flowchart LR
  R["Kök kullanıcı<br/>MFA, anahtar yok"] -->|bir kez| A["Yönetici kimliği<br/>(MFA'lı)"]
  A --> B["AWS Budgets<br/>uyarı"]
  A --> U["IAM kullanıcısı ocp-installer<br/>AdministratorAccess<br/>yalnızca erişim anahtarı"]
  U --> P["İş istasyonu<br/>~/.aws profil: ocp-installer"]
  P --> V["aws sts get-caller-identity<br/>aws-preflight.sh"]
```

Oluşturulacaklar: AWS'de bir bütçe, bir IAM kullanıcısı ve onun erişim anahtarı; iş istasyonunda `~/.local/aws-cli`, `~/.aws/` profili ve `~/ocp-install/aws-session.env`.

## Adımlar

### A bölümü — AWS hesabı olmadan yapılabilenler

#### Adım 1 — Onay kaydını doldurun

Para harcatan ilk adımdan önce kimin, ne kadar ve ne süreyle onay verdiği yazılı olmalıdır. ENV-10 rehberindeki onay kaydını **repo dışındaki** bir nota kopyalayın:

```bash
mkdir -p ~/ocp-install && chmod 700 ~/ocp-install
cat > ~/ocp-install/aws-session-notes.md <<'EOF'
AWS IPI APPROVAL RECORD
Date:                      YYYY-MM-DD
Approver:                  <name / role>
AWS account alias:         <alias>            (never commit)
Region:                    <region>
Approved budget ceiling:   <amount + currency>
Pricing Calculator estimate (date, region):
  per session (<N> hours): <amount>
  if forgotten, per day:   <amount>
Max cluster lifetime:      <hours>   -> cluster must be destroyed by: <date time>
Approved phases:
  [ ] B  Route 53 public hosted zone (monthly charge while it exists)
  [ ] C  quota increase requests (if any)
  [ ] F  openshift-install create cluster (hourly charges)
  [ ] H3 hibernation (multi-day; extra approval)
Who destroys and verifies zero billing: <name>
EOF
chmod 600 ~/ocp-install/aws-session-notes.md
```

**Açıklama:**

- `mkdir -p ~/ocp-install && chmod 700 …`: M17'nin bütün kurulum dosyaları bu dizinde, **repo dışında** durur; dizine yalnızca siz erişirsiniz.
- `cat > … <<'EOF'`: Onay kaydı şablonunu dosyaya yazar (ENV-10 Faz 0.1 ile aynı). Tahmin satırlarını LAB-17-04'te dolduracaksınız.
- `chmod 600`: Dosyada hesap takma adı olacak; yalnızca siz okursunuz.

> **Uyarı:** "Approved budget ceiling" boşsa veya 0 ise LAB-17-03'ün ücretli bölümüne ve LAB-17-06'ya geçilmez. Kursun varsayılan bütçesi 0'dır.

#### Adım 2 — AWS CLI sürüm 2'yi kullanıcı dizinine kurun

> **Not — Onay:** Bu adım iş istasyonuna yazılım kurar. Kursun kuralı gereği kendi makinenize (veya `crc-host`'a) kurulum yapmadan önce onayınızı verin. Kurulum kullanıcı dizinine yapılır; sistem dosyalarına dokunmaz.

```bash
mkdir -p ~/tmp/awscli && cd ~/tmp/awscli
curl -fL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip -q awscliv2.zip
./aws/install -i ~/.local/aws-cli -b ~/.local/bin
hash -r
aws --version
```

**Açıklama:**

- `curl -fL … -o awscliv2.zip`: AWS'nin resmî x86_64 Linux paketini indirir. `-f` sunucu hata verirse hata sayfasını dosyaya kaydetmez; `-L` yönlendirmeyi izler.
- `unzip -q`: Paketi sessizce açar.
- `./aws/install -i ~/.local/aws-cli -b ~/.local/bin`: `-i` program dosyalarının kopyalanacağı dizin, `-b` `aws` komut bağlantısının konacağı dizin. Kullanıcı dizinine kurulduğu için `sudo` gerekmez.
- `hash -r`: Kabuğun eski komut yollarını unutmasını sağlar.
- `aws --version`: Kurulumu doğrular.

**Örnek çıktı (doğrulanmadı):**

```text
aws-cli/2.x.y Python/3.x.y Linux/6.x.y exe/x86_64.rhel.10
```

> **Not:** AWS'nin kurulum sayfası desteklenen dağıtımlar arasında RHEL'i adıyla anmaz; RHEL 10'da çalışması **doğrulanmalı** (ilk çalıştırmada `field-notes.md`'ye yazın). `aws: command not found` görürseniz `~/.local/bin` `PATH`'inizde değildir; yeni bir oturum açın veya `export PATH="$HOME/.local/bin:$PATH"` yazın. AWS kurulum paketinin imzasını doğrulamayı da anlatır; bu lab o adımı atlar.

```bash
cd ~ && rm -rf ~/tmp/awscli
```

**Açıklama:** İndirilen paket ve açılmış dosyalar artık gerekmez; kurulu program `~/.local/aws-cli` altındadır.

#### Adım 3 — Kimlik bilgisi yokken ne olur?

```bash
aws sts get-caller-identity --profile ocp-installer
```

**Açıklama:** `sts get-caller-identity`, AWS'ye "ben kimim?" diye soran, hiçbir izin gerektirmeyen bir çağrıdır. Profil henüz yokken hata almanız beklenir; bu, B bölümünden sonra aynı komutun neyi kanıtladığını görmenizi sağlar.

**Örnek çıktı (doğrulanmadı):**

```text
The config profile (ocp-installer) could not be found
```

AWS hesabınız yoksa lab burada biter; B bölümünü eğitmenin ekranından veya kayıtlı kanıttan izleyin ve **Sonuç Doğrulaması**nın A satırlarını işaretleyin.

### B bölümü — AWS hesabı gerekir

#### Adım 4 — Kök kullanıcıyı kilitleyin (AWS Console)

Kök kullanıcıyla AWS Console'a girin ve şunları yapın (ENV-10 A.1):

1. Sağ üstte hesap adı → **Security credentials**.
2. **Multi-factor authentication (MFA)** → **Assign MFA device**; bir doğrulayıcı uygulaması veya güvenlik anahtarı tanımlayın.
3. Aynı sayfada **Access keys** bölümünde anahtar varsa silin. Kök kullanıcıya **hiç** erişim anahtarı oluşturmayın.
4. (Önerilen) Günlük yönetim için MFA'lı bir IAM yönetici kullanıcısı veya IAM Identity Center yöneticisi açın (ENV-10 A.2). Bundan sonraki Console işlerini o kimlikle yapın.

**Neden:** Kök kullanıcı hesabın her şeyini, faturalandırma ve hesabı kapatma dahil, yapabilir ve izinleri kısıtlanamaz. AWS, kök kullanıcıyı yalnızca ona özgü işler için kullanmayı önerir.

> **Not:** Console menü adları AWS tarafından değiştirilebilir; bu labdaki adlar ENV-10 rehberinden alınmıştır ve gerçek bir hesapta **doğrulanmalı**.

#### Adım 5 — Bütçe uyarısını kurun (AWS Console)

ENV-10 Faz 0.2'yi uygulayın: **Billing and Cost Management** → **Budgets** → **Create budget** → **Use a template (simplified)** → **Monthly cost budget**; ad `ocp-aws-ipi`, tutar onay kaydındaki üst sınır, e-posta alıcısı siz.

> **Uyarı — Bütçe fren değildir:** AWS Budgets harcamayı **durdurmaz**, yalnızca e-posta gönderir. AWS Budgets bilgisi günde en çok üç kez güncellenir; güncellemeler genellikle bir öncekinden 8–12 saat sonra gelir (<https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-managing-costs.html>, 2026-12-08). Bir oturumun maliyeti bütçede ertesi gün görünebilir. Sizi koruyan, aynı gün imhadır (LAB-17-08).

> **Not:** IAM yöneticisi Budgets sayfasında erişim hatası alırsa, kök kullanıcının hesap ayarlarında IAM kullanıcılarının faturalandırma bilgisine erişimini etkinleştirmesi gerekebilir (menü adı **doğrulanmalı**; ENV-10 A.2 notu).

#### Adım 6 — Kurulum kullanıcısı `ocp-installer` (AWS Console)

OpenShift belgesi (`installation-aws-iam-user.adoc`) kurulum için **ikincil bir IAM yönetici kullanıcısı** ister: `AdministratorAccess` ilkesi bağlı, programatik erişimli. Console'da (yönetici kimliğinizle):

1. **IAM** → **Users** → **Create user** → ad `ocp-installer`. **Console erişimi vermeyin.**
2. **Attach policies directly** → `AdministratorAccess`.
3. (İsteğe bağlı) Etiket: `course` = `openshift-m17`.
4. Kullanıcı sayfasında **Security credentials** → **Create access key** → kullanım amacı **Command Line Interface (CLI)**.
5. Erişim anahtarı kimliği ve gizli anahtar **yalnızca bir kez** gösterilir. Gizli anahtarı hiçbir yere yapıştırmadan doğrudan Adım 7'deki `aws configure` istemine girin.

**Neden `AdministratorAccess` ve neden uzun ömürlü anahtar?** Varsayılan kimlik bilgisi kipinde (mint) Cloud Credential Operator, bu yönetici kimliğinden her cluster bileşeni için **ayrı ve dar yetkili** kimlik üretir; bunu yapabilmesi için yöneticinin IAM üzerinde yetkisi olmalıdır. Belge ayrıca **MFA ile üretilmiş geçici oturum anahtarının kullanılamayacağını** söyler: cluster, verdiğiniz kimliği yaşamı boyunca kullanmaya devam eder ve geçici anahtar süresi dolunca çalışmaz.

> **Not — AWS'nin genel önerisiyle gerilim:** AWS mümkün olduğunda uzun ömürlü anahtar yerine geçici kimlik bilgisi önerir. Kurs riski şöyle azaltır: anahtar yalnızca bu kullanıcıda olur; kullanıcının Console parolası yoktur; anahtar her imhadan sonra **devre dışı** bırakılır (LAB-17-08). Uzun ömürlü anahtarın cluster'a hiç girmediği yol `credentialsMode: Manual` + STS'dir (README 5.9, LAB-17-10).

**Aynı işin CLI karşılığı (yalnızca okuyun):** Yönetici profiliniz CLI'de tanımlıysa kullanıcı ve ilke şu komutlarla da oluşturulabilir. Kurs anahtar oluşturmayı Console'da yapar; böylece gizli anahtar terminal geçmişine veya bir dosyaya düşmez.

```bash
aws iam create-user --user-name ocp-installer --tags Key=course,Value=openshift-m17 --profile <yonetici-profiliniz>
aws iam attach-user-policy --user-name ocp-installer \
  --policy-arn arn:aws:iam::aws:policy/AdministratorAccess --profile <yonetici-profiliniz>
```

**Açıklama:**

- `aws iam create-user --user-name …`: IAM kullanıcısını oluşturur; `--tags` etiket ekler. Parola vermediğiniz için Console erişimi olmaz.
- `aws iam attach-user-policy --policy-arn arn:aws:iam::aws:policy/AdministratorAccess`: AWS'nin yönettiği yönetici ilkesini bağlar.
- `<yonetici-profiliniz>`: Günlük yönetici kimliğinizin CLI profili; bu lab onu oluşturmayı anlatmaz.

#### Adım 7 — İş istasyonunda profil

```bash
aws configure --profile ocp-installer
chmod 700 ~/.aws
chmod 600 ~/.aws/credentials ~/.aws/config
```

**Açıklama:**

- `aws configure --profile ocp-installer`: Sırayla dört şey sorar: erişim anahtarı kimliği, gizli anahtar, varsayılan bölge (şimdilik ör. `eu-central-1`; LAB-17-04'te kesinleşir) ve çıktı biçimi (`json`). Anahtarlar `~/.aws/credentials`, bölge ve biçim `~/.aws/config` dosyasına yazılır.
- `chmod`: Dizini ve dosyaları yalnızca sizin okuyabileceğiniz hale getirir.

> **Uyarı:** Gizli anahtarı komut satırında bir argüman olarak (`--aws-secret-access-key …` gibi) veya `echo` ile yazmayın; kabuk geçmişine düşer. `aws configure` istemi yazdığınızı ekranda göstermez. Console'dan `.csv` indirdiyseniz bu adımdan sonra silin.

`openshift-install` de `AWS_PROFILE` ortam değişkeninde adı verilen profili kullanır (installer kaynak kodu `pkg/asset/installconfig/aws/session.go`, <https://github.com/openshift/installer/blob/release-5.0/pkg/asset/installconfig/aws/session.go>).

#### Adım 8 — Oturum değişkenleri

ENV-10 A.6'daki ortam dosyasını oluşturun; M17'nin bütün AWS labları bu dosyayı kullanır.

```bash
cat > ~/ocp-install/aws-session.env <<'EOF'
# AWS IPI session settings - keep this file OUTSIDE any git repository.
export AWS_PROFILE=ocp-installer
export AWS_REGION=eu-central-1
export OCP_VERSION=5.0.3
export BASE_DOMAIN=aws.example.com
export CLUSTER_NAME=ocp
export OWNER_TAG=owner
export EXPIRY_DATE=YYYY-MM-DD
export INSTALL_DIR="$HOME/ocp-install/aws"
export REPO_DIR="$HOME/openshift"
export PATH="$HOME/ocp-tools/$OCP_VERSION:$PATH"
EOF
chmod 600 ~/ocp-install/aws-session.env
```

**Açıklama:**

- Değerler yer tutucudur; dosyayı açıp (`nano ~/ocp-install/aws-session.env`) kendinize göre düzeltin. `BASE_DOMAIN` LAB-17-03'te, `AWS_REGION` LAB-17-04'te kesinleşir.
- `OCP_VERSION`: `5.0.3` veya `4.22.24`; bir cluster'ın ömrü boyunca değiştirmeyin.
- `OWNER_TAG`: Kaynaklara yazılacak `owner` etiketi; küçük harf ve tire kullanın (yetim taraması buna dayanır).
- `INSTALL_DIR`: Kurulum dizini, **repo dışında**.
- Her değişkenin ayrıntılı açıklaması: ENV-10 A.6.

#### Adım 9 — Kimliği doğrulayın (salt okunur)

```bash
source ~/ocp-install/aws-session.env
aws configure list
aws sts get-caller-identity --query Arn --output text
aws iam get-account-summary --query 'SummaryMap.[AccountMFAEnabled,AccountAccessKeysPresent]' --output text
aws iam list-attached-user-policies --user-name ocp-installer --query 'AttachedPolicies[].PolicyName' --output text
aws iam list-access-keys --user-name ocp-installer --query 'AccessKeyMetadata[].[Status,CreateDate]' --output text
```

**Açıklama:**

- `source …`: Değişkenleri bu terminale yükler; `AWS_PROFILE` artık `ocp-installer`.
- `aws configure list`: Hangi profilin, hangi bölgenin kullanıldığını ve değerlerin nereden geldiğini gösterir. Anahtarın yalnızca son karakterleri görünür.
- `aws sts get-caller-identity --query Arn`: Şu an hangi kimlikle çalıştığınız. Sonu `:user/ocp-installer` olmalı; `:root` ise yanlış profildesiniz.
- `aws iam get-account-summary --query 'SummaryMap.[…]'`: Kök kullanıcıda MFA varsa `AccountMFAEnabled` = `1`; kök kullanıcının erişim anahtarı yoksa `AccountAccessKeysPresent` = `0`.
- `list-attached-user-policies`: `AdministratorAccess` görünmeli.
- `list-access-keys`: Kullanıcının anahtarlarının durumu (`Active`/`Inactive`) ve oluşturulma tarihi. Anahtar kimliğini bilerek sorgulamıyoruz.

**Örnek çıktı (doğrulanmadı, maskeli):**

```text
      Name                    Value             Type    Location
      ----                    -----             ----    --------
   profile            ocp-installer              env    ['AWS_PROFILE', 'AWS_DEFAULT_PROFILE']
access_key     ****************WXYZ shared-credentials-file
secret_key     ****************abcd shared-credentials-file
    region             eu-central-1              env    ['AWS_REGION', 'AWS_DEFAULT_REGION']
arn:aws:iam::************:user/ocp-installer
1	0
AdministratorAccess
Active	2026-12-08T10:00:00+00:00
```

#### Adım 10 — Ön kontrol betiğinin ilk çalıştırılması

Kursun salt okunur ön kontrol betiği (`scripts/m17/aws-preflight.sh`) yalnızca `get-*`, `list-*` ve `describe-*` AWS çağrılarına izin veren bir korumayla çalışır; hiçbir kaynak oluşturmaz.

```bash
source ~/ocp-install/aws-session.env
"$REPO_DIR/scripts/m17/aws-preflight.sh" --help
"$REPO_DIR/scripts/m17/aws-preflight.sh" --region "$AWS_REGION" --base-domain "$BASE_DOMAIN"
echo "exit code: $?"
```

**Açıklama:**

- `--help`: Seçenekleri ve çıkış kodlarını gösterir (0: başarısız kontrol yok, 1: en az bir kontrol başarısız, 2: kullanım hatası veya eksik araç).
- `--region`, `--base-domain`: Zorunlu iki seçenek. Hesap kimliği varsayılan olarak maskelenir; `--show-account` maskesiz yazar, kanıt kaydederken kullanmayın.
- (İsteğe bağlı) `--check-iam`: Kurulum programının yaptığı eylemlerden küçük bir örnek listeyi `aws iam simulate-principal-policy` ile kimliğinize karşı simüle eder ("8. IAM" bölümü). Simülasyon hiçbir şeyi değiştirmez, ama AWS Organizations SCP'lerini tam yansıtmaz; "allowed" sonucu bir garanti değildir.
- `echo "exit code: $?"`: Betiğin çıkış kodunu yazar.

> **İpucu — Salt okunur denetim kimliği:** Ön kontrol (`aws-preflight.sh`) ve yetim taraması (`aws-orphan-scan.sh`) yazma yetkisi gerektirmez. Bunları `AdministratorAccess` taşıyan `ocp-installer` yerine yalnızca `Get*`/`List*`/`Describe*` izni olan ayrı bir kimlikle çalıştırmak isterseniz kursun hazır ilkesi [`labs/files/lab-17-02/ocp-preflight-readonly-policy.json`](files/lab-17-02/ocp-preflight-readonly-policy.json) dosyasındadır; hangi bölümün hangi betik adımına hizmet ettiği ve hesabınıza nasıl ekleneceği [`labs/files/lab-17-02/README.md`](files/lab-17-02/README.md) içinde anlatılır. Bu ilke **kurulum kimliği için değildir**: `openshift-install` belgeye göre `AdministratorAccess` ister (Adım 6). İlkeyi ve kullanıcıyı oluşturmak hesapta bir yazma işlemidir; bu lab için zorunlu değildir.

**Beklenen:** "1. Tools", "2. Identity" ve "3. Region" bölümleri `PASS`. "5. Route 53" bölümü **`FAIL`** verir, çünkü public hosted zone'u henüz oluşturmadınız (LAB-17-03). Bu bir hata değil, sıradaki labın gerekçesidir. Kota bölümünü LAB-17-04'te ayrıntılı okuyacaksınız.

**Örnek çıktı (doğrulanmadı, kısaltılmış):**

```text
== 2. Identity ==
PASS  credentials work: arn:aws:iam::********1234:user/ocp-installer

== 3. Region eu-central-1 ==
PASS  region eu-central-1 is enabled for this account
INFO  available zones (3): eu-central-1a eu-central-1b eu-central-1c

== 5. Route 53 public hosted zone for aws.example.com ==
FAIL  no hosted zone named aws.example.com. in this account (public: 0, private: 0)

aws-preflight: 11 passed, 1 warnings, 1 failed
exit code: 1
```

## Sonuç Doğrulaması

- [ ] (A) Onay kaydı `~/ocp-install/aws-session-notes.md` içinde, modu `600`.
- [ ] (A) `aws --version` AWS CLI 2.x gösteriyor.
- [ ] (B) Kök kullanıcıda MFA var, erişim anahtarı yok (`1	0`).
- [ ] (B) Budgets sayfasında bütçe var; e-posta alıcısı doğru.
- [ ] (B) `aws sts get-caller-identity` → `…:user/ocp-installer`.
- [ ] (B) `ocp-installer`'a `AdministratorAccess` bağlı; Console parolası yok; tek bir `Active` anahtar.
- [ ] (B) `~/.aws/credentials` ve `~/ocp-install/aws-session.env` modu `600`, ikisi de repo dışında.
- [ ] (B) Ön kontrol betiğinde yalnızca DNS `FAIL` veriyor.

```bash
stat -c '%a %n' ~/.aws/credentials ~/.aws/config ~/ocp-install/aws-session.env ~/ocp-install/aws-session-notes.md
git -C ~/openshift status --short | grep -E 'aws|credentials|session' || echo "nothing secret in the repo working tree"
```

**Açıklama:** İlk komut dosya izinlerini, ikincisi repo çalışma ağacında yanlışlıkla gizli bir dosya olup olmadığını gösterir.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `Unable to locate credentials` | `AWS_PROFILE` yüklenmedi veya profil adı yanlış | `source ~/ocp-install/aws-session.env`; `aws configure list` |
| `get-caller-identity` sonu `:root` | Kök kullanıcı anahtarıyla çalışıyorsunuz | Kök anahtarını silin; `ocp-installer` profilini kullanın |
| `An error occurred (InvalidClientTokenId)` | Anahtar yanlış yazıldı, silindi veya `Inactive` | Console'da anahtarın durumunu kontrol edin; gerekirse yeni anahtar oluşturup eskisini silin |
| `ExpiredToken` veya `aws_session_token` satırı | MFA ile geçici oturum anahtarı kullanılmış | Kurulum geçici anahtarla yapılamaz; uzun ömürlü anahtarlı profili kullanın |
| `AccessDenied` (IAM sorgularında) | `AdministratorAccess` bağlanmamış veya kurum SCP'si engelliyor | `list-attached-user-policies`; kurum hesabında bulut ekibine sorun |
| `aws: command not found` | `~/.local/bin` `PATH`'te değil | Yeni oturum veya `export PATH="$HOME/.local/bin:$PATH"` |
| Budgets sayfası erişim hatası | IAM kullanıcılarının faturalandırma erişimi kapalı | Kök kullanıcı hesap ayarlarından etkinleştirir (menü adı doğrulanmalı) |
| Ön kontrol `exit code: 2` | Zorunlu seçenek eksik veya `aws` bulunamadı | `--help`; `--region` ve `--base-domain` birlikte verilmeli |

## Temizlik

Bu labda oluşturulanlar sonraki M17 lablarında **kullanılacak**; hemen silinmez. Yapılacak temizlik:

```bash
ls ~/tmp/awscli 2>/dev/null || echo "installer files already removed"
history | grep -ciE 'secret|aws_secret|AKIA'
```

**Açıklama:** İlk komut indirilen kurulum dosyalarının silindiğini, ikincisi kabuk geçmişinde anahtar izi olup olmadığını kontrol eder (`AKIA` IAM erişim anahtarı kimliklerinin önekidir). `grep -c` eşleşen satırları ekrana basmaz, yalnızca **sayısını** yazar; böylece kontrol, aradığı sırrı ekrana (ve ekran paylaşımına) taşımaz. Beklenen: `0`.

> **Uyarı — Sayı 0 değilse:** Geçmişte anahtar izi var demektir. Satır numaralarını sırrı göstermeden bulun (`history | grep -niE 'secret|aws_secret|AKIA' | cut -c1-8`), her satırı en büyük numaradan başlayarak `history -d <numara>` ile silin (silme sonraki satırların numarasını kaydırır), ardından `history -w` ile geçmiş dosyasını yeniden yazın. Gizli anahtar bir yerde göründüyse sızmış sayın: Console'da yeni anahtar oluşturup eskisini silin (anahtar döndürme, rotate).

**Bugün kurulum yapmayacaksanız** (önerilen; kurulum LAB-17-06'dadır), anahtarı devre dışı bırakın. Anahtar kimliğini ekrana basmadan değişkene alır:

```bash
source ~/ocp-install/aws-session.env
KEY_ID=$(aws iam list-access-keys --user-name ocp-installer --query 'AccessKeyMetadata[0].AccessKeyId' --output text)
aws iam update-access-key --user-name ocp-installer --access-key-id "$KEY_ID" --status Inactive
unset KEY_ID
```

**Açıklama:**

- `list-access-keys … AccessKeyMetadata[0].AccessKeyId`: Kullanıcının (tek) anahtarının kimliğini değişkene alır.
- `update-access-key --status Inactive`: Anahtarı silmeden kullanılamaz hale getirir. Bu, **kendi** profilinizin anahtarıdır: komut çalıştıktan sonra bu profil artık hiçbir AWS çağrısı yapamaz. Bu yüzden oturumun **son** komutudur.
- Yeniden etkinleştirmek için yönetici kimliğinizle Console'da kullanıcının **Security credentials** sayfasından anahtarı **Activate** edin.

**Kursu tamamen bırakıyorsanız** (LAB-17-08 sonunda): anahtarı silin, `ocp-installer` kullanıcısını silin, `~/.aws/credentials` dosyasından profili kaldırın, bütçeyi isterseniz tutun (ücretsiz) veya silin.

## Challenge

1. **Yetkiyi kanıtlayın:** `aws iam simulate-principal-policy` ile `ocp-installer`'ın şu eylemlere izni olup olmadığını sorgulayın: `ec2:RunInstances`, `route53:ChangeResourceRecordSets`, `iam:CreateUser`, `tag:GetResources`. Sonucu tablo olarak yazın ve `iam:CreateUser` izninin mint kipi için neden gerekli olduğunu açıklayın.
2. **Düşünce sorusu:** Belge, kurulum kullanıcısının `us-east-1` bölgesinde `tag:GetResources` iznine ihtiyaç duyduğunu (cluster'ı imha edebilmek için) söyler. Bir kurum SCP ile bütün bölgeleri `eu-central-1` dışında kapatırsa imhada ne olabilir? Bunu kurum bulut ekibine nasıl anlatırsınız?

**İpucu:** `--policy-source-arn` için `aws sts get-caller-identity --query Arn --output text` çıktısını kullanın; sonuçları `--query 'EvaluationResults[].[EvalActionName,EvalDecision]' --output table` ile okuyun.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Sınıf düzeni:** Varsayılan düzende yalnızca eğitmenin AWS hesabı vardır. Eğitmen B bölümünü yansıtarak yapar; **gizli anahtar ekranda görünmeden önce ekran paylaşımını durdurun** (Adım 6.5 ve Adım 7). Öğrencilere hiçbir koşulda eğitmen hesabında IAM kullanıcısı veya anahtar verilmez.
- **Süre:** A bölümü öğrencilerin kendi makinelerinde paralel yapılır (~15 dk). B bölümü demo olarak ~20 dk.
- **Vurgulanacak noktalar:** (1) Kök kullanıcı ≠ yönetici; kök kullanıcının anahtarı olmaz. (2) `AdministratorAccess` + uzun ömürlü anahtar OpenShift'in **belgelenmiş** gereksinimidir, tembellik değildir; nedeni mint kipidir. (3) Geçici MFA oturumu ile kurulum yapılamaz. (4) Bütçe uyarı verir, durdurmaz.
- **Sınıfa sorular:** "Anahtar sızarsa ilk beş dakikada ne yaparsınız?" (Anahtarı `Inactive` yap, CloudTrail'e bak, yeni anahtar üret.) "Kurulum kimliği neden Console parolası taşımıyor?"
- **Takılma noktaları:** Yanlış profil (`:root` görmek), `PATH`, kurum hesaplarında SCP kaynaklı `AccessDenied`, Budgets erişimi.
- **Kanıt:** Kanıt kaydedilecekse yalnızca maskeli `get-caller-identity` ve ön kontrol çıktısı; anahtar kimliği bile yazılmaz.
- Ayrıntılı zaman planı ve demo senaryosu: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (çalıştırılmadı; kursun AWS hesabı yok, bütçe 0) |
| Ürün sürümleri | Hedef: OpenShift 5.0.3 / 4.22.24; AWS CLI v2 (sürüm gözlenecek) |
| Kanıt | — (`evidence/LAB-17-02/` henüz yok) |
| Statik kontrol | IAM gereksinimleri `openshift-docs` `enterprise-4.22` ve `enterprise-5.0` dallarında `installation-aws-iam-user.adoc` ile karşılaştırıldı (iki dalda aynı), 2026-12-08 |
| Açık engeller | AWS hesabı ve onaylı bütçe yok. Doğrulanmalı: AWS CLI'nin RHEL 10'da çalışması; Console menü adları; IAM kullanıcılarının faturalandırma erişimi ayarı; `aws configure list` çıktı biçimi |

## Kaynaklar

- OpenShift (`openshift-docs`, `enterprise-5.0` ve `enterprise-4.22`): `modules/installation-aws-iam-user.adoc`, `modules/installation-aws-permissions.adoc`, `modules/installation-aws-iam-policies-about.adoc`, `modules/installation-launching-installer.adoc`, `modules/cco-mode-about.adoc`, `modules/mint-mode-credentials-management.adoc` — <https://github.com/openshift/openshift-docs/tree/enterprise-5.0/modules> — 2026-12-08
- Kursun ortam rehberi: [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../../environments/ENV-10-aws-bare-metal/aws-ipi.md) Faz 0, Faz A, Faz I.7
- AWS IAM kök kullanıcı önerileri: <https://docs.aws.amazon.com/IAM/latest/UserGuide/root-user-best-practices.html>
- AWS CLI kurulumu: <https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html>
- AWS Budgets: <https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-managing-costs.html>
- AWS IAM politika simülasyonu: <https://docs.aws.amazon.com/cli/latest/reference/iam/simulate-principal-policy.html>
- Ön kontrol betiği: [`scripts/m17/aws-preflight.sh`](../../../scripts/m17/aws-preflight.sh)
