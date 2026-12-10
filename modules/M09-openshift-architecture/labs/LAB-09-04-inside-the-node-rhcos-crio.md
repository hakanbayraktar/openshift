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

> **Not — Prova durumu:** Bu lab 2026-12-10'da kursun GCP VM'inde (OpenShift Local 5.0.0, RHCOS 10.2, izleme açık) baştan sona prova edildi; "Gerçek çıktı" blokları ve görüntüler bu provadandır. Provada `oc login -u kubeadmin` yerine OpenShift Local'ın `crc-admin` context'i kullanıldı (aynı kimlik). Her `oc debug node` çağrısı ~2 sn sürdü (araç image'ı önceden çekilmişti). 4.22.14 (RHCOS 9.8) prova edilmedi; o sürüme ait ifadeler belgeye dayanır.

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
- **Bekleme:** Her `oc debug node` çağrısı yeni bir Pod açar. Provada her çağrı ~2 sn sürdü; araç image'ı node'da yoksa ilk çağrı daha uzun sürer (LAB-09-01 provasında ilk çağrı ~28 sn).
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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
kubeadmin
crc
```

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 (RHCOS 10.2) veya 4.22.14 (RHCOS 9.8) | DOCUMENTED (5.0.0 prova edildi) | Deneysel — desteklenmiyor. Tek node `master` havuzundadır, `worker` havuzu boştur (Adım 5); kök dosya sistemi `99-enable-transient-ro` nedeniyle standart RHCOS'tan farklı görünür (Adım 1) |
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
oc debug node/"$NODE" -- chroot /host sh -c 'grep -E "^(NAME|VERSION|VERSION_ID|RHEL_VERSION|OSTREE_VERSION|OPENSHIFT_VERSION)=" /etc/os-release; echo ---; rpm-ostree status; echo ---; findmnt -T /usr -no TARGET,FSTYPE,OPTIONS'
```

**Açıklama:**

- `oc debug node/"$NODE" -- chroot /host sh -c '…'`: Node'da geçici bir teşhis Pod'u (debug Pod'u) açar, node'un dosya sistemine geçer (`chroot /host`) ve tırnak içindeki komutları **bir kez** çalıştırıp Pod'u siler. Birden çok komutu tek çağrıda çalıştırmak için `sh -c` kullanılır; her `oc debug` yeni bir Pod demektir.
- `/etc/os-release`: RHCOS sürümü (`VERSION`, `OSTREE_VERSION`), taban RHEL sürümü (`VERSION_ID`) ve RHCOS'un ait olduğu OpenShift sürümü (`OPENSHIFT_VERSION`). 5.0.0 cluster'ında RHEL 10.2, 4.22.14 cluster'ında RHEL 9.8 tabanı beklenir (README 3.2). `grep` listesindeki `RHEL_VERSION` alanı RHCOS 10.2'de **yoktur** (provada görüldü); RHCOS 9.8'de bulunup bulunmadığı doğrulanmalı. Bulunmayan bir alan için `grep` satır yazmaz, hata da vermez. LAB-16-05 aynı dosyaya "OpenShift Local'ın tabanı ne?" diye bakmıştı; burada soru "işletim sistemi nasıl güncellenir?"dir.
- `rpm-ostree status`: İşletim sisteminin **dağıtımlarını** (deployment) listeler. Başında `*` (bazı sürümlerde `●`) olan satır şu an açık olan dağıtımdır; önceki dağıtım varsa altında durur ve tek adımda geri dönülebilir. Paketler tek tek değil, bütün bir image olarak gelir. `LayeredPackages` satırı, image'ın üstüne ayrıca katmanlanmış paketleri gösterir.
- `findmnt -T /usr -no TARGET,FSTYPE,OPTIONS`: `/usr`'yi **içeren** dosya sistemini bulur ve bağlama noktasını, dosya sistemi türünü ve bağlama seçeneklerini yazar. `-T` (`--target`) sayesinde `/usr` ayrı bir bağlama noktası olsa da olmasa da komut bir satır döndürür; `-n` başlığı kaldırır, `-o` sütunları seçer. Seçeneklerde `ro` (read-only) görmek, `/usr`'nin salt okunur bağlandığını gösterir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Starting pod/crc-debug-pspfc ...
To use host binaries, run `chroot /host`. Instead, if you need to access host namespaces, run `nsenter -a -t 1`.
NAME="Red Hat Enterprise Linux CoreOS"
VERSION="10.2.20261027-0 (Coughlan)"
VERSION_ID="10.2"
OSTREE_VERSION='10.2.20261027-0'
OPENSHIFT_VERSION="5.0"
---
State: idle
Deployments:
* ostree-unverified-registry:quay.io/openshift-release-dev/ocp-v5.0-art-dev@sha256:5478d866ad92c0841656e165bc81e45324c2817f9429aa737935196fbbfb9c4f
                   Digest: sha256:5478d866ad92c0841656e165bc81e45324c2817f9429aa737935196fbbfb9c4f
                  Version: 10.2.20261027-0 (2026-10-28T01:25:35Z)
          LayeredPackages: 9pfs cloud-init gvisor-tap-vsock-gvforwarder hyperv-daemons
---
/ overlay rw,relatime,seclabel,lowerdir+=/run/ostree/.private/cfsroot-lower,datadir+=/sysroot/ostree/repo/objects,upperdir=/run/ostree/.private/root/upper,workdir=/run/ostree/.private/root/work,redirect_dir=on,uuid=on,metacopy=on

Removing debug pod ...
```

Okuma: RHCOS 10.2 (taban RHEL 10.2, `OPENSHIFT_VERSION="5.0"`), **tek** dağıtım (önceki dağıtım yok; OpenShift Local hiç güncellenmediği için), işletim sistemi image'ı OpenShift release'inin içinden gelir. `LayeredPackages` satırındaki dört paket (9pfs, cloud-init, gvisor-tap-vsock-gvforwarder, hyperv-daemons) OpenShift Local'ın kendi ihtiyacıdır (paylaşılan klasör, ağ, Hyper-V); standart bir RHCOS node'unda bu satırı beklemeyin. `findmnt` satırı `/usr`'nin ayrı bir bağlama noktası olmadığını, onu içeren kökün `rw` bir overlay olduğunu gösterir: seçeneklerde `ro` **yok**. Bunun nedeni aşağıdaki OpenShift Local notundadır.

`Starting pod/…`, `To use host binaries…` ve `Removing debug pod ...` satırları node'un değil `oc`'nin kendi iletileridir (stderr). Etkin projede Pod Security `enforce=privileged` etiketi yoksa bunlara `Temporary namespace openshift-debug-xxxxx is created …` / `… was removed.` satırları eklenir; provada etkin proje `default` olduğu için bu satırlar görünmedi. Sonraki adımlarda bu `oc` satırları aynıdır.

![LAB-09-04 Adım 1: RHCOS ve değişmezlik](images/LAB-09-04-adim-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `VERSION="10.2.20261027-0 (Coughlan)"` ve `VERSION_ID="10.2"`: RHCOS sürümü ve taban RHEL sürümü.
2. **2 numaralı çerçeve** — `OPENSHIFT_VERSION="5.0"`: Bu RHCOS'un ait olduğu OpenShift sürümü.
3. **3 numaralı çerçeve** — `* ostree-unverified-registry:…ocp-v5.0-art-dev@sha256:…`: Açık olan tek dağıtım; işletim sistemi bir container image'ından gelir.
4. **4 numaralı çerçeve** — `LayeredPackages: …`: OpenShift Local'ın image üstüne katmanladığı paketler.
5. **5 numaralı çerçeve** — `/ overlay rw,…`: `/usr`'yi içeren bağlama; OpenShift Local'da `rw` overlay, `ro` yok.

> **Not — OpenShift Local'da farklı:** OpenShift Local bundle'ı node'a `99-enable-transient-ro` adlı bir `MachineConfig` uygular: bir kez `rpm-ostree usroverlay` çalıştırır, composefs'i zorunlu kılar (`prepare-root.conf`'ta `enabled = maybe` → `yes`) ve kök dosya sistemini `transient-ro` kipine alır (`crc-org/snc` deposu, `release-4.22` ve `release-5.0`). composefs açıkken `/usr` ayrı bir bağlama noktası değildir; `findmnt /usr` (`-T` olmadan) bu yüzden boş döner, `-T` ise `/usr`'yi içeren kök bağlamayı gösterir. Seçeneklerde standart RHCOS'taki `ro` görünümünü bulamazsınız. Bu ayar OpenShift Local'ın kök dosya sistemini standart RHCOS'tan ayırır ve üretimde desteklenen bir yapılandırma değildir. Ayarı API'den görmek için:
>
> ```bash
> oc get mc 99-enable-transient-ro
> ```
>
> Nesne yoksa (`NotFound`) bundle'ınız bu ayarı kullanmıyordur; gözleminizi not edin.

Provada bu notu node üzerinde de kontrol ettik. Aşağıdaki ikinci komut yalnızca okuma yapar; isterseniz siz de çalıştırın:

```bash
oc debug node/"$NODE" -- chroot /host sh -c 'findmnt /usr; echo rc=$?; findmnt -no TARGET,FSTYPE,OPTIONS /sysroot 2>&1 | head -3; grep -A3 composefs /usr/lib/ostree/prepare-root.conf 2>&1; grep -A2 root /etc/ostree/prepare-root.conf 2>&1'
```

**Açıklama:** `findmnt /usr; echo rc=$?` `/usr`'nin ayrı bir bağlama noktası olup olmadığını sorar ve çıkış kodunu yazar (`1` = bulunamadı). `/sysroot` ostree deposunun bulunduğu fiziksel diskin bağlamasıdır. Son iki `grep`, composefs ayarını image içindeki (`/usr/lib/ostree/`) ve yöneticinin değiştirebileceği (`/etc/ostree/`) `prepare-root.conf` dosyalarında arar.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME                     GENERATEDBYCONTROLLER   IGNITIONVERSION   AGE
99-enable-transient-ro                           3.2.0             39d
Starting pod/crc-debug-j857p ...
To use host binaries, run `chroot /host`. Instead, if you need to access host namespaces, run `nsenter -a -t 1`.
rc=1
/sysroot xfs rw,relatime,seclabel,attr2,inode64,logbufs=8,logbsize=32k,prjquota
[composefs]
enabled = yes
[sysroot]
readonly = true
grep: /etc/ostree/prepare-root.conf: No such file or directory

Removing debug pod ...
error: non-zero exit code from debug container
```

Okuma: `MachineConfig` var (`GENERATEDBYCONTROLLER` boş: MCO üretmemiş, bundle eklemiş); `findmnt /usr` boş ve `rc=1`; composefs `enabled = yes`. `/etc/ostree/prepare-root.conf` dosyası yok, ayar image içindeki dosyadan geliyor. Son satırdaki `error: non-zero exit code from debug container` bir arıza değildir: `sh -c` içindeki son komutun (`grep` bulunmayan dosyada) çıkış kodu sıfır olmadığı için `oc debug` bunu bildirir.

![LAB-09-04 Adım 1 notu: OpenShift Local'ın transient-ro ayarı](images/LAB-09-04-adim-1b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `99-enable-transient-ro … 3.2.0  39d`: Bundle'ın eklediği `MachineConfig`; `GENERATEDBYCONTROLLER` sütunu boş.
2. **2 numaralı çerçeve** — `rc=1`: `/usr` ayrı bir bağlama noktası değil.
3. **3 numaralı çerçeve** — `enabled = yes`: composefs zorunlu.

**Doğrulama:** `notes.md`'ye RHCOS sürümünü, taban RHEL sürümünü (`VERSION_ID`), dağıtım sayısını ve `findmnt` satırını (`/usr`'yi içeren bağlama noktası, `ro` var mı?) yazın. Bu çıktılar RHEL yöneticisinin "`dnf update` yapalım" önerisine nasıl yanıt veriyor?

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
- `systemctl status kubelet --no-pager | head -4`: Servisin ilk satırları: yüklü birim dosyası ve ek ayar dosyaları (drop-in). `--no-pager` çıktının sayfalayıcıda takılmasını önler.
- `oc adm node-logs "$NODE" -u kubelet --tail=5`: kubelet'in journald log'unun son 5 satırını **API üzerinden** okur; `oc debug` gerekmez. `-u crio` aynısını CRI-O için yapar. API çalışıyor ama `oc debug` çalışmıyorsa node log'larına bu yolla bakarsınız.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (log satırları kısaltıldı; boşluklar sıkıştırıldı)

```text
openshift-machine-config-operator   kube-rbac-proxy-crio-crc   1/1   Running   0   174m
Starting pod/crc-debug-j72s6 ...
To use host binaries, run `chroot /host`. Instead, if you need to access host namespaces, run `nsenter -a -t 1`.
active
active
● kubelet.service - Kubernetes Kubelet
     Loaded: loaded (/etc/systemd/system/kubelet.service; disabled; preset: disabled)
    Drop-In: /etc/systemd/system/kubelet.service.d
             └─01-kubens.conf, 10-mco-default-madv.conf, 20-logging.conf, 20-nodenet.conf, 80-nodeip.conf, wants-crc-custom.conf
Warning: The unit file, source configuration file or drop-ins of kubelet.service changed on disk. Run 'systemctl daemon-reload' to reload units.

Removing debug pod ...
Dec 10 15:01:18.750663 crc kubenswrapper[5570]: I1210 15:01:18.750555    5570 reconciler_common.go:163] "operationExecutor.UnmountVolume started for volume …
Dec 10 15:01:18.750900 crc kubenswrapper[5570]: I1210 15:01:18.750679    5570 operation_generator.go:782] UnmountVolume.TearDown succeeded for volume …
…
Dec 10 15:01:17.432700 crc crio[5534]: time="2026-12-10T15:01:17.432651893Z" level=info msg="Started container" PID=107912 containerID=5a337ba2… description=default/crc-debug-j72s6/container-00 …
Dec 10 15:01:17.601651 crc crio[5534]: time="2026-12-10T15:01:17.60110771Z" level=info msg="Removing container: 510fe83c…" …
…
```

Okuma ve dikkat çekenler:

- kubelet log satırlarındaki süreç adı `kubenswrapper`'dır: OpenShift'te kubelet servisi `ExecStart=/usr/local/bin/kubenswrapper` ile başlar ve journald kaydı bu adla düşer (`machine-config-operator` kaynak kodu, `kubelet.service` şablonu). Köşeli parantezdeki sayı (`5570`) kubelet'in node'daki PID'idir; CRI-O'nun PID'i `5534`. İkisi de node'da sıradan Linux süreçleridir.
- Son log satırları büyük olasılıkla bir önceki `oc debug` çağrısının izleridir: CRI-O `default/crc-debug-…` container'ını başlatıp siliyor, kubelet onun birimlerini (volume) ayırıyor. Kendi teşhis Pod'unuzu log'da görürsünüz.
- `Loaded: … kubelet.service; disabled; preset: disabled`: Birim dosyası `disabled` görünür, yine de servis `active`'tir. `disabled` yalnızca birimin açılışta kendiliğinden başlatılmak üzere bağlanmadığını söyler; servisi başka bir birim de başlatabilir. OpenShift Local'da bu işi bundle'ın kendi birimlerinin yaptığı düşünülüyor (`wants-crc-custom.conf` drop-in'i bunun izi gibi görünüyor). Standart bir RHCOS node'undaki durum **doğrulanmalı**.
- `Warning: The unit file … changed on disk`: Birim dosyaları diskte değişmiş ama systemd henüz yeniden okumamış; OpenShift Local'ın bundle ayarlarının bir izi. Bu labda `systemctl daemon-reload` **çalıştırmayın**: node'un servis yöneticisinin durumunu değiştirir ve bu lab için gerekmez.

![LAB-09-04 Adım 2: kubelet ve CRI-O servis](images/LAB-09-04-adim-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `openshift-machine-config-operator  kube-rbac-proxy-crio-crc`: `grep crio`'nun bulduğu tek satır; CRI-O değil, MCO'nun statik Pod'u.
2. **2 numaralı çerçeve** — `active` / `active`: kubelet ve crio systemd servisleri çalışıyor.
3. **3 numaralı çerçeve** — `Loaded: loaded (/etc/systemd/system/kubelet.service; disabled; …)`: kubelet bir systemd birimi; birim dosyası node'da.
4. **4 numaralı çerçeve** — `crc kubenswrapper[5570]: …`: kubelet log'unun API üzerinden okunan ilk satırı; süreç adı `kubenswrapper`. Altındaki `crc crio[5534]: …` satırları CRI-O log'udur.

**Doğrulama:** `notes.md`'ye "kubelet bir Pod değildir, çünkü…" cümlesini kendi kanıtınızla tamamlayın. `kube-rbac-proxy-crio-<node>` satırının neden CRI-O olmadığını da bir cümleyle yazın.

### Adım 3 — Bir Pod'un node'daki karşılığı: sandbox, container, conmon

Bir platform Pod'u seçin: Web Console Pod'u. (Kendi Pod'unuzu LAB-09-02 Bölüm C'de gördünüz; burada sandbox'ın içine daha yakından bakarsınız.)

```bash
CPOD=$(oc get pods -n openshift-console -l app=console -o jsonpath='{.items[0].metadata.name}')
echo "$CPOD"
oc get pod "$CPOD" -n openshift-console -o jsonpath='{range .status.containerStatuses[*]}{.name}{"  "}{.containerID}{"\n"}{end}'
oc debug node/"$NODE" -- chroot /host sh -c "crictl pods --namespace openshift-console --name $CPOD; echo ---; crictl ps --namespace '^openshift-console$' --name '^console$'; echo ---; CID=\$(crictl ps -q --namespace '^openshift-console$' --name '^console$' | head -1); crictl inspect --output go-template --template '{{.info.pid}} {{.info.runtimeSpec.linux.cgroupsPath}}' \$CID"
```

**Açıklama:**

- `CPOD=$(…)`: `openshift-console` namespace'indeki ilk console Pod'unun adı. `app=console` etiketi console Operator'ının Deployment şablonundandır (`console-operator` kaynak kodu); boş gelirse `oc get pods -n openshift-console --show-labels` ile etiketlere bakın.
- `{.status.containerStatuses[*]}`: API'nin gözünden container adları ve `cri-o://…` kimlikleri.
- Node komutu (dış tırnaklar çift tırnak; `$CPOD` sizin terminalinizde açılır, `\$CID` ve `\$(…)` ise node'da):
  - `crictl pods --namespace … --name $CPOD`: Bu Pod'un **sandbox**'ı. `POD ID` sütunu sandbox kimliğidir.
  - `crictl ps --namespace '^openshift-console$' --name '^console$'`: Adı tam olarak `console` olan container. `crictl`'in `--namespace` ve `--name` filtreleri **düzenli ifadedir** (regex) ve kısmi eşleşir: çapasız `--namespace openshift-console --name console`, `openshift-console-operator` namespace'indeki `console-operator` container'ını da bulur (provada görüldü). `^…$` çapaları eşleşmeyi tam ada sabitler; tek tırnaklar `$`'ın kabukta açılmasını önler. `POD ID` sütunu yukarıdaki sandbox'a işaret eder.
  - `crictl ps -q …`: Yalnızca container kimliklerini yazar (`-q`, quiet); `head -1` ilkini alır.
  - `crictl inspect --output go-template --template '{{.info.pid}} {{.info.runtimeSpec.linux.cgroupsPath}}'`: Container'ın ayrıntılarından yalnızca ana süreç kimliğini (PID) ve cgroup yolunu yazar. Bu PID, container'ın node'daki gerçek bir Linux süreci olduğunun kanıtıdır (M03). `info.pid` ve `info.runtimeSpec.linux.cgroupsPath` alan yolları CRI-O 1.35 ve 1.36'nın `inspect` çıktısında bulunur (`cri-o` kaynak kodu); hata alırsanız `crictl inspect \$CID | head -40` ile çıktının yapısına bakın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (boşluklar sıkıştırıldı)

```text
console-7bbfc495bb-qlqnq
console  cri-o://8915c69bed201866d405646d9caab70b71dd9916922dfce6ad0f71ee3515db16
Starting pod/crc-debug-5gjgs ...
To use host binaries, run `chroot /host`. Instead, if you need to access host namespaces, run `nsenter -a -t 1`.
POD ID          CREATED             STATE   NAME                       NAMESPACE           ATTEMPT   RUNTIME
a11a4d7e0f321   About an hour ago   Ready   console-7bbfc495bb-qlqnq   openshift-console   0         (default)
---
CONTAINER       IMAGE                                                              CREATED             STATE     NAME      ATTEMPT   POD ID          POD                        NAMESPACE
8915c69bed201   8ea3631a1c15a5d076ae424e2ee05fd1be700fd58adf0f5a908a6622b5f70dd2   About an hour ago   Running   console   0         a11a4d7e0f321   console-7bbfc495bb-qlqnq   openshift-console
---
59108 kubepods-burstable-pod7d33bfbd_dd98_4a83_8482_936f52425539.slice:crio:8915c69bed201866d405646d9caab70b71dd9916922dfce6ad0f71ee3515db16

Removing debug pod ...
```

Eşleme: `oc`'deki `containerID`'nin ilk 13 karakteri `8915c69bed201` = `crictl ps` `CONTAINER`; sandbox kimliği `a11a4d7e0f321` (container satırının `POD ID` sütunuyla aynı); container'ın node'daki PID'i `59108`. cgroup yolundaki `pod7d33bfbd_dd98_…` Pod'un UID'sidir (tireler alt çizgiye dönmüş); `burstable` Pod'un QoS sınıfıdır.

![LAB-09-04 Adım 3: Pod'un node'daki karşılığı](images/LAB-09-04-adim-3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `console  cri-o://8915c69bed20…`: API'nin gözünden container kimliği.
2. **2 numaralı çerçeve** — `a11a4d7e0f321 … Ready  console-7bbfc495bb-qlqnq`: Pod'un sandbox'ı (`crictl pods`).
3. **3 numaralı çerçeve** — `8915c69bed201 … Running  console … a11a4d7e0f321`: Container; `POD ID` sütunu sandbox'a işaret ediyor.
4. **4 numaralı çerçeve** — `59108 kubepods-burstable-pod…:crio:8915c69…`: Container'ın node'daki PID'i ve cgroup yolu.

**Doğrulama:** `notes.md`'ye şu eşlemeyi yazın: `oc`'deki `containerID`'nin ilk 13 karakteri = `crictl ps` `CONTAINER` = ?; sandbox kimliği = ?; container'ın node'daki PID'i = ?. "`crictl pods` satırı neden bir container değildir?" sorusunu README 5.10'daki notla yanıtlayın.

### Adım 4 — OCI runtime ve cgroup sürümü

```bash
oc debug node/"$NODE" -- chroot /host sh -c 'crio status config 2>/dev/null | grep -E "^\s*default_runtime"; echo ---; ls /usr/bin/crun /usr/bin/runc 2>&1; echo ---; stat -fc %T /sys/fs/cgroup'
```

**Açıklama:**

- `crio status config`: Çalışan CRI-O'nun etkin yapılandırmasını TOML olarak yazar (`crio.8` belgesi); `grep` yalnızca `default_runtime` satırını bırakır. Belge varsayılan runtime'ın `crun` olduğunu söyler (README 5.10); bu satır bunun node'daki kanıtıdır. Kaynak koda göre komut CRI-O'nun `/config` uç noktasından tam TOML yapılandırmasını alır ve varsayılan değerleri de yorum satırı olmadan yazar; bu yüzden `grep` satırı bulur. Boş kalırsa gözleminizi not edin.
- `ls /usr/bin/crun /usr/bin/runc 2>&1`: İki runtime programının node'da bulunup bulunmadığı. `2>&1` hata iletisini de ekrana getirir; bulunmayan dosya için `ls` `cannot access` yazar. Bir programın varlığı kullanıldığı anlamına gelmez; hangi programın kullanıldığını yukarıdaki satır söyler.
- `stat -fc %T /sys/fs/cgroup`: cgroup dosya sisteminin türü. `cgroup2fs` → cgroup v2 (README 5.10). M03'te kendi Linux makinenizde de aynı komutu kullanabilirsiniz.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Starting pod/crc-debug-sh8nn ...
To use host binaries, run `chroot /host`. Instead, if you need to access host namespaces, run `nsenter -a -t 1`.
    default_runtime = "crun"
---
ls: cannot access '/usr/bin/runc': No such file or directory
/usr/bin/crun
---
cgroup2fs

Removing debug pod ...
```

Okuma: Varsayılan runtime `crun`, cgroup v2. RHCOS 10.2 node'unda `runc` programı **hiç yoktur**; yalnızca `crun` bulunur. (Hata satırı stderr'den geldiği için `crun` satırından önce basılmıştır.) RHCOS 9.8'de `runc`'un bulunup bulunmadığı doğrulanmalı.

![LAB-09-04 Adım 4: OCI runtime ve cgroup](images/LAB-09-04-adim-4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `default_runtime = "crun"`: CRI-O'nun etkin yapılandırmasındaki varsayılan runtime.
2. **2 numaralı çerçeve** — `ls: cannot access '/usr/bin/runc'`: RHCOS 10.2'de `runc` yok.
3. **3 numaralı çerçeve** — `cgroup2fs`: cgroup v2.

**Doğrulama:** `notes.md`'ye varsayılan runtime'ı ve cgroup sürümünü yazın.

> **4.22'de farklı:** 4.22 ve 5.0'da varsayılan runtime `crun`'dur; 5.0'da `runC` kullanımdan kaldırılmak üzeredir (deprecated) ve `runC` kullanan bir cluster'da RHCOS sürümü güncellenemez (5.0 sürüm notları). 5.0.0 provasında RHCOS 10.2 node'unda `runc` programı hiç bulunmadı. cgroup her iki sürümde v2'dir.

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
- `oc get pods -n openshift-machine-config-operator -o wide`: MCO'nun parçaları: `machine-config-operator`, `machine-config-controller` (Deployment), `machine-config-daemon` ve `machine-config-server` (DaemonSet). `-o wide` Pod IP'sini ve node'u ekler: `machine-config-daemon` ve `machine-config-server` node'un kendi IP'siyle (host ağı) çalışır, diğerleri Pod ağından (`10.217.…`) IP alır. Listede Adım 2'deki `kube-rbac-proxy-crio-<node>` statik Pod'u da görünür; sahibi `Node`'dur, MCO onu bir Deployment olarak değil, node'a yazdığı bir manifest dosyası olarak yönetir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (`GENERATEDBYCONTROLLER` değeri ve son iki sütun kısaltıldı)

```text
NAME     CONFIG                                             UPDATED   UPDATING   DEGRADED   MACHINECOUNT   READYMACHINECOUNT   UPDATEDMACHINECOUNT   DEGRADEDMACHINECOUNT   AGE
master   rendered-master-7869a4b61c1c37f714e5b8f2ac4e653b   True      False      False      1              1                   1                     0                      39d
worker   rendered-worker-7323fbd422609b99a53b4aaede9c4bd6   True      False      False      0              0                   0                     0                      39d
NAME                                               GENERATEDBYCONTROLLER                      IGNITIONVERSION   AGE
00-master                                          e37b109010d1…                              3.5.0             39d
00-worker                                          e37b109010d1…                              3.5.0             39d
01-master-container-runtime                        e37b109010d1…                              3.5.0             39d
01-master-kubelet                                  e37b109010d1…                              3.5.0             39d
01-worker-container-runtime                        e37b109010d1…                              3.5.0             39d
01-worker-kubelet                                  e37b109010d1…                              3.5.0             39d
97-master-generated-credentialproviderconfig       e37b109010d1…                              3.5.0             39d
97-master-generated-kubelet                        e37b109010d1…                              3.5.0             39d
97-worker-generated-credentialproviderconfig       e37b109010d1…                              3.5.0             39d
97-worker-generated-kubelet                        e37b109010d1…                              3.5.0             39d
98-master-generated-kubelet                        e37b109010d1…                              3.5.0             39d
98-worker-generated-kubelet                        e37b109010d1…                              3.5.0             39d
99-enable-transient-ro                                                                        3.2.0             39d
99-master-generated-registries                     e37b109010d1…                              3.5.0             39d
currentConfig=rendered-master-7869a4b61c1c37f714e5b8f2ac4e653b
desiredConfig=rendered-master-7869a4b61c1c37f714e5b8f2ac4e653b
state=Done
master pool rendered=rendered-master-7869a4b61c1c37f714e5b8f2ac4e653b
NAME                                         READY   STATUS    RESTARTS   AGE    IP               NODE
kube-rbac-proxy-crio-crc                     1/1     Running   0          174m   192.168.126.11   crc
machine-config-controller-56f887c66d-v9f2x   2/2     Running   0          174m   10.217.0.23      crc
machine-config-daemon-ksg8l                  2/2     Running   0          174m   192.168.126.11   crc
machine-config-operator-5b47bb5fbb-xzgjm     1/1     Running   0          174m   10.217.0.37      crc
machine-config-server-lq9p4                  1/1     Running   0          174m   192.168.126.11   crc
```

Okuma: Tek node `master` havuzunda (`MACHINECOUNT 1`), `worker` havuzu boş (`0`). Node'un `currentConfig`'i = `desiredConfig`'i = havuzun rendered config'i, `state=Done`: node kararlı. `GENERATEDBYCONTROLLER` sütununda MCO'nun ürettiği nesnelerde controller'ın sürüm kimliği yazar; `99-enable-transient-ro`'da boştur, çünkü onu bundle eklemiştir.

`head -15` listenin yalnızca başını gösterir. Provada listenin tamamı 24 `MachineConfig` idi; `head`'in kestiği kısımda şunlar vardı:

- bundle'a özgü, `GENERATEDBYCONTROLLER`'ı boş olanlar: `99-node-sizing-for-crc`, `99-openshift-machineconfig-master-console`, `99-openshift-machineconfig-master-dummy-networks` (`crc-org/snc` deposu); bunlar ve `99-enable-transient-ro` gerçek bir cluster'da bulunmaz;
- kurulumun SSH anahtarını taşıyan `99-master-ssh`, `99-worker-ssh` (gerçek cluster'da da vardır);
- `99-worker-generated-registries`;
- havuz başına **iki** rendered config: biri 38 günlük, biri 174 dakikalık. Havuzların gösterdiği yeni olanıdır; eskisi önceki birleşik sonuçtur ve silinmeden kalır. OpenShift Local'ın her başlatılışta bazı ayarları yeniden uyguladığı ve bunun yeni bir rendered config ürettiği düşünülüyor (**doğrulanmalı**).

`machine-config-operator` Pod'u provada `1/1` idi (diğer iki Deployment Pod'u `2/2`); container sayısı sürüme göre değişebilir.

![LAB-09-04 Adım 5: MCO izleri](images/LAB-09-04-adim-5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `master  rendered-master-7869… 1` / `worker  rendered-worker-7323… 0`: İki havuz; tek node `master`'da.
2. **2 numaralı çerçeve** — `99-enable-transient-ro`: Bundle'ın eklediği, controller'ın üretmediği `MachineConfig`.
3. **3 numaralı çerçeve** — `currentConfig=…`, `desiredConfig=…`, `state=Done`: Node'un annotation'ları; ikisi aynı, durum kararlı.
4. **4 numaralı çerçeve** — `master pool rendered=rendered-master-7869…`: Havuzun rendered config'i node'unkiyle aynı.
5. **5 numaralı çerçeve** — `kube-rbac-proxy-crio-crc … 192.168.126.11`: Adım 2'deki statik Pod; node'un IP'siyle çalışıyor.

**Doğrulama:** `notes.md`'ye yazın: node'un `currentConfig`'i havuzun rendered config'iyle aynı mı? `state` ne? Bir yönetici `99-` ile başlayan yeni bir `MachineConfig` ekleseydi bu üç değer ne sırayla değişirdi (README 5.12)? **Bu labda `MachineConfig` oluşturmayın**; uygulama M45'tedir.

> **Üretimde bu nasıl olur:** Üç control plane ve N worker'lı bir cluster'da `master` havuzunda 3, `worker` havuzunda N makine görürsünüz; bir `MachineConfig` değişikliğinde MCO node'ları havuz başına sırayla (varsayılan olarak birer birer) boşaltıp yeniden başlatır. Tek node'da bu, bütün cluster'ın yeniden başlaması demektir.

### Adım 6 (isteğe bağlı) — Ignition'ın izi

```bash
oc debug node/"$NODE" -- chroot /host sh -c 'ls -l /etc/.ignition-result.json 2>&1; journalctl -t ignition --no-pager 2>/dev/null | head -3'
```

**Açıklama:**

- `/etc/.ignition-result.json`: Upstream Ignition'ın ilk açılışın sonunda yazdığı sonuç dosyasının varsayılan yolu (`coreos/ignition` kaynak kodu). Ignition yalnızca **ilk açılışta** çalışır; sonraki her değişiklik MCO'nundur (README 5.12).
- `journalctl -t ignition`: `ignition` etiketli günlük kayıtları. İlk açılışın günlüğü kalıcı olarak saklanmıyor olabilir; boş çıktı (`-- No entries --`) normaldir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Starting pod/crc-debug-4f4cp ...
To use host binaries, run `chroot /host`. Instead, if you need to access host namespaces, run `nsenter -a -t 1`.
-rw-------. 1 root root 143 Nov  1 03:52 /etc/.ignition-result.json
-- No entries --

Removing debug pod ...
```

Okuma: OpenShift Local önceden kurulmuş bir disk görüntüsünden açılsa da sonuç dosyası vardır. Tarihi (1 Kasım 03:52) bundle'ın üretildiği güne, yani node'un **ilk** açılışına aittir; LAB-09-03'te gördüğünüz `ClusterVersion` kurulum zamanıyla (2026-11-01T03:49) uyumludur. Dosyanın izinleri `-rw-------` (yalnızca root okur). Ignition günlüğü saklanmamış.

![LAB-09-04 Adım 6: Ignition'ın izi](images/LAB-09-04-adim-6.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `-rw-------. 1 root root 143 Nov  1 03:52 /etc/.ignition-result.json` ve `-- No entries --`: İlk açılıştan kalan sonuç dosyası; günlük kaydı yok.

**Doğrulama:** `notes.md`'ye dosyanın var olup olmadığını yazın. Var ya da yok, şu soruyu yanıtlayın: Ignition bir node'u ikinci kez yapılandırmaya çalışmaz; o halde yeni bir node'a Ignition yapılandırmasını kim sunar (README 5.12)?

> **Not — `toolbox`:** Node'da `crictl` ve `rpm-ostree` dışında bir teşhis aracı (ör. `tcpdump`, `sosreport`) gerekseydi node'a paket kurmazdınız; `toolbox` (5.0'da Toolbx) aracı bir container içinde çalıştırır. Image çekimi uzun sürdüğü için bu labda çalıştırmazsınız (README 5.11).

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
| Adım 3'te `crictl ps` iki satır döndürüyor (`console` ve `console-operator`) | `crictl` filtreleri düzenli ifadedir ve kısmi eşleşir | Çapaları kullanın: `--namespace '^openshift-console$' --name '^console$'` |
| Adım 1'de `RHEL_VERSION` satırı yok | RHCOS 10.2'nin `os-release` dosyasında bu alan bulunmaz | Taban RHEL sürümünü `VERSION_ID` satırından okuyun |
| `error: non-zero exit code from debug container` | `sh -c` içindeki son komut sıfırdan farklı kodla bitti (ör. bulunmayan dosyada `grep`) | Arıza değildir; önceki satırların çıktısını okuyun |
| `crictl pods` satırını container sandınız | Sandbox ↔ container karışıklığı | README 5.10 notu: sandbox ≠ container |
| `oc debug` her komutta birkaç saniye bekliyor | Her çağrı yeni bir Pod açar | Normal; komutları `sh -c` ile birleştirin |

## Temizlik

Bu lab cluster'da kalıcı nesne oluşturmaz. `oc debug` geçici namespace'lerinin silindiğini doğrulayın:

```bash
oc get namespaces | grep openshift-debug || echo "no debug namespaces left"
oc get pods -A | grep -- '-debug-' || echo "no debug pods left"
```

**Açıklama:** Etkin projede Pod Security `enforce=privileged` etiketi yoksa her `oc debug node` çağrısı `openshift-debug-` ile başlayan geçici bir namespace açar ve iş bitince siler. `Terminating` durumunda kalan bir namespace görürseniz birkaç saniye bekleyip tekrar bakın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
no debug namespaces left
no debug pods left
```

![LAB-09-04 Temizlik](images/LAB-09-04-temizlik.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `no debug namespaces left`: Geçici namespace kalmadı (provada zaten açılmamıştı; etkin proje `default`).
2. **2 numaralı çerçeve** — `no debug pods left`: Bütün `crc-debug-…` Pod'ları silinmiş.

Oturumu kapatacaksanız `crc stop` ve GCP VM'ini durdurun (ENV-01 H.2).

## Challenge

1. **4.22 ↔ 5.0 tabanı (H9):** İki sürümde de cluster'ınız varsa Adım 1 ve Adım 4'ü diğerinde de çalıştırın ve bir tablo yapın: Kubernetes, CRI-O, RHCOS, taban RHEL, varsayılan runtime, cgroup. Farkları README 5.14 ile karşılaştırın; tabloda olmayan bir fark gördünüz mü?
2. **Node'un gözünden kaynak sınırı:** LAB-09-02'deki gibi `LimitRange`'li bir projede çalışan bir Pod'un container'ı için `crictl inspect` çıktısında CPU ve bellek sınırlarını bulun (ipucu: `runtimeSpec.linux.resources`). Pod YAML'ındaki `limits` değerleriyle nasıl eşleşiyor?
3. **MCO'nun yönettiği dosya:** `oc describe mc 01-master-kubelet | grep Path:` hangi dosyaları gösteriyor? Bu dosyalardan birini node'da elle değiştirseydiniz MCD ne yapardı? (Yanıtı `architecture-machine-config-pools.adoc`'taki "configuration drift" paragrafına dayandırın; **denemeyin**.)

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~10 dk (ilk `oc debug` beklemesi dahil değil), Adım 3 ~7 dk, Adım 4 ~4 dk, Adım 5 ~7 dk, Adım 6 isteğe bağlı. S7 anlatımını ilk `oc debug` image çekimine denk getirin; S8 (Ignition ve MCO) Adım 5'ten hemen önce 10 dk.
- **Prova gözlemi (2026-12-10, OpenShift Local 5.0.0):** Bütün adımlar geçti; araç image'ı node'dayken her `oc debug` ~2 sn. Metin provaya göre düzeltildi: `RHEL_VERSION` alanı RHCOS 10.2'de yok (`VERSION_ID` kullanılıyor); `runc` programı node'da yok; `rpm-ostree` aktif dağıtımı `*` ile gösteriyor; kök `rw` overlay, `ro` yok (`99-enable-transient-ro`); kubelet birimi `disabled` ama `active`; çapasız `crictl` filtresi `console-operator`'ı da buluyordu (çapalar eklendi); bundle MC listesinde `99_master-chronyd-mask` yok, `99-node-sizing-for-crc` var. Bu farkları "OpenShift Local üretimden farklıdır" örneği olarak sınıfa gösterin.
- **Neden tek seferlik komutlar?** Etkileşimli `oc debug node` kabuğu öğrenciyi node'da gezinmeye ve bir şey "düzeltmeye" davet eder. Bu labda bütün node komutları `-- chroot /host sh -c '…'` ile verilir. Bir öğrenci etkileşimli kabuk açtıysa çıkmasını isteyin.
- **Vurgulanacak noktalar:** (1) Node bir cihazdır: `/usr` salt okunur, işletim sistemi bütün olarak güncellenir. OpenShift Local'ın `99-enable-transient-ro` ayarı `findmnt` görünümünü değiştirebilir; bunu "OpenShift Local üretimden farklıdır" örneği olarak kullanın. (1b) `grep crio` bir Pod bulur ama bu `kube-rbac-proxy-crio` statik Pod'udur, CRI-O değil. (2) kubelet ve CRI-O Pod değildir. (3) `crictl pods` sandbox, `crictl ps` container. (4) Container node'da bir Linux sürecidir (PID). (5) `currentConfig` = `desiredConfig` = havuzun rendered config'i → kararlı.
- **Takılma noktaları:** `chroot /host`'u unutmak; Adım 3'teki `\$` kaçışları; `NODE` değişkeni; `crictl` sütunlarındaki kısaltılmış kimlikler.
- **Sınıf ortamı:** Paylaşımlı bir cluster'da bu lab yalnızca eğitmen demosudur (D5); öğrenciler `notes.md`'yi eğitmenin ekranından doldurur.
- Model notlar ve challenge yanıtları: `instructor/challenge-solutions.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): geçti (Ön kontrol, Adım 1–6, Adım 1 notu, temizlik; Challenge 2–3 de çalıştırıldı). Challenge 1 (4.22 ↔ 5.0) ve 4.22.14 (RHCOS 9.8) prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0 (RHCOS 10.2.20261027-0, CRI-O 1.36.6), izleme açık, `kubeadmin` (`crc-admin` context'i) |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-09-04-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | `crictl` bayrakları (`--namespace`, `--name`, `-q`, `--output go-template`) `cri-tools` kaynak kodundan; MCD annotation anahtarları MCO kaynak kodundan; `oc adm node-logs` bayrakları (`-u`, `--tail`) `oc` kaynak kodundan; provada çalıştı |
| Provada kapanan maddeler | `os-release` alanları (RHCOS 10.2); `rpm-ostree status` biçimi (RHCOS 10.2); `findmnt -T /usr` satırı ve `99-enable-transient-ro`'nun etkisi; `runc`'un RHCOS 10.2'de yokluğu; MCP üyeliği (`master` 1, `worker` 0); `/etc/.ignition-result.json` varlığı; kubelet log süreç adı `kubenswrapper`; `app=console` etiketi; `crictl inspect` template alan yolları; `crio status config` `default_runtime` satırı; `kube-rbac-proxy-crio` statik Pod'u |
| Provada farklı çıkan | `RHEL_VERSION` alanı yok (komuta `VERSION_ID` ve `OPENSHIFT_VERSION` eklendi); aktif dağıtım `*` ile işaretli (`●` değil); `LayeredPackages` satırı; kök `rw` overlay; kubelet birimi `disabled`; çapasız `crictl` filtresi `console-operator`'ı da eşledi (komut çapalarla değişti); bundle MC listesi (`99_master-chronyd-mask` yok, `99-node-sizing-for-crc` var); havuz başına iki rendered config; `machine-config-operator` Pod'u `1/1`. Metin buna göre güncellendi |
| Doğrulanmalı | RHCOS 9.8'de `RHEL_VERSION` ve `runc`; standart RHCOS'ta kubelet biriminin `enabled`/`disabled` durumu; ikinci rendered config'in nedeni |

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
