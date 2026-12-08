# M17 — Cevap Anahtarı ve Model Yanıtlar

Bu dosya M17'nin model yanıtlarını içerir. Öğrencilere dağıtılmaz. Kapsadığı teslimler şunlardır:

- gerçek hayat senaryosu (README 12), mini proje (README 13) ve mülakat soruları (README 14);
- LAB-17-01..11'in challenge'ları;
- LAB-17-07 Ek A ve düşünce deneyi;
- LAB-17-09 kanıt kartları;
- LAB-17-10 matrisi ve senaryoları.

Değerlendirme ölçütleri `rubric.md` dosyasındadır.

> **Not — Kanıt durumu:** Hiçbir lab gerçek bir AWS hesabında çalıştırılmadı. Buradaki komutlar ve "beklenen" sonuçlar resmî belgeye, installer ve CCO kaynak koduna ve kursun betiklerine dayanır. **"Doğrulanmalı"** diye işaretli her madde `field-notes.md`'deki listededir ve ilk onaylı provada kapatılır. Hiçbir yanıt fiyat içermez.

> **Not — Karar soruları:** README 12 ve LAB-17-10 senaryolarında tek doğru yanıt yoktur. Aşağıdaki model yanıtlar bir referanstır. Öğrencinin seçimi eleme kısıtlarına uyuyor ve gerekçesi doğruysa kabul edin.

## İçindekiler

1. README 12 — Anadolu Lojistik (model yanıt)
2. README 13 — Mini proje "AWS kurulum dosyası" (model)
3. README 14 — Mülakat soruları
4. LAB-17-01 — Challenge
5. LAB-17-02 — Challenge
6. LAB-17-03 — Challenge
7. LAB-17-04 — Challenge
8. LAB-17-05 — Challenge
9. LAB-17-06 — Challenge
10. LAB-17-07 — Ek A, düşünce deneyi ve challenge
11. LAB-17-08 — Challenge
12. LAB-17-09 — Kanıt kartları ve ek challenge
13. LAB-17-10 — Matris, senaryolar ve challenge
14. LAB-17-11 — Bölüm 5 tablosu ve challenge

---

## 1. README 12 — Anadolu Lojistik (model yanıt)

**Hesap düzeni.** Bu iş için ayrı bir AWS hesabı açılır. İleride geliştirme ve üretim için ayrı hesaplar gerekirse AWS Organizations kullanılır (bu modülün kapsamı dışında).

- **Kök kullanıcı:** MFA açık, erişim anahtarı yok, yalnızca faturalandırma ve hesap ayarları için kullanılır.
- **Günlük yönetici:** Ayrı bir kimlik, MFA'lı.
- **Kurulum kimliği:** Konsol erişimi olmayan bir IAM kullanıcısı (`AdministratorAccess`). Bu, OpenShift'in belgelenmiş gereksinimidir.

**DNS.** `anadolulojistik.example` başka bir sağlayıcıda kalır; e-postaya dokunulmaz. Route 53'te yalnızca `ocp.anadolulojistik.example` için public hosted zone açılır. Üst alan adına bu alt alan adı için dört `NS` kaydı eklenir. Cluster adları `api.<cluster>.ocp.anadolulojistik.example` ve `*.apps.<cluster>.ocp.anadolulojistik.example` olur. Zone **ayrılmış** (dedicated) olmalıdır; ana alan adının zone'u kullanılmaz (LAB-17-03 Challenge 2).

**Kimlik politikası.** "Hiçbir uzun ömürlü erişim anahtarı uygulama sunucusunda saklanmaz" cümlesi, mint ve passthrough kiplerini eler, çünkü ikisinde de yönetici kimliği cluster'da `kube-system/aws-creds` secret'ında durur. Doğru kip `credentialsMode: Manual` + STS'dir:

- `ccoctl aws create-all` bir OIDC sağlayıcısı, bir S3 bucket'ı ve bileşen başına IAM rolleri oluşturur.
- Bileşenler kısa ömürlü token'larla bu rolleri üstlenir.
- İmhada ek adım: `ccoctl aws delete --name <ad> --region <bölge>`.
- Bucket varsayılan olarak herkese açıktır. `--create-private-s3-bucket` seçeneği bucket'ı özel yapar ama bu kez herkese açık bir CloudFront dağıtımı oluşturur (README 5.9).

**Tuzak:** Kurulum anında installer'ın kendisi yine bir AWS kimliği ister. Politika "uygulama sunucusunda saklama" dediği için iki ayrım yapılır:

- Kurulum kimliği yalnızca kurulum ve imha pencerelerinde `Active` olur, sonra `Inactive` yapılır.
- Anahtar cluster'a hiç girmez.

İyi bir öğrenci bunu ayrıca söyler.

**Finans.** Pricing Calculator'dan bölge ve saat bazında iki tahmin verilir:

- **Çalışma saatleri modeli:** Her gün kur, her gün imha et.
- **7×24 modeli.**

Ayrıca "makineleri durdurunca durmayan" kalemler listelenir: NAT gateway, public IPv4 / EIP, yük dengeleyiciler, EBS, Route 53, S3. Kaynak tablosu README 5.5'tedir, çalışma sayfası `labs/files/lab-17-04/cost-worksheet.md`'dir. Her tahmin tarih ve kaynak URL'si taşır. AWS Budgets uyarısı kurulur, ama bunun bir fren olmadığı yazılı olarak bildirilir.

**"Her akşam kapatma" isteği.** Cluster bir VM değildir. Makineleri durdurmak EC2 dışındaki ücretleri durdurmaz. Rastgele durdurmak da sertifika ve CSR döngüsünü bozabilir. İki seçenek karşılaştırılır:

- **Hazırda bekletme (hibernation) prosedürü:** Kurulumdan en az 24 saat sonra uygulanabilir. Öncesinde etcd yedeği zorunludur. EC2 dışındaki ücretler sürer (`ENV-10 (AWS IPI)` Faz H.3).
- **Her gün yeniden kurulum:** Otomasyon ister (M27). Durum bilgisi kalıcı depolamada tutulmaz.

Geliştirme ortamı için çoğu zaman ikincisi daha ucuz ve temizdir. Kararı maliyet tahmini verir.

**ROSA.** Ekip dört kişi ve Kubernetes işletme deneyimi sınırlı olduğu için ROSA güçlü bir adaydır:

- Kurulum, yükseltme ve arızayı Red Hat SRE ekibi üstlenir; hizmet %99,95 SLA ile gelir.
- Fatura AWS'den gelir.

Karar ölçütleri: işletim ekibinin büyüklüğü, faturalama modeli (worker başına saatlik hizmet ücreti, HCP'de ek cluster ücreti, altyapı), özelleştirme ihtiyacı (yönetilen hizmette sınırlar vardır) ve uyum gereksinimleri. ROSA da STS ile çalışabilir. Bu ifade ROSA belgesinde doğrulanmalıdır; kurs bunu yalnızca bir karşılaştırma notu olarak kullanır.

---

## 2. README 13 — Mini proje "AWS kurulum dosyası" (model)

Model teslim dört dosyadan oluşur. Rubrik `rubric.md` bölüm 6'dadır.

1. **Maliyet tahmini (`cost-worksheet.md`):**
   - **Bölüm 1:** Tarih (UTC), bölge, varyant (`aws-default` / `aws-small`), AZ sayısı, planlanan saat (ör. kurulum + lab + imha ≈ 4 sa) ve "unutulursa" 24 sa.
   - **Bölüm 2:** Her satırda birim fiyat, birim, kaynak URL'si ve okunma tarihi. Satır 4–11'in "makineler dursa ücret sürer mi?" sütunu "Evet"tir. İyi bir teslim, LAB-17-07 ölçeklemesinin süresini ve STS'nin ek kaynaklarını ayrı satır olarak ekler.
   - **Bölüm 3:** Pricing Calculator ile karşılaştırma.
   - **Bölüm 4:** Onaylayan ve tarih.
   - Repoya giren kopyada tutar yoktur.
2. **Kota raporu (`quota-checklist.md`):** Varsayılan dosya için kurulum anında 28 vCPU gerekir: bootstrap 4 + 3 × 4 + 3 × 4. Küçük dosya için 20 vCPU gerekir: 4 + 3 × 4 + 2 × 2. EIP sayısı AZ sayısı kadardır (küçük dosyada tek NAT ve tek EIP; installer kaynak kodundan, `pkg/asset/manifests/aws/zones.go`, gözlemle teyit edilecek). Öğrenci installer'ın kendi kota kontrolünün bootstrap'ı saymadığını (varsayılan dosyada 24) ve planlamanın yine de 28 ile yapıldığını yazabiliyorsa tam puan. VPC, internet gateway ve NAT gateway için birer satır vardır. Her satırda "gereken / mevcut / boş" değerleri ve `aws service-quotas get-service-quota` kaynağı yazılıdır.
3. **`install-config.yaml` (sırsız):** Seçilen varyanttır. `pullSecret: '<PULL_SECRET_JSON>'` ve `sshKey: '<SSH_PUBLIC_KEY>'` yer tutucu olarak kalır. Her değişiklik İngilizce bir yorumla gerekçelendirilir, örneğin `# m6i.xlarge: explicit type, docs and installer defaults differ` veya `# single AZ: one NAT gateway, no AZ redundancy (cost choice)`. `userTags` içinde `course`, `owner` ve `expires` bulunur. İyi bir teslim `credentialsMode` kararını da yazar ("boş: mint; kurs ortamında kabul edilebilir, çünkü anahtar her imhadan sonra kapatılıyor").
4. **Kurulum ve imha kaydı:**
   - `aws-timeline.txt` satırları: `start`, `installed`, `destroy-start`, `destroy-end`.
   - Maskeli `scan-after.txt` özeti: `0 leftover item(s), 0 failed query(ies)`, çıkış kodu `0`.
   - IAM ve `count` sorguları boş veya sıfır.
   - Anahtarın `Inactive` olduğu.
   - Ertesi gün notu: "artan kalem yok".

**Ortamsız alternatif:** Öğrenci kayıtlı kanıttan (henüz yok) şu soruları yanıtlar:

- Bootstrap ne zaman bitti? Kanıt: `bootstrap-complete` satırı ve `Destroying the bootstrap resources` satırı.
- Kaynaklar hangi sırayla oluştu? Önce ağ ve NAT, sonra bootstrap ve control plane, ardından worker'lar, en son router CLB'si ve `*.apps`.
- İmhadan sonra ne kaldı?

Kayıtlı kanıt gelene kadar bu teslim `architecture.md` D6 ve D8 üzerinden yapılır.

---

## 3. README 14 — Mülakat soruları

1. **Hesap hazırlığı; neden ayrı IAM kullanıcısı ve neden `AdministratorAccess`?** Hazırlık adımları şunlardır: kök kullanıcıyı kilitlemek (MFA, anahtar yok), kurulum için ayrı bir IAM kullanıcısı açmak, Route 53'te yetkili ve ayrılmış bir public zone oluşturmak, Service Quotas kontrolü (vCPU, EIP, VPC, NAT) ve bütçe uyarısı. Ayrı kullanıcı gerekir, çünkü kök kullanıcının anahtarı olmaz ve kök kullanıcı kısıtlanamaz. `AdministratorAccess` gerekir, çünkü varsayılan mint kipinde CCO her bileşen için yalnızca gereken izinleri taşıyan yeni kimlikler üretir; bunun için IAM kullanıcısı oluşturma, ilke yazma ve anahtar üretme yetkisi gerekir. Belge, izinleri tek tek içeren özel bir ilkenin mümkün olduğunu ama tercih edilen yol olmadığını söyler (README 5.3).
2. **Neden MFA'lı geçici token ile kurulum yapılamaz; risk nasıl azaltılır?** Cluster, verdiğiniz kimliği yaşamı boyunca AWS kaynağı oluşturmak için kullanır. Geçici oturumun süresi dolunca bileşenler çalışmaz. Risk şöyle azaltılır:
   - Anahtar yalnızca konsol erişimi olmayan bir kullanıcıda durur.
   - Dosya izinleri `600`'dür.
   - Anahtar her imhadan sonra `Inactive` yapılır.
   - Kimlik politikası gerektiriyorsa `credentialsMode: Manual` + STS kullanılır (anahtar cluster'a girmez).
   - İsteğe bağlı olarak kurulumdan sonra cluster'daki yönetici kimliği kaldırılabilir. O durumda güncellemelerdeki yeni izinleri siz yönetirsiniz.
3. **Altı AZ'li bölge: NAT ve EIP sayısı; kota yeter mi?** AZ başına bir NAT gateway, her NAT için bir EIP gerekir: 6 NAT, 6 EIP. AWS'de EIP varsayılan sınırı bölge başına 5'tir. Belge, beşten fazla AZ'li bölgede ve `us-east-1`'de EIP sınırının artırılması gerektiğini söyler (`installation-aws-limits.adoc`). Bu yüzden kota yetmez.
4. **`create manifests` ↔ `create cluster`:** `create manifests`, `install-config.yaml`'ı tüketir ve manifest dosyalarını yazar. AWS kaynağı oluşturmaz, ama kimlik bilgisi ister ve salt okunur doğrulama sorguları yapar. `create cluster` Ignition'ı üretir, Route 53 ve izin kontrolünü yapar ve bütün AWS kaynaklarını oluşturur. Kaynak oluşturan yalnızca `create cluster`'dır.
5. **EC2 makinelerini durdurursak fatura sıfırlanır mı?** Hayır. Instance ücreti durur. Şu kaynaklar ücretlenmeye devam eder: EBS birimleri, NAT gateway'ler, public IPv4 / EIP, yük dengeleyiciler, Route 53 zone'ları, S3. Ayrıca makineleri plansız durdurmak cluster'ı bozabilir. Sıfır fatura ancak imha ve yetim taramasıyla olur.
6. **Mint / passthrough / Manual + STS; STS'de imhadan sonra ne kalır?**
   - **Mint:** Yönetici kimliğinden bileşen başına dar yetkili IAM kullanıcıları üretilir; yönetici kimliği cluster'da kalır.
   - **Passthrough:** Yönetici kimliği bileşenlere aynen verilir.
   - **Manual + STS:** Bileşen başına IAM rolü, kısa ömürlü token, OIDC sağlayıcısı; cluster'da uzun ömürlü anahtar yoktur.

   STS'de `destroy cluster`, `ccoctl`'un oluşturduğu OIDC sağlayıcısını, S3 bucket'ını (ve varsa CloudFront dağıtımını) ve IAM rollerini **silmez**. Bunlar `ccoctl aws delete` ile silinir.
7. **Worker'ları installer mı oluşturur; `*.apps` kaydını kim yazar?** Worker'ları cluster içindeki Machine API, kurulum manifest'lerindeki `MachineSet`'lerden oluşturur. `*.apps` kaydını Ingress Operator, `DNSRecord` nesnesi (`default-wildcard`) üzerinden yazar. Router'ın yük dengeleyicisini cloud controller, `LoadBalancer` Service'i için açar.
8. **`destroy cluster` bitti; iş bitti mi?** Hayır. Sırasıyla şunlar yapılır:
   1. Yetim taraması (etiket, ad, Route 53).
   2. STS kullanıldıysa `ccoctl aws delete`.
   3. Public zone'da yalnızca `NS` ve `SOA` kaldığını doğrulamak; zone'u tutma veya silme kararı.
   4. IAM kalıntıları.
   5. Bölgede instance, EBS, EIP, NAT, LB ve bucket sayısının sıfır olduğunu kanıtlamak.
   6. Kurulum anahtarını kapatmak.
   7. Ertesi gün faturaya bakmak.
9. **Private cluster neden mevcut VPC ister; installer nereden çalışır?** Private cluster'da public subnet, public yük dengeleyici ve public zone yoktur. Installer yalnızca private subnet'lerden oluşan bir ağı kendisi tasarlamaz; kurumun ağ ekibinin hazırladığı (çıkış yolu, rotalar, kurumsal bağlantı) mevcut VPC'yi kullanır (`private-clusters-about-aws.adoc`). Installer, VPC'ye erişebilen bir makineden çalıştırılır: bastion, VPN veya Direct Connect üzerinden kurum ağı. Cluster yine de AWS API'lerine erişmek için dışarı çıkabilmelidir.
10. **IPI, UPI ve ROSA arasında seçim:**
    - Ölçütler: altyapı sahipliği, ağ ve kimlik politikası, işletim ekibinin kapasitesi, faturalama modeli, özelleştirme ihtiyacı.
    - **IPI:** Hızlı ve standart. Varsa mevcut VPC'ye kurulur, gerekirse private veya STS ile birleştirilir.
    - **UPI (CloudFormation):** Altyapı kurumun süreçleriyle kurulmak zorundaysa veya installer'ın oluşturamadığı bir düzen gerekiyorsa. CSR onayı, bootstrap'ın silinmesi ve registry depolaması sizin işinizdir.
    - **ROSA:** İşletim yükü devredilmek isteniyorsa ve fatura AWS'den gelecekse.

---

## 4. LAB-17-01 — Challenge

### Challenge 1 — Etiket eksikliğini kapatma planı

Önce komutun başvurusunu okuyun:

```bash
gcloud compute instances add-labels --help
```

Komut (yalnızca yazılır; çalıştırmak bir değişikliktir ve sahibin onayını ister):

```bash
gcloud compute instances add-labels "$VM_NAME" --zone="$ZONE" \
  --labels=course=openshift-m17,owner=<SAHIP>,expires=2026-12-31
```

**Açıklama:**

- `add-labels`: Var olan etiketlere yenilerini ekler; olanları silmez.
- `--labels=anahtar=değer,…`: Virgülle ayrılmış etiket listesi. Google Cloud etiketlerinde anahtar ve değer küçük harf, rakam, `-` ve `_` içerebilir; tarih `2026-12-31` biçiminde yazılabilir. Etiket kuralları belgeden doğrulanmalıdır.

**Etiketin göründüğü yerler:** Cloud Billing raporlarında label'a göre süzme ve gruplama yapılabilir; faturalandırma verisini BigQuery'ye dışa aktarıyorsanız (billing export) her satırda `labels` alanı bulunur. Etiket eklendiği andan sonraki kullanım kayıtlarına yansır, geçmişe dönük işlenmez (doğrulanmalı).

**AWS karşılığı:** `userTags` ve `propagateUserTags`. AWS'de etiketin faturada görünmesi için **maliyet ayırma etiketi** (cost allocation tag) olarak etkinleştirilmesi gerekir (Billing konsolu; doğrulanmalı).

### Challenge 2 — On soruluk AWS denetim listesi (model)

| # | Soru | Salt okunur kanıt (komut) |
|---|---|---|
| 1 | Kök kullanıcının MFA'sı açık mı, erişim anahtarı yok mu? | `aws iam get-account-summary --query 'SummaryMap.[AccountMFAEnabled,AccountAccessKeysPresent]'` (`1` ve `0` beklenir; doğrulanmalı) |
| 2 | Kurulum hangi kimlikle yapılacak? | `aws sts get-caller-identity --query Arn --output text` (sonu `user/ocp-installer`) |
| 3 | O kimliğin ilkeleri neler? | `aws iam list-attached-user-policies --user-name ocp-installer` |
| 4 | Konsol erişimi olan kimlik kaç tane, MFA'ları var mı? | `aws iam generate-credential-report` + `aws iam get-credential-report` (rapor CSV'sinde `password_enabled`, `mfa_active`; doğrulanmalı) |
| 5 | Kullanılmayan veya eski erişim anahtarı var mı? | `aws iam list-access-keys --user-name <ad>` + `aws iam get-access-key-last-used --access-key-id <id>` (anahtar kimliğini rapora yazmayın) |
| 6 | Bölgede ne kadar vCPU ve EIP kotası var? | `aws service-quotas get-service-quota --service-code ec2 --quota-code L-1216C47A` ve `L-0263D0A3`; toplu hali `aws-preflight.sh` |
| 7 | Hesapta hâlâ çalışan veya etiketsiz kaynak var mı? | `aws resourcegroupstaggingapi get-resources --tag-filters Key=course,Values=openshift-m17` (`ENV-10 (AWS IPI)` Faz H.4); LAB-17-08 Adım 8'deki `count` sorguları |
| 8 | Bütçe uyarısı var mı? | `aws budgets describe-budgets --account-id <HESAP_KIMLIGI>` (çıktıda hesap kimliği maskelenir; doğrulanmalı) |
| 9 | Alan adı Route 53'e devredilmiş mi? | `aws route53 list-hosted-zones-by-name --dns-name <alan>`; `dig +short NS <alan>`; `dig +trace NS <alan>` |
| 10 | Dışarıya açık güvenlik kuralı var mı? | `aws ec2 describe-security-groups --filters Name=ip-permission.cidr,Values=0.0.0.0/0 --query 'SecurityGroups[].[GroupId,GroupName]'` (doğrulanmalı) |

---

## 5. LAB-17-02 — Challenge

### Challenge 1 — Yetkiyi kanıtlayın

```bash
ARN=$(aws sts get-caller-identity --query Arn --output text)
aws iam simulate-principal-policy --policy-source-arn "$ARN" \
  --action-names ec2:RunInstances route53:ChangeResourceRecordSets iam:CreateUser tag:GetResources \
  --query 'EvaluationResults[].[EvalActionName,EvalDecision]' --output table
```

**Açıklama:**

- `simulate-principal-policy`: IAM ilke simülatörü. Gerçekte hiçbir işlem yapmaz; "bu kimlik bu eylemi yapabilir mi?" sorusunu ilkelere bakarak yanıtlar.
- `--policy-source-arn`: Sorgulanan kimliğin ARN'si.
- `--action-names`: Denenecek eylemler.

**Beklenen** (`AdministratorAccess` bağlıysa): Dört satırın hepsi `allowed`. Simülatörün AWS Organizations SCP'lerini hesaba katıp katmadığı doğrulanmalıdır. Kurumsal hesapta SCP yüzünden gerçek çağrı reddedilebilir.

**`iam:CreateUser` neden gerekli?** Mint kipinde CCO her `CredentialsRequest` için ayrı bir IAM kullanıcısı oluşturur, ona yalnızca gereken izinleri içeren bir ilke yazar ve bir erişim anahtarı üretip ilgili bileşenin secret'ına koyar. Bu yüzden kurulum kimliğinin `iam:CreateUser`, `iam:PutUserPolicy`, `iam:CreateAccessKey` ve `iam:TagUser` gibi izinlere ihtiyacı vardır. Bu, Kart 3'teki (LAB-17-09) installer izin kontrolünün de kullandığı yöntemdir: installer izinleri kaynak oluşturarak değil, simülatörle denetler.

### Challenge 2 — SCP ile bölge kısıtı ve `us-east-1`

Belge, imha için kurulum kullanıcısının `us-east-1` bölgesinde `tag:GetResources` iznine ihtiyaç duyduğunu söyler, çünkü installer küresel hizmetler için bu bölgede işlem yapar. SCP `eu-central-1` dışındaki bütün bölgeleri tam olarak reddederse iki şey olabilir:

- `destroy cluster` küresel kaynakları (IAM, Route 53 kayıtları gibi) etiketle bulamaz. Sonuç ya hata ve tekrar denemedir ya da imha "bitti" der ama küresel kalıntılar kalır.
- Kurulumun kendisi de küresel hizmet çağrılarında reddedilebilir. 5.0'da etkileşimli `create install-config` bölge listesini `ec2.us-east-1` üzerinden alır (README 5.7).

**Kurum bulut ekibine anlatım:** "Küresel hizmetlerin (IAM, Route 53, Organizations, STS'nin küresel uç noktası) API'leri `us-east-1` üzerinden çağrılır. Bölge kısıtı SCP'leri bu yüzden genellikle küresel hizmetleri `NotAction` ile muaf tutar. OpenShift imhası için en az `tag:GetResources` eyleminin `us-east-1`'de serbest olması gerekir. Muafiyet listesi kurumun SCP standardına eklenmeli ve imha bir test hesabında denenmelidir." Muafiyet listesinin tam içeriği kurumun SCP'sine bağlıdır ve doğrulanmalıdır.

---

## 6. LAB-17-03 — Challenge

### Challenge 1 — Kendi `TXT` kaydınız

```bash
source ~/ocp-install/aws-session.env
ZONE_ID=$(aws route53 list-hosted-zones-by-name --dns-name "$BASE_DOMAIN" --max-items 1 \
  --query 'HostedZones[0].Id' --output text)
cat > ~/m17/txt-upsert.json <<EOF
{
  "Comment": "M17 test record",
  "Changes": [{
    "Action": "UPSERT",
    "ResourceRecordSet": {
      "Name": "m17-test.${BASE_DOMAIN}",
      "Type": "TXT",
      "TTL": 60,
      "ResourceRecords": [{ "Value": "\"m17-lab\"" }]
    }
  }]
}
EOF
CHANGE_ID=$(aws route53 change-resource-record-sets --hosted-zone-id "$ZONE_ID" \
  --change-batch file://$HOME/m17/txt-upsert.json --query 'ChangeInfo.Id' --output text)
aws route53 get-change --id "$CHANGE_ID" --query 'ChangeInfo.Status' --output text
dig +short TXT "m17-test.${BASE_DOMAIN}" @1.1.1.1
```

**Açıklama:**

- `<<EOF` (tırnaksız): `${BASE_DOMAIN}` kabuk tarafından doldurulur.
- `"Value": "\"m17-lab\""`: `TXT` değerleri Route 53'te çift tırnak içinde verilir. JSON içinde tırnak `\"` olarak kaçırılır.
- `UPSERT`: Kayıt yoksa oluşturur, varsa günceller.
- `get-change`: Değişikliğin durumunu gösterir. Önce `PENDING`, Route 53 ad sunucularına yayılınca `INSYNC` beklenir.
- `dig … @1.1.1.1`: Genel bir çözücüden okur. Delegasyon doğruysa `"m17-lab"` döner.

Silme: Aynı dosyayı `"Action": "DELETE"` ile kopyalayın. Değer ve TTL ekleme anındakiyle **aynı** olmalıdır. Sonra aynı komutla çalıştırın ve `dig` ile kaydın gittiğini doğrulayın. Kayıt ücreti ayrıca yoktur, ama zone ve sorgular ücretlidir (tutar yazılmaz).

### Challenge 2 — Neden ayrılmış zone?

1. **Kayıt çakışması ve imhada silinme:** Installer şirket zone'una `api.<cluster>.example.com`, Ingress Operator `*.apps.<cluster>.example.com` yazar. İmhada installer cluster'ın alan adına ait kayıtları siler. Ad çakışması veya yanlış `metadata.name` / `baseDomain`, üretimdeki bir kaydın üzerine yazılmasına veya silinmesine yol açabilir. Installer, cluster alan adında kayıt bulursa kurulumu durdurur (LAB-17-09 Kart 4). Bu, şirket zone'unda gereksiz bir kilitlenme demektir.
2. **Yetki alanı (blast radius):**
   - Kurulum kimliği ve mint kipinde Ingress bileşeninin IAM kullanıcısı, zone'a kayıt yazma iznine sahip olur.
   - Bu izin şirketin ana zone'unu da kapsar.
   - Cluster içindeki bir hata veya sızıntı şirketin web ve e-posta kayıtlarını etkileyebilir.
3. **Yaşam döngüsü ve hesap sınırı:** Zone kurulum hesabında olmalıdır. Şirket zone'u genellikle başka bir hesapta ve başka bir değişiklik yönetimi sürecindedir. Kısa ömürlü kurs veya geliştirme cluster'larının sık kurulup silinmesi, üretim DNS'inin denetim kaydını kirletir. Alt alan adı devri, cluster'ın yaşam döngüsünü ana alan adından ayırır.

---

## 7. LAB-17-04 — Challenge

### Challenge 1 — `us-east-1`, 6 AZ, 6 × `m6i.2xlarge` worker

| Kalem | Hesap | Sonuç |
|---|---|---|
| Bootstrap | 1 × `m6i.xlarge` (4 vCPU) | 4 |
| Control plane | 3 × `m6i.xlarge` (4 vCPU) | 12 |
| Worker | 6 × `m6i.2xlarge` (8 vCPU) | 48 |
| **Kurulum anı vCPU** (L-1216C47A, standart aileler) | | **64** |
| NAT gateway | AZ başına 1 | 6 |
| **EIP** (L-0263D0A3) | NAT başına 1 | **6**; varsayılan bölge başına 5 → **artış gerekir** |
| VPC | 1 | Varsayılan 5 içinde |

Control plane tipi müşteri tarafından verilmediği için kursun varsayılanı (`m6i.xlarge`) alındı. Öğrenci başka bir varsayım yaparsa bunu yazmalıdır.

**Belgenin `us-east-1` notu:** `installation-aws-limits.adoc`, "`us-east-1` bölgesini kullanmak için hesabınızın EIP sınırını artırmanız gerekir" der ve beşten fazla AZ'li bölgeler için aynı uyarıyı verir. Aynı belge `us-east-1`'in altı AZ'si olduğunu ve böyle bir cluster'ın 27 ENI kullandığını örnek verir. vCPU artışının gerekip gerekmediği hesabın mevcut kotasına bağlıdır. Yeni hesaplarda düşük olabilir; `aws-preflight.sh --compute-type m6i.2xlarge --compute-replicas 6` ile kontrol edilir.

### Challenge 2 — Unutulmuş hafta sonu

Makineleri durdurulmuş ama imha edilmemiş bir `aws-default` cluster'ı, `cost-worksheet.md` satırlarına göre şunlardan ücret doğurur:

| Satır | Kaynak | Hafta sonu ücretlenir mi? |
|---|---|---|
| 1, 2 | EC2 control plane, worker | Hayır (durdurulmuş instance için instance ücreti yok) |
| 3 | Bootstrap | Yok (kurulumda silindi) |
| 4 | EBS kök diskleri (6 × 120 GiB `gp3`) ve varsa PVC birimleri | **Evet** |
| 5 | NAT gateway'ler (AZ başına) | **Evet** |
| 6 | Public IPv4 (NAT EIP'leri, yük dengeleyici adresleri) | **Evet** |
| 7 | 2 NLB | **Evet** |
| 8 | Router CLB | **Evet** |
| 9 | Public zone | **Evet** (aylık; cluster silinse de) |
| 10 | Private zone | **Evet** |
| 11 | S3 (registry) | **Evet** (depolanan veri) |
| 12 | Veri aktarımı | Çok az (trafik yok) |
| 13 | `crc-host` | Ayrı fatura; VM durdurulduysa yalnızca diski |

**Cluster'a etkisi (README 5.12):** Makineleri rastgele durdurmak cluster'ı bozabilir. Uzun duruşta sertifika döngüsü kaçar ve açılışta CSR'lar onay bekleyebilir. Belgelenmiş hazırda bekletme prosedürü kurulumdan en az 24 saat sonra uygulanabilir ve etcd yedeği ister.

---

## 8. LAB-17-05 — Challenge

### Challenge 1 — `CredentialsRequest`'leri çıkarın

```bash
RELEASE_IMAGE=$(openshift-install version | awk '/release image/ {print $3}')
mkdir -p ~/m17/lab-17-05/credreqs
oc adm release extract --from="$RELEASE_IMAGE" \
  --credentials-requests --included \
  --install-config=<ALISTIRMA_YEDEGI>/install-config.yaml \
  --to=$HOME/m17/lab-17-05/credreqs
ls ~/m17/lab-17-05/credreqs
```

**Açıklama:**

- `--credentials-requests`: Release image'dan yalnızca `CredentialsRequest` manifest'lerini çıkarır.
- `--included`: Yalnızca bu `install-config`'in gerektirdiği manifest'leri alır.
- `--install-config`: Platform ve özellik seçimleri bu dosyadan okunur.
- `--to`: Çıkış dizini.

Komutun biçimi `cco-ccoctl-creating-at-once.adoc` ile aynıdır. Pull secret gerekip gerekmediği (`-a` / `--registry-config`) doğrulanmalıdır.

**Beklenen dosyalar ve izin aileleri (örnek; dosya adları ve tam liste doğrulanmalı):**

| `CredentialsRequest` (bileşen) | Başlıca izin aileleri |
|---|---|
| Machine API (`openshift-machine-api-aws`) | `ec2:` (RunInstances, TerminateInstances, Describe*), `elasticloadbalancing:` (hedef kaydı), `iam:PassRole`, `kms:` (şifreli disk) |
| Image registry (`openshift-image-registry`) | `s3:` (bucket oluşturma, nesne yazma, şifreleme, etiketleme) |
| Ingress (`openshift-ingress`) | `route53:` (ChangeResourceRecordSets, ListHostedZones), `elasticloadbalancing:DescribeLoadBalancers`, `tag:GetResources` |
| EBS CSI sürücüsü (`aws-ebs-csi-driver-operator`) | `ec2:` (CreateVolume, AttachVolume, DeleteVolume, CreateSnapshot), `kms:` |
| CCO salt okunur (`cloud-credential-operator-iam-ro`) | `iam:Get*`, `iam:List*`, `iam:SimulatePrincipalPolicy` |
| Cloud network config (`openshift-cloud-network-config-controller-aws`) | `ec2:` (ağ arabirimi, ikincil IP atama) |

**Mint kipinde:** CCO her istek için bir IAM kullanıcısı, istekteki izinleri içeren bir satır içi (inline) ilke ve bir erişim anahtarı üretir. Anahtarı isteğin `secretRef` alanındaki namespace ve ada secret olarak yazar.

**STS kipinde:** `ccoctl aws create-all` (veya `create-iam-roles`) her istek için bir IAM rolü oluşturur. Rolün güven ilkesi (trust policy) cluster'ın OIDC sağlayıcısına ve ilgili service account'a bağlıdır. Secret'a anahtar değil, `role_arn` ve `web_identity_token_file` yazılır.

### Challenge 2 — İki AZ'li, `m6i.large` worker'lı varyant

**Değişiklikler (alıştırma dizininde):** `controlPlane.platform.aws.zones` ve `compute[0].platform.aws.zones` alanlarına iki AZ yazılır (ör. `eu-central-1a`, `eu-central-1b`). Worker tipi `m6i.large` olur, `replicas: 3` kalır.

**Kota:** bootstrap 4 + control plane 3 × 4 + worker 3 × 2 = **22 vCPU**. 2 NAT, **2 EIP**.

**`create manifests` sonrası:**

- İki worker `MachineSet` dosyası oluşur: `openshift/99_openshift-cluster-api_worker-machineset-0.yaml` ve `-1.yaml`. Replica dağılımı 2 + 1 olur (dağıtım sırası doğrulanmalı).
- Control plane makineleri de iki AZ'ye dağılır: bir AZ'de iki, diğerinde bir control plane bulunur.

**Neden kursun resmî dosyaları arasında değil:** İki control plane'i taşıyan AZ kaybedilirse üç etcd üyesinden ikisi gider. Çoğunluk (quorum) kaybolur ve cluster API'si durur. İki AZ, üç AZ'nin verdiği "bir AZ kaybına dayanır" güvencesini vermez, ama tek AZ'ye göre daha fazla NAT ve EIP maliyeti getirir. Belge en az üç AZ'li bölge önerir. Kurs bu yüzden ya gerçek HA'yı (`aws-default`, üç AZ) ya da bilinçli bir maliyet tercihini (`aws-small`, tek AZ) seçer; arada yanıltıcı bir HA görüntüsü bırakmaz.

---

## 9. LAB-17-06 — Challenge

### Challenge 1 — Zaman çizelgesi

Aşama satırlarını zamanlarıyla, parola satırına dokunmadan çıkarın:

```bash
source ~/ocp-install/aws-session.env
grep -E 'local control plane|Waiting up to|API .* up|Destroying the bootstrap|completed progressing|Install complete' \
  "$INSTALL_DIR/.openshift_install.log" | grep -v -i password \
  | sed -E 's/^time="([^"]+)".*msg="([^"]{0,80}).*/\1  \2/'
cat ~/ocp-install/aws-timeline.txt
```

**Açıklama:**

- İlk `grep`: LAB-17-06 Adım 5 tablosundaki aşama iletilerini seçer.
- `grep -v -i password`: Parola geçen satırı (olursa) güvenlik için ayrıca atar.
- `sed -E …`: Log satırının `time="…"` alanını ve iletinin ilk 80 karakterini bırakır. Log biçimi `time="<zaman>" level=info msg="<ileti>"` olarak varsayılmıştır (doğrulanmalı).

**Model yanıt:** Her aşamanın süresi bir sonraki aşamanın başlangıcından çıkarılarak bulunur: 3→5, 5→6, 6→7, 7→8, 8→9. Kursun kendi ölçümü henüz yoktur, sonuç öğrencinin verisidir. Tartışma ipucu: zaman aşımı en uzun olan aşamalar 5 (bootstrap, 45 dk) ve 7 (cluster'ın başlatılması, 40 dk). Belgedeki `36m22s` yalnızca bir örnek çıktıdır. Fark ağdan (image çekme, NAT), bölgeden ve instance tipinden gelebilir. İyi bir yanıt ölçümü `field-notes.md`'nin zaman çizelgesi tablosuna da yazar.

### Challenge 2 — Kaynak ↔ etiket

Komut LAB-17-07 Challenge 2 ile aynıdır: `get-resources` + `awk -F:` ile hizmet:tür sayımı.

**Uyuşmayan kalemlerin olası nedenleri (doğrulanmalı):**

- **Küresel hizmetler:** Route 53 zone'ları ve kayıtları, IAM rolleri, instance profile'ları ve mint kullanıcıları bölgesel Tagging API çıktısında görünmeyebilir. Adım 7 de onları saymaz (Adım 7 notu).
- **Etiket türü farkı:** Adım 7, NAT ve ENI'leri VPC kimliğiyle süzer, etiketle değil. Etiket taraması ise ENI, hedef grubu (target group), route table, güvenlik grubu, subnet ve VPC endpoint gibi Adım 7'de sayılmayan türleri de getirir.
- **Zamanlama:** Silinmiş bootstrap instance'ı ve diski kısa bir süre Tagging API'de görünmeye devam edebilir. Bu yüzden instance sayısı Adım 7'den fazla çıkabilir.
- **Cluster'ın sonradan açtıkları:** Router CLB'si, registry bucket'ı ve PVC birimleri `propagateUserTags` ve cluster etiketiyle gelir. Kurulumun hemen ardından henüz oluşmamış olabilirler.

## 10. LAB-17-07 — Ek A, düşünce deneyi ve challenge

### Ek A — model eşleme

| AWS kaynağı | Oluşturan bileşen | Cluster'daki karşılığı | Silinirse ne olur? (çalıştırılmaz; belge/kaynak koddan çıkarım, doğrulanmalı) |
|---|---|---|---|
| VPC, subnet'ler, NAT gateway, internet gateway | Installer (iş istasyonundaki yerel Cluster API ortamı) | Doğrudan nesne yok. `infrastructure cluster` (`infraID`) ve `MachineSet` `providerSpec`'teki subnet filtresi | Node'lar çıkışı (NAT) veya ağı kaybeder; image çekme ve yeni makine açma bozulur. Cluster içinde bunları yeniden oluşturan bir denetleyici yoktur |
| EC2 instance — control plane | Installer; kurulumdan sonra `ControlPlaneMachineSet` tarafından yönetilir | `ControlPlaneMachineSet cluster`, `Machine` `…-master-N`, `Node` | `Machine` `Failed` olur. etcd bir üye kaybeder; çoğunluk 2/3 ile korunur. Yerine yeni makine gelmesi CPMS durumuna bağlıdır |
| EC2 instance — worker | Machine API (`MachineSet`) | `MachineSet` `<infraID>-worker-<AZ>`, `Machine`, `Node` | `Machine` `Failed` olur (aşağıdaki düşünce deneyi 1) |
| EBS kök diskleri | Instance'ı oluşturan bileşen (blok aygıt eşlemesiyle): CP için installer, worker için Machine API | `providerSpec.blockDevices` | Bağlı kök disk silinemez; önce instance gider |
| NLB `<infraID>-ext` / `-int` | Installer | `infrastructure cluster` → `status.apiServerURL` / `apiServerInternalURI` | `-ext`: dışarıdan API erişimi kesilir. `-int`: kubelet'ler ve yeni makineler `api-int`'e (6443, 22623) ulaşamaz; cluster bozulur. Yeniden oluşturan yok |
| Classic LB (router) | Cloud controller manager, Ingress Operator'ın oluşturduğu `LoadBalancer` Service için | `Service router-default` (`openshift-ingress`) | Service denetleyicisi yük dengeleyiciyi yeniden oluşturmaya çalışır, `*.apps` kaydının hedefi güncellenmelidir (doğrulanmalı) |
| Route 53 private zone | Installer | `dns.config.openshift.io cluster` → `spec.privateZone` | VPC içinde `api-int` ve `*.apps` çözülemez; cluster bozulur |
| Public zone'daki `api` kaydı | Installer | `dns.config` → `spec.publicZone`; `infrastructure` → `apiServerURL` | Dışarıdan `api` adı çözülmez. Yeniden yazan yok |
| Public zone'daki `\052.apps` kaydı | Ingress Operator | `DNSRecord default-wildcard` (`openshift-ingress-operator`) | Operator kaydı uzlaştırma (reconcile) döngüsünde yeniden yazar (doğrulanmalı; düşünce deneyi 3) |
| S3 bucket'ı (image registry) | Image Registry Operator | `configs.imageregistry.operator.openshift.io cluster` → `spec.storage.s3` | Registry'deki image'lar kaybolur. Operator'ın bucket'ı yeniden oluşturup oluşturmadığı doğrulanmalı |
| IAM instance profile `<infraID>-worker-profile` | Installer | `MachineSet` `providerSpec.iamInstanceProfile` | Yeni worker'lar açılamaz (`Failed`); çalışanların durumu doğrulanmalı |
| **İyi yanıt için ek satırlar** | | | |
| Mint IAM kullanıcıları | CCO | `CredentialsRequest` nesneleri (`openshift-cloud-credential-operator`) | Bileşenler AWS'ye erişemez; CCO yeniden üretir (doğrulanmalı) |
| Güvenlik grupları (`<infraID>-node`, `-lb`, …) | Installer | `providerSpec.securityGroups` | Node trafiği kesilir |
| Yönetici kimliği secret'ı | Siz (installer, kurulum kimliğinden) | `kube-system/aws-creds` | Mint kipinde CCO yeni kimlik üretemez; güncellemelerde izin değişiklikleri sizin işiniz olur |

**providerSpec kutusu (beklenen):**

- `instanceType`: `m6i.xlarge` (`aws-default`) veya `m6i.large` (`aws-small`).
- AZ: `MachineSet` adındaki AZ.
- `ami.id`: `ami-<…>` (RHCOS AMI).
- subnet `tag:Name`: `<infraID>-subnet-private-<AZ>`.
- Kök disk: 120 GiB `gp3`.
- `iamInstanceProfile`: `<infraID>-worker-profile`.
- `credentialsSecret`: `aws-cloud-credentials`.

### Adım 8 — Düşünce deneyi (model yanıtlar)

1. **Worker instance'ı AWS konsolundan sonlandırılırsa:** Resmî belgeye göre `Machine` `Failed` aşamasına geçer ("örneğin bulut sağlayıcı makinenin instance'ını silerse", `machine-about-phases.adoc`). Yerine yenisinin kendiliğinden gelmesi bir `MachineHealthCheck`'e bağlıdır. MHC tanımlıysa ve `Failed` makineyi sağlıksız sayıyorsa onu siler, sonra `MachineSet` istenen sayıyı korumak için yeni bir `Machine` açar. MHC yoksa `Failed` makine listede kalır; `oc delete machine` ile siz silersiniz ve `MachineSet` yenisini açar. Varsayılan IPI kurulumunda worker'lar için MHC olup olmadığı `oc get machinehealthchecks.machine.openshift.io -n openshift-machine-api` ile görülür (doğrulanmalı).

   > **Not:** README 5.10'daki ipucu aynı ayrımı yapar: `Failed` makine replika sayılmaya devam eder; yeni makine yalnızca MHC varsa ya da `Failed` makine elle silinirse gelir. Öğrencilerin sık yaptığı hata "MachineSet her zaman yenisini açar" demektir.

2. **`${INFRA_ID}-ext` NLB'si silinirse:** NLB'yi installer oluşturdu ve cluster içinde onu uzlaştıran bir denetleyici yoktur. Public `api` kaydı artık var olmayan bir hedefi gösterir; dışarıdan `oc` ve Console'un API çağrıları kesilir. Cluster içi trafik `-int` üzerinden sürer. Kimse yeniden oluşturmaz. Elle yeniden kurmak (hedef grupları, dinleyiciler, kayıt) zordur ve imhada sahiplik sorunları doğurur (doğrulanmalı).
3. **Public zone'daki `*.apps` kaydı silinirse:** Kaydı Ingress Operator `DNSRecord default-wildcard` üzerinden yönetir. Operator'ın DNS denetleyicisi istenen durumu uzlaştırırken kaydı yeniden yazar. Arada dışarıdan Route'lar (Console dahil) çözülmez. Yeniden yazma süresi doğrulanmalıdır.
4. **`oc delete machine` ile worker `Machine`'i silinirse:**
   - `Machine` `Deleting` aşamasına geçer.
   - Denetleyici node'u boşaltır (drain) ve EC2 instance'ını sonlandırır.
   - `Node` nesnesi kaldırılır.
   - `MachineSet` istenen sayının altına düştüğünü görür ve yeni bir `Machine` açar. Yeni makinenin adı ve IP'si farklıdır.
   - Kısa bir süre iki instance birden ücretlenir. Kalıcı küçültme isteniyorsa `replicas` azaltılır.

### Challenge 1 — Sıfır replica'lı infra `MachineSet`'i

> **Not — Önce elle:** Öğrenciler dışa aktardıkları `MachineSet` JSON'unu önce **elle** düzenlemeli (hangi alanın neden silindiğini ve hangi etiketin neden değiştiğini kendileri bulmalı). Kursun başvuru betiği [`labs/files/lab-17-07/machineset-to-infra.py`](../labs/files/lab-17-07/machineset-to-infra.py) karşılaştırma içindir; elle denemeden betiği vermeyin. Betiğin yaptığı değişikliklerin listesi `labs/files/lab-17-07/README.md` içindedir.

Model çözüm (başvuru betiğiyle):

```bash
source ~/ocp-install/aws-session.env
export KUBECONFIG="$INSTALL_DIR/auth/kubeconfig"
mkdir -p ~/m17
INFRA_ID=$(oc get infrastructure cluster -o jsonpath='{.status.infrastructureName}')
MS=$(oc get machinesets.machine.openshift.io -n openshift-machine-api -o jsonpath='{.items[0].metadata.name}')
AZ=${MS##*-worker-}
NEW="${INFRA_ID}-infra-${AZ}"
oc get machinesets.machine.openshift.io "$MS" -n openshift-machine-api -o json > ~/m17/ms-orig.json
python3 "$REPO_DIR/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-07/machineset-to-infra.py" \
  "$NEW" ~/m17/ms-orig.json > ~/m17/ms-infra.json
diff <(python3 -m json.tool ~/m17/ms-orig.json) <(python3 -m json.tool ~/m17/ms-infra.json)
oc apply --dry-run=server -f ~/m17/ms-infra.json
oc create -f ~/m17/ms-infra.json
oc get machinesets.machine.openshift.io -n openshift-machine-api
oc delete machinesets.machine.openshift.io "$NEW" -n openshift-machine-api
rm -f ~/m17/ms-orig.json ~/m17/ms-infra.json
```

**Açıklama:**

- `${MS##*-worker-}`: Kabuk dizgi işlemi; adın `-worker-`'dan sonraki kısmını (AZ) alır.
- `machineset-to-infra.py NEW INPUT`: JSON'u dönüştürüp standart çıktıya yazar; cluster'a bağlanmaz. Öğrencinin elle düzenlediği dosya varsa onu `~/m17/ms-infra.json` yerine kullanın ve betiğin çıktısıyla `diff` edin.
- `diff <(…) <(…)`: İki JSON'u aynı biçime getirip farkları gösterir: ad, `replicas`, silinen sunucu alanları, seçici ve rol etiketleri. Öğrencinin elle bulduğu farklar bu listeyle eşleşmelidir.
- Silinen alanlar: `status` ve sunucunun atadığı meta veriler (`uid`, `resourceVersion`, `creationTimestamp`, `generation`, `managedFields`, `annotations`). Bunlar kalırsa `create` reddedilir veya çakışır.
- `--dry-run=server`: Nesne API sunucusunda doğrulanır ama kaydedilmez.

**Sıfır replica neden AWS kaynağı oluşturmaz?** AWS'de instance'ı `Machine` nesnesi doğurur. `replicas: 0` olan bir `MachineSet` hiç `Machine` oluşturmaz; yalnızca bir şablondur.

**Seçici neden değişmeli?** `spec.selector.matchLabels` ve şablon etiketlerindeki `machine.openshift.io/cluster-api-machineset` değeri eski adı taşırsa, yeni `MachineSet` eski `MachineSet`'in makinelerini de kendi makineleri sayar. `replicas: 0` olduğu için onları **silmeye** kalkabilir. Bu, sıfır replica'nın "zararsız" olmadığı tek durumdur. Bu yüzden önce `--dry-run=server` ve dikkatli inceleme gerekir. `cluster-api-machine-role` ve `-type` etiketlerini `infra` yapmak, resmî belgedeki infra `MachineSet` örneğinin kuralıdır (doğrulanmalı).

### Challenge 2 — Etiket envanteri

```bash
aws resourcegroupstaggingapi get-resources --region "$AWS_REGION" \
  --tag-filters "Key=kubernetes.io/cluster/${INFRA_ID},Values=owned" \
  --query 'ResourceTagMappingList[].ResourceARN' --output text \
  | tr '\t' '\n' \
  | awk -F: '{split($6,a,"/"); t=($3=="s3")?"bucket":a[1]; print $3":"t}' \
  | sort | uniq -c | sort -rn
```

**Açıklama:**

- `tr '\t' '\n'`: Metin çıktısındaki sekmeleri satıra çevirir.
- `awk -F:`: ARN'yi `:` ile böler. Üçüncü alan hizmet adı, altıncı alan kaynak türü/kimliğidir. S3 ARN'lerinde tür yerine bucket adı geldiği için `bucket` yazılır. Hesap kimliği (beşinci alan) çıktıya yazılmaz.
- `uniq -c`: Türlere göre sayar.

**Beklenen türler (doğrulanmalı):** `ec2:instance`, `ec2:volume`, `ec2:network-interface`, `ec2:security-group`, `ec2:subnet`, `ec2:vpc`, `ec2:route-table`, `ec2:natgateway`, `ec2:elastic-ip`, `ec2:internet-gateway`, `ec2:vpc-endpoint`, `elasticloadbalancing:loadbalancer`, `elasticloadbalancing:targetgroup`, `s3:bucket`.

**Öğrencilerin çoğunlukla düşünmediği türler:** Ağ arabirimleri (ENI), hedef grupları (target group), route table'lar, VPC endpoint ve DHCP seçenekleri. IAM kaynakları ve Route 53 zone'ları bölgesel Tagging API çıktısında görünmeyebilir. Bu yüzden orphan scan onları ayrıca ad ve zone sorgusuyla arar (doğrulanmalı).

### Challenge 3 — OpenShift Local ile karşılaştırma

**Beklenen:** `oc get machinesets.machine.openshift.io -A` → `No resources found`. `platformStatus.type` → `None`.

**İki cümle:** OpenShift Local'ın platformu `None`'dır; bulut sağlayıcısı olmadığı için Machine API'nin makine açabileceği bir API ve `MachineSet` yoktur. Tek node'lu, önceden kurulmuş bir görüntü olduğundan "bir makine ekle" kavramı orada anlamsızdır (M16 5.8).

### Challenge 4 — Otomatik ölçekleme okuması

Model (üç cümle): `ClusterAutoscaler` (`autoscaling.openshift.io/v1`), bekleyen (Pending) Pod'lar oldukça `MachineAutoscaler`'ın (`autoscaling.openshift.io/v1beta1`) bağlı olduğu `MachineSet`'leri büyütür. Her yeni makine yeni bir EC2 instance'ı ve EBS diski olduğundan fatura, sizin değil iş yükünün davranışına bağlı hale gelir. Bu da öngörüyü zorlaştırır. `MachineAutoscaler`'daki `maxReplicas` her `MachineSet` için, `ClusterAutoscaler`'daki `resourceLimits` (toplam node, çekirdek, bellek) ise cluster geneli için bir üst sınır koyar. Bu sınırlar onaylı bütçeye göre yazılır; bütçe uyarısı yalnızca haber verir.

---

## 11. LAB-17-08 — Challenge

### Challenge 1 — Kurulum dizini silinmiş

**`infraID`'yi bulma (salt okunur):**

```bash
aws resourcegroupstaggingapi get-resources --region "$AWS_REGION" \
  --tag-filters "Key=owner,Values=$OWNER_TAG" \
  --query 'ResourceTagMappingList[].Tags[?starts_with(Key, `kubernetes.io/cluster/`)].Key' --output text \
  | tr '\t' '\n' | sort -u
aws ec2 describe-instances --region "$AWS_REGION" \
  --filters "Name=tag:owner,Values=$OWNER_TAG" \
  --query 'Reservations[].Instances[].Tags[?Key==`Name`].Value' --output text
```

**Açıklama:** İlk komut, `owner` etiketli kaynaklardaki `kubernetes.io/cluster/<infraID>` anahtarını çıkarır. İkincisi instance adlarını (`<infraID>-master-0`) gösterir. Public zone'daki `api` kaydının alias hedefi de `<infraID>-ext-…elb…` biçimindeki NLB adını içerir. `clusterID` ise `openshiftClusterID` etiketinin değeridir.

**Tarama:**

```bash
"$REPO_DIR/scripts/m17/aws-orphan-scan.sh" --infra-id <INFRA_ID> --region "$AWS_REGION" \
  --base-domain "$BASE_DOMAIN" --user-tag "owner=$OWNER_TAG"
```

**İki yol:**

- **(a) Önerilen, doğrulanmalı:** `infraID`, `clusterID`, `clusterName`, bölge ve `clusterDomain` ile `metadata.json`'ı yeniden oluşturmak ve aynı sürüm `openshift-install destroy cluster` çalıştırmak. Installer'ın imha bileşeni yalnızca `metadata.json`'ı okur ve kaynakları etiketle bulur. Bu yol sahibin provasında denenmeden sınıfta "kesin çözüm" diye sunulmaz.
- **(b) Elle silme:** Bağımlılık sırasıyla silinir:
  1. EC2 instance'ları (master, worker; bootstrap kaldıysa o da).
  2. Yük dengeleyiciler (2 NLB, router CLB) ve hedef grupları.
  3. NAT gateway'ler; `deleted` olmalarını bekleyin.
  4. Elastic IP'leri serbest bırakma.
  5. VPC endpoint.
  6. Internet gateway'i ayırma ve silme.
  7. Subnet'ler, route table'lar, güvenlik grupları (birbirine referanslar önce temizlenir).
  8. VPC.
  9. Kalan EBS birimleri.
  10. Public zone'daki `api` ve `*.apps` kayıtları.
  11. Private zone (önce kayıtları, sonra zone).
  12. S3 bucket'ları (önce boşaltılır).
  13. IAM: rolleri instance profile'lardan çıkarma, rol ilkelerini ayırma, rolleri ve profilleri silme; mint kullanıcılarının anahtarlarını ve ilkelerini silip kullanıcıları silme.

  Her silmeden önce etiketle sahiplik doğrulanır. Taramayı temiz çıkana kadar tekrarlayın.

### Challenge 2 — Betik IAM kullanıcılarını nasıl yakalıyor?

Arka plan (iki ad biçimi):

- **Mint kullanıcı adının biçimi:** `<infraID'nin ilk 20 karakteri>-<CredentialsRequest adı (en çok 37)>-<5 rastgele>` (CCO kaynak kodu, `pkg/aws/actuator/actuator.go`).
- **`infraID`'nin biçimi:** `<cluster adı (en çok 21 karakter)>-<5 rastgele>`, yani en çok 27 karakter (installer kaynak kodu; doğrulanmalı).

**(a) Tam `infraID` ile aramanın kör noktası ve betiğin iki yöntemi:** `infraID` 20 karakterden uzunsa mint kullanıcı adı tam `infraID` ile başlamaz (ad 20. karakterde kesilip tireyle devam eder), bu yüzden tam `infraID` öneki kullanıcıyı kaçırır. `<cluster adı>-` öneki de cluster adı tam 21 karakterse tutmaz; `--infra-id` ile (metadata olmadan) çalıştırmada ise hiç yoktur. Betiğin bugünkü sürümü ("4. IAM") bunu iki yolla kapatır:

1. **Ad öneki `${INFRA_ID:0:20}`:** Kullanıcı, rol ve instance profile adları `infraID`'nin ilk 20 karakteriyle (ve `metadata.json` varsa `<cluster adı>-` ile) karşılaştırılır. `infraID` 20 karakterden kısaysa bu, tam `infraID` ile aynıdır.
2. **Etiket kontrolü:** Her IAM kullanıcısının etiketleri `aws iam list-user-tags` ile okunur; `kubernetes.io/cluster/<infraID>=owned` veya (`clusterID` biliniyorsa: `metadata.json` ya da `--cluster-id`) `openshiftClusterID=<clusterID>` taşıyan kullanıcı ad kuralından bağımsız olarak listelenir. CCO mint kullanıcılarını bu etiketlerle işaretler (CCO kaynak kodu).

**(b) Önek aramasının yanlış pozitifi:** Aynı hesapta adları ilk 20 karakterde aynı olan iki cluster varsa (ör. `egitim-sinif-a-2026-…` ve `egitim-sinif-a-2026-…b`), ad öneki **başka bir cluster'ın** kullanıcısını da eşleştirir. Etiket kontrolü bunu ayırt eder: etiket anahtarındaki tam `infraID` (veya `openshiftClusterID` değeri) yalnızca o cluster'a aittir. Kural: önekle bulunan bir kullanıcıyı silmeden önce etiketine bakın (LAB-17-08 Adım 7).

**(c) `--skip-iam-tags`:** Etiket kontrolü kullanıcı başına bir API çağrısı yapar; çok kullanıcılı bir hesapta yavaştır ve `iam:ListUserTags` izni ister. Seçenek bu çağrıları atlar ve yalnızca ad önekine güvenir; karşılığında (b)'deki ayrımı ve önek dışı adlı ama etiketli kullanıcıları yakalama yeteneğini feda eder. Kurs hesabında (az kullanıcı) kullanılmamalıdır.

Kursun kısa cluster adlarında (`ocp`) iki yöntem aynı sonucu verir; fark uzun adlı müşteri cluster'larında ortaya çıkar.

### Challenge 3 — Etiketsiz kalıntı (`addresses 1`)

**Nasıl olur?**

- Etiket taraması yalnızca **etiketli** kaynakları bulur. Adım 8'deki `count` ise bölgedeki **bütün** EIP'leri sayar.
- EIP elle ayrılmış olabilir (başka bir lab veya başka bir proje).
- Etiketsiz kalmış olabilir, çünkü cluster dışından eklenmiştir.
- Başka bir cluster'dan (başka bir `infraID`) kalmış olabilir.

**Karar:**

```bash
aws ec2 describe-addresses --region "$AWS_REGION" \
  --query 'Addresses[].[AllocationId,AssociationId,NetworkInterfaceId,Tags]' --output json
aws cloudtrail lookup-events --region "$AWS_REGION" \
  --lookup-attributes AttributeKey=EventName,AttributeValue=AllocateAddress \
  --query 'Events[].[EventTime,Username]' --output text
```

**Açıklama:** İlk komut EIP'nin bir yere bağlı olup olmadığını ve etiketlerini gösterir. Public IP'yi rapora yazmayın. İkincisi CloudTrail'de EIP'yi kimin, ne zaman ayırdığını gösterir (CloudTrail olay geçmişi 90 gündür; doğrulanmalı). Sahibi bu kurs değilse veya emin değilseniz **silmeyin**; hesap sahibine sorun. Boştaki EIP de ücretlenir; karar bilerek verilir.

### Challenge 4 — Maliyet yorumu

Toplam açık kalma süresi `destroy-end − start` farkıdır. Tahminle farkın olası nedenleri:

- Kurulum ve imha tahminden uzun sürdü.
- LAB-17-07'deki ölçekleme ek bir instance-saat getirdi.
- Gerçek public IPv4 adresi sayısı tahminden farklı (çalışma sayfası "adet gözlenecek" der).
- NAT'ın işlediği veri (image çekme) planlanmadı.
- Route 53 zone ücreti aylıktır, oturuma bölünmez.
- Budgets ve Cost Explorer verisi gecikmeli; ertesi gün de değişebilir.

Yorum süre ve kaynak adedi üzerinden yapılır, tutar yazılmaz.

---

## 12. LAB-17-09 — Kanıt kartları ve ek challenge

### Kart 1 — Kota

| Satır | Yanıt |
|---|---|
| 1. Aşama | **D**. Kanıt: `failed to generate asset "Platform Quota Check"`. Altyapıdan önceki doğrulama varlığı |
| 2. Kaynak / `metadata.json` | Kaynak oluşturulmadı. Kart bilgisine göre `metadata.json` yok. Emin olmak için `course` etiketli kaynak sorgusu boş olmalı (installer'ın `metadata.json`'ı hangi anda yazdığı doğrulanmalı) |
| 3. Kök neden | `L-1216C47A` = "Running On-Demand Standard (A, C, D, H, I, M, R, T, Z) instances" vCPU kotası. İletideki **24** = 3 × 4 (control plane `m6i.xlarge`) + 3 × 4 (worker `m6i.xlarge`). Installer'ın kota kontrolü (`pkg/asset/quota/aws/aws.go`) bootstrap'ı **saymaz**. Kurulum anındaki gerçek tepe ise bootstrap dahil **28**'dir (LAB-17-04). Kalan 16. **Öğretilecek fark:** Kalan kota 24–27 arasında olsaydı installer kontrolü geçerdi, ama bootstrap açılırken kurulum yine takılabilirdi. Bu yüzden artış talebinde en az 28 (pay bırakarak daha fazlası) istenir; kursun ön kontrol betiği bilerek 28'i arar |
| 4. Doğrulama | `aws service-quotas get-service-quota --service-code ec2 --quota-code L-1216C47A --region eu-central-1 --query 'Quota.Value'`; bölgede çalışan instance'lar: `aws ec2 describe-instances --filters Name=instance-state-name,Values=running` |
| 5. Düzeltme (üç yol) | (a) Service Quotas'tan artış talebi (en az 28); onay süresi AWS'ye bağlı. (b) Bölgede vCPU kullanan başka instance'lar varsa onları kapatmak veya kotası yeterli başka bir bölge seçmek. (c) Topolojiyi küçültmek. **Tuzak:** Küçük dosyayı installer 16 vCPU (3 × 4 + 2 × 2) sayar ve kontrol 16'ya **geçer**; ama gerçek tepe bootstrap dahil 20'dir ve bootstrap açılırken kota yetmez. Üç node'lu compact topoloji (`compute.replicas: 0`) installer'a 12, gerçekte 4 + 3 × 4 = 16 vCPU ister ve sığar; ama control plane'de iş yükü çalıştırdığı için ek abonelik gerektirir ve kursun dosyalarında yoktur |
| 6. Temizlik | `destroy` gerekmez; yine de etiket sorgusuyla kontrol. Kurulum dizinini silip yeni dizinle başlayın |
| 7. Önleme | `aws-preflight.sh` "6. Service Quotas" bölümü |

### Kart 2 — Private zone

| Satır | Yanıt |
|---|---|
| 1. Aşama | **D** (`Platform Provisioning Check`) |
| 2. Kaynak | Yok |
| 3. Kök neden | Zone **private** (`PrivateZone: True`). Installer `baseDomain` için **public** zone arar ("no public route53 zone found"). Delegasyon veya yayılma sorunu değildir |
| 4. Doğrulama | `aws route53 list-hosted-zones-by-name --dns-name aws.ornek-egitim.com.tr --query 'HostedZones[].[Name,Config.PrivateZone]'` |
| 5. Düzeltme | Aynı adla yeni bir **public** zone oluşturmak ve üst alan adında NS delegasyonunu yapmak (LAB-17-03). Route 53'te bir zone public ile private arasında dönüştürülemez; yeni zone gerekir (AWS CloudFormation `AWS::Route53::HostedZone` başvurusu). Private zone başka VPC'lerce kullanılmıyorsa ayrıca silinebilir, kullanılıyorsa dokunulmaz |
| Başka iki durum | (a) Zone adı `baseDomain` ile birebir aynı değil (ör. zone `ornek-egitim.com.tr`, `baseDomain` alt alan adı). (b) Zone başka bir AWS hesabında veya installer yanlış profil/hesapla çalışıyor |
| 7. Önleme | `aws-preflight.sh` "5. Route 53" (`hosted zone … is PRIVATE`) |

### Kart 3 — Eksik izin

| Satır | Yanıt |
|---|---|
| 1. Aşama | **D** (`Platform Permissions Check`) |
| 2. Kaynak | Yok. Installer izinleri kaynak oluşturarak değil, **IAM ilke simülatörüyle** (`iam:SimulatePrincipalPolicy`) denetler. `Action not allowed with tested creds` uyarıları bu simülasyondan gelir (installer ve CCO kaynak kodu) |
| 3. Kök neden | Bağlanan özel ilke kurulumun istediği eylemleri içermiyor (`iam:CreateInstanceProfile`, `iam:PassRole`, `route53:ChangeResourceRecordSets` …) |
| 4. Doğrulama | `aws iam simulate-principal-policy --policy-source-arn <ARN> --action-names iam:CreateInstanceProfile iam:PassRole route53:ChangeResourceRecordSets` (LAB-17-02 Challenge 1) |
| 5. Düzeltme | Kurs: `AdministratorAccess` bağlamak. Kurumsal alternatif: belgedeki tam izin listesini (`installation-aws-permissions.adoc`) içeren bir ilke. Belge bunu mümkün ama tercih edilmeyen yol olarak anar. Mint kipi istenmiyorsa Manual + STS ile kurulum kimliğinin cluster'a girmemesi de ayrıca konuşulur |
| `--log-level=debug` | Simülasyonun hangi izin gruplarını (temel kurulum, silme, mint için IAM …) denediğini ve her denemenin ayrıntısını gösterir. Eksik eylem listesinin tamamını tek seferde almak için yararlıdır |
| 7. Önleme | LAB-17-02 Challenge 1'deki simülasyon. `aws-preflight.sh` izin kontrolü yapmaz (yalnızca kimlik ve kök uyarısı); bu bir öneri olarak yazılabilir |

### Kart 4 — Eski kayıtlar ve silinmiş dizin

| Satır | Yanıt |
|---|---|
| 1. Aşama | Bugünkü deneme **D**'de durdu (`Platform Provisioning Check`: "the zone already has record sets") |
| 2. Kaynak | **Dünkü cluster hâlâ duruyor ve ücretleniyor.** `destroy cluster` çalıştırılmamış ve dizin silinmiş. Kalan kaynaklar: VPC, subnet'ler, NAT gateway'ler ve EIP'leri, 2 NLB, router CLB, çalışan control plane ve worker instance'ları, EBS diskleri, S3 bucket'ı, private zone, IAM rolleri ve mint kullanıcıları |
| 3. Kök neden | Asıl sorun DNS değil. Önceki cluster imha edilmemiş; DNS kayıtları onun belirtisi |
| 4. Doğrulama | `aws-preflight.sh --cluster-name ocp` (`records of an earlier cluster remain`); `owner` / `course` etiketli kaynak sorgusu; `infraID`'yi bulmak için LAB-17-08 Challenge 1 |
| 5. Düzeltme ve temizlik sırası | (1) `infraID`'yi etiketlerden, instance adlarından veya `api` kaydının NLB hedefinden bulmak. (2) Mümkünse `metadata.json`'ı yeniden oluşturup aynı sürümle `destroy cluster` (doğrulanmalı); değilse bağımlılık sırasıyla elle silme (LAB-17-08 Challenge 1). (3) `aws-orphan-scan.sh --infra-id …` temiz. (4) `aws-preflight.sh --cluster-name` `PASS`. (5) Yeni ve boş bir dizinle kurulum |
| **Sık hata** | Yalnızca `api` ve `*.apps` kayıtlarını silip yeniden kurmak. Bu durumda ikinci bir cluster kurulur, birincisi faturada kalmaya devam eder |
| 7. Önleme | Kurulum dizini imha bitene kadar silinmez; `metadata.json` kopyası; oturum sonunda tarama |

### Kart 5 — Bootstrap, release image indirilemiyor

| Satır | Yanıt |
|---|---|
| 1. Aşama | **B**. Kanıt: `API … up` geldi, sonra `Bootstrap failed to complete` ve `failed to download the release image` |
| 2. Ücretlenenler | Bootstrap ve 3 master instance'ı (çalışıyor), EBS diskleri, NAT gateway'ler ve EIP'ler, 2 NLB, private zone ve kayıtlar, bootstrap Ignition'ının S3 nesnesi/bucket'ı, public zone. Worker yok (Machine API hiç çalışmadı). Router CLB'si yok (Ingress Operator çalışmadı) |
| 3. Kök neden (olası) | (a) **Pull secret bozuk:** Elle düzenlenirken JSON bozulmuş veya `quay.io` kimliği eksik/yanlış. Bootstrap release image'ı çekerken kimlik doğrulaması başarısız olur. (b) **Ağ:** Private subnet'lerden internete çıkış yok (NAT/rota; özellikle mevcut VPC varyantında), kurumsal vekil veya güvenlik duvarı `quay.io` ve ilgili adresleri engelliyor, ya da VPC DNS çözümlemesi kapalı |
| 4. Doğrulama | Log paketinde bootstrap'ın `release-image` servisinin journal'ı (paket içindeki yol doğrulanmalı). Pull secret'ın JSON geçerliliği `python3 -m json.tool < pull-secret.txt > /dev/null && echo OK` (içeriği ekrana basmadan) |
| `log-bundle` yoksa | `openshift-install gather bootstrap --dir <dizin>`. Koşullar: bootstrap makinesi hâlâ çalışıyor olmalı, `ssh-agent`'ta kurulum SSH anahtarı yüklü olmalı, iş istasyonundan bootstrap'a SSH erişimi olmalı. IPI'da `--bootstrap` / `--master` gerekmez. Paket varsa `openshift-install analyze --dir <dizin>` |
| İncelemeden önce | Log paketi sır içerebilir: sertifikalar, iç adresler, yapılandırma. Repoya, sohbete veya `evidence/` altına ham haliyle konmaz. Yalnızca ilgili satırlar temizlenerek alıntılanır |
| 5–6. Sonra | Kanıt toplandıktan sonra **aynı dizinle `destroy cluster`** + yetim taraması (LAB-17-08). Pull secret'ı Hybrid Cloud Console'dan yeniden indirip elle düzenlemeden kullanmak. **Yeni** bir dizinle kurulum; aynı dizinde `create cluster` ikinci kez çalıştırılmaz |
| 7. Önleme | `aws-preflight.sh` girdiler bölümü (pull secret biçimi); pull secret dosyasını elle düzenlememek |

### Ek challenge 1 — Altıncı kart (instance tipi AZ'de yok)

Model kart:

> **Kart 6 — "Tip doğru, bölge doğru, yine de olmuyor":** Ekip `zones: [eu-central-1c]` ile bir worker tipi seçmiş. İleti metni doğrulanmalı.

| Satır | Yanıt |
|---|---|
| Aşama | **D** beklenir. Installer makine havuzlarını doğrularken instance tipinin AZ'de sunulup sunulmadığını kontrol eder (`pkg/asset/installconfig/aws/validation.go`; doğrulanmalı). Kontrol yoksa hata **A**'da (Cluster API instance açarken) çıkar ve kaynak kalır |
| Kanıt sorgusu | `aws ec2 describe-instance-type-offerings --region "$AWS_REGION" --location-type availability-zone --filters Name=instance-type,Values=<TIP> --query 'InstanceTypeOfferings[].Location' --output text` |
| Düzeltme | Başka bir tip, ya da `zones` listesini tipin sunulduğu AZ'lerle sınırlamak |
| Önleme | `aws-preflight.sh` "4. Instance types" bölümü |

### Ek challenge 2 — `.clusterapi_output/`

**Neden bakılır?** A aşamasında altyapıyı iş istasyonundaki yerel Cluster API denetleyicileri oluşturur. Hangi AWS çağrısının başarısız olduğu (kota, izin, AMI, subnet) ve hangi kaynağın hangi durumda kaldığı, `.openshift_install.log`'dan daha ayrıntılı olarak bu dizindeki loglarda görünür.

**Repoya girerse ne olur?** Dizin altyapının iç ayrıntılarını içerir: kaynak kimlikleri, hesap bilgisi, iç adresler. Ayrıca yerel ortamın erişim dosyalarını (yerel API sunucusu için bir kubeconfig ve sertifikalar) içerebilir. İçeriğin tam listesi doğrulanmalıdır. Repo `.gitignore` dosyası, kurulum dizininin diğer varlıkları gibi bu adı da bu yüzden engeller.

### Ek challenge 3 — Kart 5'te gece boyu ücretlenenler (`cost-worksheet.md` satırları)

| Satır | Kaynak | Durum |
|---|---|---|
| 1 | Control plane instance'ları (3, `running`) | **Ücretlenir** |
| 2 | Worker | Yok (Machine API çalışmadı) |
| 3 | Bootstrap (`running`; bootstrap tamamlanmadığı için silinmedi) | **Ücretlenir** |
| 4 | EBS kök diskleri (4) | **Ücretlenir** |
| 5 | NAT gateway'ler | **Ücretlenir** |
| 6 | Public IPv4 (NAT EIP'leri, NLB adresleri, bootstrap'ın public IP'si varsa) | **Ücretlenir** |
| 7 | 2 NLB | **Ücretlenir** |
| 8 | Router CLB | Yok (Ingress Operator çalışmadı) |
| 9 | Public zone | **Ücretlenir** (aylık) |
| 10 | Private zone | **Ücretlenir** |
| 11 | S3 (bootstrap Ignition) | **Ücretlenir** (küçük); registry bucket'ı yok |
| 12 | Veri aktarımı | Çok az (bootstrap image çekmeyi denemeye devam edebilir) |

---

## 13. LAB-17-10 — Matris, senaryolar ve challenge

### Adım 1 — `diff` bulguları (beklenen)

- **Varsayılan ↔ mevcut VPC:** `machineNetwork` sizin VPC aralığınız olur ve `platform.aws.vpc.subnets` altında subnet kimlikleri listelenir. Anlamı: Installer ağ oluşturmaz, sizinkini kullanır.
- **Mevcut VPC ↔ private:** `publish: Internal`; yalnızca private subnet'ler. Anlamı: Dışa açık uç nokta yoktur, public zone gerekmez.
- **Varsayılan ↔ STS:** `credentialsMode: Manual`. Anlamı: Asıl iş kurulumdan önce `ccoctl` ile yapılır; cluster'a uzun ömürlü anahtar girmez.

### Adım 2 — Model matris

| Ölçüt | IPI — varsayılan | UPI — CloudFormation | IPI — mevcut VPC | IPI — private | Manual + STS (yalnızca değişenler) | ROSA | AWS bare metal worker havuzu |
|---|---|---|---|---|---|---|---|
| VPC, subnet, NAT, IGW | Installer | **Siz** (VPC yığını) | **Siz / ağ ekibi** (installer oluşturmaz) | **Siz / ağ ekibi** (mevcut private VPC zorunlu) | Değişmez | Hizmet oluşturur veya sizin VPC'niz (modele göre; doğrulanmalı) | Mevcut IPI cluster'ının ağı |
| Makineler (EC2) | Installer (CP) + Machine API (worker) | **Siz** (bootstrap, CP, worker yığınları); worker'lar Machine API ile gelmez | Varsayılanla aynı | Varsayılanla aynı | Değişmez | Hizmet (Red Hat SRE / AWS) | Machine API: `*.metal` tipli ayrı bir worker `MachineSet`'i |
| LB ve DNS kayıtları | Installer (API NLB, `api`) + Ingress Operator (router LB, `*.apps`) | **Siz** (DNS/LB yığını); Ingress DNS kaydı elle | Varsayılanla aynı | Yalnızca iç LB'ler; installer `baseDomain` ile **private** zone oluşturur | Değişmez | Hizmet | Değişmez |
| Public Route 53 zone | Evet | Evet (public cluster için) | Evet (public cluster için) | **Hayır** | Değişmez | Hizmetin kendi DNS düzeni (doğrulanmalı) | Değişmez |
| İnternetten erişim | Var (`External`) | Sizin tasarımınız | Var (`External`) | **Yok** (`Internal`); cluster AWS API'leri için yine dışarı çıkar | Değişmez | Seçime bağlı (public/private) | Değişmez |
| Cluster'da uzun ömürlü anahtar | Evet (mint: bileşen başına IAM kullanıcısı; `aws-creds`) | Seçilen kipe bağlı | Evet (mint) | Evet (mint) | **Hayır** (kısa ömürlü token, IAM rolleri) | STS ile işletilebilir (doğrulanmalı) | Değişmez |
| Kurulum aracı | `openshift-install create cluster` | `openshift-install` (manifest/Ignition) + CloudFormation | `openshift-install create cluster` | Aynı; VPC'ye erişen bir makineden | `ccoctl aws create-all` + `openshift-install` | `rosa` CLI / Hybrid Cloud Console | `oc` ile yeni `MachineSet` |
| `destroy` sonrası sizde kalan | Etiketsiz/cluster dışı kaynaklar; public zone (bilerek) | **Yığınları siz silersiniz** (sıra: worker → CP → bootstrap → güvenlik → LB/DNS → VPC) | **VPC ve subnet'ler kalır** (sizin); installer'ın eklediği etiketler | VPC kalır; private zone installer'ın | **OIDC sağlayıcısı, bucket, roller:** `ccoctl aws delete` | Hizmetin silme akışı | Metal havuz `MachineSet` silinince gider |
| İşletim sorumluluğu | Siz | Siz | Siz | Siz | Değişmez | Red Hat SRE + AWS | Siz |
| Faturalandırma (fiyatsız) | AWS altyapısı + Red Hat aboneliği ayrı | Aynı | Aynı | Aynı | Ek: OIDC bucket (ve CloudFront) | AWS faturası: worker başına saatlik hizmet ücreti, HCP'de cluster ücreti, altyapı | Çok yüksek maliyet sınıfı (`*.metal`); plan düzeyi |
| Ne zaman | Hızlı, standart, kısa ömürlü | Altyapı kurum süreçleriyle kurulmak zorunda | Ağ ekibi standardı, mevcut bağlantılar | Uç noktalar internete kapalı olmalı | Uzun ömürlü anahtar yasak | İşletim yükü devredilmek isteniyor | AWS'de OpenShift Virtualization |

### Adım 3 — Senaryo model yanıtları

**Senaryo A — Kamu kurumu: mevcut VPC + private + Manual/STS (self-managed IPI).**

- **Eleme kısıtları:**
  - "Uzun ömürlü anahtar sunucuda saklanmaz" → mint ve passthrough elenir.
  - "API ve uygulamalar internetten erişilemez" → `publish: Internal`.
  - "Platform ekibi kendi işletmek istiyor" → ROSA elenir.
- **Üstlenilen iş:**
  - Ağ ekibi private subnet'leri, çıkış yolunu ve Direct Connect yönlendirmesini hazırlar.
  - Installer VPC'ye erişen bir bastion'dan çalışır.
  - `ccoctl` kaynakları kurulumdan önce oluşturulur, imhada ayrıca silinir.
  - Kurum ağından cluster adlarının çözülmesi için Route 53 private zone ile kurum DNS'i arasında bir çözümleme yolu gerekir (ör. Route 53 Resolver uç noktaları; doğrulanmalı).
- **Risk:** Kurulum anında installer'ın kendisi yine bir kimlik ister. Bu kimlik yalnızca kurulum/imha penceresinde etkin tutulmalıdır. Ayrıca OIDC belgeleri için bucket varsayılan olarak herkese açıktır; özel bucket seçeneği herkese açık bir CloudFront dağıtımı getirir. Bunun politikaya uygunluğu güvenlik ekibiyle konuşulmalıdır.

**Senaryo B — Girişim şirketi: ROSA.**

- **Eleme kısıtları:** "İşletme deneyimi yok, güncellemelerle uğraşmak istemiyor" → self-managed seçenekler zayıflar. "Fatura tek kalemde AWS'den gelsin" → ROSA.
- **Üstlenilen iş:** Uygulama ve veri sorumluluğu ekipte kalır. Cluster yapılandırma seçenekleri yönetilen hizmetin sınırları içindedir.
- **Risk:** Faturalama modeli (worker başına saatlik hizmet ücreti + altyapı) ölçeklendikçe büyür. Yönetilen hizmetin özelleştirme sınırları ileride bir engel olabilir. Self-managed IPI ancak ekipte işletme yetkinliği oluşursa yeniden değerlendirilir.

**Senaryo C — Sanallaştırma göçü: IPI (varsayılan veya mevcut VPC) + `*.metal` worker havuzu, aşamalı.**

- **Eleme kısıtı:** Red Hat, AWS'de OpenShift Virtualization için yalnızca `*.metal` instance'larından oluşan worker havuzunu belgeler (`virt-aws-bm.adoc`). AWS Şubat 2026'dan beri bazı sanal instance ailelerinde (ör. M7i/M8i, C7i/C8i, R7i/R8i) iç içe sanallaştırma sunar; ama bu yol OpenShift Virtualization için belgelenmemiştir ve kursta **desteklenmiyor / deneysel** olarak etiketlenir (Red Hat'in açık destek ifadesi doğrulanmalı). Öğrenci "EC2 sanallaştırma uzantısı vermez" derse yanıtı eksik/güncel değil sayın; "destekli yol bare metal" ayrımını yapan yanıt tam puan alır.
- **Üstlenilen iş:**
  - Önce standart bir cluster kurulur ve container uygulamaları taşınır.
  - Bütçe onayı gelince metal `MachineSet` eklenir ve OpenShift Virtualization kurulur.
  - VM göçü planlanır (kursun OpenShift Virtualization modülleri).
- **Risk:** Metal instance'lar çok yüksek maliyet sınıfındadır ve saatlik ücretlenir. Desteklenen metal ailelerinin listesi doğrulanmalıdır. Bütçe süreci uzun olduğu için metal havuzu her an açık tutmak yerine kullanım penceresi planlanmalıdır. Kursta bu sütun **yalnızca plan düzeyindedir**.

### Adım 4 — GCP kontrol listesi (beklenen "Durum")

| Satır | Durum |
|---|---|
| Proje + bölge | doğrulandı |
| Hizmet hesabı | **fark var** (proje kapsamlı roller; anahtar JSON; VM'e bağlı hizmet hesabı ile Manual kip) |
| Gerekli API'ler | **fark var** (AWS'de karşılığı yok) |
| Cloud DNS public zone | doğrulandı (aynı projede olmalı) |
| Kota tablosu | **fark var** (forwarding rule, firewall rule, statik IP gibi farklı kalemler) |
| Ön kontrol betiği | Kursta yok (Challenge 3) |
| `create` / `destroy` | doğrulandı |
| İmha sonrası | **fark var** (paylaşımlı VPC host projesi IAM izinleri, kullanılmayan sağlık denetimleri) |

Öğrenci belgeyi okuyamadıysa "doğrulanmalı" yazması doğrudur ve puan kaybettirmez.

### Challenge 1 — Private + STS taslağı (kâğıt üzerinde)

**Değişen alanlar** (`install-config.aws-private.yaml` tabanı):

- `credentialsMode: Manual` eklenir.
- `publish: Internal` kalır.
- `platform.aws.vpc.subnets` yalnızca private subnet kimlikleri olarak kalır.
- `machineNetwork` VPC aralığı olarak kalır.

**Kurulumdan önce sizin hazırlamanız gerekenler (VPC dışında):**

- Her AZ'de private subnet'ler ve onların çıkış rotaları (NAT veya kurumsal vekil; vekil varsa `proxy` alanı).
- Gerekirse VPC endpoint'leri.
- Installer'ın çalışacağı bastion veya VPN erişimi.
- `ccoctl aws create-all` çıktıları: OIDC sağlayıcısı, bucket (özel bucket seçilirse CloudFront dağıtımı) ve IAM rolleri. Üretilen manifest'ler kurulum dizininin `manifests/` klasörüne, imzalama anahtarı `tls/` klasörüne kopyalanır (`installing-aws-private.adoc` bu `ccoctl` modüllerini içerir).
- Public zone gerekmez; installer private zone'u kendisi oluşturur.

**İmha sırası:**

1. `openshift-install destroy cluster` (aynı dizin, aynı sürüm).
2. `ccoctl aws delete --name <ad> --region <bölge>`.
3. Yetim taraması ve sayım.
4. VPC ve subnet'ler ağ ekibinindir ve **silinmez**. Installer'ın subnet'lere eklediği cluster etiketlerinin imhada kaldırıldığı kontrol edilir (doğrulanmalı).
5. Kurulum anahtarını kapatma.

### Challenge 2 — "IPI — compact" sütunu

| Hücre | Değişiklik |
|---|---|
| Makineler | Yalnızca 3 control plane (installer). `compute.replicas: 0`. Worker `MachineSet`'leri 0 replica ile oluşabilir (doğrulanmalı) |
| LB ve DNS | Router control plane node'larında çalışır; router LB'si onları hedefler |
| Kota | Kurulum anı vCPU = bootstrap 4 + 3 × 4 = 16 |
| Faturalandırma | "AWS altyapısı (3 instance daha az). **OpenShift aboneliği: control plane node'ları iş yükü çalıştırdığı için compute sayılır, ek abonelik gerekir** (`installation-three-node-cluster-cloud-provider.adoc`)" |
| Ne zaman | Küçük geliştirme veya uç ortamı, HA control plane ile; kapasite sınırlıdır |

SNO: tek instance (installer HA dışı topolojide `2xlarge` tipini seçer), HA yok. Bootstrap'ın SNO IPI'da nasıl yer aldığı doğrulanmalı.

### Challenge 3 — GCP için ön kontrol (komut adları doğrulanmalı)

| `aws-preflight.sh` bölümü | GCP'de ne kontrol edilir | Aday `gcloud` sorgusu |
|---|---|---|
| Araçlar | `gcloud`, `openshift-install`, `oc` var ve sürümleri uygun | `gcloud version` |
| Kimlik | Etkin kimlik bir insan değil, kurulum hizmet hesabı; gerekli rolleri var | `gcloud auth list`; `gcloud projects get-iam-policy <PROJE> --flatten=bindings[].members --filter=bindings.members:serviceAccount:<SA>` |
| (GCP'ye özgü) API'ler | Altı API etkin | `gcloud services list --enabled` |
| Bölge | Bölge var, AZ (zone) sayısı ≥ 3 | `gcloud compute zones list --filter=region:<BOLGE>` |
| Instance tipleri | Seçilen makine türleri bölgenin zone'larında sunuluyor | `gcloud compute machine-types list --filter="name=<TIP> AND zone~<BOLGE>"` |
| DNS | `baseDomain` için aynı projede **public** managed zone var; NS delegasyonu doğru | `gcloud dns managed-zones list --filter="dnsName=<ALAN>."` (`visibility`); `dig +short NS` |
| Kota | Bölgesel CPU, adresler, forwarding rule, firewall ve proje geneli `CPUS_ALL_REGIONS` | `gcloud compute regions describe <BOLGE> --flatten=quotas[]`; `gcloud compute project-info describe` (LAB-17-01 Adım 6) |
| Girdiler | Pull secret JSON geçerli, SSH genel anahtar biçimi doğru | `python3 -m json.tool`; `ssh-keygen -l -f` |

---

## 14. LAB-17-11 — Bölüm 5 tablosu ve challenge

### Bölüm 5 — beklenen tamamlama

Labdaki tablo zaten doldurulmuş bir modeldir. Öğrencinin kendi eklediği satırlar için ölçüt şudur: Installer'ın veya cluster içi Operator'ın sahibi olduğu hiçbir kaynakta "Terraform: Uygun" yazmamalı.

### Challenge 1 — `-/+` avı

- **`local_file.filename` değişirse:** Plan `-/+` (destroy and then create replacement) gösterir. `local_file` kaynağında `filename` (ve `content`) değişikliği **yerinde güncellenemez**; sağlayıcı yeni dosya yazıp eskisini siler. Bunun nedeni sağlayıcı belgesindeki "forces replacement" işaretidir (doğrulanmalı).
- **`aws_route53_zone.base.name` değişirse:** Plan `-/+` gösterir. Zone adı değiştirilemez, yeni zone oluşturulur (doğrulanmalı). Etkisi:
  - Yeni zone **farklı dört ad sunucusu** alır.
  - Üst alan adındaki NS delegasyonu güncellenene kadar ad çözülmez.
  - Eski zone'daki cluster kayıtları (`api`, `*.apps`) kaybolur.
  - Açık bir cluster varsa ona dışarıdan erişim kesilir.

  Bu yüzden zone adı gibi alanlarda `-/+` gören bir plan uygulanmaz; önce nedeni bulunur.

### Challenge 2 — `import` planı

`main.tf`'e eklenecek blok:

```hcl
import {
  to = aws_route53_zone.base
  id = "<ZONE_ID>"
}
```

**Açıklama:**

- `import` bloğu (Terraform 1.5+): Var olan bir kaynağı `plan`/`apply` sırasında durum dosyasına alır.
- `to`: Kaynağın yapılandırmadaki adresi.
- `id`: Route 53 zone kimliği. Önekli `/hostedzone/` olmadan yazılır, örneğin `Z0123456789ABCDEFGHIJ` (doğrulanmalı).

**Beklenen plan:** Zone için `+ create` yerine "will be imported" satırı görülür. Yapılandırma ile gerçek zone arasında fark varsa (`comment`, `default_tags` etiketleri) aynı kaynak için `~ update in-place` satırı da görülür. Bütçe için `+ create` görülür. Plan özeti `1 to import, 1 to add, 0 or 1 to change` biçimindedir. **Uygulanmaz.**

### Challenge 3 — `us-east-1` uyarısı

`site.yml`'deki `tasks:` listesine, `assert` görevinden sonra:

```yaml
    - name: Warn about the Elastic IP quota in us-east-1
      ansible.builtin.debug:
        msg: "WARNING: us-east-1 has six AZs; the default quota of 5 Elastic IPs per Region is not enough (LAB-17-04)."
      when: aws_region == "us-east-1"
```

**Açıklama:**

- `ansible.builtin.debug`: Bir ileti yazar, hiçbir şeyi değiştirmez, çalışmayı durdurmaz.
- `when:`: Koşul doğruysa görev çalışır. Değilse görev `skipping` olarak raporlanır.

Deneme: `ansible-playbook -i inventory.ini site.yml --check --diff -e aws_region=us-east-1`. Uyarı görünür, `assert` geçer.

**Neden anlamlı:** Belge, `us-east-1`'de EIP sınırının artırılması gerektiğini söyler (altı AZ, AZ başına bir NAT EIP'i). Uyarı, kota hatasını kurulumun D aşamasına bile gelmeden, şablon üretirken yakalatır.

### Challenge 4 — "Installer'ın VPC'sini Terraform'a import edelim"

İki somut risk:

1. **Çifte sahiplik ve imhanın bozulması:** VPC'nin sahibi installer'dır, `destroy cluster` onu `kubernetes.io/cluster/<infraID>` etiketiyle bulur ve siler. Terraform'un eklediği subnet, installer'ın bilmediği bir bağımlılık yaratır. `destroy cluster` VPC'yi silemez ve takılır, ya da kısmen silinmiş bir VPC kalır. Ardından `terraform plan`/`apply` "kaybolan" kaynakları **yeniden oluşturmaya** kalkar.
2. **Kayma (drift) ve istenmeyen değişiklik:** Installer ve cluster içi denetleyiciler VPC'deki etiketleri, güvenlik gruplarını ve route table'ları değiştirir. Terraform bu farkları "düzeltmek" için `~` veya `-/+` önerir. Biri planı uygularsa cluster'ın ağı bozulur. Mint kipindeki bileşen kimlikleri de Terraform'un bilmediği değişiklikler yapmaya devam eder.

**Doğru yol:** VPC'yi baştan Terraform ile kurup installer'a `platform.aws.vpc.subnets` ile **mevcut VPC** olarak vermek (LAB-17-10, mevcut VPC sütunu). O zaman VPC'nin sahibi Terraform'dur, installer onu kullanır ama silmez.
