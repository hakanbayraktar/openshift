# LAB-17-05 — `install-config.yaml`: Oluşturma, Özelleştirme, Yedekleme; `create manifests` ile İnceleme

Bu labda AWS kurulumunun tek giriş dosyası olan `install-config.yaml`'ı kursun hazır dosyalarından hazırlar, alan alan okur, özelleştirir ve yedeklersiniz. A bölümü AWS hesabı gerektirmez: sahte bir pull secret ve atılabilir bir SSH anahtarıyla bir **alıştırma dosyası** üretirsiniz. B bölümünde, AWS kimliğiniz varsa, aynı dosyayı `openshift-install create manifests` ile işler ve installer'ın dosyanızdan hangi `Machine` ve `MachineSet` tanımlarını ürettiğini, **hiçbir bulut kaynağı oluşturmadan**, incelersiniz.

| | |
|---|---|
| **Modül** | M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~60 dk |
| **Uyumlu ortamlar** | İş istasyonu (Linux; kursun prova ortamı `crc-host`) — rehber: [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../../environments/ENV-10-aws-bare-metal/aws-ipi.md) Faz D ve Faz E. B bölümü için ayrıca `ENV-10 (AWS IPI)` kimliği |
| **Gerekli yetki** | İş istasyonunda normal kullanıcı. B bölümü: AWS'de salt okunur sorgular yapabilen kimlik (`ocp-installer`). Cluster yetkisi gerekmez |
| **Öğrenci başına ortam** | Her öğrencinin kendi iş istasyonu dizini. A bölümü herkes; B bölümü kendi AWS kimliği olan öğrenci |
| **Doğrulama durumu** | `DOCUMENTED` (çalıştırılmadı) |

> **Not — Bu lab ücret doğurur mu?** Hayır. A bölümü tamamen yereldir. B bölümündeki `openshift-install create manifests` AWS API'sine **okuma** sorguları yapar (bölge, instance tipleri, AZ'ler) ama kaynak oluşturmaz. Bu labda `create cluster` **çalıştırılmaz**; o komut LAB-17-06'dadır.

> **Uyarı — Sırlar:** Gerçek `install-config.yaml` pull secret içerir; `create manifests` sonrasında oluşan `.openshift_install_state.json` dosyası cluster'ın sertifika yetkilisi (CA) **özel anahtarlarını** içerir. Bu labın bütün dizinleri **repo dışındadır** (`~/ocp-install/…`), modu `700`/`600`'dür ve işiniz bitince silinir. Bu labda gerçek pull secret **kullanılmaz**.

## Amaç

Bu lab sonunda:

- `install-config.yaml`'ın AWS'ye özgü alanlarını (`baseDomain`, `metadata.name`, `platform.aws.region`, `type`, `zones`, `userTags`, `propagateUserTags`, `publish`, `credentialsMode`) **açıklayabileceksiniz**.
- `openshift-install explain` ile alanların belgesini çevrimdışı **okuyabileceksiniz**.
- Kursun hazır dosyasından yer tutucuları güvenle doldurarak bir yapılandırma **oluşturabilecek** ve **özelleştirebileceksiniz**.
- Installer'ın dosyayı **tükettiğini** ve yedeğin neden zorunlu olduğunu **açıklayabileceksiniz**.
- `create manifests` çıktısında control plane ve worker makine tanımlarını bulup instance tipi ve AZ değerlerini dosyanızla **karşılaştırabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Araç kontrolü ve `explain` ~10 dk · A bölümü (alıştırma dosyası, özelleştirme, yedek) ~25 dk · B bölümü (`create manifests` incelemesi) ~20 dk · temizlik ~5 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 5.6 ve 5.7 bölümlerini okudunuz.
- [ ] `openshift-install` ve `oc` sabitlenmiş sürümde iş istasyonunda: ENV-10 **D.2** (indirme ve `sha256sum` doğrulaması). Bu indirme ücretsizdir ve Red Hat hesabı gerektirmez.
- [ ] `~/ocp-install/aws-session.env` var (LAB-17-02 Adım 8). Yoksa A bölümü için `OCP_VERSION` ve `PATH` değişkenlerini elle tanımlayın.
- [ ] B bölümü için: LAB-17-02 tamamlandı (`ocp-installer` profili çalışıyor).

Ön kontrol:

```bash
source ~/ocp-install/aws-session.env
openshift-install version
python3 --version
python3 -c 'import yaml; print("PyYAML", yaml.__version__)' || echo "PyYAML missing"
```

**Açıklama:**

- `openshift-install version`: Sürümü ve kuracağı **release image**'ı yazar (M16, LAB-16-02). Sürüm `OCP_VERSION` ile aynı olmalı.
- `python3 -c 'import yaml …'`: YAML sözdizimini kontrol etmek için kullanılacak PyYAML kütüphanesinin varlığını sınar. Yoksa RHEL'de `sudo dnf -y install python3-pyyaml` ile kurulabilir (paket adı ve RHEL 10'da varsayılan olarak bulunup bulunmadığı **doğrulanmalı**; kurulum için onayınızı verin). PyYAML yoksa Adım 5'i atlayın; B bölümündeki `create manifests` sözdizimini zaten denetler.

**Örnek çıktı (doğrulanmadı):**

```text
openshift-install 5.0.3
built from commit 0123456789abcdef0123456789abcdef01234567
release image quay.io/openshift-release-dev/ocp-release@sha256:<digest>
release architecture amd64
Python 3.12.x
PyYAML 6.0.x
```

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| Linux iş istasyonu (`crc-host`, RHEL) — A bölümü | DOCUMENTED | `crc-host` açıkken Google Cloud ücreti işler (ENV-01) |
| Linux iş istasyonu + AWS kimliği — B bölümü | DOCUMENTED | `create manifests` AWS'ye okuma sorgusu yapar; kimlik gerekir |
| macOS | Kısmi | `openshift-install` macOS'ta çalışır; kursun komutları Linux varsayar (`sed -i`, `stat -c` farklıdır) |
| Developer Sandbox / OpenShift Local | Uygun değil | Konu kurulum dosyasıdır |

## Senaryo

Kurulum ekibine "kurulumu yarın sabah başlatacağız, dosyayı bugün hazırla" dendi. Siz dosyayı kursun hazır varsayılan dosyasından hazırlayacak, müşterinin istediği bir etiketi ekleyecek, dosyanın gerçekten istediğiniz makineleri ürettiğini kurulum yapmadan kanıtlayacak ve yarın için güvenli bir yedek bırakacaksınız.

```mermaid
flowchart LR
  T["Kursun dosyası<br/>install-config.aws-default.yaml"] --> P["Alıştırma dizini<br/>yer tutucular dolduruldu"]
  P --> B["Yedek<br/>(installer dosyayı tüketir)"]
  P --> C["Kopya dizin"]
  C -->|"create manifests<br/>(AWS'ye okuma)"| M["manifests/ ve openshift/<br/>Machine, ControlPlaneMachineSet, MachineSet"]
  M --> X["İnceleme → dizin silinir"]
```

Kullanılacak dosyalar (repo içinde, **değiştirilmez**): [`labs/files/lab-17-05/`](files/lab-17-05/)

| Dosya | Kullanım |
|---|---|
| `install-config.aws-default.yaml` | Bu labın ana dosyası (3 + 3, `m6i.xlarge`, bütün AZ'ler) |
| `install-config.aws-small.yaml` | Karşılaştırma (3 + 2, worker `m6i.large`, tek AZ) |
| `install-config.aws-sts.yaml` | Okuma: `credentialsMode: Manual` (README 5.9) |
| `install-config.aws-existing-vpc.yaml`, `install-config.aws-private.yaml` | Okuma; LAB-17-10 |

## Adımlar

### Adım 1 — Alanların belgesini çevrimdışı okuyun

```bash
openshift-install explain installconfig | head -n 40
openshift-install explain installconfig.platform.aws | head -n 60
openshift-install explain installconfig.platform.aws.userTags
```

**Açıklama:**

- `openshift-install explain installconfig`: `install-config.yaml`'ın en üst düzey alanlarını açıklamalarıyla listeler. Belge installer'ın içindedir; internet veya AWS hesabı gerekmez.
- `installconfig.platform.aws`: AWS'ye özgü alanlar. Alt alanlara noktayla inilir (`installconfig.<alan>[.<alan>]`); bu biçim installer'ın kendi yardım metnindeki örnektir.
- `head -n …`: Uzun çıktının başını gösterir.

**Örnek çıktı (doğrulanmadı, biçim ve içerik kısaltılmış):**

```text
KIND:     InstallConfig
VERSION:  v1

RESOURCE: <object>
  InstallConfig is the configuration for an OpenShift install.

FIELDS:
    baseDomain <string> -required-
      BaseDomain is the base domain to which the cluster should belong.
...
```

**Görev:** `explain` çıktısında şu alanları bulun ve not edin: `publish` (alabileceği değerler), `credentialsMode` (alabileceği değerler), `platform.aws.lbType`, `platform.aws.propagateUserTags`. Ders notunun 5.7 tablosuyla karşılaştırın.

### Adım 2 — Alıştırma dizini, sahte pull secret ve atılabilir SSH anahtarı

```bash
LAB=~/ocp-install/lab-17-05
mkdir -p "$LAB/practice" && chmod 700 "$LAB" "$LAB/practice"
FAKE_AUTH=$(printf 'example:example' | base64)
printf "{\"auths\":{\"example.invalid\":{\"auth\":\"%s\"}}}\n" "$FAKE_AUTH" > "$LAB/fake-pull-secret.json"
ssh-keygen -t ed25519 -N '' -C lab-17-05-throwaway -f "$LAB/throwaway"
ls -la "$LAB"
```

**Açıklama:**

- `LAB=…`: Bu labın bütün dosyaları repo dışındaki bu dizinde durur.
- `chmod 700`: Dizine yalnızca siz erişirsiniz.
- `fake-pull-secret.json`: Gerçek pull secret'la **aynı biçimde** ama hiçbir kayıt defterine erişim vermeyen sahte bir dosya. `example.invalid` asla çözülmeyecek, ayrılmış bir alan adıdır; `auth` değeri `example:example` metninin base64 halidir. Bu dosyayla kurulum **yapılamaz**; yalnızca dosya hazırlamayı ve `create manifests`'i denemek içindir.
- `ssh-keygen -t ed25519 -N '' -C … -f "$LAB/throwaway"`: Yalnızca bu alıştırma için parolasız bir anahtar çifti üretir. Gerçek kurulumun anahtarı ENV-10 D.4'teki `~/.ssh/ocp-aws` olacaktır.

### Adım 3 — Dosyayı kopyalayın ve basit yer tutucuları doldurun

```bash
source ~/ocp-install/aws-session.env
LAB=~/ocp-install/lab-17-05
cp "$REPO_DIR/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-05/install-config.aws-default.yaml" \
   "$LAB/practice/install-config.yaml"
grep -oE '<[A-Z_]+>' "$LAB/practice/install-config.yaml" | sort | uniq -c
```

**Açıklama:**

- `cp …`: Kursun dosyasını alıştırma dizinine `install-config.yaml` adıyla kopyalar. Installer bu dosya adını arar.
- `grep -oE '<[A-Z_]+>' … | sort | uniq -c`: Dosyadaki yer tutucuları ve kaçar kez geçtiklerini listeler. Yorum satırlarındaki açıklamalar da sayılır.

**Örnek çıktı** (repo dosyasıyla 2026-12-08 tarihinde üretildi):

```text
      3 <AWS_REGION>
      3 <BASE_DOMAIN>
      3 <CLUSTER_NAME>
      2 <EXPIRY_DATE>
      2 <OWNER_TAG>
      2 <PULL_SECRET_JSON>
      2 <SSH_PUBLIC_KEY>
```

Şimdi basit değerleri `sed` ile yerleştirin:

```bash
sed -i \
  -e "s|<BASE_DOMAIN>|$BASE_DOMAIN|g" \
  -e "s|<CLUSTER_NAME>|$CLUSTER_NAME|g" \
  -e "s|<AWS_REGION>|$AWS_REGION|g" \
  -e "s|<OWNER_TAG>|$OWNER_TAG|g" \
  -e "s|<EXPIRY_DATE>|$EXPIRY_DATE|g" \
  "$LAB/practice/install-config.yaml"
```

**Açıklama:**

- `sed -i`: Dosyayı yerinde değiştirir. Her `-e "s|ARANAN|YENİ|g"` bir değiştirmedir; `|` ayırıcı olarak seçildi çünkü değerlerde `/` olabilir; `g` satırdaki bütün eşleşmeleri değiştirir.
- Değerler `aws-session.env`'den gelir. `EXPIRY_DATE` hâlâ `YYYY-MM-DD` ise önce dosyada gerçek bir tarih yazın (ör. bugünün tarihi); kaynaklara yazılacak son tarih budur.

> **İpucu:** `metadata.name` (cluster adı) küçük harf, rakam ve tire içermeli ve kısa olmalıdır; DNS adlarının ve AWS kaynak adlarının parçası olur. Kursun önerisi `ocp` gibi kısa bir addır.

### Adım 4 — Pull secret ve SSH anahtarını ekrana basmadan yerleştirin

```bash
LAB=~/ocp-install/lab-17-05
python3 - "$LAB/practice/install-config.yaml" "$LAB/fake-pull-secret.json" "$LAB/throwaway.pub" <<'EOF'
# Replace <PULL_SECRET_JSON> and <SSH_PUBLIC_KEY> without printing secrets.
import json
import pathlib
import sys

cfg, pull_secret, ssh_key = (pathlib.Path(p) for p in sys.argv[1:4])
text = cfg.read_text()
compact = json.dumps(json.loads(pull_secret.read_text()), separators=(",", ":"))
text = text.replace("<PULL_SECRET_JSON>", compact)
text = text.replace("<SSH_PUBLIC_KEY>", ssh_key.read_text().strip())
cfg.write_text(text)
print("placeholders replaced")
EOF
chmod 600 "$LAB/practice/install-config.yaml"
```

**Açıklama:**

- `python3 - DOSYA… <<'EOF' … EOF`: İki `EOF` arasındaki Python programını çalıştırır; dosya yolları argüman olarak verilir. Program, ENV-10 E.2'deki programın aynısıdır.
- `json.dumps(…, separators=(",", ":"))`: Pull secret JSON'unu tek satıra sıkıştırır; dosyadaki tek tırnaklı `pullSecret: '…'` alanına girer.
- Neden `sed` değil: Gerçek pull secret içindeki `/`, `+`, `&` gibi karakterler `sed` ifadesini bozabilir. Aynı yöntemi gerçek dosyada (LAB-17-06) kullanacağınız için burada alıştırıyorsunuz.
- `chmod 600`: Gerçek dosyada pull secret olacağından alışkanlık edinin.

**Örnek çıktı (doğrulanmadı):**

```text
placeholders replaced
```

### Adım 5 — Sözdizimi ve içerik kontrolü

```bash
LAB=~/ocp-install/lab-17-05
grep -nE '<[A-Z_]+>' "$LAB/practice/install-config.yaml" | grep -v '^[0-9]*:#' || echo "no placeholders left outside comments"
python3 - "$LAB/practice/install-config.yaml" <<'EOF'
# Parse the file and print the important fields (never the pull secret).
import sys
import yaml

c = yaml.safe_load(open(sys.argv[1]))
aws = c["platform"]["aws"]
print("baseDomain:", c["baseDomain"])
print("cluster name:", c["metadata"]["name"])
print("region:", aws["region"])
print("controlPlane:", c["controlPlane"]["replicas"], "x", c["controlPlane"]["platform"]["aws"]["type"])
for pool in c["compute"]:
    print("compute", pool["name"] + ":", pool["replicas"], "x", pool["platform"]["aws"]["type"])
print("userTags:", {k: str(v) for k, v in (aws.get("userTags") or {}).items()}, "propagate:", aws.get("propagateUserTags"))
print("publish:", c.get("publish"), "credentialsMode:", c.get("credentialsMode", "<unset>"))
print("pullSecret registries:", sorted(__import__("json").loads(c["pullSecret"])["auths"]))
EOF
```

**Açıklama:**

- İlk komut: Yorum satırları dışında doldurulmamış yer tutucu kaldıysa satırını gösterir; kalmadıysa mesaj yazar. (`grep -v '^[0-9]*:#'` yorum satırlarını eler.)
- Python programı: Dosyayı YAML olarak ayrıştırır. Sözdizimi hatası varsa satır numarasıyla hata verir. Sonra önemli alanları yazar; pull secret'ın **yalnızca kayıt defteri adlarını** gösterir, içeriğini asla.
- `str(v)`: YAML, tırnaksız `2026-12-08` gibi bir değeri metin değil **tarih** olarak okuyabilir; program karşılaştırmayı kolaylaştırmak için hepsini metne çevirir. AWS etiket değerleri metindir. Bu yüzden kursun bütün `install-config` dosyaları değeri **tırnak içinde** tutar (`expires: "<EXPIRY_DATE>"`); `sed` yalnızca yer tutucuyu değiştirdiği için tırnaklar korunur ve sonuç `expires: "2026-12-08"` olur. Dosyayı elle düzenlerken tırnakları silmeyin. (Installer'ın tırnaksız bir tarihi nasıl ele aldığı doğrulanmadı; tırnak bu belirsizliği ortadan kaldırır.)
- `credentialsMode` kursun varsayılan dosyasında **bilerek yazılmamıştır**: Cloud Credential Operator verilen kimliğin yeteneklerine bakar ve mint kipini tercih eder (README 5.9).

**Örnek çıktı (doğrulanmadı):**

```text
no placeholders left outside comments
baseDomain: aws.example.com
cluster name: ocp
region: eu-central-1
controlPlane: 3 x m6i.xlarge
compute worker: 3 x m6i.xlarge
userTags: {'course': 'openshift-m17', 'owner': 'owner', 'expires': '2026-12-08'} propagate: True
publish: External credentialsMode: <unset>
pullSecret registries: ['example.invalid']
```

### Adım 6 — Varsayılan ile küçük dosyayı karşılaştırın

```bash
cd "$REPO_DIR/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-05/"
diff <(grep -v '^ *#' install-config.aws-default.yaml) <(grep -v '^ *#' install-config.aws-small.yaml)
diff <(grep -v '^ *#' install-config.aws-default.yaml) <(grep -v '^ *#' install-config.aws-sts.yaml)
cd ~
```

**Açıklama:**

- `diff <(…) <(…)`: İki komutun çıktısını dosya gibi karşılaştırır (süreç ikamesi, *process substitution*).
- `grep -v '^ *#'`: Yorum satırlarını çıkarır; yalnızca gerçek ayar farkları kalır.
- İkinci karşılaştırma STS dosyasının tek farkını gösterir: `credentialsMode: Manual`.

**Örnek çıktı** (repo dosyalarıyla 2026-12-08 tarihinde yazarın makinesinde üretildi; dosyalar değişirse farklı olabilir):

```text
12a13,14
>       zones:
>         - <AWS_ZONE>
17c19
<     replicas: 3
---
>     replicas: 2
20c22,24
<         type: m6i.xlarge
---
>         type: m6i.large
>         zones:
>           - <AWS_ZONE>
```

İkinci karşılaştırmanın çıktısı tek satırdır: `> credentialsMode: Manual`.

**Görev:** Her farkın kota (LAB-17-04), maliyet ve yüksek erişilebilirlik üzerindeki etkisini birer cümleyle yazın. Küçük dosyada tek AZ'nin anlamı: o AZ'de bir sorun olursa control plane'in üçü birden etkilenir; bu düzen **üretim için değildir**.

### Adım 7 — Özelleştirin

Müşteri iki şey istiyor: bütün kaynaklarda `costcenter: training` etiketi ve worker sayısının 3 değil **2** olması. Alıştırma dosyanızı bir metin düzenleyiciyle açın:

```bash
nano ~/ocp-install/lab-17-05/practice/install-config.yaml
```

1. `platform.aws.userTags` altına, diğer etiketlerle **aynı girinti** düzeyinde `costcenter: training` satırını ekleyin.
2. `compute` altındaki `replicas: 3` değerini `2` yapın. (`controlPlane.replicas` değerine dokunmayın.)
3. Kaydedip Adım 5'teki Python kontrolünü yeniden çalıştırın.

**Açıklama:**

- YAML'da girinti anlamlıdır; sekme (Tab) yerine boşluk kullanın.
- `userTags` en çok 25 etiket alır (ders notu 5.7). Etiket anahtarları ve değerleri AWS etiket kurallarına uymalıdır.
- `propagateUserTags: true` olduğu için cluster'ın sonradan oluşturduğu birimler ve yük dengeleyiciler de bu etiketi taşır; yetim taraması (`aws-orphan-scan.sh --user-tag costcenter=training`) bu etiketle de yapılabilir.
- Worker sayısı değişince vCPU ihtiyacı 28'den 24'e iner. Ön kontrol betiğini `--compute-replicas 2` ile çalıştırmanız gerekir (LAB-17-04 Adım 9).

**Beklenen (Adım 5 yeniden):** `compute worker: 2 x m6i.xlarge` ve `userTags` içinde `costcenter`.

### Adım 8 — Yedek: installer dosyayı tüketir

```bash
LAB=~/ocp-install/lab-17-05
cp "$LAB/practice/install-config.yaml" "$LAB/install-config.practice.backup.yaml"
chmod 600 "$LAB/install-config.practice.backup.yaml"
stat -c '%a %n' "$LAB"/practice/install-config.yaml "$LAB"/install-config.practice.backup.yaml
```

**Açıklama:**

- Installer `create manifests` veya `create cluster` çalıştığında `install-config.yaml`'ı okur ve **siler**; bilgiyi kendi durum dosyasına taşır. Aynı cluster'ı yeniden kurmak, bir hatayı incelemek veya bir sonraki kurulumda başlangıç noktası olarak kullanmak için yedek zorunludur.
- Gerçek kurulumda yedeğin yeri ENV-10 E.3'teki `~/ocp-install/install-config.<cluster>.backup.yaml`'dır; pull secret içerdiği için modu `600` ve repo dışındadır.
- `stat -c '%a %n'`: İki dosyanın izin modunu yazar; ikisi de `600` olmalı.

AWS hesabınız yoksa lab burada biter. B bölümünü eğitmen demosundan izleyin, ardından **Temizlik** bölümüne geçin.

### B bölümü — `create manifests` ile inceleme (AWS kimliği gerekir, kaynak oluşturmaz)

#### Adım 9 — Kopya dizinde manifestleri üretin

```bash
source ~/ocp-install/aws-session.env
LAB=~/ocp-install/lab-17-05
mkdir -p "$LAB/manifests-review" && chmod 700 "$LAB/manifests-review"
cp "$LAB/install-config.practice.backup.yaml" "$LAB/manifests-review/install-config.yaml"
aws sts get-caller-identity --query Arn --output text
openshift-install create manifests --dir "$LAB/manifests-review" --log-level=info
ls -A "$LAB/manifests-review"
```

**Açıklama:**

- Yedeğin bir **kopyası** ayrı bir dizine konur; yedek ve alıştırma dosyası etkilenmez.
- `aws sts get-caller-identity`: Installer'ın kullanacağı kimliği gösterir (`AWS_PROFILE`).
- `openshift-install create manifests --dir …`: `install-config.yaml`'ı okur, AWS'ye karşı **doğrular** ve cluster'ın ilk Kubernetes manifestlerini üretir. Doğrulama; bölgenin, instance tiplerinin ve AZ'lerin varlığı gibi **okuma** sorgularıdır. Installer kaynak koduna göre (`pkg/asset/cluster/cluster.go`, `release-5.0`) kimlik izinleri kontrolü, Route 53 zone kontrolü ve kota kontrolü bu adımda değil, `create cluster` adımında yapılır. Bu yüzden zone olmasa da bu adım geçebilir.
- `ls -A`: `install-config.yaml`'ın **kaybolduğunu**, yerine `manifests/`, `openshift/`, `.openshift_install_state.json` ve `.openshift_install.log` geldiğini gösterir.

**Örnek çıktı (doğrulanmadı):**

```text
arn:aws:iam::************:user/ocp-installer
INFO Consuming Install Config from target directory
INFO Manifests created in: /home/kullanici/ocp-install/lab-17-05/manifests-review/cluster-api, /home/kullanici/ocp-install/lab-17-05/manifests-review/manifests and /home/kullanici/ocp-install/lab-17-05/manifests-review/openshift
.openshift_install.log
.openshift_install_state.json
cluster-api
manifests
openshift
```

> **Not:** Çıktıdaki "Manifests created in" satırının tam metni ve `cluster-api/` dizininin AWS'de oluşup oluşmadığı **doğrulanmalı**. Sahte pull secret bu adımı engellemez; installer pull secret'ı yalnızca biçim olarak denetler.

#### Adım 10 — Makine tanımlarını bulun

```bash
LAB=~/ocp-install/lab-17-05
ls "$LAB/manifests-review/openshift/" | grep -iE 'machine'
grep -nE 'instanceType|availabilityZone|replicas' \
  "$LAB/manifests-review/openshift/99_openshift-machine-api_master-control-plane-machine-set.yaml" | head -n 20
for f in "$LAB"/manifests-review/openshift/99_openshift-cluster-api_worker-machineset-*.yaml; do
  echo "== $(basename "$f")"
  grep -nE '^ *replicas:|instanceType:|availabilityZone:' "$f"
done
```

**Açıklama:**

- `ls … | grep -iE 'machine'`: Makine ile ilgili manifest dosyalarını listeler. Installer kaynağına göre adlar şunlardır: `99_openshift-cluster-api_master-machines-<n>.yaml` (her control plane makinesi için bir `Machine`), `99_openshift-machine-api_master-control-plane-machine-set.yaml` (`ControlPlaneMachineSet`) ve `99_openshift-cluster-api_worker-machineset-<n>.yaml` (worker `MachineSet`'leri; AZ başına bir tane).
- `grep -nE 'instanceType|availabilityZone|replicas'`: Her tanımdaki instance tipini, AZ'yi ve adedi gösterir. Bunlar `install-config.yaml`'daki `type`, `zones` ve `replicas` alanlarından gelir.
- `for f in …; do … done`: Her worker `MachineSet` dosyası için adını ve ilgili satırları yazar.

**Örnek çıktı (doğrulanmadı, Adım 7'den sonra worker = 2, 3 AZ'li bölge):**

```text
99_openshift-cluster-api_master-machines-0.yaml
99_openshift-cluster-api_master-machines-1.yaml
99_openshift-cluster-api_master-machines-2.yaml
99_openshift-cluster-api_worker-machineset-0.yaml
99_openshift-cluster-api_worker-machineset-1.yaml
99_openshift-cluster-api_worker-machineset-2.yaml
99_openshift-machine-api_master-control-plane-machine-set.yaml
...
== 99_openshift-cluster-api_worker-machineset-0.yaml
12:  replicas: 1
45:          instanceType: m6i.xlarge
52:            availabilityZone: eu-central-1a
== 99_openshift-cluster-api_worker-machineset-1.yaml
12:  replicas: 1
45:          instanceType: m6i.xlarge
52:            availabilityZone: eu-central-1b
== 99_openshift-cluster-api_worker-machineset-2.yaml
12:  replicas: 0
...
```

**Görev:** Toplam worker `replicas` değeri dosyanızdaki `compute.replicas` ile aynı mı? Worker'lar AZ'lere nasıl dağıtılmış? Installer'ın her AZ için bir `MachineSet` oluşturup adetleri dağıttığını gözlemleyin. Bu tanımlar cluster kurulduktan sonra Machine API tarafından **yönetilir** (LAB-17-07'de bu nesneleri canlı cluster'da göreceksiniz).

#### Adım 11 — Etiketler ve kimlik bilgisi kipi manifestlerde nerede?

```bash
LAB=~/ocp-install/lab-17-05
grep -rlE 'costcenter|openshift-m17' "$LAB/manifests-review/manifests" "$LAB/manifests-review/openshift" | head
grep -rn 'credentialsMode' "$LAB/manifests-review/manifests" || echo "credentialsMode not set (CCO default behaviour)"
```

**Açıklama:**

- İlk komut kullanıcı etiketlerinizin hangi manifestlere yansıdığını listeler (ör. altyapı yapılandırması ve makine tanımları).
- İkinci komut `credentialsMode`'un manifestlerde bir yere yazılıp yazılmadığını arar. `grep` hiçbir eşleşme bulamazsa çıkış kodu 1 olur ve `||` sonrasındaki `echo` çalışır. (Araya `| head` koymayın: boru hattının çıkış kodu son komuta, yani her zaman başarılı dönen `head`'e ait olur ve `echo` hiç çalışmaz.) Kursun varsayılan dosyasında bu alan boştur; CCO kurulum sırasında kipini kendisi belirler.

> **Not:** Hangi manifest dosyalarının etiketi taşıdığı sürüme göre değişebilir; çıktıyı `field-notes.md`'ye yazın (**doğrulanmalı**).

## Sonuç Doğrulaması

- [ ] `explain` ile `publish` ve `credentialsMode` alanlarının alabileceği değerleri not ettiniz.
- [ ] Alıştırma dosyasında yorum dışı yer tutucu yok; Python kontrolü `2 x m6i.xlarge` worker ve `costcenter` etiketini gösteriyor.
- [ ] Yedek dosya var ve modu `600`.
- [ ] (B) `create manifests` sonrasında `install-config.yaml` kayboldu; worker `MachineSet`'lerinde `instanceType` ve `availabilityZone` dosyanızla tutarlı; toplam worker = 2.
- [ ] Hiçbir dosya repo içinde değil:

```bash
git -C "$REPO_DIR" status --short
```

**Açıklama:** Repo çalışma ağacında değişiklik veya yeni dosya olmamalıdır (çıktı boş). Kursun dosyaları yalnızca okundu.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `yaml.scanner.ScannerError` / `mapping values are not allowed here` | Girinti hatası veya sekme karakteri | Satır numarasına bakın; sekmeleri boşlukla değiştirin; etiketleri diğerleriyle aynı hizaya koyun |
| `pullSecret` alanında JSON hatası | Pull secret çok satırlı veya tırnak bozuk yerleştirildi | Adım 4'teki Python yöntemini kullanın; `sed` kullanmayın |
| `create manifests`: `failed to load asset "Install Config"` + kimlik hatası | AWS kimliği yok veya profil yüklenmedi | `source ~/ocp-install/aws-session.env`; `aws sts get-caller-identity` |
| `create manifests`: instance tipi veya AZ hatası | Bölgede tip sunulmuyor veya `zones` yanlış yazıldı | LAB-17-04 Adım 6; küçük dosyada `<AWS_ZONE>` bölgenin geçerli bir AZ'si olmalı |
| `install-config.yaml` "kayboldu" | Installer dosyayı tüketti (beklenen davranış) | Yedekten kopyalayın |
| `metadata.name` doğrulama hatası | Büyük harf, alt çizgi veya çok uzun ad | Küçük harf, rakam, tire; kısa tutun |
| `create manifests` önceki bir dizinde "already exists" uyarıları | Dizin boş değildi | Her denemeyi boş bir dizinde yapın |

## Temizlik

İnceleme dizini CA özel anahtarlarını içeren durum dosyasını taşır; alıştırma dosyaları da sahte de olsa silinir.

```bash
LAB=~/ocp-install/lab-17-05
rm -rf "$LAB/manifests-review"
rm -f "$LAB/fake-pull-secret.json" "$LAB/throwaway" "$LAB/throwaway.pub"
ls -la "$LAB"
```

**Açıklama:**

- `rm -rf "$LAB/manifests-review"`: `create manifests` çıktısını ve `.openshift_install_state.json` dosyasını siler. Bu dizinle hiçbir AWS kaynağı oluşturulmadığı için `destroy` gerekmez.
- `rm -f …`: Sahte pull secret'ı ve atılabilir anahtar çiftini siler.
- Alıştırma dosyası ve yedeği (`practice/`, `install-config.practice.backup.yaml`) LAB-17-06'da gerçek dosyayı hazırlarken karşılaştırma için kalabilir; içlerinde gerçek sır yoktur. İsterseniz onları da silin: `rm -rf ~/ocp-install/lab-17-05`.

**Temizliği doğrulama:** `ls -la ~/ocp-install/lab-17-05` çıktısında `manifests-review`, `throwaway` ve `fake-pull-secret.json` yok; `git -C "$REPO_DIR" status --short` boş.

## Challenge

1. **Kimlik bilgisi isteklerini çıkarın:** `oc adm release extract` komutunu `--credentials-requests --included --install-config=<alıştırma yedeğiniz> --to=<dizin>` seçenekleriyle ve installer'ın release image adresiyle çalıştırın. Çıkan `CredentialsRequest` dosyalarından üçünü seçin; her birinin hangi bileşene ait olduğunu ve AWS'de hangi izin ailelerini istediğini (`ec2:`, `elasticloadbalancing:`, `s3:` …) yazın. Mint kipinde CCO bunları neye dönüştürür, STS kipinde neye?
2. **Kendi varyantınız:** `install-config.aws-default.yaml`'dan, iki AZ'li ve worker'ları `m6i.large` olan bir varyant tasarlayın (yalnızca alıştırma dizininizde). Kota ihtiyacını hesaplayın, `create manifests` ile `MachineSet` dağılımını doğrulayın. Bu varyantın neden kursun resmî dosyaları arasında olmadığını tartışın (etcd çoğunluğu ve AZ dağılımı).

**İpucu:** Release image adresi: `openshift-install version | awk '/release image/ {print $3}'`. `oc adm release extract` için pull secret gerekip gerekmediği **doğrulanmalı**; gerekirse `-a <pull-secret-dosyası>` seçeneğine bakın (`oc adm release extract --help`).

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Sınıf düzeni:** A bölümü herkes tarafından kendi iş istasyonunda yapılır; AWS hesabı gerekmez. B bölümünü eğitmen yansıtarak yapar. Öğrencilerin gerçek pull secret'larını derste kullanmalarına gerek yoktur; sahte dosya bilinçli bir tercihtir.
- **Süre:** Adım 1 (`explain`) ve Adım 7 (özelleştirme) tartışma yaratır; birlikte 20 dakika ayırın. B bölümünde `create manifests` birkaç saniye ile birkaç dakika sürebilir (ölçülmedi).
- **Vurgulanacak noktalar:** (1) `install-config.yaml` kurulumun tek giriş dosyasıdır; kurulumdan sonra değiştirmek etkisizdir. (2) Installer dosyayı tüketir → yedek. (3) `type` alanını açıkça yazmak, belge ile kaynak kod arasındaki varsayılan çelişkisinden korur. (4) `create manifests` AWS'ye **okuma** yapar ama kaynak oluşturmaz; zone ve izin kontrolleri `create cluster`'dadır. (5) Durum dosyası CA özel anahtarları içerir; inceleme dizini silinir.
- **Sınıfa sorular:** "Dosyada `credentialsMode` neden yok?" "Worker sayısını 2 yaptık; installer bunları 3 AZ'ye nasıl dağıttı?" "Küçük dosyada control plane'i de tek AZ'ye koymanın riski ne?"
- **Takılma noktaları:** YAML girintisi; pull secret'ı `sed` ile yerleştirmeye çalışmak; `install-config.yaml` kaybolunca paniğe kapılmak; dosyayı repo içinde düzenlemek.
- **Ders öncesi hazırlık:** Eğitmen makinesinde `openshift-install` doğru sürümde ve `sha256sum` doğrulanmış olmalı (ENV-10 D.2). Sınıfta indirme yapmak zaman kaybettirir.
- Ayrıntılı zaman planı ve demo senaryosu: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (çalıştırılmadı) |
| Ürün sürümleri | Hedef: `openshift-install` 5.0.3 / 4.22.24 |
| Kanıt | — (`evidence/LAB-17-05/` henüz yok) |
| Statik kontrol | `explain` sözdizimi installer kaynağından (`pkg/explain/cmd.go`, `release-5.0`); manifest dosya adları installer kaynağından (`pkg/asset/machines/master.go`, `worker.go`); doğrulama aşamaları `pkg/asset/cluster/cluster.go` ve `pkg/asset/installconfig/installconfig.go` (`release-5.0`) ile karşılaştırıldı, 2026-12-08. Kursun `install-config` dosyaları değiştirilmedi |
| Açık engeller | A bölümü yerel olarak çalıştırılabilir ama henüz çalıştırılmadı. Doğrulanmalı: `explain` çıktı biçimi; PyYAML'ın RHEL 10'da bulunması; `create manifests`'in sahte pull secret'la geçmesi; "Manifests created in" metni ve `cluster-api/` dizini; etiketlerin yansıdığı manifestler; `oc adm release extract`'ın pull secret gerektirip gerektirmediği |

## Kaynaklar

- OpenShift (`openshift-docs`, `enterprise-5.0` ve `enterprise-4.22`): `modules/installation-configuration-parameters.adoc`, `modules/installation-initializing.adoc`, `modules/installation-launching-installer.adoc`, `modules/cco-mode-about.adoc`, `modules/cco-ccoctl-creating-at-once.adoc` — <https://github.com/openshift/openshift-docs/tree/enterprise-5.0/modules> — 2026-12-08
- Installer kaynağı (`release-5.0`): `pkg/explain/cmd.go`, `pkg/asset/cluster/cluster.go`, `pkg/asset/installconfig/installconfig.go`, `pkg/asset/machines/master.go`, `pkg/asset/machines/worker.go` — <https://github.com/openshift/installer/tree/release-5.0> — 2026-12-08
- Kursun ortam rehberi: [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../../environments/ENV-10-aws-bare-metal/aws-ipi.md) Faz D (D.2–D.4), Faz E (E.1–E.4)
- Kursun dosyaları: [`labs/files/lab-17-05/`](files/lab-17-05/)
- Ders notu: [README 5.7 ve 5.9](../README.md)
