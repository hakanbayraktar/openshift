# LAB-16-02 — Installer'ı Tanıma: `openshift-install`, `oc` ve Release Image

Bu labda OpenShift 4.22.24 ve 5.0.3 için kurulum programını (`openshift-install`) ve `oc` istemcisini resmî aynadan indirir, bütünlüğünü doğrular, her programın hangi release image'a sabitlendiğini kanıtlar, iki sürümün bileşen ve RHCOS farklarını karşılaştırır ve `install-config.yaml` alanlarını programın kendisinden okursunuz. Hiçbir cluster kurulmaz; pull secret gerekmez.

| | |
|---|---|
| **Modül** | M16 — Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~40 dk (indirme hızına bağlı) |
| **Uyumlu ortamlar** | Herhangi bir x86_64 Linux iş istasyonu; kursta `crc-host` (GCP VM, RHEL 10.3) |
| **Gerekli yetki** | Normal kullanıcı. `sudo` yalnızca `jq` kurulu değilse gerekir. Cluster yetkisi gerekmez |
| **Öğrenci başına ortam** | Kendi Linux makinesi veya kendi `crc-host` VM'i; ~3 GB boş disk, internet erişimi |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Kurulum programını ve `oc`'u resmî kaynaktan **indirebilecek** ve SHA-256 özetiyle **doğrulayabileceksiniz**.
- Bir `openshift-install` programının hangi release image'a sabitlendiğini **gösterebilecek** ve bunu `release.txt` ile **eşleyebileceksiniz**.
- 4.22 ile 5.0 arasındaki Kubernetes sürümü, bileşen listesi ve varsayılan RHCOS farkını kanıtla **karşılaştırabileceksiniz**.
- `openshift-install explain` ile `install-config.yaml` alanlarını ve desteklenen platform türlerini **listeleyebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Ön kontrol ~3 dk · Adım 1–3 (indirme, doğrulama, açma) ~12 dk (indirme beklemesi dahil) · Adım 4–6 ~12 dk · Adım 7 ~8 dk · Temizlik ~2 dk · Challenge (isteğe bağlı) ~15 dk
- **Uzun bekleme:** Her sürüm için ~510 MB indirme (kurulum programı arşivi ~466 MB, `oc` arşivi ~45 MB; 2026-12-08 tarihinde aynadan okunan boyutlar).
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 5.1 (anatomi) ve 5.7 (sürümler) bölümlerini okudunuz.
- [ ] `crc-host` VM'i açık ve SSH ile bağlısınız (ENV-01 H.1), **veya** başka bir x86_64 Linux makinesindesiniz.
- [ ] Ön kontrol:

```bash
uname -m
df -h ~
command -v curl tar sha256sum jq
```

**Açıklama:**

- `uname -m`: İşlemci mimarisi. Bu lab `x86_64` içindir; aynada `arm64` arşivleri de vardır ama komutlardaki dosya adları değişir.
- `df -h ~`: Ev dizininizin bulunduğu dosya sistemindeki boş alan. En az ~3 GB boş yer olmalı.
- `command -v curl tar sha256sum jq`: Dört aracın yolunu yazar; yazmadığı araç kurulu değildir. `jq` eksikse `sudo dnf -y install jq` ile kurun (kendi makinenizde kurulum yapmadan önce sahibin/kendi onayınızı alın). `jq` olmadan da lab yapılabilir; ilgili adımda `python3` yedeği verilmiştir.

**Örnek çıktı:**

```text
x86_64
Filesystem      Size  Used Avail Use% Mounted on
/dev/sda2       150G   32G  119G  22% /
/usr/bin/curl
/usr/bin/tar
/usr/bin/sha256sum
/usr/bin/jq
```

> **Not — `crc-host` üzerinde iki `oc` olacak:** OpenShift Local kendi `oc` kopyasını getirir (`eval $(crc oc-env)`). Bu labda indirdiğiniz `oc` ve `openshift-install` programlarını `PATH`'e **eklemeyeceksiniz**; her zaman sürüm klasöründen `./oc` biçiminde çağıracaksınız. Böylece hangi programı çalıştırdığınız hiç karışmaz.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `crc-host` (GCP VM, RHEL 10.3) | DOCUMENTED | VM açıkken ücretlenir; lab bitince durdurun. Cluster çalışıyor olması gerekmez |
| Herhangi bir x86_64 Linux (RHEL 9/10, Fedora, CentOS Stream) | DOCUMENTED | Aynı komutlar. RHEL 10'da hangi `oc` varyantının (genel / `rhel9`) tercih edilmesi gerektiği **doğrulanmalı** |
| macOS | Kapsam dışı | Aynada macOS arşivleri vardır ama dosya adları ve komutlar farklıdır |

## Senaryo

Bir müşteri cluster'ı kurmadan önce ekibiniz "hangi programla, hangi sürümü kuracağız?" sorusunu kesinleştirmek istiyor. Kurulum programı her sürüm için ayrı indirilir ve tam olarak **bir** release image'a sabitlidir; yanlış programı indirmek yanlış sürümü kurmak demektir. Siz iki sürümün programlarını indirip yan yana koyacak, kanıtlarla bir "sürüm kimlik kartı" çıkaracaksınız.

```mermaid
flowchart LR
    MIR["mirror.openshift.com<br/>/clients/ocp/&lt;sürüm&gt;/"] --> TAR["openshift-install-linux-&lt;sürüm&gt;.tar.gz<br/>openshift-client-linux-&lt;sürüm&gt;.tar.gz<br/>sha256sum.txt · release.txt"]
    TAR --> BIN["./openshift-install<br/>./oc"]
    BIN -- "version" --> RI["release image digest"]
    TAR -- "release.txt: Pull From" --> RI
    BIN -- "coreos print-stream-json" --> RHCOS["varsayılan RHCOS"]
    BIN -- "explain installconfig" --> IC["install-config alanları"]
```

Oluşturulacaklar: `~/m16/lab-16-02/4.22.24/` ve `~/m16/lab-16-02/5.0.3/` dizinleri, içlerinde indirilen arşivler, açılmış programlar ve `release.txt`; `~/m16/lab-16-02/version-card.md` adlı not dosyanız. Temizlikte arşivler silinir; programları M17 ve M18 için saklayabilirsiniz.

## Adımlar

### Adım 1 — İki sürüm için çalışma dizinleri

```bash
mkdir -p ~/m16/lab-16-02/{4.22.24,5.0.3}
cd ~/m16/lab-16-02
ls
```

**Açıklama:**

- `{4.22.24,5.0.3}`: Bash'in küme ayracı genişletmesi; tek komutla iki dizin oluşturur.
- Her sürümün programları kendi dizininde durur. İki `openshift-install` programını aynı dizine koymak, hangisinin hangisi olduğunu kaybetmenin en kısa yoludur.

**Örnek çıktı:**

```text
4.22.24  5.0.3
```

### Adım 2 — İndirin ve doğrulayın

Aşağıdaki bloğu bir kez `V=5.0.3`, bir kez `V=4.22.24` ile çalıştırın.

```bash
V=5.0.3
cd ~/m16/lab-16-02/"$V"
BASE="https://mirror.openshift.com/pub/openshift-v4/clients/ocp/$V"
curl -fL -O "$BASE/openshift-install-linux-$V.tar.gz"
curl -fL -O "$BASE/openshift-client-linux-$V.tar.gz"
curl -fL -O "$BASE/sha256sum.txt"
curl -fL -O "$BASE/release.txt"
sha256sum --ignore-missing -c sha256sum.txt
```

**Açıklama:**

- `BASE=…`: Red Hat'in istemci aynası. Resmî giriş noktası `console.redhat.com/openshift/install` sayfasıdır; oradaki indirme bağlantıları da bu aynaya gider. Ayna dizininde her sürüm için ayrı bir klasör vardır.
- `curl -fL -O`: `-f` sunucu hata döndürürse (ör. 404) boş veya hatalı bir dosya kaydetmez, hata verir; `-L` yönlendirmeleri izler; `-O` dosyayı adresteki adla kaydeder.
- `openshift-install-linux-$V.tar.gz`: Kurulum programı. `openshift-client-linux-$V.tar.gz`: `oc` ve `kubectl`. Aynada ayrıca `-amd64-rhel8-` ve `-amd64-rhel9-` adlı `oc` varyantları ile `openshift-install-rhel9-amd64.tar.gz` bulunur; bunlar belirli RHEL sürümlerine göre derlenmiş (FIPS kullanımı için) yapılardır. Bu labda genel arşivler yeterlidir.
- `sha256sum.txt`: Aynadaki bütün dosyaların SHA-256 özetleri. `sha256sum --ignore-missing -c` yalnızca indirdiğiniz dosyaları kontrol eder. Aynada ayrıca `sha256sum.txt.gpg` imzası vardır; GPG imza doğrulaması bu labın kapsamı dışındadır.
- `release.txt`: Bu programın kuracağı release image'ın kimlik kartı (Adım 4).

**Örnek çıktı (son komut):**

```text
openshift-client-linux-5.0.3.tar.gz: OK
openshift-install-linux-5.0.3.tar.gz: OK
release.txt: OK
```

Üç satır görürsünüz: `release.txt` de `sha256sum.txt` listesinde olduğu için o da denetlenir. Satır sırası `sha256sum.txt` dosyasındaki sıradır.

> **Uyarı:** `OK` yerine `FAILED` görürseniz arşivi **açmayın**; silip yeniden indirin. Değiştirilmiş bir kurulum programı, cluster'ınızın bütün sertifikalarını ve sırlarını üreten programdır.

**Doğrulama:**

```bash
ls -lh ~/m16/lab-16-02/*/
```

Beklenen: iki dizinde de dört dosya; kurulum programı arşivi ~466–473 MB, `oc` arşivi ~44–45 MB (2026-12-08 tarihinde aynada okunan boyutlar).

### Adım 3 — Programları açın

Yine her iki sürüm için:

```bash
V=5.0.3
cd ~/m16/lab-16-02/"$V"
tar -xzf "openshift-install-linux-$V.tar.gz" openshift-install
tar -xzf "openshift-client-linux-$V.tar.gz" oc kubectl
ls -lh openshift-install oc kubectl
./oc version --client
```

**Açıklama:**

- `tar -xzf ARŞİV dosya…`: Arşivden yalnızca adı verilen dosyaları çıkarır (`x` aç, `z` gzip, `f` dosya). Arşivlerde ayrıca bir `README.md` bulunur; onu çıkarmaya gerek yoktur.
- `./oc version --client`: Yalnızca istemci sürümünü yazar; bir cluster'a bağlanmaya çalışmaz. Başındaki `./`, `PATH`'teki (ör. OpenShift Local'ın) `oc`'u değil, bu dizindekini çalıştırır.

**Örnek çıktı (5.0.3):**

```text
-rwxr-xr-x. 1 kullaniciadi kullaniciadi 130M Nov 25 18:40 kubectl
-rwxr-xr-x. 1 kullaniciadi kullaniciadi 130M Nov 25 18:40 oc
-rwxr-xr-x. 1 kullaniciadi kullaniciadi 650M Nov 25 18:40 openshift-install
Client Version: 5.0.3
Kustomize Version: v5.x.x
```

Açılmış dosya boyutları ve `Kustomize` satırı örnektir; kendi çıktınızı not edin. (Arşiv boyutları gerçektir: Adım 2.)

### Adım 4 — Programın sabitlendiği release image

```bash
cd ~/m16/lab-16-02/5.0.3
./openshift-install version
grep -E '^(Name|Pull From):' release.txt
```

**Açıklama:**

- `openshift-install version`: Programın sürümünü, derlendiği kaynak kod sürümünü (commit) ve **kuracağı release image'ın tam adresini (digest ile)** yazar.
- `grep -E '^(Name|Pull From):' release.txt`: `release.txt`'deki ad ve image adresi satırlarını süzer. `release.txt`'in başında "The openshift-install binary has been preconfigured to install the following release" cümlesi vardır: dosya, aynı dizindeki programın kuracağı sürümü anlatır.

**Örnek çıktı:**

```text
./openshift-install 5.0.3
built from commit 0123456789abcdef0123456789abcdef01234567
release image quay.io/openshift-release-dev/ocp-release@sha256:253759753452443017f2f4510959ff1125d4ff58db485d71d949b7e58402e9d4
release architecture amd64
Name:           5.0.3
Pull From: quay.io/openshift-release-dev/ocp-release@sha256:253759753452443017f2f4510959ff1125d4ff58db485d71d949b7e58402e9d4
```

`release.txt` satırları ve digest 2026-12-08 tarihinde aynadan okunan gerçek değerlerdir; `openshift-install version` çıktısının biçimi ve commit satırı **örnektir**.

**Doğrulama:** `release image …@sha256:` satırındaki digest ile `Pull From:` satırındaki digest **aynı** olmalı. 4.22.24 dizininde aynı iki komutu çalıştırın; orada digest `sha256:aff4ef1a…` ile başlamalı.

> **Not — Neden digest?** `ocp-release:5.0.3` gibi bir etiket (tag) taşınabilir; `@sha256:…` digest'i ise içeriğin değişmez özetidir (M03). Kurulum programı release image'ı digest ile tutar; aynı program bugün de bir yıl sonra da bayt bayt aynı sürümü kurar.

### Adım 5 — İki sürümün kimlik kartı: `release.txt`

```bash
cd ~/m16/lab-16-02
for V in 4.22.24 5.0.3; do
  echo "== $V"
  grep -E '^(Manifests|Created):' "$V/release.txt"
  grep -E '^  (kubernetes|kubectl|machine-os) ' "$V/release.txt"
  awk '/^Images:/{f=1;next} f && NF==2 && $1!="NAME"{n++} END{print "Images: " n}' "$V/release.txt"
done
grep -E '^  Upgrades:' 5.0.3/release.txt
```

**Açıklama:**

- `Manifests`: Release image'daki manifest sayısı; CVO'nun kurulumda uygulayacağı nesnelerin sayısı (README 5.2).
- `Component Versions` altındaki `kubernetes`, `kubectl`, `machine-os` satırları: Sürümün Kubernetes ve node işletim sistemi sürümleri.
- `awk …`: `Images:` başlığından sonraki iki sütunlu satırları (bileşen adı + image adresi) sayar; release image'daki bileşen sayısını verir.
- `Upgrades:`: Hangi sürümlerden doğrudan bu sürüme yükseltilebileceği.

**Örnek çıktı** (2026-12-08 tarihli `release.txt` dosyalarından; `Images` sayısı aynı tarihte hesaplandı):

```text
== 4.22.24
Created:        2026-11-25T17:07:26Z
Manifests:      877
  kubectl          1.35.9
  kubernetes       1.35.10
  machine-os       10.2.20261118-0 Red Hat Enterprise Linux CoreOS 10.2
Images: 191
== 5.0.3
Created:        2026-11-25T18:40:33Z
Manifests:      939
  kubectl          1.36.5
  kubernetes       1.36.6
  machine-os       10.2.20261124-1 Red Hat Enterprise Linux CoreOS 10.2
Images: 197
  Upgrades: 4.22.17, 4.22.18, 4.22.19, 4.22.20, 4.22.21, 4.22.22, 4.22.23, 4.22.24, 5.0.0, 5.0.1, 5.0.2
```

`grep` çıktısındaki satır sırası dosyadaki sıraya göre değişebilir.

> **Uyarı — Tuzak:** 4.22.24'ün `machine-os` satırı da `CoreOS 10.2` gösteriyor. Bu, "4.22 node'ları RHCOS 10 ile açılır" demek **değildir**: 4.22 payload'u hem RHCOS 9 hem RHCOS 10 image'ını taşır (`release.txt`'de `rhel-coreos` ve `rhel-coreos-10` satırları). Varsayılanı Adım 6'da kurulum programına soracaksınız.

**Doğrulama:**

```bash
grep -E '^  rhel-coreos' 4.22.24/release.txt 5.0.3/release.txt | awk '{print $1, $2}'
```

Beklenen: her iki dosyada da **dört** satır: `rhel-coreos`, `rhel-coreos-10`, `rhel-coreos-10-extensions`, `rhel-coreos-extensions` (2026-12-08 tarihli `release.txt` dosyalarında kontrol edildi). `-extensions` image'ları node'a sonradan eklenebilen ek paketleri taşır; bizim için önemli olan, payload'da iki RHCOS ailesinin de bulunmasıdır.

### Adım 6 — Varsayılan RHCOS: kurulum programına sorun

```bash
cd ~/m16/lab-16-02
for V in 4.22.24 5.0.3; do
  echo "== $V"
  "$V/openshift-install" coreos print-stream-json > "$V/stream.json"
  jq -r '.stream, .architectures.x86_64.artifacts.metal.release' "$V/stream.json"
  jq -r '.architectures.x86_64.artifacts.metal.formats.iso.disk.location' "$V/stream.json"
done
```

**Açıklama:**

- `openshift-install coreos print-stream-json`: Programın, node'ları açmak için kullanacağı RHCOS görüntülerinin listesini (CoreOS "stream" meta verisi) JSON olarak basar. UPI ve Agent-based kurulumlarda canlı ISO'nun adresi buradan alınır (M18). Program bu bilgiyi kendi içinde taşır; internete çıkmaz.
- `jq -r '.stream, …metal.release'`: Akışın adını (`.stream`) ve x86_64 bare metal görüntüsünün RHCOS sürümünü (`.architectures.x86_64.artifacts.metal.release`) yazar. İki yol da kurulum programının gömülü akış dosyalarında (`data/data/coreos/coreos-rhel-9.json`, `coreos-rhel-10.json`) vardır.
- `jq -r '.architectures.x86_64.artifacts.metal.formats.iso.disk.location'`: x86_64 canlı ISO'nun adresi. Resmî belgenin UPI akışı ISO adresini bu komutun çıktısından okur (M18). Dosyada `grep … | head -1` ile ilk `"release"` veya `.iso` satırını aramayın: dosya birden çok mimari içerir ve ilk eşleşme `aarch64` gibi başka bir mimariye ait olabilir.

**`jq` kurulu değilse (`python3` yedeği):**

```bash
cd ~/m16/lab-16-02
for V in 4.22.24 5.0.3; do
  echo "== $V"
  python3 -c 'import json, sys; d = json.load(open(sys.argv[1])); m = d["architectures"]["x86_64"]["artifacts"]["metal"]; print(d["stream"]); print(m["release"]); print(m["formats"]["iso"]["disk"]["location"])' "$V/stream.json"
done
```

**Açıklama (`python3` yedeği):** Aynı JSON yollarını (`stream`, `architectures.x86_64.artifacts.metal.release` ve `…formats.iso.disk.location`) `jq` olmadan, RHEL'de hazır gelen `python3` ile okur; yine mimariyi açıkça `x86_64` olarak seçtiği için `grep … | head -1` tuzağına düşmez.

**Örnek çıktı:**

```text
== 4.22.24
rhcos-4.21
9.8.20261108-0
https://rhcos.mirror.openshift.com/art/storage/prod/streams/…/rhcos-9.8.20261108-0-live-iso.x86_64.iso
== 5.0.3
rhcos-4.22
10.2.20261108-0
https://rhcos.mirror.openshift.com/art/storage/prod/streams/…/rhcos-10.2.20261108-0-live-iso.x86_64.iso
```

Akış adları ve sürüm dizgileri, kurulum programının kaynak kodundaki akış dosyalarından alındı (`openshift/installer`: `release-4.22` dalında `coreos-rhel-9.json` → `rhcos-4.21` / `9.8.20261108-0`; `coreos-rhel-10.json` → `rhcos-4.22` / `10.2.20261108-0`, `release-5.0` dalında da aynı). İndirilen ikililerin aynı değerleri basıp basmadığı gözlenmeli; ISO adresinin ortası kısaltıldı.

> **Not — İki şaşırtıcı ayrıntı:** (1) Akış adı OpenShift sürüm numarasını izlemek zorunda değildir: 5.0.3 programının varsayılan akışı `rhcos-4.22` adını taşır. (2) Buradaki sürüm, node'un **ilk açılış (boot) görüntüsünün** sürümüdür ve `release.txt`'teki `machine-os` sürümüyle aynı olmak zorunda değildir. Node ilk açılıştan sonra release payload'undaki RHCOS image'ına güncellenir.

**Doğrulama:** 4.22.24 programının bildirdiği RHCOS sürümü `9.` ile, 5.0.3'ünki `10.` ile başlamalı. Böyle değilse sonucu `field-notes.md`'ye yazın; README 5.7'deki tablo bu bulguya göre güncellenir.

> **Not:** Kurulum programının varsayılanı seçme kuralı kaynak koddadır: 4.22 programında varsayılan sabittir (`DefaultOSImageStream = rhel-9`, `release-4.22` dalı); 5.0 programı varsayılanı sürümün ana numarasından türetir ve `rhel-10` seçer (`release-5.0` dalı, `pkg/rhcos/stream.go`). `install-config.yaml`'a `osImageStream` yazarak bu varsayılanı değiştirebilirsiniz (Adım 7).

### Adım 7 — `install-config.yaml` alanlarını programdan okuyun

```bash
cd ~/m16/lab-16-02/5.0.3
./openshift-install explain installconfig | head -40
./openshift-install explain installconfig.platform | sed -n '1,60p'
./openshift-install explain installconfig.osImageStream
./openshift-install explain installconfig.controlPlane.replicas
```

**Açıklama:**

- `openshift-install explain installconfig`: `install-config.yaml`'ın sürümünü (`v1`), üst düzey alanlarını ve kısa açıklamalarını basar. Program yalnızca `installconfig` kaynağını açıklar; alt alanlara nokta ile inilir (`installconfig.platform.aws` gibi).
- `explain installconfig.platform`: Bu kurulum programının bildiği **platform türlerini** listeler; kaynak koda göre 13 platform vardır (eski `ovirt` dahil). README 5.4'teki `aws`, `baremetal`, `none` burada görünmelidir. Listede olmak, o platformun bu sürümde destekli olduğu anlamına gelmez; destek için belgenin destek tablosuna bakılır.
- `explain installconfig.osImageStream`: Adım 6'daki varsayılanı değiştiren alanın açıklaması.
- `explain installconfig.controlPlane.replicas`: Topolojiyi belirleyen alan; açıklamadaki varsayılan değere dikkat edin.
- `head -40` / `sed -n '1,60p'`: Uzun çıktının yalnızca başını gösterir.

**Örnek çıktı (ilk komutun başı):**

```text
KIND:     InstallConfig
VERSION:  v1

RESOURCE: <object>
  InstallConfig is the configuration for an OpenShift install.

FIELDS:
    additionalTrustBundle <string>
      AdditionalTrustBundle is a PEM-encoded X.509 certificate bundle that will be added to the nodes' trusted certificate store.
    ...
    baseDomain <string> -required-
      BaseDomain is the base domain to which the cluster should belong.
    ...
```

**Doğrulama:** Aşağıdaki tabloyu `~/m16/lab-16-02/version-card.md` dosyasına kopyalayıp **kendi çıktılarınızla** doldurun:

| | 4.22.24 | 5.0.3 |
|---|---|---|
| Release image digest'in ilk 12 karakteri | | |
| `openshift-install version` ile `release.txt` aynı mı? | | |
| Kubernetes | | |
| Manifest sayısı | | |
| Bileşen (image) sayısı | | |
| `release.txt` `machine-os` | | |
| `print-stream-json` varsayılan RHCOS | | |
| `explain installconfig.platform` platform sayısı ve kursta kullanılan üçü var mı? | | |
| `osImageStream` açıklaması iki sürümde aynı mı? | | |

İsterseniz 4.22.24 dizininde de Adım 7'yi çalıştırıp iki sürümün `explain installconfig` çıktılarını `diff` ile karşılaştırın:

```bash
cd ~/m16/lab-16-02
diff <(4.22.24/openshift-install explain installconfig) <(5.0.3/openshift-install explain installconfig)
```

**Açıklama:** `<( … )` (süreç ikamesi) bir komutun çıktısını dosya gibi `diff`'e verir. Çıktı boşsa üst düzey alanlar iki sürümde aynıdır.

## Sonuç Doğrulaması

- [ ] İki sürümün arşivleri `sha256sum -c` ile `OK` verdi.
- [ ] Her iki dizinde `./openshift-install version` digest'i `release.txt` `Pull From:` digest'iyle aynı.
- [ ] `version-card.md` tablosu kendi çıktılarınızla dolu.
- [ ] 4.22 ve 5.0'ın varsayılan RHCOS akışlarını kurulum programından kanıtladınız; `release.txt` tuzağını tabloda not ettiniz.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `curl: (22) The requested URL returned error: 404` | Sürüm numarası veya dosya adı yanlış yazıldı | `curl -s "$BASE/" \| grep -o 'href="[^"]*"'` ile dizindeki dosya adlarına bakın |
| `sha256sum: WARNING: 1 computed checksum did NOT match` | İndirme yarım kaldı veya bozuldu | Dosyayı silip yeniden indirin |
| `openshift-install: command not found` | `./` yazılmadı; program `PATH`'te değil | `./openshift-install …` veya tam yol |
| `oc version --client` OpenShift Local'ın sürümünü yazıyor | `./` unutuldu; `PATH`'teki `crc` `oc`'u çalıştı | `./oc version --client` |
| `jq: error … Cannot index …` veya `null` | `stream.json` içindeki yol farklı (veya `jq` kurulu değil) | `jq 'keys' stream.json` ile yapıya bakın; `jq` yoksa Adım 6'daki `python3` yedeğini kullanın |
| `explain` çıktısı: `only installconfig resource is supported` | `installconfig` dışında bir kaynak adı yazıldı | `installconfig.` ile başlayın |
| `No space left on device` | Disk dolu (OpenShift Local önbelleği büyük) | `df -h ~`; temizlik adımındaki arşivleri silin |

## Temizlik

İndirilen arşivler artık gerekmez; açılmış programları M17 ve M18 için saklayabilirsiniz.

```bash
rm -f ~/m16/lab-16-02/*/openshift-install-linux-*.tar.gz ~/m16/lab-16-02/*/openshift-client-linux-*.tar.gz
du -sh ~/m16/lab-16-02
```

**Açıklama:**

- `rm -f`: İki sürümün arşivlerini siler; `-f` dosya yoksa hata vermez.
- `du -sh`: Dizinin toplam boyutunu yazar; programlar ve `stream.json` kalır.

Programları da silmek isterseniz (disk gerekiyorsa):

```bash
rm -rf ~/m16/lab-16-02
```

**Temizliği doğrulama:** `ls ~/m16/lab-16-02/*/` çıktısında `.tar.gz` dosyası yok. Bu lab cluster'da hiçbir şey oluşturmadı. `crc-host` VM'ini yalnızca bu lab için açtıysanız durdurun (ENV-01 H.2).

> **Not:** Bu labda hiçbir sır üretilmedi; `release.txt`, `stream.json` ve `version-card.md` sır içermez ve `evidence/LAB-16-02/` altına konabilir.

## Challenge

1. **Bileşen farkı:** İki `release.txt`'in `Images:` listelerini karşılaştırın. Hangi bileşenler yalnızca 5.0.3'te, hangileri yalnızca 4.22.24'te var? Birini seçip adından ne işe yaradığını tahmin edin ve tahmininizi "doğrulanmalı" olarak işaretleyin.
2. **Manifest üretimi (isteğe bağlı, ileri):** Geçici bir dizinde, README 5.1'deki örneğe benzeyen ama **tek node'lu** (`controlPlane.replicas: 1`, `compute[0].replicas: 0`, `platform: none`) bir `install-config.yaml` yazın. `pullSecret` için gerçek pull secret'ınızı **kullanmayın**; sahte bir JSON yazın: `auths` nesnesinin altında tek bir `example.invalid` kaydı ve onun `auth` alanında `example:example` metninin base64 karşılığı (`printf 'example:example' | base64`) olsun. Sonra `./openshift-install create manifests --dir <geçici-dizin>` çalıştırın. Kaç dosya üretildi? `install-config.yaml` dosyasına ne oldu? İşiniz bitince dizini tamamen silin.

**İpucu 1:** `comm -13` ve `comm -23`, iki sıralı listenin farklarını verir.
**İpucu 2:** `find <dizin> -type f | wc -l`. Programın sahte pull secret ve internet olmadan manifest üretip üretmediği **doğrulanmalı**; hata alırsanız hata metnini not edin, bu da bir sonuçtur.

(Çözüm: `instructor/challenge-solutions.md`)

> **Uyarı — Challenge 2:** Kurulum dizininde oluşan `.openshift_install_state.json` ve (üretilirse) `auth/` içerikleri, var olmayan bir cluster için bile **özel anahtar** içerir. Dizini repoya koymayın, `evidence/`'a kopyalamayın; işiniz bitince `rm -rf` ile silin.

## Eğitmen Notu

- **Süre dağılımı:** İndirme hızına çok bağlıdır. GCP VM'inde aynadan indirme hızlıdır (ölçülmedi); sınıfta öğrenciler kendi ev bağlantısından indiriyorsa ~1 GB'lık toplam indirme 10 dakikayı aşabilir. Ders öncesinde öğrencilerden Adım 1–2'yi yapmalarını isteyebilirsiniz.
- **Canlı demo:** Adım 4'ü yansıtarak yapın: iki digest'i alt alta koyup "program bu sürümü kurar, başkasını değil" cümlesini kurun. Ardından Adım 5'teki `machine-os` tuzağını sınıfa soru olarak sorun ("4.22 hangi RHCOS ile gelir?") ve Adım 6 ile yanıtlayın.
- **Vurgulanacak noktalar:** (1) Kurulum programı sürüme özeldir; "en yeni installer ile eski sürüm kurayım" diye bir şey yoktur. (2) Digest değişmezdir. (3) `release.txt` ve `explain`, internete veya belgeye gitmeden kanıt üretir. (4) Bütünlük doğrulaması atlanmaz.
- **Takılma noktaları:** `./` unutulup `PATH`'teki `oc` çalıştırılır; `V=` değişkeni yeni terminalde kaybolur; `jq` kurulu değilse veya yolu çalışmazsa öğrenci takılıp kalır (Adım 6'daki `python3` yedeğini gösterin).
- **Sınıf ortamı:** Paylaşımlı bir makinede çalışılıyorsa her öğrenci kendi ev dizininde çalışır; arşivler toplamda ~1 GB/öğrenci yer tutar.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: `crc-host`, RHEL 10.3) |
| Ürün sürümleri | `openshift-install` / `oc` 4.22.24 ve 5.0.3 |
| Kanıt | — (`evidence/LAB-16-02/` henüz yok) |
| Statik kontrol | Ayna dosya adları, arşiv boyutları, `release.txt` içeriği (digest, `Manifests`, `Component Versions`, `Upgrades`, `rhel-coreos`/`rhel-coreos-10` satırları, bileşen sayıları) 2026-12-08 tarihinde aynadan okundu. `explain` ve `coreos print-stream-json` komut adları `openshift/installer` `release-5.0` kaynak kodunda doğrulandı. Komutlar çalıştırılmadı. |
| Açık engeller | Gözlenmeli (VM provası): `oc version --client` çıktısı; arşivden çıkan programların boyutları; indirilen ikililerin `print-stream-json` ile kaynak koddaki akış adlarını ve sürüm dizgilerini basıp basmadığı; RHEL 10'da önerilen `oc` varyantı; challenge 2'nin sahte pull secret ve internetsiz çalışması. Teknik incelemede çözülenler (2026-12-08): `openshift-install version` satırları (`version` / `built from commit` / `release image` / `release architecture`); arşiv boyutları; `stream.json` JSON yolları; `explain` biçimi (`KIND:` / `VERSION: v1` / `RESOURCE:` / `FIELDS:`) ve 13 platform |

## Kaynaklar

- İstemci aynası, `release.txt`, `sha256sum.txt`: <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/4.22.24/>, <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/5.0.3/> — 2026-12-08
- Kurulum programını edinme: `openshift-docs` `enterprise-5.0` → `modules/installation-obtaining-installer.adoc` — 2026-12-07 (M05)
- `explain` komutu: <https://github.com/openshift/installer/blob/release-5.0/pkg/explain/cmd.go> — 2026-12-08
- `install-config.yaml` sürümü ve `osImageStream`: <https://github.com/openshift/installer/blob/release-5.0/pkg/types/installconfig.go>; varsayılan akış seçimi: <https://github.com/openshift/installer/blob/release-5.0/pkg/rhcos/stream.go> — 2026-12-08
- `coreos print-stream-json` ile ISO adresi (UPI akışı): `openshift-docs` → bare metal UPI belgesi (`installing/installing_bare_metal/upi/`) — 2026-12-08
- Kurulum programının tanımı: `modules/about-the-installation-program.adoc` — 2026-12-08
