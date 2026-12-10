# LAB-10-07 — Pod Yerleşimi: Seçici, Taint, Affinity, Öncelik ve PDB

Bu labda bir Pod'un **nereye** yerleşeceğini belirleyen araçları tek node'lu OpenShift Local'da güvenle deneyebildiğiniz ölçüde sınarsınız: eşleşmeyen `nodeSelector` yüzünden bilerek `Pending` kalan bir Pod ve `FailedScheduling` olayı, proje düzeyi varsayılan node seçicisi, zorunlu anti-affinity'nin tek node'da ikinci kopyayı durdurması, topology spread'in tek node'da neden "dağıtmadığı", `PriorityClass` ve `PodDisruptionBudget`. Tek node'da güvenle üretilemeyen taint ve preemption adımları **kayıtlı örnek** olarak okunur.

| | |
|---|---|
| **Modül** | M10 — OpenShift Yönetimi (Blok A) |
| **Seviye** | Seviye 2 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` — tek node, kısıtlı · çok node adımları `ENV-07` için örnek çıktı |
| **Gerekli yetki** | **cluster-admin** (`kubeadmin`): node etiketi, `PriorityClass`, `oc adm new-project`. İş yükleri geliştirici kimliğiyle (`--as=ayse --as-group=team-a-dev`) |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı. Node etiketi cluster genelidir ama zararsızdır; taint **uygulanmaz** |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu lab henüz gerçek bir cluster'da çalıştırılmadı. Bütün çıktılar **örnektir**; `FailedScheduling` iletilerinin biçimi Kubernetes sürümüne göre değişebilir ve provada kesinleşecek. Çok node'lu cluster çıktıları (`ENV-07`) da henüz kaydedilmedi; o bölümlerdeki çıktılar beklenen davranışı gösteren örneklerdir.

> **Uyarı — Tek node'da taint ve preemption yok:** OpenShift Local'da tek node hem kontrol düzlemi hem iş node'udur. Bu node'a `NoSchedule` taint'i koymak yeni platform Pod'larının da zamanlanmasını engelleyebilir; `NoExecute` çalışan Pod'ları **tahliye eder** ve instance'ı bozabilir. Preemption ise sizin Pod'unuzdan düşük öncelikli **platform dışı herhangi bir Pod'u** kurban seçebilir. Bu yüzden iki adım da yalnızca okunur (K-M10A-3). Bu adımların komutlarını tek node'lu bir instance'ta çalıştırmayın.

## Amaç

Bu lab sonunda:

- `Pending` kalan bir Pod'un zamanlama nedenini `FailedScheduling` olayından **teşhis edebileceksiniz** (H9).
- `nodeSelector`, proje düzeyi node seçicisi, anti-affinity ve topology spread ile yerleşimi **yönetebilecek**, tek node'daki sınırlarını **açıklayabileceksiniz** (H9).
- `PriorityClass` ve preemption ilişkisini, `PodDisruptionBudget`'ın `ALLOWED DISRUPTIONS` değerini ve drain ile ilişkisini **açıklayabileceksiniz** (H9).

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Ön kontrol ~3 dk · `nodeSelector` ~5 dk · proje seçicisi ~5 dk · taint (okuma) ~3 dk · anti-affinity ~4 dk · topology spread ~4 dk · öncelik ~5 dk · PDB ~4 dk · DaemonSet ~2 dk

## Ön Koşullar

- [ ] Ders notunun 5.14 (Pod yerleşimi) bölümü okundu; M09'daki scheduler özeti hatırlanıyor (filtre → puanlama → bağlama).
- [ ] LAB-10-02 tamamlandı: `ayse` kullanıcısı ve `team-a-dev` grubu var.

**Ön kontrol:**

```bash
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
FILES=~/openshift/modules/M10-openshift-administration/labs/files/lab-10-07
AS="--as=ayse --as-group=team-a-dev"
NODE=$(oc get nodes -o jsonpath='{.items[0].metadata.name}')
echo "node: $NODE"
oc get nodes
oc describe node "$NODE" | grep -A3 '^Taints:'
oc get node "$NODE" --show-labels | tr ',' '\n' | grep -E 'node-role|hostname|zone'
oc get priorityclasses
oc get group team-a-dev
```

**Açıklama:**

- `NODE=$(… '{.items[0].metadata.name}')`: Tek node'un adını değişkene alır (OpenShift Local'da genellikle `crc`).
- `oc describe node … | grep -A3 '^Taints:'`: Node'daki taint'ler. Tek node'lu kurulumda kontrol düzlemi taint'inin olmaması beklenir (`<none>`), yoksa sıradan Pod'lar hiç zamanlanamazdı (**doğrulanmalı**).
- `--show-labels | tr ',' '\n'`: Etiketleri satır satır yazar; `node-role.kubernetes.io/master`, `…/worker` ve `kubernetes.io/hostname` görünür. Bölge (zone) etiketi tek node'da yoktur.
- `oc get priorityclasses`: Hazır öncelik sınıfları; `system-node-critical` ve `system-cluster-critical` Kubernetes'ten, `openshift-user-critical` OpenShift'ten gelir.

**Örnek çıktı:**

```text
node: crc
NAME   STATUS   ROLES                         AGE   VERSION
crc    Ready    control-plane,master,worker   3d    v1.36.2
Taints:             <none>
Unschedulable:      false
Lease:
kubernetes.io/hostname=crc
node-role.kubernetes.io/control-plane=
node-role.kubernetes.io/master=
node-role.kubernetes.io/worker=
NAME                      VALUE        GLOBAL-DEFAULT   AGE
openshift-user-critical   1000000000   false            3d
system-cluster-critical   2000000000   false            3d
system-node-critical      2000001000   false            3d
NAME         USERS
team-a-dev   ayse, zeynep
```

`VERSION` sütunu örnektir.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 veya 4.22.14 | DOCUMENTED | Deneysel — desteklenmiyor. Tek node: taint ve preemption yalnızca okunur; topology spread "dağıtmaz" |
| `ENV-01 (yerel)` | DOCUMENTED | Aynı |
| `ENV-07` çok node'lu cluster | DOCUMENTED (örnek çıktı) | Taint, spread ve preemption burada gerçekten gözlenir; kayıtlı kanıt henüz yok |
| `ENV-00` Developer Sandbox | NOT_APPLICABLE | Node etiketi, `PriorityClass` ve `oc adm new-project` cluster-admin ister; Sandbox kotası Pending deneylerini de sınırlar |

## Senaryo

Platform ekibine üç istek geldi: (1) "Team A'nın iş yükleri yalnızca `m10-zone=blue` etiketli node'larda çalışsın." (2) "Ödeme servisinin iki kopyası asla aynı node'da olmasın." (3) "Gece bakımında (drain) en az iki web Pod'u ayakta kalsın; kritik iş yükleri sıkışıklıkta önce yerleşsin." Bu labda hangi aracın hangi isteği karşıladığını ve tek node'da neyin **kanıtlanamayacağını** öğrenirsiniz.

```mermaid
flowchart LR
    P["Pending Pod"] --> F{"Filtre<br/>nodeSelector, taint,<br/>kaynak, required affinity,<br/>DoNotSchedule spread"}
    F -- "uygun node yok" --> E["FailedScheduling<br/>(+ preemption denemesi)"]
    F -- "uygun node'lar" --> S["Puanlama<br/>preferred affinity, spread"]
    S --> B["Bağlama (bind)"]
```

## Adımlar

#### Adım 1 — Çalışma projesi

```bash
oc new-project m10-sched
oc label namespace m10-sched course=m10
oc adm policy add-role-to-group edit team-a-dev -n m10-sched --rolebinding-name=team-a-dev-edit
oc auth can-i create deployments -n m10-sched $AS
```

**Açıklama:** İş yüklerini geliştirici kimliğiyle oluşturmak için `team-a-dev` grubuna projede `edit` verilir (LAB-10-03 deseni). Beklenen: `yes`.

**Örnek çıktı:**

```text
Now using project "m10-sched" on server "https://api.crc.testing:6443".
namespace/m10-sched labeled
clusterrole.rbac.authorization.k8s.io/edit added: "team-a-dev"
yes
```

#### Adım 2 — Eşleşmeyen `nodeSelector` → `Pending`

```bash
oc run picky -n m10-sched $AS --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --overrides='{"apiVersion":"v1","spec":{"nodeSelector":{"m10-zone":"blue"}}}'
sleep 5
oc get pod picky -n m10-sched -o wide
oc get events -n m10-sched --field-selector reason=FailedScheduling -o custom-columns='OBJECT:.involvedObject.name,MESSAGE:.message'
```

Şimdi node'a etiketi ekleyin ve Pod'u izleyin:

```bash
oc label node "$NODE" m10-zone=blue
oc get pod picky -n m10-sched -o wide -w
```

`Running` görününce `Ctrl+C`.

**Açıklama:**

- `--overrides='{"apiVersion":"v1","spec":{…}}'`: `oc run`'ın ürettiği Pod tanımına alan ekler; burada `nodeSelector`. `apiVersion` alanı zorunludur.
- `sleep 5`: Scheduler'ın bir deneme yapması için kısa bekleme. Bu satır yalnızca beklemedir; bir sonraki komutta Pod hâlâ `Pending` ise doğru yoldasınız.
- `-o wide`: `NODE` sütunu `<none>` → Pod hiçbir node'a bağlanmadı.
- `--field-selector reason=FailedScheduling`: Yalnızca zamanlama başarısızlığı olaylarını getirir. İletinin anatomisi: `0/1 nodes are available` (kaç node'dan kaçı uygun), ardından her nedenden kaç node elendiği, sonra preemption denemesinin sonucu.
- `oc label node "$NODE" m10-zone=blue`: Node'a etiket ekler (cluster-admin). Scheduler, node değişince bekleyen Pod'ları yeniden dener; Pod kendiliğinden `Running` olur. Pod'u silip yeniden oluşturmanız gerekmez.
- Bu etiket zararsızdır ve Temizlik'te kaldırılır.

**Örnek çıktı:**

```text
pod/picky created
NAME    READY   STATUS    RESTARTS   AGE   IP       NODE     NOMINATED NODE   READINESS GATES
picky   0/1     Pending   0          5s    <none>   <none>   <none>           <none>
OBJECT   MESSAGE
picky    0/1 nodes are available: 1 node(s) didn't match Pod's node affinity/selector. preemption: 0/1 nodes are available: 1 Preemption is not helpful for scheduling.
node/crc labeled
NAME    READY   STATUS              RESTARTS   AGE   IP       NODE   …
picky   0/1     ContainerCreating   0          40s   <none>   crc    …
picky   1/1     Running             0          43s   10.217.0.91   crc   …
```

> **Not:** İletideki "Preemption is not helpful": Başka Pod'ları tahliye etmek de bu Pod'a yer açmaz, çünkü engel kaynak değil etiket. Preemption yalnızca kaynak sıkışıklığında işe yarar (Adım 7).

#### Adım 3 — Proje düzeyi varsayılan node seçicisi

```bash
oc adm new-project m10-sched-ns --node-selector='m10-zone=blue'
oc label namespace m10-sched-ns course=m10
oc get namespace m10-sched-ns -o jsonpath='{.metadata.annotations.openshift\.io/node-selector}{"\n"}'
oc run plain -n m10-sched-ns --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
oc get pod plain -n m10-sched-ns -o jsonpath='{.spec.nodeSelector}{"\n"}'
oc run green -n m10-sched-ns --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --overrides='{"apiVersion":"v1","spec":{"nodeSelector":{"m10-zone":"green"}}}'
```

**Açıklama:**

- `oc adm new-project ADI --node-selector='anahtar=değer'`: Projeyi cluster-admin olarak doğrudan açar (şablon ve `self-provisioner` yolu kullanılmaz) ve namespace'e `openshift.io/node-selector` annotation'ı yazar (belge: `nodes-scheduler-node-selectors-project.adoc`).
- `plain` Pod'u `nodeSelector` yazmadan oluşturuldu; OpenShift'in kabul denetleyicisi projenin seçicisini Pod'a **ekledi**. Kullanıcı bunu kaldıramaz; Team A'nın iş yüklerini belirli node'lara bağlamanın yönetici yolu budur.
- `green` Pod'u projenin seçicisiyle çelişen bir seçici istedi → kabulde **reddedilir**. Belgedeki ileti: "pod node label selector conflicts with its project node label selector".
- `plain` ve `green` Pod'larını `kubeadmin` `--as` olmadan oluşturur; bu yüzden `anyuid` SCC'siyle kabul edilirler (README 5.9 notu). Bu adımın konusu yerleşim olduğu için sonucu etkilemez; `m10-sched-ns`'te `team-a-dev`'in rolü olmadığından `$AS` burada kullanılmaz.
- Proje annotation'ını değiştirmek namespace güncelleme yetkisi ister; proje `admin`'i bile değiştiremez (**doğrulanmalı**). Cluster genelinde varsayılan bir node seçici de tanımlanabilir (`Scheduler` cluster kaynağı, `defaultNodeSelector`); bu lab onu kullanmaz.

**Örnek çıktı:**

```text
Created project m10-sched-ns
namespace/m10-sched-ns labeled
m10-zone=blue
pod/plain created
{"m10-zone":"blue"}
Error from server (Forbidden): pods "green" is forbidden: pod node label selector conflicts with its project node label selector
```

#### Adım 4 — Taint ve toleration (yalnızca okuma)

Önce gerçek cluster'daki bir toleration'ı okuyun:

```bash
oc get pods -n openshift-dns -o name | head -1
oc get pods -n openshift-dns -l dns.operator.openshift.io/daemonset-dns=default -o jsonpath='{.items[0].spec.tolerations}' | tr '}' '\n' | head -5
```

**Açıklama:**

- Taint, node'a konan "buraya gelme" işaretidir (`anahtar=değer:etki`); toleration, Pod'un "bu işarete katlanırım" beyanıdır. Etkiler: `NoSchedule` (yeni Pod gelmez), `PreferNoSchedule` (mümkünse gelmez), `NoExecute` (toleration'ı olmayan çalışan Pod'lar da tahliye edilir).
- DNS Pod'larının toleration listesinde `node.kubernetes.io/not-ready`, `…/unreachable` gibi sistem taint'leri ve muhtemelen geniş bir toleration görürsünüz (etiket seçicisi ve içerik **doğrulanmalı**; seçici bir şey döndürmezse ilk satırdaki Pod adını kullanın: `oc get pod -n openshift-dns <ad> -o jsonpath='{.spec.tolerations}'`). Platform DaemonSet'leri her node'da çalışmak zorunda olduğu için taint'lere katlanır.

Çok node'lu bir cluster'da (`ENV-07`) adım şöyle yapılır. **OpenShift Local'da çalıştırmayın:**

```text
oc adm taint nodes worker-1 m10-dedicated=team-a:NoSchedule
oc run no-tol --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --overrides='{"apiVersion":"v1","spec":{"nodeSelector":{"kubernetes.io/hostname":"worker-1"}}}'
oc run with-tol --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --overrides='{"apiVersion":"v1","spec":{"nodeSelector":{"kubernetes.io/hostname":"worker-1"},"tolerations":[{"key":"m10-dedicated","operator":"Equal","value":"team-a","effect":"NoSchedule"}]}}'
oc get pods -o wide
oc adm taint nodes worker-1 m10-dedicated=team-a:NoSchedule-
oc describe node worker-1 | grep -A2 '^Taints:'
```

**Örnek çıktı (`ENV-07`, kayıtlı kanıt değil):**

```text
node/worker-1 tainted
pod/no-tol created
pod/with-tol created
NAME       READY   STATUS    RESTARTS   AGE   IP            NODE       …
no-tol     0/1     Pending   0          10s   <none>        <none>     …
with-tol   1/1     Running   0          10s   10.131.0.24   worker-1   …
node/worker-1 untainted
Taints:             <none>
```

- `oc adm taint nodes NODE anahtar=değer:etki` taint ekler; sonuna `-` eklenince kaldırır.
- `no-tol` `Pending` kalır (olay: `1 node(s) had untolerated taint {m10-dedicated: team-a}`); `with-tol` yerleşir.
- **Önemli:** Toleration Pod'u o node'a **çekmez**, yalnızca girmesine izin verir. "Bu node'u yalnızca Team A kullansın" için taint (başkalarını uzak tut) + `nodeSelector`/affinity (Team A'yı oraya çek) birlikte gerekir. `nodeSelector` örnekte bu yüzden var.

#### Adım 5 — Zorunlu anti-affinity: ikinci kopya nereye?

```bash
oc apply -n m10-sched $AS -f "$FILES/anti-affinity.yaml"
sleep 10
oc get pods -n m10-sched -l app=spread-me -o wide
oc get events -n m10-sched --field-selector reason=FailedScheduling -o custom-columns='OBJECT:.involvedObject.name,MESSAGE:.message' | grep spread-me
```

**Açıklama:**

- `anti-affinity.yaml`: İki kopyalı Deployment; `requiredDuringSchedulingIgnoredDuringExecution` ile "aynı `kubernetes.io/hostname` üzerinde `app=spread-me` etiketli başka Pod varsa oraya yerleşme" der.
- Tek node'da ilk kopya yerleşir, ikincisi için uygun node kalmaz → **bilerek** `Pending`. Çok node'lu bir cluster'da iki kopya iki ayrı node'a düşer; ödeme servisi isteği (2) böyle karşılanır.
- `required…` yerine `preferredDuringScheduling…` yazılsaydı ikinci kopya da aynı node'a yerleşirdi (tercih, puanlamada etkilidir; filtre değildir).

**Örnek çıktı:**

```text
deployment.apps/spread-me created
NAME                         READY   STATUS    RESTARTS   AGE   IP            NODE     …
spread-me-7b9c6d5f4-2xk8p    1/1     Running   0          10s   10.217.0.93   crc      …
spread-me-7b9c6d5f4-q4m7v    0/1     Pending   0          10s   <none>        <none>   …
spread-me-7b9c6d5f4-q4m7v    0/1 nodes are available: 1 node(s) didn't match pod anti-affinity rules. preemption: 0/1 nodes are available: 1 No preemption victims found for incoming pod.
```

#### Adım 6 — Topology spread: tek node'da neden "dağıtmaz"?

```bash
oc apply -n m10-sched $AS -f "$FILES/topology-spread.yaml"
oc rollout status deployment/spread-even -n m10-sched --timeout=120s
oc get pods -n m10-sched -l app=spread-even -o custom-columns='POD:.metadata.name,NODE:.spec.nodeName,STATUS:.status.phase'
```

**Açıklama:**

- `topology-spread.yaml`: Üç kopya; `maxSkew: 1`, `topologyKey: kubernetes.io/hostname`, `whenUnsatisfiable: DoNotSchedule`. Anlamı: "Herhangi iki node arasındaki `app=spread-even` Pod sayısı farkı 1'i geçmesin."
- Tek node'da yalnızca **bir** topoloji alanı (domain) vardır; fark hep 0'dır ve üç kopya da aynı node'a yerleşir. Anti-affinity'den farkı budur: spread "eşit dağıt" der, "asla birlikte olmasın" demez.
- Çok node'lu cluster'da aynı manifest kopyaları node'lara 1-1-1 dağıtır. Bölgeler arası dağılım için `topologyKey: topology.kubernetes.io/zone` kullanılır.

**Örnek çıktı (`ENV-01`):**

```text
deployment.apps/spread-even created
deployment "spread-even" successfully rolled out
POD                            NODE   STATUS
spread-even-5c7d8b9f6-4jqzt    crc    Running
spread-even-5c7d8b9f6-9wfr2    crc    Running
spread-even-5c7d8b9f6-tb6xn    crc    Running
```

**Örnek çıktı (`ENV-07`, üç iş node'u, kayıtlı kanıt değil):**

```text
POD                            NODE       STATUS
spread-even-5c7d8b9f6-4jqzt    worker-0   Running
spread-even-5c7d8b9f6-9wfr2    worker-1   Running
spread-even-5c7d8b9f6-tb6xn    worker-2   Running
```

#### Adım 7 — `PriorityClass` ve preemption

```bash
oc apply -f "$FILES/priorityclasses.yaml"
oc get priorityclasses -l course=m10
oc run important -n m10-sched $AS --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --overrides='{"apiVersion":"v1","spec":{"priorityClassName":"m10-high"}}'
oc get pod important picky -n m10-sched -o custom-columns='POD:.metadata.name,CLASS:.spec.priorityClassName,PRIORITY:.spec.priority,PREEMPTION:.spec.preemptionPolicy'
oc run typo -n m10-sched $AS --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --overrides='{"apiVersion":"v1","spec":{"priorityClassName":"m10-urgent"}}'
```

**Açıklama:**

- `priorityclasses.yaml`: İki cluster kapsamlı sınıf: `m10-low` (değer 1000) ve `m10-high` (100000, `preemptionPolicy: PreemptLowerPriority`). Kullanıcı tanımlı sınıfların değeri en fazla 1.000.000.000 olabilir; daha büyük değerler sistem sınıflarına ayrılmıştır. `PriorityClass` oluşturmak cluster-admin ister.
- `important` Pod'u: Kabul denetleyicisi sınıf adını sayısal önceliğe çevirip `.spec.priority`'ye yazar. `picky`'nin sınıfı yoktur → öncelik 0 (cluster'da `globalDefault: true` bir sınıf yoksa).
- `typo`: Var olmayan sınıf adı kabulde reddedilir.
- Dikkat: `ayse` (geliştirici) bir `PriorityClass`'ı **kullanabildi**. Kullanmak için RBAC gerekmez; herkes en yüksek kullanıcı sınıfını seçebilir. Bunu sınırlamanın yolu, `scopeSelector` ile `PriorityClass`'a göre kota koymaktır (belge: `quotas-scopes`; M32).

**Örnek çıktı:**

```text
priorityclass.scheduling.k8s.io/m10-low created
priorityclass.scheduling.k8s.io/m10-high created
NAME       VALUE    GLOBAL-DEFAULT   AGE
m10-high   100000   false            2s
m10-low    1000     false            2s
pod/important created
POD         CLASS      PRIORITY   PREEMPTION
important   m10-high   100000     PreemptLowerPriority
picky       <none>     0          PreemptLowerPriority
Error from server (Forbidden): pods "typo" is forbidden: no PriorityClass with name m10-urgent was found
```

**Preemption (yalnızca okuma):** Bir Pod kaynak yetersizliği yüzünden zamanlanamazsa scheduler, bir node'da **daha düşük öncelikli** Pod'ları tahliye ederek yer açmayı dener; tahliye edilen Pod'lar "kurban"dır (victim) ve PDB'ler mümkün olduğunca gözetilir ama garanti değildir. Bu adım OpenShift Local'da çalıştırılmaz: `m10-high` (100000) sınıflı, node'u dolduracak büyüklükte bir istek, öncelik değeri 0 olan **her** Pod'u (sizin `picky`'niz ve önceliği tanımlanmamış başka iş yükleri) aday yapar; platform Pod'ları yüksek sistem öncelikleri sayesinde korunur ama tek node'da kaynak sıkıştırmak instance'ı yavaşlatır. Çok node'lu cluster'da beklenen görünüm:

**Örnek çıktı (`ENV-07`, kayıtlı kanıt değil):**

```text
LAST SEEN   TYPE     REASON      OBJECT               MESSAGE
5s          Normal   Preempted   pod/filler-0         Preempted by pod 7f3c… on node worker-1
4s          Normal   Scheduled   pod/big-important    Successfully assigned m10-sched/big-important to worker-1
```

`Preempted` olayının ileti metni ve `NOMINATED NODE` sütununun görünümü **doğrulanmalı**.

#### Adım 8 — `PodDisruptionBudget`: drain'de kaç Pod gidebilir?

```bash
oc create deployment web -n m10-sched $AS --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --replicas=3
oc rollout status deployment/web -n m10-sched --timeout=120s
oc apply -n m10-sched $AS -f "$FILES/pdb.yaml"
oc get pdb -n m10-sched
oc scale deployment web -n m10-sched $AS --replicas=2
sleep 5
oc get pdb -n m10-sched
```

**Açıklama:**

- `oc create deployment web … --replicas=3`: Üç kopyalı basit bir Deployment; Pod'ları `app=web` etiketini taşır.
- `pdb.yaml`: `minAvailable: 2`, seçici `app=web`. "Gönüllü kesintilerde (drain, eviction API ile tahliye) en az iki web Pod'u hazır kalsın."
- `ALLOWED DISRUPTIONS`: Şu an aynı anda tahliye edilebilecek Pod sayısı = hazır Pod (3) − `minAvailable` (2) = **1**.
- Kopya sayısı 2'ye inince `ALLOWED DISRUPTIONS` **0** olur: Bu durumda `oc adm drain` o node'daki web Pod'unu tahliye edemez ve **bekler**. Bakım pencerelerinde takılan drain'lerin en yaygın nedeni budur (M19: node bakımı).
- PDB node çökmesi gibi **gönüllü olmayan** kesintileri engellemez; yalnızca eviction API'sine uyan işlemleri yavaşlatır.
- Tek node'da drain çalıştırmayın: tek node'u boşaltmak instance'ı kullanılamaz hale getirir.

**Örnek çıktı:**

```text
deployment.apps/web created
deployment "web" successfully rolled out
poddisruptionbudget.policy/web-pdb created
NAME      MIN AVAILABLE   MAX UNAVAILABLE   ALLOWED DISRUPTIONS   AGE
web-pdb   2               N/A               1                     3s
deployment.apps/web scaled
NAME      MIN AVAILABLE   MAX UNAVAILABLE   ALLOWED DISRUPTIONS   AGE
web-pdb   2               N/A               0                     10s
```

#### Adım 9 — DaemonSet'in zamanlamadaki yeri

```bash
oc get daemonsets -A -o custom-columns='NAMESPACE:.metadata.namespace,NAME:.metadata.name,DESIRED:.status.desiredNumberScheduled,READY:.status.numberReady,NODE-SELECTOR:.spec.template.spec.nodeSelector' | head -12
```

**Açıklama:** DaemonSet "her uygun node'da bir Pod" ister; `DESIRED` uygun node sayısıdır (burada 1). Hangi node'ların uygun olduğunu yine `nodeSelector`, affinity ve toleration'lar belirler: ör. yalnızca Linux node'larında (`kubernetes.io/os: linux`) veya yalnızca kontrol düzlemi node'larında çalışan platform DaemonSet'leri. Taint'li bir node eklendiğinde DaemonSet Pod'unun oraya gelip gelmeyeceğini toleration'ları belirler. Job ve CronJob Pod'ları ise sıradan Pod'lar gibi zamanlanır ve kotaya sayılır (M04, LAB-10-05).

**Örnek çıktı:**

```text
NAMESPACE                                NAME                    DESIRED   READY   NODE-SELECTOR
openshift-cluster-node-tuning-operator   tuned                   1         1       map[kubernetes.io/os:linux]
openshift-dns                            dns-default             1         1       map[kubernetes.io/os:linux]
openshift-dns                            node-resolver           1         1       map[kubernetes.io/os:linux]
openshift-machine-config-operator        machine-config-daemon   1         1       map[kubernetes.io/os:linux]
openshift-multus                         multus                  1         1       map[kubernetes.io/os:linux]
…
```

Listedeki DaemonSet adları ve seçicileri örnektir (**doğrulanmalı**).

> **Not — Üretimde bu nasıl olur?** Üretimde node'lar rollerine göre etiketlenir (altyapı node'ları `node-role.kubernetes.io/infra`, GPU node'ları vb.) ve çoğu zaman `MachineSet` tanımında etiket/taint olarak gelir (M17); router, registry ve izleme bileşenleri altyapı node'larına taşınır (M19). Kritik iş yükleri bölgeler arası topology spread + PDB ile korunur; `PriorityClass` kullanımı kota kapsamlarıyla sınırlanır.

## Sonuç Doğrulaması

- [ ] `picky` önce `Pending` (+ `FailedScheduling` iletisi okundu), etiketten sonra `Running`.
- [ ] `m10-sched-ns`'te `plain` Pod'una proje seçicisi eklendi; `green` reddedildi.
- [ ] `spread-me`'nin ikinci kopyası `Pending`, nedeni anti-affinity.
- [ ] `spread-even`'in üç kopyası tek node'da; neden açıklandı.
- [ ] `important` Pod'unun `.spec.priority` değeri 100000; `typo` reddedildi.
- [ ] `web-pdb` `ALLOWED DISRUPTIONS` 3 kopyada 1, 2 kopyada 0.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Pod `Pending`, olay yok | Scheduler henüz denemedi veya olaylar silindi | `oc describe pod <ad>` → `Events`; `oc get events --sort-by=.lastTimestamp` |
| Etiketi ekledim, Pod hâlâ `Pending` | Etiket yazımı farklı (`m10-zone=Blue`), yanlış node veya Pod başka bir nedenle de bekliyor | `oc get node "$NODE" --show-labels`; `FailedScheduling` iletisini yeniden okuyun |
| `pod node label selector conflicts with its project node label selector` | Proje seçicisiyle çelişen `nodeSelector` | Pod'dan seçiciyi kaldırın veya projeyi değiştirin; annotation'ı cluster-admin değiştirir |
| `oc adm new-project` `Forbidden` | Cluster-admin değilsiniz | `kubeadmin` ile çalıştırın |
| Anti-affinity'li Deployment rollout'u bitmiyor | Tek node + `required` anti-affinity | Beklenen; `preferred…` kullanın veya çok node'lu cluster |
| `ALLOWED DISRUPTIONS 0` ve drain takılıyor | Hazır Pod sayısı `minAvailable`'a eşit | Kopya sayısını artırın veya PDB'yi `maxUnavailable: 1` ile yazın; PDB'yi drain için silmek son çaredir |
| `no PriorityClass with name … was found` | Sınıf adı yanlış veya sınıf silinmiş | `oc get priorityclasses` |
| Taint koyduktan sonra platform Pod'ları `Pending` (tek node) | Lab kuralı çiğnendi | Hemen kaldırın: `oc adm taint nodes "$NODE" <anahtar>-`; `oc get co` ile kararlılığı bekleyin |

## Temizlik

```bash
oc delete project m10-sched m10-sched-ns
oc label node "$NODE" m10-zone-
oc delete priorityclass -l course=m10
oc get node "$NODE" --show-labels | tr ',' '\n' | grep m10 || echo "no m10 node labels"
oc describe node "$NODE" | grep -A2 '^Taints:'
oc get priorityclasses -l course=m10
oc get projects -o name | grep m10-sched || echo "no lab projects left"
```

**Açıklama:**

- `oc label node "$NODE" m10-zone-`: Etiket adının sonundaki `-` etiketi kaldırır.
- `oc delete priorityclass -l course=m10`: Yalnızca kursun etiketli iki sınıfını siler. `PriorityClass` silinse de onu kullanan çalışan Pod'ların önceliği değişmez; bu yüzden önce projeler silinir.
- Taint satırı `<none>` olmalı (taint uygulanmadı; yine de kontrol edilir).
- Beklenen son çıktılar: `no m10 node labels`, `Taints: <none>`, `No resources found`, `no lab projects left`.

## Challenge

1. **Yumuşak tercih:** `anti-affinity.yaml`'ı `preferredDuringSchedulingIgnoredDuringExecution` (ağırlık 100) ile yeniden yazın. Tek node'da iki kopyanın durumu ne olur? Çok node'lu cluster'da ne fark eder?
2. **`maxUnavailable` ile PDB:** `web-pdb`'yi `maxUnavailable: 1` ile yazın. Kopya sayısı 3'ten 5'e çıkınca `ALLOWED DISRUPTIONS` nasıl değişir, `minAvailable: 2` ile farkı nedir? Hangisi otomatik ölçeklenen (HPA) iş yükleri için daha güvenli?
3. **Öncelik kotası:** `m10-sched` projesinde `m10-high` sınıflı Pod sayısını 1 ile sınırlayan bir `ResourceQuota` yazın (`scopeSelector`, `PriorityClass` kapsamı). İkinci `m10-high` Pod'u ne iletiyle reddedilir?

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Ön kontrol 3, `nodeSelector` 5, proje seçicisi 5, taint okuma 3, anti-affinity 4, spread 4, öncelik 5, PDB 4, DaemonSet 2 dk. Zaman darsa preemption ve PDB kısmı demo olur (plan önerisi).
- **Tek node gerçeği:** Taint ve preemption'ı tek node'da çalıştırmayın (K-M10A-3; prova yapılmadı). 3 node'lu cluster çıktılarını (`ENV-07`) slaytta veya kayıtlı ekran görüntüsünde gösterin; `evidence/LAB-10-07/` altına kaydedildiğinde örnek çıktılar onlarla değiştirilir.
- **Vurgulanacak noktalar:** (1) `Pending` bir hata değil, bir **cevap**: `FailedScheduling` iletisi nedeni söyler. (2) Toleration çekmez, yalnızca izin verir. (3) Anti-affinity "asla birlikte", spread "eşit dağıt". (4) PDB yalnızca gönüllü kesintilerde işler ve drain'i kilitleyebilir. (5) Herkes `PriorityClass` seçebilir; sınırlamak kota ile olur.
- **Takılma noktaları:** `--overrides` JSON'unda `apiVersion` unutmak; etiketi yanlış node'a koymak; anti-affinity Deployment'ını "bozuk" sanmak; Temizlik'te node etiketini unutmak (sonraki derslerde beklenmedik yerleşim).
- **Sınıfa soru:** "Bir node'u yalnızca bir ekibe ayırmak için hangi iki araç gerekir?" (taint + nodeSelector/affinity).
- Model yanıtlar: `instructor/challenge-solutions.md` bölüm 7.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Ortam | — (hedef: `ENV-01 (GCP VM)` 5.0.0 ve 4.22.14; çok node adımları `ENV-07`) |
| Kanıt | — (`evidence/LAB-10-07/` henüz yok) |
| Statik kontrol | Manifestler `apps/v1`, `policy/v1`, `scheduling.k8s.io/v1` şemalarına göre yazıldı; `--dry-run` ile denenmedi |
| Gözlenmeli | `FailedScheduling` iletilerinin tam biçimi (1.35/1.36); OpenShift Local node'unun taint'siz olduğu; proje seçicisi çakışma iletisi; proje `admin`'inin `openshift.io/node-selector` annotation'ını değiştirememesi; DNS Pod etiket seçicisi ve toleration'ları; DaemonSet listesi; `Preempted` olay metni; `typo` ret iletisi. Kaynaktan kapatıldı (2026-12-10): `oc adm new-project --node-selector`, `openshift.io/node-selector` annotation'ı ve çakışma iletisi, `PriorityClass` değer aralıkları ve hazır sınıflar, PDB'nin gönüllü kesinti kapsamı |

## Kaynaklar

- Proje düzeyi node seçicisi: `openshift-docs` `enterprise-4.22` → `modules/nodes-scheduler-node-selectors-project.adoc` (5.0 aynı) — 2026-12-10
- Node seçicileri, taint/toleration, affinity, topology spread: `nodes/scheduling/nodes-scheduler-node-selectors.adoc`, `nodes-scheduler-taints-tolerations.adoc`, `nodes-scheduler-pod-affinity.adoc`, `nodes-scheduler-pod-topology-spread-constraints.adoc` — 2026-12-10
- Öncelik ve preemption: `modules/nodes-pods-priority-about.adoc`, `nodes-pods-priority-preempt-about.adoc` — 2026-12-10
- Pod kesinti bütçeleri: `modules/nodes-pods-pod-disruption-about.adoc` — 2026-12-10
- Kubernetes: Pod Priority and Preemption, Pod Topology Spread Constraints, Disruptions — https://kubernetes.io/docs/concepts/scheduling-eviction/ — 2026-12-10
