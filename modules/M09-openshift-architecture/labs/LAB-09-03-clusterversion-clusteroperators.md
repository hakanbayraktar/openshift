# LAB-09-03 — ClusterVersion ve ClusterOperator Okuma

Bu labda OpenShift'i ayakta tutan Operator modelini okursunuz: CVO'nun `ClusterVersion` nesnesini, CVO'nun kendisinin release image'dan çalıştığını, release image'ın içeriğini, bir `ClusterOperator`'ın koşullarını ve `relatedObjects` üzerinden operand'a inişi, etkin capability'leri ve bir bileşenin CVO'ya mı yoksa OLM'e mi ait olduğunu. Son olarak bir ClusterOperator'ın tanılama verisini `oc adm inspect` ile yerel bir dizine toplarsınız. Bütün adımlar salt okunurdur.

| | |
|---|---|
| **Modül** | M09 — OpenShift Mimarisi |
| **Seviye** | Seviye 2 |
| **Süre** | ~30 dk |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` |
| **Gerekli yetki** | **cluster-admin** (`kubeadmin`), yalnızca okuma. `ClusterVersion`, `ClusterOperator`, `openshift-*` namespace'leri ve `oc adm inspect` cluster-admin ister; Developer Sandbox'ta (`ENV-00`) yapılamaz |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu lab 2026-12-10'da kursun GCP VM'inde (OpenShift Local 5.0.0, izleme açık) baştan sona prova edildi; "Gerçek çıktı" blokları ve görüntüler bu provadandır. Provada `oc login -u kubeadmin` yerine OpenShift Local'ın `crc-admin` context'i kullanıldı (aynı kimlik). `oc adm release info` pull secret'sız da çalıştı (~3 sn).

> **Not — LAB-16-05 ile fark:** LAB-16-05 aynı `ClusterVersion` nesnesine "OpenShift Local'da hangi bileşenler eksik veya yönetilmiyor?" diye bakar (override listesi, `baselineCapabilitySet: None`). Bu labda soru **"Platformu kim ayakta tutuyor ve sağlıksız bir bileşende ilk nereye bakarım?"**dır.

## Amaç

Bu lab sonunda:

- `ClusterVersion` nesnesinden sürümü, hedef release image'ı, geçmişi ve koşulları **okuyabileceksiniz** (H4).
- CVO'nun release image'dan çalıştığını ve release image'ın neler taşıdığını **gösterebileceksiniz** (H5).
- Bir `ClusterOperator`'ın koşullarını **yorumlayabilecek** ve `relatedObjects` üzerinden operand'a **inebileceksiniz** (H4).
- Etkin capability'leri ve bunların ClusterOperator listesine etkisini **açıklayabileceksiniz** (H5).
- Bir bileşenin CVO'ya mı OLM'e mi ait olduğunu kanıtla **sınıflandırabileceksiniz** (H5).

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Ön kontrol ~2 dk · Adım 1 ~4 dk · Adım 2 ~3 dk · Adım 3 ~5 dk (+ image okuma beklemesi) · Adım 4 ~6 dk · Adım 5 ~3 dk · Adım 6 ~4 dk · Adım 7 ~3 dk
- **Bekleme:** Adım 3'teki `oc adm release info` release image'ın meta verisini registry'den okur (ölçülmedi). Bu sırada README 5.9'daki koşul matrisini tartışın.
- Süreler tahminidir.

## Ön Koşullar

- [ ] Ders notunun 5.9 bölümü (Operator modeli) okundu.
- [ ] OpenShift Local çalışıyor ve `oc get co` kararlı (bütün satırlar `PROGRESSING=False`).
- [ ] Adım 3 için pull secret `~/pull-secret.txt` olarak VM'de (ENV-01 F.1–F.2). İçeriğini ekrana basmayın.

**Ön kontrol:**

```bash
mkdir -p ~/m09/lab-09-03
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
oc whoami
oc get co --no-headers | awk '$3!="True" || $4!="False" || $5!="False"' | head
```

**Açıklama:**

- Son satır, `AVAILABLE=True`, `PROGRESSING=False`, `DEGRADED=False` **olmayan** ClusterOperator satırlarını gösterir (`awk` sütun 3, 4, 5'i denetler). Boş çıktı, labın başlangıç koşulunun sağlandığını gösterir. Satır çıkarsa not edin; Adım 4'te tam o satırı inceleyeceksiniz.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
kubeadmin
```

`awk` satırı hiçbir şey yazmadı: 25 ClusterOperator'ın hepsi `True False False`.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 veya 4.22.14 | DOCUMENTED (5.0.0 prova edildi) | Deneysel — desteklenmiyor. Bazı capability'ler kapalı ve üç bileşen (`cloud-credential`, `cluster-autoscaler`, `cloud-controller-manager`; Deployment + ClusterOperator, toplam 6 override kaydı) override ile CVO yönetiminden çıkarılmış (5.0.0'da gözlendi; LAB-16-05); `oc get co` listesi gerçek bir cluster'dan kısa (5.0.0'da 25 satır) |
| `ENV-01 (yerel)` | DOCUMENTED | Aynı |
| `ENV-00` Developer Sandbox | NOT_APPLICABLE | cluster-admin yok |

## Senaryo

Nöbet el kitabının ikinci sayfasını yazıyorsunuz: "Bir ClusterOperator kırmızıya dönerse ilk beş dakikada ne yaparım?" Bunun için önce sağlıklı bir cluster'da her bilginin nerede durduğunu öğreneceksiniz: sürüm nerede yazılı, platformu kim kurdu, bir Operator'ın operand'ı nerede, bir bileşen hiç kurulmamışsa bunu nereden anlarım? Bulgularınızı `~/m09/lab-09-03/notes.md` dosyasına yazacaksınız.

```mermaid
flowchart LR
    CV["ClusterVersion/version"] --> CVO["CVO Pod'u<br/>(release image)"]
    CVO --> CO["ClusterOperator'lar"]
    CO -->|relatedObjects| OPD["Operand namespace'i"]
    CV -->|capabilities| CAP["Etkin / kapalı bileşenler"]
```

## Adımlar

### Adım 1 — `ClusterVersion`: sürüm, hedef image, geçmiş, koşullar

```bash
oc get clusterversion
oc get clusterversion version -o jsonpath='{"desired.version="}{.status.desired.version}{"\ndesired.image="}{.status.desired.image}{"\n"}'
oc get clusterversion version -o jsonpath='{range .status.history[*]}{.state}{"  "}{.version}{"  "}{.startedTime}{" → "}{.completionTime}{"\n"}{end}'
oc get clusterversion version -o jsonpath='{range .status.conditions[*]}{.type}={.status}  {.reason}{"\n"}{end}'
```

**Açıklama:**

- `oc get clusterversion`: CVO'nun tek satırlık özeti. `VERSION` cluster'ın sürümü; `PROGRESSING=True` bir güncellemenin sürdüğünü gösterir (arıza değildir).
- `{.status.desired.version}`, `{.status.desired.image}`: CVO'nun hedeflediği sürüm ve release image'ın **digest'li** adresi. Bu image bir OpenShift sürümünün tamamıdır (M16).
- `{.status.history[*]}`: Cluster'ın geçtiği sürümler. `Completed` başarıyla tamamlanmış, `Partial` yarım kalmış bir güncellemeyi gösterir. OpenShift Local'da tek satır beklenir (yükseltme yolu yoktur).
- `{.status.conditions[*]}`: `ClusterVersion`'ın koşulları (`Available`, `Progressing`, `Failing`, `RetrievedUpdates`, `Upgradeable` ve diğerleri). Belge `oc describe clusterversion`'ı da aynı bilgi için önerir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME      VERSION   AVAILABLE   PROGRESSING   SINCE   STATUS
version   5.0.0     True        False         38d     Cluster version is 5.0.0
desired.version=5.0.0
desired.image=quay.io/crcont/ocp-release@sha256:9caa834080035fdeff443c86d5dd6a2ca68d4618bdcfa11bbaa0eae530713f99
Completed  5.0.0  2026-11-01T03:49:33Z → 2026-11-01T04:29:05Z
RetrievedUpdates=True  
Upgradeable=False  ClusterVersionOverrides
ImplicitlyEnabledCapabilities=False  AsExpected
ReleaseAccepted=True  PayloadLoaded
Available=True  
Failing=False  
Progressing=False  
```

İki dikkat çekici nokta var. (1) Release image `quay.io/crcont/ocp-release` adresinden geliyor: OpenShift Local, Red Hat'in `quay.io/openshift-release-dev/ocp-release` image'ı yerine bazı bileşenleri değiştirilmiş kendi release image'ını kullanır (Adım 3). (2) `Upgradeable=False` ve sebebi `ClusterVersionOverrides`: OpenShift Local'daki override'lar alt/ana sürüm güncellemesini engeller (Challenge 2). Boş `reason` alanları bu koşullarda sebep yazılmadığını gösterir. `history` tek satırdır.

![LAB-09-03 Ön kontrol ve Adım 1: ClusterVersion](images/LAB-09-03-adim-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `version  5.0.0  True  False`: Sürüm 5.0.0, güncelleme yok.
2. **2 numaralı çerçeve** — `desired.image=quay.io/crcont/ocp-release@sha256:…`: Hedef release image'ın digest'li adresi; OpenShift Local'ın kendi release image'ı.
3. **3 numaralı çerçeve** — `Completed  5.0.0 …`: Tek satırlık geçmiş; kurulum tamamlanmış.
4. **4 numaralı çerçeve** — `Upgradeable=False  ClusterVersionOverrides`: Override'lar sürüm yükseltmeyi engelliyor.


**Doğrulama:** `notes.md`'ye sürümü, release image digest'inin ilk 12 karakterini ve `history` satır sayısını yazın.

### Adım 2 — CVO'nun kendisi: release image'ın içinden çalışır

```bash
oc get pods -n openshift-cluster-version
oc get deployment cluster-version-operator -n openshift-cluster-version -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
oc get clusterversion version -o jsonpath='{.status.desired.image}{"\n"}'
```

**Açıklama:**

- `openshift-cluster-version`: CVO'nun namespace'i. CVO sıradan bir Deployment'tır.
- İkinci ve üçüncü komut iki image adresini alt alta yazar. Aynı digest'i görmeniz, CVO'nun **release image'ın kendisinden** çalıştığını gösterir: sürümün içindeki manifest'leri uygulayan program, o sürümün içinde gelir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME                                        READY   STATUS    RESTARTS   AGE
cluster-version-operator-7d495bbc95-vq2bl   1/1     Running   0          173m
quay.io/crcont/ocp-release@sha256:9caa834080035fdeff443c86d5dd6a2ca68d4618bdcfa11bbaa0eae530713f99
quay.io/crcont/ocp-release@sha256:9caa834080035fdeff443c86d5dd6a2ca68d4618bdcfa11bbaa0eae530713f99
```

İki adres birebir aynı: CVO, release image'ın kendisinden çalışıyor.

![LAB-09-03 Adım 2: CVO image = desired.image](images/LAB-09-03-adim-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `cluster-version-operator-…  Running`: CVO tek kopyalı bir Deployment.
2. **2 numaralı çerçeve** — CVO Deployment'ının image'ı.
3. **3 numaralı çerçeve** — `ClusterVersion`'ın `desired.image`'ı: 2 ve 3 numaralı çerçeveler aynı digest.


**Doğrulama:** `notes.md`'ye "CVO'nun image'ı = desired.image: evet/hayır" yazın.

### Adım 3 — Release image'ın içinde ne var? (bekleme noktası)

```bash
oc adm release info 2>&1 | head -30
```

Hata alırsanız (kimlik doğrulama veya `unauthorized`), pull secret'ı kimlik dosyası olarak verin:

```bash
oc adm release info -a ~/pull-secret.txt 2>&1 | head -30
oc adm release info -a ~/pull-secret.txt --pullspecs 2>&1 | grep -E 'cluster-etcd-operator|cluster-kube-apiserver-operator|cluster-version-operator'
```

**Açıklama:**

- `oc adm release info`: Argümansız çalışınca cluster'ın **şu anki** release image'ını bulur ve meta verisini okur: sürüm, oluşturulma tarihi, içerdiği manifest sayısı, bileşen sürümleri (`Component Versions` altında Kubernetes ve işletim sistemi) ve bütün bileşen image'larının listesi.
- `-a ~/pull-secret.txt` (`--registry-config`): Registry'ye hangi kimlik dosyasıyla bağlanılacağı. Pull secret yalnızca okunur; ekrana basılmaz.
- `--pullspecs`: Bileşen image'larını digest yerine tam çekme adresiyle gösterir. `grep` üç bileşenin image'ını süzer: etcd Operator'ı, kube-apiserver Operator'ı ve CVO'nun kendisi. Hepsi **aynı release image'ın** içinden gelir.
- `2>&1 | head -30`: Hata iletileri de görünsün diye stderr'i birleştirir ve ilk 30 satırı gösterir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Name:           5.0.0
Digest:         sha256:9caa834080035fdeff443c86d5dd6a2ca68d4618bdcfa11bbaa0eae530713f99
Created:        2026-11-02T03:19:25Z
OS/Arch:        linux/amd64
Manifests:      996
Metadata files: 3

Pull From: quay.io/crcont/ocp-release@sha256:9caa834080035fdeff443c86d5dd6a2ca68d4618bdcfa11bbaa0eae530713f99

Release Metadata:
  Version:  5.0.0
  Upgrades: 4.22.17, 4.22.18, 4.22.19, 4.22.20, 4.22.21, 5.0.0-ec.0, 5.0.0-ec.1, 5.0.0-ec.2, 5.0.0-ec.3, 5.0.0-ec.4, 5.0.0-ec.5, 5.0.0-ec.6, 5.0.0-rc.0, 5.0.0-rc.1, 5.0.0-rc.2, 5.0.0-rc.3, 5.0.0-rc.4, 5.0.0-rc.5, 5.0.0-rc.6, 5.0.0-rc.7, 5.0.0-rc.8
  Metadata:
    url: https://access.redhat.com/errata/RHEA-2026:4893

Component Versions:
  kubectl          1.36.2
  kubernetes       1.36.5
  kubernetes-tests 1.36.2
  machine-os       10.2.20261027-0 Red Hat Enterprise Linux CoreOS 10.2

Images:
  NAME                                           DIGEST
  agent-installer-api-server                     sha256:023ebadcf24d4f0692ec0c0793357f8dc8c756411fc989c55c3f0e8460492b2f
  …
```

```text
  cluster-etcd-operator                          quay.io/openshift-release-dev/ocp-v5.0-art-dev@sha256:18a7260dd6f6c08f0a027d33e8cd8d7d33d2bfb7dca9f2737dd3618daa8120ab
  cluster-kube-apiserver-operator                quay.io/crcont/openshift-crc-cluster-kube-apiserver-operator@sha256:8454d3c7bc5bc639b625daa891f301cebe0508fcde0273e60546eb0961cc7645
  cluster-version-operator                       quay.io/openshift-release-dev/ocp-v5.0-art-dev@sha256:363cd1db4c1ad45ec5ec2c471d812a8aec3d821fbe412b67d6ae2808d6aeb630
```

İkinci blok `--pullspecs` satırıdır. Gözlemler:

- Komut pull secret **olmadan** çalıştı ve ~3 sn sürdü; `-a ~/pull-secret.txt` ile çıktı aynıdır. Kaynak koda göre `-a` = `--registry-config`'tir ve argümansız çağrı bağlı cluster'ın sürümünü okur.
- Release image 996 manifest ve 197 bileşen image'ı taşır (`Images` listesi).
- `cluster-kube-apiserver-operator` image'ı Red Hat'in deposundan değil `quay.io/crcont/openshift-crc-…` adresinden gelir: OpenShift Local bu Operator'ı tek node'a uyarlanmış kendi kopyasıyla değiştirmiştir. Gerçek bir cluster'da bütün bileşen image'ları `quay.io/openshift-release-dev/…` altındadır. Bu da OpenShift Local'ın üretimden ayrıldığı bir noktadır.

![LAB-09-03 Adım 3: release image'ın içi](images/LAB-09-03-adim-3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Manifests: 996`: Release image'daki manifest sayısı.
2. **2 numaralı çerçeve** — `Pull From: quay.io/crcont/ocp-release@…`: Release image'ın çekildiği adres.
3. **3 numaralı çerçeve** — `kubernetes 1.36.5`: Bileşen sürümü.
4. **4 numaralı çerçeve** — `machine-os 10.2.20261027-0`: Release'in önerdiği RHCOS; node'un gerçek sürümünü `oc get nodes -o wide` ile doğrulayın.
5. **5 numaralı çerçeve** — `cluster-version-operator` satırı: CVO'nun image'ı da bu listededir. Hemen üstündeki `cluster-kube-apiserver-operator` satırının `quay.io/crcont/…` adresine dikkat edin.


> **Not — `machine-os` satırına dikkat:** M16 (LAB-16-02) `release.txt` dosyasındaki `machine-os` satırının node'ların gerçek RHCOS sürümüyle karıştırılmaması gerektiğini anlatır. Node'un gerçek işletim sistemini `oc get nodes -o wide` (`OS-IMAGE`) ile doğrulayın.

**Doğrulama:** `notes.md`'ye manifest sayısını, `Component Versions` altındaki Kubernetes sürümünü ve `Images` listesindeki satır sayısını (yaklaşık) yazın. Bu kadar bileşeni tek tek güncellemek yerine neden tek bir image kullanılıyor?

### Adım 4 — Bir `ClusterOperator`'ı okuyun ve operand'a inin

`kube-apiserver` ClusterOperator'ını seçin (ön kontrolde sağlıksız bir satır gördüyseniz onu seçin).

```bash
CO=kube-apiserver
oc get co "$CO"
oc get co "$CO" -o jsonpath='{range .status.conditions[*]}{.type}={.status}  [{.reason}]  {.message}{"\n"}{end}'
oc get co "$CO" -o jsonpath='{range .status.versions[*]}{.name}={.version}{"\n"}{end}'
oc get co "$CO" -o jsonpath='{range .status.relatedObjects[*]}{.group}/{.resource}  {.namespace}  {.name}{"\n"}{end}'
```

**Açıklama:**

- `CO=kube-apiserver`: İncelenecek ClusterOperator'ın adı; başka birini incelemek için yalnızca bu satırı değiştirin.
- `{.status.conditions[*]}`: Dört temel koşul (`Available`, `Progressing`, `Degraded`, `Upgradeable`) ve varsa diğerleri; her birinin `reason` ve `message` alanı. Sağlıksız bir Operator'da kök nedeni çoğunlukla **mesaj** söyler.
- `{.status.versions[*]}`: Operator'ın ve operand'ının raporladığı sürümler. Güncelleme sırasında CVO bu alanlara bakarak her Operator'ın yeni sürüme ulaşıp ulaşmadığını anlar.
- `{.status.relatedObjects[*]}`: Operator'ın "benimle ilgili" dediği nesneler: kendi API nesnesi, Operator namespace'i, operand namespace'i ve diğerleri. Operand'a giden **yol haritası**dır; `oc adm inspect` da bu listeyi kullanır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME             VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
kube-apiserver   5.0.0     True        False         False      39d     
Degraded=False  [AsExpected]  NodeControllerDegraded: All master nodes are ready
Progressing=False  [AsExpected]  NodeInstallerProgressing: 1 node is at revision 11
Available=True  [AsExpected]  StaticPodsAvailable: 1 nodes are active; 1 node is at revision 11
Upgradeable=True  [AsExpected]  KubeletMinorVersionUpgradeable: Kubelet and API server versions are synced.
EvaluationConditionsDetected=False  [AsExpected]  All is well
raw-internal=5.0.0
kube-apiserver=1.36.5
operator=5.0.0
operator.openshift.io/kubeapiservers    cluster
apiextensions.k8s.io/customresourcedefinitions    
security.openshift.io/securitycontextconstraints    
/namespaces    openshift-config
/namespaces    openshift-config-managed
/namespaces    openshift-kube-apiserver-operator
/namespaces    openshift-kube-apiserver
admissionregistration.k8s.io/mutatingwebhookconfigurations    
admissionregistration.k8s.io/validatingwebhookconfigurations    
controlplane.operator.openshift.io/podnetworkconnectivitychecks  openshift-kube-apiserver  
apiserver.openshift.io/apirequestcounts    
config.openshift.io/nodes    cluster
```

Dört temel koşula ek olarak `EvaluationConditionsDetected` koşulu da var. `MESSAGE` sütunu sağlıklı durumda boştur; ayrıntıyı koşul iletileri verir. `relatedObjects` yalnızca namespace'leri değil, adı boş bırakılmış bütün türleri de (ör. bütün `securitycontextconstraints`, webhook yapılandırmaları) listeler.

![LAB-09-03 Adım 4: koşullar, sürümler, relatedObjects](images/LAB-09-03-adim-4a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Progressing=False` ve `Available=True`: Node revizyon 11'de, statik Pod çalışıyor.
2. **2 numaralı çerçeve** — `operator=5.0.0`: CVO'nun güncelleme sırasında baktığı Operator sürümü.
3. **3 numaralı çerçeve** — `operator.openshift.io/kubeapiservers  cluster`: Operator'ın kendi yapılandırma nesnesi.
4. **4 numaralı çerçeve** — `/namespaces  openshift-kube-apiserver`: Operand namespace'i; bir sonraki komutla buraya inersiniz.


Şimdi `relatedObjects`'te gördüğünüz operand namespace'ine inin:

```bash
oc get pods -n openshift-kube-apiserver
oc get events -n openshift-kube-apiserver --sort-by=.lastTimestamp | tail -5
```

**Açıklama:** Sağlıksız bir Operator'da ikinci bakış yeri burasıdır: operand Pod'ları çalışıyor mu, son olaylar ne söylüyor? Operator Pod'unun log'u üçüncü bakış yeridir (`oc logs deployment/kube-apiserver-operator -n openshift-kube-apiserver-operator --tail=20`).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME                 READY   STATUS    RESTARTS       AGE
kube-apiserver-crc   5/5     Running   1 (173m ago)   173m
172m        Normal    ConfigMapUpdated                         namespace/openshift-kube-apiserver        Updated ConfigMap/kube-control-plane-signer-ca -n openshift-kube-apiserver-operator because it changed
172m        Warning   RotationError                            namespace/openshift-kube-apiserver        cabundleCerts is nil
172m        Warning   RotationError                            namespace/openshift-kube-apiserver        cabundleCerts is nil
172m        Warning   RotationError                            namespace/openshift-kube-apiserver        cabundleCerts is nil
172m        Normal    CertificateUpdated                       pod/kube-apiserver-crc                    Wrote updated configmap: openshift-kube-apiserver/client-ca
```

Sağlıklı bir cluster'da da `Warning` olayları görülebilir: buradaki `RotationError` satırları instance açılırken (son `crc start`, 172 dk önce) sertifika paketi henüz hazır değilken yazılmış ve ClusterOperator'ın koşullarına yansımamış. Bir olayı yorumlarken zamanına ve koşullara birlikte bakın. Provada Operator log'unun son satırları çoğunlukla `prune_controller.go … Nothing to prune` ve istemci tarafı kısıtlama (`client-side throttling`) iletileriydi.

![LAB-09-03 Adım 4: operand Pod'u ve olaylar](images/LAB-09-03-adim-4b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `kube-apiserver-crc  5/5  Running`: Statik Pod'un beş container'ı çalışıyor.
2. **2 numaralı çerçeve** — `RotationError … cabundleCerts is nil`: Açılış sırasında yazılmış uyarılar; ClusterOperator yine `Available=True, Degraded=False`.


**Doğrulama:** `notes.md`'ye "İlk beş dakika" listesini kendi sözlerinizle yazın: (1) koşul mesajı, (2) `relatedObjects`, (3) operand Pod'ları ve olaylar, (4) Operator log'u, (5) kanıtı paketleyin (Adım 7). README 5.9'daki koşul matrisini kullanarak şunu da yanıtlayın: `Available=True, Degraded=True` gören biri ne düşünmeli?

### Adım 5 — Capability: bu ClusterOperator neden var, şu neden yok?

```bash
oc get clusterversion version -o jsonpath='{"enabled="}{.status.capabilities.enabledCapabilities}{"\nknown="}{.status.capabilities.knownCapabilities}{"\n"}'
oc get co -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.metadata.annotations.capability\.openshift\.io/name}{"\n"}{end}' | awk -F'\t' '$2!=""'
oc get co --no-headers | wc -l
```

**Açıklama:**

- `enabledCapabilities` / `knownCapabilities`: Cluster'da etkin olan ve bu sürümün bildiği bütün isteğe bağlı bileşenler. İkisinin farkı **kapalı** capability'lerdir.
- İkinci komut, her ClusterOperator'ın hangi capability'ye bağlı olduğunu `capability.openshift.io/name` annotation'ından okur; `awk` yalnızca bir capability'ye bağlı olanları bırakır. İsteğe bağlı bileşenlerin ClusterOperator manifest'leri bu annotation'ı taşır (ör. `olm` ClusterOperator'ının manifest'inde `capability.openshift.io/name: OperatorLifecycleManagerV1`; `cluster-olm-operator` kaynak kodu). Canlı nesnede görünmesi provada gözlenecek; boş çıkarsa eşlemeyi README 5.9'daki listeden ve `cluster-capabilities.adoc`'tan yapın.
- `wc -l`: ClusterOperator satır sayısı.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
enabled=["Build","Console","DeploymentConfig","ImageRegistry","Ingress","MachineAPI","OperatorLifecycleManager","marketplace","openshift-samples"]
known=["Build","CSISnapshot","CloudControllerManager","CloudCredential","Console","DeploymentConfig","ImageRegistry","Ingress","Insights","MachineAPI","NodeTuning","OperatorLifecycleManager","OperatorLifecycleManagerV1","Storage","baremetal","marketplace","openshift-samples"]
console	Console
control-plane-machine-set	MachineAPI
image-registry	ImageRegistry
ingress	Ingress
machine-api	MachineAPI
marketplace	marketplace
openshift-samples	openshift-samples
operator-lifecycle-manager	OperatorLifecycleManager
operator-lifecycle-manager-catalog	OperatorLifecycleManager
operator-lifecycle-manager-packageserver	OperatorLifecycleManager
25
```

`enabled` listesi OpenShift Local'ın kurulum ayarlarıyla (`baselineCapabilitySet: None` + 9 ek capability) birebirdir. `known` listesinde 17 capability var; farkı oluşturan 8 kapalı capability: `CSISnapshot`, `CloudControllerManager`, `CloudCredential`, `Insights`, `NodeTuning`, `OperatorLifecycleManagerV1`, `Storage`, `baremetal`. `capability.openshift.io/name` annotation'ı canlı ClusterOperator nesnelerinde de bulunur (10 satır). Liste 25 ClusterOperator'dır; bütün capability'leri açık gerçek bir cluster'da daha uzundur.

> **4.22 ↔ 5.0:** `openshift/api` `release-5.0` dalı iki yeni capability adı tanımlar (`ClusterAPI`, `CompatibilityRequirements`), ama provada OpenShift Local 5.0.0'ın `knownCapabilities` listesinde bu ikisi **görünmedi**. Bu adlar 5.0.0'da cluster'ın bildiği capability'ler arasında değildir; 4.22 ile 5.0.0'ın `known` listeleri arasındaki fark 4.22 cluster'ında prova edilmedi (doğrulanmalı).

![LAB-09-03 Adım 5: capability'ler](images/LAB-09-03-adim-5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `enabled=` ve `known=`: 9 etkin, 17 bilinen capability; aradaki fark kapalı olanlardır.
2. **2 numaralı çerçeve** — `console  Console`: Console ClusterOperator'ı `Console` capability'sine bağlı.
3. **3 numaralı çerçeve** — `image-registry  ImageRegistry`: Aynı ilişki image registry için.
4. **4 numaralı çerçeve** — `25`: ClusterOperator satır sayısı.


**Doğrulama:** `notes.md`'ye üç kapalı capability ve her birinin kapalı olması yüzünden `oc get co` listesinde **görünmeyen** bileşeni yazın. "`oc get co` listesinde `insights` yok, cluster bozuk mu?" sorusunu yanıtlayın. Belgenin iki kuralını hatırlayın: capability sonradan açılabilir; açılan kapatılamaz.

> **Üretimde bu nasıl olur:** Varsayılan bir kurulumda (`baselineCapabilitySet: vCurrent`) bütün capability'ler açıktır ve `oc get co` listesi daha uzundur. Override kullanılmaz. LAB-16-05'teki kanıt tablosu OpenShift Local'ın bu açıdan nerede ayrıldığını gösterir.

### Adım 6 — CVO mu, OLM mi? Beş bileşeni sınıflandırın

```bash
oc get co operator-lifecycle-manager operator-lifecycle-manager-packageserver olm 2>&1
oc get csv -A 2>&1 | head
oc get subscriptions -A 2>&1 | head
```

**Açıklama:**

- `oc get co operator-lifecycle-manager operator-lifecycle-manager-packageserver olm`: OLM'in **kendisi** bir platform bileşenidir ve CVO tarafından yönetilir. `operator-lifecycle-manager-packageserver` satırı, aşağıdaki `packageserver` CSV'sinin de CVO'nun getirdiği OLM parçası olduğunun en güçlü kanıtıdır (belge: `cluster-operators-ref-olm-list.adoc`). `olm` ClusterOperator'ı OLM v1'e aittir; manifest'i `OperatorLifecycleManagerV1` capability'sine bağlıdır ve yalnızca `self-managed-high-availability` küme profiline dahildir (`cluster-olm-operator` kaynak kodu). OpenShift Local'da bu capability kapalı olduğu için `NotFound` döner (normal).
- `oc get csv -A`: OLM ile kurulmuş Operator'ların sürüm kayıtları (`ClusterServiceVersion`). OpenShift Local'da `OperatorLifecycleManager` capability'si açık olduğu için OLM'in kendi `packageserver` kaydı beklenir; başka eklenti kurmadıysanız yalnızca o görünür (canlı liste provada gözlenecek).
- `oc get subscriptions -A`: OLM'e "bu Operator'ı bu kanaldan kur ve güncel tut" diyen kayıtlar. Henüz hiçbir eklenti kurmadıysanız boş beklenir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME                                       VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
operator-lifecycle-manager                 5.0.0     True        False         False      39d     
operator-lifecycle-manager-packageserver   5.0.0     True        False         False      172m    
Error from server (NotFound): clusteroperators.config.openshift.io "olm" not found
NAMESPACE                              NAME            DISPLAY          VERSION          RELEASE   REPLACES   PHASE
openshift-operator-lifecycle-manager   packageserver   Package Server   0.0.1-snapshot                        Succeeded
No resources found
```

`packageserver` CSV'sinin sürümü `0.0.1-snapshot`'tır: bu CSV bir katalogdan değil, release image'dan gelir. `oc get csv` bu sürümde ayrıca bir `RELEASE` sütunu gösterir.

![LAB-09-03 Adım 6: CVO mu, OLM mi?](images/LAB-09-03-adim-6.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `operator-lifecycle-manager-packageserver` ClusterOperator'ı ve `olm` için `NotFound`: OLM'in kendisi CVO'nun yönettiği bir platform bileşeni; OLM v1 capability'si kapalı.
2. **2 numaralı çerçeve** — `packageserver  Package Server  0.0.1-snapshot  Succeeded`: OLM'in kendi CSV'si.
3. **3 numaralı çerçeve** — `No resources found`: Hiç `Subscription` yok; eklenti Operator kurulmamış.


**Doğrulama:** `notes.md`'de aşağıdaki tabloyu kanıtla doldurun. "Kanıt" sütununa hangi komutun ne gösterdiğini yazın.

| # | Bileşen | CVO mu, OLM mi? | Kanıt |
|---|---|---|---|
| 1 | etcd | | |
| 2 | Web Console | | |
| 3 | `packageserver` | | |
| 4 | OpenShift Virtualization (bu cluster'da kurulu değil; nasıl kurulurdu?) | | |
| 5 | Ingress (router) | | |

### Adım 7 — Kanıtı paketleyin: `oc adm inspect`

```bash
oc adm inspect clusteroperator/kube-apiserver --dest-dir ~/m09/lab-09-03/inspect-kube-apiserver
du -sh ~/m09/lab-09-03/inspect-kube-apiserver
find ~/m09/lab-09-03/inspect-kube-apiserver -maxdepth 3 -type d | head -20
```

**Açıklama:**

- `oc adm inspect clusteroperator/kube-apiserver`: ClusterOperator nesnesini ve `relatedObjects`'teki her şeyi (namespace'lerdeki kaynaklar, Pod log'ları, olaylar) yerel bir dizine toplar. Cluster'da hiçbir nesne oluşturmaz; yalnızca okur.
- `--dest-dir`: Verinin yazılacağı dizin. Verilmezse `./inspect.local.<rastgele>` kullanılır.
- `du -sh`, `find … -maxdepth 3 -type d`: Toplanan verinin boyutunu ve dizin yapısını gösterir.
- `oc adm inspect`, Secret değerlerini toplamaz; yerine "N bytes long" yazar (`tls.crt`, `ca.crt`, `service-ca.crt` gibi açık sertifika verileri hariç; `oc` kaynak kodu). Yine de Pod log'ları ve olaylar IP adresi ve kullanıcı adı içerebilir.
- Bütün cluster için destek paketi `oc adm must-gather`'dır: cluster'da geçici bir namespace ve Pod açar, çok daha fazla veri toplar. Must-gather girişi M10-B'dedir; bu labda çalıştırmayın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Gathering data for ns/openshift-monitoring...
Warning: apps.openshift.io/v1 DeploymentConfig is deprecated in v4.14+, unavailable no sooner than v6.0+
Warning: v1 Endpoints is deprecated in v1.33+; use discovery.k8s.io/v1 EndpointSlice
Gathering data for ns/openshift-config...
Gathering data for ns/openshift-config-managed...
Gathering data for ns/openshift-kube-apiserver-operator...
Gathering data for ns/openshift-kube-apiserver...
Gathering data for ns/openshift-machine-api...
Gathering data for ns/openshift-multus...
Wrote inspect data to /home/kullaniciadi/m09/lab-09-03/inspect-kube-apiserver.
25M	/home/kullaniciadi/m09/lab-09-03/inspect-kube-apiserver
/home/kullaniciadi/m09/lab-09-03/inspect-kube-apiserver
/home/kullaniciadi/m09/lab-09-03/inspect-kube-apiserver/cluster-scoped-resources
/home/kullaniciadi/m09/lab-09-03/inspect-kube-apiserver/cluster-scoped-resources/config.openshift.io
…
/home/kullaniciadi/m09/lab-09-03/inspect-kube-apiserver/namespaces
/home/kullaniciadi/m09/lab-09-03/inspect-kube-apiserver/namespaces/openshift-monitoring
…
```

Toplama ~7 sn sürdü ve 25 MB yazdı. Toplanan yedi namespace: `openshift-config`, `openshift-config-managed`, `openshift-kube-apiserver`, `openshift-kube-apiserver-operator`, `openshift-machine-api`, `openshift-monitoring`, `openshift-multus`. İlk dördü `relatedObjects`'teki namespace'lerdir; son üçü `relatedObjects`'teki webhook yapılandırmalarının (`validatingwebhookconfigurations`, `mutatingwebhookconfigurations`) işaret ettiği Service'lerin namespace'leridir. `inspect` ilgili nesnelerin bağlantılarını da izler.

![LAB-09-03 Adım 7: oc adm inspect](images/LAB-09-03-adim-7.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Gathering data for ns/openshift-kube-apiserver-operator...` ve `…/openshift-kube-apiserver...`: Operator ve operand namespace'leri toplanıyor.
2. **2 numaralı çerçeve** — `Wrote inspect data to …`: Verinin yazıldığı dizin.
3. **3 numaralı çerçeve** — `25M`: Toplanan verinin boyutu.

**Doğrulama:** `notes.md`'ye toplanan verinin boyutunu ve hangi namespace'lerin toplandığını yazın; bu liste Adım 4'teki `relatedObjects` ile uyuşuyor mu? Fazladan gelen namespace'ler nereden geliyor?

> **Uyarı:** `inspect` dizinini repoya, sohbete veya bir destek vakasına göndermeden önce içini gözden geçirin. Bu labın sonunda dizini silersiniz.

## Sonuç Doğrulaması

- [ ] `notes.md`: sürüm, release image digest'inin başı, `history` satır sayısı; "CVO image'ı = desired.image" yanıtı.
- [ ] Release image özeti (manifest sayısı, Kubernetes sürümü) veya "kayıtlı çıktıyla yapıldı: neden" notu.
- [ ] Bir ClusterOperator için koşullar + `relatedObjects` + operand Pod'ları; "İlk beş dakika" listesi.
- [ ] Üç kapalı capability ve etkisi.
- [ ] CVO/OLM sınıflandırma tablosu (5 satır, kanıtlı).
- [ ] `oc adm inspect` boyutu ve namespace listesi.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `Error from server (Forbidden)` | `developer` ile girilmiş | `oc login -u kubeadmin …` |
| `oc adm release info`: `unauthorized` veya `authentication required` | Registry kimliği yok | `-a ~/pull-secret.txt` ekleyin; dosya yoksa ENV-01 F.1–F.2 |
| `oc adm release info` çok uzun sürüyor | Registry'ye erişim yavaş | Bekleyin; 5 dakikayı geçerse `Ctrl+C` ve eğitmenin kayıtlı çıktısı |
| Adım 5'te ikinci komut boş | Annotation canlı nesnede yok | Eşlemeyi README 5.9 ve `cluster-capabilities.adoc` ile yapın; gözleminizi `field-notes`'a bildirin |
| `oc get co olm` → `NotFound` | OLM v1 capability'si kapalı | Normal; bir arıza değil |
| `Progressing=True` görüp arıza sandınız | Güncelleme/yapılandırma değişikliği sürüyor | README 5.9 koşul matrisi; birkaç dakika bekleyip tekrar bakın |
| `oc adm inspect`: `--dest-dir must not be empty` | Değişken veya yol boş | Yolu komuttaki gibi tam yazın |

## Temizlik

Bu lab cluster'da hiçbir nesne oluşturmaz. Yerel `inspect` dizinini silin:

```bash
rm -rf ~/m09/lab-09-03/inspect-kube-apiserver
ls ~/m09/lab-09-03/
```

**Açıklama:** `rm -rf` dizini içindekilerle birlikte siler; yolu dikkatle kopyalayın. `ls` çıktısında yalnızca `notes.md` kalmalıdır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
notes.md
```

![LAB-09-03 Temizlik](images/LAB-09-03-temizlik.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `notes.md`: `inspect` dizini silindi, yalnızca notlarınız kaldı.


Oturumu kapatacaksanız `crc stop` ve GCP VM'ini durdurun (ENV-01 H.2).

## Challenge

1. **En yavaş Operator kim?** Her ClusterOperator'ın `Progressing` koşulunun en son ne zaman değiştiğini sıralayın: `oc get co -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.status.conditions[?(@.type=="Progressing")].lastTransitionTime}{"\n"}{end}' | sort -k2 | tail -5`. En son kararlı hale gelen beş Operator hangileri? Bu sıra bağımlılıklar hakkında ne düşündürüyor?
2. **Yönetilmeyen bileşen:** `oc get clusterversion version -o jsonpath='{range .spec.overrides[*]}{.kind}/{.name} unmanaged={.unmanaged}{"\n"}{end}'` çıktısındaki bir bileşeni seçin. Bu bileşenin nesnesini değiştirseydiniz CVO ne yapardı? Override olmayan bir bileşende ne yapardı? (LAB-16-05'e bakmadan yanıtlayın, sonra karşılaştırın.)
3. **Web Console'dan aynı bilgi:** Web Console'da **Administration → Cluster Settings** sayfasını açın (belgeye göre cluster Operator'ları burada görülür). `Details` ve `ClusterOperators` sekmelerinde Adım 1 ve Adım 4'teki hangi bilgileri buluyorsunuz? Konsol yoluna SOCKS tüneliyle erişirsiniz (ENV-01 G).

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~7 dk, Adım 3 ~5 dk (+ bekleme), Adım 4 ~6 dk, Adım 5–6 ~7 dk, Adım 7 ~3 dk.
- **Bekleme noktası:** `oc adm release info` image meta verisini okurken README 5.9'daki koşul matrisini tahtada birlikte doldurun. Komut sınıfta çalışmazsa Adım 3'ü kayıtlı çıktıyla yapın; ders öncesinde pull secret'ın yeterliliğini deneyin (`instructor/notes.md` bölüm 6).
- **Vurgulanacak noktalar:** (1) Sürüm tek bir sayı, tek bir image. (2) CVO release image'ın içinden çalışır. (3) `Progressing=True` arıza değildir; `Degraded=True, Available=True` "çalışıyor ama sağlıksız"dır. (4) Listede olmayan satır arıza değil, capability kararı olabilir. (5) OLM'in kendisi CVO'nun yönettiği bir platform bileşenidir.
- **Takılma noktaları:** `jsonpath` tırnakları; `-a` için pull secret yolunun yanlış yazılması; capability ile override'ı karıştırmak.
- **Güvenlik:** Pull secret içeriğinin ekrana basılmamasını, `inspect` dizininin paylaşılmamasını kontrol edin.
- **Provadan (2026-12-10):** `oc adm release info` pull secret'sız ~3 sn'de döndü; bekleme noktası pratikte yoktur, koşul matrisini Adım 4'e kaydırın. `quay.io/crcont/…` adresleri iyi bir tartışma konusudur: "OpenShift Local hangi bileşeni neden değiştirmiş?" `oc adm inspect` fazladan üç namespace topladı (webhook'lar); öğrenciye bunu Doğrulama sorusunda buldurun.
- Model notlar ve challenge yanıtları: `instructor/challenge-solutions.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): geçti (Ön kontrol, Adım 1–7, temizlik; Challenge 1–2 de çalıştırıldı). Challenge 3 (Web Console) ve 4.22.14 prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, izleme açık, `kubeadmin` (`crc-admin` context'i) |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-09-03-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | `oc adm inspect` (`--dest-dir`) ve `oc adm release info` (`-a`, `--pullspecs`) bayrakları `oc` kaynak kodundan; provada çalıştı |
| Provada kapanan maddeler | `ClusterVersion` koşulları (`RetrievedUpdates`, `Upgradeable=False/ClusterVersionOverrides`, `ImplicitlyEnabledCapabilities`, `ReleaseAccepted`, `Available`, `Failing`, `Progressing`); CVO image = `desired.image`; `oc adm release info` pull secret'sız ~3 sn, 996 manifest, 197 image; `relatedObjects` listesi; `capability.openshift.io/name` canlı CO'larda (10); `packageserver` CSV'si (`0.0.1-snapshot`); `inspect` 25 MB, ~7 sn; CO sayısı 25 (5.0.0) |
| Provada farklı çıkan | Release image `quay.io/crcont/ocp-release` (OpenShift Local'ın kendi release image'ı) ve `cluster-kube-apiserver-operator` `quay.io/crcont/…`'tan; `knownCapabilities`'te `ClusterAPI` ve `CompatibilityRequirements` yok; override'lı bileşen sayısı üç (metinde dört yazıyordu); `inspect` webhook namespace'lerini de topladı. Metin buna göre güncellendi |

## Kaynaklar

- Cluster Operator'ları ve OLM ayrımı: `openshift-docs` `enterprise-5.0` → `modules/operators-overview.adoc`, `modules/arch-cluster-operators.adoc`, `modules/arch-olm-operators.adoc` (4.22 aynı) — 2026-12-08
- CVO ve `oc adm release info`: `modules/cluster-version-operator.adoc`, `modules/exploring-cvo.adoc`, `modules/oc-adm-by-example-content.adoc` — 2026-12-08
- `ClusterVersion` özeti: `modules/summarizing-cluster-specifications-through-clusterversion.adoc` — 2026-12-08
- Koşul tanımları: `openshift/api` `release-4.22` → `config/v1/types_cluster_operator.go` — 2026-12-08
- Capability'ler: `installing/overview/cluster-capabilities.adoc`, `snippets/capabilities-table.adoc` — 2026-12-08
- `oc adm inspect`: `modules/oc-adm-by-example-content.adoc`, `modules/support-gather-data.adoc`; `openshift/oc` `release-4.22` → `pkg/cli/admin/inspect/inspect.go`, `secret.go` — 2026-12-08
- Must-gather: `modules/about-must-gather.adoc` — 2026-12-08
