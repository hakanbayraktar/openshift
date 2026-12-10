# LAB-10-03 — RBAC: En Az Yetkili Rol Matrisi

Bu labda Ekip A için iki proje (`m10-a-dev`, `m10-a-prod`) açarsınız, dört persona için bir yetki matrisini önce **kâğıtta** tasarlarsınız, sonra `oc adm policy` ile kurarsınız, aynı durumu YAML'dan yeniden üretip `oc diff` ile karşılaştırırsınız ve matrisin her hücresini `oc auth can-i` ile **kanıtlarsınız**. Son olarak bilerek bırakılmış bir fazla yetkiyi (`ClusterRoleBinding` ile `edit`) `who-can` ile bulup geri alırsınız.

| | |
|---|---|
| **Modül** | M10 — OpenShift Yönetimi (Blok A) |
| **Seviye** | Seviye 2 |
| **Süre** | ~55 dk |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` · `ENV-00` yalnızca okuma adımları (Adım 1'in Sandbox kısmı) |
| **Gerekli yetki** | **cluster-admin** (`kubeadmin`): proje açmak, `ClusterRole`/`ClusterRoleBinding` oluşturmak, kimliğe bürünmek. Doğrulamalar lab kullanıcılarıyla (`--as`/`--as-group` ve gerçek giriş) |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu lab kursun GCP VM'inde (OpenShift Local 5.0.0, `crc-host`, 2026-12-10) prova edildi; matrisin 16 hücresi `oc auth can-i` ile beklenen sonucu verdi. "Gerçek çıktı" blokları ve terminal görüntüleri bu provadan alındı. Provada yönetici adımları `oc login -u kubeadmin` yerine `crc-admin` context'inin ayrı bir kubeconfig kopyasıyla çalıştırıldı. Adım 8'deki `who-can` komutu provadan sonra değiştirildi (ilk 25 satır `zeynep`'i göstermiyordu).

## Amaç

Bu lab sonunda:

- Persona × kaynak × fiil biçiminde bir rol matrisi **tasarlayabileceksiniz** (H3, H10).
- Varsayılan `ClusterRole`'leri `RoleBinding` ile projeye bağlayabilecek, özel bir `Role` ve `ClusterRole` **yazabileceksiniz** (H3).
- Aynı yetkiyi önce elle (`oc adm policy`), sonra bildirimsel (YAML) **kurabilecek** ve `oc diff` ile karşılaştırabileceksiniz (H3).
- Matrisin her hücresini `oc auth can-i --as --as-group` ile **kanıtlayabilecek**, `oc adm policy who-can` ile fazla yetkiyi **bulup geri alabileceksiniz** (H4).

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Matris tasarımı (kâğıt) ~8 dk · Projeler ve elle bağlama ~12 dk · Özel roller ~8 dk · YAML ve `oc diff` ~7 dk · Kanıt ~10 dk · Fazla yetki avı ~6 dk · Gerçek giriş ~4 dk

## Ön Koşullar

- [ ] Ders notunun 5.5–5.7 (RBAC modeli, işletme, en az yetki) bölümleri okundu.
- [ ] LAB-10-02 tamamlandı: kullanıcılar ve gruplar (`team-a-dev`, `team-a-ops`, `team-a-leads`, `auditors`) var.
- [ ] Kurs deposu `~/openshift` altında (`labs/files/lab-10-03/` dosyaları için).

**Ön kontrol:**

```bash
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
oc get groups -l course=m10
FILES=~/openshift/modules/M10-openshift-administration/labs/files/lab-10-03
ls "$FILES"
mkdir -p ~/m10/lab-10-03
```

**Açıklama:** Dört grup listelenmiyorsa önce LAB-10-02'yi yapın (ileride `scripts/m10/seed-users.sh` bu adımı kısaltacak; betik henüz hazırlanıyor). `FILES` değişkeni lab manifest'lerinin dizinidir; yeni terminalde yeniden tanımlayın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME           USERS
auditors       denetci
team-a-dev     ayse, zeynep
team-a-leads   can
team-a-ops     mehmet
check-matrix.sh
clusterrole-quota-viewer.yaml
crb-auditors-quota-viewer.yaml
rbac-matrix.tsv
rolebindings-dev.yaml
rolebindings-prod.yaml
role-deployer.yaml
```

(`ls` çıktısı, terminal yerine dosyaya yazıldığı için provada her satırda bir ad gösterdi.)

![LAB-10-03 Ön kontrol: LAB-10-02'nin grupları ve lab dosyaları](images/LAB-10-03-adim-0.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Dört grup ve üyeleri: LAB-10-02 tamam; matrisin özneleri hazır.
2. **2 numaralı çerçeve** — Lab dosyaları: Matris (`rbac-matrix.tsv`), kanıt betiği ve YAML tanımları yerinde.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 veya 4.22.14 | DOCUMENTED | Deneysel — desteklenmiyor |
| `ENV-01 (yerel)` | DOCUMENTED | Aynı |
| `ENV-00` Developer Sandbox | DOCUMENTED (yalnızca Adım 1 Sandbox kısmı) | Kendi projenizde `oc get rolebindings`, `oc auth can-i --list`, `oc describe rolebinding`. Proje açma, `ClusterRole`, `--as` yapılamaz; Sandbox'ta size verilen rolün (`admin` mı `edit` mi) ne olduğu **doğrulanmalı** |

## Senaryo

Ekip A'nın lideri iki proje istiyor: geliştirmenin yapıldığı `m10-a-dev` ve canlı ortamı temsil eden `m10-a-prod`. Güvenlik ekibinin şartı "en az yetki": herkes işini yapabilmeli ama bir adım fazlasını yapamamalı, yetki kişiye değil gruba verilmeli ve her iddia kanıtlanmalı. Denetimden önce de bir "unutulmuş" yetki bulunacak.

**Personalar:**

| Persona | Grup | `m10-a-dev` | `m10-a-prod` | Cluster |
|---|---|---|---|---|
| Geliştirici | `team-a-dev` | `edit` | `view` | — |
| Operatör | `team-a-ops` | — | özel `deployer` + `view` | — |
| Ekip lideri | `team-a-leads` | `admin` | `view` | — |
| Denetçi | `auditors` | `view` | `view` | özel `m10-quota-viewer` (yalnızca kota/limit okuma) |

```mermaid
flowchart LR
    subgraph dev["m10-a-dev"]
      RB1["RB team-a-dev-edit → CR edit"]
      RB2["RB team-a-leads-admin → CR admin"]
      RB3["RB auditors-view → CR view"]
    end
    subgraph prod["m10-a-prod"]
      RB4["RB team-a-ops-deployer → Role deployer"]
      RB5["RB *-view → CR view"]
    end
    CRB["CRB m10-auditors-quota-viewer → CR m10-quota-viewer"]
    G1((team-a-dev)) --> RB1
    G2((team-a-leads)) --> RB2
    G3((auditors)) --> RB3 & CRB
    G4((team-a-ops)) --> RB4
```

## Adımlar

#### Adım 1 — Önce okuyun: varsayılan roller ne veriyor?

```bash
oc get clusterroles admin edit view basic-user self-provisioner cluster-admin
oc describe clusterrole edit | grep -E '^\s+secrets|^\s+rolebindings|^\s+resourcequotas|^\s+deployments\.apps' | head
oc describe clusterrole admin | grep -E '^\s+resourcequotas|^\s+rolebindings\.rbac' | head
oc describe clusterrole view | grep -E '^\s+secrets' || echo "view: no secrets rule"
```

**Açıklama:**

- `oc get clusterroles …`: Varsayılan rollerin var olduğunu görürsünüz. Belgedeki özetler (README 5.5) şöyledir: `admin` projede kota dışında her şeyi değiştirir; `edit` çoğu nesneyi değiştirir ama rolleri ve rol bağlamalarını göremez; `view` çoğu nesneyi görür, değiştiremez, rolleri göremez.
- `oc describe clusterrole edit`: Rolün kural tablosu (`Resources`, `Verbs`). `grep` ile yalnızca dört satırı süzersiniz:
  - `secrets`: `edit` Secret **okuyabilir ve yazabilir**. Kubernetes belgesi bunu açıkça yazar: `edit` Secret'lara erişebilir ve namespace'teki herhangi bir ServiceAccount ile Pod çalıştırabilir. Bu yüzden "geliştiriciye `edit` vermek" canlı ortamda düşünülerek alınması gereken bir karardır.
  - `resourcequotas`: `edit` ve `admin` için yalnızca okuma fiilleri görünmelidir (kota yönetimi cluster yöneticisindedir).
  - `rolebindings`: `edit`'te yok; `admin`'de var (başkasına rol verebilir).
- `view`'da `secrets` satırı **olmamalıdır**.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME               CREATED AT
admin              2026-11-01T03:48:27Z
edit               2026-11-01T03:48:27Z
view               2026-11-01T03:48:27Z
basic-user         2026-11-01T03:56:59Z
self-provisioner   2026-11-01T03:56:59Z
cluster-admin      2026-11-01T03:48:27Z
  secrets                      []   []   [create delete deletecollection get list patch update watch]
  deployments.apps/scale       []   []   [create delete deletecollection patch update get list watch]
  deployments.apps             []   []   [create delete deletecollection patch update get list watch]
  deployments.apps/rollback    []   []   [create delete deletecollection patch update]
  resourcequotas/status        []   []   [get list watch]
  resourcequotas               []   []   [get list watch]
  deployments.apps/status      []   []   [get list watch]
  rolebindings.rbac.authorization.k8s.io   []   []   [create delete deletecollection get list patch update watch]
  resourcequotas/status                    []   []   [get list watch]
  resourcequotas                           []   []   [get list watch]
view: no secrets rule
```

(Sütunlar burada daraltıldı.) `grep` deseni `deployments.apps` ile başlayan alt kaynakları da (`/scale`, `/rollback`, `/status`) ve `resourcequotas/status`'u yakalar; okunacak satırlar `secrets`, `resourcequotas` ve `rolebindings…`'dir. Matrisin "beklenen" sütununu **bu çıktıdan** doldurun, ezberden değil.

![LAB-10-03 Adım 1: edit, admin ve view rollerinin kritik satırları](images/LAB-10-03-adim-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `edit` için `secrets … [create delete … get list …]`: Geliştirici rolü Secret okur ve yazar.
2. **2 numaralı çerçeve** — `edit` için `resourcequotas [get list watch]`: Kotayı yalnızca okur.
3. **3 numaralı çerçeve** — `admin` için `rolebindings.rbac…`: Proje yöneticisi başkalarına rol verebilir.
4. **4 numaralı çerçeve** — `admin` için de `resourcequotas [get list watch]`: `admin` bile kotayı değiştiremez.
5. **5 numaralı çerçeve** — `view: no secrets rule`: `view` Secret görmez.

**`ENV-00` Sandbox (yalnızca okuma):** `oc get rolebindings -n "$(oc project -q)"`, `oc describe rolebinding <ad>`, `oc auth can-i --list | head -20`. Size atanmış rolü ve onu veren rol bağlamasını yazın; Sandbox'ta lab burada biter.

#### Adım 2 — Matrisi kâğıtta doldurun

`$FILES/rbac-matrix.tsv` dosyasını açın ama **son sütuna bakmadan** kendi tablonuzu `~/m10/lab-10-03/rbac-matrix.md` dosyasına yazın:

| # | Kullanıcı | Grup | Fiil | Kaynak | Proje | Sizce? |
|---|---|---|---|---|---|---|
| 1 | ayse | team-a-dev | create | deployments | m10-a-dev | |
| 2 | ayse | team-a-dev | create | deployments | m10-a-prod | |
| 3 | ayse | team-a-dev | get | secrets | m10-a-dev | |
| 4 | ayse | team-a-dev | get | secrets | m10-a-prod | |
| 5 | ayse | team-a-dev | create | rolebindings | m10-a-dev | |
| 6 | mehmet | team-a-ops | patch | deployments | m10-a-prod | |
| 7 | mehmet | team-a-ops | delete | deployments | m10-a-prod | |
| 8 | mehmet | team-a-ops | get | pods/log | m10-a-prod | |
| 9 | mehmet | team-a-ops | create | deployments | m10-a-dev | |
| 10 | denetci | auditors | list | pods | m10-a-prod | |
| 11 | denetci | auditors | get | secrets | m10-a-prod | |
| 12 | denetci | auditors | list | resourcequotas | (tüm projeler) | |
| 13 | can | team-a-leads | create | rolebindings | m10-a-dev | |
| 14 | can | team-a-leads | create | resourcequotas | m10-a-dev | |
| 15 | can | team-a-leads | delete | deployments | m10-a-prod | |
| 16 | zeynep | team-a-dev | delete | deployments | m10-a-prod | |

**Doğrulama:** 16 hücrenin hepsine `evet`/`hayır` yazdınız mı? İzin ve ret sayısı dengeli mi (plan: en az 12 hücre, ikisi de var)?

#### Adım 3 — Projeleri açın ve gruplara varsayılan rolleri bağlayın (elle)

```bash
oc new-project m10-a-dev
oc new-project m10-a-prod
oc label namespace m10-a-dev m10-a-prod course=m10
oc adm policy add-role-to-group edit team-a-dev -n m10-a-dev --rolebinding-name=team-a-dev-edit
oc adm policy add-role-to-group admin team-a-leads -n m10-a-dev --rolebinding-name=team-a-leads-admin
oc adm policy add-role-to-group view auditors -n m10-a-dev --rolebinding-name=auditors-view
oc adm policy add-role-to-group view team-a-dev -n m10-a-prod --rolebinding-name=team-a-dev-view
oc adm policy add-role-to-group view team-a-leads -n m10-a-prod --rolebinding-name=team-a-leads-view
oc adm policy add-role-to-group view team-a-ops -n m10-a-prod --rolebinding-name=team-a-ops-view
oc adm policy add-role-to-group view auditors -n m10-a-prod --rolebinding-name=auditors-view
oc get rolebindings -n m10-a-dev -o custom-columns='NAME:.metadata.name,KIND:.roleRef.kind,ROLE:.roleRef.name,SUBJECTS:.subjects[*].name'
```

**Açıklama:**

- `oc new-project`: `kubeadmin` iki projeyi açar; projelerde `kubeadmin`'e bağlı bir `admin` RoleBinding'i de oluşur (proje şablonundan; LAB-10-06).
- `oc adm policy add-role-to-group ROL GRUP -n PROJE`: Bir **ClusterRole**'ü (`edit`, `admin`, `view`) bir gruba, **yalnızca o projede** geçerli bir rol bağlaması (`RoleBinding`) ile bağlar. Bu, RBAC'ın en sık kullanılan desenidir: rol cluster düzeyinde bir kez tanımlanır, her projede ayrı bağlanır (README 5.5).
- `-n` **unutulursa** bağ etkin projeye gider; yanlış projeye yetki vermek sık hatadır.
- `--rolebinding-name=…`: Rol bağlamasının adını siz belirlersiniz. Verilmezse `oc` varsayılan bir ad üretir; burada YAML dosyalarıyla aynı adlar kullanılır, böylece Adım 5'te `oc diff` aynı nesneleri karşılaştırır.
- Son komut bağları `custom-columns` ile özetler: `KIND` bağın `ClusterRole`'e mi `Role`'e mi başvurduğunu, `ROLE` rolün adını gösterir. Her sütun ayrı bir JSON yoludur; iki alanı tek sütunda birleştiremezsiniz (`.roleRef.kind/.roleRef.name` gibi bir ifade boş sütun verir).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Now using project "m10-a-dev" on server "https://api.crc.testing:6443".
…
Now using project "m10-a-prod" on server "https://api.crc.testing:6443".
…
namespace/m10-a-dev labeled
namespace/m10-a-prod labeled
clusterrole.rbac.authorization.k8s.io/edit added: "team-a-dev"
clusterrole.rbac.authorization.k8s.io/admin added: "team-a-leads"
clusterrole.rbac.authorization.k8s.io/view added: "auditors"
clusterrole.rbac.authorization.k8s.io/view added: "team-a-dev"
clusterrole.rbac.authorization.k8s.io/view added: "team-a-leads"
clusterrole.rbac.authorization.k8s.io/view added: "team-a-ops"
clusterrole.rbac.authorization.k8s.io/view added: "auditors"
NAME                    KIND          ROLE                   SUBJECTS
admin                   ClusterRole   admin                  kubeadmin
auditors-view           ClusterRole   view                   auditors
system:deployers        ClusterRole   system:deployer        deployer
system:image-builders   ClusterRole   system:image-builder   builder
system:image-pullers    ClusterRole   system:image-puller    system:serviceaccounts:m10-a-dev
team-a-dev-edit         ClusterRole   edit                   team-a-dev
team-a-leads-admin      ClusterRole   admin                  team-a-leads
```

Listede sizin kurmadığınız üç `system:` bağı da vardır: Her yeni projede OpenShift `deployer` ve `builder` ServiceAccount'larına ve projedeki bütün SA'lara (`system:serviceaccounts:m10-a-dev` grubu) image çekme yetkisi veren bağları kendisi oluşturur. Bunlar lab bağı değildir; dokunmayın.

![LAB-10-03 Adım 3: projeler ve gruplara bağlanan varsayılan roller](images/LAB-10-03-adim-3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `namespace/… labeled`: İki proje temizlikte etiketle bulunabilsin diye `course=m10` aldı.
2. **2 numaralı çerçeve** — `clusterrole…/edit added: "team-a-dev"`: `oc adm policy` ileti biçimi; "ClusterRole `edit` bu projede `team-a-dev`'e bağlandı" demek.
3. **3 numaralı çerçeve** — `admin  ClusterRole  admin  kubeadmin`: Projeyi açan `kubeadmin`'e proje şablonundan gelen bağ.
4. **4 numaralı çerçeve** — `team-a-dev-edit`, `team-a-leads-admin`: Sizin kurduğunuz bağlar; adları `--rolebinding-name` ile verildi, `KIND` sütunu `ClusterRole`.

> **Uyarı — `add-role-to-*` ile `add-cluster-role-to-*` farkı:** `oc adm policy add-cluster-role-to-group edit team-a-dev` komutu bir `ClusterRoleBinding` oluşturur ve `edit`'i **bütün projelerde** verir; `-n` bu komutta yok sayılır. İki komut adları yüzünden sıkça karıştırılır. Adım 8'deki "kasıtlı fazla yetki" tam olarak bu hatadır.

#### Adım 4 — Özel roller: `deployer` (proje) ve `m10-quota-viewer` (cluster)

Önce elle, sonra dosyayla:

```bash
oc create role deployer -n m10-a-prod --verb=get,list,watch,update,patch --resource=deployments.apps --dry-run=client -o yaml | head -20
oc apply -f "$FILES/role-deployer.yaml"
oc adm policy add-role-to-group deployer team-a-ops -n m10-a-prod --role-namespace=m10-a-prod --rolebinding-name=team-a-ops-deployer
oc apply -f "$FILES/clusterrole-quota-viewer.yaml"
oc apply -f "$FILES/crb-auditors-quota-viewer.yaml"
oc describe role deployer -n m10-a-prod
```

**Açıklama:**

- `oc create role AD --verb=… --resource=…`: Proje içi bir `Role` üretir (belge: `rbac-creating-local-role.adoc`). `--dry-run=client -o yaml` ile yalnızca YAML'ını görürsünüz: `oc create role` tek bir kural satırı üretir; `deployer` beş kural satırı gerektirdiği için rolü dosyadan uygularsınız. Dosyayı açıp okuyun: Deployment'ı **güncelleyebilir/ölçekleyebilir** ama oluşturamaz/silemez, Pod ve log okuyabilir, Secret okuyamaz.
- `add-role-to-group deployer … --role-namespace=m10-a-prod`: `--role-namespace` verildiğinde bağ bir **Role**'e (proje içi) işaret eder; verilmezse aynı adlı bir **ClusterRole** aranır (`oc` kaynak kodu). Bu bayrağı unutmak `clusterrole "deployer" not found` benzeri bir hataya veya yanlış role bağlamaya yol açar.
- `m10-quota-viewer` bir **ClusterRole**'dür ve `ClusterRoleBinding` ile `auditors`'a bağlanır: denetçi her projedeki kota ve `LimitRange`'i okuyabilir ama başka hiçbir şeyi. Matrisin bilinçli tek cluster kapsamlı yetkisi budur.
- Neden bu `ClusterRole`'ü `RoleBinding` ile bağlamazsınız? Çünkü denetçinin **bütün** projelerin kotasını görmesi istenir; tek tek projelere rol bağlaması eklemek yerine dar bir rolü geniş kapsamla vermek burada daha az bağlama, aynı en az yetki demektir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: deployer
  namespace: m10-a-prod
rules:
- apiGroups:
  - apps
  resources:
  - deployments
  verbs:
  - get
  - list
  - watch
  - update
  - patch
role.rbac.authorization.k8s.io/deployer created
role.rbac.authorization.k8s.io/deployer added: "team-a-ops"
clusterrole.rbac.authorization.k8s.io/m10-quota-viewer created
clusterrolebinding.rbac.authorization.k8s.io/m10-auditors-quota-viewer created
Name:         deployer
Labels:       course=m10
Annotations:  <none>
PolicyRule:
  Resources               Non-Resource URLs  Resource Names  Verbs
  ---------               -----------------  --------------  -----
  deployments.apps        []                 []              [get list watch update patch]
  pods                    []                 []              [get list watch]
  replicasets.apps        []                 []              [get list watch]
  deployments.apps/scale  []                 []              [get update patch]
  pods/log                []                 []              [get]
```

![LAB-10-03 Adım 4: deployer Role'ü ve m10-quota-viewer ClusterRole'ü](images/LAB-10-03-adim-4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `kind: Role`: `oc create role --dry-run=client` tek kurallı bir Role üretti; beş kural için dosya kullanılır.
2. **2 numaralı çerçeve** — `role…/deployer added: "team-a-ops"`: İletideki `role` (ClusterRole değil) `--role-namespace`'in işe yaradığını gösterir.
3. **3 numaralı çerçeve** — `clusterrolebinding…/m10-auditors-quota-viewer created`: Matrisin bilinçli tek cluster kapsamlı bağı.
4. **4 numaralı çerçeve** — `deployments.apps/scale [get update patch]`: Operatör ölçekleyebilir; listede `create` ve `delete` yok, `secrets` satırı da yok.

#### Adım 5 — Önce elle, sonra bildirimsel: `oc diff`

Elle kurduğunuz bağlar ile Git'e girecek YAML'ı karşılaştırın:

```bash
oc diff -f "$FILES/rolebindings-dev.yaml"; echo "exit=$?"
oc diff -f "$FILES/rolebindings-prod.yaml"; echo "exit=$?"
oc apply -f "$FILES/rolebindings-dev.yaml" -f "$FILES/rolebindings-prod.yaml"
oc diff -f "$FILES/rolebindings-dev.yaml" -f "$FILES/rolebindings-prod.yaml"; echo "exit=$?"
```

**Açıklama:**

- `oc diff -f dosya`: Dosyadaki nesneleri cluster'daki halleriyle karşılaştırır ve farkı `diff` biçiminde gösterir. Çıkış kodu `0` = fark yok, `1` = fark var, `>1` = hata.
- İlk iki komutta beklenen tek fark `labels: course: m10` satırıdır: `oc adm policy` etiket koymaz. Rol, özne ve bağ adları aynıdır; yani elle kurduğunuz durum ile bildirimsel tanım **anlamca** aynıdır.
- `oc apply` etiketleri ekler; son `oc diff` `exit=0` vermelidir. `oc apply` her bağ için bir kez `Warning: resource rolebindings/… is missing the kubectl.kubernetes.io/last-applied-configuration annotation …` yazar: bağlar `oc adm policy` ile (bildirimsel değil) oluşturulduğu için `oc apply`'ın sakladığı "son uygulanan" kaydı yoktur; `oc apply` bunu kendiliğinden ekler. Bir kez görülür ve zararsızdır; elle kurulandan bildirimsele geçişin doğal izidir (LAB-10-01 Adım 4'teki uyarı kutusu).
- **Ders:** Önce `oc adm policy` ile ne yaptığınızı öğrenirsiniz; kalıcı tanım YAML'da, Git'te durur (M10-B'de Kustomize, M29'da GitOps).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; kısaltıldı):**

```text
diff -u -N /tmp/LIVE-…/rbac.authorization.k8s.io.v1.RoleBinding.m10-a-dev.auditors-view /tmp/MERGED-…/…
--- /tmp/LIVE-…/rbac.authorization.k8s.io.v1.RoleBinding.m10-a-dev.auditors-view
+++ /tmp/MERGED-…/rbac.authorization.k8s.io.v1.RoleBinding.m10-a-dev.auditors-view
@@ -2,6 +2,8 @@
 kind: RoleBinding
 metadata:
   creationTimestamp: "2026-12-10T15:17:53Z"
+  labels:
+    course: m10
   name: auditors-view
   namespace: m10-a-dev
   resourceVersion: "77303"
… (team-a-dev-edit ve team-a-leads-admin için aynı fark)
exit=1
… (m10-a-prod: beş bağın hepsinde yalnızca aynı labels farkı)
exit=1
Warning: resource rolebindings/team-a-dev-edit is missing the kubectl.kubernetes.io/last-applied-configuration annotation which is required by oc apply. oc apply should only be used on resources created declaratively by either oc create --save-config or oc apply. The missing annotation will be patched automatically.
rolebinding.rbac.authorization.k8s.io/team-a-dev-edit configured
… (aynı Warning her bağ için; toplam 8)
rolebinding.rbac.authorization.k8s.io/team-a-leads-admin configured
rolebinding.rbac.authorization.k8s.io/auditors-view configured
rolebinding.rbac.authorization.k8s.io/team-a-dev-view configured
rolebinding.rbac.authorization.k8s.io/team-a-leads-view configured
rolebinding.rbac.authorization.k8s.io/team-a-ops-view configured
rolebinding.rbac.authorization.k8s.io/team-a-ops-deployer configured
rolebinding.rbac.authorization.k8s.io/auditors-view configured
exit=0
```

![LAB-10-03 Adım 5: elle kurulan bağlar ile YAML arasındaki tek fark](images/LAB-10-03-adim-5.png)

**Görüntüde neye bakmalısınız?**

1. **1 ve 2 numaralı çerçeveler** — `+  labels: / +    course: m10`: İki projede de tek fark etiket. Rol, özne ve bağ adları aynı; elle kurulan durum ile bildirimsel tanım anlamca eş.
2. **3 numaralı çerçeve** — `missing the kubectl.kubernetes.io/last-applied-configuration annotation`: `oc adm policy` ile kurulmuş nesneye ilk `oc apply`; uyarı beklenir, kayıt kendiliğinden eklenir.
3. **4 numaralı çerçeve** — `exit=0`: Artık cluster ile Git'teki dosya birebir aynı.

#### Adım 6 — Kasıtlı fazla yetki

Gerçek hayatta "geçici" diye verilip unutulan bir yetkiyi canlandırın:

```bash
oc adm policy add-cluster-role-to-user edit zeynep --rolebinding-name=m10-oops-edit
oc label clusterrolebinding m10-oops-edit course=m10
oc auth can-i delete deployments -n m10-a-prod --as=zeynep --as-group=team-a-dev
```

**Açıklama:**

- `add-cluster-role-to-user edit zeynep`: `zeynep`'e **kişi olarak**, **bütün projelerde** `edit` verir (`ClusterRoleBinding`). İki kuralı birden çiğner: kişiye bağ ve cluster kapsamı.
- `can-i` artık `yes` der: `zeynep` canlı projede Deployment silebilir. Matrisin 16. hücresi bozuldu.
- `Warning: User 'zeynep' not found`: `zeynep` hiç giriş yapmadığı için `User` nesnesi yok. `oc adm policy` uyarır ama bağı yine kurar: RBAC özneleri ad olarak tutar, kullanıcının var olup olmadığına bakmaz. Yanlış yazılmış bir ad da aynı şekilde sessizce bağlanır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Warning: User 'zeynep' not found
clusterrole.rbac.authorization.k8s.io/edit added: "zeynep"
clusterrolebinding.rbac.authorization.k8s.io/m10-oops-edit labeled
yes
```

![LAB-10-03 Adım 6: kişiye cluster kapsamlı edit](images/LAB-10-03-adim-6.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Warning: User 'zeynep' not found` ve `edit added: "zeynep"`: Uyarıya rağmen `ClusterRoleBinding` kuruldu.
2. **2 numaralı çerçeve** — `yes`: `zeynep` artık `m10-a-prod`'da Deployment silebilir.

#### Adım 7 — Matrisi kanıtlayın

```bash
bash "$FILES/check-matrix.sh" "$FILES/rbac-matrix.tsv" | tee ~/m10/lab-10-03/matrix-result.txt
oc auth can-i create deployments -n m10-a-dev --as=ayse
oc auth can-i create deployments -n m10-a-dev --as=ayse --as-group=team-a-dev
```

**Açıklama:**

- `check-matrix.sh`: `rbac-matrix.tsv`'deki her satır için `oc auth can-i FİİL KAYNAK -n PROJE --as=KULLANICI --as-group=GRUP` sorar ve sonucu beklenenle karşılaştırır. Yalnızca soru sorar, hiçbir şey değiştirmez. `pods/log` gibi alt kaynaklar `--subresource=log` olarak gönderilir; `-A` satırı `--all-namespaces` olur. Betik başlamadan önce kimliğe bürünme yetkiniz olduğunu (`oc auth can-i impersonate users`) denetler; yoksa çıkış kodu 2 ile durur. Bir satıra `yes`/`no` dışında bir yanıt gelirse (ör. bağlantı hatası, yanlış kaynak adı) o satır `ERROR` olur ve betik 2 ile biter; böylece bir hata, beklenen değeri `no` olan satırlarda yanlışlıkla PASS sayılmaz. Betiği açıp okuyun: kısa bir döngüdür, kurs reposundadır (`STATICALLY_VALIDATED`, `bash -n`).
- Beklenen: 15 PASS, 1 FAIL — `zeynep … delete deployments m10-a-prod` satırı (`expected=no got=yes`). Matris hatayı yakaladı.
- Son iki satır: `--as-group` olmadan `ayse` `no` alır; çünkü yetkiyi kişi değil grup taşır ve kimliğe bürünme grup üyeliğini kendiliğinden getirmez (LAB-10-01 Adım 8).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
PASS  ayse     team-a-dev   create  deployments     m10-a-dev    expected=yes got=yes
PASS  ayse     team-a-dev   create  deployments     m10-a-prod   expected=no  got=no
PASS  ayse     team-a-dev   get     secrets         m10-a-dev    expected=yes got=yes
PASS  ayse     team-a-dev   get     secrets         m10-a-prod   expected=no  got=no
PASS  ayse     team-a-dev   create  rolebindings    m10-a-dev    expected=no  got=no
PASS  mehmet   team-a-ops   patch   deployments     m10-a-prod   expected=yes got=yes
PASS  mehmet   team-a-ops   delete  deployments     m10-a-prod   expected=no  got=no
PASS  mehmet   team-a-ops   get     pods/log        m10-a-prod   expected=yes got=yes
PASS  mehmet   team-a-ops   create  deployments     m10-a-dev    expected=no  got=no
PASS  denetci  auditors     list    pods            m10-a-prod   expected=yes got=yes
PASS  denetci  auditors     get     secrets         m10-a-prod   expected=no  got=no
PASS  denetci  auditors     list    resourcequotas  -A           expected=yes got=yes
PASS  can      team-a-leads create  rolebindings    m10-a-dev    expected=yes got=yes
PASS  can      team-a-leads create  resourcequotas  m10-a-dev    expected=no  got=no
PASS  can      team-a-leads delete  deployments     m10-a-prod   expected=no  got=no
FAIL  zeynep   team-a-dev   delete  deployments     m10-a-prod   expected=no  got=yes
PASS=15 FAIL=1 ERROR=0
no
yes
```

![LAB-10-03 Adım 7: matrisin 16 hücresi ve tek FAIL](images/LAB-10-03-adim-7.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `FAIL  zeynep … expected=no got=yes` ve `PASS=15 FAIL=1 ERROR=0`: Matris, Adım 6'daki fazla yetkiyi yakaladı; diğer 15 hücre tasarımla aynı.
2. **2 numaralı çerçeve** — `no`: `--as-group` olmadan `ayse` bir şey yapamıyor gibi görünür.
3. **3 numaralı çerçeve** — `yes`: Grup eklenince doğru sonuç. Yetkiyi kişi değil grup taşıyor.

**Doğrulama:** Kâğıttaki tahminleriniz kaç hücrede tuttu? Tutmayan hücreleri `rbac-matrix.md`'ye "neden" sütunuyla not edin.

#### Adım 8 — Fazla yetkiyi bulun ve geri alın

Bir denetçi gibi davranın: matris FAIL vermeseydi bile fazla yetkiyi nasıl bulurdunuz?

```bash
oc adm policy who-can delete deployments -n m10-a-prod | grep -v 'system:serviceaccount:'
oc get clusterrolebindings -o jsonpath='{range .items[?(@.subjects[0].kind=="User")]}{.metadata.name}{"\t"}{.roleRef.name}{"\t"}{.subjects[*].name}{"\n"}{end}'
oc adm policy remove-cluster-role-from-user edit zeynep --rolebinding-name=m10-oops-edit
oc get clusterrolebinding m10-oops-edit 2>&1 | tail -1
bash "$FILES/check-matrix.sh" "$FILES/rbac-matrix.tsv" | tail -1
```

**Açıklama:**

- `oc adm policy who-can FİİL KAYNAK -n PROJE`: Bu işlemi yapabilen **kullanıcıları ve grupları** listeler. Liste uzundur: provada `Users:` altında 40'tan fazla platform ServiceAccount'ı (`system:serviceaccount:…`) vardı ve alfabetik sırada en sona düşen `zeynep` ilk 25 satırda görünmüyordu. `grep -v 'system:serviceaccount:'` bu satırları gizler; geriye `kubeadmin`, `system:admin`, `system:cluster-admins` ve `system:masters` grupları ve… `zeynep` kalır. `team-a-ops` listede **yok** (yalnızca patch). Listede bir kişi adı görmek alarm işaretidir.
- Son satırdaki `Error during evaluation, results may not be complete: clusterrole… "crc-hostpath-external-health-monitor-controller-runner" not found`: OpenShift Local'daki bir `ClusterRoleBinding` var olmayan bir `ClusterRole`'e işaret ediyor; `who-can` bu bağı değerlendiremediğini dürüstçe söylüyor. OpenShift Local'a özgü bir artıktır ve bu labın sonucunu etkilemez; ama gerçek bir denetimde "sonuç eksik olabilir" uyarısını yok saymayın.
- `jsonpath` süzgeci `?(@.subjects[0].kind=="User")`: İlk öznesi **kullanıcı** olan `ClusterRoleBinding`'leri listeler (cluster kapsamında kişiye bağ avı). Provada 12 satır çıktı: `system:kube-apiserver`, `system:kube-scheduler` gibi sertifikayla kimlik doğrulayan platform kullanıcıları (`system:` önekli), OpenShift Local'ın `kubeadmin` bağı (ürünün bilinçli tercihi, README 5.15) ve `m10-oops-edit → zeynep`. `system:` önekli olmayan her satır gerekçe ister. Süzgeç yalnızca ilk özneye bakar; gerçek bir denetimde bütün özneleri taramanız gerekir (Challenge 2).
- `remove-cluster-role-from-user … --rolebinding-name=m10-oops-edit`: Kullanıcıyı bağdan çıkarır; bağda başka özne kalmazsa `oc` bağı siler (`NotFound` beklenir). Kaynaktan kapatıldı: `oc` `modify_roles.go` boş kalan bağı siler; bağ `rbac.authorization.kubernetes.io/autoupdate: "false"` taşıyorsa silmez ve boş bırakır.
- Son satır: `PASS=16 FAIL=0 ERROR=0`.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
resourceaccessreviewresponse.authorization.openshift.io/<unknown>

Namespace: m10-a-prod
Verb:      delete
Resource:  deployments.apps

Users:  kubeadmin
        system:admin
        zeynep
Groups: system:cluster-admins
        system:masters

Error during evaluation, results may not be complete: clusterrole.rbac.authorization.k8s.io "crc-hostpath-external-health-monitor-controller-runner" not found
kube-apiserver	kube-apiserver	system:kube-apiserver
kubeadmin	cluster-admin	kubeadmin
m10-oops-edit	edit	zeynep
system:kube-controller-manager	system:kube-controller-manager	system:kube-controller-manager
system:kube-scheduler	system:kube-scheduler	system:kube-scheduler
system:node-admin	system:node-admin	system:master system:kube-apiserver system:node-admins
system:node-admins	system:node-admin	system:master system:node-admins
system:node-proxier	system:node-proxier	system:kube-proxy
system:openshift:controller:kube-apiserver-check-endpoints-auth-delegator	system:auth-delegator	system:serviceaccount:openshift-kube-apiserver:check-endpoints
system:openshift:controller:kube-apiserver-check-endpoints-crd-reader	system:openshift:controller:check-endpoints-crd-reader	system:serviceaccount:openshift-kube-apiserver:check-endpoints
system:openshift:controller:kube-apiserver-check-endpoints-node-reader	system:openshift:controller:check-endpoints-node-reader	system:serviceaccount:openshift-kube-apiserver:check-endpoints
system:volume-scheduler	system:volume-scheduler	system:kube-scheduler
clusterrole.rbac.authorization.k8s.io/edit removed: "zeynep"
Error from server (NotFound): clusterrolebindings.rbac.authorization.k8s.io "m10-oops-edit" not found
PASS=16 FAIL=0 ERROR=0
```

Provada `who-can` ilk denemede `sed -n '1,25p'` ile kesilmişti ve `zeynep` görünmedi; yukarıdaki `who-can` çıktısı komut düzeltildikten sonra aynı durum (proje + `m10-oops-edit`) yeniden kurularak alındı.

![LAB-10-03 Adım 8: who-can ile fazla yetkinin bulunması ve geri alınması](images/LAB-10-03-adim-8.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `zeynep`: Prod'da Deployment silebilenler arasında bir kişi adı. Diğer kullanıcılar cluster-admin ve `system:admin`.
2. **2 numaralı çerçeve** — `m10-oops-edit  edit  zeynep`: Fazla yetkinin kaynağı: kişiye bağlanmış cluster kapsamlı `edit`.
3. **3 numaralı çerçeve** — `NotFound`: `remove-cluster-role-from-user` bağda başka özne kalmadığı için bağı sildi.
4. **4 numaralı çerçeve** — `PASS=16 FAIL=0 ERROR=0`: Matris yeniden tamamen yeşil.

#### Adım 9 — Gerçek girişle bir hücre

`--as` yetkilendirmeyi sınar; şimdi kimlik doğrulamayı da sınayın. LAB-10-02'de `ayse` için kubeconfig oluşturdunuz:

```bash
oc --kubeconfig="$HOME/m10/kc/ayse" auth can-i create deployments -n m10-a-dev
oc --kubeconfig="$HOME/m10/kc/ayse" create deployment hello --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 -n m10-a-dev
oc --kubeconfig="$HOME/m10/kc/ayse" create deployment hello --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 -n m10-a-prod
oc --kubeconfig="$HOME/m10/kc/ayse" get secrets -n m10-a-prod
```

**Açıklama:** `ayse` gerçek token'ıyla geldiğinde OAuth sunucusu onun `team-a-dev` üyeliğini de taşır; `--as-group` gerekmez. Dev'de oluşturma başarılı, prod'da `Forbidden`, prod'da Secret listeleme `Forbidden`. `~/m10/kc/ayse` yoksa LAB-10-02 Adım 6'daki `oc login` satırını tekrarlayın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
yes
deployment.apps/hello created
error: failed to create deployment: deployments.apps is forbidden: User "ayse" cannot create resource "deployments" in API group "apps" in the namespace "m10-a-prod"
Error from server (Forbidden): secrets is forbidden: User "ayse" cannot list resource "secrets" in API group "" in the namespace "m10-a-prod"
```

![LAB-10-03 Adım 9: ayse gerçek token'ıyla](images/LAB-10-03-adim-9.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `yes`: `ayse`'nin kendi token'ı; `--as-group` gerekmedi, çünkü OAuth girişi grup üyeliğini taşır.
2. **2 numaralı çerçeve** — `deployment.apps/hello created`: Dev'de `edit` çalışıyor.
3. **3 numaralı çerçeve** — Prod'da oluşturma `forbidden`: `view` yalnızca okur.
4. **4 numaralı çerçeve** — Prod'da Secret listeleme `Forbidden`: `view` Secret göstermez.

> **Not — Kimliği doğrulanmamış erişim:** Belge, kimliği doğrulanmamış kullanıcılara (`system:unauthenticated`) verilen cluster bağlarını ayrıca anlatır (`unauthenticated-users-cluster-role-binding-con.adoc`). Bir bakış atın: `oc get clusterrolebindings -o jsonpath='{range .items[?(@.subjects[0].name=="system:unauthenticated")]}{.metadata.name}{" -> "}{.roleRef.name}{"\n"}{end}'`. Bu bağlar sürüm keşfi gibi asgari işler içindir; değiştirmek bu modülün konusu değildir (M33-A). Provada (sıfırdan kurulmuş 5.0.0) bu komut **boş** çıktı verdi: README 5.7'deki "4.17'den beri `system:unauthenticated`'ın varsayılan cluster bağı yok" bilgisiyle uyumlu.

## Sonuç Doğrulaması

```bash
bash "$FILES/check-matrix.sh" "$FILES/rbac-matrix.tsv" | tail -1
oc adm policy who-can delete secrets -n m10-a-prod | sed -n '/Users:/,/Groups:/p'
oc get rolebindings -n m10-a-dev -o name; oc get rolebindings -n m10-a-prod -o name
oc get clusterrolebindings -l course=m10 -o name
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `who-can` listesi kısaltıldı):**

```text
PASS=16 FAIL=0 ERROR=0
Users:  kubeadmin
        system:admin
        system:kube-controller-manager
        system:serviceaccount:kube-system:generic-garbage-collector
        …  (toplam 41 satır, hepsi kubeadmin, system:admin, system:kube-controller-manager veya system:serviceaccount:…)
Groups: system:cluster-admins
rolebinding.rbac.authorization.k8s.io/admin
rolebinding.rbac.authorization.k8s.io/auditors-view
rolebinding.rbac.authorization.k8s.io/system:deployers
rolebinding.rbac.authorization.k8s.io/system:image-builders
rolebinding.rbac.authorization.k8s.io/system:image-pullers
rolebinding.rbac.authorization.k8s.io/team-a-dev-edit
rolebinding.rbac.authorization.k8s.io/team-a-leads-admin
rolebinding.rbac.authorization.k8s.io/admin
rolebinding.rbac.authorization.k8s.io/auditors-view
rolebinding.rbac.authorization.k8s.io/system:deployers
rolebinding.rbac.authorization.k8s.io/system:image-builders
rolebinding.rbac.authorization.k8s.io/system:image-pullers
rolebinding.rbac.authorization.k8s.io/team-a-dev-view
rolebinding.rbac.authorization.k8s.io/team-a-leads-view
rolebinding.rbac.authorization.k8s.io/team-a-ops-deployer
rolebinding.rbac.authorization.k8s.io/team-a-ops-view
clusterrolebinding.rbac.authorization.k8s.io/m10-auditors-quota-viewer
```

`sed -n '/Users:/,/Groups:/p'` aralığı `Groups:` satırında durduğu için yalnızca ilk grup görünür; bu doğrulama için yeterlidir (aradığınız, `Users:` listesinde lab kullanıcısı olmaması).

- [ ] `PASS=16 FAIL=0 ERROR=0`.
- [ ] `who-can delete secrets -n m10-a-prod` listesinde lab kullanıcısı (`ayse`, `zeynep`, `mehmet`, `can`, `denetci`) yok.
- [ ] Bütün lab bağlarının öznesi grup; kişiye bağ yok (projelerdeki `kubeadmin` `admin` bağı ve `system:deployers`, `system:image-builders`, `system:image-pullers` hariç — proje açılışından gelir).
- [ ] Etiketli tek `ClusterRoleBinding`: `m10-auditors-quota-viewer`.
- [ ] `rbac-matrix.md`'de tahmin ↔ sonuç ve tutmayan hücrelerin nedeni yazılı.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `ayse` her şeye `no` alıyor | `--as-group` verilmedi | `--as=ayse --as-group=team-a-dev` |
| Bağ yanlış projede | `-n` unutuldu, etkin proje kullanıldı | `oc get rolebindings -A -l … ` veya `oc get rolebinding AD -n <yanlış proje>`; `oc delete rolebinding AD -n <yanlış proje>` |
| `deployer` bağı `ClusterRole` arıyor | `--role-namespace` verilmedi | Bağı silip `--role-namespace=m10-a-prod` ile yeniden oluşturun veya YAML'dan uygulayın |
| ClusterRole oluşturdum ama kimse kullanamıyor | Rol tek başına yetki vermez; bağ yok | `RoleBinding` veya `ClusterRoleBinding` oluşturun |
| Role'e `nodes` yazdım, çalışmıyor | `Role` proje içidir; node, namespace gibi cluster kapsamlı kaynaklar `ClusterRole` + `ClusterRoleBinding` ister | `ClusterRole` kullanın |
| `can` kotayı değiştiremiyor | Beklenen: `admin` kotayı değiştiremez | Kota cluster yöneticisinindir (LAB-10-05) |
| `oc diff` çıkış kodu 1 ama "fark" yalnızca `creationTimestamp` | Sürüm farkı veya alan sırası | Yalnızca `labels` dışındaki gerçek farklara bakın |
| `who-can` çok uzun, aranan ad görünmüyor | 40'tan fazla platform ServiceAccount'ı; liste alfabetik, kişi adları sona düşer | `grep -v 'system:serviceaccount:'` veya `sed -n '/Users:/,/Groups:/p'`; çıktıyı `head`/`sed -n '1,25p'` ile kesmeyin |
| `who-can` sonunda `Error during evaluation, results may not be complete` | Var olmayan bir `ClusterRole`'e işaret eden bir bağ var (OpenShift Local'da `crc-hostpath-external-health-monitor-controller-runner`) | Bu labda zararsız; gerçek denetimde bağı bulup düzeltin |
| `oc apply` her bağ için `missing the kubectl.kubernetes.io/last-applied-configuration annotation` uyarısı | Bağlar `oc adm policy` ile oluşturuldu | Beklenen; `oc apply` kaydı ekler, ikinci `oc apply`'da uyarı çıkmaz |
| `Warning: User 'zeynep' not found` | Kullanıcı hiç giriş yapmadı (`User` nesnesi yok) | Bağ yine kurulur; adı doğru yazdığınızdan emin olun |

## Temizlik

```bash
oc delete project m10-a-dev m10-a-prod
oc delete clusterrolebinding -l course=m10
oc delete clusterrole -l course=m10
oc get clusterrolebinding,clusterrole -l course=m10
oc get project m10-a-dev m10-a-prod 2>&1 | grep -cE 'NotFound|Terminating'
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
project.project.openshift.io "m10-a-dev" deleted
project.project.openshift.io "m10-a-prod" deleted
clusterrolebinding.rbac.authorization.k8s.io "m10-auditors-quota-viewer" deleted
clusterrole.rbac.authorization.k8s.io "m10-quota-viewer" deleted
No resources found
2
```

![LAB-10-03 Temizlik: projeler ve cluster kapsamlı nesneler silindi](images/LAB-10-03-temizlik.png)

**Görüntüde neye bakmalısınız?**

1. **1 ve 2 numaralı çerçeveler** — `m10-auditors-quota-viewer` ve `m10-quota-viewer` silindi: Projeyle birlikte gitmeyen cluster kapsamlı iki nesne etiketle bulundu.
2. **3 numaralı çerçeve** — `No resources found`: `course=m10` etiketli cluster nesnesi kalmadı.
3. **4 numaralı çerçeve** — `2`: İki proje de `NotFound` veya `Terminating`.

**Açıklama:**

- Projeler silinince içlerindeki `Role`, `RoleBinding` ve `hello` Deployment'ı da silinir.
- Cluster kapsamlı nesneler projeyle **silinmez**: `m10-quota-viewer` ve `m10-auditors-quota-viewer` etiketle silinir. Temizlikte en sık unutulan budur.
- `oc get … -l course=m10` → `No resources found` beklenir.
- Kullanıcılar ve gruplar LAB-10-08'e kadar kalır (LAB-10-02 Temizlik).

## Challenge

1. **Salt okunur "nöbetçi" rolü:** Gece nöbetçisi her projedeki Pod'ları, event'leri ve logları okuyabilmeli, `oc rsh`/`oc exec` **yapamamalı**, Secret görememeli. Bir `ClusterRole` yazın, `nobetci` adlı yeni bir grupla iki projeye bağlayın ve beş hücreyle kanıtlayın. İpucu: belgedeki "`get pods/exec` … grant execution privileges" uyarısı.
2. **Bütün öznelerde kişi avı:** Adım 8'deki süzgeç yalnızca ilk özneye bakıyor. Öznelerinden **herhangi biri** `User` olan bütün `ClusterRoleBinding`'leri ve `RoleBinding`'leri (bütün projelerde) bulan bir komut yazın.
3. **`admin` kendine ne verebilir?** `can`, `m10-a-dev`'de kendine `cluster-admin`'i bir `RoleBinding` ile verebilir mi? Deneyin (`--as=can --as-group=team-a-leads`) ve sonucu `escalate`/`bind` kuralıyla açıklayın.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Kâğıt matris ~8 dk (atlanmaz; "kanıtlanmamış yetki modeli model değildir"), kurulum ~20 dk, `oc diff` ~7 dk, kanıt + av ~16 dk, gerçek giriş ~4 dk.
- **Demo D2 ile başlayın:** `view`'i önce `RoleBinding`, sonra `ClusterRoleBinding` ile bağlayıp `can-i list secrets -A` farkı (demo-script D2).
- **En değerli lab:** Plan bu labı (ve LAB-10-06'yı) kısaltılamaz olarak işaretler.
- **Vurgulanacak noktalar:** (1) Kişiye değil gruba, cluster'a değil projeye bağlayın. (2) `edit` Secret okur. (3) `admin` kota değiştiremez ama rol dağıtabilir. (4) `who-can` listesinde kişi adı = soru işareti. (5) Önce elle, sonra YAML.
- **Takılma noktaları:** `--as-group` unutmak; `--role-namespace`; `add-cluster-role-to-*` ile `add-role-to-*`; cluster nesnelerini temizlikte unutmak.
- **Sınıfa soru:** "`edit` rolü Secret okuyabilir mi? Bu neden önemli?" — "Bir geliştirici kendi projesinde kendine `admin` verebilir mi?"
- **Sınıf ortamı:** Paylaşımlı cluster'da eğitmen her öğrenciye `m10-a-dev-<no>` / `m10-a-prod-<no>` projelerini ve grupları önceden kurar; öğrenci bağları kendi projelerinde `admin` olarak kurabilir (özel `ClusterRole` ve `ClusterRoleBinding` adımlarını eğitmen gösterir), kanıtı kendi gerçek girişiyle yapar (`--as` cluster-admin ister).
- **Provadan:** 16 hücrenin hepsi tasarımla aynı çıktı. Öğrencilerin takılacağı yerler: `who-can` listesinin uzunluğu (`zeynep` en sonda; `grep -v 'system:serviceaccount:'`), ilk `oc apply`'ın sekiz `last-applied` uyarısı ve projede kendiliğinden oluşan üç `system:` bağı. Challenge 3'ün ret iletisi: `user "can" (groups=["team-a-leads" "system:authenticated"]) is attempting to grant RBAC permissions not currently held` (`instructor/images/LAB-10-03-challenge-3.png`).
- Model yanıtlar ve doldurulmuş matris: `instructor/challenge-solutions.md` bölüm 3.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): geçti (ENV-01; ön kontrol, Adım 1 ve 3–9, Sonuç Doğrulaması, Temizlik; Challenge 2 ve 3 de çalıştırıldı). Adım 8'in `who-can` komutu provada değiştirildi (`sed -n '1,25p'` → `grep -v 'system:serviceaccount:'`) ve yeniden çalıştırıldı. ENV-00 ve Challenge 1 prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `oc` 5.0.0; yönetici adımları `crc-admin` context'inin ayrı kubeconfig kopyasıyla, Adım 9 `ayse`'nin gerçek girişiyle. 4.22.14 prova edilmedi |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-10-03-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | YAML'lar `rbac.authorization.k8s.io/v1` şemasına göre yazıldı; `check-matrix.sh` `bash -n` ile denetlendi (`STATICALLY_VALIDATED`); cluster'a uygulanmadı |
| Provada kapanan maddeler | Matrisin 16 hücresi (15 PASS + 1 kasıtlı FAIL, düzeltince 16 PASS); `oc adm policy` ileti biçimi (`clusterrole…/edit added: "team-a-dev"`, `role…/deployer added`); `who-can` biçimi; `remove-cluster-role-from-user`'ın boş bağı silmesi (`NotFound`); `system:unauthenticated` için varsayılan cluster bağı yok (boş çıktı); Challenge 3 ret iletisi |
| Provada farklı çıkan | `who-can` listesi ilk 25 satırda `zeynep`'i göstermedi → komut değiştirildi; listede `Error during evaluation … crc-hostpath-external-health-monitor-controller-runner not found` satırı (OpenShift Local'a özgü); `oc apply` sekiz `last-applied` uyarısı; `add-cluster-role-to-user` `Warning: User 'zeynep' not found`; projelerde `system:deployers`, `system:image-builders`, `system:image-pullers` bağları; ilk öznesi kullanıcı olan 12 `ClusterRoleBinding` (çoğu `system:` platform kullanıcısı) |
| Gözlenmeli | Sandbox'taki rol; 4.22.14. Kaynaktan kapatıldı (2026-12-10): `remove-cluster-role-from-user`'ın boş bağı silmesi (`oc` `modify_roles.go`); `custom-columns` her sütunda tek JSON yolu |

## Kaynaklar

- RBAC genel bakış ve varsayılan roller: `openshift-docs` `enterprise-4.22` → `modules/rbac-overview.adoc` (5.0 aynı) — 2026-12-10
- Yerel ve cluster bağ komutları: `modules/rbac-local-role-binding-commands.adoc`, `modules/rbac-cluster-role-binding-commands.adoc` — 2026-12-10
- Rol oluşturma: `modules/rbac-creating-local-role.adoc`, `modules/rbac-creating-cluster-role.adoc` — 2026-12-10
- `--rolebinding-name`, `--role-namespace` davranışı: `openshift/oc` `release-4.22` → `pkg/cli/admin/policy/modify_roles.go` — 2026-12-10
- Kubernetes kullanıcıya dönük roller (`edit` ve Secret): <https://kubernetes.io/docs/reference/access-authn-authz/rbac/#user-facing-roles> — 2026-12-10
- Yetki yükseltme engeli (`escalate`, `bind`): <https://kubernetes.io/docs/reference/access-authn-authz/rbac/#privilege-escalation-prevention-and-bootstrapping> — 2026-12-10
