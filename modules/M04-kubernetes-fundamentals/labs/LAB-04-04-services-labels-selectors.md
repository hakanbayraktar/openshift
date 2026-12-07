# LAB-04-04 — Service, Label ve Selector

Bu labda üç kopyalı bir uygulamanın önüne bir ClusterIP Service koyar; cluster içinden Service adıyla erişir, DNS adını çözer, endpoint listesini Pod IP'leriyle karşılaştırır, bir Pod'un label'ını değiştirerek onu trafikten çıkarır, `targetPort` hatasını görür ve uygulamayı NodePort ile ana makinenize açarsınız.

| | |
|---|---|
| **Modül** | M04 — Kubernetes Temel Kavramları |
| **Seviye** | Seviye 0 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | ENV-02 — Podman üzerinde `kind` (NodePort dahil) · ENV-00 Developer Sandbox ve ENV-01 OpenShift Local (NodePort ve LoadBalancer adımları kısıtlı) |
| **Gerekli yetki** | Namespace düzeyi |
| **Öğrenci başına ortam** | Kendi `kind` cluster'ı (LAB-04-01'deki port eşlemesiyle) veya kendi Sandbox projesi |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Label ve selector kullanarak bir ClusterIP Service **yapılandırabileceksiniz**.
- Cluster içinden Service'e kısa ve tam DNS adıyla **erişebilecek**, trafiğin Pod'lar arasında dağıldığını **gözlemleyebileceksiniz**.
- Service endpoint'lerini Pod IP'leriyle **karşılaştırabilecek**, label değişikliğinin hem Service'i hem ReplicaSet'i nasıl etkilediğini **açıklayabileceksiniz**.
- `port` ile `targetPort` farkını bir hata üzerinden **teşhis edebileceksiniz**.
- ClusterIP, NodePort ve LoadBalancer türlerini `kind` üzerinde **karşılaştırabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** 28 dk · **Temizlik:** 4 dk + challenge (isteğe bağlı) 10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-04-03` tamamlandı.
- [ ] Ders notunun 5.8 ve 5.10 bölümlerini okudunuz; M02'deki DNS (`dig`) ve port bilgisi.
- [ ] `kind` cluster'ı LAB-04-01'deki yapılandırmayla (30080 port eşlemesi) oluşturuldu.
- [ ] Ön kontrol:

```bash
kubectl config current-context
kubectl config view --minify -o jsonpath='{..namespace}'; echo
kubectl get all
podman port m04-control-plane
```

**Açıklama:** Son komut node container'ının ana makineye açtığı portları gösterir; NodePort adımı için `30080/tcp -> 127.0.0.1:30080` satırı gerekir.

Beklenen: `kind-m04`, `lab04`, `No resources found…`, ve `30080/tcp -> 127.0.0.1:30080` satırını içeren bir liste.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-02 — `kind` (Linux) | DOCUMENTED | Yok |
| ENV-02 — `kind` (macOS/Windows, Podman machine) | DOCUMENTED | Adım 6'da ana makineden `localhost:30080` erişimi Podman machine'in port yönlendirmesine bağlıdır (doğrulanmalı). |
| ENV-00 Developer Sandbox | DOCUMENTED (doğrulanmadı) | Adım 6 (NodePort) ve Adım 7 (LoadBalancer) yapılamayabilir veya farklı davranır; atlayın. DNS adında `lab04` yerine kendi proje adınızı yazın. |
| ENV-01 OpenShift Local | DOCUMENTED (doğrulanmadı) | NodePort, OpenShift Local VM'inin IP'sinde açılır, `localhost`'ta değil. LoadBalancer `<pending>` kalır. |

## Senaryo

LAB-04-02'de Pod'u yeniden oluşturunca IP'sinin değiştiğini gördünüz. Bir istemcinin "web uygulamasına" IP'den bağımsız, sabit bir adla ulaşması gerekir. Bu labda `web` uygulamasının önüne bir Service koyacak, trafiğin hangi Pod'lara gittiğini label ve selector ile denetleyecek, sonra uygulamayı cluster dışına açmanın iki yolunu deneyeceksiniz.

Oluşturulacaklar: `web` Deployment'ı (3 kopya); `client` test Pod'u; `web` (ClusterIP), `web-nodeport` (NodePort) ve `web-lb` (LoadBalancer) Service'leri; `~/m04/lab-04-04/` dizininde manifest'ler. Temizlikte hepsi silinir.

```mermaid
flowchart LR
    H["Ana makine<br/>curl localhost:30080"] -->|kind port eşlemesi| NP["Service web-nodeport<br/>NodePort 30080"]
    C["Pod client<br/>curl http://web"] -->|DNS: web.lab04.svc.cluster.local| S["Service web<br/>ClusterIP :80"]
    NP --> S2["(aynı selector)"]
    S -->|targetPort 8080| P1["Pod app=web"]
    S --> P2["Pod app=web"]
    S --> P3["Pod app=web"]
    S2 -.-> P1 & P2 & P3
    X["Pod app=debug"]:::off
    classDef off stroke-dasharray: 5 5
```

## Adımlar

### Adım 1 — Uygulamayı ve test istemcisini başlatın

> **İpucu:** Bu labdaki `<<'EOF'` dosyalarının hazır kopyaları kurs reposunda `modules/M04-kubernetes-fundamentals/labs/files/lab-04-04/` klasöründedir. Dosyaları yine kendiniz yazın; bir hata ararken kendi dosyanızı hazır kopyayla karşılaştırın: `REPO=~/openshift` (repoyu klonladığınız dizin) ve ardından `diff -u web-svc.yaml "$REPO/modules/M04-kubernetes-fundamentals/labs/files/lab-04-04/web-svc.yaml"`. Çıktı boşsa iki dosya aynıdır.

```bash
mkdir -p ~/m04/lab-04-04 && cd ~/m04/lab-04-04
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
cat > client-pod.yaml <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: client
  labels:
    app: client
spec:
  containers:
  - name: client
    image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
EOF
kubectl apply -f web-deploy.yaml -f client-pod.yaml
kubectl rollout status deployment/web
kubectl wait --for=condition=Ready pod/client --timeout=60s
kubectl get pods -o wide --show-labels
```

**Açıklama:** `web` Deployment'ı LAB-04-03'tekinin sade halidir. `client` Pod'u aynı image'ı argümansız çalıştırır; agnhost'un varsayılan komutu `pause`'dur, yani container hiçbir şey yapmadan ayakta kalır. Onu, içinde `curl` ve `dig` bulunan bir "cluster içi test makinesi" olarak kullanırsınız. `-o wide --show-labels` hem IP'leri hem label'ları gösterir.

**Örnek çıktı (son komut, sütunlar kısaltıldı):**

```text
NAME                   READY   STATUS    IP            LABELS
client                 1/1     Running   10.244.0.20   app=client
web-7f9c6b5d48-5xk2p   1/1     Running   10.244.0.21   app=web,pod-template-hash=7f9c6b5d48
web-7f9c6b5d48-hn8qd   1/1     Running   10.244.0.22   app=web,pod-template-hash=7f9c6b5d48
web-7f9c6b5d48-zl6tc   1/1     Running   10.244.0.23   app=web,pod-template-hash=7f9c6b5d48
```

`pod-template-hash` label'ını Deployment ekler; aynı şablondan gelen Pod'ları birbirinden ayırmak için kullanılır.

### Adım 2 — ClusterIP Service

```bash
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
kubectl apply -f web-svc.yaml
kubectl get service web
kubectl describe service web
```

**Açıklama:** `type: ClusterIP` varsayılandır; yazmasanız da olurdu; burada açıklık için yazılmıştır. `selector.app: web` bu Service'in `app=web` label'lı Pod'lara trafik göndereceğini söyler. `port: 80` istemcilerin bağlanacağı port, `targetPort: 8080` Pod'ların dinlediği port (ders notu 5.10). Port'a bir ad (`http`) vermek iyi bir alışkanlıktır.

**Örnek çıktı (`describe`, kısaltılmış):**

```text
Name:              web
Namespace:         lab04
Labels:            app=web
Selector:          app=web
Type:              ClusterIP
IP Family Policy:  SingleStack
IP Families:       IPv4
IP:                10.96.142.17
IPs:               10.96.142.17
Port:              http  80/TCP
TargetPort:        8080/TCP
Endpoints:         10.244.0.21:8080,10.244.0.22:8080,10.244.0.23:8080
Session Affinity:  None
Events:            <none>
```

`IP` Service'in sanal IP'sidir (ClusterIP); hiçbir Pod'a ait değildir ve Service silinene kadar değişmez. `Endpoints` satırı trafiğin gideceği Pod IP:port çiftleridir.

Endpoint'leri `EndpointSlice` nesnesinden okuyun ve Pod IP'leriyle karşılaştırın:

```bash
kubectl get endpointslices -l kubernetes.io/service-name=web
diff <(kubectl get pods -l app=web -o jsonpath='{range .items[*]}{.status.podIP}{"\n"}{end}' | sort) \
     <(kubectl get endpointslices -l kubernetes.io/service-name=web -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]}{"\n"}{end}' | sort) \
  && echo "Endpoint listesi Pod IP'leriyle eslesiyor"
```

**Açıklama:**

- EndpointSlice adları Service adından tahmin edilemez (`web-abc12` gibi); bu yüzden `kubernetes.io/service-name=web` label'ıyla süzülür.
- `jsonpath` içindeki `{range ...}{...}{"\n"}{end}` bir listenin her öğesi için bir satır basar. İlk liste Pod IP'leri, ikincisi endpoint adresleri.
- `diff <(komut1) <(komut2)` iki komutun çıktısını dosya gibi karşılaştırır (bash "process substitution"); fark yoksa çıkış kodu 0'dır ve `&&` sağdaki mesajı basar. Satır sonundaki `\` komutun bir sonraki satırda sürdüğünü gösterir.

Beklenen: `Endpoint listesi Pod IP'leriyle eslesiyor`.

### Adım 3 — Cluster içinden erişim ve DNS

```bash
kubectl exec client -- curl -s http://web
for i in 1 2 3 4 5 6; do kubectl exec client -- curl -s http://web; echo; done
```

**Açıklama:** `client` Pod'u içinden `http://web` adresine istek atarsınız: kısa ad `web`, aynı namespace'teki Service'e çözülür, port belirtilmediği için HTTP'nin 80'i kullanılır ve Service bunu Pod'ların 8080'ine iletir. Döngü altı istek gönderir; her yanıt, isteği karşılayan Pod'un adıdır.

**Örnek çıktı (döngü):**

```text
web-7f9c6b5d48-hn8qd
web-7f9c6b5d48-5xk2p
web-7f9c6b5d48-hn8qd
web-7f9c6b5d48-zl6tc
web-7f9c6b5d48-zl6tc
web-7f9c6b5d48-5xk2p
```

Dağılım rastgeledir (sıralı değil); birkaç denemede üç Pod'un da yanıt verdiğini görmelisiniz. Dağıtımı node üzerindeki kube-proxy kuralları yapar.

DNS'i M02'deki araçlarla inceleyin:

```bash
kubectl exec client -- cat /etc/resolv.conf
kubectl exec client -- dig +short web.lab04.svc.cluster.local
kubectl exec client -- curl -s http://web.lab04.svc.cluster.local; echo
kubectl get service -n kube-system kube-dns
```

**Açıklama:**

- Pod'un `/etc/resolv.conf` dosyasındaki `nameserver` cluster DNS'inin (CoreDNS) ClusterIP'sidir; `search` satırı (`lab04.svc.cluster.local svc.cluster.local cluster.local`) kısa adların neden çalıştığını açıklar: `web` yazdığınızda çözümleyici sırayla `web.lab04.svc.cluster.local`'ı dener (M02, arama alanları).
- `dig +short AD` yalnızca cevaptaki IP'yi yazar; Adım 2'deki Service IP'siyle aynı olmalıdır.
- Son komut CoreDNS'in Service'ini gösterir; tarihsel nedenlerle adı `kube-dns`'tir.

**Örnek çıktı:**

```text
search lab04.svc.cluster.local svc.cluster.local cluster.local
nameserver 10.96.0.10
options ndots:5
10.96.142.17
web-7f9c6b5d48-zl6tc
NAME       TYPE        CLUSTER-IP   EXTERNAL-IP   PORT(S)                  AGE
kube-dns   ClusterIP   10.96.0.10   <none>        53/UDP,53/TCP,9153/TCP   1h
```

> **ENV-00:** DNS adında `lab04` yerine kendi proje adınızı yazın. OpenShift'te cluster DNS'i `openshift-dns` namespace'indedir ve `kube-system`'deki adım yetki hatası verebilir.

### Adım 4 — Label değiştirince ne olur?

Bir Pod'u seçin ve `app` label'ını değiştirin:

```bash
VICTIM=$(kubectl get pods -l app=web -o jsonpath='{.items[0].metadata.name}')
echo "Label'i degisecek Pod: $VICTIM"
kubectl label pod "$VICTIM" app=debug --overwrite
kubectl get pods --show-labels
```

**Açıklama:** `--overwrite` var olan bir label'ın değerini değiştirmek için gereklidir. Artık bu Pod `app=web` selector'ına uymuyor.

**Örnek çıktı:**

```text
NAME                   READY   STATUS    RESTARTS   AGE   LABELS
client                 1/1     Running   0          8m    app=client
web-7f9c6b5d48-5xk2p   1/1     Running   0          8m    app=debug,pod-template-hash=7f9c6b5d48
web-7f9c6b5d48-hn8qd   1/1     Running   0          8m    app=web,pod-template-hash=7f9c6b5d48
web-7f9c6b5d48-q9w4r   1/1     Running   0          3s    app=web,pod-template-hash=7f9c6b5d48
web-7f9c6b5d48-zl6tc   1/1     Running   0          8m    app=web,pod-template-hash=7f9c6b5d48
```

**İki şey birden oldu:**

1. **ReplicaSet** de Pod'ları label'la sayar. `app=web` label'lı Pod sayısı 2'ye düştü; istenen 3 olduğu için **yeni bir Pod** (`...-q9w4r`) oluşturdu. Etiketi değişen Pod artık hiçbir denetleyiciye ait değil, "yetim" kaldı.
2. **Service** de selector'ına uymayan Pod'a trafik göndermez:

```bash
kubectl describe service web | grep Endpoints
kubectl get pod "$VICTIM" -o jsonpath='{.status.podIP}{"\n"}'
for i in $(seq 1 10); do kubectl exec client -- curl -s http://web; echo; done | sort | uniq -c
```

**Açıklama:** İlk iki komutla etiketi değişen Pod'un IP'sinin endpoint listesinde **olmadığını** doğrulayın. Son komut 10 istek atar; `sort | uniq -c` aynı yanıtları sayar (M01 5.10). `$VICTIM` adı listede görünmemelidir.

Bu davranış, hata ayıklamada bilerek kullanılan bir tekniktir: sorunlu bir Pod'u label'ını değiştirerek trafikten ve denetleyiciden ayırır, silmeden inceleyebilirsiniz. Yetim Pod'u şimdi silin:

```bash
kubectl delete pod "$VICTIM"
```

### Adım 5 — `targetPort` hatası

`web-svc.yaml` dosyasında `targetPort: 8080` satırını `targetPort: 9090` yapın ve uygulayın:

```bash
sed -i 's/targetPort: 8080/targetPort: 9090/' web-svc.yaml
kubectl apply -f web-svc.yaml
kubectl describe service web | grep -E 'TargetPort|Endpoints'
kubectl exec client -- curl -sS --max-time 3 http://web
```

**Açıklama:** `curl -sS` ilerleme çubuğunu gizler ama hata mesajını gösterir; `--max-time 3` en çok 3 saniye bekler. macOS'ta `sed -i ''` kullanın veya dosyayı editörle düzenleyin.

**Örnek çıktı:**

```text
TargetPort:        9090/TCP
Endpoints:         10.244.0.22:9090,10.244.0.23:9090,10.244.0.24:9090
curl: (7) Failed to connect to web port 80 after 2 ms: Could not connect to server
```

**Yorum:** Service var, DNS çalışıyor, endpoint'ler **var** (selector doğru) ama hepsi `:9090`'u gösteriyor; Pod'larda bu portu dinleyen bir süreç yok, bağlantı reddediliyor. "Endpoint var ama bağlantı reddediliyor" belirtisi neredeyse her zaman `targetPort` hatasıdır (ders notu bölüm 11). Düzeltin:

```bash
sed -i 's/targetPort: 9090/targetPort: 8080/' web-svc.yaml
kubectl apply -f web-svc.yaml
kubectl exec client -- curl -s http://web; echo
```

Beklenen: bir `web-...` Pod adı.

### Adım 6 — NodePort: ana makineden erişim

```bash
cat > web-nodeport.yaml <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: web-nodeport
  labels:
    app: web
spec:
  type: NodePort
  selector:
    app: web
  ports:
  - name: http
    port: 80
    targetPort: 8080
    nodePort: 30080
EOF
kubectl apply -f web-nodeport.yaml
kubectl get service web-nodeport
curl -s http://localhost:30080; echo
```

**Açıklama:**

- `type: NodePort` Service'e ClusterIP'ye ek olarak her node'da bir port açar. `nodePort: 30080` bu portu sabitler (yazılmazsa 30000–32767 aralığından rastgele seçilir). Aynı `nodePort` iki Service'te kullanılamaz.
- Son komutu **ana makinenizde** (Pod içinde değil) çalıştırırsınız. Yol şudur: `localhost:30080` → (`kind` yapılandırmasındaki `extraPortMappings`) → node container'ının 30080'i → NodePort kuralı → bir `web` Pod'unun 8080'i.

**Örnek çıktı:**

```text
NAME           TYPE       CLUSTER-IP     EXTERNAL-IP   PORT(S)        AGE
web-nodeport   NodePort   10.96.33.201   <none>        80:30080/TCP   3s
web-7f9c6b5d48-hn8qd
```

`PORT(S)` sütunundaki `80:30080/TCP` "Service portu 80, node portu 30080" demektir.

> **Not — neden port eşlemesi gerekti?** Gerçek bir cluster'da node'lar ağda birer makinedir; `NODE_IP:30080` adresine doğrudan bağlanırsınız. `kind`'da node bir container olduğu ve rootless Podman'da container IP'lerine ana makineden doğrudan ulaşılamadığı için LAB-04-01'de 30080 portu ana makineye eşlendi. macOS ve Windows'ta araya bir de Podman machine girer; port Podman machine üzerinden yönlendirilir (doğrulanmalı).

> **OpenShift bağlantısı:** OpenShift'te uygulamayı dışa açmanın olağan yolu NodePort değil `Route`'tur (M07). Developer Sandbox'ta NodePort Service'leri oluşturulamayabilir veya node'lara dışarıdan erişim olmayabilir (doğrulanmadı).

### Adım 7 — LoadBalancer: `kind`'da `<pending>`

```bash
kubectl expose deployment web --name=web-lb --type=LoadBalancer --port=80 --target-port=8080
kubectl get service web-lb
sleep 15
kubectl get service web-lb
```

**Açıklama:** `kubectl expose` bir Deployment'ın selector'ını kopyalayarak buyurgan bir Service oluşturur; `--port` Service portu, `--target-port` container portu. `type: LoadBalancer` bir harici yük dengeleyici ister.

**Örnek çıktı:**

```text
NAME     TYPE           CLUSTER-IP     EXTERNAL-IP   PORT(S)        AGE
web-lb   LoadBalancer   10.96.71.144   <pending>     80:31517/TCP   15s
```

**Yorum:** `EXTERNAL-IP` `<pending>` kalır, çünkü cluster'da harici IP verecek bir bulut sağlayıcısı (veya `cloud-provider-kind` gibi bir yerel karşılığı) yoktur. Yine de Service işe yarar: LoadBalancer bir NodePort'u (burada rastgele `31517`) ve bir ClusterIP'yi de içerir. Bulutta (ör. GKE, EKS) aynı manifest gerçek bir yük dengeleyici ve **ücretli** bir kaynak oluşturur.

```bash
kubectl delete service web-lb
```

## Doğrulama

```bash
kubectl exec client -- curl -s -o /dev/null -w '%{http_code}\n' http://web
kubectl exec client -- curl -s http://web.lab04.svc.cluster.local; echo
diff <(kubectl get pods -l app=web -o jsonpath='{range .items[*]}{.status.podIP}{"\n"}{end}' | sort) \
     <(kubectl get endpointslices -l kubernetes.io/service-name=web -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]}{"\n"}{end}' | sort) \
  && echo "eslesiyor"
curl -s -o /dev/null -w '%{http_code}\n' http://localhost:30080
```

| Kontrol | Beklenen |
|---|---|
| Service adıyla HTTP kodu | `200` |
| Tam DNS adıyla yanıt | Bir `web-...` Pod adı |
| Endpoint – Pod IP karşılaştırması | `eslesiyor` |
| NodePort (ana makineden) | `200` (ENV-00/01'de bu satırı atlayın) |
| Label değişikliği (Adım 4) | Etiketi değişen Pod'un IP'si endpoint listesinde yoktu ve ReplicaSet yeni bir Pod açtı |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `Endpoints: <none>` | Selector Pod label'larıyla eşleşmiyor (yazım hatası, büyük/küçük harf) veya Pod'lar hazır değil | `kubectl get svc web -o jsonpath='{.spec.selector}'` ve `kubectl get pods --show-labels` |
| `curl: (6) Could not resolve host: web` | `client` Pod'u başka namespace'te veya Service adı yanlış | `kubectl get svc`; tam adı deneyin: `web.lab04.svc.cluster.local` |
| `curl: (7) ... Could not connect to server` ama endpoint'ler var | `targetPort` yanlış | Adım 5 |
| Ana makineden `curl localhost:30080` bağlanamıyor | Cluster port eşlemesi olmadan oluşturuldu veya `nodePort` 30080 değil | `podman port m04-control-plane`; `kubectl get svc web-nodeport`; gerekirse cluster'ı LAB-04-01 yapılandırmasıyla yeniden oluşturun |
| `spec.ports[0].nodePort: Invalid value: 30080: provided port is already allocated` | 30080'i başka bir Service kullanıyor | `kubectl get svc -A \| grep 30080`; diğerini silin |
| `spec.ports[0].nodePort: Invalid value: 8080: provided port is not in the valid range` | `nodePort` 30000–32767 dışında | Aralık içinde bir değer seçin veya alanı silin |
| `error: unable to upgrade connection: container not found ("client")` | `client` Pod'u henüz hazır değil | `kubectl wait --for=condition=Ready pod/client` |
| `Warning: v1 Endpoints is deprecated in v1.33+` | `kubectl get endpoints` kullanıldı | Uyarıdır; `kubectl get endpointslices -l kubernetes.io/service-name=web` kullanın |
| `EXTERNAL-IP <pending>` | `kind`'da yük dengeleyici sağlayıcısı yok | Beklenen davranış (Adım 7) |

## Temizlik

> **Uyarı (yıkıcı işlem):** Önce context ve namespace'i kontrol edin.

```bash
kubectl config current-context
kubectl config view --minify -o jsonpath='{..namespace}'; echo
cd ~/m04/lab-04-04
kubectl delete -f web-nodeport.yaml -f web-svc.yaml -f client-pod.yaml -f web-deploy.yaml
kubectl delete service web-lb --ignore-not-found
kubectl get all
```

**Açıklama:** Dosyayla oluşturduğunuz nesneleri dosyayla, buyurgan oluşturduğunuz `web-lb`'yi adıyla silersiniz (Adım 7'de silindiyse `--ignore-not-found` hata vermez).

Beklenen: `No resources found in lab04 namespace.`

## Challenge

1. Aynı namespace'te ikinci bir uygulama (`api`, 2 kopya, aynı image) ve onun Service'ini (`api`, port 80) oluşturun. `web` Pod'larından birinin içinden `curl http://api` ile `api` Pod adlarının döndüğünü gösterin.
2. `default` namespace'inde bir Pod'dan `lab04`'teki `web` Service'ine erişin. Hangi DNS adlarının çalıştığını, hangisinin çalışmadığını ve nedenini yazın.
3. Selector'ı **olmayan** bir Service oluşturduğunuzda endpoint listesi ne olur? `kubectl explain service.spec.selector` ne diyor?

**İpucu 1:** LAB-04-03'teki Deployment'ı kopyalayıp ad ve label'ları değiştirin; label'ları `web` ile çakıştırmamaya dikkat edin.
**İpucu 2:** Adım 3'teki `/etc/resolv.conf` `search` satırını hatırlayın; `default` namespace'teki bir Pod'un `search` satırı nedir?
**İpucu 3:** Ders notu 5.10'daki `ExternalName` notu ve EndpointSlice'ları elle yönetme.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~8 dk, Adım 3 ~6 dk, Adım 4 ~6 dk, Adım 5 ~4 dk, Adım 6–7 ~6 dk.
- **Canlı demo (atlanamaz):** Adım 4'ü önce projeksiyonda yapın: bir terminalde `kubectl get pods --show-labels -w`, diğerinde sürekli `curl` döngüsü (`while true; do kubectl exec client -- curl -s http://web; echo; sleep 1; done`). Label değişince hem yeni Pod'un gelişi hem de o Pod adının `curl` çıktısından kayboluşu aynı anda görünür. Sonra Service selector'ını bozup (`app: webb`) trafiğin tamamen kesildiğini gösterin.
- **Sınıfa sorular:** "Service bir Pod mu? Service IP'sine `ping` atabilir misiniz?" (ClusterIP sanal bir IP'dir; arkasında bir arayüz yoktur, `ping` genellikle yanıt almaz.) "Pod IP'si yerine neden Service adı?"
- **Takılma noktaları:** `port`/`targetPort` karışıklığı; `curl`'ü ana makinede mi Pod'da mı çalıştırdığını karıştırmak; macOS/Windows'ta NodePort erişimi (Podman machine katmanı); `diff <(...)` sözdizimi (bash gerektirir, `sh`'de çalışmaz).
- **ENV-00/01 öğrencileri:** Adım 6–7'yi gözlemci olarak izlerler; Route karşılığını M07'de yapacaklarını söyleyin.
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-07 |
| Ortam | — (henüz çalıştırılmadı) |
| Ürün sürümleri | Kubernetes v1.37.0 (`kind` v0.33.0), `kubectl` v1.37.3, agnhost 2.68.0 (hedef) |
| Kanıt | — (`evidence/LAB-04-04/` henüz yok) |
| Açık engeller | macOS/Windows'ta `localhost:30080` erişimi; `curl` hata metninin agnhost'taki `curl` sürümüyle tam hali; Sandbox'ta NodePort ve LoadBalancer davranışı — doğrulanmalı |

## Kaynaklar

- Service (türler, `port`/`targetPort`, NodePort aralığı): <https://kubernetes.io/docs/concepts/services-networking/service/> (2026-12-07)
- Service ve Pod'lar için DNS: <https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/> (2026-12-07)
- EndpointSlice: <https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/> (2026-12-07)
- `Endpoints` API'sinin kullanımdan kaldırılması (EndpointSlice'a `kubernetes.io/service-name` ile erişim): <https://kubernetes.io/blog/2025/04/24/endpoints-deprecation/> (2026-12-07)
- Label ve selector: <https://kubernetes.io/docs/concepts/overview/working-with-objects/labels/> (2026-12-07)
- `kind` port eşlemesi ve LoadBalancer: <https://kind.sigs.k8s.io/docs/user/quick-start/>, <https://kind.sigs.k8s.io/docs/user/loadbalancer/> (2026-12-07)
