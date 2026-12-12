# A08 — Operator Kurulumu ve Yönetimi

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, Web Console, `curl` | API (6443), Router (443) |

## Amaç

- Software Catalog'dan bir Operator'ü tek projeye kurmak ve OLM'nin oluşturduğu nesneleri (Subscription, InstallPlan, ClusterServiceVersion) okumak.
- Operator'ün getirdiği yeni API ile bir uygulama örneği oluşturmak ve Operator'ün istenen durumu nasıl koruduğunu görmek.
- Operator'ü Console'dan kaldırmak, YAML ve elle onaylanan InstallPlan ile CLI'dan yeniden kurmak ve kümede iz bırakmadan temizlemek.

## Ön Koşullar

- A05 tamamlanmış olmalı.
- Operator kurmak küme yöneticisi ister: OpenShift Local'da `kubeadmin` ile çalışın. Developer Sandbox'ta Operator kurulamaz.
- Lab, topluluk (Community) kataloğundaki Grafana Operator'ü kullanır; Grafana'yı bilmeniz gerekmez.

## Mimari ve Çalışma Modeli

Operator, bir uygulamayı kurup işleten bilgiyi koda dönüştüren bir denetleyicidir (controller): sizin yazdığınız özel kaynağı (Custom Resource, CR) izler ve gereken Deployment, Service, Route gibi nesneleri oluşturup bozulursa düzeltir. Operator'leri kümede Operator Yaşam Döngüsü Yöneticisi (Operator Lifecycle Manager, OLM) kurar ve günceller.

```mermaid
flowchart LR
    C["CatalogSource<br/>community-operators"] --> S["Subscription<br/>kanal v5"]
    S --> I["InstallPlan<br/>onay"]
    I --> V["ClusterServiceVersion<br/>CRD + Operator Deployment"]
    CR["Grafana CR"] --> O["Operator Pod"]
    V --> O
    O --> D["Deployment + Service + Route"]
```

## Adım Adım Uygulama Rehberi

### 1. Projeyi Açma

```bash
cd ~/openshift/advanced/lab-a08-operators
```

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

```bash
oc new-project a08-operators
```

### 2. Console'dan Operator Kurma

Web Console'a `kubeadmin` ile girin ve **Ecosystem → Software Catalog** sayfasını açın:

![Software Catalog](images/01-software-catalog.png)

1. **Ecosystem** menüsü.
2. **Software Catalog**.
3. Proje olarak `a08-operators` seçili olmalı.

Arama kutusuna `grafana` yazın:

![Grafana araması](images/02-search-grafana.png)

1. Arama kutusu.
2. **Grafana Operator** kartına tıklayın.

![Operator paneli](images/03-operator-panel.png)

1. Kanal (channel) ve sürüm: Operator güncellemeleri bu kanaldan gelir.
2. Topluluk Operator'ü uyarısı: Red Hat desteği yoktur.
3. **Install**.

![Kurulum modu](images/04-install-mode.png)

1. Güncelleme kanalı `v5`.
2. **A specific namespace on the cluster**: Operator yalnızca bu projeyi izler.
3. Kurulacağı proje `a08-operators`.

Sayfayı aşağı kaydırın:

![Onay ve kurulum](images/05-approval-install.png)

1. **Update approval: Automatic**: yeni sürümler kendiliğinden kurulur.
2. **Install**.

![Kurulum tamam](images/06-installed.png)

1. Yeşil işaret: kurulum bitti (yaklaşık 30 saniye).
2. **View installed Operators in Namespace a08-operators**.

![Kurulu Operator'ler](images/07-installed-operators.png)

1. Operator yalnızca `a08-operators` projesini yönetir.
2. Durum `Succeeded`.
3. Operator'ün kümeye eklediği API'ler.

### 3. Kurulumun Arkasındaki Nesneler

Console'daki form arka planda birkaç nesne oluşturdu:

```bash
oc get operatorgroup,subscription,installplan
```

Beklenen:

```text
NAME                                                     AGE
operatorgroup.operators.coreos.com/a08-operators-mn4h2   17s

NAME                                                 PACKAGE            SOURCE                CHANNEL
subscription.operators.coreos.com/grafana-operator   grafana-operator   community-operators   v5

NAME                                             CSV                        APPROVAL    APPROVED
installplan.operators.coreos.com/install-cbp52   grafana-operator.v5.26.0   Automatic   true
```

OperatorGroup, Operator'ün hangi projeleri izleyeceğini; Subscription, hangi katalogdan hangi kanalı takip edeceğini söyler. InstallPlan, kurulacak sürümün onayıdır. Kurulan sürümün kendisi ClusterServiceVersion (CSV) nesnesidir:

```bash
oc get csv
```

Beklenen:

```text
NAME                       DISPLAY            VERSION   RELEASE   REPLACES                   PHASE
grafana-operator.v5.26.0   Grafana Operator   5.26.0              grafana-operator.v5.21.2   Succeeded
```

Operator'ün kendisi sıradan bir Deployment'tır:

```bash
oc get pods
```

Beklenen:

```text
NAME                                                     READY   STATUS    RESTARTS   AGE
grafana-operator-controller-manager-v5-9fd7b78b7-p7vgm   1/1     Running   0          95s
```

### 4. Operator'ün Getirdiği API

CSV, kümeye özel kaynak tanımları (CustomResourceDefinition, CRD) ekledi:

```bash
oc api-resources --api-group=grafana.integreatly.org
```

Beklenen (kısaltıldı):

```text
NAME                     SHORTNAMES   APIVERSION                        NAMESPACED   KIND
grafanadashboards                     grafana.integreatly.org/v1beta1   true         GrafanaDashboard
grafanadatasources                    grafana.integreatly.org/v1beta1   true         GrafanaDatasource
grafanas                              grafana.integreatly.org/v1beta1   true         Grafana
```

Bu API'ler de `oc explain` ile okunur:

```bash
oc explain grafana.spec.route
```

Console'da aynı API'ler Operator sayfasında sekme olarak görünür. **Installed Operators → Grafana Operator** sayfasını açın:

![Operator ayrıntıları](images/08-operator-details.png)

1. Her API için bir sekme; `Grafana` sekmesi sağ oktan sonra gelir.
2. **Create instance** ile formdan da örnek oluşturulabilir.

### 5. Grafana Örneği Oluşturma

Operator'e "bir Grafana istiyorum, Route'u HTTPS olsun" diyen kaynak:

```bash
cat starter/grafana.yaml
```

```bash
oc apply -f starter/grafana.yaml
```

Operator Grafana'yı kurup ayağa kaldırana kadar bekleyin:

```bash
oc wait grafana/grafana --for=jsonpath='{.status.stageStatus}'=success --timeout=180s
```

```bash
oc get grafana
```

Beklenen:

```text
NAME      VERSION   STAGE      STAGE STATUS   AGE
grafana   13.2.4    complete   success        53s
```

Tek bir kaynaktan Operator'ün ürettikleri:

```bash
oc get deployment,service,route,secret -l app.kubernetes.io/managed-by=grafana-operator
```

Beklenen:

```text
NAME                                 READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/grafana-deployment   1/1     1            1           40s

NAME                       TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)    AGE
service/grafana-alerting   ClusterIP   None           <none>        9094/TCP   40s
service/grafana-service    ClusterIP   10.217.4.202   <none>        3000/TCP   40s

NAME                                     HOST/PORT                                      PATH   SERVICES          PORT   TERMINATION   WILDCARD
route.route.openshift.io/grafana-route   grafana-route-a08-operators.apps-crc.testing          grafana-service   3000   edge          None

NAME                               TYPE     DATA   AGE
secret/grafana-admin-credentials   Opaque   2      40s
```

Yönetici parolası YAML'da yok; Operator onu `grafana-admin-credentials` Secret'ında üretti. Uygulamanın sağlığını Route üzerinden sorun:

```bash
curl -sk https://$(oc get route grafana-route -o jsonpath='{.spec.host}')/api/health
```

Beklenen:

```text
{
  "database": "ok",
  "version": "13.2.4",
  ...
}
```

Console'da **Grafana** sekmesi oluşturduğunuz örneği gösterir:

![Grafana örneği](images/09-grafana-instance.png)

1. Formla örnek oluşturma düğmesi.
2. `grafana` örneği ve etiketi.

**Topology** sayfasında nesnelerin sahipleri gruplanır:

![Topology](images/10-topology.png)

1. Operator Deployment'ı CSV'ye aittir.
2. Grafana Deployment'ı `Grafana` CR'ına aittir; sağ üstteki ok Route'u açar.

### 6. Dashboard'u da Kaynak Olarak Yönetme

Operator yalnızca uygulamayı değil, içindeki ayarları da kaynak olarak yönetir. Bu dashboard `dashboards: a08` etiketli Grafana örneklerine yüklenir:

```bash
cat starter/dashboard.yaml
```

```bash
oc apply -f starter/dashboard.yaml
```

```bash
oc get grafanadashboard hello -o jsonpath='{.status.conditions[0].message}{"\n"}'
```

Beklenen:

```text
Dashboard was successfully applied to 1 instances
```

### 7. Operator İstenen Durumu Korur

Grafana Deployment'ını elle sıfıra indirin:

```bash
oc scale deployment/grafana-deployment --replicas=0
```

```bash
oc get deployment grafana-deployment
```

Beklenen:

```text
NAME                 READY   UP-TO-DATE   AVAILABLE   AGE
grafana-deployment   0/1     1            0           92s
```

İstenen kopya sayısı yeniden `1` oldu: Operator, CR'da yazanı geri yükledi. Deployment'ı tamamen silin:

```bash
oc delete deployment grafana-deployment
```

```bash
oc get pods -l app=grafana
```

Beklenen (birkaç saniye sonra):

```text
NAME                                  READY   STATUS    RESTARTS   AGE
grafana-deployment-74b7bb59dc-6t484   0/1     Running   0          20s
```

Deployment'ın sahibi `Grafana` CR'ıdır:

```bash
oc get deployment grafana-deployment -o jsonpath='{.metadata.ownerReferences[0].kind}/{.metadata.ownerReferences[0].name}{"\n"}'
```

Beklenen:

```text
Grafana/grafana
```

### 8. Console'dan Kaldırma

Önce örnekleri silin. Dashboard'da Operator'ün kaldırdığı bir finalizer var; Operator gittikten sonra silerseniz silme işlemi takılı kalır:

```bash
oc delete -f starter/dashboard.yaml -f starter/grafana.yaml
```

```bash
oc get deployment
```

Beklenen: yalnızca `grafana-operator-controller-manager-v5`. Grafana'nın Deployment, Service ve Route'u CR'la birlikte silindi.

Console'da **Installed Operators → Grafana Operator** sayfasını açın:

![Kaldırma menüsü](images/11-uninstall-menu.png)

1. **Actions**.
2. **Uninstall Operator**.

![Kaldırma onayı](images/12-uninstall-confirm.png)

1. Operator yalnızca `a08-operators` projesinden kaldırılır.
2. **Uninstall**.

Geride ne kaldı:

```bash
oc get operatorgroup
```

```bash
oc get crd -o name | grep -c grafana.integreatly.org
```

Beklenen: OperatorGroup duruyor ve `14`. Console, Subscription ile CSV'yi siler; CRD'ler küme genelindedir ve başka projelerdeki verileri silmemek için yerinde bırakılır.

### 9. CLI'dan Elle Onaylı Kurulum

Aynı kurulumu YAML ile yapın. Console'un bıraktığı OperatorGroup'u silin, kendinizinkini oluşturun:

```bash
oc delete operatorgroup --all
```

```bash
cat starter/operatorgroup.yaml
```

```bash
oc apply -f starter/operatorgroup.yaml
```

Subscription bu kez `installPlanApproval: Manual` taşır:

```bash
cat starter/subscription.yaml
```

```bash
oc apply -f starter/subscription.yaml
```

Birkaç saniye sonra:

```bash
oc get installplan
```

Beklenen:

```text
NAME            CSV                        APPROVAL   APPROVED
install-htpb9   grafana-operator.v5.26.0   Manual     false
```

```bash
oc get csv
```

Beklenen: `No resources found`. Onay verilene kadar hiçbir şey kurulmaz; üretim kümelerinde Operator güncellemeleri böyle bir bakım penceresine bağlanır. Onaylayın:

```bash
oc patch installplan $(oc get subscription grafana-operator -o jsonpath='{.status.installPlanRef.name}') --type=merge -p '{"spec":{"approved":true}}'
```

```bash
oc wait subscription/grafana-operator --for=jsonpath='{.status.state}'=AtLatestKnown --timeout=180s
```

```bash
oc wait deployment/grafana-operator-controller-manager-v5 --for=condition=Available --timeout=180s
```

```bash
oc get csv
```

Beklenen:

```text
NAME                       DISPLAY            VERSION   RELEASE   REPLACES                   PHASE
grafana-operator.v5.26.0   Grafana Operator   5.26.0              grafana-operator.v5.21.2   Succeeded
```

### 10. Kendiniz Deneyin

1. Operator yalnızca izlediği projelere bakar. `a08-other` adında bir proje açın ve `starter/grafana.yaml`'ı oraya uygulayın. `oc get grafana -n a08-other` neden boş durumda kalıyor? Nedeni OperatorGroup'tan (`oc get operatorgroup -o yaml`) ve Operator'ün loglarından bulun. Düzeltmeyi deneyin: OperatorGroup'un `targetNamespaces` listesine `a08-other`'ı ekleyin ve `oc get csv -n a08-other` ile CSV'nin oraya kopyalanıp kopyalanmadığına bakın. Operator bu kurulum modunu desteklemiyorsa CSV'nin `PHASE` sütunu ve `.status.reason` alanı ne diyor? Bitirince sırayı bozmayın: Önce `a08-other`'daki Grafana'yı silin, sonra `targetNamespaces`'i yalnızca `a08-operators`'a döndürün ve `a08-other` projesini silin.
2. "Dashboard görünmüyor" vakası: `starter/grafana.yaml`'ı yeniden uygulayın, sonra `starter/dashboard.yaml`'ın bir kopyasında `instanceSelector`'ı `dashboards: a8` yapıp uygulayın. Dashboard'un durumu ne diyor? Hatayı yalnızca GrafanaDashboard'un `.status.conditions` alanından ve Grafana CR'ının etiketlerinden bulup düzeltin. İki yol var: dashboard'ı mı, Grafana'nın etiketini mi değiştirmek daha doğru, neden? Bitirince 8. adımdaki gibi önce dashboard'u, sonra Grafana'yı silin; Operator kaldırıldıktan sonra silerseniz finalizer yüzünden silme takılır.
3. Elle onaylı güncelleme: Operator'ü Temizlik'teki Subscription, CSV ve CRD komutlarıyla kaldırın; projeyi ve OperatorGroup'u silmeyin. Ardından `starter/subscription.yaml`'ın bir kopyasına `startingCSV` ile katalogdaki daha eski bir sürümü yazıp yeniden kurun (ipucu: `oc get csv`'deki `REPLACES` sütunu bir aday verir; katalogda olup olmadığını `oc get packagemanifest grafana-operator -o yaml` ile kontrol edin) ve ilk InstallPlan'ı onaylayın. Birkaç dakika sonra `oc get installplan` ne gösteriyor, hangi sürüm çalışıyor ve yeni sürüm neden kendiliğinden kurulmadı? İkinci InstallPlan'ı onaylamadan Temizlik'e geçebilirsiniz; Temizlik kurulu CSV'nin adını Subscription'dan okur.

## Temizlik

Subscription'ı ve kurulu CSV'yi silin:

```bash
CSV=$(oc get subscription grafana-operator -o jsonpath='{.status.installedCSV}')
```

```bash
oc delete subscription grafana-operator
```

```bash
oc delete csv $CSV
```

```bash
oc delete project a08-operators
```

CRD'ler ve küme genelindeki `Operator` nesnesi elle silinir. OLM, CRD'leri paket ve proje adını taşıyan bir etiketle işaretler:

```bash
oc delete crd -l operators.coreos.com/grafana-operator.a08-operators
```

```bash
oc delete operators.operators.coreos.com grafana-operator.a08-operators
```

```bash
oc get crd -o name | grep -c grafana.integreatly.org
```

Beklenen: `0`.
