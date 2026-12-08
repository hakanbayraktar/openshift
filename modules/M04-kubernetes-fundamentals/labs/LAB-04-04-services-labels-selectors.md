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
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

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

Beklenen: `kind-m04`, `lab04`, `No resources found…`, ve `30080/tcp -> 127.0.0.1:30080` satırını içeren bir liste. Provadaki `podman port` çıktısı (API portu sizde farklıdır):

```text
30080/tcp -> 127.0.0.1:30080
6443/tcp -> 127.0.0.1:46865
```

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-02 — `kind` (Linux) | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, `kind` v0.33.0 / Kubernetes v1.37.0, kube-proxy `nftables`, 2026-12-08) | Service oluşturulduktan veya değiştirildikten hemen sonra trafik 1–5 saniye gecikmeli akar (Adım 3 Not) |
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

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; son komut, sütunlar kısaltıldı):**

```text
NAME                   READY   STATUS    IP            LABELS
client                 1/1     Running   10.244.0.45   app=client
web-6ff875d54c-9mnjc   1/1     Running   10.244.0.47   app=web,pod-template-hash=6ff875d54c
web-6ff875d54c-cfpb2   1/1     Running   10.244.0.46   app=web,pod-template-hash=6ff875d54c
web-6ff875d54c-clvb5   1/1     Running   10.244.0.48   app=web,pod-template-hash=6ff875d54c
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

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; `describe`):**

```text
Name:                     web
Namespace:                lab04
Labels:                   app=web
Annotations:              <none>
Selector:                 app=web
Type:                     ClusterIP
IP Family Policy:         SingleStack
IP Families:              IPv4
IP:                       10.96.164.236
IPs:                      10.96.164.236
Port:                     http  80/TCP
TargetPort:               8080/TCP
Endpoints:                10.244.0.48:8080,10.244.0.47:8080,10.244.0.46:8080
Session Affinity:         None
Internal Traffic Policy:  Cluster
Events:                   <none>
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

- EndpointSlice adları Service adından tahmin edilemez (provada `web-wzdfn`); bu yüzden `kubernetes.io/service-name=web` label'ıyla süzülür.
- `jsonpath` içindeki `{range ...}{...}{"\n"}{end}` bir listenin her öğesi için bir satır basar. İlk liste Pod IP'leri, ikincisi endpoint adresleri.
- `diff <(komut1) <(komut2)` iki komutun çıktısını dosya gibi karşılaştırır (bash "process substitution"); fark yoksa çıkış kodu 0'dır ve `&&` sağdaki mesajı basar. Satır sonundaki `\` komutun bir sonraki satırda sürdüğünü gösterir.

Beklenen: `Endpoint listesi Pod IP'leriyle eslesiyor`. Provadaki ilk komutun çıktısı:

```text
NAME        ADDRESSTYPE   PORTS   ENDPOINTS                             AGE
web-wzdfn   IPv4          8080    10.244.0.48,10.244.0.47,10.244.0.46   0s
```

### Adım 3 — Cluster içinden erişim ve DNS

```bash
sleep 5
kubectl exec client -- curl -s http://web; echo
for i in 1 2 3 4 5 6; do kubectl exec client -- curl -s http://web; echo; done
```

> **Not — neden `sleep 5`?** Service'i oluşturduğunuzda API sunucusu onu hemen kaydeder, ama trafiği Pod'lara yönlendiren kuralları her node'da kube-proxy yazar ve bu birkaç saniye sürer. 2026-12-08 provasında (kube-proxy `nftables` kipi) Service oluşturulduktan sonra trafik ölçümlerde 0,4–1,2 saniye sonra aktı; Pod'ların aynı anda oluşturulup silindiği yoğun anlarda ise birkaç saniye boyunca art arda `command terminated with exit code 7` (bağlanılamadı) alındı. `sleep 5` bu gecikmeyi bekler. Bu hatayı Service'i oluşturduktan veya değiştirdikten hemen sonra görürseniz birkaç saniye bekleyip komutu tekrarlayın; sürüyorsa Adım 5'teki `targetPort` hatasına bakın.

**Açıklama:** `client` Pod'u içinden `http://web` adresine istek atarsınız: kısa ad `web`, aynı namespace'teki Service'e çözülür, port belirtilmediği için HTTP'nin 80'i kullanılır ve Service bunu Pod'ların 8080'ine iletir. Döngü altı istek gönderir; her yanıt, isteği karşılayan Pod'un adıdır.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; ilk satır tek istek, sonraki altı satır döngü):**

```text
web-6ff875d54c-6dc9r
web-6ff875d54c-m8ft2
web-6ff875d54c-m8ft2
web-6ff875d54c-m8ft2
web-6ff875d54c-m8ft2
web-6ff875d54c-6dc9r
web-6ff875d54c-vvbgr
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

- Pod'un `/etc/resolv.conf` dosyasındaki `nameserver` cluster DNS'inin (CoreDNS) ClusterIP'sidir; `search` satırının ilk üç öğesi (`lab04.svc.cluster.local svc.cluster.local cluster.local`) kısa adların neden çalıştığını açıklar: `web` yazdığınızda çözümleyici sırayla `web.lab04.svc.cluster.local`'ı dener (M02, arama alanları).
- `dig +short AD` yalnızca cevaptaki IP'yi yazar; Adım 2'deki Service IP'siyle aynı olmalıdır.
- Son komut CoreDNS'in Service'ini gösterir; tarihsel nedenlerle adı `kube-dns`'tir.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; ana makineden gelen arama alanları maskelendi):**

```text
search lab04.svc.cluster.local svc.cluster.local cluster.local dns.podman ZONE.c.PROJE.internal c.PROJE.internal google.internal
nameserver 10.96.0.10
options ndots:5
10.96.164.236
web-6ff875d54c-clvb5
NAME       TYPE        CLUSTER-IP   EXTERNAL-IP   PORT(S)                  AGE
kube-dns   ClusterIP   10.96.0.10   <none>        53/UDP,53/TCP,9153/TCP   19m
```

`search` satırının sonundaki alanlar cluster'dan değil, ana makineden gelir: `dns.podman` Podman ağının, `...internal` alanları GCP VM'inin arama alanlarıdır (CoreDNS ana makinenin `resolv.conf` ayarını Pod'lara ekler). Kendi makinenizde bu kısım farklı olur veya hiç olmaz.

> **Uyarı:** GCP VM'inde bu `search` satırı Google Cloud proje kimliğinizi içerir. Bu çıktıyı ekran görüntüsü, sohbet kanalı veya `evidence/` dosyasına koyarken o kısmı maskeleyin.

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

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
NAME                   READY   STATUS    RESTARTS   AGE   LABELS
client                 1/1     Running   0          10s   app=client
web-6ff875d54c-56wzz   1/1     Running   0          3s    app=web,pod-template-hash=6ff875d54c
web-6ff875d54c-9mnjc   1/1     Running   0          10s   app=debug,pod-template-hash=6ff875d54c
web-6ff875d54c-cfpb2   1/1     Running   0          10s   app=web,pod-template-hash=6ff875d54c
web-6ff875d54c-clvb5   1/1     Running   0          10s   app=web,pod-template-hash=6ff875d54c
```

**İki şey birden oldu:**

1. **ReplicaSet** de Pod'ları label'la sayar. `app=web` label'lı Pod sayısı 2'ye düştü; istenen 3 olduğu için **yeni bir Pod** (`...-56wzz`) oluşturdu. Etiketi değişen Pod artık hiçbir denetleyiciye ait değil, "yetim" kaldı.
2. **Service** de selector'ına uymayan Pod'a trafik göndermez:

```bash
kubectl describe service web | grep Endpoints
kubectl get pod "$VICTIM" -o jsonpath='{.status.podIP}{"\n"}'
for i in $(seq 1 10); do kubectl exec client -- curl -s http://web; echo; done | sort | uniq -c
```

**Açıklama:** İlk iki komutla etiketi değişen Pod'un IP'sinin endpoint listesinde **olmadığını** doğrulayın. Son komut 10 istek atar; `sort | uniq -c` aynı yanıtları sayar (M01 5.10). `$VICTIM` adı listede görünmemelidir.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
Endpoints:                10.244.0.48:8080,10.244.0.46:8080,10.244.0.49:8080
10.244.0.47
      6 web-6ff875d54c-cfpb2
      4 web-6ff875d54c-clvb5
```

10 isteğin hepsi iki eski Pod'a gitti; bu küçük örnekte yeni Pod (`10.244.0.49`) hiç seçilmedi. Dağıtım rastgeledir; birkaç kez tekrarlarsanız üç Pod'un da yanıt verdiğini görürsünüz. Önemli olan `$VICTIM` (`...-9mnjc`, `10.244.0.47`) adının listede olmamasıdır.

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

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
service/web configured
TargetPort:               9090/TCP
Endpoints:                10.244.0.49:9090,10.244.0.46:9090,10.244.0.48:9090
curl: (7) Failed to connect to web port 80 after 0 ms: Could not connect to server
command terminated with exit code 7
```

**Yorum:** Service var, DNS çalışıyor, endpoint'ler **var** (selector doğru) ama hepsi `:9090`'u gösteriyor; Pod'larda bu portu dinleyen bir süreç yok, bağlantı reddediliyor. "Endpoint var ama bağlantı reddediliyor" belirtisi neredeyse her zaman `targetPort` hatasıdır (ders notu bölüm 11). Düzeltin:

```bash
sed -i 's/targetPort: 9090/targetPort: 8080/' web-svc.yaml
kubectl apply -f web-svc.yaml
sleep 5
kubectl exec client -- curl -s http://web; echo
```

Beklenen: bir `web-...` Pod adı. (`sleep 5`, Adım 3'teki Not'ta anlatılan kube-proxy gecikmesi içindir; provada `sleep` olmadan düzeltmeden hemen sonraki istek bir kez `exit code 7` ile başarısız oldu.)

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
sleep 5
curl -s http://localhost:30080; echo
```

**Açıklama:**

- `type: NodePort` Service'e ClusterIP'ye ek olarak her node'da bir port açar. `nodePort: 30080` bu portu sabitler (yazılmazsa 30000–32767 aralığından rastgele seçilir). Aynı `nodePort` iki Service'te kullanılamaz.
- Son komutu **ana makinenizde** (Pod içinde değil) çalıştırırsınız. Yol şudur: `localhost:30080` → (`kind` yapılandırmasındaki `extraPortMappings`) → node container'ının 30080'i → NodePort kuralı → bir `web` Pod'unun 8080'i.

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
service/web-nodeport created
NAME           TYPE       CLUSTER-IP    EXTERNAL-IP   PORT(S)        AGE
web-nodeport   NodePort   10.96.54.78   <none>        80:30080/TCP   0s
web-6ff875d54c-m8ft2
```

`PORT(S)` sütunundaki `80:30080/TCP` "Service portu 80, node portu 30080" demektir.

> **Not — `localhost` ve IPv6:** Port eşlemesi yalnızca `127.0.0.1` (IPv4) adresinde dinler. RHEL 10'da `localhost` önce IPv6 adresine (`::1`) çözülür; provada `curl -v` çıktısı `connect to ::1 port 30080 ... failed: Connection refused` ardından `Connected to localhost (127.0.0.1) port 30080` gösterdi: `curl` IPv6 reddedilince IPv4'ü denedi ve istek başarılı oldu. (M03'teki `podman run -p` durumundan farkı budur: orada IPv6 bağlantısı kabul edilip sonra koptuğu için `curl` çıkış kodu 56 ile başarısız oluyordu.) `sleep 5` olmadan, NodePort kuralı henüz yazılmamışken yapılan ilk istek provada çıkış kodu 56 ile başarısız oldu; birkaç saniye sonra tekrarlayınca düzeldi. Takılırsanız `curl -s http://127.0.0.1:30080` deneyin.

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

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08; son komut):**

```text
NAME     TYPE           CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
web-lb   LoadBalancer   10.96.163.243   <pending>     80:30648/TCP   15s
```

**Yorum:** `EXTERNAL-IP` `<pending>` kalır, çünkü cluster'da harici IP verecek bir bulut sağlayıcısı (veya `cloud-provider-kind` gibi bir yerel karşılığı) yoktur. Yine de Service işe yarar: LoadBalancer bir NodePort'u (burada rastgele `30648`) ve bir ClusterIP'yi de içerir. Bulutta (ör. GKE, EKS) aynı manifest gerçek bir yük dengeleyici ve **ücretli** bir kaynak oluşturur.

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
| `curl: (7) ... Could not connect to server` ama endpoint'ler var | `targetPort` yanlış; ya da Service yeni oluşturuldu/değişti ve kube-proxy kuralları henüz yazmadı | Birkaç saniye bekleyip tekrarlayın (Adım 3 Not); sürüyorsa Adım 5 |
| Ana makineden `curl localhost:30080` bağlanamıyor | Cluster port eşlemesi olmadan oluşturuldu veya `nodePort` 30080 değil | `podman port m04-control-plane`; `kubectl get svc web-nodeport`; gerekirse cluster'ı LAB-04-01 yapılandırmasıyla yeniden oluşturun |
| `spec.ports[0].nodePort: Invalid value: 30080: provided port is already allocated` | 30080'i başka bir Service kullanıyor | `kubectl get svc -A \| grep 30080`; diğerini silin |
| `spec.ports[0].nodePort: Invalid value: 8080: provided port is not in the valid range. The range of valid ports is 30000-32767` | `nodePort` 30000–32767 dışında | Aralık içinde bir değer seçin veya alanı silin |
| `error: unable to upgrade connection: container not found ("client")` | `client` Pod'u henüz hazır değil | `kubectl wait --for=condition=Ready pod/client` |
| `Warning: v1 Endpoints is deprecated in v1.33+; use discovery.k8s.io/v1 EndpointSlice` | `kubectl get endpoints` kullanıldı | Uyarıdır; `kubectl get endpointslices -l kubernetes.io/service-name=web` kullanın |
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

Beklenen: `No resources found in lab04 namespace.` `web` Pod'ları yaklaşık 30 saniye `Terminating` görünür (agnhost `serve-hostname` `SIGTERM`'e tepki vermez); `client` Pod'u ise hemen kapanır. 30 saniye sonra `kubectl get all` komutunu tekrarlayın.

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
- **Sınıfa sorular:** "Service bir Pod mu? Service IP'sine `ping` atabilir misiniz?" (ClusterIP sanal bir IP'dir; arkasında bir arayüz yoktur, `ping` yanıt almaz. Provada `kubectl exec client -- ping -c 2 -W 2 SERVİS_IP` → `100% packet loss`.) "Pod IP'si yerine neden Service adı?"
- **Takılma noktaları:** Service oluşturduktan hemen sonra gelen `exit code 7` (kube-proxy gecikmesi; provada gözlendi, Adım 3 Not); `port`/`targetPort` karışıklığı; `curl`'ü ana makinede mi Pod'da mı çalıştırdığını karıştırmak; macOS/Windows'ta NodePort erişimi (Podman machine katmanı); `diff <(...)` sözdizimi (bash gerektirir, `sh`'de çalışmaz).
- **ENV-00/01 öğrencileri:** Adım 6–7'yi gözlemci olarak izlerler; Route karşılığını M07'de yapacaklarını söyleyin.
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3 GCP VM, rootless Podman 6.1.4, `kind` v0.33.0, kube-proxy `nftables` |
| Ürün sürümleri | Kubernetes v1.37.0 (`kind` v0.33.0), `kubectl` v1.37.3, agnhost 2.68.0 |
| Kanıt | Gerçek çıktılar lab metnindeki "Gerçek çıktı" bloklarında; prova özeti: [`evidence/README.md`](../evidence/README.md) (ayrı `evidence/LAB-04-04.md` dosyası yok) |
| Açık engeller | macOS/Windows'ta `localhost:30080` erişimi; Sandbox'ta NodePort ve LoadBalancer davranışı — doğrulanmalı |

## Kaynaklar

- Service (türler, `port`/`targetPort`, NodePort aralığı): <https://kubernetes.io/docs/concepts/services-networking/service/> (2026-12-07)
- Service ve Pod'lar için DNS: <https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/> (2026-12-07)
- EndpointSlice: <https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/> (2026-12-07)
- `Endpoints` API'sinin kullanımdan kaldırılması (EndpointSlice'a `kubernetes.io/service-name` ile erişim): <https://kubernetes.io/blog/2025/04/24/endpoints-deprecation/> (2026-12-07)
- Label ve selector: <https://kubernetes.io/docs/concepts/overview/working-with-objects/labels/> (2026-12-07)
- `kind` port eşlemesi ve LoadBalancer: <https://kind.sigs.k8s.io/docs/user/quick-start/>, <https://kind.sigs.k8s.io/docs/user/loadbalancer/> (2026-12-07)
