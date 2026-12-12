# A06 — Proje Şablonu ve Self-Servis

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc` (kubeadmin ve developer), `ghcr.io/hakanbayraktar/hello-web:v3` | API (6443) |

## Amaç

- Yerleşik proje şablonunu dışa aktarıp kota, LimitRange ve NetworkPolicy ekleyerek genişletmek.
- Şablonu küme genelinde etkinleştirmek ve `oc new-project` ile açılan projenin hazır doğduğunu görmek.
- Proje açma yetkisini (self-provisioning) kısıtlayıp özel bir ileti göstermek ve her şeyi geri almak.

## Ön Koşullar

- A02, A04 ve A05 tamamlanmış olmalı (rol, NetworkPolicy, kota).
- Lab küme genelinde ayar değiştirir ve OpenShift Local'da `kubeadmin` ister; Developer Sandbox'ta yapılamaz.

## Mimari ve Çalışma Modeli

`oc new-project` doğrudan namespace açmaz, bir proje isteği (ProjectRequest) gönderir. İsteği işleyen `openshift-apiserver`, `openshift-config` projesindeki proje şablonunu (project request template) kullanır; şablon yoksa yalnızca `Project` ve isteyene `admin` rol bağlamasını oluşturan yerleşik şablon çalışır. Şablon yalnızca bundan sonra açılan projeleri etkiler.

```mermaid
flowchart LR
    D["developer<br/>oc new-project"] --> C{"self-provisioner<br/>yetkisi var mı?"}
    C -- hayır --> M["Forbidden +<br/>projectRequestMessage"]
    C -- evet --> T["openshift-config/<br/>project-request"]
    T --> P["Project + admin"]
    T --> Q["ResourceQuota +<br/>LimitRange"]
    T --> N["NetworkPolicy"]
```

## Adım Adım Uygulama Rehberi

### 1. Mevcut Ayar

```bash
cd ~/openshift/advanced/lab-a06-project-template
```

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

```bash
oc get project.config.openshift.io cluster -o jsonpath='{.spec}{"\n"}'
```

`{}`: Küme genelindeki proje ayarı (`project.config.openshift.io`, adı `cluster`) boş; özel şablon yok.

```bash
oc get templates -n openshift-config
```

`No resources found in openshift-config namespace.`

### 2. Yerleşik Şablon

```bash
oc adm create-bootstrap-project-template -o yaml > bootstrap.yaml
```

Komut, OpenShift'in kendi kullandığı şablonu `Template` nesnesi olarak dosyaya yazar.

```bash
oc process --parameters -f bootstrap.yaml
```

Beklenen:

```text
NAME                      DESCRIPTION         GENERATOR           VALUE
PROJECT_NAME
PROJECT_DISPLAYNAME
PROJECT_DESCRIPTION
PROJECT_ADMIN_USER
PROJECT_REQUESTING_USER
```

OpenShift proje isteğinde bu beş parametreyi doldurur. Özel şablon da aynı adları kullanmalıdır.

```bash
oc process --local -f bootstrap.yaml -p PROJECT_NAME=demo -p PROJECT_ADMIN_USER=developer -o name
```

Beklenen:

```text
project.project.openshift.io/demo
rolebinding.rbac.authorization.k8s.io/admin
```

`oc process --local` şablonu sunucuya göndermeden işler. Yerleşik şablon yalnızca iki nesne üretir.

### 3. Kendi Şablonunuz

```bash
cat starter/project-template.yaml
```

İlk iki nesne `bootstrap.yaml` ile aynı. Eklenenler: kota (`a06-compute`), LimitRange (`a06-limits`) ve iki NetworkPolicy (aynı projeden ve router'dan gelen trafiğe izin, gerisi kapalı).

```bash
oc process --local -f starter/project-template.yaml -p PROJECT_NAME=demo -p PROJECT_ADMIN_USER=developer -o name
```

Beklenen:

```text
project.project.openshift.io/demo
rolebinding.rbac.authorization.k8s.io/admin
resourcequota/a06-compute
limitrange/a06-limits
networkpolicy.networking.k8s.io/allow-same-namespace
networkpolicy.networking.k8s.io/allow-from-openshift-ingress
```

Şablondaki bir hata, etkinleştirildikten sonra herkesin `oc new-project` isteğini bozar. Bu yüzden önce yerelde işleyip nesneleri görün.

### 4. Şablonu Etkinleştirme

```bash
oc create -f starter/project-template.yaml -n openshift-config
```

Şablon yalnızca `openshift-config` projesinde aranır.

```bash
oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":{"name":"project-request"},"projectRequestMessage":"Proje açmak için platform ekibine talep açın."}}'
```

`projectRequestTemplate` şablonun adını verir. `projectRequestMessage`, proje açma yetkisi olmayan kullanıcıya gösterilecek iletidir; 6. adımda göreceksiniz. Türkçe karakter kullanılmadı, her terminalde okunsun diye.

Ayar değişince `openshift-apiserver` Operator'ı API sunucusu Pod'unu yeniden başlatır. Tek node'da yeni Pod eskisi kapanana kadar bekler; bu yaklaşık iki dakika boyunca proje, Route ve Template gibi OpenShift API'leri yanıt vermez (`the server doesn't have a resource type "projects"`).

```bash
oc wait co/openshift-apiserver --for=condition=Progressing=True --timeout=120s
```

```bash
oc wait co/openshift-apiserver --for=condition=Progressing=False --timeout=300s
```

İlki yeniden başlatmanın başladığını, ikincisi bittiğini bekler; ikisi de `condition met` yazar. İkincisi yaklaşık iki dakika sürer.

### 5. Hazır Doğan Proje

```bash
oc login -u developer https://api.crc.testing:6443
```

```bash
oc new-project a06-team
```

```bash
oc get resourcequota,limitrange,networkpolicy
```

Beklenen (başlıklar ve `AGE` sütunu çıkarıldı):

```text
resourcequota/a06-compute   pods: 0/6, requests.cpu: 0/1, requests.memory: 0/1Gi   limits.cpu: 0/2, limits.memory: 0/2Gi
limitrange/a06-limits   2026-12-10T19:03:12Z
networkpolicy.networking.k8s.io/allow-from-openshift-ingress   <none>
networkpolicy.networking.k8s.io/allow-same-namespace           <none>
```

`developer` hiçbir şey eklemedi; nesneleri şablon oluşturdu.

```bash
oc create deployment web --image=ghcr.io/hakanbayraktar/hello-web:v3
```

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc get pod -l app=web -o jsonpath='{.items[0].spec.containers[0].resources}{"\n"}'
```

Beklenen:

```text
{"limits":{"cpu":"250m","memory":"128Mi"},"requests":{"cpu":"100m","memory":"64Mi"}}
```

Kaynak değeri yazılmayan container'a LimitRange varsayılanları eklendi; kota da Pod'u bu sayede kabul etti.

```bash
oc delete resourcequota a06-compute
```

Beklenen (kısaltılmış):

```text
Error from server (Forbidden): resourcequotas "a06-compute" is forbidden: User "developer" cannot delete resource "resourcequotas" in API group "" in the namespace "a06-team"
```

`developer` projenin yöneticisi (`admin`) ama kotasını kaldıramaz: Sınırı platform ekibi koyar.

**Aynısı Web Console'da:** `developer` olarak **Home → Projects → a06-team**'i açın. **Overview** sekmesinde aşağı kaydırın:

![Şablonla doğan projenin özeti](images/01-console-project-overview.png)

1. **Requester** `developer`: Projeyi o açtı.
2. **ResourceQuotas** kartında `a06-compute`: Kotayı `developer` eklemedi, şablon ekledi. `5 resources, none are at quota`: Beş kalemin hiçbiri dolmadı.

**Networking → NetworkPolicies**:

![Şablondan gelen politikalar](images/02-console-networkpolicies.png)

1. Şablondaki iki politika. Yeni açılan her proje bunlarla doğar; A04'te elle yazdıklarınızın aynısı.

### 6. Proje Açmayı Kısıtlama

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

```bash
oc get clusterrolebinding self-provisioners -o jsonpath='{.metadata.annotations}{"\n"}{.subjects}{"\n"}'
```

Beklenen:

```text
{"rbac.authorization.kubernetes.io/autoupdate":"true"}
[{"apiGroup":"rbac.authorization.k8s.io","kind":"Group","name":"system:authenticated:oauth"}]
```

`self-provisioner` rolü, OAuth ile giriş yapan herkese (`system:authenticated:oauth`) proje açma yetkisi verir. Bu iki satır geri almada karşılaştırılacak.

```bash
oc patch clusterrolebinding self-provisioners -p '{"subjects":null}'
```

```bash
oc patch clusterrolebinding self-provisioners -p '{"metadata":{"annotations":{"rbac.authorization.kubernetes.io/autoupdate":"false"}}}'
```

Bağı silmek yerine öznelerini boşaltırsınız. `autoupdate: "false"` olmazsa API sunucusu yeniden başladığında varsayılan özneleri geri yazar.

```bash
oc login -u developer https://api.crc.testing:6443
```

```bash
oc new-project a06-second
```

Beklenen:

```text
Error from server (Forbidden): Proje açmak için platform ekibine talep açın.
```

Yetkisi olmayan kullanıcı 4. adımdaki iletiyi görür. Mevcut projesi `a06-team` çalışmaya devam eder.

Yetkiyi hemen geri verin:

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

```bash
oc patch clusterrolebinding self-provisioners --type=merge -p '{"subjects":[{"apiGroup":"rbac.authorization.k8s.io","kind":"Group","name":"system:authenticated:oauth"}]}'
```

```bash
oc patch clusterrolebinding self-provisioners -p '{"metadata":{"annotations":{"rbac.authorization.kubernetes.io/autoupdate":"true"}}}'
```

```bash
oc get clusterrolebinding self-provisioners -o jsonpath='{.metadata.annotations}{"\n"}{.subjects}{"\n"}'
```

Çıktı adımın başındaki iki satırla aynı olmalı: `developer` yeniden proje açabilir.

### 7. Kendiniz Deneyin

Bu görevler küme genelindeki ayarlara dokunur. Her görevin sonundaki geri alma adımını atlamayın; bitirince Temizlik'i yazıldığı gibi çalıştırın: şablonu ve proje ayarını ilk haline o döndürür.

1. Şablonu yerinde güncelleyin: Her yeni projede `a06-auditors` grubuna `view` veren bir RoleBinding olsun. Önce `starter/project-template.yaml`'ın bir kopyasında yazıp `oc process --local` ile sınayın, sonra `openshift-config`'teki `project-request` şablonunu güncelleyin. `oc get co openshift-apiserver` ile bu kez API sunucusunun yeniden başlayıp başlamadığına bakın. `developer` ile `a06-third` adında bir proje açıp bağın geldiğini, `a06-team`'de ise olmadığını gösterin; nedenini açıklayın. Bitirince `a06-third`'ü silin; şablonu Temizlik siler.
2. Bozuk bir şablonu etkinleştirmeden yakalayın: Şablonun ayrı bir kopyasında LimitRange'in `default.cpu` değerini `"1"` yapın (`max` 500m). `oc process --local` hatayı yakalıyor mu? Yakalamıyorsa, kopyayı `openshift-config`'e yüklemeden hatayı nasıl görürsünüz? İpucu: İşlenmiş çıktıyı `-p PROJECT_NAME=a06-team` ile üretip `--dry-run=server` ile sunucuya sorun. Böyle bir şablon etkin olsaydı `developer`'ın `oc new-project` isteği ne olurdu? Bu kopyayı asla etkinleştirmeyin; bitirince silin.
3. Proje açmayı yalnızca bir gruba verin: `a06-leads` adında bir grup açın, `self-provisioner` küme rolünü bu gruba bağlayın (ipucu: `oc adm policy add-cluster-role-to-group`) ve 6. adımdaki gibi `self-provisioners` bağının öznelerini boşaltıp `autoupdate`'i `"false"` yapın. `developer` grupta değilken `oc new-project` reddedilmeli, gruba ekleyince proje açabilmeli. Bitirince ayarları birebir geri alın: `developer`'ın açtığı projeyi silin, rolü gruptan `oc adm policy remove-cluster-role-from-group` ile kaldırın, grubu silin ve `self-provisioners` bağını 6. adımdaki "Yetkiyi hemen geri verin" komutlarıyla geri yükleyin. Kontrol komutunun çıktısı 6. adımın başındaki iki satırla aynı olmalı.

## Temizlik

```bash
oc delete project a06-team
```

```bash
oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":null,"projectRequestMessage":null}}'
```

```bash
oc delete template project-request -n openshift-config
```

```bash
oc wait co/openshift-apiserver --for=condition=Progressing=True --timeout=120s
```

```bash
oc wait co/openshift-apiserver --for=condition=Progressing=False --timeout=300s
```

API sunucusu yine yeniden başlar; ilk bekleme bu kez yarım dakika kadar sürebilir, ikincisi yine yaklaşık iki dakika.

```bash
oc get project.config.openshift.io cluster -o jsonpath='{.spec}{"\n"}'
```

`{}`: Ayar ilk haline döndü; bundan sonra açılan projeler yerleşik şablonla açılır.

```bash
rm bootstrap.yaml
```
