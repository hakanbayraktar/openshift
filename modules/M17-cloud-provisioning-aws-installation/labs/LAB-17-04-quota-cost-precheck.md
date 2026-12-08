# LAB-17-04 — Kota ve Maliyet Ön Kontrolü: Service Quotas, Kaynak Envanteri, Tarihli Maliyet Çalışma Sayfası

Bu labda kurulumdan **önce** iki soruyu kanıtla yanıtlarsınız: "Seçtiğim bölgede kurulum kotaya sığıyor mu?" ve "Bir oturum ve unutulmuş bir gün bana neye mal olur?" Kota kısmı yalnızca okuyan AWS komutlarıyla yapılır, maliyet kısmı AWS hesabı gerektirmez. Kurs fiyat yazmaz; fiyatları siz, tarih ve kaynak adresiyle birlikte, resmî sayfalardan okursunuz.

| | |
|---|---|
| **Modül** | M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~45 dk |
| **Uyumlu ortamlar** | `ENV-10 (AWS IPI)` — rehber: [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../../environments/ENV-10-aws-bare-metal/aws-ipi.md) Faz C; A bölümü herhangi bir bilgisayarda (tarayıcı) |
| **Gerekli yetki** | A bölümü: yok. B bölümü: AWS'de salt okunur sorgular (`ocp-installer` profili yeterli; `ec2:Describe*`, `servicequotas:Get*/List*`, `route53:List*/Get*`). Cluster yetkisi gerekmez |
| **Öğrenci başına ortam** | A bölümü herkes. B bölümü kendi AWS hesabı olan öğrenci; diğerleri eğitmenin ekranından veya örnek çıktılardan |
| **Doğrulama durumu** | `DOCUMENTED` (B bölümü gerçek bir hesapta çalıştırılmadı; kursun AWS hesabı yok) |

> **Not — Bu lab ücret doğurur mu?** Hayır. B bölümündeki komutlar yalnızca `describe`, `get` ve `list` çağrılarıdır; kaynak oluşturmaz, değiştirmez. Kota **artış talebi** bu labda yapılmaz; gerekiyorsa ayrı onayla yapılır (Adım 9).

> **Uyarı — Fiyat yazım kuralı:** Bu labda bulduğunuz tutarlar **sizin notunuzda** kalır. Repoya (mini proje dahil) tutar girecekse yanında okunma tarihi, bölge ve kaynak adresi bulunur; tarihsiz bir tutar kursun kuralı gereği yazılmaz.

## Amaç

Bu lab sonunda:

- Kursun iki `install-config` dosyası için vCPU, Elastic IP, VPC ve NAT gateway ihtiyacını elle **hesaplayabileceksiniz**.
- AWS Service Quotas'ta ilgili kotaları ve mevcut kullanımı salt okunur komutlarla **okuyabileceksiniz**.
- Bölge, AZ ve instance tipi uygunluğunu **doğrulayabileceksiniz**.
- Ön kontrol betiğinin çıktısını **yorumlayabilecek** ve bir `FAIL` için doğru kararı (bırak / küçük dosya / artış talebi / başka bölge) **seçebileceksiniz**.
- Bir oturumun maliyetini tarihli ve kaynaklı olarak **tahmin edebilecek**, "oturum başına" ve "unutulursa günlük" iki sayıyı **gerekçelendirebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** A bölümü (elle hesap, çalışma sayfaları, Pricing Calculator) ~20 dk · B bölümü (bölge, AZ, kota, kullanım, ön kontrol) ~20 dk · karar ~5 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 5.5 bölümünü ve `architecture.md` T4 tablosunu okudunuz.
- [ ] B bölümü için: LAB-17-02 tamamlandı; LAB-17-03 tamamlandıysa ön kontrolün DNS bölümü de `PASS` verir (zorunlu değil).
- [ ] Çalışma sayfaları: [`labs/files/lab-17-04/quota-checklist.md`](files/lab-17-04/quota-checklist.md) ve [`labs/files/lab-17-04/cost-worksheet.md`](files/lab-17-04/cost-worksheet.md).

Ön kontrol (B bölümü için):

```bash
source ~/ocp-install/aws-session.env
aws sts get-caller-identity --query Arn --output text
echo "region=$AWS_REGION"
```

**Açıklama:** Doğru kimlikle (`…:user/ocp-installer`) ve doğru bölgede olduğunuzu gösterir. Bu labın bütün komutları `AWS_REGION` değişkenini kullanır.

**Örnek çıktı (doğrulanmadı):**

```text
arn:aws:iam::************:user/ocp-installer
region=eu-central-1
```

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| Tarayıcı + metin düzenleyici (A bölümü) | DOCUMENTED | AWS Pricing Calculator hesap gerektirmez |
| `ENV-10 (AWS IPI)` (B bölümü) | DOCUMENTED | Yeni hesaplarda kotalar düşük olabilir |
| Kurum hesabı (AWS Organizations) | Kısmi | SCP'ler bazı bölgeleri veya instance tiplerini kapatabilir; kotalar kurum düzeyinde yönetilebilir |

## Senaryo

Müşterinin finans ekibi kurulumu onaylamadan önce iki şey istiyor: "Hesabımızda yer var mı?" ve "Bu deneme bize neye mal olur, unutursanız ne olur?" Siz kursun varsayılan (`aws-default`, 3 AZ) ve küçük (`aws-small`, 1 AZ) dosyaları için kotayı kanıtlayacak, iki dosyanın maliyetini tarihli bir çalışma sayfasında karşılaştıracak ve onaya sunacaksınız.

## Adımlar

### A bölümü — AWS hesabı olmadan

#### Adım 1 — Çalışma sayfalarını repo dışına kopyalayın

```bash
mkdir -p ~/ocp-install/worksheets
cp ~/openshift/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-04/quota-checklist.md \
   ~/openshift/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-04/cost-worksheet.md \
   ~/ocp-install/worksheets/
ls ~/ocp-install/worksheets/
```

**Açıklama:**

- Repo içindeki dosyalar **boş şablondur**; doldurulmuş halleri hesap ve fiyat bilgisi taşıyacağı için repo dışında (`~/ocp-install/worksheets/`) tutulur.
- Repo başka bir yerdeyse `~/openshift` yerine kendi yolunuzu yazın (`$REPO_DIR`).

#### Adım 2 — İhtiyacı elle hesaplayın

İki dosyadaki makine tanımlarını okuyun:

```bash
cd ~/openshift/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-05/
grep -nE '^ *(name|replicas|type|zones):|^ *- <AWS_ZONE>' install-config.aws-default.yaml install-config.aws-small.yaml
cd ~
```

**Açıklama:** `grep -nE` her iki dosyada makine havuzu adlarını (`master`, `worker`), adetleri (`replicas`), instance tiplerini (`type`) ve AZ tanımını gösterir. Yer tutucular (`<...>`) LAB-17-05'te doldurulur.

Şimdi tabloyu kendiniz doldurun (vCPU değerleri: `m6i.xlarge` = 4 vCPU / 16 GiB, `m6i.large` = 2 vCPU / 8 GiB; B bölümünde AWS'den doğrulayacaksınız):

| Kaynak | Formül | `aws-default` (3 AZ) | `aws-small` (1 AZ) |
|---|---|---|---|
| vCPU, kurulum anında | bootstrap + control plane + worker | 4 + 3 × 4 + 3 × 4 = ? | 4 + 3 × 4 + 2 × 2 = ? |
| vCPU, kurulumdan sonra | bootstrap silinir | ? | ? |
| Elastic IP | AZ başına 1 (NAT gateway) | ? | ? |
| NAT gateway | AZ başına 1 | ? | ? |
| Yük dengeleyici | 2 NLB + 1 CLB | 3 | 3 |

**Açıklama:** Bootstrap makinesi control plane tipindedir ve kurulum sırasında silinir; bu yüzden kotayı **kurulum anındaki** zirve belirler. Yanıtlar `architecture.md` T4'tedir (28 / 20 vCPU). `aws-small` için tek NAT ve tek EIP installer kaynak kodundan çıkarılmıştır (subnet ve NAT yalnızca havuzların kullandığı AZ'ler için açılır, `pkg/asset/manifests/aws/zones.go`); ilk gerçek kurulumda gözlemle teyit edilecek.

> **Uyarı — Installer'ın kota kontrolü bootstrap'ı saymaz:** `create cluster` başlarken installer kendi kota kontrolünü yapar, ama yalnızca control plane ve compute havuzlarını sayar (`pkg/asset/quota/aws/aws.go`). Varsayılan dosyada bu sayı **24** vCPU'dur, gerçek tepe ise bootstrap ile birlikte **28**. Boş kotanız 24 ile 27 arasındaysa installer'ın kontrolü geçer, ama bootstrap açılırken kurulum yine de kota hatasıyla takılabilir. Bu yüzden installer kontrolü geçse bile 28 vCPU'ya (küçük dosyada 20) yetecek boş kota bırakın. Kursun ön kontrol betiği bilerek daha katıdır ve 28'i arar.

> **Not — Instance tipi çelişkisi:** OpenShift belgesinin kota tablosu varsayılan worker tipini `m6i.large` olarak verir; installer kaynak kodu ise HA kurulumda worker için `m6i.xlarge` kullanır. Kursun dosyaları `type` alanını **açıkça** yazdığı için bu çelişki kursu etkilemez; ama `type` yazılmamış bir müşteri dosyasında hesabınız yanlış çıkabilir.

#### Adım 3 — Maliyet çalışma sayfasını doldurun

`~/ocp-install/worksheets/cost-worksheet.md` dosyasını açın. Her satır için:

1. "Kaynak URL" sütunundaki AWS fiyat sayfasını açın, **bölgenizi** seçin.
2. Birim fiyatı, birimi ve **bugünün tarihini** yazın.
3. "Oturum tutarı" = adet × birim fiyat × planlanan saat; "Günlük tutar" = adet × birim fiyat × 24.
4. "Makineler dursa ücret sürer mi?" sütununu okuyun: en uzun sütun hangisi?

> **Uyarı:** Fiyat sayfasındaki bölge seçicisini atlamayın; bölgeler arasında fiyat farkı vardır. Tutarı yazarken para birimini de yazın. Vergiler tahmine dahil değildir.

**Gözlem:** "Günlük tutar" sütununda, EC2 satırları çıkarıldığında kalan toplam (NAT, public IPv4, yük dengeleyiciler, EBS, Route 53) "makineleri durdursam yeter mi?" sorusunun yanıtıdır. Bu sayı, kursun "aynı gün imha" kuralının gerekçesidir (README 5.12).

#### Adım 4 — AWS Pricing Calculator ile karşılaştırın

<https://calculator.aws/> adresini açın (hesap gerekmez) ve bir tahmin oluşturun:

1. **Create estimate** → bölgenizi seçin.
2. **Amazon EC2**: control plane (3 × `m6i.xlarge`) ve worker (3 × `m6i.xlarge` veya 2 × `m6i.large`) için ayrı satırlar; Linux, on-demand; kullanım: planlanan saat.
3. **Amazon EBS**: makine sayısı × 120 GiB `gp3` (installer varsayılanı).
4. **Amazon VPC**: NAT gateway sayısı (AZ sayısı); public IPv4 adresleri.
5. **Elastic Load Balancing**: 2 Network Load Balancer + 1 Classic Load Balancer.
6. **Amazon Route 53**: 2 hosted zone.
7. Toplamı çalışma sayfasının "Toplamlar" bölümüne yazın; kendi elle hesabınızla farkı ve nedenini not edin.

> **Uyarı — Paylaşım bağlantısı herkese açıktır:** AWS'nin belgesine göre kaydedilen tahminler AWS'nin **herkese açık** sunucularında tutulur ve bağlantıyı bilen herkes görebilir. Tahmin bağlantısını repoya, genel sohbet kanalına veya bir müşteri belgesine koymayın. Paylaşmanız gerekiyorsa CSV veya PDF olarak dışa aktarın.

> **Not:** Hesap makinesinin menü adları ve servis seçenekleri AWS tarafından değiştirilebilir; yukarıdaki adlar **doğrulanmalı**. Belgeye göre fiyatlar AWS Price List API'den gelir ve tahmin vergileri içermez.

### B bölümü — AWS hesabı gerekir (salt okunur)

#### Adım 5 — Bölge ve AZ'ler

```bash
source ~/ocp-install/aws-session.env
aws ec2 describe-regions --all-regions \
  --query "Regions[?RegionName=='$AWS_REGION'].[RegionName,OptInStatus]" --output text
aws ec2 describe-availability-zones --region "$AWS_REGION" \
  --filters Name=state,Values=available Name=zone-type,Values=availability-zone \
  --query 'AvailabilityZones[].[ZoneName,ZoneId]' --output table
```

**Açıklama:**

- `describe-regions --all-regions`: Hesabınızda etkin olmayanlar dahil bütün bölgeleri listeler; `--query` yalnızca sizin bölgenizi seçer. `OptInStatus`: `opt-in-not-required` (her hesapta açık), `opted-in` (siz açmışsınız) veya `not-opted-in` (kapalı; kurulum yapılamaz).
- `describe-availability-zones --filters …`: Bölgedeki kullanılabilir **gerçek** AZ'leri listeler (`zone-type=availability-zone` Local Zone ve Wavelength bölgelerini dışarıda bırakır).
- `ZoneName` hesaba göre farklı fiziksel AZ'ye eşlenebilir; `ZoneId` fizikseldir. İki hesabı karşılaştırırken `ZoneId` kullanılır.

**Örnek çıktı (doğrulanmadı):**

```text
eu-central-1	opt-in-not-required
---------------------------------
|   DescribeAvailabilityZones   |
+----------------+--------------+
|  eu-central-1a |  euc1-az2    |
|  eu-central-1b |  euc1-az3    |
|  eu-central-1c |  euc1-az1    |
+----------------+--------------+
```

**Karar ölçütü:** `aws-default` için en az 3 AZ. AZ sayısı 5'ten fazlaysa varsayılan EIP kotası (bölge başına 5) yetmez. Bölge `us-east-1` ise OpenShift belgesi EIP kotası artışını **zorunlu** sayar.

#### Adım 6 — Instance tipleri: sunuluyor mu, kaç vCPU?

```bash
aws ec2 describe-instance-types --region "$AWS_REGION" --instance-types m6i.xlarge m6i.large \
  --query 'InstanceTypes[].[InstanceType,VCpuInfo.DefaultVCpus,MemoryInfo.SizeInMiB]' --output table
aws ec2 describe-instance-type-offerings --region "$AWS_REGION" --location-type availability-zone \
  --filters Name=instance-type,Values=m6i.xlarge,m6i.large \
  --query 'InstanceTypeOfferings[].[InstanceType,Location]' --output text | sort
```

**Açıklama:**

- `describe-instance-types`: Tiplerin vCPU ve bellek (MiB) değerleri; Adım 2'deki varsayımınızı doğrular.
- `describe-instance-type-offerings --location-type availability-zone`: Tiplerin **hangi AZ'lerde** sunulduğu. Kullanacağınız her AZ'de görünmeliler; görünmeyen AZ'de makine açılamaz.
- `sort`: Çıktıyı tip ve AZ'ye göre sıralar.

**Örnek çıktı (doğrulanmadı):**

```text
-------------------------------------
|       DescribeInstanceTypes       |
+-------------+-----+---------------+
|  m6i.large  |  2  |  8192         |
|  m6i.xlarge |  4  |  16384        |
+-------------+-----+---------------+
m6i.large	eu-central-1a
m6i.large	eu-central-1b
m6i.large	eu-central-1c
m6i.xlarge	eu-central-1a
m6i.xlarge	eu-central-1b
m6i.xlarge	eu-central-1c
```

#### Adım 7 — Kotalar (Service Quotas)

```bash
for q in ec2:L-1216C47A ec2:L-0263D0A3 vpc:L-F678F1CE vpc:L-A4707A72 vpc:L-FE5A380F; do
  aws service-quotas get-service-quota --region "$AWS_REGION" \
    --service-code "${q%%:*}" --quota-code "${q##*:}" \
    --query 'Quota.[ServiceCode,QuotaCode,Value,QuotaName]' --output text
done
```

**Açıklama:**

- `for q in …; do … done`: Beş kota için aynı komutu çalıştırır. Her öğe `hizmet:kod` biçimindedir.
- `"${q%%:*}"`: İlk `:` işaretinden sonrasını siler → hizmet kodu (`ec2`, `vpc`). `"${q##*:}"`: son `:` işaretine kadar olan kısmı siler → kota kodu.
- `get-service-quota`: Kotanın hesabınıza **uygulanan** değerini döndürür. AWS belgesine göre bazı kotalar için yalnızca varsayılan değer bulunur; uygulanan değeri olmayan kota döndürülmez (komut hata verir). O durumda `get-aws-default-service-quota` ile varsayılanı okuyun.
- Kodlar kursun ön kontrol betiğindekilerle aynıdır: standart on-demand vCPU, Elastic IP, bölge başına VPC, bölge başına internet gateway, AZ başına NAT gateway.

**Örnek çıktı (doğrulanmadı; değerler hesaba göre değişir):**

```text
ec2	L-1216C47A	64.0	Running On-Demand Standard (A, C, D, H, I, M, R, T, Z) instances
ec2	L-0263D0A3	5.0	EC2-VPC Elastic IPs
vpc	L-F678F1CE	5.0	VPCs per Region
vpc	L-A4707A72	5.0	Internet gateways per Region
vpc	L-FE5A380F	5.0	NAT gateways per Availability Zone
```

**Kod doğrulaması:** Kota adları beklediğiniz gibi değilse AWS kodları değiştirmiş olabilir. Adla arayın:

```bash
aws service-quotas list-service-quotas --service-code ec2 --region "$AWS_REGION" \
  --query "Quotas[?contains(QuotaName,'Standard') || contains(QuotaName,'Elastic IP')].[QuotaCode,Value,QuotaName]" --output table
```

**Açıklama:** `list-service-quotas` hizmetin bütün kotalarını listeler; `contains(QuotaName,'…')` adında belirli bir sözcük geçenleri süzer.

#### Adım 8 — Mevcut kullanım

```bash
aws ec2 describe-instances --region "$AWS_REGION" \
  --filters Name=instance-state-name,Values=pending,running \
  --query 'Reservations[].Instances[].[InstanceType,CpuOptions.CoreCount,CpuOptions.ThreadsPerCore]' --output text
echo "EIP:  $(aws ec2 describe-addresses --region "$AWS_REGION" --query 'length(Addresses)' --output text)"
echo "VPC:  $(aws ec2 describe-vpcs --region "$AWS_REGION" --query 'length(Vpcs)' --output text)"
echo "IGW:  $(aws ec2 describe-internet-gateways --region "$AWS_REGION" --query 'length(InternetGateways)' --output text)"
echo "NAT:  $(aws ec2 describe-nat-gateways --region "$AWS_REGION" --filter Name=state,Values=available,pending --query 'length(NatGateways)' --output text)"
echo "NLB/ALB: $(aws elbv2 describe-load-balancers --region "$AWS_REGION" --query 'length(LoadBalancers)' --output text)"
echo "CLB:  $(aws elb describe-load-balancers --region "$AWS_REGION" --query 'length(LoadBalancerDescriptions)' --output text)"
```

**Açıklama:**

- `describe-instances … CoreCount, ThreadsPerCore`: Çalışan makinelerin tipi ve çekirdek × iş parçacığı sayısı; çarpım o makinenin vCPU sayısıdır. Boş çıktı, bölgede çalışan makine olmadığı anlamına gelir.
- `describe-addresses`: Ayrılmış Elastic IP'lerin sayısı. Boşta duran EIP de kotayı tüketir **ve ücretlenir**.
- `describe-vpcs`: VPC sayısı. Yeni hesaplarda her bölgede bir **varsayılan VPC** vardır; o da VPC kotasından sayılır.
- `describe-nat-gateways --filter …`: Çalışan veya oluşturulmakta olan NAT gateway'ler (`describe-nat-gateways` filtre seçeneğinin adı tekil `--filter`'dır).
- `elbv2` / `elb`: Yeni nesil (Network/Application) ve Classic yük dengeleyicilerin sayısı.

**Örnek çıktı (doğrulanmadı; yeni bir hesap):**

```text
EIP:  0
VPC:  1
IGW:  1
NAT:  0
NLB/ALB: 0
CLB:  0
```

Değerleri `quota-checklist.md` dosyasının "Sınır / Kullanılan / Boş" sütunlarına yazın.

#### Adım 9 — Ön kontrol betiği: iki dosya için

```bash
source ~/ocp-install/aws-session.env
"$REPO_DIR/scripts/m17/aws-preflight.sh" \
  --region "$AWS_REGION" --base-domain "$BASE_DOMAIN" --cluster-name "$CLUSTER_NAME" \
  --control-plane-type m6i.xlarge --compute-type m6i.xlarge \
  --control-plane-replicas 3 --compute-replicas 3 \
  | tee ~/ocp-install/worksheets/preflight-default.txt
"$REPO_DIR/scripts/m17/aws-preflight.sh" \
  --region "$AWS_REGION" --base-domain "$BASE_DOMAIN" --cluster-name "$CLUSTER_NAME" \
  --control-plane-type m6i.xlarge --compute-type m6i.large \
  --control-plane-replicas 3 --compute-replicas 2 --zones 1 \
  | tee ~/ocp-install/worksheets/preflight-small.txt
```

**Açıklama:**

- İlk çalıştırma `aws-default`, ikincisi `aws-small` içindir. `--zones 1` NAT gateway ve EIP ihtiyacını bire indirir.
- `tee …`: Çıktıyı hem ekrana hem repo dışındaki bir dosyaya yazar. Hesap kimliği betik tarafından maskelenir.
- Betik vCPU ihtiyacını "bootstrap + control plane + worker" olarak hesaplar, yani Adım 2'deki kurulum anı zirvesini. Bu, installer'ın kendi kota kontrolünden (bootstrap hariç, 24) daha katıdır; LAB-17-09 Kart 1'de iki sayının farkını bir hata iletisi üzerinden görürsünüz.

**Örnek çıktı (doğrulanmadı, `aws-default`, kısaltılmış):**

```text
== 4. Instance types ==
PASS  m6i.xlarge is offered in eu-central-1
INFO  vCPUs needed during installation: bootstrap 4 + control plane 3x4 + compute 3x4 = 28

== 6. Service Quotas in eu-central-1 ==
PASS  quota running on-demand standard instances (vCPU): 64, used 0, free 64, need 28
PASS  quota Elastic IP addresses: 5, used 0, free 5, need 3
PASS  quota VPCs per region: 5, used 1, free 4, need 1

aws-preflight: 16 passed, 0 warnings, 0 failed
```

**`FAIL` görürseniz — karar tablosu:**

| `FAIL` | Önce kontrol edin | Seçenekler |
|---|---|---|
| vCPU yetersiz | Bölgede unutulmuş çalışan makine var mı (Adım 8)? | Unutulanı kapatın; `aws-small`; artış talebi |
| Elastic IP yetersiz | Boşta EIP var mı (`describe-addresses`)? | Boştakini bırakın (ücretleniyor zaten); `--zones 1` / `aws-small`; artış talebi |
| VPC yetersiz | Eski bir cluster'ın VPC'si kaldı mı? | Yetim taraması (LAB-17-08); artış talebi |
| Instance tipi sunulmuyor | Bölge doğru mu? | Başka bölge; tip değişikliği (belgelenen asgarilerin altına inmeden) |
| DNS | LAB-17-03 yapıldı mı? | LAB-17-03 |

**Kota artış talebi (yalnızca gerekirse, ayrı onayla):**

> **Uyarı:** Kota artışı kendi başına kaynak oluşturmaz ama daha büyük harcamanın önünü açar. Onay kaydında "C" satırı işaretlenmeden talep açılmaz. Sonuçlanma süresi AWS'ye bağlıdır; kurulum gününe bırakmayın.

Talep komutu ve Console yolu ENV-10 C.4'tedir (`aws service-quotas request-service-quota-increase`). Talebi `quota-checklist.md` 5. bölümüne yazın.

#### Adım 10 — Onaya sunun

1. `cost-worksheet.md` "Toplamlar" ve "Onay" bölümlerini doldurun.
2. Onay kaydındaki (`~/ocp-install/aws-session-notes.md`) "Pricing Calculator estimate" satırlarını aynı değerlerle (tarih + bölge) güncelleyin.
3. `AWS_REGION` değerini `aws-session.env` dosyasında kesinleştirin.

## Sonuç Doğrulaması

- [ ] (A) Elle hesap: `aws-default` 28 vCPU / 3 EIP; `aws-small` 20 vCPU / 1 EIP (kurulum anında).
- [ ] (A) `cost-worksheet.md` repo dışında; her fiyat satırında tarih ve kaynak URL var; "oturum başına" ve "unutulursa günlük" iki sayı yazılı.
- [ ] (A) Pricing Calculator toplamı ile elle hesap karşılaştırıldı; paylaşım bağlantısı repoya girmedi.
- [ ] (B) `quota-checklist.md` dolu; seçilen dosya için ön kontrol `0 failed` veya her `FAIL` için yazılı karar var.
- [ ] (B) `AWS_REGION` kesinleşti.

```bash
grep -c 'https://' ~/ocp-install/worksheets/cost-worksheet.md
tail -n 1 ~/ocp-install/worksheets/preflight-default.txt ~/ocp-install/worksheets/preflight-small.txt
git -C ~/openshift status --short -- modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-04/
```

**Açıklama:** İlk komut çalışma sayfasındaki kaynak adreslerini sayar; ikincisi iki ön kontrolün özet satırını gösterir; üçüncüsü repodaki şablonların **değişmediğini** gösterir (çıktı boş olmalı).

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `NoSuchResourceException` (`get-service-quota`) | Kotanın uygulanmış değeri yok veya kod değişmiş | `get-aws-default-service-quota` veya `list-service-quotas` ile adla arayın |
| `AccessDeniedException` (Service Quotas) | Kimlikte `servicequotas:*` okuma izni yok | `ocp-installer` (`AdministratorAccess`) profilini kullanın |
| Kota değerleri sıfır veya beklenmedik derecede düşük | Yeni hesap; hesap doğrulaması bitmemiş olabilir | AWS Support'a danışın; kurulum gününe bırakmayın |
| Ön kontrol başka bir bölgeyi kontrol ediyor | `AWS_REGION` ile `--region` farklı | `source ~/ocp-install/aws-session.env`; `echo "$AWS_REGION"` |
| VPC kullanımı 1 görünüyor, siz bir şey açmadınız | Varsayılan VPC | Normaldir; kotadan düşülür |
| Pricing Calculator toplamı elle hesaptan çok farklı | Saat sayısı, bölge, EBS boyutu veya public IPv4 satırı unutulmuş | Satırları tek tek karşılaştırın |
| Çalışma sayfası repo içinde dolduruldu | Adım 1 atlandı | Değişikliği geri alın (`git -C ~/openshift checkout -- <dosya>`), repo dışında doldurun |

## Temizlik

Bu lab AWS'de hiçbir şey oluşturmadı. Pricing Calculator'da tahmini kaydettiyseniz ve bağlantıyı paylaştıysanız, bağlantının herkese açık olduğunu unutmayın.

```bash
ls ~/ocp-install/worksheets/
git -C ~/openshift status --short
```

**Açıklama:** Çalışma sayfaları ve ön kontrol çıktıları repo dışında, LAB-17-06 ve LAB-17-08'de yeniden kullanılmak üzere durur. Repo çalışma ağacında değişiklik olmamalıdır.

## Challenge

1. **Kotaya sığmayan müşteri:** Bir müşteri `us-east-1`'de, 6 AZ'li bir düzenle ve worker'ları `m6i.2xlarge` (8 vCPU) olarak 6 adet kurmak istiyor. Kurulum anındaki vCPU ve EIP ihtiyacını hesaplayın; hangi kotalar için artış talebi gerektiğini ve OpenShift belgesinin `us-east-1` hakkında ne söylediğini yazın.
2. **Unutulmuş hafta sonu:** Cuma akşamı makineleri AWS konsolundan durdurulan ama imha edilmeyen bir `aws-default` cluster'ı pazartesiye kadar hangi kaynaklardan ücret doğurur? Fiyat yazmadan, `cost-worksheet.md` satır numaralarıyla listeleyin ve makineleri durdurmanın cluster'a ne yapabileceğini (README 5.12) bir cümleyle açıklayın.

**İpucu:** Bootstrap'ı unutmayın; EIP sayısı AZ sayısını izler.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Sınıf düzeni:** A bölümü bireysel; öğrenciler farklı bölgeler seçerse fiyat farklarını tartışmak öğreticidir. B bölümünü eğitmen kendi hesabında yansıtarak yapar; öğrenciler değerleri kendi `quota-checklist.md` kopyalarına yazar.
- **Süre:** Pricing Calculator ilk kullanımda zaman alır (~10 dk); servis seçimlerini önceden bir kez deneyin.
- **Vurgulanacak noktalar:** (1) Kotayı kurulum anındaki zirve belirler (bootstrap). (2) EIP kotası bölge başınadır; her AZ bir EIP harcar. (3) "Günlük tutar"ın EC2 dışındaki kısmı, makineleri durdurmanın neden yetmediğini gösterir. (4) Pricing Calculator bağlantısı herkese açıktır. (5) Fiyat hiçbir zaman tarihsiz yazılmaz.
- **Fiyat sorusu gelirse:** Sınıfta bir tutar söylemeyin; öğrenciyle birlikte sayfayı açıp tarih ve bölgeyle okuyun. Kursun materyallerinde tutar yoktur.
- **Takılma noktaları:** Kota kodunun hesapta farklı adla dönmesi; varsayılan VPC'yi "benim değil" sanmak; bölge seçicisini atlamak; `describe-nat-gateways`'de `--filter` yerine `--filters` yazmak.
- **Mini proje bağlantısı:** Bu labın iki çalışma sayfası, mini projenin 1. ve 2. teslimidir (README 13).
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (B bölümü çalıştırılmadı; kursun AWS hesabı yok) |
| Ürün sürümleri | Hedef: OpenShift 5.0.3 / 4.22.24; AWS CLI v2 |
| Kanıt | — (`evidence/LAB-17-04/` henüz yok) |
| Statik kontrol | Kota sınırları `openshift-docs` `enterprise-4.22` ve `enterprise-5.0` `modules/installation-aws-limits.adoc` ile, EIP sınırı AWS EC2 belgesiyle, `get-service-quota` davranışı AWS CLI başvurusuyla, Pricing Calculator paylaşım davranışı AWS belgesiyle karşılaştırıldı (2026-12-08) |
| Açık engeller | AWS hesabı yok. Doğrulanmalı: `aws-small` için gerçek EIP/NAT sayısı; kota adlarının örnekteki gibi dönmesi; `describe-nat-gateways` filtre adı; Pricing Calculator menü adları |

## Kaynaklar

- OpenShift (`openshift-docs`, `enterprise-5.0` ve `enterprise-4.22`): `modules/installation-aws-limits.adoc`, `modules/installation-aws-regions.adoc`, `modules/installation-aws-tested-machine-types.adoc` — <https://github.com/openshift/openshift-docs/tree/enterprise-5.0/modules> — 2026-12-08
- Kursun ortam rehberi: [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../../environments/ENV-10-aws-bare-metal/aws-ipi.md) Faz C (C.1–C.4)
- Kaynak envanteri ve kota hesabı: [`architecture.md` T4](../architecture.md#7-t4--kaynak-envanteri-kim-oluşturur-ne-ücretlenir)
- AWS Service Quotas: <https://docs.aws.amazon.com/servicequotas/latest/userguide/intro.html>, <https://docs.aws.amazon.com/cli/latest/reference/service-quotas/get-service-quota.html>, <https://docs.aws.amazon.com/cli/latest/reference/service-quotas/list-service-quotas.html>
- AWS EC2 Elastic IP (bölge başına 5): <https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/elastic-ip-addresses-eip.html>
- AWS CLI: <https://docs.aws.amazon.com/cli/latest/reference/ec2/describe-availability-zones.html>, <https://docs.aws.amazon.com/cli/latest/reference/ec2/describe-instance-type-offerings.html>
- AWS Pricing Calculator: <https://calculator.aws/>, <https://docs.aws.amazon.com/pricing-calculator/latest/userguide/what-is-pricing-calculator.html> — 2026-12-08
- Fiyat sayfaları (tutar için tek kaynak): <https://aws.amazon.com/ec2/pricing/on-demand/>, <https://aws.amazon.com/ebs/pricing/>, <https://aws.amazon.com/vpc/pricing/>, <https://aws.amazon.com/elasticloadbalancing/pricing/>, <https://aws.amazon.com/route53/pricing/>, <https://aws.amazon.com/s3/pricing/>
- Ön kontrol betiği: [`scripts/m17/aws-preflight.sh`](../../../scripts/m17/aws-preflight.sh)
