# M07 — Uygulama Dağıtımı: Deployment, Service, Route ve Build

Bu ders notu, bir uygulamayı OpenShift'te çalıştırıp internete açmanın bütün yolunu anlatır: hazır bir image'dan veya Git'teki kaynak koddan başlayıp Deployment, Service ve Route ile dışarıdan erişilen, TLS ile korunan, sürüm yükseltilip geri alınabilen bir uygulamaya ulaşırsınız. M06'da katalogdan tek tıkla oluşturduğunuz nesneleri bu modülde tek tek, elle ve bilerek kuracaksınız.

> **Seviye:** Seviye 1 — Başlangıç · **Süre:** ~7,5 saat (teori 205 dk + lab 240 dk; LAB-07-02 ek adımı +10 dk) · **Durum:** DOCUMENTED
> **Uyumlu ortamlar:** ENV-00 Developer Sandbox · ENV-01 OpenShift Local (ana varyant: GCP'deki RHEL 10.3 VM; kendi bilgisayarınızda yerel kurulum ikincil yoldur) · **Gerekli yetki:** developer (yalnızca kendi projeniz). Bu modülde cluster-admin gerekmez.
> **Ön koşul modüller:** M02 (HTTP, TLS, DNS), M03 (image, registry, rastgele UID), M04 (Deployment, Service, label), M06 (`oc`, proje, kaynak inceleme)

> **Not — Doğrulama:** Bu ders notundaki `oc` komutları, bayraklar ve `apiVersion` değerleri OpenShift 4.22 belgelerinin kaynak deposundan (`openshift/openshift-docs`, `enterprise-4.22` dalı) ve `oc` istemcisinin kaynak kodundan (`openshift/oc`, `release-4.22` dalı) **2026-12-08** tarihinde doğrulanmıştır; kontrol edilen dosyalar 5.0 dallarında da aynıdır (bölüm 7). Komutlar gerçek bir cluster'da henüz çalıştırılmamıştır; bütün çıktılar **örnektir**. "doğrulanmalı" diye işaretli maddeler ilk provada kapatılacaktır.

## İçindekiler

1. [Genel Bakış](#1-genel-bakış)
2. [Öğrenme Hedefleri](#2-öğrenme-hedefleri)
3. [Ön Koşullar ve Ortamınız](#3-ön-koşullar-ve-ortamınız)
4. [Terimler](#4-terimler)
5. [Konu Anlatımı](#5-konu-anlatımı)
   - 5.1 Workload'lar ve Deployment · 5.2 OpenShift'te image'lar ve güvenlik varsayılanı · 5.3 Service · 5.4 Route ve istek yolu · 5.5 Route ve TLS sonlandırma türleri · 5.6 Hazır image'dan dağıtım · 5.7 Git kaynağından dağıtım: build'ler · 5.8 ImageStream · 5.9 Rollout, rollback ve ölçekleme · 5.10 Dağıtım stratejileri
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

Bir yazılım ekibinin elinde iki şeyden biri vardır: ya hazır bir container image'ı (başka bir ekip üretmiş, bir registry'ye koymuştur) ya da bir Git deposunda kaynak kod. İkisinden de aynı hedefe gidilir: **internetten bir adresle erişilen, birden çok kopyayla çalışan, kesintisiz güncellenebilen bir uygulama.**

Bu modül o yolu baştan sona yürür. Zincir şöyledir:

```mermaid
flowchart LR
    G["Git deposu<br/>(kaynak kod)"] -->|"build (S2I)"| IMG["Image<br/>(ImageStream)"]
    R0["Hazır image<br/>(registry)"] --> IMG
    IMG --> D["Deployment<br/>(kaç kopya, hangi sürüm)"]
    D --> P["Pod'lar"]
    S["Service<br/>(sabit iç adres)"] --> P
    RT["Route<br/>(dış adres, TLS)"] --> S
    U["Kullanıcı"] --> RT
```

**Okuma:** Kaynak koddan başlıyorsanız OpenShift'in build sistemi image'ı sizin yerinize üretir (5.7). Hazır image'dan başlıyorsanız bu adım yoktur (5.6). Her iki durumda da image bir Deployment ile çalıştırılır (5.1), Service ile cluster içinde sabit bir adrese kavuşur (5.3) ve Route ile dışarıya açılır (5.4, 5.5). Sonra yeni sürümler yayımlanır, gerekirse geri alınır (5.9) ve trafiğin yeni sürüme nasıl geçeceğine karar verilir (5.10).

M04'te bu zincirin Kubernetes kısmını (Deployment, Service, Ingress) `kind` üzerinde gördünüz. M06'da katalogdan bir örnek dağıttınız ve Console'un oluşturduğu nesneleri listelediniz. Bu modülde yeni olanlar:

- OpenShift'in **güvenlik varsayılanı**: image'ınız root olmadan, rastgele bir kullanıcı kimliğiyle çalışmak zorundadır.
- **Route** ve arkasındaki **router**: dış adres, joker DNS, üç TLS sonlandırma türü.
- **Build**'ler: Git'ten image üretmek (Source-to-Image), `BuildConfig`, `Build` ve `ImageStream` ilişkisi.
- **Rollout ve geri dönüş**: revizyonlar, `oc rollout undo`, ölçekleme.
- **Dağıtım stratejileri**: RollingUpdate, Recreate ve Route ağırlıklarıyla mavi-yeşil ve kanarya.

> **Not — Kapsam sınırı:** Bu modül uygulamanın **dağıtımını** anlatır. Yapılandırma (ConfigMap, Secret), sağlık kontrollerinin ayrıntısı, kalıcı veri ve sistematik sorun giderme M08'de; otomatik ölçekleme (HPA) M08'de; özel sertifika yönetimi ve ileri ağ (Ingress Controller ayarları, NetworkPolicy tasarımı) M14'te; pipeline ile build (Tekton) M28'de; GitOps M29'da anlatılır. Burada bunlara yalnızca değinilir.

## 2. Öğrenme Hedefleri

Bu modülün sonunda katılımcı:

- **H1** — Hazır bir image'dan uygulama **dağıtabilir** ve Service ile cluster içinde **erişilebilir kılabilir**.
- **H2** — Route ile uygulamayı dışarıya **açabilir**; edge, passthrough ve re-encrypt TLS sonlandırma türlerini **karşılaştırabilir** ve senaryoya uygun olanı **seçebilir**.
- **H3** — Git kaynağından Source-to-Image ile build **başlatabilir**; BuildConfig, Build ve ImageStream ilişkisini **açıklayabilir**.
- **H4** — Yeni sürümü **yayımlayabilir (rollout)**, durumunu **izleyebilir**, önceki sürüme **geri dönebilir (rollback)** ve kopya sayısını **ölçekleyebilir**.
- **H5** — RollingUpdate ve Recreate stratejilerini **karşılaştırabilir**; Route ağırlıklarıyla mavi-yeşil/kanarya geçişi **uygulayabilir**.
- **H6** — Başarısız bir build veya rollout'un nedenini log ve event'lerle **teşhis edebilir**.
- **H7** — Bir isteğin **Pod → Service → Route** yolunu `oc get pods/svc/endpointslices/routes` ile adım adım **izleyebilir**, router'ın (Ingress Controller) rolünü **açıklayabilir**; projedeki bir `NetworkPolicy`'yi **okuyabilir** ve etkisini `curl` ile **gösterebilir**.

### Hedef izlenebilirlik tablosu

| Hedef | Ders notu | Lab | Quiz | Mini proje |
|---|---|---|---|---|
| H1 | 5.1, 5.2, 5.3, 5.6 | LAB-07-01 | `new-app` neler üretir | — |
| H2 | 5.4, 5.5 | LAB-07-02, LAB-07-03 | TLS türü seçimi (×2), sertifika nerede | Edge TLS'li Route |
| H3 | 5.7, 5.8 | LAB-07-04 | BuildConfig/Build/ImageStream eşleştirme; S2I sıralama | Git'ten build |
| H4 | 5.9 | LAB-07-05 | Rollout komut tamamlama; revizyon mantığı | Geri dönüş kanıtı |
| H5 | 5.10 | LAB-07-06, LAB-07-07 | Strateji seçimi; `maxSurge`/`maxUnavailable` hesabı | Kanarya |
| H6 | 11, 5.7, 5.9 | LAB-07-04, LAB-07-05, LAB-07-07 | 503 veren Route; build logu yorumlama | Dağıtım notu |
| H7 | 5.3, 5.4, 6 | LAB-07-01, LAB-07-02 (NetworkPolicy ek adımı) | 503 veren Route için kök neden | — |

## 3. Ön Koşullar ve Ortamınız

- **Bilgi:** M02'deki HTTP durum kodları, TLS el sıkışması, sertifika ve joker DNS kaydı (`*.apps…`); M03'teki image, tag, digest, registry ve rastgele UID; M04'teki Deployment, ReplicaSet, Service, `EndpointSlice`, label/selector, RollingUpdate; M06'daki `oc login`, `oc project`, `oc get/describe/logs`, `oc get all`'ın kapsamı ve Sandbox kotaları.
- **Hesap:** Etkin bir Developer Sandbox (ENV-00) ve/veya ENV-01 kılavuzuna göre kurulmuş OpenShift Local. ENV-01 için kılavuzun Faz F–H'si ([`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md)) tamamlanmış olmalıdır.
- **Araç:** `oc` (M06, LAB-06-02), `curl`. LAB-07-03 için `openssl` (macOS ve Linux'ta hazır; Windows'ta yerine `curl -v` veya GCP VM'deki terminal kullanılır). LAB-07-05 ve LAB-07-06'daki sürekli `curl` döngüsünün PowerShell karşılığı lablarda verilir.
- **Örnek uygulamalar:** LAB-07-01…03'te `applications/hello-web` (M03'te yazdığınız uygulama) veya yedek olarak hazır bir Red Hat image'ı; LAB-07-04…07'de kurs reposundaki `applications/notes-app` API bileşeni (bölüm 3.3).

> **Uyarı — Maliyet:** Developer Sandbox ve OpenShift Local ücretsizdir. Kursun GCP VM'i **ücretlidir**. ENV-01 kullanıyorsanız her oturumun sonunda `crc stop` ve VM durdurma (ENV-01 kılavuzu, Faz H.2) zorunludur. Bu ders notu fiyat vermez.

### 3.1 Ortamınız: ENV-00 mı, ENV-01 mi?

| | ENV-00 — Developer Sandbox | ENV-01 — OpenShift Local (GCP VM) |
|---|---|---|
| Lab projesi | Size verilen tek proje: `<KULLANICI>-dev` | Labın açtığı projeler: `lab07-web` (LAB-07-01…03), `lab07-notes` (LAB-07-04…07) |
| Route adresi | `…apps.<sandbox-alan-adı>`; **internetten herkes erişebilir** | `…apps-crc.testing`; yalnızca VM'in içinden (ve SOCKS tünelli Mac tarayıcısından) çözülür |
| Route sertifikası | Genel olarak güvenilen bir sertifika olması beklenir (doğrulanmalı) | Kendinden imzalı; `curl` için `-k` gerekir |
| Build | Çalışır; `compute-build` kotasını kullanır (doğrulanmalı) | Çalışır; OpenShift Local `Build` ve `ImageRegistry` yetenekleri açık |
| Kota | Var (M06 5.8); eski uygulamaları silin | Yok (yalnızca VM belleği) |
| NetworkPolicy | Projede hazır politikalar gelir (5.4.6) | Projede politika yoktur; ek adımda siz eklersiniz |

**Bu modüldeki labların ortam farkları (özet):**

| Lab | ENV-00 | ENV-01 |
|---|---|---|
| LAB-07-01 Hazır image ve Service | Tam | Tam |
| LAB-07-02 Route ile açma (+ NetworkPolicy ek adımı) | Tam; NetworkPolicy yalnızca okunur ve yorumlanır | Tam; NetworkPolicy etkisi ikinci bir projeden `curl` ile gösterilir |
| LAB-07-03 TLS sonlandırma türleri | Passthrough ve re-encrypt izni ile service serving certificate üretimi **doğrulanmalı** | Tam |
| LAB-07-04 Git'ten build | Tam (builder ImageStream'in varlığı doğrulanmalı) | Tam |
| LAB-07-05 Rollout, rollback, ölçekleme | Tam | Tam |
| LAB-07-06 Dağıtım stratejileri | Tam | Tam |
| LAB-07-07 Challenge: kanarya | Tam | Tam |

> **Not — ENV-01'de Route'a erişim:** OpenShift Local, GCP VM'in içinde uygulama adreslerini `127.0.0.1` üzerinden sunar. Lablarda `curl` komutlarını **VM'in içinde** çalıştırırsınız; Route adlarını VM'deki router'a (`127.0.0.1`) göndermek için `curl`'e `CURL_OPTS` adlı bir değişkenle `--resolve AD:PORT:127.0.0.1` (LAB-07-02) veya bütün adları kapsayan `--connect-to ::127.0.0.1:` (LAB-07-03'ten itibaren) seçeneği eklenir. Tarayıcıdan açmak için Mac'te SOCKS tünelini kullanın (ENV-01 kılavuzu, G.5 ve Faz I). Bu erişim yöntemi kursun GCP VM'inde prova edilecektir (doğrulanmalı).

### 3.2 Sürümler

| Bileşen | Sürüm (`versions.yaml`, 2026-12-07) | Not |
|---|---|---|
| OpenShift 4.22 (hedef) | 4.22.24 (son z-sürümü); Kubernetes 1.35 | ENV-01: OpenShift Local 2.64.0 → OpenShift 4.22.14 |
| OpenShift 5.0 | 5.0.3; Kubernetes 1.36 | ENV-01: OpenShift Local 2.65.0 → OpenShift 5.0.0 |
| Developer Sandbox | OpenShift sürümü **doğrulanmadı** | Console **?** → **About** ile bakın |
| Python S2I builder | `openshift/python:3.12-ubi9` ImageStreamTag | 4.22 ve 5.0 örnek ImageStream'lerinde bulunur (bölüm 15) |
| Test image'ı | `registry.k8s.io/e2e-test-images/agnhost:2.68.0` | M04'ten tanıdığınız istemci ve TLS sunucusu |
| Kurs image'ı (`hello-web`) | `ghcr.io/hakanbayraktar/hello-web:v3` | Herkese açık; anonim manifest isteği `200` (2026-12-08) |
| Yedek web image'ı | `registry.access.redhat.com/ubi10/httpd-24:10.3` | `versions.yaml`; `User 1001`, 8080 ve 8443 |

### 3.3 Örnek uygulamalar

**`hello-web` (LAB-07-01…03).** M03'te yazdığınız küçük Python web uygulamasıdır (`applications/hello-web`). `/` adresinde selamlama, sürüm, makine adı ve **UID/GID** gösterir; `/healthz` adresinde `ok` döndürür; 8080 portunu dinler. `v3` image'ı (`Containerfile.v3`) rastgele UID ile çalışmaya hazırdır. OpenShift'in bu image'ı çekebilmesi için image'ın **erişilebilir bir registry'de** olması gerekir:

- **Yol A' (önerilen; sınıfta herkes için):** Herkese açık kurs image'ı `ghcr.io/hakanbayraktar/hello-web:v3`. Kurs reposundaki `applications/hello-web/Containerfile.v3` dosyasından build edilip GitHub Container Registry'ye gönderilmiştir (`linux/amd64` ve `linux/arm64`); hesap veya giriş gerektirmez. Image `USER 1001` ile tanımlıdır ve 8080 portunu dinler. Yalnızca `v3` etiketi vardır; adı tag'iyle birlikte yazın.
- **Yol A (kendi image'ınız):** M03 (LAB-03-05 isteğe bağlı bölüm) veya CAP-00'da quay.io hesabınıza gönderdiğiniz `quay.io/<KULLANICI>/hello-web:v3`. quay.io yeni depoları varsayılan olarak **özel (private)** açar; deponun ayarlarından **public** yapmanız gerekir (özel registry için pull secret M08/M10).
- **Yol B (yedek; kurs image'ı gerektirmez):** `registry.access.redhat.com/ubi10/httpd-24:10.3` — M04 ve M06'dan tanıdığınız, OpenShift'e hazır Apache image'ı. Aynı 8080 portunu dinler; yanıt bir HTML sayfasıdır. Cluster'ınız `ghcr.io`'ya erişemiyorsa bu yolu kullanın.

LAB-07-01 bu seçimi `APP_IMAGE` değişkeniyle yapar; sonraki adımlar üç yolda da aynıdır.

**`notes-app` API (LAB-07-04…07).** Kurs reposundaki `applications/notes-app/api` dizini, küçük bir not uygulamasının API bileşenidir (Python, gunicorn). Bu modülde kullanılan özellikleri:

| Özellik | Değer |
|---|---|
| Port | 8080 |
| `/healthz` | Süreç ayakta mı (`{"status": "ok"}`) |
| `/readyz` | Hazır mı; ısınma süresi bitmediyse veya hata kipi açıksa HTTP 503 |
| `/api/version` | `{"app": "notes-api", "version": "...", "env": "...", "hostname": "...", "store": "memory"}` |
| `/api/notes` | Not listeleme (`GET`) ve ekleme (`POST`) |
| `APP_VERSION` | `/api/version`'da görünen sürüm; ayarlanmazsa koddaki varsayılan (`v1`) |
| `STARTUP_DELAY_SECONDS` | Açılıştan sonra `/readyz`'nin bu süre boyunca 503 dönmesi (Recreate kesintisini görünür kılmak için) |
| `FAULT_MODE` | `none` (varsayılan), `readiness` (`/readyz` hep 503), `errors` (API istekleri 500), `crash` (açılışta çıkar → `CrashLoopBackOff`) |

Veritabanı ayarlanmadığında notlar bellekte tutulur ve her kopyada ayrıdır; bu modülde yalnızca `/api/version` ile sürümü izlediğiniz için sorun değildir (PostgreSQL bağlantısı M08'de). Build kaynağı: herkese açık `https://github.com/hakanbayraktar/openshift.git` deposu, `--context-dir=applications/notes-app/api`.

## 4. Terimler

Bu tablodaki yeni terimler `docs/glossary.md` sözlüğüne de eklenmiştir.

| Terim | Açıklama |
|---|---|
| iş yükü (workload) | Cluster'da çalışan uygulama parçası ve onu yöneten nesne: `Deployment`, `StatefulSet`, `DaemonSet`, `Job`. |
| `DeploymentConfig` | OpenShift'in eski dağıtım nesnesi. 4.14'ten beri kullanımdan kaldırılmış (deprecated) durumdadır; yeni uygulamalarda `Deployment` kullanılır. |
| revizyon (revision) | Bir Deployment'ın Pod şablonundaki her değişiklikle oluşan numaralı sürümü; her revizyonun bir ReplicaSet'i vardır. |
| router (Ingress Controller) | Cluster dışından gelen HTTP/HTTPS isteklerini Route'lara göre Service'lerin arkasındaki Pod'lara ileten, HAProxy tabanlı bileşen. Ingress Operator yönetir. |
| joker DNS (wildcard DNS) | `*.apps.<cluster-alan-adı>` biçiminde, bütün alt adları router'a yönlendiren DNS kaydı. Route adresleri bu sayede DNS'e tek tek eklenmeden çalışır. |
| TLS sonlandırma (TLS termination) | Şifreli bağlantının nerede çözüldüğü: router'da (edge), Pod'da (passthrough) veya router'da çözülüp Pod'a kadar yeniden şifrelenerek (re-encrypt). |
| `insecureEdgeTerminationPolicy` | TLS'li bir Route'a düz HTTP ile gelen isteğe ne yapılacağı: `None` (reddet), `Allow` (izin ver), `Redirect` (HTTPS'e yönlendir). |
| service serving certificate | OpenShift'in `service-ca` denetleyicisinin, bir Service'e eklenen annotation ile otomatik ürettiği, `<servis>.<proje>.svc` adına geçerli TLS sertifikası. |
| builder image | Kaynak kodu derleyip çalıştırılabilir bir uygulama image'ına dönüştürmeyi bilen image (ör. Python, Node.js). S2I'nin girdisidir. |
| Source-to-Image (S2I) | Builder image ile kaynak kodu birleştirip yeni bir uygulama image'ı üreten build stratejisi. |
| `Build` | Bir BuildConfig'in tek bir çalıştırması; bir build Pod'u ile yürür ve `Complete` ya da `Failed` olarak biter. |
| `ImageStreamTag` (istag) | Bir ImageStream içindeki tek bir etiket (`notes-api:latest`); her an belirli bir image digest'ine işaret eder ve geçmişini tutar. |
| image değişikliği tetikleyicisi (image change trigger) | Bir ImageStreamTag yeni bir image'a işaret ettiğinde Deployment'ı (veya build'i) kendiliğinden güncelleyen kural; Deployment'ta `image.openshift.io/triggers` annotation'ı ile tanımlanır. |
| webhook tetikleyicisi | Git sağlayıcısının (GitHub, GitLab…) bir push sonrası OpenShift'e gönderdiği HTTP isteğiyle build başlatan kural. |
| dahili registry (OpenShift image registry) | Cluster'ın içinde çalışan image deposu (`image-registry.openshift-image-registry.svc:5000`); build çıktıları buraya gönderilir. |
| mavi-yeşil dağıtım (blue-green) | Eski (mavi) ve yeni (yeşil) sürüm yan yana çalışırken trafiğin tek hamlede yeni sürüme çevrilmesi. |
| kanarya yayını (canary release) | Trafiğin küçük bir bölümünün yeni sürüme verilip, sorun yoksa payın kademeli artırılması. |
| `alternateBackends` | Route'un birincil Service'ine ek olarak en fazla üç Service daha tanımlayan ve ağırlıklarla trafiği bölen alan. |
| `maxSurge` / `maxUnavailable` | RollingUpdate sırasında istenen kopya sayısının en fazla kaç fazlasının oluşturulabileceği / en fazla kaçının hazır olmayabileceği. |
| `NetworkPolicy` | Bir projedeki Pod'lara hangi kaynaklardan bağlantı gelebileceğini (veya Pod'ların nereye gidebileceğini) belirleyen Kubernetes nesnesi. |

## 5. Konu Anlatımı

### 5.1 Workload'lar ve Deployment

#### 5.1.1 İş yükü türlerine kısa bakış

Kubernetes'te bir uygulamayı doğrudan Pod olarak çalıştırmazsınız; Pod'ları yöneten bir **iş yükü (workload)** nesnesi oluşturursunuz. Dört temel tür vardır:

| Tür | Bir cümlede | Nerede ayrıntılı |
|---|---|---|
| `Deployment` | Durumsuz (stateless) uygulamalar için: istenen sayıda özdeş Pod, kesintisiz sürüm geçişi | M04, **bu modül** |
| `StatefulSet` | Her Pod'un kalıcı kimliği ve kendi diski olan uygulamalar (veritabanları) | M08 |
| `DaemonSet` | Her node'da bir Pod (log toplayıcı, izleme ajanı) | M10 |
| `Job` / `CronJob` | Bitip giden iş / zamanlanmış iş | M04 |

Bu modülün bütün uygulamaları `Deployment` ile çalışır.

#### 5.1.2 Deployment'a OpenShift gözüyle bakmak

M04'te öğrendiğiniz her şey geçerlidir: Deployment bir ReplicaSet yönetir, ReplicaSet Pod'ları. Pod şablonu (`spec.template`) değişince yeni bir ReplicaSet açılır ve Pod'lar kademeli olarak yenisine geçer. OpenShift'te Deployment oluşturmanın iki komut satırı yolu vardır ve ürettikleri farklıdır:

```bash
oc create deployment hello-web --image=registry.access.redhat.com/ubi10/httpd-24:10.3 --port=8080
oc new-app registry.access.redhat.com/ubi10/httpd-24:10.3 --name=hello-app
```

**Açıklama:**

- `oc create deployment AD --image=IMAGE --port=PORT`: `kubectl create deployment` ile aynıdır. **Yalnızca** bir Deployment oluşturur; Pod'lara ve Deployment'a `app=AD` etiketini koyar. `--port` container portunu yazar ama Service oluşturmaz.
- `oc new-app IMAGE --name=AD`: OpenShift'e özgüdür. Image'ı inceler ve tek komutla **birden çok nesne** oluşturur: image'ı izleyen bir `ImageStream`, bir `Deployment` ve image'ın açtığı portlar için bir `Service`. Deployment'a, ImageStream değişince kendini güncellemesini sağlayan `image.openshift.io/triggers` annotation'ını ekler (5.8.4). Etiket olarak `app`, `app.kubernetes.io/component`, `app.kubernetes.io/instance` gibi değerler koyar. **Route oluşturmaz.**

**Örnek çıktı (`oc new-app`, kısaltılmış):**

```text
--> Found container image 1a2b3c4 (2 weeks old) from registry.access.redhat.com for "registry.access.redhat.com/ubi10/httpd-24:10.3"
    ...
--> Creating resources ...
    imagestream.image.openshift.io "hello-app" created
    deployment.apps "hello-app" created
    service "hello-app" created
--> Success
    Application is not exposed. You can expose services to the outside world by executing one or more of the commands below:
     'oc expose service/hello-app'
    Run 'oc status' to view your app.
```

`oc new-app` bir harici image için ImageStream, Deployment ve Service oluşturur (`oc` `release-4.22`, `app.go`). Deployment'ın Pod seçicisine `deployment=<ad>` etiketi konur ve image alanı önce yer tutucu bir boşlukla (`" "`) yazılır; gerçek image'ı tetikleyici yazar. Bu yüzden `oc get rs` çıktısında genellikle biri `0` kopyalı iki ReplicaSet görürsünüz (5.9.1 Not). Gerçek çıktıyı LAB-07-01'de kendiniz göreceksiniz.

**Hangisi ne zaman?** `oc create deployment` ne istediğinizi tam bilen ve tek nesne isteyen kişi içindir; M04'teki bilginizle birebir örtüşür. `oc new-app` hızlı başlangıç içindir: bir image'dan veya Git deposundan dakikalar içinde çalışan bir uygulama kurar. Gerçek projelerde her iki yolun sonunda da YAML dosyaları Git'te tutulur (M29).

> **İpucu:** `oc new-app ... -o yaml` (veya `--dry-run -o yaml`) nesneleri oluşturmadan YAML'ını ekrana yazar. `new-app`'in ne üreteceğini önceden görmek için kullanışlıdır.

#### 5.1.3 `DeploymentConfig`'e tarihsel not

Eski OpenShift belgelerinde, kitaplarda ve forumlarda `DeploymentConfig` (kısaca `dc`, API grubu `apps.openshift.io/v1`) adlı bir nesne görürsünüz. Kubernetes `Deployment`'ı olgunlaşmadan önce OpenShift'in kendi dağıtım nesnesiydi; yaşam döngüsü kancaları ve image tetikleyicileri gibi özellikler sunuyordu.

OpenShift 4.14'ten beri **`DeploymentConfig` kullanımdan kaldırılmış (deprecated)** durumdadır: hâlâ desteklenir ama yeni kurulumlarda önerilmez ve yalnızca güvenlik ve kritik hatalar düzeltilir. 4.22 ve 5.0'da mevcuttur. `oc new-app` varsayılan olarak `Deployment` üretir; `DeploymentConfig` yalnızca açıkça `--as-deployment-config` bayrağı verilirse oluşur. Bu kursta `DeploymentConfig` kullanılmaz. Eski bir belgede `oc rollout latest dc/…` veya `oc rollout undo dc/…` görürseniz, aynı işin Deployment karşılığı bu modülün 5.9 bölümündedir.

### 5.2 OpenShift'te image'lar ve güvenlik varsayılanı

M03'te (LAB-03-06) image'ınızı root olmadan, rastgele bir UID ile çalışacak şekilde hazırlamıştınız. Bunun nedeni şimdi somutlaşıyor.

**Ne olur?** OpenShift, normal bir kullanıcının projesindeki Pod'ları varsayılan olarak `restricted-v2` adlı SCC ile kabul eder (M05). Bu kural:

- Container'ı image'daki `USER` ne olursa olsun, **projeye ayrılmış aralıktan rastgele bir UID** ile çalıştırır (proje annotation'ı `openshift.io/sa.scc.uid-range`, M06). Container'ın birincil grubu `0` (root grubu) olur.
- Root olarak çalışmayı, ayrıcalık yükseltmeyi ve Linux yeteneklerinin (capabilities) çoğunu yasaklar.

**Hangi image "OpenShift'e hazır"dır?** Şu koşulları sağlayan:

1. Root gerektirmez; 1024'ün üstündeki bir portu dinler (genellikle 8080).
2. Yazması gereken dizinler **root grubuna** aittir ve grup yazabilir (`chgrp -R 0 DİZİN && chmod -R g=u DİZİN`). Böylece hangi UID verilirse verilsin, grup `0` olduğu için yazabilir.
3. Kullanıcı adının `/etc/passwd`'de olmasına güvenmez.

Red Hat'in UBI tabanlı image'ları (`ubi10/httpd-24`, `ubi9/python-312` ve S2I builder'ları) ve `hello-web:v3` image'ı (kurs image'ı veya sizin build ettiğiniz) bu koşulları sağlar.

**Hata belirtisi.** Docker Hub'daki birçok popüler image root varsayar. Örneğin resmî `nginx` image'ı 80 portunu dinler ve açılışta `/var/cache/nginx` altına dizin oluşturmaya çalışır. OpenShift'te bu Pod genellikle `CrashLoopBackOff` durumuna düşer ve logda şuna benzer bir satır görürsünüz:

**Örnek çıktı (`oc logs --previous`):**

```text
nginx: [emerg] mkdir() "/var/cache/nginx/client_temp" failed (13: Permission denied)
```

**Doğru çözüm yaklaşımı:** Image'ı düzeltmek veya OpenShift'e hazır bir eşdeğerini seçmek: root grubuna yazma izni, 8080 portu, `USER` satırı (M03). **Yanlış çözüm:** Pod'a daha geniş bir SCC (örneğin `anyuid`) vermek. Bu, cluster-admin yetkisi ister, güvenlik sınırını gevşetir ve sorunu gizler; Sandbox'ta zaten yapılamaz. İstisnai durumlarda bir yöneticinin bilinçli kararıdır (M10, M33).

> **Not:** Bu modülde root isteyen bir image'ı bilerek dağıtıp hatayı görmek isteğe bağlıdır (eğitmen demosu D1 ve LAB-07-01 Challenge). Sistematik `CrashLoopBackOff` teşhisi M08'in konusudur.

### 5.3 Service

M04'ten hatırlatma: **Service**, değişen Pod IP'lerinin önüne sabit bir sanal IP ve DNS adı koyar. Hangi Pod'lara gideceğini **etiket seçicisiyle (selector)** bulur; hazır (Ready) Pod'ların IP'leri `EndpointSlice` nesnesinde listelenir. Cluster içinden `http://SERVİS_ADI:PORT` (aynı proje) veya `http://SERVİS_ADI.PROJE.svc:PORT` (başka proje) ile erişilir.

Bir Deployment'tan Service oluşturmanın en kısa yolu:

```bash
oc expose deployment hello-web --port=8080
oc get service hello-web
oc get endpointslices -l kubernetes.io/service-name=hello-web
```

**Açıklama:**

- `oc expose deployment AD --port=8080`: Deployment'ın Pod seçicisini kopyalayan, 8080 portunu dinleyen ve aynı porta ileten bir `ClusterIP` Service oluşturur. Service'e Deployment'ın etiketlerini verir. (`--target-port` verilmezse hedef port `--port` ile aynıdır.)
- `oc get endpointslices -l kubernetes.io/service-name=AD`: Service'in arkasındaki hazır Pod IP'lerini gösterir. Boşsa Service hiçbir Pod'a gidemiyor demektir: seçici yanlış veya hiçbir Pod hazır değil.

**Service olmadan Route olmaz.** Route bir Pod'a veya Deployment'a değil, **bir Service'e** işaret eder (`spec.to.kind: Service`). Önce Service'i kurarsınız, sonra Route'u.

**Port adları.** Bir Service'in birden çok portu olabilir (ör. `8080` HTTP, `8443` HTTPS). Portlara ad verilir: `oc new-app` portları `8080-tcp` gibi adlandırır; elle yazdığınız YAML'da `http`, `https` gibi anlamlı adlar seçebilirsiniz. Route, hangi porta gideceğini `spec.port.targetPort` alanında **port adıyla veya numarasıyla** belirtir. Service'in tek portu varsa bu alanı boş bırakabilirsiniz; birden çok portu varsa belirtmeniz gerekir.

> **Uyarı — En sık 503 nedeni:** Service'in `targetPort`'u container'ın gerçekten dinlediği portla aynı değilse veya seçici Pod etiketleriyle eşleşmiyorsa Route **503** döner. Teşhis her zaman aynıdır: `oc get endpointslices -l kubernetes.io/service-name=AD` boş mu, port doğru mu?

### 5.4 Route ve istek yolu

#### 5.4.1 Router: kapıdaki görevli

Pod ve Service IP'leri yalnızca cluster'ın içinden erişilebilir. Dışarıdan gelen bir HTTP isteğini içeri alan bileşen **router**'dır. OpenShift'te router, **Ingress Operator**'ın yönettiği, **HAProxy tabanlı** bir Ingress Controller'dır ve `openshift-ingress` projesinde Pod olarak çalışır. Router, cluster'daki bütün `Route` nesnelerini izler ve her biri için HAProxy yapılandırmasına bir kural ekler: "Şu host adıyla gelen istekleri şu Service'in arkasındaki Pod'lara ilet."

> **Not:** Router isteği Service'in sanal IP'sine değil, `EndpointSlice`'taki **Pod IP'lerine doğrudan** gönderir. Bu yüzden Route'un yük dengelemesi (5.10'daki ağırlıklar, oturum yapışkanlığı) router'da yapılır. Router ayarları (Ingress Controller yapılandırması, sharding) cluster-admin işidir ve M14'te anlatılır.

#### 5.4.2 Host adı ve joker DNS

M02'de joker DNS kaydını (`*.apps.ornek.com`) gördünüz. OpenShift kurulumunda cluster'ın uygulama alan adı için böyle bir kayıt oluşturulur ve router'ı gösterir. Bir Route oluştururken host adı vermezseniz OpenShift sizin için şu biçimde bir ad üretir:

```text
<route-adı>-<proje-adı>.<uygulama-alan-adı>
```

Örnekler: ENV-01'de `hello-web-lab07-web.apps-crc.testing`; Sandbox'ta `hello-web-<KULLANICI>-dev.apps.<sandbox-alan-adı>`. Joker kayıt sayesinde bu adı DNS'e kimsenin tek tek eklemesi gerekmez. Cluster'ın uygulama alan adını cluster-admin `oc get ingresses.config/cluster -o jsonpath='{.spec.domain}'` ile görür; normal kullanıcı olarak oluşan Route'un host adına bakmanız yeterlidir.

Kendi alan adınızı (`--hostname=www.ornek.com`) da verebilirsiniz; bu durumda o adın DNS kaydını router'a yönlendirmek ve sertifikasını sağlamak sizin işinizdir. Developer Sandbox'ta özel host adlarının kabul edilip edilmediği **doğrulanmalı** (bölüm 7).

#### 5.4.3 Route oluşturmak

```bash
oc expose service hello-web
oc get route hello-web
oc describe route hello-web
```

**Açıklama:**

- `oc expose service AD`: Service'e TLS'siz (HTTP) bir Route oluşturur. Route'un adı Service'in adıdır ve Service'in etiketlerini taşır. `--hostname` ile host, `--path` ile yol, `--name` ile farklı bir Route adı verebilirsiniz.
- `oc get route`: `HOST/PORT` (adres), `SERVICES` (hedef), `PORT` (hedef port), `TERMINATION` (TLS türü; boşsa TLS yok) sütunlarını gösterir.
- `oc describe route`: Route'un hangi router tarafından kabul edildiğini (`Requested Host … exposed on router default`) ve arkasındaki uç noktaları (`Endpoints`) gösterir.

TLS'li Route oluşturmak için `oc create route` alt komutları kullanılır (5.5):

```bash
oc create route edge AD --service=SERVİS --insecure-policy=Redirect
oc create route passthrough AD --service=SERVİS --port=https
oc create route reencrypt AD --service=SERVİS --port=https
```

`oc create route …` de Route'a hedef Service'in etiketlerini kopyalar.

#### 5.4.4 Route YAML'ının alanları

```yaml
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: hello-web-secure
  labels:
    app: hello-web
spec:
  host: hello-web-secure-lab07-web.apps-crc.testing
  to:
    kind: Service
    name: hello-web
    weight: 100
  port:
    targetPort: 8080
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
```

| Alan | Anlamı |
|---|---|
| `spec.host` | Dış adres. Boş bırakılırsa OpenShift üretir (5.4.2). |
| `spec.to` | Hedef Service (`kind` yalnızca `Service` olabilir) ve ağırlığı (`weight`, 0–256, varsayılan 100). |
| `spec.alternateBackends` | En fazla üç ek Service ve ağırlıkları; trafiği bölmek için (5.10). |
| `spec.port.targetPort` | Service'in hangi portuna gidileceği (ad veya numara). |
| `spec.path` | Yalnızca bu yolla başlayan istekler (ör. `/api`). |
| `spec.tls.termination` | `edge`, `passthrough` veya `reencrypt`; alan yoksa Route düz HTTP'dir. |
| `spec.tls.insecureEdgeTerminationPolicy` | Düz HTTP isteğine ne yapılacağı: `None` (varsayılan), `Allow`, `Redirect`. |
| `spec.tls.certificate`, `key`, `caCertificate` | Router'ın sunacağı özel sertifika (verilmezse varsayılan joker sertifika). |
| `spec.tls.destinationCACertificate` | Re-encrypt'te router'ın Pod sertifikasını doğrulamak için kullanacağı CA (5.5.4). |

#### 5.4.5 Route ve Ingress ilişkisi

M04'te Kubernetes'in standart `Ingress` nesnesini kullandınız. OpenShift `Ingress` nesnelerini de destekler: bir `Ingress` oluşturduğunuzda OpenShift onu okuyup karşılık gelen bir veya daha çok **Route** oluşturur (adı Ingress adı + rastgele sonek). Yani M04'teki Ingress manifest'leriniz OpenShift'te çalışır; arkada yine router ve Route vardır.

Route ise OpenShift'e özgüdür ve Ingress'te standart olmayan özellikleri (passthrough ve re-encrypt TLS, ağırlıklı `alternateBackends`, annotation'larla zaman aşımı ve yük dengeleme ayarları) doğrudan sunar. Bu kursta OpenShift uygulamaları için Route kullanılır. Yeni nesil Gateway API OpenShift'te de vardır; M14'te ele alınır.

#### 5.4.6 İsteğin yolunu izlemek: Pod → Service → Route

Bir Route "çalışmıyor" dendiğinde sorunu bulmanın yolu, isteğin geçtiği halkaları **içten dışa** tek tek doğrulamaktır:

```bash
oc get pods -l app=hello-web -o wide
oc get svc hello-web
oc get endpointslices -l kubernetes.io/service-name=hello-web
oc get route hello-web
```

| Halka | Ne kontrol edilir | Bozuksa belirti |
|---|---|---|
| 1. Pod | `READY 1/1`, `STATUS Running`; Pod IP'si | Route 503 ("Application is not available") |
| 2. Service | Seçici Pod etiketleriyle eşleşiyor mu, `targetPort` doğru mu | `EndpointSlice` boş → 503 |
| 3. `EndpointSlice` | Pod IP'si ve portu listede mi | Liste boş veya yanlış port → 503 |
| 4. Route | Doğru Service'e ve porta mı gidiyor, TLS türü doğru mu | 503, TLS hatası veya yanlış uygulama |
| 5. DNS / router | Host adı router'ın IP'sine çözülüyor mu | `Could not resolve host`, zaman aşımı |

Cluster içinden Service'i doğrudan denemek, sorunun Route'ta mı yoksa daha içeride mi olduğunu ayırır:

```bash
oc run m07-client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --labels=app=m07-client --restart=Never
oc exec m07-client -- curl -s -o /dev/null -w '%{http_code}\n' http://hello-web:8080/
```

**Açıklama:** `oc run` tek bir Pod başlatır; `agnhost` image'ı argümansız çalışınca hiçbir şey yapmadan bekler ve içinde `curl` bulunur (M04, LAB-04-04). `oc exec … -- curl` isteği cluster'ın içinden Service adına gönderir. `-o /dev/null -w '%{http_code}\n'` yalnızca HTTP durum kodunu yazar. `200` geliyorsa Pod ve Service sağlamdır; sorun Route'ta, router'da veya DNS'tedir.

#### 5.4.7 NetworkPolicy'yi okumak

Varsayılan olarak bir projedeki Pod'lar her yerden bağlantı kabul eder. Bir Pod herhangi bir `NetworkPolicy` tarafından seçildiğinde ise yalnızca o politikaların **izin verdiği** bağlantıları kabul eder. Politikalar **toplanır (additive)**: birden çok politika bir Pod'u seçiyorsa, herhangi birinin izin verdiği bağlantı geçer.

OpenShift'te çok kiracılı projelerde tipik düzen şu üç politikadır:

| Politika | İzin verdiği | Neden gerekir |
|---|---|---|
| `allow-same-namespace` | Aynı projedeki Pod'lardan gelen her bağlantı | Uygulamanın parçaları birbirine erişsin |
| `allow-from-openshift-ingress` | Router'ın bulunduğu projeden gelen bağlantılar | **Route çalışsın** |
| `allow-from-openshift-monitoring` | İzleme bileşenlerinden | Metrikler toplansın |

Bu düzende başka bir projedeki Pod sizin Service'inize erişemez, ama Route üzerinden gelen istekler router'dan geçtiği için çalışır. Developer Sandbox'ta projenize bu türden hazır politikalar gelir (M06 5.8.2); listeyi kendiniz okuyun:

```bash
oc get networkpolicy
oc describe networkpolicy allow-from-openshift-ingress
oc auth can-i create networkpolicies
```

**Açıklama:**

- `oc get networkpolicy`: Projedeki politikaları listeler. `POD-SELECTOR` sütunu boşsa (`<none>`) politika projedeki **bütün** Pod'ları seçer.
- `oc describe networkpolicy AD`: "Allowing ingress traffic: From: NamespaceSelector: …" bölümü kimin bağlanabileceğini gösterir. Router politikası, router'ın projesindeki bir namespace etiketini seçer (`network.openshift.io/policy-group: ingress` veya OVN-Kubernetes için önerilen `policy-group.network.openshift.io/ingress: ""`).
- `oc auth can-i create networkpolicies`: Politika oluşturma yetkinizi sorar. OpenShift'te proje `admin`'leri ve `edit` rolündekiler politika oluşturup silebilir (Kubernetes `edit` rolü `networking.k8s.io/networkpolicies` yazma iznini içerir). Sandbox kullanıcısı `edit` + `rbac-edit` rolündedir; bu yüzden RBAC'a göre sonuç `yes` olmalıdır. Sandbox'a özgü ek bir engel olup olmadığı **doğrulanmalı**.

**Router host ağında çalışıyorsa hangi seçici gerekir?** Router'ın Pod'larınıza bağlantısının hangi namespace'ten geliyormuş gibi görüneceği, router'ın nasıl yayınlandığına bağlıdır:

| Router yayınlama stratejisi | Tipik ortam | Trafik hangi namespace'ten geliyormuş gibi görünür? |
|---|---|---|
| `LoadBalancerService` / `NodePortService` | Bulut sağlayıcıdaki cluster'lar (AWS, GCP, Azure); Developer Sandbox | Router'ın projesi `openshift-ingress` (`policy-group.network.openshift.io/ingress` etiketi) |
| `HostNetwork` | Platformu `None` olan kurulumlar (bare metal, **OpenShift Local**) | Node'un kendi ağı; OVN-Kubernetes bunu `openshift-host-network` projesi olarak değerlendirir (`policy-group.network.openshift.io/host-network` etiketi) |

Belgelerdeki `allow-from-openshift-ingress` örneği yalnızca `ingress` etiketini seçer. Router HostNetwork ile çalışıyorsa bu örneğin çalışıp çalışmaması, `openshift-host-network` projesinin `ingress` etiketini de taşıyıp taşımadığına bağlıdır. Etiket yoksa router'ın istekleri reddedilir ve Route **503 veya zaman aşımı** verir; bu durum eski sürümlerde bir hata olarak kaydedilmiştir (OCPBUGS-29299). Güncel sürümlerde router HostNetwork ile çalışırken `openshift-host-network` projesi `ingress` etiketini de alır: kursun OpenShift Local 5.0.0 provasında proje `policy-group.network.openshift.io/host-network=` ile birlikte `policy-group.network.openshift.io/ingress=` etiketini de taşıyordu ve yalnızca `ingress` seçicili politika Route'u bozmadı. Hangi sürümden itibaren böyle olduğu doğrulanmalı. Ingress Operator kendi canary politikasında yine iki seçiciyi birlikte kullanır. **Genel öneri:** Kendi yazdığınız `allow-from-openshift-ingress` politikasında iki `namespaceSelector` maddesini birlikte kullanın; `from` altındaki maddeler "veya" ile bağlandığı için iki router biçimini de kapsar:

```yaml
ingress:
- from:
  - namespaceSelector:
      matchLabels:
        policy-group.network.openshift.io/ingress: ""
  - namespaceSelector:
      matchLabels:
        policy-group.network.openshift.io/host-network: ""
```

**Açıklama:** Birinci madde router projesini (ve etiketi taşıyorsa host ağını), ikinci madde host ağını seçer. İkinci madde güncel sürümlerde fazladan görünebilir ama zarar vermez; etiketin eksik olduğu kurulumlarda Route'u korur. OpenShift Local `platform: none` ile kurulduğu için router HostNetwork kipindedir (provada `kubeadmin` ile `endpointPublishingStrategy.type` → `HostNetwork`); LAB-07-02 Ek-2'deki politika dosyası bu iki maddeli biçimdedir. İki projenin etiketlerini yönetici olarak görmek için: `oc get ns openshift-ingress openshift-host-network --show-labels`.

> **Uyarı:** Sandbox'ta hazır gelen politikaları silmeyin veya değiştirmeyin; Route'unuz veya Console'daki bazı görünümler çalışmaz hale gelebilir. OpenShift 4.22 kendi sistem projelerine de varsayılan politikalar ekler; onlara da dokunulmaz.

LAB-07-02'nin ek adımında politikaları okuyacak, ENV-01'de iki politika ekleyerek başka bir projeden gelen `curl`'ün engellendiğini ama Route'un çalışmaya devam ettiğini göstereceksiniz. NetworkPolicy tasarımı (varsayılan reddetme, mikro segmentasyon) M14'ün konusudur.

### 5.5 Route ve TLS sonlandırma türleri

#### 5.5.1 Dört seçenek

M02'de TLS'in istemci ile sunucu arasında şifreli bir kanal kurduğunu ve sunucunun kimliğini bir sertifikayla kanıtladığını gördünüz. Route'ta asıl soru şudur: **şifreli bağlantı nerede çözülüyor ve istemci kimin sertifikasını görüyor?**

```mermaid
flowchart LR
    subgraph H["Güvensiz (HTTP)"]
        C1["İstemci"] -->|"HTTP"| R1["Router"] -->|"HTTP"| P1["Pod :8080"]
    end
    subgraph E["edge"]
        C2["İstemci"] -->|"HTTPS<br/>router sertifikası"| R2["Router<br/>TLS burada biter"] -->|"HTTP"| P2["Pod :8080"]
    end
    subgraph PT["passthrough"]
        C3["İstemci"] -->|"HTTPS<br/>Pod sertifikası"| R3["Router<br/>içeriği görmez"] -->|"aynı TLS bağlantısı"| P3["Pod :8443"]
    end
    subgraph RE["re-encrypt"]
        C4["İstemci"] -->|"HTTPS<br/>router sertifikası"| R4["Router<br/>çözer, yeniden şifreler"] -->|"HTTPS<br/>Pod sertifikası"| P4["Pod :8443"]
    end
```

| Tür | İstemcinin gördüğü sertifika | Router → Pod | Router içeriği görür mü? | Pod TLS sunmalı mı? | Ne zaman seçilir |
|---|---|---|---|---|---|
| Güvensiz (HTTP) | Yok | HTTP | Evet | Hayır | Yalnızca deneme; üretimde kullanılmaz |
| **edge** | Router'ınki (varsayılan joker veya Route'a verilen özel) | HTTP (cluster içi ağda şifresiz) | Evet | Hayır | **Varsayılan tercih.** Uygulama TLS bilmez; sertifika tek yerde yönetilir |
| **passthrough** | **Pod'unki** | Aynı TLS bağlantısı | Hayır (yalnızca SNI'deki host adını görür) | Evet | Uygulama TLS'i kendisi yönetmeli: istemci sertifikası (mTLS), uçtan uca şifreleme zorunluluğu, HTTP olmayan TLS protokolleri |
| **re-encrypt** | Router'ınki | Yeni bir TLS bağlantısı | Evet | Evet | Uçtan uca şifreleme gerekir ama router'ın HTTP özelliklerini (yol, çerez, başlık) kullanmak da istenir |

#### 5.5.2 Edge ve `insecureEdgeTerminationPolicy`

Edge Route'ta TLS router'da sonlanır; Pod düz HTTP konuşur. Uygulamanızda hiçbir değişiklik gerekmez.

```bash
oc create route edge hello-web-secure --service=hello-web --insecure-policy=Redirect
```

**Açıklama:** `oc create route edge AD` edge TLS'li bir Route oluşturur. `--service` hedef Service'tir. `--cert`, `--key`, `--ca-cert` verilmezse router cluster'ın **varsayılan joker sertifikasını** sunar. `--insecure-policy=Redirect`, `insecureEdgeTerminationPolicy: Redirect` yazar: aynı adrese düz HTTP ile gelen istek HTTPS'e yönlendirilir. Bu ayar verilmezse varsayılan `None`'dır: aynı host'a düz HTTP ile gelen istek bu Route'a hiç eşlenmez ve router'ın "Application is not available" hata sayfasını (`503`) alır; uygulamaya ulaşmaz. Durum kodu canlı provada doğrulanmalı.

**Kural:** Kullanıcıların tarayıcıya yazdığı adreslerde HTTP'yi **Redirect** ile HTTPS'e çevirin. `Allow` yalnızca bilinçli, geçici durumlar içindir.

#### 5.5.3 Passthrough

Router TLS'i çözmez; bağlantıyı olduğu gibi Pod'a geçirir. Hangi Pod'a gideceğini, TLS el sıkışmasının başında istemcinin açıkça gönderdiği **SNI** (Server Name Indication, M02) alanındaki host adından anlar. Pod kendi sertifikasını sunar.

```bash
oc create route passthrough tls-app-passthrough --service=tls-app --port=https
```

**Açıklama:** Route'a sertifika verilmez (`tls` altında yalnızca `termination: passthrough` zorunludur). `--port=https`, Service'in `https` adlı portunu seçer. Passthrough'da `insecureEdgeTerminationPolicy` yalnızca `None` veya `Redirect` olabilir. Router içeriği görmediği için yol tabanlı yönlendirme (`--path`) ve HTTP çerezleri kullanılamaz; yük dengeleme varsayılanı `source`'tur (aynı istemci IP'si aynı Pod'a).

**Dikkat:** İstemci, Pod'un sertifikasını görür. Pod sertifikası Route'un host adı için değil de iç ad (`tls-app.proje.svc`) için üretilmişse tarayıcı ve `curl` "ad uyuşmuyor" uyarısı verir. Gerçek kullanımda Pod'a Route host adına geçerli bir sertifika verilir.

#### 5.5.4 Re-encrypt

Router istemciyle kendi sertifikasıyla TLS konuşur, isteği çözer, sonra Pod'a **yeni bir TLS bağlantısı** açar. Router'ın Pod'un sertifikasına güvenmesi gerekir.

```bash
oc create route reencrypt tls-app-reencrypt --service=tls-app --port=https
```

**Açıklama:** `--dest-ca-cert DOSYA` router'a Pod sertifikasını imzalayan CA'yı verir. Bu bayrak verilmezse `oc` yardım metnine göre varsayılan **Service CA**'dır; Route API belgesine göre de alan boşsa router kendi hedef CA'sını kullanıp sertifikayı Service'in kısa iç adına (`servis.proje.svc`) göre doğrulayabilir. Bu sayede Pod'un sertifikası OpenShift'in ürettiği bir **service serving certificate** ise ek bir şey vermeniz gerekmez.

#### 5.5.5 Service serving certificate: Pod'a kolay sertifika

Passthrough ve re-encrypt için Pod'un bir sertifikası olmalıdır. OpenShift bunu sizin için üretebilir. Service'e şu annotation'ı eklersiniz:

```bash
oc annotate service tls-app service.beta.openshift.io/serving-cert-secret-name=tls-app-cert
```

**Açıklama:** `service-ca` denetleyicisi bu annotation'ı görünce aynı projede `tls-app-cert` adlı bir Secret oluşturur. Secret'ta `tls.crt` ve `tls.key` anahtarları vardır; sertifika yalnızca `tls-app.<proje>.svc` iç adı için geçerlidir ve süresi dolmadan kendiliğinden yenilenir. Pod bu Secret'ı volume olarak bağlayıp sertifikayı kullanır. Service'e ikinci bir annotation (`service.beta.openshift.io/serving-cert-signed-by`) eklenir. Bu annotation'ı normal bir proje kullanıcısının ekleyebilmesi beklenir; Sandbox'ta çalıştığı **doğrulanmalı**.

#### 5.5.6 Varsayılan joker sertifika ve özel sertifika

Edge ve re-encrypt Route'lara sertifika vermezseniz router, Ingress Controller'ın **varsayılan sertifikasını** sunar. Bu sertifika `*.apps.<cluster-alan-adı>` joker adına geçerlidir:

- Yeni kurulmuş bir cluster'da ve OpenShift Local'da Ingress Operator'ın kendi imzaladığı bir sertifikadır; tarayıcı güvenmez (`curl -k` gerekir).
- Kurumsal cluster'larda yönetici bunu kurumun CA'sıyla imzalanmış bir sertifikayla değiştirir.
- Developer Sandbox'ta genel olarak güvenilen bir sertifika kullanılması beklenir (doğrulanmalı).

Kendi alan adınız için özel sertifika vermek (`--cert`, `--key`, `--ca-cert`), sertifikayı bir Secret'tan okumak ve cert-manager ile otomatik yenileme M14'ün konusudur.

#### 5.5.7 Hangi sertifikayı görüyorum? (doğrulama komutu)

```bash
openssl s_client -connect HOST:443 -servername HOST </dev/null 2>/dev/null | openssl x509 -noout -subject -issuer
```

**Açıklama:** `openssl s_client` bir TLS bağlantısı açar; `-servername` SNI'yi gönderir (router hangi Route'a gideceğini buna bakarak anlar). `</dev/null` bağlantıyı hemen kapatır, `2>/dev/null` el sıkışma ayrıntılarını gizler. İkinci `openssl x509` sunulan sertifikanın konusunu (`subject`) ve imzalayanını (`issuer`) yazar. Edge ve re-encrypt'te router'ın joker sertifikasını, passthrough'da Pod'un sertifikasını görmelisiniz. Windows'ta `openssl` yoksa `curl -vk https://HOST/` çıktısındaki sertifika satırlarına bakın veya komutu GCP VM'de çalıştırın.

### 5.6 Hazır image'dan dağıtım

Hazır bir image'dan uygulama kurmanın üç yolu vardır:

| Yol | Komut / menü | Oluşan |
|---|---|---|
| `oc new-app` | `oc new-app REGISTRY/AD:TAG --name=AD` | `ImageStream`, `Deployment`, `Service` |
| `oc create deployment` + `oc expose` | `oc create deployment AD --image=... --port=8080` → `oc expose deployment AD --port=8080` | `Deployment`, `Service` |
| Console | Üst çubukta **+** → **Container images** (Developer görünümünde **+Add** → **Container images**) | `Deployment`, `Service`, isteğe bağlı `Route` (form seçeneğine göre; doğrulanmalı) |

**Image adını tam yazın.** `registry.access.redhat.com/ubi10/httpd-24:10.3` gibi registry'yi, depoyu ve **sürüm tag'ini** içeren tam ad kullanın (M03, tag sabitleme). Kısa adlar (`httpd`) ve `latest` tag'i, image'ın hangi registry'den ve hangi sürümle geleceğini belirsiz bırakır.

**Harici registry'den çekme.** Herkese açık registry'lerden (registry.access.redhat.com, quay.io'daki public depolar, registry.k8s.io) image çekmek için ek bir şey gerekmez. Docker Hub da çalışır, ama anonim çekmeler hız sınırına tabidir; paylaşımlı cluster'larda (Sandbox) bu sınıra takılabilirsiniz (`toomanyrequests` hatası). Kurs bu yüzden Docker Hub image'larından kaçınır.

**Özel registry.** Image özel (private) bir depodaysa OpenShift'in o registry için kimlik bilgisine ihtiyacı vardır: bir pull secret oluşturulur ve servis hesabına bağlanır (`oc create secret docker-registry`, `oc secrets link`). Uygulaması M08 ve M10'dadır; bu modülde yalnızca herkese açık image'lar kullanılır.

### 5.7 Git kaynağından dağıtım: build'ler

#### 5.7.1 Build stratejileri

OpenShift, kaynak koddan image üretmeyi cluster'ın içinde yapabilir. Bunun tarifine **`BuildConfig`**, tarifin her çalıştırılmasına **`Build`** denir. Üç strateji vardır:

| Strateji | Girdi | Ne zaman |
|---|---|---|
| **Source (S2I)** | Kaynak kod + builder image | Kodunuz için hazır bir builder varsa (Python, Node.js, Java, Go, PHP, Ruby, .NET, httpd). Containerfile yazmanız gerekmez |
| **Docker** | Kaynak koddaki bir Containerfile/Dockerfile | Image'ın nasıl kurulacağını kendiniz tam denetlemek istiyorsanız |
| **Custom** | Kendi build image'ınız | Özel ihtiyaçlar; nadiren kullanılır, çoğu zaman yalnızca yöneticiye açıktır |

Pipeline stratejisi (Jenkins) kullanımdan kaldırılmıştır; modern CI/CD için OpenShift Pipelines (Tekton) kullanılır (M28).

#### 5.7.2 S2I nasıl çalışır?

```mermaid
flowchart LR
    SRC["Git deposu<br/>context-dir: applications/notes-app/api"] --> BP["Build Pod'u"]
    BLD["Builder image<br/>openshift/python:3.12-ubi9"] --> BP
    BP -->|"1 kaynağı çek<br/>2 assemble: bağımlılıkları kur<br/>3 yeni image'ı kaydet"| REG["Dahili registry"]
    REG --> IST["ImageStreamTag<br/>notes-api:latest"]
    IST -->|"tetikleyici"| D["Deployment notes-api"]
```

1. Build Pod'u başlar ve Git deposunu (ve varsa `context-dir` alt dizinini) çeker.
2. Builder image'ın içindeki **`assemble`** betiği kaynağı yerine kopyalar ve dile özgü hazırlığı yapar. Python builder'ı için bu, `requirements.txt`'teki paketleri kurmak demektir.
3. Sonuç yeni bir image olarak kaydedilir; çalıştırma komutu builder'ın **`run`** betiğidir (Python builder'ı `gunicorn` yapılandırması bulursa onu çalıştırır).
4. Image cluster'ın **dahili registry**'sine gönderilir ve `BuildConfig`'in çıktısı olan `ImageStreamTag` (ör. `notes-api:latest`) bu yeni image'a işaret eder.
5. Deployment'taki image tetikleyicisi bu değişikliği görür ve yeni image ile bir rollout başlatır.

#### 5.7.3 Git'ten uygulama oluşturmak

```bash
oc new-app python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api
oc logs -f bc/notes-api
```

**Açıklama:**

- `BUILDER~GIT_URL`: `~` işareti "bu Git deposunu bu builder ile derle" demektir. `python:3.12-ubi9`, paylaşımlı `openshift` projesindeki `python` ImageStream'inin `3.12-ubi9` etiketidir. Builder vermezseniz `oc new-app` depodaki dosyalara bakarak dili tahmin etmeye çalışır; kurs, sürümü sabitlemek için builder'ı açıkça yazar.
- `--context-dir=DİZİN`: Deponun kökü yerine bu alt dizinden build eder. Kurs reposu birden çok uygulama içerdiği için gereklidir.
- `--name=AD`: Oluşan bütün nesnelerin (`BuildConfig`, `ImageStream`, `Deployment`, `Service`) adı.
- `oc logs -f bc/AD`: BuildConfig'in son build'inin logunu canlı izler. Build bitince komut kendiliğinden sona erer.

`oc new-app` Git kaynağından şunları oluşturur: uygulama için bir `ImageStream`, bir `BuildConfig` (ve hemen ilk `Build`'i başlatır), image tetikleyicili bir `Deployment` ve bir `Service`. Route oluşturmaz. Builder image'ın kendisi ayrı bir ImageStream olarak kopyalanmaz; `openshift` projesindeki ImageStream'e başvurulur.

> **Not — Kaynak deposu herkese açık olmalı:** Build Pod'u Git deposunu kimlik bilgisi olmadan çeker. Özel (private) bir depodan build için bir kaynak Secret'ı (`--source-secret`) gerekir; bu modülde kurs reposu herkese açıktır.

#### 5.7.4 BuildConfig'in alanları

`oc get bc notes-api -o yaml` çıktısının önemli kısımları:

```yaml
apiVersion: build.openshift.io/v1
kind: BuildConfig
metadata:
  name: notes-api
spec:
  source:
    type: Git
    git:
      uri: https://github.com/hakanbayraktar/openshift.git
    contextDir: applications/notes-app/api
  strategy:
    type: Source
    sourceStrategy:
      from:
        kind: ImageStreamTag
        namespace: openshift
        name: python:3.12-ubi9
  output:
    to:
      kind: ImageStreamTag
      name: notes-api:latest
  triggers:
  - type: GitHub
    github:
      secret: <gizli>
  - type: Generic
    generic:
      secret: <gizli>
  - type: ConfigChange
  - type: ImageChange
```

| Alan | Anlamı |
|---|---|
| `spec.source` | Kaynak nerede: Git adresi, dal (`ref`), alt dizin (`contextDir`) |
| `spec.strategy` | Nasıl: `Source` (S2I) ve builder image'ı, veya `Docker` ve Containerfile yolu |
| `spec.output.to` | Sonuç nereye: genellikle bir `ImageStreamTag` |
| `spec.triggers` | Ne zaman kendiliğinden build başlar: `ConfigChange` (BuildConfig ilk oluşturulduğunda), `ImageChange` (builder image güncellenince), `GitHub`/`Generic` webhook'ları (Git'e push olunca) |

> **Uyarı — YAML'daki sırlar:** `oc new-app`, webhook gizli değerlerini (`secret:`) BuildConfig'in içine yazar. Bu değeri bilen biri build'inizi tetikleyebilir. `oc get bc -o yaml` çıktısını sohbete, issue'ya veya bir Git deposuna yapıştırmayın; `oc describe bc` webhook adresini gizli değer yerine `<secret>` ile gösterir. Değer yine de sızarsa eski tetikleyiciyi kaldırıp yenisini ekleyin: `oc set triggers bc/AD --from-github --remove`, ardından `oc set triggers bc/AD --from-github` (Generic için `--from-webhook`). Yalnızca `--from-github` çalıştırmak **ek** bir tetikleyici ekler; sızan değer geçerli kalır.

#### 5.7.5 Build, build Pod'u ve yeniden build

```bash
oc get builds
oc describe build notes-api-1
oc start-build notes-api --follow
oc cancel-build notes-api-2
```

**Açıklama:**

- `oc get builds`: Build'leri listeler. `STATUS`: `New`, `Pending`, `Running`, `Complete`, `Failed`, `Cancelled`. Build adları `BUILDCONFIG-NUMARA` biçimindedir.
- `oc describe build AD`: Build'in kaynağını (commit), süresini, çıktı image'ını ve event'lerini gösterir. Başarısız bir build'de bakılacak ikinci yerdir (ilki log).
- `oc start-build AD`: Yeni bir build başlatır. `--follow` (`-F`) logu izler; `--wait` (`-w`) build bitene kadar bekler ve başarısızsa sıfırdan farklı çıkış koduyla döner (betiklerde kullanışlı); `--commit=SHA` belirli bir commit'i build eder.
- `oc cancel-build AD`: Çalışan bir build'i durdurur.

Her build bir **build Pod'u** (`notes-api-1-build`) ile yürür. Build bitince Pod `Completed` durumunda kalır, böylece logunu sonradan okuyabilirsiniz. Sandbox'ta build Pod'ları `compute-build` kotasını kullanır (M06 5.8.2).

**Webhook tetikleyicisi (değinme).** Gerçek projelerde Git'e her push'ta build'in kendiliğinden başlaması istenir. `oc describe bc notes-api` çıktısındaki "Webhook GitHub" adresi GitHub deposunun **Settings → Webhooks** sayfasına (**Payload URL** alanına) eklenir. 4.22 belgesine göre (`builds-using-github-webhooks.adoc`) bunun üç koşulu vardır:

1. **Erişim:** GitHub'ın cluster'ın API adresine erişebilmesi gerekir. Sandbox'ta API sunucusu internetten erişilebilir; OpenShift Local'da (dışarıya kapalı) erişilemez, webhook çalışmaz.
2. **Kimliksiz çağrı izni:** GitHub isteği kimlik bilgisi olmadan gönderir. Belge ön koşul olarak `system:unauthenticated` grubunun ilgili projede `system:webhook` rolüne (veya aynı adlı cluster rolüne) erişimi olmasını ister. Proje düzeyinde bu bir RoleBinding'dir, ör. `oc policy add-role-to-group system:webhook system:unauthenticated`. Bu bağlamadan sonra adresteki gizli değer build'i tetiklemeye karşı **tek korumadır**; adresi bilen herkes build başlatabilir. Sandbox kullanıcısının bu bağlamayı oluşturup oluşturamayacağı **doğrulanmalı**.
3. **İçerik türü:** GitHub formunda **Content type** varsayılan `application/x-www-form-urlencoded`'dan `application/json`'a çevrilmelidir.

Bu modülde build'leri `oc start-build` ile elle başlatırsınız; otomatik CI/CD M28'dedir.

#### 5.7.6 Docker stratejisi (kısa)

Kaynakta bir Containerfile varsa image'ı onunla da build edebilirsiniz. Bunun için BuildConfig'in stratejisi `Docker` olur:

```yaml
spec:
  source:
    type: Git
    git:
      uri: https://github.com/hakanbayraktar/openshift.git
    contextDir: applications/notes-app/api
  strategy:
    type: Docker
    dockerStrategy:
      dockerfilePath: Containerfile
  output:
    to:
      kind: ImageStreamTag
      name: notes-api-docker:latest
```

**Açıklama:** `dockerStrategy.dockerfilePath`, `contextDir`'e göre Containerfile'ın yoludur; verilmezse `Dockerfile` adlı dosya aranır. Kısa yol olan `oc new-build GIT_URL --strategy=docker` komutu depoda yalnızca `Dockerfile` adlı dosyayı tanır (`oc` `release-4.22` kaynak kodu); `notes-app/api` dizinindeki dosyanın adı `Containerfile` olduğu için bu komut "No Dockerfile was found" hatası verir. Bu yüzden Docker stratejili BuildConfig'i LAB-07-04'ün challenge'ında YAML ile oluşturacaksınız. Docker stratejisinin Sandbox'ta izinli olduğu **doğrulanmalı**.

### 5.8 ImageStream

#### 5.8.1 ImageStream nedir, ne değildir?

**`ImageStream`, bir registry değildir.** Image'ların kendisini saklamaz; image'lara cluster içinde işaret eden bir **takma ad ve geçmiş** tutar. Bir ImageStream'in her etiketi (`ImageStreamTag`, kısaca istag) belirli bir **image digest'ine** işaret eder ve önceki işaret ettiklerinin listesini saklar.

Neden kullanılır?

- **Kısa ve kararlı ad:** Deployment ve BuildConfig'ler uzun registry adresleri yerine `notes-api:latest` gibi bir ada başvurur.
- **Değişiklik bildirimi:** Bir etiket yeni bir image'a işaret ettiğinde bunu izleyen Deployment ve BuildConfig'ler kendiliğinden güncellenebilir (tetikleyiciler).
- **Geçmiş:** Bir etiketin daha önce hangi digest'lere işaret ettiği görülür; eski bir image'a dönmek kolaylaşır.

Build çıktıları cluster'ın **dahili registry**'sinde (`image-registry.openshift-image-registry.svc:5000/PROJE/AD`) durur; ImageStream bu image'ları gösterir. Bir ImageStream harici bir registry'deki image'ı da izleyebilir (`oc import-image`).

#### 5.8.2 ImageStream'i incelemek

```bash
oc get is
oc describe is notes-api
oc get istag
```

**Açıklama:**

- `oc get is`: ImageStream'leri, dahili registry'deki adreslerini (`IMAGE REPOSITORY`), etiketlerini (`TAGS`) ve son güncellenme zamanını listeler.
- `oc describe is AD`: Her etiketin **şu anki** digest'ini ve altında girintili olarak **önceki** digest'leri gösterir. İkinci build'den sonra `latest` etiketinin altında iki satır görürsünüz.
- `oc get istag`: Etiketleri (`AD:ETİKET`) tek tek listeler.

**Örnek çıktı (`oc describe is notes-api`, iki build'den sonra, kısaltılmış):**

```text
Name:             notes-api
Namespace:        lab07-notes
Image Repository: image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api
Image Lookup:     local=false
Unique Images:    2
Tags:             1

latest
  no spec tag

  * image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api@sha256:9f8e...
      1 minute ago
    image-registry.openshift-image-registry.svc:5000/lab07-notes/notes-api@sha256:4c3b...
      6 minutes ago
```

`*` işaretli satır etiketin şu anki hedefidir.

#### 5.8.3 Etiketleme ve içe aktarma

```bash
oc tag notes-api:latest notes-api:v1
oc tag --source=docker registry.access.redhat.com/ubi10/httpd-24:10.3 httpd-mirror:10.3
oc import-image httpd-mirror:10.3
```

**Açıklama:**

- `oc tag KAYNAK HEDEF`: Hedef etiketi, kaynağın **şu anki** image'ına işaret ettirir. `notes-api:latest` → `notes-api:v1` ile "şu an çalışan sürüme `v1` adını ver" demiş olursunuz; sonra `latest` değişse bile `v1` aynı digest'te kalır. Bu, sürüm disiplininin ImageStream karşılığıdır.
- `oc tag --source=docker HARİCİ_IMAGE HEDEF`: Harici registry'deki bir image'ı bir ImageStreamTag'e bağlar.
- `oc import-image AD:ETİKET`: Harici kaynaktan image bilgilerini yeniden okur (kaynak tarafta etiket yeni bir image'a taşındıysa ImageStream'i günceller). Yeni bir ImageStream'i doğrudan oluşturmak için `oc import-image AD --from=REGISTRY/AD:ETİKET --confirm`.
- Bir etiketi silmek: `oc tag -d notes-api:v1`.

#### 5.8.4 Image değişince otomatik yeniden dağıtım

Kubernetes `Deployment`'ının kendisinde tetikleyici alanı yoktur. OpenShift bunu bir **annotation** ile ekler:

```yaml
metadata:
  annotations:
    image.openshift.io/triggers: '[{"from":{"kind":"ImageStreamTag","name":"notes-api:latest"},"fieldPath":"spec.template.spec.containers[?(@.name==\"notes-api\")].image"}]'
```

Anlamı: "`notes-api:latest` etiketi yeni bir image'a işaret ettiğinde, bu Deployment'taki `notes-api` adlı container'ın image alanını o image ile güncelle." Image alanı değişince Pod şablonu değişir ve normal bir rollout başlar. `oc new-app` bu annotation'ı kendiliğinden ekler. Elle eklemek için:

```bash
oc set triggers deployment/notes-api --from-image=notes-api:latest -c notes-api
oc set triggers deployment/notes-api
```

**Açıklama:** Birinci komut annotation'ı doğru biçimde yazar (`-c` container adıdır). İkinci komut, bayraksız haliyle, mevcut tetikleyicileri tablo olarak gösterir.

> **Uyarı — İki tuzak:**
>
> 1. Tetikleyicisi olan bir Deployment'ta `oc set image` ile image'ı elle değiştirirseniz, tetikleyici bunu ImageStreamTag'in gösterdiği image ile geri yazar; aynı durum `oc rollout undo` ile **farklı image'lı** bir revizyona döndüğünüzde de yaşanır (belge: "OpenShift attempts to update the object by using the image currently associated with the image stream tag"; LAB-07-05 Challenge 1 bunu inceler). Böyle bir değişiklikten önce yalnızca image tetikleyicisini duraklatın: `oc set triggers deployment/AD --from-image=AD:latest -c AD --manual` (geri açmak için aynı komut `--auto` ile).
> 2. `oc set triggers deployment/AD --manual` komutunu `--from-image` **olmadan** çalıştırırsanız `oc` "bütün tetikleyicileri" el kipine alır ve bunun bir parçası olarak Deployment'ın `spec.paused` alanını `true` yapar: Deployment duraklar, hiçbir değişiklik rollout başlatmaz. Çıkış yolu `oc rollout resume deployment/AD`.

### 5.9 Rollout, rollback ve ölçekleme

#### 5.9.1 Revizyonlar ve ReplicaSet'ler

Deployment'ın Pod şablonunda (`spec.template`) her değişiklik — image, ortam değişkeni, etiket, probe — yeni bir **revizyon** ve yeni bir **ReplicaSet** oluşturur. Kopya sayısını (`spec.replicas`) değiştirmek **revizyon oluşturmaz**. Eski ReplicaSet'ler 0 kopyaya indirilip saklanır (varsayılan olarak son 10 tanesi, `spec.revisionHistoryLimit`); geri dönüş bu sayede mümkündür.

```bash
oc get rs -l deployment=notes-api
oc rollout history deployment/notes-api
oc rollout history deployment/notes-api --revision=2
```

**Açıklama:** `oc get rs` ReplicaSet'leri ve kopya sayılarını gösterir; güncel olan dışındakilerin `DESIRED` değeri 0'dır. `oc new-app`, oluşturduğu Deployment'ın Pod seçicisine ve Pod şablonuna `deployment=AD` etiketini koyar (`openshift/oc` `release-4.22`, `app.go`); Deployment'ı başka bir yolla oluşturduysanız `-l app=AD` kullanın. `oc rollout history` revizyonları ve `CHANGE-CAUSE` sütununu listeler; `--revision=N` o revizyonun Pod şablonunu ayrıntılı gösterir.

> **Not — `oc new-app` ve revizyon 1:** `oc new-app`, image tetikleyicisi olan container'ların image alanına geçici olarak tek bir boşluk (`" "`) yazar; tetikleyici gerçek image'ı yazınca alan dolar. Deployment denetleyicisi bu arada yer tutucu şablonla revizyon 1'i ve Pod üretemeyen bir ReplicaSet açar (boşluklu image ile Pod oluşturulamaz; bu ReplicaSet ilk gerçek rollout'tan sonra 0 kopyada kalır). Bu yüzden `oc new-app` ile oluşan bir Deployment'ta ilk gerçek image genellikle **revizyon 2**'dedir. Revizyon numarasını ezberlemeyin; geri dönmeden önce `--revision=N` ile o revizyonun image'ını okuyun (LAB-07-04 Adım 7).

> **İpucu — Değişiklik nedenini yazın:** `CHANGE-CAUSE` sütunu, Deployment'taki `kubernetes.io/change-cause` annotation'ından gelir. Her değişiklikten sonra `oc annotate deployment/notes-api kubernetes.io/change-cause="APP_VERSION=v2" --overwrite` yazarsanız geçmiş okunabilir hale gelir (M04).

#### 5.9.2 Rollout komut ailesi

| Komut | Ne yapar |
|---|---|
| `oc rollout status deployment/AD` | Rollout bitene kadar ilerlemeyi yazar; başarılıysa 0, zaman aşımında hata koduyla döner (`--timeout=60s`) |
| `oc rollout history deployment/AD` | Revizyon listesi |
| `oc rollout undo deployment/AD` | Bir önceki revizyonun Pod şablonuna döner; `--to-revision=N` ile belirli bir revizyona |
| `oc rollout restart deployment/AD` | Şablona zaman damgası annotation'ı ekleyerek bütün Pod'ları kademeli yeniden başlatır (yeni revizyon) |
| `oc rollout pause deployment/AD` | Deployment'ı duraklatır; şablon değişiklikleri birikir ama rollout başlamaz |
| `oc rollout resume deployment/AD` | Duraklatmayı kaldırır; birikmiş değişiklikler **tek** rollout ile uygulanır |
| `oc set image deployment/AD CONTAINER=IMAGE` | Container image'ını değiştirir (yeni revizyon; tetikleyici notu 5.8.4) |
| `oc set env deployment/AD AD=DEĞER` | Ortam değişkeni ekler/değiştirir (yeni revizyon) |

**`oc rollout undo` neyi geri alır?** Bir image etiketini değil, **Pod şablonunun tamamını** önceki revizyondaki haline döndürür: image alanı, ortam değişkenleri, probe'lar birlikte. Geri dönüş de yeni bir revizyon numarası alır (eski revizyon numarası listeden kalkar, en yüksek numaraya taşınır). Image bir etiketle (`:latest`) yazılmışsa ve o etiket bu arada başka bir image'a taşındıysa, "önceki revizyona dönmek" sizi önceki image'a götürmeyebilir. Bu yüzden üretimde image'lar **digest** (`@sha256:…`) veya değişmeyen sürüm tag'iyle yazılır.

#### 5.9.3 Ölçekleme

```bash
oc scale deployment/notes-api --replicas=3
oc get deployment notes-api
oc get endpointslices -l kubernetes.io/service-name=notes-api
```

**Açıklama:** `oc scale` yalnızca `spec.replicas` alanını değiştirir; revizyon oluşturmaz. Yeni Pod'lar hazır olunca Service'in `EndpointSlice`'ına eklenir; router da onlara istek göndermeye başlar. Kopya sayısını Console'daki Topology okları veya YAML ile değiştirmek de aynı alanı değiştirir (M06, Demo D3). Yük arttıkça kopya sayısını kendiliğinden değiştiren `HorizontalPodAutoscaler` M08'dedir.

> **Not — Sandbox:** Kopya sayısını artırmak kotanızı (CPU/bellek istekleri, Pod sayısı) tüketir. Labda 3 kopyadan fazlasına çıkmayın ve işiniz bitince geri indirin.

### 5.10 Dağıtım stratejileri

#### 5.10.1 RollingUpdate (varsayılan)

Pod'lar yeni sürümle **kademeli** değiştirilir: yeni Pod'lar açılır, **hazır (Ready)** oldukça eskileri kapatılır. Bir süre iki sürüm birlikte çalışır; bu yüzden uygulamanın eski ve yeni sürümünün aynı anda çalışmaya uygun olması (N-1 uyumluluğu) gerekir. Hızı iki ayar belirler:

| Ayar | Anlamı | Varsayılan |
|---|---|---|
| `maxSurge` | İstenen kopya sayısının **üstünde** en fazla kaç Pod açılabilir | `25%` |
| `maxUnavailable` | Geçiş sırasında istenen sayının **altına** en fazla kaç Pod düşebilir | `25%` |

**Hesap örneği:** `replicas: 4`, varsayılan ayarlar. `maxSurge = 25% × 4 = 1` (yukarı yuvarlanır) → aynı anda en fazla 5 Pod. `maxUnavailable = 25% × 4 = 1` (aşağı yuvarlanır) → en az 3 Pod hazır kalmalı. `replicas: 2` olsaydı `maxSurge = 0,5 → 1`, `maxUnavailable = 0,5 → 0`: önce bir yeni Pod açılır, hazır olunca bir eski kapanır; hiç kapasite kaybı olmaz.

**Readiness probe'un rolü (M08'e ön bakış).** "Hazır" kararını readiness probe verir. Probe yoksa Kubernetes container başlar başlamaz Pod'u hazır sayar; uygulama henüz istek kabul etmiyorsa kullanıcılar hata görür. Probe varsa (ör. `notes-api`'nin `/readyz` adresi), Pod ancak gerçekten hazır olduğunda Service'e eklenir ve eski Pod ancak o zaman kapatılır. Kesintisiz geçişin ön koşulu budur:

```bash
oc set probe deployment/notes-api --readiness --get-url=http://:8080/readyz
```

**Açıklama:** `oc set probe` OpenShift'e özgü bir kısayoldur; Pod şablonuna HTTP readiness probe ekler (yeni revizyon). `--get-url=http://:8080/readyz` "Pod'un kendi IP'sinde 8080 portuna `/readyz` isteği" demektir. Probe türleri ve ayarları M08'de ayrıntılıdır.

#### 5.10.2 Recreate

Önce **bütün** eski Pod'lar kapatılır, sonra yeni Pod'lar açılır. Arada uygulama **hiç çalışmaz**: kısa bir kesinti kesindir.

**Ne zaman gerekir?**

- Uygulamanın iki sürümü aynı anda çalışamıyorsa (ör. veritabanı şemasını değiştiren bir sürüm).
- Pod'lar tek yazarlı (`ReadWriteOnce`) bir volume'u paylaşıyorsa: eski Pod bırakmadan yeni Pod volume'u bağlayamaz (M08).

```bash
oc patch deployment/notes-blue --type=merge -p '{"spec":{"strategy":{"type":"Recreate","rollingUpdate":null}}}'
```

**Açıklama:** `oc patch --type=merge` yalnızca verilen alanları değiştirir. Stratejiyi `Recreate` yaparken `rollingUpdate` alanının da silinmesi (`null`) gerekir; aksi halde API, "Recreate için rollingUpdate verilemez" diyerek isteği reddeder. Geri almak için `{"spec":{"strategy":{"type":"RollingUpdate"}}}`.

#### 5.10.3 Route tabanlı mavi-yeşil ve kanarya

Deployment stratejileri **tek bir Deployment'ın** Pod'larını değiştirir. Daha fazla denetim için iki sürümü **iki ayrı Deployment ve iki ayrı Service** olarak yan yana çalıştırır, trafiği Route seviyesinde yönlendirirsiniz:

```mermaid
flowchart LR
    U["Kullanıcılar"] --> R["Route notes"]
    R -->|"ağırlık 90"| SB["Service notes-blue"] --> DB["Deployment notes-blue<br/>v1"]
    R -->|"ağırlık 10"| SG["Service notes-green"] --> DG["Deployment notes-green<br/>v2"]
```

- **Mavi-yeşil:** Yeni sürüm (yeşil) hazır olup denendikten sonra Route'un hedefi tek hamlede maviden yeşile çevrilir. Sorun çıkarsa tek hamlede geri çevrilir. Bir süre iki katı kaynak kullanılır.
- **Kanarya:** Trafiğin küçük bir payı (%10) yeni sürüme verilir; hata oranı ve loglar izlenir; sorun yoksa pay kademeli artırılır (%50, %100).
- **A/B testi:** Teknik olarak aynı mekanizmadır; amaç iki sürümün kullanıcı davranışını karşılaştırmaktır.

```bash
oc set route-backends notes notes-blue=90 notes-green=10
oc set route-backends notes
oc set route-backends notes --adjust notes-green=+40%
oc set route-backends notes --equal
```

**Açıklama:**

- `oc set route-backends ROUTE SERVİS=AĞIRLIK ...`: İlk yazılan Service birincil hedef (`spec.to`), diğerleri `spec.alternateBackends` olur. Ağırlıklar **görecelidir**: `90` ve `10` trafiğin %90 ve %10'u demektir. Bir ağırlık 0–256 arasıdır; `0` o Service'e hiç istek gönderilmemesi demektir. En fazla 4 Service (1 birincil + 3 ek).
- Bayraksız `oc set route-backends ROUTE`: Mevcut ağırlıkları ve yüzdeleri tablo olarak gösterir.
- `--adjust SERVİS=+40%`: Tek bir Service'in ağırlığını görece değiştirir.
- `--equal`: Bütün ağırlıkları 100 yapar (eşit dağılım); `--zero` hepsini 0 yapar (bütün istekler 503).

**Yük dengeleme ve çerezler.** Router'ın bir isteği hangi Pod'a göndereceğini seçme yöntemine **yük dengeleme algoritması** (load balancing algorithm) denir ve Route'a `haproxy.router.openshift.io/balance` annotation'ıyla açıkça verilebilir. Annotation yoksa:

| Route'un durumu | Varsayılan algoritma |
|---|---|
| Tek hedefli Route (yalnızca `spec.to`) veya yalnızca biri etkin olan ağırlıklı Route | `random` (passthrough'ta `source`); cluster yöneticisi router genelinde başka bir varsayılan ayarlamış olabilir |
| **Birden çok etkin hedefli** Route (ağırlığı 0'dan büyük **ve** hazır uç noktası olan en az iki Service) | `roundrobin` (passthrough dahil) |

Belgeler (`nw-route-specific-annotations.adoc`) passthrough dışı Route'lar için varsayılanı yalnızca `random` olarak verir; ancak 4.22 router'ının yapılandırma şablonu (`openshift/router` `release-4.22`, `haproxy-config.template`), annotation yoksa ve Route'un birden çok etkin hedefi varsa `roundrobin` yazar. Yani `oc set route-backends` ile iki sürüme trafik böldüğünüzde router zaten **ağırlıklı roundrobin** kullanır; belgelerin ağırlıklı dağılım için önerdiği `balance=roundrobin` annotation'ı bu durumda dağılımı değiştirmez.

Router ayrıca tarayıcıyı aynı Pod'a götürmek için bir **çerez** (cookie) bırakır (oturum yapışkanlığı, M05). `curl` çerez saklamadığı için her istekte yeniden seçim yapılır ve ağırlıklara yakın bir dağılım görürsünüz; tarayıcı ise çerez yüzünden hep aynı sürümde kalabilir. Çerezleri kapatmak için `haproxy.router.openshift.io/disable_cookies=true` annotation'ı vardır. `balance=source` ise aynı istemci IP'sini hep aynı arka uca götürür; tek makineden çalışan bir `curl` döngüsü bu durumda hep aynı sürümü görür.

> **Not:** `oc set route-backends` Deployment'ları ölçeklemez. Trafiğin %90'ını alacak sürümün yeterli kopyası olduğundan emin olun.

## 6. Mimari

### (a) İstek yolu: istemci → DNS → router → Service → Pod

```mermaid
flowchart LR
    subgraph DIS["Cluster dışı"]
        C["İstemci<br/>tarayıcı / curl"]
        DNS["DNS<br/>*.apps.alan-adı → router"]
    end
    subgraph CL["OpenShift cluster"]
        subgraph ING["openshift-ingress"]
            RT["Router (HAProxy)<br/>Route kurallarını okur<br/>TLS: edge / re-encrypt burada"]
        end
        subgraph PRJ["Sizin projeniz"]
            NP["NetworkPolicy<br/>allow-from-openshift-ingress"]
            ROUTE["Route<br/>host, tls, to"]
            SVC["Service<br/>selector, targetPort"]
            EPS["EndpointSlice<br/>hazır Pod IP'leri"]
            P1["Pod v1"]
            P2["Pod v1"]
        end
    end
    C -->|"1 ad çözümleme"| DNS
    C -->|"2 HTTPS isteği (SNI: host)"| RT
    ROUTE -.->|"kural"| RT
    SVC -.-> EPS
    RT -->|"3 doğrudan Pod IP'sine"| P1
    RT --> P2
    NP -.->|"router'dan gelene izin"| P1
```

**Okuma sırası:**

1. İstemci Route'un host adını (`notes-api-lab07-notes.apps…`) DNS'e sorar; joker kayıt router'ın adresini döndürür.
2. İstemci router'a bağlanır. HTTPS'te TLS el sıkışmasındaki SNI alanı host adını taşır; router hangi Route'a gideceğini buradan (HTTP'de `Host` başlığından) anlar. Edge ve re-encrypt'te TLS burada çözülür.
3. Router, Route'un hedef Service'inin `EndpointSlice`'ındaki hazır Pod IP'lerinden birini seçer ve isteği **doğrudan Pod'a** gönderir (re-encrypt'te yeniden şifreleyerek, passthrough'da şifreli bağlantıyı olduğu gibi). Projede NetworkPolicy varsa, router'dan gelen trafiğe izin veren bir politika gerekir.

Bu yolun herhangi bir halkası koptuğunda gördüğünüz belirtiler bölüm 5.4.6 ve 11'deki tablolardadır.

### (b) Build yolu: Git → BuildConfig → build Pod'u → dahili registry/ImageStream → Deployment

```mermaid
flowchart LR
    GIT["Git deposu"] -->|"oc start-build<br/>veya webhook"| BC["BuildConfig<br/>kaynak, strateji, çıktı"]
    BC -->|"oluşturur"| B["Build notes-api-N"]
    B -->|"çalıştırır"| BP["Build Pod'u<br/>(builder image + kaynak)"]
    BP -->|"push"| REG[("Dahili registry<br/>image-registry.openshift-image-registry.svc:5000")]
    REG --> IS["ImageStream notes-api<br/>latest → sha256:..."]
    IS -->|"image.openshift.io/triggers"| D["Deployment notes-api"]
    D -->|"yeni revizyon"| RS["ReplicaSet"] --> P["Pod'lar"]
```

**Okuma:** `oc start-build` (veya bir webhook) BuildConfig'ten yeni bir `Build` nesnesi oluşturur. Build, builder image ile kaynağı birleştiren bir Pod'da çalışır ve sonucu dahili registry'ye gönderir. ImageStream etiketi yeni digest'e taşınır; Deployment'taki tetikleyici image alanını günceller ve yeni bir revizyon (ReplicaSet) ile rollout başlar.

## 7. Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu

| Yapılandırma | Durum | Kaynak / not |
|---|---|---|
| `Deployment` (`apps/v1`) ile uygulama dağıtımı | Önerilen | `oc new-app` varsayılanı |
| `DeploymentConfig` (`apps.openshift.io/v1`) | Deprecated (4.14'ten beri); 4.22 ve 5.0'da mevcut | Yalnızca güvenlik ve kritik hatalar düzeltilir; yeni uygulamada kullanılmaz |
| Pipeline build stratejisi (Jenkins) | Deprecated | `oc new-app --strategy` yardım metni; yerine OpenShift Pipelines (M28) |
| Cluster Samples Operator (katalog ve builder ImageStream'leri) | Deprecated (4.21, 4.22, 5.0'da mevcut) | M06 bölüm 7; `openshift/python` ImageStream'i bu Operator'dan gelir |
| Route `alternateBackends` | Desteklenir; en fazla 3 ek Service, ağırlık 0–256 | Route API başvurusu |
| Passthrough Route'ta `insecureEdgeTerminationPolicy: Allow` | Desteklenmez | Yalnızca `None` veya `Redirect` |
| Root gerektiren image'ı `anyuid` SCC ile çalıştırma | Önerilmez; cluster-admin ister; Sandbox'ta yapılamaz | Doğru yol image'ı düzeltmek (5.2) |
| Docker Hub'dan anonim çekme | Çalışır ama hız sınırlı | Paylaşımlı cluster'da `toomanyrequests` riski |
| OpenShift Local'ın bulut VM'inde iç içe sanallaştırmayla çalışması | **Desteklenmez / deneysel** | Kursun GCP yolu bilinçli bir deneysel tercihtir (ENV-01) |

### Developer Sandbox kısıtları (bu modülü etkileyen)

| Konu | Beklenen | Durum |
|---|---|---|
| S2I build | Çalışır; `compute-build` kotası (istek 3 CPU / 14 GiB, limit 20 CPU / 14 GiB; şablonda eşzamanlı build **sayısı** sınırı yok, kota kaynak bazlı) | Şablondan (`ns_dev.yaml`); canlı kota değerleri doğrulanmalı |
| Docker stratejili build | Bilinmiyor | Doğrulanmalı |
| `openshift/python:3.12-ubi9` builder ImageStreamTag | Bulunması beklenir | Doğrulanmalı (`oc get istag python:3.12-ubi9 -n openshift`) |
| Route sayısı | En fazla 30 (şablondaki nesne kotası) | M06 5.8.2 |
| Özel host adı (`--hostname`) | Kısıtlanmış olabilir | Doğrulanmalı |
| Passthrough ve re-encrypt Route | İzinli olması beklenir | Doğrulanmalı |
| Service serving certificate annotation'ı | Çalışması beklenir | Doğrulanmalı |
| NetworkPolicy oluşturma (`edit` + `rbac-edit`) | RBAC'a göre izinli (`edit` rolü NetworkPolicy yazma iznini içerir) | Sandbox'a özgü ek engel doğrulanmalı (`oc auth can-i create networkpolicies`) |
| GitHub webhook | API sunucusu internetten erişilebilir; ama `system:unauthenticated` → `system:webhook` bağlaması gerekir (5.7.5) | Bağlamanın Sandbox'ta oluşturulabilmesi doğrulanmalı |
| Route'un erişilebilirliği | **İnternetten herkes erişebilir** | Bölüm 9 uyarısı |
| 12 saatlik boşta bekletme | Pod'lar durdurulur; Deployment `0/0` görünür | M06 |

> **Not — Sandbox'ta yapılamayan bir adımda:** Lablardaki "doğrulanmalı" işaretli adımlar Sandbox'ta reddedilirse hata mesajını (`Forbidden`, kota) M06 5.8.6'ya göre okuyun, `field-notes.md`'ye yazın ve aynı adımı ENV-01'de yapın.

### 4.22 ile 5.0 arasında bu modülü etkileyen farklar

| Konu | 4.22 | 5.0 |
|---|---|---|
| `oc new-app`, `oc create route edge/passthrough/reencrypt`, `oc expose`, `oc set route-backends`, `oc set triggers`, `oc set probe` | `release-4.22` kaynak kodu | `release-5.0`'da aynı dosyalar birebir aynı |
| Passthrough Route, ağırlık yönetimi, Deployment image tetikleyicisi, service serving certificate belgeleri | `enterprise-4.22` | `enterprise-5.0`'da aynı modüller birebir aynı |
| `openshift/python` ImageStream etiketleri | `3.6-ubi8`, `3.9-ubi8`, `3.11-ubi8`, `3.12-ubi8`, `3.9-ubi9`, `3.11-ubi9`, `3.12-ubi9`, `3.12-minimal-ubi9`, `3.12-minimal-ubi10`, `latest` | `3.11-*` ve `3.12-ubi8` etiketleri yok; **`3.12-ubi9` iki sürümde de var** (kurs bu yüzden onu kullanır) |
| `latest` etiketinin gösterdiği | `3.12-ubi8` | `3.12-ubi9` |
| Kubernetes sürümü | 1.35 | 1.36 |

Bu modüldeki lablar iki sürümde de aynı adımlarla yapılır. Kullanılan API'ler (`apps/v1` `Deployment`, `v1` `Service`, `route.openshift.io/v1` `Route`, `build.openshift.io/v1` `BuildConfig`, `image.openshift.io/v1` `ImageStream`, `networking.k8s.io/v1` `NetworkPolicy`) iki sürümde de geçerlidir.

## 8. Uygulamalı Çalışma

| Lab | Başlık | Süre | Tür | Ortam | Yetki |
|---|---|---|---|---|---|
| [`LAB-07-01`](labs/LAB-07-01-deploy-from-image.md) | Hazır Image'dan Dağıtım ve Service | 35 dk | rehberli | ENV-00, ENV-01 | developer |
| [`LAB-07-02`](labs/LAB-07-02-expose-with-route.md) | Route ile Dışarıya Açma (+ NetworkPolicy ek adımı) | 35 dk (+10 dk ek adım) | rehberli | ENV-00, ENV-01 | developer |
| [`LAB-07-03`](labs/LAB-07-03-route-tls-termination.md) | Route TLS Sonlandırma Türleri | 30 dk | rehberli | ENV-00 (doğrulanmalı), ENV-01 | developer |
| [`LAB-07-04`](labs/LAB-07-04-build-from-git-s2i.md) | Git Kaynağından Build: S2I, BuildConfig, ImageStream | 45 dk | rehberli | ENV-00, ENV-01 | developer |
| [`LAB-07-05`](labs/LAB-07-05-rollout-rollback-scale.md) | Rollout, Rollback ve Ölçekleme | 35 dk | rehberli | ENV-00, ENV-01 | developer |
| [`LAB-07-06`](labs/LAB-07-06-deployment-strategies.md) | Dağıtım Stratejileri: Rolling, Recreate, Mavi-Yeşil | 30 dk | rehberli | ENV-00, ENV-01 | developer |
| [`LAB-07-07`](labs/LAB-07-07-canary-release-challenge.md) | Challenge: Kanarya Yayını ve Geri Dönüş | 30 dk | challenge | ENV-00, ENV-01 | developer |

**Sıra:** 5.1–5.3 ve 5.6'dan sonra LAB-07-01; 5.4'ten sonra LAB-07-02; 5.5'ten sonra LAB-07-03; 5.7–5.8'den sonra LAB-07-04; 5.9'dan sonra LAB-07-05; 5.10'dan sonra LAB-07-06; bölüm 6, 11 ve 12'den sonra LAB-07-07 ve mini proje.

**Bağımlılıklar:** LAB-07-02 ve 03, LAB-07-01'deki `hello-web` uygulamasını kullanır. LAB-07-05, 06 ve 07, LAB-07-04'te build edilen `notes-api` image'ını kullanır. Her labın "Ön Koşullar" bölümünde, önceki labı yapmadıysanız uygulamanızı birkaç komutla kuran bir **hızlı kurulum** bloğu vardır.

**Öğrenci başına ortam:** Kendi Sandbox projesi veya kendi OpenShift Local'ı. Paylaşımlı cluster gerekmez.

**Ön kontrol:** M06'nın salt okunur ön kontrol betiği bu modülde de kullanılabilir: `bash scripts/m06/preflight.sh` (giriş, cluster, kullanıcı, proje, sürüm farkı).

## 9. Günlük Operasyon, Güvenlik, Performans, Yüksek Erişilebilirlik, Yedekleme

### Günlük operasyon

- **Sürüm tag'i disiplini:** Image'ları `latest` ile değil, sürüm tag'iyle veya digest ile dağıtın. ImageStream'de çalışan sürüme `oc tag notes-api:latest notes-api:v1` ile kalıcı bir ad verin. Geri dönüşün güvenilirliği buna bağlıdır (5.9.2).
- **Değişiklik nedeni:** Her rollout'tan sonra `kubernetes.io/change-cause` annotation'ı yazın; `oc rollout history` okunabilir olsun.
- **Önce `rollout status`:** Bir değişiklikten sonra "bitti" demeden önce `oc rollout status deployment/AD --timeout=120s` ile rollout'un gerçekten bittiğini doğrulayın.
- **Build geçmişi:** Eski `Build` nesneleri ve `Completed` build Pod'ları birikir. BuildConfig'in `successfulBuildsHistoryLimit` ve `failedBuildsHistoryLimit` alanları bunu sınırlar: BuildConfig oluşturulurken bu alanlar verilmezse son 5 başarılı ve son 5 başarısız build saklanır (`openshift/api` `release-4.22`, `build/v1/types.go`); Sandbox'ta kota için eski build'leri `oc delete build AD` ile silebilirsiniz.

### Güvenlik

> **Uyarı — Sandbox'taki Route'unuz internete açıktır:** Developer Sandbox'ta oluşturduğunuz her Route'un adresi, adresi bilen **herkes** tarafından açılabilir. Route'la açtığınız uygulamada kişisel veri, parola, token veya müşteri verisi bulunmasın. Lab bitince Route'ları silin. ENV-01'deki Route'lar yalnızca VM'in içinden erişilebilir.

- **TLS varsayılan olsun:** Kullanıcıya açık her Route en az `edge` + `Redirect` olmalıdır. Güvensiz (HTTP) Route yalnızca denemelik.
- **Root olmayan image:** Image'ı OpenShift'in güvenlik varsayılanına göre hazırlayın (5.2); SCC gevşetmeyi çözüm olarak kullanmayın.
- **Build loglarında sır yok:** Build loglarını herkes okuyabilir (projede `view` yetkisi olan herkes). `--build-env` ile parola vermeyin; S2I build'lerine gereken sırlar için build Secret'ları kullanılır (M08). Uygulamanın kendisi de açılışta yapılandırmasını loglarken parolaları gizlemelidir (`notes-api` veritabanı adresini parolasız yazar).
- **BuildConfig'teki webhook sırları:** `oc new-app`'in oluşturduğu BuildConfig webhook gizli değerlerini içerir (5.7.4); YAML'ı paylaşmayın. Sızarsa `--remove` ile kaldırıp yeniden ekleyin (5.7.4 Uyarı). Kalıcı düzende gizli değeri bir Secret'ta (`WebHookSecretKey` anahtarı) tutup BuildConfig'te `secretReference` ile başvurun (`builds-webhook-triggers.adoc`).
- **NetworkPolicy:** Projenize başka projelerden erişilmesini istemiyorsanız `allow-same-namespace` + `allow-from-openshift-ingress` düzenini kullanın (5.4.7). `allow-from-openshift-ingress`'te router projesi (`policy-group.network.openshift.io/ingress`) **ve** host ağı (`policy-group.network.openshift.io/host-network`) seçicilerini birlikte yazın: router HostNetwork ile çalışıyorsa (OpenShift Local, bare metal) ve `openshift-host-network` projesi `ingress` etiketini taşımıyorsa yalnızca birincisi Route'u bozar (5.4.7; OpenShift Local 5.0.0'da etiket vardı, LAB-07-02 Ek-2). Ayrıntılı tasarım M14.

### Performans

Bu modülde uygulanmaz. Tek not: `maxSurge` rollout'u hızlandırır ama geçici olarak fazladan kaynak (ve Sandbox kotası) kullanır; `maxUnavailable` kaynak harcamaz ama kapasiteyi düşürür.

### Yüksek erişilebilirlik

Bu modülde yalnızca **kopya sayısı** düzeyinde ele alınır: tek kopyalı bir uygulama, Pod yeniden başlarken veya Recreate stratejisinde kesintiye uğrar; en az iki kopya ve readiness probe kesintisiz rollout'un ön koşuludur. Pod'ların farklı node'lara dağıtılması, `PodDisruptionBudget` ve çok node'lu HA M10 ve M30'dadır.

### Yedekleme

Bu modülde uygulanmaz. Uygulamanızın tarifini (Deployment, Service, Route YAML'ları) bir Git deposunda saklamak, bu modül düzeyindeki "yedek"tir (M29).

## 10. Otomasyon

Bu modülde her adım **elle** yapılır: `oc new-app`, `oc start-build`, `oc rollout`, `oc set route-backends`. Önce elle öğrenmek, otomasyonun ne yaptığını anlamanın ön koşuludur.

Aynı akışın otomatik karşılığı ileride şöyle kurulur: Git'e her push'ta bir **pipeline** (OpenShift Pipelines / Tekton, M28) kodu test eder, image'ı build eder, tag'ler ve dağıtır; **GitOps** (Argo CD, M29) ise Deployment, Service ve Route YAML'larının Git'teki halini cluster'a sürekli uygular ve geri dönüşü bir Git `revert`'üne indirger. Kanarya geçişlerini metriklere bakarak kendiliğinden yapan araçlar (Argo Rollouts gibi) da bu temelin üstüne kurulur.

## 11. Sık Karşılaşılan Sorunlar ve Sorun Giderme

**Genel teşhis sırası:** `oc get` (durum) → `oc describe` (event'ler) → `oc logs` (uygulama veya build logu) → `oc get events --sort-by=.lastTimestamp`. Route sorunlarında isteğin yolunu içten dışa izleyin (5.4.6).

| Belirti | Olası neden | Teşhis komutu | Çözüm |
|---|---|---|---|
| Build `Failed`, logda `fatal: unable to access` / `repository not found` | Git adresi yanlış, depo özel veya cluster'dan GitHub'a erişim yok | `oc logs bc/AD`; `oc describe build AD-N` | Adresi düzeltin; depo herkese açık mı? Özel depo için `--source-secret` (M08) |
| Build `Failed`, logda `requirements.txt` veya derleme hatası | Kaynak builder ile uyumsuz (yanlış dil/sürüm, yanlış `--context-dir`) | `oc logs bc/AD` (son satırlar) | `--context-dir`'i ve builder etiketini kontrol edin |
| `oc new-app` → `unable to locate any images in image streams … "python:3.12-ubi9"` | Builder ImageStreamTag o cluster'da yok | `oc get istag -n openshift \| grep python` | Builder image'ını doğrudan verin: `oc new-app registry.access.redhat.com/ubi9/python-312:9.9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api` (`applications/notes-app/README.md` 7.1); durumu `field-notes.md`'ye yazın |
| Build `New`/`Pending` uzun süre | Kota dolu (Sandbox `compute-build`) veya node kapasitesi | `oc describe build AD-N`; `oc describe quota` | Eski build Pod'larını ve kullanılmayan uygulamaları silin |
| Pod `ImagePullBackOff` / `ErrImagePull` | Image adı/tag'i yanlış, depo özel, registry'ye erişim yok, Docker Hub hız sınırı | `oc describe pod AD` (Events) | Tam adı ve tag'i düzeltin; depoyu public yapın veya pull secret (M08) |
| Pod `CrashLoopBackOff`, logda `Permission denied` | Image root varsayıyor (port <1024 veya root'a ait dizine yazma) | `oc logs --previous POD` | OpenShift'e hazır image kullanın (5.2); SCC gevşetmeyin |
| Route "Application is not available" sayfası (503) | Hazır Pod yok; Service seçicisi eşleşmiyor; Route yanlış Service'e gidiyor | `oc get pods`; `oc get endpointslices -l kubernetes.io/service-name=AD`; `oc describe route AD` | Pod'u ayağa kaldırın; seçici/etiket ve Route hedefini düzeltin |
| Pod `Running` ama Route 503 veya 502 | Service `targetPort` container portuyla uyuşmuyor; uygulama yanlış portu dinliyor; readiness başarısız | `oc get svc AD -o yaml`; `oc exec m07-client -- curl -s http://AD:PORT/` | Portu düzeltin; readiness probe yolunu kontrol edin |
| Edge Route'ta HTTP isteği 503 "Application is not available" | `insecureEdgeTerminationPolicy` `None`: HTTP isteği Route'a eşlenmez | `oc get route AD -o jsonpath='{.spec.tls}'` | `https://` kullanın veya `Redirect` ayarlayın |
| NetworkPolicy ekledikten sonra Route 503/zaman aşımı | Router HostNetwork ile çalışıyor, politika yalnızca `ingress` etiketini seçiyor ve `openshift-host-network` bu etiketi taşımıyor; ya da etiket adı/değeri yanlış yazıldı | `oc get networkpolicy -o yaml`; `oc get ingresscontroller default -n openshift-ingress-operator -o jsonpath='{.status.endpointPublishingStrategy.type}'` (yönetici) | `policy-group.network.openshift.io/host-network` seçicisini ekleyin (5.4.7) |
| Edge Route'u TLS konuşan Pod'a açınca 502/503 | Pod HTTPS bekliyor, router HTTP gönderiyor | `oc describe route`; Service portu | Re-encrypt veya passthrough kullanın |
| Passthrough'da tarayıcı sertifika uyarısı | Pod sertifikası Route host adı için değil | `openssl s_client … \| openssl x509 -noout -subject` | Beklenen (lab); gerçekte Route adına sertifika |
| `oc rollout status` bitmiyor ("Waiting for deployment … rollout to finish: 1 old replicas are pending termination") | Yeni Pod'lar hazır olmuyor (`CrashLoopBackOff`, readiness, `ImagePullBackOff`, kota) | `oc get pods`; `oc describe pod`; `oc logs --previous` | Nedeni düzeltin veya `oc rollout undo deployment/AD` |
| `oc rollout undo` sonrası beklenmeyen image | Tetikleyici, ImageStreamTag'in gösterdiği image'ı geri yazdı | `oc set triggers deployment/AD`; `oc rollout history` | Tetikleyiciyi duraklatıp geri dönün (5.8.4) |
| Değişiklik yaptım, rollout başlamadı | Deployment duraklatılmış (`spec.paused: true`) | `oc get deployment AD -o jsonpath='{.spec.paused}'` | `oc rollout resume deployment/AD` |
| `oc set route-backends` sonrası hep aynı sürüm | Tarayıcı çerezi yapışkanlığı | `curl` ile deneyin | `curl` döngüsü kullanın; gerekirse `disable_cookies` annotation'ı |
| `curl: (6) Could not resolve host` (ENV-01) | Route adı VM'de çözülmüyor | `getent hosts HOST` | `curl --resolve "HOST:443:127.0.0.1" …` veya `curl --connect-to ::127.0.0.1: …` (lablardaki `CURL_OPTS`) |
| `curl: (60) SSL certificate problem` (ENV-01) | Kendinden imzalı router sertifikası | — | Lab ortamında `-k` |
| `exceeded quota` | Sandbox kotası dolu | `oc describe quota`; `oc get appliedclusterresourcequota` | Eski lab nesnelerini silin |

## 12. Gerçek Hayat Senaryosu

**"Cuma akşamı yayımlanan sürüm hatalı: kesintisiz geri dönün ve nedenini bulun."**

Bir e-ticaret şirketinin sipariş API'si OpenShift'te üç kopyayla çalışıyor. Cuma akşamı 19:00'da bir geliştirici yeni sürümü build edip yayımladı. 19:10'da müşteri hizmetleri "bazı kullanıcılar sipariş verirken hata alıyor" diyor. Nöbetçi sizsiniz. Bu modülde öğrendiklerinizle:

1. **Durumu görün (1 dk):** `oc rollout status deployment/orders --timeout=10s` — rollout bitti mi, takıldı mı? `oc get pods -l deployment=orders` — kaç Pod hangi ReplicaSet'ten, hazır mı, yeniden başlıyor mu?
2. **Önce kanamayı durdurun (2 dk):** `oc rollout history deployment/orders` ile son iyi revizyonu bulun ve `oc rollout undo deployment/orders` (gerekirse `--to-revision=N`). Yeni Pod'lar hazır oldukça eskiler kapanır; RollingUpdate + readiness probe sayesinde kullanıcı kesinti görmez. Image tetikleyicisi varsa önce onu duraklatın (5.8.4), yoksa tetikleyici hatalı image'ı geri yazabilir.
3. **Geri döndüğünüzü kanıtlayın:** Bir terminalde `curl` döngüsüyle sürüm uç noktasını izleyin; bütün yanıtların eski sürümü gösterdiğini görün. `oc get endpointslices -l kubernetes.io/service-name=orders` ile endpoint sayısının kopya sayısıyla eşleştiğini doğrulayın.
4. **Nedeni bulun (sakin kafayla):** Hatalı revizyonun Pod şablonuna bakın: `oc rollout history deployment/orders --revision=N`. Hangi image, hangi ortam değişkeni değişti? Hatalı Pod'lardan kalan varsa `oc logs --previous`; build'in kendisinde sorun varsa `oc logs build/orders-N`. Değişikliği yapan commit'i `oc describe build orders-N` çıktısındaki commit numarasından bulun.
5. **Bir dahaki sefere:** Yeni sürümü doğrudan değil, Route ağırlıklarıyla **kanarya** olarak yayımlayın: önce %10, hata oranı normalse %50, sonra %100. Böylece hatalı sürüm yalnızca kullanıcıların %10'unu ve birkaç dakikayı etkiler; geri dönüş tek komuttur: `oc set route-backends orders orders-stable=100 orders-canary=0`.

Bu senaryonun küçük bir provası LAB-07-05 (geri dönüş) ve LAB-07-07'dir (kanarya ve hatalı v3).

## 13. Mini Proje

### "notes-api'yi yayına alın: build, TLS, kanarya ve geri dönüş notu"

Bu mini proje kurs bitirme projesi CAP-01'in ilk parçasıdır.

**Görev:**

1. Kurs reposunu kendi GitHub hesabınıza **çatallayın (fork)**. `notes-app` API'sini **kendi deponuzdan** S2I ile build edin (`--context-dir=applications/notes-app/api`).
2. Uygulamayı **edge TLS** ve **Redirect** ile bir Route üzerinden yayımlayın; HTTP isteğinin HTTPS'e yönlendiğini gösterin.
3. Çalışan sürüme ImageStream'de `v1` etiketini verin.
4. Kendi deponuzda küçük bir kod değişikliği yapın: `applications/notes-app/api/notes_api/__init__.py` içindeki `DEFAULT_APP_VERSION = "v1"` değerini `"v2"` yapın, commit edip gönderin.
5. v2'yi **ayrı bir Deployment ve Service** olarak build edip **kanarya** ile devreye alın: %10 → %50 → %100. Her adımda `curl` döngüsüyle dağılımı kanıtlayın.
6. Geri dönüşü bir kez gerçekten uygulayın (ör. %100 v2'den %100 v1'e) ve tekrar v2'ye geçin.
7. Kısa bir **dağıtım notu** yazın.

**Dağıtım notu şunları içerir:**

- Kullandığınız komutlar (sırasıyla) ve her birinin ne işe yaradığı.
- Route adresi (Sandbox'taysanız adresi yazabilirsiniz; kişisel veri içermediğinden emin olun) ve TLS türü.
- Sürümler: hangi digest `v1`, hangisi `v2` (`oc describe is`).
- Kanarya adımlarının her biri için `curl` dağılım sayımı (ör. `90 v1 / 10 v2`).
- **Geri dönüş adımı:** tek komut olarak ve gerçekten uyguladığınızın kanıtı.
- Karşılaştığınız bir sorun ve nasıl teşhis ettiğiniz.

**Teslim:** Bir Markdown dosyası. Token, parola, `oc get bc -o yaml` çıktısı (webhook sırları) ve kubeconfig içeriği **bulunmaz**.

**Değerlendirme:** `instructor/rubric.md` (çalışırlık, TLS, sürümleme, geri dönüş kanıtı, notların açıklığı).

**Temizlik:** Mini projeyi bitirdikten sonra LAB-07-07'nin temizlik adımlarını uygulayın; CAP-01'e devam edecekseniz fork'unuzu silmeyin.

## 14. Değerlendirme

- **Quiz:** `quiz.md` (hazırlanacak; 13–15 soru, odak: `new-app` neler üretir; TLS türü seçimi senaryoları ve sertifikanın nerede olduğu; BuildConfig/Build/ImageStream eşleştirme ve S2I adımlarını sıralama; rollout komut tamamlama ve revizyon mantığı; strateji seçimi ve `maxSurge`/`maxUnavailable` hesabı; 503 veren Route için kök neden ve build logu yorumlama).
- **Hızlı not sayfası:** `cheatsheet.md` (hazırlanacak).
- **Challenge lab:** [`LAB-07-07`](labs/LAB-07-07-canary-release-challenge.md).
- **Mülakat soruları (Seviye 1):** "`oc new-app` bir Git adresinden hangi nesneleri oluşturur?"; "Edge, passthrough ve re-encrypt arasındaki fark nedir; istemci hangi sertifikayı görür?"; "ImageStream bir registry midir?"; "`oc rollout undo` neyi geri alır?"; "Route 503 döndürüyor, Pod `Running`. İlk üç kontrolünüz nedir?"; "RollingUpdate'te kesintisizliği ne sağlar?"; "Mavi-yeşil ile kanarya arasındaki fark nedir?"

## 15. Kaynaklar

Doğrulama tarihi: **2026-12-08**. docs.redhat.com otomatik erişimde HTTP 403 döndürdüğü için OpenShift belge içerikleri, belgelerin kaynak deposu olan `openshift/openshift-docs`'un `enterprise-4.22` dalından okundu (aşağıda yol verilen dosyalar). İşaretli olanlar `enterprise-5.0` dalıyla da karşılaştırıldı ve birebir aynı bulundu.

**Deployment, strateji, rollout**

- `Deployment` / `DeploymentConfig` karşılaştırması ve kullanımdan kaldırma notu: `modules/deployments-comparing-deploymentconfigs.adoc`, `snippets/deployment-config-deprecated.adoc`
- Rolling ve Recreate stratejileri (`maxSurge`/`maxUnavailable` varsayılanları %25, ne zaman Recreate): `modules/deployments-rolling-strategy.adoc`, `modules/deployments-recreate-strategy.adoc`
- Geri dönüş: `modules/deployments-rolling-back.adoc`; ölçekleme: `modules/deployments-scaling-manually.adoc`
- Mavi-yeşil, kanarya, A/B: `modules/deployments-blue-green.adoc`, `modules/deployments-canary-deployments.adoc`, `modules/deployments-ab-testing-lb.adoc`
- `oc set route-backends` (ağırlıklar, `--adjust`, `--equal`, `--zero`, `roundrobin` önerisi, belgelenen varsayılan `random`/`source`): `modules/deployments-ab-testing-lb-cli.adoc` (5.0 ile aynı)
- Birden çok etkin hedefli Route'ta annotation yoksa `roundrobin` yazılması: <https://github.com/openshift/router/blob/release-4.22/images/router/haproxy/conf/haproxy-config.template> (`balance` satırı, `ActiveServiceUnits`); etkin hedef hesabı (yalnızca uç noktası olan ve ağırlığı 0'dan büyük Service'ler): <https://github.com/openshift/router/blob/release-4.22/pkg/router/template/router.go> (`calculateServiceWeights`)
- `oc rollout` alt komutları: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/rollout/rollout.go>
- `oc set probe` bayrakları: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/probe.go> (5.0 ile aynı)

**Route ve router**

- Router'ın HAProxy tabanlı Ingress Controller olması, Ingress Operator: `modules/nw-ne-openshift-ingress.adoc`
- HTTP Route, `host` alanı, uygulama alan adı komutu: `modules/nw-creating-a-route.adoc`
- Edge, re-encrypt, passthrough: `networking/ingress_load_balancing/routes/securing-routes.adoc`, `modules/nw-ingress-creating-an-edge-route-with-a-custom-certificate.adoc`, `modules/nw-ingress-creating-a-reencrypt-route-with-a-custom-certificate.adoc`, `modules/nw-ingress-creating-a-passthrough-route.adoc` (5.0 ile aynı)
- Ingress'ten Route oluşturulması, varsayılan sertifikayla edge: `modules/nw-ingress-creating-a-route-via-an-ingress.adoc`, `modules/nw-ingress-edge-route-default-certificate.adoc`
- Route annotation'ları (`balance`, `disable_cookies`): `modules/nw-route-specific-annotations.adoc`
- Route API alanları (`alternateBackends` en fazla 3, `weight` 0–256 varsayılan 100, `insecureEdgeTerminationPolicy` varsayılanı `None`, `destinationCACertificate` boşken davranış): `rest_api/network_apis/route-route-openshift-io-v1.adoc`
- `oc create route edge/passthrough/reencrypt` bayrakları (`--dest-ca-cert` varsayılanının Service CA olması): <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/create/routeedge.go>, `routepassthrough.go`, `routereenecrypt.go` (dosya adı kaynakta bu yazımla); Route'un Service etiketlerini kopyalaması: `pkg/cli/create/route/route.go` (5.0 ile aynı)
- `oc expose` (Route'un Service etiketlerini kullanması, `--hostname`, `--path`): <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/expose/expose.go> (5.0 ile aynı)

**TLS sertifikaları**

- Service serving certificate (annotation, `tls.crt`/`tls.key`, `<servis>.<proje>.svc` geçerliliği, otomatik yenileme): `modules/customize-certificates-add-service-serving.adoc` (5.0 ile aynı), `modules/customize-certificates-understanding-service-serving.adoc`

**NetworkPolicy**

- Politika toplanabilirliği, `allow-from-router` örneği, `policy-group.network.openshift.io/ingress` etiketi, 4.22'de sistem projelerindeki varsayılan politikalar: `modules/nw-networkpolicy-about.adoc`
- Çok kiracılı düzen (`allow-from-openshift-ingress`, `allow-same-namespace`, `allow-from-openshift-monitoring`): `modules/nw-networkpolicy-multitenant-isolation.adoc`; görüntüleme: `modules/nw-networkpolicy-view-cli.adoc`
- Host ağı trafiği için `openshift-host-network` namespace'i ve `policy-group.network.openshift.io/host-network` etiketi: <https://github.com/openshift/cluster-network-operator/blob/release-4.22/bindata/network/ovn-kubernetes/common/openshift-host-network-ns.yaml>
- HostNetwork router'da `openshift-host-network` projesine `ingress` politika grubu etiketinin eklenmemesi hatası: <https://issues.redhat.com/browse/OCPBUGS-29299> — 2026-12-10 (düzeltmenin hangi sürümlere girdiği doğrulanmadı)
- Platform `None`'da router'ın varsayılan yayınlama stratejisinin HostNetwork olması: <https://github.com/openshift/cluster-ingress-operator/blob/release-4.22/pkg/operator/controller/ingress/controller.go> (`computeEffectivePublishingStrategy`); Ingress Operator canary politikasının iki seçicisi: <https://github.com/openshift/cluster-ingress-operator/blob/release-4.22/pkg/manifests/assets/canary/networkpolicy-allow.yaml>; OpenShift Local kurulumunun `platform: none` olması: <https://github.com/crc-org/snc/blob/master/install-config.yaml>
- Sandbox projesindeki hazır politikalar: <https://github.com/codeready-toolchain/host-operator/blob/master/deploy/templates/nstemplatetiers/base1ns/ns_dev.yaml>

**Build ve ImageStream**

- `oc new-app` (örnek, `--context-dir`, `--strategy`, `--as-deployment-config`, `-l`): `modules/cli-using-cli-new-app.adoc`; <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/newapp/newapp.go> (5.0 ile aynı)
- `oc new-app`'in Deployment'a `image.openshift.io/triggers` eklemesi ve BuildConfig tetikleyicileri (webhook sırlarının BuildConfig içinde üretilmesi): <https://github.com/openshift/oc/blob/release-4.22/pkg/helpers/newapp/app/app.go>
- `Route`, `BuildConfig`, `Build` ve `ImageStream`'in `all` kategorisinde olması (`oc get/delete all` kapsamı): <https://github.com/openshift/openshift-apiserver/blob/release-4.22/pkg/route/apiserver/registry/route/etcd/etcd.go> ve `pkg/build/…`, `pkg/image/…` altındaki aynı adlı dosyalar
- Docker stratejisinde `dockerfilePath`: `modules/builds-strategy-dockerfile-path.adoc`
- `oc new-build --strategy=docker`'ın yalnızca `Dockerfile` adını tanıması: <https://github.com/openshift/oc/blob/release-4.22/pkg/helpers/newapp/dockerfile/finder.go>, `pkg/helpers/newapp/cmd/resolve.go` ("No Dockerfile was found" hatası)
- S2I ve build stratejileri: `modules/builds-source-to-image.adoc`, `modules/builds-strategy-s2i-build.adoc`; build başlatma: `modules/builds-basic-start-build.adoc`; webhook: `modules/builds-webhook-triggers.adoc`, GitHub webhook ön koşulları (`system:unauthenticated` → `system:webhook`, `application/json`): `modules/builds-using-github-webhooks.adoc`; `oc set triggers --from-github`'ın mevcut tetikleyiciye ekleme yapması, `--remove` ile kaldırması: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/triggers.go>
- `oc start-build` bayrakları (`--follow`, `--wait`, `--commit`): <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/startbuild/startbuild.go>
- Deployment'ta image tetikleyicisi (annotation biçimi, `oc set triggers`): `modules/images-triggering-updates-imagestream-changes-kubernetes-about.adoc`, `modules/images-triggering-updates-imagestream-changes-kubernetes-cli.adoc` (5.0 ile aynı); `--manual`'ın `spec.paused`'u değiştirmesi: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/triggers.go>
- ImageStream kullanımı, etiketleme, içe aktarma: `modules/images-imagestream-use.adoc`, `modules/images-tag.adoc`, `modules/images-imagestream-import.adoc`; `oc tag` ve `oc import-image` örnekleri: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/tag/tag.go>, <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/importimage/importimage.go>
- `openshift/python` ImageStream etiketleri: <https://github.com/openshift/cluster-samples-operator/blob/release-4.22/assets/operator/ocp-x86_64/python/imagestreams/python-rhel.json>, aynı dosya `release-5.0` dalında

**Test image'ı ve örnek uygulamalar**

- `agnhost netexec` (`--http-port`, `--tls-cert-file`, `--tls-private-key-file`, `/hostname`), sürüm 2.68.0: <https://github.com/kubernetes/kubernetes/blob/master/test/images/agnhost/netexec/netexec.go>, `test/images/agnhost/VERSION`
- `applications/hello-web/README.md`, `applications/notes-app/api/` (bu repo); kurs image'ı `ghcr.io/hakanbayraktar/hello-web:v3`, `applications/hello-web/Containerfile.v3`'ten `.github/workflows/publish-hello-web.yml` ile build edilir (`linux/amd64`, `linux/arm64`)
- `curl --connect-to` (boş alanların "her ad / her port" anlamı): <https://curl.se/docs/manpage.html#--connect-to>
- `oc set route-backends`'in bayraksız kullanımda hedef listesini yeniden yazması ve `--adjust` hesabı: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/routebackends.go>
- BuildConfig build geçmişi varsayılanları (son 5 başarılı / 5 başarısız): <https://github.com/openshift/api/blob/release-4.22/build/v1/types.go>

**Ortam**

- Route adlarının VM'de çözülmesi ve SOCKS tüneli: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md), Faz G.5 ve Faz I
- Sandbox kotaları: M06 bölüm 5.8 ve oradaki kaynaklar

## 16. Kabul Kriterleri ve Doğrulama Durumu

- [ ] LAB-07-01…07, ENV-01'de (GCP RHEL 10.3 VM, OpenShift Local 2.64.0 / OpenShift 4.22.14 veya 2.65.0 / 5.0.0) sahibi tarafından çalıştırıldı; gerçek çıktılar temizlenerek `evidence/` altına kaydedildi
- [ ] Aynı lablar ENV-00'da denendi; Sandbox'ta build, passthrough/re-encrypt, service serving certificate, özel host adı ve NetworkPolicy yetkisi sonuçları `field-notes.md`'ye yazıldı
- [x] `hello-web:v3` için herkese açık kurs image adresi belirlendi: `ghcr.io/hakanbayraktar/hello-web:v3` (anonim manifest isteği `200`, 2026-12-08); Sandbox ve OpenShift Local'dan çekilmesi canlı provada doğrulanacak
- [ ] "Doğrulanmalı" maddeleri (`instructor/field-notes.md` listesi) kapatıldı
- [ ] Slayt taslağı, quiz ve hızlı not sayfası üretildi
- [x] Teknik inceleme ve dil incelemesi yapıldı (2026-12-08)
- **VM provası (2026-12-10, OpenShift Local 5.0.0, ENV-01):** LAB-07-01…06 geçti, LAB-07-07 kısmen (Görev 5 port adı tuzağı bulundu, metne uyarı eklendi). Gerçek çıktılar lab metinlerinde ve görüntülerde; özet [`evidence/README.md`](evidence/README.md). Sahibinin kendi çalıştırması (ilk madde) bundan ayrıdır ve hâlâ açıktır.
- **Durum:** `DOCUMENTED`

## 17. Resmî Doküman Eşlemesi

OpenShift 4.22 belge kitaplarından bu modülün kapsadığı bölümler. Kitap ve bölüm adları belgelerin kaynak deposundaki dosya yollarından çıkarılmıştır; docs.redhat.com adresleri otomatik olarak açılamadı.

| Kitap | Bölüm | Bu modülde | Derinlik |
|---|---|---|---|
| Building applications | Creating applications → Creating applications by using the CLI (`oc new-app`) | 5.1.2, 5.6, 5.7.3, LAB-07-01, LAB-07-04 | Lab |
| Building applications | Deployments → Understanding Deployment and DeploymentConfig objects | 5.1.2, 5.1.3 | Kavram |
| Building applications | Deployments → Managing deployment processes (rollout, rollback, scale) | 5.9, LAB-07-05 | Lab |
| Building applications | Deployments → Using deployment strategies (Rolling, Recreate) | 5.10.1–5.10.2, LAB-07-06 | Lab |
| Building applications | Deployments → Using route-based deployment strategies (blue-green, A/B, canary) | 5.10.3, LAB-07-06, LAB-07-07 | Lab |
| Images | Managing image streams; Tagging images; Using image streams with Kubernetes resources (triggers) | 5.8, LAB-07-04 | Lab |
| Builds using BuildConfig | Understanding builds; Build strategies (Source-to-Image, Docker); Basic build operations; Triggering builds (webhook) | 5.7, LAB-07-04 | Lab (webhook: değinme) |
| Networking | Ingress and load balancing → Routes → Creating basic routes; Securing routes (edge, passthrough, re-encrypt) | 5.4, 5.5, LAB-07-02, LAB-07-03 | Lab |
| Networking | Route-specific annotations (balance, disable_cookies) | 5.10.3 | Tanışma |
| Networking | Ingress Operator | 5.4.1 | Kavram (ayrıntı M14) |
| Networking | Network security → Network policy (about, viewing, multitenant isolation) | 5.4.7, LAB-07-02 ek adımı | Okuma + gözlem (ayrıntı M14) |
| Security and compliance | Configuring certificates → Securing service traffic using service serving certificate secrets | 5.5.5, LAB-07-03 | Lab |
| API reference | Route [route.openshift.io/v1], BuildConfig [build.openshift.io/v1], ImageStream [image.openshift.io/v1] | 5.4.4, 5.7.4 | Başvuru |
| Tutorials | Deploying an application by using the CLI | 5.6, 5.7 | Okuma önerisi |
