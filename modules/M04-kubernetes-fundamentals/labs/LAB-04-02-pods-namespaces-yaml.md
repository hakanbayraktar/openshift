# LAB-04-02 — İlk Pod, Namespace ve YAML Manifest

Bu labda `lab04` namespace'ini oluşturur, ilk Pod'unuzu önce buyurgan bir komutla, sonra elle yazdığınız bir YAML manifest'iyle çalıştırır; Pod'un içine bakar, ona `port-forward` ile erişir, çok container'lı bir Pod kurar ve Pod aşamalarını gözlemlersiniz.

| | |
|---|---|
| **Modül** | M04 — Kubernetes Temel Kavramları |
| **Seviye** | Seviye 0 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | ENV-02 — Podman üzerinde `kind` (tam) · ENV-00 Developer Sandbox (Namespace oluşturma adımı atlanır) · ENV-01 OpenShift Local (`oc new-project`) |
| **Gerekli yetki** | Yerelde cluster-admin (Namespace oluşturma); sonrası yalnızca namespace düzeyi |
| **Öğrenci başına ortam** | Kendi `kind` cluster'ı veya kendi Sandbox projesi |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Bir Namespace **oluşturabilecek** ve `kubectl` context'inin varsayılan namespace'ini **ayarlayabileceksiniz**.
- Bir Pod'u buyurgan olarak (`kubectl run`) ve bildirimsel olarak (`kubectl apply -f`) **oluşturabileceksiniz**; ikisinin farkını **açıklayabileceksiniz**.
- Bir manifest'in dört ana alanını (`apiVersion`, `kind`, `metadata`, `spec`) elle **yazabilecek**, cluster'ın yazdığı `status`'u **okuyabileceksiniz**.
- `describe`, `logs`, `exec` ve `port-forward` ile bir Pod'u **inceleyebileceksiniz**.
- Pod aşamalarını ve `restartPolicy`'nin etkisini **gözlemleyebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** 30 dk · **Temizlik:** 3 dk + challenge (isteğe bağlı) 10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-04-01` tamamlandı; `m04` cluster'ı çalışıyor.
- [ ] Ders notunun 5.4–5.7 bölümlerini okudunuz.
- [ ] Ön kontrol:

```bash
kubectl config current-context
kubectl get nodes
```

**Açıklama:** Her labın ilk işi doğru cluster'da olduğunuzu doğrulamaktır.

Beklenen: `kind-m04` ve `m04-control-plane` için `Ready`. (ENV-00/01'de kendi context'inizin adı ve `get nodes` yerine `kubectl get pods` hatasız çalışmalı.)

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-02 — `kind` (Linux, macOS, Windows) | DOCUMENTED | Yok |
| ENV-00 Developer Sandbox | DOCUMENTED (doğrulanmadı) | Adım 1 yapılamaz; size verilen `<kullanıcı>-dev` projesini kullanırsınız. Lab boyunca `lab04` yazan yerlerde kendi proje adınızı düşünün. |
| ENV-01 OpenShift Local | DOCUMENTED (doğrulanmadı) | Adım 1'de `kubectl create namespace` yerine `oc new-project lab04` (`developer` kullanıcısı). |

## Senaryo

Kubernetes'te çalıştırabileceğiniz en küçük birim Pod'dur. Bu labda küçük bir web uygulamasını (her isteğe kendi Pod adını döndüren `agnhost serve-hostname`) bir Pod olarak çalıştıracak, önce tek komutla, sonra kalıcı bir YAML dosyasıyla tanımlayacaksınız. Bu dosya, sonraki lablarda yazacağınız Deployment'ların `template` kısmının temelidir.

Oluşturulacaklar: `lab04` Namespace'i (**sonraki lablar kullanır, silinmez**); `hello`, `web`, `duo`, `once`, `fail`, `crash` Pod'ları (temizlikte silinir); `~/m04/lab-04-02/` dizininde manifest dosyaları.

```mermaid
flowchart LR
    subgraph NS["Namespace lab04"]
        subgraph P1["Pod web (IP: 10.244.0.x)"]
            C1["container web<br/>agnhost serve-hostname :8080"]
        end
        subgraph P2["Pod duo (tek IP)"]
            C2["container web :8080"]
            C3["container sidecar<br/>curl localhost:8080"]
            C3 -->|localhost| C2
        end
    end
    PF["Siz: curl localhost:18080"] -->|kubectl port-forward 18080:8080| C1
```

## Adımlar

### Adım 1 — `lab04` namespace'ini oluşturun

```bash
kubectl get namespaces
kubectl create namespace lab04
kubectl get namespace lab04 -o yaml
```

**Açıklama:** `create namespace` buyurgan bir komuttur: namespace'i hemen oluşturur. `-o yaml` nesnenin cluster'daki halini gösterir; `metadata` altında `name`, cluster'ın eklediği `uid`, `creationTimestamp` ve `kubernetes.io/metadata.name` label'ını, en altta `status.phase: Active`'i görürsünüz.

**Örnek çıktı (son komut, kısaltılmış):**

```text
apiVersion: v1
kind: Namespace
metadata:
  creationTimestamp: "2026-12-07T10:00:00Z"
  labels:
    kubernetes.io/metadata.name: lab04
  name: lab04
  resourceVersion: "1234"
  uid: 3f1c...
spec:
  finalizers:
  - kubernetes
status:
  phase: Active
```

Aynı nesnenin bildirimsel karşılığını görün (bu komut bir şey oluşturmaz):

```bash
kubectl create namespace lab04 --dry-run=client -o yaml
```

**Açıklama:** `--dry-run=client` nesneyi API sunucusuna göndermeden yalnızca YAML'ını üretir. Bu dört-beş satır, `kubectl apply -f` ile kullanacağınız bir manifest'tir.

Şimdi bu namespace'i varsayılan yapın; böylece lab boyunca `-n lab04` yazmanız gerekmez:

```bash
kubectl config set-context --current --namespace=lab04
kubectl config view --minify -o jsonpath='{..namespace}'; echo
```

**Açıklama:** `set-context --current --namespace=lab04` etkin context'in varsayılan namespace'ini değiştirir. İkinci komut bu ayarı okur; `-o jsonpath='{..namespace}'` çıktının içindeki `namespace` alanlarını bulur, `echo` satır sonu ekler. Beklenen: `lab04`.

> **ENV-00/01:** Sandbox'ta bu adımı atlayın; `kubectl config view --minify -o jsonpath='{..namespace}'` size verilen projeyi göstermelidir. OpenShift Local'da `oc new-project lab04` hem projeyi oluşturur hem varsayılan yapar.

### Adım 2 — İlk Pod: buyurgan yol

```bash
mkdir -p ~/m04/lab-04-02 && cd ~/m04/lab-04-02
kubectl run hello --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --port=8080 -- serve-hostname --http=true --port=8080
kubectl get pods -w
```

**Açıklama:**

- `kubectl run AD --image=IMAGE` tek bir Pod oluşturur (Deployment değil).
- `--port=8080` container'ın `containerPort` alanını doldurur; bilgi amaçlıdır.
- `--` işaretinden sonraki her şey container'a **argüman** olarak verilir. agnhost image'ının giriş noktası `/agnhost`'tur; `serve-hostname --http=true --port=8080` onun alt komutudur: 8080'de HTTP dinler ve her isteğe kendi host adını (Pod adı) döndürür.
- `get pods -w` değişiklikleri canlı izler. `Pending` → `ContainerCreating` → `Running` geçişini görünce `Ctrl+C` ile çıkın. İlk seferde image indirildiği için 10–60 saniye sürebilir.

**Örnek çıktı:**

```text
pod/hello created
NAME    READY   STATUS              RESTARTS   AGE
hello   0/1     ContainerCreating   0          2s
hello   1/1     Running             0          9s
```

Pod'u ayrıntılı listeleyin:

```bash
kubectl get pod hello -o wide
```

**Örnek çıktı:**

```text
NAME    READY   STATUS    RESTARTS   AGE   IP           NODE                NOMINATED NODE   READINESS GATES
hello   1/1     Running   0          30s   10.244.0.5   m04-control-plane   <none>           <none>
```

`IP` sütunu Pod'un cluster içindeki IP'sidir; `NODE` hangi node'a zamanlandığını gösterir. `READY 1/1`: Pod'daki 1 container'ın 1'i hazır.

### Adım 3 — Pod'un içine bakın

```bash
kubectl describe pod hello
```

**Açıklama:** `describe` Pod'un okunabilir bir özetini verir. En önemli kısım **en alttaki `Events`** bölümüdür: zamanlayıcı ve kubelet'in bu Pod için ne yaptığını sırayla anlatır.

**Örnek çıktı (sondaki Events kısmı):**

```text
Events:
  Type    Reason     Age   From               Message
  ----    ------     ----  ----               -------
  Normal  Scheduled  60s   default-scheduler  Successfully assigned lab04/hello to m04-control-plane
  Normal  Pulling    59s   kubelet            Pulling image "registry.k8s.io/e2e-test-images/agnhost:2.68.0"
  Normal  Pulled     52s   kubelet            Successfully pulled image "registry.k8s.io/e2e-test-images/agnhost:2.68.0" in 6.9s
  Normal  Created    52s   kubelet            Created container: hello
  Normal  Started    52s   kubelet            Started container hello
```

Ders notunun 6. bölümündeki sıra diyagramıyla karşılaştırın: önce zamanlayıcı (`Scheduled`), sonra kubelet (`Pulling`, `Pulled`, `Created`, `Started`).

```bash
kubectl logs hello
kubectl exec hello -- hostname
kubectl exec hello -- curl -s http://localhost:8080
```

**Açıklama:**

- `logs` container'ın standart çıktısını gösterir (M03'teki `podman logs` ile aynı fikir).
- `exec POD -- KOMUT` çalışan container'ın içinde bir komut çalıştırır; `--` işareti `kubectl`'in seçeneklerini container'daki komuttan ayırır. agnhost image'ı Alpine Linux tabanlıdır ve içinde `sh`, `bash`, `curl`, `dig` bulunur.
- Container içinden `localhost:8080`'e istek atınca uygulama host adını, yani `hello` döndürür.

**Örnek çıktı (son iki komut):**

```text
hello
hello
```

> **İpucu:** Etkileşimli bir shell için `kubectl exec -it hello -- sh`. `-i` girdiyi açık tutar, `-t` bir terminal ayırır. Çıkmak için `exit`.

### Adım 4 — `spec` ve `status`: cluster'ın yazdığı kısım

```bash
kubectl get pod hello -o yaml > hello-from-cluster.yaml
grep -n -E '^(apiVersion|kind|metadata|spec|status):' hello-from-cluster.yaml
kubectl get pod hello -o jsonpath='{.status.phase} {.status.podIP} {.spec.nodeName}{"\n"}'
```

**Açıklama:** İlk komut Pod'un cluster'daki tam halini bir dosyaya yazar. `grep -n -E '^(...):'` satır başındaki beş üst düzey alanı ve satır numaralarını bulur. `-o jsonpath='{...}'` tek tek alanları okur: `.status.phase` aşama, `.status.podIP` IP, `.spec.nodeName` atanan node; `{"\n"}` satır sonu ekler.

**Örnek çıktı:**

```text
1:apiVersion: v1
2:kind: Pod
3:metadata:
17:spec:
82:status:
Running 10.244.0.5 m04-control-plane
```

Dosyayı bir editörle açıp (`less hello-from-cluster.yaml`, çıkmak için `q`) şunları bulun: sizin yazmadığınız ama cluster'ın varsayılan olarak doldurduğu `spec` alanları (`restartPolicy: Always`, `dnsPolicy`, `terminationGracePeriodSeconds`), `status.conditions` listesi (`PodScheduled`, `Initialized`, `ContainersReady`, `Ready`) ve `status.containerStatuses[].state.running`. **`status`'u siz yazmazsınız**; bir manifest'e `status` yazsanız bile cluster onu yok sayar.

### Adım 5 — İskelet üretin, buyurgan Pod'u silin

```bash
kubectl run hello --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --port=8080 --dry-run=client -o yaml -- serve-hostname --http=true --port=8080 > hello-skeleton.yaml
cat hello-skeleton.yaml
kubectl delete pod hello
```

**Açıklama:** Adım 2'deki komutun aynısına `--dry-run=client -o yaml` eklerseniz Pod oluşturulmaz, yalnızca YAML'ı üretilir. `hello-from-cluster.yaml` ile karşılaştırın: iskelet çok daha kısadır, çünkü `status` ve varsayılan değerler yoktur. `delete pod` Pod'u siler; Pod'un container'ına önce kibarca kapanma sinyali (`SIGTERM`, M01) gönderilir, varsayılan olarak 30 saniye beklenir.

**Örnek çıktı (`cat`):**

```text
apiVersion: v1
kind: Pod
metadata:
  labels:
    run: hello
  name: hello
spec:
  containers:
  - args:
    - serve-hostname
    - --http=true
    - --port=8080
    image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
    name: hello
    ports:
    - containerPort: 8080
    resources: {}
  dnsPolicy: ClusterFirst
  restartPolicy: Always
status: {}
```

`kubectl run`, Pod'a otomatik olarak `run: hello` label'ı ekler.

### Adım 6 — Manifest'i elle yazın

Şimdi aynı Pod'u `web` adıyla, **iskeleti kopyalamadan, elle** yazın. Editörünüzle (ör. `nano web-pod.yaml`) aşağıdaki içeriği oluşturun. Girintiye dikkat edin: yalnızca boşluk, her düzeyde iki boşluk.

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: web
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

**Açıklama:** `args` listesi bu kez köşeli parantezli "akış" biçimiyle yazıldı; YAML'da `args:` altında `- serve-hostname` satırlarıyla yazmakla aynıdır. `labels` altındaki `app: web`, sonraki lablarda Service'in bu Pod'u bulmasını sağlayacak.

Kopyala-yapıştır yapmak isterseniz aynı dosyayı tek komutla da oluşturabilirsiniz (ama en az bir kez elle yazmanız önerilir):

> **İpucu:** Bu labdaki `<<'EOF'` dosyalarının hazır kopyaları kurs reposunda `modules/M04-kubernetes-fundamentals/labs/files/lab-04-02/` klasöründedir. Dosyaları yine kendiniz yazın; girinti hatası ararken kendi dosyanızı hazır kopyayla karşılaştırın: `REPO=~/openshift` (repoyu klonladığınız dizin) ve ardından `diff -u web-pod.yaml "$REPO/modules/M04-kubernetes-fundamentals/labs/files/lab-04-02/web-pod.yaml"`. Çıktı boşsa iki dosya aynıdır.

```bash
cat > web-pod.yaml <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: web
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
```

Uygulayın ve tekrar uygulayın:

```bash
kubectl apply -f web-pod.yaml
kubectl apply -f web-pod.yaml
kubectl get pods --show-labels
```

**Açıklama:** İlk `apply` Pod'u oluşturur (`created`). İkinci `apply` dosyadaki istenen durumu cluster'la karşılaştırır, fark bulmaz ve `unchanged` yazar. Bildirimsel modelin "tekrar çalıştırılabilir" olması budur (ders notu 5.3). `--show-labels` label'ları gösterir.

**Örnek çıktı:**

```text
pod/web created
pod/web unchanged
NAME   READY   STATUS    RESTARTS   AGE   LABELS
web    1/1     Running   0          5s    app=web
```

Şimdi dosyaya bir label ekleyin: `labels:` altına `app: web` ile aynı hizada `tier: frontend` satırını yazın, kaydedin ve uygulayın:

```bash
kubectl apply -f web-pod.yaml
kubectl get pod web --show-labels
```

Beklenen: `pod/web configured` ve `LABELS` sütununda `app=web,tier=frontend`.

Son olarak Pod'un değiştirilemeyen bir alanını değiştirmeyi deneyin: dosyada `containerPort: 8080` değerini `8081` yapın ve uygulayın:

```bash
kubectl apply -f web-pod.yaml
```

**Örnek çıktı (kısaltılmış):**

```text
The Pod "web" is invalid: spec: Forbidden: pod updates may not change fields other than `spec.containers[*].image`, ...
```

**Açıklama:** Çalışan bir Pod'un `spec`'inin büyük kısmı **değiştirilemez (immutable)**. Bir Pod'u "değiştirmek" çoğu zaman silip yeniden oluşturmak demektir. Bu işi sizin yerinize yapan nesne Deployment'tır (LAB-04-03). Dosyadaki değeri `8080`'e geri alın ve `kubectl apply -f web-pod.yaml` ile `unchanged` gördüğünüzü doğrulayın.

### Adım 7 — `port-forward` ile Pod'a erişin

Pod IP'si (`10.244.x.x`) yalnızca cluster içinden erişilebilir. Kendi makinenizden denemek için `kubectl` bir tünel açabilir:

```bash
kubectl port-forward pod/web 18080:8080 > /tmp/pf-web.log 2>&1 &
sleep 2
curl -s http://localhost:18080; echo
kill %1
```

**Açıklama:**

- `port-forward pod/web 18080:8080` yerel makinenizin 18080 portunu Pod'un 8080 portuna bağlar; sıra M03'teki `podman run -p` ile aynıdır: **yerel:hedef**. Trafik API sunucusu üzerinden tünellenir; Service veya NodePort gerekmez. Hata ayıklama içindir, kalıcı erişim yolu değildir.
- Sondaki `&` komutu arka planda çalıştırır (M01 5.6); çıktısı `/tmp/pf-web.log` dosyasına yönlendirilir. `sleep 2` tünelin açılmasını bekler.
- `curl` yanıtı `web` olmalıdır. `echo` satır sonu ekler.
- `kill %1` arka plandaki 1 numaralı işi (port-forward) sonlandırır.

**Örnek çıktı:**

```text
[1] 12345
web
```

> **Not:** İsterseniz `kubectl port-forward pod/web 18080:8080` komutunu `&` olmadan ikinci bir terminalde çalıştırıp ilk terminalden `curl` yapabilirsiniz; işiniz bitince ikinci terminalde `Ctrl+C`. GCP VM'inde ikinci terminal, ikinci bir `gcloud compute ssh` oturumudur.

### Adım 8 — Çok container'lı Pod

Aynı Pod'daki container'ların ağı paylaştığını gösterin. `duo-pod.yaml`:

```bash
cat > duo-pod.yaml <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: duo
  labels:
    app: duo
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: web
    image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
    args: ["serve-hostname", "--http=true", "--port=8080"]
    ports:
    - containerPort: 8080
  - name: sidecar
    image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
    command: ["/bin/sh", "-c"]
    args: ["while true; do echo \"$(date +%T) yanit: $(curl -s http://localhost:8080)\"; sleep 5; done"]
EOF
kubectl apply -f duo-pod.yaml
kubectl get pod duo
```

**Açıklama:**

- `containers` listesinde iki öğe var: `web` ve `sidecar`. İkisi aynı image'ı kullanır (yeniden indirme olmasın diye) ama farklı süreçler çalıştırır.
- `sidecar`'da `command` image'ın giriş noktasını (`/agnhost`) `/bin/sh -c` ile değiştirir; `args` shell'e verilecek komut satırıdır: her 5 saniyede bir `localhost:8080`'e istek atar ve yanıtı saatle birlikte yazar. Tırnak içindeki `\"` YAML'da çift tırnak karakterinin kendisidir.
- `terminationGracePeriodSeconds: 5` Pod silinirken container'lara kapanmaları için tanınan süreyi varsayılan 30 saniyeden 5 saniyeye indirir. `sidecar`'daki `/bin/sh` döngüsü kapanma sinyalini (`SIGTERM`) dinlemez; bu satır olmasaydı `kubectl delete` her seferinde 30 saniye bekler, süre dolunca container'ı `SIGKILL` ile sonlandırırdı. Gerçek uygulamalarda bu süreyi uygulamanın düzgün kapanabileceği kadar uzun tutarsınız.
- `sidecar`'ın `localhost:8080` ile `web` container'ına ulaşabilmesinin tek nedeni aynı Pod'da, yani aynı ağ namespace'inde olmalarıdır (M03'teki `podman pod` ile aynı).

Beklenen: `READY 2/2` (iki container'ın ikisi de hazır).

```bash
sleep 12
kubectl logs duo -c sidecar --tail=3
kubectl exec duo -c web -- hostname
```

**Açıklama:** Çok container'lı Pod'da `logs` ve `exec` için hangi container'ı istediğinizi `-c AD` ile söylersiniz. Söylemezseniz `kubectl` varsayılan container'ı seçer ve bunu bir satırla bildirir. `--tail=3` son üç satırı gösterir.

**Örnek çıktı:**

```text
10:15:03 yanit: duo
10:15:08 yanit: duo
10:15:13 yanit: duo
duo
```

Yanıt `duo`'dur, çünkü iki container da Pod'un host adını paylaşır.

### Adım 9 — Pod aşamaları ve `restartPolicy`

Üç kısa ömürlü Pod oluşturun:

```bash
kubectl run once  --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --restart=Never --command -- sh -c 'echo "is bitti"; exit 0'
kubectl run fail  --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --restart=Never --command -- sh -c 'echo "hata"; exit 3'
kubectl run crash --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --restart=Always --command -- sh -c 'echo "coktum"; exit 3'
sleep 20
kubectl get pods once fail crash
```

**Açıklama:**

- `--restart=Never` Pod'un `restartPolicy`'sini `Never` yapar: container bitince yeniden başlatılmaz. `--restart=Always` varsayılandır.
- `--command --` sonrasındaki her şeyi image'ın giriş noktası yerine çalıştırır (`args` değil `command` olarak). `sh -c '...; exit N'` belirli bir çıkış koduyla biten bir süreçtir.
- `kubectl get pods AD1 AD2 AD3` yalnızca adı verilen Pod'ları listeler.

**Örnek çıktı:**

```text
NAME    READY   STATUS             RESTARTS      AGE
crash   0/1     CrashLoopBackOff   2 (15s ago)   20s
fail    0/1     Error              0             20s
once    0/1     Completed          0             20s
```

Aşamaları doğrudan okuyun:

```bash
for p in once fail crash; do echo "$p: $(kubectl get pod $p -o jsonpath='{.status.phase}')"; done
kubectl logs crash --previous
kubectl describe pod crash | grep -A3 'Last State'
```

**Açıklama:** `for p in ...; do ...; done` döngüsü her Pod için aşamayı yazar (M01'de döngüye kısaca değinildi). `logs --previous` yeniden başlamış container'ın **önceki** çalışmasının çıktısıdır; çöken uygulamaların hata mesajı çoğu zaman yalnızca orada bulunur.

**Örnek çıktı:**

```text
once: Succeeded
fail: Failed
crash: Running
coktum
    Last State:     Terminated
      Reason:       Error
      Exit Code:    3
```

Yorum:

| Pod | `restartPolicy` | Çıkış kodu | `STATUS` | Aşama (`phase`) |
|---|---|---|---|---|
| `once` | `Never` | 0 | `Completed` | `Succeeded` |
| `fail` | `Never` | 3 | `Error` | `Failed` |
| `crash` | `Always` | 3 | `CrashLoopBackOff` | `Running` (kubelet yeniden başlatmayı sürdürüyor) |

`crash` Pod'unda `RESTARTS` sayısı artmaya devam eder ve iki deneme arasındaki bekleme giderek uzar. `STATUS` sütunu ile `phase` alanının aynı şey olmadığına dikkat edin.

### Adım 10 — Pod geçicidir

```bash
kubectl get pod web -o jsonpath='{.status.podIP}{"\n"}'
kubectl delete pod web
kubectl apply -f web-pod.yaml
kubectl wait --for=condition=Ready pod/web --timeout=60s
kubectl get pod web -o jsonpath='{.status.podIP}{"\n"}'
```

**Açıklama:** Pod'u silip aynı dosyadan yeniden oluşturursunuz. `kubectl wait --for=condition=Ready` Pod hazır olana kadar (en çok 60 saniye) bekler. İki IP'yi karşılaştırın: büyük olasılıkla farklıdır. Ad aynı olsa da bu **yeni bir Pod**'dur (`uid`'i de farklıdır). Pod IP'sine bağlanan bir istemci şimdi boşluğa istek atardı; çözüm LAB-04-04'teki Service'tir.

## Doğrulama

Temizlikten önce çalıştırın:

```bash
kubectl get namespace lab04 -o jsonpath='{.status.phase}{"\n"}'
kubectl get pod web -o jsonpath='{.status.phase} {.status.podIP}{"\n"}'
kubectl get pod duo -o jsonpath='{.status.containerStatuses[*].ready}{"\n"}'
kubectl port-forward pod/web 18080:8080 > /tmp/pf-web.log 2>&1 &
sleep 2; curl -s http://localhost:18080; echo; kill %1
```

| Kontrol | Beklenen |
|---|---|
| Namespace | `Active` (ENV-00'da bu satırı atlayın) |
| `web` Pod'u | `Running` ve bir IP adresi (ör. `Running 10.244.0.9`) |
| `duo` Pod'u | `true true` |
| `port-forward` + `curl` | `web` |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `Error from server (AlreadyExists): namespaces "lab04" already exists` | Namespace daha önce oluşturuldu | Sorun değil; devam edin |
| `Error from server (Forbidden): namespaces is forbidden` (Sandbox) | Sandbox'ta namespace oluşturma yetkiniz yok | Adım 1'i atlayın, kendi projenizi kullanın |
| `No resources found in default namespace.` | Varsayılan namespace `lab04` yapılmadı | Adım 1'deki `set-context` komutu; veya `-n lab04` |
| `error: error parsing web-pod.yaml: error converting YAML to JSON: yaml: line 9: ...` | Girinti hatası veya sekme karakteri | `grep -n $'\t' web-pod.yaml` sekme içeren satırları numarasıyla gösterir (ya da `cat -et web-pod.yaml`: sekmeler `^I` görünür; `cat -A` macOS'ta yoktur); sekmeleri boşlukla değiştirin; hizaları ders notu 5.5'teki örnekle karşılaştırın |
| `strict decoding error: unknown field "spec.containers[0].port"` | Alan adı yanlış (`port` değil `ports`, liste) | `kubectl explain pod.spec.containers.ports` |
| `ErrImagePull` / `ImagePullBackOff` | Image adında yazım hatası | `kubectl describe pod AD` → Events; image adını düzeltin, Pod'u silip yeniden oluşturun |
| `curl: (7) Failed to connect to localhost port 18080` | `port-forward` başlamadı veya kapandı | `cat /tmp/pf-web.log`; `jobs` ile arka plan işini kontrol edin; port 18080 doluysa başka bir yerel port seçin |
| `error: unable to forward port because pod is not running` | Pod henüz `Running` değil | `kubectl get pod web`; hazır olana kadar bekleyin |
| `Defaulted container "web" out of: web, sidecar` | Çok container'lı Pod'da `-c` verilmedi | Hata değil, bilgi; istediğiniz container'ı `-c` ile seçin |
| `kill: %1: no such job` | Port-forward başka bir terminalde veya zaten bitmiş | `jobs`; gerekirse `pkill -f 'port-forward pod/web'` |

## Temizlik

> **Uyarı (yıkıcı işlem):** Aşağıdaki komutlar bu labda oluşturulan Pod'ları siler. Önce doğru cluster ve namespace'te olduğunuzu kontrol edin.

```bash
kubectl config current-context
kubectl config view --minify -o jsonpath='{..namespace}'; echo
cd ~/m04/lab-04-02
kubectl delete -f web-pod.yaml -f duo-pod.yaml
kubectl delete pod once fail crash
```

**Açıklama:** İlk iki komut `kind-m04` ve `lab04` yazmalıdır. `kubectl delete -f DOSYA` dosyada tanımlı nesneleri siler; birden çok `-f` verilebilir. Buyurgan oluşturduğunuz Pod'ları adlarıyla silersiniz (`hello` Adım 5'te silinmişti).

> **Not:** `lab04` namespace'ini **silmeyin**; sonraki lablar onu kullanır. Silinmesi LAB-04-09'un temizliğindedir.

**Temizliği doğrulama:**

```bash
kubectl get pods
```

Beklenen: `No resources found in lab04 namespace.` (Silinen Pod'lar birkaç saniye `Terminating` görünebilir.)

## Challenge

1. `default` namespace'inde, `lab04`'teki `web` ile **aynı adlı** bir Pod oluşturun (manifest'i değiştirmeden, yalnızca komut satırından namespace vererek). İki Pod'u tek komutla, hangi namespace'te olduklarını gösterecek şekilde listeleyin. Sonra `default`'taki Pod'u silin.
2. `web` Pod'unu manifest'e **dokunmadan** komut satırından `env=lab` label'ıyla etiketleyin, sonra o label'ı kaldırın. Sonra aynı label'ı manifest'e ekleyip `apply` edin. İki yöntemin farkı nedir?
3. `kubectl explain` kullanarak bir Pod'a bir ortam değişkeni (`env`) eklemek için hangi alanın, hangi düzeyde yazıldığını bulun ve `web-pod.yaml`'a `GREETING=merhaba` ekleyin. Pod'u yeniden oluşturup değeri container içinde gösterin.

**İpucu 1:** `kubectl apply -f DOSYA -n NAMESPACE`; listeleme için `-A`.
**İpucu 2:** Adım 6'daki `kubectl label` komutlarını ve ders notu 5.8'i hatırlayın. Hangisi Git'te iz bırakır?
**İpucu 3:** `kubectl explain pod.spec.containers.env`; değeri görmek için `kubectl exec web -- printenv GREETING`. Adım 6'nın son kısmını hatırlayın: mevcut Pod'a `env` eklemek `apply` ile mümkün mü?

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–3 ~10 dk, Adım 4–6 ~10 dk, Adım 7–8 ~7 dk, Adım 9–10 ~6 dk.
- **Vurgu (atlanamaz):** Adım 6'da en az bir manifest'i **elle** yazdırın (kopyala-yapıştır değil); girinti hatalarıyla burada, kontrollü ortamda karşılaşmaları istenir. "Immutable" hatası, Deployment'a geçişin gerekçesidir; LAB-04-03'ün girişinde buna geri dönün.
- **M03 bağlantısı:** Adım 8'den önce sorun: "M03'te `podman pod` ile ne yapmıştık?" `podman kube generate` çıktısı ile `duo-pod.yaml`'ı yan yana gösterebilirsiniz.
- **Takılma noktaları:** `--` ile `--command --` farkı; YAML'da sekme; `port-forward`'ı arka plana atınca `kill %1`'i unutmak (port dolu kalır); `STATUS` ile `phase`'i aynı sanmak; `kubectl get pods`'un yanlış namespace'e bakması.
- **ENV-00 öğrencileri:** Adım 1'i atlarlar; `lab04` geçen yerlerde kendi proje adlarını kullanırlar. `port-forward` OpenShift'te de çalışır.
- **Kanıt için:** Sahibinin provasında Adım 3 (Events), Adım 6 (immutable hata metni) ve Adım 9 (`get pods` tablosu) çıktılarının temizlenmiş halini `evidence/LAB-04-02/` altına kaydedin; örnek çıktılar bunlarla değiştirilecek.
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-07 |
| Ortam | — (henüz çalıştırılmadı) |
| Ürün sürümleri | Kubernetes v1.37.0 (`kind` v0.33.0), `kubectl` v1.37.3, agnhost 2.68.0 (hedef) |
| Kanıt | — (`evidence/LAB-04-02/` henüz yok) |
| Açık engeller | Immutable alan hata mesajının Kubernetes 1.37'deki tam metni; `serve-hostname`'in log çıktısı; Sandbox'ta agnhost'un rastgele UID ile çalışması — doğrulanmalı |

## Kaynaklar

- Pod'lar: <https://kubernetes.io/docs/concepts/workloads/pods/> (2026-12-07)
- Pod yaşam döngüsü (aşamalar, `restartPolicy`, container durumları): <https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/> (2026-12-07)
- Namespace'ler: <https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/> (2026-12-07)
- `kubectl run`, `kubectl port-forward`, `kubectl exec`: <https://kubernetes.io/docs/reference/kubectl/generated/> (2026-12-07)
- agnhost `serve-hostname`: <https://github.com/kubernetes/kubernetes/blob/master/test/images/agnhost/README.md> (2026-12-07); image tabanı (Alpine, `curl`, `bash`, `bind-tools`): <https://github.com/kubernetes/kubernetes/blob/master/test/images/agnhost/Dockerfile> (2026-12-07)
