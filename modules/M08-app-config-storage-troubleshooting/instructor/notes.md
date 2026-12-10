# M08 — Eğitmen Notları

Bu dosya, M08'i (Uygulama Yapılandırması, Kalıcı Veri ve Temel Sorun Giderme) sınıfta anlatacak eğitmen için bölüm bölüm zaman planını, demo özetlerini, vurgulanacak noktaları, sınıfa sorulacak soruları, öğrencilerin sık yaptığı hataları ve çözümlerini, Developer Sandbox (ENV-00) ve OpenShift Local (ENV-01) ortam hazırlığını, ders sonrası sıfırlama adımlarını ve plan–README–demo–slayt–lab–hedef eşleme tablosunu içerir. Öğrencilere dağıtılmaz.

> **Not — Doğrulama ve sürüm notu:** Bu modüldeki `oc` komutları, bayraklar ve `apiVersion` değerleri OpenShift 4.22 belgelerinin kaynak deposundan (`openshift/openshift-docs`, `enterprise-4.22`), `openshift/oc` ve `kubernetes/kubectl` kaynak kodundan, `crc-org` depolarından ve Developer Sandbox şablonundan (`codeready-toolchain/host-operator`) **2026-12-08** tarihinde doğrulandı; gerçek bir cluster'da henüz çalıştırılmadı. Bütün lablar `DOCUMENTED` durumundadır. LAB-08-06 manifest'leri (`labs/files/lab-08-06/m08-diag-api.yaml`, `m08-diag-worker.yaml`) ve LAB-08-07 betiği (`scripts/m08/break-and-fix.sh`) yazıldı ve statik olarak denetlendi (betik sahte `oc` ile; `STATICALLY_VALIDATED`); ikisi de gerçek bir kümede henüz çalıştırılmadı. Her sınıftan önce bölüm 6'daki hazırlık listesini uygulayın ve sonuçları `field-notes.md`'ye yazın.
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

Modül planı **teori 3 saat (180 dk) + lab 4 saat (240 dk)** öngörür; bölüm 1'deki satırların toplamı teori için 185 dk'dır (Blok 1: 105, Blok 2: 80) ve deste bu değeri kullanır. Labların süre toplamı 240 dakikadır (`LAB-08-01` 35, `LAB-08-02` 35, `LAB-08-03` 35, `LAB-08-04` 25, `LAB-08-05` 35, `LAB-08-06` 30, `LAB-08-07` 45); `LAB-08-05`'in iki build turu yaklaşık +10 dk bekleme ekler.

> **Not — En kritik zamanlama kararları:** (1) **LAB-08-07 kısaltılmaz**; modülün en değerli labıdır. (2) LAB-08-05'in build beklemeleri boşa geçirilmez: ilk build sırasında 5.7'nin kalanını, ikinci build sırasında Helm/Kustomize tablosunu anlatın. (3) ENV-01 sınıfında izlemenin (LAB-08-04) **ders öncesi** açılmış olması gerekir; ders sırasında açmak 10–20 dk kaybettirir.

**Önerilen sınıf modeli: iki gün (veya iki uzun yarım gün), toplam ~8 saat (molalar dahil).**

### Blok 1 — Yapılandırma, kalıcı veri, sağlık ve kaynaklar (~3 sa 50 dk, molalar dahil)

| Saat | Süre | Bölüm | Demo / Lab | Slayt | Not |
|---|---|---|---|---|---|
| 0:00 | 10 dk | Açılış: "çalışan uygulama ≠ üretime hazır uygulama"; altı eksik; ENV-00/ENV-01 farkı; başlangıç durumu (README 1, 3) | — | S1 | M07 kalıntılarını kontrol ettirin (LAB-08-01 Başlangıç durumu). |
| 0:10 | 24 dk | ConfigMap: oluşturma, env ve volume, ne zaman yansır, immutable; Secret: türler, base64 ≠ şifreleme, bağlama, pull secret (5.1, 5.2) | — | S1 | **Atlanamaz:** 5.1.3 tablosu ve 5.2.2. |
| 0:34 | 6 dk | **Demo D1** — Aynı ConfigMap env ve volume olarak; değişiklikten sonra ikisinin farkı | `D1` | S1 | Sınıfa önce tahmin ettirin. |
| 0:40 | 35 dk | Uygulamada ConfigMap ve Secret | `LAB-08-01` | S1 | Adım 5'teki 2 dk beklemede `subPath` istisnasını anlatın. |
| 1:15 | 10 dk | Mola | — | — | Sandbox öğrencilerinin veritabanı image'ı LAB-08-02'de ilk kez çekilecek. |
| 1:25 | 20 dk | PVC isteme, `Pending` nedenleri, RWO + RollingUpdate → `Recreate`, PVC silmek, StatefulSet paragrafı; **kalıcı depolama yedek değildir** (5.3, 9 Yedekleme) | — | S2 | **Atlanamaz:** yedek uyarısı ve "veritabanını ölçekleme" uyarısı. |
| 1:45 | 5 dk | **Demo D2** — `WaitForFirstConsumer` ile `Pending` → `Bound`; Pod silinince verinin kalması | `D2` | S2 | Event satırını sınıfla okuyun. |
| 1:50 | 35 dk | PVC ile kalıcı veri: veritabanı | `LAB-08-02` | S2 | **Atlanamaz.** Adım 5'teki yama dosyasını birlikte yazın. |
| 2:25 | 10 dk | Mola | — | — | — |
| 2:35 | 22 dk | Probe türleri, `oc set probe`, readiness ↔ 503, liveness ↔ yeniden başlatma; istek/limit, QoS, `LimitRange`, kota hatasını okuma, `OOMKilled`, `oc adm top` (5.4, 5.5) | — | S3 | Ders notu 5.5.2'deki kota mesajını tahtada dört parçaya ayırın. |
| 2:57 | 8 dk | **Demo D3** — Liveness yolunu canlı bozmak; `RESTARTS` sayacı; nedeni sınıfa event'lerden buldurmak | `D3` | S3 | Planın birinci demo fikri. |
| 3:05 | 35 dk | Probe'lar, istekler ve limitler | `LAB-08-03` | S3 | **Atlanamaz.** ENV-01'de 8-B'yi demo olarak yapabilirsiniz. |
| 3:40 | 10 dk | Blok kapanışı; LAB-08-03 son durumu kontrolü (`FAULT_MODE` yok, kota yok); ödev: Helm CLI kurulumu (LAB-08-05 Adım 1) | — | S3 | `helm version` çıktısını ertesi gün isteyin. |

### Blok 2 — Ölçekleme, paketleme ve teşhis (~4 sa 10 dk, molalar dahil)

| Saat | Süre | Bölüm | Demo / Lab | Slayt | Not |
|---|---|---|---|---|---|
| 0:00 | 12 dk | `oc scale`; HPA formülü, üç şart, `oc autoscale`, `TARGETS` okuma, dengeleme penceresi, `--cpu-percent` notu (5.6) | — | S4 | Formülü tahtada 1 → 3 kopya için hesaplayın. |
| 0:12 | 25 dk | Elle ölçekleme ve HPA | `LAB-08-04` | S4 | Ölçek küçülmesini beklemeyin; anlatıp HPA'yı sildirin. |
| 0:37 | 18 dk | Helm: chart, values, release, revizyon, `template/install/upgrade/rollback/uninstall`, `checksum/config`; Kustomize: base/overlay, yama, `configMapGenerator`; karşılaştırma tablosu (5.7, 5.8, 10) | — | S5 | "Helm rollback veriyi geri almaz" cümlesini burada söyleyin. |
| 0:55 | 35 dk (+10) | Helm ve Kustomize'a giriş | `LAB-08-05` | S5 | Build beklemelerinde tabloyu ve `diff` çıktısını konuşun. |
| 1:40 | 10 dk | Mola | — | — | Build'i bitmeyen öğrencilere masa başı destek. |
| 1:50 | 15 dk | Teşhis sırası, "önce oku, sonra değiştir", `--previous`, `oc debug`, `oc adm inspect`/must-gather tanışması (5.9) | — | S6 | **Atlanamaz.** Teşhis sırası kartını ekranda bırakın. |
| 2:05 | 8 dk | **Demo D4** — `oc debug deployment/…` ile çöken container'ın içine "çökmeden" girip eksik dosyayı göstermek | `D4` | S6 | Planın ikinci demo fikri. LAB-08-06'nın Hasta 2'sini kullanmayın. |
| 2:13 | 30 dk | İlk teşhis: event, log ve `oc debug` | `LAB-08-06` | S6 | **Atlanamaz.** İlk 5 dakikada Pod silen olursa sınıfa gösterin. |
| 2:43 | 10 dk | Mola | — | — | LAB-08-07 kotası için LAB-08-05 nesnelerini temizlettirin. |
| 2:53 | 14 dk | `CrashLoopBackOff` ve `ImagePullBackOff`: tanım, nedenler, çıkış kodları, event ifadeleri; runbook'lar; teşhis karar ağacı; gerçek hayat senaryosu (5.10, 5.11, 6, 12) | — | S7 | RB-018/RB-019'u ekranda açıp bölüm 6–7'yi gösterin. |
| 3:07 | 6 dk | **Demo D5** — `oc set image` ile var olmayan etiket; `ImagePullBackOff`; event ifadesi; `oc rollout undo` | `D5` | S7 | Kısa tutun; LAB-08-07'nin T1'ini ele vermeyin (farklı image kullanın). |
| 3:13 | 45 dk | Challenge: `CrashLoopBackOff` ve `ImagePullBackOff` avı | `LAB-08-07` | S7 | **Kısaltılmaz.** 25. dakikada 2 dk ara toplantı. |
| 3:58 | 7 dk | Kapanış: mini proje (13) → CAP-01, quiz yönlendirmesi, `field-notes.md`, gün sonu durdurma | — | S7 | ENV-01 öğrencileriyle `crc stop` ve VM durdurmayı teyit edin. |

Dağılım: teori ve demolar 185 dk (açılış/kapanış dahil), lablar 240 dk (+~10 dk build), molalar 40 dk.

### Kendi kendine çalışma temposu

Dört oturum önerilir. ENV-01 kullanıyorsanız her oturumun başında `crc start`, sonunda `crc stop` ve VM durdurma uygulanır.

| Oturum | İçerik | Tahmini süre |
|---|---|---|
| 1 | README 1–5.2 + LAB-08-01 | ~1 sa 30 dk |
| 2 | README 5.3–5.5 + LAB-08-02 + LAB-08-03 | ~2 sa 15 dk |
| 3 | README 5.6–5.8, 10 + LAB-08-04 + LAB-08-05 (Helm CLI kurulumu dahil) | ~2 sa 15 dk |
| 4 | README 5.9–5.11, 6, 11, 12 + LAB-08-06 + LAB-08-07 | ~2 sa 30 dk |
| (5) | Mini proje | ~2 sa |

ENV-01'de izlemeyi açmak (LAB-08-04 ön koşulu) ayrı bir oturum başında, bir kez yapılır (~20 dk).

### Profil bazlı hız

- **Kubernetes deneyimi olanlar:** 5.1, 5.4 ve 5.5'i hızlı geçerler. Onları LAB-08-01 Challenge 1 (envFrom yaması), LAB-08-03 Challenge 1 (startup probe), LAB-08-05 Challenge 1 (`configMapGenerator`) ve LAB-08-07 Challenge 1'e (kendi arızasını tasarlama) yönlendirin.
- **Geliştirici geçmişi olanlar:** Uygulama loglarını iyi okurlar ama event'leri atlarlar. LAB-08-03 Adım 6–7'de "logda hata yok, neden?" sorusunu onlara sorun.
- **Yönetici geçmişi olanlar:** Kota, StorageClass ve izleme hakkında derin sorular sorarlar. Kapsamı M15 (depolama), M24 (izleme), M32 (ölçekleme) ile sınırlayın.

### Zaman daralırsa

- **Atlanamaz:** LAB-08-02, LAB-08-03 (Adım 4, 6, 7, 8-A), LAB-08-06, LAB-08-07; README 5.1.3, 5.2.2, 5.3.4 ve yedek uyarısı, 5.9 teşhis sırası.
- **Kısaltılabilir veya demo olarak gösterilebilir:** LAB-08-01 Adım 7 (Secret volume); LAB-08-03 Adım 5 (`FAULT_MODE=readiness`), Adım 8-B (ENV-01 kotası), Adım 9; LAB-08-04 Bölüm B (eğitmen ekranında HPA); LAB-08-05 Adım 6–7 birleştirilir (`helm get values` atlanır); startup probe ayrıntısı.
- **Ödeve kaydırılabilir:** Bütün lab challenge'ları; LAB-08-05 Adım 12 (karar notu); mini proje.

### Uzun bekleme noktaları (anlatım yerleştirilebilir)

| Bekleme | Yaklaşık | Bu sırada anlatın |
|---|---|---|
| LAB-08-01 hızlı kurulum: S2I build | 2–5 dk (ölçülmedi) | 5.1.1 oluşturma yolları |
| LAB-08-01 Adım 5: volume güncellemesi | ~1–2 dk | 5.1.3 tablosu, `subPath` istisnası |
| LAB-08-02 Adım 4: PostgreSQL image'ının ilk çekilmesi | 1–3 dk (ölçülmedi) | 5.3.3 RWO + RollingUpdate |
| LAB-08-03 Adım 6: liveness döngüsü | 2–3 dk | Back-off süresinin artışı (5.10) |
| LAB-08-04 Adım 7: HPA tepkisi | 1–3 dk | HPA formülü; `ScalingLimited` |
| LAB-08-05 Adım 5 ve 10: iki build turu | ~5 dk + ~5 dk (ölçülmedi) | Helm/Kustomize tablosu; `diff` çıktısı |
| LAB-08-06 Adım 1: çökme için bekleme | 1 dk | Teşhis sırası kartı |
| LAB-08-07 Adım 1: arızaların oluşması | 2 dk | Kurallar ve rapor tablosu |

Süreler tahminidir; `field-notes.md` ölçümleriyle güncellenecektir.

---

## 2. Demo senaryoları özeti

Ayrıntılı komutlar ve konuşma metni: `demo-script.md`.

| Demo | Süre | Slayt | Ne gösterir | Öğrenciye mesaj |
|---|---|---|---|---|
| D1 | 6 dk | S1 | Aynı ConfigMap'in bir Deployment'ta ortam değişkeni, ötekinde volume olarak kullanılması; `oc set data` sonrası volume'ün güncellenmesi, ortam değişkeninin güncellenmemesi | "Ortam değişkeni Pod başlarken okunur; değişiklik için yeniden başlatma gerekir." |
| D2 | 5 dk | S2 | PVC `Pending` (`WaitForFirstConsumer`), Pod oluşunca `Bound`; dosya yaz, Pod sil, dosya duruyor | "Pod geçicidir, PVC kalıcıdır; ama PVC yedek değildir." |
| D3 | 8 dk | S3 | Çalışan bir uygulamanın liveness yolunu canlı bozmak; `RESTARTS` sayacı; logda hata olmaması; nedeni event'lerden buldurmak; düzeltmek | "Logda hata yoksa, container'ı öldüren başkasıdır: Events'e bakın." |
| D4 | 8 dk | S6 | Bir betik yolu yanlış olan çöken iş yükü; `oc rsh`'nin başarısızlığı; `oc debug deployment/…` ile içeri girip eksik dosyayı göstermek | "`oc debug` uygulamayı değil, ortamı başlatır." |
| D5 | 6 dk | S7 | `oc set image` ile var olmayan bir etiket; `ErrImagePull` → `ImagePullBackOff`; `oc logs`'un boş olması; event ifadesi; `oc rollout undo` | "Image hatasında kanıt event'tedir; Pod silmek bir şey çözmez." |

---

## 3. Vurgulanacak noktalar

1. **Ortam değişkeni çalışan süreçte değişmez, volume değişir** (5.1.3). Kubelet değişkenleri her container başlatılışında yeniden ürettiği için container (liveness, `OOMKilled`, çökme nedeniyle) aynı Pod içinde yeniden başlarsa yeni değeri alır; bu, kopyalar arasında tutarsızlık kaynağıdır. Tutarlı sonuç için `oc rollout restart`. Volume'de de uygulama dosyayı yeniden okumuyorsa restart gerekir. `oc set env --from` bir `envFrom` değildir; değerleri kopyalamaz, **o anki anahtar listesi** için tek tek `configMapKeyRef` başvurusu yazar; sonradan eklenen anahtar gelmez.
2. **Base64 şifreleme değildir** (5.2.2). Parola ekrana basılmaz, Git'e konmaz, `oc get secret -o yaml` paylaşılmaz.
3. **Kalıcı depolama yedek değildir** (5.3.4, 9). PVC Pod'un ölümüne karşı korur; PVC'nin silinmesine, bozulan veriye, depolama arızasına karşı korumaz. Helm rollback veriyi geri almaz (LAB-08-05 Adım 7).
4. **RWO + RollingUpdate = kilitlenme riski → `Recreate`**; veritabanı Deployment'ı asla birden çok kopyaya ölçeklenmez.
5. **Readiness trafiği keser, liveness yeniden başlatır**; liveness bağımlılıklara bakmaz (LAB-08-03 Adım 4).
6. **`OOMKilled`'ın kanıtı logda değil `describe`'dadır**; çıkış kodu 137.
7. **Kota hatası Pod'da değil ReplicaSet'tedir**: "yeni Pod hiç gelmiyor" → `oc describe rs`.
8. **HPA'nın üç şartı**: CPU isteği, metrik API'si, readiness. Hedef yüzde **isteğin** yüzdesidir.
9. **Helm paketler ve sürümler, Kustomize yamalar**; Secret hiçbir araca dahil değildir.
10. **Teşhis sırası ve "önce oku, sonra değiştir"** (5.9). Kök neden bir cümleyle yazılmadan değişiklik yok; her seferinde tek değişiklik.
11. **`CrashLoopBackOff` ve `ImagePullBackOff` belirtidir, neden değil.** İlk ayrım: container hiç başladı mı?
12. **Güvenliği gevşetmek çözüm değildir**: root isteyen image için çözüm `anyuid` değil, doğru image'dır.

---

## 4. Sınıfa sorulacak sorular

| Ne zaman | Soru | Beklenen cevap |
|---|---|---|
| 5.1.3 / D1 öncesi | "ConfigMap'i değiştirdim. Uygulama yeni değeri ne zaman görür?" | Env: Pod yeniden oluşunca veya container yeniden başlayınca (aynı Pod'da bile; `rollout restart` hepsinde tutarlı sonuç verir); volume: kubelet senkronunda (dakika mertebesi), uygulama dosyayı yeniden okursa; `subPath`: hiç |
| 5.2 | "Parolayı ConfigMap'e koysak ne olurdu?" | `view` rolü okur, Console'da açık görünür, Git'e girer; Secret da şifreli değil ama ayrı yetkilendirilir |
| 5.3.3 | "Veritabanı Deployment'ını RollingUpdate ile güncellersek ne olur?" | Yeni Pod RWO volume'ü bağlayamaz (başka node'da `Multi-Attach`), eski Pod kapanmaz → kilitlenme |
| 5.3.4 | "PVC'niz var. Yedeğiniz var mı?" | Hayır; PVC silinirse veya veri bozulursa gider; yedek `pg_dump`/OADP (M35) |
| 5.4 / LAB-08-03 | "Uygulama çalışıyor ama trafik almıyor — liveness mi readiness mi?" | Readiness |
| LAB-08-03 Adım 4 | "Liveness'ı da `/readyz`'e bağlasaydık veritabanı kapanınca ne olurdu?" | Bütün API Pod'ları yeniden başlatılırdı; sorun büyürdü |
| 5.5 | "Yeni Pod hiç gelmiyor, `oc get pods`'ta iz yok. Nereye bakarsınız?" | `oc describe rs` (ve `oc get events`); kota |
| 5.6 | "CPU isteği 50m yerine 500m olsaydı aynı yükte HPA ne yapardı?" | Yüzde onda birine düşer, muhtemelen ölçeklemezdi |
| 5.7 / LAB-08-05 | "Helm rollback'ten sonra not neden duruyor?" | Rollback Kubernetes nesnelerini geri alır, PVC'deki veriyi değil |
| 5.8 | "Test ortamında ConfigMap değişti ama bir kopya hâlâ eski değeri söylüyor. Neden?" | Eski Pod env'i başlarken okudu; Pod şablonu değişmediği için rollout yok |
| 5.9 | "`oc logs` boş geldi. Bu, uygulamanın bir şey yazmadığı anlamına mı gelir?" | Hayır; `--previous` |
| 5.10 | "Çıkış kodu 3 ile 137'yi nasıl ayırırsınız?" | 3: uygulama kendisi çıktı (notes-api'de gunicorn); 137: SIGKILL (OOM veya liveness) |
| 5.11 | "`ImagePullBackOff`'ta Pod'u silmek neden işe yaramaz?" | Yeni Pod aynı image adını dener; kanıtı (event) götürür |

---

## 5. Sık yapılan öğrenci hataları ve çözümleri

| Hata | Nerede | Belirti | Nasıl ele alınır |
|---|---|---|---|
| ConfigMap'i değiştirip Pod'un kendiliğinden güncellenmesini beklemek | LAB-08-01 Adım 4, LAB-08-05 Adım 11 | Uygulama eski değeri gösteriyor | 5.1.3 tablosuna dönün; `oc set env --list` ile değerin nereden geldiğini gösterin; `oc rollout restart` |
| Secret değerini elle base64'leyip satır sonu eklemek | LAB-08-01 Challenge, kendi denemeleri | Uygulama "yanlış parola" diyor | `echo -n` farkını gösterin; `--from-literal` veya `stringData` kullandırın; değeri ekrana basmadan `oc extract … --to=- \| od -c \| tail` ile satır sonunu gösterin |
| PVC'li Deployment'ı 2 kopyaya çıkarmak | LAB-08-02 sonrası | İkinci Pod `ContainerCreating` veya iki veritabanı aynı dizinde | Hemen 1'e indirin; 5.3.3 ve Uyarı kutusu; `notes-db` için asla |
| Readiness ve liveness'ı aynı ağır uç noktaya bağlamak | LAB-08-03, mini proje | Bağımlılık kapanınca yeniden başlatma fırtınası | LAB-08-03 Adım 4 sorusunu tekrar sorun |
| Limiti çok düşük verip `OOMKilled`'ı "uygulama hatası" sanmak | LAB-08-03 Adım 7 | Logda iz yok, `RESTARTS` artıyor | `oc describe pod` → `Last State` → `Reason`; 137 = 128 + 9 |
| HPA'yı istek tanımlamadan kurmak | LAB-08-04 | `TARGETS <unknown>`, `missing request for cpu` | `oc describe hpa` → `Conditions`; `oc set resources` |
| `oc logs` boş gelince "log yok" demek | LAB-08-06 Adım 4 | Boş çıktı | `--previous` |
| `oc logs --previous` hata verince "log yok" demek | LAB-08-07 T3 | `unable to retrieve container logs for cri-o://…` (Pod o an `Error` durumunda; provada görüldü) | Birkaç saniye sonra tekrar veya `--previous`'suz `oc logs` |
| Hızlı kurulumda `oc set image-lookup notes-api`'yi atlamak | LAB-08-06 | Fazladan bir `m08-diag-api` Pod'u `ImagePullBackOff` (`docker.io/library/notes-api … denied`; provada görüldü) | `oc set image-lookup notes-api`, silip Adım 1'i tekrar; ya da teşhise `CrashLoopBackOff` Pod'uyla devam (düzeltmeden sonra kendiliğinden kapanır) |
| `ImagePullBackOff`'ta Pod'u silip yeniden denemek | LAB-08-07 T1/T2 | Aynı hata, kanıt kayboldu | Kural 3; event'teki ifadeyi okutun (RB-019 bölüm 7) |
| Kota dolunca ReplicaSet event'ine bakmamak | LAB-08-03 Adım 8, LAB-08-07 | "Hiçbir şey olmuyor" | `oc describe rs`; `oc get events --sort-by=.lastTimestamp` |
| Bölüm A'da bir nesneyi silmeyi unutup `helm install`'ın hata vermesi | LAB-08-05 Adım 3–5 | `exists and cannot be imported into the current release` | Hata mesajındaki tür ve adı birlikte okuyun; o nesneyi silin |
| `oc debug` kabuğunda `oc` komutu çalıştırmaya çalışmak | LAB-08-06 Adım 8 | `oc: command not found` | "Şu an container'ın içindesiniz"; `exit` |
| T4'te `anyuid` aramak, T2'de uydurma kimlikle pull secret denemek | LAB-08-07 | — | Kurallar 4 ve 5; ticket'taki ekip notunu okutun |
| ENV-01'de bağlam değiştirmek (`oc config use-context crc-admin` / `crc-developer`) | LAB-08-03 8-B | `crc-admin`'de kalırsa sonraki lablarda `kubeadmin` ile nesne oluşturma; `crc-developer`'a dönerse proje bağlamı kaybolur (o bağlamda ad alanı boş), komutlar `NotFound`/`Forbidden` verir | Lab artık bağlam değiştirmez: yönetici komutları `oc --context=crc-admin … -n lab08-notes`. Biri yine de değiştirdiyse `oc project lab08-notes`. Adım sonunda herkese `oc whoami` ve `oc project -q` yaptırın; LAB-08-07 betiği hem `kubeadmin`'i hem `default` projeyi reddeder |
| Parolayı ekrana veya rapora yazmak | Her yerde | — | Hemen silin; parolayı Secret'ta yenileyin (LAB-08-02 Challenge 3) |

---

## 6. Ders öncesi ortam hazırlığı (ENV-00 ve ENV-01)

### 6.1 Bir hafta önce

- [ ] **Altyapı teslimleri:** `labs/files/lab-08-06/` manifest'leri ve `scripts/m08/break-and-fix.sh` yazıldı ve statik olarak denetlendi; ilk sınıftan önce ikisini de en az bir kez gerçek kümede (Sandbox ve ENV-01) çalıştırın. Betiği önce seçeneksiz (salt okunur önizleme), sonra `--apply`, `--status`, `--delete --yes` ile deneyin. T4 image'ı (`mirror.gcr.io/library/httpd:2.4`) ağınızda engelliyse `--apply --legacy-image docker.io/library/httpd:2.4` kullanın; ENV-01'de Route adresleri `127.0.0.1` dışında bir IP'ye gidiyorsa `--status --resolve-ip IP`. Not: `--delete --yes` onay sormadan siler, ama yalnızca etkin projedeki `course-lab=lab-08-07` etiketli nesneleri; projeye dokunmaz.
- [ ] **Sandbox provası:** LAB-08-02 (StorageClass, bağlama modu, PVC kotası), LAB-08-03 (`LimitRange`, `compute-deploy` kotası; Adım 8-A'nın gerçekten `exceeded quota` verdiği), LAB-08-04 (`oc auth can-i create horizontalpodautoscalers.autoscaling`, `oc adm top pods`), LAB-08-05 (Helm release kurma), LAB-08-06 (`oc debug deployment/…`) adımlarını Sandbox'ta deneyin; sonuçları `field-notes.md`'nin "Doğrulanmalı" listesine işleyin ve gerekirse lab metinlerini güncelleyin.
- [ ] **PostgreSQL image'ı:** `registry.redhat.io/rhel9/postgresql-16:9.9`'ın Sandbox'ta ve ENV-01'de kümenin pull secret'ıyla çekildiğini ve rastgele UID ile hostpath volume'de açıldığını görün (LAB-08-02).
- [ ] **ENV-01 izleme:** Her ENV-01 öğrencisinin VM'inde `crc config set enable-cluster-monitoring true` + `crc stop` + `crc start` yapılmış ve `oc adm top pods` çalışıyor olmalı (LAB-08-04 ön koşulu). Bunu M08'den önceki derste ödev olarak verin; **geri alınamaz** olduğunu söyleyin. Belleğin en az 14336 MiB olduğunu (`crc config get memory`) kontrol ettirin (14336 MiB önerisi ve "açıldıktan sonra kapatılamaz" bilgisi `crc-org/docs`, `administrative-tasks.adoc`'tan doğrulandı).
- [ ] **Helm CLI:** Öğrencilere LAB-08-05 Adım 1'i ödev olarak verin; aynadaki `3.22.1-95` klasörünün hâlâ yerinde olduğunu kontrol edin (`https://mirror.openshift.com/pub/cgw/helm/`).
- [ ] **LAB-08-07 provası:** Betiği Sandbox'ta ve ENV-01'de `--apply` → `--status` → (çözümleri uygulayın) → `--status` → `--delete` döngüsüyle bir kez çalıştırın. Özellikle Docker Hub aynasındaki image'ın (T4) ve `quay.io` hata ifadesinin (T2) gerçek metnini `field-notes.md`'ye yazın. **ENV-01 provası yapıldı (2026-12-10, OpenShift Local 5.0.0):** döngü sorunsuz geçti, metinler `challenge-solutions.md` → "Prova" bölümünde; Sandbox döngüsü hâlâ yapılmalı.

### 6.2 Bir gün önce

- [ ] Demo ortamınızda (ENV-01 önerilir, izleme açık) `m08-demo` projesini açın, `demo-script.md` → "Demodan önce" adımlarını uygulayın (D1–D5 için iş yükleri, image'ların önbelleğe alınması).
- [ ] `agnhost:2.68.0`, `ubi10/httpd-24:10.3`, `ubi9/python-312:9.9` ve PostgreSQL image'larını demo cluster'ında bir kez çektirin.
- [ ] Sandbox hesabınızda M07 kalıntılarını silin (kota); öğrencilere de aynı hatırlatmayı gönderin (LAB-08-01 Başlangıç durumu).

### 6.3 Ders günü, başlamadan önce (15–20 dk önce)

```bash
oc whoami
oc whoami --show-server
oc project -q
oc get istag python:3.12-ubi9 -n openshift
oc adm top pods -n m08-demo
helm version
oc get projects | grep -E 'lab08|m08' || echo "no leftover projects"
```

**Açıklama:** Doğru kullanıcıda ve cluster'da olduğunuzu, builder etiketinin bulunduğunu, metrik API'sinin çalıştığını, Helm'in kurulu olduğunu ve önceki sınıftan proje kalmadığını doğrular (demo projesi hariç). ENV-01 demo VM'inde ayrıca `crc status` → `CRC VM: Running`, `OpenShift: Running`.

- [ ] Terminal yazı boyutu büyük; ekran ikiye bölünebilir (D3, LAB-08-03 Adım 4, LAB-08-04 Adım 6).
- [ ] Ekranda token, kubeconfig, Secret değeri veya kişisel bilgi yok. D1/D2'de `oc get secret -o yaml` **göstermeyin**.
- [ ] `instructor/challenge-solutions.md` ve `rubric.md` yalnızca eğitmen ekranında, paylaşım dışı bir pencerede.

---

## 7. Ders sonrası sıfırlama ve gün sonu durdurma disiplini

Bu modülde paylaşımlı cluster yoktur; her öğrenci kendi Sandbox'ında ve/veya kendi OpenShift Local ortamında çalışır. Ders sonunda dört şey temizlenir: **lab nesneleri**, **PVC'ler** (Sandbox kotasını doldurur), **ENV-01'de kalan PV'ler** ve **ENV-01 maliyeti**.

### 7.1 Öğrenci tarafı — ENV-00 (Developer Sandbox) temizliği

> **Uyarı (yıkıcı işlem):** Aşağıdaki komutlar PVC'leri de siler; notlar geri getirilemez. Sandbox'ta size verilen `<KULLANICI>-dev` projesini **silmeyin**.

```bash
oc whoami
oc project -q
bash ~/openshift/scripts/m08/break-and-fix.sh --delete
oc delete all,configmap -l course-lab=lab-08-06
oc delete hpa notes-api --ignore-not-found
oc delete pod -l app=m08-load --ignore-not-found
helm uninstall notes 2>/dev/null || true
oc delete -k ~/openshift/applications/notes-app/deploy/kustomize/overlays/test --ignore-not-found
oc delete deployment,service,buildconfig,imagestream -l app=notes-api
oc delete deployment,service,pvc -l app.kubernetes.io/name=notes-db
oc delete route notes-api --ignore-not-found
oc delete configmap notes-api notes-api-files --ignore-not-found
oc delete pvc notes-db --ignore-not-found
oc delete secret notes-db --ignore-not-found
oc get all,configmap,secret,pvc,hpa,route
```

**Açıklama:**

- Sıra, modülün son halinden geriye doğrudur: LAB-08-07, LAB-08-06, LAB-08-04, LAB-08-05 (Helm veya Kustomize, hangisi kaldıysa), sonra LAB-08-01…03'ün elle kurulan nesneleri.
- `--ignore-not-found` ve `|| true`: Nesne zaten yoksa hata vermeden geçer; öğrenci hangi labda kaldıysa komutları aynen çalıştırabilir.
- Son `oc get` yalnızca OpenShift'in her projeye koyduğu nesneleri (ör. `kube-root-ca.crt` ConfigMap'i, servis hesabı Secret'ları) göstermelidir. `notes-` veya `m08-` ile başlayan bir şey kalmamalıdır.
- **Helm release Secret'ları:** `oc get secret -l owner=helm` boş olmalıdır.
- **Sır kontrolü:** LAB-08-07 raporlarında ve mini proje teslimlerinde parola, token, `oc get secret -o yaml` çıktısı olmamalı.

### 7.2 Öğrenci tarafı — ENV-01 (OpenShift Local, GCP VM) temizliği ve gün sonu durdurma

> **Uyarı (yıkıcı işlem):** `oc delete project` geri alınamaz. Silmeden önce `oc whoami` (`developer`) ve `oc whoami --show-server` (`https://api.crc.testing:6443`) komutlarını mutlaka çalıştırtın.

VM'de:

```bash
oc whoami
oc whoami --show-server
oc delete project lab08-notes --ignore-not-found
oc get projects
```

LAB-08-03 8-B'yi yapan öğrenciler, kota projeyle birlikte silinir; proje silinmeyecekse `oc --context=crc-admin delete quota lab08-compute -n lab08-notes` (LAB-08-03; bağlam değiştirilmez).

**Kalan PV'ler (`Retain`):** OpenShift Local'ın sınıfı (`crc-csi-hostpath-provisioner`) `reclaimPolicy: Retain` kullandığı için silinen PVC'lerin PV'leri `Released` durumunda kalır. Verinin kendisi node'da `/var/lib/csi-hostpath-data/` altındaki bir dizinde durur ve VM diskinde yer tutar. **PV nesnesini silmek bu dizini silmez:** `Retain` olan bir PV silindiğinde CSI sürücüsüne `DeleteVolume` çağrısı yapılmaz; yalnızca API kaydı gider (kaynaktan doğrulandı: `crc-org/snc` `release-4.22` `kubevirt-hostpath-provisioner-csi/csi-sc.yaml` ve `csi-driver/csi-kubevirt-hostpath-provisioner.yaml`; Kubernetes belgesi, "Retain"). Öğrenci kendi VM'inde, modülü bitirdikten sonra önce kalan PV'leri görür:

```bash
oc --context=crc-admin get pv -o custom-columns=NAME:.metadata.name,STATUS:.status.phase,PROJECT:.spec.claimRef.namespace,CLAIM:.spec.claimRef.name
oc --context=crc-admin get pv -o jsonpath='{range .items[?(@.status.phase=="Released")]}{.metadata.name}{"\t"}{.spec.claimRef.namespace}/{.spec.claimRef.name}{"\n"}{end}'
```

**Açıklama:** `--context=crc-admin` komutu etkin bağlamı değiştirmeden `kubeadmin` kimliğiyle çalıştırır (PV'ler cluster düzeyindedir, `developer` göremez). İlk komut bütün PV'leri durum ve bağlı oldukları PVC ile listeler; ikincisi yalnızca `Released` olanları ve hangi proje/PVC'den kaldıklarını yazar. Çoğu öğrenci için bu kadarı yeterlidir: `Released` PV'ler zarar vermez, yalnızca disk tutar.

**İsteğe bağlı — disk alanı gerçekten gerekiyorsa (yalnızca eğitmen gözetiminde):**

> **Uyarı (yıkıcı işlem, `cluster-admin`):** Aşağıdaki adımlar `kubeadmin` yetkisiyle önce PV nesnesini, sonra node'daki veri dizinini siler. Silinen veri geri getirilemez. Yanlış dizini silmek başka bir projenin (veya OpenShift Local'ın kendi bileşenlerinin, ör. dahili registry) verisini yok eder. Yalnızca `PROJECT` sütunu `lab08-notes` olan ve `STATUS`'u `Released` olan PV'ler için, tek tek uygulayın. 2026-12-10 VM provasında (OpenShift Local 5.0.0) `ls` çıktısındaki dizin adları PV adlarıyla birebir aynıydı (`pvc-<uid>`, grup sahibi projenin UID'si); yine de `ls` çıktısında PV adını görmeden `rm` çalıştırmayın.

```bash
PV=PV_ADI
NODE=$(oc --context=crc-admin get nodes -o jsonpath='{.items[0].metadata.name}')
oc --context=crc-admin get pv "$PV" -o jsonpath='{.status.phase}{"\t"}{.spec.claimRef.namespace}/{.spec.claimRef.name}{"\n"}'
oc --context=crc-admin debug node/"$NODE" -- chroot /host ls -l /var/lib/csi-hostpath-data/
```

**Açıklama:** `PV=PV_ADI` satırına yukarıdaki listeden aldığınız PV adını yazın. Üçüncü komut, silmeden önce PV'nin gerçekten `Released` ve `lab08-notes/...` olduğunu bir kez daha gösterir. `oc debug node/…` node üzerinde geçici bir ayrıcalıklı Pod açar (M10); `chroot /host` node'un kök dosya sistemine geçer; `ls` provisioner'ın veri dizinlerini listeler. Listede `$PV` ile aynı adlı dizini gördüyseniz:

```bash
oc --context=crc-admin delete pv "$PV"
oc --context=crc-admin debug node/"$NODE" -- chroot /host rm -rf "/var/lib/csi-hostpath-data/$PV"
oc --context=crc-admin debug node/"$NODE" -- chroot /host ls -l /var/lib/csi-hostpath-data/
```

**Açıklama:** Önce PV nesnesi, sonra yalnızca o PV'nin dizini silinir; son komut dizinin gittiğini gösterir. Dizin adının PV adıyla eşleşip eşleşmediğini ve kazanılan alanı (`df -h /var` ile önce/sonra) `field-notes.md`'ye yazın. Eşleşmiyorsa **hiçbir şey silmeyin**, yalnızca PV nesnesini bırakın ve durumu not edin.

> **Uyarı — Maliyet (gün sonu durdurma disiplini):** GCP VM'i çalıştığı sürece ücret üretir. İzleme açık bir OpenShift Local daha fazla kaynak kullanır; VM'i boşta bırakmayın. Sıra: **önce `crc stop`, sonra VM durdurma.**

1. **VM'de:**

```bash
crc stop
crc status
```

   **Doğrulama:** `CRC VM: Stopped`.

2. **Cloud Shell'de:**

```bash
source ~/crc-env.sh
gcloud compute instances stop "$VM_NAME" --zone="$ZONE"
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="value(status)"
```

   *(Betikle: `./05-stop-vm.sh --yes`; ENV-01 kılavuzu H.2.)*

   **Doğrulama:** `TERMINATED`. Sınıfta her ENV-01 öğrencisinden sözlü teyit alın.

3. **Mac / yerel bilgisayar:** SOCKS tüneli penceresinde `Ctrl+C`; tarayıcı proxy ayarını **No proxy**'ye geri alın.

### 7.3 Eğitmen tarafı

- [ ] `demo-script.md` → "Demodan sonra temizlik" (`m08-demo` projesi ve kalan PV'ler).
- [ ] Demo GCP VM'inde `crc stop` → VM durdurma → `TERMINATED` teyidi.
- [ ] Toplanan LAB-08-07 raporlarında ve mini proje teslimlerinde parola, token, Secret YAML'ı, kubeconfig varsa saklamayın; öğrenciye bildirin.
- [ ] Sınıfta gözlenen yeni hataları, süre sapmalarını, gerçek event metinlerini ve "doğrulanmalı" sonuçlarını `field-notes.md`'ye işleyin.

---

## 8. Ek: Plan – README – demo – slayt – lab – hedef eşlemesi

Slayt taslağı: [`slides/outline.md`](../slides/outline.md) (68 slayt; destedeki her slaytın konuşmacı notu vardır). Slayt sütunu bu destenin S1–S7 bölümlemesidir.

| Plan konusu | README | Slayt | Demo | Lab | Hedef |
|---|---|---|---|---|---|
| 1 Genel bakış | 1, 3 | S1 | — | — | — |
| 2 ConfigMap kullanımı | 5.1 | S1 | D1 | LAB-08-01 | H1 |
| 3 Secret kullanımı (+ pull secret) | 5.2 | S1 | — | LAB-08-01, LAB-08-02 | H1, H6 |
| 4 PVC ile kalıcı veri (+ T-248: yedek değildir kutusu) | 5.3, 9 | S2 | D2 | LAB-08-02 | H2 |
| 5 Probe'lar | 5.4 | S3 | D3 | LAB-08-03 | H3 |
| 6 İstek ve limitler, kota | 5.5 | S3 | — | LAB-08-03 | H3 |
| 7 Elle ölçekleme ve HPA | 5.6 | S4 | — | LAB-08-04 | H4 |
| 8 Helm'e giriş | 5.7 | S5 | — | LAB-08-05 | H5 |
| 9 Kustomize'a giriş | 5.8 | S5 | — | LAB-08-05 | H5 |
| 10 İlk teşhis yöntemi (+ T-248: teşhis sırası hedefi H7) | 5.9 | S6 | D4 | LAB-08-06 | H6, H7 |
| 11 `CrashLoopBackOff` | 5.10 | S7 | D3 | LAB-08-03, LAB-08-06, LAB-08-07; RB-018 | H6 |
| 12 `ImagePullBackOff` | 5.11 | S7 | D5 | LAB-08-07; RB-019 | H6 |
| 13 Mimari | 6 | S7 | — | — | H6, H7 |
| 14 Desteklenen/desteklenmeyen | 7 | S7 | — | — | — |
| 15 İşletim, güvenlik, yedekleme | 9 | S7 | — | — | H2 |
| 16 Otomasyon | 10 | S5 | — | LAB-08-05 | H5 |
| 17 Gerçek hayat senaryosu | 12 | S7 | — | LAB-08-07 | H3, H6 |
| 18 Mülakat soruları | 14 | S7 | — | — | — |
| Mini proje | 13 | S7 | — | — | H1–H3, H5–H7 |
