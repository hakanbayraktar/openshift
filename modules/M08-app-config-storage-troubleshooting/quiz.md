# M08 — Değerlendirme

Bu belge, M08 Uygulama Yapılandırması, Kalıcı Veri ve Temel Sorun Giderme modülünün öğrenme hedeflerini (H1–H7) ölçen soruları içerir. Cevaplar ve açıklamalar eğitmen dosyasındadır: `instructor/quiz-answers.md`.

**Süre:** ~65 dakika (A: ~15 dk; B: ~8 dk; C: ~20 dk; D: ~22 dk; E sözlü/tartışma) · **Soru sayısı:** 27 · **Puan:** 100 (önerilen geçme notu: 70)
**Not:** Soru metninin başındaki `(H3)` gibi etiket, sorunun hangi öğrenme hedefini ölçtüğünü gösterir. Hedefler ders notunun 2. bölümündedir. Verilen çıktılar temsilîdir (**Örnek çıktı**); adlar, IP'ler ve süreler ortama göre değişir. Bu sınavda hiçbir gerçek token, parola veya kubeconfig içeriği kullanılmaz ve istenmez. Komut yazma sorularında yalnızca modülde öğretilen komut ve seçenekleri kullanın; prompt işareti (`$`) yazmayın.

## İçindekiler

- Bölüm A — Çoktan Seçmeli (12 soru, her biri 3 puan: 36)
- Bölüm B — Doğru / Yanlış, Gerekçesiyle (4 soru, her biri 3 puan: 12)
- Bölüm C — Komut Yazma (5 soru, her biri 5 alt madde, madde başına 1 puan: 25)
- Bölüm D — Sorun Giderme Senaryosu (3 senaryo, her biri 9 puan: 27)
- Bölüm E — Kısa Tartışma Soruları, Seviye 1 (3 soru, puansız; sözlü değerlendirme)

---

## Bölüm A — Çoktan Seçmeli

Her soru için yalnızca bir doğru seçenek vardır.

**A1.** (H1) Aşağıdaki komutu çalıştırdınız. Ardından `notes-api` ConfigMap'ine yeni bir anahtar (`RETRY_COUNT`) eklediniz. Hangi ifade doğrudur?

```bash
oc set env deployment/notes-api --from=configmap/notes-api
```

- a) Yeni anahtar bir sonraki rollout'ta kendiliğinden gelir; çünkü komut ConfigMap'in tamamını `envFrom` ile bağlar.
- b) Komut, ConfigMap'in o anki her anahtarı için ayrı bir `valueFrom.configMapKeyRef` girdisi ekler; yeni anahtar, komutu yeniden çalıştırmadıkça Pod'a gelmez.
- c) Komut ConfigMap'i volume olarak bağlar; her anahtar bir dosya olur ve yeni anahtar dosya olarak görünür.
- d) Komut anahtar değerlerini Deployment'a düz metin olarak kopyalar; ConfigMap'i silseniz de uygulama aynı değerlerle çalışır.

**A2.** (H1) `oc set data configmap/notes-api APP_ENV=dev-2` komutundan sonra `/api/version` hâlâ eski `APP_ENV` değerini döndürüyor. `APP_ENV`, `envFrom` ile ortam değişkeni olarak okunuyor. Neden ve ne yapılmalıdır?

- a) Kubelet'in volume eşitlemesi bekleniyor; bir dakika sonra değer kendiliğinden güncellenir.
- b) `oc set env deployment/notes-api --list` çalıştırmak değişkenleri yeniler.
- c) Ortam değişkenleri container başlatılırken üretilir ve çalışan süreçte değişmez; `oc rollout restart deployment/notes-api` ile Pod'lar yenilenmelidir.
- d) Ortam değişkeni olarak okunan değer Pod'a hiçbir zaman yansımaz; değerin Secret'a taşınması gerekir.

**A3.** (H2) OpenShift Local'da bir PVC oluşturdunuz; `oc get pvc` çıktısında `STATUS` `Pending`. `oc describe pvc` event'i: `waiting for first consumer to be created before binding`. Ne anlama gelir?

- a) Normaldir: StorageClass `WaitForFirstConsumer` bağlama modunu kullanır; PVC, onu kullanan Pod zamanlanınca bağlanır.
- b) Varsayılan StorageClass yoktur; `storageClassName` yazılmalıdır.
- c) Projenin `storage` kotası dolmuştur; kullanılmayan PVC'ler silinmelidir.
- d) Depolama sağlayıcısı arızalıdır (`ProvisioningFailed`); olay yöneticiye eskale edilmelidir.

**A4.** (H2) `notes-db` Deployment'ı varsayılan `RollingUpdate` stratejisiyle ve `ReadWriteOnce` (RWO) bir PVC ile çalışıyor. Bir güncellemede yeni Pod `ContainerCreating`'de takılıyor ve event'te `Multi-Attach error` var. Doğru çözüm hangisidir?

- a) `replicas` değerini 2 yapmak; ikinci kopya ilk kopyanın verisini yedekler.
- b) PVC'yi silip yeniden oluşturmak; böylece volume yeni node'a taşınır.
- c) `oc rollout undo` komutunu her güncellemeden sonra çalıştırmak.
- d) `strategy.type: Recreate` kullanmak; önce eski Pod kapanır, volume serbest kalır, sonra yeni Pod açılır. Bedeli kısa bir kesintidir.

**A5.** (H3) `notes-api` Pod'u `Running` ama `READY` sütunu `0/1`; `RESTARTS` sayısı sabit (0). Route `503 Application is not available` döndürüyor. `oc describe pod` event'inde `Readiness probe failed: HTTP probe failed with statuscode: 503` var. Hangi ifade doğrudur?

- a) Liveness probe başarısızdır; kubelet container'ı yeniden başlatır.
- b) Readiness probe başarısızdır; Pod'un adresi EndpointSlice'ta kalır ama `ready: false` işaretlenir, Service ve router ona trafik göndermez; Pod yeniden başlatılmaz.
- c) Startup probe başarısızdır; Pod hiçbir zaman başlayamaz.
- d) Container `OOMKilled` olmuştur; bellek limiti artırılmalıdır.

**A6.** (H3) Bir Pod'da `RESTARTS` artıyor, `oc logs --previous` çıktısı boş. `oc describe pod` çıktısı:

```text
    Last State:     Terminated
      Reason:       OOMKilled
      Exit Code:    137
    Restart Count:  5
```

En olası neden nedir?

- a) Liveness probe'un yolu yanlış; kubelet container'ı öldürüyor.
- b) Readiness probe başarısız; Pod trafik almıyor.
- c) Bellek limiti aşıldı; çekirdek süreci öldürdü. Süreç bir anda öldüğü için logda iz yoktur.
- d) Image çekilemedi; container hiç başlamadı.

**A7.** (H3) Bir geliştirici `oc set resources deployment/notes-api --requests=cpu=4 --limits=cpu=4` komutunu çalıştırdı. Projede `requests.cpu` toplamı 3 olan bir `ResourceQuota` var. Rollout bitmiyor ve `oc get pods` çıktısında yeni bir Pod hiç görünmüyor. Hata mesajını nerede bulursunuz?

- a) `oc logs` ile yeni Pod'un logunda.
- b) `oc describe pod` ile yeni Pod'un Events bölümünde.
- c) `oc adm top pods` çıktısında.
- d) `oc describe rs <yeni-replicaset-adı>` çıktısının Events bölümünde: `FailedCreate ... exceeded quota`. Pod hiç oluşturulmadığı için Pod'da değil, onu oluşturmaya çalışan ReplicaSet'te görünür.

**A8.** (H4) HPA `TARGETS` sütununda `cpu: <unknown>/50%` gösteriyor. HPA'nın CPU hedefini hesaplayabilmesi için aşağıdakilerden hangisi gerekir?

- a) Hedeflenen container'da CPU **isteği** tanımlı olmalı, metrik API'si (`metrics.k8s.io`) çalışmalı ve Pod'ların readiness probe'u olmalı.
- b) Yalnızca CPU **limiti** tanımlı olması yeterlidir; istek gerekmez.
- c) Deployment'ın en az 3 kopyası olmalıdır.
- d) Deployment'ın stratejisi `Recreate` olmalıdır.

**A9.** (H5) `helm history notes` çıktısında revizyon 1 (`Install complete`) ve 2 (`Upgrade complete`) var. `helm rollback notes 1` çalıştırıldı. Hangi ifade doğrudur?

- a) Revizyon 2 silinir; release yeniden revizyon 1 olur.
- b) Hem Kubernetes nesneleri hem veritabanındaki veri revizyon 1'in zamanına döner.
- c) Revizyon 1'in manifest'leri yeniden uygulanır ve bu işlem yeni bir revizyon (3, `Rollback to 1`) olarak kaydedilir; PVC'deki veri geri alınmaz.
- d) Rollback yalnızca image etiketini eski haline getirir; ConfigMap değerleri ve kopya sayısı olduğu gibi kalır.

**A10.** (H5) Bir release'i `helm upgrade notes "$CHART" --set api.replicas=2 --set appEnv=helm-v2` ile yükselttiniz. Ardından yalnızca `helm upgrade notes "$CHART" --set appEnv=helm-v3` çalıştırdınız. `api.replicas` ne olur?

- a) 2 olarak kalır; Helm önceki `--set` değerlerini her zaman korur.
- b) Chart'ın varsayılanına (1) döner; önceki `--set` değerlerini korumak için `--reuse-values` veya bir values dosyası (`-f`) gerekir.
- c) Komut hata verir; `--set` her upgrade'de bütün değerler için tekrarlanmak zorundadır.
- d) `oc scale` ile en son verilen değere döner.

**A11.** (H6) Bir Pod `ImagePullBackOff` durumunda. `oc describe pod` Events bölümünde şu satır var (**Örnek çıktı**):

```text
Failed to pull image "registry.example.com/team/web:1.4.2": … manifest unknown
```

Bu ifade neyi gösterir?

- a) Registry kimlik istiyor; bir pull secret oluşturup `oc secrets link default … --for=pull` ile bağlamak gerekir.
- b) DNS adı çözülemiyor; cluster yöneticisine eskale edilmelidir.
- c) Docker Hub hız sınırına takıldınız; kimlikli çekme gerekir.
- d) Registry'ye ulaşıldı ve depo var; ama istenen etiket (`1.4.2`) yok. Etiket doğru yazılmalı veya yayımlanmalıdır.

**A12.** (H6, H7) Bir Pod `CrashLoopBackOff` durumunda. `oc logs AD` çıktısı boş. Salt okunur teşhis sırasına göre bir sonraki en yararlı komut hangisidir?

- a) `oc logs AD --previous`: Çöken önceki container'ın logunu verir; şimdiki container yeni başlamış olabilir.
- b) `oc delete pod AD`: Yeni Pod'un daha iyi başlamasını sağlar.
- c) `oc rollout restart deployment/AD`: Event'leri sıfırlar ve nedeni temizler.
- d) `oc rsh AD`: Container'a girer; çöken container'a her zaman girilebilir.

---

## Bölüm B — Doğru / Yanlış (Gerekçesiyle)

Her ifade için **Doğru** veya **Yanlış** yazın ve **bir-iki cümleyle gerekçelendirin**. Gerekçesi olmayan yanıtlar eksik sayılır.

**B1.** (H1) Ortam değişkeni olarak okunan bir ConfigMap değeri değiştiğinde, çalışan süreçte değer değişmez; ancak container yeniden başlarsa (liveness, `OOMKilled`, çökme dahil) yeni değer okunur. Bu yüzden bir değişiklikten sonra bazı kopyalar yeni, bazıları eski değerle çalışabilir.

**B2.** (H2) Bir veritabanının verisi PVC'de durduğu için ayrıca yedek almak gerekmez; PVC, silinen tabloya veya silinen PVC'ye karşı da korur.

**B3.** (H4) Bir Deployment için `oc autoscale deployment/notes-api --min=1 --max=3 --cpu=50%` ile HPA oluşturulduktan sonra `oc scale deployment/notes-api --replicas=3` ile yapılan elle ayar HPA tarafından geri alınır.

**B4.** (H7) Bir arızayı bir ekibe iletmek için `oc adm inspect deployment/notes-api` komutu yeterlidir; bu komut Pod YAML'larını, event'leri ve container loglarını da toplar.

---

## Bölüm C — Komut Yazma

Her alt madde 1 puandır. `oc`, `helm` ve `bash` komutlarını modülde öğrendiğiniz biçimiyle yazın.

**C1.** (H1)
a) `notes-api` adlı bir ConfigMap oluşturun: `APP_ENV=dev`, `LOG_LEVEL=INFO`, `MAX_NOTE_LENGTH=200` (üç `--from-literal`).
b) Bu ConfigMap'in anahtarlarını `notes-api` Deployment'ına ortam değişkeni olarak bağlayın.
c) Deployment'ın ortam değişkenlerini ve kaynaklarını listeleyin.
d) `notes-api-files` ConfigMap'ini `motd` adlı bir volume olarak `notes-api` Deployment'ının `/etc/notes-api` dizinine bağlayın.
e) ConfigMap değişikliğini bütün kopyalara yansıtmak için Pod'ları yenileyin ve sonucu bekleyin (iki komut).

**C2.** (H2)
a) `~/openshift/applications/notes-app/deploy/manifests/notes-db-pvc.yaml` dosyasından PVC'yi isteyin.
b) `notes-db` PVC'sinin durumunu ve event'lerini gösteren iki komutu yazın.
c) Kümedeki StorageClass'ları (varsayılan işareti, bağlama modu ve `reclaimPolicy` ile) listeleyin.
d) `notes-db` Deployment'ına, `notes-db` adlı 1Gi'lik `ReadWriteOnce` bir PVC'yi `data` adıyla `/var/lib/pgsql/data` dizinine bağlayan `oc set volume` komutunu yazın (PVC'yi komutun kendisi oluşturur).
e) Kalıcılığı sınamak için `app.kubernetes.io/name=notes-db` etiketli Pod'u silin.

**C3.** (H3)
a) `notes-api` için `http://:8080/healthz` adresini kullanan, 2 saniye arayla en fazla 30 deneme yapan bir startup probe ekleyin.
b) `http://:8080/readyz` adresini kullanan; 5 sn aralıklı, 5 sn zaman aşımlı, 3 başarısızlık eşikli bir readiness probe ekleyin.
c) `notes-api` için istekleri `cpu=50m,memory=128Mi`, limitleri `cpu=500m,memory=256Mi` yapın.
d) `NEW_POD` değişkeninde adı tutulan Pod'un `describe` çıktısından yalnızca `Last State` satırından `Restart Count` satırına kadar olan bölümü gösterin (`sed` ile).
e) Projedeki `LimitRange` varsayılanlarını ve kota kullanımını okuyan iki komutu yazın.

**C4.** (H4)
a) `notes-api` Deployment'ını 3 kopyaya çıkarın.
b) Aynı Deployment için en az 1, en çok 3 kopyalı, hedef CPU kullanımı `%50` olan bir HPA oluşturun.
c) HPA'yı tablo olarak gösterin.
d) `notes-api` HPA'sının yalnızca `Events:` bölümünü gösterin (`describe` ve `sed` ile).
e) Pod'ların anlık CPU ve bellek kullanımını gösterin.

**C5.** (H5) `CHART` ve `KUST` kabuk değişkenleri chart dizinini ve Kustomize dizinini gösterecek şekilde tanımlıdır.
a) Release adı `notes` olan chart'ı kümeye dokunmadan şablon olarak ekrana yazdırın.
b) Chart'ı `notes` adıyla kurun ve `api.replicas=2`, `appEnv=helm-v2` değerleriyle yükseltin (iki komut).
c) Release geçmişini gösterin ve revizyon 1'e geri alın (iki komut).
d) `dev` overlay'inin üreteceği YAML'ı kümeye dokunmadan ekrana yazdırın (`KUST` değişkenini kullanın).
e) `test` overlay'ini kümeye uygulayın.

---

## Bölüm D — Sorun Giderme Senaryosu

Her senaryoda yalnızca sonuca değil, kök nedene ve kullandığınız teşhis komutlarına yer verin. Her senaryo 9 puandır.

**D1.** (H3, H7) **Senaryo 1 — Pod çalışıyor, Route `503` veriyor**

`notes-api` projesinde bir Route kullanıcılara `503 Application is not available` sayfası gösteriyor. Teşhis çıktıları (**Örnek çıktı**):

```text
oc get pods -l deployment=notes-api
NAME                        READY   STATUS    RESTARTS   AGE
notes-api-6c8f7d9b5-2xk7p   0/1     Running   0          12m

oc get endpointslice -l kubernetes.io/service-name=notes-api -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]}{"\t"}ready={.conditions.ready}{"\n"}{end}'
10.217.0.45	ready=false

oc describe pod -l deployment=notes-api | grep -A3 -i 'readiness probe failed' | head -n 4
  Warning  Unhealthy  14s (x40 over 10m)  kubelet  Readiness probe failed: HTTP probe failed with statuscode: 503
```

Not: `notes-api`'nin readiness probe'u `/readyz`'e, liveness probe'u `/healthz`'e bakar; `/readyz` veritabanı yapılandırılmışsa `SELECT 1` dener.

Sorular:
a) (2 puan) Pod `Running` olduğu halde Route neden `503` döndürüyor? EndpointSlice çıktısındaki hangi bilgi bunu açıklıyor?
b) (2 puan) `RESTARTS` neden artmıyor? Bu davranış doğru tasarım mıdır?
c) (3 puan) Kök nedeni aramak için bir sonraki iki salt okunur komutunuz nedir (veritabanı tarafı için)? Kök neden cümlesi neyi söylemeli?
d) (2 puan) Kök neden "`notes-db` kopya sayısı 0" çıkarsa düzeltme ve doğrulama komutlarınız nedir?

**D2.** (H3, H6) **Senaryo 2 — Hata yok ama yeniden başlıyor**

Bir geliştirici `notes-api` Deployment'ına yeni bir liveness probe ekledi. Birkaç dakika sonra (**Örnek çıktı**):

```text
oc get pods -l deployment=notes-api
NAME                        READY   STATUS             RESTARTS      AGE
notes-api-7d5b9c6f48-k9v2m  0/1     CrashLoopBackOff   5 (40s ago)   4m

oc logs notes-api-7d5b9c6f48-k9v2m --previous --tail=5
[2026-12-08 10:12:03 +0000] [1] [INFO] Starting gunicorn
[2026-12-08 10:12:03 +0000] [1] [INFO] Listening at: http://0.0.0.0:8080

oc describe pod notes-api-7d5b9c6f48-k9v2m
    Last State:     Terminated
      Reason:       Error
      Exit Code:    137
  ...
  Warning  Unhealthy  30s (x9 over 2m)  kubelet  Liveness probe failed: HTTP probe failed with statuscode: 404
  Normal   Killing    30s (x3 over 2m)  kubelet  Container notes-api failed liveness probe, will be restarted
```

Sorular:
a) (2 puan) Kök neden cümlesini yazın. Uygulama logunda neden hata yok?
b) (2 puan) `Reason: OOMKilled` olmaması ve event'lerin içeriği, bellek sorununu nasıl eler?
c) (3 puan) Düzeltme komutunu yazın (liveness `http://:8080/healthz`, 10 sn aralık, 2 sn zaman aşımı, 3 başarısızlık eşiği) ve bunu doğrulayan iki komutu ekleyin.
d) (2 puan) "Probe'u `--remove` ile silelim" önerisi neden çözüm değildir? Liveness için hangi kural geçerlidir (README 5.4.3)?

**D3.** (H6, H7) **Senaryo 3 — İmaj çekilemiyor**

Yeni bir yayından sonra `web` Deployment'ının Pod'u açılmıyor (**Örnek çıktı**):

```text
oc get pods
NAME                   READY   STATUS             RESTARTS   AGE
web-7d9c6b5f8-k2m4p    0/1     ImagePullBackOff   0          2m

oc logs web-7d9c6b5f8-k2m4p
Error from server (BadRequest): container "web" in pod "web-7d9c6b5f8-k2m4p" is waiting to start: trying and failing to pull image

oc describe pod web-7d9c6b5f8-k2m4p | sed -n '/^Events:/,$p'
  Normal   Pulling  20s (x3 over 60s)  kubelet  Pulling image "registry.example.com/team/web:1.4.2"
  Warning  Failed   19s (x3 over 59s)  kubelet  Failed to pull image "registry.example.com/team/web:1.4.2": … manifest unknown
  Warning  Failed   5s (x4 over 58s)   kubelet  Error: ImagePullBackOff
```

Sorular:
a) (2 puan) `oc logs` neden işe yaramıyor? Kanıt nerededir?
b) (2 puan) Bir meslektaşınız "Pod'u silelim, belki düzelir" diyor. Neden işe yaramaz ve ne kaybedilir?
c) (3 puan) Etiketin registry'de olup olmadığını kendi bilgisayarınızdan hangi komutla denetlersiniz? Gerçek etiket `1.4.1` çıkarsa Deployment'ı düzelten komutu (container adı `web`) yazın.
d) (2 puan) Düzeltmeden sonra çalışan rollout'u geri almak gerekirse hangi komutu kullanırsınız? Image bir ImageStreamTag tetikleyicisiyle geliyorsa hangi tuzağa dikkat edersiniz?

---

## Bölüm E — Kısa Tartışma Soruları, Seviye 1

Bu bölüm sözlü tartışma veya öz değerlendirme içindir; her soruyu 1–2 dakikada, örnek vererek yanıtlayın.

**E1.** (H1, H2) "ConfigMap ile Secret arasındaki fark nedir? Secret gerçekten şifreli mi? Bir PVC kullanmak neden yedek almak anlamına gelmez?"

**E2.** (H4, H5) "Bir HPA kurdunuz ama ölçeklemiyor; hangi şartları kontrol edersiniz? Helm ile Kustomize'ı hangi durumlarda seçersiniz?"

**E3.** (H6, H7) "`CrashLoopBackOff` gördüğünüzde ilk üç komutunuz nedir? `ImagePullBackOff`'ta Pod'u silmek neden işe yaramaz? 'Önce oku, sonra değiştir' ilkesi ne demek?"
