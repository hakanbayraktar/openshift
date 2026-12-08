# LAB-07-06 — Dağıtım Stratejileri: Rolling, Recreate, Mavi-Yeşil

Bu labda `notes-api` image'ından iki ayrı Deployment açarsınız: `v1` olarak çalışan `notes-blue` ve `v2` olarak çalışan `notes-green`. Sürekli istek gönderirken önce RollingUpdate ile Recreate stratejisini aynı uygulamada karşılaştırır, kesintiyi ölçersiniz. Sonra trafiği Route seviyesinde maviden yeşile tek hamlede çevirir (mavi-yeşil) ve ağırlıklarla iki sürüm arasında bölersiniz.

| | |
|---|---|
| **Modül** | M07 — Uygulama Dağıtımı |
| **Seviye** | Seviye 1 |
| **Süre** | ~30 dk |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM) |
| **Gerekli yetki** | developer (kendi projeniz) |
| **Öğrenci başına ortam** | Kendi Sandbox projesi veya kendi OpenShift Local'ı; **iki terminal** |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- RollingUpdate ile Recreate stratejisinin farkını kesinti süresini ölçerek **gösterebilecek** ve Recreate'in ne zaman gerektiğini **açıklayabileceksiniz**.
- Bir Deployment'ın stratejisini `oc patch` ile **değiştirebileceksiniz**.
- Route'un hedef Service'ini değiştirerek mavi-yeşil geçiş ve geri dönüş **yapabileceksiniz**.
- `oc set route-backends` ile trafiği iki Service arasında ağırlıklarla **bölebilecek** ve dağılımı sayarak **doğrulayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 7 dk · **Uygulama:** ~18 dk · **Temizlik:** 5 dk · challenge (isteğe bağlı) 10 dk

## Ön Koşullar

- [ ] Ders notunun 5.10 bölümünü okudunuz.
- [ ] LAB-07-04 tamamlandı: `notes-api:latest` ImageStreamTag'i var. (LAB-07-05'in sonunda `notes-api` tek kopyaya indirildi.)
- [ ] İki terminal açabiliyorsunuz.
- [ ] Ön kontrol:

```bash
oc whoami
oc project -q
oc get istag notes-api:latest
oc get all -l 'app in (notes-blue,notes-green)'
```

**Açıklama:** Son komut `No resources found` döndürmelidir (önceki denemeden kalıntı yok).

**Hızlı kurulum (LAB-07-04'ü yapmadıysanız):** LAB-07-04'ün Adım 2 ve 3'ünü uygulayın (yalnızca build gerekir; Route ve etiket gerekmez).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | Bu lab 4 ek Pod açar; kotanız için `notes-api`'yi 1 kopyaya indirin (LAB-07-05 Temizlik). Route internetten herkese açıktır. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Adımlar GCP VM'de prova edilecek. |

## Senaryo

Ekibiniz yayın yöntemini seçecek. Bir grup "her yayında kısa bir kesinti kabul edilebilir, eski ve yeni sürümü aynı anda çalıştırmak istemiyoruz" (Recreate), diğeri "kullanıcı hiç hata görmemeli" (RollingUpdate) diyor. Ürün ekibi ise "yeni sürümü önce hazırlayalım, tek hamlede geçelim, sorun olursa tek hamlede dönelim" (mavi-yeşil) istiyor. Üç yöntemi aynı uygulamada ölçüp karşılaştıracaksınız.

```mermaid
flowchart LR
    U["curl döngüsü"] --> R["Route notes (edge)"]
    R -->|"önce %100"| SB["Service notes-blue"] --> DB["Deployment notes-blue<br/>APP_VERSION=v1 · 2 kopya"]
    R -.->|"sonra"| SG["Service notes-green"] --> DG["Deployment notes-green<br/>APP_VERSION=v2 · 2 kopya"]
```

Oluşturulacaklar: `notes-blue` ve `notes-green` Deployment'ları ve Service'leri, `notes` Route'u. Hepsi `app=notes-blue` veya `app=notes-green` etiketini taşır ve temizlikte silinir. `notes-api`'ye dokunulmaz.

> **Not — Adlar:** `applications/notes-app/README.md` v2 için `notes-api-v2` adını önerir; o ad LAB-07-07'de kullanılır. Bu labda iki sürüm aynı image'dan ortam değişkeniyle ayrıldığı ve stratejiler deneneceği için ders notu 5.10.3'teki `notes-blue` / `notes-green` adlarını kullanırsınız.

---

## Adımlar

### Adım 1 — Image'ı bulun ve mavi sürümü açın

```bash
IMG=$(oc get istag notes-api:latest -o jsonpath='{.image.dockerImageReference}')
echo "$IMG"
oc create deployment notes-blue --image="$IMG" --port=8080 --replicas=2
oc set env deployment/notes-blue APP_VERSION=v1 STARTUP_DELAY_SECONDS=10
oc set probe deployment/notes-blue --readiness --get-url=http://:8080/readyz --period-seconds=2
oc expose deployment notes-blue --port=8080
oc rollout status deployment/notes-blue --timeout=180s
```

**Açıklama:**

- `IMG=$(…)`: `notes-api:latest` etiketinin şu an gösterdiği image'ın tam adresini (dahili registry + digest) alır. Digest ile yazmak, iki Deployment'ın **aynı** image'ı kullandığını garanti eder.
- `oc create deployment … --replicas=2`: İki kopyalı bir Deployment oluşturur (LAB-07-01'deki komut). Bu Deployment'ta image tetikleyicisi **yoktur**; image sabittir.
- `oc set env … APP_VERSION=v1 STARTUP_DELAY_SECONDS=10`: Sürümü `v1` olarak gösterir ve uygulamanın açılıştan sonra 10 saniye boyunca `/readyz`'de `503` döndürmesini sağlar (`applications/notes-app/README.md` bölüm 4 ve 10). Bu, yavaş açılan gerçek bir uygulamayı taklit eder ve stratejiler arasındaki farkı görünür kılar.
- `oc set probe --readiness`: LAB-07-05'teki hazır olma kontrolü. Pod 10 saniyelik ısınma bitmeden Service'e eklenmez.
- `oc expose deployment notes-blue --port=8080`: `notes-blue` adlı Service'i oluşturur.

Aynısını yeşil sürüm için yapın:

```bash
oc create deployment notes-green --image="$IMG" --port=8080 --replicas=2
oc set env deployment/notes-green APP_VERSION=v2 STARTUP_DELAY_SECONDS=10
oc set probe deployment/notes-green --readiness --get-url=http://:8080/readyz --period-seconds=2
oc expose deployment notes-green --port=8080
oc rollout status deployment/notes-green --timeout=180s
oc get deployment,svc -l 'app in (notes-blue,notes-green)'
```

**Örnek çıktı (son komut):**

```text
NAME                          READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/notes-blue    2/2     2            2           90s
deployment.apps/notes-green   2/2     2            2           40s

NAME                  TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)    AGE
service/notes-blue    ClusterIP   10.217.4.120   <none>        8080/TCP   80s
service/notes-green   ClusterIP   10.217.5.33    <none>        8080/TCP   30s
```

**Doğrulama:** İki Deployment `2/2`, iki Service var.

### Adım 2 — Route'u maviye bağlayın ve döngüyü başlatın

```bash
oc create route edge notes --service=notes-blue --insecure-policy=Redirect
oc get route notes
```

**Açıklama:** Kullanıcıların tek adresi `notes` Route'udur; şimdilik bütün trafiği `notes-blue`'ya gönderir.

**İkinci terminalde** döngüyü başlatın (ENV-01'de ilk satır `CURL_OPTS=(-k --connect-to ::127.0.0.1:)`):

```bash
CURL_OPTS=()
NOTES_ROUTE=$(oc get route notes -o jsonpath='{.spec.host}')
while true; do
  out=$(curl "${CURL_OPTS[@]}" -s -m 2 -w ' %{http_code}' "https://$NOTES_ROUTE/api/version")
  echo "$(date +%T) ${out##* } $(echo "$out" | grep -o '"version": *"[^"]*"')"
  sleep 1
done
```

**Açıklama:** LAB-07-05'teki döngünün aynısı; bu kez yalnızca saat, durum kodu ve sürüm yazılır. Windows'ta LAB-07-05 Adım 2'deki PowerShell döngüsünü `notes` Route'unun adresiyle kullanın.

**Örnek çıktı:**

```text
11:02:01 200 "version": "v1"
11:02:02 200 "version": "v1"
```

**Doğrulama:** Her saniye `200` ve `v1`. **Birinci terminale** dönün; birinci terminalde de Route adresini ve `CURL_OPTS`'u tanımlayın:

```bash
CURL_OPTS=()
NOTES_ROUTE=$(oc get route notes -o jsonpath='{.spec.host}')
```

ENV-01'de `CURL_OPTS=(-k --connect-to ::127.0.0.1:)`.

### Adım 3 — RollingUpdate: kesintisiz yeniden başlatma

```bash
oc get deployment notes-blue -o jsonpath='{.spec.strategy}{"\n"}'
oc rollout restart deployment/notes-blue
oc rollout status deployment/notes-blue --timeout=180s
```

**Açıklama:**

- İlk komut stratejiyi gösterir: `{"rollingUpdate":{"maxSurge":"25%","maxUnavailable":"25%"},"type":"RollingUpdate"}` (varsayılan).
- `oc rollout restart`: Pod şablonuna bir zaman damgası ekleyerek bütün Pod'ları kademeli olarak yeniden başlatır (yeni revizyon). Yeni bir sürüm yayımlamakla aynı mekanizmadır.

**İkinci terminali izleyin:** Yeni Pod'lar 10 saniye ısınırken eski Pod'lar trafiği taşımaya devam eder. Yalnızca `200` görmelisiniz.

**Doğrulama:** Yeniden başlatma boyunca hiç `503` veya `000` yok. Geçiş kaç saniye sürdü? Notlarınıza yazın.

### Adım 4 — Recreate: kesintiyi ölçün

```bash
oc patch deployment/notes-blue --type=merge -p '{"spec":{"strategy":{"type":"Recreate","rollingUpdate":null}}}'
oc get deployment notes-blue -o jsonpath='{.spec.strategy}{"\n"}'
oc rollout restart deployment/notes-blue
oc get pods -l app=notes-blue -w
```

**Açıklama:**

- `oc patch --type=merge`: Yalnızca verilen alanları değiştirir. Stratejiyi `Recreate` yaparken `rollingUpdate` alanını da silmek (`null`) gerekir; yoksa API isteği reddeder (ders notu 5.10.2).
- `oc rollout restart`: Bu kez önce **bütün** eski Pod'lar kapatılır, sonra yeni Pod'lar açılır.
- `oc get pods -w`: Pod değişikliklerini canlı izler; eski Pod'ların `Terminating` olduğunu, ancak hepsi gittikten sonra yenilerin `ContainerCreating` → `Running` (`0/1`) → `1/1` olduğunu görürsünüz. Yeni Pod'lar `1/1` olunca Ctrl+C ile çıkın.

**İkinci terminali izleyin:** Bir süre `503` görürsünüz: router'ın gönderecek hazır Pod'u yoktur (LAB-07-02 Adım 5).

**Örnek çıktı (ikinci terminal):**

```text
11:06:10 200 "version": "v1"
11:06:11 503
11:06:12 503
...
11:06:25 503
11:06:26 200 "version": "v1"
```

`503` yanıtında JSON olmadığı için sürüm alanı boştur.

**Doğrulama:** Kesintinin kaç saniye sürdüğünü sayın ve notlarınıza yazın. Kesinti en az ısınma süresi (10 sn) + Pod'un kapanıp yenisinin açılma süresi kadardır.

Stratejiyi geri alın:

```bash
oc patch deployment/notes-blue --type=merge -p '{"spec":{"strategy":{"type":"RollingUpdate"}}}'
oc get deployment notes-blue -o jsonpath='{.spec.strategy}{"\n"}'
```

**Açıklama:** `rollingUpdate` alanını vermediğinizde API varsayılanları (`25%` / `25%`) yeniden doldurur. Strateji değişikliği Pod şablonunu değiştirmediği için yeni bir rollout başlatmaz.

**Doğrulama:** Strateji yeniden `RollingUpdate`.

### Adım 5 — Mavi-yeşil: tek hamlede geçiş ve geri dönüş

Yeşil sürüm (`v2`) zaten çalışıyor ve hazır. Önce Route'tan geçmeden, doğrudan deneyin:

```bash
oc get endpointslices -l kubernetes.io/service-name=notes-green
```

**Açıklama:** Yeşilin iki hazır uç noktası varsa trafik almaya hazırdır. Gerçek hayatta bu noktada yeşil sürüm iç adresinden (`notes-green:8080`) test edilir.

Şimdi Route'u çevirin:

```bash
oc patch route notes --type=merge -p '{"spec":{"to":{"name":"notes-green"}}}'
oc get route notes
```

**Açıklama:** Route'un hedef Service'ini (`spec.to.name`) değiştirir. Router yapılandırmasını birkaç saniye içinde günceller.

**İkinci terminali izleyin:** Satırlar bir anda `v1`'den `v2`'ye döner; arada `503` yoktur.

**Örnek çıktı:**

```text
11:09:40 200 "version": "v1"
11:09:41 200 "version": "v1"
11:09:42 200 "version": "v2"
11:09:43 200 "version": "v2"
```

"Yeşilde bir sorun çıktı" varsayın ve geri dönün:

```bash
oc patch route notes --type=merge -p '{"spec":{"to":{"name":"notes-blue"}}}'
```

**Doğrulama:** Geçişte ve geri dönüşte yalnızca `200`. Geri dönüşün ne kadar sürdüğünü (komuttan ilk `v1` satırına) notlarınıza yazın. Mavi-yeşilin bedeli: bu süre boyunca iki sürümün kaynakları birlikte ayrılmış durumda (4 Pod).

### Adım 6 — Ağırlıklarla trafiği bölün

```bash
oc set route-backends notes notes-blue=50 notes-green=50
oc set route-backends notes
```

**Açıklama:**

- `oc set route-backends ROUTE SERVİS=AĞIRLIK …`: İlk Service birincil hedef (`spec.to`), ikincisi ek hedef (`spec.alternateBackends`) olur. Ağırlıklar görecelidir (ders notu 5.10.3).
- Bayraksız haliyle mevcut ağırlıkları ve yüzdeleri tablo olarak yazar.

**Örnek çıktı:**

```text
route.route.openshift.io/notes backends updated
NAME          KIND     TO            WEIGHT
routes/notes  Service  notes-blue    50 (50%)
routes/notes  Service  notes-green   50 (50%)
```

Birinci terminalde 20 istek gönderip sürümleri sayın:

```bash
for i in $(seq 1 20); do curl "${CURL_OPTS[@]}" -s "https://$NOTES_ROUTE/api/version" | grep -o '"version": *"[^"]*"'; done | sort | uniq -c
```

**Açıklama:** Döngü 20 istek gönderir ve her yanıttan sürüm alanını çıkarır; `sort | uniq -c` aynı satırları sayar. `curl` çerez saklamadığı için router her istekte ağırlıklara göre yeniden seçim yapar. Route'un artık iki etkin hedefi olduğu için router, annotation verilmemişse **ağırlıklı roundrobin** algoritmasını kullanır (ders notu 5.10.3).

**Örnek çıktı:**

```text
     11 "version": "v1"
      9 "version": "v2"
```

Şimdi `%90 / %10` yapın ve 50 istekle sayın:

```bash
oc set route-backends notes notes-blue=90 notes-green=10
for i in $(seq 1 50); do curl "${CURL_OPTS[@]}" -s "https://$NOTES_ROUTE/api/version" | grep -o '"version": *"[^"]*"'; done | sort | uniq -c
```

**Örnek çıktı:**

```text
     46 "version": "v1"
      4 "version": "v2"
```

Sonuç `45 / 5`'e çok yakın çıkar ama birebir olmayabilir: router birden çok kopya veya iş parçacığı (thread) ile çalışabilir ve her biri sırasını ayrı tutar; ayrıca Pod sayısı iki Service'te farklıysa ağırlık Pod'lara bölünür. Yakın olması yeterlidir.

> **İpucu (tarayıcı):** Route adresini tarayıcıda açıp sayfayı yenilerseniz hep aynı sürümü görebilirsiniz: router tarayıcıya bir çerez bırakır ve onu aynı Pod'a götürür (ders notu 5.10.3).

**Doğrulama:** 50/50'de iki sürüm yaklaşık eşit; 90/10'da `v1` belirgin biçimde çoğunlukta.

İkinci terminaldeki döngüyü Ctrl+C ile durdurun.

---

## Doğrulama

| Kontrol | Komut / Kaynak | Beklenen |
|---|---|---|
| RollingUpdate | Adım 3, ikinci terminal | Yeniden başlatma boyunca yalnızca `200` |
| Recreate | Adım 4, ikinci terminal | Ölçülmüş bir `503` aralığı (saniye cinsinden notlarınızda) |
| Strateji geri alındı | `oc get deployment notes-blue -o jsonpath='{.spec.strategy.type}{"\n"}'` | `RollingUpdate` |
| Mavi-yeşil | Adım 5 | Geçiş ve geri dönüşte kesintisiz sürüm değişimi |
| Ağırlıklar | `oc set route-backends notes` | `notes-blue 90 (90%)`, `notes-green 10 (10%)` |
| Dağılım | Adım 6 sayımları | Ağırlıklara yakın dağılım |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `oc patch` → `spec.strategy.rollingUpdate: Forbidden: may not be specified when strategy type is 'Recreate'` | `"rollingUpdate":null` unutuldu | Adım 4'teki patch'i aynen kullanın |
| Recreate'te hiç `503` görmedim | `oc rollout restart` yapılmadı veya döngü durmuş | Döngünün çalıştığını kontrol edin; restart'ı yeniden yapın |
| RollingUpdate'te `503` gördüm | Readiness probe eklenmedi | `oc describe deployment notes-blue \| grep -i readiness` |
| `IMG` boş, `oc create deployment` → `required flag(s) "image" not set` veya geçersiz image | `notes-api:latest` yok veya başka projedesiniz | `oc get istag`; LAB-07-04'ü tamamlayın |
| Pod'lar `ImagePullBackOff` | `IMG` başka bir projenin dahili registry adresini gösteriyor | `echo "$IMG"`; adres bu projenin adını içermeli |
| `oc set route-backends` → `error: … not found` | Route veya Service adı yanlış | `oc get route,svc` |
| Sayımda tek sürüm geliyor | Bir Service'in hazır uç noktası yok veya ağırlığı 0 | `oc set route-backends notes`; `oc get endpointslices` |
| Kota hatası (ENV-00) | 4 ek Pod + `notes-api` | `oc scale deployment/notes-api --replicas=0`; lab sonunda geri açın |

## Temizlik

> **Uyarı (yıkıcı işlem):** Önce doğru projede olduğunuzu kontrol edin.

```bash
oc whoami
oc project -q
oc delete all -l 'app in (notes-blue,notes-green)'
oc get all -l 'app in (notes-blue,notes-green)'
```

**Açıklama:** `notes-blue` ve `notes-green` Deployment'ları, ReplicaSet'leri, Pod'ları, Service'leri ve Route'u siler. `notes` Route'u `notes-blue` Service'inin `app=notes-blue` etiketini taşıdığı için o da silinir. Son komut `No resources found` döndürmelidir. `notes-api` ve ImageStream'i LAB-07-07 için kalır.

`notes-api`'yi kota için 0'a indirdiyseniz LAB-07-07'ye geçmeden geri açın:

```bash
oc scale deployment/notes-api --replicas=1
```

## Challenge

1. **Yük dengeleme algoritması.** 90/10 ağırlıkla şu üç durumda 50'lik sayımı **ikişer kez** yapın ve sonuçları bir tabloya yazın: (a) annotation yokken, (b) `haproxy.router.openshift.io/balance=random` annotation'ı ile, (c) `haproxy.router.openshift.io/balance=source` annotation'ı ile. Hangi durumda sonuç ağırlığa en yakın ve en kararlı çıktı, hangisinde tekrarlar arasında fark büyüdü, hangisinde hep tek sürüm geldi? Neden?
2. **Recreate'in gerçek nedeni.** Recreate'i bu labda kesinti üretmek için kullandınız. Gerçek hayatta hangi iki durumda RollingUpdate yerine Recreate seçmek **zorunda** kalırsınız? Biri M08'deki depolama ile ilgili.
3. **Hızlı Rolling.** `notes-blue` için `maxSurge: 100%` ve `maxUnavailable: 0` ayarlayıp yeniden başlatın. Geçiş süresi ve aynı anda çalışan Pod sayısı nasıl değişti? Bunun mavi-yeşille benzerliği ve farkı nedir?
4. **Ağırlık 0.** `oc set route-backends notes notes-blue=0 notes-green=0` (veya `--zero`) ne yapar? Bunu hangi durumda isteyebilirsiniz?

**İpucu 1:** `oc annotate route/notes haproxy.router.openshift.io/balance=random --overwrite`; annotation'ı kaldırmak için adın sonuna `-` koyun (`oc annotate route/notes haproxy.router.openshift.io/balance-`). Annotation yokken router'ın hangi algoritmayı kullandığını ders notu 5.10.3'teki tablodan bulun. **İpucu 2:** Ders notu 5.10.2. **İpucu 3:** `oc patch … '{"spec":{"strategy":{"rollingUpdate":{"maxSurge":"100%","maxUnavailable":0}}}}'`. **İpucu 4:** İkinci terminali açıp deneyin; sonra ağırlıkları geri verin.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1 ~5 dk, Adım 2 ~3 dk, Adım 3 ~3 dk, Adım 4 ~5 dk, Adım 5 ~4 dk, Adım 6 ~5 dk, temizlik ~2 dk.
- **En çok takılınan yer:** Recreate patch'inde `rollingUpdate: null`'ı unutmak; birinci terminalde `NOTES_ROUTE` ve `CURL_OPTS`'u tanımlamamak.
- **Vurgulanacak noktalar:** (1) Strateji tek Deployment'ın Pod'larını değiştirir; mavi-yeşil ve kanarya iki Deployment ve Route ile yapılır. (2) Recreate kesintisi ısınma süresiyle uzar. (3) Mavi-yeşilde geri dönüş bir `oc patch` kadar hızlıdır ama iki kat kaynak ister. (4) İki etkin hedefte router varsayılan olarak ağırlıklı roundrobin kullanır (belgeler `random` der; router şablonu `roundrobin` yazar, ders notu 5.10.3); yine de birden çok router kopyası yüzünden az istekle birebir oran beklenmez.
- **Sınıfa sorular:** "Recreate kesintisini kısaltmak için ne yapabilirsiniz?" "Mavi-yeşilde veritabanı şeması değişiyorsa ne olur?" Yanıtlar: `instructor/notes.md` bölüm 4.
- **Sınıf ortamı:** Paylaşımlı bir cluster'da sayım farklılıkları normaldir; sonuçları tahtaya yazıp ortalamayı alın.
- Ayrıntılı zaman planı ve demo (D6): `instructor/notes.md`, `instructor/demo-script.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: ENV-00 ve ENV-01, OpenShift Local 2.64.0 / OpenShift 4.22.14) |
| Ürün sürümleri | `apps/v1`, `route.openshift.io/v1`; `notes-api` image'ı (LAB-07-04) |
| Kanıt | — (`evidence/LAB-07-06/` henüz yok) |
| Statik kontrol | `oc set route-backends` sözdizimi, güncelleme satırı (`backends updated`) ve tablo biçimi `openshift/oc` `release-4.22` kaynağından; iki etkin hedefte varsayılan `roundrobin` `openshift/router` `release-4.22` şablonundan; Recreate patch'i için `rollingUpdate` kısıtı ve varsayılan değerler belgeden; `STARTUP_DELAY_SECONDS` davranışı uygulama kaynağından doğrulandı |
| Açık engeller | Bütün çıktılar örnektir. Doğrulanmalı: Recreate kesintisinin süresi; Route değişikliğinin router'a yansıma süresi; `oc create deployment`'ın dahili registry digest'li image ile sorunsuz çekmesi; strateji geri alındığında varsayılanların yeniden doldurulması; Challenge 1'deki `random`/`source` gözlemleri (özellikle Sandbox'ta router önündeki yük dengeleyicinin istemci IP'sini değiştirip değiştirmediği) |

## Kaynaklar

- Rolling ve Recreate: `openshift/openshift-docs`, `enterprise-4.22`, `modules/deployments-rolling-strategy.adoc`, `modules/deployments-recreate-strategy.adoc` — 2026-12-08
- Mavi-yeşil ve ağırlıklar: `modules/deployments-blue-green.adoc`, `modules/deployments-ab-testing-lb.adoc`, `modules/deployments-ab-testing-lb-cli.adoc` — 2026-12-08
- `oc set route-backends`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/routebackends.go> — 2026-12-08
- Route annotation'ları (`balance`): `modules/nw-route-specific-annotations.adoc` — 2026-12-08
- Router yapılandırma şablonu (`balance` varsayılanı, birden çok etkin hedefte `roundrobin`): <https://github.com/openshift/router/blob/release-4.22/images/router/haproxy/conf/haproxy-config.template> — 2026-12-08
- Kubernetes Deployment stratejisi alanları: <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#strategy> — 2026-12-08
- Uygulama: [`applications/notes-app/README.md`](../../../applications/notes-app/README.md), bölüm 4 ve 10
