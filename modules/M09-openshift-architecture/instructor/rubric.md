# M09 — Değerlendirme Ölçütleri

Bu dosya M09'un üç yazılı teslimini değerlendirmek için kullanılır:

- **1.** Mini proje: "Bir isteğin yolculuğu" mimari notu (README 13, `~/m09/mini-project/journey-note.md`).
- **2.** LAB-09-05 teşhis tablosu (`~/m09/lab-09-05/diagnosis.md`).
- **3.** Lab kanıtları: LAB-09-01 çalışma sayfası, LAB-09-02 `evidence.md`, LAB-09-03 ve LAB-09-04 notları.

Model yanıtlar: `challenge-solutions.md`.

> **Not:** Kursun geçme ölçütü (K-08) henüz karara bağlanmadı. Aşağıdaki eşikler **geçici öneridir**; sahibin kararından sonra güncellenecektir.

## İçindekiler

0. Bütün teslimler için geçit ölçütleri
1. Mini proje: "Bir isteğin yolculuğu" mimari notu
2. LAB-09-05 teşhis tablosu
3. Lab kanıtları
4. Geri bildirim örnekleri

---

## 0. Bütün teslimler için geçit ölçütleri

| Ölçüt | Karşılanmazsa |
|---|---|
| **Sır yok:** token (`oc whoami -t` çıktısı, `-v=8/9` çıktısındaki `Authorization` başlığı), `kubeadmin`/`developer` parolası, kubeconfig içeriği, pull secret, `oc adm inspect` çıktısındaki sertifika/anahtar içeriği | Teslim değerlendirilmez. Öğrenciye özel bildirim; token sızdıysa `oc logout` ile geçersiz kılınması, parola sızdıysa instance'ın yeniden oluşturulmasının düşünülmesi istenir |
| **Kişisel veri yok:** GCP proje kimliği, harici IP, gerçek kullanıcı adı, e-posta. Yer tutucu kullanılır (`<GENEL_IP>`, `<KULLANICI>`). Cluster içi IP'ler (Pod IP, `10.x`) ve `api.crc.testing` adı serbesttir | Düzeltilene kadar bekletilir |
| **Uydurma çıktı yok:** Kanıt hücrelerindeki çıktılar öğrencinin kendi çalıştırmasından gelir; çalıştıramadığı satıra "çalıştırılamadı: neden" yazar. Lab dosyasındaki "Örnek çıktı" kopyalanmışsa (ör. aynı UID `1000650000`, aynı kısaltılmış kimlikler) satır geçersizdir | İlgili satır "Yetersiz" |
| **Yıkıcı adım yok:** Teslimde statik Pod silme, node'da dosya değiştirme, `etcdctl put/del`, kota/`LimitRange` silerek "çözme" gibi adımlar çözüm olarak sunulmamış | İlgili ölçüt "Yetersiz" ve bireysel geri bildirim |

## 1. Mini proje: "Bir isteğin yolculuğu" mimari notu

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Yolun eksiksizliği (8 durak)** | 6'dan az durak veya sıra yanlış (ör. scheduler admission'dan önce) | 8 durağın hepsi doğru sırada: istemci → authn/authz → admission → etcd → controller'lar → scheduler → kubelet + CRI-O → EndpointSlice/Route | Ek olarak mutating ↔ validating ayrımı ve controller zinciri (Deployment → ReplicaSet → Pod) ayrı gösterilmiş |
| 2 | **Kanıtların gerçekliği** | Kanıtların yarısından fazlası eksik veya örnek çıktıdan kopya | Her durakta bir komut ve kendi çıktısının ilgili satırı | Kanıt, durağın **kendine özgü** izini gösteriyor (ör. scheduler için yalnızca `nodeName` değil, `Scheduled` event'inin kaynağı; kubelet için `crictl` ile aynı container kimliği) |
| 3 | **"Bozulursa belirti" sütunu** | Boş veya genel ifadeler ("çalışmaz") | Her durak için doğru bir belirti (ör. scheduler → `Pending` + event yok; authz → 403 "cannot") | Belirtiler birbirinden ayırt edilebilir; README 11 haritasıyla tutarlı ve en az ikisi kendi denemesiyle (ör. `--dry-run=server`, `--as`) gösterilmiş |
| 4 | **Admission izleri** | 3'ten az alan veya eklenti adı yok | En az üç alan ve ekleyen eklenti (ör. `openshift.io/scc` → SCC, `runAsUser` → SCC, `serviceAccountName` → ServiceAccount, `kubernetes.io/limit-ranger` → LimitRanger) | Şablon ↔ Pod karşılaştırmasıyla gösterilmiş; mutating/validating olarak sınıflanmış |
| 5 | **"Ya şöyle olsaydı" analizi** | Yok veya yanlış (ör. "scheduler kapanırsa bütün Pod'lar durur") | Seçilen arızada çalışmaya devam eden ve duran işler doğru | Tek node ↔ 3 control plane farkı (lider seçimi, `Lease`) ve kurtarma yolu (Operator'ın rolü) eklenmiş |
| 6 | **Diyagramın okunabilirliği** | Mermaid hatalı (çizilmiyor) veya duraklar tabloyla uyuşmuyor | Mermaid çizilir; duraklar tabloyla birebir | Her okun üstünde ne taşındığı (HTTP isteği, watch olayı, CRI çağrısı) yazılı |
| 7 | **Kaynak ve dil** | Kaynaksız iddialar; makine çevirisi tonu | Terimler `docs/glossary.md` ile tutarlı; README'ye atıflar | Doğrulanamayan her şey "doğrulanmalı" diye işaretli |

**Geçici geçme eşiği:** 7 ölçütün en az 5'i "Yeterli" veya üstü; 1, 2 ve 3 numaralı ölçütler "Yetersiz" olamaz.

**CAP-02 bağlantısı:** "İyi" düzeyindeki not, CAP-02 devir belgesinin "mimari özet" bölümüne doğrudan girdi olarak alınabilir; öğrenciye bunu söyleyin.

## 2. LAB-09-05 teşhis tablosu

Her bilet ayrı puanlanır (#1–#4 ve ek gözlem).

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Aşama** | Yanlış aşama (ör. #2 için "scheduler", #3 için "kaynak yetersiz") | Doğru aşama | Doğru aşama + mutating ↔ validating ayrımı gerekçeli (#1 ↔ #2); #4'te iki aşama (admission + kubelet/uygulama) |
| 2 | **Kanıt** | Kanıt yok veya yalnızca belirti tekrar edilmiş ("Pod yok") | Kendi çıktısından ilgili satır (annotation, `FailedCreate`, `FailedScheduling`, `--previous` log, `Forbidden`) | Kanıt hatayı **gören nesnede** bulunmuş (#2'de ReplicaSet, #3'te Pod event'i) ve komut yazılmış |
| 3 | **Düzeltme / gerekçe** | Kuralı kaldırarak (kota/`LimitRange` silerek, `anyuid` vererek) "çözme" veya `kubeadmin` ile çalışma | Geliştirici yetkisiyle düzeltilebilenler iş yükü tanımında düzeltilmiş; #4 için gerekçeli yanıt yazılmış | Gerekçeli yanıtta seçenekler ve önerilmeyen seçenek (güvenlik istisnası) açık; #1'in "sorun olmadığı" ve geliştiricinin neyi değiştirebileceği açıklanmış |
| 4 | **Son durum** | `check` çıktısında düzeltilebilir vakalar `NOT READY` | #1–#3 `READY`, #4 gerekçeli | `check` çıktısı tabloya eklenmiş; proje kuralları `UNCHANGED` |

**Geçici geçme eşiği:** Dört biletin her birinde 1 ve 2 numaralı ölçütler "Yeterli" veya üstü; 3 numaralı ölçütte "Yetersiz" (kuralı kaldırarak çözme) tek başına bireysel geri bildirim gerektirir.

## 3. Lab kanıtları

| Teslim | Yeterli | İyi |
|---|---|---|
| LAB-09-01 çalışma sayfası | Bileşen tablosunun 7 satırı (namespace, çalışma biçimi `OWNER` kanıtıyla, Operator namespace'i, ClusterOperator), revizyon, etcd, `Lease` ve toplanmış API bölümleri dolu | "Bozulursa ilk belirti" sütunu dolu ve README 11 ile tutarlı; üç soru kutusu kendi cümleleriyle yanıtlanmış; 3 üyeli örnek çıktıyla karşılaştırma yapılmış |
| LAB-09-02 `evidence.md` | Her durak için bir kanıt satırı (HTTP çağrısı, `auth can-i`, admission izleri, event sırası, `crictl`, EndpointSlice) | İki 403'ün farkı kendi çıktılarıyla gösterilmiş; Challenge 1'deki kota reddinin nerede göründüğü açıklanmış |
| LAB-09-03 notları | `ClusterVersion` özeti; bir ClusterOperator'ın koşulları ve `relatedObjects` ile operand'a iniş; 5 satırlık CVO/OLM tablosu | `packageserver` satırı doğru yorumlanmış (CSV görünmesi onu eklenti yapmaz); capability ile eksik satır ilişkisi açıklanmış |
| LAB-09-04 notları | RHCOS sürümü, `/usr` salt okunur kanıtı, kubelet/CRI-O servis durumu, bir Pod'un sandbox + container kimliği, `currentConfig` = rendered config | Sandbox ↔ container ↔ conmon ayrımı ve cgroup yolu açıklanmış; 4.22 ↔ 5.0 taban tablosu (Challenge 1) |

## 4. Geri bildirim örnekleri

- **İyi:** "Bilet #2'de hatayı Pod'da değil ReplicaSet'in event'lerinde bulmanız ve 'isteği ben değil controller yaptı' diye açıklamanız, bu modülün en önemli fikrini yakaladığınızı gösteriyor."
- **Geliştirilecek:** "Mini projenizde scheduler durağının kanıtı yalnızca `nodeName`. Bu alanı scheduler'ın yazdığını gösteren bir kanıt ekleyin: `Scheduled` event'inin kaynağı (`default-scheduler`) ya da `managedFields`."
- **Geliştirilecek:** "Bilet #3'e 'cluster dolu' yazmışsınız. `FailedScheduling` iletisini yeniden okuyun: kaynaktan değil node seçicisinden söz ediyor. 'Pending' tek başına bir teşhis değildir."
- **Geliştirilecek:** "Bilet #4 için `anyuid` önermişsiniz. Bu bir güvenlik istisnasıdır ve geliştiricinin veremeyeceği bir karardır; önce uygulamanın root gerektirmeyecek hale getirilmesini önerin, istisnayı gerekçesiyle ikinci seçenek olarak yazın."
- **Geçit:** "`evidence.md`'de `-v=8` çıktısı ve bir `Authorization: Bearer …` satırı var. Dosyayı düzeltin ve `oc logout` ile oturumu kapatıp yeniden giriş yapın; tesliminizi düzelttiğinizde değerlendireceğim."
