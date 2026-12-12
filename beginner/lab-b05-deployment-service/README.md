# B05 — Deployment ve Service

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `ghcr.io/hakanbayraktar/hello-web:v3`, `agnhost:2.68.0` (istemci) | 8080 (cluster içi) |

## Amaç

- `oc create deployment` ile uygulamayı Deployment olarak çalıştırmak ve kendini yenilediğini görmek.
- `oc expose` ile Service açmak; EndpointSlice'tan arkasındaki Pod'ları okumak.
- Cluster içinden Service adıyla erişmek ve ölçekleyince uç noktaların değiştiğini izlemek.

## Ön Koşullar

- B04 tamamlanmış olmalı (Pod, `oc exec`, `oc logs`).
- OpenShift Local'da komutları VM'de çalıştırın; Developer Sandbox'ta kendi terminalinizden.

## Mimari ve Çalışma Modeli

Deployment istenen Pod sayısını tutar; bir Pod silinirse yenisini açar. Pod IP'leri her yeni Pod'da değişir; Service önüne sabit bir ad ve IP koyar. Service, etiket seçicisine (selector) uyan ve hazır olan Pod'ların IP'lerini EndpointSlice nesnesinde tutar; trafik bu listeye dağıtılır.

```mermaid
flowchart LR
    C["Pod client"] -->|"http://web:8080"| S["Service web<br/>ClusterIP"]
    S -.-> E["EndpointSlice<br/>Pod IP'leri"]
    S --> P1[Pod] & P2[Pod] & P3[Pod]
    D["Deployment web"] --> RS["ReplicaSet"] --> P1 & P2 & P3
```

## Adım Adım Uygulama Rehberi

### 1. Proje

```bash
cd ~/openshift/beginner/lab-b05-deployment-service
```

```bash
oc new-project b05-deploy
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

### 2. Deployment

Önce `oc`'un oluşturacağı nesneyi uygulamadan görün:

```bash
oc create deployment web --image=ghcr.io/hakanbayraktar/hello-web:v3 --port=8080 --dry-run=client -o yaml
```

`--dry-run=client -o yaml` YAML'ı yalnızca ekrana yazar, cluster'a göndermez. `selector.matchLabels` ile Pod şablonundaki `labels` aynıdır: `app: web`. Şimdi gerçekten oluşturun:

```bash
oc create deployment web --image=ghcr.io/hakanbayraktar/hello-web:v3 --port=8080
```

```bash
oc rollout status deployment/web --timeout=120s
```

`successfully rolled out` yazınca hazırdır.

```bash
oc get deployment,replicaset,pods
```

Beklenen:

```text
NAME                  READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/web   1/1     1            1           2s

NAME                             DESIRED   CURRENT   READY   AGE
replicaset.apps/web-5d89f5499b   1         1         1       2s

NAME                       READY   STATUS    RESTARTS   AGE
pod/web-5d89f5499b-ctgpj   1/1     Running   0          2s
```

Pod adı ReplicaSet adıyla başlar, sonuna rastgele bir ek alır.

### 3. Kendini Yenileme

B04'te silinen Pod geri gelmemişti. Burada deneyin:

```bash
oc delete pod -l app=web
```

```bash
oc get pods
```

Farklı adla yeni bir Pod vardır (`web-5d89f5499b-ctgpj` gitti, `web-5d89f5499b-cd57r` geldi). ReplicaSet istenen sayıyı (1) korumak için hemen yenisini açtı.

### 4. Service

```bash
oc expose deployment web --port=8080
```

`oc expose deployment` Deployment'ın etiket seçicisini kullanarak aynı adla bir Service açar.

```bash
oc get service web
```

Beklenen:

```text
NAME   TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)    AGE
web    ClusterIP   10.217.4.191   <none>        8080/TCP   2s
```

`ClusterIP`: yalnızca cluster içinden erişilen sabit bir IP.

```bash
oc get endpointslices -l kubernetes.io/service-name=web
```

Beklenen:

```text
NAME        ADDRESSTYPE   PORTS   ENDPOINTS      AGE
web-9ttr5   IPv4          8080    10.217.1.200   2s
```

EndpointSlice'ı Service oluşturur ve `kubernetes.io/service-name` etiketini koyar; bu yüzden etiketle aranır.

```bash
oc get pods -o wide
```

`ENDPOINTS` adresi Pod'un `IP` sütunuyla aynıdır.

### 5. Cluster İçinden Erişim

Service'i denemek için aynı projede bir istemci Pod açın. `agnhost` içinde `curl` bulunan küçük bir test image'ıdır:

```bash
oc run client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --restart=Never
```

```bash
oc wait --for=condition=Ready pod/client --timeout=120s
```

```bash
oc exec client -- curl -s http://web:8080/
```

Beklenen:

```text
Merhaba
version: v3
host: web-5d89f5499b-cd57r
uid: 1002160000 gid: 0
visits: 1
```

Aynı projede kısa ad (`web`) yeterlidir. Başka bir projeden tam ad kullanılır:

```bash
oc exec client -- curl -s http://web.b05-deploy.svc.cluster.local:8080/
```

Sandbox'ta `b05-deploy` yerine kendi proje adınızı yazın.

### 6. Ölçekleme ve Uç Noktalar

```bash
oc scale deployment/web --replicas=3
```

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc get endpointslices -l kubernetes.io/service-name=web
```

`ENDPOINTS` sütununda artık üç IP vardır. İsteklerin Pod'lara dağıldığını görün:

```bash
for i in 1 2 3 4 5 6; do oc exec client -- curl -s http://web:8080/ | grep host; done
```

Beklenen:

```text
host: web-5d89f5499b-hz667
host: web-5d89f5499b-hz667
host: web-5d89f5499b-hz667
host: web-5d89f5499b-k7zdf
host: web-5d89f5499b-cd57r
host: web-5d89f5499b-k7zdf
```

Dağıtım rastgeledir; sıra ve adlar sizde farklı olur.

Sıfıra indirin:

```bash
oc scale deployment/web --replicas=0
```

```bash
oc get endpointslices -l kubernetes.io/service-name=web
```

`ENDPOINTS` `<unset>` olur: Service duruyor ama arkasında Pod yok.

```bash
oc exec client -- curl -s -m 5 http://web:8080/
```

`command terminated with exit code 7`: `curl` bağlanamadı. Uygulamayı geri getirin:

```bash
oc scale deployment/web --replicas=2
```

```bash
oc rollout status deployment/web --timeout=120s
```

### 7. Etiketler Service'i Nasıl Bağlar?

```bash
oc get service web -o jsonpath='{.spec.selector}{"\n"}'
```

`{"app":"web"}`: Service bu etikete sahip Pod'ları seçer. Bir Pod'dan etiketi kaldırın:

```bash
POD=$(oc get pods -l app=web -o jsonpath='{.items[0].metadata.name}')
echo "$POD"
```

```bash
oc label pod "$POD" app-
```

`app-` etiketi siler.

```bash
oc get pods -L app
```

Beklenen:

```text
NAME                   READY   STATUS    RESTARTS   AGE   APP
client                 1/1     Running   0          14s
web-5d89f5499b-dsrfw   1/1     Running   0          5s    web
web-5d89f5499b-fcgwd   1/1     Running   0          6s
web-5d89f5499b-hpx5d   1/1     Running   0          6s    web
```

`-L app` etiketi sütun olarak gösterir (`client`'ın `app` etiketi zaten yoktur). Etiketsiz Pod hâlâ `Running`; ReplicaSet onu artık kendi Pod'u saymaz ve yerine yeni bir Pod (`dsrfw`) açmıştır.

```bash
oc get endpointslices -l kubernetes.io/service-name=web
```

Yine iki IP vardır; etiketsiz Pod'un IP'si listede yoktur. Sahipsiz kalan Pod'u silin:

```bash
oc delete pod "$POD"
```

### 8. Aynısı Web Console'da

Console'da sol menüden **Workloads → Deployments → web**'i açın (Project: `b05-deploy`). 6. adımdaki gibi 3 kopyaya ölçeklenmiş hâli:

![web Deployment'ı](images/01-console-deployment.png)

1. Pod halkası ve oklar. Yukarı/aşağı ok `oc scale` yapar; halka istenen ve hazır Pod sayısını gösterir.
2. **ReplicaSets** ve **Pods** sekmeleri: Deployment'ın oluşturduğu ReplicaSet ve onun Pod'ları.
3. **Pod selector** `app=web`: Deployment hangi Pod'ların kendisine ait olduğunu bu etiketle bilir.

Sol menüden **Networking → Services → web**'i açın ve **Pods** sekmesine geçin:

![Service'in arkasındaki Pod'lar](images/02-console-service-pods.png)

1. **Pods** sekmesi: Service'in seçicisine (`app=web`) uyan Pod'lar.
2. Üç Pod da listede. 7. adımda bir Pod'un etiketini kaldırdığınızda o Pod bu listeden düşer; EndpointSlice da aynı listeyi tutar.

### 9. Kendiniz Deneyin

1. `web` Deployment'ı için hedef portu yanlış olan (`--target-port=9090`) `web-bad` adlı ikinci bir Service açın. EndpointSlice'ında Pod IP'leri var mı? `client` Pod'undan `web-bad`'e `curl` ne döndürüyor? "Uç nokta var" ile "uygulama yanıt veriyor" neden aynı şey değil? Developer Sandbox'ta temizlikte `web-bad` Service'ini de silin.
2. 7. adımın tersini yapın: `client` Pod'una `app=web` etiketini ekleyin. `web` Service'inin EndpointSlice'ında artık kaç IP var? 6. adımdaki `curl` döngüsünü tekrar çalıştırın; ne görüyorsunuz? ReplicaSet bu yüzden kendi Pod sayısını azalttı mı?
3. `oc delete rs` ile `web`'in ReplicaSet'ini silin. Deployment ne yapıyor? Yeni ReplicaSet'in adının sonundaki ek değişti mi, neden?

## Temizlik

```bash
oc delete project b05-deploy
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete deployment,service web
```

```bash
oc delete pod client
```
