# I06 — Node İçi: RHCOS, CRI-O ve crictl

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc` (kubeadmin), `oc debug node`, `crictl` | API (6443) |

## Amaç

- `oc debug node` ile node'a girmek ve RHCOS'un değişmez (image tabanlı) yapısını görmek.
- kubelet ve CRI-O'nun Pod değil, node servisi olduğunu doğrulamak.
- `crictl` ile bir Pod'un container'ını ve node'daki sürecini bulmak.

## Ön Koşullar

- I04 ve I05 tamamlanmış olmalı.
- Küme yöneticisi (kubeadmin) yetkisi gerekir; lab yalnızca OpenShift Local'da yapılır. Developer Sandbox'ta yönetici yetkisi yoktur.
- Node'da yalnızca okuma komutları çalıştırın; hiçbir dosyayı ve servisi değiştirmeyin. OpenShift'te node'u Machine Config Operator yönetir, elle yapılan değişiklik kalıcı olmaz ve node'u bozabilir.

## Mimari ve Çalışma Modeli

`oc debug node/crc` node üzerinde ayrıcalıklı, geçici bir Pod açar. Node'un dosya sistemi bu Pod'da `/host` altına bağlıdır; `chroot /host` ile node'un kendi araçlarını kullanırsınız. Oturumdan çıkınca Pod silinir. Node'da kubelet ve CRI-O systemd servisi olarak çalışır; kubelet API'den Pod'ları öğrenir, CRI-O'ya container başlattırır.

```mermaid
flowchart LR
    U["oc debug node/crc"] --> D["debug Pod<br/>(node'da, ayrıcalıklı)"]
    D -->|"chroot /host"| H["RHCOS dosya sistemi"]
    subgraph N["node crc"]
        H
        K["kubelet<br/>(systemd)"] --> R["CRI-O<br/>(systemd)"] --> C["container süreçleri"]
    end
```

## Adım Adım Uygulama Rehberi

### 1. Yönetici Girişi ve Hedef Container

```bash
cd ~/openshift/intermediate/lab-i06-inside-the-node
```

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

Parolayı `crc console --credentials` ile öğrenin (I04).

```bash
oc get nodes
```

Node adı `crc`. Farklıysa aşağıdaki `node/crc` yerine kendi node adınızı yazın.

Node'da arayacağınız container Web Console'unki olsun:

```bash
oc get pods -n openshift-console -l app=console -o wide
```

```bash
oc get pods -n openshift-console -l app=console -o jsonpath='{.items[0].status.containerStatuses[0].containerID}{"\n"}'
```

Beklenen:

```text
cri-o://8915c69bed201866d405646d9caab70b71dd9916922dfce6ad0f71ee3515db16
```

İlk 13 karakteri (`8915c69bed201`) not edin; node'da bu kimliği arayacaksınız.

### 2. Node'a Girmek

```bash
oc debug node/crc
```

Beklenen:

```text
Starting pod/crc-debug-qb4ss ...
To use host binaries, run `chroot /host`. Instead, if you need to access host namespaces, run `nsenter -a -t 1`.
...
sh-5.2#
```

Komut istemi `sh-5.2#` olur: artık debug Pod'unun içindesiniz. Aşağıdaki komutları bu kabukta çalıştırın.

```bash
chroot /host
```

Kök dizin node'un dosya sistemi oldu.

### 3. RHCOS

```bash
grep -E '^(NAME|VERSION|VERSION_ID|OPENSHIFT_VERSION)=' /etc/os-release
```

Beklenen:

```text
NAME="Red Hat Enterprise Linux CoreOS"
VERSION="10.2.20261027-0 (Coughlan)"
VERSION_ID="10.2"
OPENSHIFT_VERSION="5.0"
```

RHCOS 10.2, RHEL 10.2 tabanlıdır. RHEL'deki `RHEL_VERSION` satırı bu dosyada yoktur; tabanı `VERSION_ID` gösterir.

```bash
rpm-ostree status
```

Beklenen (kısaltılmış):

```text
State: idle
Deployments:
* ostree-unverified-registry:quay.io/openshift-release-dev/ocp-v5.0-art-dev@sha256:5478...
                  Version: 10.2.20261027-0 (2026-10-28T01:25:35Z)
          LayeredPackages: 9pfs cloud-init gvisor-tap-vsock-gvforwarder hyperv-daemons
```

İşletim sistemi tek tek paketlerle değil, bir container image'ı olarak kurulur ve güncellenir. `*` çalışan sürümdür. `LayeredPackages` OpenShift Local'ın eklediği paketlerdir; gerçek bir kümede bu satır olmaz.

Control plane'in statik Pod dosyaları (I04):

```bash
ls /etc/kubernetes/manifests
```

`etcd-pod.yaml`, `kube-apiserver-pod.yaml`, `kube-controller-manager-pod.yaml`, `kube-scheduler-pod.yaml`: kubelet bu dosyalardan Pod başlatır.

### 4. kubelet ve CRI-O

```bash
systemctl is-active kubelet crio
```

İki satır `active`: İkisi de Pod değil, node'un systemd servisidir. Bu yüzden `oc get pods -A` listesinde görünmezler.

```bash
crictl version
```

`RuntimeName: cri-o` ve `RuntimeVersion: 1.36.6-...`: `crictl`, kubelet'in kullandığı arayüz (CRI) üzerinden CRI-O'ya doğrudan sorar.

### 5. Container'ı Bulmak

```bash
crictl pods --namespace '^openshift-console$'
```

Beklenen:

```text
POD ID              CREATED             STATE               NAME                        NAMESPACE           ATTEMPT             RUNTIME
a11a4d7e0f321       4 hours ago         Ready               console-7bbfc495bb-qlqnq    openshift-console   0                   (default)
6cd7a6124751d       6 hours ago         Ready               downloads-788cf488b-zzw2q   openshift-console   0                   (default)
```

`crictl` filtreleri düzenli ifadedir (regex). `^` ve `$` olmadan `openshift-console` yazsaydınız `openshift-console-operator` namespace'i de listelenirdi.

```bash
crictl ps --namespace '^openshift-console$' --name '^console$'
```

Beklenen (kısaltılmış):

```text
CONTAINER           IMAGE          CREATED         STATE     NAME      ATTEMPT   POD ID          POD                        NAMESPACE
8915c69bed201       8ea3631a1c15   4 hours ago     Running   console   0         a11a4d7e0f321   console-7bbfc495bb-qlqnq   openshift-console
```

`CONTAINER` sütunu 1. adımda not ettiğiniz kimlikle aynıdır: `oc` ile gördüğünüz container budur. `--name console` yazsaydınız `console-operator` ve `networking-console-plugin` da eşleşirdi.

Container'ın kimliğini bir değişkene alın:

```bash
CID=$(crictl ps -q --namespace '^openshift-console$' --name '^console$')
echo "$CID"
```

```bash
PID=$(crictl inspect --output go-template --template '{{.info.pid}}' "$CID")
echo "$PID"
```

`crictl inspect` container'ın ayrıntılarını verir; şablon yalnızca node'daki süreç numarasını (PID) seçer.

```bash
ps -o pid,user,args -p "$PID"
```

Beklenen:

```text
    PID USER     COMMAND
  59108 1000410+ /opt/bridge/bin/bridge --public-dir=/opt/bridge/static --config=/var/console-config/console-config.yaml ...
```

Container, node'da sıradan bir süreçtir. `USER` sütunundaki yüksek sayı, SCC'nin projeye ayırdığı kullanıcı kimliğidir (I05): süreç node'da root değildir.

### 6. Oturumu Kapatmak

```bash
exit
```

`chroot` kabuğundan çıkar.

```bash
exit
```

`Removing debug pod ...` yazar: debug Pod'u silinir.

Node loglarını node'a girmeden de okuyabilirsiniz:

```bash
oc adm node-logs crc -u kubelet --tail=5
```

kubelet servisinin son beş log satırı. Satırlarda az önce kapattığınız `crc-debug-...` Pod'unun `SyncLoop DELETE` ve `SyncLoop REMOVE` kayıtlarını görürsünüz. `-u crio` ile CRI-O loglarını okursunuz.

### 7. Aynısı Web Console'da

Console'a `kubeadmin` ile girip **Compute → Nodes → crc**'yi açın, **Details** sekmesine geçin:

![Node ayrıntıları](images/01-console-node-details.png)

1. **OS image**: 3. adımda `/etc/os-release`'te okuduğunuz RHCOS 10.2.
2. **Container runtime** `cri-o://1.36.6-...` ve **Kubelet version** `v1.36.5`: 4. adımdaki `crictl version` ve `oc get nodes` çıktısındaki `VERSION` sütunu.
3. **Labels**: `node-role.kubernetes.io/master`, `worker` ve `control-plane` etiketleri. `oc get nodes` çıktısındaki `ROLES` sütunu bu etiketlerden gelir (I04).

**Terminal** sekmesi `oc debug node/crc`'nin Console karşılığıdır:

![Node terminali](images/02-console-node-terminal.png)

1. Sekme açılınca `openshift-debug-xxxxx` adlı geçici bir namespace'te `crc-debug` Pod'u başlar ve kabuğu açılır.
2. Aynı ipucu: node'un komutları için `chroot /host`.
3. Aynı komutlar (3. ve 4. adım) burada da aynı sonucu verir.

Sekmeden ayrılınca debug Pod'u ve namespace'i silinir. Sayfa "Leave site?" diye sorarsa onaylayın.

### 8. Kendiniz Deneyin

Bu görevlerde de node'da yalnızca okuma komutları çalıştırın.

1. `openshift-etcd` namespace'indeki `etcd` container'ını `crictl` ile bulun (`--namespace '^openshift-etcd$' --name '^etcd$'`). Node'daki PID'sini ve `USER` sütununu console container'ıyla karşılaştırın. Fark varsa nedenini statik Pod ve SCC bilgisiyle açıklayın.
2. `oc debug node/crc` oturumu açıkken ikinci bir terminalde debug Pod'unun adını ve namespace'ini bulun (`oc get pods -A`). Node'da bu Pod'un container'ını `crictl` ile bulup süreç kullanıcısına bakın. Console container'ından neden farklı?
3. Console Pod'unun `imageID` alanını `oc` ile okuyun (`.status.containerStatuses[0].imageID`). Node'da `crictl images --digests` listesinde aynı özeti (digest) bulun. Pod'daki `image` alanı ile `imageID` neden aynı olmak zorunda değil?

## Temizlik

Lab node'da ve kümede hiçbir şey değiştirmedi. `oc debug node` Pod'u etkin projede ya da `openshift-debug-` ile başlayan geçici bir namespace'te açar ve çıkışta siler. İkisinin de kalmadığını doğrulayın:

```bash
oc get pods -A | grep -- '-debug-' || echo "no debug pods left"
```

```bash
oc get namespaces | grep openshift-debug || echo "no debug namespaces left"
```
