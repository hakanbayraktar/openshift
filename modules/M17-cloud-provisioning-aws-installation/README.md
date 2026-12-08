# M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum

Bu ders notu, OpenShift'i bir genel buluta, Amazon Web Services'e (AWS) kurmayı anlatır. Önce bir bulut hesabının kurulumdan önce nasıl düzenlendiğini (kimlik, en az yetki, ağ, kota, bütçe uyarısı, etiket) kursun kendi Google Cloud düzeni üzerinden okur ve AWS karşılıklarını eşlersiniz. Ardından AWS hesabını kuruluma hazırlar (IAM kimliği, Route 53, kota), `install-config.yaml` dosyasını yazar ve özelleştirir, installer tarafından sağlanan altyapı (IPI) yöntemiyle cluster'ı kurar, kurulumun bulutta neler oluşturduğunu cluster nesneleriyle eşler, cluster'ı iz bırakmadan imha eder ve başarısız bir kurulumu teşhis edersiniz. Son bölümde IPI'ı UPI, private cluster, STS, ROSA ve AWS bare metal seçenekleriyle karşılaştırır, Terraform ve Ansible'a giriş yaparsınız.

> **Seviye:** Seviye 2 — Orta / Yönetici · **Süre:** ~14 saat (teori 300 dk + lab 535 dk; lab süresinin ~135 dakikası kurulum ve imha beklemesidir, bu sırada S5–S6 ve S8–S9 işlenir) · **Durum:** DOCUMENTED
> **Uyumlu ortamlar:** Kâğıt / tarayıcı · Linux iş istasyonu (kursta `crc-host`, RHEL 10.3) · `ENV-06` (kursun Google Cloud taban düzeni; bugün `ENV-01 (GCP VM)` rehberiyle kurulu; yalnızca **salt okunur** inceleme) · **`ENV-10 (AWS IPI)`** (AWS hesabında standart EC2 instance'larıyla IPI cluster'ı; **desteklenen** yapılandırma, **ücretli**)
> **Gerekli yetki:** İş istasyonunda normal kullanıcı (araç kurulumu için `sudo` gerekebilir); Google Cloud projesinde görüntüleyici (viewer); AWS hesabında yönetici (hesap hazırlığı) ve kurulum için `AdministratorAccess` ilkeli ayrı bir IAM kullanıcısı; kurulan cluster'da `kubeadmin` (cluster-admin). Developer Sandbox (`ENV-00`) ve OpenShift Local (`ENV-01`) bu modülün kurulum lablarında **kullanılamaz**: ikisi de hazır bir cluster verir.
> **Ön koşul modüller:** M16 (kurulum mimarisi ve yöntemleri; özellikle 5.1–5.6 ve LAB-16-02); M02 (DNS, `dig`, port). Önerilen: M01 (kabuk, dosya izinleri). Eksik konuların asgarisi bölüm 3.1'dedir.

> **Not — Doğrulama ve bakım:** AWS kurulumuna ilişkin bilgiler OpenShift 4.22 ve 5.0 belgelerinin kaynak deposundan (`openshift/openshift-docs`, `enterprise-4.22` ve `enterprise-5.0` dalları), `openshift/installer` kaynak kodundan (`release-4.22`, `release-5.0`) ve `docs.aws.amazon.com`'dan **2026-12-08** tarihinde doğrulandı. docs.redhat.com otomatik erişime kapalı olduğu için yayımlanmış sayfaların kaynak dosyaları kullanıldı (bölüm 15). AWS'ye ilişkin modüller iki dalda birebir aynıdır; farklar bölüm 7'de. Doğrulanamayan maddeler **"doğrulanmalı"** diye işaretlidir. **Bu modül hiçbir fiyat vermez.**

> **Uyarı — Maliyet ve bütçe kapısı:** AWS üzerinde cluster kurmak **ücretlidir** ve ücret, kurulum başarısız olsa bile, siz imha edene kadar sürer. Kursun varsayılan onaylı bulut bütçesi **0**'dır. Onaylı bir bütçe ve yazılı onay kaydı (ENV-10 Faz 0) yoksa yalnızca ücretsiz yolları yaparsınız: LAB-17-01, LAB-17-04'ün çalışma sayfası, LAB-17-05'in çevrimdışı kısmı, LAB-17-10 ve LAB-17-11. **İlk ücretli adım LAB-17-03'tür** (Route 53 hosted zone). Ücretli her adım labda `> **Uyarı:**` kutusuyla işaretlidir.

> **Uyarı — Pull secret ve abonelik:** Gerçek kurulum (LAB-17-06) Red Hat hesabınızdan indireceğiniz pull secret'ı ister. Kendi yönettiğiniz bir cluster için bir OpenShift aboneliği veya 60 günlük değerlendirme (trial) gerekir; değerlendirmenin süresi etkinleştirmeyle başlar, başlangıcı gerçekten kurulum yapacağınız haftaya denk getirin (M05 5.6.4).

## İçindekiler

1. [Genel Bakış](#1-genel-bakış)
2. [Öğrenme Hedefleri](#2-öğrenme-hedefleri)
3. [Ön Koşullar](#3-ön-koşullar) — 3.1 Asgari ön bilgi
4. [Terimler](#4-terimler)
5. [Konu Anlatımı](#5-konu-anlatımı)
   - 5.1 Bulut sorumluluk modeli ve hesap düzeni (S1)
   - 5.2 AWS yapı taşları (S2)
   - 5.3 Kimlik: kök kullanıcı, IAM kullanıcısı, uzun ömürlü anahtar (S2)
   - 5.4 DNS: Route 53 public hosted zone ve delegasyon (S2)
   - 5.5 Kota ve maliyet: ne ücretlenir, nasıl hesaplanır (S3)
   - 5.6 IPI mimarisi (S4)
   - 5.7 `install-config.yaml`: AWS alanları ve kursun dosyaları (S4)
   - 5.8 Kurulum akışı: iş istasyonundan CVO'ya (S5)
   - 5.9 Kimlik bilgisi kipleri (S6)
   - 5.10 Machine API'ye ilk bakış (S6)
   - 5.11 Kurulum sonrası: bulut kaynağı ↔ cluster nesnesi (S7)
   - 5.12 İmha disiplini (S8)
   - 5.13 Kurulum teşhisi (S8)
   - 5.14 Karşılaştırmalar: UPI, mevcut VPC, private, STS, ROSA, AWS bare metal, GCP IPI (S9)
   - 5.15 Terraform ve Ansible'a giriş (S10)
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

M16'da bir kurulumun yapı taşlarını ve yöntemlerini haritaladınız: release image, pull secret, `install-config.yaml`, Ignition, bootstrap, CVO; IPI'da altyapıyı installer'ın, UPI'da sizin sağladığınızı gördünüz. Şimdi o haritayı gerçek bir altyapıya uyguluyoruz.

Bir bulutta IPI kurulumu ilk bakışta tek bir komuttur: `openshift-install create cluster`. Komut birkaç on dakika içinde ağı, sunucuları, yük dengeleyicileri ve DNS kayıtlarını oluşturur, cluster'ı ayağa kaldırır. Ama o tek komutun arkasında sizin vermeniz gereken kararlar ve hazırlamanız gereken bir hesap vardır: Kurulum programı hangi kimlikle çalışacak, o kimliğin anahtarı nerede duracak? DNS adı hangi alan adının altında, o alan adı AWS'ye devredildi mi? Seçtiğiniz bölgede yeterli kota var mı? Kurulum kaç saat açık kalacak ve bunun bedeli ne? Kurulum yarıda kalırsa ne silinecek, kim silecek, silindiğini nasıl kanıtlayacaksınız?

Bu modül bu soruları sırayla yanıtlar. "Önce elle" ilkesi gereği installer'ın otomatikleştirdiği yapı taşlarını (IAM, Route 53, kota) önce kendiniz kurar veya incelersiniz; sonra installer'ın aynı işi nasıl yaptığını izlersiniz. M18'de bu yardım tamamen kalkar ve DNS, yük dengeleme, NTP'yi veri merkezinde elle kurarsınız. İki modül birbirinden bağımsız yazılmıştır; ikisinin de ön koşulu M16'dır (M16 → M17 → M18 veya M16 → M18 → M17).

> **Not — Kapsam sınırı:** Bu modül self-managed (kendi yönettiğiniz) bir OpenShift Container Platform cluster'ını AWS'ye kurar. Yönetilen hizmet ROSA yalnızca karşılaştırılır (5.14). Machine API'nin derinliği (ölçekleme, `MachineHealthCheck`, otomatik ölçekleme) M19 ve M32'de; tam altyapı otomasyonu M27'dedir.

## 2. Öğrenme Hedefleri

Bu modülün sonunda katılımcı:

- **H1** — Bir bulut hesabının kurulum öncesi düzenini (kimlik, en az yetki, ağ, kota, bütçe uyarısı, etiket) **açıklar**; Google Cloud ve AWS karşılıklarını **eşler**.
- **H2** — AWS hesabını kuruluma **hazırlar**: IAM kimliği, Route 53 public hosted zone, Service Quotas kontrolü.
- **H3** — `install-config.yaml` dosyasını **oluşturur** ve **özelleştirir** (instance tipi, replica, AZ, ağ CIDR'ları, yayın türü, kimlik bilgisi kipi).
- **H4** — IPI ile cluster **kurar**, bootstrap sürecini **izler**, kurulumu **doğrular**.
- **H5** — Installer'ın ve cluster'ın oluşturduğu AWS kaynaklarını cluster nesneleriyle **ilişkilendirir** (Machine API, yük dengeleyiciler, DNS kayıtları).
- **H6** — Cluster'ı **imha eder** ve yetim kaynak ile fatura kontrolünü **yapar**.
- **H7** — Başarısız kurulumu loglardan **sorun giderir**.
- **H8** — IPI, UPI (CloudFormation), mevcut VPC'ye kurulum, private cluster, ROSA ve AWS bare metal seçeneklerini **karşılaştırır**; kurulum maliyetini resmî fiyat sayfasından **hesaplar**.

### Hedef izlenebilirlik tablosu

| Hedef | Ders notu | Lab | Değerlendirme | Mini proje |
|---|---|---|---|---|
| H1 | 5.1, 5.2 | LAB-17-01 | GCP ↔ AWS eşleştirme sorusu | — |
| H2 | 5.3, 5.4, 5.5 | LAB-17-02, LAB-17-03, LAB-17-04 | Uygulamalı (maskeli kanıt) | Kota raporu |
| H3 | 5.7, 5.9 | LAB-17-05 | `install-config.yaml` okuma soruları | Özelleştirilmiş `install-config.yaml` (sırsız) |
| H4 | 5.6, 5.8 | LAB-17-06 | Uygulamalı / kayıtlı kanıt | Kurulum kaydı |
| H5 | 5.10, 5.11 | LAB-17-07 | "Bu kaynağı kim oluşturdu" eşleştirmesi | — |
| H6 | 5.12 | LAB-17-08 | İmha kontrol listesi rubriği | İmha kaydı |
| H7 | 5.13 | LAB-17-09 | Teşhis senaryosu | — |
| H8 | 5.5, 5.14, 5.15 | LAB-17-04, LAB-17-10, LAB-17-11 | Karşılaştırma tablosu | Onaylı maliyet tahmini |

## 3. Ön Koşullar

- **Bilgi:** M16'daki kurulum anatomisi (5.1–5.2), yöntemler (5.3–5.4) ve uç noktalar (5.6): `api`, `api-int`, `*.apps`, 6443, 22623; LAB-16-02'de indirip doğruladığınız `openshift-install` ve `oc`. M02'deki DNS kayıt türleri (A, NS, SOA, CNAME), `dig` ve port kavramı. Bölüm 3.1 bulut tarafının asgarisini verir.
- **Hesaplar:** Red Hat hesabı ve pull secret (M05 5.6.7). AWS hesabı **yalnızca** onaylı bütçeyle (ENV-10 Faz 0). Google Cloud projesinde (kursun `crc-host` projesi) en az görüntüleyici yetkisi (LAB-17-01).
- **Ortam:** Bir Linux iş istasyonu (kursta `crc-host`); `curl`, `tar`, `sha256sum`, `dig` (`bind-utils`), `python3`, `ssh-agent`, tercihen `tmux`. AWS CLI sürüm 2 (kurulumu LAB-17-02; kendi makinenize yazılım kurmadan önce onayınızı verin).
- **Ortam rehberi:** [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../environments/ENV-10-aws-bare-metal/aws-ipi.md) bu modülün kurulum lablarının dayandığı sahip rehberidir (Faz 0–J). Lablar o rehberin adımlarını öğretici sırayla işler, ayrıntılı konsol adımları için ona yönlendirir.

> **Uyarı — Gizli bilgiler:** AWS erişim anahtarları, pull secret, `install-config.yaml` (pull secret içerir), `auth/kubeconfig`, `auth/kubeadmin-password`, `.openshift_install.log` (kurulum sonunda `kubeadmin` parolasını içerir), SSH özel anahtarı, `ccoctl` çıktısındaki özel anahtar, AWS hesap kimliği ve gerçek alan adınız hiçbir repoya, sohbet kanalına, ekran görüntüsüne veya `evidence/` dosyasına girmez. Kurulum dizinini her zaman repo dışında tutun.

### 3.1 Asgari ön bilgi: bölge, AZ, sanal ağ, NAT, kimlik

M12 (ağ) ve bulut temel modülleri henüz yazılmadığı için bu modülün ihtiyaç duyduğu özet:

- **Bölge (Region) ve erişilebilirlik bölgesi (Availability Zone, AZ):** AWS dünyayı bölgelere (ör. `eu-central-1`, Frankfurt) ayırır. Her bölgede birbirinden elektrik, soğutma ve ağ bakımından yalıtılmış birkaç veri merkezi grubu vardır; bunlara AZ denir (`eu-central-1a`, `-1b`, `-1c`). Bir AZ çökerse diğerleri çalışmaya devam eder. Control plane'in üç makinesini üç ayrı AZ'ye koymak, M16'daki etcd çoğunluğu (quorum) kuralının bulut karşılığıdır: bir AZ'nin kaybı üç etcd üyesinden yalnızca birini götürür.
- **Sanal özel bulut (Virtual Private Cloud, VPC) ve alt ağ (subnet):** VPC, hesabınızın içinde yalnızca size ait bir IP ağıdır (kursun dosyalarında `10.0.0.0/16`). VPC subnet'lere bölünür; AWS'de her subnet **tek bir AZ'nin** içindedir. **Public subnet**'in yönlendirme tablosu internete doğrudan bir **internet gateway** üzerinden çıkar; **private subnet**'teki makinelerin public IP'si yoktur.
- **Ağ adresi dönüştürme geçidi (NAT gateway):** Private subnet'teki makinelerin internete çıkmasını (image çekme, güncelleme) ama dışarıdan doğrudan erişilmemesini sağlayan yönetilen hizmet (M02'deki maskeleme/SNAT'ın yönetilen hali). Her NAT gateway bir sabit public IPv4 adresi, yani bir **Elastic IP** (EIP) kullanır.
- **Güvenlik grubu (security group):** Bir makinenin ağ arabirimine bağlanan, durumlu (stateful) güvenlik duvarı kuralları. Installer cluster için on adet oluşturur.
- **Kimlik ve yetki (IAM):** AWS'de her API çağrısı bir kimlikle yapılır. İnsanlar için IAM kullanıcısı veya geçici oturum, makineler ve hizmetler için **IAM rolü** kullanılır. Yetkiler JSON biçimindeki **ilkelerle** (policy) verilir. Hesabı açan e-posta adresinin kimliği **kök kullanıcıdır** ve her şeye yetkilidir.
- **Bulut API'si:** Kurulum programı AWS konsolunu kullanmaz; AWS'nin HTTPS API'lerini çağırır. Bu yüzden ona bir **erişim anahtarı** (access key) verirsiniz ve o anahtarın yapabildiği her şeyi installer da yapabilir.

## 4. Terimler

Yeni terimler `docs/glossary.md` sözlüğüne eklenmek üzere ayrıca bildirilmiştir; sözlükte zaten olan terimler (IPI, UPI, `install-config.yaml`, ROSA, NAT, subnet) burada tekrarlanmaz.

| Terim | Açıklama |
|---|---|
| paylaşılan sorumluluk modeli (shared responsibility model) | Bulut sağlayıcının altyapının güvenliğinden ("bulutun güvenliği"), müşterinin ise bulutta kurduğu şeyin güvenliğinden ("buluttaki güvenlik") sorumlu olduğu ayrım. |
| bölge (Region) / erişilebilirlik bölgesi (Availability Zone, AZ) | AWS'nin coğrafi bölgesi ve onun içindeki yalıtılmış veri merkezi grupları. |
| sanal özel bulut (Virtual Private Cloud, VPC) | Hesaptaki yalnızca size ait sanal IP ağı. AWS'de bölgeseldir; Google Cloud'da küreseldir. |
| internet gateway | Public subnet'leri internete bağlayan VPC bileşeni. |
| NAT gateway | Private subnet'lerden internete çıkışı sağlayan, saatlik ve işlenen veri miktarına göre ücretlenen yönetilen hizmet. |
| Elastic IP (EIP) | Hesaba ayrılan sabit public IPv4 adresi. Varsayılan kota bölge başına 5. |
| Elastic Load Balancing: Network Load Balancer (NLB), Classic Load Balancer (CLB) | AWS'nin yönetilen yük dengeleyicileri. IPI, API için iç ve dış NLB, router için varsayılan olarak bir CLB kullanır. |
| Elastic Block Store (EBS) | EC2 makinelerinin blok diskleri; makine dursa da var olduğu sürece ücretlenir. |
| Amazon S3 | Nesne depolama. Installer geçici bootstrap Ignition'ı ve image registry verisini burada tutar. |
| Route 53 public / private hosted zone | Bir alan adının DNS kayıtlarını tutan Route 53 kabı. Public zone internete açıktır ve IPI için zorunludur; private zone yalnızca bir VPC içinden çözülür. |
| NS delegasyonu (delegation) | Üst alan adının, bir alt alan adı için yetkili ad sunucularını gösteren NS kayıtları. |
| kök kullanıcı (root user) | AWS hesabını açan e-postanın, her şeye yetkili kimliği. Günlük işte kullanılmaz. |
| IAM kullanıcısı / IAM rolü / ilke (policy) | Kalıcı kimliği olan kullanıcı; geçici olarak üstlenilen kimlik; izinleri tanımlayan JSON belge. |
| erişim anahtarı (access key) | Programların kimlik doğrulaması için anahtar kimliği + gizli anahtar çifti. Paroladır. |
| çok faktörlü kimlik doğrulama (multi-factor authentication, MFA) | Parolaya ek ikinci bir doğrulama etkeni (ör. kimlik doğrulayıcı uygulama). |
| Service Quotas | Bölge başına kaynak üst sınırlarını gösteren ve artış talebi alan AWS hizmeti. |
| AWS Budgets / AWS Pricing Calculator | Harcama uyarısı veren bütçe hizmeti / kurulumdan önce maliyet tahmini yapılan resmî hesaplayıcı. |
| etiket (tag) | Kaynağa eklenen anahtar–değer çifti. Installer imhayı etiketlere dayanarak yapar; kurs ayrıca `course`, `owner`, `expires` ekler. |
| `infraID` | Installer'ın her kuruluma verdiği benzersiz kimlik (cluster adı + rastgele ek). Kaynakların etiketinde ve adında geçer; `metadata.json`'da saklanır. |
| `metadata.json` | Kurulum dizinindeki, imha için gereken kimlik bilgilerini (`infraID`, `clusterID`, bölge) tutan dosya. |
| yetim kaynak (orphan resource) | Cluster silindikten sonra hesapta kalan ve ücretlenmeye devam eden kaynak. |
| Cloud Credential Operator (CCO) | Cluster bileşenlerine bulut kimlik bilgisi dağıtan Operator. Kipleri: mint, passthrough, manual, manual + STS. |
| `CredentialsRequest` | Bir bileşenin ihtiyaç duyduğu bulut izinlerini bildiren cluster nesnesi; CCO bunu işler. |
| AWS Security Token Service (STS), `ccoctl` | Kısa ömürlü kimlik bilgisi hizmeti ve CCO'nun bu kip için kaynak oluşturan komut satırı aracı. |
| Machine API, `Machine`, `MachineSet` | Cluster'ın bulut makinelerini Kubernetes nesneleri olarak yöneten API. `Machine` tek bir makineyi, `MachineSet` aynı tipte makinelerden oluşan ölçeklenebilir bir grubu tanımlar. |
| `ControlPlaneMachineSet` | Control plane makinelerini yöneten tek nesne (`openshift-machine-api` namespace'inde). |
| Cluster API | Kubernetes'in altyapıyı Kubernetes nesneleriyle oluşturan alt projesi. 4.22 ve 5.0 installer'ı AWS altyapısını kendi iş istasyonunda çalıştırdığı geçici bir Cluster API ortamıyla oluşturur. |
| private cluster (`publish: Internal`) | API'si ve Route'ları internete açılmayan cluster. AWS'de mevcut private VPC ister. |
| AWS CloudFormation | AWS kaynaklarını şablonlarla yığın (stack) halinde oluşturan hizmet; AWS UPI belgesi bunu kullanır. |
| altyapıyı kod olarak yönetme (Infrastructure as Code, IaC) | Altyapının elle değil, sürüm kontrolündeki bildirimsel dosyalarla oluşturulması (Terraform, CloudFormation, Ansible). |

## 5. Konu Anlatımı

### 5.1 Bulut sorumluluk modeli ve hesap düzeni (S1)

**Sorun:** Veri merkezinde sunucunun kabloları, elektriği, işletim sistemi ve üzerindeki uygulama kurumun sorumluluğundadır. Bulutta bunların bir kısmı sağlayıcıya geçer. Hangi kısmı? Ve sağlayıcıya geçmeyen kısım nasıl düzenlenir?

**Cevap: paylaşılan sorumluluk.** AWS bunu "bulutun güvenliği AWS'de, buluttaki güvenlik müşteride" diye özetler; Google Cloud aynı modeli "paylaşılan sorumluluk ve paylaşılan kader" adıyla anlatır (bölüm 15). Bir OpenShift IPI kurulumu açısından:

| Katman | Kimin | Örnek |
|---|---|---|
| Fiziksel veri merkezi, donanım, hipervizör | Bulut sağlayıcı | AWS'nin EC2 sunucuları |
| Hesap: kimlikler, anahtarlar, MFA, bütçe | **Siz** | Kök kullanıcıyı kilitlemek, kurulum anahtarını korumak |
| Ağ tasarımı: bölge, CIDR, public/private, güvenlik kuralları | **Siz** (IPI'da installer sizin adınıza, sizin kararlarınızla) | `machineNetwork`, `publish` |
| Cluster: kurulum, güncelleme, yedek, izleme | **Siz** (self-managed) — ROSA'da Red Hat SRE | M19, M35 |
| Uygulamalar ve veriler | **Siz** | — |
| Fatura ve kaynakların temizliği | **Siz** | İmha disiplini (5.12) |

**Kurulum öncesi hesap düzeni** her bulutta aynı altı soruyu yanıtlar:

1. **Kimlik:** Kim yönetir, kurulum hangi kimlikle yapılır, her şeye yetkili kimlik nasıl kilitlenir?
2. **En az yetki:** Her kimlik yalnızca işi kadar yetki taşıyor mu? (Kurulumda bunun istisnası vardır: 5.3.)
3. **Ağ:** Hangi bölge, hangi CIDR, hangi portlar dışarıya açık?
4. **Kota:** Seçilen bölgede kurulumun istediği kaynaklar sığıyor mu?
5. **Bütçe uyarısı:** Harcama beklenenden yüksekse kim, ne zaman haberdar olur?
6. **Etiket:** Her kaynağın kime ait olduğu ve ne zaman silineceği üzerinde yazıyor mu?

**Kursun Google Cloud düzeni bir vaka çalışmasıdır.** Kursun prova ortamı `crc-host`, Google Cloud'da bu altı soruya verilmiş somut yanıtlardır (ENV-01 (GCP VM) rehberi; planlanan ENV-06 taban katmanının bugünkü uygulaması): tek proje; yalnızca IAP adres aralığına açık SSH kuralı (80/443/6443 internete açık değil); VM'e hiçbir Google Cloud hizmet hesabı verilmemesi (`--no-service-account`); en uzun çalışma süresi ve gece otomatik durdurma; kredileri hariç tutan bütçe uyarısı. LAB-17-01'de bu düzeni salt okunur komutlarla okur ve her kararın AWS karşılığını bulursunuz. Bu vakanın öğrettiği bir şey de **eksik olandır**: kursun GCP VM'inde etiket (label) yoktur; AWS dosyalarında ise `userTags` ile `course`, `owner`, `expires` etiketleri zorunlu tutulmuştur.

Karşılık tablosunun tamamı: [`architecture.md` T8](architecture.md#10-t8--bulut-hesabı-düzeni-gcp--aws-karşılıkları). En önemli iki fark:

- **Google Cloud'da VPC küreseldir, AWS'de bölgeseldir; AWS subnet'i tek bir AZ'ye bağlıdır.** Bu yüzden AWS IPI her AZ için ayrı public ve private subnet açar.
- **Google Cloud güvenlik duvarı kuralları VPC düzeyindedir ve ağ etiketiyle hedeflenir; AWS'de güvenlik grupları makinenin ağ arabirimine bağlanır.**

### 5.2 AWS yapı taşları (S2)

Bir IPI kurulumunun kullandığı AWS hizmetleri ve her birinin cluster'daki rolü:

| Hizmet | Cluster'daki rolü | M16'daki karşılığı |
|---|---|---|
| **IAM** | Kurulum kimliği; bootstrap, control plane ve worker makinelerinin rolleri; bileşen kimlikleri | — |
| **VPC, subnet, internet gateway, route table** | `machineNetwork`; node'ların bağlı olduğu ağ | Bare metal'deki fiziksel ağ |
| **NAT gateway + Elastic IP** | Private subnet'teki node'ların internete çıkışı | Kurumsal vekil sunucu / çıkış NAT'ı |
| **EC2** | Bootstrap, control plane ve worker makineleri | Sunucular |
| **EBS** | Makinelerin kök diskleri; PVC'lerin birimleri (EBS CSI sürücüsü) | Yerel disk / SAN |
| **Elastic Load Balancing** | API (6443, 22623) için NLB'ler; Ingress (80, 443) için CLB | M16'daki API ve Ingress yük dengeleyicileri |
| **Route 53** | `api`, `api-int`, `*.apps` kayıtları | M16'daki DNS kayıtları |
| **S3** | Geçici bootstrap Ignition'ı, image registry depolaması | UPI'daki Ignition HTTP sunucusu |
| **Service Quotas, AWS Budgets** | Kurulumun sığıp sığmadığı; harcama uyarısı | — |

Fark ettiyseniz bu tablonun sağ sütunu M18'de **sizin elle kuracağınız** her şeydir. IPI'ı anlamanın en kısa yolu budur: installer, M16'daki DNS + yük dengeleyici + ağ + sunucu + Ignition sunucusu listesini bulut API'leriyle sizin yerinize oluşturur.

### 5.3 Kimlik: kök kullanıcı, IAM kullanıcısı, uzun ömürlü anahtar (S2)

**Kök kullanıcı.** OpenShift belgesi, AWS hesabındaki kök kullanıcının çok yüksek yetkili olduğunu ve yalnızca ilk hesap ve faturalandırma ayarları, ilk kullanıcıları oluşturma ve hesabı güvenceye alma için kullanılmasını önerir (`installation-aws-iam-user.adoc`). AWS'nin kök kullanıcı önerileri: güçlü parola, MFA, kök kullanıcı için erişim anahtarı **oluşturmamak** (ENV-10 Faz A.1).

**Kurulum kimliği.** Belge kurulum için **ikincil bir IAM yönetici kullanıcısı** ister:

- Kullanıcıya programatik erişim (erişim anahtarı) verilir.
- `AdministratorAccess` ilkesi bağlanır. Gerekçe: cluster'ın her bileşene yalnızca ihtiyaç duyduğu kimliği üretebilmesi (mint kipi, 5.9). Bütün izinleri tek tek içeren özel bir ilke mümkündür ama **tercih edilen yol değildir**; o zaman bütün bileşenler aynı kimliği kullanır.
- **MFA cihazıyla üretilmiş geçici oturum token'ı kullanılamaz**: cluster, verdiğiniz kimliği yaşamı boyunca AWS kaynağı oluşturmak için kullanmaya devam eder; bu yüzden anahtar tabanlı, uzun ömürlü kimlik gerekir.

Belgedeki izin listesi (`installation-aws-permissions.adoc`) EC2, ağ, ELB, IAM, Route 53, S3, etiketleme ve silme izinlerini ayrı başlıklarla sayar; mevcut VPC kullanıyorsanız ağ oluşturma izinlerine gerek kalmaz. İlginç bir ayrıntı: imha için IAM kullanıcısının `us-east-1` bölgesinde `tag:GetResources` iznine ihtiyacı vardır, çünkü installer küresel hizmetler için bu bölgede işlem yapar.

> **Not — Bir çelişki ve kursun yaklaşımı:** AWS mümkün olduğunda uzun ömürlü anahtar yerine geçici kimlik önerir; OpenShift'in varsayılan kipi ise uzun ömürlü bir yönetici anahtarı ister ve bunu cluster içinde `kube-system/aws-creds` secret'ında tutar. Kurs riski şöyle azaltır: anahtar yalnızca konsol erişimi olmayan `ocp-installer` kullanıcısındadır; her imhadan sonra anahtar devre dışı bırakılır (ENV-10 Faz I.7); uzun ömürlü anahtarın cluster'a hiç girmediği yol `credentialsMode: Manual` + STS olarak gösterilir (5.9). Kurumsal ortamda kimlik politikası kurulum yöntemini belirleyebilir; bu bir mülakat sorusudur.

Belge ayrıca kurulumdan sonra `AdministratorAccess` ilkesinin kaldırılabileceğini "isteğe bağlı" olarak belirtir (`installation-launching-installer.adoc`). Kurs bunu kısa ömürlü cluster'larda önermez: `destroy cluster` aynı kimliği kullanır.

### 5.4 DNS: Route 53 public hosted zone ve delegasyon (S2)

**Sorun:** Cluster'ın adresleri `api.<cluster>.<baseDomain>` ve `*.apps.<cluster>.<baseDomain>` biçimindedir (M16 5.6). Installer bu kayıtları yazabilmek için bir DNS sunucusunu yönetebilmelidir. Hangisini?

**Cevap:** Belge, kurulumda kullanılan AWS hesabında, alan adı için **yetkili (authoritative), ayrılmış bir public hosted zone** ister (`installation-aws-route53.adoc`). Installer bu zone'a `api` ve `*.apps` kayıtlarını yazar; ayrıca kendi oluşturduğu private zone'a `api`, `api-int` ve `*.apps` kayıtlarını koyar.

Bir zone'un "yetkili" olması, internetteki çözücülerin o adı sorduğunda Route 53'ün ad sunucularına yönlendirilmesi demektir. Bunu sağlayan şey **NS delegasyonudur**:

```text
.                       (kök)
└── com.                (TLD ad sunucuları)
    └── example.com.    (üst alan adı: mevcut DNS sağlayıcınız)
        └── aws.example.com.   NS → ns-…awsdns-….com/.net/.org/.co.uk  (Route 53)
            ├── api.ocp.aws.example.com.     → dış NLB         (installer yazar)
            └── *.apps.ocp.aws.example.com.  → router CLB      (Ingress Operator yazar)
```

Üç yol vardır (ayrıntı ENV-10 Faz B.1): **alt alan adı devri** (önerilen; yalnızca `aws.example.com` Route 53'e devredilir, üst alan adının e-posta ve web kayıtlarına dokunulmaz), alan adının tamamını Route 53'e taşımak, Route 53'ten yeni alan adı almak (ayrı ücret). Doğrulama `dig` ile yapılır: `dig +short NS aws.example.com` Route 53'ün dört ad sunucusunu, `dig +trace` kökten başlayan delegasyon zincirini gösterir (LAB-17-03).

> **Uyarı — İlk ücretli adım:** Hosted zone oluşturduğunuz anda aylık zone ücreti başlar ve cluster olmasa da zone'u silene kadar sürer. AWS'nin fiyat sayfasına göre (2026-12-08), oluşturulduktan sonraki **12 saat içinde silinen** bir zone ücretlendirilmez; aylık zone ücreti kısmi ay için bölünmez. Yani "bir deneyip sileyim" ile "bir ay tutayım" aynı faturayı doğurmaz; kararı bilerek verin.

### 5.5 Kota ve maliyet: ne ücretlenir, nasıl hesaplanır (S3)

**Kota.** Her AWS hesabının bölge başına kaynak üst sınırları vardır. Belge, varsayılan sınırların kurulumu etkileyebileceğini ve bazı bölgelerde veya birden çok cluster'da ek kota istemeniz gerekebileceğini söyler (`installation-aws-limits.adoc`). Kursu en çok etkileyen üç sınır:

| Kaynak | Kurulumun istediği | Varsayılan sınır | Dikkat |
|---|---|---|---|
| Elastic IP | AZ başına 1 (NAT gateway'ler için) | **Bölge başına 5** (AWS EC2 belgesi) | OpenShift tablosu "5 EIPs per account" yazar; AWS'nin kendi sayfası bölge başına der — birincil kaynak AWS'dir. Beşten fazla AZ'li bölgede ve **`us-east-1`'de kota artışı zorunludur** |
| vCPU (standart aileler) | Kurulum anında bootstrap dahil: varsayılan dosya **28**, küçük dosya **20** | Hesaba göre değişir | Belge 1 + 3 + 3 makinenin yeni hesap sınırına sığdığını söyler; kendi hesabınızda kontrol edin. Installer'ın kendi kota kontrolü bootstrap'ı saymaz (varsayılan dosyada 24); kontrol geçse bile 28'e yetecek boş kota bırakın |
| VPC | 1 | Bölge başına 5 | Her cluster kendi VPC'sini açar |

Diğer sınırlar (NAT gateway, yük dengeleyici, ENI, güvenlik grubu, S3) ve kursun iki dosyası için tam kota hesabı: [`architecture.md` T4](architecture.md#7-t4--kaynak-envanteri-kim-oluşturur-ne-ücretlenir). Kontrol `aws service-quotas` ve `scripts/m17/aws-preflight.sh` ile salt okunur yapılır (LAB-17-04).

**Ne ücretlenir — fiyatsız bir harita.** Bu modül tutar yazmaz; tutar bölgeye ve zamana göre değişir. Önemli olan **hangi kaynağın, ne zaman ücret doğurduğunu** bilmektir:

| Ücret sürücüsü | Ne zaman ücretlenir | Makineleri durdurunca durur mu? |
|---|---|---|
| EC2 instance'ları (bootstrap, control plane, worker) | Çalıştıkları sürece, tipe göre | Evet |
| EBS birimleri (kök diskler, PVC'ler) | **Var oldukları sürece** | **Hayır** |
| NAT gateway (AZ başına) | Var olduğu her saat + işlediği veri | **Hayır** |
| Public IPv4 / Elastic IP | AWS bütün public IPv4 adreslerini ücretlendirir; boşta duran EIP dahil | **Hayır** |
| Yük dengeleyiciler (2 NLB + 1 CLB + her `LoadBalancer` Service) | Var oldukları sürece + kullanım | **Hayır** |
| Route 53 zone'ları (sizin public zone'unuz + installer'ın private zone'u) ve sorgular | Aylık + sorgu | **Hayır** |
| S3 bucket'ları | Depolanan veri + istekler | **Hayır** |
| Veri aktarımı | İnternete çıkış, AZ'ler arası trafik | Kullanıma bağlı |
| İş istasyonu (`crc-host`) | Ayrı Google Cloud faturası | ENV-01 rehberi |

**Nasıl hesaplanır.** AWS Pricing Calculator (<https://calculator.aws/>) ile, seçtiğiniz bölge ve **planladığınız saat sayısı** için: EC2 (control plane ve worker ayrı satırlar, bootstrap kısa süre), EBS (makine sayısı × kök disk boyutu; installer varsayılanı 120 GiB `gp3`), VPC (NAT gateway sayısı, public IPv4 adresleri), Elastic Load Balancing (2 NLB + 1 CLB), Route 53 (2 zone), S3 (küçük). Sonucu **iki sayı** olarak yazın: "oturum başına" ve "unutulursa günlük". İkinci sayı imha disiplininin gerekçesidir. Birim fiyat sayfaları: EC2 <https://aws.amazon.com/ec2/pricing/on-demand/>, EBS <https://aws.amazon.com/ebs/pricing/>, VPC (NAT, public IPv4) <https://aws.amazon.com/vpc/pricing/>, ELB <https://aws.amazon.com/elasticloadbalancing/pricing/>, Route 53 <https://aws.amazon.com/route53/pricing/>, S3 <https://aws.amazon.com/s3/pricing/>. Çalışma sayfası: `labs/files/lab-17-04/cost-worksheet.md` (fiyat hücreleri boş; tarih ve kaynak URL sütunu zorunlu).

> **Uyarı — Bütçe uyarısı fren değildir:** AWS'de harcamayı kendiliğinden durduran bir tavan yoktur. AWS Budgets yalnızca uyarır ve verisi günde birkaç kez güncellenir (ENV-10 Faz 0.2). Bir oturumun maliyeti bütçede ertesi gün görünebilir. Sizi koruyan asıl önlem, kurulumla aynı gün yapılan imha ve yetim taramasıdır (5.12).

### 5.6 IPI mimarisi (S4)

Kursun varsayılan dosyasıyla (`install-config.aws-default.yaml`) kurulan cluster'ın bulut görünümü: [`architecture.md` D5](architecture.md#2-d5--aws-ipi-referans-mimarisi). Özetle:

- **Ağ:** Installer bir VPC (`10.0.0.0/16`) açar; bölgedeki **her AZ için** bir public ve bir private subnet, her public subnet'e bir NAT gateway ve onun Elastic IP'sini koyar. Bir internet gateway ve S3'e erişim için bir VPC gateway endpoint ekler.
- **Makineler:** Bir geçici bootstrap, üç control plane (her biri farklı AZ'de) ve üç worker. Makineler private subnet'lerdedir; tek istisna bootstrap'tır: `publish: External` olduğunda public IP ile public subnet'e yerleşir ve control plane ile aynı instance tipini kullanır (installer kaynağı `pkg/asset/machines/aws/awsmachines.go`).
- **Uç noktalar:** `api` için dış NLB (6443), `api-int` için iç NLB (6443 ve 22623), `*.apps` için router'ın Classic LB'si (80, 443). M16'daki "API yük dengeleyici" ve "Ingress yük dengeleyici" tam olarak bunlardır; 22623'ün yalnızca iç NLB'de olması M16'daki "machine config server dışarı açılmaz" kuralının bulut karşılığıdır.
- **DNS:** Sizin public zone'unuza `api` ve `*.apps`; installer'ın oluşturduğu private zone'a `api`, `api-int`, `*.apps`.
- **Depolama:** Her makinenin EBS kök diski; image registry için bir S3 bucket'ı; PVC'ler için EBS CSI sürücüsü.

**Topoloji seçenekleri.** Varsayılan 3 control plane + 3 worker'dır (`installation-aws-limits.adoc`). AWS'de üç node'lu compact cluster (`compute.replicas: 0`; control plane node'ları iş yükü de çalıştırır ve bu yüzden ek abonelik gerektirir) ve tek node'lu OpenShift (x86_64 ve AArch64) belgelenmiştir. Kurs HA topolojisini kullanır; çünkü Machine API'yi ve AZ dağılımını göstermek bu modülün amacıdır.

> **Not — Varsayılan instance tipine güvenmeyin:** Belgenin kota tablosu worker için `m6i.large`, control plane ve bootstrap için `m6i.xlarge` yazar; installer kaynak kodu (4.22 ve 5.0) ise HA topolojide control plane **ve** worker için `m6i.xlarge` (yoksa `m5.xlarge`), tek node'da `2xlarge` seçer (`pkg/types/aws/defaults/platform.go`). İki resmî kaynak çelişiyor. Kurs bu yüzden bütün `install-config` dosyalarında `type` alanını açıkça yazar. Installer ayrıca makine havuzunu doğrularken control plane için en az 4 vCPU / 16 GiB, worker için en az 2 vCPU / 8 GiB ister (`pkg/asset/installconfig/aws/validation.go`).

### 5.7 `install-config.yaml`: AWS alanları ve kursun dosyaları (S4)

M16'da `platform: none` ile genel bir `install-config.yaml` gördünüz. AWS'de dosya aynı iskeleti taşır; fark `platform.aws` bloğu ve makine havuzlarının `platform.aws` alanlarıdır. Kursun hazır dosyaları [`labs/files/lab-17-05/`](labs/files/lab-17-05/) altındadır; varsayılan dosyanın gövdesi:

```yaml
apiVersion: v1
baseDomain: <BASE_DOMAIN>
metadata:
  name: <CLUSTER_NAME>
controlPlane:
  name: master
  architecture: amd64
  hyperthreading: Enabled
  replicas: 3
  platform:
    aws:
      type: m6i.xlarge
compute:
  - name: worker
    architecture: amd64
    hyperthreading: Enabled
    replicas: 3
    platform:
      aws:
        type: m6i.xlarge
networking:
  networkType: OVNKubernetes
  clusterNetwork:
    - cidr: 10.128.0.0/14
      hostPrefix: 23
  serviceNetwork:
    - 172.30.0.0/16
  machineNetwork:
    - cidr: 10.0.0.0/16
platform:
  aws:
    region: <AWS_REGION>
    userTags:
      course: openshift-m17
      owner: <OWNER_TAG>
      expires: "<EXPIRY_DATE>"
    propagateUserTags: true
publish: External
pullSecret: '<PULL_SECRET_JSON>'
sshKey: '<SSH_PUBLIC_KEY>'
```

**AWS'ye özgü alanlar:**

- `platform.aws.region`: Cluster'ın bölgesi. AWS CLI'nin `AWS_REGION` değeriyle aynı olmalıdır; installer bölgeyi buradan okur.
- `controlPlane.platform.aws.type`, `compute[].platform.aws.type`: Instance tipi. Kurs her zaman açıkça yazar (5.6).
- `…platform.aws.zones`: Makine havuzunun yerleşeceği AZ listesi. Verilmezse bölgedeki uygun AZ'ler kullanılır. Küçük dosya her iki havuza tek bir AZ yazar; amaç tek NAT gateway / tek EIP'dir (installer subnet ve NAT'ı yalnızca havuzların kullandığı AZ'ler için açar, `pkg/asset/manifests/aws/zones.go`; kaynak koddan, ilk gerçek kurulumda gözlemle teyit edilecek) ve bedeli AZ yedekliliğinin kaybıdır.
- `networking.machineNetwork`: Installer'ın açacağı VPC'nin CIDR'ı. Mevcut VPC'de subnet'lerin CIDR'larını kapsamalıdır. `clusterNetwork` ve `serviceNetwork` ile çakışmamalıdır (M16 5.1).
- `platform.aws.userTags`: Installer'ın oluşturduğu **her kaynağa** eklenen etiketler; en çok 25 kullanıcı etiketi (kalan 25 OpenShift'e ayrılmıştır). Kurs `course`, `owner`, `expires` ekler: kaynağın kime ait olduğu ve ne zaman silinmesi gerektiği AWS konsolunda her kaynağın üzerinde görünür. `expires` değeri tırnak içinde yazılır (`"2026-12-09"`); tırnaksız bir tarih YAML'da metin değil tarih türü olarak okunabilir, etiket değerleri ise metin olmalıdır.
- `platform.aws.propagateUserTags`: Cluster içindeki Operator'ların sonradan oluşturduğu kaynaklara (EBS birimleri, `LoadBalancer` Service'lerinin yük dengeleyicileri) da aynı etiketlerin eklenmesi.
- `platform.aws.lbType`: Router yük dengeleyicisinin türü, `Classic` veya `NLB`. Verilmezse `Classic` (dual-stack'te `NLB`).
- `platform.aws.vpc.subnets`: Mevcut VPC'ye kurulumda kullanılacak subnet'ler (isteğe bağlı rollerle). Verilirse installer VPC açmaz.
- `publish`: `External` (varsayılan; API ve Route'lar internetten erişilebilir) veya `Internal` (private cluster; 5.14).
- `credentialsMode`: Boş (CCO kendisi belirler, mint'i tercih eder), `Mint`, `Passthrough` veya `Manual` (5.9).

**Kursun beş dosyası** ve hangisinin ne zaman kullanılacağı: [`architecture.md` T6](architecture.md#9-t6--ipi-varyantları-varsayılan-küçük-mevcut-vpc-private-sts). Ana yol `aws-default`; dar bütçe `aws-small`; isteğe bağlı `aws-sts`; `aws-existing-vpc` ve `aws-private` yalnızca okuma ve karşılaştırma içindir.

**Dosyanın yaşam döngüsü (M16'dan hatırlatma):**

```text
install-config.yaml ── create manifests ──► manifests/, openshift/  (install-config.yaml TÜKETİLİR)
                         │                   └─ openshift/99_openshift-cluster-api_master-machines-*.yaml
                         │                      openshift/99_openshift-machine-api_master-control-plane-machine-set.yaml
                         │                      openshift/99_openshift-cluster-api_worker-machineset-*.yaml
                         └── create cluster ──► AWS kaynakları + çalışan cluster + auth/ + metadata.json
```

- `openshift-install create install-config` etkileşimlidir; AWS için profil yoksa erişim anahtarını, bölgeyi ve Route 53'teki temel alan adını sorar (`installation-initializing.adoc`). Hesaba bağlanmadan çalışamaz ve instance tiplerini dosyaya açıkça yazmaz; bu yüzden kurs hazır dosyaları kullanır. 5.0'da etkileşimli yol için iş istasyonundan `ec2.us-east-1.amazonaws.com:443` adresine çıkış gerekir (bölge listesini almak için).
- `openshift-install create manifests` **AWS kaynağı oluşturmaz**, ama kimlik bilgisi ister ve AWS'ye salt okunur doğrulama sorguları yapar: installer dosyayı yüklerken AWS platformunu doğrular (instance tiplerinin vCPU/bellek asgarisi, AMI, verilmişse subnet'ler; `pkg/asset/installconfig/installconfig.go`, `pkg/asset/installconfig/aws/validation.go`). Route 53 zone kontrolü ise `create cluster` sırasında yapılır (`platformprovisioncheck.go`). Bu, LAB-17-05'te kurulum yapmadan manifest'leri inceleyebilmenizi sağlar.
- Installer dosyayı okuduktan sonra **siler**. Yedeği önce, repo dışında ve `600` izniyle alın; pull secret içerir.

### 5.8 Kurulum akışı: iş istasyonundan CVO'ya (S5)

M16'daki on adımlık bootstrap sırası AWS'de değişmez; değişen, bu adımların **kim tarafından ve nerede** yapıldığıdır. Sıra diyagramı: [`architecture.md` D6](architecture.md#3-d6--ipi-kurulum-akışı).

1. **İş istasyonunda dosya dönüşümü.** `install-config.yaml` → manifest'ler → Ignition dosyaları. AWS'ye salt okunur doğrulama sorguları; ardından Route 53 public zone ve izin kontrolü.
2. **Yerel Cluster API ortamı.** 4.22 ve 5.0 installer'ı AWS altyapısını **Cluster API AWS sağlayıcısıyla** oluşturur. Program iş istasyonunda geçici bir `kube-apiserver` ve `etcd` başlatır ("Started local control plane with envtest" logu), altyapıyı bu yerel ortamdaki denetleyicilere oluşturtur ve logları kurulum dizinindeki `.clusterapi_output/` altına yazar. Önceki sürümlerden kalma Terraform dosyaları AWS için artık yoktur (installer kaynak kodu). Bu yüzden kurulum sürerken iş istasyonu **açık kalmalıdır** (`tmux` önerisi, LAB-17-06).
3. **AWS'de altyapı.** VPC, subnet'ler, NAT gateway'ler, güvenlik grupları, iki NLB, private zone ve kayıtlar, IAM rolleri ve instance profilleri, bootstrap Ignition'ını tutan geçici S3 nesnesi; ardından bootstrap ve üç control plane instance'ı.
4. **Bootstrap.** Bootstrap makinesi geçici etcd ve geçici control plane'i başlatır; control plane makineleri Ignition içeriklerini `api-int:22623` üzerinden alır; kalıcı control plane kurulur ve devir yapılır (M16 5.2).
5. **Bootstrap'ın sökülmesi.** `bootstrap-complete` olduğunda installer bootstrap instance'ını ve S3'teki Ignition nesnesini siler.
6. **Worker'lar.** Cluster içindeki **Machine API**, kurulum manifest'lerindeki `MachineSet`'lerden worker instance'larını oluşturur (5.10). Worker'ları installer değil, cluster açar.
7. **Operator'lar.** CVO release image'daki manifest'leri uygular. Ingress Operator router'ı kurar; router'ın `LoadBalancer` Service'i için AWS'de Classic LB açılır ve `*.apps` kaydı yazılır. Image registry Operator S3 bucket'ını oluşturur.
8. **Bitiş.** Bütün ClusterOperator'lar hazır olunca komut `INFO Install complete!` yazar, `auth/kubeconfig` ve `kubeadmin` parolasını bildirir. `--skip-password-print` bayrağı parolanın terminale basılmasını engeller (LAB-17-06 Adım 4).

**Bekleme.** Belgedeki örnek çıktı `Time elapsed: 36m22s` gösterir (`installation-launching-installer.adoc`); bu bir örnektir. Kursun kendi süresi **doğrulanmalı**; ölçüm `field-notes.md`'ye yazılır. Sınıfta bu bekleme S5–S6 ile doldurulur.

**İki kural:**

- Belge `create cluster` komutunun **yalnızca bir kez**, ilk kurulumda çalıştırılabileceğini söyler. Komut yarıda kesilirse aynı dizinle `openshift-install wait-for bootstrap-complete` ve `wait-for install-complete` ile beklemeye devam edilir; kurulum gerçekten başarısızsa log toplanır ve **imha edilir**.
- Belge, kurulum programının ve oluşturduğu dosyaların cluster'ı silmek için **gerekli** olduğunu söyler. Kurulum dizinini ve aynı sürüm `openshift-install` programını imha bitene kadar silmeyin.

### 5.9 Kimlik bilgisi kipleri (S6)

**Sorun:** Cluster kurulduktan sonra da AWS ile konuşmaya devam eder: Machine API makine açar, Ingress yük dengeleyici ister, EBS CSI sürücüsü disk oluşturur, registry S3'e yazar. Bu bileşenler hangi kimliği kullanır?

**Cevap: Cloud Credential Operator (CCO).** Her bileşen ihtiyaç duyduğu izinleri bir `CredentialsRequest` nesnesiyle bildirir; CCO bu istekleri seçilen **kipe** göre karşılar (`cco-mode-about.adoc`):

- **Mint:** CCO, verdiğiniz yönetici kimliğiyle her bileşen için yalnızca gereken izinleri taşıyan yeni kimlikler üretir. Yönetici kimliği `kube-system` namespace'inde `aws-creds` secret'ında tutulur; isterseniz kurulumdan sonra kaldırılabilir (o zaman güncellemelerdeki yeni izinleri siz yönetirsiniz).
- **Passthrough:** Yönetici kimliği bileşenlere aynen verilir.
- **Manual (uzun ömürlü):** Bileşen kimliklerini siz oluşturur ve yönetirsiniz.
- **Manual + kısa ömürlü (STS):** `ccoctl` aracı hesabınızda bir OIDC kimlik sağlayıcısı, bir S3 bucket'ı ve bileşen başına IAM rolleri oluşturur; bileşenler kısa ömürlü token'larla bu rolleri üstlenir. Cluster'da uzun ömürlü anahtar **kalmaz**.

`credentialsMode` boşsa CCO kimliğin önce mint için, yetmezse passthrough için yeterli olup olmadığına bakar; AWS'de yetersiz kimlik kurulumu erken durdurur ve eksik izinleri gösterir (`cco-about-default-behaviors.adoc`). Kursun ana dosyaları bu alanı boş bırakır.

Akış diyagramı ve dört kipin tablosu: [`architecture.md` D7 ve T7](architecture.md#4-d7--kimlik-bilgisi-akışı). STS'nin adımları `install-config.aws-sts.yaml` dosyasının başında ve ENV-10 Faz E.4'tedir.

> **Uyarı — STS ek ve kalıcı kaynak bırakır:** `ccoctl aws create-all` OIDC sağlayıcısı, OIDC belgeleri için bir S3 bucket'ı (varsayılan olarak herkese açık; `--create-private-s3-bucket` ile özel, ama o zaman herkese açık bir CloudFront dağıtımı) ve IAM rolleri oluşturur. Bunları `destroy cluster` **silmez**; `ccoctl aws delete` ile ayrıca silersiniz (`cco-ccoctl-creating-at-once.adoc`).

### 5.10 Machine API'ye ilk bakış (S6)

Bare metal'de bir sunucu rafa takılır; AWS'de bir API çağrısıyla doğar. OpenShift bu farkı **Machine API** ile kullanır: bulut makinelerini Kubernetes nesneleri olarak tanımlar ve bir denetleyici nesneyle gerçeği eşitler.

| Nesne | Ne tanımlar | AWS'deki karşılığı |
|---|---|---|
| `Machine` | Tek bir makine: instance tipi, AZ, subnet, AMI, güvenlik grupları | Bir EC2 instance'ı (ve kök EBS diski) |
| `MachineSet` | Aynı tanımdan `replicas` kadar `Machine` | Bir AZ'deki worker grubu (kursta AZ başına bir `MachineSet`) |
| `ControlPlaneMachineSet` | Control plane makinelerinin tamamı | Üç control plane instance'ı |
| `Node` | Kubernetes'in gördüğü düğüm | Instance'ın içindeki kubelet |

Kurulum manifest'lerinde bu nesneler dosya olarak görünür: `openshift/99_openshift-cluster-api_master-machines-*.yaml`, `openshift/99_openshift-machine-api_master-control-plane-machine-set.yaml`, `openshift/99_openshift-cluster-api_worker-machineset-*.yaml` (`pkg/asset/machines/master.go`, `worker.go`). LAB-17-05'te bunları kurulum yapmadan okursunuz; LAB-17-07'de çalışan cluster'da `oc get machinesets,machines -n openshift-machine-api` ile aynı nesneleri ve AWS'deki instance'ları eşler, bir `MachineSet`'i ölçeklersiniz. Derinlik (`MachineHealthCheck`, otomatik ölçekleme, yeni `MachineSet` yazma) M19 ve M32'dedir.

> **İpucu:** "Worker'ı silsem ne olur?" sorusunun yanıtı Machine API'dedir, ama sanıldığı kadar otomatik değildir. Bir worker instance'ını AWS konsolundan sonlandırırsanız ilgili `Machine` `Failed` aşamasına geçer. `MachineSet` bu Failed makineyi replika saymayı sürdürür ve **kendiliğinden yeni makine açmaz**. Yeni makine yalnızca bir `MachineHealthCheck` (MHC) tanımlıysa ya da Failed makineyi `oc delete machine <ad> -n openshift-machine-api` ile siz silerseniz açılır. Kümenizde MHC olup olmadığını `oc get machinehealthchecks -n openshift-machine-api` ile görürsünüz (installer'ın kurulum manifest'leri MHC üretmez; varsayılan kümede çalışma zamanında bir MHC bulunup bulunmadığı **doğrulanmalı**, bu yüzden komutla kontrol edin). Kalıcı küçültme `MachineSet`'in `replicas` değeriyle yapılır, konsolla değil.

### 5.11 Kurulum sonrası: bulut kaynağı ↔ cluster nesnesi (S7)

Kurulum bittiğinde hesabınızda onlarca kaynak vardır. Her birinin **kim tarafından** oluşturulduğunu bilmek hem sorun gidermenin hem imhanın temelidir:

| AWS'de gördüğünüz | Kim oluşturdu | Cluster'da karşılığı |
|---|---|---|
| VPC, subnet, NAT, EIP, güvenlik grupları, API NLB'leri, private zone, `api`/`api-int` kayıtları, IAM rolleri | Installer (yerel Cluster API) | `oc get infrastructure cluster -o yaml` (`infraID`, platform durumu) |
| Control plane instance'ları | Installer | `ControlPlaneMachineSet`, `Machine` (`master`), `Node` |
| Worker instance'ları | Machine API | `MachineSet`, `Machine` (`worker`), `Node` |
| Router'ın Classic LB'si | Cloud controller manager, Ingress Operator'ın `LoadBalancer` Service'i için | `Service router-default` (`openshift-ingress`) |
| `*.apps` kayıtları | Ingress Operator | `DNSRecord` nesneleri (`openshift-ingress-operator`) |
| Image registry S3 bucket'ı | Image registry Operator | `configs.imageregistry.operator.openshift.io/cluster` |
| PVC'lerin EBS birimleri | AWS EBS CSI sürücüsü | `PersistentVolume` |
| Bileşen IAM kullanıcıları (mint) | CCO | `CredentialsRequest` nesneleri |

LAB-17-07 bu tabloyu kanıtla doldurur (hangi satırların **doğrulanmalı** olduğu orada işaretlidir). İmha sırasında bunun pratik sonucu şudur: cluster'ın **kendisinin** açtığı kaynaklar (örneğin sizin oluşturduğunuz bir `LoadBalancer` Service'in yük dengeleyicisi) etiketlerle bulunur ve silinir; etiketsiz kalanlar yetim olabilir (5.12).

### 5.12 İmha disiplini (S8)

**Sorun:** OpenShift Local'ı `crc stop` ile durdurur, VM'i kapatırsınız. AWS'deki cluster bir VM değildir; birbirine bağlı onlarca kaynaktır ve bunların çoğu makineler dursa bile ücretlenir (5.5 tablosu). Ayrıca makineleri rastgele durdurmak cluster'ı bozabilir (sertifika döngüsü, CSR'lar).

**Kural: aynı gün kur, aynı gün imha et.** Hazırda bekletme (hibernation) belgelenmiş bir prosedürdür ama kurulumdan en az 24 saat sonra uygulanabilir, etcd yedeği ister ve EC2 dışındaki ücretleri durdurmaz (ENV-10 Faz H.3); kursun günlük oturum düzeninde kullanılmaz.

İmha akışı ([`architecture.md` D8](architecture.md#6-d8--imha-akışı-ve-yetim-kaynak-noktaları)):

1. **Kanıtı alın** (temizlenmiş çıktılar). İmha geri alınamaz.
2. **`metadata.json`'ı ayrı bir dizine kopyalayın.** Başarılı bir `destroy cluster`, kurulum dizinindeki küme varlıklarını (`metadata.json` dahil), durum dosyasını ve `.clusterapi_output/` dizinini siler (`cmd/openshift-install/destroy.go`); yetim taraması bu dosyaya ihtiyaç duyar.
3. **`openshift-install destroy cluster --dir <kurulum-dizini>`** — aynı sürüm program, aynı dizin. Komut hata verirse aynı sürüm installer ve aynı dizinle yeniden çalıştırın; ardından yetim taramasını yapın (4. adım).
4. **Yetim taraması:** `scripts/m17/aws-orphan-scan.sh` installer'ın etiketlerini (`kubernetes.io/cluster/<infraID>`, `sigs.k8s.io/cluster-api-provider-aws/cluster/<infraID>`, `openshiftClusterID`), API yük dengeleyici adlarını, IAM adlarını ve Route 53 kayıtlarını **salt okunur** tarar.
5. **STS kullandıysanız:** `ccoctl aws delete`.
6. **Sayım:** Bölgede instance, EBS, EIP, NAT, yük dengeleyici, cluster VPC'si (varsayılan VPC hariç), bucket ve private zone sayısının sıfır olduğunu salt okunur sorgularla kanıtlayın.
7. **Kurulum anahtarını devre dışı bırakın.**
8. **Ertesi gün faturaya bakın** (ücretler gecikmeli yansır).

Belge ayrıca imhadan sonra bulut sağlayıcıda düzgün silinmemiş kaynakları kontrol etmenizi, bazı kaynakların installer oluşturmadığı veya erişemediği için kalabileceğini söyler (`installation-uninstall-clouds.adoc`). Prosedür LAB-17-08'de ve ENV-10 Faz I'dadır.

> **Uyarı — Kurulum dizinini kaybetmek:** `metadata.json` ve kurulum dizini kaybolursa `destroy cluster` neyi sileceğini bilemez. Kalıntılar `aws-orphan-scan.sh --infra-id <ID> --region <bölge>` ile bulunur ve konsoldan elle, sahibinden emin olarak silinir. Bu yüzden kurulum dizini imha bitene kadar kutsaldır.

### 5.13 Kurulum teşhisi (S8)

Bir IPI kurulumu en sık şu üç aşamada başarısız olur:

| Aşama | Tipik neden | Nereye bakılır |
|---|---|---|
| Başlamadan önce (doğrulama) | Yanlış profil/kimlik, eksik izin, `baseDomain` için public zone yok veya private, instance tipi bölgede yok, bölge hesapta etkin değil | Komutun ilk hata iletisi; `aws sts get-caller-identity`; `aws-preflight.sh` |
| Altyapı oluşturulurken | Kota (vCPU, EIP, VPC); AWS API hataları | `.openshift_install.log`; `.clusterapi_output/` logları; AWS konsolu |
| Bootstrap sırasında | Node'lar image çekemiyor, DNS/NAT sorunu, Ignition alınamıyor | `openshift-install gather bootstrap --dir <dizin>` (IPI'da adresleri ve kendi ürettiği bootstrap SSH anahtarını installer bilir; kendi anahtarınız `ssh-agent`'ta olursa control plane loglarına erişim kolaylaşır) |
| Bootstrap sonrası | Bir ClusterOperator hazır olmuyor | `openshift-install wait-for install-complete`; `oc get co`; `oc adm must-gather` |

Belge, AWS'de yetersiz izinle başlayan kurulumun **erken durduğunu ve eksik izinleri gösterdiğini** söyler (`cco-about-default-behaviors.adoc`). `--log-level=debug` ayrıntıyı artırır; `.openshift_install.log` her zaman ayrıntılıdır ama kurulum `--skip-password-print` bayrağı olmadan ya da `wait-for install-complete` ile biterse `kubeadmin` parolasını içerir; her durumda sır gibi ele alın ve paylaşmadan önce maskeleyin. Başarısız bir kurulumun **ardından da** imha zorunludur: oluşturulan kaynaklar kendiliğinden silinmez. LAB-17-09 kayıtlı kanıt üzerinden teşhis çalışmasıdır.

### 5.14 Karşılaştırmalar: UPI, mevcut VPC, private, STS, ROSA, AWS bare metal, GCP IPI (S9)

AWS'ye OpenShift getirmenin tek yolu IPI değildir. Hangisinin seçileceği altyapı sahipliği, ağ politikası, kimlik politikası ve işletim modeline bağlıdır.

| Seçenek | Kısaca | Ne zaman |
|---|---|---|
| **IPI (varsayılan)** | Installer VPC'den DNS'e her şeyi oluşturur | Kursun ana yolu; hızlı, tekrarlanabilir |
| **IPI, mevcut VPC** | `platform.aws.vpc.subnets`; ağı kurumun ağ ekibi hazırlar | Kurumsal ağ standardı, paylaşılan VPC, mevcut bağlantılar |
| **IPI, private cluster** | `publish: Internal`; mevcut private VPC; public subnet, public LB ve public zone yok; installer VPC'ye erişen bir yerden çalışır | API ve uygulamalar internete açılmamalı |
| **IPI + Manual/STS** | Uzun ömürlü anahtar cluster'da yok | Kimlik politikası uzun ömürlü anahtarı yasaklıyor |
| **UPI (CloudFormation)** | Altyapıyı şablonlarla siz kurarsınız; bootstrap'ı silme, CSR onayı, Ingress DNS elle | Altyapı tamamen kurumun süreçlerinde; installer'ın oluşturamadığı düzenler |
| **ROSA** | Yönetilen hizmet; AWS ve Red Hat birlikte işletir; Red Hat SRE kurulum, bakım, yükseltme; `rosa` CLI | İşletim yükünü devretmek; fatura AWS'den |
| **AWS bare metal (`*.metal` worker havuzu)** | Çalışan IPI cluster'ına metal `MachineSet` | OpenShift Virtualization; Red Hat AWS için yalnızca bare metal worker'ları belgeler (AWS'nin bazı sanal instance'larda sunduğu iç içe sanallaştırma destekli bir yol değildir) |
| **GCP IPI (ENV-09)** | Aynı installer, `platform.gcp`, Cloud DNS | Kurumun bulutu Google Cloud ise |

Ayrıntılı tablolar: [`architecture.md` T5 (IPI ↔ UPI ↔ ROSA), T6 (varyantlar), D9 (metal havuzu)](architecture.md#8-t5--ipi--upi-cloudformation--rosa). LAB-17-10 bunları kâğıt üzerinde bir karar çalışmasına dönüştürür. ROSA'nın üç temel farkı (AWS ROSA kullanıcı kılavuzu): işletim AWS ve Red Hat'tedir ve hizmet %99,95 SLA ile gelir; ücret AWS faturasından gelir (worker başına saatlik hizmet ücreti, HCP modelinde ayrıca cluster ücreti, artı altyapı); kurulum `rosa` CLI ve Hybrid Cloud Console ile yapılır, `openshift-install` kullanılmaz.

### 5.15 Terraform ve Ansible'a giriş (S10)

**Kural:** Installer'ın oluşturduğu ve yönettiği kaynakları Terraform ile yeniden tanımlamaya veya "düzeltmeye" çalışmayın. O kaynakların sahibi installer ve cluster'dır; dışarıdan değişiklik `destroy`'u bozabilir ve yetim kaynak üretir.

Altyapı otomasyonunun bu modüldeki yeri **cluster'ın çevresidir**:

- **Terraform:** Kurulumdan önce var olması gereken şeyler — mevcut VPC varyantındaki VPC ve subnet'ler, public hosted zone, kurulum IAM kullanıcısı, bütçe uyarısı. `terraform plan` bir değişiklik önizlemesidir; `terraform apply` kaynak oluşturur. **Bu modülde `apply` yoktur** (kurs kuralı; ücretli işlem açık onay ister).
- **Ansible:** İş istasyonu hazırlığı (araç indirme, sürüm doğrulama), kurulum sonrası yapılandırma. `--check` kipi değişiklik yapmadan ne yapılacağını gösterir.

LAB-17-11 yalnızca `plan` okuma, envanter ve `--check` çalıştırır. Önce elle (LAB-17-02..06), sonra otomasyon; tam altyapı otomasyonu M27'dedir.

## 6. Mimari

Bütün diyagramlar ve tablolar [`architecture.md`](architecture.md) dosyasındadır:

- **D5** AWS IPI referans mimarisi · **D6** IPI kurulum akışı · **D7** kimlik bilgisi akışı · **D8** imha akışı ve yetim kaynak noktaları · **D9** metal worker havuzu eki
- **T4** kaynak envanteri (ücretli olanlar işaretli, fiyatsız) · **T5** IPI ↔ UPI ↔ ROSA · **T6** IPI varyantları · **T7** kimlik bilgisi kipleri · **T8** GCP ↔ AWS karşılıkları
- Ortak belge: [`docs/architecture/installation-overview.md`](../../docs/architecture/installation-overview.md) (D0 karar ağacı, D1 kurulum sırası, T1, T2)

Tek bakışta:

```text
siz:  AWS hesabı ─ IAM (ocp-installer) ─ Route 53 public zone ─ kota ─ install-config.yaml
                                   │
openshift-install create cluster ──┤  (iş istasyonunda geçici Cluster API)
                                   ▼
AWS:  VPC ─ AZ×N {public subnet + NAT + EIP | private subnet + CP + worker}
      dış NLB api:6443 · iç NLB api-int:6443,22623 · CLB *.apps:80,443
      private zone · S3 (bootstrap, registry) · EBS · IAM rolleri
                                   │
cluster: Machine API (worker'lar) · Ingress (CLB, *.apps) · CCO (kimlikler) · CVO
                                   │
openshift-install destroy cluster ─┴─► aws-orphan-scan.sh ─► sayım = 0 ─► ertesi gün fatura
```

## 7. Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu

| Yapılandırma | Destek durumu | Kaynak / not |
|---|---|---|
| AWS IPI: varsayılan, özelleştirilmiş, ağ özelleştirmeli, kısıtlı ağ, private, mevcut VPC (x86 ve ARM) | Desteklenir | `installing-preparing-supported-installation-methods-reference.adoc` |
| AWS UPI (CloudFormation), kısıtlı ağ UPI | Desteklenir | Aynı; `installing-aws-user-infra.adoc` |
| AWS Government, Secret, China bölgeleri | Yalnızca x86 | Aynı. C2S Secret Region'da installer imhayı desteklemez |
| Agent-based Installer ile AWS | Yok (platformlar: `baremetal`, `vsphere`, `nutanix`, `external`, `none`) | `understanding-agent-install.adoc` |
| AWS'de compact (3 node) ve SNO | Belgelenmiş (SNO: x86_64 ve AArch64) | `installation-three-node-cluster-cloud-provider.adoc`, `install-sno-supported-cloud-providers-for-single-node-openshift.adoc` |
| Kurulumda MFA'lı geçici oturum token'ı | **Kullanılamaz** | `installation-aws-iam-user.adoc` |
| `create cluster`'ı aynı dizinde ikinci kez çalıştırmak | Yapılmaz ("only once") | `installation-launching-installer.adoc` |
| Private cluster için yeni VPC | Yok; mevcut private VPC ve subnet gerekir | `private-clusters-about-aws.adoc` |
| Tek AZ'li cluster (`aws-small`) | Teknik olarak mümkün; **AZ yedekliliği yok**, üretim düzeni değil | Kursun maliyet tercihi |
| Standart (sanal) EC2 üzerinde OpenShift Virtualization (iç içe sanallaştırma) | Belgelenmiş yol değil; kursta **desteklenmiyor / deneysel** olarak ele alınır. AWS bazı sanal instance ailelerinde iç içe sanallaştırma sunsa da (Şubat 2026'dan beri) Red Hat AWS için yalnızca `*.metal` worker'ları belgeler. Red Hat'in açık destek ifadesi **doğrulanmalı** | `virt-aws-bm.adoc`; <https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/amazon-ec2-nested-virtualization.html>; ENV-10 README |
| `platform.aws.preserveBootstrapIgnition` | Kullanımdan kaldırıldı (4.21'den beri) | `rn-ocp-release-notes-deprecated-removed-tables.adoc` |
| AWS Outposts compute | Kullanımdan kaldırıldı | Aynı |
| Kurulumdan sonra cluster'ın EC2 makinelerini rastgele durdurmak | Desteklenmez; hazırda bekletme prosedürü (≥ 24 saat sonra, etcd yedeğiyle) | `backup_and_restore/hibernating-cluster.adoc` |

**Sürüm uyumu** (`versions.yaml` ve `mirror.openshift.com`, 2026-12-08):

| Bileşen | 4.22 yolu | 5.0 yolu |
|---|---|---|
| OpenShift (son z-sürümü) | 4.22.24, Kubernetes 1.35.10 | 5.0.3, Kubernetes 1.36.6 |
| `openshift-install`, `oc`, `ccoctl` | `mirror.openshift.com/pub/openshift-v4/clients/ocp/4.22.24/` | `…/ocp/5.0.3/` |
| `install-config.yaml` | `apiVersion: v1` | `apiVersion: v1` |
| AWS altyapı motoru | Cluster API | Cluster API |
| Varsayılan RHCOS | 9.8 (`rhel-9`) | 10.2 (`rhel-10`) |
| AWS'de kullanıcı tarafından sağlanan DNS | Teknoloji önizlemesi | GA |
| AWS'de dual-stack | Teknoloji önizlemesi | GA olarak duyuruldu; sürüm notlarının başka bir maddesi hâlâ önizleme diyor (**doğrulanmalı**) |
| Etkileşimli `create install-config` | — | `ec2.us-east-1.amazonaws.com:443` çıkışı gerekir |
| AWS hesap gereksinimleri, kota tablosu, izin listesi, CCO kipleri | Aynı | Aynı |

Ayrıntı: [`architecture.md` bölüm 12](architecture.md#12-422-ile-50-arasındaki-farklar).

## 8. Uygulamalı Çalışma (lab haritası)

"Bütçe 0'da" sütunu, onaylı AWS bütçesi yokken labın ne kadarının yapılabileceğini gösterir.

| Lab | Başlık | Süre | Tür | Ortam | Yetki | Bütçe 0'da |
|---|---|---|---|---|---|---|
| [`LAB-17-01`](labs/LAB-17-01-cloud-account-layout-gcp-aws-mapping.md) | Bulut hesabı düzeni: kursun GCP yapısını okuma, AWS karşılık tablosu | 45 dk | rehberli | `ENV-06` (salt okunur; `crc-host` projesi) | GCP viewer | Evet |
| [`LAB-17-02`](labs/LAB-17-02-aws-account-preparation-iam-cli.md) | AWS hesabını hazırlama: IAM kimliği, MFA, bütçe uyarısı, AWS CLI, kimlik doğrulama | 45 dk | rehberli | `ENV-10 (AWS IPI)` | AWS yönetici | Kısmi: AWS CLI kurulumu ve çevrimdışı adımlar |
| [`LAB-17-03`](labs/LAB-17-03-route53-hosted-zone-delegation.md) | Route 53 public hosted zone ve NS delegasyonu; `dig` ile doğrulama | 30 dk + yayılma | rehberli | `ENV-10 (AWS IPI)` | AWS yönetici | Kısmi: `dig` ile delegasyon okuma. **İlk ücretli adım** |
| [`LAB-17-04`](labs/LAB-17-04-quota-cost-precheck.md) | Kota ve maliyet ön kontrolü: Service Quotas, kaynak envanteri, tarihli maliyet çalışma sayfası | 45 dk | rehberli | `ENV-10 (AWS IPI)` | Salt okunur | Kısmi: çalışma sayfası ve Pricing Calculator |
| [`LAB-17-05`](labs/LAB-17-05-install-config-create-customize.md) | `install-config.yaml`: oluşturma, özelleştirme, yedekleme; `create manifests` ile inceleme | 60 dk | rehberli | İş istasyonu + AWS kimliği | Normal kullanıcı | Kısmi: elle yazım, `explain`, statik kontrol |
| [`LAB-17-06`](labs/LAB-17-06-ipi-install-create-cluster.md) | IPI kurulumu: `create cluster`, bootstrap izleme, erişim | 90 dk (bekleme ~45) | rehberli | `ENV-10 (AWS IPI)` | AWS yönetici + cluster-admin | Hayır (`BLOCKED`; kayıtlı kanıt bekler) |
| [`LAB-17-07`](labs/LAB-17-07-post-install-tour-machine-api.md) | Kurulum sonrası tur: AWS kaynakları ↔ `Machine`, `MachineSet`, `Service`, Ingress; worker ölçekleme | 45 dk | rehberli | `ENV-10 (AWS IPI)` | cluster-admin | Hayır |
| [`LAB-17-08`](labs/LAB-17-08-destroy-orphan-scan-billing.md) | İmha disiplini: `destroy cluster`, etiketle yetim kaynak taraması, DNS/IAM temizliği, fatura kontrolü | 45 dk | rehberli | `ENV-10 (AWS IPI)` | AWS yönetici | Hayır |
| [`LAB-17-09`](labs/LAB-17-09-install-failure-diagnosis-challenge.md) | Challenge: başarısız kurulumun teşhisi (kota, `baseDomain`, eksik izin) — log ve `gather bootstrap` | 45 dk | challenge | Kayıtlı kanıt / `ENV-10` | — | Kısmi (kanıt toplanınca) |
| [`LAB-17-10`](labs/LAB-17-10-aws-options-comparison.md) | Karşılaştırma çalışması: UPI/CloudFormation, mevcut VPC, private cluster, STS, ROSA, AWS bare metal, GCP IPI (ENV-09) kontrol listesi | 45 dk | karar çalışması | Kâğıt | — | Evet |
| [`LAB-17-11`](labs/LAB-17-11-terraform-ansible-intro.md) | Terraform ve Ansible'a giriş: `plan` okuma, envanter, `--check`; `apply` yok | 40 dk | rehberli | İş istasyonu | Normal kullanıcı | Evet (araç kurulumu onayı) |

**Öğrenci başına ortam:** LAB-17-01 öğrencinin erişebildiği bir Google Cloud projesi (kendi `crc-host` projesi veya eğitmenin viewer yetkisi verdiği proje). LAB-17-02..08 için **her öğrencinin kendi AWS hesabı, kendi yazılı bütçe onayı, kendi alt alan adı ve kendi pull secret'ı** gerekir; paylaşılan hesap ve paylaşılan kurulum anahtarı uygun değildir. Varsayılan sınıf düzeni: eğitmen tek bir cluster kurar ve imha eder; öğrenciler ücretsiz labları kendileri yapar, kurulum ve imhayı eğitmenin ekranından veya kayıtlı kanıttan (`evidence/`) izler.

**Sıra:** 5.1–5.2 → LAB-17-01 → 5.3–5.4 → LAB-17-02 → LAB-17-03 (delegasyon yayılırken 5.5) → LAB-17-04 → 5.6–5.7 → LAB-17-05 → LAB-17-06 başlar (beklemede 5.8–5.10) → 5.11 → LAB-17-07 → 5.12–5.13 → LAB-17-08 başlar (beklemede 5.14) → LAB-17-09 → LAB-17-10 → 5.15 → LAB-17-11 → mini proje.

> **Uyarı — LAB-17-06'dan sonra LAB-17-08 zorunludur:** Kurulum başarılı da olsa başarısız da olsa, aynı gün LAB-17-08'deki imha ve yetim taraması yapılır. "Yarın devam ederim" diye açık bırakılmaz.

## 9. Günlük Operasyon, Güvenlik, Maliyet, Performans, Yüksek Erişilebilirlik, Yedekleme

### Günlük operasyon

- **Oturum düzeni:** önceki gün ön kontrol (`aws-preflight.sh`, onay kaydı) → oturum başı kurulum → labların cluster gerektiren kısmı → oturum sonu imha + tarama → ertesi gün fatura kontrolü (ENV-10 Faz H.2).
- **Oturum dosyası:** Bölge, profil, alan adı, cluster adı, sürüm ve kurulum dizinini repo dışındaki bir ortam dosyasında tutun (`~/ocp-install/aws-session.env`, ENV-10 Faz A.6); her yeni terminalde `source` edin. Yanlış profil veya bölgeyle çalışmak en sık hatadır.
- **Kurulum dizini** (`metadata.json`, `auth/`, `.openshift_install.log`, `.clusterapi_output/`) cluster'ın ömrü boyunca ve imha bitene kadar yerinde kalır.
- **Son tarih kontrolü:** Her oturum başında `course` etiketli kaynak kalmadığını `aws resourcegroupstaggingapi get-resources` ile kontrol edin (ENV-10 Faz H.4).

### Güvenlik

- **Kök kullanıcı:** MFA açık, erişim anahtarı yok, günlük işte kullanılmaz.
- **Kurulum anahtarı:** Yalnızca konsol erişimi olmayan `ocp-installer` kullanıcısında; `~/.aws` dizini `700`, dosyalar `600`; her imhadan sonra `Inactive`. Sızarsa hesabınızda ücretli kaynak açılabilir.
- **Cluster içindeki yönetici kimliği:** Mint kipinde `kube-system/aws-creds`. Bu secret'ı okuyabilen herkes AWS hesabınızda yönetici olur; cluster-admin yetkisini dağıtmayın.
- **Sır sayılan dosyalar:** bölüm 3'teki uyarı. Kanıt kaydederken hesap kimliği, alan adı, IP adresleri, erişim anahtarı kimlikleri ve `kubeadmin` parolası maskelenir.
- **Port açmayın:** Kursun Google Cloud iş istasyonunda yalnızca IAP aralığına SSH açıktır; AWS'de cluster'ın dışa açık uç noktaları (`api`, `*.apps`) installer'ın NLB/CLB'leridir, ek güvenlik kuralı yazılmaz.

### Maliyet

- **Ücretli adımlar:** LAB-17-03 (hosted zone), LAB-17-06 (cluster), LAB-17-07 (ölçekleme ek makine açar), STS kaynakları, kota artışı (dolaylı). Ücretsiz: IAM, salt okunur sorgular, Pricing Calculator, çalışma sayfası, `explain`.
- **Durdurmak ücretsiz yapmaz** (5.5 tablosu). Gün sonunda cluster ya imha edilmiş ya da onaylı bir hazırda bekletme planındadır.
- **Bütçe 0 iken:** Ücretli adımlar yapılmaz; ilgili lablar `BLOCKED` kalır, kayıtlı kanıt (`evidence/`) geldiğinde izlenir. Bu modül fiyat vermez; tahmin her zaman Pricing Calculator'dan, tarih ve bölgeyle alınır.
- **Gizli maliyetler:** `LoadBalancer` tipli her `Service` yeni bir yük dengeleyici açar; PVC'ler EBS birimi açar; `crc-host` iş istasyonu ayrı bir Google Cloud faturasıdır.

### Performans

- Control plane için belgelenen asgari 4 vCPU / 16 GiB'dir; installer daha küçük tipi reddeder. etcd disk gecikmesi kuralı (p99 fsync ≤ 10 ms, M16) bulutta da geçerlidir; installer varsayılan kök disk olarak `gp3` kullanır.
- Image çekme NAT gateway üzerinden geçer; NAT'ın işlediği veri ücretlidir ve tek AZ'li düzende tek NAT bir darboğaz olabilir (doğrulanmalı).

### Yüksek erişilebilirlik

- Varsayılan düzen üç control plane'i üç AZ'ye dağıtır; bir AZ kaybında etcd çoğunluğu korunur. En az üç AZ'li bölge önerilir (`installation-aws-limits.adoc`).
- `aws-small` tek AZ'dedir: AZ kesintisinde cluster tamamen kapanır. Bu bir maliyet tercihidir, HA düzeni değildir.
- Router en az iki worker'da çalışır; küçük dosyanın iki worker'ı bu yüzdendir.

### Yedekleme

- Kısa ömürlü kurs cluster'ında yedek alınmaz; saklanmaya değer olan şey `install-config` yedeğiniz (pull secret içerir, repo dışında), temizlenmiş kanıtlar ve YAML dosyalarınızdır.
- Hazırda bekletme planlanırsa önce etcd yedeği zorunludur (M19, M35).

## 10. Otomasyon

- **Kurulumun kendisi bir otomasyondur.** IPI'da `create cluster` ağdan DNS'e her şeyi oluşturur. "Önce elle" ilkesi bu modülde, installer'ın otomatikleştirdiği yapı taşlarını (IAM, Route 53, kota) önce elle kurup incelemek demektir.
- **Bu modülün betikleri** (`scripts/m17/`, üçü de **salt okunur**; gerçek bir AWS hesabında veya kurulum logunda henüz çalıştırılmadı):
  - `aws-preflight.sh`: araçlar, kimlik (kök kullanıcı uyarısı, hesap kimliği maskeli), bölge ve AZ'ler, instance tiplerinin sunulması, Route 53 public zone, herkese açık çözücüler üzerinden NS delegasyonu ve SOA yanıtı, eski cluster kayıtları, Service Quotas (vCPU bootstrap dahil, EIP, VPC, NAT, internet gateway), pull secret ve SSH anahtarı biçimi; `--check-iam` ile örnek IAM simülasyonu. LAB-17-02..05'te elle yaptığınız kontrollerin toplu hali. Koruması yalnızca `get-*`, `list-*`, `describe-*` ve `iam simulate-principal-policy` çağrılarına izin verir.
  - `install-watch.sh`: `.openshift_install.log`'u parola satırlarını gizleyerek ve hesap numaralarını maskeleyerek izler; `--phases` yalnızca aşama ve hata satırlarını gösterir (LAB-17-06, LAB-17-09). Bulut API'si çağırmaz.
  - `aws-orphan-scan.sh`: `destroy cluster` sonrası etiket, ad (IAM'de `infraID`'nin ilk 20 karakteri ve kullanıcı etiketleri) ve Route 53 taraması; varsayılan olarak `~/ocp-install/aws-scan/metadata.json`'ı okur (LAB-17-08).
  - Betikleri yazma yetkisi olmayan ayrı bir kimlikle çalıştırmak için salt okunur IAM ilkesi: `labs/files/lab-17-02/ocp-preflight-readonly-policy.json` (kurulum kimliği için değildir).
- **Terraform ve Ansible:** cluster çevresi için (5.15, LAB-17-11). Installer'ın yönettiği kaynaklar Terraform ile çoğaltılmaz. Tam otomasyon M27'de.

## 11. Sık Karşılaşılan Sorunlar ve Sorun Giderme

| Belirti | Olası neden | Teşhis komutu | Çözüm |
|---|---|---|---|
| `Unable to locate credentials` / `NoCredentialProviders` | Profil yok veya `AWS_PROFILE` yanlış | `aws configure list`, `echo "$AWS_PROFILE"` | Oturum dosyasını `source` edin; profili kontrol edin |
| `aws sts get-caller-identity` sonu `:root` | Kök kullanıcı anahtarı kullanılıyor | Aynı komut | Kök anahtarını silin; `ocp-installer` profiline geçin (LAB-17-02) |
| Kurulum `AccessDenied` / eksik izin iletisiyle erken duruyor | `AdministratorAccess` bağlı değil veya yanlış kimlik | `aws iam list-attached-user-policies --user-name ocp-installer` | İlkeyi bağlayın; doğru profille tekrar deneyin |
| Kimlik "süresi doldu" hatası | MFA/SSO geçici oturum kullanıldı | `aws configure list` (tür sütunu) | Uzun ömürlü anahtar (5.3) |
| `baseDomain` için public zone bulunamadı | Zone adı farklı, private veya başka hesapta | `aws route53 list-hosted-zones-by-name --dns-name <alan>` | Zone adını `baseDomain` ile birebir aynı yapın; public olmalı |
| Kurulum bitti ama `api.<cluster>.<alan>` dışarıdan çözülmüyor | NS delegasyonu eksik veya yayılmadı | `dig +short NS <alan> @1.1.1.1`, `dig +trace NS <alan>` | Üst alan adındaki NS kayıtlarını düzeltin (LAB-17-03) |
| Kota hatası (vCPU, EIP) | Bölge kotası yetmiyor | `aws-preflight.sh` aynı topolojiyle | Kullanılmayan EIP'leri bırakın, küçük dosyaya geçin veya kota artışı isteyin; yarım kaynakları **destroy** ile silin |
| Instance tipi bölgede yok | Tip bu bölgede/AZ'de sunulmuyor | `aws ec2 describe-instance-type-offerings` | Başka tip veya AZ |
| `create manifests` instance tipini reddediyor | Tip asgariyi karşılamıyor (CP 4 vCPU/16 GiB, worker 2 vCPU/8 GiB) | Hata iletisi | Uygun tip yazın |
| `install-config.yaml` kayboldu | Installer dosyayı tüketti | `ls <dizin>` | Yedekten geri alın (LAB-17-05) |
| Kurulum bootstrap'ta takıldı | Ağ, image çekme, DNS | `openshift-install gather bootstrap --dir <dizin>` | Log paketini inceleyin; sonra imha edin |
| `destroy cluster` hata veriyor | Dışarıdan eklenmiş bağımlılık, yarış durumu | Log (`install-watch.sh --phases`) | Aynı sürüm installer ve aynı dizinle tekrar çalıştırın; sonra `aws-orphan-scan.sh` |
| Ertesi gün beklenmedik ücret | Yetim NAT/EIP/EBS/LB veya zone | `aws-orphan-scan.sh`, ENV-10 Faz I.6 sayımı | Kalıntıyı sahibinden emin olarak silin |
| `gcloud` komutları Python hatasıyla açılmıyor (LAB-17-01) | `gcloud`'un kullandığı Python yorumlayıcısı uygun değil | `gcloud info` | `CLOUDSDK_PYTHON` değişkeniyle uygun bir `python3` gösterin |

## 12. Gerçek Hayat Senaryosu

**Kurgusal şirket: Anadolu Lojistik.** Orta ölçekli bir lojistik firması; kurye takip ve depo uygulamalarını container'a taşıyor. Veri merkezleri yok, her şey bulutta olacak. BT ekibi dört kişi; AWS'yi faturalandırma ve birkaç EC2 sunucusu düzeyinde biliyorlar. Kurumsal güvenlik politikası: "Hiçbir uzun ömürlü erişim anahtarı uygulama sunucusunda saklanmaz." Finans ekibi her projeden aylık maliyet tahmini ve "unutulursa" senaryosu istiyor. Ana alan adları `anadolulojistik.example` başka bir DNS sağlayıcısında; e-postaları da orada.

**Sorular:**

- Kurulum için hangi AWS hesap düzenini önerirsiniz? Kök kullanıcı ve kurulum kimliği nasıl ayrılır?
- DNS'i nasıl kurarsınız? Ana alan adının e-postasını riske atmadan cluster adları nasıl yayımlanır?
- Güvenlik politikası hangi `credentialsMode`'u zorunlu kılar? Bunun ek kaynakları ve imha adımı nedir?
- Finans ekibine hangi kalemleri, hangi araçla, hangi biçimde sunarsınız?
- Geliştirme cluster'ı her akşam "kapatılsın" isteğine ne yanıt verirsiniz?
- ROSA bu şirket için daha mı uygun olur? Hangi ölçütlere bakarsınız?

**Model yaklaşım (özet):** Ayrı bir AWS hesabı (çok hesaplı düzen ileride AWS Organizations ile); kök kullanıcıda MFA, anahtar yok; konsol erişimi olmayan bir kurulum kullanıcısı. DNS için yalnızca `ocp.anadolulojistik.example` alt alan adının Route 53'e devri; ana alan adına dokunulmaz. Uzun ömürlü anahtar yasağı **Manual + STS** demektir: `ccoctl` ile OIDC sağlayıcı, bucket ve roller; imhada ayrıca `ccoctl aws delete`. Ancak kurulum anında installer'ın kendisi yine bir kimlik ister; politika "uygulama sunucusunda saklama" dediği için kurulum kimliği yalnızca kurulum/imha sırasında etkinleştirilir. Finans için Pricing Calculator'dan bölge ve saat bazlı iki tahmin (çalışma saatleri / 7×24) ve "durdurunca durmayan" kalemler listesi. "Her akşam kapatma" yerine geliştirme cluster'ı için ya hazırda bekletme prosedürü (24 saat kuralı, etcd yedeği; EC2 dışı ücretler sürer) ya da her gün yeniden kurulum; ikisinin maliyeti karşılaştırılır. ROSA: işletim yükü ve SRE desteği isteniyorsa güçlü aday; karar ölçütleri işletim ekibinin büyüklüğü, faturalama modeli ve özelleştirme ihtiyacı. Ayrıntılı model yanıt eğitmen materyalindedir.

## 13. Mini Proje

**"AWS kurulum dosyası"** (PRJ-03 adım 2'nin bulut kolu; M16 ADR'nizi uygular).

**Görev:** Bir kurulum günü için eksiksiz bir hazırlık dosyası:

1. **Onaylı maliyet tahmini:** `labs/files/lab-17-04/cost-worksheet.md` doldurulmuş; Pricing Calculator tahmini (tarih, bölge, saat), "oturum başına" ve "unutulursa günlük" iki sayı, onaylayanın adı ve tarihi (fiyatlar sizin notunuzda; repoya yalnızca maskeli/özet).
2. **Kota raporu:** `labs/files/lab-17-04/quota-checklist.md` doldurulmuş; seçilen bölge ve dosya için gereken / mevcut / boş değerler; gerekiyorsa artış talebi kaydı.
3. **Özelleştirilmiş `install-config.yaml` (sırsız):** Seçtiğiniz varyant; `pullSecret` ve `sshKey` yer tutucu olarak kalmış; her değişikliğin gerekçesi yorum satırında.
4. **Kurulum ve imha kaydı:** Başlangıç/bitiş saatleri, `aws-orphan-scan.sh` temiz çıktısı (maskeli), ertesi gün fatura notu.

**Ortamı olmayan öğrenci:** 4. madde yerine kayıtlı kanıt (`evidence/`) üzerinden bir analiz: "Bu logda bootstrap ne zaman bitti, hangi kaynaklar hangi sırayla oluştu, imha sonrası ne kaldı?"

**Teslim kriterleri:** Hiçbir sır, hesap kimliği veya gerçek alan adı yok; her sürüm, kota ve kaynak bilgisi bu modüle veya resmî belgeye dayanıyor; fiyatlar yalnızca tarihli ve kaynaklı. Değerlendirme: `instructor/rubric.md`.

## 14. Değerlendirme

- **Quiz:** `quiz.md` — GCP ↔ AWS eşleştirme, "bu kaynağı kim oluşturdu" eşleştirmesi, `install-config.yaml` okuma, kota hesabı, imha sırası.
- **Hızlı not sayfası:** `cheatsheet.md` — `aws` salt okunur sorguları, `openshift-install` komutları, imha kontrol listesi.
- **Uygulamalı:** LAB-17-02..08 maskeli kanıtları veya kayıtlı kanıt analizi; LAB-17-09 teşhis notu.
- **İmha kontrol listesi rubriği:** LAB-17-08 ve mini proje, `instructor/rubric.md`.

**Mülakat soruları (Seviye 2):**

1. AWS'de IPI kurulumu için hangi hesap hazırlıkları gerekir? Neden ayrı bir IAM kullanıcısı ve neden `AdministratorAccess`?
2. Kurulum neden MFA'lı geçici token ile yapılamaz? Bu riski nasıl azaltırsınız?
3. Altı AZ'li bir bölgede varsayılan kurulum kaç NAT gateway ve kaç Elastic IP ister? Varsayılan kota yeter mi?
4. `create manifests` ile `create cluster` arasındaki fark nedir? Hangisi AWS'de kaynak oluşturur?
5. Cluster'ın EC2 makinelerini durdurursak fatura sıfırlanır mı? Neden?
6. Mint, passthrough ve Manual + STS kiplerini karşılaştırın. STS'de imhadan sonra ne kalır?
7. Worker makinelerini installer mı oluşturur? `*.apps` kaydını kim yazar?
8. `destroy cluster` başarıyla bitti. İşiniz bitti mi? Sonra ne yaparsınız?
9. Private cluster neden mevcut bir VPC ister? Installer'ı nereden çalıştırırsınız?
10. Bir müşteri için IPI, UPI ve ROSA arasında nasıl seçim yaparsınız?

Model yanıtlar: `instructor/challenge-solutions.md`.

## 15. Kaynaklar

Hepsi **2026-12-08** tarihinde okundu. OpenShift belgeleri: `https://github.com/openshift/openshift-docs/blob/<dal>/<yol>`, `<dal>` = `enterprise-4.22` veya `enterprise-5.0` (belirtilmedikçe iki dalda aynı). docs.redhat.com'daki yayımlanmış karşılıkları "Installing on AWS", "Authentication and authorization", "Backup and restore" ve "Release notes" kitaplarıdır; otomatik erişime kapalı olduğu için kaynak dosyalar okundu.

**AWS hesabı ve kurulum hazırlığı**

- Hesap hazırlığı (Route 53, kotalar, izinler, IAM kullanıcısı, bölgeler): `installing/installing_aws/installing-aws-account.adoc`; `modules/installation-aws-route53.adoc`, `modules/installation-aws-limits.adoc`, `modules/installation-aws-permissions.adoc`, `modules/installation-aws-iam-user.adoc`, `modules/installation-aws-iam-policies-about.adoc`, `modules/installation-aws-access-analyzer.adoc`, `modules/installation-aws-regions.adoc`
- Instance tipleri: `modules/installation-aws-tested-machine-types.adoc`, `modules/installation-aws-arm-tested-machine-types.adoc`

**Kurulum, yapılandırma, imha**

- IPI varyantları: `installing/installing_aws/ipi/installing-aws-default.adoc`, `installing-aws-customizations.adoc`, `installing-aws-private.adoc`; private cluster: `modules/private-clusters-about-aws.adoc`
- `install-config.yaml` oluşturma ve parametreleri: `modules/installation-initializing.adoc`, `modules/installation-configuration-parameters.adoc`
- Kurulumu başlatma, örnek çıktı, "only once", dosyaları saklama, `AdministratorAccess`'i kaldırma: `modules/installation-launching-installer.adoc`
- Compact ve SNO: `modules/installation-three-node-cluster-cloud-provider.adoc`, `modules/install-sno-supported-cloud-providers-for-single-node-openshift.adoc`
- İmha: `modules/installation-uninstall-clouds.adoc`
- UPI (CloudFormation): `installing/installing_aws/upi/installing-aws-user-infra.adoc`
- Desteklenen yöntemler: `modules/installing-preparing-supported-installation-methods-reference.adoc`

**Kimlik bilgileri**

- `modules/cco-mode-about.adoc`, `modules/cco-about-default-behaviors.adoc`, `modules/mint-mode-credentials-management.adoc`, `modules/admin-credentials-root-secret-formats.adoc`, `modules/cco-ccoctl-creating-at-once.adoc`, `modules/cco-ccoctl-deleting-sts-resources.adoc`

**Sürüm notları**

- `modules/rn-ocp-release-notes-new-features.adoc` (`enterprise-5.0`: AWS kullanıcı DNS'i GA, dual-stack, `ec2.us-east-1` çıkışı), `modules/rn-ocp-release-notes-deprecated-removed-tables.adoc`

**Kurulum programı kaynak kodu** (<https://github.com/openshift/installer>, `release-4.22`, `release-5.0`)

- Cluster API ile AWS altyapısı: `pkg/infrastructure/platform/platform.go`, `pkg/infrastructure/aws/clusterapi/`; yerel control plane ve `.clusterapi_output`: `pkg/clusterapi/localcontrolplane.go`, `pkg/clusterapi/system.go`
- `install-config` doğrulaması: `pkg/asset/installconfig/installconfig.go`, `pkg/asset/installconfig/aws/validation.go`, `pkg/asset/installconfig/platformprovisioncheck.go`
- Varsayılan instance tipleri: `pkg/types/aws/defaults/platform.go`
- Makine manifest dosya adları: `pkg/asset/machines/master.go`, `pkg/asset/machines/worker.go`
- İmhanın sildikleri: `cmd/openshift-install/destroy.go`

**AWS**

- Paylaşılan sorumluluk modeli: <https://aws.amazon.com/compliance/shared-responsibility-model/>
- Elastic IP kotası (bölge başına 5) ve public IPv4 ücretlendirmesi: <https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/elastic-ip-addresses-eip.html>
- NAT gateway fiyatlandırma ilkesi: <https://docs.aws.amazon.com/vpc/latest/userguide/nat-gateway-pricing.html>
- Route 53 alt alan adı devri: <https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/CreatingNewSubdomain.html>
- Service Quotas: <https://docs.aws.amazon.com/servicequotas/latest/userguide/intro.html>
- IAM en iyi uygulamaları: <https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html>
- AWS CLI v2 kurulumu: <https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html>
- AWS Budgets: <https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-create.html>
- ROSA: <https://docs.aws.amazon.com/rosa/latest/userguide/what-is-rosa.html>
- Fiyat sayfaları (tutar bu modülde yazılmaz): <https://calculator.aws/>, <https://aws.amazon.com/ec2/pricing/on-demand/>, <https://aws.amazon.com/ebs/pricing/>, <https://aws.amazon.com/vpc/pricing/>, <https://aws.amazon.com/elasticloadbalancing/pricing/>, <https://aws.amazon.com/route53/pricing/>, <https://aws.amazon.com/s3/pricing/>

**Google Cloud**

- Paylaşılan sorumluluk ve paylaşılan kader: <https://cloud.google.com/architecture/framework/security/shared-responsibility-shared-fate>

**Kurs ortamları:** [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../environments/ENV-10-aws-bare-metal/aws-ipi.md) · [`environments/ENV-10-aws-bare-metal/README.md`](../../environments/ENV-10-aws-bare-metal/README.md) · [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md) · `versions.yaml`

## 16. Kabul Kriterleri ve Doğrulama Durumu

- [ ] LAB-17-01 sahibi tarafından `crc-host` projesinde çalıştırıldı; maskeli çıktılar `evidence/LAB-17-01/` altında
- [ ] Onaylı AWS bütçesi ve onay kaydı var (ENV-10 Faz 0); yoksa LAB-17-02..09'un ücretli kısımları `BLOCKED`
- [ ] LAB-17-02..05 gerçek bir AWS hesabında çalıştırıldı; `aws-preflight.sh` çıktısı (maskeli) kaydedildi
- [ ] LAB-17-06 ile en az bir kurulum yapıldı; kurulum süresi ölçüldü ve `instructor/field-notes.md`'ye yazıldı
- [ ] LAB-17-08 ile imha edildi; `aws-orphan-scan.sh` temiz; ertesi gün fatura kontrolü yapıldı
- [ ] "Doğrulanmalı" maddeleri (IAM ad örüntüleri, kurulum süresi, dual-stack durumu, varsayılan `MachineHealthCheck`, `--skip-password-print` ile log içeriği) kapatıldı; kaynak koddan çıkarılan bilgiler (tek AZ'de tek NAT, bootstrap yerleşimi ve adı) gerçek kurulumda gözlemle teyit edildi
- [ ] Slayt taslağı, quiz ve hızlı not sayfası üretildi
- [ ] Teknik inceleme ve dil incelemesi yapıldı
- **Durum:** `DOCUMENTED`

## 17. Resmî Doküman Eşlemesi

Bu modülün her bölümünü resmî belgede nerede bulacağınızı gösterir. Kitap ve bölüm adları `openshift/openshift-docs` deposunun `enterprise-5.0` dalındaki içindekiler haritasından alınmıştır (2026-12-08); `enterprise-4.22` dalında aynı yapı geçerlidir. docs.redhat.com üzerindeki yayımlanmış başlıklar doğrulanamadı (erişim engeli); başlık farklıysa bölüm adıyla arayın.

| README bölümü | Kitap › bölüm | Kaynak dosya (openshift-docs) |
|---|---|---|
| 5.3–5.5 Hesap, IAM, Route 53, kota | Installing on AWS › Configuring an AWS account | `installing/installing_aws/installing-aws-account.adoc` |
| 5.6–5.8 IPI kurulumu | Installing on AWS › Installer-provisioned infrastructure › Installing a cluster quickly / with customizations | `installing/installing_aws/ipi/installing-aws-default.adoc`, `installing-aws-customizations.adoc` |
| 5.7 `install-config.yaml` parametreleri | Installing on AWS › Installation configuration parameters for AWS | `installing/installing_aws/installation-config-parameters-aws.adoc` |
| 5.9 Kimlik bilgisi kipleri | Authentication and authorization › Managing cloud provider credentials | `authentication/managing_cloud_provider_credentials/` |
| 5.10–5.11 Machine API | Machine management | `machine_management/` |
| 5.12 İmha | Installing on AWS › Uninstalling a cluster on AWS | `modules/installation-uninstall-clouds.adoc` |
| 5.12 Hazırda bekletme | Backup and restore › Hibernating an OpenShift Container Platform cluster | `backup_and_restore/hibernating-cluster.adoc` |
| 5.13 Teşhis | Installing › Validation and troubleshooting › Troubleshooting installation issues | `installing/validation_and_troubleshooting/installing-troubleshooting.adoc` |
| 5.14 Mevcut VPC, private | Installing on AWS › Installer-provisioned infrastructure › Installing into an existing VPC / private cluster | `installing/installing_aws/ipi/installing-aws-vpc.adoc`, `installing-aws-private.adoc` |
| 5.14 UPI | Installing on AWS › User-provisioned infrastructure › Installing using CloudFormation templates | `installing/installing_aws/upi/installing-aws-user-infra.adoc` |
| 5.14 ROSA | AWS ROSA User Guide | <https://docs.aws.amazon.com/rosa/latest/userguide/what-is-rosa.html> |
| 7 Sürüm farkları | Release notes | `modules/rn-ocp-release-notes-*.adoc` |

> **Not:** Dosya yolları `enterprise-5.0` dalına göredir ve 2026-12-08 tarihinde depoda bulunduğu kontrol edildi (`installation-config-parameters-aws.adoc` iki dalda da var). Belgeyi GitHub'da okurken `include::` satırları modül dosyalarını (`modules/…`) gösterir.
