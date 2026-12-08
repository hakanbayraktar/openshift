# LAB-17-01 — Bulut Hesabı Düzeni: Kursun GCP Yapısını Okuma ve AWS Karşılık Tablosu

Bu labda kursun prova ortamının (`crc-host`) Google Cloud projesini yalnızca **okuyan** komutlarla inceler, bir bulut hesabının kurulum öncesi düzenini oluşturan altı soruya (kimlik, en az yetki, ağ, kota, bütçe uyarısı, etiket) verilmiş somut yanıtları kanıtla toplar ve her yanıtın AWS karşılığını bir tabloya yazarsınız. Hiçbir kaynak oluşturulmaz, değiştirilmez veya başlatılmaz; VM'in açık olması gerekmez.

| | |
|---|---|
| **Modül** | M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~45 dk |
| **Uyumlu ortamlar** | `ENV-06` — kursun Google Cloud taban düzeni; bugün `ENV-01 (GCP VM)` rehberiyle kurulmuş `crc-host` projesi (salt okunur) |
| **Gerekli yetki** | Google Cloud projesinde görüntüleyici (`roles/viewer`). Bütçe adımı (isteğe bağlı) ayrıca faturalandırma hesabında görüntüleme yetkisi ister. AWS hesabı gerekmez |
| **Öğrenci başına ortam** | Öğrencinin kendi `crc-host` projesi **veya** eğitmenin viewer yetkisi verdiği tek bir proje (yalnızca okuma yapıldığı için paylaşılabilir) |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Bir bulut projesinin kimlik, ağ, güvenlik duvarı, makine, kota ve bütçe ayarlarını salt okunur komutlarla **inceleyebileceksiniz**.
- Kursun Google Cloud düzenindeki her güvenlik ve maliyet kararını kanıtıyla **açıklayabileceksiniz**.
- Bu kararların AWS karşılıklarını **eşleyebilecek** ve M17'nin hangi labında uygulanacağını **gösterebileceksiniz**.
- Düzendeki en az bir eksikliği **tespit edip** AWS tarafında nasıl kapatıldığını **açıklayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli, salt okunur inceleme
- **Dağılım:** Ön kontrol ~5 dk · Adım 1–3 (proje, kimlik, ağ) ~15 dk · Adım 4–6 (VM, zamanlama, kota) ~12 dk · Adım 7 (bütçe, isteğe bağlı) ~3 dk · Adım 8 (karşılık tablosu) ~10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 5.1 ve 5.2 bölümlerini okudunuz.
- [ ] `ENV-01 (GCP VM)` rehberinin Faz A–C'si en az bir kez uygulanmış bir proje var (kursun sahibinin projesi) **veya** eğitmen size bir projede `roles/viewer` verdi.
- [ ] `gcloud` komut satırı aracı **Cloud Shell'de** veya **kendi bilgisayarınızda** hazır ve projeye erişen hesabınızla oturum açılmış.
- [ ] Ön kontrol:

```bash
gcloud --version | head -n 1
gcloud config list --format="value(core.account,core.project)"
```

**Açıklama:**

- `gcloud --version`: Google Cloud CLI'nin kurulu olduğunu ve sürümünü gösterir.
- `gcloud config list --format=…`: Etkin hesabı ve varsayılan projeyi yazar. Proje boşsa Adım 1'de ayarlarsınız.

**Örnek çıktı (doğrulanmadı):**

```text
Google Cloud SDK 5xx.0.0
kullanici@example.com	ornek-proje-123456
```

> **Not — Komutları nerede çalıştıracaksınız:** Bu labın komutları `crc-host` VM'inin **içinde değil**, Cloud Shell'de veya kendi bilgisayarınızda çalışır. `crc-host` VM'i bilerek hiçbir Google Cloud hizmet hesabı olmadan açılmıştır (`--no-service-account`, ENV-01 B.3); VM'in içinden `gcloud` Google Cloud API'lerine erişemez. Bu da incelenecek kararlardan biridir.

> **Uyarı — Kişisel bilgi:** Çıktılarda e-posta adresleri, proje kimliği ve proje numarası görünür. Bunları ekran görüntüsünde, `evidence/` dosyasında veya sınıf sohbetinde paylaşmadan önce maskeleyin (ör. `kullanici@example.com`, `ornek-proje-123456`).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| Cloud Shell (tarayıcı) | DOCUMENTED | Oturum kapandığında değişkenler kaybolur; `source ~/crc-env.sh` |
| Yerel terminal (macOS / Linux) | DOCUMENTED | `gcloud` kendi Python yorumlayıcısını bulamazsa `CLOUDSDK_PYTHON` ile bir `python3` gösterin |
| `crc-host` VM'inin içi | Uygun değil | VM'de Google Cloud kimliği yok (bilinçli karar) |
| Projeye erişimi olmayan öğrenci | Kâğıt üzerinde | Adımlardaki "Örnek çıktı"lar ve ENV-01 rehberindeki gerçek çalıştırma görüntüleri üzerinden Adım 8 yapılır |

## Senaryo

Bir müşteri "OpenShift'i AWS'ye kuracağız; hesabımız açık, hemen başlayalım" diyor. Siz önce hesabın kurulum öncesi düzenini görmek istiyorsunuz: kim yönetiyor, kurulum hangi kimlikle yapılacak, ağ nasıl açılıyor, kota yetiyor mu, harcama nasıl izleniyor, kaynaklar etiketleniyor mu? Elinizde örnek olarak kursun kendi Google Cloud projesi var. Önce bu projede altı sorunun yanıtını kanıtla toplayacak, sonra her yanıtın AWS karşılığını yazacaksınız. Ortaya çıkan tablo M17'nin geri kalanındaki AWS hazırlığının yol haritasıdır.

```mermaid
flowchart LR
  Q["Altı soru<br/>kimlik · en az yetki · ağ ·<br/>kota · bütçe · etiket"] --> G["GCP kanıtı<br/>(gcloud, salt okunur)"]
  G --> A["AWS karşılığı<br/>(architecture.md T8)"]
  A --> L["M17'de nerede<br/>(LAB-17-02..08)"]
```

Oluşturulacaklar: yalnızca kendi bilgisayarınızda (veya Cloud Shell'de) `~/m17/lab-17-01/account-layout.md` adlı not dosyası. Bulutta hiçbir şey oluşturulmaz.

## Adımlar

### Adım 1 — Oturum değişkenleri ve proje kimliği

ENV-01 rehberinin A.5 adımında oluşturulan değişken dosyası varsa yükleyin; yoksa değişkenleri elle tanımlayın.

```bash
mkdir -p ~/m17/lab-17-01
if [ -f ~/crc-env.sh ]; then source ~/crc-env.sh; fi
export PROJECT_ID="${PROJECT_ID:-kendi-proje-kimliginiz}"
export REGION="${REGION:-europe-west1}"
export ZONE="${ZONE:-europe-west1-b}"
export VM_NAME="${VM_NAME:-crc-host}"
echo "$PROJECT_ID $REGION $ZONE $VM_NAME"
```

**Açıklama:**

- `mkdir -p ~/m17/lab-17-01`: Not dosyanızın dizini.
- `if [ -f ~/crc-env.sh ]; then source …; fi`: Dosya varsa içindeki `export` satırlarını bu terminale yükler.
- `export PROJECT_ID="${PROJECT_ID:-…}"`: Değişken zaten doluysa olduğu gibi bırakır, boşsa sağdaki değeri koyar. `kendi-proje-kimliginiz` yerine eğitmenin verdiği veya kendi proje kimliğinizi yazın.

```bash
gcloud projects describe "$PROJECT_ID" --format="yaml(projectId,projectNumber,lifecycleState,labels)"
```

**Açıklama:**

- `gcloud projects describe`: Projenin temel bilgilerini okur.
- `--format="yaml(...)"`: Yalnızca proje kimliğini, numarasını, durumunu ve proje etiketlerini (label) gösterir.

**Örnek çıktı (doğrulanmadı):**

```text
lifecycleState: ACTIVE
projectId: ornek-proje-123456
projectNumber: '000000000000'
```

**Gözlem:** `labels` satırı yoksa projede etiket yoktur. Not dosyanıza "Proje etiketleri: yok / var (…)" diye yazın.

> **Not — Proje ↔ hesap:** Google Cloud'da faturalandırma ve izolasyon sınırı **projedir**; bir faturalandırma hesabına birçok proje bağlanır. AWS'de karşılığı **hesaptır** (account). Kurs her iki bulutta da "bu kurs için ayrı bir proje / ayrı bir hesap" ilkesini izler.

### Adım 2 — Kimlik ve yetki: kim neyi yapabilir?

```bash
gcloud projects get-iam-policy "$PROJECT_ID" \
  --flatten="bindings[].members" \
  --format="table(bindings.role,bindings.members)"
```

**Açıklama:**

- `get-iam-policy`: Projenin IAM politikasını, yani hangi kimliğe hangi rolün verildiğini okur. Değiştirmez.
- `--flatten="bindings[].members"`: Her rol–üye çiftini ayrı satıra açar.
- `--format="table(...)"`: Rol ve üye sütunlarını tablo olarak gösterir.

**Örnek çıktı (doğrulanmadı, maskeli):**

```text
ROLE                                   MEMBERS
roles/compute.instanceAdmin.v1         serviceAccount:service-000000000000@compute-system.iam.gserviceaccount.com
roles/compute.serviceAgent             serviceAccount:service-000000000000@compute-system.iam.gserviceaccount.com
roles/owner                            user:kullanici@example.com
```

**Gözlemler (not dosyanıza yazın):**

1. `roles/owner` kimde? Bu, AWS'deki **kök kullanıcı + yönetici** rolünün karşılığıdır. AWS'de kök kullanıcı günlük işte hiç kullanılmaz (LAB-17-02).
2. `roles/compute.instanceAdmin.v1` neden Compute Engine'in hizmet ajanına (`service-…@compute-system…`) verilmiş? ENV-01 C.1: gece otomatik durdurma zamanlamasının VM'i durdurabilmesi için. Bu bir **makine kimliğine** verilen yetkidir; AWS'deki karşılığı bir **IAM rolüdür**.
3. Listede insan kullanıcı dışında kaç kimlik var? Her birinin neden orada olduğunu açıklayabiliyor musunuz?

> **İpucu:** Proje politikasını okuyamıyorsanız (`PERMISSION_DENIED`), viewer rolünüz yoktur veya yanlış projededinizdir. `gcloud config list` ile hesabı ve projeyi kontrol edin. Basic Viewer rolünün proje IAM politikasını okumaya yetip yetmediği bu labda **doğrulanmalı**; yetmezse eğitmenden `roles/iam.securityReviewer` isteyin.

### Adım 3 — Ağ ve güvenlik duvarı: dışarıya ne açık?

```bash
gcloud compute networks list --format="table(name,x_gcloud_subnet_mode,IPv4Range)"
gcloud compute networks subnets list --network=default \
  --format="table(name,region.basename(),ipCidrRange)" | grep -E "NAME|$REGION"
```

**Açıklama:**

- `networks list`: Projedeki VPC ağlarını listeler. Google Cloud'da bir VPC **küreseldir**; subnet'leri bölgeseldir.
- `x_gcloud_subnet_mode`: `AUTO` (her bölgeye otomatik subnet) veya `CUSTOM`.
- `subnets list --network=default`: `default` ağının subnet'leri; `region.basename()` bölge adını kısaltır; `grep` yalnızca başlığı ve sizin bölgenizi bırakır.

**Örnek çıktı (doğrulanmadı):**

```text
NAME     SUBNET_MODE  IPV4_RANGE
default  AUTO
NAME     REGION        RANGE
default  europe-west1  10.132.0.0/20
```

Şimdi güvenlik duvarı kurallarını okuyun (ENV-01 B.2'deki komut):

```bash
gcloud compute firewall-rules list --project="$PROJECT_ID" \
  --format="table(name,network,direction,sourceRanges.list(),allowed[].map().firewall_rule().list(),targetTags.list())"
```

**Açıklama:**

- `firewall-rules list`: VPC düzeyindeki güvenlik duvarı kurallarını listeler.
- `sourceRanges.list()`: Kuralın izin verdiği kaynak adres aralıkları.
- `allowed[].map().firewall_rule().list()`: İzin verilen protokol ve portlar (`tcp:22` gibi).
- `targetTags.list()`: Kuralın hangi **ağ etiketini** (network tag) taşıyan VM'lere uygulandığı.

**Örnek çıktı (doğrulanmadı):**

```text
NAME                    NETWORK  DIRECTION  SRC_RANGES       ALLOW                         TARGET_TAGS
crc-host-allow-ssh      default  INGRESS    35.235.240.0/20  tcp:22                        crc-host-ssh
default-allow-icmp      default  INGRESS    0.0.0.0/0        icmp
default-allow-internal  default  INGRESS    10.128.0.0/9     tcp:0-65535,udp:0-65535,icmp
```

**Gözlemler:**

1. `crc-host-allow-ssh` yalnızca `35.235.240.0/20` aralığına (Google'ın IAP aralığı) 22. portu açar. 80, 443 ve 6443 için kural **yoktur**; OpenShift Local'a erişim SSH tüneliyle yapılır.
2. `default-allow-ssh` ve `default-allow-rdp` (kaynak `0.0.0.0/0`) hâlâ duruyor mu? ENV-01 B.2 bunların silinmesini **önerir**. Duruyorsa not edin: bu, düzendeki ikinci olası eksikliktir.
3. AWS karşılığı: Google Cloud kuralları VPC düzeyindedir ve ağ etiketiyle hedeflenir; AWS'de **güvenlik grupları** makinenin ağ arabirimine bağlanır. AWS IPI'da güvenlik gruplarını installer oluşturur (on adet); siz yalnızca `publish` ile dışa açıklığı seçersiniz.

### Adım 4 — Makine: `crc-host` hangi kararlarla açıldı?

```bash
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" \
  --format="yaml(name,status,machineType.basename(),labels,tags.items,advancedMachineFeatures,scheduling,serviceAccounts,resourcePolicies)"
```

**Açıklama:**

- `instances describe`: VM'in yapılandırmasını okur. VM'in **çalışıyor olması gerekmez**; durmuş bir VM de okunur ve okuma ücret doğurmaz.
- `machineType.basename()`: Makine tipinin kısa adı.
- `labels`: Faturalandırma ve yönetim etiketleri (label).
- `tags.items`: Ağ etiketleri (güvenlik duvarı kurallarının hedefi). Label ile karıştırmayın.
- `advancedMachineFeatures`: İç içe sanallaştırma ayarı.
- `scheduling`: En uzun çalışma süresi ve süre dolunca yapılacak işlem.
- `serviceAccounts`: VM'e bağlı Google Cloud kimliği.
- `resourcePolicies`: Bağlı zamanlama politikaları.

**Örnek çıktı (doğrulanmadı, kısaltılmış):**

```text
advancedMachineFeatures:
  enableNestedVirtualization: true
machineType: n2-standard-8
name: crc-host
resourcePolicies:
- https://www.googleapis.com/compute/v1/projects/ornek-proje-123456/regions/europe-west1/resourcePolicies/crc-host-auto-stop
scheduling:
  instanceTerminationAction: STOP
  maxRunDuration:
    seconds: '28800'
status: TERMINATED
tags:
  items:
  - crc-host-ssh
```

**Gözlemler (her biri bir karardır):**

| Alan | Karar | Neden |
|---|---|---|
| `serviceAccounts` yok | VM'e Google Cloud kimliği verilmedi | En az yetki: VM'in bulut API'si çağırmasına gerek yok |
| `tags.items: crc-host-ssh` | Yalnızca IAP SSH kuralı uygulanır | Dışa açıklığı tek bir kurala bağlamak |
| `maxRunDuration` 28800 sn (8 saat), `instanceTerminationAction: STOP` | Unutulan VM en geç 8 saatte durur | Maliyet koruması |
| `resourcePolicies: crc-host-auto-stop` | Her gece otomatik durdurma | Maliyet koruması |
| `labels` **yok** | VM etiketlenmemiş | **Eksiklik:** faturada ve envanterde "bu kime ait, ne zaman silinecek" bilgisi yok |

> **Not — Eksikliği AWS tarafı nasıl kapatıyor:** Kursun AWS `install-config` dosyaları `platform.aws.userTags` ile her kaynağa `course`, `owner`, `expires` etiketlerini, `propagateUserTags: true` ile cluster'ın sonradan oluşturduğu kaynaklara da aynı etiketleri ekler. Yetim kaynak taraması (`aws-orphan-scan.sh --user-tag owner=…`) bu etikete dayanır. Planlanan ENV-06 taban katmanında GCP VM'lerine de etiket öngörülmüştür; bugünkü ENV-01 rehberinde uygulanmamıştır.

### Adım 5 — Zamanlama politikası

```bash
gcloud compute resource-policies describe crc-host-auto-stop --region="$REGION" \
  --format="yaml(name,instanceSchedulePolicy)"
```

**Açıklama:**

- `resource-policies describe`: ENV-01 C.2'de oluşturulan örnek zamanlamasını okur.
- `instanceSchedulePolicy`: Durdurma zamanı (cron biçimi) ve saat dilimi.

**Örnek çıktı (doğrulanmadı):**

```text
instanceSchedulePolicy:
  timeZone: Europe/Istanbul
  vmStopSchedule:
    schedule: 0 23 * * *
name: crc-host-auto-stop
```

**Gözlem ve AWS karşılığı:** Burada bir VM'i her gece durdurmak güvenli ve ucuzdur. AWS'deki OpenShift cluster'ı ise bir VM gibi durdurulamaz: makineler dursa bile NAT gateway, Elastic IP, yük dengeleyiciler, EBS ve Route 53 ücretlenir; makineleri rastgele durdurmak cluster'ı bozabilir (README 5.12). Bu yüzden AWS'de karşılık "gece durdurma" değil, **aynı gün imha**dır (LAB-17-08).

### Adım 6 — Kota

ENV-01 A.7'deki komutlar:

```bash
gcloud compute regions describe "$REGION" --flatten="quotas[]" \
  --format="table(quotas.metric,quotas.limit,quotas.usage)" \
  | grep -E "METRIC|^CPUS |^N2_CPUS |^PREEMPTIBLE_CPUS |^IN_USE_ADDRESSES "
gcloud compute project-info describe --flatten="quotas[]" \
  --format="table(quotas.metric,quotas.limit,quotas.usage)" | grep -E "METRIC|CPUS_ALL_REGIONS"
```

**Açıklama:**

- `regions describe … --flatten="quotas[]"`: Bölgenin kota listesini satır satır açar; `grep` ilgili satırları süzer.
- `project-info describe`: Proje genelindeki kotalar; `CPUS_ALL_REGIONS` bütün bölgelerdeki toplam vCPU sınırıdır.

**Örnek çıktı** (`CPUS`, `N2_CPUS`, `PREEMPTIBLE_CPUS` ve `CPUS_ALL_REGIONS` değerleri ENV-01 rehberindeki 2026-12-07 tarihli gerçek çalıştırmadandır; `IN_USE_ADDRESSES` satırı o çalıştırmada süzülmediği için örnektir; sizin projenizde değerler farklı olabilir):

```text
METRIC                LIMIT   USAGE
CPUS                  200.0   0.0
IN_USE_ADDRESSES      8.0     0.0
N2_CPUS               200.0   0.0
PREEMPTIBLE_CPUS      0.0     0.0
METRIC                LIMIT   USAGE
CPUS_ALL_REGIONS      16.0    0.0
```

**Gözlem ve AWS karşılığı:** Ücretsiz deneme projesinde en dar kota `CPUS_ALL_REGIONS = 16` idi: bölgesel sınır 200 görünse bile proje aynı anda en çok 16 vCPU kullanabilir. AWS'de aynı ders geçerlidir: varsayılan AWS IPI kurulumu, bootstrap dahil kurulum anında **28 vCPU** ister; ayrıca bölge başına **5 Elastic IP** sınırı vardır ve her AZ bir EIP harcar (README 5.5). Kotalar AWS'de **Service Quotas** ile okunur (LAB-17-04).

### Adım 7 — Bütçe uyarısı (isteğe bağlı)

Bu adım faturalandırma hesabında görüntüleme yetkisi ister; yetkiniz yoksa ENV-01 rehberindeki gerçek çalıştırma görüntüsüne (`images/a-budget.png`) bakarak geçin.

```bash
gcloud billing accounts list --format="table(name,displayName,open)"
gcloud billing budgets list --billing-account="<FATURALANDIRMA_HESABI_KIMLIGI>" \
  --format="table(displayName,amount.specifiedAmount.units,budgetFilter.creditTypesTreatment)"
```

**Açıklama:**

- `billing accounts list`: Erişebildiğiniz faturalandırma hesapları. İkinci komuttaki `<FATURALANDIRMA_HESABI_KIMLIGI>` yerine buradaki `ACCOUNT_ID` değerini yazın.
- `billing budgets list`: O hesaptaki bütçeler; tutar ve kredilerin nasıl sayıldığı.

**Gözlem ve AWS karşılığı:** Kursun GCP bütçesi kredileri hariç tutar (`EXCLUDE_ALL_CREDITS`), çünkü ücretsiz denemede krediler bütçe uyarısını susturur (ENV-01). AWS'de karşılığı **AWS Budgets**'tır; o da yalnızca **uyarır**, harcamayı durdurmaz ve verisi gecikmeli güncellenir (ENV-10 Faz 0.2). İki bulutta da asıl koruma disiplindir.

### Adım 8 — Karşılık tablosunu doldurun

Aşağıdaki tabloyu `~/m17/lab-17-01/account-layout.md` dosyasına kopyalayın ve **GCP kanıtı** sütununu kendi çıktılarınızla doldurun. AWS sütunu için `architecture.md` T8 tablosunu kullanabilirsiniz.

```bash
cat > ~/m17/lab-17-01/account-layout.md <<'EOF'
# LAB-17-01 - cloud account layout (masked)

| Question | GCP evidence (command + finding) | AWS counterpart | Applied in |
|---|---|---|---|
| Identity: who administers, how is the all-powerful identity locked? | | Root user with MFA, no access key; separate admin identity | LAB-17-02 |
| Installer / machine identity | | IAM user ocp-installer (AdministratorAccess); IAM roles for nodes | LAB-17-02, LAB-17-05 |
| Least privilege | | Mint mode creates per-component credentials; STS option | LAB-17-05, LAB-17-10 |
| Network exposure | | publish External/Internal; installer-created security groups | LAB-17-05, LAB-17-06 |
| Quota | | Service Quotas: vCPU, Elastic IP per Region, VPC, NAT | LAB-17-04 |
| Budget alert | | AWS Budgets (alerts only) | LAB-17-02 |
| Cost guard for forgotten resources | | Same-day destroy + orphan scan | LAB-17-08 |
| Tags / labels | | userTags course/owner/expires, propagateUserTags | LAB-17-05, LAB-17-08 |
| DNS | | Route 53 public hosted zone (required) | LAB-17-03 |

Gaps found:
1.
2.
EOF
```

**Açıklama:**

- `cat > dosya <<'EOF' … EOF`: İki `EOF` arasındaki metni dosyaya yazar. Tablo başlıkları İngilizcedir (dosya içeriği kural gereği İngilizce); açıklamalarınızı Türkçe yazabilirsiniz.
- Dosyayı bir metin düzenleyicide (`nano ~/m17/lab-17-01/account-layout.md`) açıp boş hücreleri doldurun.

**Doğrulama:**

```bash
grep -c '^| ' ~/m17/lab-17-01/account-layout.md
grep -n 'Gaps found' -A3 ~/m17/lab-17-01/account-layout.md
```

Beklenen: ilk komut **10** döner (başlık satırı + 9 soru satırı; `|---` ayraç satırı `^| ` desenine uymadığı için sayılmaz); "Gaps found" altında en az bir madde (etiket eksikliği).

## Sonuç Doğrulaması

- [ ] Altı sorunun her biri için en az bir komut çıktısına dayanan bir GCP kanıtı yazıldı.
- [ ] En az bir eksiklik (etiket yok; varsa herkese açık varsayılan SSH/RDP kuralları) ve AWS tarafında nasıl kapatıldığı yazıldı.
- [ ] Not dosyasında e-posta, proje kimliği ve proje numarası maskelendi.
- [ ] Bulutta hiçbir kaynak oluşturulmadı veya başlatılmadı (`crc-host` durumu labdan önceki gibi).

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `PERMISSION_DENIED` (IAM politikası veya bütçe) | Viewer yok, bütçe için faturalandırma yetkisi yok | Eğitmenden yetki isteyin; bütçe adımı isteğe bağlıdır |
| `The resource ... was not found` (`crc-host`) | Yanlış zone veya VM adı; VM silinmiş | `gcloud compute instances list` ile adı ve zone'u bulun |
| `gcloud` Python hatasıyla açılmıyor (yerel terminal) | `gcloud`'un kullandığı Python uygun değil | `export CLOUDSDK_PYTHON=$(command -v python3)` ve tekrar deneyin |
| Komutlar `crc-host` içinde "no credentials" hatası veriyor | VM'de Google Cloud kimliği yok (bilinçli) | Komutları Cloud Shell'de veya kendi bilgisayarınızda çalıştırın |
| `grep` sonrası tablo boş | Bölge adı farklı veya `REGION` boş | `echo "$REGION"`; `grep` olmadan çalıştırın |
| Zamanlama politikası bulunamadı | Faz C uygulanmamış veya farklı adla oluşturulmuş | `gcloud compute resource-policies list` |

## Temizlik

Bu lab bulutta hiçbir şey oluşturmadı; temizlenecek bulut kaynağı yoktur.

```bash
ls -l ~/m17/lab-17-01/
```

**Açıklama:** Not dosyanızın yerinde olduğunu gösterir. Dosyayı mini projede kullanacaksınız; silmeyin. Kanıt olarak saklamak isterseniz **maskeli** halini `evidence/LAB-17-01/` altına koyun.

**Temizliği doğrulama:** `gcloud compute instances list --format="table(name,status)"` çıktısında `crc-host` durumu labdan önceki durumla aynı (çoğunlukla `TERMINATED`). Lab sırasında VM'i başlatmadınız.

## Challenge

1. **Etiket eksikliğini kapatma planı:** `crc-host` VM'ine `course`, `owner`, `expires` etiketlerini ekleyecek `gcloud` komutunu belgeden bulup **yazın ama çalıştırmayın** (çalıştırmak bir değişikliktir; sahibin onayıyla yapılır). Etiketin faturalandırma raporlarında nerede görüneceğini açıklayın.
2. **Bir AWS denetim listesi:** Adım 8 tablosundan, bir müşterinin AWS hesabını ilk kez incelerken sorulacak on soruluk bir kontrol listesi çıkarın. Her soru için AWS'de hangi salt okunur komutla kanıt toplanacağını yazın (komutları LAB-17-02 ve LAB-17-04'te göreceksiniz; tahmin ettiklerinizi "doğrulanmalı" diye işaretleyin).

**İpucu:** Google Cloud'da VM etiketleri `gcloud compute instances add-labels` ailesindeki komutlarla eklenir; başvurusunu `gcloud compute instances add-labels --help` ile okuyun.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Kimlik ve güvenlik duvarı adımları (2–3) en çok tartışma yaratan kısımdır; 15 dakika ayırın. Kota ve bütçe adımları hızlı geçer.
- **Sınıf düzeni:** Öğrencilerin kendi projeleri yoksa eğitmen kendi projesinde öğrenci hesaplarına **yalnızca** `roles/viewer` verir; ders sonunda bu bağlamaları kaldırır. Öğrencilere asla `owner` veya `editor` verilmez. Viewer bile proje adını, IAM politikasını ve VM yapılandırmasını görür; projede başka bir müşterinin veya kişisel bir kaynağın olmamasına dikkat edin.
- **Canlı demo:** Adım 4'ü yansıtarak yapın ve gözlem tablosunu sınıfla birlikte doldurun. "Bu VM'de eksik olan ne?" sorusunu sorun; etiket eksikliğini öğrencilerin bulmasını bekleyin.
- **Vurgulanacak noktalar:** (1) Salt okunur inceleme ücret doğurmaz ve VM'i başlatmayı gerektirmez. (2) Google Cloud'da VPC küresel, AWS'de bölgesel; AWS subnet'i tek AZ'de. (3) "Gece durdurma" GCP VM'i için iyi bir korumadır ama AWS'deki cluster için karşılığı imhadır. (4) İki bulutta da bütçe uyarısı fren değildir.
- **Takılma noktaları:** Komutları `crc-host` içinde çalıştırmaya çalışmak; ağ etiketi (`tags`) ile label'ı karıştırmak; `PERMISSION_DENIED` hatasını komut hatası sanmak.
- **Projeye erişimi olmayan öğrenci:** Örnek çıktılarla ve ENV-01 rehberindeki gerçek çalıştırma görüntüleriyle Adım 8'i yapar; değerlendirme aynı tablodur.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: kursun `crc-host` projesi, Cloud Shell) |
| Ürün sürümleri | Google Cloud CLI (sürüm gözlenecek) |
| Kanıt | — (`evidence/LAB-17-01/` henüz yok). Kota örneğinin dört satırı ENV-01 rehberindeki 2026-12-07 tarihli gerçek çalıştırmaya dayanır; güvenlik duvarı örneği ENV-01'deki örnek çıktıdan uyarlanmıştır |
| Statik kontrol | Komutlar ENV-01 rehberinde gerçek çalıştırmada kullanılan komutlardan (firewall, kota) ve `gcloud` başvuru sayfalarından alındı; başvuru sayfalarının erişilebilirliği 2026-12-08 tarihinde kontrol edildi |
| Açık engeller | Gözlenmeli: `instances describe` çıktısındaki alanların tam görünümü; `x_gcloud_subnet_mode` ve `IPv4Range` sütun adları; viewer rolünün `get-iam-policy` için yeterliliği; `resource-policies describe` çıktı biçimi |

## Kaynaklar

- Kursun Google Cloud düzeni: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md) (A.5, A.7, B.1–B.3, C.1–C.2, bütçe bölümü) — 2026-12-07
- `gcloud` başvuruları: <https://cloud.google.com/sdk/gcloud/reference/compute/instances/describe>, <https://cloud.google.com/sdk/gcloud/reference/compute/firewall-rules/list>, <https://cloud.google.com/sdk/gcloud/reference/projects/get-iam-policy>, <https://cloud.google.com/sdk/gcloud/reference/compute/resource-policies/list> — 2026-12-08
- Paylaşılan sorumluluk: <https://cloud.google.com/architecture/framework/security/shared-responsibility-shared-fate>, <https://aws.amazon.com/compliance/shared-responsibility-model/> — 2026-12-08
- GCP ↔ AWS karşılık tablosu: [`architecture.md` T8](../architecture.md#10-t8--bulut-hesabı-düzeni-gcp--aws-karşılıkları)
- AWS `userTags`, `propagateUserTags`: `openshift-docs` `enterprise-5.0` → `modules/installation-configuration-parameters.adoc` — 2026-12-08
