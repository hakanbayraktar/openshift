# LAB-18-07 — Köprü: Agent-based Installer ile Tek Node (SNO)

Bu labda Agent-based Installer'ın (ABI) bütün akışını en küçük hâliyle, tek bir sanal makinede baştan sona yaşarsınız. İki yapılandırma dosyasının her alanını okur, sırları ekrana basmadan yerleştirir, ön kontrolü geçer, ISO üretir, sanal makineyi açarsınız. Kurulumu iki pencereden izlersiniz: `openshift-install agent wait-for` ve rendezvous host'un içi (`assisted-service`). Sonunda cluster'ı doğrular ve helper'ın DNS ve NTP'sinin gerçekten kullanıldığını kanıtlarsınız. Bu lab, LAB-18-08'deki beş node'lu kurulumun "köprüsüdür": dosyalar ve komutlar aynıdır, yalnızca host sayısı değişir.

> **Uyarı — Pull secret, abonelik ve ücret:** Adım 2'den sonrası Red Hat pull secret'ı ister. Kendi yönettiğiniz bir cluster için OpenShift aboneliği veya değerlendirme (trial) gerekir (ENV-08 Faz C). `crc-host` bir Google Cloud VM'idir ve açık kaldığı her saat ücretlenir; veri diski VM durduğunda da ücretlenir (ENV-04). Pull secret, `install-config.yaml` ve yedeği, agent ISO'su, `auth/` dizini ve `kubeadmin` parolası repoya, ekran görüntüsüne, sohbet kanalına veya `evidence/` dizinine **girmez**.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 |
| **Süre** | ~120 dk (bunun ~60 dk'sı kurulum beklemesi; tahmin, ölçülmedi) |
| **Uyumlu ortamlar** | `ENV-04 (GCP VM)` (`crc-host` + libvirt), ayrıca `ENV-07 (tek host)` ve `ENV-08` (aşağıdaki tablo) |
| **Gerekli yetki** | `crc-host`'ta `sudo`. Kurulumdan sonra cluster-admin (`auth/kubeconfig`, kurulumun ürettiği `system:admin` kimliği) |
| **Öğrenci başına ortam** | Kendi `crc-host` VM'i (ENV-04 Faz A–E hazır) ve kendi pull secret'ı |
| **Doğrulama durumu** | DOCUMENTED |

## İçindekiler

- [Amaç](#amaç) · [Seviye & Süre](#seviye--süre) · [Ön Koşullar](#ön-koşullar) · [Uyumlu Ortamlar](#uyumlu-ortamlar) · [Senaryo](#senaryo)
- [Adımlar](#adımlar): 0 ortam ve zaman penceresi · 1 dosyaları okuma · 2 kurulum dizini ve sırlar · 3 ön kontrol · 4 ISO üretimi · 5 sanal makineyi açma · 6 kurulumu içeriden izleme · 7 kurulumun bitişi · 8 doğrulama · 9 SNO'dan beş node'a
- [Sonuç Doğrulaması](#sonuç-doğrulaması) · [Sık Karşılaşılan Hatalar](#sık-karşılaşılan-hatalar) · [Temizlik](#temizlik) · [Challenge](#challenge) · [Eğitmen Notu](#eğitmen-notu) · [Doğrulama Durumu](#doğrulama-durumu)

## Amaç

Bu lab sonunda:

- `install-config.yaml` ve `agent-config.yaml` dosyalarındaki her alanın kurulumdaki karşılığını **açıklayabileceksiniz**.
- Sırları ekrana basmadan bir kurulum dizini **hazırlayabilecek**, ön kontrol ve `agent create image` ile ISO **üretebileceksiniz**.
- Tek node'lu bir cluster'ı Agent-based Installer ile **kurabileceksiniz**.
- Kurulumu rendezvous host'un birimleri (`node-zero`, `assisted-service`, `agent`) ve `wait-for` çıktısıyla **izleyip** aşamaları **adlandırabileceksiniz**.
- Kurulan cluster'ı `cluster-validate.sh` ile **doğrulayabilecek**, node'un helper'ın NTP ve DNS'ini kullandığını **kanıtlayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Adım 0 ~10 dk · Adım 1 ~15 dk · Adım 2–3 ~10 dk · Adım 4 ~10 dk · Adım 5 ~5 dk · Adım 6–7 ~60 dk (bekleme; bu sırada ders notunun 5.5–5.6 bölümleri okunur) · Adım 8 ~10 dk · Adım 9 ~5 dk
- Süreler tahminidir; gerçek süreleri `instructor/field-notes.md` ve ENV-04'ün `field-notes-gcp-vm.md` dosyasına yazın.

## Ön Koşullar

- [ ] [ENV-04 (GCP VM)](../../../environments/ENV-04-local-sno/gcp-vm.md) Faz A–D tamamlandı: VM boyutu, veri diski (`/var/lib/libvirt/sno`), host hazırlığı (`virt-install`, `nmstatectl`, `openshift-install`, `oc`, `~/.ssh/ocp-lab` anahtarı), `ocp-lab` ağı.
- [ ] Helper rolü `crc-host`'ta hazır. İki yoldan **biri** seçilir, ikisi birden değil:

| Yol | DNS | NTP | Host'ta ad çözümü |
|---|---|---|---|
| **A — Helper labları** (LAB-18-02, 03 yapıldı) | BIND; bölge dosyası `sno` kayıtlarını zaten içerir | LAB-18-03 `chronyd` | Helper kendi DNS'ini kullanıyor (LAB-18-02 Adım 7) |
| **B — Yalnızca ENV-04** | ENV-04 Faz E.1 (`dnsmasq`) | ENV-04 Faz E.2 | ENV-04 Faz E.3 (`/etc/hosts`) |

- [ ] `~/pull-secret.txt` dosyası `crc-host`'ta, izni `600` (ENV-08 Faz C'de nasıl indirileceği anlatılır).
- [ ] Ders notunun 5.4 (dosyalar ve komutlar) ve 5.5 (rendezvous host, Assisted Service) bölümleri okundu; [architecture.md §5](../architecture.md#5-agent-based-akış-d13) (D13 akışı).
- [ ] Ön kontrol:

```bash
command -v openshift-install oc nmstatectl virt-install
openshift-install version | head -n 2
ls -l ~/pull-secret.txt ~/.ssh/ocp-lab.pub
df -h /var/lib/libvirt/sno
```

**Açıklama:**

- `command -v …`: Dört aracın yolunu yazar; biri eksikse ENV-04 Faz C'ye dönün.
- `openshift-install version`: Hangi OpenShift sürümünü kuracağınızı **bu program** belirler (ders notu 5.4). `5.0.3` veya `4.22.24` beklenir.
- `ls -l …`: Pull secret dosyasının izni `-rw-------` olmalı. Dosyanın içeriğini `cat` ile ekrana basmayın.
- `df -h /var/lib/libvirt/sno`: Veri diski bağlı ve en az ~130 GiB boş olmalı (120 GiB sanal disk + ISO).

**Örnek çıktı:**

```text
/usr/local/bin/openshift-install
/usr/local/bin/oc
/usr/bin/nmstatectl
/usr/bin/virt-install
openshift-install 5.0.3
built from commit …
-rw-------. 1 <kullanıcı> <kullanıcı> 2780 Dec  8 09:00 /home/<kullanıcı>/pull-secret.txt
-rw-r--r--. 1 <kullanıcı> <kullanıcı>   94 Dec  8 09:00 /home/<kullanıcı>/.ssh/ocp-lab.pub
Filesystem      Size  Used Avail Use% Mounted on
/dev/sdb        196G  1.5G  195G   1% /var/lib/libvirt/sno
```

## Uyumlu Ortamlar

| Ortam | Yapılabilen adımlar | Kısıt | Durum |
|---|---|---|---|
| `ENV-04 (GCP VM)` A seçeneği (`n2-standard-8`, SNO'ya 6 vCPU / 24 GiB) | Tamamı | SNO asgarisini (4 vCPU / 16 GB / 120 GB) karşılar, ABI önerisinin (8 vCPU) altındadır. Ön doğrulamayı geçip kurulumu bitirdiği **doğrulanmalı** (ENV-04, K-I8). İç içe sanallaştırma üzerinde çalışır; bu yapılandırma Red Hat tarafından desteklenmez, yalnızca lab amaçlıdır | DOCUMENTED |
| `ENV-04 (GCP VM)` B seçeneği (`n2-standard-16`, 8 vCPU / 32 GiB) | Tamamı | Saatlik ücret daha yüksek. Ücretsiz deneme projesinde 16 vCPU'luk kotanın tamamını kullanır | DOCUMENTED |
| `ENV-07 (tek host)` | Tamamı (tek node'u host'ta bir sanal makine olarak açarsınız) | Host'ta en az 8 boş vCPU ve 16–24 GiB boş bellek | DOCUMENTED |
| `ENV-08` (fiziksel) | Tamamı, tek bir fiziksel sunucuda | ISO'yu BMC sanal medyası veya USB ile takarsınız (ders notu 5.4); `macAddress`, `name` ve `rootDeviceHints` kendi sunucunuza göre değişir | DOCUMENTED |
| Kendi bilgisayarınız (Linux x86-64) | Adım 1–4 (`openshift-install` ve `nmstatectl` kuruluysa ISO üretimi dahil) | Açılış için yeterli KVM kaynağı gerekir. macOS'ta `agent create image` çalıştırılmaz (Linux istemcisi gerekir; **doğrulanmalı**) | DOCUMENTED (kısmi) |
| Pull secret yoksa (her ortam) | Adım 1 ve LAB-18-06 Adım 6'daki sahte değerli ön kontrol | ISO üretilemez, kurulum yapılamaz | DOCUMENTED (kısmi) |
| Developer Sandbox / OpenShift Local | — | Uygulanmaz: kendi cluster'ınızı kurmazsınız | NOT_APPLICABLE |

## Senaryo

Ege Tekstil'in bir şube deposunda tek bir sunucuya OpenShift kurulacak (uç konum, edge). Ana veri merkezindeki beş node'lu kurulumdan (LAB-18-08) önce ekip aynı aracı ve aynı dosya kalıbını tek node'da denemek istiyor. Böylece kurulum gününde dosyaların her satırının ne yaptığını bilecekler.

```mermaid
flowchart LR
    subgraph host["crc-host (helper rolü)"]
        D["DNS 192.168.100.10<br/>api/api-int/*.apps.sno → .30"]
        N["NTP 192.168.100.10"]
        I["openshift-install<br/>~/ocp-install/sno"]
    end
    I -- "agent create image" --> ISO["agent.x86_64.iso"]
    ISO -- "CD olarak takılır" --> S["sno0 · 192.168.100.30<br/>rendezvous host = tek control plane"]
    S -- "DNS, NTP" --> D
    S -- "DNS, NTP" --> N
    I -- "wait-for (6443)" --> S
```

Oluşturulacaklar: `~/ocp-install/sno/` (repo dışında, `700`) ve `~/ocp-install/backup/`; agent ISO'su; `/var/lib/libvirt/sno/` altında 120 GiB'lık sanal disk; `sno0` sanal makinesi; tek node'lu `sno` cluster'ı. Sırlar: pull secret yerleştirilmiş `install-config.yaml` (ve yedeği), ISO, `auth/`.

## Adımlar

### Adım 0 — Ortam ve zaman penceresi

```bash
crc status 2>/dev/null | head -n 2
nproc
free -g
sudo virsh list --all
dig @192.168.100.10 api.sno.lab.example.com +short
getent hosts api.sno.lab.example.com
```

**Açıklama:**

- `crc status`: OpenShift Local çalışıyorsa `crc stop` ile durdurun; SNO ile aynı anda çalışmaz (bellek ve portlar).
- `nproc` ve `free -g`: A seçeneğinde 8 vCPU ve ~31 GiB görmelisiniz. Kullanılabilir (`available`) bellek SNO'ya vereceğiniz 24 GiB'tan fazla olmalı.
- `virsh list --all`: Çalışan başka sanal makine olmamalı. LAB-18-05'in test sanal makineleri silinmiş olmalı.
- `dig @192.168.100.10 …`: Helper DNS'i SNO kaydını veriyor mu? `192.168.100.30` beklenir.
- `getent hosts …`: `crc-host`'un kendisi bu adı çözebiliyor mu? `wait-for` ve `oc` bu yolu kullanır. Yol A'da helper DNS'iyle, Yol B'de `/etc/hosts` ile çözülür.

**Zaman penceresi** ([ENV-04 Faz G.1](../../../environments/ENV-04-local-sno/gcp-vm.md#g1-zaman-penceresini-kontrol-edin)): `crc-host` en fazla 8 saat çalışacak şekilde ayarlıdır ve gece otomatik durur. Süre dolarsa Google VM'i durdurur ve kurulum yarıda kalır. Kuruluma en az 3 saatlik pencere kalmışken başlayın. Emin değilseniz VM'i durdurup yeniden başlatın.

Toplu helper kontrolü:

```bash
cd ~/openshift/scripts/m18
sudo ./preflight-baremetal.sh --local --zone "$(cat ~/m18-fw-zone.txt 2>/dev/null || echo libvirt)" --topology sno | tail -n 1
```

**Açıklama:** LAB-18-06'daki betik, bu kez SNO planıyla çalışır. `--zone`, LAB-18-03'te kaydettiğiniz bölgeyi okur; dosya yoksa `libvirt` kullanılır. Son satırda `0 failed` beklenir. Yol B'de httpd kurmadıysanız "6. HTTP file server" FAIL verir; SNO kurulumu httpd'ye ihtiyaç duymaz (ENV-04 Faz E doğrulaması).

### Adım 1 — İki dosyayı satır satır okuyun

```bash
F=~/openshift/modules/M18-cluster-installation-bare-metal/labs/files
grep -vE '^\s*(#|$)' "$F/lab-18-07/install-config.sno.yaml"
grep -vE '^\s*(#|$)' "$F/lab-18-07/agent-config.sno.yaml"
```

**Açıklama:** Yorumları gizleyerek okursunuz; dosya başlıklarındaki notları ayrıca okuyun.

**`install-config.yaml` — cluster'ın kendisi:**

| Alan | Değer | Anlamı |
|---|---|---|
| `apiVersion: v1` | — | `InstallConfig` biçim sürümü |
| `baseDomain` | `lab.example.com` | Temel alan adı. Cluster adlarının hepsi `<ad>.<baseDomain>` altında olur |
| `metadata.name` | `sno` | Cluster adı. DNS kayıtları `api.sno.lab.example.com` biçiminde **bu adla** yazıldı (LAB-18-02) |
| `compute[0].replicas` | `0` | Worker sayısı. Installer kuruluma başlamadan önce bu kadar worker'ın kaydolmasını bekler; SNO'da sıfır |
| `controlPlane.replicas` | `1` | Control plane sayısı = etcd üye sayısı. SNO'da bir |
| `architecture: amd64`, `hyperthreading: Enabled` | — | İşlemci mimarisi ve eşzamanlı çoklu iş parçacığı |
| `networking.networkType` | `OVNKubernetes` | Ağ eklentisi. `platform: none` ile zorunlu |
| `clusterNetwork` | `10.128.0.0/14`, `hostPrefix: 23` | Pod adres bloğu; her node'a `/23` dilimi düşer (M16) |
| `serviceNetwork` | `172.30.0.0/16` | Service adres bloğu |
| `machineNetwork` | `192.168.100.0/24` | Node'ların gerçek ağı. Node IP'sini içermeli, `10.88.0.0/16` (Podman) ile çakışmamalı |
| `platform: none: {}` | — | Altyapıyla bütünleşme yok. SNO için zorunlu. Yük dengeleyici gerekmez; `api` ve `*.apps` doğrudan node'u gösterir |
| `pullSecret` | yer tutucu | Red Hat kayıtlarından imaj çekme kimliği (Adım 2'de yerleşir) |
| `sshKey` | yer tutucu | `core` kullanıcısına eklenecek **genel** anahtar; kurulum sırasında ve sonrasında node'a SSH için |

**`agent-config.yaml` — makineler ve ağları:**

| Alan | Değer | Anlamı |
|---|---|---|
| `apiVersion: v1beta1`, `kind: AgentConfig` | — | Installer'ın kullandığı sürüm; bazı belge örnekleri hâlâ `v1alpha1` gösterir |
| `metadata.name` | `sno` | Belgeye göre yok sayılır; cluster adı `install-config.yaml`'dan gelir. Okunabilirlik için aynı yazılır |
| `rendezvousIP` | `192.168.100.30` | Assisted Service'in çalışacağı host'un (node 0) IP'si. SNO'da node'un kendisi |
| `additionalNTPSources` | `192.168.100.10` | Her host'un chrony yapılandırmasına eklenecek NTP sunucusu (LAB-18-03) |
| `hosts[0].hostname` | `sno0` | Node adı. Ters DNS kaydıyla (`30 → sno0.sno.lab.example.com`) uyumlu |
| `hosts[0].role` | `master` | `master` veya `worker` |
| `interfaces[].name` + `macAddress` | `enp1s0`, `52:54:00:00:64:30` | MAC'ten arayüz adına eşleme. Host'u MAC'iyle tanır; aşağıdaki NMState bloğu bu adı kullanır. Gerçek aygıt adıyla aynı olması gerekmez |
| `rootDeviceHints.deviceName` | `/dev/vda` | RHCOS'un yazılacağı disk. Sanal makinede virtio disk; fiziksel sunucuda `serialNumber`, `wwn` gibi daha kararlı ipuçları tercih edilir |
| `networkConfig` | NMState | Host'un ağ yapılandırması (statik IP, `prefix-length: 24`, DNS `192.168.100.10`, varsayılan rota `192.168.100.1`). ISO üretilirken `nmstatectl` ile denetlenir |

> **Not — Neden DHCP yok?** `ocp-lab` ağında DHCP sunucusu yoktur (ENV-04 Faz D). Node, adresini ISO'ya gömülü NMState bloğundan alır. Bu yüzden `virt-install`'daki MAC adresi bu dosyadakiyle **birebir aynı** olmalıdır. Aynı değilse host kendini tanıyamaz ve statik adres uygulanmaz.

Sınıfta veya kendi notunuzda yanıtlayın: "Bu iki dosyada, LAB-18-08'in beş node'lu kurulumunda değişecek satırlar hangileri?" Yanıtı Adım 9'da karşılaştıracaksınız.

### Adım 2 — Kurulum dizini ve sırlar

Kurulum dizini **repo dışında** ve yalnızca size açık olmalıdır:

```bash
mkdir -p ~/ocp-install/sno ~/ocp-install/backup
chmod 700 ~/ocp-install ~/ocp-install/sno ~/ocp-install/backup
cp "$F/lab-18-07/install-config.sno.yaml" ~/ocp-install/sno/install-config.yaml
cp "$F/lab-18-07/agent-config.sno.yaml" ~/ocp-install/sno/agent-config.yaml
```

**Açıklama:**

- `chmod 700`: Dizinlere yalnızca siz girebilirsiniz. Birazdan içlerine pull secret, ISO ve cluster-admin kimliği girecek.
- `cp …sno.yaml …/install-config.yaml`: Installer dosya adlarını sabit bekler: `install-config.yaml` ve `agent-config.yaml`.
- `agent-config.sno.yaml` bu ortama göre yazılmıştır (MAC `52:54:00:00:64:30`, NIC `enp1s0`, disk `/dev/vda`). ENV-04'te değiştirmeniz gerekmez. ENV-08'de kendi sunucunuzun değerlerini yazın.

**Pull secret'ınız yoksa burada durun.** Adım 3'ün statik denetimini LAB-18-06 Adım 6'daki gibi sahte değerlerle yapabilirsiniz. Gerisi pull secret ister.

Yer tutucuları, içerikleri ekrana basmadan doldurun (ENV-04 Faz F ve ENV-08 Faz F.2 ile aynı komut):

```bash
python3 - ~/ocp-install/sno/install-config.yaml ~/pull-secret.txt ~/.ssh/ocp-lab.pub <<'EOF'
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
chmod 600 ~/ocp-install/sno/*.yaml
cp -p ~/ocp-install/sno/install-config.yaml ~/ocp-install/sno/agent-config.yaml ~/ocp-install/backup/
ls -l ~/ocp-install/sno ~/ocp-install/backup
```

**Açıklama:**

- `python3 - DOSYA… <<'EOF'`: Python programını standart girdiden okur (`-`) ve üç dosya yolunu argüman olarak alır. Program pull secret'ı ve genel anahtarı okuyup yer tutucuların yerine yazar; hiçbir sırrı ekrana basmaz. `sed` kullanılmaz, çünkü pull secret JSON'u `sed`'in özel karakterlerini içerir ve komut satırına yazılan sır kabuk geçmişine düşebilir.
- `.strip()`: Dosya sonundaki satır sonunu atar; tek tırnaklı YAML değeri tek satır kalır.
- `sys.exit(…)`: Yer tutucular yoksa (dosya zaten düzenlenmişse) durur; iki kez çalıştırmak dosyayı bozmaz.
- `chmod 600`: Dosyaları yalnızca siz okuyabilirsiniz.
- `cp -p … backup/`: Yedek. `agent create image` iki girdi dosyasını **siler**; yeniden ISO üretmek için yedek gerekir. Yedek de pull secret içerir ve aynı gizlilikte tutulur.

**Örnek çıktı:**

```text
install-config.yaml updated
/home/<kullanıcı>/ocp-install/backup:
-rw-------. 1 <kullanıcı> <kullanıcı> 1663 Dec  8 09:10 agent-config.yaml
-rw-------. 1 <kullanıcı> <kullanıcı> 4523 Dec  8 09:10 install-config.yaml
/home/<kullanıcı>/ocp-install/sno:
-rw-------. 1 <kullanıcı> <kullanıcı> 1663 Dec  8 09:10 agent-config.yaml
-rw-------. 1 <kullanıcı> <kullanıcı> 4523 Dec  8 09:10 install-config.yaml
```

### Adım 3 — Ön kontrol (kurulum dizini)

```bash
~/openshift/scripts/m18/preflight-baremetal.sh --topology sno --install-dir ~/ocp-install/sno | sed -n '/8. Install/,/9. Address/p'
~/openshift/scripts/m18/preflight-baremetal.sh --topology sno --check-free-ips | sed -n '/9. Address/,$p'
```

**Açıklama:**

- `--install-dir`: Dizinin repo dışında olduğunu, yer tutucuların değiştirildiğini, cluster adını ve `baseDomain`'i, Podman ağı çakışmasını, dosya izinlerini, `AgentConfig` sürümünü (`v1beta1`) ve `rendezvousIP`'yi (`192.168.100.30`) denetler. Sırları basmaz.
- `--check-free-ips`: `192.168.100.30` henüz yanıt vermemelidir. Yanıt veriyorsa önceki bir `sno0` sanal makinesi hâlâ açıktır.

**Beklenen:** FAIL yok. Ayrıntılar için LAB-18-06 Adım 6.

### Adım 4 — ISO üretimi

```bash
openshift-install agent create image --dir ~/ocp-install/sno --log-level=info
ls -la ~/ocp-install/sno ~/ocp-install/sno/auth
```

**Açıklama:**

- `agent create image`: İki dosyayı okur ve denetler (NMState blokları için `nmstatectl` dahil). Ardından sürümün RHCOS ISO'sunu indirir veya önbellekten alır, yapılandırmayı içine gömer ve önyüklenebilir tek bir ISO üretir. İlk çalıştırmada indirme birkaç dakika sürebilir.
- `--dir`: Kurulum dizini. Bütün çıktılar buraya yazılır.
- `--log-level=info`: Ayrıntı düzeyi (`debug`, `info`, `warn`, `error`). Sorun giderirken `debug` kullanın.
- `ls -la`: Ne değişti? `install-config.yaml` ve `agent-config.yaml` **yok** (tüketildi). `agent.x86_64.iso` geldi. `auth/` altında `kubeconfig` ve `kubeadmin-password` oluştu. Gizli `.openshift_install.log` (kayıt) ve `.openshift_install_state.json` (installer durumu) dosyaları da burada.

**Örnek çıktı (kısaltılmış, doğrulanmadı):**

```text
INFO Configuration has 1 master replicas and 0 worker replicas
INFO The rendezvous host IP (node0 IP) is 192.168.100.30
INFO Extracting base ISO from release payload
INFO Base ISO obtained from release and cached at [/home/<kullanıcı>/.cache/agent/image_cache/coreos-x86_64.iso]
INFO Consuming Install Config from target directory
INFO Consuming Agent Config from target directory
INFO Generated ISO at /home/<kullanıcı>/ocp-install/sno/agent.x86_64.iso
total 1234567
drwx------. 3 <kullanıcı> <kullanıcı>       4096 Dec  8 09:20 .
-rw-r--r--. 1 <kullanıcı> <kullanıcı> 1234567890 Dec  8 09:20 agent.x86_64.iso
drwxr-x---. 2 <kullanıcı> <kullanıcı>       4096 Dec  8 09:20 auth
-rw-r--r--. 1 <kullanıcı> <kullanıcı>      45678 Dec  8 09:20 .openshift_install.log
-rw-r--r--. 1 <kullanıcı> <kullanıcı>     234567 Dec  8 09:20 .openshift_install_state.json
...
-rw-r-----. 1 <kullanıcı> <kullanıcı>         23 Dec  8 09:20 kubeadmin-password
-rw-r-----. 1 <kullanıcı> <kullanıcı>      12345 Dec  8 09:20 kubeconfig
```

İleti metinleri, önbellek yolu ve dosya boyutları sürüme göre değişir; kendi çıktınızı not edin.

İzinleri sıkılaştırın:

```bash
chmod 600 ~/ocp-install/sno/agent.x86_64.iso ~/ocp-install/sno/auth/* ~/ocp-install/sno/.openshift_install.log
ls -l ~/ocp-install/sno/.openshift_install.log
```

**Açıklama:** Installer log dosyasını varsayılan `umask` ile (çoğunlukla `-rw-r--r--`) oluşturur. Adım 7'deki `agent wait-for install-complete` komutu `kubeadmin` parolasını bu dosyaya da yazacağı için izni şimdi `600` yapın; installer dosyaya ekleme yaptığında izin değişmez. Beklenen: satırın başı `-rw-------`.

> **Uyarı — ISO bir sırdır ve zamana bağlıdır:** ISO, pull secret'ı ve cluster sertifikalarını taşır. Ders notu 5.6'daki 24 saat kuralı UPI'nin Ignition dosyaları için belgelidir; agent ISO'sunun kullanım penceresi hedef sürüm için **doğrulanmalı**. ISO'yu kuruluma başlayacağınız oturumda üretin. Yarın kuracaksanız bugün üretmeyin.

ISO'yu sanal makine diskinin bulunduğu dizine kopyalayın:

```bash
sudo cp ~/ocp-install/sno/agent.x86_64.iso /var/lib/libvirt/sno/sno-agent.iso
sudo restorecon -v /var/lib/libvirt/sno/sno-agent.iso
ls -lZ /var/lib/libvirt/sno/
```

**Açıklama:** libvirt'in QEMU süreci yalnızca uygun SELinux türündeki dosyaları açabilir. `/var/lib/libvirt/sno` için ENV-04 Faz B'de bir `semanage fcontext` kuralı eklendi; `restorecon` bu kuralı ISO'ya uygular.

### Adım 5 — Sanal makineyi açın

[ENV-04 Faz G.2](../../../environments/ENV-04-local-sno/gcp-vm.md#g2-sanal-makineyi-oluşturun)'deki komut (A seçeneği). Bayrakların tam açıklaması oradadır.

```bash
sudo virt-install \
  --name sno0 \
  --memory 24576 \
  --vcpus 6 \
  --cpu host-passthrough \
  --osinfo rhel9.0 \
  --disk path=/var/lib/libvirt/sno/sno0.qcow2,size=120,format=qcow2,bus=virtio \
  --disk path=/var/lib/libvirt/sno/sno-agent.iso,device=cdrom,bus=sata \
  --network network=ocp-lab,mac=52:54:00:00:64:30,model=virtio \
  --boot hd,cdrom \
  --graphics vnc,listen=127.0.0.1 \
  --noautoconsole
date +%T
```

**Açıklama (özet):**

- `--memory 24576 --vcpus 6`: 24 GiB, 6 vCPU. B seçeneğinde `--memory 32768 --vcpus 8`.
- `--cpu host-passthrough`: Host CPU özelliklerini sanal makineye geçirir. RHCOS'un istediği işlemci özellik düzeyi (x86-64-v2/v3) böylece görünür.
- İlk `--disk`: 120 GiB'lık seyrek (sparse) qcow2, sanal makinede `/dev/vda` olur (`rootDeviceHints`).
- İkinci `--disk … device=cdrom`: ISO, CD olarak.
- `--network …mac=52:54:00:00:64:30`: `agent-config.yaml` ile **aynı** MAC.
- `--boot hd,cdrom`: Disk boşken CD'den açılır. RHCOS diske yazıldıktan sonra yeniden başlatmada diskten açılır.
- `--osinfo rhel9.0`: 5.0'ın RHCOS 10 tabanı için `rhel10.0` değerinin daha uygun olup olmadığı **doğrulanmalı** (`virt-install --osinfo list | grep rhel`).
- `date +%T`: Başlangıç saati. Süreleri not edeceksiniz.

### Adım 6 — Kurulumu içeriden izleyin

**Terminal 1 — installer'ın gözünden:**

```bash
openshift-install agent wait-for bootstrap-complete --dir ~/ocp-install/sno --log-level=info
```

**Açıklama:** Komut önce rendezvous host'taki Assisted Service'e (`192.168.100.30:8090`) bağlanır ve host'un keşfini, doğrulamalarını ve kurulum ilerlemesini yazar. Rendezvous host diske yazıp yeniden başladıktan sonra Kubernetes API'sini (`api.sno.lab.example.com:6443`) izler. Bootstrap bitince döner. Bu sırada terminali kapatmayın. Kapanırsa komutu yeniden çalıştırmanız yeterlidir, kurulum etkilenmez.

**Örnek çıktı (kısaltılmış, ileti metinleri sürüme göre değişir, doğrulanmadı):**

```text
INFO Waiting for cluster install to initialize. Sleeping for 30 seconds
INFO Cluster is not ready for install. Check validations
INFO Host sno0: Successfully registered
INFO Cluster validation: All hosts in the cluster are ready to install.
INFO Cluster is ready for install
INFO Host sno0: updated status from known to preparing-for-installation (Host finished successfully to prepare for installation)
INFO Host sno0: updated status from preparing-successful to installing (Installation is in progress)
INFO Host: sno0, reached installation stage Writing image to disk: 100%
INFO Host: sno0, reached installation stage Rebooting
INFO Bootstrap Kube API Initialized
INFO Bootstrap configMap status is complete
INFO cluster bootstrap is complete
```

**Terminal 2 — rendezvous host'un içinden.** Sanal makine birkaç dakika içinde canlı ortamla açılır ve `192.168.100.30` adresini alır:

```bash
until ping -c 1 -W 1 192.168.100.30 >/dev/null; do sleep 5; done; date +%T
ssh -i ~/.ssh/ocp-lab -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null core@192.168.100.30
```

**Açıklama:**

- `until … ping …`: Adres yanıt verene kadar 5 saniyede bir dener; sonra saati yazar. Yanıt geliyorsa statik ağ yapılandırması (NMState) MAC eşleşmesiyle uygulanmış demektir.
- `ssh -i ~/.ssh/ocp-lab core@…`: ISO, `install-config.yaml`'daki genel anahtarı `core` kullanıcısına ekler.
- `-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null`: Canlı ortam ile diske kurulan sistem farklı SSH host anahtarları kullanır. Bu seçenekler yalnızca bu lab ağında, uyarıyı önlemek için kullanılır. Üretimde host anahtarlarını doğrulayın.

Canlı ortamın içinde (`core@sno0` istemi):

```bash
sudo systemctl list-units --all 'node-zero*' 'assisted-service*' 'agent*' 'start-cluster-installation*' --no-pager
sudo journalctl -u assisted-service --no-pager | tail -n 20
chronyc sources
```

**Açıklama:**

- `systemctl list-units --all '<desen>'…`: Ders notu 5.5'te adı geçen birimleri listeler. `node-zero.service` bu host'un rendezvous host olduğunu belirler. `assisted-service.service` Assisted Service container'ını çalıştırır. `agent.service` keşif ajanıdır. `start-cluster-installation.service` beklenen host sayısı gelince kurulumu başlatır. Hangi birimin `active`, hangisinin `exited` olduğunu not edin.
- `journalctl -u assisted-service`: Assisted Service'in kaydı. Doğrulama ve durum geçişlerini burada da görürsünüz. Canlı izlemek için `-f` ekleyin, `Ctrl+C` ile çıkın.
- `chronyc sources`: Canlı ortamın saat kaynakları. `192.168.100.10` görünmelidir (`additionalNTPSources`). Saat farkı, doğrulamaların reddettiği ilk şeylerden biridir.

**Örnek çıktı (kısaltılmış, doğrulanmadı):**

```text
  UNIT                                 LOAD   ACTIVE   SUB     DESCRIPTION
  agent.service                        loaded active   running Assisted Installer agent
  assisted-service.service             loaded active   running Assisted Service container
  node-zero.service                    loaded inactive dead    Identify node zero to run assisted-service on
  start-cluster-installation.service   loaded active   exited  Service that starts cluster installation
...
MS Name/IP address         Stratum Poll Reach LastRx Last sample
===============================================================================
^* 192.168.100.10                3   6    17    12    -25us[  -40us] +/-  1ms
```

Rendezvous host diske yazıp yeniden başladığında SSH bağlantınız kopar; bu beklenen davranıştır. Diskten açılan sistemde bu birimler artık yoktur. Bundan sonra kurulumu Terminal 1'den ve `oc` ile izlersiniz.

**İsteğe bağlı — konsol (TUI):** Sanal makinenin ekranında ajan konsol uygulaması (TUI) çalışır ve release image'ın çekilebildiğini denetler. Görmek için `sudo virsh domdisplay sno0` adresine SSH tüneliyle bağlanın. Belgeye göre TUI ile etkileşime girerseniz (ör. ağ ekranını açarsanız) kurulumun sürmesi için elle çıkmanız gerekir. İzlemek dışında dokunmayın.

**Kaynak izleme (Terminal 3, isteğe bağlı):**

```bash
watch -n 30 'free -g | head -n 2; sudo virsh domstate sno0; df -h /var/lib/libvirt/sno | tail -n 1'
```

**Açıklama:** Her 30 saniyede bir host belleğini, sanal makinenin durumunu ve veri diskinin doluluğunu gösterir. `Ctrl+C` ile çıkın. Host belleği tükenirse sanal makine yavaşlar veya kapanır.

### Adım 7 — Kurulumun bitişi

Terminal 1'de bootstrap tamamlanınca:

```bash
date +%T
openshift-install agent wait-for install-complete --dir ~/ocp-install/sno --log-level=info
date +%T
```

**Açıklama:** Bütün ClusterOperator'lar hazır olana kadar bekler. Sonunda `kubeconfig` yolunu, Console adresini ve `kubeadmin` kullanıcısının parolasını yazar.

> **Uyarı — Parola ekrana basılır:** Son satırlardan biri `kubeadmin` parolasını açık metin olarak içerir. Aynı satır `.openshift_install.log` dosyasına da yazılır; bu davranışı kapatan bir seçenek yoktur. Bu terminalin ekran görüntüsünü almayın, çıktıyı not dosyalarına kopyalamayın. Parola zaten `auth/kubeadmin-password` dosyasındadır. Log dosyasını sır olarak saklayın (`chmod 600`, Adım 4); destek kaydına yalnızca maskelenmiş kopyasını ekleyin (ders notu 5.12).

**Örnek çıktı (parola maskelendi, doğrulanmadı):**

```text
INFO Bootstrap Kube API Initialized
INFO Cluster is installed
INFO Install complete!
INFO To access the cluster as the system:admin user when using 'oc', run
INFO     export KUBECONFIG=/home/<kullanıcı>/ocp-install/sno/auth/kubeconfig
INFO Access the OpenShift web-console here: https://console-openshift-console.apps.sno.lab.example.com
INFO Login to the console with user: "kubeadmin", and password: "*****-*****-*****-*****"
```

Üç `date` çıktısıyla (Adım 5, bootstrap sonu, kurulum sonu) aşama sürelerini hesaplayın ve `instructor/field-notes.md`'ye yazın.

### Adım 8 — Doğrulama

```bash
export KUBECONFIG=~/ocp-install/sno/auth/kubeconfig
oc whoami
oc get nodes -o wide
oc get clusterversion
oc get clusteroperators
oc get csr
```

**Açıklama:**

- `export KUBECONFIG=…`: `oc` bu terminalde kurulumun ürettiği `system:admin` kimliğini (cluster-admin) kullanır. OpenShift Local'ın `oc`'u ile karışmaması için `command -v oc` ile yolu kontrol edin.
- `oc whoami`: `system:admin` yazmalı.
- `oc get nodes -o wide`: Tek node `sno0`, `Ready`, rolleri `control-plane,master,worker`. SNO'da tek node bütün rolleri taşır. `INTERNAL-IP` `192.168.100.30`, işletim sistemi RHCOS.
- `oc get clusterversion`: `AVAILABLE True`, `PROGRESSING False` ve kurduğunuz sürüm.
- `oc get clusteroperators`: Hepsi `AVAILABLE True`, `PROGRESSING False`, `DEGRADED False` olmalı.
- `oc get csr`: Agent-based'de kurulum sırasındaki CSR'ları ajan onaylar. Liste boş olmalı veya hepsi `Approved,Issued` olmalı (ders notu 5.6).

**Örnek çıktı (kısaltılmış, doğrulanmadı):**

```text
system:admin
NAME   STATUS   ROLES                         AGE   VERSION    INTERNAL-IP      OS-IMAGE
sno0   Ready    control-plane,master,worker   35m   v1.36.6    192.168.100.30   Red Hat Enterprise Linux CoreOS 10.2 …
NAME      VERSION   AVAILABLE   PROGRESSING   SINCE   STATUS
version   5.0.3     True        False         5m      Cluster version is 5.0.3
```

Toplu doğrulama:

```bash
~/openshift/scripts/m18/cluster-validate.sh --masters 1 --workers 0
echo "exit code: $?"
```

**Açıklama:** `--masters 1 --workers 0`: Tek node beklenir. Betik yalnızca okur; bulduğu sorunlar için düzeltme komutlarını önerir ama çalıştırmaz. Ayrıntılı kurulum sonrası kontrol listesi LAB-18-11'dedir.

Helper'ın gerçekten kullanıldığını kanıtlayın:

```bash
oc debug node/sno0 -- chroot /host chronyc sources
oc debug node/sno0 -- chroot /host cat /etc/resolv.conf
sudo chronyc clients
```

**Açıklama:**

- `oc debug node/sno0 -- chroot /host KOMUT`: Node üzerinde geçici bir hata ayıklama Pod'u açar ve komutu node'un kendi dosya sisteminde çalıştırır. Bu, node'a SSH olmadan bakmanın desteklenen yoludur.
- `chronyc sources` (node): `192.168.100.10` listede olmalı.
- `/etc/resolv.conf` (node): `nameserver 192.168.100.10` görünmeli.
- `sudo chronyc clients` (helper): Helper'ın NTP istemcileri listesinde `192.168.100.30` görünmelidir. Bu, LAB-18-03'teki NTP sunucusunun ve güvenlik duvarı kuralının dış bir istemci için çalıştığının kanıtıdır.

Temizlenmiş kanıtı saklayın:

```bash
mkdir -p ~/m18-evidence/LAB-18-07
{ openshift-install version | head -n 1; oc get nodes -o wide; oc get clusterversion; oc get co; ~/openshift/scripts/m18/cluster-validate.sh --masters 1 --workers 0; } 2>&1 \
  | sed -E 's/\x1b\[[0-9;]*m//g' > ~/m18-evidence/LAB-18-07/sno-validate.txt
grep -ciE 'password|BEGIN .*PRIVATE|"auths"' ~/m18-evidence/LAB-18-07/sno-validate.txt
```

**Açıklama:** Komutların çıktısını renk kodlarından temizleyip dosyaya yazar. Son satır sır taraması yapar: `0` olmalıdır. Dosya, sahibin gözden geçirmesinden sonra repodaki `evidence/LAB-18-07/` altına konur.

### Adım 9 — SNO'dan beş node'a (köprü)

LAB-18-08'de aynı aracı ve aynı dosya kalıbını beş node için kullanacaksınız. Adım 1'deki sorunun yanıtını karşılaştırın:

| Konu | SNO (bu lab) | HA, V2 (LAB-18-08) |
|---|---|---|
| `controlPlane.replicas` / `compute.replicas` | 1 / 0 | 3 / 2 |
| `platform` | `none` (zorunlu) | `none` (V2) veya `baremetal` + `apiVIPs`/`ingressVIPs` (V1) |
| `metadata.name`, kayıtlar | `sno`, `*.sno` → `.30` | `ocp`, `api`/`api-int`/`*.apps` → yük dengeleyici |
| Yük dengeleyici | Yok | HAProxy (LAB-18-04) veya VIP |
| `rendezvousIP` | Node'un kendisi | master0 (`192.168.100.11`) |
| `hosts` | 1 kayıt | 5 kayıt, her biri kendi MAC/NMState bloğuyla |
| Port 8090 | Yerel | Bütün host'lardan rendezvous host'a |
| Bootstrap | Kendi üzerinde (bootstrap-in-place) | Rendezvous host bootstrap'ı üstlenir, en son katılır |
| Komutlar | `agent create image`, `wait-for bootstrap-complete`, `wait-for install-complete` | Aynı |

Ders notunun 5.7 bölümüne geçin ve LAB-18-08'e başlayın.

## Sonuç Doğrulaması

- [ ] `oc get nodes` → `sno0` `Ready`; `oc get clusterversion` → `AVAILABLE True`, beklenen sürüm.
- [ ] `oc get co` → hepsi `True / False / False`.
- [ ] `cluster-validate.sh --masters 1 --workers 0` çıkış kodu `0`.
- [ ] Node, helper'ı NTP (`chronyc sources`) ve DNS (`/etc/resolv.conf`) kaynağı olarak kullanıyor; helper'ın `chronyc clients` listesinde `192.168.100.30` var.
- [ ] Kurulum sırasında rendezvous host'un birimlerini ve `assisted-service` kaydını gördünüz; aşama sürelerini not ettiniz.
- [ ] `~/m18-evidence/LAB-18-07/sno-validate.txt` var ve sır taraması `0`.
- [ ] Pull secret, ISO, `auth/` ve yedekler yalnızca `~/ocp-install/` altında, `700/600` izinli.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `agent create image`: `nmstatectl` bulunamadı veya NMState hatası | Araç yok ya da `networkConfig` bloğu geçersiz | `command -v nmstatectl`; hata iletisindeki alanı düzeltin, yedekten yeniden başlayın |
| `agent create image`: `install-config.yaml` bulunamadı | Dosyalar önceki bir çalıştırmada tüketildi | `cp -p ~/ocp-install/backup/*.yaml ~/ocp-install/sno/` |
| `ping 192.168.100.30` hiç yanıt vermiyor | MAC uyuşmuyor; statik ağ uygulanmadı | `sudo virsh domiflist sno0` ile MAC'i `agent-config.yaml` ile karşılaştırın; VNC konsolunda `ip -br addr`. Düzeltip ISO'yu yeniden üretin |
| TUI'de release image denetimi kırmızı | Node DNS'e veya internete ulaşamıyor | `dig @192.168.100.10 quay.io`; `libvirt` bölgesinde `dns`; `virsh net-dumpxml ocp-lab` içinde `forward mode='nat'` |
| `wait-for`: `Cluster validation` uyarıları (CPU, bellek, disk) | Sanal makine asgarinin altında | `--vcpus` ≥ 4, `--memory` ≥ 16384, disk ≥ 120 GiB; gerekirse ENV-04 B seçeneği |
| Doğrulamada saat uyarısı (NTP) | Node helper'dan saat alamıyor | LAB-18-03: `chronyd` sunucu, `allow` satırı, `libvirt` bölgesinde `ntp` |
| `wait-for`: `api.sno.lab.example.com` çözülemiyor | `crc-host`'ta ad çözümü yok | Yol A: LAB-18-02 Adım 7. Yol B: ENV-04 Faz E.3 (`/etc/hosts`) |
| `wait-for bootstrap-complete` zaman aşımı | Kaynak yetersizliği, imaj çekme, disk gecikmesi | `--log-level=debug` ile yeniden çalıştırın; `ssh core@192.168.100.30 agent-gather -O >agent-gather.tar.xz` (ders notu 5.12). Arşiv sır içerebilir, repoya koymayın |
| Kurulum ortasında VM durdu | 8 saatlik çalışma sınırı veya gece zamanlaması | Kurulum bozulmuş olabilir: Temizlik (sanal makine) + Adım 2'den yeniden başlayın; Adım 0'daki pencere kontrolü |
| `oc` başka bir cluster'a bağlanıyor | OpenShift Local'ın `oc`'u veya eski `KUBECONFIG` | `command -v oc`; `echo $KUBECONFIG`; `oc whoami --show-server` |
| `virt-install`: `Permission denied` (ISO) | SELinux bağlamı | `sudo restorecon -Rv /var/lib/libvirt/sno`; `ls -Z`. SELinux'u kapatmayın |

## Temizlik

Cluster'ı sonraki modüllerde (M19 ve sonrası) kullanacaksanız **silmeyin**. Düzgün kapatma ve açma için [ENV-04 Faz I](../../../environments/ENV-04-local-sno/gcp-vm.md#faz-i--açmakapama-disiplini)'yı izleyin. Kurulumdan sonraki ilk 24 saat içinde kapatmamaya çalışın (ders notu 5.6). Bu mümkün değilse sonraki açılışta bekleyen CSR'ları kontrol edin.

> **Uyarı — Yıkıcı adım:** Aşağıdaki komutlar `sno0` sanal makinesini, diskini ve kurulum dizinini **geri alınamaz** şekilde siler. Önce kanıtlarınızı ve notlarınızı alın.

Cluster'ı tamamen kaldırmak için:

```bash
sudo virsh destroy sno0 2>/dev/null
sudo virsh undefine sno0 --nvram --storage vda
sudo rm -f /var/lib/libvirt/sno/sno-agent.iso
shred -u ~/ocp-install/sno/auth/kubeadmin-password ~/ocp-install/sno/auth/kubeconfig ~/ocp-install/sno/.openshift_install.log ~/ocp-install/backup/install-config.yaml ~/ocp-install/backup/agent-config.yaml
rm -rf ~/ocp-install
rm -f ~/.cache/agent/image_cache/coreos-x86_64.iso
```

**Açıklama:**

- `virsh destroy` + `undefine --nvram --storage vda`: Sanal makineyi kapatır, tanımını ve yalnızca `vda` diskini siler (ENV-04 Faz J.1). ISO ayrıca silinir.
- `shred -u`: Sır dosyalarının üzerine yazıp siler. Kopyalama yazma (copy-on-write) dosya sistemlerinde ve bulut disklerinde tam garanti vermez; yine de iyi bir alışkanlıktır.
- `shred -u … .openshift_install.log`: Log dosyası `kubeadmin` parolasını içerdiği için diğer sırlar gibi üzerine yazılarak silinir.
- `rm -rf ~/ocp-install`: Kurulum dizinini (ISO kopyası, durum dosyası) siler.
- `rm -f ~/.cache/agent/image_cache/coreos-x86_64.iso`: Adım 4'te installer'ın indirip önbelleğe aldığı RHCOS ISO'sunu siler (1 GB'ın üzerinde; sır değildir). LAB-18-08 veya 09'u aynı makinede aynı sürümle yapacaksanız bu satırı atlayın; önbellek indirme süresini kısaltır.

**Temizliği doğrulama:**

```bash
sudo virsh list --all | grep -c sno0
ls /var/lib/libvirt/sno/
ls -d ~/ocp-install 2>/dev/null || echo "install dir removed"
ls ~/.cache/agent/image_cache/ 2>/dev/null
```

Beklenen: `0`; dizinde `sno0.qcow2` ve `sno-agent.iso` yok; `install dir removed`; son komut boş çıktı verir (önbelleği bilerek tuttuysanız `coreos-x86_64.iso` görünür).

Ağ, helper ayarları, veri diski ve makine tipini geri almak [ENV-04 Faz J.2–J.5](../../../environments/ENV-04-local-sno/gcp-vm.md#faz-j--temizlik)'in işidir. Helper labları (LAB-18-02..06) aynı VM'de sürecekse J.2'yi atlayın. **Veri diski VM durduğunda da ücretlenir**; modül bittiyse J.4'ü unutmayın. `crc-host`'u kullanmayacaksanız durdurun (ENV-01).

## Challenge

1. **Manifest'lerin içi:** Yedek dosyaları geçici bir dizine kopyalayın ve `openshift-install agent create cluster-manifests --dir <geçici-dizin>` çalıştırın. Çıkan dosyalardan hangisi `agent-config.yaml`'daki NMState bloğunu, hangisi `rendezvousIP`'yi, hangisi cluster adını taşır? Bir tabloyla eşleyin. Geçici dizin pull secret içerir; bitince güvenli şekilde silin.
2. **Hatayı önceden tahmin edin:** Yedeğin bir kopyasında `macAddress` değerini bir harf değiştirerek bozun. ISO üretilir mi? Üretilirse sanal makine açıldığında hangi belirtiyi görürsünüz ve hangi komutla teşhis edersiniz? Yalnızca yazılı yanıt; isterseniz kaynak varsa deneyin.
3. **`agent-gather` provası:** Kurulum sırasında (rendezvous host diske yazmadan önce) `ssh core@192.168.100.30 agent-gather -O >agent-gather.tar.xz` ile teşhis paketi alın. `tar tf` ile içeriğini listeleyin ve hangi dosyaların sır içerebileceğini işaretleyin. Paketi repoya koymayın.
4. **Minimal ISO:** `agent-config.yaml`'a `minimalISO: true` ekleyerek ikinci bir ISO üretin (yeni bir dizinde, yedekten). Boyutları karşılaştırın. Minimal ISO açılışta neyi nereden indirir ve bu, bağlantısız bir sahada neden önemlidir?

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Ders öncesi:** ENV-04 Faz A–E (veya Yol A için LAB-18-02/03) ders öncesinde tamamlanmış olmalı. Ders günü yalnızca Adım 1–9 yapılır. Öğrencilerden `crc-host`'u ders başında durdurup başlatmalarını isteyin; 8 saatlik pencere sıfırlanır. Pull secret'ı olmayan öğrenciler Adım 1–3'ü sahte değerlerle yapıp ekranınızı izler.
- **Zamanlama:** Adım 5'ten sonra ~60 dk bekleme vardır (tahmin). Bu sürede ders notunun 5.5–5.6 bölümlerini anlatın. Rendezvous host'un içine SSH ile girmeyi (Adım 6) canlı yapın, çünkü birimler yalnızca bu pencerede görünür. Kaçırırsanız bir sonraki kurulumda (LAB-18-08) gösterin.
- **Canlı demo:** Adım 4'ten önce ve sonra `ls -la` çıktısını yan yana gösterin; dosyaların "tüketildiğini" görmek kalıcı bir ders olur. Adım 6'da `systemctl list-units` ile `node-zero` → `assisted-service` → `start-cluster-installation` sırasını anlatın. Adım 8'de `chronyc clients` ile helper'ın gerçekten kullanıldığını kanıtlayın.
- **Vurgulanacak noktalar:** (1) MAC eşleşmesi her şeydir. (2) Kurulum dizini repo dışında, `600/700`; `.openshift_install.log` da parola içerir. (3) ISO bir sırdır ve zamana bağlıdır. (4) SNO'da yük dengeleyici yoktur. (5) Aynı komutlar beş node'da da geçerlidir.
- **Sınıfa sorular:** "`compute.replicas: 0` yazmasaydık installer ne beklerdi?" · "Rendezvous host diske yazınca `wait-for` neden kopmuyor?" · "`install-complete` çıktısı neden ekran görüntüsüne uygun değil?"
- **Takılma noktaları:** Yanlış `oc` (OpenShift Local'ınki); `KUBECONFIG`'in yeni terminalde kaybolması; 8 saatlik pencere; `crc stop` yapılmadan bellek yetmemesi; Python komutunun iki kez çalıştırılması (kendini korur); `--osinfo` uyarısı (bilgilendirme).
- **Ekran paylaşımı:** Adım 7'nin son satırı parolayı açık metin gösterir. Komut biterken projeksiyonu durdurun; parola sınıfa göründüyse bunu kayda geçirip cluster'ı ders sonunda silin veya `kubeadmin`'i kaldırın (LAB-18-11).
- **Ders sonrası:** Cluster sonraki derste kullanılacaksa ENV-04 Faz I ile düzgün kapattırın. Kullanılmayacaksa Temizlik + ENV-04 Faz J; `gcloud compute disks list` çıktısının boş olduğunu teslim alın.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08); cluster kurulumu provası yapılmadı |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: `crc-host`, ENV-04 A seçeneği) |
| Ürün sürümleri | OpenShift 5.0.3 (Kubernetes 1.36.6, RHCOS 10.2) veya 4.22.24 (Kubernetes 1.35.10, RHCOS 9.8); RHEL 10.3 host |
| Kanıt | — (`evidence/LAB-18-07/` henüz yok) |
| Statik kontrol | Dosya alanları ve kurallar `openshift-docs` (`installation-bare-metal-agent-installer-config-yaml.adoc`, `agent-configuration-parameters.adoc`, `agent-host-roles.adoc`, `agent-install-ipi-install-root-device-hints.adoc`, `agent-install-networking.adoc`, `understanding-agent-install.adoc`, `installing-ocp-agent-boot.adoc`, `installing-ocp-agent-tui.adoc`, `installing-ocp-agent-verify.adoc`, `installing-ocp-agent-gather-log.adoc`; `enterprise-4.22` ve `enterprise-5.0`) ile; birim adları `openshift/installer` `data/data/agent/systemd/units/` (`release-4.22`, `release-5.0`) ile karşılaştırıldı; kurs dosyaları okundu. Komutlar çalıştırılmadı. |
| Açık engeller | Pull secret gerekir (sahibinden bekleniyor). Gözlenmeli: A seçeneğinin (6 vCPU / 24 GiB) ön doğrulamayı geçmesi ve kurulum süresi (K-I8, T-139); `agent create image` ve `wait-for` ileti metinleri; ISO dosya adı, boyutu, önbellek yolu ve kullanım penceresi; canlı ortamdaki birimlerin durumları; virtio NIC'in `enp1s0` adı; `--osinfo` değeri; `oc get nodes` rol listesi; `chronyc clients` çıktısı; macOS'ta `agent create image` durumu |

## Kaynaklar

- `install-config.yaml` alanları ve SNO kuralları: `openshift-docs` → `modules/installation-bare-metal-agent-installer-config-yaml.adoc` — `enterprise-4.22`, `enterprise-5.0`, 2026-12-08
- `AgentConfig` parametreleri (`rendezvousIP`, `additionalNTPSources`, `hosts`, `minimalISO`, `bootArtifactsBaseURL`): `modules/agent-configuration-parameters.adoc`; host rolleri: `modules/agent-host-roles.adoc`; kök disk ipuçları: `modules/agent-install-ipi-install-root-device-hints.adoc` — 2026-12-08
- Ağ gereksinimleri (8090, `10.88.0.0/16`): `modules/agent-install-networking.adoc` — 2026-12-08
- Akış, açılış, TUI, izleme, log toplama: `modules/understanding-agent-install.adoc`, `installing-ocp-agent-boot.adoc`, `installing-ocp-agent-tui.adoc`, `installing-ocp-agent-verify.adoc`, `installing-ocp-agent-gather-log.adoc` — 2026-12-08
- Rendezvous host birimleri: `openshift/installer`, `data/data/agent/systemd/units/` — `release-4.22`, `release-5.0`, 2026-12-08
- SNO gereksinimleri: `modules/install-sno-requirements-for-installing-on-a-single-node.adoc` — 2026-12-08
- Ortam: [`environments/ENV-04-local-sno/gcp-vm.md`](../../../environments/ENV-04-local-sno/gcp-vm.md) (Faz A–J); kurs dosyaları: `labs/files/lab-18-07/`; betikler: `scripts/m18/preflight-baremetal.sh`, `cluster-validate.sh`
