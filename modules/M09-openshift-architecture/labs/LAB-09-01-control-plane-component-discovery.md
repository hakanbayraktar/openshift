# LAB-09-01 — Control Plane Bileşen Keşfi

Bu labda OpenShift Local'ın control plane'ini bileşen bileşen keşfeder ve bir **bileşen haritası** çıkarırsınız: her bileşen hangi namespace'te çalışıyor, statik Pod mu Deployment mı, onu hangi Operator yönetiyor, hangi `ClusterOperator` satırında görünüyor? Ayrıca API sunucusunun sağlığını, etcd'nin üye ve lider bilgisini, liderlik kayıtlarını (`Lease`) ve toplanmış API'leri okursunuz. Bütün adımlar salt okunurdur.

| | |
|---|---|
| **Modül** | M09 — OpenShift Mimarisi |
| **Seviye** | Seviye 2 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` |
| **Gerekli yetki** | **cluster-admin** (`kubeadmin`), yalnızca okuma. `openshift-*` namespace'leri, `oc debug node` ve etcd Pod'una erişim cluster-admin ister; Developer Sandbox'ta (`ENV-00`) yapılamaz |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu lab 2026-12-10'da kursun GCP VM'inde (OpenShift Local 5.0.0, tek node, izleme açık) baştan sona prova edildi. "Gerçek çıktı" blokları ve görüntüler bu provadan alındı; Pod adları, revizyon numaraları ve `Lease` kimlikleri sizin cluster'ınızda farklı olur. Provada `oc login -u kubeadmin` yerine OpenShift Local'ın hazır `crc-admin` kubeconfig context'i kullanıldı; ikisi aynı kimliği (`kubeadmin`) verir.

> **Not — LAB-16-05 ile fark:** M16'yı daha önce çalıştıysanız aynı nesnelerin bir kısmını (statik Pod dosyaları, etcd üyeleri) LAB-16-05'te "OpenShift Local üretimden nerede ayrılır?" sorusuyla gördünüz. Bu labda soru farklıdır: **"Bu bileşen ne iş yapar, onu kim başlatır, kim yönetir?"**

## Amaç

Bu lab sonunda:

- Control plane bileşenlerini namespace'leriyle ve yöneten Operator'larla **eşleştirebileceksiniz** (H1).
- Bir Pod'un statik Pod mu yoksa Deployment Pod'u mu olduğunu sahibinden (`ownerReferences`) **ayırt edebileceksiniz** (H1).
- Bir statik Pod bileşeninin revizyonunu Operator'ın nesnesinden ve node'daki dosyalardan **gösterebileceksiniz**.
- etcd'nin üye sayısını ve liderini **okuyabilecek**, çoğunluk hesabıyla tolerans **çıkarabileceksiniz**.
- Liderlik kayıtlarını (`Lease`) ve toplanmış API'leri (`APIService`) **yorumlayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Ön kontrol ~3 dk · Adım 1 ~4 dk · Adım 2 ~6 dk · Adım 3 ~6 dk · Adım 4 ~5 dk · Adım 5 ~4 dk · Adım 6 ~3 dk · Adım 7 ~4 dk
- **Bekleme:** Adım 3'teki `oc debug node` ilk kez çalışırken bir araç image'ı çekilebilir (ölçülmedi).
- Süreler tahminidir.

## Ön Koşullar

- [ ] Ders notunun 5.1–5.5 ve 5.8 bölümleri okundu.
- [ ] OpenShift Local çalışıyor (`crc status` → iki satırda `Running`; M06 LAB-06-07).
- [ ] Çalışma sayfası: [`files/lab-09-01/component-map.md`](files/lab-09-01/component-map.md).

**Ön kontrol:**

```bash
mkdir -p ~/m09/lab-09-01
cp ~/openshift/modules/M09-openshift-architecture/labs/files/lab-09-01/component-map.md ~/m09/lab-09-01/
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
oc whoami
NODE=$(oc get nodes -o jsonpath='{.items[0].metadata.name}')
echo "$NODE"
```

**Açıklama:**

- `cp …`: Çalışma sayfasını kendi çalışma dizininize kopyalar; kurs reposunun `~/openshift` altında klonlu olduğu varsayılır (değilse yolu düzeltin).
- `oc login -u kubeadmin …`: Parolayı VM'de `crc console --credentials` ile görün ve **sorulduğunda** yazın; komut satırına (`-p`) yazmayın, ekran paylaşıyorsanız paylaşımı durdurun.
- `oc whoami` → `kubeadmin` olmalı (OpenShift Local'da kubeadmin HTPasswd kullanıcısıdır; gerçek bir kurulumda `kube:admin` görürsünüz).
- `NODE=$(…)`: Tek node'un adını bir değişkene alır. Yeni bir terminal açarsanız bu satırı tekrar çalıştırın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
kubeadmin
crc
```

![LAB-09-01 Ön kontrol: kubeadmin kimliği ve node adı](images/LAB-09-01-onkontrol.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `kubeadmin`: cluster-admin kimliğiyle çalışıyorsunuz.
2. **2 numaralı çerçeve** — `crc`: OpenShift Local'ın tek node'unun adı; `NODE` değişkeninde duruyor.
3. **3 numaralı çerçeve** — `crc version`: OpenShift 5.0.0. Çalışma sayfasının "Oturum" tablosuna yazın.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 veya 4.22.14 | DOCUMENTED | Deneysel — desteklenmiyor. Tek node: etcd tek üyeli, lider değişimi gözlenemez |
| `ENV-01 (yerel)` | DOCUMENTED | Aynı |
| `ENV-00` Developer Sandbox | NOT_APPLICABLE | cluster-admin yok; `openshift-*` namespace'leri görünmez |

## Senaryo

Yeni katıldığınız platform ekibinde ilk göreviniz, nöbet (on-call) el kitabı için bir **bileşen haritası** çıkarmak: "Gece 3'te `kube-scheduler` ClusterOperator'ı kırmızıya dönerse hangi namespace'e bakarım, orada ne bulmam gerekir, onu kim yönetir?" sorularının yanıtı tek tabloda olmalı. Haritayı kendi cluster'ınızın çıktılarıyla dolduracaksınız; tahmin değil, kanıt yazacaksınız.

```mermaid
flowchart LR
    CO["ClusterOperator<br/>(oc get co)"] --> OPNS["Operator namespace'i<br/>…-operator"]
    OPNS -->|yönetir| OPD["Operand namespace'i"]
    OPD --> SP["Statik Pod<br/>sahibi: Node"]
    OPD --> DP["Deployment Pod'u<br/>sahibi: ReplicaSet"]
```

## Adımlar

### Adım 1 — API'nin nabzı ve cluster'ın tabanı

```bash
oc get --raw='/readyz?verbose' | grep -E '^\[-\]|readyz check' || true
oc get --raw='/livez'; echo
oc get nodes -o wide
oc version
```

**Açıklama:**

- `oc get --raw='/readyz?verbose'`: API sunucusunun "istek almaya hazır mıyım?" alt kontrollerini satır satır listeler. `grep` yalnızca başarısız (`[-]`) satırları ve son satırı gösterir; sağlıklı cluster'da yalnızca `readyz check passed` görünür. `|| true`, `grep` hiçbir şey bulamazsa komutun hata koduyla bitmesini önler.
- `oc get --raw='/livez'`: "Canlı mıyım?" kontrolü; sağlıklıysa `ok` döner. `echo` satır sonu ekler.
- `oc get nodes -o wide`: Kubernetes (`VERSION`), RHCOS (`OS-IMAGE`) ve CRI-O (`CONTAINER-RUNTIME`) sürümleri: cluster'ın **tabanı** (H9).
- `oc version`: İstemci (`oc`), sunucu (OpenShift) ve Kubernetes sürümleri.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
readyz check passed
ok
NAME   STATUS   ROLES                         AGE   VERSION   INTERNAL-IP      EXTERNAL-IP   OS-IMAGE                                                     KERNEL-VERSION                          CONTAINER-RUNTIME
crc    Ready    control-plane,master,worker   39d   v1.36.5   192.168.126.11   <none>        Red Hat Enterprise Linux CoreOS 10.2.20261027-0 (Coughlan)   6.12.0-211.69.1.el10_2.x86_64 (amd64)   cri-o://1.36.6-202610221550.p2.g4f5848d.assembly.stream.el10
Client Version: 5.0.0
Kustomize Version: v5.8.1
Server Version: 5.0.0
Kubernetes Version: v1.36.5
```

`192.168.126.11`, OpenShift Local'ın kendi sanal ağındaki node adresidir; her kurulumda aynıdır. Tam `/readyz?verbose` listesi bu sürümde 44 satırdır; sağlıklı cluster'da `grep` yalnızca son satırı bırakır.

![LAB-09-01 Adım 1: API sağlığı ve cluster tabanı](images/LAB-09-01-adim-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `readyz check passed`: Başarısız (`[-]`) alt kontrol yok; API sunucusu istek almaya hazır.
2. **2 numaralı çerçeve** — `ok`: `/livez` canlılık kontrolü.
3. **3 numaralı çerçeve** — Node satırı: Kubernetes `v1.36.5`, RHCOS `10.2`, CRI-O `1.36.6`. Cluster'ın tabanı bu üç sürümdür.
4. **4 numaralı çerçeve** — `Server Version: 5.0.0`, `Kubernetes Version: v1.36.5`: OpenShift sürümü ve içindeki Kubernetes.

**Doğrulama:** Çalışma sayfasının "Cluster tabanı" bölümüne Kubernetes, RHCOS ve CRI-O sürümlerini yazın. `CONTAINER-RUNTIME` sütunundaki CRI-O alt sürümü Kubernetes alt sürümüyle aynı mı? (Provada: ikisi de `1.36`.)

### Adım 2 — Statik Pod mu, Deployment mı? Sahibine bakın

Her control plane namespace'indeki Pod'ları, **sahiplerini** (`ownerReferences`) gösterecek biçimde listeleyin.

```bash
for ns in openshift-kube-apiserver openshift-etcd openshift-kube-scheduler openshift-kube-controller-manager \
          openshift-apiserver openshift-oauth-apiserver openshift-authentication openshift-controller-manager; do
  echo "== $ns"
  oc get pods -n "$ns" -o custom-columns='NAME:.metadata.name,OWNER:.metadata.ownerReferences[0].kind,PHASE:.status.phase'
done
```

**Açıklama:**

- `for ns in …; do … done`: Aynı komutu sekiz namespace için sırayla çalıştırır. Satır sonundaki `\` komutun bir sonraki satırda devam ettiğini söyler.
- `-o custom-columns='NAME:…,OWNER:…,PHASE:…'`: Yalnızca istediğiniz alanları sütun olarak yazar. `OWNER` sütunu Pod'u kimin "sahiplendiğini" gösterir:
  - `Node` → bu bir **ayna Pod**'dur: asıl Pod'u kubelet, node'daki bir manifest dosyasından başlatmıştır (statik Pod).
  - `ReplicaSet` → Pod bir Deployment'tan gelir; kube-controller-manager oluşturmuştur.
  - `ConfigMap` → `installer-*` ve `revision-pruner-*` gibi kısa ömürlü Pod'lar (Adım 3). Sahipleri `revision-status-<N>` adlı ConfigMap'tir: Operator her revizyonu API'de bu ConfigMap'le kaydeder, installer ve pruner Pod'larını da ona bağlar (`openshift/library-go` `release-4.22`, statik Pod installer ve prune denetleyicileri). Yani bir revizyon, API'de bir ConfigMap olarak yaşar.
- `PHASE`: `Running` uzun ömürlü bileşenler, `Succeeded` (`oc get pods` çıktısında `Completed`) işini bitirmiş installer/pruner Pod'ları.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
== openshift-kube-apiserver
NAME                 OWNER   PHASE
kube-apiserver-crc   Node    Running
== openshift-etcd
NAME       OWNER   PHASE
etcd-crc   Node    Running
== openshift-kube-scheduler
NAME                           OWNER   PHASE
openshift-kube-scheduler-crc   Node    Running
== openshift-kube-controller-manager
NAME                          OWNER       PHASE
kube-controller-manager-crc   Node        Running
revision-pruner-7-crc         ConfigMap   Succeeded
== openshift-apiserver
NAME                         OWNER        PHASE
apiserver-66475fbbcc-9b6s6   ReplicaSet   Running
== openshift-oauth-apiserver
NAME                         OWNER        PHASE
apiserver-67b689d4d4-wszmj   ReplicaSet   Running
== openshift-authentication
NAME                               OWNER        PHASE
oauth-openshift-5c8d86698c-jwqw7   ReplicaSet   Running
== openshift-controller-manager
NAME                                  OWNER        PHASE
controller-manager-694d5494dc-gcj5m   ReplicaSet   Running
```

Provada `installer-*` Pod'u hiç kalmamıştı; yalnızca `openshift-kube-controller-manager`'da bir `revision-pruner-7-crc` vardı. OpenShift Local önceden hazırlanmış bir disk görüntüsünden açıldığı için tamamlanmış installer Pod'larının çoğu görüntüde bulunmaz. Gerçek bir cluster'da, özellikle bir yapılandırma değişikliğinden sonra, `installer-<N>-<node>` Pod'larını `Completed` durumunda görürsünüz.

![LAB-09-01 Adım 2: Pod sahipleri](images/LAB-09-01-adim-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `kube-apiserver-crc  Node`: Sahibi node olan bir ayna Pod; asıl Pod'u kubelet bir manifest dosyasından başlattı (statik Pod). `etcd-crc`, `openshift-kube-scheduler-crc` ve `kube-controller-manager-crc` da aynı biçimdedir.
2. **2 numaralı çerçeve** — `revision-pruner-7-crc  ConfigMap  Succeeded`: Revizyon budayıcısı; sahibi bir `revision-status-<N>` ConfigMap'i, işini bitirmiş.
3. **3 numaralı çerçeve** — `apiserver-…  ReplicaSet`: `openshift-apiserver` bir Deployment'tan gelir. OAuth sunucuları ve `controller-manager` da `ReplicaSet` sahiplidir.

> **Not — Dört bileşenden fazla statik Pod:** Statik Pod yalnızca bu dört namespace'te değildir. Machine Config Operator her control plane node'una `kube-rbac-proxy-crio` adlı bir statik Pod yazar; ayna Pod'u `openshift-machine-config-operator` namespace'inde `kube-rbac-proxy-crio-<node>` adıyla, sahibi `Node` olarak görünür (README 5.3; LAB-09-04 Adım 2).

**Doğrulama:** Çalışma sayfasındaki bileşen tablosunun "Çalışma biçimi" sütununu doldurun. Hangi dört bileşen `Node` sahipli? README 5.3'teki "neden bazıları statik Pod?" açıklamasıyla tutarlı mı?

> **Üretimde bu nasıl olur:** Üç control plane node'lu bir cluster'da her statik Pod bileşeninden **üç** ayna Pod görürsünüz (`kube-apiserver-<cp-0>`, `-<cp-1>`, `-<cp-2>`); Deployment bileşenlerinin de genellikle birden çok kopyası vardır ve kopyalar farklı control plane node'larına dağıtılır.

### Adım 3 — Statik Pod'u kim başlatıyor? Revizyonu izleyin

kube-apiserver'ın şu anki revizyonunu Operator'ın nesnesinden okuyun, sonra aynı numarayı node'daki dosyalarda bulun.

```bash
oc get kubeapiserver cluster -o jsonpath='{"latestAvailableRevision="}{.status.latestAvailableRevision}{"\n"}{range .status.nodeStatuses[*]}{.nodeName}{" current="}{.currentRevision}{" target="}{.targetRevision}{"\n"}{end}'
oc get pods -n openshift-kube-apiserver -l apiserver=true -o jsonpath='{range .items[*]}{.metadata.name}{" revision="}{.metadata.labels.revision}{"\n"}{end}'
oc debug node/"$NODE" -- chroot /host sh -c 'ls -dv /etc/kubernetes/static-pod-resources/kube-apiserver-pod-* | tail -3'
```

**Açıklama:**

- `oc get kubeapiserver cluster`: kube-apiserver **Operator'ının** API nesnesi (`kubeapiserver.operator.openshift.io`). Bir bileşenin Operator'ını yapılandırmanın yolu budur; Pod'lara dokunulmaz.
  - `latestAvailableRevision`: Operator'ın ürettiği en son revizyon.
  - `nodeStatuses[*]`: Her node'un hangi revizyonda olduğu (`currentRevision`) ve hangisine geçeceği (`targetRevision`). Kararlı bir cluster'da ikisi eşittir.
- `-l apiserver=true`: kube-apiserver Pod'larını etiketle seçer; `{.metadata.labels.revision}` Pod'un hangi revizyondan geldiğini gösterir. İki etiket de Operator'ın Pod şablonunda tanımlıdır (`cluster-kube-apiserver-operator` kaynak kodu). Boş dönerse etiketleri `oc get pods -n openshift-kube-apiserver --show-labels` ile görün.
- `oc debug node/"$NODE" -- chroot /host sh -c '…'`: Node'da geçici bir teşhis Pod'u (debug Pod'u) açıp komutu node'un kendi dosya sisteminde çalıştırır (README 5.11). `ls -dv …/kube-apiserver-pod-*` installer Pod'larının yazdığı numaralı revizyon dizinlerini listeler. `-d` dizinin içini değil kendisini yazar; `-v` sayıları **sayısal** sıralar (yoksa `pod-10`, `pod-9`'dan önce gelir ve revizyon 10'u geçince son üç yanlış çıkar). `tail -3` son üçünü gösterir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
latestAvailableRevision=11
crc current=11 target=
kube-apiserver-crc revision=11
Starting pod/crc-debug-zdt89 ...
To use host binaries, run `chroot /host`. Instead, if you need to access host namespaces, run `nsenter -a -t 1`.
/etc/kubernetes/static-pod-resources/kube-apiserver-pod-9
/etc/kubernetes/static-pod-resources/kube-apiserver-pod-10
/etc/kubernetes/static-pod-resources/kube-apiserver-pod-11

Removing debug pod ...
```

Kararlı durumda `target=` boş görünür: kurulum bitince Operator `targetRevision`'ı 0'a çeker ve alan boşsa yazılmaz (`omitempty`; `openshift/library-go` ve `openshift/api` kaynak kodu). Revizyon 10'u geçtiği için `-v` burada gerçekten gereklidir: `pod-9`, `pod-10`, `pod-11` doğru sırada. Provada `oc debug` ilk çağrısıyla birlikte bu adım 28 saniye sürdü.

`Temporary namespace …` satırları **görünmedi**: `kubeadmin`'in etkin projesi `default`'tur ve bu namespace `pod-security.kubernetes.io/enforce=privileged` etiketini taşır, bu yüzden `oc debug` Pod'u doğrudan `default`'ta açılır. `Starting pod/…` satırı da bu sürümde komutu tekrarlamadan `Starting pod/crc-debug-zdt89 ...` biçimindedir. `oc`'nin kendi iletileri standart hataya (stderr) gider.

![LAB-09-01 Adım 3: revizyonun üç kanıtı](images/LAB-09-01-adim-3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `latestAvailableRevision=11` ve `crc current=11 target=`: Operator nesnesi; node en son revizyonda, bekleyen geçiş yok.
2. **2 numaralı çerçeve** — `kube-apiserver-crc revision=11`: Çalışan Pod aynı revizyondan gelmiş (Pod etiketi).
3. **3 numaralı çerçeve** — `Starting pod/crc-debug-…`: `oc debug` node'da geçici bir teşhis Pod'u açtı; geçici namespace oluşturulmadı.
4. **4 numaralı çerçeve** — `kube-apiserver-pod-11`: Node'daki en yüksek numaralı revizyon dizini. Üç kaynak aynı sayıyı söylüyor.

**Doğrulama:** Üç kaynakta (Operator nesnesi, Pod etiketi, node'daki dizin) aynı numarayı görüyor musunuz? Çalışma sayfasına "kube-apiserver revizyonu: __ (üç kanıt)" yazın. Ardından şu soruyu yanıtlayın: **"`/etc/kubernetes/manifests/kube-apiserver-pod.yaml` dosyasını elle düzenleseydim ne olurdu?"** (README 5.3).

> **Uyarı — Salt okunur kalın:** `oc debug node` içinde yalnızca bakın. `/etc/kubernetes` altındaki bir dosyayı değiştirmek control plane'i doğrudan bozar; değişiklik bir sonraki revizyonda da silinir.

### Adım 4 — Operator ↔ operand ↔ ClusterOperator

Her bileşenin Operator'ını ve ClusterOperator satırını bulun.

```bash
oc get deployments -n openshift-kube-apiserver-operator
oc get deployments -n openshift-etcd-operator
oc get deployments -n openshift-authentication-operator
oc get co kube-apiserver etcd kube-scheduler kube-controller-manager openshift-apiserver authentication openshift-controller-manager
```

**Açıklama:**

- `oc get deployments -n …-operator`: Operator'ın kendisi sıradan bir Deployment'tır. API isteklerinize **o** yanıt vermez; operand'ı yönetir.
- `oc get co <ad> …`: Yalnızca adını verdiğiniz ClusterOperator'ları listeler. `authentication` ClusterOperator'ının iki operand namespace'i (`openshift-oauth-apiserver`, `openshift-authentication`) yönettiğine dikkat edin.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME                      READY   UP-TO-DATE   AVAILABLE   AGE
kube-apiserver-operator   1/1     1            1           39d
NAME            READY   UP-TO-DATE   AVAILABLE   AGE
etcd-operator   1/1     1            1           39d
NAME                      READY   UP-TO-DATE   AVAILABLE   AGE
authentication-operator   1/1     1            1           39d
NAME                           VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
kube-apiserver                 5.0.0     True        False         False      39d
etcd                           5.0.0     True        False         False      39d
kube-scheduler                 5.0.0     True        False         False      39d
kube-controller-manager        5.0.0     True        False         False      39d
openshift-apiserver            5.0.0     True        False         False      168m
authentication                 5.0.0     True        False         False      167m
openshift-controller-manager   5.0.0     True        False         False      167m
```

`SINCE` sütunundaki `168m` gibi değerler, instance'ın son `crc start`'ından beri geçen süredir: Deployment olarak çalışan bileşenler her açılışta yeniden koşul değiştirir.

![LAB-09-01 Adım 4: Operator Deployment'ları ve ClusterOperator satırları](images/LAB-09-01-adim-4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `kube-apiserver-operator`: Operator, `-operator` sonekli kendi namespace'inde tek kopyalı sıradan bir Deployment'tır.
2. **2 numaralı çerçeve** — `etcd-operator`: Aynı kalıp etcd için.
3. **3 numaralı çerçeve** — `authentication-operator`: OAuth bileşenlerinin Operator'ı.
4. **4 numaralı çerçeve** — `authentication` satırı: Tek bir ClusterOperator, iki operand namespace'ini (`openshift-oauth-apiserver`, `openshift-authentication`) temsil eder.

**Doğrulama:** Çalışma sayfasının "Operator namespace'i" ve "ClusterOperator" sütunlarını doldurun. Yedi bileşen (sekiz operand namespace'i) var ama kaç ClusterOperator satırı? Neden?

> **Not — Bütün liste kaç satır?** `oc get co --no-headers | wc -l` provada (OpenShift Local 5.0.0, izleme açık) **25** satır verdi. Bu sayı capability'lere ve OpenShift Local'ın override'larına bağlıdır; bütün capability'leri açık gerçek bir cluster'da liste daha uzundur (LAB-09-03 Adım 5).
>
> ![LAB-09-01: OpenShift Local 5.0.0'da 25 ClusterOperator](images/LAB-09-01-co-sayisi.png)
>
> 1. **1 numaralı çerçeve** — `25`: ClusterOperator satır sayısı.
> 2. **2 numaralı çerçeve** — `authentication`.
> 3. **3 numaralı çerçeve** — `etcd`.
> 4. **4 numaralı çerçeve** — `kube-apiserver`, `kube-controller-manager`, `kube-scheduler`.
> 5. **5 numaralı çerçeve** — `openshift-apiserver`, `openshift-controller-manager`. Bu yedisi labdaki control plane ClusterOperator'larıdır; listenin geri kalanı ağ, ingress, konsol, izleme gibi platform bileşenleridir.

### Adım 5 — etcd: kaç üye, lider kim?

```bash
ETCD_POD=$(oc get pods -n openshift-etcd -l k8s-app=etcd -o jsonpath='{.items[0].metadata.name}')
echo "$ETCD_POD"
oc rsh -n openshift-etcd -c etcdctl "$ETCD_POD" etcdctl endpoint status --cluster -w table
```

**Açıklama:**

- `-l k8s-app=etcd`: etcd Pod'larını etiketle seçer (OpenShift'in etcd belgeleri bu etiketi kullanır).
- `oc rsh -n openshift-etcd -c etcdctl POD etcdctl …`: etcd Pod'undaki `etcdctl` container'ında komut çalıştırır; sertifika ortam değişkenleri orada hazırdır.
- `endpoint status --cluster -w table`: `--cluster` üye listesinden **bütün** üyelerin uç noktalarını bulur ve her biri için durum yazar. `IS LEADER` sütunu lideri, `RAFT TERM` kaçıncı seçim döneminde olunduğunu, `DB SIZE` veritabanı boyutunu, `QUOTA` veritabanının büyüyebileceği üst sınırı gösterir. OpenShift'in varsayılan sınırı 8 GiB'tır; `etcdctl` bunu ondalık birimle `8.6 GB` yazar (README 5.14). LAB-16-05'teki `member list` / `endpoint health` "kaç üye var, sağlıklı mı?" sorusunu yanıtlıyordu; bu komut "**lider kim** ve üyeler aynı noktada mı (`RAFT INDEX`)?" sorusunu yanıtlar.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; tek üye):**

```text
etcd-crc
+-----------------------------+------------------+---------+-----------------+---------+--------+-----------------------+--------+-----------+------------+-----------+------------+--------------------+--------+--------------------------+-------------------+
|          ENDPOINT           |        ID        | VERSION | STORAGE VERSION | DB SIZE | IN USE | PERCENTAGE NOT IN USE | QUOTA  | IS LEADER | IS LEARNER | RAFT TERM | RAFT INDEX | RAFT APPLIED INDEX | ERRORS | DOWNGRADE TARGET VERSION | DOWNGRADE ENABLED |
+-----------------------------+------------------+---------+-----------------+---------+--------+-----------------------+--------+-----------+------------+-----------+------------+--------------------+--------+--------------------------+-------------------+
| https://192.168.126.11:2379 | d44fc94b15474c4c |  3.6.13 |           3.6.0 |   81 MB |  45 MB |                   45% | 8.6 GB |      true |      false |        11 |      82943 |              82943 |        |                          |             false |
+-----------------------------+------------------+---------+-----------------+---------+--------+-----------------------+--------+-----------+------------+-----------+------------+--------------------+--------+--------------------------+-------------------+
```

`oc rsh` etkileşimsiz bir oturumda da (TTY olmadan) sorunsuz çalıştı.

![LAB-09-01 Adım 5: etcd endpoint status](images/LAB-09-01-adim-5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `etcd-crc`: Etiketle bulunan tek etcd Pod'u.
2. **2 numaralı çerçeve** — Tek satır: etcd `3.6.13`, `QUOTA 8.6 GB` (8 GiB varsayılan), `IS LEADER true` (tek üye kendi lideridir), `RAFT TERM 11`, `RAFT INDEX` = `RAFT APPLIED INDEX` = `82943`.

**Örnek çıktı (üç control plane node'lu bir cluster — temsilîdir; ENV-07/ENV-08 kanıtı gelene kadar gerçek bir çalıştırmadan alınmamıştır):**

```text
+-----------------------------+----+---------+-----------------+---------+--------+-----------------------+--------+-----------+------------+-----------+------------+--------------------+--------+--------------------------+-------------------+
|           ENDPOINT          | ID | VERSION | STORAGE VERSION | DB SIZE | IN USE | PERCENTAGE NOT IN USE | QUOTA  | IS LEADER | IS LEARNER | RAFT TERM | RAFT INDEX | RAFT APPLIED INDEX | ERRORS | DOWNGRADE TARGET VERSION | DOWNGRADE ENABLED |
+-----------------------------+----+---------+-----------------+---------+--------+-----------------------+--------+-----------+------------+-----------+------------+--------------------+--------+--------------------------+-------------------+
| https://192.168.100.11:2379 |  … |   3.6.… |           3.6.… |    … MB |   … MB |                    …% | 8.6 GB |     false |      false |         4 |     285412 |             285412 |        |                          |             false |
| https://192.168.100.12:2379 |  … |   3.6.… |           3.6.… |    … MB |   … MB |                    …% | 8.6 GB |      true |      false |         4 |     285412 |             285412 |        |                          |             false |
| https://192.168.100.13:2379 |  … |   3.6.… |           3.6.… |    … MB |   … MB |                    …% | 8.6 GB |     false |      false |         4 |     285412 |             285412 |        |                          |             false |
+-----------------------------+----+---------+-----------------+---------+--------+-----------------------+--------+-----------+------------+-----------+------------+--------------------+--------+--------------------------+-------------------+
```

Tablo, OpenShift 4.22 ve 5.0 ile gelen etcd 3.6'nın `etcdctl` biçimidir (16 sütun; `openshift/etcd` kaynak kodu). Belgedeki (`etcd-defrag.adoc`) örnek etcd 3.5 döneminden kaldığı için daha az sütun gösterir. IP adresleri kursun M18 örnek ağından, diğer değerler temsilîdir. Tablo çok geniştir; terminalde satırlar kayabilir.

**Doğrulama:** Çalışma sayfasına yazın: üye sayısı, lider, README 5.4'teki tabloya göre tolerans. İki çıktıyı karşılaştırın: üç üyede bütün satırların `RAFT TERM` ve `RAFT INDEX` değerleri aynıysa bu ne anlama gelir? Lider düşerse `RAFT TERM` ne olur?

> **Uyarı:** `etcdctl` ile **yalnızca** `member list`, `endpoint health`, `endpoint status` çalıştırın. `put`, `del`, `defrag`, `snapshot restore` bu labın kapsamı dışındadır ve cluster'ı bozabilir.

### Adım 6 — Liderlik kayıtları ve node kalp atışları

```bash
oc get lease -n openshift-kube-scheduler
oc get lease -n kube-system
oc get lease -n kube-node-lease
```

**Açıklama:**

- `oc get lease -n openshift-kube-scheduler`: kube-scheduler'ın liderlik kaydı. OpenShift'in scheduler yapılandırması liderlik kaydını bu namespace'te tutar. `HOLDER` sütunu lider kopyanın kimliğidir.
- `oc get lease -n kube-system`: kube-controller-manager'ın liderlik kaydı `kube-system/kube-controller-manager`'dır; OpenShift'in KCM Operator'ı Kubernetes'in varsayılan konumunu değiştirmez (`cluster-kube-controller-manager-operator` kaynak kodu). Bu namespace'te API sunucularının kimlik kayıtları (`apiserver-…`) da listelenir; onlar liderlik kaydı değildir.
- `oc get lease -n kube-node-lease`: Her node için bir `Lease`; kubelet'in kalp atışı.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME                            HOLDER                                     AGE
cert-recovery-controller-lock   crc_95d826a0-0002-4539-aa6c-ff1d838b05a6   169m
kube-scheduler                  crc_b996934f-9aa8-41ef-8cee-520c3496e3c1   169m
NAME                                   HOLDER                                                                      AGE
apiserver-yz2phfmetulqy4pemhbirhdnii   apiserver-yz2phfmetulqy4pemhbirhdnii_c144d2ed-5ab8-470f-bb70-1426c2c90beb   169m
kube-controller-manager                crc_cd9a7b58-4d59-4070-9b81-27968ab55008                                    169m
NAME   HOLDER   AGE
crc    crc      169m
```

`HOLDER` biçimi `<node>_<rastgele kimlik>`'tir. `openshift-kube-scheduler`'da ikinci bir kayıt da vardır: `cert-recovery-controller-lock`, scheduler Pod'u içindeki sertifika kurtarma denetleyicisinin liderlik kaydıdır; scheduler'ın kendi liderliği `kube-scheduler` kaydıdır.

![LAB-09-01 Adım 6: Lease kayıtları](images/LAB-09-01-adim-6.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `kube-scheduler`: Scheduler'ın liderlik kaydı; lider, `crc` node'undaki kopya.
2. **2 numaralı çerçeve** — `apiserver-…` ve `kube-controller-manager`: Birincisi API sunucusunun kimlik kaydıdır (liderlik değil); ikincisi KCM'nin liderlik kaydı.
3. **3 numaralı çerçeve** — `crc  crc`: Node'un kalp atışı; kubelet bu `Lease`'i düzenli yeniler.

**Doğrulama:** Tek node'da her liderlik kaydının bir tek adayı vardır. Çalışma sayfasına "Üç control plane'de kaç aday olurdu, lider düşerse ne olur?" sorusunun yanıtını yazın (README 5.8).

### Adım 7 — Hangi API'yi hangi sunucu sunuyor?

```bash
oc get apiservices | grep -v Local
oc get apiservices v1.route.openshift.io -o jsonpath='{.spec.service.namespace}{"/"}{.spec.service.name}{"\n"}'
oc api-resources --api-group=route.openshift.io
```

**Açıklama:**

- `oc get apiservices`: kube-apiserver'ın bildiği bütün API grup/sürümleri. `SERVICE` sütunu `Local` olanları kube-apiserver kendisi sunar (yerleşik veya CRD). `grep -v Local` yalnızca **toplanmış** API'leri, yani başka bir API sunucusuna aktarılanları bırakır.
- `-o jsonpath='{.spec.service…}'`: `route.openshift.io/v1` isteklerinin hangi namespace'teki hangi Service'e aktarıldığını gösterir.
- `oc api-resources --api-group=route.openshift.io`: Bu gruptaki kaynak türleri.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME                                          SERVICE                                                      AVAILABLE   AGE
v1.apps.openshift.io                          openshift-apiserver/api                                      True        39d
v1.authorization.openshift.io                 openshift-apiserver/api                                      True        39d
v1.build.openshift.io                         openshift-apiserver/api                                      True        39d
v1.image.openshift.io                         openshift-apiserver/api                                      True        39d
v1.oauth.openshift.io                         openshift-oauth-apiserver/api                                True        39d
v1.packages.operators.coreos.com              openshift-operator-lifecycle-manager/packageserver-service   True        39d
v1.project.openshift.io                       openshift-apiserver/api                                      True        39d
v1.quota.openshift.io                         openshift-apiserver/api                                      True        39d
v1.route.openshift.io                         openshift-apiserver/api                                      True        39d
v1.security.openshift.io                      openshift-apiserver/api                                      True        39d
v1.template.openshift.io                      openshift-apiserver/api                                      True        39d
v1.user.openshift.io                          openshift-oauth-apiserver/api                                True        39d
v1beta1.metrics.k8s.io                        openshift-monitoring/metrics-server                          True        165m
openshift-apiserver/api
NAME     SHORTNAMES   APIVERSION              NAMESPACED   KIND
routes                route.openshift.io/v1   true         Route
```

OpenShift Local 5.0.0'da (izleme açık) 13 toplanmış API vardır: 10'unu `openshift-apiserver`, 2'sini (`oauth`, `user`) `openshift-oauth-apiserver`, birini OLM'in `packageserver`'ı, birini izleme yığınının `metrics-server`'ı sunar. Liste capability'lere ve izlemenin açık olup olmamasına bağlıdır.

![LAB-09-01 Adım 7: toplanmış API'ler](images/LAB-09-01-adim-7.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `v1.oauth.openshift.io` → `openshift-oauth-apiserver/api` ve `v1.packages.operators.coreos.com` → OLM'in `packageserver-service`'i: İkisi de kube-apiserver dışındaki API sunucularıdır.
2. **2 numaralı çerçeve** — `v1.route.openshift.io` → `openshift-apiserver/api`: Route'ları ve diğer çoğu OpenShift grubunu `openshift-apiserver` sunar.
3. **3 numaralı çerçeve** — `v1.user.openshift.io` yine OAuth API sunucusunda; `v1beta1.metrics.k8s.io` izleme yığınının `metrics-server`'ında (`oc adm top` buradan beslenir).
4. **4 numaralı çerçeve** — `openshift-apiserver/api`: `route.openshift.io/v1` isteklerinin gittiği Service.

**Doğrulama:** Çalışma sayfasına yazın: `openshift-apiserver` Pod'ları çökseydi `oc get pods` çalışır mıydı? `oc get routes`? `oc get users`? Neden? (README 5.5)

## Sonuç Doğrulaması

- [ ] `~/m09/lab-09-01/component-map.md`: bileşen tablosunun 7 satırı (namespace, çalışma biçimi, Operator namespace'i, ClusterOperator) kendi çıktılarınızla dolu.
- [ ] Cluster tabanı (Kubernetes, RHCOS, CRI-O sürümleri) yazılı.
- [ ] kube-apiserver revizyonu üç kanıtla yazılı.
- [ ] etcd üye sayısı, lider ve tolerans yazılı; 3 üyeli örnekle karşılaştırma sorusu yanıtlı.
- [ ] Toplanmış API sorusu yanıtlı.
- [ ] Çalışma sayfasında sır yok (token, parola).

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `Error from server (Forbidden)` | `developer` ile girilmiş | `oc login -u kubeadmin https://api.crc.testing:6443` |
| `oc debug node/` boş node adıyla hata veriyor | `NODE` değişkeni yeni terminalde kayboldu | Ön kontroldeki `NODE=$(…)` satırını tekrar çalıştırın |
| `oc debug` uzun süre `Starting pod` bekliyor | Araç image'ı ilk kez çekiliyor veya node bellek baskısında | Bekleyin; `oc get events -A --sort-by=.lastTimestamp \| tail` |
| Adım 2'de `OWNER` sütununda her şey `<none>` | `custom-columns` ifadesinde tırnak eksik | Komutu tırnaklarıyla birlikte aynen kopyalayın |
| Adım 3'te revizyon satırı boş | `apiserver=true` etiketi bu sürümde farklı | `oc get pods -n openshift-kube-apiserver --show-labels` ile etiketlere bakın |
| `oc rsh … -c etcdctl`: `container etcdctl not found` | Container adı farklı | `oc get pod "$ETCD_POD" -n openshift-etcd -o jsonpath='{.spec.containers[*].name}'` |
| `ETCD_POD` boş | Etiket eşleşmedi veya etcd Pod'u yeniden başlıyor | `oc get pods -n openshift-etcd --show-labels`; adı elle yazın |
| `openshift-*-operator` namespace'inde operand'ı arıyorsunuz | Operator ve operand namespace'leri karıştı | Operand namespace'inin adında `-operator` yoktur (README 5.2) |

## Temizlik

Bu lab kalıcı nesne oluşturmaz. `oc debug` Pod'larının ve geçici namespace'lerinin silindiğini doğrulayın:

```bash
oc get namespaces | grep openshift-debug || echo "no debug namespaces left"
```

**Açıklama:** Etkin projede Pod Security `enforce=privileged` etiketi yoksa `oc debug node` `openshift-debug-` ile başlayan geçici bir namespace oluşturur ve iş bitince siler. Bir namespace `Terminating` durumunda kaldıysa birkaç saniye bekleyip tekrar bakın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
no debug namespaces left
```

![LAB-09-01 Temizlik: geçici namespace kalmadı](images/LAB-09-01-temizlik.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `no debug namespaces left`: `oc debug` geride namespace bırakmadı (provada zaten `default`'ta çalıştı).

Oturumu kapatacaksanız `crc stop` ve GCP VM'ini durdurun (ENV-01 H.2).

## Challenge

1. **Kendi revizyonunuz değil, bileşenin revizyonu:** Adım 3'ü `kubescheduler cluster`, `kubecontrollermanager cluster` ve `etcd cluster` nesneleri için tekrarlayın. Dört bileşenin revizyon numaraları neden farklı? Revizyon numarası en yüksek olan hangisi ve bu neyi düşündürür?
2. **Kayıp halka:** `oc get pods -n openshift-kube-apiserver` çıktısında `installer-*` Pod'larından kaç tane var? Neden hepsi değil de yalnızca son birkaçı duruyor? (İpucu: `revision-pruner`.)
3. **4.22 ↔ 5.0:** Diğer sürümde de cluster'ınız varsa Adım 1 ve Adım 7'yi orada tekrarlayın. Taban sürümler ve toplanmış API listesi nasıl değişiyor?

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~10 dk, Adım 3 ~6 dk (ilk `oc debug` beklemesi dahil değil), Adım 4–5 ~9 dk, Adım 6–7 ~7 dk, çalışma sayfası ~3 dk. S2'nin "statik Pod" anlatımı Adım 3'teki `oc debug` beklemesine denk getirilebilir.
- **Vurgulanacak noktalar:** (1) Sahiplik (`ownerReferences`) çalışma biçimini söyler: `Node` = statik Pod, `ReplicaSet` = Deployment. (2) Operator namespace'i ≠ operand namespace'i. (3) Revizyon üç yerde aynı numaradır: Operator nesnesi, Pod etiketi, node'daki dizin. (4) Tek üyeli etcd = HA yok.
- **Takılma noktaları:** `NODE` ve `ETCD_POD` değişkenlerinin yeni terminalde kaybolması; `custom-columns` tırnakları; `-operator` namespace'inde operand aramak; `oc debug` içinde node'da değişiklik yapma isteği (engelleyin).
- **3 üyeli çıktı:** Sınıfta "Örnek çıktı" etiketini sözlü olarak da vurgulayın; ENV-07/ENV-08 kanıtı gelince bu blok gerçek çıktıyla değiştirilecek.
- **Provadan (2026-12-10):** `oc debug` `default` namespace'inde açıldığı için `Temporary namespace` satırları görünmez; öğrenci bunu sorarsa Pod Security etiketini (`oc get ns default --show-labels`) gösterin. `installer-*` Pod'u bulamayan öğrenciye OpenShift Local'ın hazır disk görüntüsünü hatırlatın; `revision-pruner-7-crc` `ConfigMap` sahipliğini göstermek için yeterlidir. İlk `oc debug` çağrısı ~28 sn sürdü.
- **Sınıf ortamı:** Her öğrenci kendi instance'ında cluster-admin'dir. Paylaşımlı bir cluster'da bu lab yalnızca eğitmen demosu olarak yapılır; öğrenciler çalışma sayfasını eğitmenin ekranından doldurur.
- Model çalışma sayfası ve challenge yanıtları: `instructor/challenge-solutions.md`. Zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): geçti (Ön kontrol, Adım 1–7, temizlik; Challenge 1–2 de çalıştırıldı). 4.22.14 ve 3 üyeli etcd prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0 (Kubernetes v1.36.5), tek node, izleme açık, `kubeadmin` (`crc-admin` context'i) |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-09-01-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | Komutlar `oc` ve OpenShift belgelerine göre yazıldı. Kaynaktan kapatıldı (2026-12-08): installer/pruner sahibi `ConfigMap`; `apiserver=true` ve `revision` etiketleri; kararlı durumda boş `targetRevision`; `kube-system/kube-controller-manager` `Lease`'i |
| Provada kapanan maddeler | Node adı `crc`; Kubernetes `v1.36.5`, RHCOS `10.2.20261027-0`, CRI-O `1.36.6`; revizyon üç kaynakta 11 (`ls -dv` 9/10/11 doğru sıraladı); `target=` boş; etcd `3.6.13`, `QUOTA 8.6 GB`, tek üye lider; `HOLDER` biçimi `crc_<uuid>`; 13 toplanmış API; ClusterOperator sayısı 25 (OpenShift Local 5.0.0, izleme açık; tam cluster'da farklı) |
| Provada farklı çıkan | `installer-*` Pod'u kalmamış (yalnızca `revision-pruner-7-crc`); `oc debug` geçici namespace açmadı (`default` privileged) ve `Starting pod/… ...` satırı komutu tekrarlamıyor; `openshift-kube-scheduler`'da ek `cert-recovery-controller-lock` `Lease`'i. Metin buna göre güncellendi |

## Kaynaklar

- Control plane servisleri, statik Pod namespace'leri, 3/4/5 control plane: `openshift-docs` `enterprise-5.0` → `modules/architecture-machine-roles.adoc` — 2026-12-08
- etcd `endpoint status --cluster -w table` ve `IS LEADER`: `modules/etcd-defrag.adoc`; etcd 3.6 tablo sütunları: `openshift/etcd` `openshift-4.22`/`openshift-5.0` → `etcdctl/ctlv3/command/printer.go` — 2026-12-08
- installer/pruner sahipliği ve revizyon budama: `openshift/library-go` `release-4.22` → `pkg/operator/staticpod/controller/installer/installer_controller.go`, `…/prune/prune_controller.go` — 2026-12-08
- kube-controller-manager liderlik kaydı: `openshift/cluster-kube-controller-manager-operator` `release-4.22` → `bindata/assets/config/defaultconfig.yaml` — 2026-12-08
- Scheduler liderlik namespace'i: `openshift/cluster-kube-scheduler-operator` `release-4.22` → `bindata/assets/config/defaultconfig.yaml` — 2026-12-08
- `oc debug` iletileri ve geçici namespace: `openshift/oc` `release-4.22` → `pkg/cli/debug/debug.go` — 2026-12-08
- API sağlık uç noktaları: <https://kubernetes.io/docs/reference/using-api/health-checks/> — 2026-12-08
- Statik Pod'lar ve ayna Pod'lar: <https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/> — 2026-12-08
