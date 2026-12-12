# B12 — Ölçekleme ve HPA

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `ghcr.io/hakanbayraktar/hello-web:v3` | Yok (Service yalnız cluster içi, 8080) |

## Amaç

- Yatay Pod otomatik ölçekleyicisi (HorizontalPodAutoscaler, HPA) tanımlamak.
- Yük altında HPA'nın kopya sayısını artırdığını izlemek.
- Pod'ların anlık CPU ve bellek kullanımını okumak.

## Ön Koşullar

- B07 ve B11 tamamlanmış olmalı (elle ölçekleme, request ve limit).
- Cluster'da izleme (monitoring) açık olmalı; OpenShift Local'da varsayılan olarak kapalıdır, kursun VM'inde açıktır.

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

### 4. Yük Bitince

```bash
oc delete pod load
```

```bash
oc get hpa web
```

Yaklaşık bir dakika içinde CPU `%2` civarına düşer ama `REPLICAS` 3'te kalır: HPA, yük dalgalanınca Pod açıp kapatmamak için küçültmeden önce 5 dakika bekler (stabilization window). Sonra kopya sayısını 1'e indirir.

### 5. Aynısı Web Console'da

Console'da sol menüden **Workloads → HorizontalPodAutoscalers → web**'i açın (Project: `b12-hpa`). Görüntü 3. adımda yük sürerken alındı:

![web HPA'sı yük altında](images/01-console-hpa.png)

1. **Metrics**: CPU kullanımı isteğin (request) %233'ü, hedef %50. `oc get hpa` çıktısındaki `TARGETS` sütunu.
2. **Current replicas** ve **Desired replicas** `3`: HPA üst sınıra (`--max=3`) çıktı.
3. **Conditions**: HPA'nın neden ölçeklediğini veya beklediğini yazar (`oc describe hpa` karşılığı).

Yük bittikten sonra bu sayfayı açık tutun: **Current replicas** yaklaşık 5 dakika içinde `1`'e iner (4. adım).

## Temizlik

```bash
oc delete project b12-hpa
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete hpa/web service/web deployment/web pod/load --ignore-not-found
```
