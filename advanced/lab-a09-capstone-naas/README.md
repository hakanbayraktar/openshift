# A09 — Capstone: Namespace as a Service

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc` (kubeadmin ve developer), `curl`, `ghcr.io/hakanbayraktar/hello-web:v3`, `agnhost` | API (6443), Route (443) |

## Amaç

- Bir ekibi platforma eksiksiz almak: grup, şablondan doğan proje, rol bağlamaları, kota ve ağ izolasyonu.
- Ekip yetkilerini bir yetki matrisiyle denetlemek.
- Ekip üyesi olarak uygulama dağıtıp sınırların ve izolasyonun gerçekten çalıştığını kanıtlamak.

## Ön Koşullar

- A01–A06 tamamlanmış olmalı; bu lab onların birleşimidir.
- Lab küme genelinde ayar değiştirir ve OpenShift Local'da `kubeadmin` ister; Developer Sandbox'ta yapılamaz.

## Mimari ve Çalışma Modeli

Senaryo: "Mavi ekip" platformdan bir proje istiyor. Platform yöneticisi (`kubeadmin`) projeyi şablondan açar ve yetkiyi kişilere değil gruplara verir: ekip liderleri `admin`, geliştiriciler `edit`, denetçiler `view`. Kota ve LimitRange ekibin tüketimini, NetworkPolicy ise başka projelerden gelen trafiği sınırlar. Ekip üyesi `developer` yalnızca kendi projesinde uygulama dağıtır.

```mermaid
flowchart LR
    A["kubeadmin"] -->|oc new-project| T["Şablon<br/>quota, limits, netpol"] --> P["Proje a09-blue"]
    L["a09-blue-leads"] -->|admin| P
    D["a09-blue-devs<br/>(developer)"] -->|edit| P
    V["a09-auditors"] -->|view| P
    R["Router"] --> P
    O["a09-outside"] -.->|engelli| P
```

## Adım Adım Uygulama Rehberi

### 1. Proje Şablonu

```bash
cd ~/openshift/advanced/lab-a09-capstone-naas
```

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

```bash
cat starter/project-template.yaml
```

A06'daki şablonun aynısı; yalnızca kota en çok 4 Pod.

```bash
oc create -f starter/project-template.yaml -n openshift-config
```

```bash
oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":{"name":"project-request"}}}'
```

```bash
oc wait co/openshift-apiserver --for=condition=Progressing=True --timeout=120s
```

```bash
oc wait co/openshift-apiserver --for=condition=Progressing=False --timeout=300s
```

A06'daki gibi API sunucusu yeniden başlar; yaklaşık iki dakika proje ve Route API'leri yanıt vermez.

### 2. Ekip Grupları

```bash
oc adm groups new a09-blue-leads
```

```bash
oc adm groups new a09-blue-devs developer
```

```bash
oc adm groups new a09-auditors
```

Geliştirici grubuna var olan `developer` kullanıcısını eklediniz. Diğer gruplar boş; üyelerini `--as-group` ile canlandıracaksınız.

### 3. Ekip Projesi ve Rol Bağlamaları

```bash
oc new-project a09-blue --display-name="Blue Team" --skip-config-write
```

```bash
oc get resourcequota,limitrange,networkpolicy -n a09-blue -o name
```

`resourcequota/naas-compute`, `limitrange/naas-limits` ve iki NetworkPolicy (`allow-from-openshift-ingress`, `allow-same-namespace`): Şablon projeyi sınırlarıyla birlikte açtı.

```bash
oc delete rolebinding admin -n a09-blue
```

Şablon `admin` bağını isteği yapan `kubeadmin`'e verdi. Proje ekibe devredileceği için bu bağı kaldırırsınız; küme yöneticisi zaten her projeyi yönetir.

```bash
oc adm policy add-role-to-group admin a09-blue-leads -n a09-blue
```

```bash
oc adm policy add-role-to-group edit a09-blue-devs -n a09-blue
```

```bash
oc adm policy add-role-to-group view a09-auditors -n a09-blue
```

```bash
oc get rolebindings -n a09-blue -o custom-columns=NAME:.metadata.name,ROLE:.roleRef.name,GROUPS:.subjects[*].name | grep -v system
```

Beklenen:

```text
NAME                    ROLE                   GROUPS
admin                   admin                  a09-blue-leads
edit                    edit                   a09-blue-devs
view                    view                   a09-auditors
```

Yetki yalnızca gruplarda: ekibe biri katılınca ya da ayrılınca rol bağına değil, gruba dokunursunuz.

### 4. Yetki Matrisi

```bash
cat starter/matrix.txt
```

Her satır bir kişi, bir grup, bir işlem ve beklenen yanıt. `developer` gerçekten `a09-blue-devs` üyesi olsa da grubu yazmak gerekir: `--as` yalnızca kullanıcıyı canlandırır, Group nesnelerindeki üyeliği eklemez.

```bash
bash starter/check-matrix.sh starter/matrix.txt a09-blue
```

Beklenen (kısaltılmış):

```text
PASS developer a09-blue-devs  create deployments    expected=yes got=yes
PASS developer a09-blue-devs  delete resourcequotas expected=no  got=no
PASS lead1     a09-blue-leads create rolebindings   expected=yes got=yes
PASS auditor1  a09-auditors   get    secrets        expected=no  got=no
PASS outsider  -              get    pods           expected=no  got=no
PASS=10 FAIL=0
```

Lider rol dağıtabilir ama kotayı ve LimitRange'i değiştiremez; denetçi okur ama Secret göremez; ekip dışındaki biri hiçbir şey göremez.

### 5. Ekip Uygulamasını Dağıtıyor

```bash
oc login -u developer https://api.crc.testing:6443
```

```bash
oc project a09-blue
```

```bash
oc create deployment web --image=ghcr.io/hakanbayraktar/hello-web:v3 --replicas=2
```

```bash
oc expose deployment web --port=8080
```

```bash
oc create route edge web --service=web
```

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc run client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
```

```bash
oc wait --for=condition=Ready pod/client --timeout=120s
```

İzolasyonu sınamak için `curl` içeren bir istemci Pod'u. `Warning: would violate PodSecurity` yalnızca uyarıdır.

```bash
oc describe quota naas-compute
```

`pods 3/4`, `requests.cpu 300m/1`, `limits.memory 384Mi/2Gi`: iki `web` Pod'u ve `client` sayıldı. `developer` kaynak değeri yazmadı; LimitRange her Pod'a varsayılanları ekledi, kota da bunları saydı.

```bash
oc scale deployment web --replicas=6
```

```bash
oc get events --field-selector reason=FailedCreate -o custom-columns=MESSAGE:.message
```

Beklenen (kısaltılmış):

```text
Error creating: pods "web-..." is forbidden: exceeded quota: naas-compute, requested: pods=1, used: pods=4, limited: pods=4
```

```bash
oc get deployment web
```

`UP-TO-DATE 3`: Kota yalnızca üçüncü `web` Pod'una yer bıraktı (3 `web` + `client` = 4). Diğerleri oluşturulamadı; ReplicaSet denemeye devam eder.

```bash
oc scale deployment web --replicas=2
```

**Aynısı Web Console'da:** `developer` olarak **Workloads → Topology**'yi açın (Project: `a09-blue`) ve `web`'e tıklayın:

![Ekip projesi developer gözünden](images/01-console-team-topology.png)

1. `developer` projeyi açmadı ama listesinde görür: `a09-blue-devs` grubu üzerinden `edit` yetkisi var.
2. `client` Pod'u ve `web` Deployment'ı; ikisini de `developer` oluşturdu.
3. `web`'in iki Pod'u `Running`.
4. Route `https://web-a09-blue.apps-crc.testing`: Router'dan gelen trafiğe şablondaki `allow-from-openshift-ingress` izin veriyor (6. adım).

`edit` rol bağlarını okuyamadığı için `developer` projenin **RoleBindings** sekmesinde bir şey göremez; aynı sayfayı yönetici olarak açarsanız 3. adımdaki üç grup bağını görürsünüz.

### 6. Ağ İzolasyonu

```bash
oc exec client -- curl -s -m 5 -o /dev/null -w '%{http_code}\n' http://web:8080/
```

`200`: Aynı projeden erişim açık (`allow-same-namespace`).

```bash
curl -sk -m 10 --retry 5 -o /dev/null -w '%{http_code}\n' https://$(oc get route web -o jsonpath='{.spec.host}')/
```

`200`: Router'dan gelen trafik açık (`allow-from-openshift-ingress`). `--retry 5`, router Route'u henüz yüklemediyse (`503`) isteği birkaç kez yineler.

```bash
oc new-project a09-outside --skip-config-write
```

`developer` kendine ikinci bir proje açtı; o da şablondan doğdu.

```bash
oc run client -n a09-outside --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
```

```bash
oc wait --for=condition=Ready pod/client -n a09-outside --timeout=120s
```

```bash
oc exec client -n a09-outside -- curl -s -m 5 -o /dev/null -w '%{http_code}\n' http://web.a09-blue.svc:8080/
```

`000` ve `command terminated with exit code 28`: 5 saniyede yanıt gelmedi, paket düşürüldü. Aynı kullanıcının iki projesi bile birbirinden yalıtılmış.

### 7. Kendiniz Deneyin

1. Mavi ekip, `a09-outside`'daki `client`'ın `web`'e yalnızca TCP 8080'den erişmesini istiyor. Önce `developer`'ın `a09-blue`'da NetworkPolicy oluşturma yetkisi olup olmadığını `oc auth can-i` ile öğrenin. Sonra yalnızca `a09-outside` projesinden gelen ve yalnızca `app=web` Pod'larının 8080 portuna giden trafiğe izin veren bir politika yazın (ipucu: her namespace'te kendiliğinden bulunan `kubernetes.io/metadata.name` etiketi) ve 6. adımdaki `000`'ın `200`'e döndüğünü gösterin. `a09-outside`'da başka etiketle açtığınız ikinci bir Pod da erişebiliyor mu, neden? Politika ve Pod'lar projelerle birlikte silinir.
2. "Pod'larım gelmiyor" vakası: `developer` olarak `web`'in CPU limitini `600m` yapın (`oc set resources`). Komut hatasız bitiyor; `oc rollout status --timeout=60s` neden tamamlanmıyor ve eski Pod'lar neden çalışmaya devam ediyor? Asıl hatayı nerede bulursunuz? Sınırı koyan nesneyi bulun ve `developer`'ın onu neden değiştiremediğini gösterin. Sonra izin verilen bir değerle düzeltip rollout'un tamamlandığını gösterin.
3. Ekip içi görev değişikliği: `developer` geliştirici ekibinden ayrılıp denetçi oluyor. `kubeadmin` ile `developer`'ı `a09-blue-devs`'ten çıkarıp `a09-auditors`'a ekleyin; hiçbir RoleBinding'e dokunmayın. Sonra `developer` olarak (ipucu: `oc config get-contexts`, `oc config use-context`) Deployment oluşturup oluşturamadığını, Pod listeleyip listeleyemediğini ve Secret okuyup okuyamadığını `oc auth can-i` ile sınayın. Bu kez neden `--as-group` gerekmedi? Matrisin bir kopyasına `developer`'ın yeni beklentilerini yazıp betiği çalıştırın. Temizlik grupları zaten siler.

## Temizlik

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

```bash
oc delete project a09-blue a09-outside
```

```bash
oc delete group a09-blue-leads a09-blue-devs a09-auditors
```

```bash
oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":null}}'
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

```bash
oc get project.config.openshift.io cluster -o jsonpath='{.spec}{"\n"}'
```

`{}`: Proje ayarı ilk haline döndü.

```bash
oc get groups
```

`No resources found`. Kullanıcı `developer` ve kimlik sağlayıcı hiç değiştirilmedi.
