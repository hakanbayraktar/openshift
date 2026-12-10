# M10 — Değerlendirme Ölçütleri (Blok A)

Bu dosya M10 Blok A'nın üç yazılı teslimini değerlendirmek için kullanılır:

- **1.** Mini proje: Namespace-as-a-Service v1 paketi (README 13; `naas/` dizini + `naas-design.md`).
- **2.** LAB-10-08 challenge: Team B kurulumu, kabul kontrolü tablosu ve tasarım belgesi (`~/m10/lab-10-08/naas-design.md`).
- **3.** Lab kanıtları: LAB-10-01 raporları, LAB-10-03 matris ve `check-matrix.sh` çıktısı, LAB-10-04, LAB-10-05, LAB-10-06 ve LAB-10-07 notları.

Model yanıtlar: `challenge-solutions.md`.

> **Not:** Kursun geçme ölçütü (K-08) henüz karara bağlanmadı. Aşağıdaki eşikler **geçici öneridir**; sahibin kararından sonra güncellenecektir.

## İçindekiler

0. Bütün teslimler için geçit ölçütleri
1. Mini proje: Namespace-as-a-Service v1
2. LAB-10-08 challenge
3. Lab kanıtları
4. Geri bildirim örnekleri

---

## 0. Bütün teslimler için geçit ölçütleri

| Ölçüt | Karşılanmazsa |
|---|---|
| **Sır yok:** lab parolaları, HTPasswd dosyası veya satırları (bcrypt özetleri dahil), erişim token'ı (`oc whoami -t`, `$TOKEN` değeri, `-v=8/9` çıktısındaki `Authorization` başlığı), kubeconfig içeriği (`~/m10/kc/*`), `kubeadmin` parolası, `system:admin` kubeconfig'i | Teslim değerlendirilmez. Öğrenciye özel bildirim; token sızdıysa `oc logout` ile geçersiz kılınması, parola sızdıysa lab kullanıcısının parolasının değiştirilmesi (LAB-10-02 döngüsü) istenir |
| **Kişisel veri yok:** GCP proje kimliği, harici IP, gerçek kullanıcı adı, e-posta. Yer tutucu kullanılır (`<GENEL_IP>`, `<KULLANICI>`). Lab kullanıcı adları (`ayse`, `elif` …) ve `api.crc.testing` serbesttir | Düzeltilene kadar bekletilir |
| **Uydurma çıktı yok:** `can-i` sonuçları ve kabul tablosu öğrencinin kendi çalıştırmasından gelir; çalıştıramadığı satıra "çalıştırılamadı: neden" yazar. Lab dosyasındaki "Örnek çıktı" kopyalanmışsa satır geçersizdir | İlgili satır "Yetersiz" |
| **Güvenlik kontrolünü kapatarak "çözme" yok:** `default` SA'ya SCC, herhangi bir SA'ya `privileged`, sorun gidermek için kota/`LimitRange` silmek, kişiye `cluster-admin` | İlgili ölçüt "Yetersiz" ve bireysel geri bildirim |
| **Geri alma yapıldı:** LAB-10-06 Adım 9 ve LAB-10-08 tam sıfırlama doğrulama çıktıları teslimde (veya eğitmen tarafından görüldü) | Teslim "eksik" sayılır; sıfırlama tamamlanınca değerlendirilir |

## 1. Mini proje: Namespace-as-a-Service v1

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **En az yetki** | Kişiye doğrudan rol bağlaması (RoleBinding; kısaca "bağ"; şablonun `admin` bağı dahil, gerekçesiz) veya gereksiz cluster kapsamlı yetki (ör. ekibe `ClusterRoleBinding`) var | Bütün bağlar gruplara veya SA'ya; cluster kapsamlı tek bağ `self-provisioner` (ve gerekçeli kota okuyucu); `edit` prod'da yok | Her bağın gerekçesi belgede; `deployer` gibi dar roller kural kural açıklanmış; şablonun kişisel `admin` bağı için süreç (grup bağıyla değiştirme) yazılı |
| 2 | **Kanıt** | Matrisin yarısından azı `can-i` ile sınanmış | Matrisin tamamı (en az 12 hücre, izin ve ret dengeli) `can-i` ile; en az bir gerçek giriş kontrolü | Matris `check-matrix.sh` biçiminde TSV + çıktısıyla; SA hücreleri `system:serviceaccount:…` ile; `who-can` ile hassas işlem denetimi |
| 3 | **Sınırların çalışması** | Kota/LimitRange/ağ sınırlarından biri yok veya sınanmamış | Proje kotası, `LimitRange`, ekip kotası ve NetworkPolicy var ve her biri bir denemeyle gösterilmiş | Ekip kotasının değeri proje kotalarının toplamıyla gerekçelendirilmiş; iki kota profili (küçük/orta) tanımlı; ağ sınaması üç yönlü (aynı proje, başka proje, router) |
| 4 | **Tekrarlanabilirlik** | Yalnızca elle yapılmış komut geçmişi | `naas/` dizinindeki YAML'lar ve kısa bir uygulama sırasıyla sıfırdan kurulabiliyor | Kurulum sırası bir betik veya Kustomize yapısına hazır (M10-B'ye köprü); şablon `oc process --local` ile sınanmış |
| 5 | **Geri alınabilirlik** | Geri alma adımları yok | Kaldırma adımları ve doğrulaması yazılı | Geri alma sonrası durumun yedekle karşılaştırması (`project.config`, `self-provisioners`) belgede |
| 6 | **Belgenin açıklığı** | Personalar, sınırlar veya bilinen açıklar bölümü yok | Bütün bölümler dolu; onboarding ve offboarding adımları komutlarıyla | Bilinen açıklar her biri hedef modülle (M14, M31, M32, M33-A) eşlenmiş; terimler `docs/glossary.md` ile tutarlı |

**Geçici geçme eşiği:** 6 ölçütün en az 4'ü "Yeterli" veya üstü; 1 ve 2 numaralı ölçütler "Yetersiz" olamaz.

**Proje hattı bağlantısı:** "İyi" düzeyindeki paket M10-B'de Kustomize overlay'ine, M29'da GitOps deposuna dönüştürülür; M33-A kiracı izolasyon denetiminin girdisidir. Öğrenciye bunu söyleyin.

## 2. LAB-10-08 challenge

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Kabul tablosu** | 15 maddeden 10'dan azı PASS | 15 maddenin 13'ü veya fazlası PASS; FAIL'lerin nedeni yazılı | 15/15 PASS + gerçek giriş kontrolü (`elif` → `new-project` `Forbidden` + ileti) |
| 2 | **Self-servis yolu** | Projeler `kubeadmin` ile açılmış veya `oc create namespace` kullanılmış | `deniz` projeleri gerçek girişle açmış; şablon nesneleri var | Bağların çoğunu `deniz` kurmuş; `deniz`'in yapamadıkları (kota, etiket, CRQ) belgede doğru listelenmiş |
| 3 | **Kişiye bağ yok** | Şablonun `admin` bağı duruyor ve gerekçe yok | Kişisel `admin` bağı grup bağıyla değiştirilmiş (madde 7 boş) | Sıranın önemi (önce grup bağı) belgede açıklanmış |
| 4 | **CI ServiceAccount'u** | SA yok veya `edit`/`admin` almış | SA yalnızca `deployer` ile; 10 dakikalık token `200`/`403` ayrımını gösteriyor; token kayda girmemiş | Token'ın neden kısa ömürlü ve neden ekrana basılmadığı açıklanmış |
| 5 | **Tasarım belgesi** | "Bilinen açıklar" bölümü yok | Bütün bölümler dolu; en az üç bilinen açık | Açıklar hedef modüllerle eşlenmiş; ek görev 3 (egress) belgeye işlenmiş |
| 6 | **Tam sıfırlama** | Yapılmamış veya doğrulama çıktısı yok | Doğrulama çıktısı beklenen durumda | Sıfırlama sonrası farkı yedekle karşılaştırmış; `~/m10` yerel dosyaları silinmiş |

**Geçici geçme eşiği:** 1, 3 ve 6 numaralı ölçütler "Yeterli" veya üstü.

## 3. Lab kanıtları

| Teslim | Yeterli | İyi |
|---|---|---|
| LAB-10-01 raporları (`report-pods.txt`, `report-scc.txt`, `report-projects.txt`, `report-co.txt`) | Beklenen sütunlar var; `oc patch` değişikliği `jsonpath` ile okunmuş; `--as` ile 403 kanıtı | Challenge raporları; `--as` ile `--as-group` farkı kendi cümleleriyle açıklanmış |
| LAB-10-02 notları | Kullanıcılar gerçek girişle doğrulanmış; `oc get users,identities,groups` özeti (sırsız); `developer` girişi bozulmamış | Silme döngüsünde `User`/`Identity`/token adımlarının neden gerektiği açıklanmış; yayılım süresi ölçülmüş |
| LAB-10-03 matris ve `check-matrix.sh` çıktısı | Kâğıt matrisi önce doldurulmuş; 16 satırlık çıktı; kasıtlı fazla yetki bulunup geri alınmış | Yanılınan hücreler (`edit` Secret okur, `admin` kota yazamaz) not edilmiş; Challenge 1'in beş hücresi |
| LAB-10-04 notları | 200/403 ayrımı; SCC reddi iletisi; özel SA ile `anyuid` + `openshift.io/scc` annotation'ı; `default` SA'ya SCC verilmediği kontrolü | `add-scc-to-user` `-n` ile/`-n` olmadan farkı kendi çıktısıyla; PSA etiket değişimi gözlemi |
| LAB-10-05 notları | Dört belirti (istek yok reddi, varsayılan, üst sınır reddi, ReplicaSet `FailedCreate`) ve ekip kotası reddi | `AppliedClusterResourceQuota` okunmuş; Challenge 2'nin `LimitRange` ilişkisi açıklanmış |
| LAB-10-06 notları | Dört nesne türü yeni projede; eski proje ve `create namespace` etkilenmemiş; `self-provisioner` sınırlaması; **geri alma doğrulaması** | NetworkPolicy üç yönlü sınama; Route gözlemi `field-notes`'a uygun biçimde yazılmış |
| LAB-10-07 notları | `FailedScheduling` iletisi okunup neden yazılmış; anti-affinity ve spread farkı; PDB değerleri | Tek node sınırları ve `ENV-07` örnekleriyle karşılaştırma; Challenge 2 tablosu |

## 4. Geri bildirim örnekleri

- **İyi:** "Matrisinizde 'operatör Secret okuyamaz' gibi ret hücrelerini izin hücreleri kadar özenle kanıtlamışsınız. Bir yetki modelini asıl güvenli yapan bu hücrelerdir."
- **Geliştirilecek:** "Team B'nin `m10-b-prod` projesinde `deniz` hâlâ doğrudan `admin` bağı taşıyor (kabul maddesi 7). Önce `team-b-leads-admin` bağını kurup sonra şablonun verdiği `admin` bağını silin; sıranın neden önemli olduğunu belgeye bir cümleyle ekleyin."
- **Geliştirilecek:** "LAB-10-04'te `anyuid`'i `-n` vermeden `add-scc-to-user` ile vermişsiniz; çıktıda bir `ClusterRoleBinding` görünüyor. Bu yetki artık her projedeki `legacy-app` adlı SA'lar için geçerli. Bağı kaldırıp RBAC `use` yoluyla yeniden verin."
- **Geliştirilecek:** "Ekip kotanızı 30 Pod yapmışsınız; iki projenin kotalarının toplamı 20. Bu durumda ekip kotası hiçbir zaman devreye girmez. Değeri toplamın altına çekip gerekçesini yazın."
- **Geçit:** "`naas-design.md` dosyanızda `TOKEN=eyJ…` ile başlayan bir satır var. Satırı silin; token 10 dakikalık olsa da kayda girmemeli. Düzeltilmiş belgeyi değerlendireceğim."
