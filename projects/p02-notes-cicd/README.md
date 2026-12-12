# P02 — Proje: Notlar Uygulaması için CI/CD (Tekton + Argo CD)

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `tkn`, `curl`, `openssl`; OpenShift Pipelines, OpenShift GitOps; `applications/notes-app` + P01 manifest'leri | 443 (Route, edge TLS) |

## Amaç

P01'de notlar uygulamasını elle kurdunuz. Burada aynı uygulamayı iki otomasyona bırakırsınız:

- **Argo CD (CD):** Uygulamanın tanımını, yani P01'in `manifests/` klasörünü Git'ten okur ve kümede tutar.
- **Tekton (CI):** Kodu test eder, iki image'ı paralel build eder ve yeni image'ların dağıtıldığını doğrular.
- Bu iki otomasyon kümede aynı Deployment'lara dokunur. Birbirlerinin değişikliğini geri almamaları için `ignoreDifferences` kullanılır.
- Her şey bir kabul testiyle (`verify.sh`) doğrulanır.

## Ön Koşullar

- P01, I10 ve A10 tamamlanmış olmalı. OpenShift Pipelines ve OpenShift GitOps kümede kurulu olmalı (I10 1. adım, A10 1. adım).
- `tkn` istemcisi (I10 1. adım).
- Küme yöneticisi ister: `Application` nesneleri `openshift-gitops` projesinde durur. OpenShift Local'da `kubeadmin` ile çalışın.

## Mimari ve Çalışma Modeli

```mermaid
flowchart LR
    subgraph Git["GitHub · new-openshift"]
        M["projects/p01-notes-production/manifests"]
        C["applications/notes-app<br/>api + frontend"]
    end
    M --> AR["Argo CD<br/>Application p02-notes"]
    AR -->|Deployment, Service, Route,<br/>PVC, HPA, NetworkPolicy| NS["Proje p02-notes"]
    C --> PR["Tekton<br/>Pipeline notes-app"]
    PR -->|buildah push| IS["ImageStream<br/>notes-api, notes-frontend"]
    IS -->|image tetikleyicisi| NS
    S["Secret notes-db<br/>elle, Git'te değil"] -.-> NS
```

Kümede kim neyi değiştirir:

| Alan | Kaynağı | Değiştiren |
|---|---|---|
| Deployment, Service, Route, PVC, HPA, NetworkPolicy | Git (`manifests/`) | Argo CD |
| Deployment'taki `image` | ImageStream | Tetikleyici (`image.openshift.io/triggers`), her build'den sonra |
| `notes-api`'nin `replicas` değeri | HPA | HorizontalPodAutoscaler, yüke göre |
| Secret `notes-db` | Elle | Siz; parola Git'e girmez |

Git'teki `api.yaml` `image: notes-api:latest` der, kümede ise `...notes-api@sha256:...` yazar. Argo CD bu farkı varsayılan olarak sapma sayar ve geri almaya çalışır. 5. adımda bunu kendiniz göreceksiniz.

## Adım Adım Uygulama Rehberi

### 1. Proje ve Secret

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

```bash
cd ~/openshift/projects/p02-notes-cicd
```

```bash
oc new-project p02-notes
```

```bash
oc label namespace p02-notes argocd.argoproj.io/managed-by=openshift-gitops
```

```bash
until oc get sa pipeline >/dev/null 2>&1; do sleep 2; done; oc get sa pipeline
```

Veritabanı parolası Git'e girmez; Secret'ı elle oluşturun:

```bash
oc create secret generic notes-db --from-literal=USER=notes --from-literal=DATABASE=notes --from-literal=PASSWORD=$(openssl rand -hex 12)
```

> **Not:** Gerçek projelerde Secret'lar da Git'ten yönetilir, ama şifrelenmiş olarak. Bunun için Sealed Secrets veya External Secrets Operator kullanılır.

### 2. Argo CD Application

```bash
cat gitops/application.yaml
```

- `path: projects/p01-notes-production/manifests`: P01'de `oc apply` ile uyguladığınız dosyaların aynısı. Bu kez Argo CD uygular.
- `ignoreDifferences`: `notes-api` ve `notes-frontend`'in container image'ları ile `notes-api`'nin `replicas` değeri karşılaştırmaya girmez.
- `RespectIgnoreDifferences=true`: Senkron sırasında da bu alanlara dokunulmaz. Bu seçenek olmadan senkron, alanları yine Git'teki değere yazar.

```bash
oc apply -f gitops/application.yaml
```

```bash
oc get application p02-notes -n openshift-gitops; oc get pods
```

Beklenen (yarım dakika kadar sonra):

```text
NAME        SYNC STATUS   HEALTH STATUS
p02-notes   Synced        Degraded
NAME                              READY   STATUS         RESTARTS   AGE
notes-api-5559b87fb-cp2g8         0/1     ErrImagePull   0          38s
notes-api-5559b87fb-h9b2t         0/1     ErrImagePull   0          38s
notes-db-68c7ccb785-2d7pf         1/1     Running        0          38s
notes-frontend-677b8dd5c6-78wzp   0/1     ErrImagePull   0          38s
```

Bu beklenen bir durum: Tanım kümede (`Synced`) ama image'lar henüz build edilmedi. `notes-api:latest` adında bir ImageStream olmadığı için CRI-O adı Docker Hub'da arıyor ve bulamıyor (`Degraded`). Veritabanı hazır imajla çalışıyor.

### 3. Pipeline

```bash
cat pipeline/pipeline.yaml
```

I10'daki Pipeline'dan farkları:

- `build-api` ve `build-frontend` ikisi de yalnız `runAfter: [test-api]` der. Bu yüzden aynı anda çalışırlar.
- Deploy Task'ı yok. Deployment'ları Argo CD oluşturdu, yeni image'ı tetikleyici yazar.
- `wait-rollout`: Her Deployment'ın image'ı build'in ürettiği özete (digest) dönene kadar bekler, sonra rollout'un bitmesini bekler. Pipeline, uygulama yeni sürümle çalışmadan `Succeeded` olmaz.

```bash
oc apply -f pipeline/pvc.yaml -f pipeline/task-unit-test.yaml -f pipeline/pipeline.yaml
```

```bash
oc create -f pipeline/pipelinerun.yaml
```

```bash
tkn pipelinerun logs --last -f | grep -E 'unittest\] (Ran|OK)|Successfuly built|wait-rollout'
```

Beklenen (4 dakika kadar):

```text
[test-api : unittest] Ran 39 tests in 0.009s
[test-api : unittest] OK
[build-frontend : build] ---> Phase: Successfuly built container image 'image-registry.openshift-image-registry.svc:5000/p02-notes/notes-frontend:latest' ('sha256:5fb315cfd7ecd56b0aeb5ab0a51d1d2b4f06db8a0a2d9c8f9f4eee5cac629ca0')...
[build-api : build] ---> Phase: Successfuly built container image 'image-registry.openshift-image-registry.svc:5000/p02-notes/notes-api:latest' ('sha256:da0fa4261d33e30e2218ace250408e35594d980638038fc6a21157752fd0ed8c')...
[wait-rollout : oc] Running Script /scripts/oc-client.sh
[wait-rollout : oc] notes-api -> image-registry.openshift-image-registry.svc:5000/p02-notes/notes-api@sha256:da0fa4261d33e30e2218ace250408e35594d980638038fc6a21157752fd0ed8c
[wait-rollout : oc] Waiting for deployment "notes-api" rollout to finish: 1 old replicas are pending termination...
[wait-rollout : oc] deployment "notes-api" successfully rolled out
[wait-rollout : oc] notes-frontend -> image-registry.openshift-image-registry.svc:5000/p02-notes/notes-frontend@sha256:5fb315cfd7ecd56b0aeb5ab0a51d1d2b4f06db8a0a2d9c8f9f4eee5cac629ca0
[wait-rollout : oc] deployment "notes-frontend" successfully rolled out
```

```bash
tkn pipelinerun describe --last | sed -n '/Taskruns/,$p'
```

Beklenen:

```text
Taskruns

 NAME                             TASK NAME        STARTED          DURATION   STATUS
 notes-app-4m7s4-wait-rollout     wait-rollout     10 seconds ago   9s         Succeeded
 notes-app-4m7s4-build-api        build-api        1 minute ago     1m38s      Succeeded
 notes-app-4m7s4-build-frontend   build-frontend   1 minute ago     39s        Succeeded
 notes-app-4m7s4-test-api         test-api         1 minute ago     7s         Succeeded
 notes-app-4m7s4-fetch            fetch            2 minutes ago    34s        Succeeded
```

İki build aynı anda başladı; toplam süre uzun olanınki (`build-api`) kadar.

### 4. İki Otomasyon Birlikte

```bash
oc get application p02-notes -n openshift-gitops; oc get deployment
```

Beklenen:

```text
NAME        SYNC STATUS   HEALTH STATUS
p02-notes   Synced        Healthy
NAME             READY   UP-TO-DATE   AVAILABLE   AGE
notes-api        2/2     2            2           3m9s
notes-db         1/1     1            1           3m9s
notes-frontend   1/1     1            1           3m9s
```

İlk dakikada `Degraded` görürseniz bekleyin. HPA ilk CPU ölçümünü alana kadar Argo CD onu sağlıksız sayar.

Kümede çalışan image, Git'tekiyle aynı değil:

```bash
oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

Beklenen:

```text
image-registry.openshift-image-registry.svc:5000/p02-notes/notes-api@sha256:da0fa4261d33e30e2218ace250408e35594d980638038fc6a21157752fd0ed8c
```

Yine de Application `Synced`: Bu alan `ignoreDifferences` ile karşılaştırma dışında. Argo CD'nin yönettiği on nesnenin durumu:

```bash
oc get application p02-notes -n openshift-gitops -o jsonpath='{range .status.resources[*]}{.kind}/{.name} {.status} {.health.status}{"\n"}{end}'
```

Beklenen:

```text
PersistentVolumeClaim/notes-db Synced Healthy
Service/notes-api Synced Healthy
Service/notes-db Synced Healthy
Service/notes-frontend Synced Healthy
Deployment/notes-api Synced Healthy
Deployment/notes-db Synced Healthy
Deployment/notes-frontend Synced Healthy
HorizontalPodAutoscaler/notes-api Synced Healthy
NetworkPolicy/notes-db-from-api Synced 
Route/notes-frontend Synced Healthy
```

### 5. ignoreDifferences Olmasaydı

`ignoreDifferences`'ı Application'dan kaldırın:

```bash
oc patch application p02-notes -n openshift-gitops --type json -p '[{"op":"remove","path":"/spec/ignoreDifferences"}]'
```

Bir dakika boyunca 10 saniyede bir Application'ın durumuna, image'a ve Deployment'ın sürüm sayacına (`generation`) bakın:

```bash
for i in 1 2 3 4 5 6; do sleep 10; echo "t=${i}0s app=$(oc get application p02-notes -n openshift-gitops -o jsonpath='{.status.sync.status}') gen=$(oc get deployment notes-api -o jsonpath='{.metadata.generation}')"; done
```

Beklenen:

```text
t=10s app=OutOfSync gen=6
t=20s app=OutOfSync gen=8
t=30s app=OutOfSync gen=8
t=40s app=OutOfSync gen=10
t=50s app=OutOfSync gen=10
t=60s app=OutOfSync gen=10
```

Olan şu:

1. Argo CD, Git'teki `image: notes-api:latest`'i yazar (`generation` +1).
2. Tetikleyici bunu hemen yeniden özetle değiştirir (`generation` +1).
3. Argo CD farkı yine görür ve aynı turu tekrarlar.

Pod'lar etkilenmez, çünkü tetikleyici Pod şablonunu aynı değere geri getirir. Ama Application hiçbir zaman `Synced` olmaz ve gerçek bir sapma bu gürültünün içinde fark edilmez.

`ignoreDifferences`'ı geri getirin:

```bash
oc apply -f gitops/application.yaml
```

```bash
oc get application p02-notes -n openshift-gitops
```

Beklenen:

```text
NAME        SYNC STATUS   HEALTH STATUS
p02-notes   Synced        Healthy
```

### 6. Kabul Testi

```bash
bash verify.sh
```

Beklenen:

```text
PASS  application/p02-notes is Synced
PASS  application/p02-notes is Healthy
PASS  application/p02-notes syncs automatically with self-heal
PASS  the last notes-app PipelineRun succeeded
PASS  deployment/notes-api runs the image from build-api
PASS  deployment/notes-frontend runs the image from build-frontend
PASS  https://notes-frontend-p02-notes.apps-crc.testing/ returns 200
PASS  a new note is stored
PASS  notes-frontend cannot reach notes-db:5432

All checks passed.
```

`runs the image from build-api` kontrolü, çalışan Deployment'taki özeti son PipelineRun'ın `build-api` TaskRun'ının `IMAGE_DIGEST` sonucuyla karşılaştırır. Bir image'ın hangi koddan, hangi çalıştırmayla üretildiği böyle izlenir.

### 7. Aynısı Web Console'da

Console'da **Pipelines → PipelineRuns**'ı açın (Project: `p02-notes`) ve çalıştırmaya tıklayın:

![notes-app PipelineRun'ı](images/01-console-pipelinerun.png)

1. `build-api` ve `build-frontend` yan yana: Aynı anda çalıştılar.
2. `wait-rollout` ikisini de bekler.

**GitOps → Applications → p02-notes** sayfasında **Sync Status** sekmesini açıp aşağı kaydırın:

![p02-notes son senkronu](images/02-console-application-sync.png)

1. On nesnenin hepsi `Synced`.
2. `notes-api` ve `notes-frontend` Deployment'larının image'ları kümede Git'tekinden farklı, ama `ignoreDifferences` sayesinde `Synced` sayılıyorlar.
3. P01'deki NetworkPolicy de Git'ten geliyor.

### 8. Kendiniz Deneyin

1. **Push ile CI:** I10'daki `triggers.yaml`'ı bu Pipeline için uyarlayın (`pipelineRef: notes-app`, `generateName: notes-app-push-`). Sahte bir push olayıyla Pipeline'ı başlatın ve `verify.sh`'nin yine geçtiğini gösterin.
2. **Git ile değişiklik:** Depoyu çatallayın (fork). Application'ı çatalınıza çevirin ve `projects/p01-notes-production/manifests/hpa.yaml`'da `maxReplicas`'ı 6 yapıp push edin. Değişikliğin elle `oc` komutu olmadan kümeye geldiğini gösterin.
3. **Replicas:** `notes-api` için `/spec/replicas` satırını `ignoreDifferences`'tan çıkarın. B12'deki yük üreticisiyle HPA'yı 4 kopyaya çıkarın ve Argo CD'nin ne yaptığını açıklayın.

## Temizlik

Application'ı, yönettiği nesnelerle birlikte silin:

```bash
oc patch application p02-notes -n openshift-gitops --type merge -p '{"metadata":{"finalizers":["resources-finalizer.argocd.argoproj.io"]}}'
```

```bash
oc delete application p02-notes -n openshift-gitops
```

```bash
oc delete project p02-notes
```

OpenShift Local'da PVC'ler silinince arkalarında `Released` durumda PersistentVolume'ler kalır (B10). Bunları yönetici olarak silebilirsiniz:

```bash
oc get pv | grep Released
```
