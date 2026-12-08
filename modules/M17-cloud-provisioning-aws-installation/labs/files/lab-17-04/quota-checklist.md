# LAB-17-04 — Kota Kontrol Listesi (doldurulacak şablon)

Bu sayfa, seçtiğiniz AWS bölgesinde kursun `install-config` dosyalarından birinin kotaya sığıp sığmadığını kanıtla kaydetmek içindir. "Gereken" sütunu doludur (kursun hesabı); "Sınır", "Kullanılan" ve "Boş" sütunlarını kendi hesabınızdaki salt okunur komut çıktılarıyla doldurursunuz. Kullanım: [LAB-17-04](../../LAB-17-04-quota-cost-precheck.md).

> **Uyarı — Gizli bilgi:** Bu dosyanın doldurulmuş halini repoya koymayın. Hesap kimliği, hesap takma adı ve alan adı yazmayın. Repoya (ör. mini proje için) yalnızca maskeli özet girer.

## 1. Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih (UTC) | |
| Bölge (`AWS_REGION`) | |
| Bölgedeki kullanılabilir AZ sayısı | |
| Seçilen dosya | `aws-default` / `aws-small` |
| Kullanılacak AZ sayısı (`--zones`) | |
| Control plane tipi ve adedi | `m6i.xlarge` × 3 |
| Worker tipi ve adedi | `m6i.xlarge` × 3 / `m6i.large` × 2 |
| Kontrolü yapan | |

## 2. Kota tablosu

"Gereken" değerleri kursun hesabıdır (`architecture.md` T4); `aws-small` için EIP ve NAT adedi **doğrulanmalı** (ilk gerçek kurulumda gözlenecek).

| Kaynak | Hizmet / kota kodu | Gereken (`aws-default`, 3 AZ) | Gereken (`aws-small`, 1 AZ) | Sınır | Kullanılan | Boş | Yeterli mi? | Kanıt komutu |
|---|---|---|---|---|---|---|---|---|
| Standart on-demand vCPU (A, C, D, H, I, M, R, T, Z) | `ec2` / `L-1216C47A` | 28 (bootstrap dahil) | 20 (bootstrap dahil) | | | | | `aws service-quotas get-service-quota` |
| Elastic IP | `ec2` / `L-0263D0A3` | AZ sayısı kadar (3) | 1 (kaynak koddan; gözlemle teyit edilecek) | | | | | `get-service-quota` + `aws ec2 describe-addresses` |
| VPC (bölge başına) | `vpc` / `L-F678F1CE` | 1 | 1 | | | | | `get-service-quota` + `aws ec2 describe-vpcs` |
| Internet gateway (bölge başına) | `vpc` / `L-A4707A72` | 1 | 1 | | | | | `get-service-quota` + `aws ec2 describe-internet-gateways` |
| NAT gateway (AZ başına) | `vpc` / `L-FE5A380F` | AZ başına 1 | 1 (kaynak koddan; gözlemle teyit edilecek) | | | | | `get-service-quota` + `aws ec2 describe-nat-gateways` |
| Yük dengeleyici | Elastic Load Balancing | 3 (2 NLB + 1 CLB) | 3 | | | | | `aws elbv2 describe-load-balancers`, `aws elb describe-load-balancers` |
| Security group | — | 10 | 10 | | | | | `aws ec2 describe-security-groups` |
| S3 bucket | — | 2 (biri geçici) | 2 | | | | | `aws s3api list-buckets` |

> **Not — Kota kodları:** Kodlar `scripts/m17/aws-preflight.sh` içinde kullanılanlardır. AWS kota adlarını ve kodlarını değiştirebilir; kendi hesabınızda `aws service-quotas list-service-quotas --service-code ec2` (ve `vpc`) ile adını doğrulayın. Kod beklenen adla dönmezse betik `WARN` yazar.

## 3. Bölge ve instance tipi

| Kontrol | Sonuç | Kanıt komutu |
|---|---|---|
| Bölge kursun desteklenen bölge listesinde mi? | | `installation-aws-regions.adoc` |
| Bölge hesabınızda etkin mi? | | `aws ec2 describe-regions --all-regions` |
| En az 3 AZ var mı? (`aws-default` için) | | `aws ec2 describe-availability-zones` |
| `m6i.xlarge` kullanılacak her AZ'de sunuluyor mu? | | `aws ec2 describe-instance-type-offerings` |
| `m6i.large` sunuluyor mu? (`aws-small`) | | aynı komut |
| Bölge `us-east-1` mi? (öyleyse EIP artışı zorunlu) | | — |

## 4. Ön kontrol betiği özeti

```text
aws-preflight: __ passed, __ warnings, __ failed
```

| FAIL / WARN satırı | Neden | Karar (bırak / küçük dosya / artış talebi / başka bölge) |
|---|---|---|
| | | |

## 5. Kota artış talebi (yalnızca gerekirse)

> **Uyarı:** Kota artışı kendi başına kaynak oluşturmaz ama daha büyük harcamanın önünü açar. Talep, onay kaydına ("C" satırı) yazılmadan açılmaz. Sonuçlanma süresi AWS'ye bağlıdır; kurulum gününe bırakmayın.

| Kota | Şu anki | İstenen | Talep tarihi | Talep kimliği (maskeli) | Durum |
|---|---|---|---|---|---|
| | | | | | |

## 6. Sonuç

- [ ] Seçilen dosya bu bölgeye sığıyor (`0 failed`).
- [ ] Sığmıyorsa karar yazıldı.
- [ ] Bu sayfanın doldurulmuş hali repo dışında saklanıyor.
