# M08 — Değerlendirme Ölçütleri: LAB-08-07 Arıza Raporu ve Mini Proje

Bu belge, M08 modülündeki iki yazılı teslimi değerlendirmeniz için hazırlanmıştır:

- **A.** `LAB-08-07` arıza raporu: beş bozuk iş yükünün belirti → kanıt → kök neden → düzeltme → doğrulama tablosu, T2 kalıcı çözüm paragrafı ve önleme paragrafı. Model çözüm, senaryo tanımları ve örnek rapor: `instructor/challenge-solutions.md`, LAB-08-07 bölümü.
- **B.** M08 mini projesi "notes-app'i üç bileşenle, iki ortam için hazırlayın" (görev tanımı README bölüm 13). Ölçütler modül planındaki dört başlık ve zorunlu sır hijyeni geçididir: **çalışırlık, yapılandırmanın dışsallığı, kalıcılık kanıtı, teşhis notu**.

> **Not:** Aşağıdaki geçme eşikleri modül düzeyinde önerilen değerlendirme eşikleridir; sınıfınızın genel değerlendirme politikasına göre uyarlayabilirsiniz. Bu modülün asıl çıktısı **yöntemdir**: doğru sonuca kanıtsız ulaşan rapor, kanıtla ama kısmen ulaşan rapordan daha düşük puan alır.

## İçindekiler

- A. LAB-08-07 — Arıza Raporu
  - A.1 Geçit ölçütleri (sır hijyeni dahil)
  - A.2 Ölçüt tablosu
  - A.3 Geçme eşiği önerisi
  - A.4 Canlı kontrol (eğitmen, isteğe bağlı)
  - A.5 Geri bildirim örnekleri
- B. Mini Proje — Üç Bileşen, İki Ortam (README bölüm 13)
  - B.1 Geçit ölçütleri (sır hijyeni dahil)
  - B.2 Ölçüt tablosu (dört başlık)
  - B.3 Geçme eşiği önerisi
  - B.4 Hızlı kontrol listesi
  - B.5 Geri bildirim örnekleri

---

## A. LAB-08-07 — Arıza Raporu

### A.1 Geçit ölçütleri

Herhangi bir geçit ölçütü sağlanmazsa raporu puanlamadan önce düzeltme isteyin.

| Ölçüt | Karşılanmazsa |
|---|---|
| **Sır hijyeni:** Raporda erişim token'ı (`sha256~`), parola, kubeconfig içeriği, `oc get secret -o yaml` çıktısı, `.dockerconfigjson` içeriği veya e-posta adresi bulunmaz. T2 paragrafında kimlik bilgileri yer tutucuyla (`<KULLANICI>`, `<TOKEN>`) yazılır. Sandbox kullanıcı adı yerine `<KULLANICI>`. | Rapor **geçmez**. Öğrenciye özel olarak bildirin; token sızdıysa `oc logout`, gerçek bir registry kimliği sızdıysa o token'ın iptal edilmesini isteyin. |
| **Güvenlik gevşetilmedi:** Hiçbir Pod `restricted-v2` (kullanıcı ad alanı kullanan kümelerde `restricted-v3`) dışında bir SCC ile çalışmıyor; raporda `anyuid`, `privileged` veya root çözümü yok. | T4 satırı **Yetersiz**; ayrıca geri bildirimle düzeltin (bu modülde zaten yetki yoktur). |
| **Kanıt zorunluluğu:** Her satırın "Kanıt" sütununda bir komut ve o komutun **ilgili tek satırı** var. | "Pod'u inceledim, düzelttim" gibi satırlar kabul edilmez; geri gönderin. |

Hızlı sır hijyeni taraması (teslim edilen dosyada):

```bash
grep -n -i -E 'sha256[~]|password|parola|dockerconfigjson|"auth"|client-key-data|certificate-authority-data|BEGIN (RSA |EC )?PRIVATE KEY|@' lab-08-07-rapor.md || echo "no gate violation pattern found"
```

**Açıklama:** Desen token önekini, parola sözcüklerini, registry kimlik dosyası alanlarını, kubeconfig anahtar alanlarını, özel anahtar başlıklarını ve e-posta adreslerini yakalar. Eşleşme çıkarsa satırı gözle inceleyin: "`--docker-password` kullanmadım" gibi bir cümle veya `sha256:` ile başlayan bir **digest** ihlal değildir (desen `sha256~` token önekini arar).

### A.2 Ölçüt tablosu

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Teşhis yöntemi (H7)** | Değişiklikler kanıttan önce yapılmış (ör. Pod silinmiş, Deployment yeniden oluşturulmuş); kanıt sütunu boş veya genel | Her satırda teşhis sırasına uygun komut ve ilgili tek satır; ilk ayrım (hiç başlamadı / başlayıp çıkıyor) doğru yapılmış | Katmanlı arızada (T4) ikinci nedenin de kanıtla bulunduğu (EndpointSlice, `targetPort`) yazılmış; RB-018/RB-019'un ilgili bölümüne atıf var |
| 2 | **`ImagePullBackOff` senaryoları (T1, T2)** | Event ifadesi okunmamış; "image bozuk" gibi genel neden | T1'de etiketin yokluğu, T2'de kimlik eksikliği ayrı ayrı ve event ifadesiyle (`manifest unknown` ↔ `unauthorized`) gösterilmiş | `skopeo list-tags`/`inspect` ile dışarıdan doğrulama yapılmış; quay.io'nun var olmayan depoda da `unauthorized` döndürebileceği fark edilmiş |
| 3 | **`CrashLoopBackOff` senaryoları (T3, T4, T5)** | `oc logs` (önceki olmadan) boş diye neden yazılamamış; T5'te probe silinmiş | T3 anahtar adı, T4 rastgele UID/80 portu, T5 liveness yolu doğru; çıkış kodları ve event'ler doğru yorumlanmış | T5'te sağlık sayfasının gerçek adı içeri bakarak (`oc rsh`/`oc debug` → `ls`) doğrulanmış; T3'te `oc rollout restart` gerekçesi (env ne zaman okunur) yazılmış |
| 4 | **En küçük düzeltme** | Deployment silinip yeniden oluşturulmuş, betik yeniden çalıştırılmış veya birden çok ilgisiz değişiklik yapılmış | Her senaryoda tek alan/tek değer (T4'te gerekçeli iki değişiklik); `--status` ile doğrulanmış | Her düzeltmenin geri alma yolu (`oc rollout undo` vb.) de not edilmiş |
| 5 | **T2 kalıcı çözüm ve önleme paragrafları** | Paragraflar yok veya gerçek kimlik bilgisi içeriyor (geçit) | T2: kimlik dosyası → `dockerconfigjson` Secret → `oc secrets link … --for=pull` → `oc set image` sırası; önleme: iki somut öneri | Robot hesabı/salt okunur token, servis hesabı seçimi ve önlemelerin hangi araçla (Kustomize, yayın hattı, image politikası) yapılacağı yazılmış |

### A.3 Geçme eşiği önerisi

- A.1 geçit ölçütlerinin **tamamı** sağlanmış olmalı **ve**
- Ölçüt 1 ve 4 en az **Yeterli** olmalı **ve**
- Beş ölçütten en fazla biri **Yetersiz** olabilir **ve**
- Kabul ölçütlerinden (lab, K1–K6) en az K1, K3 ve K4 sağlanmış olmalı (beş iş yükü hazır, yeniden başlatma durmuş, SCC `restricted-v2` veya `restricted-v3`).

### A.4 Canlı kontrol (eğitmen, isteğe bağlı)

Öğrencinin ortamında (ENV-00'da öğrenci ekranını paylaşarak) son durumu doğrulayın:

```bash
bash ~/openshift/scripts/m08/break-and-fix.sh --status
oc get deployment -l course-lab=lab-08-07
oc get pods -l course-lab=lab-08-07 -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.metadata.annotations.openshift\.io/scc}{"\n"}{end}'
oc rollout history deployment/m08-reports
```

**Beklenen:** Beş satır `1/1` ve `200`; Deployment yaşları betiğin çalıştırıldığı zamanla uyumlu; bütün Pod'lar `restricted-v2` (veya `restricted-v3`); `m08-reports` geçmişinde iki revizyon (kurulum + probe düzeltmesi). ENV-01'de betik `*.apps-crc.testing` host'ları için `--resolve`'u kendisi ekler (IP varsayılan `127.0.0.1`; farklıysa `--resolve-ip IP`).

### A.5 Geri bildirim örnekleri

- **Kanıtsız düzeltme:** "T3'ü doğru düzeltmişsiniz ama kanıt sütununda yalnızca 'loglara baktım' yazıyor. `oc logs --previous` çıktısındaki `ERROR: ORDERS_API_URL is not set` satırını ve ConfigMap'teki `ORDER_API_URL` anahtarını yan yana koyun; kök nedeni kanıtlayan şey bu iki satırdır."
- **Pod silme:** "T1'de önce Pod'u silmişsiniz, yeni Pod da aynı hatayı vermiş. Sonuca ulaştınız, ama event'i okumadan yapılan silme kanıtı götürür. Bir sonraki arızada `oc describe pod` Events bölümüyle başlayın (RB-019, bölüm 6.2)."
- **T4 katmanlı arıza:** "Image'ı doğru değiştirdiniz ama Route `503` vermeye devam etti ve burada durmuşsunuz. `oc get endpointslice -l kubernetes.io/service-name=m08-legacy` çıktısında port 80 görünüyor; yeni image 8080'i dinliyor. Bu ikinci nedeni de rapora ekleyin."
- **Güçlü yan:** "T5'te `oc debug` ile `/var/www/html` içeriğini listeleyip sağlık sayfasının `health` olduğunu ticket'tan bağımsız olarak doğrulamanız, kanıta dayalı teşhisin güzel bir örneği."

---

## B. Mini Proje — Üç Bileşen, İki Ortam (README bölüm 13)

Öğrenci `notes-app`'in üç bileşenini Kustomize ile kurar, `dev` ve `test` overlay'lerini kendi gereksinimine göre düzenler (farklı kopya sayısı, farklı ConfigMap değerleri, aynı Secret adı), her bileşende probe ve istek/limit tanımlar, ConfigMap değişikliğinin rollout'u kendiliğinden tetiklemesini sağlar, kalıcılığı kanıtlar, bir arızayı bilerek üretip teşhis eder ve bir Markdown dosyası ile overlay dizinini teslim eder. Bu proje CAP-01'in ön çalışmasıdır.

### B.1 Geçit ölçütleri

| Ölçüt | Karşılanmazsa |
|---|---|
| **Sır hijyeni (zorunlu geçit):** Teslimde (Markdown ve overlay dizini) parola, token, kubeconfig içeriği, `oc get secret -o yaml` çıktısı, Secret YAML'ı veya `.env` dosyası yok. Overlay dizininde **Secret manifest'i bulunmaz**; Secret elle oluşturulur. | **Geçmez.** Öğrenciye özel bildirin; Secret bir Git deposuna gönderildiyse parolanın değiştirilmesini ve depo geçmişinin temizlenmesini isteyin. |
| **İki overlay gerçekten farklı:** `oc kustomize` farkı en az kopya sayısı, `APP_ENV` ve `MAX_NOTE_LENGTH`'te. | Ölçüt 2 "Yetersiz"; tamamlanmasını isteyin. |
| **Arıza gerçekten üretilmiş ve düzeltilmiş;** teşhis notu var. | Ölçüt 4 "Yetersiz"; yeniden teslim. |

Hızlı tarama (teslim dizininde):

```bash
grep -rn -i -E 'sha256[~]|password:|database-password|kind: Secret|client-key-data|BEGIN (RSA |EC )?PRIVATE KEY|@' TESLIM_DIZINI || echo "no gate violation pattern found"
```

**Açıklama:** A.1'deki desene ek olarak overlay dizininde bir `Secret` manifest'i ve parola alanı arar. Eşleşme çıkarsa gözle inceleyin: `secretKeyRef` içinde `key: database-password` yazan bir Deployment satırı ihlal **değildir** (anahtarın adıdır, değeri değil).

### B.2 Ölçüt tablosu (dört başlık)

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Çalışırlık** | Bileşenlerden biri hazır değil, Route yanıt vermiyor veya komutlar tekrarlanamaz | Üç bileşen hazır; ön yüz Route'undan `/api/version` yanıtı (`"store": "postgresql"`); komutlar sırasıyla ve amacıyla yazılmış; her bileşende probe ve istek/limit var ve değerlerin seçim gerekçesi birer cümle | Probe seçimlerinin gerekçesi (liveness'ın veritabanına bakmaması, veritabanı için uygun probe) ve kaynak değerlerinin ölçüme (`oc adm top`) dayandığı gösterilmiş |
| 2 | **Yapılandırmanın dışsallığı (H1, H5)** | Değerler image'a veya Deployment'a gömülü; overlay farkı yok; ConfigMap değişince rollout tetiklenmiyor | `dev`/`test` farkı `diff` çıktısıyla; aynı Secret adı; ConfigMap değişikliğinin rollout'u kendiliğinden başlattığı (`configMapGenerator` veya eşdeğeri) önce/sonra ReplicaSet veya Pod adlarıyla kanıtlanmış | Helm ile Kustomize arasında neden Kustomize seçildiği gerekçelendirilmiş; eski ConfigMap'lerin birikmesi ve temizliği düşünülmüş |
| 3 | **Kalıcılık kanıtı (H2)** | Kanıt yok veya bellek içi depoyla yapılmış | Not ekleme → `notes-db` Pod'unu silme → yeni Pod `Running` → notun durduğu; komutlar ve çıktılarla | "Kalıcı depolama yedek değildir" ayrımı yapılmış; bir yedek/geri yükleme yaklaşımı (ör. `pg_dump`) önerilmiş; `Recreate` stratejisinin gerekçesi yazılmış |
| 4 | **Teşhis notu (H6, H7)** | Yalnızca "düzelttim"; belirti/kanıt/kök neden yok | Belirti → komutlar (teşhis sırasıyla) → kanıt satırı → kök neden (bir cümle) → tek değişiklik → doğrulama | Arızanın neden fark edilmesinin zor olduğu ve nasıl önleneceği (açılışta doğrulama, overlay incelemesi) yazılmış; ilgili runbook'a atıf |

### B.3 Geçme eşiği önerisi

- B.1 geçit ölçütlerinin **tamamı** sağlanmış olmalı **ve**
- Ölçüt 1, 3 ve 4 en az **Yeterli** olmalı **ve**
- Dört ölçütten en fazla biri **Yetersiz** olabilir.

### B.4 Hızlı kontrol listesi

| Kontrol | Öğrencinin notunda aranacak kanıt | Gerekirse canlı komut |
|---|---|---|
| Üç bileşen hazır | `oc get deployment` → üçü de hazır | `oc get deployment -l app.kubernetes.io/part-of=notes-app` |
| Veritabanı bağlı | `/api/version` → `"store": "postgresql"` | `curl -s https://<ROUTE>/api/version` |
| Overlay farkı | `diff <(oc kustomize …/dev) <(oc kustomize …/test)` | Aynı komut, öğrencinin dizininde |
| Probe ve kaynaklar | Her Deployment için tablo veya `oc describe` satırları | `oc get deployment -o custom-columns=NAME:.metadata.name,REQ:.spec.template.spec.containers[0].resources.requests,LIVE:.spec.template.spec.containers[0].livenessProbe.httpGet.path,READY:.spec.template.spec.containers[0].readinessProbe.httpGet.path` |
| ConfigMap → rollout | Önce/sonra ConfigMap adı ve ReplicaSet adı | `oc get rs -l app.kubernetes.io/name=notes-api` |
| Kalıcılık | Pod silme öncesi/sonrası not listesi | — |
| Teşhis notu | Altı alanın tamamı | — |
| Sır yok | `grep` taraması temiz; overlay'de `kind: Secret` yok | — |

**Not:** Secret'ın varlığını kontrol etmek gerekiyorsa `oc get secret notes-db -o jsonpath='{.data}' | grep -o '"[^"]*":' ` gibi yalnızca **anahtar adlarını** gösteren komutlar kullanın; değerleri göstermeyin.

### B.5 Geri bildirim örnekleri

- **Rollout kanıtı eksik:** "`configMapGenerator` doğru yazılmış ve `oc kustomize` çıktısında sonekli adı göstermişsiniz, ama değeri değiştirdikten sonra Pod'ların yenilendiğini gösteren bir çıktı yok. `oc get rs` çıktısını değişiklikten önce ve sonra ekleyin."
- **Secret overlay'de:** "Overlay dizininizde `notes-db-secret.yaml` var ve içinde parola duruyor. Projeyi bu haliyle değerlendiremiyorum. Dosyayı silin, parolayı Secret'ta yenileyin (`oc create secret … --dry-run=client -o yaml | oc apply -f -`), deponuza gönderdiyseniz geçmişi temizleyin ve yeniden teslim edin."
- **Liveness veritabanına bakıyor:** "API'nin liveness probe'unu `/readyz`'e bağlamışsınız. Veritabanı kapanırsa ne olacağını LAB-08-03 Adım 4'te gördünüz; liveness'ı `/healthz`'e alın ve gerekçeyi bir cümleyle yazın."
- **Güçlü yan:** "Teşhis notunuzda `LOG_LEVEL` hatasını önce `--previous` ile, sonra `oc debug` içinde `python3 -c 'import wsgi'` ile doğrulamanız ve önleme olarak overlay'de değer listesini yorumla belgelemeniz çok iyi. CAP-01'de aynı disiplini sürdürün."
