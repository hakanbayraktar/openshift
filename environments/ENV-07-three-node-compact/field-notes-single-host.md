# Öğrenirken Notlarım — ENV-07 tek host (libvirt) provası

Bu dosya, [single-host-libvirt.md](single-host-libvirt.md) rehberini uygularken tuttuğunuz notlar içindir. Gerçek süreler, gerçek kaynak kullanımı ve takıldığınız yerler burada toplanır; sonra rehbere (özellikle boyut hesabına) ve M18 lablarına geri işlenir.

## Kullanım kuralları

- Her fazı bitirdiğinizde ilgili bölümü doldurun. Boş alan "denenmedi" demektir.
- **Gizli bilgi yazmayın:** pull secret, `kubeadmin` parolası, kubeconfig, token, SSH özel anahtarı.
- **Maskeleyin:** host'un genel IP'si, Google Cloud proje kimliği, Red Hat sistem kimlikleri, cluster kimliği.
- Uzun çıktıları temizleyip `evidence/ENV-07-single-host/` altına koyun; burada yalnızca dosya adını yazın.
- Google Cloud kullandıysanız maliyeti **Billing → Reports** sayfasından gerçek değer olarak yazın.

## Genel bilgiler

| Alan | Değer |
|---|---|
| Uygulama tarihi | |
| Host seçeneği (A fiziksel / B-C Google Cloud) ve modeli/makine tipi | |
| Host: iş parçacığı / RAM / disk türü ve boyutu | |
| Host işletim sistemi | |
| Topoloji ve ağ varyantı | |
| OpenShift sürümü | |
| RHEL 10 KVM konuk imajının gerçek dosya adı | |

## Ölçülen kaynak kullanımı (boyut hesabını düzeltmek için)

| Ölçüm | Kurulum sırasında (en yüksek) | Kurulumdan 1 saat sonra |
|---|---|---|
| Host `free -g` — kullanılan / kullanılabilir | | |
| Host yük ortalaması (`uptime`) | | |
| `/var/lib/libvirt/images` doluluk (`df -h`) | | |
| En büyük node qcow2 dosyasının gerçek boyutu (`du -h`) | | |

## Faz notları

### Faz A — Host

- **Tarih / süre:**
- **Takıldığım yer / çözüm:**
- **Ek gözlemler:** (modüler libvirt soketleri kendiliğinden etkin miydi; Google Cloud'da veri diskinin gerçek aygıt adı)

### Faz B — libvirt ağı

- **Tarih / süre:**
- **Takıldığım yer / çözüm:**

### Faz C — Helper

- **Tarih / süre:**
- **cloud-init ağ dosyası çalıştı mı (yoksa C.3 mü kullandım):**
- **`preflight-baremetal.sh` sonucu / `evidence/` dosyası:**
- **Takıldığım yer / çözüm:**

### Faz D–E — ISO ve node sanal makineleri

- **Tarih:**
- **ISO dosya adı ve boyutu:**
- **RHCOS'ta görülen NIC adı:**
- **Varsayılan ürün yazılımı (BIOS/UEFI; `virsh dumpxml` içinde `<loader>` var mı):**
- **Takıldığım yer / çözüm:**

### Faz F — İzleme ve erişim

- **`bootstrap-complete` süresi:**
- **`install-complete` süresi:**
- **`cluster-validate.sh` sonucu / `evidence/` dosyası:**
- **SOCKS tüneliyle Console erişimi çalıştı mı:**

### Faz G–H — Kopyalar, açma/kapama

- **Helper hazır kopyasına dönüş süresi:**
- **Cluster kapat/aç sonrası gözlemler (CSR, node durumu, geçen süre):**
- **`virsh snapshot-create-as` denediysem sonuç:**

### Faz I — Temizlik

- **Tarih:**
- **Kalan kaynak var mıydı:**

## Rehbere geri işlenecekler

| # | Rehberdeki yer | Ne değişmeli | İşlendi mi |
|---|---|---|---|
| 1 | | | |
| 2 | | | |
