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
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | `LimitRange` ve kota yok. Adım 8-B'de kotayı `kubeadmin` ekler ve siler. `oc adm top` izleme kapalıyken çalışmaz. Adımlar GCP VM'de prova edilecek. |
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
```

**Açıklama:**

- İlk iki komut **Deployment şablonundaki** probe ve kaynak tanımını gösterir; ikisi de boş olmalı (`oc new-app` bunları yazmaz). M07 LAB-07-05'te eklediğiniz readiness probe'u (`/readyz`, 2 sn) duruyorsa ilk satırda onu görürsünüz; Adım 3 onu yeni değerlerle değiştirir.
- Üçüncü komut **çalışan Pod'daki** kaynak tanımını gösterir. `-l deployment=notes-api`, `oc new-app`'in Pod'lara koyduğu etikettir.
- `oc describe limitrange` ve `oc describe quota`: projedeki varsayılanlar ve sınırlar.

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
```

**Yorum:** Deployment'ta kaynak tanımı yok ama Pod'da var: değerleri `LimitRange` yazdı. Kotadaki `Used` sütununu hesapla doğrulayabilirsiniz: `notes-api` (LimitRange'den istek 10m/64Mi, limit 1 CPU/1000Mi) + `notes-db` (manifest'ten istek 100m/256Mi, limit 1 CPU/512Mi) = istek 110m/320Mi, limit 2 CPU/1512Mi. Projenizde çalışan başka iş yükleri varsa sayılar daha büyük olur. ENV-01'de üçüncü komut `{}` döner (`LimitRange` yok; Pod'un hiç isteği ve limiti yok, QoS sınıfı `BestEffort`) ve son iki komut `No resources found` yazar.

**Doğrulama:** Kendi ortamınızdaki varsayılan istek/limit ve kota değerlerini `field-notes.md`'ye yazın.

### Adım 2 — İstek ve limitleri bilinçli olarak tanımlayın

```bash
oc set resources deployment/notes-api --requests=cpu=50m,memory=128Mi --limits=cpu=500m,memory=256Mi
oc rollout status deployment/notes-api --timeout=180s
oc get pod -l deployment=notes-api -o jsonpath='{.items[0].spec.containers[0].resources}{"\n"}'
oc get pod -l deployment=notes-api -o jsonpath='{.items[0].status.qosClass}{"\n"}'
```

**Açıklama:** `oc set resources` istek ve limitleri Deployment şablonuna yazar (rollout başlar). Değerler reponun `notes-api` manifest'iyle aynıdır. Son komut Pod'un hizmet kalitesi sınıfını (QoS) gösterir: istek < limit olduğu için `Burstable`.

**Örnek çıktı:**

```text
deployment.apps/notes-api resource requirements updated
deployment "notes-api" successfully rolled out
{"limits":{"cpu":"500m","memory":"256Mi"},"requests":{"cpu":"50m","memory":"128Mi"}}
Burstable
```

**Doğrulama:** Pod'daki değerler artık sizin yazdığınız değerler; `LimitRange` varsayılanları devre dışı kaldı.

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

**Örnek çıktı (son komut):**

```text
    Liveness:     http-get http://:8080/healthz delay=0s timeout=2s period=10s #success=1 #failure=3
    Readiness:    http-get http://:8080/readyz delay=0s timeout=5s period=5s #success=1 #failure=3
    Startup:      http-get http://:8080/healthz delay=0s timeout=1s period=2s #success=1 #failure=30
```

**Doğrulama:** Üç probe tanımlı; `oc get pods -l deployment=notes-api` → `1/1 Running`, `RESTARTS` 0.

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

**Örnek çıktı (ikinci terminal):**

```text
NAME                         READY   STATUS    RESTARTS   AGE
notes-api-7b9c6d5f8-k2m4p    1/1     Running   0          3m
notes-api-7b9c6d5f8-k2m4p    0/1     Running   0          3m
```

**Örnek çıktı (ilk terminal):**

```text
deployment.apps/notes-db scaled
10.217.0.84	ready=false
503
  Warning  Unhealthy  12s (x4 over 27s)  kubelet  Readiness probe failed: HTTP probe failed with statuscode: 503
```

**Yorum:** Pod `Running` ama `0/1`. Pod'un adresi EndpointSlice'ta duruyor ama `ready=false`; Service ve router ona trafik göndermiyor, Route `503 Application is not available` döndürüyor (M07'deki sayfa; router'ın gönderecek hazır Pod'u yok). `RESTARTS` **artmıyor**: liveness `/healthz`'e baktığı için API yeniden başlatılmıyor. Bu doğru tasarımdır: API'nin kendisi sağlam, sorun yalnızca bağımlılığındadır.

Veritabanını geri açın:

```bash
oc scale deployment/notes-db --replicas=1
oc rollout status deployment/notes-db --timeout=180s
sleep 15
curl "${CURL_OPTS[@]}" -s -o /dev/null -w '%{http_code}\n' "https://$API_HOST/api/version"
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/notes"; echo
```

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

**Örnek çıktı:**

```text
deployment.apps/notes-api updated
Waiting for deployment "notes-api" rollout to finish: 1 old replicas are pending termination...
error: timed out waiting for the condition
NAME                         READY   STATUS    RESTARTS   AGE
notes-api-7b9c6d5f8-k2m4p    1/1     Running   0          8m
notes-api-5c8d7f6b9-zq7rn    0/1     Running   0          62s
200
```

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

**Örnek çıktı:**

```text
NAME                         READY   STATUS             RESTARTS      AGE
notes-api-6f9b8c7d5-p4x2w    1/1     Running            0             25s
notes-api-6f9b8c7d5-p4x2w    1/1     Running            1 (2s ago)    52s
notes-api-6f9b8c7d5-p4x2w    1/1     Running            2 (1s ago)    84s
notes-api-6f9b8c7d5-p4x2w    0/1     CrashLoopBackOff   3 (1s ago)    2m
```

Nedeni event'lerde bulun:

```bash
oc describe pod -l deployment=notes-api | sed -n '/Events:/,$p'
oc logs deployment/notes-api --tail=5
```

**Örnek çıktı (Events bölümünden):**

```text
  Warning  Unhealthy  10s (x9 over 2m)  kubelet  Liveness probe failed: HTTP probe failed with statuscode: 404
  Normal   Killing    10s (x3 over 1m)  kubelet  Container notes-api failed liveness probe, will be restarted
  Warning  BackOff    5s                kubelet  Back-off restarting failed container notes-api in pod notes-api-6f9b8c7d5-p4x2w
```

**Yorum:** Uygulama logunda hata yok; container sağlıklıydı. Onu öldüren kubelet'tir ve nedenini yalnızca event'ler söyler. Pod readiness'ı geçtiği için rollout tamamlanmış ve eski Pod kapanmıştır; trafik yeniden başlatmalar sırasında kesilir. `CrashLoopBackOff` bir **belirtidir**; neden burada probe'dur.

Düzeltin:

```bash
oc set probe deployment/notes-api --liveness --get-url=http://:8080/healthz --period-seconds=10 --timeout-seconds=2 --failure-threshold=3
oc rollout status deployment/notes-api --timeout=180s
oc get pods -l deployment=notes-api
```

**Doğrulama:** Yeni Pod `1/1 Running`, `RESTARTS` 0 ve iki dakika sonra hâlâ 0.

### Adım 7 — Bellek limiti: `OOMKilled`

```bash
oc set resources deployment/notes-api --requests=memory=32Mi --limits=memory=32Mi
oc get pods -l deployment=notes-api -w
```

**Açıklama:** Bellek limitini 32 MiB'a düşürür (istek limitten büyük olamayacağı için isteği de düşürürsünüz). gunicorn ve iki işçi süreci bu sınıra sığmaz; çekirdek süreci öldürür. Birkaç yeniden başlatma görünce `Ctrl+C`.

**Örnek çıktı:**

```text
NAME                         READY   STATUS             RESTARTS      AGE
notes-api-7d5c9b8f6-h8k3m    1/1     Running            0             5m
notes-api-5b7f6c9d8-r2t6v    0/1     OOMKilled          0             4s
notes-api-5b7f6c9d8-r2t6v    0/1     CrashLoopBackOff   1 (2s ago)    9s
```

```bash
NEW_POD=$(oc get pods -l deployment=notes-api --sort-by=.metadata.creationTimestamp -o jsonpath='{.items[-1:].metadata.name}')
oc describe pod "$NEW_POD" | sed -n '/Last State/,/Restart Count/p'
oc logs "$NEW_POD" --previous --tail=5
```

**Açıklama:** `--sort-by=.metadata.creationTimestamp` Pod'ları oluşturulma zamanına göre sıralar; `{.items[-1:]…}` en yenisini, yani bozuk Pod'u seçer.

**Örnek çıktı:**

```text
    Last State:     Terminated
      Reason:       OOMKilled
      Exit Code:    137
      Started:      Tue, 08 Dec 2026 11:48:02 +0300
      Finished:     Tue, 08 Dec 2026 11:48:03 +0300
    Ready:          False
    Restart Count:  2
[2026-12-08 08:48:02 +0000] [1] [INFO] Starting gunicorn 27.0.1
```

**Yorum:** `Reason: OOMKilled`, `Exit Code: 137` (128 + 9, SIGKILL). Log, sürecin bir anda kesildiğini gösterir: uygulama "bellek doldu" diye bir şey yazmaya fırsat bulamaz. Bu yüzden `OOMKilled` kolayca "uygulama hatası" sanılır; kanıt `oc describe`'dadır. Eski Pod (readiness sayesinde) trafiği taşımaya devam ediyor.

> **Not:** 32 MiB ile süreç ölmüyorsa (image ve sürüme bağlı; doğrulanmalı) değeri `24Mi` yapıp tekrar deneyin ve gerçek değeri `field-notes.md`'ye yazın. Çok düşük bir değerde (yaklaşık 12 MiB altı) container hiç oluşturulamayabilir ve farklı bir hata görürsünüz.

Geri alın:

```bash
oc rollout undo deployment/notes-api
oc rollout status deployment/notes-api --timeout=180s
oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].resources}{"\n"}'
```

**Doğrulama:** Kaynaklar yeniden `128Mi`/`256Mi`; tek Pod `1/1`.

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
  Warning  FailedCreate  15s (x4 over 25s)  replicaset-controller  Error creating: pods "notes-api-6d9f8b7c5-" is forbidden: exceeded quota: compute-deploy, requested: requests.cpu=4, used: requests.cpu=230m, limited: requests.cpu=3
```

**Okuma (ders notu 5.5.2):** kota `compute-deploy`, kalem `requests.cpu`, istenen `4`, kullanılan `230m`, sınır `3`. Geri alın:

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
- `oc --context=crc-admin …`: Komutu, etkin bağlamı **değiştirmeden** yalnızca bu bir komut için `crc-admin` bağlamıyla çalıştırır. `-n lab08-notes` zorunludur, çünkü `crc-admin` bağlamında varsayılan proje tanımlı değildir.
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

**Doğrulama (8-A ve 8-B):** Event'teki dört bilgiyi (kota adı, kalem, istenen, sınır) okudunuz; `oc rollout undo` sonrası tek Pod `1/1` ve CPU isteği yeniden `50m`.

### Adım 9 — (İsteğe bağlı) Kaynak kullanımını gözleyin

```bash
oc adm top pods
```

**Açıklama:** Pod'ların anlık CPU ve bellek kullanımı. `notes-api`'nin gerçek bellek kullanımını Adım 2'deki istek (`128Mi`) ve limitle (`256Mi`) karşılaştırın. ENV-01'de izleme kapalıyken `error: Metrics API not available` benzeri bir hata alırsınız (LAB-08-04'ün ön koşulu). Sandbox'ta izin sorunu beklenmez: izleme yığını metrik okuma iznini `view`, `edit` ve `admin` rollerine ekler (kaynaktan doğrulandı); metriklerin Sandbox'ta gerçekten geldiği canlı doğrulanmalı.

**Örnek çıktı:**

```text
NAME                         CPU(cores)   MEMORY(bytes)
notes-api-7d5c9b8f6-h8k3m    2m           71Mi
notes-db-7d4b9c6f85-w2n7c    4m           38Mi
```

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

**İpucu 1:** Readiness ve liveness'ın hangi uç noktaya baktığı; `STARTUP_DELAY_SECONDS` yalnızca `/readyz`'i etkiler. **İpucu 2:** Ders notu 5.5 tablosu. **İpucu 3:** Python image'ında `curl` yoksa `python3 -c "import urllib.request,sys; ..."` kullanın veya `oc debug`.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 5 dk, Adım 3 4 dk, Adım 4 6 dk, Adım 5 4 dk, Adım 6 5 dk (2–3 dk izleme), Adım 7 4 dk, Adım 8 5 dk (8-B +3 dk), Adım 9 isteğe bağlı.
- **Demo bağlantısı:** Bu labdan önce `demo-script.md` D3 (liveness'ı canlı bozma) yapılır; Adım 6 öğrencinin aynı şeyi kendisinin yapmasıdır. Demoyu yaptıysanız Adım 6'yı kısaltabilirsiniz.
- **En çok takılınan yer:** Adım 4'te ikinci terminali açmak (ENV-01'de ikinci SSH oturumu) ve Adım 8'de "hiçbir şey olmuyor" hissi. Adım 8'de sınıfa sorun: "Yeni Pod nerede? Kim oluşturmaya çalışıyordu?"
- **Vurgulanacak noktalar:** (1) Readiness trafiği keser ama yeniden başlatmaz; liveness yeniden başlatır. (2) Liveness bağımlılıklara bakmaz. (3) `OOMKilled`'ın kanıtı logda değil `describe`'dadır. (4) Kota hatası Pod'da değil ReplicaSet'tedir.
- **Sınıfa sorular:** "Uygulama çalışıyor ama trafik almıyor — liveness mi readiness mi?" "Veritabanı kapandı diye API'yi yeniden başlatmak neyi çözer?"
- **Zaman daralırsa:** Adım 5 ve Adım 9 atlanabilir; Adım 8-B demo olarak eğitmen ekranında gösterilir. Adım 4, 6, 7 ve 8-A atlanamaz.
- **ENV-01 sınıfı:** 8-B'de bağlam değiştirilmez; yönetici komutları `oc --context=crc-admin … -n lab08-notes` biçimindedir. Öğrenci alışkanlıkla `oc config use-context crc-developer` yazarsa proje bağlamını kaybeder (o bağlamda ad alanı boştur); düzeltmesi `oc project lab08-notes`. Adım sonunda herkese `oc whoami` ve `oc project -q` yaptırın.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: ENV-00 ve ENV-01, OpenShift Local 2.64.0 / OpenShift 4.22.14) |
| Ürün sürümleri | `apps/v1` `Deployment`; `v1` `ResourceQuota`, `LimitRange`; `oc` 4.22 |
| Kanıt | — (`evidence/LAB-08-03/` henüz yok) |
| Statik kontrol | `oc set probe` bayrakları (`--startup/--liveness/--readiness`, `--get-url`, zamanlama alanları, `--remove`) `openshift/oc` `release-4.22` kaynağından; `oc set resources` bayrakları `kubectl` 1.35 kaynağından; Sandbox `LimitRange` ve `compute-deploy` değerleri `host-operator` şablonundan; `FAULT_MODE` davranışı `notes-app` kaynak kodundan doğrulandı |
| Açık engeller | Bütün çıktılar örnektir. Sandbox `LimitRange` ve kota değerleri şablondan, bağlam davranışı (`oc new-project` yeni bağlam yazar; `crc-developer` bağlamında ad alanı boş) `openshift/oc` ve `crc-org/crc` kaynağından doğrulandı. Canlıda doğrulanmalı: Sandbox'taki gerçek değerler; 32 MiB limitin `OOMKilled` üretmesi; `oc describe deployment` probe satırlarının biçimi; event metinleri (kota hatasındaki Pod adının önek biçimi dahil); `oc adm top pods`'un Sandbox'ta metrik döndürmesi; ENV-01 bağlam adları |

## Kaynaklar

- Uygulama sağlığı: `openshift/openshift-docs`, `enterprise-4.22`, `applications/application-health.adoc` — 2026-12-08
- `oc set probe`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/probe.go> — 2026-12-08
- `oc set resources`: <https://github.com/kubernetes/kubernetes/blob/release-1.35/staging/src/k8s.io/kubectl/pkg/cmd/set/set_resources.go> — 2026-12-08
- Kotalar: `applications/quotas/quotas-setting-per-project.adoc`; `LimitRange`: `nodes/clusters/nodes-cluster-limit-ranges.adoc` — 2026-12-08
- Sandbox şablonu: <https://github.com/codeready-toolchain/host-operator/blob/master/deploy/templates/nstemplatetiers/base1ns/ns_dev.yaml> — 2026-12-08
- `notes-app` hata anahtarları: [`applications/notes-app/README.md`](../../../applications/notes-app/README.md), bölüm 10
