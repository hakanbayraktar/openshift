# M09 — OpenShift Mimarisi: Diyagramlar ve Başvuru Tabloları

Bu belge M09'un mimari başvurusudur: katmanları, control plane bileşenlerinin yerleşimini ve yöneticilerini, statik Pod yaşam döngüsünü, etcd çoğunluğunu, bir isteğin yolunu, admission hunisini, Operator modelini, node kesitini, RHCOS dosya sistemini, Ignition → MCO geçişini, topolojileri ve "arıza → bileşen" karar ağacını diyagramlarla anlatır. Ders notu (`README.md`) bu diyagramlara bölüm 6'dan bağlanır. Slayt tasarımcısı her slayt bölümü için en az bir diyagramı buradan alır.

> **Doğrulama:** Bilgiler OpenShift 4.22 ve 5.0 belgelerinin kaynak deposundan (`openshift/openshift-docs`), `openshift/oc`, `openshift/api`, `openshift/machine-config-operator` kaynak kodundan ve kubernetes.io'dan **2026-12-08** tarihinde doğrulandı (kaynak listesi README bölüm 15). Belirtilmedikçe iki sürümde aynıdır. **"doğrulanmalı"** yazan maddeler henüz gerçek bir cluster'da gözlenmedi. Bu belgedeki çıktı parçalarının hepsi örnektir.

## İçindekiler

1. [Diyagram dizini](#1-diyagram-dizini)
2. [D1 — Katman pastası](#2-d1--katman-pastası)
3. [D2 — Control plane ↔ node yerleşimi](#3-d2--control-plane--node-yerleşimi)
4. [D3 — Bileşen ↔ namespace ↔ Operator haritası](#4-d3--bileşen--namespace--operator-haritası)
5. [D4 — Statik Pod yaşam döngüsü](#5-d4--statik-pod-yaşam-döngüsü)
6. [D5 — etcd çoğunluğu](#6-d5--etcd-çoğunluğu)
7. [D6 — Bir isteğin yolu](#7-d6--bir-isteğin-yolu)
8. [D7 — Admission hunisi](#8-d7--admission-hunisi)
9. [D8 — Uzlaştırma döngüsü ve lider seçimi](#9-d8--uzlaştırma-döngüsü-ve-lider-seçimi)
10. [D9 — CVO ve OLM](#10-d9--cvo-ve-olm)
11. [D10 — ClusterOperator koşul matrisi](#11-d10--clusteroperator-koşul-matrisi)
12. [D11 — Node kesiti](#12-d11--node-kesiti)
13. [D12 — RHCOS dosya sistemi](#13-d12--rhcos-dosya-sistemi)
14. [D13 — Ignition → MCO zaman çizgisi](#14-d13--ignition--mco-zaman-çizgisi)
15. [D14 — Topolojiler](#15-d14--topolojiler)
16. [D15 — Arıza → bileşen karar ağacı](#16-d15--arıza--bileşen-karar-ağacı)
17. [4.22 ile 5.0 arasındaki mimari farklar](#17-422-ile-50-arasındaki-mimari-farklar)
18. [Slayt tasarımı için notlar](#18-slayt-tasarımı-için-notlar)

---

## 1. Diyagram dizini

| Kimlik | Başlık | README | Slayt bölümü | Lab |
|---|---|---|---|---|
| D1 | Katman pastası | 5.1 | S1 | — |
| D2 | Control plane ↔ node yerleşimi | 5.2, 5.13 | S1, S9 | LAB-09-01 |
| D3 | Bileşen ↔ namespace ↔ Operator | 5.2 | S2 | LAB-09-01 |
| D4 | Statik Pod yaşam döngüsü | 5.3 | S2 | LAB-09-01 |
| D5 | etcd çoğunluğu | 5.4 | S3 | LAB-09-01 |
| D6 | Bir isteğin yolu (ana görsel) | 5.6 | S4 | LAB-09-02 |
| D7 | Admission hunisi | 5.7 | S5 | LAB-09-02, LAB-09-05 |
| D8 | Uzlaştırma döngüsü ve lider seçimi | 5.8 | S2, S4 | LAB-09-01 |
| D9 | CVO ve OLM | 5.9 | S6 | LAB-09-03 |
| D10 | ClusterOperator koşul matrisi | 5.9 | S6 | LAB-09-03 |
| D11 | Node kesiti | 5.10 | S7 | LAB-09-04 |
| D12 | RHCOS dosya sistemi | 5.11 | S7 | LAB-09-04 |
| D13 | Ignition → MCO | 5.12 | S8 | LAB-09-04 |
| D14 | Topolojiler | 5.13 | S9 | — |
| D15 | Arıza → bileşen karar ağacı | 11 | S9 | LAB-09-05 |

## 2. D1 — Katman pastası

```mermaid
flowchart BT
    L1["1. Altyapı<br/>bare metal · VM · bulut"]
    L2["2. RHCOS<br/>kubelet · CRI-O · crun (systemd)"]
    L3["3. Kubernetes çekirdeği<br/>kube-apiserver · etcd · scheduler · controller-manager"]
    L4["4. OpenShift servisleri<br/>openshift-apiserver · OAuth · Console · Ingress · registry · ağ · izleme · OLM"]
    L5["5. Eklenti Operator'ları (OLM)<br/>Virtualization · GitOps · Pipelines …"]
    L6["6. Uygulamalar"]
    L1 --> L2 --> L3 --> L4 --> L5 --> L6
    MCO(["MCO yönetir"]) -.-> L2
    OPS(["Her biri kendi Operator'ı"]) -.-> L3
    CVO(["CVO → ClusterOperator'lar"]) -.-> L4
    OLM(["OLM"]) -.-> L5
```

**Okuma:** 2–4. katmanlar tek bir OpenShift sürümüyle gelir ve Operator'lar tarafından yönetilir. Düz Kubernetes'te bu katmanları ayrı ayrı yönetirsiniz; OpenShift'te `oc get clusterversion`'daki tek sürüm numarası hepsini kapsar.

## 3. D2 — Control plane ↔ node yerleşimi

```mermaid
flowchart LR
    LB["Yük dengeleyici<br/>api / api-int :6443<br/>api-int :22623"]
    subgraph CP["Control plane (×3)"]
        direction TB
        CP1["cp-0<br/>statik Pod: etcd, kube-apiserver,<br/>kube-controller-manager, kube-scheduler<br/>Deployment: openshift-apiserver,<br/>oauth, openshift-controller-manager<br/>systemd: kubelet, crio"]
        CP2["cp-1 (aynı)"]
        CP3["cp-2 (aynı)"]
    end
    subgraph W["Worker (×N)"]
        W1["worker-0<br/>systemd: kubelet, crio<br/>DaemonSet: ağ, MCD, DNS …<br/>uygulama Pod'ları"]
        W2["worker-1"]
    end
    LB --> CP1 & CP2 & CP3
    CP1 <-->|etcd peer :2380| CP2
    CP2 <-->|etcd peer| CP3
    CP1 <-->|etcd peer| CP3
    W1 & W2 -->|api-int :6443| LB
```

**SNO / OpenShift Local karşılığı:** Tek kutu: aynı node'da üç rol, tek etcd üyesi, yük dengeleyici yok (ad doğrudan node'a çözülür). Kanıt: `oc get nodes` `ROLES` sütunu (LAB-16-05 Adım 1, LAB-09-01).

## 4. D3 — Bileşen ↔ namespace ↔ Operator haritası

```mermaid
flowchart LR
    CVO["CVO<br/>openshift-cluster-version"]
    subgraph OPS["Operator namespace'leri"]
        O1["openshift-kube-apiserver-operator"]
        O2["openshift-etcd-operator"]
        O3["openshift-kube-scheduler-operator"]
        O4["openshift-kube-controller-manager-operator"]
        O5["openshift-apiserver-operator"]
        O6["openshift-authentication-operator"]
        O7["openshift-controller-manager-operator"]
    end
    subgraph OPD["Operand namespace'leri"]
        N1["openshift-kube-apiserver (statik Pod)"]
        N2["openshift-etcd (statik Pod)"]
        N3["openshift-kube-scheduler (statik Pod)"]
        N4["openshift-kube-controller-manager (statik Pod)"]
        N5["openshift-apiserver (Deployment)"]
        N6a["openshift-oauth-apiserver (Deployment)"]
        N6b["openshift-authentication (Deployment)"]
        N7["openshift-controller-manager (Deployment)"]
    end
    CVO --> O1 & O2 & O3 & O4 & O5 & O6 & O7
    O1 --> N1
    O2 --> N2
    O3 --> N3
    O4 --> N4
    O5 --> N5
    O6 --> N6a & N6b
    O7 --> N7
```

**Başvuru tablosu:**

| Bileşen | Operand namespace'i | Operator namespace'i | `ClusterOperator` | Çalışma biçimi | Operator'ın API nesnesi |
|---|---|---|---|---|---|
| kube-apiserver | `openshift-kube-apiserver` | `openshift-kube-apiserver-operator` | `kube-apiserver` | Statik Pod | `kubeapiserver.operator.openshift.io/cluster` |
| etcd | `openshift-etcd` | `openshift-etcd-operator` | `etcd` | Statik Pod | `etcd.operator.openshift.io/cluster` |
| kube-scheduler | `openshift-kube-scheduler` | `openshift-kube-scheduler-operator` | `kube-scheduler` | Statik Pod | `kubescheduler.operator.openshift.io/cluster` |
| kube-controller-manager | `openshift-kube-controller-manager` | `openshift-kube-controller-manager-operator` | `kube-controller-manager` | Statik Pod | `kubecontrollermanager.operator.openshift.io/cluster` |
| openshift-apiserver | `openshift-apiserver` | `openshift-apiserver-operator` | `openshift-apiserver` | Deployment | `openshiftapiserver.operator.openshift.io/cluster` |
| OAuth API server, OAuth server | `openshift-oauth-apiserver`, `openshift-authentication` | `openshift-authentication-operator` | `authentication` | Deployment | `authentication.operator.openshift.io/cluster` |
| openshift-controller-manager | `openshift-controller-manager` | `openshift-controller-manager-operator` | `openshift-controller-manager` | Deployment | `openshiftcontrollermanager.operator.openshift.io/cluster` |
| CVO | `openshift-cluster-version` | — (kendisi) | — (`ClusterVersion/version`) | Deployment | `clusterversion.config.openshift.io/version` |
| MCO | `openshift-machine-config-operator` | aynı | `machine-config` | Deployment + DaemonSet | `machineconfiguration.operator.openshift.io/cluster` |

"Operator'ın API nesnesi" sütunundaki `operator.openshift.io/v1` türleri (`kubeapiservers`, `etcds`, `kubeschedulers`, `kubecontrollermanagers`, `openshiftapiservers`, `authentications`, `openshiftcontrollermanagers`, `machineconfigurations`) `openshift/api` `release-5.0` kaynak kodundan doğrulandı; cluster'da `oc api-resources --api-group=operator.openshift.io` ile görülür. Deployment sütunu LAB-09-01'de Pod sahibine (`ownerReferences`) bakarak doğrulanır.

**etcd'ye kim bağlanır?** Yalnızca API sunucuları: kube-apiserver ve toplanmış API sunucuları openshift-apiserver (Route, Project, BuildConfig…) ile oauth-apiserver (OAuth token, User…). İkincisi ve üçüncüsü kendi nesnelerini kube-apiserver üzerinden değil, doğrudan etcd'de saklar (`cluster-openshift-apiserver-operator` `storageConfig.urls`; `cluster-authentication-operator` `--etcd-*` bayrakları, `release-4.22`). Controller'lar, scheduler, kubelet ve istemciler yalnızca API'ye konuşur.

## 5. D4 — Statik Pod yaşam döngüsü

```mermaid
sequenceDiagram
    autonumber
    participant U as Yönetici
    participant OP as Bileşen Operator'ı
    participant API as kube-apiserver
    participant IN as installer-N Pod'u
    participant FS as Node: /etc/kubernetes
    participant KL as kubelet
    U->>API: Yapılandırma nesnesini değiştir (ör. apiserver/cluster)
    OP->>API: watch: fark var
    OP->>API: Revizyon N: numaralı ConfigMap/Secret'lar
    OP->>API: installer-N-NODE Pod'unu oluştur
    IN->>FS: static-pod-resources/BİLEŞEN-pod-N/ yaz
    IN->>FS: manifests/BİLEŞEN-pod.yaml yaz
    IN-->>API: Completed
    KL->>FS: Manifest değişti
    KL->>KL: Eski Pod'u durdur, yenisini başlat
    KL->>API: Ayna Pod'u güncelle (sahibi: Node)
    OP->>API: revision-pruner: eski revizyonları temizle
```

**Kanıt noktaları (LAB-09-01):** `installer-*` ve `revision-pruner-*` Pod'ları `Completed`, sahipleri `revision-status-<N>` ConfigMap'i (`openshift/library-go`); `oc get kubeapiserver cluster -o jsonpath='{.status.latestAvailableRevision}'`; node'da `/etc/kubernetes/static-pod-resources/` altında numaralı dizinler; ayna Pod'un `ownerReferences[0].kind` = `Node`.

**Neden elle düzeltme işe yaramaz:** Manifest dosyasını elle değiştirirseniz bir sonraki revizyonda installer Pod'u onu yeniden yazar; Operator'ın gözünde doğru durum, kendi API nesnesindeki durumdur.

## 6. D5 — etcd çoğunluğu

| Üye | Çoğunluk | Tolerans | Durum |
|---|---|---|---|
| 1 | 1 | 0 | SNO, OpenShift Local |
| 2 | 2 | 0 | Tek başına anlamsız; iki node'lu topolojiler arbiter veya fencing ekler |
| 3 | 2 | 1 | **Üretim standardı** |
| 4 | 3 | 1 | Yalnızca bare metal'de; 3'ten daha dayanıklı değil |
| 5 | 3 | 2 | Yalnızca bare metal'de; iki eşzamanlı arızayı tolere eden tek boyut |

```mermaid
flowchart LR
    subgraph E3["3 üyeli etcd"]
        A["üye A<br/>LİDER"] --- B["üye B"]
        B --- C["üye C"]
        A --- C
    end
    X["B düşerse:<br/>A + C = 2/3 → çoğunluk VAR<br/>yazma sürer"]
    Y["B ve C düşerse:<br/>A = 1/3 → çoğunluk YOK<br/>yazma durur"]
    E3 --> X
    E3 --> Y
```

Kaynak: `architecture-machine-roles.adoc` (3/4/5 control plane notu), etcd.io FAQ. 3 üyeli `endpoint status` çıktısı LAB-09-01'de "Örnek çıktı" olarak verilir (ENV-07/ENV-08 kanıtına kadar).

## 7. D6 — Bir isteğin yolu

Modülün ana görselidir. README 5.6'daki sıra diyagramının slayt sürümü; her durakta bir kanıt komutu vardır.

```mermaid
flowchart LR
    S1["1 İstemci<br/>kubeconfig, TLS<br/><code>oc … -v=6</code>"] --> S2["2 Kimlik doğrulama<br/>sertifika · token · OAuth<br/>401 ↔"]
    S2 --> S3["3 Yetkilendirme<br/>RBAC<br/><code>oc auth can-i</code>"]
    S3 --> S4["4 Admission<br/>mutating → şema → validating<br/><code>openshift.io/scc</code>"]
    S4 --> S5["5 etcd<br/>201 Created<br/>istemcinin işi biter"]
    S5 --> S6["6 Denetleyiciler<br/>Deployment → RS → Pod<br/><code>ownerReferences</code>"]
    S6 --> S7["7 Scheduler<br/>filtrele · puanla · bağla<br/><code>Scheduled</code> event"]
    S7 --> S8["8 kubelet → CRI-O → crun<br/>sandbox · CNI · container<br/><code>crictl pods</code>"]
    S8 --> S9["9 Durum + EndpointSlice<br/>Running/Ready<br/><code>oc get endpointslices</code>"]
```

| Durak | Kesilirse belirti |
|---|---|
| 1 İstemci | `x509: certificate signed by unknown authority`, `no such host`, `connection refused` |
| 2 Kimlik doğrulama | `401 Unauthorized`; `oc whoami` hata verir |
| 3 Yetkilendirme | `403 Forbidden: User "…" cannot create resource …` |
| 4 Admission | `403 Forbidden` + `exceeded quota` / `maximum … usage` / `security context constraint`; Deployment'ta Pod oluşmaz, ReplicaSet'te `FailedCreate` |
| 5 etcd | API yavaş veya `etcdserver: request timed out`; `oc get co etcd` |
| 6 Denetleyiciler | Deployment var, ReplicaSet yok; ölçekleme işlemiyor |
| 7 Scheduler | Pod `Pending`; `FailedScheduling` veya **hiç event yok** |
| 8 kubelet / CRI-O | `ContainerCreating` uzun; `ErrImagePull`; node `NotReady` |
| 9 Uç nokta | Pod `Running` ama `Ready` değil → `EndpointSlice` boş, Service'e trafik gitmez |

## 8. D7 — Admission hunisi

```mermaid
flowchart TB
    R["İstek (POST / PUT / PATCH / DELETE)"] --> AN["Kimlik doğrulama"]
    AN --> AZ["Yetkilendirme (RBAC)"]
    AZ --> M["MUTATING evre<br/>LimitRanger (varsayılan kaynak) · SecurityContextConstraint (UID, SELinux)<br/>ServiceAccount · DefaultStorageClass · MutatingAdmissionWebhook …"]
    M --> SV["Şema doğrulama"]
    SV --> V["VALIDATING evre<br/>LimitRanger (üst sınır) · ResourceQuota · SCC · PodSecurity<br/>ValidatingAdmissionPolicy · ValidatingAdmissionWebhook …"]
    V --> E[("etcd")]
    AZ -. "403 cannot … resource" .-> X1["Ret"]
    V -. "403 exceeded quota / maximum … usage / SCC" .-> X2["Ret"]
```

Eklenti listeleri: `admission-plug-ins-default.adoc` (4.22 = 5.0); belge listesi her şeyi kapsamaz: `PodSecurity` ve `ValidatingAdmissionPolicy` listede yoktur ama etkindir (README 5.7). Okuma istekleri (`GET`, `LIST`, `WATCH`) admission'dan geçmez; admission yalnızca nesne oluşturan, değiştiren, silen veya bağlanan (connect) isteklere uygulanır (kubernetes.io "Admission control").

## 9. D8 — Uzlaştırma döngüsü ve lider seçimi

```mermaid
flowchart LR
    subgraph LOOP["Uzlaştırma döngüsü"]
        D["İstenen durum<br/>(spec)"] --> C{"Gerçek durum<br/>aynı mı?"}
        C -- evet --> W["Bekle (watch)"]
        C -- hayır --> A["En küçük düzeltici adım"]
        A --> W
        W --> C
    end
    subgraph LE["Lider seçimi"]
        K1["kopya 1 — LİDER<br/>Lease'i yeniler"] -.-> L[("Lease<br/>holderIdentity")]
        K2["kopya 2 — bekler"] -.-> L
        K3["kopya 3 — bekler"] -.-> L
    end
```

**Kanıt:** `oc get lease -n openshift-kube-scheduler` (`HOLDER`), `oc get lease -n kube-node-lease` (node kalp atışı). kube-controller-manager'ın liderlik `Lease`'i `kube-system/kube-controller-manager`'dır: KCM Operator'ının varsayılan yapılandırması upstream konumu değiştirmez (`cluster-kube-controller-manager-operator` `release-4.22`/`release-5.0`, `defaultconfig.yaml`). `kube-system`'de API sunucularının `apiserver-…` kimlik `Lease`'leri de listelenir.

## 10. D9 — CVO ve OLM

```mermaid
flowchart LR
    RI[("Release image<br/>(payload)")] --> CVO["Cluster Version Operator"]
    CVO -->|manifest uygula ve sürdür| CO1["ClusterOperator: etcd"]
    CVO --> CO2["ClusterOperator: kube-apiserver"]
    CVO --> CO3["ClusterOperator: console"]
    CVO --> CO4["ClusterOperator: operator-lifecycle-manager"]
    CVO --> CV[("ClusterVersion/version<br/>durum özeti")]
    CO4 --> OLM["OLM"]
    CAT[("Katalog<br/>redhat-operators …")] --> OLM
    OLM --> AO1["Eklenti: OpenShift Virtualization"]
    OLM --> AO2["Eklenti: OpenShift GitOps"]
```

| Soru | CVO (platform) | OLM (eklenti) |
|---|---|---|
| Kanıt nesnesi | `oc get co` | `oc get csv -A`, `oc get subscriptions -A` |
| Sürüm | Cluster sürümüyle aynı | Kendi kanalıyla |
| Kuran | Kurulum (release image) | Yönetici (software catalog) |
| Kaldırılabilir mi | Hayır (capability ile hiç kurulmayabilir) | Evet |

Belge notu: "OLM does not manage the cluster Operators that comprise the OpenShift architecture" (`arch-olm-operators.adoc`).

## 11. D10 — ClusterOperator koşul matrisi

| `Available` | `Progressing` | `Degraded` | Anlam | Renk (slayt) |
|---|---|---|---|---|
| True | False | False | Sağlıklı, kararlı | Yeşil |
| True | True | False | Değişiklik/güncelleme sürüyor — arıza değil | Turkuaz |
| True | False | True | Çalışıyor ama hizmet kalitesi düşük (ör. 3 Pod'dan biri çöküyor) | Sarı |
| True | True | True | Değişiklik sürerken sorun kalıcılaştı | Sarı |
| False | herhangi | herhangi | Bileşen çalışmıyor — hemen müdahale | Kırmızı |

`Upgradeable=False` (ClusterOperator'da) yalnızca **alt sürüm** güncellemelerini engeller; koşulun olmaması, `True` veya `Unknown` olması engellemez. Tanımlar: `openshift/api` `config/v1/types_cluster_operator.go`.

**İlk bakış sırası:** koşul mesajı → `relatedObjects` → operand namespace'i (Pod, event) → Operator log'u → `oc adm inspect clusteroperator/<ad>`.

## 12. D11 — Node kesiti

```mermaid
flowchart TB
    API["kube-apiserver"]
    subgraph NODE["Node (RHCOS)"]
        KL["kubelet (systemd)"]
        CRIO["CRI-O (systemd)<br/>/var/run/crio/crio.sock"]
        CNI["CNI: OVN-Kubernetes<br/>(Pod IP)"]
        CSI["CSI sürücüsü<br/>(birim bağlama)"]
        subgraph POD["Pod sandbox"]
            CM1["conmon"] --> CR1["crun → container 1"]
            CM2["conmon"] --> CR2["crun → container 2"]
        end
        MCD["machine-config-daemon (DaemonSet)"]
    end
    API <-->|watch / status / Lease| KL
    KL -->|CRI gRPC| CRIO
    CRIO --> CNI
    CRIO --> POD
    KL --> CSI
    MCD -.->|rendered config uygular| NODE
```

**Kanıt (LAB-09-04):** `systemctl is-active kubelet crio`; `crictl pods`, `crictl ps --pod`, `crictl inspect`; `stat -fc %T /sys/fs/cgroup` → `cgroup2fs`.

## 13. D12 — RHCOS dosya sistemi

```mermaid
flowchart LR
    subgraph RO["Salt okunur (rpm-ostree, atomik)"]
        USR["/usr<br/>programlar, kütüphaneler<br/>değiştirmek desteklenmez"]
    end
    subgraph RW["Yazılabilir — yalnızca MCO değiştirir"]
        ETC["/etc"]
        VAR["/var<br/>/var/lib/containers (image deposu)<br/>/var/log"]
        BOOT["/boot"]
    end
    UPD["OS güncellemesi:<br/>container image olarak gelir →<br/>diske yazılır → önyükleyici →<br/>yeniden başlatma; tek adımda geri alma"] --> RO
    MCO["MCO / MCD"] --> RW
```

Kaynak: `rhcos-key-features.adoc` (4.22 = 5.0).

## 14. D13 — Ignition → MCO zaman çizgisi

```mermaid
flowchart LR
    subgraph T0["İlk açılış (bir kez)"]
        IGN["Ignition (initramfs)<br/>disk · dosya sistemi · dosyalar ·<br/>systemd · core kullanıcısı"]
    end
    subgraph T1["Sonrası (sürekli)"]
        MC["MachineConfig'ler<br/>00-* … 99-*"] --> MCC["machine-config-controller<br/>birleştirir"]
        MCC --> RC["rendered-master-… /<br/>rendered-worker-…"]
        RC --> MCP["MachineConfigPool"]
        MCP --> MCD["MCD (her node)<br/>uygular, drift denetler"]
        MCD --> ANN["Node annotation'ları<br/>currentConfig · desiredConfig · state"]
    end
    MCS["machine-config-server :22623"] -->|yeni node'a Ignition| IGN
    IGN --> T1
```

Annotation anahtarları (`machine-config-operator` `pkg/daemon/constants/constants.go`, `release-4.22` = `release-5.0`): `machineconfiguration.openshift.io/currentConfig`, `…/desiredConfig`, `…/state` (`Done`, `Working`, `Degraded`, `Rebooting`, `Unreconcilable`). Ignition'ın node'da bıraktığı iz: upstream Ignition varsayılan olarak `/etc/.ignition-result.json` yazar; OpenShift Local 5.0.0 node'unda dosya bulundu (`-rw-------`, bundle'ın ilk açılış tarihli; 2026-12-10 provası, LAB-09-04 Adım 6).

## 15. D14 — Topolojiler

| | HA (3+N) | Compact | SNO | 2 node + arbiter | 2 node + fencing | HCP |
|---|---|---|---|---|---|---|
| Control plane node | 3 | 3 | 1 | 2 + arbiter | 2 | 0 (yönetim cluster'ında Pod) |
| etcd üyesi | 3 | 3 | 1 | 3 | 2 | Yönetim cluster'ında |
| Tolerans | 1 | 1 | 0 | 1 | Fencing ile | Yönetim cluster'ına bağlı |
| Uygulama Pod'ları | Worker'lar | Control plane | Tek node | 2 control plane | 2 node | Worker'lar |
| Ayrıntı | M16, M18 | M16, M18 | M16 | M16 | M16 | M38 |

```mermaid
flowchart LR
    subgraph HA["HA"]
        h1["cp"] --- h2["cp"] --- h3["cp"]
        h4["w"] & h5["w"]
    end
    subgraph SNO["SNO"]
        s1["cp+w<br/>etcd ×1"]
    end
    subgraph HCP["HCP"]
        m["Yönetim cluster'ı<br/>(control plane Pod'ları)"] --> hw1["w"] & hw2["w"]
    end
```

## 16. D15 — Arıza → bileşen karar ağacı

```mermaid
flowchart TD
    Q0{"oc get --raw='/readyz'<br/>yanıt veriyor mu?"}
    Q0 -- hayır --> A1["API / etcd / yük dengeleyici<br/>crc status · LB · control plane node'ları"]
    Q0 -- evet --> Q1{"oc get co:<br/>Available=False veya<br/>Degraded=True var mı?"}
    Q1 -- evet --> A2["O ClusterOperator:<br/>mesaj → relatedObjects → operand"]
    Q1 -- hayır --> Q2{"oc get nodes:<br/>NotReady var mı?"}
    Q2 -- evet --> A3["kubelet / CRI-O<br/>oc adm node-logs -u kubelet / crio"]
    Q2 -- hayır --> Q3{"Pod durumu?"}
    Q3 -- "Pod hiç yok" --> A4["Admission veya controller<br/>oc describe rs → FailedCreate"]
    Q3 -- "Pending" --> A5["Scheduler<br/>FailedScheduling mesajı;<br/>event yoksa kube-scheduler"]
    Q3 -- "ContainerCreating" --> A6["kubelet / CRI-O / CNI / image<br/>oc describe pod, crictl"]
    Q3 -- "CrashLoopBackOff" --> A7["Uygulama veya güvenlik bağlamı<br/>oc logs --previous, openshift.io/scc"]
```

## 17. 4.22 ile 5.0 arasındaki mimari farklar

| Konu | 4.22 | 5.0 | Bu modüldeki etkisi |
|---|---|---|---|
| Kubernetes | 1.35 | 1.36 | `oc get nodes` `VERSION` sütunu |
| RHCOS | RHEL 9.8 paketleri | RHEL 10.2 paketleri (yeni kurulum varsayılanı) | `OS-IMAGE`, `/etc/os-release` |
| OCI runtime | `crun` varsayılan | `crun` varsayılan; `runC` deprecated (RHCOS 10.2 node'unda `runc` programı yok; 5.0.0 provası) | LAB-09-04 Adım 4 |
| Node teşhis aracı | `toolbox` | Toolbx | Yalnızca anlatım |
| RHCOS 10.2 seçimi | Teknoloji Önizlemesi | Yeni kurulumların varsayılanı | Yalnızca anlatım |
| etcd veritabanı | 8 GiB varsayılan; artırma Teknoloji Önizlemesi (8–32 GiB) | 8 GiB varsayılan, feature gate olmadan 16 GiB'a kadar seçilebilir | `endpoint status` → `QUOTA`; yalnızca anlatım |
| `MutatingAdmissionPolicy` | Teknoloji Önizlemesi feature set'i | Varsayılan feature set'te açık (`openshift/api`) | Yalnızca anlatım |
| Capability tanımları | — | `openshift/api`'de yeni adlar: `ClusterAPI`, `CompatibilityRequirements` (OpenShift Local 5.0.0'ın `knownCapabilities` listesinde görünmedi; 2026-12-10 provası) | LAB-09-03 Adım 5 `knownCapabilities` |
| Control plane bileşenleri, admission listesi, CO başvuru listesi, belgedeki capability tablosu, MCD annotation'ları | Aynı | Aynı | Komutlar iki sürümde aynı |

## 18. Slayt tasarımı için notlar

- **Ana görsel D6'dır.** S4 bu diyagramla açılır ve kapanır; her durak ayrı bir renk bloğu, altında kanıt komutu. Durakları numaralandırın; lab tablosu aynı numaraları kullanır.
- **D3 "metro haritası"** olarak çizilebilir: iki hat (Operator namespace'leri, operand namespace'leri), istasyonlar arası bağlar. Statik Pod istasyonları bir renk, Deployment istasyonları başka renk.
- **D5** infografik: 1/2/3/4/5 üye kutuları, çoğunluk sayısı ve tolerans büyük rakamla.
- **D7** huni biçimi: üstte geniş (bütün istekler), altta dar (etcd'ye yazılanlar); iki ret oku kırmızı.
- **D10** renk matrisi (yeşil/turkuaz/sarı/kırmızı) — kurs paleti: GREEN, TEAL, AMBER, RED.
- **D15** son slayttır; quiz'in senaryo soruları bu ağaçtan türetilir.
- 3 üyeli etcd ve HA çıktıları kullanılan her slaytta "Örnek çıktı" etiketi zorunludur (ENV-07/ENV-08 kanıtına kadar).
