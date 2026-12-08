# LAB-04-08 — PersistentVolumeClaim ve Ingress'e Giriş

Bu labda bir PersistentVolumeClaim ile kalıcı depolama talep eder, Pod silinip yeniden oluşturulduğunda verinin durduğunu kanıtlar ve aynı veriyi bir web sunucusuyla yayımlarsınız. Ardından bir Ingress nesnesi yazar, denetleyici olmadan hiçbir şey olmadığını görür ve isteğe bağlı olarak yerel bir Ingress denetleyicisiyle host adına göre yönlendirmeyi denersiniz.

| | |
|---|---|
| **Modül** | M04 — Kubernetes Temel Kavramları |
| **Seviye** | Seviye 0 |
| **Süre** | ~35 dk (isteğe bağlı Ingress denetleyicisi adımı +10 dk) |
| **Uyumlu ortamlar** | ENV-02 — Podman üzerinde `kind` (Ingress denetleyicisi isteğe bağlı) · ENV-00 Developer Sandbox ve ENV-01 OpenShift Local (Ingress'ten otomatik `Route` üretilir) |
| **Gerekli yetki** | Namespace düzeyi (PVC, Ingress). İsteğe bağlı denetleyici adımı: yerelde cluster-admin (node label'ı) ve ana makinede ek bir program. |
| **Öğrenci başına ortam** | Kendi `kind` cluster'ı veya kendi Sandbox projesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08; isteğe bağlı Adım 7 rootless Podman'da proxy aşamasında başarısız) |

## Amaç

Bu lab sonunda:

- Bir PVC ile kalıcı depolama **talep edebilecek**; PVC, PV ve StorageClass ilişkisini çıktılar üzerinden **açıklayabileceksiniz**.
- Pod silinip yeniden oluşturulduğunda PVC'deki verinin kaldığını, container dosya sistemindeki verinin kaybolduğunu **gösterebileceksiniz**.
- Bir Ingress nesnesi **yazabilecek**, Ingress kaynağı ile Ingress denetleyicisi arasındaki farkı **açıklayabileceksiniz**.
- (İsteğe bağlı) Host adına göre yönlendirilen bir isteği **doğrulayabileceksiniz**; OpenShift'te aynı Ingress'in `Route`'a dönüştüğünü **karşılaştırabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **PVC bölümü:** 15 dk · **Ingress bölümü:** 10 dk (+10 dk isteğe bağlı) · **Temizlik:** 5 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-04-07` tamamlandı.
- [ ] Ders notunun 5.11 ve 5.16 bölümlerini okudunuz.
- [ ] İsteğe bağlı Ingress adımı için ikinci bir terminal.
- [ ] Ön kontrol:

```bash
kubectl config current-context
kubectl config view --minify -o jsonpath='{..namespace}'; echo
kubectl get all,pvc,ingress
```

Beklenen: `kind-m04`, `lab04`, `No resources found…`

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-02 — `kind` (Linux) | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, rootless Podman 6.1.4, `kind` v0.33.0, 2026-12-08) | PVC bölümü ve Adım 6/8 çalıştı. İsteğe bağlı Adım 7 (cloud-provider-kind v0.12.0) rootless Podman'da **çalışmadı**: nesneler oluştu ve `ADDRESS` doldu, ama proxy container'ı yapılandırmasını alamadı ve `curl` `exit 56` verdi (Adım 7'deki uyarı). |
| ENV-02 — `kind` (macOS/Windows) | DOCUMENTED (doğrulanmadı) | cloud-provider-kind macOS'ta `sudo`, Windows'ta yönetici olarak çalıştırılmalıdır (kendi belgesi); bu kursta denenmedi. |
| ENV-00 Developer Sandbox | DOCUMENTED (doğrulanmadı) | Varsayılan StorageClass ve `volumeBindingMode` farklıdır (PVC hemen `Bound` olabilir). Ingress host'u cluster'ın uygulama alan adı altında olmalı; Adım 9'daki ENV-00/01 yolu. |
| ENV-01 OpenShift Local | DOCUMENTED (doğrulanmadı) | Ingress host'u `*.apps-crc.testing` altında olmalı; Adım 9. |

## Senaryo

Küçük bir ekibin web sitesinin içeriği yüklenen dosyalardan oluşuyor. Container'ın içine yazılan dosyalar her yeniden dağıtımda kayboluyor. Bu labda içeriği Pod'dan bağımsız yaşayan bir depolama alanına taşıyacak, ardından siteyi bir host adıyla dışarı açmanın Kubernetes yolunu (Ingress) ve OpenShift karşılığını (`Route`) göreceksiniz.

Oluşturulacaklar: `web-data` PVC'si (ve onun için otomatik oluşturulan PV); `writer` Pod'u; `web` Deployment'ı ve Service'i; `client` test Pod'u; `web` Ingress'i; `~/m04/lab-04-08/` dizininde manifest'ler. İsteğe bağlı adımda (Adım 7) ana makinenize `cloud-provider-kind` programı, Podman'da onun yönettiği proxy container'ları ve program tarafından cluster'a **kendiliğinden** eklenen nesneler: cluster genelinde varsayılan olarak işaretli `cloud-provider-kind` IngressClass'ı, Gateway API CRD'leri (özel kaynak tanımları), `cloud-provider-kind` GatewayClass'ı, `lab04` namespace'inde `kind-ingress-gateway` Gateway'i ve Ingress'inizden üretilen HTTPRoute'lar. Temizlikte hepsi silinir; **PVC silinince içindeki veri de silinir.**

```mermaid
flowchart LR
    U["İstemci<br/>Host: web.m04.test"] --> IC["Ingress denetleyicisi<br/>(isteğe bağlı: cloud-provider-kind)"]
    ING["Ingress web<br/>host web.m04.test, path /"] -.->|kuralları okur| IC
    IC --> SVC["Service web :80"]
    SVC --> POD["Pod (Deployment web)<br/>httpd :8080"]
    POD -->|/var/www/html| PVC["PVC web-data<br/>100Mi RWO"]
    PVC --> PV["PV (otomatik)"]
    SC["StorageClass standard<br/>rancher.io/local-path"] -.->|dinamik sağlama| PV
```

## Adımlar

### Bölüm A — Kalıcı depolama

### Adım 1 — StorageClass'a bakın

```bash
mkdir -p ~/m04/lab-04-08 && cd ~/m04/lab-04-08
kubectl get storageclass
kubectl get storageclass standard -o yaml | grep -E 'is-default-class|provisioner|reclaimPolicy|volumeBindingMode'
```

**Açıklama:** StorageClass cluster kapsamlı bir nesnedir (namespace'e ait değildir). `kind` `standard` adında, varsayılan olarak işaretlenmiş bir StorageClass ile gelir.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
NAME                 PROVISIONER             RECLAIMPOLICY   VOLUMEBINDINGMODE      ALLOWVOLUMEEXPANSION   AGE
standard (default)   rancher.io/local-path   Delete          WaitForFirstConsumer   false                  49m
      {"apiVersion":"storage.k8s.io/v1","kind":"StorageClass","metadata":{"annotations":{"storageclass.kubernetes.io/is-default-class":"true"},"name":"standard"},"provisioner":"rancher.io/local-path","reclaimPolicy":"Delete","volumeBindingMode":"WaitForFirstConsumer"}
    storageclass.kubernetes.io/is-default-class: "true"
provisioner: rancher.io/local-path
reclaimPolicy: Delete
volumeBindingMode: WaitForFirstConsumer
```

İlk uzun satır `kubectl.kubernetes.io/last-applied-configuration` açıklamasıdır: `kind` StorageClass'ı `kubectl apply` ile oluşturduğu için nesnenin JSON hali bir açıklamada durur ve `grep` onu da yakalar. Görmezden gelebilirsiniz.

| Alan | Anlamı |
|---|---|
| `(default)` / `is-default-class` | `storageClassName` yazmayan PVC'ler bu sınıfı kullanır |
| `provisioner: rancher.io/local-path` | PV'leri otomatik oluşturan sağlayıcı: veriyi node'daki bir dizinde tutar |
| `reclaimPolicy: Delete` | PVC silinince PV ve veri de silinir |
| `volumeBindingMode: WaitForFirstConsumer` | PV, PVC'yi kullanan ilk Pod zamanlanana kadar oluşturulmaz |

### Adım 2 — PVC oluşturun

> **İpucu:** Bu labdaki `<<'EOF'` dosyalarının hazır kopyaları kurs reposunda `modules/M04-kubernetes-fundamentals/labs/files/lab-04-08/` klasöründedir. Dosyaları yine kendiniz yazın; bir hata ararken kendi dosyanızı hazır kopyayla karşılaştırın: `REPO=~/openshift` (repoyu klonladığınız dizin) ve ardından `diff -u web-data-pvc.yaml "$REPO/modules/M04-kubernetes-fundamentals/labs/files/lab-04-08/web-data-pvc.yaml"`. Çıktı boşsa iki dosya aynıdır.

```bash
cat > web-data-pvc.yaml <<'EOF'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: web-data
  labels:
    app: web
spec:
  accessModes:
  - ReadWriteOnce
  resources:
    requests:
      storage: 100Mi
EOF
kubectl apply -f web-data-pvc.yaml
kubectl get pvc web-data
kubectl describe pvc web-data | tail -n 3
kubectl get pv
```

**Açıklama:** PVC bir taleptir: "100 MiB, tek node'dan okuma-yazma (`ReadWriteOnce`) bir disk istiyorum". `storageClassName` yazmadığınız için varsayılan sınıf (`standard`) kullanılır.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
persistentvolumeclaim/web-data created
NAME       STATUS    VOLUME   CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
web-data   Pending                                      standard       <unset>                 0s
  Type    Reason                Age   From                         Message
  ----    ------                ----  ----                         -------
  Normal  WaitForFirstConsumer  0s    persistentvolume-controller  waiting for first consumer to be created before binding
No resources found
```

**Yorum:** `Pending` burada bir hata **değildir**: `WaitForFirstConsumer` nedeniyle PV henüz oluşturulmadı (`kubectl get pv` boş). Bu tasarım, verinin Pod'un zamanlanacağı node'da oluşturulmasını sağlar.

### Adım 3 — PVC'yi kullanan bir Pod ve veriyi yazma

```bash
cat > writer-pod.yaml <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: writer
spec:
  containers:
  - name: writer
    image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
    command: ["sleep", "infinity"]
    volumeMounts:
    - name: data
      mountPath: /data
  volumes:
  - name: data
    persistentVolumeClaim:
      claimName: web-data
EOF
kubectl apply -f writer-pod.yaml
kubectl wait --for=condition=Ready pod/writer --timeout=90s
kubectl get pvc web-data
kubectl get pv
```

**Açıklama:** `volumes[].persistentVolumeClaim.claimName` Pod'u PVC'ye bağlar; `volumeMounts` onu container'da `/data` dizinine bağlar. `sleep infinity` container'ı sonsuza dek ayakta tutar (içine `exec` ile girip yazarsınız). Pod zamanlanınca sağlayıcı bir PV oluşturur ve PVC ona bağlanır.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
pod/writer created
pod/writer condition met
NAME       STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
web-data   Bound    pvc-9a6c836f-c1fb-4d47-b246-e63963354586   100Mi      RWO            standard       <unset>                 4s
NAME                                       CAPACITY   ACCESS MODES   RECLAIM POLICY   STATUS   CLAIM            STORAGECLASS   VOLUMEATTRIBUTESCLASS   REASON   AGE
pvc-9a6c836f-c1fb-4d47-b246-e63963354586   100Mi      RWO            Delete           Bound    lab04/web-data   standard       <unset>                          1s
```

PV'nin adı otomatik üretildi (`pvc-...`) ve `CLAIM` sütunu onu talep eden PVC'yi (`lab04/web-data`) gösteriyor. PV namespace'e ait değildir; PVC aittir.

Şimdi iki dosya yazın: biri PVC'ye, biri container'ın kendi dosya sistemine:

```bash
kubectl exec writer -- sh -c 'echo "<h1>Kalici veri</h1><p>Yazilma zamani: $(date)</p>" > /data/index.html'
kubectl exec writer -- sh -c 'echo "bu dosya gecici" > /tmp/gecici.txt'
kubectl exec writer -- cat /data/index.html /tmp/gecici.txt
kubectl exec writer -- df -h /data
```

**Açıklama:** `/data` PVC'dir; `/tmp` container'ın kendi (geçici) katmanıdır (M03). `df -h /data` bağlanan depolamayı gösterir; `kind`'da bu, node container'ının içindeki bir dizindir, bu yüzden boyut sütunlarında 100Mi değil node'un disk boyutunu görürsünüz: `local-path` sağlayıcısı boyutu zorlamaz.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
<h1>Kalici veri</h1><p>Yazilma zamani: Tue Dec  8 08:28:02 UTC 2026</p>
bu dosya gecici
Filesystem      Size  Used Avail Use% Mounted on
/dev/sda2       150G   35G  116G  24% /data
```

`Size` sütunu 100Mi değil, VM'in diskinin boyutudur (sizin değeriniz farklı olacaktır).

### Adım 4 — Pod'u silin, veriyi geri bulun

```bash
kubectl delete pod writer
kubectl get pvc web-data
kubectl apply -f writer-pod.yaml
kubectl wait --for=condition=Ready pod/writer --timeout=90s
kubectl exec writer -- cat /data/index.html
kubectl exec writer -- cat /tmp/gecici.txt
```

**Açıklama:** Pod silindi ama PVC `Bound` durumunda kaldı; PVC'nin yaşam döngüsü Pod'dan bağımsızdır. Aynı adla **yeni** bir Pod oluşturup aynı PVC'yi bağlarsınız.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
pod "writer" deleted from lab04 namespace
NAME       STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
web-data   Bound    pvc-9a6c836f-c1fb-4d47-b246-e63963354586   100Mi      RWO            standard       <unset>                 36s
pod/writer created
pod/writer condition met
<h1>Kalici veri</h1><p>Yazilma zamani: Tue Dec  8 08:28:02 UTC 2026</p>
cat: /tmp/gecici.txt: No such file or directory
command terminated with exit code 1
```

**Yorum:** PVC'deki dosya duruyor; container dosya sistemindeki dosya yeni Pod'la birlikte kayboldu. Kalıcı veri her zaman bir volume'a (PVC'ye) yazılmalıdır.

> **Not:** `kubectl delete pod writer` provada yaklaşık 31 saniye sürdü. Container'da PID 1 olarak çalışan `sleep infinity` `SIGTERM` sinyalini işlemez; kubelet 30 saniyelik bekleme süresinin (`terminationGracePeriodSeconds`) sonunda `SIGKILL` gönderir. Komut takılmadı; bekleyin. Aşağıdaki silme de aynı süreyi alır.

```bash
kubectl delete pod writer
```

### Adım 5 — Veriyi bir web sunucusuyla yayımlayın

```bash
cat > web.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  labels:
    app: web
spec:
  replicas: 1
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: web
    spec:
      containers:
      - name: web
        image: registry.access.redhat.com/ubi10/httpd-24:10.3
        ports:
        - containerPort: 8080
        readinessProbe:
          httpGet:
            path: /
            port: 8080
        volumeMounts:
        - name: data
          mountPath: /var/www/html
          readOnly: true
      volumes:
      - name: data
        persistentVolumeClaim:
          claimName: web-data
---
apiVersion: v1
kind: Service
metadata:
  name: web
  labels:
    app: web
spec:
  selector:
    app: web
  ports:
  - name: http
    port: 80
    targetPort: 8080
EOF
kubectl apply -f web.yaml
kubectl rollout status deployment/web
kubectl run client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
kubectl wait --for=condition=Ready pod/client --timeout=60s
kubectl exec client -- curl -s http://web
```

**Açıklama:** Aynı PVC bu kez httpd'nin içerik dizinine **salt okunur** bağlandı; web sunucusunun veriyi değiştirmesine gerek yok. `writer` Pod'unu sildiğiniz için PVC'yi kullanan tek Pod budur. (`ReadWriteOnce` aynı node'daki birden çok Pod'un bağlamasına izin verir, ama başka node'daki bir Pod bağlayamaz; tek node'lu `kind`'da bu fark görünmez.) `kubectl rollout status` Pod hazır olana kadar bekler; readiness probe `/` sayfasını, yani PVC'deki `index.html`'i sınar.

Beklenen: `<h1>Kalici veri</h1><p>Yazilma zamani: ...</p>`

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
deployment.apps/web created
service/web created
Waiting for deployment "web" rollout to finish: 0 of 1 updated replicas are available...
deployment "web" successfully rolled out
pod/client created
pod/client condition met
<h1>Kalici veri</h1><p>Yazilma zamani: Tue Dec  8 08:28:02 UTC 2026</p>
```

Deployment'ın Pod'unu silin ve aynı içeriğin yeni Pod'dan geldiğini görün:

```bash
kubectl delete pod -l app=web
kubectl wait --for=condition=Ready pod -l app=web --timeout=90s
sleep 5
kubectl exec client -- curl -s http://web
```

**Açıklama:** `kubectl wait ... pod -l app=web` yeni Pod'un readiness probe'u geçene kadar bekler; `sleep 5` Service'in endpoint listesinin ve kube-proxy kurallarının yeni Pod IP'sine güncellenmesine zaman tanır (LAB-04-04'teki "neden `sleep 5`" notu).

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
pod "web-5848f56f94-xtm2p" deleted from lab04 namespace
pod/web-5848f56f94-rp82r condition met
<h1>Kalici veri</h1><p>Yazilma zamani: Tue Dec  8 08:28:02 UTC 2026</p>
```

> **Not:** Bu adımın ilk sürümünde silmeden sonra `kubectl rollout status deployment/web` vardı. Provada bir denemede bu komut hiç beklemeden `successfully rolled out` yazdı (Deployment'ın durumu yeni Pod'u henüz yansıtmıyordu) ve hemen ardından gelen `curl` `command terminated with exit code 7` verdi. `rollout status` bir **sürüm geçişini** izlemek içindir; tek bir Pod'un yerine yenisinin gelmesini beklemek için `kubectl wait --for=condition=Ready` daha güvenilirdir. Yine de `exit code 7` görürseniz birkaç saniye bekleyip `curl` komutunu tekrarlayın.

### Bölüm B — Ingress

### Adım 6 — Ingress nesnesi yazın

```bash
cat > web-ingress.yaml <<'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: web
  labels:
    app: web
spec:
  rules:
  - host: web.m04.test
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: web
            port:
              number: 80
EOF
kubectl apply -f web-ingress.yaml
kubectl get ingress web
kubectl get ingressclass
```

**Açıklama:** Ders notunun 5.11 bölümündeki Ingress: `web.m04.test` host adıyla gelen ve yolu `/` ile başlayan istekler `web` Service'inin 80 portuna gider. `.test` üst düzey alan adı test için ayrılmıştır; gerçek DNS'te çözülmez (M02). `ingressClassName` yazılmadı; cluster'da varsayılan bir Ingress sınıfı olsaydı o kullanılırdı.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
ingress.networking.k8s.io/web created
NAME   CLASS    HOSTS          ADDRESS   PORTS   AGE
web    <none>   web.m04.test             80      0s
No resources found
```

Bu noktada `kubectl get gatewayclass` çalıştırırsanız `error: the server doesn't have a resource type "gatewayclass"` alırsınız (provada görüldü): Gateway API türleri henüz cluster'da tanımlı değil.

**Yorum:** Ingress nesnesi **oluşturuldu** (API sunucusu onu kabul etti ve etcd'ye yazdı), ama `ADDRESS` boş ve cluster'da hiç `IngressClass` yok. Çünkü `kind`'da hazır kurulu bir **Ingress denetleyicisi** yoktur. Ingress yalnızca bir kural listesidir; kuralları okuyup trafiği taşıyacak bir program olmadan hiçbir şey olmaz (ders notu 5.11, "iki ayrı parça"). OpenShift'te bu denetleyici (router) hazır gelir.

### Adım 7 — (İsteğe bağlı, ENV-02) Yerel Ingress denetleyicisi: cloud-provider-kind

> **Uyarı — isteğe bağlı ve deneysel:** `kind` belgeleri Ingress için ayrı bir program olan **cloud-provider-kind**'ı önerir (v0.9.0 ve sonrası Ingress'i yerleşik olarak destekler). Bu program ana makinenizde çalışır, Podman'a bağlanır ve her Ingress/LoadBalancer için bir proxy container'ı açar. Kendi belgesi projeyi "çok alfa" olarak tanımlar ve esas olarak Docker ile Linux'ta test edildiğini söyler. Ana makinenize ek bir program kurar.
>
> **Rootless Podman provasının sonucu (RHEL 10.3 GCP VM, Podman 6.1.4, 2026-12-08): çalışmadı.** Kurulum, cluster'a bağlanma, Gateway API nesnelerinin oluşması ve Ingress'in `ADDRESS` alması başarılı oldu; ancak proxy container'ı (Envoy) yapılandırmasını programdan alamadı ve hiç dinleyici (listener) açmadı. Bu yüzden 7d'deki `curl` istekleri `exit 56` (bağlantı sıfırlandı) ile bitti. Neden: program, proxy'ye yapılandırma gönderdiği sunucuyu (xDS) ana makinenin birincil IP adresinde açıyor ve proxy'ye bu adresi veriyor. Rootless Podman'ın ağ katmanı (`pasta`) ana makinenin IP adresini container'ın ağ ad alanına da kopyaladığı için, container'dan bu adrese giden bağlantı ana makineye değil container'ın kendisine gider ve reddedilir (provada `Connection refused` görüldü). Bu kursun sınıf ortamında (rootless Podman) **Adım 7'yi atlayın**; Ingress'in çalışan halini Adım 9'da OpenShift'te görürsünüz. Aşağıdaki komutlar ve gerçek çıktılar, programın cluster'da neler oluşturduğunu göstermek için bırakıldı; isterseniz okuyup Adım 8'e geçin.

**7a. Kurun (Linux amd64; diğer platformlar için dosya adındaki `linux_amd64` kısmını `linux_arm64`, `darwin_arm64`, `darwin_amd64` olarak değiştirin):**

```bash
mkdir -p ~/m04/cpk && cd ~/m04/cpk
curl -LO https://github.com/kubernetes-sigs/cloud-provider-kind/releases/download/v0.12.0/cloud-provider-kind_0.12.0_linux_amd64.tar.gz
curl -LO https://github.com/kubernetes-sigs/cloud-provider-kind/releases/download/v0.12.0/cloud-provider-kind_0.12.0_checksums.txt
sha256sum --check --ignore-missing cloud-provider-kind_0.12.0_checksums.txt
tar -xzf cloud-provider-kind_0.12.0_linux_amd64.tar.gz
sudo install -o root -g root -m 0755 cloud-provider-kind /usr/local/bin/cloud-provider-kind
cd ~/m04/lab-04-08
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):** (`sha256sum` ve arşiv içeriği, `tar -tzf` ile):

```text
cloud-provider-kind_0.12.0_linux_amd64.tar.gz: OK
LICENSE
README.md
cloud-provider-kind
```

**Açıklama:** v0.12.0, 2026-10-02 tarihli son sürümdür. `--ignore-missing` özet dosyasındaki, indirmediğiniz diğer platformların satırlarını atlar; beklenen çıktı `cloud-provider-kind_0.12.0_linux_amd64.tar.gz: OK`. macOS'ta `sha256sum` yerine `shasum -a 256 --check --ignore-missing cloud-provider-kind_0.12.0_checksums.txt` kullanın. `tar -xzf` arşivi açar; arşivin kökünde `LICENSE`, `README.md` ve çalıştırılabilir `cloud-provider-kind` dosyası vardır. `install` dosyayı doğru izinlerle `/usr/local/bin`'e kopyalar (LAB-04-01'deki `kubectl` kurulumuyla aynı yöntem). macOS'ta `-o root -g root` yerine `-o root -g wheel` yazın.

**7b. Tek node'lu cluster için hazırlık:**

```bash
kubectl label node m04-control-plane node.kubernetes.io/exclude-from-external-load-balancers-
```

**Açıklama:** Kubernetes, control plane node'larını dış yük dengeleyicilerin dışında tutmak için onlara bu label'ı koyabilir. Tek node'lu cluster'da iş yükleri de control plane node'unda çalıştığı için cloud-provider-kind belgesi label'ın kaldırılmasını ister. Label adının sonundaki `-` onu siler.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
label "node.kubernetes.io/exclude-from-external-load-balancers" not found.
node/m04-control-plane not labeled
```

`kind` v0.33.0 ile oluşturulan cluster'da bu label **hiç yoktu**; komut hata vermeden (çıkış kodu 0) "bulunamadı" der. Bu durumda yapılacak bir şey yoktur ve temizlikte label'ı geri koymanız da gerekmez. Başka bir `kind` sürümünde label varsa komut `node/m04-control-plane unlabeled` yazar.

**7c. İkinci terminalde denetleyiciyi başlatın** ve açık bırakın:

```bash
export KIND_EXPERIMENTAL_PROVIDER=podman
cloud-provider-kind --enable-lb-port-mapping
```

**Açıklama:** Program bütün `kind` cluster'larınızı izler. `--enable-lb-port-mapping` her proxy container'ının portunu ana makinede rastgele bir porta yayımlar; rootless Podman'da ve macOS/Windows'ta proxy'nin IP'sine ana makineden doğrudan erişilemediği için bu yol kullanılır. macOS'ta belgeye göre `sudo` ile çalıştırılmalıdır (`sudo -E cloud-provider-kind --enable-lb-port-mapping`; `-E` ortam değişkenlerini korur). Çıktıda şu tür satırlar görmelisiniz (provadan, kısaltılmış):

```text
I1208 08:30:06.262224  105244 app.go:207] Using podman provider due to KIND_EXPERIMENTAL_PROVIDER
enabling experimental podman provider
I1208 08:30:07.467202  105244 controller.go:169] "Connected successfully" cluster="m04" host="https://127.0.0.1:46865"
I1208 08:30:07.467255  105244 controller.go:96] "Creating new cloud provider" cluster="m04"
```

Rootless Podman'da sorunun izi de bu çıktıdadır: `"XDS management server listening" logger="gateway" address="..."` satırındaki adres ana makinenin birincil IP'sidir ve proxy container'ı bu adrese ulaşamaz (yukarıdaki uyarı).

> **Not — program cluster'a neler ekler:** cloud-provider-kind v0.12.0 Ingress'i kendisi işlemez; her Ingress'i Gateway API nesnelerine çevirir. Varsayılan ayarlarla (`--enable-default-ingress=true`, `--gateway-channel standard`) başlar başlamaz cluster'a Gateway API CRD'lerini kurar, `cloud-provider-kind` adlı bir GatewayClass ve **varsayılan olarak işaretli** `cloud-provider-kind` adlı bir IngressClass oluşturur. Bir Ingress gördüğünde o namespace'te `kind-ingress-gateway` adlı bir Gateway ve her host için bir HTTPRoute oluşturur. HTTPRoute'lar Ingress'e aittir ve Ingress silinince silinir; IngressClass, GatewayClass, Gateway ve CRD'ler ise **program durdurulsa da cluster'da kalır**. Bunları temizlikte elle silersiniz. Gateway API'nin kendisi M14'te.

**7d. Birinci terminalde sonucu izleyin:**

```bash
kubectl get ingress web -w
```

`ADDRESS` sütununa bir IP gelince `Ctrl+C`. Programın oluşturduğu nesnelere bakın:

```bash
kubectl get ingressclass
kubectl get gatewayclass
kubectl get gateway,httproute -n lab04
```

**Açıklama:** `get ingressclass` Adım 6'da boştu; şimdi `cloud-provider-kind` sınıfını görürsünüz. `gatewayclass`, `gateway` ve `httproute` türleri Gateway API CRD'leri kurulduğu için artık cluster'ın bildiği türlerdir; Adım 6'da bu komutlar `the server doesn't have a resource type` hatası verirdi.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):** (`ADDRESS` program başladıktan yaklaşık 15 saniye sonra doldu):

```text
NAME   CLASS    HOSTS          ADDRESS                           PORTS   AGE
web    <none>   web.m04.test   10.89.0.8,fc00:f853:ccd:e793::8   80      94s
NAME                            CONTROLLER                            PARAMETERS   AGE
cloud-provider-kind (default)   kind.sigs.k8s.io/ingress-controller   <none>       7s
NAME                  CONTROLLER                            ACCEPTED   AGE
cloud-provider-kind   kind.sigs.k8s.io/gateway-controller   True       7s
NAME                                                     CLASS                 ADDRESS     PROGRAMMED   AGE
gateway.gateway.networking.k8s.io/kind-ingress-gateway   cloud-provider-kind   10.89.0.8   True         7s

NAME                                                 HOSTNAMES          AGE
httproute.gateway.networking.k8s.io/web-1429ad3fc2   ["web.m04.test"]   5s
```

İlk satır `kubectl get ingress web` çıktısıdır (`-w` yerine). `ADDRESS` sütununda proxy container'ının `kind` Podman ağındaki IPv4 ve IPv6 adresleri görünür. Dikkat: Ingress'in `CLASS` sütunu `<none>` kaldı. Varsayılan IngressClass yalnızca **sonradan oluşturulan** Ingress'lere yazılır; sizin Ingress'iniz sınıf oluşmadan önce yazıldı. `IngressClass` listesindeki `(default)` ifadesi ve `kubectl get ingressclass cloud-provider-kind -o yaml` çıktısındaki `ingressclass.kubernetes.io/is-default-class: "true"` açıklaması bu sınıfın varsayılan olduğunu gösterir. HTTPRoute'un adı Ingress adıyla başlar ve sonuna kısa bir ek alır (`web-1429ad3fc2`).

Ardından proxy container'ını ve ana makinedeki portunu bulun:

```bash
podman ps --filter name=kindccm --format 'table {{.Names}}\t{{.Ports}}'
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
NAMES                    PORTS
kindccm-gw-da19b450db51  0.0.0.0:38651->80/tcp, 0.0.0.0:33157->10000/tcp
```

Gateway için açılan proxy container'ının adı `kindccm-gw-` ile başlar. `->80/tcp`'ye eşlenen ana makine portunu (provada `38651`; sizinki farklı olacaktır) bir değişkene yazıp host adıyla istek gönderin:

```bash
INGRESS_PORT=38651
curl -s -H 'Host: web.m04.test' "http://localhost:${INGRESS_PORT}/"; echo
curl -s -o /dev/null -w '%{http_code}\n' -H 'Host: baska.m04.test' "http://localhost:${INGRESS_PORT}/"
```

**Açıklama:** `-H 'Host: web.m04.test'` isteğe bu host başlığını koyar; DNS kaydı olmadan host tabanlı yönlendirme böyle sınanır (M02, HTTP başlıkları). Proxy çalışsaydı ilk istek kurala uyar ve `Kalici veri` sayfasını döndürürdü; ikinci istek hiçbir kurala uymayan bir host kullanır.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):** (rootless Podman; `curl` çıkış kodları `echo " rc=$?"` ile eklendi):

```text
 rc=56
000
 rc=56
```

Her iki istek de `exit 56` ile bitti; eşleşmeyen host için HTTP kodu bu yüzden ölçülemedi (`000` = yanıt yok). Proxy'nin içinde yalnızca yönetim portu (10000) dinliyordu; loglarında `gRPC config stream to xds_cluster closed ... upstream connect error` uyarısı dakikalarca tekrarlandı. `curl` adresini `localhost` yerine `127.0.0.1` yapmak (M03'teki IPv6 tuzağı) sonucu değiştirmedi; sorun yayımlanan portta değil, proxy'nin yapılandırma alamamasındadır.

İşiniz bitince ikinci terminalde `Ctrl+C` ile cloud-provider-kind'ı durdurun. Provada program dururken proxy container'ını kendisi sildi (`"Cleaning up container"` satırı); `podman ps -a --filter name=kindccm` boş döndü.

### Adım 8 — Ingress'in nasıl işlendiğine bakın

```bash
kubectl describe ingress web
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):** (Adım 7 yapılmadan):

```text
Name:             web
Labels:           app=web
Namespace:        lab04
Address:          
Ingress Class:    <none>
Default backend:  <default>
Rules:
  Host          Path  Backends
  ----          ----  --------
  web.m04.test  
                /   web:80 (10.244.0.104:8080)
Annotations:    <none>
Events:         <none>
```

**Açıklama:** `Rules` bölümünde host, yol ve hedef Service:port üçlüsünü; `Backends` sütununda Service'in arkasındaki Pod IP'lerini görürsünüz. Adım 7'yi yaptıysanız `Address` dolu (provada `10.89.0.8,fc00:f853:ccd:e793::8`), yapmadıysanız boştur. Hedef Service'in endpoint'leri yoksa burada `<error: endpoints "web" not found>` gibi bir uyarı çıkar; bu, Ingress sorunlarını teşhis ederken ilk bakılacak yerdir.

### Adım 9 — OpenShift karşılaştırması: Ingress → Route (ENV-00 / ENV-01)

Bu adımı yalnızca OpenShift ortamında yapın; `kind` kullanıyorsanız okuyup geçin.

OpenShift'te Ingress'in `spec.rules[].host` alanı **zorunludur** ve host'un cluster'ın uygulama alan adı altında olması, router'ın onu hemen yayımlamasını sağlar. Önce alan adını bulun:

- **ENV-01 (OpenShift Local):** alan adı `apps-crc.testing`'dir. `web-ingress.yaml` içinde host'u `web-lab04.apps-crc.testing` yapın.
- **ENV-00 (Sandbox):** web console'da projenizdeki herhangi bir `Route`'un adresine bakın; adresin ilk noktadan sonraki kısmı alan adıdır. Host'u `web-<proje-adınız>.<alan-adı>` yapın (doğrulanmadı).

```bash
kubectl apply -f web-ingress.yaml
kubectl get ingress web
kubectl get routes
curl -s "http://$(kubectl get ingress web -o jsonpath='{.spec.rules[0].host}')/"; echo
```

**Açıklama:** `kubectl get routes` OpenShift'e özgü `Route` kaynağını listeler; Ingress'iniz için otomatik oluşturulmuş, adı `web-` ile başlayan bir Route görmelisiniz. Bu Route'u siz silmezsiniz; Ingress'i silince OpenShift onu da siler. Son komut Ingress'teki host'u okuyup ona istek gönderir.

**Örnek çıktı (ENV-01):**

```text
NAME   CLASS    HOSTS                        ADDRESS                            PORTS   AGE
web    <none>   web-lab04.apps-crc.testing   router-default.apps-crc.testing   80      5s
NAME        HOST/PORT                    PATH   SERVICES   PORT   TERMINATION   WILDCARD
web-x7k2p   web-lab04.apps-crc.testing   /      web        http                 None
<h1>Kalici veri</h1><p>Yazilma zamani: ...</p>
```

`Route` ayrıntısı (TLS türleri, `oc expose`) M07'de.

## Doğrulama

```bash
kubectl get pvc web-data -o jsonpath='{.status.phase}{"\n"}'
kubectl get pv -o jsonpath='{.items[?(@.spec.claimRef.name=="web-data")].status.phase}{"\n"}'
kubectl exec client -- curl -s http://web | grep -o 'Kalici veri'
kubectl get ingress web -o jsonpath='{.spec.rules[0].host} -> {.spec.rules[0].http.paths[0].backend.service.name}{"\n"}'
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
Bound
Bound
Kalici veri
web.m04.test -> web
```

| Kontrol | Beklenen |
|---|---|
| PVC | `Bound` |
| PVC'ye bağlı PV | `Bound` |
| Pod silinip yeniden oluşturulduktan sonra veri (Adım 4–5) | `Kalici veri` |
| Ingress kuralı | `web.m04.test -> web` (OpenShift'te kendi host'unuz) |
| Ingress ile sayfa (Adım 9 yapıldıysa) | `curl` `Kalici veri` sayfasını döndürdü (rootless Podman'da Adım 7 bu sonucu vermez) |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| PVC uzun süre `Pending`, Events: `waiting for first consumer` | `WaitForFirstConsumer`; onu kullanan Pod yok | Beklenen; Pod'u oluşturun |
| PVC `Pending`, Events: `no persistent volumes available ... and no storageClassName set` | Varsayılan StorageClass yok | `kubectl get sc`; `storageClassName` yazın |
| Pod `Pending`, Events: `persistentvolumeclaim "web-data" not found` | PVC adı yanlış veya başka namespace'te | `kubectl get pvc`; `claimName`'i düzeltin |
| `Multi-Attach error` / Pod başka node'da bağlayamıyor | `ReadWriteOnce` disk başka node'daki Pod'a bağlı | Tek node'lu `kind`'da görülmez; çok node'lu cluster'larda RWO'nun anlamı budur |
| httpd `403` veya Red Hat test sayfası döndürüyor | PVC'de `index.html` yok (Adım 3 atlandı) | `writer` Pod'uyla dosyayı yazın |
| `kubectl delete pvc` takılı kalıyor (`Terminating`) | PVC'yi kullanan bir Pod hâlâ var (koruma) | Önce Pod'u/Deployment'ı silin |
| Ingress `ADDRESS` boş | Ingress denetleyicisi yok veya çalışmıyor | Beklenen (Adım 6); Adım 7'de ikinci terminaldeki programın çalıştığından emin olun |
| Labı tekrar yaparken Adım 6'da `CLASS` sütununda `cloud-provider-kind` görünüyor | Önceki denemeden kalan varsayılan IngressClass | Temizlikteki `kubectl delete ingressclass cloud-provider-kind`; ardından Ingress'i silip yeniden oluşturun |
| `cloud-provider-kind`: `no nodes found for cluster` veya Podman'a bağlanamıyor | Sağlayıcı seçimi veya rootless erişim | `KIND_EXPERIMENTAL_PROVIDER=podman` ayarlı mı; `kind get clusters` çalışıyor mu; değilse Adım 7'yi atlayın ve eğitmeninize bildirin |
| `curl` Ingress portundan `404` döndürüyor | `Host` başlığı yazılmadı veya yanlış | `-H 'Host: web.m04.test'` |
| `curl` Ingress portundan `exit 56`, HTTP kodu `000` (rootless Podman) | Proxy container'ı (Envoy) yapılandırma sunucusuna (xDS) ulaşamıyor, dinleyici açmıyor; `podman logs kindccm-gw-...` içinde `upstream connect error` | Rootless Podman'da bilinen sınır (Adım 7 uyarısı); Adım 7'yi atlayın, Adım 9'u OpenShift'te yapın |
| `kubectl delete pod writer` ~30 saniye bekliyor | `sleep infinity` `SIGTERM`'i işlemez; kubelet bekleme süresi sonunda `SIGKILL` gönderir | Beklenen; bekleyin |
| OpenShift'te Route oluşmadı | Ingress'te `host` yok | `spec.rules[].host` zorunludur (Adım 9) |

## Temizlik

> **Uyarı (yıkıcı işlem):** PVC silindiğinde `reclaimPolicy: Delete` nedeniyle PV ve içindeki **veri kalıcı olarak silinir**. Önce context'i kontrol edin.

```bash
kubectl config current-context
cd ~/m04/lab-04-08
kubectl delete -f web-ingress.yaml -f web.yaml --ignore-not-found
kubectl delete pod writer client --ignore-not-found
kubectl delete -f web-data-pvc.yaml
kubectl get all,pvc,ingress
kubectl get pv
```

**Açıklama:** Önce PVC'yi kullananları (Deployment, Pod'lar), sonra PVC'yi silersiniz; PVC kullanımdayken silinmeye çalışılırsa koruma nedeniyle `Terminating`'de bekler. Son komut PV'nin de silindiğini (birkaç saniye içinde) göstermelidir.

Adım 7'yi yaptıysanız ayrıca (cloud-provider-kind ikinci terminalde **durdurulmuş** olmalı; çalışırsa sildiğiniz nesneleri yeniden oluşturur):

```bash
kubectl delete gateway kind-ingress-gateway -n lab04 --ignore-not-found
kubectl delete ingressclass cloud-provider-kind --ignore-not-found
kubectl delete gatewayclass cloud-provider-kind --ignore-not-found
kubectl get ingressclass
```

**Açıklama:** Bu nesneleri cloud-provider-kind oluşturdu ve program durunca da cluster'da kaldılar. Ingress'in HTTPRoute'ları Ingress'e ait olduğu için Ingress'le birlikte silindi; Gateway, IngressClass ve GatewayClass ise kimseye ait değildir. `--ignore-not-found` nesne zaten yoksa hata vermemesini sağlar. Son komut `No resources found` yazmalıdır.

> **Uyarı — artık varsayılan IngressClass neden önemli:** `cloud-provider-kind` IngressClass'ı **varsayılan** olarak işaretlidir. Silinmezse, bundan sonra `ingressClassName` yazmadan oluşturduğunuz her Ingress'e Kubernetes bu sınıfı kendiliğinden yazar; program çalışmadığı için o Ingress'ler hiç işlenmez ve `ADDRESS` boş kalır, ama `CLASS` sütunu doluymuş gibi görünür. Bu labı tekrar yaptığınızda Adım 6'daki "`CLASS <none>`, IngressClass yok" gözlemi de artık tutmaz. Sonradan gerçek bir Ingress denetleyicisi kurarsanız iki varsayılan sınıf çakışır.

Gateway API CRD'lerini de kaldırmak isterseniz (isteğe bağlı; M14'e kadar gerekmez):

```bash
kubectl get crd -o name | grep gateway.networking.k8s.io
kubectl get crd -o name | grep gateway.networking.k8s.io | xargs kubectl delete
```

> **Uyarı (yıkıcı işlem):** Bir CRD'yi silmek, o türdeki **bütün** nesneleri bütün namespace'lerde siler. İlk komut silinecek CRD'leri listeler; listede yalnızca `gateway.networking.k8s.io` ile biten adlar olduğundan emin olduktan sonra ikinci komutu çalıştırın. `xargs` listeyi `kubectl delete` komutuna argüman olarak verir. Bu komutu yalnızca kendi `kind` cluster'ınızda çalıştırın; paylaşımlı veya OpenShift cluster'ında **çalıştırmayın**.

Son olarak proxy container'larını kontrol edin:

```bash
podman ps -a --filter name=kindccm --format '{{.Names}}'
```

**Açıklama:** Komut cloud-provider-kind'ın açtığı proxy container'larını listeler. Provada program `Ctrl+C` ile durdurulduğunda proxy container'ını kendisi sildi ve bu komut boş döndü. Kalan varsa `podman rm -f AD` ile silin. Adım 7b'deki node label'ı `kind` v0.33.0'da zaten yoktu; geri koymanız **gerekmez**. (Label'ı sonradan eklemek, node'u yük dengeleyicilerin dışında bırakır ve labı tekrarladığınızda Adım 7'yi bozar.) 7b çıktısı `unlabeled` yazdıysa, yani label sizde vardıysa, `kubectl label node m04-control-plane node.kubernetes.io/exclude-from-external-load-balancers=` ile boş değerle geri koyun. Programı ana makineden de kaldırmak isterseniz: `sudo rm /usr/local/bin/cloud-provider-kind` ve `rm -rf ~/m04/cpk`.

Beklenen: `No resources found in lab04 namespace.` ve `kubectl get pv` için `No resources found`.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):** (Adım 7 dahil temizlik; CRD satırları kısaltıldı):

```text
ingress.networking.k8s.io "web" deleted from lab04 namespace
deployment.apps "web" deleted from lab04 namespace
service "web" deleted from lab04 namespace
pod "client" deleted from lab04 namespace
persistentvolumeclaim "web-data" deleted from lab04 namespace
No resources found in lab04 namespace.
No resources found
gateway.gateway.networking.k8s.io "kind-ingress-gateway" deleted from lab04 namespace
ingressclass.networking.k8s.io "cloud-provider-kind" deleted
gatewayclass.gateway.networking.k8s.io "cloud-provider-kind" deleted
No resources found
customresourcedefinition.apiextensions.k8s.io "backendtlspolicies.gateway.networking.k8s.io" deleted
...
customresourcedefinition.apiextensions.k8s.io "udproutes.gateway.networking.k8s.io" deleted
```

Program 10 Gateway API CRD'si kurmuştu (`backendtlspolicies`, `gatewayclasses`, `gateways`, `grpcroutes`, `httproutes`, `listenersets`, `referencegrants`, `tcproutes`, `tlsroutes`, `udproutes`). `kind-ingress-gateway` Gateway'inde sonlandırıcı (finalizer) yoktu; program durdurulduktan sonra da takılmadan silindi.

## Challenge

1. İki farklı uygulama (ör. `web` ve LAB-04-04'teki agnhost `serve-hostname` uygulaması) için **tek bir Ingress**'te iki yol kuralı yazın: `/` → `web`, `/hostname` → `hostname` Service'i. Kuralların sırası ve `pathType` sonucu nasıl etkiler?
2. `ReadWriteMany` erişim modlu bir PVC isteyin. `kind`'da ne olur? Nedenini `kubectl describe pvc` çıktısından açıklayın.
3. Bir PVC'yi silmeden önce PV'nin `reclaimPolicy`'sini `Retain` yapın; PVC'yi sildikten sonra PV'nin durumu ne olur? (Bu adımın sonunda PV'yi ve node içinde kalan veriyi elle temizlemeniz gerekir.)

**İpucu 1:** `pathType: Prefix` ile `/` her şeyle eşleşir; Ingress'te daha uzun ve daha özel yollar önceliklidir.
**İpucu 2:** Ders notu 5.16'daki `kind` notu: `local-path` hangi erişim modunu destekler?
**İpucu 3:** `kubectl patch pv AD -p '{"spec":{"persistentVolumeReclaimPolicy":"Retain"}}'`; PV'nin `STATUS` sütunu.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~4 dk, Adım 3–5 ~11 dk (iki `writer` silmesi ~30'ar saniye sürer), Adım 6 ~3 dk, Adım 8 ~2 dk, Adım 9 ~5 dk (OpenShift'te gösterim). Adım 7 rootless Podman'da çalışmadığı için atlanır (aşağıdaki prova notu).
- **Vurgu (atlanamaz):** Adım 4'teki iki `cat` çıktısı yan yana: biri duruyor, biri yok. Adım 6'daki boş `ADDRESS`: "Ingress bir kural listesidir; trafiği taşıyan denetleyicidir."
- **Sınıfa sorular:** "PVC'yi silersek veri ne olur? `reclaimPolicy` nerede yazıyordu?" "OpenShift'te neden Ingress denetleyicisi kurmamıza gerek yok?" (router hazır gelir).
- **Ingress NGINX notu:** Öğrenciler internette Ingress NGINX kurulum örnekleriyle karşılaşacak. Kubernetes projesinin Mart 2026'da onu emekliye ayırdığını, artık güvenlik düzeltmesi almadığını ve yeni kurulumlar için önerilmediğini söyleyin; gelecek Gateway API'de (M14).
- **cloud-provider-kind provası (2026-12-08, RHEL 10.3, rootless Podman 6.1.4):** Program kuruldu, cluster'a bağlandı, IngressClass/GatewayClass/Gateway/HTTPRoute ve 10 CRD oluşturdu, Ingress `ADDRESS` aldı; ama Envoy proxy'si xDS sunucusuna (ana makinenin birincil IP'si) `pasta` ağı yüzünden ulaşamadı ve `curl` `exit 56` verdi. **Sınıfta Adım 7'yi yaptırmayın ve rootless Podman üzerinde demo olarak da göstermeyin**; Ingress'in çalışan halini Adım 9'da OpenShift Local'da gösterin. Rootful Docker veya Podman ile çalışıp çalışmadığı bu kursta denenmedi. Sınıflar arası sıfırlamada artık varsayılan IngressClass'ı, GatewayClass'ı, `kind-ingress-gateway` Gateway'ini ve (isteğe bağlı) Gateway API CRD'lerini silmeyi unutmayın; aksi halde sonraki grubun Adım 6 gözlemi bozulur. Program durunca proxy container'ını kendisi siliyor.
- **Takılma noktaları:** `Pending` PVC'yi hata sanmak; PVC'yi Pod hâlâ kullanırken silmeye çalışmak; `Host` başlığını unutmak.
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (RHEL 10.3 GCP VM, rootless Podman 6.1.4, `kind` v0.33.0, 2026-12-08); isteğe bağlı Adım 7: `FAILED` (rootless Podman) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3 GCP VM (ENV-02), rootless Podman 6.1.4, `kind` v0.33.0 |
| Ürün sürümleri | Kubernetes v1.37.0 (`kindest/node:v1.37.0`), `kubectl` v1.37.3, `ubi10/httpd-24:10.3`, `ubi10/ubi-minimal:10.3`, cloud-provider-kind v0.12.0 (Envoy `v1.33.2` proxy image'ı) |
| Kanıt | Gerçek çıktılar lab metnindeki "Gerçek çıktı" bloklarında; prova özeti: [`evidence/README.md`](../evidence/README.md) (ayrı `evidence/LAB-04-08.md` dosyası yok) |
| Çözülen engeller | GatewayClass/IngressClass/Gateway/HTTPRoute çıktı biçimi; proxy portu biçimi (`kindccm-gw-...`, `->80/tcp`); program durunca proxy container'ının silinmesi; `exclude-from-external-load-balancers` label'ı `kind` v0.33.0'da yok; Gateway'de finalizer yok; `local-path` RWX hata metni; `Retain` dizin adı `PV_namespace_PVC` |
| Açık engeller | Adım 7 rootless Podman'da proxy aşamasında başarısız (xDS erişimi); eşleşmeyen host için HTTP kodu ölçülemedi; Sandbox ve OpenShift Local'da Adım 9 (Ingress → Route) bu provada çalıştırılmadı |

## Kaynaklar

- PersistentVolume ve PVC (erişim modları, `reclaimPolicy`, koruma): <https://kubernetes.io/docs/concepts/storage/persistent-volumes/> (2026-12-07)
- StorageClass (`volumeBindingMode`, varsayılan sınıf): <https://kubernetes.io/docs/concepts/storage/storage-classes/> (2026-12-07)
- `kind` varsayılan StorageClass tanımı: <https://github.com/kubernetes-sigs/kind/blob/main/pkg/build/nodeimage/const_storage.go> (2026-12-07)
- Ingress (`pathType`, `ingressClassName`, API'nin dondurulması): <https://kubernetes.io/docs/concepts/services-networking/ingress/> (2026-12-07)
- `kind` Ingress kılavuzu (cloud-provider-kind v0.9.0+): <https://kind.sigs.k8s.io/docs/user/ingress/> (2026-12-07)
- cloud-provider-kind (kurulum, `--enable-lb-port-mapping`, control plane label'ı, platform notları): <https://github.com/kubernetes-sigs/cloud-provider-kind> ve v0.12.0 sürümü <https://github.com/kubernetes-sigs/cloud-provider-kind/releases/tag/v0.12.0> (2026-12-07)
- cloud-provider-kind v0.12.0 kaynak kodu (`--enable-default-ingress` varsayılanı `true`, `--gateway-channel` varsayılanı `standard`; `cloud-provider-kind` IngressClass'ı varsayılan işaretiyle, `kind-ingress-gateway` Gateway'i, Ingress'e ait HTTPRoute'lar, `cloud-provider-kind` GatewayClass'ı, gömülü Gateway API CRD'leri): <https://github.com/kubernetes-sigs/cloud-provider-kind/tree/v0.12.0> — `cmd/app.go`, `pkg/ingress/controller.go`, `pkg/gateway/controller.go`, `pkg/gateway/crd_manager.go` (2026-12-07)
- OpenShift, Ingress nesnesinden Route oluşturma: <https://github.com/openshift/openshift-docs/blob/enterprise-4.22/modules/nw-ingress-creating-a-route-via-an-ingress.adoc> (2026-12-07)
- Ingress NGINX'in emekliye ayrılması: <https://kubernetes.io/blog/2025/11/11/ingress-nginx-retirement/> (2026-12-07)
