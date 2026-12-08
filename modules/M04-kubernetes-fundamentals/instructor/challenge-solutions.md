# M04 — Challenge Çözümleri ve Cevap Anahtarı

Bu dosya, M04'teki lab challenge'larının örnek çözümlerini, README bölüm 12'deki gerçek hayat senaryosunun örnek uygulamasını, LAB-04-09'un katman katman tam çözümünü ve değerlendirmede bakılacak noktaları içerir. Öğrencilerle paylaşılmaz; önce lablardaki ipuçlarını kullanmalarını isteyin.

"Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08)" diye işaretlenen bloklar kursun GCP lab VM'inde (`kind` v0.33.0, Kubernetes v1.37.0) yapılan provadan alınmıştır (kanıt: `evidence/LAB-04-NN.md`); "Örnek çıktı" diye kalanlar çalıştırılmamıştır. Lab durumu yine `DOCUMENTED`'dır. Pod adları, IP'ler ve süreler sizin cluster'ınızda farklı olacaktır.

LAB-04-09'un düzeltilmiş manifest'leri `instructor/solutions/lab-04-09/` altındadır (her düzeltme `# fix N:` yorumuyla işaretli); bu dosya onları kopyalamaz, yalnızca teşhis yolunu anlatır.

## İçindekiler

1. README bölüm 12 — Gerçek hayat senaryosu: örnek uygulama
2. LAB-04-01 — Çok node'lu ikinci cluster
3. LAB-04-02 — Aynı adlı Pod, komutla label, ortam değişkeni
4. LAB-04-03 — Yetim Pod, revizyona dönüş, iskelet karşılaştırma
5. LAB-04-04 — İkinci uygulama, namespace'ler arası DNS, selector'sız Service
6. LAB-04-05 — `items`, `defaultMode`, `--from-env-file`
7. LAB-04-06 — Startup probe, yanlış liveness tasarımı, `OOMKilled` döngüsü
8. LAB-04-07 — `ttlSecondsAfterFinished`, `activeDeadlineSeconds`, haftalık CronJob
9. LAB-04-08 — İki yollu Ingress, `ReadWriteMany`, `Retain`
10. LAB-04-09 — Bozuk manifest'ler: tam çözüm, teşhis kaydı, betik çıktıları

---

## 1. README bölüm 12 — Gerçek hayat senaryosu: örnek uygulama

README 12, "üç kopyalı, kendini onaran" uygulamaya geçişi yedi adımda anlatır. Sınıfta tartışma olarak işlenir; isteyen öğrenciye aşağıdaki örnek uygulamayı ve 7. adımın ("Kanıtlayın") komutlarını verin. Mini projenin referans çözümü `rubric.md`'dedir.

**Örnek manifest (`~/m04/senaryo/app.yaml`):**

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
        readinessProbe:
          httpGet:
            path: /
            port: 8080
          periodSeconds: 5
        livenessProbe:
          tcpSocket:
            port: 8080
          initialDelaySeconds: 5
          periodSeconds: 10
        resources:
          requests:
            cpu: 50m
            memory: 32Mi
          limits:
            cpu: 200m
            memory: 64Mi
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
```

**Neden böyle:** Readiness gerçek bir HTTP yanıtına bakar (trafik almaya hazır mı?); liveness yalnızca portun açık olmasına bakar ve dış bağımlılığa bağlı değildir (README 5.13). İstek ve limit her container'da vardır (README 5.14).

**Kanıt (iki terminal, `lab04` namespace'inde, LAB-04-04'teki `client` Pod'u çalışırken):**

Terminal 1:

```bash
while true; do kubectl exec client -- curl -s -m 2 -o /dev/null -w '%{http_code}\n' http://web; sleep 0.5; done
```

Terminal 2:

```bash
kubectl apply -f ~/m04/senaryo/app.yaml
kubectl rollout status deployment/web
kubectl delete pod "$(kubectl get pods -l app=web -o jsonpath='{.items[0].metadata.name}')"
kubectl get pods -l app=web
```

**Beklenen:** Terminal 1'de `200` satırları kesintisiz akar. Silme anında, Pod endpoint listesinden çıkarılmadan hemen önce o Pod'a giden tek bir istek başarısız olabilir (`000`); bu gerçekçi bir gözlemdir ve "sıfır kesinti için düzgün kapanma da gerekir" tartışmasına (M07) kapı açar. Öğrenci bunu fark ederse "İyi" düzeyinde geri bildirim verin.

**Temizlik:** `kubectl delete -f ~/m04/senaryo/app.yaml`.

---

## 2. LAB-04-01 — Çok node'lu ikinci cluster

**Yapılandırma dosyası** (`~/m04/kind-m04-multi.yaml`):

```bash
cat > ~/m04/kind-m04-multi.yaml <<'EOF'
# Second kind cluster for the LAB-04-01 challenge: 1 control plane + 2 workers, no port mappings
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
name: m04-multi
networking:
  kubeProxyMode: "nftables"
nodes:
- role: control-plane
  image: kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5
- role: worker
  image: kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5
- role: worker
  image: kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5
EOF
```

**Açıklama:** `nodes:` listesindeki her öğe bir node container'ıdır. `extraPortMappings` bilerek yok: 30080 portu zaten `m04` cluster'ında kullanılıyor; aynı ana makine portunu ikinci kez eşlemeye çalışmak `address already in use` hatası verir (en sık yanlış). `networking` bloğu kursun ana yapılandırmasıyla tutarlılık içindir; yazılmasa da olur.

**1–2. Oluşturma ve gözlem:**

```bash
export KIND_EXPERIMENTAL_PROVIDER=podman
kind create cluster --config ~/m04/kind-m04-multi.yaml
kubectl get nodes
podman ps --format '{{.Names}}'
podman ps --format '{{.Names}}' | wc -l
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; `kubectl wait --for=condition=Ready node --all` sonrasında; `podman ps` sırası değişebilir):**

```text
NAME                      STATUS   ROLES           AGE   VERSION
m04-multi-control-plane   Ready    control-plane   25s   v1.37.0
m04-multi-worker          Ready    <none>          15s   v1.37.0
m04-multi-worker2         Ready    <none>          15s   v1.37.0
m04-control-plane
m04-multi-worker
m04-multi-worker2
m04-multi-control-plane
4
```

Üç node'lu cluster provada 35 saniyede kuruldu (düğüm image'ı yerelde varken).

**Beklenen yanıt:** Üç node; worker'ların `ROLES` sütunu `<none>`'dur (worker rolü bir label olarak tanımlanmadığı için). Podman'da 4 container çalışır: yeni cluster'ın 3 node'u + `m04-control-plane`. Her Kubernetes node'u bir container'dır.

**3. Context geçişi:**

```bash
kubectl config get-contexts
kubectl config use-context kind-m04
kubectl get nodes
kubectl config use-context kind-m04-multi
kubectl get nodes
kubectl config use-context kind-m04
kubectl config current-context
```

**Beklenen:** `kind create cluster` yeni cluster'ı etkin yaptığı için (İpucu 2) öğrenci önce `kind-m04-multi`'dedir. Sonunda `kind-m04`.

**4. Silme:**

```bash
kind delete cluster --name m04-multi
kubectl config get-contexts
kubectl config current-context
```

**Beklenen:** `kind-m04-multi` listeden kalkar; etkin context `kind-m04` ise öyle kalır. Öğrenci silmeden önce `kind-m04-multi`'ye geri geçtiyse silme işlemi etkin context'i boşaltır: provada `kubectl config current-context` → `error: current-context is not set`. `kubectl config use-context kind-m04` ile düzeltin.

**Sık yanlışlar ve notlar:**

- Ana yapılandırmayı kopyalayıp `extraPortMappings`'i silmemek → port çakışması. Provada metin: `Command Output: Error: rootlessport listen tcp 127.0.0.1:30080: bind: address already in use`; `kind` yarım kalan node'u kendisi siler (`Deleted nodes: ["...-control-plane"]`).
- `name:` alanını değiştirmemek → `node(s) already exist for a cluster with the name "m04"`.
- Rootless Podman'da üç node, inotify sınırlarına daha kolay takılır (`Too many open files`); LAB-04-01 "Sık Karşılaşılan Hatalar" son satırlarından biri. Bellek yetmiyorsa cluster'ı hemen silin (İpucu 3).
- Değerlendirme: Öğrenci "worker'larda control plane Pod'ları var mı?" sorusuna `kubectl get pods -n kube-system -o wide` ile `NODE` sütununa bakarak yanıt verirse "İyi": API sunucusu, etcd, zamanlayıcı yalnızca control plane node'undadır; `kube-proxy` ve `kindnet` her node'dadır (DaemonSet; M09).

---

## 3. LAB-04-02 — Aynı adlı Pod, komutla label, ortam değişkeni

### Görev 1 — Farklı namespace'te aynı ad

```bash
cd ~/m04/lab-04-02
kubectl apply -f web-pod.yaml -n default
kubectl get pods -A -l app=web
kubectl delete pod web -n default
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; ikinci komut):**

```text
NAMESPACE   NAME   READY   STATUS    RESTARTS   AGE
default     web    1/1     Running   0          5s
lab04       web    1/1     Running   0          5m10s
```

**Açıklama:** Manifest'te `metadata.namespace` yazmadığı için `-n default` hangi namespace'te oluşacağını belirler. `-A` bütün namespace'leri listeler ve `NAMESPACE` sütununu ekler. Alternatif: `kubectl get pods -A --field-selector metadata.name=web`.

**Ek not:** Manifest'te `namespace: lab04` yazsaydı `-n default` ile uygulamak hata verirdi; provadaki metin: `error: the namespace from the provided object "lab04" does not match the namespace "default". You must pass '--namespace=lab04' to perform this operation.` Ad kapsamını kanıtlayan nokta: aynı ad iki namespace'te çakışmadan durur (README 5.7).

### Görev 2 — Komutla label ve dosyayla label

```bash
kubectl label pod web env=lab
kubectl get pod web --show-labels
kubectl label pod web env-
kubectl get pod web --show-labels
```

Sonra `web-pod.yaml`'da `labels:` altına `env: lab` ekleyip:

```bash
kubectl apply -f web-pod.yaml
kubectl get pod web --show-labels
```

**Beklenen yanıt (fark):** Komutla eklenen label yalnızca cluster'dadır; dosyada ve Git'te izi yoktur, cluster silinip `apply -f` ile kurulunca kaybolur. Dosyaya yazılan label bildirimsel istenen durumun parçasıdır; tekrarlanabilir ve incelenebilir.

**"İyi" düzeyi için ek gözlem:** Komutla eklenmiş bir label'ı sonraki `kubectl apply` **silmez** (provada `extra=1` → `apply` → `pod/web unchanged`, label duruyor): istemci tarafı `apply`, yalnızca daha önce kendisinin yönettiği (son uygulanan yapılandırmada bulunan) alanları kaldırır. Yani cluster ile dosya sessizce ayrışabilir. Öğrenci bunu `kubectl label pod web extra=1` → `kubectl apply -f web-pod.yaml` → `--show-labels` ile kendisi gösterirse çok iyi.

### Görev 3 — Ortam değişkeni

```bash
kubectl explain pod.spec.containers.env
```

**Beklenen bulgu:** `env`, container düzeyinde (`image` ile aynı hizada) bir listedir; her öğe `name` ve `value` (veya `valueFrom`) taşır.

`web-pod.yaml` içindeki container'a ekleme:

```yaml
    env:
    - name: GREETING
      value: "merhaba"
```

Çalışan Pod'a `apply` reddedilir (Pod `spec`'i değiştirilemez; LAB-04-02 Adım 6). Silip yeniden oluşturun:

```bash
kubectl apply -f web-pod.yaml
kubectl delete -f web-pod.yaml
kubectl apply -f web-pod.yaml
kubectl wait --for=condition=Ready pod/web --timeout=60s
kubectl exec web -- printenv GREETING
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; ilk ve son komut, ilk satır kısaltıldı):**

```text
The Pod "web" is invalid: spec: Forbidden: pod updates may not change fields other than `spec.containers[*].image`,`spec.initContainers[*].image`, ...
merhaba
```

`kubectl delete -f web-pod.yaml` yaklaşık 30 saniye sürer (agnhost `SIGTERM`'e tepki vermez).

**Kabul edilen diğer yol:** `kubectl replace --force -f web-pod.yaml` (silip yeniden oluşturur). **Sık yanlış:** `env`'i `spec` düzeyine yazmak → `strict decoding error: unknown field "spec.env"` (provada çalışan Pod'a `apply` edilince mesaj `The request is invalid: patch: Invalid value: "...": strict decoding error: unknown field "spec.env"` biçiminde, uzun bir JSON'la birlikte geldi).

---

## 4. LAB-04-03 — Yetim Pod, revizyona dönüş, iskelet karşılaştırma

> **Not — challenge 2'nin zamanlaması:** Lab Adım 7'de Deployment silinir. Challenge 1 Deployment'ı **dosyadan** yeniden oluşturursa yeni Deployment'ın geçmişinde yalnızca dosyadaki sürüm (2.68.0) bulunur; 2.67.0 revizyonu yoktur ve challenge 2 yapılamaz. Challenge 2'yi yapacak öğrencilere "Adım 6'nın sonunda, Adım 7'den önce yapın" deyin. Aşağıdaki çözüm bu sırayı varsayar.

### Görev 1 — Label'ı değişen Pod

Lab sonunda `web-deploy.yaml` dosyasında `replicas: 4` ve `agnhost:2.68.0` yazar.

```bash
cd ~/m04/lab-04-03
kubectl apply -f web-deploy.yaml
kubectl rollout status deployment/web
P=$(kubectl get pods -l app=web -o jsonpath='{.items[0].metadata.name}')
kubectl label pod "$P" app=debug --overwrite
kubectl get pods --show-labels
kubectl get pod "$P" -o jsonpath='{.metadata.ownerReferences}{"\n"}'
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
NAME                   READY   STATUS    RESTARTS   AGE   LABELS
web-6ff875d54c-48v6r   1/1     Running   0          4s    app=debug,pod-template-hash=6ff875d54c
web-6ff875d54c-cdbbt   1/1     Running   0          3s    app=web,pod-template-hash=6ff875d54c
web-6ff875d54c-gs2ch   1/1     Running   0          4s    app=web,pod-template-hash=6ff875d54c
web-6ff875d54c-l5x86   1/1     Running   0          4s    app=web,pod-template-hash=6ff875d54c
web-6ff875d54c-rkmsj   1/1     Running   0          4s    app=web,pod-template-hash=6ff875d54c

```

**Beklenen yanıt:** 5 Pod görünür: `app=web` label'lı 4 Pod (istenen sayı) + `app=debug` label'lı 1 Pod. ReplicaSet Pod'ları label'la sayar; sayı 3'e düşünce yenisini açtı. Son komut **boş** satır yazar: ReplicaSet selector'ına artık uymayan Pod'u bıraktı (`ownerReferences` kaldırıldı); Pod yetimdir.

**Önemli sonuç:** Yetim Pod Deployment silinince **silinmez**; elle silinmelidir: `kubectl delete pod "$P"`. Öğrenci label'ı `app=web` olarak geri koyarsa ReplicaSet Pod'u yeniden sahiplenir ve sayı 5'e çıktığı için bir Pod'u siler; bunu gösteren öğrenciye "İyi".

### Görev 2 — Yalnızca `rollout` komutlarıyla 1. revizyona dönüş

Lab Adım 6 sonundaki geçmiş: revizyon 1 (2.67.0), 3 (9.99.9), 4 (2.68.0).

```bash
kubectl rollout history deployment/web
kubectl rollout history deployment/web --revision=1
kubectl rollout undo deployment/web --to-revision=1
kubectl rollout status deployment/web
kubectl get deployment web -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
kubectl rollout history deployment/web
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; son iki komut):**

```text
registry.k8s.io/e2e-test-images/agnhost:2.67.0
deployment.apps/web
REVISION  CHANGE-CAUSE
3         hatali surum: 9.99.9
4         guncelleme: agnhost 2.68.0
5         ilk surum: agnhost 2.67.0
```

**Açıklama:** `--revision=1` o revizyonun şablonunu gösterir (dönmeden önce kontrol). `--to-revision=1` eski ReplicaSet'i büyütür; şablon yeni numara (5) alır ve 1 listeden kalkar; `change-cause` açıklaması da o ReplicaSet'ten geri kopyalanır (LAB-04-03 Adım 6 yorumu).

**Dosyadaki hale dönüş:**

```bash
kubectl diff -f web-deploy.yaml
kubectl apply -f web-deploy.yaml
kubectl rollout status deployment/web
kubectl get deployment web -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

**Beklenen:** `diff` image ve `change-cause` satırlarındaki farkı gösterir (provada ayrıca `generation: 9` → `10`; çıkış kodu 1); `apply` sonrası image `2.68.0`. `undo` komutu `last-applied-configuration` uyarısı yazar (LAB-04-03 Adım 6). Bu son adım "acil müdahaleden sonra doğruluk kaynağına dön" alışkanlığıdır.

### Görev 3 — İskeleti karşılaştırma

```bash
kubectl create deployment web --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --replicas=3 --port=8080 --dry-run=client -o yaml > web-skeleton.yaml
cat web-skeleton.yaml
diff -u web-skeleton.yaml web-deploy.yaml
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; `cat`, `kubectl` v1.37.3 `creationTimestamp: null` satırı yazmıyor):**

```text
apiVersion: apps/v1
kind: Deployment
metadata:
  labels:
    app: web
  name: web
spec:
  replicas: 3
  selector:
    matchLabels:
      app: web
  strategy: {}
  template:
    metadata:
      labels:
        app: web
    spec:
      containers:
      - image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
        name: agnhost
        ports:
        - containerPort: 8080
        resources: {}
status: {}
```

**Beklenen farklar:**

| Alan | İskelet | `web-deploy.yaml` | Önemi |
|---|---|---|---|
| Container adı | `agnhost` (image adından türetilir) | `web` | `kubectl set image deployment/web web=...` (Adım 6) iskeletle `unable to find container named "web"` hatası verir. |
| `args` | yok | `serve-hostname --http=true --port=8080` | agnhost'un varsayılan komutu `pause`; container çalışır ama 8080'de hiçbir şey dinlemez. |
| `change-cause` açıklaması | yok | var | `rollout history` boş kalır. |
| `replicas` | 3 | 4 (lab sonunda) | — |
| Boş alanlar | `strategy: {}`, `resources: {}`, `status: {}` | yok | Silinebilir (README 5.4). |

**Tuzak (yalnızca soran öğrenciye):** `kubectl create deployment ... -- serve-hostname --http=true --port=8080` yazmak `args`'ı değil `command`'ı doldurur; image'ın giriş noktası (`/agnhost`) ezilir ve container `serve-hostname` adlı bir program bulamadığı için başlayamaz. Provada Pod `RunContainerError` oldu; `describe` mesajı: `exec: "serve-hostname": executable file not found in $PATH` (`kubectl get deployment ... -o jsonpath='{...command}'` → `["serve-hostname","--http=true","--port=8080"]`). `kubectl run`'daki `--` davranışından farklıdır (LAB-04-02 Adım 2).

---

## 5. LAB-04-04 — İkinci uygulama, namespace'ler arası DNS, selector'sız Service

### Görev 1 — `api` uygulaması

```bash
cd ~/m04/lab-04-04
cat > api.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api
  labels:
    app: api
spec:
  replicas: 2
  selector:
    matchLabels:
      app: api
  template:
    metadata:
      labels:
        app: api
    spec:
      containers:
      - name: api
        image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
        args: ["serve-hostname", "--http=true", "--port=8080"]
        ports:
        - containerPort: 8080
---
apiVersion: v1
kind: Service
metadata:
  name: api
  labels:
    app: api
spec:
  selector:
    app: api
  ports:
  - name: http
    port: 80
    targetPort: 8080
EOF
kubectl apply -f api.yaml
kubectl rollout status deployment/api
sleep 5
for i in 1 2 3 4; do kubectl exec deploy/web -- curl -s http://api; echo; done
```

**Not:** Provada `sleep 5` olmadan, `rollout status` biter bitmez çalıştırılan dört isteğin dördü de `command terminated with exit code 7` ile başarısız oldu (kube-proxy Service kurallarını henüz yazmamıştı; LAB-04-04 Adım 3 Not). Tekrar denemede trafik 0,4–0,7 saniye sonra aktı. Öğrenci bu hatayı görüp birkaç saniye sonra tekrar denerse doğru davranmıştır.

**Örnek çıktı (döngü; Pod adları sizde farklıdır):**

```text
api-6b8d9c7f5-k2m4x
api-6b8d9c7f5-p9q7z
api-6b8d9c7f5-k2m4x
api-6b8d9c7f5-k2m4x
```

**Değerlendirme:** Label'lar `app: api` olmalı; `app: web` kopyalanırsa `web` Service'i `api` Pod'larına da trafik gönderir (İpucu 1'in uyardığı çakışma). `kubectl describe svc web | grep Endpoints` ile çakışma yokluğunu gösteren öğrenciye "İyi". **Temizlik:** `kubectl delete -f api.yaml`.

### Görev 2 — `default` namespace'inden erişim

```bash
kubectl run tmp -n default --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
kubectl wait -n default --for=condition=Ready pod/tmp --timeout=60s
kubectl exec -n default tmp -- cat /etc/resolv.conf
for n in web web.lab04 web.lab04.svc web.lab04.svc.cluster.local; do echo "== $n"; kubectl exec -n default tmp -- curl -s -m 3 "http://$n"; echo; done
kubectl delete pod tmp -n default
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; ana makineden gelen arama alanları maskelendi):**

```text
search default.svc.cluster.local svc.cluster.local cluster.local dns.podman ZONE.c.PROJE.internal c.PROJE.internal google.internal
nameserver 10.96.0.10
options ndots:5
== web
command terminated with exit code 6

== web.lab04
web-6ff875d54c-cfpb2
== web.lab04.svc
web-6ff875d54c-56wzz
== web.lab04.svc.cluster.local
web-6ff875d54c-clvb5
```

`search` satırının son dört alanı ana makineden (Podman ağı ve GCP) gelir; GCP'de proje kimliği içerir, paylaşırken maskeleyin.

**Beklenen yanıt:** Kısa ad `web` çalışmaz: `default`'taki Pod'un `search` satırı önce `web.default.svc.cluster.local`'ı dener; `default`'ta `web` Service'i yoktur (çıkış kodu 6 = `Could not resolve host`). `web.lab04` çalışır, çünkü ikinci arama alanı `svc.cluster.local` eklenince `web.lab04.svc.cluster.local` olur. `web.lab04.svc` üçüncü alanla tamamlanır; tam ad her yerden çalışır. Öğrenci `ndots:5`'i "noktası 5'ten az olan adlar önce arama listesiyle denenir" diye açıklarsa "İyi" (M02 arama alanları).

### Görev 3 — Selector'sız Service

```bash
kubectl explain service.spec.selector
cat > nosel-svc.yaml <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: nosel
spec:
  ports:
  - name: http
    port: 80
    targetPort: 8080
EOF
kubectl apply -f nosel-svc.yaml
kubectl describe service nosel | grep -E 'Selector|Endpoints'
kubectl get endpointslices -l kubernetes.io/service-name=nosel
```

**Beklenen yanıt:** `Selector: <none>`, `Endpoints` boş ve `nosel` için EndpointSlice yok (denetleyici selector'sız Service'e dokunmaz). `kubectl explain` açıklamasının özü: selector boşsa Service'in endpoint'lerini harici bir sürecin yönettiği varsayılır ve Kubernetes onları değiştirmez; `ExternalName` türünde yok sayılır. Provadaki tam metin: "Route service traffic to pods with label keys and values matching this selector. If empty or not present, the service is assumed to have an external process managing its endpoints, which Kubernetes will not modify. Only applies to types ClusterIP, NodePort, and LoadBalancer. Ignored if type is ExternalName." Provada `describe`: `Selector: <none>`, `Endpoints: <none>`; EndpointSlice sorgusu `No resources found in lab04 namespace.` Kullanım alanı: cluster dışındaki bir hedefe (ör. bir veritabanı IP'si) cluster içi bir adla gitmek; endpoint'ler elle yazılan bir EndpointSlice ile verilir. DNS adıyla dış hedef için `ExternalName` (README 5.10).

**İleri (isteğe bağlı) — elle EndpointSlice:** Bir `web` Pod'unun IP'sini hedef gösterin (IP'yi `kubectl get pods -l app=web -o wide`'dan alın):

```bash
WEB_IP=$(kubectl get pods -l app=web -o jsonpath='{.items[0].status.podIP}')
kubectl apply -f - <<EOF
apiVersion: discovery.k8s.io/v1
kind: EndpointSlice
metadata:
  name: nosel-1
  labels:
    kubernetes.io/service-name: nosel
    endpointslice.kubernetes.io/managed-by: lab04-manual
addressType: IPv4
ports:
- name: http
  port: 8080
  protocol: TCP
endpoints:
- addresses: ["${WEB_IP}"]
EOF
sleep 3
kubectl exec client -- curl -s -m 3 http://nosel; echo
kubectl delete endpointslice nosel-1
kubectl delete -f nosel-svc.yaml
```

**Açıklama:** `kubernetes.io/service-name` label'ı slice'ı Service'e bağlar; `ports[].name` Service portunun adıyla aynı olmalıdır; port numarası hedefin gerçek portudur (8080). Here document'ta `EOF` tırnaksız yazıldı, çünkü `${WEB_IP}` açılmalı. Provada çalıştı: `endpointslice.discovery.k8s.io/nosel-1 created`, ardından `curl http://nosel` bir `web-...` Pod adı döndürdü.

---

## 6. LAB-04-05 — `items`, `defaultMode`, `--from-env-file`

### Görev 1 — Tek anahtarı `greeting.txt` olarak bağlama

`web-deploy.yaml`'a eklenecekler (mevcut `volumeMounts` ve `volumes` listelerine yeni öğe olarak):

```yaml
        volumeMounts:
        - name: greeting
          mountPath: /etc/web-config
          readOnly: true
      volumes:
      - name: greeting
        configMap:
          name: web-config
          items:
          - key: GREETING
            path: greeting.txt
```

```bash
kubectl apply -f web-deploy.yaml
kubectl rollout status deployment/web
kubectl exec deploy/web -- ls /etc/web-config
kubectl exec deploy/web -- cat /etc/web-config/greeting.txt; echo
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
greeting.txt
Merhaba yeniden
```

**Açıklama:** `items` verildiğinde yalnızca listelenen anahtarlar dosyaya dönüşür (`LOG_LEVEL` görünmez); `path` dosya adını belirler. **Sık yanlış:** `items`'i `configMap` ile aynı hizaya yazmak (`unknown field`), `key` adını küçük harfle yazmak (`couldn't find key`).

### Görev 2 — Secret dosya izinleri ve sembolik bağlar

`volumes` içindeki Secret öğesine:

```yaml
      - name: db-creds
        secret:
          secretName: db-secret
          defaultMode: 0400
```

```bash
kubectl apply -f web-deploy.yaml
kubectl rollout status deployment/web
kubectl exec deploy/web -- ls -l /etc/db-secret
kubectl exec deploy/web -- ls -la /etc/db-secret
kubectl exec deploy/web -- ls -lL /etc/db-secret
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; üç komutun çıktısı, `total` satırları çıkarıldı):**

```text
lrwxrwxrwx. 1 root root 18 Dec  8 08:06 DB_PASSWORD -> ..data/DB_PASSWORD
lrwxrwxrwx. 1 root root 14 Dec  8 08:06 DB_USER -> ..data/DB_USER

drwxrwxrwt. 3 root root 120 Dec  8 08:06 .
drwxr-xr-x. 1 root root  89 Dec  8 08:06 ..
drwxr-xr-x. 2 root root  80 Dec  8 08:06 ..2026_12_08_08_06_51.1541824404
lrwxrwxrwx. 1 root root  32 Dec  8 08:06 ..data -> ..2026_12_08_08_06_51.1541824404
lrwxrwxrwx. 1 root root  18 Dec  8 08:06 DB_PASSWORD -> ..data/DB_PASSWORD
lrwxrwxrwx. 1 root root  14 Dec  8 08:06 DB_USER -> ..data/DB_USER

-r--------. 1 root root 16 Dec  8 08:06 DB_PASSWORD
-r--------. 1 root root  3 Dec  8 08:06 DB_USER
```

**Beklenen yanıt:** Görünen dosyalar `..data/` altındaki gerçek dosyalara sembolik bağdır; `..data` da zaman damgalı bir dizine bağdır. Kubelet yeni sürümü yeni bir dizine yazar, sonra `..data` bağını tek hamlede (atomik olarak) yeni dizine çevirir; uygulama hiçbir zaman yarısı eski, yarısı yeni bir dosya kümesi görmez. İzin, bağda değil hedef dosyada görünür (`ls -lL`). YAML `0400`'ı sekizlik sayı olarak okur; JSON yazılsaydı ondalık `256` gerekirdi.

**Tartışma fırsatı (provada doğrulandı):** httpd UID 1001 ile çalışır; dosyalar `root` sahipliğinde ve `0400` olunca uygulama kendi Secret'ını okuyamaz:

```text
cat: /etc/db-secret/DB_USER: Permission denied
command terminated with exit code 1
```

Pod şablonuna (`spec.template.spec`) `securityContext.fsGroup: 1001` eklenince kubelet dosyaların grubunu 1001 yapar ve gruba okuma izni ekler; provada hem `defaultMode: 0400` hem `0440` ile sonuç aynıydı:

```text
-r--r-----. 1 root 1001 16 Dec  8 08:06 DB_PASSWORD
-r--r-----. 1 root 1001  3 Dec  8 08:06 DB_USER
app rc=0
uid=1001(default) gid=0(root) groups=0(root),1001
```

Yani `fsGroup` verildiğinde `0400` istense bile dosya grup tarafından okunabilir olur. Dosya izinleri container'ın kullanıcısıyla birlikte düşünülmelidir. OpenShift'te kısıtlı güvenlik bağlamı (SCC) Pod'a kendiliğinden bir `fsGroup` atar (M10). Bu gözlemi yapan öğrenciye "İyi".

### Görev 3 — `--from-env-file`

```bash
cat > app.env <<'EOF'
APP_COLOR=blue
APP_MODE=test
APP_OWNER=lab04
EOF
kubectl create configmap app-env --from-env-file=app.env
kubectl get configmap app-env -o yaml
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: envtest
spec:
  containers:
  - name: envtest
    image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
    envFrom:
    - configMapRef:
        name: app-env
EOF
kubectl wait --for=condition=Ready pod/envtest --timeout=60s
kubectl exec envtest -- printenv APP_COLOR APP_MODE APP_OWNER
kubectl delete pod envtest
kubectl delete configmap app-env
```

**Beklenen:** ConfigMap'te üç ayrı anahtar (`--from-file` olsaydı tek bir `app.env` anahtarı olurdu — sık karışıklık); `printenv` `blue`, `test`, `lab04` (provada böyle). agnhost'un varsayılan komutu `pause` olduğu için Pod ayakta kalır.

---

## 7. LAB-04-06 — Startup probe, yanlış liveness tasarımı, `OOMKilled` döngüsü

### Görev 1 — Startup probe

Yavaş açılışı taklit etmenin en anlaşılır yolu: startup probe, `emptyDir`'deki bir "açılış bitti" dosyasını arasın; dosyayı ~20 saniye sonra siz oluşturun.

`ready-web-startup.yaml` (`ready-web.yaml`'ın kopyası; container'a eklenenler):

```yaml
        startupProbe:
          httpGet:
            path: /started.html
            port: 8080
          periodSeconds: 3
          failureThreshold: 10
        livenessProbe:
          tcpSocket:
            port: 8080
          periodSeconds: 5
```

```bash
cd ~/m04/lab-04-06
kubectl delete -f ready-web.yaml
kubectl apply -f ready-web-startup.yaml
sleep 10
P=$(kubectl get pods -l app=ready-web -o jsonpath='{.items[0].metadata.name}')
kubectl describe pod "$P" | grep -E 'Startup probe|Liveness probe|Readiness probe' | tail -n 5
sleep 10
kubectl exec "$P" -- sh -c 'echo ok > /var/www/html/started.html'
sleep 8
kubectl describe pod "$P" | tail -n 8
kubectl get pod "$P"
```

**Açıklama:** Deployment önce silinir; böylece yuvarlanan güncelleme, hazır olmayan eski Pod'larla karışmaz. `failureThreshold × periodSeconds` = 30 saniye: açılışa tanınan süre. Startup probe başarılı olana kadar liveness ve readiness **çalışmaz**.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; ilk `describe` süzgeci ve son `describe`'ın son iki satırı):**

```text
  Warning  Unhealthy  1s (x3 over 7s)  kubelet            spec.containers{web}: Startup probe failed: HTTP probe failed with statuscode: 404
...
  Warning  Unhealthy  10s (x6 over 25s)  kubelet            spec.containers{web}: Startup probe failed: HTTP probe failed with statuscode: 404
  Warning  Unhealthy  2s (x2 over 7s)    kubelet            spec.containers{web}: Readiness probe failed: HTTP probe failed with statuscode: 404
```

**Beklenen yanıt:** İlk 20 saniyede Events'te yalnızca `Startup probe failed` vardır; `Liveness probe failed` hiç görünmez. Dosya oluşturulunca startup başarılı olur, liveness (`tcpSocket`) sessizce başarılı çalışır, readiness ise `/ready.html` olmadığı için başarısız olmaya başlar (labdaki davranış). Öğrenci 30 saniyeyi geçirirse container `Container web failed startup probe, will be restarted` ile yeniden başlatılır (provada, dosyası oluşturulmayan ikinci Pod'da 49. saniyede `RESTARTS 1` ve bu olay görüldü); bu da doğru bir gözlemdir: `emptyDir` container yeniden başlamasında silinmez, bu yüzden dosyayı oluşturduğu an başarılı olur.

**Kabul edilen diğer yol:** `exec` türünde, container'ın çalışma süresine bakan bir startup probe (ör. `/proc/1` dizininin oluşturulma zamanı ile şimdiki zamanı karşılaştıran bir `sh -c` komutu). Çalışır ama okunması zordur ve image'da `stat` bulunmasına bağlıdır (doğrulanmalı).

### Görev 2 — Liveness ve readiness aynı yolda

Container'a:

```yaml
        livenessProbe:
          httpGet:
            path: /ready.html
            port: 8080
```

**Beklenen yanıt:**

- Yeni Pod'da `/ready.html` yoktur; liveness baştan başarısızdır ve yaklaşık 30 saniyede bir (varsayılan `periodSeconds: 10` × `failureThreshold: 3`) container yeniden başlatılır. Uygulama **hiç ayağa kalkamaz**. Provada (yalnızca Deployment kısmı uygulandı) 75. saniyede iki Pod da `0/1 Running 2 (14s ago)`; Events: `Liveness probe failed: HTTP probe failed with statuscode: 404` ve `Container web failed liveness probe, will be restarted`.
- Dosyayı ilk 30 saniye içinde oluşturursanız Pod hazır olur. Sonra `rm /var/www/html/ready.html`: readiness hemen başarısız olur (trafikten çıkar), ~30 saniye sonra liveness da başarısız olur ve container yeniden başlatılır. `emptyDir` container yeniden başlamasında silinmediği için dosya yine yoktur → döngü → `CrashLoopBackOff`.

**Neden kötü tasarım:** Readiness "şu an trafik veremiyorum" der ve geçici olabilir (aşırı yük, ısınma, bir bağımlılığın yavaşlaması). Aynı koşul liveness'a bağlanınca geçici bir durum yeniden başlatmaya, yeniden başlatma da daha uzun bir kesintiye dönüşür; bütün kopyalar aynı anda etkilenir. Kural: liveness yalnızca "yeniden başlatmadan düzelemeyecek kadar bozuk muyum?" sorusunu sorar (README 5.13).

### Görev 3 — `memhog` Deployment olarak

```bash
cat > memhog-deploy.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: memhog
  labels:
    app: memhog
spec:
  replicas: 1
  selector:
    matchLabels:
      app: memhog
  template:
    metadata:
      labels:
        app: memhog
    spec:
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
EOF
kubectl apply -f memhog-deploy.yaml
kubectl get pods -l app=memhog -w
```

Yaklaşık iki dakika izleyip `Ctrl+C`, sonra:

```bash
kubectl describe pod -l app=memhog | grep -A 12 '^    State:'
kubectl delete -f memhog-deploy.yaml
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; `-w` çıktısı ve `describe` süzgeci kısaltıldı):**

```text
NAME                      READY   STATUS              RESTARTS      AGE
memhog-56855d4dcc-jl8hb   1/1     Running             0             1s
memhog-56855d4dcc-jl8hb   0/1     OOMKilled           0             2s
memhog-56855d4dcc-jl8hb   1/1     Running             1 (6s ago)    8s
memhog-56855d4dcc-jl8hb   0/1     OOMKilled           1 (8s ago)    10s
memhog-56855d4dcc-jl8hb   0/1     CrashLoopBackOff    1 (14s ago)   23s
memhog-56855d4dcc-jl8hb   1/1     Running             2 (14s ago)   23s
memhog-56855d4dcc-jl8hb   0/1     OOMKilled           2 (16s ago)   25s
memhog-56855d4dcc-jl8hb   0/1     CrashLoopBackOff    2 (26s ago)   50s
...
    State:          Terminated
      Reason:       OOMKilled
      Exit Code:    137
    Last State:     Terminated
      Reason:       OOMKilled
      Exit Code:    137
    Restart Count:  3
```

**Beklenen yanıt:** `restartPolicy` artık `Always` (Deployment yalnızca bunu kabul eder); container her bellek aşımında (provada 1–2 saniyede) öldürülür ve yeniden başlatılır, yeniden başlatmalar arasındaki bekleme uzar (`CrashLoopBackOff`). `State` şu anki durumu, `Last State` bir önceki çalışmanın nasıl bittiğini gösterir: `OOMKilled`, kod 137. Kubernetes 1.37'de `State` bekleme süresinin bir kısmında `Waiting / CrashLoopBackOff` yerine son çalışmanın sonucunu (`Terminated / OOMKilled`) gösterir (provada böyle; LAB-04-02 Adım 9'daki `crash` Pod'uyla aynı davranış); iki durumda da kök neden `Last State`'te okunur. `describe -l` çıktısında Events yoktur (`--show-events=true` gerekir), bu süzgeç Events'e dayanmadığı için etkilenmez. Teşhis için `Last State` okunmalı; yalnızca `CrashLoopBackOff`'a bakan öğrenci kök nedeni kaçırır.

---

## 8. LAB-04-07 — `ttlSecondsAfterFinished`, `activeDeadlineSeconds`, haftalık CronJob

### Görev 1 — Otomatik silinen Job

`report-job.yaml` içinde `spec:` altına (`completions` ile aynı hizaya):

```yaml
  ttlSecondsAfterFinished: 30
```

```bash
cd ~/m04/lab-04-07
kubectl delete -f report-job.yaml --ignore-not-found
kubectl apply -f report-job.yaml
kubectl get jobs -w
```

**Beklenen:** `report` `Complete` olur, yaklaşık 30 saniye sonra listeden kalkar; Pod'ları da birlikte silinir. Silme TTL denetleyicisi tarafından yapılır ve birkaç saniye gecikebilir. Job'u önce silmek gerekir: tamamlanmış bir Job'a `apply` onu yeniden çalıştırmaz.

Provada `kubectl get jobs -w` yerine her 5 saniyede bir `kubectl get job report --no-headers` çalıştırıldı (tekrarlayan satırlar `uniq -c` ile sayıldı). **Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
      1 report   Complete   3/3   18s   18s
      1 report   Complete   3/3   18s   23s
      ...
      1 report   Complete   3/3   18s   43s
      6 Error from server (NotFound): jobs.batch "report" not found
```

Job 18 saniyede tamamlandı ve yaklaşık 30 saniye sonra (AGE 43–48 s arası) silindi; ardından `kubectl get pods -l batch.kubernetes.io/job-name=report` `No resources found` verdi.

> **Not:** Bu challenge'tan sonra LAB-04-07 Temizlik'teki `kubectl delete -f ... -f report-job.yaml` satırı `--ignore-not-found` olmadan `Error from server (NotFound): error when deleting "report-job.yaml": jobs.batch "report" not found` verir (provada görüldü). Bu yüzden lab'ın temizlik komutuna `--ignore-not-found` eklendi.

### Görev 2 — Süre sınırı

```bash
cat > deadline-job.yaml <<'EOF'
apiVersion: batch/v1
kind: Job
metadata:
  name: deadline
spec:
  activeDeadlineSeconds: 10
  backoffLimit: 2
  template:
    spec:
      restartPolicy: Never
      containers:
      - name: deadline
        image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
        command: ["sh", "-c", "echo basladi; sleep 30; echo bitti"]
EOF
kubectl apply -f deadline-job.yaml
kubectl wait --for=condition=Failed job/deadline --timeout=60s
kubectl get job deadline -o jsonpath='{.status.conditions[?(@.type=="Failed")].reason}{"\n"}'
kubectl delete -f deadline-job.yaml
```

**Beklenen yanıt:** `DeadlineExceeded` (provada doğrulandı: `kubectl wait` `condition met`, ardından `DeadlineExceeded`). `activeDeadlineSeconds` bütün Job için geçerlidir ve `backoffLimit`'ten önce gelir: süre dolunca çalışan Pod sonlandırılır ve yeni deneme yapılmaz.

> **Not:** Provada süre dolduktan hemen sonra `kubectl get pods -l batch.kubernetes.io/job-name=deadline` ve `kubectl logs -l ...` ikisi de `No resources found in lab04 namespace.` verdi: süre aşımında Job denetleyicisi çalışan Pod'u sonlandırıp **siler**. Bu yüzden logda `basladi` satırını sonradan okuyamazsınız. Görmek isterseniz Job çalışırken (ilk 10 saniyede) `kubectl logs -f job/deadline` açın.

### Görev 3 — Her pazartesi 09:00 (İstanbul)

```bash
cat > weekly-cronjob.yaml <<'EOF'
apiVersion: batch/v1
kind: CronJob
metadata:
  name: weekly-report
spec:
  schedule: "0 9 * * 1"
  timeZone: "Europe/Istanbul"
  jobTemplate:
    spec:
      template:
        spec:
          restartPolicy: OnFailure
          containers:
          - name: report
            image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
            command: ["sh", "-c", "date; echo haftalik rapor"]
EOF
kubectl apply -f weekly-cronjob.yaml --dry-run=server
```

**Beklenen:** `cronjob.batch/weekly-report created (server dry run)` (provada bu satır görüldü). Alanlar: dakika `0`, saat `9`, ayın günü `*`, ay `*`, haftanın günü `1` (pazartesi). **Sık yanlışlar:** `9 0 * * 1` (her pazartesi 00:09); `timeZone` yerine container'a `TZ` ortam değişkeni vermek (bu yalnızca container içindeki `date`'i etkiler, zamanlamayı değil).

---

## 9. LAB-04-08 — İki yollu Ingress, `ReadWriteMany`, `Retain`

### Görev 1 — Tek Ingress, iki yol

```bash
cd ~/m04/lab-04-08
cat > hostname.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: hostname
  labels:
    app: hostname
spec:
  replicas: 1
  selector:
    matchLabels:
      app: hostname
  template:
    metadata:
      labels:
        app: hostname
    spec:
      containers:
      - name: hostname
        image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
        args: ["serve-hostname", "--http=true", "--port=8080"]
        ports:
        - containerPort: 8080
---
apiVersion: v1
kind: Service
metadata:
  name: hostname
  labels:
    app: hostname
spec:
  selector:
    app: hostname
  ports:
  - name: http
    port: 80
    targetPort: 8080
EOF
cat > two-paths-ingress.yaml <<'EOF'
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
      - path: /hostname
        pathType: Prefix
        backend:
          service:
            name: hostname
            port:
              number: 80
EOF
kubectl apply -f hostname.yaml -f two-paths-ingress.yaml
kubectl describe ingress web
```

**Açıklama:** Yeni Ingress, labdaki `web-ingress.yaml` ile aynı adı (`web`) taşıdığı için onun yerini alır (`ingress.networking.k8s.io/web configured`); tek bir Ingress'te iki yol istendiği için bu bilinçli bir seçimdir. Challenge'dan sonra `kubectl apply -f web-ingress.yaml` ile labdaki tek yollu hale dönülür.

**Test (yalnızca bir Ingress denetleyicisi varsa: Demo C ortamı veya OpenShift):**

```bash
curl -s -H 'Host: web.m04.test' "http://localhost:${INGRESS_PORT}/"; echo
curl -s -H 'Host: web.m04.test' "http://localhost:${INGRESS_PORT}/hostname"; echo
```

**Beklenen yanıt:** `/` → `Kalici veri` sayfası; `/hostname` → `hostname-...` Pod adı. Kuralların **sırası sonucu değiştirmez**: Ingress'te birden çok yol eşleşirse en uzun eşleşen yol kazanır (eşit uzunlukta `Exact`, `Prefix`'ten önceliklidir). `Prefix` yol parçası bazında eşleşir: `/hostname` öneki `/hostname/x`'i kapsar ama `/hostnamex`'i kapsamaz. `pathType: Exact` seçilseydi `/hostname/x` istekleri `/` kuralına düşer ve httpd'den `404` gelirdi. agnhost `serve-hostname` her yola aynı yanıtı verdiği için yolun yeniden yazılmasına gerek yoktur. cloud-provider-kind'ın iki yolu HTTPRoute'a doğru çevirdiği ve OpenShift'te her yol için ayrı bir Route üretildiği doğrulanmalı.

**Temizlik:** `kubectl delete -f hostname.yaml` ve `kubectl apply -f web-ingress.yaml` (Ingress tek yola döner). Lab temizliği Ingress'i zaten siler.

### Görev 2 — `ReadWriteMany` talebi

```bash
cat > rwx-pvc.yaml <<'EOF'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: shared
spec:
  accessModes:
  - ReadWriteMany
  resources:
    requests:
      storage: 50Mi
EOF
kubectl apply -f rwx-pvc.yaml
kubectl describe pvc shared | tail -n 3
kubectl run rwx-user --image=registry.access.redhat.com/ubi10/ubi-minimal:10.3 --overrides='{"spec":{"containers":[{"name":"rwx-user","image":"registry.access.redhat.com/ubi10/ubi-minimal:10.3","command":["sleep","infinity"],"volumeMounts":[{"name":"d","mountPath":"/data"}]}],"volumes":[{"name":"d","persistentVolumeClaim":{"claimName":"shared"}}]}}'
sleep 15
kubectl get pvc shared
kubectl describe pvc shared | tail -n 4
kubectl get pod rwx-user
kubectl delete pod rwx-user
kubectl delete -f rwx-pvc.yaml
```

**Beklenen yanıt:** Önce `waiting for first consumer` (normal). Pod oluşturulunca `local-path` sağlayıcısı PV oluşturmayı dener ve başarısız olur; PVC `Pending` kalır, Events'te sağlayıcının yalnızca `ReadWriteOnce` (ve `ReadWriteOncePod`) desteklediğini söyleyen bir `ProvisioningFailed` uyarısı görünür (tam metin doğrulanmalı); Pod `Pending` kalır. Neden: `local-path` veriyi tek bir node'daki bir dizinde tutar; birden çok node'dan aynı anda yazma (RWX) paylaşımlı bir dosya sistemi (NFS, CephFS/ODF) gerektirir (README 5.16; M15).

### Görev 3 — `Retain` politikası

> **Uyarı (yıkıcı işlem):** Bu görev PVC'yi siler ve sonunda PV'yi ve node içindeki veriyi elle silmenizi ister. Yalnızca kendi `kind` cluster'ınızda yapın; önce `kubectl config current-context`.

```bash
kubectl config current-context
PV=$(kubectl get pvc web-data -o jsonpath='{.spec.volumeName}')
echo "$PV"
kubectl patch pv "$PV" -p '{"spec":{"persistentVolumeReclaimPolicy":"Retain"}}'
kubectl get pv "$PV"
kubectl delete -f web.yaml --ignore-not-found
kubectl delete pod writer client --ignore-not-found
kubectl delete -f web-data-pvc.yaml
kubectl get pv "$PV"
podman exec m04-control-plane ls /var/local-path-provisioner/
```

**Örnek çıktı (son iki komut):**

```text
NAME                                       CAPACITY   ACCESS MODES   RECLAIM POLICY   STATUS     CLAIM            STORAGECLASS   AGE
pvc-5e1d2c3b-8f7a-4c6d-9b0e-1a2b3c4d5e6f   100Mi      RWO            Retain           Released   lab04/web-data   standard       25m
pvc-5e1d2c3b-8f7a-4c6d-9b0e-1a2b3c4d5e6f_lab04_web-data
```

**Beklenen yanıt:** PV silinmez, durumu `Released` olur; `CLAIM` sütunu hâlâ eski PVC'yi gösterir. Veri node container'ının içinde durur. `Released` bir PV yeni bir PVC'ye kendiliğinden bağlanmaz, çünkü `spec.claimRef` eski PVC'yi gösterir; yönetici veriyi inceleyip PV'yi elle temizlemeli veya yeniden kullanıma hazırlamalıdır. Üretimde önemli veriler için `Retain` bu yüzden seçilir. Dizin adının `PV_namespace_PVC` biçimi doğrulanmalı.

**Temizlik (zorunlu):**

```bash
kubectl delete pv "$PV"
podman exec m04-control-plane ls /var/local-path-provisioner/
podman exec m04-control-plane sh -c "rm -rf /var/local-path-provisioner/${PV}_*"
podman exec m04-control-plane ls /var/local-path-provisioner/
```

**Açıklama:** PV nesnesini silmek, `Retain` politikasında veriyi silmez; `podman exec` ile node container'ının içindeki dizini kaldırıyoruz. `${PV}_*` kalıbı yalnızca bu PV'ye ait dizini seçer; çalıştırmadan önce ikinci komutun çıktısında adı gözle kontrol edin. Ardından `web-data-pvc.yaml`'ı yeniden uygulayıp lab akışına dönülebilir.

---

## 10. LAB-04-09 — Bozuk manifest'ler: tam çözüm

### 10.1 Özet tablo

| # | Katman | Dosya | Belirti | Kök neden | Düzeltme |
|---|---|---|---|---|---|
| 1 | A — API sunucusu reddeder | `02-deployment.yaml` | `apply` çıktısında Deployment için `strict decoding error: unknown field "spec.template.spec.ports"`; Deployment oluşmaz | `ports:` container'ın değil Pod spec'inin altına (yanlış girinti) yazılmış | `ports:` bloğunu container düzeyine (`envFrom`, `readinessProbe` hizasına) taşı |
| 2 | B — Pod başlamaz | `02-deployment.yaml` | Pod'lar `ErrImagePull` / `ImagePullBackOff` | `agnhost:2.68` tag'i registry'de yok | `agnhost:2.68.0` |
| 3 | B — Pod başlamaz | `02-deployment.yaml` | Pod'lar `CreateContainerConfigError`; Events: `configmap "shop-config" not found` | Deployment var olmayan `shop-config`'e başvuruyor; gerçek ad `shop-settings` | `configMapRef.name: shop-settings` (Kural 2: ConfigMap'in adı değişmez) |
| 4 | C — trafik ulaşmaz | `03-service.yaml` | Pod'lar `Ready`, `curl` başarısız; EndpointSlice boş, `Endpoints: <none>` | Service selector'ı `app: shop-web`; hiçbir Pod bu label'ı taşımıyor | `selector: app: shop` |
| 5 | C — trafik ulaşmaz | `03-service.yaml` | EndpointSlice'ta iki Pod IP'si ama port `80`; `curl` → bağlantı reddedildi | `targetPort: 80`; container 8080'de dinliyor | `targetPort: 8080` (`port: 80` kalır) |

Düzeltilmiş dosyalar: `instructor/solutions/lab-04-09/` (`# fix 1` … `# fix 5`). Fark: modül klasöründen `diff -u labs/files/lab-04-09/02-deployment.yaml instructor/solutions/lab-04-09/02-deployment.yaml` ve aynısı `03-service.yaml` için.

**Gizleme zinciri (ortak değerlendirmede tahtaya yazın):** Hata 1 Deployment'ın oluşmasını engeller → hata 2 ve 3 görünmez. Hata 2 (image) kubelet'in yapılandırma aşamasına geçmesini engeller → hata 3 görünmez (kubelet önce image'ı çeker, sonra ortam değişkenlerini hazırlar). Hata 4 (selector) endpoint oluşmasını engeller → hata 5'in portu hiç görünmez. Katman ve sıra beklentisi 2026-12-08 provasında Kubernetes 1.37.0'da doğrulandı (`evidence/LAB-04-09.md`).

Aşağıdaki adımlar `~/m04/lab-04-09` dizininde, `lab04` namespace'i varsayılanken ve `client` Pod'u çalışırken yapılır. Her adımın sonundaki betik çıktısı için bölüm 10.10.

### 10.2 Başlangıç ve hata 1 (katman A)

```bash
cd ~/m04/lab-04-09
kubectl apply -f ~/m04/lab-04-09/
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; kullanıcı adı maskelendi):**

```text
configmap/shop-settings created
service/shop created
Error from server (BadRequest): error when creating "/home/kullaniciadi/m04/lab-04-09/02-deployment.yaml": Deployment in version "v1" cannot be handled as a Deployment: strict decoding error: unknown field "spec.template.spec.ports"
```

`kubectl apply` çıkış kodu `1`'dir. Aynı metin `--dry-run=server` ile de gelir.

**Teşhis yolu:**

- Üç dosya, üç satır; Deployment için `created` yok. `kubectl get deploy` → `No resources found`.
- Hata mesajındaki alan yolu `spec.template.spec.ports`: Pod spec'inde `ports` diye bir alan yok.

```bash
kubectl explain deployment.spec.template.spec.ports
kubectl explain deployment.spec.template.spec.containers.ports | head -n 5
grep -n -E '^ *(containers|- name|envFrom|readinessProbe|ports):' 02-deployment.yaml
```

**Gerçek çıktı (`explain` ilk satırları ve `grep`; `error:` satırı stderr'e yazılır, terminalde başlığın önünde veya arkasında görünebilir):**

```text
error: field "ports" does not exist
GROUP:      apps
KIND:       Deployment
VERSION:    v1

FIELD: ports <[]ContainerPort>
17:      containers:
18:      - name: shop
21:        envFrom:
24:        readinessProbe:
28:      ports:
```

`ports:` 6 boşlukla `containers:` hizasında, yani Pod spec'inin doğrudan altında; `envFrom` ve `readinessProbe` gibi 8 boşlukla container'ın altında olmalı.

**Düzeltme:** `ports:` ve altındaki `- containerPort: 8080` satırlarını iki boşluk içeri alın (çözüm dosyasında `# fix 1`). Uygulamadan önce:

```bash
kubectl apply -f . --dry-run=server
kubectl apply -f .
```

**Beklenen:** `--dry-run=server` üç satır, hepsi `(server dry run)`; ardından `deployment.apps/shop created`, diğer ikisi `unchanged`.

**Örnek teşhis kaydı satırı:** "Deployment oluşmadı | `kubectl apply` çıktısı: `strict decoding error: unknown field "spec.template.spec.ports"` | `ports` alanı container yerine Pod spec'ine yazılmış (girinti) | `02-deployment.yaml`: `ports` bloğu 2 boşluk içeri, container altına."

### 10.3 Hata 2 (katman B) — image tag'i

```bash
kubectl get pods -l app=shop
kubectl describe pod "$(kubectl get pods -l app=shop -o jsonpath='{.items[0].metadata.name}')" | tail -n 6
kubectl get pod client -o jsonpath='{.spec.containers[0].image}{"\n"}'
```

**Gerçek çıktı (2026-12-08, `apply`'dan 30 sn sonra):**

```text
NAME                   READY   STATUS         RESTARTS   AGE
shop-6c4cfdcfb-8zdn2   0/1     ErrImagePull   0          30s
shop-6c4cfdcfb-tc5rk   0/1     ErrImagePull   0          30s
  Normal   Pulling    18s (x2 over 30s)  kubelet            spec.containers{shop}: Pulling image "registry.k8s.io/e2e-test-images/agnhost:2.68"
  Warning  Failed     18s (x2 over 30s)  kubelet            spec.containers{shop}: Failed to pull image "registry.k8s.io/e2e-test-images/agnhost:2.68": rpc error: code = NotFound desc = failed to pull and unpack image "registry.k8s.io/e2e-test-images/agnhost:2.68": failed to resolve reference "registry.k8s.io/e2e-test-images/agnhost:2.68": registry.k8s.io/e2e-test-images/agnhost:2.68: not found
  Warning  Failed     18s (x2 over 30s)  kubelet            spec.containers{shop}: Error: ErrImagePull
  Normal   BackOff    3s (x2 over 30s)   kubelet            spec.containers{shop}: Back-off pulling image "registry.k8s.io/e2e-test-images/agnhost:2.68"
  Warning  Failed     3s (x2 over 30s)   kubelet            spec.containers{shop}: Error: ImagePullBackOff
registry.k8s.io/e2e-test-images/agnhost:2.68.0
```

(Komut `tail -n 6` ile çalıştırıldı; Kubernetes 1.37'de olay mesajları `spec.containers{shop}:` önekiyle başlar.)

**Teşhis yolu:** Events `not found` diyor (yetki veya ağ değil, ad/tag). Çalışan `client` Pod'u aynı image'ı `2.68.0` ile çekmiş (İpucu 2). README bölüm 11'deki üçüncü adım da kullanılabilir: ana makinede `podman pull registry.k8s.io/e2e-test-images/agnhost:2.68` provada `reading manifest 2.68 in registry.k8s.io/e2e-test-images/agnhost: manifest unknown` verdi; sorun cluster'da değildir.

**Eğitmen için ek kanıt (öğrenciden beklenmez):**

```bash
curl -sL https://registry.k8s.io/v2/e2e-test-images/agnhost/tags/list | tr ',' '\n' | grep -E '"2\.6[78]'
```

Beklenen: `"2.67.0"` ve `"2.68.0"`; `"2.68"` yok (2026-12-07'de kontrol edildi, 2026-12-08 provasında aynı; `versions.yaml` → `m04_lab_images`). Çıktıda ayrıca `"tag":["2.68.0"]` biçiminde satırlar görünür; bunlar manifest listesindendir.

**Düzeltme:** `image: registry.k8s.io/e2e-test-images/agnhost:2.68.0` (`# fix 2`), `kubectl apply -f .`. Kural 3: depo adı değişmez, yalnızca tag.

**Örnek teşhis kaydı satırı:** "Pod'lar `ImagePullBackOff` | `kubectl describe pod`, Events: `Failed to pull image ...agnhost:2.68 ... not found` | Image'ın `2.68` tag'i registry'de yok | `02-deployment.yaml`: tag `2.68` → `2.68.0`."

### 10.4 Hata 3 (katman B) — eksik ConfigMap başvurusu

```bash
kubectl get pods -l app=shop
P=$(kubectl get pods -l app=shop -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.status.containerStatuses[0].state.waiting.reason}{"\n"}{end}' | awk '$2=="CreateContainerConfigError"{print $1; exit}')
kubectl describe pod "$P" | tail -n 3
kubectl get configmaps
grep -n -A1 'configMapRef' 02-deployment.yaml
```

**Gerçek çıktı (2026-12-08):**

```text
NAME                    READY   STATUS                       RESTARTS   AGE
shop-6c4cfdcfb-8zdn2    0/1     ImagePullBackOff             0          2m10s
shop-6c4cfdcfb-tc5rk    0/1     ImagePullBackOff             0          2m10s
shop-864656575d-lrsr9   0/1     CreateContainerConfigError   0          88s
  Normal   Scheduled  89s               default-scheduler  Successfully assigned lab04/shop-864656575d-lrsr9 to m04-control-plane
  Normal   Pulled     4s (x8 over 88s)  kubelet            spec.containers{shop}: Container image "registry.k8s.io/e2e-test-images/agnhost:2.68.0" already present on machine and can be accessed by the pod
  Warning  Failed     4s (x8 over 88s)  kubelet            spec.containers{shop}: Error: configmap "shop-config" not found
NAME               DATA   AGE
kube-root-ca.crt   1      4h1m
shop-settings      1      81s
22:        - configMapRef:
23-            name: shop-config
```

**Üç Pod neden?** 2 kopyada varsayılan `maxSurge: 25%` 1'e yukarı, `maxUnavailable: 25%` 0'a aşağı yuvarlanır. Deployment önce tek yeni Pod açar; o Pod `Ready` olmadıkça eski iki Pod silinmez. Provada eski `ImagePullBackOff` Pod'ları hata 3 düzelene kadar (2 dakikadan uzun) kaldı. Bu yüzden `--field-selector=status.phase=Pending` ile ilk Pod'u seçmek yanlış Pod'u (eski image hatasını) gösterebilir; yukarıdaki komut bekleme nedeni `CreateContainerConfigError` olan Pod'u seçer. Denetim betiği bu aşamada `Pods app=shop: 0/3` yazar.

**Teşhis yolu:** Image artık çekildi (`Pulled`); kubelet container yapılandırmasını hazırlarken ConfigMap'i bulamadı (LAB-04-05 Adım 7). Cluster'da `shop-settings` var, Deployment `shop-config` istiyor. Eski ReplicaSet'in `ImagePullBackOff` Pod'ları yeni Pod hazır olana kadar kalır (yukarıdaki not); hata 3 düzelince `rollout status` onları da temizler.

**Düzeltme:** Kural 2 gereği ConfigMap değil Deployment düzeltilir: `name: shop-settings` (`# fix 3`), `kubectl apply -f .`, `kubectl rollout status deployment/shop --timeout=90s`.

**Beklenen:** 2 Pod `Running`, `READY 1/1` (readiness `/` 8080'de başarılı). `kubectl exec deploy/shop -- printenv SHOP_TITLE` → `M04 Shop`.

**Örnek teşhis kaydı satırı:** "Image düzeldikten sonra Pod'lar `CreateContainerConfigError` | `kubectl describe pod`, Events: `configmap "shop-config" not found`; `kubectl get configmaps` yalnızca `shop-settings` | Deployment var olmayan bir ConfigMap adına başvuruyor | `02-deployment.yaml`: `configMapRef.name` `shop-config` → `shop-settings` (ConfigMap adı Kural 2 gereği değişmedi)."

### 10.5 Hata 4 (katman C) — Service selector'ı

```bash
kubectl exec client -- curl -s -m 3 http://shop; echo
kubectl get endpointslices -l kubernetes.io/service-name=shop
kubectl describe svc shop | grep -E 'Selector|Endpoints'
kubectl get svc shop -o jsonpath='{.spec.selector}{"\n"}'
kubectl get pods -l app=shop --show-labels
kubectl get pods -l app=shop-web
```

**Gerçek çıktı (2026-12-08; `curl -s` hata metni yazmaz, yalnızca `kubectl exec` çıkış kodunu bildirir):**

```text
command terminated with exit code 7

NAME         ADDRESSTYPE   PORTS     ENDPOINTS   AGE
shop-tnh65   IPv4          <unset>   <unset>     2m26s
Selector:                 app=shop-web
Endpoints:                
{"app":"shop-web"}
NAME                    READY   STATUS        RESTARTS   AGE   LABELS
shop-6b9897f6d5-mppr8   1/1     Running       0          2s    app=shop,pod-template-hash=6b9897f6d5
shop-6b9897f6d5-qsxqs   1/1     Running       0          1s    app=shop,pod-template-hash=6b9897f6d5
shop-864656575d-lrsr9   0/1     Terminating   0          91s   app=shop,pod-template-hash=864656575d
No resources found in lab04 namespace.
```

**Teşhis yolu:** Pod'lar hazır ama `curl` çıkış kodu 7 (bağlantı kurulamadı). Service'in arkasında hiç endpoint yok (İpucu 4). Selector `app=shop-web`, Pod'ların label'ı `app=shop`; `-l app=shop-web` hiçbir Pod bulmuyor. Kubernetes 1.37'de `describe svc` boş `Endpoints:` satırını `<none>` değil **boş** gösterir; EndpointSlice ise `PORTS` ve `ENDPOINTS` sütunlarında `<unset>` yazar.

**Düzeltme:** `03-service.yaml`'da `selector: app: shop` (`# fix 4`). Pod label'larını `shop-web` yapmak **yanlış** düzeltmedir: istenen durum bütün nesnelerde `app: shop` der ve Deployment selector'ı da değişmek zorunda kalırdı.

**Örnek teşhis kaydı satırı:** "Pod'lar Ready ama `curl http://shop` exit code 7 | `kubectl get endpointslices -l kubernetes.io/service-name=shop`: ENDPOINTS boş; Service selector `app=shop-web`, Pod label'ı `app=shop` | Service selector'ı hiçbir Pod'la eşleşmiyor | `03-service.yaml`: selector `shop-web` → `shop`."

### 10.6 Hata 5 (katman C) — `targetPort`

```bash
kubectl apply -f .
kubectl get endpointslices -l kubernetes.io/service-name=shop
kubectl exec client -- curl -sS -m 3 http://shop; echo
grep -n -i -E 'args|port' 02-deployment.yaml 03-service.yaml
```

**Gerçek çıktı (2026-12-08; `apply` satırlarının üçü gösterilmedi, yalnızca `service/shop configured`):**

```text
service/shop configured
NAME         ADDRESSTYPE   PORTS   ENDPOINTS                   AGE
shop-tnh65   IPv4          80      10.244.0.118,10.244.0.117   2m42s
curl: (7) Failed to connect to shop port 80 after 2 ms: Could not connect to server
command terminated with exit code 7
02-deployment.yaml:20:        args: ["serve-hostname", "--http=true", "--port=8080"]
02-deployment.yaml:27:            port: 8080
02-deployment.yaml:28:        ports:
02-deployment.yaml:29:        - containerPort: 8080
03-service.yaml:10:  ports:
03-service.yaml:12:    port: 80
03-service.yaml:13:    targetPort: 80
```

(`-i` büyük-küçük harf ayrımını kaldırır; yoksa `targetPort` ve `containerPort` satırları eşleşmez. Satır numaraları öğrencinin dosyasına göre değişir; burada hata 1 düzeltilmiş dosya varsayıldı.)

**Teşhis yolu:** Endpoint'ler artık dolu (selector düzeldi) ama `PORTS` sütunu `80`; container `--port=8080` ile dinliyor, readiness de 8080'e bakıyor. "Endpoint var ama bağlantı reddediliyor" → `targetPort` (README 11, LAB-04-04 Adım 5; İpucu 5). Bu hata, hata 4 düzelene kadar görünmezdi.

**Düzeltme:** `targetPort: 8080` (`# fix 5`). `port: 80` değişmez: istenen durum Service'in 80'den hizmet vermesidir ve istemciler `http://shop` (80) kullanır. `port`'u 8080 yapan öğrenci istemciyi değiştirmek zorunda kalır; kabul edilmez.

**Örnek teşhis kaydı satırı:** "Endpoint'ler dolu ama bağlantı reddediliyor | `kubectl get endpointslices`: PORTS `80`; `curl -sS`: `(7) ... Could not connect to server`; container `--port=8080` | Service trafiği container'ın dinlemediği 80 portuna iletiyor | `03-service.yaml`: `targetPort` `80` → `8080`."

### 10.7 Doğrulama ve bildirimsel bütünlük

```bash
cd ~/m04/lab-04-09
kubectl apply -f .
kubectl rollout status deployment/shop --timeout=90s
kubectl exec client -- curl -s -m 3 -o /dev/null -w '%{http_code}\n' http://shop
kubectl exec deploy/shop -- printenv SHOP_TITLE
kubectl delete -f .
kubectl apply -f .
kubectl rollout status deployment/shop --timeout=90s
bash "$REPO/scripts/m04/check-lab-04-09.sh" --namespace lab04
```

**Beklenen:** `200`, `M04 Shop`; silip yeniden uygulamadan sonra betik `RESULT: all checks passed`. `kubectl delete -f .` yalnızca üç manifest'teki nesneleri siler; `client` Pod'u kalır (betik HTTP kontrolünü onunla yapar). `teshis-kaydi.md` manifest olmadığı için atlanır.

**Öğrencinin dosyalarını denetlemek için (eğitmen):**

```bash
diff -u ~/m04/lab-04-09/02-deployment.yaml "$REPO/modules/M04-kubernetes-fundamentals/instructor/solutions/lab-04-09/02-deployment.yaml"
diff -u ~/m04/lab-04-09/03-service.yaml "$REPO/modules/M04-kubernetes-fundamentals/instructor/solutions/lab-04-09/03-service.yaml"
```

Fark yalnızca `# fix N:` yorumlarında ve boşluklarda olmalıdır. Başka farklar (ör. ek label, `optional: true`, kaldırılmış readiness probe) kural ihlali olabilir; bölüm 10.9.

### 10.8 Cevap anahtarı: örnek teşhis kaydı

```markdown
# shop - teşhis kaydı

| # | Belirti (ne gördünüz) | Kanıt (hangi komut, hangi satır) | Kök neden | Düzeltme (hangi dosya, ne değişti) |
|---|---|---|---|---|
| 1 | `kubectl apply` sonrası Deployment yok | `kubectl apply -f .`: `strict decoding error: unknown field "spec.template.spec.ports"` | `ports` alanı container yerine Pod spec'ine yazılmış (girinti hatası) | `02-deployment.yaml`: `ports` bloğu container'ın altına taşındı |
| 2 | Pod'lar `ImagePullBackOff` | `kubectl describe pod`, Events: `Failed to pull image ...agnhost:2.68 ... not found` | `agnhost` image'ının `2.68` tag'i registry'de yok | `02-deployment.yaml`: tag `2.68.0` |
| 3 | Pod'lar `CreateContainerConfigError` | `kubectl describe pod`, Events: `configmap "shop-config" not found`; `kubectl get cm` → `shop-settings` | Deployment var olmayan ConfigMap adına başvuruyor | `02-deployment.yaml`: `configMapRef.name: shop-settings` |
| 4 | Pod'lar Ready, `curl http://shop` exit code 7 | `kubectl get endpointslices -l kubernetes.io/service-name=shop`: ENDPOINTS boş; selector `app=shop-web` | Service selector'ı Pod label'larıyla (`app=shop`) eşleşmiyor | `03-service.yaml`: `selector.app: shop` |
| 5 | Endpoint'ler dolu, bağlantı reddediliyor | EndpointSlice PORTS `80`; container `--port=8080` | `targetPort` container'ın dinlediği port değil | `03-service.yaml`: `targetPort: 8080` |

## Bir dahaki sefere bunu önlemek için
- Uygulamadan önce `kubectl apply --dry-run=server -f .` (hata 1'i yakalar).
- Image tag'ini registry'de kontrol et; tag'leri versions dosyasından al.
- Başvurulan ConfigMap/Secret adlarını `kubectl get cm,secret` ile karşılaştır.
- Deploy sonrası duman testi: `kubectl get endpointslices` + istemci Pod'undan `curl`.
```

**Değerlendirme notu:** "Belirti" ile "kök neden" aynı cümleyse (ör. kök neden sütununda "ImagePullBackOff") o satır "Yetersiz"dir. Ölçütler `rubric.md` bölüm B.

### 10.9 Kabul edilmeyen "düzeltmeler" ve nasıl yakalanır

| Öğrencinin yaptığı | Neden kabul edilmez | Nasıl fark edilir |
|---|---|---|
| `shop-config` adında ikinci bir ConfigMap oluşturmak veya `01-configmap.yaml`'daki adı değiştirmek | Kural 2; ekip `shop-settings` adını başka yerlerde kullanıyor | `kubectl get cm`; `01-configmap.yaml` diff'i |
| `configMapRef` altına `optional: true` eklemek | Pod başlar ama `SHOP_TITLE` boş kalır; hata gizlenir | Betik: `SHOP_TITLE ... is ""` |
| `kubectl apply --validate=false` ile hata 1'i geçmek | Bilinmeyen alan sessizce atılır, Deployment oluşur; uygulama çalışabilir (`containerPort` bilgi amaçlıdır) ama dosya bozuk kalır | Bayraksız `kubectl apply -f . --dry-run=server` aynı hatayı verir; dosya diff'i |
| `ports` bloğunu silmek | Teknik olarak çalışır ama istenen durumdan (container portu belgelenmiş) ve iyi uygulamadan uzaklaşır | Dosya diff'i; tartışmaya açın, "Yeterli"nin altı sayılmaz ama geri bildirim verin |
| Pod label'larını `app: shop-web` yapmak | İstenen durum her nesnede `app: shop` | `--show-labels`; dosya diff'i |
| `port: 8080` yapmak (veya hem `port` hem `targetPort` 8080) | Service 80'den hizmet vermeli; `http://shop` çalışmaz | Betik: HTTP `000` |
| Image deposunu değiştirmek (ör. başka bir registry'deki agnhost) | Kural 3 | Dosya diff'i |
| Readiness probe'unu silmek | İstenen durumda readiness var | Dosya diff'i |
| `kubectl edit`, `patch`, `set`, `label` ile canlı nesneyi düzeltmek | Kural 1; dosya bozuk kalır | `kubectl delete -f . && kubectl apply -f .` sonrası hata geri gelir |

### 10.10 Denetim betiği: katman katman beklenen çıktı

`scripts/m04/check-lab-04-09.sh` salt okunurdur (`get`, `exec`, gerekirse `port-forward`); hiçbir nesneyi değiştirmez. Altı kontrol yapar ve bilerek **hangi hatanın kaldığını söylemez**. Çıkış kodu: `0` hepsi geçti, `1` en az bir kontrol başarısız, `2` kullanım hatası. Seçenekler: `--namespace NS`, `--context CTX`, `--method exec|port-forward|auto` (varsayılan `auto`: `client` Pod'u çalışıyorsa `exec`), `--client POD`, `--local-port PORT`, `--expected-title T`. `KUBECTL=oc` ile OpenShift'te `oc` kullanılabilir.

```bash
REPO=~/openshift
bash "$REPO/scripts/m04/check-lab-04-09.sh" --namespace lab04
```

**Durum durum sonuçlar** (`client` Pod'u çalışıyor; 2026-12-08 provasında her sütun bu sırayla gerçekten gözlendi):

| Kontrol | Başlangıç (hata 1) | Hata 1 düzeldi (hata 2) | Hata 2 düzeldi (hata 3) | Hata 3 düzeldi (hata 4) | Hata 4 düzeldi (hata 5) | Hepsi düzeldi |
|---|---|---|---|---|---|---|
| ConfigMap `shop-settings` | PASS | PASS | PASS | PASS | PASS | PASS |
| Deployment `shop` 2/2 | FAIL (`not found`) | FAIL (`0/2`) | FAIL (`0/2`) | PASS | PASS | PASS |
| Pod'lar Running ve Ready | FAIL (`0/0`) | FAIL (`0/2`) | FAIL (`0/3`, eski iki Pod kalır) | PASS | PASS | PASS |
| EndpointSlice, 8080'de hazır endpoint | FAIL (`0`, port yok) | FAIL (`0`, port yok) | FAIL (`0`, port yok) | FAIL (`0`, port yok) | FAIL (`2`, port 8080 yok) | PASS |
| `http://shop` → 200 | FAIL (`000`) | FAIL (`000`) | FAIL (`000`) | FAIL (`000`) | FAIL (`000`) | PASS |
| `SHOP_TITLE` = `M04 Shop` | FAIL (`""`) | FAIL (`""`) | FAIL (`""`) | PASS | PASS | PASS |
| `RESULT` | 5 failed | 5 failed | 5 failed | 2 failed | 2 failed | all checks passed |

**Eğitmen için okuma:** Betik B katmanındaki iki hatayı (image ve ConfigMap) ve C katmanındaki iki hatayı birbirinden ayırmaz; bu tasarım gereğidir. Öğrenci "betik hâlâ 5 FAIL diyor, hiçbir şey düzelmedi" derse `kubectl get pods -l app=shop`'taki `STATUS` değişimini gösterin: `ImagePullBackOff` → `CreateContainerConfigError` ilerlemedir. "2 failed" durumunda ipucu: "EndpointSlice satırında kaç endpoint var, port ne?" Hata 4'te ilk sayı `0`, hata 5'te `2`'dir.

**Gerçek çıktı (hepsi düzeldiğinde, 2026-12-08):**

```text
INFO  cli=kubectl context=kind-m04 namespace=lab04
PASS  ConfigMap shop-settings has key SHOP_TITLE
PASS  Deployment shop: 2/2 replicas ready
PASS  Pods app=shop: 2/2 Running and Ready
INFO  total container restarts in app=shop Pods: 0 (lab expects 0)
PASS  EndpointSlice of Service shop: 2 ready endpoints on port 8080
PASS  HTTP 200 from http://shop (exec in Pod client)
PASS  SHOP_TITLE in a shop Pod is "M04 Shop"
INFO  not checked here: 'delete -f . && apply -f .' gives the same result, and the diagnosis record (teshis-kaydi.md)
RESULT: all checks passed
```

**Gerçek çıktı (hata 5 kaldığında, 2026-12-08):**

```text
INFO  cli=kubectl context=kind-m04 namespace=lab04
PASS  ConfigMap shop-settings has key SHOP_TITLE
PASS  Deployment shop: 2/2 replicas ready
PASS  Pods app=shop: 2/2 Running and Ready
INFO  total container restarts in app=shop Pods: 0 (lab expects 0)
FAIL  EndpointSlice of Service shop: 2 ready endpoints, port 8080 present: no
FAIL  HTTP 000 from http://shop (exec in Pod client; 000 = no answer or Pod missing)
PASS  SHOP_TITLE in a shop Pod is "M04 Shop"
INFO  not checked here: 'delete -f . && apply -f .' gives the same result, and the diagnosis record (teshis-kaydi.md)
RESULT: 2 check(s) failed
```

**Not:** Öğrenci hataları farklı sırayla düzeltebilir (ör. Pod'lar hazır olmadan önce Service selector'ını). Bu durumda ara tablolar değişir; sonuç aynıdır. Boş EndpointSlice'ta betik `0 ready endpoints, port 8080 present: no` yazar (provada doğrulandı). `--method port-forward` da provada `HTTP 200 from svc/shop (port-forward 127.0.0.1:18089)` verdi.

### 10.11 LAB-04-09 challenge soruları

**1 — Hata üretme sırası (eşli çalışma).** Değerlendirmede her hatanın tek katmanda ortaya çıkmasına, labdaki beşinden farklı olmasına ve hazırlayanın bir "cevap anahtarı" (belirti + kök neden) yazmasına bakın. Örnek üç hata ve beklenen belirtileri:

| Bozulan satır | Belirti | Teşhis komutu |
|---|---|---|
| `livenessProbe: tcpSocket: port: 9090` (uygulama 8080'de) | `RESTARTS` artar, sonra `CrashLoopBackOff`; Events: `Liveness probe failed: dial tcp ...:9090: connect: connection refused` | `kubectl describe pod`; `kubectl logs --previous` (uygulama hata yazmamıştır) |
| `limits.memory: 8Mi` | `OOMKilled` (kod 137) veya container hiç başlayamaz (`RunContainerError` benzeri; davranış doğrulanmalı) | `kubectl describe pod` → `Last State` |
| `secretKeyRef.key: DB_PASS` (Secret'ta `DB_PASSWORD` var) | `CreateContainerConfigError`; Events: `couldn't find key DB_PASS in Secret lab04/...` | `kubectl describe pod`; `kubectl get secret ... -o yaml` |

**2 — Önleme. Beklenen yanıt:**

| Hata | `kubectl apply --dry-run=server` yakalar mı? | Neden (tek cümle) |
|---|---|---|
| 1 — yanlış düzeydeki `ports` | **Evet** | API sunucusu şemayı doğrular ve bilinmeyen alanı reddeder. |
| 2 — olmayan image tag'i | Hayır | API sunucusu registry'ye bakmaz; image'ı kubelet çalışma anında çeker. |
| 3 — olmayan ConfigMap | Hayır | Başvurular kabul anında denetlenmez; ConfigMap sonradan oluşturulabilir. |
| 4 — eşleşmeyen selector | Hayır | Hiçbir Pod seçmeyen bir Service geçerli bir nesnedir. |
| 5 — yanlış `targetPort` | Hayır | API sunucusu container'ın hangi portu dinlediğini bilemez. |

**Önerilecek otomatik kontroller (ileri modüllere köprü):** CI'da şema doğrulaması (`--dry-run=server` veya bir şema doğrulayıcı); image tag'ini registry'de doğrulayan bir adım (ör. `skopeo inspect`); ConfigMap/Secret başvurularını ve Service selector – Deployment label tutarlılığını denetleyen bir politika veya betik (politika motorları M10/M28 civarında); dağıtım sonrası duman testi (`kubectl rollout status --timeout` + istemciden `curl`; bu labdaki denetim betiği bir örnektir). "Bunlar M28 (pipeline) ve M29 (GitOps) modüllerinde gelecek" demeniz yeterlidir.
