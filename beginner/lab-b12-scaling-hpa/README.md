# B12 — Ölçekleme ve HPA

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `ghcr.io/hakanbayraktar/hello-web:v3` | Yok (Service yalnız cluster içi, 8080) |

## Amaç

- Yatay Pod otomatik ölçekleyicisi (HorizontalPodAutoscaler, HPA) tanımlamak.
- Yük altında HPA'nın kopya sayısını artırdığını izlemek.
- Pod'ların anlık CPU ve bellek kullanımını okumak.
- HPA varken `oc scale` ile kopya sayısını değiştirmenin neden işe yaramadığını görmek.
- Küçültme kararlılık penceresini (stabilization window) kısaltmak.
- CPU isteği olmayan bir Deployment'ta HPA'nın neden ölçemediğini bulup düzeltmek.

## Ön Koşullar

- B07 ve B11 tamamlanmış olmalı (elle ölçekleme, request ve limit).
- Cluster'da izleme (monitoring) açık olmalı. OpenShift Local'da varsayılan olarak kapalıdır; açmak için kök README'deki `crc config set enable-cluster-monitoring true` adımına bakın.

## Mimari ve Çalışma Modeli

HPA, metrik sunucusundan Pod'ların CPU kullanımını okur ve bunu Pod'un CPU isteğine (request) oranlar. Ortalama hedefi aşarsa Deployment'ın kopya sayısını artırır, yük bitince azaltır. Request tanımlı değilse yüzde hesaplanamaz.

```mermaid
flowchart LR
    L["Pod load<br/>(sonsuz istek)"] --> S["Service web"] --> P["Pod'lar web"]
    M["Metrik sunucusu"] -->|CPU kullanımı| H["HPA web<br/>hedef %50, 1-3 kopya"]
    P -.-> M
    H -->|replicas| D["Deployment web"] --> P
```

## Adım Adım Uygulama Rehberi

### 1. Proje ve Uygulama

```bash
cd ~/openshift/beginner/lab-b12-scaling-hpa
```

```bash
oc new-project b12-hpa
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

```bash
cat starter/deployment.yaml
```

Tek kopya, CPU isteği `50m`. HPA'nın yüzdesi bu değere göre hesaplanır.

```bash
oc apply -f starter/deployment.yaml
```

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc expose deployment web --port=8080
```

Yük üreteci cluster içinden bu Service'e gidecek; Route gerekmez.

### 2. HPA

```bash
oc autoscale deployment/web --min=1 --max=3 --cpu=50%
```

- `--min`, `--max`: kopya sayısının alt ve üst sınırı.
- `--cpu=50%`: hedef, Pod başına ortalama CPU kullanımının isteğin yüzde ellisi (25m) olması.

```bash
oc get hpa web
```

Beklenen:

```text
NAME   REFERENCE        TARGETS              MINPODS   MAXPODS   REPLICAS   AGE
web    Deployment/web   cpu: <unknown>/50%   1         3         0          5s
```

`<unknown>`: HPA henüz ilk ölçümü almadı. Yaklaşık yarım dakika sonra gerçek değer gelir.

### 3. Yük

```bash
cat starter/load-generator.yaml
```

Aynı image içinde Python ile `http://web:8080/` adresine durmadan istek gönderen bir Pod.

```bash
oc apply -f starter/load-generator.yaml
```

```bash
oc get hpa web -w
```

`-w` değişiklikleri canlı izler. `REPLICAS` 3 olunca `Ctrl+C` ile çıkın.

Beklenen:

```text
NAME   REFERENCE        TARGETS              MINPODS   MAXPODS   REPLICAS   AGE
web    Deployment/web   cpu: <unknown>/50%   1         3         1          20s
web    Deployment/web   cpu: 2%/50%          1         3         1          30s
web    Deployment/web   cpu: 440%/50%        1         3         1          45s
web    Deployment/web   cpu: 590%/50%        1         3         3          60s
web    Deployment/web   cpu: 268%/50%        1         3         3          75s
```

Yük gelince kullanım isteğin %440'ına çıktı ve HPA tek seferde üst sınıra, 3 kopyaya geçti. Yük üç Pod'a bölününce yüzde düştü, ama hâlâ hedefin üstünde; `--max=3` olduğu için daha fazla Pod açılmaz.

```bash
oc get pods
```

Üç `web` Pod'u ve bir `load` Pod'u.

```bash
oc adm top pods
```

Beklenen:

```text
NAME                   CPU(cores)   MEMORY(bytes)
load                   220m         11Mi
web-594dd5f867-2lnst   99m          10Mi
web-594dd5f867-nqpr7   118m         10Mi
web-594dd5f867-t72q4   109m         10Mi
```

Her Pod'un anlık CPU (milicore, `m`) ve bellek kullanımı. HPA'nın okuduğu değerler bunlardır: `web` Pod'ları isteğin (50m) iki katından fazlasını kullanıyor.

```bash
oc describe hpa web | sed -n '/Events:/,$p'
```

`SuccessfulRescale ... New size: 3; reason: cpu resource utilization (percentage of request) above target`. Üstteki `FailedGetResourceMetric` uyarıları, ilk ölçüm gelmeden önceki denemelerdir.

### 4. HPA ile `oc scale` Çatışması

Yoğun saatte biri "Pod sayısını elle düşüreyim" derse ne olur? Yük hâlâ sürerken deneyin:

```bash
oc scale deployment/web --replicas=1
```

```bash
oc get deployment web -w
```

Beklenen (kısaltılmış):

```text
NAME   READY   UP-TO-DATE   AVAILABLE   AGE
web    1/1     1            1           2m16s
web    1/3     3            1           2m21s
web    3/3     3            3           2m26s
```

Yaklaşık 15 saniye içinde Deployment yeniden 3 kopyaya çıktı. `Ctrl+C` ile çıkın. HPA kopya sayısını sürekli kendisi ayarlar ve elle yaptığınız değişikliği bir sonraki ölçümde ezer; `oc describe hpa web` olaylarında `SuccessfulRescale` artık `(x2 ...)` olarak görünür.

HPA olan bir Deployment'ta kopya sayısını Deployment'ta değil, HPA'nın `minReplicas` ve `maxReplicas` alanlarında değiştirin. GitOps manifestlerinde HPA'lı Deployment'lara `replicas` yazılmamasının nedeni de budur: Aksi hâlde iki denetleyici aynı alan için çekişir.

### 5. Yük Bitince: Küçültmeyi Hızlandırma

HPA büyütürken hızlıdır, küçültürken temkinlidir: Yük dalgalandıkça Pod açıp kapatmamak için küçültmeden önce varsayılan olarak 5 dakika (300 saniye) bekler. Bu süreye kararlılık penceresi (stabilization window) denir. Lab'da beklememek için yükü silmeden önce bu süreyi 60 saniyeye indirin:

```bash
oc patch hpa web --type=merge -p '{"spec":{"behavior":{"scaleDown":{"stabilizationWindowSeconds":60}}}}'
```

`--type=merge`: Verilen JSON'u mevcut nesneyle birleştirir; yalnız yazdığınız alan değişir.

```bash
oc get hpa web -o jsonpath='{.spec.behavior.scaleDown}{"\n"}'
```

Beklenen:

```text
{"policies":[{"periodSeconds":15,"type":"Percent","value":100}],"selectPolicy":"Max","stabilizationWindowSeconds":60}
```

- `stabilizationWindowSeconds: 60`: Az önce verdiğiniz değer.
- `policies`: Siz yazmadığınız için otomatik doldurulan varsayılan kural; 15 saniyede fazla Pod'ların tamamı (%100) kapatılabilir.

Şimdi yükü kaldırın:

```bash
oc delete pod load
```

```bash
oc get hpa web -w
```

Yaklaşık 40 saniye içinde CPU `%2` civarına düşer ama `REPLICAS` 3'te kalır. Yaklaşık 100. saniyede (CPU düştükten 60 saniye sonra) `REPLICAS` 1'e iner. Varsayılan 300 saniyede bu, 5 dakikadan uzun sürerdi. `Ctrl+C` ile çıkın.

Üretimde bu pencereyi çok kısaltmayın: Kısa süreli bir düşüşte Pod'lar kapanır, yük geri gelince yeniden açılır.

### 6. Sık Hata: CPU İsteği Yok

En sık görülen HPA sorunu, `TARGETS` sütununun hiç `<unknown>` durumundan çıkmamasıdır. CPU isteği olmayan bir Deployment ile deneyin:

```bash
oc create deployment nores --image=ghcr.io/hakanbayraktar/hello-web:v3
```

`oc create deployment` ile açılan Pod'da `resources` alanı yoktur.

```bash
oc autoscale deployment/nores --min=1 --max=3 --cpu=50%
```

Yaklaşık bir dakika bekleyin, sonra:

```bash
oc get hpa nores
```

Beklenen:

```text
NAME    REFERENCE          TARGETS              MINPODS   MAXPODS   REPLICAS   AGE
nores   Deployment/nores   cpu: <unknown>/50%   1         3         1          61s
```

Bir dakika geçti, değer hâlâ `<unknown>`. Nedenini sorun:

```bash
oc describe hpa nores | grep -i 'missing request'
```

Beklenen (kısaltılmış):

```text
  ScalingActive  False   FailedGetResourceMetric  the HPA was unable to compute the replica count: failed to get cpu utilization: missing request for cpu in container hello-web of Pod nores-cf69dd464-54zmd
  Warning  FailedGetResourceMetric       2s (x2 over 18s)   horizontal-pod-autoscaler  failed to get cpu utilization: missing request for cpu in container hello-web of Pod nores-cf69dd464-54zmd
  ...
```

`ScalingActive False`: HPA çalışmıyor. `missing request for cpu`: Yüzde, isteğe göre hesaplanır; istek yoksa bölünecek sayı da yoktur. Düzeltin:

```bash
oc set resources deployment/nores --requests=cpu=50m
```

`oc set resources` Deployment şablonuna isteği ekler; Pod'lar yeni değerle yeniden oluşturulur. Yaklaşık bir dakika sonra:

```bash
oc get hpa nores
```

Beklenen:

```text
NAME    REFERENCE          TARGETS       MINPODS   MAXPODS   REPLICAS   AGE
nores   Deployment/nores   cpu: 2%/50%   1         3         1          2m11s
```

HPA artık ölçüyor. Bu denemenin nesnelerini silin:

```bash
oc delete hpa/nores deployment/nores
```

### 7. Aynısı Web Console'da

Console'da sol menüden **Workloads → HorizontalPodAutoscalers → web**'i açın (Project: `b12-hpa`). Görüntü 3. adımda yük sürerken alındı:

![web HPA'sı yük altında](images/01-console-hpa.png)

1. **Metrics**: CPU kullanımı isteğin (request) %233'ü, hedef %50. `oc get hpa` çıktısındaki `TARGETS` sütunu.
2. **Current replicas** ve **Desired replicas** `3`: HPA üst sınıra (`--max=3`) çıktı.
3. **Conditions**: HPA'nın neden ölçeklediğini veya beklediğini yazar (`oc describe hpa` karşılığı).

Yükü 5. adımda kaldırdığınız için sizin ekranınızda **Current replicas** `1` görünür.

### 8. Kendiniz Deneyin

1. `web` HPA'sının üst sınırını 5'e çıkarın ve `load` Pod'unu yeniden oluşturun. HPA kaç kopyaya çıkıyor? `TARGETS` hedefin altına iniyor mu?
2. `oc set resources deployment/web --requests=cpu=100m` ile isteği iki katına çıkarın ve yük altında `TARGETS` yüzdesini 3. adımdakiyle karşılaştırın. Fark neden oluştu?
3. `web` HPA'sını silin ve aynı işi gören bir HPA'yı YAML olarak (`apiVersion: autoscaling/v2`) yazın: en az 2, en çok 4 kopya, CPU hedefi %70, küçültme penceresi 120 saniye. `oc apply` ile uygulayıp `oc get hpa` ile kontrol edin.

## Temizlik

```bash
oc delete project b12-hpa
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete hpa/web service/web deployment/web pod/load hpa/nores deployment/nores --ignore-not-found
```
