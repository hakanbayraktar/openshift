# LAB-17-02 dosyaları — salt okunur denetim ilkesi

Bu dizin, kursun salt okunur AWS betiklerini (`scripts/m17/aws-preflight.sh`, `scripts/m17/aws-orphan-scan.sh`) ve LAB-17-02 Adım 9'daki doğrulama komutlarını **yazma yetkisi olmayan** bir kimlikle çalıştırmak için en az yetkili (least privilege) bir IAM ilkesi (policy) içerir.

| Dosya | Amaç |
|---|---|
| `ocp-preflight-readonly-policy.json` | Kimlik tabanlı (identity-based) IAM ilkesi: yalnızca `Get*`, `List*`, `Describe*` eylemleri ve `iam:SimulatePrincipalPolicy` |

> **Uyarı — Bu ilke kurulum kimliği için değildir:** `openshift-install` kimliği OpenShift belgesine göre `AdministratorAccess` ister (`installation-aws-iam-user.adoc`; LAB-17-02 Adım 6). Bu ilke **ikinci, ayrı** bir kimlik içindir: ön kontrol ve yetim taraması yapan, ama hiçbir kaynak oluşturamayan, değiştiremeyen, silemeyen bir denetim kimliği (ör. eğitmenin sınıfta ekrana yansıttığı profil veya `ocp-installer` anahtarı devre dışıyken tarama yapan profil).

## İlkedeki bölümler

JSON yorum satırı taşıyamadığı için her bölümün amacı `Sid` alanında ve aşağıdaki tabloda yazılıdır.

| `Sid` | Kim kullanır | Eylemler |
|---|---|---|
| `IdentityAndAccountChecks` | LAB-17-02 Adım 9, Challenge 1; `aws-preflight.sh` "2. Identity" ve `--check-iam` | `sts:GetCallerIdentity`, `iam:GetAccountSummary`, `iam:ListAttachedUserPolicies`, `iam:ListAccessKeys`, `iam:SimulatePrincipalPolicy` |
| `RegionInstanceTypeAndUsageChecks` | `aws-preflight.sh` "3. Region", "4. Instance types", "6. Service Quotas" (kullanım sayıları); `aws-orphan-scan.sh` "2. EC2", "3. Load balancers" | `ec2:Describe*` (yalnızca betiklerin çağırdıkları), `elasticloadbalancing:DescribeLoadBalancers` |
| `ServiceQuotaChecks` | `aws-preflight.sh` "6. Service Quotas" | `servicequotas:GetServiceQuota`, `GetAWSDefaultServiceQuota`, `ListServiceQuotas` |
| `Route53ReadChecks` | `aws-preflight.sh` "5. Route 53"; `aws-orphan-scan.sh` "5. Route 53" | `route53:ListHostedZonesByName`, `GetHostedZone`, `ListResourceRecordSets` |
| `OrphanScanReadChecks` | `aws-orphan-scan.sh` "1. Tagged resources", "4. IAM" | `tag:GetResources`, `iam:ListRoles`, `iam:ListUsers`, `iam:ListUserTags`, `iam:ListInstanceProfiles` |

**Neden `"Resource": "*"`?** `Describe*`/`List*` eylemlerinin çoğu kaynak düzeyinde izin (resource-level permission) desteklemez; bu eylemler için AWS `*` ister. İlke yine de en az yetkilidir: listede hiçbir `Create*`, `Put*`, `Update*`, `Delete*`, `Tag*` veya `RequestServiceQuotaIncrease` eylemi yoktur.

> **Not:** `iam:SimulatePrincipalPolicy` kaynağını kendi kullanıcı ARN'inizle sınırlayabilirsiniz (`arn:aws:iam::<HESAP_ID>:user/<KULLANICI>`); kurs dosyası hesap kimliği içermesin diye `*` bırakılmıştır.

> **Not — Simülasyonun sınırı:** `aws-preflight.sh --check-iam` ve LAB-17-02 Challenge 1'deki `simulate-principal-policy`, kimliğin ilkelerini değerlendirir. AWS Organizations hizmet denetim ilkeleri (SCP) yalnızca kısmen yansır; kaynak denetim ilkeleri ve bölge koşulları gerçek istekteki gibi değerlendirilmez (**doğrulanmalı**). "allowed" sonucu gerekli bir koşuldur, yeterli değildir.

## Kullanım

İlkeyi önce yerelde biçim olarak denetleyin (AWS'ye bağlanmaz):

```bash
python3 -m json.tool ~/openshift/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-02/ocp-preflight-readonly-policy.json > /dev/null && echo "valid JSON"
```

**Açıklama:** `json.tool` dosyayı ayrıştırır; sözdizimi hatası varsa satır numarasıyla hata verir. Bu yalnızca JSON biçimini denetler, IAM eylem adlarını denetlemez.

Hesabınızda ilke ve kullanıcı oluşturmak AWS'de bir **yazma** işlemidir (ücretsizdir ama hesabı değiştirir). Sahibin onayıyla, yönetici profilinizle (yalnızca okuyun; LAB-17-02 kuralı gereği erişim anahtarı Console'da üretilir):

```bash
aws accessanalyzer validate-policy --policy-type IDENTITY_POLICY \
  --policy-document file://ocp-preflight-readonly-policy.json \
  --query 'findings[].[findingType,issueCode]' --output text --profile <yonetici-profiliniz>
aws iam create-policy --policy-name ocp-preflight-readonly \
  --policy-document file://ocp-preflight-readonly-policy.json --profile <yonetici-profiliniz>
aws iam create-user --user-name ocp-auditor --tags Key=course,Value=openshift-m17 --profile <yonetici-profiliniz>
aws iam attach-user-policy --user-name ocp-auditor \
  --policy-arn "arn:aws:iam::<HESAP_ID>:policy/ocp-preflight-readonly" --profile <yonetici-profiliniz>
```

**Açıklama:**

- `accessanalyzer validate-policy`: IAM Access Analyzer ilkeyi denetler (geçersiz eylem adı, gereksiz geniş izin vb.). Salt okunur bir çağrıdır ama AWS hesabı ister. Boş çıktı bulgu olmadığı anlamına gelir.
- `create-policy`: Müşteri tarafından yönetilen (customer managed) ilkeyi oluşturur.
- `create-user` / `attach-user-policy`: Denetim kullanıcısını açar ve ilkeyi bağlar. Kullanıcıya Console parolası vermeyin.
- `<HESAP_ID>`, `<yonetici-profiliniz>`: Kendi değerlerinizle değiştirin; repoya veya kanıt dosyasına yazmayın.

Temizlik (sahibin onayıyla): `aws iam detach-user-policy`, kullanıcının erişim anahtarlarını silme, `aws iam delete-user`, `aws iam delete-policy`.

## Doğrulama durumu

| Alan | Değer |
|---|---|
| Durum | `STATICALLY_VALIDATED` — yalnızca JSON sözdizimi (`python3 -m json.tool`) |
| Doğrulanmadı | IAM Access Analyzer denetimi ve ilkenin betiklerle gerçek bir hesapta yeterli olduğu (kursun AWS hesabı yok, bütçe 0) |
| Kaynak | Eylem adları betiklerin yaptığı AWS CLI çağrılarından türetildi; AWS Service Authorization Reference: <https://docs.aws.amazon.com/service-authorization/latest/reference/reference_policies_actions-resources-contextkeys.html> |
