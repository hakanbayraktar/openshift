# LAB-07-07 — Challenge: Kanarya Yayını ve Geri Dönüş

Bu challenge labında `notes-api`'nin ikinci sürümünü Git'ten ayrı bir uygulama olarak build eder, trafiğin önce %10'unu, sonra %50'sini, sonra tamamını yeni sürüme verirsiniz (kanarya yayını). Ardından hatalı bir üçüncü sürümü %10 ile dener, hata oranını ölçer ve kullanıcıların çoğu etkilenmeden geri çekersiniz. Sonunda kararlarınızı kısa bir yayın raporuna yazarsınız. Adımlar bilerek daha az ayrıntılı verilmiştir: önceki labların komutlarını kendiniz birleştireceksiniz.

| | |
|---|---|
| **Modül** | M07 — Uygulama Dağıtımı |
| **Seviye** | Seviye 1 |
| **Süre** | ~30 dk (v2 build süresi hariç; build 3–8 dk ekleyebilir) |
| **Tür** | challenge (değerlendirilir; rubrik eğitmende) |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM) |
| **Gerekli yetki** | developer (kendi projeniz) |
| **Öğrenci başına ortam** | Kendi Sandbox projesi veya kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Bir uygulamanın yeni sürümünü ayrı bir `Deployment` + `Service` olarak Git'ten **build edip dağıtabileceksiniz**.
- `oc set route-backends` ile trafiği kademeli olarak (%10 → %50 → %100) yeni sürüme **aktarabileceksiniz**.
- Hatalı bir sürümün hata oranını ölçerek **tespit edebilecek** ve trafiği geri çekerek **geri dönüş yapabileceksiniz**.
- Sağlık kontrollerinin (`/healthz`, `/readyz`) neden her hatayı yakalamadığını **açıklayabileceksiniz**.
- Yayın kararlarınızı ölçümlere dayanarak bir rapora **yazabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** challenge
- **Hazırlık:** 5 dk · **Uygulama:** ~20 dk (+ build) · **Rapor:** 5 dk · **Temizlik:** 5 dk

## Ön Koşullar

- [ ] Ders notunun 5.10.3, 11 ve 12. bölümlerini okudunuz.
- [ ] LAB-07-04, LAB-07-05 ve LAB-07-06 tamamlandı. `notes-api` Deployment'ı, `notes-api` edge Route'u ve `notes-api` ImageStream'i var; LAB-07-06'nın nesneleri silindi.
- [ ] Ön kontrol:

```bash
oc whoami
oc project -q
oc get deployment,route notes-api
oc set route-backends notes-api
oc get all -l 'app in (notes-api-v2,notes-api-v3)'
```

**Açıklama:** `oc set route-backends notes-api` şu an tek bir hedef (`notes-api`, `100 (100%)`) göstermelidir. Son komut `No resources found` döndürmelidir.

**Hızlı kurulum (önceki labları yapmadıysanız):** LAB-07-05'in "Hızlı kurulum" bloğunu uygulayın.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | İkinci bir build `compute-build` kotasını kullanır. Bu lab en çok 5 uygulama Pod'u çalıştırır (`notes-api` 2, v2 2, v3 1). Route internetten herkese açıktır. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Adımlar GCP VM'de prova edilecek. |

## Senaryo

`notes-api` `v1` canlıda ve müşteriler kullanıyor. `v2` hazır; şirket kuralı: "Yeni sürüm önce trafiğin %10'unu alır; hata yoksa %50'ye, sonra %100'e çıkar. Her aşamada ölçüm yapılır ve kayda geçer." `v2` tamamen yayına alındıktan sonra bir ekip `v3`'ü kanarya olarak gönderiyor; `v3`'te not uç noktaları hata veriyor ama sağlık kontrolleri geçiyor. Göreviniz: `v2`'yi güvenle yayına almak, `v3`'ü kullanıcıların çoğu etkilenmeden yakalayıp geri çekmek ve süreci raporlamak.

```mermaid
flowchart LR
    U["Kullanıcılar"] --> R["Route notes-api"]
    R -->|"90 → 50 → 0"| S1["Service notes-api<br/>v1"]
    R -->|"10 → 50 → 100"| S2["Service notes-api-v2<br/>v2 (Git'ten build)"]
    R -.->|"10 → 0"| S3["Service notes-api-v3<br/>v3, FAULT_MODE=errors"]
```

Oluşturulacaklar: `notes-api-v2` (`BuildConfig`, `ImageStream`, `Deployment`, `Service`) ve `notes-api-v3` (`Deployment`, `Service`). Değiştirilecekler: `notes-api` Deployment'ının ortam değişkenleri ve kopya sayısı, `notes-api` Route'unun hedefleri.

**Rapor:** Lab boyunca ölçümlerinizi aşağıdaki "Yayın raporu" şablonuna yazın. Raporunuz değerlendirmenin parçasıdır.

---

## Adımlar

Her görevde **hedef** ve **beklenen sonuç** verilir. Gerekirse ipuçlarına ve ilgili labın adımına bakın.

### Görev 0 — Ortam değişkenleri ve yardımcı komutlar

```bash
CURL_OPTS=()
NOTES_HOST=$(oc get route notes-api -o jsonpath='{.spec.host}')
count_versions() { for i in $(seq 1 "${1:-50}"); do curl "${CURL_OPTS[@]}" -s "https://$NOTES_HOST/api/version" | grep -o '"version": *"[^"]*"'; done | sort | uniq -c; }
count_codes() { for i in $(seq 1 "${1:-50}"); do curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "https://$NOTES_HOST/api/notes"; done | sort | uniq -c; }
```

ENV-01'de ilk satırı `CURL_OPTS=(-k --connect-to ::127.0.0.1:)` olarak yazın.

**Açıklama:** Bu komutlar iki küçük kabuk fonksiyonu tanımlar. `count_versions N`, Route'a N istek (varsayılan 50) gönderip `/api/version` yanıtlarındaki sürümleri sayar (LAB-07-06 Adım 6). `count_codes N`, `/api/notes` adresine N istek gönderip HTTP durum kodlarını sayar. `${1:-50}` "ilk argüman verilmediyse 50" demektir. Fonksiyonlar yalnızca bu terminalde yaşar.

### Görev 1 — Başlangıç durumunu `v1`'e sabitleyin

**Hedef:** `notes-api` 2 kopya, readiness probe'lu ve `v1` göstersin.

```bash
oc set env deployment/notes-api APP_VERSION- FAULT_MODE-
oc scale deployment/notes-api --replicas=2
oc rollout status deployment/notes-api --timeout=180s
count_versions 10
```

**Açıklama:** `APP_VERSION-` (sonda eksi işareti) değişkeni **siler**; uygulama koddaki varsayılan sürümü (`v1`) gösterir (`applications/notes-app/README.md` bölüm 9, İpucu). `FAULT_MODE-` önceki denemelerden kalmış olabilecek hata ayarını siler. LAB-07-05'i yapmadıysanız readiness probe'u da ekleyin (LAB-07-05 Adım 1).

**Beklenen sonuç:** `10 "version": "v1"`. Raporun "Başlangıç" satırını doldurun.

### Görev 2 — `v2`'yi ayrı bir uygulama olarak build edin

**Hedef:** `notes-api-v2` adında, Git'ten S2I ile build edilmiş, `/api/version`'da `v2` gösteren, 2 kopyalı ve readiness probe'lu bir uygulama. Route'a henüz bağlı değil.

İki yoldan **birini** seçin ve raporda hangisini seçtiğinizi yazın.

**Yol A — Kendi fork'unuzda kod değişikliği (gerçek hayata en yakın):** `applications/notes-app/README.md` bölüm 9'daki 1–3. adımlarla fork'unuzda `DEFAULT_APP_VERSION`'u `v2` yapıp gönderin. Sonra:

```bash
oc new-app python:3.12-ubi9~https://github.com/<GITHUB_KULLANICINIZ>/openshift.git --context-dir=applications/notes-app/api --name=notes-api-v2
```

**Yol B — Aynı kod, ortam değişkeniyle sürüm:**

```bash
oc new-app python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api-v2 -e APP_VERSION=v2
```

**Açıklama:** İki yolda da `--name=notes-api-v2`, `notes-app` README'sinin önerdiği addır ve ayrı bir `BuildConfig`, `ImageStream`, `Deployment` ve `Service` oluşturur. Yol B'deki `-e AD=DEĞER`, oluşan Deployment'a bir ortam değişkeni ekler. Builder etiketi yoksa LAB-07-04 Adım 2'deki yedek builder'ı kullanın.

Build'i izleyin, sonra probe ve kopya sayısını ayarlayın (komutları LAB-07-04 Adım 3 ve LAB-07-05 Adım 1'den uyarlayın).

**Beklenen sonuç:**

```bash
oc get builds -l buildconfig=notes-api-v2
oc get deployment notes-api-v2
oc exec deployment/notes-api-v2 -- curl -s http://localhost:8080/api/version
```

Build `Complete`; Deployment `2/2`; son komut `"version": "v2"` içeren bir JSON yazar. `count_versions 10` hâlâ yalnızca `v1` gösterir (Route'a dokunmadınız).

> **Not:** `oc exec deployment/AD -- …` komutu Deployment'ın Pod'larından birinde çalışır. Python builder image'ında `curl` bulunması beklenir (doğrulanmalı); yoksa `python3 -c "import urllib.request;print(urllib.request.urlopen('http://localhost:8080/api/version').read().decode())"` kullanın. `-l buildconfig=notes-api-v2` etiketinin build'lerde bulunması da doğrulanmalı; boş gelirse `oc get builds` yeterlidir.

### Görev 3 — Kanarya: %10

**Hedef:** Trafiğin yaklaşık %10'u `v2`'ye gitsin.

**İpucu:** Ders notu 5.10.3 ve LAB-07-06 Adım 6. İlk yazdığınız Service birincil hedef olur; Route'un adı `notes-api`.

**Beklenen sonuç:**

```bash
oc set route-backends notes-api
count_versions 50
count_codes 50
```

Tabloda `notes-api 90 (90%)` ve `notes-api-v2 10 (10%)`; sayımda `v2` az sayıda (50 istekte birkaç tane); `count_codes`'ta yalnızca `200`. Raporun "%10" satırını doldurun ve "devam / geri dön" kararınızı yazın.

### Görev 4 — %50 ve %100

**Hedef:** Hata yoksa önce %50, sonra %100. Son durumda `v1`'in ağırlığı 0 olsun ama `notes-api` Deployment'ı **silinmesin** (hızlı geri dönüş için hazırda dursun).

**İpucu:** Ağırlık `0` geçerlidir ve "bu Service'e istek gönderme" demektir.

**Beklenen sonuç:** Her aşamada `oc set route-backends notes-api` tablosu ve `count_versions 50` sayımı. %100'de sayımda yalnızca `v2`. Raporun "%50" ve "%100" satırlarını doldurun.

**Düşünün:** Bu noktada `v1`'e geri dönmek isteseydiniz tek komut ne olurdu? Raporun "Geri dönüş komutu" satırına yazın.

### Görev 5 — Hatalı `v3`'ü kanarya olarak deneyin

**Hedef:** `v2` ile aynı image'dan `notes-api-v3` adında, 1 kopyalı, readiness probe'lu bir Deployment ve Service açın; ortam değişkenleri `APP_VERSION=v3` ve `FAULT_MODE=errors`. Sonra trafiği `notes-api-v2` %90, `notes-api-v3` %10 olacak şekilde ayarlayın.

```bash
V2_IMG=$(oc get istag notes-api-v2:latest -o jsonpath='{.image.dockerImageReference}')
echo "$V2_IMG"
```

**Açıklama:** `FAULT_MODE=errors`, `/api/notes*` uç noktalarının `500` döndürmesini sağlar; `/healthz`, `/readyz` ve `/api/version` sağlıklı kalır (`applications/notes-app/README.md` bölüm 10). Deployment'ı bu image ile nasıl açacağınızı LAB-07-06 Adım 1'den uyarlayın.

**İpucu:** `oc set route-backends` listeyi **yeniden yazar**: komutta adını vermediğiniz Service'ler Route'tan çıkarılır. `v1`'i hazırda tutmak istiyorsanız onu da ağırlık `0` ile yazabilirsiniz (bir Route en çok 4 Service'e işaret edebilir).

**Beklenen sonuç:**

```bash
oc get pods -l app=notes-api-v3
oc set route-backends notes-api
count_versions 50
count_codes 100
```

`notes-api-v3` Pod'u `1/1 Running` (sağlık kontrolü geçiyor!); sayımda az sayıda `v3`; `count_codes` çıktısında `200`'lerin yanında birkaç `500`.

**Örnek çıktı (`count_codes 100`):**

```text
     91 200
      9 500
```

Hata oranını hesaplayıp raporun "v3 %10" satırına yazın.

### Görev 6 — `v3`'ü geri çekin ve son durumu sabitleyin

**Hedef:** Trafiğin %100'ü yeniden `v2`'ye gitsin; `v3` Route'tan çıksın ve silinsin. Kullanıcıların `500` görmediğini ölçerek kanıtlayın.

**Beklenen sonuç:**

```bash
oc set route-backends notes-api
count_codes 100
oc get all -l app=notes-api-v3
```

Tabloda `v3` yok; `count_codes` yalnızca `200`; son komut `No resources found`.

Raporun "Geri çekme" satırını ve sonuç bölümünü doldurun.

---

### Yayın raporu (şablon)

Bu tabloyu ve soruları kendi notlarınıza kopyalayıp doldurun. Eğitmenli derste raporu eğitmeninize teslim edin.

| Aşama | Zaman | Route ağırlıkları (`oc set route-backends` çıktısı) | Sürüm sayımı (N istek) | Durum kodu sayımı (N istek) | Karar ve gerekçe |
|---|---|---|---|---|---|
| Başlangıç | | | | | |
| v2 %10 | | | | | |
| v2 %50 | | | | | |
| v2 %100 | | | | | |
| v3 %10 | | | | | |
| Geri çekme | | | | | |

1. Görev 2'de hangi yolu seçtiniz (A: fork, B: ortam değişkeni)? Üretimde hangisi doğrudur, neden?
2. Geri dönüş komutu (Görev 4'teki durumdan `v1`'e tek komutla dönüş):
3. `v3`'ün sağlık kontrolleri geçtiği halde neden hatalı olduğunu nasıl anladınız? Sağlık kontrolleri neyi ölçer, neyi ölçmez?
4. `v3` %10 iken kaç kullanıcı isteği etkilendi (oran)? Aynı hata RollingUpdate ile doğrudan yayımlansaydı ne olurdu?
5. Bu süreci gerçek bir sistemde hangi ölçümlerle (metrik, log) otomatikleştirirdiniz? (Kısa; M27 ve M28'e ön bakış.)

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| Son ağırlıklar | `oc set route-backends notes-api` | `notes-api-v2` `100%` (varsa `notes-api` `0`) |
| Kullanıcı deneyimi | `count_codes 100` | Yalnızca `200` |
| Sürüm | `count_versions 50` | Yalnızca `v2` |
| `v3` kaldırıldı | `oc get all -l app=notes-api-v3` | `No resources found` |
| `v1` hazırda | `oc get deployment notes-api` | Var (ağırlığı 0) |
| Rapor | Yayın raporu | Altı satır ve beş soru dolu |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `count_versions` hep `v1`, ağırlıklar doğru | `notes-api-v2`'nin hazır uç noktası yok | `oc get endpointslices -l kubernetes.io/service-name=notes-api-v2`; Pod'lar ve probe |
| Görev 2 Yol A'da `/api/version` hâlâ `v1` | Fork'a gönderilmemiş değişiklik veya yanlış Git adresi | `oc describe bc notes-api-v2` ile `URL`'yi kontrol edin; fork'ta dosyayı görün |
| Görev 1'den sonra `v2` görünüyor | `APP_VERSION-` uygulanmadı veya rollout bitmedi | `oc set env deployment/notes-api --list`; `oc rollout status` |
| `oc set route-backends` sonrası `v1` Route'tan kayboldu | Liste yeniden yazıldı; `notes-api` komutta yoktu | Gerekiyorsa `notes-api=0` ile yeniden ekleyin |
| `count_codes` hep `200`, Görev 5'te `500` yok | `FAULT_MODE=errors` ayarlanmadı veya `v3`'ün ağırlığı 0 | `oc set env deployment/notes-api-v3 --list`; `oc set route-backends notes-api` |
| `v3` Pod'u `CrashLoopBackOff` | `FAULT_MODE=crash` yazıldı | `oc set env deployment/notes-api-v3 FAULT_MODE=errors` |
| `… spec.alternateBackends: Required value: cannot specify more than 3 alternate backends` | 4'ten fazla Service verildi | Route en çok 1 birincil + 3 ek hedef alır |
| Build `Pending` (ENV-00) | Build kotası | `oc describe build`; eski build Pod'larını silin (`oc delete pod -l openshift.io/build.name`) |

## Temizlik

> **Uyarı (yıkıcı işlem):** Önce doğru projede olduğunuzu kontrol edin. Mini projeye devam edecekseniz bu bölümü mini projeden sonra uygulayın.

```bash
oc whoami
oc project -q
oc delete all -l app=notes-api-v3
oc delete deployment,service,buildconfig,imagestream -l app=notes-api-v2
oc delete deployment,service,buildconfig,imagestream -l app=notes-api
oc delete route notes-api --ignore-not-found
oc get all,buildconfig,imagestream,route -l 'app in (notes-api,notes-api-v2,notes-api-v3)'
unset -f count_versions count_codes
```

**Açıklama:** Önce `v3`'ü, sonra `v2`'nin ve `v1`'in `oc new-app` ile oluşan nesnelerini (`applications/notes-app/README.md` bölüm 11), en son Route'u silersiniz. Son `oc get` `No resources found` döndürmelidir. Son satır terminal fonksiyonlarını kaldırır.

**ENV-01'de** bütün M07 lablarını bitirdiyseniz projeleri silebilirsiniz:

```bash
oc whoami --show-server
oc delete project lab07-notes lab07-web --ignore-not-found
```

ENV-00'da projenizi silmeyin; `oc get all` ile boş olduğunu kontrol edin.

## Challenge

1. **Yüzdelerle ayar.** `--adjust` bayrağıyla `v2`'nin payını `%10`'dan `%25`'e tek komutla çıkarın (`oc set route-backends notes-api --adjust notes-api-v2=+15%` gibi). Sonuç tabloda beklediğiniz gibi mi? Neden?
2. **Tarayıcı ve çerez.** `v2` %50 iken Route'u tarayıcıda açıp sayfayı 10 kez yenileyin. Neden hep aynı sürümü görüyor olabilirsiniz? Kanarya yayınında bu iyi bir şey mi?
3. **Kanarya ve veri.** `notes-api` bellek içi depo kullanıyor. Kanarya sırasında bir kullanıcı not ekleyip listeyi tekrar istediğinde ne görebilir? Gerçek bir veritabanıyla (M08) bu sorun nasıl ortadan kalkar, hangi yeni sorun doğar?

(Çözüm ve model yanıtlar: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Görev 0–1 ~5 dk, Görev 2 ~5 dk + build (bekleme sırasında raporun başlangıç satırını yazdırın), Görev 3–4 ~7 dk, Görev 5 ~6 dk, Görev 6 ~3 dk, rapor ~5 dk, temizlik ~3 dk.
- **Değerlendirme:** `instructor/rubric.md` (LAB-07-07 bölümü). Model çözüm ve beklenen rapor: `instructor/challenge-solutions.md`.
- **Build süresini yönetmek:** Sınıfta build'ler uzun sürerse Görev 2'yi bir önceki dersin sonunda başlatın veya Yol B'yi zorunlu kılın. Sandbox şablonunda eşzamanlı build **sayısı** sınırı yoktur, ama build Pod'ları `compute-build` kotasını (istek toplamı 3 CPU / 14Gi, `ns_dev.yaml`) paylaşır; bir öğrencinin iki build'i aynı anda bu kotaya sığmazsa ikincisi bekler. Sınıfta build'ler kuyrukta kalırsa öğrencilerden Görev 2'yi tek tek başlatmalarını isteyin.
- **En çok takılınan yer:** `oc set route-backends`'in listeyi yeniden yazması (Görev 5'te `v1`'in kaybolması) ve `count_*` fonksiyonlarını ikinci bir terminalde tanımlamamak.
- **Vurgulanacak noktalar:** (1) Kanarya, hatalı sürümün etkisini trafiğin küçük bir payıyla sınırlar. (2) Sağlık kontrolleri "süreç ayakta mı, hazır mı" sorusunu yanıtlar; "kullanıcı doğru sonuç alıyor mu" sorusunu yanıtlamaz; bunu metrikler yanıtlar. (3) Geri dönüş tek komut olmalı ve önceden yazılmalı. (4) Kararlar ölçümle verilir ve kayda geçer.
- **Sınıfa sorular:** "Görev 5'te `v3`'ü %10 yerine %1 ile deneseydiniz hatayı 100 istekle görebilir miydiniz?" "Bu süreci kim otomatikleştirebilir?" Yanıtlar: `instructor/notes.md` bölüm 4.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: ENV-00 ve ENV-01, OpenShift Local 2.64.0 / OpenShift 4.22.14) |
| Ürün sürümleri | `route.openshift.io/v1` (`alternateBackends`), `apps/v1`, `build.openshift.io/v1`; `notes-api` |
| Kanıt | — (`evidence/LAB-07-07/` henüz yok) |
| Statik kontrol | `oc set route-backends`'in bayraksız kullanımda listeyi yeniden yazması, `--adjust` davranışı ve tablo biçimi `openshift/oc` `release-4.22` kaynağından; en çok 3 ek hedef ve ağırlık aralığı Route API belgesinden; `FAULT_MODE=errors` yalnızca `/api/notes*` uç noktalarını etkilediği uygulama kaynağından doğrulandı |
| Açık engeller | Bütün çıktılar örnektir. Doğrulanmalı: Python builder image'ında `curl` bulunması; Sandbox'ta iki build'in `compute-build` kotasına aynı anda sığması. Kaynakla kapandı: build'lerde `buildconfig=<bc>` ve `openshift.io/build-config.name=<bc>` etiketleri (`openshift-apiserver` `release-4.22`, `buildgenerator/generator.go`); 4'ten fazla hedefte API hata metni (`library-go` `release-4.22`, `pkg/route/validation/validation.go`) |

## Kaynaklar

- Kanarya ve A/B: `openshift/openshift-docs`, `enterprise-4.22`, `modules/deployments-canary-deployments.adoc`, `modules/deployments-ab-testing-lb.adoc`, `modules/deployments-ab-testing-lb-cli.adoc` — 2026-12-08
- `oc set route-backends`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/routebackends.go> — 2026-12-08
- Route API (`alternateBackends`, `weight`): `rest_api/network_apis/route-route-openshift-io-v1.adoc` — 2026-12-08
- `oc new-app -e` (`--env`, her container'a ortam değişkeni): <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/newapp/newapp.go> — 2026-12-08
- Uygulama: [`applications/notes-app/README.md`](../../../applications/notes-app/README.md), bölüm 4, 9, 10 ve 11
