# Öğrenirken Notlarım — ENV-08 fiziksel bare metal

Bu dosya, [README.md](README.md) rehberini kendi donanımınızda uygularken tuttuğunuz notlar içindir. Takıldığınız yerler, gerçek süreler ve gerçek çıktılar burada toplanır; sonra rehbere ve M18 lablarına geri işlenir ve "Örnek çıktı"ların yerini alır.

## Kullanım kuralları

- Her fazı bitirdiğinizde ilgili bölümü doldurun. Boş bırakılan alan "denenmedi" demektir.
- **Gizli bilgi yazmayın:** pull secret, `kubeadmin` parolası, kubeconfig, token, BMC parolaları, SSH özel anahtarı.
- **Maskeleyin:** gerçek IP adresleri, alan adı, MAC adresleri, sunucu seri numaraları, cluster kimliği (cluster ID), Red Hat hesap/sistem kimlikleri. Örnek: `192.0.2.x`, `xx:xx:xx:xx:00:11`.
- Uzun gerçek çıktıları temizleyip `evidence/ENV-08/` altına dosya olarak koyun (ör. `evidence/ENV-08/preflight.txt`) ve burada yalnızca dosya adını yazın.

## Genel bilgiler

| Alan | Değer |
|---|---|
| Uygulama tarihi (başlangıç / bitiş) | |
| Topoloji (HA 3 + 2 / compact 3) | |
| Ağ varyantı (V2 HAProxy / V1 VIP) | |
| OpenShift sürümü (`openshift-install version`) | |
| Sunucu modelleri (maskelenmiş) | |
| Helper: fiziksel / VM, RHEL sürümü | |
| ISO ulaştırma yolu (BMC sanal medya / USB) | |
| Deneme/abonelik başlangıç ve bitiş tarihi | |

## Faz notları

Her faz için aynı alanlar kullanılır.

### Faz A — Donanım

- **Tarih:**
- **Süre:**
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:**
- **Takıldığım yer:**
- **Çözüm:**
- **Ek gözlemler:** (RAID ayarı, kök disk için kullandığım kalıcı yol türü, RHCOS'taki NIC adı canlı ortamdakiyle aynı mıydı, x86-64 düzeyi)

### Faz B — Ağ planı

- **Tarih:**
- **Süre:**
- **Takıldığım yer:**
- **Çözüm:**
- **Ek gözlemler:** (kurumsal DNS mi helper DNS mi, güvenlik duvarında açtırdığım adresler, proxy)

### Faz C — Red Hat hesabı, abonelik, pull secret

- **Tarih:**
- **Takıldığım yer:**
- **Çözüm:**
- **Ek gözlemler:** (deneme sayfasındaki gerçek adımlar ve düğme adları, denemenin neyi kapsadığı, pull secret sayfasının yolu)

### Faz D — Helper

- **Tarih:**
- **Süre:**
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:**
- **Takıldığım yer:**
- **Çözüm:**
- **Ek gözlemler:** (RHEL 10'da paket/servis adları, SELinux ile ilgili gördüğüm AVC kayıtları, `rhel9` istemcisi RHEL 10'da çalıştı mı)

### Faz E — Kurulum öncesi doğrulama

- **Tarih:**
- **`preflight-baremetal.sh` sonucu (geçen / uyarı / başarısız):**
- **Düzelttiğim hatalar:**
- **`evidence/` dosyası:**

### Faz F — Kurulum günü

- **Tarih:**
- **ISO dosya adı ve boyutu:**
- **ISO üretim süresi:**
- **`bootstrap-complete` süresi:**
- **`install-complete` süresi:**
- **Node açılış sırası ve gözlemler:**
- **Takıldığım yer:**
- **Çözüm:**
- **`evidence/` dosyaları:**

### Faz G — Kurulum sonrası

- **Tarih:**
- **`cluster-validate.sh` sonucu:**
- **Bekleyen CSR var mıydı, nasıl ele aldım:**
- **Hybrid Cloud Console'da cluster nasıl göründü:**
- **`evidence/` dosyası:**

### Faz H — Kapatma, yeniden kurulum, söküm

- **Tarih:**
- **Kapatma/açma sonrası gözlemler (CSR, node durumu):**
- **Yeniden kurulumda farklı yaptıklarım:**

## Rehbere geri işlenecekler

| # | Rehberdeki yer | Ne değişmeli | İşlendi mi |
|---|---|---|---|
| 1 | | | |
| 2 | | | |
| 3 | | | |

## "Doğrulanmalı" listesinden doğruladıklarım

| Madde (README "Doğrulama durumu" numarası) | Sonuç | Kaynak / kanıt |
|---|---|---|
| | | |
