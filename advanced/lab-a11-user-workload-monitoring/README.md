# A11 — Kendi Uygulamanızı İzleme: Metrik, Sorgu ve Alarm

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `python3`; OpenShift izleme yığını (Prometheus, Thanos, Alertmanager); `applications/notes-app/api` | 443 (Route, edge TLS) |

## Amaç

- Kullanıcı projeleri için izlemeyi (user workload monitoring) açmak.
- Uygulamanın `/metrics` uç noktasını `ServiceMonitor` ile Prometheus'a taratmak.
- PromQL ile istek oranını, hata oranını ve gecikme yüzdeliğini (p95) sorgulamak.
- `PrometheusRule` ile alarm yazmak, alarmı bilerek tetiklemek ve kapanışını izlemek.

## Ön Koşullar

- B12 (HPA, `oc adm top`) ve I09 (binary Docker build) tamamlanmış olmalı.
- Küme yöneticisi ister: OpenShift Local'da `kubeadmin` ile çalışın. İzleme, OpenShift Local'da varsayılan olarak kapalıdır. Ana README'deki "Ortam" bölümünde anlatıldığı gibi açılmış olmalı.
- İzleme yığını belleği artırır: OpenShift Local'da en az 14 GiB bellek.

## Mimari ve Çalışma Modeli

OpenShift'te iki Prometheus vardır. Platformunki (`openshift-monitoring`) kümenin kendisini izler. Kullanıcı projeleri için ikinci bir Prometheus (`openshift-user-workload-monitoring`) açılır. Sorgular ikisini birden gören Thanos Querier'dan yapılır. Alarmlar platformun Alertmanager'ına gider.

```mermaid
flowchart LR
    subgraph P["Proje a11-monitoring"]
        A["notes-api Pod'ları<br/>/metrics"]
        SM["ServiceMonitor"]
        PR["PrometheusRule"]
    end
    SM -.->|hedefleri tanımlar| UP["Prometheus<br/>user-workload"]
    UP -->|15 sn'de bir okur| A
    PR -.-> TR["Thanos Ruler<br/>user-workload"]
    UP --> TQ["Thanos Querier"]
    TR --> TQ
    TR -->|alarm| AM["Alertmanager<br/>openshift-monitoring"]
    TQ --> C["Console<br/>Observe"]
    TQ --> Q["curl + PromQL"]
```

notes-api'nin yayınladığı metrikler:

| Metrik | Tür | Anlamı |
|---|---|---|
| `notes_api_http_requests_total{handler, method, code}` | counter | İstek sayısı |
| `notes_api_http_request_duration_seconds_bucket{handler, le}` | histogram | Yanıt süresi dağılımı |
| `notes_api_store_up` | gauge | Depolama ulaşılabilir mi (1/0) |
| `notes_api_notes` | gauge | Kayıtlı not sayısı |
| `notes_api_info{version}` | gauge | Çalışan sürüm |

`handler` etiketi yolun kendisi değil, sabit bir addır (`notes`, `note`, `healthz`...). Her not için ayrı bir etiket değeri üretmek (`/api/notes/17`, `/api/notes/18`...) Prometheus'ta sınırsız sayıda zaman serisi açar.

## Adım Adım Uygulama Rehberi

### 1. Kullanıcı Projeleri için İzlemeyi Açma

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

```bash
cd ~/openshift/advanced/lab-a11-user-workload-monitoring
```

Bu ayar `openshift-monitoring` projesindeki `cluster-monitoring-config` ConfigMap'inde durur. Önce var olup olmadığına bakın:

```bash
oc get configmap cluster-monitoring-config -n openshift-monitoring
```

`NotFound` görürseniz dosyayı uygulayın:

```bash
oc apply -f setup/cluster-monitoring-config.yaml
```

> **Uyarı:** ConfigMap varsa `oc apply` kullanmayın; içindeki diğer ayarları siler. `oc edit configmap cluster-monitoring-config -n openshift-monitoring` ile açıp `config.yaml` altına `enableUserWorkload: true` satırını ekleyin.

İzleme Operator'ü yeni projede bir Prometheus ve bir Thanos Ruler açar:

```bash
until oc get statefulset prometheus-user-workload -n openshift-user-workload-monitoring >/dev/null 2>&1; do sleep 5; done; oc rollout status statefulset/prometheus-user-workload -n openshift-user-workload-monitoring --timeout=300s
```

```bash
oc get pods -n openshift-user-workload-monitoring
```

Beklenen:

```text
NAME                                   READY   STATUS    RESTARTS   AGE
prometheus-operator-7bf6ccd5fc-nqms5   2/2     Running   0          21s
prometheus-user-workload-0             6/6     Running   0          17s
thanos-ruler-user-workload-0           4/4     Running   0          17s
```

### 2. Uygulama

```bash
oc new-project a11-monitoring
```

I09'daki gibi notes-api'yi kendi `Containerfile`'ından build edin:

```bash
oc new-build --name=notes-api --binary --strategy=docker
```

```bash
oc patch bc/notes-api -p '{"spec":{"strategy":{"dockerStrategy":{"dockerfilePath":"Containerfile"}}}}'
```

```bash
oc start-build notes-api --from-dir=$HOME/openshift/applications/notes-app/api --follow
```

```bash
cat manifests/notes-api.yaml
```

Service'teki portun adı `http`'dir. ServiceMonitor portu bu adla bulacak.

```bash
oc apply -f manifests/notes-api.yaml
```

```bash
oc rollout status deployment/notes-api --timeout=180s
```

```bash
oc create route edge notes-api --service=notes-api
```

```bash
H=https://$(oc get route notes-api -o jsonpath='{.spec.host}')
```

Uygulamanın kendi metriklerine bakın (Route yeni açıldıysa birkaç saniye bekleyin):

```bash
curl -sk $H/metrics | grep -v _bucket
```

Beklenen (ilk satırlar; sayılar farklı olur):

```text
# HELP notes_api_info Version of the running notes-api.
# TYPE notes_api_info gauge
notes_api_info{version="v1"} 1
# HELP notes_api_http_requests_total HTTP requests by handler, method and status code.
# TYPE notes_api_http_requests_total counter
notes_api_http_requests_total{handler="healthz",method="GET",code="200"} 2
notes_api_http_requests_total{handler="metrics",method="GET",code="200"} 4
notes_api_http_requests_total{handler="notes",method="GET",code="200"} 6
notes_api_http_requests_total{handler="readyz",method="GET",code="200"} 2
```

Bu yalnız isteği karşılayan Pod'un sayılarıdır. İki Pod'un toplamını Prometheus verecek.

> **Not:** Bu lab'da notes-api veritabanısız, bellek içi depoyla çalışır. Her Pod kendi notlarını tutar. Metrikler için bunun bir önemi yoktur.

### 3. ServiceMonitor

```bash
cat manifests/servicemonitor.yaml
```

```bash
oc apply -f manifests/servicemonitor.yaml
```

Sorguları Thanos Querier'a `curl` ile göndereceksiniz. Kısa bir kabuk fonksiyonu tanımlayın; oturum belirteciniz (token) yalnız istek başlığına girer, ekrana yazılmaz:

```bash
Q() { curl -sk -G -H "Authorization: Bearer $(oc whoami -t)" https://thanos-querier-openshift-monitoring.apps-crc.testing/api/v1/query --data-urlencode "query=$1" | python3 -c 'import json,sys; d=json.load(sys.stdin); [print(r["metric"], r["value"][1]) for r in d["data"]["result"]] or print("no data")'; }
```

Prometheus'un ilk taraması bir dakika kadar sürer. Sonra:

```bash
Q 'up{namespace="a11-monitoring"}'
```

Beklenen (iki Pod, ikisi de `1`):

```text
{'__name__': 'up', 'container': 'notes-api', 'endpoint': 'http', 'instance': '10.217.1.29:8080', 'job': 'notes-api', 'namespace': 'a11-monitoring', 'pod': 'notes-api-64df6d74d-hd4hn', 'prometheus': 'openshift-user-workload-monitoring/user-workload', 'service': 'notes-api'} 1
{'__name__': 'up', 'container': 'notes-api', 'endpoint': 'http', 'instance': '10.217.1.30:8080', 'job': 'notes-api', 'namespace': 'a11-monitoring', 'pod': 'notes-api-64df6d74d-ph5hg', 'prometheus': 'openshift-user-workload-monitoring/user-workload', 'service': 'notes-api'} 1
```

`no data` görürseniz bir dakika daha bekleyin. `job` etiketi Service'in adından gelir.

### 4. PromQL ile Sorgulama

Bir dakika boyunca trafik üretin: not okuyun ve ekleyin.

```bash
for i in $(seq 1 120); do curl -sk -o /dev/null $H/api/notes; curl -sk -o /dev/null -X POST -H 'Content-Type: application/json' -d '{"text":"load"}' $H/api/notes; sleep 0.5; done
```

Saniyedeki istek sayısı, uç nokta ve koda göre:

```bash
Q 'sum by (handler, code) (rate(notes_api_http_requests_total{namespace="a11-monitoring"}[2m]))'
```

Beklenen:

```text
{'code': '200', 'handler': 'metrics'} 0.03629888888888888
{'code': '200', 'handler': 'notes'} 0.7227938888888887
{'code': '200', 'handler': 'readyz'} 0.15889666666666663
{'code': '201', 'handler': 'notes'} 0.762496111111111
```

- `rate(...[2m])`: Sayacın son 2 dakikadaki artışının saniye başına ortalaması. Sayaçlar yalnız artar; anlamlı olan değerin kendisi değil, artış hızıdır.
- `sum by (handler, code)`: İki Pod'un serilerini toplayıp yalnız bu iki etikete göre gruplar.

İsteklerin %95'i kaç saniyede yanıtlandı:

```bash
Q 'histogram_quantile(0.95, sum by (le) (rate(notes_api_http_request_duration_seconds_bucket{namespace="a11-monitoring",handler="notes"}[2m])))'
```

Beklenen:

```text
{} 0.00475
```

Yaklaşık 5 ms. Toplam not sayısı (iki Pod'un toplamı):

```bash
Q 'sum(notes_api_notes{namespace="a11-monitoring"})'
```

### 5. Alarm Kuralları

```bash
cat manifests/prometheusrule.yaml
```

- `NotesApiHighErrorRate`: Not isteklerinin %10'undan fazlası 5xx dönüyorsa.
- `NotesApiDown`: Hiçbir notes-api Pod'u taranamıyorsa. `absent()`, seri hiç yoksa 1 döner. Deployment sıfıra inince `up` serisi tümden kaybolur; `up == 0` bu durumu yakalayamaz.
- `for: 1m`: Koşul bir dakika boyunca sürmeden alarm çalmaz. Bu sürede alarm `pending` durumundadır. Kısa dalgalanmalar böylece alarm üretmez.

```bash
oc apply -f manifests/prometheusrule.yaml
```

### 6. Hata Alarmını Tetikleme

notes-api'nin hata modunu açın. Not uç noktaları 500 döner, sağlık uç noktaları çalışmaya devam eder:

```bash
oc set env deployment/notes-api FAULT_MODE=errors
```

```bash
oc rollout status deployment/notes-api --timeout=120s
```

```bash
curl -sk $H/api/notes; echo
```

Beklenen:

```text
{"error": "simulated failure (FAULT_MODE=errors)"}
```

Trafiği arka planda 3 dakika sürdürün:

```bash
( for i in $(seq 1 360); do curl -sk -o /dev/null $H/api/notes; sleep 0.5; done ) &
```

Alarmın durumunu 20 saniyede bir izleyin:

```bash
for t in 1 2 3 4 5 6 7 8; do sleep 20; echo "t=$((t*20))s"; Q 'ALERTS{namespace="a11-monitoring"}'; done
```

Beklenen (özet):

```text
t=20s
no data
t=40s
no data
t=60s
{'__name__': 'ALERTS', 'alertname': 'NotesApiHighErrorRate', 'alertstate': 'pending', 'namespace': 'a11-monitoring', 'severity': 'warning'} 1
...
t=120s
{'__name__': 'ALERTS', 'alertname': 'NotesApiHighErrorRate', 'alertstate': 'firing', 'namespace': 'a11-monitoring', 'severity': 'warning'} 1
```

Önce oran eşiği geçti (`pending`). Koşul bir dakika sürünce alarm çaldı (`firing`). Alarm Alertmanager'a ulaştı:

```bash
oc exec -n openshift-monitoring alertmanager-main-0 -c alertmanager -- amtool alert query --alertmanager.url=http://localhost:9093 alertname=NotesApiHighErrorRate
```

Beklenen:

```text
Alertname              Starts At                Summary                              State   
NotesApiHighErrorRate  2026-12-12 15:01:08 UTC  More than 10% of note requests fail  active
```

Gerçek bir kümede Alertmanager bunu e-posta, Slack veya PagerDuty'ye iletir. Alıcılar `alertmanager-main` Secret'ında tanımlanır.

### 7. Düzeltme ve Kapanış

```bash
oc set env deployment/notes-api FAULT_MODE-
```

```bash
for t in 1 2 3 4 5 6 7 8 9; do sleep 20; echo "t=$((t*20))s $(Q 'ALERTS{namespace="a11-monitoring"}' | grep -o "'alertstate': '[a-z]*'" || echo resolved)"; done
```

Beklenen:

```text
t=20s 'alertstate': 'firing'
t=40s 'alertstate': 'firing'
t=60s 'alertstate': 'firing'
t=80s 'alertstate': 'firing'
t=100s 'alertstate': 'firing'
t=120s resolved
t=140s resolved
t=160s resolved
t=180s resolved
```

Hata bittiği hâlde alarm iki dakika kadar sürdü. Kural `rate(...[2m])` kullanıyor: Son iki dakikada hatalar varken oran eşiğin üstünde kalır. Pencere ne kadar uzunsa alarm o kadar geç çalar ve o kadar geç kapanır.

### 8. Uygulamanın Durması

```bash
oc scale deployment/notes-api --replicas=0
```

```bash
for t in 1 2 3 4 5 6 7; do sleep 20; echo "t=$((t*20))s $(Q 'ALERTS{namespace="a11-monitoring"}' | grep -o "'alertname': '[A-Za-z]*', 'alertstate': '[a-z]*'" || echo none)"; done
```

Beklenen:

```text
t=20s none
t=40s none
t=60s 'alertname': 'NotesApiDown', 'alertstate': 'pending'
t=80s 'alertname': 'NotesApiDown', 'alertstate': 'pending'
t=100s 'alertname': 'NotesApiDown', 'alertstate': 'pending'
t=120s 'alertname': 'NotesApiDown', 'alertstate': 'firing'
t=140s 'alertname': 'NotesApiDown', 'alertstate': 'firing'
```

```bash
oc scale deployment/notes-api --replicas=2
```

Pod'lar hazır olup ilk tarama yapılınca alarm kapanır:

```bash
for t in 1 2 3 4; do sleep 20; echo "t=$((t*20))s $(Q 'ALERTS{namespace="a11-monitoring"}' | grep -o "'alertstate': '[a-z]*'" || echo resolved)"; done
```

Beklenen:

```text
t=20s resolved
t=40s resolved
t=60s resolved
t=80s resolved
```

### 9. Aynısı Web Console'da

Console'da **Observe → Metrics**'i açın (Project: `a11-monitoring`), sorgu kutusuna şunu yazıp **Run queries**'e basın:

```text
sum by (code) (rate(notes_api_http_requests_total{handler="notes"}[2m]))
```

![İstek oranı, koda göre](images/01-console-metrics.png)

1. Sorgu. Proje görünümünde `namespace` etiketi kendiliğinden eklenir.
2. `200` ve `201` çizgileri `FAULT_MODE=errors` açılınca sıfıra iniyor.
3. Aynı anda `500` çizgisi yükseliyor.
4. Her serinin son değeri.

Aynı sayfanın **Alerts** sekmesinde, hata alarmı çalarken:

![Çalan alarm](images/02-console-alert-firing.png)

1. Alarm `Firing`.
2. Ne zamandan beri çaldığı.
3. **Source: User**: Alarm kullanıcı projesindeki bir kuraldan geliyor, platformdan değil.

### 10. Kendiniz Deneyin

1. `NotesApiSlow` adında bir alarm yazın: `notes` uç noktasının p95 süresi 2 dakika boyunca 0,5 saniyeyi geçerse `warning`. Tetiklemek için CPU sınırını çok düşürüp (`oc set resources deployment/notes-api --limits=cpu=5m`) trafik üretin.
2. **Observe → Silences**'tan `NotesApiDown` için 15 dakikalık bir susturma (silence) oluşturun ve uygulamayı yeniden sıfıra indirin. Alarm hangi durumda görünüyor, Alertmanager'a gidiyor mu?
3. Bir yönetici olarak `developer` kullanıcısına bu projede yalnız `monitoring-edit` rolünü verin (`oc adm policy add-role-to-user monitoring-edit developer -n a11-monitoring`). `developer` ile hangi nesneleri oluşturabildiğinizi `oc auth can-i` ile çıkarın.

## Temizlik

```bash
oc delete project a11-monitoring
```

Kullanıcı projeleri için izlemeyi P03 de kullanır; açık bırakın. Kapatmak için ConfigMap'ten `enableUserWorkload: true` satırını silin. Dosyayı siz oluşturduysanız ConfigMap'in tamamını silebilirsiniz:

```bash
oc delete configmap cluster-monitoring-config -n openshift-monitoring
```
