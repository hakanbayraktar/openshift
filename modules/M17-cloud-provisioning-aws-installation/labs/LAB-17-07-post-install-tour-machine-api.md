# LAB-17-07 — Kurulum Sonrası Tur: AWS Kaynakları ↔ Machine, MachineSet, Service, Ingress; Worker Ölçekleme

Bu labda LAB-17-06'da kurduğunuz AWS cluster'ının içinde dolaşırsınız: her önemli AWS kaynağını (EC2 instance, yük dengeleyici, Route 53 kaydı, S3 bucket'ı) onu oluşturan ya da yöneten cluster nesnesiyle (Machine, MachineSet, Service, IngressController, DNS) eşlersiniz. Sonra bir worker `MachineSet`'ini bir artırıp yeni makinenin AWS'de doğuşunu ve node olmasını izler, ardından eski sayıya geri indirirsiniz.

| | |
|---|---|
| **Modül** | M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~45 dk (ölçekleme beklemesi dahil; tahmin) |
| **Uyumlu ortamlar** | `ENV-10 (AWS IPI)` — yalnızca bu. OpenShift Local (`ENV-01`) ve Developer Sandbox (`ENV-00`) uygun değildir |
| **Gerekli yetki** | Cluster'da `cluster-admin` (kurulumun ürettiği `auth/kubeconfig` ile `system:admin`); AWS'de kurulum kimliği (`ocp-installer` profili) — bu labda AWS tarafında yalnızca okuma (`describe-*`, `list-*`, `get-*`) yapılır |
| **Öğrenci başına ortam** | Çalışan bir `ENV-10 (AWS IPI)` cluster'ı. Sınıfta varsayılan: eğitmenin cluster'ı üzerinde eğitmen demosu veya kayıtlı kanıt; öğrenci kendi hesabında ancak kendi yazılı bütçe onayıyla çalışır |
| **Doğrulama durumu** | `DOCUMENTED` (gerçek bir AWS hesabında çalıştırılmadı; bütçe 0 olduğu sürece `BLOCKED`) |

> **Uyarı — Bu lab para harcatır:** Cluster açık kaldığı her dakika ücretlenir (EC2, EBS, NAT gateway, public IPv4, yük dengeleyiciler, S3, Route 53). Adım 7'deki ölçekleme bunun üzerine **bir EC2 instance'ı ve onun EBS diskini daha** başlatır. Kursun varsayılan onaylı bulut bütçesi **0 USD**'dir; onay kaydı (`ENV-10 (AWS IPI)` rehberi, Faz 0) olmadan bu labı çalıştırmayın. Lab bitince cluster'ı açık bırakmayın: aynı gün **LAB-17-08 (imha) zorunludur.**

> **Uyarı — Sırlar ve kurulum dosyaları:** Kurulum programı LAB-17-06'nın sonunda `kubeadmin` parolasını terminale yazdı ve aynı bilgiyi `.openshift_install.log` dosyasına kaydetti. `auth/kubeconfig` ve `auth/kubeadmin-password` **sırdır**: içeriklerini ekrana basmayın, ekran paylaşımında göstermeyin, `evidence/` altına koymayın. `metadata.json` sır değildir ama imha için **gereklidir**; kurulum dizinine dokunmayın, LAB-17-08'de imhadan önce ayrı bir dizine kopyalayacaksınız.

> **Not — Gerçek çalıştırma durumu:** Bu labdaki bütün çıktı blokları **örnek çıktıdır**. Komutlar ve alan adları OpenShift 4.22 ve 5.0 resmî dokümanının kaynak deposundan (`openshift/openshift-docs`) ve ilgili Operator kaynak kodlarından doğrulandı; gerçek bir AWS hesabında çalıştırılmadı.

## İçindekiler

- [Amaç](#amaç)
- [Seviye & Süre](#seviye--süre)
- [Ön Koşullar](#ön-koşullar)
- [Uyumlu Ortamlar](#uyumlu-ortamlar)
- [Senaryo](#senaryo)
- [Adımlar](#adımlar)
- [Sonuç Doğrulaması](#sonuç-doğrulaması)
- [Sık Karşılaşılan Hatalar](#sık-karşılaşılan-hatalar)
- [Temizlik](#temizlik)
- [Challenge](#challenge)
- [Eğitmen Notu](#eğitmen-notu)
- [Ek A — "Bu kaynağı kim oluşturdu?" çalışma sayfası](#ek-a--bu-kaynağı-kim-oluşturdu-çalışma-sayfası)
- [Doğrulama Durumu](#doğrulama-durumu)
- [Kaynaklar](#kaynaklar)

## Amaç

Bu lab sonunda:

- Bir AWS EC2 instance'ını onu yöneten `Machine` nesnesiyle ve o makinenin node'uyla **eşleyebileceksiniz** (`providerID`, `machine.openshift.io/machine` notu).
- Bir `MachineSet`'in `providerSpec` alanını okuyup makinelerin instance tipini, AZ'sini, subnet'ini ve güvenlik gruplarını **açıklayabileceksiniz**.
- API yük dengeleyicilerini installer'ın, `*.apps` yük dengeleyicisini ve wildcard DNS kaydını Ingress Operator'ın oluşturduğunu **kanıtlayabileceksiniz**.
- Bir worker `MachineSet`'ini **ölçekleyebilecek**, makinenin `Provisioning` → `Provisioned` → `Running` aşamalarını izleyebilecek ve geri **indirebileceksiniz**.
- "Bu kaynağı kim oluşturdu, kim silerse ne olur?" sorusunu bir tabloda **yanıtlayabileceksiniz** (Ek A).

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Hazırlık ~5 dk · Adım 1–2 (Machine ↔ EC2) ~10 dk · Adım 3 (`providerSpec`) ~5 dk · Adım 4–6 (yük dengeleyici, DNS, S3) ~10 dk · Adım 7 (ölçekleme, bekleme dahil) ~12 dk · Temizlik ~3 dk
- **Uzun bekleme:** Adım 7'de yeni makinenin node olması "birkaç dakika" sürer (resmî doküman böyle der; ölçülmedi). Geri indirmede node boşaltılır (drain), sonra instance sonlandırılır.

## Ön Koşullar

- [ ] LAB-17-06 bitti: cluster kuruldu, `oc get clusterversion` `AVAILABLE=True` gösteriyor.
- [ ] Oturum dosyası hazır: `~/ocp-install/aws-session.env` (`ENV-10 (AWS IPI)` rehberi, A.6). İçinde `AWS_PROFILE`, `AWS_REGION`, `BASE_DOMAIN`, `CLUSTER_NAME`, `OWNER_TAG`, `INSTALL_DIR`, `REPO_DIR` tanımlı.
- [ ] Ders notunda IPI mimarisini ve Machine API'ye ilk bakışı okudunuz (M17 README; mimari çizimleri `architecture.md`).
- [ ] Bugün imha için zamanınız var (LAB-17-08).

Hazırlık komutları (her yeni terminalde):

```bash
source ~/ocp-install/aws-session.env
export KUBECONFIG="$INSTALL_DIR/auth/kubeconfig"
oc whoami
aws sts get-caller-identity --query Arn --output text
INFRA_ID=$(oc get infrastructure cluster -o jsonpath='{.status.infrastructureName}')
echo "$INFRA_ID"
python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["infraID"])' "$INSTALL_DIR/metadata.json"
```

**Açıklama:**

- `source …aws-session.env`: Bölge, profil, cluster adı gibi değerleri bu terminale yükler.
- `export KUBECONFIG=…`: `oc`'un bu cluster'ın yönetici kimlik dosyasını kullanmasını sağlar. Bu dosya bir sırdır; içeriğini ekrana basmayın.
- `oc whoami`: `system:admin` yazmalıdır.
- `aws sts get-caller-identity`: AWS'de hangi kimlikle çalıştığınızı yazar; sonu `user/ocp-installer` olmalı.
- `oc get infrastructure cluster -o jsonpath='{.status.infrastructureName}'`: Cluster'ın altyapı kimliğini (`infraID`) cluster'ın kendisinden okur. Resmî doküman bu kimliği MachineSet örneklerinde böyle aldırır.
- Son komut aynı değeri kurulum dizinindeki `metadata.json`'dan okur. İki değer **aynı** olmalıdır: cluster içindeki kimlik ile AWS etiketlerindeki kimlik aynı şeydir.

**Örnek çıktı:**

```text
system:admin
arn:aws:iam::************:user/ocp-installer
ocp-a1b2c
ocp-a1b2c
```

## Uyumlu Ortamlar

| Ortam | Durum | Neden |
|---|---|---|
| `ENV-10 (AWS IPI)` | **Uyumlu** | Machine API, AWS yük dengeleyicileri ve Route 53 kayıtları yalnızca bulut platformlu bir IPI cluster'ında vardır |
| `ENV-01` OpenShift Local | Uyumsuz | Platform türü `None`; Machine API nesneleri ve bulut yük dengeleyicisi yoktur (M16 LAB-16-05). Karşılaştırma için Challenge 3'e bakın |
| `ENV-00` Developer Sandbox | Uyumsuz | `cluster-admin` yoktur; `openshift-machine-api` namespace'i okunamaz |
| M18 bare metal cluster'ları | Kısmen | Agent-based ile kurulan `platform: none` cluster'ında Machine API yoktur; `baremetal` platformunda vardır ama AWS kaynakları yoktur |

## Senaryo

Şirketinizin platform ekibi, AWS üzerinde ilk OpenShift cluster'ını kurdu. Güvenlik ekibi şu soruyu soruyor: "AWS hesabımızda artık onlarca yeni kaynak var. Hangisini kim oluşturdu ve biri yanlışlıkla bir EC2 instance'ını veya bir yük dengeleyiciyi silerse ne olur?" Sizden, her kaynak türü için sahibini ve silinirse davranışını gösteren bir tablo (Ek A) istiyorlar. Ayrıca finans ekibi "Worker sayısını artırınca fatura nerede değişir?" diye soruyor; bunu küçük bir ölçekleme denemesiyle göstereceksiniz.

## Adımlar

### Adım 1 — Machine, MachineSet ve node listesi

```bash
oc get machinesets.machine.openshift.io -n openshift-machine-api
oc get machines.machine.openshift.io -n openshift-machine-api -o wide
oc get controlplanemachinesets.machine.openshift.io -n openshift-machine-api
oc get nodes -o wide
```

**Açıklama:**

- `machinesets.machine.openshift.io`: Kaynak adını grubuyla birlikte (tam nitelikli) yazıyoruz. OpenShift 4.22 ve 5.0'da Cluster API ile makine yönetimi **teknoloji önizlemesi** (Technology Preview) olarak da bulunur ve onun da `Machine`/`MachineSet` adlı nesneleri vardır. Resmî doküman bu yüzden komutları `machine.openshift.io` grubuyla yazar; siz de öyle yazın. Kurulumun varsayılanı Machine API'dir (`machine.openshift.io/v1beta1`).
- `-n openshift-machine-api`: Machine API nesnelerinin bulunduğu namespace.
- Worker `MachineSet` adları `<infraID>-worker-<bölge-AZ>` biçimindedir (resmî doküman). Kurulumun kullandığı her AZ için bir worker `MachineSet`'i olur; küçük varyantta (`install-config.aws-small.yaml`) yalnızca bir tane.
- `machines … -o wide`: Her makinenin aşamasını (`PHASE`), instance tipini, bölge ve AZ'sini, node adını ve **`PROVIDERID`** sütununu gösterir.
- `controlplanemachinesets…`: Control plane makinelerini yöneten tek nesne (`cluster`). Worker'lar gibi serbestçe ölçeklenmez; derinliği M19 ve M32'de.
- `oc get nodes -o wide`: Node adları AWS'nin iç DNS adlarıdır (`ip-10-0-…`).

**Örnek çıktı (kısaltılmış; resmî dokümandaki örnek çıktının biçimine göre):**

```text
NAME                                  DESIRED   CURRENT   READY   AVAILABLE   AGE
ocp-a1b2c-worker-eu-central-1a        1         1         1       1           52m
ocp-a1b2c-worker-eu-central-1b        1         1         1       1           52m
ocp-a1b2c-worker-eu-central-1c        1         1         1       1           52m

NAME                                    PHASE     TYPE         REGION         ZONE            AGE   NODE                                          PROVIDERID                                 STATE
ocp-a1b2c-master-0                      Running   m6i.xlarge   eu-central-1   eu-central-1a   55m   ip-10-0-12-34.eu-central-1.compute.internal   aws:///eu-central-1a/i-0aaaaaaaaaaaaaaa1   running
ocp-a1b2c-worker-eu-central-1a-x7k2p    Running   m6i.xlarge   eu-central-1   eu-central-1a   48m   ip-10-0-56-78.eu-central-1.compute.internal   aws:///eu-central-1a/i-0bbbbbbbbbbbbbbb2   running
...
```

> **Not:** Control plane makinelerinin adı `master-0..2` biçimindedir; bu adlar `MachineSet`'ten değil, `ControlPlaneMachineSet`'ten gelir. Bootstrap makinesi listede **yoktur**: installer onu kurulumun sonunda sildi.

### Adım 2 — Bir makineyi AWS'de bulun

Bir worker makinesi seçin ve onun AWS instance kimliğini çıkarın:

```bash
MACHINE=$(oc get machines.machine.openshift.io -n openshift-machine-api \
  -l machine.openshift.io/cluster-api-machine-role=worker \
  -o jsonpath='{.items[0].metadata.name}')
echo "$MACHINE"
oc get machines.machine.openshift.io "$MACHINE" -n openshift-machine-api \
  -o jsonpath='{.spec.providerID}{"\n"}{.status.nodeRef.name}{"\n"}'
INSTANCE_ID=$(oc get machines.machine.openshift.io "$MACHINE" -n openshift-machine-api \
  -o jsonpath='{.spec.providerID}' | awk -F/ '{print $NF}')
echo "$INSTANCE_ID"
```

**Açıklama:**

- `-l machine.openshift.io/cluster-api-machine-role=worker`: Yalnızca worker rolündeki makineleri seçer. Bu etiket `MachineSet` şablonundan gelir (resmî MachineSet örneği).
- `.spec.providerID`: `aws:///<AZ>/<instance-id>` biçimindedir; cluster nesnesini bulut kaynağına bağlayan tek alan budur.
- `.status.nodeRef.name`: Makine node olduktan sonra dolan alan. Boşsa makine henüz `Running` aşamasında değildir.
- `awk -F/ '{print $NF}'`: `/` ile bölüp son parçayı, yani instance kimliğini alır.

Şimdi aynı makineyi AWS tarafında sorgulayın (salt okunur):

```bash
aws ec2 describe-instances --region "$AWS_REGION" --instance-ids "$INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].[InstanceType,Placement.AvailabilityZone,State.Name,PrivateDnsName,SubnetId]' \
  --output table
aws ec2 describe-instances --region "$AWS_REGION" --instance-ids "$INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].Tags[].[Key,Value]' --output text | sort
```

**Açıklama:**

- İlk sorgu: Instance tipi, AZ, durum, iç DNS adı ve subnet. Bunlar Adım 1'deki `TYPE`, `ZONE` ve `NODE` sütunlarıyla aynı olmalıdır.
- İkinci sorgu: Instance'ın bütün etiketleri. Şunları arayın:
  - `kubernetes.io/cluster/<infraID>` = `owned` — installer ve imha bu etikete dayanır.
  - `course`, `owner`, `expires` — kursun `install-config` dosyalarındaki `platform.aws.userTags`'ten gelir.
  - `Name` — makine adıyla aynı.

**Örnek çıktı (ikinci sorgu, kısaltılmış):**

```text
Name	ocp-a1b2c-worker-eu-central-1a-x7k2p
course	openshift-m17
expires	YYYY-MM-DD
kubernetes.io/cluster/ocp-a1b2c	owned
owner	<OWNER_TAG>
```

Son olarak node'un hangi makineye ait olduğunu node'un kendisinden okuyun:

```bash
NODE=$(oc get machines.machine.openshift.io "$MACHINE" -n openshift-machine-api -o jsonpath='{.status.nodeRef.name}')
oc get node "$NODE" -o jsonpath='{.metadata.annotations.machine\.openshift\.io/machine}{"\n"}'
```

**Açıklama:** Node'un `machine.openshift.io/machine` notu (annotation) `openshift-machine-api/<makine-adı>` değerini taşır. Notun adındaki noktalar `jsonpath` içinde `\.` ile kaçırılır. Böylece zincir tamamlanır: **EC2 instance ↔ Machine ↔ Node**.

> **İpucu:** Ek A'daki tabloya "EC2 instance (worker)" satırını şimdi doldurun: oluşturan **Machine API** (`machine-api` controller'ı), sahibi **MachineSet**.

### Adım 3 — `MachineSet`'in `providerSpec` alanını okuyun

```bash
MS=$(oc get machinesets.machine.openshift.io -n openshift-machine-api -o jsonpath='{.items[0].metadata.name}')
echo "$MS"
oc get machinesets.machine.openshift.io "$MS" -n openshift-machine-api \
  -o jsonpath='{.spec.template.spec.providerSpec.value}' | python3 -m json.tool
```

**Açıklama:**

- `providerSpec.value`: Bu `MachineSet`'in oluşturacağı her EC2 instance'ının tarifidir (`kind: AWSMachineProviderConfig`).
- `python3 -m json.tool`: Tek satırlık JSON'u okunur biçimde girintiler. `jq` kuruluysa `jq .` da olur.

Çıktıda şu alanları bulun ve Ek A'nın altındaki "providerSpec" kutusuna yazın:

| Alan | Ne anlatır | Neyle karşılaştırırsınız |
|---|---|---|
| `instanceType` | EC2 instance tipi | `install-config.yaml` yedeğindeki `compute[0].platform.aws.type` |
| `placement.availabilityZone`, `placement.region` | AZ ve bölge | `MachineSet` adının sonu |
| `ami.id` | RHCOS imajı (AMI) | Installer'ın seçtiği imaj; bölgeye göre değişir |
| `subnet.filters` | Makinenin açılacağı subnet; `tag:Name` = `<infraID>-subnet-private-<AZ>` | Adım 2'deki `SubnetId` |
| `securityGroups` | `<infraID>-node`, `<infraID>-lb` gibi güvenlik grupları (adlar resmî örnekten; kendi çıktınızda doğrulayın) | AWS konsolu → EC2 → Security Groups |
| `iamInstanceProfile.id` | `<infraID>-worker-profile` — makinenin AWS'de üstlendiği IAM rolü | LAB-17-08'deki IAM kontrolü |
| `blockDevices[].ebs` | Kök disk boyutu ve türü | LAB-17-04 maliyet çalışma sayfasındaki EBS satırı |
| `credentialsSecret.name` | Machine API'nin AWS'ye konuşurken kullandığı secret (`aws-cloud-credentials`) | Cloud Credential Operator (CCO) — README kimlik bilgisi modları |
| `tags` | `userTags` buraya kopyalanır; yeni makineler de etiketlenir | Adım 2 ikinci sorgu |

> **Not:** Resmî dokümandaki örnek MachineSet `gp2` disk ve `m6i.large` gösterir; installer kaynak kodu ise (release-5.0) varsayılan kök diski 120 GiB `gp3` olarak tanımlar. Kendi cluster'ınızda ne gördüğünüzü yazın; örneklerden değer kopyalamayın.

### Adım 4 — Yük dengeleyiciler: API (installer) ve `*.apps` (Ingress Operator)

**API yük dengeleyicileri** installer tarafından `<infraID>-ext` (dış) ve `<infraID>-int` (iç) adıyla oluşturulur (resmî doküman, "Provisioning your own DNS records"):

```bash
aws elbv2 describe-load-balancers --region "$AWS_REGION" \
  --names "${INFRA_ID}-ext" "${INFRA_ID}-int" \
  --query 'LoadBalancers[].[LoadBalancerName,Type,Scheme,DNSName]' --output table
```

**Açıklama:**

- `elbv2`: Network Load Balancer (NLB) ve Application Load Balancer'ların API'si.
- `--names`: İki yük dengeleyiciyi adıyla ister. Biri yoksa komut hata verir; bu da bir bulgudur.
- `Type` `network`, `Scheme` biri `internet-facing`, diğeri `internal` olmalıdır. Dış NLB `api.<cluster>.<domain>` adına, iç NLB `api-int` adına hizmet eder.

**Uygulama trafiği yük dengeleyicisi** ise bir Kubernetes `Service`'inin sonucudur:

```bash
oc get svc router-default -n openshift-ingress
oc get ingresscontroller default -n openshift-ingress-operator \
  -o jsonpath='{.status.endpointPublishingStrategy}{"\n"}'
```

**Açıklama:**

- `router-default`: Varsayılan `IngressController`'ın router Pod'larının önündeki `LoadBalancer` türü `Service`. `EXTERNAL-IP` sütununda bir IP değil, AWS yük dengeleyicisinin **DNS adı** görünür.
- `endpointPublishingStrategy`: Ingress Operator'ın router'ı nasıl yayımladığını gösterir (`LoadBalancerService`). AWS'de varsayılan yük dengeleyici türü Classic'tir (`lbType` varsayılanı; çift yığın kurulumda NLB).

Aynı yük dengeleyiciyi AWS'de etiketiyle bulun (resmî dokümandaki sorgu):

```bash
INGRESS_LB=$(aws resourcegroupstaggingapi get-resources --region "$AWS_REGION" \
  --resource-type-filters elasticloadbalancing:loadbalancer \
  --tag-filters "Key=kubernetes.io/cluster/${INFRA_ID},Values=owned" \
                "Key=kubernetes.io/service-name,Values=openshift-ingress/router-default" \
  --query 'ResourceTagMappingList[*].ResourceARN | [0]' --output text | awk -F'/' '{print $2}')
echo "$INGRESS_LB"
aws elb describe-load-balancers --region "$AWS_REGION" --load-balancer-names "$INGRESS_LB" \
  --query 'LoadBalancerDescriptions[].DNSName' --output text
```

**Açıklama:**

- `--tag-filters … kubernetes.io/service-name=openshift-ingress/router-default`: Cluster içindeki bir `Service`'in AWS'deki yük dengeleyicisini bu etiket bağlar. Etiketi Kubernetes'in AWS bulut sağlayıcı bileşeni koyar.
- `awk -F'/' '{print $2}'`: ARN'nin `/`'dan sonraki kısmı yük dengeleyicinin adıdır.
- `aws elb …`: `elb` (v1) Classic Load Balancer API'sidir. Yazdığı DNS adı, `oc get svc router-default` çıktısındaki `EXTERNAL-IP` ile **aynı** olmalıdır.

**Örnek çıktı (kısaltılmış):**

```text
NAME             TYPE           CLUSTER-IP      EXTERNAL-IP                                                                PORT(S)                      AGE
router-default   LoadBalancer   172.30.45.67    a1b2c3d4e5f6...eu-central-1.elb.amazonaws.com                              80:31234/TCP,443:30987/TCP   50m
```

> **Uyarı:** `router-default` `Service`'ini veya onun yük dengeleyicisini **silmeyin**. Ingress Operator `Service`'i yeniden oluşturur ama yeni bir yük dengeleyici yeni bir DNS adı demektir; wildcard kaydı güncellenene kadar Console ve bütün Route'lar erişilemez olur.

### Adım 5 — DNS: kim hangi kaydı yazdı?

```bash
oc get dns.config.openshift.io cluster -o jsonpath='{.spec}{"\n"}' | python3 -m json.tool
oc get dnsrecords.ingress.operator.openshift.io -n openshift-ingress-operator
```

**Açıklama:**

- `dns.config.openshift.io/cluster`: Cluster'ın DNS yapılandırması. `baseDomain` (cluster alan adı), `publicZone` (sizin LAB-17-03'te oluşturduğunuz public zone) ve `privateZone` (installer'ın oluşturduğu private zone) alanlarını gösterir. Ingress Operator kayıtları bu iki zone'a yazar.
- `dnsrecords…`: Ingress Operator'ın yönettiği DNS kaydı nesneleri. Varsayılan `IngressController` için adı `default-wildcard` olan bir kayıt bulunur (adlandırma Ingress Operator kaynak kodundan; kendi çıktınızda doğrulayın). Bu nesne `*.apps.<cluster>.<domain>` kaydını temsil eder.

Public zone'daki kayıtlara AWS'den bakın:

```bash
ZONE_ID=$(aws route53 list-hosted-zones-by-name --dns-name "$BASE_DOMAIN" \
  --query "HostedZones[?Name=='${BASE_DOMAIN}.' && Config.PrivateZone==\`false\`].Id | [0]" --output text)
echo "$ZONE_ID"
aws route53 list-resource-record-sets --hosted-zone-id "$ZONE_ID" \
  --query "ResourceRecordSets[?ends_with(Name, '${CLUSTER_NAME}.${BASE_DOMAIN}.')].[Name,Type]" \
  --output text
```

**Açıklama:**

- `list-hosted-zones-by-name … --query "HostedZones[?Name=='…' && Config.PrivateZone==\`false\`].Id | [0]"`: Adı **tam olarak** `BASE_DOMAIN.` olan ve **public** zone'un kimliğini seçer (LAB-17-03 Adım 5'teki süzgeç). Komut zone'ları addan başlayarak alfabetik sırayla döndürdüğü için süzgeçsiz "ilk sonuç" aynı adlı bir private zone (ör. eski bir private cluster'dan kalan) ya da sıradaki başka bir zone olabilir. `echo` boş veya `None` yazarsa durun ve LAB-17-03'e dönün.
- `ends_with(Name, …)`: Yalnızca bu cluster'ın alan adıyla biten kayıtları listeler.
- İki kayıt beklenir: `api.<cluster>.<domain>.` ve `\052.apps.<cluster>.<domain>.`. Route 53, `*` karakterini çıktıda `\052` (sekizlik kod) olarak yazar; bu bir hata değildir.

Ek A'ya yazın: `api` kaydını **installer**, `*.apps` kaydını **Ingress Operator** yazar. Bu fark imhada önemlidir: `destroy cluster` ikisini de siler, ama cluster silinmeden önce bozulan bir Ingress Operator kaydı yeniden yazar.

### Adım 6 — S3 ve EBS: Operator'ların sonradan oluşturduğu kaynaklar

```bash
oc get configs.imageregistry.operator.openshift.io cluster -o jsonpath='{.spec.storage}{"\n"}'
oc get storageclass
oc get pv
```

**Açıklama:**

- `configs.imageregistry.operator.openshift.io/cluster`: Dahili image registry'nin yapılandırması. `s3.bucket` alanında, kurulum sırasında **Image Registry Operator**'ın oluşturduğu S3 bucket'ının adı görünür.
- `oc get storageclass`: AWS'de cluster `gp3-csi` ve `gp2-csi` sınıflarıyla gelir; varsayılan `gp3-csi`'dir (resmî doküman). Bir `PersistentVolumeClaim` (PVC) oluşturduğunuz anda **AWS EBS CSI sürücüsü** yeni bir EBS birimi açar ve o birim ayrıca ücretlenir.
- `oc get pv`: Şu an var olan kalıcı birimler. Kurs labları bu cluster'da PVC oluşturmaz; liste boşsa beklenendir.

> **Not:** Bu adımdaki kaynaklar (registry bucket'ı, PVC'lerin EBS birimleri, `LoadBalancer` Service'lerinin yük dengeleyicileri) kurulumdan **sonra**, cluster içindeki Operator'lar tarafından oluşturulur. `propagateUserTags: true` sayesinde bunlar da `course`/`owner` etiketlerini taşır. İmhadan sonra en sık kalan kaynaklar bunlardır (LAB-17-08).

### Adım 7 — Worker ölçekleme: bir makine ekleyin, sonra geri alın

> **Uyarı — Ek ücret:** Bu adım bir EC2 instance'ı ve onun EBS diskini daha başlatır. Onay kaydınızda bu ek süre yoksa Adım 7'yi atlayın ve eğitmenin demosunu izleyin. Geri indirmeyi (7.4) **mutlaka** yapın.

**7.1 — Mevcut sayıyı not edin**

```bash
oc get machinesets.machine.openshift.io "$MS" -n openshift-machine-api -o jsonpath='{.spec.replicas}{"\n"}'
ORIG_REPLICAS=$(oc get machinesets.machine.openshift.io "$MS" -n openshift-machine-api -o jsonpath='{.spec.replicas}')
echo "original replicas of $MS: $ORIG_REPLICAS"
```

**Açıklama:** Geri indirirken bu sayıya döneceksiniz. Değeri `field-notes.md`'ye de yazın; terminal kapanırsa değişken kaybolur.

**7.2 — Bir artırın**

```bash
oc scale --replicas=$((ORIG_REPLICAS + 1)) machinesets.machine.openshift.io "$MS" -n openshift-machine-api
oc get machines.machine.openshift.io -n openshift-machine-api -l machine.openshift.io/cluster-api-machineset="$MS" -w
```

**Açıklama:**

- `oc scale --replicas=N machinesets.machine.openshift.io <ad>`: `MachineSet`'in istenen makine sayısını değiştirir (resmî dokümandaki komut). `$((…))` kabuğun aritmetik açılımıdır.
- `-l machine.openshift.io/cluster-api-machineset=<ad>`: Yalnızca bu `MachineSet`'in makinelerini gösterir.
- `-w` (watch): Değişiklik oldukça yeni satır basar. Çıkmak için `Ctrl-C`.

Yeni makinenin aşamaları sırasıyla şöyle ilerler (resmî doküman, "Machine phases"):

| Aşama | Anlamı |
|---|---|
| `Provisioning` | Makine istendi; henüz instance, `providerID` veya adres yok |
| `Provisioned` | AWS instance'ı oluşturdu; makine henüz node değil (`status.nodeRef` boş) |
| `Running` | Ignition çalıştı, sertifika imzalama isteği (CSR) onaylandı, makine node oldu |

**7.3 — Node'un katılmasını ve CSR onayını izleyin**

İkinci bir terminalde (hazırlık komutlarını orada da çalıştırın):

```bash
oc get nodes -w
```

`Running` aşamasından sonra:

```bash
oc get csr | tail -n 5
NEW_MACHINE=$(oc get machines.machine.openshift.io -n openshift-machine-api \
  -l machine.openshift.io/cluster-api-machineset="$MS" \
  --sort-by=.metadata.creationTimestamp -o jsonpath='{.items[-1:].metadata.name}')
echo "$NEW_MACHINE"
NEW_INSTANCE=$(oc get machines.machine.openshift.io "$NEW_MACHINE" -n openshift-machine-api \
  -o jsonpath='{.spec.providerID}' | awk -F/ '{print $NF}')
aws ec2 describe-instances --region "$AWS_REGION" --instance-ids "$NEW_INSTANCE" \
  --query 'Reservations[0].Instances[0].[State.Name,LaunchTime]' --output text
```

**Açıklama:**

- `oc get csr`: Yeni node'un istemci ve sunucu sertifika istekleri `Approved,Issued` görünmelidir. IPI'da bunları sizin yerinize cluster'ın makine onaylayıcısı (`machine-approver`) onaylar; M18'deki elle onaydan farkı budur.
- `--sort-by=.metadata.creationTimestamp` ve `{.items[-1:]…}`: En son oluşturulan makineyi seçer.
- `describe-instances … LaunchTime`: Ücretin başladığı an. Onay kaydınızdaki süre hesabına ekleyin.

**Örnek çıktı (`-w`, kısaltılmış):**

```text
NAME                                   PHASE          TYPE         REGION         ZONE            AGE
ocp-a1b2c-worker-eu-central-1a-x7k2p   Running        m6i.xlarge   eu-central-1   eu-central-1a   60m
ocp-a1b2c-worker-eu-central-1a-q9w4z   Provisioning                                               2s
ocp-a1b2c-worker-eu-central-1a-q9w4z   Provisioned    m6i.xlarge   eu-central-1   eu-central-1a   40s
ocp-a1b2c-worker-eu-central-1a-q9w4z   Running        m6i.xlarge   eu-central-1   eu-central-1a   5m
```

**7.4 — Eklediğiniz makineyi silinmek üzere işaretleyip geri indirin**

```bash
oc annotate machines.machine.openshift.io/"$NEW_MACHINE" -n openshift-machine-api \
  machine.openshift.io/delete-machine="true"
oc scale --replicas="$ORIG_REPLICAS" machinesets.machine.openshift.io "$MS" -n openshift-machine-api
oc get machines.machine.openshift.io -n openshift-machine-api -l machine.openshift.io/cluster-api-machineset="$MS" -w
```

**Açıklama:**

- `oc annotate … machine.openshift.io/delete-machine="true"`: Geri indirirken **hangi** makinenin silineceğini siz seçersiniz. Not olmadan `MachineSet`'in silme politikası (`deletePolicy`) varsayılan olarak `Random`'dır; rastgele bir makineyi, belki uygulamalarınızın çalıştığı eski bir worker'ı siler.
- `oc scale --replicas="$ORIG_REPLICAS"`: Sayıyı ilk değere döndürür. Makine `Deleting` aşamasına geçer: controller önce node'u boşaltır (drain), sonra AWS instance'ını sonlandırır.

AWS'de instance'ın gerçekten sonlandığını doğrulayın:

```bash
aws ec2 describe-instances --region "$AWS_REGION" --instance-ids "$NEW_INSTANCE" \
  --query 'Reservations[0].Instances[0].State.Name' --output text
```

Beklenen: önce `shutting-down`, birkaç dakika sonra `terminated`. Sonlanmış instance ücretlenmez. Kök EBS diskinin instance'la birlikte silinip silinmediğini şu sorgu gösterir; boş çıktı beklenir (doğrulanmalı):

```bash
aws ec2 describe-volumes --region "$AWS_REGION" \
  --filters "Name=attachment.instance-id,Values=$NEW_INSTANCE" \
  --query 'Volumes[].[VolumeId,State]' --output text
```

**Açıklama:** `attachment.instance-id` filtresi, bu instance'a bağlı (veya bağlı kalmış) birimleri listeler. Instance sonlandıktan sonra hâlâ bir birim görünüyorsa o birim ayrıca ücretlenir; LAB-17-08'deki yetim taraması da `volumes` satırında onu gösterir.

> **Uyarı:** Worker `MachineSet`'lerini **sıfıra indirmeyin.** Router Pod'ları worker'larda çalışır; Console dahil bazı cluster kaynakları router'a muhtaçtır (resmî doküman, "compute machine set deletion policy"). Sıfıra inmek imha değildir; NAT gateway'ler, yük dengeleyiciler ve control plane ücretlenmeye devam eder.

### Adım 8 — Düşünce deneyi (çalıştırmayın)

Aşağıdaki soruları Ek A'nın son sütununa yanıtlayın. **Hiçbirini gerçekten denemeyin.**

1. Biri AWS konsolundan bir worker instance'ını sonlandırırsa `Machine` nesnesi hangi aşamaya geçer? Yerine yenisi kendiliğinden gelir mi? (İpucu: Resmî dokümandaki `Failed` aşamasının tanımını okuyun; sonra `oc get machinehealthchecks.machine.openshift.io -n openshift-machine-api` ile cluster'ınızda bir sağlık denetimi tanımlı olup olmadığına bakın.)
2. Biri `${INFRA_ID}-ext` NLB'sini silerse ne olur? Kim yeniden oluşturur?
3. Biri public zone'daki `\052.apps` kaydını silerse ne olur?
4. Biri `oc delete machine` ile bir worker `Machine`'ini silerse AWS'de ne olur?

## Sonuç Doğrulaması

- [ ] `oc` ve `metadata.json`'dan okunan `infraID` aynı.
- [ ] En az bir worker için EC2 instance ↔ Machine ↔ Node zincirini kanıtladınız (Adım 2).
- [ ] `providerSpec` kutusu dolu (Adım 3).
- [ ] İki API NLB'si ve router'ın Classic LB'si bulundu; `router-default` `EXTERNAL-IP` ile AWS DNS adı aynı (Adım 4).
- [ ] Public zone'da `api` ve `\052.apps` kayıtları görüldü; sahipleri tabloya yazıldı (Adım 5).
- [ ] (Adım 7 yapıldıysa) `MachineSet` ilk replica sayısında; eklenen instance `terminated`.
- [ ] Ek A tablosu dolu.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `error: You must be logged in to the server (Unauthorized)` | `KUBECONFIG` yeni terminalde ayarlanmadı | Hazırlık komutlarını yeniden çalıştırın |
| `oc get machines` beklenmedik bir liste veya "server doesn't have a resource type" | Kısa ad başka bir API grubuyla karıştı | Her zaman `machines.machine.openshift.io` yazın |
| `An error occurred (UnauthorizedOperation)` veya `ExpiredToken` | Yanlış AWS profili ya da kapatılmış anahtar (LAB-17-08 I.7) | `echo $AWS_PROFILE`; `aws sts get-caller-identity` |
| `describe-load-balancers`: `LoadBalancerNotFound` | `INFRA_ID` boş ya da yanlış bölge | `echo "$INFRA_ID $AWS_REGION"` |
| `INGRESS_LB` boş | Tagging API sonuçları gecikmeli veya router yük dengeleyicisi NLB türünde | `aws elbv2 describe-load-balancers` ile deneyin; `ingresscontroller` `endpointPublishingStrategy`'e bakın |
| Yeni makine uzun süre `Provisioning`'de | vCPU kotası doldu, instance tipi o AZ'de yok | `oc describe machines.machine.openshift.io <ad> -n openshift-machine-api` → `Events` ve `status.errorMessage`; LAB-17-04 kota kontrolü |
| Makine `Provisioned`'da kalıyor, node gelmiyor | Ignition veya CSR sorunu | `oc get csr`; `oc logs -n openshift-cluster-machine-approver -l app=machine-approver` (resmî doküman) |
| Geri indirme bitmiyor, makine `Deleting`'de | Node boşaltılamıyor (ör. yanlış `PodDisruptionBudget`) | `oc describe` ile olaylara bakın; çözümü eğitmenle konuşun. `exclude-node-draining` notu resmî bir kaçış yoludur ama veri kaybına yol açabilir |
| `\052.apps` görünce "kayıt bozuk" sanmak | Route 53 `*`'ı sekizlik kodla yazar | Bu normaldir |

## Temizlik

Bu lab cluster'da yalnızca geçici bir worker ekledi ve geri aldı. Temizlik, durumu labdan önceki haline döndürmektir:

```bash
oc get machinesets.machine.openshift.io -n openshift-machine-api
oc get machines.machine.openshift.io -n openshift-machine-api -o wide
aws ec2 describe-instances --region "$AWS_REGION" \
  --filters "Name=tag:kubernetes.io/cluster/${INFRA_ID},Values=owned" "Name=instance-state-name,Values=pending,running" \
  --query 'length(Reservations[].Instances[])' --output text
oc get nodes --no-headers | wc -l
```

**Açıklama:**

- İlk iki komut: Her `MachineSet`'in `DESIRED` değeri labdan önceki gibi; `Deleting` aşamasında makine kalmadı.
- `describe-instances … length(...)`: Bu cluster'a ait çalışan instance sayısı.
- `oc get nodes … | wc -l`: Node sayısı. İki sayı **aynı** olmalıdır; fazlası, geri indirilmemiş bir makine demektir.

> **Uyarı — Cluster açık kaldı:** Bu labın temizliği cluster'ı silmez. Bugün cluster'la işiniz bittiğinde **LAB-17-08**'e geçin: `destroy cluster` + yetim kaynak taraması zorunludur. Açık bırakılan bir cluster gece boyunca ücretlenir.

Çalışma sayfanızı (Ek A) `evidence/LAB-17-07/` altına koymadan önce temizleyin: hesap kimliği, gerçek alan adı, instance ve zone kimlikleri, IP adresleri yer tutucuyla değiştirilir (`<HESAP_ID>`, `<ALAN_ADI>`, `i-<…>`). `kubeconfig` ve `kubeadmin` parolası hiçbir zaman kaydedilmez.

## Challenge

1. **Sıfır replica'lı yeni bir havuz (ücretsiz):** Mevcut bir worker `MachineSet`'ini YAML olarak dışa aktarın, adını `<infraID>-infra-<AZ>` yapın, `spec.replicas: 0` verin, şablona `node-role.kubernetes.io/infra: ""` etiketini ekleyin; `status`, `metadata.uid`, `metadata.resourceVersion`, `metadata.creationTimestamp` ve `metadata.generation` alanlarını silin. Önce `oc apply --dry-run=server -f …` ile doğrulayın, sonra oluşturun, `oc get machinesets.machine.openshift.io` ile görün ve **silin**. Sıfır replica neden hiçbir AWS kaynağı oluşturmaz? Seçici (`selector`) ve şablon etiketlerinde (`cluster-api-machineset`) hangi değeri değiştirmeniz gerekti, neden? Önce elle deneyin; ardından sonucunuzu kursun başvuru betiğinin ([`labs/files/lab-17-07/machineset-to-infra.py`](files/lab-17-07/machineset-to-infra.py), kullanım: `labs/files/lab-17-07/README.md`) çıktısıyla karşılaştırabilirsiniz.
2. **Etiket envanteri:** `aws resourcegroupstaggingapi get-resources --tag-filters "Key=kubernetes.io/cluster/${INFRA_ID},Values=owned"` çıktısındaki her ARN türünü (ec2 instance, volume, natgateway, elasticloadbalancing, s3 …) sayın ve Ek A'daki "oluşturan bileşen" sütunuyla eşleyin. Hangi türü Ek A'da hiç düşünmemiştiniz?
3. **OpenShift Local ile karşılaştırma:** M16'daki OpenShift Local'da `oc get machinesets.machine.openshift.io -A` ve `oc get infrastructure cluster -o jsonpath='{.status.platformStatus.type}'` çalıştırın. Neden bu labdaki Adım 7 orada yapılamaz? İki cümleyle açıklayın.
4. **Otomatik ölçekleme okuması (çalıştırmadan):** Resmî dokümandaki `ClusterAutoscaler` (`autoscaling.openshift.io/v1`) ve `MachineAutoscaler` (`autoscaling.openshift.io/v1beta1`) örneklerini okuyun. Bu labın senaryosundaki finans ekibine, otomatik ölçeklemenin faturayı nasıl **öngörülemez** yapabileceğini ve `maxReplicas`'ın bunu nasıl sınırladığını üç cümleyle anlatın.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Ortam gerçeği:** Bütçe onayı yoksa bu lab sınıfta yalnızca eğitmen demosu veya kayıtlı kanıt olarak yapılır. Öğrenciler Ek A tablosunu eğitmenin ekranından doldurur. Kayıtlı kanıt (`evidence/LAB-17-07/`) henüz yoktur; o zamana dek örnek çıktılar "örnek" olarak gösterilir, gerçekmiş gibi sunulmaz.
- **Süre:** Adım 7'yi derste başlatıp beklemede Adım 4–6'yı yapmak zamanı verimli kullanır. Ancak öğrenciler "neden makine hâlâ Provisioning?" diye takılırsa sırayı bozmayın; ölçeklemeyi en sona bırakın.
- **Vurgulanacak noktalar:** (1) `providerID` cluster nesnesini bulut kaynağına bağlayan alandır. (2) Kaynakların bir kısmını installer, bir kısmını cluster içindeki Operator'lar oluşturur; imha sonrası kalanlar genellikle ikinci gruptandır. (3) IPI'da CSR'ları makine onaylayıcısı onaylar; M18'de bunu elle yapacaklar. (4) Ölçeklemede `delete-machine` notu, "hangi makine gidecek" sorusunun yanıtıdır.
- **Sık hatalar:** Kısa `oc get machines` adıyla yanlış grup; geri indirmeyi unutmak; ikinci terminalde `KUBECONFIG`'i ayarlamamak; `router-default`'u "fazla" diye silmeye kalkmak.
- **Ekran paylaşımı:** `aws sts get-caller-identity` çıktısındaki hesap kimliğini paylaşmayın (`--query Arn` ve maskeleme); `kubeadmin` parolasını ve `kubeconfig` içeriğini asla ekrana basmayın.
- Ayrıntılı zaman planı ve demo: `instructor/notes.md` (S7), `instructor/demo-script.md` (Demo C).

## Ek A — "Bu kaynağı kim oluşturdu?" çalışma sayfası

Bu tabloyu kendi gözlemlerinizle doldurun. Boş satırları kendi bulduğunuz kaynaklarla tamamlayın.

| AWS kaynağı | Adet (sizin cluster'ınız) | Oluşturan bileşen | Cluster'daki karşılığı | Silinirse ne olur? (Adım 8) |
|---|---|---|---|---|
| VPC, subnet'ler, NAT gateway, internet gateway | | | — | |
| EC2 instance — control plane | | | | |
| EC2 instance — worker | | | | |
| EBS kök diskleri | | | | |
| NLB `<infraID>-ext` / `-int` | | | | |
| Classic LB (router) | | | | |
| Route 53 private zone | | | | |
| Public zone'daki `api` kaydı | | | | |
| Public zone'daki `\052.apps` kaydı | | | | |
| S3 bucket'ı (image registry) | | | | |
| IAM instance profile `<infraID>-worker-profile` | | | | |
| | | | | |

**providerSpec kutusu (Adım 3):** `instanceType` = ____ · AZ = ____ · `ami.id` = `ami-<…>` · subnet `tag:Name` = ____ · kök disk = ____ GiB ____ · `iamInstanceProfile` = ____ · `credentialsSecret` = ____

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` (bütçe 0 olduğu sürece uygulamada `BLOCKED`) |
| Tarih | 2026-12-08 |
| Ortam | — (çalıştırılmadı; hedef: `ENV-10 (AWS IPI)`, OpenShift 5.0.3 ve 4.22.24) |
| Kanıt | — (`evidence/LAB-17-07/` henüz yok) |
| Statik kontrol | `oc` komutları ve kaynak adları `openshift-docs` `enterprise-5.0` ve `enterprise-4.22` dallarındaki modüllerden doğrulandı (iki dalda aynı): `machineset-manually-scaling.adoc`, `machineset-delete-policy.adoc`, `machine-about-phases.adoc`, `machineset-yaml-aws.adoc`, `installation-aws-provisioning-dns-records.adoc` (API NLB adları, router LB etiket sorgusu). `default-wildcard` adı Ingress Operator kaynak kodundan (`release-5.0`, `pkg/operator/controller/names.go`). Komutlar çalıştırılmadı |
| Doğrulanmalı | Yeni makinenin node olma süresi; sonlanan instance'ın kök EBS diskinin birlikte silinmesi; AWS'de varsayılan bir `MachineHealthCheck` bulunup bulunmadığı; `router-default` yük dengeleyicisinin türü (Classic beklenir); `providerSpec` içindeki güvenlik grubu adları ve disk türü; `propagateUserTags` ile registry bucket'ının etiketlenmesi |

## Kaynaklar

Erişim tarihi 2026-12-08. OpenShift belgeleri `github.com/openshift/openshift-docs` deposundan (dal `enterprise-5.0`; `enterprise-4.22` ile aynı) okundu; docs.redhat.com otomatik erişime kapalıdır.

- MachineSet'i elle ölçekleme ve silme politikası: `machine_management/manually-scaling-machineset.adoc`, `modules/machineset-manually-scaling.adoc`, `modules/machineset-delete-policy.adoc`
- Makine aşamaları: `machine_management/machine-phases-lifecycle.adoc`, `modules/machine-about-phases.adoc`, `modules/machine-determine-phase-cli.adoc`
- AWS MachineSet örneği (`providerSpec`): `modules/machineset-yaml-aws.adoc`
- Cluster API (teknoloji önizlemesi) ve tam nitelikli kaynak adları: `machine_management/cluster_api_machine_management/cluster-api-about.adoc`, `cluster-api-troubleshooting.adoc`
- API NLB adları, router yük dengeleyicisinin etiketle bulunması: `modules/installation-aws-provisioning-dns-records.adoc`
- `gp3-csi` / `gp2-csi` depolama sınıfları: `modules/aws-outposts-requirements-limitations.adoc`
- CSR onayı ve makine onaylayıcısı: `modules/installation-approve-csrs.adoc`; `oc logs -n openshift-cluster-machine-approver -l app=machine-approver` komutu: `modules/graceful-restart.adoc`
- Autoscaler API sürümleri: `modules/cluster-autoscaler-cr.adoc`, `modules/machine-autoscaler-cr.adoc`
- Ingress Operator wildcard DNSRecord adı: <https://github.com/openshift/cluster-ingress-operator/blob/release-5.0/pkg/operator/controller/names.go>
- Kurulum rehberi: [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../../environments/ENV-10-aws-bare-metal/aws-ipi.md) (Faz G.5)
