# M16 — Kurulum Mimarisi

Bu belge M16'nın mimari başvurusudur: bir OpenShift kurulumunun dosyadan çalışan cluster'a nasıl dönüştüğünü (varlık zinciri, bootstrap ve Ignition akışı), dört kurulum yönteminin bu akışı nasıl farklı yürüttüğünü, topolojileri, `api` / `api-int` / `*.apps` uç noktalarını ve yük dengeleme gereksinimlerini, son olarak da OpenShift Local'ın katmanlarını ve ağını diyagramlarla anlatır. Ders notu (`README.md`) bu diyagramlara bölüm 6'dan bağlanır. Yöntem karar ağacı (D0), genel kurulum sırası (D1), sorumluluk matrisi (T1) ve kaynak tablosu (T2) üç kurulum modülünün ortak belgesindedir: [`docs/architecture/installation-overview.md`](../../docs/architecture/installation-overview.md).

> **Doğrulama:** Bilgiler OpenShift 4.22 ve 5.0 belgelerinin kaynak deposundan, `openshift/installer` ve `crc-org/crc` (v2.65.0) kaynak kodundan ve `mirror.openshift.com`'dan **2026-12-08** tarihinde doğrulandı. Belirtilmedikçe iki sürümde aynıdır. **"doğrulanmalı"** yazan maddeler henüz kanıtlanmadı. Örnek adlar: cluster adı `ocp`, temel alan adı `lab.example.com`, makine ağı `192.168.100.0/24` (M18 ile ortak).

## İçindekiler

1. [Diyagram dizini](#1-diyagram-dizini)
2. [Varlık zinciri: `install-config.yaml`'dan Ignition'a (D1-a)](#2-varlık-zinciri-install-configyamldan-ignitiona-d1-a)
3. [Bootstrap ve Ignition akışı (D1-b)](#3-bootstrap-ve-ignition-akışı-d1-b)
4. [Yöntemlere göre akış: IPI, UPI, Agent-based, Assisted (D1-c)](#4-yöntemlere-göre-akış-ipi-upi-agent-based-assisted-d1-c)
5. [Topolojiler (D1-d)](#5-topolojiler-d1-d)
6. [Uç noktalar ve yük dengeleyici (D2)](#6-uç-noktalar-ve-yük-dengeleyici-d2)
7. [DNS kayıtları, port matrisi, VIP ve harici yük dengeleyici](#7-dns-kayıtları-port-matrisi-vip-ve-harici-yük-dengeleyici)
8. [Gereken makineler](#8-gereken-makineler)
9. [OpenShift Local katmanları (D3)](#9-openshift-local-katmanları-d3)
10. [OpenShift Local'da DNS ve uzaktan erişim (D4)](#10-openshift-localda-dns-ve-uzaktan-erişim-d4)
11. [OpenShift Local, SNO ve HA cluster karşılaştırması (T3)](#11-openshift-local-sno-ve-ha-cluster-karşılaştırması-t3)
12. [4.22 ile 5.0 arasındaki mimari farklar](#12-422-ile-50-arasındaki-mimari-farklar)
13. [Slayt tasarımı için notlar](#13-slayt-tasarımı-için-notlar)
14. [Kaynaklar](#14-kaynaklar)

---

## 1. Diyagram dizini

| Kimlik | Başlık | Bölüm | Kullanıldığı yer |
|---|---|---|---|
| D0, D1, T1, T2 | Karar ağacı, kurulum sırası, sorumluluk matrisi, kaynak tablosu | ortak belge | README 5.1–5.5, S1–S3 |
| D1-a | Varlık zinciri | 2 | README 5.2, LAB-16-02 |
| D1-b | Bootstrap ve Ignition sıra diyagramı | 3 | README 5.2, S1 |
| D1-c | Yöntemlere göre akış | 4 | README 5.3, S2 |
| D1-d | Topolojiler | 5 | README 5.5, S3 |
| D2 | Uç noktalar ve yük dengeleyici | 6 | README 5.6, S4 |
| D3 | OpenShift Local katmanları | 9 | README 5.8, S6, LAB-16-04 |
| D4 | OpenShift Local DNS ve tünel | 10 | README 5.9, S7, LAB-16-04 |
| T3 | OpenShift Local ↔ SNO ↔ HA | 11 | README 5.8, S6, LAB-16-05 |

## 2. Varlık zinciri: `install-config.yaml`'dan Ignition'a (D1-a)

Kurulum programı (`openshift-install`), bir dizi dosyayı (varlık, asset) adım adım başka dosyalara dönüştüren bir Go programıdır. Her hedefin bağımlılıkları vardır; program var olan bir varlığı yeniden üretmez, kullanır (`about-the-installation-program.adoc`).

```mermaid
flowchart LR
    subgraph IN["Sizin verdikleriniz"]
        PS["Pull secret"]
        SSH["SSH açık anahtarı"]
        DEC["Kararlar<br/>ad · alan adı · ağlar ·<br/>platform · makine sayıları"]
    end
    BIN["openshift-install<br/>(bir release image'a sabitli)"]
    IC["install-config.yaml<br/>apiVersion: v1"]
    MAN["manifests/ ve openshift/<br/>Kubernetes manifest'leri"]
    IGN["bootstrap.ign<br/>master.ign<br/>worker.ign"]
    AUTH["auth/kubeconfig<br/>auth/kubeadmin-password"]
    PS --> IC
    SSH --> IC
    DEC --> IC
    BIN --> IC
    IC -- "create manifests" --> MAN
    MAN -- "create ignition-configs" --> IGN
    MAN --> AUTH
    IC -. "tüketilir: yedek alın" .-> X[" "]
    style X fill:none,stroke:none
```

| Komut | Girdi | Çıktı | Not |
|---|---|---|---|
| `openshift-install create install-config --dir <dizin>` | Sorulara yanıtlar | `install-config.yaml` | Etkileşimli; platforma göre soru sorar |
| `openshift-install create manifests --dir <dizin>` | `install-config.yaml` | `manifests/`, `openshift/` | `install-config.yaml` dosyası tüketilir |
| `openshift-install create ignition-configs --dir <dizin>` | Manifest'ler | `*.ign`, `auth/`, `metadata.json` | Ignition sertifikaları 24 saat geçerli; 12 saat içinde kullanın |
| `openshift-install create single-node-ignition-config --dir <dizin>` | `install-config.yaml` (tek node) | Tek node için Ignition | Bootstrap-in-place (ayrı bootstrap makinesi yok) |
| `openshift-install create cluster --dir <dizin>` | Hepsi | Çalışan cluster | IPI: altyapıyı da oluşturur (M17) |
| `openshift-install agent create image --dir <dizin>` | `install-config.yaml` + `agent-config.yaml` | Agent ISO | Agent-based (M18) |

Komut adları `openshift/installer` kaynak kodunda (`cmd/openshift-install/create.go`, `release-5.0`) ve resmî belgelerde doğrulandı.

> **Uyarı:** `install-config.yaml` pull secret içerir; Ignition dosyaları ve `auth/` dizini cluster'ın sertifikalarını ve ilk yönetici parolasını içerir. Bu dosyaların hiçbiri repoya, ekran görüntüsüne veya `evidence/` dizinine girmez. Kurs reposunun `.gitignore` dosyası bu adları engeller; ilk savunma yine sizsiniz.

## 3. Bootstrap ve Ignition akışı (D1-b)

Resmî belgedeki on adımın sıra diyagramı (`installation-process-details.adoc`). Bu akış klasik (IPI/UPI) kurulumdur; Agent-based ve Assisted'de bootstrap rolünü ayrı bir makine yerine bir control plane host'u üstlenir (bölüm 4).

```mermaid
sequenceDiagram
    autonumber
    participant W as İş istasyonu<br/>(openshift-install)
    participant B as Bootstrap
    participant C as Control plane ×3
    participant N as Compute (worker)
    W->>B: bootstrap.ign ile aç
    Note over B: Control plane'in ihtiyaç<br/>duyduğu kaynakları sunar<br/>(machine config server :22623)
    B->>B: Tek üyeli etcd + geçici<br/>Kubernetes control plane
    C->>B: master.ign → kaynakları bootstrap'tan al
    B->>C: Geçici control plane, kalıcı<br/>control plane'i yerleştirir
    Note over C: CVO çalışır, etcd Operator'ını kurar;<br/>etcd 3 node'a ölçeklenir
    B->>C: Geçici control plane devreder
    B->>C: Bileşenleri kalıcı control plane'e aktarır
    W->>B: Bootstrap kapatılır<br/>(UPI'de: siz LB'den çıkarıp kapatırsınız)
    C->>N: Control plane compute node'larını kurar<br/>(UPI'de CSR'ları siz onaylarsınız)
    Note over C,N: Kalan servisler Operator olarak kurulur<br/>→ cluster hazır
```

**Okuma kılavuzu:**

- **Ignition** RHCOS'un ilk açılışta yalnızca bir kez çalışan yapılandırma aracıdır: diski bölümler, dosyaları yazar, systemd birimlerini etkinleştirir. `master.ign` ve `worker.ign` küçük "işaretçi" dosyalardır: asıl yapılandırmayı **machine config server**'dan (port 22623) ister. Kurulum sırasında bu sunucuyu bootstrap, sonra control plane taşır. Bu yüzden 22623 portu yük dengeleyicide hem bootstrap'a hem control plane'e gider (bölüm 7).
- **etcd** önce bootstrap'ta tek üyeli başlar, sonra kalıcı control plane node'larına taşınır. Üç üyeli etcd, bir üye kaybını tolere eder (çoğunluk, quorum: 3'te 2).
- **CVO**, release image'daki manifest'leri uygulayan Operator'dır. Kurulumun ikinci yarısı aslında CVO'nun yüzlerce manifest'i uygulamasıdır; `oc get clusteroperators` bu işin ilerlemesini gösterir.
- **24 saat kuralı:** Ignition sertifikaları 24 saat geçerlidir; belge 12 saat içinde kullanmayı önerir. Kurulumu yarıda bırakıp ertesi gün aynı Ignition dosyalarıyla devam edemezsiniz.

## 4. Yöntemlere göre akış: IPI, UPI, Agent-based, Assisted (D1-c)

Dört yöntem aynı hedefe (bölüm 3) farklı yollarla gider. Fark, **altyapıyı kimin sağladığı** ve **bootstrap'ın nerede çalıştığıdır**.

```mermaid
flowchart TB
    subgraph IPI["IPI — installer-provisioned"]
        direction LR
        i1["install-config.yaml"] --> i2["create cluster"] --> i3["Installer: ağ, DNS, LB,<br/>bootstrap + 3 CP VM'i"] --> i4["Machine API<br/>worker'ları oluşturur"] --> i5["Installer<br/>bootstrap'ı siler"]
    end
    subgraph UPI["UPI — user-provisioned"]
        direction LR
        u1["Siz: DNS, LB,<br/>HTTP sunucusu, makineler"] --> u2["create manifests →<br/>create ignition-configs"] --> u3["Siz: coreos-installer<br/>+ Ignition URL"] --> u4["wait-for bootstrap-complete →<br/>bootstrap'ı LB'den çıkar"] --> u5["oc adm certificate approve<br/>→ wait-for install-complete"]
    end
    subgraph ABI["Agent-based Installer"]
        direction LR
        a1["Siz: DNS, (LB),<br/>makineler"] --> a2["install-config.yaml +<br/>agent-config.yaml"] --> a3["agent create image<br/>→ ISO"] --> a4["Tüm host'lar ISO'dan açılır;<br/>rendezvous host bootstrap olur"] --> a5["agent wait-for<br/>install-complete"]
    end
    subgraph AI["Assisted Installer"]
        direction LR
        s1["Hybrid Cloud Console:<br/>cluster tanımı"] --> s2["Discovery ISO<br/>indir"] --> s3["Host'lar ISO'dan açılır,<br/>SaaS'a bağlanır"] --> s4["Konsolda doğrulama<br/>ve kurulum"] --> s5["kubeconfig'i<br/>konsoldan indir"]
    end
```

| | IPI | UPI | Agent-based Installer | Assisted Installer |
|---|---|---|---|---|
| Altyapıyı kim sağlar | Installer (bulut API'leriyle; bare metal'de BMC ile) | Siz | Siz | Siz |
| Ayrı bootstrap makinesi | Var (installer yönetir) | Var (siz yönetirsiniz) | Yok — rendezvous host | Yok — control plane host'larından biri bootstrap'ı yürütür; diğerleri hazır olunca kendisi de control plane'e döner (`openshift/assisted-installer` README) |
| Arayüz | CLI | CLI + sizin altyapı araçlarınız | CLI (ISO üretimi) | Web arayüzü veya REST API |
| İnternetsiz (disconnected) | Mümkün (platforma göre, mirror registry ile) | Mümkün | **Bunun için tasarlandı** | SaaS: hayır (SaaS'a bağlanır). Kurum içi Assisted Service (multicluster engine / Infrastructure Operator): mirror registry ile evet |
| Bare metal | Var (BMC gerekir) | Var | Var (`baremetal`, `none`) | Var |
| AWS | Var (varsayılan) | Var (CloudFormation) | Yok (platform listesi: `baremetal`, `vsphere`, `nutanix`, `external`, `none`) | — |
| Kursta | M17 (AWS) | M18 LAB-18-14 (referans) | M18 ana yol | M18 ikinci yol |

Kaynaklar: `installation-process.adoc`, `installation-overview.adoc`, `understanding-agent-install.adoc`, `installing-preparing-supported-installation-methods-reference.adoc`.

> **Not — Belgedeki öneri sırası:** Belge "mümkünse Assisted Installer'ı kullanın; bağlantısız ortamda Agent-based'i, bootstrap VM'li bir provisioner kurup altyapıyı kendiniz işletmek zorunda kalmamak için" der (`installation-process.adoc`). Yani belge kolaydan zora doğru Assisted → Agent-based → IPI/UPI sırasını önerir. Kurs ise "önce elle" ilkesiyle UPI mantığını öğretir, Agent-based'i ana yol yapar.

## 5. Topolojiler (D1-d)

```mermaid
flowchart LR
    subgraph SNO["Tek node (SNO)"]
        s1["CP + worker<br/>etcd ×1"]
    end
    subgraph TNA["İki node + arbiter"]
        t1["CP"]
        t2["CP"]
        t3["Arbiter<br/>(etcd üyesi,<br/>iş yükü yok)"]
    end
    subgraph CMP["Compact (3 node)"]
        c1["CP + worker"]
        c2["CP + worker"]
        c3["CP + worker"]
    end
    subgraph HA["HA (3 + N)"]
        h1["CP"]
        h2["CP"]
        h3["CP"]
        w1["Worker"]
        w2["Worker"]
        wn["Worker …"]
    end
    subgraph HCP["Hosted Control Planes"]
        m["Yönetim cluster'ı:<br/>CP'ler Pod olarak"]
        hw1["Worker"]
        hw2["Worker"]
        m --> hw1
        m --> hw2
    end
```

| Topoloji | Ne zaman | Yüksek erişilebilirlik | Dikkat |
|---|---|---|---|
| SNO | Uç konum (edge), küçük şube, lab | Yok: node giderse cluster gider | Kaynak asgarisi 4 vCPU / 16 GB / 120 GB; belge 4 vCPU'nun az pay bıraktığını söyler |
| İki node + arbiter | Rafta iki güçlü sunucu, üçüncüsü küçük | Var (etcd quorum'u arbiter sağlar) | 4.22 ve 5.0'da GA |
| İki node + fencing (TNF) | Yalnız iki sunucu | Var (fencing: BMC ile sağlıksız node'u kapatma) | 4.22 ve 5.0'da GA; yalnız `baremetal`, `external`, `none` |
| Compact | Küçük üretim, lab, sanallaştırma cluster'ı | Var | Worker yok; iş yükleri control plane'de |
| HA (3+N) | Genel üretim | Var | Kurulumun varsayılan biçimi |
| Hosted Control Planes | Çok sayıda cluster | Yönetim cluster'ına bağlı | Kavram olarak. 5.0 GA: AWS, IBM Power, IBM Z, OpenShift Virtualization, bare metal, Azure; teknoloji önizlemesi: bare metal dışı Agent, RHOSP (`modules/hcp-support-matrix.adoc`) |

Topoloji ile yöntem bağımsızdır: Agent-based Installer SNO, compact, HA ve iki node + arbiter kurabilir (`understanding-agent-install.adoc`).

## 6. Uç noktalar ve yük dengeleyici (D2)

Her OpenShift cluster'ı üç ad ailesiyle erişilir. `<cluster>` = `metadata.name`, `<alan>` = `baseDomain`; örnekte `ocp.lab.example.com`.

```mermaid
flowchart LR
    subgraph DIS["Dış istemciler"]
        ADM["Yönetici<br/>oc · kubectl"]
        USR["Uygulama kullanıcısı<br/>tarayıcı"]
    end
    subgraph DNS["DNS"]
        D1["api.ocp.lab.example.com"]
        D2["api-int.ocp.lab.example.com<br/>(yalnızca iç)"]
        D3["*.apps.ocp.lab.example.com<br/>(joker kayıt)"]
    end
    subgraph LB["Yük dengeleme (L4, TCP)"]
        L1["API: 6443<br/>Machine config: 22623"]
        L2["Ingress: 443, 80"]
    end
    subgraph CL["Cluster"]
        BS["Bootstrap<br/>(yalnız kurulumda)"]
        CP["Control plane ×3<br/>kube-apiserver :6443<br/>machine config server :22623"]
        RT["Ingress router Pod'ları<br/>(worker; compact'ta CP)"]
        NODE["Node'lar (kubelet)"]
    end
    ADM --> D1 --> L1
    USR --> D3 --> L2
    NODE --> D2 --> L1
    L1 --> CP
    L1 -. "kurulum bitince<br/>havuzdan çıkar" .-> BS
    L2 --> RT
```

| Ad | Kim kullanır | Nereye gider | Port |
|---|---|---|---|
| `api.<cluster>.<alan>` | Dış istemciler (`oc`, CI/CD) ve iç | API yük dengeleyici → control plane (kurulumda bootstrap da) | 6443 |
| `api-int.<cluster>.<alan>` | Yalnızca cluster içi (node'lar, kubelet) | Aynı API yük dengeleyicinin iç yüzü | 6443, 22623 |
| `*.apps.<cluster>.<alan>` | Uygulama kullanıcıları; Web Console, OAuth | Ingress yük dengeleyici → router Pod'larının çalıştığı node'lar | 443, 80 |

> **Not:** Web Console (`console-openshift-console.apps.<cluster>.<alan>`) ve OAuth sunucusu (`oauth-openshift.apps.<cluster>.<alan>`) birer `Route`'tur; `*.apps` joker kaydı ve Ingress yük dengeleyici çalışmıyorsa API çalışsa bile Console'a giremezsiniz. Kurulum sonrası "API cevap veriyor ama Console açılmıyor" belirtisinin ilk şüphelisi `*.apps` tarafıdır.

## 7. DNS kayıtları, port matrisi, VIP ve harici yük dengeleyici

### 7.1 Kullanıcının sağladığı altyapıda DNS kayıtları

Kaynak: `installation-dns-user-infra.adoc` (iki dal aynı).

| Kayıt | Tür | Örnek | Çözüm | Not |
|---|---|---|---|---|
| `api.ocp.lab.example.com` | A/AAAA + PTR | `192.168.100.5` | API yük dengeleyici | İç ve dış istemciler çözebilmeli |
| `api-int.ocp.lab.example.com` | A/AAAA + PTR | `192.168.100.5` | API yük dengeleyici (iç) | Bütün node'lar çözebilmeli |
| `*.apps.ocp.lab.example.com` | A/AAAA (joker) | `192.168.100.6` | Ingress yük dengeleyici | Router'ın çalıştığı node'lar |
| `bootstrap.ocp.lab.example.com` | A/AAAA + PTR | `192.168.100.9` | Bootstrap makinesi | Yalnızca kurulumda |
| `cp0…cp2.ocp.lab.example.com` | A/AAAA + PTR | `192.168.100.10–12` | Control plane node'ları | |
| `w0…wN.ocp.lab.example.com` | A/AAAA + PTR | `192.168.100.20…` | Compute node'ları | |

- **PTR (ters DNS)** kayıtları node'ların kendi host adlarını öğrenmesi ve sertifika imzalama isteklerinin (CSR) doğru adla oluşması için gereklidir.
- etcd için SRV kaydı OpenShift 4.4'ten beri **gerekmez**; eski rehberlerde görürseniz atlayın.
- Örnek IP'ler kursun M18 planındandır; kendi ortamınızda farklıdır.

### 7.2 Yük dengeleyici port matrisi

Kaynak: `installation-load-balancing-user-infra.adoc`.

| Havuz | Port | Hedef | Yüz | Sağlık kontrolü | Not |
|---|---|---|---|---|---|
| API | 6443 | Bootstrap + control plane | İç + dış | `/readyz` | Katman 4 (TCP), durumsuz, oturum kalıcılığı yok. Bootstrap kurulum bitince havuzdan çıkarılır |
| Machine config | 22623 | Bootstrap + control plane | Yalnız iç | | Dışarıya açılmaz |
| Ingress HTTPS | 443 | Router çalışan node'lar | İç + dış | | Bağlantı tabanlı kalıcılık önerilir; compact'ta hedef control plane node'larıdır |
| Ingress HTTP | 80 | Router çalışan node'lar | İç + dış | | Aynı |

Belgedeki sağlık kontrolü örneği: 5–10 saniyede bir yoklama, 2 başarılı yoklamada sağlıklı, 3 başarısız yoklamada sağlıksız.

### 7.3 İki ağ varyantı: yerleşik VIP veya harici yük dengeleyici

| | V1 — `platform: baremetal` + VIP | V2 — kullanıcının yönettiği yük dengeleyici |
|---|---|---|
| Nasıl çalışır | Cluster, `apiVIPs` ve `ingressVIPs` adreslerini kendi içinde (yerleşik keepalived ile) taşır | HAProxy gibi harici bir yük dengeleyici, bölüm 7.2'deki havuzları taşır |
| DNS | `api` ve `*.apps` VIP'lere çözülür | `api`, `api-int`, `*.apps` yük dengeleyiciye çözülür |
| Koşul | VIP'ler `machineNetwork` içinde olmalı | `platform: none` veya `baremetal` + `loadBalancer.type: UserManaged` (varsayılan `OpenShiftManagedDefault`) |
| SNO | — | `platform: none` + SNO'da yük dengeleyici gerekmez |
| Kursta | M18'de fark dosyası ve anlatım | M18 ana lab (helper'daki HAProxy) |

Kaynaklar: `ipi-install-network-requirements.adoc`, `installation-configuration-parameters.adoc`, `nw-osp-configuring-external-load-balancer.adoc`, `agent-install-load-balancing-none.adoc`.

> **Uyarı:** Tekil `apiVIP` ve `ingressVIP` alanları 4.21'den beri kullanımdan kaldırılmıştır; 4.22 ve 5.0'da çoğul `apiVIPs` ve `ingressVIPs` kullanın. Eski blog yazılarındaki örnekler tekil biçimi gösterebilir.

## 8. Gereken makineler

| Kurulum | Geçici | Kalıcı | Toplam (kurulum anında) |
|---|---|---|---|
| UPI (en az) | 1 bootstrap | 3 control plane + en az 2 compute | 6 |
| UPI compact | 1 bootstrap | 3 control plane, 0 compute | 4 |
| AWS IPI (varsayılan) | 1 bootstrap (installer siler) | 3 control plane + 3 worker | 7 |
| Agent-based HA | — (rendezvous host) | 3 control plane + 2 worker (kursun M18 yolu) | 5 |
| Agent-based / Assisted SNO | — | 1 | 1 |
| OpenShift Local | — | 1 VM | 1 |

UPI'de **1 compute desteklenmez**; 0 (compact) desteklenir. Rol başına kaynaklar: ortak belge T2.

## 9. OpenShift Local katmanları (D3)

OpenShift Local bir **kurulum değil, önceden kurulmuş bir cluster'ın disk görüntüsüdür**. Bundle dosyasının içindeki `crc-bundle-info.json`, bundle'ın hangi `openshift-install` sürümüyle üretildiğini (`openshiftInstallerVersion`) ve hangi `snc` (single node cluster) betik sürümünü kullandığını (`sncVersion`) yazar (`crc` v2.65.0, `pkg/crc/machine/bundle/metadata.go`). `crc start` bir kurulum çalıştırmaz; bu görüntüden bir VM açar, sertifikaları gerekirse yeniler ve cluster'ı hazır hale getirir.

```mermaid
flowchart TB
    subgraph L0["L0 — Google'ın fiziksel sunucusu (görünmez)"]
        subgraph L1["L1 — crc-host: GCP VM · RHEL 10.3 · n2-standard-8 (8 vCPU / 32 GiB)<br/>iç içe sanallaştırma açık"]
            CRC["crc programı<br/>~/.local/bin/crc → crc-2.65.0"]
            DAEMON["crc daemon<br/>(kullanıcı servisi; user-mode ağ)"]
            LV["libvirt (virtqemud) + KVM"]
            CACHE["~/.crc/cache<br/>bundle: crc_libvirt_5.0.0_amd64"]
            MACH["~/.crc/machines/crc<br/>kubeconfig · kubeadmin-password · SSH anahtarı"]
            subgraph L2["L2 — CRC VM (libvirt domain 'crc') · RHCOS"]
                NODE["Tek node: control plane + worker<br/>etcd ×1 · kube-apiserver · router · registry<br/>Operator'lar (izleme varsayılan kapalı)"]
            end
            LV --> L2
            CACHE -- "disk görüntüsü" --> L2
            CRC --> DAEMON
            CRC --> LV
        end
    end
```

| Katman | Ne | Siz ne yönetirsiniz | Kurs ortamında |
|---|---|---|---|
| L0 | Fiziksel sunucu | Hiçbir şey | Google |
| L1 | Host işletim sistemi, libvirt, `crc` | Paketler, kullanıcı, `crc setup`, `crc config` | GCP VM (RHEL 10.3); yerel varyantta kendi bilgisayarınız |
| L2 | CRC VM'i ve içindeki OpenShift | `oc` ile cluster nesneleri | Tek node RHCOS; `crc start` / `crc stop` / `crc delete` |

> **Uyarı — Destek durumu:** OpenShift Local'ın resmî belgesi iç içe sanallaştırmayı desteklemez. Kursun ana prova ortamı (`ENV-01 (GCP VM)`) bu nedenle **deneysel — desteklenmiyor** etiketlidir. Bu katmanın içine bir de OpenShift Virtualization VM'i koymak üç kat iç içe sanallaştırma olur ve bu ortamda çalışmaz (M05, ENV-01 Ek B).

**Kaynaklar (OpenShift Local 2.65.0):** `openshift` preset asgarisi 4 vCPU / 10,5 GB (10752 MiB) / 35 GB; varsayılan disk 31 GiB; kursta `cpus 6`, `memory 24576`, `disk-size 80` (ENV-01 F.3). İzleme varsayılan kapalıdır; açılırsa 14336 MiB bellek önerilir (`versions.yaml`).

## 10. OpenShift Local'da DNS ve uzaktan erişim (D4)

OpenShift Local 2.65.0'da varsayılan ağ kipi (`network-mode`) **`user`**'dır (`pkg/crc/config/settings.go`). Bu kipte CRC VM'inin ağ yığını `crc daemon` kullanıcı servisinin içinde çalışır. `crc start`, VM açılırken host'ta port yönlendirmeleri kurar: API (6443) ve VM'e SSH (2222) yalnızca `127.0.0.1`'de, uygulama portları (443, 80) host'un **bütün arayüzlerinde** dinlenir; `crc setup` 1024 altı portlar için `crc` programına `cap_net_bind_service` yeteneği verir (`pkg/crc/machine/vsock.go`, `pkg/crc/preflight/preflight_linux.go`). Adlar host'un `/etc/hosts` dosyasına `127.0.0.1` olarak yazılır (`modify-hosts-file` ayarı); yeni Route adlarını `crc daemon` kendisi ekler (`cmd/crc/cmd/daemon.go`). Gerçek bir DNS sunucusu yoktur.

```mermaid
flowchart LR
    subgraph MAC["Mac (sizin bilgisayarınız)"]
        BR["Tarayıcı<br/>(SOCKS proxy, uzak DNS)"]
        OC["oc<br/>HTTPS_PROXY=socks5h://127.0.0.1:1080"]
        TUN["ssh -D 1080"]
    end
    subgraph VM["crc-host (GCP VM)"]
        SSHD["sshd :22"]
        HOSTS["/etc/hosts<br/>127.0.0.1 api.crc.testing<br/>127.0.0.1 console-openshift-console.apps-crc.testing<br/>127.0.0.1 oauth-openshift.apps-crc.testing …"]
        FWD["crc daemon port yönlendirmesi<br/>127.0.0.1:6443 · 127.0.0.1:2222<br/>*:443 · *:80 (bütün arayüzler)"]
        subgraph CRCVM["CRC VM"]
            API["kube-apiserver :6443"]
            RTR["router :443 / :80"]
        end
    end
    BR --> TUN
    OC --> TUN
    TUN -- "yalnız port 22<br/>(IAP veya IP kısıtlı)" --> SSHD
    SSHD -- "ad çözümü VM'de" --> HOSTS
    HOSTS --> FWD
    FWD --> API
    FWD --> RTR
```

**Bu diyagramdan çıkan üç ders:**

1. **Adlar sabittir:** cluster adı `crc`, alan adları `crc.testing` (API) ve `apps-crc.testing` (uygulamalar) `crc` kaynak kodunda sabittir (`ClusterDomain = ".crc.testing"`, `AppsDomain = ".apps-crc.testing"`). Gerçek cluster'da `api.<cluster>.<alan>` ve `*.apps.<cluster>.<alan>` biçimini siz seçersiniz. OpenShift Local'da uygulama alanının `apps.crc.testing` değil `apps-crc.testing` olduğuna dikkat edin.
2. **Joker kayıt yoktur:** `/etc/hosts` joker (`*`) kayıt desteklemez; her Route adı ayrı bir satır ister. Gerçek cluster'da `*.apps` için tek bir joker DNS kaydı yeterlidir.
3. **`dig` ile `getent` farklıdır:** `dig` doğrudan DNS sunucusuna sorar ve `/etc/hosts`'u okumaz; `getent hosts` ise sistemin çözümleyicisini (önce `/etc/hosts`) kullanır. OpenShift Local'da `dig api.crc.testing` sonuç vermez, `getent hosts api.crc.testing` `127.0.0.1` döner (LAB-16-04).

> **Uyarı:** OpenShift Local'ın resmî "uzak sunucu" prosedürü yalnızca yerel ağda uygulanmak içindir. Host 443 ve 80'i zaten bütün arayüzlerde dinlediği için uygulamalarınızı internetten ayıran şey bulut güvenlik duvarıdır. Bulut VM'inde 80, 443 veya 6443 portlarını internete açmayın; Mac'ten erişim yalnızca SSH tüneliyle yapılır (ENV-01 G.2–G.5).

## 11. OpenShift Local, SNO ve HA cluster karşılaştırması (T3)

| Özellik | OpenShift Local | SNO | HA cluster (3+N) |
|---|---|---|---|
| Nasıl oluşur | Önceden kurulmuş disk görüntüsü (`crc start`) | Kurulum programı (Agent-based, Assisted) | Kurulum programı (IPI, UPI, Agent-based, Assisted) |
| Node sayısı | 1 VM | 1 | 3 control plane + N worker |
| etcd üye sayısı | 1 | 1 | 3 (bir üye kaybını tolere eder) |
| Yüksek erişilebilirlik | Yok | Yok | Var |
| Yükseltme | **Yok**: yeni sürüm = sil ve yeniden oluştur | Desteklenir | Desteklenir |
| Adlar ve DNS | Sabit `crc.testing`; host'un `/etc/hosts` dosyası | Sizin alan adınız; gerçek DNS | Sizin alan adınız; gerçek DNS + yük dengeleyici veya VIP |
| Cluster izleme (monitoring) | Varsayılan kapalı; açılabilir, sonradan kapatılamaz | Açık | Açık |
| Node eklemek | Yok | Worker eklenebilir (4.11+; Assisted/OpenShift Cluster Manager, API veya elle; bağlantısız Agent-based cluster'ında Cluster Manager yolu yok — `nodes/nodes/nodes-sno-worker-nodes.adoc`) | Var |
| Destek | Yalnızca yerel geliştirme ve test; iç içe sanallaştırma desteklenmez | Desteklenen topoloji | Desteklenen topoloji |
| Abonelik | Red Hat hesabı + pull secret, ücretsiz | OpenShift aboneliği veya 60 günlük değerlendirme | Aynı |
| Kursta | `ENV-01` (M05–M16) | `ENV-04 (GCP VM)` (LAB-18-07) | `ENV-08`, `ENV-07 (tek host)`, `ENV-10 (AWS IPI)` (M17–M18) |

LAB-16-05, OpenShift Local sütununu kendi cluster'ınızdan kanıtla doldurmanızı ister.

## 12. 4.22 ile 5.0 arasındaki mimari farklar

Mimari (varlık zinciri, bootstrap akışı, DNS ve yük dengeleme, topolojiler, Agent-based komutları) iki sürümde **aynıdır**. Değişen, node'larda çalışan işletim sistemidir: 4.22'nin varsayılanı RHCOS 9.8 (RHEL 9.8 tabanı), 5.0'ın varsayılanı RHCOS 10.2 (RHEL 10.2 tabanı). Bunu `install-config.yaml` içindeki `osImageStream` alanı (`rhel-9` / `rhel-10`) belirler; alan boş bırakılırsa varsayılan kullanılır: 4.22 kurulum programında sabit `rhel-9` (`release-4.22`, `DefaultOSImageStream`), 5.0 kurulum programında sürümün ana numarasından türetilen `rhel-10` (`release-5.0`, `pkg/rhcos/stream.go`). Tam tablo: ortak belge bölüm 7.

## 13. Slayt tasarımı için notlar

| Diyagram | Slayt bölümü | İnfografik önerisi |
|---|---|---|
| D1-a varlık zinciri | S1 | Soldan sağa dört "dosya kartı" (install-config → manifests → Ignition → cluster); her kartın altında komut adı; pull secret ve `auth/` kartlarında kilit simgesi |
| D1-b bootstrap akışı | S1 | Üç sütun (bootstrap / control plane / worker), on numaralı adım; bootstrap sütunu sonda soluklaşır |
| D1-c yöntemler | S2 | Dört yatay şerit; her adımın rengi "installer" ya da "siz" olarak iki renkte |
| D1-d topolojiler | S3 | Beş kutu grubu; etcd üyeleri ayrı simge; HA kutusunda "1 üye kaybı tolere" etiketi |
| D2 uç noktalar | S4 | Üç ad → iki yük dengeleyici → node grupları; 22623'ü "yalnız iç" diye vurgulayın |
| D3 katmanlar | S6 | İç içe üç kutu (L0 ⊃ L1 ⊃ L2), sağda "siz ne yönetirsiniz" sütunu |
| D4 ağ | S7 | Mac → tünel → VM → `/etc/hosts` → 127.0.0.1 → CRC VM; kapalı portlar üzerinde çarpı |
| T3 | S6, S8 | Üç sütunlu karşılaştırma kartı |

## 14. Kaynaklar

2026-12-08 tarihinde okundu. OpenShift belgeleri: `https://github.com/openshift/openshift-docs/blob/<dal>/modules/<dosya>`, `<dal>` = `enterprise-4.22` veya `enterprise-5.0`.

- Kurulum programı ve süreç: `about-the-installation-program.adoc`, `installation-process.adoc`, `installation-process-details.adoc`, `installation-overview.adoc`
- DNS ve yük dengeleme: `installation-dns-user-infra.adoc`, `installation-load-balancing-user-infra.adoc`, `ipi-install-network-requirements.adoc`, `installation-configuration-parameters.adoc`, `nw-osp-configuring-external-load-balancer.adoc`, `agent-install-load-balancing-none.adoc`
- Topolojiler ve Agent-based: `understanding-agent-install.adoc`, `install-sno-requirements-for-installing-on-a-single-node.adoc`, `rn-ocp-release-notes-technology-preview.adoc`
- Installer kaynak kodu (`release-4.22`, `release-5.0`): `cmd/openshift-install/create.go`, `pkg/explain/cmd.go`, `pkg/types/installconfig.go`, `pkg/rhcos/stream.go` — <https://github.com/openshift/installer>
- OpenShift Local v2.65.0 kaynak kodu: `pkg/crc/constants/constants.go` (adlar, dosya yolları), `pkg/crc/config/settings.go` (ayar anahtarları, varsayılan `network-mode`), `pkg/crc/machine/bundle/metadata.go` (`crc-bundle-info.json`), `pkg/crc/machine/libvirt/constants.go` — <https://github.com/crc-org/crc/tree/v2.65.0>
- Kurs ortamı: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md) (Mimari, F.3, G.2–G.5)
