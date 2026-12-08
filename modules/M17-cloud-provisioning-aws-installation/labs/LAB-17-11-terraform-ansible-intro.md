# LAB-17-11 — Terraform ve Ansible'a Giriş: `plan` Okuma, Envanter, `--check`; `apply` Yok

Bu labda iki otomasyon aracını, hiçbir bulut kaynağı oluşturmadan tanırsınız. Terraform'da yaz → `init` → `validate` → `plan` döngüsünü önce yalnızca yerel bir dosya üzerinde, sonra LAB-17-02/03'te elle oluşturduğunuz türden AWS kaynaklarını (Route 53 public zone, bütçe uyarısı) tarif eden bir örnek üzerinde çalıştırır ve **plan çıktısını okumayı** öğrenirsiniz. Ansible'da bir envanter yazar, LAB-17-05'teki `install-config.yaml`'ı bir şablondan üreten bir playbook'u **`--check --diff`** kipinde, yani hiçbir şeyi değiştirmeden çalıştırırsınız. Labın ana fikri şudur: installer'ın kendi oluşturduğu kaynaklar Terraform ile **çoğaltılmaz**; otomasyon, cluster'ın **etrafındaki** işler içindir. Tam otomasyon M27'nin konusudur.

| | |
|---|---|
| **Modül** | M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~40 dk (araç indirme hariç) |
| **Uyumlu ortamlar** | Herhangi bir x86_64 Linux iş istasyonu; kursta `crc-host` (GCP VM, RHEL 10.3). Bölüm 3'teki isteğe bağlı `plan` için `ENV-10 (AWS IPI)` hazırlığı yapılmış bir AWS profili |
| **Gerekli yetki** | Normal kullanıcı. Ansible paket kurulumu için `sudo`. Cluster yetkisi gerekmez. İsteğe bağlı AWS `plan`'ı yalnızca okuma çağrısı yapar |
| **Öğrenci başına ortam** | Kendi Linux makinesi veya kendi `crc-host` VM'i; ~1 GB boş disk (Terraform AWS sağlayıcısı büyüktür), internet erişimi |
| **Doğrulama durumu** | `DOCUMENTED` |

> **Uyarı — `apply` yok:** Bu labda `terraform apply`, `terraform destroy` ve `--check` olmadan `ansible-playbook` **çalıştırılmaz**. Bölüm 3'teki Terraform örneği gerçekten uygulanırsa **ücretli** bir Route 53 hosted zone'u ve bir AWS Budgets bütçesi oluşturur. Kursun kuralı: `terraform apply/destroy` yalnızca sahibin açık onayıyla ve onaylı bir bütçeyle yapılır.

> **Uyarı — Yazılım kurulumu:** Bölüm 1 bir program indirir (Terraform) ve bir paket kurar (Ansible). Kendi makinenizde veya `crc-host`'ta kurulum yapmadan önce sahibin/kendi onayınızı alın.

## İçindekiler

- [Amaç](#amaç)
- [Seviye & Süre](#seviye--süre)
- [Ön Koşullar](#ön-koşullar)
- [Uyumlu Ortamlar](#uyumlu-ortamlar)
- [Senaryo](#senaryo)
- [Adımlar](#adımlar)
- [Sonuç Doğrulaması](#sonuç-doğrulaması)
- [Sık Karşılaşılan Hatalar](#sık-karşılaşılan-hatalar)
- [Temizlik](#temizlik)
- [Challenge](#challenge)
- [Eğitmen Notu](#eğitmen-notu)
- [Doğrulama Durumu](#doğrulama-durumu)
- [Kaynaklar](#kaynaklar)

## Amaç

Bu lab sonunda:

- Terraform'un yapılandırma (`.tf`), sağlayıcı (provider), durum (state) ve plan kavramlarını **açıklayabileceksiniz**.
- `terraform init`, `fmt`, `validate`, `plan -out`, `show` komutlarını **çalıştırabilecek** ve plan çıktısındaki işaretleri (`+`, `~`, `-/+`, `-`) **yorumlayabileceksiniz**.
- Elle oluşturulmuş bir kaynağın Terraform'a neden "yeni" göründüğünü ve bunun tehlikesini **açıklayabileceksiniz**.
- Bir Ansible envanteri ve playbook'u **yazabilecek**, `--syntax-check` ve `--check --diff` ile değişikliği uygulamadan **önizleyebileceksiniz**.
- Installer, Terraform, Ansible ve cluster içi Operator'ların sorumluluk sınırlarını bir tabloda **ayırt edebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Bölüm 1 (araçlar) ~5 dk + indirme · Bölüm 2 (yerel Terraform) ~10 dk · Bölüm 3 (AWS örneği okuma) ~10 dk · Bölüm 4 (Ansible) ~12 dk · Bölüm 5 (sorumluluk tablosu) ~3 dk
- **Uzun bekleme:** `terraform init` AWS sağlayıcısını indirirken (boyutu bu labda ölçülmedi; yüzlerce MB olabilir).

## Ön Koşullar

- [ ] LAB-17-02 ve LAB-17-03'ü yaptınız veya okudunuz: Route 53 public zone'u ve bütçe uyarısını **elle** oluşturmanın adımlarını biliyorsunuz ("önce elle, sonra otomasyon").
- [ ] LAB-17-05'teki `install-config.yaml` alanlarını biliyorsunuz.
- [ ] Temel Linux ve YAML bilgisi (M01).
- [ ] Ön kontrol:

```bash
uname -m
df -h ~
command -v curl unzip sha256sum python3
```

**Açıklama:**

- `uname -m`: `x86_64` olmalı; aşağıdaki indirme adresi bu mimari içindir.
- `df -h ~`: Ev dizininde en az ~1 GB boş yer olmalı.
- `command -v …`: Dört aracın yolunu yazar. `unzip` eksikse `sudo dnf -y install unzip` (onayla).

## Uyumlu Ortamlar

| Ortam | Durum | Not |
|---|---|---|
| `crc-host` (RHEL 10.3) veya başka bir x86_64 Linux | **Uyumlu** | Bölüm 1–5 |
| `ENV-10 (AWS IPI)` profili olan iş istasyonu | Uyumlu | Bölüm 3'teki isteğe bağlı `plan` (salt okunur) |
| macOS | Kısmen | Terraform ve Ansible çalışır ama komutlardaki indirme adresi ve paket yöneticisi farklıdır; kursun hedefi Linux |
| `ENV-00`, `ENV-01` | Gerekmez | Cluster kullanılmaz |

## Senaryo

LAB-17-02 ve LAB-17-03'te AWS hesabını, bütçe uyarısını ve Route 53 zone'unu elle hazırladınız; LAB-17-05'te `install-config.yaml`'ı elle doldurdunuz. Ekip lideriniz bunu her sınıf için tekrarlamak istemiyor: "Hesap hazırlığını Terraform'la, kurulum dosyasının üretimini Ansible'la yapalım; ama installer'ın işine karışmayalım." Bugün araçları tanıyacak, değişiklikleri **önizleme** alışkanlığını kazanacak ve neyin otomasyona, neyin installer'a ait olduğunu netleştireceksiniz. Uygulama (apply) M27'de, onaylı bir ortamda yapılacak.

## Adımlar

### Bölüm 0 — İki araç, iki görev (okuyun)

| | Terraform | Ansible |
|---|---|---|
| Ne yapar | **İstenen durumu** (desired state) bildirimsel (declarative) dosyalarla tarif eder; gerçek durumla karşılaştırıp farkı **plan** olarak gösterir, onaylanınca uygular | **Görev listesi** (playbook) çalıştırır; her görev idempotent bir modüldür (tekrar çalışınca gereksiz değişiklik yapmaz) |
| Neyi hatırlar | **Durum dosyası** (state): oluşturduğu her kaynağın kaydı. Durum dosyası olmadan Terraform bir kaynağı "kendisinin" sayamaz | Kalıcı durum tutmaz; her çalıştırmada hedefe bakar |
| Önizleme | `terraform plan` | `ansible-playbook --check --diff` |
| Kursta tipik kullanım | Cluster'ın **etrafındaki** bulut kaynakları: public zone, bütçe, IAM kullanıcısı, (private cluster için) mevcut VPC | Dosya üretimi (`install-config.yaml`), installer'ı çalıştırma, kurulum sonrası yapılandırma (M27) |

**Altın kural:** `openshift-install`'ın oluşturduğu kaynakları (VPC, subnet, NAT, makineler, yük dengeleyiciler, cluster DNS kayıtları) Terraform ile **tanımlamayın ve yönetmeyin**. Bu kaynakların sahibi installer ve cluster içindeki Operator'lardır; imhaları `destroy cluster` iledir. Aynı kaynağı iki araç yönetirse biri diğerinin değişikliğini "sapma" (drift) sayıp geri alır ya da imhada birbirinin kaynağını siler.

> **Not:** OpenShift 4.22 ve 5.0 installer'ı AWS altyapısını kendi içinde Terraform ile değil, Cluster API'nin AWS sağlayıcısıyla (CAPA) oluşturur; installer kaynak kodunun bu sürümlerinde Terraform paketi yoktur (`openshift/installer`, `pkg/infrastructure/aws/clusterapi`). Bu yüzden AWS kaynaklarında `sigs.k8s.io/cluster-api-provider-aws/cluster/<infraID>` etiketini görürsünüz (LAB-17-08 tarama betiği bu etiketi de arar). Yani "installer Terraform kullanıyor, ben de aynı state'e bağlanırım" diye bir yol yoktur.

### Bölüm 1 — Araçları hazırlayın

**1.1 Terraform (kullanıcı dizinine, `sudo` gerekmez)**

```bash
TF_VERSION=1.17.3
mkdir -p ~/m17/tools/terraform-$TF_VERSION && cd ~/m17/tools/terraform-$TF_VERSION
curl -fLO "https://releases.hashicorp.com/terraform/${TF_VERSION}/terraform_${TF_VERSION}_linux_amd64.zip"
curl -fLO "https://releases.hashicorp.com/terraform/${TF_VERSION}/terraform_${TF_VERSION}_SHA256SUMS"
sha256sum --ignore-missing -c "terraform_${TF_VERSION}_SHA256SUMS"
unzip -o "terraform_${TF_VERSION}_linux_amd64.zip" terraform
export PATH="$HOME/m17/tools/terraform-$TF_VERSION:$PATH"
terraform version
```

**Açıklama:**

- `TF_VERSION=1.17.3`: 2026-12-08 tarihinde HashiCorp sürüm API'sinin bildirdiği son sürüm. Daha yeni bir sürüm çıktıysa değeri değiştirebilirsiniz; lab sürüme özel bir özellik kullanmaz.
- `curl -fLO`: Dosyayı aynı adla indirir; `-f` HTTP hatasında durur, `-L` yönlendirmeleri izler.
- `SHA256SUMS` + `sha256sum --ignore-missing -c`: İndirilen arşivin bütünlüğünü doğrular. `OK` görmeden devam etmeyin. (Kurumsal ortamda imza dosyası `SHA256SUMS.sig` da HashiCorp'un GPG anahtarıyla doğrulanır; bu lab bu adımı atlar.)
- `unzip -o … terraform`: Arşivden yalnızca `terraform` programını çıkarır.
- `export PATH=…`: Programı yalnızca bu terminalde bulunur kılar. Yeni terminalde bu satırı tekrarlayın.

> **İpucu:** HashiCorp'un RHEL için bir paket deposu da vardır (`https://rpm.releases.hashicorp.com/RHEL/hashicorp.repo`; depo dizininde RHEL 10 yolu 2026-12-08'de mevcuttu). Kalıcı kurulum için onu tercih edebilirsiniz; bu lab sistem genelinde kurulum yapmamak için arşivi kullanır.

**1.2 Ansible**

```bash
dnf info ansible-core 2>/dev/null | grep -E '^(Name|Version|Repository)'
sudo dnf -y install ansible-core
ansible --version | head -n 3
```

**Açıklama:**

- `dnf info ansible-core`: Paketin işletim sisteminizin depolarında olup olmadığını ve sürümünü gösterir. RHEL 10'da paketin AppStream deposundan gelmesi beklenir (**doğrulanmalı**; çıktıyı `field-notes.md`'ye yazın).
- `sudo dnf -y install ansible-core`: Ansible'ın çekirdek paketini kurar (yalnızca `ansible.builtin` modülleri). Kurulum onayınızı verin.
- `ansible --version`: Sürümü ve kullandığı Python'u gösterir.

> **Not:** `pip install ansible-core` de bir yoldur, ancak PyPI'daki güncel `ansible-core` sürümü (2.22) denetleyici (controller) için Python 3.13 veya üstünü ister; RHEL'in sistem Python'u daha eski olabilir. Kursta işletim sisteminin paketi tercih edilir.

### Bölüm 2 — Terraform döngüsü: yalnızca yerel bir dosya

Bulut olmadan Terraform'un temel döngüsünü görmek için `hashicorp/local` sağlayıcısını kullanırsınız; tek yaptığı yerel bir dosya yazmaktır.

Yapılandırma dosyası repoda hazırdır: [`labs/files/lab-17-11/tf-local/main.tf`](files/lab-17-11/tf-local/main.tf). Terraform `init` ve `plan` çalıştığı dizine dosya yazdığı için önce repo dışına kopyalayın:

```bash
FILES=~/openshift/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-11
mkdir -p ~/m17/lab-17-11 && cp -r "$FILES/tf-local" ~/m17/lab-17-11/ && cd ~/m17/lab-17-11/tf-local
cat main.tf
terraform init
terraform fmt -check
terraform validate
terraform plan -out=tfplan
terraform show tfplan
ls -la
```

**Açıklama:**

- `cp -r "$FILES/tf-local" …`: Kursun hazır yapılandırmasını lab dizinine kopyalar; repo çalışma ağacı temiz kalır. `cat main.tf`: Dosyayı ekranda okursunuz; aşağıdaki maddeler bu dosyanın bloklarını açıklar.
- `terraform { required_providers … }`: Hangi sağlayıcının hangi sürüm aralığıyla kullanılacağı. `~> 2.9`, "2.9 veya üstü ama 3.0'dan küçük" demektir (2026-12-08'de son sürüm 2.9.1).
- `variable "cluster_name"`: Dışarıdan değiştirilebilir bir girdi. `-var cluster_name=…` ile verilebilir.
- `resource "local_file" "session_note"`: Tür (`local_file`) + yerel ad (`session_note`). Terraform bu kaynağı `local_file.session_note` adıyla izler.
- `terraform init`: Sağlayıcıyı indirir (`.terraform/` dizini) ve sürümleri `.terraform.lock.hcl` dosyasına kilitler. Durum (state) oluşturmaz.
- `terraform fmt -check`: Biçimi kontrol eder; yalnızca değişmesi gereken dosya adlarını yazar. Çıktı boşsa biçim doğrudur.
- `terraform validate`: Sözdizimini ve iç tutarlılığı denetler; hiçbir dış sisteme bağlanmaz.
- `terraform plan -out=tfplan`: Mevcut durumla (henüz yok) istenen durumu karşılaştırır ve yapılacakları `tfplan` dosyasına kaydeder. **Hiçbir şey oluşturmaz.**
- `terraform show tfplan`: Kayıtlı planı okunur biçimde gösterir. Kaydedilmiş bir planın amacı, ileride **tam olarak bu planın** uygulanmasını garanti etmektir (bugün uygulamıyoruz).
- `ls -la`: `out/` dizini **yoktur**; çünkü plan dosya yazmaz. `terraform.tfstate` da yoktur; çünkü henüz hiçbir şey uygulanmadı.

**Örnek çıktı (`plan`, kısaltılmış):**

```text
Terraform used the selected providers to generate the following execution plan. Resource actions are indicated with the following symbols:
  + create

Terraform will perform the following actions:

  # local_file.session_note will be created
  + resource "local_file" "session_note" {
      + content              = <<-EOT
            Cluster ocp: destroy at the end of the session.
        EOT
      + file_permission      = "0600"
      + filename             = "./out/session-note.txt"
      + id                   = (known after apply)
      ...
    }

Plan: 1 to add, 0 to change, 0 to destroy.

Changes to Outputs:
  + note_path = "./out/session-note.txt"

Saved the plan to: tfplan
```

**Plan işaretlerini okuyun:**

| İşaret | Anlamı | Bulutta neden önemli |
|---|---|---|
| `+` create | Yeni kaynak oluşturulacak | Yeni ücretli kaynak olabilir |
| `~` update in-place | Kaynak yerinde değiştirilecek | Genellikle güvenli; yine de okuyun |
| `-/+` destroy and then create replacement | Kaynak **silinip yeniden** oluşturulacak | Veri kaybı veya yeni kimlik (ör. yeni ad sunucuları) |
| `-` destroy | Kaynak silinecek | Geri alınamaz |
| `(known after apply)` | Değer ancak oluşturulunca belli olur | Ör. bir zone'un kimliği |

Şimdi bir değişkeni değiştirip planın nasıl değiştiğini görün:

```bash
terraform plan -var cluster_name=ocp-demo
```

**Açıklama:** Durum dosyası olmadığı için plan yine `+ create` der; yalnızca içerik değişir. Bu, Bölüm 3'teki tehlikenin anahtarıdır: **Terraform yalnızca kendi durum dosyasındakini "var" sayar.**

### Bölüm 3 — Bir AWS örneğini okuyun (ve isteğe bağlı olarak planlayın)

Bu örnek, LAB-17-02/03'te elle yaptığınız iki işi tarif eder: kursun public zone'u ve bir bütçe uyarısı. Cluster'a ait hiçbir kaynak **yoktur** (altın kural).

Yapılandırma: [`labs/files/lab-17-11/tf-aws/main.tf`](files/lab-17-11/tf-aws/main.tf). Kısa bir kesit (dosyanın tamamını `cat` ile okuyun):

```hcl
resource "aws_route53_zone" "base" {
  name    = var.base_domain
  comment = "Public zone for OpenShift M17 labs"
}
```

```bash
FILES=~/openshift/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-11
mkdir -p ~/m17/lab-17-11 && cp -r "$FILES/tf-aws" ~/m17/lab-17-11/ && cd ~/m17/lab-17-11/tf-aws
cat main.tf
terraform init
terraform validate
```

**Açıklama:**

- `variable … { validation { … } }`: Her girdinin biçimi denetlenir (bölge kodu, küçük harfli `owner`, alan adı, pozitif tutar, e-posta); hatalı değer `plan` sırasında reddedilir.

- `provider "aws" { default_tags … }`: Bu yapılandırmanın oluşturacağı her kaynağa `course` ve `owner` etiketlerini ekler; kursun `install-config` dosyalarındaki `userTags` ile aynı fikir.
- `variable "budget_limit"`: Varsayılan değer **verilmedi**; tutar sahibin onayından gelir ve plan sırasında sizden istenir. Repoya gerçek tutar, e-posta veya alan adı yazılmaz.
- `aws_route53_zone.base`: LAB-17-03'te konsoldan/CLI'dan yaptığınız public zone.
- `aws_budgets_budget.course`: LAB-17-02'deki bütçe uyarısı (tahmini harcama %80'i aşınca e-posta).
- `output "name_servers"`: Zone oluşsaydı NS delegasyonu için gereken ad sunucularını yazardı (LAB-17-03'teki elle adımın karşılığı).
- `terraform init`: AWS sağlayıcısını indirir (büyük olabilir). `terraform validate`: AWS'ye **bağlanmadan** sözdizimini denetler. `Success! The configuration is valid.` beklenir.

> **Not:** Sağlayıcı kaynak adları ve alanları (`aws_route53_zone`, `aws_budgets_budget` ve `notification` bloğu) HashiCorp AWS sağlayıcısının belgesine göre yazıldı; `terraform validate` ile sahibin provasında **doğrulanmalı**.

**3.1 — (İsteğe bağlı, yalnızca `ENV-10 (AWS IPI)` profili olanlar) `plan`**

```bash
source ~/ocp-install/aws-session.env
terraform plan \
  -var "region=$AWS_REGION" \
  -var "owner=$OWNER_TAG" \
  -var "base_domain=$BASE_DOMAIN" \
  -var "budget_limit=<ONAYLI_TUTAR>" \
  -var "alert_email=<E_POSTA>"
```

**Açıklama:**

- `-var "ad=değer"`: Değişkenleri komut satırından verir. `<ONAYLI_TUTAR>` ve `<E_POSTA>` yerine kendi değerlerinizi yazın; ekran paylaşımında e-postayı göstermeyin.
- `plan`, sağlayıcının kimliğinizi doğrulaması için AWS'ye **okuma** çağrıları yapar; kaynak oluşturmaz. `-out` vermedik: bu planı uygulamayacağız.

Plan çıktısında iki `+ create` göreceksiniz. **Şimdi durun ve şu soruyu yanıtlayın:** LAB-17-03'te bu zone'u **zaten elle oluşturduysanız**, `apply` ne yapardı?

> **Uyarı — İkinci bir zone:** Terraform'un durum dosyasında bu zone yoktur; bu yüzden onu "yeni" sayar ve `apply` **aynı adla ikinci bir public zone** oluşturur. İkinci zone farklı ad sunucuları alır; hangisinin yetkili olduğu karışır ve installer'ın zone araması (LAB-17-09 Kart 2) yanlış zone'a gidebilir. Elle oluşturulmuş bir kaynağı Terraform'a devretmenin doğru yolu **içe aktarmadır** (import; Challenge 2). Bu, "önce elle, sonra otomasyon" geçişinin en sık hatasıdır.

### Bölüm 4 — Ansible: envanter, şablon ve `--check --diff`

Senaryo: LAB-17-05'te `install-config.yaml`'ı kopyalayıp `sed` ile doldurdunuz. Aynı işi bir şablonla yapan bir playbook yazacak, ama **uygulamadan** önizleyeceksiniz.

Dosyalar: [`labs/files/lab-17-11/ansible/`](files/lab-17-11/ansible/) — `inventory.ini`, `templates/install-config.yaml.j2`, `site.yml`. Playbook'un görev listesinden kısa bir kesit:

```yaml
    - name: Render install-config.yaml from the template
      ansible.builtin.template:
        src: templates/install-config.yaml.j2
        dest: "{{ output_dir }}/install-config.yaml"
        mode: "0600"
```

```bash
FILES=~/openshift/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-11
mkdir -p ~/m17/lab-17-11 && cp -r "$FILES/ansible" ~/m17/lab-17-11/
mkdir -p ~/m17/lab-17-11/ansible/out && cd ~/m17/lab-17-11/ansible
cat inventory.ini templates/install-config.yaml.j2 site.yml
ansible-inventory -i inventory.ini --graph
ansible -i inventory.ini workstation -m ansible.builtin.ping
ansible-playbook -i inventory.ini site.yml --syntax-check
ansible-playbook -i inventory.ini site.yml --check --diff
ls -la out/
```

**Açıklama:**

- `cp -r "$FILES/ansible" …` ve `mkdir -p …/out`: Dosyaları lab dizinine kopyalar ve çıktı dizinini oluşturur. Playbook `out/` dizinini kendisi oluşturmaz; yoksa açık bir iletiyle durur.
- `inventory.ini`: Ansible'ın yöneteceği makinelerin listesi (envanter). `[workstation]` bir gruptur; `localhost ansible_connection=local` SSH yerine yerel çalıştırma demektir.
- `templates/install-config.yaml.j2`: Jinja2 şablonu. `{{ değişken }}` yerleri çalıştırmada doldurulur. `pullSecret` ve `sshKey` bilerek **yer tutucu** bırakıldı: sırlar şablona ve repoya girmez (M27'de Ansible Vault ile ele alınır).
- `site.yml`: Playbook. `hosts: workstation` grubu hedefler; `gather_facts: false` makine bilgisi toplamayı atlar (hız).
- `ansible.builtin.assert`: Bir koşulu denetler; tutmazsa çalışmayı durdurur. Burada "en az iki worker" kuralını kodlar (router'lar iki node ister; LAB-17-07 uyarısı).
- `ansible.builtin.template`: Şablonu doldurup hedef dosyaya yazar; `mode: "0600"` çünkü gerçek kullanımda dosya pull secret içerecektir.
- `ansible-inventory --graph`: Envanteri ağaç olarak gösterir.
- `ansible … -m ansible.builtin.ping`: Ansible'ın hedefe ulaşıp Python modülü çalıştırabildiğini sınar (ağ `ping`'i değildir). `pong` beklenir.
- `--syntax-check`: Playbook'un sözdizimini denetler; hiçbir görevi çalıştırmaz.
- `--check`: **Denetim kipi.** Her görev "değiştirseydim ne olurdu" diye raporlar ama değiştirmez. `--diff`: Dosya içeriğinde olacak farkı gösterir.
- `ls -la out/`: Dizin **boş** olmalıdır; `--check` dosya yazmadı.

**Örnek çıktı (`--check --diff`, kısaltılmış; çalıştırılmadı, `site.yml` ve şablondan türetildi):**

```text
PLAY [Render an install-config.yaml draft (LAB-17-11)] ************************

TASK [Refuse fewer than two workers (routers need two nodes)] *****************
ok: [localhost] => {
    "changed": false,
    "msg": "All assertions passed"
}

TASK [Check the expiry date format (YYYY-MM-DD)] ******************************
ok: [localhost] => {
    "changed": false,
    "msg": "All assertions passed"
}

TASK [Look up the output directory] *******************************************
ok: [localhost]

TASK [Require the output directory] *******************************************
ok: [localhost] => {
    "changed": false,
    "msg": "All assertions passed"
}

TASK [Render install-config.yaml from the template] ***************************
--- before
+++ after: .../templates/install-config.yaml.j2
@@ -0,0 +1,27 @@
+# Rendered by site.yml (LAB-17-11). Secrets stay as placeholders here.
+apiVersion: v1
+baseDomain: aws.example.com
...
+      expires: "2026-12-08"
+publish: External
+pullSecret: '<PULL_SECRET_JSON>'
+sshKey: '<SSH_PUBLIC_KEY>'

changed: [localhost]

PLAY RECAP ********************************************************************
localhost : ok=5    changed=1    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0
```

**Çıktıyı okuma:**

- Beş görev vardır: iki `assert` (worker sayısı, tarih biçimi), `out/` dizinine bakan `stat`, dizini şart koşan üçüncü `assert` ve `template`. `stat` yalnızca okur, bu yüzden `--check` kipinde de gerçekten çalışır.
- `@@ -0,0 +1,27 @@`: Hedef dosya henüz yok (önceki hali 0 satır); şablon 27 satırlık bir dosya üretirdi. Satır sayısı şablon dosyasının satır sayısıyla aynıdır.
- `expires` değeri tırnak içindedir ve varsayılan olarak bugünün tarihidir (`strftime`); kursun "aynı gün imha" kuralı.
- `ok=5 changed=1`: Ansible'ın özetinde `ok`, başarıyla biten **bütün** görevleri sayar; `changed` bunların içinden değişiklik yapacak olanlardır. `changed=1` "çalıştırsaydım bir dosya değişirdi" demektir; `--check` olduğu için değişmedi.

Şimdi bir değişkeni komut satırından değiştirip kuralın çalıştığını görün:

```bash
ansible-playbook -i inventory.ini site.yml --check --diff -e worker_replicas=1
```

**Açıklama:** `-e ad=değer` (extra vars) playbook'taki değişkeni ezer. `assert` görevi `failed` olur ve `worker_replicas must be at least 2` iletisini yazar; sonraki görev çalışmaz. Otomasyon, LAB-17-05'te elle kontrol ettiğiniz kuralları kodlamanın yoludur.

> **Uyarı:** `--diff` dosya içeriğini ekrana basar. Şablona gerçek pull secret koyduğunuz gün `--diff`'i ekran paylaşımında **kullanmayın**; sır ekrana dökülür. Ansible'da bunun için görev düzeyinde `diff: false` ve `no_log: true` seçenekleri vardır (M27).

### Bölüm 5 — Kim neyi yönetir? (tabloyu tamamlayın)

| Kaynak / iş | Elle (M17) | Terraform | Ansible | `openshift-install` | Cluster içi Operator |
|---|---|---|---|---|---|
| AWS hesabı sıkılaştırma, IAM kurulum kullanıcısı | LAB-17-02 | Uygun | — | — | — |
| Bütçe uyarısı | LAB-17-02 | Uygun (Bölüm 3) | — | — | — |
| Route 53 public zone + NS delegasyonu | LAB-17-03 | Uygun (Bölüm 3; elle yapıldıysa import) | — | Kullanır, oluşturmaz | Kayıt yazar (`*.apps`) |
| `install-config.yaml` üretimi | LAB-17-05 | — | Uygun (Bölüm 4) | Tüketir | — |
| VPC, subnet, NAT, API NLB'leri, control plane | — | **Hayır** | Installer'ı çalıştırabilir | **Oluşturur / siler** | — |
| Worker makineleri | — | **Hayır** | — | İlk `MachineSet`'leri yazar | Machine API |
| Router yük dengeleyicisi, `*.apps` kaydı, registry bucket'ı | — | **Hayır** | — | — | Ingress / Image Registry Operator |
| (Private cluster için) mevcut VPC | — | Uygun | — | Kullanır, silmez | — |
| İmha | LAB-17-08 | Yalnızca kendi kaynakları (`terraform destroy`, onayla) | Installer'ı çalıştırabilir | `destroy cluster` | — |

## Sonuç Doğrulaması

- [ ] `terraform version` ve `ansible --version` çalışıyor; Terraform arşivi `sha256sum` ile `OK`.
- [ ] Bölüm 2: `plan` `1 to add` gösterdi; `out/` ve `terraform.tfstate` **yok**.
- [ ] Bölüm 3: `terraform validate` başarılı; (isteğe bağlı) `plan` iki `+ create` gösterdi ve "ikinci zone" sorusunu yanıtladınız.
- [ ] Bölüm 4: `--syntax-check` temiz; `--check --diff` `changed=1`; `out/` boş; `worker_replicas=1` ile `assert` başarısız oldu.
- [ ] Bölüm 5 tablosu dolu.
- [ ] Hiçbir yerde `apply`, `destroy` veya `--check`'siz `ansible-playbook` çalıştırılmadı.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `terraform: command not found` | Yeni terminalde `PATH` ayarlı değil | Bölüm 1.1'deki `export PATH=…` satırı |
| `sha256sum: WARNING: 1 computed checksum did NOT match` | İndirme bozuk | Arşivi silip yeniden indirin |
| `Error: Failed to query available provider packages` | İnternet / vekil sorunu veya registry erişimi yok | `curl -I https://registry.terraform.io` ile erişimi deneyin |
| `terraform plan` (Bölüm 3) `No valid credential sources found` | AWS profili yüklenmedi | `source ~/ocp-install/aws-session.env`; `aws sts get-caller-identity`. Profiliniz yoksa 3.1'i atlayın |
| `terraform plan` sizden `var.budget_limit` istiyor | Değişken verilmedi | `-var` satırlarını ekleyin veya `Ctrl-C` ile çıkın |
| `No package ansible-core available` | Depo etkin değil veya paket adı farklı | `dnf repolist`; çıktıyı `field-notes.md`'ye yazın ve eğitmene sorun |
| `[WARNING]: provided hosts list is empty` | `-i inventory.ini` unutuldu | Envanteri verin |
| `--check` çıktısında `changed=0` | Dosya zaten aynı içerikle var (`--check`'siz bir kez çalıştırılmış) | `out/` dizinini boşaltın; bu labda `--check`'siz çalıştırmayın |
| `ERROR! couldn't resolve module/action 'ansible.builtin.assert'` | Çok eski Ansible | `ansible --version`; işletim sisteminin güncel paketi |

## Temizlik

Bu lab hiçbir bulut kaynağı ve hiçbir Terraform durum dosyası oluşturmadı. Yerel dosyaları silin:

```bash
ls -la ~/m17/lab-17-11/tf-local ~/m17/lab-17-11/tf-aws
rm -rf ~/m17/lab-17-11
```

**Açıklama:**

- İlk komut: `terraform.tfstate` dosyası **olmamalıdır**. Varsa bir yerde `apply` çalıştırılmıştır: durun, `terraform state list` ile neyin oluşturulduğuna bakın ve eğitmene haber verin (Bölüm 3'te uygulandıysa AWS'de ücretli bir zone ve bütçe vardır).
- `rm -rf ~/m17/lab-17-11`: Lab dizinini, `.terraform/` içindeki indirilmiş sağlayıcılar dahil siler (yer kaplar). `tfplan` dosyaları da silinir.

Araçları M27 için saklayabilirsiniz. Terraform'u da kaldırmak isterseniz `rm -rf ~/m17/tools`; Ansible paketini kaldırmak için `sudo dnf -y remove ansible-core`.

> **Not:** Sağlayıcı önbelleği yalnızca lab dizinindeki `.terraform/` altındadır (bu labda `TF_PLUGIN_CACHE_DIR` ayarlanmadı); `rm -rf` ile birlikte gider.

## Challenge

1. **`-/+` avı:** Bölüm 2'deki `local_file` kaynağında `filename` değerini değiştirseydiniz, `apply` edilmiş bir durumdan sonra plan `~` mi yoksa `-/+` mı gösterirdi? Neden? Aynı soruyu `aws_route53_zone.base` kaynağının `name` alanı için yanıtlayın ve bunun NS delegasyonuna etkisini yazın. (İpucu: sağlayıcı belgesinde "forces replacement" ifadesine bakın; yanıtınızı "doğrulanmalı" diye işaretleyin.)
2. **İçe aktarma (import) planı:** LAB-17-03'te elle oluşturduğunuz zone'u Terraform'a devretmek için `main.tf`'e bir `import` bloğu yazın (`to = aws_route53_zone.base`, `id = "<ZONE_ID>"`; Terraform 1.5+). `ENV-10 (AWS IPI)` profiliniz varsa yalnızca `terraform plan` çalıştırın ve planın `+ create` yerine ne dediğini not edin. **Uygulamayın.**
3. **Ansible'a ikinci kural:** `site.yml`'e, `aws_region` değeri `us-east-1` ise uyarı veren (durdurmayan) bir görev ekleyin. (İpucu: `ansible.builtin.debug` + `when:`.) Bu kural kursta neden anlamlı? (LAB-17-04: Elastic IP kotası.)
4. **Sınır çizgisi:** Bir arkadaşınız "installer'ın oluşturduğu VPC'yi Terraform'a import edelim, sonra subnet ekleriz" diyor. Bunun iki somut riskini yazın.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Amaç sınırı:** Bu lab bir Terraform/Ansible kursu değildir; M27'ye köprüdür. Asıl kazanım iki alışkanlıktır: "önce önizle" ve "installer'ın kaynağına dokunma".
- **İndirme:** AWS sağlayıcısı büyüktür; sınıfta herkes aynı anda `init` yaparsa bağlantı yavaşlar. Bölüm 3'ü eğitmen ekranından gösterip öğrencilere yalnızca Bölüm 2 ve 4'ü yaptırmak yeterlidir.
- **Canlı demo:** Bölüm 3.1'i (plan) eğitmen kendi `ENV-10` profiliyle gösterebilir; e-posta ve tutar değişkenlerini ekran dışında yazın (ör. bir `.tfvars` dosyası **repo dışında**, `-var-file` ile). "İkinci zone" sorusunu sınıfa sorun, yanıtı dinledikten sonra uyarı kutusunu okuyun.
- **Vurgulanacak noktalar:** (1) `plan` ve `--check` hiçbir şeyi değiştirmez; `apply` ve `--check`'siz çalıştırma değiştirir. (2) Terraform yalnızca kendi durum dosyasındakini bilir; elle oluşturulanı import etmeden yönetmeye kalkmak kopya kaynak üretir. (3) 4.22/5.0 installer'ı AWS'de Cluster API kullanır; installer'ın state'ine bağlanılmaz. (4) Sırlar şablona girmez.
- **Sık hatalar:** Yeni terminalde `PATH`'i unutmak; `budget_limit` istemine rastgele bir sayı yazıp plan'ı uygulamaya geçmek; `--check`'i unutup dosyayı gerçekten yazmak (zararsız ama labın kuralını bozar); Ansible'ı `pip` ile kurmaya çalışıp Python sürüm hatası almak.
- **Ortam:** Developer Sandbox veya OpenShift Local gerekmez. `crc-host` üzerinde yapılıyorsa VM'i yalnızca bu lab için açtıysanız sonunda durdurun (ENV-01 H.2).
- Ayrıntılı zaman planı: `instructor/notes.md` (S10).

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (çalıştırılmadı; hedef `crc-host`, RHEL 10.3) |
| Kanıt | — (`evidence/LAB-17-11/` henüz yok) |
| Statik kontrol | Terraform son sürümü (1.17.3, 2026-12-02) ve indirme adresleri HashiCorp sürüm API'sinden; `hashicorp/local` 2.9.1 ve `hashicorp/aws` 6.75.0 Terraform Registry'den; HashiCorp RHEL deposunda RHEL 10 yolu (HTTP 200); `ansible-core` 2.22.1'in Python ≥ 3.13 gereksinimi PyPI'dan (hepsi 2026-12-08). Installer'ın AWS'de Cluster API kullanması ve Terraform paketinin bulunmaması: `openshift/installer` `release-4.22` ve `release-5.0`, `pkg/infrastructure/aws/`, `pkg/infrastructure/platform/platform.go`. HCL ve playbook dosyaları çalıştırılmadı (`terraform validate`, `ansible-playbook --syntax-check` yapılmadı) |
| Doğrulanmalı | RHEL 10.3'te `ansible-core` paketinin deposu ve sürümü; `aws_budgets_budget` / `aws_route53_zone` alanlarının `validate`'ten geçmesi; plan ve `--check` çıktılarının gerçek biçimi; AWS sağlayıcısının indirme boyutu |

## Kaynaklar

Erişim tarihi 2026-12-08.

- Terraform sürümleri ve indirme: <https://releases.hashicorp.com/terraform/1.17.3/>, sürüm API'si <https://api.releases.hashicorp.com/v1/releases/terraform/latest>; RHEL deposu <https://rpm.releases.hashicorp.com/RHEL/hashicorp.repo>
- Terraform belgeleri (komutlar, plan, import bloğu): <https://developer.hashicorp.com/terraform/cli/commands/plan>, <https://developer.hashicorp.com/terraform/language/import>
- Sağlayıcılar: <https://registry.terraform.io/providers/hashicorp/local/2.9.1>, <https://registry.terraform.io/providers/hashicorp/aws/6.75.0> (`aws_route53_zone`, `aws_budgets_budget`)
- Ansible: <https://docs.ansible.com/ansible/latest/playbook_guide/playbooks_checkmode.html> (`--check`, `--diff`), <https://docs.ansible.com/ansible/latest/inventory_guide/intro_inventory.html>; `ansible-core` sürümü <https://pypi.org/project/ansible-core/>
- Installer altyapı motoru: <https://github.com/openshift/installer/tree/release-5.0/pkg/infrastructure/aws/clusterapi>, <https://github.com/openshift/installer/blob/release-5.0/pkg/infrastructure/platform/platform.go>
- Tam otomasyon: M27 — Altyapı Otomasyonu: Terraform ve Ansible
