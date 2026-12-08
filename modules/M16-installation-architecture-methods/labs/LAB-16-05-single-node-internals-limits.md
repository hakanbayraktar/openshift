# LAB-16-05 — Tek Node'un İçi ve "OpenShift Local Neyi Yapamaz" Kanıt Tablosu

Bu labda OpenShift Local'ın tek node'unu cluster'ın içinden, `oc` ile incelersiniz: node rolleri, control plane'in statik Pod'ları, tek üyeli etcd, CVO ve ClusterOperator'lar, platform türü ve Machine API. Ardından OpenShift Local'ın neyi yapamadığını her satırı bir komut çıktısına dayanan bir **kanıt tablosu** olarak yazarsınız. Bütün komutlar salt okunurdur.

| | |
|---|---|
| **Modül** | M16 — Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~45 dk |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` |
| **Gerekli yetki** | **cluster-admin** (`kubeadmin`). `oc debug node`, etcd Pod'una erişim ve cluster kapsamlı nesneler cluster-admin ister; Developer Sandbox'ta (`ENV-00`) yapılamaz |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı (LAB-16-03) |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu lab baştan sona çalışan bir cluster ister (pull secret sonrası). Bütün çıktılar örnektir; birçok gözlem **doğrulanmalı** olarak işaretlidir ve ilk provanın sonuçları materyale geri beslenecektir.

## Amaç

Bu lab sonunda:

- Tek node'un control plane, worker ve etcd rollerini birlikte taşıdığını **gösterebileceksiniz**.
- Control plane bileşenlerinin statik Pod olarak çalıştığını node'un dosya sisteminden **kanıtlayabileceksiniz**.
- etcd üye sayısından yüksek erişilebilirlik durumunu **çıkarabilecek**, quorum hesabını **açıklayabileceksiniz**.
- CVO'nun, ClusterOperator'ların ve platform türünün OpenShift Local'da gerçek bir cluster'dan nasıl farklılaştığını **inceleyebileceksiniz**.
- "OpenShift Local neyi yapamaz" sorusunu kanıta dayalı bir tabloyla **yanıtlayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Ön kontrol ~3 dk · Adım 1 ~5 dk · Adım 2 ~8 dk · Adım 3 ~6 dk · Adım 4 ~7 dk · Adım 5 ~4 dk · Adım 6 ~4 dk · Adım 7 ~8 dk
- **Bekleme:** `oc debug node` ilk kez çalışırken bir araç image'ı çekilebilir (ölçülmedi).
- Süreler tahminidir.

## Ön Koşullar

- [ ] Ders notunun 3.1 (asgari ön bilgi), 5.2 (kurulum sırası) ve 5.13 (tek node'un içi) bölümleri.
- [ ] LAB-16-03 tamamlandı; instance çalışıyor (`crc status` → iki satırda `Running`).
- [ ] [`architecture.md` T3](../architecture.md#11-openshift-local-sno-ve-ha-cluster-karşılaştırması-t3) tablosu açık.

**Ön kontrol:**

```bash
mkdir -p ~/m16/lab-16-05
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
oc whoami
NODE=$(oc get nodes -o jsonpath='{.items[0].metadata.name}')
echo "$NODE"
```

**Açıklama:**

- `oc whoami` → `kube:admin` olmalı. `developer` ile bu labın çoğu adımı `Forbidden` verir.
- `NODE=$(oc get nodes -o jsonpath='{.items[0].metadata.name}')`: İlk (ve tek) node'un adını bir değişkene alır. Node adını ezbere yazmak yerine böyle almak, adın beklediğinizden farklı olması durumunda da komutların çalışmasını sağlar. Yeni bir terminal açarsanız bu satırı tekrar çalıştırın.

**Örnek çıktı:**

```text
kube:admin
crc
```

Node adı `crc` olması beklenir (**doğrulanmalı**).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 veya 4.22.14 | DOCUMENTED | Deneysel — desteklenmiyor. İki sürümde de yapılabilir; sürüm farkları Challenge 3'te |
| `ENV-01 (yerel)` | DOCUMENTED | Aynı |
| `ENV-00` Developer Sandbox | Uygulanmaz | cluster-admin yok |

## Senaryo

Ekip lideriniz "Geliştiriciler OpenShift Local'da test ettikleri her şeyin üretimde de aynı çalışacağını sanıyor. Bize, OpenShift Local'ın üretim cluster'ından **nerede** farklı olduğunu gösteren, her satırı bir kanıta dayanan tek sayfalık bir tablo lazım" diyor. Bu tabloyu yazacaksınız. Önce tek node'un içini tanıyacak, sonra her farkı bir komut çıktısıyla belgeleyeceksiniz.

Bu lab cluster'da kalıcı hiçbir nesne oluşturmaz. `oc debug node` geçici bir namespace ve Pod oluşturur, komut bitince kendisi siler; temizlikte bunu doğrularsınız.

## Adımlar

### Adım 1 — Tek node, üç rol

```bash
oc get nodes -o wide
oc get node "$NODE" --show-labels | tr ',' '\n' | grep node-role
oc get node "$NODE" -o jsonpath='{.spec.taints}{"\n"}'
oc get node "$NODE" -o jsonpath='{.status.capacity.cpu}{" CPU, "}{.status.capacity.memory}{"\n"}'
```

**Açıklama:**

- `oc get nodes -o wide`: Node'un rolleri, Kubernetes sürümü, iç IP'si, işletim sistemi görüntüsü (`OS-IMAGE`) ve container çalışma zamanı.
- `--show-labels | tr ',' '\n' | grep node-role`: Rol etiketlerini satır satır gösterir. `node-role.kubernetes.io/control-plane`, `…/master` ve `…/worker` etiketlerinin üçü de tek node'da bulunur.
- `{.spec.taints}`: Node'un lekelerini (taint) gösterir. Çok node'lu bir cluster'da control plane node'ları genellikle `NoSchedule` lekesi taşır ve uygulama Pod'ları oraya yerleşmez. Tek node'lu cluster'da uygulamaların başka gidecek yeri yoktur; leke beklenmez (boş çıktı; **doğrulanmalı**).
- `{.status.capacity…}`: Node'un gördüğü CPU ve bellek; `crc config` ile karşılaştırın (6 CPU, ~24 GiB).

**Örnek çıktı:**

```text
NAME   STATUS   ROLES                         AGE   VERSION   INTERNAL-IP      EXTERNAL-IP   OS-IMAGE                                                       KERNEL-VERSION   CONTAINER-RUNTIME
crc    Ready    control-plane,master,worker   30d   v1.36.5   192.168.126.11   <none>        Red Hat Enterprise Linux CoreOS 10.2.… (…)                   6.12.0-…         cri-o://1.36.…
node-role.kubernetes.io/control-plane=
node-role.kubernetes.io/master=
node-role.kubernetes.io/worker=

6 CPU, 24500000Ki
```

Bütün değerler örnektir; `OS-IMAGE`, IP ve bellek değeri özellikle doğrulanmalı.

**Doğrulama:** Kanıt tablosuna (Adım 7) "Tek node" satırının kanıt sütununu yazın.

### Adım 2 — Control plane statik Pod'ları

```bash
oc debug node/"$NODE" -- chroot /host ls -l /etc/kubernetes/manifests
oc get pods -n openshift-kube-apiserver -o wide | grep -E 'NAME|kube-apiserver'
oc get pods -n openshift-etcd -o wide
```

**Açıklama:**

- `oc debug node/"$NODE" -- chroot /host …`: Node üzerinde ayrıcalıklı, geçici bir hata ayıklama Pod'u başlatır; node'un kök dosya sistemi Pod'da `/host` altına bağlanır. `chroot /host` komutu node'un kendi dosya sisteminde çalıştırır. Komut bitince Pod silinir; `oc` geçici bir `openshift-debug-…` namespace'i açtıysa onu da siler. Bu yol, node'a SSH ile girmenin desteklenen ve denetlenebilir alternatifidir.
- `ls -l /etc/kubernetes/manifests`: kubelet'in **doğrudan** başlattığı statik Pod manifest'leri. Control plane bileşenlerinin (etcd, kube-apiserver, kube-controller-manager, kube-scheduler) dosyalarını görmelisiniz.
- `oc get pods -n openshift-kube-apiserver`: Aynı statik Pod'ların API'deki "ayna" (mirror) kayıtları. Adları node adıyla biter (`kube-apiserver-crc`). Bu Pod'ları `oc delete` ile silmek onları durdurmaz; kubelet manifest dosyasına bakar.
- `oc get pods -n openshift-etcd`: etcd Pod'u ve yardımcıları.

**Örnek çıktı:**

```text
Starting pod/crc-debug-xxxxx, command was: chroot /host ls -l /etc/kubernetes/manifests
To use host binaries, run `chroot /host`. Instead, if you need to access host namespaces, run `nsenter -a -t 1`.
total 40
-rw-r--r--. 1 root root  …  etcd-pod.yaml
-rw-r--r--. 1 root root  …  kube-apiserver-pod.yaml
-rw-r--r--. 1 root root  …  kube-controller-manager-pod.yaml
-rw-r--r--. 1 root root  …  kube-scheduler-pod.yaml
…
Removing debug pod ...
NAME                                READY   STATUS      RESTARTS   AGE   IP               NODE
kube-apiserver-crc                  5/5     Running     0          35m   192.168.126.11   crc
NAME                                READY   STATUS      RESTARTS   AGE   IP               NODE
etcd-crc                            4/4     Running     0          30d   192.168.126.11   crc
…
```

Dosya adları, container sayıları ve diğer satırlar **örnektir**. İlk satırın biçimi `oc` kaynak kodundandır: komutla çalıştırılan `oc debug`, `Starting pod/…, command was: …` yazar. Node debug'ında `oc` bunun hemen ardından, komut verilmiş olsa da, "To use host binaries, run `chroot /host`. Instead, if you need to access host namespaces, run `nsenter -a -t 1`." ipucunu yazar; etkin projede Pod Security `enforce=privileged` etiketi yoksa önce `Temporary namespace openshift-debug-… is created for debugging node...`, sonda da `Temporary namespace … was removed.` satırı görünür (`openshift/oc` `release-4.22`, `pkg/cli/debug/debug.go`). Bu satırlar standart hataya (stderr) gider ve normaldir.

> **Uyarı — Salt okunur kalın:** `oc debug node` ile node'un içinde **yalnızca bakın**. `/etc/kubernetes/manifests` altındaki bir dosyayı değiştirmek veya silmek control plane'i doğrudan bozar; değişiklik bir sonraki güncellemede de kaybolabilir. Node yapılandırması `MachineConfig` ile yapılır (M19).

**Doğrulama:** Statik Pod manifest dosyalarının adlarını `~/m16/lab-16-05/notes.md`'ye yazın. Bunların her biri README 5.2'deki bootstrap akışında "geçici control plane"in kalıcı control plane'e devrettiği bileşenlerden hangisine karşılık geliyor?

### Adım 3 — Tek üyeli etcd

```bash
ETCD_POD=$(oc get pods -n openshift-etcd -l k8s-app=etcd -o jsonpath='{.items[0].metadata.name}')
echo "$ETCD_POD"
oc rsh -n openshift-etcd -c etcdctl "$ETCD_POD" etcdctl member list -w table
oc rsh -n openshift-etcd -c etcdctl "$ETCD_POD" etcdctl endpoint health -w table
```

**Açıklama:**

- `-l k8s-app=etcd`: etcd Pod'larını etiketle seçer. etcd Pod'ları hem `app=etcd` hem `k8s-app=etcd` etiketini taşır; OpenShift'in etcd belgeleri `k8s-app=etcd` kullanır. Boş gelirse `oc get pods -n openshift-etcd` çıktısından `etcd-` ile başlayan Pod adını elle yazın.
- `oc rsh -n openshift-etcd -c etcdctl POD etcdctl …`: etcd Pod'undaki `etcdctl` adlı container'da komut çalıştırır. OpenShift belgelerindeki etcd işlemleri bu container'ı kullanır; gerekli sertifika ortam değişkenleri container'da hazırdır.
- `member list -w table`: etcd kümesinin üyeleri. **Bir** satır beklenir.
- `endpoint health`: Üyenin sağlıklı olup olmadığı ve yanıt süresi.

**Örnek çıktı:**

```text
etcd-crc
+------------------+---------+------+------------------------------+------------------------------+------------+
|        ID        | STATUS  | NAME |          PEER ADDRS          |         CLIENT ADDRS         | IS LEARNER |
+------------------+---------+------+------------------------------+------------------------------+------------+
| 1a2b3c4d5e6f7a8b | started | crc  | https://192.168.126.11:2380  | https://192.168.126.11:2379  |      false |
+------------------+---------+------+------------------------------+------------------------------+------------+
+-----------------------------+--------+-------------+-------+
|          ENDPOINT           | HEALTH |    TOOK     | ERROR |
+-----------------------------+--------+-------------+-------+
| https://192.168.126.11:2379 |   true | 12.345678ms |       |
+-----------------------------+--------+-------------+-------+
```

Bütün değerler örnektir.

**Quorum hesabı:** `n` üyeli etcd'nin karar alabilmesi için `⌊n/2⌋ + 1` üye ayakta olmalıdır. Tolere edilebilen kayıp `n − (⌊n/2⌋ + 1)`'dir:

| Üye sayısı | Gereken çoğunluk | Tolere edilen kayıp |
|---|---|---|
| 1 | 1 | 0 |
| 2 | 2 | 0 |
| 3 | 2 | 1 |
| 4 | 3 | 1 |
| 5 | 3 | 2 |

**Doğrulama:** `notes.md`'ye yazın: OpenShift Local'da etcd kaç üyeli, kaç kayıp tolere eder? 2 üye neden 1 üyeden daha dayanıklı değildir? İki node'lu topolojiler bu sorunu nasıl çözer (README 5.5)?

### Adım 4 — CVO, ClusterOperator'lar ve yönetilmeyen bileşenler

```bash
oc get clusterversion
oc get clusterversion version -o jsonpath='{.status.desired.version}{" | channel="}{.spec.channel}{"\n"}'
oc get clusterversion version -o jsonpath='{range .spec.overrides[*]}{.kind}{" "}{.namespace}{"/"}{.name}{" unmanaged="}{.unmanaged}{"\n"}{end}'
oc get clusterversion version -o jsonpath='{"baseline="}{.spec.capabilities.baselineCapabilitySet}{"\nenabled="}{.status.capabilities.enabledCapabilities}{"\n"}'
oc get clusteroperators
oc adm upgrade
```

**Açıklama:**

- `oc get clusterversion`: CVO'nun özeti (README 3.1).
- `{.status.desired.version}`, `{.spec.channel}`: CVO'nun hedef sürümü ve güncelleme kanalı. Gerçek cluster'da kanal `stable-5.0` gibi bir değerdir; OpenShift Local'da boş veya farklı olabilir (gözleminizi not edin).
- `{range .spec.overrides[*]}…`: `ClusterVersion` nesnesindeki **override** listesi: CVO'ya "bu bileşeni yönetme" denilen nesneler. OpenShift Local'da 8 girdi beklenir: `monitoring`, `cloud-credential`, `cluster-autoscaler` ve `cloud-controller-manager` için birer Operator `Deployment`'ı ve birer `ClusterOperator` (4.22 ve 5.0 bundle'larında aynı; `crc-org/snc` `cvo-overrides.yaml`). Gerçek bir üretim cluster'ında override kullanmak desteklenen bir durum değildir; CVO bu durumda yükseltmeleri engelleyebilir.
- `{.spec.capabilities…}`, `{.status.capabilities.enabledCapabilities}`: **Cluster yetenekleri.** Bundle `baselineCapabilitySet: None` ile kurulmuştur; yalnızca açıkça eklenen isteğe bağlı bileşenler (ör. `Console`, `Ingress`, `ImageRegistry`, `MachineAPI`, `OperatorLifecycleManager`, `Build`, `DeploymentConfig`, `marketplace`, `openshift-samples`) kuruludur (`crc-org/snc` `install-config.yaml`). `oc get co` çıktısında gerçek bir cluster'a göre eksik ClusterOperator görürseniz nedeni çoğunlukla budur, override değil.
- `oc get clusteroperators`: Bütün platform Operator'larının durumu. Gerçek bir cluster'la karşılaştırmak için hangi satırların eksik, `AVAILABLE=False` veya farklı olduğunu not edin.
- `oc adm upgrade`: Cluster'ın güncelleme durumunu ve kullanılabilir güncellemeleri gösterir. OpenShift Local'da yükseltme yolu yoktur (README 5.8); çıktının ne söylediğini not edin.

**Örnek çıktı:**

```text
NAME      VERSION   AVAILABLE   PROGRESSING   SINCE   STATUS
version   5.0.0     True        False         35m     Cluster version is 5.0.0
5.0.0 | channel=
Deployment openshift-monitoring/cluster-monitoring-operator unmanaged=true
ClusterOperator /monitoring unmanaged=true
Deployment openshift-cloud-credential-operator/cloud-credential-operator unmanaged=true
ClusterOperator /cloud-credential unmanaged=true
Deployment openshift-machine-api/cluster-autoscaler-operator unmanaged=true
ClusterOperator /cluster-autoscaler unmanaged=true
Deployment openshift-cloud-controller-manager-operator/cluster-cloud-controller-manager-operator unmanaged=true
ClusterOperator /cloud-controller-manager unmanaged=true
baseline=None
enabled=["Build","Console","DeploymentConfig","ImageRegistry","Ingress","MachineAPI","OperatorLifecycleManager","marketplace","openshift-samples"]
NAME                                       VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE
authentication                             5.0.0     True        False         False      30m
…
Cluster version is 5.0.0

warning: Cannot display available updates:
  Reason: NoChannel
  Message: The update channel has not been configured.
```

Override satırları ve `baseline` değeri `crc-org/snc` deposundaki dosyalardan türetildi (`release-5.0`; 4.22'de aynı). `enabled` listesi kurulum sırasında CVO'nun kendiliğinden eklediği yeteneklerle uzayabilir; sırası ve tam içeriği gözlenmeli. `oc adm upgrade` çıktısı tamamen **örnektir**.

**Doğrulama:** `notes.md`'ye: override listesinde hangi bileşenler var? Hangi yetenekler açık? `oc get co` listesinde `monitoring` satırı var mı, durumu ne? Gerçek bir cluster'da olup burada olmayan bir ClusterOperator'ın nedeni override mı, yetenek mi? `oc adm upgrade` ne diyor?

### Adım 5 — Platform türü ve Machine API

```bash
oc get infrastructure cluster -o jsonpath='{"platform="}{.status.platformStatus.type}{"\ncontrolPlaneTopology="}{.status.controlPlaneTopology}{"\ninfrastructureTopology="}{.status.infrastructureTopology}{"\napiServerInternalURI="}{.status.apiServerInternalURI}{"\n"}'
oc get machinesets -A
oc get machines -A
```

**Açıklama:**

- `infrastructure cluster`: Cluster'ın hangi platform türüyle kurulduğunu (README 5.4) ve topolojisini tutan cluster kapsamlı nesne. `platformStatus.type` OpenShift Local'da `None`'dır: bundle `platform: none` ile, tek node'da kendi üzerinde bootstrap (`bootstrapInPlace`) yapılarak üretilir (`crc-org/snc` `install-config.yaml`); installer altyapıyla bütünleşmemiştir. Tek node'lu kurulumda `controlPlaneTopology` ve `infrastructureTopology` `SingleReplica`'dır.
- `oc get machinesets -A`, `oc get machines -A`: Machine API nesneleri. IPI cluster'larında (ör. AWS, M17) worker'lar `MachineSet`'lerle oluşturulur ve ölçeklenir. Bundle'da `MachineAPI` yeteneği açıktır, yani bu kaynak türleri vardır; ama `platform: none`'da Machine API'nin oluşturabileceği makine yoktur; "No resources found" beklenir.

**Örnek çıktı:**

```text
platform=None
controlPlaneTopology=SingleReplica
infrastructureTopology=SingleReplica
apiServerInternalURI=https://api-int.crc.testing:6443
No resources found
No resources found
```

İlk dört satırın değerleri bundle yapılandırmasından türetildi (teknik inceleme, 2026-12-08); Machine API satırları gözlenmeli.

**Doğrulama:** Kanıt tablosunun "Node ekleme" satırı için kanıtınız hazır.

### Adım 6 — Node işletim sistemi ve sanallaştırma bayrağı

```bash
oc debug node/"$NODE" -- chroot /host sh -c 'grep -E "^(NAME|VERSION|RHEL_VERSION)=" /etc/os-release; grep -cwE "vmx|svm" /proc/cpuinfo'
```

**Açıklama:**

- `/etc/os-release`: Node'un RHCOS sürümü ve taban RHEL sürümü. 5.0.0 cluster'ında RHCOS 10.2, 4.22.14 cluster'ında RHCOS 9.8 beklenir (README 5.7; OpenShift Local bundle'ı için **doğrulanmalı**).
- `grep -cwE "vmx|svm" /proc/cpuinfo`: CRC VM'inin (L2) işlemcilerinde donanım sanallaştırma bayrağı olan çekirdek sayısı. Çıktı ne olursa olsun, OpenShift Virtualization'ı bu ortamda çalıştırmak üç kat iç içe sanallaştırmadır ve **desteklenmez** (README 7, M05 5.4). Sayı, bayrağın L2'ye geçip geçmediğini gösterir (gözleminizi not edin).
- `sh -c '…'`: İki komutu tek `oc debug` çağrısında çalıştırır; her `oc debug` yeni bir Pod açar.

**Örnek çıktı:**

```text
NAME="Red Hat Enterprise Linux CoreOS"
VERSION="10.2.… (…)"
RHEL_VERSION=10.2
0
```

Örnektir; son satırın değeri özellikle doğrulanmalı.

### Adım 7 — Kanıt tablosu: "OpenShift Local neyi yapamaz?"

Aşağıdaki tabloyu `~/m16/lab-16-05/evidence-table.md` dosyasına kopyalayın ve **her satırı kendi gözleminizle** doldurun. "Kanıt" sütununa komutu ve çıktının ilgili kısmını (bir satır) yazın. Bir satırı kanıtlayamıyorsanız "kanıtlanamadı" yazın ve neden olduğunu not edin; bu da geçerli bir sonuçtur.

| # | Yetenek | Gerçek HA cluster'da | OpenShift Local'da | Kanıt (komut → çıktı) | Resmî dayanak |
|---|---|---|---|---|---|
| 1 | Yüksek erişilebilirlik | 3 control plane, etcd 3 üye | | Adım 1, 3 | README 3.1, 5.5 |
| 2 | Node ekleme / Machine API | `MachineSet` ölçekleme (IPI) veya day-2 ekleme | | Adım 5 | README 5.4 |
| 3 | Sürüm yükseltme | `oc adm upgrade` ile desteklenir | | Adım 4 | README 5.8, `crc.dev` yükseltme prosedürü |
| 4 | Bütün platform bileşenleri yönetiliyor | Override yok | | Adım 4 | README 5.13 |
| 5 | Cluster izleme | Açık | | Adım 4 (`oc get co monitoring`) | `versions.yaml` (`cluster_monitoring.default: disabled`) |
| 6 | Gerçek DNS ve joker `*.apps` | Joker DNS kaydı + yük dengeleyici | | LAB-16-04 Adım 4 | README 5.10 |
| 7 | Uzaktan erişim | Kurumsal ağdan doğrudan | | LAB-16-04 Adım 4; ENV-01 G | ENV-01 Mimari |
| 8 | OpenShift Virtualization | Bare metal üzerinde desteklenir | | Adım 6 | README 7, M05 5.4 |
| 9 | Üretim desteği | Abonelikle desteklenir | | — (belge) | README 5.8, 7 |
| 10 | Sertifika yaşam döngüsü | Cluster sertifikaları otomatik döner | | `crc start` günlüğü (LAB-16-04 challenge 1) | README 5.12 |

**Açıklama:** Bu tablo, LAB-16-01'deki gibi bir **karar belgesidir**: "OpenShift Local'da çalıştı" ile "üretimde çalışır" arasındaki farkı somutlaştırır. Gözlemlerinizden biri tablodaki "beklenen"le çelişiyorsa (ör. Machine API nesneleri çıktı), materyal yanlış olabilir; sonucu `field-notes.md`'ye yazın.

### İsteğe bağlı — Cluster özetini betikle doğrulayın

Adım 1–7'yi elle tamamladıktan sonra, kurs reposundaki salt okunur inceleme betiğinin yalnızca cluster bölümünü çalıştırarak `ClusterVersion`, `ClusterOperator`, node, `Infrastructure` ve etcd özetini tek raporda görebilirsiniz:

```bash
REPO=~/openshift
bash "$REPO/scripts/m16/crc-inspect.sh" --section cluster
```

**Açıklama:** `--section cluster` yalnızca cluster kontrollerini çalıştırır; `oc debug` veya `oc rsh` çalıştırmaz, salt okunurdur (`STATICALLY_VALIDATED`, `scripts/README.md`). Mevcut `oc login` oturumunuz yerine `~/.crc/machines/crc/kubeconfig` (`system:admin`) ile çalıştırmak için `--crc-kubeconfig` ekleyebilirsiniz.

## Sonuç Doğrulaması

- [ ] `notes.md`: statik Pod dosyaları, etcd üye sayısı ve quorum yanıtları, override listesi, `oc adm upgrade` gözlemi.
- [ ] `evidence-table.md`: 10 satırın her biri bir kanıta veya "kanıtlanamadı + neden" notuna sahip.
- [ ] Tabloda sır yok (token, parola, IP adresi yerine yer tutucu).

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `Error from server (Forbidden)` | `developer` ile girilmiş | `oc login -u kubeadmin …` |
| `oc debug node/` boş node adıyla hata veriyor | `NODE` değişkeni yeni terminalde kayboldu | Ön kontroldeki `NODE=$(…)` satırını tekrar çalıştırın |
| `oc debug` uzun süre `Starting pod` bekliyor | Araç image'ı ilk kez çekiliyor veya node bellek baskısında | Bekleyin; `oc get events -A --sort-by=.lastTimestamp \| tail` |
| `oc rsh … -c etcdctl`: `container etcdctl not found` | Container adı farklı | `oc get pod "$ETCD_POD" -n openshift-etcd -o jsonpath='{.spec.containers[*].name}'` ile adlara bakın |
| `ETCD_POD` boş | `k8s-app=etcd` etiketi eşleşmedi (yanlış namespace veya etcd Pod'u yeniden başlıyor) | `oc get pods -n openshift-etcd --show-labels`; Pod adını elle yazın |
| `jsonpath` çıktısı tek satırda birleşik | `{"\n"}` yazılmadı | Örnek komutlardaki `{"\n"}` parçalarını koruyun |

## Temizlik

Bu lab kalıcı nesne oluşturmaz. `oc debug` Pod'larının ve geçici namespace'lerinin silindiğini doğrulayın:

```bash
oc get namespaces | grep -i debug || echo "no debug namespaces left"
oc get pods -A | grep -- '-debug' || echo "no debug pods left"
```

**Açıklama:** `oc debug node` her çalıştırmada `openshift-debug-<rastgele>` adlı geçici bir namespace oluşturur ve iş bitince siler. `grep` bir şey bulamazsa `||` sonrasındaki ileti yazılır. Bir debug namespace'i `Terminating` durumunda kaldıysa birkaç saniye bekleyip tekrar bakın.

Oturumu kapatacaksanız `crc stop` ve GCP VM'ini durdurun (ENV-01 H.2).

## Challenge

1. **İki node'lu topolojiler:** Quorum tablosunu kullanarak "iki node + arbiter" ve "iki node + fencing" topolojilerinin etcd çoğunluğunu nasıl sağladığını kendi cümlelerinizle açıklayın. Arbiter neden iş yükü çalıştırmaz?
2. **En yavaş Operator:** `oc get co -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.status.conditions[?(@.type=="Available")].lastTransitionTime}{"\n"}{end}' | sort -k2` ile Operator'ların en son ne zaman `Available` olduğunu sıralayın. `crc start`'tan sonra en son hazır olan hangisi? Bu, README 5.2'deki "kurulumun ikinci yarısı CVO'nun işidir" cümlesiyle nasıl ilişkili?
3. **4.22 ↔ 5.0:** Diğer sürümde de çalıştıysanız (LAB-16-03 Adım 7) Adım 1, 4 ve 6'yı orada da tekrarlayın: `OS-IMAGE`, Kubernetes sürümü, ClusterOperator sayısı ve RHCOS taban sürümü nasıl değişiyor? Bulgularınızı README 5.7'deki tabloyla karşılaştırın.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–3 ~19 dk, Adım 4–6 ~15 dk, kanıt tablosu ~8 dk. Kanıt tablosunu sınıfta ikili çalışmayla doldurtun; bir ikili 5.0, diğeri 4.22 cluster'ındaysa Challenge 3 kendiliğinden tartışmaya dönüşür.
- **Canlı demo:** Adım 2'deki statik Pod ↔ mirror Pod ilişkisini gösterin: "`oc delete pod kube-apiserver-crc -n openshift-kube-apiserver` yazsaydık ne olurdu?" sorusunu sorun; **komutu çalıştırmayın**. Yanıt: kubelet manifest dosyasından Pod'u yeniden oluşturur; ama API sunucusu birkaç saniye yanıt vermeyebilir ve tek node'da bu bir kesintidir.
- **Vurgulanacak noktalar:** (1) Üç rol tek node'da. (2) Statik Pod'lar kubelet'in elindedir. (3) 1 etcd üyesi = HA yok; 2 üye de çözüm değildir. (4) Override'lar OpenShift Local'ın bir "kısaltması"dır; üretimde desteklenmez. (5) `platform=None` → Machine API yok.
- **Takılma noktaları:** `NODE` ve `ETCD_POD` değişkenleri; `jsonpath` tırnakları; `oc debug`'ın ilk çalıştırmadaki bekleyişi; öğrencilerin `oc debug` içinde node'da değişiklik yapma isteği (engelleyin).
- **Sınıf ortamı:** Her öğrenci kendi instance'ında cluster-admin'dir; paylaşımlı cluster kullanılmaz. Kanıt tablolarında IP adreslerinin yer tutucuyla değiştirildiğini kontrol edin.
- Model kanıt tablosu: `instructor/challenge-solutions.md`. Zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (hedef: `ENV-01 (GCP VM)`, OpenShift Local 2.65.0 / 5.0.0 ve 2.64.0 / 4.22.14) |
| Kanıt | — (`evidence/LAB-16-05/` henüz yok) |
| Statik kontrol | Komutlar ve `jsonpath` alanları (`infrastructure.status.platformStatus.type`, `controlPlaneTopology`, `infrastructureTopology`, `apiServerInternalURI`, `clusterversion.spec.overrides`) OpenShift API yapısına göre yazıldı; çalıştırılmadı |
| Açık engeller | Pull secret bekleniyor. Gözlenmeli (VM provası): node adı ve lekeleri; statik Pod dosya adları; `monitoring` ClusterOperator'ının durumu; `oc adm upgrade` çıktısı; Machine API nesnelerinin yokluğu; node `os-release` değerleri; L2'de `vmx` bayrağı; `enabledCapabilities`'in tam listesi. Teknik incelemede kaynaktan çözülenler (2026-12-08): etcd etiketleri (`app=etcd`, `k8s-app=etcd`) ve `etcdctl` container'ı; 8 girdilik override listesi; `baselineCapabilitySet: None`; `platformStatus.type=None` ve tek node topolojisi; `oc debug` namespace adı ve çıktı biçimi |

## Kaynaklar

- Statik Pod'lar ve kubelet: <https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/> — 2026-12-08
- etcd ve çoğunluk: <https://etcd.io/docs/v3.5/faq/> ("What is failure tolerance?") — 2026-12-08
- Bootstrap akışı ve CVO: `openshift-docs` `enterprise-5.0` → `modules/installation-process-details.adoc` — 2026-12-08
- Topolojiler (arbiter, TNF): `modules/understanding-agent-install.adoc`, `modules/rn-ocp-release-notes-technology-preview.adoc` — 2026-12-08
- OpenShift Local izleme varsayılanı, yükseltme yolu: `versions.yaml` → `openshift_local` — 2026-12-07
- Kurs ortamı: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md)
