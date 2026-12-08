# AWS Bare Metal Worker Havuzu ile OpenShift Virtualization — `ENV-10 (AWS bare metal)`

Bu belge, mevcut bir `ENV-10 (AWS IPI)` cluster'ına OpenShift Virtualization iş yüklerini çalıştırmak amacıyla AWS çıplak donanım (bare metal, `*.metal`) worker `MachineSet` havuzu eklemenin **plan düzeyindeki** mimarisini, ön koşullarını, maliyet tahmini yöntemini ve imha disiplinini tanımlar. Taban AWS IPI cluster'ının kurulumu bu belgede tekrar edilmez; onun için [aws-ipi.md](aws-ipi.md) rehberini kullanırsınız.

| | |
|---|---|
| **Ortam** | `ENV-10 (AWS bare metal)` — ENV-10'un özgün profili: taban [ENV-10 (AWS IPI)](aws-ipi.md) cluster'ına `*.metal` worker `MachineSet` eki |
| **Kullanıldığı yer** | M17 (D9 mimari eki, S9 karşılaştırma bölümü, LAB-17-10); Seviye 3 sanallaştırma modüllerinde (M22–M26) bulutta desteklenen referans mimari; M19 ve M32'de Machine API bağlamı |
| **Seviye** | Seviye 2 / Seviye 3 — referans ortam planı |
| **Destek etiketi** | **Desteklenen mimari (GA)** — ancak **kurs kapsamında uygulanmaz; yalnızca plan düzeyindedir** |
| **Maliyet sınıfı** | **XL — yüksek ücretli.** Bu belgede fiyat rakamı yazılmaz; hesaplama yöntemi [Maliyet tahmini yöntemi](#maliyet-tahmini-yöntemi) bölümündedir |
| **Gerekli yetki** | Mevcut cluster'da `cluster-admin` (`openshift-machine-api` namespace'inde `MachineSet` oluşturma/ölçekleme/silme); AWS hesabında EC2 bare-metal vCPU kotası yönetimi, bütçe onayı ve `aws-orphan-scan.sh` için salt okunur AWS CLI erişimi |
| **Öğrenci başına ortam** | **Uygun değildir.** Bu profil kurs kapsamında çalıştırılmaz; ileride yalnızca açık bütçe onayıyla, tek seferlik ve kısa süreli sahip/eğitmen doğrulaması için değerlendirilebilir |
| **Hedef sürümler** | OpenShift Container Platform **5.0.3** ve **4.22.24**; OpenShift Virtualization **5.0** ve **4.22** ([versions.yaml](../../versions.yaml), 2026-12-07 / 2026-12-08) |
| **Doğrulama durumu** | `PLANNED` / `DOCUMENTED` — hiçbir adımı gerçek bir AWS hesabında çalıştırılmadı |

> **Uyarı — Bu ortam şu an uygulanmaz (yalnızca plan düzeyindedir):** `*.metal` EC2 instance'ları tek bir fiziksel sunucunun tamamını tahsis ettiğinden **XL** maliyet sınıfındadır. Kursun varsayılan onaylı bulut bütçesi **0 USD**'dir. Bu belgedeki `MachineSet` taslağı ve komutlar gerçek bir AWS hesabında **çalıştırılmak için değil**, kurumsal bulut sanallaştırma mimarisini planlamak, karşılaştırmak ve ileride yazılı bütçe onayı çıkarsa güvenli biçimde uygulamak için hazırlanmıştır. Yazılı bütçe onayı ve kota planı olmadan hiçbir `*.metal` kaynağı oluşturmayın.

> **Not — Taban cluster ayrımı:** AWS hesabının sıkılaştırılması, Route 53 public hosted zone kurulumu, iş istasyonu hazırlığı, standart IPI cluster kurulumu ve imha prosedürü [aws-ipi.md](aws-ipi.md) rehberinde ayrıntılı olarak anlatılır. Bu belge yalnızca çalışan bir `ENV-10 (AWS IPI)` cluster'ının üzerine eklenen bare-metal worker katmanına odaklanır.

## İçindekiler

- [Kurs içindeki yeri ve ilişkili modüller](#kurs-içindeki-yeri-ve-ilişkili-modüller)
- [Mimari özet](#mimari-özet)
- [Desteklenen AWS `*.metal` instance aileleri](#desteklenen-aws-metal-instance-aileleri)
- [Ön koşullar ve sahip kontrol listesi](#ön-koşullar-ve-sahip-kontrol-listesi)
- [Metal `MachineSet` ekleme ve kaldırma taslağı](#metal-machineset-ekleme-ve-kaldırma-taslağı)
- [Maliyet tahmini yöntemi](#maliyet-tahmini-yöntemi)
- [Kapatma ve imha disiplini](#kapatma-ve-imha-disiplini)
- [Eğitmen Notu](#eğitmen-notu)
- [Doğrulama durumu](#doğrulama-durumu)
- [Kaynaklar](#kaynaklar)

---

## Kurs içindeki yeri ve ilişkili modüller

Bu profil, [Kurs Programı](../../docs/program.md) içindeki bulut kurulum ve sanallaştırma hatlarını birbirine bağlar; ancak uygulama yükünü düşük maliyetli ortamlara bırakarak burada **desteklenen bulut mimarisini** referans olarak tutar:

| Modül | İlişki | Bu belgenin rolü |
|---|---|---|
| **M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum** | D9 mimari eki (`metal` worker havuzu), S9 karşılaştırma bölümü ve LAB-17-10 karşılaştırma çalışması | Standart IPI cluster'ı ([aws-ipi.md](aws-ipi.md)) ile bare-metal worker ekli OpenShift Virtualization mimarisini, ROSA ve UPI seçenekleriyle yan yana kıyaslamak |
| **M22 — OpenShift Virtualization Kurulumu** | Destek matrisi ve `HyperConverged` yapılandırması | Standart bulut VM'lerindeki iç içe sanallaştırmanın (nested virtualization) neden desteklenmediğini, AWS'de desteklenen yolun neden `*.metal` worker havuzu olduğunu göstermek |
| **M23–M26 — Sanal Makine Yaşam Döngüsü, İleri VM Ağı, VM HA/Performans, MTV** | Sanallaştırma kolu labları | Pratik lablar düşük maliyetli ortamlarda (`ENV-02`, `ENV-03`, deneysel `ENV-07` veya fiziksel [ENV-08](../ENV-08-physical-bare-metal/README.md)) yapılırken, kamu bulutundaki üretici destekli karşılığı göstermek |
| **M19 — Cluster Yaşam Döngüsü** ve **M32 — Autoscaling ve Kapasite Yönetimi** | Machine API, `MachineSet` ölçekleme ve node kapasite planı | Özel amaçlı bir worker havuzunun `MachineSet` ile nasıl ayrıştırıldığını ve kapatıldığını örneklemek |

Özetle: M17'de taban AWS cluster'ını [aws-ipi.md](aws-ipi.md) ile tanır ve kurarsınız; sanallaştırma gerektiğinde yeni bir cluster kurmak yerine mevcut cluster'a `*.metal` worker `MachineSet`'i ekleme yaklaşımını bu belgeden plan düzeyinde incelersiniz.

---

## Mimari özet

Kurulum programının sağladığı altyapı (installer-provisioned infrastructure, IPI) ile AWS üzerine kurulan taban cluster'da control plane düğümleri (3 adet) ve genel amaçlı uygulama iş yüklerini taşıyan standart worker düğümleri sanal EC2 instance'ları (ör. `m6i.xlarge` veya `m6i.large`) üzerinde çalışır. Standart sanallaştırılmış EC2 instance'ları donanım sanallaştırma uzantılarını (Intel VT-x / AMD-V) konuk işletim sistemine sunmadığı için OpenShift Virtualization'ın KVM hipervizör katmanı bu düğümlerde üretici desteğiyle çalışmaz.

Çözüm, control plane'e ve standart worker havuzuna dokunmadan, OpenShift Machine API üzerinden aynı VPC ve özel alt ağlara (private subnet) bağlı ayrı bir **`*.metal` worker `MachineSet`** havuzu eklemektir:

```mermaid
flowchart TB
  subgraph VPC["Mevcut ENV-10 (AWS IPI) VPC — bkz. aws-ipi.md"]
    subgraph CP["Control Plane (3 x standart EC2, ör. m6i.xlarge)"]
      CPN["API Server · etcd · Machine API Controller · HCO Operator"]
    end
    subgraph SW["Standart Worker MachineSet'leri (genel container iş yükleri)"]
      SWN["m6i.xlarge / m6i.large<br/>(Ingress, izleme, standart Pod'lar)"]
    end
    subgraph MW["Eklenen Bare-Metal Worker MachineSet (PLAN — M17 D9 eki)"]
      direction TB
      MS["MachineSet: &lt;infra-id&gt;-metal-&lt;az&gt;<br/>instanceType: *.metal · replicas: 0..N<br/>label: node-role.kubernetes.io/metal"]
      EC2M["AWS EC2 *.metal instance<br/>AWS Nitro System · doğrudan CPU/RAM erişimi<br/>Intel VT-x / AMD-V · RHCOS"]
      CNV["OpenShift Virtualization (CNV)<br/>virt-handler · KVM / QEMU · VirtualMachine Pod'ları"]
      MS --> EC2M --> CNV
    end
    STG["Depolama katmanı<br/>EBS gp3 (RWO) · canlı göç için RWX çözümü (doğrulanmalı)"]
  end
  CPN -->|"Machine API / EC2 API"| MS
  CPN -->|"HyperConverged nodePlacement"| CNV
  CNV --- STG
```

**Mimari ilkeler:**

- **Control plane standart kalır:** Control plane düğümlerini `*.metal` yapmak gerekmez; yalnızca sanal makineleri (VirtualMachine, VM) barındıracak worker havuzu bare metal olur. Bu, gereksiz fiziksel sunucu maliyetini önler.
- **Doğrudan donanım erişimi:** Amazon EC2 bare-metal instance'ları AWS Nitro System üzerinde çalışır; ağ ve depolama I/O katmanı Nitro donanımına aktarılırken fiziksel sunucunun işlemci ve belleği doğrudan RHCOS çekirdeğine sunulur. Böylece KVM donanım sanallaştırması doğal hızda çalışır.
- **İş yükü ayrımı (label ve taint):** `*.metal` düğümleri çok pahalıdır; sıradan container Pod'larının bu düğümleri doldurmaması için metal `MachineSet` düğümlerine özel bir etiket (ör. `node-role.kubernetes.io/metal: ""`) ve gerekirse taint eklenir. OpenShift Virtualization'ın `HyperConverged` (`hco.kubevirt.io/v1` — OpenShift Virtualization 5.0'da varsayılan, `v1beta1` kullanımdan kaldırıldı; [versions.yaml](../../versions.yaml)) kaynağındaki `spec.workloads.nodePlacement` alanıyla VM iş yüklerinin yalnızca metal düğümlere yönlendirilmesi hedeflenir (tam alan ve taint eşleşmesi M22'de **doğrulanmalı**).
- **Depolama ve canlı göç (live migration) kısıtı:** OpenShift Virtualization, varsayılan bir sanallaştırma `StorageClass` kaynağı (`storageclass.kubevirt.io/is-default-virt-class: "true"`) ister; düğümler arası **canlı göç (live migration)** için ise `ReadWriteMany` (RWX) paylaşımlı depolama zorunludur (`virt-storage-requirements.adoc`, `virt-live-migration-requirements.adoc`, 2026-12-07). AWS IPI ile varsayılan gelen EBS `gp3` birimleri tek düğüme bağlanan `ReadWriteOnce` (RWO) depolama sunar; dolayısıyla canlı göç senaryosu planlanıyorsa en az 2 metal düğümü ve AWS'de OpenShift Virtualization ile desteklenen bir RWX depolama katmanı (ör. OpenShift Data Foundation veya başka destekli bir CSI çözümü — 4.22 ve 5.0 için **doğrulanmalı**) ayrıca tasarlanmalıdır.
- **ROSA ile kıyaslama:** Aynı bare-metal worker havuzu yaklaşımı yönetilen Red Hat OpenShift Service on AWS (ROSA) hizmetinde de GA olarak desteklenir (`virt-cloud-platforms.adoc`, 2026-12-07); ancak ROSA'da yönetim aracı `MachineSet` YAML'ı değil `rosa` CLI / Hybrid Cloud Console makine havuzlarıdır (bkz. [aws-ipi.md — ROSA ile farkı](aws-ipi.md#rosa-ile-farkı)).

---

## Desteklenen AWS `*.metal` instance aileleri

> **Not — Doğrulama sınırı:** `docs.redhat.com` otomatik erişime HTTP 403 döndürdüğü ve bazı destek matrisi / bilgi bankası (KB) sayfaları abonelik girişi gerektirdiği için, OpenShift 4.22 ve 5.0'da OpenShift Virtualization için desteklenen **tam** AWS `*.metal` listesi bu plan belgesi yazılırken satır satır doğrulanmamıştır. Aşağıdaki tabloda yalnızca resmî kaynaktan tarihli olarak doğrulanan bilgi ile `doğrulanmalı` olarak kalan kalemler kesin biçimde ayrılmıştır.

| Instance tipi / konu | Durum | Kaynak ve doğrulama tarihi |
|---|---|---|
| **AWS bare metal (IPI) üzerinde OpenShift Virtualization** | **Doğrulandı — GA (desteklenen)** | `openshift/openshift-docs` (`enterprise-4.22`), `modules/virt-cloud-platforms.adoc` ve `modules/virt-compatible-platforms.adoc` (2026-12-07) |
| **`c5n.metal`** | **Doğrulandı (örnek olarak)** — resmî dokümanda AWS bare metal + IPI üzerinde OpenShift Virtualization örneği olarak geçer | `openshift/openshift-docs` (`enterprise-4.22`), `modules/virt-cloud-platforms.adoc` (2026-12-07) |
| **Diğer `*.metal` ailelerinin tam destek listesi** (ör. M, C, R, I serisi metal tipleri ve nesilleri) | **`doğrulanmalı`** — OpenShift 4.22 ve 5.0 resmî destek matrisinden ve ilgili Red Hat KB'sinden uygulama öncesinde kontrol edilmelidir | Plan aşaması; uydurma liste eklenmedi |
| **OpenShift 5.0'da `virt-cloud-platforms.adoc` AWS bölümü farkları** | **`doğrulanmalı`** — 4.22 dalındaki AWS satırı 2026-12-07'de doğrulandı; 5.0 dalında yeni/kaldırılan metal aileleri ayrıca karşılaştırılmalıdır | `enterprise-5.0` karşılaştırması bekleniyor |
| **ARM64 (`*.metal`) instance'larında OpenShift Virtualization (AWS)** | **`doğrulanmalı`** — x86_64 dışındaki mimarilerin AWS bare metal + CNV kapsamı kontrol edilmelidir | Plan aşaması |
| **Seçilen `*.metal` tipinin hedef bölge ve AZ'deki bulunurluğu** | **`doğrulanmalı`** — her metal tipi her AWS bölgesinde ve her erişilebilirlik bölgesinde (Availability Zone, AZ) sunulmaz | Uygulama öncesinde AWS CLI ile kontrol edilir |

Uygulama kararı verilirse, herhangi bir kaynak oluşturmadan önce seçilen `*.metal` tipinin hedef bölgenizdeki hangi AZ'lerde sunulduğunu **salt okunur** olarak şu komutla doğrulamanız gerekir:

```bash
aws ec2 describe-instance-type-offerings \
  --region <region> \
  --location-type availability-zone \
  --filters Name=instance-type,Values=<metal-instance-type> \
  --query 'InstanceTypeOfferings[].Location' \
  --output table
```

- `describe-instance-type-offerings`: Salt okunur bir sorgudur; ücret doğurmaz ve kaynak oluşturmaz.
- `--filters Name=instance-type,Values=<metal-instance-type>`: Yalnızca doğruladığınız metal instance tipini (ör. `c5n.metal`) filtreler. Çıktı boşsa bu tip seçtiğiniz bölgede sunulmuyor demektir.

---

## Ön koşullar ve sahip kontrol listesi

Bu profil ileride sahip tarafından açık onayla uygulanmaya karar verilirse, tek bir `MachineSet` bile uygulamadan önce aşağıdaki listenin tamamı işaretlenmelidir:

### Taban ortam ve kimlik
- [ ] **Çalışan `ENV-10 (AWS IPI)` cluster'ı:** [aws-ipi.md](aws-ipi.md) Faz 0–G tamamlanmış; tüm `ClusterOperator` kaynakları sağlıklı (`Available=True`, `Progressing=False`, `Degraded=False`).
- [ ] **Cluster yetkisi (`cluster-admin`):** `oc whoami` ve `oc auth can-i create machinesets.machine.openshift.io -n openshift-machine-api` kontrolleri olumlu.
- [ ] **IAM ve CCO uyumu:** Taban cluster varsayılan mint kipindeyse `openshift-machine-api` bileşeni EC2 instance açma iznine sahiptir; `Manual` + STS kipinde kurulduysa ilgili IAM rolünün bare-metal instance ve gerekirse ek EBS/etiket işlemlerine izin verdiği **doğrulanmalı**.
- [ ] **Gizli bilgi hijyeni:** Kurulum dizini (`INSTALL_DIR`), `auth/kubeconfig`, pull secret ve AWS erişim anahtarları repo dışında, mod `600` ile saklanıyor.

### Kota, bölge ve destek doğrulaması
- [ ] **Desteklenen `*.metal` tipi doğrulandı:** Seçilen instance tipinin hedef OpenShift sürümünde (4.22 veya 5.0) OpenShift Virtualization ile desteklendiği resmî belgeden tarihli olarak doğrulandı.
- [ ] **AZ bulunurluğu doğrulandı:** Seçilen `*.metal` tipi, cluster'ın özel alt ağına (private subnet) sahip en az bir AZ'de (canlı göç planlanıyorsa iki AZ veya aynı AZ'de yeterli kapasite) sunuluyor.
- [ ] **EC2 vCPU / metal Service Quotas yeterli:** Mevcut IPI cluster'ının tükettiği vCPU'lara (varsayılan 28 vCPU, küçük varyant 20 vCPU — [aws-ipi.md Faz C.2](aws-ipi.md#c2-kurulumun-ne-kadar-kota-istediği)) ek olarak, açılacak her `*.metal` instance'ının vCPU sayısı ilgili Service Quotas sınırının altında. Yeni veya küçük AWS hesaplarında varsayılan `Running On-Demand Standard (A, C, D, H, I, M, R, T, Z) instances` (veya seçilen aileye özgü kota grubunun — **doğrulanmalı**) vCPU kotası bare-metal instance için neredeyse her zaman yetersiz kalır; kota artışı günler sürebilir.
- [ ] **Abonelik / deneme kapsamı:** OpenShift Virtualization ayrı bir ürün değildir, self-managed OpenShift aboneliğine dahildir ([versions.yaml](../../versions.yaml), 2026-12-07). 60 günlük değerlendirme aboneliği kullanılıyorsa yüksek çekirdekli bare-metal worker düğümlerinin kapsanma koşulu **doğrulanmalı**.

### Bütçe onayı, süre ve imha planı
- [ ] **Yazılı XL bütçe onayı:** [aws-ipi.md Faz 0](aws-ipi.md#faz-0--bütçe-ve-onay-kapısı) onay kaydına **ek** olarak bare-metal havuzu için ayrı yazılı onay alındı (onaylayan kişi, para birimiyle üst sınır, AWS Pricing Calculator tarihli çıktısı).
- [ ] **Bütçe alarmı etkin:** AWS Budgets bütçesi (ve isteğe bağlı CloudWatch `EstimatedCharges` alarmı) onaylı yeni üst sınıra göre güncellendi.
- [ ] **En uzun açık kalma süresi belirlendi:** Metal worker havuzunun en fazla kaç saat açık kalacağı (öneri: aynı oturum, en fazla birkaç saat) yazıldı ve takvime iki hatırlatma (süre dolmadan 1 saat önce ve bitiş anı) eklendi.
- [ ] **İmha planı ve sorumlu belli:** Oturum sonunda önce metal `MachineSet`'i sıfıra indirip silecek, ardından taban cluster'ı imha edip `aws-orphan-scan.sh` çıktısını ve ertesi gün AWS faturasını doğrulayacak kişi belirlendi.

---

## Metal `MachineSet` ekleme ve kaldırma taslağı

> **Uyarı — PLAN TASLAĞI — ÇALIŞTIRILMADI:** Bu bölümdeki YAML iskeleti ve `oc` komutları **plan taslağıdır**; hiçbir OpenShift 4.22 veya 5.0 AWS cluster'ında çalıştırılmamıştır. Açık bütçe onayı ve kota doğrulaması olmadan `oc apply` veya `oc scale` komutlarını **çalıştırmayın**.

**Gerekli yetki:** Tüm yazma komutları (`oc apply`, `oc scale`, `oc delete`) cluster içinde **`cluster-admin`** yetkisi gerektirir.

### 1. Mevcut worker `MachineSet` değerlerini okuma (salt okunur)

Yeni bir metal `MachineSet` oluştururken AMI kimliği, güvenlik grubu, alt ağ adı, IAM instance profili ve `infraID` değerlerini tahmin etmezsiniz; bunları mevcut bir standart worker `MachineSet` kaynağından okursunuz:

```bash
oc get infrastructure cluster -o jsonpath='{.status.infrastructureName}{"\n"}'
oc get machinesets -n openshift-machine-api
oc get machineset <existing-worker-machineset> -n openshift-machine-api -o yaml > /tmp/worker-machineset-ref.yaml
```

- `oc get infrastructure cluster`: Cluster'ın benzersiz `infraID` değerini yazar (ör. `ocp-a1b2c`).
- `oc get machinesets -n openshift-machine-api`: Mevcut worker `MachineSet` adlarını, AZ'lerini ve replica sayılarını listeler.
- `-o yaml > /tmp/worker-machineset-ref.yaml`: Hedef sürümdeki (4.22 veya 5.0) güncel `AWSMachineProviderConfig` alanlarını (`ami.id`, `blockDevices`, `iamInstanceProfile`, `securityGroups`, `subnet`, `tags`, `metadataServiceOptions`) birebir referans almak için dışa aktarır. Bu dosyayı repo dışına yazın.

### 2. Metal `MachineSet` YAML iskeleti (yer tutuculu)

Aşağıdaki iskelet **güvenlik gereği `replicas: 0` ile başlar**; böylece YAML yalnızca uygulandığında hemen ücretli bir `*.metal` EC2 instance'ı başlatılmaz. Tüm `<...>` yer tutucuları 1. adımdaki referans çıktıdan alınır:

```yaml
# PLAN DRAFT - NOT EXECUTED
# Reference skeleton for adding an AWS bare-metal worker MachineSet to ENV-10 (AWS IPI).
# Required cluster permission: cluster-admin
# Verify exact AWSMachineProviderConfig fields against an existing worker MachineSet
# on your target cluster (OpenShift 4.22 or 5.0) before use.
apiVersion: machine.openshift.io/v1beta1
kind: MachineSet
metadata:
  name: <infra-id>-metal-<az>
  namespace: openshift-machine-api
  labels:
    machine.openshift.io/cluster-api-cluster: <infra-id>
spec:
  # Keep replicas at 0 in the manifest; scale up only after explicit budget approval.
  replicas: 0
  selector:
    matchLabels:
      machine.openshift.io/cluster-api-cluster: <infra-id>
      machine.openshift.io/cluster-api-machineset: <infra-id>-metal-<az>
  template:
    metadata:
      labels:
        machine.openshift.io/cluster-api-cluster: <infra-id>
        machine.openshift.io/cluster-api-machine-role: worker
        machine.openshift.io/cluster-api-machine-type: metal
        machine.openshift.io/cluster-api-machineset: <infra-id>-metal-<az>
    spec:
      metadata:
        labels:
          node-role.kubernetes.io/worker: ""
          node-role.kubernetes.io/metal: ""
      # Optional: isolate bare-metal nodes so regular container Pods do not land here.
      # Match tolerations in HyperConverged spec.workloads.nodePlacement (verify in M22).
      taints:
        - key: node-role.kubernetes.io/metal
          effect: NoSchedule
      providerSpec:
        value:
          apiVersion: awsproviderconfig.openshift.io/v1beta1
          kind: AWSMachineProviderConfig
          ami:
            id: <rhcos-ami-id-from-existing-machineset>
          blockDevices:
            - ebs:
                encrypted: true
                volumeSize: 120
                volumeType: gp3
          credentialsSecret:
            name: aws-cloud-credentials
          deviceIndex: 0
          iamInstanceProfile:
            id: <infra-id>-worker-profile
          # Must be an OpenShift Virtualization supported bare-metal instance type (e.g. c5n.metal)
          # available in <az> and covered by EC2 Service Quotas.
          instanceType: <metal-instance-type>
          placement:
            availabilityZone: <az>
            region: <region>
          securityGroups:
            - filters:
                - name: tag:Name
                  values:
                    - <infra-id>-worker-sg
          subnet:
            filters:
              - name: tag:Name
                values:
                  - <infra-id>-private-<az>
          tags:
            # Critical: allows openshift-install destroy cluster and aws-orphan-scan.sh to track the instance.
            - name: kubernetes.io/cluster/<infra-id>
              value: owned
            - name: course
              value: openshift-m17
            - name: owner
              value: <owner-tag>
            - name: expires
              value: <YYYY-MM-DD>
          userDataSecret:
            name: worker-user-data
```

> **Not — Şema doğrulaması (`doğrulanmalı`):** OpenShift 4.22 ve 5.0'da `AWSMachineProviderConfig` içindeki `securityGroups` etiket adları (ör. `<infra-id>-node` ve `<infra-id>-lb` veya `<infra-id>-worker-sg`), `subnet` filtreleri, `metadataServiceOptions` (IMDSv2) ve `blockDevices` varsayılanları mevcut cluster'ın kendi worker `MachineSet` çıktısına göre değişebilir. Uygulama öncesinde `/tmp/worker-machineset-ref.yaml` ile satır satır karşılaştırılmalıdır.

### 3. Uygulama, ölçekleme ve izleme (PLAN TASLAĞI — ÇALIŞTIRILMADI)

Onaylı bir oturumda tanımı önce `replicas: 0` ile oluşturur, ardından onaylanan sayıya ölçeklersiniz:

```bash
# 1. Dry-run syntax check against the cluster API (read-only)
oc apply --dry-run=server -f ~/ocp-install/metal-machineset.yaml

# 2. Create the MachineSet with replicas: 0 (no EC2 instance launched yet)
oc apply -f ~/ocp-install/metal-machineset.yaml

# 3. Scale up ONLY after written XL budget approval (starts EC2 bare-metal billing immediately)
oc scale machineset <infra-id>-metal-<az> -n openshift-machine-api --replicas=1

# 4. Watch Machine provisioning and Node readiness
oc get machinesets,machines -n openshift-machine-api
oc get nodes -l node-role.kubernetes.io/metal -o wide
```

- `oc apply --dry-run=server`: Sunucu tarafında şema ve yetki doğrulaması yapar; kaynak oluşturmaz.
- `oc scale ... --replicas=1`: AWS EC2 API'sine bare-metal instance başlatma isteği gönderir; **XL ücretlendirme bu komutla başlar**. Bare-metal instance'ların fiziksel donanım açılışı (BIOS/POST + RHCOS önyükleme) standart sanal EC2 instance'larından daha uzun sürer (gerçek süre bu planda **doğrulanmadı**).
- Node `Ready` olduktan sonra donanım sanallaştırma desteğinin çekirdek tarafından görüldüğünü doğrulamak için M22'deki OpenShift Virtualization kurulum ve `HyperConverged` kontrolleri izlenir.

### 4. Kaldırma ve sıfıra indirme (PLAN TASLAĞI — ÇALIŞTIRILMADI)

Metal düğümlerle işiniz bittiği anda — taban cluster'ı henüz imha etmeseniz bile — metal havuzunu **hemen sıfıra indirip silin**:

```bash
# 1. Stop or delete all VirtualMachines running on metal nodes before scaling down
oc get vm,vmi -A

# 2. Scale the bare-metal MachineSet to 0 (triggers node drain and EC2 termination)
oc scale machineset <infra-id>-metal-<az> -n openshift-machine-api --replicas=0

# 3. Wait until no metal Machine or Node remains
oc get machines -n openshift-machine-api -l machine.openshift.io/cluster-api-machineset=<infra-id>-metal-<az>
oc get nodes -l node-role.kubernetes.io/metal

# 4. Delete the MachineSet object once replicas and Machines are 0
oc delete machineset <infra-id>-metal-<az> -n openshift-machine-api
```

Ardından AWS tarafında ilgili bare-metal EC2 instance'ının gerçekten `terminated` durumuna geçtiğini ve bağlı yetim EBS birimi kalmadığını **salt okunur** AWS CLI komutuyla teyit edin:

```bash
aws ec2 describe-instances \
  --region <region> \
  --filters "Name=tag:kubernetes.io/cluster/<infra-id>,Values=owned" \
            "Name=instance-type,Values=<metal-instance-type>" \
  --query 'Reservations[].Instances[].[InstanceId,InstanceType,State.Name,LaunchTime]' \
  --output table
```

Beklenen sonuç: çıktı ya boştur ya da listelenen tüm `*.metal` instance'ları **`terminated`** durumundadır. `running` veya `stopping` durumunda bir satır varsa oturumu kapatmayın; `Machine` silme olaylarını (`oc describe machine ... -n openshift-machine-api`) inceleyin.

---

## Maliyet tahmini yöntemi

> **Uyarı — Fiyat rakamı yazılmaz:** Bu belgede hiçbir saatlik, aylık veya birim fiyat rakamı yer almaz; AWS fiyatları bölgeye, instance nesline ve zamana göre değişir. Herhangi bir `*.metal` kaynağı açmadan önce maliyeti aşağıdaki yöntemle **kendi bölgeniz ve tarihli olarak** hesaplamak zorunludur.

### 1. AWS Pricing Calculator ile oturum ve günlük tahmin

1. **AWS Pricing Calculator** (<https://calculator.aws/>) sayfasını açın → **Create estimate** → taban cluster'ın kurulu olduğu **bölgeyi** seçin.
2. **Taban cluster maliyetini ayrı satırda tutun:** [aws-ipi.md — Maliyet](aws-ipi.md#maliyet) bölümündeki kaynaklar (3 control plane, standart worker'lar, EBS, NAT gateway, EIP/public IPv4, 2 NLB + 1 Classic LB, Route 53, S3) metal havuzundan bağımsız olarak işlemeye devam eder.
3. **Amazon EC2 (bare metal) satırını ekleyin:**
   - Seçtiğiniz ve doğruladığınız `*.metal` instance tipini (ör. `c5n.metal`) ve adedini (ör. tek düğüm testi için `1`, canlı göç için `2`) girin.
   - Ödeme modeli olarak kısa ömürlü lab oturumu için **On-Demand** seçin (Savings Plans veya Reserved Instances kısa lab oturumları için uygun değildir).
   - Kullanım süresini **iki ayrı senaryo** için hesaplayın:
     - **Planlı oturum:** ör. 3–4 saatlik tek çalışma penceresi.
     - **Unutulursa 24 saat (veya hafta sonu):** metal düğümün kapatılmayıp açık unutulması durumunda oluşacak maliyeti görmek için.
4. **Ek depolama ve veri aktarımı satırlarını ekleyin:**
   - Metal düğüm başına EBS kök birimi (varsayılan `gp3`, en az 120 GiB).
   - VM disk imajları ve kalıcı diskleri için oluşturulacak ek EBS/PVC kapasitesi veya RWX depolama çözümü (ODF/EFS vb. kullanılacaksa ayrıca hesaplanır).
   - Canlı göç veya depolama replikasyonu farklı AZ'ler arasında yapılıyorsa AZ'ler arası veri aktarımı.
5. Hesaplayıcı çıktısını tarih, bölge ve paylaşım bağlantısıyla repo dışındaki onay kaydınıza işleyin.

### 2. Saatlik ve saniyelik ücretlendirme farkı

- Amazon EC2 On-Demand instance'ları — desteklenen işletim sistemleri ve bare-metal instance'lar dahil — **saniye bazında (per-second billing)** ücretlendirilir; her başlatma için **60 saniye asgari ücret** uygulanır (AWS EC2 On-Demand dokümantasyonu; RHCOS/BYOS kurulumlarında ek OS lisans ücreti oluşmadığı ve saniyelik ücretlendirmenin seçilen metal aile için geçerli olduğu uygulama öncesi AWS fiyat sayfasından **doğrulanmalı**).
- Fiyat tabloları genellikle saatlik birim üzerinden gösterilir. Saniyelik ücretlendirme kısa bir oturumu tam saate yuvarlamasa da, `*.metal` instance'lar tek bir fiziksel sunucunun tüm çekirdek ve belleğini tahsis ettiğinden **dakika/saat başına harcama hızı standart sanal EC2 worker'larına kıyasla katbekat yüksektir** (**XL** maliyet sınıfı).
- Bu nedenle metal havuzunu ancak OpenShift Virtualization Operator'ı ve lab dosyaları tamamen hazır olduktan sonra ölçekleyip (`replicas > 0`), test bittiği saniyede `replicas: 0` yapmak maliyeti doğrudan azaltır.

### 3. Çalışmayan (boşta duran veya durdurulan) metal node'un maliyeti

- **Boşta açık (`running`) metal node:** Üzerinde hiç `VirtualMachine` veya Pod çalışmasa bile, AWS o fiziksel sunucuyu size tahsis ettiği için tam On-Demand ücreti işlemeye devam eder.
- **Durdurulan (`stopped`) metal node:** EC2 konsolundan bir metal düğümü elle durdurmak **doğru yöntem değildir**. Birincisi, bağlı EBS kök ve veri diskleri var olduğu sürece ücretlenmeye devam eder; ikincisi, OpenShift Machine API (özellikle `MachineHealthCheck` tanımlıysa) durdurulan düğümü arızalı sayıp **yeni bir `*.metal` instance'ı daha başlatabilir**.
- **Maliyeti gerçekten durdurma yolu:** `MachineSet` ölçeğini `0` yapmak (`--replicas=0`), `Machine` nesnesinin silindiğini ve EC2 instance'ının **`terminated`** durumuna geçtiğini doğrulamaktır.

### 4. Bütçe alarmı sınırı

[aws-ipi.md Faz 0](aws-ipi.md#faz-0--bütçe-ve-onay-kapısı) bölümündeki AWS Budgets bütçesini ve (isteğe bağlı) CloudWatch faturalandırma alarmını metal oturumundan önce güncelleyin. Ancak şu gerçeği unutmayın:

- AWS Budgets harcamayı **durdurmaz**, yalnızca bildirim gönderir ve günde en çok üç kez (tipik olarak 8–12 saat arayla) güncellenir (AWS Budgets dokümantasyonu).
- XL sınıfı bir `*.metal` düğüm açık unutulursa ilk bütçe e-postası ulaşana kadar ciddi tutar oluşabilir. Sizi koruyan birincil mekanizma bütçe alarmı değil, takvim hatırlatmalı **`replicas: 0` ve aynı gün imha disiplinidir**.

---

## Kapatma ve imha disiplini

Bu ortamda temizlik her zaman **iki aşamada** yapılır; metal havuzu açıkken doğrudan `openshift-install destroy cluster` çalıştırmak yerine önce metal `MachineSet`'i kontrollü biçimde sıfırlamak daha güvenlidir:

1. **Aşama 1 — Metal havuzunu kaldırın:**
   - Metal düğümlerdeki tüm `VirtualMachine` nesnelerini ve bunlara ait geçici PVC'leri silin.
   - Metal `MachineSet` kaynağını `replicas: 0` yapın ([Kaldırma ve sıfıra indirme](#4-kaldırma-ve-sıfıra-indirme-plan-taslağı--çalıştırılmadı)), `Machine` ve `Node` nesnelerinin kaybolduğunu ve AWS EC2 tarafında `*.metal` instance'ının **`terminated`** olduğunu doğrulayın.
   - `MachineSet` nesnesini silin (`oc delete machineset ...`).
   - `MachineSet` YAML'ında `kubernetes.io/cluster/<infra-id>: owned` etiketi eksik yazıldıysa `openshift-install destroy cluster` o metal instance'ı **görmez ve yetim bırakır**. Aşama 1'deki doğrudan EC2 kontrolü bu riski ortadan kaldırır.
2. **Aşama 2 — Taban cluster'ı imha edin ve yetim kaynak taraması yapın:**
   - [aws-ipi.md Faz I — İmha, yetim kaynak taraması ve sıfır fatura doğrulaması](aws-ipi.md#faz-i--i̇mha-yetim-kaynak-taraması-ve-sıfır-fatura-doğrulaması) adımlarının tamamını uygulayın (`metadata.json` yedeği, `openshift-install destroy cluster`, STS kullanıldıysa `ccoctl aws delete`).
   - Salt okunur yetim kaynak tarama betiğini ([`scripts/m17/aws-orphan-scan.sh`](../../scripts/m17/aws-orphan-scan.sh)) çalıştırın ve çıkış kodunun `0` (hiçbir kalıntı yok) olduğunu doğrulayın:

```bash
"$REPO_DIR/scripts/m17/aws-orphan-scan.sh" \
  --infra-id "$INFRA_ID" \
  --region "$AWS_REGION" \
  --base-domain "$BASE_DOMAIN" \
  --user-tag "owner=$OWNER_TAG"
```

- Betik; `kubernetes.io/cluster/<infraID>`, `sigs.k8s.io/cluster-api-provider-aws/cluster/<infraID>`, `openshiftClusterID` ve `--user-tag` etiketleriyle kalan tüm EC2 instance'larını (bare-metal dahil), EBS birimlerini, EIP'leri, NAT gateway'leri, yük dengeleyicileri, IAM nesnelerini ve Route 53 kayıtlarını **salt okunur** olarak listeler.
- Ertesi gün AWS **Billing and Cost Management** → **Bills** / **Cost Explorer** ekranından bare-metal EC2 ve EBS kalemlerinin sıfırlandığını doğrulayın.

---

## Eğitmen Notu

- **Sınıfta nasıl işlenir:** Bu profil ders içinde **kurulmaz**; M17 S9 / LAB-17-10'da ve M22'de (OpenShift Virtualization destek matrisi) mimari karşılaştırma olarak anlatılır. Öğrencilere "bulutta desteklenen OpenShift Virtualization neden bare metal ister, MachineSet ile mevcut bir IPI cluster'ına nasıl eklenir ve neden XL maliyet sınıfındadır" soruları bu belge ve M17 D9 diyagramı üzerinden tartışılır.
- **Vurgulanacak üç nokta:** (1) Control plane'in standart EC2'de kalıp yalnızca VM taşıyan worker havuzunun `*.metal` yapılması; (2) boşta duran veya elle durdurulan metal node'un maliyet ve Machine API riskleri; (3) `kubernetes.io/cluster/<infraID>: owned` etiketi ile imha öncesi `replicas: 0` zorunluluğu.
- **Hiçbir öğrenciye zorunlu tutulmaz:** Öğrencilerden kendi AWS hesaplarında `*.metal` instance açmaları kesinlikle istenmez.

---

## Doğrulama durumu

**Durum: `PLANNED` / `DOCUMENTED`.** Bu belgedeki hiçbir adım gerçek bir AWS hesabında çalıştırılmadı; `FUNCTIONALLY_VERIFIED` değildir. İleride bu profil için yazılı bütçe onayı verilir ve sahip tarafından uygulanırsa gerçek süreler, doğrulanan instance tipleri, maskelenmiş çıktılar ve gerçekleşen Billing/Cost Explorer maliyetleri [field-notes.md](field-notes.md) dosyasına ve `evidence/ENV-10-aws-bare-metal/` altına kaydedilir.

| Bölüm / aşama | Durum | Not |
|---|---|---|
| Kurs içi konum ve mimari tasarım (M17 D9) | `DOCUMENTED` | `docs/program.md` ve `aws-ipi.md` ile uyumlu; çalıştırılmadı |
| OpenShift Virtualization AWS bare metal GA desteği | `DOCUMENTED` | `virt-cloud-platforms.adoc` (`enterprise-4.22`, 2026-12-07) ile doğrulandı; `c5n.metal` örnek olarak teyit edildi |
| Desteklenen tam `*.metal` instance ailesi listesi (4.22 / 5.0) | `PLANNED` | **`doğrulanmalı`** — tam liste ve 5.0 farkları henüz doğrulanmadı |
| EC2 vCPU / metal Service Quotas kontrolü | `PLANNED` | Hesaba ve bölgeye özgü; çalıştırılmadı |
| Metal `MachineSet` YAML taslağı ve `oc` komutları | `PLANNED` | Çalıştırılmadı; hedef cluster şemasıyla doğrulanmalı |
| Maliyet tahmini yöntemi ve imha akışı | `DOCUMENTED` | Fiyat rakamı yok; gerçek oturumda uygulanmadı |

Bu belgede **`doğrulanmalı`** olarak işaretlenen noktalar:

1. OpenShift 4.22 ve 5.0'da OpenShift Virtualization için desteklenen **tam** AWS `*.metal` instance tipleri listesi (`c5n.metal` dışındaki aileler ve 5.0 dalındaki farklar).
2. AWS'de ARM64 (`*.metal`) instance'larının OpenShift Virtualization 4.22/5.0 destek durumu.
3. Seçilen `*.metal` instance tipinin hedef AWS bölgesindeki AZ bulunurluğu ve ilgili Service Quotas kota kodu.
4. `AWSMachineProviderConfig` alanlarının (`securityGroups` etiket adları, `subnet` filtreleri, `metadataServiceOptions`, `blockDevices`) hedef 4.22 ve 5.0 cluster'larındaki mevcut worker `MachineSet` ile birebir uyumu.
5. `Manual` + STS kipinde kurulan bir IPI cluster'ında `openshift-machine-api` IAM rolünün bare-metal instance açma izni kapsamı.
6. Metal düğümler için taint / label yapısının OpenShift Virtualization `HyperConverged` `spec.workloads.nodePlacement` alanıyla tam eşleşmesi (M22 kapsamı).
7. AWS'de OpenShift Virtualization canlı göçü (live migration) için 4.22 ve 5.0'da desteklenen RWX depolama seçenekleri (ODF, EFS vb.).
8. 60 günlük değerlendirme aboneliğinin yüksek çekirdekli bare-metal AWS worker düğümlerini kapsama koşulları.
9. RHCOS/BYOS kurulu seçilen `*.metal` ailesinde saniyelik On-Demand ücretlendirmenin (60 saniye asgari) ve ek OS lisans ücreti olmadığının AWS fiyat sayfasından teyidi.
10. Bare-metal EC2 instance'ının açılış ve `Machine` hazır olma süresi ile `replicas: 0` sonrası sonlanma süresi.

---

## Kaynaklar

Tam kaynak kataloğu [docs/references.md](../../docs/references.md), doğrulanmış sürümler [versions.yaml](../../versions.yaml) dosyasındadır. `docs.redhat.com` otomatik erişime HTTP 403 döndürdüğü için OpenShift dokümanları kaynak deposundan (`github.com/openshift/openshift-docs`) okunmuştur.

| Kaynak | Ne için kullanıldı | Doğrulama tarihi |
|---|---|---|
| <https://raw.githubusercontent.com/openshift/openshift-docs/enterprise-4.22/modules/virt-cloud-platforms.adoc> | OpenShift Virtualization'ın AWS bare metal (ör. `c5n.metal`, IPI) ve ROSA üzerinde GA desteği | 2026-12-07 |
| <https://raw.githubusercontent.com/openshift/openshift-docs/enterprise-4.22/modules/virt-compatible-platforms.adoc> | Desteklenen platformlar ve diğer bulut bare-metal kısıtları | 2026-12-07 |
| <https://raw.githubusercontent.com/openshift/openshift-docs/enterprise-5.0/virt/release_notes/virt-5-0-release-notes.adoc> | OpenShift Virtualization 5.0: `hco.kubevirt.io/v1` varsayılan API, `v1beta1` kullanımdan kaldırıldı | 2026-12-07 |
| <https://www.redhat.com/en/resources/openshift-virtualization-faq> | OpenShift Virtualization'ın ayrı ürün olmadığı, self-managed OpenShift / OVE / ROSA aboneliklerine dahil olduğu | 2026-12-07 |
| `openshift/openshift-docs` (`enterprise-4.22`) — `modules/virt-cpu-requirements.adoc`, `modules/virt-storage-requirements.adoc`, `modules/virt-live-migration-requirements.adoc` | Donanım sanallaştırma (Intel VT-x / AMD-V), varsayılan Virt `StorageClass`, canlı göç için RWX depolama gereği | 2026-12-07 |
| `openshift/openshift-docs` (`enterprise-5.0` / `enterprise-4.22`) — `modules/installation-aws-limits.adoc`, `modules/installation-uninstall-clouds.adoc` | Taban AWS IPI kaynak envanteri, kota bağlamı ve imha davranışı | 2026-12-08 |
| <https://calculator.aws/> | AWS Pricing Calculator — kurulum öncesi tarihli maliyet tahmini yöntemi | 2026-12-08 |
| <https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-managing-costs.html> | AWS Budgets yalnızca uyarı verir, harcamayı durdurmaz; güncelleme sıklığı | 2026-12-08 |
| <https://docs.aws.amazon.com/rosa/latest/userguide/what-is-rosa.html> | ROSA ile self-managed AWS OpenShift farkları | 2026-12-08 |
| [aws-ipi.md](aws-ipi.md) · [`scripts/m17/aws-orphan-scan.sh`](../../scripts/m17/aws-orphan-scan.sh) · [`scripts/m17/aws-preflight.sh`](../../scripts/m17/aws-preflight.sh) | Taban `ENV-10 (AWS IPI)` kılavuzu ve salt okunur AWS doğrulama / yetim tarama betikleri | 2026-12-08 |
