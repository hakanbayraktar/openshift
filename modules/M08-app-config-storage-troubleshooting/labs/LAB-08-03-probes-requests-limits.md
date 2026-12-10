# LAB-08-03 — Probe'lar, İstekler ve Limitler

Bu labda `notes-api`'ye startup, liveness ve readiness probe'larıyla istek ve limit tanımları eklersiniz; ardından her birini **bilerek ve söylenerek** bozarsınız: veritabanı kapanınca trafiğin kesildiğini (Route `503`), hatalı bir sürümün readiness sayesinde kullanıcıya ulaşmadığını, yanlış bir liveness probe'unun yeniden başlatma döngüsü yarattığını, düşük bellek limitinin `OOMKilled` ürettiğini ve kota aşımının "sessiz" bir hata olduğunu kendi gözünüzle görürsünüz.

| | |
|---|---|
| **Modül** | M08 — Uygulama Yapılandırması, Kalıcı Veri ve Temel Sorun Giderme |
| **Seviye** | Seviye 1 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM; yerel kurulum ikincil) |
| **Gerekli yetki** | developer (kendi projeniz). ENV-01'deki kota adımı (Adım 8-B) `kubeadmin` (cluster-admin) ister ve isteğe bağlıdır |
| **Öğrenci başına ortam** | Kendi Sandbox projesi veya kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- `oc set probe` ile üç probe türünü, `oc set resources` ile istek ve limitleri **yapılandırabileceksiniz**.
- Projedeki `LimitRange`'in atadığı varsayılan değerleri ve kotayı **okuyabileceksiniz**.
- Readiness başarısızlığını (Pod `0/1`, uç nokta `ready=false`, Route `503`), liveness başarısızlığını (yeniden başlatma döngüsü), `OOMKilled`'ı ve kota aşımını belirtilerinden **ayırt edebileceksiniz**.
- Hatalı bir değişikliği `oc rollout undo` ile **geri alabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli (bütün hatalar önceden söylenerek yapılır; gizli hatalar LAB-08-07'dedir)
- **Hazırlık:** 3 dk · **Uygulama:** ~30 dk · **Temizlik:** 2 dk · Challenge (isteğe bağlı): 10 dk

## Ön Koşullar

- [ ] Ders notunun 5.4 ve 5.5 bölümlerini okudunuz.
- [ ] LAB-08-02 tamamlandı ve temizlenmedi: `notes-api` veritabanına bağlı (`/api/version` → `"store": "postgresql"`), `notes-db` `1/1 Running`.
- [ ] Ön kontrol:

```bash
oc whoami
oc project -q
oc get deployment notes-api notes-db
API_HOST=$(oc get route notes-api -o jsonpath='{.spec.host}')
CURL_OPTS=()
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/version"; echo
```

ENV-01'de `CURL_OPTS=()` yerine: `CURL_OPTS=(-k --resolve "$API_HOST:443:127.0.0.1")`.

**Hızlı kurulum (LAB-08-02'yi yapmadıysanız):** LAB-08-02'nin hızlı kurulumunu ve Adım 3–5'ini uygulayın. Bu lab, `notes-api`'nin `/readyz` uç noktasının veritabanını denediği duruma dayanır.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | `LimitRange` ve `compute-deploy` kotası gerçek; Adım 8-A'daki sayılar şablona göre yazıldı (istek toplamı 3 CPU), kendi projenizde `oc describe quota` ile doğrulayın. `oc adm top pods` izni doğrulanmalı. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | `LimitRange` ve kota yok. Adım 8-B'de kotayı `kubeadmin` ekler ve siler. `oc adm top` izleme kapalıyken çalışmaz. Adım 1–9 ve Challenge 3 GCP VM'de, izleme açıkken prova edildi (2026-12-10, OpenShift Local 5.0.0). |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | GCP VM ile aynı. |

## Senaryo

`notes-api` artık veritabanına bağlı ama OpenShift onun sağlığından habersiz: veritabanı kapansa bile trafik göndermeye devam eder, uygulama takılsa yeniden başlatmaz. Ayrıca ne kadar kaynak kullanacağı belli değil. Bu labda üretim ayarlarını yapacak, sonra her ayarın yanlış yapıldığında neye benzediğini bir kez görecek ve geri alacaksınız. Amacınız, LAB-08-06 ve LAB-08-07'de bu belirtileri kimse söylemeden tanımak.

| Adım | Bilerek yapılan hata | Görmeniz gereken belirti |
|---|---|---|
| 4 | Veritabanını durdurmak | API `Running` ama `0/1`, uç nokta `ready=false`, Route `503` |
| 5 | Hazır olmayan bir sürüm (`FAULT_MODE=readiness`) | Rollout takılır, eski Pod trafiği taşımaya devam eder |
| 6 | Yanlış liveness yolu | `RESTARTS` artar, `Liveness probe failed` event'i |
| 7 | Çok düşük bellek limiti | `OOMKilled`, çıkış kodu 137, `CrashLoopBackOff` |
| 8 | Kotayı aşan istek | Yeni Pod hiç oluşmaz; ReplicaSet event'inde `exceeded quota` |

---

## Adımlar

### Adım 1 — Şimdiki durum: probe yok, kaynaklar kimden?

```bash
oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].readinessProbe}{"\n"}'
oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].resources}{"\n"}'
oc get pod -l deployment=notes-api -o jsonpath='{.items[0].spec.containers[0].resources}{"\n"}'
oc describe limitrange
oc describe quota
oc get pod -l deployment=notes-api -o jsonpath='{.items[0].status.qosClass}{"\n"}'
```

**Açıklama:**

- İlk iki komut **Deployment şablonundaki** probe ve kaynak tanımını gösterir; ikisi de boş olmalı (`oc new-app` bunları yazmaz). M07 LAB-07-05'te eklediğiniz readiness probe'u (`/readyz`, 2 sn) duruyorsa ilk satırda onu görürsünüz; Adım 3 onu yeni değerlerle değiştirir.
- Üçüncü komut **çalışan Pod'daki** kaynak tanımını gösterir. `-l deployment=notes-api`, `oc new-app`'in Pod'lara koyduğu etikettir.
- `oc describe limitrange` ve `oc describe quota`: projedeki varsayılanlar ve sınırlar.
- Son komut Pod'un hizmet kalitesi sınıfını (Quality of Service, QoS) okur. Kubernetes bu sınıfı Pod'un istek ve limitlerinden kendisi hesaplar (ders notu 5.5).

**Örnek çıktı (ENV-00; değerler şablona göredir):**

```text


{"limits":{"cpu":"1","memory":"1000Mi"},"requests":{"cpu":"10m","memory":"64Mi"}}
Name:       resource-limits
Namespace:  <KULLANICI>-dev
Type        Resource  Min  Max  Default Request  Default Limit  Max Limit/Request Ratio
----        --------  ---  ---  ---------------  -------------  -----------------------
Container   cpu       -    -    10m              1              -
Container   memory    -    -    64Mi             1000Mi         -
...
Name:            compute-deploy
Resource         Used   Hard
--------         ----   ----
limits.cpu       2      30
limits.memory    1512Mi 30Gi
requests.cpu     110m   3
requests.memory  320Mi  30Gi
...
Burstable
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ENV-01):**

![LAB-08-03 Adım 1: ENV-01'de probe, kaynak tanımı, LimitRange ve kota yok](images/LAB-08-03-adim-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Deployment şablonunda kaynak tanımı yok (`{}`). Üstündeki boş satır, readiness probe'unun da olmadığını gösterir.
2. **2 numaralı çerçeve** — Çalışan Pod'da da kaynak tanımı yok: ENV-01'de `LimitRange` olmadığı için kimse varsayılan yazmadı.
3. **3 ve 4 numaralı çerçeveler** — Projede `LimitRange` ve kota yok (`No resources found`).
4. **5 numaralı çerçeve** — İstek ve limiti olmayan Pod'un QoS sınıfı `BestEffort`: düğümde bellek sıkışırsa ilk feda edilecek Pod'dur.

**Yorum:** Deployment'ta kaynak tanımı yok ama Pod'da var: değerleri `LimitRange` yazdı. Kotadaki `Used` sütununu hesapla doğrulayabilirsiniz: `notes-api` (LimitRange'den istek 10m/64Mi, limit 1 CPU/1000Mi) + `notes-db` (manifest'ten istek 100m/256Mi, limit 1 CPU/512Mi) = istek 110m/320Mi, limit 2 CPU/1512Mi. Projenizde çalışan başka iş yükleri varsa sayılar daha büyük olur. ENV-01'de üçüncü komut `{}` döner (`LimitRange` yok; Pod'un hiç isteği ve limiti yok), `limitrange` ve `quota` komutları `No resources found in lab08-notes namespace.` yazar ve QoS sınıfı `BestEffort` olur. Sandbox'ta Pod'un isteği ve limiti `LimitRange`'den geldiği ve istek limitten küçük olduğu için sınıf `Burstable`'dır.

**Doğrulama:** Kendi ortamınızdaki varsayılan istek/limit ve kota değerlerini `field-notes.md`'ye yazın.

### Adım 2 — İstek ve limitleri bilinçli olarak tanımlayın

```bash
oc set resources deployment/notes-api --requests=cpu=50m,memory=128Mi --limits=cpu=500m,memory=256Mi
oc rollout status deployment/notes-api --timeout=180s
oc get pod -l deployment=notes-api -o jsonpath='{.items[0].spec.containers[0].resources}{"\n"}'
oc get pod -l deployment=notes-api -o jsonpath='{.items[0].status.qosClass}{"\n"}'
```

**Açıklama:** `oc set resources` istek ve limitleri Deployment şablonuna yazar (rollout başlar). Değerler reponun `notes-api` manifest'iyle aynıdır. Son komut Pod'un hizmet kalitesi sınıfını (QoS) gösterir: istek < limit olduğu için `Burstable`.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ENV-01):**

![LAB-08-03 Adım 2: rollout'un hemen ardından eski Pod, biraz sonra yeni değerler](images/LAB-08-03-adim-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 ve 2 numaralı çerçeveler** — Rollout "successfully rolled out" dediği hâlde `{}` ve `BestEffort` geldi. Bu bir hata değildir: komut, kapanmakta olan **eski** Pod'u okudu.
2. **3 numaralı çerçeve** — Kanıt: eski Pod hâlâ listede (`Terminating`); yeni Pod 1 saniyelik. `{.items[0]}` listedeki ilk Pod'u alır ve ilk Pod alfabetik sıraya göre eskisi olabilir.
3. **4 ve 5 numaralı çerçeveler** — Eski Pod kapandıktan sonra aynı komutlar yazdığınız değerleri ve `Burstable` sınıfını gösterir.

> **Dikkat:** `oc rollout status` yeni Pod hazır olunca biter; eski Pod'un kapanması birkaç saniye daha sürer. Bu arada `-l deployment=notes-api` ile seçilen "ilk Pod" eski Pod olabilir. Bu labda Pod okuyan bir komut beklenmedik bir değer döndürürse önce `oc get pods -l deployment=notes-api` ile listede `Terminating` bir Pod olup olmadığına bakın ve birkaç saniye sonra tekrar deneyin.

**Doğrulama:** Pod'daki değerler artık sizin yazdığınız değerler, QoS sınıfı `Burstable`. (Sandbox'ta `LimitRange` varsayılanlarının yerini sizin değerleriniz aldı.)

### Adım 3 — Üç probe'u ekleyin

```bash
oc rollout pause deployment/notes-api
oc set probe deployment/notes-api --startup --get-url=http://:8080/healthz --period-seconds=2 --failure-threshold=30
oc set probe deployment/notes-api --liveness --get-url=http://:8080/healthz --period-seconds=10 --timeout-seconds=2 --failure-threshold=3
oc set probe deployment/notes-api --readiness --get-url=http://:8080/readyz --period-seconds=5 --timeout-seconds=5 --failure-threshold=3
oc rollout resume deployment/notes-api
oc rollout status deployment/notes-api --timeout=180s
oc describe deployment notes-api | grep -E 'Startup|Liveness|Readiness'
```

**Açıklama:**

- `oc rollout pause/resume`: Üç değişikliği tek rollout'ta toplar (LAB-08-02, Adım 5).
- `--startup … /healthz`, 2 sn arayla 30 deneme: Uygulamaya açılış için en fazla 60 sn tanır; bu süre içinde liveness ve readiness çalışmaz.
- `--liveness … /healthz`: Yalnızca "süreç HTTP'ye yanıt veriyor mu?" sorusu. Veritabanına bakmaz; böylece veritabanı sorunu API'yi yeniden başlatmaz.
- `--readiness … /readyz`: "Trafik alabilir mi?" sorusu; `notes-api`'de veritabanını `SELECT 1` ile dener.
- `--get-url=http://:8080/…`: Host boş (Pod IP'si), port 8080, yol. Değerler reponun manifest'iyle aynıdır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; son komuttan sonra `oc get pods -l deployment=notes-api` da çalıştırıldı):**

![LAB-08-03 Adım 3: üç probe tek rollout'ta eklendi](images/LAB-08-03-adim-3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Üç probe satırı. `delay=0s`, `#success=1` ve startup'taki `timeout=1s` sizin vermediğiniz varsayılan değerlerdir; `oc set probe` yalnızca yazdığınız bayrakları değiştirir.
2. **2 numaralı çerçeve** — Yeni Pod `1/1 Running`, `RESTARTS` 0: startup ve readiness geçti.

> **Not:** `oc rollout pause` sırasında yapılan üç değişiklik **tek** rollout başlattı (`resume` sonrası tek bir yeni Pod).

**Doğrulama:** Üç probe tanımlı; `oc get pods -l deployment=notes-api` → `1/1 Running`, `RESTARTS` 0.

#### Ek (isteğe bağlı, ~5 dk) — Probe'lar geçişteki tek `000`'ı kaldırır mı?

M07'de (LAB-07-05 Adım 3, LAB-07-06 Adım 3) readiness probe olduğu hâlde bir geçişte tek bir isteğin yanıtsız kaldığını (`000`) gördünüz. Neden: yeni Pod hazır olmadan trafik almaz, ama eski Pod kapatılırken router'ın uç nokta listesi birkaç saniye sonra güncellenir; o arada eski Pod'a giden istek yanıtsız kalır. Readiness bu sorunu çözmez. Çözüm, container'a bir **kapanış öncesi kancası (preStop hook)** eklemektir: kubelet container'a `SIGTERM` göndermeden önce bu komutu çalıştırır. Birkaç saniyelik bir `sleep`, router'a listeyi güncellemesi için zaman tanır; eski Pod bu sürede gelen istekleri hâlâ yanıtlar.

İkinci terminalde Route'a yarım saniyede bir istek gönderin (yalnızca `200` olmayan yanıtlar yazılır; `Ctrl+C` ile durdurun):

```bash
API_HOST=$(oc get route notes-api -o jsonpath='{.spec.host}')
CURL_OPTS=()
while true; do code=$(curl "${CURL_OPTS[@]}" -s -o /dev/null -m 2 -w '%{http_code}' "https://$API_HOST/api/version"); [ "$code" = 200 ] || echo "$(date +%T) $code"; sleep 0.5; done
```

ENV-01'de `CURL_OPTS=()` yerine `CURL_OPTS=(-k --resolve "$API_HOST:443:127.0.0.1")` yazın. İlk terminalde önce yalnızca probe'larla, sonra `preStop` ile birer geçiş yapın:

```bash
oc rollout restart deployment/notes-api
oc rollout status deployment/notes-api --timeout=120s
oc patch deployment/notes-api --type=json -p '[{"op":"add","path":"/spec/template/spec/containers/0/lifecycle","value":{"preStop":{"exec":{"command":["sleep","5"]}}}}]'
oc rollout status deployment/notes-api --timeout=120s
oc rollout restart deployment/notes-api
oc rollout status deployment/notes-api --timeout=120s
```

**Açıklama:**

- `oc rollout restart`: Şablonu değiştirmeden yeni bir rollout başlatır (Pod'lar yeniden oluşturulur).
- `oc patch --type=json -p '[{"op":"add","path":…}]'`: Deployment'a JSON Patch uygular; `path` container'ın `lifecycle` alanını, `value` ise `preStop` kancasını (`sleep 5` komutu) tanımlar. Bu patch'in kendisi de bir rollout başlatır.
- `-m 2`: curl'ün bir istek için en fazla 2 saniye beklemesi; yanıt gelmezse kod `000` olur.

**Prova gözlemi (ENV-01, OpenShift Local 5.0.0, 2026-12-10):** Yarım saniyelik döngüyle ikişer geçiş yapıldı.

| Geçiş | İstek | `200` olmayan |
|---|---|---|
| Yalnızca probe'lar, 1. `rollout restart` | 78 | 2 (`000`, `000`) |
| Yalnızca probe'lar, 2. `rollout restart` | 82 | 2 (`502`, `000`) |
| `preStop` `sleep 5`, 1. `rollout restart` | 92 | 0 (döngü başlarken, `preStop` patch'inin kendi rollout'u sırasında 1 `000`) |
| `preStop` `sleep 5`, 2. `rollout restart` | 96 | 0 |

İki denemede de `preStop` düşen istekleri ortadan kaldırdı; probe'lar tek başına kaldırmadı. Bu küçük bir örneklemdir; kendi denemenizde sayılar farklı olabilir. Deneyden sonra kancayı kaldırın, çünkü lab'ın geri kalanı ona dayanmaz:

```bash
oc patch deployment/notes-api --type=json -p '[{"op":"remove","path":"/spec/template/spec/containers/0/lifecycle"}]'
oc rollout status deployment/notes-api --timeout=120s
```

> **Not:** `preStop` beklemesi Pod'un kapanma süresine eklenir ve `terminationGracePeriodSeconds` (varsayılan 30 sn) içinde kalmalıdır. Kancayı kaldırmazsanız Adım 4'teki izleme ekranında eski Pod'ların 5 saniye daha `Terminating` kaldığını görürsünüz; zararı yoktur.

### Adım 4 — Readiness: veritabanı gidince trafik kesilir

İkinci bir terminal açın (ENV-01'de VM'e ikinci bir SSH oturumu) ve Pod'ları izleyin:

```bash
oc get pods -l deployment=notes-api -w
```

İlk terminalde veritabanını durdurun:

```bash
oc scale deployment/notes-db --replicas=0
sleep 20
oc get endpointslice -l kubernetes.io/service-name=notes-api -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]}{"\t"}ready={.conditions.ready}{"\n"}{end}'
curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "https://$API_HOST/api/version"
oc describe pod -l deployment=notes-api | grep -A3 -i 'readiness probe failed' | head -n 4
```

**Açıklama:**

- `oc scale deployment/notes-db --replicas=0`: Veritabanını durdurur (veri PVC'de kalır).
- `sleep 20`: Readiness'ın 3 ardışık başarısızlığı (5 sn arayla) için zaman tanır.
- `oc get endpointslice -l kubernetes.io/service-name=notes-api -o jsonpath=…`: Service'in uç nokta dilimindeki (EndpointSlice) her adresi ve o adresin **hazır olup olmadığını** (`conditions.ready`) yan yana yazar. `range … end` bir listedeki her öğe için aynı kalıbı tekrarlar; `{"\t"}` sekme, `{"\n"}` satır sonudur.

> **Uyarı:** Readiness'ı başarısız olan ama `Running` durumundaki Pod EndpointSlice'tan **çıkarılmaz**; adresi listede kalır ve `ready=false` olarak işaretlenir. Service ve router yalnızca `ready=true` olan adreslere trafik gönderir. Bu yüzden düz `oc get endpointslice` çıktısındaki `ENDPOINTS` sütununda IP'yi hâlâ görürsünüz; hazır olma bilgisini bu jsonpath çıktısında veya `oc describe endpointslice -l kubernetes.io/service-name=notes-api` içindeki `Conditions: Ready: false` satırında okursunuz.
- `curl … -w '%{http_code}'`: Route'un verdiği HTTP kodu.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ilk terminal; sonuna düz `oc get endpointslice` eklendi, uzun komut iki satıra bölündü, event satırının sütun boşlukları daraltıldı):**

![LAB-08-03 Adım 4: veritabanı kapalı, uç nokta ready=false, Route 503](images/LAB-08-03-adim-4a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Pod'un adresi EndpointSlice'ta duruyor ama `ready=false`.
2. **2 numaralı çerçeve** — Route `503` döndürüyor (gövde, M07'den tanıdığınız "Application is not available" sayfası).
3. **3 numaralı çerçeve** — Nedeni event'te: `Readiness probe failed: HTTP probe failed with statuscode: 503`. Satırın başındaki `spec.containers{notes-api}:` önekine dikkat edin; Kubernetes 1.36 event mesajına hangi container'ın probe'u olduğunu ekliyor.
4. **4 numaralı çerçeve** — Düz `oc get endpointslice` IP'yi hâlâ `ENDPOINTS` sütununda gösteriyor. Hazır olup olmadığını bu tablo söylemez (yukarıdaki Uyarı).

**Gerçek çıktı (ikinci terminal; izleme başlarken bir önceki değişikliğin eski Pod'u kapanıyordu):**

![LAB-08-03 Adım 4: ikinci terminalde Pod 1/1'den 0/1'e düşüyor](images/LAB-08-03-adim-4-izleme.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Aynı Pod (`…-f4gtk`) `1/1`'den `0/1`'e düştü; `STATUS` hâlâ `Running`, `RESTARTS` 0. Üstteki `Terminating`/`Completed` satırları, izlemeyi başlattığınızda kapanmakta olan eski bir Pod'a aittir; sizde görünmeyebilir.

**Yorum:** Pod `Running` ama `0/1`. Pod'un adresi EndpointSlice'ta duruyor ama `ready=false`; Service ve router ona trafik göndermiyor, Route `503 Application is not available` döndürüyor (M07'deki sayfa; router'ın gönderecek hazır Pod'u yok). `RESTARTS` **artmıyor**: liveness `/healthz`'e baktığı için API yeniden başlatılmıyor. Bu doğru tasarımdır: API'nin kendisi sağlam, sorun yalnızca bağımlılığındadır.

Veritabanını geri açın:

```bash
oc scale deployment/notes-db --replicas=1
oc rollout status deployment/notes-db --timeout=180s
sleep 15
curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "https://$API_HOST/api/version"
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/notes"; echo
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; sonuna `oc get pods -l deployment=notes-api` eklendi):**

![LAB-08-03 Adım 4: veritabanı geri geldi, API kendiliğinden trafiğe döndü](images/LAB-08-03-adim-4b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Route yeniden `200`.
2. **2 numaralı çerçeve** — LAB-08-02'de yazdığınız notlar duruyor (veri PVC'deydi).
3. **3 numaralı çerçeve** — Aynı Pod (`…-f4gtk`), `RESTARTS` 0: API yeniden başlatılmadı.

**Doğrulama:** İkinci terminalde Pod tekrar `1/1`; Route `200`; LAB-08-02'deki notlar duruyor. Kimse API'ye dokunmadı, kendiliğinden trafiğe döndü.

> **Not:** Sınıfa soru: "Liveness probe'u da `/readyz`'e bağlasaydık bu adımda ne olurdu?" (Cevap: Veritabanı kapandığı anda bütün API Pod'ları sırayla yeniden başlatılırdı; veritabanı geri gelene kadar `CrashLoopBackOff`'a düşebilirlerdi. Sorun büyür, teşhis zorlaşır.)

### Adım 5 — Readiness bir hatalı sürümü kullanıcıdan saklar

Şimdi "hazır olamayan" bir sürüm yayınlayın:

```bash
oc set env deployment/notes-api FAULT_MODE=readiness
oc rollout status deployment/notes-api --timeout=60s
oc get pods -l deployment=notes-api
curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "https://$API_HOST/api/version"
```

**Açıklama:** `FAULT_MODE=readiness` API'nin `/readyz` uç noktasını sürekli `503` döndürür (`notes-app` README bölüm 10). Ortam değişkeni Pod şablonunu değiştirdiği için yeni bir rollout başlar. `oc rollout status --timeout=60s` 60 saniye bekler ve rollout bitmezse hata verir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; aşağıdaki geri alma komutları ve `oc get pods` aynı görüntüde):**

![LAB-08-03 Adım 5: hazır olamayan sürüm takıldı, eski Pod trafiği taşıdı, undo](images/LAB-08-03-adim-5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `oc rollout status` 60 saniye bekledi ve `timed out` ile çıktı. Rollout başarısız değil, **takılı**: Deployment yeni Pod'un hazır olmasını beklemeye devam ediyor.
2. **2 numaralı çerçeve** — Yeni Pod `0/1 Running`; yanında eski Pod `1/1` duruyor.
3. **3 numaralı çerçeve** — Kullanıcı yine `200` alıyor: trafik eski Pod'da.
4. **4 numaralı çerçeve** — `undo` sonrası değişken gitti; tek Pod kaldı ve bu, baştan beri trafiği taşıyan eski Pod'dur (aynı ad).

**Yorum:** Yeni Pod hiç hazır olmadığı için RollingUpdate eski Pod'u kapatmadı (`oc new-app` Deployment'ında `maxUnavailable` tek kopyada 0'a yuvarlanır). Kullanıcılar hâlâ eski, sağlam Pod'dan `200` alıyor. Readiness olmasaydı hatalı sürüm hemen trafiğe girerdi.

Geri alın:

```bash
oc rollout undo deployment/notes-api
oc rollout status deployment/notes-api --timeout=180s
oc set env deployment/notes-api --list | grep FAULT_MODE || echo "FAULT_MODE yok"
```

**Açıklama:** `oc rollout undo` bir önceki revizyonun Pod şablonuna döner (M07 bölüm 5.9); hazır olamayan Pod silinir.

**Doğrulama:** Tek Pod, `1/1`; `FAULT_MODE yok`.

### Adım 6 — Liveness: yanlış yol, yeniden başlatma döngüsü

```bash
oc set probe deployment/notes-api --liveness --get-url=http://:8080/wrong-path --period-seconds=10 --timeout-seconds=2 --failure-threshold=3
oc get pods -l deployment=notes-api -w
```

**Açıklama:** Liveness'ı var olmayan bir yola yönlendirir. Uygulama bu yola `404` döndürür; 200–399 dışındaki her yanıt başarısızlıktır. İzlemeyi 2–3 dakika sürdürün, sonra `Ctrl+C`.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; provada `Ctrl+C` yerine `timeout 170` kullanıldı, uzun komut bölündü, aradaki geçiş satırları kısaltıldı):**

![LAB-08-03 Adım 6: yanlış liveness yolu, 30 saniyede bir yeniden başlatma](images/LAB-08-03-adim-6a.png)

**Görüntüde neye bakmalısınız?**

1. **1–4 numaralı çerçeveler** — `RESTARTS` 31., 61., 91. ve 121. saniyelerde birer artıyor. Aralık 30 saniye: liveness 10 saniyede bir bakıyor ve 3 ardışık başarısızlıktan sonra container'ı öldürüyor. Her yeniden başlatmadan sonra Pod birkaç saniye `0/1` kalıyor (startup ve readiness yeniden geçmeli), sonra yine `1/1` oluyor.
2. **5 numaralı çerçeve** — Container beşinci kez öldürülünce kubelet onu hemen yeniden başlatmıyor, bekliyor: `CrashLoopBackOff` (`RESTARTS` hâlâ 4). Bekleme süresi her döngüde uzar.

Nedeni event'lerde bulun:

```bash
oc describe pod -l deployment=notes-api | sed -n '/Events:/,$p'
oc logs deployment/notes-api --tail=5
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `Pulled` satırındaki image adı ve `BackOff` satırındaki Pod UID'si kısaltıldı):**

![LAB-08-03 Adım 6: Liveness probe failed 404, Killing, BackOff](images/LAB-08-03-adim-6b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Neden-sonuç zinciri üç event'te: `Liveness probe failed: … 404` → `Container notes-api failed liveness probe, will be restarted` → `Back-off restarting failed container`. Bütün mesajlar `spec.containers{notes-api}:` önekiyle başlar.
2. **2 numaralı çerçeve** — Logda probe isteğinin kendisi (`GET /wrong-path … 404 … "kube-probe/1.36"`) ve ardından `Handling signal: term`: gunicorn düzgün kapanıyor, çünkü kubelet ona önce `SIGTERM` gönderdi.

> **Not:** Event listesindeki `Readiness probe failed: … connect: connection refused` satırları, her yeniden başlatma anında süreç kapanıp yeniden açılırken oluşur. Asıl neden liveness satırıdır; readiness satırı bir sonuçtur.

**Yorum:** Uygulama logunda hata yok; container sağlıklıydı. Onu öldüren kubelet'tir ve nedenini yalnızca event'ler söyler. Pod readiness'ı geçtiği için rollout tamamlanmış ve eski Pod kapanmıştır; trafik yeniden başlatmalar sırasında kesilir. `CrashLoopBackOff` bir **belirtidir**; neden burada probe'dur.

Düzeltin:

```bash
oc set probe deployment/notes-api --liveness --get-url=http://:8080/healthz --period-seconds=10 --timeout-seconds=2 --failure-threshold=3
oc rollout status deployment/notes-api --timeout=180s
oc get pods -l deployment=notes-api
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

![LAB-08-03 Adım 6: liveness düzeltildi, yeni Pod RESTARTS 0](images/LAB-08-03-adim-6c.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Liveness yolu düzeltilince yeni bir Pod geldi: `1/1 Running`, `RESTARTS` 0.

**Doğrulama:** Yeni Pod `1/1 Running`, `RESTARTS` 0 ve iki dakika sonra hâlâ 0.

### Adım 7 — Bellek limiti: `OOMKilled`

```bash
oc set resources deployment/notes-api --requests=memory=32Mi --limits=memory=32Mi
oc get pods -l deployment=notes-api -w
```

**Açıklama:** Bellek limitini 32 MiB'a düşürür (istek limitten büyük olamayacağı için isteği de düşürürsünüz). gunicorn ve iki işçi süreci bu sınıra sığmaz; çekirdek süreci öldürür. Birkaç yeniden başlatma görünce `Ctrl+C`.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; provada `Ctrl+C` yerine `timeout 60` kullanıldı):**

![LAB-08-03 Adım 7: 32 MiB limitte OOMKilled ve CrashLoopBackOff](images/LAB-08-03-adim-7a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Yeni Pod 2 saniyede `OOMKilled` oldu: 32 MiB bu image'a yetmedi.
2. **2 numaralı çerçeve** — İlk yeniden başlatmadan hemen sonra `CrashLoopBackOff`; sonraki denemeler arasındaki bekleme uzuyor (13 sn, 38 sn). Eski Pod (`…-rf7p8`) `1/1 Running` olarak kalıyor ve trafiği taşıyor.

```bash
NEW_POD=$(oc get pods -l deployment=notes-api --sort-by=.metadata.creationTimestamp -o jsonpath='{.items[-1:].metadata.name}')
oc describe pod "$NEW_POD" | sed -n '/Last State/,/Restart Count/p'
oc logs "$NEW_POD" --previous --tail=5
```

**Açıklama:** `--sort-by=.metadata.creationTimestamp` Pod'ları oluşturulma zamanına göre sıralar; `{.items[-1:]…}` en yenisini, yani bozuk Pod'u seçer.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; uzun komut bölündü, log satırlarının sonu kısaltıldı; aşağıdaki geri alma komutları aynı görüntüde):**

![LAB-08-03 Adım 7: OOMKilled kanıtı describe'da, undo ile geri alma](images/LAB-08-03-adim-7b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Reason: OOMKilled`, `Exit Code: 137`.
2. **2 numaralı çerçeve** — `Restart Count: 3`: kubelet denemeye devam ediyor.
3. **3 numaralı çerçeve** — `undo` sonrası şablondaki kaynaklar yeniden `128Mi`/`256Mi`.

Önceki container'ın logu (`--previous`) tamamen normal bir açılış gösteriyor: işçiler başladı, uygulama `storage: postgresql` satırını yazdı, sonra hiçbir uyarı olmadan kesildi.

**Yorum:** `Reason: OOMKilled`, `Exit Code: 137` (128 + 9, SIGKILL). Log, sürecin bir anda kesildiğini gösterir: uygulama "bellek doldu" diye bir şey yazmaya fırsat bulamaz. Bu yüzden `OOMKilled` kolayca "uygulama hatası" sanılır; kanıt `oc describe`'dadır. Eski Pod (readiness sayesinde) trafiği taşımaya devam ediyor.

> **Not:** Provada (ENV-01, OpenShift Local 5.0.0) 32 MiB, `OOMKilled` için yetti; süreç 2 saniye içinde öldü. Sizin ortamınızda süreç ölmüyorsa (image ve sürüme bağlıdır) değeri `24Mi` yapıp tekrar deneyin ve gerçek değeri `field-notes.md`'ye yazın. Çok düşük bir değerde container hiç oluşturulamayabilir ve farklı bir hata görürsünüz.

Geri alın:

```bash
oc rollout undo deployment/notes-api
oc rollout status deployment/notes-api --timeout=180s
oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].resources}{"\n"}'
```

**Doğrulama:** Kaynaklar yeniden `128Mi`/`256Mi`; tek Pod `1/1` (görüntüdeki son komut).

### Adım 8 — Kota: yeni Pod neden hiç gelmiyor?

Bu adımın iki yolu vardır. **ENV-00** öğrencileri 8-A'yı, **ENV-01** öğrencileri isteğe bağlı 8-B'yi yapar.

#### 8-A (ENV-00): Sandbox kotasını aşın

```bash
oc describe quota compute-deploy
oc set resources deployment/notes-api --requests=cpu=4 --limits=cpu=4
sleep 10
oc get pods -l deployment=notes-api
oc get rs -l deployment=notes-api
```

**Açıklama:** CPU isteğini 4 çekirdeğe çıkarır. Şablona göre `compute-deploy` kotası istek toplamını 3 CPU ile sınırlar; tek Pod bile sığmaz. (Kendi kotanız farklıysa `--requests=cpu=` değerini `Hard` sütunundaki `requests.cpu` değerinden büyük seçin; limit istekten küçük olamayacağı için ikisini aynı verin.)

**Örnek çıktı:**

```text
NAME                         READY   STATUS    RESTARTS   AGE
notes-api-7d5c9b8f6-h8k3m    1/1     Running   0          9m
NAME                   DESIRED   CURRENT   READY   AGE
notes-api-6d9f8b7c5    1         0         0       10s
notes-api-7d5c9b8f6    1         1         1       9m
```

**Yorum:** Yeni ReplicaSet 1 Pod istiyor (`DESIRED 1`) ama hiç oluşturamamış (`CURRENT 0`). `oc get pods` yeni bir Pod göstermiyor; görünürde "hiçbir şey olmuyor". Nedeni ReplicaSet'tedir:

```bash
NEW_RS=$(oc get rs -l deployment=notes-api --sort-by=.metadata.creationTimestamp -o jsonpath='{.items[-1:].metadata.name}')
oc describe rs "$NEW_RS" | sed -n '/Events:/,$p'
```

**Örnek çıktı:**

```text
  Warning  FailedCreate  15s (x4 over 25s)  replicaset-controller  Error creating: pods "notes-api-6d9f8b7c5-x7k2q" is forbidden: exceeded quota: compute-deploy, requested: requests.cpu=4, used: requests.cpu=230m, limited: requests.cpu=3
```

**Okuma (ders notu 5.5.2):** kota `compute-deploy`, kalem `requests.cpu`, istenen `4`, kullanılan `230m`, sınır `3`. Pod adı her denemede farklıdır: ReplicaSet her seferinde yeni bir rastgele ekle bir Pod oluşturmayı dener ve her deneme reddedilir (ENV-01 provasında aynı event 10 saniyede 10 kez yazıldı). Geri alın:

```bash
oc rollout undo deployment/notes-api
oc rollout status deployment/notes-api --timeout=180s
```

#### 8-B (ENV-01, isteğe bağlı): Kotayı yönetici ekler

OpenShift Local'da projenizde kota yoktur ve proje yöneticisi (`admin` rolü) bile `ResourceQuota` oluşturamaz; kota cluster yöneticisinin işidir. Bu adımda **bağlam değiştirmeden**, yalnızca tek tek komutlara `--context=crc-admin` ekleyerek `kubeadmin` kimliğini kullanacaksınız.

> **Uyarı:** `--context=crc-admin` içeren komutlar cluster-admin yetkisiyle çalışır. Her birinde `-n lab08-notes` yazılıdır; yalnızca bu projeye dokunurlar. Bu satırları başka bir projeye uyarlamayın.

```bash
oc config get-contexts
oc --context=crc-admin create quota lab08-compute --hard=requests.cpu=1,requests.memory=2Gi,limits.cpu=4,limits.memory=4Gi -n lab08-notes
oc whoami
oc project -q
oc describe quota lab08-compute
```

**Açıklama:**

- `oc config get-contexts`: kubeconfig'deki bağlamları listeler; etkin olanın yanında `*` vardır. `crc` kurulumu `crc-admin` (kubeadmin) ve `crc-developer` adlı iki bağlam yazar (M06 LAB-06-07). Siz `oc new-project lab08-notes` çalıştırdığınızda `oc` ayrıca `lab08-notes/api-crc-testing:6443/developer` biçiminde **yeni bir bağlam** oluşturup ona geçmiştir; etkin bağlamınız odur. Bağlam adları sizde farklıysa yönetici bağlamının adını bu listeden alın.
- `oc --context=crc-admin …`: Komutu, etkin bağlamı **değiştirmeden** yalnızca bu bir komut için `crc-admin` bağlamıyla çalıştırır. `-n lab08-notes` zorunludur, çünkü `crc-admin` bağlamının varsayılan projesi `default`'tur; `-n` yazmazsanız kota `default` projesinde oluşur.
- `oc create quota` `lab08-compute` adlı bir `ResourceQuota` oluşturur: istek toplamı en fazla 1 CPU ve 2 GiB, limit toplamı 4 CPU ve 4 GiB.
- `oc whoami` → `developer` ve `oc project -q` → `lab08-notes`: kimliğiniz ve projeniz değişmedi. `developer` kotayı okuyabilir (`oc describe quota`) ama değiştiremez.

> **Neden `oc config use-context crc-admin` / `crc-developer` değil?** `crc-developer` bağlamında proje (namespace) boş bırakılmıştır. `use-context crc-developer` ile "geri döndüğünüzde" `lab08-notes` projesinde değil, varsayılan ad alanında olursunuz ve sonraki `oc describe quota`, `oc set resources` komutları `NotFound` veya `Forbidden` verir. `--context=` bu tuzağı tamamen ortadan kaldırır.

> **Not:** Bu kota varken `resources` tanımlamayan yeni Pod'lar `must specify requests.cpu, requests.memory…` hatasıyla reddedilir (ENV-01'de `LimitRange` yok). `notes-api` ve `notes-db`'nin istekleri tanımlı olduğu için etkilenmezler.

Şimdi 8-A'daki adımları `--requests=cpu=2 --limits=cpu=2` ile tekrarlayın (`oc set resources …`, `oc get rs`, `oc describe rs`, `oc rollout undo`). Event'te kota adı olarak `lab08-compute` görmelisiniz. Sonra kotayı silin:

```bash
oc --context=crc-admin delete quota lab08-compute -n lab08-notes
oc whoami
oc project -q
```

**Açıklama:** Silme de aynı biçimde yalnızca bu komut için yönetici bağlamıyla yapılır; son iki komut yine `developer` ve `lab08-notes` yazmalıdır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ENV-01, `crc-admin` yalnızca `--context=` ile kullanıldı; uzun komut bölündü):**

![LAB-08-03 Adım 8-B: bağlamlar, kota oluşturma, kimlik değişmedi](images/LAB-08-03-adim-8b-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `crc-admin` bağlamının `NAMESPACE` sütununda `default` yazıyor; `-n lab08-notes` bu yüzden zorunlu. `crc-developer` bağlamında sütun boş. (`lab07-web/…` satırı M07'den kalan bir bağlamdır; sizde olmayabilir.)
2. **2 numaralı çerçeve** — Etkin bağlam (`*`) `oc new-project`'in yazdığı `lab08-notes/…/developer` bağlamı. Kota oluşturulduktan sonra `oc whoami` ve `oc project -q` değişmedi.
3. **3 numaralı çerçeve** — `Used` sütunu: `requests.cpu 150m` = `notes-api` (50m) + `notes-db` (100m).

![LAB-08-03 Adım 8-B: yeni ReplicaSet DESIRED 1 CURRENT 0, exceeded quota event'i](images/LAB-08-03-adim-8b-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Yeni ReplicaSet bir Pod istiyor (`DESIRED 1`) ama hiç oluşturamamış (`CURRENT 0`). `oc get pods` yalnızca eski Pod'u gösteriyor. (Önceki adımların değişiklikleri 0 kopyalı on ReplicaSet bıraktı; görüntüde kısaltıldı.)
2. **2 numaralı çerçeve** — `exceeded quota: lab08-compute, requested: requests.cpu=2, used: requests.cpu=150m, limited: requests.cpu=1`. Pod adı tam ve rastgele ekli (`…-ms5hr`, `…-zqfs9`): her deneme ayrı bir event. Son satırda aynı event'ler `(combined from similar events)` ile birleştiriliyor.

![LAB-08-03 Adım 8-B: undo, kota silindi, kimlik ve proje aynı](images/LAB-08-03-adim-8b-3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Kota silindi (`No resources found`); `oc whoami` ve `oc project -q` hâlâ `developer` ve `lab08-notes`.
2. **2 numaralı çerçeve** — `undo` sonrası CPU isteği yeniden `50m`.

**Doğrulama (8-A ve 8-B):** Event'teki dört bilgiyi (kota adı, kalem, istenen, sınır) okudunuz; `oc rollout undo` sonrası tek Pod `1/1` ve CPU isteği yeniden `50m`.

### Adım 9 — (İsteğe bağlı) Kaynak kullanımını gözleyin

```bash
oc adm top pods
```

**Açıklama:** Pod'ların anlık CPU ve bellek kullanımı. `notes-api`'nin gerçek bellek kullanımını Adım 2'deki istek (`128Mi`) ve limitle (`256Mi`) karşılaştırın. ENV-01'de izleme kapalıyken `error: Metrics API not available` benzeri bir hata alırsınız (LAB-08-04'ün ön koşulu); izleme açıkken `developer` kendi projesinde komutu çalıştırabilir (provada görüldü). Sandbox'ta izin sorunu beklenmez: izleme yığını metrik okuma iznini `view`, `edit` ve `admin` rollerine ekler (kaynaktan doğrulandı); metriklerin Sandbox'ta gerçekten geldiği canlı doğrulanmalı.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ENV-01, izleme açık, `developer`):**

![LAB-08-03 Adım 9: oc adm top pods](images/LAB-08-03-adim-9.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Boşta `notes-api` 3 milicore CPU ve 52 MiB bellek kullanıyor: isteğin (`128Mi`) altında, limitin (`256Mi`) çok altında. Adım 7'deki 32 MiB limitin neden yetmediği de buradan görülüyor.

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| Probe'lar | `oc describe deployment notes-api \| grep -E 'Startup\|Liveness\|Readiness'` | Üç satır; liveness `/healthz`, readiness `/readyz` |
| Kaynaklar | `oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].resources}'` | istek `50m`/`128Mi`, limit `500m`/`256Mi` |
| Readiness etkisi | Adım 4 | Veritabanı kapalıyken `0/1`, uç nokta `ready=false`, `503`; açılınca `ready=true` ve `200` |
| Liveness etkisi | Adım 6 | `RESTARTS` arttı; event `Liveness probe failed … 404` |
| `OOMKilled` | Adım 7 | `Reason: OOMKilled`, `Exit Code: 137` |
| Kota | Adım 8 | ReplicaSet event'inde `exceeded quota` okundu, geri alındı |
| Son durum | `oc get pods`; `oc set env deployment/notes-api --list` | Bütün Pod'lar `1/1`, `RESTARTS` sabit; `FAULT_MODE` yok |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Adım 2'de rollout bitti ama Pod `{}` / `BestEffort` gösteriyor | `{.items[0]}` kapanmakta olan eski Pod'u seçti (provada görüldü) | `oc get pods -l deployment=notes-api`; `Terminating` Pod gidince komutu tekrarlayın |
| Adım 3'ten sonra Pod hiç `1/1` olmuyor | Veritabanı kapalı veya bağlantı ayarı yanlış (`/readyz` `503`) | `oc logs deployment/notes-api`; LAB-08-02 Adım 5 |
| Adım 4'te Route hâlâ `200` | 20 sn yetmedi veya ikinci bir hazır Pod var | `oc get pods`; biraz daha bekleyin |
| `oc get endpointslice … -o jsonpath` hiçbir şey yazmıyor | Etiket farklı veya Service adı farklı | `oc get endpointslice` (etiketsiz) ve `notes-api-` önekliyi bulun |
| Adım 4'te düz `oc get endpointslice` IP'yi hâlâ gösteriyor, "Pod çıkarılmadı" sandınız | `ENDPOINTS` sütunu hazır olsun olmasın bütün adresleri basar | Adımdaki jsonpath komutu veya `oc describe endpointslice` → `Ready: false` |
| Adım 5'te yeni Pod `0/1 Running` yerine `CrashLoopBackOff` | `FAULT_MODE` yazımı yanlış (ör. `readyness`); uygulama geçersiz değerde açılışta çıkar (`oc logs --previous`: `FAULT_MODE must be one of …`) | `oc set env deployment/notes-api FAULT_MODE=readiness`; doğru yazım `readiness` |
| Adım 6'da `RESTARTS` artmıyor | Liveness güncellenmedi (yeni Pod gelmedi) | `oc describe deployment` ile liveness yolunu kontrol edin |
| Adım 7'de Pod `OOMKilled` olmuyor | 32 MiB bu image'a yetiyor | `24Mi` ile tekrar; değeri `field-notes.md`'ye yazın |
| `oc rollout undo` beklenmeyen bir revizyona döndü | Arada başka bir değişiklik yapıldı | `oc rollout history deployment/notes-api`; `--to-revision=N` |
| 8-A'da Pod oluştu, kota hatası yok | Kotanız şablondan büyük | `oc describe quota compute-deploy`; isteği `Hard` değerinden büyük seçin |
| 8-B'de `context "crc-admin" does not exist` | Bağlam adları farklı | `oc config get-contexts` ile yönetici bağlamının adını bulun ve `--context=` değerini ona göre yazın |
| 8-B'de kota oluştu ama `oc describe quota lab08-compute` `NotFound` diyor | `-n lab08-notes` unutuldu; kota `crc-admin` bağlamının varsayılan projesi `default`'ta oluştu | `oc --context=crc-admin delete quota lab08-compute -n default`; komutu `-n lab08-notes` ile tekrarlayın |
| 8-B'de `Unauthorized` (`--context=crc-admin` ile) | `crc-admin` bağlamındaki token'ın süresi dolmuş | Önce bulunduğunuz bağlamı kaydedin: `DEV_CTX=$(oc config current-context)`; sonra `oc login -u kubeadmin https://api.crc.testing:6443` (parola: `crc console --credentials`) ve hemen geri dönün: `oc config use-context "$DEV_CTX"`; `oc whoami` → `developer`, `oc project -q` → `lab08-notes` |
| 8-B'den sonra komutlar `NotFound`/`Forbidden` veriyor, `oc project -q` boş veya `default` | `oc config use-context crc-developer` ile bağlam değiştirildi; o bağlamda proje boş | `oc project lab08-notes` |
| 8-B'den sonra yeni Pod'lar `must specify requests…` | Kota silinmedi | 8-B'deki silme komutları |
| `oc adm top pods`: `Metrics API not available` | İzleme kapalı (ENV-01) | LAB-08-04 ön koşulu |

## Temizlik

> **LAB-08-04'e devam edecekseniz** bu bölümü atlayın; yalnızca son durumun "Doğrulama" tablosundaki gibi olduğundan emin olun (`FAULT_MODE` yok, kaynaklar `50m`/`128Mi`, kota yok).

Modülü burada bırakıyorsanız probe ve kaynak tanımlarını silmeniz gerekmez; LAB-08-02 ve LAB-08-01'in Temizlik bölümlerini sırayla uygulayın. ENV-01'de 8-B'yi yaptıysanız kotanın silindiğini doğrulayın:

```bash
oc get quota -n lab08-notes
```

**Temizliği doğrulama:** `No resources found`; ENV-01'de `oc whoami` → `developer` ve `oc project -q` → `lab08-notes`.

## Challenge

1. **Startup probe olmadan:** `oc set env deployment/notes-api STARTUP_DELAY_SECONDS=45` ile yavaş açılan bir sürüm yayınlayın. Startup probe'u kaldırırsanız (`--remove --startup`) ve liveness `/readyz`'e bakıyor olsaydı ne olurdu? Neden bu uygulamada startup probe aslında `/healthz`'e bakıp yine de işe yarıyor? Deneyin, sonra her şeyi geri alın.
2. **CPU kısılması:** CPU limitini `20m`'e düşürün ve LAB-08-04'teki yük Pod'uyla (veya bir `curl` döngüsüyle) yük verin. `RESTARTS` artıyor mu? Yanıt süreleri nasıl değişiyor (`curl -w '%{time_total}\n'`)? Bellek limitiyle farkı ne?
3. **`/readyz`'i elle okuyun:** Adım 4'te veritabanı kapalıyken Pod'un içinden `/readyz`'in gövdesini okuyun (`oc exec deployment/notes-api -- curl -s localhost:8080/readyz`). Gövde ne söylüyor? Bu bilgi teşhiste nasıl işinize yarar?

**İpucu 1:** Readiness ve liveness'ın hangi uç noktaya baktığı; `STARTUP_DELAY_SECONDS` yalnızca `/readyz`'i etkiler. **İpucu 2:** Ders notu 5.5 tablosu. **İpucu 3:** Komutu Adım 4'te, veritabanı kapalıyken (`oc scale … --replicas=1`'den önce) çalıştırın. `notes-api` image'ında `curl` var (ENV-01 provasında `/usr/bin/curl`).

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 5 dk, Adım 3 4 dk, Adım 4 6 dk, Adım 5 4 dk, Adım 6 5 dk (2–3 dk izleme), Adım 7 4 dk, Adım 8 5 dk (8-B +3 dk), Adım 9 isteğe bağlı.
- **Demo bağlantısı:** Bu labdan önce `demo-script.md` D3 (liveness'ı canlı bozma) yapılır; Adım 6 öğrencinin aynı şeyi kendisinin yapmasıdır. Demoyu yaptıysanız Adım 6'yı kısaltabilirsiniz.
- **En çok takılınan yer:** Adım 4'te ikinci terminali açmak (ENV-01'de ikinci SSH oturumu) ve Adım 8'de "hiçbir şey olmuyor" hissi. Adım 8'de sınıfa sorun: "Yeni Pod nerede? Kim oluşturmaya çalışıyordu?"
- **Vurgulanacak noktalar:** (1) Readiness trafiği keser ama yeniden başlatmaz; liveness yeniden başlatır. (2) Liveness bağımlılıklara bakmaz. (3) `OOMKilled`'ın kanıtı logda değil `describe`'dadır. (4) Kota hatası Pod'da değil ReplicaSet'tedir.
- **Sınıfa sorular:** "Uygulama çalışıyor ama trafik almıyor — liveness mi readiness mi?" "Veritabanı kapandı diye API'yi yeniden başlatmak neyi çözer?"
- **Zaman daralırsa:** Adım 5 ve Adım 9 atlanabilir; Adım 8-B demo olarak eğitmen ekranında gösterilir. Adım 4, 6, 7 ve 8-A atlanamaz.
- **Provadan (ENV-01, 2026-12-10):** Adım 2'deki "rollout bitti ama `{}`" durumu gerçekten yaşandı; öğrenci "limitler uygulanmadı" sanabilir, önce `oc get pods` yaptırın. Event mesajları Kubernetes 1.36'da `spec.containers{notes-api}:` önekiyle geliyor; ders notundaki ve runbook'lardaki öneksiz örneklerle karşılaştıran öğrenciye bunun yeni sürüm biçimi olduğunu söyleyin. 32 MiB `OOMKilled` için yetti (2 sn). Kota event'i her denemede tam Pod adıyla 10 saniyede 10 kez yazıldı. `oc adm top pods` izleme açıkken `developer` ile çalıştı.
- **`preStop` ek deneyi:** M07'de öğrencilere "geçişteki tek `000`'ın çözümü M08'de" dendi; köprü Adım 3'teki "Ek" bölümüdür. Zaman yoksa yalnızca prova tablosunu gösterin.
- **ENV-01 sınıfı:** 8-B'de bağlam değiştirilmez; yönetici komutları `oc --context=crc-admin … -n lab08-notes` biçimindedir. Öğrenci alışkanlıkla `oc config use-context crc-developer` yazarsa proje bağlamını kaybeder (o bağlamda ad alanı boştur); düzeltmesi `oc project lab08-notes`. Adım sonunda herkese `oc whoami` ve `oc project -q` yaptırın.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): ENV-01 yolu geçti (Adım 1–9, 8-B dahil; Adım 3 Ek deneyi; Challenge 3). Adım 2'nin Pod okuma komutları eski Pod'u gösterdiği için daha sonra yeniden çalıştırıldı. Ek bölümündeki izleme döngüsü provadaki döngünün sadeleştirilmiş hâlidir (provada her istek yazıldı). Adım 8-A (Sandbox), Challenge 1–2 ve Temizlik çalıştırılmadı (lab LAB-08-04'e devam etti). ENV-00 prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0 (Kubernetes 1.36), izleme açık, `developer`; 8-B'de `crc-admin` yalnızca `--context=` ile |
| Ürün sürümleri | `apps/v1` `Deployment`; `v1` `ResourceQuota`, `LimitRange` |
| Kanıt | Lab metnindeki "Gerçek çıktı" görüntüleri `images/LAB-08-03-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | `oc set probe` bayrakları (`--startup/--liveness/--readiness`, `--get-url`, zamanlama alanları, `--remove`) `openshift/oc` `release-4.22` kaynağından; `oc set resources` bayrakları `kubectl` 1.35 kaynağından; Sandbox `LimitRange` ve `compute-deploy` değerleri `host-operator` şablonundan; `FAULT_MODE` davranışı `notes-app` kaynak kodundan doğrulandı |
| Provada kapanan maddeler | 32 MiB limit `OOMKilled` üretti (2 sn, `Exit Code: 137`); `oc describe deployment` probe satırlarının biçimi; readiness, liveness, `BackOff` ve kota event metinleri; ENV-01 bağlam adları (`crc-admin`, `crc-developer`, `lab08-notes/api-crc-testing:6443/developer`); `crc-developer` bağlamında ad alanı boş; `oc adm top pods` izleme açıkken `developer` ile çalışıyor; `notes-api` image'ında `curl` var; Adım 5'te rollout `timed out` ile takıldı, eski Pod `200` vermeye devam etti; Adım 6'da 30 sn arayla yeniden başlatma ve 5. öldürmede `CrashLoopBackOff` |
| Provada farklı çıkan | Kota event'indeki Pod adı önek biçiminde (`"notes-api-…-"`) değil, tam ve rastgele ekli (`"notes-api-5595f4656f-ms5hr"`); her deneme ayrı event. Kubernetes 1.36 event mesajlarına `spec.containers{notes-api}:` öneki ekliyor. `crc-admin` bağlamının ad alanı boş değil, `default`. Rollout'un hemen ardından `{.items[0]}` eski Pod'u seçebilir. Metin, ders notu 5.5.2 ve ilgili örnekler bunlara göre düzeltildi |
| Açık engeller | Doğrulanmalı (ENV-00): Sandbox'taki gerçek `LimitRange` ve kota değerleri (Adım 1 ve 8-A örnekleri şablondan); `oc adm top pods`'un Sandbox'ta metrik döndürmesi. Challenge 1–2 çalıştırılmadı |

## Kaynaklar

- Uygulama sağlığı: `openshift/openshift-docs`, `enterprise-4.22`, `applications/application-health.adoc` — 2026-12-08
- `oc set probe`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/probe.go> — 2026-12-08
- `oc set resources`: <https://github.com/kubernetes/kubernetes/blob/release-1.35/staging/src/k8s.io/kubectl/pkg/cmd/set/set_resources.go> — 2026-12-08
- Kotalar: `applications/quotas/quotas-setting-per-project.adoc`; `LimitRange`: `nodes/clusters/nodes-cluster-limit-ranges.adoc` — 2026-12-08
- Sandbox şablonu: <https://github.com/codeready-toolchain/host-operator/blob/master/deploy/templates/nstemplatetiers/base1ns/ns_dev.yaml> — 2026-12-08
- `notes-app` hata anahtarları: [`applications/notes-app/README.md`](../../../applications/notes-app/README.md), bölüm 10
