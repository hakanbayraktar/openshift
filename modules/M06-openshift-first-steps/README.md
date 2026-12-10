# M06 — OpenShift ile İlk Adımlar: Web Console, `oc` ve Projeler

Bu ders notu, OpenShift'e iki kapıdan girmeyi öğretir: tarayıcıdaki web konsolu (Web Console) ve komut satırındaki `oc` istemcisi. M04'te `kubectl` ile öğrendiğiniz kavramları (Pod, Deployment, Service, Namespace) bu kez OpenShift'te bulacak, giriş yapacak, projeler arasında dolaşacak, kaynakları inceleyecek ve katalogdan ilk uygulamanızı dağıtacaksınız. Modülün sonunda, bir ortamda neyi yapıp neyi yapamayacağınızı kanıtla söyleyebileceksiniz.

> **Seviye:** Seviye 1 — Başlangıç · **Süre:** ~5 saat (teori 120 dk + lab 180 dk; ENV-01 kullananlar için +20 dk LAB-06-07) · **Durum:** DOCUMENTED
> **Uyumlu ortamlar:** ENV-00 Developer Sandbox · ENV-01 OpenShift Local (kursun prova ortamı: GCP'deki RHEL 10.3 VM; kendi bilgisayarınızda yerel kurulum ikincil yoldur) · **Gerekli yetki:** developer (yalnızca kendi projeniz). `kubeadmin` (cluster-admin) yalnızca ENV-01'deki, açıkça işaretlenmiş gözlem adımlarında kullanılır.
> **Ön koşul modüller:** M04 (Kubernetes temelleri, `kubectl`), M05 (ürün haritası, Red Hat hesabı, Sandbox'a ilk bakış)

> **Not — Web Console menüleri değişti:** OpenShift 4.19'dan beri Web Console'daki "Administrator" ve "Developer" görünümleri **tek görünümde birleşmiştir** ve "Developer" görünümü varsayılan olarak **kapalıdır**. Bu düzen kursun hedeflediği 4.22 ve 5.0 sürümlerinde aynıdır. Bu ders notundaki menü yolları, OpenShift belgelerinin kaynak deposundan ve Web Console'un kaynak kodundan (her iki sürümün dalı) **2026-12-08** tarihinde doğrulanmıştır; gerçek bir cluster'da henüz çalıştırılmamıştır. Ayrıntı bölüm 5.1 ve 15'te.

## İçindekiler

1. [Genel Bakış](#1-genel-bakış)
2. [Öğrenme Hedefleri](#2-öğrenme-hedefleri)
3. [Ön Koşullar ve Ortamınız](#3-ön-koşullar-ve-ortamınız)
4. [Terimler](#4-terimler)
5. [Konu Anlatımı](#5-konu-anlatımı)
   - 5.1 Web Console · 5.2 `oc` kurulumu · 5.3 `oc login`, token ve bağlam · 5.4 Project ve Namespace · 5.5 `oc` ile `kubectl` · 5.6 Kaynakları inceleme · 5.7 Katalogdan ilk uygulama · 5.8 Developer Sandbox'ın yetki ve kota sınırları
6. [Mimari](#6-mimari)
7. [Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu](#7-desteklenen--desteklenmeyen-yapılandırmalar-ve-sürüm-uyumu)
8. [Uygulamalı Çalışma](#8-uygulamalı-çalışma)
9. [Günlük Operasyon, Güvenlik, Performans, Yüksek Erişilebilirlik, Yedekleme](#9-günlük-operasyon-güvenlik-performans-yüksek-erişilebilirlik-yedekleme)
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

M04'te Kubernetes'i kendi bilgisayarınızda (veya kursun GCP VM'inde) `kind` ile kurduğunuz küçük bir cluster üzerinde `kubectl` ile kullandınız. O cluster'da her şeyin sahibi sizdiniz: cluster-admin'diniz, istediğiniz namespace'i açıyordunuz, kimse size "bunu yapamazsınız" demiyordu. M05'te ise Developer Sandbox'ta veya OpenShift Local'da aynı manifest'lerin OpenShift'te de çalıştığını ve OpenShift'in üstüne neler eklediğini gördünüz.

Bu modülde OpenShift'i **günlük kullanıcı** gibi kullanmaya başlıyorsunuz. Bir kurumda OpenShift'e ilk kez erişim aldığınızda yapacağınız işler tam olarak bunlardır:

1. **Web Console'u açmak** ve bir uygulamanın durumunu, loglarını, olaylarını (event) bulmak.
2. **`oc` istemcisini kurmak** ve cluster'a güvenli şekilde giriş yapmak.
3. **Size verilen projeyi bulmak**, projeler arasında geçiş yapmak, izniniz varsa yeni proje açmak.
4. **Kaynakları incelemek:** ne çalışıyor, hangi image ile, sağlıklı mı, ne zaman ne oldu?
5. **Katalogdan bir uygulama dağıtmak** ve arkada oluşan nesneleri tanımak.
6. **Sınırlarınızı bilmek:** bu ortamda neyi yapabilir, neyi yapamazsınız ve "Forbidden" hatası ne söylüyor?

M04'teki bilginizin neredeyse tamamı burada da geçerlidir. `oc`, `kubectl`'in yapabildiği her şeyi yapar; üstüne OpenShift'e özgü komutlar ekler. Bu modülde yeni olan şey çoğunlukla **kimlik ve yetkidir**: OpenShift'te bir kullanıcı olarak giriş yaparsınız ve yalnızca size izin verilen şeyleri görürsünüz.

> **Not — Kapsam sınırı:** Bu modül OpenShift Local'ı **kurmaz**; kurulum ENV-01 kılavuzundadır ([`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md)). Uygulamayı image'dan ve Git'ten dağıtma, `Route` ayrıntıları, build ve rollout M07'de; yapılandırma, kalıcı veri ve sorun giderme M08'de; kullanıcı, grup ve rol yönetimi M10'da; kimlik doğrulama ayrıntıları (OAuth, kimlik sağlayıcılar) M31'de anlatılır. Burada bunlara yalnızca "tanışma" düzeyinde değinilir.

## 2. Öğrenme Hedefleri

Bu modülün sonunda katılımcı:

- **H1** — Web Console'un birleşik görünümünde (ve açıksa Developer görünümünde) **gezinebilir**; bir iş yükünün durumunu, loglarını, event'lerini ve YAML'ını Console'dan **bulabilir**.
- **H2** — `oc` CLI'ı kendi işletim sistemine **kurabilir**, token ile veya kullanıcı adı ve parolayla cluster'a **giriş yapabilir** ve token'ı bir sır olarak **koruyabilir**.
- **H3** — Project ile Namespace ilişkisini **açıklayabilir**; projeler arasında **geçiş yapabilir** ve (izin varsa) proje **oluşturabilir**; bir projedeki `admin`, `edit` ve `view` rollerini **ayırt edebilir**.
- **H4** — `oc` ile `kubectl` ilişkisini **açıklayabilir**; `get`, `describe`, `logs`, `rsh`, `exec`, `explain` ile kaynakları **inceleyebilir**.
- **H5** — Katalogdan bir uygulamayı **dağıtabilir** ve oluşan kaynakları (Deployment, Service, Route, ImageStream, BuildConfig) **listeleyebilir**.
- **H6** — Developer Sandbox'ın yetki ve kota kısıtlarını `oc auth can-i` ve kota çıktılarıyla **belirleyebilir**; bir "Forbidden" hatasını **yorumlayabilir** ve bir labın hangi ortamda yapılabileceğini **seçebilir**.

### Hedef izlenebilirlik tablosu

| Hedef | Ders notu | Lab | Quiz | Mini proje |
|---|---|---|---|---|
| H1 | 5.1, 6 | LAB-06-01 | "Console'da nerede bulunur?" | — |
| H2 | 5.2, 5.3, 9 | LAB-06-02, LAB-06-07 | Giriş komutu tamamlama; token güvenliği | Rapor içinde sır olmaması |
| H3 | 5.4 | LAB-06-03 | Project/Namespace doğru-yanlış; etkin proje senaryosu | Kim erişebiliyor? |
| H4 | 5.5, 5.6 | LAB-06-04 | `oc` mi `kubectl` mi; `logs --previous`; `rsh`/`exec` | Bütün bulgular |
| H5 | 5.7 | LAB-06-05 | Katalog dağıtımında oluşan kaynaklar | Dışarıya açık mı? |
| H6 | 5.8, 11 | LAB-06-06 | "Forbidden" çıktısı yorumlama; hangi lab Sandbox'ta yapılamaz | Kota kullanımı |

## 3. Ön Koşullar ve Ortamınız

- **Bilgi:** M04'teki kavramlar: Pod, Deployment, ReplicaSet, Service, Namespace, label ve selector, kubeconfig ve context, `kubectl get/describe/logs/exec/apply/explain`. M05'teki `Project`, `Route`, rastgele UID ve SCC kavramları. M04'ü atladıysanız M04 bölüm 5.4 (`kubectl` ile çalışma) ve 5.7 (Namespace) bölümlerini okuyun.
- **Hesap:** Ücretsiz Red Hat hesabı (M00, LAB-00-04) ve etkin bir Developer Sandbox (ENV-00 için). Sandbox 30 gün sürer; süresi dolduysa yeniden başvurmanız gerekebilir (M05 bölüm 5.6.4).
- **Araç:** Güncel bir tarayıcı; bir terminal (macOS'ta Terminal, Linux'ta herhangi bir terminal, Windows'ta PowerShell). `oc` bu modülde kurulur (LAB-06-02).
- **ENV-01 için:** OpenShift Local'ın ENV-01 kılavuzundaki Faz F'ye kadar kurulmuş olması ve kılavuzdaki günlük açılış düzeni (Faz H.1). Bu modül kurulumu anlatmaz.

> **Uyarı — Maliyet:** Red Hat hesabı, Developer Sandbox ve OpenShift Local ücretsizdir. Kursun GCP VM'i **ücretlidir** (makine, RHEL lisansı, disk). ENV-01 kullanıyorsanız her çalışma oturumunun sonunda `crc stop` çalıştırın ve VM'i durdurun (ENV-01 kılavuzu, Faz H.2). Bu ders notu fiyat vermez.

### 3.1 Ortamınız: ENV-00 mı, ENV-01 mi?

| | ENV-00 — Developer Sandbox | ENV-01 — OpenShift Local (GCP VM) |
|---|---|---|
| Nerede çalışır | Red Hat'in paylaşımlı cluster'ında, tarayıcıdan erişilir | Kursun GCP'deki RHEL 10.3 VM'inde, tek node'lu OpenShift |
| Kullanıcınız | Red Hat hesabınız (tek kullanıcı) | `developer` (normal kullanıcı) ve `kubeadmin` (cluster-admin) |
| Size verilen | Tek bir proje: `<kullanıcı-adınız>-dev` | Hiç proje yok; `developer` kendi projelerini açar |
| Yeni proje açma | Hayır (beklenen; LAB-06-03'te doğrulanır) | Evet |
| Cluster genelini görme | Hayır | `kubeadmin` ile evet |
| Süre | 30 gün; kesintisiz 12 saat çalışan Pod'lar durdurulur | Siz silene kadar; her oturumda `crc start` |
| Maliyet | Ücretsiz | VM çalıştığı sürece ücretli |
| Web Console | Doğrudan tarayıcıda | Mac'ten SOCKS tüneliyle (ENV-01 kılavuzu, G.5) |
| `oc` | Kendi bilgisayarınıza kurarsınız | VM'de hazır (`eval $(crc oc-env)`); isteğe bağlı olarak Mac'e de kurulur (G.3) |
| OpenShift sürümü | Doğrulanmadı (Console'da **?** → **About** ile bakın) | 5.0.0 (OpenShift Local 2.65.0) veya 4.22.14 (2.64.0) |

**Hangisini seçmeliyim?**

- **Sadece tarayıcınız ve zayıf bir bilgisayarınız varsa:** ENV-00. Bu modüldeki lablar ENV-00 ile tamamlanabilir; ENV-00'da yapılamayan adımlar her labda açıkça yazılıdır ve hiçbiri zorunlu değildir.
- **Kursun GCP VM'ine erişiminiz varsa (eğitmen, kendi kendine çalışanlar ve bütçesi olan öğrenciler):** İkisini birlikte kullanın. Sandbox gerçek bir kurumdaki kısıtlı kullanıcı deneyimini, OpenShift Local ise yönetici bakışını ve proje oluşturmayı gösterir.
- **Kendi bilgisayarınızda OpenShift Local çalıştırabiliyorsanız:** ENV-01 yolu aynen geçerlidir; Console'u doğrudan tarayıcınızda açarsınız, SOCKS tüneline gerek kalmaz.

> **Not — ENV-01 adımlarının provası:** Bu modüldeki ENV-01 adımları kursun GCP RHEL 10.3 VM'inde prova edilecektir. Prova tamamlanana kadar ENV-01 çıktıları **örnektir**; gerçek çıktılar temizlenerek `evidence/` altına konduğunda lab durumları güncellenecektir.

**Bu modüldeki labların ortam farkları (özet):**

| Lab | ENV-00 | ENV-01 |
|---|---|---|
| LAB-06-07 OpenShift Local'a ilk bağlantı | Atlanır | Diğer lablardan **önce** yapılır |
| LAB-06-01 Web Console turu | Tam | Tam (Console SOCKS tüneliyle); Developer görünümünü açma gözlemi `kubeadmin` ile |
| LAB-06-02 `oc` kurulumu ve giriş | Kendi bilgisayarınıza kurulum, token ile giriş | VM'de hazır `oc`, `-u developer` ile giriş; Mac'e kurulum isteğe bağlı |
| LAB-06-03 Project ve Namespace | Proje oluşturma reddedilir; mevcut projede gözlem | Tam: proje oluşturma, geçiş, silme |
| LAB-06-04 `oc` ile inceleme | Tam | Tam |
| LAB-06-05 Katalogdan ilk uygulama | Tam (katalog içeriği doğrulanmalı) | Tam; Route adresine Mac tarayıcısından tünelle erişilir |
| LAB-06-06 Challenge: sınırlar | Birincil ortam | `developer` ile karşılaştırma |

### 3.2 Sürümler

| Bileşen | Sürüm (`versions.yaml`, 2026-12-07) | Not |
|---|---|---|
| OpenShift 5.0 | 5.0.3 (son z-sürümü); Kubernetes 1.36 | ENV-01: OpenShift Local 2.65.0 → OpenShift 5.0.0 |
| OpenShift 4.22 | 4.22.24 (son z-sürümü); Kubernetes 1.35 | ENV-01: OpenShift Local 2.64.0 → OpenShift 4.22.14 |
| Developer Sandbox | OpenShift sürümü **doğrulanmadı** | İlk girişte Console'da bakıp `field-notes.md`'ye yazın |
| `oc` | Cluster sürümüyle aynı sürüm önerilir | Console'daki **Command line tools** sayfası her zaman cluster'a uygun sürümü verir |
| `kubectl` (M04) | v1.37.3 | OpenShift 5.0 (Kubernetes 1.36) için bir alt sürüm farkı içinde; 4.22 (Kubernetes 1.35) için dışında. OpenShift'te `oc` arşivindeki `kubectl`'i kullanın |

## 4. Terimler

Bu tablodaki yeni terimler `docs/glossary.md` sözlüğünde de yer alır.

| Terim | Açıklama |
|---|---|
| web konsolu (Web Console) | OpenShift'in tarayıcı arayüzü. `openshift-console` projesinde Pod olarak çalışır ve Console Operator tarafından yönetilir. |
| görünüm, perspektif (perspective) | Web Console'un menü düzeni. 4.19'dan beri yönetici ve geliştirici görünümleri birleşmiştir; "Developer" görünümü varsayılan olarak kapalıdır ve yalnızca bir cluster-admin açabilir. |
| Topology görünümü (Topology view) | Bir projedeki uygulamaları, bileşenleri ve aralarındaki bağlantıları grafik olarak gösteren Console sayfası. 4.22 ve 5.0'da **Workloads → Topology** altında. |
| hızlı oluşturma menüsü (Quick create) | Console'un üst çubuğundaki **+** simgesi: **Import YAML**, **Import from Git**, **Container images**. |
| software catalog (yazılım kataloğu) | Console'da örnekleri (sample), builder image'ları, Helm chart'larını, şablonları ve Operator destekli hizmetleri bulduğunuz katalog. 4.22 ve 5.0'da **Ecosystem → Software Catalog**. Eski adı "Developer Catalog". |
| örnek uygulama (sample) | Katalogda hazır bir Git deposu ve builder image ile gelen, tek tıkla dağıtılabilen örnek. |
| erişim token'ı (access token) | Giriş yaptıktan sonra OpenShift'in size verdiği, her API isteğinde kimliğinizi kanıtlayan gizli metin. OpenShift'in kendi OAuth token'ları `sha256~` ile başlar. Bir paroladır. |
| OAuth sunucusu (OAuth server) | OpenShift'in yerleşik kimlik doğrulama bileşeni; giriş bilgilerinizi bir kimlik sağlayıcıya sorar ve size token verir (ayrıntı M31). |
| kubeconfig, bağlam (context) | M04'ten: hangi cluster'a, hangi kimlikle, hangi namespace'te bağlanacağınızı tutan dosya ve içindeki üçlü. `oc login` bu dosyaya yazar. |
| `Project` | OpenShift'te ek annotation'lar ve erişim kurallarıyla gelen namespace. Normal kullanıcıların kaynaklara erişimi projeler üzerinden yönetilir. |
| proje talebi (`ProjectRequest`) | Normal bir kullanıcının yeni proje açmak için API'ye gönderdiği istek. `oc new-project` bu isteği gönderir. |
| `self-provisioner` | Kullanıcının kendi projesini açmasına izin veren cluster rolü. Varsayılan olarak bütün kimliği doğrulanmış kullanıcılara verilidir; yönetici kaldırabilir. |
| görünen ad (display name) | Projenin Console'da görünen, değiştirilebilir adı (`openshift.io/display-name`). Asıl ad (`name`) değişmez. |
| rol, rol bağlaması (`Role`, `RoleBinding`) | Rol bir izin listesidir ("Deployment okuyabilir, oluşturabilir"); rol bağlaması bu rolü bir kullanıcıya, gruba veya servis hesabına bir proje içinde verir. Ayrıntı M10. |
| `admin`, `edit`, `view` | OpenShift'in varsayılan proje rolleri: `admin` projeyi yönetir (kota hariç her şeyi değiştirir, rol bağlamalarını yönetir); `edit` çoğu nesneyi değiştirir ama rolleri ve bağlamaları göremez/değiştiremez; `view` yalnızca okur. |
| kaynak kotası (`ResourceQuota`) | Bir projede toplam CPU, bellek, depolama veya nesne sayısına konan üst sınır. |
| `LimitRange` | Bir projede container başına varsayılan istek/limit ve en küçük/en büyük değerleri belirleyen nesne. Manifest'e `resources` yazmazsanız değerleri buradan alırsınız. |
| `ClusterResourceQuota` | Birden fazla projeyi kapsayan, cluster düzeyinde tanımlanan kota (OpenShift'e özgü). Proje içinden `AppliedClusterResourceQuota` olarak okunur. |
| boşta bekletme (idling) | Çalışmayan uygulamaların kaynak harcamaması için durdurulması. Sandbox'ta kesintisiz 12 saat çalışan Pod'lar durdurulur. |
| `ImageStream` | OpenShift'in image'lara takma ad ve izleme katmanı ekleyen nesnesi (ayrıntı M07). |
| `BuildConfig` | Kaynak koddan image üreten build tarifinin OpenShift nesnesi (ayrıntı M07). |
| `oc auth can-i` | "Bu işlemi yapabilir miyim?" sorusunu API sunucusuna sorup `yes`/`no` yanıtı alan komut. |
| `Forbidden` (HTTP 403) | Kimliğiniz doğrulandı ama bu işlem için yetkiniz yok. "Unauthorized" (401) ise kimliğinizin doğrulanamadığı anlamına gelir. |
| web terminali (web terminal) | Console'un içinde, `oc` kurulu bir terminal açan isteğe bağlı özellik. Web Terminal Operator kurulu olmasını gerektirir; Pod sayfasındaki **Terminal** sekmesinden farklıdır. |

## 5. Konu Anlatımı

### 5.1 Web Console

#### 5.1.1 Giriş

**Ne:** Web Console, OpenShift'in tarayıcıdan kullanılan grafik arayüzüdür. Cluster'ın kendisinde, `openshift-console` projesinde Pod olarak çalışır ve `console-operator` tarafından yönetilir.

**Nereden açılır:**

- **ENV-00:** <https://developers.redhat.com/developer-sandbox> → OpenShift kartında **Launch**.
- **ENV-01 (GCP VM):** Mac'te SOCKS tüneli açıkken, tüneli kullanan tarayıcıda `https://console-openshift-console.apps-crc.testing` (ENV-01 kılavuzu, G.5). Kendinden imzalı sertifika uyarısını lab ortamında kabul edersiniz. Kullanıcı `developer`, parola `developer`.
- **Herhangi bir cluster'da, `oc` ile girişliyseniz:** `oc whoami --show-console` Console adresini yazar.

**Nasıl çalışır:** Console'da yaptığınız her şey arka planda bir Kubernetes/OpenShift API çağrısıdır. Bir Deployment'ın kopya sayısını Console'daki oklarla artırmak, `oc scale` çalıştırmakla veya YAML'da `spec.replicas` alanını değiştirmekle **aynı nesneyi** değiştirir. Console size ek bir yetki vermez: `oc` ile yapamadığınızı Console ile de yapamazsınız. Bu modülün eğitmen demosu tam olarak bunu gösterir.

#### 5.1.2 Görünümler: 4.19'dan beri birleşik

Eski OpenShift belgelerinde, kitaplarda ve videolarda Console'un iki ayrı "perspektifi" anlatılır: **Administrator** (yönetici) ve **Developer** (geliştirici). Sol üstteki bir menüyle aralarında geçilirdi; Developer görünümünde **+Add**, **Topology**, **Observe**, **Search** gibi sayfalar vardı.

OpenShift 4.19 ile bu düzen değişti. 4.22 ve 5.0 belgelerinde aynen şöyle yazar (çeviri):

> "OpenShift Container Platform 4.19'dan başlayarak web konsolundaki perspektifler birleşmiştir. Developer perspektifi artık varsayılan olarak etkin değildir. Bütün kullanıcılar Web Console'un bütün özellikleriyle etkileşebilir; ancak cluster'ın sahibi değilseniz bazı özellikler için cluster sahibinden izin istemeniz gerekebilir."

Bunun pratikteki anlamı:

- Varsayılan olarak tek bir menü vardır (eskiden "Administrator" denen düzen). Geliştiricinin ihtiyaç duyduğu **Topology** ve katalog da bu menünün içine taşınmıştır.
- Menüde ne göreceğiniz **yetkinize** bağlıdır. Örneğin **Compute** bölümü (node'lar, makineler) yalnızca node listeleyebilen kullanıcılara görünür; Sandbox'ta görmezsiniz.
- **Developer görünümü hâlâ vardır** ama bir cluster-admin'in açması gerekir. Açıldığında görünüm seçicide "Developer" seçeneği belirir.
- OpenShift 5.0 sürüm notlarına göre 5.0'da Console'un görsel teması (PatternFly "Project Felt") değişti, ama **yerleşim ve menüler aynı kaldı**. Ekranda aynı anda en fazla üç bildirim görünür, gerisi bildirim çekmecesine gider.

> **Not — Sandbox'ta durum farklı olabilir:** Developer Sandbox'ı Red Hat yönetir; yöneticisi Developer görünümünü açmış olabilir. Sandbox'ta sol üstte bir görünüm seçici ("Developer" seçeneği) görüyorsanız iki görünümü de kullanabilirsiniz. Bu modülde her adım önce birleşik görünümdeki yolu, sonra (varsa) Developer görünümündeki yolu verir. Sandbox'taki gerçek durum **doğrulanmalı**.

**Birleşik görünümün ana menüsü (4.22 ve 5.0):**

| Bölüm | Bu modülde kullanacağınız sayfalar | Kim görür |
|---|---|---|
| **Home** | **Overview** (cluster panosu), **Projects**, **Search**, **API Explorer**, **Events** | Herkes; **Overview** panosundaki grafikler izleme (monitoring) bileşenlerine bağlıdır. OpenShift Local'da izleme varsayılan olarak kapalıdır; kapalıysa grafikler boş kalabilir. Kursun ENV-01 VM'inde izleme açıktır (`enable-cluster-monitoring: true`, 2026-12-10 provası) |
| **Ecosystem** | **Software Catalog** (örnekler, builder image'lar, Helm chart'ları), **Installed Operators** | Herkes (Operator kurmak ayrıca yetki ister, M10) |
| **Workloads** | **Topology**, **Pods**, **Deployments**, StatefulSets, Secrets, ConfigMaps, Jobs… | Herkes |
| **Networking** | **Services**, **Routes**, Ingresses, NetworkPolicies | Herkes |
| **Storage** | PersistentVolumeClaims… | Herkes (StorageClass gibi cluster nesneleri yetkiye bağlı) |
| **Builds** | BuildConfigs, Builds, ImageStreams | Herkes |
| **Observe** | Metrikler, uyarılar, panolar | İzleme etkinse |
| **Compute** | Nodes, Machines… | Yalnızca node listeleyebilenler (cluster-admin) |
| **User Management** | Users, Groups, Roles, RoleBindings | Yetkiye göre |
| **Administration** | Cluster Settings, ResourceQuotas, LimitRanges… | Yetkiye göre |

**Developer görünümü açıksa** sol menüde şunlar bulunur: **+Add**, **Topology**, **Observe**, **Search**, **Project** (proje panosu ve **Project Access** sekmesi), **Builds** ve diğerleri.

**Developer görünümünü açmak (yalnızca cluster-admin, yalnızca ENV-01'de `kubeadmin` ile):** **Administration → Cluster Settings → Configuration** sekmesi → arama kutusuna `console` yazın → `operator.openshift.io` grubundaki **Console** → **Actions → Customize** → **General** sekmesi → **Perspectives** bölümünde Developer'ı **Enabled** yapın. Aynı işin komut karşılığı:

```bash
oc patch console.operator.openshift.io/cluster --type=merge -p '{"spec":{"customization":{"perspectives":[{"id":"dev","visibility":{"state":"Enabled"}}]}}}'
```

**Açıklama:** `oc patch` mevcut bir nesnenin yalnızca belirtilen alanını değiştirir. `console.operator.openshift.io/cluster`, Console Operator'ın cluster genelindeki tek yapılandırma nesnesidir. `--type=merge` verilen JSON'u nesneyle birleştirir. `perspectives` listesinde `id: dev` Developer görünümünü, `visibility.state: Enabled` görünür olmasını ifade eder. Değişiklik Console Pod'u yeniden başladıktan sonra görünür. Bu bir **cluster ayarıdır**: bütün kullanıcıları etkiler ve `developer` kullanıcısıyla çalışmaz (`Forbidden`). LAB-06-01'deki isteğe bağlı adım bunu ENV-01'de gösterir ve sonunda geri alır.

#### 5.1.3 Üst çubuk (masthead)

Console'un en üstündeki çubukta, menüden bağımsız üç önemli düğme vardır:

| Düğme | İçindekiler | Ne işe yarar |
|---|---|---|
| **+** (Quick create) | **Import YAML**, **Import from Git**, **Container images** | YAML yapıştırarak nesne oluşturma; Git deposundan veya hazır bir image'dan uygulama oluşturma |
| **?** (Yardım) | (varsa) **Guided tour**, **Quick starts**, **Documentation**, **Command line tools**, **Share feedback**, **About** | `oc` indirme sayfası (**Command line tools**) buradadır |
| Kullanıcı adınız | **Copy login command**, **User preferences**, **Log out** | `oc login` için token alma (5.3), tercihler (dil, tema, varsayılan proje) |

> **İpucu:** **User preferences** sayfasında Console'un dilini, temasını ve açılışta hangi projeyle başlayacağını seçebilirsiniz. 5.0'da her sayfada yüksek kontrast kipi de vardır.

#### 5.1.4 Project seçici

Sayfaların çoğunun üstünde bir **Project** açılır listesi bulunur. Bu liste o anda **hangi projenin** nesnelerini gördüğünüzü belirler. "Uygulamam kayboldu" şikâyetlerinin büyük çoğunluğu yanlış projenin seçili olmasından kaynaklanır. Sandbox'ta listede yalnızca kendi `<kullanıcı-adınız>-dev` projeniz (ve size açık başka projeler varsa onlar) görünür; **All Projects** seçeneği, görmeye yetkiniz olan bütün projeleri birlikte listeler.

> **Uyarı:** Console'daki Project seçici ile terminaldeki `oc project` **birbirinden bağımsızdır**. Console'da `lab06-a` seçiliyken terminaliniz hâlâ `lab06-b` projesinde olabilir. İkisini ayrı ayrı kontrol edin.

#### 5.1.5 Topology görünümü

**Workloads → Topology** (Developer görünümünde doğrudan **Topology**), seçili projedeki uygulamaları daireler halinde çizer. Bir Deployment, ortasında Pod sayısı ve durum rengi olan bir dairedir. Daireye tıkladığınızda sağda bir panel açılır: **Details**, **Resources** (Pod'lar, build'ler, Service'ler, Route'lar) ve **Observe** gibi sekmeler. Dairenin köşelerindeki küçük simgeler Route adresini açar, build durumunu gösterir veya kaynak koda götürür. Proje boşsa Topology, uygulama oluşturmak için bağlantılar gösterir.

Topology'nin iki kipi vardır: **Graph view** (grafik) ve **List view** (liste). **Find by name** kutusu bileşen arar; **Display options** ile Pod sayısını, etiketleri veya uygulama gruplarını gösterip gizleyebilirsiniz.

#### 5.1.6 Kaynak sayfalarının ortak düzeni

Pod, Deployment, Service gibi her nesnenin sayfası benzer sekmelerden oluşur. Bir kez öğrendiğinizde hepsinde aynı yerden bakarsınız:

| Sekme | Ne gösterir | `oc` karşılığı |
|---|---|---|
| **Details** | Ad, etiketler, annotation'lar, sahibi (owner), durum, kopya sayısı | `oc describe` (üst kısmı), `oc get -o wide` |
| **YAML** | Nesnenin tam hali; düzenleyip **Save** ile kaydedebilirsiniz | `oc get -o yaml`, `oc edit` |
| **Pods** (Deployment'ta) | Bu Deployment'ın Pod'ları | `oc get pods -l ...` |
| **Logs** (Pod'da) | Container çıktısı; birden çok container varsa seçici | `oc logs` |
| **Events** | Bu nesneyle ilgili son olaylar | `oc describe` (alt kısmı), `oc get events` |
| **Terminal** (Pod'da) | Container'ın içinde bir kabuk | `oc rsh`, `oc exec -it` |
| **Environment** | Ortam değişkenleri | `oc set env --list` (M08) |
| **Metrics** | CPU, bellek grafikleri | İzleme etkinse |

> **Not:** Pod'un **Terminal** sekmesi, container'ın içinde komut çalıştırır (`pods/exec` yetkisi yeter). Üst çubuktaki web terminali ise kendi Pod'unda `oc` kurulu bir terminal açan ayrı bir özelliktir ve Web Terminal Operator'ın kurulu olmasını gerektirir. Sandbox'ta kurulu olup olmadığı **doğrulanmalı**; OpenShift Local'da varsayılan olarak kurulu değildir.

#### 5.1.7 Arama, API Explorer ve Events

- **Home → Search:** Bir veya birden çok kaynak türünü seçip etikete veya ada göre süzersiniz. "Bu projede `app=web` etiketli her şey" sorusunun Console karşılığıdır.
- **Home → API Explorer:** Cluster'daki bütün API türlerini, gruplarını ve alanlarını gösterir; `oc api-resources` ve `oc explain`'in grafik karşılığıdır. Bir türün **Access review** sekmesi kimin o türle ne yapabileceğini gösterir (yetkiye bağlı).
- **Home → Events:** Seçili projedeki olayların canlı akışı; `oc get events -w` karşılığı.

#### 5.1.8 Console'dan nesne oluşturma

- **+ → Import YAML:** Bir veya birden çok manifest'i (`---` ile ayrılmış) yapıştırıp **Create**. Manifest'te `namespace` yoksa seçili projeye oluşturulur.
- **+ → Container images:** Bir registry'deki hazır image'dan Deployment, Service ve isteğe bağlı Route oluşturur.
- **+ → Import from Git:** Bir Git deposundan build ile uygulama oluşturur (M07).
- **Ecosystem → Software Catalog:** Örnekler, builder image'lar, Helm chart'ları, şablonlar (5.7).

### 5.2 `oc` kurulumu

**Ne:** `oc` (OpenShift CLI), OpenShift'in komut satırı istemcisidir. Tek bir çalıştırılabilir dosyadır; kurulum, bu dosyayı `PATH` üzerindeki bir dizine koymaktan ibarettir. İndirdiğiniz arşivde `oc`'un yanında aynı sürüme uygun bir `kubectl` de gelir.

**Nereden indirilir (üç resmî yol):**

| Yol | Ne zaman | Not |
|---|---|---|
| Console → **?** → **Command line tools** | **Önerilen.** Bağlandığınız cluster'ın sürümüne uygun `oc`'u verir | Linux, macOS (x86_64 ve ARM 64) ve Windows için bağlantılar. Sandbox'ta da bu yolu kullanın |
| Red Hat Customer Portal indirmeleri (<https://access.redhat.com/downloads/content/290>) veya Hybrid Cloud Console (<https://console.redhat.com/openshift/downloads>) | Cluster'a henüz erişiminiz yoksa | Red Hat hesabıyla giriş ister. Sürüm ve mimari seçilir |
| Resmî istemci aynası (`https://mirror.openshift.com/pub/openshift-v4/clients/ocp/<sürüm>/`) | Betikle, belirli bir sürümü indirmek için | ENV-01 kılavuzu G.3 bu yolu kullanır |

**Hangi paket?** İşletim sisteminize ve işlemci mimarinize göre seçin:

| Sistem | Mimari nasıl öğrenilir | Paket |
|---|---|---|
| macOS, Apple silicon (M1–M4) | `uname -m` → `arm64` | macOS ARM 64 (`openshift-client-mac-arm64.tar.gz`) |
| macOS, Intel | `uname -m` → `x86_64` | macOS x86_64 (`openshift-client-mac.tar.gz`) |
| Linux, x86_64 | `uname -m` → `x86_64` | Linux x86_64 (`openshift-client-linux.tar.gz`) |
| Windows | Ayarlar → Sistem → Hakkında | Windows (`openshift-client-windows.zip`) |

> **Not:** Arşiv adları aynada ve Console'da farklı görünebilir; Linux'ta RHEL 8 ve RHEL 9 için ayrı paketler de bulunabilir. Adları LAB-06-02 sırasında gördüğünüz gerçek sayfaya göre seçin ve `field-notes.md`'ye yazın (doğrulanmalı).

**Kurulumun dört adımı (bütün sistemlerde aynı fikir):**

1. Arşivi indirin.
2. Açın (`tar -xzf` veya ZIP).
3. `oc` (Windows'ta `oc.exe`) dosyasını `PATH` üzerindeki bir dizine taşıyın (`echo $PATH`; Windows'ta `$env:Path`).
4. Yeni bir terminalde `oc version --client` ile deneyin.

Ayrıntılı, işletim sistemine göre komutlar LAB-06-02'dedir.

**Sürüm uyumu:** Resmî belgeye göre en iyisi, `oc` sürümünün cluster sürümüyle **aynı** olmasıdır. Eski bir `oc` yeni cluster'ın özelliklerini kullanamayabilir; yeni bir `oc` eski cluster'ın desteklemediği seçenekler sunabilir. `oc version` iki sürümü yan yana gösterir:

```bash
oc version
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `developer` ile girişten sonra):**

```text
Client Version: 5.0.0
Kustomize Version: v5.8.1
Kubernetes Version: v1.36.5
```

**Açıklama:** `Client Version` sizin `oc`'unuz, `Kubernetes Version` OpenShift'in içindeki Kubernetes sürümüdür. `Server Version` satırı OpenShift sürümünü gösterir ama cluster sürüm nesnesini (`ClusterVersion`) okuma yetkisi ister: `kubeadmin` gibi yöneticiler görür, `developer` gibi normal kullanıcılar görmez (yukarıdaki gerçek çıktıda yok). Normal kullanıcı olarak OpenShift sürümünü Console'daki **?** → **About**'tan okuyun. Giriş yapmadıysanız yalnızca istemci satırları ve bir bağlantı hatası görürsünüz; yalnızca istemciyi görmek için `oc version --client`.

**Kabuk tamamlama (isteğe bağlı):** `Tab` tuşuyla komut ve kaynak adlarını tamamlar. bash için (`bash-completion` paketi kurulu olmalı):

```bash
oc completion bash > ~/.oc_completion.bash
echo 'source ~/.oc_completion.bash' >> ~/.bashrc
source ~/.bashrc
```

zsh (macOS varsayılanı) için:

```bash
oc completion zsh > ~/.oc_completion.zsh
echo 'autoload -Uz compinit && compinit' >> ~/.zshrc
echo 'source ~/.oc_completion.zsh' >> ~/.zshrc
source ~/.zshrc
```

**Açıklama:** `oc completion SHELL` tamamlama betiğini üretir; `>` onu bir dosyaya yazar. `~/.bashrc` (veya `~/.zshrc`) her yeni terminal açıldığında okunur; `source` satırı betiği yükler. zsh'de `compinit` tamamlama sistemini başlatır; `.zshrc`'nizde zaten varsa ikinci kez eklemeyin. Resmî belge bash için dosyayı `/etc/bash_completion.d/` altına kopyalamayı da gösterir (`sudo` ister).

### 5.3 `oc login`, token ve bağlam

#### 5.3.1 Üç giriş yolu

| Yol | Komut | Ne zaman |
|---|---|---|
| Kullanıcı adı ve parola | `oc login -u developer https://api.crc.testing:6443` | Cluster parola tabanlı bir kimlik sağlayıcı kullanıyorsa (OpenShift Local'daki `developer` ve `kubeadmin`) |
| Token | `oc login --token=<TOKEN> --server=<API_ADRESİ>` | Kurumsal tek oturum açma (SSO) kullanan cluster'lar; **Developer Sandbox** |
| Tarayıcıyla | `oc login <API_ADRESİ> --web` | Token'ı komut satırına hiç yazmadan; tarayıcı açılır, girişten sonra token terminale kendiliğinden gelir |

**Token yolu adım adım (Sandbox):**

1. Console'da sağ üstte kullanıcı adınıza tıklayın → **Copy login command**.
2. Yeni bir sekme açılır; gerekirse yeniden giriş yapın ve **Display Token**'a tıklayın.
3. Sayfada iki şey görürsünüz: token'ın kendisi ve hazır bir `oc login --token=sha256~... --server=https://api....:6443` komutu.

**Token bir sırdır.** Bu token'ı bilen herkes, token geçerli olduğu sürece sizin yerinize her şeyi yapabilir. Varsayılan OpenShift yapılandırmasında token'lar **24 saat** geçerlidir (cluster yöneticisi değiştirebilir; OpenShift Local'ın yapılandırması bu süreyi 365 gün olarak ayarlar). Sandbox'taki süre **doğrulanmalı**.

> **Uyarı — Token güvenliği:**
>
> - Token'ı ekran paylaşımında, ekran görüntüsünde, sohbet penceresinde, e-postada veya bir dosyada **göstermeyin**. Sınıfta projeksiyondayken **Display Token** sayfasını açmayın.
> - `oc login --token=...` komutunu doğrudan yapıştırırsanız token **kabuk geçmişine** (`~/.bash_history`, `~/.zsh_history`, PowerShell'in PSReadLine geçmiş dosyası) yazılır. Aşağıdaki "geçmişe yazmadan giriş" yolunu kullanın veya `--web` ile girin.
> - Token sızdıysa `oc logout` çalıştırın: bu komut token'ı **sunucudan da siler**. Console'dan **Log out** da oturumu kapatır.
> - Token'lar `~/.kube/config` dosyasına yazılır. Bu dosyayı paylaşmayın, bir Git deposuna koymayın.

**Geçmişe yazmadan token ile giriş (bash ve zsh):**

```bash
read -rs OC_TOKEN
oc login --token="$OC_TOKEN" --server=https://api.SANDBOX_CLUSTER_ADRESI:6443
unset OC_TOKEN
```

**Açıklama:** `read -rs OC_TOKEN` klavyeden bir satır okur ve `OC_TOKEN` değişkenine koyar; `-s` yazdığınızı ekranda göstermez, `-r` ters eğik çizgileri olduğu gibi bırakır. Komutu çalıştırdıktan sonra token'ı yapıştırıp `Enter`'a basın. İkinci satırda kabuk geçmişine yalnızca `$OC_TOKEN` metni yazılır, token'ın kendisi yazılmaz. `--server` değerini **Display Token** sayfasındaki komuttan kopyalayın (`SANDBOX_CLUSTER_ADRESI` yer tutucudur). `unset` değişkeni bellekten siler.

**`--web` ile giriş:** `oc login https://api....:6443 --web` tarayıcınızı açar; giriş yaptıktan sonra tarayıcıda "access token received successfully; please return to your terminal" yazar ve token terminale gelir. Resmî belge bir uyarı ekler: bu yöntem bilgisayarınızda **HTTP (HTTPS değil)** dinleyen geçici bir yerel sunucu açar; çok kullanıcılı paylaşımlı makinelerde dikkatli kullanın. `--web` 4.22 ve 5.0 `oc` sürümlerinde vardır; Sandbox'ta ve OpenShift Local'da çalıştığı **doğrulanmalı**. GCP VM'de (tarayıcısı olmayan bir sunucuda) bu yol uygun değildir.

#### 5.3.2 Girişten sonra: kim, nerede, hangi projede?

Girişten sonra ilk iş **nerede olduğunuzu** doğrulamaktır. Bu dört komutu alışkanlık haline getirin:

```bash
oc whoami
oc whoami --show-server
oc whoami --show-context
oc project
```

**Açıklama:**

- `oc whoami`: Hangi kullanıcıyla girdiğinizi yazar.
- `oc whoami --show-server`: Hangi API sunucusuna (hangi cluster'a) bağlı olduğunuzu yazar. M04'teki `kind` cluster'ı mı, Sandbox mı, OpenShift Local mı? Cevap buradadır.
- `oc whoami --show-context` (kısaca `-c`): kubeconfig'teki etkin bağlamın adını yazar (`kubectl config current-context` ile aynı bilgi).
- `oc project`: Etkin projeyi yazar. Komutlarınızda `-n` vermezseniz işlem bu projede yapılır.

İki yararlı ek:

- `oc whoami --show-console`: Console adresini yazar (bilgiyi `openshift-config-managed` projesindeki `console-public` ConfigMap'inden okur).
- `oc whoami -t` (`--show-token`): Kullandığınız token'ı ekrana yazar. **Sınıfta, ekran paylaşırken çalıştırmayın.**

**Örnek çıktı (ENV-01, `developer` ile, bir projede):**

```text
developer
https://api.crc.testing:6443
lab06-a/api-crc-testing:6443/developer
Using project "lab06-a" on server "https://api.crc.testing:6443".
```

#### 5.3.3 kubeconfig'e ne yazılır?

`oc login`, M04'te tanıdığınız `~/.kube/config` dosyasına (veya `KUBECONFIG` değişkeninin gösterdiği dosyaya) üç kayıt ekler: bir **cluster** (API adresi, sertifika bilgisi), bir **kullanıcı** (token) ve bunları bağlayan bir **context**. `oc`'un ürettiği context adları `proje/sunucu-adı:port/kullanıcı` biçimindedir; örneğin `lab06-a/api-crc-testing:6443/developer`; proje seçilmemişse ilk kısım boş kalır (`/api-crc-testing:6443/developer`). `oc new-project` ve `oc project AD` mevcut context'i değiştirmez, o proje için yeni bir context ekleyip ona geçer. Bu yüzden `oc config use-context crc-developer` ile geri döndüğünüzde etkin proje yine boştur (OpenShift Local 5.0.0 provasında gözlendi).

Aynı dosyada M04'ün `kind-m04` context'i de durabilir. `oc` ile `kubectl` **aynı dosyayı** okur: ikisi ayrı cluster'lara bağlı değildir, etkin context hangisiyse ikisi de oraya gider.

```bash
oc config get-contexts
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `oc login` ve bir `oc new-project` sonrası):**

```text
CURRENT   NAME                                           CLUSTER                AUTHINFO                         NAMESPACE
*         /api-crc-testing:6443/developer                api-crc-testing:6443   developer/api-crc-testing:6443   
          crc-admin                                      api-crc-testing:6443   kubeadmin/api-crc-testing:6443   default
          crc-developer                                  api-crc-testing:6443   developer/api-crc-testing:6443   
          lab06-console/api-crc-testing:6443/developer   api-crc-testing:6443   developer/api-crc-testing:6443   lab06-console
```

**Açıklama:** `*` etkin context'i gösterir. `crc-admin` ve `crc-developer`, OpenShift Local'ın `crc start` sırasında eklediği bağlamlardır. Dikkat: `developer` bağlamlarının hepsi aynı kullanıcı kaydını (`AUTHINFO`) paylaşır. M04'ü aynı makinede yaptıysanız listede `kind-m04` de görünür. Bir context'e geçmek için `oc config use-context AD`.

> **Uyarı — En sık hata:** M04'ün `kind-m04` context'inde kalıp OpenShift komutu çalıştırmak. Belirti: `oc get routes` için `error: the server doesn't have a resource type "routes"` veya `oc new-project` için bir API hatası. Çözüm her zaman aynı: `oc whoami --show-server` ile nerede olduğunuza bakın.

#### 5.3.4 Kendinden imzalı sertifika uyarısı (ENV-01)

kubeconfig'inizde OpenShift Local'ın sertifika bilgisi yoksa (ör. Mac'ten veya boş bir kubeconfig ile ilk giriş) şu soruyu görürsünüz:

```text
The server uses a certificate signed by an unknown authority.
You can bypass the certificate check, but any data you send to the server could be intercepted by others.
Use insecure connections? (y/n):
```

OpenShift Local kendi imzaladığı bir sertifika kullanır; lab ortamında `y` ile devam edebilirsiniz. `y` dedikten sonra `WARNING: Using insecure TLS client config. Setting this option is not supported!` satırı çıkar. VM'de `crc start`'ın yazdığı kubeconfig bu bilgiyi içerdiği için orada soru gelmez ve `oc login -u developer` çoğu zaman parola bile sormadan `using existing credentials` ile girer (LAB-06-07 Adım 3). **Gerçek bir cluster'da** bu soruya `y` demeden önce sertifikayı doğrulayın (yöneticinizden CA dosyasını isteyip `--certificate-authority=DOSYA` ile verin). Sandbox gibi genel olarak güvenilen sertifika kullanan cluster'larda bu soru çıkmaz; çıkıyorsa araya giren bir kurumsal vekil sunucu (proxy) olabilir (bölüm 11).

#### 5.3.5 Çıkış

```bash
oc logout
```

**Açıklama:** Token'ı sunucudan siler ve kubeconfig'ten kaldırır. Cluster, context kayıtları dosyada kalır; yeniden `oc login` ile girersiniz.

> **Not:** OpenShift Local'da `crc-developer` bağlamı ile `oc login`'in eklediği bağlamlar aynı kullanıcı kaydını (`developer/api-crc-testing:6443`) paylaşır. `oc logout` bu kayıttaki token'ı sildiği için hepsi birden oturumsuz kalır (provada `system:anonymous` hatası görüldü); `crc-admin` ayrı kayıttır, etkilenmez. Yeniden girmek için `oc login -u developer https://api.crc.testing:6443` yeterlidir (bu kez parola sorulur).

### 5.4 Project ve Namespace

#### 5.4.1 Project nedir?

Resmî tanım kısadır: **Project, ek annotation'ları olan bir Kubernetes namespace'idir** ve normal kullanıcıların kaynaklara erişiminin yönetildiği temel birimdir. Her namespace bir projedir; `oc get project` ile `oc get namespace` aynı nesnelerin iki görünümüdür. Farklar şunlardır:

| | Namespace (Kubernetes) | Project (OpenShift) |
|---|---|---|
| API | `v1` `Namespace` (cluster kapsamlı) | `project.openshift.io/v1` `Project` (namespace'in bir görünümü) |
| Kim listeleyebilir | `oc get namespaces` cluster genelinde listeleme yetkisi ister; normal kullanıcı için `Forbidden` (beklenen) | `oc get projects` herkes çalıştırabilir; yalnızca **erişiminiz olan** projeleri döndürür |
| Kim oluşturabilir | `oc create namespace` cluster kapsamlı yetki ister; normal kullanıcı yapamaz | `oc new-project`, `self-provisioner` rolü olan herkes (varsayılan: kimliği doğrulanmış bütün kullanıcılar) |
| Oluşturan kişi | Ek yetki almaz | Projenin **`admin`**'i olur |
| Ek bilgiler | — | `openshift.io/display-name`, `openshift.io/description`, `openshift.io/requester` annotation'ları |
| Ad kuralı | En fazla 63 karakter, küçük harf, rakam, `-` | Aynı; ayrıca `openshift-` ve `kube-` ile başlayan adlar `oc new-project` ile açılamaz |

Bir proje kendi içinde şunları kapsar: nesneler (Pod, Service…), politikalar (kim ne yapabilir), kısıtlar (kotalar) ve servis hesapları.

#### 5.4.2 Proje komutları

```bash
oc projects
oc project
oc project PROJE_ADI
oc new-project lab06-a --display-name="LAB-06 Proje A" --description="M06 lab projesi"
oc get project lab06-a -o yaml
oc delete project lab06-a
```

**Açıklama:**

- `oc projects`: Erişebildiğiniz bütün projeleri listeler ve etkin olanı işaretler.
- `oc project`: Etkin projeyi yazar. `oc project -q` yalnızca adı yazar (betiklerde kullanışlı).
- `oc project PROJE_ADI`: Etkin projeyi değiştirir; bundan sonraki komutlar `-n` verilmezse orada çalışır. M04'teki `kubectl config set-context --current --namespace=...` komutunun kısa yoludur.
- `oc new-project AD`: Proje talebi (`ProjectRequest`) gönderir. API sunucusu projeyi cluster'ın **proje şablonuna** göre oluşturur, sizi o projenin `admin`'i yapar ve `oc` sizi otomatik olarak yeni projeye geçirir ("Now using project ..."). `--display-name` ve `--description` isteğe bağlıdır.
- `oc get project AD -o yaml`: Projenin annotation'larını (`openshift.io/requester` kim açtı, `openshift.io/sa.scc.uid-range` M05'teki UID aralığı) gösterir.
- `oc delete project AD`: Projeyi ve **içindeki her şeyi** siler. Proje önce `Terminating` durumuna geçer; içerik temizlenene kadar projeye yeni bir şey eklenemez.

> **Uyarı (yıkıcı işlem):** `oc delete project` geri alınamaz. Silmeden önce `oc whoami --show-server` ve `oc project` ile hangi cluster'da ve projede olduğunuzu kontrol edin. Sandbox'ta size verilen projeyi silmeye çalışmayın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `oc new-project`):**

```text
Now using project "lab06-a" on server "https://api.crc.testing:6443".

You can add applications to this project with the 'new-app' command. For example, try:

    oc new-app rails-postgresql-example

to build a new example application in Ruby. Or use kubectl to deploy a simple Kubernetes application:

    kubectl create deployment hello-node --image=registry.k8s.io/e2e-test-images/agnhost:2.43 -- /agnhost serve-hostname
```

İlk satırdan sonraki öneri metni sürüme göre değişir.

#### 5.4.3 Proje oluşturma kimde? `ProjectRequest` ve `self-provisioner`

Normal bir kullanıcı `Namespace` oluşturamaz, ama `ProjectRequest` oluşturabilir. Bunun nedeni, `self-provisioner` cluster rolünün varsayılan olarak bütün kimliği doğrulanmış kullanıcılara bir cluster rol bağlamasıyla (`self-provisioners`) verilmiş olmasıdır. Yönetici bu bağlamayı kaldırarak kullanıcıların kendi projelerini açmasını engelleyebilir, proje şablonunu değiştirerek her yeni projeye otomatik kota ve ağ politikası ekleyebilir (M10).

Bu yüzden iki ortamda farklı sonuç görürsünüz:

- **ENV-01 (`developer`):** `oc new-project` çalışır.
- **ENV-00 (Sandbox):** Size tek proje verilir ve yeni proje açmanız beklenmez. LAB-06-03'te bunu `oc auth can-i create projectrequests` ile kanıtlarsınız (gerçek sonuç **doğrulanmalı**).

> **Uyarı — Varsayılan proje tuzağı:** `default`, `kube-system`, `kube-public`, `openshift` ve `openshift-` ile başlayan projeler cluster bileşenleri içindir; bunlarda iş yükü çalıştırmayın. Resmî belgeye göre bu "yüksek ayrıcalıklı" projelerde SCC, Pod güvenlik denetimi ve kota gibi denetimler çalışmaz. ENV-01'de `kubeadmin` bağlamı varsayılan olarak `default` projesindedir (`crc-admin` satırındaki `NAMESPACE` sütunu); `kubeadmin` ile bir şey oluşturursanız yanlışlıkla oraya oluşturabilirsiniz. Önce `oc project` ile bakın.

#### 5.4.4 Projede kim ne yapabilir? (rollere giriş)

Bir projeye erişim, **rol bağlamalarıyla** (`RoleBinding`) verilir. OpenShift'in hazır rollerinden üçü günlük hayatta en çok karşınıza çıkanlardır:

| Rol | Ne yapabilir | Ne yapamaz |
|---|---|---|
| `admin` | Projedeki her nesneyi görür ve değiştirir; rolleri ve rol bağlamalarını yönetir (projeyi başkalarıyla paylaşır) | Kotayı değiştiremez |
| `edit` | Çoğu nesneyi oluşturur, değiştirir, siler (Deployment, Service, Route, ConfigMap, Secret…) | Rolleri ve rol bağlamalarını göremez, değiştiremez |
| `view` | Çoğu nesneyi görür | Hiçbir şeyi değiştiremez; rolleri ve bağlamaları göremez |

Ayrıca `cluster-admin` (her projede her şey), `self-provisioner` (proje açma), `basic-user` ve `cluster-reader` gibi roller vardır; ayrıntı M10'dadır.

Bir projedeki rol bağlamalarına bakmak için:

```bash
oc get rolebindings
oc describe rolebinding.rbac admin
```

**Açıklama:** `oc get rolebindings` etkin projedeki bağlamaları listeler (`ROLE` sütunu hangi rolün verildiğini gösterir). `oc describe rolebinding.rbac AD` bir bağlamanın hangi rolü kime verdiğini açar. Bu komutları çalıştırabilmek için rol bağlamalarını **görme** yetkiniz olmalıdır: ENV-01'de kendi açtığınız projede `admin` olduğunuz için görebilirsiniz. Sandbox şablonu kullanıcıya `edit` rolüne ek olarak kendi projesinde rol ve rol bağlamalarını yönetebilen `rbac-edit` adlı bir rol verir; bu yüzden Sandbox'ta da görebilmeniz beklenir (doğrulanmalı).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `developer`'ın açtığı projede):**

```text
NAME                    ROLE                               AGE
admin                   ClusterRole/admin                  6s
system:deployers        ClusterRole/system:deployer        6s
system:image-builders   ClusterRole/system:image-builder   6s
system:image-pullers    ClusterRole/system:image-puller    6s
```

**Yorum:** `admin` bağlaması, projeyi açan `developer` kullanıcısına `admin` rolünü verir. `system:` ile başlayan bağlamalar, projedeki servis hesaplarının (`deployer`, `builder`) ve image çekme izinlerinin otomatik bağlamalarıdır (M07, M10). Liste sürüme göre değişebilir.

Console'da aynı bilgi, proje sayfasındaki **RoleBindings** sekmesindedir (birleşik görünümde **Home → Projects → proje → RoleBindings**; Developer görünümünde **Project → Project Access**).

### 5.5 `oc` ile `kubectl`

`oc`, `kubectl`'in bir **üst kümesidir**: `kubectl`'in bütün komutları `oc`'ta aynı adla ve aynı bayraklarla çalışır. `oc` buna OpenShift kaynakları (`Route`, `BuildConfig`, `ImageStream`, `DeploymentConfig`) için tam destek, yerleşik `login` ve proje komutları ve uygulama oluşturmayı kolaylaştıran komutlar ekler. `kubectl` ise OpenShift'te, Kubernetes'ten gelen kullanıcıların mevcut alışkanlıklarını ve betiklerini korumaları için sunulur; `oc` arşivinde gelir.

**M04'te öğrendiğiniz komutların karşılıkları:**

| M04'te (`kubectl`) | M06'da (`oc`) | Fark |
|---|---|---|
| `kubectl get/describe/logs/exec/apply/delete/explain` | `oc get/describe/logs/exec/apply/delete/explain` | Aynı |
| `kubectl api-resources` | `oc api-resources` | Aynı; OpenShift'te `*.openshift.io` grupları da listelenir |
| `kubectl auth can-i` | `oc auth can-i` | Aynı |
| `kubectl config get-contexts`, `use-context` | `oc config get-contexts`, `use-context` | Aynı (aynı kubeconfig dosyası) |
| `kubectl config current-context` | `oc whoami --show-context` | `oc`'a özgü kısayol |
| `kubectl config set-context --current --namespace=X` | `oc project X` | `oc`'a özgü kısayol |
| `kubectl create namespace X` | `oc new-project X` | **Farklı işlem:** `ProjectRequest`; normal kullanıcı namespace oluşturamaz ama proje talep edebilir |
| `kubectl exec -it POD -- sh` | `oc rsh POD` | `oc`'a özgü kısayol |
| (kind kubeconfig'i kendisi yazar) | `oc login`, `oc logout`, `oc whoami` | `oc`'a özgü |
| `kubectl create deployment` | `oc new-app`, `oc create deployment` | `oc new-app` image'dan veya Git'ten Deployment, Service (ve gerekirse build) üretir (M07) |
| `Ingress` manifest'i | `oc expose service X` → `Route` | M07 |
| `kubectl debug` | `oc debug` | `oc debug` bir Pod'un kopyasında veya node'da hata ayıklama kabuğu açar (node için cluster-admin) |
| — | `oc start-build`, `oc adm ...` | Build başlatma (M07); `oc adm` yönetici komutları (M09–M10, çoğu cluster-admin ister) |

**Hangi durumda hangisi?**

- OpenShift cluster'ında **`oc` kullanın.** OpenShift'e özgü kaynaklar ve giriş için gereklidir; `kubectl` ile yapabildiğiniz her şeyi de yapar.
- Yalnızca standart Kubernetes nesneleriyle çalışan, hem Kubernetes hem OpenShift'te koşacak bir betik yazıyorsanız `kubectl` uygundur. OpenShift'te bu durumda bile, `oc` arşivinden gelen ve cluster sürümüne uygun `kubectl`'i kullanın.
- M04'teki `kubectl` (v1.37.3) OpenShift 4.22'nin Kubernetes sürümüyle (1.35) iki alt sürüm farklıdır; bu, Kubernetes'in desteklediği farkın dışındadır.

> **İpucu:** M04'te yazdığınız manifest'ler OpenShift'te değişmeden çalışır (M05, LAB-05-02). Değişen şey araç değil, **yetkidir**: M04'te cluster-admin'diniz, burada değilsiniz.

### 5.6 Kaynakları inceleme

Bu bölümdeki komutların çoğunu M04'ten tanıyorsunuz. Burada OpenShift'te dikkat etmeniz gereken farklara ve inceleme sırasına odaklanıyoruz.

#### 5.6.1 `oc get`

```bash
oc get pods
oc get pods -o wide
oc get deployment web -o yaml
oc get pods -o name
oc get pods -l app=web
oc get pods -w
oc get deployment,service,route -l app=web
```

**Açıklama:**

- `-o wide`: Ek sütunlar; Pod için IP ve **NODE** (hangi node'da çalıştığı).
- `-o yaml`: Nesnenin tam hali; `spec` (istenen) ve `status` (gerçek) birlikte.
- `-o name`: Yalnızca `tür/ad`; betiklerde kullanışlı.
- `-l app=web`: Etikete göre süzer (M04 label/selector).
- `-w`: İzleme kipi; değişiklikleri canlı yazar, `Ctrl+C` ile çıkılır.
- `A,B,C`: Birden çok türü tek komutta listeler.

İki yararlı biçim daha:

```bash
oc get pods -o jsonpath='{.items[*].spec.containers[*].image}{"\n"}'
oc get pods -o 'custom-columns=AD:.metadata.name,NODE:.spec.nodeName,IMAGE:.spec.containers[0].image'
```

**Açıklama:** `jsonpath` nesnenin içinden yalnızca istediğiniz alanı çeker (burada bütün Pod'ların image'ları). `custom-columns` kendi tablonuzu kurar: `BAŞLIK:alan.yolu` çiftleri virgülle ayrılır.

> **Uyarı — `oc get all` her şeyi göstermez:** `all` bir kaynak türü değil, bir **kategoridir**. Pod, Service, Deployment, ReplicaSet, StatefulSet, Job gibi Kubernetes iş yüklerini; OpenShift'te ayrıca `Route`, `ImageStream`, `BuildConfig`, `Build` ve `DeploymentConfig` türlerini kapsar. **ConfigMap, Secret, PersistentVolumeClaim, ServiceAccount, RoleBinding, NetworkPolicy** gibi türleri kapsamaz. Temizlikte `oc delete all -l ...` çalıştırdıktan sonra bu türlere ayrıca bakın.

#### 5.6.2 `oc describe`

```bash
oc describe pod POD_ADI
oc describe deployment web
```

**Açıklama:** İnsan için okunur özet: etiketler, container'lar, image, port, istek/limit, koşullar (Conditions) ve en altta **Events**. Bir sorun olduğunda bakılacak ilk yer `Events` bölümüdür (M04'teki teşhis sırası: get → describe → logs → events).

#### 5.6.3 `oc logs`

```bash
oc logs POD_ADI
oc logs -f POD_ADI
oc logs --previous POD_ADI
oc logs POD_ADI -c CONTAINER_ADI
oc logs deployment/web
```

**Açıklama:**

- `-f`: Logu canlı izler (`Ctrl+C` ile çıkılır).
- `--previous`: Container yeniden başladıysa **önceki** container'ın logunu gösterir. `CrashLoopBackOff` durumundaki bir Pod'un neden çöktüğünü görmenin yolu budur; o anki container henüz bir şey yazmamış olabilir.
- `-c`: Pod'da birden çok container varsa hangisinin logu.
- `deployment/web`: Deployment'ın Pod'larından birinin logu; Pod adını bilmeniz gerekmez.

#### 5.6.4 `oc rsh` ve `oc exec`

```bash
oc rsh POD_ADI
oc exec POD_ADI -- id
oc exec -it POD_ADI -- sh
```

**Açıklama:**

- `oc rsh POD`: Container'ın içinde etkileşimli bir kabuk açar (varsayılan `/bin/sh`). Çıkmak için `exit`. `oc rsh deployment/web` Deployment'ın bir Pod'una bağlanır.
- `oc exec POD -- KOMUT`: Container içinde tek bir komut çalıştırır ve çıkar. `--` işaretinden sonrası container'a gider.
- `oc exec -it POD -- sh`: `oc rsh` ile aynı işi `kubectl` tarzında yapar (`-i` girdi, `-t` terminal).

Container içinde `id` çalıştırdığınızda M05'te gördüğünüz rastgele UID'yi görürsünüz (root değil). Image'da kabuk yoksa (`distroless` image'lar) `rsh` çalışmaz; o zaman `oc debug` kullanılır (M08).

#### 5.6.5 `oc explain` ve `oc api-resources`

```bash
oc explain deployment.spec.replicas
oc explain route.spec.to
oc explain pod.spec.containers.securityContext --recursive
oc api-resources --api-group=route.openshift.io
oc api-resources --namespaced=false
```

**Açıklama:**

- `oc explain TÜR.alan.yolu`: Bir alanın ne anlama geldiğini ve türünü cluster'ın kendi şemasından yazar. İnternette arama yapmadan, bağlandığınız sürüme uygun yanıt verir. `--recursive` alt alanların hepsini ağaç olarak gösterir.
- `oc api-resources`: Cluster'daki bütün türleri, kısa adlarını (`po`, `svc`, `deploy`), API gruplarını ve namespace'e bağlı olup olmadıklarını listeler. `--api-group=` bir grupla sınırlar; `--namespaced=false` cluster kapsamlı türleri (node, namespace, ClusterRole…) gösterir. Bu türlerin çoğunu Sandbox'ta okuyamazsınız (5.8).

#### 5.6.6 `oc get events` ve `oc status`

```bash
oc get events --sort-by=.lastTimestamp
oc status
oc status --suggest
```

**Açıklama:**

- `oc get events --sort-by=.lastTimestamp`: Projedeki olayları zaman sırasına koyar (en yeni en altta). Event'ler varsayılan olarak sınırlı bir süre saklanır; eski olayları burada bulamayabilirsiniz.
- `oc status`: Projenin özetini verir: Service'ler, onların arkasındaki Deployment'lar, build'ler ve Route'lar arasındaki ilişkiyi tek bakışta gösterir. `--suggest` olası sorunlar için öneri ekler. `oc status` OpenShift'e özgüdür; `kubectl`'de yoktur.

### 5.7 Katalogdan ilk uygulama

OpenShift'in Kubernetes'e eklediği en görünür kolaylıklardan biri, Console'daki **katalogdan** tek tıkla uygulama dağıtmaktır.

**Nerede:** Birleşik görünümde **Ecosystem → Software Catalog**. Developer görünümü açıksa **+Add → Samples** veya **+Add → All services**. Üst çubuktaki **+ → Import from Git** ve **+ → Container images** da aynı formlara götürür.

**Katalogda ne var:** Örnekler (Samples: hazır Git deposu + builder image), builder image'lar (Node.js, Python, Java, httpd…), Helm chart'ları, şablonlar (Templates), devfile'lar ve Operator destekli hizmetler. Katalogdaki örnek ve şablonların bir kısmını **Cluster Samples Operator** sağlar. Bu Operator 4.21, 4.22 ve 5.0 sürüm notlarında **kullanımdan kaldırılacak (deprecated)** olarak işaretlidir, ama bu sürümlerde hâlâ vardır. OpenShift Local'ın kurulum yapılandırması `openshift-samples`, `Build` ve `ImageRegistry` yeteneklerini açık tutar. Sandbox'taki katalog içeriği **doğrulanmalı**.

**Bir örneği dağıttığınızda arkada ne oluşur?** LAB-06-05'te `httpd` örneğini (küçük bir statik web sitesi) kullanırsınız. Form doldurulup **Create**'e basıldığında Console sizin yerinize şu nesneleri oluşturur:

```mermaid
flowchart LR
    G["Git deposu<br/>(sclorg/httpd-ex)"] --> BC["BuildConfig<br/>kaynaktan image tarifi"]
    BI["Builder ImageStream<br/>openshift/httpd"] --> BC
    BC -->|"Build çalışır"| IS["ImageStream<br/>(uygulamanın image'ı)"]
    IS --> D["Deployment"]
    D --> RS["ReplicaSet"] --> P["Pod"]
    S["Service"] --> P
    R["Route<br/>(dış adres)"] --> S
```

| Nesne | Görevi | Ayrıntı |
|---|---|---|
| `BuildConfig` + `Build` | Git'teki kaynak kodu builder image ile birleştirip yeni bir image üretir (Source-to-Image, S2I) | M07 |
| `ImageStream` | Üretilen image'ı izler; yeni image gelince Deployment'ı tetikleyebilir | M07 |
| `Deployment` → `ReplicaSet` → `Pod` | M04'teki zincir | M04 |
| `Service` | Pod'lara sabit bir cluster içi adres | M04 |
| `Route` | Cluster dışından erişilen bir adres (`http://ad-proje.apps...`) | M07 |
| Secret'lar (webhook) | Git sağlayıcısının build tetiklemesi için | M07 |

İsteğin yolu, M04'teki Ingress'in OpenShift karşılığıdır: **tarayıcı → Route (router) → Service → Pod**. Bu yol M07'de ayrıntılı işlenir; burada yalnızca `oc get pods`, `oc get svc` ve `oc get routes` ile üç halkayı görmeniz yeterlidir.

Katalogdaki örnek o gün çalışmıyorsa (build hatası, registry erişimi), yedek yol **+ → Container images** ile hazır bir image'dan dağıtmaktır: bu durumda build ve `BuildConfig` oluşmaz, yalnızca Deployment, Service ve Route oluşur.

### 5.8 Developer Sandbox'ın yetki ve kota sınırları

#### 5.8.1 Neden sınır var?

Sandbox, binlerce kullanıcının **aynı** cluster'ı paylaştığı ücretsiz bir ortamdır. Bir kullanıcının cluster genelinde bir şeyi değiştirebilmesi herkesi etkiler; bu yüzden size yalnızca kendi projenizde yetki verilir ve kaynak kullanımınız kotayla sınırlanır. Bu, gerçek bir kurumda bir uygulama ekibinin durumuna çok benzer: Sandbox, "cluster-admin olmayan geliştirici" deneyimini öğrenmek için iyi bir ortamdır.

#### 5.8.2 Sandbox size ne verir? (kaynağı okunabilen şablona göre)

Sandbox'ı işleten açık kaynak projenin (`codeready-toolchain`) kullanıcı projesi şablonu, 2026-12-08 tarihinde şunları içeriyordu. Canlı ortamdaki değerler şablondan farklı olabilir (`versions.yaml` notu); **gerçek değerleri kendi projenizde `oc` ile okuyun** (LAB-06-06).

| Konu | Şablondaki değer |
|---|---|
| Proje | Tek proje: `<kullanıcı-adınız>-dev`; görünen adı ve açıklaması da aynı; `openshift.io/requester` sizsiniz |
| Rolleriniz | Projede `edit` + kendi projenizde rol ve rol bağlamalarını yönetmenizi sağlayan `rbac-edit` |
| İşlem kotası (uzun çalışan container'lar, `compute-deploy`) | İstek: 3 CPU, 30 GiB bellek; limit: 30 CPU, 30 GiB bellek; GPU 0 |
| İşlem kotası (build gibi kısa ömürlü container'lar, `compute-build`) | İstek: 3 CPU, 14 GiB; limit: 20 CPU, 14 GiB |
| Depolama kotası (`storage`) | En fazla 10 PVC, toplam 80 GiB; geçici depolama 15 GiB |
| Varsayılan container değerleri (`LimitRange`) | `resources` yazmazsanız: istek 10m CPU / 64Mi bellek, limit 1 CPU / 1000Mi bellek |
| Nesne sayısı (`ClusterResourceQuota`) | Deployment 30, Pod 50, ReplicaSet 30, Route 30, Service 30, `LoadBalancer` Service 0, BuildConfig 30, Secret 100, ConfigMap 100, Job/CronJob/StatefulSet/DaemonSet 30 |
| Boşta bekletme | 12 saat (43200 sn) sonra çalışan Pod'lar durdurulur |
| Ağ politikaları | Projede aynı proje içinden, router'dan, izleme ve Console bileşenlerinden gelen trafiğe izin veren `NetworkPolicy`'ler hazır gelir |
| Süre | 30 gün (`versions.yaml`) |

#### 5.8.3 Sandbox'ta yapamayacaklarınız (beklenen)

Aşağıdaki tablo yukarıdaki şablondan ve OpenShift'in varsayılan rollerinden çıkarılmıştır. Her satırı LAB-06-06'da `oc auth can-i` ile kendiniz kanıtlayacaksınız; o zamana kadar "beklenen" sonuçlardır.

| İşlem | Beklenen sonuç | Neden |
|---|---|---|
| Node'ları listelemek (`oc get nodes`) | `Forbidden` | Node cluster kapsamlıdır; `edit` rolü kapsamaz. Ama `oc get pods -o wide` Pod'unuzun **node adını** gösterir |
| Bütün namespace'leri listelemek (`oc get namespaces`) | `Forbidden` | Cluster kapsamlı listeleme. `oc get projects` ise çalışır |
| Yeni proje açmak (`oc new-project`) | Reddedilir (doğrulanmalı) | Sandbox tek proje verir |
| Kotayı veya LimitRange'i değiştirmek | `Forbidden` | `edit` ve `admin` rolleri kotayı değiştiremez |
| `LoadBalancer` türünde Service | Kota aşımı | `services.loadbalancers: 0` |
| Operator kurmak | Beklenmez (doğrulanmalı) | Cluster düzeyinde yetki ister (M10) |
| Cluster ayarlarını değiştirmek (ör. Developer görünümünü açmak) | `Forbidden` | cluster-admin ister |
| Root kullanıcıyla Pod çalıştırmak | SCC reddeder | M05 |
| Kendi projenize başka bir kullanıcıyı eklemek | **Yapılabilir** (beklenen) | `rbac-edit` rolü |

#### 5.8.4 Kota ve LimitRange'i okumak

```bash
oc get resourcequota
oc describe quota
oc describe limitrange
oc get appliedclusterresourcequota
oc describe appliedclusterresourcequota
```

**Açıklama:**

- `oc describe quota`: Projedeki her `ResourceQuota` için `Used` (kullanılan) ve `Hard` (üst sınır) sütunlarını yazar. Yeni bir Pod "exceeded quota" hatası alıyorsa buraya bakarsınız.
- `oc describe limitrange`: Container başına varsayılan istek ve limitleri gösterir. Manifest'inizde `resources` yoksa Pod'unuz bu değerleri alır; bu yüzden Sandbox'ta her Pod'un bir limiti vardır.
- `oc get/describe appliedclusterresourcequota`: Projenizi kapsayan cluster düzeyindeki kotaları (nesne sayıları) proje içinden okumanın yoludur. Bu türün `edit` rolüyle okunabildiği **doğrulanmalı**.

**Örnek çıktı (`oc describe quota`, kısaltılmış, şablon değerleriyle):**

```text
Name:       compute-deploy
Namespace:  ayse-dev
Scopes:     NotTerminating
 * Matches all pods that do not have an active deadline. These pods usually include long running pods whose container command is not expected to terminate.
Resource         Used   Hard
--------         ----   ----
limits.cpu       1      30
limits.memory    1000Mi 30Gi
requests.cpu     10m    3
requests.memory  64Mi   30Gi
```

#### 5.8.5 `oc auth can-i`

```bash
oc auth can-i create deployments
oc auth can-i list nodes
oc auth can-i create projectrequests
oc auth can-i delete resourcequotas
oc auth can-i create rolebindings
oc auth can-i --list
```

**Açıklama:** `oc auth can-i FİİL KAYNAK`, API sunucusuna "bu kullanıcı bu işlemi yapabilir mi?" diye sorar ve `yes` veya `no` yazar; işlemi **yapmaz**. Fiiller Kubernetes API fiilleridir: `get`, `list`, `watch`, `create`, `update`, `patch`, `delete`. `-n PROJE` başka bir projeyi sorar. `--list` etkin projede yapabildiğiniz her şeyi (uzun bir tablo) listeler. Bir işlemi denemeden önce sormak, hem temizlik yükünü hem de "kota yedim mi?" endişesini ortadan kaldırır.

#### 5.8.6 "Forbidden" mesajı nasıl okunur?

```text
Error from server (Forbidden): nodes is forbidden: User "ayse" cannot list resource "nodes" in API group "" at the cluster scope
```

Bu mesaj beş parçadan oluşur ve her biri bir soruya yanıt verir:

| Parça | Örnekte | Soru |
|---|---|---|
| Kim | `User "ayse"` | Hangi kimlikle denediniz? Beklediğiniz kullanıcı mı? (`oc whoami`) |
| Fiil | `cannot list` | Ne yapmak istediniz? |
| Kaynak | `resource "nodes"` | Hangi tür üzerinde? |
| API grubu | `in API group ""` | `""` çekirdek (core) gruptur; `apps`, `route.openshift.io` gibi gruplar da görünebilir |
| Kapsam | `at the cluster scope` | Cluster genelinde mi, yoksa `in the namespace "X"` ile bir projede mi? |

**"Forbidden" ile "Unauthorized" farkı:** `Forbidden` (403), kimliğinizin tanındığını ama yetkinizin olmadığını söyler: yöneticiden rol istemeniz veya başka bir yol bulmanız gerekir. `Unauthorized` (401) ya da `You must be logged in to the server`, kimliğinizin hiç doğrulanamadığını söyler: token'ın süresi dolmuştur veya giriş yapılmamıştır; yeniden `oc login` yeterlidir.

> **Not:** Kota aşımı da bazen `Forbidden` ile başlar: `pods "web-..." is forbidden: exceeded quota: compute-deploy, requested: ...`. Burada sorun yetki değil, kotadır; mesajın devamındaki `exceeded quota` ifadesine bakın.

## 6. Mimari

### İstemciden API'ye: Console ve `oc` aynı kapıdan girer

```mermaid
flowchart LR
    subgraph ISTEMCI["Sizin bilgisayarınız"]
        B["Tarayıcı<br/>Web Console arayüzü"]
        OC["oc / kubectl<br/>~/.kube/config"]
    end
    subgraph CLUSTER["OpenShift cluster"]
        CON["Console Pod'ları<br/>openshift-console"]
        OA["OAuth sunucusu<br/>oauth-openshift"]
        IDP["Kimlik sağlayıcı<br/>(htpasswd, SSO...)"]
        API["API sunucusu<br/>api.CLUSTER:6443"]
        RBAC["Yetkilendirme (RBAC)<br/>Role / RoleBinding"]
        ADM["Kabul denetimi<br/>SCC, kota, LimitRange"]
        ETCD[("etcd")]
    end
    B -->|"1 giriş"| OA
    OC -->|"oc login"| OA
    OA --> IDP
    OA -->|"2 token (sha256~...)"| B
    OA -->|"2 token"| OC
    B --> CON
    CON -->|"3 API çağrısı + token"| API
    OC -->|"3 API çağrısı + token"| API
    API --> RBAC
    RBAC -->|"izin yoksa 403 Forbidden"| API
    API --> ADM
    ADM -->|"kota aşımı, SCC reddi"| API
    API --> ETCD
```

**Okuma sırası:**

1. **Giriş:** Tarayıcı veya `oc`, OpenShift'in OAuth sunucusuna gider. OAuth sunucusu kullanıcı adınızı ve parolanızı (veya SSO oturumunuzu) bir kimlik sağlayıcıya sorar. OpenShift Local'da bu, `developer` adlı bir htpasswd sağlayıcısıdır; Sandbox'ta Red Hat hesabınızla tek oturum açmadır (ayrıntı M31).
2. **Token:** Kimlik doğrulanınca OAuth sunucusu bir erişim token'ı verir. `oc` onu kubeconfig'e yazar; Console tarayıcı oturumunda tutar.
3. **API çağrısı:** Bundan sonraki her istek (Console'daki bir tıklama veya bir `oc` komutu) token ile API sunucusuna gider.
4. **Yetkilendirme:** API sunucusu RBAC kurallarına bakar: bu kullanıcının, bu projede, bu fiil ve kaynak için rol bağlaması var mı? Yoksa **403 Forbidden** döner.
5. **Kabul denetimi:** Yetki varsa istek, nesne kaydedilmeden önce kabul denetimlerinden (admission) geçer: SCC (M05), kota, LimitRange. Aşım varsa yine bir hata döner.
6. **Kayıt:** Her şey uygunsa nesne etcd'ye yazılır; denetleyiciler (M04) gerçek durumu istenen duruma getirir.

Bu diyagramdan çıkan iki sonuç: **Console size `oc`'tan fazla yetki vermez** (ikisi de aynı token'la aynı API'ye gider) ve **"Forbidden" hatasının kaynağı istemci değil sunucudur** (aracı değiştirmek sonucu değiştirmez).

### Bir projenin içi (LAB-06-05 sonrası)

```mermaid
flowchart TB
    subgraph P["Project: lab06-a (ENV-01) veya <kullanıcı>-dev (ENV-00)"]
        RB["RoleBinding admin/edit<br/>(kim ne yapabilir)"]
        Q["ResourceQuota + LimitRange<br/>(ne kadar)"]
        R["Route hello-httpd"] --> S["Service hello-httpd"] --> PO["Pod'lar"]
        D["Deployment"] --> PO
        BC["BuildConfig"] --> IS["ImageStream"] --> D
    end
    U["Tarayıcı / curl"] --> R
```

## 7. Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu

| Yapılandırma | Durum | Kaynak / not |
|---|---|---|
| `oc` sürümünün cluster sürümüyle aynı olması | Önerilen | `oc` uyumluluk matrisi: aynı X.Y tam uyumlu; farklı sürümlerde özellik eksikliği veya uyumsuzluk olabilir |
| Developer görünümünün kapalı olması (4.19+) | Varsayılan | cluster-admin açabilir; kapatmak/açmak bütün kullanıcıları etkiler |
| Developer Sandbox'ın üretimde kullanılması | Amacına aykırı | Ücretsiz, paylaşımlı deneme ortamı (M05) |
| OpenShift Local'ın üretimde kullanılması | Desteklenmez | Console'da "for development and testing purposes" bandı görünür |
| OpenShift Local'ın bulut VM'inde iç içe sanallaştırmayla çalışması | **Desteklenmez / deneysel** | OpenShift Local iç içe sanallaştırmayı desteklemez; kursun GCP yolu bilinçli bir deneysel tercihtir (ENV-01) |
| Varsayılan projelerde (`default`, `openshift-*`, `kube-*`) iş yükü çalıştırma | Önerilmez | Bu projelerde SCC, Pod güvenlik denetimi ve kota çalışmaz |
| `oc login --web` paylaşımlı, çok kullanıcılı makinede | Dikkatli kullanılmalı | Yerel geri çağırma sunucusu HTTP dinler |
| Cluster Samples Operator | Deprecated (4.21, 4.22, 5.0'da mevcut) | 5.0 sürüm notları, kullanımdan kaldırılan özellikler tablosu |
| `DeploymentConfig` | Deprecated (4.14'ten beri; 4.22 ve 5.0'da mevcut) | Yeni uygulamalarda `Deployment` kullanın; `oc new-app` varsayılan olarak `Deployment` üretir |

**4.22 ile 5.0 arasında bu modülü etkileyen fark:**

| Konu | 4.22 | 5.0 |
|---|---|---|
| Görünüm düzeni (birleşik, Developer kapalı) | Aynı | Aynı |
| Menü yolları (Workloads → Topology, Ecosystem → Software Catalog) | Aynı | Aynı |
| Görsel tema | Önceki PatternFly teması | PatternFly "Project Felt"; yüksek kontrast kipi; en fazla 3 bildirim aynı anda |
| `oc` komutları ve belgeleri (login, whoami, new-project, status, api-resources) | Aynı | Aynı (iki dalın belge modülleri birebir aynı) |
| Kubernetes sürümü | 1.35 | 1.36 |

Bu modüldeki lablar iki sürümde de aynı adımlarla yapılır. Lablarda kullanılan API'ler (`apps/v1` `Deployment`, `v1` `Service`, `route.openshift.io/v1` `Route`, `project.openshift.io/v1` `Project`) iki sürümde de geçerlidir.

## 8. Uygulamalı Çalışma

| Lab | Başlık | Süre | Tür | Ortam | Yetki |
|---|---|---|---|---|---|
| [`LAB-06-07`](labs/LAB-06-07-openshift-local-first-connection.md) | (ENV-01 kullananlar için) OpenShift Local'a İlk Bağlantı ve Sağlık Kontrolü | ~20 dk | rehberli | ENV-01 (GCP VM; yerel ikincil) | VM kullanıcısı; `developer`; gözlem için `kubeadmin` |
| [`LAB-06-01`](labs/LAB-06-01-web-console-tour.md) | Web Console Turu | 30 dk | rehberli | ENV-00, ENV-01 | developer |
| [`LAB-06-02`](labs/LAB-06-02-install-oc-and-login.md) | `oc` Kurulumu ve Giriş | 30 dk | rehberli | ENV-00, ENV-01 | developer |
| [`LAB-06-03`](labs/LAB-06-03-projects-and-namespaces.md) | Project ve Namespace | 25 dk | rehberli | ENV-00 (kısıtlı), ENV-01 (tam) | developer (ENV-01'de `self-provisioner`) |
| [`LAB-06-04`](labs/LAB-06-04-inspect-resources-with-oc.md) | `oc` ile Kaynakları İnceleme | 35 dk | rehberli | ENV-00, ENV-01 | developer |
| [`LAB-06-05`](labs/LAB-06-05-first-app-from-catalog.md) | Katalogdan İlk Uygulama | 30 dk | rehberli | ENV-00, ENV-01 | developer |
| [`LAB-06-06`](labs/LAB-06-06-sandbox-limits-explorer-challenge.md) | Challenge: Yetki ve Kota Sınırlarını Keşfedin | 30 dk | challenge | ENV-00 (birincil); ENV-01 karşılaştırmalı | developer |

**Sıra:** ENV-01 kullanıyorsanız önce LAB-06-07. Ardından bölüm 5.1'den sonra LAB-06-01; 5.2–5.3'ten sonra LAB-06-02; 5.4'ten sonra LAB-06-03; 5.5–5.6'dan sonra LAB-06-04; 5.7'den sonra LAB-06-05; 5.8'den sonra LAB-06-06 ve mini proje.

**Öğrenci başına ortam:** Kendi Developer Sandbox hesabı **ve/veya** kendi OpenShift Local'ı (GCP VM veya kendi bilgisayarı). Paylaşımlı bir cluster gerekmez. Sandbox'ta her öğrencinin kendi projesi olduğu için çakışma olmaz.

**Hazırlık betiği:** [`scripts/m06/preflight.sh`](../../scripts/m06/preflight.sh) labdan önce `oc`'un kurulu olduğunu, giriş yapıldığını, etkin cluster'ı, kullanıcıyı, projeyi ve istemci–sunucu sürüm farkını **salt okunur** olarak denetler (`bash scripts/m06/preflight.sh --help`).

## 9. Günlük Operasyon, Güvenlik, Performans, Yüksek Erişilebilirlik, Yedekleme

### Günlük operasyon

- Her terminal oturumunun başında: `oc whoami`, `oc whoami --show-server`, `oc project`. Üç saniyelik bu kontrol, yanlış cluster'da veya projede yapılan işlemlerin çoğunu önler.
- Birden çok cluster'la çalışıyorsanız context adlarını kısaltabilirsiniz: `oc config rename-context UZUN_AD kisa-ad`.
- Sandbox'ta işiniz bitince kullanmadığınız uygulamaları silin; kota ve 12 saatlik boşta bekletme yüzünden kalıntılar sonraki labı engelleyebilir.

### Güvenlik

- **Token'lar ve parolalar sırdır.** Ekranda göstermeyin, geçmişe yazmayın (5.3.1), kubeconfig'i paylaşmayın, bir Git deposuna koymayın.
- **En az yetki:** Günlük işleri her zaman normal kullanıcıyla (`developer`) yapın. `kubeadmin` (cluster-admin) bağlamını yalnızca gerektiğinde açın ve işiniz bitince `oc config use-context crc-developer` ile geri dönün. Gerçek bir kurumda cluster-admin token'ı ile uygulama dağıtmak, bir hatanın bütün cluster'ı etkilemesi demektir.
- **Paylaşımlı ekran:** Sınıfta veya toplantıda `oc whoami -t`, `crc console --credentials`, **Display Token** sayfası ve `cat ~/.kube/config` asla açılmaz.
- **Sertifika uyarısı:** Kendinden imzalı sertifikayı yalnızca lab ortamında kabul edin (5.3.4).
- **Kendi projenizi paylaşmak:** Sandbox'ta başka bir kullanıcıya rol verebilirsiniz; vermeden önce hangi rolün (`view` mı, `edit` mi) gerçekten gerektiğini düşünün.

### Performans

Bu modülde uygulanmaz. Tek not: Console'un **Overview** panosu ve **Metrics** sekmeleri izleme bileşenlerine bağlıdır; OpenShift Local'da izleme varsayılan olarak kapalıdır ve açmak ek bellek ister (`versions.yaml`).

### Yüksek erişilebilirlik ve yedekleme

Bu modülde uygulanmaz. (Sandbox'taki verilerinizin yedeği yoktur; manifest'lerinizi kendi bilgisayarınızda veya bir Git deposunda saklayın.)

## 10. Otomasyon

Bu modülde uygulanmaz. Önce elle: giriş, proje ve inceleme komutlarını elle öğrenmek otomasyonun ön koşuludur. `scripts/m06/preflight.sh` yalnızca salt okunur bir ön kontroldür, otomasyon değildir.

## 11. Sık Karşılaşılan Sorunlar ve Sorun Giderme

| Belirti | Olası neden | Teşhis komutu | Çözüm |
|---|---|---|---|
| `oc: command not found` (Windows: `'oc' is not recognized`) | `oc` `PATH`'te değil; yeni terminal açılmadı; ENV-01'de `crc oc-env` çalıştırılmadı | `echo $PATH`; `ls ~/bin`; Windows: `$env:Path` | Dosyayı `PATH`'teki bir dizine taşıyın veya dizini `PATH`'e ekleyin; yeni terminal açın; ENV-01 VM'de `eval $(crc oc-env)` |
| macOS: "oc cannot be opened because the developer cannot be verified" | Tarayıcıyla indirilen dosya macOS karantinasında | `xattr -l ~/bin/oc` | Yalnızca resmî adresten indirdiyseniz: `xattr -d com.apple.quarantine ~/bin/oc` |
| `x509: certificate signed by unknown authority` | Kendinden imzalı sertifika (ENV-01) veya kurumsal proxy'nin araya girmesi | `oc login` çıktısı; tarayıcıda sertifikayı inceleyin | ENV-01: girişte `y`. Kurumsal ağda: BT ekibinden CA dosyasını isteyin, `--certificate-authority=DOSYA` ile verin; `--insecure-skip-tls-verify` kalıcı çözüm değildir |
| `error: You must be logged in to the server (Unauthorized)` | Token'ın süresi doldu, `oc logout` yapıldı veya hiç giriş yapılmadı | `oc whoami` | Yeniden `oc login` (Sandbox'ta yeni token alın) |
| `oc get routes`: `the server doesn't have a resource type "routes"` | Etkin context M04'ün `kind` cluster'ı | `oc whoami --show-server`; `oc config get-contexts` | `oc config use-context ...` ile OpenShift bağlamına geçin veya yeniden `oc login` |
| "Uygulamam yok" / `No resources found in X namespace` | Yanlış proje (terminalde veya Console'da) | `oc project`; Console'daki Project seçici | `oc project DOĞRU_PROJE`; Console'da projeyi seçin |
| `... is forbidden: User "..." cannot ...` | O işlem için rol yok | `oc auth can-i FİİL KAYNAK`; `oc whoami` | Mesajı 5.8.6'ya göre okuyun; Sandbox'ta beklenen bir sınır mı? ENV-01'de yanlış kullanıcıyla mı denediniz? |
| `exceeded quota: ...` | Proje kotası doldu | `oc describe quota` | Kullanmadığınız Deployment'ları silin veya ölçeğini düşürün |
| Sandbox'ta uygulamalar kendiliğinden durmuş | 12 saatlik boşta bekletme | `oc get deployments` (READY 0/0) | `oc scale deployment/AD --replicas=1` veya Console'dan ölçeği artırın |
| Console'da **Compute** veya **Overview** yok | Yetki (Compute) veya izleme kapalı (Overview) | `oc auth can-i list nodes` | Beklenen; ENV-01'de `kubeadmin` ile bakın |
| Console'da "Developer" görünümü yok | 4.19+ varsayılan | — | Birleşik görünümdeki yolları kullanın (5.1.2) |
| ENV-01: Mac'te `oc` "Unable to connect to the server" | SOCKS tüneli kapalı veya `HTTPS_PROXY` ayarlı değil | `echo $HTTPS_PROXY`; tünel penceresi açık mı? | ENV-01 kılavuzu G.4; Sandbox terminalinde `unset HTTPS_PROXY` |
| ENV-01: `oc login` "connection refused" | OpenShift Local çalışmıyor | VM'de `crc status` | `crc start` (ENV-01, H.1) |
| `oc version` sunucu satırı yok | Giriş yapılmadı veya cluster'a erişilemiyor | `oc whoami --show-server` | Önce giriş yapın |

## 12. Gerçek Hayat Senaryosu

**"Yeni ekipteki ilk gününüz."** Bir bankanın kanal uygulamaları ekibine katıldınız. Takım lideri size yalnızca şunu gönderdi: "OpenShift'te `kanal-test` projesine `view` yetkiniz açıldı. Bugün bir şey değiştirmeyin; projede ne çalıştığını, sağlıklı olup olmadığını ve kimlerin erişebildiğini öğrenin, yarın sabah toplantısında bize anlatın."

Bu modülde öğrendiklerinizle bu keşif turu şöyle yapılır:

1. **Nereye bağlıyım?** Console'dan **Copy login command** ile token alır, geçmişe yazmadan giriş yaparsınız. `oc whoami`, `oc whoami --show-server`, `oc project kanal-test`.
2. **Ne yapabilirim?** `oc auth can-i --list` ve birkaç `oc auth can-i create ...` ile `view` rolünün sınırlarını görürsünüz. Böylece yanlışlıkla bir şey değiştirmeye çalışıp hata mesajlarıyla uğraşmazsınız.
3. **Ne çalışıyor?** `oc status` ile genel resim; `oc get deployment,statefulset,svc,route` ile envanter; Console'da **Workloads → Topology** ile bağlantılar.
4. **Sağlıklı mı?** `oc get pods` (READY, RESTARTS), yeniden başlayan bir Pod için `oc logs --previous`, `oc get events --sort-by=.lastTimestamp`.
5. **Dışarıya açık mı?** `oc get routes`: hangi adres, TLS var mı?
6. **Ne kadar kaynak kullanıyor?** `oc describe quota`, `oc describe limitrange`.
7. **Kim erişebiliyor?** `oc get rolebindings`. **Dikkat:** `view` rolü rol bağlamalarını göremez. Bu durumda Console'da proje sayfasındaki erişim sekmesi de boş/erişilemez görünür; bilgiyi takım liderinden istemeniz gerekir. Bu da bir bulgudur: "En az yetki ilkesi gereği erişim listesini göremiyorum."

Toplantıda sunacağınız rapor, bu modülün mini projesiyle aynı yapıdadır.

## 13. Mini Proje

### "Proje keşif raporu"

**Görev:** Eğitmenin (veya `scripts/m06/seed-mini-project.sh` betiğinin) projenize bıraktığı 2–3 iş yükünü **yalnızca `oc` ile** (Console'u yalnızca karşılaştırma için) inceleyip bir rapor yazın. Kendi kendinize çalışıyorsanız betiği kendi projenizde çalıştırın; betik, hangi nesneleri oluşturacağını önce gösterir ve ancak `--apply` ile oluşturur.

**Rapor şu soruları yanıtlar:**

1. Projede hangi iş yükleri var (tür, ad)?
2. Her biri hangi image'ı kullanıyor?
3. Kaç kopya isteniyor, kaçı hazır?
4. Hangisi cluster dışına açık (Route var mı, adresi ne)?
5. Sağlıksız olan var mı? Varsa son event'ler ve log ne söylüyor, olası neden ne?
6. Projenin kota kullanımı nedir (en çok dolan kalem)?
7. Bu projede sizin rolünüz ne ve kimler erişebiliyor (görebiliyorsanız)?

**Teslim:** Bir Markdown dosyası. Her yanıtın altında onu bulmak için kullandığınız **komut** ve çıktının ilgili kısmı. Rapor **sır içermez**: token, parola, kubeconfig içeriği, Sandbox kullanıcı adınız yerine `<KULLANICI>` yazın.

**Değerlendirme:** `instructor/rubric.md` (doğruluk, komutların uygunluğu, bulguların yorumu, sır hijyeni).

**Temizlik:** Betikle oluşturduysanız `bash scripts/m06/seed-mini-project.sh --delete` (önce ne sileceğini gösterir).

## 14. Değerlendirme

- **Quiz:** `quiz.md` (hazırlanacak; 12 soru, odak: Console'da nerede, giriş komutu ve token güvenliği, Project/Namespace, `oc`/`kubectl`, katalog dağıtımında oluşan kaynaklar, "Forbidden" yorumu).
- **Hızlı not sayfası:** `cheatsheet.md` (hazırlanacak).
- **Challenge lab:** [`LAB-06-06`](labs/LAB-06-06-sandbox-limits-explorer-challenge.md).
- **Mülakat soruları (Seviye 1 düzeyinde):** "Project ile namespace arasındaki fark nedir?"; "`oc` ile `kubectl` arasındaki fark nedir, OpenShift'te hangisini kullanırsınız?"; "`Forbidden` ile `Unauthorized` farkı nedir?"; "`oc get all` neden her şeyi göstermez?"; "Token'ınızın sızdığını düşünüyorsanız ilk ne yaparsınız?"

## 15. Kaynaklar

Doğrulama tarihi: **2026-12-08**. docs.redhat.com otomatik erişimde HTTP 403 döndürdüğü için OpenShift belge içerikleri, belgelerin kaynak deposu olan `openshift/openshift-docs` reposunun `enterprise-4.22` ve `enterprise-5.0` dallarından okundu. Aşağıda yolu verilen modüller iki dalda birebir aynıdır (aksi belirtilmedikçe).

**Web Console**

- Birleşik görünüm (4.19+), Developer görünümünün varsayılan olarak kapalı olması: `snippets/snip-unified-perspective-web-console.adoc`; 4.19 sürüm notları (`release_notes/ocp-4-19-release-notes.adoc`, `enterprise-4.19` dalı)
- Console'un `openshift-console` projesinde Pod olarak çalışması: `web_console/web-console-overview.adoc`
- Developer görünümünü açma (menü yolu ve `oc patch` komutu): `modules/enabling-developer-perspective-web-console.adoc`
- Administrator ve Developer rollerinin anlatımı, Topology, Quick Search: `modules/about-administrator-web-console.adoc`, `modules/about-developer-web-console.adoc`
- Topology görünümü (Graph/List, Find by name, Display options): `modules/odc-viewing-application-topology.adoc`
- 5.0 Console yenilikleri (Project Felt teması, "yerleşim ve menüler aynı", 3 bildirim): `modules/rn-ocp-release-notes-new-features.adoc` (`enterprise-5.0`)
- Menü yapısı (Workloads → Topology, Ecosystem → Software Catalog, Compute'un `CAN_LIST_NODE` koşulu, Home → Overview'un izleme koşulu): Web Console kaynak kodu, `openshift/console` reposu, `release-4.22` ve `release-5.0` dalları, `frontend/packages/dev-console/console-extensions.json` ve `frontend/packages/console-app/console-extensions.json`
- Üst çubuk menüleri (Quick create: Import YAML / Import from Git / Container images; yardım: Quick starts, Documentation, Command line tools; kullanıcı: Copy login command, User preferences, Log out): `openshift/console`, `frontend/public/components/masthead/masthead-toolbar.tsx` ve `frontend/public/components/QuickCreate.tsx` (`release-5.0`)

**`oc` CLI**

- Kurulum (Console'dan, Customer Portal'dan; macOS ARM 64; Windows; `PATH`): `modules/cli-installing-cli-web-console-macos.adoc`, `modules/cli-installing-cli-macos.adoc`, `modules/cli-installing-cli-windows.adoc`, `modules/cli-installing-cli-linux.adoc`
- Giriş, "Copy login command", proxy değişkenleri: `modules/cli-logging-in.adoc`
- Tarayıcıyla giriş (`--web`) ve HTTP geri çağırma uyarısı: `modules/cli-logging-in-web.adoc`; bayraklar: `openshift/oc`, `pkg/cli/login/login.go` (`release-5.0`)
- Çıkış (token'ın sunucudan silinmesi): `modules/cli-logging-out.adoc`
- `oc whoami` bayrakları (`--show-server`, `--show-context`, `--show-console`, `--show-token`) ve Console adresinin `console-public` ConfigMap'inden okunması: `openshift/oc`, `pkg/cli/whoami/whoami.go` (`release-4.22`, `release-5.0`)
- `oc` ile `kubectl` ilişkisi, uyumluluk matrisi, `kubectl`'in arşivde gelmesi: `modules/oc-usage-oc.adoc`, `modules/oc-usage-kubectl.adoc`
- Kabuk tamamlama: `modules/cli-configuring-completion.adoc`, `modules/cli-configuring-completion-zsh.adoc`
- `oc status`, `oc project`, `oc api-resources`: `modules/cli-using-cli-project-status.adoc`, `modules/cli-using-cli-current-project.adoc`, `modules/cli-using-cli-list-api-resources.adoc`
- `oc new-project` bayrakları: `openshift/oc`, `pkg/cli/requestproject/request_project.go`; `oc project -q`: `pkg/cli/project/project.go`; `oc new-app -l`: `pkg/cli/newapp/newapp.go` (`release-5.0`)
- Varsayılan token ömrü (24 saat): `modules/oauth-configuring-internal-oauth.adoc`

**Projeler ve roller**

- Project = ek annotation'lı namespace; ad, görünen ad, açıklama; 63 karakter: `modules/rbac-projects-namespaces.adoc`
- Proje oluşturma (CLI ve Console), `openshift-`/`kube-` yasağı, `oc adm new-project`: `modules/creating-a-project-using-the-cli.adoc`, `modules/creating-a-project-using-the-web-console.adoc`, `applications/projects/working-with-projects.adoc`
- Proje şablonu, `admin` rolünün talep edene verilmesi, `self-provisioner` ve `self-provisioners`: `modules/about-project-creation.adoc`
- Varsayılan projeler ve yüksek ayrıcalık uyarısı: `snippets/default-projects.adoc`
- Varsayılan cluster rolleri (`admin`, `edit`, `view`, `cluster-admin`, `self-provisioner`…): `modules/rbac-overview.adoc`; rol bağlamalarını görüntüleme: `modules/rbac-viewing-local-roles.adoc`
- `all` kategorisine giren OpenShift türleri (`Route`, `ImageStream`, `BuildConfig`): `openshift/openshift-apiserver`, `pkg/*/apiserver/registry/*/etcd/etcd.go` (`release-4.22`)

**Katalog ve örnekler**

- Cluster Samples Operator'ın deprecated durumu (4.21, 4.22, 5.0): `modules/rn-ocp-release-notes-deprecated-removed-tables.adoc` (`enterprise-5.0`)
- `DeploymentConfig`'in deprecated durumu: aynı dosya (`enterprise-4.22`)
- OpenShift Local'ın açık yetenekleri (`openshift-samples`, `Build`, `ImageRegistry`, `Console`), `developer` htpasswd sağlayıcısı, token ömrü (365 gün), Console bandı: <https://github.com/crc-org/snc> (`install-config.yaml`, `oauth_cr.yaml`, `security-notice.yaml`, `master` dalı)

**Developer Sandbox**

- Kullanıcı projesi, roller, kotalar, LimitRange, nesne sayısı kotaları, boşta bekletme süresi, ağ politikaları: <https://github.com/codeready-toolchain/host-operator/tree/master/deploy/templates/nstemplatetiers/base1ns> (`ns_dev.yaml`, `spacerole_admin.yaml`, `cluster.yaml`)
- Sandbox koşulları (30 gün, 12 saat): <https://developers.redhat.com/developer-sandbox>, <https://developers.redhat.com/developer-sandbox/faq> (`versions.yaml`, 2026-12-07)

**Ortam**

- OpenShift Local'a bağlanma, SOCKS tüneli, Mac'e `oc` kurulumu: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md), Faz F–H

## 16. Kabul Kriterleri ve Doğrulama Durumu

- [ ] LAB-06-07 ve LAB-06-01…06, ENV-01'de (GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0) eğitmen / kendi kendine çalışanlar tarafından çalıştırıldı; gerçek çıktılar temizlenerek `evidence/` altına kaydedildi
- [ ] Aynı lablar ENV-00'da denendi; Sandbox'taki OpenShift sürümü, görünüm düzeni (Developer görünümü açık mı?), menü adları ve katalog içeriği `field-notes.md`'ye yazıldı
- [ ] "Doğrulanmalı" maddeleri (field-notes listesi) kapatıldı
- [ ] (İsteğe bağlı) ENV-01 lablarından biri 2.64.0 / OpenShift 4.22.14 ile tekrarlandı
- [ ] Eğitmen notları, slayt taslağı, quiz ve hızlı not sayfası üretildi
- [ ] Teknik inceleme ve dil incelemesi yapıldı
- **Durum:** `DOCUMENTED`

## 17. Resmî Doküman Eşlemesi

OpenShift 4.22 ve 5.0 belge kitaplarından bu modülün kapsadığı bölümler. Kitap ve bölüm adları belgelerin içindekiler haritasından (`_topic_maps/_topic_map.yml`, `enterprise-5.0` ve `enterprise-4.22`) alınmıştır; docs.redhat.com adresleri bu modülde otomatik olarak açılamadı.

| Kitap | Bölüm | Bu modülde | Derinlik |
|---|---|---|---|
| Web console | Web console overview | 5.1.1–5.1.2 | Kavram + lab |
| Web console | Accessing the web console | 5.1.1, LAB-06-01 | Lab |
| Web console | Using the OpenShift Container Platform dashboard to get cluster information | 5.1.2 (Home → Overview), LAB-06-07 (`kubeadmin` gözlemi) | Tanışma |
| Web console | Adding user preferences | 5.1.3, LAB-06-01 | Lab adımı |
| Web console | Web terminal | 5.1.6 (fark notu) | Tanışma |
| CLI tools | CLI tools overview; OpenShift CLI (oc) → Getting started with the OpenShift CLI | 5.2, 5.3, LAB-06-02 | Lab |
| CLI tools | OpenShift CLI (oc) → Configuring the OpenShift CLI | 5.2 (kabuk tamamlama) | Lab adımı (isteğe bağlı) |
| CLI tools | OpenShift CLI (oc) → Usage of oc and kubectl commands | 5.5 | Kavram |
| CLI tools | OpenShift CLI (oc) → Managing CLI profiles | 5.3.3 (context) | Lab adımı |
| CLI tools | OpenShift CLI developer command reference | 5.6 | Başvuru |
| Building applications | Projects → Working with projects | 5.4, LAB-06-03 | Lab |
| Building applications | Projects → Configuring project creation | 5.4.3 | Kavram (ayrıntı M10) |
| Building applications | Viewing application composition by using the Topology view | 5.1.5, LAB-06-01, LAB-06-05 | Lab |
| Building applications | Creating applications → Creating applications using the Developer perspective | 5.7, LAB-06-05 | Lab (ayrıntı M07) |
| Tutorials | Tutorials overview; Deploying an application by using the web console | 5.7 | Okuma önerisi |
| Authentication and authorization | Using RBAC to define and apply permissions | 5.4.4 | Tanışma (ayrıntı M10) |
| Authentication and authorization | Configuring the internal OAuth server (token ömrü) | 5.3.1 | Tanışma (ayrıntı M31) |
| API reference | Project APIs, Route APIs, Workloads APIs | 5.6.5 (`oc explain`, `oc api-resources`) | Başvuru |
