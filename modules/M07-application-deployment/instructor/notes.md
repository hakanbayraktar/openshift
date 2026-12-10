# M07 — Eğitmen Notları

Bu dosya, M07'yi (Uygulama Dağıtımı: Deployment, Service, Route ve Build) sınıfta anlatacak eğitmen için bölüm bölüm zaman planını, demo özetlerini, vurgulanacak noktaları, sınıfa sorulacak soruları, öğrencilerin sık yaptığı hataları ve çözümlerini, Developer Sandbox (ENV-00) ve OpenShift Local (ENV-01) ortam hazırlığını, ders sonrası sıfırlama adımlarını ve plan–README–demo–slayt–lab–hedef eşleme tablosunu içerir. Öğrencilere dağıtılmaz.

> **Not — Doğrulama ve sürüm notu:** Bu modüldeki `oc` komutları, bayraklar ve `apiVersion` değerleri OpenShift 4.22 belgelerinin kaynak deposundan (`openshift/openshift-docs`, `enterprise-4.22`) ve `openshift/oc`, `openshift/openshift-apiserver`, `openshift/api`, `cluster-samples-operator` kaynak kodundan **2026-12-08** tarihinde doğrulandı; gerçek bir cluster'da henüz çalıştırılmadı. Bütün lablar `DOCUMENTED` durumundadır. Her sınıftan önce bölüm 6'daki hazırlık listesini uygulayın ve sonuçları `field-notes.md`'ye yazın.
>
> **Son doğrulama tarihi (eğitmen doldurur):** `2026-12-08` (kaynak kod / belge) · canlı prova: ____

## İçindekiler

1. Bölüm bazında zaman planı
2. Demo senaryoları özeti
3. Vurgulanacak noktalar
4. Sınıfa sorulacak sorular
5. Sık yapılan öğrenci hataları ve çözümleri
6. Ders öncesi ortam hazırlığı (ENV-00 ve ENV-01)
7. Ders sonrası sıfırlama ve gün sonu durdurma disiplini
8. Ek: Plan – README – demo – slayt – lab – hedef eşlemesi

---

## 1. Bölüm bazında zaman planı

Modül planı **teori 3 saat (180 dk) + lab 4 saat (240 dk)** öngörür. Labların süre toplamı 240 dakikadır (`LAB-07-01` 35, `LAB-07-02` 35, `LAB-07-03` 30, `LAB-07-04` 45, `LAB-07-05` 35, `LAB-07-06` 30, `LAB-07-07` 30); `LAB-07-02`'nin NetworkPolicy ek adımı +10 dk'dır.

> **Not — En kritik zamanlama kararı:** Build beklemeleri. `LAB-07-04`'teki ilk S2I build'i ve `LAB-07-07`'deki `notes-api-v2` build'i, cluster'ın internet hızına ve Sandbox build kotasına göre 3–8 dakika sürebilir (ölçülmedi). Build başlar başlamaz anlatıma geçin (README 5.8) ve `LAB-07-07`'nin Görev 2'sini isterseniz `LAB-07-06`'dan önce başlatın. Demo D4 için build'i ders öncesinde bir kez çalıştırın ki builder image önbellekte olsun.

**Önerilen sınıf modeli: iki gün (veya iki uzun yarım gün), toplam ~8 saat (molalar dahil).**

### Blok 1 — Dağıtım, Service, Route ve TLS (~3 sa 50 dk, molalar dahil)

| Saat | Süre | Bölüm | Demo / Lab | Slayt | Not |
|---|---|---|---|---|---|
| 0:00 | 10 dk | Açılış: kaynak → build → image → Deployment → Service → Route zinciri; ENV-00/ENV-01 farkı (README 1, 3) | — | S1 | "M06'da katalogdan bir uygulama açtınız; bugün her halkayı kendiniz kuracaksınız." |
| 0:10 | 22 dk | Workload'lar, Deployment'a OpenShift gözüyle bakmak, `DeploymentConfig` notu, rastgele UID ve `restricted-v2`, Service, hazır image'dan dağıtım (5.1, 5.2, 5.3, 5.6) | — | S1 | **Atlanamaz:** "Image'ı düzeltin, yetki yükseltmeyin." |
| 0:32 | 8 dk | **Demo D1** — `oc create deployment` ↔ `oc new-app`; root isteyen nginx'in `CrashLoopBackOff`'u; UID kanıtı | `D1` | S1 | Root image hatasını bilerek yaşatın. |
| 0:40 | 35 dk | Hazır image'dan dağıtım ve Service | `LAB-07-01` | S1 | Sınıfı Yol A' (kurs image'ı `ghcr.io/hakanbayraktar/hello-web:v3`) ile başlatın; Yol B yedektir (bölüm 6.1). |
| 1:15 | 10 dk | Mola | — | — | — |
| 1:25 | 24 dk | Router, host adı ve joker DNS, Route oluşturma ve YAML alanları, Ingress ilişkisi, istek yolu, NetworkPolicy okuma (5.4) | — | S2 | **Atlanamaz:** Route bir Service'e işaret eder; 503 router'ındır. |
| 1:49 | 6 dk | **Demo D2** — Route, istek yolu ve 503 | `D2` | S2 | — |
| 1:55 | 35 dk (+10) | Route ile dışarıya açma (+ NetworkPolicy ek adımı) | `LAB-07-02` | S2 | **Atlanamaz.** ENV-01'de `CURL_OPTS` adımını birlikte yapın. Ek adım zaman yoksa D2 sonuna 3 dk demo olarak eklenir. |
| 2:30 | 10 dk | Mola | — | — | — |
| 2:40 | 19 dk | TLS sonlandırma türleri, `insecureEdgeTerminationPolicy`, service serving certificate, varsayılan sertifika (5.5) | — | S3 | "Asıl soru: TLS nerede çözülüyor, istemci kimin sertifikasını görüyor?" |
| 2:59 | 6 dk | **Demo D3** — Üç türde sunulan sertifikayı karşılaştırma | `D3` | S3 | — |
| 3:05 | 30 dk | Route TLS sonlandırma türleri | `LAB-07-03` | S3 | Sandbox izinleri doğrulanmadıysa ENV-01 öğrencileri yapar, Sandbox öğrencileri eşleşip izler. Re-encrypt kısmı demo olarak geçilebilir. |
| 3:35 | 15 dk | Blok kapanışı, soru-cevap, `LAB-07-01..03` temizlik kontrolü (LAB-07-03 Temizlik) | — | S3 | Sandbox kotasını `LAB-07-04` için boşaltın. |

### Blok 2 — Build, Rollout ve Dağıtım Stratejileri (~4 sa 15 dk, molalar dahil)

| Saat | Süre | Bölüm | Demo / Lab | Slayt | Not |
|---|---|---|---|---|---|
| 0:00 | 22 dk | Build stratejileri, S2I adımları, `oc new-app` ile Git'ten dağıtım, BuildConfig alanları ve sırlar, Build ve build Pod'u, Docker stratejisi (5.7) | — | S4 | **Atlanamaz:** `oc get bc -o yaml` webhook sırrı içerir. |
| 0:22 | 8 dk | **Demo D4** — Canlı S2I build logu ve tetikleyici zinciri | `D4` | S4 | Build'i başlatın, logu okurken 5.8'e geçin. |
| 0:30 | 10 dk | ImageStream: işaretçi + geçmiş; `oc tag`, `oc import-image`; image tetikleyicisi ve iki tuzak (5.8) | — | S4 | D4'teki build bu sırada biter. |
| 0:40 | 45 dk | Git kaynağından build | `LAB-07-04` | S4 | **Atlanamaz.** Build beklemesinde README 5.8'i birlikte okuyun. |
| 1:25 | 10 dk | Mola | — | — | Build'i bitmeyen öğrencilere masa başı destek. |
| 1:35 | 12 dk | Revizyonlar ve ReplicaSet'ler, rollout komut ailesi, `undo` neyi geri alır, ölçekleme (5.9) | — | S5 | "Ölçekleme revizyon değildir." |
| 1:47 | 8 dk | **Demo D5** — `curl` döngüsü açıkken `oc set image`, hatalı tag, `undo` | `D5` | S5 | Ekranı ikiye bölün. |
| 1:55 | 35 dk | Rollout, rollback ve ölçekleme | `LAB-07-05` | S5 | **Atlanamaz.** Adım 4'teki `rollout status` hatasının beklendiğini önceden söyleyin. |
| 2:30 | 10 dk | Mola | — | — | `LAB-07-07` Görev 2'nin build'ini şimdi başlatmak isteyenler başlatabilir. |
| 2:40 | 15 dk | RollingUpdate, `maxSurge`/`maxUnavailable` hesabı, readiness probe'un rolü, Recreate, Route tabanlı mavi-yeşil/kanarya (5.10) | — | S6 | Hesabı tahtada `replicas: 4` ve `2` için yapın. |
| 2:55 | 5 dk | **Demo D6** — Route ağırlıkları 50/50 ve dağılım sayımı | `D6` | S6 | — |
| 3:00 | 30 dk | Dağıtım stratejileri | `LAB-07-06` | S6 | Recreate'te `503` aralığını öğrencilere saydırın. |
| 3:30 | 10 dk | Mimari özeti, sorun giderme tablosu, gerçek hayat senaryosu (6, 11, 12) | — | S7 | "Cuma akşamı" senaryosunu sınıfla adım adım konuşun. |
| 3:40 | 30 dk | Challenge: kanarya yayını ve geri dönüş | `LAB-07-07` | S7 | Rapor şablonunu doldurmaya zaman bırakın. |
| 4:10 | 5 dk | Kapanış: mini proje (13), quiz yönlendirmesi, `field-notes.md`, gün sonu durdurma | — | S7 | ENV-01 öğrencileriyle `crc stop` ve VM durdurmayı teyit edin (bölüm 7). |

Dağılım: teori ve demolar ~180 dk (açılış/kapanış dahil), lablar 240 dk (+10 dk ek adım), molalar 40 dk. Bloklar sırasıyla ~3 sa 50 dk ve ~4 sa 15 dk.

### Kendi kendine çalışma temposu

Dört oturum önerilir. ENV-01 kullanıyorsanız her oturumun başında `crc start`, sonunda `crc stop` ve VM durdurma uygulanır.

| Oturum | İçerik | Tahmini süre |
|---|---|---|
| 1 | README 1–5.3, 5.6 + LAB-07-01 | ~1 sa 30 dk |
| 2 | README 5.4–5.5 + LAB-07-02 (ek adım dahil) + LAB-07-03 | ~2 sa |
| 3 | README 5.7–5.8 + LAB-07-04 | ~1 sa 45 dk |
| 4 | README 5.9–5.10, 6–12 + LAB-07-05 + LAB-07-06 + LAB-07-07 | ~2 sa 45 dk |
| (5) | Mini proje | ~1–2 sa |

### Profil bazlı hız

- **Kubernetes deneyimi olanlar:** 5.1 ve 5.3'ü hızlı geçerler. Onları `LAB-07-01` Challenge 1 (root nginx), `LAB-07-03` Challenge 1–3 ve `LAB-07-05` Challenge 1'e (tetikleyici ile `undo` etkileşimi) yönlendirin.
- **Geliştirici geçmişi olanlar:** S2I ve build'leri sever, Route ve TLS'te zorlanabilirler. `LAB-07-03`'te `show_cert` çıktısını yan yana okumalarına yardım edin.
- **Yönetici geçmişi olanlar:** NetworkPolicy ve router konusunda soru sorarlar. Kapsamı M14 ve M11'e işaret ederek sınırlayın; host network ayrıntısı bu modülün konusu değildir.

### Zaman daralırsa

- **Atlanamaz:** `LAB-07-02` (Route, edge + Redirect, 503), `LAB-07-04` (S2I, ImageStream, tetikleyici), `LAB-07-05` (rollout, bozuk sürüm, `undo`); README 5.2 uyarısı (yetki yükseltme yok), 5.7.4 sır uyarısı, 5.8.4 tetikleyici tuzakları.
- **Kısaltılabilir veya demo olarak gösterilebilir:** `LAB-07-02` NetworkPolicy ek adımı; `LAB-07-03` re-encrypt kısmı (Adım 5); `LAB-07-04` Adım 7 (ikinci build; D4'te gösterilir); `LAB-07-06` Adım 4 (Recreate, eğitmen ekranında); webhook anlatımı.
- **Ödeve kaydırılabilir:** Bütün lab challenge'ları; `LAB-07-07` (rapor teslimiyle) ve mini proje.

### Uzun bekleme noktaları (anlatım yerleştirilebilir)

| Bekleme | Yaklaşık | Bu sırada anlatın |
|---|---|---|
| `LAB-07-01` Adım 2: ilk image çekilmesi | 15–60 sn (ölçülmedi) | `restricted-v2` ve UID aralığı (5.2) |
| `LAB-07-03` Adım 2–3: serving certificate Secret'ının oluşması ve Pod'un başlaması | Birkaç saniye – 1 dk | `service-ca` denetleyicisi ve otomatik yenileme (5.5.5) |
| `LAB-07-04` Adım 3: ilk S2I build'i | 3–8 dk (ölçülmedi) | README 5.8 (ImageStream) ve bölüm 6(b) build yolu diyagramı |
| `LAB-07-04` Adım 7: ikinci build | 2–6 dk (ölçülmedi) | 5.8.4 tetikleyici ve iki tuzak |
| `LAB-07-05` Adım 4: `rollout status --timeout=60s` | 60 sn | `maxSurge`/`maxUnavailable` hesabı (2 kopya) |
| `LAB-07-07` Görev 2: `notes-api-v2` build'i | 3–8 dk (ölçülmedi) | Rapor şablonunun başlangıç satırı; gerçek hayat senaryosu (12) |

Süreler tahminidir; `field-notes.md` ölçümleriyle güncellenecektir.

---

## 2. Demo senaryoları özeti

Ayrıntılı komutlar ve konuşma metni: `demo-script.md`.

| Demo | Süre | Slayt | Ne gösterir | Öğrenciye mesaj |
|---|---|---|---|---|
| D1 | 8 dk | S1 | `oc create deployment` ile `oc new-app`'in ürettiği nesneler; root isteyen `nginx`'in `CrashLoopBackOff`'u ve logdaki `Permission denied`; `id` ile rastgele UID | "OpenShift'e hazır image'ı seçin; çözüm yetki değil image'dır." |
| D2 | 6 dk | S2 | `oc expose service` → Route; host adı; `oc get pods/svc/endpointslices/routes` ile yol; kopya 0 → 503 sayfası | "503 sayfası router'ın 'gönderecek Pod'um yok' demesidir." |
| D3 | 6 dk | S3 | `show_cert` ile edge, passthrough ve re-encrypt'te sunulan sertifika | "Passthrough'da istemci Pod'un sertifikasını görür." |
| D4 | 8 dk | S4 | `oc new-app python:3.12-ubi9~GIT` → canlı `oc logs -f bc/…`; S2I aşamaları; `oc describe is`; ikinci build → yeni revizyon | "Yeni build → etiket değişir → tetikleyici → rollout." |
| D5 | 8 dk | S5 | `curl` döngüsü açıkken `agnhost` 2.67.0 → 2.68.0 `oc set image`; hatalı tag → `ImagePullBackOff`, kesinti yok; `oc rollout undo` | "Bozuk sürüm hazır olmadığı sürece eskiler kapanmaz." |
| D6 | 5 dk | S6 | `oc set route-backends` 50/50; 20 istekte dağılım; tarayıcı çerezi | "Ağırlıklar görecelidir; tarayıcı çerezle aynı Pod'da kalır." |

---

## 3. Vurgulanacak noktalar

1. **Zincir:** kaynak → build → image → Deployment → Service → Route. Her halkanın bir `oc` komutu ve bir sorun belirtisi vardır (README 6 ve 11).
2. **Image güvenliği:** OpenShift container'ı rastgele bir UID ve GID 0 ile çalıştırır. Root isteyen image'ın çözümü image'ı düzeltmektir (`USER 1001`, `chgrp 0`, `chmod g=u`, port > 1024); `anyuid` gibi yetki yükseltmeleri bu modülde **önerilmez** (M10/M14).
3. **Route → Service:** Route bir Service'e işaret eder, Deployment'a değil. `oc expose deployment` Service üretir, `oc expose service` Route üretir.
4. **503 router'ındır:** "Application is not available" sayfası uygulamanın değil router'ın sayfasıdır; hazır Pod yoktur veya Service seçicisi eşleşmez.
5. **Edge + Redirect varsayılan tercihtir;** passthrough uygulamanın TLS yönetmesi gerektiğinde, re-encrypt uçtan uca şifreleme + HTTP özellikleri gerektiğinde.
6. **Sırlar:** `oc get bc -o yaml` webhook sırrı, `oc get secret -o yaml` özel anahtar içerir. Ekran paylaşımında ve raporlarda kullanılmaz.
7. **ImageStream registry değildir;** işaretçi ve geçmiştir. `oc tag latest v1` sürüm disiplininin ImageStream karşılığıdır.
8. **Tetikleyici tuzakları:** `oc set triggers --manual`'ı `--from-image` olmadan çalıştırmak Deployment'ı duraklatır; tetikleyicili Deployment'ta `oc set image` geri yazılabilir.
9. **Ölçekleme revizyon değildir;** `undo` Pod şablonunun tamamını geri alır ve yeni bir revizyon numarası alır.
10. **Kesintisizliğin ön koşulu readiness probe'dur;** 2 kopyada `maxUnavailable` 0'a yuvarlanır.
11. **Sandbox'taki Route internete açıktır.** Lab bitince silinir.
12. **Kanarya:** sağlık kontrolleri her hatayı yakalamaz (`FAULT_MODE=errors`); kararlar ölçümle verilir, geri dönüş komutu önceden yazılır.

---

## 4. Sınıfa sorulacak sorular

| Ne zaman | Soru | Beklenen yanıt |
|---|---|---|
| S1 sonu | "`oc new-app` bir image'dan neler üretir? `oc create deployment`'tan farkı?" | ImageStream + Deployment (tetikleyicili) + Service; `create deployment` yalnızca Deployment. Route yok. |
| S1 | "Root isteyen bir image `CrashLoopBackOff`'a düştü. İlk çözümünüz?" | Logu okumak; image'ı root olmadan çalışacak şekilde düzeltmek veya OpenShift'e hazır bir image seçmek. Yetki yükseltmek değil. |
| S2 | "Route'un host adı nereden geliyor?" | `<route>-<proje>.<uygulama alan adı>`; joker DNS kaydı router'a gider. |
| S2 | "Kopya 0 iken 503'ü kim üretti?" | Router. |
| S2 (ek adım) | "Sandbox'ta başka bir öğrencinin Pod'u sizin Service'inize erişebilir mi?" | Hayır; `allow-same-namespace` ve router/monitoring istisnaları dışında bağlantı kabul edilmez. |
| S3 | "Uygulama mTLS ile istemci sertifikası doğrulayacak. Hangi tür?" | Passthrough. |
| S3 | "Re-encrypt'te router Pod sertifikasına neden güveniyor?" | Sertifika service CA ile imzalı ve `destinationCACertificate` boşken router service CA ile doğrular. |
| S4 | "Build Pod'u neden `Completed` olarak kalıyor?" | Logunu sonradan okuyabilmek için. |
| S4 | "ImageStream bir registry midir?" | Hayır; image'lara işaret eden etiketler ve geçmiştir. |
| S5 | "Kopya sayısı 2, varsayılan ayarlar. Geçişte en çok kaç Pod olur, en az kaçı hazır kalır?" | 3 Pod; 2 hazır. |
| S5 | "Undo sonrası revizyon numarası neden yükseldi?" | Geri dönüş de yeni bir revizyondur; eski numara en yükseğe taşınır. |
| S6 | "Recreate'i ne zaman seçmek zorundasınız?" | İki sürüm aynı anda çalışamıyorsa (şema), RWO volume paylaşılıyorsa. |
| S6 | "Mavi-yeşil ile kanarya farkı?" | Mavi-yeşil tek hamlede geçiş; kanarya kademeli pay. |
| S7 | "Route 503, Pod `Running`. İlk üç kontrol?" | `READY` sütunu / readiness; `EndpointSlice` boş mu; Service seçicisi ve `targetPort`. |

**Lab içi "Eğitmen Notu" sorularının yanıtları:**

| Lab | Soru | Beklenen yanıt |
|---|---|---|
| LAB-07-01 | "Image'da `USER 1001` yazıyor, Pod neden 1000680000 ile çalışıyor?" | `restricted-v2` image'daki `USER`'ı değil, projenin UID aralığının ilk değerini kullanır. |
| LAB-07-01 | "`EndpointSlice` boş olsaydı `curl` ne derdi?" | Service'in arkasında Pod olmadığı için bağlantı kurulamaz (`Connection refused` veya zaman aşımı). |
| LAB-07-03 | "Passthrough'da router hangi bilgiyle doğru Pod'u buluyor?" | TLS el sıkışmasındaki SNI alanındaki host adıyla. |
| LAB-07-04 | "`v1` etiketi `latest`'ten farklı olarak neden değişmedi?" | `oc tag` o anki digest'i kopyalar; `v1` build çıktısı değildir, yalnızca `latest` güncellenir. |
| LAB-07-05 | "Kopya sayısı 1 olsaydı Adım 4'te kullanıcılar etkilenir miydi?" | Hayır: `maxUnavailable` = floor(0,25) = 0, `maxSurge` = ceil(0,25) = 1; eski Pod yeni Pod hazır olana kadar kalır. Probe yoksa sorunsuz yayında bile kısa hatalar görülebilirdi. |
| LAB-07-05 | "Undo sonrası `v2` neden eski numarasında kalmadı da yeni bir numara aldı?" | Geri dönüş yeni bir revizyondur; dönülen eski revizyon en yüksek numaraya taşınır ve eski numarası listeden kalkar. Sabit numara beklemeyin: `oc new-app`'in yer tutucu revizyonu (revizyon 1) ve LAB-07-04'teki build sayısı numaraları kaydırır. |
| LAB-07-05 | "Revizyon 1 neden hiç Pod üretmedi?" | `oc new-app`, tetikleyicili container'ın image alanına yer tutucu olarak tek boşluk (`" "`) yazar; Deployment denetleyicisi bu şablonla revizyon 1'i açar ama boşluklu image ile Pod oluşturulamaz. Gerçek image'ı tetikleyici yazınca revizyon 2 oluşur (`oc` `app.go`). |
| LAB-07-06 | "Recreate kesintisini kısaltmak için ne yapabilirsiniz?" | Açılış süresini kısaltmak, image'ı node'lara önceden çekmek, hazır olma kontrolünü sıkılaştırmak; gerçekten gerekmiyorsa RollingUpdate seçmek. |
| LAB-07-06 | "Mavi-yeşilde veritabanı şeması değişiyorsa ne olur?" | Geri dönüş zorlaşır; şema değişiklikleri geriye uyumlu (genişlet-daralt) yapılmalı. |
| LAB-07-07 | "`v3`'ü %10 yerine %1 ile deneseydiniz hatayı 100 istekle görebilir miydiniz?" | Büyük olasılıkla hayır (beklenen ~1 hatalı istek); düşük paylarda daha uzun gözlem ve daha çok istek gerekir. |
| LAB-07-07 | "Bu süreci kim otomatikleştirebilir?" | Metrik tabanlı kademeli yayın araçları: Argo Rollouts, Service Mesh; izleme M27, CI/CD M28. |

---

## 5. Sık yapılan öğrenci hataları ve çözümleri

| Hata | Belirti | Nasıl ele alınır |
|---|---|---|
| Docker Hub'dan root isteyen image dağıtmak | `CrashLoopBackOff`, logda `Permission denied` / port 80 | Bilerek yaşatın (D1, `LAB-07-01` Challenge 1). Çözüm: OpenShift'e hazır image veya image'ı düzeltmek. `anyuid` önermeyin. |
| Route'u Deployment'a açmaya çalışmak | `oc create route … --service=deployment/…` hatası; `oc expose deployment` Service üretiyor | 5.4.3'teki iki adımlı zinciri tahtaya çizin. |
| Service `targetPort` uyuşmazlığı | Route 503, `EndpointSlice` dolu ama bağlantı reddediliyor veya boş | `oc get endpointslices`, `oc describe svc`; `LAB-07-01` Challenge 2. |
| `https://` yerine `http://` ile edge Route denemek (Redirect yok) | Router hata sayfası | `--insecure-policy=Redirect`; varsayılan `None`. |
| Passthrough ile edge'i karıştırmak | Edge Route'u TLS sunan Pod'a açmak → hata | `LAB-07-03` Challenge 1. |
| ImageStream'i registry sanmak | "Image'ı ImageStream'e push ettim" ifadesi | 5.8.1: image dahili registry'de, ImageStream işaretçi. |
| Build bitmeden Route'u denemek / `oc tag` çalıştırmak | 503; `oc tag` → `not found` | `oc get builds` → `Complete` kontrolü. |
| `rollout undo`'nun tag'i değil şablonu geri aldığını kaçırmak | Undo sonrası "image neden değişmedi / neden geri değişti" | 5.9.2 ve `LAB-07-05` Challenge 1. |
| Kotaya takılan build veya ölçekleme (ENV-00) | Build `Pending`, `exceeded quota` | `oc describe quota`; önceki labların temizliği; build Pod'larını silmek. |
| `oc get bc -o yaml` çıktısını sohbete/rapora yapıştırmak | Webhook sırrı açığa çıkar | Hemen uyarın. Sır sızdıysa eski tetikleyiciyi **kaldırıp** yenisini ekleyin: önce `oc set triggers bc/AD --from-github --remove`, sonra `oc set triggers bc/AD --from-github`. Yalnızca `--from-github` çalıştırmak mevcut tetikleyicinin yanına **ek** bir tetikleyici ekler ve sızan sır geçerli kalır (`oc` `release-4.22`, `pkg/cli/set/triggers.go`). Generic webhook sırrı da sızdıysa aynısını `--from-webhook` ile yapın. Kalıcı çözüm: sırrı bir Secret'ta (`WebHookSecretKey` anahtarı) tutup BuildConfig'te `secretReference` ile başvurmak; sızınca yalnızca Secret'ı değiştirirsiniz (`builds-webhook-triggers.adoc`). |
| `oc set triggers deployment/AD --manual` (`--from-image` olmadan) | Deployment duraklar, değişiklikler uygulanmaz | `oc rollout resume deployment/AD`; 5.8.4 Uyarı 2. |
| ENV-01'de yeni Route host'u için `CURL_OPTS`'u güncellememek (`LAB-07-02`) | `Could not resolve host` | `LAB-07-03`'ten itibaren `--connect-to ::127.0.0.1:` kullanılıyor; `LAB-07-02`'de Adım 4'teki yeniden tanımlamayı gösterin. |
| İkinci terminalde değişkenleri tanımlamamak | Döngüde boş adres veya `000` | Döngü bloklarının ilk satırları. |
| Recreate patch'inde `rollingUpdate: null`'ı unutmak | `Forbidden: may not be specified when strategy type is 'Recreate'` | `LAB-07-06` Adım 4 komutu aynen. |
| `oc set route-backends`'in listeyi yeniden yazdığını bilmemek | Bir Service Route'tan kayboluyor | `LAB-07-07` Görev 5 ipucu; ağırlık 0 ile tutmak. |

---

## 6. Ders öncesi ortam hazırlığı (ENV-00 ve ENV-01)

### 6.1 Bir hafta önce

- [ ] **`hello-web` image'ı:** Sınıfta önerilen yol **Yol A'**: herkese açık kurs image'ı `ghcr.io/hakanbayraktar/hello-web:v3` (`APP_IMAGE=ghcr.io/hakanbayraktar/hello-web:v3`). Image, kurs reposundaki `applications/hello-web/Containerfile.v3`'ten `.github/workflows/publish-hello-web.yml` ile `linux/amd64` ve `linux/arm64` için build edilir; yalnızca `v3` etiketi vardır; anonim manifest isteği 2026-12-08'de `200` döndü. Ders öncesi kendi makinenizde `podman pull ghcr.io/hakanbayraktar/hello-web:v3` ile anonim çekilebildiğini, Sandbox'ta ve ENV-01'de bir kez `oc create deployment` ile çalıştığını kontrol edin. Yol A (öğrencinin kendi quay.io deposu) evde çalışanlar içindir. Sınıf ağı veya cluster `ghcr.io`'ya erişemiyorsa herkesi **Yol B**'ye alın (`registry.access.redhat.com/ubi10/httpd-24:10.3`; kurs image'ı gerektirmez).
- [ ] **Ön kontrol betiği:** `bash scripts/m07/preflight.sh` (kurs reposunun kökünden; salt okunur) oturumu, proje oluşturma yetkisini, `python:3.12-ubi9` builder etiketini, Git deposuna erişimi ve lab image'larının registry'de bulunduğunu tek seferde denetler. Sandbox ve ENV-01 için ayrı ayrı çalıştırıp sonucu `field-notes.md`'ye yazın.
- [ ] **Builder etiketi:** Sandbox'ta ve ENV-01'de `oc get istag python:3.12-ubi9 -n openshift`. Yoksa öğrencilere yedek builder komutunu (`registry.access.redhat.com/ubi9/python-312:9.9~…`) baştan verin.
- [ ] **Git erişimi:** `https://github.com/hakanbayraktar/openshift` herkese açık mı ve `applications/notes-app/api` dizini güncel mi? Kurs dalında son commit'in build edildiğini bir kez görün. Repoyu klonlayamayan öğrenciler lab dosyalarını `M07_FILES=https://raw.githubusercontent.com/hakanbayraktar/openshift/main/modules/M07-application-deployment/labs/files` adresinden okur; bu adres yalnızca dosyalar `main` dalına gönderildikten sonra çalışır: `curl -sI "$M07_FILES/lab-07-02/allow-from-openshift-ingress.yaml" | head -n 1` → `HTTP/2 200`.
- [ ] **Sandbox provası:** `LAB-07-03`'ü (serving certificate annotation'ı, passthrough, re-encrypt) ve `LAB-07-02` Ek-1'deki `oc auth can-i create networkpolicies`'i Sandbox'ta deneyin; sonucu `field-notes.md`'ye ve gerekirse sınıf duyurusuna yazın.
- [ ] **Build süresi:** `LAB-07-04`'ü bir kez baştan sona yapın; ilk ve ikinci build sürelerini not edin. Sandbox'ta iki build'in aynı anda kotaya sığıp sığmadığını kontrol edin (`LAB-07-07`).
- [ ] **ENV-01 öğrencileri:** GCP VM kılavuzunu tamamlamış olmalı; `crc start` çalışıyor, SOCKS tüneli (G.5) kurulu.

### 6.2 Bir gün önce

- [ ] Demo ortamınızda (ENV-01 önerilir) `m07-demo` projesini açın ve D4 için `notes-api`'yi bir kez build edin (builder image'ı önbelleğe girer). Demo günü projeyi silip D4'te yeniden oluşturabilir veya hazır build'i gösterebilirsiniz (`demo-script.md`, "Demodan önce").
- [ ] `agnhost:2.67.0` ve `2.68.0` image'larını demo cluster'ında bir kez çekin (D5).
- [ ] D2 için `LAB-07-02` Ek-2 politikalarını demo ortamında deneyin; Route'un politikalarla `200` verdiğini doğrulayın. OpenShift Local `platform: none` ile kurulduğu için router HostNetwork kipindedir; `allow-from-openshift-ingress` politikasında `policy-group.network.openshift.io/host-network` seçicisi de bulunur (README 5.4.7). Prova gözlemi (OpenShift Local 5.0.0, 2026-12-10): `openshift-host-network` projesi `ingress` etiketini de taşıdığı için yalnızca `ingress` seçicili politika da `200` verdi; "tek seçici Route'u bozar" demosu bu sürümde **çalışmaz**. Bunun yerine iki projenin etiketlerini gösterin (`oc get ns openshift-ingress openshift-host-network --show-labels`, yönetici).
- [ ] Sandbox hesabınızda eski M06 uygulamalarını silin (kota).

### 6.3 Ders günü, başlamadan önce (15–20 dk önce)

```bash
oc whoami
oc whoami --show-server
oc project -q
oc get istag python:3.12-ubi9 -n openshift
oc get projects | grep -E 'lab07|m07' || echo "no leftover projects"
```

**Açıklama:** Doğru kullanıcıda ve cluster'da olduğunuzu, builder etiketinin bulunduğunu ve önceki sınıftan proje kalmadığını doğrular. ENV-01 demo VM'inde ayrıca `crc status` → `CRC VM: Running`, `OpenShift: Running`. Aynı kontrollerin betikli hali: `bash scripts/m07/preflight.sh` (salt okunur; `PASS`/`WARN`/`FAIL` yazar, `FAIL` varsa 1 ile çıkar).

- [ ] Terminal yazı boyutu büyük; ekran ikiye bölünebilir (D5, `LAB-07-05`).
- [ ] Tarayıcı profilinde Sandbox ve (ENV-01 için) SOCKS proxy'li profil hazır.
- [ ] Ekranda token, kubeconfig veya kişisel bilgi yok.

---

## 7. Ders sonrası sıfırlama ve gün sonu durdurma disiplini

Bu modülde paylaşımlı cluster yoktur; her öğrenci kendi Sandbox'ında ve/veya kendi OpenShift Local ortamında çalışır. Ders sonunda üç şey temizlenir: **lab nesneleri**, **build ve image kalıntıları** ve **ENV-01 maliyeti**.

### 7.1 Öğrenci tarafı — ENV-00 (Developer Sandbox) temizliği

> **Uyarı:** Sandbox'ta size verilen `<KULLANICI>-dev` projesini **silmeyin**; yalnızca labların oluşturduğu nesneleri silin. Sandbox'ın hazır NetworkPolicy'lerine dokunmayın.

```bash
oc whoami
oc project -q
oc delete all -l 'app in (hello-web,hello-app,m07-client,root-nginx,root-free-web,broken-web,preview,tls-app,notes-blue,notes-green,notes-api-v3)'
oc delete deployment,service,buildconfig,imagestream -l 'app in (notes-api,notes-api-v2,notes-api-docker)'
oc delete route notes-api --ignore-not-found
oc delete secret tls-app-cert --ignore-not-found
oc get all,buildconfig,imagestream,route -l 'app in (hello-web,hello-app,m07-client,tls-app,notes-api,notes-api-v2,notes-api-v3,notes-blue,notes-green,notes-api-docker)'
```

**Açıklama:**

- İlk iki komut doğru kullanıcıda ve projede olduğunuzu doğrular.
- Üçüncü komut `LAB-07-01..03`, `LAB-07-06` ve `LAB-07-07`'nin `v3`'ünü; dördüncü komut `oc new-app` ile oluşan `notes-api` ailesini (`applications/notes-app/README.md` bölüm 11) siler. `Route`, `BuildConfig`, `Build` ve `ImageStream` OpenShift'te `all` kategorisindedir; ikinci komuttaki açık liste notes-app README'siyle aynı olsun diye yazılmıştır.
- Son komut `No resources found` döndürmelidir. `oc get pods` ile `Completed` build Pod'u kalmadığını da kontrol edin.
- **Sır kontrolü:** Raporlarda ve notlarda `oc get bc -o yaml`, `oc get secret -o yaml`, token veya kubeconfig içeriği olmamalı.

> **İpucu — Betikle:** `bash scripts/m07/reset.sh` bu bölümdeki etiket seçicileriyle (ve LAB-07-02 Ek-2'nin `course-lab=lab-07-02` NetworkPolicy'leriyle) etkin projede neyin silineceğini **yalnızca listeler**; `--yes` ile onay sorup siler. `tls-app-cert` Secret'ını yalnızca service CA'nın `tls-app` için ürettiği Secret ise, `notes-api` Route'unu yalnızca bir `notes-api*` Service'ine işaret ediyorsa siler. Projeyi silmez; sistem projelerini reddeder.

### 7.2 Öğrenci tarafı — ENV-01 (OpenShift Local, GCP VM) temizliği ve gün sonu durdurma

> **Uyarı (yıkıcı işlem):** `oc delete project` geri alınamaz. Silmeden önce `oc whoami` (`developer`) ve `oc whoami --show-server` (`https://api.crc.testing:6443`) komutlarını mutlaka öğrencilere çalıştırtın.

VM'de:

```bash
oc whoami
oc whoami --show-server
oc delete project lab07-web lab07-notes lab07-other --ignore-not-found
oc get projects
```

**Açıklama:** Modülün açtığı üç projeyi (`lab07-other` yalnızca `LAB-07-02` Ek-2'de) siler. `default` veya `openshift-*` projelerine dokunulmaz.

> **İpucu — Betikle:** `bash scripts/m07/reset.sh --projects` aynı üç projeyi listeler; `--projects --yes` onay sorup siler. Betik yalnızca bu üç adı tanır ve bir projeyi ancak `openshift.io/requester` annotation'ı oturumdaki kullanıcıyla aynıysa (projeyi siz açtıysanız) siler; başka adlı projelere hiç dokunmaz.

> **Uyarı — Maliyet (gün sonu durdurma disiplini):** GCP VM'i çalıştığı sürece saatlik makine ve RHEL lisansı ücreti üretir. Sıra kritik önemdedir: **önce `crc stop`, sonra VM durdurma.**

1. **VM'de OpenShift Local'ı durdurun:**

```bash
crc stop
crc status
```

   **Açıklama:** `crc status` çıktısında `CRC VM: Stopped` görünmelidir.

2. **Cloud Shell'de GCP VM'ini durdurun:**

```bash
source ~/crc-env.sh
gcloud compute instances stop "$VM_NAME" --zone="$ZONE"
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="value(status)"
```

   *(Betikle: `./05-stop-vm.sh --yes`; ENV-01 kılavuzu H.2.)*

   **Doğrulama:** Son satır `TERMINATED`. Sınıfta her ENV-01 öğrencisinden sözlü teyit alın (ekran görüntüsü GCP proje kimliği içerebilir).

3. **Mac / yerel bilgisayar:** SOCKS tüneli penceresinde `Ctrl+C`; tarayıcı proxy ayarını **No proxy**'ye geri alın.

### 7.3 Eğitmen tarafı

- [ ] `demo-script.md` → "Demodan sonra temizlik" (`m07-demo` projesi).
- [ ] Demo GCP VM'inde `crc stop` → VM durdurma → `TERMINATED` teyidi.
- [ ] Toplanan `LAB-07-07` raporlarında ve mini proje teslimlerinde webhook sırrı, token, parola, kubeconfig varsa saklamayın; öğrenciye bildirin.
- [ ] Sınıfta gözlenen yeni hataları, süre sapmalarını, build sürelerini ve "doğrulanmalı" sonuçlarını `field-notes.md`'ye işleyin.

---

## 8. Ek: Plan – README – demo – slayt – lab – hedef eşlemesi

Slayt taslağı (`slides/outline.md`) henüz hazırlanmamıştır; slayt sütunu modül planındaki S1–S7 bölümlemesidir.

| Plan konusu | README | Slayt | Demo | Lab | Hedef |
|---|---|---|---|---|---|
| 1 Genel bakış | 1 | S1 | — | — | — |
| 2 Workload'lar ve Deployment | 5.1 | S1 | D1 | LAB-07-01 | H1 |
| 3 Image güvenlik varsayılanı | 5.2 | S1 | D1 | LAB-07-01 (Adım 3, Challenge 1) | H1, H6 |
| 4 Service | 5.3 | S1 | D1 | LAB-07-01 | H1, H7 |
| 5 Route ve istek yolu (+ T-248: Pod → Service → Route, NetworkPolicy okuma) | 5.4 | S2 | D2 | LAB-07-02 (+ ek adım) | H2, H7 |
| 6 TLS sonlandırma türleri | 5.5 | S3 | D3 | LAB-07-03 | H2 |
| 7 Hazır image'dan dağıtım | 5.6 | S1 | D1 | LAB-07-01 (Adım 6) | H1 |
| 8 Build'ler | 5.7 | S4 | D4 | LAB-07-04 | H3, H6 |
| 9 ImageStream | 5.8 | S4 | D4 | LAB-07-04 | H3 |
| 10 Rollout, rollback, ölçekleme | 5.9 | S5 | D5 | LAB-07-05 | H4, H6 |
| 11 Dağıtım stratejileri | 5.10 | S6 | D6 | LAB-07-06, LAB-07-07 | H5 |
| 12 Mimari | 6 | S7 | — | — | H7 |
| 13 Desteklenen/desteklenmeyen | 7 | S7 | — | — | — |
| 14 İşletim ve güvenlik | 9 | S7 | — | — | — |
| 15 Sorun giderme | 11 | S7 | — | LAB-07-05, LAB-07-07 | H6 |
| 16 Otomasyon | 10 | S7 | — | — | — |
| 17 Gerçek hayat senaryosu | 12 | S7 | — | LAB-07-07 | H4, H5, H6 |
| Mini proje | 13 | S7 | — | — | H2–H6 |
