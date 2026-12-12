# A07 — Pod Yerleşimi: nodeSelector, Affinity, Taint

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc` (kubeadmin), `agnhost` | Yok |

## Amaç

- Node etiketi ve `nodeSelector` ile bir Pod'u belirli node'lara yönlendirmek.
- Zorunlu (required) ve tercihli (preferred) node affinity ile Pod anti-affinity farkını görmek.
- Taint, toleration ve `cordon` ile bir node'a yeni Pod girişini kapatmak ve node'u ilk haline döndürmek.

## Ön Koşullar

- B04 ve B05 tamamlanmış olmalı (Pod, Deployment, events).
- Node etiketlemek ve taint eklemek küme yöneticisi ister: lab OpenShift Local'da `kubeadmin` ile yapılır, Developer Sandbox'ta yapılamaz.

## Mimari ve Çalışma Modeli

Zamanlayıcı (scheduler) her yeni Pod için node'ları önce eler (uymayan node'lar çıkar), sonra kalanları puanlar. `nodeSelector` ve zorunlu affinity eleme kuralıdır: uyan node yoksa Pod `Pending` kalır. Tercihli affinity yalnızca puanı etkiler. Taint node'un "beni tolere etmeyen Pod gelmesin" demesidir. OpenShift Local'da tek node (`crc`) olduğu için bu node'a eklenen taint ve `cordon` platform Pod'ları dahil bütün yeni Pod'ları durdurur: bu adımları kısa tutun ve hemen geri alın.

```mermaid
flowchart LR
    P["Yeni Pod"] --> F{"Eleme<br/>nodeSelector, required,<br/>taint, cordon"}
    F -- "uyan node yok" --> PE["Pending<br/>FailedScheduling"]
    F -- "uyan node var" --> S["Puanlama<br/>preferred"] --> N["node crc"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje ve Node'un İlk Hali

```bash
cd ~/openshift/advanced/lab-a07-pod-placement
```

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

```bash
oc new-project a07-placement
```

```bash
oc get node crc -o jsonpath='{.metadata.labels}{"\n"}{.spec.taints}{"\n"}{.spec.unschedulable}{"\n"}' > node-before.txt
```

Node'un etiketlerini, taint'lerini ve `unschedulable` alanını dosyaya kaydedersiniz. Lab sonunda node'un aynı hale döndüğünü bu dosyayla kanıtlayacaksınız.

```bash
cat node-before.txt
```

Beklenen (kısaltılmış):

```text
{"beta.kubernetes.io/arch":"amd64",...,"node-role.kubernetes.io/worker":"","node.openshift.io/os_id":"rhel","topology.hostpath.csi/node":"crc"}


```

İkinci ve üçüncü satır boş: node'da taint yok, yeni Pod'lara açık.

### 2. nodeSelector

```bash
cat starter/pod-nodeselector.yaml
```

Pod yalnızca `disktype=ssd` etiketli bir node'a yerleşebilir.

```bash
oc apply -f starter/pod-nodeselector.yaml
```

`Warning: would violate PodSecurity` yalnızca uyarıdır; Pod oluşur.

```bash
oc get pod ssd-app
```

`STATUS Pending`: Bu etikete sahip node yok.

```bash
oc get events --field-selector reason=FailedScheduling -o custom-columns=MESSAGE:.message
```

Beklenen:

```text
MESSAGE
0/1 nodes are available: 1 node(s) didn't match Pod's node affinity/selector. ...
```

```bash
oc label node crc disktype=ssd
```

```bash
oc wait --for=condition=Ready pod/ssd-app --timeout=120s
```

`pod/ssd-app condition met`: Zamanlayıcı node değişikliğini gördü ve bekleyen Pod'u yerleştirdi.

### 3. Node Affinity: Zorunlu ve Tercihli

```bash
cat starter/pod-required.yaml
```

`requiredDuringScheduling...` zorunlu kuraldır; `In`, `NotIn`, `Exists` gibi işleçlerle `nodeSelector`'dan daha esnek yazılır.

```bash
oc apply -f starter/pod-required.yaml
```

```bash
cat starter/pod-preferred.yaml
```

Aynı kural `preferredDuringScheduling...` altında: uyan node varsa onu seçer, yoksa yine çalışır.

```bash
oc apply -f starter/pod-preferred.yaml
```

```bash
oc wait --for=condition=Ready pod/gpu-preferred --timeout=120s
```

```bash
oc get pods
```

Beklenen (`AGE` sütunu çıkarıldı):

```text
NAME            READY   STATUS    RESTARTS
gpu-preferred   1/1     Running   0
gpu-required    0/1     Pending   0
ssd-app         1/1     Running   0
```

Hiçbir node'da `gpu=true` yok: zorunlu kural Pod'u bekletti, tercihli kural çalıştırdı.

### 4. Pod Anti-Affinity

```bash
cat starter/deploy-anti-affinity.yaml
```

Pod anti-affinity Pod'ları birbirinden uzak tutar. `topologyKey: kubernetes.io/hostname` "aynı node'a iki `app=solo` Pod'u olmaz" demektir; gerçek kümede kopyalar farklı node'lara dağılır.

```bash
oc apply -f starter/deploy-anti-affinity.yaml
```

```bash
oc get pods -l app=solo
```

Birkaç saniye sonra bir Pod `Running`, diğeri `Pending`: Tek node'da ikinci kopyaya yer yok.

```bash
oc get events --field-selector reason=FailedScheduling -o custom-columns=MESSAGE:.message
```

Beklenen (kısaltılmış):

```text
0/1 nodes are available: 1 node(s) didn't match pod anti-affinity rules. ...
```

Önceki adımların olayları da listelenir; `anti-affinity` geçen satır `solo`'nun bekleyen kopyasına aittir.

**Aynısı Web Console'da:** **Workloads → Pods** (Project: `a07-placement`):

![Bekleyen Pod'lar](images/01-console-pods.png)

1. `gpu-required` `Pending`: Zorunlu affinity kuralına uyan node yok.
2. `solo`'nun iki kopyası: biri `Running`, diğeri `Pending` (anti-affinity).

`Pending` yazısına tıklayın; zamanlayıcının nedeni, `oc get events`'teki `FailedScheduling` iletisi, açılır:

![Zamanlanamayan Pod](images/02-console-unschedulable.png)

1. `Pod unschedulable`: `0/1 nodes are available: 1 node(s) didn't match Pod's node affinity/selector`. `solo`'nun bekleyen kopyasında aynı kutu `didn't match pod anti-affinity rules` der.

### 5. Taint ve Toleration

Bu adımda node'a taint eklersiniz; taint kalktığı ana kadar kümede tolerasyonu olmayan hiçbir yeni Pod başlamaz. Komutları ara vermeden çalıştırın. `NoSchedule` yalnızca yeni Pod'ları etkiler; çalışan Pod'ları çıkaran `NoExecute` etkisini tek node'lu kümede kullanmayın.

```bash
oc adm taint node crc dedicated=a07:NoSchedule
```

```bash
oc run plain --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
```

```bash
oc apply -f starter/pod-toleration.yaml
```

`tolerant` Pod'u `dedicated=a07:NoSchedule` taint'ini tolere eder (`starter/pod-toleration.yaml`).

```bash
oc wait --for=condition=Ready pod/tolerant --timeout=60s
```

```bash
oc get pods plain tolerant ssd-app
```

Beklenen (`AGE` sütunu çıkarıldı):

```text
NAME       READY   STATUS    RESTARTS
plain      0/1     Pending   0
tolerant   1/1     Running   0
ssd-app    1/1     Running   0
```

`plain` bekliyor, `tolerant` başladı; daha önce çalışan `ssd-app` etkilenmedi.

```bash
oc adm taint node crc dedicated=a07:NoSchedule-
```

Sondaki `-` taint'i kaldırır.

```bash
oc wait --for=condition=Ready pod/plain --timeout=60s
```

Taint kalkınca `plain` de yerleşti.

### 6. Cordon ve Uncordon

`oc adm cordon` node'u bakım için yeni Pod'lara kapatır; çalışan Pod'lar yerinde kalır. Bu adım da kısa tutulmalı.

```bash
oc adm cordon crc
```

```bash
oc get node crc
```

`STATUS Ready,SchedulingDisabled`.

```bash
oc run late --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
```

```bash
oc adm uncordon crc
```

```bash
oc wait --for=condition=Ready pod/late --timeout=60s
```

`late` node kapalıyken `Pending` kaldı, `uncordon` sonrası başladı. Çok node'lu kümede bakımdan önce `oc adm drain` ile Pod'lar başka node'lara taşınır; tek node'da taşınacak yer yoktur.

### 7. Node'u İlk Haline Döndürme

```bash
oc label node crc disktype-
```

```bash
oc get pod ssd-app
```

`Running`: Etiket kalktı ama Pod çalışmaya devam ediyor. Adlardaki `IgnoredDuringExecution` bunu anlatır: kural yalnızca yerleştirme anında denetlenir.

```bash
oc get node crc -o jsonpath='{.metadata.labels}{"\n"}{.spec.taints}{"\n"}{.spec.unschedulable}{"\n"}' > node-after.txt
```

```bash
diff node-before.txt node-after.txt && echo "node restored"
```

`node restored`: Etiketler, taint'ler ve `unschedulable` alanı başlangıçtakiyle aynı.

### 8. Kendiniz Deneyin

Node küme genelinde paylaşılan bir nesnedir. Node'a dokunan her görevden sonra 7. adımdaki `node-after.txt` ve `diff` kontrolünü tekrarlayın; `node restored` görmeden Temizlik'e geçmeyin. Taint ve `cordon` kullanmayın: tek node'da bütün yeni Pod'ları durdururlar.

1. Bir ekip "Pod'larımız SSD node'a gitmiyor" diyor. Node'u yeniden `disktype=ssd` ile etiketleyin ve `nodeSelector`'ında `disktype: SSD` yazan `fast` adında bir Deployment oluşturun. Pod neden `Pending`? Nedeni olaylardan ve `oc get nodes -L disktype` çıktısından bulun; düzeltmeyi node'da değil Deployment'ta yapın. Bitirince node'dan `disktype` etiketini kaldırın ve `diff` kontrolünü tekrarlayın.
2. Proje düzeyinde node seçici: `a07-placement` namespace'ine `openshift.io/node-selector` annotation'ını `zone=a07` değeriyle ekleyin (ipucu: `oc annotate namespace`). `nodeSelector` yazmayan yeni bir Pod neden bekliyor? Node'a `zone=a07` etiketini verince ne oluyor? Sonra kendi `nodeSelector`'ında `zone: other` yazan bir Pod oluşturmayı deneyin: Hata hangi aşamada ve hangi iletiyle geliyor, `Pending`'den farkı ne? Bitirince node'dan `zone` etiketini kaldırın, annotation'ı silin ve `diff` kontrolünü tekrarlayın.
3. `solo`'nun ikinci kopyası tek node'da hep `Pending`. Kuralı zorunluluktan tercihe çevirin (ipucu: `preferredDuringSchedulingIgnoredDuringExecution` altında `weight` ve `podAffinityTerm`) ve iki kopyanın da `Running` olduğunu gösterin. Çok node'lu bir kümede iki kural arasındaki fark ne olurdu; bir veritabanı kümesi için hangisini, bir web uygulaması için hangisini seçerdiniz? Bu görev node'u değiştirmez.

## Temizlik

```bash
oc delete project a07-placement
```

```bash
oc describe node crc | grep -E 'Taints|Unschedulable'
```

Beklenen:

```text
Taints:             <none>
Unschedulable:      false
```

```bash
rm node-before.txt node-after.txt
```
