# M07 — Demo Senaryosu: Dağıtım, Route, TLS, Build, Rollout ve Ağırlıklı Trafik

Bu dosya, M07'deki altı eğitmen demosunun adım adım senaryosudur: çalıştırılacak komut, ekranda gösterilecek öğe ve o sırada söylenecek söz. Demolar slayt bölümlerine göre dağıtılır: **D1** S1'de (`LAB-07-01` öncesi), **D2** S2'de (`LAB-07-02` öncesi), **D3** S3'te (`LAB-07-03` öncesi), **D4** S4'te (`LAB-07-04` öncesi), **D5** S5'te (`LAB-07-05` öncesi), **D6** S6'da (`LAB-07-06` öncesi).

| | |
|---|---|
| **Süre** | D1 ~8 dk · D2 ~6 dk · D3 ~6 dk · D4 ~8 dk · D5 ~8 dk · D6 ~5 dk |
| **Ortam** | Eğitmenin ENV-01 ortamı (GCP RHEL 10.3 VM, OpenShift Local 2.64.0 / OpenShift 4.22.14 veya 2.65.0 / OpenShift 5.0.0). Komutlar VM'de çalışır; tarayıcı gösterimleri Mac'ten SOCKS tüneliyle. Yedek: eğitmenin kişisel ENV-00 Developer Sandbox hesabı (D3 hariç; D3'ün Sandbox'ta çalıştığı doğrulanmalı) |
| **Yetki** | `developer` (normal kullanıcı); cluster-admin gerekmez |
| **Proje** | `m07-demo` (öğrencilerin `lab07-*` projeleriyle karışmaz) |
| **Durum** | DOCUMENTED (canlı cluster'da prova edilmedi; bütün çıktılar **örnektir**) |

> **Uyarı — Sır ve ekran paylaşımı:** Demolar boyunca `oc whoami -t`, `oc login --token=…`, `~/.kube/config`, `oc get bc -o yaml` (webhook sırları) ve `oc get secret -o yaml` (özel anahtar) çıktılarını **asla** ekrana yansıtmayın. GCP proje kimliği ve harici IP de ekranda görünmemeli.

---

## Demodan önce (ders başlamadan)

- [ ] **ENV-01 VM'ini ve cluster'ı başlatın** (ENV-01 kılavuzu, Faz H.1); `crc status` iki satırda `Running`.
- [ ] **Terminal hazırlığı (VM'de, yazı boyutu büyük, ekran ikiye bölünebilir):**

```bash
eval $(crc oc-env)
oc login -u developer https://api.crc.testing:6443
oc whoami
oc whoami --show-server
oc get project m07-demo 2>/dev/null && echo "WARNING: m07-demo exists, clean it first" || echo "m07-demo not present"
```

  **Açıklama:** `oc login` parolayı sorar (`developer`); `-p` ile yazmayın. `m07-demo` önceki dersten kaldıysa "Demodan sonra temizlik" bölümünü uygulayın.

- [ ] **Projeyi ve önbelleği hazırlayın:**

```bash
oc new-project m07-demo --display-name="M07 Demo"
oc run m07-client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --labels=app=m07-client --restart=Never
oc create deployment demo-agn --image=registry.k8s.io/e2e-test-images/agnhost:2.67.0 --replicas=2 -- /agnhost netexec --http-port=8080
oc wait --for=condition=Ready pod/m07-client --timeout=120s
oc rollout status deployment/demo-agn --timeout=180s
oc get istag python:3.12-ubi9 -n openshift
```

  **Açıklama:**

  - `m07-client`: D2 ve D3'te cluster içinden istek göndermek için `curl` içeren test Pod'u (`LAB-07-01` Adım 5).
  - `demo-agn`: D5'in uygulaması. `agnhost netexec` `/hostname` adresinde Pod adını döndürür. `2.67.0` sürümüyle başlatıyoruz; D5'te `2.68.0`'a geçeceğiz. `--` sonrası container'ın komutudur. Önceden oluşturmak image çekme beklemesini dersten çıkarır.
  - Son komut D4'ün builder etiketini kontrol eder.

- [ ] **D4 önbelleği (isteğe bağlı ama önerilir):** Builder image'ı önbelleğe girsin diye bir gün önce bir build yapın, sonra silin:

```bash
oc new-app python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=warmup
oc logs -f bc/warmup
oc delete all -l app=warmup
```

  **Açıklama:** `Route`, `BuildConfig`, `Build` ve `ImageStream` OpenShift'te `all` kategorisinde olduğu için tek `oc delete all` yeterlidir.

- [ ] **D3 için `show_cert` ve `CURL_OPTS`'u** demo terminalinde tanımlayın (`LAB-07-03` Adım 1, ENV-01 bloğu).

---

## D1 — `create deployment` ↔ `new-app`, Root İsteyen Image ve UID (~8 dk, S1)

**Ne zaman:** README 5.1, 5.2, 5.3 ve 5.6 anlatımından sonra, `LAB-07-01`'den önce.
**Amaç:** İki dağıtım yolunun ürettiği nesneleri yan yana göstermek; root isteyen bir image'ın neden çöktüğünü ve OpenShift'in container'ı hangi kimlikle çalıştırdığını kanıtlamak.

### D1.1 — İki yol, farklı nesneler (3 dk)

```bash
oc create deployment demo-web --image=registry.access.redhat.com/ubi10/httpd-24:10.3 --port=8080
oc new-app registry.access.redhat.com/ubi10/httpd-24:10.3 --name=demo-app
oc get all,is -l app=demo-web
oc get all,is -l app=demo-app
```

**Gösterin:** `demo-web` için yalnızca `deployment`, `replicaset`, `pod`; `demo-app` için ek olarak `service` ve `imagestream`. İkisinde de `route` yok. `demo-app`'te büyük olasılıkla **iki** ReplicaSet görürsünüz; biri `0` kopyalıdır: `oc new-app` image alanına önce yer tutucu bir boşluk (`" "`) yazar, gerçek image'ı tetikleyici yazar (README 5.9.1 Not). Soru gelirse S5'e ertelemeden bir cümleyle açıklayın.

**Söyleyin:** "`oc create deployment` Kubernetes'in sade yolu: yalnızca Deployment. `oc new-app` OpenShift'in 'hepsini benim için yap' yolu: ImageStream, image tetikleyicili Deployment ve Service. İkisi de dışarıya açmaz; Route'u bir sonraki bölümde biz ekleyeceğiz."

```bash
oc get deployment demo-app -o jsonpath='{.metadata.annotations.image\.openshift\.io/triggers}{"\n"}'
```

**Söyleyin:** "Bu annotation `oc new-app`'in eklediği image tetikleyicisi. S4'te ne işe yaradığını göreceğiz."

### D1.2 — Root isteyen image (3 dk)

```bash
oc create deployment root-nginx --image=docker.io/library/nginx:1.27
oc get pods -l app=root-nginx -w
```

`CrashLoopBackOff` (veya `Error`) görünce Ctrl+C:

```bash
oc logs deployment/root-nginx --previous
```

**Örnek çıktı:**

```text
... [emerg] 1#1: mkdir() "/var/cache/nginx/client_temp" failed (13: Permission denied)
nginx: [emerg] mkdir() "/var/cache/nginx/client_temp" failed (13: Permission denied)
```

**Söyleyin:** "nginx image'ı root olarak çalışacağını varsayıyor: root'a ait bir dizine yazmak ve 80 portunu dinlemek istiyor. OpenShift ise container'ı rastgele bir UID ile çalıştırıyor. Doğru çözüm yetki yükseltmek değil; OpenShift'e hazır bir image seçmek veya image'ı düzeltmek. M03'te `hello-web`'de yaptığımız `chgrp 0` ve `chmod g=u` tam olarak budur."

> **Not:** Docker Hub hız sınırına takılırsanız (`toomanyrequests`, `ImagePullBackOff`) çıktıyı burada "örnek çıktı" olarak gösterin ve devam edin.

### D1.3 — Container kimliği (2 dk)

```bash
oc get project m07-demo -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
oc exec deployment/demo-web -- id
oc delete all -l 'app in (root-nginx,demo-app)'
```

**Örnek çıktı:**

```text
1000690000/10000
uid=1000690000(1000690000) gid=0(root) groups=0(root),1000690000
```

**Söyleyin:** "Projeye bir UID aralığı ayrıldı; container bu aralığın ilk UID'siyle, birincil grup 0 ile çalışıyor. Image'daki `USER` satırı kullanılmadı." Son komut D1'in yan nesnelerini siler; `demo-web` D2 için kalır.

---

## D2 — Route, İstek Yolu ve 503 (~6 dk, S2)

**Ne zaman:** README 5.4 anlatımından sonra, `LAB-07-02`'den önce.
**Amaç:** Service → Route adımını, host adını ve isteğin yolunu göstermek; 503 sayfasının router'dan geldiğini kanıtlamak.

### D2.1 — Service ve Route (2 dk)

```bash
oc expose deployment demo-web --port=8080
oc expose service demo-web
oc get route demo-web
ROUTE_HOST=$(oc get route demo-web -o jsonpath='{.spec.host}')
curl -s -o /dev/null -w '%{http_code}\n' --connect-to ::127.0.0.1: "http://$ROUTE_HOST/"
```

**Söyleyin:** "İki `oc expose`: birincisi Deployment'tan Service, ikincisi Service'ten Route üretir. Host adı `<route>-<proje>.apps-crc.testing`: joker DNS kaydı bütün bu adları router'a gönderir. `--connect-to` yalnızca VM'de adı router'a yönlendirmek için; Sandbox'ta gerekmez."

### D2.2 — İsteğin yolu (2 dk)

```bash
oc get pods -l app=demo-web -o wide
oc get svc demo-web
oc get endpointslices -l kubernetes.io/service-name=demo-web
oc get route demo-web
```

**Gösterin:** Pod IP'sinin `EndpointSlice`'ta göründüğünü işaret edin. Tahtaya çizin: istemci → DNS → router → (EndpointSlice'taki) Pod IP.

**Söyleyin:** "Router isteği Service'in sanal IP'sine değil, `EndpointSlice`'taki hazır Pod IP'lerine doğrudan gönderir. Bir sorun olduğunda bu dört komutu içten dışa doğru sırayla çalıştırın."

### D2.3 — 503'ü bilerek üretmek (2 dk)

```bash
oc scale deployment/demo-web --replicas=0
oc get endpointslices -l kubernetes.io/service-name=demo-web
curl -s --connect-to ::127.0.0.1: "http://$ROUTE_HOST/" | grep -i -m1 'not available'
curl -s -o /dev/null -w '%{http_code}\n' --connect-to ::127.0.0.1: "http://$ROUTE_HOST/"
oc scale deployment/demo-web --replicas=1
```

**Söyleyin:** "Hazır Pod kalmadı, `EndpointSlice` boş. 'Application is not available' sayfası uygulamanın değil router'ın sayfası: 'gönderecek kimsem yok' diyor. Müşteri bu sayfayı gördüğünde ilk bakacağınız yer Pod'ların hazır olup olmadığıdır."

> **İsteğe bağlı (+3 dk, `LAB-07-02` ek adımı demo olarak):** `LAB-07-02` Ek-2'yi `m07-demo` projesine uygulayın (`lab07-web` yerine `m07-demo`). Başka projeden `000`, aynı projeden ve Route'tan `200`. Bitince politikaları ve ikinci projeyi silin.

---

## D3 — Üç TLS Türünde Sunulan Sertifika (~6 dk, S3)

**Ne zaman:** README 5.5 anlatımından sonra, `LAB-07-03`'ten önce.
**Amaç:** İstemcinin edge ve re-encrypt'te router'ın, passthrough'da Pod'un sertifikasını gördüğünü canlı göstermek.

**Hazırlık (D2 bittikten sonra, sınıf soru sorarken):** `LAB-07-03` Adım 2 ve 3'teki manifestleri `m07-demo`'ya uygulayın (`tls-app` Service + annotation + Deployment). `oc rollout status deployment/tls-app` hazır olmalı.

### D3.1 — Üç Route (2 dk)

```bash
oc create route edge demo-web-secure --service=demo-web --insecure-policy=Redirect
oc create route passthrough tls-app-passthrough --service=tls-app --port=https
oc create route reencrypt tls-app-reencrypt --service=tls-app --port=https
oc get routes -o custom-columns=NAME:.metadata.name,TERMINATION:.spec.tls.termination,SERVICE:.spec.to.name
```

### D3.2 — Sertifikaları karşılaştırın (4 dk)

```bash
for r in demo-web-secure tls-app-passthrough tls-app-reencrypt; do h=$(oc get route "$r" -o jsonpath='{.spec.host}'); echo "== $r"; show_cert "$h"; done
```

**Örnek çıktı:**

```text
== demo-web-secure
subject=CN=*.apps-crc.testing
issuer=CN=ingress-operator@1764900000
== tls-app-passthrough
subject=CN=tls-app.m07-demo.svc
issuer=CN=openshift-service-serving-signer@1764900000
== tls-app-reencrypt
subject=CN=*.apps-crc.testing
issuer=CN=ingress-operator@1764900000
```

**Söyleyin:** "Edge ve re-encrypt'te istemci aynı joker sertifikayı görüyor: TLS router'da bitiyor. Passthrough'da ise Pod'un service serving certificate'ını görüyor: router bağlantıyı açmadan geçiriyor, yalnızca SNI'deki adı okuyor. Bu sertifika iç ad (`tls-app.m07-demo.svc`) için; dış adla eşleşmediği için tarayıcı uyarı verir. Re-encrypt'te router Pod'a yeni bir TLS bağlantısı açıyor ve Pod sertifikasını service CA ile doğruluyor."

---

## D4 — Canlı S2I Build Logu ve Tetikleyici Zinciri (~8 dk, S4)

**Ne zaman:** README 5.7 anlatımının ortasında (5.7.3'ten sonra); build sürerken 5.7.4 ve 5.8'e devam edin.
**Amaç:** S2I aşamalarını gerçek logda okumak; build bitince ImageStream'in ve Deployment'ın nasıl güncellendiğini göstermek.

### D4.1 — Build'i başlatın ve logu okuyun (4 dk)

```bash
oc new-app python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api
oc logs -f bc/notes-api
```

**Logda işaret edin (satırlar sürüme göre değişir):** `Cloning …` ve commit; builder image çekilmesi; `Installing application source`; `pip install`; `Pushing image image-registry.openshift-image-registry.svc:5000/m07-demo/notes-api:latest`; `Push successful`.

**Söyleyin:** "Containerfile yazmadık. Builder image `requirements.txt`'i gördü, paketleri kurdu, `gunicorn.conf.py`'yi gördü ve çalıştırma komutunu ayarladı. Sonuç dahili registry'ye gitti."

> Build uzarsa logu açık bırakıp README 5.7.4'e (BuildConfig alanları, sır uyarısı) geçin; build bitince D4.2'ye dönün.

### D4.2 — Zinciri gösterin (4 dk)

```bash
oc get builds
oc describe bc notes-api | head -n 25
oc describe is notes-api
oc set triggers deployment/notes-api
oc rollout history deployment/notes-api
```

**Söyleyin (sırayla):** "Build `Complete`. `oc describe bc` webhook adreslerinde sırrı `<secret>` diye gizliyor; `-o yaml` gizlemez, onu ekrana basmıyoruz. ImageStream'in `latest` etiketi bu build'in digest'ini gösteriyor. Deployment'taki tetikleyici bu etiketi izliyor. Tek build yaptık ama geçmişte iki revizyon var: revizyon 1, `oc new-app`'in boş image'lı yer tutucu şablonu; Pod üretmedi. Revizyon numarasına değil, `--revision=N` içeriğine bakacağız."

İkinci build'i başlatın ve labda tekrarlayacaklarını söyleyin:

```bash
oc start-build notes-api --wait
oc describe is notes-api | sed -n '/^latest/,/^$/p'
oc rollout history deployment/notes-api
```

**Söyleyin:** "`--wait` build bitene kadar bekler. `latest`'in altında şimdi iki satır var; Deployment'a dokunmadım ama yeni bir revizyon oluştu: yeni build → etiket değişti → tetikleyici → rollout."

> **Not:** İkinci build sınıf süresini aşacaksa yalnızca komutu gösterip sonucu `LAB-07-04` Adım 7'ye bırakın.

---

## D5 — `curl` Döngüsü Açıkken Güncelleme, Hatalı Tag ve Geri Dönüş (~8 dk, S5)

**Ne zaman:** README 5.9 anlatımından sonra, `LAB-07-05`'ten önce.
**Amaç:** RollingUpdate'in kullanıcıya kesinti yansıtmadığını, hatalı bir image'ın eski Pod'ları kapatmadığını ve `undo`'yu göstermek. Bu demoda image tetikleyicisi olmayan `demo-agn` kullanılır; böylece `oc set image` geri yazılmaz (README 5.8.4).

> **Ekran düzeni:** Sol yarı komutlar, sağ yarı döngü.

### D5.1 — Döngüyü başlatın (1 dk)

```bash
oc expose deployment demo-agn --port=8080
oc expose service demo-agn
AGN_HOST=$(oc get route demo-agn -o jsonpath='{.spec.host}')
oc set probe deployment/demo-agn --readiness --get-url=http://:8080/hostname --period-seconds=2
oc rollout status deployment/demo-agn --timeout=120s
```

Sağ terminalde (değişkenleri yeniden tanımlayarak):

```bash
AGN_HOST=$(oc get route demo-agn -o jsonpath='{.spec.host}')
while true; do echo "$(date +%T) $(curl -s -m 2 --connect-to ::127.0.0.1: -w ' %{http_code}' "http://$AGN_HOST/hostname")"; sleep 1; done
```

**Söyleyin:** "Her saniye bir istek; yanıt Pod adı ve durum kodu. İki Pod arasında dağılıyor."

### D5.2 — Sorunsuz güncelleme (2 dk)

```bash
oc set image deployment/demo-agn '*'=registry.k8s.io/e2e-test-images/agnhost:2.68.0
oc rollout status deployment/demo-agn --timeout=120s
oc rollout history deployment/demo-agn
```

**Gösterin:** Sağda Pod adları yenileriyle değişiyor; bütün kodlar `200`.

**Söyleyin:** "Yeni Pod hazır oldukça eskisi kapandı. Readiness probe olmasaydı Pod container başlar başlamaz hazır sayılırdı."

### D5.3 — Hatalı tag (3 dk)

```bash
oc set image deployment/demo-agn '*'=registry.k8s.io/e2e-test-images/agnhost:9.99-yok
oc rollout status deployment/demo-agn --timeout=30s
oc get pods -l app=demo-agn
```

**Örnek çıktı:**

```text
error: timed out waiting for the condition
NAME                        READY   STATUS             RESTARTS   AGE
demo-agn-5f7d8b9c6d-2kq8x   1/1     Running            0          2m
demo-agn-5f7d8b9c6d-tx4mn   1/1     Running            0          2m
demo-agn-7c8b9d5f4-zp2lw    0/1     ImagePullBackOff   0          35s
```

**Söyleyin:** "Böyle bir tag yok; yeni Pod image'ı çekemiyor. Sağ tarafa bakın: hâlâ `200`. 2 kopyada `maxUnavailable` 0'a yuvarlanıyor; yeni Pod hazır olmadan eskiler kapanmaz. Deployment kendiliğinden geri dönmez, durup bekler."

### D5.4 — Geri dönüş (2 dk)

```bash
oc rollout undo deployment/demo-agn
oc rollout status deployment/demo-agn --timeout=120s
oc get deployment demo-agn -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
oc rollout history deployment/demo-agn
```

**Söyleyin:** "`undo` bir önceki revizyonun Pod şablonuna döndü: image `2.68.0`. Geri dönüş de yeni bir revizyon numarası aldı. Labda aynısını `notes-api` ile ortam değişkeni üzerinden ve çöken bir sürümle yapacaksınız."

Sağ terminaldeki döngüyü Ctrl+C ile durdurun.

---

## D6 — Route Ağırlıkları 50/50 (~5 dk, S6)

**Ne zaman:** README 5.10.3 anlatımından sonra, `LAB-07-06`'dan önce.
**Amaç:** `oc set route-backends` ile trafiği iki Service arasında bölmek ve dağılımı saymak.

```bash
oc create deployment demo-agn-b --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 -- /agnhost netexec --http-port=8080
oc expose deployment demo-agn-b --port=8080
oc rollout status deployment/demo-agn-b --timeout=120s
oc set route-backends demo-agn demo-agn=50 demo-agn-b=50
oc set route-backends demo-agn
for i in $(seq 1 20); do curl -s --connect-to ::127.0.0.1: "http://$AGN_HOST/hostname"; echo; done | sed 's/-[a-z0-9]*-[a-z0-9]*$//' | sort | uniq -c
```

**Açıklama:** `sed` Pod adının sonundaki ReplicaSet ve Pod son eklerini siler; böylece yanıtlar Deployment adına (`demo-agn`, `demo-agn-b`) göre sayılır.

**Örnek çıktı:**

```text
route.route.openshift.io/demo-agn backends updated
NAME             KIND     TO           WEIGHT
routes/demo-agn  Service  demo-agn     50 (50%)
routes/demo-agn  Service  demo-agn-b   50 (50%)
     10 demo-agn
     10 demo-agn-b
```

**Söyleyin:** "Ağırlıklar görecelidir. Route'un artık iki etkin hedefi olduğu için router annotation verilmemişse ağırlıklı **roundrobin** kullanıyor (belgeler varsayılanı `random` diye verir; 4.22 router şablonu birden çok etkin hedefte `roundrobin` yazar, README 5.10.3). Bu yüzden sonuç ağırlığa çok yakın çıkar; birden çok router kopyası varsa birebir olmayabilir. `curl` çerez saklamadığı için her istekte yeniden seçim yapılıyor. Tarayıcıda açarsanız router'ın bıraktığı çerez yüzünden hep aynı tarafı görebilirsiniz. Kanaryada önce 90/10 ile başlayacağız."

İsteğe bağlı: `oc set route-backends demo-agn demo-agn=90 demo-agn-b=10` ve 50 istekle tekrar sayım.

---

## Bir şey ters giderse (yedek plan)

| Sorun | Ne yapın |
|---|---|
| ENV-01 yanıt vermiyor | D1, D2, D4, D5, D6'yı kişisel Sandbox'ınızda yapın (`m07-demo` yerine `<KULLANICI>-dev`; `--connect-to` seçeneğini çıkarın). D3'ü `LAB-07-03` örnek çıktıları üzerinden "örnek çıktı" diyerek anlatın. |
| D1: Docker Hub hız sınırı | Örnek çıktıyı gösterin; `LAB-07-01` Challenge 1'i ödeve bırakın. |
| D2: `curl` `Could not resolve host` veya `000` | `--connect-to ::127.0.0.1:` yazıldı mı? VM'de router çalışıyor mu (`curl -sk https://console-openshift-console.apps-crc.testing -o /dev/null -w '%{http_code}\n'`)? |
| D3: `tls-app-cert` oluşmadı | Annotation'ı kontrol edin; birkaç saniye bekleyin. Olmazsa D3'ü örnek çıktılarla anlatın. |
| D4: Build `Failed` (GitHub/registry erişimi) | `oc logs build/notes-api-1` ile hatayı sınıfla okuyun (teşhis anı). Yedek builder komutunu deneyin; olmazsa D4'ü hazır `warmup` build'inin logu üzerinden anlatın. |
| D4: Build çok uzun sürüyor | 5.8'i anlatmaya devam edin; D4.2'yi `LAB-07-04` başında gösterin. |
| D5: `ImagePullBackOff` yerine `ErrImagePull` | Aynı anlama gelir; birkaç saniye sonra `ImagePullBackOff`'a geçer. |
| D6: Dağılımda tek taraf | `oc get endpointslices -l kubernetes.io/service-name=demo-agn-b`; Pod hazır mı? |
| Yanlışlıkla ekranda sır göründü | Ekran paylaşımını anında durdurun; token ise `oc logout`; webhook sırrıysa `oc set triggers bc/AD --from-github --remove` ve ardından `oc set triggers bc/AD --from-github` (Generic için `--from-webhook`) ile sırrı değiştirin veya BuildConfig'i silin; kayıttan ilgili saniyeleri çıkarın. |

---

## Demodan sonra temizlik

> **Uyarı (yıkıcı işlem):** Aşağıdaki komut `m07-demo` projesini ve içindeki bütün demo kaynaklarını kalıcı olarak siler. Önce kullanıcıyı ve cluster'ı doğrulayın.

VM terminalinde (ENV-01):

```bash
oc whoami
oc whoami --show-server
oc delete project m07-demo
oc get projects
```

**Açıklama:** İlk iki komut `developer` kullanıcısında ve `https://api.crc.testing:6443` sunucusunda olduğunuzu doğrular. Proje silinince build'ler, ImageStream'ler, Route'lar ve sertifika Secret'ı birlikte gider. `oc get projects` çıktısında `m07-demo` olmamalıdır (kısa süre `Terminating` görünebilir).

**Sandbox yedeği kullanıldıysa:** Projenizi **silmeyin**; yalnızca demo nesnelerini silin:

```bash
oc delete all -l 'app in (demo-web,demo-app,root-nginx,demo-agn,demo-agn-b,m07-client,tls-app,notes-api,warmup)'
oc delete secret tls-app-cert --ignore-not-found
oc get all -l 'app in (demo-web,demo-app,root-nginx,demo-agn,demo-agn-b,m07-client,tls-app,notes-api,warmup)'
```

**Gün sonu durdurma (ENV-01):** VM'de `crc stop` (`crc status` → `CRC VM: Stopped`); Cloud Shell'de `gcloud compute instances stop "$VM_NAME" --zone="$ZONE"` ve `TERMINATED` teyidi (ENV-01 kılavuzu, Faz H.2); Mac'te SOCKS tünelini kapatın ve tarayıcı proxy ayarını geri alın.
