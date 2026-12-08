# LAB-17-08 — İmha Disiplini: `destroy cluster`, Etiketle Yetim Kaynak Taraması, DNS/IAM Temizliği, Fatura Kontrolü

Bu labda AWS üzerindeki cluster'ı kurulum programıyla imha eder, geride ücretlenen hiçbir şey kalmadığını üç ayrı yoldan kanıtlarsınız: etiket tabanlı yetim kaynak taraması (`scripts/m17/aws-orphan-scan.sh`), hizmet hizmet sayım sorguları ve ertesi gün fatura kontrolü. Lab, M17'nin bütün AWS labları için **zorunlu kapanış adımıdır**: LAB-17-06'da kurulum başladıysa (başarılı veya başarısız) gün bu labla biter.

| | |
|---|---|
| **Modül** | M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~45 dk (imha beklemesi dahil; tahmin) + ertesi gün ~10 dk fatura kontrolü |
| **Uyumlu ortamlar** | `ENV-10 (AWS IPI)` |
| **Gerekli yetki** | AWS'de kurulum kimliği (`ocp-installer`, `AdministratorAccess`) — `destroy cluster` kurulumdaki kimlikle çalışır; fatura kontrolü için yönetici kimliğinizle AWS Console erişimi; cluster yetkisi gerekmez (cluster silinir) |
| **Öğrenci başına ortam** | LAB-17-06'yı kendi hesabında yapan herkes kendi cluster'ını imha eder. Eğitmen demosu izlendiyse öğrenci Adım 4'ün çıktısını ve kontrol listesini eğitmenle birlikte değerlendirir |
| **Doğrulama durumu** | `DOCUMENTED` (gerçek bir AWS hesabında çalıştırılmadı; bütçe 0 olduğu sürece `BLOCKED`) |

> **Uyarı — Geri alınamaz:** `openshift-install destroy cluster` cluster'ı, içindeki bütün verileri (PVC'ler dahil), makineleri, ağı ve DNS kayıtlarını siler. Geri dönüş yoktur. Saklamak istediğiniz kanıt (temizlenmiş çıktılar, Ek A tabloları) varsa **önce** onu alın.

> **Uyarı — Ücret imhaya kadar sürer:** İmha bitene kadar bütün kaynaklar ücretlenir; imhadan sonra kalan tek bir NAT gateway, Elastic IP veya yük dengeleyici de ücretlenmeye devam eder. Kursun onaylı bütçesi varsayılan olarak **0 USD**'dir; bu labın amacı tam olarak o sıfıra geri dönmektir.

> **Uyarı — Sırlar ve saklanması gereken dosyalar:** Kurulum programı bittiğinde `kubeadmin` parolasını **terminale yazar** ve aynı bilgiyi kurulum dizinindeki `.openshift_install.log` dosyasına da kaydeder. `auth/kubeconfig` ve `auth/kubeadmin-password` cluster'a sınırsız erişim verir: **sırdır**, hiçbir repoya, ekran görüntüsüne veya `evidence/` dosyasına girmez. `metadata.json` ise sır değildir ama **imha için zorunludur**: başarılı bir `destroy cluster` onu da siler; tarama betiğinin yardım metninin dediği gibi imhadan **önce** ayrı bir dizine kopyalanır (Adım 1).

## İçindekiler

- [Amaç](#amaç)
- [Seviye & Süre](#seviye--süre)
- [Ön Koşullar](#ön-koşullar)
- [Uyumlu Ortamlar](#uyumlu-ortamlar)
- [Senaryo](#senaryo)
- [Adımlar](#adımlar)
- [Sonuç Doğrulaması — İmha kontrol listesi](#sonuç-doğrulaması--i̇mha-kontrol-listesi)
- [Sık Karşılaşılan Hatalar](#sık-karşılaşılan-hatalar)
- [Temizlik](#temizlik)
- [Challenge](#challenge)
- [Eğitmen Notu](#eğitmen-notu)
- [Doğrulama Durumu](#doğrulama-durumu)
- [Kaynaklar](#kaynaklar)

## Amaç

Bu lab sonunda:

- İmhadan önce gereken bilgiyi (`metadata.json`, `infraID`, `clusterID`) **güvenceye alabileceksiniz**.
- Cluster'ı kuran programla ve kurulum dizinine dayanarak **imha edebileceksiniz**.
- `aws-orphan-scan.sh` çıktısını **yorumlayabilecek**, gerçek bir kalıntıyı Tagging API gecikmesinden **ayırt edebileceksiniz**.
- STS kipinin ek kaynaklarını, Route 53 kayıtlarını ve IAM kalıntılarını **temizleyebileceksiniz**.
- Bölgede ücret doğuran kaynakların sıfır olduğunu sayımla **kanıtlayabilecek** ve ertesi gün faturayla **doğrulayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli, kontrol listesine dayalı
- **Dağılım:** Adım 0–2 (hazırlık, kopya, ön tarama) ~10 dk · Adım 3 (imha; bekleme) ~15–30 dk (ölçülmedi) · Adım 4–7 (tarama, STS, DNS, IAM) ~10 dk · Adım 8 (sayım) ~5 dk · Adım 9 (anahtar) ~2 dk · ertesi gün Adım 10 ~10 dk
- **Uzun bekleme:** `destroy cluster` süresi bu kursta ölçülmedi. Bekleme sırasında M17 S8–S9 anlatılır (eğitmen notu).

## Ön Koşullar

- [ ] LAB-17-06'da bir kurulum başlatıldı (başarılı ya da başarısız fark etmez).
- [ ] Kurulum dizini (`INSTALL_DIR`) yerinde ve **dokunulmamış**; içinde `metadata.json` var.
- [ ] Cluster'ı kuran **aynı sürüm** `openshift-install` `PATH`'te (oturum dosyası bunu sağlar).
- [ ] `ocp-installer` anahtarı `Active` (önceki bir oturumda kapattıysanız yönetici kimliğinizle açın).
- [ ] Depo klonu yerinde (`REPO_DIR`); `scripts/m17/aws-orphan-scan.sh` var.

```bash
source ~/ocp-install/aws-session.env
echo "$INSTALL_DIR $AWS_REGION $CLUSTER_NAME $BASE_DOMAIN"
ls -la "$INSTALL_DIR"
openshift-install version | head -n 1
aws sts get-caller-identity --query Arn --output text
"$REPO_DIR/scripts/m17/aws-orphan-scan.sh" --help
```

**Açıklama:**

- `echo …`: Değişkenlerin dolu olduğunu görün. Boş bir `INSTALL_DIR` ile sonraki komutlar yanlış yere bakar.
- `ls -la "$INSTALL_DIR"`: `metadata.json`, `auth/`, `.openshift_install.log` ve `.openshift_install_state.json` görünmelidir. `metadata.json` yoksa **durun** ve "Sık Karşılaşılan Hatalar" tablosundaki ilgili satıra gidin.
- `openshift-install version`: Cluster'ı kuran sürümle (`OCP_VERSION`) aynı olmalı. Cluster'ı onu kuran program imha eder.
- `aws sts get-caller-identity`: `user/ocp-installer` beklenir.
- `aws-orphan-scan.sh --help`: Betiği çalıştırmadan önce seçeneklerini okuyun. Betik **salt okunurdur**: yalnızca `get-*`, `list-*`, `describe-*` AWS çağrılarına izin veren bir koruma içerir; hiçbir şeyi silmez.

## Uyumlu Ortamlar

| Ortam | Durum | Neden |
|---|---|---|
| `ENV-10 (AWS IPI)` | **Uyumlu** | İmha edilecek cluster burada |
| Kayıtlı kanıt (`evidence/LAB-17-08/`) | Uyumlu (analiz) | Ortamı olmayan öğrenci, temizlenmiş tarama çıktılarını kontrol listesiyle değerlendirir. Kanıt henüz yoktur |
| `ENV-00`, `ENV-01` | Uyumsuz | AWS kaynağı yoktur |

## Senaryo

Kurs bütçeniz sıfır ve bugünkü AWS oturumu bitiyor. Finans ekibinin kuralı açık: "Oturum bittiğinde hesapta saatlik ücretlenen hiçbir şey kalmayacak ve bunu kanıtlayacaksınız." Kanıt üç parçadan oluşur: (1) tarama betiğinin temiz çıktısı, (2) hizmet hizmet sıfır sayımlar, (3) ertesi gün faturada kurulum kalemlerinin artmadığının görülmesi. Bu labın sonunda bu üç kanıtı (temizlenmiş haliyle) teslim edeceksiniz.

## Adımlar

### Adım 0 — Cluster'a bağlı, sizin oluşturduğunuz kaynakları kaldırın (cluster hâlâ açıksa)

`destroy cluster` installer'ın etiketlediği kaynakları siler. Sizin cluster içinde sonradan oluşturduğunuz `LoadBalancer` türü `Service`'ler ve `PersistentVolumeClaim`'ler de AWS'de yük dengeleyici ve EBS birimi açar. İmhadan önce bunları cluster içinden silmek, kalıntı riskini azaltır (önerilen uygulama; kurs labları bu kaynakları oluşturmaz):

```bash
export KUBECONFIG="$INSTALL_DIR/auth/kubeconfig"
oc get svc -A --field-selector spec.type=LoadBalancer
oc get pvc -A
```

**Açıklama:**

- `--field-selector spec.type=LoadBalancer`: Yalnızca `LoadBalancer` türündeki `Service`'leri listeler. Beklenen tek satır `openshift-ingress/router-default`'tur; **onu silmeyin**, installer'ın imhası onu da kaldırır.
- `oc get pvc -A`: Kalıcı birim talepleri. Kurs labları PVC oluşturmaz; listede sizin oluşturduğunuz bir PVC varsa, içindeki veriye ihtiyacınız olmadığından emin olduktan sonra `oc delete pvc <ad> -n <namespace>` ile silin.

Cluster'a erişilemiyorsa (ör. kurulum başarısız olduysa) bu adımı atlayın.

### Adım 1 — `metadata.json`'ı imhadan önce ayrı bir dizine kopyalayın

```bash
mkdir -p ~/ocp-install/aws-scan && chmod 700 ~/ocp-install/aws-scan
cp "$INSTALL_DIR/metadata.json" ~/ocp-install/aws-scan/
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d["infraID"], d["clusterID"], d["clusterName"], d["aws"]["region"], d["aws"].get("clusterDomain",""))' \
  ~/ocp-install/aws-scan/metadata.json
```

**Açıklama:**

- Başarılı bir `destroy cluster`, kurulum dizinindeki `metadata.json`'ı da siler (installer kaynak kodu; tarama betiğinin `--help` metni aynı uyarıyı yapar). Tarama betiği ise `infraID`, `clusterID`, bölge ve cluster alan adını bu dosyadan okur. Kopya olmazsa taramayı elle (`--infra-id …`) yapmak zorunda kalırsınız.
- `chmod 700`: Dizini yalnızca siz okuyabilirsiniz. `metadata.json` parola içermez ama hesabınızdaki kaynakları tanımlar; repo dışında kalır.
- `python3 -c …`: Beş değeri tek satırda yazar. Bunları oturum notunuza (repo dışında) kaydedin.

**Örnek çıktı:**

```text
ocp-a1b2c 0f1e2d3c-aaaa-bbbb-cccc-1234567890ab ocp eu-central-1 ocp.aws.example.com
```

### Adım 2 — Ön tarama: betiği dolu hesapta görün

İmhadan **önce** betiği bir kez çalıştırın. Amaç, betiğin cluster varken neler bulduğunu görmek ve çıktısını okumayı öğrenmektir:

```bash
"$REPO_DIR/scripts/m17/aws-orphan-scan.sh" \
  --dir ~/ocp-install/aws-scan \
  --base-domain "$BASE_DOMAIN" \
  --user-tag "owner=$OWNER_TAG" | tee ~/ocp-install/aws-scan/scan-before.txt
echo "exit code: ${PIPESTATUS[0]}"
```

**Açıklama:**

- `--dir`: Adım 1'deki kopyanın dizini.
- `--base-domain`: Public zone'unuzda bu cluster'a ait kayıtları arar.
- `--user-tag owner=…`: Kursun `install-config` dosyalarının eklediği `owner` etiketini taşıyan her şeyi de listeler.
- `| tee …`: Çıktıyı hem ekrana hem dosyaya yazar; imha sonrasıyla karşılaştıracaksınız.
- `${PIPESTATUS[0]}`: Boru hattındaki ilk komutun (betiğin) çıkış kodu. Cluster varken **`1`** beklenir (kalıntı "bulundu", çünkü cluster duruyor).

Çıktıda her bölümün başlığını (`== 1. Tagged resources …`, `== 2. EC2 and VPC …`, …) ve `LEFT` satırlarını okuyun. Hangi bölüm hangi kaynak türünü buldu? Bu liste, imhanın silmesi gerekenlerin listesidir.

### Adım 3 — Cluster'ı imha edin

```bash
date -u +"destroy-start %Y-%m-%dT%H:%M:%SZ" | tee -a ~/ocp-install/aws-timeline.txt
openshift-install destroy cluster --dir "$INSTALL_DIR" --log-level=info
date -u +"destroy-end %Y-%m-%dT%H:%M:%SZ" | tee -a ~/ocp-install/aws-timeline.txt
```

**Açıklama:**

- `destroy cluster --dir`: Kurulumdaki **aynı** dizini verirsiniz; installer neyi sileceğini oradaki `metadata.json`'dan öğrenir (resmî doküman).
- `--log-level=info`: Daha az ayrıntı için `warn` veya `error`, daha fazlası için `debug` verilebilir.
- `date … | tee -a`: Başlangıç ve bitiş saatlerini repo dışındaki zaman çizelgesine yazar. İmha süresini ve toplam açık kalma süresini (maliyet) buradan hesaplarsınız.

İmha sırasında installer kaynakları etiketlerine göre bulur ve bağımlılık sırasıyla siler (makineler, yük dengeleyiciler, NAT gateway'ler, subnet'ler, VPC, DNS kayıtları, S3 bucket'ları, IAM nesneleri).

**Örnek çıktı (son satırlar; installer kaynak kodundaki iletiye göre):**

```text
INFO Uninstallation complete!
INFO Time elapsed: ...
```

- Komut hata verirse aynı komutu **aynı dizinle** yeniden çalıştırın. Tekrar hata verirse hata satırındaki kaynak kimliğini not edin ve Adım 4'e geçin.
- `destroy cluster` bittikten sonra `metadata.json` kurulum dizininde artık yoktur; bu beklenen davranıştır.

> **Not:** Resmî doküman, kaldırmadan sonra bulut sağlayıcınızda düzgün kaldırılmamış kaynak olup olmadığını kontrol etmenizi ister; installer'ın oluşturmadığı ya da erişemediği kaynaklar kalabilir. Adım 4 bu kontrolün kendisidir.

### Adım 4 — Yetim kaynak taraması

```bash
"$REPO_DIR/scripts/m17/aws-orphan-scan.sh" \
  --dir ~/ocp-install/aws-scan \
  --base-domain "$BASE_DOMAIN" \
  --user-tag "owner=$OWNER_TAG" | tee ~/ocp-install/aws-scan/scan-after.txt
echo "exit code: ${PIPESTATUS[0]}"
```

**Açıklama:** Adım 2 ile aynı komut. Bu kez beklenen sonuç:

- Son satır: `aws-orphan-scan: 0 leftover item(s), 0 failed query(ies)`
- Çıkış kodu: `0`

**Örnek çıktı (temiz durum, kısaltılmış):**

```text
Scanning for leftovers of infraID ocp-a1b2c in eu-central-1 (read-only)
clusterID 0f1e2d3c-aaaa-bbbb-cccc-1234567890ab
cluster domain ocp.aws.example.com

== 1. Tagged resources (Resource Groups Tagging API) ==
OK    tag kubernetes.io/cluster/ocp-a1b2c (eu-central-1): none
OK    tag sigs.k8s.io/cluster-api-provider-aws/cluster/ocp-a1b2c (eu-central-1): none
...
== 5. Route 53 ==
OK    hosted zones named ocp.aws.example.com: none
OK    records of ocp.aws.example.com in public zone aws.example.com: none

aws-orphan-scan: 0 leftover item(s), 0 failed query(ies)
```

**`LEFT` satırları varsa şu karar tablosunu izleyin:**

| Bulgu | Önce ne yaparsınız | Sonra |
|---|---|---|
| Yalnızca bölüm 1'de (Tagging API) `LEFT`, bölüm 2–3'te aynı kaynak `OK` | Birkaç dakika bekleyip taramayı tekrarlayın. Tagging API, silinmiş kaynakları kısa bir süre daha listeleyebilir (betik bu uyarıyı yapar) | Kaynağı ilgili `describe` sorgusuyla veya konsolda doğrulayın |
| Bölüm 2'de `instances`, `NAT gateways`, `elastic IPs`, `volumes` | `destroy cluster`'ı yeniden çalıştırın: önce `cp ~/ocp-install/aws-scan/metadata.json "$INSTALL_DIR"/` | Hâlâ kalıyorsa kaynağın etiketlerine bakın; size aitse konsoldan elle silin |
| Bölüm 3'te NLB/ALB | Adım 0 atlandıysa sizin `LoadBalancer` Service'inizden kalmış olabilir | Etiketlerinde `kubernetes.io/service-name` var mı bakın; elle silin |
| Bölüm 4'te IAM (`check ownership`) | Ad eşleşmesidir, sahiplik kanıtı değildir | Adım 7 |
| Bölüm 5'te kayıt veya zone | Adım 6 | — |
| `ERROR … query failed` | İzin veya bölge sorunu | Profil ve bölgeyi kontrol edip yeniden çalıştırın; hata sürüyorsa o bölümü konsoldan elle kontrol edin |

> **Uyarı — Elle silme yıkıcıdır:** Konsoldan veya CLI'dan elle sildiğiniz kaynak geri gelmez. Yalnızca bu cluster'a ait olduğundan emin olduğunuz kaynağı silin (etiketinde bu `infraID` veya kursun `owner` etiketi olmalı). Başka bir projeye ait olabilecek hiçbir şeye dokunmayın. Elle silmeden sonra taramayı temiz çıkana kadar tekrarlayın.

> **Not — Yeniden imha:** Kopyayı kurulum dizinine geri koyup `destroy cluster`'ı yeniden çalıştırmanın işe yaradığı installer kaynak koduna dayanır (imha bileşeni yalnızca `metadata.json`'ı okur) ve **doğrulanmalı**dır. Sonucu `instructor/field-notes.md`'ye yazın.

### Adım 5 — (Yalnızca STS varyantı) `ccoctl` kaynaklarını silin

Kurulumu `install-config.aws-sts.yaml` ile yaptıysanız:

```bash
ccoctl aws delete --name="$CCOCTL_NAME" --region="$AWS_REGION"
```

**Açıklama:**

- `ccoctl aws delete`: `ccoctl aws create-all`'ın oluşturduğu OIDC kimlik sağlayıcısını, OIDC belgelerinin S3 bucket'ını ve bileşen IAM rollerini siler (resmî doküman, "Deleting AWS resources with the Cloud Credential Operator utility").
- `--name`: Kurulum öncesinde `create-all`'a verdiğiniz **aynı** ad (oturum dosyanızda `CCOCTL_NAME`).
- `destroy cluster` bu kaynakları **silmez**. Bu adımı atlarsanız S3 bucket'ı ücretlenmeye devam eder, IAM rolleri ve OIDC sağlayıcısı hesapta kalır. Tarama betiği bölüm 4'te bunu hatırlatır.

Default veya small varyantını kullandıysanız bu adımı atlayın.

### Adım 6 — DNS: public zone'u kontrol edin, tutma/silme kararını verin

```bash
ZONE_ID=$(aws route53 list-hosted-zones-by-name --dns-name "$BASE_DOMAIN" \
  --query "HostedZones[?Name=='${BASE_DOMAIN}.' && Config.PrivateZone==\`false\`].Id | [0]" --output text)
echo "$ZONE_ID"
aws route53 list-resource-record-sets --hosted-zone-id "$ZONE_ID" \
  --query 'ResourceRecordSets[].[Name,Type]' --output text
aws route53 list-hosted-zones --query 'HostedZones[].[Name,Config.PrivateZone]' --output text
```

**Açıklama:**

- İlk komut: Adı **tam olarak** `BASE_DOMAIN.` olan **public** zone'un kimliğini seçer (LAB-17-03 Adım 5'teki süzgeç; süzgeçsiz "ilk sonuç" aynı adlı bir private zone veya alfabetik sıradaki başka bir zone olabilir). `echo` boş veya `None` yazarsa durun.
- İkinci komut: Public zone'unuzda kalan kayıtlar. İmhadan sonra yalnızca `NS` ve `SOA` kalmalıdır; `api.<cluster>…` veya `\052.apps.<cluster>…` görüyorsanız bunlar kalıntıdır ve bir sonraki kurulumu engeller (installer, zone'da cluster alan adına ait kayıt varsa kurulumu reddeder — LAB-17-09 Kart 4).
- Üçüncü komut: Hesaptaki bütün hosted zone'lar. Cluster'ın private zone'u (`<cluster>.<domain>.` / `True`) kalmamalıdır.

Public zone (LAB-17-03'te oluşturduğunuz) için karar:

| Seçenek | Ne zaman | Sonuç |
|---|---|---|
| **Tutmak** | Yakında yeniden kuracaksanız | Aylık hosted zone ücreti sürer; NS delegasyonu hazır kalır |
| **Silmek** | Kurs bloğu bitti veya uzun ara var | Ücret durur; yeniden kurarken LAB-17-03'ü (yeni ad sunucuları + delegasyon) baştan yaparsınız |

Silmeye karar verdiyseniz önce zone'da yalnızca `NS` ve `SOA` kaldığından emin olun, sonra `ENV-10 (AWS IPI)` rehberinin B.5 adımındaki silme komutunu uygulayın ve üst alan adındaki NS delegasyon kayıtlarını da kaldırın.

> **Uyarı:** Zone silme geri alınamaz; aynı adla yeniden oluşturulan zone **farklı** ad sunucuları alır.

### Adım 7 — IAM kalıntıları

Kimlik bilgisi kipine göre IAM'de kalabilecekler farklıdır:

| Kip | Kim oluşturur | Ad kalıbı | Kim siler |
|---|---|---|---|
| Mint (varsayılan) | Cloud Credential Operator, her bileşen için bir IAM kullanıcısı | `<infraID'nin ilk 20 karakteri>-<CredentialsRequest adı>-<5 rastgele karakter>` (CCO kaynak kodu) | `destroy cluster` (kullanıcılar `kubernetes.io/cluster/<infraID>` ve `openshiftClusterID` etiketlerini taşır) |
| Installer | Installer, makineler için | `<infraID>-master-profile`, `<infraID>-worker-profile` ve rolleri | `destroy cluster` |
| Manual + STS | Siz, `ccoctl` ile | `--name` değeriyle başlayan roller | `ccoctl aws delete` (Adım 5) |

```bash
INFRA_ID=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["infraID"])' ~/ocp-install/aws-scan/metadata.json)
PREFIX20=${INFRA_ID:0:20}
echo "$INFRA_ID / $PREFIX20"
aws iam list-users --query "Users[?starts_with(UserName, '${PREFIX20}')].[UserName]" --output text
aws iam list-roles --query "Roles[?starts_with(RoleName, '${INFRA_ID}')].[RoleName]" --output text
aws iam list-instance-profiles --query "InstanceProfiles[?starts_with(InstanceProfileName, '${INFRA_ID}')].[InstanceProfileName]" --output text
```

**Açıklama:**

- `${INFRA_ID:0:20}`: Bash'in alt dizgi açılımı; ilk 20 karakteri alır. CCO, kullanıcı adının başına `infraID`'nin en fazla ilk 20 karakterini koyar. `infraID` 20 karakterden kısaysa iki değer aynıdır.
- Üç sorgu: Kalan IAM kullanıcıları, rolleri ve instance profile'ları. Üçü de **boş** olmalıdır.
- IAM küreseldir (bölgesizdir); `--region` gerekmez.

Bir kullanıcı kalmışsa önce etiketlerine bakın (`aws iam list-user-tags --user-name <ad>`). `kubernetes.io/cluster/<infraID>` etiketi bu cluster'a ait olduğunu gösterir. Elle silmeden önce kullanıcının erişim anahtarlarını ve satır içi ilkelerini kaldırmanız gerekir; bu işlemi eğitmenle birlikte, AWS Console'dan yapın.

### Adım 8 — Sıfır sayım: bölgede ücret doğuran temel kaynaklar

```bash
count() { printf '%-32s %s\n' "$1 $2" "$(aws "$@" --region "$AWS_REGION" --output text)"; }
count ec2 describe-instances --filters Name=instance-state-name,Values=pending,running,stopping,stopped --query 'length(Reservations[].Instances[])'
count ec2 describe-volumes --query 'length(Volumes)'
count ec2 describe-addresses --query 'length(Addresses)'
count ec2 describe-nat-gateways --filter Name=state,Values=pending,available --query 'length(NatGateways)'
count elbv2 describe-load-balancers --query 'length(LoadBalancers)'
count elb describe-load-balancers --query 'length(LoadBalancerDescriptions)'
count ec2 describe-vpcs --filters "Name=tag-key,Values=kubernetes.io/cluster/${INFRA_ID}" --query 'length(Vpcs)'
count ec2 describe-vpcs --filters Name=is-default,Values=false --query 'length(Vpcs)'
aws s3api list-buckets --query 'Buckets[].Name' --output text
```

**Açıklama:**

- `count() { … }`: Verilen AWS CLI sorgusunu bölgeyle çalıştırıp başına hizmet ve işlem adını yazan küçük bir kabuk fonksiyonu.
- İlk altı `count` satırı: Instance, EBS birimi, Elastic IP, etkin NAT gateway, NLB/ALB ve Classic LB **sayıları**. Hesabınızda bu kursla ilgisi olmayan kaynak yoksa hepsi `0` olmalıdır.
- Yedinci satır: `kubernetes.io/cluster/<infraID>` etiketini taşıyan VPC sayısı (`INFRA_ID` Adım 7'de atandı). Installer'ın açtığı VPC kaldıysa `1` görünür. Beklenen: `0`.
- Sekizinci satır: Etiketten bağımsız olarak **varsayılan olmayan** VPC sayısı. AWS her bölgede kendiliğinden bir varsayılan VPC (default VPC) açar; o sayılmaz (`is-default=false`). Kursla ilgisi olmayan VPC'niz yoksa `0` beklenir. Mevcut VPC varyantında (`aws-existing-vpc`) VPC'yi siz açtığınız için `destroy cluster` onu silmez ve burada görünür; bu beklenen bir durumdur.
- `s3api list-buckets`: Kalan S3 bucket'ları (bölgeden bağımsız). Cluster'ın image registry veya STS bucket'ı görünmemelidir.

Bu sayım tarama betiğinden **bağımsız** bir kanıttır: betik etikete bakar, bu sorgular ise etiketten bağımsız olarak bölgedeki her şeyi sayar. Etiketsiz bir kalıntıyı (ör. elle açılmış bir EIP) yalnızca bu yol yakalar.

**Örnek çıktı:**

```text
ec2 describe-instances           0
ec2 describe-volumes             0
ec2 describe-addresses           0
ec2 describe-nat-gateways        0
elbv2 describe-load-balancers    0
elb describe-load-balancers      0
ec2 describe-vpcs                0
ec2 describe-vpcs                0

```

### Adım 9 — Kurulum anahtarını devre dışı bırakın (oturumun son AWS komutu)

```bash
aws iam list-access-keys --user-name ocp-installer --query 'AccessKeyMetadata[].[AccessKeyId,Status]' --output text
aws iam update-access-key --user-name ocp-installer --access-key-id <ACCESS_KEY_ID> --status Inactive
aws sts get-caller-identity
```

**Açıklama:**

- `list-access-keys`: Anahtar kimliğini ve durumunu yazar. Anahtar kimliği gizli anahtar değildir ama kanıtta maskelenir.
- `update-access-key … --status Inactive`: `<ACCESS_KEY_ID>` yerine önceki çıktıdaki kimliği yazın. Anahtar silinmez, kullanılamaz hale gelir. Bir sonraki oturumda yönetici kimliğinizle AWS Console'dan yeniden açarsınız (`ENV-10 (AWS IPI)` rehberi, I.7).
- `aws sts get-caller-identity`: Artık kimlik doğrulama hatası vermelidir; anahtarın kapandığının kanıtıdır.

> **Not — IAM gecikmesi:** IAM değişiklikleri AWS'nin bütün uç noktalarına hemen yayılmaz (nihai tutarlılık, eventual consistency). Anahtarı `Inactive` yaptıktan hemen sonra `get-caller-identity` kısa bir süre daha başarılı dönebilir (AWS bekleme süresi için bir sayı vermez). Bu durumda bir dakika kadar bekleyip komutu yeniden çalıştırın; hata görmeden anahtarın kapandığını varsaymayın. Kaynak: <https://docs.aws.amazon.com/IAM/latest/UserGuide/troubleshoot_general.html#troubleshoot_general_eventual-consistency>

> **Uyarı:** Bu adımdan sonra `ocp-installer` profiliyle hiçbir AWS komutu çalışmaz. Adım 1–8'i bitirmeden çalıştırmayın.

### Adım 10 — Ertesi gün: fatura kontrolü (yönetici kimliğinizle, AWS Console)

AWS ücretleri faturaya gecikmeli yansır; bu yüzden kontrol **ertesi gün** yapılır.

1. **Billing and Cost Management** → **Cost Explorer** (veya **Bills**): hizmete göre günlük maliyet. Kurulum gününde EC2, VPC (NAT gateway, public IPv4), Elastic Load Balancing, S3 ve Route 53 kalemleri görünür. **Ertesi gün** bu kalemler (zone'u tuttuysanız Route 53 hariç) artmamalıdır.
2. **Budgets**: Gerçekleşen tutarı onay kaydındaki tahminle (LAB-17-04 maliyet çalışma sayfası) karşılaştırın. Farkı ve nedenini `instructor/field-notes.md`'ye yazın; para birimini ve tarihi ekleyin, ama hesap kimliğini yazmayın.
3. Bir kalem artmaya devam ediyorsa: anahtarı geçici olarak açın, Adım 4 ve Adım 8'i tekrarlayın, sorunu bulup giderin, anahtarı yeniden kapatın.

(Menü adları AWS Console'da değişebilir; `ENV-10 (AWS IPI)` rehberi I.6 "doğrulanmalı" listesinde.)

## Sonuç Doğrulaması — İmha kontrol listesi

Bu liste aynı zamanda değerlendirme rubriğinin temelidir (`instructor/rubric.md`).

- [ ] `metadata.json` imhadan önce `~/ocp-install/aws-scan/` altına kopyalandı; `infraID`, `clusterID` not edildi.
- [ ] `scan-before.txt` alındı (çıkış kodu `1`).
- [ ] `destroy cluster` `Uninstallation complete!` ile bitti; başlangıç ve bitiş saatleri zaman çizelgesinde.
- [ ] `scan-after.txt`: `0 leftover item(s), 0 failed query(ies)`, çıkış kodu `0`.
- [ ] (STS) `ccoctl aws delete` çalıştırıldı.
- [ ] Public zone'da yalnızca `NS` + `SOA` var (veya zone bilerek silindi); cluster'ın private zone'u yok.
- [ ] IAM sorguları boş.
- [ ] Adım 8 sayıları `0`; cluster bucket'ı yok.
- [ ] `ocp-installer` anahtarı `Inactive`.
- [ ] Ertesi gün fatura kontrolü yapıldı ve sonucu yazıldı.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `destroy cluster`: `metadata.json` bulunamadı hatası | Yanlış `--dir`, ya da dizin daha önce silindi / imha zaten başarıyla bitti | `echo "$INSTALL_DIR"`; imha daha önce bittiyse doğrudan Adım 4. Dizin kaybolduysa: `aws-orphan-scan.sh --infra-id <ID> --region "$AWS_REGION" --cluster-domain "$CLUSTER_NAME.$BASE_DOMAIN"` ile kalanları bulup elle temizleyin |
| `destroy cluster` uzun süre aynı kaynakta bekliyor | Kaynağa cluster dışından bir bağımlılık eklenmiş (ör. elle bağlanan bir güvenlik grubu kuralı, başka bir ENI) | Logdaki kaynak kimliğini AWS konsolunda açın; bağımlılığı kaldırın, komut kendiliğinden devam eder veya yeniden çalıştırın |
| Farklı sürüm `openshift-install` ile imha | `PATH` yanlış | `openshift-install version`; oturum dosyasındaki `OCP_VERSION` |
| Tarama `ERROR … query failed` | Profil yanlış, anahtar kapalı veya izin eksik | `aws sts get-caller-identity`; Adım 9'u erken çalıştırdıysanız anahtarı yeniden açın |
| Tarama yalnızca Tagging API'de `LEFT`, ama kaynak yok | Tagging API gecikmesi | Birkaç dakika sonra tekrarlayın; `describe` ile doğrulayın |
| Adım 8'de `volumes` > 0 | Sizin PVC'nizden kalan EBS birimi veya başka bir projenin birimi | `aws ec2 describe-volumes --query 'Volumes[].[VolumeId,State,Tags]'` ile etiketlere bakın |
| Adım 8'de `addresses` > 0 | Bağlantısı kopmuş Elastic IP; boşta duran EIP de ücretlenir | Etiketine bakın; size aitse bırakın (release) |
| Kurulum dizinini imhadan önce silmek | Dizin "artık gerekmez" sanıldı | Resmî doküman: installer ve ürettiği dosyalar imha için gereklidir; dosyaları silmek cluster'ı silmez. Kurtarma: `--infra-id` ile tarama + elle temizlik |
| `ccoctl aws delete` unutuldu | STS varyantı | Tarama bölüm 4 IAM rolleri ve bölüm 1 S3'te görünür; Adım 5'i çalıştırın |

## Temizlik

Bu labın kendisi bir temizlik labıdır; geriye iş istasyonundaki dosyalar kalır. **Tarama temiz ve ertesi gün fatura kontrolü bittikten sonra:**

```bash
echo "$INSTALL_DIR"
rm -rf "${INSTALL_DIR:?}" ~/ocp-install/aws-scan ~/ocp-install/credrequests ~/ocp-install/ccoctl-output
ls -la ~/ocp-install
```

**Açıklama:**

- `echo "$INSTALL_DIR"`: Silmeden önce değişkenin dolu ve doğru olduğunu görün. Boş bir değişkenle `rm -rf` yanlış dizini silebilir.
- `"${INSTALL_DIR:?}"`: Değişken boşsa veya tanımsızsa kabuk komutu hiç çalıştırmaz ve `INSTALL_DIR: parameter null or not set` hatası verir. Böylece boş değişken riski gözle kontrole bırakılmaz, kodla kapatılır.
- `rm -rf …`: Kurulum dizini artık işe yaramaz (cluster yok) ve sır içerir: `.openshift_install.log` hâlâ `kubeadmin` parolasını taşır; `tls/` ve (STS'de) `ccoctl-output/` özel anahtar içerir.
- `install-config.<cluster>.backup.yaml` yedeği: Yeniden kuracaksanız tutun (pull secret içerir, mod `600`, repo dışında); kurs bittiyse silin.

Kanıt olarak saklayacağınız dosyaları (`scan-before.txt`, `scan-after.txt`, Adım 8 çıktısı, zaman çizelgesi) **silmeden önce** temizleyip `evidence/LAB-17-08/` altına alın: hesap kimliği, gerçek alan adı, `infraID`/`clusterID` (isteğe göre), IP adresleri, erişim anahtarı kimlikleri yer tutucuyla değiştirilir.

> **Uyarı:** `rm -rf` geri alınamaz.

## Challenge

1. **Kalıntı avı (kâğıt üzerinde):** Bir arkadaşınız `destroy cluster`'ı çalıştırmadan önce kurulum dizinini silmiş. Elinizde yalnızca AWS Console ve CLI var. `infraID`'yi nereden bulursunuz? Hangi sırayla, hangi kaynakları silmeniz gerekir (bağımlılık sırası)? Tarama betiğini hangi seçeneklerle çalıştırırsınız?
2. **Betik IAM kullanıcılarını nasıl yakalıyor?** `aws-orphan-scan.sh`'ın IAM bölümünü (bölüm 4) okuyun ve CCO'nun mint kipinde verdiği kullanıcı adlarıyla (Adım 7 tablosu) karşılaştırın. (a) `infraID`'si 20 karakterden uzun bir cluster'da betik, aramayı tam `infraID` ile yapsaydı bir mint kullanıcısını neden kaçırırdı? Betik bu kör noktayı hangi iki yöntemle kapatıyor? (b) Ad önekiyle yapılan aramanın kendisi hangi yanlış pozitifi üretebilir (aynı hesapta adları benzer iki cluster)? Etiket kontrolü bunu nasıl ayırt eder? (c) `--skip-iam-tags` seçeneği neyi feda eder, neden var? (Betiği değiştirmeyin; yanıtları yazın.)
3. **Etiketsiz kalıntı:** Tarama temiz ama Adım 8'de `addresses 1` görüyorsunuz. Bu nasıl olabilir? Bu EIP'nin bu kursa ait olup olmadığına nasıl karar verirsiniz?
4. **Maliyet yorumu:** Zaman çizelgenizdeki `start`, `installed`, `destroy-start`, `destroy-end` satırlarından cluster'ın toplam açık kalma süresini hesaplayın. LAB-17-04'teki tahmininizle (oturum başına) karşılaştırın. Fark nereden gelebilir? (Fiyat yazmayın; süre ve kaynak adedi üzerinden konuşun.)

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Zorunluluk:** Bu lab atlanamaz. LAB-17-06'da `create cluster` başlatılan her sınıf, ders bitmeden bu labın Adım 1–9'unu tamamlar. Ders sonunda kontrol listesini sesli okuyun; Adım 4'te `0 leftover` görmeden dersi kapatmayın.
- **Bekleme:** `destroy cluster` sırasında S8 (imha disiplini, D8 akışı) ve S9 (karşılaştırmalar) anlatılır. İmha süresi ölçülmedi; plana en az yarım saat koyun (tahmin).
- **Ön tarama (Adım 2):** Öğrencilerin betiği önce "dolu" hesapta görmesi, temiz çıktının neye benzediğini anlamalarını sağlar. Çıkış kodu 1'i "betik bozuk" sanmamaları için önceden söyleyin.
- **Vurgulanacak noktalar:** (1) `metadata.json`'ı imhadan önce kopyala. (2) İmha aynı program ve aynı dizinle yapılır. (3) Üç bağımsız kanıt: etiket taraması, sayım, fatura. (4) STS'de `ccoctl aws delete` ayrı bir adımdır. (5) Fatura gecikmelidir; ertesi gün kontrolü planın parçasıdır.
- **Sık hatalar:** Adım 9'u (anahtar kapatma) taramadan önce çalıştırmak; boş `INSTALL_DIR` ile `rm -rf`; Tagging API gecikmesini gerçek kalıntı sanıp elle silmeye kalkmak; zone'u silip sonra yeniden kurmaya çalışmak.
- **Belge notu:** Resmî modüldeki (`installation-uninstall-clouds.adoc`) "komutu üç kereye kadar çalıştırmanız gerekebilir" notu yalnızca IBM Power Virtual Server bölümündedir; AWS için bir sayı verilmez. `ENV-10 (AWS IPI)` rehberi (I.2 ve Faz J tablosu) ve bu modül buna göre "hata verirse aynı sürüm installer ve aynı dizinle yeniden çalıştırın, sonra yetim taraması yapın" der. Forumlarda "üç kez" ifadesini gören öğrenciye bu ayrımı açıklayın.
- Ayrıntılı zaman planı ve maliyet kontrol listesi: `instructor/notes.md` (S8, bölüm 7).

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` (bütçe 0 olduğu sürece uygulamada `BLOCKED`) |
| Tarih | 2026-12-08 |
| Ortam | — (çalıştırılmadı; hedef: `ENV-10 (AWS IPI)`) |
| Kanıt | — (`evidence/LAB-17-08/` henüz yok) |
| Statik kontrol | `destroy cluster` ve `ccoctl aws delete`: `openshift-docs` `enterprise-5.0`/`enterprise-4.22` (`installation-uninstall-clouds.adoc`, `cco-ccoctl-deleting-sts-resources.adoc`, iki dalda aynı). İmhanın `metadata.json`'ı silmesi: installer kaynak kodu (`release-5.0`, `cmd/openshift-install/destroy.go`). CCO mint kullanıcı adı kalıbı ve etiketleri: `cloud-credential-operator` `release-5.0`, `pkg/aws/actuator/actuator.go`. Tarama betiği statik olarak var; AWS'de çalıştırılmadı |
| Doğrulanmalı | İmha süresi; `metadata.json` kopyasıyla yeniden imhanın çalışması; `ccoctl aws delete`'in CloudFront dağıtımını silip silmediği (`--create-private-s3-bucket` ile); IAM kullanıcılarının Tagging API'de görünüp görünmediği; AWS Console menü adları |

## Kaynaklar

Erişim tarihi 2026-12-08.

- IPI kaldırma, kurulum dosyalarının gerekliliği, kalıntı kontrolü notu: `openshift-docs` → `installing/installing_aws/uninstalling-cluster-aws.adoc`, `modules/installation-uninstall-clouds.adoc`, `modules/installation-obtaining-installer.adoc`, `modules/installation-launching-installer.adoc` (dal `enterprise-5.0`, `enterprise-4.22` ile aynı)
- `ccoctl aws delete`: `modules/cco-ccoctl-deleting-sts-resources.adoc`
- Yeniden kurulumdan önce temizlik: `installing/validation_and_troubleshooting/installing-troubleshooting.adoc`, `modules/restarting-installation.adoc`
- İmhanın sildiği dosyalar: <https://github.com/openshift/installer/blob/release-5.0/cmd/openshift-install/destroy.go>
- CCO mint kipi kullanıcı adları ve etiketleri: <https://github.com/openshift/cloud-credential-operator/blob/release-5.0/pkg/aws/actuator/actuator.go>
- Elastic IP ücretlendirmesi ve kotası: <https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/elastic-ip-addresses-eip.html>
- Tarama betiği: [`scripts/m17/aws-orphan-scan.sh`](../../../scripts/m17/aws-orphan-scan.sh)
- Kurulum rehberi: [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../../environments/ENV-10-aws-bare-metal/aws-ipi.md) (Faz I)
