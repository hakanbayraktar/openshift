# M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node

Bu ders notu, OpenShift'i installer'ın hiçbir altyapı kurmadığı bir ortama, yani fiziksel sunuculara (bare metal), Red Hat'in kurulum araçlarıyla kurmayı anlatır. Önce bir kurulumun dayandığı servisleri (DNS, zaman, dosya sunumu, yük dengeleme) bir RHEL 10 yardımcı sunucuda (helper) elle kurarsınız; ardından Agent-based Installer ile önce tek node'lu, sonra 3 control plane + 2 worker'lı bir cluster kurarsınız; Assisted Installer ve klasik UPI akışıyla karşılaştırır, kurulumu doğrular, devreder ve bozulduğunda teşhis edersiniz.

> **Seviye:** Seviye 2 — Orta / Yönetici · **Süre:** ~23 saat (teori 245 dk + çekirdek lab 630 dk + isteğe bağlı lab 495 dk; yalnızca çekirdek yol ~14,5 saat) · **Durum:** DOCUMENTED
> **Uyumlu ortamlar:** Kâğıt / tarayıcı · RHEL 10 helper: kursun prova ortamı `crc-host` (`ENV-01 (GCP VM)`, RHEL 10.3) veya `ENV-07 (tek host)` / `ENV-08` içindeki helper makinesi · `ENV-04 (GCP VM)` tek node'lu köprü kurulum (**deneysel — desteklenmiyor**) · `ENV-07 (tek host)` tek büyük host içinde çok node provası (**deneysel**) · `ENV-08` fiziksel sunucular (**desteklenen**) · `ENV-12` (yalnızca LAB-18-15)
> **Gerekli yetki:** Helper'da `sudo` yetkili normal kullanıcı; kurulan cluster'da `kubeadmin` (cluster-admin); Assisted Installer için Red Hat hesabı. Developer Sandbox'ta (`ENV-00`) ve OpenShift Local'da (`ENV-01`) **kurulum yapılamaz**: ikisi de hazır bir cluster verir, kurulumu göstermez.
> **Ön koşul modüller:** M16 (kurulum mimarisi ve yöntemleri); M01 (systemd, firewalld, SELinux), M02 (DNS, port, `dig`, `curl`, `ss`). Önerilen: M12 (ağ). M12 henüz yazılmadığı için gereken asgari bilgi bölüm 3.1'dedir.

> **Not — Doğrulama ve bakım:** Sürüm, kaynak, komut ve yapılandırma bilgileri OpenShift 4.22 ve 5.0 belgelerinin kaynak deposundan (`openshift/openshift-docs`, `enterprise-4.22` ve `enterprise-5.0` dalları), `openshift/installer` kaynak kodundan (`release-4.22`, `release-5.0`) ve `mirror.openshift.com`'dan **2026-12-08** tarihinde doğrulandı. docs.redhat.com otomatik erişime kapalı olduğu için yayımlanmış sayfaların kaynak dosyaları kullanıldı (bölüm 15). Doğrulanamayan maddeler **"doğrulanmalı"** diye işaretlidir. Bu modül hiçbir fiyat vermez.

> **Uyarı — Pull secret ve abonelik:** LAB-18-02..06 pull secret istemez. LAB-18-07 ve sonrası (gerçek kurulum) pull secret ister; kendi yönettiğiniz bir cluster için ayrıca bir OpenShift aboneliği veya 60 günlük değerlendirme (trial) gerekir. Değerlendirmenin süresi etkinleştirmeyle başlar; başlangıcı gerçekten kurulum yapacağınız haftaya denk getirin (M05 5.6.4, ENV-08 Faz C).

> **Uyarı — Maliyet:** `crc-host` (`ENV-01 (GCP VM)`, `ENV-04 (GCP VM)`) ve büyük bulut host'u (`ENV-07 (tek host)`, Google Cloud seçenekleri) ücretlidir; fiziksel sunucular (`ENV-08`) donanım, elektrik ve abonelik ister. Her çalışma sonunda ilgili ortam kılavuzundaki kapatma adımlarını uygulayın. Fiyat yazılmaz.

## İçindekiler

1. [Genel Bakış](#1-genel-bakış)
2. [Öğrenme Hedefleri](#2-öğrenme-hedefleri)
3. [Ön Koşullar](#3-ön-koşullar) — 3.1 Asgari ön bilgi
4. [Terimler](#4-terimler)
5. [Konu Anlatımı](#5-konu-anlatımı)
   - 5.1 Bare metal referans mimarisi ve donanım (S1)
   - 5.2 Helper servisleri ve DNS kayıt düzeni (S2)
   - 5.3 Yük dengeleme: VIP ↔ HAProxy ve ön kontrol (S3)
   - 5.4 Agent-based Installer: dosyalar ve ISO (S4)
   - 5.5 Agent akışının içi: rendezvous host ve Assisted Service (S5)
   - 5.6 Sertifikalar, CSR ve kubeconfig (S6)
   - 5.7 Çok node: NMState ile statik ağ, kök disk ipuçları, BMC (S7)
   - 5.8 Compact ↔ 3+N; ikinci gün worker ekleme (S8)
   - 5.9 Assisted Installer ve karşılaştırma (S9)
   - 5.10 UPI referans akışı ve ağdan açılış (S10)
   - 5.11 Kurulum sonrası doğrulama ve devir (S11)
   - 5.12 Kurulum teşhisi ve bağlantısız kurulumun ek gerekleri (S12)
6. [Mimari](#6-mimari)
7. [Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu](#7-desteklenen--desteklenmeyen-yapılandırmalar-ve-sürüm-uyumu)
8. [Uygulamalı Çalışma (lab haritası)](#8-uygulamalı-çalışma-lab-haritası)
9. [Günlük Operasyon, Güvenlik, Maliyet, Performans, Yüksek Erişilebilirlik, Yedekleme](#9-günlük-operasyon-güvenlik-maliyet-performans-yüksek-erişilebilirlik-yedekleme)
10. [Otomasyon](#10-otomasyon)
11. [Sık Karşılaşılan Sorunlar ve Sorun Giderme](#11-sık-karşılaşılan-sorunlar-ve-sorun-giderme)
12. [Gerçek Hayat Senaryosu](#12-gerçek-hayat-senaryosu)
13. [Mini Proje](#13-mini-proje)
14. [Değerlendirme](#14-değerlendirme)
15. [Kaynaklar](#15-kaynaklar)
16. [Kabul Kriterleri ve Doğrulama Durumu](#16-kabul-kriterleri-ve-doğrulama-durumu)
17. [Resmî Doküman Eşlemesi](#17-resmî-doküman-eşlemesi)

---

## 1. Genel Bakış

M16'da bir kurulumun yapı taşlarını ve yöntemlerini haritaladınız; M17'de (veya henüz okumadıysanız ileride) AWS'de installer'ın ağı, DNS'i ve yük dengeleyiciyi sizin yerinize kurduğunu görürsünüz. Bu modülde o yardım tamamen kalkar. Veri merkezinde installer'ın konuşabileceği bir bulut API'si yoktur: sunucuları rafa siz takarsınız, DNS kayıtlarını siz girersiniz, yük dengeleyiciyi siz kurarsınız, saati siz eşzamanlarsınız. Kurulum başarısız olduğunda ise neredeyse her zaman bu dört servisten biri suçludur.

Bir kurumda "veri merkezine OpenShift kuracağız" dendiğinde sorulan sorular bu modülün omurgasıdır: Kaç sunucu, hangi büyüklükte? Hangi IP'ler, hangi adlar? DNS'e hangi kayıtlar girecek, yük dengeleyiciye hangi portlar açılacak? Installer'ı nasıl çalıştıracağız: tek bir ISO ile mi (Agent-based), web arayüzünden mi (Assisted), yoksa her adımı elle mi (UPI)? Kurulum bittiğinde "tamam" demek için neye bakacağız? Kurulum yarıda kalırsa hangi kayda bakacağız?

Modülün yolu şöyledir:

1. **Planlama (LAB-18-01):** Düğüm envanteri, IP/DNS planı, port matrisi.
2. **Helper (LAB-18-02..06):** RHEL 10 üzerinde DNS (BIND), NTP (chrony), HTTP (httpd), yük dengeleyici (HAProxy), isteğe bağlı DHCP/PXE (`dnsmasq`) ve hepsini ölçen ön kontrol betiği. Bu kısım bugün kursun `crc-host` VM'inde prova edilebilir; pull secret istemez.
3. **Köprü kurulum (LAB-18-07):** Agent-based Installer ile tek node'lu (SNO) bir cluster; aynı dosya kalıbının en küçük hâli.
4. **Asıl kurulum (LAB-18-08, 09):** 3 control plane + 2 worker ve compact 3 node.
5. **Karşılaştırma (LAB-18-10, 14):** Assisted Installer ve UPI referans akışı.
6. **Kurulum sonrası (LAB-18-11, 12):** Doğrulama, devir, ikinci gün worker ekleme.
7. **Teşhis (LAB-18-13, 15):** Bozuk helper challenge'ı, bağlantısız kurulumun ek gerekleri.

> **Not — "Red Hat altyapısıyla bare metal" ne demek?** Bu modülde kastedilen, Red Hat'in kurulum araçlarıdır: ana yol **Agent-based Installer** (ayrı bootstrap makinesi yok, tek ISO), ikinci yol **Assisted Installer** (Hybrid Cloud Console üzerinden), klasik referans **UPI bare metal** (plan düzeyi tur). Helper sunucu **RHEL 10**'dur; RHCSA hazırlığında öğrendiğiniz `systemctl`, `firewall-cmd`, `semanage`, `restorecon`, `nmcli` komutlarını burada gerçek bir iş için kullanırsınız.

> **Not — Kapsam sınırı:** Installer tarafından sağlanan bare metal altyapısı (IPI, BMC ile sunucu açma) yalnızca kavram olarak anlatılır. Cluster yaşam döngüsü (yükseltme, sertifika döngüsü ayrıntıları) M19'da, OpenShift Virtualization Seviye 3'tedir.

## 2. Öğrenme Hedefleri

Bu modülün sonunda katılımcı:

- **H1** — Bare metal kurulum için düğüm envanteri, IP/DNS planı ve port matrisi **tasarlar**.
- **H2** — RHEL 10 helper üzerinde DNS, NTP, HTTP ve HAProxy servislerini **kurar**; `dig`, `curl`, `ss`, `chronyc` ile **doğrular**.
- **H3** — `install-config.yaml` ve `agent-config.yaml` dosyalarını **yazar**; agent ISO'sunu **üretir**.
- **H4** — Agent-based Installer ile SNO ve 3 control plane + 2 worker cluster **kurar**; compact varyantın farkını **açıklar**.
- **H5** — Assisted Installer ile aynı kurulumu **gerçekleştirir** ve iki yolu **karşılaştırır**.
- **H6** — Kurulum sonrası sağlık doğrulamasını **yapar** ve devir kaydını **hazırlar**.
- **H7** — Kurulum hatalarını (DNS, NTP, yük dengeleyici, ağ, disk, sertifika süresi) **sorun giderir**.
- **H8** — UPI bare metal akışını (bootstrap node, Ignition, PXE, CSR) **açıklar**; bağlantısız kurulumun ek gereklerini **listeler**.

### Hedef izlenebilirlik tablosu

| Hedef | Ders notu | Lab | Değerlendirme | Mini proje |
|---|---|---|---|---|
| H1 | 5.1, 5.2, 5.3 | [`LAB-18-01`](labs/LAB-18-01-installation-plan-worksheet.md) | Plan çalışma sayfası; port matrisi sorusu | Kurulum kaydı: plan bölümü |
| H2 | 5.2, 5.3 | LAB-18-02, 03, 04, 05, 06 | Uygulamalı: ön kontrol raporu | Ön kontrol raporu |
| H3 | 5.4, 5.7 | LAB-18-07, 08 | Dosya inceleme sorusu | Sır içermeyen yapılandırma dosyaları |
| H4 | 5.4, 5.5, 5.8 | LAB-18-07, 08, 09 | Uygulamalı (kanıt) | Kurulum kaydı |
| H5 | 5.9 | [`LAB-18-10`](labs/LAB-18-10-assisted-installer.md) | T6 karşılaştırma sorusu | Yöntem gerekçesi |
| H6 | 5.6, 5.11 | LAB-18-11, 12 | `cluster-validate.sh` çıktısı | Doğrulama raporu |
| H7 | 5.12, 11 | LAB-18-06, 13 | Bozuk helper challenge'ı | — |
| H8 | 5.10, 5.12 | LAB-18-05, 14, 15 | UPI sıralama sorusu | — |

## 3. Ön Koşullar

- **Bilgi:** M16'daki yapı taşları (release image, pull secret, `install-config.yaml`, Ignition, bootstrap, CVO), uç noktalar (`api`, `api-int`, `*.apps`) ve topolojiler; M01'deki `systemctl`, `journalctl`, `firewall-cmd`, `getenforce`, `restorecon`; M02'deki DNS kayıt türleri, port kavramı, `dig`, `ss`, `curl`. Bölüm 3.1 M12'nin yerini geçici olarak tutar.
- **Ortam:** Helper labları için RHEL 10 bir makine ve `sudo`. Kursun prova yolu `crc-host`'tur: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md) Faz A–D tamamlanmış olmalı; helper adresi (`192.168.100.10`) için [`ENV-04 (GCP VM)` Faz D](../../environments/ENV-04-local-sno/gcp-vm.md#faz-d--libvirt-ağı)'deki libvirt ağı kullanılır. Çok node'lu kurulum için [`ENV-07 (tek host)`](../../environments/ENV-07-three-node-compact/single-host-libvirt.md) veya [`ENV-08`](../../environments/ENV-08-physical-bare-metal/README.md).
- **Hesap ve abonelik:** Ücretsiz Red Hat hesabı ve pull secret (M05 5.6.7); helper için RHEL aboneliği (ör. ücretsiz Developer Subscription for Individuals); kurulum labları için OpenShift aboneliği veya değerlendirme.
- **Araçlar:** `openshift-install` ve `oc` (M16 LAB-16-02'de indirdiniz; ENV-08 Faz D.3), `git`, `dig` (`bind-utils`), `curl`, `python3`; ISO üreten makinede `nmstatectl` (`sudo dnf install /usr/bin/nmstatectl`).

### 3.1 Asgari ön bilgi: DNS, yük dengeleme, zaman

M12 yazılana kadar bu modülün ihtiyaç duyduğu özet:

- **A ve PTR kaydı.** A kaydı addan IPv4 adresine (`master0.ocp.lab.example.com → 192.168.100.11`), PTR kaydı adresten ada (`192.168.100.11 → master0.ocp.lab.example.com`) çözer. PTR kayıtları ters bölgede (reverse zone) durur; `192.168.100.0/24` için bölge adı `100.168.192.in-addr.arpa`'dır (adresin ilk üç baytı ters sırada). `dig master0.ocp.lab.example.com` ileri, `dig -x 192.168.100.11` ters sorgudur.
- **Joker kayıt (wildcard).** `*.apps.ocp.lab.example.com` tek kaydı, `apps` altındaki **her** adı (`console-openshift-console.apps…`, `uygulamam.apps…`) aynı adrese çözer. OpenShift'te her `Route` bu alanda bir ad alır; joker kayıt olmadan her uygulama için ayrı kayıt girmeniz gerekirdi.
- **Bölge dosyası ve seri numarası.** BIND bir bölgenin kayıtlarını bir metin dosyasından okur. Dosyanın başındaki SOA kaydındaki **seri numarası** her değişiklikte artırılır; artırılmazsa ikincil sunucular ve önbellekler değişikliği görmez. Kursta `YYYYMMDDnn` biçimi kullanılır.
- **Özyineleme (recursion) ve yönlendirici (forwarder).** Helper DNS'i yalnızca `lab.example.com` alanının **yetkili** sunucusudur. Node'lar `quay.io` gibi dış adları da aynı sunucuya sorar; helper bunları bir üst çözücüye (forwarder) iletir ve yanıtı döndürür.
- **Katman 4 yük dengeleme.** Yük dengeleyici TCP bağlantısını içeriğine bakmadan bir arka uca (backend) iletir. TLS'i açmaz; sertifika arka uçtaki API sunucusunun veya router'ın sertifikasıdır. Bir arka ucun sağlıklı olup olmadığını **sağlık kontrolü** (health check) belirler: belirli aralıklarla bağlanır ya da bir HTTP yolu (`/readyz`) ister; art arda başarısız olan arka uç havuzdan çıkar.
- **Zaman ve sertifika.** TLS sertifikalarının bir başlangıç ve bitiş zamanı vardır. Saati birkaç dakika geride olan bir node, yeni üretilmiş bir sertifikayı "henüz geçerli değil" diye reddeder; etcd üyeleri arasındaki saat farkı da kümeyi kararsızlaştırır. Bu yüzden her node aynı zaman kaynağına (NTP) bağlanır.
- **M16'dan hatırlatma:** Control plane node'ları (kurulum dosyalarında `master`) etcd ve API sunucusunu taşır; üç üyeli etcd bir üyenin kaybına dayanır. Worker (compute) node'ları uygulamaları çalıştırır. Router Pod'ları varsayılan olarak worker'larda, compact cluster'da control plane'de çalışır.

## 4. Terimler

M16'da tanımlanan terimler (IPI, UPI, Agent-based Installer, rendezvous host, Assisted Installer, discovery ISO, SNO, compact, VIP, `api-int`, joker kayıt, CSR, machine config server) burada tekrar edilmez. Bu modülde yeni geçen terimler (Teknoloji Önizlemesi, systemd ek dosyası, zengin kural, ağ ad alanı) `docs/glossary.md` sözlüğüne eklenmiştir.

| Terim | Açıklama |
|---|---|
| yardımcı sunucu (helper, bastion) | Cluster dışındaki RHEL 10 makinesi. DNS, NTP, HTTP dosya sunumu ve (V2'de) yük dengeleyici burada çalışır; `openshift-install` ve `oc` buradan kullanılır |
| makine ağı (machine network) | Node'ların gerçek IP adreslerinin bulunduğu ağ (`networking.machineNetwork`); kursta `192.168.100.0/24` |
| port matrisi (port matrix) | Hangi makinenin hangi makineye hangi port ve protokolle ulaşması gerektiğini gösteren tablo; güvenlik duvarı kurallarının girdisi |
| kullanıcı yönetimli yük dengeleyici (user-managed load balancer) | API ve Ingress trafiğini node'lara dağıtan, sizin kurup işlettiğiniz dış yük dengeleyici; kursta helper'daki HAProxy |
| keepalived | VIP'yi sağlıklı bir node'a taşıyan servis; `platform: baremetal` varyantında cluster'ın içinde çalışır |
| agent ISO (agent image) | `openshift-install agent create image` çıktısı (`agent.x86_64.iso`); kurulum yapılandırmasını, Assisted discovery ajanını ve Assisted Service'i taşıyan geçici açılış görüntüsü. Pull secret içerir; sırdır |
| Assisted Service (`assisted-service`) | Host'ların kaydolduğu, gereksinimleri doğrulayan ve kurulumu başlatan servis. Agent-based kurulumda yalnızca rendezvous host'ta, Assisted Installer'da Red Hat'in bulut hizmetinde çalışır |
| ajan konsol uygulaması (agent console application, TUI) | Agent ISO'su açılınca ekranda çalışan, release image'ın çekilebildiğini denetleyen ve gerekirse ağ ayarını düzeltmeye izin veren metin arayüzü |
| NMState | Ağ yapılandırmasını bildirimsel YAML ile tanımlayan araç ve biçim. `agent-config.yaml` içindeki `networkConfig` NMState biçimindedir; ISO'yu üreten makinede `nmstatectl` gerekir |
| kök disk ipucu (root device hint) | RHCOS'un hangi diske yazılacağını seçen ölçütler (`rootDeviceHints`: `deviceName`, `serialNumber`, `wwn`, `minSizeGigabytes` …) |
| Redfish | BMC'lerle HTTPS üzerinden konuşmak için standart API; IPMI'nin modern karşılığı. İki node + fencing topolojisinde fencing adresi Redfish olmak zorundadır |
| ağdan açılış (Preboot Execution Environment, PXE) | Makinenin diski veya ISO'su olmadan, ağ kartının DHCP ve TFTP ile bir açılış programı indirip çalıştırması |
| iPXE | PXE'nin gelişmiş açık kaynak sürümü; açılış dosyalarını HTTP ile indirebilir ve betik çalıştırabilir. libvirt sanal makinelerinin ağ kartı ROM'u iPXE'dir |
| TFTP (Trivial File Transfer Protocol) | PXE istemcilerinin ilk açılış programını indirdiği basit dosya aktarım protokolü (UDP 69) |
| DHCP rezervasyonu (DHCP reservation, static lease) | DHCP sunucusunun belirli bir MAC adresine her zaman aynı IP'yi ve host adını vermesi |
| ön kontrol (preflight check) | Kurulumu başlatmadan önce her bağımlılığın (DNS, NTP, LB, HTTP, dosyalar) ölçülmesi; kursta `scripts/m18/preflight-baremetal.sh` |
| PXE dosyaları (boot artifacts) | `openshift-install agent create pxe-files` çıktısı: `vmlinuz`, `initrd`, `rootfs` ve isteğe bağlı iPXE betiği |
| asgari ISO (minimal ISO) | `minimalISO: true` ile üretilen, rootfs'u içermeyen ve açılışta ağdan indiren küçük agent ISO'su |
| `agent-gather` | Başarısız bir Agent-based kurulumda rendezvous host'tan teşhis paketi toplayan komut |
| devir kaydı (handover record) | Kurulum sonunda işletim ekibine verilen belge: sürüm, topoloji, adresler, kimlik bilgilerinin nerede saklandığı, doğrulama sonuçları, açık riskler |
| ikinci gün node ekleme (`oc adm node-image`) | Kurulmuş bir cluster'a yeni worker eklemek için ISO üreten ve eklemeyi izleyen `oc` alt komutu |

## 5. Konu Anlatımı

### 5.1 Bare metal referans mimarisi ve donanım (S1)

**Sorun:** Bulutta "üç control plane, iki worker" demek yeterlidir; installer gerisini halleder. Veri merkezinde ise her makinenin bir rafı, bir kablosu, bir MAC adresi, bir diski ve bir IP'si vardır; installer bunların hiçbirini bilmez. Kurulum, bu bilgilerin doğru ve eksiksiz bir **plana** dökülmesiyle başlar.

**Kursun referans mimarisi** (diyagram: [`architecture.md` D10](architecture.md#2-bare-metal-referans-mimarisi-d10)):

- Tek bir L2 ağ segmenti (`192.168.100.0/24`, makine ağı); ağ geçidi `192.168.100.1`.
- Helper `192.168.100.10`: DNS, NTP, httpd (8080), HAProxy (6443, 22623, 80, 443).
- Üç control plane: `master0..2` → `.11–.13`; `master0` aynı zamanda **rendezvous host**'tur.
- İki worker: `worker0..1` → `.21–.22`.
- İsteğe bağlı BMC ağı (uzaktan güç, konsol, sanal medya).
- Node'lar internete çıkar (imajları `quay.io` ve `registry.redhat.io`'dan çeker); çıkamıyorsa kurulum bağlantısızdır (5.12).

Bütün örnek değerler tek bir dosyadan gelir: [`labs/files/common/cluster.env.example`](labs/files/common/cluster.env.example). Helper dosyaları, `install-config`/`agent-config` örnekleri ve `scripts/m18/` betikleri bu planı kullanır. Kendi planınızı `cluster.env` adıyla kopyalarsınız; bu dosya `.gitignore` ile repodan dışarıda tutulur.

**Donanım asgarileri** (`installation-minimum-resource-requirements.adoc`, iki dalda aynı):

| Rol | CPU | RAM | Disk | IOPS |
|---|---|---|---|---|
| Control plane | 4 | 16 GB | 100 GB | 300 |
| Compute (worker) | 2 | 8 GB | 100 GB | 300 |
| Bootstrap (yalnızca UPI) | 4 | 16 GB | 100 GB | 300 |

Agent-based Installer belgesi her node için **8 vCPU / 16 GB / 120 GB** önerir (`understanding-agent-install.adoc`); SNO 4 vCPU ile de kurulabilir ama belge bunun iş yüklerine "çok az pay" bıraktığını söyler. Bare metal'de 1 CPU, eş zamanlı çoklu iş parçacığı (SMT, Hyper-Threading) kapalıyken bir fiziksel çekirdektir. etcd diskinin 99. yüzdelik fsync gecikmesi **10 ms**'nin altında olmalıdır; control plane'de dönen disk (HDD) kullanılmaz.

**Topoloji hesabı** (kursun iki yolu):

| Topoloji | Makine | Asgari toplam | ABI önerisiyle |
|---|---|---|---|
| HA 3 + 2 | 5 + helper | 16 vCPU, 64 GB RAM, 500 GB disk | 40 vCPU, 80 GB, 600 GB |
| Compact 3 | 3 + helper | 12 vCPU, 48 GB, 300 GB | 24 vCPU, 48 GB, 360 GB |

Hesap ENV-08 Faz A.2'dekiyle aynıdır; helper için resmî bir asgari yoktur (kursun tahmini: 2 vCPU, 4 GB, 50 GB).

**Envanterde mutlaka bulunması gerekenler:** her sunucu için rol, ad, IP, kurulum ağ kartının **MAC adresi** ve RHCOS'taki adı, kök diskin **kalıcı tanımı** (`/dev/disk/by-path/…`, seri numarası veya WWN), CPU mimari düzeyi, BMC adresi (varsa), önyükleme sırası (önce disk, sonra ISO). MAC adresi önemlidir çünkü agent ISO'su bir makineyi `agent-config.yaml`'daki kaydıyla (ad, rol, statik IP) **MAC üzerinden** eşleştirir.

> **Uyarı — CPU mimari düzeyi:** 5.0 belgesi RHCOS 10.2 için x86-64-v2 derken aynı daldaki başka bir modül RHEL 10 için x86-64-v3 der; çelişki çözülmedi. Sunucularınızın x86-64-v3'ü desteklediğinden emin olun (ENV-08 Faz A.4); sanal makinelerde `--cpu host-passthrough` kullanın.

LAB-18-01 bu planı bir çalışma sayfasıyla çıkarır.

### 5.2 Helper servisleri ve DNS kayıt düzeni (S2)

**Sorun:** Installer bare metal'de altyapı kurmaz; ama node'ların ilk açılıştan itibaren adlara, zamana ve bazen dosyalara ihtiyacı vardır. Bu servisleri kim verir?

**Cevap: helper.** Kursta tek bir RHEL 10 makinesi dört servisi birden taşır (diyagram ve port matrisi: [`architecture.md` D11](architecture.md#3-helper-servis-haritası-ve-port-matrisi-d11)):

| Servis | Paket / birim | Port | Ne için | Lab |
|---|---|---|---|---|
| DNS | `bind` / `named` (alternatif `dnsmasq`) | 53 UDP+TCP | `api`, `api-int`, `*.apps`, node A + PTR; dış adlar için özyineleme | [`LAB-18-02`](labs/LAB-18-02-helper-dns-bind.md) |
| NTP | `chrony` / `chronyd` | 123 UDP | Node'ların ortak zaman kaynağı | [`LAB-18-03`](labs/LAB-18-03-helper-ntp-http-firewalld-selinux.md) |
| HTTP | `httpd` | 8080 TCP | UPI'de Ignition dosyaları, PXE'de açılış dosyaları, BMC sanal medyası için ISO | LAB-18-03 |
| Yük dengeleyici | `haproxy` | 6443, 22623, 80, 443 TCP | API ve Ingress (V2) | [`LAB-18-04`](labs/LAB-18-04-helper-haproxy-load-balancer.md) |
| DHCP/PXE (isteğe bağlı) | `dnsmasq` | 67 UDP, 69 UDP | Adres rezervasyonu, ağdan açılış | [`LAB-18-05`](labs/LAB-18-05-dhcp-pxe-dnsmasq.md) |

httpd neden 80'de değil de 8080'de? Çünkü aynı helper'da HAProxy 80 ve 443'ü Ingress için tutar. Aynı nedenle helper'a `mod_ssl` kurulmaz: onun `ssl.conf` dosyası 443'ü dinler.

**DNS kayıt düzeni** (`agent-install-dns-none.adoc`, `installation-dns-user-infra.adoc`; diyagram: [D12](architecture.md#4-dns-kayıt-düzeni-d12)):

| Kayıt | Tür | V2 hedefi | Kim çözer |
|---|---|---|---|
| `api.ocp.lab.example.com` | A + PTR | `192.168.100.10` (HAProxy) | Dış istemciler ve bütün node'lar |
| `api-int.ocp.lab.example.com` | A + PTR | `192.168.100.10` | Bütün node'lar |
| `*.apps.ocp.lab.example.com` | A (joker) | `192.168.100.10` | Dış istemciler ve bütün node'lar |
| `master0..2.ocp.lab.example.com` | A + PTR | `.11–.13` | Node'lar |
| `worker0..1.ocp.lab.example.com` | A + PTR | `.21–.22` | Node'lar |
| `bootstrap.ocp.lab.example.com` | A + PTR | `.19` | Yalnızca UPI, kurulum süresince |

Üç kuralı ezberleyin:

1. **PTR kayıtları süs değildir.** Belge, RHCOS'un host adını DHCP vermiyorsa **ters DNS'ten** aldığını ve sertifika imzalama isteklerinin (CSR) bu adlarla üretildiğini söyler. Yanlış PTR, node'un `localhost` ya da başka bir node'un adıyla açılmasına ve CSR'ların tutmamasına yol açar. Belge ayrıca host adlarını DHCP ile vermeyi önerir; Agent-based'de `agent-config.yaml`'daki `hostname` alanı DHCP'yi ve ters DNS'i geçersiz kılar.
2. **API sunucusu worker adlarını çözebilmelidir.** Çözemezse `oc logs` ve `oc exec` gibi API üzerinden node'a giden çağrılar başarısız olur.
3. **etcd için SRV kaydı gerekmez** (4.4'ten beri). Eski blog yazılarında görürseniz atlayın. Joker kayıt için PTR gerekmez.

Kursun örnek BIND dosyaları [`labs/files/lab-18-02/`](labs/files/lab-18-02/) altındadır: `named.conf`, `forward.zone`, `reverse.zone` ve tek dosyalık alternatif `dnsmasq-dns.conf`. İkisinden **yalnızca biri** çalışır; ikisi de helper adresindeki 53. portu ister.

**Zaman:** Helper bir üst kaynağa (internet havuzu, kurum NTP'si, Google Cloud'da meta veri sunucusu) eşzamanlanır ve makine ağına zaman sunar (`allow 192.168.100.0/24`). Üst kaynağa ulaşılamasa bile `local stratum 10` satırı sayesinde sunmaya devam eder. Node'lara bu kaynak `agent-config.yaml`'daki `additionalNTPSources` ile verilir; belge bu listenin node'ların başka yollarla (DHCP gibi) öğrendiği kaynaklara **eklendiğini** söyler. OpenShift varsayılan olarak genel bir NTP havuzu kullanır; bağlantısız sahada yerel NTP zorunludur.

**Güvenlik duvarı ve SELinux:** Helper'ın portları `firewall-cmd --permanent` ile açılır ve `--reload` ile etkinleştirilir ([`labs/files/lab-18-03/firewalld-services.txt`](labs/files/lab-18-03/firewalld-services.txt)). SELinux **enforcing** kalır: HAProxy için belgelenmiş ayar `setsebool -P haproxy_connect_any=1`'dir; httpd için dosya bağlamları `restorecon` ile düzeltilir. "SELinux'u kapatınca çalıştı" bir çözüm değil, bir teşhis ipucudur.

> **İpucu — Ortama göre değişen tek şey üst çözücüdür:** Örnek dosyalar `ENV-07 (tek host)` düzenine göre yazıldı (üst çözücü libvirt'in `192.168.100.1` adresi). `crc-host`'ta libvirt DNS'i kapalıdır; üst çözücü VM'in kendi çözücüsüdür (Google Cloud'da meta veri sunucusu). `ENV-08`'de sahanızın DNS sunucusudur. LAB-18-02 bu farkı tek bir `sed` ile ele alır.

### 5.3 Yük dengeleme: VIP ↔ HAProxy ve ön kontrol (S3)

**Sorun:** Üç control plane'in her birinde bir API sunucusu çalışır. İstemciler hangisine bağlanacak? Biri kapanırsa ne olacak? Aynı soru router Pod'ları için de geçerlidir.

**İki cevap vardır** (diyagram: [D14](architecture.md#6-v1-vip--v2-haproxy-d14)):

| | V1 — `platform: baremetal` + VIP | V2 — kullanıcı yönetimli yük dengeleyici (kursun ana yolu) |
|---|---|---|
| Nasıl çalışır | Cluster, `apiVIPs` ve `ingressVIPs` adreslerini kendi içinde keepalived ile sağlıklı bir node'a taşır | Helper'daki HAProxy, 6443/22623'ü control plane'e, 443/80'i router node'larına dağıtır |
| `install-config.yaml` | `platform.baremetal.apiVIPs`, `ingressVIPs` (Agent-based ön doğrulaması bu ikisini zorunlu tutar) | `platform: none: {}` (veya `baremetal` + `loadBalancer.type: UserManaged`) |
| DNS | `api`, `api-int` → API VIP; `*.apps` → Ingress VIP | Üçü de HAProxy adresi |
| Ağ şartı | VIP'ler `machineNetwork` içinde, node'larla aynı L2'de, boş adres | Node'lar helper'a ulaşabilmeli |
| Tek arıza noktası | Yok | Helper (lab için kabul edilir; üretimde yedekli yük dengeleyici) |
| Kurs dosyası | `lab-18-08/install-config.ha-vip.yaml` | `lab-18-08/install-config.ha.yaml` |

Neden V2 ana yol? Çünkü helper'ı gerçekten kullanır, UPI ile aynı mantıktır (5.10), her ortamda (tek host dahil) prova edilebilir ve yük dengeleyicinin ne yaptığını gözünüzle görmenizi sağlar. V1 ise üretimde daha az parça demektir; iki VIP ve aynı L2 yeterlidir.

> **Uyarı:** Tekil `apiVIP` ve `ingressVIP` alanları 4.21'den beri kullanımdan kaldırılmıştır; 4.22 ve 5.0'da çoğul biçimi kullanın. `platform: none` ile SNO kuruyorsanız yük dengeleyici **gerekmez**: üç ad da node'un adresine çözülür (`agent-install-load-balancing-none.adoc`).

**Resmî yük dengeleyici gereksinimleri** (`agent-install-load-balancing-none.adoc`, iki dalda aynı):

- **API:** Yalnızca katman 4 (ham TCP, SSL passthrough veya SNI'lı SSL bridge). Durumsuz algoritma; **oturum kalıcılığı yapılandırılmaz**. 6443 (iç + dış) → control plane, sağlık kontrolü `/readyz`; 22623 (yalnız iç) → control plane. API sunucusu `/readyz`'i kapattıktan sonra en geç **30 saniye** içinde havuzdan çıkarılmalıdır; belge 5 veya 10 saniyede bir yoklama, 2 başarıda sağlıklı, 3 başarısızlıkta sağlıksız değerlerini "iyi denenmiş" diye verir.
- **Ingress:** Katman 4; bağlantı veya oturum tabanlı kalıcılık önerilir. 443 ve 80 → router Pod'larını çalıştıran node'lar (varsayılan worker); compact cluster'da control plane node'ları.
- **Agent-based'e özgü:** Kurulumun keşif ve bootstrap aşamasında bütün host'lardan rendezvous host'a **TCP 8090** açık olmalıdır (Assisted Service API'si). Bu trafik yük dengeleyiciden geçmez; kurulum bitince port kapanır.
- Yük dengeleyiciyi bir RHEL makinesinde çalıştırıyorsanız o makinenin RHEL aboneliği ayrıca gerekir.

Kursun HAProxy dosyası ([`labs/files/lab-18-04/haproxy.cfg`](labs/files/lab-18-04/haproxy.cfg)) bu kuralları `mode tcp`, `balance roundrobin` (API), `balance source` (Ingress), `option httpchk` + `GET /readyz` ve `inter 10s fall 3 rise 2` ile uygular; yalnızca helper'ın kendisinden erişilen bir istatistik sayfası (`127.0.0.1:9000`) ekler.

> **Not — Kurulumdan önce bütün arka uçlar `DOWN` görünür.** Bu bir hata değildir: henüz node yoktur. HAProxy'nin portu dinlediğini (`ss -ltnp`) ve bağlantıyı kabul ettiğini görmek, arka ucun sağlıklı olduğunu kanıtlamaz. LAB-18-04, helper üzerinde ayrı bir ağ ad alanında (network namespace) **sahte bir arka uç** çalıştırarak bir sunucunun `DOWN`'dan `UP`'a geçişini gösterir.

**Ön kontrol (preflight):** Kurulumu başlatmadan her bağımlılığı ölçmek, kurulum ortasında saatlerce beklemekten iyidir. `scripts/m18/` altındaki betikler salt okunurdur, hiçbir şeyi değiştirmez:

| Betik | Ne ölçer |
|---|---|
| `verify-dns.sh` | `api`, `api-int`, rastgele bir `*.apps` adı, her node için A ve PTR, dış ad özyinelemesi |
| `verify-lb.sh` | 6443/22623/443/80 portları; `--local` ile HAProxy servisi, yapılandırma, SELinux boolean'ı, güvenlik duvarı, istatistik sayfası; `--readyz` ile kurulum sonrası API ve Console |
| `verify-ntp.sh` | Sunucudan zaman farkı (`chronyd -Q`, saati değiştirmez); `--local` ile chrony sunucu ayarı |
| `preflight-baremetal.sh` | Hepsini çalıştırır; ayrıca HTTP sunucusu, Ignition dosyalarının sunulan kopyası, kurulum dizininin statik kontrolü (yer tutucular, adlar, `AgentConfig` `apiVersion`, `rendezvousIP`, Podman ağıyla çakışma, dizinin git dışında olması, izinler), boş IP kontrolü |

Çıkış kodu `0` hata yok (uyarı olabilir), `1` en az bir kontrol başarısız, `2` kullanım hatasıdır. LAB-18-06 bu betiği kasıtlı hatalarla çalıştırır.

### 5.4 Agent-based Installer: dosyalar ve ISO (S4)

**Sorun:** UPI'de bootstrap makinesini kurar, Ignition dosyalarını HTTP ile sunar, her makinede `coreos-installer` çalıştırır ve CSR'ları elle onaylarsınız. Bu adımları otomatikleştirip yine de **internete bağımlı olmayan** bir yol var mı?

**Cevap: Agent-based Installer (ABI).** Belgeye göre ABI, Assisted Installer'ın avantajlarını bağlantısız ortamlara taşır: `openshift-install agent create image`, verdiğiniz girdilerden **geçici bir ISO** üretir; ISO hem Assisted discovery ajanını hem Assisted Service'i taşır. Bütün makineler bu ISO'dan açılır; Assisted Service yalnızca bir tanesinde (rendezvous host) çalışır (`understanding-agent-install.adoc`).

**İki girdi dosyası:**

| Dosya | `apiVersion` / `kind` | Ne söyler | Kurs örneği |
|---|---|---|---|
| `install-config.yaml` | `v1` | **Cluster:** ad, temel alan, ağlar, platform, makine sayıları, pull secret, SSH anahtarı | `lab-18-07/install-config.sno.yaml`, `lab-18-08/install-config.ha.yaml` |
| `agent-config.yaml` | `v1beta1` / `AgentConfig` | **Host'lar:** `rendezvousIP`, her host'un adı, rolü, MAC adresi, kök diski, statik ağı; ek NTP kaynakları | `lab-18-07/agent-config.sno.yaml`, `lab-18-08/agent-config.ha.yaml` |

`AgentConfig` parametre tablosu güncel sürümü **`v1beta1`** diye verir ve installer kaynak kodu da bu sürümü kullanır; belgedeki bazı örnekler hâlâ `v1alpha1` gösterir. Derste `v1beta1` yazılır.

Bilinmesi gereken kurallar (`agent-configuration-parameters.adoc`, `installation-bare-metal-agent-installer-config-yaml.adoc`, `validations-before-agent-iso-creation.adoc`; iki dalda aynı):

- `controlPlane.replicas` etcd üye sayısıdır ve açacağınız control plane makine sayısına **eşit** olmalıdır. `compute[0].replicas`, installer'ın kurulumu başlatmadan önce **keşfetmeyi beklediği** worker sayısıdır; tam o kadar worker'ı ISO ile açarsınız.
- SNO için `platform: none` **zorunludur**; çok node'da `baremetal`, `vsphere` veya `none` kullanılabilir. `none`'da `networkType` `OVNKubernetes` olmalıdır.
- `agent-config.yaml`'daki `metadata.name` **yok sayılır**; cluster adı `install-config.yaml`'dan gelir. Kurs dosyaları yine de ikisini aynı yazar (okunabilirlik için).
- `hosts` listesindeki kayıt sayısı `controlPlane.replicas + compute.replicas` toplamını aşamaz. Her arayüzün MAC adresi tanımlı ve benzersiz olmalı; `role` yalnızca `master` veya `worker` olabilir (iki node + arbiter topolojisinin kendi belgesine bakın). `rendezvousIP` bir `master` host'una ait olmalıdır.
- `hosts[].interfaces[].name` aygıtın gerçek adıyla aynı olmak zorunda değildir; eşleştirme MAC ile yapılır.
- `machineNetwork`, Podman'ın varsayılan köprü ağı `10.88.0.0/16` ile **çakışmamalıdır**; çakışırsa kurulum başarısız olur.
- ISO'yu üreten makinede `nmstatectl` bulunmalıdır; installer `networkConfig` bloklarını onunla denetler.

**Komutlar** (`openshift/installer`, `release-4.22` ve `release-5.0`; belge modülleri iki dalda aynı):

| Komut | Ne yapar |
|---|---|
| `openshift-install agent create image --dir <dizin>` | İki dosyayı okur, doğrular, **tüketir** ve `agent.x86_64.iso` üretir; aynı dizinde `auth/` (kubeconfig, `kubeadmin` parolası) da oluşur |
| `openshift-install agent create pxe-files --dir <dizin>` | ISO yerine `boot-artifacts/` altında `agent.x86_64-vmlinuz`, `-initrd.img`, `-rootfs.img` ve isteğe bağlı `agent.x86_64.ipxe` üretir (5.10, LAB-18-05) |
| `openshift-install agent create cluster-manifests --dir <dizin>` | İki dosyadan Assisted Service'in iç nesnelerini (ZTP manifest'leri) üretir; ileri kullanım |
| `openshift-install agent wait-for bootstrap-complete --dir <dizin> --log-level=info` | Rendezvous host'un yeniden başlayıp control plane'in ayağa kalkmasını bekler |
| `openshift-install agent wait-for install-complete --dir <dizin>` | Bütün ClusterOperator'lar hazır olana kadar bekler; sonunda Console adresini ve `kubeconfig` yolunu yazar |

> **Uyarı — Dosyalar tüketilir, ISO sırdır:** `agent create image` iki girdi dosyasını siler; önce yedek alın (yedek de pull secret içerir). ISO, pull secret'ı ve cluster sertifikalarını taşır; repoya, paylaşımlı bir diske veya `evidence/` dizinine konmaz. Ignition sertifikalarının 24 saat kuralı UPI için belgelidir (5.6); agent ISO'sunun kullanım penceresi hedef sürüm için **doğrulanmalı**. ISO'yu kuruluma başlayacağınız oturumda üretin.

**ISO'yu makineye ulaştırma:** sanal makinede CD olarak takılır; fiziksel sunucuda BMC sanal medyası veya USB ile. USB'den açacaksanız belge, `syslinux` paketindeki `isohybrid --uefi agent.x86_64.iso` ile ISO'ya önyükleme kaydı eklemenizi söyler. Ağdan açılış için PXE dosyaları kullanılır.

**4.22 ile 5.0 arasındaki fark:** Komutlar, dosya biçimleri ve kurallar aynıdır. Fark, node'ların açıldığı işletim sistemidir: 4.22'nin varsayılanı RHCOS 9.8 (`rhel-9`), 5.0'ın varsayılanı RHCOS 10.2 (`rhel-10`). Hangi sürümü kuracağınızı **hangi `openshift-install` programını çalıştırdığınız** belirler.

LAB-18-07 bu dosyaların en küçük hâliyle (tek host) ISO üretir ve kurar.

### 5.5 Agent akışının içi: rendezvous host ve Assisted Service (S5)

**Sorun:** M16'da bootstrap'ın "geçici iskele" olduğunu gördünüz. Agent-based kurulumda ayrı bir bootstrap makinesi yoktur. İskele nerede kurulur?

**Cevap: control plane host'larından birinde.** Belgedeki akış (`understanding-agent-install.adoc`; diyagram: [D13](architecture.md#5-agent-based-akış-d13)):

1. Bütün makineler aynı ISO'dan açılır. Her biri ağını `agent-config.yaml`'daki NMState bloğuna göre (MAC eşleşmesiyle) kurar.
2. IP'si `rendezvousIP` olan host kendini **node 0** ilan eder ve Assisted Service'i başlatır. ISO'daki birimlerin adları bunu anlatır: `node-zero.service` ("Assisted Service'in çalışacağı node 0'ı belirle"), `assisted-service.service` (Assisted Service container'ı), `agent.service` (her host'taki keşif ajanı), `start-cluster-installation.service` (`openshift/installer`, `data/data/agent/systemd/units/`, iki dalda aynı).
3. Her host'un ajanı rendezvous host'a **TCP 8090** üzerinden kaydolur, donanımını bildirir ve talimat alır. Assisted Service bütün host'ların gereksinimleri karşıladığını (CPU, bellek, disk, ağ, saat) doğrular. Beklenen sayıda host (`controlPlane.replicas + compute.replicas`) gelince kurulumu tetikler.
4. Bütün node'ların diskine RHCOS yazılır. Rendezvous host **dışındaki** node'lar yeniden başlar ve cluster kurulumunu başlatır.
5. Rendezvous host bu sırada bootstrap rolünü üstlenir. Diğer control plane'ler ayağa kalkınca o da yeniden başlar ve cluster'a katılır. Bootstrap tamamlanmıştır; kurulumun geri kalanı CVO'nun işidir.

**Ekranda ne görürsünüz?** ISO açılınca konsolda **ajan konsol uygulaması** (TUI) çalışır: release image'ın bu host'tan çekilebildiğini denetler. Denetim geçerse bir süre sonra kendiliğinden kapanır ve kurulum sürer; geçmezse hata nedenini gösterir ve NetworkManager arayüzüyle ağ ayarını düzeltmenize izin verir. Belgeye göre TUI ile etkileşime girerseniz (ör. ağ ekranını açarsanız) kurulumun sürmesi için **elle çıkmanız** gerekir; ağ sorunu algılarsa kurulum siz onaylayana kadar bekler.

**Bekleme sırasında ne yapılır?** İki terminal açın: birinde `agent wait-for bootstrap-complete`, diğerinde rendezvous host'a `ssh core@<rendezvous-ip>` (ISO, `install-config.yaml`'daki SSH anahtarını taşır) ve `sudo journalctl -u assisted-service -f` ile servisin kaydını izleyin. Rendezvous host yeniden başlayıp diskten açıldıktan sonra bu birimler artık yoktur; bundan sonra cluster'ı `oc` ile izlersiniz.

> **Not — SNO'da her şey tek makinededir:** Tek node hem rendezvous host'tur hem tek control plane'dir; kendi üzerinde bootstrap yapar ("bootstrap-in-place"). Akış aynıdır, yalnızca "diğer node'lar" adımı boştur.

### 5.6 Sertifikalar, CSR ve kubeconfig (S6)

**Kurulumun ürettiği kimlikler:** `agent create image` (ABI) veya `create ignition-configs` (UPI) çalıştığında kurulum dizininde `auth/kubeconfig` (cluster-admin yetkili `system:admin` kimliği, sertifika tabanlı) ve `auth/kubeadmin-password` (geçici `kubeadmin` kullanıcısının parolası) oluşur. İkisi de cluster'ın anahtarıdır: bir parola kasasında saklanır, repoya, sohbete, ekran görüntüsüne girmez. `kubeadmin`, gerçek bir kimlik sağlayıcısı yapılandırıldıktan sonra (M10, M31) kaldırılır; parola `.openshift_install.log` dosyasına da yazıldığı için log dosyası da sır sayılır (5.12).

**Sertifika imzalama istekleri (CSR):** Her node'un kubelet'i iki sertifika ister: API'ye bağlanmak için bir **istemci** sertifikası ve API'nin ona bağlanması için bir **sunucu** (serving) sertifikası. İstekler `oc get csr` listesinde görünür ve onaylanınca imzalanır.

- **Agent-based ve Assisted:** Kurulum sırasındaki CSR'ları ajan onaylar; siz yalnızca sonucu doğrularsınız (`oc get csr` boş veya hepsi `Approved,Issued`).
- **UPI:** Belgedeki akışta önce bekleyen **istemci** CSR'larını, sonra **sunucu** CSR'larını `oc adm certificate approve` ile onaylarsınız; makineler eklendikten sonra belgenin verdiği süre içinde (bir saat) onaylanmazsa işlem yinelenir (5.10).
- **İkinci gün node ekleme:** `oc adm node-image monitor`, bekleyen CSR'ları gösterir; ters DNS kaydı yoksa CSR denetimini atlar (5.8).

**24 saat kuralı** (`installation-process-details.adoc`): Installer'ın ürettiği Ignition dosyalarındaki sertifikalar 24 saat sonra dolar ve o anda yenilenir. Belge, Ignition dosyalarını üretildikten sonraki **12 saat içinde** kullanmanızı önerir; çünkü 24 saatlik sertifika kurulumdan 16–22 saat sonra döner ve bu döngü kurulumla çakışırsa kurulum başarısız olabilir. Cluster bu ilk yenilemeden önce kapatılır ve 24 saatten sonra açılırsa sertifikalar kendiliğinden kurtarılır, ama bekleyen `node-bootstrapper` CSR'larının elle onaylanması gerekir. Pratik sonuç: **yeni kurduğunuz cluster'ı ilk gün kapatmayın**; dosyaları yarın kullanacaksanız bugün üretmeyin.

> **Uyarı — Saat:** Sertifika hatalarının (`x509: certificate has expired or is not yet valid`) en sık kaynağı yanlış saattir. Bir sertifikanın gerçekten dolduğuna karar vermeden önce node'un ve helper'ın saatine bakın (`chronyc tracking`, `timedatectl`).

### 5.7 Çok node: NMState ile statik ağ, kök disk ipuçları, BMC (S7)

**Statik ağ (NMState):** Sahada DHCP yoksa (veya kullanılmak istenmiyorsa) her host'un ağı `agent-config.yaml` içinde tanımlanır. Kursun örneği (`agent-config.ha.yaml`, `master0`):

```yaml
hosts:
  - hostname: master0
    role: master
    interfaces:
      - name: enp1s0
        macAddress: "52:54:00:00:64:11"   # eşleştirme anahtarı
    rootDeviceHints:
      deviceName: /dev/vda                # sanal makine; fiziksel sunucuda /dev/disk/by-path/...
    networkConfig:                        # NMState biçimi
      interfaces:
        - name: enp1s0
          type: ethernet
          state: up
          mac-address: "52:54:00:00:64:11"
          ipv4:
            enabled: true
            dhcp: false
            address:
              - ip: 192.168.100.11
                prefix-length: 24
      dns-resolver:
        config:
          server:
            - 192.168.100.10              # helper DNS
      routes:
        config:
          - destination: 0.0.0.0/0
            next-hop-address: 192.168.100.1
            next-hop-interface: enp1s0
            table-id: 254
```

**Açıklama:** `interfaces` tablosu (ad + MAC) `networkConfig` varsa **zorunludur** ve oradaki eşleşmelerle tutmalıdır. `dns-resolver` node'un kullanacağı DNS'tir; helper'ı gösterir. `routes` varsayılan ağ geçidini verir; `next-hop-address` arayüzün alt ağında olmalıdır. NMState aynı biçimde bağlama (bond), VLAN ve SR-IOV da tanımlayabilir; belgenin ayrı örnekleri vardır. DHCP kullanılıyorsa `networkConfig` boş bırakılabilir ama `rendezvousIP` yine yazılmalıdır.

**Kök disk ipuçları** (`agent-install-ipi-install-root-device-hints.adoc`): Installer diskleri keşif sırasıyla inceler ve ipuçlarının **hepsine** uyan ilk diski seçer. Alanlar: `deviceName` (ör. `/dev/vda` veya `/dev/disk/by-path/…`; belge kalıcı `by-path` bağlantısını önerir), `hctl`, `model`, `vendor`, `serialNumber`, `minSizeGigabytes`, `wwn`, `rotational`. `deviceName`, `serialNumber` ve `wwn` birebir eşleşmelidir; `model` ve `vendor` alt dize olabilir. WWN satıcı uzantıları desteklenmez. Fiziksel sunucuda `/dev/sda` gibi adlar açılıştan açılışa değişebilir; yanlış disk seçimi veri diskini siler.

> **Uyarı — Yıkıcı adım:** ISO ile açılan her makine seçilen diske RHCOS yazar ve o diskteki her şeyi siler. Fiziksel sahada kök disk ipucunu ve sunucu etiketlerini kurulum gününden önce iki kez kontrol edin (ENV-08 Faz A.3, F).

**BMC ve Redfish:** BMC, sunucunun işletim sisteminden bağımsız yönetim kartıdır (Dell iDRAC, HPE iLO vb.): uzaktan güç, konsol ve sanal medya sağlar. Agent-based `platform: none` (kursun ana yolu) BMC **istemez**; BMC yalnızca ISO'yu uzaktan takmak ve konsolu izlemek için kolaylıktır. Agent-based belgesindeki `platform: baremetal` örneği yalnızca VIP'leri içerir, BMC bilgisi içermez; BMC'nin bu yolda isteğe bağlı olduğu kesin ifadeyle **doğrulanmalı**. Installer tarafından sağlanan bare metal (IPI) ise sunucuları BMC üzerinden açar. İki node + fencing (TNF) topolojisinde fencing için tam iki Redfish kimlik bilgisi zorunludur; IPMI adresleri reddedilir.

### 5.8 Compact ↔ 3+N; ikinci gün worker ekleme (S8)

**Compact cluster** (diyagram: [D15](architecture.md#7-compact--3n-d15)): Üç control plane, worker yok (`compute[0].replicas: 0`). Control plane node'ları iş yükü de çalıştırır (`mastersSchedulable`), router Pod'ları da onlardadır; bu yüzden HAProxy'nin 443/80 havuzu `master0..2`'yi göstermelidir (`haproxy.cfg` içindeki yorumlu "Compact 3-node" satırları). Kurs dosyaları: `lab-18-09/install-config.compact.yaml`, `agent-config.compact.yaml`. Fark yalnızca iki satırdır, ama sonucu büyüktür:

| | Compact 3 | HA 3 + N |
|---|---|---|
| Makine | 3 | 3 + N (kursta N = 2) |
| İş yükü nerede | Control plane'de | Worker'larda |
| Ingress hedefi | `master0..2` | `worker0..N` |
| Kaynak yalıtımı | Uygulamalar etcd ve API ile aynı node'da | Ayrı |
| Ne zaman | Küçük saha, kenar (edge), 3 sunucu | Genel amaçlı üretim |

UPI'de 1 worker desteklenmez: 0 (compact) veya en az 2. Agent-based belgesinin topoloji tablosu ise compact için "3 control plane, 0 veya 1 compute" listeler ve HA için 3–5 control plane ve 2 veya daha fazla worker önerir. Bir kuralı kullanırken hangi yöntemin belgesinden geldiğine bakın; kurs compact labında 0 compute kullanır.

**İkinci gün worker ekleme** (`nodes/nodes/nodes-nodes-adding-node-iso.adoc`, iki dalda var): Kurulum yönteminden bağımsız olarak, kurum içi bir cluster'a `oc` ile ISO üretip worker ekleyebilirsiniz:

- `oc adm node-image create` yeni node(lar) için bir ISO üretir. İsterseniz her node'u statik ağıyla ayrıntılı tanımlarsınız, isterseniz yalnızca MAC adresini verirsiniz; verilmeyen ayarlar hedef cluster'dan alınır. Doğru release image'ı çekebilmek için geçerli bir pull secret gerekir.
- `oc adm node-image monitor --ip-addresses <adresler>` eklemeyi izler ve bekleyen CSR'ları gösterir.
- Desteklenen platformlar: `baremetal`, `vsphere`, `nutanix`, `none`. Node eklendikten sonra `Machine` veya `BareMetalHost` nesnesi **kendiliğinden oluşmaz**.

Yeni node'un DNS A ve PTR kayıtlarını, HAProxy Ingress havuzunu (worker ise) ve güvenlik duvarını eklemeyi unutmayın. LAB-18-12 bu akışı uygular.

### 5.9 Assisted Installer ve karşılaştırma (S9)

**Assisted Installer** Red Hat Hybrid Cloud Console'da (`https://console.redhat.com/openshift/assisted-installer/clusters/~new`) çalışan bir kurulum hizmetidir. Akış: konsolda cluster'ı tanımlarsınız (ad, alan, sürüm, topoloji); konsol bir **discovery ISO** üretir; makineleri bu ISO ile açarsınız; host'lar konsola kaydolur ve konsol her host için doğrulamaları (donanım, ağ, disk, saat) gösterir; rolleri ve ağı seçip kurulumu başlatırsınız; sonunda `kubeconfig`'i ve `kubeadmin` parolasını konsoldan indirirsiniz.

Agent-based ile aynı motoru kullanır (Assisted Service); fark, **servisin nerede çalıştığıdır**: Assisted Installer'da Red Hat'in bulutunda, Agent-based'de rendezvous host'ta. Bu yüzden Assisted Installer SaaS'ı bağlantısız sahada kullanılamaz. Kurum içinde çalışan Assisted Service (multicluster engine ve Infrastructure Operator ile) ise bir yönetim cluster'ı gerektirir.

`openshift/assisted-service` deposunun 2026-12-07 tarihli varsayılan donanım tablosu control plane için 4 çekirdek / 16 GiB / 100 GB, worker için 2 / 8 / 100 ve 10 ms disk hızı eşiği verir; varsayılan release image listesi 4.22.24 ve 5.0.3'ü içerir. **Doğrulanamayanlar:** SaaS hizmetinin 5.0'ı sunup sunmadığı (API erişimi kimlik doğrulaması istedi), hizmetin ücret durumu ve güncel ürün belgesi (docs.redhat.com erişim engeli). Konsoldaki "kullanıcı yönetimli ağ" seçeneğinin `platform: none` karşılığı olduğu da **doğrulanmalı**. LAB-18-10 bu turu yapar ve gördüklerinizi kayda geçirir.

**Üç yolun karşılaştırması** (ayrıntı: [T6](architecture.md#9-t6--agent-based--assisted--upi)):

| | Agent-based | Assisted (SaaS) | UPI |
|---|---|---|---|
| Arayüz | Komut satırı + iki YAML | Web konsolu | Komut satırı + elle adımlar |
| Assisted Service | Rendezvous host'ta | Red Hat bulutunda | Yok |
| Bootstrap | Rendezvous host üstlenir | Bir host üstlenir | Ayrı geçici makine |
| İnternet | Gerekmez (mirror ile) | Gerekir | Gerekmez (mirror ile) |
| Host doğrulaması | ISO'da ve Assisted Service'te | Konsolda görsel | Yok (sizin ön kontrolünüz) |
| CSR onayı | Ajan | Ajan | Siz |
| Tekrarlanabilirlik | Yüksek (dosyalar sürüm kontrolünde, sırlar hariç) | Orta (tıklama) | Yüksek ama uzun |

### 5.10 UPI referans akışı ve ağdan açılış (S10)

**UPI bare metal akışı** (research §6; `installing/installing_bare_metal/upi/`; diyagram: [D16](architecture.md#8-upi-akışı-bootstrap-node-d16)). Bu kursta plan düzeyinde öğretilir (LAB-18-14); amacı, Agent-based'in neyi otomatikleştirdiğini görmektir:

1. `openshift-install create manifests` → `manifests/cluster-scheduler-02-config.yml` içinde `mastersSchedulable: false` olduğunu doğrulayın (3 + N). Compact (0 compute) cluster'da bu değer `true` kalır. Bare metal UPI belgesinde control plane `Machine` veya compute `MachineSet` manifest'lerini silme adımı **yoktur**; o adım vSphere ve Nutanix gibi platformlara özgüdür.
2. `openshift-install create ignition-configs` → `bootstrap.ign`, `master.ign`, `worker.ign`, `auth/kubeconfig`, `auth/kubeadmin-password`.
3. Ignition dosyalarını helper'daki httpd'den sunun; `curl` ve `sha512sum` ile doğrulayın (`preflight-baremetal.sh --ignition`).
4. Her makineyi RHCOS canlı ISO'suyla açıp `sudo coreos-installer install --ignition-url=http://<helper>:8080/ocp/<rol>.ign <disk>` çalıştırın; ISO adresi `openshift-install coreos print-stream-json` çıktısındadır. Önce bootstrap, sonra control plane, sonra worker'lar.
5. `openshift-install wait-for bootstrap-complete` → ardından bootstrap'ı HAProxy havuzundan ve DNS'ten çıkarıp kapatın (`haproxy.cfg` içindeki yorumlu `bootstrap` satırları).
6. `oc get csr` → bekleyen istemci, sonra sunucu CSR'larını `oc adm certificate approve` ile onaylayın.
7. `openshift-install wait-for install-complete`. Bu komut son satırlarından birinde `kubeadmin` parolasını **açık metin** olarak yazar ve aynı satırı `.openshift_install.log` dosyasına da kaydeder (bkz. 5.12 ve 9. Güvenlik). Hata durumunda `openshift-install gather bootstrap --dir <dizin> --bootstrap <adres> --master <adres>`.

Ignition dosyalarını üretildikten sonra 12 saat içinde kullanın; sertifikalar 24 saat sonra yenilenir ve bu yenileme kurulumla çakışırsa kurulum başarısız olabilir (5.6). `preflight-baremetal.sh --ignition` 12 saatten eski dosya için uyarı verir. En az bir geçici bootstrap + 3 control plane + en az 2 compute gerekir (compact'ta 0 compute).

**Ağdan açılış (PXE/iPXE):** ISO takmanın uygun olmadığı sahalarda (onlarca sunucu, sanal medya yok) makineler ağdan açılır. Akış: makine ağ kartıyla DHCP ister → DHCP sunucusu bir IP ve "şu dosyayla açıl" yanıtı verir → istemci ilk programı TFTP ile (klasik PXE) veya HTTP ile (iPXE) indirir → çekirdek (`vmlinuz`), `initrd` ve `rootfs` indirilir → RHCOS canlı ortamı açılır. Agent-based'de bu dosyaları `openshift-install agent create pxe-files` üretir; iPXE betiği kullanılacaksa dosyaların konduğu adres `agent-config.yaml`'daki `bootArtifactsBaseURL` ile aynı olmalıdır (`pxe-assets-ocp-agent.adoc`). UPI'de `coreos print-stream-json` çıktısındaki `kernel`, `initramfs`, `rootfs` dosyaları kullanılır; QCOW2 imajları bu kurulum türü için desteklenmez.

> **Uyarı — İki DHCP sunucusu bir ağı bozar:** Sahada zaten bir DHCP sunucusu varsa helper'da ikincisini açmayın; ağ ekibiyle rezervasyon ve PXE seçeneklerini o sunucuda tanımlayın. LAB-18-05 bu yüzden yalnızca izole bir libvirt ağında yapılır.

### 5.11 Kurulum sonrası doğrulama ve devir (S11)

`wait-for install-complete` "Install complete!" dediğinde iş bitmez; cluster'ın gerçekten sağlıklı olduğunu kanıtlar ve işletim ekibine devredersiniz. Kontrol listesi (`scripts/m18/cluster-validate.sh` bunların çoğunu salt okunur olarak yapar):

| Kontrol | Komut | Beklenen |
|---|---|---|
| Kimlik ve API | `oc whoami`, `oc whoami --show-server` | `system:admin`, `https://api.ocp.lab.example.com:6443` |
| Sürüm | `oc get clusterversion` | `AVAILABLE=True`, `PROGRESSING=False`, istenen sürüm |
| Node'lar | `oc get nodes -o wide` | Hepsi `Ready`; adlar ve IP'ler plana uygun; rol sayıları doğru |
| Operator'lar | `oc get clusteroperators` | Hepsi `True / False / False` |
| Machine config | `oc get machineconfigpools` | `UPDATED=True`, `DEGRADED=False` |
| CSR | `oc get csr` | Bekleyen (`Pending`) yok |
| Yük dengeleyici | `scripts/m18/verify-lb.sh --readyz` | `/readyz` 200; Console Route yanıt veriyor |
| Saat | `oc debug node/<ad> -- chroot /host chronyc sources` | Helper kaynak olarak görünüyor |

```bash
export KUBECONFIG=~/ocp-install/ocp/auth/kubeconfig
~/openshift/scripts/m18/cluster-validate.sh --masters 3 --workers 2
```

**Açıklama:** `KUBECONFIG` değişkeni `oc`'a hangi kimlik dosyasını kullanacağını söyler; burada kurulum dizinindeki cluster-admin kimliğidir. Betik yalnızca okur; bekleyen CSR bulursa onaylamaz, onaylama komutunu yazar. Compact için `--workers 0`, SNO için `--masters 1 --workers 0`.

**Devir kaydı** (mini projenin parçası): sürüm ve kanal; topoloji ve ağ varyantı; adres planı (sır içermeyen); DNS ve yük dengeleyicinin sahibi; kimlik bilgilerinin **nerede** saklandığı (kendisi değil); kurulum dizininin yedeği (dizinin tamamı kasada; `.openshift_install.log` parolayı içerir); doğrulama çıktısı (temizlenmiş); bilinen riskler (ör. helper tek arıza noktası, deneme aboneliğinin bitiş tarihi); ilk 24 saat kuralı ve bir sonraki adımlar (kimlik sağlayıcısı, `kubeadmin`'in kaldırılması, etcd yedeği). LAB-18-11 bu kaydı hazırlar.

### 5.12 Kurulum teşhisi ve bağlantısız kurulumun ek gerekleri (S12)

**Teşhisin altın kuralı:** Önce altyapı, sonra cluster. Kurulum hatalarının büyük kısmı DNS, saat, yük dengeleyici veya ağdan gelir; bunlar ön kontrol betiğiyle dakikalar içinde ölçülür.

**Agent-based kurulumda log toplama** (`installing-ocp-agent-gather-log.adoc`, iki dalda aynı):

1. `openshift-install --dir <dizin> agent wait-for bootstrap-complete --log-level=debug` çıktısını kaydedin. Tipik hata: `Bootstrap failed to complete: … context deadline exceeded`.
2. Bootstrap ilerlemiyorsa rendezvous host'tan teşhis paketi alın: `ssh core@<node-ip> agent-gather -O >agent-gather.tar.xz`. Bazı host'lar kaydolamıyorsa paketi her host'tan almak yardımcı olur.
3. Bootstrap tamamlandı ama kurulum bitmiyorsa: `agent wait-for install-complete --log-level=debug`; ardından `export KUBECONFIG=<dizin>/auth/kubeconfig`, `oc adm must-gather` ve çıkan dizinin `tar cvaf must-gather.tar.gz <dizin>` ile arşivlenmesi.
4. Destek kaydına kurulum dizinini **olduğu gibi eklemeyin.** `auth/` dizinini tamamen çıkarın ve `.openshift_install.log` dosyasının yalnızca **parolası maskelenmiş bir kopyasını** paylaşın. `wait-for install-complete` ve `agent wait-for install-complete` komutları `kubeadmin` parolasını hem terminale hem bu log dosyasına açık metin olarak yazar; bu davranışı kapatan bir seçenek yoktur (`--skip-password-print` yalnızca `create cluster` komutunda vardır).

```bash
cd ~/ocp-install/ocp
sed -E 's/(password: )"[^"]*"/\1"<REDACTED>"/' .openshift_install.log >openshift_install.masked.log
grep -c 'password: "<REDACTED>"' openshift_install.masked.log
```

**Açıklama:** `sed -E` genişletilmiş düzenli ifade kullanır; `password: "..."` kalıbındaki tırnak içini `<REDACTED>` ile değiştirir ve sonucu yeni bir dosyaya yazar (asıl log değişmez). `grep -c` maskelenen satır sayısını verir; kurulum tamamlandıysa en az 1 olmalıdır. Paylaşmadan önce maskelenmiş kopyayı bir kez gözle de kontrol edin. Kurulum dizininin kendisi (`auth/` hariç olsa bile) sürüm kontrolüne veya destek paketine girmez.

**Belirti → ilk şüpheli:**

| Belirti | İlk şüpheli | Bakılacak yer |
|---|---|---|
| TUI'de release image çekme denetimi kırmızı | DNS, ağ geçidi, internet/proxy, pull secret | TUI "Check Errors"; `dig @192.168.100.10 quay.io` |
| Host'lar rendezvous host'a kaydolmuyor | TCP 8090 engelli, yanlış `rendezvousIP`, MAC eşleşmesi tutmadı | `ssh core@<host>`, `journalctl -u agent`; `agent-config.yaml` |
| Node `localhost` adıyla açıldı | PTR yok veya yanlış; `hostname` alanı boş | `dig -x <ip>`; `agent-config.yaml` `hostname` |
| `bootstrap-complete` zaman aşımı | `api-int` çözülmüyor, 22623/6443 havuzu yanlış, saat farkı | `verify-dns.sh`, `verify-lb.sh --local`, `chronyc tracking` |
| Console açılmıyor ama `oc` çalışıyor | `*.apps` kaydı veya Ingress havuzu (compact'ta hedef CP olmalı) | `dig foo.apps…`; HAProxy istatistik sayfası |
| `x509: certificate … not yet valid` | Saat | `timedatectl`, `chronyc sources` |
| Kurulum yavaş, etcd uyarıları | Disk gecikmesi, iç içe sanallaştırma | Disk türü; `etcd` Pod logları |

LAB-18-13 bu belirtilerin üçünü (yanlış PTR, kapalı arka uç, saat kayması) helper'da üretir ve teşhis ettirir. Kursun runbook'ları RB-001 (kurulum teşhisi) ve RB-002 bu modülün çıktılarını girdi olarak kullanır.

**Bağlantısız kurulumun ek gerekleri** (M16 5.7'den devam; LAB-18-15):

- Release ve Operator image'larını iç ağdaki bir **mirror registry**'ye kopyalamak: `oc-mirror` (v2). Eski `oc adm release mirror` 4.21'den beri kullanımdan kaldırılmıştır.
- `install-config.yaml`'a mirror registry sertifikası (`additionalTrustBundle`) ve image kaynak eşlemesi (`imageDigestSources`; eski `imageContentSources` alanı kullanımdan kaldırılmıştır). Bu alanlar yalnızca mirror registry kullanıldığında zorunludur.
- Yerel NTP (genel havuza erişim yoktur), yerel DNS üst çözücüsü, helper'ın `verify-dns.sh --offline` ile denetlenmesi.
- Agent-based Installer bu ortam için tasarlanmıştır; belgedeki temel örnek bağlantısız bir SNO'dur. Assisted Installer SaaS bağlantısız sahada kullanılamaz.
- Mirror registry için ayrıca disk, sertifika ve bakım gerekir; kursun sınırlı uygulaması `ENV-12` ortamındadır (komutlar **doğrulanmalı**). LAB-18-15'te kullanılan "mirror registry for Red Hat OpenShift" 3.0.0 **Teknoloji Önizlemesidir** (Technology Preview); desteklenen GA hattı 2.0.x'tir.

## 6. Mimari

Bu modülün bütün diyagramları ve tabloları [`architecture.md`](architecture.md) dosyasındadır:

- **D10** bare metal referans mimarisi: helper, 3 control plane, N worker, ağlar, BMC (5.1)
- **D11** helper servis haritası ve port matrisi (5.2)
- **D12** DNS kayıt düzeni: ileri ve ters bölge (5.2)
- **D13** Agent-based akış: rendezvous host, Assisted Service, yeniden başlatmalar, birleşme (5.5)
- **D14** V1 VIP ↔ V2 HAProxy (5.3)
- **D15** compact ↔ 3+N (5.8)
- **D16** UPI akışı: bootstrap node (5.10)
- **D17** `ENV-07 (tek host)` libvirt yerleşimi (ortam)
- **T6** Agent-based ↔ Assisted ↔ UPI (5.9)

Üç kurulum modülünün ortak başvurusu (D0 karar ağacı, D1 kurulum sırası, T1 sorumluluk matrisi, T2 topoloji × kaynak): [`docs/architecture/installation-overview.md`](../../docs/architecture/installation-overview.md).

**En kısa özet (tahtaya çizilecek):**

```text
                     ┌──────────── helper 192.168.100.10 (RHEL 10) ────────────┐
 oc / tarayıcı ────► │ DNS :53   NTP :123   httpd :8080   HAProxy :6443 :22623 :80 :443 │
                     └───────┬───────────────────────────────┬─────────────────┘
                     api / api-int                       *.apps
                             ▼                               ▼
          master0 (.11, rendezvous) · master1 (.12) · master2 (.13)    worker0 (.21) · worker1 (.22)
                 ▲ kurulum sırasında herkes → master0 :8090 (Assisted Service)

install-config.yaml (cluster) + agent-config.yaml (host'lar) ─► agent create image ─► agent.x86_64.iso
   ─► 5 makine ISO'dan açılır ─► master0 node 0 olur ─► diğerleri diske yazılıp yeniden başlar
   ─► master0 en son yeniden başlar ─► bootstrap-complete ─► CVO ─► install-complete
```

## 7. Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu

| Yapılandırma | Destek durumu | Kaynak / not |
|---|---|---|
| Fiziksel sunucularda Agent-based, Assisted veya UPI kurulum (`ENV-08`) | Desteklenen (abonelik veya değerlendirme ile) | `installing-preparing-supported-installation-methods-reference.adoc` |
| Agent-based platformları | `baremetal`, `vsphere`, `nutanix`, `external`, `none` | `understanding-agent-install.adoc` |
| Agent-based topolojileri | SNO, compact 3, HA (3–5 control plane + worker), iki node + arbiter; TNF yalnızca `baremetal`/`external`/`none` | Aynı; arbiter ve TNF 4.22 ve 5.0'da GA |
| SNO + `platform: none` | Zorunlu; yük dengeleyici gerekmez | `installation-bare-metal-agent-installer-config-yaml.adoc`, `agent-install-load-balancing-none.adoc` |
| `platform: baremetal` (Agent-based) | `apiVIPs` ve `ingressVIPs` zorunlu | `validations-before-agent-iso-creation.adoc` |
| Tekil `apiVIP` / `ingressVIP` | Kullanımdan kaldırıldı (4.21+) | Sürüm notları |
| UPI'de 1 compute | Desteklenmez (0 veya ≥ 2) | UPI bare metal belgesi |
| Ignition dosyalarını 24 saatten sonra kullanmak | Başarısız olur; 12 saat içinde kullanın | `installation-process-details.adoc` |
| `machineNetwork` içinde `10.88.0.0/16` | Kurulum başarısız olur | `agent-install-networking.adoc` |
| KVM sanal makinelerinde `platform: none` (`ENV-07 (tek host)`) | **Lab amaçlı — desteklenmiyor.** Belge, desteklenen bir sanallaştırma platformu dışında `platform: none` ile yapılan kurulumları "test edilmemiş platformlar" (untested platforms) kapsamında sayar ve kurmadan önce ilgili makaleyi okumanızı ister. Üretimde kullanılmaz | `understanding-agent-install.adoc` (untested platforms notu) |
| Bulut VM'i içinde iç içe sanallaştırmayla SNO veya çok node (`ENV-04 (GCP VM)`, `ENV-07` bulut host) | **Deneysel — desteklenmiyor** | ENV-04, ENV-07 kılavuzları |
| Helper'da SELinux'u kapatmak | Kursta yasak; belge boolean kullanır | `agent-install-load-balancing-none.adoc` |
| Assisted Installer SaaS ile bağlantısız kurulum | Mümkün değil | `installation-process.adoc` |
| Mirror registry for Red Hat OpenShift 3.0.0 (LAB-18-15) | **Teknoloji Önizlemesi** (Technology Preview); üretim SLA'sı yok. Desteklenen GA hattı 2.0.x'tir (bayrakları farklıdır) | `mirror-registry-release-notes-3-0.adoc`, `disconnected/installing-mirroring-creating-registry.adoc` |
| Assisted Installer SaaS'ta OpenShift 5.0 | **doğrulanmalı** | `openshift/assisted-service` (varsayılan listede 5.0.3) |
| İkinci gün `oc adm node-image` | `baremetal`, `vsphere`, `nutanix`, `none` | `nodes-nodes-adding-node-iso.adoc` |

**Sürüm uyumu** (`versions.yaml`, `mirror.openshift.com`, 2026-12-08):

| Bileşen | 4.22 yolu | 5.0 yolu |
|---|---|---|
| OpenShift (son z-sürümü) | 4.22.24, Kubernetes 1.35.10 | 5.0.3, Kubernetes 1.36.6 |
| `openshift-install`, `oc` | `mirror.openshift.com/pub/openshift-v4/clients/ocp/4.22.24/` | `…/ocp/5.0.3/` |
| Node işletim sistemi (varsayılan) | RHCOS 9.8 (`rhel-9`) | RHCOS 10.2 (`rhel-10`) |
| `install-config.yaml` / `AgentConfig` | `v1` / `v1beta1` | `v1` / `v1beta1` |
| Agent-based komutları ve kuralları | Aynı | Aynı |
| DNS, yük dengeleme, port gereksinimleri | Aynı | Aynı |
| Helper işletim sistemi (kurs kararı) | RHEL 10 | RHEL 10 |

> **Not:** 5.0'da RHCOS 9.x kullanımdan kaldırılmıştır (5.3'te çıkarılması planlanıyor); aynı cluster'da 9.x ve 10.2 node'larının karışık çalışması desteklenmez. 4.22'de ikinci gün eklediğiniz worker'lar cluster'ın kendi RHCOS akışını kullanır.

## 8. Uygulamalı Çalışma (lab haritası)

"Prova" sütunu, labın bugün kursun `crc-host` VM'inde (GCP, RHEL 10.3, n2-standard-8) çalıştırılıp çalıştırılamayacağını gösterir. "VM provası 2026-12-08" notu, labın helper kısmının o tarihte bu VM'de (node'lar yerine ağ ad alanı içindeki sahte servislerle) çalıştırıldığını söyler; bu bir `FUNCTIONALLY_VERIFIED` durumu değildir, labların durumu `DOCUMENTED`'dır. **Ç** = çekirdek yol, **İ** = isteğe bağlı.

| Lab | Başlık | Süre | Tür | Ortam | Yetki | Prova |
|---|---|---|---|---|---|---|
| [`LAB-18-01`](labs/LAB-18-01-installation-plan-worksheet.md) Ç | Kurulum planı: düğüm envanteri, IP/DNS planı, port matrisi çalışma sayfası | 45 dk | rehberli | Kâğıt (+ herhangi bir Linux) | — | Evet |
| [`LAB-18-02`](labs/LAB-18-02-helper-dns-bind.md) Ç | Helper: DNS (BIND; `dnsmasq` alternatifi) — `api`, `api-int`, `*.apps`, node A/PTR | 60 dk | rehberli | RHEL 10 helper | `sudo` | Evet · VM provası 2026-12-08: geçti |
| [`LAB-18-03`](labs/LAB-18-03-helper-ntp-http-firewalld-selinux.md) Ç | Helper: chrony NTP sunucusu, httpd dosya sunumu, firewalld ve SELinux ayarları | 40 dk | rehberli | RHEL 10 helper | `sudo` | Evet · VM provası 2026-12-08: geçti |
| [`LAB-18-04`](labs/LAB-18-04-helper-haproxy-load-balancer.md) Ç | Helper: HAProxy (6443, 22623, 80, 443), istatistik sayfası, sahte arka uçla doğrulama | 50 dk | rehberli | RHEL 10 helper | `sudo` | Evet (`crc stop` sonrası) · VM provası 2026-12-08: geçti |
| [`LAB-18-05`](labs/LAB-18-05-dhcp-pxe-dnsmasq.md) İ | DHCP ve PXE: `dnsmasq` ile adres rezervasyonu ve ağdan açılış | 45 dk | rehberli | İzole libvirt ağı; `ENV-08` (koşullu) | `sudo` | Kısmi (yalnızca libvirt ağında) · VM provası 2026-12-08: kısmen (dosyalar ve DHCP teklifleri; gerçek PXE açılışı yok) |
| [`LAB-18-06`](labs/LAB-18-06-preflight-checks.md) Ç | Ön kontrol: `preflight-baremetal.sh` ile doğrulama; kasıtlı hataları bulma | 30 dk | rehberli + mini teşhis | RHEL 10 helper | `sudo` | Evet · VM provası 2026-12-08: geçti |
| [`LAB-18-07`](labs/LAB-18-07-agent-based-sno-bridge.md) Ç | Köprü: Agent-based Installer ile SNO (libvirt guest) | 120 dk (bekleme ~60) | rehberli | `ENV-04 (GCP VM)` | `sudo` + cluster-admin | Kısmi (ISO üretimi: pull secret sonrası; açılış: VM boyutu doğrulanmalı) |
| [`LAB-18-08`](labs/LAB-18-08-agent-based-ha-install.md) Ç | 3 control plane + 2 worker: Agent-based kurulum | 180 dk (bekleme ~75) | rehberli | `ENV-08`; `ENV-07 (tek host)` | `sudo` + cluster-admin | Hayır (dosya ve ISO üretimi kısmi) |
| [`LAB-18-09`](labs/LAB-18-09-compact-three-node-variant.md) İ | Compact 3 node varyantı: fark dosyaları ve kurulum | 120 dk | rehberli | `ENV-08`; `ENV-07` | `sudo` + cluster-admin | Hayır |
| [`LAB-18-10`](labs/LAB-18-10-assisted-installer.md) İ | Assisted Installer (Hybrid Cloud Console) ile kurulum | 150 dk | rehberli | `ENV-08`; `ENV-07 (tek host)` | Red Hat hesabı + `sudo` | Kısmi (konsol turu, ISO indirmeye kadar) |
| [`LAB-18-11`](labs/LAB-18-11-post-install-validation-handover.md) Ç | Kurulum sonrası doğrulama ve devir: node, ClusterOperator, MCP, CSR, kimlik bilgisi saklama | 45 dk | rehberli | Kurulu herhangi bir cluster | cluster-admin | Kısmi (OpenShift Local üzerinde) |
| [`LAB-18-12`](labs/LAB-18-12-day2-add-worker-csr.md) İ | İkinci gün (day 2): worker ekleme ve CSR onayı | 60 dk | rehberli | `ENV-08`; `ENV-07` | cluster-admin | Hayır |
| [`LAB-18-13`](labs/LAB-18-13-broken-helper-install-diagnosis-challenge.md) Ç | Challenge: bozuk helper (yanlış PTR, kapalı arka uç, saat kayması) ve kurulum teşhisi | 60 dk | challenge | RHEL 10 helper (+ kayıtlı kanıt) | `sudo` | Kısmi (helper kısmı evet) · VM provası 2026-12-08: Bölüm A geçti (Kart 3A hariç) |
| [`LAB-18-14`](labs/LAB-18-14-upi-reference-tour.md) İ | UPI bare metal referans turu: Ignition üretimi, bootstrap akışı, CSR (plan düzeyi) | 60 dk | plan düzeyi | İş istasyonu | Normal kullanıcı | Kısmi (Ignition üretimi; dosyalar sır — saklanmaz) |
| [`LAB-18-15`](labs/LAB-18-15-disconnected-oc-mirror-subset.md) İ | Disconnected alt kümesi: mirror registry ve `oc-mirror` (plan düzeyi; sınırlı uygulama ENV-12) | 60 dk | plan düzeyi | `ENV-12` | `sudo` | Kısmi (doğrulanmalı) |

**Süreler:** çekirdek labların toplamı 630 dk, isteğe bağlı labların toplamı 495 dk; süreler tahminidir.

**Öğrenci başına ortam:**

- LAB-18-01: kâğıt veya Markdown.
- LAB-18-02..06, 13: öğrencinin **kendi** RHEL 10 makinesi (kursta kendi `crc-host` VM'i). Helper labları paylaşımlı bir makinede yapılmaz; her öğrenci 53, 123, 6443 gibi portları kendi makinesinde kullanır.
- LAB-18-07: öğrenci başına bir `crc-host` (ENV-04). Ücretsiz deneme kotası büyütmeye izin vermeyebilir (ENV-04 kılavuzu).
- LAB-18-08..10, 12: eğitmenin kurduğu tek `ENV-08` veya `ENV-07 (tek host)` ortamı; öğrenciler kurulumu izler, sonrasında kendi namespace'lerinde kota ile çalışır. Ortamı olmayan sınıfta sahibin kayıtlı kanıtı (`evidence/`) izletilir.
- LAB-18-11: kurulu herhangi bir cluster; OpenShift Local'da kısmen.

**Sıra:** 5.1 → LAB-18-01 → 5.2 → LAB-18-02, 03 → 5.3 → LAB-18-04, (05), 06 → 5.4 → LAB-18-07 başlar; ISO açılınca 5.5–5.6 okunur → 5.7 → LAB-18-08 başlar; bekleme sırasında 5.8–5.10 → LAB-18-11 → 5.12 → LAB-18-13 → isteğe bağlı lablar → mini proje.

## 9. Günlük Operasyon, Güvenlik, Maliyet, Performans, Yüksek Erişilebilirlik, Yedekleme

### Günlük operasyon

- **Kurulum dizinini saklayın.** `~/ocp-install/<cluster>/` cluster'ın "doğum belgesi"dir: `.openshift_install.log` (teşhis; **`kubeadmin` parolasını açık metin içerir**), `auth/` (ilk kimlikler), yedek alınmış `install-config.yaml` ve `agent-config.yaml`. Dizinin tamamı sır sayılır ve kasaya (şifreli yedek) gider; dizin her zaman repo **dışındadır**. Sürüm kontrolüne yalnızca elle hazırlanmış, yer tutuculu (`<PULL_SECRET>` gibi) YAML şablonları girer; kurulum dizininden dosya kopyalanmaz. Kurulum biter bitmez `chmod 700` dizine, `chmod 600` log dosyasına uygulanır (LAB-18-07 Adım 4, LAB-18-08 Adım 5).
- **Helper bir üretim servisidir.** DNS veya HAProxy kapanırsa cluster'a erişim kesilir (V2). Helper'ın yeniden başlamada servislerini açtığını (`systemctl is-enabled named chronyd httpd haproxy`) ve yapılandırma dosyalarının yedeğini kontrol edin.
- **Değişiklik disiplini.** Bölge dosyasına kayıt eklerken seri numarasını artırın, `named-checkzone` ile denetleyin, `rndc reload` ile yükleyin; HAProxy'de denetim geçmeden `reload` yapmayın: `sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK && sudo systemctl reload haproxy`. Karar çıkış koduna göre verilir; HAProxy 3.0 geçerli dosyada hiçbir şey yazmaz, bu yüzden `CONFIG-OK` satırını görmeden devam etmeyin.

### Güvenlik

- **Sır sayılan dosyalar:** pull secret, `install-config.yaml` (pull secret içerir) ve yedeği, `agent.x86_64.iso`, PXE dosyaları (`boot-artifacts/`), Ignition dosyaları, `auth/kubeconfig`, `auth/kubeadmin-password`, `.openshift_install.log` (`wait-for install-complete` satırı `kubeadmin` parolasını içerir), BMC parolaları, SSH özel anahtarları. Hiçbiri repoya, ekran görüntüsüne, sohbet kanalına veya `evidence/` dizinine girmez. Kanıt kaydederken gerçek IP, alan adı, MAC ve seri numarası maskelenir.
- **22623 dışarıya açılmaz.** Machine config server, node'ların yapılandırmasını sunar. Helper'da bu portu yalnızca makine ağına açmak için kaynak adresi makine ağı olan bir zengin kural (rich rule) kullanılır (`firewalld-services.txt` içindeki isteğe bağlı sıkılaştırma). Makine ağını başka bir bölgeye kaynak (source) olarak bağlamayın: kaynak bağlaması arayüz bağlamasından önce gelir ve node'ların **bütün** trafiği o bölgeye geçer; DNS, NTP ve HTTP kesilir (2026-12-08 VM provasında gözlendi).
- **Helper DNS'i açık çözücü olmamalı.** `allow-query` ve `allow-recursion` yalnızca makine ağını kapsar; helper'ın 53. portu internete açılmaz.
- **httpd yalnızca makine ağına hizmet eder** (`Require ip 192.168.100.0/24`). Ignition dosyaları yalnızca node'lar açılırken sunulur ve kurulumdan sonra silinir.
- **SELinux enforcing kalır.** Sorunu `ausearch -m avc -ts recent` ile okuyun; boolean (`setsebool -P`) ve bağlamla (`restorecon`, `semanage fcontext`) çözün.
- **`kubeadmin` geçicidir;** kimlik sağlayıcısı (M10, M31) yapılandırılıp bir kullanıcıya `cluster-admin` verildikten sonra `oc delete secret kubeadmin -n kube-system` ile kaldırılır (LAB-18-11 devir kaydının "sonraki adımlar" maddesi). Parola log dosyasında da durduğu için bu adım, log dosyasının yanlışlıkla paylaşılma riskini de kapatır.

### Maliyet

- Helper labları ücretsiz yazılımla yapılır; maliyet, çalıştığı makinedir (`crc-host` saatlik ücretlenir; durdurun).
- `ENV-04 (GCP VM)` ve `ENV-07 (tek host)` bulut seçenekleri saatlik ücretlidir; SSD veri diskleri VM dururken de ücretlenir. Ücretli her adım ortam kılavuzunda **Uyarı (maliyet)** kutusuyla işaretlidir.
- `ENV-08`: donanım, elektrik, ağ ekipmanı; OpenShift aboneliği veya 60 günlük değerlendirme; helper için RHEL aboneliği. Bu modül fiyat vermez.

### Performans

- etcd diski: p99 fsync ≤ 10 ms; control plane'de SSD/NVMe.
- İç içe sanallaştırma (bulut VM içinde libvirt) performansı düşürür; Google Cloud CPU ağırlıklı işlerde %10 veya daha fazla kayıp belirtir. Kurulum ve etcd zaman aşımlarının ilk nedenlerinden biridir.
- Agent-based önerisi 8 vCPU / 16 GB / 120 GB'tır; asgarinin altına inen node'lar Assisted Service doğrulamasında reddedilebilir.

### Yüksek erişilebilirlik

- HA cluster (3 control plane) bir control plane'in kaybına dayanır; compact da öyle, ama uygulamalar aynı node'larda olduğu için kayıp hem platformu hem iş yükünü etkiler. SNO'da yüksek erişilebilirlik yoktur.
- V2'de helper (DNS + HAProxy) **tek arıza noktasıdır**. Üretimde iki yük dengeleyici (ör. keepalived ile kendi VIP'leri) ve kurumsal DNS kullanılır; ya da V1 (cluster içi VIP) seçilir.

### Yedekleme

- Kurulum dizini ve helper yapılandırma dosyaları (bölge dosyaları, `haproxy.cfg`, `chrony.conf`, httpd ayarı) yedeklenir; sırlar ayrı kasada.
- etcd yedeği ve felaket kurtarma M35'tedir; ilk etcd yedeğini kurulumun hemen ardından almak devir kaydının "sonraki adımlar" maddesidir.

## 10. Otomasyon

- **Önce elle.** Helper servisleri LAB-18-02..05'te tek tek, her komutu açıklanarak kurulur. Aynı işi yapan otomasyon (`scripts/m18/helper-setup.sh`, plan dosyasında öngörüldü) ancak elle yapılan kurulumdan **sonra** verilir; bu betik henüz yoktur.
- **Doğrulama betikleri** (`scripts/m18/`; bash, İngilizce çıktı, salt okunur): `verify-dns.sh`, `verify-lb.sh`, `verify-ntp.sh`, `preflight-baremetal.sh`, `cluster-validate.sh` ve ortak kütüphane `lib-m18.sh`. Hepsi `cluster.env` planını okur (çalıştırmaz); `--help` her birinin seçeneklerini yazar. Statik doğrulama ve fonksiyonel test durumu `scripts/README.md`'de izlenir.
- **Kurulumun kendisi zaten bir otomasyondur:** `agent create image` + `agent wait-for install-complete`. İki YAML dosyası (sırlar yer tutucuyla) sürüm kontrolünde tutulabilir; aynı dosyalardan tekrar tekrar aynı cluster üretilir. Fabrika veya şube gibi çok sayıda SNO kuran kurumlar bunu şablonla (her saha için yalnızca ad, IP ve MAC değişir) yapar.
- **Ansible:** Helper'ın kurulumu (paketler, dosyalar, servisler, güvenlik duvarı, SELinux) Ansible'a çok uygundur; M27'de bu labların Ansible karşılığı yazılır.
- **İkinci gün:** `oc adm node-image create` ile node ekleme de dosya tabanlıdır ve otomatikleştirilebilir (LAB-18-12).

## 11. Sık Karşılaşılan Sorunlar ve Sorun Giderme

| Belirti | Olası neden | Teşhis komutu | Çözüm |
|---|---|---|---|
| `named` açılmıyor | Bölge dosyasında sözdizimi hatası, yanlış izin veya SELinux bağlamı | `sudo named-checkconf`, `sudo named-checkzone …`, `journalctl -u named -n 30`, `ls -Z /var/named` | Hatayı düzeltin; `chown root:named`, `restorecon -v` |
| `dig` eski yanıtı veriyor | Seri numarası artırılmadı veya `rndc reload` yapılmadı | `dig @192.168.100.10 lab.example.com SOA +short` | Seriyi artırıp `sudo rndc reload lab.example.com` |
| Dış adlar (`quay.io`) `SERVFAIL` | Üst çözücü yanlış veya erişilemiyor; DNSSEC doğrulaması üst çözücüyle uyuşmuyor | `dig @192.168.100.10 quay.io`, `journalctl -u named \| grep -i -E 'forward\|dnssec'` | `forwarders` satırını ortamınıza göre düzeltin (LAB-18-02 Adım 3); DNSSEC sorununu kayda geçirin |
| `dnsmasq` ve `named` ikisi birden açılamıyor | İkisi de 53. portu istiyor | `sudo ss -lunp 'sport = :53'` | Yalnızca biri; DHCP için `dnsmasq`'ı `port=0` ile çalıştırın (LAB-18-05) |
| HAProxy istatistiklerinde sunucu `MAINT (resolution)`; eski bir yapılandırmada HAProxy hiç açılmıyor: `could not resolve address` | Ad çözülmüyor: helper kendi DNS'ini kullanmıyor, kayıt eksik veya HAProxy named'den önce açıldı | `getent hosts master0.ocp.lab.example.com`, `systemctl show haproxy -p After` | Helper'ın çözücüsünü kendisine yönlendirin (LAB-18-02 Adım 7); kurs `haproxy.cfg`'sindeki `init-addr last,libc,none` ve `resolvers` ayarlarını koruyun; açılış sırası ek dosyası (LAB-18-04 Adım 2) |
| HAProxy açılmıyor: `cannot bind socket` | Port dolu (OpenShift Local, httpd 80'de) veya SELinux boolean kapalı | `sudo ss -ltnp`, `getsebool haproxy_connect_any` | `crc stop`; httpd `Listen 8080`; `setsebool -P haproxy_connect_any=1` |
| httpd 403 | Dosya bağlamı yanlış (`user_home_t`), `Require ip` dışında bir istemci | `ls -Z /var/www/html/ocp`, `sudo ausearch -m avc -ts recent` | `sudo restorecon -Rv /var/www/html/ocp` |
| Node'lar NTP'ye ulaşamıyor | `allow` satırı yok, güvenlik duvarında `ntp` kapalı, yanlış bölge | `verify-ntp.sh --local`, `firewall-cmd --get-active-zones` | `allow 192.168.100.0/24`; doğru bölgede `ntp` servisi |
| `agent create image`: `nmstatectl` bulunamadı | Paket yok | `command -v nmstatectl` | `sudo dnf install /usr/bin/nmstatectl` |
| `agent create image`: `install-config.yaml` bulunamadı | Önceki çalıştırma dosyayı tüketti | `ls ~/ocp-install/<ad>/` | Yedekten geri kopyalayın |
| Host kuruluma katılmıyor | MAC uyuşmuyor, 8090 engelli, yanlış `rendezvousIP` | `virsh domiflist`, `ssh core@<host> sudo journalctl -u agent` | `agent-config.yaml`'ı düzeltip ISO'yu yeniden üretin |
| TUI'de release image denetimi kırmızı | DNS, ağ geçidi, internet, pull secret | TUI "Check Errors" | Helper DNS ve özyineleme; ağ geçidi; pull secret |
| `bootstrap-complete` zaman aşımı | `api-int`/22623 sorunu, saat, disk | `verify-dns.sh`, `verify-lb.sh --local`, `agent-gather` | Altyapıyı düzeltin; gerekirse ISO'yu yeniden üretip baştan kurun |
| Console açılmıyor, API çalışıyor | `*.apps` kaydı veya Ingress havuzu | `dig x.apps.ocp.lab.example.com`, HAProxy istatistikleri | Kaydı/havuzu düzeltin; compact'ta havuz `master0..2` |
| `x509 … not yet valid / expired` | Saat farkı; 24 saat kuralı | `chronyc tracking`, `timedatectl` | Saati düzeltin; Ignition'ı yeniden üretin; bekleyen CSR'ları onaylayın |
| `oc get csr` içinde `Pending` | UPI veya ikinci gün node ekleme; uzun kapalı kalma | `oc get csr` | `oc adm certificate approve <ad>` (önce istemci, sonra sunucu) |

## 12. Gerçek Hayat Senaryosu

**Kurgusal şirket: Anadolu Lojistik.** Üç bölgede depo işleten bir lojistik firması. Merkez veri merkezinde yeni bir rota planlama platformu için OpenShift kurmak istiyorlar.

- **Donanım:** Satın alma beş adet fiziksel sunucu getirdi (her biri 32 çekirdek, 256 GB RAM, 2 × 960 GB SSD RAID 1 + 4 × 3,84 TB NVMe veri diski, iDRAC). Ayrıca bir sanallaştırma platformunda küçük bir RHEL 10 sanal makinesi helper olarak ayrıldı.
- **Ağ:** Ağ ekibi tek bir VLAN ve `10.20.30.0/24` bloğunu verdi; DHCP yok. Kurumsal DNS (Windows) ağ ekibinde; kayıt eklemek bir değişiklik talebi ister ve iki gün sürer. Güvenlik duvarı node'ların internete yalnızca bir HTTP vekil sunucusu üzerinden çıkmasına izin veriyor.
- **Saat:** Kurum NTP sunucuları var; internet NTP'si kapalı.
- **Ekip:** Dört kişilik altyapı ekibi; RHEL deneyimleri iyi, Kubernetes deneyimleri az.

**Sorular:**

1. Hangi kurulum yöntemi ve topoloji? Neden?
2. Kurumsal DNS'e hangi kayıtları, hangi IP'lerle talep edersiniz? Talebi ne zaman açmalısınız?
3. Yük dengeleyici: V1 mi V2 mi? Helper tek arıza noktası olursa ne olur?
4. `agent-config.yaml`'da kök disk ipucunu nasıl yazarsınız? RAID 1 mantıksal biriminin ve NVMe veri disklerinin karışmaması için ne yaparsınız?
5. Vekil sunucu ve kurum NTP'si `install-config.yaml` ve `agent-config.yaml`'da nereye yazılır?
6. Kurulum günü sabahı hangi ön kontrolleri çalıştırırsınız? Kurulumdan sonra devir kaydında neler olur?

**Model yaklaşım (özet):** **Agent-based Installer**, 3 control plane + 2 worker. Kurumsal DNS sürecinin uzunluğu nedeniyle kayıt listesi (`api`, `api-int`, `*.apps`, beş node için A + PTR) plan aşamasında talep edilir; helper'daki BIND yalnızca prova için kullanılır veya ağ ekibi `ocp.<kurum alanı>` alt alanını helper'a devreder. Helper'ın tek arıza noktası olmaması için **V1 (VIP)** tercih edilir: iki boş IP talep edilir, `api`/`api-int` API VIP'ine, `*.apps` Ingress VIP'ine çözülür. Kök disk için `deviceName: /dev/disk/by-path/…` (RAID denetleyicisinin mantıksal birimi) veya `serialNumber`; envanter günü her sunucuda `lsblk` ile doğrulanır. Vekil sunucu `install-config.yaml`'ın `proxy` bölümüne, kurum NTP'leri `additionalNTPSources`'a yazılır. Kurulum günü sabahı `preflight-baremetal.sh --variant vip --check-free-ips`; sonrasında `cluster-validate.sh`, devir kaydı, `kubeadmin`'in kaldırılması planı ve ilk etcd yedeği. Ayrıntılı model yanıt eğitmen materyalindedir.

## 13. Mini Proje

**PRJ-03 adım 2 — Kurulum kaydı ve doğrulama raporu.** (PRJ-03 adım 1, M16'daki yöntem kararıdır.)

**Görev:**

1. **Kurulum kaydı:** M16'da seçtiğiniz yöntem ve topoloji için her kararın gerekçesi: topoloji, ağ varyantı (V1/V2), adres planı, DNS kayıtları, yük dengeleyici havuzları, NTP kaynağı, kök disk ipuçları, sürüm (4.22/5.0) ve nedeni. LAB-18-01 çalışma sayfası bu kaydın ekidir.
2. **Yapılandırma dosyaları:** Sır içermeyen `install-config.yaml` ve `agent-config.yaml` (yer tutucular yerinde), `cluster.env` örneği (gerçek değerler maskelenmiş).
3. **Ön kontrol raporu:** `preflight-baremetal.sh` çıktısı (temizlenmiş) ve her `WARN`/`FAIL` satırının açıklaması.
4. **Doğrulama raporu** (cluster kurabilenler): `cluster-validate.sh` çıktısı ve 5.11'deki devir kaydı.

**Donanımı olmayan öğrenci:** 1, 2 ve 3. maddeler zorunlu; 4. madde yerine sahibin kayıtlı kanıtı (`evidence/`) üzerinden bir doğrulama değerlendirmesi.

**Teslim kriterleri:** Hiçbir dosyada pull secret, parola, kubeconfig, gerçek IP veya alan adı yok; her sayı ve sürüm bu modüle veya resmî belgeye dayanıyor; en az bir kabul edilen risk ve azaltma yöntemi yazılmış. Değerlendirme: `instructor/rubric.md`.

## 14. Değerlendirme

- **Quiz:** `quiz.md` — DNS kayıt türleri, port matrisi, V1/V2, Agent-based akış sırası, UPI sıralama sorusu, compact farkları.
- **Hızlı not sayfası:** `cheatsheet.md` — helper komutları, `openshift-install agent` komutları, doğrulama betikleri, port tablosu.
- **Uygulamalı:** LAB-18-06 ön kontrol raporu; LAB-18-13 bozuk helper challenge'ı.
- **Kurulum kaydı rubriği:** mini proje, `instructor/rubric.md`.

**Mülakat soruları (Seviye 2):**

1. Bare metal bir OpenShift kurulumu için hangi DNS kayıtları zorunludur? PTR kayıtları neden önemlidir?
2. API yük dengeleyicisinde neden oturum kalıcılığı kullanılmaz, Ingress'te neden önerilir? Sağlık kontrolü hangi yolu yoklar?
3. Agent-based Installer'da bootstrap nerede çalışır? Rendezvous host'un kurulum sırasındaki rolü ve 8090 portu nedir?
4. `install-config.yaml` ile `agent-config.yaml` arasındaki iş bölümü nedir? `compute.replicas` Agent-based'de ne anlama gelir?
5. `platform: none` ile `platform: baremetal` arasındaki fark nedir? Hangisi hangi durumda seçilir?
6. Compact cluster'da Ingress yük dengeleyicinin hedefi nedir? 3+N'de?
7. Bir müşteri "kurulum `bootstrap-complete`'te zaman aşımına uğradı" diyor. İlk beş kontrolünüz nedir?
8. Kurulumdan sonra bir worker eklemek istiyorsunuz. Hangi komutlarla ve hangi altyapı değişiklikleriyle?
9. Agent-based ile Assisted Installer'ı karşılaştırın. Bağlantısız bir sahada hangisi, neden?
10. UPI'de CSR onayı neden gerekir? Hangi sırayla onaylanır?

Model yanıtlar: `instructor/challenge-solutions.md`.

## 15. Kaynaklar

Hepsi **2026-12-08** tarihinde okundu. OpenShift belgeleri: `https://github.com/openshift/openshift-docs/blob/<dal>/<yol>`, `<dal>` = `enterprise-4.22` veya `enterprise-5.0` (belirtilmedikçe iki dalda aynı; `diff` ile kontrol edildi). docs.redhat.com'daki yayımlanmış karşılıkları "Installing an on-premise cluster with the Agent-based Installer", "Installing on bare metal" ve "Nodes" kitaplarıdır; otomatik erişime kapalı olduğu için kaynak dosyalar okundu.

**Agent-based Installer**

- Kavram, akış, topolojiler, önerilen kaynaklar, platformlar: `modules/understanding-agent-install.adoc` (5.0'da yalnızca IBM Z bellek notu fazladan)
- Ağ, rendezvous IP, 8090, Podman ağı, statik ağ: `modules/agent-install-networking.adoc`
- `platform: none` DNS ve yük dengeleme: `modules/agent-install-dns-none.adoc`, `modules/agent-install-load-balancing-none.adoc`
- Host rolleri, kök disk ipuçları: `modules/agent-host-roles.adoc`, `modules/agent-install-ipi-install-root-device-hints.adoc`
- `agent-config.yaml` parametreleri (`v1beta1`, `minimalISO`, `bootArtifactsBaseURL`, `additionalNTPSources`): `modules/agent-configuration-parameters.adoc`
- `install-config.yaml` örneği ve kuralları: `modules/installation-bare-metal-agent-installer-config-yaml.adoc`
- ISO öncesi doğrulamalar: `modules/validations-before-agent-iso-creation.adoc` (5.0'da TNF kuralları genişletildi)
- ISO üretimi ve açılış, `isohybrid`: `modules/installing-ocp-agent-boot.adoc`; TUI: `modules/installing-ocp-agent-tui.adoc`; izleme: `modules/installing-ocp-agent-verify.adoc`; log toplama: `modules/installing-ocp-agent-gather-log.adoc`; PXE dosyaları: `modules/pxe-assets-ocp-agent.adoc`
- Assembly'ler: `installing/installing_with_agent_based_installer/` (`preparing-to-install-with-agent-based-installer.adoc`, `installing-with-agent-based-installer.adoc`, `installing-with-agent-basic.adoc`, `prepare-pxe-assets-agent.adoc`)
- ISO içindeki systemd birimleri: <https://github.com/openshift/installer/tree/release-5.0/data/data/agent/systemd/units> (ve `release-4.22`)

**Bare metal, UPI, ağ**

- Asgari kaynaklar: `modules/installation-minimum-resource-requirements.adoc`
- UPI ağ gereksinimleri, port tabloları, NTP, DHCP ile host adı: `modules/installation-network-user-infra.adoc`
- UPI DNS ve yük dengeleme: `modules/installation-dns-user-infra.adoc`, `modules/installation-load-balancing-user-infra.adoc`
- UPI PXE/iPXE: `modules/installation-user-infra-machines-pxe.adoc`
- UPI akışı: `installing/installing_bare_metal/upi/installing-bare-metal.adoc`
- 24/12 saat kuralı: `modules/installation-process-details.adoc`
- VIP ve harici yük dengeleyici: `modules/ipi-install-network-requirements.adoc`, `modules/nw-osp-configuring-external-load-balancer.adoc`

**İkinci gün, Assisted**

- Node ekleme: `nodes/nodes/nodes-nodes-adding-node-iso.adoc`, `modules/adding-node-iso-yaml.adoc`
- Assisted Installer: `installing/installing_on_prem_assisted/installing-on-prem-assisted.adoc`; <https://github.com/openshift/assisted-service> (`data/default_release_images.json`, `data/default_hw_requirements.json`)

**Sürüm notları ve istemciler**

- `modules/rn-ocp-release-notes-technology-preview.adoc`, `modules/rn-ocp-release-notes-deprecated-removed-tables.adoc`
- <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/4.22.24/>, <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/5.0.3/>

**Kurs içi**

- Ortam kılavuzları: [`ENV-08`](../../environments/ENV-08-physical-bare-metal/README.md), [`ENV-07 (tek host)`](../../environments/ENV-07-three-node-compact/single-host-libvirt.md), [`ENV-04 (GCP VM)`](../../environments/ENV-04-local-sno/gcp-vm.md)
- Ortak mimari: [`docs/architecture/installation-overview.md`](../../docs/architecture/installation-overview.md); M16: [`README.md`](../M16-installation-architecture-methods/README.md)

## 16. Kabul Kriterleri ve Doğrulama Durumu

- [ ] LAB-18-02..06 `crc-host` (veya ENV-07 helper) üzerinde sahibi tarafından çalıştırıldı; temizlenmiş çıktılar `evidence/LAB-18-0x/` altında
- [ ] RHEL 10.3'te paket ve servis adları (`bind`, `dnsmasq`, `haproxy`, `chrony`, `httpd`), SELinux port türleri ve firewalld bölge davranışı gözlendi ve lablara işlendi
- [ ] LAB-18-07 `ENV-04 (GCP VM)` üzerinde en az bir sürümle (5.0.3 veya 4.22.24) çalıştırıldı; gerçek süreler `instructor/field-notes.md`'de
- [ ] LAB-18-08 `ENV-07 (tek host)` veya `ENV-08` üzerinde çalıştırıldı
- [ ] "Doğrulanmalı" maddeleri kapatıldı (`instructor/field-notes.md` listesi)
- [ ] LAB-18-08..15, eğitmen dosyaları, slayt taslağı, quiz ve hızlı not sayfası üretildi
- [ ] Teknik inceleme ve dil incelemesi yapıldı
- **Durum:** `DOCUMENTED`

## 17. Resmî Doküman Eşlemesi

Kitap ve bölüm adları `openshift/openshift-docs` deposunun `enterprise-5.0` dalındaki assembly başlıklarından alındı (2026-12-08); `enterprise-4.22` dalında aynı yapı geçerlidir. docs.redhat.com'daki yayımlanmış başlıklar doğrulanamadı (erişim engeli); başlık farklıysa bölüm adıyla arayın.

| README bölümü | Kitap › bölüm | Kaynak dosya (openshift-docs) |
|---|---|---|
| 5.1 Donanım, kaynaklar | Installing › Installing on bare metal › … › Minimum resource requirements | `modules/installation-minimum-resource-requirements.adoc` |
| 5.2 DNS, NTP, port matrisi | Installing an on-premise cluster with the Agent-based Installer › Preparing to install… › Platform "none" DNS requirements; Installing on bare metal › User-provisioned infrastructure › Networking requirements | `modules/agent-install-dns-none.adoc`, `modules/installation-network-user-infra.adoc` |
| 5.3 Yük dengeleme | Aynı › Platform "none" Load balancing requirements | `modules/agent-install-load-balancing-none.adoc` |
| 5.4 Dosyalar, komutlar, ISO | Aynı › Installing a cluster / Installing a cluster with customizations; Installation configuration parameters for the Agent-based Installer | `installing/installing_with_agent_based_installer/installing-with-agent-basic.adoc`, `installing-with-agent-based-installer.adoc`, `installation-config-parameters-agent.adoc` |
| 5.5 Akış, TUI | Aynı › Preparing to install… › Understand Agent-based Installer; Verifying that the current installation host can pull release images | `modules/understanding-agent-install.adoc`, `modules/installing-ocp-agent-tui.adoc` |
| 5.6 Sertifikalar, 24 saat kuralı | Installing › Installation overview › Installation process details | `modules/installation-process-details.adoc` |
| 5.7 NMState, kök disk ipuçları | Aynı › Preparing to install… › About networking; About root device hints | `modules/agent-install-networking.adoc`, `modules/agent-install-ipi-install-root-device-hints.adoc` |
| 5.8 İkinci gün node ekleme | Nodes › Adding worker nodes to an on-premise cluster | `nodes/nodes/nodes-nodes-adding-node-iso.adoc` |
| 5.9 Assisted Installer | Installing › Installing on-premise with Assisted Installer | `installing/installing_on_prem_assisted/installing-on-prem-assisted.adoc` |
| 5.10 UPI, PXE | Installing › Installing on bare metal › User-provisioned infrastructure; Agent-based › Preparing PXE assets | `installing/installing_bare_metal/upi/installing-bare-metal.adoc`, `modules/installation-user-infra-machines-pxe.adoc`, `installing/installing_with_agent_based_installer/prepare-pxe-assets-agent.adoc` |
| 5.12 Log toplama | Agent-based › Installing a cluster › Gather log data from a failed Agent-based installation | `modules/installing-ocp-agent-gather-log.adoc` |
| 5.12 Bağlantısız | Agent-based › Understanding disconnected installation mirroring; Disconnected environments | `installing/installing_with_agent_based_installer/understanding-disconnected-installation-mirroring.adoc`, `disconnected/` |

> **Not:** Dosya yolları `enterprise-5.0` dalına göredir ve 2026-12-08 tarihinde depoda bulunduğu kontrol edildi. GitHub'da okurken `include::` satırları modül dosyalarını (`modules/…`) gösterir.
