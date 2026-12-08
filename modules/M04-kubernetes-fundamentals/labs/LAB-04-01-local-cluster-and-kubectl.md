# LAB-04-01 — Yerel Cluster ve `kubectl` ile İlk Temas

Bu labda `kind` ve `kubectl` araçlarını kurar, Podman üzerinde tek node'lu bir Kubernetes cluster'ı oluşturur ve `kubectl` ile cluster'ı keşfedersiniz: node'u, control plane bileşenlerini, kubeconfig context'ini ve API kaynaklarını.

| | |
|---|---|
| **Modül** | M04 — Kubernetes Temel Kavramları |
| **Seviye** | Seviye 0 |
| **Süre** | ~35 dk (düğüm image'ının ilk indirilmesi hariç) |
| **Uyumlu ortamlar** | ENV-02 — Podman üzerinde `kind` (tam) · ENV-00 Developer Sandbox ve ENV-01 OpenShift Local (cluster kurulumu yerine giriş; "Alternatif yol" bölümü) |
| **Gerekli yetki** | Kurulum makinesinde `sudo` (araçları `/usr/local/bin`'e koymak; RHEL 10'da `kernel-modules-extra` paketini kurmak ve çekirdek modüllerini yüklemek); cluster'da cluster-admin (yerel) |
| **Öğrenci başına ortam** | Kendi bilgisayarı veya kendi lab VM'i |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## Amaç

Bu lab sonunda:

- `kind` ve `kubectl`'i **kurabilecek** ve sürümlerinin uyumlu olduğunu **doğrulayabileceksiniz**.
- Bir yapılandırma dosyasıyla tek node'lu bir `kind` cluster'ı **oluşturabileceksiniz**.
- Node'un aslında bir Podman container'ı olduğunu ve control plane bileşenlerinin Pod olarak çalıştığını **gözlemleyebileceksiniz**.
- kubeconfig, context ve varsayılan namespace kavramlarını **açıklayabileceksiniz**.
- `kubectl api-resources` ve `kubectl explain` ile API'yi **keşfedebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık (ön kontroller ve kurulum):** 12 dk (RHEL 10'da çekirdek güncellemesi ve yeniden başlatma gerekirse +5 dk) · **Uygulama:** 20 dk · **Temizlik:** 3 dk + challenge (isteğe bağlı) 10 dk
- **Uzun bekleme:** `kind create cluster` ilk çalıştırmada düğüm image'ını (`kindest/node`, Docker Hub'dan) indirir. Bağlantınıza göre birkaç dakika sürebilir. Sınıfta bu indirme ödev olarak önceden yaptırılır.
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] M03 tamamlandı; Podman çalışıyor (`podman run --rm quay.io/podman/hello` başarılı, M00 LAB-00-05).
- [ ] M04 ders notunun 3. bölümünü ve 5.1–5.5 bölümlerini okudunuz.
- [ ] (macOS/Windows) Podman machine çalışıyor: `podman machine list` → `Currently running`.
- [ ] (GCP VM) OpenShift Local aynı VM'deyse durdurulmuş: `crc status` → `Stopped` (veya `crc` kurulu değil).
- [ ] Ön kontrol:

```bash
podman version --format '{{.Client.Version}}'
podman info --format 'cgroup={{.Host.CgroupsVersion}} rootless={{.Host.Security.Rootless}}'
uname -m
```

**Açıklama:** İlk komut Podman sürümünü yazar; rootless `kind` için en az 3.0 gerekir. İkincisi Podman'ın kullandığı cgroup sürümünü ve rootless çalışıp çalışmadığını gösterir; `--format` ile `podman info` çıktısından yalnızca istediğiniz alanlar yazdırılır. `uname -m` işlemci mimarisini yazar (`x86_64` veya `aarch64`/`arm64`); indireceğiniz dosyaları buna göre seçeceksiniz.

Beklenen: `5.x` veya daha yeni bir sürüm; `cgroup=v2 rootless=true`; `x86_64` (GCP VM) veya `arm64` (Apple Silicon).

> **Not:** macOS ve Windows'ta `podman info` Podman machine'in içindeki Linux'u raporlar. Windows'ta Podman machine'i bu labda rootful yapacağınız için orada `rootless=false` görmeniz beklenir (Adım 1b).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-02 — RHEL 10 lab VM (GCP, PAYG), rootless Podman | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, Podman 6.1.4, `kind` v0.33.0, 2026-12-08) | RHEL 10'da iptables çekirdek modülleri `kernel-modules-extra` paketindedir (GCP RHEL 10.3 image'ında hazır kurulu geldi); modüller yüklenmeden cluster ağı çalışmaz (Adım 1a). Provada kube-proxy `nftables` kipinde çalıştı, SELinux `Enforcing` iken `kind` sorunsuz kuruldu. VM'in kendisi durdurulup başlatılmadı; yalnızca node container'ı `podman stop`/`podman start` ile denendi. |
| ENV-02 — Fedora / diğer Linux, rootless Podman | DOCUMENTED | `systemd` 252'den eskiyse cgroup devri elle açılır (Adım 1a). |
| ENV-02 — macOS + Podman machine | DOCUMENTED | Rootless/rootful gereksinimi doğrulanmalı. Podman machine'e yeterli bellek verin (Adım 1b). |
| ENV-02 — Windows + Podman machine (WSL2) | DOCUMENTED | Komutlar bir WSL2 Linux dağıtımının bash terminalinde, Linux ikilileriyle çalıştırılır (Adım 1c). Podman machine rootful olmalı (Podman Desktop belgesi). WSL2 içinden Podman machine'e bağlanma yolu doğrulanmalı. |
| ENV-00 Developer Sandbox | DOCUMENTED (doğrulanmadı) | Cluster kurulmaz. `kubectl get nodes` ve `kube-system` adımları `Forbidden` verir; yalnızca "Alternatif yol" ve Adım 8–9 yapılır. |
| ENV-01 OpenShift Local | DOCUMENTED (doğrulanmadı) | Cluster kurulmaz; `oc login` ile bağlanılır. `kubeadmin` ile Adım 5–7'nin karşılığı yapılabilir. |

## Senaryo

Kubernetes öğrenmek için tam yetkili, istediğiniz zaman silip yeniden kurabileceğiniz, ücretsiz bir cluster'a ihtiyacınız var. `kind`, her Kubernetes node'unu bir container olarak çalıştırır; M03'te öğrendiğiniz Podman bu container'ın çalışma ortamıdır. Bu labdan sonraki bütün M04 lablarında bu cluster'ı kullanacaksınız.

Oluşturulacaklar: (Linux) gerekirse `kernel-modules-extra` paketi ve `/etc/modules-load.d/iptables.conf` dosyası; `kind` ve `kubectl` programları (`/usr/local/bin` altında); `~/m04/kind-m04.yaml` cluster yapılandırma dosyası; `m04` adlı `kind` cluster'ı (Podman'da `m04-control-plane` container'ı); `~/.kube/config` içinde `kind-m04` context'i. Cluster ve araçlar modül sonuna kadar **kalır**.

```mermaid
flowchart LR
    K["kubectl<br/>(ana makinede)"] -->|"https://127.0.0.1:RASTGELE_PORT<br/>~/.kube/config → context kind-m04"| API
    subgraph HOST["Ana makine veya Podman machine"]
        subgraph NODE["Podman container: m04-control-plane"]
            API["kube-apiserver"]
            OTHERS["etcd, scheduler,<br/>controller-manager,<br/>CoreDNS, kube-proxy"]
            PODS["Sizin Pod'larınız<br/>(sonraki lablar)"]
        end
    end
    HP["Ana makine 127.0.0.1:30080"] -->|extraPortMappings| NODE
```

## Adımlar

### Adım 1 — Ana makineyi hazırlayın

#### 1a. Linux (RHEL 10 GCP VM dahil)

Podman kurulu değilse kurun (RHEL'de paketler RHUI depolarından gelir; PAYG VM'ini kaydetmeniz gerekmez):

```bash
command -v podman || sudo dnf install -y podman
```

**Açıklama:** `command -v podman` Podman'ın yolunu yazar; bulamazsa sıfırdan farklı kodla döner ve `||` sağdaki kurulum komutunu çalıştırır.

`kind` belgelerinin rootless Podman için istediği üç koşulu kontrol edin:

```bash
podman info --format '{{.Host.CgroupsVersion}}'
systemctl --version | head -n 1
lsmod | grep -E '^(ip_tables|iptable_nat|ip6_tables|ip6table_nat) ' || echo "iptables modulleri yuklu degil"
```

**Açıklama:**

- **cgroup v2:** `v2` yazmalıdır. RHEL 9 ve 10 varsayılan olarak cgroup v2 kullanır.
- **cgroup devri (delegation):** Rootless container'ların CPU sınırlarını yönetebilmesi için `systemd`'nin `cpu` denetleyicisini kullanıcı servislerine devretmesi gerekir. `kind` belgelerine göre bu `systemd` **252 ve üzeri** sürümlerde varsayılan olarak açıktır. Çıktıdaki `systemd NNN` sayısına bakın.
- **iptables çekirdek modülleri:** Rootless container'lar çekirdek modülü yükleyemez; cluster içi ağ bileşenleri (kube-proxy, ağ eklentisi `kindnet`) `ip_tables`, `iptable_nat`, `ip6_tables`, `ip6table_nat` modüllerinin ana makinede önceden yüklü olmasını ister. `kind` rootless belgesine göre bu modüller yüklenmezse ağ bileşenlerinin çoğu bozulur. `lsmod` yüklü modülleri listeler.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
v2
systemd 257 (257-33.el10-g990eeb4)
iptables modulleri yuklu degil
```

`systemd` sürümü 252'den küçükse `kind` rootless belgesindeki `Delegate=yes` adımını uygulayın (bölüm "Kaynaklar"). RHEL 10'da bu gerekmez.

**RHEL 10'da önce `kernel-modules-extra` paketini kurun.** RHEL 10'da iptables, ip6tables, ipset ve ebtables araçlarına ait bütün çekirdek modülleri varsayılan kurulumda gelmeyen `kernel-modules-extra` paketine taşındı. RHEL 10.2 çekirdeğinde iptables'ın nftables üzerindeki uyumluluk modülleri (`nft_compat`, `xt_CT`) de bu pakete geçti. Paket kurulu değilse aşağıdaki modül yükleme adımı "modül bulunamadı" hatası verir ve cluster içi ağ çalışmaz.

```bash
sudo dnf install -y kernel-modules-extra
uname -r
rpm -q kernel-modules-extra
modinfo -n ip_tables
```

**Açıklama:**

- `sudo dnf install -y kernel-modules-extra` paketi kurar (`-y` onay sormadan devam eder). Paket zaten kuruluysa `dnf` "Nothing to do" der.
- `uname -r` **çalışan** çekirdeğin sürümünü yazar; `rpm -q kernel-modules-extra` kurulu paket(ler)in sürümünü yazar. Modüller yalnızca sürümü çalışan çekirdekle **aynı** olan paketten yüklenebilir. İki sürüm eşleşmelidir.
- `modinfo -n ip_tables` modül dosyasının yolunu yazar; yol `/lib/modules/ÇALIŞAN_SÜRÜM/` ile başlıyorsa modül bu çekirdek için hazırdır. `modinfo: ERROR: Module ip_tables not found.` görürseniz paket çalışan çekirdekle eşleşmiyordur.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
Package kernel-modules-extra-6.12.0-264.22.1.el10_3.x86_64 is already installed.
Package kernel-modules-extra-6.12.0-264.24.1.el10_3.x86_64 is already installed.
Dependencies resolved.
Nothing to do.
Complete!
6.12.0-264.24.1.el10_3.x86_64
kernel-modules-extra-6.12.0-264.22.1.el10_3.x86_64
kernel-modules-extra-6.12.0-264.24.1.el10_3.x86_64
/lib/modules/6.12.0-264.24.1.el10_3.x86_64/kernel/net/ipv4/netfilter/ip_tables.ko.xz
```

GCP'nin RHEL 10.3 PAYG image'ında `kernel-modules-extra` hazır kurulu gelir; çekirdek güncellemesinden sonra eski ve yeni çekirdeğe ait iki paket yan yana durur. Önemli olan, listede çalışan çekirdekle (`uname -r`) **aynı** sürümlü bir paketin bulunmasıdır (burada `264.24.1`). Modül dosyası `extra/` altında değil, normal `kernel/` ağacındadır; `rpm -qf "$(modinfo -n ip_tables)"` komutu dosyanın `kernel-modules-extra` paketinden geldiğini gösterir.

Sürümler eşleşmiyorsa (`dnf` yeni bir çekirdek için paket kurduysa, VM ise hâlâ eski çekirdekle çalışıyorsa) çekirdeği güncelleyip VM'i yeniden başlatın, ardından üç kontrol komutunu tekrarlayın:

```bash
sudo dnf upgrade -y kernel
sudo systemctl reboot
```

**Açıklama:** `dnf upgrade -y kernel` en yeni çekirdeği kurar; `kernel-modules-extra` paketi o çekirdeğin sürümüyle zaten eşleşir. `systemctl reboot` makineyi yeniden başlatır; GCP'de SSH bağlantınız kopar, bir dakika sonra aynı `gcloud compute ssh` komutuyla yeniden bağlanın. Önemli olan `modinfo`'nun hata vermemesi ve yolun `/lib/modules/ÇALIŞAN_SÜRÜM/` ile başlamasıdır.

> **Not:** Bu paket yalnızca RHEL 10 (ve aynı paket düzenini izleyen dağıtımlar) içindir. macOS ve Windows'ta modüller Podman machine'in içindeki Linux'tadır; bu adımı yapmazsınız. Fedora ve diğer Linux dağıtımlarında önce `lsmod` kontrolünün sonucuna bakın.

Şimdi modülleri `kind` belgesindeki yöntemle açılışta yüklenecek şekilde ayarlayın:

> **İpucu:** Bu labda `<<'EOF'` ile oluşturduğunuz dosyaların hazır kopyaları kurs reposunda `modules/M04-kubernetes-fundamentals/labs/files/lab-04-01/` klasöründedir. Dosyaları yine kendiniz yazın; bir hata ararken kendi dosyanızı hazır kopyayla karşılaştırın: `REPO=~/openshift` (repoyu klonladığınız dizin) ve ardından `diff -u ~/m04/kind-m04.yaml "$REPO/modules/M04-kubernetes-fundamentals/labs/files/lab-04-01/kind-m04.yaml"`. Çıktı boşsa iki dosya aynıdır.

```bash
sudo tee /etc/modules-load.d/iptables.conf > /dev/null <<'EOF'
ip6_tables
ip6table_nat
ip_tables
iptable_nat
EOF
sudo systemctl restart systemd-modules-load.service
lsmod | grep -E '^(ip_tables|iptable_nat|ip6_tables|ip6table_nat) '
```

**Açıklama:** `sudo tee DOSYA > /dev/null <<'EOF' ... EOF` aradaki satırları root yetkisiyle dosyaya yazar (M01'deki `sudo tee` yöntemi; `<<'EOF'` bir "here document"tır ve tırnaklı `EOF` içerikte değişken açılmasını engeller). `/etc/modules-load.d/` altındaki her satır açılışta yüklenecek bir modül adıdır. `systemd-modules-load` servisini yeniden başlatmak modülleri hemen yükler. Son komut dört modülü listelemelidir.

> **Uyarı:** `systemd-modules-load` hata verirse veya son komut dört modülü listelemiyorsa devam etmeyin. `sudo journalctl -u systemd-modules-load --no-pager | tail -n 20` ile hangi modülün yüklenemediğine bakın; neredeyse her zaman neden `kernel-modules-extra` paketinin eksik olması veya çalışan çekirdekle eşleşmemesidir (yukarıdaki adım). `kind` cluster'ı bu modüller olmadan da oluşturulabilir, ama Service'ler, NodePort ve DNS gibi ağ işlevleri çalışmaz; bu modüldeki lablar bu işlevlere dayanır.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08, son komut):**

```text
iptable_nat            12288  0
ip_tables              28672  1 iptable_nat
ip6table_nat           12288  0
ip6_tables             32768  1 ip6table_nat
```

> **Not:** RHEL 10.2 ve sonrasında `nft_compat` ve `xt_CT` gibi uyumluluk modülleri de `kernel-modules-extra` içindedir. 2026-12-08 RHEL 10.3 provasında bu dört modül yeterli oldu: `nft_compat` ve `xt_CT` gerekmedi; cluster kurulunca `iptable_filter`, `iptable_mangle`, `xt_conntrack`, `xt_MASQUERADE` gibi modüller kendiliğinden yüklendi. Kendi makinenizde kube-proxy veya `kindnet` Pod'larının günlüğünde `missing kernel module?` gibi bir hata görürseniz o modülü `sudo modprobe MODÜL_ADI` ile yükleyin, çalıştıysa `/etc/modules-load.d/iptables.conf` dosyasına ekleyin ve modül adını eğitmeninize bildirin.

> **Uyarı — SELinux'u kapatmayın:** İnternette `kind` sorunları için `setenforce 0` önerisi görebilirsiniz (eski bir Fedora sürümüne ait bilinen sorun). SELinux'u kapatmak bir çözüm değildir. `kind create cluster` SELinux kaynaklı bir hata verirse `sudo ausearch -m avc -ts recent` çıktısını kaydedip eğitmeninize iletin.

#### 1b. macOS ve Windows (Podman machine)

`kind` cluster'ı Podman machine'in içinde çalışır; ona yeterli kaynak verin:

```bash
podman machine inspect --format '{{.Resources.CPUs}} CPU, {{.Resources.Memory}} MiB bellek'
```

**Açıklama:** `podman machine inspect` varsayılan Podman machine'in ayarlarını gösterir. Bu kurs için en az 2 CPU ve 4096 MiB bellek önerilir (öneri; ölçülmedi).

Değerler düşükse ve bilgisayarınızın belleği yetiyorsa makineyi durdurup kaynaklarını artırın:

```bash
podman machine stop
podman machine set --cpus 2 --memory 4096
podman machine start
```

**Windows'ta ek olarak** Podman Desktop belgesine göre `kind` için Podman machine'in rootful olması gerekir:

```bash
podman machine stop
podman machine set --rootful
podman machine start
```

> **Not:** Windows'ta (WSL2) `podman machine set --cpus/--memory` desteklenmeyebilir; WSL2'nin kaynakları `.wslconfig` dosyasıyla ayarlanır (doğrulanmalı). macOS'ta rootless Podman machine ile `kind` çalışmazsa aynı `--rootful` adımını deneyin ve sonucu not edin (doğrulanmalı). 8 GB bellekli bir bilgisayarda Podman machine'e 4 GB vermek bilgisayarı yavaşlatabilir; bu durumda lab VM'ini veya ENV-00'ı kullanın.

#### 1c. Windows: komutları WSL2 içindeki Linux'ta çalıştırın

Bu modüldeki bütün komutlar **bash** için yazılmıştır: `export`, `$(...)`, `<<'EOF'` here document'ları, `source <(...)`, `grep`, `sed`. Bunlar PowerShell'de çalışmaz. Windows kullanıyorsanız:

1. Adım 1b'deki `podman machine ...` komutlarını Windows terminalinde (PowerShell) çalıştırın; Podman machine'i Windows yönetir.
2. Adım 2'den itibaren **her şeyi** bir WSL2 (Windows Subsystem for Linux 2) Linux dağıtımının bash terminalinde yapın ve araçların **Linux** ikililerini kurun (Adım 2 ve 3'teki "Linux" bölümleri). Windows'a ait `kind.exe`/`kubectl.exe` dosyalarını kullanmayın; kubeconfig ve ortam değişkenleri iki dünyada ayrı tutulur ve karışıklık çıkar.
3. WSL2 terminalinde `podman` komutunun Podman machine'e bağlandığını kontrol edin:

```bash
podman info --format 'rootless={{.Host.Security.Rootless}}'
```

**Açıklama:** Rootful Podman machine'e bağlıysanız `rootless=false` görürsünüz. Komut bulunamazsa veya `Cannot connect to Podman` derse WSL2 dağıtımınız Podman machine'e bağlı değildir.

> **Uyarı — doğrulanmalı:** WSL2 dağıtımından Podman machine'e bağlanmanın önerilen yolu (Podman machine'in kendi WSL2 dağıtımına `podman machine ssh` ile girmek veya ayrı bir dağıtımdan uzak bağlantı kurmak) bu kursta henüz denenmedi. Windows'ta takılırsanız vakit kaybetmeden GCP'deki RHEL 10 lab VM'ine veya ENV-00'a ("Alternatif yol") geçin.

### Adım 2 — `kind`'ı kurun

#### Linux

```bash
mkdir -p ~/m04 && cd ~/m04
ARCH=$(uname -m | sed -e 's/x86_64/amd64/' -e 's/aarch64/arm64/')
curl -LO "https://kind.sigs.k8s.io/dl/v0.33.0/kind-linux-${ARCH}"
curl -LO "https://kind.sigs.k8s.io/dl/v0.33.0/kind-linux-${ARCH}.sha256sum"
sha256sum --check "kind-linux-${ARCH}.sha256sum"
sudo install -o root -g root -m 0755 "kind-linux-${ARCH}" /usr/local/bin/kind
rm "kind-linux-${ARCH}" "kind-linux-${ARCH}.sha256sum"
kind version
```

**Açıklama:**

- `ARCH=...` satırı `uname -m` çıktısını indirme adreslerindeki adlara çevirir (`x86_64` → `amd64`, `aarch64` → `arm64`); `sed -e` iki değiştirme kuralını sırayla uygular.
- `curl -LO URL`: `-L` yönlendirmeleri izler, `-O` dosyayı adresteki adla kaydeder.
- `.sha256sum` dosyası ikili dosyanın beklenen özet değerini içerir; `sha256sum --check` indirdiğiniz dosyanın bozulmadığını ve değiştirilmediğini doğrular. `kind-linux-amd64: OK` görmelisiniz.
- `sudo install -o root -g root -m 0755 KAYNAK HEDEF` dosyayı kopyalar, sahibini root yapar ve izinlerini `rwxr-xr-x` olarak ayarlar (M01 5.4). `/usr/local/bin` normal kullanıcının `PATH`'inde bulunur.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08, son satırlar):**

```text
kind-linux-amd64: OK
kind v0.33.0 go1.26.7 linux/amd64
```

#### macOS

```bash
mkdir -p ~/m04 && cd ~/m04
ARCH=$(uname -m | sed -e 's/x86_64/amd64/' -e 's/aarch64/arm64/')
curl -LO "https://kind.sigs.k8s.io/dl/v0.33.0/kind-darwin-${ARCH}"
curl -LO "https://kind.sigs.k8s.io/dl/v0.33.0/kind-darwin-${ARCH}.sha256sum"
shasum -a 256 -c "kind-darwin-${ARCH}.sha256sum"
sudo mkdir -p /usr/local/bin
sudo install -m 0755 "kind-darwin-${ARCH}" /usr/local/bin/kind
rm "kind-darwin-${ARCH}" "kind-darwin-${ARCH}.sha256sum"
kind version
```

**Açıklama:** macOS'ta `uname -m` Apple Silicon'da `arm64`, Intel Mac'te `x86_64` yazar. `ARCH=...` satırı Linux'takiyle aynıdır: `x86_64` değerini dosya adlarındaki `amd64`'e çevirir, `arm64`'e dokunmaz; böylece aynı komut iki Mac türünde de çalışır. `sha256sum` yerine macOS'un `shasum -a 256 -c` komutu kullanılır.

#### Windows (WSL2)

WSL2 Linux terminalinizde yukarıdaki **Linux** komutlarını aynen çalıştırın (Adım 1c). WSL2 dağıtımınız x86_64 ise `kind-linux-amd64` iner.

> **İpucu:** Homebrew kullanıyorsanız `brew install kind kubernetes-cli` de resmî belgelerde geçen bir yoldur. Paket yöneticileri en güncel sürümü kurar; kurstaki sürümlerle farkı Adım 9'da kontrol edin.

### Adım 3 — `kubectl`'i kurun

`kind`, `kubectl`'i kurmaz. Kurs sürümü v1.37.3'tür (Kubernetes'in 2026-12-07 tarihli kararlı sürümü).

#### Linux

```bash
cd ~/m04
ARCH=$(uname -m | sed -e 's/x86_64/amd64/' -e 's/aarch64/arm64/')
curl -LO "https://dl.k8s.io/release/v1.37.3/bin/linux/${ARCH}/kubectl"
curl -LO "https://dl.k8s.io/release/v1.37.3/bin/linux/${ARCH}/kubectl.sha256"
echo "$(cat kubectl.sha256)  kubectl" | sha256sum --check
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
rm kubectl kubectl.sha256
kubectl version --client
```

**Açıklama:** Kubernetes'in `.sha256` dosyası yalnızca özet değeri içerir, dosya adı içermez; bu yüzden `echo "ÖZET  kubectl"` ile `sha256sum`'ın beklediği "özet, iki boşluk, dosya adı" satırını kendiniz oluşturursunuz. Bu yöntem resmî kurulum sayfasındakiyle aynıdır. `kubectl version --client` yalnızca istemcinin sürümünü yazar (cluster'a bağlanmaz).

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
kubectl: OK
Client Version: v1.37.3
Kustomize Version: v5.8.1
```

#### macOS

```bash
cd ~/m04
ARCH=$(uname -m | sed -e 's/x86_64/amd64/' -e 's/aarch64/arm64/')
curl -LO "https://dl.k8s.io/release/v1.37.3/bin/darwin/${ARCH}/kubectl"
curl -LO "https://dl.k8s.io/release/v1.37.3/bin/darwin/${ARCH}/kubectl.sha256"
echo "$(cat kubectl.sha256)  kubectl" | shasum -a 256 --check
sudo install -m 0755 kubectl /usr/local/bin/kubectl
rm kubectl kubectl.sha256
kubectl version --client
```

**Açıklama:** `ARCH` satırı Adım 2'deki macOS komutuyla aynıdır; Apple Silicon'da `arm64`, Intel Mac'te `amd64` olur. Gerisi Linux ile aynıdır.

#### Windows (WSL2)

WSL2 Linux terminalinizde yukarıdaki **Linux** komutlarını aynen çalıştırın.

> **Not:** Lab VM'inizde OpenShift Local kuruluysa `crc oc-env` ile `PATH`'e eklenen `oc` da vardır. `oc`, `kubectl` komutlarının hepsini içerir; yine de bu modülde upstream `kubectl` kullanılır.

### Adım 4 — Cluster yapılandırma dosyasını yazın

```bash
cd ~/m04
cat > kind-m04.yaml <<'EOF'
# kind cluster for module M04: a single control-plane node
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
name: m04
networking:
  # kube-proxy writes Service rules with nftables (RHEL 10 default); fallback: "iptables"
  kubeProxyMode: "nftables"
nodes:
- role: control-plane
  image: kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5
  extraPortMappings:
  # NodePort used in LAB-04-04, reachable as http://localhost:30080 on the host
  - containerPort: 30080
    hostPort: 30080
    listenAddress: "127.0.0.1"
    protocol: TCP
EOF
cat kind-m04.yaml
```

**Açıklama:**

- Bu dosya bir Kubernetes nesnesi değil, `kind`'ın kendi yapılandırmasıdır; ama biçimi tanıdık gelecek: `kind` ve `apiVersion` alanları.
- `name: m04` cluster'ın adıdır. Node container'ı `m04-control-plane`, kubeconfig context'i `kind-m04` adını alır.
- `networking.kubeProxyMode: "nftables"` kube-proxy'nin Service kurallarını hangi çekirdek altyapısıyla yazacağını seçer. `kind`'ın varsayılanı `iptables`'tır; `nftables` kipini Kubernetes v1.31 ve sonrası için destekler. RHEL 10'da paket filtreleme altyapısı nftables'tır ve eski iptables modülleri ayrı pakete (`kernel-modules-extra`) taşınmıştır; bu yüzden kursun varsayılanı olarak `nftables` seçilmiştir. Aynı dosya macOS ve Windows'ta da kullanılır.
- `image:` Kubernetes sürümünü belirleyen düğüm image'ıdır. `kind` v0.33.0 sürüm notlarındaki v1.37.0 image'ı **digest ile** sabitlenmiştir; sürüm notları tag'in tek başına aynı image'ı garanti etmediğini söyler.
- `extraPortMappings`, node container'ının 30080 portunu ana makinenin 30080 portuna bağlar; `podman run -p 127.0.0.1:30080:30080` ile aynı fikir. LAB-04-04'te NodePort Service'e ana makineden bu yolla erişeceksiniz. `listenAddress: "127.0.0.1"` portu yalnızca bu makineden erişilebilir yapar. 30080, 1024'ten büyük olduğu için rootless Podman bu portu açabilir.

> **Uyarı — yedek yol:** `nftables` kipi 2026-12-08'de RHEL 10.3 GCP VM'inde denendi ve çalıştı (Adım 7 kontrolü `mode: nftables`; LAB-04-04'teki ClusterIP ve NodePort erişimi bu kiple geçti). Kendi makinenizde Adım 7'de `kube-proxy-...` Pod'u `Running` değilse (`CrashLoopBackOff`, `Error`) veya `kubectl logs -n kube-system -l k8s-app=kube-proxy` çıktısında `nftables` ile ilgili hata görürseniz **yedek yol** `iptables` kipidir: `networking:` bloğundaki üç satırı silin (veya değeri `"iptables"` yapın), `kind delete cluster --name m04` ile cluster'ı silip Adım 5'i tekrarlayın. `iptables` kipi de Adım 1a'daki `kernel-modules-extra` paketine ve modüllere ihtiyaç duyar. Hangi kiple çalıştığını eğitmeninize bildirin.

> **Not:** Bu dosyanın hazır kopyası `labs/files/lab-04-01/kind-m04.yaml` içindedir. Dosyadaki düğüm image'ı digest'i `versions.yaml` → `m04_kind_stack` kaydıyla aynıdır; sürüm yükseltilirken ikisi birlikte güncellenir.

> **Not:** `kind` belgesi, `listenAddress`'i `127.0.0.1`'e bağlamanın bazı ortamlarda erişimi etkileyebileceğini söyler. macOS/Windows'ta LAB-04-04'teki NodePort adımı çalışmazsa bu satırı silip cluster'ı yeniden oluşturmanız gerekebilir (doğrulanmalı).

### Adım 5 — Cluster'ı oluşturun

```bash
export KIND_EXPERIMENTAL_PROVIDER=podman
echo 'export KIND_EXPERIMENTAL_PROVIDER=podman' >> ~/.bashrc
kind create cluster --config ~/m04/kind-m04.yaml
```

**Açıklama:**

- `kind` Docker, Podman veya nerdctl'yi kendisi bulmaya çalışır. `KIND_EXPERIMENTAL_PROVIDER=podman` bu seçimi Podman'a sabitler. Değişkenin adındaki "EXPERIMENTAL" kelimesi, Podman sağlayıcısının `kind`'ın birincil sağlayıcısı (Docker) kadar test edilmediğini hatırlatır. İkinci satır, değişkeni yeni terminallerde de geçerli olsun diye `~/.bashrc` dosyasına ekler (macOS'ta varsayılan shell `zsh` ise `~/.zshrc`). Windows'ta bu iki satırı WSL2 Linux terminalinde çalıştırın (Adım 1c); `export` bir bash komutudur, PowerShell'de karşılığı farklıdır ve bu kursta kullanılmaz.
- `kind create cluster --config DOSYA` cluster'ı yapılandırma dosyasına göre oluşturur: düğüm image'ını çeker, node container'ını başlatır, Kubernetes'i kurar, ağ eklentisini ve varsayılan StorageClass'ı yükler, kubeconfig'inize `kind-m04` context'ini yazar ve onu etkin context yapar.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; simgeler ve ara `•` satırları çıkarıldı):**

```text
using podman due to KIND_EXPERIMENTAL_PROVIDER
enabling experimental podman provider
Creating cluster "m04" ...
 ✓ Ensuring node image (kindest/node:v1.37.0)
 ✓ Preparing nodes
 ✓ Writing configuration
 ✓ Starting control-plane
 ✓ Installing CNI
 ✓ Installing StorageClass
Set kubectl context to "kind-m04"
You can now use your cluster with:

kubectl cluster-info --context kind-m04

Not sure what to do next? 😅  Check out https://kind.sigs.k8s.io/docs/user/quick-start/
```

Provada komut, düğüm image'ının indirilmesi dahil 31 saniyede bitti (GCP veri merkezi bağlantısı; ev bağlantısında daha uzun sürer).

> **İpucu:** cgroup ile ilgili bir hata alırsanız `kind` rootless belgesindeki yöntemi deneyin: `systemd-run --scope --user kind create cluster --config ~/m04/kind-m04.yaml`. Bu komut `kind`'ı kendi cgroup kapsamında başlatır.

> **İpucu — oturumu kapatınca cluster durmasın (Linux):** Rootless Podman container'ları, kullanıcınızın son oturumu kapandığında (ör. SSH bağlantısı koptuğunda) `systemd` tarafından durdurulabilir. Bunu önlemek için kullanıcınıza "oturum açık olmasa da servislerim çalışsın" (linger) izni verin: `loginctl enable-linger "$USER"` (yetki hatası verirse başına `sudo` ekleyin). Kontrol: `loginctl show-user "$USER" --property=Linger` → `Linger=yes`. 2026-12-08 provasında `Linger=yes` iken cluster ayrı SSH oturumları arasında (oturum kapanıp yenisi açılırken) ayakta kaldı; linger kapalıyken davranış denenmedi.

> **Uyarı:** `kind`'ı `sudo` ile çalıştırmayın. `sudo kind ...` cluster'ı root'un Podman'ında (rootful) oluşturur ve kubeconfig'i root'un ev dizinine yazar; sonra normal kullanıcınızla `kubectl` cluster'ı bulamaz.

### Adım 6 — Node aslında bir container

```bash
kubectl cluster-info
kubectl get nodes -o wide
podman ps --format 'table {{.Names}}\t{{.Image}}\t{{.Ports}}'
```

**Açıklama:** `cluster-info` API sunucusunun ve CoreDNS'in adresini yazar. `get nodes -o wide` node listesini ek sütunlarla (iç IP, işletim sistemi, çekirdek, container çalışma zamanı) gösterir. `podman ps --format 'table ...'` çalışan container'ları belirttiğiniz sütunlarla listeler; Kubernetes'in "node" dediği şeyin `m04-control-plane` adlı bir Podman container'ı olduğunu görürsünüz.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; cluster oluşturulduktan 15 saniye sonra):**

```text
Kubernetes control plane is running at https://127.0.0.1:46865
CoreDNS is running at https://127.0.0.1:46865/api/v1/namespaces/kube-system/services/kube-dns:dns/proxy

To further debug and diagnose cluster problems, use 'kubectl cluster-info dump'.
NAME                STATUS     ROLES           AGE   VERSION   INTERNAL-IP   EXTERNAL-IP   OS-IMAGE                       KERNEL-VERSION                          CONTAINER-RUNTIME
m04-control-plane   NotReady   control-plane   15s   v1.37.0   10.89.0.2     <none>        Debian GNU/Linux 13 (trixie)   6.12.0-264.24.1.el10_3.x86_64 (amd64)   containerd://2.3.4
NAMES              IMAGE                                                                                           PORTS
m04-control-plane  docker.io/kindest/node@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5  127.0.0.1:30080->30080/tcp, 127.0.0.1:46865->6443/tcp
```

Gözlemler:

- `STATUS`: node iş yükü çalıştırmaya hazır olduğunda `Ready` olur. Cluster'ı oluşturduktan hemen sonra (yukarıdaki gibi ilk 15–30 saniye) ağ eklentisi daha hazır olmadığı için `NotReady` görmeniz normaldir; yarım dakika sonra komutu tekrarlayın. `ROLES control-plane`: tek node hem control plane hem iş yükü node'u.
- `OS-IMAGE` node container'ının içindeki dağıtımdır: `kind` v0.33.0 düğüm image'ı Debian 13 (`debian:trixie-slim`) tabanlıdır. Ana makineniz RHEL 10 olsa da node "Debian" görünür.
- `KERNEL-VERSION` ana makinenizin (veya Podman machine'in) çekirdeğidir: container'lar çekirdeği paylaşır (M03). Adım 1a'daki çekirdek modüllerinin node'un içinde değil ana makinede yüklenmesi bu yüzdendir.
- `CONTAINER-RUNTIME containerd`: node container'ının **içinde** Pod'ları `containerd` çalıştırır. Yani iç içe iki katman vardır: Podman node'u çalıştırır, node'un içindeki `containerd` ise sizin Pod'larınızı çalıştırır. OpenShift'te bu çalışma zamanı CRI-O'dur.
- `PORTS` sütununda 6443 (API sunucusunun portu) ana makinede rastgele bir porta, 30080 da 30080'e bağlı.
- `IMAGE` sütununda tag değil digest görünür: yapılandırma dosyasında image'ı digest ile sabitlediğiniz için Podman image'ı `kindest/node@sha256:...` adıyla çekti.

### Adım 7 — Control plane bileşenlerini görün

```bash
kubectl get namespaces
kubectl get pods -n kube-system -o wide
```

**Açıklama:** `get namespaces` hazır gelen namespace'leri listeler (ders notu 5.7). `-n kube-system` komutu Kubernetes'in kendi bileşenlerinin bulunduğu namespace'te çalıştırır.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; sütunlar kısaltıldı):**

```text
NAME                 STATUS   AGE
default              Active   36s
kube-node-lease      Active   36s
kube-public          Active   36s
kube-system          Active   36s
local-path-storage   Active   31s
NAME                                        READY   STATUS    RESTARTS   AGE   IP           NODE
coredns-559f6c778d-9lshk                    1/1     Running   0          27s   10.244.0.4   m04-control-plane
coredns-559f6c778d-tltx7                    1/1     Running   0          27s   10.244.0.2   m04-control-plane
etcd-m04-control-plane                      1/1     Running   0          34s   10.89.0.2    m04-control-plane
kindnet-dc67g                               1/1     Running   0          27s   10.89.0.2    m04-control-plane
kube-apiserver-m04-control-plane            1/1     Running   0          34s   10.89.0.2    m04-control-plane
kube-controller-manager-m04-control-plane   1/1     Running   0          34s   10.89.0.2    m04-control-plane
kube-proxy-5vkfq                            1/1     Running   0          27s   10.89.0.2    m04-control-plane
kube-scheduler-m04-control-plane            1/1     Running   0          34s   10.89.0.2    m04-control-plane
```

`local-path-storage` namespace'i `kind`'ın varsayılan StorageClass'ının (LAB-04-08) sağlayıcısını barındırır.

Ders notunun 5.2 bölümündeki diyagramla eşleştirin:

| Pod | Bileşen | Görevi (tek cümle) |
|---|---|---|
| `kube-apiserver-...` | API sunucusu | Bütün isteklerin girdiği kapı |
| `etcd-...` | etcd | Cluster durumunun veritabanı |
| `kube-scheduler-...` | Zamanlayıcı | Pod'lara node seçer |
| `kube-controller-manager-...` | Denetleyici yöneticisi | ReplicaSet, Deployment vb. denetleyicileri çalıştırır |
| `kube-proxy-...` | kube-proxy | Service trafiği için node üzerinde nftables (veya iptables) kuralları kurar |
| `coredns-...` | Cluster DNS'i | Service adlarını IP'ye çevirir |
| `kindnet-...` | Ağ eklentisi (CNI) | Pod'lara IP verir ve aralarında ağ kurar |

Bazı Pod'ların IP'si node'un IP'siyle aynıdır (`10.89.0.2`): bu bileşenler node'un ağını doğrudan kullanır. CoreDNS gibi diğerleri Pod ağından (`10.244.x.x`) IP alır.

kube-proxy'nin Adım 4'te seçtiğiniz kiple çalıştığını kontrol edin:

```bash
kubectl get configmap kube-proxy -n kube-system -o jsonpath='{.data.config\.conf}' | grep '^mode'
```

**Açıklama:** kube-proxy ayarlarını `kube-system` namespace'indeki `kube-proxy` adlı ConfigMap'ten (ders notu 5.12) okur. `-o jsonpath='{.data.config\.conf}'` yalnızca `config.conf` anahtarının içeriğini basar; anahtar adındaki nokta `\.` ile kaçırılır. `grep '^mode'` satır başında `mode` geçen satırı seçer.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
mode: nftables
```

> **Not:** Provada `kubectl logs -n kube-system -l k8s-app=kube-proxy` çıktısında `"Using nftables Proxier"` satırından hemen sonra iki kez `"Failed to list existing sets" err="receiveAckAware: netlink receive: no such file or directory"` hatası göründü (IPv4 ve IPv6). Bu satırlar kube-proxy ilk açıldığında, henüz kendi nftables tablosu yokken yazılır; ardından tablo oluşturuldu ve Service'ler LAB-04-04'te sorunsuz çalıştı. Pod `Running` ise bu iki satırı görmezden gelebilirsiniz.

`mode: iptables` görüyorsanız `kind-m04.yaml` dosyanızda `networking:` bloğu yoktur veya yedek yolu seçtiniz.

> **Not:** Yerel cluster'da cluster-admin olduğunuz için bunları görebiliyorsunuz. Developer Sandbox'ta `kube-system`'e erişiminiz yoktur; OpenShift'te control plane bileşenleri `openshift-` ile başlayan namespace'lerde ve Operator'ler tarafından yönetilir (M09).

### Adım 8 — kubeconfig ve context

```bash
kubectl config get-contexts
kubectl config current-context
kubectl config view --minify
```

**Açıklama:** `get-contexts` kubeconfig'teki bütün context'leri listeler; `*` etkin olanı gösterir. `current-context` yalnızca etkin olanın adını yazar. `config view --minify` yalnızca etkin context'in cluster, kullanıcı ve context kayıtlarını gösterir; sertifika ve anahtar verileri `DATA+OMITTED` / `REDACTED` olarak gizlenir.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; ilk komut):**

```text
CURRENT   NAME       CLUSTER    AUTHINFO   NAMESPACE
*         kind-m04   kind-m04   kind-m04
```

`NAMESPACE` sütunu boştur: context'e henüz bir varsayılan namespace yazılmadı, bu durumda `default` kullanılır. Aşağıdaki `set-context` komutlarından sonra sütunda `default` yazar.

Lab VM'inizde OpenShift Local'a daha önce `oc login` yaptıysanız listede `default/api-crc-testing:6443/developer` gibi başka context'ler de görürsünüz. Bu normaldir; tek bir kubeconfig dosyası birçok cluster'ı tutabilir.

> **Uyarı:** `cat ~/.kube/config` dosyayı gizleme yapmadan basar; içinde cluster'a **tam yetki** veren istemci sertifikası ve özel anahtar bulunur. Bu çıktıyı ekran görüntüsüne, sohbet kanalına veya `evidence/` dizinine koymayın. İnceleme için `kubectl config view` kullanın.

Varsayılan namespace'i deneyin:

```bash
kubectl get pods
kubectl config set-context --current --namespace=kube-system
kubectl get pods
kubectl config set-context --current --namespace=default
```

**Açıklama:** İlk `get pods` `default` namespace'ine bakar ve büyük olasılıkla `No resources found in default namespace.` yazar. Context'in varsayılan namespace'ini `kube-system` yapınca aynı komut Adım 7'deki Pod'ları gösterir. Son komut varsayılanı geri alır. "Kaynağım yok" sanılan durumların çoğu bu ayardan kaynaklanır.

### Adım 9 — API'yi keşfedin ve sürüm uyumunu kontrol edin

```bash
kubectl api-resources | head -n 15
kubectl api-resources | grep -E '^(pods|deployments|services|configmaps|cronjobs|ingresses) '
kubectl explain pod.spec
kubectl explain pod.spec.containers.image
kubectl version
```

**Açıklama:**

- `api-resources` cluster'ın bildiği bütün kaynak türlerini listeler. Sütunlar: `NAME` (çoğul ad), `SHORTNAMES` (kısa ad: `po`, `svc`, `deploy`), `APIVERSION` (manifest'te yazacağınız değer), `NAMESPACED` (namespace'e ait mi), `KIND` (manifest'teki `kind`).
- `explain pod.spec` Pod'un `spec` alanının belgesini, alt alanlarıyla birlikte gösterir; noktayla daha derine inersiniz. YAML yazarken "bu alan neydi, hangi düzeyde olmalı?" sorusunun cevabı buradadır.
- `kubectl version` istemci ve sunucu sürümlerini birlikte yazar.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; ikinci komut, boşluklar daraltıldı):**

```text
configmaps      cm       v1                       true    ConfigMap
pods            po       v1                       true    Pod
services        svc      v1                       true    Service
deployments     deploy   apps/v1                  true    Deployment
cronjobs        cj       batch/v1                 true    CronJob
ingresses       ing      networking.k8s.io/v1     true    Ingress
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; `kubectl version`):**

```text
Client Version: v1.37.3
Kustomize Version: v5.8.1
Server Version: v1.37.0
```

İstemci (v1.37) ile sunucu (v1.37) arasındaki alt sürüm farkı 0'dır; Kubernetes sürüm kayması politikası en fazla 1'e izin verir. Fark 1'den büyükse `kubectl` bir uyarı yazdırabilir ve bazı komutlar beklenmedik davranabilir; bu durum desteklenmez.

> **Not — OpenShift'e bağlanırken:** OpenShift 4.22 Kubernetes 1.35'e, OpenShift 5.0 Kubernetes 1.36'ya dayanır. Kursun `kubectl` sürümü (v1.37) 5.0 ile kural içinde kalır (fark 1), 4.22 ile kalmaz (fark 2). Bu yüzden ENV-00 ve ENV-01'de cluster'ın kendi sürümüyle eşleşen istemciyi kullanın ("Alternatif yol").

### Adım 10 — Komut tamamlamayı açın (isteğe bağlı, önerilir)

```bash
rpm -q bash-completion || sudo dnf install -y bash-completion
source <(kubectl completion bash)
echo 'source <(kubectl completion bash)' >> ~/.bashrc
```

**Açıklama:** Bash'te tamamlama için `bash-completion` paketinin kurulu olması gerekir; ilk satır paketi kontrol eder, yoksa kurar (Linux; macOS'ta bu satırı atlayın). GCP'nin RHEL 10.3 image'ında bu paket **kurulu gelmedi** (provada `package bash-completion is not installed`). `kubectl completion bash` bash için tamamlama betiğini üretir; `source <(...)` onu mevcut shell'e yükler. Artık `kubectl get po` yazıp `Tab`'a bastığınızda tamamlama çalışır. Paket yeni kurulduysa tamamlamanın tam çalışması için yeni bir terminal (veya yeni SSH oturumu) açın. macOS'ta `zsh` kullanıyorsanız `kubectl completion zsh` ve `~/.zshrc`.

### Alternatif yol — ENV-00 (Developer Sandbox) ve ENV-01 (OpenShift Local)

Bu yolda Adım 1, 2, 3, 4, 5 ve 6 yapılmaz; mevcut bir OpenShift cluster'ına bağlanırsınız.

**İstemciyi cluster'dan alın.** Adım 3'teki `kubectl` v1.37, OpenShift 4.22'nin API sunucusu (Kubernetes 1.35) ile sürüm kayması kuralının dışında kalır. Bu yüzden istemciyi cluster'ın kendisinden indirin: web console'da sağ üstteki **?** → **Command Line Tools** sayfası, o cluster'ın sürümüyle eşleşen `oc` istemcisini sunar. İndirilen `oc` arşivinde aynı sürümle eşleşen bir `kubectl` de bulunur (doğrulanmalı); bulunmazsa lablardaki her `kubectl` komutunda `kubectl` yerine `oc` yazın, `oc` bütün `kubectl` komutlarını içerir. Windows'ta Linux sürümünü indirip WSL2'de kullanın (Adım 1c).

**ENV-00:** Sandbox web console'unda sağ üstteki kullanıcı menüsünden **Copy login command** seçeneğini kullanın; açılan sayfada `oc login --token=... --server=...` komutu görünür. Bu komut için yukarıda indirdiğiniz `oc` istemcisi gerekir (kurulumu M06'da ayrıntılı). `oc login` kubeconfig'inize bir context yazar; bundan sonra `kubectl` aynı context'i kullanır.

```bash
kubectl config current-context
kubectl get pods
kubectl auth can-i create namespaces
kubectl auth can-i list nodes
```

**Açıklama:** `kubectl auth can-i FİİL KAYNAK` bir işlem için yetkiniz olup olmadığını `yes`/`no` olarak yazar. Sandbox'ta son iki komut için `no` beklenir (doğrulanmadı). Token'ı ve `oc login` komutunu kimseyle paylaşmayın; ekran görüntüsünde maskeleyin.

**ENV-01:** OpenShift Local'ı başlatıp `eval $(crc oc-env)` (OpenShift Local'ın kendi sürümüyle eşleşen `oc`'yi `PATH`'e ekler) ve `oc login -u developer https://api.crc.testing:6443` ile giriş yapın (ENV-01 kılavuzu). `kubeadmin` ile girerseniz Adım 6–7'nin karşılığını `kubectl get nodes` ve `kubectl get pods -n openshift-kube-apiserver` ile görebilirsiniz.

Her iki ortamda Adım 8 ve 9 aynen yapılır.

## Doğrulama

```bash
kubectl config current-context
kubectl get nodes
kubectl api-resources --api-group=apps
kubectl explain pod.spec.containers.ports | head -n 5
kubectl version
```

| Kontrol | Beklenen |
|---|---|
| `current-context` | `kind-m04` |
| `get nodes` | Tek satır: `m04-control-plane   Ready   control-plane` |
| `api-resources --api-group=apps` | `controllerrevisions`, `daemonsets`, `deployments`, `replicasets`, `statefulsets` |
| `explain ...ports` | `KIND: Pod`, `VERSION: v1` ve `FIELD: ports <[]ContainerPort>` (ilk 5 satırda açıklama metni henüz yoktur) |
| `kubectl version` | Client v1.37.x, Server v1.37.0 |
| `kubectl get configmap kube-proxy -n kube-system -o jsonpath='{.data.config\.conf}' \| grep '^mode'` (Adım 7) | `mode: nftables` (yedek yolu seçtiyseniz `mode: iptables`) |

ENV-00/01'de: `current-context` Sandbox/CRC context'i; `get nodes` yerine `kubectl get pods` hatasız çalışıyor; `api-resources` ve `explain` çıktı veriyor; `kubectl version` çıktısında istemci ile sunucu arasındaki alt sürüm farkı en fazla 1.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `kind: command not found` | `kind` `PATH`'teki bir dizine kopyalanmadı | `ls -l /usr/local/bin/kind`; Adım 2'yi tekrarlayın |
| `sha256sum: WARNING: 1 computed checksum did NOT match` | İndirme yarım kaldı veya yanlış mimari | Dosyayı silip yeniden indirin; `ARCH` değerini kontrol edin (`echo $ARCH`) |
| `ERROR: failed to create cluster: ... running kind with rootless provider requires cgroup v2` | Ana makine cgroup v1 kullanıyor | `podman info --format '{{.Host.CgroupsVersion}}'`; `kind` rootless belgesindeki cgroup v2 adımı |
| cgroup veya `Delegate` ile ilgili hatalar | `cpu` denetleyicisi kullanıcı servislerine devredilmemiş | `systemctl --version` 252'den küçükse `Delegate=yes` adımı; ya da `systemd-run --scope --user kind create cluster ...` |
| `failed to pull image "kindest/node..."`, `toomanyrequests` | Docker Hub hız sınırı veya ağ sorunu | Bir süre sonra tekrar deneyin; sınıfta önceden çekin: `bash "$REPO/scripts/m04/prepull.sh" --pull` (`REPO=~/openshift`; `kind`'ı çalıştıran kullanıcıyla, `sudo` olmadan) |
| `ERROR: failed to create cluster: node(s) already exist for a cluster with the name "m04"` | Aynı adla cluster zaten var | `kind get clusters`; kullanmaya devam edin veya `kind delete cluster --name m04` ile silip yeniden oluşturun |
| `Error: rootlessport listen tcp 127.0.0.1:30080: bind: address already in use` | 30080 portu başka bir süreçte | `ss -tlnp \| grep 30080`; diğer süreci durdurun veya yapılandırmada `hostPort`'u değiştirin |
| `The connection to the server localhost:8080 was refused - did you specify the right host or port?` | kubeconfig yok veya yanlış dosya | `kind get clusters`; cluster varsa `kind export kubeconfig --name m04` |
| `The connection to the server 127.0.0.1:NNNNN was refused - did you specify the right host or port?` | Node container'ı durmuş (VM veya Podman machine yeniden başladı) | `podman ps -a`; `podman start m04-control-plane`, 1–2 dk bekleyip `kubectl get nodes`. Provada (`podman stop` + `podman start`) API 6 saniyede, bütün `kube-system` Pod'ları yaklaşık 30 saniyede geri geldi; API portu değişmedi. Gelmezse `kind delete cluster --name m04` ve Adım 5 |
| `kubectl get nodes` → `NotReady` | Node yeni başladı veya ağ eklentisi hazır değil | 1–2 dk bekleyin; `kubectl get pods -n kube-system` ile `kindnet` ve `coredns` durumuna bakın |
| `Too many open files` / Pod'lar başlarken `inotify` hataları | Ana makinedeki inotify sınırları düşük (`kind` bilinen sorunu) | `kind` "known issues" sayfasındaki `fs.inotify.max_user_watches` / `max_user_instances` ayarı (`sudo` gerekir) |
| macOS/Windows: `Cannot connect to Podman` | Podman machine çalışmıyor | `podman machine start` |
| `kubectl` sürüm uyarısı veya beklenmeyen şema hataları | İstemci ile sunucu arasında birden fazla alt sürüm fark var (ör. kursun `kubectl` sürümü v1.37 ile OpenShift 4.22 / Kubernetes 1.35) | `kubectl version` ile iki sürümü karşılaştırın. `kind` cluster'ında Adım 3'teki sürümü kurun; OpenShift'te console'daki **?** → **Command Line Tools** sayfasından cluster'la eşleşen istemciyi indirin veya `oc` kullanın |
| `modprobe: FATAL: Module ip_tables not found` veya `systemd-modules-load` hatası (RHEL 10) | `kernel-modules-extra` kurulu değil ya da çalışan çekirdekle eşleşmiyor | Adım 1a: `sudo dnf install -y kernel-modules-extra`; `uname -r` ile `rpm -q kernel-modules-extra` eşleşmiyorsa `sudo dnf upgrade -y kernel` ve yeniden başlatma |
| Cluster kuruldu ama Service'lere, DNS'e veya NodePort'a erişilemiyor; `kube-proxy` ya da `kindnet` Pod'u `CrashLoopBackOff` | Ana makinede gerekli çekirdek modülleri yüklü değil veya `nftables` kipi sorun çıkarıyor | `lsmod` kontrolü (Adım 1a); `kubectl logs -n kube-system -l k8s-app=kube-proxy`; gerekirse Adım 4'teki yedek yol (`iptables` kipi) |
| SSH oturumu kapandıktan sonra `connection refused` | Rootless container'lar oturumla birlikte durdu | `podman start m04-control-plane`; kalıcı çözüm için `loginctl enable-linger "$USER"` (Adım 5) |
| `kind delete cluster` sonrası `error: current-context is not set` | Silinen cluster etkin context'ti; `kind` context'i kubeconfig'ten kaldırınca etkin context boş kalır | `kubectl config get-contexts`; `kubectl config use-context kind-m04` |

## Temizlik

Bu labda oluşturduğunuz cluster ve araçlar **sonraki lablarda kullanılır; silmeyin.** Yalnızca indirme artıklarının temizlendiğinden emin olun:

```bash
ls ~/m04
```

Beklenen: yalnızca `kind-m04.yaml` (indirilen ikili ve özet dosyaları Adım 2–3'te silindi).

**Modül sonunda (LAB-04-09'dan sonra) cluster'ı silmek isterseniz:**

> **Uyarı (yıkıcı işlem):** Aşağıdaki komut cluster'ı ve içindeki **bütün** veriyi (PVC'ler dahil) geri dönüşsüz siler. CAP-00 projesi aynı cluster'ı kullanacağı için modül bitince silmemeniz önerilir.

```bash
kind get clusters
kind delete cluster --name m04
kubectl config get-contexts
```

**Açıklama:** `kind delete cluster --name m04` node container'ını siler ve `kind-m04` context'ini kubeconfig'ten kaldırır. `kind` belgesine göre var olmayan bir cluster'ı silmek hata vermez. Son komutta `kind-m04` artık görünmemelidir. Araçları da kaldırmak için: `sudo rm /usr/local/bin/kind /usr/local/bin/kubectl`. Adım 1a'daki modül ayarını geri almak için `sudo rm /etc/modules-load.d/iptables.conf` (modüller bir sonraki açılışta yüklenmez). `kernel-modules-extra` paketini kaldırmanız gerekmez; başka araçlar (ör. sanallaştırma ağları) da ona ihtiyaç duyabilir.

## Challenge

Temizlikten önce, mevcut `m04` cluster'ını bozmadan yapın.

1. `m04-multi` adında, bir control-plane ve iki worker node'dan oluşan ikinci bir cluster oluşturun (aynı düğüm image'ı, port eşlemesi **olmadan**).
2. `kubectl get nodes` çıktısında üç node'u ve rollerini gösterin. Podman'da kaç container çalışıyor?
3. `kind-m04` ile `kind-m04-multi` context'leri arasında geçiş yapın ve her birinde `kubectl get nodes` çalıştırın. Sonunda etkin context'in `kind-m04` olduğundan emin olun.
4. `m04-multi` cluster'ını silin.

**İpucu 1:** `kind` yapılandırma dosyasında `nodes:` listesine `- role: worker` satırları eklenir.
**İpucu 2:** `kind create cluster` yeni oluşturduğu cluster'ı etkin context yapar.
**İpucu 3:** İki cluster aynı anda belleği iki kat kullanır; bilgisayarınız zorlanırsa `m04-multi`'yi hemen silin.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–3 (hazırlık ve kurulum) ~12 dk, Adım 4–5 ~6 dk (image önceden çekildiyse), Adım 6–9 ~14 dk, Adım 10 ~2 dk. Kurulum sınıfta en çok zaman kaybettiren kısımdır; araç kurulumunu ve düğüm image'ının çekilmesini ders öncesi ödev olarak verin. RHEL 10 lab VM'lerinde `kernel-modules-extra` paketinin kurulu ve çalışan çekirdekle eşleşmiş olmasını da ders öncesine alın; çekirdek güncellemesi yeniden başlatma gerektirdiği için sınıfta zaman kaybettirir. Image'ları önceden çekmek için: `scripts/m04/prepull.sh --pull`.
- **Vurgu (atlanamaz):** Adım 6'daki "node bir container" gözlemi ve Adım 7'deki tablo. Ders notunun 5.2 diyagramını tahtada açık tutup her Pod'u bir kutuyla eşleştirin. Sınıfa sorun: "API sunucusu durursa çalışan Pod'larınız durur mu?" (Hayır; kubelet çalıştırmaya devam eder, ama yeni değişiklik yapılamaz.)
- **Context alışkanlığı:** Adım 8'i hızlı geçmeyin. LAB-04-02'den itibaren her labın ön kontrolü `current-context` ile başlar; "yanlış namespace'te çalışıp kaynağım yok sanmak" modülün en sık hatasıdır.
- **Takılma noktaları:** RHEL 10'da `kernel-modules-extra` paketinin unutulması veya çalışan çekirdekle eşleşmemesi (en sık ve en sinsi hata: cluster kurulur ama ağ çalışmaz); `~/.bashrc` yerine `~/.zshrc`; Windows'ta komutları PowerShell'de çalıştırmaya çalışmak (bütün komutlar WSL2 bash içindir); `sudo kind` kullanımı; GCP VM'de aynı anda çalışan OpenShift Local'ın bellek tüketmesi.
- **RHEL 10 provası (2026-12-08, RHEL 10.3 GCP VM, [`evidence/README.md`](../evidence/README.md)):** `kernel-modules-extra` GCP image'ında hazır kuruluydu; dört modül `systemd-modules-load` ile yüklendi, `nft_compat`/`xt_CT` gerekmedi. kube-proxy `nftables` kipinde çalıştı (açılışta iki zararsız `Failed to list existing sets` satırı). SELinux `Enforcing` iken `kind create cluster` 31 saniyede, AVC kaydı olmadan bitti. `podman info` alan adları doğru. `bash-completion` image'da yoktu (Adım 10'a kurulum satırı eklendi). `Linger=yes` ile cluster SSH oturumları arasında ayakta kaldı. Node container'ı `podman stop`/`podman start` ile durdurulup başlatıldığında cluster geri geldi; VM'in kendisini durdurup başlatma denenmedi. Challenge'daki üç node'lu cluster 35 saniyede kuruldu.
- **Yedek plan:** Bilgisayarı yetersiz veya kurulumu başarısız olan öğrenciyi beklemeden "Alternatif yol"a (ENV-00) alın; o öğrenci sonraki lablarda Namespace ve NodePort adımlarını atlar.
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3 GCP VM (PAYG), rootless Podman 6.1.4, SELinux `Enforcing` |
| Ürün sürümleri | `kind` v0.33.0, `kindest/node:v1.37.0` (containerd 2.3.4), `kubectl` v1.37.3, Kustomize v5.8.1 |
| Kanıt | Gerçek çıktılar lab metnindeki "Gerçek çıktı" bloklarında; prova özeti: [`evidence/README.md`](../evidence/README.md) (ayrı `evidence/LAB-04-01.md` dosyası yok) |
| Açık engeller | `oc` arşivinde eşleşen `kubectl` bulunması; macOS'ta rootless/rootful gereği; Windows'ta WSL2'den Podman machine'e bağlanma yolu; VM'in kendisi yeniden başlatıldıktan sonra cluster'ın geri gelmesi; `podman machine inspect` format alan adları; ENV-00/ENV-01 alternatif yolu — doğrulanmalı |

## Kaynaklar

- `kind` hızlı başlangıç (kurulum, sağlayıcı seçimi, context adı, `extraPortMappings`): <https://kind.sigs.k8s.io/docs/user/quick-start/> (2026-12-07)
- `kind` rootless (cgroup v2, `Delegate=yes`, iptables modülleri, `systemd-run`): <https://kind.sigs.k8s.io/docs/user/rootless/> (2026-12-07)
- `kind` bilinen sorunlar: <https://kind.sigs.k8s.io/docs/user/known-issues/> (2026-12-07)
- `kind` yapılandırma (`networking.kubeProxyMode`: `iptables` varsayılan, `nftables` Kubernetes v1.31+): <https://kind.sigs.k8s.io/docs/user/configuration/> (2026-12-07)
- RHEL 10 ağ planlaması (iptables, ip6tables, ipset, ebtables çekirdek modüllerinin `kernel-modules-extra` paketine taşınması): <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/plan-networking> (2026-12-07)
- RHEL 10.2 çekirdeğinde `nft_compat` ve `xt_CT` modüllerinin `kernel-modules-extra`'ya taşınması (MicroShift değişiklik kaydı): <https://github.com/openshift/microshift/pull/7069> (2026-12-07)
- `kind` v0.33.0 sürüm notları (düğüm image'ları ve digest'leri): <https://github.com/kubernetes-sigs/kind/releases/tag/v0.33.0> (2026-12-07)
- `kubectl` kurulumu — Linux / macOS / Windows: <https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/>, <https://kubernetes.io/docs/tasks/tools/install-kubectl-macos/>, <https://kubernetes.io/docs/tasks/tools/install-kubectl-windows/> (2026-12-07)
- Kubernetes sürüm kayması politikası: <https://kubernetes.io/releases/version-skew-policy/> (2026-12-07)
- Podman Desktop, Windows'ta `kind` için rootful Podman machine: <https://podman-desktop.io/docs/kind/configuring-podman-for-kind-on-windows> (2026-12-07)
- `kubectl config`, `kubectl explain`, `kubectl api-resources` başvurusu: <https://kubernetes.io/docs/reference/kubectl/> (2026-12-07)
