# Tek Büyük Linux Host Üzerinde Bare Metal Provası (ENV-07 tek host)

Bu rehber, fiziksel sunucu bulmadan önce bare metal kurulumunu prova etmeniz için tek bir büyük Linux makinesinin içinde libvirt ile bir RHEL 10 helper sanal makinesi ve 3 (compact) veya 3 + 2 (HA) OpenShift node sanal makinesi kurmayı; node'ları agent ISO'suyla açmayı, ortamı anlık kopyalarla sıfırlamayı ve tümüyle silmeyi anlatır. Ağ, adlar ve dosyalar [ENV-08](../ENV-08-physical-bare-metal/README.md) ile aynıdır; böylece burada öğrendiğiniz her adım fiziksel sunuculara olduğu gibi taşınır.

| | |
|---|---|
| **Ortam** | ENV-07 (Yerel Üç Node'lu Compact Cluster) — varyant: `ENV-07 (tek host)` |
| **Seviye** | Seviye 2 (M18) |
| **Süre** | Host ve helper hazırlığı ~3–4 saat; her kurulum denemesi yarım gün (tahmin, ölçülmedi) |
| **Gerekli yetki** | Host'ta `sudo` (libvirt, disk, güvenlik duvarı); helper'da `sudo`; cluster'da `kubeadmin` (cluster-admin). Google Cloud varyantında ENV-01'deki proje yetkileri |
| **Öğrenci başına ortam** | Öğrenci başına bir host. Host çok büyük olduğu için sınıfta genellikle eğitmen gösterir; donanımı olan öğrenci kendisi kurar |
| **Maliyet sınıfı** | Kendi donanımınızda: donanım + elektrik. Google Cloud varyantında **L** (büyük makine tipi + SSD disk; ücretli). Fiyat yazılmaz |
| **Destek etiketi** | **Deneysel.** Fiziksel host üzerindeki KVM sanal makinelerine `platform: none` ile kurulum, ortam stratejisinde "test edilmemiş platform" olarak geçer; destek durumu **doğrulanmalı**. Host bir bulut VM'iyse (iç içe sanallaştırma): **Deneysel — desteklenmiyor** |
| **Hedef sürümler** | OpenShift **5.0.3** ve **4.22.24** (`versions.yaml`); aynı anda bir cluster |
| **Doğrulama durumu** | `DOCUMENTED` — hiçbir host'ta çalıştırılmadı |

> **Uyarı — Desteklenmeyen yapılandırma (bulut host):** Host'u Google Cloud gibi bir bulutta açarsanız node'lar iç içe sanallaştırmayla (nested virtualization) çalışır. Bu, Red Hat tarafından **desteklenmeyen / deneysel** bir yapılandırmadır: performans düşer (Google Cloud, CPU ağırlıklı işlerde %10 veya daha fazla kayıp belirtir), etcd disk gecikmesi sınırı aşılabilir ve sorun çıktığında destek beklenemez. Bu ortam yalnızca öğrenme ve prova içindir.

> **Not — Neyi prova eder, neyi etmez:** Bu ortam M18 kurulum akışını (helper servisleri, agent ISO, rendezvous host, kurulum izleme, kurulum sonrası doğrulama) gerçek bir L2 ağında prova eder. Fiziksel sunucuya özgü işler (BIOS/UEFI, RAID, BMC, kablolama) burada yoktur; OpenShift Virtualization labları da bu ortamda **çalıştırılmaz** (üç kat iç içe sanallaştırma gerekir).

## İçindekiler

- [Mimari](#mimari)
- [Boyut hesabı](#boyut-hesabı)
- [Host seçenekleri](#host-seçenekleri)
- [Ön koşullar](#ön-koşullar)
- [Sahibin dolduracağı bilgiler](#sahibin-dolduracağı-bilgiler)
- [Faz A — Host'u hazırlama](#faz-a--hostu-hazırlama)
- [Faz B — libvirt ağı ve DNS yerleşimi](#faz-b--libvirt-ağı-ve-dns-yerleşimi)
- [Faz C — Helper sanal makinesi](#faz-c--helper-sanal-makinesi)
- [Faz D — Kurulum dosyaları ve agent ISO'su](#faz-d--kurulum-dosyaları-ve-agent-isosu)
- [Faz E — Node sanal makinelerini ISO ile açma](#faz-e--node-sanal-makinelerini-iso-ile-açma)
- [Faz F — İzleme ve erişim](#faz-f--i̇zleme-ve-erişim)
- [Faz G — Anlık kopyalar ve sıfırlama](#faz-g--anlık-kopyalar-ve-sıfırlama)
- [Faz H — Günlük açma/kapama düzeni](#faz-h--günlük-açmakapama-düzeni)
- [Faz I — Tam temizlik](#faz-i--tam-temizlik)
- [Sorun giderme](#sorun-giderme)
- [Bilinen sınırlamalar](#bilinen-sınırlamalar)
- [Eğitmen Notu](#eğitmen-notu)
- [Doğrulama durumu](#doğrulama-durumu)
- [Kaynaklar](#kaynaklar)

## Mimari

```mermaid
flowchart LR
  ADM["Sizin bilgisayarınız<br/>tarayıcı + oc"]
  subgraph HOST["Linux host (RHEL 10) — libvirt / KVM"]
    NAT["libvirt ağı ocp-lab<br/>köprü virbr-ocp 192.168.100.1<br/>NAT + libvirt DNS (DHCP yok)"]
    HLP["helper 192.168.100.10<br/>RHEL 10: DNS, NTP, httpd, HAProxy<br/>openshift-install, oc"]
    M0["ocp-master0 .11<br/>(rendezvous)"]
    M1["ocp-master1 .12"]
    M2["ocp-master2 .13"]
    W0["ocp-worker0 .21<br/>(yalnızca HA)"]
    W1["ocp-worker1 .22<br/>(yalnızca HA)"]
    NAT --- HLP & M0 & M1 & M2 & W0 & W1
  end
  INET["İnternet<br/>quay.io, registry.redhat.io"]
  ADM -- "SSH (SOCKS tüneli)" --> HOST
  NAT -- "NAT" --> INET
```

- Tüm sanal makineler `ocp-lab` adlı libvirt ağına bağlıdır. Bu ağ, host'ta `virbr-ocp` adlı bir köprü (bridge) olarak görünür; sanal makineler için gerçek bir L2 segmentidir.
- Ağın **DHCP'si kapalıdır**: helper ve node'lar statik IP alır (helper cloud-init ile, node'lar `agent-config.yaml` içindeki NMState ile). Bu, fiziksel sahadaki statik IP planının provasıdır.
- libvirt'in kendi DNS'i (`192.168.100.1`) yalnızca helper'ın **üst çözücüsüdür**. Örnek dosyalardaki `UPSTREAM_DNS=192.168.100.1` ve `forwarders { 192.168.100.1; }` bu düzen için yazıldı; ENV-07'de dosyaları değiştirmeden kullanırsınız.
- `openshift-install` helper'da çalışır (ENV-08'deki gibi); host yalnızca sanal makineleri çalıştırır ve ISO'yu onlara takar.

## Boyut hesabı

Hesap, resmî asgari değerlerin (research-install-track §2; `installation-minimum-resource-requirements.adoc`) node sayısıyla çarpımıdır. **Helper ve host payı resmî değil, bu rehberin tahminidir.** Sonuçlar ölçülmedi; gerçek kullanımı [field-notes-single-host.md](field-notes-single-host.md) dosyasına yazın.

**Girdiler:**

| Rol | Resmî asgari (CPU / RAM / disk) | ABI önerisi | Bu rehberin varsayılanı |
|---|---|---|---|
| Control plane | 4 vCPU / 16 GB / 100 GB | 8 vCPU / 16 GB / 120 GB | 8 vCPU / 16 GiB / 120 GiB |
| Worker | 2 vCPU / 8 GB / 100 GB | (HA için 8 / 16 / 120) | 4 vCPU / 16 GiB / 120 GiB |
| Helper (tahmin) | — | — | 2 vCPU / 4 GiB / 40 GiB |
| Host payı (tahmin) | — | — | 2 vCPU / 8 GiB / 60 GB (işletim sistemi, ISO'lar, RHEL imajı) |

**Compact 3 node:**

| | vCPU | RAM | Disk |
|---|---|---|---|
| Resmî asgariyle | 3 × 4 + 2 + 2 = **16** | 3 × 16 + 4 + 8 = **60 GiB** | 3 × 100 + 40 + 60 = **400 GB** |
| Bu rehberin varsayılanıyla | 3 × 8 + 2 + 2 = **28** | 3 × 16 + 4 + 8 = **60 GiB** | 3 × 120 + 40 + 60 = **460 GB** |

**HA 3 + 2:**

| | vCPU | RAM | Disk |
|---|---|---|---|
| Resmî asgariyle | 3 × 4 + 2 × 2 + 2 + 2 = **20** | 3 × 16 + 2 × 8 + 4 + 8 = **76 GiB** | 5 × 100 + 40 + 60 = **600 GB** |
| Bu rehberin varsayılanıyla | 3 × 8 + 2 × 4 + 2 + 2 = **36** | 3 × 16 + 2 × 16 + 4 + 8 = **92 GiB** | 5 × 120 + 40 + 60 = **700 GB** |

**Nasıl okunur:**

- **RAM'i aşırı ayırmayın (overcommit).** Sanal makinelere verdiğiniz toplam bellek, host belleğinden az olmalıdır; aksi halde host bellek baskısıyla sanal makineleri öldürür ve etcd bozulabilir.
- **vCPU'yu sınırlı aşırı ayırabilirsiniz.** Lab ortamında sanal makinelere host'taki iş parçacığı (thread) sayısından biraz fazla vCPU vermek çalışır, yalnızca yavaşlatır. Asgari değerin altına inmeyin; ABI ön doğrulamaları node'u reddedebilir.
- **Disk:** qcow2 dosyaları seyrek (sparse) oluşturulur; başlangıçta az yer kaplar ama zamanla büyür. Planı tam boyuta göre yapın; disk dolarsa sanal makineler duraklar. etcd için SSD/NVMe şarttır (p99 fsync 10 ms).
- Disk boyutu `120G` (GiB) olarak verilir; 120 GiB ≈ 128,8 GB, yani hem "120 GB" önerisini hem de olası bir GiB yorumunu karşılar.

**Önerilen host boyutu (tahmin):**

| Topoloji | Asgari host | Rahat host |
|---|---|---|
| Compact 3 | 16 iş parçacığı, 64 GiB RAM, 500 GB SSD | 24–32 iş parçacığı, 96 GiB RAM, 1 TB NVMe |
| HA 3 + 2 | 24 iş parçacığı, 96 GiB RAM, 750 GB SSD | 32+ iş parçacığı, 128 GiB RAM, 1 TB NVMe |

## Host seçenekleri

| Seçenek | Ne zaman | Destek etiketi | Not |
|---|---|---|---|
| **A — Kendi fiziksel Linux makineniz** (iş istasyonu, ev sunucusu, kiralık fiziksel sunucu) | Önerilen. İç içe sanallaştırma yok, disk yerel | Deneysel (KVM üzerinde `platform: none`; doğrulanmalı) | RHEL 10 önerilir (helper ve RHCSA ile aynı sistem). Başka bir Linux dağıtımı da libvirt ile çalışır, ama rehberdeki paket ve servis adları RHEL 10 içindir |
| B — Google Cloud VM, compact | Donanımınız yoksa | **Deneysel — desteklenmiyor** (iç içe) | `n2-standard-16` (16 vCPU / 64 GB): resmî asgariyle compact'a ancak sığar (16 vCPU'da aşırı ayırma, RAM sınırda). `n2-highmem-16` (16 vCPU / 128 GB) RAM açısından rahattır |
| C — Google Cloud VM, HA | Donanımınız yoksa | **Deneysel — desteklenmiyor** (iç içe) | `n2-standard-32` (32 vCPU / 128 GB): varsayılan boyutlarla hafif vCPU aşırı ayırmasıyla sığar |

> **Uyarı — Google Cloud ücretsiz denemesi yetmez:** 2026-12-07 tarihli gerçek çalıştırmada ücretsiz deneme projesinin toplam vCPU kotası (`CPUS_ALL_REGIONS`) **16** idi ve deneme hesabında kota artışı istenemez (ENV-01 rehberi, Faz A.7). Bu yüzden C seçeneği denemede açılamaz; B seçeneği ancak başka hiçbir VM çalışmıyorsa sığar. Kendi kotanızı ENV-01 Faz A.7'deki komutlarla kontrol edin.

> **Not:** Google Cloud'da 1 vCPU bir iş parçacığıdır (hyper-thread); 16 vCPU = 8 fiziksel çekirdek. N2 makineleri iç içe sanallaştırmayı destekler; E2, Arm ve (N4D dışındaki) AMD makineleri desteklemez (`versions.yaml`).

## Ön koşullar

- [ ] [Boyut hesabına](#boyut-hesabı) uyan bir host (A, B veya C).
- [ ] Host'ta RHEL 10 (kayıtlı) ve `sudo` yetkisi. Google Cloud varyantında ENV-01 rehberinin Faz A (proje, kota, bütçe uyarısı) ve Faz B.1 (IAP SSH kuralı) adımları tamamlanmış olmalıdır.
- [ ] Red Hat hesabı, RHEL aboneliği (host ve helper için; ör. Developer Subscription, 16 sistem), OpenShift denemesi veya aboneliği, pull secret: [ENV-08 Faz C](../ENV-08-physical-bare-metal/README.md#faz-c--red-hat-hesabı-abonelikler-ve-pull-secret) ile aynı.
- [ ] RHEL 10 KVM konuk imajı (KVM Guest Image, `.qcow2`): <https://access.redhat.com/downloads> sayfasından Red Hat hesabınızla indirilir. Dosya adı sürüme göre değişir (ör. `rhel-10.3-x86_64-kvm.qcow2`; tam ad **doğrulanmalı**).
- [ ] Bilgi: M01, M02, M16; M18'in helper labları (LAB-18-02..04, 06). M20 (KVM, QEMU ve libvirt) önerilir ama şart değildir; bu rehber kullandığı her `virsh`/`virt-install` seçeneğini açıklar.

> **Uyarı — Gizli bilgiler:** Pull secret, `kubeadmin` parolası, `auth/kubeconfig`, agent ISO'su ve SSH özel anahtarları repoya, ekran görüntüsüne veya `evidence/` dosyasına girmez.

## Sahibin dolduracağı bilgiler

| # | Bilgi | Sizin değeriniz | Örnek |
|---|---|---|---|
| 1 | Host seçeneği (A / B / C) | | A |
| 2 | Host: iş parçacığı / RAM / sanal makine diskinin boyutu ve türü | | 32 / 128 GiB / 1 TB NVMe |
| 3 | Host işletim sistemi ve sürümü | | RHEL 10.3 |
| 4 | Topoloji (compact / HA) | | HA |
| 5 | Ağ varyantı (V2 HAProxy / V1 VIP) | | V2 |
| 6 | OpenShift sürümü | | 5.0.3 |
| 7 | libvirt ağı adı / köprü adı | | `ocp-lab` / `virbr-ocp` |
| 8 | Makine ağı (host'taki diğer ağlarla çakışmamalı) | | `192.168.100.0/24` |
| 9 | Sanal makine disk dizini | | `/var/lib/libvirt/images` |
| 10 | RHEL 10 KVM konuk imajının dosya adı | | `rhel-10.3-x86_64-kvm.qcow2` |
| 11 | Helper'a erişen SSH anahtarı (host'ta) | | `~/.ssh/ocp-lab` |
| 12 | (Google Cloud) proje, zone, makine tipi, veri diski boyutu | | `europe-west1-b`, `n2-standard-32`, 700 GB `pd-ssd` |
| 13 | (Google Cloud) `--max-run-duration` değeri | | `10h` |

---

## Faz A — Host'u hazırlama

### A.1 (Yalnızca Google Cloud) Host VM'ini oluşturun

> **Uyarı — Ücretli adım:** Bu komut büyük bir VM ve SSD veri diski oluşturur; VM hemen çalışmaya ve ücretlenmeye başlar. Disk ücreti VM dururken de sürer. RHEL kullandıkça öde (PAYG) imajının lisans ücreti vCPU sayısıyla artar. Güncel fiyatları Google Cloud fiyat sayfalarından hesaplayın ve bütçe onayınızı (maliyet sınıfı L) önceden verin. Ücretsiz denemede bu boyut açılamaz.

Önce ENV-01'deki oturum değişkenlerini yükleyin (Faz A.5'te oluşturduğunuz dosya):

```bash
source ~/crc-env.sh
gcloud compute instances create ocp-host \
  --project="$PROJECT_ID" \
  --zone="$ZONE" \
  --machine-type=n2-standard-32 \
  --enable-nested-virtualization \
  --image-family=rhel-10 \
  --image-project=rhel-cloud \
  --boot-disk-size=100GB \
  --boot-disk-type=pd-balanced \
  --create-disk=name=ocp-host-data,size=700GB,type=pd-ssd,device-name=ocp-data,auto-delete=yes \
  --tags=crc-host-ssh \
  --no-service-account \
  --no-scopes \
  --max-run-duration=10h \
  --instance-termination-action=STOP
```

- `--machine-type=n2-standard-32`: HA için (C seçeneği). Compact için `n2-standard-16` veya `n2-highmem-16`; veri diskini 500 GB yapın.
- `--enable-nested-virtualization`: VM içinde KVM çalışması için şart.
- `--create-disk=...`: Sanal makine diskleri için ayrı bir SSD (`pd-ssd`) disk. `device-name=ocp-data` sayesinde VM içinde `/dev/disk/by-id/google-ocp-data` adıyla görünür. `auto-delete=yes`: VM silinince bu disk de silinir.
- `--tags=crc-host-ssh`: ENV-01'de oluşturduğunuz IAP SSH kuralını bu VM'e de uygular.
- `--max-run-duration=10h` + `STOP`: Unutulan VM'e karşı güvenlik ağı.

> **Uyarı — Güvenlik ağı cluster'ı sert kapatır:** Çalışma süresi dolduğunda (veya ENV-01 Faz C'deki gece zamanlaması tetiklendiğinde) Google VM'i durdurur; bu, içindeki tüm node'ların **fişini çekmek** demektir. Kurulumu, bitmesine yetecek süre kalmışken başlatın ve oturum sonunda [Faz H](#faz-h--günlük-açmakapama-düzeni)'deki düzgün kapatmayı kendiniz yapın.

VM'e bağlanın (ENV-01 Faz D.1 ile aynı):

```bash
gcloud compute ssh ocp-host --zone="$ZONE" --tunnel-through-iap
```

Veri diskini biçimlendirip sanal makine dizinine bağlayın (VM'de):

> **Uyarı — Yıkıcı komut:** `mkfs.xfs` hedef diskteki her şeyi siler. Yalnızca yeni oluşturduğunuz `google-ocp-data` diskinde çalıştırın.

```bash
ls -l /dev/disk/by-id/google-ocp-data
sudo mkfs.xfs -L ocpdata /dev/disk/by-id/google-ocp-data
sudo mkdir -p /var/lib/libvirt/images
echo 'LABEL=ocpdata /var/lib/libvirt/images xfs defaults,nofail 0 0' | sudo tee -a /etc/fstab
sudo systemctl daemon-reload
sudo mount /var/lib/libvirt/images
sudo restorecon -Rv /var/lib/libvirt/images
df -h /var/lib/libvirt/images
```

- `mkfs.xfs -L ocpdata`: Diske XFS dosya sistemi ve `ocpdata` etiketi verir.
- `/etc/fstab` satırı: Açılışta diski etiketiyle bağlar; `nofail` disk yoksa açılışın durmasını önler.
- `restorecon -Rv`: Dizine SELinux politikasının öngördüğü `virt_image_t` bağlamını verir; QEMU yalnızca bu bağlamdaki imajları açabilir.

Ardından ENV-01 Faz D.2–D.4'teki host kontrollerini ve güncellemeyi uygulayın (PAYG imajında kayıt gerekmez).

### A.2 Host kontrolleri

Host'ta (fiziksel veya bulut):

```bash
cat /etc/os-release | head -n 2
nproc
free -g
grep -cwE 'vmx|svm' /proc/cpuinfo
ls -l /dev/kvm
/lib64/ld-linux-x86-64.so.2 --help | grep -E 'x86-64-v[234]'
df -h /var/lib/libvirt/images
ip -4 route
```

- `nproc`, `free -g`: [Boyut hesabıyla](#boyut-hesabı) karşılaştırın.
- `grep -cwE 'vmx|svm'`: 0'dan büyük olmalı (donanım sanallaştırması açık). Fiziksel host'ta 0 ise BIOS/UEFI'de VT-x/AMD-V'yi açın.
- `/dev/kvm`: KVM aygıtı; yoksa sanal makineler yazılım emülasyonuyla çalışır (kullanılamayacak kadar yavaş).
- `x86-64-v3 (supported`: RHCOS düzey gereği için ([ENV-08 Faz A.4](../ENV-08-physical-bare-metal/README.md#a4-cpu-mimari-düzeyi)).
- `ip -4 route`: Host'un mevcut ağları. `192.168.100.0/24` başka bir arayüzde **görünmemelidir**; görünüyorsa planınızda farklı bir makine ağı seçin ve tüm dosyaları ona göre değiştirin.

### A.3 Sanallaştırma paketleri

```bash
sudo dnf -y install libvirt virt-install qemu-kvm qemu-img
for drv in qemu network nodedev nwfilter secret storage; do sudo systemctl enable "virt${drv}d.service"; sudo systemctl enable --now "virt${drv}d.socket"; done
sudo virsh list --all
sudo virsh net-list --all
```

- `libvirt`: Sanal makine yönetim servisleri; `virt-install`: komut satırından sanal makine oluşturma; `qemu-kvm`: hipervizör; `qemu-img`: disk imajı aracı.
- `for ... virt${drv}d`: RHEL 10'da libvirt, sürücü başına ayrı servislerle (modüler daemon'lar) çalışır; tek parça `libvirtd` kullanımdan kaldırılmıştır. Döngü QEMU, ağ, aygıt, ağ filtresi, sır ve depolama sürücülerinin soketlerini hemen başlatır ve servislerini açılışta etkinleştirir. Servislerin açılışta başlaması, `net-autostart` ile işaretlenen ağın host yeniden başlayınca gerçekten açılması için gerekir. Paket kurulumunun bunları zaten etkinleştirip etkinleştirmediği **doğrulanmalı**; komut iki durumda da zararsızdır.
- `virsh list --all`, `virsh net-list --all`: Mevcut sanal makineler ve ağlar. Bu host'ta OpenShift Local da varsa onun kaynaklarını burada görürsünüz; onlara dokunmayın.

Host'ta helper'a erişecek SSH anahtarını oluşturun:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/ocp-lab -C "ocp-lab-host"
mkdir -p ~/ocp-lab
```

### Doğrulama (Faz A)

| Kontrol | Beklenen |
|---|---|
| `nproc`, `free -g`, `df -h /var/lib/libvirt/images` | Boyut hesabındaki host değerlerinin üstünde |
| `grep -cwE 'vmx\|svm' /proc/cpuinfo` | > 0 |
| `/dev/kvm` | Var |
| `sudo virsh list --all` | Hatasız çalışıyor |
| `192.168.100.0/24` | Host'ta başka arayüzde yok |

---

## Faz B — libvirt ağı ve DNS yerleşimi

**Ne ve neden:** Node'lar ve helper aynı L2 segmentinde, statik IP'lerle durmalıdır. libvirt NAT ağı bu segmenti sağlar ve internete çıkışı host üzerinden yapar. DHCP kapalıdır; libvirt'in DNS'i açık kalır ve iki iş görür: helper'ın üst çözücüsüdür ve `lab.example.com` sorgularını helper'a yönlendirir.

Ağ tanımını yazın:

```bash
cat > ~/ocp-lab/ocp-lab-net.xml <<'EOF'
<network>
  <name>ocp-lab</name>
  <forward mode='nat'/>
  <bridge name='virbr-ocp' stp='on' delay='0'/>
  <dns>
    <forwarder domain='lab.example.com' addr='192.168.100.10'/>
    <forwarder domain='100.168.192.in-addr.arpa' addr='192.168.100.10'/>
  </dns>
  <ip address='192.168.100.1' netmask='255.255.255.0'/>
</network>
EOF
```

- `<forward mode='nat'/>`: Sanal makineler internete host'un adresiyle (NAT) çıkar; dışarıdan sanal makinelere doğrudan erişilemez.
- `<bridge name='virbr-ocp'>`: Host'ta oluşacak köprü arayüzünün adı (en fazla 15 karakter).
- `<dns><forwarder domain=... addr=.../>`: libvirt'in DNS'ine (`192.168.100.1`) gelen `lab.example.com` ve ters bölge sorgularını helper'a (`192.168.100.10`) iletir. Helper bu alanlarda yetkili olduğu için döngü oluşmaz.
- `<ip address='192.168.100.1' ...>`: Host'un bu ağdaki adresi ve ağ geçidi. **`<dhcp>` öğesi yoktur**; bu yüzden DHCP sunulmaz.

Tanımlayın, başlatın, host açılışında otomatik başlatın:

```bash
sudo virsh net-define ~/ocp-lab/ocp-lab-net.xml
sudo virsh net-start ocp-lab
sudo virsh net-autostart ocp-lab
```

- `net-define`: Ağı kalıcı olarak tanımlar (henüz çalışmaz).
- `net-start`: Köprüyü oluşturur, NAT kurallarını ve libvirt'in DNS servisini başlatır.
- `net-autostart`: Host yeniden başlayınca ağ kendiliğinden açılır.

> **Not — LAB-18-05 (DHCP/PXE):** Bu lab helper'da kendi DHCP sunucunuzu kurar. libvirt ağında DHCP zaten kapalı olduğu için çakışma olmaz.

### Doğrulama (Faz B)

```bash
sudo virsh net-list --all
sudo virsh net-dumpxml ocp-lab
ip -4 addr show dev virbr-ocp
```

**Örnek çıktı:**

```text
 Name      State    Autostart   Persistent
--------------------------------------------
 default   active   yes         yes
 ocp-lab   active   yes         yes

4: virbr-ocp: <NO-CARRIER,BROADCAST,MULTICAST,UP> mtu 1500 qdisc noqueue state DOWN group default qlen 1000
    inet 192.168.100.1/24 brd 192.168.100.255 scope global virbr-ocp
       valid_lft forever preferred_lft forever
```

Köprü, bağlı bir sanal makine olmadığı için `NO-CARRIER`/`DOWN` görünür; bu normaldir.

---

## Faz C — Helper sanal makinesi

**Ne ve neden:** Helper, ENV-08'deki RHEL 10 yardımcı sunucunun aynısıdır; tek fark sanal olmasıdır. RHEL 10 KVM konuk imajından açılır, statik IP'yi ve SSH anahtarını cloud-init ile alır.

### C.1 İmajı ve cloud-init ağ dosyasını hazırlayın

İndirdiğiniz imajı host'a kopyalayın (Google Cloud'da: kendi bilgisayarınızdan `gcloud compute scp ... ocp-host:~/ --tunnel-through-iap`). Sonra host'ta:

```bash
export RHEL_IMAGE=~/rhel-10.3-x86_64-kvm.qcow2
sudo cp "$RHEL_IMAGE" /var/lib/libvirt/images/helper.qcow2
sudo qemu-img resize /var/lib/libvirt/images/helper.qcow2 40G
sudo restorecon -v /var/lib/libvirt/images/helper.qcow2
```

- `RHEL_IMAGE`: İndirdiğiniz dosyanın gerçek adını yazın.
- `qemu-img resize ... 40G`: Sanal diski 40 GiB'a büyütür; cloud-init ilk açılışta kök dosya sistemini büyütür (RHEL KVM imajında bunun kendiliğinden olduğu **doğrulanmalı**).

cloud-init ağ yapılandırması (statik IP):

```bash
cat > ~/ocp-lab/helper-network-config.yaml <<'EOF'
version: 2
ethernets:
  primary:
    match:
      macaddress: "52:54:00:00:64:10"
    addresses:
      - 192.168.100.10/24
    routes:
      - to: default
        via: 192.168.100.1
    nameservers:
      addresses:
        - 192.168.100.1
EOF
```

- `match.macaddress`: Ayarın, helper'a vereceğimiz MAC'li karta uygulanmasını sağlar.
- `nameservers: 192.168.100.1`: Şimdilik libvirt DNS'i. LAB-18-02'de helper kendi DNS'ini kurunca bunu helper'ın kendisi yapacaksınız.
- Dosya cloud-init "network config version 2" biçimindedir; RHEL 10 imajındaki cloud-init'in bu biçimi NetworkManager'a doğru çevirdiği **doğrulanmalı**. Olmazsa C.3'teki konsol yolunu kullanın.

### C.2 Helper'ı oluşturun

```bash
sudo virt-install \
  --name helper \
  --memory 4096 \
  --vcpus 2 \
  --cpu host-passthrough \
  --osinfo rhel10.0 \
  --import \
  --disk path=/var/lib/libvirt/images/helper.qcow2,format=qcow2,bus=virtio \
  --network network=ocp-lab,mac=52:54:00:00:64:10,model=virtio \
  --cloud-init clouduser-ssh-key="$HOME/.ssh/ocp-lab.pub",network-config="$HOME/ocp-lab/helper-network-config.yaml" \
  --graphics none \
  --noautoconsole
```

- `--memory 4096`: Bellek, MiB cinsinden (4 GiB). `--vcpus 2`: 2 sanal CPU.
- `--cpu host-passthrough`: Host CPU'sunun özelliklerini olduğu gibi sanal makineye geçirir; x86-64-v3 gibi düzeyler sanal makinede de görünür.
- `--osinfo rhel10.0`: libvirt'e konuk işletim sistemini bildirir (virtio aygıtları gibi doğru varsayılanlar için). Değerin listede olduğunu `virt-install --osinfo list | grep rhel10` ile kontrol edin.
- `--import`: Kurulum aşaması yok; mevcut diskten açılır.
- `--network network=ocp-lab,mac=...`: Faz B'deki ağa, sabit MAC ile bağlar.
- `--cloud-init clouduser-ssh-key=...,network-config=...`: virt-install bir cloud-init (NoCloud) diski üretir ve yalnızca ilk açılışta takar. `clouduser-ssh-key` genel anahtarı imajın varsayılan kullanıcısına ekler (RHEL'de `cloud-user`); `network-config` statik IP dosyasıdır. İki alt seçeneğin birlikte kullanımı bu sürümde **doğrulanmalı**.
- `--graphics none --noautoconsole`: Grafik konsol yok; komut sanal makineyi başlatıp hemen döner. Seri konsola `sudo virsh console helper` ile bağlanırsınız (çıkış: `Ctrl+]`).

Bir dakika bekleyip bağlanın:

```bash
ssh -i ~/.ssh/ocp-lab cloud-user@192.168.100.10 'hostname; ip -4 -br addr'
```

### C.3 (Yedek) Statik IP'yi konsoldan verin

cloud-init ağ dosyası uygulanmadıysa `sudo virsh console helper` ile girin. Konsolda giriş için önce bir parola gerekir; bunun için C.2'deki komuta `root-password-generate=on` alt seçeneğini ekleyerek sanal makineyi yeniden oluşturabilirsiniz (virt-install parolayı ekrana bir kez yazar). Ardından M01'den bildiğiniz `nmcli` ile:

```bash
nmcli -t -f NAME,DEVICE connection show
sudo nmcli connection modify "BAGLANTI_ADI" ipv4.method manual ipv4.addresses 192.168.100.10/24 ipv4.gateway 192.168.100.1 ipv4.dns 192.168.100.1
sudo nmcli connection up "BAGLANTI_ADI"
```

`BAGLANTI_ADI` yerine ilk komutun gösterdiği bağlantı adını yazın.

### C.4 Helper'ı M18 lablarına hazırlayın

Helper'da (`ssh -i ~/.ssh/ocp-lab cloud-user@192.168.100.10`):

```bash
sudo hostnamectl set-hostname helper.lab.example.com
sudo subscription-manager register
sudo dnf -y upgrade
```

Sonra ENV-08 rehberindeki şu adımları **helper'da** aynen uygulayın:

1. [Faz C.4](../ENV-08-physical-bare-metal/README.md#c4-pull-secret-indirme-ve-saklama-kuralları) — pull secret'ı `~/pull-secret.txt` olarak, mod 600 ile yerleştirin (kopyalama: kendi bilgisayarınızdan host'a, host'tan `scp -i ~/.ssh/ocp-lab ~/pull-secret.txt cloud-user@192.168.100.10:` ile helper'a; sonra ara kopyaları silin).
2. [Faz C.5](../ENV-08-physical-bare-metal/README.md#c5-ssh-anahtarı) — node'lar için `~/.ssh/ocp-lab` anahtarı (helper'da ayrı bir anahtar).
3. [Faz D.3](../ENV-08-physical-bare-metal/README.md#d3-araçları-kurun) — araçlar, `openshift-install`, `oc`.
4. [Faz D.4](../ENV-08-physical-bare-metal/README.md#d4-repo-kopyası) — repo kopyası.
5. [Faz D.5](../ENV-08-physical-bare-metal/README.md#d5-helper-servislerini-kurun-m18-labları) — LAB-18-02, LAB-18-03, LAB-18-04.

**ENV-07'ye özgü notlar:**

- Örnek dosyalar bu ağ için yazıldı: `forwarders { 192.168.100.1; }`, `server=192.168.100.1`, makine ağı `192.168.100.0/24`. Değiştirmeniz gerekmez.
- `cluster.env` için `cp cluster.env.example cluster.env` yeterlidir; değerler aynıdır.
- Helper'da güvenlik duvarı varsayılan bölgesi (`public`) geçerlidir; `firewalld-services.txt` olduğu gibi uygulanır.
- Compact topolojide `haproxy.cfg` içindeki Ingress hedeflerini `master0..2` yapın.

### Doğrulama (Faz C)

Helper'da:

```bash
cd ~/openshift/scripts/m18
sudo ./preflight-baremetal.sh --local --topology ha --variant haproxy --check-free-ips
```

- Compact için `--topology compact`. Hiçbir node sanal makinesi henüz yokken `--check-free-ips` tüm node adreslerini boş bulmalıdır.
- `FAIL` kalmadan Faz D'ye geçmeyin.

Host'ta, libvirt DNS yönlendirmesini kontrol edin:

```bash
dig +short @192.168.100.1 api.ocp.lab.example.com
dig +short @192.168.100.1 -x 192.168.100.11
```

**Örnek çıktı:**

```text
192.168.100.10
master0.ocp.lab.example.com.
```

> **İpucu:** Helper'ı bu noktada bir "hazır kopya" olarak saklamak, sonraki denemelerde saatler kazandırır: [Faz G.1](#g1-helperın-hazır-kopyası).

---

## Faz D — Kurulum dosyaları ve agent ISO'su

Helper'da, ENV-08 rehberinin [Faz F.2](../ENV-08-physical-bare-metal/README.md#f2-kurulum-dizinini-hazırlayın) ve [Faz F.3](../ENV-08-physical-bare-metal/README.md#f3-agent-isosunu-üretin) adımlarını uygulayın. Bu ortamda farklı olan tek şey: `agent-config.yaml` içindeki MAC (`52:54:00:00:64:11` …), NIC adı (`enp1s0`) ve kök disk (`/dev/vda`) değerleri **zaten bu ortama göre yazılmıştır**; Faz E'de sanal makineleri aynı MAC'lerle oluşturacaksınız.

> **Not:** libvirt'in virtio ağ kartlarının q35 makine türünde RHCOS içinde `enp1s0` olarak göründüğü **doğrulanmalı** (örnek dosyalardaki yorum). Farklı bir ad görürseniz `agent-config.yaml`'daki `interfaces[].name` ve `networkConfig` içindeki adı düzeltip ISO'yu yeniden üretin.

ISO'yu host'a alın. Host'ta:

```bash
scp -i ~/.ssh/ocp-lab cloud-user@192.168.100.10:ocp-install/ocp/agent.x86_64.iso ~/ocp-agent.iso
sudo mv ~/ocp-agent.iso /var/lib/libvirt/images/ocp-agent.iso
sudo restorecon -v /var/lib/libvirt/images/ocp-agent.iso
ls -lh /var/lib/libvirt/images/
```

- ISO dosyasının adı (`agent.x86_64.iso`) **doğrulanmalı**; helper'da `ls ~/ocp-install/ocp/` ile bakın.
- `mv` ev dizinindeki SELinux bağlamını taşır; `restorecon` dosyaya `virt_image_t` bağlamını verir. Bu adım atlanırsa sanal makine ISO'yu açamaz ("Permission denied").

---

## Faz E — Node sanal makinelerini ISO ile açma

**Ne ve neden:** Her node, boş bir 120 GiB disk ve takılı agent ISO'suyla açılır. ISO, RHCOS'u diske yazar; node yeniden başlayınca artık **diskten** açılmalıdır. Bunu `--boot hd,cdrom` sağlar: disk boşken önyükleyici CD'ye düşer, disk dolunca diskten açar.

Node listesini topolojinize göre seçin. **HA 3 + 2:**

```bash
NODES="master0,52:54:00:00:64:11,8,16384
master1,52:54:00:00:64:12,8,16384
master2,52:54:00:00:64:13,8,16384
worker0,52:54:00:00:64:21,4,16384
worker1,52:54:00:00:64:22,4,16384"
```

**Compact 3** (bunun yerine):

```bash
NODES="master0,52:54:00:00:64:11,8,16384
master1,52:54:00:00:64:12,8,16384
master2,52:54:00:00:64:13,8,16384"
```

- Her satır: `ad,MAC,vCPU,bellek(MiB)`. MAC'ler `agent-config.yaml` ile **birebir** aynıdır.
- Host'unuz küçükse vCPU'yu düşürebilirsiniz; control plane için 4'ün, worker için 2'nin altına inmeyin. Belleği 16384 MiB'ın (control plane) altına indirmeyin.

Sanal makineleri oluşturun ve başlatın:

```bash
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
```

- `while IFS=, read -r ...; done <<< "$NODES"`: Listeyi satır satır okur, virgülle ayırır.
- `--disk path=...,size=120,format=qcow2,bus=virtio`: 120 GiB'lık yeni, seyrek bir qcow2 disk oluşturur; sanal makinede `/dev/vda` olarak görünür (`rootDeviceHints.deviceName: /dev/vda`).
- `--disk ...ocp-agent.iso,device=cdrom,bus=sata`: ISO'yu CD sürücüsü olarak takar. q35 makine türünde eski IDE veri yolu olmadığı için `sata` kullanılır.
- `--boot hd,cdrom`: Önce disk, sonra CD. Kurulum aşaması olmadığı için virt-install sanal makineyi bu sırayla tanımlar ve hemen başlatır.
- `--osinfo rhel9.0`: RHCOS için genel bir RHEL profili. 5.0'ın RHCOS'u RHEL 10 tabanlıdır; `rhel10.0` profilinin daha uygun olup olmadığı **doğrulanmalı** (ikisi de virtio ve q35 kullanır).
- `--graphics vnc,listen=127.0.0.1`: Kurulum ekranını izlemek için yalnızca host'tan erişilebilen bir VNC konsolu. Adresini `sudo virsh domdisplay ocp-master0` gösterir.
- `< /dev/null`: virt-install'ın, döngünün okuduğu listeyi tüketmesini engeller.

> **Uyarı:** Açtığınız node sayısı `install-config.yaml`'daki `replicas` değerleriyle aynı olmalıdır (HA: 3 + 2, compact: 3 + 0). Compact kurulumda worker sanal makinesi **oluşturmayın**.

### Doğrulama (Faz E)

```bash
sudo virsh list --all
sudo virsh domiflist ocp-master0
```

**Örnek çıktı:**

```text
 Id   Name          State
------------------------------
 1    helper        running
 2    ocp-master0   running
 3    ocp-master1   running
 4    ocp-master2   running
 5    ocp-worker0   running
 6    ocp-worker1   running

 Interface   Type      Source    Model    MAC
-------------------------------------------------------------
 vnet1       network   ocp-lab   virtio   52:54:00:00:64:11
```

---

## Faz F — İzleme ve erişim

### F.1 Kurulumu izleyin (helper'da)

```bash
openshift-install agent wait-for bootstrap-complete --dir ~/ocp-install/ocp --log-level=info
openshift-install agent wait-for install-complete --dir ~/ocp-install/ocp --log-level=info
```

Komutların açıklaması: [ENV-08 Faz F.6](../ENV-08-physical-bare-metal/README.md#f6-i̇zleyin). Bekleme sırasında host'ta kaynak kullanımını izleyin:

```bash
sudo virsh domstats --cpu-total --balloon --list-running | grep -E '^Domain|cpu.time|balloon.current'
free -g
```

- Bellek baskısı (`free -g`'de `available` sıfıra yakın) veya disk dolması, bu ortamdaki en olası arıza nedenidir.

Kurulum bitince helper'da:

```bash
export KUBECONFIG=~/ocp-install/ocp/auth/kubeconfig
~/openshift/scripts/m18/cluster-validate.sh --masters 3 --workers 2
```

Compact için `--workers 0`. Ayrıntılar: [ENV-08 Faz G](../ENV-08-physical-bare-metal/README.md#faz-g--kurulum-sonrası-kontrol-listesi).

### F.2 Host'tan ve kendi bilgisayarınızdan erişim

Host, `lab.example.com` adlarını kendi çözücüsüyle çözemez. En sade yol, gereken birkaç adı host'un `/etc/hosts` dosyasına eklemektir (V2'de hepsi helper'ın adresi):

```bash
sudo tee -a /etc/hosts <<'EOF'
# BEGIN ENV-07 ocp
192.168.100.10 api.ocp.lab.example.com console-openshift-console.apps.ocp.lab.example.com oauth-openshift.apps.ocp.lab.example.com
# END ENV-07 ocp
EOF
```

- `/etc/hosts` joker (wildcard) desteklemez; kendi oluşturduğunuz Route adlarını da aynı satıra ekleyin.
- V1 (VIP) varyantında `api` için `192.168.100.5`, `*.apps` adları için `192.168.100.7` yazın.
- `BEGIN`/`END` satırları temizlikte bloğu bulmanızı kolaylaştırır.

Kendi bilgisayarınızdan Web Console'a ve `oc`'a erişim, ENV-01'deki SOCKS tüneli yöntemiyle yapılır: host'a `ssh -N -D 127.0.0.1:1080 ...` (Google Cloud'da IAP ile: `gcloud compute ssh ocp-host --zone="$ZONE" --tunnel-through-iap -- -N -D 127.0.0.1:1080`) ve tarayıcıda/`oc`'ta `socks5h://127.0.0.1:1080`. Adlar host'ta, `/etc/hosts` üzerinden çözülür. Ayrıntılı tarayıcı ayarları: ENV-01 rehberi, Faz G.2–G.5.

```bash
export HTTPS_PROXY=socks5h://127.0.0.1:1080
oc login -u kubeadmin https://api.ocp.lab.example.com:6443
```

- `kubeadmin` parolası helper'da `~/ocp-install/ocp/auth/kubeadmin-password` dosyasındadır; ekrana basıp kopyalamak yerine parola yöneticinize aktarın.

Web Console: `https://console-openshift-console.apps.ocp.lab.example.com`.

---

## Faz G — Anlık kopyalar ve sıfırlama

**Ne ve neden:** Kurulumu birçok kez deneyeceksiniz (HA, compact, V1, bozuk helper challenge'ı). Her seferinde helper'ı baştan kurmak yerine hazır bir kopyasına dönmek, node'ları ise boş diskle yeniden oluşturmak en hızlı yoldur.

Bu rehber, kopyaları sanal makine **kapalıyken** disk dosyasını kopyalayarak alır; bu yöntem her libvirt sürümünde çalışır. libvirt'in kendi anlık görüntü (snapshot) komutları (`virsh snapshot-create-as`) da kullanılabilir, ama RHEL 10'da hangi anlık görüntü türlerinin (iç/dış) UEFI'li ve UEFI'siz konuklarda desteklendiği **doğrulanmalı**.

### G.1 Helper'ın hazır kopyası

Helper hazır olduğunda (Faz C doğrulaması geçtiğinde):

```bash
sudo virsh shutdown helper
sudo virsh domstate helper
sudo cp --sparse=always /var/lib/libvirt/images/helper.qcow2 /var/lib/libvirt/images/helper-ready.qcow2
sudo virsh start helper
```

- `virsh shutdown`: Konuk işletim sistemine düzgün kapanma isteği gönderir. `domstate` `shut off` gösterene kadar bekleyin; açıkken kopyalanan disk tutarsız olabilir.
- `cp --sparse=always`: Seyrek dosyayı seyrek olarak kopyalar; boş alanlar yer kaplamaz.

Helper'ı hazır kopyaya döndürmek (ör. LAB-18-13'teki bozuk helper challenge'ından sonra):

```bash
sudo virsh destroy helper
sudo cp --sparse=always /var/lib/libvirt/images/helper-ready.qcow2 /var/lib/libvirt/images/helper.qcow2
sudo virsh start helper
```

- `virsh destroy`: Sanal makineyi **anında** kapatır (fişi çekmek gibi); sanal makineyi silmez. Zaten kapalıysa hata verir; bu normaldir.

> **Not:** Hazır kopya, kayıtlı RHEL sistem kimliğini ve helper'daki pull secret'ı da içerir. Bu dosyayı paylaşmayın; yalnızca bu host'ta tutun.

### G.2 Node'ları sıfırlama (yeniden kurulum için)

> **Uyarı — Yıkıcı adım:** Aşağıdaki komutlar node sanal makinelerini ve disklerini siler; cluster geri gelmez.

```bash
for vm in $(sudo virsh list --all --name | grep '^ocp-'); do
  sudo virsh destroy "$vm" 2>/dev/null
  sudo virsh undefine "$vm" --nvram --storage vda
done
sudo virsh list --all
```

- `virsh list --all --name | grep '^ocp-'`: Yalnızca adı `ocp-` ile başlayan sanal makineleri seçer (helper'a ve OpenShift Local'a dokunmaz).
- `undefine --storage vda`: Sanal makine tanımını ve **yalnızca** `vda` diskini siler. ISO (`sda`) korunur. `--remove-all-storage` kullanmayın: ISO da silinir.
- `--nvram`: UEFI ile oluşturulmuşsa NVRAM dosyasını da siler. RHEL 10'daki virt-install'ın varsayılan ürün yazılımının (BIOS/UEFI) hangisi olduğu ve UEFI'siz bir sanal makinede bu bayrağın hatasız çalıştığı **doğrulanmalı**.

Sonra helper'da eski kurulum dizinini kaldırıp yedekten yeniden hazırlayın ([ENV-08 Faz H.2](../ENV-08-physical-bare-metal/README.md#h2-aynı-donanıma-yeniden-kurulum-reset)), yeni ISO'yu üretip host'a alın (Faz D) ve Faz E'yi tekrarlayın.

### G.3 (Deneysel) Kurulu cluster'ın kopyası

Kurulu bir cluster'ı (ör. M19 lablarından önce) saklamak için: cluster'ı düzgün kapatın ([Faz H](#faz-h--günlük-açmakapama-düzeni)), tüm node sanal makineleri `shut off` olunca her node diskini G.1'deki gibi `cp --sparse=always` ile kopyalayın. Geri dönüşte kopyaları yerine koyup node'ları başlatın.

> **Uyarı:** Bu bir kısayoldur, yedekleme yöntemi değildir (gerçek yöntem: etcd yedeği, M35). Kurulumdan sonraki ilk 24 saat içinde cluster'ı kapatmayın. Uzun süre kapalı kalan bir cluster'da node sertifikaları yenilenmiş olabilir; açılışta bekleyen CSR'ları onaylamanız gerekebilir. Kopyadan dönülebilecek en uzun süre **doğrulanmalı**.

---

## Faz H — Günlük açma/kapama düzeni

Sıra önemlidir: önce cluster, sonra helper, en son host. Açarken tersi.

```text
Kapatma:  cluster node'ları (düzgün) → helper → (Google Cloud) host VM'i
Açma:     (Google Cloud) host VM'i → ocp-lab ağı (otomatik) → helper → control plane → worker'lar
```

**Kapatma.** Helper'da:

```bash
export KUBECONFIG=~/ocp-install/ocp/auth/kubeconfig
for node in $(oc get nodes -o jsonpath='{.items[*].metadata.name}'); do oc debug node/"${node}" -- chroot /host shutdown -h 1; done
```

Host'ta, node'lar `shut off` olunca:

```bash
sudo virsh list --all
sudo virsh shutdown helper
```

Google Cloud'da (Cloud Shell veya kendi bilgisayarınızda):

```bash
gcloud compute instances stop ocp-host --zone="$ZONE"
gcloud compute instances describe ocp-host --zone="$ZONE" --format="value(status)"
```

Beklenen: `TERMINATED` (durdurulmuş; silinmemiş). Disk ücreti sürer.

**Açma.** Google Cloud'da `gcloud compute instances start ocp-host --zone="$ZONE"` (ücretli adım). Host'ta:

```bash
sudo virsh net-list
sudo virsh start helper
for vm in ocp-master0 ocp-master1 ocp-master2; do sudo virsh start "$vm"; done
for vm in ocp-worker0 ocp-worker1; do sudo virsh start "$vm"; done
```

Compact'ta ikinci döngüyü atlayın. Birkaç dakika sonra helper'da `oc get nodes` ve `oc get csr`; bekleyen CSR varsa LAB-18-11'deki onay adımlarını izleyin.

> **Not:** Düzgün kapatma prosedürünün 5.0'daki güncel hali ve "ilk 24 saat" kuralı **doğrulanmalı** (ENV-08 Faz H.1).

---

## Faz I — Tam temizlik

> **Uyarı — Yıkıcı adımlar:** Bu faz tüm sanal makineleri, disklerini, ağı ve (Google Cloud'da) host VM'ini siler. Saklamak istediğiniz notları ve temizlenmiş kanıtları önce alın.

### I.1 Helper'ın kaydını kaldırın (helper silinmeden önce)

Helper'da:

```bash
sudo subscription-manager unregister
shred -u ~/pull-secret.txt
```

- Kaydı kaldırmazsanız silinen helper, Developer Subscription'daki 16 sistem hakkından birini işgal etmeye devam eder.

### I.2 Host'ta sanal makineleri, diskleri ve ağı silin

```bash
for vm in $(sudo virsh list --all --name | grep -E '^(ocp-|helper$)'); do
  sudo virsh destroy "$vm" 2>/dev/null
  sudo virsh undefine "$vm" --nvram --storage vda
done
sudo rm -f /var/lib/libvirt/images/ocp-agent.iso /var/lib/libvirt/images/helper-ready.qcow2 /var/lib/libvirt/images/ocp-*.qcow2
sudo virsh net-destroy ocp-lab
sudo virsh net-undefine ocp-lab
sudo sed -i '/# BEGIN ENV-07 ocp/,/# END ENV-07 ocp/d' /etc/hosts
rm -rf ~/ocp-lab
```

- `rm -f ... ocp-*.qcow2`: G.3'te aldığınız cluster kopyalarını da siler.
- `net-destroy`: Ağı durdurur; `net-undefine`: tanımını siler.
- `sed -i '/BEGIN/,/END/d'`: Faz F.2'de eklediğiniz `/etc/hosts` bloğunu siler.

### I.3 (Yalnızca Google Cloud) Host VM'ini silin

```bash
gcloud compute instances delete ocp-host --zone="$ZONE"
gcloud compute disks list --filter="name~ocp-host"
```

- Önyükleme diski ve `auto-delete=yes` ile oluşturulan veri diski VM ile birlikte silinir. İkinci komut boş liste döndürmelidir; dönmezse `gcloud compute disks delete DISK_ADI --zone="$ZONE"`.
- Faturalandırma kontrolü: ENV-01 rehberi, Faz J.3.

### Doğrulama (Faz I)

```bash
sudo virsh list --all
sudo virsh net-list --all
ls /var/lib/libvirt/images/
grep -c 'ENV-07' /etc/hosts
```

Beklenen: `ocp-*` ve `helper` yok; `ocp-lab` ağı yok; dizinde bu rehberin dosyaları yok; son komut `0`.

---

## Sorun giderme

| Belirti | Olası neden | Ne yapmalı |
|---|---|---|
| `virt-install`: `Permission denied` (ISO veya disk) | SELinux bağlamı yanlış | `sudo restorecon -v DOSYA`; `ls -Z` ile `virt_image_t` görün. SELinux'u kapatmayın |
| `virt-install`: `--osinfo` hatası | Değer listede yok | `virt-install --osinfo list \| grep -E 'rhel(9\|10)'` ile mevcut değeri seçin |
| Helper'a SSH olmuyor | cloud-init ağ dosyası uygulanmadı | `sudo virsh console helper`; C.3 |
| Node sürekli ISO'dan açılıyor | Önyükleme sırası | `sudo virsh dumpxml ocp-master0 \| grep -A3 '<os'`; `hd` önce olmalı |
| Node kuruluma katılmıyor | MAC veya NIC adı `agent-config.yaml` ile uyuşmuyor | `virsh domiflist`; VNC konsolunda `ip -br link`; ISO'yu yeniden üretin |
| Kurulum yavaş, zaman aşımı, etcd uyarıları | Disk gecikmesi, bellek baskısı, iç içe sanallaştırma | `free -g`, `iostat -x 5` (paket `sysstat`); vCPU/RAM'i artırın veya compact'a geçin |
| `lab.example.com` adları host'ta çözülmüyor | Host libvirt DNS'ini kullanmıyor | `dig @192.168.100.10 ...`; F.2'deki `/etc/hosts` bloğu |
| Node'lar `quay.io`'yu çözemiyor | Helper üst çözücüsü veya NAT | Helper'da `dig quay.io`; host'ta `sudo virsh net-dumpxml ocp-lab` (`forward mode='nat'`) |
| Disk doldu, sanal makineler `paused` | Seyrek diskler büyüdü | `df -h /var/lib/libvirt/images`; yer açın, `sudo virsh resume VM` |

Kurulum hatalarının genel teşhisi: [ENV-08 Faz I](../ENV-08-physical-bare-metal/README.md#faz-i--sorun-giderme-ipuçları).

## Bilinen sınırlamalar

- Hiçbir host'ta çalıştırılmadı (`DOCUMENTED`); boyut hesabı tahmindir.
- KVM sanal makineleri üzerinde `platform: none` kurulumunun destek durumu doğrulanmadı; bulut host'ta iç içe sanallaştırma desteklenmez.
- BMC, RAID, firmware ve kablolama provası yoktur.
- OpenShift Virtualization (M22+) bu ortamda çalıştırılmaz.
- Tüm ortam tek host'a bağlıdır; host arızası tüm cluster'ı durdurur.
- `/etc/hosts` yöntemi joker adları çözmez; her yeni Route adı elle eklenir.

## Eğitmen Notu

**Ne zaman bu ortam:** Fiziksel donanım (ENV-08) yokken veya ders öncesi provada. Sınıfta genellikle eğitmenin host'unda gösterilir; büyük bir iş istasyonu olan öğrenci kendisi kurabilir. Google Cloud varyantı ücretlidir ve ücretsiz denemede açılamaz; öğrenciye önermeden önce maliyeti ve kotayı netleştirin.

**Ders öncesi hazırlık:**

- Faz A–C'yi önceden tamamlayın ve helper'ın hazır kopyasını (G.1) alın. Ders günü yalnızca Faz D–F yapılır.
- RHEL 10 KVM konuk imajını ve OpenShift istemcilerini önceden indirin; ders sırasında indirme beklemesi olmasın.
- Bir kurulumu baştan sona en az bir kez prova edin ve gerçek süreleri `field-notes-single-host.md`'ye yazın; ders planındaki bekleme bölümlerini bu sürelere göre ayarlayın.

**Vurgulanacak noktalar:**

- Buradaki her adımın ENV-08'deki karşılığı: libvirt ağı = anahtar/VLAN, `virt-install --network mac=` = sunucunun NIC'i, `--boot hd,cdrom` = BIOS önyükleme sırası, ISO'yu CD olarak takmak = BMC sanal medyası.
- DHCP'nin neden kapalı olduğu (statik IP planı provası).
- RAM aşırı ayırmanın neden yapılmadığı.

**Sınıfa sorular:**

- "`--boot hd,cdrom` yerine `cdrom,hd` yazsaydık ne olurdu?"
- "Helper kopyasına dönmek neden node'ları yeniden kurmaktan farklı bir işlemdir?"

**Öğrencilerin sık yaptığı hatalar:**

- `restorecon` adımını atlamak → `Permission denied`; `ls -Z` ile gösterin.
- `virsh undefine --remove-all-storage` kullanıp ISO'yu silmek → ISO'yu helper'dan yeniden kopyalayın.
- MAC'leri `agent-config.yaml`'dan farklı yazmak → node kuruluma katılmaz.
- Compact'ta worker sanal makinesi de açmak → kurulum bekler veya fazla node uyarısı verir.
- Google Cloud'da oturum sonunda host VM'ini durdurmamak; düzgün kapatma yapmadan `--max-run-duration`'a güvenmek.

**Ders sonrası sıfırlama:** Node'ları G.2 ile silin, helper'ı G.1'deki hazır kopyaya döndürün. Sınıf tamamen bittiğinde Faz I.

## Doğrulama durumu

**Durum: `DOCUMENTED`.** Hiçbir host'ta çalıştırılmadı; çıktı blokları **örnek çıktıdır**, boyut hesabı tahmindir. Sahip ortamı kurup temizlenmiş çıktıları `evidence/ENV-07-single-host/` altına kaydettiğinde durum güncellenebilir.

Bu rehberde **doğrulanmalı** olarak işaretlenen noktalar:

1. Fiziksel host üzerindeki KVM sanal makinelerine `platform: none` ile kurulumun Red Hat destek durumu.
2. RHEL 10 KVM konuk imajının dosya adı; ilk açılışta kök dosya sistemini kendiliğinden büyütmesi.
3. `virt-install --cloud-init` içinde `clouduser-ssh-key` ve `network-config` alt seçeneklerinin birlikte çalışması; cloud-init v2 ağ dosyasının RHEL 10'da NetworkManager'a doğru çevrilmesi.
4. `dnf install libvirt` sonrası modüler libvirt soketlerinin kendiliğinden etkin olup olmadığı.
5. `--osinfo` değerleri (`rhel10.0` helper için; RHCOS için `rhel9.0` mı `rhel10.0` mı).
6. Virtio NIC'in RHCOS'ta `enp1s0` adıyla göründüğü.
7. Agent ISO dosya adı (`agent.x86_64.iso`).
8. RHEL 10 virt-install'ın varsayılan ürün yazılımı (BIOS/UEFI) ve `virsh undefine --nvram`'ın UEFI'siz konukta davranışı.
9. RHEL 10'da `virsh snapshot-create-as` ile desteklenen anlık görüntü türleri.
10. Düzgün kapatma prosedürü, "ilk 24 saat" kuralı ve kapalı cluster kopyasından dönülebilecek en uzun süre.
11. Boyut hesabının gerçek kurulumda yeterliliği (özellikle iç içe sanallaştırmada etcd gecikmesi).

## Kaynaklar

Tam liste: `docs/references.md`. Başlıca kaynaklar (2026-12-08):

- OpenShift dokümanı (asgari kaynaklar, ABI, DNS/LB): <https://github.com/openshift/openshift-docs> (`enterprise-5.0`, `enterprise-4.22`) — ayrıntı: [ENV-08 Kaynaklar](../ENV-08-physical-bare-metal/README.md#kaynaklar)
- libvirt ağ XML biçimi (`<dns>`, `<forwarder>`, `<ip>`, DHCP'siz ağ): <https://libvirt.org/formatnetwork.html>
- `virt-install` kılavuzu (`--cloud-init`, `--osinfo`, `--boot`, `--import`): <https://github.com/virt-manager/virt-manager/blob/main/man/virt-install.rst>
- Google Cloud iç içe sanallaştırma: <https://docs.cloud.google.com/compute/docs/instances/nested-virtualization/overview>
- `gcloud compute instances create` (`--create-disk`): <https://docs.cloud.google.com/sdk/gcloud/reference/compute/instances/create>
- Kursun M18 dosyaları: `modules/M18-cluster-installation-bare-metal/labs/files/`, `scripts/m18/`
