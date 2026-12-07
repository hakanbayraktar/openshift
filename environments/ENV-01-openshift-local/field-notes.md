# Öğrenirken Notlarım — GCP kurulumu

Bu dosya, [gcp-vm-install.md](gcp-vm-install.md) rehberini kendiniz uygularken tuttuğunuz notlar içindir. Takıldığınız yerler, gerçek süreler, gerçek çıktılar ve gerçek maliyetler burada toplanır; sonra rehbere geri işlenir ve rehberdeki "Örnek çıktı"ların yerini alır.

## Kullanım kuralları

- Her fazı bitirdiğinizde ilgili bölümü doldurun. Boş bırakılan alan "denenmedi" demektir.
- **Gizli bilgi yazmayın:** pull secret, Red Hat parolası, `kubeadmin` parolası, token, SSH özel anahtarı.
- **Maskeleyin:** proje kimliği ve numarası, Google Grubu e-postası, IP adresleri, Red Hat sistem kimliği, kullanıcı adı. Örnek: `ornek-proje-XXXXXX`, `203.0.113.x`.
- Uzun gerçek çıktıları temizleyip `evidence/ENV-01-gcp/` altına dosya olarak koyun (ör. `evidence/ENV-01-gcp/faz-d-host-checks.txt`) ve burada yalnızca dosya adını yazın.
- Maliyeti Console'daki **Billing** → **Reports** sayfasından okuyun; tahmin değil, gerçek değeri yazın. Ücretler 1–2 gün gecikmeli yansır.

## Genel bilgiler

| Alan | Değer |
|---|---|
| Rehberi uygulama tarihi (başlangıç / bitiş) | |
| Bölge / zone | |
| Makine tipi / fiyatlandırma modeli (on-demand / Spot) | |
| Host işletim sistemi ve sürümü (`cat /etc/os-release`) | |
| Kullanılan imaj adı ve ailesi (B.0 çıktısı) | |
| Disk boyutu | |
| OpenShift Local sürüm(ler)i | |
| `gcloud` çalıştırılan yer (Cloud Shell / Mac) | |
| Mac'ten erişim yolu (Yol A / Yol B) | |

## Faz notları

Her faz için aynı alanlar kullanılır.

### Faz A — Google Cloud projesi, gcloud ve Red Hat Cloud Access

- **Tarih:**
- **Süre:**
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:**
- **Takıldığım yer:**
- **Çözüm:**
- **Maliyet:**
- **Ek gözlemler:** (kota değerleri: `CPUS_ALL_REGIONS`, `N2_CPUS`, `PREEMPTIBLE_CPUS`; bütçe ayarı — krediler hariç mi, dönem; BYOS seçildiyse Cloud Access bağlantısının gerçekte ne kadar sürdüğü ve Developer Subscription'ın Cloud Access ürün listesinde nasıl göründüğü)

### Faz B — VM oluşturma

- **Tarih:**
- **Süre:**
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:**
- **Takıldığım yer:**
- **Çözüm:**
- **Maliyet:**
- **Ek gözlemler:** (kullanılan imajın gerçek adı ve ailesi — PAYG `rhel-10` veya BYOS; `describe` çıktısındaki alan adları)

### Faz C — Otomatik durdurma

- **Tarih:**
- **Süre:**
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:**
- **Takıldığım yer:**
- **Çözüm:**
- **Maliyet:**
- **Ek gözlemler:** (VM gerçekte kaçta durdu?)

### Faz D — Bağlanma ve host hazırlığı

- **Tarih:**
- **Süre:**
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:**
- **Takıldığım yer:**
- **Çözüm:**
- **Maliyet:**
- **Ek gözlemler:** (`vmx` sayısı; x86-64-v3 çıktısı; PAYG'de `dnf repolist` çıktısı, BYOS'ta `subscription-manager` çıktısı ve `attach` gerekip gerekmediği; kök dosya sistemi 150 GB'a büyüdü mü; `virtqemud.socket` durumu; yeniden başlatma sonrası IAP 4003 görüldü mü)

### Faz E — OpenShift Local kurulumu ve `crc setup`

- **Tarih:**
- **Süre:** (indirme + `crc setup` ayrı ayrı)
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:**
- **Takıldığım yer:**
- **Çözüm:**
- **Maliyet:**
- **Ek gözlemler:** (`du -sh ~/.crc/cache` ve `ls -lh ~/.crc/cache` çıktısı — açılmış bundle boyutu; RHEL 10'da `crc setup` sorunsuz geçti mi?)

### Faz F — Pull secret ve `crc start`

- **Tarih:**
- **Süre:** (`crc start` başlangıcından `Started the OpenShift cluster` satırına kadar)
- **Gerçek çıktı (temizlenmiş, parola maskelenmiş) veya `evidence/` dosyası:**
- **Takıldığım yer:**
- **Çözüm:**
- **Maliyet:**
- **Ek gözlemler:** (`crc status` çıktısı; `df -h /`)

### Faz G — İlk giriş (VM ve Mac)

- **Tarih:**
- **Süre:**
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:**
- **Takıldığım yer:**
- **Çözüm:**
- **Maliyet:**
- **Ek gözlemler:** (`crc-admin`/`crc-developer` bağlam adları; `oc login` `socks5h` ile çalıştı mı; Console girişi ve OAuth yönlendirmesi; Firefox mi Chrome mu; kendi Route adınız VM'in `/etc/hosts` dosyasına otomatik eklendi mi)

### Faz H — Günlük düzen ve sürüm geçişi

- **Tarih:**
- **Süre:** (günlük açılış: VM başlatma → `crc start` → Console açık; H.5 geçişi ayrı)
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:**
- **Takıldığım yer:**
- **Çözüm:**
- **Maliyet:** (oturum başına gerçek tutar)
- **Ek gözlemler:** (SSH oturumu kapanınca cluster erişilebilir kaldı mı — linger; 4.22 ↔ 5.0 geçişinde `crc config` ayarları korundu mu; ikinci bundle'dan sonra disk durumu)

### Faz I — Karşılaştığım sorunlar

| Tarih | Belirti | Neden | Çözüm | Rehbere eklensin mi? |
|---|---|---|---|---|
| | | | | |

### Faz J — Temizlik

- **Tarih:**
- **Süre:**
- **Gerçek çıktı (temizlenmiş) veya `evidence/` dosyası:** (J.3'teki boş listeler)
- **Takıldığım yer:**
- **Çözüm:**
- **Maliyet:** (temizlikten 1–2 gün sonra günlük harcama sıfır mı?)
- **Ek gözlemler:** (`subscription-manager unregister` yapıldı mı)

## Maliyet özeti

| Dönem | Çalışma saati | Gerçek tutar (Billing Reports) | Not |
|---|---|---|---|
| | | | |

## Rehbere geri bildirim

Rehberde düzeltilmesi, eklenmesi veya çıkarılması gerekenler:

-
