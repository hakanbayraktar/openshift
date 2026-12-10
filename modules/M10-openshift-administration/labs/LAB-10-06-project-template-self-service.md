# LAB-10-06 — Project Template ile Self-Servis ve Varsayılan NetworkPolicy

Bu labda yeni açılan her projenin kota, `LimitRange`, denetçi rol bağlaması ve varsayılan NetworkPolicy setiyle "hazır doğmasını" sağlayan bir proje şablonu (project request template) kurarsınız, şablonun yalnızca **yeni** projeleri etkilediğini ve `oc create namespace`'in onu atladığını görürsünüz, NetworkPolicy etkisini `curl` ile sınarsınız ve proje açma yetkisini (`self-provisioner`) yalnızca bir gruba sınırlarsınız. Lab, cluster genelindeki üç ayarı değiştirdiği için **geri alma adımı atlanamaz**.

| | |
|---|---|
| **Modül** | M10 — OpenShift Yönetimi (Blok A) |
| **Seviye** | Seviye 2 |
| **Süre** | ~40 dk + üç `openshift-apiserver` yayılımı (provada her biri 2–3 dk; toplam ~8 dk bekleme) |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` |
| **Gerekli yetki** | **cluster-admin** (`kubeadmin`): `openshift-config`'te şablon, `project.config.openshift.io/cluster`, `self-provisioners` `ClusterRoleBinding`'i. Doğrulamalar lab kullanıcılarının gerçek girişiyle |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı. Cluster genelini değiştirir; paylaşımlı cluster'da eğitmen demosudur (aşağıdaki "Paylaşımlı sınıf varyantı") |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu lab kursun GCP VM'inde (OpenShift Local 5.0.0, `crc-host`, 2026-12-10) prova edildi. "Gerçek çıktı" blokları ve terminal görüntüleri bu provadan alındı. Provada yönetici adımları `oc login -u kubeadmin` yerine `crc-admin` context'inin ayrı bir kubeconfig kopyasıyla çalıştırıldı; `oc get pods -n openshift-apiserver -w` izlemesinin yerine eski Pod'un gitmesini ve Operator'ın oturmasını bekleyen bir döngü kullanıldı, ardından aynı `oc get pods` / `oc get co` komutları çalıştırıldı. Görüntülerde `oc new-project`'in "You can add applications…" yardım metni `…` ile kısaltıldı.

> **Uyarı — Yayılım sırasında OpenShift API'leri kısa süre yanıt vermez:** OpenShift Local'da `openshift-apiserver` tek kopyadır ve yeni Pod eskisi kapanana kadar `Pending` bekler. Provada her yayılımda (Adım 4, 7, 9) bir süre `routes`, `projects`, `templates` gibi OpenShift API'leri `Error from server (ServiceUnavailable): the server is currently unable to handle the request` döndürdü. Bu bir arıza değildir; `oc get co openshift-apiserver` `True False False`'a dönünce geçer.

> **Uyarı — Tek bir YAML hatası herkesi etkiler:** Etkin şablondaki hatalı bir nesne bütün `oc new-project` isteklerini bozar. Bu yüzden şablon etkinleştirilmeden önce sınanır (Adım 3), ayarların yedeği alınır (Ön kontrol) ve lab sonunda **mutlaka** geri alınır (Adım 9).

## Amaç

Bu lab sonunda:

- `oc adm create-bootstrap-project-template` çıktısını genişleterek bir proje şablonu **yazabilecek** ve `projectRequestTemplate` ile **etkinleştirebileceksiniz** (H8).
- Şablonun hangi projeleri etkilediğini (yalnızca yeni `ProjectRequest`'ler) **kanıtlayabileceksiniz** (H8).
- Varsayılan NetworkPolicy setinin etkisini aynı proje / başka proje / router üzerinden **sınayabileceksiniz** (H8; ayrıntı M14).
- `self-provisioner` yetkisini bir gruba **sınırlayabilecek**, özel istek iletisini **ayarlayabilecek** ve her şeyi yedekten **geri alabileceksiniz** (H8).

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Yedek + okuma ~6 dk · Şablonu sınama ~5 dk · Etkinleştirme ~4 dk (+ bekleme) · Doğan proje ~6 dk · NetworkPolicy ~7 dk · `self-provisioner` ~7 dk · Geri alma ~5 dk (+ bekleme)

## Ön Koşullar

- [ ] Ders notunun 5.13 (self-servis: project template) bölümü okundu; 5.11 kota/LimitRange.
- [ ] LAB-10-02 (kullanıcılar ve gruplar) ve LAB-10-05 tamamlandı.
- [ ] `ca.crt` dosyası LAB-10-02 Adım 6'dan var (`~/m10/kc/ca.crt`).

**Ön kontrol ve yedek:**

```bash
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
FILES=~/openshift/modules/M10-openshift-administration/labs/files/lab-10-06
mkdir -p ~/m10/lab-10-06 ~/m10/backup
oc get co openshift-apiserver
oc get project.config.openshift.io cluster -o yaml > ~/m10/backup/project-config.yaml
oc get clusterrolebinding.rbac self-provisioners -o yaml > ~/m10/backup/self-provisioners.yaml
oc get project.config.openshift.io cluster -o jsonpath='{.spec}{"\n"}'
oc describe clusterrolebinding.rbac self-provisioners
oc get templates -n openshift-config
```

**Açıklama:**

- `oc get co openshift-apiserver`: Başlamadan önce `True False False` olmalı.
- İki yedek dosyası: proje yapılandırması (`config.openshift.io/v1` `Project`, adı `cluster`) ve `self-provisioners` `ClusterRoleBinding`'i. Geri almada bu dosyalarla karşılaştırırsınız. Sır içermezler.
- `.spec`: Varsayılan cluster'da boş (`{}`) veya yalnızca birkaç alan beklenir; `projectRequestTemplate` olmamalı.
- `self-provisioners`: Belgedeki varsayılan: `ClusterRole self-provisioner` → `Group system:authenticated:oauth`, annotation `rbac.authorization.kubernetes.io/autoupdate=true`. OAuth ile giriş yapan herkes proje açabilir.
- `oc get templates -n openshift-config`: Önceden kalmış bir `project-request` şablonu olmamalı.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME                  VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
openshift-apiserver   5.0.0     True        False         False      4h58m
{}
Name:         self-provisioners
Labels:       <none>
Annotations:  rbac.authorization.kubernetes.io/autoupdate: true
Role:
  Kind:  ClusterRole
  Name:  self-provisioner
Subjects:
  Kind   Name                        Namespace
  ----   ----                        ---------
  Group  system:authenticated:oauth
No resources found in openshift-config namespace.
```

![LAB-10-06 Ön kontrol: boş proje yapılandırması ve varsayılan self-provisioners](images/LAB-10-06-adim-0.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `{}`: Proje yapılandırmasında hiçbir alan yok; özel şablon ve ileti tanımlı değil.
2. **2 numaralı çerçeve** — `autoupdate: true`: API sunucusu bu bağı varsayılan haline "uzlaştırır".
3. **3 numaralı çerçeve** — `Group  system:authenticated:oauth`: OAuth ile giriş yapan herkes proje açabilir.
4. **4 numaralı çerçeve** — `No resources found`: `openshift-config`'te önceden kalmış şablon yok.

Provada `spec` boştu (`{}`) ve `self-provisioners` belgedeki varsayılanla aynıydı.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 veya 4.22.14 | DOCUMENTED | Deneysel — desteklenmiyor |
| `ENV-01 (yerel)` | DOCUMENTED | Aynı |
| `ENV-00` Developer Sandbox | NOT_APPLICABLE | Cluster yapılandırması; Sandbox'ta proje bile açılamaz |

## Senaryo

Platform ekibi her hafta "yeni proje açtım, kota yok, ağ açık, denetçi göremiyor" şikâyetleriyle uğraşıyor. Hedef **Namespace-as-a-Service v1**: bir ekip lideri `oc new-project` dediğinde proje güvenli varsayılanlarla doğmalı. Ayrıca artık herkes proje açamamalı; yalnızca ekip liderleri (`team-a-leads`). Yetkisi olmayan biri denediğinde ne yapacağını söyleyen bir ileti görmeli.

```mermaid
flowchart LR
    R["oc new-project<br/>(ProjectRequest)"] --> C{"self-provisioner<br/>yetkisi var mı?"}
    C -- hayır --> M["Forbidden +<br/>projectRequestMessage"]
    C -- evet --> T["openshift-config/<br/>project-request şablonu"]
    T --> P["Project + admin RB"]
    T --> Q["ResourceQuota + LimitRange"]
    T --> A["auditors view RB"]
    T --> N["NetworkPolicy seti"]
    X["oc create namespace"] -.->|"şablon UYGULANMAZ"| E["boş namespace"]
```

## Adımlar

#### Adım 1 — Varsayılan şablon neye benziyor?

```bash
oc adm create-bootstrap-project-template -o yaml > ~/m10/lab-10-06/bootstrap.yaml
grep -E '^\s+kind:|^- name:|^\s+- name: PROJECT' ~/m10/lab-10-06/bootstrap.yaml
diff <(grep -E '^- name:' ~/m10/lab-10-06/bootstrap.yaml) <(grep -E '^- name:' "$FILES/project-template.yaml") && echo "same parameters"
grep -E '^\s+kind:' "$FILES/project-template.yaml"
```

**Açıklama:**

- `oc adm create-bootstrap-project-template -o yaml`: OpenShift'in yerleşik proje şablonunu dosyaya yazar (belge: `modifying-template-for-new-projects.adoc`). İçinde iki nesne vardır: `Project` ve isteyen kullanıcıya `admin` veren `RoleBinding`. Beş parametre: `PROJECT_NAME`, `PROJECT_DISPLAYNAME`, `PROJECT_DESCRIPTION`, `PROJECT_ADMIN_USER`, `PROJECT_REQUESTING_USER` (`openshift-apiserver` kaynak kodu, `sample_template.go`).
- `diff <(…) <(…)`: İki dosyanın parametre listelerini karşılaştırır; kurs şablonu aynı beş parametreyi kullanır.
- Kurs şablonunun nesne türleri: `Project`, iki `RoleBinding` (`admin`, `auditors-view`), `ResourceQuota`, `LimitRange`, dört `NetworkPolicy`. Dosyayı açıp okuyun; NetworkPolicy'ler belgedeki çoklu kiracı (multitenant) örneğinden alındı: aynı namespace, Ingress router'ı (`policy-group.network.openshift.io/ingress: ""`), izleme (`network.openshift.io/policy-group: monitoring`) ve `kube-apiserver-operator`.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
  kind: Project
  kind: RoleBinding
    kind: ClusterRole
    kind: User
- name: PROJECT_NAME
- name: PROJECT_DISPLAYNAME
- name: PROJECT_DESCRIPTION
- name: PROJECT_ADMIN_USER
- name: PROJECT_REQUESTING_USER
same parameters
  kind: Project
  kind: RoleBinding
    kind: ClusterRole
    kind: User
  kind: RoleBinding
    kind: ClusterRole
    kind: Group
  kind: ResourceQuota
  kind: LimitRange
  kind: NetworkPolicy
  kind: NetworkPolicy
  kind: NetworkPolicy
  kind: NetworkPolicy
```

`^\s+kind:` deseni iç içe `roleRef.kind` ve `subjects[].kind` satırlarını da yakalar; daha derin girintili `kind: ClusterRole`, `kind: User`, `kind: Group` satırları nesne değil, rol bağlamalarının içindeki alanlardır. Nesneler iki boşluk girintili olanlardır.

![LAB-10-06 Adım 1: yerleşik şablon ve kurs şablonunun nesneleri](images/LAB-10-06-adim-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `same parameters`: Kurs şablonu yerleşik şablonla aynı beş parametreyi kullanıyor.
2. **2 numaralı çerçeve** — `ResourceQuota`, `LimitRange` ve dört `NetworkPolicy`: Yerleşik şablona eklenen "güvenli varsayılanlar".

#### Adım 2 — "Önce" durumu: şablondan önce açılan iki ad alanı

```bash
oc new-project m10-before
oc create namespace m10-plain
oc label namespace m10-before m10-plain course=m10
for ns in m10-before m10-plain; do echo "== $ns"; oc get quota,limitrange,networkpolicy -n "$ns" 2>&1 | head -3; oc get rolebindings -n "$ns" -o name | grep -vE 'system:'; done
oc get namespace m10-plain -o jsonpath='{.metadata.annotations.openshift\.io/requester}{"|"}{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
```

**Açıklama:**

- `oc new-project m10-before`: Varsayılan şablonla açılır: yalnızca `admin` rol bağlaması gelir.
- `oc create namespace m10-plain`: Kubernetes yolu; `ProjectRequest`'ten geçmez, **hiçbir şablon uygulanmaz**, `openshift.io/requester` annotation'ı da yazılmaz. UID aralığı annotation'ı ise bir denetleyici tarafından yine eklenir.
- `grep -vE 'system:'`: OpenShift'in her projeye koyduğu `system:image-pullers` gibi rol bağlamalarını gizler.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Now using project "m10-before" on server "https://api.crc.testing:6443".
…
namespace/m10-plain created
namespace/m10-before labeled
namespace/m10-plain labeled
== m10-before
No resources found in m10-before namespace.
rolebinding.rbac.authorization.k8s.io/admin
== m10-plain
No resources found in m10-plain namespace.
|1001450000/10000
```

![LAB-10-06 Adım 2: şablondan önce açılan iki ad alanı](images/LAB-10-06-adim-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `rolebinding…/admin`: `oc new-project` yerleşik şablondan yalnızca isteyene `admin` bağını getirdi; `m10-plain`'de bu bağ bile yok.
2. **2 numaralı çerçeve** — `|1001450000/10000`: `|` işaretinin solu boş: `oc create namespace` `openshift.io/requester` yazmaz; sağdaki UID aralığını ise bir denetleyici yine ekledi.

#### Adım 3 — Şablonu etkinleştirmeden sınayın

```bash
oc process --local -f "$FILES/project-template.yaml" -p PROJECT_NAME=m10-render-check -p PROJECT_ADMIN_USER=can -p PROJECT_REQUESTING_USER=can -o yaml > ~/m10/lab-10-06/rendered.yaml
grep -E '^\s+(kind|name|namespace):' ~/m10/lab-10-06/rendered.yaml | head -12
oc apply --dry-run=client -f ~/m10/lab-10-06/rendered.yaml
oc create -f "$FILES/project-template.yaml" --dry-run=server
```

**Açıklama:**

- `oc process --local -f ŞABLON -p AD=DEĞER`: Şablonu sunucuya göndermeden, parametreleri yerine koyarak nesne listesine çevirir. `${PROJECT_NAME}` gibi yer tutucuların doğru yerleştiğini görürsünüz.
- `oc apply --dry-run=client`: Üretilen nesnelerin istemci tarafında ayrıştırılabildiğini denetler (sözdizimi, tür adı). Namespace'li nesneler henüz var olmayan bir projeye ait olduğu için sunucu tarafı (`--dry-run=server`) sınaması bu dosyada anlamlı değildir.
- `oc create -f project-template.yaml --dry-run=server`: `Template` nesnesinin kendisini sunucuya **kaydetmeden** doğrulatır (şema, admission).
- Bu sınamalar bir NetworkPolicy'nin **anlamca** doğru olduğunu kanıtlamaz; onu Adım 6'da trafikle sınarsınız. Provada `oc process --local` ve istemci sınaması dokuz nesnenin hepsini hatasız üretti; şablonun kendisi de sunucu sınamasından geçti. Yanlış bir namespace seçici etiketi gibi anlam hataları bu sınamalarda **görünmez**.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
  kind: Project
    name: m10-render-check
  kind: RoleBinding
    name: admin
    namespace: m10-render-check
    kind: ClusterRole
    name: admin
    kind: User
    name: can
  kind: RoleBinding
    name: auditors-view
    namespace: m10-render-check
project.project.openshift.io/m10-render-check created (dry run)
rolebinding.rbac.authorization.k8s.io/admin created (dry run)
rolebinding.rbac.authorization.k8s.io/auditors-view created (dry run)
resourcequota/naas-compute created (dry run)
limitrange/naas-limits created (dry run)
networkpolicy.networking.k8s.io/allow-from-same-namespace created (dry run)
networkpolicy.networking.k8s.io/allow-from-openshift-ingress created (dry run)
networkpolicy.networking.k8s.io/allow-from-openshift-monitoring created (dry run)
networkpolicy.networking.k8s.io/allow-from-kube-apiserver-operator created (dry run)
template.template.openshift.io/project-request created (server dry run)
```

![LAB-10-06 Adım 3: şablonu etkinleştirmeden sınama](images/LAB-10-06-adim-3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `name: m10-render-check`: `${PROJECT_NAME}` yerine verdiğiniz değer yazıldı.
2. **2 numaralı çerçeve** — `name: can`: `PROJECT_ADMIN_USER` `admin` bağının öznesine yerleşti.
3. **3 numaralı çerçeve** — `(server dry run)`: `Template` nesnesi sunucuda doğrulandı ama kaydedilmedi.

#### Adım 4 — Şablonu yükleyin ve etkinleştirin

```bash
oc create -f "$FILES/project-template.yaml"
oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":{"name":"project-request"}}}'
oc get project.config.openshift.io cluster -o jsonpath='{.spec}{"\n"}'
oc get pods -n openshift-apiserver -w
```

İzlemede yeni `apiserver-…` Pod'ları `Running` olup eskileri gidince `Ctrl+C`. Ardından:

```bash
oc get co openshift-apiserver
```

**Açıklama:**

- `oc create -f …`: Şablonu `openshift-config` namespace'ine yükler (dosyada `namespace: openshift-config` yazılı). Belge: şablon **mutlaka** bu namespace'te olmalıdır.
- `oc patch project.config.openshift.io cluster --type=merge …`: Belgedeki `oc edit` adımının tek satırlık hali; `spec.projectRequestTemplate.name` alanına şablonun adını yazar.
- `oc get pods -n openshift-apiserver -w`: Proje istekleri openshift-apiserver'da işlenir; `projectRequestTemplate` değişince openshift-apiserver Operator'ı bu Pod'ları yeniden yayar. Yayılım birkaç saniye sonra başlar: komutu hemen çalıştırırsanız önce yalnızca eski Pod'u görürsünüz. Sonra yeni Pod `Pending` olur (tek node'da eski Pod ile aynı yere konamaz), eski Pod `Terminating`'e geçer ve kapanınca yeni Pod başlar. Provada eski Pod 121 saniyede gitti, Operator 132. saniyede oturdu. Bu arada OpenShift API'leri `ServiceUnavailable` dönebilir (yukarıdaki uyarı).
- `oc get co openshift-apiserver`: `True False False`'a dönmeden test etmeyin.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
template.template.openshift.io/project-request created
project.config.openshift.io/cluster patched
{"projectRequestTemplate":{"name":"project-request"}}
NAME                         READY   STATUS    RESTARTS   AGE
apiserver-66475fbbcc-9b6s6   2/2     Running   0          4h59m
```

İlk `oc get pods` yayılım başlamadan çalıştı ve yalnızca eski Pod'u gösterdi. Yayılım bitince (bekleme döngüsünden sonra):

```text
NAME                         READY   STATUS    RESTARTS   AGE
apiserver-76f7f664c9-mf9tg   2/2     Running   0          2m6s
NAME                  VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
openshift-apiserver   5.0.0     True        False         False      5s
```

![LAB-10-06 Adım 4: şablon etkin, openshift-apiserver yeniden yayıldı](images/LAB-10-06-adim-4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `{"projectRequestTemplate":{"name":"project-request"}}`: Proje yapılandırması artık şablonu gösteriyor.
2. **2 numaralı çerçeve** — `apiserver-76f7f664c9-…`: Pod adının ortası (ReplicaSet karması) değişti; yeni Pod yeni yapılandırmayla başladı.
3. **3 numaralı çerçeve** — `True False False`, `SINCE 5s`: Operator yeni oturdu; testlere şimdi geçin.

#### Adım 5 — "Proje hazır doğdu"

Ekip lideri `can` olarak gerçek girişle bir proje açın:

```bash
oc login -u can --server=https://api.crc.testing:6443 --certificate-authority="$HOME/m10/kc/ca.crt" --kubeconfig="$HOME/m10/kc/can"
oc --kubeconfig="$HOME/m10/kc/can" new-project m10-tpl-a
oc --kubeconfig="$HOME/m10/kc/can" get quota,limitrange,networkpolicy -n m10-tpl-a
oc get rolebindings -n m10-tpl-a -o custom-columns='NAME:.metadata.name,ROLE:.roleRef.name,SUBJECTS:.subjects[*].name' | grep -v 'system:'
oc get namespace m10-tpl-a -o jsonpath='{.metadata.annotations.openshift\.io/requester}{"  "}{.metadata.labels.m10\.course/template}{"\n"}'
for ns in m10-before m10-plain; do echo "== $ns: $(oc get quota,networkpolicy -n "$ns" -o name | wc -l) objects"; done
```

**Açıklama:**

- `oc login -u can …`: LAB-10-02'deki parola. `can` şu an `system:authenticated:oauth` üyesi olarak proje açabilir (varsayılan `self-provisioners`). Kubeconfig dosyasında geçerli bir token varsa `oc login` parola sormaz ve `Logged into … using existing credentials` yazar (provada böyle oldu).
- `new-project m10-tpl-a`: İstek şablondan geçer; dört nesne türü (kota, LimitRange, iki rol bağlaması, dört NetworkPolicy) hazır gelir. `admin` rol bağlaması `can`'e (`PROJECT_ADMIN_USER`), `auditors-view` gruba.
- Namespace üzerindeki `openshift.io/requester` `can`; şablondaki `Project` etiketi (`m10.course/template: naas-v1`) namespace'e geçti (provada gözlendi). Bu etiket ileride ekip kotası seçicisi olarak kullanılabilir.
- Son satır: Şablondan **önce** açılan `m10-before` ve `oc create namespace` ile açılan `m10-plain` değişmedi (`0 objects`). Şablon geçmişe uygulanmaz.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Logged into "https://api.crc.testing:6443" as "can" using existing credentials.
…
Now using project "m10-tpl-a" on server "https://api.crc.testing:6443".
…
NAME                         REQUEST                                                                                                       LIMIT                                   AGE
resourcequota/naas-compute   persistentvolumeclaims: 0/2, pods: 0/10, requests.cpu: 0/1, requests.memory: 0/1Gi, requests.storage: 0/5Gi   limits.cpu: 0/2, limits.memory: 0/2Gi   0s

NAME                     CREATED AT
limitrange/naas-limits   2026-12-10T17:08:17Z

NAME                                                                 POD-SELECTOR   AGE
networkpolicy.networking.k8s.io/allow-from-kube-apiserver-operator   <none>         0s
networkpolicy.networking.k8s.io/allow-from-openshift-ingress         <none>         0s
networkpolicy.networking.k8s.io/allow-from-openshift-monitoring      <none>         0s
networkpolicy.networking.k8s.io/allow-from-same-namespace            <none>         0s
NAME                    ROLE                   SUBJECTS
admin                   admin                  can
auditors-view           view                   auditors
can  naas-v1
== m10-before: 0 objects
== m10-plain: 0 objects
```

![LAB-10-06 Adım 5: proje hazır doğdu](images/LAB-10-06-adim-5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `resourcequota/naas-compute`: Şablondaki kota, proje açılır açılmaz (`0s`) var.
2. **2 numaralı çerçeve** — `limitrange/naas-limits`: Container varsayılanları hazır.
3. **3 numaralı çerçeve** — Dört `NetworkPolicy`.
4. **4 numaralı çerçeve** — `admin → can`, `auditors-view → auditors`: İki rol bağlaması.
5. **5 numaralı çerçeve** — `can  naas-v1`: İsteyen kullanıcı ve şablondan gelen etiket namespace'e yazıldı.
6. **6 numaralı çerçeve** — `0 objects`: Şablon önceki iki ad alanına uygulanmadı.

#### Adım 6 — Varsayılan NetworkPolicy'yi trafikle sınayın

```bash
oc --kubeconfig="$HOME/m10/kc/can" apply -n m10-tpl-a -f "$FILES/netpol-test.yaml"
oc --kubeconfig="$HOME/m10/kc/can" rollout status deployment/echo -n m10-tpl-a --timeout=180s
oc --kubeconfig="$HOME/m10/kc/can" wait --for=condition=Ready pod/client -n m10-tpl-a --timeout=120s
oc run client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 -n m10-before
oc wait --for=condition=Ready pod/client -n m10-before --timeout=120s
echo "same namespace:";  oc exec -n m10-tpl-a client -- curl -s -m 3 http://echo.m10-tpl-a.svc:8080/hostname; echo
echo "other namespace:"; oc exec -n m10-before client -- curl -s -m 3 -o /dev/null -w '%{http_code}\n' http://echo.m10-tpl-a.svc:8080/hostname || echo "blocked (curl exit $?)"
HOST=$(oc get route echo -n m10-tpl-a -o jsonpath='{.spec.host}')
getent hosts "$HOST"
echo "via router:";      curl -s -m 5 "http://$HOST/hostname"; echo
```

**Açıklama:**

- `netpol-test.yaml`: `agnhost netexec` sunucusu (`echo`, port 8080, `/hostname` Pod adını döndürür), Service, Route ve bir `client` Pod'u. `can` kendi projesinde `admin` olduğu için uygulayabilir; şablondaki LimitRange kaynak değeri yazmayan container'lara varsayılan ekler, kota da bu sayede onları kabul eder.
- `oc run client … -n m10-before`: Şablonsuz projeye (`kubeadmin` olarak) ikinci bir istemci Pod'u. `agnhost` imajının varsayılan komutu `pause`'dur; Pod ayakta kalır ve içinde `curl` vardır. Pod'u `kubeadmin` doğrudan oluşturduğu için `anyuid` SCC'siyle kabul edilir (README 5.9 notu); bu sınamada önemli değildir, çünkü yalnızca ağ trafiğine bakarsınız. SCC davranışını gözlemek isteseydiniz `--as` ile bir proje kullanıcısı adına oluştururdunuz (LAB-10-04).
- Üç sınama:
  - **Aynı proje:** `allow-from-same-namespace` izin verir → Pod adı döner.
  - **Başka proje:** `m10-tpl-a`'daki politikalar yalnızca aynı namespace'e, router'a, izlemeye ve `kube-apiserver-operator`'a izin verir; `m10-before`'dan gelen trafik **düşer**. `curl -m 3` 3 saniyede vazgeçer (çıkış kodu 28).
  - **Router:** `allow-from-openshift-ingress` izin verir → `crc-host`'tan Route adresi çalışır. `getent hosts "$HOST"` Route adının `crc-host`'ta çözülüp çözülmediğini gösterir: kursun VM'inde Route adları `/etc/hosts`'a eklenen `127.0.0.1` satırlarıyla çözülür. Satır yoksa veya `HOST` boşsa `curl` hiçbir şey yazmaz.
- NetworkPolicy'nin ayrıntısı (podSelector, egress, OVN-Kubernetes uygulaması) M14'tedir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (ilk deneme, `getent` satırı henüz yokken):

```text
deployment.apps/echo created
service/echo created
route.route.openshift.io/echo created
pod/client created
Waiting for deployment "echo" rollout to finish: 0 of 1 updated replicas are available...
deployment "echo" successfully rolled out
pod/client condition met
Warning: would violate PodSecurity "restricted:latest": allowPrivilegeEscalation != false (…), unrestricted capabilities (…), runAsNonRoot != true (…), seccompProfile (…)
pod/client created
pod/client condition met
same namespace:
echo-c5c69bbb6-vxcc6
other namespace:
000
command terminated with exit code 28
blocked (curl exit 28)
via router:

```

![LAB-10-06 Adım 6: aynı proje izinli, başka proje engelli, router ilk denemede boş](images/LAB-10-06-adim-6.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `echo-c5c69bbb6-vxcc6`: Aynı projeden istek geçti; sunucu Pod'unun adı döndü.
2. **2 numaralı çerçeve** — `000`: Başka projeden gelen bağlantı hiç kurulamadı (HTTP yanıtı yok).
3. **3 numaralı çerçeve** — `blocked (curl exit 28)`: `curl` 3 saniyede vazgeçti (zaman aşımı); NetworkPolicy trafiği düşürdü.
4. **4 numaralı çerçeve** — `via router:` sonrası boş satır: İlk denemede router sınaması sonuç vermedi.

Router sınaması iki dakika kadar sonra `getent` satırıyla yeniden çalıştırıldı ve geçti:

```text
echo-m10-tpl-a.apps-crc.testing
127.0.0.1       prometheus-k8s-openshift-monitoring.apps-crc.testing prometheus-k8s-federate-openshift-monitoring.apps-crc.testing echo-m10-tpl-a.apps-crc.testing
via router:
echo-c5c69bbb6-vxcc6
```

![LAB-10-06 Adım 6: router sınaması yeniden](images/LAB-10-06-adim-6b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Route'un adı.
2. **2 numaralı çerçeve** — `127.0.0.1 … echo-m10-tpl-a.apps-crc.testing`: Ad `crc-host`'un `/etc/hosts` dosyasındaki bir satırla çözülüyor.
3. **3 numaralı çerçeve** — `echo-c5c69bbb6-vxcc6`: Router üzerinden gelen istek `allow-from-openshift-ingress` sayesinde geçti.

İlk denemenin neden boş döndüğü provada kesinleşmedi. Olası neden: Route'un adı `/etc/hosts`'a Route oluşturulduktan bir süre sonra ekleniyor ve `curl` adı henüz çözemedi (`curl -s` hatayı yazmaz). Aynı durumu görürseniz `getent hosts "$HOST"` satırına bakın; satır yoksa birkaç saniye bekleyip yeniden deneyin. `HOST` boşsa `oc get route` başarısız olmuştur (ör. yayılım sırasındaki `ServiceUnavailable`).

`oc run client … -n m10-before` PSA uyarısı verdi: `kubeadmin` adına oluşturulan Pod `anyuid` ile kabul edilse de namespace'in `warn=restricted` etiketi uyarıyı yine yazar; Pod oluşur.

OpenShift Local'da router host ağında (`HostNetwork`) çalışır; bu durumda trafik `openshift-host-network` namespace'inden geliyormuş gibi değerlendirilir. Cluster Network Operator bu namespace'e de `policy-group.network.openshift.io/ingress: ""` etiketini koyar (eski etiket: `network.openshift.io/policy-group: ingress`), bu yüzden şablondaki seçici olduğu gibi çalışır. Provada `oc get namespace openshift-host-network --show-labels` iki etiketi de gösterdi (`network.openshift.io/policy-group=ingress`, `policy-group.network.openshift.io/ingress=`) ve router Pod'u `hostNetwork: true` idi.

#### Adım 7 — Proje açma yetkisini sınırlayın

```bash
oc patch clusterrolebinding.rbac self-provisioners -p '{"subjects": null}'
oc patch clusterrolebinding.rbac self-provisioners -p '{"metadata":{"annotations":{"rbac.authorization.kubernetes.io/autoupdate":"false"}}}'
oc adm policy add-cluster-role-to-group self-provisioner team-a-leads --rolebinding-name=m10-self-provisioners
oc label clusterrolebinding m10-self-provisioners course=m10
oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestMessage":"Proje acmak icin ekip liderinize basvurun veya platform ekibine talep acin (M10 lab)."}}'
oc auth can-i create projectrequests --as=denetci --as-group=auditors --as-group=system:authenticated:oauth
oc auth can-i create projectrequests --as=can --as-group=team-a-leads --as-group=system:authenticated:oauth
```

**Açıklama:**

- `oc patch … -p '{"subjects": null}'`: Belgedeki yol: bağ yalnızca `system:authenticated:oauth`'ı içeriyorsa öznelerini boşaltın. Bağı **silmeyin**: silinen varsayılan bağ yeniden oluşturulur.
- `autoupdate: "false"`: Bu annotation olmadan API sunucusu varsayılan bağı başlangıçta "uzlaştırır" ve özneleri geri koyar (belge: "Automatic updates reset the cluster roles to the default state").
- `add-cluster-role-to-group self-provisioner team-a-leads`: Proje açma yetkisini yalnızca ekip liderlerine verir (ayrı bir `ClusterRoleBinding`, etiketli).
- `projectRequestMessage`: Yetkisi olmayana gösterilecek ileti (belge: `customizing-project-request-message.adoc`). İletide bilerek Türkçe karakter kullanılmadı; terminal kodlaması farklı olsa da okunur.
- `projectRequestMessage` değişikliği de openshift-apiserver'ın yeniden yayılmasını tetikler (provada eski Pod 159 saniyede gitti, Operator 170. saniyede oturdu); Adım 4'teki gibi `oc get co openshift-apiserver` kararlı olana kadar bekleyin. Bu sırada `oc get route …` gibi komutlar `ServiceUnavailable` döndü.
- İki `can-i`: `denetci` → `no`, `can` → `yes`.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
clusterrolebinding.rbac.authorization.k8s.io/self-provisioners patched
clusterrolebinding.rbac.authorization.k8s.io/self-provisioners patched
clusterrole.rbac.authorization.k8s.io/self-provisioner added: "team-a-leads"
clusterrolebinding.rbac.authorization.k8s.io/m10-self-provisioners labeled
project.config.openshift.io/cluster patched
Warning: resource 'projectrequests' is not namespace scoped in group 'project.openshift.io'

no
Warning: resource 'projectrequests' is not namespace scoped in group 'project.openshift.io'

yes
```

`can-i` cluster kapsamlı bir kaynak için önce bir `Warning` satırı ve boş satır yazar; yanıt son satırdadır (LAB-10-01 ile aynı).

![LAB-10-06 Adım 7: proje açma yetkisi team-a-leads'e sınırlandı](images/LAB-10-06-adim-7.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `self-provisioner added: "team-a-leads"`: Yeni, etiketli bağ.
2. **2 numaralı çerçeve** — `no`: `denetci` artık proje açamaz.
3. **3 numaralı çerçeve** — `yes`: `can` ekip lideri grubunda.

#### Adım 8 — Gerçek girişle sınayın

```bash
oc --kubeconfig="$HOME/m10/kc/denetci" new-project m10-denied
oc --kubeconfig="$HOME/m10/kc/can" new-project m10-tpl-c
oc --kubeconfig="$HOME/m10/kc/can" get networkpolicy -n m10-tpl-c -o name | wc -l
```

**Açıklama:** `denetci` (LAB-10-02'de giriş yaptı) reddedilir ve özel iletiyi görür; `can` yetkili gruptadır ve yeni projesi yine şablondan dört NetworkPolicy ile doğar.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Error from server (Forbidden): Proje acmak icin ekip liderinize basvurun veya platform ekibine talep acin (M10 lab).
Now using project "m10-tpl-c" on server "https://api.crc.testing:6443".
…
4
```

İleti `Error from server (Forbidden):` önekinden sonra **yalnızca** `projectRequestMessage` metni olarak görünür; ek bir açıklama yoktur.

![LAB-10-06 Adım 8: denetci özel iletiyle reddedildi, can proje açtı](images/LAB-10-06-adim-8.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Error from server (Forbidden): Proje acmak icin…`: Yetkisi olmayan kullanıcı sizin iletinizi gördü.
2. **2 numaralı çerçeve** — `4`: `can`'in yeni projesi yine dört NetworkPolicy ile doğdu.

#### Adım 9 — ZORUNLU geri alma

Bu adımı atlamayın; LAB-10-08 şablonu yeniden kurar, Blok B ve sonraki modüller varsayılan davranışı bekler.

```bash
oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":null,"projectRequestMessage":null}}'
oc delete template project-request -n openshift-config
oc delete clusterrolebinding m10-self-provisioners
oc patch clusterrolebinding.rbac self-provisioners --type=merge -p '{"subjects":[{"apiGroup":"rbac.authorization.k8s.io","kind":"Group","name":"system:authenticated:oauth"}]}'
oc patch clusterrolebinding.rbac self-provisioners -p '{"metadata":{"annotations":{"rbac.authorization.kubernetes.io/autoupdate":"true"}}}'
oc get pods -n openshift-apiserver -w
```

Pod'lar yenilenip `Ctrl+C` yaptıktan sonra doğrulayın:

```bash
oc get co openshift-apiserver
oc get project.config.openshift.io cluster -o jsonpath='{.spec}{"\n"}'
grep -A4 '^spec:' ~/m10/backup/project-config.yaml
oc get clusterrolebinding.rbac self-provisioners -o jsonpath='{.subjects[*].name}{"  autoupdate="}{.metadata.annotations.rbac\.authorization\.kubernetes\.io/autoupdate}{"\n"}'
oc auth can-i create projectrequests --as=denetci --as-group=auditors --as-group=system:authenticated:oauth
oc get templates -n openshift-config
```

**Açıklama:**

- Merge patch'te `null` bir alanı **siler**: `projectRequestTemplate` ve `projectRequestMessage` kalkar, yedekteki duruma dönülür.
- Şablon silinir; ek `ClusterRoleBinding` silinir; `self-provisioners` bağının öznesi ve `autoupdate=true` annotation'ı belgedeki varsayılana döner.
- Mevcut `spec` (JSON) ile yedekteki `spec:` bölümünü (YAML) yan yana görürsünüz; içerik aynı olmalı (ön kontrolde `{}` idiyse şimdi de `{}`). Biçimleri farklı olduğu için gözle karşılaştırın.
- Beklenen: `system:authenticated:oauth  autoupdate=true`, `denetci` için `yes`, `openshift-config`'te şablon yok.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
project.config.openshift.io/cluster patched
template.template.openshift.io "project-request" deleted from openshift-config namespace
clusterrolebinding.rbac.authorization.k8s.io "m10-self-provisioners" deleted
clusterrolebinding.rbac.authorization.k8s.io/self-provisioners patched
clusterrolebinding.rbac.authorization.k8s.io/self-provisioners patched
NAME                  VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
openshift-apiserver   5.0.0     True        False         False      5s
{}
spec: {}
system:authenticated:oauth  autoupdate=true
Warning: resource 'projectrequests' is not namespace scoped in group 'project.openshift.io'

yes
No resources found in openshift-config namespace.
```

Provada geri almanın yayılımı 180 saniye sürdü (eski Pod 170. saniyede gitti). Ayrıca `self-provisioners` bağının `roleRef`, `subjects`, etiket ve annotation alanlarının özeti (SHA-256) lab öncesiyle **aynı** çıktı; proje `spec`'i yine `{}`.

![LAB-10-06 Adım 9: proje ayarları ve self-provisioners varsayılana döndü](images/LAB-10-06-adim-9.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `openshift-apiserver … True False False`: Geri almanın yayılımı bitti.
2. **2 numaralı çerçeve** — `{}`: Şu anki `spec` boş.
3. **3 numaralı çerçeve** — `spec: {}`: Yedekteki `spec` de boş; ikisi aynı.
4. **4 numaralı çerçeve** — `system:authenticated:oauth  autoupdate=true`: Varsayılan bağ geri geldi.
5. **5 numaralı çerçeve** — `yes`: `denetci` yine proje açabilir.
6. **6 numaralı çerçeve** — `No resources found`: Şablon silindi.

> **Not — Üretimde bu nasıl olur?** Şablon ve proje yapılandırması Git'te tutulur ve GitOps ile uygulanır (M29); şablon değişikliği önce bir test cluster'ında `oc process` ile sınanır. Birçok kurum self-servisi tamamen kapatıp projeleri bir talep sistemi ya da GitOps deposuna açılan istek (pull request) ile oluşturur; böylece mevcut projelere de aynı varsayılanlar uygulanabilir (şablon bunu yapamaz). Kullanıcı ve gruplar kurumsal kimlik sağlayıcıdan gelir (M31).

## Sonuç Doğrulaması

- [ ] `m10-tpl-a` ve `m10-tpl-c` dört nesne türüyle doğdu; `m10-before` ve `m10-plain` etkilenmedi.
- [ ] NetworkPolicy sınaması: aynı proje izinli, başka proje engelli, router izinli (veya gözlem `field-notes.md`'de).
- [ ] `denetci` özel iletiyle reddedildi; `can` proje açabildi.
- [ ] Adım 9 doğrulaması: proje yapılandırması yedekle aynı, `self-provisioners` varsayılan, şablon yok, `openshift-apiserver` kararlı.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Yeni projede şablon nesneleri yok | `projectRequestTemplate` ayarlanmadı; yayılım bitmedi; proje `oc create namespace` ile açıldı | `oc get project.config.openshift.io cluster -o jsonpath='{.spec}'`; `oc get co openshift-apiserver`; `oc new-project` kullanın |
| `oc new-project` herkes için hata veriyor | Şablonda hatalı nesne (ör. yanlış `apiVersion`) | Hemen geri alın: `oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":null}}'`; şablonu düzeltip Adım 3'ü tekrarlayın |
| Şablonu düzenledim, eski projeler değişmedi | Şablon yalnızca yeni projelere uygulanır | Beklenen davranış; eski projelere nesneleri ayrıca uygulayın (M10-B Kustomize, M29 GitOps) |
| `self-provisioners` özneleri bir süre sonra geri geldi | `autoupdate` annotation'ı `false` yapılmadı | Annotation'ı `false` yapın; bağı silmeyin |
| Proje açma kısıtlandı ama `can` de açamıyor | `--as-group=team-a-leads` olmadan sınandı; `can` gruba eklenmemiş; `m10-self-provisioners` yanlış gruba bağlı | `oc get group team-a-leads`; `oc describe clusterrolebinding m10-self-provisioners`. Grup üyeliği her istekte yeniden çözülür, yeniden giriş gerekmez; kube-apiserver'ın token önbelleği yüzünden kısa bir gecikme olabilir (süre doğrulanmadı) |
| Başka projeden gelen `curl` başarılı | Politika yok (proje şablondan doğmadı) veya istemci aynı projede | `oc get networkpolicy -n m10-tpl-a`; istemcinin namespace'i |
| Route `curl` zaman aşımı | Router host ağında; `openshift-host-network` namespace'inde beklenen etiket yok | `oc get namespace openshift-host-network --show-labels` ile `policy-group.network.openshift.io/ingress` etiketini arayın; gözlemi kaydedin |
| `via router:` sonrası boş satır | Route adı henüz çözülmüyor (`getent hosts "$HOST"` boş) veya `HOST` boş | Birkaç saniye bekleyip yeniden deneyin; `HOST` boşsa `oc get route` hatasını okuyun |
| `Error from server (ServiceUnavailable): the server is currently unable to handle the request` (`routes`, `projects`, `templates`) | `openshift-apiserver` yayılıyor; tek kopya olduğu için yeni Pod eskisi kapanana kadar bekler | `oc get co openshift-apiserver` `True False False` olana kadar bekleyin (provada 2–3 dk) |

## Temizlik

Adım 9 cluster ayarlarını geri aldı. Kalan projeleri silin:

```bash
oc delete project m10-tpl-a m10-tpl-c m10-before m10-plain
oc delete project m10-denied --ignore-not-found
oc get projects -o name | grep -E 'm10-(tpl|before|plain|denied)' || echo "no lab projects left"
rm -f ~/m10/lab-10-06/rendered.yaml
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
project.project.openshift.io "m10-tpl-a" deleted
project.project.openshift.io "m10-tpl-c" deleted
project.project.openshift.io "m10-before" deleted
project.project.openshift.io "m10-plain" deleted
project.project.openshift.io "m10-x" deleted
no lab projects left
```

Son `m10-x` satırı, provada Challenge 3 için açılan proje komuta eklendiği için görünüyor.

![LAB-10-06 Temizlik: lab projeleri silindi](images/LAB-10-06-temizlik.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Projeler silindi (provada `m10-x` dahil).
2. **2 numaralı çerçeve** — `no lab projects left`: `m10-denied` zaten hiç oluşmamıştı.

**Açıklama:** `m10-denied` hiç oluşmamış olmalı; `--ignore-not-found` hata vermesin diye. `~/m10/backup/project-config.yaml` ve `self-provisioners.yaml` LAB-10-08'in geri alması için saklanır (sır içermez). `~/m10/kc/can` kubeconfig'i blok sonuna kadar kalır; token'ını LAB-10-08'deki "Blok A tam sıfırlama" bölümünde `oc logout` ile geçersiz kılarsınız.

## Paylaşımlı sınıf varyantı

Proje şablonu, proje yapılandırması ve `self-provisioners` bağı cluster'da **tektir**; bir öğrencinin değişikliği herkesin `oc new-project`'ini etkiler. Paylaşımlı cluster'da öğrencilere cluster-admin verilmez; bu labın cluster genelini değiştiren adımları eğitmen demosudur.

- **Eğitmen yapar (ekranından, Demo D4):** Ön kontroldeki yedek, Adım 1, 3, 4 (şablonu sınama ve etkinleştirme), 7 (`self-provisioner` sınırlaması) ve 9 (geri alma).
- **Öğrenci yapar (kendi kullanıcısıyla):** Eğitmen şablonu etkinleştirdikten sonra kendi adıyla `oc new-project m10-tpl-<no>` açar (öğrenci grubu `self-provisioner` taşımalıdır) ve Adım 5'teki `oc get quota,limitrange,networkpolicy` ile projesinin hazır doğduğunu görür; Adım 6'yı kendi projesinde yapar (başka proje sınaması için eğitmenin açtığı ortak bir `m10-before` projesindeki istemciyi kullanır).
- **Öğrencinin göremedikleri:** `project.config.openshift.io`, `openshift-config`'teki şablon ve `self-provisioners` bağı; bunları eğitmenin ekranından okur.
- **Sıfırlama:** Eğitmen Adım 9'u sınıf bitmeden uygular ve öğrenci projelerini siler.

## Challenge

1. **Proje başına varsayılan node seçici:** Şablondaki `Project` nesnesine `openshift.io/node-selector` annotation'ı eklenirse yeni projelerin Pod'larına ne olur? (LAB-10-07'den sonra deneyin; geri almayı unutmayın.)
2. **Kota profilleri:** "Küçük" ve "orta" iki kota profili istiyorsunuz ama tek bir şablon var. Hangi yollar mümkün (ikinci şablon? sonradan etiketle `ClusterResourceQuota`? M10-B Kustomize?) — artı ve eksileriyle yazın.
3. **Şablon parametresiyle açıklama:** `oc new-project m10-x --display-name='Ekip X' --description='…'` hangi şablon parametrelerini doldurur? Doğan namespace'te hangi annotation'larda görünür?

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Yedek + okuma ~6 dk, sınama ~5 dk, etkinleştirme + bekleme, doğan proje ~6 dk, NetworkPolicy ~7 dk, `self-provisioner` ~7 dk, geri alma ~5 dk + bekleme. Bekleme sırasında README 5.13'teki montaj hattı diyagramını anlatın (plan bu bölümü "bekleme bölümü" olarak işaretler).
- **En riskli lab; kısaltılmaz.** Geri alma adımını sınıfça birlikte yapın ve her öğrencinin Adım 9 doğrulama çıktısını görün.
- **Demo D4:** "Proje hazır doğdu" ve `oc create namespace` karşı örneği (demo-script D4).
- **Vurgulanacak noktalar:** (1) Self-servis = güvenli varsayılanlarla doğan proje. (2) Şablon yalnızca yeni `ProjectRequest`'lere uygulanır. (3) `oc create namespace` şablonu atlar. (4) `self-provisioners` bağı silinmez, özneleri boşaltılır ve `autoupdate=false` yapılır.
- **Takılma noktaları:** Şablonu yükleyip `projectRequestTemplate`'i ayarlamamak; yayılım bitmeden test etmek; `autoupdate` annotation'ını unutmak; geri almayı atlamak.
- **Sınıf ortamı:** "Paylaşımlı sınıf varyantı" (sahip kararı, K-M10A-5).
- Model yanıtlar: `instructor/challenge-solutions.md` bölüm 6.
- **Provadan:** Bütün adımlar yazıldığı gibi çalıştı. Üç `openshift-apiserver` yayılımı 132, 170 ve 180 saniye sürdü; ders planına yaklaşık 8 dakika bekleme koyun ve bu sürede README 5.13'ü anlatın. Yayılım sırasında OpenShift API'leri (`routes`, `projects`, `templates`) bir süre `ServiceUnavailable` döner; öğrenciye önceden söyleyin. Adım 6'nın router sınaması ilk denemede boş döndü, iki dakika sonra geçti (`getent hosts` satırı bu yüzden eklendi). Forbidden iletisi yalnızca `projectRequestMessage` metnidir. Challenge 3 provada çalıştırıldı (`instructor/images/LAB-10-06-challenge-3.png`).

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): geçti (ENV-01; ön kontrol, Adım 1–9, Temizlik, Challenge 3). Adım 6'nın router sınaması ilk denemede boş döndü, yeniden denemede geçti; komut bloğuna `getent hosts "$HOST"` eklendi. Challenge 1 ve 2 prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `oc` 5.0.0; yönetici adımları `crc-admin` context'inin ayrı kubeconfig kopyasıyla; `can` ve `denetci` gerçek girişle (ayrı kubeconfig). 4.22.14 prova edilmedi |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-10-06-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | Şablon `oc process --local`, `oc apply --dry-run=client` ve `oc create --dry-run=server` sınamalarından hatasız geçti |
| Provada kapanan maddeler | `project.config` varsayılan `spec`'i `{}`; `openshift-apiserver` yayılım süreleri (132 / 170 / 180 sn); `Project` etiketinin namespace'e geçmesi; Forbidden iletisinin biçimi (`Error from server (Forbidden): <ileti>`); `oc process --local` ve `--dry-run` sınamalarının sınırı (anlam hatası görünmez); `openshift-host-network` etiketleri; geri alma sonrası `self-provisioners` özeti lab öncesiyle aynı |
| Provada farklı çıkan | `grep -E '^\s+kind:'` iç içe `kind:` satırlarını da gösteriyor; yayılım sırasında OpenShift API'leri `ServiceUnavailable`; yayılım `oc patch`'ten birkaç saniye sonra başlıyor; router sınaması ilk denemede boş; `oc run` (kubeadmin) PSA uyarısı; `can-i` `Warning` satırları; Template silme iletisi `deleted from openshift-config namespace` |
| Gözlenmeli | 4.22.14. Kaynaktan kapatıldı (2026-12-10): şablon/ileti değişikliğinin `openshift-apiserver` yayılımını tetiklemesi; router `HostNetwork` + `openshift-host-network` etiketi (CNO); şablon parametreleri ve sırası (`sample_template.go`); `projectRequestTemplate`/`projectRequestMessage` alanları; `self-provisioners` varsayılan öznesi ve `autoupdate` adımı; varsayılan NetworkPolicy seçici etiketleri |

## Kaynaklar

- Yeni projeler için şablonu değiştirme: `openshift-docs` `enterprise-4.22` → `modules/modifying-template-for-new-projects.adoc` (5.0 aynı) — 2026-12-10
- Self-provisioning'i kapatma: `modules/disabling-project-self-provisioning.adoc` — 2026-12-10
- Proje isteği iletisi: `modules/customizing-project-request-message.adoc` — 2026-12-10
- Şablona kota ekleme: `modules/quotas-requiring-explicit-quota.adoc` — 2026-12-10
- Şablona NetworkPolicy ekleme ve çoklu kiracı politikaları: `modules/nw-networkpolicy-project-defaults.adoc`, `modules/nw-networkpolicy-multitenant-isolation.adoc` — 2026-12-10
- Şablon parametreleri: `openshift/openshift-apiserver` `release-4.22` → `pkg/project/apiserver/registry/projectrequest/delegated/sample_template.go` — 2026-12-10
