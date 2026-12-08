# LAB-08-04 — Elle Ölçekleme ve HPA'ya Giriş

Bu labda `notes-api`'yi önce elle üç kopyaya çıkarır ve isteklerin kopyalar arasında dağıldığını, veritabanı sayesinde bütün kopyaların aynı notları gördüğünü doğrularsınız. Ardından bir yatay Pod otomatik ölçekleyici (HorizontalPodAutoscaler, HPA) oluşturur, cluster içinden yük üretir ve HPA'nın kopya sayısını kendiliğinden artırıp azalttığını izlersiniz.

| | |
|---|---|
| **Modül** | M08 — Uygulama Yapılandırması, Kalıcı Veri ve Temel Sorun Giderme |
| **Seviye** | Seviye 1 |
| **Süre** | ~25 dk |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox (HPA izni ve metrikler doğrulanmalı) · ENV-01 OpenShift Local (Bölüm B için izleme **açık** olmalı) |
| **Gerekli yetki** | developer (kendi projeniz). ENV-01'de izlemeyi açmak `crc` komutudur, cluster rolü gerekmez ama VM kaynağı ister |
| **Öğrenci başına ortam** | Kendi Sandbox projesi veya kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- `oc scale` ile bir Deployment'ı elle **ölçekleyebilecek**, durumsuz (stateless) bir API'nin neden rahatça ölçeklendiğini **açıklayabileceksiniz**.
- `oc autoscale` ile CPU hedefli bir HPA **oluşturabileceksiniz**.
- `oc get hpa` ve `oc describe hpa` çıktısını (hedef, şimdiki değer, koşullar, event'ler) **yorumlayabileceksiniz**.
- HPA'nın çalışması için gereken üç şartı (CPU isteği, metrik API'si, readiness) **sayabilecek** ve `<unknown>` durumunu **teşhis edebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Bölüm A (elle ölçekleme):** 7 dk · **Bölüm B (HPA):** 13 dk · **Temizlik:** 3 dk · Challenge (isteğe bağlı): 10 dk

## Ön Koşullar

- [ ] Ders notunun 5.6 bölümünü okudunuz.
- [ ] LAB-08-03 tamamlandı: `notes-api` veritabanına bağlı, probe'ları ve CPU isteği (`50m`) tanımlı, tek kopya, `FAULT_MODE` yok.
- [ ] **ENV-01 için (Bölüm B):** OpenShift Local'da cluster izleme açık. Açık değilse aşağıdaki "ENV-01: izlemeyi açmak" notunu ders **öncesinde** uygulayın; ders sırasında yapmayın (yeniden başlatma 10–20 dk sürer).
- [ ] Ön kontrol:

```bash
oc whoami
oc project -q
oc get deployment notes-api
oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].resources.requests}{"\n"}'
oc adm top pods
oc auth can-i create horizontalpodautoscalers.autoscaling
API_HOST=$(oc get route notes-api -o jsonpath='{.spec.host}')
CURL_OPTS=()
```

ENV-01'de `CURL_OPTS=()` yerine: `CURL_OPTS=(-k --resolve "$API_HOST:443:127.0.0.1")`.

**Açıklama:**

- `oc adm top pods`: Metrik API'sinin çalıştığını sınar. CPU ve bellek sütunları geliyorsa HPA'nın ihtiyaç duyduğu metrikler de vardır.
- `oc auth can-i create horizontalpodautoscalers.autoscaling`: Projenizde HPA oluşturma izniniz var mı? `yes` beklenir.

**Örnek çıktı:**

```text
NAME        READY   UP-TO-DATE   AVAILABLE   AGE
notes-api   1/1     1            1           2h
{"cpu":"50m","memory":"128Mi"}
NAME                         CPU(cores)   MEMORY(bytes)
notes-api-7d5c9b8f6-h8k3m    1m           72Mi
notes-db-7d4b9c6f85-w2n7c    3m           40Mi
yes
```

`oc adm top pods` `Metrics API not available` (veya benzeri) yazıyorsa Bölüm A'yı yapın; Bölüm B'de HPA'yı yine oluşturun ve `<unknown>` durumunu teşhis etmeyi öğrenin (Adım 4'teki not).

> **Not — ENV-01: izlemeyi açmak (ders öncesi, bir kez).** OpenShift Local'da izleme yığını varsayılan olarak kapalıdır; HPA'nın kullandığı metrik sunucusu da bu yığının parçasıdır. Açmak için VM'de:
>
> ```bash
> crc config set enable-cluster-monitoring true
> crc config get memory
> crc stop
> crc start
> ```
>
> **Açıklama:** `crc config set enable-cluster-monitoring true` izleme yığınını açık işaretler; değişiklik bir sonraki `crc start`'ta uygulanır. `crc config get memory` OpenShift Local'a ayrılan belleği gösterir: OpenShift Local belgeleri izleme için en az 14336 MiB önerir (kursun GCP kurulum rehberi 24576 MiB ayarlar). `crc stop` ve `crc start` cluster'ı yeniden başlatır; açılış ve izleme bileşenlerinin hazır olması 10–20 dk sürebilir.
>
> **Uyarı:** OpenShift Local belgelerine göre izleme bir kez açıldıktan sonra kapatılamaz; geri dönmek için instance'ı silip (`crc delete`) yeniden kurmanız gerekir. İzleme yığını kayda değer bellek ve CPU kullanır. Kurs boyunca açık kalması planlanmıştır (Seviye 2 izleme modülleri de kullanır).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | Kubernetes'in `edit` ve `admin` rolleri HPA oluşturma iznini, izleme yığını da metrik okuma iznini içerir (kaynaktan doğrulandı); Sandbox'ta metrik API'sinin gerçekten yanıt verdiği canlı doğrulanmalı. `maxReplicas: 3` kotaya sığar. Yük Pod'u `LimitRange`'ten varsayılan istek/limit alır. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Bölüm B için izleme açık olmalı (yukarıdaki not). Tek node: üç kopya aynı node'a yerleşir. Adımlar GCP VM'de prova edilecek. |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | İzleme açıkken bellek ihtiyacı artar; 16 GB RAM'li bir dizüstünde Bölüm B zorlayabilir. |

## Senaryo

Notlar uygulaması bir eğitim günü boyunca yoğun kullanılacak. Ekip önce "üç kopyaya çıkalım" diyor; sonra sabah ve öğle saatlerindeki iniş çıkışlar için kopya sayısını elle ayarlamak yerine OpenShift'in yük arttıkça kopya eklemesini, yük bitince azaltmasını istiyor. Siz önce elle ölçeklemenin sonucunu doğrulayacak, sonra HPA'yı kurup kontrollü bir yükle davranışını göreceksiniz.

---

## Adımlar

### Bölüm A — Elle ölçekleme

#### Adım 1 — Üç kopyaya çıkın

```bash
oc scale deployment/notes-api --replicas=3
oc rollout status deployment/notes-api --timeout=180s
oc get pods -l deployment=notes-api -o wide
```

**Açıklama:**

- `oc scale deployment/notes-api --replicas=3`: Deployment'ın istenen kopya sayısını 3 yapar. Pod şablonu değişmediği için yeni bir revizyon oluşmaz (`oc rollout history` aynı kalır); ReplicaSet yalnızca iki Pod daha oluşturur.
- `oc rollout status`: Üç Pod'un da hazır olmasını bekler.
- `-o wide`: Pod'ların IP adreslerini ve yerleştikleri node'u da gösterir.

**Örnek çıktı:**

```text
deployment.apps/notes-api scaled
Waiting for deployment "notes-api" rollout to finish: 1 of 3 updated replicas are available...
Waiting for deployment "notes-api" rollout to finish: 2 of 3 updated replicas are available...
deployment "notes-api" successfully rolled out
NAME                         READY   STATUS    RESTARTS   AGE   IP            NODE   ...
notes-api-7d5c9b8f6-h8k3m    1/1     Running   0          40m   10.217.0.71   crc    ...
notes-api-7d5c9b8f6-m4x9z    1/1     Running   0          20s   10.217.0.88   crc    ...
notes-api-7d5c9b8f6-t7q2c    1/1     Running   0          20s   10.217.0.89   crc    ...
```

**Doğrulama:** Üç Pod `1/1 Running`. ENV-01'de hepsi tek node'da (`crc`); Sandbox'ta farklı node'lara dağılabilirler.

#### Adım 2 — İstekler kopyalar arasında dağılıyor mu?

```bash
for i in $(seq 1 9); do
  curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/version" | grep -o '"hostname": *"[^"]*"'
done | sort | uniq -c
```

**Açıklama:**

- `for i in $(seq 1 9); do … done`: Aynı isteği 9 kez gönderir.
- `/api/version` yanıtındaki `hostname` alanı, yanıtı veren Pod'un adıdır (container'ın host adı Pod adıdır).
- `grep -o '"hostname": *"[^"]*"'`: Yanıttan yalnızca `hostname` alanını keser.
- `sort | uniq -c`: Aynı satırları sayar; her Pod'un kaç isteğe yanıt verdiğini gösterir.

**Örnek çıktı:**

```text
      3 "hostname": "notes-api-7d5c9b8f6-h8k3m"
      4 "hostname": "notes-api-7d5c9b8f6-m4x9z"
      2 "hostname": "notes-api-7d5c9b8f6-t7q2c"
```

**Yorum:** İstekler birden çok Pod'a dağıldı. Sayılar her denemede değişir; router'ın dağıtım algoritması ve bağlantı yeniden kullanımı bunu etkiler. `curl` çerez saklamadığı için her istek bağımsızdır. Tarayıcı ise router'ın koyduğu oturum çerezini geri gönderdiği için genellikle hep aynı Pod'a gider (M07, Route ve oturum yapışkanlığı).

> **Not:** Hepsi tek bir Pod'dan geliyorsa birkaç kez daha deneyin. Yine değişmiyorsa `oc describe endpointslice -l kubernetes.io/service-name=notes-api` ile üç adresin de listede **ve** hazır (`Conditions: Ready: true`) olduğunu kontrol edin. Hazır olmayan bir Pod'un adresi de listede görünür ama `Ready: false` taşır ve trafik almaz (LAB-08-03 Adım 4).

#### Adım 3 — Bütün kopyalar aynı veriyi görüyor

```bash
curl "${CURL_OPTS[@]}" -s -X POST -H 'Content-Type: application/json' -d '{"text":"uc kopya ayni veriyi gorur"}' "https://$API_HOST/api/notes"; echo
for i in $(seq 1 6); do
  curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/notes" | grep -c 'uc kopya ayni veriyi gorur'
done
```

**Açıklama:** Bir not ekler (hangi Pod'a gittiği önemli değil), sonra 6 kez listeyi ister; `grep -c` her yanıtta notun geçip geçmediğini sayar (1 veya 0).

**Örnek çıktı:**

```text
{"id": 7, "text": "uc kopya ayni veriyi gorur", "created_at": "2026-12-08T09:12:44+00:00"}
1
1
1
1
1
1
```

**Yorum:** Hangi Pod yanıtlarsa yanıtlasın not orada: durum (state) API Pod'larında değil, veritabanında. LAB-08-02'den önceki bellek içi depoyla aynı deneyi yapsaydınız yanıtların bir kısmında not olmazdı. API'yi ölçeklemeyi mümkün kılan budur.

> **Uyarı:** Aynı şeyi `notes-db` için **yapmayın**. `oc scale deployment/notes-db --replicas=2` iki PostgreSQL sürecini aynı RWO volume'e yazdırmaya çalışır ve veri bozulmasına yol açabilir (ders notu 5.3.3). Veritabanı ölçekleme başka araçların işidir (M32, M34).

#### Adım 4 — Tek kopyaya dönün

```bash
oc scale deployment/notes-api --replicas=1
oc get pods -l deployment=notes-api
```

**Doğrulama:** Kısa süre sonra tek Pod kalır; iki Pod `Terminating` görünüp kaybolur.

### Bölüm B — HPA

#### Adım 5 — HPA'yı oluşturun

```bash
oc autoscale deployment/notes-api --min=1 --max=3 --cpu=50%
oc get hpa notes-api
oc get hpa notes-api -o yaml | sed -n '/^spec:/,/^status:/p'
```

**Açıklama:**

- `oc autoscale deployment/notes-api`: `notes-api` Deployment'ı için `notes-api` adlı bir `autoscaling/v2` `HorizontalPodAutoscaler` oluşturur.
- `--min=1 --max=3`: Kopya sayısı 1 ile 3 arasında kalır. Üst sınırı kotanıza ve node kapasitesine göre seçersiniz.
- `--cpu=50%`: Hedef, Pod'ların ortalama CPU kullanımının **CPU isteğinin %50'si** olmasıdır. `notes-api`'nin isteği `50m` olduğu için hedef ortalama `25m`'dir.
- Son komut, oluşan nesnenin `spec` bölümünü gösterir; ders notu 5.6'daki YAML ile karşılaştırın.

> **Not:** Eski belgelerde ve OpenShift 4.22 belgelerinin örneklerinde `--cpu-percent=50` biçimini görürsünüz. Bu bayrak hâlâ çalışır ama kullanımdan kalkmıştır (deprecated) ve bir uyarı yazar. Yeni biçim `--cpu=50%`'dir.

**Örnek çıktı:**

```text
horizontalpodautoscaler.autoscaling/notes-api autoscaled
NAME        REFERENCE              TARGETS              MINPODS   MAXPODS   REPLICAS   AGE
notes-api   Deployment/notes-api   cpu: <unknown>/50%   1         3         0          3s
spec:
  maxReplicas: 3
  metrics:
  - resource:
      name: cpu
      target:
        averageUtilization: 50
        type: Utilization
    type: Resource
  minReplicas: 1
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: notes-api
```

Bir dakika bekleyip tekrar bakın:

```bash
oc get hpa notes-api
oc describe hpa notes-api
```

**Örnek çıktı (`oc describe hpa`, kısaltılmış):**

```text
Reference:                                             Deployment/notes-api
Metrics:                                               ( current / target )
  resource cpu on pods  (as a percentage of request):  2% (1m) / 50%
Min replicas:                                          1
Max replicas:                                          3
Deployment pods:                                       1 current / 1 desired
Conditions:
  Type            Status  Reason            Message
  ----            ------  ------            -------
  AbleToScale     True    ReadyForNewScale  recommended size matches current size
  ScalingActive   True    ValidMetricFound  the HPA was able to successfully calculate a replica count from cpu resource utilization (percentage of request)
  ScalingLimited  False   DesiredWithinRange  the desired count is within the acceptable range
```

**Okuma:** `2% (1m) / 50%`: şimdiki ortalama kullanım isteğin %2'si (1 milicore), hedef %50. `ScalingActive True` HPA'nın metrik alabildiğini söyler; en önemli satır budur.

> **Not — `<unknown>` geçmiyorsa:** `oc describe hpa notes-api`'nin `Conditions` ve `Events` bölümüne bakın. `ScalingActive False` ve `FailedGetResourceMetric` / `unable to get metrics for resource cpu` benzeri bir ifade, metrik API'sinin olmadığını (ENV-01'de izleme kapalı) gösterir. `missing request for cpu` benzeri bir ifade ise Pod'larda CPU isteği olmadığını gösterir (`oc set resources`, LAB-08-03 Adım 2). Bu durumda Adım 6–7'yi okuyarak geçin ve Adım 9'daki temizliği yapın.

#### Adım 6 — Yük üretin

İkinci bir terminalde (ENV-01'de ikinci SSH oturumu) HPA'yı ve Pod'ları izleyin:

```bash
oc get hpa notes-api -w
```

İlk terminalde cluster içinden yük üreten bir Pod başlatın:

```bash
oc run m08-load --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --restart=Never --labels=app=m08-load --command -- sh -c 'while true; do curl -s -o /dev/null http://notes-api:8080/api/notes; done'
oc get pod m08-load
```

**Açıklama:**

- `oc run m08-load`: Tek bir Pod oluşturur (Deployment değil).
- `--image=registry.k8s.io/e2e-test-images/agnhost:2.68.0`: Kubernetes projesinin test araçları image'ı; içinde `sh` ve `curl` vardır. Belirli bir tag kullanıldığı için her öğrenci aynı image'ı çeker.
- `--restart=Never`: Süreç biterse yeniden başlatılmaz (`restartPolicy: Never`).
- `--labels=app=m08-load`: Temizlikte bulmayı kolaylaştıran etiket.
- `--command -- sh -c '…'`: Image'ın varsayılan giriş noktası yerine bu komutu çalıştırır. Komut, `notes-api` Service'ine (`http://notes-api:8080`) durmadan istek gönderen sonsuz bir döngüdür. Route'u değil Service'i kullanır: yük cluster içinde kalır, sizin internet bağlantınızdan geçmez.

**Örnek çıktı:**

```text
pod/m08-load created
NAME       READY   STATUS    RESTARTS   AGE
m08-load   1/1     Running   0          8s
```

> **Uyarı:** Bu Pod siz silene kadar yük üretir. Lab bitince mutlaka silin (Adım 8). Paylaşımlı bir cluster'da başkasının uygulamasına yük göndermeyin; yalnızca kendi projenizdeki Service adını kullanın.

#### Adım 7 — HPA'nın tepkisini izleyin

İkinci terminaldeki izlemeyi 2–4 dakika gözleyin.

**Örnek çıktı (ikinci terminal):**

```text
NAME        REFERENCE              TARGETS        MINPODS   MAXPODS   REPLICAS   AGE
notes-api   Deployment/notes-api   cpu: 2%/50%    1         3         1          3m
notes-api   Deployment/notes-api   cpu: 186%/50%  1         3         1          4m
notes-api   Deployment/notes-api   cpu: 186%/50%  1         3         3          4m
notes-api   Deployment/notes-api   cpu: 71%/50%   1         3         3          5m
```

Ardından ilk terminalde:

```bash
oc get pods -l deployment=notes-api
oc describe hpa notes-api | sed -n '/Events:/,$p'
oc adm top pods
```

**Örnek çıktı (Events):**

```text
  Normal  SuccessfulRescale  70s  horizontal-pod-autoscaler  New size: 3; reason: cpu resource utilization (percentage of request) above target
```

**Yorum:** Kullanım hedefin çok üstüne çıktığı için HPA kopya sayısını artırdı; formüle göre (ders notu 5.6) istenen sayı 3'ü aştığından `maxReplicas` sınırında durdu (`ScalingLimited True` olabilir). Yük üç Pod'a bölününce ortalama düştü ama hâlâ hedefin üstünde olabilir; bu durumda HPA daha fazlasını isterdi ama sınır izin vermez. Sayılar ortama göre değişir; yükünüz hedefi aşmıyorsa Challenge 1'e bakın.

**HPA varken elle ölçekleme:** Şimdi kopya sayısını elle değiştirmeyi deneyin:

```bash
oc scale deployment/notes-api --replicas=1
sleep 30
oc get deployment notes-api
```

**Örnek çıktı:**

```text
deployment.apps/notes-api scaled
NAME        READY   UP-TO-DATE   AVAILABLE   AGE
notes-api   3/3     3            3           3h
```

**Yorum:** Komut hata vermedi ama HPA birkaç saniye içinde sayıyı yeniden kendi hesapladığı değere getirdi. HPA'nın yönettiği bir Deployment'ta kopya sayısının sahibi HPA'dır; değiştirmek için HPA'nın `--min/--max` değerlerini değiştirirsiniz.

#### Adım 8 — Yükü durdurun ve ölçek küçültmeyi gözleyin

```bash
oc delete pod m08-load
```

İkinci terminaldeki izlemeye dönün. Kullanım hızla düşer ama kopya sayısı hemen azalmaz.

**Örnek çıktı (ikinci terminal):**

```text
notes-api   Deployment/notes-api   cpu: 2%/50%    1         3         3          7m
notes-api   Deployment/notes-api   cpu: 2%/50%    1         3         3          10m
notes-api   Deployment/notes-api   cpu: 2%/50%    1         3         1          12m
```

**Yorum:** HPA, ölçek küçültmeden önce varsayılan olarak 5 dakikalık bir dengeleme penceresi (stabilization window) bekler; bu sürede önerilen en yüksek değeri uygular. Kısa bir yük düşüşünde Pod'ları kapatıp hemen yeniden açmamak içindir. Beklemek istemiyorsanız Adım 9'a geçebilirsiniz; izlemeyi `Ctrl+C` ile durdurun.

#### Adım 9 — HPA'yı kaldırın

```bash
oc delete hpa notes-api
oc scale deployment/notes-api --replicas=1
oc get hpa
oc get pods
```

**Açıklama:** HPA silindiğinde Deployment'ın kopya sayısı kendiliğinden değişmez; son değerde kalır. Bu yüzden `oc scale` ile kopya sayısını elle 1'e döndürürsünüz.

**Doğrulama:** `No resources found` (HPA yok); `notes-api` tek Pod, `m08-load` yok.

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| Elle ölçekleme | Adım 1–2 | Üç Pod `1/1`; yanıtlar birden çok `hostname`'den geldi |
| Ortak veri | Adım 3 | Her yanıtta yeni not var (`1`) |
| HPA metrik alıyor | `oc describe hpa notes-api` (Adım 5) | `ScalingActive True`; `TARGETS` sayısal |
| Ölçek büyütme | Adım 7 | `REPLICAS` 1'den büyük; `SuccessfulRescale` event'i |
| HPA'nın sahipliği | Adım 7 | Elle `oc scale` geri alındı |
| Son durum | `oc get hpa`; `oc get pods` | HPA yok; tek `notes-api` Pod'u; `m08-load` yok |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `TARGETS` hep `cpu: <unknown>/50%` | Metrik API'si yok (ENV-01'de izleme kapalı) veya HPA çok yeni | `oc adm top pods`; `oc describe hpa` → `Conditions`; ENV-01'de izlemeyi ders öncesi açın |
| `oc describe hpa`: `missing request for cpu` | Pod'larda CPU isteği yok | `oc set resources deployment/notes-api --requests=cpu=50m,memory=128Mi` |
| `oc autoscale`: `unknown flag: --cpu` | Eski bir `oc` | `oc version --client`; 4.22 istemcisini kurun veya geçici olarak `--cpu-percent=50` |
| `Error from server (AlreadyExists)` | HPA zaten var (önceki deneme) | `oc delete hpa notes-api` ve tekrar |
| `m08-load` `ImagePullBackOff` | Registry'ye erişim yok veya tag yanlış | `oc describe pod m08-load`; tag'i kontrol edin (RB-019) |
| `m08-load` `Running` ama kullanım artmıyor | `notes-api` Service adı yanlış yazıldı, `curl` hata veriyor | `oc logs m08-load` (boş olmalı); `oc exec m08-load -- curl -s http://notes-api:8080/healthz` |
| Kullanım artıyor ama `REPLICAS` 1'de kalıyor | Hedefin altında veya kota yeni Pod'a izin vermiyor | `oc describe hpa` → `Events`; `oc describe rs` → `exceeded quota` |
| Yük durdu, Pod'lar azalmıyor | 5 dakikalık dengeleme penceresi | Bekleyin veya HPA'yı silip elle ölçekleyin |
| Adım 2'de hep aynı Pod yanıt veriyor | Çerez veya bağlantı yeniden kullanımı; Pod'lar henüz hazır değil | `oc get pods`; birkaç kez daha deneyin |

## Temizlik

Adım 9'u yaptıysanız HPA ve yük Pod'u zaten silindi. Emin olmak için:

```bash
oc delete pod -l app=m08-load --ignore-not-found
oc delete hpa notes-api --ignore-not-found
oc scale deployment/notes-api --replicas=1
```

**Açıklama:** `--ignore-not-found`, nesne yoksa hata vermeden geçer; komutları her durumda güvenle çalıştırabilirsiniz.

> **LAB-08-05'e devam edecekseniz** başka bir şey silmeyin: LAB-08-05 elle kurduğunuz nesneleri kendi adımlarıyla temizler. Modülü burada bırakıyorsanız LAB-08-02 ve LAB-08-01'in Temizlik bölümlerini sırayla uygulayın.

**Temizliği doğrulama:** `oc get hpa,pods` → HPA yok, `m08-load` yok, tek `notes-api` ve tek `notes-db` Pod'u.

**ENV-01 notu:** İzleme açık kalır (kapatılamaz). VM'i kullanmadığınızda `crc stop` ve GCP VM'ini durdurmak kaynak tüketimini ve maliyeti düşürür (ENV-01 rehberi).

## Challenge

1. **Yükü ayarlayın:** Yükünüz HPA'yı tetiklemediyse (veya çok kolay tetiklediyse) yük Pod'unun sayısını değiştirin: aynı `oc run` komutunu `m08-load-2` adıyla ve aynı etiketle tekrar çalıştırın. Kaç yük Pod'unda HPA 2'ye, kaçında 3'e çıkıyor? Sonuçları ortamınızla birlikte `field-notes.md`'ye yazın.
2. **Bildirimsel HPA:** HPA'yı `oc autoscale` yerine bir YAML dosyasıyla oluşturun: `minReplicas: 1`, `maxReplicas: 2`, CPU hedefi `%70` ve ölçek küçültme dengeleme penceresi 60 saniye (`spec.behavior.scaleDown.stabilizationWindowSeconds`). Önce `oc apply --dry-run=server -f …` ile doğrulayın. Yükü durdurduktan sonra küçülme ne kadar sürüyor?
3. **Bellek hedefi:** `oc autoscale … --memory=…` ile bellek hedefli bir HPA neden bu uygulama için kötü bir fikir olabilir? (İpucu: yük bitince Python sürecinin bellek kullanımı ne olur?)

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Ön kontrol 2 dk, Bölüm A 7 dk, Adım 5 4 dk, Adım 6–7 6 dk (bekleme dahil), Adım 8–9 3 dk. Ölçek küçültmeyi beklemeyin; 5 dakikalık pencereyi anlatıp HPA'yı silin.
- **Ön hazırlık (ENV-01 sınıfı):** İzlemenin her öğrencinin VM'inde **ders öncesi** açılmış olması şarttır; aksi halde Bölüm B yalnızca `<unknown>` teşhisi olarak yapılır. Bunu ders öncesi kontrol listesine koyun (`instructor/notes.md`). İzleme açık VM'lerde bellek baskısı nedeniyle cluster yavaşlayabilir.
- **Sandbox sınıfı:** HPA izni ve metrikler doğrulanana kadar Bölüm B'yi önce kendiniz deneyin. Yük Pod'u `registry.k8s.io`'dan çekilir; kurum ağı bunu engelliyorsa önceden test edin.
- **En çok takılınan yer:** HPA'nın hemen tepki vermemesi ("bozuldu mu?"). Metrik toplama ve HPA döngüsü toplamda bir iki dakika sürer; ikinci terminalde `-w` ile izlemek sabrı kolaylaştırır.
- **Vurgulanacak noktalar:** (1) Hedef yüzde, **isteğin** yüzdesidir; istek yoksa HPA çalışmaz. (2) Ölçeklemeyi mümkün kılan durumun dışarıda (veritabanında) olmasıdır. (3) HPA'nın yönettiği Deployment'ta `oc scale` anlamsızdır. (4) Veritabanı HPA ile ölçeklenmez.
- **Sınıfa sorular:** "CPU isteğini 50m yerine 500m yapsaydık, aynı yükte HPA ne yapardı?" (Kullanım yüzdesi onda birine düşer, muhtemelen ölçeklemezdi.) "`maxReplicas`'ı 50 yapsaydık Sandbox'ta ne olurdu?" (Kota ve Pod sayısı sınırı.)
- **Zaman daralırsa:** Adım 3 ve Adım 7'nin elle ölçekleme denemesi atlanabilir; Bölüm B eğitmen ekranında demo olarak yapılabilir.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: ENV-00 ve ENV-01, OpenShift Local 2.64.0 / OpenShift 4.22.14, izleme açık) |
| Ürün sürümleri | `autoscaling/v2` `HorizontalPodAutoscaler`; `apps/v1` `Deployment`; `oc` 4.22 (`kubectl` 1.35); `registry.k8s.io/e2e-test-images/agnhost:2.68.0` |
| Kanıt | — (`evidence/LAB-08-04/` henüz yok) |
| Statik kontrol | `oc autoscale` bayrakları (`--cpu`, `--memory`, `--cpu-percent` deprecated, `autoscaling/v2`) `kubectl` 1.35 kaynağından; ENV-01 izleme açma komutu ve bellek önerisi `crc-org/docs` kaynağından; metrik sunucusunun CMO tarafından yönetildiği `cluster-monitoring-operator` `release-4.22` kaynağından doğrulandı |
| Açık engeller | Bütün çıktılar örnektir. Doğrulanmalı: Sandbox'ta HPA oluşturma izni ve metrik API'si; tek `curl` döngüsünün HPA'yı tetiklemeye yetmesi; `oc describe hpa` koşul ve event metinleri; router'ın dağıtım davranışı (Adım 2); ENV-01'de izleme açıkken 24576 MiB'ın yeterliliği; agnhost image'ının Sandbox'ta rastgele UID ile `curl` çalıştırması |

## Kaynaklar

- Pod'ları otomatik ölçekleme: `openshift/openshift-docs`, `enterprise-4.22`, `nodes/pods/nodes-pods-autoscaling.adoc` — 2026-12-08
- `kubectl autoscale` (`--cpu`, `--memory`, `--cpu-percent`): <https://github.com/kubernetes/kubernetes/blob/release-1.35/staging/src/k8s.io/kubectl/pkg/cmd/autoscale/autoscale.go> — 2026-12-08
- HPA algoritması ve dengeleme penceresi: <https://kubernetes.io/docs/concepts/workloads/autoscaling/horizontal-pod-autoscale/> — 2026-12-08
- OpenShift Local izleme: <https://github.com/crc-org/docs> (`administrative-tasks` / izlemeyi açma bölümü) — 2026-12-08
- agnhost image'ı: <https://github.com/kubernetes/kubernetes/tree/master/test/images/agnhost> — 2026-12-08
