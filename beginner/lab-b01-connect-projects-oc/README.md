# B01 — Bağlantı, Proje ve oc Temelleri

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc` | API (6443) |

## Amaç

- `oc login` ile cluster'a bağlanmak ve kim olduğunuzu, nereye bağlı olduğunuzu kontrol etmek.
- Proje açmak, projeler arasında geçmek ve projeyi silmek.
- `oc get`, `oc describe`, `oc api-resources` ve `oc explain` ile kaynakları incelemek.

## Ön Koşullar

- OpenShift Local çalışıyor olmalı (`crc status` çıktısında `OpenShift: Running`) veya bir Developer Sandbox hesabınız olmalı.
- OpenShift Local'da komutları VM'de çalıştırın; Developer Sandbox'ta kendi terminalinizden.

## Mimari ve Çalışma Modeli

`oc` her komutu API sunucusuna (API server) bir HTTPS isteği olarak gönderir. Hangi cluster'a, hangi kullanıcıyla ve hangi projede çalışacağını kubeconfig dosyasındaki bağlamdan (context) okur. Proje (project), OpenShift'in namespace'idir: aynı ad, üstüne görünen ad, açıklama ve sizi yönetici yapan rol bağlaması eklenir.

```mermaid
flowchart LR
    O["oc"] --> K["~/.kube/config<br/>context = cluster + kullanıcı + proje"]
    K --> A["API server<br/>api.crc.testing:6443"]
    A --> P1["Proje b01-first"]
    A --> P2["Proje b01-second"]
```

## Adım Adım Uygulama Rehberi

### 1. Bağlanma

```bash
cd ~/openshift/beginner/lab-b01-connect-projects-oc
```

```bash
eval $(crc oc-env)
```

Yalnızca OpenShift Local'da: cluster sürümüyle eşleşen `oc` programını bu terminalin `PATH`'ine ekler. Her yeni SSH oturumunda tekrarlayın.

```bash
oc version --client
```

Beklenen:

```text
Client Version: 5.0.0
Kustomize Version: v5.8.1
```

```bash
oc login -u developer https://api.crc.testing:6443
```

Beklenen:

```text
Logged into "https://api.crc.testing:6443" as "developer" using existing credentials.
```

Altında projelerinizin listesi veya `You don't have any projects` yazar. `crc start` kubeconfig'e `developer` için bir token yazdığı için parola çoğu zaman sorulmaz. Sorulursa `developer` yazın (ekranda görünmez).

Developer Sandbox'ta Web Console'da sağ üstteki kullanıcı adınıza tıklayın, **Copy login command** → **Display Token** yolunu izleyin ve gösterilen komutu terminale yapıştırın. Komut şu biçimdedir:

```bash
oc login --token=<token> --server=<api-adresi>
```

### 2. Kim ve Nerede?

```bash
oc whoami
```

`developer`. Sandbox'ta Red Hat kullanıcı adınızı görürsünüz.

```bash
oc whoami --show-server
```

```bash
oc whoami --show-console
```

İlki `oc` komutlarının gittiği API adresi (`https://api.crc.testing:6443`), ikincisi tarayıcıda açacağınız Web Console adresidir (`https://console-openshift-console.apps-crc.testing`).

```bash
oc config get-contexts
```

Her satır bir bağlamdır; `*` etkin olanı gösterir. OpenShift Local `crc-admin` ve `crc-developer` bağlamlarını kendisi ekler, `oc login` de `/api-crc-testing:6443/developer` adlı bir bağlam ekler.

### 3. Yetki Sınırı

```bash
oc get nodes
```

Beklenen:

```text
Error from server (Forbidden): nodes is forbidden: User "developer" cannot list resource "nodes" in API group "" at the cluster scope
```

Node'lar cluster genelindedir; `developer` normal bir kullanıcıdır. Bir işlemi denemeden sormak için:

```bash
oc auth can-i list nodes
```

```bash
oc auth can-i create projectrequests
```

İlki `no`, ikincisi `yes`: `developer` node göremez ama kendi projesini açabilir. Üstteki `Warning: resource ... is not namespace scoped` satırı hata değildir. Sandbox'ta ikinci yanıt `no` olur.

### 4. Proje Açma ve Geçme

```bash
oc new-project b01-first --display-name="B01 ilk proje" --description="oc temelleri"
```

Developer Sandbox'ta yeni proje açamazsınız; 4. adımı okuyun ama atlayın, kendi projenizde (`<kullanıcı>-dev`) devam edin.

`oc new-project` projeyi açar ve sizi oraya geçirir. İkinci bir proje açın:

```bash
oc new-project b01-second
```

```bash
oc projects
```

Beklenen:

```text
You have access to the following projects and can switch between them with ' project <projectname>':

    b01-first - B01 ilk proje
  * b01-second

Using project "b01-second" on server "https://api.crc.testing:6443".
```

`*` şu anki projedir; başka projeleriniz varsa onlar da listelenir. İlk projeye dönün:

```bash
oc project b01-first
```

```bash
oc project -q
```

`-q` yalnızca proje adını yazar: `b01-first`. Komutlar `-n` verilmediği sürece bu projede çalışır.

```bash
oc get project b01-first
```

```bash
oc get namespace b01-first
```

İkisi de aynı adı ve `Active` durumunu gösterir: proje ile namespace aynı nesnenin iki görünümüdür.

### 5. Projenin İçine Bakma

```bash
oc get all
```

`No resources found in b01-first namespace.` Üstteki `DeploymentConfig is deprecated` uyarısı hata değildir; `all` eski bir türü de sorar. Proje boş görünür ama OpenShift bazı nesneleri kendisi açmıştır:

```bash
oc get serviceaccounts
```

```bash
oc get rolebindings
```

`builder`, `default`, `deployer` servis hesaplarını (ServiceAccount) ve `admin` dahil dört rol bağlamasını (RoleBinding) görürsünüz. `admin` bağı sizi bu projenin yöneticisi yapar:

```bash
oc describe rolebinding admin
```

Beklenen:

```text
Role:
  Kind:  ClusterRole
  Name:  admin
Subjects:
  Kind  Name       Namespace
  ----  ----       ---------
  User  developer
```

`-o` çıktı biçimini değiştirir:

```bash
oc get project b01-first -o yaml
```

Görünen ad ve açıklama `metadata.annotations` altında `openshift.io/display-name` ve `openshift.io/description` olarak tutulur. `openshift.io/sa.scc.uid-range` bu projedeki Pod'lara verilecek kullanıcı numarası (UID) aralığıdır; B04'te göreceksiniz.

```bash
oc get project b01-first -o jsonpath='{.metadata.annotations.openshift\.io/display-name}{"\n"}'
```

`jsonpath` tek bir alanı çeker: `B01 ilk proje`.

### 6. API'yi Keşfetme

```bash
oc api-resources | head -n 5
```

Cluster'ın tanıdığı her kaynak türü bir satırdır: kısa adı (`SHORTNAMES`), API grubu ve namespace'e bağlı olup olmadığı (`NAMESPACED`).

```bash
oc api-resources --api-group=route.openshift.io
```

Beklenen:

```text
NAME     SHORTNAMES   APIVERSION              NAMESPACED   KIND
routes                route.openshift.io/v1   true         Route
```

`Route` OpenShift'e özgüdür; YAML'da `apiVersion: route.openshift.io/v1` yazılır.

```bash
oc api-resources --namespaced=false | head -n 5
```

Bunlar cluster genelindeki türlerdir; `developer` çoğunu göremez.

```bash
oc explain pod.spec.containers.image
```

`explain` bir alanın ne olduğunu cluster'ın kendi şemasından okur; YAML yazarken alan adını ve türünü buradan bulursunuz.

```bash
oc explain route.spec.tls.termination
```

Alanları noktayla ayırarak istediğiniz derinliğe inersiniz. Burada `edge`, `passthrough` ve `reencrypt` seçenekleri yazar; B06'da üçünü de kullanacaksınız.

### 7. Başka Bir Projeye Bakma

`-n` tek bir komutu başka projede çalıştırır, şu anki projeyi değiştirmez:

```bash
oc get pods -n b01-second
```

`No resources found in b01-second namespace.`

```bash
oc get pods -n openshift-console
```

Beklenen:

```text
Error from server (Forbidden): pods is forbidden: User "developer" cannot list resource "pods" in API group "" in the namespace "openshift-console"
```

Yalnızca üyesi olduğunuz projeleri görebilirsiniz.

### 8. Aynısı Web Console'da

Console'u açın (`crc console --url` adresi, kullanıcı `developer`). Sol menüden **Home → Projects**'u açın ve filtreye `b01` yazın:

![Projeler ve kullanıcı menüsü](images/01-console-projects.png)

1. `oc projects`'in karşılığı. `b01-first`'ün görünen adı (`B01 ilk proje`) burada da görünür; `b01-second`'ın görünen adı yok. **Requester**: Projeyi açan kullanıcı.
2. Sağ üstteki kullanıcı menüsü. **Copy login command**, `oc login` için token'lı komutu verir: Developer Sandbox'ta ve parolayla giriş olmayan kümelerde terminali böyle bağlarsınız. Token parola gibidir; kimseyle paylaşmayın.

`oc explain`'in karşılığı **Home → API Explorer**'dır. Listede `Route`'u bulup **Schema** sekmesini açın:

![Route şeması](images/02-console-api-explorer.png)

1. **Schema** sekmesi; **Instances** bu türden projedeki nesneleri, **Access review** kimin ne yapabileceğini gösterir.
2. `spec` alanı; **View details** ile `oc explain route.spec` gibi bir alt seviyeye inersiniz.

### 9. Kendiniz Deneyin

1. `oc project` ile `b01-second`'a geçin ve `oc config get-contexts` çıktısını 2. adımdakiyle karşılaştırın. Hangi sütun değişti? Bu bilgi hangi dosyada tutuluyor?
2. Var olmayan bir projeye (`b01-yok`) `-n` ile `oc get pods` gönderin. Hata `NotFound` mu, `Forbidden` mı? OpenShift size neden "böyle bir proje yok" demiyor?
3. `B01-Third` ve `openshift-b01` adlarıyla proje açmayı deneyin. İkisi de reddedilir; her birinin nedenini hata mesajından çıkarın. 3. adımdaki `oc auth can-i create projectrequests` bunu önceden söyleyebilir miydi?

## Temizlik

```bash
oc delete project b01-first b01-second
```

```bash
oc projects
```

İki proje birkaç saniye içinde listeden çıkar. Silinen proje kubeconfig'te seçili kalır; bir sonraki `oc new-project` sizi yeni projeye geçirir. Developer Sandbox'ta proje açmadığınız için silinecek bir şey yoktur.
