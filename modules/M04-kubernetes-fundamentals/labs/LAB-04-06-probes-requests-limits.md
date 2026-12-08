# LAB-04-06 — Probe'lar ve Kaynak İstek/Limitleri

Bu labda readiness probe'unun bir Pod'u trafikten nasıl çıkarıp geri aldığını, liveness probe'unun bir container'ı nasıl yeniden başlattığını ve yanlış bir probe'un sağlıklı bir uygulamayı nasıl bozduğunu görürsünüz; ardından çok yüksek bir kaynak isteğiyle `Pending`'i, düşük bir bellek limitiyle `OOMKilled`'ı kendi gözünüzle üretirsiniz.

| | |
|---|---|
| **Modül** | M04 — Kubernetes Temel Kavramları |
| **Seviye** | Seviye 0 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | ENV-02 — Podman üzerinde `kind` · ENV-00 Developer Sandbox · ENV-01 OpenShift Local |
| **Gerekli yetki** | Namespace düzeyi (Adım 6'daki `kubectl describe node` yerelde cluster-admin ister; Sandbox'ta atlanır) |
| **Öğrenci başına ortam** | Kendi `kind` cluster'ı veya kendi Sandbox projesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## Amaç

Bu lab sonunda:

- Readiness ve liveness probe'larını **tanımlayabilecek**, aralarındaki farkı gözleme dayanarak **açıklayabileceksiniz**.
- Readiness başarısızken Pod'un Service endpoint'lerinden çıktığını, liveness başarısızken container'ın yeniden başlatıldığını **gösterebileceksiniz**.
- Yanlış yapılandırılmış bir liveness probe'unun yol açtığı yeniden başlatma döngüsünü **teşhis edebileceksiniz**.
- `requests` ve `limits` **tanımlayabilecek**; `Pending` (`Insufficient cpu`) ve `OOMKilled` durumlarının nedenini **açıklayabileceksiniz**.
- Pod'ların QoS sınıfını **okuyabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** 30 dk · **Temizlik:** 3 dk + challenge (isteğe bağlı) 10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-04-05` tamamlandı.
- [ ] Ders notunun 5.13 ve 5.14 bölümlerini okudunuz.
- [ ] Ön kontrol:

```bash
kubectl config current-context
kubectl config view --minify -o jsonpath='{..namespace}'; echo
kubectl get all
```

Beklenen: `kind-m04`, `lab04`, `No resources found…`

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-02 — `kind` | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, `kind` v0.33.0 / Kubernetes v1.37.0, 2026-12-08) | Bellek limiti rootless Podman içindeki `kind` node'unda uygulandı (`memhog` 20 saniyede `OOMKilled`). macOS/Windows'ta denenmedi. |
| ENV-00 Developer Sandbox | DOCUMENTED (doğrulanmadı) | Adım 6'da ResourceQuota, aşırı isteği zamanlamadan **önce** reddeder (Pod hiç oluşmaz, `exceeded quota` hatası); `describe node` yetkisi yoktur. LimitRange istek/limit yazmayan Pod'lara varsayılan değer atar, bu yüzden QoS sınıfları farklı çıkabilir. |
| ENV-01 OpenShift Local | DOCUMENTED (doğrulanmadı) | Adım 6'da node kapasitesi farklıdır; `cpu: "100"` yine de karşılanamaz. |

## Senaryo

Bir web uygulaması açılırken birkaç saniye hazır değil ama Service ona hemen trafik gönderiyor; kullanıcılar hata görüyor. Başka bir uygulama ara sıra kilitleniyor ve kimse fark etmiyor. Üçüncüsü bellek sızdırıyor ve aynı node'daki komşularını etkiliyor. Bu labda Kubernetes'in bu üç soruna verdiği cevapları (readiness, liveness, limits) tek tek deneyecek ve her birinin **yanlış** kullanıldığında ne olduğunu da göreceksiniz.

Oluşturulacaklar: `ready-web` Deployment'ı ve Service'i, `client` test Pod'u, `liveness`, `bad-probe`, `greedy`, `memhog` Pod'ları; `~/m04/lab-04-06/` dizininde manifest'ler. Temizlikte hepsi silinir.

```mermaid
flowchart LR
    subgraph R["Readiness başarısız"]
        R1["Pod: Running, READY 0/1"] -->|"endpoint'ten çıkarılır"| R2["Trafik almaz, yeniden başlatılmaz"]
    end
    subgraph L["Liveness başarısız"]
        L1["Container"] -->|"kubelet öldürür"| L2["RESTARTS +1"]
    end
    subgraph M["Bellek limiti aşıldı"]
        M1["Container"] -->|"çekirdek öldürür"| M2["OOMKilled, kod 137"]
    end
```

## Adımlar

### Adım 1 — Readiness probe'lu bir uygulama

> **İpucu:** Bu labdaki `<<'EOF'` dosyalarının hazır kopyaları kurs reposunda `modules/M04-kubernetes-fundamentals/labs/files/lab-04-06/` klasöründedir. Dosyaları yine kendiniz yazın; bir hata ararken kendi dosyanızı hazır kopyayla karşılaştırın: `REPO=~/openshift` (repoyu klonladığınız dizin) ve ardından `diff -u ready-web.yaml "$REPO/modules/M04-kubernetes-fundamentals/labs/files/lab-04-06/ready-web.yaml"`. Çıktı boşsa iki dosya aynıdır.

```bash
mkdir -p ~/m04/lab-04-06 && cd ~/m04/lab-04-06
cat > ready-web.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ready-web
  labels:
    app: ready-web
spec:
  replicas: 2
  selector:
    matchLabels:
      app: ready-web
  template:
    metadata:
      labels:
        app: ready-web
    spec:
      containers:
      - name: web
        image: registry.access.redhat.com/ubi10/httpd-24:10.3
        ports:
        - containerPort: 8080
        readinessProbe:
          httpGet:
            path: /ready.html
            port: 8080
          periodSeconds: 5
          failureThreshold: 1
        resources:
          requests:
            cpu: 50m
            memory: 32Mi
          limits:
            cpu: 200m
            memory: 128Mi
        volumeMounts:
        - name: html
          mountPath: /var/www/html
      volumes:
      # An empty, writable directory that lives as long as the Pod
      - name: html
        emptyDir: {}
---
apiVersion: v1
kind: Service
metadata:
  name: ready-web
spec:
  selector:
    app: ready-web
  ports:
  - port: 80
    targetPort: 8080
EOF
kubectl apply -f ready-web.yaml
kubectl run client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
sleep 20
kubectl get pods -l app=ready-web
```

**Açıklama:**

- `readinessProbe.httpGet` kubelet'in her 5 saniyede bir (`periodSeconds: 5`) container'ın 8080 portuna `GET /ready.html` göndermesini sağlar. 200–399 arası bir yanıt "hazır" demektir. `failureThreshold: 1` tek başarısızlıkta "hazır değil" sayılmasını sağlar (gözlemi hızlandırmak için; varsayılan 3).
- `emptyDir` Pod oluşturulurken açılan boş ve yazılabilir bir dizindir; Pod silinince yok olur. httpd'nin içerik dizinine bağlanır; böylece `/ready.html` dosyasını Pod içinde kendiniz oluşturup silersiniz.
- `resources` istek ve limitleri tanımlar (Adım 6–8).
- Tek dosyada iki nesne var (`---`); `client` Pod'u LAB-04-04'teki test istemcisinin buyurgan halidir.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
NAME                         READY   STATUS    RESTARTS   AGE
ready-web-5d455645b6-262wl   0/1     Running   0          21s
ready-web-5d455645b6-pn5wm   0/1     Running   0          21s
```

Pod'lar `Running` ama `READY 0/1`: süreç çalışıyor, ama `/ready.html` yok, httpd `404` döndürüyor, probe başarısız. Nedeni görün:

```bash
kubectl describe pod -l app=ready-web --show-events=true | grep 'Readiness probe failed'
kubectl describe service ready-web | grep Endpoints
kubectl exec client -- curl -sS --max-time 3 http://ready-web
```

**Açıklama:** `kubectl describe` bir label seçiciyle (`-l`) birden çok nesneyi anlatırken, `kubectl` 1.37'de Events bölümünü varsayılan olarak **göstermez**; `--show-events=true` bunu açar. (Tek bir Pod'u adıyla `describe` ettiğinizde Events her zaman görünür.)

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; ilk komutun çıktısı sadeleştirildi):**

```text
  Warning  Unhealthy  2m22s (x2 over 2m23s)  kubelet  spec.containers{web}: Readiness probe failed: Get "http://10.244.0.72:8080/ready.html": dial tcp 10.244.0.72:8080: connect: connection refused
  Warning  Unhealthy  22s (x23 over 2m17s)   kubelet  spec.containers{web}: Readiness probe failed: HTTP probe failed with statuscode: 404
  ...
Endpoints:                
curl: (7) Failed to connect to ready-web port 80 after 1 ms: Could not connect to server
command terminated with exit code 7
```

İlk olay (`connection refused`), httpd daha portu açmadan yapılan sınamadır; sonrakiler `404`'tür: httpd çalışıyor ama `/ready.html` yok.

**Yorum:** Hazır olmayan Pod'lar Service'in endpoint listesine **girmez**; bu yüzden Service'in arkasında hiç hedef yok ve bağlantı kurulamıyor. Pod'lar **yeniden başlatılmıyor** (`RESTARTS 0`): readiness'in görevi trafiği kesmektir, iyileştirmek değil.

### Adım 2 — Bir Pod'u hazır yapın, sonra geri alın

```bash
POD1=$(kubectl get pods -l app=ready-web -o jsonpath='{.items[0].metadata.name}')
kubectl exec "$POD1" -- sh -c 'echo "yanit veren: $HOSTNAME" > /var/www/html/index.html; echo ok > /var/www/html/ready.html'
sleep 6
kubectl get pods -l app=ready-web
kubectl describe service ready-web | grep Endpoints
for i in 1 2 3 4; do kubectl exec client -- curl -s http://ready-web; done
```

**Açıklama:** `sh -c '...'` Pod içinde iki dosya oluşturur: bir karşılama sayfası (Pod adını içerir) ve probe'un aradığı `ready.html`. Tek tırnak içindeki `$HOSTNAME` sizin shell'inizde değil, Pod içindeki shell'de açılır. 5 saniyelik probe aralığından sonra Pod hazır olur.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
NAME                         READY   STATUS    RESTARTS   AGE
ready-web-5d455645b6-262wl   1/1     Running   0          27s
ready-web-5d455645b6-pn5wm   0/1     Running   0          27s
Endpoints:                10.244.0.72:8080
yanit veren: ready-web-5d455645b6-262wl
yanit veren: ready-web-5d455645b6-262wl
yanit veren: ready-web-5d455645b6-262wl
yanit veren: ready-web-5d455645b6-262wl
```

httpd UID 1001 ile çalışır ve `emptyDir`'e sorunsuz yazar (`sh -c` komutu hatasız döndü).

Bütün istekler tek hazır Pod'a gidiyor. Şimdi o Pod'u "hazır değil" yapın:

```bash
kubectl exec "$POD1" -- rm /var/www/html/ready.html
sleep 6
kubectl get pods -l app=ready-web
kubectl describe service ready-web | grep Endpoints
```

Beklenen: İki Pod da yine `0/1`, `Endpoints` boş, `RESTARTS` hâlâ `0` (provada böyle). Gerçek uygulamalarda readiness uç noktası "veritabanı bağlantım hazır mı, önbelleğim ısındı mı?" sorusuna cevap verir; aşırı yük altında geçici olarak "hazır değilim" diyerek trafikten çekilebilir.

> **Not:** `kubectl get endpointslices -l kubernetes.io/service-name=ready-web -o yaml` çıktısında hazır olmayan Pod'ların IP'leri de bulunur, ama `conditions.ready: false` olarak işaretlenir (provada tek Pod hazırken: `10.244.0.72 ready=true`, `10.244.0.73 ready=false`). `kube-proxy` yalnızca hazır olanlara trafik gönderir. `kubectl describe service` çıktısındaki `Endpoints` satırı yalnızca hazır olanları gösterir.

### Adım 3 — Liveness probe: kilitlenen uygulama

Kubernetes belgelerindeki örneğin bir benzerini çalıştırın. agnhost'un `liveness` alt komutu ilk 10 saniye `/healthz` için `200`, sonra hep `500` döndüren bir sunucudur; "bir süre sonra kilitlenen uygulama"yı taklit eder.

```bash
cat > liveness-pod.yaml <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: liveness
spec:
  containers:
  - name: liveness
    image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
    args: ["liveness"]
    livenessProbe:
      httpGet:
        path: /healthz
        port: 8080
      initialDelaySeconds: 3
      periodSeconds: 3
EOF
kubectl apply -f liveness-pod.yaml
kubectl get pod liveness -w
```

**Açıklama:** `livenessProbe` 3 saniye bekledikten sonra her 3 saniyede bir `/healthz`'yi sınar. Varsayılan `failureThreshold` 3 olduğu için art arda üç başarısızlıktan sonra kubelet container'ı öldürür ve `restartPolicy: Always` gereği yeniden başlatır. `-w` ile `RESTARTS` sütununun arttığını izleyin; yaklaşık bir buçuk dakika sonra `Ctrl+C` ile çıkın.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; ilk iki `ContainerCreating` satırı çıkarıldı):**

```text
NAME       READY   STATUS              RESTARTS   AGE
liveness   1/1     Running             0          0s
liveness   1/1     Running             1 (0s ago)   18s
liveness   1/1     Running             2 (0s ago)   36s
liveness   1/1     Running             3 (0s ago)   54s
liveness   0/1     CrashLoopBackOff    3 (1s ago)   73s
```

```bash
kubectl describe pod liveness | tail -n 8
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; son iki satır kısaltıldı):**

```text
  Warning  Unhealthy  18s (x12 over 78s)  kubelet            spec.containers{liveness}: Liveness probe failed: HTTP probe failed with statuscode: 500
  Normal   Killing    18s (x4 over 72s)   kubelet            spec.containers{liveness}: Container liveness failed liveness probe, will be restarted
  Warning  BackOff    17s (x2 over 18s)   kubelet            spec.containers{liveness}: Back-off restarting failed container liveness in pod liveness_lab04(...)
```

**Yorum:** Uygulama gerçekten "bozulduğunda" kubelet onu yeniden başlatarak kendiliğinden iyileştirir. Yeniden başlatmalar sıklaşınca kubelet bekleme süresini uzatır; bu sırada durum `CrashLoopBackOff` görünür.

### Adım 4 — Yanlış liveness probe: sağlıklı uygulamayı öldürmek

httpd tamamen sağlıklı çalışırken liveness probe'unu var olmayan bir yola bakacak şekilde yazın:

```bash
cat > bad-probe-pod.yaml <<'EOF'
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
EOF
kubectl apply -f bad-probe-pod.yaml
sleep 45
kubectl get pod bad-probe
kubectl logs bad-probe --previous | tail -n 3
```

**Açıklama:** httpd'de `/healthz` diye bir sayfa yok; her sınama `404` alır. Uygulamada hiçbir sorun olmamasına rağmen kubelet onu düzenli olarak öldürür. `logs --previous` öldürülen container'ın son satırlarını gösterir; uygulamanın kendisi bir hata yazmamıştır (veya yalnızca `404` erişim kayıtları görürsünüz).

Beklenen: `RESTARTS` 1 veya daha fazla; Events'te `Liveness probe failed: HTTP probe failed with statuscode: 404`.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
NAME        READY   STATUS    RESTARTS      AGE
bad-probe   1/1     Running   3 (18s ago)   45s
10.244.0.1 - - [08/Dec/2026:08:11:30 +0000] "GET /healthz HTTP/1.1" 404 196 "-" "kube-probe/1.37"
10.244.0.1 - - [08/Dec/2026:08:11:33 +0000] "GET /healthz HTTP/1.1" 404 196 "-" "kube-probe/1.37"
[Tue Dec 08 08:11:33.697343 2026] [mpm_event:notice] [pid 1:tid 1] AH00491: caught SIGTERM, shutting down
```

`logs --previous` çıktısında kubelet'in sınama istekleri (`kube-probe/1.37`, yanıt `404`) ve kubelet'in gönderdiği `SIGTERM` ile httpd'nin düzgün kapanışı görünür: uygulama hiçbir hata yazmadı, onu öldüren yanlış yapılandırılmış probe'dur. Events: `Container web failed liveness probe, will be restarted`.

Düzeltin: bu uygulamanın gerçek bir sağlık uç noktası yok, ama 8080 portunun açık olması "süreç yaşıyor" demek için yeterlidir. Dosyada `httpGet` bloğunu `tcpSocket` ile değiştirin:

```bash
cat > bad-probe-pod.yaml <<'EOF'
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
      tcpSocket:
        port: 8080
      periodSeconds: 3
EOF
kubectl delete pod bad-probe
kubectl apply -f bad-probe-pod.yaml
sleep 30
kubectl get pod bad-probe
```

**Açıklama:** Pod'un probe tanımı değiştirilemeyen bir alandır (LAB-04-02 Adım 6); bu yüzden Pod'u silip yeniden oluşturursunuz. Deployment kullansaydınız `apply` bunu sizin yerinize yuvarlanan güncellemeyle yapardı. `tcpSocket` probe'u yalnızca portta bir TCP bağlantısı kurulup kurulamadığına bakar.

Beklenen: `RESTARTS 0`, `Running` (provada 30 saniye sonra `1/1 Running 0`). httpd `SIGTERM`'i dinlediği için `kubectl delete pod bad-probe` agnhost Pod'larının aksine hemen (provada 0,4 saniyede) döner.

> **Not:** Labda aynı `bad-probe-pod.yaml` dosyasının üzerine yazıyorsunuz. Hazır kopyalarda bu iki hal ayrı dosyalardır: hatalı hal `labs/files/lab-04-06/bad-probe-pod.yaml`, düzeltilmiş hal `labs/files/lab-04-06/bad-probe-pod-fixed.yaml`. Karşılaştırırken düzeltilmiş dosyanızı `-fixed` olanla `diff -u` edin; ikisini birlikte `apply` etmeyin, aynı Pod'un iki farklı halidir.

> **Uyarı:** Gerçek hayatta en tehlikeli hata, liveness probe'unu veritabanı gibi bir dış bağımlılığa bağlamaktır: veritabanı yavaşladığında **bütün** uygulama Pod'ları aynı anda yeniden başlar ve kısa bir yavaşlama tam bir kesintiye dönüşür (ders notu 5.13).

### Adım 5 — Kaynak tanımlarını okuyun

```bash
kubectl get pod -l app=ready-web -o jsonpath='{.items[0].spec.containers[0].resources}{"\n"}'
for p in $(kubectl get pods -o name); do echo "$p: $(kubectl get $p -o jsonpath='{.status.qosClass}')"; done
```

**Açıklama:** İlk komut `ready-web` container'ının istek ve limitlerini JSON olarak yazar. Döngü namespace'teki her Pod'un QoS sınıfını yazar; `-o name` çıktıyı `pod/AD` biçiminde verir.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
{"limits":{"cpu":"200m","memory":"128Mi"},"requests":{"cpu":"50m","memory":"32Mi"}}
pod/bad-probe: BestEffort
pod/client: BestEffort
pod/liveness: BestEffort
pod/ready-web-5d455645b6-262wl: Burstable
pod/ready-web-5d455645b6-pn5wm: Burstable
```

`ready-web`'in isteği limitinden küçük → `Burstable`. Hiçbir şey yazmayan Pod'lar → `BestEffort`. `Guaranteed`'ı Adım 7'de göreceksiniz. (Sandbox'ta LimitRange varsayılan değer atadığı için `BestEffort` görmeyebilirsiniz.)

### Adım 6 — Karşılanamayan istek: `Pending`

```bash
kubectl run greedy --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --overrides='{"spec":{"containers":[{"name":"greedy","image":"registry.k8s.io/e2e-test-images/agnhost:2.68.0","resources":{"requests":{"cpu":"100"}}}]}}'
sleep 5
kubectl get pod greedy
kubectl describe pod greedy | tail -n 3
```

**Açıklama:** `--overrides` `kubectl run`'ın üreteceği Pod'un alanlarını JSON ile değiştirir; burada container'a 100 CPU çekirdeği **isteği** verirsiniz. Hiçbir node bu kadar boş kapasiteye sahip olmadığı için zamanlayıcı Pod'u yerleştiremez.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
pod/greedy created
NAME     READY   STATUS    RESTARTS   AGE
greedy   0/1     Pending   0          5s
  Type     Reason            Age   From               Message
  ----     ------            ----  ----               -------
  Warning  FailedScheduling  5s    default-scheduler  0/1 nodes are available: 1 Insufficient cpu. preemption: 0/1 nodes are available: 1 Preemption is not helpful for scheduling.
```

Node'un kapasitesine ve şu ana kadar ayrılmış isteklere bakın (yalnızca yerel cluster):

```bash
kubectl describe node m04-control-plane | grep -A 8 'Allocated resources'
```

**Açıklama:** `Allocated resources` bölümü, node'a zamanlanmış Pod'ların istek ve limitlerinin toplamını ve node kapasitesine oranını gösterir.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; 8 vCPU'lu VM):**

```text
Allocated resources:
  (Total limits may be over 100 percent, i.e., overcommitted.)
  Resource           Requests     Limits
  --------           --------     ------
  cpu                1050m (13%)  400m (5%)
  memory             354Mi (1%)   596Mi (1%)
  ephemeral-storage  0 (0%)       0 (0%)
```

`kind` node'u ana makinenin bütün CPU ve belleğini kapasite olarak görür (burada 8 CPU); kapasite sizin makinenize göre değişir. Zamanlayıcı **gerçek kullanıma değil isteklere** bakar: isteği 50m olan ama 2 çekirdek yakan bir Pod, zamanlayıcının gözünde 50m'dir.

> **ENV-00:** Sandbox'ta bu komut büyük olasılıkla node'a değil **kotaya** takılır: `kubectl run` hemen `exceeded quota` veya `maximum cpu usage per Container` hatasıyla reddedilir ve Pod hiç oluşmaz (doğrulanmadı). Bu da bir "istek" denetimidir, ama zamanlayıcıdan önce, kabul aşamasında yapılır.

```bash
kubectl delete pod greedy
```

### Adım 7 — Bellek limiti aşımı: `OOMKilled`

```bash
cat > memhog-pod.yaml <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: memhog
spec:
  restartPolicy: Never
  containers:
  - name: memhog
    image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
    # tail keeps everything it reads from /dev/zero in memory (no newline ever comes)
    command: ["tail", "/dev/zero"]
    resources:
      requests:
        cpu: 100m
        memory: 64Mi
      limits:
        cpu: 100m
        memory: 64Mi
EOF
kubectl apply -f memhog-pod.yaml
sleep 20
kubectl get pod memhog
kubectl get pod memhog -o jsonpath='{.status.containerStatuses[0].state.terminated.reason} {.status.containerStatuses[0].state.terminated.exitCode} {.status.qosClass}{"\n"}'
```

**Açıklama:**

- `tail /dev/zero` son 10 satırı tutmak için okuduğu her şeyi bellekte saklar; `/dev/zero` hiç satır sonu üretmediği için bellek kullanımı sürekli büyür. Bu, bellek sızdıran bir uygulamanın taklididir.
- `limits.memory: 64Mi` aşıldığı anda çekirdek süreci öldürür. `restartPolicy: Never` olduğu için container yeniden başlatılmaz; sonucu rahatça inceleyebilirsiniz.
- İstek = limit (hem CPU hem bellek) olduğu için QoS sınıfı `Guaranteed`'dır.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
pod/memhog created
NAME     READY   STATUS      RESTARTS   AGE
memhog   0/1     OOMKilled   0          21s
OOMKilled 137 Guaranteed
```

**Yorum:** Çıkış kodu 137 = 128 + 9, yani süreç `SIGKILL` (9) ile öldürüldü (M01, sinyaller). `OOMKilled` nedeni, container'ı öldürenin uygulamanın kendisi değil, bellek limitini uygulayan çekirdek olduğunu gösterir. `restartPolicy: Always` olsaydı (Deployment'ta olduğu gibi) bu, `RESTARTS` sayısı artan bir `CrashLoopBackOff` olarak görünürdü. CPU limiti aşıldığında ise süreç öldürülmez, yalnızca **kısılır** (yavaşlar).

> **Not:** Rootless Podman üzerindeki `kind`'da bellek limitinin uygulanması cgroup v2 devrine bağlıdır. 2026-12-08 RHEL 10.3 provasında limit uygulandı: container 2 saniye içinde `OOMKilled` oldu (challenge 3'teki Deployment'ta gözlendi). Kendi makinenizde `memhog` 20 saniyede `OOMKilled` olmazsa `kubectl get pod memhog` ile birkaç kez daha bakın; hâlâ `Running` ise limit uygulanmıyor olabilir: Pod'u silin ve durumu eğitmeninize bildirin.

## Doğrulama

Temizlikten önce:

```bash
kubectl get pods -l app=ready-web -o jsonpath='{range .items[*]}{.metadata.name} ready={.status.containerStatuses[0].ready} restarts={.status.containerStatuses[0].restartCount}{"\n"}{end}'
kubectl describe service ready-web | grep Endpoints
kubectl get pod liveness -o jsonpath='{.status.containerStatuses[0].restartCount}{"\n"}'
kubectl get pod memhog -o jsonpath='{.status.containerStatuses[0].state.terminated.reason}{"\n"}'
```

| Kontrol | Beklenen |
|---|---|
| `ready-web` Pod'ları | `ready=false restarts=0` (Adım 2 sonunda `ready.html` silindiği için) |
| `ready-web` endpoint'leri | Boş |
| `liveness` yeniden başlatma sayısı | 1 veya daha büyük |
| `memhog` | `OOMKilled` |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Pod `Running` ama hep `0/1` | Readiness probe başarısız (yol, port, uygulama hazır değil) | `kubectl describe pod` → `Readiness probe failed: ...` mesajı; yolu ve portu `curl` ile container içinden deneyin |
| `RESTARTS` sürekli artıyor, uygulama logunda hata yok | Liveness probe yanlış yapılandırılmış | Adım 4; probe yolunu/portunu düzeltin veya `tcpSocket` kullanın; `initialDelaySeconds`/`startupProbe` ile açılışa süre tanıyın |
| `Liveness probe failed: ... connect: connection refused` | Uygulama henüz dinlemiyor (yavaş açılış) veya port yanlış | `startupProbe` ekleyin veya `initialDelaySeconds` artırın |
| `The Pod "x" is invalid: spec.containers[0].resources.requests: Invalid value: "500m": must be less than or equal to cpu limit of 100m` | İstek limitten büyük | İsteği küçültün veya limiti büyütün |
| `0/1 nodes are available: 1 Insufficient cpu` / `Insufficient memory` | İstekler node kapasitesini aşıyor | İsteği küçültün; diğer Pod'ları silin |
| `exceeded quota` / `forbidden: maximum ... per Container` (Sandbox) | Proje kotası veya LimitRange | `kubectl describe quota`, `kubectl describe limitrange` |
| `memory: 128m` yazdım; `Warning: ... fractional byte value "128m" is invalid, must be an integer`, Pod `ContainerCreating`'de kalıyor, Events'te `FailedMount ... no space left on device` | `m` bellekte "mili" demektir; `Mi` yazılmalı. Provada Pod kabul edildi ama 0 baytlık bellek limiti nedeniyle servis hesabı volume'u bile yazılamadı | `128Mi`; Pod'u silip yeniden oluşturun |
| `memhog` `OOMKilled` olmuyor | Bellek limiti uygulanmıyor (rootless ortam) | Not kutusu (Adım 7) |
| `kubectl run greedy ... --overrides` JSON hatası | Tırnak veya parantez hatası | Komutu olduğu gibi kopyalayın; tek tırnaklar JSON'u shell'den korur |

## Temizlik

> **Uyarı (yıkıcı işlem):** Önce context'i kontrol edin.

```bash
kubectl config current-context
cd ~/m04/lab-04-06
kubectl delete -f ready-web.yaml -f liveness-pod.yaml -f bad-probe-pod.yaml -f memhog-pod.yaml --ignore-not-found
kubectl delete pod client greedy --ignore-not-found
kubectl get all
```

Beklenen: `No resources found in lab04 namespace.`

## Challenge

1. `ready-web` Deployment'ına, httpd'nin açılışı 20 saniye sürüyormuş gibi davranan bir senaryo için **startup probe** ekleyin: startup probe başarılı olana kadar liveness probe'unun çalışmadığını Events üzerinden gösterin.
2. `ready-web`'e bir **liveness** probe'u ekleyin, ama readiness ile **aynı** yolu (`/ready.html`) kullanın. `ready.html`'i sildiğinizde ne olur? Bu neden kötü bir tasarımdır?
3. `memhog` Pod'unu bir Deployment'a çevirin (`restartPolicy` alanını kaldırarak). `kubectl get pods -w` ile ne gördüğünüzü ve `kubectl describe pod` çıktısındaki `Last State` bölümünü açıklayın.

**İpucu 1:** `kubectl explain pod.spec.containers.startupProbe`; `exec` türünde ve `failureThreshold × periodSeconds` toplamı yeterli bir startup probe düşünün.
**İpucu 2:** Readiness "trafiği kes", liveness "öldür". İkisi aynı koşula bağlanırsa geçici bir "hazır değilim" durumu ne olur?
**İpucu 3:** Deployment'ta `restartPolicy` yalnızca `Always` olabilir.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~10 dk (httpd image önceki labdan önbellekte), Adım 3–4 ~10 dk, Adım 5–7 ~10 dk.
- **Vurgu (atlanamaz):** Readiness ile liveness farkını tahtada iki sütunla yazın ("trafiği keser / yeniden başlatır"). Adım 2'de endpoint listesinin değiştiğini ve `RESTARTS`'ın değişmediğini sınıfa özellikle gösterin. Sınıfa sorun: "Veritabanı 30 saniye yanıt vermezse readiness mi liveness mı başarısız olmalı?"
- **Takılma noktaları:** `$HOSTNAME`'in tek tırnak nedeniyle Pod içinde açılması (çift tırnakla yazan öğrenci kendi makinesinin adını görür); probe'un değiştirilemez alan olması (Pod'u silmek gerekir); `128m` / `128Mi`; `--overrides` JSON'u.
- **`OOMKilled`:** Adım 7 2026-12-08'de RHEL 10.3 GCP VM'inde rootless `kind` üzerinde çalıştı (`OOMKilled 137 Guaranteed`). macOS/Windows Podman machine'de denenmedi; orada limit uygulanmazsa Adım 7'yi projeksiyonda lab VM'inde gösterin.
- **`describe -l`:** `kubectl` 1.37'de birden çok nesneyi `describe` ederken Events gizlidir; Adım 1'deki `--show-events=true` bayrağını atlayan öğrenci boş çıktı görür.
- **Demo fikri:** Adım 6'dan sonra `kubectl describe node` çıktısındaki `Allocated resources` tablosunu açıp "zamanlayıcı neye bakıyor?" sorusunu sorun.
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3 GCP VM, rootless Podman 6.1.4, `kind` v0.33.0 |
| Ürün sürümleri | Kubernetes v1.37.0 (`kind` v0.33.0), `kubectl` v1.37.3, agnhost 2.68.0, `ubi10/httpd-24:10.3`, `ubi10/ubi-minimal:10.3` |
| Kanıt | Gerçek çıktılar lab metnindeki "Gerçek çıktı" bloklarında; prova özeti: [`evidence/README.md`](../evidence/README.md) (ayrı `evidence/LAB-04-06.md` dosyası yok); `OOMKilled` rootless `kind`'da çalıştı |
| Açık engeller | Sandbox'ta kota davranışı; macOS/Windows'ta bellek limiti — doğrulanmalı |

## Kaynaklar

- Liveness, readiness ve startup probe kavramları: <https://kubernetes.io/docs/concepts/configuration/liveness-readiness-startup-probes/> (2026-12-07)
- Probe yapılandırma görevi (agnhost `liveness` örneği, varsayılan değerler): <https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/> (2026-12-07)
- Container kaynak yönetimi (istek, limit, birimler, `OOMKilled`): <https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/> (2026-12-07)
- Pod QoS sınıfları: <https://kubernetes.io/docs/concepts/workloads/pods/pod-qos/> (2026-12-07)
- `emptyDir` volume: <https://kubernetes.io/docs/concepts/storage/volumes/#emptydir> (2026-12-07)
- agnhost `liveness` alt komutu: <https://github.com/kubernetes/kubernetes/blob/master/test/images/agnhost/README.md> (2026-12-07)
