# Öğrenirken Notlarım — ENV-04 (GCP VM) libvirt içinde SNO

Bu dosya, [gcp-vm.md](gcp-vm.md) rehberini uygularken tuttuğunuz notlar içindir. Özellikle "`n2-standard-8` SNO'ya yetiyor mu?" sorusunun (T-139, K-I8) cevabı buradaki ölçümlerden çıkacak; sonuçlar rehbere, LAB-18-07'ye ve ortam stratejisine geri işlenir.

## Kullanım kuralları

- Her fazı bitirdiğinizde ilgili bölümü doldurun. Boş alan "denenmedi" demektir.
- **Gizli bilgi yazmayın:** pull secret, `kubeadmin` parolası, kubeconfig, token, SSH özel anahtarı.
- **Maskeleyin:** proje kimliği ve numarası, VM'in dış IP'si, cluster kimliği.
- Uzun çıktıları temizleyip `evidence/ENV-04-gcp/` altına koyun; burada yalnızca dosya adını yazın.
- Maliyeti **Billing → Reports** sayfasından gerçek değer olarak yazın (1–2 gün gecikmeli yansır).

## Genel bilgiler

| Alan | Değer |
|---|---|
| Uygulama tarihi | |
| Seçenek ve makine tipi (A `n2-standard-8` / B `n2-standard-16`) | |
| SNO ayarı (vCPU / bellek) | |
| OpenShift sürümü | |
| Veri diski (ad / boyut / tür) | |
| `crc-host`'un üst DNS çözücüsü | |

## A seçeneği yetti mi? (asıl soru)

| Soru | Cevap | Kanıt (`evidence/` dosyası) |
|---|---|---|
| Ön doğrulama 6 vCPU / 24 GiB ile geçti mi? | | |
| Kurulum tamamlandı mı? Toplam süre? | | |
| Kurulum sırasında en yüksek host bellek kullanımı (`free -g`) | | |
| Kurulum sırasında yük ortalaması (`uptime`) | | |
| SNO diskinin gerçek boyutu (`du -h /var/lib/libvirt/sno/sno0.qcow2`) | | |
| Kurulumdan 1 saat sonra ClusterOperator'lar sağlıklı mı? | | |
| Sonuç: A yeterli / B gerekli | | |

## Faz notları

### Faz A — Makine tipi

- **Tarih:**
- **`enableNestedVirtualization` makine tipi değişiminden sonra korundu mu:**
- **Takıldığım yer / çözüm:**

### Faz B — Veri diski

- **Tarih / süre:**
- **VM içindeki aygıt adı:**
- **Takıldığım yer / çözüm:**

### Faz C–D — Host hazırlığı ve libvirt ağı

- **Modüler libvirt servisleri kendiliğinden etkin miydi:**
- **İkinci adres (`192.168.100.10`) köprüye eklendi mi:**
- **Köprünün firewalld bölgesi ve varsayılan servisleri:**
- **Takıldığım yer / çözüm:**

### Faz E — DNS ve NTP

- **`/etc/dnsmasq.conf`'taki etkin satırlar:**
- **`verify-dns.sh` / `verify-ntp.sh` / `preflight-baremetal.sh` sonuçları:**
- **Takıldığım yer / çözüm:**

### Faz F–G — ISO ve kurulum

- **ISO dosya adı ve boyutu:**
- **RHCOS'taki NIC adı:**
- **`bootstrap-complete` süresi:**
- **`install-complete` süresi:**
- **`cluster-validate.sh` sonucu:**
- **Takıldığım yer / çözüm:**

### Faz H — Erişim

- **SOCKS tüneliyle `oc` ve Console çalıştı mı:**

### Faz I — Açma/kapama

- **Kapatma/açma süresi, bekleyen CSR'lar:**
- **8 saatlik sınır veya gece zamanlaması bir kurulumu kesti mi:**

### Faz J — Temizlik

- **Tarih:**
- **Kalan kaynak (disk) var mıydı:**
- **Maliyet (oturum başına / veri diski aylık):**

## Rehbere geri işlenecekler

| # | Rehberdeki yer | Ne değişmeli | İşlendi mi |
|---|---|---|---|
| 1 | | | |
| 2 | | | |
