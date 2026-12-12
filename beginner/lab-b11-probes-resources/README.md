# B11 — Probe ve Kaynak İstekleri/Limitleri

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `ghcr.io/hakanbayraktar/hello-web:v3` | Yok |

## Amaç

- Kaynak isteği (request) ve limitini (limit) tanımlamak, QoS sınıfını okumak.
- Startup, readiness ve liveness probe'larını eklemek ve bozulduklarında farkı görmek.
- Bellek limiti aşılınca `OOMKilled` belirtisini tanımak.

## Ön Koşullar

- B05 ve B07 tamamlanmış olmalı (Deployment, rollout, geri alma).
- OpenShift Local'da komutları VM'de çalıştırın; Developer Sandbox'ta kendi terminalinizden.

## Mimari ve Çalışma Modeli

Request, zamanlayıcının (scheduler) Pod'u yerleştirirken ayırdığı paydır; limit, container'ın aşamayacağı tavandır. CPU limiti aşılırsa süreç yavaşlatılır, bellek limiti aşılırsa öldürülür. Kubelet probe'larla container'ı yoklar: startup açılışı bekler, readiness trafiğe alınıp alınmayacağına, liveness yeniden başlatılıp başlatılmayacağına karar verir.

```mermaid
flowchart LR
    K["kubelet"] -->|startup| C["container web"]
    K -->|readiness| C
    K -->|liveness| C
    C -->|readiness başarısız| E["Service uç noktasından çıkar"]
    C -->|liveness başarısız| RS["container yeniden başlar"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje ve Uygulama

```bash
cd ~/openshift/beginner/lab-b11-probes-resources
```

```bash
oc new-project b11-probes
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

```bash
cat starter/deployment.yaml
```

İki kopya; probe ve `resources` alanı yok.

```bash
oc apply -f starter/deployment.yaml
```

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc get pods -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass
```

`custom-columns` istediğiniz alanları sütun olarak yazar. `QOS` `BestEffort`: request ve limit yok, node'da bellek daralınca ilk bu Pod'lar öldürülür. Projede varsayılan değer yazan bir LimitRange varsa (Developer Sandbox'ta olabilir; `oc get limitrange` ile bakın) `Burstable` görürsünüz.

### 2. Request ve Limit

```bash
oc set resources deployment/web --requests=cpu=50m,memory=64Mi --limits=memory=128Mi
```

- `cpu=50m`: 50 milicore, yani bir çekirdeğin yüzde beşi.
- `memory=64Mi` istek, `128Mi` tavan. CPU limiti bilerek verilmedi; boşta CPU varsa uygulama kullanabilir.

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc get pods -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass
```

`Burstable`: request var ama limitle eşit değil. Request ve limit her kaynak için eşit olsaydı `Guaranteed` olurdu.

### 3. Üç Probe

```bash
oc set probe deployment/web --startup --get-url=http://:8080/healthz --period-seconds=2 --failure-threshold=30
```

Startup: açılış için 2 saniye arayla 30 deneme (60 saniye) hakkı. Başarılı olana kadar diğer probe'lar çalışmaz.

```bash
oc set probe deployment/web --readiness --get-url=http://:8080/healthz --period-seconds=5
```

Readiness: her 5 saniyede bir; başarısızsa Pod trafik almaz.

```bash
oc set probe deployment/web --liveness --get-url=http://:8080/healthz --period-seconds=10 --failure-threshold=3
```

Liveness: her 10 saniyede bir; üst üste 3 başarısızlıkta container yeniden başlatılır.

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc describe deployment web | grep -E 'Startup|Liveness|Readiness'
```

Beklenen:

```text
    Liveness:     http-get http://:8080/healthz delay=0s timeout=1s period=10s #success=1 #failure=3
    Readiness:    http-get http://:8080/healthz delay=0s timeout=1s period=5s #success=1 #failure=3
    Startup:      http-get http://:8080/healthz delay=0s timeout=1s period=2s #success=1 #failure=30
```

### 4. Bozuk Readiness

```bash
oc set probe deployment/web --readiness --get-url=http://:8080/hazir-degil
```

Bu adres `404` döner.

```bash
oc rollout status deployment/web --timeout=30s
```

30 saniye sonra `timed out`: yeni Pod hazır olmadığı için rollout ilerlemiyor.

```bash
oc get pods
```

Yeni Pod `0/1 Running`: süreç çalışıyor ama trafik almıyor ve yeniden başlatılmıyor. Eski iki Pod `1/1` ile hizmete devam eder.

```bash
oc get events --field-selector reason=Unhealthy
```

`Readiness probe failed: HTTP probe failed with statuscode: 404`.

```bash
oc rollout undo deployment/web
```

```bash
oc rollout status deployment/web --timeout=120s
```

### 5. Bozuk Liveness

```bash
oc set probe deployment/web --liveness --get-url=http://:8080/canli-degil
```

Readiness doğru olduğu için bu sürüm rollout'u geçer; sorun sonra başlar.

```bash
oc get pods -w
```

Yaklaşık 30 saniyede bir `RESTARTS` artar. İki üç artış gördükten sonra `Ctrl+C` ile çıkın.

Beklenen (kısaltılmış):

```text
NAME                   READY   STATUS    RESTARTS     AGE
web-769698849d-ks2jh   0/1     Running   1 (1s ago)   31s
web-769698849d-ks2jh   1/1     Running   1 (4s ago)   34s
web-769698849d-ks2jh   0/1     Running   2 (1s ago)   61s
web-769698849d-ks2jh   1/1     Running   2 (5s ago)   65s
```

Her yeniden başlatmada container baştan açılır, startup ve readiness tekrar geçer, 30 saniye sonra liveness yine öldürür.

```bash
oc get events --field-selector reason=Killing | grep liveness
```

`Container web failed liveness probe, will be restarted`. Yanlış bir liveness probe sağlam uygulamayı sürekli yeniden başlatır; liveness yalnızca sürecin gerçekten takıldığını anlayacak bir adrese bakmalıdır.

```bash
oc rollout undo deployment/web
```

```bash
oc rollout status deployment/web --timeout=120s
```

### 6. Bellek Limiti: OOMKilled

```bash
cat starter/memory-hog.yaml
```

Container 200 MiB'lık bir metin üretmeye çalışır; limiti `64Mi`.

```bash
oc apply -f starter/memory-hog.yaml
```

```bash
oc get pod memory-hog -w
```

Beklenen:

```text
NAME         READY   STATUS             RESTARTS      AGE
memory-hog   0/1     OOMKilled          1 (5s ago)    6s
memory-hog   0/1     CrashLoopBackOff   1 (13s ago)   16s
memory-hog   1/1     Running            2 (13s ago)   16s
memory-hog   0/1     OOMKilled          2 (14s ago)   17s
```

Container açılır açılmaz öldürülür; kubelet her denemeden önce daha uzun bekler (`CrashLoopBackOff`). `RESTARTS` iki olunca `Ctrl+C`.

```bash
oc describe pod memory-hog | grep -A4 'Last State'
```

Beklenen:

```text
    Last State:     Terminated
      Reason:       OOMKilled
      Exit Code:    137
```

`137` = 128 + 9 (SIGKILL): çekirdek süreci uyarmadan öldürdü, bu yüzden logda bir hata satırı görmezsiniz. Kanıt `describe` çıktısındadır.

```bash
oc delete pod memory-hog
```

### 7. Aynısı Web Console'da

Console'da 4. adımdaki bozuk readiness durumunu görün. Sol menüden **Workloads → Pods**'u açın (Project: `b11-probes`), `0/1` hazır olan Pod'a tıklayın ve **Events** sekmesine geçin:

![Readiness hatası olayları](images/01-console-pod-events.png)

1. `Readiness probe failed: HTTP probe failed with statuscode: 404`: `oc get events --field-selector reason=Unhealthy` karşılığı. Olay tekrarlandıkça sayaç artar ("25 times in the last 3 minutes").

Probe'ları formla da düzenleyebilirsiniz. **Workloads → Deployments → web → Actions → Edit Health Checks**:

![Edit Health Checks](images/02-console-health-checks.png)

1. **Readiness probe** ve **Edit Probe**: `oc set probe --readiness` karşılığı. Yol, port, periyot ve eşik burada değiştirilir.
2. **Liveness probe**: Başarısız olursa container yeniden başlatılır. Sayfanın altında **Startup probe** da vardır.

**Actions → Edit resource limits** aynı şekilde `oc set resources`'un karşılığıdır.

### 8. Kendiniz Deneyin

1. Bellek isteğini limitten büyük yapmayı deneyin (`--requests=memory=256Mi`, limit `128Mi` kalırken). Hatayı kim veriyor, Deployment değişti mi? Sonra CPU ve bellek için request ile limiti eşitleyin ve QoS sınıfının `Guaranteed` olduğunu gösterin.
2. Startup probe'u yanlış bir porta (`8081`) yönlendirin. Yeni Pod'un `READY` ve `RESTARTS` sütunları nasıl değişiyor? İlk yeniden başlatmanın ne zaman geleceğini `oc describe deployment web` çıktısındaki startup ayarlarından hesaplayın. 4. adımdaki bozuk readiness'tan farkı ne? `oc rollout undo` ile geri alın.
3. `starter/memory-hog.yaml`'ın bir kopyasında bellek limitini `300Mi` yapın; `memory-hog` Pod'unu silip kopyadan yeniden oluşturun. Pod artık `Running` kalıyor mu? QoS sınıfı ne?

## Temizlik

```bash
oc delete project b11-probes
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete deployment/web pod/memory-hog --ignore-not-found
```
