# I03 — Sorun Giderme: Event, Log ve `oc debug`

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `ghcr.io/hakanbayraktar/hello-web:v3` | Route (443) |

## Amaç

- Bozuk bir Pod'un durumundan (`STATUS`, `RESTARTS`, `READY`) arıza türünü ayırt etmek.
- Nedeni event'lerde, `oc logs`, `oc logs --previous` ve `oc debug` ile bulmak.
- Her arızayı tek bir değişiklikle düzeltip doğrulamak.

## Ön Koşullar

- I01 ve I02 tamamlanmış olmalı; B09 (ConfigMap) ve B11 (probe) konularını bilmelisiniz.
- OpenShift Local'da komutları VM'de, Developer Sandbox'ta kendi bilgisayarınızda çalıştırın.

## Mimari ve Çalışma Modeli

Projeye üç bozuk uygulama kurulur; her biri farklı bir yerde bozulur. Teşhis her seferinde aynı sırayla yapılır: önce durum (`oc get pods`), sonra Kubernetes'in ne denediği (event'ler), sonra uygulamanın ne söylediği (loglar), gerekirse uygulamanın ortamına girmek (`oc debug`). Pod'u silmek düzeltme değildir: yeni Pod aynı ayarla aynı hatayı verir, siz de event'leri ve eski logu kaybedersiniz.

```mermaid
flowchart LR
    S["1. Durum<br/>oc get pods"] --> E["2. Event'ler<br/>oc describe pod"]
    E --> L["3. Loglar<br/>oc logs (--previous)"]
    L --> D["4. Ortam<br/>oc debug"]
    D --> F["5. Tek düzeltme<br/>ve doğrulama"]
```

## Adım Adım Uygulama Rehberi

### 1. Bozuk Uygulamaları Kurun

```bash
cd ~/openshift/intermediate/lab-i03-troubleshooting
```

```bash
oc new-project i03-troubleshoot
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

```bash
oc apply -f starter/
```

`-f starter/` klasördeki bütün YAML dosyalarını uygular: `catalog`, `orders` ve `payment`. Dosyaları şimdi okumayın; gerçek bir arızada elinizde çoğu zaman yalnızca küme vardır. Yarım dakika bekleyin:

```bash
oc get pods
```

Beklenen:

```text
NAME                       READY   STATUS         RESTARTS      AGE
catalog-65d597c655-xg5rm   0/1     ErrImagePull   0             41s
orders-7cb4c55584-cpwq7    0/1     Error          2 (39s ago)   41s
payment-795d7b4d95-hjcxj   0/1     Running        0             41s
```

Üç farklı belirti:

- `catalog`: `RESTARTS 0`, container hiç başlamadı. Neden event'lerdedir; log yoktur.
- `orders`: `RESTARTS` artıyor, container başlayıp çıkıyor. Neden loglardadır. Durum `Error` ile `CrashLoopBackOff` arasında gidip gelir.
- `payment`: `Running` ama `0/1`. Container çalışıyor, hazır değil.

### 2. `catalog`: Image Çekilemiyor

```bash
oc describe pod -l app=catalog
```

`-l app=catalog`: Pod adını yazmak yerine etikete göre seçer. En alttaki `Events` bölümüne bakın. Beklenen (kısaltıldı):

```text
Warning  Failed   ...  Failed to pull image "ghcr.io/hakanbayraktar/hello-web:3": ... reading manifest 3 in ghcr.io/hakanbayraktar/hello-web: manifest unknown
Warning  Failed   ...  Error: ErrImagePull
Normal   BackOff  ...  Back-off pulling image "ghcr.io/hakanbayraktar/hello-web:3"
```

`manifest unknown`: registry ve depo doğru, ama `3` adında bir etiket (tag) yok. Doğru etiket `v3`. Loga bakmak işe yaramaz:

```bash
oc logs deployment/catalog
```

`container "web" ... is waiting to start: image can't be pulled`: container hiç çalışmadığı için log yoktur. Düzeltin:

```bash
oc set image deployment/catalog web=ghcr.io/hakanbayraktar/hello-web:v3
```

`web=` container'ın adıdır; image yalnızca o container'da değişir.

```bash
oc rollout status deployment/catalog --timeout=120s
```

```bash
oc get pods -l app=catalog
```

Yeni Pod `1/1 Running`; eskisi `Terminating` olup kaybolur.

### 3. `orders`: Açılışta Çöküyor

```bash
oc describe pod -l app=orders
```

`Containers` bölümünde:

```text
    State:          Terminated
      Reason:       Error
      Exit Code:    1
    Last State:     Terminated
      Reason:       Error
      Exit Code:    1
    Restart Count:  2
    Environment Variables from:
      orders-config  ConfigMap  Optional: false
```

`Exit Code: 1`: uygulama kendisi hata verip çıktı. Ayarlarını `orders-config` ConfigMap'inden alıyor. Uygulama ne demiş:

```bash
oc logs deployment/orders --previous
```

`--previous` bir önceki, yani çöken container'ın logunu gösterir. Pod tam o anda `Error` durumundaysa şu hatayı alabilirsiniz:

```text
unable to retrieve container logs for cri-o://83ea720fdc44...
```

Birkaç saniye sonra Pod `CrashLoopBackOff` olunca komut çalışır. O arada `--previous` olmadan da deneyebilirsiniz; `Error` durumunda şimdiki container zaten çöken container'dır:

```bash
oc logs deployment/orders
```

Beklenen (kısaltıldı):

```text
Traceback (most recent call last):
  File "/app/app.py", line 10, in <module>
    PORT = int(os.environ.get("PORT", "8080"))
ValueError: invalid literal for int() with base 10: '8080/tcp'
```

Yığın izinin son satırı asıl hatadır: `PORT` değişkeni sayı olmalı, değeri `8080/tcp`.

Aynı izi Web Console'da da sürebilirsiniz. **Topology** sayfasını açın:

![Topology](images/01-topology.png)

1. Proje olarak `i03-troubleshoot` seçin.
2. `orders` halkası koyu renkli: Pod sürekli çöküyor.
3. `catalog` halkası açık mavi: Pod hiç başlayamadı (image bekleniyor).

`orders` halkasına tıklayın:

![orders paneli](images/02-orders-panel.png)

1. **Resources** sekmesi.
2. Pod `Error` durumunda; Pod adına tıklayın.

![Pod olayları](images/03-pod-events.png)

1. **Events** sekmesi.
2. `Back-off restarting failed container`: `oc describe` çıktısındaki olayın aynısı.

![Pod logları](images/04-pod-logs.png)

1. **Logs** sekmesi.
2. Yığın izinin son satırı, `oc logs` çıktısıyla aynı.
3. **Previous log**, `oc logs --previous` karşılığıdır.

Çöken bir container'a `oc rsh` ile giremezsiniz:

```bash
oc rsh deployment/orders
```

`error: unable to upgrade connection: container not found ("web")`. `oc debug`, Deployment'ın Pod şablonundan bir kopya Pod açar: aynı image, aynı ortam değişkenleri; ama uygulama yerine sizin komutunuz çalışır ve probe'lar kaldırılır.

```bash
oc debug deployment/orders -- printenv PORT
```

Beklenen:

```text
Starting pod/orders-debug-r4sxc ...
8080/tcp

Removing debug pod ...
```

Kopya Pod komut bitince silinir. Hatayı aynı ortamda elle yeniden üretin:

```bash
oc debug deployment/orders -- python3 /app/app.py
```

Aynı `ValueError` ve `error: non-zero exit code from debug container`: neden kesinleşti. Değerin kaynağını görün:

```bash
oc get configmap orders-config -o yaml
```

`data` altında `PORT: 8080/tcp`. Düzeltin:

```bash
oc set data configmap/orders-config PORT=8080
```

```bash
oc rollout restart deployment/orders
```

Ortam değişkenleri Pod başlarken okunur; ConfigMap değişince Pod'ların yeniden başlaması gerekir.

```bash
oc rollout status deployment/orders --timeout=120s
```

```bash
oc logs deployment/orders
```

`hello-web v3 listening on 0.0.0.0:8080`. Eski Pod henüz kapanmadıysa üstte `Found 2 pods, using pod/...` satırı çıkar; `oc` yeni Pod'u seçer.

### 4. `payment`: Çalışıyor Ama Hazır Değil

Kullanıcı tarafından bakın:

```bash
HOST=$(oc get route payment -o jsonpath='{.spec.host}')
```

```bash
curl -sk -o /dev/null -w '%{http_code}\n' "https://$HOST/"
```

`503`: router'ın gönderecek hazır Pod'u yok. Service'in uç noktasına bakın:

```bash
oc describe endpointslice -l kubernetes.io/service-name=payment
```

Pod'un adresi listede, ama `Conditions` altında `Ready: false`. Service yalnızca hazır Pod'lara trafik gönderir. Nedeni event'lerde:

```bash
oc describe pod -l app=payment
```

Beklenen (kısaltıldı):

```text
Warning  Unhealthy  8s (x25 over 54s)  kubelet  Readiness probe failed: Get "http://10.217.1.246:8000/healthz": dial tcp 10.217.1.246:8000: connect: connection refused
```

Hazırlık kontrolü 8000 portuna bakıyor. Uygulama hangi portu dinliyor:

```bash
oc logs deployment/payment
```

`hello-web v3 listening on 0.0.0.0:8080`. Probe'u düzeltin:

```bash
oc set probe deployment/payment --readiness --get-url=http://:8080/healthz --period-seconds=2
```

`--get-url=http://:8080/healthz`: host boş bırakılır, Pod'un kendi adresi kullanılır.

```bash
oc rollout status deployment/payment --timeout=120s
```

```bash
curl -sk -o /dev/null -w '%{http_code}\n' "https://$HOST/"
```

`200`. Hâlâ `503` görürseniz birkaç saniye sonra tekrarlayın: router yeni hazır Pod'u birkaç saniyede alır. Son kontrol:

```bash
oc get pods
```

Üç uygulama da `1/1 Running`, `RESTARTS 0`.

### 5. Kendiniz Deneyin

1. `payment` Service'inin seçicisini yanlış bir etikete çevirin (`oc set selector`). Pod `1/1 Running` iken `curl` neden yine `503` alıyor? 4. adımdaki arızadan farkını EndpointSlice ile gösterin, sonra seçiciyi düzeltin.
2. `catalog`'a yanlış porta bakan bir canlılık kontrolü (liveness probe) ekleyin (`oc set probe ... --liveness`). Bir iki dakika sonra Pod'u `orders` gibi teşhis edin: `RESTARTS`, `Last State`, çıkış kodu, event'ler ve log ne diyor? Bu arızayı `orders`'tan ayıran ipucu nedir? Sonra yanlış kontrolü kaldırın (`--remove`).
3. `orders-config`'in yedeğini bir dosyaya alın (`oc get ... -o yaml`), ConfigMap'i silin ve `orders`'ı yeniden başlatın. Yeni Pod hangi durumda kalıyor, eski Pod neden hâlâ çalışıyor? ConfigMap'i yedekten geri yükleyin; `resourceVersion` ile ilgili bir hata alırsanız nedenini bulun. Bitince yedek dosyasını silin.

## Temizlik

```bash
oc delete project i03-troubleshoot
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete -f starter/
```
