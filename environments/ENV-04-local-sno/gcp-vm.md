# Google Cloud VM İçinde libvirt ile Tek Node'lu OpenShift (ENV-04 GCP VM)

Bu rehber, OpenShift Local için kurduğunuz Google Cloud VM'inin (`crc-host`) içinde, libvirt sanal makinesi olarak gerçek bir tek node'lu OpenShift (Single Node OpenShift, SNO) kurmaya hazırlanmanızı anlatır: VM boyutu kararı ve hesabı, SNO diski için ayrı bir veri diski, libvirt ağı, aynı VM'in helper rolünde DNS ve NTP sunması, agent ISO'suyla açılış, kendi bilgisayarınızdan SOCKS tüneliyle erişim, açma/kapama disiplini ve temizlik. LAB-18-07 (Agent-based Installer ile SNO, köprü lab) bu ortamı kullanır.

| | |
|---|---|
| **Ortam** | ENV-04 (Yerel Single Node OpenShift) — varyant: `ENV-04 (GCP VM)` |
| **Seviye** | Seviye 2 (M18 köprü labı; M19, M45 ve M35'in tek node'luk lablarında da kullanılır) |
| **Süre** | Hazırlık ~2 saat; her SNO kurulumu ~2 saat, çoğu bekleme (M18 planındaki tahmin; ölçülmedi) |
| **Gerekli yetki** | Google Cloud projesinde ENV-01'deki yetkiler (VM'i durdurma, makine tipi değiştirme, disk oluşturma); VM içinde `sudo`; cluster'da `kubeadmin` (cluster-admin) |
| **Öğrenci başına ortam** | Öğrenci başına bir VM (ENV-01'deki VM'in kendisi). Paylaşımlı kullanım uygun değildir |
| **Maliyet sınıfı** | **S–M — ücretli.** Daha büyük makine tipi seçerseniz saatlik ücret artar; SNO veri diski VM dururken de ücretlenir. Fiyat yazılmaz; güncel fiyatı Google Cloud fiyat sayfalarından hesaplayın |
| **Destek etiketi** | **Deneysel — desteklenmiyor.** SNO, bulut VM'i içinde iç içe sanallaştırmayla (nested virtualization) çalışır. Bu varyantta OpenShift Virtualization çalıştırılmaz |
| **Hedef sürümler** | OpenShift **5.0.3** veya **4.22.24** (`versions.yaml`); aynı anda bir cluster |
| **Doğrulama durumu** | `DOCUMENTED` — çalıştırılmadı |

> **Uyarı — Desteklenmeyen yapılandırma:** Burada OpenShift, Google Cloud VM'inin (L1) içindeki bir KVM sanal makinesinde (L2) çalışır. Red Hat bu yapılandırmayı desteklemez. İç içe sanallaştırma performansı düşürür (Google Cloud, CPU ağırlıklı işlerde %10 veya daha fazla kayıp belirtir) ve etcd'nin disk gecikmesi sınırı (p99 fsync 10 ms) aşılabilir. Bu ortam yalnızca öğrenme içindir.

> **Uyarı — OpenShift Local ile aynı anda çalışmaz:** SNO ve OpenShift Local aynı VM'in CPU ve belleğini paylaşır. SNO'yu başlatmadan önce `crc stop`; OpenShift Local'a dönmeden önce SNO'yu düzgün kapatın ([Faz I](#faz-i--açmakapama-disiplini)).

## İçindekiler

- [Mimari](#mimari)
- [Boyut hesabı ve VM seçenekleri](#boyut-hesabı-ve-vm-seçenekleri)
- [Ön koşullar](#ön-koşullar)
- [Sahibin dolduracağı bilgiler](#sahibin-dolduracağı-bilgiler)
- [Faz A — VM boyutu (isteğe bağlı büyütme)](#faz-a--vm-boyutu-isteğe-bağlı-büyütme)
- [Faz B — SNO veri diski](#faz-b--sno-veri-diski)
- [Faz C — Host hazırlığı](#faz-c--host-hazırlığı)
- [Faz D — libvirt ağı](#faz-d--libvirt-ağı)
- [Faz E — Helper rolü: DNS ve NTP](#faz-e--helper-rolü-dns-ve-ntp)
- [Faz F — Kurulum dosyaları ve agent ISO'su](#faz-f--kurulum-dosyaları-ve-agent-isosu)
- [Faz G — SNO sanal makinesini açma ve kurulumu izleme](#faz-g--sno-sanal-makinesini-açma-ve-kurulumu-izleme)
- [Faz H — Kendi bilgisayarınızdan erişim](#faz-h--kendi-bilgisayarınızdan-erişim)
- [Faz I — Açma/kapama disiplini](#faz-i--açmakapama-disiplini)
- [Faz J — Temizlik](#faz-j--temizlik)
- [Sorun giderme](#sorun-giderme)
- [Bilinen sınırlamalar](#bilinen-sınırlamalar)
- [Eğitmen Notu](#eğitmen-notu)
- [Doğrulama durumu](#doğrulama-durumu)
- [Kaynaklar](#kaynaklar)

## Mimari

```mermaid
flowchart LR
  MAC["Sizin bilgisayarınız<br/>tarayıcı + oc"]
  subgraph G["Google Cloud — europe-west1-b"]
    subgraph VM["crc-host (L1) — RHEL 10, iç içe sanallaştırma açık"]
      SSHD["sshd :22"]
      HLP["Helper rolü<br/>dnsmasq 192.168.100.10:53<br/>chronyd :123"]
      BR["libvirt ağı ocp-lab<br/>köprü virbr-ocp<br/>192.168.100.1 (ağ geçidi, NAT)<br/>192.168.100.10 (helper adresi)"]
      DISK["Veri diski sno-data<br/>/var/lib/libvirt/sno"]
      subgraph SNO["sno0 (L2) — RHCOS"]
        OCP["Tek node OpenShift<br/>192.168.100.30<br/>api.sno.lab.example.com:6443<br/>*.apps.sno.lab.example.com:443"]
      end
      BR --- SNO
      HLP --- BR
      DISK -. "qcow2 + ISO" .- SNO
    end
  end
  INET["İnternet<br/>quay.io, registry.redhat.io"]
  MAC -- "SSH SOCKS tüneli<br/>(IAP veya doğrudan)" --> SSHD
  SSHD -. "ad çözümü: /etc/hosts" .-> OCP
  VM -- "NAT" --> INET
```

Katmanlar ve roller:

- **L1 — `crc-host`:** ENV-01'deki RHEL 10 VM'i. Bu rehberde aynı zamanda M18'in **helper** rolünü üstlenir: DNS (`dnsmasq`) ve NTP (`chronyd`) burada çalışır. SNO'da yük dengeleyici gerekmez: `platform: none` ile tek node'da `api`, `api-int` ve `*.apps` doğrudan node'un adresine çözülür (`install-config.sno.yaml`, `forward.zone`).
- **libvirt ağı `ocp-lab`:** Köprünün iki adresi vardır: `192.168.100.1` (ağ geçidi) ve `192.168.100.10` (helper adresi). Böylece `agent-config.sno.yaml` içindeki DNS ve NTP adresi (`192.168.100.10`) ile ağ geçidi (`192.168.100.1`) **değişmeden** kullanılır. libvirt'in kendi DNS'i bu ağda kapatılır, çünkü `192.168.100.10:53` adresini helper'ın `dnsmasq`'ı kullanır.
- **L2 — `sno0`:** Agent ISO'suyla açılan, RHCOS'u 120 GiB'lık diske yazan tek node.
- **Erişim:** Kendi bilgisayarınızdan yalnızca SSH (port 22) ile bağlanırsınız; SOCKS tüneli tarayıcı ve `oc` trafiğini `crc-host`'un içinden çıkarır. Adlar `crc-host`'un `/etc/hosts` dosyasıyla çözülür. Hiçbir portu internete açmazsınız.

## Boyut hesabı ve VM seçenekleri

**Girdiler (resmî):**

- SNO asgari: **4 vCPU / 16 GB RAM / 120 GB disk.** Belge, 4 vCPU'nun **çok az pay** bıraktığını belirtir (`install-sno-requirements-for-installing-on-a-single-node.adoc`; research-install-track §2).
- Agent-based Installer önerisi (SNO): **8 vCPU / 16 GB / 120 GB.**
- Host payı (`crc-host`'un kendi işletim sistemi, `dnsmasq`, `chronyd`, libvirt): **2 vCPU / 8 GiB** — bu rehberin **tahmini**, resmî değil.

**Hesap:** SNO'ya verilebilecek kaynak = VM'in kaynağı − host payı.

| Seçenek | VM | SNO'ya kalan (hesap) | Bu rehberin SNO ayarı | Değerlendirme |
|---|---|---|---|---|
| **A — mevcut `crc-host`** | `n2-standard-8`: 8 vCPU / 32 GB | 8 − 2 = **6 vCPU**; 32 − 8 = **24 GiB** | 6 vCPU / 24 GiB / 120 GiB | Asgari (4 / 16 / 120) karşılanır, ABI önerisinin (8 vCPU) altındadır. Kurulum için yeterli olabilir; izleme ve ek Operator'larla sıkışır. Ek ücret yok (veri diski hariç) |
| A' — mevcut `crc-host`, 8 vCPU | `n2-standard-8` | 8 − 2 = 6 (8 verilirse host ile yarışır) | 8 vCPU / 24 GiB | ABI önerisini karşılar ama vCPU aşırı ayrılır; host'un `dnsmasq`/`chronyd` yanıtları gecikebilir. Önerilmez |
| **B — büyütülmüş `crc-host`** | `n2-standard-16`: 16 vCPU / 64 GB | 16 − 2 = **14 vCPU**; 64 − 8 = **56 GiB** | 8 vCPU / 32 GiB / 120 GiB | ABI önerisini rahat karşılar; izleme ve Operator lablarına pay kalır. Ortam stratejisinin önerisi (§6.5). Saatlik ücret artar |

**Disk:** SNO diski 120 GiB (≈ 128,8 GB; hem 120 GB önerisini hem olası GiB yorumunu karşılar) + agent ISO'su + pay. `crc-host`'un 150 GB önyükleme diskinde OpenShift Local önbellekleri (sürüm başına ≈ 25 GB, ENV-01 gerçek çalıştırması) durduğu için SNO **ayrı bir 200 GB SSD veri diskine** (`pd-ssd`) konur. Ayrı disk iki işe yarar: etcd için daha düşük gecikme ve temizlikte tek komutla silinebilmesi.

> **Not:** Google Cloud'da 1 vCPU bir iş parçacığıdır (hyper-thread). OpenShift'in asgari değerleri vCPU cinsindendir; bulut VM'inde vCPU sayısı doğrudan kullanılır.

> **Uyarı — Ücretsiz deneme kotası:** 2026-12-07 tarihli gerçek çalıştırmada ücretsiz deneme projesinin toplam vCPU kotası (`CPUS_ALL_REGIONS`) **16** idi ve deneme hesabında kota artışı istenemez. B seçeneği (16 vCPU) bu kotanın tamamını kullanır; projede başka VM çalışamaz. Bölgesel `N2_CPUS` kotasını da ENV-01 Faz A.7'deki komutlarla kontrol edin.

**Karar (K-I8):** Önce A ile deneyin. Kurulum ön doğrulamada reddedilirse, zaman aşımına uğrarsa veya kurulum sonrası lablarda kaynak yetmezse B'ye geçin. Gerçek sonucu [field-notes-gcp-vm.md](field-notes-gcp-vm.md) dosyasına yazın; T-139 fizibilite sonucuna girdi olur.

## Ön koşullar

- [ ] ENV-01 rehberinin (`environments/ENV-01-openshift-local/gcp-vm-install.md`) **Faz A–D'si** tamamlanmış: proje, bütçe uyarısı, `crc-host` VM'i (iç içe sanallaştırma açık), host hazırlığı, `libvirt` grubu. OpenShift Local'ın kurulu olması gerekmez ama çoğu durumda kuruludur.
- [ ] `~/crc-env.sh` (ENV-01 Faz A.5) Cloud Shell'de veya kendi bilgisayarınızda mevcut; `PROJECT_ID`, `ZONE`, `VM_NAME` değişkenlerini tanımlar.
- [ ] Red Hat hesabı, OpenShift denemesi veya aboneliği ve pull secret: [ENV-08 Faz C](../ENV-08-physical-bare-metal/README.md#faz-c--red-hat-hesabı-abonelikler-ve-pull-secret). Pull secret ENV-01 Faz F.2'deki gibi `crc-host`'ta `~/pull-secret.txt` (mod 600) olarak durur.
- [ ] Bilgi: M01 (systemd, firewalld, SELinux), M02 (DNS, `dig`), M16. LAB-18-02 ve LAB-18-03'ü okumuş olmanız yeterlidir; bu rehber gereken kısmı kendisi kurar.

> **Uyarı — Gizli bilgiler:** Pull secret, `kubeadmin` parolası, `auth/kubeconfig`, agent ISO'su ve SSH özel anahtarları repoya, ekran görüntüsüne veya `evidence/` dosyasına girmez.

## Sahibin dolduracağı bilgiler

| # | Bilgi | Sizin değeriniz | Örnek |
|---|---|---|---|
| 1 | Seçenek (A / A' / B) ve makine tipi | | A, `n2-standard-8` |
| 2 | SNO ayarı: vCPU / bellek (MiB) | | 6 / 24576 |
| 3 | OpenShift sürümü | | 5.0.3 |
| 4 | Veri diski adı / boyutu / türü | | `sno-data` / 200 GB / `pd-ssd` |
| 5 | `crc-host`'un üst DNS çözücüsü (`/etc/resolv.conf`) | | `169.254.169.254` |
| 6 | `--max-run-duration` ve gece otomatik durdurma saati (ENV-01) | | 8 saat / 22:00 |
| 7 | Erişim yolu (ENV-01 Yol A `ssh` / Yol B `gcloud` IAP) | | Yol B |
| 8 | SNO kurulum dizini | | `~/ocp-install/sno` |
| 9 | Deneme/abonelik bitiş tarihi | | |

---

## Faz A — VM boyutu (isteğe bağlı büyütme)

A seçeneğinde bu fazı atlayın.

> **Uyarı — Ücretli adım:** Daha büyük makine tipi saatlik makine ücretini ve RHEL kullandıkça öde (PAYG) lisans ücretini (vCPU sayısıyla artar) yükseltir. Bütçe uyarınızın (ENV-01, "Bütçe uyarısı kurun") açık olduğundan emin olun; işiniz bitince [Faz J.5](#j5-makine-tipini-geri-alın)'te `n2-standard-8`'e geri dönün.

Makine tipi yalnızca VM **durmuşken** değiştirilebilir. Önce VM içinde OpenShift Local'ı durdurun (`crc stop`), sonra Cloud Shell'de:

```bash
source ~/crc-env.sh
gcloud compute instances stop "$VM_NAME" --zone="$ZONE"
gcloud compute instances set-machine-type "$VM_NAME" --zone="$ZONE" --machine-type=n2-standard-16
gcloud compute instances start "$VM_NAME" --zone="$ZONE"
```

- `set-machine-type`: Durmuş VM'in makine tipini değiştirir; disk ve veriler aynı kalır.
- `start`: VM'i yeniden başlatır; geçici dış IP değişebilir (ENV-01 Yol A kullanıyorsanız `~/.ssh/config`'i güncelleyin).

### Doğrulama (Faz A)

```bash
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="yaml(status,machineType.basename(),advancedMachineFeatures)"
```

**Örnek çıktı:**

```text
advancedMachineFeatures:
  enableNestedVirtualization: true
machineType: n2-standard-16
status: RUNNING
```

`enableNestedVirtualization: true` **kalmalıdır**. Makine tipi değişiminden sonra bu ayarın korunduğu **doğrulanmalı**; `false` görürseniz devam etmeyin ve ENV-01 Faz I'ya bakın. VM içinde `nproc` (16) ve `grep -cwE 'vmx|svm' /proc/cpuinfo` (> 0) ile de kontrol edin.

---

## Faz B — SNO veri diski

> **Uyarı — Ücretli adım:** SSD kalıcı disk (`pd-ssd`), VM dursa da **her saat ücretlenir**, siz silene kadar. Ayrıca bu disk ENV-01'deki VM silme adımlarıyla **kendiliğinden silinmez** ([Faz J.4](#j4-veri-diskini-silin)).

Cloud Shell'de:

```bash
source ~/crc-env.sh
gcloud compute disks create sno-data --project="$PROJECT_ID" --zone="$ZONE" --size=200GB --type=pd-ssd
gcloud compute instances attach-disk "$VM_NAME" --zone="$ZONE" --disk=sno-data --device-name=sno-data
```

- `disks create ... --type=pd-ssd`: Boş, 200 GB SSD kalıcı disk.
- `attach-disk ... --device-name=sno-data`: Diski VM'e takar; VM içinde `/dev/disk/by-id/google-sno-data` olarak görünür. VM çalışırken takılabilir.

VM'de (ENV-01 Faz D.1'deki gibi bağlanın). Diski biçimlendirip bağlayın:

> **Uyarı — Yıkıcı komut:** `mkfs.xfs` hedef diskteki her şeyi siler. Yalnızca yeni oluşturduğunuz `google-sno-data` diskinde çalıştırın.

```bash
ls -l /dev/disk/by-id/google-sno-data
sudo mkfs.xfs -L snodata /dev/disk/by-id/google-sno-data
sudo mkdir -p /var/lib/libvirt/sno
echo 'LABEL=snodata /var/lib/libvirt/sno xfs defaults,nofail 0 0' | sudo tee -a /etc/fstab
sudo systemctl daemon-reload
sudo mount /var/lib/libvirt/sno
```

- `mkfs.xfs -L snodata`: XFS dosya sistemi ve `snodata` etiketi.
- `/etc/fstab` satırı: Açılışta diski etiketle bağlar. `nofail`, disk takılı değilse açılışın durmasını önler (temizlikte diski söktüğünüzde önemlidir).

Dizine sanal makine imajı SELinux bağlamını kalıcı olarak verin:

```bash
sudo dnf -y install policycoreutils-python-utils
sudo semanage fcontext -a -t virt_image_t "/var/lib/libvirt/sno(/.*)?"
sudo restorecon -Rv /var/lib/libvirt/sno
ls -Zd /var/lib/libvirt/sno
```

- `semanage fcontext -a -t virt_image_t "...(/.*)?"`: Bu dizin ve altındaki her şey için SELinux politikasına kalıcı bir kural ekler. Varsayılan imaj dizini `/var/lib/libvirt/images` zaten bu türdedir; bizim yeni dizinimiz değildir.
- `restorecon -Rv`: Kuralı mevcut dosyalara uygular.
- SELinux'u kapatmak bir çözüm değildir; QEMU'nun imajları açabilmesi için doğru tür gerekir (RHCSA'daki `semanage fcontext` alıştırmasının aynısı).

### Doğrulama (Faz B)

```bash
df -h /var/lib/libvirt/sno
ls -Zd /var/lib/libvirt/sno
```

**Örnek çıktı:**

```text
Filesystem      Size  Used Avail Use% Mounted on
/dev/sdb        200G  1.5G  199G   1% /var/lib/libvirt/sno
system_u:object_r:virt_image_t:s0 /var/lib/libvirt/sno
```

---

## Faz C — Host hazırlığı

VM'de. Önce OpenShift Local'ı durdurun ve kaynakları kontrol edin:

```bash
crc status
crc stop
nproc
free -g
sudo virsh list --all
```

- `crc stop`: CRC VM'ini durdurur, belleğini serbest bırakır. OpenShift Local kurulu değilse komut bulunamaz; atlayın.
- `virsh list --all`: Çalışan sanal makine kalmamalı (`crc` VM'i `shut off` olabilir).

Gerekli paketler ve libvirt servisleri:

```bash
sudo dnf -y install virt-install qemu-img git bind-utils dnsmasq chrony /usr/bin/nmstatectl
for drv in qemu network nodedev nwfilter secret storage; do sudo systemctl enable "virt${drv}d.service"; sudo systemctl enable --now "virt${drv}d.socket"; done
```

- `virt-install`, `qemu-img`: Sanal makine ve disk araçları (`libvirt` ENV-01 Faz D.4'te kuruldu).
- `bind-utils`: `dig`. `dnsmasq`: DNS sunucusu. `chrony`: NTP (zaten kurulu olmalı).
- `/usr/bin/nmstatectl`: Agent ISO'sunu üreten makinede gerekli (resmî doküman).
- Döngü: RHEL 10'un modüler libvirt servislerini etkinleştirir; ağın açılışta otomatik başlaması için servislerin de etkin olması gerekir (ayrıntı: [ENV-07 Faz A.3](../ENV-07-three-node-compact/single-host-libvirt.md#a3-sanallaştırma-paketleri)). Paket kurulumunun bunları zaten etkinleştirip etkinleştirmediği **doğrulanmalı**.

Repoyu VM'e alın ve `openshift-install` ile `oc`'u kurun:

```bash
git clone https://github.com/hakanbayraktar/openshift.git ~/openshift
```

İstemcileri [ENV-08 Faz D.3](../ENV-08-physical-bare-metal/README.md#d3-araçları-kurun)'teki komutlarla indirip doğrulayın ve kurun (`OCP_VERSION=5.0.3` veya `4.22.24`). OpenShift Local'ın kendi `oc`'u (`crc oc-env`) ile karışmaması için yeni bir terminalde `command -v oc` ile hangisini kullandığınızı kontrol edin.

Node'lara SSH için anahtar:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/ocp-lab -C "ocp-lab"
```

Helper rolünde yük dengeleyiciye gerek yoktur. LAB-18-04'ü bu VM'de prova ettiyseniz HAProxy'yi durdurun; açık kalırsa 80/443/6443 portlarını tutar ve OpenShift Local ile çakışır:

```bash
systemctl is-active haproxy && sudo systemctl stop haproxy
```

### Doğrulama (Faz C)

```bash
command -v virt-install nmstatectl openshift-install
openshift-install version | head -n 1
sudo virsh list --all
free -g
```

Beklenen: üç komut da bulunuyor; `openshift-install` seçtiğiniz sürüm; çalışan sanal makine yok; kullanılabilir bellek SNO ayarınızdan (24 veya 32 GiB) fazla.

---

## Faz D — libvirt ağı

**Ne ve neden:** SNO, statik IP'li bir L2 ağına bağlanır. Köprü hem ağ geçidi (`.1`) hem helper adresi (`.10`) olur; böylece örnek dosyalar değişmeden kullanılır. libvirt'in DNS'i **kapatılır** (`<dns enable='no'/>`), çünkü libvirt'in `dnsmasq`'ı köprüdeki her adresi dinler ve `192.168.100.10:53`'ü helper'ın `dnsmasq`'ıyla paylaşamaz. DHCP de yoktur.

```bash
mkdir -p ~/ocp-lab
cat > ~/ocp-lab/ocp-lab-sno-net.xml <<'EOF'
<network>
  <name>ocp-lab</name>
  <forward mode='nat'/>
  <bridge name='virbr-ocp' stp='on' delay='0'/>
  <dns enable='no'/>
  <ip address='192.168.100.1' netmask='255.255.255.0'/>
  <ip address='192.168.100.10' netmask='255.255.255.0'/>
</network>
EOF
sudo virsh net-define ~/ocp-lab/ocp-lab-sno-net.xml
sudo virsh net-start ocp-lab
sudo virsh net-autostart ocp-lab
```

- `<forward mode='nat'/>`: SNO internete `crc-host` üzerinden çıkar (imajları `quay.io`'dan çeker).
- `<dns enable='no'/>`: libvirt bu ağ için DNS sunucusu kurmaz.
- İki `<ip>` öğesi: libvirt bir ağda aynı aileden birden fazla adrese izin verir (DHCP yalnızca birinde olabilir; burada hiç yok). Aynı alt ağdaki iki adresin köprüye sorunsuz eklendiği bu kurulumda **doğrulanmalı**.
- `net-define` / `net-start` / `net-autostart`: Tanımla, başlat, açılışta otomatik başlat.

Güvenlik duvarı: libvirt köprüsü genellikle `libvirt` adlı firewalld bölgesine konur; SNO'nun helper adresine DNS ve NTP sorgusu gönderebilmesi için bu bölgede iki servis açık olmalıdır:

```bash
sudo firewall-cmd --get-zone-of-interface=virbr-ocp
sudo firewall-cmd --permanent --zone=libvirt --add-service=dns
sudo firewall-cmd --permanent --zone=libvirt --add-service=ntp
sudo firewall-cmd --reload
sudo firewall-cmd --zone=libvirt --list-services
```

- İlk komut köprünün bölgesini gösterir; `libvirt` dışında bir ad görürseniz sonraki komutlarda o adı kullanın. RHEL 10'daki libvirt sürümünde bölge atamasının ve `libvirt` bölgesinin varsayılan servislerinin bu şekilde olduğu **doğrulanmalı**.

### Doğrulama (Faz D)

```bash
sudo virsh net-list --all
ip -4 addr show dev virbr-ocp
```

**Örnek çıktı:**

```text
 Name      State    Autostart   Persistent
--------------------------------------------
 default   active   yes         yes
 ocp-lab   active   yes         yes

5: virbr-ocp: <NO-CARRIER,BROADCAST,MULTICAST,UP> mtu 1500 qdisc noqueue state DOWN group default qlen 1000
    inet 192.168.100.1/24 brd 192.168.100.255 scope global virbr-ocp
       valid_lft forever preferred_lft forever
    inet 192.168.100.10/24 brd 192.168.100.255 scope global secondary virbr-ocp
       valid_lft forever preferred_lft forever
```

Beklenen: iki adres de görünür (`.10` "secondary" olarak). Görünmüyorsa [Sorun giderme](#sorun-giderme)'deki yedek yolu kullanın.

---

## Faz E — Helper rolü: DNS ve NTP

### E.1 DNS (`dnsmasq`)

M18'in `dnsmasq` dosyası tek node için gereken kayıtları (`api.sno`, `api-int.sno`, `*.apps.sno`, `sno0.sno` ve PTR) zaten içerir. Bu ortamda değişen tek satır üst çözücüdür: dosyadaki `server=192.168.100.1` libvirt'in DNS'ini varsayar; burada libvirt DNS'i kapalı olduğu için `crc-host`'un kendi üst çözücüsünü yazarsınız.

```bash
F=~/openshift/modules/M18-cluster-installation-bare-metal/labs/files
sudo cp "$F/lab-18-02/dnsmasq-dns.conf" /etc/dnsmasq.d/ocp-dns.conf
UPSTREAM="$(awk '/^nameserver/ {print $2; exit}' /etc/resolv.conf)"
echo "upstream resolver: ${UPSTREAM}"
sudo sed -i "s/^server=192\.168\.100\.1$/server=${UPSTREAM}/" /etc/dnsmasq.d/ocp-dns.conf
grep -n '^server=' /etc/dnsmasq.d/ocp-dns.conf
sudo restorecon -v /etc/dnsmasq.d/ocp-dns.conf
```

- `F=...`: Örnek dosyaların bulunduğu dizin; sonraki komutları kısaltır.
- `awk '/^nameserver/ ...' /etc/resolv.conf`: `crc-host`'un kullandığı ilk DNS sunucusunu bulur. Google Cloud'da bu genellikle meta veri sunucusudur (`169.254.169.254`).
- `sed -i "s/^server=.../"`: Dosyadaki üst çözücü satırını değiştirir; `grep` sonucu kontrol etmenizi sağlar.

RHEL 10'un varsayılan `dnsmasq.conf` dosyasının `/etc/dnsmasq.d` dizinini okuduğunu ve çakışan bir ayar içermediğini kontrol edin (dosya başlığındaki not), sonra port 53'ün boş olduğunu görün ve servisi başlatın:

```bash
grep -vE '^\s*(#|$)' /etc/dnsmasq.conf
sudo ss -lunp 'sport = :53'
sudo dnsmasq --test
sudo systemctl enable --now dnsmasq
```

- `grep -vE '^\s*(#|$)'`: Yorum ve boş satırlar dışındaki ayarları gösterir; `conf-dir=/etc/dnsmasq.d...` satırı görünmelidir.
- `ss -lunp 'sport = :53'`: UDP 53'ü dinleyen süreçler. Başka bir süreç `127.0.0.1:53` veya `192.168.100.10:53`'ü tutuyorsa `dnsmasq` açılamaz.
- `dnsmasq --test`: Yapılandırmanın sözdizimini denetler.

`dnsmasq` dosyası `bind-interfaces` kullanır; yani `192.168.100.10` adresi köprüde **yokken** başlarsa (ör. host açılırken libvirt ağından önce) hata verip kapanır. Kendiliğinden toparlanması için yeniden deneme ayarı ekleyin:

```bash
sudo mkdir -p /etc/systemd/system/dnsmasq.service.d
printf '[Service]\nRestart=on-failure\nRestartSec=10\n' | sudo tee /etc/systemd/system/dnsmasq.service.d/10-retry.conf
sudo systemctl daemon-reload
```

- systemd ekleme (drop-in) dosyası, paketin servis dosyasını değiştirmeden `dnsmasq` başarısız olursa 10 saniye sonra yeniden başlatılmasını sağlar.

### E.2 NTP (`chronyd`)

M18'in `chrony.conf` dosyasını kullanın; Google Cloud'da önerilen zaman kaynağı meta veri sunucusudur (dosyadaki yorum):

```bash
sudo cp -a /etc/chrony.conf /etc/chrony.conf.orig
sudo cp "$F/lab-18-03/chrony.conf" /etc/chrony.conf
sudo sed -i 's/^pool 2\.rhel\.pool\.ntp\.org iburst$/server metadata.google.internal iburst/' /etc/chrony.conf
sudo restorecon -v /etc/chrony.conf
sudo systemctl restart chronyd
chronyc sources -v
```

- `cp -a ... .orig`: Özgün dosyanın yedeği; temizlikte geri yüklenir.
- `sed`: `pool` satırını Google'ın meta veri sunucusuyla değiştirir.
- Dosyadaki `allow 192.168.100.0/24`, makine ağına zaman sunar; `local stratum 10`, üst kaynak yoksa da sunmaya devam eder.

### E.3 Host'ta ad çözümü

`crc-host` kendi sorgularında `dnsmasq`'ı kullanmaz (`/etc/resolv.conf` değişmez). Kurulumu izleyen `openshift-install`, `oc` ve SOCKS tüneli bu adları host'ta çözmek zorundadır; en sade yol `/etc/hosts`'tur:

```bash
sudo tee -a /etc/hosts <<'EOF'
# BEGIN ENV-04 sno
192.168.100.30 api.sno.lab.example.com api-int.sno.lab.example.com console-openshift-console.apps.sno.lab.example.com oauth-openshift.apps.sno.lab.example.com
# END ENV-04 sno
EOF
```

- `/etc/hosts` joker (wildcard) desteklemez; kendi oluşturduğunuz Route adlarını aynı satıra ekleyin.
- OpenShift Local da bu dosyaya kendi satırlarını yazar (`api.crc.testing` …); onlara dokunmayın.

### Doğrulama (Faz E)

```bash
cd ~/openshift/scripts/m18
./verify-dns.sh --topology sno
./verify-ntp.sh --local
sudo ./preflight-baremetal.sh --local --topology sno
```

- `verify-dns.sh --topology sno`: `api.sno`, `api-int.sno`, `*.apps.sno` ve `sno0.sno` kayıtlarını (A ve PTR), ayrıca `quay.io` özyinelemesini `192.168.100.10` üzerinden sorgular. Değerler `cluster.env.example`'daki `SNO_*` satırlarından gelir.
- `verify-ntp.sh --local`: `chronyd`'nin eşzamanlı olduğunu ve `allow` satırını kontrol eder. `sudo` olmadan çalıştığı için güvenlik duvarı kontrolünü atlar (`INFO  firewalld check skipped`); bu kontrol `preflight-baremetal.sh` içinde `sudo` ile yapılır.
- `preflight-baremetal.sh --local --topology sno`: Yük dengeleyici kontrolleri SNO'da atlanır. Bu VM'de httpd kurmadıysanız (LAB-18-03'ün dosya sunucusu kısmı) **iki FAIL beklenir**; ikisinin de nedeni httpd'dir ve SNO kurulumunu engellemez, çünkü SNO kurulumu httpd'ye ihtiyaç duymaz:
  - "2. Helper services": `FAIL  service: httpd not active`
  - "6. HTTP file server": `FAIL  GET http://192.168.100.10:8080/ocp/ -> ...`
  - Bunların dışında FAIL kalmamalıdır.
- NTP için güvenlik duvarı kontrolü bölgeyi kendisi bulur: önce makine ağının (`192.168.100.0/24`) bağlı olduğu kaynak (source) bölgesine, sonra `192.168.100.10` adresini taşıyan arayüzün (`virbr-ocp`) bölgesine, en son varsayılan bölgeye bakar. Bu ortamda `libvirt` bölgesini seçer ve Faz D'de açtığınız `ntp` servisini görür. `libvirt` bölgesinin hedefi `ACCEPT` olsa da sonunda bir `reject` kuralı bulunduğu için betik bu bölgeyi "her şeyi kabul eden" bölge saymaz; servisin gerçekten açık olmasını ister. Faz D'yi atladıysanız beklenen satır `FAIL  firewalld zone libvirt: ntp (123/udp) not open (...)` olur. Bölgeyi elle seçmek için `--zone libvirt` ekleyin.

**Örnek çıktı (kısaltılmış; ileti biçimleri betik kaynağından ve 2026-12-08 helper provasından alındı, bu ortamda çalıştırılmadı):**

```text
== 2. Helper services ==
PASS  DNS: dnsmasq.service active
PASS  service: chronyd active
FAIL  service: httpd not active
== 3. DNS ==
...
PASS  verify-dns: no failed check
== 4. Load balancer ==
INFO  skipped: no external load balancer for --variant vip or a single-node cluster
== 5. NTP ==
...
PASS  firewalld zone libvirt opens ntp (123/udp)
...
PASS  verify-ntp: no failed check
== 6. HTTP file server ==
FAIL  GET http://192.168.100.10:8080/ocp/ -> 'no answer' (httpd on 8080? firewalld? SELinux context?)
```

---

## Faz F — Kurulum dosyaları ve agent ISO'su

VM'de, repo **dışında** boş bir dizinde:

```bash
mkdir -p ~/ocp-install/sno ~/ocp-install/backup
chmod 700 ~/ocp-install ~/ocp-install/sno ~/ocp-install/backup
cp "$F/lab-18-07/install-config.sno.yaml" ~/ocp-install/sno/install-config.yaml
cp "$F/lab-18-07/agent-config.sno.yaml" ~/ocp-install/sno/agent-config.yaml
```

- `$F` Faz E.1'de tanımlandı; yeni bir terminaldeyseniz o satırı yeniden çalıştırın.
- `agent-config.sno.yaml` bu ortama göre yazılmıştır: MAC `52:54:00:00:64:30`, NIC `enp1s0`, disk `/dev/vda`, IP `192.168.100.30`, DNS ve NTP `192.168.100.10`, ağ geçidi `192.168.100.1`. Değiştirmeniz gerekmez. (Virtio NIC'in RHCOS'ta `enp1s0` adıyla göründüğü **doğrulanmalı**.)

Pull secret'ı ve SSH genel anahtarını, içeriklerini ekrana basmadan yer tutuculara yerleştirin. Komut, [ENV-08 Faz F.2](../ENV-08-physical-bare-metal/README.md#f2-kurulum-dizinini-hazırlayın)'dekiyle aynıdır; yalnızca dosya yolu farklıdır:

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
```

- Son satır yedek alır: `openshift-install` ISO'yu üretirken iki dosyayı **siler**. Yedek de pull secret içerir; gizlidir.

Statik kontrol ve ISO üretimi:

```bash
~/openshift/scripts/m18/preflight-baremetal.sh --topology sno --install-dir ~/ocp-install/sno
openshift-install agent create image --dir ~/ocp-install/sno --log-level=info
ls -lh ~/ocp-install/sno/
```

- `--install-dir`: Yer tutucuların değiştirildiğini, adların plana uyduğunu, `AgentConfig` `apiVersion`'ını (`v1beta1`), `rendezvousIP`'yi (SNO'da node'un kendisi, `192.168.100.30`), dizinin repo dışında olduğunu ve izinleri kontrol eder.
- `agent create image`: Tek önyüklenebilir ISO üretir. Dosya adı genellikle `agent.x86_64.iso`'dur (**doğrulanmalı**; `ls` çıktısına bakın).

ISO'yu sanal makine dizinine taşıyın:

```bash
sudo cp ~/ocp-install/sno/agent.x86_64.iso /var/lib/libvirt/sno/sno-agent.iso
sudo restorecon -v /var/lib/libvirt/sno/sno-agent.iso
```

> **Uyarı:** ISO pull secret ve cluster sertifikaları içerir. Kullanım süresi (sertifika penceresi) hedef sürüm için **doğrulanmalı**; ISO'yu kuruluma başlayacağınız oturumda üretin.

---

## Faz G — SNO sanal makinesini açma ve kurulumu izleme

### G.1 Zaman penceresini kontrol edin

ENV-01'de `crc-host` `--max-run-duration=8h` ile oluşturuldu ve gece otomatik durdurma zamanlaması (Faz C) var. Süre dolduğunda Google VM'i durdurur; bu, SNO'nun **fişini çekmek** demektir ve kurulum ortasında olursa kurulum bozulur.

- [ ] Kuruluma başlamadan önce en az 3 saatlik pencere kaldığından emin olun (M18 planındaki ~2 saatlik tahmin + pay). Emin değilseniz VM'i durdurup başlatın; süre her başlatmada sıfırdan sayılır.
- [ ] Gece durdurma saatine yakın kuruluma başlamayın.

### G.2 Sanal makineyi oluşturun

A seçeneği (`n2-standard-8`):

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
```

B seçeneğinde (`n2-standard-16`) `--memory 32768 --vcpus 8` kullanın.

- `--memory 24576`: 24 GiB (MiB cinsinden). Asgari 16 GB'ın altına inmeyin.
- `--vcpus 6`: 6 sanal CPU (asgari 4, ABI önerisi 8).
- `--cpu host-passthrough`: Host CPU özelliklerini (x86-64-v3 dahil) sanal makineye geçirir.
- `--osinfo rhel9.0`: RHCOS için genel RHEL profili; 5.0'da `rhel10.0`'ın daha uygun olup olmadığı **doğrulanmalı** (`virt-install --osinfo list | grep rhel`).
- İlk `--disk`: 120 GiB'lık yeni seyrek qcow2; sanal makinede `/dev/vda`.
- İkinci `--disk ... device=cdrom,bus=sata`: Agent ISO'su CD olarak.
- `--network ...mac=52:54:00:00:64:30`: `agent-config.yaml` ile **aynı** MAC; ISO node'u bu MAC ile tanır.
- `--boot hd,cdrom`: Disk boşken CD'den açılır; RHCOS diske yazıldıktan sonraki yeniden başlatmada diskten açılır.
- `--graphics vnc,listen=127.0.0.1`: Kurulum ekranı için yalnızca VM içinden erişilebilen VNC (adres: `sudo virsh domdisplay sno0`).

### G.3 Kurulumu izleyin

```bash
openshift-install agent wait-for bootstrap-complete --dir ~/ocp-install/sno --log-level=info
openshift-install agent wait-for install-complete --dir ~/ocp-install/sno --log-level=info
```

- `bootstrap-complete`: Node'un keşfini, doğrulamaları ve control plane'in ayağa kalkışını izler. SNO'da node aynı zamanda rendezvous host'tur (`192.168.100.30`, TCP 8090).
- `install-complete`: Tüm ClusterOperator'lar hazır olana kadar bekler; sonunda Console adresini ve `kubeadmin` parolasının yerini yazar.

Başka bir terminalde kaynakları izleyin:

```bash
free -g
df -h /var/lib/libvirt/sno
sudo virsh domstate sno0
```

Gerçek süreleri [field-notes-gcp-vm.md](field-notes-gcp-vm.md) dosyasına yazın.

### Doğrulama (Faz G)

```bash
export KUBECONFIG=~/ocp-install/sno/auth/kubeconfig
~/openshift/scripts/m18/cluster-validate.sh --masters 1 --workers 0
```

- Tek node için `--masters 1 --workers 0`. Ayrıntılı kontrol listesi: [ENV-08 Faz G](../ENV-08-physical-bare-metal/README.md#faz-g--kurulum-sonrası-kontrol-listesi) ve LAB-18-11.
- Temizlenmiş çıktıyı `evidence/ENV-04-gcp/cluster-validate.txt` olarak saklayın.

---

## Faz H — Kendi bilgisayarınızdan erişim

ENV-01'deki SOCKS tüneli yöntemi aynen geçerlidir; yalnızca adresler farklıdır.

1. Tüneli kendi bilgisayarınızda açın: Yol A `ssh -N -D 127.0.0.1:1080 crc-gcp` veya Yol B `gcloud compute ssh crc-host --zone=europe-west1-b --tunnel-through-iap -- -N -D 127.0.0.1:1080` (ENV-01 Faz G.2).
2. `oc` (başka bir terminalde):

```bash
export HTTPS_PROXY=socks5h://127.0.0.1:1080
oc login -u kubeadmin https://api.sno.lab.example.com:6443
oc get nodes
```

- `socks5h`: Ad çözümünü `crc-host`'a bırakır; `api.sno.lab.example.com` orada Faz E.3'teki `/etc/hosts` ile çözülür.
- `kubeadmin` parolası `crc-host`'ta `~/ocp-install/sno/auth/kubeadmin-password` dosyasındadır; parola yöneticinize aktarın, sohbete veya ekran görüntüsüne koymayın.
- Kendi imzalı sertifika uyarısı çıkar; lab ortamında kabul edebilirsiniz.

3. Web Console: tarayıcıyı ENV-01 Faz G.5'teki gibi SOCKS'a yönlendirin (Firefox'ta "Proxy DNS when using SOCKS v5" işaretli) ve `https://console-openshift-console.apps.sno.lab.example.com` adresini açın.

> **Uyarı:** `HTTPS_PROXY` bu terminaldeki tüm HTTPS isteklerini tünelden geçirir. Başka bir cluster'a bağlanacağınız terminalde `unset HTTPS_PROXY`.

---

## Faz I — Açma/kapama disiplini

Sıra önemlidir. SNO'yu düzgün kapatmadan `crc-host`'u durdurmak, cluster'ın fişini çekmektir.

```text
Kapatma:  SNO (düzgün) → domstate "shut off" → crc-host'u durdur → TERMINATED
Açma:     crc-host'u başlat → ocp-lab ağı + dnsmasq kontrolü → sno0'ı başlat → node Ready, CSR kontrolü
SNO ↔ OpenShift Local geçişi:  biri tamamen kapanmadan diğeri açılmaz
```

**Kapatma** (VM'de):

```bash
export KUBECONFIG=~/ocp-install/sno/auth/kubeconfig
oc debug node/sno0 -- chroot /host shutdown -h 1
sleep 120
sudo virsh domstate sno0
```

- `oc debug node/... shutdown -h 1`: Node'u 1 dakika sonra düzgün kapatır (resmî "cluster'ı düzgün kapatma" yöntemi; 5.0'daki güncel hali **doğrulanmalı**). Node adını `oc get nodes` ile kontrol edin.
- `domstate` `shut off` göstermeden devam etmeyin.

> **Uyarı — İlk 24 saat:** Kurulumdan sonraki ilk 24 saat içinde cluster'ı kapatmamaya çalışın; ilk sertifika yenileme döngüsü bu süre içinde gerçekleşir (kural ve süre **doğrulanmalı**). ENV-01'in 8 saatlik çalışma sınırı bunu zorlaştırır: kurulumu bir oturumun başında yapın, oturum boyunca SNO'yu açık tutun ve ilk kapatmadan sonraki açılışta bekleyen CSR'ları kontrol edin. Bu kısıt, bu ortamın deneysel olmasının nedenlerinden biridir.

Cloud Shell'de:

```bash
source ~/crc-env.sh
gcloud compute instances stop "$VM_NAME" --zone="$ZONE"
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="value(status)"
```

Beklenen: `TERMINATED`. Önyükleme diski ve SNO veri diski ücretlenmeye devam eder.

**Açma.** Cloud Shell'de `gcloud compute instances start "$VM_NAME" --zone="$ZONE"` (ücretli adım). VM'de:

```bash
sudo virsh net-list --all
ip -4 addr show dev virbr-ocp | grep -c 'inet '
systemctl is-active dnsmasq chronyd
sudo virsh start sno0
```

- `ocp-lab` `active` değilse `sudo virsh net-start ocp-lab`, ardından `sudo systemctl restart dnsmasq`.
- `grep -c 'inet '` sonucu `2` olmalı (iki adres).
- Birkaç dakika sonra:

```bash
export KUBECONFIG=~/ocp-install/sno/auth/kubeconfig
oc get nodes
oc get csr
```

Bekleyen (`Pending`) CSR varsa LAB-18-11'deki onay adımlarını izleyin. Uzun süre kapalı kalan bir cluster'ın açılması normalden uzun sürebilir.

**OpenShift Local'a dönmek:** SNO'yu kapatın (yukarıda), sonra `crc start`. İkisini aynı anda çalıştırmayın.

---

## Faz J — Temizlik

> **Uyarı — Yıkıcı adımlar:** Bu faz SNO cluster'ını, diskini ve veri diskini geri alınamaz şekilde siler. Saklamak istediğiniz notları ve temizlenmiş kanıtları önce alın. `crc-host` ve OpenShift Local yerinde kalır.

### J.1 SNO sanal makinesini ve ISO'yu silin

VM'de:

```bash
sudo virsh destroy sno0 2>/dev/null
sudo virsh undefine sno0 --nvram --storage vda
sudo rm -f /var/lib/libvirt/sno/sno-agent.iso
sudo virsh list --all
```

- `virsh destroy`: Sanal makineyi anında kapatır (zaten kapalıysa hata verir; normaldir).
- `undefine --storage vda`: Tanımı ve yalnızca `vda` diskini siler. `--nvram`: UEFI ile oluşturulmuşsa NVRAM dosyasını da siler; UEFI'siz konukta davranışı **doğrulanmalı**.

### J.2 Ağı, helper ayarlarını ve ad kayıtlarını geri alın

```bash
sudo virsh net-destroy ocp-lab
sudo virsh net-undefine ocp-lab
sudo systemctl disable --now dnsmasq
sudo rm -f /etc/dnsmasq.d/ocp-dns.conf /etc/systemd/system/dnsmasq.service.d/10-retry.conf
sudo systemctl daemon-reload
sudo cp -a /etc/chrony.conf.orig /etc/chrony.conf
sudo systemctl restart chronyd
sudo firewall-cmd --permanent --zone=libvirt --remove-service=ntp
sudo firewall-cmd --reload
sudo sed -i '/# BEGIN ENV-04 sno/,/# END ENV-04 sno/d' /etc/hosts
```

- Helper labları (LAB-18-02/03) için `dnsmasq` ve `chrony` ayarlarını bu VM'de tutmak istiyorsanız bu adımları atlayın.
- `--remove-service=ntp`: Faz D'de eklediğiniz NTP iznini kaldırır. `dns` servisi `libvirt` bölgesinde varsayılan olarak açıksa (doğrulanmalı) ona dokunmayın; değilse onu da kaldırın.
- `sed ... /etc/hosts`: Faz E.3'teki bloğu siler.

Gizli dosyalar:

```bash
shred -u ~/ocp-install/sno/auth/kubeadmin-password ~/ocp-install/sno/auth/kubeconfig ~/ocp-install/backup/install-config.yaml ~/ocp-install/backup/agent-config.yaml
rm -rf ~/ocp-install ~/ocp-lab
```

`~/pull-secret.txt` OpenShift Local için de kullanılır; ENV-01 temizliğinde (Faz J.1) silinir.

### J.3 Veri diskini sökün (VM'de)

```bash
sudo umount /var/lib/libvirt/sno
sudo sed -i '/^LABEL=snodata /d' /etc/fstab
sudo semanage fcontext -d "/var/lib/libvirt/sno(/.*)?"
sudo rmdir /var/lib/libvirt/sno
sudo systemctl daemon-reload
```

- `fstab` satırını silmek, disk söküldükten sonraki açılışlarda gereksiz bağlama denemesini önler.
- `semanage fcontext -d`: Faz B'de eklediğiniz SELinux kuralını siler.

### J.4 Veri diskini silin

> **Uyarı — Ücret:** Bu adımı atlarsanız disk ücreti sürer. ENV-01'deki VM silme adımları (Faz J.2, `99-delete-vm.sh`) bu ayrı oluşturulmuş diski **silmez**; `99-delete-vm.sh` yalnızca bağlı olmayan diskleri listeler.

Cloud Shell'de:

```bash
source ~/crc-env.sh
gcloud compute instances detach-disk "$VM_NAME" --zone="$ZONE" --disk=sno-data
gcloud compute disks delete sno-data --zone="$ZONE"
gcloud compute disks list --filter="name=sno-data"
```

Beklenen: son komut boş liste (`Listed 0 items.`).

### J.5 Makine tipini geri alın

B seçeneğini kullandıysanız, OpenShift Local için `n2-standard-8`'e dönün (VM durmuşken):

```bash
gcloud compute instances stop "$VM_NAME" --zone="$ZONE"
gcloud compute instances set-machine-type "$VM_NAME" --zone="$ZONE" --machine-type=n2-standard-8
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="yaml(machineType.basename(),advancedMachineFeatures)"
```

### Doğrulama (Faz J)

| Kontrol | Nerede | Beklenen |
|---|---|---|
| `sudo virsh list --all` | VM | `sno0` yok |
| `sudo virsh net-list --all` | VM | `ocp-lab` yok |
| `grep -c 'ENV-04' /etc/hosts` | VM | `0` |
| `gcloud compute disks list --filter="name=sno-data"` | Cloud Shell | Boş |
| `machineType` | Cloud Shell | ENV-01'de kullandığınız tip |

---

## Sorun giderme

| Belirti | Olası neden | Ne yapmalı |
|---|---|---|
| `192.168.100.10` köprüde görünmüyor | libvirt aynı alt ağdaki ikinci adresi eklemedi | Yedek yol: `sudo ip addr add 192.168.100.10/24 dev virbr-ocp` (kalıcı değildir; her `net-start`'tan sonra tekrarlanır), sonra `sudo systemctl restart dnsmasq`. Gözleminizi field-notes'a yazın |
| `dnsmasq` açılmıyor: `failed to create listening socket` | `.10` adresi yok veya port 53 dolu | `ip -4 addr show dev virbr-ocp`; `sudo ss -lunp 'sport = :53'` |
| SNO DNS veya NTP'ye ulaşamıyor | firewalld bölgesi | `sudo firewall-cmd --get-zone-of-interface=virbr-ocp`; o bölgede `dns` ve `ntp` |
| `virt-install`: `Permission denied` | SELinux bağlamı | `ls -Z /var/lib/libvirt/sno`; `sudo restorecon -Rv /var/lib/libvirt/sno`. SELinux'u kapatmayın |
| Ön doğrulama node'u reddediyor (CPU/RAM/disk) | SNO ayarı asgarinin altında | `--vcpus` ≥ 4, `--memory` ≥ 16384, disk ≥ 120 GiB; gerekirse B seçeneği |
| Node kuruluma katılmıyor | MAC/NIC adı uyuşmuyor | `sudo virsh domiflist sno0`; VNC konsolunda `ip -br link`; `agent-config.yaml`'ı düzeltip ISO'yu yeniden üretin |
| `wait-for` API'ye ulaşamıyor | Host'ta ad çözümü | `getent hosts api.sno.lab.example.com` → `192.168.100.30`; Faz E.3 |
| İmaj çekme hataları | Üst DNS veya NAT | `dig @192.168.100.10 quay.io`; `sudo virsh net-dumpxml ocp-lab` (`forward mode='nat'`) |
| VM kurulum ortasında durdu | `--max-run-duration` veya gece zamanlaması | Kurulum bozulmuş olabilir; J.1 + Faz F–G ile yeniden kurun. G.1'deki pencere kontrolünü uygulayın |
| Kurulum çok yavaş, etcd uyarıları | İç içe sanallaştırma, disk gecikmesi, vCPU azlığı | B seçeneği; veri diskinin `pd-ssd` olduğunu kontrol edin |
| `crc start` başarısız (SNO sonrası) | SNO hâlâ çalışıyor veya HAProxy portları tutuyor | `sudo virsh list`; `systemctl is-active haproxy` |

Kurulum hatalarının genel teşhisi: [ENV-08 Faz I](../ENV-08-physical-bare-metal/README.md#faz-i--sorun-giderme-ipuçları).

## Bilinen sınırlamalar

- Hiçbir adım çalıştırılmadı (`DOCUMENTED`); `n2-standard-8` ile SNO'nun kurulup kurulamayacağı bilinmiyor (T-139, K-I8).
- İç içe sanallaştırma desteklenmez; OpenShift Virtualization bu ortamda çalıştırılmaz.
- 8 saatlik çalışma sınırı ve gece zamanlaması, cluster'ı uzun süre açık tutmayı ve "ilk 24 saat" kuralına uymayı zorlaştırır.
- OpenShift Local ile aynı anda çalışmaz.
- MetalLB L2, Multus, EgressIP gibi ağ özelliklerinin bu libvirt ağında çalışması doğrulanmadı (T-139).
- `/etc/hosts` yöntemi joker adları çözmez.
- Helper rolü host'un kendisindedir; LAB-18-02..04'ün helper'ı ayrı bir makine varsayan kısımları (ör. HAProxy) bu ortamda SNO için kullanılmaz.

## Eğitmen Notu

**Ne zaman bu ortam:** LAB-18-07 köprü labı ve tek node yeterli olan M19/M45/M35 lablarında. Öğrenci başına VM gerekir ve ücretlidir; ücretsiz denemedeki öğrenci A seçeneğiyle sınırlıdır (B kotanın tamamını kullanır).

**Ders öncesi hazırlık:**

- Faz A–E'yi ders öncesinde yaptırın; ders günü yalnızca Faz F–G yapılır. Kurulum ~2 saat sürebileceği için (tahmin) LAB-18-07'yi günün başına koyun; bekleme sırasında M18 slaytlarının S5–S6 bölümleri anlatılır.
- Öğrencilerin VM'lerinin çalışma sınırını (8 saat) ders başında sıfırlamasını isteyin (durdur/başlat).
- Kendi provanızda A seçeneğinin yetip yetmediğini görün; yetmiyorsa öğrencilere B'yi ve maliyet etkisini önceden duyurun.

**Vurgulanacak noktalar:**

- SNO'da yük dengeleyici yoktur; `api`, `api-int` ve `*.apps` node'un adresine çözülür.
- Rendezvous host SNO'da node'un kendisidir.
- Aynı `agent-config.yaml` mantığı ENV-07 ve ENV-08'de beş node'a genişler.
- Köprüdeki ikinci adres fikri: dosyaları değiştirmek yerine ortamı plana uydurmak.

**Sınıfa sorular:**

- "Bu ortamda libvirt'in DNS'ini neden kapattık? ENV-07'de neden açık?"
- "SNO'yu kapatmadan `crc-host`'u durdursak ne olur?"

**Öğrencilerin sık yaptığı hatalar:**

- `crc stop` yapmadan SNO'yu başlatmak → bellek yetmez.
- `/etc/hosts` bloğunu eklemeyi unutmak → `wait-for` ve tünel adları çözemez.
- `semanage fcontext` adımını atlamak → `Permission denied`.
- Kurulumu 8 saatlik sınırın sonuna doğru başlatmak → kurulum ortasında VM durur.
- Temizlikte veri diskini silmeyi unutmak → disk ücreti sürer.

**Ders sonrası sıfırlama:** Bir sonraki ders SNO ile devam edecekse cluster'ı Faz I ile kapattırın. Modül bittiyse Faz J'yi uygulatın ve `gcloud compute disks list` çıktısını (boş) teslim aldırın.

## Doğrulama durumu

**Durum: `DOCUMENTED`.** Hiçbir adım çalıştırılmadı; çıktı blokları **örnek çıktıdır**, boyut hesabı tahmindir. Sahip ortamı kurup temizlenmiş çıktıları `evidence/ENV-04-gcp/` altına kaydettiğinde durum güncellenebilir.

Bu rehberde **doğrulanmalı** olarak işaretlenen noktalar:

1. `n2-standard-8` (6 vCPU / 24 GiB SNO) ile kurulumun ön doğrulamayı geçmesi ve tamamlanması; `n2-standard-16`'nın gerekip gerekmediği (T-139, K-I8).
2. `set-machine-type` sonrası `enableNestedVirtualization` ayarının korunması.
3. libvirt ağına aynı alt ağdan ikinci IPv4 adresinin (`192.168.100.10`) eklenmesi ve `<dns enable='no'/>` ile libvirt'in bu ağda `dnsmasq` başlatmaması.
4. RHEL 10'da libvirt köprüsünün firewalld bölgesi (`libvirt`) ve bu bölgede `dns` servisinin varsayılan olarak açık olup olmadığı.
5. `dnf install libvirt` sonrası modüler libvirt servislerinin ve soketlerinin kendiliğinden etkin olup olmadığı; ağın açılışta otomatik başlaması.
6. RHEL 10'un varsayılan `/etc/dnsmasq.conf` içeriği (`conf-dir`, `interface=lo`) ve `bind-interfaces` ile açılış sırası davranışı.
7. ~~`verify-ntp.sh --local`'ın güvenlik duvarı kontrolünün `libvirt` bölgesindeki servisi görüp görmediği.~~ Yanıtlandı (2026-12-08 helper provası, RHEL 10.3, libvirt-daemon-driver-network 12.5.0): betik arayüzün bölgesini bulur; `libvirt` bölgesinde `ntp` yokken FAIL, eklenince PASS verdi. `virbr-ocp` köprüsünün kendisiyle değil, aynı bölgeye bağlı bir test arayüzüyle denendi.
8. Virtio NIC'in RHCOS'ta `enp1s0` adıyla görünmesi; `--osinfo` değeri (`rhel9.0` / `rhel10.0`).
9. Agent ISO dosya adı ve kullanım/sertifika penceresi.
10. RHEL 10 virt-install'ın varsayılan ürün yazılımı ve `virsh undefine --nvram` davranışı.
11. Düzgün kapatma prosedürünün 5.0'daki hali ve "ilk 24 saat" kuralı.
12. `openshift-client-linux-amd64-rhel9-*` istemcisinin RHEL 10'da çalışması.

## Kaynaklar

Tam liste: `docs/references.md`. Başlıca kaynaklar (2026-12-08):

- SNO gereksinimleri ve ABI önerileri: `install-sno-requirements-for-installing-on-a-single-node.adoc`, `installation-minimum-resource-requirements.adoc`, `understanding-agent-install.adoc`, `agent-install-load-balancing-none.adoc` — <https://github.com/openshift/openshift-docs> (`enterprise-5.0`, `enterprise-4.22`)
- libvirt ağ XML biçimi (birden fazla `<ip>`, `<dns enable='no'/>`): <https://libvirt.org/formatnetwork.html>
- `virt-install` kılavuzu: <https://github.com/virt-manager/virt-manager/blob/main/man/virt-install.rst>
- Google Cloud: iç içe sanallaştırma <https://docs.cloud.google.com/compute/docs/instances/nested-virtualization/overview>; makine tipini değiştirme <https://docs.cloud.google.com/compute/docs/instances/changing-machine-type-of-stopped-instance>; disk ekleme <https://docs.cloud.google.com/compute/docs/disks/add-persistent-disk>; fiyatlar <https://cloud.google.com/compute/disks-image-pricing>, <https://cloud.google.com/products/compute/pricing/general-purpose>
- ENV-01 rehberi: `environments/ENV-01-openshift-local/gcp-vm-install.md`
- Kursun M18 dosyaları: `modules/M18-cluster-installation-bare-metal/labs/files/`, `scripts/m18/`
