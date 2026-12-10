# M10 — OpenShift Yönetimi

Bu ders notu, M09'da yapısını incelediğiniz cluster'ı **birden çok ekibin güvenle paylaştığı bir platforma** dönüştürmeyi anlatır. Modül iki bloktan oluşur. **Blok A (Kiracı Yönetimi)** bu dosyada yazılıdır: kim (kullanıcı, grup, ServiceAccount) → ne yapabilir (RBAC) → Pod hangi ayrıcalıkla çalışır (SCC, PSA) → ne kadar tüketebilir (kota, `LimitRange`) → nereye yerleşir (zamanlama) → bunların hepsi yeni projede hazır gelir (proje şablonu). Blok A'nın çıktısı "Namespace-as-a-Service v1"dir. **Blok B (Platform Servisleri)** bu dosyanın sonunda ayrı bir bölüm olarak yazılacaktır (bölüm 18).

> **Seviye:** Seviye 2 — Orta / Yönetici · **Süre (Blok A):** ~8,5 saat (teori 180 dk + lab 330 dk; Operator yayılım beklemeleri ve molalar ayrıca, ölçülmedi). Önerilen düzen: iki ders günü (gün 1: bölüm 5.1–5.10 + LAB-10-01…04; gün 2: 5.11–5.15 + LAB-10-05…08) · **Durum:** DOCUMENTED
> **Uyumlu ortamlar:** `ENV-01 (GCP VM)` OpenShift Local (kursun ana ortamı: GCP'deki RHEL VM `crc-host`; **deneysel — desteklenmiyor**) · `ENV-01 (yerel)` · `ENV-00` Developer Sandbox yalnızca okuma adımları için (LAB-10-01 Bölüm A, LAB-10-03 ve LAB-10-05'in okuma kısımları) · `ENV-07` yalnızca çok node'lu Pod yerleşimi için kayıtlı kanıt (M18'de kurulur)
> **Gerekli yetki:** `kubeadmin` (cluster-admin). Yetki modelleri lab kullanıcılarının kimliğine bürünerek (`--as`, `--as-group`) ve gerçek girişle sınanır. Developer Sandbox'ta cluster-admin olmadığı için bu bloğun çoğu Sandbox'ta yapılamaz.
> **Ön koşul modüller:** M09 (istek yolu: kimlik doğrulama → yetkilendirme → admission; `ClusterOperator` okuma), M06 (`oc auth can-i`, proje rolleri `admin`/`edit`/`view`, Sandbox kotası), M08 (kota aşımı hatası, istek/sınır, Secret), M04 (ServiceAccount, Deployment, Job), M07 (rastgele UID, NetworkPolicy okuma)

> **Not — Doğrulama ve bakım:** Komutlar, alan adları ve kavramlar OpenShift 4.22 ve 5.0 belgelerinin kaynak deposundan (`openshift/openshift-docs`, `enterprise-4.22` ve `enterprise-5.0` dalları), `openshift/oc`, `openshift/openshift-apiserver`, `crc-org/snc`, `crc-org/crc` kaynak kodundan ve Kubernetes `release-1.35` kaynak kodu ile kubernetes.io'dan **2026-12-10** tarihinde doğrulandı. Bu ders notundaki komut çıktıları "Örnek çıktı"dır. LAB-10-01 … LAB-10-05 kursun GCP VM'inde (OpenShift Local 5.0.0, 2026-12-10) prova edildi; o lablardaki "Gerçek çıktı" blokları ve terminal görüntüleri bu provadandır ve ders notundaki ilgili açıklamalar provaya göre düzeltildi (özet: `evidence/README.md`). LAB-10-06 … LAB-10-08 henüz prova edilmedi. Doğrulanamayan maddeler **"doğrulanmalı"** diye işaretlidir ve `instructor/field-notes.md` listesindedir.

> **Uyarı — Parolalar ve token'lar:** Bu blokta HTPasswd kullanıcıları, erişim token'ları ve ServiceAccount token'larıyla çalışırsınız. Parola hiçbir dosyaya, nota veya komut satırı argümanına yazılmaz; token ekrana basılmaz; `kubeadmin` parolası hiçbir adımda gösterilmez. `evidence/` altına parola dosyası, token, kubeconfig veya `-v=8` çıktısı **girmez**.

## İçindekiler

1. [Genel Bakış](#1-genel-bakış)
2. [Öğrenme Hedefleri](#2-öğrenme-hedefleri)
3. [Ön Koşullar](#3-ön-koşullar)
4. [Terimler](#4-terimler)
5. [Konu Anlatımı](#5-konu-anlatımı)
   - 5.1 Kiracı yönetimi zinciri ve en az yetki · 5.2 Yönetici gözüyle `oc` · 5.3 Kimlik modeli · 5.4 HTPasswd kimlik sağlayıcısı · 5.5 RBAC modeli ve varsayılan roller · 5.6 RBAC'ı işletmek · 5.7 En az yetki uygulaması · 5.8 ServiceAccount ve token · 5.9 Security context ve SCC · 5.10 Pod Security Admission'a giriş · 5.11 `ResourceQuota` ve `LimitRange` · 5.12 `ClusterResourceQuota` · 5.13 Self-servis: proje şablonu · 5.14 Pod yerleşimi · 5.15 OpenShift Local'a özgü durumlar ve 4.22 ile 5.0
6. [Mimari](#6-mimari)
7. [Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu](#7-desteklenen--desteklenmeyen-yapılandırmalar-ve-sürüm-uyumu)
8. [Uygulamalı Çalışma](#8-uygulamalı-çalışma)
9. [Günlük Operasyon ve Güvenlik](#9-günlük-operasyon-ve-güvenlik)
10. [Otomasyon](#10-otomasyon)
11. [Sık Karşılaşılan Sorunlar ve Sorun Giderme](#11-sık-karşılaşılan-sorunlar-ve-sorun-giderme)
12. [Gerçek Hayat Senaryosu](#12-gerçek-hayat-senaryosu)
13. [Mini Proje](#13-mini-proje)
14. [Değerlendirme](#14-değerlendirme)
15. [Kaynaklar](#15-kaynaklar)
16. [Kabul Kriterleri ve Doğrulama Durumu](#16-kabul-kriterleri-ve-doğrulama-durumu)
17. [Resmî Doküman Eşlemesi](#17-resmî-doküman-eşlemesi)
18. [Blok B — Platform Servisleri](#18-blok-b--platform-servisleri)

---

## 1. Genel Bakış

Seviye 1'de OpenShift'i size verilmiş bir projenin içinden kullandınız: kotanız, rolünüz ve ağ kurallarınız birisi tarafından önceden ayarlanmıştı (M06'da Developer Sandbox'ta bunu okudunuz). M09'da aynı cluster'ın içini bir yönetici gözüyle incelediniz ama hiçbir şeyi değiştirmediniz. Bu blokta **o "birisi" sizsiniz**: Sandbox'taki hazır kotayı, rolü ve sınırları siz tasarlar, kurar ve kanıtlarsınız.

Bir cluster'ı paylaşan her ekip bir **kiracıdır (tenant)**. Kiracı yönetiminin amacı, ekiplerin birbirinin işini bozmadan, kendi işlerini platform ekibini beklemeden yapabilmesidir. Bunun dayanağı **en az yetki (least privilege)** ilkesidir: her kimlik, işini yapmaya **yetecek kadar** yetki taşır; fazlasını değil.

Blok A'nın soruları ve onları yanıtlayan araçlar:

| Soru | Araç | Bölüm | Lab |
|---|---|---|---|
| Kim? | `User`, `Identity`, `Group`, HTPasswd, ServiceAccount | 5.3, 5.4, 5.8 | LAB-10-02, LAB-10-04 |
| API'de ne yapabilir? | RBAC: `Role`, `ClusterRole`, `RoleBinding`, `ClusterRoleBinding` | 5.5–5.7 | LAB-10-03 |
| Pod'u node'da ne yapabilir? | `securityContext`, SCC, Pod Security Admission | 5.9, 5.10 | LAB-10-04 |
| Ne kadar tüketebilir? | `ResourceQuota`, `LimitRange`, `ClusterResourceQuota` | 5.11, 5.12 | LAB-10-05 |
| Nereye yerleşir? | `nodeSelector`, taint, affinity, `PriorityClass`, PDB | 5.14 | LAB-10-07 |
| Yeni proje bunlarla hazır doğar mı? | Proje şablonu, `self-provisioner` | 5.13 | LAB-10-06 |
| Hepsi birlikte çalışıyor mu? | Namespace-as-a-Service tasarımı | 12, 13 | LAB-10-08 |

Bu işlerin hepsini yaparken kullanacağınız ortak dil `oc`'dir: yönetici, çıktıyı biçimlendirmeyi (rapor üretmek) ve başkasının gözünden bakmayı (kimliğe bürünme) bilmelidir (5.2, LAB-10-01).

## 2. Öğrenme Hedefleri

Bu bloğun sonunda katılımcı:

- **H1** — `oc` çıktısını `jsonpath` ve `custom-columns` ile **biçimlendirir**; `oc adm`, `oc patch` ve kimliğe bürünme (`--as`, `--as-group`) ile yönetim işlemlerini **yürütür** ve **doğrular**.
- **H2** — HTPasswd kimlik sağlayıcısını **yapılandırır**; kullanıcı, kimlik (identity) ve grup nesnelerinin ilişkisini **açıklar**; grup **oluşturur**.
- **H3** — `Role`, `ClusterRole`, `RoleBinding`, `ClusterRoleBinding` ile **en az yetkili** erişim modeli **kurar**; varsayılan rolleri (`cluster-admin`, `admin`, `edit`, `view`, `basic-user`, `self-provisioner`) **karşılaştırır**; özel rol **yazar**.
- **H4** — Bir rol matrisini `oc auth can-i`, `oc adm policy who-can` ve kimliğe bürünme ile **kanıtlar**; fazla yetkiyi **tespit edip geri alır**.
- **H5** — ServiceAccount **oluşturur**, ona rol **bağlar** (rol bağlaması kurar), kısa ömürlü token **üretir** ve bir iş yükünün API'ye kendi kimliğiyle erişimini **doğrular**.
- **H6** — SCC'lerin Pod kabulündeki rolünü ve Pod Security Admission ile ilişkisini **açıklar**; root isteyen bir iş yükü için "image'ı düzelt / SA'ya dar SCC ver" seçeneklerini **gerekçelendirir** ve seçileni **uygular**.
- **H7** — `ResourceQuota`, `LimitRange` ve `ClusterResourceQuota` **yapılandırır**; kota aşımı nedeniyle oluşmayan Pod'u **teşhis eder**.
- **H8** — Proje şablonu ile yeni projelerin kota, sınır, rol bağlaması ve varsayılan NetworkPolicy ile hazır gelmesini **sağlar**; `self-provisioner` yetkisini **sınırlar**.
- **H9** — Pod yerleşimini `nodeSelector`, taint/toleration, affinity/anti-affinity, topology spread, `PriorityClass` ve `PodDisruptionBudget` ile **yönetir**; `Pending` kalan Pod'un zamanlama nedenini **teşhis eder**.
- **H10** — Çok kiracılı bir proje modelini (kim, hangi rol, hangi sınır) **tasarlar** ve uçtan uca **sınar**.

### Hedef izlenebilirlik tablosu

| Hedef | Ders notu | Lab | Değerlendirme | Mini proje |
|---|---|---|---|---|
| H1 | 5.2 | LAB-10-01 | `jsonpath` tamamlama; `--as` neyi sınar | Kabul çıktıları |
| H2 | 5.3, 5.4 | LAB-10-02 | User/Identity/Group eşleştirme; HTPasswd adım sıralama | Onboarding/offboarding |
| H3 | 5.5–5.7 | LAB-10-03, LAB-10-08 | Role mü ClusterRole mü; Role YAML okuma | Rol YAML'ları |
| H4 | 5.6, 5.7 | LAB-10-03, LAB-10-08 | `Forbidden` iletisinden eksik kural; fazla yetki avı | Yetki matrisi kanıtı |
| H5 | 5.8 | LAB-10-04 | Token türleri; Pod içinden 403 | CI ServiceAccount'u |
| H6 | 5.9, 5.10 | LAB-10-04 | SCC seçimi; "neden `anyuid` değil"; PSA uyarısı | Bilinen açıklar |
| H7 | 5.11, 5.12 | LAB-10-05 | Kota + LimitRange hesabı; Pod'suz Deployment | Kota profilleri |
| H8 | 5.13 | LAB-10-06 | Şablon hangi projeleri etkiler | Proje şablonu |
| H9 | 5.14 | LAB-10-07 | `FailedScheduling` yorumu; PDB hesabı | — |
| H10 | 1, 12 | LAB-10-08 | Kısa tasarım sorusu | Tamamı |

## 3. Ön Koşullar

- **Bilgi:** M09'daki istek yolu (kimlik doğrulama → yetkilendirme → admission → etcd) ve `oc get co` okuma; M06'daki `oc login`, proje, `oc auth can-i`, `admin`/`edit`/`view` rolleri; M08'deki kaynak istekleri/sınırları ve kota aşımı iletisi; M04'teki ServiceAccount ve Deployment; M07'deki rastgele UID ve NetworkPolicy okuma.
- **Ortam:** Çalışan bir OpenShift Local cluster'ı ve `kubeadmin` girişi ([`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md)). Cluster temiz olmalı ve `oc get co` kararlı görünmeli.
- **Araçlar:** Cluster sürümüyle eşleşen `oc` (`eval $(crc oc-env)`); `crc-host`'ta `htpasswd` aracı (`httpd-tools` paketi; RHEL'de `sudo dnf install httpd-tools` — ders öncesi hazırlık, M01'deki paket kurulumu). `curl` ve `openssl` RHEL'de hazır gelir. `jq` isteğe bağlıdır; hiçbir adım ona bağlı değildir.
- **Hesap/abonelik:** Ücretsiz Red Hat hesabı ve pull secret. Bu blok ücretli bir abonelik başlatmanızı istemez.

> **Uyarı — Maliyet:** `crc-host` VM'i çalıştığı sürece ücretlenir. Her çalışma oturumunun sonunda `crc stop` çalıştırın ve VM'i durdurun (ENV-01 H.2). Bu modül fiyat vermez.

### 3.1 Ortamınız

| Ortam | Bu blokta ne yapılır | Neden |
|---|---|---|
| `ENV-01 (GCP VM)` — OpenShift Local 5.0.0 (2.65.0) veya 4.22.14 (2.64.0) | Bütün lablar | `kubeadmin` cluster-admin'dir; kimlik sağlayıcı, cluster rolleri, şablon ve node etiketleri değiştirilebilir |
| `ENV-01 (yerel)` | Bütün lablar | Aynı |
| `ENV-00` Developer Sandbox | LAB-10-01 Bölüm A; LAB-10-03 ve LAB-10-05'in okuma adımları | Kendi projenizdeki rol bağlamalarını, kotayı ve `LimitRange`'i okuyabilirsiniz; kullanıcı, grup, cluster rolü, `--as` yoktur |
| `ENV-07` (çok node) | Kayıtlı kanıt: taint, topology spread, preemption | Tek node'da bu davranışlar görülemez veya güvenle üretilemez |

**Öğrenci başına ortam:** Her öğrenci kendi OpenShift Local instance'ında cluster-admin'dir. LAB-10-02, LAB-10-04'ün SCC kısmı, LAB-10-06 ve LAB-10-08 cluster genelini değiştirir; paylaşımlı bir cluster'da bunların cluster genelindeki adımları eğitmen demosu olur ve öğrenciler yalnızca kendilerine atanmış projede çalışır (her labdaki "Paylaşımlı sınıf varyantı" bölümü).

### 3.2 Sürümler

Kaynak: `versions.yaml`.

| | OpenShift 4.22 hattı | OpenShift 5.0 hattı |
|---|---|---|
| OpenShift Local | 2.64.0 → OpenShift 4.22.14 | 2.65.0 → OpenShift 5.0.0 |
| Kubernetes (alt sürüm) | 1.35 | 1.36 |

Bu bloğun konularında iki sürüm arasında belgede doğrulanmış bir davranış farkı bulunmadı (5.15).

## 4. Terimler

Daha önce geçen terimler (`ResourceQuota`, `LimitRange`, `ClusterResourceQuota`, `Role`/`RoleBinding`, RBAC, `ServiceAccount`, SCC, `self-provisioner`, `NetworkPolicy`, `admin`/`edit`/`view`, kabul denetimi, erişim token'ı, OAuth sunucusu) `docs/glossary.md` sözlüğündedir. Bu blokta yeni olan terimler:

| Terim | Açıklama |
|---|---|
| kiracı (tenant) | Cluster'ı paylaşan bir ekip veya müşteri; genellikle bir veya birkaç proje, bir grup ve bir kota ile temsil edilir. |
| en az yetki (least privilege) | Her kimliğin işini yapmaya yetecek kadar, fazlası olmayan yetki taşıması ilkesi. |
| kimlik sağlayıcı (identity provider, IdP) | Kullanıcının kim olduğunu doğrulayan dış veya yerleşik kaynak: HTPasswd, LDAP, OpenID Connect … OpenShift'te `OAuth` cluster kaynağında tanımlanır. |
| `User` / `Identity` / `Group` | OpenShift'in kullanıcı kaydı / bir kullanıcının belirli bir kimlik sağlayıcıdaki karşılığı (`<sağlayıcı>:<ad>`) / kullanıcı adlarından oluşan liste. Üçü de cluster kapsamlıdır. |
| sanal grup (virtual group) | Nesne olarak bulunmayan, sunucunun otomatik atadığı grup: `system:authenticated`, `system:authenticated:oauth`, `system:unauthenticated`, `system:serviceaccounts`. |
| `ClusterRole` / `ClusterRoleBinding` | Cluster kapsamlı rol (kurallar listesi) / bir rolü bütün cluster'da geçerli olacak şekilde bir özneye bağlayan nesne. |
| özne (subject) | Bir rol bağlamasının yetki verdiği kimlik: `User`, `Group` veya `ServiceAccount`. |
| fiil (verb) | Bir kuraldaki işlem: `get`, `list`, `watch`, `create`, `update`, `patch`, `delete`; özel fiiller `use` (SCC), `impersonate`, `escalate`, `bind`. |
| rol birleştirme (aggregation) | Etiketli `ClusterRole`'lerin kurallarının `admin`, `edit`, `view` gibi rollere otomatik eklenmesi; yeni bir CRD gelince varsayılan roller böyle genişler. |
| kimliğe bürünme (impersonation) | Bir isteği başka bir kullanıcı veya grup adına yapmak (`--as`, `--as-group`). Yetkilendirmeyi sınar, kimlik doğrulamayı sınamaz. |
| `sudoer` | OpenShift'te `system:admin` kullanıcısına bürünme izni veren cluster rolü. |
| sınırlı ServiceAccount token'ı (bound service account token) | Hedef kitlesi (audience) ve süresi sınırlı, isteğe bağlı olarak bir Pod'a bağlı, Secret'ta saklanmayan SA token'ı (`oc create token`, projected volume). |
| güvenlik bağlamı (security context) | Pod veya container düzeyinde kullanıcı, grup, yetenek (capability), seccomp ve ayrıcalık ayarları (`securityContext`). |
| `restricted-v2` | Kimliği doğrulanmış kullanıcıların ve ServiceAccount'ların varsayılan olarak erişebildiği en kısıtlı genel SCC. |
| Pod Security Admission (PSA) | Kubernetes'in namespace etiketleriyle çalışan Pod güvenlik denetimi; profiller `privileged`, `baseline`, `restricted`; modlar `enforce`, `audit`, `warn`. |
| etiket eşitleyici (label syncer) | OpenShift'in, namespace'teki ServiceAccount'ların SCC izinlerine bakarak PSA `warn`/`audit` etiketlerini otomatik ayarlayan denetleyicisi. |
| proje şablonu (project request template) | `oc new-project` ile açılan her yeni projede oluşturulacak nesneleri tanımlayan, `openshift-config` namespace'indeki `Template`. |
| self-servis (self-service) | Kullanıcının platform ekibini beklemeden kendi projesini açabilmesi ve projeyi güvenli varsayılanlarla alması. |
| taint / toleration | Node'a konan "buraya gelme" işareti / Pod'un o işarete katlanabileceğini bildiren alan. |
| affinity / anti-affinity | Pod'un belirli node'lara veya başka Pod'ların yanına yerleşme isteği / belirli Pod'ların yanına yerleşmeme isteği; zorunlu (`required…`) veya tercihli (`preferred…`). |
| topology spread | Pod kopyalarını node, bölge gibi topoloji alanlarına eşit dağıtma kısıtı (`topologySpreadConstraints`). |
| `PriorityClass` / preemption | Pod'lara sayısal öncelik veren cluster kapsamlı nesne / yüksek öncelikli Pod'a yer açmak için düşük öncelikli Pod'ların tahliye edilmesi. |
| `PodDisruptionBudget` (PDB) | Gönüllü kesintilerde (drain, tahliye) bir uygulamanın en az kaç Pod'unun ayakta kalacağını belirten nesne. |
| Namespace-as-a-Service (NaaS) | Ekiplere projeyi kota, rol, ağ politikası ve belgelenmiş kurallarla "hizmet olarak" sunma modeli. |

## 5. Konu Anlatımı

### 5.1 Kiracı yönetimi zinciri ve en az yetki

M09 5.6'da her isteğin üç kapıdan geçtiğini gördünüz. Blok A'nın bütün araçları bu kapılardan birinde çalışır:

| Kapı | Soru | Blok A'daki aracı |
|---|---|---|
| Kimlik doğrulama (authentication) | Kimsiniz? | OAuth sunucusu, HTPasswd, ServiceAccount token'ı (5.3, 5.4, 5.8) |
| Yetkilendirme (authorization) | Bu isteği yapmaya izniniz var mı? | RBAC (5.5–5.7) |
| Kabul denetimi (admission) | Bu nesne kurallara uyuyor mu, değiştirilmeli mi? | SCC, PSA, `ResourceQuota`, `LimitRange`, `PriorityClass`, proje node seçicisi (5.9–5.14) |

Zamanlama (scheduler) ise kabulden **sonra**, Pod etcd'ye yazıldığında devreye girer (5.14). Bu sıra sorun gidermede yol gösterir: `401 Unauthorized` kimlik doğrulama, `403 Forbidden … cannot …` yetkilendirme, `forbidden: exceeded quota` veya `unable to validate against any security context constraint` kabul, `Pending` + `FailedScheduling` zamanlama sorunudur.

**En az yetkinin üç kuralı** bu blok boyunca tekrar eder:

1. **Kişiye değil gruba bağlayın.** Ekibe biri katıldığında veya ayrıldığında yalnızca grup üyeliği değişir; rol bağlamaları (RoleBinding; bu notta kısaca "bağ") değişmez ve denetlenebilir kalır.
2. **Cluster'a değil namespace'e bağlayın.** `ClusterRole`'ü bile çoğu zaman `RoleBinding` ile tek bir projeye bağlarsınız (5.5).
3. **Kanıtlanmamış yetki modeli model değildir.** Her hücre `oc auth can-i` ile sınanır, en az bir kontrol gerçek girişle yapılır (5.6).

### 5.2 Yönetici gözüyle `oc`

Geliştirici `oc`'yi tek bir nesneye bakmak için kullanır; yönetici ise yüzlerce nesneden **rapor** üretir ve başkasının gözünden bakar. Kurs genelindeki başvuru sayfası: [`docs/oc-quick-reference.md`](../../docs/oc-quick-reference.md).

**Seçmek:** `-l app=web` (etiket seçici), `--field-selector status.phase=Pending` (alan seçici; yalnızca belirli alanlar desteklenir), `-A` (bütün namespace'ler; cluster-admin ister), `--sort-by=.metadata.creationTimestamp`.

**Biçimlendirmek:**

```bash
oc get pods -A -o custom-columns='NS:.metadata.namespace,POD:.metadata.name,NODE:.spec.nodeName,SCC:.metadata.annotations.openshift\.io/scc'
oc get projects -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.metadata.annotations.openshift\.io/requester}{"\n"}{end}'
```

**Açıklama:** `custom-columns` her sütun için `BAŞLIK:JSON-yolu` alır; `jsonpath` ise serbest biçimli şablondur: `{range .items[*]}…{end}` her öğe için tekrarlar, `{"\t"}` ve `{"\n"}` sekme ve satır sonu yazar. Anahtar adındaki nokta (`openshift.io/scc`) ters bölüyle kaçırılır: `openshift\.io/scc`. Süzgeç: `{.items[?(@.subjects[0].kind=="User")].metadata.name}`.

**Değiştirmek:**

- `oc patch KAYNAK --type=merge -p '{"spec":{…}}'`: JSON birleştirme yaması (merge patch); alanı `null` yapmak onu siler (LAB-10-06).
- `oc patch KAYNAK --type=json -p '[{"op":"add","path":"/metadata/labels/a~1b","value":"x"}]'`: JSON yaması; yol içindeki `/` karakteri `~1` olarak yazılır.
- `oc set resources`, `oc set env`, `oc set serviceaccount`, `oc set data`: Sık değişiklikler için kısa yollar.
- `oc extract secret/AD --keys=ANAHTAR --to=DİZİN`: Secret veya ConfigMap içeriğini dosyaya çözer (HTPasswd yedeği, LAB-10-02).
- `--dry-run=client` / `--dry-run=server`: İsteği uygulamadan istemcide veya sunucuda (admission dahil) sınar. `oc diff -f dosya.yaml`: Cluster'daki hal ile dosya arasındaki farkı gösterir.

> **Uyarı — `oc get … -o yaml | oc apply -f -` tuzağı:** Cluster'dan alınan YAML `status`, `resourceVersion`, `uid`, `managedFields` gibi sunucu alanlarını taşır. Bunu dosya olarak saklayıp başka bir cluster'a uygulamak veya Git'e koymak çakışmalara yol açar. Bildirimsel tanımı elle temiz yazın (`labs/files/` altındaki dosyalar gibi).

**`oc adm` ailesi:** Yönetici alt komutları: `oc adm policy` (rol ve SCC bağları, `who-can`, `scc-subject-review`), `oc adm groups`, `oc adm new-project`, `oc adm create-bootstrap-project-template`, `oc adm taint`, `oc adm top`, `oc adm node-logs` ve `oc adm inspect` (son ikisi M10-B ve M36).

**Bağlamlar (contexts):** `oc config get-contexts`, `oc config use-context`; OpenShift Local'da `crc-admin` ve `crc-developer` bağlamları gelir (M06). Bu blokta lab kullanıcıları için **ayrı kubeconfig dosyaları** (`--kubeconfig ~/m10/kc/<ad>`) kullanılır; böylece `kubeadmin` oturumunuz hiç değişmez.

**Kimliğe bürünme (impersonation):** `oc auth can-i delete pods -n m10-a-prod --as=zeynep --as-group=team-a-dev` sorusunu `zeynep` adına sorar. Bürünme `impersonate` fiili ister (cluster-admin'de vardır). İki önemli sınırı vardır:

- Kubernetes bürünülen kullanıcıya yalnızca `system:authenticated` grubunu kendiliğinden ekler; `system:authenticated:oauth` gibi OAuth gruplarını ve kullanıcının üyesi olduğu OpenShift gruplarını **eklemez**. Grup yetkisi sınıyorsanız `--as-group` verin (`k8s.io/apiserver` kaynak kodu, `release-1.35`, `impersonation.go`: bürünmede yalnızca `system:authenticated` eklenir; OpenShift `Group` üyelikleri çözülmez).
- Bürünme **yetkilendirmeyi** sınar, **kimlik doğrulamayı** sınamaz: parola, HTPasswd satırı veya token sorunu `--as` ile görünmez. Her labda en az bir kontrol gerçek `oc login` ile yapılır.

> **Not — 5.0.0'da bürünme reddi:** `impersonate` yetkisi olmayan bir kullanıcı `--as` denediğinde OpenShift 5.0.0 (Kubernetes 1.36) ret iletisinde `cannot impersonate-on:user-info:list resource "nodes"` gibi bir ifade gösterir; bu, Kubernetes'in kısıtlı bürünme (constrained impersonation, KEP-5284) denetimidir. Eski belgelerdeki `cannot impersonate resource "users"` biçimini beklemeyin (LAB-10-01 Adım 8, provada gözlendi).

`system:admin`'e bürünme: Gerçek cluster'larda yöneticilerin günlük işini sıradan bir hesapla yapıp yalnızca gerektiğinde `--as=system:admin` kullanması önerilir. Bunun için `sudoer` cluster rolü verilir: `oc create clusterrolebinding <ad> --clusterrole=sudoer --user=<kullanıcı>` (belge: `impersonating-system-admin`).

### 5.3 Kimlik modeli

OpenShift'te üç tür kullanıcı vardır (belge: `rbac-users`):

| Tür | Örnek | Nereden gelir |
|---|---|---|
| Normal kullanıcı | `ayse`, `developer` | İlk girişte kimlik sağlayıcı üzerinden otomatik oluşur (`User` nesnesi) |
| Sistem kullanıcısı | `system:admin`, `system:node:crc` | Platform tarafından tanımlanır; çoğu sertifikayla bağlanır |
| ServiceAccount | `system:serviceaccount:m10-sa-scc:report-reader` | Projede `oc create sa` ile oluşturulur (5.8) |

Bir normal kullanıcı ilk kez giriş yaptığında üç şey olur: OAuth sunucusu parolayı kimlik sağlayıcıya doğrulatır; yoksa bir `Identity` (`<sağlayıcı-adı>:<kullanıcı>`, ör. `developer:ayse`) ve bir `User` (`ayse`) oluşturur ve ikisini eşler (`mappingMethod: claim`); son olarak bir erişim token'ı verir. Yani `oc get users` **yalnızca en az bir kez giriş yapmış** kullanıcıları gösterir.

```mermaid
flowchart LR
    IDP["Kimlik sağlayıcı<br/>(HTPasswd: developer)"] -->|"ilk giriş"| ID["Identity<br/>developer:ayse"]
    ID -->|"eşleme (claim)"| U["User<br/>ayse"]
    G["Group team-a-dev<br/>users: [ayse, zeynep]"] -.->|"ad listesi"| U
    RB["RoleBinding<br/>edit → Group team-a-dev"] --> G
```

`Group` yalnızca bir **ad listesidir**; tek başına yetki vermez. Yetki, gruba bir rol bağlaması (RoleBinding) kurulunca gelir. Grubu `oc adm groups new team-a-dev ayse zeynep`, üye eklemeyi `oc adm groups add-users`, çıkarmayı `oc adm groups remove-users` ile yaparsınız. Kurumsal ortamlarda gruplar LDAP veya OIDC'den eşitlenir (M31).

**Sanal gruplar:** Her kimliği doğrulanmış isteğe `system:authenticated`, OAuth üzerinden giriş yapanlara ayrıca `system:authenticated:oauth`, kimliği doğrulanmamış isteklere `system:unauthenticated` grubu otomatik atanır. Varsayılan `self-provisioners` bağı `system:authenticated:oauth` grubuna verilmiştir: OAuth ile giriş yapan herkes proje açabilir (5.13).

**`kubeadmin`:** Kurulumun ürettiği geçici cluster-admin hesabıdır. Gerçek bir kurulumda `kube-system/kubeadmin` Secret'ına dayanır, `oc whoami` çıktısı `kube:admin`'dir ve bir kimlik sağlayıcı ile başka bir cluster-admin tanımlandıktan sonra kaldırılması önerilir (M31). OpenShift Local farklıdır (5.15).

### 5.4 HTPasswd kimlik sağlayıcısı

HTPasswd, kullanıcı adı ve parola özetlerinden (bcrypt hash) oluşan düz bir dosyadır. Küçük ortamlar ve laboratuvarlar içindir; üretimde kurumsal kimlik sağlayıcı kullanılır.

Veri akışı: `htpasswd` dosyası → `openshift-config` namespace'inde bir Secret (anahtar adı **mutlaka** `htpasswd`) → `OAuth` cluster kaynağının `spec.identityProviders` listesinde bu Secret'ı gösteren bir HTPasswd sağlayıcısı → `authentication` ClusterOperator'ı değişikliği görür ve `openshift-authentication` namespace'indeki `oauth-openshift` Pod'larını yeniden yayar.

```bash
oc get oauth cluster -o jsonpath='{range .spec.identityProviders[*]}{.name}{"  "}{.type}{"  "}{.htpasswd.fileData.name}{"\n"}{end}'
```

**Açıklama:** Tanımlı kimlik sağlayıcılarını, türlerini ve HTPasswd Secret'ının adını listeler. OpenShift Local'da beklenen: `developer  HTPasswd  htpass-secret`.

Kullanıcı ekleme/silme döngüsü (belge: `identity-provider-htpasswd-update-users`; LAB-10-02):

1. **Yedek:** `oc extract secret/htpass-secret -n openshift-config --keys=htpasswd --to=<dizin>` (veya `oc get secret … -o jsonpath='{.data.htpasswd}' | base64 --decode`).
2. **Düzenle:** Önce dosyanın satır sonuyla bittiğinden emin olun: OpenShift Local'ın Secret'ındaki dosya son satır sonu olmadan gelir ve `htpasswd` yeni kaydı son satırın devamına yazarak o satırı bozar (provada gözlendi; LAB-10-02 Adım 2: `[ -n "$(tail -c1 dosya)" ] && echo >> dosya`). Sonra `htpasswd -B -i dosya kullanıcı` (parolayı standart girdiden okur; komut satırında parola görünmez) veya silmek için `htpasswd -D dosya kullanıcı`. **Asla** `htpasswd -c` (dosyayı sıfırdan oluşturur, mevcut kullanıcıları siler).
3. **Uygula:** `oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd=dosya`.
4. **Bekle:** Önce `openshift-authentication` namespace'inde yeni `oauth-openshift` Pod'unun `Running` olmasını ve eskisinin gitmesini, sonra `oc get co authentication`'ın `True False False`'a dönmesini bekleyin. `oc set data`'dan hemen sonra bakılan `oc get co` Operator değişikliği henüz fark etmediği için yanıltıcı biçimde `True False False` gösterebilir. OpenShift Local'da yayılım provada 1–3 dakika sürdü ve tek kopyalı OAuth Pod'u yüzünden ~25 saniye yeni giriş yapılamadı.
5. **Silmede:** Dosyadan silmek yetmez. `oc delete user <ad>` ve `oc delete identity <sağlayıcı>:<ad>`; kalan token kayıtları için `oc delete oauthaccesstokens --field-selector userName=<ad>`. Belge uyarır: kullanıcıyı silmezseniz mevcut token'ıyla çalışmaya devam edebilir. Provada `User` silindikten sonra da eski token yaklaşık iki dakika kabul edildi (token doğrulama önbelleği).

> **Uyarı:** HTPasswd dosyası parola özetleri taşır ve parola gibi korunur: yalnızca yerel bir dizinde (`~/m10/backup`, mod 600) durur, repoya, `evidence/` altına, sohbete veya ekran görüntüsüne girmez. Bozulan bir güncellemede kurtarma yolu OAuth'a bağlı olmayan `system:admin` kubeconfig'idir (5.15, 9).

### 5.5 RBAC modeli ve varsayılan roller

RBAC'ın yapı taşı **kuraldır** (rule): hangi API gruplarında (`apiGroups`), hangi kaynaklarda (`resources`, alt kaynaklar `pods/log`, `deployments/scale`), hangi fiillere (`verbs`) ve isteğe bağlı olarak hangi adlı nesnelere (`resourceNames`) izin verildiği. RBAC yalnızca **izin** verir; "yasakla" kuralı yoktur. Bir isteğe herhangi bir bağdan izin geliyorsa istek geçer.

Kurallar bir role toplanır; rol bir bağ ile öznelere verilir. Dört kombinasyon vardır:

| Rol | Bağ | Sonuç | Ne zaman |
|---|---|---|---|
| `Role` (namespace'te) | `RoleBinding` (aynı namespace) | Yalnızca o projede | Projeye özel rol (ör. `deployer`) |
| `ClusterRole` | `RoleBinding` | Rolün kuralları **yalnızca o projede** | **En sık desen**: `edit`, `view`, `admin`'i bir projeye vermek |
| `ClusterRole` | `ClusterRoleBinding` | Bütün cluster'da | Cluster kapsamlı kaynaklar (node, namespace listesi) veya bilinçli cluster geneli yetki |
| `Role` | `ClusterRoleBinding` | **Geçersiz** | Bir `ClusterRoleBinding` yalnızca `ClusterRole`'e başvurabilir |

İkinci satır, `cluster-admin` rolü için bile geçerlidir: `cluster-admin`'i bir `RoleBinding` ile bir projeye bağlarsanız kullanıcı yalnızca o projede her şeyi yapabilir (belge: `rbac-overview`).

**Varsayılan roller** (belge: `rbac-overview`; kapsamları `oc describe clusterrole <ad>` ile okunur):

| Rol | Özet |
|---|---|
| `admin` | Proje yöneticisi. Bir `RoleBinding` ile verilince projedeki her kaynağı görür ve değiştirir; **kota hariç**. Projede başkalarına rol verebilir. |
| `basic-user` | Projeler ve kullanıcılar hakkında temel bilgileri alabilir. |
| `cluster-admin` | Her projede her işlemi yapabilen süper kullanıcı. `RoleBinding` ile verilince yalnızca o projede. |
| `cluster-status` | Cluster durum bilgisini alabilir. |
| `cluster-reader` | Cluster nesnelerinin çoğunu okuyabilir, değiştiremez. |
| `edit` | Projede çoğu nesneyi değiştirebilir; **rolleri ve bağları göremez, değiştiremez**. |
| `self-provisioner` | Kendi projesini açabilir (`ProjectRequest`). |
| `view` | Projede çoğu nesneyi görür, değiştiremez; **rolleri ve bağları göremez**. |

> **Not — `edit` ve Secret:** `edit` rolü projedeki Secret'ları okuyabilir ve Pod içinde komut çalıştırabilir (`pods/exec`). Bir geliştiriciye üretim projesinde `edit` vermek, üretim veritabanı parolasını vermek demektir. LAB-10-03'teki `deployer` rolü tam bu yüzden yazılır. Belge ayrıca uyarır: `pods/exec`, `pods/*` veya `get *` izni veren her kural fiilen komut çalıştırma yetkisi verir.

**Rol birleştirme (aggregation):** `admin`, `edit`, `view` ve `cluster-reader` rolleri sabit değildir; `rbac.authorization.k8s.io/aggregate-to-edit: "true"` gibi etiket taşıyan `ClusterRole`'lerin kuralları otomatik eklenir. Bir Operator yeni bir CRD kurduğunda, yeni kaynağı proje rollerine böyle ekler (M10-B). Varsayılan cluster rollerini **elle değiştirmeyin**: API sunucusu onları başlangıçta varsayılan haline döndürür (bkz. `autoupdate`, 5.13); yeni yetki için yeni rol yazın.

**Yetki yükseltme engeli:** Bir kullanıcı ancak **kendisinde zaten olan** yetkileri içeren bir rol oluşturabilir veya başkasına bağlayabilir. Bu engeli aşmak için özel `escalate` (rol oluşturma) ve `bind` (bağ kurma) fiilleri gerekir; bunlar yalnızca bilinçli olarak verilmelidir. Proje `admin`'inin projede `edit`/`view` verebilmesi, ama kotayı değiştiren bir rolü kimseye verememesi bundandır.

### 5.6 RBAC'ı işletmek

**Komutla (önce elle):**

```bash
oc adm policy add-role-to-group edit team-a-dev -n m10-a-dev --rolebinding-name=team-a-dev-edit
oc adm policy add-role-to-user view denetci -n m10-a-prod
oc adm policy add-role-to-group deployer team-a-ops -n m10-a-prod --role-namespace=m10-a-prod --rolebinding-name=team-a-ops-deployer
oc adm policy add-cluster-role-to-group m10-quota-viewer auditors
oc adm policy remove-role-from-group edit team-a-dev -n m10-a-dev
oc create role deployer --verb=get,list,watch,update,patch --resource=deployments.apps -n m10-a-prod
```

**Açıklama:**

- `add-role-to-user|group ROL ÖZNE -n PROJE`: Projede bir `RoleBinding` oluşturur. `--rolebinding-name` bağa anlamlı ve sabit bir ad verir (verilmezse rol adından türetilir); bildirimsel tanımla karşılaştırmayı kolaylaştırır.
- `--role-namespace=PROJE`: Bağın bir `ClusterRole`'e değil, o projedeki aynı adlı `Role`'e başvurmasını sağlar.
- `add-cluster-role-to-user|group`: Bir `ClusterRoleBinding` oluşturur: **bütün cluster'da** geçerli. En sık karıştırılan iki komut `add-role-to-user` ve `add-cluster-role-to-user`'dır.
- `remove-…`: Özneyi bağdan çıkarır. `remove-user`/`remove-group` bir öznenin projedeki bütün bağlarını kaldırır.
- `oc create role|clusterrole|rolebinding|clusterrolebinding`: Nesneyi doğrudan oluşturur.

**Bildirimsel (tercih edilen):** Aynı bağları YAML olarak yazıp `oc apply -f` ile uygularsınız; dosyalar Git'e girer, gözden geçirilir ve tekrar üretilebilir (bölüm 10). LAB-10-03 önce komutla kurar, sonra aynı durumu YAML'dan kurup `oc diff` ile fark olmadığını gösterir.

**Okumak ve kanıtlamak:**

```bash
oc get rolebindings -n m10-a-prod -o wide
oc describe rolebinding team-a-ops-deployer -n m10-a-prod
oc auth can-i delete deployments -n m10-a-prod --as=zeynep --as-group=team-a-dev
oc auth can-i --list -n m10-a-dev --as=ayse --as-group=team-a-dev
oc adm policy who-can delete secrets -n m10-a-prod
```

**Açıklama:**

- `-o wide`: Bağın rolünü ve öznelerini sütun olarak gösterir.
- `oc auth can-i FİİL KAYNAK`: `yes`/`no` döner; `--subresource=log` gibi alt kaynaklar da sorulabilir. `--list` bir kimliğin projedeki bütün izinlerini listeler.
- `oc adm policy who-can FİİL KAYNAK -n PROJE`: Tersini sorar: bu işlemi **kimler** yapabilir? Fazla yetki avının ana aracıdır; cluster-admin'ler ve sistem hesapları da listelenir.

### 5.7 En az yetki uygulaması

**Rol matrisi:** Bir yetki modelinin tasarımı bir tablodur: satırlar personalar (gruplar, ServiceAccount'lar), sütunlar kaynak × fiil × proje, hücreler `evet`/`hayır`. Önce kâğıtta doldurulur, sonra her hücre `can-i` ile kanıtlanır. LAB-10-03'ün matrisi:

| Persona (grup) | `m10-a-dev` | `m10-a-prod` | Cluster |
|---|---|---|---|
| Geliştirici (`team-a-dev`) | `edit` | `view` | — |
| Operatör (`team-a-ops`) | — | `view` + özel `deployer` | — |
| Ekip lideri (`team-a-leads`) | `admin` | `view` | — |
| Denetçi (`auditors`) | `view` | `view` | özel `m10-quota-viewer` (kota okuma) |

Matriste "evet" kadar "hayır" da önemlidir: "Geliştirici prod'da Deployment silemez", "Operatör Secret okuyamaz" gibi ret hücreleri modelin asıl güvencesidir.

**Örnek dar roller:** Salt okunur operatör (`view` + `pods/log`), dağıtımcı (`deployments` güncelle/yamala/ölçekle, Pod ve log oku; oluşturma ve silme yok), kota okuyucu (`resourcequotas`, `limitranges`, `clusterresourcequotas` için `get/list/watch`).

**Denetlenmesi gereken bağlar:**

- `cluster-admin` bağları: `oc get clusterrolebindings -o wide | grep cluster-admin`. Her satırın bir gerekçesi olmalı.
- Kişiye doğrudan `ClusterRoleBinding` (LAB-10-03 Adım 6'da kurulup Adım 8'de bulunan kasıtlı fazla yetki).
- `self-provisioners`: Kim proje açabilir? (5.13)
- Kimliği doğrulanmamış erişim: OpenShift 4.17'den beri `system:unauthenticated` grubunun varsayılan olarak hiçbir cluster rolüne erişimi yoktur; 4.17 öncesinden güncellenen cluster'lar eski erişimi korur. Yöneticiler gerekirse yalnızca belgede sayılan birkaç role (`system:webhook`, `self-access-reviewer` …) ekleme yapabilir (belge: `unauthenticated-users-cluster-role-binding-con`).

### 5.8 ServiceAccount ve token

Pod'lar API'ye bir ServiceAccount (SA) kimliğiyle erişir. SA proje içindedir; tam kullanıcı adı `system:serviceaccount:<proje>:<ad>`'dır ve otomatik olarak `system:serviceaccounts` ile `system:serviceaccounts:<proje>` gruplarının üyesidir.

**Varsayılan SA'lar:** Her projede `default` vardır; `builder` (Build capability'si açıksa) ve `deployer` (DeploymentConfig capability'si açıksa) da oluşturulur. OpenShift Local'da iki capability de açıktır (`crc-org/snc` kurulum yapılandırması). Projedeki SA'lar `system:image-puller` rolüyle projenin dahili registry image'larını çekebilir.

**Token türleri:**

- **Sınırlı token (bound token):** Kubernetes Pod'a SA token'ını projected volume olarak bağlar (`/var/run/secrets/kubernetes.io/serviceaccount/token`); token'ın hedef kitlesi ve süresi sınırlıdır ve kubelet onu düzenli yeniler. Elle kısa ömürlü token için `oc create token <sa> --duration=10m` kullanılır (Kubernetes'te asgari süre 10 dakikadır).
- **Eski Secret tabanlı token:** OpenShift 4.16'dan beri SA'lar için süresiz token Secret'ları otomatik üretilmez. Dahili registry pull secret'ları (`dockercfg`) yalnızca ImageRegistry capability'si açıksa oluşturulur.

```bash
oc create sa report-reader -n m10-sa-scc
oc adm policy add-role-to-user view -z report-reader -n m10-sa-scc --rolebinding-name=report-reader-view
oc set serviceaccount deployment/api-check report-reader -n m10-sa-scc
TOKEN=$(oc create token report-reader -n m10-sa-scc --duration=10m)
```

**Açıklama:** `-z AD` "bu projedeki ServiceAccount" demektir. Proje düzeyindeki bu komutun kısa biçimi `oc policy add-role-to-user …` da 5.0.0'da vardır (provada `oc policy --help` görüldü; ekleme komutu bu biçimle ayrıca denenmedi); kurs tutarlılık için her yerde `oc adm policy` yazar (cluster düzeyindeki alt komutlar yalnızca `oc adm policy` altındadır). `oc set serviceaccount` Deployment'ın Pod şablonuna SA'yı yazar. Token yalnızca kabuk değişkenine alınır, **ekrana basılmaz**. SA'ya rol bağlarken de en az yetki geçerlidir: CI'ın dağıtım SA'sı yalnızca hedef projede, yalnızca gereken fiillerle (M28).

### 5.9 Security context ve SCC

RBAC "API'de ne yapabilirsiniz?" sorusunu yanıtlar; **SCC (Security Context Constraints)** ise "Pod, node'da ne yapabilir?" sorusunu. İkisi ayrı eksendir: projede `admin` olan bir kullanıcı, root olarak çalışan bir Pod'u yine de çalıştıramayabilir.

**Pod `securityContext` alanları:** `runAsUser`, `runAsNonRoot`, `runAsGroup`, `fsGroup`, `supplementalGroups`, `capabilities` (ekle/çıkar), `allowPrivilegeEscalation`, `privileged`, `readOnlyRootFilesystem`, `seccompProfile`, `seLinuxOptions`. SCC bu alanların **izin verilen değer aralığını** tanımlar ve gerekirse Pod'a varsayılan değer yazar (mutasyon).

**SCC neleri denetler:** Kullanıcı kimliği (`runAsUser` stratejisi: `MustRunAsRange`, `MustRunAsNonRoot`, `RunAsAny`), SELinux bağlamı, eklenebilir yetenekler, izin verilen volume türleri, host ağı/PID/IPC ve host dizinlerine erişim, ayrıcalıklı container, seccomp profilleri.

**Varsayılan SCC'ler** (belge: `security-context-constraints-about`; tam liste `oc get scc`):

| SCC | Özet |
|---|---|
| `restricted-v2` | Kimliği doğrulanmış kullanıcılar ve SA'lar için varsayılan. Projenin UID aralığından rastgele UID, bütün yetenekler düşürülür, `allowPrivilegeEscalation: false`, seccomp `runtime/default`. SCC'nin `groups` alanı boştur; erişimi `system:openshift:scc:restricted-v2` `ClusterRoleBinding`'i `system:authenticated`'a verir |
| `restricted-v3` | `restricted-v2` benzeri, ek olarak kullanıcı namespace'i (`hostUsers: false`) ister. O da bir `ClusterRoleBinding` ile `system:authenticated`'a açıktır. `hostUsers: false` yazmayan Pod `restricted-v2` alır |
| `nonroot-v2` | Root dışında herhangi bir UID |
| `anyuid` | Root dahil herhangi bir UID (`RunAsAny`); öncelik 10; `groups: [system:cluster-admins]` |
| `hostnetwork-v2` | Host ağına erişim |
| `nested-container` | Container içinde container çalıştırma senaryoları |
| `privileged` | Her şeye izin verir; yalnızca platform bileşenleri için. **Bu kursta hiçbir labda verilmez** |

`restricted-v3` ve `nested-container` 4.22 ve 5.0'ın ikisinde de varsayılan SCC'dir (kaynaktan kapatıldı: `cluster-kube-apiserver-operator` `release-4.22`/`release-5.0` `bindata/bootkube/scc-manifests/`). Her varsayılan SCC için kurulum `system:openshift:scc:<scc>` adlı bir `ClusterRole` oluşturur; RBAC `use` yolu bu rollere dayanır.

**Namespace UID aralığı:** Her projeye `openshift.io/sa.scc.uid-range` annotation'ıyla bir UID aralığı atanır (ör. `1000700000/10000`). `restricted-v2` Pod'a bu aralıktan bir UID yazar; image'ın `USER` satırı yok sayılır (M07 5.2: "rastgele UID").

**SCC seçimi:** Pod oluşturulurken kabul denetleyicisi, **Pod'u oluşturan kullanıcının ve Pod'un ServiceAccount'unun** erişebildiği SCC'leri toplar ve sıralar: önce öncelik (`priority`, yüksek önce), sonra en kısıtlıdan en serbeste, sonra ada göre. Pod'u değiştirmeden veya izin verilen mutasyonla doğrulayan **ilk** SCC seçilir ve Pod'a `openshift.io/scc` annotation'ı yazılır. Hiçbiri uymazsa Pod reddedilir: `unable to validate against any security context constraint`. Deployment ile oluşturulan Pod'ları ReplicaSet denetleyicisi oluşturduğu için pratikte **SA'nın** SCC erişimi belirleyicidir.

> **Not — Cluster-admin ile denerken:** Cluster-admin'in bütün SCC'lere erişimi vardır ve belgeye göre cluster yöneticisine verilen `anyuid` önceliklendirilir. Bu yüzden `kubeadmin` ile doğrudan oluşturulan bir Pod, sıradan kullanıcınınkinden farklı bir SCC alabilir. SCC davranışını bir geliştirici kimliğiyle veya Deployment üzerinden sınayın (LAB-10-04).

**SCC'yi kime ve nasıl verirsiniz:** SCC insana değil, iş yükünün **ServiceAccount**'una verilir. İki yol:

1. **RBAC `use` fiili (tercih edilen):** `oc create role use-scc-anyuid --verb=use --resource=scc --resource-name=anyuid -n PROJE` + bu rolü SA'ya bağlayan `RoleBinding`. Yetki yalnızca o projede ve yalnızca o SA'da kalır, YAML olarak Git'e girer.
2. **`oc adm policy add-scc-to-user anyuid -z SA -n PROJE`:** `oc` kaynak koduna göre `system:openshift:scc:anyuid` adlı bir `ClusterRole` oluşturur (yoksa) ve `-n` açıkça verildiyse bir `RoleBinding`, verilmediyse bir **`ClusterRoleBinding`** kurar. `-n`'i unutmak SCC'yi beklenenden geniş kapsamda verir.

Belgeye göre proje yöneticileri bile bir SCC'ye erişim veremez; bu cluster-admin'in işidir. Varsayılan SCC'leri **düzenlemeyin veya silmeyin**: CVO onları yeniden oluşturur; özel ihtiyaç için yeni SCC yazın (M33-A).

**Teşhis komutları:** `oc adm policy scc-subject-review -u system:serviceaccount:PROJE:SA -f pod.yaml` (bu Pod'u bu SA hangi SCC ile oluşturabilir?) ve `oc adm policy scc-review -z SA -f pod.yaml` (hangi SA'lar bu Pod'u oluşturabilir?). `scc-subject-review`'u `-u` olmadan çalıştırırsanız soru **sizin** adınıza sorulur; cluster-admin için yanıt çoğu zaman `anyuid` olur ve iş yükü hakkında bir şey söylemez. `scc-subject-review -z` bayrağı SA kimliğini tam kurmaz (`oc` `subject_review.go`); SA için `-u system:serviceaccount:…` yazın (LAB-10-04 Adım 8).

**"Root isteyen image" karar sırası:**

1. **Image'ı düzeltin:** Rastgele UID ile çalışacak şekilde dosya izinlerini grup 0'a verin (M07, M08). En iyi ve kalıcı çözüm.
2. Düzeltilemiyorsa (üçüncü taraf, eski uygulama): **Özel bir SA** oluşturun ve yalnızca ona, yalnızca o projede, gereken en dar SCC'yi (`nonroot-v2` yetmiyorsa `anyuid`) RBAC `use` ile verin.
3. **Asla:** `default` SA'ya `anyuid` vermek (projedeki **her** iş yükü root çalışabilir hale gelir) veya `privileged` vermek.

### 5.10 Pod Security Admission'a giriş

Pod Security Admission (PSA), Kubernetes'in yerleşik Pod güvenlik denetimidir. Namespace etiketleriyle çalışır:

| Mod | Etiket | Etkisi |
|---|---|---|
| `enforce` | `pod-security.kubernetes.io/enforce` | Profile uymayan Pod'u reddeder |
| `audit` | `pod-security.kubernetes.io/audit` | Uymayan Pod için denetim kaydı yazar |
| `warn` | `pod-security.kubernetes.io/warn` | Kullanıcıya uyarı gösterir |

Profiller: `privileged` (en serbest), `baseline` (bilinen ayrıcalık yükseltmelerini engeller), `restricted` (güncel sıkılaştırma önerileri).

**OpenShift'teki düzen** (belge: `security-context-constraints-psa-about`, `…-psa-synchronization`): Cluster genelinde `privileged` profili **enforce**, `restricted` profili **warn** ve **audit** için kullanılır. Namespace düzeyinde `enforce` eşitlemesini açan `OpenShiftPodSecurityAdmission` özelliği varsayılan özellik kümesinde kapalıdır (kaynaktan kapatıldı, 4.22 ve 5.0). Yani asıl engelleyici SCC'dir; PSA bu yapılandırmada uyarı ve denetim kaydı üretir. OpenShift'in **etiket eşitleyicisi** her namespace'teki ServiceAccount'ların hangi SCC'leri kullanabildiğine bakar, bu SCC'leri PSA profillerine çevirir ve `warn`/`audit` etiketlerini namespace'teki **en ayrıcalıklı** profile ayarlar; böylece SCC'nin izin verdiği Pod'lar gereksiz uyarı üretmez. Eşitleme **kullanıcıların** yetkilerini değil, yalnızca namespace içindeki SA'ların yetkilerini dikkate alır. Eşitleme namespace etiketi `security.openshift.io/scc.podSecurityLabelSync` ile açılıp kapatılabilir; `default`, `kube-public`, `kube-system` gibi bazı sistem namespace'leri eşitlenmez.

LAB-10-04'te bir SA'ya `anyuid` verdikten sonra namespace'in `warn`/`audit` etiketlerinin değişmesi gözlenir: provada (5.0.0) iki etiket de `restricted` → `baseline` oldu. PSA ile SCC'nin birlikte denetimi ve sıkılaştırma M33-A'dadır.

### 5.11 `ResourceQuota` ve `LimitRange`

**`ResourceQuota`** bir projenin **toplam** tüketimine üst sınır koyar:

- Hesaplama: `requests.cpu`, `requests.memory`, `limits.cpu`, `limits.memory`.
- Nesne sayısı: `pods`, `services`, `secrets`, `configmaps`, `persistentvolumeclaims`, `count/deployments.apps` …
- Depolama: `requests.storage`, depolama sınıfı bazında istekler.
- Kapsamlar (scope): `Terminating`/`NotTerminating`, `BestEffort`/`NotBestEffort`, `PriorityClass` (`scopeSelector`) — kotayı yalnızca belirli Pod türlerine uygular.

**`LimitRange`** **tek bir** container/Pod/PVC için kurallar koyar: varsayılan istek (`defaultRequest`), varsayılan sınır (`default`), en küçük (`min`), en büyük (`max`) ve sınır/istek oranı (`maxLimitRequestRatio`).

**İkisi birlikte anlamlıdır.** Projede `requests.cpu` gibi bir hesaplama kotası varsa, kaynak değeri yazmayan Pod **reddedilir**: kota sayamayacağı bir şeye izin veremez. `LimitRange` varsayılanları bu boşluğu doldurur: değer yazmayan container'lara kabul sırasında varsayılan istek ve sınır eklenir, böylece kota onları sayabilir. Kotası olup `LimitRange`'i olmayan bir projede "Pod oluşmuyor" şikâyeti klasik bir sorundur.

**Kota aşımının iki belirtisi** (M08, M09 bağlantısı):

1. Pod'u **doğrudan** oluşturursanız (`oc run`, `oc create -f pod.yaml`) kabul denetimi isteği reddeder ve hata **ekranınıza** gelir: `forbidden: exceeded quota: …`.
2. Pod'u bir **Deployment** oluşturuyorsa, isteği ReplicaSet denetleyicisi yapar; ret **ReplicaSet'in olaylarına** (`FailedCreate`) yazılır. Deployment `oc apply` ile başarıyla oluşur ama istenen kopya sayısına ulaşmaz. Teşhis: `oc describe rs -l app=…` veya `oc get events --field-selector reason=FailedCreate`.

```bash
oc describe quota -n m10-quota-a
oc describe limitrange -n m10-quota-a
```

**Açıklama:** `describe quota` her kaynak için `Used` ve `Hard` değerlerini yan yana gösterir. Kotayı yalnızca cluster yöneticisi değiştirebilir; proje `admin`'i bile değiştiremez (5.5).

### 5.12 `ClusterResourceQuota`

Bir ekibin birden çok projesi varsa proje kotaları ekibin **toplamını** sınırlamaz. OpenShift'in `ClusterResourceQuota` nesnesi, bir seçiciyle eşleşen **bütün** projelerin toplam tüketimine sınır koyar:

```bash
oc create clusterquota m10-team-a --project-label-selector=team=a --hard=pods=8,requests.cpu=1500m
oc create clusterquota for-user --project-annotation-selector=openshift.io/requester=ayse --hard=pods=10
oc describe appliedclusterresourcequota -n m10-quota-a
```

**Açıklama:**

- `--project-label-selector=anahtar=değer`: Etiketi taşıyan projeleri seçer. Etiketi kimin koyabildiği önemlidir: proje `admin`'i namespace etiketlerini değiştiremez, yani kiracı kendini kotadan çıkaramaz.
- `--project-annotation-selector=openshift.io/requester=<kullanıcı>`: Bir kullanıcının açtığı bütün projeleri seçer ("kullanıcı başına toplam").
- `AppliedClusterResourceQuota`: Proje içinden görülen salt okunur yansıma; proje kullanıcısı cluster kotasını doğrudan göremese de kendi projesine düşen payı buradan okur.

Bir Pod'un oluşabilmesi için **hem** proje kotasına **hem** cluster kotasına sığması gerekir. LAB-10-05'te iki projenin toplamı ekip kotasını aşınca dokuzuncu Pod'un reddedildiğini görürsünüz.

### 5.13 Self-servis: proje şablonu

Self-servisin anlamı "herkes proje açabilir" değil, **"açılan her proje güvenli varsayılanlarla doğar"**dır.

`oc new-project` aslında bir `ProjectRequest` isteğidir. openshift-apiserver bu isteği karşılarken bir **şablon** kullanır. Yerleşik şablonda iki nesne vardır: `Project` ve isteyen kullanıcıya `admin` veren `RoleBinding`. Parametreleri: `PROJECT_NAME`, `PROJECT_DISPLAYNAME`, `PROJECT_DESCRIPTION`, `PROJECT_ADMIN_USER`, `PROJECT_REQUESTING_USER`.

Şablonu değiştirmek (belge: `modifying-template-for-new-projects`):

1. `oc adm create-bootstrap-project-template -o yaml > template.yaml` ile yerleşik şablonu alın.
2. `objects` listesine eklemeler yapın: `ResourceQuota`, `LimitRange`, gruplara `RoleBinding`, varsayılan `NetworkPolicy` seti (belge: `quotas-requiring-explicit-quota`, `nw-networkpolicy-project-defaults`).
3. `oc create -f template.yaml -n openshift-config` ile yükleyin (şablon **mutlaka** `openshift-config`'te olmalı).
4. `project.config.openshift.io/cluster` kaynağında `spec.projectRequestTemplate.name` alanına şablonun adını yazın.

Kursun şablonundaki varsayılan NetworkPolicy seti belgedeki çoklu kiracı örneğinden alınmıştır: aynı namespace'ten gelen trafiğe izin (`allow-from-same-namespace`), Ingress router'ından izin (`policy-group.network.openshift.io/ingress: ""` etiketli namespace'ler), izleme bileşenlerinden izin (`network.openshift.io/policy-group: monitoring`) ve `kube-apiserver-operator`'dan izin. Sonuç: proje başka projelerden gelen trafiğe kapalı, Route ve izlemeye açık doğar (ayrıntı M14).

**Üç kritik gerçek:**

1. **Şablon yalnızca yeni `ProjectRequest`'lere uygulanır.** Var olan projeler değişmez; şablonu güncellemek geçmişe yansımaz.
2. **`oc create namespace` şablonu atlar.** Kubernetes yolu `ProjectRequest`'ten geçmez; boş bir namespace oluşur (cluster-admin yetkisi gerekir).
3. **Etkin şablondaki bir hata bütün `oc new-project` çağrılarını bozar.** Şablon önce `oc process --local` ve `--dry-run` ile sınanır, ayarın yedeği alınır (LAB-10-06).

**Proje açma yetkisini sınırlamak** (belge: `disabling-project-self-provisioning`): Varsayılan `self-provisioners` `ClusterRoleBinding`'i `self-provisioner` rolünü `system:authenticated:oauth` grubuna verir.

```bash
oc patch clusterrolebinding.rbac self-provisioners -p '{"subjects": null}'
oc patch clusterrolebinding.rbac self-provisioners -p '{"metadata":{"annotations":{"rbac.authorization.kubernetes.io/autoupdate":"false"}}}'
oc adm policy add-cluster-role-to-group self-provisioner team-a-leads --rolebinding-name=m10-self-provisioners
oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestMessage":"Proje icin platform ekibine talep acin."}}'
```

**Açıklama:** Bağ **silinmez**, öznesi boşaltılır; `autoupdate: "false"` annotation'ı olmazsa API sunucusu bağı başlangıçta varsayılana döndürür. Yetki yalnızca seçilen gruba verilir. `projectRequestMessage` proje açamayan kullanıcıya gösterilen iletidir.

### 5.14 Pod yerleşimi

Scheduler (M09 5.2) `Pending` bir Pod için üç adım uygular: **filtre** (Pod'un hiç yerleşemeyeceği node'ları eler), **puanlama** (kalanları sıralar), **bağlama** (seçilen node'u Pod'a yazar). Uygun node kalmazsa Pod `Pending` kalır ve bir `FailedScheduling` olayı nedenini söyler:

```text
0/1 nodes are available: 1 node(s) didn't match Pod's node affinity/selector. no new claims to deallocate, preemption: 0/1 nodes are available: 1 Preemption is not helpful for scheduling.
```

(Gerçek ileti, OpenShift Local 5.0.0 / Kubernetes 1.36, LAB-10-07 provası; biçim sürüme göre değişebilir.) İletinin anatomisi: kaç node'dan kaçı uygun, her nedenden kaç node elendi, preemption denemesinin sonucu. `no new claims to deallocate,` parçası 1.36'da dinamik kaynak tahsisi (Dynamic Resource Allocation, DRA) eklentisinden gelir; "serbest bırakılacak cihaz talebi yok" demektir ve buradaki teşhisi değiştirmez.

| Araç | Ne der | Filtre mi puan mı | Tek node'da |
|---|---|---|---|
| `nodeSelector` | "Yalnızca bu etiketli node'lara" | Filtre | Denenir (LAB-10-07) |
| Proje node seçicisi (`openshift.io/node-selector`) | "Bu projenin bütün Pod'ları bu node'lara"; kullanıcı kaldıramaz, çelişen Pod reddedilir | Kabul + filtre | Denenir |
| Taint / toleration | Node: "Toleration'ı olmayan gelmesin" (`NoSchedule`, `PreferNoSchedule`, `NoExecute`) | Filtre | **Yalnızca okunur** |
| Node affinity | `nodeSelector`'ın gelişmiş hali (`In`, `NotIn`, `Exists` …) | `required…` filtre, `preferred…` puan | Denenebilir |
| Pod affinity / anti-affinity | "Şu Pod'ların yanına / yanına değil" (`topologyKey`) | `required…` filtre, `preferred…` puan | Anti-affinity denenir |
| Topology spread | "Kopyaları alanlara eşit dağıt" (`maxSkew`) | `DoNotSchedule` filtre, `ScheduleAnyway` puan | Gözlenir: tek alanda "dağıtmaz" |
| `PriorityClass` | "Sıkışıklıkta önce ben"; gerekirse düşük öncelikliyi tahliye et | Kuyruk sırası + preemption | Sınıflar denenir, preemption okunur |

**Önemli ayrıntılar:**

- **Toleration Pod'u çekmez**, yalnızca girmesine izin verir. Bir node'u bir ekibe ayırmak için taint (başkalarını uzak tut) **ve** `nodeSelector`/affinity (ekibi oraya çek) birlikte gerekir.
- Proje node seçicisi `oc adm new-project <ad> --node-selector='anahtar=değer'` ile veya namespace'e `openshift.io/node-selector` annotation'ı yazılarak verilir. Çelişen seçiciyle gelen Pod reddedilir: `pod node label selector conflicts with its project node label selector` (belge: `nodes-scheduler-node-selectors-project`).
- **Öncelik:** Kullanıcı tanımlı `PriorityClass` değerleri en fazla 1.000.000.000 olabilir; üstü sistem sınıflarına ayrılmıştır (`system-node-critical` 2000001000, `system-cluster-critical` 2000000000; OpenShift'in `openshift-user-critical` sınıfı 1000000000). `PriorityClass` kullanmak için RBAC gerekmez; kötüye kullanımı `PriorityClass` kapsamlı kota ile sınırlanır (M32).
- **PDB** (`minAvailable` veya `maxUnavailable`) yalnızca **gönüllü** kesintileri (drain, eviction API ile tahliye) sınırlar; node çökmesini engellemez. `ALLOWED DISRUPTIONS` = hazır Pod sayısı − `minAvailable`. Değer 0 ise drain bekler; bakım pencerelerinde takılan drain'lerin en yaygın nedeni budur (M19).
- **DaemonSet** "her uygun node'da bir Pod" ister; hangi node'ların uygun olduğunu yine seçici, affinity ve toleration'lar belirler. **Job/CronJob** Pod'ları sıradan Pod'lar gibi zamanlanır ve kotaya sayılır (M04).
- Descheduler, scheduler profilleri ve overcommit M32'dedir.

### 5.15 OpenShift Local'a özgü durumlar ve 4.22 ile 5.0

OpenShift Local tek node'lu ve önceden yapılandırılmış bir cluster'dır; bu blokta fark edeceğiniz özellikleri (`crc-org/snc` kurulum betikleri ve `crc` kaynak kodu, 2026-12-10):

| Konu | OpenShift Local | Gerçek bir kurulumda |
|---|---|---|
| Kimlik sağlayıcı | Hazır bir HTPasswd sağlayıcısı (adı `developer`), Secret `openshift-config/htpass-secret` | Kurulumdan sonra yönetici ekler |
| `kubeadmin` | HTPasswd dosyasındaki bir kullanıcı + `kubeadmin` adlı `ClusterRoleBinding` → `cluster-admin`; `oc whoami` → `kubeadmin` | `kube-system/kubeadmin` Secret'ı; `oc whoami` → `kube:admin` |
| `crc start` | `kubeadmin` ve `developer` satırlarını kendi kaydına göre yeniden yazar, **diğer satırları korur** | — |
| Erişim token ömrü | `accessTokenMaxAgeSeconds: 31536000` (365 gün) | Varsayılan 24 saat |
| Acil erişim | `~/.crc/machines/crc/kubeconfig` (`system:admin`, sertifikalı; OAuth'a bağlı değil) | Kurulumun ürettiği `auth/kubeconfig` |
| Node | Tek node: kontrol düzlemi + iş node'u | Ayrı kontrol düzlemi ve iş node'ları |

LAB-10-03'teki "kişiye `ClusterRoleBinding`" avında `kubeadmin` satırını görürsünüz: bu, ürünün bilinçli bir tercihidir, sizin hatanız değildir.

**4.22 ile 5.0 arasında:** Bu bloğun konularında (RBAC, HTPasswd güncelleme, SCC verme yolları, PSA genel ayarı ve eşitleyici, SA token davranışı, proje şablonu ve self-provisioning, `ClusterResourceQuota`, proje node seçicisi) belge modülleri iki dalda aynı içerikte okundu; doğrulanmış bir davranış farkı bulunmadı. Varsayılan SCC listesi iki sürümde aynıdır (`restricted-v3` ve `nested-container` dahil; kaynaktan kapatıldı). `FailedScheduling` ileti biçimleri (Kubernetes 1.35 ↔ 1.36) **doğrulanmalı**.

## 6. Mimari

**Kiracı yönetimi zinciri** — bloğun ana haritası:

```mermaid
flowchart LR
    K["Kim?<br/>User, Group, SA"] --> N["Ne yapabilir?<br/>RBAC"]
    N --> C["Nasıl çalışır?<br/>SCC, PSA"]
    C --> Q["Ne kadar?<br/>Quota, LimitRange, CRQ"]
    Q --> W["Nerede?<br/>selector, taint, affinity,<br/>priority, PDB"]
    W --> P["Hazır proje<br/>şablon + self-provisioner"]
```

**İstek yolunda Blok A'nın durakları** (M09 5.6'nın tekrarı):

```mermaid
flowchart LR
    R["oc / Pod / CI"] --> AN["Kimlik doğrulama<br/>OAuth token, SA token,<br/>sertifika"]
    AN -->|401| X1["Unauthorized"]
    AN --> AZ["Yetkilendirme<br/>RBAC"]
    AZ -->|403 cannot| X2["Forbidden"]
    AZ --> AD["Admission<br/>LimitRange (mutasyon), SCC,<br/>PSA warn/audit, Quota,<br/>PriorityClass, proje node seçicisi"]
    AD -->|forbidden| X3["Ret"]
    AD --> E["etcd"] --> S["Scheduler<br/>filtre → puan → bağlama"]
    S -->|"uygun node yok"| X4["Pending +<br/>FailedScheduling"]
```

**HTPasswd veri akışı:**

```mermaid
flowchart LR
    F["htpasswd dosyası<br/>(yerel, mod 600)"] -->|"oc set data"| S["Secret htpass-secret<br/>ns: openshift-config<br/>anahtar: htpasswd"]
    S --> O["OAuth/cluster<br/>identityProviders"]
    O --> A["authentication<br/>Operator"]
    A -->|"yeniden yayılım"| P["oauth-openshift<br/>Pod'ları"]
    P -->|"oc login"| T["Erişim token'ı<br/>+ User + Identity"]
```

**SCC karar akışı:**

```mermaid
flowchart TB
    POD["Pod isteği<br/>(kullanıcı + SA)"] --> L["Kullanıcının ve SA'nın<br/>erişebildiği SCC'ler"]
    L --> SORT["Sırala: öncelik →<br/>en kısıtlı → ad"]
    SORT --> V{"Pod'u doğrulayan<br/>ilk SCC?"}
    V -- var --> OK["Kabul<br/>openshift.io/scc annotation'ı"]
    V -- yok --> NO["Ret: unable to validate<br/>against any SCC"]
```

**Kota katmanları:**

```mermaid
flowchart TB
    subgraph CRQ["ClusterResourceQuota (ekip toplamı)"]
      subgraph RQ1["ResourceQuota (proje A)"]
        LR1["LimitRange<br/>(container varsayılanı / min / max)"]
      end
      subgraph RQ2["ResourceQuota (proje B)"]
        LR2["LimitRange"]
      end
    end
```

**Proje şablonu montaj hattı:**

```mermaid
flowchart LR
    REQ["oc new-project"] --> SP{"self-provisioner?"}
    SP -- hayır --> MSG["Forbidden +<br/>projectRequestMessage"]
    SP -- evet --> TPL["openshift-config/<br/>project-request"]
    TPL --> PR["Project + admin RB"]
    TPL --> QL["Quota + LimitRange"]
    TPL --> AV["auditors view RB"]
    TPL --> NP["NetworkPolicy seti"]
```

Slayt destesindeki diyagramların tam listesi `slides/outline.md` içinde yer alacaktır (16 diyagram; plan `M10-A`).

## 7. Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu

| Konu | Durum | Not |
|---|---|---|
| OpenShift Local'ı GCP VM içinde çalıştırmak (`ENV-01 (GCP VM)`) | **Deneysel — desteklenmiyor** | Kursun ana ortamı; iç içe sanallaştırma resmî olarak desteklenmez |
| Varsayılan `ClusterRole`'leri değiştirmek | Desteklenmez | API sunucusu başlangıçta varsayılana döndürür; yeni rol yazın |
| Varsayılan SCC'leri düzenlemek veya silmek | Desteklenmez | CVO yeniden oluşturur; yeni SCC yazın |
| `self-provisioners` bağını silmek | Önerilmez | Öznesini boşaltın, `autoupdate: "false"` |
| `kubeadmin`'e kalıcı olarak dayanmak | Önerilmez | Bir IdP ve başka bir cluster-admin tanımlayıp `kubeadmin`'i kaldırın (M31) |
| HTPasswd'yi üretimde tek kimlik kaynağı yapmak | Önerilmez | Kurumsal IdP (LDAP, OIDC) ve grup eşitlemesi (M31) |
| Tek node'da `NoExecute` taint'i | Yapmayın | Çalışan platform Pod'ları tahliye edilir |
| `privileged` SCC'yi uygulama SA'sına vermek | Yapmayın | Bu kursta hiçbir labda verilmez |

**Developer Sandbox'ta yapılamayanlar:**

| İşlem | Neden |
|---|---|
| `oc get users`, `groups`, `identities` | Cluster-admin ister |
| `ClusterRole`, `ClusterRoleBinding` oluşturmak | Cluster-admin ister |
| `--as` ile kimliğe bürünme | `impersonate` yetkisi yok |
| Kota, `LimitRange` oluşturmak/değiştirmek | Kota yönetici aracıdır; okunabilir |
| Proje açmak, şablon, `self-provisioner` | Sandbox projeleri hazır verilir |
| SCC bağları, node etiketi, `PriorityClass` | Cluster-admin ister |

Sandbox'ta size verilen proje rolünün (`admin` mı `edit` mi) **doğrulanmalı** olduğu M06 ile ortak bir açık maddedir.

## 8. Uygulamalı Çalışma

| Lab | Başlık | Süre | Tür | Ortam | Yetki |
|---|---|---|---|---|---|
| [LAB-10-01](labs/LAB-10-01-oc-for-administrators.md) | Yönetici Gözüyle `oc`: Çıktı Biçimleri, `oc adm`, `patch`, Kimliğe Bürünme | 35 dk | rehberli | `ENV-01` (Bölüm A: `ENV-00`'da da) | Bölüm A developer; Bölüm B cluster-admin |
| [LAB-10-02](labs/LAB-10-02-htpasswd-users-groups.md) | HTPasswd Kimlik Sağlayıcısı, Kullanıcılar ve Gruplar | 35 dk | rehberli | `ENV-01` | cluster-admin |
| [LAB-10-03](labs/LAB-10-03-rbac-least-privilege-matrix.md) | RBAC: En Az Yetkili Rol Matrisi | 55 dk | rehberli | `ENV-01` (okuma adımları `ENV-00`'da da) | cluster-admin; doğrulama lab kullanıcılarıyla |
| [LAB-10-04](labs/LAB-10-04-serviceaccounts-and-scc.md) | ServiceAccount, Token ve SCC | 45 dk | rehberli | `ENV-01` | cluster-admin (SCC bağı); iş yükü developer kimliğiyle |
| [LAB-10-05](labs/LAB-10-05-quotas-limitranges-clusterquota.md) | ResourceQuota, LimitRange ve ClusterResourceQuota | 35 dk | rehberli | `ENV-01` (okuma `ENV-00`'da da) | cluster-admin (kota); deneme developer kimliğiyle |
| [LAB-10-06](labs/LAB-10-06-project-template-self-service.md) | Project Template ile Self-Servis ve Varsayılan NetworkPolicy | 40 dk | rehberli | `ENV-01` | cluster-admin |
| [LAB-10-07](labs/LAB-10-07-pod-placement-scheduling.md) | Pod Yerleşimi: Seçici, Taint, Affinity, Öncelik ve PDB | 35 dk | rehberli | `ENV-01` (tek node, kısıtlı); `ENV-07` örnek çıktı | cluster-admin (node etiketi, `PriorityClass`); iş yükü developer kimliğiyle |
| [LAB-10-08](labs/LAB-10-08-namespace-as-a-service-challenge.md) | Challenge: Namespace-as-a-Service v1 | 50 dk | challenge | `ENV-01` | cluster-admin; proje içi işler Team B kullanıcılarıyla |

Toplam: 330 dk (Operator yayılım beklemeleri ölçülmedi). Blok B'nin labları `LAB-10-09` … `LAB-10-16` olarak ayrılmıştır.

**Sıra bağımlılığı:** LAB-10-02'nin kullanıcıları (`ayse`, `zeynep`, `mehmet`, `can`, `denetci`) ve grupları (`team-a-dev`, `team-a-ops`, `team-a-leads`, `auditors`) LAB-10-03 … LAB-10-08'de kullanılır. Bu kullanıcılar ve gruplar blok sonuna kadar kalır; tam sıfırlama LAB-10-08'in sonundadır. Tek oturumda bitmeyecekse durum korunur; her labın ön kontrolü kullanıcıların ve grupların varlığına bakar.

Her labda bir **"Üretimde bu nasıl olur"** kutusu, bir **"Paylaşımlı sınıf varyantı"** (cluster genelini değiştiren lablarda) ve bir **Eğitmen Notu** bulunur. Yardımcı dosyalar `labs/files/lab-10-NN/` altındadır; LAB-10-03'teki `check-matrix.sh` rol matrisini toplu sınar.

## 9. Günlük Operasyon ve Güvenlik

### Günlük operasyon

- **Erişim gözden geçirme rutini** (ayda bir): `cluster-admin` bağlarının sayımı ve gerekçesi; kişiye doğrudan verilmiş `ClusterRoleBinding`'ler; `who-can` ile hassas işlemler (`delete secrets`, `create pods/exec`); `self-provisioners` bağının özneleri; SCC bağları (`oc get clusterrolebindings,rolebindings -A -o wide | grep 'system:openshift:scc'`).
- **Grupla yönetim:** İşe giriş/çıkış yalnızca grup üyeliğiyle yapılır; ayrılan kullanıcı için grup, kimlik sağlayıcı, `User`, `Identity` ve token adımları eksiksiz uygulanır (5.4).
- **Kota izleme:** `oc describe quota` ve `AppliedClusterResourceQuota` ile doluluk; sık dolan kotalar kapasite planlamasının girdisidir (M32).

### Güvenlik

- **Acil erişim (break-glass):** OAuth bozulduğunda (yanlış HTPasswd güncellemesi, IdP kesintisi) sertifikalı `system:admin` kubeconfig'i tek yoldur. OpenShift Local'da `~/.crc/machines/crc/kubeconfig`; gerçek kurulumda kurulum dizinindeki `auth/kubeconfig`. Bu dosya cluster'ın anahtarıdır: kopyalanmaz, paylaşılmaz, repoya girmez; nerede saklandığı yazılı olmalıdır.
- **Token hijyeni:** Erişim token'ı paroladır: `oc whoami -t` paylaşılan ekranda çalıştırılmaz, `-v=8` ve üstü çıktılar (Authorization başlığı içerir) kanıta girmez. İşi biten lab oturumları `oc logout` ile kapatılır (dosyayı silmek token'ı geçersiz kılmaz).
- **Denetim izi:** "Bu bağı kim kurdu?" sorusunun yanıtı API denetim günlüğündedir (M33-A).

## 10. Otomasyon

Kural: **önce elle, sonra bildirimsel.** Lablarda her işlem önce `oc adm policy` veya `oc create` ile yapılır, ardından YAML karşılığı gösterilir:

| Lab | YAML karşılıkları |
|---|---|
| LAB-10-03 | `labs/files/lab-10-03/`: `Role deployer`, `ClusterRole m10-quota-viewer`, bağlar; `rbac-matrix.tsv` + `check-matrix.sh` |
| LAB-10-04 | `labs/files/lab-10-04/`: SA'lı Deployment, root isteyen iş yükü, `use` fiilli Role + RoleBinding |
| LAB-10-05 | `labs/files/lab-10-05/`: `ResourceQuota`, `LimitRange`, `ClusterResourceQuota` |
| LAB-10-06 | `labs/files/lab-10-06/`: proje şablonu, NetworkPolicy test uygulaması |
| LAB-10-07 | `labs/files/lab-10-07/`: `PriorityClass`'lar, anti-affinity, topology spread, PDB |
| LAB-10-08 | `labs/files/lab-10-08/`: tasarım belgesi şablonu |

Cluster kapsamlı her kurs nesnesi `course=m10` etiketi taşır; temizlik `-l course=m10` ile yapılır. Bu YAML'lar M10-B'de Kustomize overlay'ine, M29'da GitOps deposuna taşınır. Blok A için planlanan yardımcı betikler (`scripts/m10/seed-users.sh`, `verify-rbac-matrix.sh`, `verify-naas.sh`, `reset-block-a.sh`) henüz yazılmadı; lablardaki el ile adımlar onların yerine geçer.

## 11. Sık Karşılaşılan Sorunlar ve Sorun Giderme

**`Forbidden` iletisini okumak:** `User "zeynep" cannot delete resource "deployments" in API group "apps" in the namespace "m10-a-prod"` (örnek). İletide dört parça vardır: **kim** (`zeynep`), **hangi fiil** (`delete`), **hangi kaynak ve API grubu** (`deployments`, `apps`), **hangi namespace**. Eksik kural tam olarak budur.

**"Rol verdim ama çalışmıyor" kontrol sırası:**

1. Bağ doğru projede mi? (`-n` unutuldu mu?) → `oc get rolebindings -n <proje> -o wide`
2. Bağ doğru özneye mi? (kullanıcı/grup adı, `-z` ile SA) → `oc describe rolebinding <ad> -n <proje>`
3. Rol doğru mu? `--role-namespace` gerekiyordu da `ClusterRole`'e mi bağlandı? Kuralda API grubu doğru mu (`deployments` → `apps`)?
4. Kullanıcı grubun üyesi mi? → `oc get group <grup>`
5. `--as` ile sınadıysanız `--as-group` verdiniz mi? Gerçek girişle deneyin.

| Belirti | Olası neden | İlk komut |
|---|---|---|
| `unable to validate against any security context constraint` | İş yükü root veya host erişimi istiyor; SA'nın uygun SCC'si yok | `oc adm policy scc-subject-review -u system:serviceaccount:<proje>:<sa> -f pod.yaml`; `oc get rs` olayları |
| Deployment var, Pod yok | Kota veya SCC reddi ReplicaSet'te | `oc describe rs -l app=…`; `oc get events --field-selector reason=FailedCreate` |
| `must specify limits.cpu…` | Hesaplama kotası var, `LimitRange` yok, Pod değer yazmamış | `oc get limitrange`; Pod'a istek/sınır ekleyin |
| Pod `Pending`, `FailedScheduling` | Seçici, taint, kaynak, anti-affinity | `oc get events --field-selector reason=FailedScheduling` |
| HTPasswd güncellemesinden sonra giriş yok | Yayılım bitmedi; Secret anahtar adı yanlış; dosya `-c` ile sıfırlandı | `oc get co authentication`; `oc describe secret htpass-secret -n openshift-config` (yalnızca anahtar adlarını ve boyutlarını gösterir; içeriği basmaz) |
| Aynı adla yeniden açılan kullanıcı giremiyor | Eski `Identity` kaldı | `oc get identity`; `oc delete identity developer:<ad>` |
| Yeni projede şablon nesneleri yok | `projectRequestTemplate` ayarlanmadı; `oc create namespace` kullanıldı | `oc get project.config.openshift.io cluster -o jsonpath='{.spec}'` |
| `self-provisioners` özneleri geri geldi | `autoupdate` annotation'ı `false` değil | `oc describe clusterrolebinding.rbac self-provisioners` |

## 12. Gerçek Hayat Senaryosu

**"Denetim bulgusu: 14 kullanıcıda `cluster-admin` var."**

Bir bankanın iç denetim raporu, üretim cluster'ında 14 kişinin doğrudan `cluster-admin` taşıdığını, bunların 5'inin artık şirkette çalışmadığını ve kimin neden bu yetkiye sahip olduğunun belgelenmediğini söylüyor. Platform ekibinden 30 gün içinde bir düzeltme planı isteniyor.

1. **Envanter:** `oc get clusterrolebindings -o json` ile `cluster-admin`'e başvuran bütün bağları ve öznelerini çıkarın (`jsonpath` süzgeci; LAB-10-03 Adım 8). Her özne için: kişi mi, grup mu, SA mı; hâlâ aktif mi; son ne zaman giriş yaptı (denetim günlüğü, M33-A)?
2. **Acil temizlik:** Ayrılan 5 kişinin bağlarını, `User` ve `Identity` kayıtlarını ve token'larını kaldırın (5.4). Kimlik sağlayıcıdaki hesapları da kapatın.
3. **Gerçek ihtiyacı sorun:** Kalan 9 kişinin hangi işler için `cluster-admin`'e ihtiyaç duyduğunu çıkarın. Tipik sonuç: 2 kişi gerçekten platform yöneticisi, 4 kişi yalnızca birkaç projede `admin`, 3 kişi yalnızca okuma (`cluster-reader`) istiyor.
4. **Gruplara taşıyın:** `platform-admins` (cluster-admin), `team-x-leads` (projelerinde `admin`), `auditors` (`cluster-reader` + özel kota okuyucu). Kişiye doğrudan bağ kalmaz.
5. **Günlük işi ayırın:** Platform yöneticileri günlük işlerini sıradan hesaplarla yapar; gerektiğinde `sudoer` ile `--as=system:admin` kullanır (5.2). Böylece yönetici işlemleri denetim günlüğünde ayrıca görünür.
6. **Kanıtlayın ve sürdürün:** Yeni modelin matrisini `can-i` ile kanıtlayın; bağları YAML olarak Git'e koyun (M29); ayda bir erişim gözden geçirmesi takvime girer (bölüm 9). Bir sonraki denetimde rapor: "cluster-admin: 1 grup, 2 üye, gerekçeli."

## 13. Mini Proje

### Namespace-as-a-Service v1 (PRJ-02 adım 1)

LAB-10-08'de Team B için kurduğunuz düzeni bir paket haline getirin. `naas/` adlı bir dizinde:

- Proje şablonu (kota, `LimitRange`, denetçi bağı, varsayılan NetworkPolicy seti).
- Grup ve rol YAML'ları (`deployer` Role'ü, bağlar; kişiye bağ yok).
- İki kota profili: "küçük" ve "orta".
- CI ServiceAccount'u ve dar rol bağı.
- `naas-design.md`: persona × yetki matrisi, sınırlar ve gerekçeleri, onboarding ("yeni ekip nasıl eklenir"), offboarding ("ekipten ayrılan kullanıcı nasıl çıkarılır"), bilinen açıklar.
- Kabul kontrolü çıktısı (LAB-10-08'deki 15 madde; token, parola, kubeconfig içermeden).

**Değerlendirme ölçütleri** (`instructor/rubric.md`): en az yetki (kişiye bağ yok, gereksiz cluster yetkisi yok), kanıt (matrisin tamamı `can-i` ile), sınırların çalışması (kota, limit, ağ), tekrarlanabilirlik (sıfırdan kurulabiliyor), geri alınabilirlik, belgenin açıklığı.

Bu paket M10-B'de Kustomize overlay'ine dönüşür, M29'da Git'ten yönetilir, M31'de gruplar kimlik sağlayıcıdan gelir, M33-A'da denetlenir.

## 14. Değerlendirme

- **Quiz:** [`quiz.md`](quiz.md) (Blok A: 31 puanlı soru + 6 sözlü mülakat sorusu; 100 puan, geçme notu 70; cevap anahtarı `instructor/quiz-answers.md`. Blok B soruları Blok B ile eklenecek).
- **Hızlı not sayfası:** [`cheatsheet.md`](cheatsheet.md) (Blok A sayfası; `(CA)` cluster-admin gerektiren komutları işaretler. Blok B sayfası Blok B ile eklenecek).
- **Mülakat soruları (Seviye 2):** Yanıtlarınızı yazın; model yanıtlar `instructor/challenge-solutions.md` sonundadır.
  1. "`Role` ile `ClusterRole` arasındaki fark nedir? `ClusterRole` + `RoleBinding` deseni neden en sık kullanılan desendir?"
  2. "SCC ile Pod Security Admission arasındaki fark nedir? OpenShift'te ikisi nasıl birlikte çalışır?"
  3. "Projede kota var, Deployment başarıyla oluştu ama Pod yok. Nereye bakarsınız?"
  4. "Bir ServiceAccount token'ını nasıl dar tutarsınız?"
  5. "Bir kullanıcının bir işlemi neden yapabildiğini nasıl bulursunuz?"
  6. "Root olarak çalışmak isteyen bir üçüncü taraf image'ı için seçenekleriniz ve tercihiniz nedir?"

## 15. Kaynaklar

Resmî belgeler `openshift/openshift-docs` deposunun `enterprise-4.22` ve `enterprise-5.0` dallarından okundu (docs.redhat.com otomatik erişime kapalı). Aksi belirtilmedikçe dosya iki dalda aynıdır. Doğrulama tarihi: **2026-12-10**.

**Kimlik ve RBAC:**

- `modules/rbac-overview.adoc`, `rbac-users.adoc`, `rbac-groups.adoc`, `rbac-local-role-binding-commands.adoc`, `rbac-cluster-role-binding-commands.adoc`, `rbac-creating-local-role.adoc`, `rbac-default-projects.adoc`, `unauthenticated-users-cluster-role-binding-con.adoc` — <https://github.com/openshift/openshift-docs/tree/enterprise-5.0/modules>
- `modules/identity-provider-htpasswd-update-users.adoc`, `identity-provider-htpasswd-secret.adoc`, `identity-provider-htpasswd-cr.adoc`, `authentication-kubeadmin.adoc`
- `authentication/impersonating-system-admin.adoc`

**ServiceAccount, SCC, PSA:**

- `authentication/understanding-and-creating-service-accounts.adoc`, `using-service-accounts-in-applications.adoc`, `bound-service-account-tokens.adoc`
- `authentication/managing-security-context-constraints.adoc` (`modules/security-context-constraints-about.adoc`, `security-context-constraints-*.adoc`)
- Varsayılan SCC manifest'leri ve `system:openshift:scc:*` bağları: `openshift/cluster-kube-apiserver-operator` `release-4.22`/`release-5.0` → `bindata/bootkube/scc-manifests/`
- `modules/security-context-constraints-psa-about.adoc`, `security-context-constraints-psa-synchronization.adoc`

**Kota, proje, ağ:**

- `modules/quotas-requiring-explicit-quota.adoc`, `quotas-selecting-projects.adoc`, `quotas-scopes.adoc`
- `modules/modifying-template-for-new-projects.adoc`, `disabling-project-self-provisioning.adoc`, `customizing-project-request-message.adoc`
- `modules/nw-networkpolicy-project-defaults.adoc`, `nw-networkpolicy-multitenant-isolation.adoc`

**Zamanlama:**

- `nodes/scheduling/nodes-scheduler-node-selectors.adoc`, `nodes-scheduler-taints-tolerations.adoc`, `nodes-scheduler-pod-affinity.adoc`, `nodes-scheduler-pod-topology-spread-constraints.adoc`
- `modules/nodes-scheduler-node-selectors-project.adoc`, `nodes-pods-priority-about.adoc`, `nodes-pods-priority-preempt-about.adoc`, `nodes-pods-pod-disruption-about.adoc`

**Kaynak kodu:**

- `openshift/oc` `release-4.22`: `pkg/cli/admin/policy/modify_scc.go`, `modify_roles.go`, `subject_review.go`, `review.go`; `pkg/cli/set/data.go`; `pkg/cli/extract/extract.go`; `pkg/cli/admin/groups/new/new.go`; `pkg/cli/admin/project/new_project.go` — <https://github.com/openshift/oc/tree/release-4.22/pkg/cli>
- `openshift/openshift-apiserver` `release-4.22`: `pkg/project/apiserver/registry/projectrequest/delegated/sample_template.go`
- `crc-org/snc` `release-5.0` / `release-4.22`: `oauth_cr.yaml`, `snc.sh`, `install-config.yaml` — <https://github.com/crc-org/snc>
- `crc-org/crc` `v2.65.0`: `pkg/crc/cluster/kubeadmin_password.go` — <https://github.com/crc-org/crc>
- Kubernetes `release-1.35`: `staging/src/k8s.io/apiserver/pkg/endpoints/filters/impersonation/impersonation.go`, `pkg/apis/authentication/validation/validation.go` (token asgari süresi), `staging/src/k8s.io/kubectl/pkg/cmd/create/create_token.go`

**Kubernetes belgeleri:**

- RBAC (yetki yükseltme engeli, aggregation) — <https://kubernetes.io/docs/reference/access-authn-authz/rbac/>
- Pod Security Admission — <https://kubernetes.io/docs/concepts/security/pod-security-admission/>
- Scheduling, preemption, eviction — <https://kubernetes.io/docs/concepts/scheduling-eviction/>
- Disruptions — <https://kubernetes.io/docs/concepts/workloads/pods/disruptions/>

## 16. Kabul Kriterleri ve Doğrulama Durumu

- [ ] Sekiz labın her biri sahibi tarafından en az bir kez `ENV-01 (GCP VM)` üzerinde (5.0.0 ve mümkünse 4.22.14) çalıştırıldı; temizlenmiş çıktılar `evidence/LAB-10-NN/` altında (parola, token, kubeconfig içermeden).
- [ ] Bütün "doğrulanmalı" maddeleri kapatıldı veya `instructor/field-notes.md`'de gerekçesiyle açık bırakıldı.
- [ ] `scripts/m10/` betikleri (`seed-users.sh`, `verify-rbac-matrix.sh`, `verify-naas.sh`, `reset-block-a.sh`) yazıldı ve statik olarak doğrulandı.
- [ ] Taint, topology spread ve preemption "Örnek çıktı"ları `ENV-07` kanıtıyla değiştirildi.
- [x] Slayt (`slides/outline.md`, Blok A destesi), quiz ve cheat sheet (Blok A bölümleri) üretildi.
- [ ] Blok B yazıldı (bölüm 18).

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Ortam | — (hedef: `ENV-01 (GCP VM)`, OpenShift Local 2.65.0 / 5.0.0 ve 2.64.0 / 4.22.14) |
| Kanıt | — (`evidence/LAB-10-*` henüz yok) |
| Statik kontrol | `labs/files/lab-10-03/check-matrix.sh` için `bash -n` sözdizimi denetimi (`STATICALLY_VALIDATED`); manifestler şemalara göre yazıldı, `--dry-run` ile denenmedi |
| Açık engeller | Çalışan cluster provası bekleniyor (T-259). Tek node'da taint/preemption yalnızca okunur (K-M10A-3) |

## 17. Resmî Doküman Eşlemesi

| Resmî doküman bölümü | Bu blokta | Derinlik |
|---|---|---|
| Authentication and authorization → Understanding authentication, Understanding identity provider configuration | 5.3, 5.4 | Kavram; IdP türleri M31 |
| Authentication and authorization → Configuring an htpasswd identity provider | 5.4, LAB-10-02 | Tam |
| Authentication and authorization → Using RBAC to define and apply permissions | 5.5–5.7, LAB-10-03 | Tam |
| Authentication and authorization → Understanding and creating service accounts; Using service accounts in applications | 5.8, LAB-10-04 | Tam |
| Authentication and authorization → Using bound service account tokens | 5.8, LAB-10-04 | Kavram + `oc create token`; ayrıntı M33-A |
| Authentication and authorization → Managing security context constraints | 5.9, LAB-10-04 | Tam (verme yolları); özel SCC M33-A |
| Authentication and authorization → Understanding and managing pod security admission | 5.10, LAB-10-04 | Giriş; ayrıntı M33-A |
| Authentication and authorization → Impersonating the system:admin user | 5.2, LAB-10-01 | Tam |
| Building applications → Projects (working with projects, configuring project creation) | 5.13, LAB-10-06 | Tam |
| Building applications → Quotas (per project, across multiple projects) | 5.11, 5.12, LAB-10-05 | Tam |
| Scalability and performance → Compute resource quotas | 5.11 | Kavram |
| Postinstallation configuration → Preparing for users | 5.3–5.7, 5.13 | Uygulama |
| Nodes → Controlling pod placement onto nodes (selectors, taints, affinity, topology spread, project node selector) | 5.14, LAB-10-07 | Tam (tek node kısıtlı); descheduler ve secondary scheduler M32 |
| Nodes → Working with pods (priority/preemption, pod disruption budgets) | 5.14, LAB-10-07 | Tam (preemption okuma) |
| Nodes → Jobs and DaemonSets | 5.14 | Kısa tekrar |
| Networking → Network policy (project defaults, multitenant isolation) | 5.13, LAB-10-06 | Hazır manifest; ayrıntı M14 |
| CLI tools → OpenShift CLI (`oc adm` başvurusu) | 5.2, LAB-10-01, `docs/oc-quick-reference.md` | Uygulama |
| Support → Managing your cluster resources | 5.2 | Atıf |

## 18. Blok B — Platform Servisleri

> **Not:** Blok B (`LAB-10-09` … `LAB-10-16`) bu ders notunun devamı olarak **ayrıca yazılacaktır**. Kapsamı: Operator'lar ve OLM, OLM v1 (`ClusterExtension`), Kustomize, Helm ve OpenShift `Template` ile bildirimsel yönetim, dahili registry, Web Console yapılandırması, izleme temelleri (`oc adm top`, alarm ve pano okuma), `must-gather` ve destek verisine giriş. Blok A'nın çıktısı olan Namespace-as-a-Service v1 paketi, Blok B'de Kustomize overlay'ine dönüştürülür.
