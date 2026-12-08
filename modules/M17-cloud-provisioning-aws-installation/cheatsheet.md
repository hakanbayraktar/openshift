# M17 — Hızlı Not Sayfası: AWS Üzerinde IPI Kurulumu

Tek sayfalık, yazdırılabilir özet. Yalnızca M17'de öğretilen komutlar. Oturum: `source ~/ocp-install/aws-session.env`. Bu sayfa fiyat içermez; tutarlar için Pricing Calculator.

> **Uyarı — Maliyet kapısı:** Onaylı bütçe ve yazılı onay kaydı yoksa ücretli adım yok (ilk ücretli adım: hosted zone, LAB-17-03). Durdurmak ücreti bitirmez; aynı gün kur, aynı gün imha et, yetim taraması yap.

## 1. AWS hesabı ve IAM

| Komut | Açıklama |
|---|---|
| `aws sts get-caller-identity --query Arn --output text` | Etkin kimliği gösterir (`:root` ise durun). |
| `aws iam create-user --user-name ocp-installer --tags Key=course,Value=openshift-m17` | Konsolsuz kurulum kullanıcısı. |
| `aws iam attach-user-policy --user-name ocp-installer --policy-arn arn:aws:iam::aws:policy/AdministratorAccess` | Kurulum için gereken ilke. |
| `aws iam list-attached-user-policies --user-name ocp-installer` | Bağlı ilkeleri listeler. |
| `aws configure list` | Aktif profil ve kimlik kaynağı. |
| `aws iam update-access-key --user-name ocp-installer --access-key-id <ID> --status Inactive` | İmha sonrası anahtarı devre dışı bırakır. |

Kural: kök kullanıcıda MFA, anahtar yok. MFA'lı geçici token ile kurulum olmaz (cluster kimliği yaşam boyu kullanır).

## 2. Route 53 ve NS delegasyonu

| Komut | Açıklama |
|---|---|
| `aws route53 list-hosted-zones-by-name --dns-name "$BASE_DOMAIN"` | Aynı adlı zone var mı, public mi? |
| `aws route53 create-hosted-zone --name "$BASE_DOMAIN" --caller-reference ...` | Public zone oluşturur (ücretli adım). |
| `aws route53 get-hosted-zone --id "$ZONE_ID" --query 'DelegationSet.NameServers' --output text` | Route 53 ad sunucuları. |
| `dig +short NS "$BASE_DOMAIN" @1.1.1.1` | Genel çözücü hangi NS'i görüyor? Zone ile aynı olmalı. |
| `dig +short SOA "$BASE_DOMAIN" @"$R53_NS"` | Route 53 sunucusu yetkili yanıt veriyor mu? |
| `dig +trace +nodnssec NS example.com` | Kökten delegasyon zinciri. |

IPI için zone public ve yetkili olmalı; private zone yetmez.

## 3. Kota (Service Quotas)

| Kod | Kaynak |
|---|---|
| `L-1216C47A` | Standart on-demand vCPU (A, C, D, H, I, M, R, T, Z) |
| `L-0263D0A3` | Elastic IP (varsayılan bölge başına 5; AZ başına 1 NAT = 1 EIP) |
| `L-F678F1CE` / `L-A4707A72` | VPC / internet gateway (bölge başına) |
| `L-FE5A380F` | NAT gateway (AZ başına) |

```bash
aws service-quotas get-service-quota --region "$AWS_REGION" --service-code ec2 --quota-code L-1216C47A
```

**vCPU hesabı (varsayılan dosya):** installer kontrolü 24 (3x4 CP + 3x4 worker, bootstrap yok); gerçek kurulum zirvesi **28** (bootstrap 4 dahil). Küçük dosya: 20. Boş kotayı 28'e göre bırakın.

## 4. `install-config.yaml` ana alanları

`baseDomain` · `metadata.name` · `controlPlane` / `compute[]` (`replicas`, `platform.aws.type` açık yazın) · `networking` (`machineNetwork 10.0.0.0/16`, `clusterNetwork`, `serviceNetwork`) · `platform.aws.region` · `platform.aws.userTags` (`course`, `owner`, `expires` tırnaklı) · `propagateUserTags` · `publish` (`External`/`Internal`) · `credentialsMode` (boş/`Mint`/`Passthrough`/`Manual`) · `pullSecret`, `sshKey`.
Installer dosyayı **tüketir**: önce yedek (`chmod 600`, repo dışı). `openshift-install explain installconfig.platform.aws` alan belgesini gösterir.

## 5. `openshift-install` komutları

| Komut | Açıklama |
|---|---|
| `openshift-install create manifests --dir "$DIR" --log-level=info` | Manifest üretir; kaynak açmaz, salt okunur doğrulama yapar. |
| `openshift-install create cluster --dir "$INSTALL_DIR" --log-level=info --skip-password-print` | Kurar; yalnızca bir kez. `--skip-password-print` yalnızca bu komutta. |
| `openshift-install wait-for bootstrap-complete --dir "$INSTALL_DIR"` | Yarıda kalan kurulumda bootstrap'ı bekler. |
| `openshift-install wait-for install-complete --dir "$INSTALL_DIR"` | Kurulum bitişini bekler (parola log'a yazılabilir). |
| `openshift-install gather bootstrap --dir "$INSTALL_DIR"` | Bootstrap takılırsa `log-bundle` toplar. |
| `openshift-install analyze --dir <dizin>` | Log paketini yorumlar. |
| `openshift-install destroy cluster --dir "$INSTALL_DIR" --log-level=info` | İmha; aynı sürüm, aynı dizin. |

`.openshift_install.log` kubeadmin parolası içerebilir: sır sayın. Kurulum sürerken iş istasyonu açık kalmalı (`tmux new -s ocp-aws`).

## 6. Kurs betikleri (`scripts/m17/`, hepsi salt okunur)

| Komut | Açıklama |
|---|---|
| `aws-preflight.sh --region R --base-domain D [--cluster-name N] [--zones N] [--check-iam]` | Araç, kimlik, bölge, instance tipi, public zone, NS, kota (vCPU bootstrap dahil), pull secret. Çıkış 0/1/2. |
| `install-watch.sh --dir DIR --phases --until-done` | Log'u izler; parola satırları gizlenir, hesap no maskelenir. `--no-follow --from-start` kayıtlı log için. |
| `aws-orphan-scan.sh --dir ~/ocp-install/aws-scan --base-domain D --user-tag "owner=..."` | İmha sonrası etiket/IAM/Route 53 taraması. Çıkış 0 = temiz. |
| `aws-orphan-scan.sh --infra-id ID --region R` | `metadata.json` yoksa `infraID` ile tarama. |

## 7. Kimlik bilgisi kipleri (CCO)

- **Mint:** yönetici kimliğiyle bileşen başına dar izinli kimlik üretir (`kube-system/aws-creds`).
- **Passthrough:** yönetici kimliği bileşenlere aynen verilir.
- **Manual:** bileşen kimliklerini siz yönetirsiniz.
- **Manual + STS:** `ccoctl` OIDC, S3 bucket'ı ve roller kurar; kısa ömürlü token. `destroy cluster` bunları silmez: `ccoctl aws delete --name="$CCOCTL_NAME" --region="$AWS_REGION"`.

## 8. Machine API

| Komut | Açıklama |
|---|---|
| `oc get machinesets.machine.openshift.io -n openshift-machine-api` | Worker grupları (AZ başına bir `MachineSet`). |
| `oc get machines.machine.openshift.io -n openshift-machine-api -o wide` | Makineler ↔ EC2 instance'ları. |
| `oc get controlplanemachinesets.machine.openshift.io -n openshift-machine-api` | Control plane yönetimi. |
| `oc get machinehealthchecks.machine.openshift.io -n openshift-machine-api` | MHC var mı? (yoksa Failed makine kendiliğinden yenilenmez) |
| `oc scale --replicas=N machinesets.machine.openshift.io "$MS" -n openshift-machine-api` | Worker sayısını değiştirir. |
| `oc get infrastructure cluster -o jsonpath='{.status.infrastructureName}'` | `infraID`. |

Kim yazdı: worker = Machine API · `*.apps` kaydı = Ingress Operator · router Classic LB = `router-default` Service · API NLB'leri, VPC, NAT = installer.

## 9. İmha ve yetim kaynak kontrol listesi

1. Kanıtı alın (maskeli). 2. `cp "$INSTALL_DIR/metadata.json" ~/ocp-install/aws-scan/metadata.json` 3. `destroy cluster`. 4. `aws-orphan-scan.sh` temiz mi? 5. STS ise `ccoctl aws delete`. 6. Sayım sıfır: instance, EBS, EIP, NAT, yük dengeleyici, cluster VPC'si, bucket, private zone. 7. Kurulum anahtarı `Inactive`. 8. Ertesi gün fatura.

## 10. Terraform ve Ansible (yalnızca okuma)

`terraform init` · `fmt -check` · `validate` · `plan -out=tfplan` · `show tfplan`; `ansible-playbook --check --diff`. **`apply` ve `destroy` yok** (açık onay şart).
