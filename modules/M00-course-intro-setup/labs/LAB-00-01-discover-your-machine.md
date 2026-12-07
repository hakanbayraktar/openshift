# LAB-00-01 — Bilgisayarınızı Tanıyın (salt-okunur keşif)

Bu labda bilgisayarınızın kurs için önemli beş özelliğini salt-okunur komutlarla bulur, bir "makine kartı"na yazar ve hangi kurs ortamının size uygun olduğuna karar verirsiniz.

| | |
|---|---|
| **Modül** | M00 — Kursa Giriş ve Çalışma Ortamının Hazırlanması |
| **Seviye** | Seviye 0 |
| **Süre** | ~20 dk |
| **Uyumlu ortamlar** | Öğrenci bilgisayarı (Windows / macOS / Linux) |
| **Gerekli yetki** | Normal kullanıcı (yönetici gerekmez) |
| **Öğrenci başına ortam** | Kendi bilgisayarı |
| **Doğrulama durumu** | DOCUMENTED |

> **Not:** Bu lab **hiçbir şey kurmaz ve hiçbir ayarı değiştirmez.** Kullanacağınız komutların hepsi yalnızca bilgi okur. Tek "çıktı", kendi yazacağınız makine kartıdır.

## Amaç

Bu lab sonunda:

- Bilgisayarınızın işletim sistemini ve sürümünü, CPU mimarisini, işlemcisini ve fiziksel çekirdek sayısını, toplam RAM'ini, boş disk alanını ve donanım sanallaştırma durumunu komutlarla **belirleyebileceksiniz**.
- Bu bilgileri kurs ortamlarının gereksinimleriyle **karşılaştırıp** Seviye 0 ve Seviye 1 için çalışma ortamınızı **seçebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** 15 dk · **Temizlik:** 0 dk (temizlenecek bir şey yok) · **Karar ve not:** 3 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Önceki lab: yok. M00 ders notunun 5.4 ve 5.5 bölümlerini okumuş olmanız önerilir.
- [ ] Araçlar: işletim sisteminizle gelen terminal. Henüz başka bir şey kurmanız gerekmez.
- [ ] Makine kartını yazacağınız bir yer: kâğıt, not uygulaması veya düz metin dosyası. Kartı `LAB-00-03`'te kişisel GitHub reponuza taşıyacaksınız.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| Windows 10 / 11 | DOCUMENTED | `systeminfo` çıktısının etiketleri Türkçe Windows'ta Türkçedir; etiketlerin tam metni doğrulanmalı. |
| macOS (Apple Silicon ve Intel) | DOCUMENTED | Apple Silicon'da Intel'deki VT-x yerine Apple'ın Hypervisor çerçevesi kullanılır. |
| Linux (Fedora, RHEL ailesi, Ubuntu, Debian) | DOCUMENTED | `arm64` Linux'ta `vmx`/`svm` bayrakları yoktur; `/dev/kvm` kontrolü kullanılır. |

## Senaryo

Kursa başlamadan önce eğitmeniniz sizden bilgisayarınızın "kimlik kartını" istiyor: Podman'ı yerelde çalıştırabilecek misiniz, OpenShift Local'ı kendi bilgisayarınıza kurabilir misiniz, yoksa Developer Sandbox veya başka bir yol mu gerekecek? Bu soruların yanıtı beş bilgiye dayanır. Bu labda o beş bilgiyi toplayıp aşağıdaki karta yazacaksınız.

**Makine kartı şablonu** (kopyalayıp doldurun):

```text
MAKİNE KARTI
Tarih                         :
İşletim sistemi ve sürümü     :
CPU mimarisi                  :   (x86_64 / amd64 veya arm64 / aarch64)
İşlemci modeli                :
Fiziksel çekirdek sayısı      :
Toplam RAM (GB)               :
Boş disk (GB)                 :
Donanım sanallaştırma         :   (destekleniyor/açık, kapalı, bilinmiyor)
Kurumsal bilgisayar mı?       :   (evet/hayır; yönetici yetkim var/yok)
Seviye 0 için seçtiğim ortam  :
Seviye 1 için seçtiğim ortam  :
```

> **Dikkat:** Karta seri numarası, donanım UUID'si, bilgisayar adı, kullanıcı adı veya IP adresi **yazmayın**. Bu bilgiler kurs için gerekmez ve kartı ileride bir repoya koyacaksınız.

## Adımlar

### Adım 1 — Terminali açın

Komutları yazacağınız terminali açın.

#### Windows

Başlat menüsüne `PowerShell` yazın ve **Windows PowerShell**'i (veya **Terminal**'i) normal kullanıcı olarak açın. Bu labda "Yönetici olarak çalıştır" gerekmez.

#### macOS

`Cmd + Boşluk` ile Spotlight'ı açın, `Terminal` yazın ve Enter'a basın.

#### Linux

Uygulama menüsünden **Terminal** uygulamasını açın (birçok dağıtımda `Ctrl + Alt + T`).

**Doğrulama:** Terminalde yanıp sönen bir imleç ve önünde kısa bir istem (prompt) görüyorsunuz.

### Adım 2 — İşletim sistemi ve sürümü

Kurulum yolları ve desteklenen sürümler işletim sistemine bağlıdır.

#### Windows

```powershell
Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version, OSArchitecture
```

**Açıklama:** `Get-CimInstance`, Windows'un yönetim bilgilerini (WMI/CIM) okuyan PowerShell komutudur. `Win32_OperatingSystem` işletim sistemi bilgilerini içeren sınıftır. `|` (pipe) işareti çıktıyı bir sonraki komuta aktarır; `Select-Object` yalnızca istediğimiz alanları gösterir: `Caption` (sürüm adı), `Version` (yapı numarası), `OSArchitecture` (64 bit mi).

**Örnek çıktı:**

```text
Caption                  Version    OSArchitecture
-------                  -------    --------------
Microsoft Windows 11 Pro 10.0.26100 64-bit
```

> **Not:** Windows 11'in sürüm numarası da `10.0` ile başlar; hangi Windows olduğunu `Caption` alanından okuyun.

#### macOS

```bash
sw_vers
```

**Açıklama:** `sw_vers` (software version), macOS'un adını, sürümünü ve yapı numarasını yazdırır.

**Örnek çıktı:**

```text
ProductName:        macOS
ProductVersion:        15.x
BuildVersion:        24Xxxx
```

#### Linux

```bash
cat /etc/os-release
```

**Açıklama:** `cat` bir dosyanın içeriğini ekrana yazar. `/etc/os-release`, dağıtımın adını ve sürümünü içeren standart dosyadır. Karta `PRETTY_NAME` satırındaki değeri yazın.

**Örnek çıktı:**

```text
NAME="Fedora Linux"
VERSION="4x (Workstation Edition)"
ID=fedora
...
PRETTY_NAME="Fedora Linux 4x (Workstation Edition)"
```

**Doğrulama:** Kartınızdaki "İşletim sistemi ve sürümü" satırı dolu.

### Adım 3 — CPU mimarisi

Programların ve container image'larının işlemcinizin mimarisi için derlenmiş olması gerekir (ders notu 5.4).

#### Windows

```powershell
$env:PROCESSOR_ARCHITECTURE
```

**Açıklama:** `$env:` PowerShell'de ortam değişkenlerini okur. `PROCESSOR_ARCHITECTURE` Windows'un işlemci mimarisini tuttuğu değişkendir. `AMD64` = `x86_64`, `ARM64` = `arm64`.

**Örnek çıktı:**

```text
AMD64
```

#### macOS

```bash
uname -m
```

**Açıklama:** `uname` sistem bilgisini yazar; `-m` (machine) yalnızca donanım mimarisini gösterir. Apple Silicon Mac'lerde `arm64`, Intel Mac'lerde `x86_64` beklenir.

**Örnek çıktı:**

```text
arm64
```

> **Dikkat:** Apple Silicon bir Mac'te `x86_64` görüyorsanız terminaliniz büyük ihtimalle Rosetta (Intel öykünme katmanı) altında çalışıyordur. Adım 4'teki işlemci modeli "Apple M..." diyorsa durum budur. Bu durumda Finder'da Terminal uygulamasının "Bilgi Al" penceresindeki "Rosetta kullanarak aç" seçeneğini kapatıp terminali yeniden açın.

#### Linux

```bash
uname -m
```

**Açıklama:** macOS'taki ile aynıdır. `x86_64` veya `aarch64` (`arm64` ile aynı mimari) beklenir.

**Örnek çıktı:**

```text
x86_64
```

**Doğrulama:** Kartınızdaki "CPU mimarisi" satırında `x86_64`/`amd64` veya `arm64`/`aarch64` yazıyor.

### Adım 4 — İşlemci modeli ve fiziksel çekirdek sayısı

OpenShift Local gibi araçlar asgari *fiziksel* çekirdek sayısı ister. İşlemcilerin çoğu her fiziksel çekirdekte iki "mantıksal" işlemci gösterir; karta fiziksel sayıyı yazın.

#### Windows

```powershell
Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors
```

**Açıklama:** `Win32_Processor` işlemci bilgisini verir. `NumberOfCores` fiziksel çekirdek, `NumberOfLogicalProcessors` mantıksal işlemci sayısıdır.

**Örnek çıktı:**

```text
Name                                     NumberOfCores NumberOfLogicalProcessors
----                                     ------------- -------------------------
Intel(R) Core(TM) i7-xxxxU CPU @ x.xxGHz             4                         8
```

#### macOS

```bash
sysctl -n machdep.cpu.brand_string
sysctl -n hw.physicalcpu
```

**Açıklama:** `sysctl` çekirdek (kernel) değişkenlerini okur; `-n` yalnızca değeri, adını yazmadan gösterir. `machdep.cpu.brand_string` işlemci modelini, `hw.physicalcpu` fiziksel çekirdek sayısını verir.

**Örnek çıktı:**

```text
Apple M2
8
```

#### Linux

```bash
LC_ALL=C lscpu | grep -E "Model name|Socket\(s\)|Core\(s\) per socket"
```

**Açıklama:** `lscpu` işlemci bilgisini tablo halinde yazar. Başındaki `LC_ALL=C`, komutun bu seferlik İngilizce etiketlerle çalışmasını sağlar; sisteminiz Türkçe ise etiketler Türkçe çıkar ve aradığımız kalıplar eşleşmez. `grep -E` yalnızca verilen kalıplardan birine uyan satırları gösterir. Fiziksel çekirdek sayısı = `Socket(s)` × `Core(s) per socket`.

**Örnek çıktı:**

```text
Model name:            AMD Ryzen 7 xxxxU with Radeon Graphics
Core(s) per socket:    8
Socket(s):             1
```

**Doğrulama:** Kartınızda işlemci modeli ve fiziksel çekirdek sayısı yazıyor.

### Adım 5 — Toplam RAM ve boş disk

#### Windows

```powershell
[math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 1)
```

**Açıklama:** `Win32_ComputerSystem` sınıfının `TotalPhysicalMemory` alanı toplam belleği bayt olarak verir. `/ 1GB` gigabayta çevirir, `[math]::Round(..., 1)` virgülden sonra bir basamağa yuvarlar.

**Örnek çıktı:**

```text
15,7
```

```powershell
[math]::Round((Get-PSDrive C).Free / 1GB, 1)
```

**Açıklama:** `Get-PSDrive C`, C: sürücüsünün bilgisini verir; `.Free` boş alanı bayt olarak tutar.

**Örnek çıktı:**

```text
112,4
```

> **Not:** Ondalık ayırıcı Windows'un bölge ayarlarına bağlıdır: Türkçe bölge ayarında `15,7`, İngilizce (ABD) ayarında `15.7` görünür. İkisi de aynı değerdir.

#### macOS

```bash
echo "$(( $(sysctl -n hw.memsize) / 1024 / 1024 / 1024 )) GB"
df -h ~
```

**Açıklama:** `hw.memsize` toplam belleği bayt olarak verir. `$(( ... ))` shell'in aritmetik işlemidir; üç kez 1024'e bölerek gigabayta çeviririz. `df` (disk free) disk kullanımını gösterir; `-h` boyutları okunabilir birimlerle (G, M) yazar; `~` ev klasörünüzün bulunduğu diski seçer. Karta `Avail` sütunundaki değeri yazın.

**Örnek çıktı:**

```text
16 GB
Filesystem     Size   Used  Avail Capacity  ...  Mounted on
/dev/disk3s1  460Gi  210Gi  230Gi    48%    ...  /System/Volumes/Data
```

#### Linux

```bash
free -h
df -h ~
```

**Açıklama:** `free` bellek kullanımını gösterir; `-h` okunabilir birim kullanır. Karta `Mem:` satırındaki `total` değerini yazın. `df -h ~` ev klasörünüzün bulunduğu diskteki boş alanı (`Avail`) gösterir.

**Örnek çıktı:**

```text
               total        used        free      shared  buff/cache   available
Mem:            15Gi       4,2Gi       6,1Gi       512Mi       5,3Gi        10Gi
Swap:          8,0Gi          0B       8,0Gi
Filesystem      Size  Used Avail Use% Mounted on
/dev/nvme0n1p3  475G  180G  290G  39% /home
```

**Doğrulama:** Kartınızda toplam RAM ve boş disk değerleri gigabayt olarak yazıyor.

### Adım 6 — Donanım sanallaştırma desteği

Podman machine ve OpenShift Local sanal makine çalıştırır. İşlemcinin desteklemesi yetmez; özelliğin BIOS/UEFI'de **açık** olması da gerekir.

#### Windows

İki yoldan birini kullanın.

**Yol A — Görev Yöneticisi (en kolay):** `Ctrl + Shift + Esc` ile Görev Yöneticisi'ni açın → **Performans** sekmesi → **CPU**. Sağ alttaki listede **Sanallaştırma: Etkin** (İngilizce Windows'ta *Virtualization: Enabled*) yazmalıdır.

**Yol B — Komut:**

```powershell
systeminfo
```

**Açıklama:** `systeminfo` bilgisayarın ayrıntılı özetini yazar; birkaç saniye sürebilir. Çıktının **en sonundaki** Hyper-V bölümüne bakın. Microsoft'un dokümantasyonuna göre bu bölümdeki bütün maddeler "Evet/Yes" ise bilgisayar sanallaştırmayı destekler ve özellik açıktır. Bölümde "Bir hiper yönetici algılandı" (*A hypervisor has been detected*) yazıyorsa sanallaştırma zaten açık ve kullanılıyordur (örneğin WSL2 veya Hyper-V çalışıyordur).

**Örnek çıktı (İngilizce Windows, son satırlar):**

```text
Hyper-V Requirements:      VM Monitor Mode Extensions: Yes
                           Virtualization Enabled In Firmware: Yes
                           Second Level Address Translation: Yes
                           Data Execution Prevention Available: Yes
```

> **Not:** Türkçe Windows'ta bu satırların etiketleri Türkçedir (tam metin doğrulanmalı). Sıra aynıdır: "Bellenimde (firmware) sanallaştırma etkin" satırı en önemlisidir.

#### macOS

```bash
sysctl kern.hv_support
```

**Açıklama:** `kern.hv_support`, macOS'un Hypervisor çerçevesinin (sanal makine çalıştırma altyapısı) bu Mac'te kullanılabilir olup olmadığını gösterir. `1` = destekleniyor, `0` = desteklenmiyor. macOS'ta BIOS ayarı yoktur; destek varsa açıktır.

**Örnek çıktı:**

```text
kern.hv_support: 1
```

#### Linux

```bash
grep -cwE 'vmx|svm' /proc/cpuinfo
ls -l /dev/kvm
```

**Açıklama:** `/proc/cpuinfo` işlemci bilgisini içeren sanal bir dosyadır. Intel işlemcilerde `vmx`, AMD işlemcilerde `svm` bayrağı donanım sanallaştırma desteğini gösterir. `grep -cwE` bu bayrakları içeren satırları sayar: `-c` eşleşen satır sayısını verir, `-w` yalnızca tam kelime eşleşmelerini sayar, `-E` `vmx|svm` biçimindeki "ya da" kalıbına izin verir; `0`'dan büyük bir sayı desteği gösterir. `/dev/kvm` dosyasının var olması, Linux çekirdeğinin KVM sanallaştırma modülünün yüklü ve kullanılabilir olduğunu gösterir.

**Örnek çıktı:**

```text
8
crw-rw-rw-+ 1 root kvm 10, 232 Dec  7 09:12 /dev/kvm
```

> **Not:** `arm64` Linux'ta `vmx`/`svm` bayrakları yoktur; ilk komut `0` verir. Bu durumda yalnızca `/dev/kvm` kontrolüne bakın. Linux'unuz zaten bir sanal makinenin içinde çalışıyorsa (örneğin bir bulut sanal makinesi) iki kontrol de iç içe sanallaştırma açık değilse olumsuz sonuç verir.

**Doğrulama:** Kartınızdaki "Donanım sanallaştırma" satırında "destekleniyor/açık", "kapalı" veya "bilinmiyor" yazıyor.

> **Dikkat:** Sanallaştırma kapalı görünüyorsa bu labda **BIOS'a girip ayar değiştirmeyin.** Bu lab salt-okunurdur. Durumu karta yazın; açma işlemi `LAB-00-05` öncesinde, gerekirse BT ekibiniz veya eğitmeninizle birlikte yapılır.

### Adım 7 — Kartı gereksinimlerle karşılaştırın ve ortamınızı seçin

Kartınızı aşağıdaki tabloyla karşılaştırın. Tablodaki değerler 2026-12-07 tarihinde resmî kaynaklardan kontrol edilmiştir; güncel ve kesin değerler `versions.yaml` dosyasındadır. Ortamların ayrıntılı karşılaştırması `LAB_ENVIRONMENTS.md` dosyasında yer alacaktır (hazırlanıyor).

| Ortam | Ne gerekir? | Kaynak |
|---|---|---|
| Seviye 0: yerel Podman + `linux-lab` | Donanım sanallaştırma açık (macOS ve Windows'ta). Güncel Podman (6.x) Windows'ta Windows 11 ve WSL v2.5.1 veya üzerini, macOS'ta Apple Silicon ister; Podman 6.0 ile Windows 10 ve Intel Mac desteği kaldırıldı. Asgari RAM/disk değeri **doğrulanmalı**. | podman.io, Podman for Windows kılavuzu, Podman v6.0.0 sürüm notları |
| Seviye 0: Intel Mac'te Podman | Podman 5.8.x bakım çizgisi (sürüm `versions.yaml` → `tools.podman.maintenance_line`; destek süresi **doğrulanmalı**) veya bir Linux sanal makinesi. | Podman v6.0.0 sürüm notları, `versions.yaml` |
| Seviye 0: WSL2 içinde Linux | Windows 10 sürüm 2004 (yapı 19041) veya üzeri ya da Windows 11; donanım sanallaştırma açık. | Microsoft WSL kurulum sayfası |
| Seviye 1: ENV-00 Developer Sandbox | Güncel bir tarayıcı, internet ve telefon numarası. Donanım gereksinimi yok. | Developer Sandbox SSS |
| Seviye 1: ENV-01 (yerel) OpenShift Local | OpenShift ön ayarı: 4 fiziksel CPU çekirdeği, 10,5 GB **boş** bellek, 35 GB depolama. Windows 11 (tam güncel, Home hariç), macOS 15 veya üzeri, RHEL/CentOS/Fedora'nın son iki sürümü; Ubuntu ve Debian desteklenmez. | crc.dev kurulum sayfası |
| Seviye 1: ENV-01 (GCP VM) | Bilgisayarınızda yalnızca tarayıcı ve SSH istemcisi. **Ücretli**; desteklenmeyen/deneysel yapılandırma (ders notu 5.5). | `environments/ENV-01-openshift-local/gcp-vm-install.md` |

Karar için şu soruları sırayla yanıtlayın:

1. **Seviye 0:** Donanım sanallaştırma açık ve (Windows'taysanız) Windows 11 mi, (Mac'teyseniz) Apple Silicon mı? → Evet ise **yerel Podman + `linux-lab`**. Intel işlemcili bir Mac kullanıyorsanız → **Podman 5.8.x bakım çizgisi** (`LAB-00-05` Adım 2, macOS) veya bir **Linux VM**. Diğer durumlarda: Windows'ta WSL2 kullanabiliyor musunuz? → **WSL2**. Elinizde bir Linux bilgisayar veya sanal makine var mı? → **Linux VM**. Hiçbiri yoksa eğitmeninizle konuşun; ücretli GCP sanal makinesi bir seçenektir ama zorunlu değildir.
2. **Seviye 1:** Herkes **ENV-00** kullanır (ücretsiz). Ek olarak bilgisayarınız OpenShift Local asgarilerini karşılıyorsa **ENV-01 (yerel)** seçebilirsiniz. Karşılamıyorsa ve ek ortam istiyorsanız **ENV-01 (GCP VM)** seçeneği vardır (ücretli, isteğe bağlı).

Kararınızı kartın son iki satırına yazın.

> **Uyarı (maliyet):** Bu labda hiçbir bulut kaynağı oluşturmazsınız. GCP sanal makinesi yolunu seçmeniz yalnızca bir karardır; kurulumu ayrı kılavuzda ve sizin açık onayınızla yapılır.

**Doğrulama:** Kartınızın bütün satırları dolu.

## Doğrulama

Lab başarıyla tamamlandıysa:

- [ ] Makine kartınızda işletim sistemi/sürüm, CPU mimarisi, işlemci ve fiziksel çekirdek, toplam RAM, boş disk ve sanallaştırma durumu satırlarının **hepsi** dolu.
- [ ] Kartınızda seri numarası, bilgisayar adı, kullanıcı adı veya IP adresi **yok**.
- [ ] Kartı Adım 7'deki tabloyla karşılaştırdınız ve Seviye 0 ile Seviye 1 için seçtiğiniz ortamı yazdınız.
- [ ] Seçiminizin gerekçesini bir cümleyle söyleyebiliyorsunuz (örnek: "RAM'im 8 GB olduğu için OpenShift Local'ın 10,5 GB boş bellek şartını karşılamıyorum; Seviye 1'i ENV-00 ile yapacağım").

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| PowerShell'de `Get-CimInstance` "tanınmıyor" hatası veriyor | Komut, PowerShell yerine Komut İstemi'ne (`cmd.exe`) yazıldı | PowerShell'i veya Terminal'i açın; istem `PS C:\...>` ile başlamalıdır. |
| macOS'ta `uname -m` `x86_64` diyor ama Mac Apple Silicon | Terminal Rosetta altında çalışıyor | Adım 3'teki Dikkat kutusuna bakın. |
| Linux'ta `lscpu: command not found` | Asgari kurulumlu bir sistemde `util-linux` paketi eksik | `cat /proc/cpuinfo` ile işlemci bilgisini okuyun; bu labda paket kurmayın. |
| Linux'ta `ls: cannot access '/dev/kvm'` | KVM modülü yüklü değil, sanallaştırma BIOS'ta kapalı veya Linux bir sanal makinenin içinde | Karta "kapalı veya bilinmiyor" yazın; `LAB-00-05` öncesinde eğitmeninizle değerlendirin. |
| Windows'ta Görev Yöneticisi "Sanallaştırma: Devre dışı" diyor | BIOS/UEFI'de Intel VT-x / AMD-V kapalı | Karta "kapalı" yazın. Açmak için BIOS/UEFI ayarı gerekir (üreticiye göre adı değişir); kurumsal bilgisayarda BT ekibine danışın. |
| `systeminfo` çok uzun sürüyor | Komut ağ ve güncelleme bilgilerini de topluyor | Bekleyin veya Görev Yöneticisi yolunu kullanın. |

## Temizlik

Bu labda hiçbir şey oluşturulmadı, kurulmadı veya değiştirilmedi; temizlenecek kaynak yoktur. Terminali kapatabilirsiniz.

Makine kartınızı **silmeyin**: `LAB-00-03`'te kişisel reponuza, mini projede `hazirlik.md` dosyasına taşıyacaksınız.

## Challenge

OpenShift Local'ın asgari gereksinimi **toplam** değil **boş (kullanılabilir)** bellek üzerinden verilir. Kartınıza "Şu anki boş/kullanılabilir bellek (GB)" adında yeni bir satır ekleyin ve bu değeri kendi işletim sisteminizde bir komutla bulun. Ardından şu iki soruyu yanıtlayın:

1. Tarayıcınız ve editörünüz açıkken bu değer OpenShift Local'ın asgarisini karşılıyor mu?
2. Toplam RAM ile boş bellek arasındaki fark nereden geliyor?

**İpucu 1:** Linux'ta `free` çıktısında `free` ve `available` diye iki ayrı sütun var; hangisi "kullanılabilir" anlamına geliyor?
**İpucu 2:** Windows'ta `Win32_OperatingSystem` sınıfında boş bellekle ilgili bir alan bulunur. macOS'ta `top` komutunun tek seferlik çıktısında `PhysMem` satırına bakın.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre:** 20 dk yeterlidir; Windows'ta `systeminfo` beklemesi süreyi uzatabilir, Görev Yöneticisi yolunu önerin.
- Labın başında "bu lab hiçbir şey değiştirmez" cümlesini yüksek sesle söyleyin; kurumsal bilgisayarı olan öğrenciler rahatlar.
- En sık karışıklık: `AMD64`'ün "AMD işlemci" anlamına geldiğinin sanılması. `AMD64` = `x86_64` mimari adıdır; Intel işlemcilerde de görünür.
- Apple Silicon kullanıcılarında Rosetta altında açılmış terminal sık görülür; Adım 3'teki kontrolü birlikte yaptırın.
- Sanallaştırması kapalı çıkan öğrencileri bir listeye alın; `LAB-00-05`'ten önce çözülmesi gerekir. BIOS'a sınıfta, eğitmen gözetiminde ve yalnızca öğrencinin kendi bilgisayarında girilir.
- Sınıfın makine kartı özetini (kaç kişi `arm64`, kaç kişi 8 GB altı) tahtaya yazmak, ortam haritasını (README 5.5) somutlaştırır. Öğrenci adlarını kaydetmeyin.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-07 |
| Ortam | — (henüz çalıştırılmadı) |
| Ürün sürümleri | — |
| Kanıt | — (`evidence/LAB-00-01/` henüz yok) |

## Kaynaklar

- Hyper-V gereksinimleri ve `systeminfo` kontrolü — <https://learn.microsoft.com/en-us/virtualization/hyper-v-on-windows/reference/hyper-v-requirements> (2026-12-07)
- OpenShift Local gereksinimleri — <https://crc.dev/docs/installing/> (2026-12-07)
- Podman for Windows kılavuzu (önkoşullar) — <https://github.com/containers/podman/blob/main/docs/tutorials/podman-for-windows.md> (2026-12-07)
- Podman v6.0.0 sürüm notları (Intel Mac ve Windows 10 desteğinin kaldırılması) — <https://github.com/containers/podman/releases/tag/v6.0.0> (2026-12-07)
- WSL kurulumu (önkoşullar) — <https://learn.microsoft.com/en-us/windows/wsl/install> (2026-12-07)
