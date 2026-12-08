# Fiziksel Sunucularda Çok Node'lu OpenShift Ortamı (ENV-08)

Bu rehber, OpenShift'i fiziksel sunuculara (bare metal) çok node'lu olarak kurmadan önce donanımı, ağı, Red Hat hesabını ve RHEL 10 yardımcı sunucuyu (helper) adım adım hazırlamanızı; kurulum gününü, kurulum sonrasını ve sökümü bir kontrol listesiyle yürütmenizi sağlar. Kurulumun kendisi M18 lablarında (LAB-18-08, LAB-18-09) anlatılır; bu rehber o lablara hazır bir ortam teslim eder.

| | |
|---|---|
| **Ortam** | ENV-08 — Fiziksel Bare Metal OpenShift |
| **Seviye** | Seviye 2 (M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node) |
| **Süre** | Donanım ve ağ hazırlığı 1–2 gün (sahaya göre değişir, tahmin); helper hazırlığı ~3 saat (tahmin); kurulum günü yarım gün (tahmin). Gerçek süreleri [field-notes.md](field-notes.md) dosyasına yazın |
| **Gerekli yetki** | Sunucuların BIOS/UEFI ve BMC yönetimi; ağ anahtarı (switch), yönlendirici ve güvenlik duvarında değişiklik yetkisi (veya bunu yapan ağ ekibi); helper'da `sudo`; cluster'da `kubeadmin` (cluster-admin) |
| **Öğrenci başına ortam** | Öğrenci başına uygun değildir. Eğitmen (veya kursun sahibi) tek bir fiziksel ortam kurar; öğrenciler kurulumu izler, kurulum sonrası lablarda namespace + kota ile çalışır. Donanımı olmayanlar için prova yolu: [ENV-07 (tek host)](../ENV-07-three-node-compact/single-host-libvirt.md) |
| **Maliyet sınıfı** | **XL** — donanım, elektrik, soğutma, ağ ekipmanı, abonelik. Bu rehberde fiyat yazılmaz |
| **Destek etiketi** | **Desteklenen** yapılandırma: fiziksel sunucular + resmî kurulum yöntemi (Agent-based Installer, Assisted Installer veya UPI). Geçerli bir OpenShift aboneliği veya deneme (trial) gerekir |
| **Hedef sürümler** | OpenShift **5.0.3** ve **4.22.24** (`versions.yaml`, 2026-12-08). Aynı donanıma aynı anda yalnızca bir cluster kurulur |
| **Doğrulama durumu** | `DOCUMENTED` — bu rehber hiçbir donanımda çalıştırılmadı |

> **Not — Bu rehber bir kontrol listesidir:** Rehberdeki değerler (IP adresleri, adlar, MAC adresleri) kursun ortak örnek planından gelir: `modules/M18-cluster-installation-bare-metal/labs/files/common/cluster.env.example`. Kendi sahanızın değerlerini [Sahibin dolduracağı bilgiler](#sahibin-dolduracağı-bilgiler) tablosuna ve kendi `cluster.env` dosyanıza yazarsınız. Gerçek IP, alan adı, MAC ve seri numaraları repoya **commit edilmez**.

> **Uyarı — Yıkıcı işlemler:** Agent ISO'su ile açılan her sunucu, seçilen diske RHCOS yazar ve o diskteki **her şeyi siler**. Yanlış sunucuyu veya yanlış diski seçmek veri kaybıdır. Kurulum gününden önce [Faz A.3](#a3-diskler-ve-kök-disk-seçimi) ve [Faz F](#faz-f--kurulum-günü) kontrol listelerini eksiksiz tamamlayın.

## İçindekiler

- [Bu rehberde geçen terimler](#bu-rehberde-geçen-terimler)
- [Mimari](#mimari)
- [Topoloji ve ağ varyantı seçimi](#topoloji-ve-ağ-varyantı-seçimi)
- [Ön koşullar](#ön-koşullar)
- [Sahibin dolduracağı bilgiler](#sahibin-dolduracağı-bilgiler)
- [Faz A — Donanım kontrol listesi](#faz-a--donanım-kontrol-listesi)
- [Faz B — Ağ planı çalışma sayfası](#faz-b--ağ-planı-çalışma-sayfası)
- [Faz C — Red Hat hesabı, abonelikler ve pull secret](#faz-c--red-hat-hesabı-abonelikler-ve-pull-secret)
- [Faz D — Helper (bastion) sunucusunu hazırlama](#faz-d--helper-bastion-sunucusunu-hazırlama)
- [Faz E — Kurulum öncesi doğrulama](#faz-e--kurulum-öncesi-doğrulama)
- [Faz F — Kurulum günü](#faz-f--kurulum-günü)
- [Faz G — Kurulum sonrası kontrol listesi](#faz-g--kurulum-sonrası-kontrol-listesi)
- [Faz H — Sıfırlama ve söküm](#faz-h--sıfırlama-ve-söküm)
- [Faz I — Sorun giderme ipuçları](#faz-i--sorun-giderme-ipuçları)
- [Bilinen sınırlamalar](#bilinen-sınırlamalar)
- [Yazdırılabilir kontrol listesi](#yazdırılabilir-kontrol-listesi)
- [Bu ortamda hangi lablar çalışır](#bu-ortamda-hangi-lablar-çalışır)
- [Eğitmen Notu](#eğitmen-notu)
- [Doğrulama durumu](#doğrulama-durumu)
- [Kaynaklar](#kaynaklar)

## Bu rehberde geçen terimler

| Terim | Açıklama |
|---|---|
| Fiziksel sunucu (bare metal) | Üzerinde hipervizör olmadan doğrudan işletim sistemi çalışan sunucu. OpenShift node'u doğrudan donanımda RHCOS ile açılır |
| Yardımcı sunucu (helper / bastion) | Cluster dışındaki RHEL 10 makinesi. DNS, NTP, HTTP dosya sunumu ve yük dengeleyici (HAProxy) burada çalışır; `openshift-install` ve `oc` buradan kullanılır |
| Control plane node | API sunucusu, etcd ve denetleyicileri çalıştıran node. Bu kursta 3 adet (`master0..2`) |
| Worker (compute) node | Uygulama iş yüklerini çalıştıran node. HA topolojide 2 adet (`worker0..1`) |
| Compact cluster | Yalnızca 3 control plane node'undan oluşan, iş yüklerini de bu node'larda çalıştıran cluster (worker yok) |
| Agent-based Installer (ABI) | `openshift-install agent create image` ile tek bir önyüklenebilir ISO üreten kurulum yöntemi. Ayrı bootstrap makinesi gerekmez |
| Buluşma node'u (rendezvous host) | ABI'de kurulumu yöneten geçici Assisted Service'i çalıştıran control plane node'u (`master0`, `192.168.100.11`). Diğer node'lar ona TCP 8090 üzerinden bağlanır; en son kendisi yeniden başlayıp cluster'a katılır |
| Sanal IP (virtual IP, VIP) | Bir makineye değil, cluster'a ait IP adresi. `platform: baremetal` varyantında API ve Ingress için cluster içinde keepalived ile taşınır |
| Kullanıcı yönetimli yük dengeleyici (user-managed load balancer) | API ve Ingress trafiğini node'lara dağıtan, sizin kurduğunuz dış yük dengeleyici. Bu kursun ana varyantında helper üzerindeki HAProxy |
| Makine ağı (machine network) | Node'ların IP adreslerinin bulunduğu ağ. Örnek plan: `192.168.100.0/24` |
| BMC (Baseboard Management Controller) | Sunucunun işletim sisteminden bağımsız yönetim kartı (Dell iDRAC, HPE iLO vb.). Uzaktan güç, konsol ve sanal medya (virtual media) sağlar. Redfish ve IPMI bu kartın konuştuğu protokollerdir |
| Kök disk ipucu (root device hint) | `agent-config.yaml` içinde RHCOS'un hangi diske kurulacağını belirten alan (`rootDeviceHints`) |
| NMState | Node ağ yapılandırmasını YAML ile tanımlayan araç. `agent-config.yaml` içindeki `networkConfig` alanı NMState biçimindedir; ISO üreten makinede `nmstatectl` gerekir |
| Pull secret | Red Hat imaj depolarından OpenShift imajlarını indirmek için gereken, hesabınıza özel kimlik dosyası. Paroladır |
| Ters DNS kaydı (PTR) | IP adresinden ada çözümleme kaydı. RHCOS node adını ve sertifika imzalama isteklerindeki (CSR) adları bundan alabilir |

Terimlerin kurs genelindeki karşılıkları için `docs/glossary.md` dosyasına bakın.

## Mimari

```mermaid
flowchart TB
  ADM["Sizin bilgisayarınız<br/>tarayıcı + oc + ssh"]
  INET["İnternet<br/>quay.io, registry.redhat.io,<br/>console.redhat.com"]
  RTR["Yönlendirici / güvenlik duvarı<br/>ağ geçidi 192.168.100.1"]
  subgraph MN["Makine ağı 192.168.100.0/24 — tek L2 segment (anahtar)"]
    HLP["helper 192.168.100.10 — RHEL 10<br/>DNS :53 · NTP :123 · httpd :8080<br/>HAProxy :6443 :22623 :80 :443"]
    M0["master0 192.168.100.11<br/>rendezvous host"]
    M1["master1 192.168.100.12"]
    M2["master2 192.168.100.13"]
    W0["worker0 192.168.100.21"]
    W1["worker1 192.168.100.22"]
  end
  BMC["BMC ağı (isteğe bağlı)<br/>güç, konsol, sanal medya"]
  ADM --> RTR
  RTR --- MN
  RTR --> INET
  HLP -- "api / api-int :6443<br/>MCS :22623" --> M0 & M1 & M2
  HLP -- "*.apps :80 :443" --> W0 & W1
  M1 & M2 & W0 & W1 -- "kurulum sırasında<br/>TCP 8090" --> M0
  ADM -. "yönetim" .-> BMC
```

Kısaca:

- Tüm node'lar ve helper **aynı L2 segmentinde** (aynı anahtar/VLAN) durur. VIP varyantında (V1) bu zorunludur; HAProxy varyantında (V2) da en sade ve en kolay sorun giderilen tasarımdır.
- `api`, `api-int` ve `*.apps` adları ana varyantta (V2) helper'ın adresine (`192.168.100.10`) çözülür; HAProxy trafiği node'lara dağıtır.
- Kurulum sırasında her node, rendezvous host'a (`master0`) TCP 8090'dan ulaşmak zorundadır.
- Node'lar internete (Red Hat imaj depolarına) çıkabilmelidir. İnternet yoksa kurulum bağlantısız (disconnected) yapılır; bu, LAB-18-15'in konusudur ve ayrı bir mirror registry ister.
- Ayrıntılı diyagramlar (D10–D15): `modules/M18-cluster-installation-bare-metal/architecture.md` (M18 yazıldığında).

## Topoloji ve ağ varyantı seçimi

| Seçim | Seçenek | Ne zaman | Dosyalar |
|---|---|---|---|
| Topoloji | **HA: 3 control plane + 2 worker** (ana yol) | 5 sunucunuz varsa | `lab-18-08/install-config.ha.yaml`, `agent-config.ha.yaml` |
| Topoloji | Compact: 3 control plane, worker yok | 3 sunucunuz varsa | `lab-18-09/install-config.compact.yaml`, `agent-config.compact.yaml` |
| Ağ varyantı | **V2 — HAProxy (helper), `platform: none`** (ana yol) | Varsayılan. Helper'ı gerçekten kullanır, UPI ile aynı mantık | `install-config.ha.yaml` |
| Ağ varyantı | V1 — VIP, `platform: baremetal` | Helper'da yük dengeleyici istemiyorsanız; iki boş IP ve aynı L2 şart | `install-config.ha-vip.yaml` |

> **Not:** Tek worker'lı topoloji desteklenmez: worker sayısı ya 0 (compact) ya da en az 2 olmalıdır (resmî doküman, UPI bare metal bölümü; research-install-track §6).

Yol haritası: Bu rehberde **ABI** ana yoldur. Aynı donanımla Assisted Installer (LAB-18-10, Hybrid Cloud Console üzerinden) ve UPI (LAB-18-14, plan düzeyi) da denenebilir; her ikisi de bu rehberdeki donanım, ağ ve helper hazırlığını kullanır.

## Ön koşullar

- [ ] **Sunucular:** HA için 5, compact için 3 fiziksel x86_64 sunucu; asgari kaynaklar [Faz A](#faz-a--donanım-kontrol-listesi)'da. Ayrıca helper için 1 makine (fiziksel veya sahadaki bir hipervizörde VM).
- [ ] **Ağ:** Tüm makineleri aynı L2 segmentine bağlayan bir anahtar, internete çıkan bir yönlendirici ve bu cihazlarda değişiklik yetkisi.
- [ ] **Red Hat hesabı** (ücretsiz) ve helper için RHEL aboneliği (ör. ücretsiz Developer Subscription for Individuals) — [Faz C](#faz-c--red-hat-hesabı-abonelikler-ve-pull-secret).
- [ ] **OpenShift aboneliği veya 60 günlük deneme** — [Faz C.3](#c3-openshift-aboneliği-veya-deneme).
- [ ] **Bilgi:** M01 (systemd, firewalld, SELinux), M02 (DNS, port, `dig`, `curl`, `ss`), M16 (kurulum mimarisi). M18'in helper labları (LAB-18-02..04) bu rehberde **atıfla** kullanılır; o labları daha önce OpenShift Local host'unda veya [ENV-07 (tek host)](../ENV-07-three-node-compact/single-host-libvirt.md) ortamında prova etmeniz önerilir.
- [ ] **Zaman:** Kurulum günü kesintisiz yarım gün; o gün sunuculara fiziksel veya BMC erişimi.

> **Uyarı — Gizli bilgiler:** Pull secret, `kubeadmin` parolası, `auth/kubeconfig`, agent ISO'su (içinde pull secret gömülüdür), BMC parolaları ve SSH özel anahtarları hiçbir repoya, ekran görüntüsüne, sohbet kanalına veya `evidence/` dosyasına girmez. Kanıt kaydederken gerçek IP, alan adı, MAC, seri numarası ve cluster kimliğini maskeleyin.

## Sahibin dolduracağı bilgiler

Bu tabloyu yazdırıp doldurun veya kendi (repoya girmeyen) notlarınıza kopyalayın. Sağ sütundaki örnekler kursun örnek planıdır.

| # | Bilgi | Sizin değeriniz | Örnek plan |
|---|---|---|---|
| 1 | Topoloji (HA / compact) | | HA: 3 + 2 |
| 2 | Ağ varyantı (V2 HAProxy / V1 VIP) | | V2 |
| 3 | OpenShift sürümü | | 5.0.3 (veya 4.22.24) |
| 4 | Cluster adı | | `ocp` |
| 5 | Temel alan adı (base domain) | | `lab.example.com` |
| 6 | Makine ağı CIDR | | `192.168.100.0/24` |
| 7 | Ağ geçidi | | `192.168.100.1` |
| 8 | Sahadaki üst DNS çözücü (helper'ın yönlendireceği) | | `192.168.100.1` |
| 9 | Sahadaki üst NTP kaynağı | | `2.rhel.pool.ntp.org` |
| 10 | Helper adı / IP | | `helper` / `192.168.100.10` |
| 11 | API ve Ingress IP'si (V2: helper; V1: iki VIP) | | V2: `192.168.100.10`; V1: `192.168.100.5` / `192.168.100.7` |
| 12 | Node adları / IP'leri | | `master0..2` = `.11–.13`; `worker0..1` = `.21–.22` |
| 13 | Rendezvous IP | | `192.168.100.11` |
| 14 | Her node'un kurulum NIC'inin MAC adresi | | [Faz A.6](#a6-ağ-kartları-ve-mac-envanteri) |
| 15 | Her node'un RHCOS NIC adı (`enp…`, `eno…`) | | [Faz A.6](#a6-ağ-kartları-ve-mac-envanteri) |
| 16 | Her node'un kök diski (kalıcı yol veya seri no) | | [Faz A.3](#a3-diskler-ve-kök-disk-seçimi) |
| 17 | BMC adresleri ve erişim yöntemi (varsa) | | [Faz A.7](#a7-bmc-uzaktan-yönetim-kartı) |
| 18 | İnternet çıkışı: doğrudan / HTTP proxy / yok (bağlantısız) | | doğrudan |
| 19 | ISO'yu sunuculara ulaştırma yolu (USB / BMC sanal medya) | | BMC sanal medya |
| 20 | Abonelik: deneme başlangıç ve bitiş tarihi | | [Faz C.3](#c3-openshift-aboneliği-veya-deneme) |
| 21 | Pull secret'ın helper'daki yolu | | `~/pull-secret.txt` (mod 600) |
| 22 | Install dizini (repo dışında) | | `~/ocp-install/ocp` |

---

## Faz A — Donanım kontrol listesi

**Ne ve neden:** Kurulum, asgari kaynakları karşılamayan bir node'da ya hiç başlamaz (ABI ön doğrulamaları node'u reddeder) ya da başlar ama etcd yavaşlığı, bellek baskısı gibi sorunlarla ileride bozulur. Bu faz sunucuları tek tek envanterler.

### A.1 Asgari kaynaklar (resmî)

Kaynak: OpenShift dokümanı "Minimum resource requirements" (`installation-minimum-resource-requirements.adoc`, 4.22 ve 5.0 dallarında aynı; research-install-track §2, 2026-12-08).

| Rol | CPU | RAM | Depolama | IOPS |
|---|---|---|---|---|
| Control plane | 4 | 16 GB | 100 GB | 300 |
| Compute (worker) | 2 | 8 GB | 100 GB | 300 |
| Bootstrap (yalnızca UPI; ABI'de yok) | 4 | 16 GB | 100 GB | 300 |

Agent-based Installer dokümanının **önerdiği** değerler (asgari değil, önerilen): SNO, compact ve HA için node başına **8 vCPU / 16 GB / 120 GB**.

**CPU nasıl sayılır:** Dokümandaki CPU sayısı vCPU'dur. Eşzamanlı çoklu iş parçacığı (SMT, Intel'de Hyper-Threading) **kapalıyken** 1 vCPU = 1 fiziksel çekirdek. SMT açıkken hesap: `(çekirdek başına iş parçacığı × çekirdek) × soket = vCPU`. Örnek: SMT açık, 2 soket × 8 çekirdek × 2 iş parçacığı = 32 vCPU.

**etcd disk gereği:** etcd, diske yazmanın (fsync) 99. yüzdelik dilimde **10 ms**'nin altında kalmasını ister. Bu yüzden control plane disklerinde SSD veya NVMe kullanın; dönen disk (HDD) kullanmayın.

### A.2 Toplam kaynak hesabı

Hesap, [A.1](#a1-asgari-kaynaklar-resmî)'deki sayıların node sayısıyla çarpımıdır. Helper satırı resmî bir asgari değildir, bu kursun **tahminidir**.

| Topoloji | Hesap (asgari) | Toplam (asgari) | Toplam (ABI önerisiyle, 8/16/120) |
|---|---|---|---|
| HA 3 + 2 | CP: 3 × (4 vCPU, 16 GB, 100 GB) + worker: 2 × (2 vCPU, 8 GB, 100 GB) | **16 vCPU, 64 GB RAM, 500 GB disk** | 5 × (8, 16, 120) = **40 vCPU, 80 GB, 600 GB** |
| Compact 3 | 3 × (4 vCPU, 16 GB, 100 GB) | **12 vCPU, 48 GB RAM, 300 GB disk** | 3 × (8, 16, 120) = **24 vCPU, 48 GB, 360 GB** |
| Helper (tahmin) | DNS + NTP + httpd + HAProxy + `openshift-install` | 2 vCPU, 4 GB, 50 GB (ISO ve kurulum dizinleri için yer) | aynı |

> **İpucu:** Compact cluster'da uygulamalar da control plane node'larında çalışır. Asgari değerler yalnızca cluster'ın kendisi içindir; ileride OpenShift Virtualization (M22+) veya izleme yükü ekleyecekseniz node başına bellek ve diski artırın. Sanallaştırma labları için ek gereksinimler o modüllerde doğrulanacaktır.

### A.3 Diskler ve kök disk seçimi

Her node'da RHCOS'un kurulacağı **kök disk** ve varsa ek diskler (ileride yerel depolama, LVMS/ODF için) envanterlenir.

- [ ] Kök disk ≥ 120 GB (ABI önerisi), SSD/NVMe.
- [ ] RAID denetleyicisi varsa: kök disk için tek bir mantıksal birim (ör. RAID 1) oluşturulmuş; işletim sistemine hangi aygıt adıyla göründüğü not edilmiş.
- [ ] Ek diskler boş olmalı veya üzerlerindeki veri gözden çıkarılmış olmalı.
- [ ] Her node için **kalıcı disk tanımı** kaydedildi.

Neden kalıcı tanım: `/dev/sda` gibi adlar açılıştan açılışa veya USB bellek takılınca değişebilir. Örnek dosyalarda `rootDeviceHints.deviceName: /dev/vda` yazar; bu sanal makine (virtio) içindir. Fiziksel sunucuda `/dev/disk/by-path/...` gibi kalıcı bir yol kullanın (agent-config örneklerindeki yorum). `rootDeviceHints` altında seri numarası veya WWN gibi başka eşleştirme alanları da vardır; alan listesi hedef sürüm için **doğrulanmalı**.

Kalıcı yolu öğrenmenin bir yolu, sunucuyu herhangi bir Linux canlı ortamıyla (ör. RHEL 10 kurulum ISO'sunun kurtarma kipi) açıp şunu çalıştırmaktır:

```bash
lsblk -d -o NAME,SIZE,ROTA,TYPE,MODEL,SERIAL,WWN
ls -l /dev/disk/by-path/
```

- `lsblk -d`: Yalnızca diskleri (bölümleri değil) listeler. `ROTA` sütunu `1` ise dönen disktir (HDD), `0` ise SSD/NVMe.
- `-o ...`: Gösterilecek sütunlar: ad, boyut, dönen disk mi, tür, model, seri numarası, WWN.
- `/dev/disk/by-path/`: Diskin bağlı olduğu denetleyici yolunu veren kalıcı adlar.

**Örnek çıktı:**

```text
NAME      SIZE ROTA TYPE MODEL              SERIAL          WWN
sda     447.1G    0 disk EXAMPLE_SSD_480    S000EXAMPLE01   0x5000000000000001
nvme0n1 931.5G    0 disk EXAMPLE NVMe 1TB   EXAMPLE0000002  eui.0000000000000002
```

> **Uyarı:** Bu tabloyu her sunucu için ayrı kaydedin ve sunucunun üzerine etiket yapıştırın (`master0` vb.). Kurulum günü ISO'yu yanlış sunucuya takmak, `agent-config.yaml`'daki MAC eşleşmesi tutmadığı için kurulumu durdurur; daha kötüsü, kök disk ipucu yanlışsa veri diski silinir.

### A.4 CPU mimari düzeyi

RHCOS belirli bir x86-64 mikro mimari düzeyi ister. Kaynaklar burada çelişkilidir: 5.0 dokümanı RHCOS 10.2 için **x86-64-v2** derken aynı daldaki başka bir modül RHEL 10 için **x86-64-v3** der (research-install-track, "Doğrulanamayanlar"). Bu çözülene kadar sunucularınızın **x86-64-v3**'ü desteklediğinden emin olun; bu, iki ihtimali de karşılar.

Kontrol (sunucuda çalışan herhangi bir RHEL 9/10 canlı ortamında veya helper'da):

```bash
/lib64/ld-linux-x86-64.so.2 --help | grep -E 'x86-64-v[234]'
```

- Sistem kütüphane yükleyicisi, işlemcinin desteklediği düzeyleri listeler. `x86-64-v3 (supported, ...)` satırı görünmelidir.

**Örnek çıktı:**

```text
  x86-64-v4
  x86-64-v3 (supported, searched)
  x86-64-v2 (supported, searched)
```

### A.5 BIOS/UEFI ayarları

- [ ] Ürün yazılımı (firmware) güncel; sürümler not edildi.
- [ ] Önyükleme kipi (UEFI / eski BIOS) her sunucuda aynı. UEFI tercih edilir; hedef sürümde eski BIOS kipinin durumu **doğrulanmalı**. Secure Boot ile kurulum desteği **doğrulanmalı**.
- [ ] Önyükleme sırası: önce kök disk, sonra sanal medya/USB. Kurulum ISO'dan açılır, RHCOS diske yazılır, sunucu yeniden başlayınca **diskten** açılmalıdır; aksi halde aynı ISO tekrar açılır.
- [ ] Sanallaştırma uzantıları (Intel VT-x / AMD-V) ve IOMMU (VT-d) açık. OpenShift kurulumu için gerekmez; ileride OpenShift Virtualization (Seviye 3) bu sunucularda çalışacaksa gerekir.
- [ ] Donanım saati (RTC) yaklaşık doğru. Saat NTP ile düzeltilir, ama çok yanlış bir başlangıç saati sertifika doğrulamasını bozabilir.

### A.6 Ağ kartları ve MAC envanteri

- [ ] Her node'da makine ağına bağlı en az bir ağ kartı (NIC); kablo anahtarda doğru porta/VLAN'a takılı.
- [ ] Bu NIC'in **MAC adresi** kaydedildi (BMC envanterinden, kart etiketinden veya canlı ortamda `ip -br link` ile).
- [ ] RHCOS'un bu karta vereceği ad (`eno1`, `ens1f0`, `enp1s0` …) kaydedildi. Canlı bir RHEL 9/10 ortamında `ip -br link` aynı adlandırma kurallarını kullanır; RHCOS'taki adla birebir aynı olduğu **doğrulanmalı**.
- [ ] Birden fazla NIC varsa: hangisinin kurulum ağı olduğu belli; diğerlerinin kablosuz kalması veya ayrı ağda olması planlandı. Bağlama (bond) veya VLAN kullanılacaksa `agent-config.yaml`'daki `networkConfig` buna göre yazılmalıdır (M18 lablarında temel örnek tek NIC'tir).
- [ ] Bağlantı hızı not edildi. Bu kurs için resmî bir asgari hız doğrulanmadı; 1 GbE lab için yeterli olmalıdır, depolama ve sanallaştırma trafiği için 10 GbE tercih edilir (öneri).

```bash
ip -br link
```

- `ip -br link`: Ağ arayüzlerini kısa biçimde (`-br`), ad, durum ve MAC adresiyle listeler.

**Örnek çıktı:**

```text
lo               UNKNOWN        00:00:00:00:00:00 <LOOPBACK,UP,LOWER_UP>
eno1             UP             3c:ec:ef:00:00:11 <BROADCAST,MULTICAST,UP,LOWER_UP>
eno2             DOWN           3c:ec:ef:00:00:12 <NO-CARRIER,BROADCAST,MULTICAST,UP>
```

> **Not:** `agent-config.yaml` örneklerindeki MAC'ler (`52:54:00:00:64:11` …) libvirt sanal makineleri içindir. Fiziksel sunucuda bu değerleri kendi MAC'lerinizle değiştirin; ISO, sunucuyu ancak MAC eşleşirse doğru `hosts[]` kaydıyla (ad, rol, statik IP) eşleştirir.

### A.7 BMC (uzaktan yönetim kartı)

BMC zorunlu mu? Yönteme bağlı:

| Yöntem | BMC | Not |
|---|---|---|
| **Agent-based Installer, `platform: none` (V2, ana yol)** | Gerekmez | ISO'yu USB veya BMC sanal medyasıyla takarsınız; BMC yalnızca kolaylıktır |
| Agent-based Installer, `platform: baremetal` (V1, VIP) | İsteğe bağlı olduğu varsayılıyor — **doğrulanmalı** | `install-config.ha-vip.yaml` BMC bilgisi içermez |
| Assisted Installer (LAB-18-10) | Gerekmez | Keşif (discovery) ISO'su elle takılır |
| UPI bare metal (LAB-18-14) | Gerekmez | Canlı ISO + `coreos-installer` |
| Installer tarafından sağlanan altyapı (IPI) bare metal | Gerekir (installer sunucuları BMC üzerinden açar) — **doğrulanmalı** | Bu kursun ana yolu değildir |

BMC varsa:

- [ ] BMC ağı ayrı bir yönetim ağında; adresleri ve kimlik bilgileri bir parola yöneticisinde (repoda değil).
- [ ] Uzak konsol (HTML5/KVM) açılıyor; kurulumu ekrandan izleyebiliyorsunuz.
- [ ] Sanal medya (virtual media) ile bir HTTP adresinden ISO takılabiliyor. BMC'nin helper'daki httpd'ye (`8080`) ulaşabildiği doğrulandı (yönetim ağı ile makine ağı arasında yönlendirme).

### Doğrulama (Faz A)

| Kontrol | Beklenen |
|---|---|
| Sunucu sayısı | HA: 5, compact: 3 (+ helper) |
| Her node: vCPU, RAM, kök disk | [A.1](#a1-asgari-kaynaklar-resmî) asgarisinin üstünde; kök disk SSD/NVMe |
| Her node: x86-64-v3 | `supported` |
| Her node: MAC + NIC adı + kalıcı kök disk yolu | Tabloya yazıldı, sunucu etiketlendi |
| Önyükleme sırası | Disk önce, ISO sonra |

---

## Faz B — Ağ planı çalışma sayfası

**Ne ve neden:** Bare metal kurulumda DNS, yük dengeleme ve zaman servisini installer kurmaz; siz kurarsınız. Kurulum hatalarının büyük kısmı bu üç servisten gelir. Bu faz, planı kâğıda döker; LAB-18-01'in çalışma sayfası ile aynı bilgiyi toplar.

### B.1 Ağ blokları

| Blok | Örnek | Kural |
|---|---|---|
| Makine ağı (`machineNetwork`) | `192.168.100.0/24` | Tüm node IP'leri ve (V1'de) iki VIP bu blokta |
| Pod ağı (`clusterNetwork`) | `10.128.0.0/14`, `hostPrefix: 23` | Sahadaki hiçbir ağla çakışmamalı |
| Service ağı (`serviceNetwork`) | `172.30.0.0/16` | Sahadaki hiçbir ağla çakışmamalı |
| Podman varsayılan ağı | `10.88.0.0/16` | Makine ağı bununla **çakışmamalı** (ABI kurulumu sırasında kullanılır; resmî doküman) |

- [ ] Sahadaki mevcut ağlarla (ofis ağı, VPN, depolama ağı) çakışma yok.

### B.2 Adres tablosu

Örnek plan (`cluster.env.example`). Kendi değerlerinizi [Sahibin dolduracağı bilgiler](#sahibin-dolduracağı-bilgiler) tablosuna yazın.

| Ad (FQDN) | IP | Rol |
|---|---|---|
| `helper.lab.example.com` | `192.168.100.10` | Helper: DNS, NTP, httpd, HAProxy (V2) |
| `master0.ocp.lab.example.com` | `192.168.100.11` | Control plane, **rendezvous host** |
| `master1.ocp.lab.example.com` | `192.168.100.12` | Control plane |
| `master2.ocp.lab.example.com` | `192.168.100.13` | Control plane |
| `worker0.ocp.lab.example.com` | `192.168.100.21` | Worker (compact'ta yok) |
| `worker1.ocp.lab.example.com` | `192.168.100.22` | Worker (compact'ta yok) |
| `bootstrap.ocp.lab.example.com` | `192.168.100.19` | Yalnızca UPI (LAB-18-14), geçici |
| (V1) API VIP | `192.168.100.5` | Yalnızca VIP varyantı |
| (V1) Ingress VIP | `192.168.100.7` | Yalnızca VIP varyantı |

- [ ] Bu adreslerin hiçbiri sahada başka bir cihazda kullanılmıyor; DHCP havuzunun **dışında**.

### B.3 V1 (VIP) ile V2 (HAProxy) arasındaki fark

| | V2 — HAProxy (ana yol) | V1 — VIP |
|---|---|---|
| `install-config.yaml` | `platform: none: {}` | `platform: baremetal` + `apiVIPs`, `ingressVIPs` |
| `api` / `api-int` çözülür | Helper (`192.168.100.10`) | API VIP (`192.168.100.5`) |
| `*.apps` çözülür | Helper (`192.168.100.10`) | Ingress VIP (`192.168.100.7`) |
| Yük dengeleme | Helper'daki HAProxy (LAB-18-04) | Cluster içinde keepalived/HAProxy; helper HAProxy'si **çalıştırılmaz** |
| Ağ şartı | Node'lar helper'a ulaşabilmeli | VIP'ler makine ağında, node'larla **aynı L2**'de, boş adres |
| Tek arıza noktası | Helper (lab için kabul edilir; üretimde yedekli LB) | Yok (VIP node'lar arasında taşınır) |

`apiVIP`/`ingressVIP` (tekil) alanları kullanımdan kaldırılmıştır (deprecated); çoğul `apiVIPs`/`ingressVIPs` kullanın.

### B.4 DNS kayıtları

Zorunlu kayıtlar (resmî doküman, kullanıcı tarafından sağlanan DNS gereksinimleri; research-install-track §3). Örnek zone dosyaları: `labs/files/lab-18-02/forward.zone`, `reverse.zone` (BIND) veya `dnsmasq-dns.conf`.

| Kayıt | Tür | Hedef (V2) | Kim kullanır |
|---|---|---|---|
| `api.ocp.lab.example.com` | A + PTR | `192.168.100.10` | Dış istemciler ve node'lar |
| `api-int.ocp.lab.example.com` | A + PTR | `192.168.100.10` | Yalnızca node'lar |
| `*.apps.ocp.lab.example.com` | A (wildcard) | `192.168.100.10` | Uygulama Route'ları, Web Console, OAuth |
| `master0..2.ocp.lab.example.com` | A + PTR | `.11–.13` | Node adı, CSR |
| `worker0..1.ocp.lab.example.com` | A + PTR | `.21–.22` | Node adı, CSR |

- [ ] etcd için SRV kaydı **gerekmez** (OpenShift 4.4'ten beri).
- [ ] Helper DNS'i, iç adlar dışındaki her şeyi (ör. `quay.io`) sahadaki üst çözücüye yönlendiriyor (özyineleme açık, yalnızca makine ağına).
- [ ] Sahada zaten kurumsal bir DNS varsa: kayıtları oraya mı ekleyeceğiniz, yoksa `lab.example.com` alt alanını helper'a mı devredeceğiniz kararlaştırıldı.

### B.5 Zaman (NTP)

- [ ] Helper, sahadaki veya internetteki bir NTP kaynağıyla eşzamanlı (`chronyc tracking`).
- [ ] Helper, makine ağına NTP sunuyor (`labs/files/lab-18-03/chrony.conf`: `allow 192.168.100.0/24`).
- [ ] `agent-config.yaml` içinde `additionalNTPSources: [192.168.100.10]`.

Neden: Saat farkı (clock skew) sertifika doğrulamasını ve etcd'yi bozar. `verify-ntp.sh` 1 saniyenin üstünü uyarı, 5 saniyenin üstünü hata sayar (lab eşikleri; ürün sınırı değildir).

### B.6 İnternet erişimi

- [ ] Node'lar ve helper internete çıkabiliyor (doğrudan veya HTTP proxy ile).
- [ ] Güvenlik duvarı izin listesi gerekiyorsa en az şunlar açık: `quay.io` ve alt alanları, `registry.redhat.io`, `api.openshift.com`, `console.redhat.com`, `mirror.openshift.com`. Tam liste resmî dokümandaki "Configuring your firewall" sayfasından alınmalıdır (**doğrulanmalı**).
- [ ] Proxy varsa `install-config.yaml`'a `proxy` bölümü eklenecek (bu kursun örnek dosyaları proxy içermez).
- [ ] İnternet yoksa: bağlantısız kurulum (mirror registry, `oc-mirror`) — LAB-18-15 ve ENV-12; bu rehberin kapsamı dışındadır.

### B.7 Port matrisi

**Helper'a gelen trafik** (V2; kaynak: `labs/files/lab-18-03/firewalld-services.txt`):

| Port | Protokol | Servis | Kimden |
|---|---|---|---|
| 53 | UDP + TCP | DNS (`named` veya `dnsmasq`) | Node'lar, sizin bilgisayarınız |
| 123 | UDP | NTP (`chronyd`) | Node'lar |
| 8080 | TCP | httpd (ISO, Ignition, PXE dosyaları) | Node'lar, BMC'ler |
| 6443 | TCP | HAProxy → Kubernetes API | Node'lar, sizin bilgisayarınız |
| 22623 | TCP | HAProxy → Machine Config Server | **Yalnızca** node'lar |
| 80, 443 | TCP | HAProxy → Ingress | Uygulama kullanıcıları, sizin bilgisayarınız |

**Kurulum sırasında node'lar arası:**

| Port | Protokol | Yön | Not |
|---|---|---|---|
| **8090** | TCP | Tüm node'lar → rendezvous host (`192.168.100.11`) | Assisted Service API'si; ABI'de zorunlu. Helper'dan geçmez, helper'da açılmaz |

**Node'lar arası genel trafik:** Resmî dokümandaki "ağ bağlantı gereksinimleri" tablosu; etcd (2379–2380), kubelet ve diğer cluster servisleri (10250–10259, 9000–9999), overlay ağ (Geneve UDP 6081), NodePort (30000–32767) gibi portları içerir. Port listesi bu rehber için resmî kaynaktan satır satır **doğrulanmadı**. En sade lab tasarımı: makine ağı içinde node'lar arasında **filtre yok** (aynı anahtar, arada güvenlik duvarı yok).

### B.8 Planı `cluster.env` dosyasına yazın

Helper'da (Faz D.4'te repoyu kopyaladıktan sonra):

```bash
cd ~/openshift/modules/M18-cluster-installation-bare-metal/labs/files/common
cp cluster.env.example cluster.env
vi cluster.env
```

- `cluster.env`, `.gitignore` tarafından engellenir; gerçek IP planınız repoya girmez.
- Dosya `KEY=VALUE` biçimindedir; betikler onu **çalıştırmaz**, yalnızca okur. Gizli bilgi yazmayın.
- V1 (VIP) kullanacaksanız `API_IP`, `API_INT_IP`, `APPS_IP` satırlarını dosyadaki yorumda gösterildiği gibi VIP'lerle değiştirin.

### Doğrulama (Faz B)

| Kontrol | Beklenen |
|---|---|
| Ağ blokları çakışıyor mu? | Hayır (10.88.0.0/16 dahil) |
| Tüm IP'ler boş ve DHCP havuzu dışında mı? | Evet; Faz E'de `--check-free-ips` ile ölçülecek |
| DNS kayıt listesi | `api`, `api-int`, `*.apps`, her node A + PTR |
| `cluster.env` | Doldurulmuş, repoda izlenmiyor (`git status` göstermiyor) |

---

## Faz C — Red Hat hesabı, abonelikler ve pull secret

### C.1 Red Hat hesabı

1. <https://console.redhat.com> adresinde ücretsiz bir Red Hat hesabı oluşturun (zaten varsa atlayın).
2. Çok faktörlü kimlik doğrulamayı açın (hesap ayarları; menü yolu doğrulanmalı).

### C.2 Helper için RHEL aboneliği

Helper RHEL 10'dur ve paket depolarına erişmek için kayıtlı olmalıdır. Kişisel öğrenme için ücretsiz **Red Hat Developer Subscription for Individuals**: bireyler için, 1 yıl (yenilenebilir), en fazla 16 sistem, destek yok (self-support) (`versions.yaml`, 2026-12-07). Kayıt Faz D.2'de yapılır.

> **Not:** Resmî doküman, yük dengeleyici bir RHEL sunucusunda çalışıyorsa o sunucu için RHEL aboneliğinin ayrıca gerektiğini belirtir (research-install-track §3). Kurumsal bir ortamda helper'ın aboneliğini kurumun aboneliğinden sağlayın; Developer Subscription'ın eğitim amaçlı kurumsal kullanımı açık bir konudur (K-09).

### C.3 OpenShift aboneliği veya deneme

Kendi yönettiğiniz (self-managed) OpenShift için Red Hat'in deneme programı: **60 gün**, destek yok (self-supported), yeniden etkinleştirme için **90 gün** bekleme (<https://www.redhat.com/en/products/trials>, `versions.yaml`, 2026-12-07).

Aşağıdakiler **doğrulanmalı** (resmî sayfaya giriş gerektiği veya 403 döndüğü için doğrulanamadı):

- Denemenin fiziksel sunucularda çok node'lu kurulumu ve çekirdek/soket sayısını kapsayıp kapsamadığı.
- Deneme bitince cluster'ın davranışı (uyarı, güncelleme kısıtı vb.).
- Denemenin hangi andan itibaren saymaya başladığı (etkinleştirme mi, cluster'ın kaydı mı).

**Takvim önerisi (K-I5):** 60 gün kısa bir penceredir ve 90 gün içinde yenilenemez. Denemeyi, donanım ve helper hazırlığı (Faz A–E) **bittikten sonra**, ilk kurulum gününe yakın etkinleştirin. Başlangıç ve bitiş tarihini tabloya (satır 20) ve [field-notes.md](field-notes.md) dosyasına yazın.

### C.4 Pull secret: indirme ve saklama kuralları

1. Tarayıcıda <https://console.redhat.com/openshift/install> sayfasına girin. Agent-based Installer için veri merkezi (datacenter) seçeneği `/openshift/create/datacenter` altındadır (research-install-track §9). Sayfadaki düğme adları giriş gerektirdiği için doğrulanmadı.
2. Pull secret'ı **indirin** (kopyala-yapıştır yerine dosya olarak; satır sonu ve boşluk hatası olmaz).
3. Helper'a kopyalayın (kendi bilgisayarınızda, `HELPER_ADRESI` yerine helper'ın IP'sini veya adını yazın):

```bash
scp ~/Downloads/pull-secret.txt HELPER_ADRESI:~/pull-secret.txt
```

4. Helper'da izinleri kısıtlayın ve dosyanın geçerli JSON olduğunu, **içeriğini ekrana basmadan** kontrol edin:

```bash
chmod 600 ~/pull-secret.txt
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print("auths:", len(d["auths"]))' ~/pull-secret.txt
```

- `chmod 600`: Dosyayı yalnızca siz okuyup yazabilirsiniz.
- Python satırı dosyayı JSON olarak ayrıştırır ve yalnızca kaç kayıt (`auths`) olduğunu yazar; sırrı göstermez.

**Örnek çıktı:**

```text
auths: 4
```

5. Kendi bilgisayarınızdaki kopyayı silin.

**Kurallar:**

- Pull secret yalnızca helper'da, repo **dışında**, mod `600` ile durur.
- `install-config.yaml` içine kopyalandığı için o dosya ve yedeği de gizlidir; agent ISO'su da pull secret içerir.
- Asla: repoya, `cluster.env`'e, sohbete, e-postaya, ekran görüntüsüne, `evidence/` altına.
- Sızdığını düşünürseniz pull secret'ı yenileyin (yenileme adımları doğrulanmalı; `versions.yaml` "unverified" listesi).

### C.5 SSH anahtarı

Node'lara (`core` kullanıcısı) SSH ile girmek için helper'da bir anahtar çifti oluşturun:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/ocp-lab -C "ocp-lab"
```

- `-f ~/.ssh/ocp-lab`: Özel anahtar `~/.ssh/ocp-lab`, genel anahtar `~/.ssh/ocp-lab.pub`. `install-config.yaml`'a yalnızca **genel** anahtar (`.pub`) girer.
- Parola (passphrase) sorulunca bir parola belirleyin.

### Doğrulama (Faz C)

| Kontrol | Beklenen |
|---|---|
| Red Hat hesabı | Giriş yapılabiliyor |
| Deneme / abonelik | Etkin; başlangıç ve bitiş tarihi kayıtlı |
| `~/pull-secret.txt` (helper) | Mod `-rw-------`, `auths:` sayısı > 0 |
| `~/.ssh/ocp-lab.pub` | Var |

---

## Faz D — Helper (bastion) sunucusunu hazırlama

**Ne ve neden:** Helper, kurulumun "kontrol kulesi"dir: DNS, NTP, yük dengeleyici ve dosya sunucusu burada çalışır; `openshift-install` ve `oc` buradan kullanılır. Servis kurulumlarının kendisi M18 lablarındadır (LAB-18-02..04); bu faz, helper'ı o lablara hazırlar.

### D.1 RHEL 10'u kurun ve statik IP verin

1. RHEL 10 (kurs için 10.3) kurulum ISO'sunu Red Hat hesabınızla <https://access.redhat.com/downloads> sayfasından indirin.
2. Helper'ı "Minimal Install" veya "Server" profiliyle kurun. Disk ≥ 50 GB (tahmin; ISO'lar ve kurulum dizinleri için yer).
3. Kurulumdan sonra statik IP verin. Bağlantı adını öğrenin, sonra ayarlayın (örnekte bağlantı adı `eno1`; kendi adınızı yazın):

```bash
nmcli -t -f NAME,DEVICE connection show
sudo nmcli connection modify eno1 ipv4.method manual ipv4.addresses 192.168.100.10/24 ipv4.gateway 192.168.100.1 ipv4.dns 192.168.100.1
sudo nmcli connection up eno1
sudo hostnamectl set-hostname helper.lab.example.com
```

- `ipv4.method manual`: DHCP yerine elle verilen adres.
- `ipv4.dns 192.168.100.1`: Şimdilik sahadaki üst çözücü. LAB-18-02'de helper kendi DNS'ini kurduktan sonra bunu `127.0.0.1` veya `192.168.100.10` yapacaksınız; HAProxy sunucu adlarını açılışta helper'ın kendi çözücüsüyle çözer (`haproxy.cfg` başlığı).
- `hostnamectl set-hostname`: Makinenin adını kalıcı olarak ayarlar.

### D.2 Kayıt ve güncelleme

```bash
sudo subscription-manager register
sudo subscription-manager status
sudo dnf -y upgrade
```

- `register`: Red Hat kullanıcı adınızı ve parolanızı sorar. Parolayı komut satırına (`--password`) yazmayın.
- `dnf -y upgrade`: Tüm paketleri günceller. Çekirdek güncellendiyse `sudo reboot`.

### D.3 Araçları kurun

```bash
sudo dnf -y install bind-utils curl jq tar chrony /usr/bin/nmstatectl
```

- `bind-utils`: `dig` komutu; doğrulama betikleri kullanır.
- `jq`: JSON okuma (isteğe bağlı; betikler `python3` ile de çalışır).
- `/usr/bin/nmstatectl`: Agent ISO'sunu üreten makinede gereklidir; paket adını dosya yoluyla kurmak resmî dokümandaki yöntemdir (research-install-track §4).
- DNS (`bind` veya `dnsmasq`), `httpd` ve `haproxy` paketlerini ilgili lablarda kuracaksınız.

`openshift-install` ve `oc` istemcilerini indirin. Sürümü seçin (5.0 için `5.0.3`, 4.22 için `4.22.24`):

```bash
export OCP_VERSION=5.0.3
mkdir -p ~/ocp-tools && cd ~/ocp-tools
curl -fLO "https://mirror.openshift.com/pub/openshift-v4/clients/ocp/${OCP_VERSION}/openshift-install-linux-${OCP_VERSION}.tar.gz"
curl -fLO "https://mirror.openshift.com/pub/openshift-v4/clients/ocp/${OCP_VERSION}/openshift-client-linux-amd64-rhel9-${OCP_VERSION}.tar.gz"
curl -fLO "https://mirror.openshift.com/pub/openshift-v4/clients/ocp/${OCP_VERSION}/sha256sum.txt"
sha256sum --check --ignore-missing sha256sum.txt
```

- `curl -fLO`: Dosyayı aynı adla indirir (`-O`), yönlendirmeleri izler (`-L`), sunucu hata verirse sessizce boş dosya yazmak yerine başarısız olur (`-f`).
- `sha256sum --check --ignore-missing`: İndirdiğiniz dosyaların özetini yayınlanan listeyle karşılaştırır; listede olup indirmediğiniz dosyaları atlar. Her satırda `OK` görmelisiniz.
- İstemci dosyası için `rhel9` varyantı seçildi; aynada RHEL 10'a özel bir varyant yok (2026-12-08). RHEL 10 üzerinde çalıştığı **doğrulanmalı**; çalışmazsa `openshift-client-linux-${OCP_VERSION}.tar.gz` dosyasını deneyin.

**Örnek çıktı:**

```text
openshift-client-linux-amd64-rhel9-5.0.3.tar.gz: OK
openshift-install-linux-5.0.3.tar.gz: OK
```

```bash
tar -xzf "openshift-install-linux-${OCP_VERSION}.tar.gz" openshift-install
tar -xzf "openshift-client-linux-amd64-rhel9-${OCP_VERSION}.tar.gz" oc kubectl
sudo install -m 0755 openshift-install oc kubectl /usr/local/bin/
openshift-install version
oc version --client
```

- `tar -xzf ARŞİV DOSYA`: Arşivden yalnızca adı verilen dosyaları çıkarır.
- `install -m 0755`: Dosyaları çalıştırılabilir izinle `/usr/local/bin/` altına kopyalar.

> **Not:** `openshift-install`'ın sürümü, kurulacak cluster'ın sürümünü belirler. 4.22 ile 5.0 arasında geçiş yapacaksanız iki installer'ı farklı adlarla (ör. `/usr/local/bin/openshift-install-4.22`) tutun ve her kurulumda hangisini çalıştırdığınızı `version` ile kontrol edin.

### D.4 Repo kopyası

```bash
git clone https://github.com/hakanbayraktar/openshift.git ~/openshift
```

M18 örnek dosyaları `~/openshift/modules/M18-cluster-installation-bare-metal/labs/files/`, doğrulama betikleri `~/openshift/scripts/m18/` altındadır. Kurulum dizinleri (`~/ocp-install/...`) repo **dışında** tutulur.

### D.5 Helper servislerini kurun (M18 labları)

Sırayla şu labları uygulayın. Her lab, servisi elle kurar ve doğrular:

| Lab | Servis | Örnek dosyalar | ENV-08'e özel not |
|---|---|---|---|
| LAB-18-02 | DNS (BIND; alternatif `dnsmasq`) | `lab-18-02/named.conf`, `forward.zone`, `reverse.zone` / `dnsmasq-dns.conf` | `forwarders` satırına sahanızdaki üst çözücüyü yazın. Kurumsal DNS'e kayıt ekliyorsanız bu lab, kayıt listesini kontrol etmek için yine kullanılır |
| LAB-18-03 | NTP, httpd, firewalld, SELinux | `lab-18-03/chrony.conf`, `httpd-ocp.conf`, `firewalld-services.txt` | `pool` satırına sahanızdaki NTP kaynağını yazın. BMC sanal medyası kullanacaksanız BMC ağını `httpd-ocp.conf` içindeki `Require ip` satırına ekleyin |
| LAB-18-04 | HAProxy (V2) | `lab-18-04/haproxy.cfg` | Compact topolojide Ingress (443/80) hedefleri `master0..2` olmalı (dosyadaki yorumlu satırlar). V1 seçtiyseniz bu labı atlayın; HAProxy'yi çalıştırmayın |
| LAB-18-05 (isteğe bağlı) | DHCP/PXE | `lab-18-05/` | Sahada başka bir DHCP sunucusu varsa **yapmayın**; iki DHCP sunucusu ağı bozar |

> **Uyarı:** SELinux'u kapatmak bir çözüm değildir. HAProxy için belgelenmiş düzeltme `setsebool -P haproxy_connect_any=1`'dir; httpd için port türünü ve bağlamları (`restorecon`) kontrol edin.

### Doğrulama (Faz D)

```bash
cat /etc/os-release | head -n 2
getenforce
sudo subscription-manager status | grep -i 'overall'
openshift-install version | head -n 1
command -v nmstatectl oc
systemctl is-active named chronyd httpd haproxy
```

**Örnek çıktı:**

```text
NAME="Red Hat Enterprise Linux"
VERSION="10.3 (Coughlan)"
Enforcing
Overall Status: Registered
openshift-install 5.0.3
/usr/bin/nmstatectl
/usr/local/bin/oc
active
active
active
active
```

`dnsmasq` kullandıysanız `named` yerine `dnsmasq`; V1'de `haproxy` `inactive` beklenir.

---

## Faz E — Kurulum öncesi doğrulama

**Ne ve neden:** Kurulum günü sunucuları açmadan önce her bağımlılığı ölçersiniz. Betikler salt okunurdur, hiçbir şeyi değiştirmez. LAB-18-06 bu adımların ayrıntılı labıdır.

Helper'da:

```bash
cd ~/openshift/scripts/m18
./verify-dns.sh --help
./verify-dns.sh --topology ha
./verify-ntp.sh --local
sudo ./verify-lb.sh --local
```

- `verify-dns.sh --topology ha`: `api`, `api-int`, rastgele bir `*.apps` adı, her node için A ve PTR kayıtlarını, ve `quay.io` için özyinelemeyi `cluster.env`'deki planla karşılaştırır. Compact için `--topology compact`.
- `verify-ntp.sh --local`: `chronyd`'nin üst kaynakla eşzamanlı olduğunu, `allow` satırını ve güvenlik duvarını kontrol eder.
- `sudo verify-lb.sh --local`: HAProxy servisini, yapılandırmayı (`haproxy -c -f /etc/haproxy/haproxy.cfg`, çıkış koduna göre; elle karşılığı `… && echo CONFIG-OK`), dinlenen portları, SELinux boolean'ını ve güvenlik duvarını kontrol eder. Cluster henüz yokken arka uçların `DOWN` görünmesi **normaldir**.

Hepsini tek seferde, adres çakışması kontrolüyle:

```bash
sudo ./preflight-baremetal.sh --local --topology ha --variant haproxy --check-free-ips
```

- `--local`: Helper'a özel servis kontrolleri de çalışır.
- `--variant haproxy`: V2. V1 için `--variant vip` (yük dengeleyici kontrolleri atlanır).
- `--check-free-ips`: Node (ve V1'de VIP) adreslerine ping atar. Kurulumdan **önce** yanıt gelmesi, adresin başka bir cihazda kullanıldığı anlamına gelir.
- Çıkış kodu: `0` hata yok (uyarı olabilir), `1` en az bir kontrol başarısız, `2` kullanım hatası.

**Örnek çıktı (kısaltılmış):**

```text
== 1. Host ==
PASS  OS: RHEL 10.3
PASS  SELinux: Enforcing
...
== 3. DNS ==
PASS  verify-dns: no failed check
== 4. Load balancer ==
PASS  verify-lb: no failed check
== 5. NTP ==
PASS  verify-ntp: no failed check
== 6. HTTP file server ==
PASS  GET http://192.168.100.10:8080/ocp/ -> 200
...
preflight-baremetal: 41 passed, 2 warnings, 0 failed
```

Her `FAIL` satırı düzeltilmeden Faz F'ye geçmeyin. Sonucu temizleyip `evidence/ENV-08/preflight.txt` olarak saklayın.

---

## Faz F — Kurulum günü

### F.1 Önceki gün

- [ ] Faz E: `preflight-baremetal.sh` 0 hata.
- [ ] Sunucular kapalı, etiketli; BMC/konsol erişimi denendi.
- [ ] Abonelik/deneme etkin (Faz C.3).
- [ ] Helper'da yeterli boş disk (`df -h ~`).
- [ ] Kurulumu bölmeyecek bir zaman aralığı ayrıldı.

### F.2 Kurulum dizinini hazırlayın

Helper'da, **repo dışında**, boş bir dizinde:

```bash
mkdir -p ~/ocp-install/ocp
chmod 700 ~/ocp-install ~/ocp-install/ocp
cp ~/openshift/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-08/install-config.ha.yaml ~/ocp-install/ocp/install-config.yaml
cp ~/openshift/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-08/agent-config.ha.yaml ~/ocp-install/ocp/agent-config.yaml
```

- Compact için `lab-18-09/install-config.compact.yaml` ve `agent-config.compact.yaml`; V1 için `install-config.ha-vip.yaml`.

`agent-config.yaml` dosyasını açıp her node için **MAC**, **NIC adı** ve **kök disk ipucu**nu sahanızın değerleriyle değiştirin (Faz A.3, A.6). IP, ağ geçidi veya alan adı farklıysa onları da değiştirin:

```bash
vi ~/ocp-install/ocp/agent-config.yaml
```

Pull secret'ı ve SSH genel anahtarını yer tutuculara, içeriklerini ekrana basmadan yerleştirin:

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

- Betik, `install-config.yaml` içindeki `<PULL_SECRET_JSON>` ve `<SSH_PUBLIC_KEY>` metinlerini dosyalardaki içerikle değiştirir; hiçbir sırrı ekrana yazmaz.
- Pull secret tek satırlık JSON'dur; YAML'da tek tırnak içinde durur.

**Yedek alın.** `openshift-install`, ISO'yu üretirken `install-config.yaml` ve `agent-config.yaml` dosyalarını **tüketir (siler)**. Yedek de pull secret içerdiği için gizlidir:

```bash
mkdir -p ~/ocp-install/backup && chmod 700 ~/ocp-install/backup
cp -p ~/ocp-install/ocp/install-config.yaml ~/ocp-install/ocp/agent-config.yaml ~/ocp-install/backup/
```

Statik kontrol (yer tutucular, adlar, `apiVersion`, `rendezvousIP`, dizinin repo dışında olması, dosya izinleri):

```bash
~/openshift/scripts/m18/preflight-baremetal.sh --topology ha --variant haproxy --install-dir ~/ocp-install/ocp
```

### F.3 Agent ISO'sunu üretin

```bash
openshift-install agent create image --dir ~/ocp-install/ocp --log-level=info
ls -lh ~/ocp-install/ocp/
```

- `agent create image`: İki yapılandırma dosyasından tek bir önyüklenebilir ISO üretir. İlk çalıştırmada RHCOS imajını indirir; internet hızına göre sürer.
- Üretilen dosyanın adı genellikle `agent.x86_64.iso`'dur (**doğrulanmalı**; `ls` çıktısına bakın). Dizinde ayrıca `auth/` (kubeconfig, `kubeadmin` parolası) ve gizli durum dosyaları oluşur.

> **Uyarı:** ISO pull secret ve cluster sertifikaları içerir; gizlidir. Kurulum için ürettiğiniz ISO'nun ne kadar süre kullanılabileceği (sertifika geçerlilik penceresi) hedef sürüm için **doğrulanmalı**. UPI'deki Ignition dosyaları 24 saat geçerlidir; aynı kuralı ihtiyatla ISO için de uygulayın: ISO'yu kurulum gününde üretin ve aynı gün kullanın.

### F.4 ISO'yu sunuculara ulaştırın

**Yol 1 — BMC sanal medyası (önerilen):** ISO'yu helper'ın httpd dizinine koyun ve BMC arayüzünde sanal medya olarak bu adresi takın:

```bash
sudo cp ~/ocp-install/ocp/agent.x86_64.iso /var/www/html/ocp/
sudo restorecon -v /var/www/html/ocp/agent.x86_64.iso
curl -sI http://192.168.100.10:8080/ocp/agent.x86_64.iso | head -n 1
```

- `restorecon`: Dosyaya httpd'nin okuyabileceği SELinux bağlamını verir.
- `curl -sI`: Yalnızca başlıkları ister; `HTTP/1.1 200 OK` beklenir.

**Yol 2 — USB bellek:**

> **Uyarı — Yıkıcı komut:** `dd`, hedef aygıttaki **her şeyi siler**. `of=` değerini `lsblk` çıktısıyla iki kez kontrol edin; yanlış harf helper'ın kendi diskini silebilir.

```bash
lsblk -d -o NAME,SIZE,MODEL,TRAN
sudo dd if=~/ocp-install/ocp/agent.x86_64.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

- `lsblk ... TRAN`: Aktarım türünü gösterir; USB bellek `usb` olarak görünür. `/dev/sdX` yerine o aygıtı yazın.
- `conv=fsync`: Yazma bitmeden komutun dönmemesini sağlar.

### F.5 Sunucuları açın

- [ ] Her sunucu ISO'dan **bir kez** açılıyor (tek seferlik önyükleme menüsü veya sanal medya "bir sonraki açılışta").
- [ ] Önce `master0`'ı (rendezvous host) açmak sorun gidermeyi kolaylaştırır; açılış sırasının zorunlu olup olmadığı **doğrulanmalı**. Ardından diğer control plane'ler ve worker'lar.
- [ ] Açılan sayı `install-config.yaml`'daki sayılarla **aynı**: HA'da 3 control plane + 2 worker. Fazla veya eksik node, kurulumun beklemede kalmasına yol açar.

### F.6 İzleyin

Helper'da iki aşamada:

```bash
openshift-install agent wait-for bootstrap-complete --dir ~/ocp-install/ocp --log-level=info
openshift-install agent wait-for install-complete --dir ~/ocp-install/ocp --log-level=info
```

- `bootstrap-complete`: Node'ların keşfini, doğrulamaları ve control plane'in ayağa kalkışını izler; rendezvous host'a TCP 8090'dan bağlanır.
- `install-complete`: Tüm ClusterOperator'lar hazır olana kadar bekler; sonunda Web Console adresini ve `kubeadmin` parolasının yerini yazar.
- Ayrıntı için `--log-level=debug`.

Ayrı bir terminalde HAProxy arka uçlarının `UP`'a dönüşünü izleyebilirsiniz:

```bash
watch -n 10 "curl -s 'http://127.0.0.1:9000/stats;csv' | cut -d, -f1,2,18"
```

Gerçek süreleri ve ekrandaki önemli satırları (temizlenmiş halde) [field-notes.md](field-notes.md) dosyasına yazın; bu rehber kurulum süresi tahmini vermez.

### F.7 Medyayı çıkarın

- [ ] Her sunucu diske yazıp yeniden başladıktan sonra sanal medyayı çıkarın veya USB'yi sökün; önyükleme sırası disk olarak kalsın.
- [ ] ISO'yu httpd dizininden silin:

```bash
sudo rm -f /var/www/html/ocp/agent.x86_64.iso
```

---

## Faz G — Kurulum sonrası kontrol listesi

LAB-18-11 bu fazın ayrıntılı labıdır.

```bash
export KUBECONFIG=~/ocp-install/ocp/auth/kubeconfig
~/openshift/scripts/m18/cluster-validate.sh --masters 3 --workers 2
~/openshift/scripts/m18/verify-lb.sh --readyz
oc get csr
```

- `cluster-validate.sh`: Oturumu, `/readyz`'yi, ClusterVersion'ı, node'ları (rol sayılarıyla), ClusterOperator'ları, MachineConfigPool'ları ve bekleyen sertifika imzalama isteklerini (CSR) salt okunur kontrol eder. Compact için `--workers 0`.
- `verify-lb.sh --readyz`: API'nin yük dengeleyici üzerinden `200` döndüğünü ve Console Route'unun Ingress üzerinden yanıt verdiğini kontrol eder.
- `oc get csr`: Bekleyen (`Pending`) istek kalmamalıdır. Kalırsa LAB-18-11'deki onay adımlarını izleyin; onaylamadan önce isteğin hangi node'dan geldiğini kontrol edin.

Kontrol listesi:

- [ ] Tüm node'lar `Ready`; rol sayıları doğru.
- [ ] Tüm ClusterOperator'lar `Available=True`, `Progressing=False`, `Degraded=False`.
- [ ] `kubeadmin` ile Web Console'a giriş yapıldı (`https://console-openshift-console.apps.ocp.lab.example.com`).
- [ ] `auth/kubeconfig` ve `auth/kubeadmin-password` bir parola yöneticisine veya şifreli bir kasaya alındı; helper'daki kopyalar mod `600`.
- [ ] Kalıcı kimlik sağlayıcı (identity provider) ve `kubeadmin`'in kaldırılması planlandı (M31; kurulum günü yapılmaz).
- [ ] **İlk 24 saat:** Cluster'ı bu süre içinde kapatmayın; ilk sertifika yenileme döngüsü kurulumdan sonraki ilk gün içinde gerçekleşir (süre ve kural hedef sürüm için **doğrulanmalı**).
- [ ] etcd yedeği planlandı (M35).
- [ ] Cluster, Hybrid Cloud Console'daki cluster listesinde görünüyor ve abonelik/deneme ile ilişkilendirildi (menü adları **doğrulanmalı**).
- [ ] Temizlenmiş kanıtlar `evidence/ENV-08/` altına kaydedildi; [field-notes.md](field-notes.md) dolduruldu.

---

## Faz H — Sıfırlama ve söküm

> **Uyarı — Yıkıcı adımlar:** Bu fazdaki işlemler cluster'ı ve node disklerindeki verileri geri alınamaz şekilde siler. Saklamak istediğiniz YAML'ları, notları ve temizlenmiş kanıtları önce alın. Paylaşımlı bir donanımdaysanız işlemden önce sahibinden/ekipten açık onay alın.

### H.1 Cluster'ı kapatma (geçici)

Cluster'ı bir süre kullanmayacaksanız düzgün kapatın (resmî "cluster'ı düzgün kapatma" prosedürü; ilk 24 saat kuralına dikkat):

```bash
for node in $(oc get nodes -o jsonpath='{.items[*].metadata.name}'); do oc debug node/"${node}" -- chroot /host shutdown -h 1; done
```

- Her node için bir hata ayıklama Pod'u açar ve node'u 1 dakika sonra kapatır. Prosedürün 5.0'daki güncel hali **doğrulanmalı** (ör. önce worker'ları boşaltma/cordon adımları).
- Yeniden açarken: önce helper, sonra control plane, sonra worker'lar. Açılıştan sonra `oc get csr` ile bekleyen istekleri kontrol edin.

### H.2 Aynı donanıma yeniden kurulum (reset)

1. Cluster'ı kapatın (H.1) veya sunucuları kapatın.
2. Eski kurulum dizinini kaldırın; `auth/` gizlidir:

```bash
shred -u ~/ocp-install/ocp/auth/kubeadmin-password ~/ocp-install/ocp/auth/kubeconfig
rm -rf ~/ocp-install/ocp
```

3. Yedekten (`~/ocp-install/backup/`) yeni bir dizin hazırlayın, Faz F.2'den devam edin. Agent ISO, kök diske yeniden yazar.
4. Node'larda kök disk dışındaki diskleri (ör. önceki kurulumda yerel depolama için kullanılanlar) de temizlemek gerekebilir; bu, veriyi kalıcı olarak siler ve hangi diskin temizleneceği sunucu sunucu kontrol edilmelidir. Yöntem ilgili depolama modülünde verilecektir.
5. Hybrid Cloud Console'daki cluster listesinde eski cluster'ı arşivleyin (menü yolu **doğrulanmalı**).

### H.3 Tamamen söküm

- [ ] Cluster kapatıldı; sunucular başka işe verilecekse diskleri kurumunuzun veri imha kuralına göre temizlendi.
- [ ] Helper'da gizli dosyalar silindi:

```bash
shred -u ~/pull-secret.txt
shred -u ~/ocp-install/backup/install-config.yaml ~/ocp-install/backup/agent-config.yaml
rm -rf ~/ocp-install
```

- [ ] Helper artık kullanılmayacaksa Red Hat kaydı kaldırıldı (Developer Subscription'daki 16 sistem hakkından biri serbest kalır):

```bash
sudo subscription-manager unregister
```

- [ ] DNS kayıtları (kurumsal DNS'e eklediyseniz), güvenlik duvarı kuralları ve anahtar/VLAN ayarları geri alındı.
- [ ] BMC'lerde sanal medya bağlantıları kaldırıldı; BMC parolaları değiştirildi (paylaşıldıysa).
- [ ] Hybrid Cloud Console'da cluster arşivlendi.

---

## Faz I — Sorun giderme ipuçları

| Belirti | Önce bakılacak yer | İlgili lab / betik |
|---|---|---|
| Node ISO'dan açılıyor ama kuruluma katılmıyor | MAC adresi `agent-config.yaml`'daki kayıtla eşleşiyor mu? NIC adı doğru mu? Rendezvous host'a TCP 8090 açık mı? | Faz A.6; `ssh core@192.168.100.11` |
| Node adı `localhost` veya beklenmeyen bir ad | PTR kayıtları ve `hosts[].hostname` | `verify-dns.sh`; LAB-18-02 |
| `x509: certificate has expired or is not yet valid` | Node ve helper saati | `verify-ntp.sh`; LAB-18-03 |
| `wait-for bootstrap-complete` API'ye ulaşamıyor | `api`/`api-int` çözümlemesi; HAProxy 6443; SELinux boolean | `verify-dns.sh`, `sudo verify-lb.sh --local`; LAB-18-04 |
| Kurulum "host bekleniyor" durumunda kalıyor | Açılan node sayısı `replicas` ile aynı mı? Ön doğrulamada reddedilen node var mı (CPU, RAM, disk)? | Faz A.1, F.5 |
| Kurulum diski bulunamıyor / yanlış diske yazıldı | `rootDeviceHints` | Faz A.3 |
| İmaj çekme hataları | Node'lardan `quay.io` ve `registry.redhat.io` çözümlemesi ve erişimi; proxy | `verify-dns.sh` (özyineleme); Faz B.6 |
| Compact'ta Console açılmıyor | HAProxy 443/80 hedefleri `master0..2` mi? | `haproxy.cfg` yorumları; LAB-18-09 |
| Kurulum sonrası `Pending` CSR | Onaylanmamış istemci/sunucu CSR'ları | LAB-18-11, `cluster-validate.sh` |

Genel teşhis:

- `openshift-install agent wait-for ... --log-level=debug` çıktısı.
- Rendezvous host'a SSH: `ssh -i ~/.ssh/ocp-lab core@192.168.100.11`, sonra `sudo journalctl -b -f`. Rendezvous host'ta izlenecek servis adları ve `openshift-install agent gather` benzeri bir log toplama komutunun varlığı **doğrulanmalı** (research-install-track, plan §9 madde 18).
- Kurulum teşhisinin ayrıntılı alıştırması: LAB-18-13 (bozuk helper challenge'ı).

## Bilinen sınırlamalar

- Bu rehber hiçbir donanımda çalıştırılmadı (`DOCUMENTED`). Süreler tahmindir; çıktılar örnektir.
- Helper tek arıza noktasıdır (DNS + yük dengeleyici). Lab için kabul edilir; üretimde yedekli DNS ve yük dengeleyici kullanılır.
- Bağlantısız kurulum, proxy arkasında kurulum, bond/VLAN'lı ağ ve çoklu NIC tasarımları bu rehberde yalnızca not düzeyindedir.
- Node'lar arası port matrisi resmî kaynaktan satır satır doğrulanmadı.
- 60 günlük denemenin kapsamı ve bitiş davranışı doğrulanmadı.
- Sunucu üreticisine özel BMC/RAID/firmware adımları kapsanmaz; üreticinin belgelerine bakın.

## Yazdırılabilir kontrol listesi

Bu tabloyu yazdırıp kurulum sürecinde işaretleyin.

| # | Faz | Kontrol | Nasıl doğrulanır | ☐ |
|---|---|---|---|---|
| 1 | A | Sunucu sayısı ve rolleri belli, sunucular etiketli | Envanter tablosu | ☐ |
| 2 | A | Her node CPU/RAM/disk asgarinin üstünde | A.1 tablosu, BMC envanteri | ☐ |
| 3 | A | Kök diskler SSD/NVMe, kalıcı yolları kayıtlı | `lsblk -d -o ...`, `/dev/disk/by-path` | ☐ |
| 4 | A | x86-64-v3 destekli | `ld-linux-x86-64.so.2 --help` | ☐ |
| 5 | A | Önyükleme sırası: disk önce | BIOS/UEFI ekranı | ☐ |
| 6 | A | Her node: MAC ve NIC adı kayıtlı | `ip -br link` | ☐ |
| 7 | A | BMC (varsa) erişilebilir, sanal medya deneniyor | BMC arayüzü | ☐ |
| 8 | B | Ağ blokları çakışmıyor (10.88.0.0/16 dahil) | Plan | ☐ |
| 9 | B | IP'ler boş ve DHCP havuzu dışında | `preflight-baremetal.sh --check-free-ips` | ☐ |
| 10 | B | DNS kayıt listesi tamam (A + PTR + wildcard) | `verify-dns.sh` | ☐ |
| 11 | B | İnternet erişimi / izin listesi / proxy kararı | `curl -sI https://quay.io` (helper'dan) | ☐ |
| 12 | B | `cluster.env` dolduruldu, repoda izlenmiyor | `git status` | ☐ |
| 13 | C | Red Hat hesabı, MFA | Giriş | ☐ |
| 14 | C | Deneme/abonelik etkin, tarihler kayıtlı | Hybrid Cloud Console | ☐ |
| 15 | C | Pull secret helper'da, mod 600 | `ls -l ~/pull-secret.txt` | ☐ |
| 16 | C | SSH anahtarı (`~/.ssh/ocp-lab.pub`) | `ls` | ☐ |
| 17 | D | Helper RHEL 10, kayıtlı, güncel, SELinux Enforcing | Faz D doğrulaması | ☐ |
| 18 | D | `openshift-install`, `oc`, `nmstatectl` kurulu, sürüm doğru | `openshift-install version` | ☐ |
| 19 | D | DNS, NTP, httpd, HAProxy (V2) çalışıyor | `systemctl is-active ...` | ☐ |
| 20 | E | `preflight-baremetal.sh` 0 hata | Çıkış kodu 0 | ☐ |
| 21 | F | Kurulum dizini repo dışında, yedekli, mod 600 | `preflight-baremetal.sh --install-dir` | ☐ |
| 22 | F | ISO kurulum günü üretildi | `ls -lh` | ☐ |
| 23 | F | Açılan node sayısı = `replicas` | Sayım | ☐ |
| 24 | F | `bootstrap-complete` ve `install-complete` tamamlandı | Komut çıktısı | ☐ |
| 25 | F | Sanal medya/USB çıkarıldı, ISO web dizininden silindi | BMC, `ls /var/www/html/ocp` | ☐ |
| 26 | G | `cluster-validate.sh` geçti, bekleyen CSR yok | Çıkış kodu 0 | ☐ |
| 27 | G | Kimlik bilgileri güvenli yerde | Parola yöneticisi | ☐ |
| 28 | G | Kanıtlar temizlenip kaydedildi, `field-notes.md` dolduruldu | `evidence/ENV-08/` | ☐ |
| 29 | H | (Söküm) Gizli dosyalar silindi, helper kaydı kaldırıldı, cluster arşivlendi | Faz H.3 | ☐ |

## Bu ortamda hangi lablar çalışır

| Lab | Durum | Not |
|---|---|---|
| LAB-18-01 (kurulum planı) | Çalışır | Bu rehberin Faz B'si ile aynı bilgiyi toplar |
| LAB-18-02..04, 06 (helper servisleri, ön kontrol) | Çalışır | Faz D.5, Faz E |
| LAB-18-05 (DHCP/PXE, isteğe bağlı) | Koşullu | Sahada başka DHCP sunucusu yoksa |
| LAB-18-07 (SNO köprü) | Uygulanabilir ama hedef değil | SNO için [ENV-04 (GCP VM)](../ENV-04-local-sno/gcp-vm.md); fiziksel tek sunucuya da kurulabilir |
| LAB-18-08 (3 + 2, ABI) | **Ana hedef** | Faz F |
| LAB-18-09 (compact) | Çalışır | 3 sunucuyla |
| LAB-18-10 (Assisted Installer) | Çalışır | İnternet ve Hybrid Cloud Console erişimi gerekir |
| LAB-18-11 (kurulum sonrası doğrulama) | Çalışır | Faz G |
| LAB-18-12 (day-2 worker ekleme) | Çalışır | Ek bir sunucu gerekir |
| LAB-18-13 (bozuk helper challenge'ı) | Çalışır | Helper kısmı her zaman; kurulum kısmı yeniden kurulum ister |
| LAB-18-14 (UPI referans) | Kısmen | Plan düzeyi; gerçek UPI için geçici bir bootstrap makinesi (asgari 4 vCPU / 16 GB / 100 GB) gerekir |
| LAB-18-15 (bağlantısız) | Bu rehberin dışında | ENV-12 |
| M19 ve sonrası (yaşam döngüsü, yükseltme, MCO) | Çalışır | Gerçek çok node'lu cluster |

---

## Eğitmen Notu

**Bu ortam kimin için:** ENV-08, kursun "gerçek dünya" ortamıdır; öğrenci başına kurulmaz. Sınıfta eğitmen tek bir fiziksel ortam kurar ve kurulumu canlı gösterir; bekleme bölümleri M18 slayt planındaki "B" bölümlerine denk gelir. Donanımı olmayan sınıflarda kurulum yerine sahibin kayıtlı kanıtı (`evidence/ENV-08/`) izletilir; kanıt yokken uydurma çıktı gösterilmez.

**Ders öncesi hazırlık (en az bir hafta önce):**

- Faz A–E'yi tamamlayın; `preflight-baremetal.sh` 0 hata vermeden ders gününe girmeyin.
- Deneme süresinin ders gününü kapsadığını kontrol edin (60 gün, 90 gün yenileme beklemesi).
- Yedek plan: kurulum ders sırasında takılırsa önceden kaydedilmiş bir kurulumun kanıtına geçin. Bunun için ilk başarılı kurulumda `wait-for` çıktılarını, `cluster-validate.sh` sonucunu ve HAProxy stats ekranını temizlenmiş halde kaydedin.
- Sınıfta öğrencilere helper'da salt okunur kullanıcı hesabı verecekseniz pull secret, `auth/` ve yedek dizininin izinlerinin `700`/`600` olduğunu kontrol edin.

**Vurgulanacak noktalar:**

- "Installer DNS ve yük dengeleyiciyi kurmaz" — bare metal'in AWS IPI'dan (M17) farkı tam olarak budur.
- Rendezvous host ve TCP 8090: ABI'de bootstrap makinesi yoktur; bu rolü bir control plane node'u üstlenir.
- MAC eşleşmesi ve kök disk ipucu: fiziksel ortamdaki en pahalı hatalar bunlardır.
- Pull secret ve ISO'nun gizliliği.

**Sınıfa sorular:**

- "V2'de helper kapanırsa kurulu cluster'a ne olur? V1'de?"
- "Neden `api-int` yalnızca iç ağda çözülür, 22623 neden yalnızca node'lara açıktır?"
- "Compact cluster'da HAProxy'nin Ingress hedefleri neden değişir?"

**Öğrencilerin sık yaptığı hatalar ve yaklaşım:**

- PTR kayıtlarını unutmak → node adları yanlış; `verify-dns.sh` çıktısını birlikte okuyun.
- HAProxy'yi DNS'ten önce başlatmak → servis açılmaz (sunucu adları çözülemiyor); `journalctl -u haproxy` gösterin.
- `install-config.yaml`'ın yedeğini almamak → ISO üretimi dosyayı siler; yedekten nasıl döneceklerini gösterin.
- SELinux'u kapatarak sorunu "çözmek" → kabul etmeyin; `ausearch -m avc -ts recent` ile gerçek nedeni bulun.
- Fazla/eksik node açmak → kurulum bekler; `replicas` ile açılan node sayısını karşılaştırın.

**Ders sonrası sıfırlama:** Bir sonraki sınıf için Faz H.2'yi uygulayın; helper'ı Faz E ile yeniden doğrulayın. Öğrencilere verilen namespace'leri ve kullanıcıları silin; `kubeadmin` parolası paylaşıldıysa cluster'ı yeniden kurun.

## Doğrulama durumu

**Durum: `DOCUMENTED`.** Bu rehber resmî dokümana (openshift-docs `enterprise-4.22` ve `enterprise-5.0` dalları, research-install-track, 2026-12-08), kursun M18 örnek dosyalarına ve betiklerine dayanarak yazıldı. Hiçbir donanımda çalıştırılmadı; çıktı blokları **örnek çıktıdır**. Sahip ortamı kurup çıktıları temizlenmiş halde `evidence/ENV-08/` altına kaydettiğinde durum güncellenebilir; `FUNCTIONALLY_VERIFIED` yalnızca o zaman verilir.

Bu rehberde **doğrulanmalı** olarak işaretlenen noktalar:

1. `rootDeviceHints` altındaki eşleştirme alanlarının tam listesi (seri no, WWN vb.) ve fiziksel sunucuda önerilen kullanım.
2. RHCOS için x86-64 düzeyi: 5.0 belgesinde v2 ile v3 arasındaki çelişki.
3. Eski BIOS kipi ve Secure Boot ile kurulumun desteklenme durumu.
4. Canlı RHEL ortamındaki NIC adının RHCOS'taki adla aynı olduğu.
5. ABI `platform: baremetal` (V1) için BMC bilgisinin isteğe bağlı olduğu; IPI bare metal için BMC zorunluluğu.
6. Güvenlik duvarı izin listesinin tamamı ("Configuring your firewall").
7. Node'lar arası port matrisi (satır satır).
8. 60 günlük denemenin kapsamı (çok node, çekirdek sayısı), başlama anı ve bitiş davranışı.
9. Hybrid Cloud Console'da pull secret sayfasının düğme adları, MFA menüsü, cluster arşivleme menüsü.
10. Pull secret yenileme adımları.
11. `openshift-client-linux-amd64-rhel9-*` istemcisinin RHEL 10'da çalışması.
12. Agent ISO dosya adı (`agent.x86_64.iso`) ve ISO'nun kullanım/sertifika geçerlilik penceresi.
13. ABI'de node açılış sırasının zorunlu olup olmadığı.
14. İlk 24 saat içinde cluster'ı kapatmama kuralı ve düzgün kapatma prosedürünün 5.0'daki hali.
15. Rendezvous host'ta izlenecek servis adları ve `openshift-install agent gather` benzeri log toplama komutu.

## Kaynaklar

Tam liste: `docs/references.md`. Bu rehberin dayandığı başlıca kaynaklar (2026-12-08):

- OpenShift dokümanı kaynak deposu: <https://github.com/openshift/openshift-docs> — dallar `enterprise-5.0` ve `enterprise-4.22`; modüller: `installation-minimum-resource-requirements.adoc`, `installation-dns-user-infra.adoc`, `installation-load-balancing-user-infra.adoc`, `installation-load-balancing-user-infra-example.adoc`, `understanding-agent-install.adoc`, `agent-install-load-balancing-none.adoc`, `ipi-install-network-requirements.adoc`, `installation-configuration-parameters.adoc`, `install-sno-requirements-for-installing-on-a-single-node.adoc`, `rn-ocp-release-notes-deprecated-removed-tables.adoc`. Karşılık gelen ürün sayfaları: <https://docs.redhat.com> (otomatik erişime 403 döndürdüğü için upstream kaynak kullanıldı).
- İstemci ve installer aynası: <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/>
- Kurulum girişi: <https://console.redhat.com/openshift/install>
- Deneme programı: <https://www.redhat.com/en/products/trials>
- Developer Subscription for Individuals: <https://developers.redhat.com/articles/faqs-no-cost-red-hat-enterprise-linux>
- Kursun M18 dosyaları: `modules/M18-cluster-installation-bare-metal/labs/files/`, `scripts/m18/`
