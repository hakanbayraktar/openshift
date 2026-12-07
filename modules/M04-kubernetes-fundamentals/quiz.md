# M04 — Değerlendirme

Bu belge, M04 Kubernetes Temel Kavramları modülünün öğrenme hedeflerini (H1–H7) ölçen soruları içerir. Cevaplar ve açıklamalar eğitmen dosyasındadır: `instructor/quiz-answers.md`.

**Süre:** ~90 dakika (A–E ve H: ~50 dk; uygulamalı F ve G: ~40 dk) · **Soru sayısı:** 53
**Not:** Soru metninin başındaki "(H3)" gibi etiket, sorunun hangi öğrenme hedefini ölçtüğünü gösterir. Çıktılar ve YAML parçaları temsilidir; sürümlere ve ortama göre ayrıntıları değişebilir. Uygulamalı görevler (Bölüm F) `kind-m04` cluster'ında ve `lab04` namespace'inde yapılır; başlamadan önce `kubectl config current-context` ile doğru cluster'da olduğunuzu doğrulayın.

## İçindekiler

- Bölüm A — Çoktan Seçmeli (15 soru)
- Bölüm B — Doğru / Yanlış, Gerekçesiyle (6 soru)
- Bölüm C — Kısa Cevap (6 soru)
- Bölüm D — YAML ve Çıktı Okuma: Hatayı Bulun (5 soru)
- Bölüm E — Komut Yazma (7 soru)
- Bölüm F — Uygulamalı Görevler (4 görev)
- Bölüm G — Sorun Giderme Senaryosu (2 soru)
- Bölüm H — Mülakat Tarzı Sorular (8 soru)

---

## Bölüm A — Çoktan Seçmeli

**A1.** (H1) Henüz hiçbir node'a atanmamış bir Pod için hangi node'da çalışacağına karar veren bileşen hangisidir?

- a) kubelet
- b) kube-scheduler
- c) kube-proxy
- d) etcd

**A2.** (H1) `replicas: 3` olan bir Deployment'ın Pod'larından birini `kubectl delete pod` ile sildiniz. Birkaç saniye sonra ne olur?

- a) Deployment'ın `spec.replicas` değeri otomatik olarak 2 olur.
- b) Hiçbir şey olmaz; siz `kubectl apply -f` çalıştırana kadar 2 Pod kalır.
- c) ReplicaSet denetleyicisi istenen (3) ile gerçek (2) arasındaki farkı görür ve yeni, farklı adlı bir Pod oluşturur.
- d) kubelet silinen Pod'u aynı adı ve aynı IP ile yeniden başlatır.

**A3.** (H2) `kubectl apply -f web.yaml` komutunu, dosyada hiçbir değişiklik yapmadan art arda iki kez çalıştırıyorsunuz. İkinci çalıştırmada ne beklenir?

- a) `already exists` hatası.
- b) Nesneler silinip yeniden oluşturulur.
- c) Komut yalnızca `kubectl delete -f web.yaml` sonrasında çalışır.
- d) Nesneler zaten istenen durumda olduğu için `unchanged` yazılır.

**A4.** (H3) Bir Deployment'ta `spec.selector.matchLabels` değeri `app: web`, `spec.template.metadata.labels` değeri `app: webapp` olarak yazılmış. `kubectl apply -f` çalıştırınca ne olur?

- a) Deployment oluşur ama hiç Pod oluşturmaz.
- b) Deployment oluşur, Pod'lar `Pending` kalır.
- c) Pod'lar oluşur ama Service onları bulamaz.
- d) API sunucusu nesneyi reddeder (`selector does not match template labels`).

**A5.** (H3) `kubectl set image` ile başlattığınız güncelleme sorunlu çıktı; Deployment'ı bir önceki sürüme döndürmek istiyorsunuz. Hangi komut doğrudur?

- a) `kubectl rollout restart deployment/web`
- b) `kubectl rollout undo deployment/web`
- c) `kubectl rollout history deployment/web`
- d) `kubectl scale deployment web --replicas=0`

**A6.** (H4) Bir Service'te `port: 80` ve `targetPort: 8080` yazılı. Hangi ifade doğrudur?

- a) Container'ın 80 numaralı portu dinlemesi gerekir.
- b) Cluster içi istemciler Service'e 8080 portundan bağlanır.
- c) İstemciler Service'in 80 portuna bağlanır; trafik Pod'ların 8080 portuna iletilir.
- d) `port` NodePort'u, `targetPort` ClusterIP'yi belirtir.

**A7.** (H4) `kind` cluster'ında `type: LoadBalancer` bir Service oluşturdunuz; `EXTERNAL-IP` sütunu uzun süre `<pending>` kalıyor. Bu durum neyi gösterir?

- a) Beklenen davranıştır: yerel `kind` cluster'ında harici yük dengeleyici sağlayan bir bileşen yoktur.
- b) Service'in selector'ı Pod label'larıyla eşleşmiyordur.
- c) Pod'ların readiness probe'u başarısızdır.
- d) `kubectl` sürümü API sunucusuyla uyumsuzdur.

**A8.** (H5) Secret'lar hakkında hangi ifade doğrudur?

- a) Varsayılan olarak güçlü şekilde şifrelenir; `kubectl` ile okunamaz.
- b) Pod'a yalnızca dosya olarak bağlanabilir, ortam değişkeni olarak verilemez.
- c) Değerler base64 ile kodlandığı için Git'e koymak güvenlidir.
- d) Değerler base64 ile kodlanmıştır; bu bir şifreleme değildir ve `base64 -d` ile çözülür.

**A9.** (H5) Çalışan bir Pod'a `configMapKeyRef` ile ortam değişkeni olarak verdiğiniz ConfigMap değerini değiştirdiniz. Çalışan container'da ne olur?

- a) Ortam değişkeni anında güncellenir.
- b) Pod otomatik olarak silinip yeniden oluşturulur.
- c) Ortam değişkeni eski değerde kalır; Pod yeniden oluşturulunca (ör. `kubectl rollout restart deployment/web`) yeni değer gelir.
- d) Kubelet bir süre sonra ortam değişkenini günceller.

**A10.** (H5) Bir Pod `Running` ama `READY 0/1` görünüyor ve `describe` çıktısında `Readiness probe failed` yazıyor. Aşağıdakilerden hangisi doğrudur?

- a) kubelet container'ı yeniden başlatır.
- b) Pod Service endpoint'lerinden çıkarılır; container yeniden başlatılmaz.
- c) Pod silinir ve yenisi oluşturulur.
- d) Service silinir.

**A11.** (H5) Bir container belleği, tanımlı `limits.memory` değerinin üzerine çıkarsa ne olur?

- a) CPU'da olduğu gibi kısılır (throttling) ve yavaşlar.
- b) Pod `Pending` durumuna döner.
- c) Container `Completed` olarak biter.
- d) Container çekirdek tarafından öldürülür (`OOMKilled`, çıkış kodu 137); `restartPolicy`'ye göre yeniden başlatılır.

**A12.** (H6) Bir Job'un Pod şablonunda hangi `restartPolicy` değerleri geçerlidir?

- a) `Never` veya `OnFailure`
- b) Yalnızca `Always`
- c) `Always` veya `OnFailure`
- d) Herhangi biri; Job bunu yok sayar

**A13.** (H6) `kind` cluster'ında bir PVC oluşturdunuz; onu kullanan bir Pod henüz yok ve PVC `Pending` görünüyor. En doğru yorum hangisidir?

- a) Node'un diski dolmuştur.
- b) Cluster'da StorageClass olmadığı için hata oluşmuştur.
- c) Varsayılan StorageClass `WaitForFirstConsumer` kipindedir; PVC, onu kullanan bir Pod oluşturulunca `Bound` olur. Bu bir hata değildir.
- d) `accessModes` yanlış yazılmıştır.

**A14.** (H7) Bir Pod `CrashLoopBackOff` durumunda. Nedeni anlamak için ilk bakmanız gereken şey nedir?

- a) `kubectl delete pod` ile Pod'u silmek.
- b) `kubectl logs POD --previous` ile bir önceki çalışmanın logu ve `kubectl describe pod POD` ile `Last State` / `Exit Code`.
- c) `kubectl scale` ile kopya sayısını artırmak.
- d) `kubectl get nodes` ile node sayısına bakmak.

**A15.** (H7) Pod `CreateContainerConfigError` durumunda ve `describe` Events bölümünde `configmap "web-settings" not found` yazıyor. Kök neden nedir?

- a) Image registry'de yok.
- b) Readiness probe başarısız.
- c) Node'da bellek yetersiz.
- d) Pod'un başvurduğu ConfigMap (veya anahtarı) namespace'te yok.

---

## Bölüm B — Doğru / Yanlış (Gerekçesiyle)

Her ifade için "Doğru" veya "Yanlış" yazın ve **bir cümleyle gerekçelendirin**.

**B1.** (H1) `kubectl`, komutları doğrudan etcd veritabanına yazar.

**B2.** (H3) Bir Deployment'ın yönettiği Pod'u `kubectl edit pod` ile düzenlerseniz değişiklik kalıcıdır; Pod silinse bile aynı ayar geri gelir.

**B3.** (H4) Bir Service, selector'ına uyan bütün Pod'lara trafik gönderir; Pod'un hazır (Ready) olup olmaması fark etmez.

**B4.** (H5) Liveness probe'u uygulamanın bağlandığı veritabanına bir sorgu atacak şekilde yazmak iyi bir uygulamadır, çünkü veritabanı bozulunca bütün uygulama yeniden başlar ve kendini onarır.

**B5.** (H6) `kind`'da bir PVC'nin onu kullanan Pod olmadan `Pending` kalması, depolamanın bozuk olduğunu gösterir.

**B6.** (H2, H3) `kubectl scale deployment web --replicas=5` komutundan sonra, `replicas: 3` yazan eski YAML dosyasını `kubectl apply -f` ile uygularsanız kopya sayısı 5 olarak kalır.

---

## Bölüm C — Kısa Cevap

**C1.** (H1) Uzlaştırma döngüsünü (reconciliation loop) 3–4 cümleyle açıklayın. "İstenen durum" ve "gerçek durum" manifest'te hangi alanlarda bulunur? Kendini onarma neden bu döngünün doğal sonucudur?

**C2.** (H1) Aşağıdaki bileşenlerin her birinin görevini tek cümleyle yazın ve control plane'e mi yoksa node'a mı ait olduğunu belirtin: API sunucusu, etcd, kube-scheduler, kube-controller-manager, kubelet, kube-proxy.

**C3.** (H3) `web-7c9f8d6b5c-abcde` adlı bir Pod'un sahiplik zincirini yazın (Pod → ? → ?). Deployment'ta image değiştirildiğinde bu zincirde ne değişir ve eski ReplicaSet'e ne olur?

**C4.** (H4) `ClusterIP`, `NodePort`, `LoadBalancer` ve `ExternalName` Service türlerini kimin erişebildiği ve ne için kullanıldığı açısından karşılaştırın. Ingress bu tabloda nereye oturur ve hangi OSI katmanında çalışır?

**C5.** (H5) Aşağıdaki üç Pod'un QoS sınıfını yazın ve nedenini belirtin:

- Pod X: tek container; `requests` ve `limits` yok.
- Pod Y: tek container; `requests: cpu 100m, memory 64Mi`, `limits: cpu 500m, memory 128Mi`.
- Pod Z: tek container; `requests` ve `limits` aynı: `cpu 100m, memory 64Mi`.

Node'da bellek daraldığında hangisi ilk, hangisi son çıkarılır?

**C6.** (H6) Bir Job'daki `completions`, `parallelism` ve `backoffLimit` alanlarının ne işe yaradığını yazın. Bir CronJob'ta `schedule: "0 2 * * *"` ne anlama gelir?

---

## Bölüm D — YAML ve Çıktı Okuma: Hatayı Bulun

**D1.** (H2, H3) Aşağıdaki Deployment manifest'inde **iki** hata var. Bulun ve düzeltilmiş halini yazın.

```yaml
apiVersion: v1
kind: Deployment
metadata:
  name: web
spec:
  replicas: 3
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: webapp
    spec:
      containers:
      - name: web
        image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
        args: ["serve-hostname", "--http=true", "--port=8080"]
```

**D2.** (H4, H7) Pod'lar `1/1 Running`. İstemci Pod'undan `curl http://web` komutu "Connection refused" veriyor. Aşağıdaki çıktıları okuyun:

```text
kubectl describe service web  (kısaltılmış)
Name:       web
Selector:   app=web
Port:       http  80/TCP
TargetPort: 80/TCP
Endpoints:  10.244.0.5:80,10.244.0.6:80
```

Deployment'taki container şu şekilde tanımlı: `args: ["serve-hostname", "--http=true", "--port=8080"]`, `containerPort: 8080`.

a) Endpoint'ler dolu olduğuna göre selector sorunu var mı? Neden?
b) Sorun nedir ve hangi dosyada, hangi satırda düzeltilir?
c) Çözümü `port` değerini değiştirerek yapmak neden yanlıştır?

**D3.** (H5) Aşağıdaki container tanımında **iki** sorun var. Bulun.

```yaml
    resources:
      requests:
        cpu: 500m
        memory: 128m
      limits:
        cpu: 250m
        memory: 128Mi
```

**D4.** (H7) `kubectl get pods` çıktısı aşağıdadır (temsilî).

```text
NAME             READY   STATUS                       RESTARTS   AGE
api-5d8f7c-abc   0/1     CreateContainerConfigError   0          1m
web-6b7c9d-xyz   0/1     ImagePullBackOff             0          1m
bad-probe        0/1     CrashLoopBackOff             5          3m
ready-web-1      0/1     Running                      0          2m
```

Her satır için: (1) bir sonraki komutunuz, (2) en olası kök neden, (3) çözüm yönü.

**D5.** (H6, H2) Aşağıdaki CronJob manifest'inde **üç** hata var. Bulun.

```yaml
apiVersion: batch/v1beta1
kind: CronJob
metadata:
  name: tick
spec:
  schedule: "*/5 * * *"
  jobTemplate:
    spec:
      template:
        spec:
          restartPolicy: Always
          containers:
          - name: tick
            image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
            command: ["sh", "-c", "date"]
```

---

## Bölüm E — Komut Yazma

Yalnızca komutları yazın; modülde kullandığınız komut ve seçenekleri kullanın.

**E1.** (H2) İki komut yazın: (a) etkin context'in adını yazdıran; (b) etkin context'in varsayılan namespace'ini `lab04` yapan.

**E2.** (H2) `registry.k8s.io/e2e-test-images/agnhost:2.68.0` image'ıyla, 3 kopyalı `web` adlı bir Deployment'ın YAML iskeletini cluster'a **göndermeden** üretip `web.yaml` dosyasına yazan tek komutu yazın.

**E3.** (H3) `web` Deployment'ını 5 kopyaya ölçekleyen, sonra `web` container'ının image'ını `registry.k8s.io/e2e-test-images/agnhost:2.67.0` yapan, güncellemenin bitmesini bekleyen ve sürüm geçmişini gösteren dört komutu yazın.

**E4.** (H4) Üç komut yazın: (a) `app=web` label'ına sahip Pod'ları label'larıyla birlikte listeleyen; (b) `web` Service'inin arkasındaki EndpointSlice'ları listeleyen (`kubernetes.io/service-name` label'ını kullanın); (c) `web` Service'inin seçici ve endpoint bilgisini gösteren.

**E5.** (H5) (a) `GREETING="Merhaba M04"` içeren `web-config` adlı bir ConfigMap'i; (b) `DB_USER=app` ve `DB_PASSWORD='lab-parolasi-123'` içeren `db-secret` adlı bir Secret'ı komut satırından oluşturun; (c) `db-secret` içindeki `DB_PASSWORD` değerini çözülmüş olarak yazdırın.

**E6.** (H7) Üç komut yazın: (a) `bad-probe` Pod'unun bir önceki çalışmasının logunu gösteren; (b) `bad-probe` Pod'unun ayrıntısını ve Events bölümünü gösteren; (c) namespace'teki olayları zamana göre sıralı gösteren.

**E7.** (H6) (a) `tick` CronJob'unu beklemeden elle bir Job olarak çalıştıran (`tick-manual` adıyla); (b) aynı CronJob'u `kubectl patch` ile geçici olarak durduran komutu yazın.

---

## Bölüm F — Uygulamalı Görevler

Bu görevleri `kind-m04` cluster'ında, `lab04` namespace'inde kendiniz yapın. Her görev için çıktı olarak (1) kullandığınız dosya/komutlar, (2) doğrulama komutunun çıktısı ve (3) temizlik komutları istenir. Görevler bağımsızdır; her biri sonunda kendi oluşturduğu kaynakları siler.

**F1.** (H2, H3) **İki kopyalı Deployment.** `~/m04/quiz-f1/` dizininde `01-deploy.yaml` dosyası oluşturun: `quiz-web` adlı, 2 kopyalı, `app: quiz-web` label'lı, `registry.k8s.io/e2e-test-images/agnhost:2.68.0` image'ıyla `serve-hostname` (`--http=true --port=8080`) çalıştıran bir Deployment. Dizini tek komutla uygulayın; Deployment, ReplicaSet ve Pod'ları tek komutla listeleyin. Sonra bir Pod'u silin ve yenisinin geldiğini gösterin. Son olarak kopya sayısını **dosyada** 3'e çıkarıp yeniden uygulayın. Temizlik: dizindeki nesneleri silin.

**F2.** (H4, H5) **ConfigMap ile uygulama ve Service.** `quiz-cm` adlı bir ConfigMap'te `TITLE=Quiz` anahtarı olsun. `quiz-app` adlı 2 kopyalı bir Deployment (agnhost, `serve-hostname`, port 8080) `TITLE` değerini bu ConfigMap'ten ortam değişkeni olarak alsın; her container'da `requests` (`cpu: 50m`, `memory: 32Mi`) ve `limits` (`cpu: 100m`, `memory: 64Mi`) tanımlı olsun. `port: 80`, `targetPort: 8080` olan bir ClusterIP Service `quiz-app` oluşturun. `client` adlı bir test Pod'undan `curl` ile Service'e erişin; `kubectl exec deploy/quiz-app -- printenv TITLE` ile değeri doğrulayın. Ardından ConfigMap'teki değeri `Quiz2` yapıp çalışan Pod'larda değerin **değişmediğini** gösterin ve yeni değeri almalarını sağlayın. Temizlik: oluşturduğunuz her şeyi silin.

**F3.** (H5, H7) **Bellek limiti ve bozuk liveness probe.**

*Bölüm 1.* Aşağıdaki Pod'u oluşturun ve `OOMKilled` olduğunu, çıkış kodunu ve QoS sınıfını tek `kubectl get pod -o jsonpath` komutuyla gösterin:

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: memhog
spec:
  restartPolicy: Never
  containers:
  - name: memhog
    image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
    command: ["tail", "/dev/zero"]
    resources:
      requests:
        cpu: 100m
        memory: 64Mi
      limits:
        cpu: 100m
        memory: 64Mi
```

*Bölüm 2.* Aşağıdaki Pod'u oluşturun; `RESTARTS` sayısının arttığını ve Pod'un neden yeniden başlatıldığını `describe` çıktısı ile kanıtlayın. Sonra probe'u `tcpSocket` ile düzeltip Pod'u yeniden oluşturun.

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: bad-probe
spec:
  containers:
  - name: web
    image: registry.access.redhat.com/ubi10/httpd-24:10.3
    ports:
    - containerPort: 8080
    livenessProbe:
      httpGet:
        path: /healthz
        port: 8080
      periodSeconds: 3
```

Temizlik: iki Pod'u da silin.

**F4.** (H6) **Kalıcı veri.** `quiz-data` adlı, 100Mi, `ReadWriteOnce` bir PVC oluşturun (`storageClassName` yazmayın). PVC'nin durumunu görün ve nedenini açıklayın. Sonra bu PVC'yi `/data` yoluna bağlayan `quiz-writer` adlı bir Pod oluşturun (`ubi-minimal:10.3`, `command: ["sleep", "infinity"]`). `/data/index.html` dosyasına bir satır yazın, Pod'u silin, aynı manifest'ten yeniden oluşturun ve dosyanın hâlâ orada olduğunu gösterin. Aynı Pod'un `/tmp` altına yazdığınız bir dosyanın neden kaybolduğunu açıklayın. Temizlik: Pod'u ve PVC'yi silin.

---

## Bölüm G — Sorun Giderme Senaryosu

**G1.** (H7, H4) Bir meslektaşınız "shop servisine istemci Pod'undan `curl http://shop` ile ulaşamıyorum" diyor. Pod'lar `1/1 Running`. Şu çıktıları görüyorsunuz:

```text
kubectl get pods --show-labels
NAME         READY   STATUS    RESTARTS   AGE   LABELS
shop-7d4-a   1/1     Running   0          5m    app=shop,pod-template-hash=7d4
shop-7d4-b   1/1     Running   0          5m    app=shop,pod-template-hash=7d4

kubectl describe svc shop  (kısaltılmış)
Selector:   app=shop-web
Port:       http  80/TCP
TargetPort: 8080/TCP
Endpoints:  <none>
```

a) Hangi katmandan hangi katmana doğru ilerleyerek (Pod, Service, endpoint, port) nasıl teşhis edersiniz? Yukarıdaki çıktı hangi sonucu veriyor?
b) Kök neden nedir? Çözümü hangi dosyada nasıl yaparsınız ve kontrolünüz ne olur?
c) Bu hata kalıcı çözülene kadar Pod'ların `1/1 Running` olması neden yanıltıcıdır?

**G2.** (H7, H5) Yeni bir Deployment'ın Pod'u `Pending` durumunda kalıyor. `kubectl describe pod` Events bölümünde şuna benzer bir satır var (temsilî):

```text
Warning  FailedScheduling  ...  0/1 nodes are available: 1 Insufficient cpu.
```

Pod şablonunda `resources.requests.cpu: "100"` yazılı.

a) Bu olay ne anlama gelir; zamanlayıcı neden Pod'u hiçbir node'a atayamıyor?
b) `100` ile `100m` arasındaki fark nedir? Büyük olasılıkla ne yazılmak istenmişti?
c) Düzeltme dosyada mı yoksa canlı nesnede mi yapılmalı ve neden?

---

## Bölüm H — Mülakat Tarzı Sorular

Her soruya 1–2 dakikalık sözlü cevap verir gibi, kısa ve örnekli yanıtlayın.

**H1.** (H1) "Kubernetes'in bildirimsel (declarative) olması ne demek? 'İstenen durum' ve 'uzlaştırma' kavramlarını, bir Pod'u elle sildiğinizde ne olduğunu örnek vererek anlatın."

**H2.** (H3) "Neden Pod'u doğrudan çalıştırmak yerine Deployment kullanıyoruz? Deployment, ReplicaSet ve Pod arasındaki ilişki nedir?"

**H3.** (H4) "Bir Service'in arkasında hangi Pod'ların olduğuna nasıl karar verilir? Service var ama `Endpoints: <none>` görüyorsunuz; nasıl ilerlersiniz? EndpointSlice ile eski Endpoints API'si arasındaki fark nedir?"

**H4.** (H5) "Readiness, liveness ve startup probe'larını karşılaştırın. Yanlış yapılandırılmış bir liveness probe üretimde nasıl kesinti yaratır?"

**H5.** (H5) "`requests` ile `limits` arasındaki fark nedir? Bellek ve CPU limiti aşıldığında ne olur? QoS sınıfları nelerdir ve bellek daralınca hangi Pod'lar önce çıkarılır?"

**H6.** (H6) "Bir PVC `Pending` durumda kaldı. Bunun hata olup olmadığını nasıl anlarsınız? `WaitForFirstConsumer` neyi değiştirir ve `reclaimPolicy: Delete` ne demektir?"

**H7.** (H4) "Ingress ile OpenShift Route arasındaki fark nedir? Cluster'da Ingress denetleyicisi yoksa bir Ingress oluşturursanız ne olur? OpenShift'te bir Ingress oluşturursanız ne olur?"

**H8.** (H2) "`kubectl` ve cluster sürümleri arasındaki uyum kuralı nedir? `kubectl` v1.37 ile OpenShift 4.22 ve OpenShift 5.0 cluster'larına bağlanmak desteklenir mi? Ne yaparsınız?"
