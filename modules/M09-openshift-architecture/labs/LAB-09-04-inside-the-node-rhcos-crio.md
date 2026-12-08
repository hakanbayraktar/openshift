# LAB-09-04 — Node'un İçi: kubelet, CRI-O, RHCOS, MCO İzleri

Bu labda OpenShift Local'ın tek node'unun içine **salt okunur** bakarsınız: işletim sisteminin değişmez yapısını (`rpm-ostree`, salt okunur `/usr`), kubelet ve CRI-O'nun birer systemd servisi olduğunu, bir Pod'un node üzerindeki sandbox ve container kimliklerini, OCI runtime'ı ve cgroup sürümünü, son olarak da node'un hangi rendered `MachineConfig`'te olduğunu MCO'nun node'a yazdığı annotation'lardan okursunuz. Her node komutu `oc debug node/… -- chroot /host …` biçiminde **tek seferlik** verilir; node'da etkileşimli kabuk açmazsınız.

| | |
|---|---|
| **Modül** | M09 — OpenShift Mimarisi |
| **Seviye** | Seviye 2 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` |
| **Gerekli yetki** | **cluster-admin** (`kubeadmin`); node'da yalnızca okuma. `oc debug node` ayrıcalıklı bir Pod açar ve cluster-admin ister; Developer Sandbox'ta (`ENV-00`) yapılamaz |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı. Paylaşımlı cluster'da sınıfça `oc debug node` yapılmaz |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu lab henüz gerçek bir cluster'da çalıştırılmadı. Bütün çıktılar **örnektir**. `rpm-ostree status` çıktısının RHCOS 10'daki biçimi, `findmnt` ile `/usr`'yi içeren dosya sisteminin görünümü (OpenShift Local'da composefs/`transient-ro` ayarı nedeniyle standart RHCOS'tan farklı olabilir; Adım 1), Ignition sonuç dosyasının varlığı ve OpenShift Local'daki MCP durumu ilk provada doğrulanacaktır.

> **Uyarı — Yalnızca bakın:** `oc debug node` node'un kök dosya sistemine **yazma** yetkisiyle bağlanır. Bu labdaki hiçbir komut node'da bir şey değiştirmez; listede olmayan bir komut çalıştırmayın. Node'da dosya düzenlemek, paket kurmak, servis yeniden başlatmak OpenShift Local'ın tek node'unu, yani bütün cluster'ı bozabilir ve gerçek bir cluster'da desteklenmez (README 5.11, bölüm 7).

## Amaç

Bu lab sonunda:

- RHCOS'un sürümünü ve değişmez yapısını komut çıktısıyla **gösterebileceksiniz** (H6, H9).
- kubelet ve CRI-O'nun systemd servisleri olduğunu, Pod olmadığını **kanıtlayabileceksiniz** (H6).
- Bir Pod'un sandbox ve container kimliklerini `oc` ile `crictl` arasında **eşleştirebilecek**, OCI runtime'ı ve cgroup sürümünü **belirleyebileceksiniz** (H6).
- Node'un `currentConfig` annotation'ını havuzun rendered config'iyle **karşılaştırabileceksiniz** (H7).

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Ön kontrol ~2 dk · Adım 1 ~5 dk · Adım 2 ~5 dk · Adım 3 ~7 dk · Adım 4 ~4 dk · Adım 5 ~7 dk · Adım 6 ~3 dk (isteğe bağlı) · notlar ~2 dk
- **Bekleme:** Her `oc debug node` çağrısı yeni bir Pod açar (birkaç saniye); ilk çağrıda araç image'ı çekilebilir (ölçülmedi).
- Süreler tahminidir.

## Ön Koşullar

- [ ] Ders notunun 5.10–5.12 bölümleri okundu.
- [ ] LAB-09-02 Bölüm C yapıldı (`crictl` ile ilk karşılaşma) — önerilir.
- [ ] OpenShift Local çalışıyor; `kubeadmin` ile giriş yapabiliyorsunuz.

**Ön kontrol:**

```bash
mkdir -p ~/m09/lab-09-04
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
oc whoami
NODE=$(oc get nodes -o jsonpath='{.items[0].metadata.name}')
echo "$NODE"
```

**Açıklama:** `NODE` değişkenini her yeni terminalde tekrar oluşturun; bütün `oc debug` komutları onu kullanır.

**Örnek çıktı:**

```text
kube:admin
crc
```

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 (RHCOS 10.2) veya 4.22.14 (RHCOS 9.8) | DOCUMENTED | Deneysel — desteklenmiyor. Tek node aynı anda control plane ve worker'dır; MCP üyeliği gerçek cluster'dan farklı olabilir (Adım 5) |
| `ENV-01 (yerel)` | DOCUMENTED | Aynı |
| `ENV-00` Developer Sandbox | NOT_APPLICABLE | cluster-admin yok; node'a erişilemez |

## Senaryo

Bir RHEL yöneticisi ekibe katıldı ve soruyor: "Bu node'lara SSH ile girip `dnf update` yapamıyor muyuz? kubelet nerede, hangi container motoru var, `docker ps` neden çalışmıyor?" Ona node'un bir sunucu değil, bir **cihaz** gibi yönetildiğini kanıtlarla göstereceksiniz. Bulgularınızı `~/m09/lab-09-04/notes.md` dosyasına yazacaksınız.

```mermaid
flowchart TB
    subgraph NODE["Node (RHCOS)"]
        OS["rpm-ostree · /usr salt okunur"]
        KL["kubelet (systemd)"] -->|CRI| CRIO["CRI-O (systemd)"]
        CRIO --> SB["Pod sandbox"] --> CT["container (crun)"]
        MCD["MCD → annotation'lar"]
    end
```

## Adımlar

### Adım 1 — İşletim sistemi: RHCOS ve değişmezlik

```bash
oc debug node/"$NODE" -- chroot /host sh -c 'grep -E "^(NAME|VERSION|RHEL_VERSION|OSTREE_VERSION)=" /etc/os-release; echo ---; rpm-ostree status; echo ---; findmnt -T /usr -no TARGET,FSTYPE,OPTIONS'
```

**Açıklama:**

- `oc debug node/"$NODE" -- chroot /host sh -c '…'`: Node'da geçici bir hata ayıklama Pod'u açar, node'un dosya sistemine geçer (`chroot /host`) ve tırnak içindeki komutları **bir kez** çalıştırıp Pod'u siler. Birden çok komutu tek çağrıda çalıştırmak için `sh -c` kullanılır; her `oc debug` yeni bir Pod demektir.
- `/etc/os-release`: RHCOS sürümü ve taban RHEL sürümü (`RHEL_VERSION`). 5.0.0 cluster'ında RHEL 10.2, 4.22.14 cluster'ında RHEL 9.8 tabanı beklenir (README 3.2). LAB-16-05 aynı dosyaya "OpenShift Local'ın tabanı ne?" diye bakmıştı; burada soru "işletim sistemi nasıl güncellenir?"dir.
- `rpm-ostree status`: İşletim sisteminin **dağıtımlarını** (deployment) listeler. `●` işaretli satır şu an açık olan dağıtımdır; önceki dağıtım varsa altında durur ve tek adımda geri dönülebilir. Paketler tek tek değil, bütün bir image olarak gelir.
- `findmnt -T /usr -no TARGET,FSTYPE,OPTIONS`: `/usr`'yi **içeren** dosya sistemini bulur ve bağlama noktasını, dosya sistemi türünü ve bağlama seçeneklerini yazar. `-T` (`--target`) sayesinde `/usr` ayrı bir bağlama noktası olsa da olmasa da komut bir satır döndürür; `-n` başlığı kaldırır, `-o` sütunları seçer. Seçeneklerde `ro` (read-only) görmek, `/usr`'nin salt okunur bağlandığını gösterir.

**Örnek çıktı:**

```text
Temporary namespace openshift-debug-xxxxx is created for debugging node...
Starting pod/crc-debug-xxxxx, command was: chroot /host sh -c …
To use host binaries, run `chroot /host`. Instead, if you need to access host namespaces, run `nsenter -a -t 1`.
NAME="Red Hat Enterprise Linux CoreOS"
VERSION="10.2.… (…)"
RHEL_VERSION=10.2
OSTREE_VERSION='10.2.…'
---
State: idle
Deployments:
● ostree-unverified-registry:quay.io/openshift-release-dev/ocp-v4.0-art-dev@sha256:…
                   Digest: sha256:…
                  Version: 10.2.… (2026-…)
---
/      …        …

Removing debug pod ...
Temporary namespace openshift-debug-xxxxx was removed.
```

Bütün değerler örnektir; `OSTREE_VERSION` satırı, `rpm-ostree status` çıktısının biçimi (image tabanlı dağıtım gösterimi) ve `findmnt` satırı (bağlama noktası, dosya sistemi türü, seçenekler) RHCOS 9.8 ve 10.2'de **doğrulanmalı**. `Temporary namespace …`, `Starting pod/…`, `To use host binaries…` ve `Removing debug pod ...` satırları node'un değil `oc`'nin kendi iletileridir (stderr); `Temporary namespace …` satırları yalnızca etkin projede Pod Security `enforce=privileged` etiketi yoksa görünür. Sonraki adımların örnek çıktılarında bu `oc` satırları kısaltılmıştır.

> **Not — OpenShift Local'da farklı:** OpenShift Local bundle'ı node'a `99-enable-transient-ro` adlı bir `MachineConfig` uygular: bir kez `rpm-ostree usroverlay` çalıştırır, composefs'i zorunlu kılar (`prepare-root.conf`'ta `enabled = maybe` → `yes`) ve kök dosya sistemini `transient-ro` kipine alır (`crc-org/snc` deposu, `release-4.22` ve `release-5.0`). composefs açıkken `/usr` ayrı bir bağlama noktası değildir; `findmnt /usr` (`-T` olmadan) bu yüzden boş dönebilir, `-T` ise `/usr`'yi içeren kök bağlamayı gösterir. Bu yüzden seçeneklerde standart RHCOS'taki görünümü (`ro`) bulamayabilirsiniz; ne gördüyseniz not edin. Bu ayar OpenShift Local'ın kök dosya sistemini standart RHCOS'tan ayırır ve üretimde desteklenen bir yapılandırma değildir. Ayarı API'den görmek için:
>
> ```bash
> oc get mc 99-enable-transient-ro
> ```
>
> Nesne yoksa (`NotFound`) bundle'ınız bu ayarı kullanmıyordur; gözleminizi not edin.

**Doğrulama:** `notes.md`'ye RHCOS sürümünü, taban RHEL sürümünü, dağıtım sayısını ve `findmnt` satırını (`/usr`'yi içeren bağlama noktası, `ro` var mı?) yazın. Bu çıktılar RHEL yöneticisinin "`dnf update` yapalım" önerisine nasıl yanıt veriyor?

### Adım 2 — kubelet ve CRI-O: servis mi, Pod mu?

```bash
oc get pods -A 2>/dev/null | grep -iE 'kubelet|crio' || echo "no kubelet or crio pods"
oc debug node/"$NODE" -- chroot /host sh -c 'systemctl is-active kubelet crio; systemctl status kubelet --no-pager | head -4'
oc adm node-logs "$NODE" -u kubelet --tail=5
oc adm node-logs "$NODE" -u crio --tail=5
```

**Açıklama:**

- İlk komut bütün namespace'lerde adı `kubelet` veya `crio` içeren bir Pod arar; bulamazsa `no kubelet or crio pods` yazar. Ad eşleşmesi kaba bir aramadır ve gerçek bir cluster'da **bir satır bulur**: `openshift-machine-config-operator` namespace'indeki `kube-rbac-proxy-crio-<node>`. Bu CRI-O değildir; Machine Config Operator'ın her control plane node'una yazdığı, CRI-O'nun metrik uç noktasını koruyan bir vekil ve bir **statik Pod**'dur (manifest'i `/etc/kubernetes/manifests/criometricsproxy.yaml`; README 5.3). Adında `crio` geçmesi onu container motoru yapmaz.
- `systemctl is-active kubelet crio`: İki servisin durumunu (`active`) yazar. Belge CRI-O ve kubelet'in host üzerinde systemd servisi olarak çalışması gerektiğini, çünkü başka container'lar çalışmadan önce onların çalışıyor olması gerektiğini söyler (README 5.2). CRI-O durum denetimi belgedeki yordamla aynıdır (`verifying-crio-status.adoc`).
- `systemctl status kubelet --no-pager | head -4`: Servisin ilk satırları: yüklü birim dosyası ve ne zamandan beri çalıştığı. `--no-pager` çıktının sayfalayıcıda takılmasını önler.
- `oc adm node-logs "$NODE" -u kubelet --tail=5`: kubelet'in journald log'unun son 5 satırını **API üzerinden** okur; `oc debug` gerekmez. `-u crio` aynısını CRI-O için yapar. API çalışıyor ama `oc debug` çalışmıyorsa node log'larına bu yolla bakarsınız.

**Örnek çıktı:**

```text
openshift-machine-config-operator   kube-rbac-proxy-crio-crc   1/1   Running   0   30d
Starting pod/crc-debug-xxxxx, command was: chroot /host sh -c …
active
active
● kubelet.service - Kubernetes Kubelet
     Loaded: loaded (/etc/systemd/system/kubelet.service; enabled; preset: …)
    Drop-In: /etc/systemd/system/kubelet.service.d
             └─…
Removing debug pod ...
crc kubenswrapper[…]: I1208 10:20:01.123456 … "SyncLoop …"
…
crc crio[…]: time="2026-…" level=info msg="…"
…
```

Log satırları örnektir. kubelet log satırlarındaki süreç adı `kubenswrapper`'dır: OpenShift'te kubelet servisi `ExecStart=/usr/local/bin/kubenswrapper` ile başlar ve journald kaydı bu adla düşer (`machine-config-operator` kaynak kodu, `kubelet.service` şablonu).

**Doğrulama:** `notes.md`'ye "kubelet bir Pod değildir, çünkü…" cümlesini kendi kanıtınızla tamamlayın. `kube-rbac-proxy-crio-<node>` satırının neden CRI-O olmadığını da bir cümleyle yazın.

### Adım 3 — Bir Pod'un node'daki karşılığı: sandbox, container, conmon

Bir platform Pod'u seçin: Web Console Pod'u. (Kendi Pod'unuzu LAB-09-02 Bölüm C'de gördünüz; burada sandbox'ın içine daha yakından bakıyoruz.)

```bash
CPOD=$(oc get pods -n openshift-console -l app=console -o jsonpath='{.items[0].metadata.name}')
echo "$CPOD"
oc get pod "$CPOD" -n openshift-console -o jsonpath='{range .status.containerStatuses[*]}{.name}{"  "}{.containerID}{"\n"}{end}'
oc debug node/"$NODE" -- chroot /host sh -c "crictl pods --namespace openshift-console --name $CPOD; echo ---; crictl ps --namespace openshift-console --name console; echo ---; CID=\$(crictl ps -q --namespace openshift-console --name console | head -1); crictl inspect --output go-template --template '{{.info.pid}} {{.info.runtimeSpec.linux.cgroupsPath}}' \$CID"
```

**Açıklama:**

- `CPOD=$(…)`: `openshift-console` namespace'indeki ilk console Pod'unun adı. `app=console` etiketi console Operator'ının Deployment şablonundandır (`console-operator` kaynak kodu); boş gelirse `oc get pods -n openshift-console --show-labels` ile etiketlere bakın.
- `{.status.containerStatuses[*]}`: API'nin gözünden container adları ve `cri-o://…` kimlikleri.
- Node komutu (dış tırnaklar çift tırnak; `$CPOD` sizin terminalinizde açılır, `\$CID` ve `\$(…)` ise node'da):
  - `crictl pods --namespace … --name $CPOD`: Bu Pod'un **sandbox**'ı. `POD ID` sütunu sandbox kimliğidir.
  - `crictl ps --namespace openshift-console --name console`: Adı `console` içeren container'lar; `POD ID` sütunu yukarıdaki sandbox'a işaret eder.
  - `crictl ps -q …`: Yalnızca container kimliklerini yazar (`-q`, quiet); `head -1` ilkini alır.
  - `crictl inspect --output go-template --template '{{.info.pid}} {{.info.runtimeSpec.linux.cgroupsPath}}'`: Container'ın ayrıntılarından yalnızca ana süreç kimliğini (PID) ve cgroup yolunu yazar. Bu PID, container'ın node'daki gerçek bir Linux süreci olduğunun kanıtıdır (M03). `info.pid` ve `info.runtimeSpec.linux.cgroupsPath` alan yolları CRI-O 1.35 ve 1.36'nın `inspect` çıktısında bulunur (`cri-o` kaynak kodu); hata alırsanız `crictl inspect \$CID | head -40` ile çıktının yapısına bakın.

**Örnek çıktı:**

```text
console-7d9f8b6c5d-abcde
console  cri-o://4c3b2a1f0e9d8c7b6a5f4e3d2c1b0a9f8e7d6c5b4a3f2e1d0c9b8a7f6e5d4c3b
Starting pod/crc-debug-xxxxx, command was: chroot /host sh -c …
POD ID          CREATED       STATE   NAME                       NAMESPACE           ATTEMPT   RUNTIME
9f8e7d6c5b4a3   30 days ago   Ready   console-7d9f8b6c5d-abcde   openshift-console   0         (default)
---
CONTAINER       IMAGE      CREATED       STATE     NAME      ATTEMPT   POD ID          POD                        NAMESPACE
4c3b2a1f0e9d8   …          30 days ago   Running   console   0         9f8e7d6c5b4a3   console-7d9f8b6c5d-abcde   openshift-console
---
123456 kubepods-burstable-pod….slice:crio:4c3b2a1f0e9d…

Removing debug pod ...
```

Bütün değerler örnektir.

**Doğrulama:** `notes.md`'ye şu eşlemeyi yazın: `oc`'deki `containerID`'nin ilk 13 karakteri = `crictl ps` `CONTAINER` = ?; sandbox kimliği = ?; container'ın node'daki PID'i = ?. "`crictl pods` satırı neden bir container değildir?" sorusunu README 5.10'daki notla yanıtlayın.

### Adım 4 — OCI runtime ve cgroup sürümü

```bash
oc debug node/"$NODE" -- chroot /host sh -c 'crio status config 2>/dev/null | grep -E "^\s*default_runtime"; echo ---; ls /usr/bin/crun /usr/bin/runc 2>&1; echo ---; stat -fc %T /sys/fs/cgroup'
```

**Açıklama:**

- `crio status config`: Çalışan CRI-O'nun etkin yapılandırmasını TOML olarak yazar (`crio.8` belgesi); `grep` yalnızca `default_runtime` satırını bırakır. Belge varsayılan runtime'ın `crun` olduğunu söyler (README 5.10); bu satır bunun node'daki kanıtıdır. Kaynak koda göre komut CRI-O'nun `/config` uç noktasından tam TOML yapılandırmasını alır ve varsayılan değerleri de yorum satırı olmadan yazar; bu yüzden `grep` satırı bulur. Boş kalırsa gözleminizi not edin.
- `ls /usr/bin/crun /usr/bin/runc`: İki runtime programının node'da bulunup bulunmadığı. Varlığı kullanıldığı anlamına gelmez; hangi programın kullanıldığını yukarıdaki satır söyler.
- `stat -fc %T /sys/fs/cgroup`: cgroup dosya sisteminin türü. `cgroup2fs` → cgroup v2 (README 5.10). M03'te kendi Linux makinenizde de aynı komutu kullanabilirsiniz.

**Örnek çıktı:**

```text
Starting pod/crc-debug-xxxxx, command was: chroot /host sh -c …
    default_runtime = "crun"
---
/usr/bin/crun
/usr/bin/runc
---
cgroup2fs

Removing debug pod ...
```

Bütün değerler örnektir; `runc` programının RHCOS 10.2'de bulunup bulunmadığı **doğrulanmalı**.

**Doğrulama:** `notes.md`'ye varsayılan runtime'ı ve cgroup sürümünü yazın.

> **4.22'de farklı:** 4.22 ve 5.0'da varsayılan runtime `crun`'dur; 5.0'da `runC` kullanımdan kaldırılmak üzeredir (deprecated) ve `runC` kullanan bir cluster'da RHCOS sürümü güncellenemez (5.0 sürüm notları). cgroup her iki sürümde v2'dir.

### Adım 5 — MCO izleri: node hangi yapılandırmada?

```bash
oc get mcp
oc get mc --sort-by=.metadata.name | head -15
oc get node "$NODE" -o jsonpath='{"currentConfig="}{.metadata.annotations.machineconfiguration\.openshift\.io/currentConfig}{"\ndesiredConfig="}{.metadata.annotations.machineconfiguration\.openshift\.io/desiredConfig}{"\nstate="}{.metadata.annotations.machineconfiguration\.openshift\.io/state}{"\n"}'
oc get mcp master -o jsonpath='{"master pool rendered="}{.status.configuration.name}{"\n"}'
oc get pods -n openshift-machine-config-operator -o wide
```

**Açıklama:**

- `oc get mcp`: Makine yapılandırma havuzları (`MachineConfigPool`). `CONFIG` sütunu havuzun rendered config'i; `UPDATED`, `UPDATING`, `DEGRADED` havuzun durumu; `MACHINECOUNT` havuzdaki node sayısı. Varsayılan havuzlar `master` ve `worker`'dır.
- `oc get mc --sort-by=.metadata.name | head -15`: `MachineConfig`'ler adlarına göre sıralı. `00-*`'dan `99-*`'a sıra, birleştirme sırasıdır; `rendered-*` olanlar machine-config-controller'ın ürettiği birleşik sonuçlardır.
- Node annotation'ları (MCD yazar; adlar MCO kaynak kodundan, iki sürümde aynı):
  - `currentConfig`: Node'un şu an uyguladığı rendered config.
  - `desiredConfig`: Geçmesi istenen rendered config.
  - `state`: `Done` (kararlı), `Working` (uygulanıyor), `Rebooting` (yeniden başlıyor), `Degraded` (uygulanamadı) veya `Unreconcilable` (istenen değişiklik bu node'da uygulanamaz).
- `oc get mcp master -o jsonpath='{.status.configuration.name}'`: `master` havuzunun rendered config'i. Kararlı bir node'da `currentConfig` = `desiredConfig` = havuzun rendered config'i.
- `oc get pods -n openshift-machine-config-operator -o wide`: MCO'nun parçaları: `machine-config-operator`, `machine-config-controller` (Deployment), `machine-config-daemon` ve `machine-config-server` (DaemonSet). Listede Adım 2'deki `kube-rbac-proxy-crio-<node>` statik Pod'u da görünür; sahibi `Node`'dur, MCO onu bir Deployment olarak değil, node'a yazdığı bir manifest dosyası olarak yönetir.

**Örnek çıktı:**

```text
NAME     CONFIG                                             UPDATED   UPDATING   DEGRADED   MACHINECOUNT   READYMACHINECOUNT   UPDATEDMACHINECOUNT   DEGRADEDMACHINECOUNT   AGE
master   rendered-master-1638c1aea398413bb918e76632f20799   True      False      False      1              1                   1                     0                      30d
worker   rendered-worker-2feef4f8288936489a5a832ca8efe953   True      False      False      0              0                   0                     0                      30d
NAME                                               GENERATEDBYCONTROLLER   IGNITIONVERSION   AGE
00-master                                          …                       3.5.0             30d
00-worker                                          …                       3.5.0             30d
01-master-container-runtime                        …                       3.5.0             30d
01-master-kubelet                                  …                       3.5.0             30d
…
99-enable-transient-ro                                                     3.2.0             30d
…
rendered-master-1638c1aea398413bb918e76632f20799   …                       3.5.0             30d
currentConfig=rendered-master-1638c1aea398413bb918e76632f20799
desiredConfig=rendered-master-1638c1aea398413bb918e76632f20799
state=Done
master pool rendered=rendered-master-1638c1aea398413bb918e76632f20799
NAME                                         READY   STATUS    RESTARTS   AGE   IP               NODE
machine-config-controller-…                  2/2     Running   0          30d   10.217.0.…       crc
machine-config-daemon-…                      2/2     Running   0          30d   192.168.126.11   crc
kube-rbac-proxy-crio-crc                     1/1     Running   0          30d   192.168.126.11   crc
machine-config-operator-…                    2/2     Running   0          30d   10.217.0.…       crc
machine-config-server-…                      1/1     Running   0          30d   192.168.126.11   crc
```

Bütün değerler örnektir. Tek node'un `master` havuzunda olması ve `worker` havuzunun `MACHINECOUNT=0` göstermesi beklenir; OpenShift Local'daki MCP durumu **doğrulanmalı**. OpenShift Local'da `GENERATEDBYCONTROLLER` sütunu boş olan, bundle'a özgü `MachineConfig`'ler de görebilirsiniz (olabilir): `99-enable-transient-ro`, `99-openshift-machineconfig-master-console`, `99-openshift-machineconfig-master-dummy-networks`, `99_master-chronyd-mask` (`crc-org/snc` deposu). Bunlar gerçek bir cluster'da bulunmaz.

**Doğrulama:** `notes.md`'ye yazın: node'un `currentConfig`'i havuzun rendered config'iyle aynı mı? `state` ne? Bir yönetici `99-` ile başlayan yeni bir `MachineConfig` ekleseydi bu üç değer ne sırayla değişirdi (README 5.12)? **Bu labda `MachineConfig` oluşturmayın**; uygulama M45'tedir.

> **Üretimde bu nasıl olur:** Üç control plane ve N worker'lı bir cluster'da `master` havuzunda 3, `worker` havuzunda N makine görürsünüz; bir `MachineConfig` değişikliğinde MCO node'ları havuz başına sırayla (varsayılan olarak birer birer) boşaltıp yeniden başlatır. Tek node'da bu, bütün cluster'ın yeniden başlaması demektir.

### Adım 6 (isteğe bağlı) — Ignition'ın izi

```bash
oc debug node/"$NODE" -- chroot /host sh -c 'ls -l /etc/.ignition-result.json 2>&1; journalctl -t ignition --no-pager 2>/dev/null | head -3'
```

**Açıklama:**

- `/etc/.ignition-result.json`: Upstream Ignition'ın ilk açılışın sonunda yazdığı sonuç dosyasının varsayılan yolu (`coreos/ignition` kaynak kodu). Ignition yalnızca **ilk açılışta** çalışır; sonraki her değişiklik MCO'nundur (README 5.12).
- `journalctl -t ignition`: `ignition` etiketli günlük kayıtları. İlk açılışın günlüğü kalıcı olarak saklanmıyor olabilir; boş çıktı normaldir.
- OpenShift Local önceden kurulmuş bir disk görüntüsünden açıldığı için bu izlerin bulunup bulunmadığı **doğrulanmalı**.

**Örnek çıktı:**

```text
-rw-r--r--. 1 root root … /etc/.ignition-result.json
```

**Doğrulama:** `notes.md`'ye dosyanın var olup olmadığını yazın. Var ya da yok, şu soruyu yanıtlayın: Ignition bir node'u ikinci kez yapılandırmaya çalışmaz; o halde yeni bir node'a Ignition yapılandırmasını kim sunar (README 5.12)?

> **Not — `toolbox`:** Node'da `crictl` ve `rpm-ostree` dışında bir teşhis aracı (ör. `tcpdump`, `sosreport`) gerekseydi node'a paket kurmazdınız; `toolbox` (5.0'da Toolbx) aracı bir container içinde çalıştırır. Image çekimi uzun sürdüğü için bu labda çalıştırmıyoruz (README 5.11).

## Sonuç Doğrulaması

`notes.md` dosyanızda şunlar olmalı:

- [ ] RHCOS sürümü, taban RHEL sürümü, `rpm-ostree` dağıtım sayısı, `findmnt -T /usr` satırı (ve OpenShift Local'da `99-enable-transient-ro` gözlemi).
- [ ] `kubelet` ve `crio` servis durumları; "Pod değildir" kanıtı; `kube-rbac-proxy-crio-<node>` satırının açıklaması; son log satırları (sırsız).
- [ ] Console Pod'u için `oc` ↔ `crictl` eşlemesi: container kimliği, sandbox kimliği, PID.
- [ ] Varsayılan OCI runtime ve cgroup sürümü.
- [ ] `currentConfig`, `desiredConfig`, `state` ve havuzun rendered config'i.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `Error from server (Forbidden)` | `developer` ile girilmiş | `oc login -u kubeadmin …` |
| `oc debug node/` boş node adıyla hata | `NODE` değişkeni yeni terminalde kayboldu | Ön kontroldeki `NODE=$(…)` satırını tekrar çalıştırın |
| `rpm-ostree: command not found`, `crictl: command not found` | `chroot /host` yazılmadı; komut debug Pod'unun kendi image'ında çalıştı | `-- chroot /host sh -c '…'` biçimini aynen kullanın |
| Adım 3'te `CPOD` boş | `app=console` etiketi farklı | `oc get pods -n openshift-console --show-labels`; Pod adını elle yazın |
| Adım 3'te `crictl inspect` template hatası | Alan yolu bu CRI-O sürümünde farklı | `crictl inspect \$CID \| head -40` ile yapıya bakın; gözleminizi not edin |
| Adım 3'te `$CID` boş | `\$` kaçışı unutuldu; değişken sizin terminalinizde açıldı | Komuttaki `\$CID` ve `\$(…)` yazımını koruyun |
| `crictl pods` satırını container sandınız | Sandbox ↔ container karışıklığı | README 5.10 notu: sandbox ≠ container |
| `oc debug` her komutta birkaç saniye bekliyor | Her çağrı yeni bir Pod açar | Normal; komutları `sh -c` ile birleştirin |

## Temizlik

Bu lab cluster'da kalıcı nesne oluşturmaz. `oc debug` geçici namespace'lerinin silindiğini doğrulayın:

```bash
oc get namespaces | grep openshift-debug || echo "no debug namespaces left"
oc get pods -A | grep -- '-debug-' || echo "no debug pods left"
```

**Açıklama:** Etkin projede Pod Security `enforce=privileged` etiketi yoksa her `oc debug node` çağrısı `openshift-debug-` ile başlayan geçici bir namespace açar ve iş bitince siler. `Terminating` durumunda kalan bir namespace görürseniz birkaç saniye bekleyip tekrar bakın.

Oturumu kapatacaksanız `crc stop` ve GCP VM'ini durdurun (ENV-01 H.2).

## Challenge

1. **4.22 ↔ 5.0 tabanı (H9):** İki sürümde de cluster'ınız varsa Adım 1 ve Adım 4'ü diğerinde de çalıştırın ve bir tablo yapın: Kubernetes, CRI-O, RHCOS, taban RHEL, varsayılan runtime, cgroup. Farkları README 5.14 ile karşılaştırın; tabloda olmayan bir fark gördünüz mü?
2. **Node'un gözünden kaynak sınırı:** LAB-09-02'deki gibi `LimitRange`'li bir projede çalışan bir Pod'un container'ı için `crictl inspect` çıktısında CPU ve bellek sınırlarını bulun (ipucu: `runtimeSpec.linux.resources`). Pod YAML'ındaki `limits` değerleriyle nasıl eşleşiyor?
3. **MCO'nun yönettiği dosya:** `oc describe mc 01-master-kubelet | grep Path:` hangi dosyaları gösteriyor? Bu dosyalardan birini node'da elle değiştirseydiniz MCD ne yapardı? (Yanıtı `architecture-machine-config-pools.adoc`'taki "configuration drift" paragrafına dayandırın; **denemeyin**.)

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~10 dk (ilk `oc debug` beklemesi dahil değil), Adım 3 ~7 dk, Adım 4 ~4 dk, Adım 5 ~7 dk, Adım 6 isteğe bağlı. S7 anlatımını ilk `oc debug` image çekimine denk getirin; S8 (Ignition ve MCO) Adım 5'ten hemen önce 10 dk.
- **Neden tek seferlik komutlar?** Etkileşimli `oc debug node` kabuğu öğrenciyi node'da gezinmeye ve bir şey "düzeltmeye" davet eder. Bu labda bütün node komutları `-- chroot /host sh -c '…'` ile verilir. Bir öğrenci etkileşimli kabuk açtıysa çıkmasını isteyin.
- **Vurgulanacak noktalar:** (1) Node bir cihazdır: `/usr` salt okunur, işletim sistemi bütün olarak güncellenir. OpenShift Local'ın `99-enable-transient-ro` ayarı `findmnt` görünümünü değiştirebilir; bunu "OpenShift Local üretimden farklıdır" örneği olarak kullanın. (1b) `grep crio` bir Pod bulur ama bu `kube-rbac-proxy-crio` statik Pod'udur, CRI-O değil. (2) kubelet ve CRI-O Pod değildir. (3) `crictl pods` sandbox, `crictl ps` container. (4) Container node'da bir Linux sürecidir (PID). (5) `currentConfig` = `desiredConfig` = havuzun rendered config'i → kararlı.
- **Takılma noktaları:** `chroot /host`'u unutmak; Adım 3'teki `\$` kaçışları; `NODE` değişkeni; `crictl` sütunlarındaki kısaltılmış kimlikler.
- **Sınıf ortamı:** Paylaşımlı bir cluster'da bu lab yalnızca eğitmen demosudur (D5); öğrenciler `notes.md`'yi eğitmenin ekranından doldurur.
- Model notlar ve challenge yanıtları: `instructor/challenge-solutions.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (hedef: `ENV-01 (GCP VM)` 5.0.0 ve 4.22.14) |
| Kanıt | — (`evidence/LAB-09-04/` henüz yok) |
| Statik kontrol | `crictl` bayrakları (`--namespace`, `--name`, `-q`, `--output go-template`) `cri-tools` kaynak kodundan; MCD annotation anahtarları MCO kaynak kodundan; `oc adm node-logs` bayrakları (`-u`, `--tail`) `oc` kaynak kodundan; çalıştırılmadı |
| Gözlenmeli | `os-release` alanları; `rpm-ostree status` biçimi (RHCOS 9.8 ve 10.2); `findmnt -T /usr` satırı ve `99-enable-transient-ro`'nun etkisi (OpenShift Local); `runc`'un RHCOS 10.2'de varlığı; MCP üyeliği ve `MACHINECOUNT`; `/etc/.ignition-result.json` varlığı. Kaynaktan kapatıldı (2026-12-08): kubelet log süreç adı `kubenswrapper`; `app=console` etiketi; `crictl inspect` template alan yolları; `crio status config` tam TOML; `kube-rbac-proxy-crio` statik Pod'u |

## Kaynaklar

- RHCOS özellikleri ve dosya sistemi düzeni: `openshift-docs` `enterprise-5.0` → `modules/rhcos-key-features.adoc` (4.22 aynı) — 2026-12-08
- CRI-O durum denetimi (`oc debug node`, `chroot /host`, `systemctl`): `modules/verifying-crio-status.adoc` — 2026-12-08
- kubelet ve CRI-O log'ları (`oc adm node-logs -u`): `modules/gathering-kubelet-logs.adoc`, `modules/gathering-crio-logs.adoc` — 2026-12-08
- crun/runC ve worker servisleri: `modules/architecture-machine-roles.adoc`; runC'nin 5.0'da kullanımdan kaldırılması: `enterprise-5.0` → `modules/rn-ocp-release-notes-new-features.adoc` — 2026-12-08
- cgroup v2: `modules/architecture-about-cgroup-v2.adoc` — 2026-12-08
- MCP, rendered config, drift: `modules/architecture-machine-config-pools.adoc`, `modules/digging-into-machine-config.adoc` — 2026-12-08
- MCD annotation'ları: `openshift/machine-config-operator` `release-4.22`/`release-5.0` → `pkg/daemon/constants/constants.go` — 2026-12-08
- Ignition: `modules/rhcos-about-ignition.adoc`; sonuç dosyası yolu: `coreos/ignition` → `internal/distro/distro.go` — 2026-12-08
- `crictl`: <https://github.com/kubernetes-sigs/cri-tools/blob/master/docs/crictl.md> — 2026-12-08
- `crio status`: <https://github.com/cri-o/cri-o/blob/main/docs/crio.8.md> — 2026-12-08
- Toolbx: `modules/about-toolbox.adoc` (iki dal farklı) — 2026-12-08
- `kube-rbac-proxy-crio` statik Pod'u ve `kubenswrapper`: `openshift/machine-config-operator` `release-4.22`/`release-5.0` → `templates/master/01-master-kubelet/_base/files/criometricsproxy.yaml`, `…/_base/units/kubelet.service.yaml` — 2026-12-08
- OpenShift Local'ın node ayarları: `crc-org/snc` `release-4.22`/`release-5.0` → `99-enable-transient-ro.yaml`, `snc.sh` — 2026-12-08
- `crictl ps` sütunları (`NAMESPACE` dahil): `kubernetes-sigs/cri-tools` → `cmd/crictl/container.go` — 2026-12-08
