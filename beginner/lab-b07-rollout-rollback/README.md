# B07 — Rollout, Ölçekleme ve Geri Alma

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `ghcr.io/hakanbayraktar/hello-web:v3` | Route (443) |

## Amaç

- Deployment'ı ölçeklemek ve yeni sürümü kesintisiz yayınlamak.
- Bozuk bir sürümün eski Pod'ları neden bozmadığını görmek.
- `oc rollout undo` ile önceki sürüme dönmek.

## Ön Koşullar

- B05 ve B06 tamamlanmış olmalı (Deployment, Service ve Route).
- OpenShift Local'da komutları VM'de çalıştırın; Developer Sandbox'ta kendi terminalinizden.

## Mimari ve Çalışma Modeli

Deployment Pod'ları doğrudan yönetmez. Her sürüm için bir ReplicaSet açar; yeni ReplicaSet büyürken eskisi küçülür. Eski ReplicaSet silinmez, 0 Pod ile saklanır ve geri alma onu yeniden büyütür.

```mermaid
flowchart LR
    U["curl"] --> R["Route web<br/>(edge TLS)"] --> S["Service web"]
    S --> P1[Pod] & P2[Pod] & P3[Pod]
    D["Deployment web"] --> RS2["ReplicaSet v2<br/>3 Pod"]
    D --> RS1["ReplicaSet v1<br/>0 Pod"]
    RS2 --> P1 & P2 & P3
```

## Adım Adım Uygulama Rehberi

### 1. Proje ve Uygulama

```bash
cd ~/openshift/beginner/lab-b07-rollout-rollback
```

```bash
oc new-project b07-rollout
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

```bash
cat starter/deployment.yaml
```

Üç kopya, `APP_VERSION=v1` ortam değişkeni ve `/healthz` adresine bakan bir hazırlık kontrolü (readiness probe) tanımlıdır.

```bash
oc apply -f starter/deployment.yaml
```

```bash
oc rollout status deployment/web --timeout=120s
```

`successfully rolled out` yazınca hazırdır.

```bash
oc get deployment,replicaset,pods
```

Deployment `READY 3/3`; tek bir ReplicaSet ve adları onunla başlayan üç Pod görürsünüz.

### 2. Service ve Route

```bash
oc expose deployment web --port=8080
```

```bash
oc create route edge web --service=web
```

`edge`: TLS router'da sonlanır; tarayıcı HTTPS ile bağlanır, router Pod'a HTTP ile gider.

```bash
HOST=$(oc get route web -o jsonpath='{.spec.host}')
echo "$HOST"
```

```bash
curl -sk "https://$HOST/"
```

Beklenen:

```text
Merhaba
version: v1
host: web-65f75f7784-xkc7p
```

`host` satırı yanıtı veren Pod'dur; komutu birkaç kez çalıştırırsanız farklı Pod adları görebilirsiniz.

### 3. Ölçekleme

```bash
oc scale deployment/web --replicas=5
```

```bash
oc get pods
```

İki yeni Pod `Pending` veya `ContainerCreating` ile başlar, birkaç saniyede `Running` olur. Ölçekleme yeni ReplicaSet açmaz; aynı ReplicaSet büyür. Tekrar üçe indirin:

```bash
oc scale deployment/web --replicas=3
```

### 4. Yeni Sürüm (Rollout)

Pod şablonundaki her değişiklik yeni bir sürümdür. Ortam değişkenini değiştirin:

```bash
oc set env deployment/web APP_VERSION=v2
```

```bash
oc rollout status deployment/web --timeout=120s
```

Pod'lar birer birer değişir: yeni Pod hazır olmadan eskisi silinmez.

```bash
curl -sk "https://$HOST/"
```

`version: v2` görünür.

```bash
oc get replicaset -o wide
```

İki ReplicaSet vardır: eskisi `DESIRED 0`, yenisi `DESIRED 3`.

```bash
oc rollout history deployment/web
```

`REVISION` 1 ve 2. `CHANGE-CAUSE` `<none>` kalır; burada yalnızca numaralara bakın.

### 5. Bozuk Sürüm

Var olmayan bir image etiketi verin:

```bash
oc set image deployment/web web=ghcr.io/hakanbayraktar/hello-web:v9
```

```bash
oc rollout status deployment/web --timeout=30s
```

30 saniye sonra `error: timed out waiting for the condition`: rollout ilerlemiyor.

```bash
oc get pods
```

Yeni Pod `ImagePullBackOff`; eski üç Pod `Running`. Deployment, yeni Pod hazır olmadığı için eskileri silmez.

```bash
curl -sk "https://$HOST/"
```

Uygulama hâlâ `version: v2` ile yanıt verir: bozuk sürüm kullanıcıya ulaşmadı.

### 6. Geri Alma (Rollback)

```bash
oc rollout undo deployment/web
```

`previously managed with 'oc apply'` uyarısı beklenir: geri alma YAML dosyanızı değiştirmez. Kalıcı düzeltme dosyada yapılıp `oc apply` ile uygulanır.

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc get pods
```

`ImagePullBackOff` Pod'u `Terminating` olur ve listeden çıkar; üç `Running` Pod kalır.

```bash
oc rollout history deployment/web
```

Revizyon 2 listeden çıktı ve aynı şablon `4` numarasıyla geri geldi. `3` bozuk sürümdür.

```bash
curl -sk "https://$HOST/"
```

`version: v2`.

### 7. Aynısı Web Console'da

Console'da sol menüden **Workloads → Deployments → web**'i açın (Project: `b07-rollout`) ve **ReplicaSets** sekmesine geçin. Görüntü 6. adımdaki geri almadan sonraki durumu gösterir:

![web Deployment'ının ReplicaSet'leri](images/01-console-replicasets.png)

1. Her rollout yeni bir ReplicaSet oluşturur; eski ReplicaSet'ler 0 Pod'la saklanır. Geri alma, `v2` ReplicaSet'ini yeniden `3 of 3`'e çıkardı. Bozuk `v9` ReplicaSet'i `0 of 0`'da kaldı.
2. Satırın sonundaki menüde **Rollback**: `oc rollout undo --to-revision` karşılığı. Seçtiğiniz ReplicaSet'in şablonu Deployment'a geri yazılır.

**Pods** sekmesi aynı anda çalışan Pod'ları gösterir; 5. adımdaki `ImagePullBackOff` Pod'u da rollout sürerken burada görünür.

## Temizlik

```bash
oc delete project b07-rollout
```

Developer Sandbox'ta projeyi silmeyin; yalnızca bu labın nesnelerini silin:

```bash
oc delete route,service,deployment web
```
