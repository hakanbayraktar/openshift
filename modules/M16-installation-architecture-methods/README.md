# M16 — Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum

Bu ders notu, bir OpenShift cluster'ının nasıl doğduğunu anlatır: kurulum programının hangi dosyaları hangi sırayla ürettiğini, geçici bootstrap makinesinin ne işe yaradığını, IPI, UPI, Agent-based ve Assisted yöntemlerinin altyapı sorumluluğunu nasıl paylaştırdığını, topolojileri ve her cluster'ın ihtiyaç duyduğu DNS adlarıyla yük dengeleyiciyi. İkinci yarıda bu bilgiyi elinizdeki tek cluster'a, OpenShift Local'a uygular; onu kurar, yapılandırır, içini açar ve neyi yapamadığını kanıtla gösterirsiniz.

> **Seviye:** Seviye 2 — Orta / Yönetici · **Süre:** ~8,25 saat (teori 175 dk + lab 320 dk) · **Durum:** DOCUMENTED
> **Uyumlu ortamlar:** Kâğıt / tarayıcı · Linux iş istasyonu (kursta `crc-host`) · `ENV-01 (GCP VM)` OpenShift Local (kursun ana prova ortamı: GCP'deki RHEL 10.3 VM; **deneysel — desteklenmiyor**) · `ENV-01 (yerel)` (donanımı yeten öğrenci)
> **Gerekli yetki:** Host'ta `sudo` yetkili normal kullanıcı; OpenShift Local'da `kubeadmin` (cluster-admin). Developer Sandbox'ta (`ENV-00`) cluster-admin olmadığı için Blok B lablarının hiçbiri Sandbox'ta yapılamaz.
> **Ön koşul modüller:** M04 (Kubernetes temelleri), M05 (Red Hat ekosistemi, pull secret), M09 (OpenShift mimarisi; bu modülden önce işlenir); önerilen M01 (systemd, SELinux), M02 (DNS, port, `dig`, `curl`). Bu modülün ihtiyaç duyduğu mimari bilginin kısa özeti bölüm 3.1'de, ayrıntısı M09'dadır.

> **Not — Doğrulama ve bakım:** Sürüm, kaynak, yöntem ve komut bilgileri OpenShift 4.22 ve 5.0 belgelerinin kaynak deposundan (`openshift/openshift-docs`, `enterprise-4.22` ve `enterprise-5.0` dalları), `openshift/installer` ve `crc-org/crc` kaynak kodundan ve `mirror.openshift.com`'dan **2026-12-08** tarihinde doğrulandı. docs.redhat.com otomatik erişime kapalı olduğu için yayımlanmış sayfaların kaynak dosyaları kullanıldı (bölüm 15). Doğrulanamayan maddeler **"doğrulanmalı"** diye işaretlidir. Bu modül hiçbir fiyat vermez.

> **Uyarı — Pull secret gerekir:** LAB-16-03, LAB-16-04 (ikinci yarısı), LAB-16-05 ve LAB-16-06'nın bir kısmı çalışan bir OpenShift Local cluster'ı ister; bunun için Red Hat hesabınızdan indireceğiniz **pull secret** gerekir (M05 bölüm 5.6.7, ENV-01 Faz F). LAB-16-01 ve LAB-16-02 pull secret olmadan yapılır.

## İçindekiler

1. [Genel Bakış](#1-genel-bakış)
2. [Öğrenme Hedefleri](#2-öğrenme-hedefleri)
3. [Ön Koşullar](#3-ön-koşullar)
4. [Terimler](#4-terimler)
5. [Konu Anlatımı](#5-konu-anlatımı)
   - **Blok A — Kurulum mimarisi ve yöntemleri:** 5.1 Bir kurulumun anatomisi · 5.2 Kurulum sırası: bootstrap'tan CVO'ya · 5.3 Altyapıyı kim sağlar? · 5.4 Yöntem ailesi ve karar · 5.5 Topolojiler ve kaynaklar · 5.6 Uç noktalar, DNS ve yük dengeleyici · 5.7 Sürüm, destek, abonelik ve bağlantısız kurulum
   - **Blok B — Yerel kurulum: OpenShift Local derinlemesine:** 5.8 OpenShift Local nedir, ne değildir · 5.9 Bundle, preset, `crc setup` ve `crc config` · 5.10 Ağ, DNS ve uzaktan erişim · 5.11 İki sürüm: 4.22 ↔ 5.0 · 5.12 Yaşam döngüsü: başlatma, durdurma, silme · 5.13 Tek node'un içi · 5.14 Sorun giderme yaklaşımı
6. [Mimari](#6-mimari)
7. [Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu](#7-desteklenen--desteklenmeyen-yapılandırmalar-ve-sürüm-uyumu)
8. [Uygulamalı Çalışma](#8-uygulamalı-çalışma)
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

M05'te OpenShift'in bir ürün ailesi olduğunu, M06–M08'de (veya ENV-01 kılavuzunda) hazır bir cluster'ı kullanmayı gördünüz. Şimdiye kadar cluster hep **vardı**. Bu modülde soruyu tersine çeviriyoruz: cluster nereden geldi?

Bir kurumda "OpenShift kuracağız" dendiğinde ilk toplantıda şu sorular sorulur: Kurulumu installer mı yapsın, biz mi? Sunucular bulutta mı, veri merkezinde mi? Kurulum anında internet olacak mı? Kaç sunucu gerekiyor, ne büyüklükte? DNS'e hangi kayıtları girmemiz, yük dengeleyiciye hangi portları açmamız gerekiyor? 4.22 mi, 5.0 mı? Bu modül bu soruları doğru terimlerle yanıtlamanızı sağlar.

Modül iki bloktan oluşur:

- **Blok A — Kurulum mimarisi ve yöntemleri (teori ağırlıklı).** Her kurulumun ortak yapı taşları ve sırası; IPI, UPI, Agent-based Installer, Assisted Installer; SNO, compact, 3+N ve diğer topolojiler; `api`, `api-int`, `*.apps` adları ve yük dengeleyici; destek, abonelik, bağlantısız kurulum. Blok A sonunda bir müşteri senaryosu için kurulum yöntemi seçip kararınızı bir **mimari karar kaydı** (ADR) ile gerekçelendirirsiniz.
- **Blok B — Yerel kurulum: OpenShift Local derinlemesine (lab ağırlıklı).** OpenShift Local'ı kurar, kaynaklarını yapılandırır, 4.22 ile 5.0 arasında geçiş yapar; bundle'ı, libvirt VM'ini, DNS adlarını, kubeconfig'i ve tek node'un içini (statik Pod'lar, etcd, ClusterOperator'lar) inceler; Blok A'daki kavramların burada nasıl "küçültüldüğünü" görür ve OpenShift Local'ın neyi yapamadığını kanıtla listelersiniz.

> **Not — Kapsam sınırı:** Bu modülde çok node'lu bir cluster **kurmazsınız**. AWS üzerinde IPI kurulumu M17'de, bare metal'de Agent-based ve Assisted kurulum M18'de yapılır. Bu modülün görevi, o iki modüle girmeden önce kafanızda doğru haritayı oluşturmak ve elinizdeki tek cluster'ı tanımaktır. Cluster yaşam döngüsü (yükseltme, sertifika döngüsü, node ekleme) M19'dadır.

## 2. Öğrenme Hedefleri

Bu modülün sonunda katılımcı:

- **H1** — IPI, UPI, Agent-based, Assisted, SNO, compact, Hosted Control Planes ve bağlantısız (disconnected) kurulumu **karşılaştırır**; her birinde altyapıyı kimin sağladığını **açıklar**.
- **H2** — Bir kurulumun ortak yapı taşlarını (release image, pull secret, `install-config.yaml`, Ignition, bootstrap, RHCOS, CVO, kubeconfig) ve sırasını **açıklar**.
- **H3** — `api`, `api-int`, `*.apps` uç noktalarının ve yük dengeleyicinin rolünü **çizer**.
- **H4** — OpenShift Local'ı **kurar**, kaynaklarını **yapılandırır**, 4.22 ile 5.0 arasında **geçiş yapar**.
- **H5** — OpenShift Local'ın iç yapısını (bundle, VM, DNS, tek node) **inceler** ve yapamadıklarını kanıtla **listeler**.
- **H6** — Verilen müşteri senaryosu için kurulum yöntemi **seçer** ve kararı ADR ile **gerekçelendirir**.

### Hedef izlenebilirlik tablosu

| Hedef | Ders notu | Lab | Değerlendirme | Mini proje |
|---|---|---|---|---|
| H1 | 5.3, 5.4, 5.5, 5.7 | LAB-16-01 | Yöntem–senaryo eşleştirme | Karar matrisi |
| H2 | 5.1, 5.2 | LAB-16-02 | "Kurulum sırası" sıralama sorusu | — |
| H3 | 5.6, 5.10 | LAB-16-04 (Adım 4) | Uç nokta çizimi | DNS/yük dengeleyici taslağı |
| H4 | 5.9, 5.11, 5.12 | LAB-16-03 | Uygulamalı (kanıt) | — |
| H5 | 5.8, 5.13 | LAB-16-04, LAB-16-05, LAB-16-06 | Kanıt tablosu | — |
| H6 | 5.4, 12 | LAB-16-01 | ADR rubriği | ADR |

## 3. Ön Koşullar

- **Bilgi:** M04'teki Pod, Deployment, Service, Namespace, control plane ve node kavramları; M05'teki RHCOS, Ignition, CVO, pull secret ve OpenShift Local tanımları; M02'deki DNS kaydı türleri (A, PTR, joker kayıt), port ve `dig`. Bölüm 3.1, M09'daki mimari bilginin bu modül için gereken kısa özetidir; ayrıntısı M09'dadır.
- **Hesap:** Ücretsiz Red Hat hesabı ve pull secret (M05 5.6.7). Bu modül **ücretli bir OpenShift aboneliği veya değerlendirme (trial) başlatmanızı istemez**; 60 günlük değerlendirmeyi gerçekten cluster kuracağınız modüle (M17 veya M18) saklayın (M05 5.6.4).
- **Ortam (Blok B):** `ENV-01 (GCP VM)` kılavuzunun Faz A–E'si tamamlanmış olmalı: GCP'de `crc-host` adlı RHEL 10.3 VM (n2-standard-8, iç içe sanallaştırma açık), iki OpenShift Local sürümü (2.65.0 → OpenShift 5.0.0, 2.64.0 → OpenShift 4.22.14) kurulu ve `crc setup` tamam: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md). Kendi bilgisayarınızda çalışıyorsanız en az 4 fiziksel çekirdek, 10,5 GB boş bellek ve 35 GB boş disk (OpenShift Local'ın resmî asgarisi); kursun önerisi 6 vCPU ve 24 GiB'tır.
- **Araçlar:** `curl`, `tar`, `sha256sum`, `jq` (yoksa `sudo dnf -y install jq`; kurulum sahibin onayıyla yapılır), `dig` (`bind-utils`, M02).

> **Uyarı — Maliyet:** `crc-host` VM'i **ücretlidir** (makine, RHEL PAYG lisansı, disk). Her çalışma sonunda `crc stop` ve VM'i durdurun (ENV-01 H.2). Bu modül fiyat vermez.

### 3.1 Asgari ön bilgi: control plane, worker, etcd, ClusterOperator

Bu modülün ihtiyaç duyduğu özet (ayrıntısı ve kanıt labları M09'dadır):

- **Control plane node'u** (OpenShift belgelerinde ve kurulum dosyalarında hâlâ `master` adıyla da geçer) cluster'ın beynini taşır: API sunucusu (`kube-apiserver`), denetleyiciler (`kube-controller-manager`), zamanlayıcı (`kube-scheduler`) ve **etcd**. Bu bileşenler OpenShift'te node'un diskindeki manifest dosyalarından kubelet'in doğrudan başlattığı **statik Pod**'lar (static pod) olarak çalışır; API sunucusu çökse bile kubelet onları yeniden başlatabilir.
- **Compute node'u** (worker) uygulama Pod'larını çalıştırır. Compact cluster'da worker yoktur; control plane node'ları iş yükü de çalıştırır.
- **etcd**, cluster'ın bütün durumunu tutan anahtar–değer veritabanıdır (M04). Üç üyeli etcd, yazma için üyelerin **çoğunluğunun** (quorum) ayakta olmasını ister: 3 üyede 2. Bu yüzden 3 control plane bir node kaybını tolere eder, tek node'lu cluster hiçbirini tolere etmez. Çift sayı (2 veya 4 üye) dayanıklılığı artırmaz; iki node'lu topolojilerin ayrıca bir **arbiter** veya **fencing** mekanizması istemesinin nedeni budur (5.5).
- **ClusterOperator**: OpenShift'in her platform bileşeni (ağ, Ingress, Console, kimlik doğrulama, image registry, etcd…) kendi Operator'ı tarafından yönetilir. Her biri `oc get clusteroperators` (kısaca `oc get co`) listesinde bir satırdır ve üç durum taşır: `AVAILABLE`, `PROGRESSING`, `DEGRADED`. Sağlıklı cluster'da hepsi `True / False / False`'tur.
- **Cluster Version Operator (CVO)** bu Operator'ların hepsinin üstündedir: release image'daki manifest'leri uygular ve cluster'ı o sürümde tutar. `oc get clusterversion` CVO'nun gözünden cluster'ın sürümünü gösterir.

> **Not — Ayrıntısı M09'da:** Bu özetin tam hali M09'dadır (OpenShift Mimarisi; M16'dan önce işlenir): control plane bileşenleri ve namespace'leri [M09 README 5.2](../M09-openshift-architecture/README.md#52-control-plane-bileşenleri), statik Pod ↔ Operator ↔ revizyon ilişkisi [5.3](../M09-openshift-architecture/README.md#53-statik-pod-operator-operand-revizyon), etcd çoğunluğu ve lider [5.4](../M09-openshift-architecture/README.md#54-etcd), CVO ve `ClusterOperator` koşulları [5.9](../M09-openshift-architecture/README.md#59-operator-modeli-cvo-ve-clusteroperator). Uygulaması [LAB-09-01](../M09-openshift-architecture/labs/LAB-09-01-control-plane-component-discovery.md) ve [LAB-09-03](../M09-openshift-architecture/labs/LAB-09-03-clusterversion-clusteroperators.md)'tedir. M09 aynı nesnelere "ne iş yapar, kim başlatır?" sorusuyla bakar; LAB-16-05 ise "OpenShift Local'da gerçek bir cluster'dan ne farklı?" sorusunu sorar.

## 4. Terimler

Yeni terimler `docs/glossary.md` sözlüğüne eklenmek üzere ayrıca bildirilmiştir.

| Terim | Açıklama |
|---|---|
| kurulum programı (installation program, `openshift-install`) | Kurulum dosyalarını adım adım cluster'a dönüştüren Go programı. Her sürümü belirli bir release image'a sabitlidir. |
| sürüm imajı (release image) | Bir OpenShift sürümünün bütün bileşen image'larını ve manifest'lerini tek bir digest altında toplayan image. Örnek: 5.0.3 → `quay.io/openshift-release-dev/ocp-release@sha256:2537…`. |
| kurulum yapılandırma dosyası (`install-config.yaml`) | Cluster adı, temel alan adı, ağ aralıkları, platform, makine sayıları, pull secret ve SSH anahtarını tutan dosya. `apiVersion: v1`. Kurulum programı çalışınca **tüketilir**. |
| Ignition yapılandırma dosyası (Ignition config) | RHCOS'un ilk açılışta yalnızca bir kez okuduğu, diski ve dosyaları yapılandıran JSON. `bootstrap.ign`, `master.ign`, `worker.ign`. İçinde sertifikalar vardır; sırdır. |
| bootstrap makinesi (bootstrap machine) | Kurulum sırasında geçici etcd ve geçici control plane'i taşıyan, işi bitince kapatılan makine. |
| machine config server | Node'lara Ignition yapılandırmasını sunan servis; port 22623. Yalnızca cluster içinden erişilir. |
| installer tarafından sağlanan altyapı (installer-provisioned infrastructure, IPI) | Kurulum programının sunucuları, ağı, DNS'i ve yük dengeleyiciyi kendisinin oluşturduğu yöntem. |
| kullanıcı tarafından sağlanan altyapı (user-provisioned infrastructure, UPI) | Bütün altyapıyı sizin hazırladığınız; kurulum programının yalnızca dosya ürettiği yöntem. |
| Agent tabanlı kurulum programı (Agent-based Installer, ABI) | `openshift-install agent create image` ile bir ISO üreten; host'ların bu ISO'dan açılıp kurulumu kendi aralarında yürüttüğü yöntem. Bağlantısız ortamlar için tasarlanmıştır. |
| rendezvous host | Agent-based kurulumda Assisted Service'i çalıştıran ve bootstrap rolünü üstlenen control plane host'u; en son yeniden başlayıp cluster'a katılır. |
| Assisted Installer | Red Hat Hybrid Cloud Console'dan web arayüzüyle yürütülen kurulum hizmeti; host'lar bir discovery ISO'dan açılır. |
| discovery ISO | Assisted Installer'ın host'ları tanıyıp kuruluma hazırlamak için ürettiği açılış görüntüsü. |
| tek node'lu OpenShift (Single Node OpenShift, SNO) | Control plane ve worker rollerinin tek makinede olduğu topoloji. Yüksek erişilebilirlik yoktur. |
| compact cluster (üç node'lu cluster) | Üç control plane node'unun iş yükü de çalıştırdığı, worker'sız topoloji. |
| arbiter node | İki node'lu topolojide etcd çoğunluğunu sağlayan, iş yükü çalıştırmayan küçük üçüncü node. |
| fencing | Sağlıksız bir node'u (genellikle BMC üzerinden) güvenle kapatma; iki node + fencing (TNF) topolojisinin temeli. |
| barındırılan control plane (hosted control planes, HCP) | Control plane'in ayrı bir yönetim cluster'ında Pod olarak çalıştığı model (M05'te tanıtıldı). |
| platform türü (platform type) | `install-config.yaml`'daki `platform:` alanı: `aws`, `baremetal`, `none`, `vsphere`, `nutanix`, `external` vb. Installer'ın altyapıyla ne kadar bütünleşeceğini belirler. |
| sanal IP (virtual IP, VIP) | Belirli bir makineye bağlı olmayan, cluster içinde sağlıklı bir node'a taşınan IP adresi; `apiVIPs`, `ingressVIPs`. |
| `api-int` | API sunucusunun yalnızca cluster içinden kullanılan adı (`api-int.<cluster>.<alan>`). |
| joker kayıt (wildcard record) `*.apps` | Bütün uygulama `Route`'larını Ingress yük dengeleyiciye yönlendiren tek DNS kaydı. |
| sertifika imzalama isteği (certificate signing request, CSR) | Node'un kubelet sertifikası için API'ye gönderdiği istek; UPI'de kurulum sırasında elle onaylanır. |
| bağlantısız kurulum (disconnected / restricted network installation) | Kurulum ve işletimin internete erişmeden, bir **mirror registry**'deki image'larla yapıldığı kurulum. |
| mirror registry, `oc-mirror` | Release ve Operator image'larının iç ağdaki bir registry'ye kopyalanması ve bunu yapan araç (v2 önerilir). |
| birinci gün / ikinci gün (day 1 / day 2) | Kurulum anında verilen kararlar (day 1, çoğu sonradan değiştirilemez) ile kurulumdan sonra yapılan işletim işleri (day 2). |
| mimari karar kaydı (Architecture Decision Record, ADR) | Bir mimari kararın bağlamını, seçenekleri, kararı ve sonuçlarını kısa ve kalıcı biçimde yazan belge. |
| bundle (OpenShift Local) | OpenShift Local'ın önceden kurulmuş cluster disk görüntüsünü ve meta verisini taşıyan dosya (`crc_libvirt_5.0.0_amd64.crcbundle`). |
| preset (OpenShift Local) | OpenShift Local'ın çalıştıracağı ürün: `openshift`, `microshift`, `okd`. |
| user-mode ağ kipi (user-mode networking) | OpenShift Local'ın varsayılan ağ kipi: CRC VM'inin ağ yığını host'taki kullanıcı servisinin (`crc daemon`) içinde çalışır; API (6443) host'un `127.0.0.1` adresinden, uygulama adresleri (443, 80) host'un bütün arayüzlerinden sunulur. |
| statik Pod (static pod) | API sunucusu yerine kubelet'in node'daki bir manifest dosyasından doğrudan başlattığı Pod. Control plane bileşenleri böyle çalışır. |
| quorum (çoğunluk) | Dağıtık bir sistemin (etcd) karar alabilmesi için ayakta olması gereken üye çoğunluğu. |

## 5. Konu Anlatımı

### Blok A — Kurulum mimarisi ve yöntemleri

### 5.1 Bir kurulumun anatomisi

**Sorun:** "OpenShift kurulumu" dendiğinde bir yazılım paketinin sunucuya kurulması gelir akla. Oysa OpenShift node'larına paket kurulmaz; node'lar değişmez bir işletim sistemiyle (RHCOS) açılır ve ilk açılışta ne olacaklarını bir yapılandırma dosyasından öğrenir. Peki o dosyayı kim üretir, içinde ne vardır, hangi bilgilerden türetilir?

**Cevap: kurulum, dosyaların dönüşümüdür.** Resmî belge kurulum programını şöyle tanımlar: "bir dizi varlık (asset) üzerinde bir dizi dosya dönüşümü yapan bir Go programı". Kurulum programı üç dosya kümesi kullanır: kurulum yapılandırma dosyası (`install-config.yaml`), Kubernetes manifest'leri ve makine türü başına Ignition dosyaları. Yapılandırma dosyası manifest'lere, manifest'ler Ignition dosyalarına dönüştürülür; cluster bu Ignition dosyalarıyla açılan makinelerden oluşur.

Her kurulumun yapı taşları, sırasıyla:

| # | Yapı taşı | Ne işe yarar | Sizin göreviniz |
|---|---|---|---|
| 1 | **Release image** | Sürümün bütün bileşen image'ları ve manifest'leri. `openshift-install` programının her sürümü tek bir release image'a sabitlidir. | Doğru sürümün kurulum programını indirmek (LAB-16-02) |
| 2 | **Pull secret** | Release image'ı ve bileşenlerini Red Hat registry'lerinden çekme kimliği | Hesabınızdan indirip sır olarak korumak |
| 3 | **`install-config.yaml`** | Cluster'ın kimliği ve birinci gün kararları | Yazmak, **yedeklemek** (program dosyayı tüketir) |
| 4 | **Manifest'ler** | Kurulumun Kubernetes nesneleri | Çoğunlukla dokunmamak; yalnızca belgelenmiş prosedürlerle değiştirmek |
| 5 | **Ignition dosyaları** | RHCOS'un ilk açılış yapılandırması (bootstrap, master, worker) | UPI'de bir HTTP sunucusundan sunmak; IPI/Agent'ta installer veya ISO halleder |
| 6 | **Bootstrap** | Geçici etcd ve geçici control plane | UPI'de makineyi oluşturmak ve işi bitince kaldırmak |
| 7 | **RHCOS** | Node işletim sistemi | Sürüme uygun RHCOS görüntüsüyle açmak |
| 8 | **CVO** | Release image'daki manifest'leri uygulayıp Operator'ları kurar | İzlemek (`oc get clusterversion`, `oc get co`) |
| 9 | **kubeconfig ve `kubeadmin`** | Kurulumun ürettiği ilk yönetici kimlikleri | Güvenle saklamak, sonra gerçek kimlik sağlayıcısına geçmek (M10) |

> **Uyarı — Belgelenmemiş değişiklik desteklenmez:** Belge, kurulum sırasında manifest'leri ve Ignition dosyalarını değiştirebileceğinizi ama bu değişikliklerin uygunluğunu doğrulayan bir mekanizma olmadığını; belgelenmiş bir prosedür izlemiyorsanız veya Red Hat destek ekibi istemiyorsa bunun **desteklenmediğini** söyler. "Bir manifest'i elle düzelttim, kurulum geçti" bir başarı değil, bir risktir.

#### Bir `install-config.yaml` örneği

Aşağıdaki dosya, kursun M18'de kullanacağı örnek değerlerle (cluster adı `ocp`, alan adı `lab.example.com`) üç control plane ve iki worker'lı bir cluster'ı tanımlar. Platform `none`: installer altyapıyla hiç bütünleşmez; DNS ve yük dengeleyici sizindir. Bu dosyayı bu modülde **kullanmazsınız**; alanları tanımak için okuyun.

```yaml
apiVersion: v1
baseDomain: lab.example.com          # temel alan adı
metadata:
  name: ocp                          # cluster adı → api.ocp.lab.example.com
controlPlane:
  name: master
  replicas: 3
compute:
- name: worker
  replicas: 2
networking:
  networkType: OVNKubernetes
  machineNetwork:
  - cidr: 192.168.100.0/24           # node'ların gerçek ağı
  clusterNetwork:
  - cidr: 10.128.0.0/14              # Pod IP'leri
    hostPrefix: 23
  serviceNetwork:
  - 172.30.0.0/16                    # Service IP'leri
platform:
  none: {}
# osImageStream: rhel-10             # optional; default depends on the release (4.22: rhel-9, 5.0: rhel-10)
pullSecret: '<PULL_SECRET_JSON>'     # never commit the real value
sshKey: '<SSH_PUBLIC_KEY>'
```

**Açıklama:**

- `apiVersion: v1`: `install-config.yaml`'ın şema sürümü; 4.22 ve 5.0'da aynıdır (`openshift/installer`, `InstallConfigVersion = "v1"`).
- `baseDomain` + `metadata.name`: Cluster'ın bütün adları bu ikisinden türetilir: `api.ocp.lab.example.com`, `api-int.ocp.lab.example.com`, `*.apps.ocp.lab.example.com`. Kurulumdan sonra **değiştirilemez**.
- `controlPlane.replicas` / `compute[].replicas`: Topolojiyi belirler. `3` + `0` compact, `1` + `0` SNO, `3` + `2` HA.
- `networking`: Üç ayrı ağ vardır ve **çakışmamalıdır**: `machineNetwork` (node'ların bağlı olduğu gerçek ağ), `clusterNetwork` (Pod IP'leri; `hostPrefix: 23` her node'a /23'lük bir dilim verir), `serviceNetwork` (Service IP'leri). Kurum ağınızda 10.128.0.0/14 veya 172.30.0.0/16 zaten kullanılıyorsa bu alanları değiştirmeniz gerekir; kurulumdan sonra değiştirmek ya çok zordur ya da imkânsızdır.
- `platform.none`: Installer hiçbir altyapı API'sine bağlanmaz. AWS'de `platform.aws`, bare metal'de VIP'li kurulumda `platform.baremetal` yazılır (M17, M18).
- `osImageStream`: Node'ların hangi RHCOS akışıyla açılacağı (`rhel-9` veya `rhel-10`). Yazılmazsa varsayılan kullanılır: 4.22 kurulum programında varsayılan sabittir (`DefaultOSImageStream = rhel-9`, `release-4.22` dalı); 5.0 kurulum programı varsayılanı sürümün ana numarasından türetir ve 5.x için `rhel-10` seçer (`release-5.0` dalı, `pkg/rhcos/stream.go`).
- `pullSecret`, `sshKey`: Dosyanın sır taşıyan iki alanı. Bu yüzden `install-config.yaml` hiçbir zaman repoya girmez.

> **İpucu:** Her alanın resmî açıklamasını, internete veya belgeye gitmeden kurulum programının kendisinden okuyabilirsiniz: `openshift-install explain installconfig` ve `openshift-install explain installconfig.networking` (LAB-16-02). Program yalnızca `installconfig` kaynağını açıklar.

### 5.2 Kurulum sırası: bootstrap'tan CVO'ya

**Sorun:** Bir Kubernetes cluster'ında API sunucusu etcd'ye, etcd çalışan bir node'a, node da API sunucusuna kaydolmaya ihtiyaç duyar. Hiçbir şey yokken ilk control plane nasıl ayağa kalkar? Bu "tavuk mu yumurta mı" sorusudur.

**Cevap: geçici bir iskele kurulur ve sonra sökülür.** OpenShift bu iskeleye **bootstrap** der. Resmî belgedeki on adım (`installation-process-details.adoc`):

1. Bootstrap makinesi açılır ve control plane makinelerinin açılması için gereken kaynakları sunmaya başlar. *(Kendi altyapınızda bu adım elle müdahale ister.)*
2. Bootstrap, tek üyeli bir etcd ve geçici bir Kubernetes control plane başlatır.
3. Control plane makineleri bu kaynakları bootstrap'tan alır ve açılışlarını tamamlar. *(Kendi altyapınızda elle müdahale.)*
4. Geçici control plane, kalıcı control plane'i control plane makinelerine yerleştirir.
5. Cluster Version Operator (CVO) çalışır ve etcd Operator'ını kurar; etcd Operator'ı etcd'yi bütün control plane node'larına ölçekler.
6. Geçici control plane kapanır ve denetimi kalıcı control plane'e devreder.
7. Bootstrap, OpenShift bileşenlerini kalıcı control plane'e aktarır.
8. Kurulum programı bootstrap'ı kapatır. *(Kendi altyapınızda elle müdahale.)*
9. Control plane, compute node'larını kurar.
10. Control plane, ek servisleri Operator'lar halinde kurar.

Diyagram: [`architecture.md` D1-b](architecture.md#3-bootstrap-ve-ignition-akışı-d1-b) ve ortak belgedeki D1.

**Bu sıradan çıkan pratik sonuçlar:**

- **Bootstrap 22623 ve 6443 portlarını sunar.** Control plane makineleri Ignition'larının asıl içeriğini `api-int` adı üzerinden 22623 portundaki machine config server'dan alır. Bu yüzden kurulum sırasında yük dengeleyici bu iki portu **bootstrap'a da** yönlendirir; kurulum bitince bootstrap havuzdan çıkarılır (5.6).
- **Kurulumun ikinci yarısı CVO'nun işidir.** Control plane ayağa kalktıktan sonra CVO, release image'daki yüzlerce manifest'i uygular. 5.0.3 release image'ı 939 manifest, 4.22.24 ise 877 manifest içerir (`release.txt`). `oc get co` çıktısında satırların teker teker `AVAILABLE=True` olması bu işin ilerlemesidir.
- **24 saat kuralı.** Ignition dosyalarındaki sertifikalar 24 saat sonra dolar. Belge, Ignition dosyalarını üretildikten sonraki **12 saat içinde** kullanmanızı önerir; çünkü 24 saatlik sertifika kurulumdan 16–22 saat sonra yenilenir ve bu yenileme kurulumla çakışırsa kurulum başarısız olabilir. Yarım kalan bir kurulumu ertesi gün aynı dosyalarla sürdüremezsiniz; dosyaları yeniden üretmeniz gerekir.
- **Kurulum sonrası 24 saat.** Belge ayrıca, cluster sertifikalar ilk kez yenilenmeden kapatılır ve 24 saat sonra açılırsa sertifikaların kendiliğinden kurtarıldığını, ancak bekleyen `node-bootstrapper` CSR'larının elle onaylanması gerektiğini söyler. Yeni kurduğunuz bir cluster'ı ilk gün kapatmayın.

> **Not — Bootstrap'ın yeri yönteme göre değişir:** IPI ve UPI'de ayrı bir bootstrap makinesi vardır. Agent-based Installer'da ayrı makine yoktur: control plane host'larından biri (**rendezvous host**) bootstrap rolünü üstlenir ve en son yeniden başlayıp cluster'a katılır. SNO'da tek node kendi üzerinde bootstrap yapar ("bootstrap-in-place"; kurulum programında `create single-node-ignition-config` komutu bunun içindir). Ayrıntı: ortak belge bölüm 3.

### 5.3 Altyapıyı kim sağlar?

**Sorun:** Bir cluster için sunucular, ağ, DNS kayıtları, yük dengeleyici ve depolama gerekir. Bunları kim oluşturur, kim işletir?

**Cevap: iki temel model vardır** (`installation-process.adoc`):

- **Installer tarafından sağlanan altyapı (IPI):** Altyapının hazırlanmasını kurulum programına devredersiniz. Program cluster için gereken ağı, makineleri ve işletim sistemlerini kendisi oluşturur. Varsayılan kurulum türüdür. Program bir kurulum sihirbazı gibi çalışır: kendisinin bilemeyeceği değerleri sorar, gerisine makul varsayılanlar koyar. **İstisna:** bare metal'de IPI kullansanız bile sunucuları, ağı ve yük dengeleme altyapısını siz hazırlarsınız; installer sunucuların **BMC**'sini (baseboard management controller, sunucunun uzaktan yönetim kartı) kullanarak işletim sistemini kurar.
- **Kullanıcı tarafından sağlanan altyapı (UPI):** Bütün altyapıyı siz sağlarsınız: bootstrap makinesi, ağ, yük dengeleme, depolama ve cluster makineleri. Kurulum programı yalnızca gereken varlıkları (Ignition dosyalarını) üretir. Belge, UPI'de sizin yönetmeniz gereken kaynakları şöyle sayar: control plane ve compute makinelerinin altyapısı, yük dengeleyiciler, DNS kayıtları ve alt ağlar dahil cluster ağı, cluster altyapısı ve uygulamalar için depolama.

Agent-based Installer ve Assisted Installer bu iki modelin arasında durur: altyapıyı (makineler, ağ, DNS, depolama, gerekirse yük dengeleyici) **siz** sağlarsınız, ama makinelere işletim sistemini yazmak, Ignition'ı dağıtmak, bootstrap'ı yürütmek ve CSR'ları onaylamak gibi zahmetli adımları bir **ajan** sizin yerinize yapar.

Kim neyi yapar, tek tabloda: [ortak belge, T1 yöntem × sorumluluk matrisi](../../docs/architecture/installation-overview.md#4-t1--yöntem--sorumluluk-matrisi).

> **İpucu — Bir cümlelik ayırt etme kuralı:** "Sunucuyu kim **oluşturuyor**, RHCOS'u diske kim **yazıyor**?" IPI'de ikisi de installer; UPI'de ikisi de siz; Agent-based ve Assisted'de sunucu sizin, RHCOS'u ajan yazar.

### 5.4 Yöntem ailesi ve karar

Resmî belge dört kurulum yöntemi sayar (`installation-overview.adoc`) ve hepsinin varsayılan olarak tek hata noktası olmayan, yüksek erişilebilir bir altyapı kurduğunu, güncellemelerin ne zaman uygulanacağını yöneticinin denetlediğini vurgular:

| Belgedeki ad | Yöntem | Kısa tanım | Ne zaman |
|---|---|---|---|
| *Interactive* | **Assisted Installer** | Hybrid Cloud Console'da web arayüzüyle cluster tanımlanır; discovery ISO indirilir; host'lar bu ISO'dan açılır. Kurulum öncesi doğrulamalar yapar; REST API'si de vardır. Belgeye göre "OpenShift'i kurmanın en kolay yolu". | İnternete bağlı veri merkezi; ekip web arayüzünü tercih ediyor |
| *Local Agent-based* | **Agent-based Installer** | Assisted'in yararlarını yerel olarak sunar: `install-config.yaml` + `agent-config.yaml` → `openshift-install agent create image` → ISO. | **Bağlantısız** ortamlar ve kısıtlı ağlar; tekrarlanabilir, dosya tabanlı kurulum |
| *Automated* | **IPI** | Installer altyapıyı oluşturur; bare metal'de BMC'leri kullanır. Bağlantılı veya bağlantısız. | Desteklenen bulut (M17), BMC'li bare metal |
| *Full control* | **UPI** | Altyapıyı siz hazırlar ve işletirsiniz; en yüksek özelleştirme. Bağlantılı veya bağlantısız. | Kurumun kendi DNS/LB/ağ süreçleri var; desteklenen otomasyonun olmadığı ortam |

Belgenin kendi önerisi: "Mümkünse Assisted Installer'ı kullanın"; bağlantısız ortamda Agent-based; bootstrap VM'li bir provisioner kurup altyapıyı kendiniz işletmekten kaçınabiliyorsanız kaçının (`installation-process.adoc`).

**Bu dört yöntemin dışında kalanlar:**

- **Yönetilen hizmetler** (ROSA, ARO, OpenShift Dedicated): `openshift-install` hiç kullanılmaz; ROSA'yı örneğin `rosa` CLI ve Hybrid Cloud Console ile oluşturursunuz. Cluster'ı Red Hat SRE ekibi (ve bulut sağlayıcısı) işletir (M05 5.3, M17 karşılaştırması).
- **Hosted Control Planes (HCP):** Control plane'ler ayrı bir yönetim cluster'ında Pod olarak çalışır; yalnızca worker'lar ayrı makinelerdir. Çok sayıda cluster işleten kurumlar için bir **topoloji ve işletim modelidir**. 5.0'da genel kullanıma açık (GA) platformlar: AWS, IBM Power, IBM Z, OpenShift Virtualization, bare metal ve (yalnızca 5.0'da) Azure; bare metal dışı Agent platformu ve Red Hat OpenStack Platform teknoloji önizlemesidir. Yönetim cluster'ında multicluster engine 5.0 çalışır ve 4.21–5.0 sürümlü hosted cluster'ları yönetir (`modules/hcp-support-matrix.adoc`, `enterprise-5.0`). Kursta kavram düzeyinde kalır.
- **OpenShift Local:** Bir kurulum yöntemi değil, önceden kurulmuş bir cluster görüntüsüdür (5.8).

**Platform türü:** `install-config.yaml`'daki `platform:` alanı, installer'ın altyapıyla ne kadar bütünleşeceğini söyler. Kursta üç tanesini kullanırsınız: `aws` (M17; installer AWS API'leriyle her şeyi oluşturur), `baremetal` (M18; VIP'ler cluster içinde, isteğe bağlı BMC) ve `none` (M18; hiç bütünleşme yok, DNS ve yük dengeleyici tamamen sizin). Agent-based Installer'ın desteklediği platformlar `baremetal`, `vsphere`, `nutanix`, `external` ve `none`'dır (`understanding-agent-install.adoc`); AWS'de Agent-based kullanılmaz. Kurulum programınızın bildiği bütün platformları `openshift-install explain installconfig.platform` ile görebilirsiniz (LAB-16-02).

**Desteklenen yöntem × platform özeti** (`installing-preparing-supported-installation-methods-reference.adoc`, 4.22 = 5.0):

| Platform | IPI | UPI |
|---|---|---|
| Bare metal (x86, ARM) | Varsayılan, ağ özelleştirme, kısıtlı ağ | Özel, ağ özelleştirme, kısıtlı ağ |
| AWS (x86, ARM) | Varsayılan, özel, ağ özelleştirme, kısıtlı ağ, private cluster, mevcut VPC; Government/Secret/China bölgeleri yalnızca x86 | Özel (CloudFormation), kısıtlı ağ |

**Karar nasıl verilir?** Ortak belgedeki [D0 karar ağacı](../../docs/architecture/installation-overview.md#2-d0--yöntem-karar-ağacı) şu sırayla sorar: amaç öğrenme mi → başkasının işletmesi kabul mü → altyapı nerede → installer'ın kaynak oluşturmasına izin var mı → kurulumda internet var mı → web arayüzü ve SaaS kabul mü. Gerçek bir kararda bu sorulara destek durumu, kurumun güvenlik kuralları, ekibin becerisi ve bütçe eklenir. Bu tartıyı görünür kılmanın yolu bir **karar matrisi** ve bir **ADR**'dir:

- **Karar matrisi:** Seçenekleri satırlara, ölçütleri (destek, bağlantısız çalışabilme, otomasyon, ekip becerisi, donanım gereksinimi, işletim yükü) sütunlara yazar, her hücreye puan ve gerekçe koyarsınız. Ölçütlere ağırlık vermek, "her şey önemli" tuzağından kurtarır.
- **ADR:** Kararı kalıcı kılar. Dört başlık yeterlidir: **Bağlam** (hangi kısıtlar vardı), **Seçenekler** (neler değerlendirildi), **Karar** (ne seçildi ve neden), **Sonuçlar** (neyi kabul ettik, hangi risk kaldı, ne zaman yeniden bakılacak). İyi bir ADR, altı ay sonra "neden böyle yapmışız?" sorusunu yanıtlar.

LAB-16-01 bu iki aracı üç senaryoda kullanır. Şablonlar: `labs/files/lab-16-01/`.

> **Not — Kursun kendi kararı bir vaka:** Bu kursun ortamları da bir ADR ile seçildi (ortam stratejisi taslağı, ADR-0001; henüz öneri durumunda). Kısıtlar şunlardı: sahibin bilgisayarı küçük (8 GB RAM), bulut bütçesi varsayılan olarak sıfır, Red Hat ürünlerinin iç içe sanallaştırmada desteklenmemesi. Sonuç bir "ortam merdiveni": ücretsiz Developer Sandbox → tek GCP VM'de OpenShift Local (deneysel) → çok node'lu ortamlar yalnızca planlı oturumlarda. Bu modülün Blok B'si o merdivenin ikinci basamağını inceler. LAB-16-01'in ilk senaryosu bu kararı yeniden tartışmanızı ister.

### 5.5 Topolojiler ve kaynaklar

**Topoloji**, yöntemden bağımsız ikinci karardır: aynı yöntemle farklı topolojiler kurulabilir. Agent-based Installer örneğin SNO, compact, HA ve iki node + arbiter kurabilir.

| Topoloji | Makineler | Yüksek erişilebilirlik | Tipik kullanım |
|---|---|---|---|
| **SNO** | 1 (control plane + worker) | Yok | Uç konum, şube, lab |
| **İki node + arbiter** | 2 control plane + 1 küçük arbiter | Var | İki güçlü sunucu + bir küçük sunucu; 4.22 ve 5.0'da GA |
| **İki node + fencing (TNF)** | 2 control plane + BMC fencing | Var | Yalnızca iki sunucu; 4.21'de önizleme, 4.22 ve 5.0'da GA; yalnızca `baremetal`, `external`, `none` |
| **Compact** | 3 control plane (iş yükü de çalıştırır), 0 worker | Var | Küçük üretim, sanallaştırma cluster'ı, lab |
| **HA (3+N)** | 3 control plane + en az 2 worker | Var | Genel üretim |
| **Hosted Control Planes** | Control plane'ler yönetim cluster'ında | Yönetim cluster'ına bağlı | Çok sayıda cluster |

**Rol başına resmî asgari kaynaklar** (`installation-minimum-resource-requirements.adoc`, 4.22 = 5.0):

| Rol | vCPU | RAM | Depolama | IOPS |
|---|---|---|---|---|
| Bootstrap | 4 | 16 GB | 100 GB | 300 |
| Control plane | 4 | 16 GB | 100 GB | 300 |
| Compute | 2 | 8 GB | 100 GB | 300 |

- **etcd diski** p99 fsync gecikmesi 10 ms'yi geçmemelidir. Yavaş disk, OpenShift kurulumlarının en sık ve en sinsi sorunudur: kurulum geçer ama cluster kararsız çalışır.
- Bare metal'de 1 vCPU, SMT (Hyper-Threading) kapalıyken 1 fiziksel çekirdektir.
- **SNO:** en az 4 vCPU / 16 GB / 120 GB; belge, 4 vCPU'nun iş yüklerine çok az pay bıraktığını söyler. Agent-based Installer'ın önerisi SNO, compact ve HA için 8 vCPU / 16 GB / 120 GB; arbiter için 2 vCPU / 8 GB / 50 GB; TNF için 4 vCPU / 16 GB / 120 GB'dır.
- **UPI'de** en az 1 geçici bootstrap + 3 control plane + 2 compute; **1 compute desteklenmez**, 0 compute (compact) desteklenir.
- **AWS IPI varsayılanı:** 1 bootstrap (installer siler) + 3 control plane + 3 worker. Instance tipi belge ile kaynak kod arasında çelişkilidir; M17'de `install-config.yaml`'a açıkça yazılır.

Bütün topolojiler ve OpenShift Local tek tabloda: [ortak belge, T2](../../docs/architecture/installation-overview.md#5-t2--topoloji--asgari-kaynak).

> **Uyarı — Kâğıt üzerindeki asgari, pratikteki asgari değildir:** Asgari değerler kurulumun geçmesi içindir. Üzerine izleme, günlük toplama, OpenShift Virtualization veya gerçek iş yükü eklendiğinde ihtiyaç hızla büyür. Kapasite planlaması M19 ve M32'de ele alınır.

### 5.6 Uç noktalar, DNS ve yük dengeleyici

**Sorun:** Kurulum biter, `oc login` çalışır ama Web Console açılmaz. Ya da kurulum hiç ilerlemez, control plane node'ları bootstrap'ı bulamaz. İki sorunun da kökü genellikle aynıdır: adlar ve yük dengeleyici.

**Üç ad ailesi** (`<cluster>` = `metadata.name`, `<alan>` = `baseDomain`):

| Ad | Kim kullanır | Nereye gider | Port |
|---|---|---|---|
| `api.<cluster>.<alan>` | `oc`, CI/CD, dış istemciler; iç istemciler | API yük dengeleyici → control plane (kurulumda bootstrap da) | 6443 |
| `api-int.<cluster>.<alan>` | Yalnızca cluster içi: node'lar, kubelet, Ignition isteği | Aynı API yük dengeleyicinin iç yüzü | 6443, 22623 |
| `*.apps.<cluster>.<alan>` | Uygulama kullanıcıları; Web Console ve OAuth da birer `Route`'tur | Ingress yük dengeleyici → router Pod'larının çalıştığı node'lar | 443, 80 |

**Neden `api-int` ayrı?** İç ve dış trafiği ayırmak için. Dış istemcilere yalnızca 6443'ü açarsınız; 22623 (machine config server) **hiçbir zaman** cluster dışına açılmaz, çünkü Ignition içeriği node'ların sertifikalarını ve yapılandırmasını taşır. Bulutta `api` ve `api-int` ayrı yük dengeleyicilere (iç ve dış) gidebilir; veri merkezinde aynı yük dengeleyicinin iki yüzü olabilir.

**Kendi altyapınızda zorunlu DNS kayıtları** (`installation-dns-user-infra.adoc`): `api` (A/AAAA + PTR; iç ve dış), `api-int` (A/AAAA + PTR; iç), `*.apps` (joker A/AAAA), ve her makine için A + PTR: `bootstrap`, control plane'ler, compute'lar. **PTR** (ters DNS) kayıtları, node'ların host adlarını öğrenmesi ve CSR'ların doğru adla oluşması için gereklidir; yanlış PTR, M18'deki bozuk helper challenge'ının ilk senaryosudur. etcd için SRV kaydı 4.4'ten beri gerekmez.

**Yük dengeleyici** (`installation-load-balancing-user-infra.adoc`):

- **API yük dengeleyici:** Katman 4 (TCP), durumsuz, oturum kalıcılığı yok. 6443 (iç + dış) ve 22623 (yalnız iç) → bootstrap + control plane. Sağlık kontrolü `/readyz`; belgedeki örnek: 5–10 saniyede bir yoklama, 2 başarılı yoklamada sağlıklı, 3 başarısızda sağlıksız. Bootstrap, kurulum bitince havuzdan çıkarılır.
- **Ingress yük dengeleyici:** 443 ve 80, katman 4; bağlantı tabanlı kalıcılık önerilir. Hedef, router Pod'larının çalıştığı node'lardır; compact cluster'da control plane node'larıdır.
- Belgenin HAProxy örneğinde SELinux kapatılmaz; HAProxy'nin bu portlara bağlanabilmesi için `setsebool -P haproxy_connect_any=1` kullanılır (M18). Yük dengeleyici bir RHEL sunucusunda çalışıyorsa o sunucu için ayrıca RHEL aboneliği gerekir.

**İki ağ varyantı:**

- **V1 — VIP:** `platform: baremetal` ile cluster, `apiVIPs` ve `ingressVIPs` adreslerini kendi içinde taşır; harici yük dengeleyici gerekmez. VIP'ler `machineNetwork` içinde olmalıdır. DNS'te `api` ve `*.apps` VIP'lere çözülür.
- **V2 — Kullanıcının yönettiği yük dengeleyici:** `platform: none`, ya da `platform: baremetal` + `loadBalancer.type: UserManaged` (varsayılan `OpenShiftManagedDefault`). `platform: none`'da harici yük dengeleyici ve DNS zorunludur; tek istisna: `platform: none` + SNO'da yük dengeleyici gerekmez (`agent-install-load-balancing-none.adoc`).

> **Uyarı:** Tekil `apiVIP` ve `ingressVIP` alanları 4.21'den beri kullanımdan kaldırılmıştır; 4.22 ve 5.0'da çoğul biçimi (`apiVIPs`, `ingressVIPs`) kullanın.

Diyagram ve port matrisi: [`architecture.md` D2 ve bölüm 7](architecture.md#6-uç-noktalar-ve-yük-dengeleyici-d2).

**OpenShift Local'da bu adlar nerede?** OpenShift Local aynı mantığı küçültür: cluster adı `crc`, API adı `api.crc.testing`, uygulama alanı `apps-crc.testing` (nokta değil tire). Gerçek bir DNS ve yük dengeleyici yoktur; adlar host'un `/etc/hosts` dosyasındadır ve hepsi `127.0.0.1`'e gider (5.10). LAB-16-04 bu küçültmeyi elle inceler.

### 5.7 Sürüm, destek, abonelik ve bağlantısız kurulum

**Hangi sürüm?** Kurs iki sürüm öğretir. 2026-12-08 itibarıyla `stable` kanalındaki son sürümler:

| | OpenShift 4.22 | OpenShift 5.0 |
|---|---|---|
| Son z-sürümü | 4.22.24 | 5.0.3 |
| Kubernetes | 1.35.10 | 1.36.6 |
| Varsayılan node işletim sistemi | RHCOS 9.8 (RHEL 9.8 tabanı) | RHCOS 10.2 (RHEL 10.2 tabanı) |
| Yaşam döngüsü notu | EUS sürümü (`eus-4.22` kanalı). 4.x hattı burada bitmiyor: `4.23.0-rc.0` aday sürümü 2026-12-03'te `candidate-4.23` kanalında yayımlandı (`mirror.openshift.com/pub/openshift-v4/clients/ocp/4.23.0-rc.0/`) | Yeni ana sürüm; GA 2026-11-03 |
| OpenShift Local | 2.64.0 → 4.22.14 | 2.65.0 → 5.0.0 |

Kurulum mimarisi iki sürümde **aynıdır**: yöntemler, platform listesi, kaynak tabloları, DNS ve yük dengeleme gereksinimleri, Agent-based komutları değişmedi; 5.0'da kurulumla ilgili kaldırılan özellik yoktur. Kurulumu etkileyen farklar şunlardır:

- **Node işletim sistemi:** 5.0'da varsayılan RHCOS 10.2'dir. RHCOS 9.x 5.0'da kullanımdan kaldırıldı ve 5.3'te çıkarılması planlanıyor; aynı cluster'da 9.x ve 10.2 node'larının karışık çalışması desteklenmez. 5.0'da runC kullanan bir cluster RHCOS 10'a geçmeden önce crun'a geçmelidir.
- **AWS:** kullanıcının sağladığı DNS 4.22'de teknoloji önizlemesi, 5.0'da GA. Dual-stack için 5.0 sürüm notları kendi içinde çelişkilidir (bir yerde GA, başka bir yerde teknoloji önizlemesi): **doğrulanmalı**. 5.0'da etkileşimli `install-config` oluşturma `ec2.us-east-1.amazonaws.com:443` adresine çıkış ister (M17).
- **Yükseltme:** 5.0.3'ün `release.txt` dosyası, 4.22.17–4.22.24 sürümlerinden doğrudan 5.0.3'e yükseltilebildiğini gösterir. Yükseltme M19'un konusudur; OpenShift Local'da yükseltme yoktur.

> **Uyarı — `release.txt` tuzağı:** 4.22.24'ün `release.txt` dosyası `machine-os 10.2… Red Hat Enterprise Linux CoreOS 10.2` satırını gösterir, çünkü 4.22 payload'unda RHCOS 10 image'ı da (`rhel-coreos-10`) bulunur. Buna bakıp "4.22 RHCOS 10 ile gelir" demeyin: 4.22'nin **varsayılan** akışı `rhel-9`'dur. LAB-16-02'de bunu iki kaynaktan karşılaştırırsınız.

**Destek ve abonelik** (M05 5.6'dan özet): Kendi yönettiğiniz OpenShift bir aboneliğe bağlıdır; denemek için 60 günlük, kendi kendine destekli bir değerlendirme aboneliği vardır ve süre etkinleştirmeyle başlar. OpenShift Local ücretsizdir (Red Hat hesabı + pull secret) ama yalnızca yerel geliştirme ve test içindir. OKD ise topluluk desteklidir. Bir kurulumun **destekli** sayılması için yöntem–platform–topoloji üçlüsünün resmî destek listesinde olması gerekir; kursun GCP iç içe sanallaştırma ortamları bu yüzden "deneysel — desteklenmiyor" etiketlidir.

**Bağlantısız kurulum (disconnected):** Bazı kurumlarda (savunma, kamu, finans, endüstriyel tesis) cluster internete hiç çıkamaz. Kurulum yine mümkündür, ama release ve Operator image'larını önce iç ağdaki bir **mirror registry**'ye kopyalamanız gerekir. Bu iş için `oc-mirror` (v2) kullanılır; eski `oc adm release mirror` komutu 4.21'den beri kullanımdan kaldırılmıştır. Agent-based Installer bu ortam için tasarlanmıştır: `install-config.yaml`'a mirror registry'nin sertifikası (`additionalTrustBundle`) ve image kaynak eşlemesi (`imageDigestSources`; eski `imageContentSources` alanı 4.14'ten beri kullanımdan kaldırılmıştır) eklenir; bu iki alan yalnızca mirror registry kullanıldığında zorunludur. Hybrid Cloud Console'daki Assisted Installer **SaaS** hizmeti internete bağlı olduğu için bağlantısız ortamda kullanılamaz. Assisted Installer'ın kurum içinde çalışan biçimi ise (multicluster engine ve Infrastructure Operator ile kurulan Assisted Service) bir mirror registry ile bağlantısız çalışabilir (`modules/ztp-enabling-assisted-installer-service-on-bare-metal.adoc`); bu yol önce bir yönetim cluster'ı gerektirdiği için ilk cluster'da genellikle Agent-based Installer seçilir. Ayrıntı ve sınırlı uygulama: M18 LAB-18-15.

### Blok B — Yerel kurulum: OpenShift Local derinlemesine

### 5.8 OpenShift Local nedir, ne değildir

**OpenShift Local nedir?** Kendi makinenizde tek bir VM içinde çalışan, tek node'lu bir OpenShift'tir (eski adı CodeReady Containers, CRC). Resmî kullanım amacı yerel geliştirme, deneme ve testtir.

**Asıl önemli nokta: OpenShift Local bir kurulum değildir.** 5.2'deki bootstrap akışı OpenShift Local'da sizin makinenizde **çalışmaz**. Red Hat, OpenShift'i önceden `openshift-install` ile tek node'lu bir VM'e kurar, bu VM'in diskini ve meta verisini bir **bundle** dosyasına paketler. Bundle'ın içindeki `crc-bundle-info.json` dosyası, bundle'ın hangi `openshift-install` sürümüyle (`openshiftInstallerVersion`) ve hangi `snc` (single node cluster) betik sürümüyle (`sncVersion`) üretildiğini yazar. `crc start` bu disk görüntüsünden bir VM açar, cluster'ı sizin makinenize uyarlar (sertifikaları gerekirse yeniler, pull secret'ınızı yerleştirir, kullanıcı parolalarını ayarlar) ve cluster'ı hazır hale getirir. Bu yüzden `crc start` dakikalar, gerçek bir kurulum ise saatler sürer.

**OpenShift Local ne değildir?**

| Yanılgı | Gerçek |
|---|---|
| "OpenShift Local küçük bir SNO'dur." | İkisi de tek node'dur, ama SNO kurulum programıyla sizin donanımınıza **kurulur**, yükseltilebilir ve desteklenen bir topolojidir. OpenShift Local önceden kurulmuş bir görüntüdür, yükseltilemez ve üretim için desteklenmez. |
| "OpenShift Local'da kurulumu öğrenirim." | Kurulum sırasını, bootstrap'ı, Ignition'ı göremezsiniz; bunları M17 ve M18'de görürsünüz. OpenShift Local'da **kurulumun sonucunu** incelersiniz. |
| "Yeni sürüm çıkınca `crc` güncellerim, cluster da güncellenir." | Yükseltme yolu yoktur: yeni sürüm = instance'ı silip yenisini oluşturmak (resmî yükseltme prosedürü budur). |
| "Bulut VM'inde OpenShift Local desteklenir." | Resmî belge iç içe sanallaştırmayı desteklemez. Kursun `ENV-01 (GCP VM)` ortamı bilinçli bir deneysel tercihtir. |

OpenShift Local, SNO ve HA cluster'ın karşılaştırması: [`architecture.md` T3](architecture.md#11-openshift-local-sno-ve-ha-cluster-karşılaştırması-t3). Katman diyagramı: [D3](architecture.md#9-openshift-local-katmanları-d3).

### 5.9 Bundle, preset, `crc setup` ve `crc config`

**Bundle:** `crc setup`, etkin `crc` programının bundle'ını indirip `~/.crc/cache/` altına açar. Adı sürümü ve sanallaştırma sürücüsünü taşır: `crc_libvirt_5.0.0_amd64.crcbundle` (5,35 GB) ve 4.22 için `crc_libvirt_4.22.14_amd64.crcbundle` (6,33 GB). Kursun gerçek çalıştırmasında bir sürümün önbelleği diskte açılmış hâliyle yaklaşık 25 GB tuttu (ENV-01 Faz E).

**Preset:** OpenShift Local üç ürün çalıştırabilir: `openshift` (bu kurs), `microshift` ve `okd`. `openshift` preset'inin asgarisi 4 vCPU, 10,5 GB (10752 MiB) bellek, 35 GB disk; varsayılan disk boyutu 31 GiB'tır.

**`crc setup`:** Host'u hazırlar ve ön kontrolleri (preflight) çalıştırır: işlemci mimarisi, sanallaştırma ve KVM, libvirt kurulumu ve servisi, kullanıcının `libvirt` grubunda olması, `crc daemon` kullanıcı servisi, vsock yapılandırması; ardından bundle'ı indirir. `crc setup --check-only` hiçbir şeyi değiştirmeden yalnızca kontrolleri çalıştırır. Bu kontrol listesi, gerçek bir kurulumdaki "ön kontrol" (preflight) disiplininin küçük bir örneğidir: M18'de helper sunucusu için aynı mantıkla bir ön kontrol betiği çalıştıracaksınız.

**`crc config`:** Ayarlar `~/.crc/crc.json` dosyasında tutulur. Kursta kullanılan ve bilinmesi gereken anahtarlar (`crc` v2.65.0 kaynak kodu):

| Anahtar | Anlamı | Kursta |
|---|---|---|
| `preset` | Çalıştırılacak ürün | `openshift` |
| `cpus` | CRC VM'inin vCPU sayısı (preset asgarisinden küçük olamaz) | `6` |
| `memory` | MiB cinsinden bellek (asgari 10752) | `24576` |
| `disk-size` | GiB cinsinden disk (varsayılan ve asgari 31) | `80` |
| `pull-secret-file` | Pull secret dosyasının yolu | `~/pull-secret.txt` (mod 600) |
| `enable-cluster-monitoring` | Cluster izlemeyi açar; sonradan kapatılamaz | Varsayılan `false` |
| `consent-telemetry` | Anonim kullanım verisi | `no` |
| `network-mode` | `user` (varsayılan) veya `system` | Varsayılan |
| `modify-hosts-file` | `crc`'nin `/etc/hosts` dosyasına ad yazması | Varsayılan |
| `kubeadmin-password`, `developer-password` | Kullanıcı parolalarını sabitlemek | Kullanılmaz |

`cpus` ve `memory` gibi ayarlar çalışan bir instance'a hemen uygulanmaz; `crc stop` ve `crc start` ile etkinleşir. Bütün anahtarları `crc config --help` listeler. Değerleri `crc config set <anahtar> <değer>`, okumayı `crc config get <anahtar>`, hepsini `crc config view` ile yaparsınız.

> **İpucu:** `crc config set memory 8192` gibi asgarinin altında bir değer vermeye çalışmak, `crc`'nin ayarı reddetmesiyle sonuçlanır. Bu, LAB-16-03'te ve LAB-16-06'nın ilk senaryosunda bilerek denenir: ayar doğrulaması sizi kötü bir başlangıçtan korur.

### 5.10 Ağ, DNS ve uzaktan erişim

OpenShift Local 2.65.0'da varsayılan ağ kipi **`user`**'dır. Bu kipte:

- Cluster'ın API'si (6443) ve CRC VM'ine SSH portu (2222) host'un yalnızca **`127.0.0.1`** adresinde dinlenir. Uygulama adresleri (443, 80) ise host'un **bütün arayüzlerinde** (`*:443`, `*:80`) dinlenir; `crc setup` bu yüzden `crc` programına 1024'ün altındaki portları açabilmesi için `cap_net_bind_service` yeteneğini verir. Trafiği `crc daemon` adlı kullanıcı servisi taşır (`systemctl --user status crc-daemon.service`). Port yönlendirmeleri `crc start` sırasında, VM açılırken kurulur (`crc` v2.65.0 `pkg/crc/machine/vsock.go`, `pkg/crc/preflight/preflight_linux.go`).
- Adlar host'un `/etc/hosts` dosyasına `127.0.0.1` olarak yazılır: `api.crc.testing`, `console-openshift-console.apps-crc.testing`, `oauth-openshift.apps-crc.testing` ve diğerleri.
- `/etc/hosts` joker kaydı desteklemez; gerçek cluster'daki tek `*.apps` kaydının yerini burada her `Route` için ayrı satırlar alır. Yeni bir Route oluşturduğunuzda adını `crc daemon` (`modify-hosts-file` açıkken, `crc-admin-helper` yardımıyla) `/etc/hosts`'a kendisi ekler.

**`dig` ile `getent` farkı:** `dig` doğrudan bir DNS sunucusuna sorar ve `/etc/hosts`'u okumaz; `getent hosts` sistemin çözümleyicisini (önce `/etc/hosts`) kullanır. OpenShift Local'da `getent hosts api.crc.testing` `127.0.0.1` döner, `dig api.crc.testing` ise yanıt bulamaz. Bu bir hata değil, DNS'in olmadığının kanıtıdır. Gerçek bir cluster'da ise **her iki komut** da aynı yanıtı vermelidir; vermiyorsa DNS kaydı eksiktir.

**Uzaktan erişim:** Kursun GCP ortamında 6443, 443 veya 80 internete **açılmaz**. Mac'ten erişim, yalnızca SSH (22) üzerinden açılan bir SOCKS tüneliyle yapılır; ad çözümü VM'de olur (`socks5h`). Kurulum ve ayrıntı ENV-01 G.2–G.5'te; diyagram [`architecture.md` D4](architecture.md#10-openshift-localda-dns-ve-uzaktan-erişim-d4).

### 5.11 İki sürüm: 4.22 ↔ 5.0

Her OpenShift Local sürümü tek bir OpenShift sürümü paketler ve bir makinede **aynı anda yalnızca bir instance** bulunur. Kursun düzeni (ENV-01 Faz E ve H.5): iki `crc` programı `~/.local/bin/crc-2.65.0` ve `~/.local/bin/crc-2.64.0` adlarıyla kurulur; `~/.local/bin/crc` sembolik bağı etkin olanı gösterir. Geçiş, resmî yükseltme prosedürünün adımlarıyla yapılır:

```text
crc stop → crc delete -f → crc bağını diğer sürüme çevir → crc setup → crc start
```

- `crc delete` instance'ı içindeki her şeyle siler, ama bundle önbelleğine dokunmaz; geri dönüşte bundle yeniden indirilmez.
- `cpus`, `memory`, `disk-size`, `pull-secret-file` ayarları korunur.
- Yeni cluster'ın sertifikaları ve kullanıcı token'ları farklıdır; yeniden `oc login` yapmanız gerekir.

Geçişin süresi büyük ölçüde `crc start`'tır (iç içe sanallaştırmada dizüstü bilgisayardakinden uzun; ölçüm `field-notes.md`'ye). LAB-16-03'te geçiş isteğe bağlı bir adımdır.

### 5.12 Yaşam döngüsü: başlatma, durdurma, silme

| Komut | Ne yapar | Ne kalır |
|---|---|---|
| `crc start` | Instance yoksa oluşturur, varsa başlatır; gerekirse sertifikaları yeniler (5 dakikaya kadar ek süre). Port yönlendirmelerini ve `/etc/hosts` satırlarını VM açılırken kurar; VM zaten çalışıyorsa "already running" deyip erken döner ve bunlara dokunmaz | — |
| `crc stop` | CRC VM'ini düzgünce kapatır | Instance, içindeki proje ve veriler |
| `crc status` | VM ve OpenShift durumu, bellek ve disk kullanımı. Bilgiyi `crc daemon`'dan alır; daemon çalışmıyorsa `crc setup` yapılmamış gibi bir ileti verir | — |
| `crc delete -f` | Instance'ı onay sormadan siler | Bundle önbelleği, `crc config` ayarları |
| `crc delete --clear-cache` | Instance'ı ve **bütün** bundle önbelleğini siler | `crc config` ayarları |
| `crc cleanup` | **Yıkıcı:** `crc setup`'ın host'ta yaptığı değişiklikleri geri alır **ve instance'ı da siler**: CRC VM'i, `~/.crc/machines/`, libvirt depolama havuzu, `/etc/hosts` kayıtları, `crc` kullanıcı birimleri, anahtarlıktaki pull secret | `crc` programları, `crc config` ayarları, bundle önbelleği |
| `crc console --credentials` | `kubeadmin` ve `developer` parolalarını gösterir | — (çıktı sırdır) |
| `crc oc-env` | Cluster sürümüyle eşleşen `oc`'u `PATH`'e ekleyecek komutu yazar | — |

**Sıra önemlidir:** Oturum açılırken GCP VM'i → `crc start`; kapanırken `crc stop` → GCP VM'i durdur. CRC VM'ini durdurmadan host'u kapatmak cluster'ı bozabilir.

**Sertifika süresi:** Bundle sertifikaları sürümün yayınından **1 yıl** sonra dolar; `crc start` gerektiğinde yeniler. Yenilenemezse resmî yol: verilerinizi kaydedin, `crc delete`, yeni `crc` sürümü, `crc setup`, `crc start`. 2.64.0 için bu tarih 2027 Eylül'ü, 2.65.0 için 2027 Kasım'ı civarındadır (ENV-01 Faz I).

> **Uyarı — Yıkıcı komutlar:** `crc delete`, `crc delete --clear-cache` ve `crc cleanup` geri alınamaz. `crc cleanup`'ı "ayarları temizleyen zararsız bir komut" sanmayın: instance'ı da siler (`crc` v2.65.0 `pkg/crc/preflight/preflight_checks_common.go`, `preflight_linux.go`; crc.dev sorun giderme belgesi). Saklamak istediğiniz YAML dosyalarını önce dışarı alın (`oc get … -o yaml > dosya.yaml`). Bu modülde instance'ı yalnızca LAB-16-03'teki isteğe bağlı sürüm geçişinde ve LAB-16-06'nın isteğe bağlı "temiz kaldırma" adımında (onay yazarak) silersiniz.

### 5.13 Tek node'un içi

OpenShift Local'ın tek node'u, 3.1'deki bütün rolleri tek başına taşır: control plane, worker, etcd. Bunu görmenin yolları (LAB-16-05):

- **Node rolleri:** `oc get nodes` tek satır gösterir; `ROLES` sütununda control plane, master ve worker birlikte görünür.
- **Statik Pod'lar:** Control plane bileşenleri node'un `/etc/kubernetes/manifests/` dizinindeki manifest'lerden kubelet tarafından başlatılır. Node'a SSH ile girmek yerine `oc debug node/<node>` ile bir hata ayıklama Pod'u açar ve `chroot /host` ile node'un dosya sistemine geçersiniz. Bu yol cluster-admin yetkisi ister ve RHCOS'u değiştirmez; yalnızca **bakarsınız**.
- **etcd:** `openshift-etcd` namespace'inde tek bir etcd Pod'u ve tek üye. Tek üyede çoğunluk (quorum) 1'dir ve hiçbir arızayı tolere etmez: üye düşerse etcd durur, yani HA yoktur.
- **CVO ve ClusterOperator'lar:** `oc get clusterversion` sürümü, `oc get co` bütün platform bileşenlerinin durumunu gösterir. OpenShift Local'da bazı bileşenler kaynak tasarrufu için kapalıdır ve bunun **iki** nedeni vardır. (1) **Cluster yetenekleri (capabilities):** Bundle `baselineCapabilitySet: None` ile ve dar bir ek yetenek listesiyle kurulmuştur; listede olmayan isteğe bağlı bileşenler hiç kurulmaz, bu yüzden `oc get co` çıktısında bazı ClusterOperator'lar hiç görünmez. Bunu `ClusterVersion` nesnesinin `.status.capabilities` alanında görürsünüz. (2) **Override'lar:** `ClusterVersion` nesnesindeki `spec.overrides` listesi dört bileşeni CVO yönetiminden çıkarır: `monitoring`, `cloud-credential`, `cluster-autoscaler`, `cloud-controller-manager`; her biri için hem Operator `Deployment`'ı hem `ClusterOperator`, toplam 8 girdi (4.22 ve 5.0 bundle'larında aynı; `crc-org/snc` `cvo-overrides.yaml`, `install-config.yaml`).
- **Platform türü:** `oc get infrastructure cluster -o jsonpath='{.status.platformStatus.type}'` cluster'ın hangi platform türüyle kurulduğunu söyler. OpenShift Local için değer `None`'dır: bundle `platform: none` ve tek node'da kendi üzerinde bootstrap (`bootstrapInPlace`) ile üretilir (`crc-org/snc` `install-config.yaml`). Machine API ile otomatik node ekleme yoktur.

> **Uyarı — RHCOS'a RHEL gibi davranmayın:** `oc debug node` ile node'un içini görmek eğitim için değerlidir; ama node'da dosya değiştirmek, paket kurmak veya servis ayarlamak desteklenen yol değildir (M05 5.2). Node yapılandırması `MachineConfig` nesneleriyle yapılır (M19). Bu modüldeki bütün node komutları **salt okunurdur**.

### 5.14 Sorun giderme yaklaşımı

OpenShift Local açılmıyorsa sorunu katman katman arayın (D3):

1. **L1 host:** Kaynak var mı (`free -h`, `df -h /`, `nproc`)? Sanallaştırma açık mı (`grep -cwE 'vmx|svm' /proc/cpuinfo`, `ls -l /dev/kvm`)? Saat doğru mu (`timedatectl`)? `crc setup --check-only` temiz mi?
2. **`crc` ve servisleri:** `crc version` doğru sürüm mü? `systemctl --user status crc-daemon.service` çalışıyor mu? Kullanıcı "linger" açık mı?
3. **libvirt:** `virsh -c qemu:///system list --all` içinde `crc` domain'i çalışıyor mu?
4. **Ad çözümü:** `getent hosts api.crc.testing` `127.0.0.1` mi?
5. **Cluster:** `crc status`, sonra `oc get co`; hangi Operator `DEGRADED`?

> **İpucu:** Bu beş katmanı tek komutla, salt okunur biçimde denetlemek için `scripts/m16/crc-inspect.sh` betiğini kullanabilirsiniz (LAB-16-04, LAB-16-06). Betik sır dosyalarının içeriğini okumaz.

Ayrıntılı günlük için `crc --log-level debug start`; `crc` günlükleri `~/.crc/crc.log` ve `~/.crc/crcd.log` dosyalarındadır. Bu sıra, M18'de gerçek bir kurulumun teşhisinde kullanacağınız sıranın aynısıdır: **altyapı → servisler → ağ ve ad → cluster**.

## 6. Mimari

Bu modülün bütün diyagramları ve tabloları [`architecture.md`](architecture.md) dosyasındadır:

- **D1-a** varlık zinciri: `install-config.yaml` → manifest'ler → Ignition (5.1)
- **D1-b** bootstrap ve Ignition sıra diyagramı (5.2)
- **D1-c** dört yöntemin akışı ve karşılaştırma tablosu (5.3, 5.4)
- **D1-d** topolojiler (5.5)
- **D2** `api`, `api-int`, `*.apps` ve yük dengeleyici; DNS kayıtları ve port matrisi; VIP ↔ harici yük dengeleyici (5.6)
- **D3** OpenShift Local katmanları (L0 → L1 → L2) (5.8)
- **D4** OpenShift Local'da DNS ve SSH tüneliyle erişim (5.10)
- **T3** OpenShift Local ↔ SNO ↔ HA (5.8, LAB-16-05)

Üç kurulum modülünün ortak başvurusu (D0 karar ağacı, D1 kurulum sırası, T1 sorumluluk matrisi, T2 topoloji × kaynak, 4.22 ↔ 5.0 farkları): [`docs/architecture/installation-overview.md`](../../docs/architecture/installation-overview.md).

**En kısa özet (tahtaya çizilecek):**

```text
release image ──┐
pull secret ────┼─► install-config.yaml ─► manifests ─► Ignition ─► bootstrap ─► control plane ×3 ─► CVO ─► worker'lar
kararlarınız ───┘          (tüketilir)                  (24 saat)   (geçici)      (etcd ×3)          (Operator'lar)

api.<c>.<a>     ─► API LB  :6443  ─► control plane (+ kurulumda bootstrap)
api-int.<c>.<a> ─► API LB  :6443, :22623 (yalnız iç)
*.apps.<c>.<a>  ─► Ingress LB :443, :80 ─► router node'ları
```

## 7. Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu

| Yapılandırma | Destek durumu | Kaynak / not |
|---|---|---|
| OpenShift Local'ın üretimde kullanılması | Desteklenmez | Yalnızca yerel geliştirme, deneme ve test |
| OpenShift Local'ın bulut VM'inde iç içe sanallaştırmayla çalışması (`ENV-01 (GCP VM)`) | **Deneysel — desteklenmiyor** | `crc.dev/docs/installing`: "CRC does not support nested virtualization." |
| OpenShift Local instance'ını yükseltmek | Yol yok | Sil ve yeniden oluştur (resmî yükseltme prosedürü) |
| Kurulum manifest'lerini veya Ignition dosyalarını belgelenmemiş biçimde değiştirmek | Desteklenmez | `installation-process.adoc` |
| Ignition dosyalarını üretildikten 24 saat sonra kullanmak | Başarısız olur (sertifika dolar); 12 saat içinde kullanın | `installation-process-details.adoc` |
| UPI'de 1 compute node | Desteklenmez (0 veya ≥2) | UPI bare metal belgesi |
| Aynı cluster'da RHCOS 9.x ve 10.2 node'ları (5.0) | Desteklenmez | 5.0 sürüm notları |
| Tekil `apiVIP` / `ingressVIP` | Kullanımdan kaldırıldı (4.21+) | `rn-ocp-release-notes-deprecated-removed-tables.adoc` |
| `oc adm release mirror` | Kullanımdan kaldırıldı; `oc-mirror` v2 kullanın | Aynı |
| İki node + arbiter, iki node + fencing | GA (4.22, 5.0) | `rn-ocp-release-notes-technology-preview.adoc` |
| Agent-based Installer ile AWS | Yok (platformlar: `baremetal`, `vsphere`, `nutanix`, `external`, `none`) | `understanding-agent-install.adoc` |
| Assisted Installer **SaaS** ile bağlantısız kurulum | Mümkün değil (SaaS'a bağlanır). Kurum içi Assisted Service (multicluster engine / Infrastructure Operator) mirror registry ile bağlantısız çalışabilir | `installation-process.adoc`; `modules/ztp-enabling-assisted-installer-service-on-bare-metal.adoc` |
| Assisted Installer SaaS'ta OpenShift 5.0 | **doğrulanmalı** (`assisted-service` deposunda 5.0.3 varsayılan release image) | `openshift/assisted-service` |
| Hosted Control Planes 5.0 platform listesi | GA: AWS, IBM Power, IBM Z, OpenShift Virtualization, bare metal, Azure (yalnızca 5.0). Teknoloji önizlemesi: bare metal dışı Agent platformu, Red Hat OpenStack Platform | `modules/hcp-support-matrix.adoc` (`enterprise-5.0`) |
| RHEL 10 host üzerinde OpenShift Local | Resmî sayfada adıyla doğrulanamadı; kursun gerçek çalıştırmasında `crc setup` RHEL 10.3'te geçti, `crc start` henüz denenmedi | `versions.yaml`, ENV-01 |

**Sürüm uyumu** (`versions.yaml` ve `mirror.openshift.com`, 2026-12-08):

| Bileşen | 4.22 yolu | 5.0 yolu |
|---|---|---|
| OpenShift (son z-sürümü) | 4.22.24, Kubernetes 1.35.10 | 5.0.3, Kubernetes 1.36.6 |
| `openshift-install`, `oc` | `mirror.openshift.com/pub/openshift-v4/clients/ocp/4.22.24/` | `…/ocp/5.0.3/` |
| OpenShift Local | 2.64.0 (OpenShift 4.22.14) | 2.65.0 (OpenShift 5.0.0) |
| RHCOS (varsayılan) | 9.8 (`rhel-9`) | 10.2 (`rhel-10`) |
| `install-config.yaml` | `apiVersion: v1` | `apiVersion: v1` |
| `AgentConfig` (M18) | `v1beta1` | `v1beta1` |

## 8. Uygulamalı Çalışma

"Prova" sütunu, labın bugün kursun `crc-host` VM'inde (GCP, RHEL 10.3, n2-standard-8) çalıştırılıp çalıştırılamayacağını gösterir. "Pull secret sonrası" = çalışan bir OpenShift Local cluster'ı gerekir.

| Lab | Başlık | Süre | Tür | Ortam | Yetki | Prova |
|---|---|---|---|---|---|---|
| [`LAB-16-01`](labs/LAB-16-01-installation-method-decision-adr.md) | Kurulum yöntemi karar matrisi ve ADR | 60 dk | rehberli + karar çalışması | Kâğıt / tarayıcı | — | Evet |
| [`LAB-16-02`](labs/LAB-16-02-installer-and-release-image.md) | Installer'ı tanıma: `openshift-install` ve `oc` indirme, sürüm–release image eşlemesi, `explain` | 40 dk | rehberli | Linux iş istasyonu (`crc-host`) | Normal kullanıcı | Evet (pull secret gerekmez) |
| [`LAB-16-03`](labs/LAB-16-03-openshift-local-install-configure.md) | OpenShift Local'ı kurma ve yapılandırma; 4.22 ↔ 5.0 | 75 dk (bekleme ~25) | rehberli | `ENV-01` | `sudo` + cluster-admin | Adım 1–4 evet; Adım 5 ve sonrası pull secret sonrası |
| [`LAB-16-04`](labs/LAB-16-04-openshift-local-anatomy.md) | OpenShift Local anatomisi: bundle, libvirt, DNS, kubeconfig, `kubeadmin` | 50 dk | rehberli | `ENV-01` | `sudo` + cluster-admin | Adım 1–2 evet; Adım 3 ve sonrası pull secret sonrası |
| [`LAB-16-05`](labs/LAB-16-05-single-node-internals-limits.md) | Tek node'un içi ve "OpenShift Local neyi yapamaz" kanıt tablosu | 45 dk | rehberli | `ENV-01` | cluster-admin | Pull secret sonrası |
| [`LAB-16-06`](labs/LAB-16-06-troubleshoot-openshift-local-challenge.md) | Challenge: açılmayan OpenShift Local + temiz kaldırma | 50 dk | challenge | `ENV-01` | `sudo` | Kısmi: senaryo 1a bugün; 2–4 pull secret sonrası; 1b, 5–6 kâğıt üzerinde |

**Öğrenci başına ortam:** LAB-16-01 kâğıt veya Markdown; LAB-16-02 herhangi bir Linux makinesi (internet erişimi, ~1 GB boş disk); LAB-16-03..06 öğrencinin **kendi** `crc-host` VM'i veya kendi bilgisayarındaki OpenShift Local. Paylaşımlı bir cluster kullanılmaz; OpenShift Local tek kullanıcılıdır.

**Sıra:** Blok A (5.1–5.7) → LAB-16-02 (5.1–5.2'den sonra) → LAB-16-01 (5.4'ten sonra) → Blok B (5.8–5.10) → LAB-16-03 (`crc start` beklemesinde 5.10–5.12 okunur) → LAB-16-04 → 5.13 → LAB-16-05 → 5.14 → LAB-16-06 → mini proje.

## 9. Günlük Operasyon, Güvenlik, Maliyet, Performans, Yüksek Erişilebilirlik, Yedekleme

### Günlük operasyon

- OpenShift Local oturum düzeni: açılışta GCP VM → `crc start` → `crc status`; kapanışta `crc stop` → GCP VM'i durdur → `TERMINATED` gör (ENV-01 H.1–H.3).
- Hangi sürümde çalıştığınızı her oturumun başında `crc version` ile kontrol edin; iki sürüm yan yana kurulu olduğunda en sık karışıklık budur.
- Gerçek bir kurulumda **kurulum dizinini** (kurulum programının çalıştığı klasör) cluster'ın ömrü boyunca saklayın: `metadata.json` (IPI'de imha için gerekir), `auth/` (ilk kimlikler), `.openshift_install.log` (teşhis). Sırları güvenli bir kasada tutun; dizin repoya girmez.

### Güvenlik

- **Sır sayılan dosyalar:** pull secret, `install-config.yaml` (pull secret içerir), Ignition dosyaları (`*.ign`), `auth/kubeconfig`, `auth/kubeadmin-password`, agent ISO'su; OpenShift Local'da `~/.crc/machines/crc/kubeconfig`, `~/.crc/machines/crc/kubeadmin-password`, `~/.crc/machines/crc/developer-password`, `~/.crc/machines/crc/id_ed25519` (CRC VM'inin SSH özel anahtarı) ve `~/.kube/config` (`crc start` buraya `crc-admin` ve `crc-developer` bağlamlarını token'larıyla yazar). Hiçbiri repoya, ekran görüntüsüne veya `evidence/` dizinine girmez. Kurs reposunun `.gitignore` dosyası bu adların bir kısmını engeller; ilk savunma sizsiniz.
- **`kubeadmin`** geçici bir ilk yönetici kimliğidir. Gerçek cluster'da bir kimlik sağlayıcısı (M10) yapılandırıldıktan sonra kaldırılması önerilir. OpenShift Local'da `crc console --credentials` parolayı ekrana basar; ders kaydında veya ekran paylaşımında bu komutu çalıştırmayın.
- **Portları açmayın:** OpenShift Local'ın 6443, 443, 80 portları bulut VM'inde internete açılmaz; erişim yalnızca SSH tüneliyle. Dikkat: user-mode ağda host **443 ve 80'i bütün arayüzlerde** (`0.0.0.0`) dinler; yalnızca 6443 ve 2222 `127.0.0.1`'e bağlıdır (5.10). Uygulama adreslerinizi dışarıdan koruyan şey GCP güvenlik duvarıdır; 80/443 için kural açmayın.
- **SELinux kapatılmaz:** Gerçek kurulumda yük dengeleyici veya HTTP sunucusu SELinux engeline takılırsa doğru boolean veya bağlam ayarlanır (`setsebool -P haproxy_connect_any=1`), SELinux kapatılmaz (M18).

### Maliyet

- Bu modülün Blok A'sı ücretsizdir. Blok B'nin ana yolu olan `ENV-01 (GCP VM)` ücretlidir: VM çalıştığı her saat makine ve RHEL PAYG lisansı, durduğu her gün disk ücretlenir. Fiyatlar ENV-01 kılavuzunun maliyet bölümündedir; bu modül fiyat vermez.
- Bu modülde OpenShift değerlendirme aboneliği başlatılmaz; 60 günlük süre M17 veya M18'deki gerçek kuruluma saklanır.
- **Bir sonraki modüllere dürüst bakış:** AWS üzerindeki IPI kurulumu (M17) NAT gateway, Elastic IP, yük dengeleyiciler ve EC2 instance'ları gibi **saatlik ücretlenen** kaynaklar oluşturur; bare metal çok node kurulumu (M18) ya fiziksel sunucular ya da büyük bir bulut VM'i ister. İkisi de sahibin açık bütçe onayına bağlıdır.

### Performans

- OpenShift Local'da iç içe sanallaştırma performansı düşürür; Google, CPU ağırlıklı işlerde %10 veya daha fazla kayıp olabileceğini belirtir. `crc start` dizüstü bilgisayardakinden uzun sürebilir.
- Gerçek kurulumda en kritik performans etkeni etcd diskidir (p99 fsync ≤ 10 ms). Kurulumdan önce disk gecikmesi ölçülür (M18, M32).

### Yüksek erişilebilirlik

- OpenShift Local ve SNO'da yüksek erişilebilirlik yoktur: tek etcd üyesi, tek API sunucusu, tek router. Node veya VM kapanırsa cluster kapanır.
- HA, en az üç etcd üyesi (üç control plane) veya iki node + arbiter / fencing ile sağlanır (5.5). Uygulama düzeyinde HA ayrıca birden çok worker ve `PodDisruptionBudget` gibi araçlar ister (M19, M35).

### Yedekleme

- OpenShift Local'da cluster yedeği alınmaz; saklanmaya değer olan şey **YAML dosyalarınızdır** (repo veya `oc get … -o yaml`). Instance silinebilir ve yeniden oluşturulabilir bir şey olarak düşünülmelidir.
- Gerçek cluster'da etcd yedeği ve felaket kurtarma M35'te ele alınır. Kurulum dizinindeki dosyalar (bölüm 9, Günlük operasyon) kurulumun "doğum belgesi"dir.

## 10. Otomasyon

- **Kurulum zaten bir otomasyondur.** IPI'de `openshift-install create cluster` tek komutla ağdan DNS'e kadar her şeyi oluşturur; Agent-based'de `agent create image` + `agent wait-for install-complete`. "Önce elle" ilkesi bu modülde kurulum adımlarının sırasını (5.2) ve kimin neyi yaptığını (5.3) anlamak demektir; M18'deki UPI referans turu (LAB-18-14) aynı adımları elle gösterir.
- **OpenShift Local yardımcı betikleri:** ENV-01 kılavuzundaki `20-install-crc.sh` (kurulum ve ayar), `25-switch-crc-version.sh` (sürüm geçişi), `30-start-crc.sh` (pull secret denetimiyle başlatma) LAB-16-03'ün elle yaptığınız adımlarını otomatikleştirir. Önce elle yapın, sonra betiği okuyun ve karşılaştırın.
- **Bu modülün betikleri** (`scripts/m16/`, `STATICALLY_VALIDATED`: sözdizimi ve sahte komutlarla mantık denemesi yapıldı, çalışan bir OpenShift Local'da henüz çalıştırılmadı; ayrıntı `scripts/README.md`):
  - `crc-inspect.sh`: LAB-16-04 ve LAB-16-05'in salt okunur incelemelerini tek raporda toplar (host, `crc`, kullanıcı birimleri, libvirt, `~/.crc`, adlar ve portlar, cluster). Sır dosyalarının içeriğini okumaz, yalnızca varlık ve izinlerini yazar. LAB-16-06'dan önce sağlıklı durumun "röntgenini" kaydetmek için kullanılır.
  - `break-crc.sh`: LAB-16-06'nın Kart 2, 3, 4 arızalarından birini (veya gizli seçilmiş birini, `random`) geri alınabilir biçimde uygular. Seçeneksiz yalnızca planı gösterir; `--confirm` ile ve `break` yazdıktan sonra uygular. Saat, SELinux, güvenlik duvarı, VM diski ve pull secret'a dokunmaz; `crc delete/cleanup/setup` çalıştırmaz.
  - `restore-crc.sh`: Kaydedilen arızayı geri alır ve sağlıklı durumu doğrular; `--apply --restart-vm` gerekirse `crc stop` + `crc start` yapar.

  Lablar önce elle yapılır; betikler aynı işin denetimli ve tekrarlanabilir hâlidir.
- **Ansible ve Terraform:** Altyapıyı (VM, DNS, yük dengeleyici) hazırlama otomasyonuna giriş M17'de, tam otomasyon M27'dedir. Installer'ın kendisinin yönettiği kaynakları Terraform ile ayrıca yönetmeye çalışmayın.

## 11. Sık Karşılaşılan Sorunlar ve Sorun Giderme

| Belirti | Olası neden | Teşhis komutu | Çözüm |
|---|---|---|---|
| `crc config set memory 8192` reddedildi | Değer `openshift` preset asgarisinin (10752 MiB) altında | `crc config get memory`, `crc config --help` | Asgariden büyük bir değer verin (kursta 24576) |
| `crc start`: pull secret soruyor veya `invalid pull secret` | `pull-secret-file` ayarlı değil veya dosya geçersiz JSON | `crc config get pull-secret-file`; ENV-01 F.2'deki `python3` kontrolü | Dosyayı yeniden indirip mod 600 ile koyun; içeriği ekrana basmayın |
| `crc status`: `OpenShift: Unreachable` | `crc daemon` durdu (SSH oturumu kapanınca, linger kapalı) | `systemctl --user status crc-daemon.service`, `loginctl show-user "$USER" --property=Linger` | `sudo loginctl enable-linger "$USER"`; `crc stop`, `crc start` |
| `oc login`: `no such host api.crc.testing` | `/etc/hosts` satırı yok veya bozuk | `getent hosts api.crc.testing`, `grep crc.testing /etc/hosts` | Yedekten geri yükleyin veya `crc stop` + `crc start` (satırları VM açılırken yazar). VM çalışırken `crc start` "already running" deyip erken döner ve `/etc/hosts`'a dokunmaz |
| `dig api.crc.testing` boş, ama `oc` çalışıyor | Beklenen davranış: ad `/etc/hosts`'ta, DNS'te değil | `getent hosts api.crc.testing` | Sorun değil (5.10) |
| `x509: certificate has expired or is not yet valid` | Bundle sertifikası dolmuş **veya** host saati yanlış | `timedatectl`, `chronyc tracking`, `crc version` | Önce saati düzeltin; sertifika gerçekten dolmuşsa `crc start`'ın yenilemesini bekleyin, olmazsa yeni `crc` sürümü + sil/yeniden oluştur |
| `crc start` zaman aşımı, Operator'lar hazır olmuyor | Bellek yetersiz, iç içe sanallaştırma yavaşlığı | `free -h`, `crc status`, `oc get co` | Bekleyin; `crc stop` + `crc start`; son çare `crc delete -f` |
| `crc setup`: libvirt grubu hatası | Grup üyeliği bu oturumda etkin değil | `id` | Çıkıp yeniden bağlanın |
| Sürüm geçişinden sonra eski sürüm açılıyor | Instance silinmedi veya `crc` bağı yanlış | `ls -l ~/.local/bin/crc`, `crc version` | ENV-01 H.5'i baştan uygulayın |
| `openshift-install explain installconfig.platform.foo` hata veriyor | Böyle bir alan yok | `openshift-install explain installconfig.platform` | Listedeki adlardan birini kullanın |
| `openshift-install version` çıktısındaki release image, `release.txt`'deki ile aynı değil | Farklı sürümün programını indirdiniz veya iki programı karıştırdınız | `ls -l`, `./openshift-install version` | Sürüm numaralı klasörlerde tutun (LAB-16-02) |
| "4.22 RHCOS 10 ile geliyor" sonucuna vardınız | `release.txt`'deki `machine-os` satırı yanıltıcı | `openshift-install coreos print-stream-json` (4.22 programıyla) | Varsayılan akış `rhel-9`'dur (5.7) |
| Web Console açılıyor ama Route adresiniz açılmıyor (Mac'ten) | Route adı VM'de çözülmüyor veya tünel/proxy ayarı eksik | VM'de `getent hosts <route-adı>` | `modify-hosts-file` açıkken `crc daemon` yeni Route adlarını `crc-admin-helper` ile VM'in `/etc/hosts` dosyasına `127.0.0.1` olarak kendisi ekler (`crc` v2.65.0 `cmd/crc/cmd/daemon.go`). Ad VM'de çözülüyorsa sorun tüneldedir (ENV-01 Faz G.5 ve Faz I) |

## 12. Gerçek Hayat Senaryosu

**Kurgusal şirket: Marmara Gıda.** Orta büyüklükte bir gıda üreticisi. Bilgi işlem ekibi altı kişi; VMware deneyimleri var, Kubernetes deneyimleri az. Üç ihtiyaçları var:

1. **Merkez veri merkezi:** Sipariş ve stok uygulamalarını container'a taşımak istiyorlar. Altı fiziksel sunucuları var (BMC'leri var), kurumsal DNS'i ağ ekibi yönetiyor ve her kayıt bir değişiklik talebiyle açılıyor. Güvenlik ekibi, üretim ağındaki sunucuların internete **çıkmasına izin vermiyor**; yalnızca bir vekil (proxy) sunucu üzerinden belirli adreslere çıkış var.
2. **Üç fabrika:** Her fabrikada üretim hattını izleyen küçük bir uygulama var. Fabrikalarda tek bir güçlü sunucu barındırılabiliyor; bakım personeli BT bilmiyor.
3. **Geliştiriciler:** Beş geliştirici uygulamalarını dizüstü bilgisayarlarında OpenShift'e yakın bir ortamda denemek istiyor.

**Sorular:**

- Merkez için hangi yöntem ve topoloji? Kurumsal DNS sürecini ve internet kısıtını nasıl hesaba katarsınız? Hangi DNS kayıtlarını ağ ekibinden talep edersiniz?
- Fabrikalar için hangi topoloji? Yüksek erişilebilirlik olmamasının riski nedir, nasıl azaltılır?
- Geliştiriciler için ne önerirsiniz; bu önerinin sınırları neler?
- Kararlarınızın hangileri birinci gün kararıdır (sonradan değiştirilemez)?

**Model yaklaşım (özet):** Merkezde, internet kısıtı nedeniyle **Agent-based Installer** (vekil sunucu üzerinden bağlantılı kurulum mümkünse de, tamamen bağlantısız bir mirror registry ile kurmak uzun vadede daha öngörülebilirdir) ve altı sunucuyla **3 control plane + 3 worker**. Ağ ekibinden `api`, `api-int`, `*.apps` ve her node için A + PTR kayıtları; ya iki VIP (`platform: baremetal`) ya da kurumun mevcut yük dengeleyicisinde 6443/22623/443/80 havuzları. Fabrikalarda **SNO** (Agent-based ile aynı dosya kalıbından üretilmiş ISO'lar); HA yokluğu, yedek parça ve hızlı yeniden kurulum prosedürüyle karşılanır. Geliştiricilere **OpenShift Local** (yalnızca geliştirme; üretimle aynı sürümde tutulmalı) veya paylaşımlı bir geliştirme cluster'ında namespace. Birinci gün kararları: cluster adı ve alan adı, ağ aralıkları (`clusterNetwork`, `serviceNetwork`'ün kurum ağıyla çakışmaması), topoloji, platform türü. Ayrıntılı model yanıt eğitmen materyalindedir.

## 13. Mini Proje

**PRJ-03 adım 1 — Kurulum yöntemi kararı.** (PRJ-03, M17 ve M18'de bu kararın uygulanmasıyla devam eder.)

**Senaryo:** Kurgusal **Ege Sağlık Grubu**, iki hastane ve bir merkez ofisten oluşur. Hasta kayıtları yasal olarak kurum dışına çıkamaz; hastane veri merkezleri internete yalnızca güncelleme penceresinde, onaylı bir vekil üzerinden çıkar. Merkez ofis, yeni bir randevu uygulaması için AWS kullanmayı düşünüyor. BT ekibi sekiz kişi; ikisi Red Hat sertifikalı. Bütçe donanım için var, yönetilen hizmet aboneliği için yok.

**Görev:**

1. `labs/files/lab-16-01/decision-matrix.md` şablonuyla, en az dört seçeneği (ör. Agent-based bare metal, Assisted, UPI, AWS IPI, ROSA) en az beş ağırlıklı ölçütle karşılaştıran bir karar matrisi.
2. `labs/files/lab-16-01/adr-template.md` şablonuyla bir ADR: hastane veri merkezleri için yöntem ve topoloji kararı.
3. Seçtiğiniz topoloji için bir sayfalık taslak: makine listesi (rol, sayı, asgari kaynak — T2'den), DNS kayıtları listesi (5.6), yük dengeleyici veya VIP kararı.
4. Birinci gün kararlarının listesi ve her biri için "neden şimdi karar vermek zorundayız" notu.

**Teslim kriterleri:** Sır ve fiyat yok; her kaynak ve sürüm bilgisi bu modüle veya resmî belgeye dayanır; ADR'de en az bir reddedilen seçenek ve en az bir kabul edilen risk var. Değerlendirme: `instructor/rubric.md`.

## 14. Değerlendirme

- **Quiz:** `quiz.md` — yöntem–senaryo eşleştirme, "kurulum sırası" sıralama sorusu, uç nokta ve port soruları, OpenShift Local sınırları.
- **Hızlı not sayfası:** `cheatsheet.md` — `openshift-install`, `crc` ve inceleme komutları, DNS/port tablosu.
- **Uygulamalı:** LAB-16-03..05 kanıtları (sırsız) ve LAB-16-06 teşhis notu.
- **ADR rubriği:** LAB-16-01 ve mini proje, `instructor/rubric.md`.

**Mülakat soruları (Seviye 2):**

1. IPI ile UPI arasındaki fark nedir? Bare metal'de IPI kullanırken hâlâ sizin yapmanız gereken işler nelerdir?
2. Bootstrap makinesi ne yapar, ne zaman ve neden kaldırılır? Agent-based Installer'da bootstrap nerededir?
3. `api` ile `api-int` neden ayrı adlardır? 22623 portu nedir, neden dışarıya açılmaz?
4. Bir müşteri "Ignition dosyalarını dün ürettik, bugün kuruluma devam edeceğiz" diyor. Ne söylersiniz?
5. İnternete çıkamayan bir veri merkezine OpenShift kurmanız istendi. Hangi yöntemi seçersiniz, hangi ek bileşenlere ihtiyacınız olur?
6. Compact cluster'da Ingress yük dengeleyici hangi node'lara yönlendirir? 3+N'de?
7. OpenShift Local'ı neden üretimde kullanamazsınız? Üç teknik gerekçe verin.
8. 4.22 ile 5.0 arasında kurulumu etkileyen en önemli fark nedir?

Model yanıtlar: `instructor/challenge-solutions.md`.

## 15. Kaynaklar

Hepsi **2026-12-08** tarihinde okundu. OpenShift belgeleri: `https://github.com/openshift/openshift-docs/blob/<dal>/<yol>`, `<dal>` = `enterprise-4.22` veya `enterprise-5.0` (belirtilmedikçe iki dalda aynı). docs.redhat.com'daki yayımlanmış karşılıkları "Installing" ve "Installation overview" kitaplarıdır; otomatik erişime kapalı olduğu için kaynak dosyalar okundu.

**Kurulum süreci ve yöntemler**

- Kurulum programı, varlık zinciri, yöntemler: `modules/about-the-installation-program.adoc`, `modules/installation-process.adoc`, `modules/installation-overview.adoc`
- Bootstrap adımları, 24/12 saat kuralı: `modules/installation-process-details.adoc`
- Desteklenen yöntemler ve platformlar: `modules/installing-preparing-supported-installation-methods-reference.adoc`
- Agent-based Installer (platformlar, topolojiler, rendezvous host): `modules/understanding-agent-install.adoc`
- Assisted Installer: `installing/installing_on_prem_assisted/installing-on-prem-assisted.adoc`; <https://github.com/openshift/assisted-service> (`data/default_release_images.json`)

**Kaynaklar, DNS, yük dengeleme**

- Asgari kaynaklar: `modules/installation-minimum-resource-requirements.adoc`, `modules/install-sno-requirements-for-installing-on-a-single-node.adoc`
- DNS: `modules/installation-dns-user-infra.adoc`
- Yük dengeleme: `modules/installation-load-balancing-user-infra.adoc`, `modules/ipi-install-network-requirements.adoc`, `modules/nw-osp-configuring-external-load-balancer.adoc`, `modules/agent-install-load-balancing-none.adoc`

**Sürüm notları**

- `modules/rn-ocp-release-notes-technology-preview.adoc`, `modules/rn-ocp-release-notes-deprecated-removed-tables.adoc`, `modules/rn-ocp-release-notes-removed-features.adoc`, `modules/rn-ocp-release-notes-new-features.adoc`

**Kaynak kod ve indirmeler**

- `openshift/installer` (`release-4.22`, `release-5.0`): `cmd/openshift-install/create.go`, `pkg/explain/cmd.go`, `pkg/types/installconfig.go`, `pkg/rhcos/stream.go` — <https://github.com/openshift/installer>
- İstemciler, `release.txt`, `sha256sum.txt`: <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/4.22.24/>, <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/5.0.3/>
- Resmî indirme girişi: <https://console.redhat.com/openshift/install>

**OpenShift Local**

- `crc-org/crc` v2.65.0: `pkg/crc/constants/constants.go`, `pkg/crc/config/settings.go`, `pkg/crc/machine/bundle/metadata.go` — <https://github.com/crc-org/crc/tree/v2.65.0>
- Kurulum, yükseltme, iç içe sanallaştırma: <https://crc.dev/docs/installing/>
- Kurs ortamı: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md); `versions.yaml` → `openshift_local`, `openshift_local_previous`

**Kursun ortak mimari belgesi:** [`docs/architecture/installation-overview.md`](../../docs/architecture/installation-overview.md)

## 16. Kabul Kriterleri ve Doğrulama Durumu

- [ ] LAB-16-02 `crc-host` üzerinde sahibi tarafından çalıştırıldı; `openshift-install version`, `explain` ve `print-stream-json` çıktıları `evidence/LAB-16-02/` altına kaydedildi
- [ ] Pull secret yerleştirildi; LAB-16-03..05 `ENV-01 (GCP VM)` üzerinde 5.0.0 ile çalıştırıldı; sırlar temizlenmiş çıktılar `evidence/` altında
- [ ] LAB-16-03'ün 4.22.14'e geçiş adımı en az bir kez yapıldı; geçiş süresi `instructor/field-notes.md`'ye yazıldı
- [ ] LAB-16-06 senaryoları denendi; her senaryonun gerçek belirtisi ve geri alma adımı doğrulandı
- [ ] "Doğrulanmalı" maddeleri (`instructor/field-notes.md` listesi) kapatıldı
- [ ] Slayt taslağı, quiz ve hızlı not sayfası üretildi
- [ ] Teknik inceleme ve dil incelemesi yapıldı
- **Durum:** `DOCUMENTED`

## 17. Resmî Doküman Eşlemesi

Bu modülün her bölümünü resmî belgede nerede bulacağınızı gösterir. Kitap ve bölüm adları, `openshift/openshift-docs` deposunun `enterprise-5.0` dalındaki içindekiler haritasından (`_topic_maps/_topic_map.yml`) alındı (2026-12-08). `enterprise-4.22` dalında aynı yapı geçerlidir. `docs.redhat.com` üzerindeki yayımlanmış kitap başlıkları bu modülde doğrulanamadı (erişim engeli); başlık farklıysa bölüm adıyla arayın.

| README bölümü | Kitap › bölüm | Kaynak dosya (openshift-docs) |
|---|---|---|
| 5.1–5.2 Anatomi, kurulum sırası, 24 saat kuralı | Architecture › Installation and update; Installing › Installation overview › Installation overview | `architecture/architecture-installation.adoc`, `modules/installation-process-details.adoc` |
| 5.3–5.4 Altyapıyı kim sağlar, yöntem seçimi | Installing › Installation overview › Selecting an installation method and preparing a cluster | `installing/overview/installing-preparing.adoc`, `modules/installation-overview.adoc` |
| 5.4 Agent-based Installer | Installing › Installing an on-premise cluster with the Agent-based Installer (Preparing to install…, Installing a cluster) | `installing/installing_with_agent_based_installer/` |
| 5.4 Assisted Installer | Installing › Installing on-premise with Assisted Installer › Installing an on-premise cluster using the Assisted Installer | `installing/installing_on_prem_assisted/` |
| 5.4, 5.6 UPI ve IPI bare metal | Installing › Installing on bare metal › User-provisioned infrastructure / Installer-provisioned infrastructure | `installing/installing_bare_metal/upi/installing-bare-metal.adoc`, `installing/installing_bare_metal/ipi/ipi-install-overview.adoc` |
| 5.4 Platform `none` | Installing › Installing on any platform › Installing a cluster on any platform | `installing/installing_platform_agnostic/installing-platform-agnostic.adoc` |
| 5.5 SNO | Installing › Installing on a single node | `installing/installing_sno/` |
| 5.5 İki node + arbiter / fencing | Installing › Installing a Two Node OpenShift Cluster | `installing/installing_two_node_cluster/` |
| 5.5 Hosted Control Planes | Hosted control planes › Hosted control planes overview; Preparing to deploy… › Requirements | `modules/hcp-support-matrix.adoc` |
| 5.5 Cluster yetenekleri (capabilities) | Installing › Installation overview › Cluster capabilities | `installing/overview/cluster-capabilities.adoc` |
| 5.6 DNS ve yük dengeleyici | Installing › Installing on bare metal › User-provisioned infrastructure › Installing a user-provisioned cluster on bare metal (gereksinim bölümleri) | `modules/installation-dns-user-infra.adoc`, `modules/installation-load-balancing-user-infra.adoc` |
| 5.6 `install-config.yaml` alanları | Installing › Installation configuration › Installation configuration parameters | `installing/install_config/installation-config-parameters-generic.adoc` (bare metal için `installing/installing_bare_metal/upi/installation-config-parameters-bare-metal.adoc`) |
| 5.7 Bağlantısız kurulum, `oc-mirror` | Disconnected environments › Mirroring images by using oc-mirror plugin; Installing a cluster in a disconnected environment | `disconnected/` |
| 5.7 Sürüm farkları, kullanımdan kaldırılanlar | Release notes | `modules/rn-ocp-release-notes-*.adoc` |
| 5.13 Sonradan node ekleme | Nodes › Adding worker nodes to an on-premise cluster; Adding worker nodes to single-node OpenShift clusters | `nodes/nodes/nodes-nodes-adding-node-iso.adoc`, `nodes/nodes/nodes-sno-worker-nodes.adoc` |
| 5.13 etcd | etcd | `etcd/` |
| 11, 5.14 Kurulum sorunları | Installing › Validation and troubleshooting › Troubleshooting installation issues | `installing/validation_and_troubleshooting/installing-troubleshooting.adoc` |
| 5.8–5.14 OpenShift Local | OpenShift Local Getting Started Guide (`crc.dev`) | <https://crc.dev/docs/installing/>; `crc-org/docs` (`troubleshooting.adoc`, `administrative-tasks.adoc`) |

> **Not:** Dosya yolları `enterprise-5.0` dalına göredir ve 2026-12-08 tarihinde depoda bulunduğu kontrol edildi. Belgeyi GitHub'da okurken `include::` satırları modül dosyalarını (`modules/…`) gösterir.
