# LAB-05-02 — Kubernetes Manifest'i OpenShift'te: İlk Bakış

Bu labda M04'te yazdığınız Kubernetes `Deployment` ve `Service` dosyalarını hiç değiştirmeden OpenShift'e uygular, Pod'ların root olmayan rastgele bir UID ile çalıştığını kendi gözünüzle görür, Kubernetes'te bulunmayan iki OpenShift kaynağını (`Project`, `Route`) kullanır ve root isteyen bir Pod'un reddedildiğini gözlemlersiniz.

| | |
|---|---|
| **Modül** | M05 — Red Hat Ekosistemi ve OpenShift'e Giriş |
| **Seviye** | Seviye 1 |
| **Süre** | ~25 dk |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox (Web Console yolu) · ENV-01 OpenShift Local (`oc` yolu; kursun prova ortamı: GCP RHEL 10.3 VM) |
| **Gerekli yetki** | developer (yalnızca kendi projeniz). cluster-admin gerekmez ve kullanılmaz. |
| **Öğrenci başına ortam** | Kendi Developer Sandbox'ı **veya** kendi OpenShift Local'ı |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Yol B (ENV-01, `oc`) 2026-12-10'da kursun GCP VM'inde (OpenShift Local 5.0.0) baştan sona prova edildi; Yol B'deki "Gerçek çıktı" blokları ve görüntüler bu provadandır. Kullanıcı adı `kullaniciadi` olarak maskelendi. Yol A (ENV-00, Developer Sandbox) ve 4.22.14 **prova edilmedi**; Yol A'daki çıktılar örnektir.

## Amaç

Bu lab sonunda:

- Bir Kubernetes manifest'ini OpenShift'e **uygulayabilecek** ve değişmeden çalıştığını **gösterebileceksiniz**.
- Pod'un hangi UID ile çalıştığını `oc` ile ve Web Console'da **bulabilecek**, bu UID'nin nereden geldiğini (proje UID aralığı, SCC) **açıklayabileceksiniz**.
- Kubernetes'te bulunmayan en az iki OpenShift kaynak türünü (`Project`, `Route`) **kullanabilecek** ve API gruplarını **listeleyebileceksiniz**.
- Root isteyen bir Pod'un neden reddedildiğini hata mesajından **yorumlayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 3 dk (ENV-01'de `crc start` hariç) · **Uygulama:** 18 dk · **Temizlik:** 4 dk + challenge (isteğe bağlı) 10 dk
- **Uzun bekleme:** ENV-01'de cluster kapalıysa `crc start` birkaç dakika sürer; ders öncesinde başlatın.
- Süreler tahminidir. Provada (ENV-01, image'lar önbellekte) Adım B3'teki dağıtım ~2 sn sürdü; image ilk kez çekilirken bu süre uzar.

## Ön Koşullar

- [ ] Ders notunun 5.5 bölümünü okudunuz. M04'teki Deployment, Service ve label/selector kavramları (M04 LAB-04-03, LAB-04-04).
- [ ] **ENV-00 yolu:** Etkin bir Developer Sandbox (LAB-00-04; LAB-05-01'de bitiş tarihini kontrol ettiniz). `oc` gerekmez.
- [ ] **ENV-01 yolu:** ENV-01 kılavuzundaki Faz F'yi (`crc start`) tamamladınız; lab VM'ine SSH ile bağlısınız (Cloud Shell'den `gcloud compute ssh "$VM_NAME" --zone="$ZONE" --tunnel-through-iap` veya Mac'ten `ssh crc-gcp`). `oc`, OpenShift Local'ın kendi kopyasıdır.
- [ ] M04'ü atladıysanız sorun değil: kullanılacak manifest'ler bu labda tam olarak verilmiştir.

**ENV-01 ön kontrolü (VM'de):**

```bash
crc status
eval $(crc oc-env)
oc login -u developer https://api.crc.testing:6443
oc whoami
oc version
```

**Açıklama:**

- `crc status`: OpenShift Local VM'inin ve OpenShift'in durumunu gösterir. İki satırda da `Running` görmelisiniz. Görmüyorsanız ENV-01 kılavuzu, Faz H.1 (`crc start`).
- `eval $(crc oc-env)`: OpenShift Local'ın, çalışan cluster sürümüyle eşleşen `oc` programını bu terminalin `PATH`'ine ekler. Her yeni SSH oturumunda tekrarlayın.
- `oc login -u developer https://api.crc.testing:6443`: `developer` kullanıcısıyla (normal, yetkisiz kullanıcı) API sunucusuna giriş yapar. Parola sorulunca `developer` yazın. Parolayı komut satırına `-p` ile yazmayın; komut geçmişine kaydolur.
- `oc whoami`: Hangi kullanıcıyla girdiğinizi yazar.
- `oc version`: İstemci ve sunucu sürümlerini yazar.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
CRC VM:          Running
OpenShift:       Running (v5.0.0)
RAM Usage:       11.8GB of 25.19GB
Disk Usage:      31.53GB of 85.29GB (Inside the CRC VM)
Cache Usage:     25.84GB
Cache Directory: /home/kullaniciadi/.crc/cache
developer
Client Version: 5.0.0
Kustomize Version: v5.8.1
Kubernetes Version: v1.36.5
```

`oc version` çıktısında `Server Version` satırı **yoktur**: OpenShift sürümü `ClusterVersion` nesnesinden okunur ve `developer` bu nesneyi okuyamaz. `Kubernetes Version` ise API sunucusunun kendisinden gelir ve her kullanıcıya görünür. OpenShift sürümünü `crc status` satırından (`Running (v5.0.0)`) görürsünüz. `kubeadmin` ile `Server Version: 5.0.0` satırı da görünür (LAB-09-01 provasında gözlendi). 4.22 cluster'ında (OpenShift Local 2.64.0) sürümler `4.22.14` ve `v1.35.x` olur. Lab iki sürümde de aynıdır.

![LAB-05-02 ENV-01 ön kontrol](images/LAB-05-02-onkontrol.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `CRC VM: Running` ve `OpenShift: Running (v5.0.0)`: VM ve cluster çalışıyor.
2. **2 numaralı çerçeve** — `developer`: Doğru kullanıcıyla girdiniz.
3. **3 numaralı çerçeve** — `Kubernetes Version: v1.36.5`: Sunucunun Kubernetes sürümü; `Server Version` satırı `developer` için yok.

> **Uyarı:** Bu labda `kubeadmin` (cluster-admin) bağlamını **kullanmayın**. `oc whoami` çıktısı `developer` değilse `oc login -u developer https://api.crc.testing:6443` ile yeniden girin. Amaç, OpenShift'i normal bir kullanıcının gördüğü gibi görmektir.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | Yeni proje oluşturamazsınız; size verilen `<kullanıcı>-dev` projesini kullanırsınız. Menü adları (Import YAML, Terminal sekmesi, API Explorer) ve Sandbox'taki OpenShift sürümü doğrulanmadı. Kesintisiz 12 saat çalışan Pod'lar silinir; temizliği aynı gün yapın. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM (kursun prova ortamı) | DOCUMENTED (5.0.0 prova edildi) | Bütün adımlar VM'in terminalinde `oc` ile yapılır. Web Console isteğe bağlıdır ve Mac'ten SOCKS tüneli ister (ENV-01 kılavuzu, G.5). Route adları VM'de doğrudan çözüldü (OpenShift Local onları VM'in `/etc/hosts` dosyasına ekliyor; Adım B5). |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | ENV-01 yolu aynen geçerlidir; Console'u doğrudan tarayıcınızda açarsınız. |

## Senaryo

M04'te `kind` cluster'ında üç kopyalı bir `web` uygulaması ve önüne bir `Service` koydunuz. Ekibiniz şimdi OpenShift'e geçiyor ve şu soruyu soruyor: "Kubernetes manifest'lerimizi yeniden mi yazmamız gerekecek?" Bu labda aynı dosyaları OpenShift'e uygulayarak yanıtı bulacak, OpenShift'in neyi farklı yaptığını (container kullanıcısı) ve neyi eklediğini (`Project`, `Route`) göreceksiniz.

```mermaid
flowchart LR
    U["Tarayıcı / curl"] -->|"https (edge TLS)"| R["Route web<br/>route.openshift.io/v1"]
    R --> S["Service web<br/>ClusterIP :80"]
    S -->|"targetPort 8080"| P1["Pod app=web<br/>UID 1000xxxxxx"]
    S --> P2["Pod app=web"]
    S --> P3["Pod app=web"]
    subgraph PRJ["Project: lab05 (ENV-01) veya kullanıcı-dev (ENV-00)"]
        R
        S
        P1
        P2
        P3
    end
    X["Pod root-test<br/>runAsUser: 0"] -. "SCC reddeder" .-> PRJ
```

Oluşturulacaklar: `web` Deployment'ı (3 kopya), `web` Service'i, `web` Route'u; ENV-01'de ek olarak `lab05` projesi ve `~/m05/lab-05-02/` dizininde dört manifest dosyası. İsteğe bağlı Adım 7'deki `root-test` Pod'u **oluşturulamaz**. Temizlikte hepsi silinir.

**Kullanılan manifest'ler** (kurs reposunda `modules/M05-redhat-ecosystem-openshift-intro/labs/files/lab-05-02/`; içerikleri aşağıdaki bloklarla bayt bayt aynıdır):

| Dosya | Ne | Kaynağı |
|---|---|---|
| `web-deploy.yaml` | 3 kopyalı `agnhost` Deployment'ı (port 8080, kendi Pod adını döndürür) | M04 `labs/files/lab-04-04/web-deploy.yaml` ile aynı |
| `web-svc.yaml` | ClusterIP Service (80 → 8080) | M04 `labs/files/lab-04-04/web-svc.yaml` ile aynı |
| `web-route.yaml` | Edge TLS'li `Route` | Bu lab |
| `root-pod.yaml` | `runAsUser: 0` isteyen Pod (kasıtlı olarak reddedilir) | Bu lab |

---

## Yol A — ENV-00: Developer Sandbox (Web Console)

Bu yolda hiçbir komut çalıştırmazsınız; her şeyi tarayıcıda, Web Console ile yaparsınız.

> **Not:** Web Console'un menü adları OpenShift sürümüne göre değişir. OpenShift 4.19'dan beri yönetici ve geliştirici görünümleri birleşmiştir; Sandbox'ta ayrıca "Developer" görünümü açık olabilir. Aşağıda adı geçen bir menüyü bulamazsanız Console'un üst çubuğundaki arama veya sol menüde anlamca en yakın bağlantıyı kullanın ve bulduğunuz yolu not edin.

### Adım A1 — Console'u açın ve projenizi seçin

1. <https://developers.redhat.com/developer-sandbox> → OpenShift kartında **Launch**. Console yeni sekmede açılır.
2. Sayfanın üst kısmındaki **Project** listesinden size ayrılmış projeyi seçin. Adının kullanıcı adınızla başlayıp `-dev` ile bitmesi beklenir (ör. `ayse-dev`).
3. Projede M04 veya önceki denemelerden kalmış `web` adlı bir Deployment, Service veya Route olmadığını kontrol edin (Workloads → Deployments; Networking → Services, Routes). Varsa önce silin; aynı adla ikinci bir nesne oluşturulamaz.

**Açıklama:** Sandbox'ta yeni proje oluşturma yetkiniz yoktur. Bu projede `edit` düzeyinde yetkiniz vardır: uygulama oluşturabilir, silebilir, Pod'a terminal açabilirsiniz; cluster genelindeki ayarları göremezsiniz.

**Doğrulama:** Project listesinde kendi projeniz seçili; `web` adlı nesne yok.

### Adım A2 — Deployment ve Service'i YAML olarak içe aktarın

1. Sağ üstteki **Quick create** (artı simgesi) menüsünden **Import YAML**'ı seçin (menü öğesinin adı doğrulanmalı; Developer görünümünde **+Add → Import YAML** da olabilir).
2. Editöre aşağıdaki `web-deploy.yaml` içeriğini yapıştırın ve **Create**'e basın.

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  labels:
    app: web
spec:
  replicas: 3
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
        image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
        args: ["serve-hostname", "--http=true", "--port=8080"]
        ports:
        - containerPort: 8080
```

3. Yeniden **Import YAML**'ı açın, aşağıdaki `web-svc.yaml` içeriğini yapıştırıp **Create**'e basın.

```yaml
apiVersion: v1
kind: Service
metadata:
  name: web
  labels:
    app: web
spec:
  type: ClusterIP
  selector:
    app: web
  ports:
  - name: http
    port: 80
    targetPort: 8080
```

**Açıklama:** Bu iki dosya M04'teki dosyalarla birebir aynıdır: hiçbir OpenShift'e özgü alan içermez. Manifest'lerde `namespace` alanı olmadığı için nesneler Console'da seçili olan projeye oluşturulur. Deployment `agnhost` image'ını `serve-hostname` kipinde çalıştırır: container 8080 portunda dinler ve her HTTP isteğine kendi Pod adıyla yanıt verir.

> **Not — Uyarı mesajları:** Create sonrasında `would violate PodSecurity "restricted:latest"` ile başlayan sarı bir uyarı görebilirsiniz. Bu bir **hata değildir**; nesne oluşturulur. Kubernetes'in Pod güvenlik denetimi (Pod Security Admission), manifest'te bazı güvenlik alanlarının (`allowPrivilegeEscalation`, `runAsNonRoot` vb.) yazılmadığını hatırlatır. OpenShift'in güvenlik bağlamı kısıtı (SCC), Pod'lar oluşturulurken bu alanları sizin yerinize doldurur. Adım A4'te sonucunu göreceksiniz.

**Doğrulama:** İki nesne de "created" olarak görünüyor; kırmızı bir hata yok.

### Adım A3 — Pod'ların çalıştığını görün

1. Sol menüden **Workloads → Deployments → web**'e gidin (Developer görünümündeyseniz **Topology** sayfasında `web` dairesine tıklayın).
2. Pod sayısının 3 olduğunu ve Pod'ların durumunun **Running** olduğunu görün. Image ilk kez çekilirken birkaç saniye **ContainerCreating** görebilirsiniz.

**Açıklama:** Topology görünümü, Deployment'ı Pod sayısını gösteren bir daire olarak çizer; Kubernetes'te hazır gelen bir karşılığı yoktur. Bu, OpenShift'in Web Console'unun "platform" tarafına bir örnektir.

**Doğrulama:** `web` Deployment'ı 3/3 Pod hazır.

### Adım A4 — Pod hangi kullanıcıyla çalışıyor?

1. Pod'lardan birine tıklayın (**Workloads → Pods → web-...**).
2. **Terminal** sekmesini açın ve şu komutu yazın:

```bash
id
```

3. **YAML** sekmesini açın. Sayfa içi aramayla (Ctrl+F / Cmd+F) şu iki alanı bulun:
   - `runAsUser:` — `spec.containers[0].securityContext` altında.
   - `openshift.io/scc:` — `metadata.annotations` altında.
4. Projenizin UID aralığını görmek için **Home → Projects → (projeniz)** sayfasında projenin YAML'ına veya açıklamalarına (annotations) bakın ve `openshift.io/sa.scc.uid-range` değerini bulun (Sandbox'ta bu alanın görünürlüğü doğrulanmadı; göremiyorsanız atlayın).

**Örnek çıktı (`id`):**

```text
uid=1000680000(1000680000) gid=0(root) groups=0(root),1000680000
```

**Yorum:**

- `uid=1000680000`: Container root (`0`) ile değil, çok büyük ve rastgele görünen bir UID ile çalışıyor. Bu sayı sizin projenize ayrılmış aralığın (`openshift.io/sa.scc.uid-range`, ör. `1000680000/10000`) ilk değeridir. `agnhost` image'ında `USER` satırı yoktur; `kind` cluster'ında aynı container **root** olarak çalışır.
- `gid=0(root)`: Kullanıcı root **grubunun** üyesidir. M03'te öğrendiğiniz `chgrp -R 0 ... && chmod -R g=u ...` kuralı bu yüzden işe yarar.
- YAML'daki `runAsUser`: Bu alanı siz yazmadınız; OpenShift, Pod oluşturulurken SCC'ye göre ekledi.
- `openshift.io/scc`: Pod'a hangi SCC'nin uygulandığını gösterir. Beklenen değer `restricted-v2`'dir (Sandbox'ta doğrulanmadı).

**Doğrulama:** `id` çıktısında `uid=0` yok; UID değeri YAML'daki `runAsUser` ile aynı.

### Adım A5 — OpenShift'e özgü kaynak 1: `Route`

1. **Import YAML** ile aşağıdaki `web-route.yaml` içeriğini oluşturun.

```yaml
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: web
  labels:
    app: web
spec:
  to:
    kind: Service
    name: web
  port:
    targetPort: 8080
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
```

2. **Networking → Routes → web** sayfasında **Location** alanındaki adrese tıklayın.
3. Tarayıcıda bir Pod adı (ör. `web-7f9c6b5d48-5xk2p`) görünmelidir.

**Açıklama:**

- `apiVersion: route.openshift.io/v1`: Bu API grubu Kubernetes'te **yoktur**; aynı dosyayı M04'teki `kind` cluster'ına uygulasaydınız `no matches for kind "Route"` hatası alırdınız.
- `spec.to`: Route'un trafiği göndereceği Service. `spec.port.targetPort`: Pod'ların dinlediği port.
- `spec.host` yazılmadı: OpenShift adresi kendisi üretir (`<route adı>-<proje adı>.<cluster'ın uygulama alan adı>`).
- `tls.termination: edge`: HTTPS bağlantısı OpenShift'in router'ında sonlandırılır, router Pod'a düz HTTP ile gider. `insecureEdgeTerminationPolicy: Redirect`: `http://` ile gelen istekleri `https://`'e yönlendirir. TLS sonlandırma türleri M07'de ayrıntılanır.

> **Not — Sayfayı yenileyince hep aynı Pod adı:** OpenShift'in router'ı, tarayıcıya bir çerez (cookie) vererek aynı istemciyi aynı Pod'a göndermeye çalışır (oturum yapışkanlığı). Yenilediğinizde hep aynı Pod adını görmeniz normaldir. Farklı Pod adları görmek için gizli pencerede açın veya ENV-01 yolundaki gibi `curl` kullanın.

**Doğrulama:** Route adresi tarayıcıda bir `web-...` Pod adı döndürüyor.

### Adım A6 — OpenShift'e özgü kaynak 2: `Project` ve API grupları

1. **Home → Projects** sayfasını açın. Burada listelenenler Kubernetes namespace'leri değil, OpenShift `Project` nesneleridir (`project.openshift.io/v1`). Sandbox'ta yalnızca kendi projenizi görürsünüz.
2. **Home → API Explorer** sayfasında (menü adı doğrulanmalı) **Group** filtresinden sırayla `route.openshift.io`, `project.openshift.io`, `build.openshift.io` ve `image.openshift.io` gruplarını seçin ve her grupta hangi kaynak türlerinin (`Route`, `Project`, `BuildConfig`, `ImageStream` ...) olduğunu not edin.

**Açıklama:** Adında `openshift.io` geçen API grupları OpenShift'in Kubernetes'e eklediği kaynaklardır. `Project`, namespace'in OpenShift görünümüdür; normal kullanıcılar proje isteğini `ProjectRequest` kaynağıyla yapar (`oc new-project`, M06).

**Doğrulama:** En az iki OpenShift'e özgü kaynak türünü (ör. `Route`, `Project`) ve API gruplarını not ettiniz.

### Adım A7 — (İsteğe bağlı) Root isteyen bir Pod

**Import YAML** ile aşağıdaki `root-pod.yaml` içeriğini oluşturmayı deneyin.

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: root-test
  labels:
    app: root-test
spec:
  securityContext:
    runAsUser: 0
  containers:
  - name: main
    image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
    command: ["sleep", "3600"]
```

**Beklenen:** Console bir hata gösterir ve Pod **oluşturulmaz**. Hata metninde `unable to validate against any security context constraint` ve `runAsUser: Invalid value: 0: must be in the ranges: [...]` ifadelerini arayın. Yorumu Yol B'nin Adım B7'sinde bulacaksınız.

Şimdi [Doğrulama](#doğrulama) bölümüne, sonra [Temizlik](#temizlik) bölümüne geçin.

---

## Yol B — ENV-01: OpenShift Local (`oc`, GCP RHEL 10.3 VM)

Bütün komutları lab VM'inin terminalinde, ön kontrolü yaptığınız oturumda çalıştırın.

### Adım B1 — Lab projesini oluşturun

```bash
oc new-project lab05
oc project
oc get project lab05
```

**Açıklama:**

- `oc new-project lab05`: `lab05` adlı yeni bir proje ister ve sizi o projeye geçirir. Arka planda bir `ProjectRequest` oluşturulur; OpenShift namespace'i, size verilen `admin` yetkisini ve projenin UID aralığı gibi açıklamaları hazırlar. Kubernetes'te bunun karşılığı `kubectl create namespace`'tir, ama normal bir kullanıcı genellikle namespace oluşturamaz.
- `oc project`: Şu anda hangi projede olduğunuzu yazar.
- `oc get project lab05`: Proje nesnesini gösterir. `project` kaynak türü Kubernetes'te yoktur.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Now using project "lab05" on server "https://api.crc.testing:6443".

You can add applications to this project with the 'new-app' command. For example, try:

    oc new-app rails-postgresql-example

to build a new example application in Ruby. Or use kubectl to deploy a simple Kubernetes application:

    kubectl create deployment hello-node --image=registry.k8s.io/e2e-test-images/agnhost:2.43 -- /agnhost serve-hostname

Using project "lab05" on server "https://api.crc.testing:6443".
NAME    DISPLAY NAME   STATUS
lab05                  Active
```

`oc new-project`'in önerdiği `kubectl create deployment … agnhost` komutu, bu labda kullandığınız image'ın daha eski bir sürümüdür; komutu çalıştırmanız gerekmez.

![LAB-05-02 Adım B1: proje](images/LAB-05-02-adim-b1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Now using project "lab05" …`: Proje oluşturuldu ve etkin proje oldu.
2. **2 numaralı çerçeve** — `lab05  Active`: `Project` nesnesi; `project` kaynak türü Kubernetes'te yoktur.

**Doğrulama:** `oc project` çıktısında `lab05` yazıyor.

### Adım B2 — Manifest dosyalarını oluşturun

M04'teki iki dosyayı aynen yazın:

```bash
mkdir -p ~/m05/lab-05-02 && cd ~/m05/lab-05-02
cat > web-deploy.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  labels:
    app: web
spec:
  replicas: 3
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
        image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
        args: ["serve-hostname", "--http=true", "--port=8080"]
        ports:
        - containerPort: 8080
EOF
cat > web-svc.yaml <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: web
  labels:
    app: web
spec:
  type: ClusterIP
  selector:
    app: web
  ports:
  - name: http
    port: 80
    targetPort: 8080
EOF
ls -l
```

**Açıklama:** `cat > DOSYA <<'EOF' ... EOF` iki `EOF` arasındaki metni dosyaya yazar. Dosyaların içeriği M04 LAB-04-04'tekiyle aynıdır; hiçbir OpenShift'e özgü alan yoktur.

> **İpucu:** Kurs reposunu VM'e klonladıysanız dosyalarınızı hazır kopyalarla karşılaştırın: `REPO=~/openshift` (repoyu klonladığınız dizin) ve `diff -u web-deploy.yaml "$REPO/modules/M05-redhat-ecosystem-openshift-intro/labs/files/lab-05-02/web-deploy.yaml"`. Çıktı boşsa iki dosya aynıdır. M04 kopyasıyla da aynıdır: `diff -u web-deploy.yaml "$REPO/modules/M04-kubernetes-fundamentals/labs/files/lab-04-04/web-deploy.yaml"`.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (`ls -l` ve M04 kopyalarıyla karşılaştırma; `diff` çıktısı boş olduğunda `&& echo same` "same" yazar)

```text
total 8
-rw-r--r--. 1 kullaniciadi kullaniciadi 419 Dec 10 15:06 web-deploy.yaml
-rw-r--r--. 1 kullaniciadi kullaniciadi 181 Dec 10 15:06 web-svc.yaml
same
same
```

Provada karşılaştırma şu komutlarla yapıldı:

```bash
REPO=~/openshift
diff -u web-deploy.yaml "$REPO/modules/M04-kubernetes-fundamentals/labs/files/lab-04-04/web-deploy.yaml" && echo same
diff -u web-svc.yaml "$REPO/modules/M04-kubernetes-fundamentals/labs/files/lab-04-04/web-svc.yaml" && echo same
```

![LAB-05-02 Adım B2: manifest dosyaları](images/LAB-05-02-adim-b2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `web-deploy.yaml` ve `web-svc.yaml`: İki dosya yazıldı.
2. **2 numaralı çerçeve** — `same`: `web-deploy.yaml` M04 kopyasıyla bayt bayt aynı.
3. **3 numaralı çerçeve** — `same`: `web-svc.yaml` M04 kopyasıyla bayt bayt aynı.

**Doğrulama:** `ls -l` iki dosyayı listeliyor.

### Adım B3 — Kubernetes manifest'lerini OpenShift'e uygulayın

```bash
oc apply -f web-deploy.yaml -f web-svc.yaml
oc rollout status deployment/web --timeout=180s
oc get pods -l app=web -o wide
```

**Açıklama:**

- `oc apply -f A -f B`: İki dosyadaki nesneleri oluşturur (varsa günceller). `kubectl apply` ile aynı komuttur; `oc`, `kubectl`'in bütün komutlarını içerir.
- `oc rollout status deployment/web --timeout=180s`: Deployment'ın bütün Pod'ları hazır olana kadar bekler; 180 saniyede bitmezse hata verir. İlk çalıştırmada image çekildiği için biraz sürebilir.
- `oc get pods -l app=web -o wide`: `app=web` label'ı taşıyan Pod'ları, IP ve node bilgisiyle listeler.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
deployment.apps/web created
service/web created
Waiting for deployment "web" rollout to finish: 0 of 3 updated replicas are available...
Waiting for deployment "web" rollout to finish: 1 of 3 updated replicas are available...
Waiting for deployment "web" rollout to finish: 2 of 3 updated replicas are available...
deployment "web" successfully rolled out
NAME                   READY   STATUS    RESTARTS   AGE   IP             NODE   NOMINATED NODE   READINESS GATES
web-6bb7d85c77-68wtk   1/1     Running   0          2s    10.217.0.207   crc    <none>           <none>
web-6bb7d85c77-rxwd2   1/1     Running   0          2s    10.217.0.206   crc    <none>           <none>
web-6bb7d85c77-sg9hg   1/1     Running   0          2s    10.217.0.205   crc    <none>           <none>
```

**Yorum:** Provada `created` satırlarından önce bir uyarı **görünmedi**. Aynı uygulamada şu sarı satırı görebilirsiniz:

```text
Warning: would violate PodSecurity "restricted:latest": allowPrivilegeEscalation != false (container "web" must set securityContext.allowPrivilegeEscalation=false), unrestricted capabilities (container "web" must set securityContext.capabilities.drop=["ALL"]), runAsNonRoot != true (pod or container "web" must set securityContext.runAsNonRoot=true), seccompProfile (pod or container "web" must set securityContext.seccompProfile.type to "RuntimeDefault" or "Localhost")
```

Bu satır bir **hata değildir**. Kubernetes'in Pod güvenlik denetimi (Pod Security Admission) manifest'te bazı güvenlik alanlarının yazılmadığını hatırlatır; nesneler yine oluşturulur. OpenShift'in SCC'si Pod oluşturulurken bu alanları doldurur. Uyarıyı, OpenShift'in etiket eşitleyicisinin (label synchronizer) projeye sonradan eklediği `pod-security.kubernetes.io/warn` etiketi tetikler. Provada manifest'ler proje oluşturulduktan ~2 sn sonra uygulandı; daha sonra projede `warn` ve `audit` etiketlerinin bulunduğu görüldü. Bu yüzden en olası açıklama, uygulama anında etiketin henüz eklenmemiş olmasıdır (kesin neden doğrulanmadı). Uyarıyı görüp görmemeniz zamanlamaya bağlıdır; ikisi de normaldir. M04'te aynı dosyalar `kind` cluster'ında bu uyarı olmadan çalıştı; çünkü orada bu denetim varsayılan olarak uyarı kipinde değildi. Tek node'lu OpenShift Local'da `NODE` sütunu `crc`'dir.

![LAB-05-02 Adım B3: Kubernetes manifest'i OpenShift'te](images/LAB-05-02-adim-b3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `deployment.apps/web created`, `service/web created`: Manifest'ler değiştirilmeden kabul edildi.
2. **2 numaralı çerçeve** — `deployment "web" successfully rolled out`: Üç kopya hazır.
3. **3 numaralı çerçeve** — Üç `web-6bb7d85c77-…` satırı: Pod'lar `Running`, `1/1`, node `crc`.

**Doğrulama:** Üç Pod `Running` ve `READY 1/1`.

### Adım B4 — Pod hangi kullanıcıyla çalışıyor?

```bash
POD=$(oc get pods -l app=web -o jsonpath='{.items[0].metadata.name}')
echo "$POD"
oc exec "$POD" -- id
oc get pod "$POD" -o jsonpath='{.spec.containers[0].securityContext.runAsUser}{"\n"}'
oc get pod "$POD" -o jsonpath='{.metadata.annotations.openshift\.io/scc}{"\n"}'
oc get project lab05 -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
```

**Açıklama:**

- `POD=$(...)`: İlk `web` Pod'unun adını `POD` adlı kabuk değişkenine koyar. `-o jsonpath='{.items[0].metadata.name}'` listeden yalnızca ilk öğenin adını yazdırır.
- `oc exec "$POD" -- id`: Pod'un içinde `id` komutunu çalıştırır; `--` işaretinden sonrası container'da çalışacak komuttur.
- `{.spec.containers[0].securityContext.runAsUser}`: OpenShift'in Pod'a yazdığı UID. `{"\n"}` sonuna satır sonu ekler.
- `{.metadata.annotations.openshift\.io/scc}`: Pod'a uygulanan SCC'nin adı. Açıklama anahtarındaki noktalar (`openshift.io`) JSONPath'te alan ayırıcı olduğu için `\.` ile kaçırılır.
- `openshift.io/sa.scc.uid-range`: Projeye ayrılmış UID aralığı; `BAŞLANGIÇ/UZUNLUK` biçimindedir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
web-6bb7d85c77-68wtk
uid=1001240000(1001240000) gid=0(root) groups=0(root),1001240000
1001240000
restricted-v2
1001240000/10000
```

**Yorum:**

- Container root olarak değil, `1001240000` UID'si ile çalışıyor. Bu, projenin aralığının (`1001240000/10000` → 1001240000 ile 1001249999 arası) **ilk** değeridir. Sizin sayınız farklı olacaktır; her projenin aralığı farklıdır.
- `agnhost` image'ında `USER` satırı yoktur. Aynı manifest M04'teki `kind` cluster'ında root olarak çalışır (aşağıdaki karşılaştırma kutusu).
- `gid=0(root)`: Kullanıcı root grubunun üyesidir; root kullanıcısı değildir. M03'teki "yazılacak dizinleri root grubuna açın" kuralının nedeni budur.
- SCC adı `restricted-v2`'dir (provada da öyleydi). OpenShift 4.20'den beri (4.22 ve 5.0'da) yeni kurulumlarda `restricted-v3` SCC'si de bütün kimliği doğrulanmış kullanıcılara açıktır, ama `hostUsers: false` zorunlu kılar; Pod'unuz bu alanı yazmadığı için `restricted-v3` doğrulamasından geçemez ve `restricted-v2` uygulanır. Farklı bir değer görürseniz not edin (`instructor/field-notes.md`).
- `id` çıktısında parantez içinde bir kullanıcı adı yerine yine sayının (`1001240000(1001240000)`) yazması, container'ın `/etc/passwd` dosyasında bu UID için bir satır olmadığını gösterir.

![LAB-05-02 Adım B4: Pod hangi kullanıcıyla çalışıyor?](images/LAB-05-02-adim-b4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `uid=1001240000(1001240000) gid=0(root) …`: Container root değil; root grubunun üyesi.
2. **2 numaralı çerçeve** — `1001240000`: OpenShift'in Pod'a yazdığı `runAsUser`.
3. **3 numaralı çerçeve** — `restricted-v2`: Pod'a uygulanan SCC.
4. **4 numaralı çerçeve** — `1001240000/10000`: Projenin UID aralığı; `runAsUser` aralığın ilk değeri.

> **Not — Karşılaştırma: aynı Pod `kind` cluster'ında:** M04'te bu Deployment'ı `kind` üzerinde çalıştırdıysanız, `kind` cluster'ında `kubectl exec deploy/web -- id` komutu şuna benzer bir çıktı verir (Örnek çıktı): `uid=0(root) gid=0(root) groups=0(root),1(bin),2(daemon),3(sys),4(adm),6(disk),10(wheel),11(floppy),20(dialout),26(tape),27(video)`. Aynı image, aynı manifest; tek fark cluster'ın güvenlik varsayılanı. Bu karşılaştırma için `kind` cluster'ını OpenShift Local ile aynı anda çalıştırmayın (ENV-01 kaynakları); M04 notlarınıza bakmanız yeterlidir.

**Doğrulama:** `id` çıktısında `uid=0` yok; `runAsUser` değeri, projenin UID aralığının içinde.

### Adım B5 — OpenShift'e özgü kaynak 1: `Route`

```bash
cat > web-route.yaml <<'EOF'
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: web
  labels:
    app: web
spec:
  to:
    kind: Service
    name: web
  port:
    targetPort: 8080
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
EOF
oc apply -f web-route.yaml
oc get route web
HOST=$(oc get route web -o jsonpath='{.spec.host}')
echo "$HOST"
for i in 1 2 3 4 5 6; do curl -sk "https://$HOST/"; echo; done
```

**Açıklama:**

- `apiVersion: route.openshift.io/v1`, `kind: Route`: OpenShift'in kendi API grubundaki dışa açma kaynağı. `kind` cluster'ında bu dosya `no matches for kind "Route"` hatası verir.
- `spec.to`: Trafiğin gideceği Service (`web`). `spec.port.targetPort: 8080`: Pod'ların dinlediği port.
- `spec.host` yazılmadı; OpenShift `web-lab05.apps-crc.testing` gibi bir ad üretir.
- `tls.termination: edge`: HTTPS, OpenShift'in router'ında sonlandırılır. `insecureEdgeTerminationPolicy: Redirect`: HTTP istekleri HTTPS'e yönlendirilir (M07).
- `HOST=$(oc get route web -o jsonpath='{.spec.host}')`: Üretilen adı `HOST` değişkenine koyar.
- `curl -sk "https://$HOST/"`: `-s` ilerleme çıktısını gizler; `-k` sertifika doğrulamasını atlar. OpenShift Local'ın uygulama sertifikası kendinden imzalıdır (M02); `-k` yalnızca bu lab ortamında kabul edilebilir.
- `for i in 1 2 3 4 5 6; do ...; done`: İsteği altı kez tekrarlar; `echo` her yanıttan sonra satır sonu ekler. `curl` çerez saklamadığı için istekler Pod'lar arasında dağılır. Router'ın varsayılan yük dengeleme algoritması (TLS passthrough dışındaki Route'larda) `random`'dır: Pod'lar sırayla değil rastgele seçilir; aynı Pod art arda gelebilir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
route.route.openshift.io/web created
NAME   HOST/PORT                    PATH   SERVICES   PORT   TERMINATION     WILDCARD
web    web-lab05.apps-crc.testing          web        8080   edge/Redirect   None
web-lab05.apps-crc.testing
web-6bb7d85c77-rxwd2
web-6bb7d85c77-sg9hg
web-6bb7d85c77-sg9hg
web-6bb7d85c77-rxwd2
web-6bb7d85c77-rxwd2
web-6bb7d85c77-rxwd2
```

Altı istekte iki farklı Pod yanıt verdi; üçüncü Pod (`68wtk`) bu altı istekte hiç seçilmedi. Rastgele seçimde bu normaldir; döngüyü bir kez daha çalıştırırsanız dağılım değişir.

![LAB-05-02 Adım B5: Route](images/LAB-05-02-adim-b5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `apiVersion: route.openshift.io/v1`: Kubernetes'te bulunmayan API grubu (görüntüde dosya `cat` ile gösterildi).
2. **2 numaralı çerçeve** — `web  web-lab05.apps-crc.testing … edge/Redirect`: OpenShift'in ürettiği ad ve TLS kipi.
3. **3 numaralı çerçeve** — Altı `web-6bb7d85c77-…` satırı: Her istek bir Pod adı döndürdü; istekler Pod'lar arasında dağıldı.

**`curl: (6) Could not resolve host` alırsanız:** Route adı VM'de çözülemiyordur. Provada bu hata **görülmedi**: OpenShift Local, Route adlarını VM'in `/etc/hosts` dosyasına `127.0.0.1` olarak kendiliğinden ekledi; yeni Route'un adı, `oc apply`'dan hemen sonra çalışan `curl` döngüsünde zaten çözülüyordu. Kendi kurulumunuzda ad çözülmüyorsa, adı API adresiyle aynı IP'ye zorlayarak deneyin:

```bash
getent hosts api.crc.testing
IP=$(getent hosts api.crc.testing | awk '{print $1}')
curl -sk --resolve "$HOST:443:$IP" "https://$HOST/"; echo
```

**Açıklama:** `getent hosts AD` bir adın VM'de neye çözüldüğünü gösterir (OpenShift Local'ın varsayılan ağ kipinde `127.0.0.1`). `awk '{print $1}'` satırın ilk sütununu (IP'yi) alır. `curl --resolve "AD:PORT:IP"` DNS'e sormadan o adı o IP'ye gönderir; HTTPS'teki ad (SNI) yine `$HOST` olarak kalır, böylece router isteği doğru Route'a eşler.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (yedek yol; `getent hosts "$HOST"` ile Route adının da sorgulandığı hali, diğer Route adları `…` ile kısaltıldı)

```text
127.0.0.1       api.crc.testing canary-openshift-ingress-canary.apps-crc.testing console-openshift-console.apps-crc.testing …
127.0.0.1       … web-lab05.apps-crc.testing
web-6bb7d85c77-sg9hg
```

İlk satır `getent hosts api.crc.testing`, ikinci satır `getent hosts "$HOST"` çıktısıdır: iki ad da `127.0.0.1`'e çözülüyor ve aynı `/etc/hosts` satırlarında Console, OAuth ve diğer Route adlarıyla birlikte duruyor. `--resolve` ile yapılan istek de bir Pod adı döndürdü.

![LAB-05-02 Adım B5: ad çözümü ve --resolve yedeği](images/LAB-05-02-adim-b5-yedek.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `127.0.0.1 … web-lab05.apps-crc.testing`: Route adı VM'in `/etc/hosts` dosyasında.
2. **2 numaralı çerçeve** — `web-6bb7d85c77-sg9hg`: `--resolve` yedek yolu da çalışıyor.

> **İpucu — Console'dan görmek (isteğe bağlı):** Mac'inizden SOCKS tüneliyle Web Console'u açtıysanız (ENV-01 kılavuzu, G.5) `developer` / `developer` ile girip Yol A'daki Adım A3, A4 ve A6'yı aynı proje (`lab05`) için yapabilirsiniz. Route adresini de aynı tarayıcıda açabilirsiniz.

**Doğrulama:** `curl` döngüsü en az iki farklı `web-...` Pod adı döndürüyor.

### Adım B6 — OpenShift'e özgü kaynak 2: `Project` ve API grupları

```bash
oc get projects
oc api-resources --api-group=project.openshift.io
oc api-resources --api-group=route.openshift.io
oc api-resources --api-group=build.openshift.io
oc api-resources --api-group=image.openshift.io
```

**Açıklama:**

- `oc get projects`: Görme yetkiniz olan projeleri listeler. `developer` olarak yalnızca kendi projelerinizi görürsünüz.
- `oc api-resources --api-group=GRUP`: Cluster'ın API sunucusunun o grupta tanıdığı kaynak türlerini listeler. Bu dört grubun hepsi OpenShift'in eklemesidir; M04'teki `kind` cluster'ında aynı komutlar boş liste döndürür.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME          DISPLAY NAME   STATUS
lab05                        Active
NAME              SHORTNAMES   APIVERSION                NAMESPACED   KIND
projectrequests                project.openshift.io/v1   false        ProjectRequest
projects                       project.openshift.io/v1   false        Project
NAME     SHORTNAMES   APIVERSION              NAMESPACED   KIND
routes                route.openshift.io/v1   true         Route
NAME           SHORTNAMES   APIVERSION              NAMESPACED   KIND
buildconfigs   bc           build.openshift.io/v1   true         BuildConfig
builds                      build.openshift.io/v1   true         Build
NAME                  SHORTNAMES   APIVERSION              NAMESPACED   KIND
images                             image.openshift.io/v1   false        Image
imagesignatures                    image.openshift.io/v1   false        ImageSignature
imagestreamimages     isimage      image.openshift.io/v1   true         ImageStreamImage
imagestreamimports                 image.openshift.io/v1   true         ImageStreamImport
imagestreammappings                image.openshift.io/v1   true         ImageStreamMapping
imagestreams          is           image.openshift.io/v1   true         ImageStream
imagestreamtags       istag        image.openshift.io/v1   true         ImageStreamTag
imagetags             itag         image.openshift.io/v1   true         ImageTag
```

Provada `developer`'ın başka bir lab'dan kalan bir projesi daha vardı; o satır çıktıdan ve görüntüden çıkarıldı. `image.openshift.io` grubu sekiz kaynak türü içeriyor; `NAMESPACED false` olanlar (`Image`, `ImageSignature`, `Project`, `ProjectRequest`) cluster kapsamlıdır.

![LAB-05-02 Adım B6: Project ve API grupları](images/LAB-05-02-adim-b6.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `lab05  Active`: `developer`'ın gördüğü proje.
2. **2 numaralı çerçeve** — `ProjectRequest` ve `Project`: `project.openshift.io` grubunun iki türü.
3. **3 numaralı çerçeve** — `Route`: `route.openshift.io` grubunun tek türü.

**Doğrulama:** `Project` ve `Route` dahil en az iki OpenShift'e özgü kaynak türü listelendi.

### Adım B7 — (İsteğe bağlı) Root isteyen bir Pod

```bash
cat > root-pod.yaml <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: root-test
  labels:
    app: root-test
spec:
  securityContext:
    runAsUser: 0
  containers:
  - name: main
    image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
    command: ["sleep", "3600"]
EOF
oc apply -f root-pod.yaml
oc get pod root-test
```

**Açıklama:** `spec.securityContext.runAsUser: 0`, Pod'un bütün container'larının root (UID 0) ile çalışmasını **ister**. Bu bir istek olduğu için OpenShift, Pod'u kaydetmeden önce SCC'lere göre denetler. `developer` kullanıcısının kullanabildiği SCC'ler UID'yi projenin aralığıyla sınırlar; hiçbir SCC bu isteği karşılamadığı için Pod **reddedilir** ve hiç oluşturulmaz.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (SCC listesinin sonu kısaltıldı)

```text
Error from server (Forbidden): error when creating "root-pod.yaml": pods "root-test" is forbidden: unable to validate against any security context constraint: [provider "anyuid": Forbidden: not usable by user or serviceaccount, provider restricted-v2: .containers[0].runAsUser: Invalid value: 0: must be in the ranges: [1001240000, 1001249999], provider restricted-v3: .spec.hostUsers: Invalid value: null: Host Users must be set to false, provider restricted-v3: .containers[0].runAsUser: Invalid value: 0: must be in the ranges: [1000, 65534], provider "restricted": Forbidden: not usable by user or serviceaccount, provider "nested-container": Forbidden: not usable by user or serviceaccount, provider "nonroot-v2": Forbidden: not usable by user or serviceaccount, … provider "privileged": Forbidden: not usable by user or serviceaccount]
Error from server (NotFound): pods "root-test" not found
```

**Yorum:** Mesaj, OpenShift'in denediği her SCC'yi ve neden uymadığını tek tek listeler: çoğu bu kullanıcıya hiç açık değildir (`not usable by user or serviceaccount`), `restricted-v2` UID 0'ı projenin aralığı dışında bulur, `restricted-v3` ise iki kez reddeder: Pod'da `hostUsers: false` yoktur ve `restricted-v3`'ün kendi aralığı (`[1000, 65534]`) da 0'ı içermez. Dikkat: `runAsUser`'ı Pod düzeyinde (`spec.securityContext`) yazdınız, ama mesaj alanı `.containers[0].runAsUser` olarak gösterir; Pod düzeyindeki değer her container'a uygulanarak denetlenir. Liste ve sıra sürüme göre değişebilir. Doğru çözüm SCC'yi gevşetmek değil, image'ı root gerektirmeyecek şekilde hazırlamaktır (M03). Bir yöneticinin kullanıcıya veya servis hesabına `anyuid` gibi bir SCC vermesi mümkündür, ama bu bir güvenlik kararıdır ve gerekçe ister (M10, M33).

![LAB-05-02 Adım B7: root isteyen Pod](images/LAB-05-02-adim-b7.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `runAsUser: 0`: Manifest'te root isteği.
2. **2 numaralı çerçeve** — `Error from server (Forbidden): … unable to validate against any security context constraint`: Pod kaydedilmeden reddedildi.
3. **3 numaralı çerçeve** — `must be in the ranges: [1001240000, 1001249999], provider restricted-v3: …`: `restricted-v2`'nin aralığı ve `restricted-v3`'ün `hostUsers` itirazı.
4. **4 numaralı çerçeve** — `Error from server (NotFound): pods "root-test" not found`: Pod hiç oluşmadı.

**Doğrulama:** `root-test` Pod'u yok (`NotFound`).

---

## Doğrulama

| Kontrol | ENV-00 (Console) | ENV-01 (`oc`) | Beklenen |
|---|---|---|---|
| Pod'lar çalışıyor | Workloads → Deployments → `web` | `oc get pods -l app=web` | 3 Pod, `Running`, `1/1` |
| Root olmayan UID | Pod → Terminal → `id`; YAML'da `runAsUser` | `oc exec "$POD" -- id` | `uid=0` değil; proje aralığından bir UID |
| SCC | Pod YAML'ında `openshift.io/scc` | `oc get pod "$POD" -o jsonpath=...` | `restricted-v2` (beklenen) |
| OpenShift'e özgü kaynak 1 | Networking → Routes → `web` → Location | `oc get route web`; `curl -sk https://$HOST/` | Bir `web-...` Pod adı |
| OpenShift'e özgü kaynak 2 | Home → Projects; API Explorer | `oc get project lab05`; `oc api-resources --api-group=...` | `Project` ve `Route` dahil en az iki tür |
| (İsteğe bağlı) Root Pod | Import YAML hatası | `oc apply -f root-pod.yaml` | `Forbidden`, Pod oluşmadı |

ENV-01 için tek komutla özet:

```bash
oc get deployment,service,route -l app=web
oc exec "$(oc get pods -l app=web -o jsonpath='{.items[0].metadata.name}')" -- id -u
```

**Açıklama:** `oc get A,B,C -l app=web`: Birden fazla kaynak türünü tek komutta, label'a göre listeler. `id -u`: Yalnızca sayısal UID'yi yazar; `0` olmamalıdır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME                  READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/web   3/3     3            3           5s

NAME          TYPE        CLUSTER-IP    EXTERNAL-IP   PORT(S)   AGE
service/web   ClusterIP   10.217.5.22   <none>        80/TCP    5s

NAME                           HOST/PORT                    PATH   SERVICES   PORT   TERMINATION     WILDCARD
route.route.openshift.io/web   web-lab05.apps-crc.testing          web        8080   edge/Redirect   None
1001240000
```

![LAB-05-02 Doğrulama](images/LAB-05-02-dogrulama.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `deployment.apps/web  3/3`: Üç kopya hazır.
2. **2 numaralı çerçeve** — `route.route.openshift.io/web … edge/Redirect`: Route yerinde.
3. **3 numaralı çerçeve** — `1001240000`: UID 0 değil.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `oc: command not found` (ENV-01) | Bu SSH oturumunda `crc oc-env` çalıştırılmadı | `eval $(crc oc-env)` |
| `error: You must be logged in to the server (Unauthorized)` | Oturum süresi doldu veya giriş yapılmadı | `oc login -u developer https://api.crc.testing:6443` |
| `The connection to the server api.crc.testing:6443 was refused` | OpenShift Local çalışmıyor | `crc status`; gerekirse `crc start` (ENV-01, H.1) |
| `oc login` sırasında "certificate signed by an unknown authority" sorusu | OpenShift Local kendinden imzalı sertifika kullanır | Lab ortamında `y`; gerçek bir cluster'da sertifikayı doğrulamadan onaylamayın |
| `Error from server (AlreadyExists): project.project.openshift.io "lab05" already exists` | Önceki denemenin temizliği yapılmadı | `oc project lab05` ile mevcut projeye geçin veya önce Temizlik bölümünü uygulayın |
| `Error from server (AlreadyExists): ... "web" already exists` (ENV-00) | Projede M04'ten kalan `web` nesnesi var | Mevcut nesneyi silin veya `oc apply` ile güncelleyin (ENV-00'da Console'dan silin) |
| Sandbox'ta proje oluşturma `Forbidden` | Sandbox'ta yeni proje oluşturulamaz | Size verilen `<kullanıcı>-dev` projesini kullanın |
| `Warning: would violate PodSecurity "restricted:latest"` | Manifest'te güvenlik alanları yazılmamış | Hata değil; nesne oluşturuldu. SCC alanları doldurur (Adım B3 yorumu) |
| Pod'lar `ImagePullBackOff` | `registry.k8s.io`'ya erişim sorunu veya image adı yanlış | `oc describe pod POD` → Events; image adını karakter karakter kontrol edin; VM'de `curl -sI https://registry.k8s.io` ile erişimi deneyin |
| Sandbox'ta `exceeded quota` | Projenin kaynak kotası doldu (eski uygulamalar) | Kullanmadığınız Deployment'ları silin; gerekirse `web` Deployment'ında kopya sayısını Console'dan 1'e indirin |
| `curl: (6) Could not resolve host: web-lab05.apps-crc.testing` | Route adı VM'de çözülmüyor | Adım B5'teki `--resolve` yedek yolu |
| Route adresi `Application is not available` sayfası döndürüyor | Pod'lar hazır değil, Service selector'ı veya Route `targetPort`'u yanlış | `oc get pods -l app=web`; `oc describe route web`; `oc get endpointslices -l kubernetes.io/service-name=web` |
| Tarayıcı Route için sertifika uyarısı veriyor (ENV-01) | OpenShift Local'ın uygulama sertifikası kendinden imzalı | Lab ortamında devam edebilirsiniz (ENV-01 kılavuzu, G.5) |
| `root-test` Pod'u `Forbidden` | Beklenen davranış: SCC root UID'yi reddeder | Adım B7 yorumu |
| `oc exec` için `Forbidden` | Bağlam `developer` değil veya başka bir projedesiniz | `oc whoami`; `oc project lab05` |
| `oc version` çıktısında `Server Version` satırı yok | `developer` `ClusterVersion` nesnesini okuyamaz | Normal; OpenShift sürümünü `crc status` gösterir |
| `oc get project lab05` silmeden sonra `Forbidden` | `developer` yalnızca üyesi olduğu projeleri görür | Normal; proje silinmiştir |

## Temizlik

> **Uyarı (yıkıcı işlem):** Silmeden önce hangi cluster'da, hangi kullanıcıyla ve hangi projede olduğunuzu kontrol edin. Yanlış projede `delete` çalıştırmak başka bir çalışmanızı silebilir.

### ENV-00 (Console)

1. **Networking → Routes → web** → Actions (üç nokta) → **Delete Route**.
2. **Networking → Services → web** → **Delete Service**.
3. **Workloads → Deployments → web** → **Delete Deployment**. Silme penceresinde bağımlı nesnelerin (ReplicaSet, Pod) de silineceğini onaylayan seçenek işaretliyse bırakın.
4. Challenge 3'ü yaptıysanız **Networking → Routes → web-plain** → Actions (üç nokta) → **Delete Route**.
5. Adım A7'yi denediyseniz **Workloads → Pods** listesinde `root-test` olmadığını kontrol edin (oluşturulmamış olmalı).
6. Projenizi **silmeyin**; Sandbox size bir tane verir.

**Temizliği doğrulama:** Workloads → Deployments, Networking → Services ve Networking → Routes sayfalarında `web` yok.

### ENV-01 (`oc`)

```bash
oc whoami
oc project
cd ~/m05/lab-05-02
oc delete -f web-route.yaml -f web-svc.yaml -f web-deploy.yaml
oc delete route web-plain --ignore-not-found
oc delete pod root-test --ignore-not-found
oc get all -l app=web
oc delete project lab05
oc delete project lab05b --ignore-not-found
oc get projects
```

**Açıklama:**

- `oc whoami` ve `oc project`: `developer` olduğunuzu ve `lab05` projesinde olduğunuzu doğrular.
- `oc delete -f ...`: Dosyalarla oluşturduğunuz Route, Service ve Deployment'ı siler; Deployment silinince ReplicaSet ve Pod'lar da silinir.
- `oc delete route web-plain --ignore-not-found`: Challenge 3'te oluşturduğunuz ikinci Route'u siler; oluşturmadıysanız `--ignore-not-found` hata vermez.
- `oc delete pod root-test --ignore-not-found`: Adım B7'deki Pod oluşmadığı için normalde silinecek bir şey yoktur; `--ignore-not-found` bu durumda hata vermez.
- `oc get all -l app=web`: Geriye bir şey kalmadığını gösterir. Hemen çalıştırırsanız Pod'ları birkaç saniye `Terminating` durumunda görebilirsiniz.
- `oc delete project lab05`: Projeyi ve içinde kalmış olabilecek her şeyi siler. Silme birkaç saniye sürer; bu sürede proje `Terminating` görünebilir.
- `oc delete project lab05b --ignore-not-found`: Challenge 2'de oluşturduğunuz ikinci projeyi siler; oluşturmadıysanız hata vermez.
- `oc get projects`: Silindiğini doğrular; `lab05` ve `lab05b` listede yoktur (silme sürerken `Terminating` görünebilir). Silinmiş projeye `oc get project lab05` ile bakarsanız `developer` kullanıcısı olarak `NotFound` değil `Forbidden` görürsünüz (provada gözlendi): normal kullanıcı yalnızca üyesi olduğu projeleri görebilir; proje silinince üyelik de gider. Bu ileti projenin artık olmadığı anlamına gelir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (Challenge 2–4 yapılmış haliyle; `developer`'ın başka bir lab'dan kalan projesinin satırı çıkarıldı)

```text
developer
Using project "lab05" on server "https://api.crc.testing:6443".
route.route.openshift.io "web" deleted from lab05 namespace
service "web" deleted from lab05 namespace
deployment.apps "web" deleted from lab05 namespace
route.route.openshift.io "web-plain" deleted from lab05 namespace
Warning: apps.openshift.io/v1 DeploymentConfig is deprecated in v4.14+, unavailable no sooner than v6.0+
NAME                       READY   STATUS        RESTARTS   AGE
pod/web-6dcf9cf7cb-94b9g   1/1     Terminating   0          71s
pod/web-6dcf9cf7cb-nttbz   1/1     Terminating   0          70s
pod/web-6dcf9cf7cb-rzcvr   1/1     Terminating   0          72s
project.project.openshift.io "lab05" deleted
project.project.openshift.io "lab05b" deleted
NAME          DISPLAY NAME   STATUS
```

Dikkat çekenler:

- `oc delete` iletileri `… deleted from lab05 namespace` biçimindedir; `oc`'nin yeni sürümleri silinen nesnenin namespace'ini de yazar.
- `oc delete pod root-test --ignore-not-found` hiçbir şey yazmadı (Pod hiç oluşmamıştı).
- `oc get all` bir `DeploymentConfig` kullanımdan kaldırma uyarısı basar: `all` kısayolu OpenShift'in eski `DeploymentConfig` türünü de sorgular. Uyarı bu lab için önemsizdir.
- Pod'lar silme komutundan hemen sonra hâlâ `Terminating`'dir; proje silinince hepsi gider.
- Son komutun çıktısında provada başka bir lab'ın projesi listelendi (görüntüden çıkarıldı). `developer`'ın hiç projesi kalmadıysa `No resources found` görürsünüz.

![LAB-05-02 Temizlik](images/LAB-05-02-temizlik.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Üç `… deleted from lab05 namespace` satırı: Route, Service ve Deployment silindi.
2. **2 numaralı çerçeve** — `route.route.openshift.io "web-plain" deleted …`: Challenge 3'ün Route'u silindi.
3. **3 numaralı çerçeve** — `Terminating` Pod'lar: Deployment silindi, Pod'lar kapanıyor.
4. **4 numaralı çerçeve** — `project.project.openshift.io "lab05" deleted`: Proje silindi.

Silinmiş projeye bakmak:

```bash
oc get project lab05
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Error from server (Forbidden): projects.project.openshift.io "lab05" is forbidden: User "developer" cannot get resource "projects" in API group "project.openshift.io" in the namespace "lab05"
```

![LAB-05-02 Temizlik: silinmiş projeye bakmak](images/LAB-05-02-temizlik-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Error from server (Forbidden): …`: `developer` silinmiş projeyi göremez; `NotFound` değil `Forbidden` döner.

Listede `lab05` `Terminating` olarak duruyorsa birkaç saniye bekleyip yeniden çalıştırın. `~/m05/lab-05-02/` dizinindeki manifest dosyalarını silmeniz gerekmez; içlerinde sır yoktur.

> **Not — Oturumu kapatma (ENV-01):** Bu labdan sonra çalışmaya devam etmeyecekseniz ENV-01 kılavuzundaki kapanış sırasını uygulayın: VM'de `crc stop`, ardından GCP VM'ini durdurun (Faz H.2). Çalışır bırakılan VM ücret üretmeye devam eder.

## Challenge

1. `web` Deployment'ını 5 kopyaya çıkarın. Bütün Pod'ların UID'leri aynı mı, farklı mı? Nedenini projenin UID aralığı açıklamasıyla ilişkilendirerek yazın.
2. (Yalnızca ENV-01) İkinci bir proje (`lab05b`) oluşturun, aynı Deployment'ı orada da çalıştırın ve iki projedeki UID'leri karşılaştırın. Ne gözlediniz?
3. (ENV-01; ENV-00'da Console'dan Service → Create Route) `oc expose service web --name web-plain` komutuyla ikinci bir Route oluşturun. İki Route'un YAML'larını (`oc get route web web-plain -o yaml`) karşılaştırın: hangi alanlar farklı, `web-plain`'e hangi şemayla (`http`/`https`) erişebiliyorsunuz?
4. Bu labdaki `web-deploy.yaml` dosyasına, `would violate PodSecurity` uyarısını ortadan kaldıracak `securityContext` alanlarını ekleyin ve uyarının kaybolduğunu gösterin. Pod'un UID'si değişti mi?

**İpucu 1:** `oc scale deployment/web --replicas=5`; Adım B4'teki `runAsUser` sorgusunu `{range .items[*]}` ile bütün Pod'lar için yazın. ENV-00'da Console'daki kopya sayısı okları.
**İpucu 2:** `oc get project lab05b -o jsonpath=...` ile aralığa bakın.
**İpucu 3:** `oc expose` bir Service'ten TLS'siz bir Route üretir.
**İpucu 4:** Uyarı metni hangi alanların eksik olduğunu tek tek söyler. `runAsUser` yazmanız gerekmez.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı (ENV-01):** Ön kontrol ~3 dk, B1–B3 ~6 dk, B4 ~4 dk, B5 ~4 dk, B6 ~2 dk, B7 ~2 dk, temizlik ~4 dk. ENV-00'da Import YAML adımları biraz daha uzun sürer.
- **Canlı demo (önerilen):** Aynı `web-deploy.yaml` dosyasını önce M04'teki `kind` cluster'ına, sonra OpenShift'e uygulayın ve iki terminali yan yana koyup `id` çıktılarını gösterin (`uid=0(root)` ile `uid=1000xxxxxx`). Ardından Console'da Topology görünümünü açın; Kubernetes'te hazır gelmeyen platform özelliklerinin somut örneğidir. `kind` ile OpenShift Local'ı aynı GCP VM'inde aynı anda çalıştırmayın; demoyu iki ayrı ortamda veya kayıtlı çıktıyla yapın.
- **Vurgulanacak noktalar:** (1) Manifest değişmedi, çalıştı. (2) Container kullanıcısı değişti; bunu kimse manifest'e yazmadı. (3) `Route` ve `Project` Kubernetes'te yoktur. (4) Sarı PodSecurity uyarısı hata değildir.
- **Sınıfa sorular:** "Sandbox'ta neden cluster-admin değilsiniz?" (paylaşımlı, çok kiracılı cluster; kendi projeniz dışında bir şeyi değiştirebilmek diğer kullanıcıları etkiler). "UID'yi biz yazmadık; kim yazdı ve neye göre?" (SCC, projenin UID aralığı).
- **Takılma noktaları:** ENV-01'de yeni SSH oturumunda `eval $(crc oc-env)` unutulur; `kubeadmin` bağlamında kalan öğrenci farklı (daha geniş) SCC'lerle karşılaşabilir, bu yüzden ön kontroldeki `oc whoami` atlanmamalı. ENV-00'da öğrenciler Import YAML'a iki dosyayı aynı anda yapıştırırsa da çalışır (`---` ile ayrılmışsa), ama lab dosya dosya ilerler.
- **Oturum yapışkanlığı:** Tarayıcıda hep aynı Pod adını gören öğrenciler "yük dengeleme çalışmıyor" sanır; Adım A5'teki notu gösterin, `curl` döngüsüyle farkı açıklayın.
- **Sınıf ortamı:** Her öğrenci kendi Sandbox'ını veya kendi OpenShift Local'ını kullanır; paylaşımlı bir cluster gerekmez. GCP VM'i kullanan öğrencilerin VM'i ders sonunda durdurduğunu kontrol edin.
- **Prova gözlemi (2026-12-10, ENV-01, OpenShift Local 5.0.0):** Yol B baştan sona geçti. Beklenenden farklı çıkanlar: (1) `developer` için `oc version` `Server Version` yazmıyor; (2) Adım B3'te PodSecurity uyarısı görünmedi (projeye etiket eklenmeden uygulandığı için olası; öğrencilerin bir kısmı görür, bir kısmı görmez, ikisi de normal); (3) Route adları VM'in `/etc/hosts` dosyasına `127.0.0.1` olarak kendiliğinden eklendi, `--resolve` yedeğine gerek kalmadı; (4) root Pod iletisinde `restricted-v3` iki kez geçiyor (`hostUsers` ve `[1000, 65534]` aralığı); (5) silinmiş projeye `developer` `Forbidden` alıyor. Challenge 3'te `oc expose` sonrası ilk istekler ~birkaç saniye `503` dönebilir (router yeniden yükleniyor); bkz. `instructor/challenge-solutions.md`.
- Ayrıntılı zaman planı, demo senaryosu ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | ENV-01 (Yol B): VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): geçti (ön kontrol, B1–B7, Doğrulama, Temizlik; Challenge 1–4 de çalıştırıldı). ENV-00 (Yol A, Developer Sandbox): prova edilmedi. 4.22.14: prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0 (Kubernetes v1.36.5), `developer` (`crc-developer` context'i) |
| Ürün sürümleri | OpenShift 5.0.0 (prova), 4.22 (hedef, prova edilmedi), `agnhost` 2.68.0, `ubi10/ubi-minimal` 10.3 |
| Kanıt | Yol B'deki "Gerçek çıktı" blokları ve `images/LAB-05-02-*.png`; challenge çıktıları `instructor/images/LAB-05-02-challenge-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | `labs/files/lab-05-02/` altındaki dört dosya lab metnindeki bloklarla bayt bayt karşılaştırıldı; `web-deploy.yaml` ve `web-svc.yaml` M04 `lab-04-04` kopyalarıyla aynıdır (provada `diff` ile yeniden doğrulandı) |
| Provada kapanan maddeler | Seçilen SCC `restricted-v2`; `id` biçimi `uid=…(…) gid=0(root) groups=0(root),…`; Route adı VM'de `/etc/hosts` ile çözülüyor, `--resolve` yedeği de çalışıyor; root Pod hata metni (5.0.0); silinmiş projeye `developer` yanıtı `Forbidden`; node adı `crc` |
| Provada farklı çıkan | `developer` için `oc version` `Server Version` yazmıyor; Adım B3'te PodSecurity uyarısı görünmedi (zamanlamaya bağlı, olası neden projenin henüz etiketlenmemiş olması); root Pod iletisinde alan `.containers[0].runAsUser` ve `restricted-v3` iki kez; `oc delete` iletileri `… deleted from lab05 namespace`; `oc get all` `DeploymentConfig` uyarısı basıyor. Metin buna göre güncellendi |
| Doğrulanmalı | ENV-00: Sandbox menü adları (Import YAML, Terminal, API Explorer), proje açıklamalarının görünürlüğü, Sandbox'taki OpenShift sürümü, Sandbox'ta seçilen SCC; PodSecurity uyarısının hangi koşulda göründüğü |

## Kaynaklar

- SCC, `restricted-v2`, `restricted-v3`, `MustRunAsRange`, `openshift.io/sa.scc.uid-range`: OpenShift 5.0 belgeleri, `openshift/openshift-docs` `enterprise-5.0` dalı, `modules/security-context-constraints-about.adoc` ve `modules/security-context-constraints-example.adoc` — 2026-12-07
- Kullanıcı namespace'leri ve `restricted-v3`: `modules/nodes-pods-user-namespaces-configuring.adoc` (aynı dal) — 2026-12-07
- Pod Security Admission ve SCC ilişkisi: `modules/security-context-constraints-psa-about.adoc` (aynı dal) — 2026-12-07
- Route oluşturma (`route.openshift.io/v1`, `spec.to`, `spec.port.targetPort`, `host` yazılmazsa üretilmesi): `modules/nw-creating-a-route.adoc` (aynı dal) — 2026-12-07
- Web Console görünümlerinin birleşmesi (4.19+): `snippets/snip-unified-perspective-web-console.adoc` (aynı dal) — 2026-12-07
- Route'larda çerezle oturum yapışkanlığı: `modules/nw-using-cookies-keep-route-statefulness.adoc` (aynı dal) — 2026-12-07
- Varsayılan yük dengeleme algoritması (`random`): `modules/nw-route-specific-annotations.adoc` (aynı dal) — 2026-12-07
- `restricted-v3`'ün 4.20'den beri `system:authenticated` grubuna bağlı olması: <https://github.com/openshift/cluster-kube-apiserver-operator/tree/release-4.22/bindata/bootkube/scc-manifests> — 2026-12-08
- SCC seçimi ve `hostUsers` doğrulaması: <https://github.com/openshift/apiserver-library-go/blob/master/pkg/securitycontextconstraints/sccmatching/provider.go> — 2026-12-08
- OpenShift 5.0.0 bileşen sürümleri (Kubernetes 1.36.5): <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/5.0.0/release.txt> — 2026-12-08
- OpenShift Local ile `oc` kullanımı (`crc oc-env`, `oc login -u developer`): [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md), Faz F–G; <https://crc.dev/docs/installing/> — 2026-12-07
- Developer Sandbox koşulları ve namespace şablonu: <https://developers.redhat.com/developer-sandbox/faq>, <https://github.com/codeready-toolchain/host-operator/tree/master/deploy/templates/nstemplatetiers/base1ns> — 2026-12-07
- `agnhost` image'ı (Alpine tabanı, `serve-hostname`): <https://github.com/kubernetes/kubernetes/blob/master/test/images/agnhost/README.md>, <https://github.com/kubernetes/kubernetes/blob/master/test/images/agnhost/Dockerfile> — 2026-12-07
