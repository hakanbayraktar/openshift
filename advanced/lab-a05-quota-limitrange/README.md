# A05 — Quota, LimitRange ve ClusterResourceQuota

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc` (kubeadmin), `agnhost` | Yok |

## Amaç

- Bir projenin toplam kaynak tüketimini kaynak kotası (ResourceQuota) ile sınırlamak.
- Sınır aralığı (LimitRange) ile container'lara varsayılan değer ve üst sınır vermek.
- Birden fazla projeyi tek bir küme kotasıyla (ClusterResourceQuota) etiketle sınırlamak.

## Ön Koşullar

- B11 tamamlanmış olmalı (kaynak istekleri ve limitleri).
- Kota ve LimitRange oluşturmak, namespace etiketlemek yönetici ister: OpenShift Local'da `kubeadmin` ile çalışın. Developer Sandbox'ta kotaları yalnızca okuyabilirsiniz (`oc describe quota`).

## Mimari ve Çalışma Modeli

ResourceQuota projedeki toplamı sayar; aşan istek, Pod oluşturulurken reddedilir. Kota CPU ve bellek sayıyorsa istek ve limit yazmayan Pod da reddedilir. LimitRange bu boşluğu doldurur: değer yazmayan container'a varsayılan ekler, sınırı aşanı reddeder. ClusterResourceQuota aynı sayımı etiketle seçilen birden fazla projenin toplamı için yapar.

```mermaid
flowchart LR
    P["Yeni Pod"] --> LR["LimitRange<br/>varsayılan + max"] --> Q["ResourceQuota<br/>proje toplamı"] --> CQ["ClusterResourceQuota<br/>team=a05 toplamı"] --> OK["Pod oluşur"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje ve Kota

```bash
cd ~/openshift/advanced/lab-a05-quota-limitrange
```

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

```bash
oc new-project a05-quota
```

```bash
cat starter/quota.yaml
```

En çok 4 Pod; CPU ve bellek için istek (requests) ve limit (limits) toplamları.

```bash
oc apply -f starter/quota.yaml
```

```bash
oc describe quota a05-compute
```

Beklenen:

```text
Resource         Used  Hard
--------         ----  ----
limits.cpu       0     2
limits.memory    0     2Gi
pods             0     4
requests.cpu     0     1
requests.memory  0     1Gi
```

`Used` şu anki toplam, `Hard` üst sınır.

### 2. Kaynak Yazmayan Pod

```bash
oc run naked --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
```

Beklenen (PodSecurity uyarısından sonra):

```text
Error from server (Forbidden): pods "naked" is forbidden: failed quota: a05-compute: must specify limits.cpu for: naked; limits.memory for: naked; requests.cpu for: naked; requests.memory for: naked
```

Kota CPU ve belleği saydığı için, değer yazmayan Pod'u sayamaz ve reddeder.

### 3. LimitRange

```bash
cat starter/limitrange.yaml
```

`defaultRequest` ve `default` boş bırakılan değerleri doldurur; `max` ve `min` sınırı aşanı reddeder.

```bash
oc apply -f starter/limitrange.yaml
```

```bash
oc run naked --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
```

```bash
oc get pod naked -o jsonpath='{.spec.containers[0].resources}{"\n"}'
```

Beklenen:

```text
{"limits":{"cpu":"250m","memory":"128Mi"},"requests":{"cpu":"100m","memory":"64Mi"}}
```

Aynı komut bu kez çalıştı: LimitRange, Pod oluşturulurken varsayılanları ekledi.

```bash
oc describe quota a05-compute
```

`pods 1/4`, `requests.cpu 100m/1`, `limits.memory 128Mi/2Gi`: Kota artık bu değerleri sayıyor.

### 4. Üst Sınırı Aşan Pod

```bash
cat starter/big-pod.yaml
```

```bash
oc apply -f starter/big-pod.yaml
```

Beklenen:

```text
Error from server (Forbidden): error when creating "starter/big-pod.yaml": pods "big" is forbidden: maximum cpu usage per Container is 500m, but limit is 1
```

LimitRange `max` değerini aşan container kabul edilmez.

### 5. Pod Sayısı Kotası

```bash
oc create deployment filler --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --replicas=5
```

```bash
oc get deployment filler
```

Birkaç saniye sonra `READY 3/5`: `naked` ile birlikte 4 Pod oldu, kota doldu.

```bash
oc get events --field-selector reason=FailedCreate -o custom-columns=MESSAGE:.message
```

Beklenen (kısaltılmış):

```text
MESSAGE
Error creating: pods "filler-f8d87f5c7-qxjzz" is forbidden: exceeded quota: a05-compute, requested: pods=1, used: pods=4, limited: pods=4
```

Deployment hata vermez; ReplicaSet denemeye devam eder ve her ret bir olay olarak yazılır. Kota boşalırsa eksik Pod'lar kendiliğinden oluşur.

### 6. İki Projeye Tek Kota

```bash
oc new-project a05-quota-b --skip-config-write
```

`--skip-config-write` yeni projeyi açar ama sizi `a05-quota`'da bırakır.

```bash
oc label namespace a05-quota team=a05
```

```bash
oc label namespace a05-quota-b team=a05
```

```bash
cat starter/clusterquota.yaml
```

`team=a05` etiketli bütün projelerde toplam en çok 6 Pod.

```bash
oc apply -f starter/clusterquota.yaml
```

```bash
oc describe clusterresourcequota a05-team
```

Beklenen (kısaltılmış):

```text
Namespace Selector: ["a05-quota" "a05-quota-b"]
Label Selector: team=a05
Resource	Used	Hard
--------	----	----
pods		4	6
```

İki proje seçildi; `a05-quota`'daki 4 Pod hemen sayıldı. Ortak havuzda 2 Pod'luk yer kaldı.

```bash
oc create deployment filler-b --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --replicas=3 -n a05-quota-b
```

```bash
oc get deployment filler-b -n a05-quota-b
```

`READY 2/3`. `a05-quota-b`'de kendi kotası yok; sınırı küme kotası koydu.

```bash
oc get events -n a05-quota-b --field-selector reason=FailedCreate -o custom-columns=MESSAGE:.message
```

Beklenen (kısaltılmış):

```text
Error creating: pods "filler-b-58b4464fdb-bn7vs" is forbidden: exceeded quota: a05-team, requested: pods=1, used: pods=6, limited: pods=6
```

```bash
oc get appliedclusterresourcequota -n a05-quota-b
```

Beklenen:

```text
NAME       LABELS SELECTOR   ANNOTATIONS SELECTOR
a05-team   team=a05          <none>
```

ClusterResourceQuota küme genelinde bir nesnedir ve proje kullanıcıları onu okuyamaz. Projede `view`, `edit` veya `admin` rolü olan herkes ise kendi projesine uygulanan kotayı `appliedclusterresourcequota` ile görür; üç rol de bu kaynağı okur.

### 7. Aynısı Web Console'da

5. adımdan sonraki durum. Console'da **Administration → ResourceQuotas**'ı açın (Project: `a05-quota`) ve `a05-compute`'a tıklayın:

![Kota kullanımı](images/01-console-quota.png)

1. `oc describe quota`'nın `Used/Hard` sütunları burada halka olarak görünür. `pods` 4/4 dolu; CPU ve bellek limitin altında. Yeni Pod'u engelleyen, bu tek dolu kalem.

**Workloads → Deployments → filler**:

![filler 5 yerine 3 Pod'da](images/02-console-filler-scaling.png)

1. `3 Scaling to 5`: Deployment 5 Pod istiyor, kota ancak 3'üne yer bırakıyor.
2. Durum `Updating` olarak kalır. Nedeni sayfanın en altındaki **Conditions** tablosunda yazar: `FailedCreate` satırında `exceeded quota: a05-compute ... limited: pods=4` (5. adımdaki `oc get events` iletisinin aynısı).

## Temizlik

```bash
oc delete clusterresourcequota a05-team
```

```bash
oc delete project a05-quota a05-quota-b
```

```bash
oc get clusterresourcequota
```

`No resources found`. ResourceQuota ve LimitRange projeyle birlikte silindi; ClusterResourceQuota küme genelinde olduğu için ayrıca silindi.
