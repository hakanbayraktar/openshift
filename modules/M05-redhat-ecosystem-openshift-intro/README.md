# M05 — Red Hat Ekosistemi ve OpenShift'e Giriş

Bu ders notu, Red Hat'in ürün ailesinde yön bulmanızı sağlar: hangi ürün ne işe yarar, hangisi hangi açık kaynak projeden gelir, hangisi ücretsiz, hangisi abonelik ister, neyi hangi siteden indirirsiniz ve pull secret'ı nasıl korursunuz. Modülün ikinci yarısı, M04'te öğrendiğiniz Kubernetes'in OpenShift'te neyle genişletildiğini somut olarak gösterir.

> **Seviye:** Seviye 1 — Başlangıç · **Süre:** ~3 saat (teori 120 dk + lab 65 dk) · **Durum:** DOCUMENTED
> **Uyumlu ortamlar:** Tarayıcı · ENV-00 Developer Sandbox · ENV-01 OpenShift Local (kursun ana prova ortamı: GCP'deki RHEL 10.3 VM) · **Gerekli yetki:** Red Hat hesabı; cluster'da yalnızca developer (kendi projeniz)
> **Ön koşul modüller:** M00 (Red Hat hesabı, Developer Sandbox), M04 (Kubernetes kavramları)

> **Not — Bu modülün bakım yükü yüksektir:** Ürün adları, abonelik koşulları, deneme süreleri ve web adresleri sık değişir. Aşağıdaki her koşul resmî bir kaynağa dayanır ve **2026-12-07** tarihinde doğrulanmıştır; kaynak listesi bölüm 15'te ve `docs/references.md` dosyasının M05 bölümündedir. Doğrulanamayan maddeler metinde **"doğrulanmadı"** diye işaretlidir. Bu notu okurken bir koşulun değiştiğini görürseniz resmî sayfadaki güncel hal geçerlidir.

## İçindekiler

1. [Genel Bakış](#1-genel-bakış)
2. [Öğrenme Hedefleri](#2-öğrenme-hedefleri)
3. [Ön Koşullar](#3-ön-koşullar)
4. [Terimler](#4-terimler)
5. [Konu Anlatımı](#5-konu-anlatımı)
   - 5.1 Açık kaynak modeli: upstream → ürün · 5.2 İşletim sistemleri · 5.3 OpenShift ailesi · 5.4 Sanallaştırma tarafı · 5.5 Kubernetes ile OpenShift arasındaki farklar · 5.6 Hesap ve abonelik rehberi · 5.7 Özet tablo: "Ücretsiz mi?"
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

---

## 1. Genel Bakış

OpenShift'i öğrenmeye başlayan herkes kısa sürede bir ad ormanına girer: RHEL, RHCOS, Fedora CoreOS, CentOS Stream, OKD, OpenShift Container Platform, OpenShift Kubernetes Engine, Platform Plus, ROSA, ARO, RHV, OpenShift Virtualization, KubeVirt, Developer Sandbox, OpenShift Local... Bu adların bir kısmı aynı şeyin farklı paketleri, bir kısmı topluluk projesi, bir kısmı bulutta başkasının işlettiği bir hizmet, bir kısmı ise artık ömrünü tamamlamış ürünlerdir.

Bu modülün amacı size bir **harita** vermektir. Modülü bitirdiğinizde şu dört soruyu kendi başınıza yanıtlayabileceksiniz:

1. **Hangisi ne?** Bir ürün adını duyduğunuzda onun bir işletim sistemi mi, bir Kubernetes platformu mu, bir yönetilen hizmet mi, bir topluluk projesi mi olduğunu söyleyebileceksiniz.
2. **Hangisi ücretsiz?** Bu kursta hiç para ödemeden hangi araçları kullanabileceğinizi ve hangilerinin abonelik veya bulut faturası gerektirdiğini bileceksiniz.
3. **Nereden indirilir?** `oc` istemcisini, pull secret'ı, OpenShift Local'ı, RHEL ISO'sunu ve bir container image'ının resmî sayfasını hangi sitede arayacağınızı bileceksiniz.
4. **Kubernetes'ten farkı ne?** M04'te yazdığınız bir Kubernetes manifest'inin OpenShift'te neden çalıştığını, OpenShift'in üstüne neler eklediğini ve neyi daha sıkı yaptığını göreceksiniz.

Modülün teorisi "kuru" görünebilir; ama bir kurumda OpenShift konuşulduğunda ilk sorulan sorular tam da bunlardır: "OKD bize yeter mi?", "ROSA mı, kendi veri merkezimiz mi?", "Lisans ne kadar, deneme süresi bitince ne olur?", "Pull secret'ı kim yönetecek?" Bu soruları doğru terimlerle yanıtlamak, teknik bilgi kadar değerlidir.

> **Not — Kapsam sınırı:** Bu modülde hiçbir şey **kurmazsınız**. Ürünlerin yerini ve ilişkisini öğrenir, yalnızca LAB-05-02'de hazır bir cluster'a (Developer Sandbox veya OpenShift Local) küçük bir uygulama dağıtırsınız. `oc` kurulumu ve Web Console ayrıntısı M06'da, `Route` M07'de, güvenlik bağlamı kısıtları (SCC) ve Operator'lar M10'da, platform güvenliği M33'te, OpenShift kurulumu M18'de, OpenShift Virtualization M21–M26'da anlatılır.

## 2. Öğrenme Hedefleri

Bu modülün sonunda katılımcı:

- **H1** — RHEL, RHCOS, Fedora CoreOS, OpenShift, OKD, RHV, OpenShift Virtualization, ROSA ve ARO'yu tek cümleyle **tanımlayabilir** ve aralarındaki ilişkiyi (upstream → ürün, kendi yönettiğiniz → yönetilen hizmet) **açıklayabilir**.
- **H2** — Kubernetes ile OpenShift arasındaki farkları (eklenen bileşenler, varsayılan güvenlik, kaynak türleri, destek modeli) **karşılaştırabilir**.
- **H3** — Her ürün ve aracın ücretsiz, abonelikli, değerlendirme amaçlı veya topluluk destekli olduğunu **ayırt edebilir**.
- **H4** — Hybrid Cloud Console, Customer Portal ve Ecosystem Catalog'da aradığını (indirme, pull secret, image, doküman) **bulabilir**.
- **H5** — Pull secret'ın ne olduğunu **açıklayabilir** ve güvenli saklama kurallarını **uygulayabilir**.
- **H6** — Verilen bir senaryo için uygun ürün ve öğrenme ortamını **seçebilir** ve seçimini **gerekçelendirebilir**.

### Hedef izlenebilirlik tablosu

| Hedef | Ders notu | Lab | Quiz | Mini proje |
|---|---|---|---|---|
| H1 | 5.1–5.4, 6 | LAB-05-03 (gerekçelerde ürün adlarını doğru kullanma) | Ürün–tanım ve upstream–ürün eşleştirme | Ürün aileleri ve upstream karşılıkları |
| H2 | 5.5 | LAB-05-02 | "Hangisi OpenShift'e özgü?", doğru/yanlış | — |
| H3 | 5.6, 5.7 | LAB-05-01 (tablo doldurma) | "Bu ücretsiz mi?" sınıflandırması | Kullanacağınız ücretsiz kaynaklar |
| H4 | 5.6.5–5.6.8 | LAB-05-01 | "Hangi portalda bulunur?" | Tamamladığınız hesap adımları |
| H5 | 5.6.7, 9 | LAB-05-01 (yerini bulma, indirmeden) | Pull secret senaryosu | Haritada sır bulunmaması |
| H6 | 5.3, 12 | LAB-05-03 | Kısa ürün seçimi senaryosu | — |

## 3. Ön Koşullar

- **Bilgi:** M04'teki kavramlar: Pod, Deployment, Service, Namespace, label ve selector, Ingress kavramı, YAML manifest'in dört alanı. M03'teki "rastgele UID" (arbitrary user ID) bölümü. Seviye 0'ı quiz ile atladıysanız M03 bölüm 5.8 ve M04 bölüm 2.1'deki köprü tablosunu okuyun.
- **Hesap:** Ücretsiz bir **Red Hat hesabı** (M00, LAB-00-04). Kişisel e-postanızla açılmış olması önerilir. Şirket e-postanızla açtıysanız hesap şirketinizin Red Hat kurumsal hesabına bağlı olabilir; bu durumda gördüğünüz abonelikler ve izinler farklı olur (bölüm 11).
- **ENV-00 için:** Etkin bir **Developer Sandbox** erişimi (M00, LAB-00-04). Sandbox 30 gün sürer; M00'dan bu yana 30 günden fazla geçtiyse yeni bir deneme başlatmanız gerekebilir (bölüm 5.6.4).
- **ENV-01 için:** OpenShift Local'ın kurulu ve çalışır olduğu lab makinesi. Kursun prova ortamı, ENV-01 kılavuzundaki GCP RHEL 10.3 VM'idir: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md) (Faz F–G: `crc start`, `oc login`).
- **Araç:** Güncel bir web tarayıcısı. LAB-05-02'nin ENV-00 yolunda `oc` gerekmez; ENV-01 yolunda `oc`, OpenShift Local'ın kendi kopyasıdır (`eval $(crc oc-env)`).

> **Uyarı — Maliyet:** Red Hat hesabı, Developer programı, Developer Sandbox ve OpenShift Local'ın indirilmesi ücretsizdir. Kursun GCP VM'i ise **ücretlidir** (makine, RHEL PAYG lisansı, disk). ENV-01 VM'ini kullanıyorsanız işiniz bitince `crc stop` ve VM'i durdurmayı unutmayın (ENV-01 kılavuzu, Faz H.2). Bu ders notu fiyat vermez.

## 4. Terimler

Yeni terimler `docs/glossary.md` sözlüğüne de eklenmiştir.

| Terim | Açıklama |
|---|---|
| upstream (üst akış) / downstream (alt akış) | Bir yazılımın geliştirildiği topluluk projesi "upstream", ondan türetilen ve desteklenen ürün "downstream"dır. Örnek: KubeVirt upstream, OpenShift Virtualization downstream. |
| ürün paketi (edition) | Aynı OpenShift yazılımının farklı özellik ve fiyat kapsamlarıyla satılan paketleri: OpenShift Kubernetes Engine, OpenShift Container Platform, OpenShift Platform Plus, OpenShift Virtualization Engine. |
| kendi yönettiğiniz (self-managed) | Cluster'ı kendi altyapınızda (veri merkezi veya kendi bulut hesabınız) siz kurar, günceller ve işletirsiniz. |
| yönetilen hizmet (managed service) | Cluster'ı Red Hat (ve bulut sağlayıcısı) sizin adınıza kurar, günceller ve izler; siz uygulamalarınızı çalıştırırsınız. ROSA, ARO, OpenShift Dedicated. |
| abonelik (subscription) | Red Hat ürünlerinin kullanım ve destek hakkı. Red Hat, yazılımı "lisans" değil "abonelik" modeliyle sunar: güncellemeler, destek ve sertifikasyon aboneliğe bağlıdır. |
| değerlendirme aboneliği (evaluation / trial) | Belirli bir süre (OpenShift Container Platform için 60 gün) ürünü denemek için verilen, kendi kendine destekli hak. |
| kendi kendine destek (self-support) | Red Hat destek hattına vaka açamadığınız, yalnızca bilgi bankası ve dokümantasyonla ilerlediğiniz destek düzeyi. |
| yaşam döngüsü (lifecycle) | Bir ürün sürümünün genel kullanıma sunulmasından desteğin bitişine kadar geçirdiği evreler (tam destek, bakım desteği, uzatılmış destek, ömür sonu). |
| ömür sonu (End of Life, EOL) | Ürün sürümü için artık hiçbir güncelleme ve destek verilmediği tarih. |
| Red Hat Hybrid Cloud Console | `console.redhat.com`. OpenShift cluster yönetimi (OpenShift Cluster Manager), indirmeler, pull secret ve abonelik bilgileri bu konsoldadır. |
| OpenShift Cluster Manager (OCM) | Hybrid Cloud Console içindeki OpenShift bölümü (`console.redhat.com/openshift`): cluster listesi, kurulum, indirmeler, pull secret. |
| Red Hat Customer Portal | `access.redhat.com`. Bilgi bankası (knowledge base), ürün indirmeleri, yaşam döngüsü sayfaları, destek vakaları, abonelik yönetimi. |
| Red Hat Ecosystem Catalog | `catalog.redhat.com`. Sertifikalı yazılımlar, container image'ları, donanım ve bulut sağlayıcıları kataloğu. |
| pull secret | Red Hat'in image depolarından (registry) image çekmenize izin veren, hesabınıza özel kimlik bilgilerini içeren JSON dosyası. Bir paroladır; paylaşılmaz. |
| registry service account | Paylaşılan ortamlarda kişisel Red Hat parolası yerine `registry.redhat.io` için kullanılan, ayrı oluşturulan kimlik. |
| RHCOS | Red Hat Enterprise Linux CoreOS. OpenShift node'larının işletim sistemi; değişmez (immutable) yapıda, cluster tarafından güncellenir. |
| değişmez işletim sistemi (immutable OS) | Paketlerin tek tek kurulmadığı, işletim sisteminin bir bütün olarak (görüntü halinde) güncellendiği işletim sistemi. |
| Operator | Bir yazılımın kurulum, yükseltme ve işletme bilgisini koda döken, Kubernetes üzerinde çalışan denetleyici. OpenShift platformunun kendisi de Operator'larla yönetilir. |
| Operator Lifecycle Manager (OLM) | Operator'ları kataloglardan kuran ve güncelleyen OpenShift bileşeni. |
| software catalog (OperatorHub) | Web Console'da Operator'ları bulup kurduğunuz arayüz. Eski sürümlerde ve birçok kaynakta "OperatorHub" adıyla geçer; 4.22 ve 5.0 belgelerinde menü yolu **Ecosystem → Software Catalog**'dur. |
| güvenlik bağlamı kısıtı (Security Context Constraints, SCC) | OpenShift'te bir Pod'un hangi kullanıcıyla, hangi yetkilerle çalışabileceğini belirleyen kural nesnesi. Varsayılanı `restricted-v2`. |
| `Route` | OpenShift'in HTTP/HTTPS trafiğini cluster dışından bir Service'e yönlendiren kaynağı (Kubernetes `Ingress`'inin OpenShift karşılığı). |
| `Project` | OpenShift'te ek açıklamalar (annotation) ve erişim kurallarıyla gelen namespace. |
| Developer Sandbox | Red Hat'in tarayıcıdan erişilen, 30 günlük, ücretsiz, paylaşımlı OpenShift ortamı (kursta ENV-00). |
| OpenShift Local | Eski adı CodeReady Containers (CRC). Tek makinede çalışan, yerel geliştirme ve test için tek node'lu OpenShift (kursta ENV-01). |

## 5. Konu Anlatımı

### 5.1 Açık kaynak modeli: upstream → ürün

**Sorun:** Red Hat'in ürünlerinin hemen hepsi açık kaynaktır. Kaynak kodu herkese açıksa Red Hat neyi satar? Bir kurum neden ücretsiz topluluk sürümü yerine ürünü seçer?

**Cevap: Red Hat yazılımı değil, aboneliği satar.** Yazılım topluluk projelerinde (upstream) geliştirilir. Red Hat bu projelerden belirli bir sürümü alır, test eder, güvenlik düzeltmelerini uzun yıllar boyunca uygular, donanım ve yazılım ortaklarıyla sertifikalar ve destek hattı sunar. Ortaya çıkan ürün (downstream), bir **abonelikle** kullanılır. Abonelik size dört şey verir:

1. **Destek:** Sorun yaşadığınızda Red Hat'e vaka açabilirsiniz (ücretsiz ve deneme aboneliklerinde çoğu zaman yoktur; "kendi kendine destek").
2. **Yaşam döngüsü:** Her sürüm için yayımlanmış, tarihleri belli bir destek takvimi. Örneğin OpenShift 4.22 bir EUS (Extended Update Support) sürümüdür; bakım desteği 2027-12-31'e, EUS ikinci dönemi 2029-06-30'a kadar sürer (`versions.yaml`).
3. **Sertifikasyon:** Donanım, bulut ve yazılım ortaklarının ürünle birlikte çalıştığının Red Hat tarafından onaylanması (Ecosystem Catalog'da listelenir).
4. **Güncellenmiş içerik:** Güvenlik düzeltmeleri, imzalı paketler ve image'lar, Red Hat'in kimlik doğrulamalı registry'lerine erişim.

Kubernetes'in kendisi de bu modelin bir örneğidir: Kubernetes projesi her alt sürümü (minor) yaklaşık **1 yıl** yamalar ve aynı anda yalnızca son üç alt sürümü sürdürür (kubernetes.io/releases, 2026-12-07). Bir kurum 1 yıldan uzun süre aynı sürümde kalmak veya bir destek hattı istiyorsa ticari bir dağıtıma yönelir.

**Bu kursta göreceğiniz upstream → ürün çiftleri:**

| Topluluk (upstream) | Red Hat ürünü (downstream) | Not |
|---|---|---|
| Fedora Linux → CentOS Stream | Red Hat Enterprise Linux (RHEL) | CentOS Stream kendini Fedora ile RHEL arasında bir "orta akış" (midstream), RHEL geliştirmesinin hemen önünden giden ve sürekli güncellenen bir dağıtım olarak tanımlar. |
| CentOS Stream CoreOS (SCOS) | Red Hat Enterprise Linux CoreOS (RHCOS) | SCOS, OKD node'larının işletim sistemidir (5.2). RHCOS ise RHEL paketlerinden oluşur. |
| Kubernetes + OKD | Red Hat OpenShift Container Platform | OKD kendini "Red Hat OpenShift'e güç veren, Kubernetes'in topluluk dağıtımı" olarak tanımlar. |
| KubeVirt | Red Hat OpenShift Virtualization | Red Hat'in SSS sayfası OpenShift Virtualization'ın upstream KubeVirt projesine dayandığını yazar. |

> **Uyarı — En sık yanılgı:** "OKD, OpenShift'in ücretsiz deneme sürümüdür" **yanlıştır**. OKD ayrı bir topluluk dağıtımıdır: kendi sürüm takvimi, kendi düğüm işletim sistemi (SCOS) ve topluluk desteği vardır. OpenShift'in denemesi ise 60 günlük, kendi kendine destekli bir değerlendirme aboneliğidir (5.6.4). İkisi farklı şeylerdir.

### 5.2 İşletim sistemleri

#### RHEL — genel amaçlı işletim sistemi

**Red Hat Enterprise Linux (RHEL)**, sunucuların, sanal makinelerin ve iş istasyonlarının genel amaçlı işletim sistemidir. M01'de lab makinenizde kullandığınız sistem budur (GCP'de RHEL 10.3). Paketler `dnf` ile kurulur, servisler `systemd` ile yönetilir, sistem `subscription-manager` ile Red Hat'e kaydedilir (M01). Red Hat Developer programının indirme sayfasında 2026-12-07 itibarıyla en yeni sürüm **RHEL 10.3**'tür.

#### RHCOS — OpenShift node'larının işletim sistemi

**Red Hat Enterprise Linux CoreOS (RHCOS)**, yalnızca OpenShift node'ları için tasarlanmış, tek amaçlı bir container işletim sistemidir. Resmî belgeler şunları söyler:

- RHCOS, OpenShift'in **bir bileşeni olarak** desteklenir ve OpenShift'teki **bütün node türleri için desteklenen tek işletim sistemidir**.
- Güncellemeler paket paket değil, **bir bütün olarak** gelir: `rpm-ostree` yeni işletim sistemi görüntüsünü indirir, diske yazar ve node bir sonraki açılışta yeni sürümle başlar. Bu işi OpenShift'teki **Machine Config Operator (MCO)** yönetir; işletim sistemi güncellemesi cluster güncellemesinin bir parçasıdır.
- `/etc`, `/boot` ve `/var` yazılabilir olsa da **yalnızca Machine Config Operator tarafından değiştirilmek üzere** tasarlanmıştır.
- Node'un ilk yapılandırması **Ignition** dosyalarıyla yapılır (M18).

RHCOS'un taban RHEL sürümü OpenShift sürümüne göre değişir:

| OpenShift | RHCOS'un taban paketleri | Kaynak |
|---|---|---|
| 4.22 | RHEL 9.8 | OpenShift 4.22 sürüm notları |
| 5.0 | RHEL 10.2 (yeni kurulumların varsayılanı) | OpenShift 5.0 sürüm notları. 4.x'ten 5.0'a yükseltilen cluster'larda node'lar ayrıca RHCOS 10.2'ye geçirilebilir; aynı cluster'da RHCOS 9.x ve 10.2 node'larının karışık çalışması desteklenmez. RHCOS 9.x desteği 5.0'da kullanımdan kaldırıldı (deprecated), 5.3'te çıkarılacak. |

> **Uyarı — RHCOS'a RHEL gibi davranmayın:** Bir OpenShift node'una SSH ile girip `dnf install` ile paket kurmak, bir yapılandırma dosyasını elle değiştirmek veya servisleri elle ayarlamak desteklenen yol değildir. Bu değişiklikler bir sonraki güncellemede kaybolabilir veya Machine Config Operator ile çakışabilir. Node yapılandırması `MachineConfig` nesneleriyle yapılır (M09, M19). RHEL'de alıştığınız "sunucuya gir, düzelt" refleksini node'larda bırakın.

#### Fedora CoreOS ve CentOS Stream CoreOS

- **Fedora CoreOS (FCOS)**, kendini "otomatik güncellenen, container iş yüklerini güvenli ve ölçekli çalıştırmak için tasarlanmış minimal bir işletim sistemi" olarak tanımlar. RHCOS ile aynı teknolojileri (Ignition, `rpm-ostree`) kullanır ve Fedora tabanlıdır. FCOS'un RHCOS'un doğrudan upstream'i olduğunu söyleyen resmî bir ifade bu modül yazılırken bulunamadı (**doğrulanmadı**); ikisini "aynı teknolojiyi kullanan kardeş sistemler" olarak düşünün.
- **CentOS Stream CoreOS (SCOS)**, OKD node'larının işletim sistemidir. OKD projesi 4.16 sürümünden itibaren Fedora CoreOS'tan SCOS'a geçmiştir (OKD SCOS SSS sayfası). OKD'nin güncel sürüm adlarındaki `okd-scos` eki (ör. `5.0.0-okd-scos.9`) bunu gösterir.

> **Not:** OKD'nin bazı dokümantasyon sayfalarının gezinme menüsünde hâlâ "Fedora CoreOS" başlıkları görünebilir. Güncel sürümlerin düğüm işletim sistemi için OKD'nin sürüm adlarına ve SCOS SSS sayfasına bakın.

### 5.3 OpenShift ailesi

OpenShift tek bir ürün değil, aynı platformun farklı biçimlerde sunulduğu bir ailedir. OpenShift 4.22 ve 5.0 belgeleri aileyi iki gruba ayırır.

#### Kendi yönettiğiniz paketler (self-managed editions)

Hepsi aynı OpenShift yazılımını kullanır; fark, abonelikle hangi özelliklerin kullanılabildiğidir.

| Paket | Belgelerdeki tanım (özet) | Bu kursta |
|---|---|---|
| **Red Hat OpenShift Kubernetes Engine (OKE)** | RHCOS üzerinde, kurumsal Kubernetes'in güvenlik odaklı temel yetenekleri. Geliştirici araçları (Source-to-Image, build'ler, Pipelines, geliştirici konsol görünümü) dahil değildir. | Karşılaştırma için |
| **Red Hat OpenShift Container Platform (OCP)** | Container uygulamaları geliştirmek ve ölçeklemek için eksiksiz operasyon ve geliştirici hizmetleri. | Kursun anlattığı ürün |
| **Red Hat OpenShift Platform Plus (OPP)** | OpenShift Container Platform'un üzerine kurulur; çoklu cluster yönetimi, gelişmiş güvenlik ve registry gibi ek ürünleri kapsar (ayrıntılı içerik listesi bu modülde doğrulanmadı). | İleri seviye modüllerde anılır |
| **Red Hat OpenShift Virtualization Engine (OVE)** | Yalnızca sanal makine (VM) çalıştırmak için, OpenShift'in sanallaştırma yeteneklerini sunan sade paket. Belgelere göre bu abonelikle abone olunan host'larda sınırsız VM çalıştırabilirsiniz, ama container olarak uygulama çalıştıramazsınız. | M21–M26'da anılır |

#### Yönetilen hizmetler (cloud services editions)

Cluster'ı Red Hat (ve bulut sağlayıcısı) işletir; siz uygulamalarınıza odaklanırsınız. Bunlar **ayrı ürünler değil, OpenShift'in yönetilen biçimleridir**: aynı `oc`, aynı Web Console, aynı API'ler.

| Hizmet | Kim işletir | Faturalama | Not |
|---|---|---|---|
| **Red Hat OpenShift Service on AWS (ROSA)** | AWS ve Red Hat birlikte; cluster yönetimi Red Hat SRE ekibince | ROSA hizmet ücreti + AWS altyapı ücretleri (AWS dokümanı) | İki mimari: barındırılan control plane (hosted control planes, HCP) ve "classic architecture" (Red Hat yaşam döngüsü API'sinde ayrı ürün: "Red Hat OpenShift Service on AWS (classic architecture)"). |
| **Microsoft Azure Red Hat OpenShift (ARO)** | Red Hat ve Microsoft birlikte geliştirir, işletir, destekler | Cluster'lar sizin Azure aboneliğinize kurulur ve Azure faturanıza eklenir | Microsoft dokümanına göre "standard" ve "hosted control planes" mimarileri vardır. |
| **Red Hat OpenShift Dedicated** | Red Hat | Bu modülde doğrulanmadı | 4.22 ve 5.0 belgeleri onu "Google Cloud üzerinde sunulan yönetilen OpenShift" olarak anar. |
| **Red Hat OpenShift on IBM Cloud** | IBM Cloud | Bu modülde doğrulanmadı | IBM Cloud üzerinde yönetilen OpenShift. |

> **Not — Adlar:** "ROSA" ve "ARO" kısaltmadır; resmî adlar yukarıdaki gibidir. Bir bulut sağlayıcısının portalında ROSA veya ARO açtığınızda **ücretli** kaynak oluşturursunuz. Bu kursun varsayılan bulut bütçesi sıfırdır; bu hizmetler kursta yalnızca anlatılır.

#### OKD

**OKD**, kendini "Red Hat OpenShift'e güç veren, Kubernetes'in topluluk dağıtımı" olarak tanımlar. okd.io'ya göre 2026-12-07 itibarıyla güncel sürüm **5.0** (son yayın `5.0.0-okd-scos.9`), geliştirme adayı **5.1**'dir. OKD:

- Topluluk tarafından desteklenir (Slack kanalı, e-posta grubu, GitHub). Red Hat destek aboneliği yoktur.
- Düğümlerinde RHCOS değil SCOS çalıştırır.
- OKD'nin SCOS SSS sayfası, Red Hat'in yalnızca OpenShift için sunduğu içeriğe (ör. Red Hat Operator'larına) OKD cluster'ında Red Hat pull secret'ı ile erişmenin **Red Hat Hizmet Koşullarının ihlali** olacağını açıkça yazar.

#### Öğrenme ortamları: Developer Sandbox ve OpenShift Local

Bu ikisi haritada "ürün" değil **öğrenme ve geliştirme ortamı** kutusundadır; ikisi de üretim için değildir.

| | Developer Sandbox (ENV-00) | OpenShift Local (ENV-01) |
|---|---|---|
| Nerede çalışır | Red Hat'in paylaşımlı, çok kiracılı (multi-tenant) cluster'ında; tarayıcıdan | Kendi makinenizde (bu kursta GCP VM'inde) tek node'lu sanal makine olarak |
| Süre | 30 gün; işinizi deneme bitmeden dışa aktarıp bir sonraki 30 günlük denemede içe aktarabileceğiniz belirtilir | Süre sınırı yok; paket sertifikaları sürüm yayınından 1 yıl sonra dolar (`crc start` gerektiğinde yeniler) |
| Ücret | Ücretsiz, kredi kartı istemez, telefon doğrulaması ister | İndirme ücretsiz (Red Hat Developer üyeliği + pull secret). Kursun GCP VM'i ücretli. |
| Yetki | Yalnızca kendi projenizde (`<kullanıcı>-dev`); cluster-admin yok | `developer` (normal kullanıcı) ve `kubeadmin` (cluster-admin) |
| Kısıtlar | Kesintisiz 12 saat çalışan Pod'lar silinir (uygulama tanımı kalır, yeni Pod açılır); Linux VM'ler 1 saat sonra kapatılır | Tek node; yükseltme yok (yeni sürüm = sil ve yeniden kur); iç içe sanallaştırma desteklenmez |
| Resmî kullanım amacı | Ücretsiz, taahhütsüz deneme ortamı | "Yalnızca yerel geliştirme, deneme ve test; çok node'lu üretim kullanımı değil" |

### 5.4 Sanallaştırma tarafı

#### Red Hat Virtualization (RHV) — ömrünü tamamladı

**Red Hat Virtualization (RHV)**, oVirt projesine dayanan, geleneksel (KVM tabanlı) bir sanallaştırma yönetim ürünüydü. Red Hat'in resmî yaşam döngüsü verisine göre son sürüm **RHV 4.4**'ün:

| Evre | Bitiş tarihi |
|---|---|
| Tam destek (Full Support) | 2022-08-31 |
| Bakım desteği (Maintenance Support) | 2024-08-31 |
| Uzatılmış ömür evresi (Extended life phase) ve ömür sonu (End of Life) | **2026-08-31** |

Yani bu modülün doğrulama tarihinde (2026-12-07) RHV 4.4 **ömrünü tamamlamıştır**. RHV kullanan kurumların sanal makinelerini desteklenen bir platforma taşıması gerekir. Bu kurs, böyle bir geçişin hedef platformu olarak OpenShift Virtualization'ı ve taşıma aracı olarak Migration Toolkit for Virtualization'ı ele alır (M26). Kursta RHV kurulmaz.

#### OpenShift Virtualization

**Red Hat OpenShift Virtualization**, sanal makineleri OpenShift üzerinde, Kubernetes kaynakları olarak çalıştırmanızı sağlar. Red Hat'in SSS sayfasına göre:

- Upstream **KubeVirt** projesine (CNCF projesi) dayanır.
- **Ayrı bir ürün veya ek paket değildir**; kendi yönettiğiniz OpenShift aboneliklerine, OpenShift Virtualization Engine'e ve ROSA'ya dahildir. OKE ile OCP karşılaştırma tablosunda da "Included" olarak geçer.
- OpenShift üzerine bir **Operator** olarak kurulur (M22).

VM'ler ve container'lar aynı cluster'da, aynı ağ ve depolama kavramlarıyla yan yana çalışır. Ayrıntı ve lablar M21–M26'dadır.

> **Uyarı — Kursun ortamlarında sanallaştırma:** OpenShift Virtualization gerçek donanım sanallaştırması ister. OpenShift Local (ENV-01) bir sanal makinedir; GCP VM'inin içinde çalışınca VM'ler üç kat iç içe sanallaştırmaya düşer ve bu ortamda **çalışmaz** (ENV-01 kılavuzu, Ek B). Bulut VM'lerinde iç içe sanallaştırma üzerinde OpenShift Virtualization Red Hat tarafından **desteklenmez**; Seviye 3 lablarının ortamları ayrıca planlanacaktır.

#### Bildiğiniz kavramların karşılığı

Daha önce VMware vSphere veya RHV yönettiyseniz aşağıdaki tablo bir başlangıç noktasıdır. Karşılıklar **kabaca**dır; davranışlar birebir aynı değildir (ayrıntı M21).

| Geleneksel sanallaştırma | OpenShift Virtualization |
|---|---|
| Yönetim sunucusu (vCenter, RHV Manager) | OpenShift API sunucusu ve Web Console |
| Hipervizör host'u (ESXi, RHV host) | Worker node (RHCOS + KVM) |
| Sanal makine | `VirtualMachine` kaynağı (çalışırken bir `VirtualMachineInstance`) |
| Datastore / storage domain | `StorageClass` ve `PersistentVolumeClaim` |
| Port group / mantıksal ağ | Pod ağı ve `NetworkAttachmentDefinition` ile ek ağlar |
| Canlı taşıma (vMotion, live migration) | Canlı taşıma (live migration) |
| Şablon (template) | Şablonlar ve instance type'lar |

### 5.5 Kubernetes ile OpenShift arasındaki farklar

M04'te öğrendiğiniz her şey OpenShift'te geçerlidir: `Pod`, `Deployment`, `Service`, `ConfigMap`, `Secret`, `Job` aynı API nesneleridir. OpenShift bunların **üstüne** bir platform kurar ve bazı varsayılanları **sıkılaştırır**. Kısaca:

```mermaid
flowchart TB
    subgraph OCP["OpenShift = Kubernetes + platform"]
        direction TB
        subgraph ADD["OpenShift'in ekledikleri"]
            A1["Web Console"]
            A2["oc CLI"]
            A3["Project, Route"]
            A4["BuildConfig, ImageStream, yerleşik registry"]
            A5["OLM + software catalog"]
            A6["OAuth sunucusu"]
            A7["İzleme yığını"]
            A8["SCC: root yok, rastgele UID"]
        end
        K8S["Kubernetes çekirdeği<br/>Pod · Deployment · Service · ConfigMap · Secret · PVC"]
        OS["RHCOS node'ları + Operator'larla yönetilen kurulum ve güncelleme"]
        ADD --> K8S --> OS
    end
```

#### Karşılaştırma tablosu

| Konu | Upstream Kubernetes | OpenShift | Ayrıntı |
|---|---|---|---|
| Kurulum ve güncelleme | Dağıtıma göre değişir (`kubeadm`, `kind`, bulut hizmeti); ağ, giriş (ingress), izleme gibi parçaları siz seçip kurarsınız | Kurulum programı (`openshift-install`) cluster'ı uçtan uca kurar. Platform bileşenleri **cluster Operator'ları** olarak çalışır ve güncellemeyi Cluster Version Operator yönetir; node işletim sistemi bu güncellemenin parçasıdır | M18, M19 |
| Node işletim sistemi | Herhangi bir Linux dağıtımı | RHCOS (bütün node türleri için desteklenen tek işletim sistemi) | 5.2 |
| Web arayüzü | Çekirdekte yok; ayrı kurulan araçlar | **Web Console** hazır gelir. 4.19'dan beri yönetici ve geliştirici görünümleri tek arayüzde birleşmiştir; ayrı "Developer" görünümü varsayılan olarak kapalıdır, yönetici açabilir | M06 |
| Komut satırı | `kubectl` | `oc`: `kubectl`'in bütün komutları + `oc login`, `oc new-project`, `oc new-app`, `oc expose` gibi eklemeler. `oc` arşivinde `kubectl` de gelir | M06 |
| Çalışma alanı | `Namespace` | `Project`: namespace'in OpenShift görünümü. Normal kullanıcı `oc new-project` ile kendi projesini isteyebilir (yönetici kapatabilir) | M06 |
| Dışa açma | `Ingress` (+ ayrı kurulan bir Ingress denetleyicisi) veya Gateway API | `Route` + HAProxy tabanlı yerleşik Ingress denetleyicisi (Ingress Controller; Ingress Operator yönetir). `Ingress` nesneleri de desteklenir, OpenShift onlardan `Route` üretir | M07, M14 |
| Build | Çekirdekte yok; dış CI araçları | `BuildConfig`, Source-to-Image (S2I), `ImageStream` | M07 |
| Image registry | Çekirdekte yok | Yerleşik OpenShift image registry (`ImageRegistry` yeteneği; kurulumda kapatılabilir) | M07 |
| Operator kataloğu | OLM ayrıca kurulur | OLM ve Web Console'daki **software catalog** hazır gelir; Red Hat, sertifikalı ve topluluk katalogları tanımlıdır | 5.6.9, M10 |
| Varsayılan güvenlik | Pod Security Admission; container image'da yazan kullanıcıyla (çoğu zaman root) çalışır | **SCC** (`restricted-v2`) + Pod Security Admission. Container, projeye ayrılmış aralıktan **rastgele, root olmayan bir UID** ile çalışır; root isteyen Pod reddedilir | M03, M10, M33 |
| Kimlik doğrulama | Çekirdekte kullanıcı nesnesi yok; sertifika veya dış kimlik sağlayıcı | Yerleşik **OAuth sunucusu**; htpasswd, LDAP, OpenID Connect gibi kimlik sağlayıcılarıyla bağlanır | M10, M31 |
| İzleme | Ayrı kurulur (Prometheus vb.) | Platform izleme yığını (Prometheus tabanlı) hazır gelir. OpenShift Local'da varsayılan olarak kapalıdır | M34 |
| Destek ve yaşam döngüsü | Topluluk; her alt sürüm ~1 yıl yama alır | Red Hat aboneliği; yayımlanmış yaşam döngüsü, EUS sürümleri (ör. 4.22) | 5.1, M19 |

> **Not — Kubernetes manifest'leri OpenShift'te çalışır:** OpenShift'in API'si Kubernetes API'sini kapsar. M04'teki `Deployment` ve `Service` dosyalarınızı hiç değiştirmeden `oc apply -f` ile OpenShift'e uygulayabilirsiniz. Değişen tek şey, container'ın **hangi kullanıcıyla** çalıştığıdır. LAB-05-02'de bunu kendi gözünüzle göreceksiniz: aynı `agnhost` image'ı `kind` cluster'ında root (UID 0) olarak, OpenShift'te ise `1000680000` gibi rastgele bir UID ile çalışır.

> **Not — `restricted-v3`:** OpenShift 4.20'den beri (4.22 ve 5.0'da) yeni kurulumlarda `restricted-v3` SCC'si de bütün kimliği doğrulanmış kullanıcılara açıktır. Bu SCC Pod'un kullanıcı namespace'inde (`hostUsers: false`) çalışmasını zorunlu kılar; `hostUsers: false` yazmayan Pod bu SCC'nin doğrulamasından geçemez, bu yüzden sıradan Pod'lara `restricted-v2` uygulanır.

### 5.6 Hesap ve abonelik rehberi

Bu bölüm, kurs boyunca karşılaşacağınız her hesap, abonelik, portal ve indirmeyi aynı kalıpla anlatır: **nedir · ücret durumu · nereden · bu kursta nerede**.

#### 5.6.1 Red Hat hesabı ve Red Hat Developer programı

- **Nedir:** Red Hat hesabı, bütün Red Hat sitelerinde (developers.redhat.com, console.redhat.com, access.redhat.com) tek girişle (sso.redhat.com) kullandığınız kimliktir. **Red Hat Developer programı**, bu hesaba bağlanan üyeliktir; öğrenme materyalleri, dokümantasyon, Developer Sandbox ve "birçok ürüne 1 yıllık abonelik" içerir.
- **Ücret:** Red Hat'in indirme sayfası Developer programını "ücretsiz üyelik (no-cost membership)" olarak tanımlar.
- **Nereden:** <https://developers.redhat.com> → giriş/kayıt.
- **Bu kursta:** M00'da açtınız (LAB-00-04). Sandbox, OpenShift Local indirmesi ve pull secret için gereklidir.

> **İpucu — Kişisel hesap kullanın:** Şirket e-postanızla açılmış bir hesap, şirketinizin Red Hat kurumsal hesabına (organizasyonuna) bağlı olabilir. Bu durumda şirketin aboneliklerini görebilir, ama bireysel Developer aboneliği alamayabilir veya kurum yöneticisinin kurallarına tabi olabilirsiniz. Kurs için kişisel e-postanızla açılmış ayrı bir hesap kullanın.

#### 5.6.2 RHEL için Developer Subscription for Individuals

- **Nedir:** Bireylere verilen, RHEL ve bazı ek bileşenleri kapsayan **ücretsiz** abonelik. Resmî SSS ve koşullar (2026-12-07):
  - **Yalnızca bireyler** içindir; "kuruluşlar veya ekipler için değildir". Hesap başına bir tane eklenebilir.
  - En fazla **16 sistem** (fiziksel veya sanal).
  - **1 yıllık** abonelik; süre dolmadan önceki 30 gün içinde veya dolduktan sonra yenilenir. Red Hat bitişten 30 gün önce ve bitiş günü e-posta gönderir; yenileme, koşulları yeniden kabul etmekle anında gerçekleşir. Yenilemezseniz sisteminizden bir şey silinmez, ama güncelleme alamazsınız.
  - İzin verilen kullanım: demo, prototip, kalite güvence (QA), **küçük üretim** kullanımları ve bulut erişimi (Cloud Access).
  - **Kendi kendine destek:** Destek vakası açılamaz; bilgi bankası ve tartışma grupları kullanılır.
  - Koşullar metnine göre hak "kişisel sıfatınızla, bireysel kullanımınız içindir", başkasına devredilemez ve bir kurum adına kullanılamaz. Koşulların dışına çıkan kullanım, ilgili abonelik ücretinin ödenmesini gerektirir.
  - Ekipler için **Red Hat Developer Subscription for Teams** vardır: uygun koşulları taşıyan, Red Hat müşterisi kurumlara satış temsilcisi üzerinden, ek ücret olmadan sunulur; isteğe bağlı ücretli destek seçenekleri içerir.
- **Nereden:** <https://developers.redhat.com/products/rhel/download> (Developer programına katılınca abonelik hesaba eklenir).
- **Bu kursta:** ENV-01'in isteğe bağlı BYOS yolunda ve kendi bilgisayarınıza RHEL kurmak isterseniz. Kursun GCP ana yolu RHEL PAYG image'ı kullanır; orada bu abonelik gerekmez (M01).

> **Uyarı:** "Küçük üretim" ifadesi, bu aboneliği bir şirketin üretim sistemleri için kullanabileceğiniz anlamına gelmez: hak bireyseldir ve bir kurum adına kullanılamaz. Şirket sistemleri için şirketin kendi aboneliği gerekir.

#### 5.6.3 Abonelik yönetimi, etkinleştirme ve kayıt

- **Abonelikleri görmek:** Hesabınızdaki abonelikleri (ör. Developer Subscription, bir deneme) Hybrid Cloud Console'daki abonelik bölümünde ve Customer Portal'ın abonelik yönetimi sayfasında görürsünüz. Red Hat'in yenileme makalesi, yenileme onay kutusunu göremezseniz "Customer Portal'daki Subscriptions sayfasına" bakmanızı söyler. Menü adları ve tam adresler sık değiştiği için LAB-05-01'de "ne arıyoruz" mantığıyla bulacaksınız.
- **Etkinleştirme:** Bir deneme (trial) veya Developer aboneliği, ilgili sayfada koşulları kabul ettiğinizde hesabınıza eklenir.
- **Sistem kaydı:** Bir RHEL sistemi, aboneliği kullanabilmek için Red Hat'e kaydedilir (`subscription-manager register`, M01). Kayıtlı sistem, 16 sistem sınırından düşer; kullanmadığınız VM'lerin kaydını silmeyi unutmayın (ENV-01 kılavuzu, sorun giderme).
- **Süre dolunca:** Developer Subscription'da sistem çalışmaya devam eder, güncelleme gelmez (5.6.2). OpenShift değerlendirmesi için 5.6.4'e bakın.

#### 5.6.4 Denemeler: OpenShift değerlendirme hakkı ve Developer Sandbox

Red Hat'in deneme sayfası (<https://www.redhat.com/en/products/trials>, 2026-12-07) şu OpenShift ve RHEL denemelerini listeler:

| Deneme | Süre | Destek | Koşul |
|---|---|---|---|
| Red Hat OpenShift Container Platform | 60 gün | Kendi kendine destek | Red Hat hesabı, koşulların kabulü; daha önce kullandıysanız son bitişten sonra 90 gün bekleme |
| Red Hat OpenShift Virtualization Engine | 60 gün | Kendi kendine destek | Red Hat hesabı; 90 gün bekleme |
| Red Hat OpenShift Dedicated | 60 gün | Kendi kendine destek | Mevcut bir Google Cloud hesabında tek deneme cluster'ı; 90 gün bekleme |
| Red Hat OpenShift on Developer Sandbox | 30 gün | Kendi kendine destek | Red Hat hesabı, koşulların kabulü |
| Red Hat Enterprise Linux | 60 gün | Kendi kendine destek | Red Hat hesabı; 90 gün bekleme |

**OpenShift değerlendirme labının yaşam döngüsü:**

1. **Başlangıç:** Developer programının indirme sayfası 60 günlük denemeyi "dahili kullanım senaryosu testi için kendi kendine destekli abonelik" olarak tanımlar. OpenShift Cluster Manager belgelerine göre yeni kurulan bir OpenShift cluster'ı Cluster Manager'a kendiliğinden kaydedilir ve **60 günlük bir değerlendirme aboneliğine** bağlanır (bu bilgi resmî sayfanın arama özetinden alınmıştır; sayfa otomatik erişime kapalı olduğu için tam metni **doğrulanmadı**).
2. **Kullanım:** Deneme süresince destek vakası açamazsınız; dokümantasyon ve bilgi bankası kullanılır.
3. **Bitiş:** Süre dolduğunda cluster'ın ve iş yüklerinin çalışmaya devam edip etmediği, güncelleme alıp alamayacağı resmî bir sayfada açıkça bulunamadı (**doğrulanmadı**). Resmî öneri, değerlendirme bitmeden cluster'ın abonelik ayarlarını gerçek bir aboneliğe geçirmektir (Cluster Manager'da cluster'ın abonelik ayarları).
4. **Yeniden deneme:** Aynı deneme, son bitişten 90 gün sonra yeniden etkinleştirilebilir.

> **Uyarı — OpenShift Dedicated denemesi farklıdır:** Red Hat'in bilgi bankası, OpenShift Dedicated deneme cluster'larının 60 gün sonunda tam aboneliğe geçirilmezse **bütün kaynaklarıyla birlikte otomatik silindiğini** belirtir (arama özetinden; makale metni **doğrulanmadı**). Ayrıca deneme bir Google Cloud hesabında çalışır; o hesaptaki altyapı ücretlerinin denemeye dahil olup olmadığı **doğrulanmadı**. Kursta kullanılmaz.

**Developer Sandbox'ın yaşam döngüsü** (SSS, 2026-12-07): 30 gün etkin kalır; kredi kartı istenmez; sahte hesapları önlemek için geçerli bir telefon numarası istenir; kesintisiz 12 saat çalışan Pod'lar silinir ama uygulamanız (Deployment vb.) kalır ve yeni Pod açılır; Linux VM'ler 1 saat kesintisiz çalıştıktan sonra kapatılır. SSS, deneme bitmeden işinizi dışa aktarıp bir sonraki 30 günlük denemenize aktarabileceğinizi söyler; süre bitince verinizin ne zaman silindiği yazılı değildir (**doğrulanmadı**). Sandbox paylaşımlı, çok kiracılı bir cluster'dır; çalışan OpenShift sürümü sayfada yazılı değildir (LAB-00-04 challenge'ında Console'dan okudunuz).

#### 5.6.5 Üç portal (ve Red Hat Developer)

| Site | Resmî adı | Ne için gidersiniz | Bu kursta |
|---|---|---|---|
| <https://console.redhat.com> | Red Hat Hybrid Cloud Console | OpenShift Cluster Manager (`/openshift`): cluster listesi, kurulum programı, `oc` ve diğer araçların indirme sayfası, **pull secret**, OpenShift Local indirmesi; abonelik ve envanter bilgileri | LAB-05-01, ENV-01 (pull secret), M18 |
| <https://access.redhat.com> | Red Hat Customer Portal | Bilgi bankası (knowledge base) makaleleri, ürün indirmeleri (`/downloads`), ürün yaşam döngüsü sayfaları, destek vakaları, abonelik yönetimi, registry service account'ları | LAB-05-01, sorun giderme |
| <https://catalog.redhat.com> | Red Hat Ecosystem Catalog | Sertifikalı yazılımlar, container image'ları (sağlık notu, etiketler, çekme komutu), sertifikalı donanım ve bulut sağlayıcıları, iş ortakları | LAB-05-01 (bir UBI image'ının sayfası) |
| <https://developers.redhat.com> | Red Hat Developer | Developer programı, RHEL ISO indirmesi, Developer Sandbox, OpenShift Local tanıtımı, öğrenme materyalleri | M00, LAB-05-01 |
| <https://docs.redhat.com> | Red Hat Documentation | Ürün belgeleri (OpenShift 4.22 ve 5.0 dahil) | Bütün kurs |

> **İpucu:** "Bir şeyi **indireceksem veya OpenShift ile ilgili bir hesap işi** yapacaksam console.redhat.com; **bir sorunun çözümünü veya bir politika sayfasını** arıyorsam access.redhat.com; **bir image'ın veya ürünün sertifikalı olup olmadığını** soruyorsam catalog.redhat.com." Bu kural çoğu durumda doğru yere götürür.

#### 5.6.6 Red Hat container registry'leri

Red Hat'in registry kimlik doğrulama makalesine (<https://access.redhat.com/articles/RegistryAuthentication>, 2026-12-07) göre:

| Registry | Kimlik doğrulama | İçerik |
|---|---|---|
| `registry.access.redhat.com` | **Gerekmez** | Kimlik doğrulamasız erişilebilen Red Hat image'ları. Kursta kullandığınız UBI image'ları (`ubi10/httpd-24`, `ubi10/ubi-minimal`) buradan çekilir (M03, M04). |
| `registry.redhat.io` | **Gerekir** (Red Hat girişi veya registry service account) | Red Hat ürün image'ları. OpenShift'in Operator katalog image'ları da buradadır. |
| `registry.connect.redhat.com` | **Gerekir** | Üçüncü taraf (sertifikalı iş ortağı) image'ları. |
| `quay.io` | Pull secret'ta kimlik bilgisi bulunur | OpenShift'in sürüm (release) image'ları için kullanılır. |

**Registry service account:** Paylaşılan ortamlarda (ör. bir OpenShift cluster'ı, bir CI sunucusu) kişisel Red Hat parolanızı kullanmak yerine <https://access.redhat.com/terms-based-registry/> adresinden bir **registry service account** oluşturulması önerilir. Bu hesaplar siz silene kadar geçerlidir, süreleri dolmaz. Kursta ileri modüllerde kullanılacaktır; bu modülde yalnızca yerini öğrenirsiniz.

#### 5.6.7 Pull secret

- **Nedir:** Pull secret, hesabınıza özel kimlik bilgilerini içeren bir JSON dosyasıdır. OpenShift'in kurulum programı ve OpenShift Local, Red Hat'in registry'lerinden image çekebilmek için bu dosyayı ister. OpenShift belgelerindeki örneğe göre dosyanın `auths` alanında şu dört adres için kimlik bilgisi bulunur: `cloud.openshift.com`, `quay.io`, `registry.connect.redhat.com`, `registry.redhat.io`. Bunlardan `cloud.openshift.com` girdisi cluster'ın Red Hat'e uzaktan sağlık bilgisi (Insights, telemetri) göndermesi için kullanılır.
- **Ücret:** Red Hat hesabıyla ücretsiz alınır.
- **Nereden:** Hybrid Cloud Console'da OpenShift Cluster Manager'ın pull secret sayfası (<https://console.redhat.com/openshift/install/pull-secret>) ve OpenShift Local indirme sayfası (<https://console.redhat.com/openshift/create/local>). İkisi de giriş ister.
- **Bu kursta:** ENV-01'de `crc start` için (ENV-01 kılavuzu, Faz F). LAB-05-01'de yalnızca **yerini** bulursunuz; indirmez, kopyalamazsınız.

**Güvenli saklama kuralları:**

1. Pull secret bir **paroladır**. Repoya, sohbet kanalına, e-postaya, ekran görüntüsüne, `evidence/` dosyalarına ve paylaşılan belgelere girmez.
2. Dosyayı ev dizininizde, yalnızca sizin okuyabileceğiniz izinle (`600`) tutun ve bir git çalışma ağacının **dışında** saklayın (ENV-01 kılavuzu, F.2). Kurs reposunun `.gitignore` dosyası `pull-secret*` adlarını engeller, ama ilk savunma sizsiniz.
3. İçeriğini `cat` ile ekrana basmayın; ekran paylaşımı sırasında açmayın.
4. Sınıfta yardım isterken hata mesajını paylaşın, dosyanın kendisini asla paylaşmayın. Eğitmen de sizden pull secret'ınızı istemez.

**Pull secret sızarsa ne yapılır:** Red Hat'in bilgi bankasında "How to request pull-secret rotation" (pull secret yenilemesi nasıl istenir) başlıklı bir makale vardır (<https://access.redhat.com/solutions/6992996>). Makalenin sorun bölümü "güvenlik nedeniyle yeni bir pull secret gerekmesi" durumunu tanımlar; çözüm adımları giriş gerektirdiği için bu modülde **doğrulanmadı**. Güvenli varsayım şudur: sızdığını düşündüğünüz anda bu makaledeki yolu izleyerek yeni bir pull secret isteyin. Yeni pull secret'ı aldıktan sonra kendi kurduğunuz cluster'larda da güncellemeniz gerekir: OpenShift'te cluster genelindeki pull secret `openshift-config` namespace'indeki `pull-secret` Secret'ıdır ve onu yalnızca cluster-admin değiştirir (M19). OpenShift Local'da yeni dosyayı `crc config set pull-secret-file` ile gösterirsiniz (doğrulanmalı: mevcut instance'ın yeni dosyayı yeniden başlatmada kullanıp kullanmadığı).

> **Uyarı — OKD'de Red Hat pull secret'ı:** Red Hat'in yalnızca OpenShift için sunduğu içeriği bir OKD cluster'ında Red Hat pull secret'ınızla çekmek, OKD SSS'ine göre Red Hat Hizmet Koşullarının ihlalidir (5.3).

#### 5.6.8 İndirilenler (bu modülde yalnızca yerleri)

| İndirme | Nereden | Ne zaman kurulur |
|---|---|---|
| RHEL kurulum ISO'su | <https://developers.redhat.com/products/rhel/download> (2026-12-07'de en yeni: RHEL 10.3; x86_64 ve aarch64 için Boot ISO ve DVD ISO) veya Customer Portal indirmeleri (<https://access.redhat.com/downloads>) | M01 (isteğe bağlı yerel VM) |
| RHCOS dosyaları | Kurulum programı doğru RHCOS görüntüsünü kendisi bilir: `openshift-install coreos print-stream-json` görüntü adreslerini listeler; ayna: `https://mirror.openshift.com/pub/openshift-v4/<mimari>/dependencies/rhcos/` | M18 |
| OpenShift kurulum programı (`openshift-install`) | Hybrid Cloud Console → OpenShift → Cluster Type sayfası (<https://console.redhat.com/openshift/install>): altyapıyı, işletim sistemini ve mimariyi seçip indirirsiniz. Belirli bir sürüm için: <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/> | M18 |
| `oc` CLI | Cluster'ın Web Console'u → **?** → **Command Line Tools** (cluster sürümüyle eşleşir, önerilen yol); <https://console.redhat.com/openshift/downloads>; <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/>; Customer Portal'da OpenShift indirme sayfası | M06 |
| `kubectl` | `oc` arşivinin içinde gelir (OpenShift belgeleri); upstream: <https://kubernetes.io/docs/tasks/tools/> | M04 (upstream), M06 |
| `virtctl` | OpenShift Virtualization kurulu cluster'da Web Console → **?** → **Command Line Tools** → "virtctl - KubeVirt command line interface"; upstream: <https://github.com/kubevirt/kubevirt/releases> | M20, M22 |
| OpenShift Local (`crc`) | <https://console.redhat.com/openshift/create/local> (pull secret de buradadır); kursun sabitlediği sürümlerin doğrudan adresleri `versions.yaml` → `openshift_local` | ENV-01 |

> **Not — Mimari seçimi:** İndirme sayfaları işletim sistemi (Linux, macOS, Windows) ve mimari (x86_64/amd64, aarch64/arm64) sorar. Kendi makinenizin mimarisini Linux ve macOS'ta `uname -m` ile öğrenirsiniz (`x86_64` veya `arm64`/`aarch64`). LAB-05-01'de bunu yapacak, ama indirmeyi M06'ya bırakacaksınız.

#### 5.6.9 Software catalog (OperatorHub) ve Operator katalogları

OpenShift'te Operator'ları Web Console'daki **software catalog** üzerinden bulur ve kurarsınız. Bu arayüz uzun yıllar "OperatorHub" adıyla anıldı; birçok kaynakta ve API adlarında (`operatorhub_apis`) bu ad hâlâ geçer. OpenShift 4.22 ve 5.0 belgelerinde menü yolu **Ecosystem → Software Catalog**'dur. Operator'ları kurmak cluster-admin yetkisi ister; Developer Sandbox'ta Operator kuramazsınız.

Red Hat'in varsayılan olarak tanımladığı kataloglar (`openshift-marketplace` namespace'inde, 4.22 ve 5.0 belgeleri):

| Katalog (`CatalogSource` adı) | İçerik | Destek |
|---|---|---|
| `redhat-operators` | Red Hat'in paketleyip dağıttığı Red Hat ürünleri | Red Hat |
| `certified-operators` | Bağımsız yazılım üreticilerinin (ISV) Red Hat ile birlikte paketlediği ürünler | Yazılım üreticisi (ISV) |
| `community-operators` | GitHub deposundaki topluluk Operator'ları temsilcilerinin bakımını yaptığı yazılımlar | Resmî destek **yok** |

Web Console bunları "Red Hat", "Certified", "Community" kategorileri altında gösterir; cluster'a kendiniz katalog eklerseniz bir de "Custom" kategorisi görünür. Eski belgelerde dördüncü bir katalog olarak `redhat-marketplace` geçer; 4.22 ve 5.0 belgelerinin katalog tablosunda bu satır yer almaz. 5.0'da varsayılan katalog image'ları cluster sürümüyle eşleşen `v5.0` etiketini kullanır. Ayrıntı M10'dadır.

#### 5.6.10 Topluluk alternatifleri

Abonelik olmadan öğrenmek veya denemek için:

| Topluluk projesi | Karşılık geldiği ürün | Not |
|---|---|---|
| OKD | OpenShift Container Platform | 5.3'teki uyarılar geçerli |
| Fedora CoreOS, CentOS Stream CoreOS | RHCOS | 5.2 |
| Upstream Kubernetes (`kind`, `minikube` vb.) | OpenShift'in Kubernetes çekirdeği | M04'te kullandınız (`kind`) |
| Upstream KubeVirt | OpenShift Virtualization | Kursta ENV-02 olarak planlanır (`versions.yaml` → `kubevirt_upstream`, v1.10.0) |
| CentOS Stream, Fedora | RHEL'in geliştirme hattı | 5.1 |
| AlmaLinux, Rocky Linux | RHEL ile uyumlu topluluk dağıtımları | AlmaLinux kendini "RHEL ile ikili (binary) uyumlu", Rocky Linux "RHEL ile hata-hata (bug-for-bug) uyumlu olacak şekilde tasarlanmış" olarak tanımlar. İkisi de kendi topluluk vakıflarınca yönetilir; Red Hat ürünü değildir ve Red Hat desteği yoktur. |

#### 5.6.11 Windows değerlendirme lisansları

Seviye 3'teki bazı VM lablarında Windows sanal makinesi kullanılması planlanır. Microsoft, Windows Server için bir değerlendirme sürümü sunar: Windows Server 2025 değerlendirme sayfasına göre değerlendirme sürümü **180 gün** sonra sona erer, ISO, VHD ve Azure biçimlerinde sunulur ve ilk 10 gün içinde internet üzerinden etkinleştirilmezse otomatik olarak kapanır (<https://www.microsoft.com/en-us/evalcenter/evaluate-windows-server-2025>, 2026-12-07). Bu sürümün lablarda nasıl kullanılacağı (lisans koşulları, sınıf kullanımı) henüz karara bağlanmadı; Windows içeren lablar bu karar verilene kadar `BLOCKED` durumundadır. Ayrıntı M23'tedir.

#### 5.6.12 Sınıf kullanımı notu

Developer Subscription for Individuals, Developer Sandbox ve OpenShift denemeleri **bireysel** haklardır. Developer programı koşulları bireysel aboneliklerin "kişisel sıfatla, bireysel kullanım için" olduğunu, devredilemeyeceğini ve bir kurum adına kullanılamayacağını yazar; **eğitim veya sınıf kullanımını açıkça ele almaz**. Bu yüzden bu kursta, koşullar Red Hat'ten yazılı olarak netleşene kadar:

- Her öğrenci **kendi** Red Hat hesabını, kendi Sandbox'ını ve kendi pull secret'ını kullanır.
- Eğitmen kendi hesabını, aboneliğini, deneme cluster'ını veya pull secret'ını öğrencilerle **paylaşmaz**.
- Bu hakların ücretli, eğitmen eşliğinde bir eğitimde kullanılmasının koşullara uygunluğu **doğrulanmadı**; kurumsal bir eğitimde kurumun kendi aboneliği veya Red Hat ile yapılacak bir anlaşma gerekebilir.

### 5.7 Özet tablo: "Ücretsiz mi?"

Bu tablo modülün en önemli çıktısıdır. **Durum** sütunundaki kategoriler: **Ücretsiz** (bedelsiz, süre veya koşul olabilir), **Abonelik** (ücretli abonelik gerekir), **Değerlendirme** (süreli deneme), **Topluluk** (açık kaynak, topluluk destekli, abonelik yok), **Ücretli hizmet** (bulut faturasına yansır). Bütün satırlar 2026-12-07'de doğrulanmıştır; kaynak adresleri bölüm 15'tedir.

| Ürün / araç | Durum | Koşul özeti |
|---|---|---|
| Red Hat hesabı ve Red Hat Developer programı | Ücretsiz | Üyelik ücretsiz |
| Developer Subscription for Individuals (RHEL) | Ücretsiz | Yalnızca bireyler; 16 sistem; 1 yıl, yenilenebilir; kendi kendine destek |
| RHEL (ticari) | Abonelik | Kurumsal kullanım |
| RHEL denemesi | Değerlendirme | 60 gün, kendi kendine destek, 90 gün bekleme |
| CentOS Stream, Fedora, AlmaLinux, Rocky Linux | Topluluk | Red Hat desteği yok |
| OpenShift Container Platform, OKE, Platform Plus | Abonelik | — |
| OpenShift Container Platform denemesi | Değerlendirme | 60 gün, kendi kendine destek, 90 gün bekleme; bitişteki davranış doğrulanmadı |
| OpenShift Virtualization | Abonelik (ayrı ürün değil) | Kendi yönettiğiniz OpenShift aboneliklerine, OVE'ye ve ROSA'ya dahil |
| OpenShift Virtualization Engine denemesi | Değerlendirme | 60 gün, kendi kendine destek |
| Developer Sandbox | Ücretsiz (süreli) | 30 gün; kredi kartı yok; telefon doğrulaması; paylaşımlı; cluster-admin yok |
| OpenShift Local | Ücretsiz indirme | Developer programı üyeliği + pull secret; yalnızca yerel geliştirme ve test |
| `oc`, `kubectl` istemcileri | Ücretsiz indirme | `mirror.openshift.com` girişsiz erişilebilir; Kubernetes istemcisi açık kaynak |
| `virtctl` | Ücretsiz indirme | Cluster Console'undan veya upstream KubeVirt sürümlerinden |
| UBI image'ları (`registry.access.redhat.com`) | Ücretsiz | Kimlik doğrulamasız çekilir |
| `registry.redhat.io` image'ları | Kimlik doğrulama gerekir | Red Hat girişi veya registry service account |
| OKD, Fedora CoreOS, SCOS, upstream Kubernetes, upstream KubeVirt | Topluluk | Red Hat desteği yok |
| ROSA | Ücretli hizmet | ROSA hizmet ücreti + AWS altyapı ücreti |
| ARO | Ücretli hizmet | Azure faturasına eklenir |
| OpenShift Dedicated denemesi | Değerlendirme | 60 gün, mevcut bir Google Cloud hesabında; altyapı ücreti doğrulanmadı |
| Red Hat Virtualization (RHV) | Ömrü tamamlandı | RHV 4.4 ömür sonu: 2026-08-31 |
| Windows Server 2025 değerlendirmesi (Microsoft) | Değerlendirme | 180 gün; 10 gün içinde çevrimiçi etkinleştirme |
| Kursun GCP lab VM'i (ENV-01 varyant B) | Ücretli hizmet | Google Cloud faturası; ENV-01 kılavuzu, maliyet bölümü |

---

## 6. Mimari

Aşağıdaki harita bu modüldeki bütün ürünlerin birbirine nasıl bağlandığını gösterir. Okları "buradan türetilir" veya "bunun üzerinde çalışır" diye okuyun.

```mermaid
flowchart LR
    subgraph UP["Topluluk (upstream)"]
        FED["Fedora Linux"] --> CS["CentOS Stream"]
        FCOS["Fedora CoreOS"]
        SCOS["CentOS Stream CoreOS (SCOS)"]
        K8S["Kubernetes"]
        KV["KubeVirt"]
        OKD["OKD"]
    end
    subgraph RH["Red Hat ürünleri (abonelik)"]
        RHEL["RHEL"]
        RHCOS["RHCOS"]
        OCP["OpenShift<br/>OKE · OCP · Platform Plus · OVE"]
        VIRT["OpenShift Virtualization"]
    end
    subgraph MS["Yönetilen hizmetler"]
        ROSA["ROSA (AWS)"]
        ARO["ARO (Azure)"]
        OSD["OpenShift Dedicated (Google Cloud)"]
        IBM["OpenShift on IBM Cloud"]
    end
    subgraph LEARN["Öğrenme ortamları"]
        SBX["Developer Sandbox (ENV-00)"]
        CRC["OpenShift Local (ENV-01)"]
    end
    CS --> RHEL --> RHCOS --> OCP
    CS --> SCOS --> OKD
    K8S --> OKD
    K8S --> OCP
    OKD -. "aynı kod tabanı" .- OCP
    KV --> VIRT --> OCP
    OCP --> ROSA & ARO & OSD & IBM
    OCP --> SBX & CRC
```

**Nasıl okunur:**

- **Sol kutu** topluluk projeleridir: abonelik yok, Red Hat desteği yok, en yeni özellikler önce burada görünür.
- **Orta kutu** Red Hat'in abonelikle sunduğu ürünlerdir. OpenShift'in node'larında RHCOS çalışır; OpenShift Virtualization OpenShift'in bir parçasıdır.
- **Sağ üst kutu** aynı OpenShift'in bulutta başkası tarafından işletilen biçimleridir.
- **Sağ alt kutu** bu kursta kullandığınız ücretsiz öğrenme ortamlarıdır; ikisi de OpenShift çalıştırır ama üretim için değildir.
- RHV haritada yoktur: ömrünü tamamlamıştır (5.4).

**Bir isteğin yolculuğu (LAB-05-02'de göreceğiniz):** Tarayıcınız `Route` adresine gider → OpenShift'in HAProxy tabanlı router'ı isteği karşılar → `Route`'un işaret ettiği `Service`'e iletir → `Service`, label selector ile seçtiği Pod'lardan birine yönlendirir → Pod'daki container (rastgele UID ile çalışan `agnhost`) kendi Pod adını döndürür. M04'teki Ingress kavramının OpenShift'teki karşılığı budur.

## 7. Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu

| Yapılandırma | Destek durumu | Kaynak / not |
|---|---|---|
| OpenShift node'larında RHCOS dışında bir işletim sistemi | Desteklenmez | RHCOS, bütün node türleri için desteklenen tek işletim sistemidir (OpenShift 5.0 mimari belgesi) |
| RHCOS node'una elle paket kurma, dosya değiştirme | Desteklenen yol değil | Değişiklikler Machine Config Operator ile yapılır |
| Aynı cluster'da RHCOS 9.x ve 10.2 node'larının karışık çalışması (5.0) | Desteklenmez | OpenShift 5.0 sürüm notları |
| Developer Sandbox'ın üretimde kullanılması | Amacına aykırı | "Ücretsiz, taahhütsüz deneme ortamı"; paylaşımlı, 30 gün |
| OpenShift Local'ın üretimde kullanılması | Desteklenmez | "Yalnızca yerel geliştirme, deneme ve test" |
| OpenShift Local'ın bulut VM'inde iç içe sanallaştırmayla çalışması | Desteklenmez / deneysel | OpenShift Local belgesi iç içe sanallaştırmayı desteklemez; kursun GCP yolu bilinçli bir deneysel tercihtir (ENV-01) |
| OpenShift Virtualization'ın iç içe sanallaştırma üzerinde | Desteklenmez | Seviye 3'te ayrıca ele alınır |
| OKD | Topluluk desteği | Red Hat desteği yok |
| OKD cluster'ında Red Hat pull secret'ı ile Red Hat'e özgü içerik çekme | Koşullara aykırı | OKD SCOS SSS |
| RHV 4.4 | Ömür sonu (2026-08-31) | Red Hat yaşam döngüsü API'si |
| Developer Subscription for Individuals'ın bir kurum adına kullanılması | Koşullara aykırı | Developer programı koşulları |

**Sürüm uyumu** (`versions.yaml`, 2026-12-07):

| Bileşen | Sürüm | Not |
|---|---|---|
| OpenShift 4.22 | Son z-sürümü 4.22.24; Kubernetes 1.35; RHCOS RHEL 9.8 paketleriyle | EUS sürümü; tam destek 2026-12-31'de, bakım desteği 2027-12-31'de biter |
| OpenShift 5.0 | Son z-sürümü 5.0.3; Kubernetes 1.36; RHCOS RHEL 10.2 paketleriyle | Genel kullanıma sunuluş 2026-11-03; tam destek 2027-11-30'a kadar |
| OKD | 5.0 (`5.0.0-okd-scos.9`); 5.1 geliştirme adayı | okd.io |
| OpenShift Local | 2.65.0 (OpenShift 5.0.0) ve 2.64.0 (OpenShift 4.22.14) | Kurs iki sürümü yan yana kullanır (ENV-01, H.5) |
| Upstream KubeVirt | v1.10.0 | ENV-02 için |
| RHEL | 10.3 (Developer indirme sayfasında en yeni sürüm) | Kursun lab VM'i |

LAB-05-02'deki manifest'ler (`apps/v1` `Deployment`, `v1` `Service`, `route.openshift.io/v1` `Route`, `v1` `Pod`) OpenShift 4.22 ve 5.0'da geçerlidir.

## 8. Uygulamalı Çalışma

| Lab | Başlık | Süre | Tür | Ortam | Yetki |
|---|---|---|---|---|---|
| [`LAB-05-01`](labs/LAB-05-01-redhat-portals-tour.md) | Red Hat Portallarında Yön Bulma | 25 dk | rehberli | Tarayıcı | Red Hat hesabı |
| [`LAB-05-02`](labs/LAB-05-02-sandbox-first-look-k8s-vs-openshift.md) | Kubernetes Manifest'i OpenShift'te: İlk Bakış | 25 dk | rehberli | ENV-00 (Web Console) · ENV-01 (`oc`, GCP RHEL 10.3 VM) | developer |
| [`LAB-05-03`](labs/LAB-05-03-product-selection-case-study.md) | Vaka Çalışması: Hangi Ürün, Hangi Ortam? | 15 dk | challenge (karar çalışması) | Kâğıt veya Markdown | — |

**Öğrenci başına ortam:** Kendi Red Hat hesabı; LAB-05-02 için kendi Developer Sandbox'ı **veya** kendi OpenShift Local'ı. Paylaşımlı bir cluster gerekmez. LAB-05-01 hiçbir kaynak oluşturmaz.

**Sıra:** Bölüm 5.6–5.7'den sonra LAB-05-01; bölüm 5.5'ten sonra LAB-05-02; modül sonunda LAB-05-03 ve mini proje.

## 9. Günlük Operasyon, Güvenlik, Maliyet, Performans, Yüksek Erişilebilirlik, Yedekleme

### Günlük operasyon

- Bir portalda bir şey ararken önce **hangi portalın işi olduğunu** düşünün (5.6.5'teki ipucu). Menü yolları değişir; "ne arıyorum" sorusu değişmez.
- Ders öncesinde Developer Sandbox'ınızın süresini kontrol edin. Bitmek üzereyse işinizi dışa aktarın.
- Abonelik ve deneme bitiş tarihlerinizi bir yere not edin (yalnızca tarih; hesap numarası değil).

### Güvenlik

- **Pull secret, `kubeadmin` parolası, `oc login` token'ı, Red Hat parolanız:** hiçbiri repoya, ekran görüntüsüne, sohbet kanalına veya `evidence/` dosyasına girmez (5.6.7).
- **Ekran paylaşımı:** Portallarda sağ üstteki hesap menüsü e-posta adresinizi, hesap numaranızı veya kuruluş kimliğinizi gösterebilir. Ders kaydında veya canlı yayında bu alanları görünür bırakmayın; tarayıcı penceresini yakınlaştırarak veya paylaşımı yalnızca ilgili sekmeyle sınırlayarak çalışın.
- **Kişisel hesap ile kurumsal hesap:** Kurs için kişisel hesabınızı kullanın; kurumsal hesapta yaptığınız işlemler kurumunuzun aboneliklerini etkileyebilir.
- **Root olmayan image'lar:** OpenShift'in varsayılan güvenliği root çalışan container'ı reddeder. Bu bir engel değil, bir korumadır. SCC'yi gevşetmek (ör. `anyuid` vermek) bir sorunu çözmenin varsayılan yolu değildir (M10, M33).

### Maliyet

- Bu kursun **Seviye 0 ve Seviye 1** içeriği ücretsiz yollarla tamamlanabilir: Red Hat hesabı, Developer Sandbox (ENV-00), kendi bilgisayarınızda Podman ve `kind` (ENV-02), bilgisayarınız yetiyorsa OpenShift Local (ENV-01 varyant A).
- Kursun prova ortamı olan **GCP VM'i ücretlidir** (ENV-01 varyant B): makine saatlik, RHEL PAYG lisansı saatlik, disk aylık faturalanır. Ayrıntı ve tahminler: [ENV-01 kılavuzu, maliyet bölümü](../../environments/ENV-01-openshift-local/gcp-vm-install.md#maliyet).
- **İleri modüllere dürüst bir ön bakış:** Tam bir OpenShift kurulumu (M18), çok node'lu cluster'lar, OpenShift Virtualization (M21–M26, gerçek donanım sanallaştırması gerekir) ve bulut tabanlı lablar ücretli kaynak veya güçlü bir fiziksel makine gerektirebilir. Bunlar ilgili modüllerde maliyet uyarısı ve onay adımıyla gelir; kursun varsayılan bulut bütçesi sıfırdır. ROSA ve ARO kursta yalnızca anlatılır.
- 60 günlük OpenShift denemesini **erken başlatmayın**: süre etkinleştirmeyle başlar ve aynı denemeyi 90 gün bekleyip yeniden alabilirsiniz. Gerçekten bir cluster kuracağınız modüle (M18) kadar bekleyin.

### Performans, yüksek erişilebilirlik, yedekleme

Bu modülde uygulanmaz.

## 10. Otomasyon

Bu modülde uygulanmaz. Hesap ve abonelik işlemleri bilinçli olarak elle yapılır; pull secret'ın betiklerle nasıl güvenli kullanıldığı ENV-01 kılavuzundaki `30-start-crc.sh` betiğinde görülebilir (dosya içeriğini ekrana basmadan izin ve biçim denetimi).

## 11. Sık Karşılaşılan Sorunlar ve Sorun Giderme

| Belirti | Olası neden | Teşhis | Çözüm |
|---|---|---|---|
| Hesap doğrulama e-postası gelmiyor | İstenmeyen (spam) klasörü, kurumsal e-posta filtresi, yanlış yazılmış adres | Spam klasörü; hesap sayfasında kayıtlı e-posta adresi | Birkaç dakika bekleyip yeniden gönderin; kişisel bir e-posta adresi kullanın |
| Developer Sandbox etkinleşmiyor, SMS gelmiyor | Ülke kodu yanlış, numaranın başında fazladan `0`, operatör gecikmesi | Telefon numarası biçimi | `+90` seçip numarayı başında `0` olmadan girin; sorun sürerse <https://developers.redhat.com/developer-sandbox/faq> |
| Sandbox "expired" diyor | 30 gün doldu | Sandbox sayfası | Yeni bir deneme başlatın; önceki işinizi önceden dışa aktarmadıysanız yeniden oluşturun (manifest'leriniz dosyada durduğu sürece birkaç dakikalık iştir) |
| Portalda başka bir şirketin adı, size ait olmayan abonelikler görünüyor | Hesap kurumsal bir Red Hat organizasyonuna bağlı | Hesap menüsündeki kuruluş bilgisi | Kurs için kişisel e-postayla ayrı hesap açın |
| Developer Subscription görünmüyor | Developer programına katılım tamamlanmadı veya hesap kurumsal | Abonelik listesi | developers.redhat.com'da giriş yapıp RHEL indirme sayfasından katılımı tamamlayın; kurumsal hesapta bireysel abonelik alınamayabilir |
| Pull secret sayfası açılmıyor veya "erişim yok" | Giriş yapılmadı, oturum süresi doldu, kurumsal hesapta yetki kısıtı | Sağ üstte oturum açık mı? | Çıkış yapıp yeniden girin; kişisel hesabı deneyin |
| `crc start` pull secret'ı reddediyor | Dosya eksik kopyalandı, JSON bozuk | ENV-01 F.2'deki `python3` denetimi | Dosyayı yeniden indirip yapıştırın; içeriği ekrana basmayın |
| `registry.redhat.io` image'ı çekilemiyor (`unauthorized`) | Bu registry kimlik doğrulama ister | `podman login registry.redhat.io` yapıldı mı? | Kimlik doğrulamasız iş için `registry.access.redhat.com` üzerindeki UBI image'larını kullanın |
| Sandbox'ta `Forbidden` | Cluster genelinde yetki isteyen bir işlem (node, namespace, Operator kurma) | İşlemin kapsamı | Beklenen davranış: Sandbox'ta yalnızca kendi projenizde çalışırsınız |

## 12. Gerçek Hayat Senaryosu

**Durum:** Orta ölçekli bir şirketin altyapı ekibi, container platformu seçmek için sizden görüş istiyor. Toplantıda üç soru masada:

1. "OKD ücretsiz; OpenShift'e neden para verelim?"
2. "Kendi veri merkezimizde mi kuralım, yoksa ROSA gibi yönetilen bir hizmet mi alalım?"
3. "VMware lisans yenilememiz yaklaşıyor; sanal makineleri de aynı platforma taşıyabilir miyiz?"

**Bu modülle nasıl yaklaşırsınız:**

1. **OKD mi, OpenShift mi?** İkisi aynı kod tabanına dayanır ama OKD topluluk destekli bir dağıtımdır: destek hattı yok, düğümlerde SCOS çalışır, sürüm takvimi topluluğa bağlıdır ve Red Hat'e özgü Operator içeriğini Red Hat pull secret'ı ile kullanmak koşullara aykırıdır. Karar etkenleri: üretimde destek ve yaşam döngüsü (EUS) ihtiyacı, sertifikalı yazılım (Ecosystem Catalog) ihtiyacı, ekibin kendi başına sorun çözme kapasitesi, denetim ve uyumluluk gereksinimleri. Laboratuvar, eğitim ve topluluğa katkı için OKD; destekli üretim için OpenShift.
2. **Kendi veri merkezi mi, yönetilen hizmet mi?** Kendi yönettiğiniz OpenShift'te kurulum, güncelleme, yedekleme ve izleme sizin ekibinizdedir; veri ve donanım kontrolü tamamen sizdedir. ROSA veya ARO'da cluster'ı Red Hat ve bulut sağlayıcısı işletir; siz hizmet ücreti ve altyapı ücreti ödersiniz, ama 7/24 bir platform ekibine ihtiyacınız azalır. Karar etkenleri: verinin nerede durması gerektiği, ekibin büyüklüğü, mevcut bulut taahhütleri, ağ gecikmesi ve bağlantı gereksinimleri.
3. **Sanal makineler:** OpenShift Virtualization ayrı bir ürün değildir; OpenShift aboneliklerine dahildir ve VM'leri container'larla aynı platformda çalıştırır. Yalnızca VM çalıştırılacaksa OpenShift Virtualization Engine paketi vardır. RHV kullanan bir kurum için ise konu "seçim" değil "zorunluluktur": RHV 4.4'ün ömrü 2026-08-31'de bitti.

**Kök nokta (tek cümle):** Doğru ürünü seçmek "hangisi en iyi" sorusuyla değil, destek, işletim sorumluluğu, veri konumu ve maliyet sorularının bu kurum için cevabıyla yapılır.

LAB-05-03'te bu düşünme biçimini üç kısa senaryoda uygulayacaksınız.

## 13. Mini Proje

### "Kişisel ürün haritam"

Kendi sözcüklerinizle, tek sayfalık bir ürün haritası hazırlayın. Teslim biçimi: bir Markdown dosyası (`~/m05/urun-haritam.md` veya kişisel notlar reponuzda) ya da elle çizilmiş bir şemanın fotoğrafı.

**İçermesi gerekenler:**

1. Ürün aileleri: işletim sistemleri, OpenShift paketleri, yönetilen hizmetler, sanallaştırma, öğrenme ortamları.
2. Her Red Hat ürünü için upstream karşılığı (5.1'deki tablo; kendi cümlelerinizle).
3. Bu kursta **sizin** kullanacağınız ücretsiz kaynaklar ve neden onları seçtiğiniz (ör. "8 GB RAM'li dizüstü bilgisayar → Sandbox + GCP VM").
4. Tamamladığınız hesap ve abonelik adımları (yalnızca "tamamlandı / tamamlanmadı" ve tarih).
5. Kendinize üç not: en çok karıştırdığınız iki ürün ve aralarındaki fark.

**Değerlendirme ölçütleri:** doğruluk (ürün–tanım ve upstream–ürün çiftleri doğru), eksiksizlik (beş madde var), **sır içermeme** (e-posta, hesap numarası, telefon, pull secret, token, parola yok). Sır içeren bir harita, içeriği ne kadar iyi olursa olsun geçmez. Ayrıntılı ölçütler eğitmendedir.

## 14. Değerlendirme

- **Quiz:** [`quiz.md`](quiz.md) — 45 soru, yaklaşık 60 dakika: çoktan seçmeli, gerekçeli doğru/yanlış, kısa cevap, ürün ve ortam seçimi senaryoları, `oc` çıktısı okuma (rastgele UID, SCC), komut yazma, sorun giderme ve altı mülakat sorusu. Yalnızca bu notta doğrulanmış bilgiler sorulur. Cevap anahtarı eğitmen klasöründedir.
- **Hızlı not sayfası:** [`cheatsheet.md`](cheatsheet.md) — "hangisi ne" haritası, "ücretsiz mi?" tablosu, portallar ve registry'ler, pull secret kuralları, Kubernetes ve OpenShift farkı, LAB-05-02'deki ilk `oc` komutları.
- **Challenge lab:** [`LAB-05-03`](labs/LAB-05-03-product-selection-case-study.md).
- **Mülakat soruları:** "Kubernetes ücretsizken bir kurum neden OpenShift'e para öder?"; "OKD ile OpenShift arasındaki fark nedir?"; "ROSA ile kendi kurduğunuz OpenShift arasında kim neyden sorumludur?"; "OpenShift'te container'lar neden root olarak çalışmaz?"; "Pull secret sızarsa ne yaparsınız?"

## 15. Kaynaklar

Doğrulama tarihi: **2026-12-07**. docs.redhat.com otomatik erişimde HTTP 403 döndürdüğü için OpenShift belge içerikleri, aynı belgelerin kaynak deposu olan `openshift/openshift-docs` reposunun `enterprise-4.22` ve `enterprise-5.0` dallarından doğrulandı. Ayrıntılı liste: `docs/references.md`, M05 bölümü.

**Ürün ailesi ve yaşam döngüsü**

- OpenShift ürün paketleri ve yönetilen hizmetler: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/welcome/openshift-editions.adoc> (4.22 dalında aynı içerik)
- OKE ile OCP karşılaştırması (OpenShift Virtualization: OKE ve OCP sütunlarında Included; OpenShift Local: OCP'de Included, OKE'de Not Included): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/oke-similarities-and-differences.adoc>
- Red Hat ürün yaşam döngüsü API'si (RHV 4.4 tarihleri, ürün adları): <https://access.redhat.com/product-life-cycles/api/v1/products?name=Red%20Hat%20Virtualization>; RHV yaşam döngüsü sayfası: <https://access.redhat.com/support/policy/updates/rhev>
- ROSA: <https://docs.aws.amazon.com/rosa/latest/userguide/what-is-rosa.html>; "classic architecture" ürün adı: <https://access.redhat.com/product-life-cycles/api/v1/products?name=Red%20Hat%20OpenShift%20Service%20on%20AWS>
- ARO: <https://learn.microsoft.com/en-us/azure/openshift/intro-openshift>
- OKD: <https://okd.io/>, <https://github.com/okd-project/okd> (README), <https://okd.io/docs/project/scos-migration-faq>
- OpenShift Virtualization SSS (KubeVirt tabanı, paketlere dahil olması, OVE): <https://www.redhat.com/en/resources/openshift-virtualization-faq>
- OVE ile abone olunan host'larda sınırsız VM, container uygulaması çalıştırılamaması: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/virt-what-you-can-do-with-virt.adoc>
- Kubernetes sürüm desteği: <https://kubernetes.io/releases/>

**İşletim sistemleri**

- RHCOS mimarisi (tek desteklenen node işletim sistemi, `rpm-ostree`, MCO): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/architecture/architecture-rhcos.adoc>, <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/rhcos-key-features.adoc>
- RHCOS taban sürümleri: 5.0 sürüm notları (`modules/rn-ocp-release-notes-new-features.adoc`, "RHCOS uses RHEL 10.2"), 4.22 sürüm notları (aynı dosya, `enterprise-4.22` dalı, "RHEL 9.8")
- CentOS Stream: <https://www.centos.org/centos-stream/>
- Fedora CoreOS: <https://fedoraproject.org/coreos/>
- AlmaLinux: <https://almalinux.org/>; Rocky Linux: <https://rockylinux.org/>

**Hesap, abonelik ve denemeler**

- Developer Subscription for Individuals SSS: <https://developers.redhat.com/articles/faqs-no-cost-red-hat-enterprise-linux>
- Developer Subscription for Teams özeti: <https://www.redhat.com/en/resources/developer-subscription-for-teams-overview>
- Developer programı koşulları: <https://developers.redhat.com/terms-and-conditions/>
- Developer Subscription yenileme: <https://developers.redhat.com/articles/renew-your-red-hat-developer-program-subscription>
- RHEL indirme (RHEL 10.3 ISO'ları, ücretsiz üyelik, 1 yıllık abonelik): <https://developers.redhat.com/products/rhel/download>
- OpenShift indirme sayfası (OpenShift Local kullanım amacı, 60 günlük deneme tanımı): <https://developers.redhat.com/products/openshift/download>
- Red Hat denemeleri: <https://www.redhat.com/en/products/trials>
- Developer Sandbox: <https://developers.redhat.com/developer-sandbox>, <https://developers.redhat.com/developer-sandbox/faq>
- Sandbox namespace şablonu (`<kullanıcı>-dev`): <https://github.com/codeready-toolchain/host-operator/tree/master/deploy/templates/nstemplatetiers/base1ns>

**Portallar, registry ve pull secret**

- Hybrid Cloud Console ve OpenShift Cluster Manager adları ve adresleri: `openshift-docs` → `_attributes/common-attributes.adoc` (`hybrid-console`, `cluster-manager-url`, `cluster-manager-url-pull`)
- Red Hat Ecosystem Catalog: <https://catalog.redhat.com/>
- Registry kimlik doğrulaması ve registry service account: <https://access.redhat.com/articles/RegistryAuthentication>
- Pull secret içeriği (dört registry): `openshift-docs` → `modules/installation-adding-registry-pull-secret.adoc`
- Cluster pull secret'ı (`openshift-config/pull-secret`): `openshift-docs` → `modules/images-update-global-pull-secret.adoc`
- Pull secret yenileme isteği (başlık ve sorun bölümü): <https://access.redhat.com/solutions/6992996>

**İndirmeler, araçlar ve kataloglar**

- `oc` kurulumu (Command Line Tools, Downloads sayfası, mirror): `openshift-docs` → `modules/cli-installing-cli-*.adoc`; `kubectl`'in `oc` arşivinde gelmesi: `modules/oc-usage-kubectl.adoc`
- Kurulum programı indirme: `openshift-docs` → `modules/installation-obtaining-installer.adoc`
- `virtctl` indirme: `openshift-docs` → `modules/virt-installing-virtctl-binary.adoc`
- Operator katalogları ve software catalog: `openshift-docs` → `modules/olm-rh-catalogs.adoc`, `modules/olm-software-catalog-overview.adoc`, `modules/olm-installing-from-software-catalog-using-web-console.adoc`
- Web Console görünümlerinin birleşmesi: `openshift-docs` → `snippets/snip-unified-perspective-web-console.adoc`
- SCC (`restricted-v2`, `restricted-v3`, `MustRunAsRange`, `openshift.io/sa.scc.uid-range`): `openshift-docs` → `modules/security-context-constraints-about.adoc`, `modules/security-context-constraints-example.adoc`
- Varsayılan SCC manifest'leri (`restricted-v3`'ün 4.20'den beri `system:authenticated` grubuna bağlı olması): <https://github.com/openshift/cluster-kube-apiserver-operator/tree/release-4.22/bindata/bootkube/scc-manifests>
- SCC seçimi ve `hostUsers` doğrulaması: <https://github.com/openshift/apiserver-library-go/blob/master/pkg/securitycontextconstraints/sccmatching/provider.go>
- Route oluşturma: `openshift-docs` → `modules/nw-creating-a-route.adoc`; HAProxy tabanlı Ingress Controller: `modules/nw-ne-openshift-ingress.adoc`; yerleşik OAuth sunucusu: `modules/understanding-idp.adoc`
- Windows Server 2025 değerlendirme: <https://www.microsoft.com/en-us/evalcenter/evaluate-windows-server-2025>

## 16. Kabul Kriterleri ve Doğrulama Durumu

- [ ] LAB-05-02, ENV-01'de (GCP RHEL 10.3 VM, OpenShift Local) sahibi tarafından çalıştırıldı; gerçek çıktılar temizlenerek `evidence/LAB-05-02/` altına kaydedildi
- [ ] LAB-05-02, ENV-00'da (Developer Sandbox) denendi; Console menü adları güncellendi
- [ ] LAB-05-01'deki bütün sayfalar gerçek bir hesapla bulundu; "nerede ne var" tablosundaki adresler kontrol edildi
- [ ] "Doğrulanmadı" maddeleri (değerlendirme bitişindeki davranış, pull secret yenileme adımları, OpenShift Dedicated denemesinin silinmesi, Sandbox verisinin silinme zamanı, sınıf kullanımı, `restricted-v2` beklentisi) yeniden kontrol edildi
- [ ] Ders öncesi haftada bütün adres ve koşullar yeniden doğrulandı (son doğrulama tarihi: 2026-12-07)
- [ ] Eğitmen notları, slayt taslağı, quiz ve hızlı not sayfası üretildi
- [ ] Teknik inceleme ve dil incelemesi yapıldı
- **Durum:** `DOCUMENTED`
