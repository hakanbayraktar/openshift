# OpenShift'i AWS Üzerine IPI ile Kurma — `ENV-10 (AWS IPI)`

Bu rehber, kursun sahibinin (ve ileride kendi AWS hesabıyla çalışacak katılımcının) OpenShift Container Platform'u Amazon Web Services (AWS) üzerine **kurulum programının sağladığı altyapı (installer-provisioned infrastructure, IPI)** yöntemiyle kurmasını, kullanmasını ve faturalandırılan hiçbir şey bırakmadan imha etmesini adım adım anlatır. Rehber bir bütçe ve onay kapısıyla başlar; onay alınmadan hiçbir ücretli adım atılmaz.

| | |
|---|---|
| **Ortam** | `ENV-10 (AWS IPI)` — ENV-10 profilinin taban varyantı: standart EC2 instance'larıyla IPI cluster'ı. (ENV-10'un özgün profili olan AWS bare metal / `*.metal` worker havuzu bu rehberin kapsamı dışındadır; plan düzeyindeki kılavuz için bkz. [README.md](README.md).) |
| **Kullanıldığı yer** | M17 kurulum labları (LAB-17-02 … LAB-17-09); ileride M19 ve M32'nin AWS alt labları |
| **Seviye** | Seviye 2 — ortam kılavuzu (M16 sonrası) |
| **Süre** | Hazırlık (Faz 0–E) bir kez, kabaca 3–4 saat + DNS yayılma beklemesi; her kurulum oturumu kurulum + lab + imha olarak yarım gün (tahmin; gerçek süreler doğrulanmadı) |
| **Gerekli yetki** | AWS hesabında yönetici (hesap sıkılaştırma, bütçe, Route 53, IAM); kurulum için `AdministratorAccess` ilkesi bağlı ayrı bir IAM kullanıcısı; iş istasyonunda normal kullanıcı (araç kurulumu için `sudo` gerekebilir); cluster içinde `kubeadmin` (cluster-admin) |
| **Öğrenci başına ortam** | Kendi AWS hesabı, kendi bütçe onayı, kendi alan adı/alt alan adı ve kendi Red Hat hesabı (pull secret). Paylaşımlı AWS hesabı ve paylaşılan kurulum anahtarı **uygun değildir** |
| **Maliyet** | **Ücretli.** Fiyat yazılmamıştır; [Maliyet](#maliyet) bölümündeki kaynak listesini AWS Pricing Calculator ile hesaplayın |
| **Doğrulama durumu** | `DOCUMENTED` — hiçbir adımı gerçek bir AWS hesabında çalıştırılmadı |

> **Uyarı — Bu rehber para harcatır:** Faz B'deki Route 53 hosted zone'u oluşturduğunuz anda aylık ücret başlar; Faz F'deki `openshift-install create cluster` komutu ise saatlik ücretlenen onlarca kaynak oluşturur (EC2, EBS, NAT gateway, public IPv4, yük dengeleyiciler, S3). Kursun varsayılan onaylı bulut bütçesi **0 USD**'dir. [Faz 0](#faz-0--bütçe-ve-onay-kapısı)'daki onay kaydı doldurulmadan Faz B ve Faz F'ye geçmeyin. Bütçe 0 kaldığı sürece M17 kurulum labları `BLOCKED` durumundadır; bu rehber ve lab notları yine de okunabilir.

> **Not — Gerçek çalıştırma durumu:** Bu rehber resmî OpenShift dokümanının kaynak deposundan (`openshift/openshift-docs`, `enterprise-5.0` ve `enterprise-4.22` dalları), OpenShift installer kaynak kodundan ve AWS dokümanlarından yazılmıştır. Hiçbir komut gerçek bir AWS hesabında çalıştırılmadı. Bütün çıktı blokları **"Örnek çıktı"**dır; gerçek çıktılar sahibi tarafından temizlenerek `evidence/ENV-10-aws-ipi/` altına konduğunda değiştirilecektir.

> **Not — İki OpenShift sürümü:** Kurs hem **OpenShift 4.22** hem **OpenShift 5.0** öğretir. Bu rehberde sabitlenen istemci sürümleri `stable-5.0` kanalındaki **5.0.3** ve `stable-4.22` kanalındaki **4.22.24**'tür (`versions.yaml`, mirror.openshift.com, 2026-12-08; kaynak listesi `docs/references.md`). Her cluster tek bir sürümle kurulur. Bir cluster'ı **onu kuran `openshift-install` programıyla** imha edersiniz; bu yüzden araçları sürüm başına ayrı dizinde tutarsınız ([Faz D](#faz-d--i̇ş-istasyonu-hazırlığı)).

## İçindekiler

- [Bu rehberde geçen terimler](#bu-rehberde-geçen-terimler)
- [Mimari](#mimari)
- [Maliyet](#maliyet)
- [Sahibin dolduracağı bilgiler](#sahibin-dolduracağı-bilgiler)
- [Ön koşullar](#ön-koşullar)
- [Yardımcı betikler](#yardımcı-betikler)
- [Faz 0 — Bütçe ve onay kapısı](#faz-0--bütçe-ve-onay-kapısı)
- [Faz A — AWS hesabını sıkılaştırma](#faz-a--aws-hesabını-sıkılaştırma)
- [Faz B — Alan adı ve Route 53 public hosted zone](#faz-b--alan-adı-ve-route-53-public-hosted-zone)
- [Faz C — Bölge seçimi ve Service Quotas kontrolü](#faz-c--bölge-seçimi-ve-service-quotas-kontrolü)
- [Faz D — İş istasyonu hazırlığı](#faz-d--i̇ş-istasyonu-hazırlığı)
- [Faz E — `install-config.yaml` seçimi ve hazırlığı](#faz-e--install-configyaml-seçimi-ve-hazırlığı)
- [Faz F — Kurulum](#faz-f--kurulum)
- [Faz G — Kurulum sonrası erişim](#faz-g--kurulum-sonrası-erişim)
- [Faz H — Günlük çalışma disiplini](#faz-h--günlük-çalışma-disiplini)
- [Faz I — İmha, yetim kaynak taraması ve sıfır fatura doğrulaması](#faz-i--i̇mha-yetim-kaynak-taraması-ve-sıfır-fatura-doğrulaması)
- [Faz J — Sorun giderme](#faz-j--sorun-giderme)
- [ROSA ile farkı](#rosa-ile-farkı)
- [Yazdırılabilir ön kontrol listesi](#yazdırılabilir-ön-kontrol-listesi)
- [Eğitmen Notu](#eğitmen-notu)
- [Doğrulama durumu](#doğrulama-durumu)
- [Kaynaklar](#kaynaklar)

## Bu rehberde geçen terimler

| Terim | Açıklama |
|---|---|
| Kurulum programının sağladığı altyapı (installer-provisioned infrastructure, IPI) | Ağ, makineler, yük dengeleyiciler ve DNS kayıtlarını `openshift-install` programının kendisinin oluşturduğu kurulum yöntemi. Karşıtı, altyapıyı sizin hazırladığınız UPI'dir (M16) |
| `openshift-install` | OpenShift kurulum programı. Kurar (`create cluster`) ve imha eder (`destroy cluster`) |
| Bölge (Region) / erişilebilirlik bölgesi (Availability Zone, AZ) | AWS'nin coğrafi bölgesi (ör. `eu-central-1`, Frankfurt) ve o bölgedeki birbirinden yalıtılmış veri merkezi grupları (ör. `eu-central-1a`) |
| IAM (Identity and Access Management) | AWS'nin kimlik ve yetki hizmeti: kullanıcılar, roller, ilkeler (policy) |
| Kök kullanıcı (root user) | AWS hesabını açtığınız e-posta adresiyle oturum açan, her şeye yetkili kimlik. Günlük işte kullanılmaz |
| Erişim anahtarı (access key) | Programların (AWS CLI, `openshift-install`) AWS'ye kimlik doğrulaması için kullandığı anahtar kimliği + gizli anahtar çifti. Paroladır |
| Route 53 public hosted zone | Bir alan adının internete açık DNS kayıtlarını tutan Route 53 kabı. IPI kurulumu bunu zorunlu tutar |
| NS delegasyonu (delegation) | Üst alan adının, bir alt alan adı için "bu adın yetkili DNS sunucuları şunlardır" diyen NS kayıtları |
| Service Quotas | AWS hesabınızın bölge başına kullanabileceği kaynak üst sınırlarını gösteren ve artırma talebi alan hizmet |
| VPC, subnet | AWS'deki özel sanal ağ ve onun AZ'lere bölünmüş alt ağları. Public subnet internete doğrudan, private subnet NAT üzerinden çıkar |
| NAT gateway | Private subnet'teki makinelerin internete çıkmasını sağlayan yönetilen hizmet. Her biri bir Elastic IP kullanır |
| Elastic IP (EIP) | Hesabınıza ayrılan sabit public IPv4 adresi |
| Network Load Balancer (NLB), Classic Load Balancer (CLB) | AWS'nin yönetilen yük dengeleyicileri. IPI, API için NLB, uygulama trafiği (router) için varsayılan olarak Classic LB kullanır |
| Cloud Credential Operator (CCO) | Cluster içindeki bileşenlere AWS kimlik bilgisi dağıtan Operator. Kipleri: mint, passthrough, manual, manual + STS |
| AWS Security Token Service (STS), `ccoctl` | Kısa ömürlü kimlik bilgisi hizmeti ve CCO'nun bu kip için kullanılan komut satırı aracı |
| `infraID` | Installer'ın bu kuruluma verdiği benzersiz kimlik (cluster adı + rastgele ek). Oluşturulan her AWS kaynağı bu kimlikle etiketlenir |
| Yetim kaynak (orphan resource) | Cluster silindikten sonra hesapta kalan ve ücretlenmeye devam eden kaynak |
| Hazırda bekletme (hibernation) | Cluster'ın makinelerini silmeden durdurup en çok 90 gün sonra yeniden başlatma prosedürü ([Faz H.3](#h3-hazırda-bekletme-hibernation--yalnızca-onaylı-çok-günlü-planlarda)) |
| AWS Budgets / AWS Pricing Calculator | Harcama uyarısı veren bütçe hizmeti / kurulumdan önce maliyet tahmini yapılan resmî hesaplayıcı (<https://calculator.aws/>) |

## Mimari

Varsayılan (`install-config.aws-default.yaml`) kurulumun AWS'de oluşturduğu yapı:

```mermaid
flowchart TB
  WS["İş istasyonu<br/>openshift-install, oc, aws CLI<br/>(crc-host veya başka bir Linux)"]
  PZ["Route 53 public hosted zone<br/>BASE_DOMAIN (sizin oluşturduğunuz)"]
  subgraph REG["AWS bölgesi, ör. eu-central-1"]
    subgraph VPC["VPC 10.0.0.0/16 (installer oluşturur)"]
      subgraph AZA["AZ a"]
        PUBA["public subnet<br/>NAT gateway + EIP"]
        PRIA["private subnet<br/>control plane, worker"]
      end
      subgraph AZB["AZ b"]
        PUBB["public subnet<br/>NAT gateway + EIP"]
        PRIB["private subnet<br/>control plane, worker"]
      end
      subgraph AZC["AZ c"]
        PUBC["public subnet<br/>NAT gateway + EIP"]
        PRIC["private subnet<br/>control plane, worker"]
      end
      NLBX["Dış NLB<br/>api :6443"]
      NLBI["İç NLB<br/>api-int :6443, :22623"]
      CLB["Classic LB (router)<br/>*.apps :80, :443"]
    end
    S3["S3: geçici bootstrap bucket'ı<br/>image registry bucket'ı"]
    PRZ["Route 53 private zone<br/>CLUSTER_NAME.BASE_DOMAIN"]
  end
  WS -->|"AWS API (erişim anahtarı)"| REG
  PZ -->|"api, *.apps kayıtları"| NLBX
  PZ --> CLB
  NLBX --> PRIA
  CLB --> PRIB
```

- Kurulum sırasında bir **geçici bootstrap makinesi** de çalışır; control plane ayağa kalkınca installer onu siler.
- Bölgede kaç AZ varsa installer her birine bir public + bir private subnet ve **her AZ'ye bir NAT gateway + bir Elastic IP** koyar (`installation-aws-limits.adoc`). Altı AZ'li bir bölge altı NAT gateway demektir. Kursun küçük varyantı (`install-config.aws-small.yaml`) bütün makineleri tek AZ'ye koyarak bunu bire indirmeyi amaçlar (bkz. [Faz E](#faz-e--install-configyaml-seçimi-ve-hazırlığı); tek AZ'de yalnızca bir NAT gateway oluştuğu doğrulanmalı).
- Installer oluşturduğu her kaynağa `kubernetes.io/cluster/<infraID>: owned` etiketini, kursun `install-config` dosyaları ise ayrıca `course`, `owner`, `expires` etiketlerini ekler. İmha ve yetim taraması bu etiketlere dayanır.
- Ayrıntılı mimari (kimlik bilgisi akışı, imha akışı, IPI ↔ UPI ↔ ROSA) M17'nin `architecture.md` dosyasında anlatılır (hazırlanıyor).

## Maliyet

> **Uyarı:** Bu rehberde **hiçbir fiyat yazılmamıştır**; AWS fiyatları bölgeye ve zamana göre değişir. Kurulumdan önce aşağıdaki kaynakları **AWS Pricing Calculator** (<https://calculator.aws/>) ile kendi bölgeniz ve planladığınız saat sayısı için hesaplayın; sonucu, tarihini ve bölgeyi [Faz 0](#faz-0--bütçe-ve-onay-kapısı)'daki onay kaydına yazın.

**Kurulumun oluşturduğu ve ücretlenen kaynaklar** (kaynak: `installation-aws-limits.adoc`, enterprise-5.0; AWS EIP sayfası):

| Kaynak | Varsayılan kurulumda adet | Ne zaman ücretlenir |
|---|---|---|
| EC2 instance'ları | 1 geçici bootstrap + 3 control plane + 3 worker (küçük varyant: 2 worker) | Çalıştığı sürece; instance tipine göre |
| EBS birimleri (diskler) | Her makinenin kök diski; sonradan oluşturulan her PVC için birer birim | **Var olduğu sürece** — instance dursa bile |
| NAT gateway | AZ başına 1 (küçük varyant: 1) | Var olduğu sürece saatlik + işlediği veri miktarı |
| Elastic IP / public IPv4 | Her NAT gateway için 1 EIP; ayrıca public IPv4 kullanan diğer kaynaklar | AWS **tüm** public IPv4 adreslerini ücretlendirir; boşta duran EIP dahil |
| Elastic Load Balancing | API için iç + dış NLB, router için 1 Classic LB; her `LoadBalancer` tipli Service için bir tane daha | Var olduğu sürece + trafik |
| Route 53 | Sizin public hosted zone'unuz (Faz B) + installer'ın private zone'u + kayıtlar | Hosted zone başına aylık + sorgu sayısı |
| S3 | Geçici bootstrap bucket'ı + image registry bucket'ı; STS kipinde ayrıca OIDC bucket'ı | Depolanan veri + istekler |
| CloudFront (yalnızca STS + `--create-private-s3-bucket`) | OIDC uç noktası için 1 dağıtım | Trafik ve istekler |
| Veri aktarımı | İnternete çıkış, AZ'ler arası trafik, NAT üzerinden image çekme | Kullanıma göre |
| VPC, subnet, security group (10 adet), ENI (≥ 21), S3 gateway endpoint | Küme başına | Kota tüketir; ücret durumu için ilgili fiyat sayfasına bakın |
| İş istasyonu | crc-host (GCP VM) kullanıyorsanız | **Ayrı** Google Cloud faturası (ENV-01 rehberi) |

**Pricing Calculator'da nasıl hesaplanır (özet):**

1. <https://calculator.aws/> → **Create estimate** → bölgeyi seçin (Faz C'de seçeceğiniz bölge).
2. **Amazon EC2:** control plane ve worker için ayrı satırlar; instance tipi (`m6i.xlarge` / `m6i.large`), adet, **saat** (bir oturumun planlanan süresi, ör. 6 saat). Bootstrap için control plane tipinde 1 makine, kısa süre.
3. **Amazon EBS:** makine sayısı × kök disk boyutu. Installer varsayılanı control plane ve worker için **120 GiB `gp3`** birimdir (installer kaynak kodu, `release-5.0`, `pkg/types/aws/defaults/machinepool.go`); `install-config` dosyalarında `rootVolume` verilmediği için bu değer geçerlidir.
4. **Amazon VPC:** NAT gateway (AZ sayısı kadar), public IPv4 adresleri.
5. **Elastic Load Balancing:** 2 NLB + 1 Classic LB.
6. **Amazon Route 53:** 2 hosted zone (aylık) + sorgu.
7. **Amazon S3:** küçük bir depolama miktarı.
8. Toplamı **oturum başına** ve **unutulursa günlük** olarak iki ayrı sayı halinde not edin. İkinci sayı, neden her oturum sonunda imha ettiğinizi hatırlatır.

> **Not — Durdurmak ücretsiz yapmaz:** Bir cluster'ın makinelerini durdursanız bile EBS birimleri, NAT gateway'ler, yük dengeleyiciler, Elastic IP'ler, Route 53 zone'ları ve S3 bucket'ları ücretlenmeye devam eder. Ayrıntı: [Faz H.1](#h1-cluster-bir-vm-gibi-kapatılamaz).

> **Not:** AWS Budgets'ın ve CloudWatch alarmlarının da kendi ücret koşulları olabilir; bu rehberde doğrulanmadı. Faz 0'da kurduğunuz izleme araçlarının ücret koşullarını fiyat sayfalarından kontrol edin.

## Sahibin dolduracağı bilgiler

> **Uyarı — Bu tabloyu repo içinde doldurmayın.** Hesap kimliği, hesap takma adı, gerçek alan adı ve e-posta adresleri repoya, ekran görüntüsüne veya `evidence/` dosyasına girmez. Tabloyu repo dışındaki bir dosyaya (ör. `~/ocp-install/aws-session-notes.md`) kopyalayıp orada doldurun. `field-notes.md`'ye yalnızca maskelenmiş değerler yazılır.

| Alan | Değer | Nerede kullanılır |
|---|---|---|
| AWS hesap takma adı (account alias) | | Oturum açma adresi, onay kaydı |
| AWS hesap kimliği (12 hane) — yalnızca kendi notunuzda | | Kimlik kontrolü (betikler maskeler) |
| Onaylayan kişi ve onay tarihi | | Faz 0 |
| Onaylı bütçe üst sınırı (para birimiyle) | | AWS Budgets tutarı |
| Bir cluster'ın en uzun açık kalma süresi (saat) | | `expires` etiketi, hatırlatma |
| Bölge | | `install-config.yaml`, betikler |
| Temel alan adı (`baseDomain`), ör. `aws.example.com` | | Route 53, `install-config.yaml` |
| Üst alan adının DNS sağlayıcısı / kayıt şirketi | | NS delegasyonu (Faz B) |
| Cluster adı (`metadata.name`), ör. `ocp` | | DNS adları: `api.<ad>.<baseDomain>` |
| `owner` etiketi (ör. kısa ad) | | Yetim taraması |
| OpenShift sürümü (5.0.3 / 4.22.24) | | Araç dizini |
| `install-config` varyantı (default / small / sts) | | Faz E |
| Kurulum IAM kullanıcısı ve AWS CLI profil adı | `ocp-installer` | Faz A |
| İş istasyonu (crc-host / diğer) | | Faz D |
| Pricing Calculator tahmini (oturum / günlük, tarih) | | Faz 0 |

## Ön koşullar

- [ ] **AWS hesabı** ve geçerli ödeme yöntemi. Hesabın faturası kime ait, netleştirin (kişisel / kurum).
- [ ] **Yazılı bütçe onayı** (Faz 0). Onay yoksa yalnızca ücretsiz hazırlık adımlarını (Faz A, Faz C'nin salt-okunur kısmı, Faz D, Faz E) yapabilirsiniz.
- [ ] **Bir alan adı** üzerinde DNS yetkiniz: ya alan adının kendisi ya da bir alt alan adını (ör. `aws.example.com`) Route 53'e devredebileceğiniz bir üst alan adı.
- [ ] **Red Hat hesabı** (pull secret için). Kendi yönettiğiniz OpenShift cluster'ı için abonelik/deneme koşulları M16'da anlatılır; bu rehber yalnızca kurulum adımlarını kapsar.
- [ ] **Linux iş istasyonu:** kursun crc-host'u (RHEL 10.3) veya başka bir x86_64 Linux; ≥ 500 MB boş disk (installer için resmî asgari), internet erişimi, `curl`, `tar`, `sha256sum`, `dig` (`bind-utils`), `python3`, `ssh-agent`, tercihen `tmux`. `ccoctl` yalnızca Linux'ta çalışır.
- [ ] **Bilgi:** M02 (DNS, `dig`), M16 (kurulum anatomisi, `openshift-install` ve release image, LAB-16-02).

> **Uyarı — Gizli bilgiler:** AWS erişim anahtarları, pull secret, `kubeadmin` parolası, `auth/kubeconfig`, SSH özel anahtarı, `ccoctl` çıktısındaki özel anahtar ve `.openshift_install.log` (parolayı içerir) hiçbir repoya, sohbet kanalına, ekran görüntüsüne veya `evidence/` dosyasına girmez. Repo `.gitignore` dosyası bu adları ayrıca engeller ama güvenlik önlemi sizsiniz: kurulum dizinini **her zaman repo dışında** tutun.

## Yardımcı betikler

Önce her işi elle yapmayı öğrenirsiniz; betikler aynı kontrolleri toplu ve tekrarlanabilir yapar. İki betik de **salt okunurdur**: içlerindeki koruma yalnızca `get-*`, `list-*`, `describe-*` AWS çağrılarına izin verir; hiçbir kaynak oluşturmaz, değiştirmez, silmez.

| Betik | Ne zaman | Ne yapar |
|---|---|---|
| [`scripts/m17/aws-preflight.sh`](../../scripts/m17/aws-preflight.sh) | Faz C ve Faz F.0 | Araçlar, kimlik (kök kullanıcı uyarısı), bölge ve AZ'ler, instance tiplerinin bölgede sunulması, Route 53 public zone ve NS delegasyonu, eski cluster kayıtları, Service Quotas (vCPU, EIP, VPC, NAT, internet gateway), pull secret ve SSH anahtarı biçimi |
| [`scripts/m17/aws-orphan-scan.sh`](../../scripts/m17/aws-orphan-scan.sh) | Faz I | `destroy cluster` sonrası etiketlerle (`kubernetes.io/cluster/<infraID>`, `sigs.k8s.io/cluster-api-provider-aws/cluster/<infraID>`, `openshiftClusterID`) kalan kaynakları; ayrıca IAM, yük dengeleyici ve Route 53 kalıntılarını listeler |

Seçenekleri her zaman önce `--help` ile okuyun. Çıkış kodları: preflight `0` başarısız kontrol yok, `1` en az bir kontrol başarısız, `2` kullanım hatası; orphan scan `0` hiçbir şey kalmadı, `1` kalıntı var veya bir sorgu başarısız, `2` kullanım hatası.

---

## Faz 0 — Bütçe ve onay kapısı

**Amaç:** Para harcatan ilk adımdan önce kimin, ne kadar ve ne süreyle harcamaya onay verdiğini yazılı hale getirmek ve AWS'de harcama uyarısı kurmak.

> **Uyarı:** AWS'de harcamayı kendiliğinden durduran bir "tavan" yoktur. AWS Budgets yalnızca **uyarır**; bildirim, ücretin oluşmasından saatler sonra gelebilir. AWS'nin kendi ifadesiyle, bütçe bildirimi gelmeden eşiği aşan ek maliyet oluşabilir (AWS Budgets, "Managing your costs with AWS Budgets"). Sizi koruyan asıl önlem, Faz H ve Faz I'daki imha disiplinidir.

### 0.1 Onay kaydını doldurun

Aşağıdaki kaydı repo dışındaki notunuza (ör. `~/ocp-install/aws-session-notes.md`) kopyalayın ve doldurun. Kursun sahibi kendi hesabında kendi onayını verir; kurum hesabında onaylayan kişi kurumun bütçe sorumlusudur.

```text
AWS IPI APPROVAL RECORD
Date:                      YYYY-MM-DD
Approver:                  <name / role>
AWS account alias:         <alias>            (never commit)
Region:                    <region>
Approved budget ceiling:   <amount + currency>
Pricing Calculator estimate (date, region):
  per session (<N> hours): <amount>
  if forgotten, per day:   <amount>
Max cluster lifetime:      <hours>   -> cluster must be destroyed by: <date time>
Approved phases:
  [ ] B  Route 53 public hosted zone (monthly charge while it exists)
  [ ] C  quota increase requests (if any)
  [ ] F  openshift-install create cluster (hourly charges)
  [ ] H3 hibernation (multi-day; extra approval)
Who destroys and verifies zero billing: <name>
```

**Kural:** "Approved budget ceiling" boşsa veya 0 ise Faz B ve Faz F'ye geçilmez.

### 0.2 AWS Budgets ile bütçe uyarısı

AWS Console'da (kök kullanıcı veya faturalandırma bilgisini görme izni olan bir IAM kimliğiyle):

1. **Billing and Cost Management** konsolunu açın: <https://console.aws.amazon.com/cost-management/>.
2. Sol menüden **Budgets** → sayfanın üstünde **Create budget**.
3. **Budget setup** altında **Use a template (simplified)** seçin.
4. **Templates** altında **Monthly cost budget** seçin. (Bu şablon, tutarı aştığınızda **veya aşmanız öngörüldüğünde** bildirim gönderir.)
5. Bütçe adı verin (ör. `ocp-aws-ipi`), **budgeted amount** olarak onay kaydındaki üst sınırı girin, **email recipients** alanına kendi e-postanızı yazın.
6. **Create budget**.

İsterseniz daha erken uyarı için ikinci bir bütçeyi **Customize (advanced)** yoluyla daha düşük bir tutarla (ör. tek oturumun tahmini maliyeti) kurun ve hem gerçekleşen (actual) hem öngörülen (forecasted) eşikler ekleyin. Şablon ayarlarını sonradan **Template settings** → **Custom** ile değiştirebilirsiniz.

> **Not:** AWS Budgets bilgisi günde en çok üç kez güncellenir; güncellemeler tipik olarak birbirinden 8–12 saat arayla olur (AWS Budgets dokümanı). Yani bir oturumun maliyeti bütçede ancak ertesi gün görünebilir. Bu yüzden bütçe, imha disiplininin yerine geçmez.

> **İpucu:** Şablon listesinde **Zero spend budget** de vardır; ücretsiz kullanım sınırını aştığınız anda haber verir. Bu kurs ücretli kaynak kullandığı için ilk kurulumda zaten tetiklenir; yine de hesabı yeni açtıysanız "beklenmedik ilk harcama" alarmı olarak işe yarar.

### 0.3 (İsteğe bağlı) CloudWatch faturalandırma alarmı

AWS Budgets'a ek olarak, tahmini toplam ücret bir eşiği geçtiğinde alarm veren bir CloudWatch alarmı kurabilirsiniz:

1. Billing and Cost Management konsolunda **Billing Preferences** → **Alert preferences** → **Edit** → **Receive CloudWatch Billing Alerts** → **Save preferences**. Bu ayar bir kez açılınca veri toplama kapatılamaz; ilk veri yaklaşık 15 dakikada görünür.
2. CloudWatch konsolunda bölgeyi **US East (N. Virginia)** yapın — faturalandırma metriği yalnızca orada tutulur ve tüm dünyadaki ücretleri gösterir.
3. **Alarms** → **All alarms** → **Create alarm** → **Select metric** → **Billing** → **Total Estimated Charge** → `EstimatedCharges`; **Statistic: Maximum**, **Period: 6 hours**, eşik: onaylı tutarın bir kısmı (USD). Bildirim için bir SNS konusu (e-posta) seçin.

Kaynak: AWS CloudWatch, "Create a billing alarm to monitor your estimated AWS charges".

### 0.4 En uzun açık kalma süresi ve hatırlatma

- Onay kaydındaki "Max cluster lifetime" süresini, kurulum gününün takvimine **iki hatırlatma** olarak koyun: süre dolmadan 1 saat önce ve süre dolduğunda.
- Faz E'de bu tarih `install-config.yaml` dosyasındaki `expires` etiketine yazılır; böylece AWS konsolunda her kaynağın üzerinde görünür.
- Varsayılan öneri: **aynı gün kur, aynı gün imha et.** Çok günlü bir lab bloğu planlıyorsanız (ör. M19/M32 AWS alt labları) bunu onay kaydına ayrıca yazın ve [Faz H](#faz-h--günlük-çalışma-disiplini)'yi okuyun.

### Doğrulama (Faz 0)

- [ ] Onay kaydı dolu: onaylayan, tutar, tahmin (tarih + bölge), en uzun süre, onaylı fazlar.
- [ ] Budgets sayfasında bütçeniz görünüyor ve e-posta alıcısı doğru.
- [ ] (İsteğe bağlı) CloudWatch alarmı `us-east-1`'de `OK` veya `Insufficient data` durumunda.
- [ ] Takviminizde iki hatırlatma var.

---

## Faz A — AWS hesabını sıkılaştırma

**Amaç:** Kök kullanıcıyı kilitlemek, günlük yönetim için ayrı bir kimlik ve kurulum için ayrı, yalnızca programatik erişimi olan bir IAM kullanıcısı hazırlamak, iş istasyonuna AWS CLI kurmak. Bu fazdaki adımların kendisi kaynak ücreti doğurmaz.

### A.1 Kök kullanıcıyı koruyun

AWS'nin kök kullanıcı önerileri (IAM User Guide, "Root user best practices"):

1. **Güçlü ve benzersiz parola** kullanın (parola yöneticisi önerilir).
2. **Çok faktörlü kimlik doğrulama (multi-factor authentication, MFA)** açın: Console sağ üstte hesap adı → **Security credentials** → **Multi-factor authentication (MFA)** → **Assign MFA device**. AWS, kök kullanıcı için birden fazla MFA cihazı tanımlamayı önerir (en çok sekiz).
3. **Kök kullanıcı için erişim anahtarı oluşturmayın.** Varsa silin.
4. Kök kullanıcıyı yalnızca ona özgü işler için kullanın (hesap ve faturalandırma ayarları, ilk yönetici kimliğini oluşturma).

### A.2 Günlük yönetim kimliği

Bütçe, Route 53, IAM ve Service Quotas işlerini kök kullanıcıyla değil, MFA'lı bir yönetici kimliğiyle yapın. İki yol vardır:

- **Tek hesap için basit yol:** Console'a parolayla giren, MFA'lı bir IAM yönetici kullanıcısı (ör. `admin-<adınız>`).
- **AWS'nin önerdiği yol:** IAM Identity Center ile geçici kimlik bilgisi kullanan bir yönetici. Kurulum ve ayarları bu rehberin kapsamı dışındadır.

> **Not:** IAM kullanıcılarının faturalandırma sayfalarını (Budgets dahil) görebilmesi için kök kullanıcının hesap ayarlarında "IAM kullanıcı ve rol erişimi"ni etkinleştirmesi gerekebilir. Menü adı ve gereklilik bu rehberde **doğrulanmalı**; Budgets sayfası IAM yöneticisinde erişim hatası verirse bu ayara bakın.

### A.3 Kurulum için IAM kullanıcısı: `ocp-installer`

OpenShift dokümanı (`installation-aws-iam-user.adoc`) kurulum için **ikincil bir IAM yönetici kullanıcısı** ister ve şunları söyler:

- Kullanıcıya **`AdministratorAccess`** ilkesi bağlanır. Bu, cluster'ın her bileşene yalnızca ihtiyaç duyduğu kimlik bilgisini üretebilmesi içindir. Tek tek izinlerden oluşan özel bir ilke mümkündür ama tercih edilen yol değildir; o durumda bütün bileşenler aynı kimliği kullanır.
- **Programatik erişim** (erişim anahtarı) gerekir.
- **MFA ile üretilmiş geçici oturum token'ı kullanılamaz.** Cluster, kurduğunuz kimlik bilgisini yaşamı boyunca AWS kaynağı oluşturmak için kullanmaya devam eder; bu yüzden **uzun ömürlü, anahtar tabanlı** kimlik bilgisi gerekir.

> **Not — AWS'nin genel önerisiyle çelişki:** AWS mümkün olduğunda uzun ömürlü anahtar yerine geçici kimlik bilgisi önerir. OpenShift'in varsayılan kipi (mint) ise uzun ömürlü anahtar ister ve bu anahtarı cluster içinde `kube-system` namespace'indeki `aws-creds` secret'ında saklar (`admin-credentials-root-secret-formats.adoc`). Kursun riski azaltma yolu: anahtar **yalnızca bu kullanıcıda** olur, kullanıcının Console parolası olmaz, anahtar her imhadan sonra devre dışı bırakılır (Faz I.7). Uzun ömürlü anahtarın cluster'a hiç girmediği yol `credentialsMode: Manual` + STS'dir (Faz E.4).

**Console'da:**

1. **IAM** → **Users** → **Create user**. Ad: `ocp-installer`. **Console erişimi vermeyin.**
2. **Permissions options** → **Attach policies directly** → `AdministratorAccess` seçin.
3. (İsteğe bağlı) Etiket: `course` = `openshift-m17`.
4. Kullanıcıyı oluşturun; kullanıcının sayfasında **Security credentials** → **Create access key** → kullanım amacı olarak **Command Line Interface (CLI)**. Erişim anahtarı kimliği ve gizli anahtar **yalnızca bir kez** gösterilir.
5. Gizli anahtarı hiçbir yere kopyalayıp yapıştırmadan doğrudan A.5'teki `aws configure` istemine girin. `.csv` indirdiyseniz A.5'ten sonra güvenli biçimde silin.

> **Uyarı:** `ocp-installer` anahtarı hesabınızda her şeyi yapabilir. Bu anahtar sızarsa saldırgan sizin hesabınızda ücretli kaynak açabilir. Anahtarı sohbet kanalına, e-postaya, ekran görüntüsüne, repoya veya bir öğrenciye vermeyin.

### A.4 Hesap takma adı (isteğe bağlı)

Console oturum adresinde 12 haneli hesap kimliği yerine okunabilir bir ad görmek için IAM panosunda **Account Alias** → **Create** ile bir takma ad verin. Takma ad gizli değildir ama hesabınızı tanımlar; repoya yazmayın.

### A.5 İş istasyonunda AWS CLI ve profil

AWS CLI sürüm 2'yi, AWS'nin resmî Linux yükleyicisiyle kullanıcı dizinine kurun (Faz D'de seçeceğiniz iş istasyonunda; crc-host kullanıyorsanız orada):

```bash
mkdir -p ~/tmp/awscli && cd ~/tmp/awscli
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip -q awscliv2.zip
./aws/install -i ~/.local/aws-cli -b ~/.local/bin
aws --version
```

- `curl … -o awscliv2.zip`: AWS'nin resmî x86_64 Linux paketini indirir.
- `unzip -q`: Paketi sessizce açar. `unzip` yoksa önce `sudo dnf -y install unzip` (kendi makinenize paket kurmadan önce onayınızı verin).
- `./aws/install -i ~/.local/aws-cli -b ~/.local/bin`: `-i` dosyaların kopyalanacağı dizin, `-b` `aws` komutunun bağlanacağı dizin. Kullanıcı dizinine kurduğunuz için `sudo` gerekmez. `~/.local/bin` `PATH`'inizde olmalıdır (RHEL'de genellikle varsayılan olarak vardır; yoksa yeni bir oturum açın).
- `aws --version`: Kurulumu doğrular.

> **Not:** AWS'nin kurulum sayfası desteklenen dağıtımlar arasında CentOS, Fedora, Ubuntu ve Amazon Linux'u sayar; RHEL'i adıyla anmaz. RHEL 10'da çalışması **doğrulanmalı**. AWS, kurulum betiğinin PGP imzasının doğrulanmasını da anlatır; bu rehberde atlanmıştır.

Kurulum kullanıcısının anahtarını adlandırılmış bir profile yazın:

```bash
aws configure --profile ocp-installer
chmod 700 ~/.aws
chmod 600 ~/.aws/credentials ~/.aws/config
```

- `aws configure --profile ocp-installer`: Sırayla erişim anahtarı kimliğini, gizli anahtarı, varsayılan bölgeyi (Faz C'de seçeceğiniz bölge; şimdilik ör. `eu-central-1`) ve çıktı biçimini (`json`) sorar. Anahtarlar `~/.aws/credentials`, bölge `~/.aws/config` dosyasına yazılır.
- `chmod`: Dizini ve dosyaları yalnızca sizin okuyabileceğiniz hale getirir.

`openshift-install`, `AWS_PROFILE` ortam değişkeninde adı verilen profili kullanır; profilde anahtar bulamazsa sizden ister ve `~/.aws/credentials` dosyasına kaydeder (`installation-launching-installer.adoc`).

### A.6 Oturum değişkenleri

Her terminal oturumunda aynı değerleri yazmamak için repo dışında bir ortam dosyası tutun:

```bash
mkdir -p ~/ocp-install && chmod 700 ~/ocp-install
cat > ~/ocp-install/aws-session.env <<'EOF'
# AWS IPI session settings - keep this file OUTSIDE any git repository.
export AWS_PROFILE=ocp-installer
export AWS_REGION=eu-central-1
export OCP_VERSION=5.0.3
export BASE_DOMAIN=aws.example.com
export CLUSTER_NAME=ocp
export OWNER_TAG=owner
export EXPIRY_DATE=YYYY-MM-DD
export INSTALL_DIR="$HOME/ocp-install/aws"
export REPO_DIR="$HOME/openshift"
export PATH="$HOME/ocp-tools/$OCP_VERSION:$PATH"
EOF
chmod 600 ~/ocp-install/aws-session.env
```

Dosyayı açıp değerleri kendinize göre düzeltin, sonra her yeni terminalde yükleyin:

```bash
source ~/ocp-install/aws-session.env
```

- `AWS_PROFILE`: AWS CLI'nin ve installer'ın kullanacağı profil.
- `AWS_REGION`: AWS CLI komutlarının varsayılan bölgesi. Installer bölgeyi `install-config.yaml`'dan okur; ikisi aynı olmalıdır.
- `OCP_VERSION`: `5.0.3` veya `4.22.24`. Bir cluster'ın ömrü boyunca değiştirmeyin.
- `BASE_DOMAIN`, `CLUSTER_NAME`: Cluster'ın adresleri `api.<CLUSTER_NAME>.<BASE_DOMAIN>` ve `*.apps.<CLUSTER_NAME>.<BASE_DOMAIN>` olur. `example.com` yalnızca yer tutucudur.
- `OWNER_TAG`, `EXPIRY_DATE`: Kaynak etiketleri (yetim taraması ve son tarih).
- `INSTALL_DIR`: Kurulum dizini — **repo dışında**.
- `REPO_DIR`: Bu kurs reposunu klonladığınız yer (betikler buradan çalışır).
- `PATH`: Faz D'de indireceğiniz, bu sürüme ait `openshift-install`, `oc` ve `ccoctl` önce bulunsun diye.

### Doğrulama (Faz A)

```bash
source ~/ocp-install/aws-session.env
aws sts get-caller-identity --query Arn --output text
aws iam get-account-summary --query 'SummaryMap.[AccountMFAEnabled,AccountAccessKeysPresent]' --output text
aws iam list-attached-user-policies --user-name ocp-installer --query 'AttachedPolicies[].PolicyName' --output text
```

- `aws sts get-caller-identity`: Şu an hangi kimlikle çalıştığınızı yazar. Sonu `:user/ocp-installer` olmalı; `:root` ise yanlış profildesiniz.
- `get-account-summary`: `AccountMFAEnabled` kök kullanıcıda MFA varsa `1`, `AccountAccessKeysPresent` kök kullanıcının erişim anahtarı yoksa `0` olur.
- `list-attached-user-policies`: `AdministratorAccess` görünmelidir.

**Örnek çıktı:**

```text
arn:aws:iam::************:user/ocp-installer
1	0
AdministratorAccess
```

Beklenen: üç satır da yukarıdaki gibi. Kanıt kaydederken hesap kimliğini maskeleyin.

---

## Faz B — Alan adı ve Route 53 public hosted zone

**Amaç:** Cluster'ın DNS adlarını barındıracak, internete açık ve yetkili bir Route 53 hosted zone hazırlamak.

OpenShift dokümanı (`installation-aws-route53.adoc`) kurulumda kullanılan AWS hesabında, alan adı için **yetkili (authoritative), ayrılmış bir public hosted zone** ister. Installer bu zone'a `api.<cluster>` ve `*.apps.<cluster>` kayıtlarını kendisi yazar.

> **Uyarı — İlk ücretli adım:** Hosted zone'u oluşturduğunuz anda aylık hosted zone ücreti başlar ve zone'u silene kadar sürer; cluster olmasa da. Faz 0 onay kaydında "B" işaretli değilse bu fazı uygulamayın.

### B.1 Alan adı stratejisi

| Seçenek | Ne yaparsınız | Ne zaman |
|---|---|---|
| **Alt alan adı devri (önerilen)** | Üst alan adınız (ör. `example.com`) bugünkü DNS sağlayıcısında kalır; yalnızca `aws.example.com` Route 53'e devredilir | Zaten bir alan adınız varsa. Üst alan adının e-posta ve web kayıtlarına dokunulmaz |
| Alan adının tamamını Route 53'e taşımak | Kayıt şirketinde alan adının NS kayıtlarını Route 53'ün verdiği sunucularla değiştirirsiniz | Alan adı yalnızca bu kurs için alındıysa |
| Route 53'ten yeni alan adı almak | AWS üzerinden alan adı kaydı (ayrı ücret) | Alan adınız yoksa. AWS, DNS değişikliklerinin yayılmasının zaman aldığını belirtir |

Bu rehber **alt alan adı devri** yolunu anlatır. `BASE_DOMAIN=aws.example.com` olduğunu varsayar.

### B.2 Public hosted zone'u oluşturun

**Console'da:** **Route 53** → **Hosted zones** → **Create hosted zone** → **Domain name:** `aws.example.com` (kendi değeriniz) → **Type: Public hosted zone** → **Create hosted zone**.

**Aynı işi AWS CLI ile:**

```bash
source ~/ocp-install/aws-session.env
aws route53 create-hosted-zone \
  --name "$BASE_DOMAIN" \
  --caller-reference "ocp-$(date +%Y%m%d%H%M%S)" \
  --hosted-zone-config Comment="OpenShift course base domain"
```

- `--name`: Zone'un adı, `baseDomain` ile **birebir aynı** olmalı.
- `--caller-reference`: Aynı isteğin yanlışlıkla iki kez işlenmesini önleyen benzersiz bir metin; burada tarih-saat.
- `--hosted-zone-config Comment=…`: Açıklama. `PrivateZone` verilmediği için zone public olur.

Zone kimliğini ve Route 53'ün bu zone için atadığı ad sunucularını okuyun:

```bash
ZONE_ID=$(aws route53 list-hosted-zones-by-name --dns-name "$BASE_DOMAIN" --max-items 1 \
  --query 'HostedZones[0].Id' --output text)
echo "$ZONE_ID"
aws route53 get-hosted-zone --id "$ZONE_ID" --query 'DelegationSet.NameServers' --output text
```

**Örnek çıktı:**

```text
/hostedzone/Z0000000EXAMPLE
ns-111.awsdns-11.com	ns-2222.awsdns-22.co.uk	ns-333.awsdns-33.net	ns-1444.awsdns-44.org
```

Dört ad sunucusunu not edin.

> **Uyarı:** Aynı ada sahip iki public zone oluşturmayın. Komutu yanlışlıkla iki kez çalıştırırsanız ikinci zone farklı ad sunucuları alır, ikisi de ücretlenir ve hangisinin devredildiği karışır. Fazlasını silin (B.5).

### B.3 Üst alan adında NS delegasyonu

Üst alan adınızın (ör. `example.com`) DNS'ini yöneten sağlayıcının panelinde, **alt alan adı için** dört NS kaydı ekleyin:

| Ad | Tür | Değer |
|---|---|---|
| `aws` (yani `aws.example.com`) | `NS` | B.2'deki dört ad sunucusunun her biri ayrı kayıt |

Menü adları sağlayıcıya göre değişir. AWS'nin örnek akışı: "Creating a subdomain that uses Amazon Route 53 as the DNS service without migrating the parent domain". Alan adının tamamını taşıyorsanız NS kayıtlarını **kayıt şirketinde** değiştirirsiniz ("Adding or changing name servers or glue records").

### B.4 Delegasyonu `dig` ile doğrulayın

```bash
dig +short NS "$BASE_DOMAIN"
dig +short NS "$BASE_DOMAIN" @1.1.1.1
dig +trace NS "$BASE_DOMAIN" | tail -n 8
```

- `dig +short NS ad`: Adın NS kayıtlarını, yerel çözücünüz üzerinden kısa biçimde yazar.
- `@1.1.1.1`: Sorguyu belirli bir genel çözücüye sorar; yerel önbelleği atlamak için.
- `dig +trace`: Kökten başlayıp devri adım adım izler. Son satırlar `awsdns` sunucularının yanıt verdiğini göstermelidir.

**Örnek çıktı (ilk komut):**

```text
ns-111.awsdns-11.com.
ns-1444.awsdns-44.org.
ns-2222.awsdns-22.co.uk.
ns-333.awsdns-33.net.
```

Beklenen: B.2'deki dört sunucu (sıra önemli değil). Boş çıktı veya eski sunucular görürseniz devir henüz yayılmamıştır; yayılma süresi sağlayıcıya ve TTL değerlerine bağlıdır (bu rehberde ölçülmedi). Faz C'deki betik aynı kontrolü yapar.

### B.5 Gerekirse zone'u silme

Zone'u yanlış oluşturduysanız veya kursu bitirdiyseniz (Faz I.5): zone'da yalnızca `NS` ve `SOA` kayıtları kalmışsa silinebilir.

```bash
aws route53 delete-hosted-zone --id "$ZONE_ID"
```

> **Uyarı — Geri alınamaz:** Silip yeniden oluşturduğunuz zone **başka** ad sunucuları alır; B.3'teki delegasyonu yeniden yapmanız ve yayılmayı yeniden beklemeniz gerekir.

### Doğrulama (Faz B)

- [ ] Route 53'te `BASE_DOMAIN` adında **tek** bir **public** zone var.
- [ ] `dig +short NS "$BASE_DOMAIN" @1.1.1.1` çıktısı Route 53'ün dört sunucusunu gösteriyor.
- [ ] Onay kaydında zone'un oluşturulma tarihi not edildi (aylık ücret buradan başlar).

---

## Faz C — Bölge seçimi ve Service Quotas kontrolü

**Amaç:** Kurulumun sığacağı bir bölge seçmek ve kotaları kurulumdan önce, salt okunur olarak kontrol etmek.

### C.1 Bölge seçimi

OpenShift 4.22 ve 5.0'ın AWS'de desteklediği ticari bölgeler listesi aynıdır (`installation-aws-regions.adoc`; ör. `eu-central-1` Frankfurt, `eu-west-1` İrlanda, `eu-south-1` Milano, `il-central-1` Tel Aviv, `me-central-1` BAE, `us-east-2` Ohio). Seçim ölçütleri:

| Ölçüt | Neden |
|---|---|
| Listede olması | Listede olmayan bölgeye kurulum desteklenmez |
| **En az 3 AZ** | Varsayılan yüksek erişilebilirlik dağılımı için doküman en az üç AZ'li bölge önerir |
| AZ sayısının çok yüksek olmaması | Her AZ bir NAT gateway + bir EIP demektir. Beşten fazla AZ'li bölgede varsayılan EIP kotası yetmez |
| **`us-east-1`'den kaçınmak** | Doküman, `us-east-1` için EIP kotasının **artırılmasının zorunlu** olduğunu söyler |
| Seçilen instance tiplerinin sunulması | `m6i.xlarge`/`m6i.large` olmayan bölgede kurulum başarısız olur (betik kontrol eder) |
| Size yakınlık | Console ve `oc` gecikmesi |
| Bölgenin hesabınızda etkin olması | Bazı bölgeler hesapta ayrıca etkinleştirilmeyi (opt-in) gerektirir; betik "enabled" kontrolü yapar |

Kursun varsayılan önerisi `eu-central-1`'dir; kesin kararı kota ve fiyatı kontrol ettikten sonra siz verirsiniz. Seçtiğiniz bölgeyi `aws-session.env` dosyasında `AWS_REGION` olarak düzeltin.

### C.2 Kurulumun ne kadar kota istediği

| Kaynak | Varsayılan (`aws-default`) | Küçük (`aws-small`) | Kaynak/not |
|---|---|---|---|
| vCPU (standart A, C, D, H, I, M, R, T, Z aileleri) | bootstrap 4 + 3 × 4 + 3 × 4 = **28** | 4 + 3 × 4 + 2 × 2 = **20** | `m6i.xlarge` = 4 vCPU, `m6i.large` = 2 vCPU; bootstrap control plane tipinde |
| Elastic IP | AZ sayısı kadar | **1** | Varsayılan kota: **bölge başına 5** (AWS EC2 dokümanı). OpenShift dokümanı "per account" diyor; AWS'nin kendi sayfası bölge başına der |
| VPC | 1 | 1 | Bölge başına 5 |
| NAT gateway | AZ başına 1 | 1 | AZ başına 5 |
| Yük dengeleyici | 3 (2 NLB + 1 CLB) | 3 | OpenShift dokümanındaki tablo: "20 per region" (`installation-aws-limits.adoc`, 4.22 ve 5.0) |
| S3 bucket | 2 (biri geçici) | 2 | AWS'nin güncel varsayılanı hesap başına **10.000** genel amaçlı bucket (AWS S3, "General purpose bucket quotas"). OpenShift dokümanındaki "100 buckets per account" ve "99 cluster" hesabı eski değere dayanır |
| Security group | 10 | 10 | |
| ENI | ≥ 21 + AZ başına 1 | | |
| VPC gateway (S3 erişimi) | 1 | 1 | |

> **Not — Instance tipi çelişkisi:** OpenShift dokümanının kota tablosu varsayılan worker tipini `m6i.large`, control plane/bootstrap tipini `m6i.xlarge` olarak verir; installer kaynak kodu (4.22 ve 5.0) ise HA kurulumda control plane ve worker için `m6i.xlarge` (yoksa `m5.xlarge`) kullanır. Kurs bu yüzden varsayılana **güvenmez**: her `install-config` dosyasında `type` açıkça yazılıdır.

### C.3 Ön kontrol betiğini çalıştırın (salt okunur)

```bash
source ~/ocp-install/aws-session.env
"$REPO_DIR/scripts/m17/aws-preflight.sh" --help
"$REPO_DIR/scripts/m17/aws-preflight.sh" \
  --region "$AWS_REGION" \
  --base-domain "$BASE_DOMAIN" \
  --cluster-name "$CLUSTER_NAME" \
  --control-plane-type m6i.xlarge \
  --compute-type m6i.xlarge \
  --control-plane-replicas 3 \
  --compute-replicas 3
```

Küçük varyantı planlıyorsanız worker ayarlarını ve AZ sayısını değiştirin:

```bash
"$REPO_DIR/scripts/m17/aws-preflight.sh" \
  --region "$AWS_REGION" \
  --base-domain "$BASE_DOMAIN" \
  --cluster-name "$CLUSTER_NAME" \
  --control-plane-type m6i.xlarge \
  --compute-type m6i.large \
  --control-plane-replicas 3 \
  --compute-replicas 2 \
  --zones 1
```

- `--region`, `--base-domain`: Zorunlu. Betik bölgenin etkin olduğunu, Route 53'te bu adda **public** zone bulunduğunu ve genel NS kayıtlarının bu zone'la eşleştiğini kontrol eder.
- `--cluster-name`: Zone'da aynı adlı eski bir cluster'dan kalan kayıt olmadığını kontrol eder.
- `--control-plane-type`, `--compute-type`, `--*-replicas`: vCPU ihtiyacını hesaplamak ve tiplerin bölgede sunulduğunu kontrol etmek için. `install-config` dosyanızla aynı değerleri verin.
- `--zones N`: Kaç AZ kullanılacağı (NAT gateway ve EIP sayısı). Verilmezse bölgedeki AZ sayısı alınır.
- `--pull-secret`, `--ssh-key`: Bu dosyaları Faz D'de hazırlayacaksınız; Faz F.0'da betiği bu seçeneklerle tekrar çalıştırırsınız.
- `--show-account`: Hesap kimliğini maskesiz yazar. Kanıt kaydederken **kullanmayın**.

**Örnek çıktı (kısaltılmış, betiğin çıktı biçiminde):**

```text
== 2. Identity ==
PASS  credentials work: arn:aws:iam::********1234:user/ocp-installer

== 3. Region eu-central-1 ==
PASS  region eu-central-1 is enabled for this account
INFO  available zones (3): eu-central-1a eu-central-1b eu-central-1c

== 6. Service Quotas in eu-central-1 ==
PASS  quota running on-demand standard instances (vCPU): 64, used 0, free 64, need 28
FAIL  quota Elastic IP addresses: 5, used 3, free 2 < 3 needed

aws-preflight: 14 passed, 1 warnings, 1 failed
```

Beklenen: `failed` sayısı **0**. `WARN` satırlarını okuyun (ör. bir kota kodunun beklenen adla dönmemesi). Yukarıdaki örnekte EIP kotası yetmiyor: ya kullanılmayan EIP'leri bırakırsınız, ya küçük varyanta (`--zones 1`) geçersiniz, ya da C.4'teki gibi artış istersiniz.

> **İpucu:** Bir instance tipinin AZ düzeyinde sunulduğunu da görmek isterseniz:
>
> ```bash
> aws ec2 describe-instance-type-offerings --location-type availability-zone \
>   --filters Name=instance-type,Values=m6i.xlarge --region "$AWS_REGION" \
>   --query 'InstanceTypeOfferings[].Location' --output text
> ```

### C.4 Gerekirse kota artışı isteyin

**Console:** **Service Quotas** → **AWS services** → ilgili hizmet (ör. **Amazon Elastic Compute Cloud (Amazon EC2)**) → kota → **Request increase at account-level**.

**AWS CLI ile (ör. EIP kotasını 10'a çıkarmak):**

```bash
aws service-quotas request-service-quota-increase \
  --service-code ec2 --quota-code L-0263D0A3 --desired-value 10 --region "$AWS_REGION"
```

- `--service-code ec2 --quota-code L-0263D0A3`: Betikte kullanılan EIP kota kodu. vCPU kotası `L-1216C47A`, VPC kotası `vpc`/`L-F678F1CE`'dir. Kodları kendi hesabınızda `aws service-quotas list-service-quotas --service-code ec2` ile doğrulayın.
- `--desired-value`: İstenen yeni üst sınır.

> **Not:** Kota artışı kendi başına kaynak oluşturmaz, ama daha büyük harcamanın önünü açar. Kurs kuralı gereği artış talebini onay kaydına ("C" satırı) yazın. Talebin ne kadar sürede sonuçlandığı AWS'ye bağlıdır; kurulum gününe bırakmayın.

### Doğrulama (Faz C)

- [ ] Bölge seçildi ve `aws-session.env` içinde.
- [ ] `aws-preflight.sh` çıktısında `0 failed` (pull secret ve SSH anahtarı kontrolleri henüz atlanmış olabilir).
- [ ] Seçilen varyantın vCPU ve EIP ihtiyacı not edildi.

---

## Faz D — İş istasyonu hazırlığı

**Amaç:** Kurulum programını, `oc`'u ve (gerekirse) `ccoctl`'u sabitlenmiş sürümden indirip doğrulamak; pull secret'ı ve SSH anahtarını güvenli biçimde hazırlamak.

### D.1 Hangi iş istasyonu

- **crc-host (önerilen, kursun prova ortamı):** RHEL 10.3, Google Cloud VM'i. Kurulum ve imha süresince **açık kalmalıdır**; GCP tarafında da ücret işler (ENV-01 rehberi). SSH bağlantınız koparsa kurulum yarıda kalmasın diye komutu `tmux` içinde çalıştırın (Faz F.1).
- **Başka bir Linux makinesi:** Aynı adımlar.
- **macOS:** `openshift-install` için doküman Linux veya macOS bilgisayarı kabul eder; ama `ccoctl` yalnızca Linux'ta çalışır ve kursun betikleri Linux'ta denenmek üzere yazıldı. Bu rehber Linux'u varsayar.

Kurulum dizini (`INSTALL_DIR`) **imha bitene kadar** bu makinede kalır. Makineyi değiştirecekseniz dizini ve aynı sürüm `openshift-install`'ı birlikte taşımanız gerekir.

### D.2 `openshift-install`, `oc` ve `ccoctl`'u indirin ve doğrulayın

```bash
source ~/ocp-install/aws-session.env
mkdir -p ~/ocp-tools/"$OCP_VERSION" && cd ~/ocp-tools/"$OCP_VERSION"
BASE="https://mirror.openshift.com/pub/openshift-v4/clients/ocp/$OCP_VERSION"
curl -fL -O "$BASE/openshift-install-linux-$OCP_VERSION.tar.gz"
curl -fL -O "$BASE/openshift-client-linux-$OCP_VERSION.tar.gz"
curl -fL -O "$BASE/ccoctl-linux-$OCP_VERSION.tar.gz"
curl -fL -O "$BASE/sha256sum.txt"
curl -fL -O "$BASE/release.txt"
sha256sum --ignore-missing -c sha256sum.txt
```

- `BASE=…`: Red Hat'in istemci aynası; resmî giriş sayfası `https://console.redhat.com/openshift/install` da aynı dosyalara yönlendirir. Bu rehberde sabitlenen sürümler `5.0.3` ve `4.22.24`'tür.
- `curl -fL -O`: `-f` sunucu hata verirse yanlış dosya kaydetmez, `-L` yönlendirmeyi izler, `-O` adresteki adla kaydeder.
- `ccoctl-linux-…`: Yalnızca STS varyantında (Faz E.4) gerekir; şimdi indirmek, sürümlerin karışmasını önler. Doküman `ccoctl`'u release image'dan çıkarmayı da anlatır; aynadaki arşiv aynı sürümün yapısıdır.
- `sha256sum --ignore-missing -c sha256sum.txt`: İndirdiğiniz her dosyanın özetini aynadaki listeyle karşılaştırır.

**Örnek çıktı (son komut):**

```text
ccoctl-linux-5.0.3.tar.gz: OK
openshift-client-linux-5.0.3.tar.gz: OK
openshift-install-linux-5.0.3.tar.gz: OK
```

> **Uyarı:** `FAILED` görürseniz arşivi açmayın; silip yeniden indirin.

Arşivleri açın:

```bash
tar -xzf "openshift-install-linux-$OCP_VERSION.tar.gz" openshift-install
tar -xzf "openshift-client-linux-$OCP_VERSION.tar.gz" oc kubectl
tar -xzf "ccoctl-linux-$OCP_VERSION.tar.gz" ccoctl
hash -r
openshift-install version
oc version --client
ccoctl --help | head -n 5
```

- `tar -xzf ARŞİV dosya…`: Yalnızca adı verilen programları çıkarır.
- `hash -r`: Kabuğun eski program yollarını unutmasını sağlar; `PATH`'teki bu dizin artık önce bulunur.
- `openshift-install version`: Sürümü ve **kuracağı release image'ı** yazar (M16, LAB-16-02).

**Örnek çıktı (`openshift-install version`):**

```text
openshift-install 5.0.3
built from commit 0123456789abcdef0123456789abcdef01234567
release image quay.io/openshift-release-dev/ocp-release@sha256:<digest>
release architecture amd64
```

> **Not — Arşiv seçimi:** Aynada ayrıca `-rhel8-` / `-rhel9-` adlı `oc` ve `ccoctl` varyantları vardır. Kurs bütün ortam rehberlerinde **genel** arşivleri (`openshift-install-linux-<sürüm>.tar.gz`, `openshift-client-linux-<sürüm>.tar.gz`, `ccoctl-linux-<sürüm>.tar.gz`) kullanır; bir rehber özellikle gerektirmedikçe varyant kullanılmaz. Genel `ccoctl` arşivi `-rhel8-` arşiviyle aynı dosyadır (SHA-256 özetleri eşit, `sha256sum.txt`, 2026-12-08); genel `oc` arşivi iki varyanttan da farklı bir yapıdır. Genel arşivlerin RHEL 10.3 iş istasyonunda çalıştığı ilk gerçek kurulumda gözlenecek; sorun çıkarsa `field-notes.md`'ye yazın.

### D.3 Pull secret

1. Red Hat hesabınızla `https://console.redhat.com/openshift/install/pull-secret` sayfasından pull secret'ı indirin veya kopyalayın (sayfa giriş gerektirdiği için düğme adları doğrulanmadı).
2. Repo dışında, yalnızca sizin okuyabileceğiniz bir yere koyun:

```bash
mkdir -p ~/.secrets/ocp && chmod 700 ~/.secrets ~/.secrets/ocp
mv ~/Downloads/pull-secret.txt ~/.secrets/ocp/pull-secret.json
chmod 600 ~/.secrets/ocp/pull-secret.json
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(sorted(d["auths"]))' ~/.secrets/ocp/pull-secret.json
```

- `chmod 700` / `chmod 600`: Dizine ve dosyaya yalnızca siz erişebilirsiniz.
- `mv …`: İndirdiğiniz dosyanın adı ve yeri farklı olabilir; kendi yolunuzu yazın. Dosyayı uzak makineye (crc-host) taşıyorsanız `scp` ile doğrudan hedef dizine kopyalayın ve kaynak kopyayı silin.
- `python3 -c …`: Dosyanın geçerli JSON olduğunu kontrol eder ve **yalnızca kayıt defteri adlarını** yazar; gizli içeriği göstermez.

**Örnek çıktı:**

```text
['cloud.openshift.com', 'quay.io', 'registry.connect.redhat.com', 'registry.redhat.io']
```

> **Uyarı — Pull secret kuralları:** Dosya modu `600` olur; hiçbir git reposunun içine konmaz (repo `.gitignore`'u `pull-secret*` adını engeller, ama dosyayı repo içine koymamak sizin işinizdir); `cat` ile ekrana, kayıt altına alınan bir terminale veya ekran görüntüsüne düşürülmez; başkasıyla paylaşılmaz. Sızdığını düşünürseniz Red Hat hesabınızdan yenileyin.

### D.4 SSH anahtarı ve `ssh-agent`

Kurulum başarısız olduğunda `openshift-install gather bootstrap` ile log toplamak ve node'lara `core` kullanıcısıyla bağlanmak için kuruluma bir **SSH açık anahtarı** verilir (`ssh-agent-using.adoc`). Bu kurulum için ayrı bir anahtar oluşturun:

```bash
ssh-keygen -t ed25519 -N '' -f ~/.ssh/ocp-aws
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/ocp-aws
ssh-add -l
```

- `ssh-keygen -t ed25519 -N '' -f ~/.ssh/ocp-aws`: Parolasız bir ed25519 anahtar çifti üretir: özel anahtar `~/.ssh/ocp-aws`, açık anahtar `~/.ssh/ocp-aws.pub`. (FIPS kipinde kurulacak cluster'lar için doküman ed25519 yerine `rsa` veya `ecdsa` ister; kurs FIPS kullanmaz.)
- `eval "$(ssh-agent -s)"`: Bu oturum için `ssh-agent`'ı başlatır.
- `ssh-add`: Özel anahtarı agent'a ekler; `gather bootstrap` bunu ister.
- `ssh-add -l`: Agent'taki anahtarların parmak izini listeler.

`install-config.yaml`'a yalnızca `.pub` dosyasının içeriği girer. Özel anahtar hiçbir yere kopyalanmaz.

### Doğrulama (Faz D)

```bash
source ~/ocp-install/aws-session.env
command -v openshift-install oc ccoctl aws dig python3
openshift-install version | head -n 1
stat -c '%a %n' ~/.secrets/ocp/pull-secret.json ~/.aws/credentials
```

**Örnek çıktı:**

```text
/home/kullanici/ocp-tools/5.0.3/openshift-install
/home/kullanici/ocp-tools/5.0.3/oc
/home/kullanici/ocp-tools/5.0.3/ccoctl
/home/kullanici/.local/bin/aws
/usr/bin/dig
/usr/bin/python3
openshift-install 5.0.3
600 /home/kullanici/.secrets/ocp/pull-secret.json
600 /home/kullanici/.aws/credentials
```

Beklenen: üç OpenShift aracı `~/ocp-tools/<sürüm>/` altından geliyor; sürüm `OCP_VERSION` ile aynı; iki gizli dosyanın modu `600`.

---

## Faz E — `install-config.yaml` seçimi ve hazırlığı

**Amaç:** Kursun hazır `install-config` dosyalarından birini seçmek, yer tutucuları doldurmak, yedeklemek ve isteğe bağlı olarak STS için kimlik kaynaklarını hazırlamak.

### E.1 Varyantı seçin

Dosyalar: [`modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-05/`](../../modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-05/)

| Dosya | Topoloji | Instance tipleri | AZ | Kimlik bilgisi kipi | Kurs kullanımı |
|---|---|---|---|---|---|
| `install-config.aws-default.yaml` | 3 control plane + 3 worker | `m6i.xlarge` / `m6i.xlarge` | Bölgedeki tüm AZ'ler | Varsayılan (CCO önce mint'i dener; yetmezse passthrough) | LAB-17-05/06 ana yol |
| `install-config.aws-small.yaml` | 3 control plane + 2 worker | `m6i.xlarge` / `m6i.large` | **Tek AZ** (`<AWS_ZONE>`) | Varsayılan | Bütçesi dar oturumlar. **AZ yedekliliği yoktur**; üretim düzeni değildir |
| `install-config.aws-sts.yaml` | Default ile aynı | Default ile aynı | Tüm AZ'ler | `credentialsMode: Manual` + STS (`ccoctl`) | İsteğe bağlı; cluster içinde uzun ömürlü anahtar kalmaz |
| `install-config.aws-existing-vpc.yaml`, `install-config.aws-private.yaml` | — | — | — | — | Yalnızca karşılaştırma (LAB-17-10); bu rehberle kurulmaz |

Hepsinde ortak: `apiVersion: v1`, `networkType: OVNKubernetes`, `machineNetwork` `10.0.0.0/16`, `publish: External`, `platform.aws.userTags` (`course`, `owner`, `expires`) ve `propagateUserTags: true` (cluster'ın sonradan oluşturduğu birimler ve yük dengeleyiciler de etiketlenir).

> **Not:** `openshift-install create install-config` komutu soruları sorarak etkileşimli bir dosya da üretir, ama instance tiplerini açıkça yazmaz. Kurs bu yüzden hazır dosyaları kullanır. (5.0'da etkileşimli yol için iş istasyonundan `ec2.us-east-1.amazonaws.com:443` adresine çıkış gerekir.)

### E.2 Kurulum dizinini hazırlayın ve yer tutucuları doldurun

```bash
source ~/ocp-install/aws-session.env
VARIANT=default
mkdir -p "$INSTALL_DIR" && chmod 700 "$INSTALL_DIR"
ls -A "$INSTALL_DIR"
cp "$REPO_DIR/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-05/install-config.aws-$VARIANT.yaml" \
  "$INSTALL_DIR/install-config.yaml"
```

- `VARIANT`: `default`, `small` veya `sts`.
- `ls -A`: Dizin **boş** olmalıdır. Önceki bir kurulumdan kalan dosyalar (özellikle `metadata.json`, `.openshift_install_state.json`) varsa durun: o cluster imha edildi mi, Faz I'yı kontrol edin.

Basit yer tutucuları `sed` ile doldurun:

```bash
sed -i \
  -e "s|<BASE_DOMAIN>|$BASE_DOMAIN|g" \
  -e "s|<CLUSTER_NAME>|$CLUSTER_NAME|g" \
  -e "s|<AWS_REGION>|$AWS_REGION|g" \
  -e "s|<OWNER_TAG>|$OWNER_TAG|g" \
  -e "s|<EXPIRY_DATE>|$EXPIRY_DATE|g" \
  "$INSTALL_DIR/install-config.yaml"
```

Küçük varyantta ayrıca AZ'yi yazın (ör. bölgenin `a` AZ'si; Faz C'deki betik çıktısında listelenen bir AZ olmalı):

```bash
sed -i -e "s|<AWS_ZONE>|${AWS_REGION}a|g" "$INSTALL_DIR/install-config.yaml"
```

Pull secret ve SSH açık anahtarını, içeriklerini ekrana basmadan yerleştirin:

```bash
python3 - "$INSTALL_DIR/install-config.yaml" ~/.secrets/ocp/pull-secret.json ~/.ssh/ocp-aws.pub <<'EOF'
# Replace <PULL_SECRET_JSON> and <SSH_PUBLIC_KEY> without printing secrets.
import json
import pathlib
import sys

cfg, pull_secret, ssh_key = (pathlib.Path(p) for p in sys.argv[1:4])
text = cfg.read_text()
compact = json.dumps(json.loads(pull_secret.read_text()), separators=(",", ":"))
text = text.replace("<PULL_SECRET_JSON>", compact)
text = text.replace("<SSH_PUBLIC_KEY>", ssh_key.read_text().strip())
cfg.write_text(text)
print("placeholders replaced")
EOF
chmod 600 "$INSTALL_DIR/install-config.yaml"
```

- Pull secret JSON tek satıra sıkıştırılır ve dosyadaki tek tırnaklı `pullSecret: '…'` alanına girer.
- Değiştirme işi `sed` yerine Python'la yapılır, çünkü pull secret içindeki `/`, `+`, `&` gibi karakterler `sed` ifadesini bozabilir.
- `chmod 600`: Dosya artık pull secret içerir.

### E.3 Kontrol edin ve yedekleyin

```bash
grep -nE '<[A-Z_]+>' "$INSTALL_DIR/install-config.yaml" || echo "no placeholders left"
grep -nE '^ *(type|replicas|region|baseDomain|name|credentialsMode|publish):' "$INSTALL_DIR/install-config.yaml"
cp "$INSTALL_DIR/install-config.yaml" ~/ocp-install/install-config.$CLUSTER_NAME.backup.yaml
chmod 600 ~/ocp-install/install-config.$CLUSTER_NAME.backup.yaml
```

- İlk komut: Doldurulmamış `<…>` yer tutucusu kalmadıysa `no placeholders left` yazar.
- İkinci komut: Önemli alanları gözle kontrol etmeniz içindir. **`grep` ile pull secret satırını ekrana basmayın.**
- `cp …backup.yaml`: Installer, `install-config.yaml`'ı **tüketir** (okuyup siler). Yedek, aynı cluster'ı yeniden kurmak veya karşılaştırmak içindir; pull secret içerdiği için modu `600` ve yeri repo dışıdır.

**Örnek çıktı (ikinci komut, default varyant):**

```text
2:baseDomain: aws.example.com
4:  name: ocp
6:  name: master
9:  replicas: 3
12:      type: m6i.xlarge
17:    replicas: 3
20:        type: m6i.xlarge
33:    region: eu-central-1
46:publish: External
```

(Satır numaraları dosyanın yorum satırlarına göre farklıdır; örnektir.)

> **İpucu — Kurmadan incelemek:** Yedeğin bir kopyasını ayrı bir dizinde `openshift-install create manifests --dir <kopya-dizin>` ile işleyip oluşan manifestleri (ör. Machine/MachineSet tanımlarındaki instance tipleri ve AZ'ler) inceleyebilirsiniz. Bu adım bulut kaynağı oluşturmaz ama AWS API'sine okuma sorguları yapar. İnceleme bitince kopya dizini silin; pull secret içerir. (LAB-17-05 bu adımı ayrıntılı işler.)

### E.4 (Yalnızca `sts` varyantı) Kısa ömürlü kimlik bilgisi kaynaklarını hazırlayın

CCO kipleri (`cco-mode-about.adoc`): **mint** (yönetici kimliğinden her bileşen için ayrı, dar yetkili kimlik üretir), **passthrough** (sizin kimliğinizi bileşenlere aynen verir), **manual + uzun ömürlü** ve **manual + kısa ömürlü (STS)**. AWS dört kipi de destekler. `credentialsMode` boş bırakılırsa CCO varsayılan davranışında önce mint'i dener.

STS kipinde bileşenler, `ccoctl`'un sizin hesabınızda oluşturduğu IAM rollerini kısa ömürlü token'larla üstlenir; cluster içinde uzun ömürlü anahtar saklanmaz.

> **Uyarı — Ek ücretli ve kalıcı kaynaklar:** `ccoctl aws create-all` bir IAM OIDC kimlik sağlayıcısı, OIDC belgeleri için bir **S3 bucket'ı** ve her bileşen için bir IAM rolü oluşturur. `--create-private-s3-bucket` verilmezse OIDC belgeleri **herkese açık** bir S3 bucket'ında tutulur; verilirse bucket özel olur ama `ccoctl` ayrıca herkese açık bir **CloudFront dağıtımı** oluşturur (`cco-ccoctl-creating-at-once.adoc`) — o da ücretli bir kaynaktır. Bu kaynakları `openshift-install destroy cluster` **silmez**; Faz I.4'teki `ccoctl aws delete` ile ayrıca silmeniz gerekir.

`--name` değeri bucket adının parçası olduğu ve S3 bucket adları dünya genelinde benzersiz olduğu için tarihli, size özgü bir ad seçin ve oturum dosyanıza kaydedin (silmek için aynı ad gerekir):

```bash
source ~/ocp-install/aws-session.env
echo "export CCOCTL_NAME=${CLUSTER_NAME}-${OWNER_TAG}-$(date +%Y%m%d)" >> ~/ocp-install/aws-session.env
source ~/ocp-install/aws-session.env
cd ~/ocp-install
RELEASE_IMAGE=$(openshift-install version | awk '/release image/ {print $3}')
oc adm release extract \
  --from="$RELEASE_IMAGE" \
  --credentials-requests \
  --included \
  --install-config="$INSTALL_DIR/install-config.yaml" \
  --to=credrequests
ccoctl aws create-all \
  --name="$CCOCTL_NAME" \
  --region="$AWS_REGION" \
  --credentials-requests-dir=credrequests \
  --output-dir=ccoctl-output
```

- `CCOCTL_NAME`: Komut çalıştığı anki tarihle oturum dosyasına sabitlenir. S3 bucket adları küçük harf ister; `CLUSTER_NAME` ve `OWNER_TAG` küçük harf ve tire dışında karakter içermemelidir. Adın uzunluk sınırı bu rehberde doğrulanmadı; kısa tutun.
- `RELEASE_IMAGE=…`: Installer'ın kuracağı release image adresi.
- `oc adm release extract --credentials-requests --included --install-config=…`: Yalnızca bu yapılandırmanın gerektirdiği bileşenlerin `CredentialsRequest` nesnelerini `credrequests/` dizinine çıkarır. Belgedeki örnek `-a` (kayıt defteri kimliği) seçeneği kullanmaz; `-a` yalnızca `ccoctl`'u release image'dan çıkarırken gerekir (`cco-ccoctl-configuring.adoc`). Bu rehberde `ccoctl` aynadan indirildiği için gerekmez.
- `ccoctl aws create-all`: OIDC sağlayıcısını, bucket'ı, rolleri oluşturur; cluster'a verilecek manifestleri ve hizmet hesabı imzalama anahtarını `ccoctl-output/` altına yazar. Kurumsal gereklilik için `--create-private-s3-bucket` ve `--permissions-boundary-arn` seçenekleri vardır (`cco-ccoctl-creating-at-once.adoc`).

Ardından manifestleri üretip `ccoctl` çıktısını ekleyin:

```bash
openshift-install create manifests --dir "$INSTALL_DIR"
cp ~/ocp-install/ccoctl-output/manifests/* "$INSTALL_DIR/manifests/"
cp -a ~/ocp-install/ccoctl-output/tls "$INSTALL_DIR/"
```

> **Uyarı:** `ccoctl-output/` hizmet hesabı imzalama **özel anahtarını** içerir. Repo dışında kalır; cluster imha edilince silinir (Faz I.8).

### Doğrulama (Faz E)

- [ ] `$INSTALL_DIR/install-config.yaml` var, modu `600`, `<…>` yer tutucusu yok, `type` alanları açıkça yazılı.
- [ ] Yedek `~/ocp-install/install-config.<cluster>.backup.yaml` olarak repo dışında.
- [ ] (STS) `credentialsMode: Manual`; `$INSTALL_DIR/manifests/` içinde `ccoctl` manifestleri ve `$INSTALL_DIR/tls/` var; `CCOCTL_NAME` oturum dosyasında.

---

## Faz F — Kurulum

**Amaç:** Cluster'ı kurmak, ilerlemeyi izlemek, `kubeadmin` bilgilerini güvenle ele almak.

> **Uyarı — Ücret burada başlar ve kurulum yarıda kalsa da sürer:** `openshift-install create cluster` onlarca ücretli AWS kaynağı oluşturur. Kurulum başarısız olsa bile oluşturulan kaynaklar **kendiliğinden silinmez**; kurulum dosyalarını silmek de cluster'ı silmez (`installation-obtaining-installer.adoc`). Her durumda Faz I'daki `destroy cluster` adımına gidersiniz. Komutu, ardından imha için de zamanınız yoksa başlatmayın.

### F.0 Son kontrol (kapı)

```bash
source ~/ocp-install/aws-session.env
"$REPO_DIR/scripts/m17/aws-preflight.sh" \
  --region "$AWS_REGION" \
  --base-domain "$BASE_DOMAIN" \
  --cluster-name "$CLUSTER_NAME" \
  --control-plane-type m6i.xlarge \
  --compute-type m6i.xlarge \
  --control-plane-replicas 3 \
  --compute-replicas 3 \
  --pull-secret ~/.secrets/ocp/pull-secret.json \
  --ssh-key ~/.ssh/ocp-aws.pub
```

(Küçük varyantta `--compute-type m6i.large --compute-replicas 2 --zones 1`.)

Başlatmadan önce **hepsi** evet olmalı:

- [ ] Onay kaydında "F" işaretli; bugünkü oturumun tahmini maliyeti onaylı tutarın içinde.
- [ ] Önünüzde kurulum + lab + imha için yeterli kesintisiz zaman var (kurulum süresi doğrulanmadı; dokümandaki örnek çıktı 36 dakika gösteriyor).
- [ ] Preflight `0 failed`.
- [ ] İş istasyonu (crc-host) imha bitene kadar açık kalacak.
- [ ] Takvim hatırlatmaları kurulu.

### F.1 `tmux` oturumu açın

```bash
tmux new -s ocp-aws
```

- `tmux new -s ocp-aws`: Adı `ocp-aws` olan bir terminal oturumu açar. SSH bağlantınız koparsa kurulum durmaz; yeniden bağlanıp `tmux attach -t ocp-aws` ile dönersiniz. `tmux` yoksa `sudo dnf -y install tmux` (paket kurulumu için onayınızı verin).
- `tmux` içinde yeniden `source ~/ocp-install/aws-session.env` ve `ssh-agent` adımlarını (D.4) uygulayın.

### F.2 Kurulumu başlatın

```bash
source ~/ocp-install/aws-session.env
eval "$(ssh-agent -s)" && ssh-add ~/.ssh/ocp-aws
date -u +"start %Y-%m-%dT%H:%M:%SZ" | tee -a ~/ocp-install/aws-timeline.txt
openshift-install create cluster --dir "$INSTALL_DIR" --log-level=info
```

- `date … | tee -a aws-timeline.txt`: Başlangıç saatini repo dışındaki bir zaman çizelgesine yazar; maliyet ve süre ölçümü için.
- `openshift-install create cluster --dir … --log-level=info`: Kurulumu başlatır. `--dir` `install-config.yaml`'ın bulunduğu dizindir; `--log-level` `debug`, `warn` veya `error` da olabilir. Doküman bu komutun **yalnızca bir kez**, ilk kurulumda çalıştırılabileceğini söyler.

Komut çalışırken sırasıyla şunlar olur (M16'daki kurulum anatomisi): VPC, subnet, NAT, yük dengeleyiciler ve DNS kayıtları oluşturulur → bootstrap ve control plane makineleri açılır → control plane hazır olunca bootstrap silinir → Machine API worker'ları oluşturur → Operator'lar hazır olunca komut biter.

Komut bittiğinde terminalin son satırları şöyledir:

**Örnek çıktı (resmî dokümandaki örnekten uyarlanmıştır; değerler örnektir):**

```text
INFO Install complete!
INFO To access the cluster as the system:admin user when using 'oc', run 'export KUBECONFIG=/home/kullanici/ocp-install/aws/auth/kubeconfig'
INFO Access the OpenShift web-console here: https://console-openshift-console.apps.ocp.aws.example.com
INFO Login to the console with user: "kubeadmin", and password: "*****-*****-*****-*****"
INFO Time elapsed: 36m22s
```

Kurulum süresi: dokümandaki örnek `36m22s` gösterir; kendi ölçümünüz **doğrulanmadı** — `aws-timeline.txt` ve `field-notes.md`'ye yazın.

### F.3 İlerlemeyi izleyin

İkinci bir `tmux` penceresinde (`Ctrl-b c`):

```bash
source ~/ocp-install/aws-session.env
tail -f "$INSTALL_DIR/.openshift_install.log"
```

- `.openshift_install.log`: Installer'ın ayrıntılı logu; `--log-level` ne olursa olsun daha fazla ayrıntı içerir. Kurulum bittiğinde **`kubeadmin` parolası da bu dosyaya yazılır** (`installation-launching-installer.adoc`). Bu yüzden logu paylaşmadan önce maskeleyin.

İsterseniz AWS tarafında makinelerin oluştuğunu salt okunur bir sorguyla izleyin:

```bash
aws ec2 describe-instances --region "$AWS_REGION" \
  --filters "Name=tag:owner,Values=$OWNER_TAG" "Name=instance-state-name,Values=pending,running" \
  --query 'Reservations[].Instances[].[Tags[?Key==`Name`]|[0].Value,InstanceType,State.Name]' --output table
```

### F.4 Komut yarıda kesilirse

Komut zaman aşımına uğrarsa veya terminal kapanırsa, kurulum AWS'de sürüyor olabilir. Aynı dizinle beklemeye devam edin:

```bash
openshift-install wait-for bootstrap-complete --dir "$INSTALL_DIR" --log-level=info
openshift-install wait-for install-complete --dir "$INSTALL_DIR" --log-level=info
```

- `wait-for bootstrap-complete`: Bootstrap aşamasının bitmesini bekler.
- `wait-for install-complete`: Kurulumun tamamlanmasını bekler ve bitince erişim bilgisini yeniden yazar.

Kurulum gerçekten başarısız olduysa: [Faz J](#faz-j--sorun-giderme) ile log toplayın, sonra **Faz I ile imha edin**. Aynı dizinde `create cluster`'ı ikinci kez çalıştırmayın.

### F.5 Kurulum bitince: `kubeadmin` ve dosyalar

```bash
date -u +"installed %Y-%m-%dT%H:%M:%SZ" | tee -a ~/ocp-install/aws-timeline.txt
ls -la "$INSTALL_DIR" "$INSTALL_DIR/auth"
chmod 600 "$INSTALL_DIR/auth/kubeconfig" "$INSTALL_DIR/auth/kubeadmin-password" "$INSTALL_DIR/.openshift_install.log"
```

- `auth/kubeconfig`: `system:admin` olarak sınırsız erişim veren dosya.
- `auth/kubeadmin-password`: Web Console'daki geçici `kubeadmin` kullanıcısının parolası (cluster-admin).
- `metadata.json`: **İmha için zorunlu** — `infraID`, bölge ve cluster kimliğini içerir.
- `.openshift_install.log`: Parolayı da içeren log.

> **Uyarı — Kurulum dizinini silmeyin:** Doküman, installer programının ve oluşturduğu dosyaların cluster'ı silmek için **gerekli** olduğunu söyler. `INSTALL_DIR` ve bu sürümün `openshift-install` programı, Faz I bitene kadar yerinde kalır.

> **Not — `AdministratorAccess`'i kaldırmak:** Doküman, kurulumdan sonra `AdministratorAccess` ilkesinin kurulum kullanıcısından kaldırılabileceğini "isteğe bağlı" olarak belirtir. Kurs bunu **önermez**: `destroy cluster` aynı kimliği kullanır ve kısa ömürlü bir kurs cluster'ında imhanın sorunsuz çalışması önceliklidir. Kaldırırsanız imhadan önce geri ekleyin. Bunun yerine Faz I.7'de anahtarı devre dışı bırakırsınız.

### Doğrulama (Faz F)

```bash
export KUBECONFIG="$INSTALL_DIR/auth/kubeconfig"
oc get clusterversion
oc get nodes
oc get clusteroperators
```

- `oc get clusterversion`: `AVAILABLE` `True`, `PROGRESSING` `False` ve sürüm `OCP_VERSION` olmalı.
- `oc get nodes`: 3 control plane + 3 worker (küçük: 2 worker), hepsi `Ready`.
- `oc get clusteroperators`: Her satırda `AVAILABLE=True`, `PROGRESSING=False`, `DEGRADED=False`.

**Örnek çıktı (kısaltılmış):**

```text
NAME      VERSION   AVAILABLE   PROGRESSING   SINCE   STATUS
version   5.0.3     True        False         5m      Cluster version is 5.0.3
NAME                                         STATUS   ROLES                  AGE   VERSION
ip-10-0-12-34.eu-central-1.compute.internal  Ready    control-plane,master   40m   v1.36.6
ip-10-0-56-78.eu-central-1.compute.internal  Ready    worker                 25m   v1.36.6
```

---

## Faz G — Kurulum sonrası erişim

### G.1 `oc` ile `system:admin`

```bash
export KUBECONFIG="$INSTALL_DIR/auth/kubeconfig"
oc whoami
oc whoami --show-server
```

- `export KUBECONFIG=…`: `oc`'un bu cluster'ın kimlik dosyasını kullanmasını sağlar (`cli-logging-in-kubeadmin.adoc`). Bu değişken yalnızca o terminalde geçerlidir.
- `oc whoami`: `system:admin` yazmalıdır.
- `oc whoami --show-server`: API adresini yazar: `https://api.<CLUSTER_NAME>.<BASE_DOMAIN>:6443`.

### G.2 Web Console

```bash
oc whoami --show-console
```

Çıkan adresi tarayıcıda açın (`https://console-openshift-console.apps.<CLUSTER_NAME>.<BASE_DOMAIN>`). Kullanıcı adı `kubeadmin`, parola `auth/kubeadmin-password` dosyasındadır. Parolayı ekrana basmak yerine dosyadan panoya kopyalayın veya parola yöneticinize aktarın. Sertifika uyarısı görürseniz bu, cluster'ın kendi imzalı varsayılan sertifikasıdır (M14 kapsamı).

### G.3 `kubeadmin` ile `oc login` (alternatif)

```bash
oc login -u kubeadmin "$(oc whoami --show-server)"
```

- Parolayı sorar; komut satırına `-p` ile yazmayın (kabuk geçmişine düşer).
- Bu yol, `kubeconfig` dosyası olmayan ikinci bir makineden bağlanırken işe yarar.

### G.4 `kubeadmin` geçicidir

`kubeadmin` kurulumla gelen, cluster-admin yetkili **geçici** bir kullanıcıdır. Kalıcı kimlik için bir kimlik sağlayıcı (ör. htpasswd) eklemek ve `kubeadmin`'i kaldırmak **M10**'da (OpenShift Yönetimi), kurumsal kimlik sağlayıcılar ve acil durum erişimi **M31**'de anlatılır. Kısa ömürlü bir kurs cluster'ında `kubeadmin` dosyasının modunu `600` tutmanız ve kimseyle paylaşmamanız yeterlidir.

### G.5 AWS tarafına ilk bakış

```bash
INFRA_ID=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["infraID"])' "$INSTALL_DIR/metadata.json")
echo "$INFRA_ID"
aws ec2 describe-instances --region "$AWS_REGION" \
  --filters "Name=tag:kubernetes.io/cluster/$INFRA_ID,Values=owned" "Name=instance-state-name,Values=running" \
  --query 'length(Reservations[].Instances[])' --output text
oc get machines -n openshift-machine-api
```

- `INFRA_ID`: Bu kurulumun AWS etiketlerindeki kimliği. Faz I'da da kullanılır; oturum notunuza yazın.
- `describe-instances … length(...)`: Çalışan makine sayısı; `oc get nodes` ile aynı olmalı (bootstrap silindikten sonra).
- `oc get machines`: Aynı makinelerin cluster içindeki karşılıkları (Machine API). Ayrıntılı tur LAB-17-07'dedir.

### Doğrulama (Faz G)

- [ ] `oc whoami` → `system:admin`.
- [ ] Web Console'a `kubeadmin` ile girildi.
- [ ] AWS'deki çalışan makine sayısı node sayısıyla aynı.
- [ ] `INFRA_ID` oturum notunda.

---

## Faz H — Günlük çalışma disiplini

### H.1 Cluster bir VM gibi kapatılamaz

OpenShift Local'da (ENV-01) `crc stop` ile cluster'ı, sonra VM'i durdurursunuz. AWS'deki IPI cluster'ı ise tek bir makine değil, birbirine bağlı onlarca kaynaktır. Yalnızca EC2 makinelerini durdurmak:

| Kaynak | Makineler durunca |
|---|---|
| EC2 instance'ları | Saatlik makine ücreti durur |
| EBS birimleri | **Ücretlenmeye devam eder** |
| NAT gateway'ler | **Ücretlenmeye devam eder** |
| Yük dengeleyiciler | **Ücretlenmeye devam eder** |
| Elastic IP'ler / public IPv4 | **Ücretlenmeye devam eder** (boşta duran EIP dahil) |
| Route 53 zone'ları, S3 bucket'ları | **Ücretlenmeye devam eder** |

Ayrıca makineleri rastgele durdurmak cluster'ı bozabilir: sertifika döngüsü, etcd ve node onayları (CSR) belirli bir prosedür ister (H.3).

### H.2 Önerilen düzen: her oturum sonunda imha

| Zaman | İş |
|---|---|
| Oturumdan önceki gün | Faz F.0 kapısı; preflight; onay kaydı güncel |
| Oturum başı | Faz F (kurulum) — bu sırada M17 S5/S6 konuları |
| Oturum | Labların cluster gerektiren kısmı (LAB-17-06, LAB-17-07) |
| Oturum sonu | Faz I (imha + tarama) — bu sırada M17 S8/S9 konuları |
| Ertesi gün | Faz I.6 fatura kontrolü (ücretler gecikmeli yansır) |

**Kural:** Gün sonunda cluster ya imha edilmiş ya da H.3'teki onaylı bir hazırda bekletme planındadır. "Yarın devam ederim" diye açık bırakılmaz.

> **İpucu:** Kurulum bir saate yakın sürdüğü için ertesi gün yeniden kurmak pahalı görünebilir; ama bir gece açık kalan cluster'ın maliyeti genellikle bir kurulum süresinin maliyetini aşar. Pricing Calculator'daki "unutulursa günlük" sayınızla karşılaştırın.

### H.3 Hazırda bekletme (hibernation) — yalnızca onaylı çok günlü planlarda

OpenShift dokümanı (`backup_and_restore/hibernating-cluster.adoc`, enterprise-5.0; aynı bölüm enterprise-4.22'de de var) bir cluster'ı silmeden **en çok 90 gün** hazırda bekletmeyi destekler. Koşulları:

- Cluster kurulduktan sonra **en az 24 saat** beklenir (ilk sertifika döngüsü tamamlanmalı). Daha önce kapatmanız gerekiyorsa doküman ayrı bir Red Hat blog yazısındaki geçici çözüme yönlendirir; kurs bunu kullanmaz.
- Önce bir **etcd yedeği** alınır (M19, M35; doküman: "Backing up etcd").
- **Bütün** node'lar birlikte durdurulur; yalnızca bazılarını durdurmak desteklenmez.
- Durdurmadan önce `oc get nodes` (hepsi `Ready`), `oc get clusteroperators` (hepsi `AVAILABLE=True`, `PROGRESSING=False`, `DEGRADED=False`) ve `oc get mcp` (`UPDATING=False`, `DEGRADED=False`) sağlıklı olmalıdır.
- Makineler **bulutun kendi araçlarıyla** durdurulur ve başlatılır. Bir bastion VM kullanıyorsanız onu durdurmazsınız.
- Başlattıktan sonra yaklaşık 5 dakika beklenir, bekleyen **CSR'ler** (`oc get csr`) incelenip geçerli olanlar `oc adm certificate approve <csr_adı>` ile onaylanır; cluster'ın hazır olması **45 dakikaya** kadar sürebilir.

Bu, kursun tek günlük oturum düzeninde **uygulanamaz** (24 saat kuralı). Çok günlü bir AWS lab bloğu (ör. M19/M32 AWS alt labları) planlanırsa ve onay kaydında "H3" işaretliyse, AWS'de makineleri bulma ve durdurma/başlatma şöyle yapılır:

```bash
source ~/ocp-install/aws-session.env
INFRA_ID=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["infraID"])' "$INSTALL_DIR/metadata.json")
IDS=$(aws ec2 describe-instances --region "$AWS_REGION" \
  --filters "Name=tag:kubernetes.io/cluster/$INFRA_ID,Values=owned" "Name=instance-state-name,Values=running" \
  --query 'Reservations[].Instances[].InstanceId' --output text)
echo "$IDS"
aws ec2 stop-instances --region "$AWS_REGION" --instance-ids $IDS
```

- `IDS=…`: Bu cluster'a ait çalışan bütün makinelerin kimlikleri. Listeyi okuyun; sayı node sayısıyla aynı olmalı.
- `aws ec2 stop-instances`: Makineleri durdurur. `$IDS` bilerek tırnaksız yazılmıştır: her kimlik ayrı bir argüman olmalıdır.

Başlatmak için aynı kimliklerle `aws ec2 start-instances --region "$AWS_REGION" --instance-ids $IDS`, ardından yukarıdaki CSR adımları.

> **Uyarı:** Hazırda bekletme sırasında H.1 tablosundaki kaynakların çoğu ücretlenmeye devam eder; yalnızca makine ücreti durur. Etcd yedeği olmadan başlatma başarısız olursa cluster'ı kurtaramayabilirsiniz. Cluster'da tanımlı bir `MachineHealthCheck`'in durdurulmuş makinelere nasıl tepki vereceği bu rehberde **doğrulanmadı**. Bu bölüm hiçbir zaman çalıştırılmadı.

### H.4 Son tarih kontrolü

Her oturum başında, hesapta süresi geçmiş etiketli kaynak kalmadığını kontrol edin:

```bash
aws resourcegroupstaggingapi get-resources --region "$AWS_REGION" \
  --tag-filters Key=course,Values=openshift-m17 \
  --query 'ResourceTagMappingList[].[ResourceARN,Tags[?Key==`expires`]|[0].Value]' --output text
```

- `get-resources --tag-filters Key=course,…`: Kursun `install-config` dosyalarının eklediği `course` etiketini taşıyan bütün kaynakları ve `expires` değerlerini listeler. Boş çıktı beklenir (açık cluster yoksa).

---

## Faz I — İmha, yetim kaynak taraması ve sıfır fatura doğrulaması

**Amaç:** Cluster'ı ve bütün yan kaynaklarını silmek, hiçbir şey kalmadığını kanıtlamak.

> **Uyarı — Geri alınamaz:** `openshift-install destroy cluster` cluster'ı, içindeki bütün verileri (PVC'ler dahil), makineleri, ağları ve DNS kayıtlarını siler. Geri dönüş yoktur. Saklamak istediğiniz bir kanıt varsa (temizlenmiş çıktılar, ekran görüntüleri) **önce** onu alın.

### I.1 İmhadan önce: tarama bilgisini ayrı bir dizine kopyalayın

Installer kaynak koduna göre (`openshift/installer`, release-5.0, `cmd/openshift-install/destroy.go` ve `pkg/asset/targets/targets.go`) başarılı bir `destroy cluster`, kurulum dizinindeki `metadata.json`, `auth/kubeconfig`, `auth/kubeadmin-password` dosyalarını ve durum dosyasını (`.openshift_install_state.json`) da siler. Yetim taraması `metadata.json`'a ihtiyaç duyduğu için onu **önce** ayrı bir dizine kopyalayın:

```bash
source ~/ocp-install/aws-session.env
mkdir -p ~/ocp-install/aws-scan && chmod 700 ~/ocp-install/aws-scan
cp "$INSTALL_DIR/metadata.json" ~/ocp-install/aws-scan/
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d["infraID"], d["clusterID"], d["aws"]["region"])' ~/ocp-install/aws-scan/metadata.json
```

- `metadata.json` gizli anahtar içermez ama hesabınızdaki kaynakları tanımlar; repo dışında kalır.
- Son komut `infraID`, `clusterID` ve bölgeyi yazar; oturum notunuza ekleyin.

`.openshift_install.log` dosyası imhadan sonra kurulum dizininde kalır ve `kubeadmin` parolasını hâlâ içerir; I.8'de silinir.

### I.2 Cluster'ı imha edin

```bash
date -u +"destroy-start %Y-%m-%dT%H:%M:%SZ" | tee -a ~/ocp-install/aws-timeline.txt
openshift-install destroy cluster --dir "$INSTALL_DIR" --log-level=info
date -u +"destroy-end %Y-%m-%dT%H:%M:%SZ" | tee -a ~/ocp-install/aws-timeline.txt
```

- `--dir`: Kurulumda kullandığınız **aynı** dizin; installer bu dizindeki `metadata.json` olmadan neyi sileceğini bilemez.
- Aynı `OCP_VERSION` araç dizini `PATH`'te olmalıdır (oturum dosyası bunu sağlar).
- Resmî modüldeki (`installation-uninstall-clouds.adoc`) "komutu üç kereye kadar çalıştırmanız gerekebilir" notu yalnızca IBM Power Virtual Server için geçer; AWS için böyle bir sayı verilmez. Hata verirse aynı komutu aynı dizinle yeniden çalıştırın ve I.3'teki taramayı yapın.
- İmha süresi bu rehberde ölçülmedi; zaman çizelgesine yazın.

**Örnek çıktı (son satırlar; installer kaynak kodundaki iletiye göre):**

```text
INFO Uninstallation complete!
INFO Time elapsed: ...
```

> **Not:** `metadata.json` zaten silinmiş bir dizinde `destroy cluster`'ı yeniden çalıştırmak hata verir. Kalıntı temizliği için I.3'teki taramayı ve gerekirse AWS konsolunu kullanırsınız.

### I.3 Yetim kaynak taraması

```bash
"$REPO_DIR/scripts/m17/aws-orphan-scan.sh" --help
"$REPO_DIR/scripts/m17/aws-orphan-scan.sh" \
  --dir ~/ocp-install/aws-scan \
  --base-domain "$BASE_DOMAIN" \
  --user-tag "owner=$OWNER_TAG"
```

- `--dir ~/ocp-install/aws-scan`: I.1'de kopyaladığınız `metadata.json`'dan `infraID`, `clusterID`, cluster adı, bölge ve cluster alan adını okur.
- `--base-domain`: Public zone'unuzda bu cluster'a ait kayıt kalıp kalmadığına bakar.
- `--user-tag owner=…`: Ayrıca `owner` etiketli her şeyi listeler (ör. sonradan elle oluşturduğunuz etiketli kaynaklar).
- `metadata.json` kopyasını kaybettiyseniz: `--infra-id <INFRA_ID> --region "$AWS_REGION" --cluster-domain "$CLUSTER_NAME.$BASE_DOMAIN"`.

**Örnek çıktı (temiz durum, kısaltılmış):**

```text
Scanning for leftovers of infraID ocp-a1b2c in eu-central-1 (read-only)

== 1. Tagged resources (Resource Groups Tagging API) ==
OK    tag kubernetes.io/cluster/ocp-a1b2c (eu-central-1): none
...
aws-orphan-scan: 0 leftover item(s), 0 failed query(ies)
```

Beklenen: `0 leftover item(s), 0 failed query(ies)` ve çıkış kodu `0`.

`LEFT` satırları varsa:

1. `destroy cluster`'ı yeniden çalıştırın. Başarılı imha `metadata.json`'ı sildiyse, I.1'deki kopyayı kurulum dizinine geri koyun (`cp ~/ocp-install/aws-scan/metadata.json "$INSTALL_DIR"/`); installer'ın imha bileşeni yalnızca bu dosyayı okur (`pkg/destroy/destroyer.go`; bu yol **doğrulanmalı**).
2. Tagging API kısa bir süre silinmiş kaynakları da gösterebilir (betik uyarır). Her bulguyu ilgili konsolda veya bir `describe` sorgusuyla doğrulayın.
3. Gerçekten kalan kaynağı, **neye ait olduğundan emin olarak** konsoldan elle silin. Sık görülenler: `LoadBalancer` Service'lerinin oluşturduğu yük dengeleyiciler, PVC'lerden kalan EBS birimleri, NAT gateway'e bağlı EIP'ler.
4. Taramayı temiz çıkana kadar tekrarlayın.

> **Uyarı:** Elle silme yıkıcıdır ve geri alınamaz. Başka bir projeye ait olabilecek kaynağı silmeyin; IAM adı eşleşmeleri betikte "check ownership" notuyla gelir.

### I.4 (Yalnızca STS) `ccoctl` kaynaklarını silin

```bash
ccoctl aws delete --name="$CCOCTL_NAME" --region="$AWS_REGION"
```

- `--name`: Faz E.4'te `create-all`'a verdiğiniz **aynı** ad.
- Komut OIDC belgelerini ve bucket'ı, bileşen rollerini ve OIDC kimlik sağlayıcısını siler (`cco-ccoctl-deleting-sts-resources.adoc`).
- `create-all`'ı `--create-private-s3-bucket` ile çalıştırdıysanız komut bittikten sonra CloudFront konsolunda bu ada ait bir dağıtım kalmadığını kontrol edin. `ccoctl aws delete`'in dağıtımı da silip silmediği belge örneğinde görünmüyor (doğrulanmalı); kalmışsa önce devre dışı bırakıp sonra silin.

> **Uyarı — Geri alınamaz.** `destroy cluster` bu kaynakları silmez; bu adımı atlarsanız S3 bucket'ı ücretlenmeye devam eder, IAM rolleri ve OIDC sağlayıcısı hesapta kalır.

### I.5 Temel public zone: tutmak mı, silmek mi

| Seçenek | Sonuç |
|---|---|
| **Tutmak** (yakında yeniden kuracaksanız) | Aylık hosted zone ücreti sürer; delegasyon hazır kalır |
| **Silmek** (kurs bitti veya uzun ara) | Ücret durur; yeniden kurarken Faz B'yi (yeni ad sunucuları + delegasyon) baştan yaparsınız |

Silmeden önce zone'da yalnızca `NS` ve `SOA` kaldığını kontrol edin:

```bash
ZONE_ID=$(aws route53 list-hosted-zones-by-name --dns-name "$BASE_DOMAIN" --max-items 1 --query 'HostedZones[0].Id' --output text)
aws route53 list-resource-record-sets --hosted-zone-id "$ZONE_ID" \
  --query 'ResourceRecordSets[].[Name,Type]' --output text
```

Sonra B.5'teki `delete-hosted-zone` komutu. Üst alan adındaki NS kayıtlarını da kaldırın.

### I.6 Sıfır fatura kaynağını doğrulayın

Aynı gün, salt okunur sorgularla bölgede ücret doğuran temel kaynakların sıfır olduğunu kontrol edin:

```bash
count() { printf '%-32s %s\n' "$1 $2" "$(aws "$@" --region "$AWS_REGION" --output text)"; }
count ec2 describe-instances --filters Name=instance-state-name,Values=pending,running,stopping,stopped --query 'length(Reservations[].Instances[])'
count ec2 describe-volumes --query 'length(Volumes)'
count ec2 describe-addresses --query 'length(Addresses)'
count ec2 describe-nat-gateways --filter Name=state,Values=pending,available --query 'length(NatGateways)'
count elbv2 describe-load-balancers --query 'length(LoadBalancers)'
count elb describe-load-balancers --query 'length(LoadBalancerDescriptions)'
aws s3api list-buckets --query 'Buckets[].Name' --output text
aws route53 list-hosted-zones --query 'HostedZones[].[Name,Config.PrivateZone]' --output text
```

- `count() { … }`: Verilen AWS CLI sorgusunu bölgeyle çalıştırıp başına hizmet ve işlem adını yazan küçük bir kabuk fonksiyonu.
- Altı `count` satırı: Çalışan/durmuş instance, EBS birimi, EIP, etkin NAT gateway, NLB/ALB ve Classic LB **sayılarını** yazar. Hesapta bu kursla ilgisi olmayan kaynaklarınız yoksa hepsi `0` olmalıdır.
- `list-buckets`: Kalan S3 bucket'ları (bölgeden bağımsız). Cluster'ın registry veya STS bucket'ı görünmemelidir.
- `list-hosted-zones`: Yalnızca tutmayı seçtiyseniz public zone'unuz (`False`) görünmelidir; cluster'ın private zone'u (`True`) kalmamalıdır.

**Örnek çıktı:**

```text
ec2 describe-instances           0
ec2 describe-volumes             0
ec2 describe-addresses           0
ec2 describe-nat-gateways        0
elbv2 describe-load-balancers    0
elb describe-load-balancers      0

aws.example.com.	False
```

**Ertesi gün (faturalandırma gecikmesi nedeniyle), yönetici kimliğinizle Console'da:**

1. Billing and Cost Management → **Bills** veya **Cost Explorer**: hizmete göre günlük maliyet. Kurulum gününde EC2, VPC (NAT/public IPv4), ELB, S3, Route 53 kalemleri görünür; **ertesi gün** bu kalemler (tuttuysanız Route 53 zone'u hariç) artmamalıdır.
2. Budgets sayfasında gerçekleşen tutarı onay kaydındaki tahminle karşılaştırın ve `field-notes.md`'ye yazın.
3. Fark varsa I.7'de kapattığınız anahtarı geçici olarak açıp I.3 taramasını ve bu bölümün sorgularını tekrarlayın.

### I.7 Kurulum anahtarını devre dışı bırakın (oturumun son komutu)

Bir sonraki oturuma kadar `ocp-installer` anahtarının kullanılamaz olması, sızma riskini azaltır. Bu adım `ocp-installer` profilini çalışmaz hale getirdiği için I.1–I.6'nın CLI adımlarını **önce** bitirin.

```bash
aws iam list-access-keys --user-name ocp-installer --query 'AccessKeyMetadata[].[AccessKeyId,Status]' --output text
aws iam update-access-key --user-name ocp-installer --access-key-id <ACCESS_KEY_ID> --status Inactive
aws sts get-caller-identity
```

- `list-access-keys`: Anahtar kimliğini ve durumunu (`Active`) yazar. Anahtar kimliği gizli anahtar değildir ama kanıtta maskelenir.
- `update-access-key … --status Inactive`: Anahtarı silmeden kullanılamaz yapar. Komut, kapatılan anahtarın kendisiyle çalıştırılabilir; istek anahtar kapanmadan önce doğrulanır (ilk çalıştırmada doğrulanmalı).
- `aws sts get-caller-identity`: Artık bir kimlik doğrulama hatası vermelidir; anahtarın gerçekten kapandığının kanıtıdır.

Sonraki oturumda anahtarı **yönetici kimliğinizle** Console'dan açarsınız: **IAM** → **Users** → `ocp-installer` → **Security credentials** → **Access keys** → **Actions** → **Activate** (menü adları doğrulanmalı). Kurs bittiğinde anahtarı ve kullanıcıyı silin.

### I.8 İş istasyonunda temizlik

Tarama temiz ve ertesi gün fatura kontrolü bittikten sonra:

```bash
rm -rf "$INSTALL_DIR" ~/ocp-install/aws-scan ~/ocp-install/credrequests ~/ocp-install/ccoctl-output
ls -la ~/ocp-install
```

- Kurulum dizini artık işe yaramaz (cluster yok) ve gizli bilgi içerebilir (log, `tls/`).
- `install-config.<cluster>.backup.yaml` yedeğini yeniden kuracaksanız tutun (pull secret içerir, mod `600`); kurs bittiyse silin.
- Kanıt olarak saklamak istediğiniz log parçalarını **önce** maskeleyip `evidence/ENV-10-aws-ipi/` altına alın: hesap kimliği, alan adı, IP adresleri, `kubeadmin` parolası, erişim anahtarı kimlikleri maskelenir.

> **Uyarı:** `rm -rf` geri alınamaz. Komutu çalıştırmadan önce değişkenlerin dolu olduğunu (`echo "$INSTALL_DIR"`) kontrol edin; boş bir değişkenle yanlış dizini silebilirsiniz.

### Doğrulama (Faz I)

- [ ] `destroy cluster` `Uninstallation complete!` ile bitti.
- [ ] `aws-orphan-scan.sh` → `0 leftover item(s), 0 failed query(ies)`.
- [ ] (STS) `ccoctl aws delete` çalıştırıldı; bucket ve roller yok.
- [ ] I.6 sayıları `0`; private zone yok.
- [ ] `ocp-installer` anahtarı `Inactive` (`get-caller-identity` hata veriyor).
- [ ] Ertesi gün fatura kontrolü yapıldı ve `field-notes.md`'ye yazıldı.

---

## Faz J — Sorun giderme

| Belirti | Olası neden | Ne yaparsınız |
|---|---|---|
| Kurulum başında AWS kota hatası; logda `VcpuLimitExceeded`, `AddressLimitExceeded` gibi AWS hata kodları | vCPU veya EIP kotası yetmiyor | Preflight'ı aynı topolojiyle çalıştırın; kullanılmayan EIP'leri bırakın, küçük varyanta geçin veya kota artışı isteyin (C.4). Yarım kalan kaynakları **destroy** ile silin |
| Installer `baseDomain` için public hosted zone bulamadığını söylüyor | Zone adı `baseDomain` ile birebir aynı değil, zone private, başka hesapta veya yanlış profil | `aws route53 list-hosted-zones-by-name --dns-name "$BASE_DOMAIN"`; `AWS_PROFILE`'ı kontrol edin |
| Kurulum bitiyor ama `api.<cluster>.<domain>` dışarıdan çözülmüyor | NS delegasyonu eksik veya yayılmamış | B.4'teki `dig` komutları; üst alan adındaki NS kayıtlarını düzeltin |
| Aynı adla ikinci kurulumda DNS çakışması | Eski cluster'dan kalan kayıtlar | `aws-preflight.sh --cluster-name …` ve `aws-orphan-scan.sh` |
| İzin hatası (`UnauthorizedOperation`, `AccessDenied`) | Kurulum kullanıcısında `AdministratorAccess` yok veya yanlış profil | Doküman, eksik izinle başlayan kurulumun eksik izinleri gösteren bir iletiyle duracağını söyler. `aws sts get-caller-identity` ve `list-attached-user-policies` (Faz A doğrulaması) |
| Kimlik bilgisi süresi doldu hatası | Geçici oturum token'ı (MFA/SSO) kullanıldı | Kurulum uzun ömürlü anahtar ister (A.3) |
| Instance tipi bölgede/AZ'de yok | Tip bu bölgede veya seçilen AZ'de sunulmuyor | C.3'teki AZ düzeyi sorgu; başka AZ veya bölge |
| Bölge reddediliyor | Bölge hesapta etkin değil (opt-in) veya listede yok | Preflight "region" bölümü |
| Kurulum bootstrap aşamasında takılıyor | Ağ, image çekme, kota veya DNS | J.1'deki `gather bootstrap` |
| `create cluster` zaman aşımı | Uzun süren Operator'lar | F.4'teki `wait-for` komutları; `oc get clusteroperators` |
| `destroy cluster` hata veriyor veya kaynak kalıyor | Cluster dışından eklenen bağımlılıklar, yarış durumu | Aynı sürüm installer ve aynı dizinle yeniden çalıştırın; I.3 taraması |

### J.1 Başarısız kurulumdan log toplama

Kurulum bootstrap bitmeden başarısız olduysa ve bootstrap makinesi hâlâ çalışıyorsa (`installation-bootstrap-gather.adoc`):

```bash
eval "$(ssh-agent -s)" && ssh-add ~/.ssh/ocp-aws
openshift-install gather bootstrap --dir "$INSTALL_DIR"
```

- IPI'da installer bootstrap ve control plane adreslerini kendisi bilir; `--bootstrap`/`--master` vermeniz gerekmez (bunlar UPI içindir).
- `ssh-agent`'ta kurulumda verdiğiniz anahtar yüklü olmalıdır.
- Çıktı, kurulum dizininde `log-bundle-<zaman>.tar.gz` dosyasıdır. İçinde gizli bilgi olabilir; repoya koymayın, paylaşmadan önce inceleyin.
- Çalışan bir cluster'dan log toplamak için kullanılan komut farklıdır: `oc adm must-gather`.

Log topladıktan sonra **imha etmeyi unutmayın** (Faz I).

> **Not:** AWS'de bootstrap makinesine iş istasyonundan SSH ile ulaşılıp ulaşılamadığı (güvenlik grubu ve public IP) bu rehberde doğrulanmadı; `gather bootstrap` bağlantı hatası verirse sonucu `field-notes.md`'ye yazın.

---

## ROSA ile farkı

Red Hat OpenShift Service on AWS (ROSA), AWS üzerinde **yönetilen** OpenShift hizmetidir. Bu rehberdeki kendi yönettiğiniz (self-managed) IPI kurulumundan üç temel farkı (AWS ROSA kullanıcı kılavuzu, "What is Red Hat OpenShift Service on AWS"):

1. **İşletim kimde:** ROSA'yı AWS ve Red Hat birlikte işletir; kurulum, bakım ve yükseltmeyi Red Hat SRE ekibi yapar ve hizmet %99,95 SLA ile gelir. Self-managed IPI'da kurulum, güncelleme, yedek ve arıza sizin sorumluluğunuzdadır.
2. **Faturalandırma:** ROSA ücreti AWS faturasından gelir: worker başına (4 vCPU) saatlik hizmet ücreti, HCP modelinde ayrıca cluster ücreti, artı altyapı. Self-managed'de altyapıyı AWS'ye, OpenShift aboneliğini Red Hat'e ayrı ödersiniz. (Fiyat yazılmamıştır.)
3. **Kurulum aracı:** ROSA `rosa` CLI ve Hybrid Cloud Console ile kurulur; `openshift-install` kullanılmaz.

Ayrıntılı karşılaştırma (UPI/CloudFormation, mevcut VPC, private cluster, STS, [AWS bare metal](README.md)) LAB-17-10'dadır.

---

## Yazdırılabilir ön kontrol listesi

Kurulum gününden önce yazdırın ve işaretleyin. Değerleri kâğıda değil, repo dışındaki notunuza yazın.

**Faz 0 — Onay**
- [ ] Onay kaydı dolu: onaylayan, bütçe üst sınırı (≠ 0), Pricing Calculator tahmini (tarih, bölge), en uzun açık kalma süresi
- [ ] AWS Budgets bütçesi kurulu, e-posta doğru
- [ ] Takvimde imha hatırlatmaları

**Faz A — Hesap**
- [ ] Kök kullanıcıda MFA var, erişim anahtarı yok (`1 0`)
- [ ] Günlük yönetim kimliği MFA'lı
- [ ] `ocp-installer`: Console erişimi yok, `AdministratorAccess`, anahtar `Active`
- [ ] `aws sts get-caller-identity` → `user/ocp-installer`
- [ ] `~/.aws` modu 700, dosyalar 600

**Faz B — DNS**
- [ ] Tek bir public hosted zone = `baseDomain`
- [ ] `dig +short NS <baseDomain> @1.1.1.1` Route 53 sunucularını gösteriyor

**Faz C — Bölge ve kota**
- [ ] Bölge listede, ≥ 3 AZ (veya küçük varyant), `us-east-1` değil (ya da EIP kotası artırıldı)
- [ ] Preflight `0 failed` — vCPU, EIP, VPC, NAT, IGW

**Faz D — İş istasyonu**
- [ ] `openshift-install`, `oc`, `ccoctl` sürümü = `OCP_VERSION`, `sha256sum` OK
- [ ] Pull secret repo dışında, mod 600
- [ ] SSH anahtarı `ssh-agent`'ta

**Faz E — Yapılandırma**
- [ ] Doğru varyant; `type` alanları açık; `<…>` kalmadı
- [ ] `expires` etiketi = bugünün imha tarihi
- [ ] Yedek repo dışında
- [ ] (STS) `ccoctl create-all` tamam, `CCOCTL_NAME` kayıtlı

**Kurulum günü**
- [ ] Kurulum + lab + imha için zaman var
- [ ] crc-host açık kalacak; `tmux` hazır
- [ ] İmha sorumlusu belli; ertesi gün fatura kontrolü takvimde

---

## Eğitmen Notu

**Bu ortam kimin için:** `ENV-10 (AWS IPI)` önce kursun sahibinin kendi provası içindir. Sınıfta varsayılan kullanım **eğitmen demosudur**: eğitmen tek bir cluster kurar, öğrenciler LAB-17-01/04/05/10'u (salt okunur, kâğıt ve iş istasyonu labları) kendileri yapar, kurulum ve imha kaydını eğitmenin ekranından veya kayıtlı kanıttan (`evidence/ENV-10-aws-ipi/`) izler. Hiçbir öğrenciyi kendi AWS hesabında ücretli kurulum yapmaya zorlamayın.

**Öğrenci kendi hesabında kurulum yapacaksa:** Her öğrencinin kendi AWS hesabı, kendi yazılı bütçe onayı, kendi alt alan adı ve kendi pull secret'ı olmalı. Eğitmenin `ocp-installer` anahtarı **asla** öğrenciyle paylaşılmaz; paylaşılan bir hesapta tek bir anahtar, herkesin herkesin cluster'ını silebilmesi ve faturanın kime ait olduğunun belirsizleşmesi demektir. Kurumsal çok hesaplı düzen (AWS Organizations, SCP) bu kursun kapsamı dışındadır.

**Zamanlama (M17 slayt planıyla):** `create cluster` S5 başında başlatılır; S5–S6 (kurulum akışı, kimlik bilgisi modları) kurulum beklemesinde anlatılır. LAB-17-07 (kurulum sonrası tur) ardından gelir. `destroy cluster` S8'de başlatılır; S8–S9 imha beklemesinde işlenir. Kurulum süresi gerçek bir ölçümle doğrulanana kadar ders planına en az bir saatlik kurulum ve yarım saatlik imha payı koyun (tahmin).

**Ders öncesi hazırlık (bir gün önce):** Faz 0–E tamam; preflight `0 failed` çıktısı (maskeli) hazır; Route 53 delegasyonu `dig` ile doğrulanmış; kota artış talepleri sonuçlanmış; crc-host açılabiliyor; `ocp-installer` anahtarı `Active`. Ders sabahı yalnızca F.0 kapısını tekrar çalıştırın.

**Vurgulanacak noktalar:**

- Ücret `create cluster` ile başlar; başarısız kurulum da ücretlenir ve `destroy` ister.
- Cluster durdurulamaz; günün sonunda imha edilir. Hazırda bekletme 24 saat kuralı yüzünden günlük oturumda uygulanamaz.
- `metadata.json` ve aynı sürüm `openshift-install` imhanın anahtarıdır.
- Varsayılan instance tipine güvenilmez; `type` açıkça yazılır (belge ile kaynak kod çelişkisi gerçek bir örnek olarak tartışılabilir).
- EIP kotası: AWS bölge başına der, OpenShift belgesi hesap başına; birincil kaynağı okuma alışkanlığı.

**Sınıfa sorulacak sorular:**

- "Cluster'ın EC2 makinelerini durdurursak fatura sıfırlanır mı? Neden?"
- "Altı AZ'li bir bölgede varsayılan kurulum kaç NAT gateway ve kaç EIP ister?"
- "`destroy cluster`'dan sonra STS kipinde hangi kaynaklar kalır, neden?"
- "Kurulum kullanıcısı neden MFA'lı geçici token kullanamıyor?"

**Öğrencilerin sık yaptığı hatalar ve ele alınışı:**

- Hosted zone'u private oluşturmak veya `baseDomain`'den farklı adla oluşturmak → preflight'ın DNS bölümünü birlikte okuyun.
- NS delegasyonunu üst alan adı yerine yanlış sağlayıcıda yapmak → `dig +trace` çıktısını tahtaya yansıtın.
- Kök kullanıcı anahtarıyla kurulum → preflight `WARN` verir; anahtarı silip A.3'e dönün.
- `install-config.yaml`'ı yedeklemeden kurulum başlatmak → installer dosyayı siler; yedekten yeniden oluşturun.
- Pull secret'ı `cat` ile ekrana basmak veya ekran görüntüsünde göstermek → secret'ı yenilettirin.
- Kurulum dizinini kurulum bittikten sonra silmek → `destroy` yapılamaz; kalıntılar konsoldan elle ve `aws-orphan-scan.sh --infra-id …` ile temizlenir.
- STS'de `ccoctl aws delete`'i unutmak → orphan scan IAM ve S3 bölümleri bunu yakalar.
- Farklı sürüm `openshift-install` ile imha → `PATH` ve `OCP_VERSION` kontrolü.

**Ders sonrası sıfırlama:** Faz I'nın tamamı (I.1–I.8) ve ertesi gün fatura kontrolü. Temiz `aws-orphan-scan.sh` çıktısını ve I.6 sayılarını (maskeli) kanıt olarak alın. Kurs bloğu bittiyse public zone'u ve `ocp-installer` kullanıcısını silin, Budgets bütçesini bir sonraki dönem için tutun veya kaldırın.

## Doğrulama durumu

**Durum: `DOCUMENTED`.** Bu rehberdeki hiçbir adım gerçek bir AWS hesabında çalıştırılmadı; `FUNCTIONALLY_VERIFIED` değildir. Çıktı blokları **örnek çıktıdır**. Rehber, sahibi Faz 0–I'yı uygulayıp temizlenmiş çıktıları `evidence/ENV-10-aws-ipi/` altına kaydettikten sonra güncellenir.

| Faz | Durum |
|---|---|
| 0 — Bütçe ve onay | Yazıldı; çalıştırılmadı (bütçe onayı bekleniyor; onaylı bulut bütçesi şu an 0) |
| A — Hesap sıkılaştırma | Yazıldı; çalıştırılmadı |
| B — Route 53 | Yazıldı; çalıştırılmadı (alan adı bekleniyor) |
| C — Bölge ve kota | Yazıldı; betik statik olarak var, AWS'de çalıştırılmadı |
| D — İş istasyonu | Yazıldı; istemci dosya adları ve `ccoctl` arşiv içeriği aynadan kontrol edildi (2026-12-08); indirme/çalıştırma yapılmadı |
| E — `install-config` | Yazıldı; dosyalar repoda, kurulumda kullanılmadı |
| F–I | Yazıldı; çalıştırılmadı |

Rehberi uygulayan kişi (kursun sahibi):

1. Her fazın komutlarını çalıştırır; süreleri, gerçek maliyeti ve takıldığı yerleri [field-notes.md](field-notes.md) dosyasına yazar.
2. Gerçek çıktıları **temizleyerek** (hesap kimliği, hesap takma adı, gerçek alan adı, IP adresleri, erişim anahtarı kimlikleri, `infraID`/`clusterID` isteğe göre, `kubeadmin` parolası, token'lar) `evidence/ENV-10-aws-ipi/` altına kaydeder.
3. Bu iki adımdan sonra durum güncellenebilir; "Örnek çıktı"lar gerçek çıktılarla değiştirilir.

Bu rehberde **doğrulanmalı** olarak işaretlenen noktalar:

- AWS IPI kurulum süresi (dokümanda yalnızca örnek çıktıdaki `36m22s` var) ve imha süresi.
- İmhadan sonra `metadata.json` kopyasını kurulum dizinine geri koyup `destroy cluster`'ı yeniden çalıştırmanın işe yaraması (I.3).
- `ccoctl aws delete`'in `--create-private-s3-bucket` ile oluşan CloudFront dağıtımını silip silmediği.
- `install-config.aws-small.yaml` ile tek AZ'de yalnızca bir NAT gateway / bir EIP oluştuğu.
- AWS CLI v2'nin ve genel `oc`/`ccoctl` arşivlerinin RHEL 10.3'te çalışması (ilk gerçek kurulumda gözlenecek).
- AWS Console menü adları: Budgets şablon ekranı, IAM kullanıcılarının faturalandırma erişimi ayarı, IAM erişim anahtarı oluşturma ekranı, Service Quotas talep ekranı.
- AWS Budgets ve CloudWatch faturalandırma alarmlarının kendi ücret koşulları.
- Pull secret sayfasının adresi ve düğme adları (giriş gerektirir).
- Route 53 NS delegasyonunun yayılma süresi.
- Yeni AWS hesaplarındaki varsayılan vCPU kotası (doküman 3 + 3 makinenin yeni hesap sınırına sığdığını söyler; hesaba göre değişebilir — preflight ile kontrol edin).
- Hazırda bekletmede `MachineHealthCheck` davranışı; AWS'de bootstrap makinesine `gather bootstrap` için SSH erişimi.
- Faz J'deki AWS hata kodlarının installer çıktısında tam olarak nasıl göründüğü (installer ileti metinleri alıntılanmadı).

## Kaynaklar

Erişim tarihi 2026-12-08. docs.redhat.com otomatik erişime 403 döndürdüğü için OpenShift belgeleri kaynak depodan okundu; her dosyanın docs.redhat.com'daki karşılığı "Installing on AWS", "Backup and restore" ve "Authentication and authorization" kitaplarıdır.

**OpenShift (github.com/openshift/openshift-docs, dal `enterprise-5.0`; aksi belirtilmedikçe `enterprise-4.22` ile aynı içerik)**

- Route 53 gereği: `modules/installation-aws-route53.adoc`
- IAM kullanıcısı, `AdministratorAccess`, uzun ömürlü anahtar: `modules/installation-aws-iam-user.adoc`
- Hesap kotaları, varsayılan topoloji, instance tipleri, EIP/NAT/LB/S3/SG/ENI: `modules/installation-aws-limits.adoc`
- Desteklenen bölgeler: `modules/installation-aws-regions.adoc`
- CCO kipleri: `modules/cco-mode-about.adoc`; mint kipi ve `aws-creds` secret'ı: `authentication/managing_cloud_provider_credentials/cco-mode-mint.adoc`, `modules/admin-credentials-root-secret-formats.adoc`
- `ccoctl`: `modules/cco-ccoctl-configuring.adoc`, `modules/cco-ccoctl-creating-at-once.adoc`, `modules/cco-ccoctl-install-creating-manifests.adoc`, `modules/cco-ccoctl-deleting-sts-resources.adoc`
- Installer'ı edinme, dosyaları saklama: `modules/installation-obtaining-installer.adoc`
- `create cluster`, `.openshift_install.log`, örnek çıktı, `AdministratorAccess`'i kaldırma: `modules/installation-launching-installer.adoc`
- `oc` ile giriş: `modules/cli-logging-in-kubeadmin.adoc`
- SSH anahtarı ve `ssh-agent`: `modules/ssh-agent-using.adoc`
- `gather bootstrap`: `modules/installation-bootstrap-gather.adoc`
- IPI kaldırma (birden çok kez çalıştırma notu yalnızca IBM Power VS içindir, AWS için değil): `modules/installation-uninstall-clouds.adoc`
- Hazırda bekletme: `backup_and_restore/hibernating-cluster.adoc`, `modules/hibernating-cluster-about.adoc`, `modules/hibernating-cluster-hibernate.adoc`, `modules/hibernating-cluster-resume.adoc`
- etcd yedeği: `modules/backup-etcd.adoc`

**OpenShift installer (github.com/openshift/installer, dal `release-5.0`)**

- İmhanın kurulum dizininden sildiği dosyalar: `cmd/openshift-install/destroy.go`, `pkg/asset/targets/targets.go`
- Varsayılan instance tipleri: `pkg/types/aws/defaults/platform.go` (belgedeki `installation-aws-limits.adoc` tablosuyla çelişki notu); kök disk varsayılanı: `pkg/types/aws/defaults/machinepool.go`

**İstemciler**

- <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/5.0.3/>, <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/4.22.24/> (dosya listesi ve `ccoctl` arşiv içeriği 2026-12-08'de kontrol edildi)

**AWS**

- Elastic IP kotası (bölge başına 5) ve public IPv4 ücretlendirmesi: <https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/elastic-ip-addresses-eip.html>
- Kök kullanıcı önerileri: <https://docs.aws.amazon.com/IAM/latest/UserGuide/root-user-best-practices.html>
- AWS Budgets: <https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-managing-costs.html>, <https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-create.html>, <https://docs.aws.amazon.com/cost-management/latest/userguide/budget-templates.html>
- CloudWatch faturalandırma alarmı: <https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/monitor_estimated_charges_with_cloudwatch.html>
- AWS CLI v2 kurulumu: <https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html>
- Route 53 alt alan adı devri: <https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/CreatingNewSubdomain.html>; public hosted zone: <https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/CreatingHostedZone.html>
- S3 bucket kotası (hesap başına 10.000): <https://docs.aws.amazon.com/AmazonS3/latest/userguide/BucketRestrictions.html>
- ROSA: <https://docs.aws.amazon.com/rosa/latest/userguide/what-is-rosa.html>
- AWS Pricing Calculator: <https://calculator.aws/>
