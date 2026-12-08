# LAB-17-04 — Maliyet Çalışma Sayfası (doldurulacak şablon)

Bu sayfa, bir AWS IPI oturumunun maliyetini **tarihli ve kaynaklı** olarak tahmin etmek içindir. Kurs fiyat yazmaz: bütün fiyat hücreleri boştur. Her birim fiyatı yazarken o fiyatı okuduğunuz **resmî sayfanın adresini ve tarihini** aynı satıra yazmak zorunludur. Kullanım: [LAB-17-04](../../LAB-17-04-quota-cost-precheck.md).

> **Uyarı — Fiyatlar değişir:** AWS fiyatları bölgeye ve zamana göre değişir. Bu sayfayı her kurulum öncesinde yeniden doldurun; eski bir tarihin tutarına güvenmeyin.

> **Uyarı — Gizli bilgi ve paylaşım:** Doldurulmuş sayfayı repoya koymayın; hesap kimliği ve alan adı yazmayın. AWS Pricing Calculator'ın paylaşım bağlantısı (**Share**) herkese açık bir bağlantıdır; bağlantıyı bilen herkes tahmini görür. Repoya veya genel kanala koymayın.

## 1. Oturum varsayımları

| Alan | Değer |
|---|---|
| Fiyatların okunduğu tarih (UTC) | |
| Bölge | |
| Seçilen dosya | `aws-default` / `aws-small` |
| AZ sayısı | |
| Planlanan oturum süresi (kurulum + lab + imha), saat | |
| "Unutulursa" senaryosu | 24 saat |
| Para birimi | |

## 2. Kaynak satırları

"Adet" sütunu kursun hesabıdır (`architecture.md` T4). "Birim fiyat", "Birim", "Kaynak URL" ve "Okunma tarihi" sütunlarını siz doldurursunuz. "Oturum tutarı" = adet × birim fiyat × oturum saati (veya kullanıma göre); "Günlük tutar" = adet × birim fiyat × 24.

| # | Kaynak | Adet (`aws-default`) | Adet (`aws-small`) | Birim | Birim fiyat | Kaynak URL | Okunma tarihi | Oturum tutarı | Günlük tutar (unutulursa) | Makineler dursa ücret sürer mi? |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | EC2 control plane (`m6i.xlarge`) | 3 | 3 | instance-saat | | <https://aws.amazon.com/ec2/pricing/on-demand/> | | | | Hayır |
| 2 | EC2 worker | 3 × `m6i.xlarge` | 2 × `m6i.large` | instance-saat | | <https://aws.amazon.com/ec2/pricing/on-demand/> | | | | Hayır |
| 3 | EC2 bootstrap (`m6i.xlarge`, kısa süre) | 1 | 1 | instance-saat | | <https://aws.amazon.com/ec2/pricing/on-demand/> | | | — (kurulumda silinir) | — |
| 4 | EBS kök disk (`gp3`, 120 GiB, makine başına) | 6 (+ bootstrap kısa süre) | 5 (+ bootstrap) | GB-ay | | <https://aws.amazon.com/ebs/pricing/> | | | | **Evet** |
| 5 | NAT gateway | AZ başına 1 | 1 (kaynak koddan; gözlemle teyit edilecek) | saat + işlenen GB | | <https://aws.amazon.com/vpc/pricing/> | | | | **Evet** |
| 6 | Public IPv4 adresleri (NAT EIP'leri, yük dengeleyiciler ve diğerleri) | adet gözlenecek | adet gözlenecek | IP-saat | | <https://aws.amazon.com/vpc/pricing/> | | | | **Evet** |
| 7 | Network Load Balancer (API, iç + dış) | 2 | 2 | saat + kapasite birimi | | <https://aws.amazon.com/elasticloadbalancing/pricing/> | | | | **Evet** |
| 8 | Classic Load Balancer (router) | 1 | 1 | saat + işlenen GB | | <https://aws.amazon.com/elasticloadbalancing/pricing/> | | | | **Evet** |
| 9 | Route 53 public hosted zone (LAB-17-03) | 1 | 1 | zone-ay | | <https://aws.amazon.com/route53/pricing/> | | — (aylık) | — (aylık) | **Evet** (cluster silinse de) |
| 10 | Route 53 private hosted zone (installer) | 1 | 1 | zone-ay + sorgu | | <https://aws.amazon.com/route53/pricing/> | | | | **Evet** |
| 11 | S3 (image registry, geçici Ignition bucket'ı) | 2 | 2 | GB-ay + istek | | <https://aws.amazon.com/s3/pricing/> | | | | **Evet** |
| 12 | Veri aktarımı (internete çıkış, AZ'ler arası) | kullanıma bağlı | kullanıma bağlı | GB | | <https://aws.amazon.com/ec2/pricing/on-demand/> (Data Transfer bölümü) | | | | Kullanıma bağlı |
| 13 | İş istasyonu `crc-host` (Google Cloud, ayrı fatura) | 1 | 1 | saat | | ENV-01 rehberi, Google Cloud fiyat sayfası | | | | — |

> **Not — Route 53 ayrıntısı:** AWS fiyat sayfasına göre (2026-12-08 tarihinde okundu) oluşturulduktan sonraki 12 saat içinde silinen hosted zone ücretlendirilmez; aylık zone ücreti ise gün gün bölünmez. Kendi oturumunuzdan önce bu bilgiyi aynı sayfada yeniden okuyun.

> **Not — Public IPv4:** AWS bütün public IPv4 adreslerini (boştaki Elastic IP dahil) ücretlendirir. Bir kurulumun tam olarak kaç public IPv4 adresi kullandığı bu kursta henüz gözlenmedi; ilk gerçek kurulumda LAB-17-06'nın sayım adımıyla kaydedin.

## 3. Toplamlar

| | `aws-default` | `aws-small` |
|---|---|---|
| Oturum başına (planlanan saat) | | |
| Unutulursa, günlük | | |
| AWS Pricing Calculator ile karşılaştırma (tarih, bölge) | | |
| Fark ve olası nedeni | | |

## 4. Onay

| Alan | Değer |
|---|---|
| Onaylanan üst sınır (tutar + para birimi) | |
| Onaylayan (ad / rol) | |
| Onay tarihi | |
| Cluster en geç ne zaman imha edilecek | |
| İmha ve sıfır fatura kontrolünü kim yapacak | |

**Kural:** Onaylanan üst sınır boşsa veya 0 ise LAB-17-03'ün ücretli bölümüne ve LAB-17-06'ya geçilmez.

## 5. Oturum sonrası (LAB-17-08'den sonra doldurun)

| Alan | Değer |
|---|---|
| Gerçek açık kalma süresi (`aws-timeline.txt`: `start` → `destroy-end`) | |
| AWS Budgets / Cost Explorer'da görülen tutar (tarih) | |
| Tahminle fark ve nedeni | |
