# LAB-17-10 — Karşılaştırma Çalışması: UPI/CloudFormation, Mevcut VPC, Private Cluster, STS, ROSA, AWS Bare Metal, GCP IPI (ENV-09) Kontrol Listesi

Bu kâğıt labında, LAB-17-06'da uyguladığınız (veya izlediğiniz) varsayılan AWS IPI kurulumunu altı alternatifle karşılaştırırsınız. Her seçenek için "altyapıyı kim oluşturur, DNS ve yük dengeleyici nereden gelir, cluster içinde hangi kimlik bilgisi durur, imhada ne kalır, işletim sorumluluğu kimdedir" sorularını resmî kaynaklarla yanıtlar, üç müşteri senaryosu için gerekçeli seçim yaparsınız. Son bölümde aynı IPI mantığının Google Cloud'daki karşılığı için bir kontrol listesi doldurursunuz. Hiçbir bulut kaynağı oluşturulmaz.

| | |
|---|---|
| **Modül** | M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~45 dk |
| **Uyumlu ortamlar** | Kâğıt / tarayıcı; depo klonu (dosyaları okumak için). Bulut hesabı gerekmez |
| **Gerekli yetki** | Yok |
| **Öğrenci başına ortam** | Gerekmez. Sınıfta 3–4 kişilik gruplar |
| **Doğrulama durumu** | `DOCUMENTED` |

> **Not — Fiyat yok:** Bu çalışmada hiçbir fiyat yazılmaz. Maliyet farkları "hangi kaynak ek olarak ücretlenir, fatura kimden gelir" düzeyinde konuşulur. Rakam gerekiyorsa LAB-17-04'teki yöntemle (AWS Pricing Calculator, tarih ve bölgeyle) ayrıca hesaplanır.

## İçindekiler

- [Amaç](#amaç)
- [Seviye & Süre](#seviye--süre)
- [Ön Koşullar](#ön-koşullar)
- [Uyumlu Ortamlar](#uyumlu-ortamlar)
- [Senaryo](#senaryo)
- [Adımlar](#adımlar)
- [Sonuç Doğrulaması](#sonuç-doğrulaması)
- [Sık Karşılaşılan Hatalar](#sık-karşılaşılan-hatalar)
- [Temizlik](#temizlik)
- [Challenge](#challenge)
- [Eğitmen Notu](#eğitmen-notu)
- [Doğrulama Durumu](#doğrulama-durumu)
- [Kaynaklar](#kaynaklar)

## Amaç

Bu lab sonunda:

- Varsayılan IPI ile UPI (CloudFormation), mevcut VPC'ye kurulum ve private cluster arasındaki farkı "kim neyi oluşturur" ölçütüyle **karşılaştırabileceksiniz**.
- Kimlik bilgisi kipinin (mint / passthrough / manual + STS) kurulum yönteminden **bağımsız** bir karar olduğunu **açıklayabileceksiniz**.
- Self-managed OpenShift ile ROSA arasındaki sorumluluk ve faturalandırma farkını **ayırt edebileceksiniz**.
- AWS'de OpenShift Virtualization için `*.metal` worker havuzunun neden gerektiğini **açıklayabileceksiniz**.
- Bir müşteri senaryosu için gerekçeli bir yöntem **seçebilecek** ve AWS IPI bilgisini GCP IPI kontrol listesine **aktarabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli kâğıt çalışması
- **Dağılım:** Adım 1 (dosya karşılaştırma) ~10 dk · Adım 2 (matris) ~15 dk · Adım 3 (senaryolar) ~12 dk · Adım 4 (GCP kontrol listesi) ~8 dk

## Ön Koşullar

- [ ] LAB-17-05 (`install-config.yaml`) ve LAB-17-07 (kurulum sonrası tur) yapıldı veya okundu.
- [ ] M16'daki IPI/UPI tanımlarını biliyorsunuz (M16 README 5.3).
- [ ] M17 README'deki kimlik bilgisi kipleri bölümünü ve `architecture.md`'deki IPI ↔ UPI ↔ ROSA tablosunu okudunuz.
- [ ] Depo klonu elinizde (dosyaları `diff` ile karşılaştırmak için). Klonunuz yoksa dosyaları GitHub'da açabilirsiniz.

## Uyumlu Ortamlar

| Ortam | Durum |
|---|---|
| Kâğıt / tarayıcı + depo klonu | **Uyumlu** |
| Herhangi bir Linux / macOS terminali (yalnızca `diff`) | Uyumlu |

## Senaryo

Bir danışmanlık şirketinde çalışıyorsunuz. Üç müşteri, AWS'de OpenShift istiyor ama koşulları farklı (Adım 3). Kurulum ekibinin elinde LAB-17-06'daki varsayılan IPI deneyimi var. Müşterilere öneri sunmadan önce ekibin ortak bir karşılaştırma matrisi hazırlaması gerekiyor: "Varsayılan yoldan ne zaman ve nasıl ayrılırız, ayrıldığımızda neyi biz üstlenmiş oluruz?"

## Adımlar

### Adım 1 — Kursun `install-config` varyantlarını yan yana okuyun

Varyantlar: `modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-05/`

```bash
cd ~/openshift/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-05
diff <(grep -vE '^\s*#' install-config.aws-default.yaml) <(grep -vE '^\s*#' install-config.aws-existing-vpc.yaml)
diff <(grep -vE '^\s*#' install-config.aws-existing-vpc.yaml) <(grep -vE '^\s*#' install-config.aws-private.yaml)
diff <(grep -vE '^\s*#' install-config.aws-default.yaml) <(grep -vE '^\s*#' install-config.aws-sts.yaml)
```

**Açıklama:**

- `cd …`: Depo klonunuzun yolu farklıysa (`REPO_DIR`) ona göre değiştirin.
- `grep -vE '^\s*#'`: Yorum satırlarını, girintili olanlar (`  # ...`) dahil, atar; yalnızca YAML alanları karşılaştırılır. (`grep -v '^#'` yalnızca satır başındaki yorumları atardı; dosyalardaki girintili açıklamalar diff'e karışırdı.)
- `<( … )` (süreç ikamesi): Bir komutun çıktısını `diff`'e dosya gibi verir.
- Üç karşılaştırma: varsayılan ↔ mevcut VPC, mevcut VPC ↔ private, varsayılan ↔ STS.

Her `diff` için bir cümle yazın: "Bu varyantta değişen alan(lar) ___; bunun anlamı ___." Sonra her dosyanın **yorum satırlarını** okuyun; dosyaların başındaki açıklamalar farkların gerekçesini verir.

**Beklenen bulgular (kendi cümlelerinizle):**

- Mevcut VPC: `machineNetwork` sizin VPC aralığınız olur; `platform.aws.vpc.subnets` altında subnet kimlikleri listelenir.
- Private: `publish: Internal`; yalnızca private subnet'ler.
- STS: tek fark `credentialsMode: Manual`; asıl iş kurulumdan önce `ccoctl` ile yapılır.

### Adım 2 — Karşılaştırma matrisini doldurun

Aşağıdaki matrisi kopyalayın ve **her hücreyi** resmî kaynakla doldurun. İlk sütun örnek olarak doldurulmuştur. Hücreye kaynağını kısa yazın (ör. "private-clusters-about-aws", "aws-ipi.md I.4", "ENV-10 README").

| Ölçüt | IPI — varsayılan (LAB-17-06) | UPI — CloudFormation | IPI — mevcut VPC | IPI — private cluster | Kimlik kipi: manual + STS | ROSA | AWS bare metal worker havuzu |
|---|---|---|---|---|---|---|---|
| VPC, subnet, NAT, internet gateway'i kim oluşturur? | Installer | | | | | | |
| Makineleri (EC2) kim oluşturur? | Installer (control plane) + Machine API (worker) | | | | | | |
| Yük dengeleyiciler ve DNS kayıtları | Installer (API NLB'leri, `api` kaydı) + Ingress Operator (router LB, `*.apps`) | | | | | | |
| Public Route 53 zone gerekir mi? | Evet | | | | | | |
| İnternetten erişim (API, Route'lar) | Var (`publish: External`) | | | | | | |
| Cluster içinde uzun ömürlü AWS anahtarı durur mu? | Evet (CCO mint: bileşen başına IAM kullanıcısı) | | | | | | |
| Kurulum aracı | `openshift-install create cluster` | | | | | | |
| `destroy cluster` sonrası sizde kalan / sizin silmeniz gereken | Etiketsiz veya cluster dışından eklenen kaynaklar; public zone (bilerek) | | | | | | |
| Kurulum, güncelleme, arıza sorumluluğu | Sizde (self-managed) | | | | | | |
| Faturalandırma modeli (fiyatsız) | Altyapı AWS'den, OpenShift aboneliği Red Hat'ten ayrı | | | | | | |
| Ne zaman seçilir (bir cümle) | Hızlı, standart, kısa ömürlü veya yeni hesaplı kurulum | | | | | | |

**Doldururken kullanacağınız kaynaklar (hepsi bu depoda veya resmî belgede):**

- **UPI — CloudFormation:** Resmî belge, AWS'de kullanıcı tarafından sağlanan altyapıyı CloudFormation şablonlarıyla anlatır: VPC, ağ ve yük dengeleyiciler, güvenlik grupları ve IAM rolleri, bootstrap, control plane ve worker için ayrı yığınlar (stack). Installer yalnızca `install-config.yaml`, manifest ve Ignition dosyalarını üretir. Worker'lar Machine API ile değil, sizin yığınlarınızla gelir; bu yüzden node CSR'larını onaylamak ve image registry depolamasını yapılandırmak da sizin adımlarınızdır. (`installing_aws/upi/installing-aws-user-infra.adoc`)
- **Mevcut VPC:** Installer artık internet gateway, NAT gateway, subnet, route table, VPC, DHCP seçenekleri ve VPC endpoint oluşturmaz. Public cluster için her AZ'de bir public ve bir private subnet; public subnet'ten internet gateway'e, private subnet'ten NAT gateway'e rota gerekir; VPC aralığı `machineNetwork`'ü kapsamalıdır. (`modules/installation-custom-aws-vpc.adoc`; `install-config.aws-existing-vpc.yaml` yorumları)
- **Private cluster:** Mevcut bir private VPC ve subnet'ler **zorunludur**. Public subnet, public yük dengeleyici ve `baseDomain` ile eşleşen public Route 53 zone'u gerekmez ve oluşturulmaz; installer `baseDomain` ile bir **private** zone oluşturur. Cluster yine de AWS API'lerine erişmek için internete çıkmalıdır. Installer'ı VPC'ye erişebilen bir makineden (bastion, VPN, Direct Connect) çalıştırırsınız. (`modules/private-clusters-about-aws.adoc`; `install-config.aws-private.yaml` yorumları)
- **Manual + STS:** Bileşenler, `ccoctl`'un sizin hesabınızda oluşturduğu IAM rollerini kısa ömürlü token'larla üstlenir; cluster'da uzun ömürlü anahtar saklanmaz. `ccoctl` bir OIDC sağlayıcısı, bir S3 bucket'ı ve bileşen rolleri oluşturur; bunları `destroy cluster` **silmez**, `ccoctl aws delete` siler. Kimlik kipi, varsayılan / mevcut VPC / private kurulumların **hepsiyle** birleştirilebilir. (`install-config.aws-sts.yaml`; `ENV-10 (AWS IPI)` rehberi E.4 ve I.4; LAB-17-08 Adım 5)
- **ROSA:** AWS ve Red Hat'in birlikte işlettiği yönetilen hizmet. Kurulum, bakım ve yükseltmeyi Red Hat SRE ekibi yapar; %99,95 SLA. Ücret AWS faturasından gelir: worker başına (4 vCPU) saatlik hizmet ücreti, HCP modelinde ayrıca cluster ücreti, artı altyapı. Kurulum `rosa` CLI ve Hybrid Cloud Console ile yapılır; `openshift-install` kullanılmaz. (AWS ROSA kullanıcı kılavuzu; `ENV-10 (AWS IPI)` rehberi "ROSA ile farkı")
- **AWS bare metal worker havuzu:** Red Hat, AWS'de OpenShift Virtualization için yalnızca bare metal (`*.metal`) worker'ları belgeler (`virt-aws-bm.adoc`): mevcut IPI cluster'ına `*.metal` instance'larından oluşan ayrı bir worker `MachineSet`'i eklenir. AWS Şubat 2026'dan beri bazı sanal instance ailelerinde iç içe sanallaştırma sunar; ama bu, OpenShift Virtualization için belgelenmiş bir yol değildir ve kursta **desteklenmiyor / deneysel** olarak ele alınır. Kurs kapsamında **yalnızca plan düzeyindedir** (çok yüksek maliyet sınıfı). Desteklenen metal ailelerinin tam listesi "doğrulanmalı". (`environments/ENV-10-aws-bare-metal/README.md`)

> **İpucu:** "Kimlik kipi: manual + STS" sütunu bir kurulum yöntemi değil, diğer sütunlara eklenen bir seçimdir. Bu sütunu doldururken "varsayılan IPI + STS" düşünün ve yalnızca **değişen** hücreleri yazın.

### Adım 3 — Üç müşteri senaryosu

Her senaryo için bir seçim yapın ve 4–6 cümlelik gerekçe yazın. Gerekçede (a) senaryodaki **eleme** kısıtını, (b) seçtiğiniz seçeneğin sizin üstlendiğiniz ek işini, (c) bir riski yazın. Birden fazla sütunu birleştirebilirsiniz (ör. "mevcut VPC + private + STS").

**Senaryo A — Kamu kurumu:** Güvenlik politikası, uzun ömürlü bulut erişim anahtarlarının herhangi bir sunucuda saklanmasını yasaklıyor. Cluster'ın API'si ve uygulamaları **internetten erişilemez** olmalı; kurum zaten bir ağ ekibinin yönettiği VPC ve Direct Connect bağlantısına sahip. Platform ekibi kendi işletmek istiyor.

**Senaryo B — Girişim şirketi:** Üç kişilik bir geliştirme ekibi, Kubernetes işletme deneyimi yok. Fatura tek kalemde AWS'den gelsin istiyorlar ve güncellemelerle uğraşmak istemiyorlar. Uygulamaları internete açık bir web hizmeti.

**Senaryo C — Sanallaştırma göçü:** Bir şirket, şirket içindeki sanal makinelerinin bir kısmını AWS'ye taşıyıp OpenShift Virtualization ile çalıştırmak istiyor. Aynı cluster'da container uygulamaları da olacak. Bütçe onayı süreci uzun.

### Adım 4 — GCP IPI (`ENV-09`) kontrol listesi

Kursun ortam profillerinden `ENV-09` Google Cloud üzerinde IPI kurulumunu temsil eder (ortam kılavuzu henüz yazılmadı; bu adım plan düzeyindedir). AWS'de öğrendiklerinizi GCP'ye aktarın: aşağıdaki kontrol listesinde her AWS adımının GCP karşılığını resmî belgeden doldurun.

| AWS IPI'da (M17) | GCP IPI karşılığı | Kaynak (resmî belge modülü) | Durum |
|---|---|---|---|
| AWS hesabı, bölge seçimi | Bir GCP **projesi**; `install-config.yaml`'da `platform.gcp.projectID` ve `platform.gcp.region` | `installing_gcp` | |
| IAM kullanıcısı `ocp-installer` + `AdministratorAccess` | Gerekli rollere sahip bir **hizmet hesabı** (service account); en kolay yol `Owner` rolüdür ama projede tam yetki verir; anahtar JSON olarak oluşturulur veya hizmet hesabı bir VM'e bağlanır (bu durumda `credentialsMode: Manual`) | `installation-gcp-service-account.adoc` | |
| — | Projede açılması gereken API'ler: Compute Engine, Cloud Resource Manager, Cloud DNS, IAM Service Account Credentials, IAM, Service Usage | `installation-gcp-enabling-api-services.adoc` | |
| Route 53 public hosted zone + NS delegasyonu (LAB-17-03) | Aynı projede, alan adı için yetkili, ayrılmış bir **Cloud DNS public zone**'u; kayıt şirketinde veya üst alan adında NS delegasyonu | `installation-gcp-dns.adoc` | |
| Service Quotas (vCPU, EIP, VPC, NAT) (LAB-17-04) | GCP kota tablosu: hizmet hesapları, güvenlik duvarı kuralları, forwarding rule'lar, statik/global IP adresleri, sağlık denetimleri, ağlar, router'lar … (bir kısmı bootstrap sonrası silinir) | `installation-gcp-limits.adoc` | |
| `aws-preflight.sh` | (Kursta karşılığı yok — Challenge 3) | — | |
| `openshift-install create cluster` / `destroy cluster` | Aynı komutlar; imha için yine kurulum dizini ve `metadata.json` gerekir | `installation-uninstall-clouds.adoc` (GCP bölümü) | |
| İmha sonrası kalıntı kontrolü | Resmî belge GCP için ayrıca paylaşımlı VPC host projelerindeki IAM izinlerine ve kullanılmayan sağlık denetimlerine dikkat çeker | `installation-uninstall-clouds.adoc` | |
| Kursun GCP düzeni | M17 S1'de incelenen `ENV-06` (salt okunur vaka) ve LAB-17-01'deki AWS karşılık tablosu | LAB-17-01 | |

"Durum" sütununa `doğrulandı` (belgeyi okudunuz), `doğrulanmalı` (okuyamadınız) veya `fark var` (AWS'den belirgin biçimde farklı) yazın.

## Sonuç Doğrulaması

- [ ] Üç `diff` için birer cümle yazıldı.
- [ ] Matrisin bütün hücreleri dolu ve her hücrenin kısa kaynak notu var.
- [ ] "Manual + STS" sütununda yalnızca değişen hücreler yazıldı ve imhadaki ek adım (`ccoctl aws delete`) belirtildi.
- [ ] Üç senaryonun her birinde eleme kısıtı, üstlenilen ek iş ve bir risk var.
- [ ] GCP kontrol listesi dolu; "Durum" sütunu işaretli.
- [ ] Hiçbir yerde fiyat yazılmadı.

## Sık Karşılaşılan Hatalar

| Hata | Neden yanlış | Doğrusu |
|---|---|---|
| "Private cluster = internetsiz cluster" | Private cluster yine AWS API'lerine erişmek için internete çıkar; erişilemeyen şey cluster'ın **dışarıya açık uç noktalarıdır** | Tamamen bağlantısız kurulum ayrı bir yöntemdir (kısıtlı ağ / mirror registry; M18 LAB-18-15) |
| "Private cluster'ı installer VPC'siyle kurarız" | Private cluster mevcut bir VPC ister | Mevcut VPC + private birlikte düşünülür |
| STS'yi ayrı bir kurulum yöntemi sanmak | STS bir kimlik bilgisi kipidir | Diğer yöntemlerle birleşir; imhada `ccoctl aws delete` eklenir |
| "UPI'da da worker'ları Machine API getirir" | UPI'da worker'lar sizin CloudFormation yığınlarınızdan gelir | CSR onayı ve image registry depolaması da sizin adımınızdır |
| "ROSA'yı `openshift-install` ile kurarız" | ROSA `rosa` CLI ve Hybrid Cloud Console ile kurulur | — |
| "Standart EC2'de iç içe sanallaştırmayla OpenShift Virtualization yeterli" | AWS bazı sanal instance'larda iç içe sanallaştırma sunsa da Red Hat AWS için yalnızca bare metal'i belgeler; iç içe yol desteklenmiyor / deneysel | `*.metal` worker havuzu (plan düzeyi) |
| Matrise fiyat yazmak | Kurs kuralı: fiyat yok | "Ek ücretli kaynak: …", "fatura kimden gelir" düzeyinde kalın |

## Temizlik

Bu lab hiçbir kaynak oluşturmaz. `diff` komutları yalnızca okur. Matrisinizi ve senaryo yanıtlarınızı `evidence/LAB-17-10/` altına koyabilirsiniz (sır içermez; fiyat içermediğini kontrol edin).

## Challenge

1. **Üç sütunu birleştirin:** Senaryo A için `install-config.aws-private.yaml`'ı temel alıp STS kipini ekleyen bir `install-config` taslağını **yalnızca kâğıt üzerinde** yazın (dosya oluşturmanız gerekmez). Hangi alanları değiştirdiniz? Kurulumdan önce hangi kaynaklar (VPC dışında) sizin tarafınızdan hazırlanmış olmalı? İmha sırası ne olur?
2. **Compact ve SNO:** Resmî belge AWS'de üç node'lu (compact) cluster'ı (`compute.replicas: 0`) ve tek node'lu OpenShift'i (SNO) destekler. Matrise "IPI — compact" sütunu ekleyin: hangi hücreler değişir? Belge, compact'ta control plane node'larının iş yükü çalıştırdığı için ek abonelik gerektiğini söyler; bunu "Faturalandırma" hücresine nasıl yazarsınız?
3. **GCP için ön kontrol:** `aws-preflight.sh`'ın yedi bölümünü (araçlar, kimlik, bölge, instance tipleri, DNS, kota, girdiler) GCP'ye uyarlasaydınız her bölümde hangi `gcloud` sorgusunu kullanırdınız? Komutları yazmanız gerekmez; her bölüm için "ne kontrol edilir" cümlesini yazın ve komut adlarını "doğrulanmalı" diye işaretleyin.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Sınıf düzeni:** 3–4 kişilik gruplar. Adım 2'de her gruba iki sütun verin (ör. grup 1: UPI + mevcut VPC; grup 2: private + STS; grup 3: ROSA + bare metal); 15 dakika sonra her grup sütunlarını tahtadaki ortak matrise yazsın. Adım 3'ü bütün gruplar yapar.
- **Vurgulanacak noktalar:** (1) Her alternatif, varsayılan IPI'nın üstlendiği bir işi size geri verir; seçim "hangi işi kim yapacak" kararıdır. (2) Kimlik kipi kurulum yönteminden bağımsızdır. (3) Private ≠ bağlantısız. (4) ROSA bir kurulum yöntemi değil, bir işletim modelidir. (5) AWS'de OpenShift Virtualization için belgelenen yol `*.metal` worker'lardır. "AWS artık iç içe sanallaştırma sunuyor" itirazı gelirse ayrımı yapın: AWS'nin özelliği sunması, Red Hat'in o yolu belgelediği veya desteklediği anlamına gelmez (kurs bunu desteklenmiyor / deneysel diye etiketler; Red Hat'in açık destek ifadesi doğrulanmalı).
- **Senaryo yanıtları:** Tek doğru yok; rubrik eleme kısıtının doğru uygulanmasını ölçer. Model yanıtlar `instructor/challenge-solutions.md`'de.
- **Fiyat sorusu gelirse:** "Bu derste fiyat söylemiyoruz; LAB-17-04 yöntemiyle hesaplanır" deyin. ROSA'nın ücret **modelini** (worker başına saatlik hizmet ücreti, HCP'de ek cluster ücreti, altyapı) anlatabilirsiniz.
- **ENV-09:** Ortam kılavuzu henüz yoktur; Adım 4 plan düzeyindedir. Öğrencilere bunu açıkça söyleyin.
- Ayrıntılı zaman planı: `instructor/notes.md` (S9).

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | Kâğıt |
| Kanıt | — (öğrenci teslimleri) |
| Statik kontrol | `openshift-docs` `enterprise-5.0` (`enterprise-4.22` ile aynı içerik): `private-clusters-about-aws.adoc`, `installation-custom-aws-vpc.adoc`, `installing_aws/upi/installing-aws-user-infra.adoc`, `installing-aws-three-node.adoc`, `installation-three-node-cluster-cloud-provider.adoc`, `install-sno-supported-cloud-providers-for-single-node-openshift.adoc`, `installation-gcp-dns.adoc`, `installation-gcp-service-account.adoc`, `installation-gcp-enabling-api-services.adoc`, `installation-gcp-limits.adoc`, `installation-uninstall-clouds.adoc`; ROSA: AWS kullanıcı kılavuzu |
| Doğrulanmalı | ROSA HCP ile classic arasındaki güncel farklar ve classic'in durumu; AWS'de OpenShift Virtualization için desteklenen `*.metal` ailelerinin tam listesi; `ENV-09` ortam kılavuzu (yok) |

## Kaynaklar

Erişim tarihi 2026-12-08. OpenShift belgeleri `github.com/openshift/openshift-docs` deposundan (dal `enterprise-5.0`) okundu.

- Desteklenen yöntemler (AWS: IPI default/custom/network/restricted/private/existing VPC; UPI custom/restricted): `modules/installing-preparing-supported-installation-methods-reference.adoc` (araştırma notu, 4.22 = 5.0)
- Private cluster: `installing/installing_aws/ipi/installing-aws-private.adoc`, `modules/private-clusters-about-aws.adoc`
- Mevcut VPC: `installing/installing_aws/ipi/installing-aws-vpc.adoc`, `modules/installation-custom-aws-vpc.adoc`
- UPI / CloudFormation: `installing/installing_aws/upi/installing-aws-user-infra.adoc`
- Kimlik kipleri ve `ccoctl`: `modules/cco-mode-about.adoc`, `modules/cco-ccoctl-creating-at-once.adoc`, `modules/cco-ccoctl-deleting-sts-resources.adoc`
- Compact ve SNO: `installing/installing_aws/installing-aws-three-node.adoc`, `modules/installation-three-node-cluster-cloud-provider.adoc`, `modules/install-sno-supported-cloud-providers-for-single-node-openshift.adoc`
- GCP IPI: `installing/installing_gcp/installing-gcp-default.adoc`, `modules/installation-gcp-dns.adoc`, `modules/installation-gcp-service-account.adoc`, `modules/installation-gcp-enabling-api-services.adoc`, `modules/installation-gcp-limits.adoc`
- ROSA: <https://docs.aws.amazon.com/rosa/latest/userguide/what-is-rosa.html>
- Kurs dosyaları: [`labs/files/lab-17-05/`](files/lab-17-05/), [`environments/ENV-10-aws-bare-metal/README.md`](../../../environments/ENV-10-aws-bare-metal/README.md), [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../../environments/ENV-10-aws-bare-metal/aws-ipi.md)
