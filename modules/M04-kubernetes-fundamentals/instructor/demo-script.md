# M04 — Demo Senaryosu: Kendini Onarma, Label ile Trafik ve (İsteğe Bağlı) Ingress

Bu dosya, M04'teki üç eğitmen demosunun adım adım senaryosudur: çalıştırılacak komut, ekranda gösterilecek şey ve o sırada söylenecek söz. Demo A S3'te (README 5.9), Demo B S4'te (README 5.10), isteğe bağlı Demo C S8'de (README 5.11) yapılır.

| | |
|---|---|
| **Süre** | Demo A ~8 dk · Demo B ~8 dk · Demo C (isteğe bağlı) ~10 dk |
| **Ortam** | Eğitmenin `kind` cluster'ı (`m04`, LAB-04-01 yapılandırması), tercihen öğrencilerle aynı tür makine (GCP RHEL 10 VM, rootless Podman) |
| **Yetki** | Kendi cluster'ınızda cluster-admin (namespace oluşturma; Demo C'de node label'ı). Demo C ayrıca ana makinede `cloud-provider-kind` programını ister. |
| **Namespace** | `m04-demo` (öğrencilerin `lab04`'üyle karışmaz) |
| **Hazırlık** | Bkz. "Demodan önce" |
| **Durum** | DOCUMENTED (prova edilmedi) |

---

## Demodan önce (ders başlamadan)

- [ ] Terminal yazı boyutunu büyütün; kişisel bildirimleri kapatın. İki terminali yan yana açın (`tmux` veya iki pencere): **T1** izleme, **T2** komut.
- [ ] Doğru cluster'da olduğunuzu ve cluster'ın sağlıklı olduğunu kontrol edin:

```bash
kubectl config current-context
kubectl get nodes
kubectl get ns m04-demo
kubectl get ingressclass
```

  Beklenen: `kind-m04`; node `Ready`; `m04-demo` için `NotFound` (temiz başlangıç); `kubectl get ingressclass` için `No resources found` (önceki Demo C'den kalıntı yok). Kalıntı varsa "Demodan sonra temizlik" bölümünü uygulayın.

- [ ] Demo namespace'ini oluşturun ve iki terminalde de varsayılan yapın:

```bash
kubectl create namespace m04-demo
kubectl config set-context --current --namespace=m04-demo
```

  **Açıklama:** Context'in varsayılan namespace'i kubeconfig dosyasında tutulduğu için iki terminal de aynı ayarı görür. Demo sonunda `default`'a geri alınır.

- [ ] Demo dosyalarını önceden yazın (derste yazmayın; zaman alır):

```bash
mkdir -p ~/m04-demo && cd ~/m04-demo
cat > web.yaml <<'EOF'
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
spec:
  selector:
    app: web
  ports:
  - name: http
    port: 80
    targetPort: 8080
EOF
cat > web-ingress.yaml <<'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: web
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
ls
```

  **Açıklama:** `web.yaml` LAB-04-03/04'teki Deployment'ın aynısıdır. `web-svc.yaml`'da bilerek `metadata.labels` yok: Demo B'de `sed` ile yalnızca selector satırını değiştireceğiz ve aynı metnin iki yerde geçmemesi gerekiyor. `web-ingress.yaml` LAB-04-08 Adım 6'daki Ingress'tir (yalnızca Demo C).

- [ ] agnhost image'ı cluster'da hazır olsun (ilk çekme demo sırasında bekletmesin):

```bash
kubectl run warmup --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
kubectl wait --for=condition=Ready pod/warmup --timeout=120s
kubectl delete pod warmup
```

- [ ] Demo C yapılacaksa: `cloud-provider-kind` v0.12.0 ana makinede kurulu (LAB-04-08 Adım 7a) ve bir gün önce provası yapılmış olsun. Provada çalışmadıysa Demo C'yi atlayın.
- [ ] Projeksiyona yansıtmayacağınız şeyler: `cat ~/.kube/config`, Sandbox token'ı, GCP proje kimliği ve harici IP.

---

## Demo A — Kendini onarma (~8 dk, S3)

### A0 — Soruyu sorun (30 sn)

**Söyleyin:** "LAB-04-02'de bir Pod sildik ve geri gelmedi. Şimdi aynı uygulamayı bir Deployment ile, üç kopya olarak çalıştıracağız ve Pod'ları bilerek öldüreceğiz."

### A1 — Dağıtın ve zinciri gösterin (1,5 dk)

T2:

```bash
cd ~/m04-demo
kubectl apply -f web.yaml
kubectl rollout status deployment/web
kubectl get deploy,rs,pods -l app=web
```

**Gösterin:** Üç satır grubu: Deployment `3/3`, bir ReplicaSet (`web-<hash>`), üç Pod (`web-<hash>-<ek>`). Adları parmakla takip edin.

**Söyleyin:** "Ben yalnızca Deployment'ı yazdım. ReplicaSet'i Deployment denetleyicisi, Pod'ları ReplicaSet denetleyicisi oluşturdu. Adlar bu zinciri ele veriyor."

### A2 — Bir Pod'u silin (2 dk)

T1:

```bash
kubectl get pods -l app=web -w
```

T2:

```bash
kubectl delete pod "$(kubectl get pods -l app=web -o jsonpath='{.items[0].metadata.name}')"
```

**Gösterin (T1):** Silinen Pod'un `Terminating` satırı ve hemen ardından yeni adlı bir Pod'un `Pending` → `ContainerCreating` → `Running` satırları.

**Sınıfa sorun:** "Yeni Pod'u kim oluşturdu? Kubelet mi, zamanlayıcı mı, ReplicaSet denetleyicisi mi?" (Beklenen: oluşturan ReplicaSet denetleyicisi; node'u zamanlayıcı seçti; container'ı kubelet başlattı.)

**Söyleyin:** "Kimse 'yeniden başlat' demedi. Denetleyici 'istenen 3, gerçek 2' farkını gördü ve kapattı. Kendini onarma ayrı bir özellik değil, uzlaştırma döngüsünün kendisi."

### A3 — İki Pod birden (1 dk)

T2:

```bash
kubectl delete pod $(kubectl get pods -l app=web -o jsonpath='{.items[0].metadata.name} {.items[1].metadata.name}')
```

**Gösterin (T1):** İki yeni Pod aynı anda geliyor. **Söyleyin:** "Kaç tane silerseniz silin, sayı 3'e döner."

### A4 — Buyurgan ölçekleme, bildirimsel geri dönüş (2 dk)

T2:

```bash
kubectl scale deployment web --replicas=5
kubectl get deployment web
```

**Gösterin (T1):** İki yeni Pod. **Sınıfa sorun:** "Şimdi dosyayı değiştirmeden `apply` edersem kaç Pod kalır?" Yanıtları alın.

```bash
kubectl apply -f web.yaml
kubectl get deployment web
```

**Gösterin (T1):** İki Pod `Terminating`; Deployment `3/3`.

**Söyleyin:** "Dosyada 3 yazıyor; doğruluk kaynağı dosya. `scale` deneme içindir; kalıcı değişiklik dosyada yapılır ve Git'e girer. M29'da bunun adı GitOps olacak."

### A5 — (İsteğe bağlı) ReplicaSet'i silin (1 dk)

T2:

```bash
kubectl delete rs -l app=web
kubectl get rs -l app=web
```

**Gösterin:** ReplicaSet ve üç Pod siliniyor; birkaç saniye içinde **aynı adlı** yeni bir ReplicaSet ve üç yeni Pod geliyor.

**Söyleyin:** "Bir üst katman da uzlaştırıyor: Deployment denetleyicisi ReplicaSet'inin eksik olduğunu gördü ve aynı şablondan yeniden oluşturdu. Ad aynı, çünkü ad şablonun özetinden geliyor."

T1'deki izlemeyi `Ctrl+C` ile durdurun. Deployment'ı Demo B için bırakın.

---

## Demo B — Label ve selector bozulunca trafik (~8 dk, S4)

### B1 — Service ve test istemcisi (1 dk)

T2:

```bash
kubectl apply -f web-svc.yaml
kubectl run client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
kubectl wait --for=condition=Ready pod/client --timeout=60s
kubectl describe service web | grep -E 'Selector|Endpoints'
```

**Gösterin:** `Selector: app=web` ve üç Pod IP'si içeren `Endpoints` satırı. **Söyleyin:** "Service Pod'ları adla değil, label'la buluyor. `client` Pod'u içinde `curl` olan bir test makinesi."

### B2 — Sürekli trafik başlatın (1 dk)

T1:

```bash
while true; do kubectl exec client -- curl -s -m 2 http://web; echo; sleep 1; done
```

**Açıklama (söyleyin):** "Her saniye Service adıyla bir istek atıyoruz; yanıt, isteği karşılayan Pod'un adı. `-m 2` yanıt gelmezse 2 saniyede vazgeçer, döngü takılmaz."

**Gösterin:** Üç farklı Pod adı karışık sırayla akıyor.

### B3 — Bir Pod'un label'ını değiştirin (2 dk)

T2:

```bash
VICTIM=$(kubectl get pods -l app=web -o jsonpath='{.items[0].metadata.name}')
echo "$VICTIM"
kubectl label pod "$VICTIM" app=debug --overwrite
kubectl get pods --show-labels
```

**Gösterin:** T1'de `$VICTIM` adının akıştan kaybolması; T2'de `app=debug` label'lı Pod ve yeni açılmış dördüncü Pod (`AGE` birkaç saniye).

**Söyleyin:** "İki şey birden oldu. Service bu Pod'a trafik göndermeyi bıraktı, çünkü selector'a uymuyor. ReplicaSet de onu artık kendi Pod'u saymıyor; sayı 2'ye düştü ve yenisini açtı. Hata ayıklamada bu bilerek yapılır: sorunlu Pod'u silmeden trafikten ayırırsınız."

**Sınıfa sorun:** "Bu Pod'un sahibi şimdi kim?" (Beklenen: hiç kimse; ReplicaSet onu bıraktı. Deployment silinse bile bu Pod silinmez.)

### B4 — Service selector'ını bozun (2 dk)

T2:

```bash
sed -i 's/^    app: web$/    app: webb/' web-svc.yaml
grep -A1 'selector:' web-svc.yaml
kubectl apply -f web-svc.yaml
kubectl describe service web | grep -E 'Selector|Endpoints'
```

**Açıklama (söyleyin):** "Bir harflik yazım hatası: `webb`. Değişikliği dosyada yapıp `apply` ediyoruz; LAB-04-09'da da böyle çalışacaksınız." (macOS'taki bir demo makinesinde `sed -i ''` gerekir.)

**Gösterin:** T1'deki akışın durması: boş satırlar ve `command terminated with exit code 7`; T2'de `Endpoints: <none>` (veya boş).

**Söyleyin:** "Service var, DNS çalışıyor, Pod'lar sağlıklı; ama Service'in arkasında kimse yok. 'Service çalışmıyor' şikâyetinde ilk bakacağınız satır `Endpoints`."

### B5 — Düzeltin ve yetim Pod'u silin (1,5 dk)

T2:

```bash
sed -i 's/^    app: webb$/    app: web/' web-svc.yaml
kubectl apply -f web-svc.yaml
kubectl delete pod "$VICTIM"
```

**Gösterin:** T1'de trafiğin geri gelmesi. Ardından T1'deki döngüyü `Ctrl+C` ile durdurun.

**Sınıfa sorun (kapanış):** "Endpoint'ler dolu ama bağlantı reddediliyor olsaydı neye bakardınız?" (Beklenen: `targetPort`; LAB-04-04 Adım 5'te göreceğiz.)

Demo C yapılmayacaksa "Demodan sonra temizlik" bölümüne geçin.

---

## Demo C (isteğe bağlı) — cloud-provider-kind ile Ingress (~10 dk, S8)

**Ne zaman:** LAB-04-08 Adım 6'dan (boş `ADDRESS`) sonra. LAB-04-08 Adım 7 öğrencilere yaptırılmaz; bu demo onun yerine geçer. Program kendi belgesinde "alfa" olarak tanımlanır ve rootless Podman ile bu kursta henüz denenmedi; bir adım takılırsa demoyu kesin ve LAB-04-08 Adım 9'u OpenShift Local'da gösterin.

**Önkoşul:** Demo A ve B'deki `web` Deployment'ı ve `web` Service'i `m04-demo`'da çalışıyor (silindiyse `kubectl apply -f web.yaml -f web-svc.yaml`).

### C1 — Denetleyici yokken Ingress (1,5 dk)

T2:

```bash
kubectl apply -f web-ingress.yaml
kubectl get ingress web
kubectl get ingressclass
```

**Gösterin:** `ADDRESS` boş, `CLASS <none>`, IngressClass yok. **Söyleyin:** "Ingress bir kural listesi. API sunucusu onu kabul etti, ama kuralları okuyup trafiği taşıyacak bir program yok."

### C2 — Hazırlık ve programı başlatma (2 dk)

T2:

```bash
kubectl label node m04-control-plane node.kubernetes.io/exclude-from-external-load-balancers-
```

**Açıklama (söyleyin):** "Kubernetes control plane node'larını dış yük dengeleyicilerin dışında tutar. Tek node'lu cluster'da iş yükleri de burada çalıştığı için bu label'ı geçici olarak kaldırıyoruz; temizlikte geri koyacağız."

T1:

```bash
export KIND_EXPERIMENTAL_PROVIDER=podman
cloud-provider-kind --enable-lb-port-mapping
```

**Gösterin:** Programın cluster'ı bulduğunu söyleyen satırlar. T1'i açık bırakın.

### C3 — Programın cluster'a ekledikleri (2,5 dk)

T2:

```bash
kubectl get ingress web
kubectl get ingressclass
kubectl get gatewayclass
kubectl get gateway,httproute
```

**Gösterin:** `ADDRESS` dolmuş; `cloud-provider-kind` IngressClass'ı ve GatewayClass'ı; `kind-ingress-gateway` Gateway'i; Ingress'ten üretilmiş bir HTTPRoute.

**Söyleyin:** "Bu program Ingress'i kendisi işlemiyor; onu daha yeni Gateway API nesnelerine çeviriyor. Gateway API'yi M14'te göreceksiniz. Dikkat: bu nesnelerin bir kısmı program durduğunda da cluster'da kalıyor; temizlikte sileceğiz."

### C4 — Host adına göre istek (2 dk)

T2:

```bash
podman ps --filter name=kindccm --format 'table {{.Names}}\t{{.Ports}}'
INGRESS_PORT=$(podman ps --filter name=kindccm --format '{{.Ports}}' | grep -o '[0-9]*->80/tcp' | head -n 1 | cut -d- -f1)
echo "$INGRESS_PORT"
curl -s -H 'Host: web.m04.test' "http://localhost:${INGRESS_PORT}/"; echo
curl -s -o /dev/null -w '%{http_code}\n' -H 'Host: baska.m04.test' "http://localhost:${INGRESS_PORT}/"
```

**Açıklama (söyleyin):** "Program her Ingress için bir proxy container'ı açtı ve 80 portunu ana makinede rastgele bir porta yayımladı. `grep -o` o port numarasını ayıklıyor." (Port ayıklama satırı `podman ps` çıktı biçimine dayanır; doğrulanmalı. Çalışmazsa portu tablodan okuyup elle yazın.)

**Gösterin:** İlk `curl` bir `web-...` Pod adı döndürür; ikinci istek kurala uymayan host için `404` (doğrulanmalı).

**Söyleyin:** "Aynı IP, aynı port; hangi uygulamaya gideceğine `Host` başlığı karar veriyor. M02'deki `Host` başlığı ve M07'deki OpenShift `Route` aynı fikir."

### C5 — Programı durdurun (30 sn)

T1: `Ctrl+C`.

**Söyleyin:** "OpenShift'te bu denetleyiciyi kurmanız gerekmez: router hazır gelir ve bir Ingress oluşturduğunuzda ondan otomatik bir Route üretir." Ardından "Demodan sonra temizlik" bölümünü **hemen** uygulayın (mola sırasında da olabilir).

---

## Bir şey ters giderse (yedek plan)

| Sorun | Ne yapın |
|---|---|
| `kubectl` → `connection refused` | Node container'ı durmuş: `podman start m04-control-plane`, 1–2 dk bekleyip `kubectl get nodes`. Gelmezse demoyu README 5.3 diyagramı ve LAB-04-03 Adım 3'teki örnek çıktı üzerinden anlatın. |
| T1'deki `-w` hiçbir şey göstermiyor | T1'in varsayılan namespace'i farklı: `kubectl config view --minify -o jsonpath='{..namespace}'`; gerekirse `-n m04-demo` ekleyin. |
| Yeni Pod'lar `ContainerCreating`'de uzun bekliyor | Image cluster'da yok; "Demodan önce"deki `warmup` adımı atlanmış. Beklerken uzlaştırma döngüsünü anlatın. |
| B2 döngüsü takılıyor | `-m 2` yazıldığından emin olun; `Ctrl+C` ile durdurup yeniden başlatın. |
| B4'te `sed` hiçbir şeyi değiştirmedi | Dosyada girinti farklı: `grep -n 'app:' web-svc.yaml`; satırı editörle değiştirin. |
| C2'de program `no nodes found` veya Podman'a bağlanamıyor | `KIND_EXPERIMENTAL_PROVIDER=podman` T1'de ayarlı mı; `kind get clusters` çalışıyor mu? Değilse Demo C'yi kesin, node label'ını geri koyun, LAB-04-08 Adım 9'u OpenShift Local'da gösterin. |
| C3'te `ADDRESS` dolmuyor | 30 saniye bekleyin; T1'deki program çıktısını okuyun. Dolmazsa Demo C'yi kesip temizliği yapın. |
| C4'te `curl` bağlanamıyor | `podman ps --filter name=kindccm` çıktısındaki `->80/tcp` portunu elle yazın; `Host` başlığını kontrol edin. |
| Temizlikte `m04-demo` namespace'i `Terminating`'de kalıyor | Gateway'de bir sonlandırıcı (finalizer) olabilir: `kubectl get gateway -n m04-demo -o jsonpath='{.items[*].metadata.finalizers}'`. Varsa programı yeniden başlatıp Gateway'i program çalışırken silin, sonra programı durdurun (doğrulanmalı). |

---

## Demodan sonra temizlik

Program (cloud-provider-kind) **durdurulmuş** olmalı; çalışırken silinen nesneleri yeniden oluşturur.

> **Uyarı (yıkıcı işlem):** Aşağıdaki komutlar `m04-demo` namespace'ini ve içindeki her şeyi siler. Önce context'i kontrol edin; çıktı `kind-m04` değilse durun.

```bash
kubectl config current-context
kubectl delete namespace m04-demo
kubectl config set-context --current --namespace=default
kubectl delete ingressclass cloud-provider-kind --ignore-not-found
kubectl delete gatewayclass cloud-provider-kind --ignore-not-found
kubectl label node m04-control-plane node.kubernetes.io/exclude-from-external-load-balancers= --overwrite
podman ps -a --filter name=kindccm --format '{{.Names}}'
kubectl get ingressclass
```

**Açıklama:**

- `delete namespace m04-demo` Deployment'ı, Service'i, `client` Pod'unu, Ingress'i ve Demo C'de oluşan `kind-ingress-gateway` Gateway'ini ve HTTPRoute'ları birlikte siler.
- `set-context ... --namespace=default` varsayılan namespace'i geri alır; aksi halde sonraki komutlar silinmiş bir namespace'e bakar.
- IngressClass ve GatewayClass cluster kapsamlıdır; namespace'le gitmezler. `cloud-provider-kind` IngressClass'ı **varsayılan** olarak işaretli olduğu için kalırsa sonraki Ingress'lerin hepsine kendiliğinden yazılır (LAB-04-08 Temizlik uyarısı). Demo C yapılmadıysa bu iki satır yalnızca "not found" geçer.
- `kubectl label ... = --overwrite` node label'ını boş değerle geri koyar; label zaten varsa `--overwrite` hata vermesini önler. `kind`'ın koyduğu özgün değerin boş olduğu varsayılmıştır (doğrulanmalı).
- `podman ps ... kindccm` boş olmalıdır; kalan proxy container'ı varsa `podman rm -f AD`.
- Son komut `No resources found` yazmalıdır.

Gateway API CRD'leri cluster'da kalır; M14'e kadar zararsızdır. Kaldırmak isterseniz LAB-04-08 Temizlik'teki CRD komutlarını ve uyarısını uygulayın. Demo dosyaları (`~/m04-demo/`) bir sonraki ders için kalabilir.
