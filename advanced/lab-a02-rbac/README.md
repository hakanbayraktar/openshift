# A02 — RBAC ve En Az Yetki

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc` (kubeadmin), `ghcr.io/hakanbayraktar/hello-web:v3` | API (6443) |

## Amaç

- Hazır `view`, `edit` ve `admin` rollerini kullanıcıya ve gruba bağlamak.
- İhtiyaca göre dar bir `Role` yazıp bağlamak.
- `oc auth can-i --as` ile yetkiyi giriş yapmadan sınamak ve bir yetki matrisiyle denetlemek.

## Ön Koşullar

- A01 tamamlanmış olmalı (kullanıcı ve grup kavramı).
- Rol bağlamak için proje yöneticisi olmak yeter, ama başka kullanıcı adına soru sormak (`--as`) yönetici ister: OpenShift Local'da `kubeadmin` ile çalışın. Developer Sandbox'ta bu lab yapılamaz.

## Mimari ve Çalışma Modeli

Rol (Role, ClusterRole) neyin yapılabileceğini söyler: hangi kaynakta hangi fiil (`get`, `create`, `delete`...). Rol bağlaması (RoleBinding) bu rolü bir kullanıcıya, gruba veya ServiceAccount'a bir proje içinde verir. Hazır `view`, `edit`, `admin` birer ClusterRole'dür; bir RoleBinding ile bağlandıklarında yalnızca o projede geçerlidir.

```mermaid
flowchart LR
    U1["Kullanıcı ayse"] --> B1["RoleBinding"] --> R1["ClusterRole view"]
    G["Grup a02-devs"] --> B2["RoleBinding"] --> R2["ClusterRole edit"]
    U2["Kullanıcı mehmet"] --> B3["RoleBinding"] --> R3["Role deployer"]
    B1 & B2 & B3 -.-> P["Proje a02-rbac"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje ve Uygulama

```bash
cd ~/openshift/advanced/lab-a02-rbac
```

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

Parolayı `crc console --credentials` gösterir.

```bash
oc new-project a02-rbac
```

```bash
oc create deployment web --image=ghcr.io/hakanbayraktar/hello-web:v3
```

Rolleri denemek için projede bir Deployment olsun.

### 2. Kullanıcıya `view`

```bash
oc adm policy add-role-to-user view ayse -n a02-rbac
```

`Warning: User 'ayse' not found` ve `clusterrole.rbac.authorization.k8s.io/view added: "ayse"`. Komut, `view` ClusterRole'ünü `ayse`'ye bu projede bağlayan bir RoleBinding oluşturur. Kullanıcının henüz var olması gerekmez; bağ ada göre eşleşir.

`oc auth can-i FİİL KAYNAK --as=KULLANICI` soruyu o kullanıcının yerine sorar (kimliğe bürünme, impersonation); yanıt `yes` veya `no`.

```bash
oc auth can-i get pods -n a02-rbac --as=ayse
```

```bash
oc auth can-i get secrets -n a02-rbac --as=ayse
```

İlki `yes`, ikincisi `no`: `view` her şeyi okur ama Secret'ları okumaz.

```bash
oc delete deployment web -n a02-rbac --as=ayse
```

Beklenen:

```text
Error from server (Forbidden): deployments.apps "web" is forbidden: User "ayse" cannot delete resource "deployments" in API group "apps" in the namespace "a02-rbac"
```

İleti kimin, hangi fiili, hangi kaynakta, hangi projede yapamadığını söyler.

### 3. Gruba `edit`

```bash
oc adm policy add-role-to-group edit a02-devs -n a02-rbac
```

`Warning: Group 'a02-devs' not found` beklenir; bağlama yine oluşur. Grubu A01'deki gibi sonradan açabilirsiniz.

```bash
oc auth can-i create deployments -n a02-rbac --as=zeynep
```

```bash
oc auth can-i create deployments -n a02-rbac --as=zeynep --as-group=a02-devs
```

İlki `no`, ikincisi `yes`: yetki kişiden değil gruptan geliyor. `--as-group` soruyu o grubun üyesi olarak sorar.

```bash
oc auth can-i create rolebindings -n a02-rbac --as=zeynep --as-group=a02-devs
```

`no`: `edit` uygulama nesnelerini yazar (Secret dahil) ama yetki dağıtamaz.

### 4. Proje Yöneticisi: `admin`

```bash
oc adm policy add-role-to-user admin can -n a02-rbac
```

`clusterrole.rbac.authorization.k8s.io/admin added: "can"` (yine `not found` uyarısıyla).

```bash
oc auth can-i create rolebindings -n a02-rbac --as=can
```

```bash
oc auth can-i create resourcequotas -n a02-rbac --as=can
```

İlki `yes`, ikincisi `no`: `admin` projede rol dağıtabilir ama kendi kotasını değiştiremez. Kota küme yöneticisinin işidir (A05).

### 5. Özel Role

```bash
cat starter/role-deployer.yaml
```

`deployer` mevcut Deployment'ları güncelleyip ölçekleyebilir, Pod ve log okuyabilir. Oluşturma, silme, Secret ve RBAC yok. `metadata.namespace` yazılmadı; proje `-n` ile verilir.

```bash
oc apply -f starter/role-deployer.yaml -n a02-rbac
```

```bash
oc create rolebinding mehmet-deployer --role=deployer --user=mehmet -n a02-rbac
```

`--role` projedeki bir Role'ü, `--clusterrole` bir ClusterRole'ü bağlar.

```bash
oc scale deployment web --replicas=2 -n a02-rbac --as=mehmet
```

`deployment.apps/web scaled`: `--as` yalnızca soru sormaz, komutu gerçekten `mehmet` olarak çalıştırır.

```bash
oc delete deployment web -n a02-rbac --as=mehmet
```

`Forbidden ... User "mehmet" cannot delete resource "deployments"`.

```bash
oc get rolebindings -n a02-rbac -o wide
```

Beklenen (`AGE` sütunu çıkarıldı):

```text
NAME                    ROLE                               USERS       GROUPS                            SERVICEACCOUNTS
admin                   ClusterRole/admin                  kubeadmin
admin-0                 ClusterRole/admin                  can
edit                    ClusterRole/edit                               a02-devs
mehmet-deployer         Role/deployer                      mehmet
system:deployers        ClusterRole/system:deployer                                                      a02-rbac/deployer
system:image-builders   ClusterRole/system:image-builder                                                 a02-rbac/builder
system:image-pullers    ClusterRole/system:image-puller                system:serviceaccounts:a02-rbac
view                    ClusterRole/view                   ayse
```

`admin` bağı projeyi açan kullanıcıya otomatik verildi; aynı ad dolu olduğu için `can`'in bağı `admin-0` oldu. `system:` bağlarını OpenShift her projede kendisi oluşturur. OpenShift Pipelines kuruluysa (I10) `pipeline` SA'sı için iki bağ daha görünür: `openshift-pipelines-edit` ve `pipelines-scc-rolebinding`.

### 6. Yetki Matrisi

```bash
cat starter/matrix.txt
```

En az yetki matrisi: her satır bir kişi, bir işlem ve beklenen yanıt. Önce kâğıt üzerinde tasarlanır, sonra düzenli olarak sınanır.

```bash
bash starter/check-matrix.sh starter/matrix.txt a02-rbac
```

Beklenen (kısaltılmış):

```text
PASS ayse     -         get     pods            expected=yes got=yes
PASS ayse     -         get     secrets         expected=no  got=no
PASS zeynep   a02-devs  create  deployments     expected=yes got=yes
PASS mehmet   -         get     pods/log        expected=yes got=yes
PASS denetci  -         get     pods            expected=no  got=no
```

Betik her satır için `oc auth can-i` çalıştırır; 12 satırın hepsi `PASS`. `denetci`'ye hiçbir rol verilmedi; varsayılan yanıt `no`dur.

Şimdi bir yetkiyi geri alın ve matrisin bunu yakaladığını görün:

```bash
oc adm policy remove-role-from-user view ayse -n a02-rbac
```

```bash
bash starter/check-matrix.sh starter/matrix.txt a02-rbac
```

`FAIL ayse - get pods expected=yes got=no`; diğer satırlar `PASS`.

### 7. Aynısı Web Console'da

5. adımdan sonraki durum (6. adımda `ayse`'den geri aldığınız `view`'u görmek için bağı yeniden ekleyin ya da bu adıma 6. adımdan önce bakın). Console'da **User Management → RoleBindings**'i açın (Project: `a02-rbac`):

![Projedeki rol bağları](images/01-console-rolebindings.png)

1. İki `admin` bağı: `kubeadmin` (projeyi açan) ve `can`.
2. `edit` bir gruba (`a02-devs`) bağlı; **Subject kind** `Group`.
3. `mehmet-deployer`, ClusterRole (`CR`) değil projedeki Role'ü (`R deployer`) bağlıyor.
4. `view` → `ayse`.
5. **Create binding**: `oc adm policy add-role-to-user`'ın form karşılığı. Rolü, kişiyi ya da grubu ve projeyi seçersiniz.

> **Not:** Görüntüde bulanık satır, görüntüyü almak için geçici olarak eklenen bir bağdır; sizin listenizde olmaz.

**Role ref** sütunundaki `deployer` bağlantısı rolün sayfasını açar; kuralları (fiil, kaynak) orada görürsünüz. `oc describe role deployer`'ın karşılığıdır.

### 8. Kendiniz Deneyin

1. `mehmet` hata ayıklamak için `web` Pod'una `oc rsh` ile girebilmeli; başka hiçbir yetki eklenmemeli. `starter/role-deployer.yaml`'ın bir kopyasında `deployer` rolüne yalnızca gereken kuralı ekleyip uygulayın (ipucu: `oc rsh` Pod'un bir alt kaynağını (subresource) kullanır). `oc auth can-i ... --subresource=... --as=mehmet` ile sınayın, ardından matrisin bir kopyasına bu satırı ekleyip betiği yeniden çalıştırın. `starter/` altındaki dosyaları değiştirmeyin.
2. Bir arkadaşınız `ayse`'ye okuma yetkisini geri vermek için `oc create rolebinding ayse-view --role=view --user=ayse -n a02-rbac` çalıştırmış. Komut hatasız bitmiş ama `oc auth can-i get pods -n a02-rbac --as=ayse` hâlâ `no` diyor (7. adım için `view`'u yeniden eklediyseniz önce kaldırın). Komutu siz de çalıştırın, nedeni `oc get rolebinding ayse-view -o wide` çıktısından bulun ve düzeltin. Bağın `roleRef`'ini `oc edit` ile neden değiştiremiyorsunuz?
3. Denetim ekibi `denetci`'nin bütün projeleri okuyabilmesini ama hiçbir şeyi değiştirememesini istiyor. Bunu tek bir küme rolüyle verin (ipucu: `oc adm policy add-cluster-role-to-user` ve hazır `cluster-reader` rolü). `denetci`'nin `openshift-console` projesinde Pod okuyabildiğini, Secret okuyup okuyamadığını ve hiçbir yerde Deployment silemediğini `oc auth can-i` ile gösterin. Ardından matris betiğini çalıştırın: `denetci` satırı neden `FAIL`, matrisi mi yoksa yetkiyi mi düzeltmelisiniz? Bu bağ küme genelindedir ve proje silinince gitmez: bitirince `oc adm policy remove-cluster-role-from-user` ile kaldırın ve `oc get clusterrolebindings -o wide | grep denetci` komutunun boş döndüğünü görün.

## Temizlik

```bash
oc delete project a02-rbac
```

RoleBinding'ler ve `deployer` Role'ü projeyle birlikte silinir; bu labda küme genelinde bir nesne oluşturulmadı.
