# Öğrenirken Notlarım — `ENV-10 (AWS IPI)` kurulumu

Bu dosya, [aws-ipi.md](aws-ipi.md) rehberini kendiniz uygularken tuttuğunuz notlar içindir. Takıldığınız yerler, gerçek süreler, gerçek çıktılar ve gerçek maliyetler burada toplanır; sonra rehbere ve M17 lablarına geri işlenir ve rehberdeki "Örnek çıktı"ların yerini alır.

## Kullanım kuralları

- Her fazı bitirdiğinizde ilgili bölümü doldurun. Boş bırakılan alan "denenmedi" demektir.
- **Gizli bilgi yazmayın:** AWS erişim anahtarı ve gizli anahtar, pull secret, `kubeadmin` parolası, token, SSH özel anahtarı, `ccoctl` çıktısındaki özel anahtar.
- **Maskeleyin:** AWS hesap kimliği (`************1234` gibi), hesap takma adı, gerçek alan adı (`aws.example.com` yazın), IP adresleri (`203.0.113.x`), erişim anahtarı kimlikleri, e-posta adresleri. `infraID` ve `clusterID` gizli değildir ama hesabı tanımlar; isterseniz kısaltın.
- `.openshift_install.log` dosyası `kubeadmin` parolasını içerir; ondan parça alırken parolayı mutlaka silin.
- Uzun gerçek çıktıları temizleyip `evidence/ENV-10-aws-ipi/` altına dosya olarak koyun (ör. `evidence/ENV-10-aws-ipi/faz-c-preflight.txt`) ve burada yalnızca dosya adını yazın.
- Maliyeti tahminden değil, Billing and Cost Management → **Bills** / **Cost Explorer** sayfasındaki gerçek değerden yazın. Ücretler gecikmeli yansır; ertesi gün okuyun.

## Genel bilgiler

| Alan | Değer (maskeli) |
|---|---|
| Rehberi uygulama tarihi (başlangıç / bitiş) | |
| Bölge ve AZ sayısı | |
| OpenShift sürümü (`openshift-install version` ilk satırı) | |
| `install-config` varyantı (default / small / sts) | |
| İş istasyonu (crc-host / diğer) ve işletim sistemi | |
| Pricing Calculator tahmini (oturum / günlük, tarih) | |
| Gerçekleşen maliyet (hizmet bazında, tarih) | |

## Zaman çizelgesi

`~/ocp-install/aws-timeline.txt` dosyasından kopyalayın.

| Olay | UTC zaman | Süre |
|---|---|---|
| `create cluster` başladı | | |
| `Install complete!` | | |
| `destroy cluster` başladı | | |
| `Uninstallation complete!` | | |

## Faz notları

Her faz için aynı alanlar kullanılır.

### Faz 0 — Bütçe ve onay kapısı

- **Tarih:**
- **Süre:**
- **Takıldığım yer:**
- **Çözüm:**
- **Ek gözlemler:** (Budgets şablon ekranındaki gerçek alan adları; ilk bütçe bildiriminin ne kadar gecikmeyle geldiği; Budgets/CloudWatch için ücret görüp görmediğiniz)

### Faz A — AWS hesabını sıkılaştırma

- **Tarih:**
- **Süre:**
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:**
- **Takıldığım yer:**
- **Çözüm:**
- **Ek gözlemler:** (AWS CLI'nin RHEL 10'da sorunsuz kurulup kurulmadığı; IAM kullanıcılarının faturalandırma sayfalarına erişimi için gereken ayarın gerçek adı; erişim anahtarı ekranındaki seçenekler)

### Faz B — Alan adı ve Route 53

- **Tarih:**
- **Süre:**
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:**
- **Takıldığım yer:**
- **Çözüm:**
- **Maliyet:**
- **Ek gözlemler:** (NS delegasyonunun `dig @1.1.1.1` ile görünmesi ne kadar sürdü; üst alan adının DNS sağlayıcısındaki menü)

### Faz C — Bölge ve Service Quotas

- **Tarih:**
- **Süre:**
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:** (preflight çıktısı)
- **Takıldığım yer:**
- **Çözüm:**
- **Ek gözlemler:** (hesabınızdaki gerçek vCPU ve EIP kotaları; preflight'ın kota kodu uyarısı verip vermediği; kota artışı istendiyse ne kadar sürdü)

### Faz D — İş istasyonu

- **Tarih:**
- **Süre:**
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:**
- **Takıldığım yer:**
- **Çözüm:**
- **Ek gözlemler:** (RHEL 10'da genel `oc`/`ccoctl` arşivinin çalışıp çalışmadığı; `-rhel9-` varyantı gerekti mi; pull secret sayfasındaki gerçek düğme adları)

### Faz E — `install-config.yaml`

- **Tarih:**
- **Süre:**
- **Takıldığım yer:**
- **Çözüm:**
- **Ek gözlemler:** (`create manifests` ile incelediğiniz Machine/MachineSet'lerdeki tipler ve AZ'ler; STS seçildiyse `oc adm release extract` için `-a` gerekti mi)

### Faz F — Kurulum

- **Tarih:**
- **Süre:** (gerçek kurulum süresi)
- **Gerçek çıktı (temizlenmiş, parolasız) veya `evidence/` dosyası:**
- **Takıldığım yer:**
- **Çözüm:**
- **Maliyet:**
- **Ek gözlemler:** (logda gözlenen aşamalar ve zamanları; kök disk boyutu ve türü; küçük varyantta oluşan NAT gateway sayısı)

### Faz G — Erişim

- **Tarih:**
- **Takıldığım yer:**
- **Çözüm:**
- **Ek gözlemler:** (AWS'deki makine sayısı ile `oc get nodes` uyumu; Console sertifika uyarısı)

### Faz H — Günlük disiplin (yalnızca denendiyse hazırda bekletme)

- **Tarih:**
- **Takıldığım yer:**
- **Çözüm:**
- **Ek gözlemler:** (hazırda bekletme denendiyse: onay, etcd yedeği, bekleyen CSR sayısı, cluster'ın hazır olma süresi, makineler dururken faturada süren kalemler)

### Faz I — İmha ve fatura

- **Tarih:**
- **Süre:** (gerçek imha süresi; kaç kez çalıştırıldı)
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:** (orphan scan, I.6 sayıları)
- **Takıldığım yer:**
- **Çözüm:**
- **Maliyet:** (ertesi gün okunan gerçek değer)
- **Ek gözlemler:** (`destroy cluster` sonrası `metadata.json` ve `auth/` dosyaları gerçekten silindi mi; elle silmek zorunda kaldığınız kaynak; STS'de `ccoctl aws delete` çıktısı)

### Faz J — Sorun giderme

- **Karşılaştığım hata (maskeli ileti):**
- **Neden:**
- **Çözüm:**
- **Rehbere eklenmeli mi:**

## Rehbere geri işlenecekler

| Rehber bölümü | Ne değişmeli | Kanıt dosyası |
|---|---|---|
| | | |
