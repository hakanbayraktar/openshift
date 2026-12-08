# OpenShift Kurulumuna Genel Bakış (M16, M17, M18 ortak başvuru)

Bu belge, kursun üç kurulum modülünün (M16 yöntemler ve yerel kurulum, M17 AWS, M18 bare metal) ortak başvuru kaynağıdır: hangi yöntemin ne zaman seçileceğini, her kurulumun izlediği ortak sırayı, kimin neyi sağladığını ve topolojilere göre asgari kaynakları tek yerde toplar. Modüllere özgü ayrıntılı mimariler ilgili modülün `architecture.md` dosyasındadır.

> **Doğrulama:** Sürüm, kaynak ve yöntem bilgileri OpenShift 4.22 ve 5.0 belgelerinin kaynak deposundan (`github.com/openshift/openshift-docs`, `enterprise-4.22` ve `enterprise-5.0` dalları), `openshift/installer` kaynak kodundan ve `mirror.openshift.com`'dan **2026-12-08** tarihinde doğrulandı. Belirtilmedikçe bilgi iki sürümde aynıdır. Doğrulanamayan maddeler **"doğrulanmalı"** diye işaretlidir. Fiyat bilgisi yoktur.

## İçindekiler

1. [Diyagram ve tablo dizini](#1-diyagram-ve-tablo-dizini)
2. [D0 — Yöntem karar ağacı](#2-d0--yöntem-karar-ağacı)
3. [D1 — Kurulum sırası](#3-d1--kurulum-sırası)
4. [T1 — Yöntem × sorumluluk matrisi](#4-t1--yöntem--sorumluluk-matrisi)
5. [T2 — Topoloji × asgari kaynak](#5-t2--topoloji--asgari-kaynak)
6. [Ortak yapı taşları sözlüğü](#6-ortak-yapı-taşları-sözlüğü)
7. [OpenShift 4.22 ile 5.0 arasında kurulumu etkileyen farklar](#7-openshift-422-ile-50-arasında-kurulumu-etkileyen-farklar)
8. [Modüllere yönlendirme](#8-modüllere-yönlendirme)
9. [Kaynaklar](#9-kaynaklar)

---

## 1. Diyagram ve tablo dizini

| Kimlik | Başlık | Bu belgede | Ayrıntı |
|---|---|---|---|
| D0 | Yöntem karar ağacı | Bölüm 2 | M16 README 5.4 |
| D1 | Kurulum sırası (release image → Ignition → bootstrap → control plane → CVO → worker) | Bölüm 3 | M16 `architecture.md` bölüm 2–3 |
| T1 | Yöntem × sorumluluk matrisi | Bölüm 4 | M16 README 5.3 |
| T2 | Topoloji × asgari kaynak | Bölüm 5 | M16 README 5.5 |
| D2–D4, T3 | Uç noktalar, OpenShift Local katmanları ve ağı, OpenShift Local ↔ SNO ↔ HA | — | M16 `architecture.md` |
| D5–D9, T4–T5 | AWS IPI mimarisi, akışı, kimlik bilgileri, imha | — | M17 `architecture.md` |
| D10–D17, T6 | Bare metal, helper servisleri, Agent-based akış, UPI | — | M18 `architecture.md` |

> **Not — Slayt tasarımı için:** Bu belgedeki Mermaid diyagramları metin tabanlı kaynaktır. Slaytlarda aynı içerik sunum kitiyle infografik olarak yeniden çizilir; kutu adları ve okların anlamı değiştirilmez.

## 2. D0 — Yöntem karar ağacı

Bir kurulum yöntemi seçerken sorulacak ilk soru "hangi araç daha kolay?" değil, **"altyapıyı kim sağlayacak ve cluster internete erişebilecek mi?"** sorusudur.

```mermaid
flowchart TD
    Q0{"Amaç öğrenme veya<br/>yerel geliştirme mi?"}
    Q0 -- Evet --> LOCAL["OpenShift Local<br/>(tek node, üretim değil)"]
    Q0 -- Hayır --> Q1{"Cluster'ı başkasının<br/>işletmesi kabul mü?"}
    Q1 -- Evet --> MANAGED["Yönetilen hizmet<br/>ROSA · ARO · OpenShift Dedicated<br/>(openshift-install kullanılmaz)"]
    Q1 -- Hayır --> Q2{"Altyapı nerede?"}
    Q2 -- "Desteklenen bulut<br/>(ör. AWS)" --> Q3{"Installer'ın kaynak<br/>oluşturmasına izin var mı?"}
    Q3 -- Evet --> IPI["IPI<br/>installer her şeyi kurar (M17)"]
    Q3 -- "Hayır / özel kurallar" --> UPI_C["UPI veya mevcut VPC'ye IPI<br/>(M17 karşılaştırma)"]
    Q2 -- "Veri merkezi:<br/>bare metal / sanal" --> Q4{"Kurulum sırasında<br/>internet var mı?"}
    Q4 -- Evet --> Q5{"Web arayüzü ve<br/>Red Hat SaaS kabul mü?"}
    Q5 -- Evet --> AI["Assisted Installer<br/>(Hybrid Cloud Console)"]
    Q5 -- Hayır --> ABI["Agent-based Installer<br/>(M18 ana yol)"]
    Q4 -- "Hayır (disconnected)" --> ABI_D["Agent-based Installer +<br/>mirror registry"]
    Q2 -- "Tam denetim gerekli,<br/>desteklenen otomasyon yok" --> UPI["UPI<br/>(bootstrap, DNS, LB, CSR elle)"]
    Q2 -- "Çok sayıda cluster,<br/>ortak yönetim cluster'ı" --> HCP["Hosted Control Planes<br/>(kavram; 5.0 platformları bölüm 5)"]
```

**Nasıl okunur:** Kökten aşağı inerken her soru bir **kısıtı** temsil eder. Topoloji (SNO, compact, 3+N) bu ağaçtan bağımsız ikinci bir karardır: aynı yöntemle farklı topolojiler kurulabilir (bölüm 5). Yöntem ve platform desteği ayrıntısı: `installing-preparing-supported-installation-methods-reference.adoc`.

> **Uyarı:** Karar ağacı bir başlangıç noktasıdır, kural değildir. Gerçek kararda destek durumu (resmî destek matrisi), kurumun ağ ve güvenlik kuralları, ekibin becerisi ve bütçe birlikte tartılır. M16'daki LAB-16-01 bu tartıyı bir karar matrisi ve mimari karar kaydı (ADR) ile yapar.

## 3. D1 — Kurulum sırası

Yöntem ne olursa olsun her OpenShift kurulumu aynı mantıksal sırayı izler. Değişen, adımları **kimin** (installer, bir ajan, siz) yaptığıdır.

```mermaid
flowchart LR
    RI["1 · Release image<br/>(sürümün tüm bileşenleri,<br/>tek digest)"] --> IC["2 · install-config.yaml<br/>(cluster adı, alan adı,<br/>ağlar, platform, pull secret)"]
    IC --> MAN["3 · Manifest'ler<br/>(Kubernetes nesneleri)"]
    MAN --> IGN["4 · Ignition dosyaları<br/>bootstrap · master · worker"]
    IGN --> BS["5 · Bootstrap<br/>geçici etcd +<br/>geçici control plane"]
    BS --> CP["6 · Kalıcı control plane<br/>(3 node; etcd ölçeklenir)"]
    CP --> CVO["7 · CVO<br/>Operator'ları kurar"]
    CVO --> WK["8 · Worker node'lar<br/>(CSR onayı)"]
    WK --> DONE["9 · Kurulum tamam<br/>kubeconfig + kubeadmin"]
    BS -. "control plane devralınca<br/>bootstrap kapatılır" .-> CP
```

| Adım | Ne olur | Resmî belgedeki karşılığı |
|---|---|---|
| 1 | `openshift-install` programı belirli bir **release image**'a sabitlenmiştir; `mirror.openshift.com` üzerindeki `release.txt` hangi image olduğunu gösterir (ör. 5.0.3 → `quay.io/openshift-release-dev/ocp-release@sha256:2537…`). | `about-the-installation-program.adoc`; `release.txt` |
| 2–4 | Kurulum yapılandırma dosyası Kubernetes manifest'lerine, manifest'ler de makine türü başına Ignition dosyalarına dönüştürülür. | `installation-process.adoc` |
| 5 | Geçici bootstrap makinesi açılır, control plane makinelerinin açılması için gereken kaynakları sunar, tek üyeli bir etcd ve geçici bir Kubernetes control plane başlatır. | `installation-process-details.adoc` adım 1–2 |
| 6 | Control plane makineleri kaynaklarını bootstrap'tan alır; geçici control plane, kalıcı control plane'i bu makinelere yerleştirir. | adım 3–4 |
| 7 | Cluster Version Operator (CVO) çalışır, etcd Operator'ını kurar; etcd bütün control plane node'larına ölçeklenir. Geçici control plane devreder, bootstrap bileşenleri kalıcı control plane'e aktarır, bootstrap kapatılır. | adım 5–8 |
| 8 | Control plane, compute (worker) node'larını kurar ve kalan hizmetleri Operator'lar olarak yükler. | adım 9–10 |
| 9 | Kurulum tamamlanır; yönetici `auth/kubeconfig` ve `auth/kubeadmin-password` ile cluster'a girer. Bu iki dosya bu adımda değil, `openshift-install create ignition-configs` sırasında (2–4) kurulum dizininde üretilmiştir; bu yüzden Ignition üretildiği andan itibaren kurulum dizini sır taşır. | `installing-bare-metal` UPI akışı |

> **Uyarı — 24 saat kuralı:** Kurulum programının ürettiği Ignition dosyalarındaki sertifikalar 24 saat sonra dolar. Belgeler Ignition dosyalarını **üretildikten sonraki 12 saat içinde** kullanmayı önerir; sertifika yenilemesi kurulumdan 16–22 saat sonra çalışır ve kurulumla çakışırsa kurulum başarısız olabilir (`installation-process-details.adoc`).

**Yönteme göre bootstrap'ın yeri** (ayrıntı M16 `architecture.md` bölüm 3):

| Yöntem | Bootstrap işini kim yapar? |
|---|---|
| IPI (bulut) | Installer'ın oluşturup sonra sildiği ayrı bir bootstrap makinesi |
| UPI | Sizin oluşturduğunuz ayrı bootstrap makinesi; işi bitince yük dengeleyiciden çıkarıp kapatmak da sizin işiniz |
| Agent-based Installer | Ayrı makine yok: control plane node'larından biri (**rendezvous host**) Assisted Service'i çalıştırır, bootstrap rolünü üstlenir, en son yeniden başlayıp cluster'a katılır |
| Assisted Installer | Ayrı makine yok; control plane host'larından biri bootstrap'ı yürütür, diğer control plane node'ları hazır olunca kendisi de yeniden başlayıp control plane'e katılır (`openshift/assisted-installer` README) |
| SNO | Ayrı makine yok; tek node kendi üzerinde bootstrap yapar (`openshift-install create single-node-ignition-config` komutu installer'da vardır) |

## 4. T1 — Yöntem × sorumluluk matrisi

**I** = installer (veya Red Hat aracı) yapar · **K** = kullanıcı yapar · **—** = gerekmez.

| İş | IPI (AWS) | IPI (bare metal) | UPI | Agent-based | Assisted |
|---|---|---|---|---|---|
| Sunucu / VM'i sağlamak | I (EC2) | K sunucuları hazırlar, I BMC ile kurar | K | K | K |
| Ağ, alt ağ, NAT | I (VPC, subnet, NAT gateway) | K | K | K | K |
| DNS kayıtları (`api`, `api-int`, `*.apps`) | I (Route 53; public hosted zone'u siz verirsiniz) | K | K | K | K |
| API ve Ingress yük dengeleme | I (NLB, Classic LB) | I (yerleşik VIP) | K (harici LB) | VIP (`baremetal`) veya K (`none`, `UserManaged`) | VIP veya K |
| RHCOS'u diske yazmak | I | I | K (`coreos-installer`) | Ajan (ISO'dan) | Ajan (discovery ISO'dan) |
| Ignition dosyalarını sunmak | I | I | K (HTTP sunucusu) | ISO içinde | SaaS + ISO |
| Bootstrap makinesi | I oluşturur ve siler | I | K oluşturur, LB'den çıkarır, kapatır | Rendezvous host | Host'lardan biri |
| Kurulum sırasında CSR onayı | Otomatik | Otomatik | **K** (`oc adm certificate approve`; önce client, sonra serving) | Otomatik (`assisted-installer-controller`, `ApproveCsrs`) | Otomatik (`assisted-installer-controller`, `ApproveCsrs`) |
| Sonradan worker ekleme | Machine API (`MachineSet`) | Machine API (BMC) | K | K (`oc adm node-image create` + `oc adm node-image monitor`; platformlar `baremetal`, `vsphere`, `nutanix`, `none`; yeni node'un CSR'ları elle onaylanır) | Hybrid Cloud Console (OpenShift Cluster Manager) veya API; SNO için `nodes-sno-worker-nodes.adoc` |
| Kurulum aracı nerede çalışır | İş istasyonu | Provisioner host | İş istasyonu | İş istasyonu (ISO üretimi) | Tarayıcı (SaaS) |

Kaynaklar: `installation-process.adoc`, `installation-overview.adoc`, `installation-dns-user-infra.adoc`, `installation-load-balancing-user-infra*.adoc`, `understanding-agent-install.adoc`, `installing-on-prem-assisted.adoc` (iki dal).

> **Not:** Agent-based ve Assisted kurulumlarda kurulum sırasındaki CSR'ları `assisted-installer-controller` (`ApproveCsrs` döngüsü) otomatik onaylar (`openshift/assisted-installer`). Sonradan `oc adm node-image` ile eklenen node'ların CSR'ları ise elle onaylanır (`nodes/nodes/nodes-nodes-adding-node-iso.adoc`, `modules/adding-node-iso-configs.adoc`). Release payload'undaki `agent-installer-csr-approver` bileşeninin (`release.txt`, 4.22.24 ve 5.0.3) rolü **doğrulanmalı**.

## 5. T2 — Topoloji × asgari kaynak

Kaynak: `installation-minimum-resource-requirements.adoc`, `install-sno-requirements-for-installing-on-a-single-node.adoc`, Agent-based Installer gereksinim tabloları, `crc` 2.65.0 kaynak kodu (iki dal aynı).

**Rol başına resmî asgari değerler:**

| Rol | vCPU | RAM | Depolama | IOPS |
|---|---|---|---|---|
| Bootstrap (geçici) | 4 | 16 GB | 100 GB | 300 |
| Control plane | 4 | 16 GB | 100 GB | 300 |
| Compute (worker) | 2 | 8 GB | 100 GB | 300 |

- etcd disk gecikmesi: p99 fsync **10 ms** veya daha iyi olmalıdır.
- Bare metal'de 1 vCPU, eş zamanlı çoklu iş parçacığı (SMT, Hyper-Threading) kapalıyken 1 fiziksel çekirdeğe karşılık gelir.

**Topolojiler:**

| Topoloji | Makineler | Asgari kaynak (resmî) | Agent-based önerilen | Not |
|---|---|---|---|---|
| OpenShift Local | 1 VM (tek node) | 4 vCPU / 10,5 GB / 35 GB (`openshift` preset) | — | Üretim değil; kursta 6 vCPU / 24 GiB / 80 GiB |
| Tek node (SNO) | 1 | 4 vCPU / 16 GB / 120 GB | 8 vCPU / 16 GB / 120 GB | Belge, 4 vCPU'nun iş yüklerine çok az pay bıraktığını söyler. Yüksek erişilebilirlik yok |
| Compact (3 node) | 3 control plane (iş yükü de çalıştırır), 0 worker | Her biri control plane asgarisi | 8 vCPU / 16 GB / 120 GB | Ingress yük dengeleyicinin hedefi control plane node'larıdır |
| HA (3+N) | 3 control plane + en az 2 worker | Rol tablosu | 8 vCPU / 16 GB / 120 GB | Agent-based'de 3–5 control plane. UPI'de 1 worker **desteklenmez**, 0 (compact) desteklenir |
| İki node + arbiter | 2 control plane + 1 arbiter | — | Arbiter 2 vCPU / 8 GB / 50 GB | 4.22 ve 5.0'da GA |
| İki node + fencing (TNF) | 2 control plane + BMC fencing | — | 4 vCPU / 16 GB / 120 GB | 4.21'de teknoloji önizlemesi, 4.22 ve 5.0'da GA; yalnızca `baremetal`, `external`, `none` |
| AWS IPI varsayılanı | 1 bootstrap (silinir) + 3 control plane + 3 worker | Instance tipi: bkz. not | — | Ayrıntı M17 |
| Hosted Control Planes | Control plane, yönetim cluster'ında Pod olarak; yalnızca worker'lar ayrı | Boyutlandırma belgesine bakın (Hosted control planes › Sizing guidance) | — | 5.0 GA: AWS, IBM Power, IBM Z, OpenShift Virtualization, bare metal, Azure (yalnızca 5.0); teknoloji önizlemesi: bare metal dışı Agent, RHOSP. Yönetim cluster'ında multicluster engine 5.0; hosted cluster 4.21–5.0 (`modules/hcp-support-matrix.adoc`) |

> **Not — AWS instance tipi çelişkisi:** AWS belgesi (`installation-aws-limits.adoc`) worker için `m6i.large`, control plane ve bootstrap için `m6i.xlarge` der; installer kaynak kodu ise HA kurulumda control plane ve compute için `m6i.xlarge` (yedek `m5.xlarge`), SNO için `m6i.2xlarge` kullanır. Bu yüzden kursta `install-config.yaml` içinde instance tipi **açıkça yazılır** (M17).

## 6. Ortak yapı taşları sözlüğü

| Yapı taşı | Ne işe yarar | Nerede görürsünüz |
|---|---|---|
| Release image | Bir OpenShift sürümünün bütün bileşen image'larını tek bir digest altında toplayan image | `release.txt`, `oc adm release info`, `oc get clusterversion` |
| Pull secret | Red Hat registry'lerinden image çekme kimliği; paroladır | `install-config.yaml` → `pullSecret`; cluster'da `openshift-config/pull-secret` |
| `install-config.yaml` | Cluster'ın kimliği ve kurulum kararları (ad, alan adı, ağlar, platform, makine sayıları); `apiVersion: v1` | Kurulum dizini; installer çalışınca dosya **tüketilir** (yedek alın) |
| Manifest'ler | Kurulumun Kubernetes nesneleri | `openshift-install create manifests` |
| Ignition | RHCOS'un ilk açılışta diski, dosyaları ve servisleri yapılandırdığı JSON | `bootstrap.ign`, `master.ign`, `worker.ign`; sertifika içerir, sırdır |
| Bootstrap | Kalıcı control plane hazır olana kadar geçici control plane'i taşıyan makine veya rol | Bölüm 3 |
| RHCOS | Node işletim sistemi; 4.22'de varsayılan RHEL 9.8 tabanı, 5.0'da RHEL 10.2 tabanı | `openshift-install coreos print-stream-json` |
| CVO | Release image'daki manifest'leri uygulayıp cluster'ı o sürümde tutan Operator | `oc get clusterversion` |
| Machine config server | Node'lara Ignition yapılandırmasını sunan servis, port **22623** | API yük dengeleyici havuzu |
| kubeconfig, `kubeadmin` | Kurulum sonunda üretilen ilk yönetici kimlikleri | `auth/` dizini; sırdır |

## 7. OpenShift 4.22 ile 5.0 arasında kurulumu etkileyen farklar

| Konu | 4.22 | 5.0 | Kaynak |
|---|---|---|---|
| Son z-sürümü (2026-12-08, `stable` kanalı) | 4.22.24 (Kubernetes 1.35.10) | 5.0.3 (Kubernetes 1.36.6) | `mirror.openshift.com` `release.txt` |
| Varsayılan node işletim sistemi | RHCOS 9.8 (RHEL 9.8 tabanı, `osImageStream: rhel-9`; 4.22 kurulum programında sabit varsayılan `DefaultOSImageStream`); payload'da `rhel-coreos-10` de var | RHCOS 10.2 (RHEL 10.2 tabanı, `osImageStream: rhel-10`) | `installer` `pkg/rhcos/stream.go`; sürüm notları |
| `osImageStream` alanı | `install-config.yaml`'da var (`rhel-9`, `rhel-10`) | Var; OKD'de `centos-10` | `installer` `pkg/types/installconfig.go` (iki dal) |
| RHCOS 9.x | Varsayılan | Kullanımdan kaldırıldı (deprecated), 5.3'te çıkarılması planlı; 9.x ve 10.2 node'larının karışık çalışması desteklenmez | 5.0 sürüm notları |
| Container çalışma zamanı | — | runC kullanan cluster RHCOS 10'a geçmeden önce crun'a geçmelidir | 5.0 sürüm notları |
| Kurulum yöntemleri, platformlar, kaynak tabloları, DNS/LB gereksinimleri, Agent-based komutları | Aynı | Aynı | Bölüm 2–5 kaynakları |
| İki node + arbiter, iki node + fencing | GA | GA | `rn-ocp-release-notes-technology-preview.adoc` |
| AWS: kullanıcının sağladığı DNS | Teknoloji önizlemesi | GA | Sürüm notları |
| AWS: dual-stack | Teknoloji önizlemesi | 5.0 sürüm notları çelişkili (bir bölümde GA, başka bir bölümde teknoloji önizlemesi): **doğrulanmalı** | Sürüm notları |
| AWS: etkileşimli `install-config` | — | `ec2.us-east-1.amazonaws.com:443` adresine çıkış gerekir | Sürüm notları |
| Kullanımdan kaldırılanlar (4.21'den beri, 5.0'da sürüyor) | Tekil `apiVIP`/`ingressVIP` (→ `apiVIPs`/`ingressVIPs`), `oc adm release mirror` (→ oc-mirror v2), `platform.aws.preserveBootstrapIgnition` | Aynı | `rn-ocp-release-notes-deprecated-removed-tables.adoc` |
| 5.0'da kurulumla ilgili kaldırılan özellik | — | Yok | `rn-ocp-release-notes-removed-features.adoc` |
| OpenShift Local | 2.64.0 → OpenShift 4.22.14 | 2.65.0 → OpenShift 5.0.0 | `versions.yaml` |
| Yükseltme yolu | — | 5.0.3, 4.22.17–4.22.24 ve 5.0.0–5.0.2'den yükseltilebilir | 5.0.3 `release.txt` |

> **Uyarı — Tuzak:** 4.22.24'ün `release.txt` dosyası `machine-os 10.2… Red Hat Enterprise Linux CoreOS 10.2` satırı gösterir; çünkü 4.22 payload'unda RHCOS 10 image'ı da bulunur. Bu satıra bakıp "4.22 RHCOS 10 ile gelir" demeyin: 4.22'nin **varsayılan** akışı `rhel-9`'dur (RHEL 9.8). LAB-16-02 bu farkı kanıtıyla inceler.

**Doğrulanmalı:**

- RHCOS 10.2 için x86 mimari düzeyi: 5.0 belgesi `x86-64-v2` der, aynı daldaki başka bir modül RHEL 10 için `x86-64-v3` yazar. Çözülemedi.
- 5.0 `installation-machine-requirements.adoc` içindeki eski ifadeler ("RHCOS is based on RHEL 9.8", compute için "RHEL 8.6 and later"). Kursta node işletim sistemi olarak yalnızca RHCOS anlatılır.
- Assisted Installer SaaS'ın 5.0 desteği (`assisted-service` deposunda 5.0.3 varsayılan release image'dır; SaaS'ın kendisi doğrulanamadı).
- AWS dual-stack'in 5.0'daki durumu (sürüm notlarında hem GA hem teknoloji önizlemesi olarak geçiyor).

## 8. Modüllere yönlendirme

| Modül | Bu belgeden sonra ne öğrenilir | Ortam |
|---|---|---|
| M16 — Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum | Yapı taşları, yöntem seçimi, uç noktalar; OpenShift Local'ın derinlemesine incelenmesi | Kâğıt, `ENV-01 (GCP VM)` |
| M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum | IPI: installer'ın AWS'de oluşturduğu her kaynak, kurulum ve imha disiplini | `ENV-10 (AWS IPI)` |
| M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node | Helper sunucu (DNS, NTP, HTTP, HAProxy), Agent-based ve Assisted kurulum, UPI referansı | RHEL 10 helper, `ENV-04 (GCP VM)`, `ENV-08`, `ENV-07 (tek host)` |

## 9. Kaynaklar

Hepsi 2026-12-08 tarihinde okundu. OpenShift belgeleri için dosya yolları `https://github.com/openshift/openshift-docs/blob/<dal>/<yol>` biçimindedir; `<dal>` = `enterprise-4.22` veya `enterprise-5.0`. docs.redhat.com otomatik erişime kapalı olduğu için yayımlanmış sayfa yerine kaynak dosyası kullanıldı.

- Kurulum süreci ve bootstrap adımları: `modules/installation-process.adoc`, `modules/installation-process-details.adoc`, `modules/installation-overview.adoc`, `modules/about-the-installation-program.adoc`
- Desteklenen yöntemler: `modules/installing-preparing-supported-installation-methods-reference.adoc`
- Asgari kaynaklar: `modules/installation-minimum-resource-requirements.adoc`, `modules/install-sno-requirements-for-installing-on-a-single-node.adoc`
- DNS ve yük dengeleme: `modules/installation-dns-user-infra.adoc`, `modules/installation-load-balancing-user-infra.adoc`, `modules/ipi-install-network-requirements.adoc`, `modules/nw-osp-configuring-external-load-balancer.adoc`, `modules/agent-install-load-balancing-none.adoc`
- Agent-based Installer: `modules/understanding-agent-install.adoc`
- Assisted Installer: `installing/installing_on_prem_assisted/installing-on-prem-assisted.adoc`; <https://github.com/openshift/assisted-service> (`data/default_release_images.json`, `data/default_hw_requirements.json`)
- Sürüm notları: `modules/rn-ocp-release-notes-technology-preview.adoc`, `modules/rn-ocp-release-notes-deprecated-removed-tables.adoc`, `modules/rn-ocp-release-notes-removed-features.adoc`
- Installer kaynak kodu: <https://github.com/openshift/installer> (`release-4.22`, `release-5.0`): `pkg/types/installconfig.go` (`InstallConfigVersion = "v1"`, `osImageStream`), `pkg/rhcos/stream.go`, `pkg/explain/cmd.go`, `pkg/types/aws/defaults/platform.go`
- İstemciler ve release image'lar: <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/4.22.24/release.txt>, <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/5.0.3/release.txt>
- OpenShift Local: `versions.yaml` → `openshift_local`, `openshift_local_previous`; <https://github.com/crc-org/crc/tree/v2.65.0>
