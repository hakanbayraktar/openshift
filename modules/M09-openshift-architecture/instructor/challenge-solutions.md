# M09 — Challenge Çözümleri ve Cevap Anahtarı

Bu dosya M09 lablarındaki challenge sorularının model yanıtlarını, LAB-09-01 çalışma sayfasının beklenen doldurulmuş halini, LAB-09-05'in cevap anahtarını ve elle kurulum manifest'lerini, README 14'teki mülakat sorularının model yanıtlarını içerir. Öğrencilere dağıtılmaz.

> **Not — Durum:** Hiçbir yanıt gerçek bir çalıştırmayla doğrulanmadı (`DOCUMENTED`). Çıktı parçaları "Örnek çıktı"dır. Yanıtlar resmî belgelere ve kaynak koda dayanır; "doğrulanmalı" işaretli maddeler ilk provada (T-259) kesinleşecek ve `field-notes.md`'ye işlenecektir. Öğrencinin gözlemi bu dosyadan farklıysa ve kanıtı varsa, öğrencinin gözlemi doğrudur: dosyayı güncelleyin.

## İçindekiler

1. LAB-09-01 — Çalışma sayfası ve challenge
2. LAB-09-02 — Challenge
3. LAB-09-03 — Adım 6 sınıflandırma ve challenge
4. LAB-09-04 — Challenge
5. LAB-09-05 — Cevap anahtarı
6. Mülakat soruları (README 14) — model yanıtlar
7. Ek A — LAB-09-05 elle kurulum manifest'leri

---

## 1. LAB-09-01 — Çalışma sayfası ve challenge

### 1.1 Bileşen tablosu (beklenen)

| # | Bileşen | Operand namespace'i | Çalışma biçimi (`OWNER`) | Operator namespace'i | `ClusterOperator` | Bozulursa ilk belirti |
|---|---|---|---|---|---|---|
| 1 | kube-apiserver | `openshift-kube-apiserver` | Statik Pod (`Node/<node>`) | `openshift-kube-apiserver-operator` | `kube-apiserver` | `oc` komutları zaman aşımı / `connection refused`; her şey durur |
| 2 | etcd | `openshift-etcd` | Statik Pod (`Node/<node>`) | `openshift-etcd-operator` | `etcd` | API yazmaları başarısız; `/readyz`'de `[-]etcd` |
| 3 | kube-scheduler | `openshift-kube-scheduler` | Statik Pod (`Node/<node>`) | `openshift-kube-scheduler-operator` | `kube-scheduler` | Yeni Pod'lar `Pending`, **event yok** |
| 4 | kube-controller-manager | `openshift-kube-controller-manager` | Statik Pod (`Node/<node>`) | `openshift-kube-controller-manager-operator` | `kube-controller-manager` | Deployment var, ReplicaSet/Pod oluşmuyor; Service'in EndpointSlice'ı güncellenmiyor |
| 5 | openshift-apiserver | `openshift-apiserver` | Deployment (`ReplicaSet/…`) | `openshift-apiserver-operator` | `openshift-apiserver` | `oc get routes`, `oc new-project` hata verir; çekirdek Kubernetes API'leri çalışır |
| 6 | OAuth API server + OAuth server | `openshift-oauth-apiserver`, `openshift-authentication` | Deployment | `openshift-authentication-operator` | `authentication` | `oc login` ve Web Console girişi başarısız; mevcut token'lar bir süre çalışır |
| 7 | openshift-controller-manager | `openshift-controller-manager` | Deployment | `openshift-controller-manager-operator` | `openshift-controller-manager` | OpenShift'e özgü controller'lar (ör. build, image stream tetikleri) çalışmaz |

**"Kaç bileşen, kaç ClusterOperator satırı? Neden farklı?"** 7 bileşen satırı (8 operand namespace'i), 7 ClusterOperator. OAuth API server ile OAuth server iki ayrı operand, tek Operator (`authentication`). Bir ClusterOperator, bir Operator'ın **raporudur**; birden çok operand'ı kapsayabilir. Ayrıca `oc get co` listesinde control plane dışında da onlarca satır vardır (ingress, network, console …).

> **Not:** OpenShift Local'da node adı `crc` olması beklenir (doğrulanmalı); `OWNER` sütununda `Node/crc` görülür. `installer-*` ve `revision-pruner-*` Pod'larının sahibi `ConfigMap`'tir (`revision-status-<N>`; `openshift/library-go` kaynak kodu): revizyon API'de bir ConfigMap olarak yaşar. Operator Deployment adları (`kube-apiserver-operator`, `etcd-operator`, `authentication-operator` …) Operator depolarının manifest'lerinden doğrulandı; Pod adları ilk provada kesinleşecek.

### 1.2 Revizyon

- `latestAvailableRevision`, `currentRevision` ve Pod etiketi `revision` aynı sayı olmalı; node'daki en büyük `kube-apiserver-pod-N` dizini de aynı N'dir (`ls -dv` sayısal sıralar; `-v` olmadan revizyon 10'u geçince `tail -3` yanlış dizinleri gösterir). Kararlı durumda `targetRevision` 0'dır ve `omitempty` olduğu için `target=` boş görünür. Farklıysa bir revizyon devreye alınıyordur (`targetRevision` > `currentRevision`) — `oc get co kube-apiserver` `Progressing=True` gösterir.
- **"`/etc/kubernetes/manifests/kube-apiserver-pod.yaml` dosyasını elle düzenleseydim?"** Kubelet değişikliği hemen uygular (statik Pod'u yeniden başlatır), ama dosya Operator'ın yönettiği bir revizyonun kopyasıdır: bir sonraki revizyonda installer Pod dosyayı yeniden yazar ve değişiklik kaybolur. Hatalı bir düzenleme API sunucusunu başlatılamaz hale getirir; tek node'da cluster'a erişim kesilir. Desteklenmez; yapılandırma `kubeapiserver`/`apiserver` nesneleri üzerinden yapılır (M10+).

### 1.3 etcd

- OpenShift Local: 1 üye, lider kendisi, tolerans 0. `RAFT TERM` küçük bir sayıdır (instance her açıldığında artabilir — doğrulanmalı).
- **"Üç üyede `RAFT INDEX` aynıysa?"** Bütün üyeler aynı kaydı uygulamış, kopyalama gecikmesi yok. Bir üyenin index'i geride kalıyorsa o üye yavaş (disk, ağ) veya yeni katılmış.
- **"Lider düşerse `RAFT TERM`?"** Yeni seçim yapılır, term bir (veya daha fazla) artar; yeni lider `IS LEADER=true` olur.

### 1.4 Liderlik ve kalp atışı

| `Lease` | Namespace | `HOLDER` (beklenen biçim) |
|---|---|---|
| `kube-scheduler` | `openshift-kube-scheduler` | `<node>_<uuid>` |
| `kube-controller-manager` | `kube-system` (KCM Operator'ı upstream varsayılanı değiştirmez; kaynaktan doğrulandı) | `<node>_<uuid>` (biçim provada gözlenecek) |
| node | `kube-node-lease` | `<node>` |

**"Üç control plane'de kaç aday, lider düşerse?"** Her bileşenin üç kopyası aday; biri lider, ikisi bekler. Lider `Lease`'i yenilemeyi bırakınca süre dolar ve bir bekleyen kopya `Lease`'i alır. Bu süre boyunca o bileşenin işi (ör. zamanlama) kısa süre durur; çalışan Pod'lar etkilenmez.

### 1.5 Toplanmış API'ler

| API grubu | Sunan Service |
|---|---|
| `route.openshift.io`, `project.openshift.io`, `apps.openshift.io` (ve diğer `*.openshift.io` grupların çoğu) | `openshift-apiserver/api` |
| `oauth.openshift.io`, `user.openshift.io` | `openshift-oauth-apiserver/api` |
| `apps`, `v1` (çekirdek) vb. | `Local` (kube-apiserver'ın kendisi) |

`packages.operators.coreos.com` → OLM'in `packageserver`'ı ve `metrics.k8s.io` → izleme yığını da toplanmış API olarak görülebilir (cluster'a ve capability'lere göre; doğrulanmalı).

### 1.6 Challenge

1. **Revizyon numaraları neden farklı?** Her statik Pod Operator'ı kendi revizyonunu bağımsız üretir: bileşenin girdileri (yapılandırma, sertifika, gözlemlenen cluster ayarları) her değiştiğinde yeni bir revizyon açılır. `kube-apiserver` genellikle en yüksektir; çünkü en çok girdisi olan bileşendir (sertifika dönüşleri, OAuth, ağ, proxy, audit ayarları …). Yüksek numara "bozuk" demek değildir; bileşenin yapılandırmasının sık değiştiğini düşündürür. OpenShift Local'da bundle üretimindeki revizyonlar da sayıya dahildir.
2. **Neden yalnızca son birkaç `installer-*` Pod'u?** Statik Pod Operator'ları eski revizyonları budar: `revision-pruner-*` Pod'ları node'daki eski `static-pod-resources/*-pod-N` dizinlerini, Operator da API'deki eski revizyon nesnelerini temizler. Sınır Operator nesnesinin `spec.succeededRevisionLimit` / `spec.failedRevisionLimit` alanlarıdır; ayarlanmamışsa ikisi de **5**'tir (`openshift/api` `operator/v1/types.go`, `StaticPodOperatorSpec`; `openshift/library-go` `prune_controller.go`, kaynaktan doğrulandı). Tamamlanmış installer Pod'larının kaçının kaldığı provada gözlenecek.
3. **4.22 ↔ 5.0:** Adım 1: Kubernetes `v1.35.x` ↔ `v1.36.x`; `OS-IMAGE` RHCOS 9.8 tabanlı ↔ RHCOS 10.2 tabanlı; CRI-O sürümü Kubernetes küçük sürümünü izler (`1.35.x` ↔ `1.36.x`; doğrulanmalı). Adım 7: toplanmış API listesinin aynı olması beklenir; fark çıkarsa capability farkından olabilir (doğrulanmalı).

---

## 2. LAB-09-02 — Challenge

1. **Kota ve `scale`:** `oc scale` komutu başarılı döner (yalnızca Deployment'ın `replicas` alanını değiştirir; bu istek kotaya takılmaz). İkinci Pod'u ReplicaSet controller oluşturmaya çalışır ve admission (`ResourceQuota`, validating) reddeder. Hata **ReplicaSet'in event'lerinde** görünür:

   ```bash
   oc describe rs -l app=journey -n "$PROJECT" | grep -A3 FailedCreate
   oc get events -n "$PROJECT" --field-selector reason=FailedCreate
   ```

   **Örnek çıktı:**

   ```text
   Warning  FailedCreate  …  replicaset-controller  Error creating: pods "journey-…" is forbidden: exceeded quota: m09-quota, requested: pods=1, used: pods=1, limited: pods=1
   ```

   İleti şablonu `exceeded quota: %s, requested: %s, used: %s, limited: %s` Kubernetes kaynak kodundan doğrulandı; tam metin doğrulanmalı. **Fark:** Adım 9'da isteği yapan öğrencinin kendisiydi, ret komut çıktısına geldi. Burada isteği yapan controller'dır; öğrenci reddi ancak controller'ın nesnesine bakarak görür. Bu, "Deployment var, Pod yok" belirtisinin kaynağıdır (LAB-09-05 Bilet #2). Challenge sonrası kotayı silmeyi hatırlatın (proje silinince zaten gider).
2. **`--dry-run=server` ↔ `client`:** `--dry-run=server` reddedilir: istek API sunucusuna gider, authn, authz ve **bütün admission zinciri** çalışır, yalnızca etcd'ye yazılmaz. `--dry-run=client` reddedilmez: istek hiç sunucuya gitmez, yalnızca istemci tarafında nesne yazdırılır. Ders: admission kurallarını denemek için `--dry-run=server` kullanılır.
3. **SCC 4.22 ↔ 5.0:** İki sürümde de Deployment Pod'u `restricted-v2` alır ve `securityContext` aynıdır (`allowPrivilegeEscalation: false`, `capabilities.drop: [ALL]`, `runAsNonRoot: true`, `runAsUser` projenin aralığından, `seccompProfile: RuntimeDefault`). Belge iki dalda aynı SCC tablosunu verir; yeni kurulumlarda `restricted-v3` de tanımlıdır (`hostUsers: false` zorunlu). SCC eşleştiricisi `hostUsers` boş veya `true` olan Pod'a `restricted-v3`'ü uygulamaz; bu yüzden `hostUsers` belirtmeyen Pod `restricted-v2` alır (`openshift/apiserver-library-go` `release-4.22` ve `release-5.0`, `sccmatching/provider.go`; README 5.7 notu). Gözlem provada kaydedilir.

---

## 3. LAB-09-03 — Adım 6 sınıflandırma ve challenge

### 3.1 Adım 6 tablosu

| # | Bileşen | CVO mu, OLM mi? | Kanıt |
|---|---|---|---|
| 1 | etcd | CVO | `oc get co etcd` satırı var; Operator release image'dan gelir (`oc adm release info` listesinde `cluster-etcd-operator`) |
| 2 | Web Console | CVO (capability `Console`) | `oc get co console`; capability kapalı bir cluster'da bu satır olmaz |
| 3 | `packageserver` | OLM'in **kendi** parçası; OLM'i CVO kurar | En güçlü kanıt: `oc get co operator-lifecycle-manager-packageserver` satırı vardır (belge: `cluster-operators-ref-olm-list.adoc`). CSV olarak görünür (`oc get csv -A`) ama abonelik (`Subscription`) yoktur; release image ile gelir. "CSV görünüyor, demek ki OLM ile kurulmuş eklenti" sonucu **yanlıştır**. Kabul edilebilir yanıt: "CVO'nun getirdiği OLM bileşeni" |
| 4 | OpenShift Virtualization | OLM | Kurulu değil. Kurulum: OperatorHub/`Subscription` → `ClusterServiceVersion` → Operator; `oc get co`'da satırı olmaz, durumu `oc get csv -n openshift-cnv` ve kendi CR'si (`HyperConverged`) ile okunur (M-Virtualization modülleri) |
| 5 | Ingress (router) | CVO | `oc get co ingress`; operand `openshift-ingress` namespace'inde |

### 3.2 Challenge

1. **En yavaş Operator:** Sabit bir doğru yanıt yoktur; cluster'a ve açılış anına bağlıdır. Değerlendirilecek olan akıl yürütmedir: başka Operator'lara bağımlı olanlar (ör. `console` → `authentication` ve `ingress`; `authentication` → `ingress` ve `openshift-apiserver`; `monitoring` → depolama ve ağ) genellikle en son kararlı hale gelir. OpenShift Local'da instance her açıldığında birçok Operator aynı dakikalarda geçiş yapar; sıra bu yüzden açılış sırasını yansıtır.
2. **Override:** `unmanaged=true` olan bir bileşenin nesnesini değiştirirseniz CVO dokunmaz; değişiklik kalır (OpenShift Local'ın bazı bileşenleri bu yüzden kapalı veya küçültülmüş durur — LAB-16-05). Override **olmayan** bir bileşende CVO bir sonraki uzlaştırmada nesneyi release image'daki manifest'e geri yazar; değişiklik birkaç dakika içinde kaybolur. Ek: override tanımlı bir cluster'da CVO alt sürüm güncellemelerini engeller: `ClusterVersion` `Upgradeable=False`, `reason: ClusterVersionOverridesSet` (birden çok engel varsa `MultipleReasons`; `cluster-version-operator` `release-4.22`, `pkg/cvo/upgradeable.go`). OpenShift Local'da bu koşulun görünmesi beklenir; provada gözlenecek. Override'lar üretimde desteklenmez.
3. **Web Console:** **Administration → Cluster Settings**: `Details` sekmesinde mevcut sürüm, güncelleme kanalı, cluster kimliği ve güncelleme durumu (Adım 1'in `ClusterVersion` bilgileri); `ClusterOperators` sekmesinde her Operator'ın durumu, sürümü ve iletisi (Adım 4'teki `oc get co` ve koşul iletileri). `relatedObjects` ve capability ayrıntısı konsolda doğrudan görünmeyebilir (doğrulanmalı). 5.0 konsol düzeni M06'daki doğrulamaya göre güncellenir.

---

## 4. LAB-09-04 — Challenge

1. **4.22 ↔ 5.0 tabanı:**

   | Alan | 4.22 (OpenShift Local 2.64.0) | 5.0 (OpenShift Local 2.65.0) |
   |---|---|---|
   | Kubernetes | 1.35.x | 1.36.x |
   | CRI-O | 1.35.x (doğrulanmalı) | 1.36.x (doğrulanmalı) |
   | RHCOS | 9.8 | 10.2 |
   | Taban RHEL | RHEL 9.8 | RHEL 10.2 |
   | Varsayılan OCI runtime | `crun` | `crun` (`runC` kullanımdan kaldırılmış) |
   | cgroup | v2 (`cgroup2fs`) | v2 (`cgroup2fs`) |

   README 5.14'te olmayan bir fark (ör. `rpm-ostree status` çıktı biçimi, `toolbox` ↔ Toolbx) gözlenirse `field-notes.md`'ye ve README 5.14'e işlenir.
2. **Node'un gözünden kaynak sınırı:** `crictl inspect` → `info.runtimeSpec.linux.resources`:
   - `memory.limit`: bayt cinsinden bellek sınırı. `256Mi` → `268435456`.
   - `cpu.quota` / `cpu.period`: CPU sınırı. `200m` → `quota: 20000`, `period: 100000` (her 100 ms'de 20 ms).
   - `cpu.shares`: CPU isteğinden türetilir (`50m` → yaklaşık `51`); cgroup v2'de runtime bunu ağırlığa (weight) çevirir.

   Alan adları OCI runtime spec'indendir; değerlerin hesaplanma biçimi provada doğrulanmalı. Ders: Pod YAML'ındaki `limits`, node'da cgroup ayarlarına dönüşür; sınırı uygulayan çekirdektir.
3. **MCO'nun yönettiği dosya:** `01-master-kubelet` MachineConfig'i kubelet'in systemd birimini ve yapılandırma dosyalarını içerir. Kaynak şablona göre dosyalar: `/etc/kubernetes/cloud.conf`, `/etc/kubernetes/crio-metrics-proxy.cfg`, `/etc/kubernetes/manifests/criometricsproxy.yaml` (`kube-rbac-proxy-crio` statik Pod'u), `/etc/kubernetes/kubelet.conf`, `/usr/local/bin/kubenswrapper`; birimler `kubelet.service` ve `kubelet-cleanup.service` (platforma göre ek dosya olabilir; `machine-config-operator` `release-5.0`, `templates/master/01-master-kubelet/_base`). Canlı liste provada kaydedilir. Bu dosyalardan biri node'da elle değiştirilirse MCD, diskteki durumun node'un `currentConfig`'iyle uyuşmadığını (configuration drift) algılar; node'u `Degraded` işaretler ve MCP `Degraded` olur, sonraki güncellemeler durur. MCD dosyayı kendiliğinden geri yazmaz; müdahale gerekir (`architecture-machine-config-pools.adoc`). Doğru yol: değişikliği bir MachineConfig olarak vermek (M45).

---

## 5. LAB-09-05 — Cevap anahtarı

Kurulum betiği (`scripts/m09/pod-cases.sh`, `STATICALLY_VALIDATED`) veya Ek A manifest'leri projede şu kuralları kurar: `LimitRange` `m09-lab05-limits` (Container: `defaultRequest` cpu 100m / memory 128Mi, `default` cpu 200m / memory 256Mi, `max` cpu 1 / memory 1Gi) ve `ResourceQuota` `m09-lab05-quota` (`pods: 10`, `requests.cpu: 2`, `requests.memory: 1Gi`).

### 5.1 Teşhis tablosu (model)

| Bilet | Belirti | Aşama | Bileşen / eklenti | Kanıt | Düzeltme veya gerekçeli yanıt |
|---|---|---|---|---|---|
| #1 `case-1-web` | Deployment şablonunda `resources` boş, Pod'da dolu | **mutating admission** | `LimitRanger` | `oc get pod -l app=case-1-web -o jsonpath='{.items[0].metadata.annotations.kubernetes\.io/limit-ranger}'` → `LimitRanger plugin set: cpu, memory request …; cpu, memory limit …`; `oc get limitrange -o yaml` → `default`/`defaultRequest` aynı değerler | **Sorun değil.** Projenin kuralı. Geliştirici kendi `resources` değerlerini `max` sınırları içinde yazarak varsayılanı geçersiz kılabilir; sınırları tamamen kaldıramaz (kuralı yönetici koyar). İş yükü zaten `READY` |
| #2 `case-2-report` | Deployment var, `READY 0/1`, hiç Pod yok; `oc apply` hata vermedi | **validating admission** | `ResourceQuota` | `oc describe rs -l app=case-2-report` → `FailedCreate … exceeded quota: m09-lab05-quota, requested: requests.memory=1Gi, used: requests.memory=384Mi, limited: requests.memory=1Gi` (örnek; `used` değeri diğer Pod'lara bağlı) | Bellek isteğini gerçek ihtiyaca indirin (ör. `oc set resources deployment/case-2-report --requests=memory=256Mi --limits=memory=512Mi`). Alternatif, gerekçeli yanıt: "Gerçekten 1Gi gerekiyorsa proje kotasının artırılması bir yönetici kararıdır." İkisi de kabul |
| #3 `case-3-api` | Pod `Pending` | **scheduler** | kube-scheduler (`NodeAffinity` filtresi) | `oc describe pod -l app=case-3-api` → `FailedScheduling … 0/1 nodes are available: 1 node(s) didn't match Pod's node affinity/selector …` (örnek); `oc get pod … -o jsonpath='{.spec.nodeSelector}'` → `{"disktype":"ssd"}`. `developer` node listeleyemez (`oc get nodes` → `Forbidden`); öğrencinin kanıtı `FailedScheduling` iletisi ve `nodeSelector` ile sınırlıdır. Node'da etiketin olmadığını eğitmen `kubeadmin` ile gösterir: `oc get nodes -l disktype=ssd` → `No resources found` | Deployment'tan `nodeSelector`'ı kaldırın: `oc patch deployment case-3-api --type=json -p '[{"op":"remove","path":"/spec/template/spec/nodeSelector"}]'`. "Cluster dolu" yanıtı **yanlıştır**: ileti kaynak değil seçici diyor. Node'a etiket eklemek cluster-admin işidir ve tek node'da sorunu gizler |
| #4 `case-4-legacy` | `CrashLoopBackOff` | **admission (SCC, mutating) + kubelet/uygulama** | SCC eklentisi (`restricted-v2` → rastgele UID), ardından kubelet container'ı başlatır, uygulama kendini kapatır | `oc logs deploy/case-4-legacy --previous` → `ERROR: this app must run as root (uid=1000…)`; `oc get pod -l app=case-4-legacy -o jsonpath='{.items[0].metadata.annotations.openshift\.io/scc} {.items[0].spec.containers[0].securityContext.runAsUser}'` → `restricted-v2 1000…` | **Geliştirici yetkisiyle düzeltilemez** (uygulama değişikliği gerekir). Gerekçeli yanıt: "Platform Pod'u projenin UID aralığından rastgele bir kullanıcıyla çalıştırır; uygulamanız root bekliyor. Önerilen: image'ı root gerektirmeyecek şekilde değiştirin (dosya izinleri, 1024 üstü port). Diğer seçenek, yöneticinin bir servis hesabına `anyuid` SCC'si vermesidir; bu bir güvenlik istisnasıdır ve önerilmez (M10-A)." |
| Ek gözlem | `oc edit resourcequota m09-lab05-quota` veya `oc patch …` → `Forbidden` | **authz** | RBAC (`admin` rolü kota yazamaz) | `Error from server (Forbidden): resourcequotas "m09-lab05-quota" is forbidden: User "developer" cannot patch resource "resourcequotas" in API group "" in the namespace "m09-lab05-…"` (örnek; şablon README 5.7) | Beklenen davranış; kotayı yönetici belirler |

**`check` sonrası beklenen:** `case-1-web`, `case-2-report`, `case-3-api` `READY`; `case-4-legacy` `NOT READY` ve `diagnosis.md`'de gerekçe. Bir öğrenci #4'ü "düzeltti" diyorsa nasıl düzelttiğini sorun: komutu değiştirip root kontrolünü kaldırmak (uygulamayı değiştirmek) kabul edilebilir bir laboratuvar çözümüdür, ama gerekçe yazılmalıdır.

### 5.2 Ek challenge

1. **`runAsUser: 0` eklenirse:** Deployment kabul edilir (SCC yalnızca Pod'ları değerlendirir). `oc apply` sırasında Pod Security Admission'dan bir uyarı (`Warning: would violate PodSecurity "restricted:…"`) görülebilir (doğrulanmalı). Yeni ReplicaSet'in Pod'u SCC admission'da reddedilir; ileti ReplicaSet event'inde (`FailedCreate`) çıkar:

   **Örnek çıktı:**

   ```text
   Error creating: pods "case-4-legacy-…" is forbidden: unable to validate against any security context constraint: [… spec.containers[0].securityContext.runAsUser: Invalid value: 0: must be in the ranges: [1000…, 1000…] …]
   ```

   Aşama: validating (SCC). Eski Pod (crash eden) rolling update sırasında çalışmaya devam eder. `--dry-run=server` Deployment için kabul döner, çünkü Pod oluşturulmaz; Pod şablonu ancak Pod oluşturulurken değerlendirilir.
2. **`LimitRange` varsayılanları olmasaydı:** Kota hem `requests.cpu` hem `requests.memory` izler. `LimitRanger` hiçbir isteği doldurmasaydı **dört vakanın Pod'u da** `ResourceQuota` tarafından reddedilirdi; hiçbir Pod oluşmazdı:
   - `case-1-web`, `case-3-api`, `case-4-legacy` (hiç istek yok): `failed quota: m09-lab05-quota: must specify requests.cpu for: <container>; requests.memory for: <container>` (ör. `for: web`).
   - `case-2-report` (yalnızca bellek isteği var, CPU isteği yok): `failed quota: m09-lab05-quota: must specify requests.cpu for: report`.

   İleti biçimi Kubernetes 1.35'in kota değerlendiricisindendir (`failed quota: %s: %v` + `must specify <kaynak> for: <container>[; …]`; `kubernetes/kubernetes` `release-1.35`, `pkg/quota/v1/evaluator/core/pods.go`); tam metin provada gözlenecek. Ret Deployment'a değil, ReplicaSet'in `FailedCreate` olaylarına düşer. **Ders:** Mutating evrede `LimitRanger` varsayılanları yazmasaydı validating evredeki `ResourceQuota` hiçbir Pod'u kabul etmezdi. Sıra sonucu belirler: önce varsayılanlar eklenir, sonra kota bu eklenmiş isteklerle hesaplanır; `case-2`'nin `exceeded quota` reddi de diğer üç Pod'un varsayılan 128Mi isteklerinin kotaya sayılmasından doğar.

### 5.3 Ders sonu tartışması (5 dk)

Tahtaya beş durağı yazın: authz → mutating → validating → scheduler → kubelet. Her bileti bir durağa yapıştırın. "Hata iletisini kim gördü?" sorusunu sorun: #2'de controller, #3'te scheduler (event), #4'te kubelet ve uygulama (log), ek gözlemde kullanıcı.

---

## 6. Mülakat soruları (README 14) — model yanıtlar

1. **"Pod `Pending`, hiç event'i yok."** Scheduler Pod'u henüz değerlendirmedi; değerlendirseydi `Scheduled` veya `FailedScheduling` event'i yazardı. Kanıt: `oc get pod … -o jsonpath='{.spec.nodeName}'` boş; `oc get events --field-selector involvedObject.name=<pod>` boş; `oc get co kube-scheduler`; `oc get pods -n openshift-kube-scheduler`; `oc get lease -n openshift-kube-scheduler` (`renewTime` güncel mi). Ek olasılık: Pod `schedulerName` alanında olmayan bir scheduler'ı istiyor. **İyi yanıt** "Pending = kaynak yok" demez; event varlığıyla yokluğunu ayırır.
2. **"etcd 2 üye / 4 üye."** Raft çoğunluğu `⌊n/2⌋ + 1`: 2 üyede çoğunluk 2'dir; biri giderse yazma durur. Tolerans 1 üyedeki gibi 0'dır, ama arızalanabilecek makine sayısı ikiye çıkmıştır: risk artar. 4 üyede çoğunluk 3, tolerans 1: 3 üyeyle aynı dayanıklılık, daha fazla kopyalama yükü. OpenShift belgesi üretimde tam olarak 3 control plane der; 4/5 yalnızca belirli durumlarda, yalnızca 5 iki arızayı tolere eder.
3. **"CVO ↔ OLM."** CVO platformun kendisini (release image'daki Operator'ları) kurar, günceller, uzlaştırır; durumlarını `ClusterOperator` ile raporlar; cluster sürümüyle birlikte güncellenir. OLM sonradan eklenen Operator'ları (`Subscription` → `ClusterServiceVersion`) kurar ve kendi kanalından günceller; belge "OLM cluster Operator'larını yönetmez" der. `oc get co`'da görünmeyen bir Operator'ın durumu: `oc get csv -n <ns>`, `oc get subscription -n <ns>`, Operator'ın kendi CR'si ve Pod'ları.
4. **"`Available=True, Degraded=True`."** Bileşen hizmet veriyor ama istenen durumda değil (ör. bir replika çalışmıyor, bir sertifika yenilenemedi, bir node'da revizyon başarısız). İlk iş: `oc get co <ad> -o jsonpath='{.status.conditions[?(@.type=="Degraded")].message}'`; ardından `relatedObjects` ile operand namespace'ine inip Pod'lar ve event'ler. Hizmet kesintisi olmadığı için acil ama panik gerektirmeyen bir durumdur; `Available=False` ise öncelik en yüksektir.
5. **"Node'a teşhis aracı."** RHCOS'ta `/usr` salt okunur ve işletim sistemi `rpm-ostree` ile tek parça bir görüntü olarak yönetilir; `dnf install` yoktur ve node'a elle yapılan değişiklik MCO'nun yönettiği durumu bozar. Geçici teşhis için: `oc debug node/<node>` (araçları olan bir debug image'ıyla, `--image` seçeneği) veya node'da `toolbox` (4.22) / Toolbx (5.0) container'ı. Kalıcı bir paket gerçekten gerekiyorsa: MachineConfig ile RHCOS katman ekleme (M45 kapsamı). Yanıt "SSH ile girip kurarım" ise eksik sayılır.

---

## 7. Ek A — LAB-09-05 elle kurulum manifest'leri

`scripts/m09/pod-cases.sh` aynı nesneleri oluşturur (ek olarak projeye `course-lab=lab-09-05` etiketi ve `m09-lab05-student-admin` RoleBinding'i). Betik çalışmazsa veya elle kurulumu göstermek isterseniz vakaları bu manifest'lerle kurun. Proje adı `m09-lab05-<kullanıcı>`. **Sıra önemlidir:** 1, 3 ve 4 numaralı vakaların Pod'ları oluştuktan **sonra** vaka 2 uygulanır; aksi halde vaka 2'nin Pod'u kotayı önce doldurur ve diğer vakalar reddedilir.

```bash
PROJECT="m09-lab05-${USER}"
oc new-project "$PROJECT"
oc apply -n "$PROJECT" -f - <<'EOF'
apiVersion: v1
kind: LimitRange
metadata:
  name: m09-lab05-limits
spec:
  limits:
    - type: Container
      defaultRequest:
        cpu: 100m
        memory: 128Mi
      default:
        cpu: 200m
        memory: 256Mi
      max:
        cpu: "1"
        memory: 1Gi
---
apiVersion: v1
kind: ResourceQuota
metadata:
  name: m09-lab05-quota
spec:
  hard:
    pods: "10"
    requests.cpu: "2"
    requests.memory: 1Gi
EOF
oc adm policy add-role-to-user admin developer -n "$PROJECT"
```

```bash
oc apply -n "$PROJECT" -f - <<'EOF'
# Case 1: no resources; LimitRanger (mutating) fills in defaults
apiVersion: apps/v1
kind: Deployment
metadata:
  name: case-1-web
spec:
  replicas: 1
  selector:
    matchLabels:
      app: case-1-web
  template:
    metadata:
      labels:
        app: case-1-web
    spec:
      containers:
        - name: web
          image: registry.access.redhat.com/ubi10/httpd-24:10.3
          ports:
            - containerPort: 8080
---
# Case 3: nodeSelector that no node matches; scheduler leaves the Pod Pending
apiVersion: apps/v1
kind: Deployment
metadata:
  name: case-3-api
spec:
  replicas: 1
  selector:
    matchLabels:
      app: case-3-api
  template:
    metadata:
      labels:
        app: case-3-api
    spec:
      nodeSelector:
        disktype: ssd
      containers:
        - name: api
          image: registry.access.redhat.com/ubi10/httpd-24:10.3
          ports:
            - containerPort: 8080
---
# Case 4: app insists on uid 0; restricted SCC assigns a project UID, app exits
apiVersion: apps/v1
kind: Deployment
metadata:
  name: case-4-legacy
spec:
  replicas: 1
  selector:
    matchLabels:
      app: case-4-legacy
  template:
    metadata:
      labels:
        app: case-4-legacy
    spec:
      containers:
        - name: legacy
          image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
          command:
            - sh
            - -c
            - 'if [ "$(id -u)" != "0" ]; then echo "ERROR: this app must run as root (uid=$(id -u))"; exit 1; fi; sleep infinity'
EOF
oc get pods -n "$PROJECT"
```

Üç Pod'un oluştuğunu (`Running`, `Pending`, `CrashLoopBackOff`/`Error`) gördükten sonra:

```bash
oc apply -n "$PROJECT" -f - <<'EOF'
# Case 2: requests more memory than the remaining quota; ReplicaSet gets FailedCreate
apiVersion: apps/v1
kind: Deployment
metadata:
  name: case-2-report
spec:
  replicas: 1
  selector:
    matchLabels:
      app: case-2-report
  template:
    metadata:
      labels:
        app: case-2-report
    spec:
      containers:
        - name: report
          image: registry.access.redhat.com/ubi10/httpd-24:10.3
          ports:
            - containerPort: 8080
          resources:
            requests:
              memory: 1Gi
            limits:
              memory: 1Gi
EOF
oc describe rs -l app=case-2-report -n "$PROJECT" | grep FailedCreate
```

**Açıklama:**

- Kota hesabı: vaka 1, 3, 4 Pod'larının her biri `LimitRange` varsayılanıyla 128Mi bellek ister (`Pending` ve çöken Pod'lar da kotaya sayılır) → 384Mi kullanılmış. Vaka 2'nin 1Gi isteği toplamı 1Gi'nin üstüne çıkarır → ret. Vaka 2 düzeltildiğinde (ör. 256Mi) toplam 640Mi; rolling update sırasındaki ek Pod'lar da sığar.
- `oc adm policy add-role-to-user admin developer`: `developer`'a yalnızca bu projede `admin` rolü verir; cluster kapsamlı yetki vermez. `admin` rolü kotayı değiştiremez (belge: `admin` "projedeki her kaynağı değiştirebilir, kota hariç" — `modules/rbac-overview.adoc`, 4.22 ve 5.0). `LimitRange` için de aynıdır: Kubernetes'in bootstrap politikası `limitranges` ve `resourcequotas`'ı proje rollerine yalnızca okuma kuralıyla verir (`kubernetes` `release-1.35`, `plugin/pkg/auth/authorizer/rbac/bootstrappolicy/policy.go`), OpenShift'in ek rolleri yazma izni eklemez (`openshift-apiserver` `release-4.22`, `pkg/bootstrappolicy/policy.go`). Ek gözlem satırı kotaya dayanır.
- Bu manifest'ler cluster kapsamlı nesne oluşturmaz. Sıfırlama: `oc delete project "$PROJECT"`.
- `ubi-minimal`'da `id` ve `sleep infinity`'nin bulunması beklenir (coreutils); provada doğrulanmalı. ubi10 etiketi çekilemezse ubi9 karşılıkları (`ubi9/httpd-24:9.8`, `ubi9/ubi-minimal`) kullanılır (`versions.yaml`).

**Betiğin davranışı (`pod-cases.sh`):** `setup` cluster-admin ister, yukarıdaki sırayı uygular ve vaka 1, 3, 4 Pod'larının oluşmasını bekledikten sonra vaka 2'yi kurar; `check` salt okunurdur, `developer` ile çalışır, her vaka için `READY`/`NOT READY`/`MISSING` ve kuralların `UNCHANGED`/`CHANGED` olduğunu yazar, çözümü söylemez (`NOT READY` gerekçesi yazılıysa geçerli sonuçtur); `reset` varsayılan olarak kuru çalıştırmadır, `reset --yes` proje adını yazdırarak yalnızca `course-lab=lab-09-05` etiketli projeyi siler ve adında `m09-lab05` geçen cluster kapsamlı nesne (ClusterRoleBinding, ClusterRole, SCC vb.) kalmadığını denetler. Seçenekler: `--project`, `--user` (paylaşımlı cluster), `--ubi9`, `--timeout`, `--diagnosis`, `--context`. Ayrıntı: `scripts/README.md`.
