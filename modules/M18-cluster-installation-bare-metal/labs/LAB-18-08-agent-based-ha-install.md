# LAB-18-08 — 3 Control Plane + 2 Worker: Agent-based Installer ile Kurulum

Bu labda, LAB-18-02..06'da kurduğunuz ve doğruladığınız RHEL 10 helper'ı kullanarak beş makineli (3 control plane + 2 worker) bir OpenShift cluster'ını Agent-based Installer (ABI) ile kurarsınız: plan değerlerini `install-config.yaml` ve `agent-config.yaml` dosyalarına eşler, kurulum dizinini sır kurallarına uygun hazırlar, agent ISO'sunu üretir, makineleri bu ISO ile açar, kurulumu iki aşamada izler ve ilk erişimi doğrularsınız. Ana ağ varyantı V2'dir (helper'daki HAProxy); V1 (VIP) farkını kâğıt üzerinde incelersiniz.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 |
| **Süre** | ~180 dk (bunun ~75 dakikası kurulum beklemesi; tahmin, ölçülmedi) |
| **Uyumlu ortamlar** | ENV-08 (fiziksel sunucular) · `ENV-07 (tek host)` (deneysel) |
| **Gerekli yetki** | Helper'da `sudo` yetkili normal kullanıcı; ENV-07'de host'ta `sudo` (libvirt); ENV-08'de sunucuların BMC/konsol erişimi; kurulumdan sonra `kubeadmin` (cluster-admin) |
| **Öğrenci başına ortam** | Paylaşılamaz: bir helper + beş makine. Sınıfta genellikle eğitmen kurar, öğrenciler izler ve dosya hazırlığını kendi helper'larında yapar |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu ve donanım:** Bu lab ENV-08 (fiziksel sunucular) veya `ENV-07 (tek host)` donanımı ister. Kursun sahibi bu ortamı **henüz kurmadı**; ileride kuracak. Bugün yapılabilecek kısım: Adım 1–3 (dosya hazırlığı ve statik kontrol) herhangi bir RHEL 10 helper'da; Adım 4–5 (manifest önizlemesi ve ISO üretimi) pull secret ile. Adım 6 ve sonrası donanım bekler. Bu labdaki bütün çıktılar **örnek çıktıdır**; resmî belgedeki örneklerden alınanlar ayrıca belirtilmiştir.

> **Uyarı — Sırlar:** Pull secret, doldurulmuş `install-config.yaml`, yedekleri, agent ISO'su, `auth/` dizini (`kubeconfig`, `kubeadmin-password`) ve kurulum dizinindeki gizli durum dosyaları **hiçbir zaman** repoya, ekran görüntüsüne, sohbet kanalına veya `evidence/` altına girmez. Kurulum dizini repo dışındadır ve mod `700`'dür.

## Amaç

Bu lab sonunda:

- IP/DNS planınızdaki her değerin `install-config.yaml` ve `agent-config.yaml` içinde nereye karşılık geldiğini **açıklayabileceksiniz**.
- Kurulum dizinini sırları ekrana basmadan **hazırlayabilecek**, yedekleyip statik olarak **doğrulayabileceksiniz**.
- Agent ISO'sunu **üretebilecek** ve makineleri bu ISO ile doğru sayıda, doğru sırayla **açabileceksiniz**.
- Kurulumu `agent wait-for` komutlarıyla iki aşamada **izleyebilecek**, rendezvous host'un rolünü gözlemleyerek **açıklayabileceksiniz**.
- Kurulan cluster'a ilk erişimi **yapabilecek** ve temel sağlığını **doğrulayabileceksiniz**.
- V1 (VIP) ile V2 (HAProxy) varyantlarının farkını **karşılaştırabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Ön kontrol ~10 dk · Adım 1–2 ~20 dk · Adım 3 ~20 dk · Adım 4 ~10 dk (isteğe bağlı) · Adım 5 ~10 dk · Adım 6 ~15 dk · Adım 7–9 ~75 dk (çoğu bekleme) · Adım 10–11 ~15 dk · Adım 12 ~5 dk · Temizlik ~5 dk
- **Uzun bekleme:** Adım 8 ve 9. Kursta toplam ~75 dk planlandı; gerçek süre donanıma, disk hızına ve internet bağlantısına bağlıdır ve **ölçülmedi**. Beklerken ders notunun Agent-based akış bölümünü, `architecture.md` D13 ve D15'i okuyun; isterseniz LAB-18-14'ü (UPI referans turu) yapın.
- Süreler tahminidir.

## Ön Koşullar

- [ ] LAB-18-01 (kurulum planı), LAB-18-02 (DNS), LAB-18-03 (NTP, httpd, firewalld/SELinux), LAB-18-04 (HAProxy) ve LAB-18-06 (ön kontrol) tamamlandı; `preflight-baremetal.sh` sıfır hatayla geçiyor.
- [ ] LAB-18-07 (SNO köprü labı) önerilir: aynı akışı tek node'da görmüş olursunuz. Şart değildir.
- [ ] Ortam kılavuzu tamamlandı:
  - ENV-08: [`environments/ENV-08-physical-bare-metal/README.md`](../../../environments/ENV-08-physical-bare-metal/README.md) Faz A–E (donanım, ağ planı, abonelik, helper, kurulum öncesi doğrulama).
  - `ENV-07 (tek host)`: [`environments/ENV-07-three-node-compact/single-host-libvirt.md`](../../../environments/ENV-07-three-node-compact/single-host-libvirt.md) Faz A–C (host, `ocp-lab` ağı, helper sanal makinesi).
- [ ] Helper'da `openshift-install` ve `oc` kurulu; sürümleri hedef sürümle aynı (`versions.yaml`: 5.0.3 veya 4.22.24). İndirme yolu: LAB-16-02.
- [ ] Pull secret helper'da `~/pull-secret.txt`, mod `600`. SSH anahtar çifti `~/.ssh/ocp-lab` / `~/.ssh/ocp-lab.pub` (ENV-08 Faz C.4–C.5).
- [ ] Kurs reposu helper'da `~/openshift` altında (ENV-08 Faz D.4).
- [ ] OpenShift aboneliği veya deneme süresi etkin ve kurulum gününü kapsıyor (ENV-08 Faz C.3).
- [ ] Uzun komutlar için `tmux` önerilir (`tmux new -s m18`); SSH koparsa `tmux attach -t m18`.

**Ön kontrol (helper'da):**

```bash
REPO=~/openshift
cat /etc/redhat-release
openshift-install version
oc version --client
command -v nmstatectl
stat -c '%a %n' ~/pull-secret.txt
sudo "$REPO/scripts/m18/preflight-baremetal.sh" --topology ha --variant haproxy --local
```

**Açıklama:**

- `REPO=~/openshift`: Kurs reposunun yolu. Farklı bir yere klonladıysanız değeri düzeltin; aşağıdaki bütün komutlar bu değişkeni kullanır.
- `openshift-install version`: Kurulum programının sürümünü ve gömülü release image'ını yazar. Bu sürüm, kurulacak cluster'ın sürümüdür.
- `oc version --client`: İstemci sürümü; cluster sürümüyle aynı (veya bir alt sürüm yakın) olmalıdır.
- `command -v nmstatectl`: Agent-based Installer, `agent-config.yaml` içindeki statik ağ tanımlarını (NMState) ISO üretirken doğrular ve bunun için helper'da `nmstatectl` ister. Komut bir yol yazmazsa kurun: `sudo dnf install /usr/bin/nmstatectl` (resmî belgedeki yol; kurulum onayınızla).
- `stat -c '%a %n' ~/pull-secret.txt`: Pull secret dosyasının yalnızca iznini gösterir (`600` beklenir); içeriğini göstermez.
- `preflight-baremetal.sh --topology ha --variant haproxy --local`: LAB-18-06'daki ön kontrol. `--topology ha` 3 control plane + worker kayıtlarını, `--variant haproxy` helper'daki yük dengeleyiciyi (V2) sınar; `--local` helper'ın kendi servislerini (named, chronyd, httpd, haproxy, firewalld, SELinux) de kontrol eder. `sudo` ile çalıştırınca `haproxy -c` ve `firewall-cmd` kontrolleri de yapılır. Betik salt okunurdur.

**Örnek çıktı (son satırlar):**

```text
== Recursion ==
PASS  RR   quay.io resolves through 192.168.100.10 (nodes can reach public registries by name)
...
preflight-baremetal: 41 passed, 2 warnings, 0 failed
```

Sayılar örnektir. **`0 failed` görmeden devam etmeyin.** Kurulum öncesinde HAProxy arka uçlarının `DOWN` görünmesi beklenen bir uyarıdır (henüz node yok).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-08 — fiziksel sunucular (3 control plane + 2 worker + helper) | DOCUMENTED | Ana hedef. Sunucu başına asgari: control plane 4 çekirdek / 16 GB / 100 GB, worker 2 / 8 / 100; ABI önerisi 8 vCPU / 16 GB / 120 GB. etcd için SSD/NVMe (p99 fsync 10 ms). Donanım henüz kurulmadı |
| `ENV-07 (tek host)` — tek Linux host içinde libvirt sanal makineleri | DOCUMENTED | **Lab amaçlı — desteklenmiyor.** Agent-based belgesi, desteklenen bir sanallaştırma platformu dışında `platform: none` ile yapılan kurulumları "test edilmemiş platformlar" (untested platforms) kapsamında sayar; KVM sanal makineleri üretim için kullanılmaz. Host bir bulut VM'iyse iç içe sanallaştırma: **deneysel — desteklenmiyor**. Boyut: ENV-07 "Boyut hesabı" (HA için tahmini 24+ iş parçacığı, 96 GiB RAM) |
| `ENV-04 (GCP VM)` / crc-host | Uygulanmaz | Beş node'luk cluster sığmaz. Yalnızca Adım 1–5 (dosya + ISO üretimi) yapılabilir |
| ENV-00 Developer Sandbox, ENV-01 OpenShift Local | Uygulanmaz | Kurulum yetkisi ve donanım yok |

## Senaryo

Bir lojistik firmasının veri merkezinde altı sunucu sizi bekliyor: biri helper (RHEL 10; DNS, NTP, httpd, HAProxy), üçü control plane, ikisi worker. Ağ ekibi statik IP planını onayladı, DNS kayıtları helper'da hazır, ön kontrol temiz. Bugün kurulum günü: dosyaları hazırlayacak, ISO'yu üretecek, sunucuları açacak, kurulumu izleyecek ve akşam müşteriye "cluster ayakta" diyebilecek kanıtları toplayacaksınız.

```mermaid
flowchart LR
    P["Adım 1–2<br/>Plan → dosyalar"] --> D["Adım 3<br/>Kurulum dizini<br/>sırlar + yedek"]
    D --> M["Adım 4 (isteğe bağlı)<br/>cluster-manifests<br/>önizleme"]
    D --> I["Adım 5<br/>agent create image"]
    M -.-> I
    I --> B["Adım 6–7<br/>ISO ile açılış<br/>(master0 önce)"]
    B --> W1["Adım 8<br/>wait-for<br/>bootstrap-complete"]
    W1 --> W2["Adım 9<br/>wait-for<br/>install-complete"]
    W2 --> V["Adım 10–11<br/>İlk erişim,<br/>medyayı çıkarma"]
```

**Örnek değerler** (`labs/files/common/cluster.env.example`): cluster adı `ocp`, temel alan `lab.example.com`, makine ağı `192.168.100.0/24`, helper `192.168.100.10`, control plane `master0..2` = `.11–.13`, worker `worker0..1` = `.21–.22`, rendezvous host `master0` (`.11`).

Oluşturulacaklar: `~/m18/lab-18-08/` not dizini (sır içermez), `~/ocp-install/ocp/` kurulum dizini (gizli), `~/ocp-install/backup/` yedeği (gizli), agent ISO'su (gizli), beş node'luk cluster.

## Adımlar

### Adım 1 — Planı `install-config.yaml` alanlarına eşleyin

Önce kursun örnek dosyasını yorumsuz okuyun ve plan değerleriyle yan yana koyun.

```bash
mkdir -p ~/m18/lab-18-08
cd "$REPO/modules/M18-cluster-installation-bare-metal/labs/files"
grep -vE '^\s*(#|$)' lab-18-08/install-config.ha.yaml
grep -E '^(CLUSTER_NAME|BASE_DOMAIN|MACHINE_NETWORK|API_IP|APPS_IP)=' common/cluster.env.example
```

**Açıklama:**

- `grep -vE '^\s*(#|$)'`: Yorum (`#`) ve boş satırları gizler; yalnızca YAML'ın kendisini gösterir. Dosyanın baştaki yorum bloğunu da mutlaka bir kez okuyun: neden `platform: none` seçildiğini ve dosyanın nasıl kopyalanacağını anlatır.
- İkinci `grep`: `cluster.env.example` içindeki ilgili plan değerleri.

**Örnek çıktı (ilk komut, kısaltılmış):**

```text
apiVersion: v1
baseDomain: lab.example.com
metadata:
  name: ocp
compute:
  - name: worker
    ...
    replicas: 2
controlPlane:
  name: master
  ...
  replicas: 3
networking:
  networkType: OVNKubernetes
  ...
  machineNetwork:
    - cidr: 192.168.100.0/24
platform:
  none: {}
pullSecret: '<PULL_SECRET_JSON>'
sshKey: '<SSH_PUBLIC_KEY>'
```

Bu çıktı repodaki dosyanın içeriğidir.

**Alanların anlamı:**

| Alan | Değer | Neden önemli |
|---|---|---|
| `baseDomain` + `metadata.name` | `lab.example.com` + `ocp` | Bütün adlar bunlardan türer: `api.ocp.lab.example.com`, `api-int.ocp…`, `*.apps.ocp…`. DNS kayıtlarınız (LAB-18-02) bu adlarla birebir eşleşmelidir |
| `controlPlane.replicas` | `3` | etcd üye sayısı. Kuruluma **tam olarak** üç control plane makinesi katılmalıdır |
| `compute[0].replicas` | `2` | Kurulumun beklediği worker sayısı. Tam olarak iki worker açılmalıdır. Bir (1) worker desteklenen bir topoloji değildir; 0 (compact, LAB-18-09) veya en az 2 |
| `networking.clusterNetwork` / `serviceNetwork` | `10.128.0.0/14` / `172.30.0.0/16` | Pod ve Service ağları. Kurum ağınızla çakışmamalı; kurulumdan sonra değiştirmek çok zordur |
| `networking.machineNetwork` | `192.168.100.0/24` | Node'ların gerçek ağı. Node IP'lerini içermeli; ABI kurulum sırasında Podman'ın varsayılan `10.88.0.0/16` ağını kullandığı için onunla çakışmamalı |
| `platform` | `none: {}` | V2: cluster kendi VIP'lerini taşımaz; `api`, `api-int` ve `*.apps` sizin yük dengeleyicinize (helper HAProxy) ve DNS'inize gider. ABI çok node'lu kurulumda `none` platformunu destekler; o zaman harici DNS ve yük dengeleyici zorunludur |
| `pullSecret`, `sshKey` | yer tutucu | Adım 3'te, ekrana basılmadan doldurulur |

**Doğrulama:** `~/m18/lab-18-08/plan-esleme.md` dosyasına yukarıdaki tabloyu kendi plan değerlerinizle doldurun. Kendi ağınızda değer farklıysa (ör. makine ağı), Adım 3'te düzeltilecek alanları işaretleyin.

### Adım 2 — `agent-config.yaml`: hangi makine hangi host kaydına düşer?

`install-config.yaml` cluster'ı tanımlar; `agent-config.yaml` ise **makineleri**: hangi MAC adresli makine hangi adı, rolü, IP'yi ve kurulum diskini alacak, rendezvous host hangisi.

```bash
grep -nE 'rendezvousIP|additionalNTPSources|hostname:|role:|macAddress:|deviceName:|- ip:' lab-18-08/agent-config.ha.yaml
```

**Açıklama:** `grep -n` her eşleşen satırı satır numarasıyla gösterir. Böylece beş host kaydını tek ekranda görürsünüz.

**Örnek çıktı (kısaltılmış):**

```text
25:rendezvousIP: 192.168.100.11
27:additionalNTPSources:
30:  - hostname: master0
31:    role: master
34:        macAddress: "52:54:00:00:64:11"
36:      deviceName: /dev/vda
45:              - ip: 192.168.100.11
...
126:  - hostname: worker1
127:    role: worker
...
```

Satır numaraları dosyanın sürümüne göre değişebilir.

**Alanların anlamı:**

| Alan | Ne yapar |
|---|---|
| `apiVersion: v1beta1`, `kind: AgentConfig` | Kurulum programının beklediği sürüm. Bazı belge örneklerinde hâlâ `v1alpha1` görünür; kursta `v1beta1` kullanılır |
| `metadata.name` | Belgeye göre **yok sayılır**; cluster adı `install-config.yaml`'dan gelir. Kurs dosyası okunabilirlik için aynı adı (`ocp`) yazar |
| `rendezvousIP` | Control plane node'larından birinin IP'si. Bu node (rendezvous host) kurulum süresince geçici Assisted Service'i çalıştırır ve bootstrap rolünü üstlenir; ayrı bir bootstrap makinesi yoktur. Diğer bütün makineler ona **TCP 8090** üzerinden ulaşabilmelidir |
| `additionalNTPSources` | Her node'un chrony yapılandırmasına eklenen saat kaynağı (helper, LAB-18-03) |
| `hosts[].hostname`, `role` | Node adı ve rolü (`master` / `worker`). Ad verilmezse node adını DHCP'den veya ters DNS'ten (PTR) alır; bu labda hem ad verilir hem PTR vardır |
| `hosts[].interfaces[].name` + `macAddress` | Makineyi kayda eşleyen anahtar. Açılan makinenin MAC'i burada yoksa makine hiçbir kayda düşmez. `networkConfig` varsa bu tablo zorunludur |
| `hosts[].rootDeviceHints.deviceName` | RHCOS'un yazılacağı disk. Sanal makinede `/dev/vda`; fiziksel sunucuda değişebilen `/dev/sdX` yerine kalıcı bir yol (`/dev/disk/by-path/…`) tercih edin (ENV-08 Faz A.3) |
| `hosts[].networkConfig` | NMState biçiminde statik ağ: arayüz, IP/önek, DNS sunucusu, varsayılan yol. DHCP yokken node'un ilk açılışta ağa çıkabilmesinin tek yolu budur |

**Doğrulama:** `~/m18/lab-18-08/hosts.md` dosyasına beş satırlık bir tablo yazın: `hostname | role | MAC | IP | kök disk`. Değerleri kendi ortamınızdan alın:

- `ENV-07 (tek host)`: Örnek dosyadaki MAC'ler (`52:54:00:00:64:11` …) ve `/dev/vda` bu ortam için yazılmıştır; Adım 6'da sanal makineleri aynı MAC'lerle oluşturacaksınız. NIC adının RHCOS içinde `enp1s0` olduğu **doğrulanmalı**.
- ENV-08: MAC'leri BMC arayüzünden veya kart etiketinden (ENV-08 Faz A.6), disk yolunu canlı bir sistemde `ls -l /dev/disk/by-path/` ile (Faz A.3) alın.

> **İpucu:** MAC adresleri iki dosyada (interfaces ve networkConfig içindeki `mac-address`) ve iki biçimde yazılabilir. Fiziksel sahadaki en pahalı hatalardan biri bir MAC karakterinin yanlış yazılmasıdır; tabloyu bir ekip arkadaşınıza ikinci kez okutun.

### Adım 3 — Kurulum dizinini hazırlayın, sırları yerleştirin, yedekleyin

Kurulum dizini **repo dışında**, boş ve yalnızca sizin okuyabileceğiniz bir dizindir.

```bash
mkdir -p ~/ocp-install/ocp ~/ocp-install/backup
chmod 700 ~/ocp-install ~/ocp-install/ocp ~/ocp-install/backup
cp "$REPO/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-08/install-config.ha.yaml" ~/ocp-install/ocp/install-config.yaml
cp "$REPO/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-08/agent-config.ha.yaml" ~/ocp-install/ocp/agent-config.yaml
git -C ~/ocp-install/ocp rev-parse --show-toplevel
```

**Açıklama:**

- `chmod 700`: Dizinlere yalnızca siz girebilirsiniz. Helper'da başka kullanıcılar (ör. sınıfta salt okunur öğrenci hesapları) varsa bu zorunludur.
- `cp … install-config.yaml`: Dosya adı **tam olarak** `install-config.yaml` ve `agent-config.yaml` olmalıdır; kurulum programı bu adları arar.
- `git -C … rev-parse --show-toplevel`: Dizinin bir git deposunun içinde olmadığını kanıtlar. Beklenen: `fatal: not a git repository …`. Bir yol yazarsa dizin bir deponun içindedir; başka bir yere taşıyın. (Repo `.gitignore` dosyası bu dosyaları engellese de güvenlik bir tek dosyaya bırakılmaz.)

Kendi ortamınız örnek değerlerden farklıysa (MAC, NIC adı, disk, IP, ağ geçidi, alan adı) iki dosyayı düzenleyin:

```bash
vi ~/ocp-install/ocp/agent-config.yaml
vi ~/ocp-install/ocp/install-config.yaml
```

Şimdi pull secret'ı ve SSH **genel** anahtarını yer tutuculara, içeriklerini ekrana basmadan yerleştirin (ENV-08 Faz F.2'deki betikle aynıdır):

```bash
python3 - ~/ocp-install/ocp/install-config.yaml ~/pull-secret.txt ~/.ssh/ocp-lab.pub <<'EOF'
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
chmod 600 ~/ocp-install/ocp/*.yaml
```

**Açıklama:**

- `python3 - DOSYA1 DOSYA2 DOSYA3 <<'EOF' … EOF`: Betiği standart girdiden çalıştırır; üç dosya yolunu argüman olarak alır. Betik iki yer tutucuyu (`<PULL_SECRET_JSON>`, `<SSH_PUBLIC_KEY>`) dosyalardaki içerikle değiştirir ve yalnızca `install-config.yaml updated` yazar. Yer tutucular bulunamazsa (dosya zaten doldurulmuşsa) hiçbir şeyi değiştirmeden çıkar.
- `<<'EOF'`: Tırnaklı ayraç, kabuğun betik içindeki karakterleri yorumlamasını engeller.
- Pull secret tek satırlık bir JSON'dur ve YAML'da tek tırnak içinde durur. `~/.ssh/ocp-lab.pub` **genel** anahtardır; özel anahtarı (`.pub`'sız dosya) asla bir yapılandırma dosyasına koymayın.
- `chmod 600`: Doldurulmuş dosyalar artık sır içerir.

> **Uyarı:** Dosyayı doldurduktan sonra `cat install-config.yaml` çalıştırmayın; pull secret ekrana ve terminal geçmişine düşer. İçeriği kontrol etmek için `grep -c pullSecret ~/ocp-install/ocp/install-config.yaml` yeterlidir (`1` beklenir).

**Yedek alın.** Kurulum programı ISO'yu üretirken `install-config.yaml` ve `agent-config.yaml` dosyalarını **tüketir (siler)**. Yeniden kurulum veya hata ayıklama için yedek şarttır; yedek de sır içerir:

```bash
cp -p ~/ocp-install/ocp/install-config.yaml ~/ocp-install/ocp/agent-config.yaml ~/ocp-install/backup/
ls -l ~/ocp-install/backup/
```

**Açıklama:** `cp -p` izinleri (`600`) ve zaman damgalarını korur. `ls -l` iki dosyanın da `-rw-------` olduğunu göstermelidir.

**Statik kontrol:**

```bash
"$REPO/scripts/m18/preflight-baremetal.sh" --topology ha --variant haproxy --install-dir ~/ocp-install/ocp
```

**Açıklama:** `--install-dir` seçeneği iki dosyayı ISO üretmeden önce denetler: dizin bir git deposunun dışında mı, yer tutucular değiştirilmiş mi, `metadata.name` ve `baseDomain` plana uyuyor mu, `AgentConfig` `apiVersion` değeri `v1beta1` mi, `rendezvousIP` plandaki değer mi. Ayrıca ağlardan birinin Podman'ın `10.88.0.0/16` ağıyla çakışıp çakışmadığını ve `install-config.yaml`'ın herkesçe okunabilir olup olmadığını denetler. Betik sırların içeriğini yazmaz.

**Örnek çıktı (ilgili bölüm):**

```text
== 8. Install directory ==
PASS  install dir is not inside a git work tree
PASS  install-config.yaml: pull secret placeholder replaced
PASS  install-config.yaml: SSH key placeholder replaced
PASS  install-config.yaml: metadata.name ocp found
PASS  install-config.yaml: baseDomain lab.example.com
PASS  agent-config.yaml: apiVersion v1beta1
PASS  agent-config.yaml: rendezvousIP 192.168.100.11
```

İletiler betiğin kaynak kodundan alınmıştır; sıraları ve tam biçimleri ilk provada gözlenecek. FAIL varsa düzeltin, yedeği yenileyin ve tekrar çalıştırın.

### Adım 4 — (İsteğe bağlı) ISO'ya girecek manifestleri önizleyin

`agent create cluster-manifests`, ISO'nun içine gömülecek ara manifestleri üretir. Bunlar, Agent-based Installer'ın arka planda Assisted Service'e ne söylediğini görmenin en kısa yoludur. Asıl kurulum dizinini tüketmemek için ayrı bir **önizleme** dizininde çalışın:

```bash
mkdir -p ~/ocp-install/preview && chmod 700 ~/ocp-install/preview
cp -p ~/ocp-install/backup/install-config.yaml ~/ocp-install/backup/agent-config.yaml ~/ocp-install/preview/
openshift-install agent create cluster-manifests --dir ~/ocp-install/preview --log-level=info
ls ~/ocp-install/preview/cluster-manifests/
```

**Açıklama:**

- `agent create cluster-manifests`: İki yapılandırma dosyasından ISO'ya girecek manifestleri `cluster-manifests/` (ve varsa `mirror/`) altına yazar; ISO üretmez.
- Bu dizindeki dosyalardan biri pull secret'ı içerir. **Hiçbirini `cat` ile açmayın**; yalnızca adlarına bakın ve aşağıdaki gibi seçili alanları `grep` ile okuyun.

**Örnek çıktı (doğrulanmadı):**

```text
agent-cluster-install.yaml
cluster-deployment.yaml
cluster-image-set.yaml
infraenv.yaml
nmstateconfig.yaml
pull-secret.yaml
```

Dosya adları **doğrulanmalı**; ilk provada gerçek listeyi `field-notes.md`'ye yazın.

```bash
grep -nE 'controlPlaneAgents|workerAgents|platformType|userManagedNetworking' ~/ocp-install/preview/cluster-manifests/agent-cluster-install.yaml
grep -c 'kind: NMStateConfig' ~/ocp-install/preview/cluster-manifests/nmstateconfig.yaml
```

**Açıklama:** İlk komut beklenen control plane ve worker sayısını ve platform türünü gösterir; ikincisi her host için bir `NMStateConfig` üretilip üretilmediğini sayar (beş beklenir). Alan adları **doğrulanmalı**; eşleşme çıkmazsa dosyadaki `spec:` bölümünün yalnızca anahtar adlarını `grep -E '^\s+[a-zA-Z]+:'` ile listeleyin.

Önizlemeyi bitirince dizini güvenle silin:

```bash
find ~/ocp-install/preview -type f -exec shred -u {} +
rm -rf ~/ocp-install/preview
```

**Açıklama:** `shred -u` her dosyanın içeriğini üzerine yazarak siler; `find … -exec … +` bunu bütün alt dizinlerdeki dosyalara uygular. Sonra boş dizinler kaldırılır.

### Adım 5 — Agent ISO'sunu üretin

```bash
openshift-install agent create image --dir ~/ocp-install/ocp --log-level=info
ls -la ~/ocp-install/ocp/
```

**Açıklama:**

- `agent create image`: `install-config.yaml` ve `agent-config.yaml`'dan tek bir önyüklenebilir ISO üretir. İlk çalıştırmada RHCOS imajını indirir; süresi internet hızınıza bağlıdır. Komut bittiğinde iki yapılandırma dosyası dizinden **silinmiş** olur (Adım 3'teki yedek bu yüzden alındı).
- `--log-level=info`: Normal ayrıntı düzeyi. Sorun çıkarsa `debug` ile yeniden çalıştırın.
- `ls -la`: Gizli dosyaları da listeler.

**Örnek çıktı (doğrulanmadı):**

```text
INFO Configuration has 3 master replicas and 2 worker replicas
INFO The rendezvous host IP (node0 IP) is 192.168.100.11
INFO Extracting base ISO from release payload
INFO Generated ISO at /home/<KULLANICI>/ocp-install/ocp/agent.x86_64.iso
...
drwx------. 3 <KULLANICI> <KULLANICI>        ... .
-rw-r--r--. 1 <KULLANICI> <KULLANICI>     ...    .openshift_install.log
-rw-r-----. 1 <KULLANICI> <KULLANICI>     ...    .openshift_install_state.json
-rw-r--r--. 1 <KULLANICI> <KULLANICI> 1.2G ...   agent.x86_64.iso
drwxr-x---. 2 <KULLANICI> <KULLANICI>        ... auth
-rw-r--r--. 1 <KULLANICI> <KULLANICI>     ...    rendezvousIP
```

ISO adı `agent.x86_64.iso` resmî belgeyle doğrulandı; `INFO` satırlarının metni, dosya boyutu ve dizindeki öbür dosyaların tam listesi **doğrulanmalı**.

**Ne oluştu?**

| Dosya | İçerik | Sır mı? |
|---|---|---|
| `agent.x86_64.iso` | RHCOS canlı imajı + gömülü yapılandırma (pull secret, cluster sertifikaları, host kayıtları) | **Evet** |
| `auth/kubeconfig`, `auth/kubeadmin-password` | Kurulumdan sonra cluster-admin erişimi | **Evet** |
| `.openshift_install_state.json` | Kurulum programının durum dosyası; sertifikalar içerir | **Evet** |
| `.openshift_install.log` | Kurulum programının günlüğü; `agent wait-for install-complete` bittiğinde `kubeadmin` parolasını açık metin içerir | **Evet** (kubeadmin parolasını içerir). Destek kaydına yalnızca maskelenmiş kopya (ders notu 5.12) |

> **Uyarı — Zaman penceresi:** ISO içindeki sertifikaların geçerlilik penceresi hedef sürüm için **doğrulanmalı**. UPI'deki Ignition dosyaları 24 saat geçerlidir; aynı kuralı ihtiyatla ISO için de uygulayın: ISO'yu kurulum günü üretin ve aynı gün kullanın. Dünden kalan bir ISO'yu kullanmayın; yedekten yeni bir dizin hazırlayıp yeniden üretin.

**Doğrulama:**

```bash
ls ~/ocp-install/ocp/install-config.yaml 2>&1
ls -l ~/ocp-install/ocp/auth/
```

Beklenen: İlk komut `No such file or directory` (dosya tüketildi); ikincisi `kubeconfig` ve `kubeadmin-password` dosyalarını listeler. İzinleri sıkılaştırın:

```bash
chmod 600 ~/ocp-install/ocp/agent.x86_64.iso ~/ocp-install/ocp/auth/* ~/ocp-install/ocp/.openshift_install.log
ls -l ~/ocp-install/ocp/.openshift_install.log
```

**Açıklama:** Örnek çıktıda görüldüğü gibi installer log dosyasını varsayılan `umask` ile (çoğunlukla `-rw-r--r--`) oluşturur. Adım 9'daki `agent wait-for install-complete` komutu `kubeadmin` parolasını bu dosyaya yazacağı için izni **şimdi** `600` yapın; installer dosyaya ekleme yaptığında izin değişmez. Beklenen: satırın başı `-rw-------`. Kurulum dizini `700` olsa da dizin kopyalanır veya arşivlenirse bu koruma kaybolur; dosya izni ikinci savunma hattıdır.

### Adım 6 — ISO'yu makinelere ulaştırın ve açın

Açılan makine sayısı `install-config.yaml`'daki sayılarla **aynı** olmalıdır: 3 control plane + 2 worker. Önce `master0`'ı (rendezvous host) açmak sorun gidermeyi kolaylaştırır; açılış sırasının zorunlu olup olmadığı **doğrulanmalı**.

#### 6a — `ENV-07 (tek host)`

ISO'yu helper'dan host'a alın. **Host'ta:**

```bash
scp -i ~/.ssh/ocp-lab cloud-user@192.168.100.10:ocp-install/ocp/agent.x86_64.iso ~/ocp-agent.iso
sudo mv ~/ocp-agent.iso /var/lib/libvirt/images/ocp-agent.iso
sudo restorecon -v /var/lib/libvirt/images/ocp-agent.iso
```

**Açıklama:**

- `scp -i ~/.ssh/ocp-lab cloud-user@…`: ISO'yu helper'dan kopyalar. Kullanıcı adı ve anahtar ENV-07 Faz C'deki helper kurulumuna göredir; sizinki farklıysa düzeltin.
- `restorecon`: Dosyaya libvirt'in okuyabileceği SELinux bağlamını (`virt_image_t`) verir. Atlanırsa sanal makine ISO'yu açamaz (`Permission denied`). SELinux'u kapatmayın.

Beş sanal makineyi oluşturun ve başlatın (ENV-07 Faz E ile aynı komutlar):

```bash
NODES="master0,52:54:00:00:64:11,8,16384
master1,52:54:00:00:64:12,8,16384
master2,52:54:00:00:64:13,8,16384
worker0,52:54:00:00:64:21,4,16384
worker1,52:54:00:00:64:22,4,16384"
while IFS=, read -r name mac vcpus mem; do
  sudo virt-install \
    --name "ocp-${name}" \
    --memory "${mem}" \
    --vcpus "${vcpus}" \
    --cpu host-passthrough \
    --osinfo rhel9.0 \
    --disk "path=/var/lib/libvirt/images/ocp-${name}.qcow2,size=120,format=qcow2,bus=virtio" \
    --disk path=/var/lib/libvirt/images/ocp-agent.iso,device=cdrom,bus=sata \
    --network "network=ocp-lab,mac=${mac},model=virtio" \
    --boot hd,cdrom \
    --graphics vnc,listen=127.0.0.1 \
    --noautoconsole < /dev/null
done <<< "$NODES"
sudo virsh list --all
```

**Açıklama:**

- `NODES`: Her satır `ad,MAC,vCPU,bellek(MiB)`. MAC'ler `agent-config.yaml` ile **birebir** aynıdır. `master0` listede ilk sıradadır, böylece ilk açılan odur.
- `--cpu host-passthrough`: Host'un CPU özelliklerini sanal makineye geçirir. RHCOS'un istediği x86-64 mimari düzeyi (5.0 belgesinde v2 ile v3 arasında çelişki var; doğrulanmalı) bu sayede karşılanır.
- `--disk …size=120…bus=virtio`: 120 GiB'lık seyrek disk; sanal makinede `/dev/vda` olarak görünür (`rootDeviceHints.deviceName`).
- `--disk …ocp-agent.iso,device=cdrom,bus=sata`: ISO, CD sürücüsü olarak takılır.
- `--boot hd,cdrom`: Disk boşken CD'den, RHCOS diske yazıldıktan sonra diskten açar. Bu, fiziksel sunucudaki önyükleme sırası ayarının karşılığıdır.
- `--osinfo rhel9.0`: Genel bir RHEL profili; 5.0'ın RHEL 10 tabanlı RHCOS'u için `rhel10.0` profilinin daha uygun olup olmadığı **doğrulanmalı**.
- `--graphics vnc,listen=127.0.0.1`: Konsolu yalnızca host'tan erişilebilen VNC ile izlersiniz; adresi `sudo virsh domdisplay ocp-master0` gösterir.
- `< /dev/null`: `virt-install`'ın döngünün okuduğu listeyi tüketmesini engeller.

**Örnek çıktı (son komut):**

```text
 Id   Name          State
------------------------------
 1    helper        running
 2    ocp-master0   running
 3    ocp-master1   running
 4    ocp-master2   running
 5    ocp-worker0   running
 6    ocp-worker1   running
```

#### 6b — ENV-08 (fiziksel sunucular)

Yol 1 — BMC sanal medyası (önerilen). **Helper'da** ISO'yu httpd dizinine koyun:

```bash
sudo cp ~/ocp-install/ocp/agent.x86_64.iso /var/www/html/ocp/
sudo restorecon -v /var/www/html/ocp/agent.x86_64.iso
curl -sI http://192.168.100.10:8080/ocp/agent.x86_64.iso | head -n 1
```

**Açıklama:** `restorecon` dosyaya httpd'nin okuyabileceği SELinux bağlamını verir; `curl -sI` yalnızca başlıkları ister ve `HTTP/1.1 200 OK` beklenir. Sonra her sunucunun BMC arayüzünde bu adresi sanal CD olarak takın ve "bir sonraki açılışta sanal CD'den" seçeneğiyle sunucuyu açın. BMC menü adları üreticiye göre değişir (ENV-08 Faz A.7, F.4).

> **Uyarı:** httpd dizinindeki ISO, helper'ın ağına erişen herkes tarafından indirilebilir ve pull secret içerir. Kurulum biter bitmez Adım 11'de silin. Makine ağı kurum ağından ayrılmamışsa Yol 2'yi tercih edin.

Yol 2 — USB bellek: ENV-08 Faz F.4'teki `lsblk` + `dd` adımları. Resmî belge, ISO'yu USB'den açacaksanız önce `isohybrid --uefi agent.x86_64.iso` ile bir ana önyükleme kaydı (MBR) eklemenizi söyler; `isohybrid` aracının RHEL 10'da hangi paketle geldiği **doğrulanmalı**.

**Sıra:** `master0` → `master1`, `master2` → `worker0`, `worker1`. Her sunucuyu ISO'dan **bir kez** açın; önyükleme sırasının kalıcı ayarı disk olarak kalsın.

### Adım 7 — Konsoldaki agent uygulamasını tanıyın

ISO açılıp ağ ayağa kalkınca her makinenin konsolunda bir metin arayüzü (agent console application, TUI) görünür. Bu uygulama, makinenin release image'ını çekip çekemediğini sınar (pull check).

- **Yeşil (kontrol geçti):** Hiçbir tuşa basmayın; uygulama zaman aşımıyla kendiliğinden kapanır ve kurulum sürer.
- **Kırmızı (`Release image URL` kontrolü başarısız):** `Check Errors` bölümünü okuyun. Çoğu zaman neden DNS (helper'ın özyinelemesi), varsayılan yol veya internet çıkışıdır. *Configure network* ile NetworkManager arayüzünde ağı düzeltebilirsiniz; ama kalıcı düzeltme `agent-config.yaml`'da yapılmalı ve ISO yeniden üretilmelidir.
- **Uygulamayla etkileşime geçerseniz** (ör. ağ ayarına bakmak için), kurulumun sürmesi için uygulamadan **elle çıkmanız** (*Quit*) gerekir. Ağ sorunu algılandığında da kurulum siz çıkana kadar bekler.

`ENV-07 (tek host)` için konsolu izleme (host'ta):

```bash
sudo virsh domdisplay ocp-master0
```

**Açıklama:** VNC adresini yazar (ör. `vnc://127.0.0.1:0`). Kendi bilgisayarınızdan izlemek için host'a bir SSH tüneliyle bu porta bağlanın (ENV-07 Faz F.2'deki tünel yöntemi).

**Doğrulama:** Beş makinenin konsolunda da pull check yeşil olmalı. Kırmızı görürseniz Sık Karşılaşılan Hatalar tablosuna bakın.

### Adım 8 — Bootstrap aşamasını izleyin

**Helper'da** (tercihen `tmux` içinde):

```bash
openshift-install agent wait-for bootstrap-complete --dir ~/ocp-install/ocp --log-level=info
```

**Açıklama:**

- `agent wait-for bootstrap-complete`: Rendezvous host'taki Assisted Service'e TCP 8090 üzerinden bağlanır; host'ların keşfini, ön doğrulamaları, diske yazmayı ve control plane'in ayağa kalkışını izler. Kubernetes API sunucusu control plane makinelerinde bootstrap tamamlandığını bildirince başarıyla biter.
- `--dir`: ISO'nun üretildiği dizin. `wait-for` bu dizindeki durum dosyalarından cluster'ı tanır; dizini taşımayın.
- Komut DNS'te `api.ocp.lab.example.com` kaydının hazır olmasını ister (resmî ön koşul).

**Arka planda ne oluyor?** (`architecture.md` D13)

1. Beş makine ISO'dan açılır; her biri rendezvous host'a (`192.168.100.11:8090`) kaydolur.
2. Assisted Service her host'u doğrular (CPU, bellek, disk, ağ bağlantısı, saat). Beş host da hazır olunca kurulum kendiliğinden başlar.
3. Rendezvous host dışındaki makineler RHCOS'u diske yazar ve yeniden başlar; `master1` ve `master2` control plane'i kurmaya başlar. Bu sırada rendezvous host geçici bootstrap görevi görür.
4. Control plane hazır olunca rendezvous host **en son** diske yazar, yeniden başlar ve üçüncü control plane üyesi olarak katılır. Komut bu noktada biter.

**Ayrı bir terminalde (helper'da)** HAProxy arka uçlarının `UP`'a dönüşünü izleyin:

```bash
watch -n 10 "curl -s 'http://127.0.0.1:9000/stats;csv' | cut -d, -f1,2,18"
```

**Açıklama:** HAProxy stats sayfasının CSV çıktısından ilk (havuz), ikinci (sunucu) ve 18. (durum) sütunu her 10 saniyede bir gösterir. Önce `api-server-6443` ve `machine-config-server-22623` havuzlarında control plane sunucuları `UP` olur; Ingress havuzları (`ingress-router-443/80`) worker'lar ve router Pod'ları hazır olunca `UP` olur. Çıkmak için `Ctrl+C`.

**İsteğe bağlı — rendezvous host'un içine bakın:**

```bash
ssh -i ~/.ssh/ocp-lab core@192.168.100.11
```

Bağlandıktan sonra **rendezvous host'ta**:

```bash
systemctl list-units --type=service --no-pager | grep -iE 'agent|assisted'
sudo journalctl -b --no-pager -n 50
```

**Açıklama:** `core`, RHCOS'un varsayılan kullanıcısıdır; `install-config.yaml`'a koyduğunuz genel anahtarla girersiniz. İlk komut kurulumla ilgili servisleri bulmanıza yardım eder; rendezvous host'ta izlenecek servis adları resmî belgede listelenmediği için **doğrulanmalı**; gördüğünüz adları `field-notes.md`'ye yazın. `journalctl -b -n 50` bu açılıştaki son 50 günlük satırını gösterir. Bu bir gözlem adımıdır; node'da hiçbir şeyi değiştirmeyin. Çıkmak için `exit`.

**Resmî belgedeki örnek çıktı (başarılı biten komut):**

```text
...................................................................
INFO Bootstrap configMap status is complete
INFO cluster bootstrap is complete
```

**Beklerken:** Ders notunun Agent-based akış ve sertifika/CSR bölümlerini, `architecture.md` D13 ve D15'i okuyun. Gerçek süreyi ve ekranda gördüğünüz önemli satırları (sırları çıkararak) `field-notes.md`'ye yazın.

### Adım 9 — Kurulumun tamamlanmasını izleyin

```bash
openshift-install agent wait-for install-complete --dir ~/ocp-install/ocp --log-level=info
```

**Açıklama:** Bütün ClusterOperator'lar hazır olana ve worker'lar katılana kadar bekler. Sonunda `KUBECONFIG` için kullanılacak dosyanın yolunu, Web Console adresini ve `kubeadmin` kullanıcısının parolasını yazar.

> **Uyarı — Parola ekrana basılır:** Son satırlardan biri `kubeadmin` parolasını açık metin olarak içerir. Aynı satır `.openshift_install.log` dosyasına da yazılır. Bu davranışı kapatan bir seçenek yoktur (`--skip-password-print` yalnızca `create cluster` komutunda vardır). Bu terminalin ekran görüntüsünü almayın, çıktıyı not dosyalarına kopyalamayın, ekran paylaşırken komut bitmeden paylaşımı durdurun. Parola zaten `auth/kubeadmin-password` dosyasındadır.

**Resmî belgedeki örnek çıktının bu cluster'a uyarlanmış hâli:**

```text
...................................................................
INFO Cluster is installed
INFO Install complete!
INFO To access the cluster as the system:admin user when using 'oc', run
INFO     export KUBECONFIG=/home/<KULLANICI>/ocp-install/ocp/auth/kubeconfig
INFO Access the OpenShift web-console here: https://console-openshift-console.apps.ocp.lab.example.com
INFO Login to the console with user: "kubeadmin", and password: "*****-*****-*****-*****"
```

Parola satırı burada maskelendi; gerçek çıktıda açık metindir. Parola satırının varlığı `openshift/installer` kaynak kodundan (`cmd/openshift-install/command/waitfor.go`, `release-4.22` ve `release-5.0`) doğrulandı. Çıktıyı dosyaya yönlendirmeyin; kanıt olarak kaydederken parolayı maskeleyin. Log dosyasının iznini kontrol edin:

```bash
ls -l ~/ocp-install/ocp/.openshift_install.log
```

Beklenen: `-rw-------` (Adım 5). Değilse `chmod 600 ~/ocp-install/ocp/.openshift_install.log`.

### Adım 10 — İlk erişim ve hızlı doğrulama

```bash
export KUBECONFIG=~/ocp-install/ocp/auth/kubeconfig
oc whoami
oc get clusterversion
oc get nodes -o wide
oc get clusteroperators
"$REPO/scripts/m18/cluster-validate.sh" --masters 3 --workers 2
"$REPO/scripts/m18/verify-lb.sh" --readyz
```

**Açıklama:**

- `export KUBECONFIG=…`: Bu terminaldeki `oc` komutları kurulumun ürettiği yönetici kimliğini kullanır. Bu dosya sırdır; başka bir yere kopyalamayın.
- `oc whoami`: `system:admin` yazmalıdır (kubeconfig'teki sertifika kimliği).
- `oc get clusterversion`: `AVAILABLE=True`, `PROGRESSING=False` beklenir.
- `oc get nodes -o wide`: Beş node, hepsi `Ready`; `INTERNAL-IP` sütunu plandaki IP'lerle aynı; `OS-IMAGE` sütunu RHCOS sürümünü gösterir (5.0'da RHCOS 10.2, 4.22'de RHCOS 9.8 tabanı).
- `oc get clusteroperators`: Hepsi `AVAILABLE=True`, `PROGRESSING=False`, `DEGRADED=False`.
- `cluster-validate.sh --masters 3 --workers 2`: Yukarıdakileri ve MachineConfigPool'ları, bekleyen CSR'ları salt okunur kontrol eder (LAB-18-11'in ana aracı).
- `verify-lb.sh --readyz`: API'nin yük dengeleyici üzerinden `/readyz` → `200` döndürdüğünü ve Console Route'unun Ingress üzerinden yanıt verdiğini kontrol eder.

**Örnek çıktı (`oc get nodes -o wide`, sütunlar kısaltıldı):**

```text
NAME      STATUS   ROLES                  AGE   VERSION   INTERNAL-IP      OS-IMAGE
master0   Ready    control-plane,master   41m   v1.36.6   192.168.100.11   Red Hat Enterprise Linux CoreOS 10.2...
master1   Ready    control-plane,master   58m   v1.36.6   192.168.100.12   Red Hat Enterprise Linux CoreOS 10.2...
master2   Ready    control-plane,master   58m   v1.36.6   192.168.100.13   Red Hat Enterprise Linux CoreOS 10.2...
worker0   Ready    worker                 36m   v1.36.6   192.168.100.21   Red Hat Enterprise Linux CoreOS 10.2...
worker1   Ready    worker                 36m   v1.36.6   192.168.100.22   Red Hat Enterprise Linux CoreOS 10.2...
```

Kubernetes sürümü (5.0.3 → 1.36.6, 4.22.24 → 1.35.10) `research-install-track` ile uyumludur; `AGE` değerleri ve `OS-IMAGE` metni örnektir. `master0`'ın (rendezvous host) daha genç görünmesi, onun en son katılmasıyla tutarlıdır; bunu kendi çıktınızda gözlemleyin.

**Doğrulama:** `cluster-validate.sh` son satırında `0 failed` beklenir. Bekleyen CSR uyarısı görürseniz onaylamadan önce LAB-18-11 Adım 5'i okuyun.

### Adım 11 — Kurulum medyasını çıkarın, ISO'yu kaldırın

ISO'nun işi bitti; ortada bırakılan her kopya bir sırdır.

**ENV-08:** BMC'de sanal medyayı çıkarın veya USB'yi sökün. **Helper'da:**

```bash
sudo rm -f /var/www/html/ocp/agent.x86_64.iso
curl -sI http://192.168.100.10:8080/ocp/agent.x86_64.iso | head -n 1
```

Beklenen: `HTTP/1.1 404 Not Found`.

**`ENV-07 (tek host)`** (host'ta):

```bash
for vm in ocp-master0 ocp-master1 ocp-master2 ocp-worker0 ocp-worker1; do
  if [ "$(sudo virsh domstate "$vm")" = "running" ]; then
    sudo virsh change-media "$vm" sda --eject --live --config
  else
    sudo virsh change-media "$vm" sda --eject --config
  fi
done
sudo rm -f /var/lib/libvirt/images/ocp-agent.iso
```

**Açıklama:** `virsh change-media … sda --eject` her sanal makinenin CD sürücüsünden (`sda`, SATA) ISO'yu çıkarır. `--live` çalışan sanal makinede medyayı hemen çıkarır (QEMU dosyayı bırakır); `--config` kalıcı tanımı değiştirir, böylece bir sonraki açılışta da ISO takılı olmaz. Kapalı bir sanal makinede `--live` hata verir; döngü bu yüzden `virsh domstate` ile durumu kontrol eder ve kapalı makinede yalnızca `--config` kullanır. Yalnızca `--config` ile çıkarırsanız çalışan makine ISO'yu açık tutmaya devam eder ve aşağıdaki `rm` dosyanın diskte kapladığı alanı makine kapanana kadar geri vermez. Hedef adının `sda` olduğunu `sudo virsh domblklist ocp-master0` ile kontrol edin. `--boot hd,cdrom` sayesinde makineler zaten diskten açıldığı için bu adım güvenlik ve düzen içindir.

**Helper'da** ISO'nun kurulum dizinindeki kopyasını da silin (yeniden kurulumda zaten yenisi üretilir):

```bash
shred -u ~/ocp-install/ocp/agent.x86_64.iso
```

### Adım 12 — V1 (VIP) varyantıyla karşılaştırın (kâğıt üzerinde)

```bash
cd "$REPO/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-08"
diff <(grep -vE '^\s*(#|$)' install-config.ha.yaml) <(grep -vE '^\s*(#|$)' install-config.ha-vip.yaml)
```

**Açıklama:** `diff <(…) <(…)` iki dosyayı yorumları ayıklanmış hâlleriyle karşılaştırır (`<(…)` süreç ikamesidir: komut çıktısını geçici bir dosya gibi verir).

**Örnek çıktı:**

```text
< platform:
<   none: {}
---
> platform:
>   baremetal:
>     apiVIPs:
>       - 192.168.100.5
>     ingressVIPs:
>       - 192.168.100.7
```

Bu fark repodaki iki dosyanın içeriğinden gelir.

`~/m18/lab-18-08/v1-v2.md` dosyasına şu soruları yanıtlayın (`install-config.ha-vip.yaml` başlık yorumunu ve `architecture.md` D14'ü kullanın):

1. V1'de `api`, `api-int` ve `*.apps` DNS kayıtları hangi adreslere gider? `reverse.zone`'da ne değişir?
2. V1'de helper'daki HAProxy'yi neden çalıştırmazsınız?
3. V2'de helper kapanırsa kurulu cluster'a ne olur? V1'de?
4. VIP adresleri hangi koşulları sağlamalıdır? (makine ağı, L2, DHCP havuzu)
5. Tekil `apiVIP`/`ingressVIP` anahtarları neden kullanılmaz?

## Sonuç Doğrulaması

- [ ] `~/m18/lab-18-08/` altında `plan-esleme.md`, `hosts.md`, `v1-v2.md` var; hiçbirinde sır yok.
- [ ] `~/ocp-install/backup/` iki yedek dosyayı mod `600` ile içeriyor; `~/ocp-install/` mod `700` ve repo dışında.
- [ ] `oc get nodes`: 5 node `Ready` (3 `control-plane,master`, 2 `worker`).
- [ ] `oc get clusterversion`: `AVAILABLE=True`, `PROGRESSING=False`.
- [ ] `cluster-validate.sh --masters 3 --workers 2`: `0 failed`.
- [ ] `verify-lb.sh --readyz`: `/readyz -> 200` ve Console yolu çalışıyor.
- [ ] Web Console'a `kubeadmin` ile giriş yapıldı (ENV-07'de ENV-07 Faz F.2'deki tünel ve `/etc/hosts` bloğuyla).
- [ ] ISO httpd dizininden ve ENV-07 host'undan silindi; sanal medya çıkarıldı.
- [ ] Bootstrap ve kurulum süreleri ölçüldü; `field-notes.md`'ye (sırlar çıkarılarak) yazıldı.

## Sık Karşılaşılan Hatalar

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `agent create image`: `nmstatectl` bulunamadı veya NMState doğrulama hatası | `nmstatectl` yok; `networkConfig` sözdizimi hatalı | `sudo dnf install /usr/bin/nmstatectl`; YAML girintisini ve `mac-address` / `macAddress` eşleşmesini kontrol edin; yedekten dizini yenileyip tekrar üretin |
| `agent create image`: `install-config.yaml` bulunamadı | Dosya önceki bir çalıştırmada tüketildi | Yedekten kopyalayın (Adım 3); dizinde eski durum dosyası kaldıysa yeni, boş bir dizin kullanın |
| Konsolda pull check kırmızı | Node DNS'i çözemiyor, varsayılan yol yanlış, internet çıkışı yok | Helper'da `dig quay.io @192.168.100.10`; `agent-config.yaml`'daki `dns-resolver` ve `routes`; ENV-07'de `sudo virsh net-dumpxml ocp-lab` (`forward mode='nat'`) |
| Bir makine kuruluma hiç katılmıyor, `wait-for` bekliyor | MAC `agent-config.yaml`'da yok veya yanlış; NIC adı farklı; rendezvous host'a TCP 8090 kapalı | `virsh domiflist` / BMC'deki MAC; konsolda `ip -br link`; `agent-config.yaml`'ı düzeltip ISO'yu yeniden üretin |
| Kurulum "host bekleniyor" durumunda kalıyor | Açılan makine sayısı `replicas` ile aynı değil; bir host ön doğrulamada reddedildi (CPU, RAM, disk) | Açtığınız makineleri sayın (3 + 2); asgari kaynakları (Uyumlu Ortamlar) kontrol edin; rendezvous host'ta günlükler |
| Kurulum yanlış diske yazdı / disk bulunamadı | `rootDeviceHints` | Kalıcı disk yolu (`/dev/disk/by-path/…`); ENV-08 Faz A.3 |
| Node adı `localhost` veya beklenmeyen bir ad | `hostname` verilmedi ve PTR yok / yanlış | `verify-dns.sh`; LAB-18-02 |
| `x509: certificate has expired or is not yet valid` | Helper ile node'ların saati farklı; eski ISO | `verify-ntp.sh`; ISO'yu bugün yeniden üretin |
| `wait-for bootstrap-complete` API'ye bağlanamıyor | `api` çözülmüyor; HAProxy 6443 dinlemiyor; `haproxy_connect_any` kapalı | `verify-dns.sh`, `sudo verify-lb.sh --local`; LAB-18-04 |
| Kurulum bitti ama Console açılmıyor | `*.apps` kaydı; HAProxy 443/80 hedefleri; router Pod'ları worker'larda değil | `verify-lb.sh --readyz`; `oc get pods -n openshift-ingress -o wide` |
| `ENV-07`: host bellek baskısı, sanal makineler `paused` | RAM aşırı ayrıldı; disk doldu | `free -g`, `df -h /var/lib/libvirt/images`; ENV-07 Sorun giderme tablosu |
| `bootstrap process timed out: context deadline exceeded` | Yukarıdakilerden biri; kök neden günlüklerde | LAB-18-13 teşhis akışı; `agent-gather` (LAB-18-13 Bölüm B5) |

## Temizlik

**LAB-18-09, 11, 12 veya 13 ile devam edecekseniz cluster'ı silmeyin.** Yalnızca şunları yapın:

```bash
chmod 600 ~/ocp-install/ocp/auth/* ~/ocp-install/ocp/.openshift_install.log
ls -l ~/ocp-install/ocp/auth/ ~/ocp-install/ocp/.openshift_install.log
```

`auth/kubeconfig` ve `auth/kubeadmin-password` dosyalarını bir parola yöneticisine veya şifreli kasaya alın (LAB-18-11 Adım 9). `.openshift_install.log` da parolayı içerir: kurulum dizini bütünüyle sır sayılır; `auth/` dışındaki dosyalar dahil hiçbiri sürüm kontrolüne veya destek paketine olduğu gibi girmez. Kalıcı kimlik sağlayıcısı kurulunca `kubeadmin` kaldırılır (LAB-18-11; M10, M31). ENV-07'de günü bitirirken ENV-07 Faz H'deki kapatma sırasını izleyin; **kurulumdan sonraki ilk 24 saat içinde cluster'ı kapatmayın** (sertifika yenileme döngüsü; kuralın hedef sürümdeki ayrıntısı doğrulanmalı).

**Tam söküm (yıkıcı):**

> **Uyarı — Yıkıcı adım:** Aşağıdaki komutlar cluster'ı geri alınamaz şekilde siler. Saklamak istediğiniz YAML'ları ve temizlenmiş kanıtları önce alın. Paylaşımlı bir donanımdaysanız önce açık onay alın.

`ENV-07 (tek host)` (host'ta) — yalnızca adı `ocp-` ile başlayan sanal makineler ve `vda` diskleri silinir; helper'a ve başka sanal makinelere dokunulmaz:

```bash
sudo virsh list --all --name | grep '^ocp-'
for vm in $(sudo virsh list --all --name | grep '^ocp-'); do
  sudo virsh destroy "$vm" 2>/dev/null
  sudo virsh undefine "$vm" --nvram --storage vda
done
sudo virsh list --all
```

**Açıklama:**

- İlk komut silinecek listeyi **önce gösterir**; listede beklemediğiniz bir ad varsa durun.
- `virsh destroy`: Sanal makineyi anında kapatır (fişi çekmek gibi); zaten kapalıysa hata verir, `2>/dev/null` bunu gizler.
- `virsh undefine --storage vda`: Tanımı ve **yalnızca** `vda` diskini siler. `--remove-all-storage` kullanmayın; takılı bir ISO varsa onu da siler. `--nvram` UEFI NVRAM dosyasını da kaldırır (UEFI'siz sanal makinede davranışı doğrulanmalı; ENV-07 G.2).

ENV-08: ENV-08 Faz H.2 (aynı donanıma yeniden kurulum) veya H.3 (tamamen söküm).

**Helper'da** kurulum dizinini güvenle silin (yedek kalır; yeniden kurulumda kullanılır):

```bash
find ~/ocp-install/ocp -type f -exec shred -u {} +
rm -rf ~/ocp-install/ocp
```

Yedeğe de artık ihtiyacınız yoksa:

```bash
shred -u ~/ocp-install/backup/install-config.yaml ~/ocp-install/backup/agent-config.yaml
```

Başka bir kurulum yapmayacaksanız installer'ın RHCOS önbelleğini de silin (yaklaşık 1 GB veya daha fazla; sır değildir, yalnızca yer kaplar):

```bash
rm -f ~/.cache/agent/image_cache/coreos-x86_64.iso
```

**Temizliği doğrulama:** `sudo virsh list --all` çıktısında `ocp-*` yok (ENV-07); `ls ~/ocp-install/` çıktısında `ocp` yok; `curl -sI http://192.168.100.10:8080/ocp/agent.x86_64.iso` → `404`. Hybrid Cloud Console'daki cluster listesinde eski cluster'ı arşivleyin (menü yolu doğrulanmalı; ENV-08 Faz H.2).

## Challenge

1. **Rendezvous kanıtı:** Cluster kurulduktan sonra, yalnızca `oc` komutlarıyla `master0`'ın rendezvous host olduğuna dair dolaylı kanıt bulun. Hangi alan veya sıralama bunu gösterir? Kanıtınız neden "kesin" değil, "tutarlı" sayılır?
2. **Kurulum kaydı:** PRJ-03 adım 2 için bir kurulum kaydı yazın: her kararın (topoloji, V2, makine ağı, kök disk ipucu, NTP kaynağı) bir cümlelik gerekçesi; zaman çizelgesi (ISO üretimi, ilk açılış, `bootstrap-complete`, `install-complete`); karşılaşılan sorunlar ve çözümleri. Sır yok.
3. **V1 ile yeniden kurulum (donanım ve zaman varsa):** Cluster'ı Temizlik bölümündeki gibi sökün, DNS'i V1'e çevirin (`forward.zone`/`reverse.zone` içindeki V1 blokları), helper HAProxy'yi durdurun ve `install-config.ha-vip.yaml` ile yeniden kurun. Kurulumdan sonra VIP'leri hangi node'un taşıdığını nasıl bulursunuz?

**İpucu:** 1 için node nesnelerinin oluşturulma zamanına bakın. 3 için VIP'i taşıyan bileşenler cluster'ın kendi namespace'lerinde Pod olarak çalışır. (Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Donanım gerçeği:** Bu lab öğrenci başına yapılamaz. Sınıfta eğitmen tek bir ENV-08 veya `ENV-07 (tek host)` ortamında canlı kurar; öğrenciler Adım 1–3'ü kendi helper'larında (crc-host veya kendi RHEL 10 makineleri) yapar, Adım 4–5'i pull secret'ları varsa kendileri dener, Adım 6–10'u izler. Donanım yoksa kurulum yerine sahibin kayıtlı kanıtı (`evidence/LAB-18-08/`) izletilir; kanıt henüz yok, uydurma çıktı gösterilmez.
- **Süre dağılımı:** Hazırlık (ön kontrol + Adım 1–5) ~60 dk; açılış ve izleme ~90 dk (bekleme); doğrulama ve temizlik ~30 dk. ISO'yu ders öncesi **üretmeyin** (zaman penceresi); ama RHCOS imajının önbelleğe alınması için aynı sürümle bir gün önce bir deneme ISO'su üretip silmek indirme süresini kısaltabilir (önbellek davranışı doğrulanmalı).
- **Bekleme yerleşimi:** Adım 8 sırasında S8 (compact ↔ 3+N, ikinci gün), S9 (Assisted Installer, karşılaştırma), S10 (UPI) anlatılır; öğrenciler LAB-18-14'ü bu sırada yapabilir.
- **Vurgulanacak noktalar:** (1) Installer DNS'i ve yük dengeleyiciyi kurmaz; V2'de ikisi de helper'dadır. (2) Rendezvous host ve TCP 8090: ayrı bootstrap makinesi yok. (3) MAC eşleşmesi ve kök disk ipucu. (4) Dosyalar tüketilir; yedek şart. (5) ISO, `auth/` ve yedekler sırdır.
- **Parola ve ekran paylaşımı:** `agent wait-for install-complete` son satırlarda `kubeadmin` parolasını açık metin yazar ve log dosyasına da kaydeder. Projeksiyonda komutun sonunu göstermeden önce paylaşımı durdurun veya terminali küçültün; parola göründüyse ders sonunda `kubeadmin`'i kaldırmayı veya cluster'ı yeniden kurmayı planlayın.
- **Takılma noktaları:** Yedek almadan ISO üretmek; `cat install-config.yaml` ile pull secret'ı ekrana basmak; kurulum dizinini "auth/ hariç" diye paylaşmak (log dosyası parolayı içerir); fazla/eksik makine açmak; `restorecon`'u atlamak; TUI ile etkileşime geçip çıkmayı unutmak; kurulum biterken `tmux` olmadan SSH'ın kopması.
- **Sınıfa sorular:** "Rendezvous host neden en son yeniden başlar?" · "`compute.replicas: 2` yazıp üç worker açsaydık ne olurdu?" · "V2'de helper kapanırsa ne olur?"
- Ayrıntılı zaman planı ve demo: `instructor/notes.md` (S7–S10), `instructor/demo-script.md` (Demo C).

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08); cluster kurulumu provası yapılmadı |
| Tarih | 2026-12-08 |
| Ortam | — (hedef: ENV-08 veya `ENV-07 (tek host)`, OpenShift 5.0.3 ve 4.22.24). Donanım henüz kurulmadı |
| Kanıt | — (`evidence/LAB-18-08/` henüz yok) |
| Statik kontrol | Komut adları (`agent create image`, `agent create cluster-manifests`, `agent wait-for bootstrap-complete/install-complete`), `AgentConfig` `v1beta1`, ISO adı `agent.x86_64.iso`, TUI pull check davranışı, `wait-for` örnek çıktıları openshift-docs `enterprise-5.0` ve `enterprise-4.22` dallarında doğrulandı (iki dalda aynı). Örnek dosyalar infra-engineer tarafından statik doğrulandı |
| Açık engeller (doğrulanmalı) | `agent create image` `INFO` satırları ve kurulum dizinindeki dosya listesi; `cluster-manifests/` dosya ve alan adları; ISO'nun sertifika geçerlilik penceresi; açılış sırasının zorunluluğu; rendezvous host servis adları; virtio NIC adı `enp1s0`; `--osinfo` değeri; `isohybrid` paketi; ilk 24 saat kuralının 5.0'daki ayrıntısı; gerçek süreler. Kapatılanlar (teknik inceleme 2026-12-08): `install-complete` parolayı her zaman açık metin yazar ve log dosyasına kaydeder (installer kaynak kodu); KVM üzerinde `platform: none` "test edilmemiş platform" sayılır (lab amaçlı, desteklenmiyor) |

## Kaynaklar

- Agent-based Installer kavramları, platform ve topolojiler: openshift-docs `modules/understanding-agent-install.adoc` (`enterprise-5.0`, `enterprise-4.22`) — <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/understanding-agent-install.adoc> — 2026-12-08
- ISO üretimi ve açılış (`agent.x86_64.iso`, `isohybrid --uefi`): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installing-ocp-agent-boot.adoc> — 2026-12-08
- Agent konsol uygulaması (pull check): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installing-ocp-agent-tui.adoc> — 2026-12-08
- Kurulumu izleme (`agent wait-for`): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installing-ocp-agent-verify.adoc> — 2026-12-08
- `wait-for install-complete` parola satırı ve log dosyasına yazım: `openshift/installer` `cmd/openshift-install/command/waitfor.go` (`logComplete`) ve `cmd/openshift-install/command/log.go` (`SetupFileHook`) — <https://github.com/openshift/installer/blob/release-5.0/cmd/openshift-install/command/waitfor.go> (ve `release-4.22`) — 2026-12-08
- `platform: none` ile yük dengeleme: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/agent-install-load-balancing-none.adoc> — 2026-12-08
- Asgari kaynaklar: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-minimum-resource-requirements.adoc> — 2026-12-08
- Kursun kaynak ve sürüm kayıtları: [`docs/references.md`](../../../docs/references.md), [`versions.yaml`](../../../versions.yaml)
- Ortam kılavuzları: [ENV-08](../../../environments/ENV-08-physical-bare-metal/README.md), [`ENV-07 (tek host)`](../../../environments/ENV-07-three-node-compact/single-host-libvirt.md)
