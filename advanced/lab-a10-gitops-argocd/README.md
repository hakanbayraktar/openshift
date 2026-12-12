# A10 — Argo CD ile GitOps

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`; OpenShift GitOps 1.22 (Argo CD); `ghcr.io/hakanbayraktar/hello-web:v3` | 443 (Route, edge TLS) |

## Amaç

- OpenShift GitOps'u kurmak ve varsayılan Argo CD örneğini tanımak.
- Bir projeyi Argo CD'ye yönettirmek ve Git'teki bir klasörü `Application` ile kümeye bağlamak.
- Elle ve otomatik senkronu (sync) karşılaştırmak.
- Kümede elle yapılan değişikliğin (drift) geri alındığını, silinen nesnenin geri geldiğini görmek.
- Git'ten kaldırılan bir nesnenin kümeden de silindiğini (prune) görmek.

## Ön Koşullar

- A08 (Operator kurulumu) ve B07 (rollout) tamamlanmış olmalı.
- Küme yöneticisi ister: OpenShift Local'da `kubeadmin` ile çalışın. Developer Sandbox'ta Operator ve `openshift-gitops` projesi yönetilemez.

## Mimari ve Çalışma Modeli

Şimdiye kadar kümeyi `oc apply`, `oc scale`, `oc set image` ile siz değiştirdiniz. Kümenin o anki hâlini anlatan tek kayıt, kümenin kendisiydi. GitOps'ta istenen durum (desired state) Git'te durur. Argo CD Git'i ve kümeyi sürekli karşılaştırır:

- İkisi aynıysa uygulama `Synced` olur.
- Farklıysa `OutOfSync` olur. Otomatik senkron açıksa Argo CD kümeyi Git'e benzetir.

Kümeyi değiştirmenin yolu artık Git'e commit atmaktır.

```mermaid
flowchart LR
    G["GitHub<br/>new-openshift<br/>deploy/v1, deploy/v2"] -->|okur| R["repo-server"]
    R --> C["application-controller"]
    C -->|karşılaştırır, uygular| NS["Proje a10-gitops<br/>Deployment, Service, Route, ConfigMap"]
    A["Application a10-web<br/>openshift-gitops"] -.->|kaynak + hedef| C
    U["oc scale / oc delete"] -.->|sapma| NS
```

| Nesne | Ne yapar |
|---|---|
| `Application` | Hangi depodaki hangi klasörün hangi projeye kurulacağı, senkron politikası |
| `openshift-gitops` | Operator'ün kurduğu varsayılan Argo CD örneği; `Application`'lar burada durur |
| `argocd.argoproj.io/managed-by` | Projeye konan etiket; bu Argo CD örneğine projede yetki verir |

Lab'daki uygulama dosyaları depoda durur:

```bash
cd ~/openshift/advanced/lab-a10-gitops-argocd
```

```bash
ls deploy/v1 deploy/v2
```

Beklenen:

```text
deploy/v1:
configmap.yaml  deployment.yaml  route.yaml  service.yaml

deploy/v2:
deployment.yaml  route.yaml  service.yaml
```

`v2`'de Deployment 3 kopya ve `APP_VERSION=v2` taşır, selamlamayı ConfigMap'ten değil kendi içinden alır. ConfigMap yoktur.

## Adım Adım Uygulama Rehberi

### 1. OpenShift GitOps'u Kurma (bir kez)

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

```bash
cat setup/gitops-operator.yaml
```

Operator kendi projesine (`openshift-gitops-operator`) kurulur ve bütün projeleri izler:

```bash
oc apply -f setup/gitops-operator.yaml
```

Operator kurulunca `openshift-gitops` projesinde varsayılan bir Argo CD örneği açar. Sunucusu hazır olana kadar bekleyin (birkaç dakika):

```bash
until oc get deployment openshift-gitops-server -n openshift-gitops >/dev/null 2>&1; do sleep 10; done; oc rollout status deployment/openshift-gitops-server -n openshift-gitops --timeout=300s
```

```bash
oc get pods -n openshift-gitops
```

Beklenen:

```text
NAME                                                          READY   STATUS    RESTARTS   AGE
cluster-c798b4666-pmlff                                       1/1     Running   0          114s
gitops-plugin-56c8dcb588-gc7wr                                1/1     Running   0          113s
openshift-gitops-application-controller-0                     1/1     Running   0          98s
openshift-gitops-applicationset-controller-78f6f65cc7-9n8j6   1/1     Running   0          95s
openshift-gitops-dex-server-dfbc4dc67-zx927                   1/1     Running   0          113s
openshift-gitops-redis-5789d968b6-wmzbr                       1/1     Running   0          99s
openshift-gitops-repo-server-75b5d4ffb4-jlqdk                 1/1     Running   0          99s
openshift-gitops-server-8c866cf7f-shhtk                       1/1     Running   0          99s
```

- `repo-server`: Git'ten dosyaları çeker ve YAML'a çevirir.
- `application-controller`: Git ile kümeyi karşılaştırır ve senkronu yapar.
- `server`: Argo CD'nin web arayüzü ve API'si.
- `dex-server`: Argo CD'ye OpenShift hesabıyla girişi sağlar.

Console eklentisini açın (Console'dan kurarken bu, kurulum formundaki **Console plugin: Enable** seçeneğidir). Console Pod'u yeniden başlar; tekrar giriş yaparsınız:

```bash
oc patch consoles.operator.openshift.io cluster --type=json -p '[{"op":"add","path":"/spec/plugins/-","value":"gitops-plugin"}]'
```

### 2. Projeyi Argo CD'ye Yönettirme

```bash
oc new-project a10-gitops
```

Argo CD'nin bu projede nesne oluşturabilmesi için projeyi etiketleyin:

```bash
oc label namespace a10-gitops argocd.argoproj.io/managed-by=openshift-gitops
```

Operator, etiketi görünce Argo CD'nin hesaplarına bu projede yetki verir:

```bash
oc get rolebindings -n a10-gitops | grep gitops
```

Beklenen:

```text
openshift-gitops-argocd-application-controller   Role/openshift-gitops-argocd-application-controller   5s
openshift-gitops-argocd-server                   Role/openshift-gitops-argocd-server                   5s
```

Etiket olmadan senkron, yetki hatasıyla başarısız olur.

### 3. Application

```bash
cat setup/application.yaml
```

- `source`: Depo, dal (`targetRevision`) ve klasör (`path`).
- `destination`: Nesnelerin kurulacağı küme ve proje. `https://kubernetes.default.svc`, Argo CD'nin çalıştığı kümenin kendisidir.
- `syncPolicy` yok: Argo CD farkı görür ama kendiliğinden düzeltmez.

```bash
oc apply -f setup/application.yaml
```

```bash
oc get application a10-web -n openshift-gitops
```

Beklenen (ilk saniyelerde `Unknown` görürseniz tekrar çalıştırın):

```text
NAME      SYNC STATUS   HEALTH STATUS
a10-web   OutOfSync     Missing
```

Argo CD Git'teki dört nesneyi okudu; hiçbiri kümede yok:

```bash
oc get application a10-web -n openshift-gitops -o jsonpath='{range .status.resources[*]}{.kind}/{.name} {.status}{"\n"}{end}'
```

Beklenen:

```text
ConfigMap/web-greeting OutOfSync
Service/web OutOfSync
Deployment/web OutOfSync
Route/web OutOfSync
```

```bash
oc get deployment,service,route,configmap -l app=web -n a10-gitops
```

Beklenen:

```text
No resources found in a10-gitops namespace.
```

### 4. Elle Senkron

Senkronu başlatmak için Application'a bir işlem (`operation`) yazın. Argo CD arayüzündeki **Sync** düğmesi de aynısını yapar:

```bash
oc patch application a10-web -n openshift-gitops --type merge -p '{"operation":{"sync":{}}}'
```

```bash
oc get application a10-web -n openshift-gitops
```

Beklenen (birkaç saniye sonra):

```text
NAME      SYNC STATUS   HEALTH STATUS
a10-web   Synced        Healthy
```

```bash
oc get deployment,route,configmap -l app=web -n a10-gitops
```

Beklenen:

```text
NAME                  READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/web   2/2     2            2           24s

NAME                           HOST/PORT                         PATH   SERVICES   PORT   TERMINATION     WILDCARD
route.route.openshift.io/web   web-a10-gitops.apps-crc.testing          web        http   edge/Redirect   None

NAME                     DATA   AGE
configmap/web-greeting   1      24s
```

```bash
curl -sk https://$(oc get route web -n a10-gitops -o jsonpath='{.spec.host}')/
```

Beklenen:

```text
Merhaba GitOps
version: v1
host: web-78c4446859-sn2r6
uid: 1001280000 gid: 0
visits: 1
```

`Merhaba GitOps` ConfigMap'ten geliyor.

### 5. Sapma (Drift)

Birisi kümede elle değişiklik yapsın:

```bash
oc scale deployment web --replicas=5 -n a10-gitops
```

```bash
oc get application a10-web -n openshift-gitops; oc get deployment web -n a10-gitops
```

Beklenen:

```text
NAME      SYNC STATUS   HEALTH STATUS
a10-web   OutOfSync     Healthy
NAME   READY   UP-TO-DATE   AVAILABLE   AGE
web    5/5     5            5           57s
```

Argo CD farkı gördü ve uygulamayı `OutOfSync` olarak işaretledi; farklı olan nesne:

```bash
oc get application a10-web -n openshift-gitops -o jsonpath='{range .status.resources[?(@.status=="OutOfSync")]}{.kind}/{.name}{"\n"}{end}'
```

Beklenen:

```text
Deployment/web
```

Senkron politikası olmadığı için 5 kopya yerinde kalır. Uygulama sağlıklıdır (`Healthy`) ama Git'teki tanımla aynı değildir.

### 6. Otomatik Senkron ve Kendini Onarma

```bash
oc patch application a10-web -n openshift-gitops --type merge -p '{"spec":{"syncPolicy":{"automated":{"prune":true,"selfHeal":true}}}}'
```

- `automated`: Git'te değişiklik olunca Argo CD kendiliğinden senkron yapar.
- `selfHeal`: Kümede elle yapılan değişikliği de geri alır.
- `prune`: Git'ten kaldırılan nesneyi kümeden siler (7. adım).

```bash
oc get application a10-web -n openshift-gitops; oc get deployment web -n a10-gitops
```

Beklenen (birkaç saniye sonra):

```text
NAME      SYNC STATUS   HEALTH STATUS
a10-web   Synced        Healthy
NAME   READY   UP-TO-DATE   AVAILABLE   AGE
web    2/2     2            2           78s
```

Kopya sayısı Git'teki değere (2) döndü. Bir kez daha ölçekleyip izleyin:

```bash
oc scale deployment web --replicas=5 -n a10-gitops; oc get deployment web -n a10-gitops; sleep 10; oc get deployment web -n a10-gitops
```

Beklenen:

```text
deployment.apps/web scaled
NAME   READY   UP-TO-DATE   AVAILABLE   AGE
web    2/5     5            2           79s
NAME   READY   UP-TO-DATE   AVAILABLE   AGE
web    2/2     2            2           89s
```

Bir nesneyi silin:

```bash
oc delete service web -n a10-gitops; sleep 10; oc get service web -n a10-gitops
```

Beklenen:

```text
service "web" deleted from a10-gitops namespace
NAME   TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)    AGE
web    ClusterIP   10.217.5.175   <none>        8080/TCP   9s
```

Service yeni bir IP ile geri geldi (`AGE 9s`). Bu projede kalıcı bir değişiklik yapmanın tek yolu artık Git'tir.

### 7. Git'teki Değişiklik ve Budama

Gerçek bir ekipte yeni sürüm bir commit'tir: `deploy/` altındaki dosyalar değişir, Argo CD yeni commit'i görür ve uygular. Bu depoya push yetkiniz olmadığı için aynı etkiyi Application'ın izlediği klasörü `v2` ile değiştirerek yaratın:

```bash
diff -r deploy/v1 deploy/v2
```

```bash
oc patch application a10-web -n openshift-gitops --type merge -p '{"spec":{"source":{"path":"advanced/lab-a10-gitops-argocd/deploy/v2"}}}'
```

```bash
oc get application a10-web -n openshift-gitops; oc get deployment web -n a10-gitops; oc get configmap web-greeting -n a10-gitops
```

Beklenen (yarım dakika kadar sonra):

```text
NAME      SYNC STATUS   HEALTH STATUS
a10-web   Synced        Healthy
NAME   READY   UP-TO-DATE   AVAILABLE   AGE
web    3/3     3            3           2m10s
Error from server (NotFound): configmaps "web-greeting" not found
```

```bash
curl -sk https://$(oc get route web -n a10-gitops -o jsonpath='{.spec.host}')/
```

Beklenen:

```text
Merhaba GitOps v2
version: v2
host: web-c86b59db9-rdczz
uid: 1001280000 gid: 0
visits: 1
```

Son senkronda her nesneye ne yapıldığını okuyun:

```bash
oc get application a10-web -n openshift-gitops -o jsonpath='{range .status.operationState.syncResult.resources[*]}{.kind}/{.name} {.status} {.message}{"\n"}{end}'
```

Beklenen:

```text
ConfigMap/web-greeting Pruned pruned
Service/web Synced service/web unchanged
Deployment/web Synced deployment.apps/web configured
Route/web Synced route.route.openshift.io/web unchanged
```

`v2`'de olmayan ConfigMap silindi (`Pruned`). `prune: true` olmasaydı ConfigMap kümede sahipsiz kalırdı ve Argo CD onu `OutOfSync` olarak gösterirdi.

### 8. Aynısı Web Console'da

Console'da sol menüden **GitOps → Applications**'ı açın (Project: `openshift-gitops`) ve `a10-web`'e tıklayın:

![a10-web Application'ı](images/01-console-application.png)

1. **Health Status** ve **Current Sync Status**: `Healthy` ve `Synced`. Yanındaki `372b78c`, uygulanan commit'tir.
2. **Target Revision**: İzlenen dal.
3. **Argo CD** bağlantısı: Argo CD'nin kendi arayüzünü açar. **LOG IN VIA OPENSHIFT** ile OpenShift hesabınızla girersiniz. Argo CD içinde ne yapabileceğinizi Argo CD'nin kendi rolleri belirler; varsayılan örnekte yönetici rolü `cluster-admins` grubuna verilmiştir.

**Resources** sekmesinde Application'ın yönettiği nesneler bir grafik olarak görünür:

![a10-web kaynakları](images/02-console-resources.png)

1. Application.
2. Yönettiği üç nesne: Service, Deployment, Route. `v2`'ye geçince ConfigMap grafikten de çıktı.
3. Kalp simgesi sağlığı, onay işareti senkronu gösterir.

**Sync Status** sekmesinde son senkronun sonucu vardır:

![Son senkron](images/03-console-sync-pruned.png)

1. **Initiated By**: `automated sync policy`. Bu senkronu siz değil, otomatik politika başlattı.
2. `web-greeting` ConfigMap'i `Pruned`.
3. Deployment `configured`: Kopya sayısı ve ortam değişkenleri değişti.

### 9. Kendiniz Deneyin

1. Depoyu GitHub'da kendi hesabınıza çatallayın (fork). Application'ın `repoURL`'ini kendi çatalınıza çevirin ve `deploy/v2/deployment.yaml`'da `replicas`'ı 4 yapıp push edin. Argo CD depoyu varsayılan olarak 3 dakikada bir yoklar. Değişikliğin elle hiçbir `oc` komutu olmadan kümeye geldiğini gösterin.
2. `selfHeal`'i kapatıp (`"selfHeal": false`) Deployment'ı ölçekleyin. `automated` açık olduğu hâlde 5 kopya neden geri alınmıyor? Ne zaman alınır?
3. `deploy/v2`'ye kendi çatalınızda bir ConfigMap ekleyin. Sonra silip push edin ve `prune: false` ile `prune: true` arasındaki farkı gösterin.

## Temizlik

Application'ı silmek, varsayılan olarak yönettiği nesneleri silmez. Nesnelerin de silinmesi için önce bir sonlandırıcı (finalizer) ekleyin:

```bash
oc patch application a10-web -n openshift-gitops --type merge -p '{"metadata":{"finalizers":["resources-finalizer.argocd.argoproj.io"]}}'
```

```bash
oc delete application a10-web -n openshift-gitops
```

```bash
oc get deployment,service,route -n a10-gitops
```

Beklenen:

```text
No resources found in a10-gitops namespace.
```

```bash
oc delete project a10-gitops
```

OpenShift GitOps'u kümede bırakın; P02 de kullanır. Tamamen kaldırmak isterseniz A08'deki sırayı izleyin: önce Subscription'ı, sonra `oc get csv -n openshift-gitops-operator` ile adını bulduğunuz `openshift-gitops-operator.v...` CSV'sini silin.
