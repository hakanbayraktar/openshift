# M04 — Eğitmen Notları

Bu dosya, M04'ü (Kubernetes Temel Kavramları) sınıfta anlatacak eğitmen için zaman planını, demo özetini, vurgulanacak noktaları, sınıf sorularını, sık öğrenci hatalarını, ders öncesi hazırlığı ve ders sonrası sıfırlamayı içerir. Öğrencilere dağıtılmaz.

## İçindekiler

1. Bölüm bazında zaman planı
2. Demo senaryosu
3. Vurgulanacak noktalar
4. Sınıfa sorulacak sorular
5. Sık yapılan öğrenci hataları
6. Ders öncesi ortam hazırlığı
7. Ders sonrası sıfırlama
8. Ek: Plan – README – slayt eşlemesi

---

## 1. Bölüm bazında zaman planı

M04 Seviye 0'ın en yoğun modülüdür: planlanan süre teori 240 dk + lab 300 dk (~9 saat). Her öğrenci kendi `kind` cluster'ında çalışır (ENV-02 hafif alt profili); bilgisayarı yetmeyen veya kurulumu başarısız olan öğrenci kendi Developer Sandbox hesabına (ENV-00) geçer. Paylaşımlı cluster yoktur.

**Önerilen model: iki ders günü.** Kesim S4'ten (Service) sonradır; README bölüm 8'deki bölme önerisiyle aynıdır. Tek günde yapılması önerilmez: dokuz lab art arda dikkat dağıtır ve LAB-04-09'a yorgun girilir.

### 1. gün — Cluster, Pod, Deployment, Service (~4 sa 40 dk)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 10 dk | Açılış: "Gece üçte container'ınız çöktü. Kim fark eder, kim yeniden başlatır?" sorusu (README 1); M03 kısa tekrar (`podman run`, `podman pod`) | S1 | Yanıtları tahtaya yazın; 1. günün sonunda "Kubernetes bunlardan hangilerini çözdü?" diye dönün. |
| 0:10 | 15 dk | Neden orkestrasyon (5.1), cluster'ın parçaları (5.2) | S1 | 5.2 diyagramını gün boyu tahtada bırakın; LAB-04-01 Adım 7'de her Pod bir kutuyla eşleşecek. |
| 0:25 | 15 dk | API ve bildirimsel model, uzlaştırma döngüsü (5.3); Kubernetes → OpenShift köprüsü (2.1) | S1 | **Atlanamaz:** uzlaştırma döngüsü. Kendini onarma ve `apply`'ın tekrar çalıştırılabilirliği buradan türer. |
| 0:40 | 15 dk | `kubectl`: kubeconfig, context, namespace, temel komutlar, `--dry-run=client -o yaml` (5.4) | S1 | Context uyarısını yüksek sesle okuyun. |
| 0:55 | 35 dk | `LAB-04-01` | S1 | Adım 1–3 ve image indirme ödevde yapıldıysa sınıfta Adım 4–10 kalır (~22 dk). Kalan süreyi kurulumda takılanlara ayırın. |
| 1:30 | 10 dk | Mola | | Takılan öğrencilerin `kind create cluster` çıktısına bakın; 5 dakikada çözülmeyecekse ENV-00'a alın. |
| 1:40 | 20 dk | YAML manifest yapısı (5.5), Pod (5.6), Namespace (5.7) | S2 | YAML'ın beş kuralını tahtaya yazın; "sekme yasak" kuralını iki kez söyleyin. |
| 2:00 | 35 dk | `LAB-04-02` | S2 | **Atlanamaz:** Adım 6 (manifest'i elle yazmak) ve immutable alan hatası. |
| 2:35 | 10 dk | Mola | | |
| 2:45 | 7 dk | Label ve selector (5.8), ReplicaSet ve Deployment (5.9) | S3 | |
| 2:52 | 8 dk | **Demo A** — kendini onarma (`demo-script.md`) | S3 | |
| 3:00 | 35 dk | `LAB-04-03` | S3 | **Atlanamaz.** Challenge 2'yi yapacaklara "Adım 7'den önce yapın" deyin (bkz. `challenge-solutions.md` bölüm 4). |
| 3:35 | 12 dk | Service türleri, DNS, EndpointSlice, `port`/`targetPort` (5.10) | S4 | ExternalName'i bir cümleyle geçin. |
| 3:47 | 8 dk | **Demo B** — label ve selector bozulunca trafik (`demo-script.md`) | S4 | LAB-04-04 Eğitmen Notu'ndaki canlı demo. |
| 3:55 | 35 dk | `LAB-04-04` | S4 | **Atlanamaz.** macOS/Windows öğrencilerinde Adım 6 (NodePort) takılırsa beklemeden devam ettirin. |
| 4:30 | 10 dk | 1. gün özeti; açılış listesine dönüş; ödev: 2. gün için `prepull.sh` kontrolü, cluster'ı kapatmama / VM'i durdurma | S4 | Herkeste `kubectl get all -n lab04` boş mu? |

Dağılım: teori ve demo 120 dk, lab 140 dk, mola 20 dk.

### 2. gün — Yapılandırma, sağlık, iş türleri, depolama, teşhis (~4 sa 45 dk)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 5 dk | Tekrar: Deployment → ReplicaSet → Pod, Service → label; herkesin cluster'ı ayakta mı? (`kubectl get nodes`) | S4 | GCP VM'i yeniden başlatan öğrencilerde cluster geri gelmemiş olabilir (bölüm 5). |
| 0:05 | 15 dk | ConfigMap ve Secret (5.12) | S5 | **Atlanamaz:** "Secret şifreleme değildir" uyarısı. |
| 0:20 | 30 dk | `LAB-04-05` | S5 | Adım 6'daki 1–2 dakikalık beklemeyi env/volume farkı tartışmasına kullanın. |
| 0:50 | 15 dk | Probe'lar (5.13), istek ve limitler (5.14) | S6 | Readiness/liveness farkını iki sütunla tahtaya yazın. QoS'u tek cümleyle geçin. |
| 1:05 | 35 dk | `LAB-04-06` | S6 | **Atlanamaz.** Adım 7 (`OOMKilled`) sizin provanızda çalışmadıysa projeksiyonda yedek ortamda gösterin (bölüm 6.2). |
| 1:40 | 10 dk | Mola | | |
| 1:50 | 10 dk | Job ve CronJob (5.15) | S7 | Cron ifadesi alıştırmasını CronJob beklemesine saklayın. |
| 2:00 | 20 dk | `LAB-04-07` | S7 | Temizlikte CronJob'un silindiğini mutlaka kontrol edin. |
| 2:20 | 15 dk | Ingress kavramı (5.11), PV/PVC/StorageClass (5.16) | S8 | Ingress NGINX'in emekliye ayrıldığını burada söyleyin. |
| 2:35 | 35 dk | `LAB-04-08` Bölüm A (Adım 1–5), Adım 6, 8 ve temizlik | S8 | Adım 7 öğrencilere yaptırılmaz; Demo C olarak sizde. Adım 9'u yalnızca ENV-00/01 öğrencileri yapar. |
| 3:10 | 10 dk | **Demo C** (isteğe bağlı) — cloud-provider-kind ile Ingress; ardından LAB-04-08 Adım 9'un OpenShift karşılığı | S8 | Zaman yoksa yalnızca Adım 9'u OpenShift Local'da 3 dakikada gösterin. |
| 3:20 | 10 dk | Mola | | Molada Demo C kalıntılarını temizleyin (bölüm 7). |
| 3:30 | 15 dk | Mimari (6), sorun giderme sırası ve dört akış (11), gerçek hayat senaryosu (12) | S9 | 11'deki teşhis sırasını LAB-04-09 boyunca ekranda tutun. |
| 3:45 | 40 dk | `LAB-04-09` (5 dk hazırlık, 25 dk bireysel çalışma, 10 dk ortak değerlendirme) | S9 | **Atlanamaz.** 15. dakikada sınıfın yarısı A katmanını geçemediyse İpucu 1'i birlikte açın. |
| 4:25 | 5 dk | LAB-04-09 temizliği; modül sonu temizliğinin (namespace silme) **ödeve** bırakılması | S9 | Mini projeyi `lab04`'te yapacak öğrenciler namespace'i şimdi silmesin. |
| 4:30 | 15 dk | Kapanış: mini proje (13) ve CAP-00 bağlantısı, quiz, `field-notes.md` hatırlatması, OpenShift köprü tablosuna (2.1) son bakış, bölüm 7'deki kalıntı kontrolü | S9 | |

Dağılım: teori ve demo 100 dk (kapanış dahil), lab 165 dk (LAB-04-09 sonu temizliği dahil), mola 20 dk.

**İki günün toplamı:** teori ve demo ~220 dk (planın 240 dk'lık tahmininden ~20 dk az; fark soru-cevap ve kurulum sorunları için tampondur), lab ~305 dk (plandaki 300 dk + LAB-04-09 sonu temizliği), mola 40 dk.

### Kendi kendine çalışma temposu (sahibi ve sınıf dışı öğrenciler için)

Dört oturum önerilir; her oturum bir öncekinin cluster'ını kullanır.

| Oturum | İçerik | Tahmini süre |
|---|---|---|
| 1 | README 1–5.4 + LAB-04-01 (kurulum dahil) | ~2 sa (çekirdek güncellemesi ve yeniden başlatma gerekirse +15 dk) |
| 2 | README 5.5–5.10 + LAB-04-02, 03, 04 | ~2 sa 30 dk |
| 3 | README 5.11–5.16 + LAB-04-05, 06, 07, 08 | ~2 sa 45 dk |
| 4 | README 6–13 + LAB-04-09 + mini proje | ~2 sa |

### Profil bazlı hız

- **Docker/Kubernetes'i önceden kurcalamış öğrenciler** 5.1–5.4'ü hızlı geçer. Bu öğrencilere LAB-04-01 challenge'ını (çok node'lu cluster), LAB-04-03 challenge 1'i ve LAB-04-09 challenge 1'i (kendi bozuk setini hazırlama) verin.
- **Tamamen yeni başlayanlar** en çok 5.5'te (YAML girintisi), LAB-04-02 Adım 6'da ve LAB-04-04 Adım 2'deki `diff <(...)` satırında yavaşlar. YAML'da "aynı hizadaki satırlar kardeştir" benzetmesini kullanın; `diff <(...)` satırını "iki listeyi karşılaştıran hazır bir kalıp" diye geçin, ayrıntıyı merak edene bırakın.
- **Windows öğrencileri** LAB-04-01'de WSL2 ile Podman machine arasındaki bağlantıda takılabilir (doğrulanmadı). 10 dakikada ilerleme yoksa GCP lab VM'ine veya ENV-00'a alın.

### Zaman daralırsa

- **Atlanamaz:** uzlaştırma döngüsü (5.3); LAB-04-02 Adım 6; LAB-04-03 (özellikle Adım 3 ve 4); LAB-04-04 (özellikle Adım 4 ve 5); LAB-04-05 Adım 3 (`base64 -d`); LAB-04-06 Adım 1–4; LAB-04-09.
- **Kısaltılabilir veya atlanabilir:** ExternalName; QoS paragrafı; LAB-04-01 Adım 10 (komut tamamlama); LAB-04-02 Adım 8 (çok container'lı Pod; demo olarak gösterin); LAB-04-04 Adım 7 (LoadBalancer `<pending>`; tek cümle); LAB-04-06 Adım 5; LAB-04-07 Adım 5; LAB-04-08 Adım 7 (Demo C) ve Adım 9.
- **Ödeve kaydırılabilir:** bütün lab challenge'ları; LAB-04-07'nin tamamı (kendi kendine yapılabilecek kadar rehberli); mini proje; modül sonu temizliği.

### Uzun bekleme noktaları (anlatım yerleştirilebilir)

| Bekleme | Yaklaşık | Bu sırada anlatın |
|---|---|---|
| LAB-04-01 Adım 5: `kind create cluster` (düğüm image'ı yerelde değilse indirme dahil) | Image yerelde ise 1–2 dk; değilse ağa bağlı (ölçülmedi) | 5.2 diyagramı: `kind`'ın oluşturduğu node container'ının içinde neler çalışacak? |
| LAB-04-01 Adım 1a: çekirdek güncellemesi ve yeniden başlatma (yalnızca RHEL 10, paket sürümü uyuşmazsa) | 2–5 dk (ölçülmedi) | Neden ana makinede modül yüklüyoruz? Container'lar çekirdeği paylaşır (M03). |
| LAB-04-02 Adım 2: agnhost image'ının ilk çekilmesi | 10–60 sn | `Pending` → `ContainerCreating` → `Running` geçişinde kim ne yapıyor? |
| LAB-04-05 Adım 4: httpd image'ının ilk çekilmesi | Ağa bağlı (ölçülmedi) | `volumes` ile `volumeMounts` farkı; `secretName` / `name` tuzağı |
| LAB-04-05 Adım 6: ConfigMap volume'unun güncellenmesi | ~1 dk, bazen daha uzun (ölçülmedi) | Hangi uygulamalar yapılandırmayı çalışırken yeniden okur? |
| LAB-04-06 Adım 3: liveness yeniden başlatmalarını izleme | ~1,5 dk | `failureThreshold × periodSeconds` hesabı; neden `CrashLoopBackOff` bekleme süresi uzar? |
| LAB-04-07 Adım 3: `fail` Job'unun üç denemesi | 30 sn – 2 dk | `backoffLimit`, `restartPolicy: Never` ile `OnFailure` farkı |
| LAB-04-07 Adım 4: CronJob'un ilk çalışması | ≤ 1 dk | Cron ifadesi alıştırması: "her gün 02:30?", "her 15 dakikada?", "hafta içi 09:00?" |

Süreler tahminidir; sahibin `field-notes.md` ölçümleriyle güncellenecektir.

---

## 2. Demo senaryosu

Ayrıntılı, adım adım senaryo: [`demo-script.md`](demo-script.md). Demolar eğitmenin kendi `kind` cluster'ında, öğrencilerin `lab04` namespace'iyle karışmayan `m04-demo` namespace'inde yapılır.

**Demo A — Kendini onarma (~8 dk, S3):** 3 kopyalı Deployment; bir terminalde `kubectl get pods -w`, diğerinde Pod silme → yeni Pod'un gelişi; iki Pod birden silme; `kubectl scale --replicas=5` ardından dosyadan `apply` → sayının 3'e dönmesi ("doğruluk kaynağı dosyadır"); isteğe bağlı olarak ReplicaSet'i silip Deployment'ın onu yeniden oluşturması.

**Demo B — Label ve selector (~8 dk, S4):** Aynı Deployment'ın önünde Service ve sürekli `curl` döngüsü; bir Pod'un label'ı `app=debug` yapılınca Pod adının döngüden kaybolması ve ReplicaSet'in yeni Pod açması; ardından Service selector'ının dosyada `app: webb` yapılıp `apply` edilmesiyle trafiğin tamamen kesilmesi ve `Endpoints: <none>`; düzeltme.

**Demo C — İsteğe bağlı, cloud-provider-kind ile Ingress (~10 dk, S8):** LAB-04-08 Adım 7'nin projeksiyonda yapılması: denetleyici yokken boş `ADDRESS`, program başlayınca IngressClass/GatewayClass/Gateway'in oluşması, `Host` başlığıyla `curl`; ardından **mutlaka** kalıntı temizliği.

**Demonun amacı:** Planın "eğitmen notu odağı"ndaki demo fikrini uygular. Demo A uzlaştırma döngüsünü somutlaştırır, Demo B "nesneler birbirini adla değil label'la bulur" ilkesini ve LAB-04-09'un C katmanını önceden gösterir.

**Yedek plan:** Demo cluster'ınız yanıt vermezse `podman start m04-control-plane`; gelmezse README 5.3 diyagramı ve LAB-04-03 Adım 3'teki örnek çıktı üzerinden anlatın. Ayrıntı `demo-script.md` yedek plan tablosunda.

---

## 3. Vurgulanacak noktalar

1. **Bildirimsel model ve uzlaştırma döngüsü modülün omurgasıdır.** Kendini onarma, ölçekleme, yuvarlanan güncelleme ve `apply`'ın tekrar çalıştırılabilmesi ayrı özellikler değil, aynı döngünün sonuçlarıdır. Her labda "burada hangi denetleyici neyi uzlaştırıyor?" sorusunu sorun.
2. **Doğruluk kaynağı dosyadır.** `kubectl scale`, `set image`, `edit`, `patch` deneme ve acil durum içindir; bir sonraki `apply` dosyadaki hali geri getirir (LAB-04-03 Adım 4). Bu, M29'daki GitOps'un tohumudur.
3. **Nesneler birbirini adla değil label'la bulur.** Deployment/ReplicaSet Pod'larını, Service hedeflerini selector ile seçer. "Service var ama çalışmıyor" şikâyetinde ilk bakılacak yer `Endpoints` satırıdır.
4. **Teşhis sırası: get → describe → logs → events.** `describe` çıktısının en altındaki Events bölümünü okumak, modülün kazandırdığı en değerli alışkanlıktır. LAB-04-09 bunu ölçer.
5. **Pod geçicidir.** Pod IP'sine güvenilmez (Service), container dosya sistemine kalıcı veri yazılmaz (PVC), Pod tek başına yönetilmez (Deployment, Job).
6. **Readiness trafiği keser, liveness yeniden başlatır.** Liveness'ı dış bağımlılığa bağlamak, kısa bir yavaşlamayı tam kesintiye çevirir.
7. **Secret şifreleme değildir.** Base64 bir kodlamadır; koruma RBAC, etcd şifrelemesi ve Git'e koymamakla sağlanır.
8. **`requests` zamanlama içindir, `limits` üst sınırdır.** Zamanlayıcı gerçek kullanıma değil isteklere bakar; bellek limiti aşılırsa `OOMKilled`, CPU limiti aşılırsa kısma.
9. **Context kontrolü bir güvenlik alışkanlığıdır.** Her yıkıcı işlemden önce `kubectl config current-context`. Lab VM'inde OpenShift Local'ın context'leri de aynı kubeconfig'te durabilir.
10. **Yerel cluster üretim değildir, ama nesneler aynıdır.** Bu modülde yazılan her manifest OpenShift'te de çalışır; farklar (Project, Route, rastgele UID, kota) README 2.1 tablosundadır.

---

## 4. Sınıfa sorulacak sorular

| Soru | Ne zaman | Beklenen yanıtın özü |
|---|---|---|
| "Gece üçte container'ınız çöktü. Kim fark eder, kim yeniden başlatır?" | Açılış (S1) | Serbest yanıtlar; tahtada kalsın. Gün sonunda: kubelet yeniden başlatır, denetleyici eksik Pod'u tamamlar. |
| "Kubernetes image üretir mi?" | 5.1 (S1) | Hayır; image M03'te Podman ile üretildi. OpenShift build özelliği ekler (M07). |
| "API sunucusu durursa çalışan Pod'larınız durur mu?" | 5.2 / LAB-04-01 Adım 7 (S1) | Hayır; kubelet çalıştırmaya devam eder. Ama yeni değişiklik yapılamaz, çöken Pod'un yerine yenisi açılamaz. |
| "`kubectl apply`'ı aynı dosyayla ikinci kez çalıştırırsam ne olur? `kubectl create`'i?" | 5.3 (S1) | `apply`: fark yoksa `unchanged`. `create`: `AlreadyExists` hatası. |
| "`kind` node'unda `kubectl get nodes` 'Debian' diyor, ana makinem RHEL. Çekirdek hangisinin?" | LAB-04-01 Adım 6 (S1) | Ana makinenin; container'lar çekirdeği paylaşır. Modülleri bu yüzden ana makinede yükledik. |
| "M03'te `podman pod` ile ne yapmıştık?" | LAB-04-02 Adım 8 öncesi (S2) | Ortak ağ namespace'inde birden çok container; Kubernetes Pod'u aynı fikir. |
| "Çalışan bir Pod'un portunu neden değiştiremedik?" | LAB-04-02 Adım 6 (S2) | Pod `spec`'inin çoğu değiştirilemez; değiştirmek silip yeniden oluşturmak demek. Bunu bizim yerimize Deployment yapar. |
| "Namespace güvenlik yalıtımı sağlar mı?" | 5.7 (S2) | Tek başına hayır; RBAC, kota ve ağ politikaları namespace'e bağlanır (M10, M14). |
| "Silinen Pod'un yerine yenisini kim oluşturdu? Kubelet mi, zamanlayıcı mı, ReplicaSet denetleyicisi mi?" | Demo A / LAB-04-03 Adım 3 (S3) | Oluşturan ReplicaSet denetleyicisi; node'u zamanlayıcı seçer; container'ı kubelet çalıştırır. |
| "`kubectl scale` ile 5 yaptım, sonra `apply` ettim. Kaç Pod var?" | Demo A / LAB-04-03 Adım 4 (S3) | Dosyada ne yazıyorsa (3). Kalıcı değişiklik dosyada yapılır. |
| "Bozuk image'la güncelleme yaptık; uygulama tamamen kapandı mı?" | LAB-04-03 Adım 6 (S3) | Hayır; yuvarlanan güncelleme eski Pod'ların çoğunu çalışır bırakır (varsayılan %25 kuralı). |
| "Service bir Pod mu? Service IP'sine `ping` atabilir misiniz?" | 5.10 / LAB-04-04 (S4) | Hayır; ClusterIP sanal bir IP'dir, arkasında bir arayüz yoktur; `ping` genellikle yanıt almaz. |
| "Pod IP'si yerine neden Service adı kullanıyoruz?" | Demo B (S4) | Pod IP'si her yeniden oluşturmada değişir; Service adı ve ClusterIP sabittir, trafiği hazır Pod'lara dağıtır. |
| "Endpoint'ler dolu ama bağlantı reddediliyor. İlk şüpheliniz?" | LAB-04-04 Adım 5 (S4) | `targetPort`. Endpoint yoksa selector veya hazır olmayan Pod. |
| "Bu Secret'ı GitHub'a koysanız ne olur?" | LAB-04-05 Adım 3 (S5) | Herkes `base64 -d` ile okur; sızmış sayılır, değer değiştirilir. |
| "ConfigMap'i değiştirdim; ortam değişkeni neden eski değerde?" | LAB-04-05 Adım 6 (S5) | Ortam değişkenleri yalnızca container başlarken okunur; `rollout restart` gerekir. Volume dosyaları bir süre sonra güncellenir. |
| "Veritabanı 30 saniye yanıt vermezse readiness mi liveness mı başarısız olmalı?" | 5.13 / LAB-04-06 (S6) | Readiness (trafiği kes). Liveness başarısız olursa bütün Pod'lar aynı anda yeniden başlar. |
| "İsteği 50m olan ama 2 çekirdek yakan bir Pod, zamanlayıcının gözünde kaç çekirdek?" | LAB-04-06 Adım 6 (S6) | 50m; zamanlayıcı isteklere bakar. |
| "Çıkış kodu 137 ne demek?" | LAB-04-06 Adım 7 (S6) | 128 + 9: `SIGKILL`; `OOMKilled` ile birlikteyse bellek limiti aşıldı (M01 sinyaller). |
| "Bir veritabanı göçü (migration) için Deployment mı Job mu?" | 5.15 (S7) | Job: bitmesi gereken iş. |
| "Linux `cron` ile CronJob farkı?" | LAB-04-07 (S7) | `cron` makine kapanınca çalışmaz, kaydı dağınıktır; CronJob cluster ayakta olduğu sürece çalışır, her çalışmanın Job/Pod/log kaydı API'de görünür. |
| "PVC'yi silersek veri ne olur? Bunu nerede okuduk?" | LAB-04-08 (S8) | `reclaimPolicy: Delete` ise PV ve veri silinir; StorageClass'ta yazıyordu. |
| "OpenShift'te neden Ingress denetleyicisi kurmamıza gerek yok?" | LAB-04-08 Adım 6 (S8) | Router (HAProxy tabanlı) hazır gelir; Ingress'ten otomatik Route üretilir. |
| "Bir düzeltmeden sonra yeni bir hata çıktı. Bu kötü haber mi?" | LAB-04-09 (S9) | Hayır; bir katman geçildi, sonraki katmanın hatası artık görünüyor. İlerleme demektir. |
| "Bu beş hatadan hangilerini `--dry-run=server` yakalardı?" | LAB-04-09 ortak değerlendirme (S9) | Yalnızca girinti/bilinmeyen alan hatası. Diğerleri geçerli nesnelerdir; cluster'ın çalışma zamanında ortaya çıkar. |

---

## 5. Sık yapılan öğrenci hataları

Öğrenciye doğrudan çözümü söylemek yerine önce ipucu verin; hata mesajını ve Events bölümünü **okumayı** alışkanlık haline getirmek, bu modülün LAB-04-09'da ölçülen asıl hedefidir.

| Belirti | Neden | Eğitmenin yaklaşımı (önce ipucu) |
|---|---|---|
| Cluster kuruldu ama DNS, Service, NodePort çalışmıyor; `kube-proxy` veya `kindnet` `CrashLoopBackOff` (RHEL 10) | `kernel-modules-extra` kurulmamış veya çalışan çekirdekle aynı sürümde değil; modüller yüklenmemiş | "Ana makinede `lsmod` dört modülü gösteriyor mu? `uname -r` ile `rpm -q kernel-modules-extra` aynı mı?" LAB-04-01 Adım 1a'ya döndürün. En sinsi hatadır: `kind create cluster` başarılı görünür. |
| `kind` cluster'ı `sudo kind create cluster` ile oluşturulmuş; normal kullanıcıda `kubectl` cluster'ı görmüyor | Rootful Podman'da, root'un kubeconfig'ine yazıldı | "Cluster'ı hangi kullanıcının Podman'ı çalıştırıyor? `podman ps` ile `sudo podman ps`'i karşılaştırın." Root'taki cluster'ı `sudo kind delete cluster --name m04` ile silip normal kullanıcıyla yeniden oluşturtun. |
| Yeni terminalde `kind` Docker'ı arıyor veya cluster'ı bulamıyor | `KIND_EXPERIMENTAL_PROVIDER` `~/.bashrc`'ye (macOS'ta `~/.zshrc`'ye) yazılmamış | "`echo $KIND_EXPERIMENTAL_PROVIDER` ne diyor? Hangi shell'i kullanıyorsunuz?" |
| Windows'ta komutlar PowerShell'de hata veriyor (`export`, `<<'EOF'`) | Komutlar bash içindir | LAB-04-01 Adım 1c'yi gösterin; yalnızca `podman machine` komutları Windows tarafında çalışır. |
| GCP VM'i yeniden başladıktan veya SSH koptuktan sonra `connection refused` | Node container'ı durdu (rootless + oturum kapanması) | "`podman ps -a` node'u nasıl gösteriyor?" `podman start m04-control-plane`; kalıcı çözüm `loginctl enable-linger` (doğrulanmalı). |
| `No resources found in default namespace.` | Varsayılan namespace `lab04` yapılmamış veya ikinci terminalde farklı | "Hangi context'tesiniz, hangi namespace'tesiniz?" `kubectl config view --minify -o jsonpath='{..namespace}'`. Modülün en sık hatası. |
| `error converting YAML to JSON: yaml: line N` | Sekme karakteri veya girinti | "N. satırın bir üstündeki satırla hizası aynı mı?" `grep -n $'\t' dosya.yaml`. Editörde "Tab boşluk eklesin" ayarını birlikte yapın. |
| `strict decoding error: unknown field ...` | Alan yanlış düzeyde veya yanlış adla yazılmış | "Hata mesajındaki alan yolunu `kubectl explain` ile arayın; o alan gerçekten orada mı?" |
| Pod'u `kubectl edit pod` ile düzeltiyor, Pod silinince hata geri geliyor | Pod'un sahibi ReplicaSet; şablon değişmedi | "Bu Pod'u kim oluşturdu? `ownerReferences`'a bakın." Değişikliği Deployment dosyasında yaptırın. |
| Uygulamaya Pod IP'siyle erişiyor; Pod yeniden oluşunca bağlantı kopuyor | Pod'un geçici olduğunu unutmak | LAB-04-02 Adım 10'daki iki IP'yi karşılaştırtın; "sabit ad ve IP veren nesne hangisiydi?" |
| `kubectl scale` ile yaptığı değişikliğin "kendiliğinden" kaybolması | Sonraki `apply` dosyadaki değeri geri getirdi | "Dosyada `replicas` kaç yazıyor?" Bildirimsel tutarlılık uyarısını (README 5.9) okutun. |
| `sed -i` macOS'ta hata veriyor | BSD `sed` sözdizimi | `sed -i ''` veya editörle düzenleme. |
| `$POD`, `$VICTIM`, `$POD1` boş; komut garip hata veriyor | Shell değişkeni başka terminalde tanımlıydı | "Bu değişkeni bu terminalde tanımladınız mı?" Atama satırını yeniden çalıştırtın. |
| `curl localhost:18080` bağlanmıyor; port dolu kalıyor | `port-forward` arka planda başlamadı veya önceki `kill %1` unutuldu | "`jobs` ne diyor? `/tmp/pf-web.log`'da ne var?" Gerekirse `pkill -f 'port-forward'`. |
| Service var, `Endpoints: <none>` | Selector ile Pod label'ları uyuşmuyor veya Pod'lar hazır değil | "Selector'ı ve Pod label'larını yan yana koyun." `kubectl get svc AD -o jsonpath='{.spec.selector}'` ve `--show-labels`. |
| Endpoint'ler dolu ama `curl: (7) ... Could not connect to server` | `targetPort` container'ın dinlediği port değil | "EndpointSlice'taki port numarası ne? Container hangi portu dinliyor?" `port` ile `targetPort` farkını tekrarlatın. |
| `targetPort` yerine `port`'u değiştirerek "düzeltmek" | İkisini karıştırmak | "İstemci hangi porta bağlanıyor, trafik Pod'da hangi porta gidiyor?" README 5.10'daki diyagram. |
| `curl`'ü ana makinede çalıştırıp `http://web`'in çözülmediğini görmek | Cluster içi DNS'in yalnızca Pod'larda geçerli olduğunu bilmemek | "Bu komutu nerede çalıştırdınız: ana makinede mi, `client` Pod'unda mı?" |
| macOS/Windows'ta `localhost:30080` bağlanmıyor | Podman machine katmanı; port yönlendirmesi (doğrulanmadı) | `podman port m04-control-plane`; olmazsa `kubectl port-forward svc/web-nodeport 18080:80` ile devam ettirin; NodePort gözlemini projeksiyondan izletin. |
| "Secret'ım güvende, şifreli" demek | Base64'ü şifreleme sanmak | LAB-04-05 Adım 3'teki `base64 -d` satırını kendisine çalıştırtın. |
| `unknown field ... volumes[1].secret.name` | Secret volume'unda alan adı `secretName` | "`kubectl explain deployment.spec.template.spec.volumes.secret` hangi alanı istiyor?" |
| `$HOSTNAME` yerine kendi makinesinin adını görmek (LAB-04-06 Adım 2) | Komutu çift tırnakla yazmak; değişken ana makinede açıldı | "Bu `$HOSTNAME`'i hangi shell açtı?" Tek tırnak kuralını gösterin. |
| Readiness ile liveness'ı karıştırmak; sağlık uç noktasını liveness'a bağlamak | İki sorunun farkını görmemek | "Bu probe başarısız olunca ne olmasını istiyorsunuz: trafiğin kesilmesini mi, yeniden başlatmayı mı?" |
| `memory: 128m` yazmak | Küçük `m` bellekte "mili" | "`m` CPU'da milicore, bellekte ne?" `Mi` ile düzelttirin. |
| `limits` değerini `requests`'ten küçük yazmak | Kavramları ters çevirmek | API sunucusunun hata mesajını okutun ("must be less than or equal to ... limit"). |
| PVC `Pending`'i hata sanmak | `WaitForFirstConsumer` | "`kubectl describe pvc` Events'te ne yazıyor?" |
| `kubectl delete pvc` `Terminating`'de takılıyor | PVC'yi kullanan Pod veya Deployment var | "Bu PVC'yi kim kullanıyor?" Önce iş yükünü sildirin. |
| Ingress portundan `404` | `Host` başlığı yok veya yanlış | "Ingress kuralı hangi host adını bekliyor? İsteğiniz hangi host'la gitti?" |
| LAB-04-09'da yalnızca `apply` çıktısının son satırına bakıp Deployment hatasını kaçırmak | Çıktıyı okumamak | "Kaç dosya uyguladınız, kaç satır çıktı var?" |
| LAB-04-09'da `shop-config` adlı yeni bir ConfigMap oluşturmak | Kural 2'yi atlamak | Uygulama çalışır ama kural ihlalidir; ortak değerlendirmede tartışmaya açın: "Ekip başka yerlerde `shop-settings` kullanıyorsa ne olur?" |
| LAB-04-09'da `kubectl apply --validate=false` ile A katmanını "geçmek" | Hatayı gizlemek | Deployment oluşur ve uygulama çalışabilir (`containerPort` yalnızca bilgi amaçlıdır), ama dosya bozuk kalır. "Hata gitti mi, yoksa gözden mi kayboldu?" `--dry-run=server`'ı bayraksız çalıştırtın. |
| LAB-04-09'da canlı nesneyi `kubectl edit` ile düzeltmek | Kural 1'i atlamak | `kubectl delete -f . && kubectl apply -f .` kontrolü hatayı geri getirir; bunu öğrencinin kendisine çalıştırtın. |

---

## 6. Ders öncesi ortam hazırlığı

### 6.1 Bir hafta önce

- [ ] Öğrencilere duyuru gönderin: M04, her öğrencinin kendi makinesinde (GCP RHEL 10 lab VM'i, kendi Linux bilgisayarı, macOS veya Windows + Podman machine) bir `kind` cluster'ı ister. Bilgisayarı 8 GB veya daha az belleğe sahip olanlara GCP lab VM'ini veya ENV-00'ı önerin.
- [ ] Kurs reposunu herkesin klonlamasını isteyin; lablar hazır dosyalar ve betikler için `REPO=~/openshift` değişkenini kullanır.
- [ ] **Ödev — LAB-04-01 Adım 1–3** (ana makine hazırlığı, `kind` v0.33.0 ve `kubectl` v1.37.3 kurulumu) ve image'ların önceden çekilmesi. RHEL 10 kullananlar için `kernel-modules-extra` paketinin kurulu ve çalışan çekirdekle eşleşmiş olması bu ödevin parçasıdır; çekirdek güncellemesi yeniden başlatma gerektirdiği için sınıfa bırakılmamalıdır.
- [ ] **Ödev (isteğe bağlı, ağı yavaş sınıflar için) — LAB-04-01 Adım 4–5:** cluster'ı evde oluşturup açık bırakmak (VM'i durdurmak cluster'ı da durdurur; derste `podman start m04-control-plane`). Ağ hızlıysa Adım 4–5'i sınıfta yaptırın; öğrencinin cluster'ı kendi eliyle kurduğunu görmesi değerlidir.
- [ ] Duyuruya şu ön kontrolü ekleyin (öğrenci kendi makinesinde, `sudo` olmadan çalıştırır):

```bash
REPO=~/openshift
podman version --format '{{.Client.Version}}'
podman info --format 'cgroup={{.Host.CgroupsVersion}} rootless={{.Host.Security.Rootless}}'
kind version
kubectl version --client
bash "$REPO/scripts/m04/prepull.sh" --pull
```

  **Açıklama:** İlk iki komut Podman sürümünü, cgroup sürümünü ve rootless çalışmayı gösterir (LAB-04-01 ön kontrolü). `kind version` ve `kubectl version --client` araçların kurulu olduğunu doğrular; beklenen `v0.33.0` ve `v1.37.3`. `prepull.sh --pull` düğüm image'ını (digest ile) ve dört lab image'ını Podman'ın yerel deposuna çeker; zaten var olanları atlar, sonunda her image'ın durumunu ve boyutunu listeler. Betik `kind`'ı çalıştıracak kullanıcıyla, `sudo` olmadan çalıştırılmalıdır.

- [ ] RHEL 10 kullananlar için ek ön kontrol:

```bash
uname -r
rpm -q kernel-modules-extra
lsmod | grep -E '^(ip_tables|iptable_nat|ip6_tables|ip6table_nat) '
loginctl show-user "$USER" --property=Linger
```

  **Açıklama:** İlk iki satırdaki sürümler aynı olmalı; `lsmod` dört modülü listelemeli (LAB-04-01 Adım 1a); `Linger=yes` SSH oturumu kapanınca rootless container'ların durmamasına yardım eder (etkisi doğrulanmalı).

- [ ] **Önemli sınırlama:** `prepull.sh` image'ları ana makinedeki Podman deposuna çeker. `kind` düğüm image'ı buradan doğrudan kullanılır (prepull sonrası `kind create cluster`'ın düğüm image'ını yeniden indirmediği doğrulanmalı). **Lab image'ları ise node'un içindeki `containerd` tarafından çekilir;** ana makinedeki kopyalar cluster'a kendiliğinden geçmez. Sınıf ağı zayıfsa image'ları arşivleyip cluster kurulduktan sonra yükletin:

```bash
bash "$REPO/scripts/m04/prepull.sh" --pull --save ~/m04/images
for f in ~/m04/images/*.tar; do kind load image-archive "$f" --name m04; done
```

  **Açıklama:** `--save DIR` her lab image'ını `agnhost_2.68.0.tar` gibi bir arşive yazar (var olanları ezmez). Döngü her arşivi `kind load image-archive` ile `m04` cluster'ının node'una yükler. Lablardaki manifest'ler image'ları tag'le kullandığı ve tag `latest` olmadığı için kubelet varsayılan olarak `IfNotPresent` davranır ve yüklenmiş image'ı kullanır. Bu akışın Podman sağlayıcısıyla çalışması doğrulanmalı; arşivleri bir USB bellek veya yerel dosya paylaşımıyla dağıtmak sınıf ağını rahatlatır.

- [ ] macOS/Windows öğrencilerine Podman machine kaynaklarını hatırlatın (en az 2 CPU, 4096 MiB; öneri, ölçülmedi) ve Windows'ta `podman machine set --rootful`.
- [ ] Yedek yol: her öğrencinin Developer Sandbox hesabı açık olsun (M00, LAB-00-04). Sandbox'ın 30 günlük süresi dolmuş olabilir; `versions.yaml` → `developer_sandbox`.
- [ ] GCP VM kullananlara M00 maliyet kurallarını hatırlatın: VM yalnızca ders sırasında çalışsın. Aynı VM'de OpenShift Local varsa M04 boyunca `crc stop`.

### 6.2 Bir gün önce

- [ ] Kendi demo makinenizde (tercihen öğrencilerle aynı tür: GCP RHEL 10 VM, rootless Podman) dokuz labı baştan sona yapın. Örnek çıktılardan sapmaları ve "doğrulanmalı" maddelerini `field-notes.md`'ye yazın; özellikle:
  - kube-proxy'nin `nftables` kipinde çalışması (LAB-04-01 Adım 7: `mode: nftables`) ve gerekirse `iptables` yedek yolu;
  - `kernel-modules-extra` sonrası ek modül (`nft_compat`, `xt_CT`) gerekip gerekmediği;
  - LAB-04-06 Adım 7'de `memhog`'un 20 saniyede `OOMKilled` olması. **Olmazsa** Adım 7'yi derste OpenShift Local'da veya Sandbox'ta projeksiyondan gösterin;
  - LAB-04-08 Adım 7'nin (cloud-provider-kind) rootless Podman ile çalışması: port eşlemesi, eşleşmeyen host için yanıt kodu, programı durdurunca proxy container'ının silinmesi. Çalışmazsa Demo C'yi atlayın;
  - LAB-04-09'daki hata metinleri ve katman sırası (aşağıdaki prova).
- [ ] **LAB-04-09 provası** (modül klasöründen, `modules/M04-kubernetes-fundamentals/`; kendi cluster'ınızda, `lab04` namespace'i boşken):

```bash
kubectl config current-context
kubectl run client -n lab04 --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
kubectl wait -n lab04 --for=condition=Ready pod/client --timeout=60s
kubectl apply -n lab04 -f labs/files/lab-04-09/
bash ../../scripts/m04/check-lab-04-09.sh --namespace lab04
kubectl delete -n lab04 -f labs/files/lab-04-09/ --ignore-not-found
kubectl apply -n lab04 -f instructor/solutions/lab-04-09/
kubectl rollout status -n lab04 deployment/shop --timeout=90s
bash ../../scripts/m04/check-lab-04-09.sh --namespace lab04
kubectl delete -n lab04 -f instructor/solutions/lab-04-09/
kubectl delete -n lab04 pod client
```

  **Açıklama:** Önce bozuk dosyaları uygulayıp `apply` çıktısındaki hata metnini (katman A) ve betiğin hangi kontrollerde `FAIL` verdiğini görün; ardından çözüm dosyalarıyla betiğin bütün kontrolleri geçtiğini (`RESULT: all checks passed`) doğrulayın. Bu, çözüm ile betiğin birbiriyle tutarlı olduğunu gösterir. Her katmandaki beklenen betik çıktısı `challenge-solutions.md` bölüm 10'dadır. `kubectl apply -f DİZİN` yalnızca `.yaml`/`.yml`/`.json` uzantılı dosyaları okur; bozuk dosyalar klasöründeki `teshis-kaydi.md` atlanır. Son iki satır provanın bıraktıklarını siler.

- [ ] Demo makinenizi hazırlayın: `demo-script.md` → "Demodan önce" listesi.
- [ ] LAB-04-09 teşhis kaydı şablonunu (`labs/files/lab-04-09/teshis-kaydi.md`) isteyen öğrenciler için basılı çoğaltın; kâğıt üzerinde katman katman doldurmak teşhis sırasını pekiştirir.
- [ ] LAB-04-08 Adım 9 ve LAB-04-06 Adım 7 yedeği için OpenShift Local'ı (ENV-01) veya bir Sandbox projesini hazır tutun; `kubectl`/`oc` istemcisinin o cluster'ın sürümüyle eşleştiğinden emin olun (kurs `kubectl`'i v1.37, OpenShift 4.22 ile sürüm kayması kuralının dışındadır).

### 6.3 Ders günü, başlamadan önce

- [ ] **Sınıf ağından registry ve indirme adreslerine erişimi deneyin:**

```bash
curl -sI https://registry.k8s.io/v2/ | head -1
curl -sI https://registry.access.redhat.com/v2/ | head -1
curl -sI https://registry-1.docker.io/v2/ | head -1
curl -sI https://dl.k8s.io/release/stable.txt | head -1
curl -sI https://kind.sigs.k8s.io/dl/v0.33.0/kind-linux-amd64 | head -1
curl -sI https://github.com | head -1
```

  **Açıklama:** Sırasıyla agnhost'un registry'si, UBI image'larının registry'si, `kindest/node`'un bulunduğu Docker Hub, `kubectl` indirme adresi, `kind` indirme adresi ve cloud-provider-kind'ın yayımlandığı GitHub. Her satır bir `HTTP/…` durum satırı vermelidir; registry'lerin kimlik doğrulama istemesi (`401`) erişimin olduğunu gösterir, sorun değildir. Yanıt gelmeyen adres varsa ilgili adımı demoya çevirin veya 6.1'deki arşiv yöntemini kullanın.

- [ ] Kendi cluster'ınızı kontrol edin: `kubectl config current-context` → `kind-m04`; `kubectl get nodes` → `Ready`; `kubectl get ns m04-demo` yok (demo temiz başlayacak); `kubectl get ingressclass` boş (önceki Demo C kalıntısı yok).
- [ ] Projeksiyona yansıtmayacağınız şeyler: `cat ~/.kube/config` (istemci sertifikası ve özel anahtar), Sandbox `oc login --token=...` satırı, GCP proje kimliği ve harici IP.
- [ ] İki terminali yan yana açın (`tmux` veya iki pencere); yazı boyutunu büyütün.
- [ ] Yedek ortam: kurulumu başarısız olan öğrenciler için Sandbox'a geçiş planı; o öğrenciler Namespace ve NodePort adımlarını atlar (README bölüm 7 tablosu).

---

## 7. Ders sonrası sıfırlama

Her öğrenci kendi cluster'ında çalıştığı için sınıflar arası paylaşımlı sıfırlama yoktur. Ama M04 labları cluster'da ve ana makinede kalıntı bırakabilir; özellikle LAB-04-08 Adım 7'nin (cloud-provider-kind) bıraktığı **varsayılan IngressClass**, sonraki labları ve CAP-00'ı sessizce bozar.

**Öğrenci makinelerinde (2. günün sonunda herkese çalıştırtın):**

```bash
kubectl config current-context
kubectl get all,configmaps,secrets,pvc,ingress -n lab04
kubectl get pv
kubectl get ingressclass
kubectl get gatewayclass 2>/dev/null
kubectl get gateway -A 2>/dev/null
kubectl get crd -o name | grep gateway.networking.k8s.io
kubectl get node m04-control-plane --show-labels | tr ',' '\n' | grep exclude-from-external-load-balancers
podman ps -a --filter name=kindccm --format '{{.Names}}'
pgrep -fl cloud-provider-kind
pgrep -fl 'kubectl port-forward'
kind get clusters
```

**Açıklama:**

- İlk satır doğru cluster'da olduğunuzu gösterir (`kind-m04`).
- İkinci satır `lab04`'te kalan nesneleri listeler. Beklenen: yalnızca `configmap/kube-root-ca.crt` (ve mini projeyi `lab04`'te yapan öğrencide onun nesneleri). Namespace silindiyse `NotFound` hatası beklenir.
- `kubectl get pv` boş olmalıdır; LAB-04-08 challenge 3'te `Retain` yapılmış bir PV `Released` durumunda kalmış olabilir.
- Sonraki dört satır cloud-provider-kind kalıntılarıdır: `cloud-provider-kind` IngressClass'ı ve GatewayClass'ı, `kind-ingress-gateway` Gateway'i ve Gateway API CRD'leri. Gateway API CRD'leri hiç kurulmadıysa `gatewayclass`/`gateway` komutları "the server doesn't have a resource type" hatası verir; `2>/dev/null` bu hatayı gizler, bu durumda çıktının boş olması beklenendir.
- Node label satırı `node.kubernetes.io/exclude-from-external-load-balancers=` yazmalıdır (LAB-04-08 Temizlik'te geri konan label). Hiçbir şey yazmazsa label geri konmamıştır.
- `podman ps ... kindccm` cloud-provider-kind'ın proxy container'larını, `pgrep` satırları arka planda unutulmuş süreçleri gösterir. `pgrep -fl` Linux ve macOS'ta çalışır.
- `kind get clusters` yalnızca `m04` yazmalıdır; LAB-04-01 challenge'ındaki `m04-multi` silinmemişse burada görünür ve bellek tüketir.

**Beklenen:** Yukarıda belirtilenler dışında hiçbir çıktı. Bir kalıntı çıkarsa:

| Kalıntı | Temizlik |
|---|---|
| `lab04`'te lab nesneleri | İlgili labın Temizlik bölümü; modül bittiyse LAB-04-09 "Modül sonu temizliği" |
| `cloud-provider-kind` IngressClass / GatewayClass / `kind-ingress-gateway` Gateway | Önce programı durdurun (`Ctrl+C` veya `pkill -f cloud-provider-kind`), sonra LAB-04-08 Temizlik'teki üç `kubectl delete` satırı. Gateway başka bir namespace'te kaldıysa `kubectl get gateway -A` çıktısındaki namespace'le silin. |
| Gateway API CRD'leri | İsteğe bağlı; LAB-04-08 Temizlik'teki `grep gateway.networking.k8s.io \| xargs kubectl delete` (yalnızca kendi `kind` cluster'ında; uyarıyı okutun) |
| Node label'ı eksik | `kubectl label node m04-control-plane node.kubernetes.io/exclude-from-external-load-balancers=` |
| `kindccm-...` container'ları | `podman rm -f AD` |
| `Released` PV | `kubectl delete pv AD`; node içindeki veri için `challenge-solutions.md` bölüm 9, challenge 3 |
| `m04-multi` cluster'ı | `kind delete cluster --name m04-multi`, ardından `kubectl config use-context kind-m04` |
| Unutulmuş `port-forward` | `pkill -f 'kubectl port-forward'` |

> **Uyarı (yıkıcı işlem):** Namespace, PVC, PV ve CRD silme geri alınamaz. Öğrencilere her silmeden önce `kubectl config current-context` çalıştırtın; çıktı `kind-m04` değilse durdurun.

**Kalmasında sakınca olmayanlar:** `m04` cluster'ı (CAP-00 aynı cluster'ı kullanır; silinmemesi önerilir), `kind` ve `kubectl` programları, `~/m04/` dizinindeki manifest'ler ve teşhis kaydı, `kernel-modules-extra` paketi ve `/etc/modules-load.d/iptables.conf`, `loginctl enable-linger` ayarı (geri almak isteyen: `loginctl disable-linger "$USER"`), Podman'daki image'lar.

**ENV-00 (Sandbox) öğrencileri:** Projeyi silemezler; içindekileri lab dosyalarıyla silmeleri yeterlidir (`kubectl delete all --all` yerine dosya ve adla silme). Askıya alınmamış bir CronJob kotayı tüketir; `kubectl get cronjobs` boş olmalı.

**Eğitmen tarafı:**

- [ ] Demo makinenizde `demo-script.md` → "Demodan sonra temizlik" adımlarını uygulayın ve yukarıdaki kontrol bloğunu kendinizde de çalıştırın.
- [ ] Bir sonraki sınıftan önce demo cluster'ını tamamen sıfırlamak en güvenli yoldur (silme, yeniden oluşturma). Önce context'i kontrol edin:

```bash
kubectl config current-context
kind delete cluster --name m04
kind create cluster --config ~/m04/kind-m04.yaml
kubectl get nodes
```

  > **Uyarı (yıkıcı işlem):** `kind delete cluster` cluster'ı ve içindeki bütün veriyi siler. Demo cluster'ınızda saklamak istediğiniz bir şey (ör. CAP-00 örneği) varsa önce manifest'lerini Git'te tuttuğunuzdan emin olun.

- [ ] GCP VM'inizi durdurun (M00 maliyet kuralları).
- [ ] Toplanan teşhis kayıtlarında kubeconfig parçası, token veya kişisel bilgi varsa saklamayın.
- [ ] Sınıfta gözlemlediğiniz yeni hataları, süre sapmalarını ve "doğrulanmalı" maddelerinin sonuçlarını `field-notes.md`'ye yazın.

---

## 8. Ek: Plan – README – slayt eşlemesi

Modül planı (`M04` planı) konu başlıklarını 1–21 olarak numaralandırır; README ise şablon gereği konuları 5. bölümün altında toplar, mimari, sürüm uyumu ve sorun gidermeyi ayrı bölümlerde verir. Slayt taslağı (`slides/outline.md`) henüz yazılmadı; aşağıdaki slayt sütunu plandaki S1–S9 bölümlemesidir.

| Plan bölümü | README bölümü | Slayt | Ardından gelen lab |
|---|---|---|---|
| 1 Genel bakış | 1 | S1 | — (açılış sorusu) |
| 2 Neden orkestrasyon | 5.1 | S1 | — |
| 3 Cluster'ın ana parçaları | 5.2 | S1 | `LAB-04-01` (Adım 6–7) |
| 4 API ve bildirimsel model | 5.3 | S1 | `LAB-04-01` |
| 5 `kubectl` ile çalışma | 5.4 | S1 | `LAB-04-01` |
| — (planda yok) Kubernetes'ten OpenShift'e köprü | 2.1 | S1 | — |
| — (planda yok) Lab ortamı, sürümler, image'lar | 3.1–3.3 | S1 | `LAB-04-01` |
| 6 YAML manifest yapısı | 5.5 | S2 | `LAB-04-02` |
| 7 Pod | 5.6 | S2 | `LAB-04-02` |
| 8 Namespace | 5.7 | S2 | `LAB-04-02` |
| 9 Label ve selector | 5.8 | S3 | `LAB-04-03`, `LAB-04-04` (Adım 4) |
| 10 ReplicaSet ve Deployment | 5.9 (+ Demo A) | S3 | `LAB-04-03` |
| 11 Service türleri | 5.10 (+ Demo B) | S4 | `LAB-04-04` |
| 13 ConfigMap ve Secret | 5.12 | S5 | `LAB-04-05` |
| 14 Sağlık kontrolleri | 5.13 | S6 | `LAB-04-06` |
| 15 Kaynak istek ve limitleri | 5.14 | S6 | `LAB-04-06` |
| 16 Job ve CronJob | 5.15 | S7 | `LAB-04-07` |
| 12 Ingress kavramı | 5.11 (+ Demo C) | S8 | `LAB-04-08` (Bölüm B) |
| 17 PV ve PVC kavramı | 5.16 | S8 | `LAB-04-08` (Bölüm A) |
| 18 Mimari | 6 | S9 (S1'deki bileşen diyagramıyla) | — |
| 19 Desteklenen/desteklenmeyen | 7 | S9 (ortam kısmı S1'de) | — |
| — (planda yok) Günlük operasyon, güvenlik, performans | 9 | S9 | — |
| — (planda yok) Otomasyon | 10 | S9 | Mini proje |
| 20 Sorun giderme | 11 | S9 | `LAB-04-09` |
| 21 Gerçek hayat senaryosu | 12 | S9 | Mini proje |
| — Mini proje | 13 | S9 | → CAP-00 |
