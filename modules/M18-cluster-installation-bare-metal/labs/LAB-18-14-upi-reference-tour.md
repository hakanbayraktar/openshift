# LAB-18-14 — UPI Referans Turu: Bootstrap, Ignition ve Elle Onaylanan CSR'lar

Bu labda kullanıcı tarafından sağlanan altyapı (user-provisioned infrastructure, UPI) yöntemiyle bare metal kurulumun akışını baştan sona izlersiniz. Kursun ana yolu Agent-based Installer'dır (LAB-18-07/08/09); UPI'yi burada **referans** olarak öğrenirsiniz, çünkü sahada eski kurulumlarla, UPI ile kurulmuş müşteri cluster'larıyla ve mülakat sorularıyla karşılaşacaksınız. Lab'ın ilk yarısında Ignition dosyalarını gerçekten üretip **içeriğini ekrana basmadan** incelersiniz; ikinci yarısı (makinelerin kurulması) plan düzeyinde bir okuma ve komut turudur.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 |
| **Süre** | ~60 dk (Adım 1–6 uygulamalı ~35 dk, Adım 7–12 okuma ve tartışma ~25 dk; tahmin, ölçülmedi) |
| **Uyumlu ortamlar** | Adım 1–6: `openshift-install` bulunan herhangi bir Linux iş istasyonu veya helper (donanım gerekmez) · Adım 7–12: plan düzeyi (uygulamak isteyen için ENV-08 veya `ENV-07 (tek host)` + bir bootstrap makinesi) |
| **Gerekli yetki** | Adım 1–6: normal kullanıcı (sudo gerekmez). Adım 7–12 uygulanırsa helper'da `sudo`, kurulumdan sonra `kubeadmin` (cluster-admin) |
| **Öğrenci başına ortam** | Adım 1–6 her öğrencinin kendi makinesinde; Adım 7–12 sınıfta yalnızca anlatılır |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu lab hiçbir ortamda çalıştırılmadı. Adım 1–6 donanım istemez ve sahte bir pull secret ile güvenle denenebilir; Adım 7–12'nin gerçek bir UPI kurulumuyla provası **planlanmadı** (kursun ana yolu ABI). Bütün çıktılar **örnek çıktıdır**.

> **Uyarı — Ignition dosyaları sırdır:** `create ignition-configs` komutunun ürettiği `bootstrap.ign`, `master.ign`, `worker.ign` ve `auth/` dizini cluster'ın kimlik bilgilerini taşır (`bootstrap.ign` içinde cluster'ın CA özel anahtarları ve geçici kubeconfig'ler bulunur; `auth/` içinde `kubeconfig` ve `kubeadmin-password`). Bu dosyalar **hiçbir zaman** git deposuna, paylaşılan klasöre, e-postaya, ekran görüntüsüne, destek kaydına veya `evidence/` altına girmez. Lab'ın sonunda `shred` ile silinirler.

## İçindekiler

- [Amaç](#amaç) · [Seviye & Süre](#seviye--süre) · [Ön Koşullar](#ön-koşullar) · [Uyumlu Ortamlar](#uyumlu-ortamlar) · [Senaryo](#senaryo)
- [Adımlar](#adımlar): 1 Farkları okuyun · 2 Güvenli çalışma dizini · 3 Manifest'ler · 4 Ignition dosyaları · 5 İçeriği basmadan inceleme · 6 Sunma ve özet kontrolü · 7 Bootstrap için helper · 8 RHCOS kurulumu · 9 Bootstrap izleme · 10 Bootstrap'ı çıkarma · 11 CSR onayı · 12 Kurulumu tamamlama
- [Sonuç Doğrulaması](#sonuç-doğrulaması) · [Sık Karşılaşılan Hatalar](#sık-karşılaşılan-hatalar) · [Temizlik](#temizlik) · [Challenge](#challenge) · [Eğitmen Notu](#eğitmen-notu) · [Doğrulama Durumu](#doğrulama-durumu) · [Kaynaklar](#kaynaklar)

## Amaç

Bu lab sonunda:

- UPI ile Agent-based Installer arasındaki iş bölümünü (kim neyi yapar) **açıklayabileceksiniz**.
- `create manifests` ve `create ignition-configs` adımlarını uygulayabilecek, `mastersSchedulable` kararını **gerekçelendirebileceksiniz**.
- Ignition dosyalarını içeriklerini ekrana basmadan **inceleyebilecek**, HTTP sunucusundaki kopyanın özetini (SHA512) **doğrulayabileceksiniz**.
- Bootstrap makinesinin yük dengeleyiciye ne zaman girip ne zaman çıktığını **açıklayabileceksiniz**.
- UPI'de bekleyen CSR'ları neden ve hangi sırayla elle onayladığınızı **açıklayabileceksiniz**.
- Ignition dosyalarının yaşam döngüsünü (24 saat / 12 saat kuralı, güvenli silme, sonradan worker eklemek için cluster'dan alma) **uygulayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli, kısmen plan düzeyi
- **Dağılım:** Adım 1 ~5 dk · Adım 2 ~3 dk · Adım 3 ~7 dk · Adım 4 ~5 dk · Adım 5 ~10 dk · Adım 6 ~5 dk · Adım 7–12 ~25 dk (okuma, tartışma) · Temizlik ~3 dk
- Süreler tahminidir.

## Ön Koşullar

- [ ] LAB-18-08 okundu (ABI akışını bilmeniz karşılaştırma için gerekir).
- [ ] LAB-18-02..04 okundu: DNS bölge dosyalarındaki `bootstrap` kaydı ve `haproxy.cfg` içindeki yorumlu `bootstrap` satırları bu labda kullanılır.
- [ ] Kullandığınız makinede `openshift-install` (hedef sürüm: 5.0.3 veya 4.22.24) ve `python3` kurulu. Kontrol: `openshift-install version`.
- [ ] Kurs reposu `~/openshift` altında.
- [ ] Adım 1–6 için gerçek pull secret **gerekmez**; Adım 3'te sahte bir pull secret kullanacaksınız. Gerçek kurulum yapacaksanız (Adım 7–12) gerçek pull secret `~/pull-secret.txt` (mod `600`).

**Ön kontrol:**

```bash
REPO=~/openshift
openshift-install version
python3 --version
ls "$REPO/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-14/"
```

**Açıklama:**

- `openshift-install version`: İkili dosyanın sürümünü ve gömülü yayın imajını (release image) yazar. UPI ile ABI aynı `openshift-install` ikilisini kullanır; ayrı bir araç yoktur.
- `ls …/lab-18-14/`: Bu lab'ın tek örnek dosyası `install-config.upi.yaml`'dır.

**Örnek çıktı:**

```text
openshift-install 5.0.3
built from commit ...
release image quay.io/openshift-release-dev/ocp-release@sha256:...
release architecture amd64
install-config.upi.yaml
```

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| Herhangi bir Linux iş istasyonu / helper | Adım 1–6 için uygun | `openshift-install` ve `python3` yeterli. Sahte pull secret ile cluster'a bağlanmayan dosyalar üretilir |
| ENV-08 (fiziksel sunucular) | Adım 7–12 uygulanabilir (planlanmadı) | Ana plana ek olarak bir **bootstrap** makinesi (192.168.100.19) gerekir; kurulumdan sonra geri alınabilir |
| `ENV-07 (tek host)` | Adım 7–12 uygulanabilir (deneysel, planlanmadı) | Altı VM (bootstrap + 3 + 2) aynı anda çalışır; host belleği ENV-07 "Boyut hesabı"na göre yetmeyebilir |
| Developer Sandbox / OpenShift Local | Uygun değil | Cluster kurulumu bu ortamların kapsamı dışındadır |

## Senaryo

Bir müşteri, 2021'de UPI ile kurulmuş bir cluster'ı devralmanızı istiyor ve "Yeni ortamı da aynı yöntemle mi kuralım?" diye soruyor. Karar vermeden önce UPI'nin size bıraktığı işleri somut olarak görmek istiyorsunuz: bootstrap makinesi, Ignition dosyalarının sunulması, yük dengeleyicide bootstrap'ın eklenip çıkarılması, worker CSR'larının elle onaylanması. Bu labda bu işlerin her birini ya gerçekten yapar (dosya üretimi, inceleme) ya da komut komut okur ve LAB-18-08'deki ABI karşılığıyla eşleştirirsiniz.

## Adımlar

### Adım 1 — UPI ile ABI'yi karşılaştırın

Önce iki yöntemin örnek dosyalarını yan yana koyun:

```bash
REPO=~/openshift
F="$REPO/modules/M18-cluster-installation-bare-metal/labs/files"
sed -n '1,30p' "$F/lab-18-14/install-config.upi.yaml"
diff <(grep -vE '^\s*(#|$)' "$F/lab-18-08/install-config.ha.yaml") \
     <(grep -vE '^\s*(#|$)' "$F/lab-18-14/install-config.upi.yaml")
```

**Açıklama:**

- `sed -n '1,30p'`: Dosyanın baştaki yorum bloğunu gösterir. Bu blok UPI akışını yedi adımda özetler; lab'ın geri kalanı bu adımları açar.
- `diff <(…) <(…)`: Süreç ikamesi (process substitution) ile iki dosyanın yalnızca YAML satırlarını karşılaştırır.

**Örnek çıktı (`diff`):**

```text
7c7
<     replicas: 2
---
>     replicas: 0
```

Tek fark `compute.replicas` değeridir. UPI'de worker makinelerini kurulum programı değil **siz** oluşturursunuz; program belirli sayıda worker beklemez. `agent-config.yaml` dosyası UPI'de **yoktur**: makinelerin adı, IP'si ve kurulum diski DHCP/DNS ve sizin `coreos-installer` komutlarınızla belirlenir.

**İş bölümü:**

| İş | Agent-based Installer (LAB-18-08) | UPI (bu lab) |
|---|---|---|
| Geçici kontrol düzlemi | Rendezvous host (master0) önce bootstrap görevi görür, en son kendisi kurulur | Ayrı bir **bootstrap** makinesi; kurulumdan sonra kaldırılır |
| Makine kimliği (ad, IP, disk) | `agent-config.yaml` (MAC eşleşmesi, NMState, kök cihaz ipucu) | DHCP rezervasyonu veya statik IP + DNS PTR + `coreos-installer` komutundaki cihaz |
| Kurulum medyası | Tek bir agent ISO (yapılandırma gömülü) | Genel RHCOS live ISO + HTTP'den çekilen Ignition dosyası |
| Önkoşul kontrolü | Agent konsolu ve doğrulamalar kurulumu durdurur | Yok; hata ancak bootstrap sırasında görülür |
| Yük dengeleyici | API ve MCS havuzunda yalnızca master'lar | Bootstrap da API (6443) ve MCS (22623) havuzuna girer, sonra çıkarılır |
| Worker CSR'ları | Kurulum sırasında otomatik onaylanır | Elle onaylanır (Adım 11) |
| Sır taşıyan ara dosyalar | Agent ISO (gömülü pull secret ve sertifikalar) | `.ign` dosyaları (HTTP sunucusunda **açıkta** durur) |

**Doğrulama:** Tablodaki her satır için "UPI'de bu iş kime düşer?" sorusunu yanıtlayabiliyor musunuz? Lab sonunda Challenge 3'te bu tabloya döneceksiniz.

### Adım 2 — Repo dışında, geçici ve özel bir çalışma dizini

Ignition dosyaları sır içerdiği için tur dizinini repo dışında, yalnızca sizin erişebileceğiniz ve tercihen bellekte duran bir yerde açın:

```bash
UPI_DIR="$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/upi-tour.XXXXXX")"
chmod 700 "$UPI_DIR"
echo "$UPI_DIR"
git -C "$UPI_DIR" rev-parse --show-toplevel
df -h "$UPI_DIR"
```

**Açıklama:**

- `mktemp -d …/upi-tour.XXXXXX`: Adı tahmin edilemeyen yeni bir dizin oluşturur. `XDG_RUNTIME_DIR` (genellikle `/run/user/<UID>`) çoğu RHEL sisteminde bellekte duran bir `tmpfs`'tir; bilgisayar kapanınca içerik kaybolur. Değişken tanımlı değilse `/tmp` kullanılır.
- `chmod 700`: Dizine yalnızca siz girebilirsiniz. `mktemp -d` bunu zaten yapar; açıkça yazmak niyeti belgeler.
- `echo "$UPI_DIR"`: Dizin yolunu not edin. **Yeni bir terminal açarsanız** `UPI_DIR` değişkenini bu yolla yeniden tanımlayın.
- `git -C … rev-parse --show-toplevel`: Dizinin bir git deposunda olmadığını kanıtlar. Beklenen: `fatal: not a git repository …`.
- `df -h`: Dizinin hangi dosya sisteminde olduğunu gösterir (`tmpfs` beklenir). Ignition dosyaları birkaç yüz KB'tir; yer sorunu olmaz.

**Örnek çıktı:**

```text
/run/user/1000/upi-tour.Xq3b9L
fatal: not a git repository (or any of the parent directories): .git
Filesystem      Size  Used Avail Use% Mounted on
tmpfs           1.6G  120K  1.6G   1% /run/user/1000
```

### Adım 3 — `install-config.yaml` ve manifest'ler

Örnek dosyayı kopyalayın ve iki yer tutucuyu doldurun. Bu turda **sahte bir pull secret** kullanırsınız: kurulum programı pull secret'ın yalnızca biçimini (JSON, `auths` altında `auth` alanı) denetler; dosya üretmek için gerçek kimlik bilgisi gerekmez. Böylece üretilen dosyalar hiçbir Red Hat hesabına bağlı olmaz.

```bash
cp "$F/lab-18-14/install-config.upi.yaml" "$UPI_DIR/install-config.yaml"
FAKE_AUTH=$(printf 'fake:fake' | base64)
printf "{\"auths\":{\"registry.example.com\":{\"auth\":\"%s\"}}}\n" "$FAKE_AUTH" > "$UPI_DIR/fake-pull-secret.json"
test -f ~/.ssh/ocp-lab.pub || ssh-keygen -t ed25519 -N '' -C upi-tour -f "$UPI_DIR/tour-key"
KEY=~/.ssh/ocp-lab.pub; test -f "$KEY" || KEY="$UPI_DIR/tour-key.pub"
python3 - "$UPI_DIR/install-config.yaml" "$UPI_DIR/fake-pull-secret.json" "$KEY" <<'EOF'
# Replace the two placeholders in install-config.yaml without printing secrets.
import sys
cfg_path, secret_path, key_path = sys.argv[1:4]
with open(cfg_path) as f:
    text = f.read()
with open(secret_path) as f:
    secret = f.read().strip()
with open(key_path) as f:
    key = f.read().strip()
if "<PULL_SECRET_JSON>" not in text or "<SSH_PUBLIC_KEY>" not in text:
    sys.exit("placeholders not found; file already edited?")
text = text.replace("<PULL_SECRET_JSON>", secret).replace("<SSH_PUBLIC_KEY>", key)
with open(cfg_path, "w") as f:
    f.write(text)
print("install-config.yaml updated")
EOF
cp -p "$UPI_DIR/install-config.yaml" "$UPI_DIR/install-config.yaml.bak"
```

**Açıklama:**

- `FAKE_AUTH=…` ve `printf … > fake-pull-secret.json`: `auth` alanı, `fake:fake` metninin base64 karşılığıdır. Bu bir kimlik bilgisi değildir; yalnızca biçim denetiminden geçer.
- `test -f ~/.ssh/ocp-lab.pub || ssh-keygen …`: Kursun SSH genel anahtarı yoksa tur dizininde parolasız, geçici bir anahtar çifti üretir (`-N ''` parola yok, `-C` yorum, `-f` dosya adı). Temizlikte silinir.
- `python3 - …`: LAB-18-08 Adım 3'teki betiğin aynısıdır; yer tutucuları dosya içerikleriyle değiştirir, içeriği ekrana basmaz.
- `cp -p … .bak`: Kurulum programı `install-config.yaml` dosyasını **tüketir**. Yedek, adımı tekrarlamanızı sağlar.

> **Uyarı — Gerçek kurulum:** Adım 7–12'yi gerçekten uygulayacaksanız sahte değil gerçek pull secret (`~/pull-secret.txt`) kullanmalısınız; sahte pull secret ile üretilen Ignition dosyalarıyla node'lar imaj çekemez. O durumda tur dizini yerine LAB-18-08'deki gibi `~/ocp-install/upi` (mod `700`) kullanın.

Şimdi manifest'leri üretin:

```bash
openshift-install create manifests --dir "$UPI_DIR"
ls "$UPI_DIR"
ls "$UPI_DIR/manifests" | head -20
ls "$UPI_DIR/openshift"
```

**Açıklama:**

- `create manifests`: `install-config.yaml`'ı okur, cluster'ın ilk Kubernetes nesnelerini (`manifests/`) ve OpenShift'e özgü nesneleri (`openshift/`) üretir. `install-config.yaml` bu adımda silinir.
- `ls "$UPI_DIR/openshift"`: Resmî dokümanın bulut ve vSphere UPI yollarında silinmesi istenen control plane `Machine`, `ControlPlaneMachineSet` ve worker `MachineSet` manifest'lerinin (`99_openshift-cluster-api_master-machines-*.yaml`, `99_openshift-machine-api_master-control-plane-machine-set.yaml`, `99_openshift-cluster-api_worker-machineset-*.yaml`) burada olup olmadığına bakın. `platform: none` ile bu dosyaların **üretilmemesi beklenir** (doğrulanmalı); bare metal UPI dokümanında silme adımı yoktur. Dosyalar listede görünürse dokümandaki `rm -f` komutlarıyla silin.

**Örnek çıktı (kısaltılmış):**

```text
INFO Consuming Install Config from target directory
WARNING Making control-plane schedulable by setting MastersSchedulable to true for Scheduler cluster settings
INFO Manifests created in: /run/user/1000/upi-tour.Xq3b9L/manifests and /run/user/1000/upi-tour.Xq3b9L/openshift
fake-pull-secret.json  install-config.yaml.bak  manifests  openshift  ...
cluster-config.yaml
cluster-dns-02-config.yml
cluster-infrastructure-02-config.yml
cluster-ingress-02-config.yml
...
cluster-scheduler-02-config.yml
...
```

`WARNING Making control-plane schedulable …` satırı kurulum programının kaynak kodundaki gerçek uyarıdır: `compute.replicas: 0` gördüğünde program "bu bir UPI kurulumu olabilir, garanti olsun" diye control plane'i zamanlanabilir yapar.

**`mastersSchedulable` kararı.** Planınızda iki worker var (worker0/1). Resmî doküman, bare metal UPI'de bu değerin `false` olduğunu doğrulamanızı ister; yalnızca **üç node'lu (compact)** bir UPI kuruyorsanız bu adımı atlayıp `true` bırakırsınız.

```bash
grep -n mastersSchedulable "$UPI_DIR/manifests/cluster-scheduler-02-config.yml"
sed -i 's/mastersSchedulable: true/mastersSchedulable: false/' "$UPI_DIR/manifests/cluster-scheduler-02-config.yml"
grep -n mastersSchedulable "$UPI_DIR/manifests/cluster-scheduler-02-config.yml"
```

**Açıklama:**

- İlk `grep`: Satırın şu anki değerini gösterir (`true` beklenir).
- `sed -i 's/…true/…false/'`: Değeri dosya içinde değiştirir.
- İkinci `grep`: Değişikliği kanıtlar (`false` beklenir).

> **Not:** Control plane'i zamanlanabilir yaparsanız control plane node'ları iş yükü de çalıştırır ve abonelik hesabında worker gibi sayılır. Bu, resmî dokümanda ayrıca belirtilir.

### Adım 4 — Ignition dosyalarını üretin

```bash
openshift-install create ignition-configs --dir "$UPI_DIR"
ls -l "$UPI_DIR" "$UPI_DIR/auth"
```

**Açıklama:**

- `create ignition-configs`: Manifest'leri okur ve üç Ignition yapılandırma dosyası üretir. `manifests/` ve `openshift/` dizinleri bu adımda tüketilir. Aynı anda `auth/kubeconfig` ve `auth/kubeadmin-password` oluşur.
- `ls -l`: Dosya izinlerine bakın. `auth/` içindeki dosyalar yalnızca size açık olmalıdır.

**Örnek çıktı (kısaltılmış):**

```text
INFO Consuming Openshift Manifests from target directory
INFO Consuming Master Machines from target directory
INFO Consuming Common Manifests from target directory
INFO Consuming Worker Machines from target directory
INFO Consuming OpenShift Install (Manifests) from target directory
INFO Ignition-Configs created in: /run/user/1000/upi-tour.Xq3b9L and /run/user/1000/upi-tour.Xq3b9L/auth
-rw-r-----. 1 user user 297512 Dec  8 10:12 bootstrap.ign
-rw-r-----. 1 user user   1720 Dec  8 10:12 master.ign
-rw-r-----. 1 user user     94 Dec  8 10:12 metadata.json
-rw-r-----. 1 user user   1720 Dec  8 10:12 worker.ign
...
-rw-r-----. 1 user user   23 Dec  8 10:12 kubeadmin-password
-rw-r-----. 1 user user 8996 Dec  8 10:12 kubeconfig
```

Dosya boyutlarına dikkat edin: `bootstrap.ign` büyüktür (yüzlerce KB), `master.ign` ve `worker.ign` ise birkaç KB'tir. Nedenini Adım 5'te göreceksiniz.

> **Uyarı — 24 saat / 12 saat kuralı:** Ignition dosyalarındaki sertifikalar **24 saat** sonra geçerliliğini yitirir. Resmî doküman dosyaları **12 saat içinde** kullanmanızı ister, çünkü 24 saatlik sertifika kurulumdan 16–22 saat sonra yenilenir; kurulum bu yenilemeyle çakışırsa başarısız olabilir. Dosyalar eskidiyse yeniden üretin (Adım 3'ten itibaren, yedek `install-config.yaml.bak` ile).

### Adım 5 — İçeriği ekrana basmadan inceleyin

Ignition dosyası bir JSON belgesidir. `cat bootstrap.ign` çalıştırmak, cluster'ın özel anahtarlarını terminalinize ve geçmişinize döker. Bunun yerine yalnızca **yapıyı** gösteren sorgular kullanın:

```bash
python3 - "$UPI_DIR" <<'EOF'
# Print only the structure of the Ignition files, never their content.
import json, os, sys
d = sys.argv[1]
for name in ("bootstrap.ign", "master.ign", "worker.ign"):
    with open(os.path.join(d, name)) as f:
        ign = json.load(f)
    storage = ign.get("storage", {})
    merge = ign.get("ignition", {}).get("config", {}).get("merge", [])
    cas = ign.get("ignition", {}).get("security", {}).get("tls", {}).get("certificateAuthorities", [])
    units = ign.get("systemd", {}).get("units", [])
    print(f"{name}: ignition {ign.get('ignition', {}).get('version')}, "
          f"files={len(storage.get('files', []))}, units={len(units)}, "
          f"merge={[m.get('source') for m in merge]}, CAs={len(cas)}")
EOF
cat "$UPI_DIR/metadata.json"; echo
```

**Açıklama:**

- Betik her dosya için yalnızca şunları yazar: Ignition şema sürümü, dosya sayısı (`storage.files`), systemd birim sayısı, birleştirme (merge) kaynak adresi ve gömülü CA sertifikası **sayısı**. Dosya içerikleri, anahtarlar ve sertifikalar basılmaz.
- `metadata.json`: Cluster adını ve altyapı kimliğini (`infraID`) içerir; sır değildir, güvenle okunabilir.

**Örnek çıktı:**

```text
bootstrap.ign: ignition 3.2.0, files=..., units=..., merge=[], CAs=0
master.ign: ignition 3.2.0, files=0, units=0, merge=['https://api-int.ocp.lab.example.com:22623/config/master'], CAs=1
worker.ign: ignition 3.2.0, files=0, units=0, merge=['https://api-int.ocp.lab.example.com:22623/config/worker'], CAs=1
{"clusterName":"ocp","clusterID":"...","infraID":"ocp-xxxxx","none":{}}
```

Sürüm numarası ve sayılar örnektir (doğrulanmalı). Yapı ise belgelenmiş davranıştır:

| Dosya | Ne içerir | Neden böyle |
|---|---|---|
| `bootstrap.ign` | Tam yapılandırma: geçici kontrol düzlemini ayağa kaldıran dosyalar, `bootkube.service` gibi birimler, cluster CA'ları ve geçici kubeconfig'ler | Bootstrap makinesi cluster yokken çalışır; ihtiyacı olan her şeyi bu dosyadan alır. **En hassas dosya budur** |
| `master.ign` / `worker.ign` | Yalnızca bir işaretçi (pointer): "Asıl yapılandırmayı `api-int…:22623` adresindeki Machine Config Server'dan al" ve o sunucuya güvenmek için bir CA sertifikası | Asıl yapılandırma kurulum sırasında cluster'dan gelir. Bu yüzden 22623 portu (LAB-18-04) ve `api-int` DNS kaydı (LAB-18-02) UPI'de de kritiktir |

**Doğrulama:** `master.ign` içindeki merge adresinin `api-int.ocp.lab.example.com:22623` olduğunu gördünüz mü? Bu adres sizin DNS planınızla eşleşmezse master'lar yapılandırma alamaz.

> **İpucu:** `jq` kuruluysa aynı bilgiyi tek satırla da alabilirsiniz: `jq -r '.ignition.config.merge[]?.source' "$UPI_DIR/master.ign"`. İçerik basan genel sorgulardan (`jq . bootstrap.ign`) kaçının.

### Adım 6 — Dosyaları sunmak ve SHA512 özetini doğrulamak

UPI'de makineler Ignition dosyasını helper'daki HTTP sunucusundan (LAB-18-03, `http://192.168.100.10:8080/ocp/`) çeker. Bu adımın **sunucuya kopyalama** kısmı yalnızca gerçek kurulumda yapılır; turda özet hesabını yapar ve komutları okursunuz.

Önce her dosyanın SHA512 özetini hesaplayın (bu adım donanım istemez):

```bash
cd "$UPI_DIR"
sha512sum bootstrap.ign master.ign worker.ign | awk '{print $2": sha512-"substr($1,1,16)"..."}'
```

**Açıklama:**

- `sha512sum`: Dosyanın SHA512 özetini hesaplar. Özet sır değildir; dosyanın bozulmadan, değiştirilmeden geldiğini kanıtlamak için kullanılır.
- `awk …substr($1,1,16)`: Ekranda yalnızca ilk 16 karakteri gösterir (okunabilirlik için). Gerçek kurulumda `coreos-installer` komutuna özetin **tamamı** verilir (Adım 8).

**Örnek çıktı:**

```text
bootstrap.ign: sha512-3f1c9a07be52d4e1...
master.ign: sha512-8d02aa61c94f7b3e...
worker.ign: sha512-c7e4519f0a3d26b8...
```

**Gerçek kurulumda (helper'da, plan düzeyi):**

```bash
sudo install -m 0644 -o root -g root bootstrap.ign master.ign worker.ign /var/www/html/ocp/
sudo restorecon -Rv /var/www/html/ocp
sudo ~/openshift/scripts/m18/preflight-baremetal.sh --topology upi \
  --ignition "$PWD/bootstrap.ign" --ignition "$PWD/master.ign" --ignition "$PWD/worker.ign"
```

**Açıklama:**

- `install -m 0644 -o root -g root`: Dosyaları kopyalar ve izinlerini aynı anda ayarlar. HTTP sunucusu (`apache` kullanıcısı) dosyayı okuyabilmeli; `0644` bunun için gerekir.
- `restorecon -Rv`: Dosyalara dizinin SELinux bağlamını (`httpd_sys_content_t`) uygular. Ev dizininden kopyalanan dosyalar başka bir bağlamla gelebilir ve HTTP 403 verir. SELinux'u kapatmak çözüm değildir.
- `preflight-baremetal.sh --ignition DOSYA`: Kursun kontrol betiğinin 7. bölümü her dosya için JSON geçerliliğini, dosyanın 24 saatten genç olduğunu ve `HTTP_BASE_URL/<dosya adı>` adresinden indirilen kopyanın SHA512 özetinin yereldekiyle **aynı** olduğunu sınar. Dosya içeriği basılmaz.

**Örnek çıktı (7. bölüm; mesajlar betiğin kaynak kodundan):**

```text
== 7. Ignition files ==
PASS  bootstrap.ign: valid JSON
PASS  bootstrap.ign: younger than 24 hours
PASS  bootstrap.ign: served copy matches (sha512) at http://192.168.100.10:8080/ocp/bootstrap.ign
...
```

> **Uyarı — Sunucudaki kopya da sırdır:** LAB-18-03'teki `httpd-ocp.conf` dizine yalnızca makine ağından (`192.168.100.0/24`) erişime izin verir ve dizin listesini açık tutar (`Options +Indexes`). Yani makine ağındaki herkes `bootstrap.ign` dosyasını indirebilir. Dosyaları sunucuda yalnızca kurulum süresince tutun ve kurulum biter bitmez silin (Temizlik).

### Adım 7 — Bootstrap için helper değişiklikleri (plan düzeyi)

UPI'de altı makine vardır: bootstrap (192.168.100.19), master0–2, worker0–1. Helper'da iki şey bootstrap'a göre ayarlanır.

**DNS:** LAB-18-02'deki bölge dosyalarında `bootstrap.ocp` A kaydı ve `19` PTR kaydı **zaten vardır**. Kontrol:

```bash
~/openshift/scripts/m18/verify-dns.sh --topology upi
```

**Açıklama:** `--topology upi`, HA kontrollerine ek olarak "Bootstrap machine (UPI)" bölümünde `bootstrap.ocp.lab.example.com` ileri ve ters kaydını sınar.

**HAProxy:** `haproxy.cfg` içinde API (6443) ve Machine Config Server (22623) havuzlarında yorum satırı hâlinde birer `bootstrap` satırı vardır. Kurulumdan önce yorumu kaldırın:

```bash
sudo cp -p /etc/haproxy/haproxy.cfg /etc/haproxy/haproxy.cfg.before-upi
sudo sed -i -E 's/^([[:space:]]+)#server bootstrap (bootstrap\.ocp\.lab\.example\.com:(6443|22623) backup)$/\1server bootstrap \2/' /etc/haproxy/haproxy.cfg
grep -n 'server bootstrap' /etc/haproxy/haproxy.cfg
sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK && sudo systemctl reload haproxy
```

**Açıklama:**

- `cp -p … .before-upi`: Geri dönüş için yedek.
- `sed -E 's/…#server bootstrap …/…server bootstrap …/'`: Yalnızca iki `bootstrap` satırının başındaki `#` işaretini kaldırır; girintiyi (`\1`) korur.
- `grep -n`: İki satırın da artık yorum olmadığını gösterir.
- `haproxy -c … && echo CONFIG-OK && … reload`: Yapılandırmayı sınar; yalnızca çıkış kodu `0` ise `CONFIG-OK` yazar ve `reload` çalışır (LAB-18-04 Adım 2 kalıbı).
- `backup` anahtar sözcüğü: Bootstrap yalnızca havuzdaki bütün master'lar sağlık kontrolünden geçemezken trafik alır. Kurulumun başında master'lar henüz hazır olmadığından API trafiği bootstrap'a gider; master'lar hazır oldukça trafik onlara kayar.

### Adım 8 — Makinelere RHCOS kurulumu (plan düzeyi)

UPI'de her makine **genel** RHCOS live ISO'su ile açılır. Doğru ISO'nun adresini kurulum programı söyler:

```bash
openshift-install coreos print-stream-json | grep '\.iso[^.]'
```

**Açıklama:** `coreos print-stream-json`, bu `openshift-install` sürümüyle eşleşen RHCOS imajlarının listesini JSON olarak yazar. `grep '\.iso[^.]'` yalnızca ISO adreslerini süzer (`.iso.sig` gibi imza dosyalarını değil). x86_64 için `live.x86_64.iso` satırını seçin. Resmî doküman, sürümünüzden büyük olmayan en yüksek RHCOS sürümünü ve yalnızca ISO imajını kullanmanızı ister (qcow2 bu yöntemde desteklenmez).

> **Not — 4.22 ve 5.0 farkı:** Komutlar aynıdır; değişen live ISO'nun tabanıdır. 4.22'de RHCOS RHEL 9.8 tabanlı, 5.0'da RHEL 10.2 tabanlıdır. `print-stream-json` her zaman kullandığınız `openshift-install` sürümüne uyan ISO'yu gösterir; başka bir sürümün ISO'sunu kullanmayın.

Makine ISO'dan açılınca konsolda `core` kullanıcısıyla bir kabuk gelir. Her makinede rolüne uyan dosyayla kurulum yapılır. Örnek (bootstrap):

```bash
sudo coreos-installer install --ignition-url=http://192.168.100.10:8080/ocp/bootstrap.ign /dev/vda \
  --ignition-hash=sha512-<BOOTSTRAP_DIGEST>
```

**Açıklama:**

- `sudo`: `core` kullanıcısının kurulum için root yetkisi yoktur; resmî doküman `sudo` kullanmanızı açıkça söyler.
- `--ignition-url`: Makinenin ilk açılışta uygulayacağı Ignition dosyasının adresi. master'larda `master.ign`, worker'larda `worker.ign`.
- `/dev/vda`: Kurulum diski. ENV-07 VM'lerinde `vda`; fiziksel sunucuda `/dev/sda`, `/dev/nvme0n1` veya kalıcı bir yol (`/dev/disk/by-path/…`) olabilir. Yanlış disk seçmek o diskteki her şeyi siler.
- `--ignition-hash=sha512-<BOOTSTRAP_DIGEST>`: Ignition HTTP üzerinden çekildiğinde resmî doküman bu seçeneği **zorunlu** tutar. `<BOOTSTRAP_DIGEST>` yerine Adım 6'daki `sha512sum` çıktısının **tamamını** yazın. Özet uyuşmazsa kurulum durur; bu, dosyanın yolda değiştirilmesine veya yanlış dosyanın sunulmasına karşı korumadır.
- Bağlantısız (disconnected) kurulumda doküman aynı komuta `--offline` ekler (LAB-18-15).
- Kurulum bitince makineyi yeniden başlatın (`sudo reboot`); Ignition ilk açılışta uygulanır.

**Sıra:** Önce bootstrap, sonra üç master, sonra worker'lar. Resmî doküman, bootstrap ve control plane makinelerini bu aşamada oluşturmanızı; control plane zamanlanabilir değilse en az iki worker'ı da kurulumdan önce hazırlamanızı ister. Her makinede `coreos-installer` çıktısının başarıyla bittiğini görmeden diğerine geçmeyin.

### Adım 9 — Bootstrap'ı izlemek (plan düzeyi)

```bash
openshift-install wait-for bootstrap-complete --dir ~/ocp-install/upi --log-level=info
```

**Açıklama:** API'nin ayağa kalkmasını (en fazla 20 dk) ve ardından bootstrap sürecinin bitmesini (en fazla 1 saat) bekler. `--dir`, Ignition dosyalarını ürettiğiniz dizin olmalıdır (içindeki `auth/kubeconfig` kullanılır).

**Örnek çıktı (resmî dokümandaki örneğe göre, sürüm uyarlanmış):**

```text
INFO Waiting up to 20m0s for the Kubernetes API at https://api.ocp.lab.example.com:6443...
INFO API v1.36.6 up
INFO Waiting up to 1h0m0s for bootstrapping to complete...
INFO It is now safe to remove the bootstrap resources
```

Bekleme sırasında bootstrap'ın ne yaptığını görmek için:

```bash
ssh core@bootstrap.ocp.lab.example.com journalctl -b -f -u bootkube.service
```

**Açıklama:** `bootkube.service`, bootstrap makinesinde geçici kontrol düzlemini kuran ve etcd'yi master'lara devreden birimdir. `-b` bu açılışın günlüğü, `-f` canlı izleme, `-u` birim seçimi. SSH, `install-config.yaml`'daki genel anahtarın özel karşılığıyla yapılır.

Bootstrap başarısız olursa tanı verisini toplayın:

```bash
openshift-install gather bootstrap --dir ~/ocp-install/upi \
  --bootstrap 192.168.100.19 \
  --master 192.168.100.11 --master 192.168.100.12 --master 192.168.100.13
```

**Açıklama:** `gather bootstrap`, bootstrap ve master makinelerine SSH ile bağlanıp günlükleri tek bir arşivde (`log-bundle-<zaman>.tar.gz`) toplar. `--bootstrap` ve `--master` adresleri, `install-config.yaml`'da platform bilgisi olmayan (`none`) kurulumlarda zorunludur. Arşiv hassas bilgi içerebilir; destek kaydına eklemeden önce içindekini bilin.

> **İpucu:** Bootstrap hiç Ignition alamadıysa sorun HTTP tarafındadır. Resmî doküman şu iki kontrolü önerir: `curl -I http://192.168.100.10:8080/ocp/bootstrap.ign` ve helper'da `sudo grep -is 'bootstrap.ign' /var/log/httpd/access_log`. Erişim günlüğünde istek hiç yoksa makine HTTP sunucusuna ulaşamamıştır (ağ, firewalld); `403` varsa izin veya SELinux bağlamı sorunu vardır.

### Adım 10 — Bootstrap'ı çıkarmak (plan düzeyi)

`It is now safe to remove the bootstrap resources` mesajından **sonra** bootstrap makinesi yük dengeleyiciden çıkarılmalıdır. Resmî doküman bunu "bu noktada yapmanız gerekir" diye yazar: kapatılan bootstrap havuzda kalırsa sağlık kontrolü onu düşürse de yapılandırma yanıltıcı kalır; bootstrap açık kalırsa eski geçici kontrol düzlemi istek karşılamaya devam edebilir.

```bash
sudo sed -i -E 's/^([[:space:]]+)server bootstrap (bootstrap\.ocp\.lab\.example\.com:(6443|22623) backup)$/\1#server bootstrap \2/' /etc/haproxy/haproxy.cfg
grep -n 'server bootstrap' /etc/haproxy/haproxy.cfg
sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK && sudo systemctl reload haproxy
```

**Açıklama:** Adım 7'deki `sed` komutunun tersidir; iki satırı yeniden yorum yapar. `grep` çıktısında iki satır da `#server bootstrap` ile başlamalıdır.

Ardından bootstrap makinesini kapatın ve geri alın (ENV-07'de `sudo virsh destroy ocp-bootstrap`; ENV-08'de BMC'den kapatma). DNS'teki `bootstrap` kaydı LAB-18-02 dosyalarında yorumla işaretlidir ("Remove after bootstrap completes"); kurulum bittikten sonra silmeniz önerilir. Kayıt silinirse seri numarasını artırmayı unutmayın (LAB-18-12 Adım 2'deki yöntem).

### Adım 11 — CSR onayı (plan düzeyi)

Bootstrap bittikten sonra master'lar cluster'a katılmıştır, ama worker'lar **henüz** görünmeyebilir. UPI'de worker'ların sertifika imzalama istekleri (certificate signing request, CSR) otomatik onaylanmaz; LAB-18-12'de öğrendiğiniz onay akışını burada kurulumun parçası olarak uygularsınız.

```bash
export KUBECONFIG=~/ocp-install/upi/auth/kubeconfig
oc get nodes
oc get csr
```

**Açıklama:** `oc get csr` çıktısında `CONDITION` sütunu `Pending` olan istekler bekleyenlerdir. İlk turda istemci (client) CSR'ları gelir: istekte bulunan `system:serviceaccount:openshift-machine-config-operator:node-bootstrapper` hesabıdır.

İçeriklerini inceledikten sonra (LAB-18-12 Adım 8) bekleyenlerin hepsini onaylayın:

```bash
oc get csr -o go-template='{{range .items}}{{if not .status}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' | xargs --no-run-if-empty oc adm certificate approve
```

**Açıklama:**

- `-o go-template='…{{if not .status}}…'`: Henüz durumu olmayan (onaylanmamış, reddedilmemiş) CSR'ların yalnızca adlarını yazar.
- `xargs --no-run-if-empty oc adm certificate approve`: Bu adları onay komutuna verir; liste boşsa komutu hiç çalıştırmaz.

Birkaç dakika sonra ikinci tur gelir: sunucu (serving) CSR'ları, istekte bulunan `system:node:worker0.ocp.lab.example.com` gibi node kimlikleridir. Aynı komutla onaylayın ve `oc get nodes` ile iki worker'ın da `Ready` olduğunu görün.

> **Uyarı:** Bu toplu onay komutu kurulum anında ve **yalnızca isteklerin kendi makinelerinize ait olduğunu doğruladıktan sonra** kullanılır. Kurulu bir cluster'da her bekleyen CSR'ı körü körüne onaylamak, ağa sızan bir makinenin cluster'a node olarak katılmasına izin verebilir. Client CSR'lar 1 saat içinde onaylanmazsa yeni istekler oluşur.

### Adım 12 — Kurulumu tamamlamak (plan düzeyi)

```bash
chmod 600 ~/ocp-install/upi/.openshift_install.log
openshift-install wait-for install-complete --dir ~/ocp-install/upi --log-level=info
oc get clusteroperators
```

**Açıklama:** `chmod 600` log dosyasını yalnızca size okunur yapar; installer dosyayı varsayılan `umask` ile (çoğunlukla `-rw-r--r--`) oluşturur ve bir sonraki komut parolayı bu dosyaya yazar. `wait-for install-complete` bütün Cluster Operator'ların hazır olmasını bekler; sonunda `KUBECONFIG` yolunu, konsol adresini ve `kubeadmin` kullanıcısının parolasını yazar.

> **Uyarı — Parola ekrana basılır:** Son satırlardan biri `kubeadmin` parolasını açık metin olarak içerir. Aynı satır `.openshift_install.log` dosyasına da yazılır. Bu davranışı kapatan bir seçenek yoktur (`--skip-password-print` yalnızca `create cluster` komutunda vardır). Bu terminalin ekran görüntüsünü almayın, çıktıyı not dosyalarına kopyalamayın, ekran paylaşırken komut bitmeden paylaşımı durdurun. Parola zaten `auth/kubeadmin-password` dosyasındadır.

**Örnek çıktı (parola maskelendi; satır biçimi installer kaynak kodundan, `cmd/openshift-install/command/waitfor.go`):**

```text
...................................................................
INFO Install complete!
INFO To access the cluster as the system:admin user when using 'oc', run
INFO     export KUBECONFIG=/home/<KULLANICI>/ocp-install/upi/auth/kubeconfig
INFO Access the OpenShift web-console here: https://console-openshift-console.apps.ocp.lab.example.com
INFO Login to the console with user: "kubeadmin", and password: "*****-*****-*****-*****"
```

Parola satırı burada maskelendi; gerçek çıktıda açık metindir. Diğer satırların tam metni örnektir.

**Açıklama (devam):** Kurulum sonrası kontrollerin tamamı LAB-18-11'dedir. Bare metal'de dahili imaj kayıt defteri (Image Registry) `Removed` durumunda başlar; bu bir hata değil, depolama kararını sizin vermenizi bekleyen varsayılandır.

**Kurulum biter bitmez:** Temizlik bölümündeki "Ignition dosyalarını silin" adımını uygulayın.

## Sonuç Doğrulaması

Adım 1–6'yı yaptıysanız şunları kanıtlayabilmelisiniz:

- [ ] `diff` çıktısında tek farkın `compute.replicas` olduğunu ve nedenini açıklıyorsunuz.
- [ ] `create manifests` sırasında çıkan `MastersSchedulable` uyarısını ve neden `false` yaptığınızı açıklıyorsunuz.
- [ ] Adım 5 betiğinin çıktısında `master.ign` ve `worker.ign` dosyalarının yalnızca `api-int…:22623` adresine işaret ettiğini gördünüz.
- [ ] Hiçbir Ignition içeriğini ekrana basmadınız; terminal geçmişinizde `cat …ign` yok: `history | grep -c 'cat .*\.ign'` → `0`.
- [ ] Adım 7–12 için: bootstrap'ın yük dengeleyiciye ne zaman girip ne zaman çıktığını ve CSR onay sırasını bir arkadaşınıza anlatabiliyorsunuz.

## Sık Karşılaşılan Hatalar

| Belirti | Olası neden | Çözüm |
|---|---|---|
| Node'lar ilk açılışta `x509: certificate has expired or is not yet valid` hatası veriyor | Ignition dosyaları 24 saatten eski; ya da helper/node saatleri yanlış | Dosyaları yeniden üretin (Adım 3'ten). Saat için LAB-18-03 chrony kontrolleri |
| `coreos-installer` kurulum sırasında özet uyuşmazlığıyla duruyor | Sunucudaki dosya yereldekinden farklı (yeniden üretildi ama kopyalanmadı) veya yanlış rolün dosyası verildi | `preflight-baremetal.sh --ignition …` ile karşılaştırın; özeti yeniden hesaplayıp komutu tekrarlayın |
| Bootstrap Ignition alamıyor, HTTP 403 | Dosya izni `0600` veya SELinux bağlamı yanlış | `sudo chmod 0644 …` ve `sudo restorecon -Rv /var/www/html/ocp`. SELinux'u kapatmayın |
| `wait-for bootstrap-complete` API'yi hiç görmüyor | HAProxy'de bootstrap satırları hâlâ yorum; ya da `api`/`api-int` DNS kaydı yanlış | Adım 7'yi kontrol edin; `verify-dns.sh --topology upi`, `verify-lb.sh` |
| Master'lar açılıyor ama yapılandırma alamıyor (`api-int…:22623` bağlantı hatası) | 22623 portu firewalld'de kapalı veya HAProxy MCS havuzu boş | LAB-18-04 kontrolleri; bootstrap satırı MCS havuzunda da açılmalı |
| Kurulum bitti ama `oc get nodes` worker göstermiyor; Ingress operatörü bozuk (degraded) | Worker CSR'ları onaylanmadı | Adım 11; iki tur onay (client, sonra serving) |
| İş yükleri control plane node'larına yerleşiyor | `mastersSchedulable: true` bırakıldı | Kurulumdan sonra `oc edit scheduler cluster` ile `false` yapılabilir; planlı compact değilse kurulumdan önce düzeltin |
| `create ignition-configs` "install-config.yaml bulunamadı" benzeri hata veriyor | Dosya bir önceki çalıştırmada tüketildi | `cp -p install-config.yaml.bak install-config.yaml` ve `create manifests` adımından tekrar |

## Temizlik

**Tur dizini (Adım 1–6):**

```bash
find "$UPI_DIR" -type f -exec shred -u {} +
rm -rf "$UPI_DIR"
ls -d "${XDG_RUNTIME_DIR:-/tmp}"/upi-tour.* 2>/dev/null || echo "no tour directory left"
unset UPI_DIR KEY
```

**Açıklama:**

- `find … -type f -exec shred -u {} +`: Dizindeki her dosyanın içeriğini rastgele veriyle ezip siler (`-u`). Ignition dosyaları, `auth/` içeriği, sahte pull secret ve varsa geçici SSH anahtarı bu yolla silinir.
- `rm -rf "$UPI_DIR"`: Boşalan dizinleri kaldırır.
- `ls -d …upi-tour.*`: Önceki denemelerden kalan dizin olup olmadığını gösterir. Varsa aynı iki komutu o dizin için de uygulayın.

> **Not:** `shred`, `tmpfs` gibi bellek tabanlı dosya sistemlerinde ve kopyala-yaz (copy-on-write) dosya sistemlerinde içeriğin tamamen ezildiğini garanti etmez; yine de iyi bir alışkanlıktır. Dizini `tmpfs` üzerinde açmanın amacı, makine kapanınca içeriğin zaten kaybolmasıdır.

**Gerçek kurulum yaptıysanız (Adım 7–12), kurulum biter bitmez:**

```bash
sudo shred -u /var/www/html/ocp/bootstrap.ign /var/www/html/ocp/master.ign /var/www/html/ocp/worker.ign
shred -u ~/ocp-install/upi/*.ign
ls /var/www/html/ocp/ ~/ocp-install/upi/
sudo cp -p /etc/haproxy/haproxy.cfg.before-upi /etc/haproxy/haproxy.cfg
sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK && sudo systemctl reload haproxy
```

**Açıklama:**

- İlk iki satır sunucudaki ve kurulum dizinindeki Ignition dosyalarını siler. `~/ocp-install/upi/auth/` (kubeconfig, kubeadmin parolası) **silinmez**; cluster'a erişim için LAB-18-11'deki gibi güvenli bir kasaya taşınır. `~/ocp-install/upi/.openshift_install.log` da parolayı içerdiği için aynı kasaya alınır; destek kaydına yalnızca maskelenmiş kopyası eklenir (ders notu 5.12).
- `ls`: İki dizinde `.ign` kalmadığını kanıtlar.
- Son iki satır HAProxy'yi UPI öncesi hâline döndürür (Adım 10'u zaten yaptıysanız yapılandırma aynıdır; yedekten dönmek de zararsızdır).

> **Not — Sonradan worker eklemek için `worker.ign` saklamayın:** Resmî dokümanın UPI bölümü "sonradan compute makinesi ekleyecekseniz bu dosyaları silmeyin" der. Bu kursun kuralı ise Ignition dosyalarını **saklamamaktır**, çünkü güncel worker Ignition'ı ihtiyaç anında cluster'ın kendisinden alınabilir: `oc extract -n openshift-machine-api secret/worker-user-data-managed --keys=userData --to=- > worker.ign` (resmî dokümanın "RHCOS makineleri ISO ile ekleme" bölümü). Daha da kolayı, LAB-18-12'deki `oc adm node-image create` yöntemidir.

**ENV-07'de UPI VM'leri oluşturduysanız:** LAB-18-08 Temizlik bölümündeki güvenli VM söküm döngüsü (`grep '^ocp-'` süzgeci, `virsh undefine --nvram --storage vda`) `ocp-bootstrap` dahil bütün `ocp-*` VM'lerini kaldırır. Önce listeyi okuyun, sonra silin.

## Challenge

1. **UPI compact:** Aynı UPI akışıyla üç node'lu (compact) bir cluster kuracak olsaydınız Adım 3, Adım 7 ve Adım 11'de neler değişirdi? `mastersSchedulable`, HAProxy Ingress havuzu ve CSR onayı açısından ayrı ayrı yazın.
2. **Neden `worker.ign` küçük?** `worker.ign` dosyasının birkaç KB, `bootstrap.ign` dosyasının yüzlerce KB olmasının nedenini ve bunun 24 saat kuralıyla ilişkisini açıklayın. Kurulumdan bir ay sonra yeni bir worker eklemeniz gerekirse hangi yolları kullanabilirsiniz? Hangisini neden seçerdiniz?
3. **Müşteriye öneri:** Senaryodaki müşteriye "UPI mi, ABI mi?" sorusu için en fazla yarım sayfalık bir öneri yazın. Adım 1'deki iş bölümü tablosundan en az üç satırı kanıt olarak kullanın ve UPI'nin hâlâ mantıklı olabileceği bir durumu da belirtin.

**İpucu:** 2 için Adım 5'teki tabloya ve Machine Config Server'ın rolüne bakın. (Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Ne zaman yapılır:** S10'da (UPI referansı), ABI kurulumlarından sonra. Adım 1–6'yı herkes kendi makinesinde yapar; Adım 7–12 tahtada akış şemasıyla anlatılır. Sınıfta gerçek UPI kurulumu planlanmamıştır.
- **Vurgulanacak noktalar:** (1) UPI'de "önkoşul kontrolü" yoktur; hatayı bootstrap sırasında görürsünüz. ABI'nin değeri buradadır. (2) Ignition dosyaları sırdır ve HTTP sunucusunda açıkta durur; kurulum biter bitmez silinir. `wait-for install-complete` parolayı ekrana ve `.openshift_install.log` dosyasına açık metin yazar; o satır projeksiyonda gösterilmez. (3) 24 / 12 saat kuralı. (4) Bootstrap yük dengeleyiciye girer ve çıkar. (5) UPI'de worker CSR'ları elle onaylanır.
- **Takılma noktaları:** `cat bootstrap.ign` refleksi (en sık; önceden uyarın), yeni terminalde `UPI_DIR` değişkeninin kaybolması, `create manifests` adımını tekrarlarken tüketilmiş `install-config.yaml`, `sed` ile `mastersSchedulable` değişikliğini compact senaryosunda da yapmak.
- **Sınıfa sorular:** "Bootstrap makinesi neden kurulumdan sonra gereksiz?" · "`master.ign` ele geçirilirse ne kaybedersiniz, `bootstrap.ign` ele geçirilirse ne kaybedersiniz?" · "Bu müşteri neden 2021'de UPI seçmiş olabilir?"
- Zaman planı: `instructor/notes.md` S10.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08); cluster kurulumu provası yapılmadı |
| Tarih | 2026-12-08 |
| Ortam | — (Adım 1–6 hedefi: herhangi bir Linux iş istasyonu, `openshift-install` 5.0.3 / 4.22.24; Adım 7–12 plan düzeyi) |
| Kanıt | — (`evidence/LAB-18-14/` henüz yok) |
| Statik kontrol | `create manifests` / `create ignition-configs` adımları, `mastersSchedulable` kuralı, 24/12 saat uyarısı, `coreos-installer --ignition-hash`, `print-stream-json`, `gather bootstrap`, `bootkube.service` günlüğü, CSR toplu onay komutu ve `worker-user-data-managed` ile Ignition alma openshift-docs `enterprise-5.0` modüllerinde doğrulandı. `MastersSchedulable` uyarı metni ve sahte pull secret'ın biçim denetiminden geçmesi installer `release-4.22` kaynak kodunda doğrulandı. `sed` desenleri repodaki `haproxy.cfg` satırlarına göre yazıldı; çalıştırılmadı |
| Açık engeller (doğrulanmalı) | `platform: none` ile `openshift/` altında Machine/MachineSet manifest'lerinin üretilmediği; `create manifests` ve `create ignition-configs` çıktılarının tam metni; Ignition şema sürümü ve dosya/birim sayıları; dosya boyutları; `create manifests`'in ağ erişimi olmadan çalıştığı; gerçek UPI akışının süreleri |

## Kaynaklar

- Manifest ve Ignition üretimi, 24/12 saat kuralı, `mastersSchedulable`: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-user-infra-generate-k8s-manifest-ignition.adoc> — 2026-12-08
- RHCOS'u ISO ile kurma (`print-stream-json`, `coreos-installer`, `--ignition-hash`): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-user-infra-machines-iso.adoc> — 2026-12-08
- Bootstrap tanı verisi (`bootkube.service`, HTTP kontrolleri): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/gathering-bootstrap-diagnostic-data.adoc> — 2026-12-08
- `gather bootstrap`: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-bootstrap-gather.adoc> — 2026-12-08
- `wait-for bootstrap-complete` ve bootstrap'ı kaldırma: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-installing-bare-metal.adoc> — 2026-12-08
- CSR onayı: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-approve-csrs.adoc> — 2026-12-08
- Kurulumdan sonra ISO ile worker ekleme (`worker-user-data-managed`): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/machine-user-infra-machines-iso.adoc> — 2026-12-08
- Installer kaynak kodu (`MastersSchedulable` uyarısı; pull secret biçim denetimi): <https://github.com/openshift/installer/blob/release-4.22/pkg/asset/manifests/scheduler.go>, <https://github.com/openshift/installer/blob/release-4.22/pkg/validate/validate.go> — 2026-12-08
- Kursun örnek dosyaları: `labs/files/lab-18-14/install-config.upi.yaml`, `labs/files/lab-18-04/haproxy.cfg`, `labs/files/lab-18-02/`
