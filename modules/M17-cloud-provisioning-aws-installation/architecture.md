# M17 — Bulut Altyapısı ve AWS IPI Mimarisi

Bu belge M17'nin mimari başvurusudur. AWS üzerinde installer tarafından sağlanan altyapıyla (IPI) kurulan bir OpenShift cluster'ının bulutta neye dönüştüğünü, kurulumun hangi sırayla ilerlediğini, kimlik bilgilerinin kimden kime aktığını, imhanın nasıl yapıldığını ve nerede kaynak artığı kalabileceğini diyagramlarla anlatır. Ayrıca kaynak envanterini (ücretli olanlar işaretli, fiyatsız), IPI ↔ UPI ↔ ROSA karşılaştırmasını ve kimlik bilgisi kiplerini tablo halinde verir. Ders notu (`README.md`) bu diyagramlara bölüm 6'dan bağlanır. Genel kurulum sırası (D1), yöntem × sorumluluk matrisi (T1) ve topoloji × kaynak tablosu (T2) üç kurulum modülünün ortak belgesindedir: [`docs/architecture/installation-overview.md`](../../docs/architecture/installation-overview.md).

> **Doğrulama:** Bilgiler OpenShift 4.22 ve 5.0 belgelerinin kaynak deposundan (`openshift/openshift-docs`, `enterprise-4.22` ve `enterprise-5.0` dalları), `openshift/installer` kaynak kodundan (`release-4.22`, `release-5.0`) ve `docs.aws.amazon.com` sayfalarından **2026-12-08** tarihinde doğrulandı. Belirtilmedikçe iki sürümde aynıdır (AWS modülleri iki dalda birebir aynı çıktı). **"doğrulanmalı"** yazan maddeler henüz kanıtlanmadı. Hiçbir maddede fiyat yoktur. Örnek adlar: cluster adı `ocp`, temel alan adı `aws.example.com`, bölge `eu-central-1` (ENV-10 rehberiyle ortak; hepsi yer tutucudur).

## İçindekiler

1. [Diyagram dizini](#1-diyagram-dizini)
2. [D5 — AWS IPI referans mimarisi](#2-d5--aws-ipi-referans-mimarisi)
3. [D6 — IPI kurulum akışı](#3-d6--ipi-kurulum-akışı)
4. [D7 — Kimlik bilgisi akışı](#4-d7--kimlik-bilgisi-akışı)
5. [T7 — Kimlik bilgisi kipleri karşılaştırması](#5-t7--kimlik-bilgisi-kipleri-karşılaştırması)
6. [D8 — İmha akışı ve yetim kaynak noktaları](#6-d8--imha-akışı-ve-yetim-kaynak-noktaları)
7. [T4 — Kaynak envanteri: kim oluşturur, ne ücretlenir](#7-t4--kaynak-envanteri-kim-oluşturur-ne-ücretlenir)
8. [T5 — IPI ↔ UPI (CloudFormation) ↔ ROSA](#8-t5--ipi--upi-cloudformation--rosa)
9. [T6 — IPI varyantları: varsayılan, küçük, mevcut VPC, private, STS](#9-t6--ipi-varyantları-varsayılan-küçük-mevcut-vpc-private-sts)
10. [T8 — Bulut hesabı düzeni: GCP ↔ AWS karşılıkları](#10-t8--bulut-hesabı-düzeni-gcp--aws-karşılıkları)
11. [D9 — Metal worker havuzu eki (plan düzeyi)](#11-d9--metal-worker-havuzu-eki-plan-düzeyi)
12. [4.22 ile 5.0 arasındaki farklar](#12-422-ile-50-arasındaki-farklar)
13. [Slayt tasarımı için notlar](#13-slayt-tasarımı-için-notlar)
14. [Kaynaklar](#14-kaynaklar)

---

## 1. Diyagram dizini

| Kimlik | Başlık | Bölüm | Kullanıldığı yer |
|---|---|---|---|
| D1, T1, T2 | Kurulum sırası, sorumluluk matrisi, kaynak tablosu | ortak belge | README 5.6–5.8 |
| D5 | AWS IPI referans mimarisi | 2 | README 5.6, S4, LAB-17-06, LAB-17-07 |
| D6 | IPI kurulum akışı (iş istasyonu → bootstrap → control plane → Machine API) | 3 | README 5.8, S5, LAB-17-06 |
| D7 | Kimlik bilgisi akışı | 4 | README 5.9, S6 |
| T7 | Kimlik bilgisi kipleri | 5 | README 5.9, S6, LAB-17-05 |
| D8 | İmha akışı ve yetim kaynak noktaları | 6 | README 5.12, S8, LAB-17-08 |
| T4 | Kaynak envanteri | 7 | README 5.5, 5.11, S3, LAB-17-04, LAB-17-07 |
| T5 | IPI ↔ UPI ↔ ROSA | 8 | README 5.14, S9, LAB-17-10 |
| T6 | IPI varyantları | 9 | README 5.7, 5.14, LAB-17-05, LAB-17-10 |
| T8 | GCP ↔ AWS karşılıkları | 10 | README 5.1, S1, LAB-17-01 |
| D9 | Metal worker havuzu eki | 11 | README 5.14, S9, LAB-17-10 |

## 2. D5 — AWS IPI referans mimarisi

Kursun varsayılan dosyasıyla (`labs/files/lab-17-05/install-config.aws-default.yaml`, `publish: External`) kurulan bir cluster'ın AWS'deki görünümü:

```mermaid
flowchart TB
  WS["İş istasyonu (crc-host veya başka bir Linux)<br/>openshift-install · oc · aws CLI<br/>kurulum dizini: metadata.json, auth/"]
  PZ["Route 53 PUBLIC hosted zone<br/>aws.example.com<br/>(siz oluşturursunuz, LAB-17-03)"]
  subgraph REG["AWS bölgesi (ör. eu-central-1)"]
    subgraph VPC["VPC 10.0.0.0/16 (installer oluşturur)"]
      IGW["Internet gateway"]
      S3E["S3 gateway endpoint"]
      subgraph AZA["AZ a"]
        PUBA["public subnet<br/>NAT gateway + Elastic IP"]
        PRIA["private subnet<br/>control plane 0 · worker"]
      end
      subgraph AZB["AZ b"]
        PUBB["public subnet<br/>NAT gateway + Elastic IP"]
        PRIB["private subnet<br/>control plane 1 · worker"]
      end
      subgraph AZC["AZ c"]
        PUBC["public subnet<br/>NAT gateway + Elastic IP"]
        PRIC["private subnet<br/>control plane 2 · worker"]
      end
      NLBX["Dış NLB<br/>api :6443"]
      NLBI["İç NLB<br/>api-int :6443, :22623"]
      CLB["Classic LB (router)<br/>*.apps :80, :443"]
    end
    PRZ["Route 53 PRIVATE hosted zone<br/>ocp.aws.example.com<br/>(installer oluşturur)"]
    S3["S3 bucket'ları<br/>geçici bootstrap Ignition · image registry"]
    EBS["EBS birimleri<br/>her makinenin kök diski + PVC'ler"]
  end
  WS -- "AWS API (IAM erişim anahtarı)" --> REG
  WS -- "https://api.ocp.aws.example.com:6443" --> NLBX
  PZ -- "api, *.apps" --> NLBX
  PZ -- "*.apps" --> CLB
  PRZ -- "api, api-int, *.apps" --> NLBI
  NLBX --> PRIA & PRIB & PRIC
  NLBI --> PRIA & PRIB & PRIC
  CLB --> PRIA & PRIB & PRIC
  PRIA -. "internete çıkış" .-> PUBA
  PUBA --> IGW
```

**Okuma notları:**

- **Altı AZ'li bir bölgede altı NAT gateway.** Belge: installer bölgedeki her AZ için bir public ve bir private subnet oluşturur; her private subnet bir NAT gateway, her NAT gateway ayrı bir Elastic IP ister (`installation-aws-limits.adoc`). Kursun küçük varyantı bütün makine havuzlarını tek AZ'ye koyar. Installer subnet ve NAT gateway'i yalnızca makine havuzlarının kullandığı AZ'ler için açar (control plane AZ'leri ∪ compute AZ'leri; `pkg/asset/manifests/aws/zones.go`); bu yüzden tek AZ'de tek NAT gateway ve tek Elastic IP oluşur. Bu bilgi kaynak koddan alınmıştır; ilk gerçek kurulumda LAB-17-07'de gözlemle teyit edilecek.
- **Üç yük dengeleyici.** API için iç ve dış Network Load Balancer, router için bir Classic Load Balancer. `platform.aws.lbType` verilmezse router için `Classic` kullanılır; dual-stack'te varsayılan `NLB`'dir (`installation-configuration-parameters.adoc`). `LoadBalancer` tipli her yeni `Service` bir yük dengeleyici daha açar.
- **İki hosted zone.** Public zone'u siz oluşturur ve yetkili hale getirirsiniz (delegasyon). Installer ayrıca `ocp.aws.example.com` adlı **private** bir zone oluşturur. Private cluster'da (`publish: Internal`) public zone gerekmez.
- **Makineler private subnet'lerde.** İnternete NAT üzerinden çıkarlar (image çekme, Red Hat servisleri). Dış NLB'nin ve router CLB'sinin hangi subnet'lere yerleştiği subnet rollerine bağlıdır (`ControlPlaneExternalLB`, `IngressControllerLB`; mevcut VPC'de rolleri siz verebilirsiniz). İstisna geçici bootstrap makinesidir: `publish: External` olduğunda public IP ile `<infraID>-subnet-public-<zone>` subnet'ine yerleşir, control plane ile aynı instance tipini kullanır ve adı `<infraID>-bootstrap-0` olur (installer kaynağı `pkg/asset/machines/clusterapi.go`, `pkg/asset/machines/aws/awsmachines.go`).
- **Etiketler.** Installer oluşturduğu kaynakları `kubernetes.io/cluster/<infraID>: owned` (ve Cluster API etiketi) ile işaretler; kursun dosyaları ayrıca `course`, `owner`, `expires` etiketlerini (`platform.aws.userTags`, en çok 25 kullanıcı etiketi) ekler. `propagateUserTags: true`, cluster içindeki Operator'ların sonradan oluşturduğu kaynakların (EBS birimi, yük dengeleyici) da bu etiketleri taşımasını sağlar.

## 3. D6 — IPI kurulum akışı

M16'daki genel kurulum sırasının (ortak belge D1) AWS'deki karşılığı. 4.22 ve 5.0 kurulum programı AWS altyapısını **Cluster API AWS sağlayıcısıyla** oluşturur: program çalışırken iş istasyonunda geçici, yerel bir control plane (`kube-apiserver` + `etcd`) başlatır, altyapıyı bu yerel ortamdaki Cluster API denetleyicilerine oluşturtur; logları kurulum dizinindeki `.clusterapi_output/` altına yazar (`openshift/installer`, `pkg/clusterapi/localcontrolplane.go`, `pkg/clusterapi/system.go`; iki dalda da `pkg/infrastructure/aws/clusterapi` var, AWS için Terraform dizini yok).

```mermaid
sequenceDiagram
  autonumber
  participant WS as İş istasyonu<br/>openshift-install
  participant LCP as Yerel Cluster API<br/>(iş istasyonunda, geçici)
  participant AWS as AWS API'leri<br/>(EC2, ELB, Route 53, S3, IAM)
  participant BS as Bootstrap<br/>(EC2, geçici)
  participant CP as Control plane ×3<br/>(EC2)
  participant MAPI as Cluster içi<br/>Machine API + Operator'lar
  WS->>WS: install-config.yaml → manifests → Ignition<br/>(AWS'ye salt okunur doğrulama sorguları)
  WS->>AWS: Route 53 public zone ve izin kontrolü
  WS->>LCP: yerel control plane'i başlat
  LCP->>AWS: VPC, subnet, IGW, NAT+EIP, SG, NLB'ler, private zone,<br/>IAM rol/profil, S3 (bootstrap Ignition)
  LCP->>AWS: bootstrap + 3 control plane instance'ı aç
  BS->>BS: geçici etcd + geçici control plane
  CP->>BS: Ignition (api-int:22623)
  BS->>CP: kalıcı control plane'e devir
  WS->>WS: wait-for bootstrap-complete
  WS->>AWS: bootstrap instance'ını ve S3 Ignition nesnesini sil
  MAPI->>AWS: MachineSet'lerden worker instance'larını aç
  MAPI->>AWS: router Service'i için Classic LB,<br/>*.apps kayıtları, image registry bucket'ı
  WS->>WS: wait-for install-complete → auth/kubeconfig, kubeadmin
```

| Adım | Kim yapar | Gözlem yeri (LAB-17-06) |
|---|---|---|
| 1 | Kurulum programı | `.openshift_install.log` |
| 2 | Kurulum programı (Route 53 doğrulaması `create cluster` sırasında yapılır; `create manifests` yapmaz) | Hata iletisi, log |
| 3–5 | Yerel Cluster API denetleyicileri | `.clusterapi_output/` logları; `aws ec2 describe-instances` |
| 6–9 | Bootstrap ve control plane | `openshift-install wait-for bootstrap-complete`; gerekirse `gather bootstrap` |
| 10–11 | Kurulum programı | Logda bootstrap kaynaklarının silinmesi |
| 12 | Cluster içindeki Machine API | `oc get machinesets,machines -n openshift-machine-api` |
| 13 | Ingress Operator, cloud controller manager, image registry Operator | `oc get svc -n openshift-ingress`, AWS ELB konsolu |
| 14 | Kurulum programı | `INFO Install complete!` |

> **Not:** 13. adımdaki kaynakların (router yük dengeleyicisi, `*.apps` kayıtları, registry bucket'ı) installer tarafından değil, **cluster içindeki bileşenler** tarafından oluşturulması, "bu kaynağı kim oluşturdu" sorusunun (README H5, LAB-17-07) cevabıdır. Ayrıntılı bileşen eşlemesi T4'tedir; bazı satırlar **doğrulanmalı** diye işaretlidir.

**Kurulum süresi:** Belgedeki örnek çıktı `Time elapsed: 36m22s` gösterir (`installation-launching-installer.adoc`). Bu bir örnektir, ölçüm değildir; kursun gerçek süresi **doğrulanmalı**.

## 4. D7 — Kimlik bilgisi akışı

Varsayılan kipte (`credentialsMode` boş) iki ayrı kimlik vardır: **kurulum kimliği** (sizin IAM kullanıcınız) ve **bileşen kimlikleri** (cluster'ın içindeki Operator'ların kullandıkları).

```mermaid
flowchart LR
  subgraph YOU["Siz"]
    U["IAM kullanıcısı ocp-installer<br/>AdministratorAccess<br/>uzun ömürlü erişim anahtarı"]
    PROF["~/.aws/credentials<br/>(AWS_PROFILE)"]
  end
  INST["openshift-install"]
  subgraph CL["Cluster"]
    ROOT["Secret kube-system/aws-creds<br/>(yönetici kimliği)"]
    CCO["Cloud Credential Operator"]
    CR["CredentialsRequest nesneleri<br/>(her bileşen kendi izin listesini ister)"]
    SEC["Bileşen Secret'ları<br/>ör. machine-api, ingress,<br/>image-registry, ebs-csi"]
  end
  IAMU["AWS'de bileşen başına<br/>dar yetkili IAM kullanıcıları"]
  U --> PROF --> INST
  INST -- "altyapıyı oluşturur" --> AWSX["AWS kaynakları"]
  INST -- "yönetici kimliğini koyar" --> ROOT
  ROOT --> CCO
  CR --> CCO
  CCO -- "mint: yeni kimlik üretir" --> IAMU
  IAMU --> SEC
  CCO -. "passthrough: yönetici kimliğini aynen kopyalar" .-> SEC
```

- **Mint (varsayılan tercih):** CCO, `kube-system` içindeki yönetici kimliğiyle her `CredentialsRequest` için yalnızca gereken izinleri taşıyan **yeni IAM kullanıcıları** üretir. Uzlaştırma süreklidir; bir güncelleme yeni izin isterse CCO onu da üretir (`mint-mode-credentials-management.adoc`). Yönetici kimliği kurulumdan sonra cluster'dan kaldırılabilir; o zaman bu sürekli uzlaştırmayı siz üstlenirsiniz.
- **Passthrough:** Yönetici kimliği bileşenlere aynen verilir; ayrı IAM kullanıcısı yoktur.
- **Varsayılan davranış:** `credentialsMode` boşsa CCO kimliğin mint için yeterli olup olmadığına bakar; değilse passthrough'u dener. AWS'de kimlik yetersizse kurulum erken durur ve eksik izinleri söyler (`cco-about-default-behaviors.adoc`).
- **Manual + STS** akışı farklıdır: yönetici kimliği cluster'a hiç girmez; `ccoctl` sizin hesabınızda bir OIDC kimlik sağlayıcısı, bir S3 bucket'ı ve bileşen başına IAM rolleri oluşturur; bileşenler kısa ömürlü token'larla bu rolleri üstlenir. Akış T7'de ve `install-config.aws-sts.yaml` dosyasının başındaki açıklamada.

> **Uyarı — MFA'lı geçici oturum kullanılamaz:** Belge, kurulumda MFA cihazıyla üretilmiş geçici oturum token'ının kullanılamayacağını, cluster'ın kurduğunuz kimliği yaşamı boyunca AWS kaynağı oluşturmak için kullanmaya devam ettiğini ve bu yüzden **anahtar tabanlı, uzun ömürlü** kimlik gerektiğini söyler (`installation-aws-iam-user.adoc`). Bu, AWS'nin "mümkünse geçici kimlik" önerisiyle çelişir; riski azaltma yolu README 5.3 ve LAB-17-02'dedir.

## 5. T7 — Kimlik bilgisi kipleri karşılaştırması

AWS dört kipin dördünü de destekler (`cco-mode-about.adoc`).

| | Mint | Passthrough | Manual (uzun ömürlü) | Manual + STS (kısa ömürlü) |
|---|---|---|---|---|
| `install-config.yaml` | `credentialsMode` boş veya `Mint` | `Passthrough` | `Manual` | `Manual` + `ccoctl` çıktısı manifest'lere eklenir |
| Cluster'da yönetici kimliği | Var (`kube-system/aws-creds`); sonradan kaldırılabilir | Var; bileşenlere de kopyalanır | Yok | Yok |
| Bileşen kimliklerini kim oluşturur | CCO (otomatik) | Kimse (aynı kimlik) | Siz | `ccoctl` (sizin çalıştırdığınız araç) |
| Bileşen başına en az yetki | Evet | Hayır | Sizin titizliğinize bağlı | Evet |
| Uzun ömürlü anahtar cluster'da | Evet (bileşen başına) | Evet (yönetici anahtarı) | Evet | **Hayır** |
| Güncellemede yeni izin | CCO halleder | Kimliğiniz yetiyorsa sorun yok | Siz eklersiniz | `ccoctl` ile siz eklersiniz |
| Ek AWS kaynağı | Bileşen başına IAM kullanıcıları | — | Sizin oluşturduklarınız | OIDC sağlayıcı, S3 bucket (gerekirse CloudFront), IAM rolleri |
| İmhada | `destroy cluster` siler (IAM kullanıcılarının adlandırması ve etiketi **doğrulanmalı**) | — | Siz silersiniz | `destroy cluster` **silmez**; ayrıca `ccoctl aws delete` |
| Kursta | Ana yol (`aws-default`, `aws-small`) | Kullanılmaz | Kullanılmaz | İsteğe bağlı (`aws-sts`), LAB-17-10'da karşılaştırma |

> **Not:** Hesabınızda servis kontrol ilkeleri (Service Control Policies, SCP) etkinse belge `credentialsMode` alanını açıkça `Mint`, `Passthrough` veya `Manual` yapmanızı ister (`installation-configuration-parameters.adoc`). Kursun tek hesaplı düzeninde SCP yoktur.

## 6. D8 — İmha akışı ve yetim kaynak noktaları

```mermaid
flowchart TB
  A["Kanıtı al<br/>(temizlenmiş çıktılar)"] --> B["metadata.json'ı<br/>ayrı dizine kopyala"]
  B --> C["openshift-install destroy cluster --dir<br/>(aynı sürüm program, aynı dizin)"]
  C --> D{"Uninstallation complete?"}
  D -- "hata" --> C
  D -- "evet" --> E["aws-orphan-scan.sh<br/>(etiket + ad + Route 53)"]
  E --> F{"LEFT satırı var mı?"}
  F -- "evet" --> G["Her bulguyu describe/konsolla doğrula<br/>sahibinden emin ol, elle sil"]
  G --> E
  F -- "hayır" --> H["STS ise: ccoctl aws delete"]
  H --> I["Bölgede sayım: instance, EBS, EIP,<br/>NAT, ELB, bucket, private zone = 0"]
  I --> J["Erişim anahtarını Inactive yap"]
  J --> K["Ertesi gün: fatura / Cost Explorer"]
```

Belge, imha için **aynı kurulum programının ve kurulumda oluşan dosyaların** gerektiğini ve imhadan sonra bulut sağlayıcıda kalan kaynakların kontrol edilmesini söyler (`installation-launching-installer.adoc`, `installation-uninstall-clouds.adoc`). Başarılı bir `destroy cluster`, kurulum dizinindeki küme varlıklarını (`metadata.json` dahil), durum dosyasını ve `.clusterapi_output/` dizinini siler (`cmd/openshift-install/destroy.go`); yetim taraması `metadata.json`'a ihtiyaç duyduğu için kopyası önceden alınır.

**Yetim kaynak noktaları** (installer'ın silmediği veya silemeyebileceği şeyler):

| Nokta | Neden kalır | Nasıl yakalanır |
|---|---|---|
| Kursun public hosted zone'u | Installer oluşturmadı; sizin kaynağınız | Bilinçli karar: tut / sil (ENV-10 Faz I.5) |
| Public zone'da eski `api`/`*.apps` kayıtları | İmha yarıda kaldıysa | `aws-orphan-scan.sh --base-domain`, `aws-preflight.sh --cluster-name` |
| STS kaynakları (OIDC sağlayıcı, bucket, roller, CloudFront) | `ccoctl` oluşturdu; installer bilmez | `ccoctl aws delete`; orphan scan IAM bölümü |
| Cluster dışından eklenen bağımlılıklar | Örneğin elle bir security group'u cluster VPC'sine bağlamak | Orphan scan; `destroy` hatası |
| Etiketsiz elle oluşturulan kaynaklar | Etiket yoksa installer tanımaz | `--user-tag owner=…` ancak etiketliyse; konsol |
| Mevcut VPC varyantında VPC, subnet, NAT | Sizin kaynağınız; installer yalnızca `shared` etiketi ekler | Kendi temizlik planınız |
| Kurulum dizinini kaybetmek | `destroy` neyi sileceğini bilemez | `aws-orphan-scan.sh --infra-id … --region …`; konsoldan elle |
| Faturanın gecikmesi | Ücretler saatler sonra yansır | Ertesi gün Billing / Cost Explorer |

> **Uyarı:** Elle silme yıkıcıdır ve geri alınamaz. `aws-orphan-scan.sh` yalnızca **listeler**; silme kararını ve işlemini siz verirsiniz. Ayrıntılı prosedür LAB-17-08 ve ENV-10 Faz I'dadır.

## 7. T4 — Kaynak envanteri: kim oluşturur, ne ücretlenir

"Ücretli" sütunu yalnızca kaynağın **ücret doğurup doğurmadığını** söyler; tutar yazılmaz. Birim fiyatlar için AWS'nin resmî sayfalarına ve AWS Pricing Calculator'a (<https://calculator.aws/>) bakın. Adetler varsayılan dosya (3 AZ'li bir bölge) içindir.

| Kaynak | Adet (varsayılan) | Kim oluşturur | Ücretli | Not / kaynak |
|---|---|---|---|---|
| Route 53 public hosted zone | 1 | **Siz** (LAB-17-03) | Evet — zone var olduğu sürece aylık | Kurulumdan bağımsız; cluster silinince kalır. AWS fiyat sayfasına göre oluşturulduktan sonraki 12 saat içinde silinen zone ücretlendirilmez (2026-12-08) |
| VPC, subnet'ler, route table'lar, internet gateway | 1 VPC, AZ başına 2 subnet | Installer | VPC'nin kendisi için fiyat sayfasına bakın | Kota: bölge başına 5 VPC |
| NAT gateway | AZ başına 1 | Installer | **Evet** — var olduğu her saat + işlenen veri | AWS VPC kullanıcı kılavuzu, NAT gateway fiyatlandırması |
| Elastic IP / public IPv4 | NAT başına 1 + public IPv4 kullanan diğerleri | Installer | **Evet** — AWS bütün public IPv4 adreslerini ücretlendirir, boştaki EIP dahil | Kota: **bölge başına 5** (AWS EC2 belgesi); OpenShift belgesi "per account" diyor, AWS'nin kendi sayfası bölge başına der |
| S3 gateway endpoint | 1 | Installer | Fiyat sayfasına bakın | Kota: hesap başına 20 (OpenShift tablosu) |
| Security group | 10 | Installer | Hayır (kota tüketir) | `installation-aws-limits.adoc` |
| ENI (ağ arabirimi) | ≥ 21 + AZ başına 1 | Installer, sonra cluster | Ayrıca ücretlenmez (doğrulanmalı) | Bölge başına 350 |
| İç + dış NLB (API) | 2 | Installer | **Evet** — saat + kullanım | Bölge başına 20 yük dengeleyici (OpenShift tablosu) |
| Classic LB (router, `*.apps`) | 1 | Cloud controller manager, Ingress Operator'ın `LoadBalancer` Service'i için | **Evet** | `lbType` varsayılanı `Classic` |
| Route 53 private hosted zone + kayıtlar | 1 | Installer (`api`, `api-int`); Ingress Operator (`*.apps`) | **Evet** — aylık + sorgu | Public zone'a da `api` ve `*.apps` yazılır |
| EC2: bootstrap | 1 (geçici) | Installer | **Evet** — çalıştığı süre | Control plane tipinde; kurulumda silinir |
| EC2: control plane | 3 | Installer | **Evet** | Kurs `m6i.xlarge` yazar (4 vCPU / 16 GiB, belgelenen asgari) |
| EC2: worker | 3 (küçük varyant 2) | Cluster içindeki Machine API | **Evet** | Kurs `m6i.xlarge` / küçükte `m6i.large` |
| EBS kök diskleri | Makine başına 1 | Installer / Machine API | **Evet** — var olduğu sürece, instance dursa bile | Varsayılan 120 GiB `gp3` (installer kaynağı, `pkg/types/aws/defaults/machinepool.go`; ENV-10) |
| EBS: PVC'ler | Kullanıma göre | AWS EBS CSI sürücüsü | **Evet** | `destroy` etiketle siler; etiketsiz kalırsa yetim olur |
| S3: bootstrap Ignition bucket'ı | 1 (geçici) | Installer | Evet (küçük) | Kurulumda silinir; `bestEffortDeleteIgnition` silme hatalarını yok saydırır |
| S3: image registry bucket'ı | 1 | Cluster Image Registry Operator | Evet | — |
| IAM rolleri ve instance profilleri | Bootstrap, control plane, compute için | Installer | Hayır | Ad örüntüsü **doğrulanmalı** |
| Bileşen IAM kullanıcıları (mint) | Bileşen başına | CCO | Hayır | Ad örüntüsü ve imha davranışı **doğrulanmalı** |
| STS: OIDC sağlayıcı, bucket, roller, (CloudFront) | — | `ccoctl` (yalnızca `aws-sts`) | Bucket ve CloudFront evet | `ccoctl aws delete` ile silinir |
| Veri aktarımı | Kullanıma göre | — | **Evet** | İnternete çıkış, AZ'ler arası, NAT işleme |
| İş istasyonu (crc-host) | 1 | Siz (ENV-01) | **Evet** — ayrı Google Cloud faturası | ENV-01 rehberi |

**Kota ihtiyacı (kursun iki ana dosyası için):**

| Kaynak | `aws-default` (3 AZ) | `aws-small` (1 AZ) |
|---|---|---|
| Standart vCPU (bootstrap dahil, kurulum anında) | 4 + 3 × 4 + 3 × 4 = **28** | 4 + 3 × 4 + 2 × 2 = **20** |
| Installer'ın kota kontrolünün saydığı vCPU (bootstrap hariç) | 3 × 4 + 3 × 4 = **24** | 3 × 4 + 2 × 2 = **16** |
| Elastic IP | 3 | 1 (kaynak koddan; gözlemle teyit edilecek) |
| VPC / NAT gateway / internet gateway | 1 / 3 / 1 | 1 / 1 (kaynak koddan; gözlemle teyit edilecek) / 1 |
| Yük dengeleyici | 3 | 3 |

Installer'ın kota kontrolü (`pkg/asset/quota/aws/aws.go`) yalnızca control plane ve compute havuzlarını sayar; bootstrap'ı saymaz. Bu yüzden boş kota 24 ile 27 vCPU arasındaysa kontrol geçer, ama bootstrap açılırken kurulum yine takılabilir. Kurs planlamada gerçek tepe değeri (28 / 20) kullanır.

## 8. T5 — IPI ↔ UPI (CloudFormation) ↔ ROSA

| Ölçüt | IPI (`openshift-install create cluster`) | UPI (CloudFormation şablonları) | ROSA |
|---|---|---|---|
| Altyapıyı kim oluşturur | Kurulum programı | Siz: VPC, DNS, security group, bootstrap, control plane, worker için ayrı CloudFormation yığınları | AWS + Red Hat hizmeti |
| Kurulum aracı | `openshift-install` | `openshift-install` (yalnızca manifest/Ignition) + `aws cloudformation` | `rosa` CLI, Hybrid Cloud Console; `openshift-install` kullanılmaz |
| Elle adımlar | Neredeyse yok | Çok: `infraID` çıkarma, RHCOS AMI seçme, bootstrap'ı silme, CSR onayı, Ingress DNS kayıtları, registry depolama | Hizmetin istediği hesap hazırlığı |
| Kim işletir (yükseltme, arıza) | Siz | Siz | Red Hat SRE; belgelenmiş SLA %99,95 |
| Faturalama | AWS altyapısı + ayrıca Red Hat aboneliği | Aynı | AWS faturasında: worker başına (4 vCPU) saatlik hizmet ücreti, HCP'de ayrıca cluster ücreti, artı altyapı |
| Özelleştirme | `install-config.yaml` alanları kadar | En yüksek | Hizmetin sunduğu kadar |
| İmha | `destroy cluster` | Yığınları sırayla siz silersiniz | Hizmet komutuyla |
| Machine API ile otomatik worker | Evet | Worker yığınla veya sonradan `MachineSet` ile | Evet (hizmet yönetir) |
| Kurs kullanımı | Ana yol (LAB-17-05/06) | LAB-17-10 karşılaştırma (plan düzeyi) | LAB-17-10 karşılaştırma |
| Kaynak | `installing/installing_aws/ipi/` | `installing/installing_aws/upi/installing-aws-user-infra.adoc` | <https://docs.aws.amazon.com/rosa/latest/userguide/what-is-rosa.html> |

UPI akışındaki adımların sırası (belge bölüm başlıklarından): kurulum dosyalarını üretme → `infraID`'yi çıkarma → VPC yığını → DNS ve yük dengeleyici yığını → security group ve rol yığını → RHCOS AMI → bootstrap yığını → control plane yığını → worker yığınları → bootstrap'ın bitmesini bekleme → `oc` ile giriş → CSR onayı → Operator yapılandırması (registry depolama) → bootstrap kaynaklarını silme → Ingress DNS kayıtları → kurulumun bitmesi. M18'deki bare metal UPI referans turu (LAB-18-14) aynı mantığı veri merkezinde gösterir.

## 9. T6 — IPI varyantları: varsayılan, küçük, mevcut VPC, private, STS

Dosyalar: [`labs/files/lab-17-05/`](labs/files/lab-17-05/) (bu dosyalar `labs/files/` altında ayrı tutulur; ders metni onları okur, değiştirmez).

| Dosya | Fark | VPC'yi kim oluşturur | Public zone | Kurs kullanımı |
|---|---|---|---|---|
| `install-config.aws-default.yaml` | 3 + 3, `m6i.xlarge`, bölgedeki tüm AZ'ler, `publish: External` | Installer | Gerekir | LAB-17-05/06 ana yol |
| `install-config.aws-small.yaml` | 3 + 2, worker `m6i.large`, **tek AZ** | Installer | Gerekir | Dar bütçe; AZ yedekliliği yok |
| `install-config.aws-sts.yaml` | `credentialsMode: Manual` + `ccoctl` | Installer | Gerekir | İsteğe bağlı |
| `install-config.aws-existing-vpc.yaml` | `platform.aws.vpc.subnets` | **Siz** | Gerekir | LAB-17-10 (yalnızca okuma) |
| `install-config.aws-private.yaml` | `publish: Internal`, yalnızca private subnet'ler | **Siz** (belge: private cluster mevcut private VPC ve subnet ister) | **Gerekmez**; installer `baseDomain` ile private zone oluşturur | LAB-17-10 (yalnızca okuma) |

Private cluster için belgedeki koşullar (`private-clusters-about-aws.adoc`): mevcut private VPC ve subnet'ler; kurulum programının cluster'ın DNS kayıtlarını çözebilmesi (VPC'ye erişen bir bastion, VPN veya Direct Connect); cluster'ın AWS API'lerine erişmek için yine internete ihtiyaç duyması; public subnet, public yük dengeleyici ve public zone oluşturulmaması.

## 10. T8 — Bulut hesabı düzeni: GCP ↔ AWS karşılıkları

Kursun Google Cloud düzeni (ENV-01 (GCP VM) rehberi; ENV-06 taban katmanının bugünkü uygulaması) LAB-17-01'de salt okunur incelenir. Aynı kavramların AWS adları:

| Kavram | Google Cloud (kursun düzeni) | AWS | Dikkat edilecek fark |
|---|---|---|---|
| Faturalandırma ve izolasyon sınırı | Proje + faturalandırma hesabı | Hesap (account); çok hesapta AWS Organizations | GCP'de bir faturalandırma hesabına çok proje bağlanır; AWS'de her hesap kendi faturası (Organizations ile birleştirilir) |
| Her şeye yetkili ilk kimlik | Proje sahibi (Owner) Google hesabı | Kök kullanıcı (root user) | AWS kök kullanıcısı günlük işte kullanılmaz; MFA + anahtarsız |
| İnsan kimliği | Google hesabı + IAM rolleri | IAM kullanıcısı / IAM Identity Center | — |
| Makine/hizmet kimliği | Hizmet hesabı (service account) | IAM rolü + instance profile | Kursun crc-host VM'i `--no-service-account` ile **kimliksiz** açılır |
| Yetki tanımı | Rol (önceden tanımlı / özel) bağlaması | İlke (policy) eklemesi | AWS ilkeleri JSON; `AdministratorAccess` yönetilen bir ilkedir |
| Sanal ağ | VPC ağı (**küresel**), subnet'ler bölgesel | VPC (**bölgesel**), subnet'ler **tek AZ'ye** bağlı | Bu yüzden AWS IPI her AZ için ayrı subnet açar |
| Güvenlik duvarı | VPC düzeyinde güvenlik duvarı kuralları, ağ etiketiyle (`--target-tags`) hedeflenir | Security group (arabirime bağlı, durumlu) + ağ ACL'si (subnet düzeyinde, durumsuz) | Kurs GCP'de yalnızca IAP aralığına 22'yi açar |
| Özel ağdan internete çıkış | Cloud NAT (kursta kullanılmaz; VM'in geçici dış IP'si var) | NAT gateway (AZ başına, EIP'li) | AWS IPI'da makineler private subnet'te; NAT zorunlu ve ücretli |
| Public IP | Geçici (ephemeral) / statik dış IP | Otomatik public IPv4 / Elastic IP | İkisinde de public IPv4 ücretlenir; ayrıntı fiyat sayfaları |
| Sanal makine | Compute Engine | EC2 | — |
| Blok disk | Persistent Disk (`pd-balanced`) | EBS (`gp3`) | Makine dursa da ücretlenir |
| Yük dengeleyici | Cloud Load Balancing | Elastic Load Balancing (NLB, CLB, ALB) | — |
| Nesne depolama | Cloud Storage | S3 | — |
| DNS | Cloud DNS | Route 53 | AWS IPI public hosted zone **zorunlu** |
| Kotalar | IAM & Admin → Quotas; `gcloud compute regions describe` | Service Quotas; `aws service-quotas` | AWS'de EIP kotası bölge başına 5 |
| Bütçe uyarısı | Billing → Budgets & alerts | AWS Budgets | İkisi de yalnızca **uyarır**, durdurmaz |
| Etiketleme | Label (`--labels`) ve ağ etiketi (network tag) | Tag | Kursun GCP VM'inde label yok (LAB-17-01 bulgusu); AWS dosyalarında `userTags` var |
| Port açmadan yönetim erişimi | IAP TCP iletimi (`--tunnel-through-iap`) | AWS Systems Manager Session Manager (kursta kullanılmaz; doğrulanmalı) | — |
| Kendiliğinden durdurma | `--max-run-duration` + örnek zamanlaması (instance schedule) | Doğrudan karşılığı kursta kullanılmaz; cluster zaten durdurulmaz, imha edilir | OpenShift cluster'ı bir VM gibi durdurulamaz (README 5.12) |

## 11. D9 — Metal worker havuzu eki (plan düzeyi)

ENV-10'un özgün profili: çalışan bir AWS IPI cluster'ına OpenShift Virtualization için `*.metal` instance'lardan oluşan ayrı bir worker `MachineSet`'i eklemek. **Kursta uygulanmaz** (XL maliyet sınıfı, bütçe 0). Ayrıntı ve desteklenen aileler: [`environments/ENV-10-aws-bare-metal/README.md`](../../environments/ENV-10-aws-bare-metal/README.md).

```mermaid
flowchart LR
  subgraph VPC["ENV-10 (AWS IPI) VPC"]
    CP["Control plane ×3<br/>m6i.xlarge"]
    W["Standart worker MachineSet<br/>m6i.xlarge / m6i.large"]
    M["Metal worker MachineSet<br/>*.metal (plan)"]
  end
  MAPI["Machine API"] --> W
  MAPI --> M
  VMS["OpenShift Virtualization<br/>VM iş yükleri"] -. "yalnızca" .-> M
```

- Red Hat, AWS'de OpenShift Virtualization için yalnızca bare metal (`*.metal`) worker'ları belgeler (`virt-aws-bm.adoc`); kurs bu yüzden VM'leri yalnızca metal havuzunda planlar (ayrıntı ENV-10 README).
- AWS, Şubat 2026'dan beri bazı sanal instance ailelerinde (ör. M7i/M8i, C7i/C8i, R7i/R8i) iç içe sanallaştırma (nested virtualization) sunar (<https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/amazon-ec2-nested-virtualization.html>). Bu, OpenShift Virtualization için **belgelenmiş bir yol değildir**; kursta **desteklenmiyor / deneysel** olarak ele alınır. Red Hat'in bu kombinasyon için açık destek ifadesi **doğrulanmalı**.
- Havuz ayrı bir `MachineSet` olduğu için `replicas: 0` ile kapatılabilir; ancak ölçeklendirme ve imha disiplini aynıdır.

## 12. 4.22 ile 5.0 arasındaki farklar

| Konu | 4.22 | 5.0 | Kaynak |
|---|---|---|---|
| AWS hesap gereksinimleri, kota tablosu, izin listesi, Route 53, IAM kullanıcısı, CCO kipleri, bölge listesi | Aynı | Aynı | İlgili modüller iki dalda birebir aynı (diff, 2026-12-08) |
| Altyapı motoru | Cluster API (AWS) | Cluster API (AWS) | `openshift/installer` iki dal |
| Varsayılan instance tipi (HA) | `m6i.xlarge` (yoksa `m5.xlarge`) — installer kaynağı | Aynı | `pkg/types/aws/defaults/platform.go`; belge tablosu worker için `m6i.large` der (çelişki; kurs `type` alanını açıkça yazar) |
| Etkileşimli `create install-config` | — | İş istasyonundan `ec2.us-east-1.amazonaws.com:443` çıkışı gerekir (bölge listesini almak için) | 5.0 sürüm notları |
| AWS'de kullanıcı tarafından sağlanan DNS | Teknoloji önizlemesi (4.21'de geldi) | GA | 5.0 sürüm notları |
| AWS'de dual-stack | Teknoloji önizlemesi | GA olarak duyurulur; aynı belgenin başka bir maddesi hâlâ "Technology Preview" der (belge içi çelişki, **doğrulanmalı**) | 5.0 sürüm notları |
| Varsayılan node OS | RHCOS 9.8 (`rhel-9`) | RHCOS 10.2 (`rhel-10`) | M16, ortak belge |

## 13. Slayt tasarımı için notlar

- **D5** slaytta üç sütunlu (AZ a/b/c) bir yerleşim olarak çizilir; NAT + EIP çiftleri ve üç yük dengeleyici renkle "ücretli" diye vurgulanır. Altına "Altı AZ = altı NAT" notu.
- **D6** iki şeritli zaman çizelgesi: üstte "iş istasyonunda olanlar" (yerel Cluster API), altta "AWS'de olanlar"; bootstrap'ın doğup silindiği an işaretli. Bekleme bölümü (S5–S6) bu slaytla açılır.
- **D7** iki kutu: "kurulum kimliği" ve "bileşen kimlikleri"; mint ve STS yan yana küçük resim.
- **D8** döngü olarak çizilir: `destroy` → tarama → elle temizlik → tarama; son kutu "ertesi gün fatura".
- **T4** slaytında fiyat sütunu **yoktur**; yerine "ücretli mi? / durdurunca durur mu?" iki ikon sütunu.
- Her AWS slaytının alt köşesinde "ücretli adım" rozeti (README 9, Maliyet).

## 14. Kaynaklar

Hepsi **2026-12-08** tarihinde okundu. OpenShift belgeleri: `https://github.com/openshift/openshift-docs/blob/<dal>/<yol>`, `<dal>` = `enterprise-4.22` veya `enterprise-5.0` (belirtilmedikçe iki dalda aynı). docs.redhat.com'daki karşılıkları "Installing on AWS", "Authentication and authorization" ve "Release notes" kitaplarıdır; otomatik erişime kapalı olduğu için kaynak dosyalar okundu.

- Hesap kotaları, varsayılan topoloji ve instance tipleri, EIP/NAT/LB/S3/SG/ENI: `modules/installation-aws-limits.adoc`
- Route 53: `modules/installation-aws-route53.adoc`
- IAM kullanıcısı ve izin listesi (`tag:GetResources` için `us-east-1` notu dahil): `modules/installation-aws-iam-user.adoc`, `modules/installation-aws-permissions.adoc`, `modules/installation-aws-iam-policies-about.adoc`, `modules/installation-aws-access-analyzer.adoc`
- CCO kipleri ve varsayılan davranış: `modules/cco-mode-about.adoc`, `modules/cco-about-default-behaviors.adoc`, `modules/mint-mode-credentials-management.adoc`, `modules/admin-credentials-root-secret-formats.adoc`, `modules/cco-ccoctl-creating-at-once.adoc`
- `install-config.yaml` AWS parametreleri (`lbType`, `publish`, `userTags`, `propagateUserTags`, `credentialsMode`, subnet rolleri, `ipFamily`): `modules/installation-configuration-parameters.adoc`
- Private cluster: `modules/private-clusters-about-aws.adoc`, `installing/installing_aws/ipi/installing-aws-private.adoc`
- Compact ve SNO: `modules/installation-three-node-cluster-cloud-provider.adoc`, `modules/install-sno-supported-cloud-providers-for-single-node-openshift.adoc`
- Kurulum ve imha: `modules/installation-launching-installer.adoc`, `modules/installation-uninstall-clouds.adoc`
- UPI (CloudFormation): `installing/installing_aws/upi/installing-aws-user-infra.adoc`
- Sürüm notları: `modules/rn-ocp-release-notes-new-features.adoc` (`enterprise-5.0`)
- Kurulum programı: <https://github.com/openshift/installer> — `pkg/infrastructure/platform/platform.go`, `pkg/infrastructure/aws/clusterapi/`, `pkg/clusterapi/localcontrolplane.go`, `pkg/clusterapi/system.go`, `cmd/openshift-install/destroy.go`, `pkg/asset/installconfig/installconfig.go`, `pkg/asset/installconfig/aws/validation.go`, `pkg/asset/installconfig/platformprovisioncheck.go`, `pkg/types/aws/defaults/platform.go`, `pkg/asset/machines/master.go`, `pkg/asset/machines/worker.go` (`release-4.22`, `release-5.0`)
- AWS: Elastic IP kotası ve public IPv4 ücretlendirmesi <https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/elastic-ip-addresses-eip.html>; NAT gateway fiyatlandırma ilkesi <https://docs.aws.amazon.com/vpc/latest/userguide/nat-gateway-pricing.html>; Route 53 fiyat sayfası (12 saat kuralı) <https://aws.amazon.com/route53/pricing/>; ROSA <https://docs.aws.amazon.com/rosa/latest/userguide/what-is-rosa.html>; paylaşılan sorumluluk modeli <https://aws.amazon.com/compliance/shared-responsibility-model/>
- Google Cloud: paylaşılan sorumluluk ve paylaşılan kader <https://cloud.google.com/architecture/framework/security/shared-responsibility-shared-fate>
- Kurs ortamları: [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../environments/ENV-10-aws-bare-metal/aws-ipi.md), [`environments/ENV-10-aws-bare-metal/README.md`](../../environments/ENV-10-aws-bare-metal/README.md), [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md)
