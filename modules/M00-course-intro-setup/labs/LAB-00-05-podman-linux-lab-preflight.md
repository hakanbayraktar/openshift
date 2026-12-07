# LAB-00-05 — Podman, `linux-lab` ve Hazırlık Kontrolü

Bu labda Podman'ı kurar, bir test container'ı çalıştırır, M01–M02'de kullanacağınız `linux-lab` ortamını başlatır ve bütün hazırlığınızı önce elle, sonra ön kontrol betiğiyle doğrularsınız.

| | |
|---|---|
| **Modül** | M00 — Kursa Giriş ve Çalışma Ortamının Hazırlanması |
| **Seviye** | Seviye 0 |
| **Süre** | ~30 dk (indirme ve Podman machine hazırlama beklemesi hariç) |
| **Uyumlu ortamlar** | Öğrenci bilgisayarı (Windows / macOS / Linux); alternatif: WSL2 veya herhangi bir Linux VM (GCP VM dahil) |
| **Gerekli yetki** | Yerel yönetici (yalnızca Podman ve WSL kurulumu için); Podman'ın kendisi normal kullanıcıyla (rootless) çalışır |
| **Öğrenci başına ortam** | Kendi bilgisayarı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- İşletim sisteminize Podman'ı **kurabilecek**, macOS ve Windows'ta Podman machine'i **oluşturup başlatabileceksiniz**.
- Bir test container'ı **çalıştırarak** Podman'ın çalıştığını **doğrulayabileceksiniz**.
- `linux-lab` ortamını **başlatabilecek**, içine **girebilecek**, **durdurabilecek** ve **sıfırlayabileceksiniz**.
- Hazırlık kontrollerini önce elle, sonra ön kontrol betiğiyle **tamamlayıp** sonucu eğitmeninize **iletebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli + challenge
- **Hazırlık:** 5 dk (elle ön kontroller) · **Uygulama:** 20 dk · **Temizlik:** 5 dk
- **Uzun bekleme:** Podman kurulum dosyasının indirilmesi; macOS ve Windows'ta `podman machine init` komutunun Podman machine işletim sistemi image'ını indirmesi; `linux-lab` image'ının ilk indirilmesi. İnternet hızınıza göre bu beklemeler labın süresini belirgin biçimde uzatabilir.
- Windows'ta WSL ilk kez kuruluyorsa bilgisayarın yeniden başlatılması gerekir.
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-00-01`: makine kartınızda donanım sanallaştırma durumu yazılı.
- [ ] `LAB-00-02`: terminal ve editör hazır.
- [ ] `LAB-00-03`: kurs reposu `~/openshift-calisma` altına klonlandı (Adım 9'daki ön kontrol betiği oradan çalıştırılır).
- [ ] Kurulum için yönetici yetkisi.
- [ ] `linux-lab` image adı (`LINUX_LAB_IMAGE`): Sınıftaysanız eğitmeniniz verir. Kendi başınıza çalışıyorsanız Adım 6'daki Dikkat kutusunu okuyun.

> **Dikkat — Kurumsal bilgisayar:** WSL'i etkinleştirmek, Podman kurmak veya BIOS'ta sanallaştırmayı açmak BT onayı gerektirebilir. Politikayı aşmaya çalışmayın; "Alternatif yol" bölümüne bakın veya eğitmeninizle konuşun.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| Windows 11 + WSL2 | DOCUMENTED | Güncel Podman for Windows kılavuzu Windows 11, açık donanım sanallaştırma ve WSL v2.5.1 veya üzerini ister. Kurulum programı WSL'i otomatik kurmaz. |
| Windows 10 | DOCUMENTED (yalnızca alternatif yol) | Podman 6.0 ile Windows 10 desteği kaldırıldı (v6.0.0 sürüm notları). WSL2 içindeki Linux'a Podman kurmak doğrulanmalı. |
| macOS (Apple Silicon) | DOCUMENTED | Resmî yol `.pkg` kurulum paketidir; Homebrew önerilmez. Podman machine gerekir. |
| macOS (Intel) | DOCUMENTED (bakım çizgisi veya alternatif yol) | Podman 6.0 ile Intel Mac desteği kaldırıldı (v6.0.0 sürüm notları). Podman 5.8.x bakım çizgisi (`versions.yaml` → `tools.podman.maintenance_line`; destek süresi doğrulanmalı) veya alternatif yol. |
| Linux (Fedora, RHEL ailesi, Ubuntu, Debian) | DOCUMENTED | Podman machine gerekmez. Dağıtım deposundaki Podman sürümü eski olabilir. |
| `linux-lab` (her ortamda) | DOCUMENTED | Image adı, `arm64` desteği ve rootless çalışmada systemd davranışı doğrulanmalı. |

## Senaryo

M01 ve M02'de herkes aynı Linux ortamında çalışacak. Bu ortamı her işletim sisteminde aynı şekilde sağlamak için Podman kullanıyoruz. Bu labda:

1. Hazırlığınızı **elle** kontrol edecek,
2. Podman'ı kurup bir test container'ı çalıştıracak,
3. `linux-lab` ortamını oluşturup içine girecek,
4. Bütün kontrolleri bir **ön kontrol (preflight) betiğiyle** tekrarlayacaksınız.

```mermaid
flowchart TB
    subgraph PC[Bilgisayarınız]
        CLI[podman komutu<br/>terminalde]
        subgraph VM[Podman machine — yalnızca macOS / Windows]
            H[test container'ı<br/>quay.io/podman/hello]
            L[linux-lab]
        end
    end
    CLI --> VM
    REG[(Registry<br/>quay.io ve diğerleri)] -- image indirme --> VM
```

Linux'ta "Podman machine" kutusu yoktur; container'lar doğrudan bilgisayarınızda çalışır.

Oluşturulacaklar: Podman kurulumu; (macOS/Windows) `podman-machine-default` adlı Podman machine; `quay.io/podman/hello` image'ı (temizlikte silinir); `linux-lab` container'ı ve image'ı (temizlikte **durdurulur ama silinmez**).

## Adımlar

### Adım 1 — Elle ön kontroller

Bir şey kurmadan önce ortamınızın hazır olup olmadığını kontrol edin. Bu kontrolleri Adım 8'de bir tabloya yazacaksınız.

**1a. Donanım sanallaştırma:** `LAB-00-01` makine kartınıza bakın. macOS ve Windows'ta "kapalı" yazıyorsa Podman machine çalışmaz. Önce sanallaştırmayı açmanız (BIOS/UEFI ayarı; gerekirse BT ekibi veya eğitmeninizle) ya da "Alternatif yol" bölümünü kullanmanız gerekir. Linux'ta Podman sanallaştırma gerektirmez.

**1b. Windows'ta WSL durumu:**

#### Windows

```powershell
wsl --status
wsl --version
```

**Açıklama:** `wsl --status` WSL'in kurulu olup olmadığını ve varsayılan sürümü gösterir. `wsl --version` WSL'in kendi sürüm numarasını yazar; Podman için WSL sürümünün 2.5.1 veya üzeri olması gerekir. `wsl --version` sürüm yerine yardım metni yazdırıyorsa elinizde çok eski bir WSL vardır; aşağıdaki `wsl --update` komutuyla güncelleyin (bu davranış doğrulanmalı).

**Örnek çıktı:**

```text
WSL version: 2.x.x.x
Kernel version: 6.x.x.x-x
...
```

- WSL hiç kurulu değilse veya komut tanınmıyorsa: **Yönetici olarak** bir PowerShell açın ve iki komuttan birini çalıştırın, ardından bilgisayarı yeniden başlatın.

  WSL'i **yalnızca Podman için** kuruyorsanız (Podman kendi Linux dağıtımını getirir):

```powershell
wsl --install --no-distribution
```

  WSL'i M01–M02 için "Alternatif yol" olarak da kullanmak istiyorsanız (varsayılan Ubuntu dağıtımıyla birlikte):

```powershell
wsl --install
```

**Açıklama:** `wsl --install`, WSL için gereken Windows özelliklerini etkinleştirir ve varsayılan olarak bir Ubuntu dağıtımı kurar. `--no-distribution` seçeneği WSL'i kurar ama hiçbir Linux dağıtımı eklemez. Microsoft'a göre Windows 10 sürüm 2004 (yapı 19041) veya üzeri ya da Windows 11 gerekir; ancak güncel Podman Windows 11 ister. Kurulumdan sonra yeniden başlatma şarttır. Ubuntu kurduysanız ilk açılışta sizden bir Linux kullanıcı adı ve parolası ister; bunları not edin (bu parola Windows parolanızdan bağımsızdır).

- WSL kurulu ama sürümü eskiyse:

```powershell
wsl --update
```

#### macOS ve Linux

Bu alt adım yalnızca Windows içindir; atlayın.

**1c. Ağ erişimi:** Podman'ın image indireceği ve kurs boyunca kullanılacak adreslere erişebildiğinizi kontrol edin.

#### Windows

```powershell
curl.exe -sI https://quay.io
curl.exe -sI https://registry.access.redhat.com
curl.exe -sI https://github.com
curl.exe -sI https://developers.redhat.com
```

#### macOS ve Linux

```bash
curl -sI https://quay.io
curl -sI https://registry.access.redhat.com
curl -sI https://github.com
curl -sI https://developers.redhat.com
```

**Açıklama:** `curl` bir web adresine istek gönderir. `-s` (silent) ilerleme çubuğunu gizler, `-I` yalnızca yanıtın başlık satırlarını ister. Windows'ta `curl.exe` yazmak, PowerShell'in kendi web komutu yerine gerçek `curl` programının çalışmasını sağlar. Her adres için ilk satırda `HTTP/` ile başlayan bir yanıt görmeniz, o adrese ulaşabildiğinizi gösterir. Yanıtın `200`, `301` veya `302` olması fark etmez.

**Örnek çıktı:**

```text
HTTP/2 200
server: ...
...
```

Beklenen: Dört adres için de `HTTP/` ile başlayan bir satır. Komut uzun süre bekleyip hata veriyorsa (`Could not resolve host`, `Connection timed out`) ağınız bu adresi engelliyor olabilir; kurumsal ağdaysanız BT ekibinize danışın.

**Doğrulama:** Sanallaştırma durumunuzu biliyorsunuz; (Windows) `wsl --version` 2.5.1 veya üzerini gösteriyor; dört adrese erişebiliyorsunuz.

### Adım 2 — Podman'ı kurun

#### Windows

1. <https://podman.io/> sitesindeki indirme bağlantısından veya Podman'ın GitHub sürüm sayfasından (<https://github.com/containers/podman/releases>) **en son kararlı** sürümün Windows kurulum dosyasını (`.msi`) indirin.
2. Kurulum dosyasını çalıştırın. Kurulum kapsamı sorulursa: **kullanıcı kapsamı (user scope)** yönetici yetkisi istemez; **makine kapsamı (machine scope)** ister. İkisi de bu kurs için uygundur.
3. Sağlayıcı (provider) sorulursa **WSL** seçin. (Hyper-V yalnızca Windows Pro/Enterprise/Education'da vardır ve bu kursta kullanılmaz.)
4. Kurulum bitince **yeni** bir PowerShell penceresi açın.

#### macOS

1. <https://podman.io/> sitesindeki indirme bağlantısından veya GitHub sürüm sayfasından (<https://github.com/containers/podman/releases>) **en son kararlı** sürümün macOS kurulum paketini (`.pkg`) indirin. Bu yol **Apple Silicon** (M serisi) Mac'ler içindir.
2. Paketi açın ve kurulum adımlarını izleyin. Kurulum sırasında Mac parolanız istenir.
3. Kurulum bitince Terminal'i kapatıp yeniden açın.

> **Not:** Podman projesi macOS'ta Homebrew ile kurulumu **önermez**; Homebrew topluluk tarafından bakılan bir paket yöneticisi olduğu için kurulumun kararlılığını garanti edemediklerini belirtir. Bu kurs resmî kurulum paketini kullanır.

> **Dikkat — Intel işlemcili Mac:** Podman 6.0 ile Intel Mac desteği kaldırılmıştır; en son sürümün paketi Intel Mac'te çalışmaz. İki seçeneğiniz var: (1) GitHub sürüm sayfasından Podman'ın **5.8.x bakım çizgisindeki** sürümün macOS paketini kurmak (kurs için doğrulanan sürüm `versions.yaml` dosyasında `tools.podman.maintenance_line` altında yazılıdır; bu çizginin Intel Mac'te ne kadar süre güncelleme alacağı doğrulanmalı), (2) Seviye 0'ı bir Linux sanal makinesinde yapmak ("Alternatif yol" bölümü). `LAB-00-01` Adım 6'daki makine kartınızda işlemci modeli "Intel" diyorsa bu durum sizin içindir.

#### Linux

Fedora, CentOS Stream, RHEL ailesi:

```bash
sudo dnf -y install podman
```

Ubuntu, Debian:

```bash
sudo apt-get update
sudo apt-get -y install podman
```

**Açıklama:** Podman dağıtımın kendi deposundan kurulur. `sudo` yalnızca kurulum için gereklidir; Podman'ı bundan sonra **normal kullanıcınızla, `sudo` olmadan** kullanacaksınız (rootless çalışma). RHEL'de Podman, Red Hat'in kendi dokümantasyonundaki yöntemle (abonelikli depolardan) kurulur.

> **Not:** Podman Desktop adında grafik bir arayüz de vardır. İsteğe bağlıdır; bu kurs komut satırını kullanır.

**Doğrulama (üç işletim sisteminde de):**

```shell
podman --version
```

**Örnek çıktı:**

```text
podman version x.y.z
```

Beklenen: `podman version` ile başlayan bir satır. Sürüm numarasını makine kartınıza ekleyin (mini projede kullanılacak).

### Adım 3 — (macOS ve Windows) Podman machine'i oluşturun ve başlatın

Container'lar Linux çekirdeği gerektirdiği için macOS ve Windows'ta Podman önce küçük bir Linux sanal makinesi oluşturur (ders notu 5.10). **Linux kullanıyorsanız bu adımı atlayın.**

#### Windows ve macOS

```shell
podman machine init
```

**Açıklama:** `podman machine init`, varsayılan adla (`podman-machine-default`) yeni bir Podman machine oluşturur. Bunun için Podman machine işletim sistemi image'ını internetten indirir; bu **uzun bekleme** gerektiren adımdır. Windows'ta sanal makine WSL üzerinde oluşturulur. Varsayılan CPU, bellek ve disk değerleri bu kurs için yeterli olmalıdır (doğrulanmalı); değiştirmeyin.

**Örnek çıktı:**

```text
Looking up Podman Machine image at quay.io/podman/machine-os:x.y to create VM
...
Machine init complete
To start your machine run:

    podman machine start
```

```shell
podman machine start
```

**Açıklama:** `podman machine start`, oluşturulan sanal makineyi başlatır. Birkaç saniye ile bir dakika arası sürebilir.

**Örnek çıktı:**

```text
Starting machine "podman-machine-default"
...
Machine "podman-machine-default" started successfully
```

**Doğrulama:**

```shell
podman machine list
```

**Örnek çıktı:**

```text
NAME                     VM TYPE     CREATED        LAST UP            CPUS        MEMORY      DISK SIZE
podman-machine-default*  ...         2 minutes ago  Currently running  ...         ...         ...
```

Beklenen: `LAST UP` sütununda `Currently running`.

> **Dikkat:** Bilgisayarınızı yeniden başlattığınızda Podman machine kapanır. macOS ve Windows'ta **her çalışma oturumunun başında** `podman machine start` çalıştırmanız gerekir. `podman machine init` ise yalnızca **bir kez** çalıştırılır.

### Adım 4 — Podman'ın çalıştığını doğrulayın

```shell
podman info
```

**Açıklama:** `podman info`, Podman'ın bağlandığı sistemin ayrıntılı bilgisini (işletim sistemi, mimari, depolama, rootless çalışıp çalışmadığı) yazdırır. Komutun hata vermeden uzun bir çıktı üretmesi, Podman'ın container çalıştırmaya hazır olduğunu gösterir.

**Örnek çıktı (kısaltılmış):**

```text
host:
  arch: arm64
  ...
  os: linux
  ...
  security:
    rootless: true
...
version:
  ...
  Version: x.y.z
```

Beklenen: Hata yok; `host:` bölümünde `os: linux`. (macOS ve Windows'ta da `linux` görürsünüz, çünkü Podman machine'in içindeki Linux'u raporlar.) `arch` değeri makine kartınızdaki mimariyle uyumlu olmalı.

### Adım 5 — Test container'ını çalıştırın

Podman projesinin yayımladığı küçük bir test image'ını çalıştıracaksınız. Bu image `x86_64` ve `arm64` mimarileri için yayımlanmıştır.

```shell
podman run --rm quay.io/podman/hello
```

**Açıklama:**

- `podman run`, bir image'dan yeni bir container oluşturup çalıştırır. Image bilgisayarınızda yoksa önce indirir (pull).
- `--rm`, container işini bitirip kapandığında container'ı otomatik olarak siler. Böylece geride iz kalmaz (image ise silinmez; temizlikte sileceğiz).
- `quay.io/podman/hello` image'ın tam adıdır: `quay.io` registry'nin (image deposunun) adresi, `podman` hesap/organizasyon adı, `hello` image'ın adı. Image, registry ve container kavramlarını M03'te ayrıntısıyla öğreneceksiniz.

**Örnek çıktı (kısaltılmış):**

```text
Trying to pull quay.io/podman/hello:latest...
Getting image source signatures
Copying blob ...
Writing manifest to image destination
!... Hello Podman World ...!
...
```

Beklenen: İndirme satırlarının ardından Podman'ın karşılama mesajı. Komut bittikten sonra terminal istemi geri gelir.

**Doğrulama:**

```shell
podman images
```

Beklenen: Listede `quay.io/podman/hello` satırı var. `podman ps -a` çıktısında ise bu container **yok** (`--rm` sayesinde silindi).

### Adım 6 — `linux-lab` ortamını oluşturun

`linux-lab`, M01–M02'de kullanacağınız hafif Linux ortamıdır (ders notu 5.10).

> **Dikkat — doğrulanmalı:** `linux-lab` için kullanılacak image'ın adı **henüz kesinleşmedi**. Kurs, bu image'ı veya onu oluşturan `Containerfile`'ı `scripts/linux-lab/` altında sağlayacaktır (hazırlanıyor). Aşağıdaki komutlarda image adı `LINUX_LAB_IMAGE` değişkeninde tutulur. **Sınıftaysanız değeri eğitmeniniz verir.** Kendi başınıza çalışıyorsanız ve değer henüz yayımlanmadıysa bu adımı ve Adım 7'yi daha sonraya bırakın ya da "Alternatif yol" bölümündeki bir Linux ortamını kullanın.

**6a. Image adını değişkene yazın.** Tırnak içini size verilen image adıyla değiştirin:

#### Windows

```powershell
$LINUX_LAB_IMAGE = "EGITMENIN-VERDIGI-IMAGE-ADI"
```

#### macOS ve Linux

```bash
LINUX_LAB_IMAGE="EGITMENIN-VERDIGI-IMAGE-ADI"
```

**Açıklama:** `LINUX_LAB_IMAGE` adlı bir shell değişkeni oluşturur. Aşağıdaki komutlar üç işletim sisteminde de aynıdır; `"$LINUX_LAB_IMAGE"` yazılan yere bu değer konur. Değişken yalnızca bu terminal penceresinde geçerlidir.

**6b. Image'ı indirin ve `linux-lab`'i başlatın:**

```shell
podman pull "$LINUX_LAB_IMAGE"
podman run -d --name linux-lab --hostname linux-lab "$LINUX_LAB_IMAGE"
```

**Açıklama:**

- `podman pull`, image'ı registry'den indirir. Ayrı bir adım olarak çalıştırmamızın nedeni, indirme ilerlemesini görebilmeniz ve olası bir indirme hatasını container oluşturmadan önce fark etmenizdir.
- `podman run -d`: `-d` (detach) container'ı **arka planda** başlatır ve terminali size geri verir. `linux-lab` bir "makine" gibi sürekli çalışacağı için arka planda çalışması gerekir.
- `--name linux-lab`: Container'a sabit bir ad verir. Bundan sonra her komutta bu adı kullanacaksınız.
- `--hostname linux-lab`: Ortamın içindeki bilgisayar adını `linux-lab` yapar; M01'de istemde bu adı göreceksiniz.
- `--rm` **kullanmıyoruz**, çünkü `linux-lab` durdurulduğunda silinmesini istemiyoruz.
- Image'ın başlangıç komutu `systemd` (`/sbin/init`) olduğunda Podman container'ı otomatik olarak "systemd kipinde" çalıştırır. Böylece M01'de servisleri `systemctl` ile yönetebileceksiniz.

**Örnek çıktı:**

```text
Trying to pull ...
...
Writing manifest to image destination
3f9c2b7e1a0d...
```

Son satırdaki uzun karakter dizisi, oluşturulan container'ın kimliğidir.

**Doğrulama:**

```shell
podman ps
```

**Örnek çıktı:**

```text
CONTAINER ID  IMAGE                  COMMAND     CREATED         STATUS         PORTS       NAMES
3f9c2b7e1a0d  <linux-lab image adı>  /sbin/init  10 seconds ago  Up 10 seconds              linux-lab
```

Beklenen: `NAMES` sütununda `linux-lab`, `STATUS` sütununda `Up ...`.

### Adım 7 — `linux-lab` içine girin ve kontrol edin

```shell
podman exec -it linux-lab bash
```

**Açıklama:**

- `podman exec`, **çalışan** bir container'ın içinde yeni bir komut çalıştırır. Burada çalıştırdığımız komut `bash`, yani bir Linux shell'i.
- `-i` (interactive) klavyenizden girdi göndermenizi, `-t` (tty) gerçek bir terminal gibi davranmasını sağlar. İkisi birlikte (`-it`) etkileşimli bir shell açar.

İstemin değiştiğini göreceksiniz (ör. `[root@linux-lab /]#`). Artık `linux-lab`'in içindesiniz. Şu komutları çalıştırın:

```bash
cat /etc/os-release
```

**Açıklama:** `linux-lab`'in hangi Linux dağıtımı olduğunu gösterir. Bu, sizin bilgisayarınızın işletim sistemi değil, `linux-lab`'in kendi işletim sistemidir.

**Örnek çıktı (kısaltılmış):**

```text
NAME="Red Hat Enterprise Linux"
VERSION="9.x (Plow)"
...
```

> **Not:** `linux-lab` image'ı kesinleşmediği için sizin gördüğünüz dağıtım adı ve sürümü farklı olabilir. Planlanan ortam Red Hat ailesinden bir dağıtımdır (`dnf`, `systemd`, `journald` kullanan).

```bash
cat /proc/1/comm
systemctl is-system-running
```

**Açıklama:** Linux'ta her sistemin ilk süreci (süreç numarası 1) sistemi başlatan programdır. `/proc/1/comm` bu sürecin adını içerir; `systemd` görmeniz `linux-lab`'in systemd ile çalıştığını gösterir. `systemctl is-system-running` systemd'nin genel durumunu sorar. `running` her şeyin yolunda olduğunu, `degraded` bazı servislerin başlayamadığını gösterir; container içinde `degraded` görmek bu aşamada sorun değildir (bu davranış doğrulanmalı).

**Örnek çıktı:**

```text
systemd
running
```

`linux-lab`'den çıkın:

```bash
exit
```

**Açıklama:** `exit` yalnızca açtığınız shell'i kapatır; `linux-lab` arka planda çalışmaya devam eder.

**Doğrulama:** `cat /etc/os-release` bir Linux dağıtımı gösterdi; `/proc/1/comm` `systemd` yazdı; `exit` sonrası kendi terminal isteminize döndünüz.

### Alternatif yol — Podman yerine bir Linux ortamı

Podman'ı kuramıyorsanız (Windows 10, kurumsal kısıt, kapalı sanallaştırma) M01–M02'yi aşağıdaki ortamlardan birinde yapabilirsiniz. Bu durumda Adım 5–7 yerine şu kontrolü yapın.

- **Windows'ta WSL2:** Başlat menüsünden kurduğunuz dağıtımı (varsayılan Ubuntu) açın.
- **Herhangi bir Linux sanal makinesi veya Linux bilgisayar:** Terminali açın veya SSH ile bağlanın.
- **GCP Linux sanal makinesi:** Kurulum kılavuzu `environments/ENV-01-openshift-local/gcp-vm-install.md`.

> **Uyarı (maliyet):** GCP sanal makinesi ücretlidir ve ödemeyi siz yaparsınız. Seviye 0 için zorunlu değildir. Kullanıyorsanız her çalışma oturumunun sonunda sanal makineyi durdurun.

Linux ortamınızda:

```bash
cat /etc/os-release
cat /proc/1/comm
```

**Açıklama:** İlk komut dağıtımı, ikinci komut ilk süreci gösterir. WSL2'de ikinci komut `systemd` dışında bir ad gösterebilir; bu durumda M01'deki `systemctl` lablarında farklılık olur ve lab içinde not olarak belirtilir (doğrulanmalı).

> **Not:** Ubuntu ve Debian `dnf` yerine `apt` paket yöneticisini kullanır. M01–M02 labları bu farkı "Not" kutularıyla verir. İsterseniz WSL'de `wsl --list --online` komutuyla Red Hat ailesine yakın bir dağıtımın listede olup olmadığına bakabilirsiniz.

Alternatif yolu kullanıyorsanız Podman M03'te yine gerekecek; o zamana kadar eğitmeninizle bir çözüm belirleyin. GCP sanal makinesindeyseniz Podman'ı sanal makinenin içine Linux yöntemiyle (Adım 2, Linux) kurabilirsiniz.

### Adım 8 — Hazırlık kontrollerini elle tamamlayın

"Önce elle, sonra otomasyon" ilkesi gereği, ön kontrol betiğini çalıştırmadan önce aşağıdaki tabloyu kendi gözlemlerinizle doldurun. Tabloyu kişisel reponuza (`openshift-notlarim/hazirlik-kontrol.md`) veya notlarınıza kopyalayın.

| # | Kontrol | Nasıl kontrol edilir | Beklenen | Sizin sonucunuz |
|---|---|---|---|---|
| 1 | İşletim sistemi ve mimari | `LAB-00-01` makine kartı | Seçtiğiniz ortamla uyumlu | |
| 2 | RAM ve boş disk | `LAB-00-01` makine kartı | Seçtiğiniz ortamın gereksinimi (bkz. `LAB-00-01` Adım 7) | |
| 3 | Donanım sanallaştırma | `LAB-00-01` Adım 6 | Açık (macOS/Windows'ta Podman için) | |
| 4 | Git | `git --version` ve `git config --global user.name` | Sürüm satırı ve adınız | |
| 5 | Kurs reposu | Kurs reposu klasöründe `git log -1 --oneline` | Bir commit satırı | |
| 6 | Podman | `podman --version` | Sürüm satırı | |
| 7 | Podman machine (macOS/Windows) | `podman machine list` | `Currently running` | |
| 8 | Test container'ı | `podman run --rm quay.io/podman/hello` | Karşılama mesajı | |
| 9 | `linux-lab` | `podman ps --filter name=linux-lab` | `Up ...` | |
| 10 | Ağ erişimi | Adım 1c | Dört adres de yanıt veriyor | |
| 11 | Developer Sandbox | `LAB-00-04` | Web Console açılıyor | |

**Açıklama:** 9. satırdaki `--filter name=linux-lab`, `podman ps` çıktısını yalnızca adı `linux-lab` olan container'la sınırlar.

**Doğrulama:** Tablonun bütün satırları dolu. "Beklenen" ile uyuşmayan bir satır varsa "Sık Karşılaşılan Hatalar" tablosuna bakın; çözemediyseniz satırı olduğu gibi bırakıp eğitmeninize iletin.

### Adım 9 — Ön kontrol betiğini çalıştırın

> **Not:** Ön kontrol betikleri hazırlanıyor: macOS ve Linux için `scripts/preflight/student-preflight.sh`, Windows için `scripts/preflight/student-preflight.ps1`. Kurs reponuzda bu dosyalar henüz yoksa Adım 8'deki elle doldurduğunuz tablo bu adımın yerine geçer; tabloyu eğitmeninize iletin.

Betik, Adım 8'deki kontrollerin çoğunu tek seferde tekrarlar. **Yalnızca okuma yapar**; hiçbir şey kurmaz, silmez veya değiştirmez. Her kontrol için `OK` veya gerekçesiyle birlikte `WARN` (uyarı) yazar.

**9a. Betiği çalıştırmadan önce okuyun.** Bu, kursun güvenlik kuralıdır (ders notu 5.11): içeriğini bilmediğiniz bir betiği, bu kursun kendi betiği bile olsa, çalıştırmayın.

```shell
cd ~/openshift-calisma/openshift
code scripts/preflight/student-preflight.sh
```

**Açıklama:** Kurs reposunun klasörüne geçer ve betiği editörde açar (Windows'ta `.ps1` dosyasını açın). Klasör adınız farklıysa `cd` komutunu ona göre düzenleyin. Betiğin yalnızca bilgi okuyan komutlar (ör. `uname`, `git --version`, `podman info`) çalıştırdığını, `rm`, `sudo` veya kurulum komutu içermediğini gözden geçirin.

**9b. Betiği çalıştırın.**

#### macOS ve Linux

```bash
bash scripts/preflight/student-preflight.sh
```

**Açıklama:** `bash <dosya>` betiği `bash` ile çalıştırır. Betik kurs reposunun kök klasöründen çalıştırılmalıdır.

#### Windows

Betik çalıştırma yöntemi, PowerShell'in betik yürütme ilkesi (execution policy) nedeniyle betikle birlikte bu labda güncellenecektir (doğrulanmalı). Betik yayımlanana kadar Adım 8'deki tabloyu kullanın.

**Örnek çıktı (biçim, betik yayımlandığında kesinleşecek):**

```text
[OK]   OS: macOS 15.x (arm64)
[OK]   RAM: 16 GB
[WARN] Free disk: 20 GB - below the recommended value for ENV-01 (local)
[OK]   Git: git version 2.xx.x
[OK]   Podman: podman version x.y.z
[OK]   Podman machine: running
[OK]   linux-lab: running
[OK]   Network: quay.io, registry.access.redhat.com, github.com, developers.redhat.com reachable
```

**9c. Çıktıyı eğitmeninize iletin.** Göndermeden önce çıktıda kullanıcı adı, bilgisayar adı veya IP adresi gibi kişisel bilgiler varsa silin. Kendi başınıza çalışıyorsanız çıktıyı kişisel reponuzdaki notlarınıza ekleyin.

**Doğrulama:** Betik çıktısındaki her satır `OK` veya gerekçesi anlaşılır bir `WARN`; ya da betik henüz yoksa Adım 8 tablosu eksiksiz.

## Doğrulama

Lab başarıyla tamamlandıysa:

- [ ] `podman --version` bir sürüm satırı yazdırıyor.
- [ ] (macOS/Windows) `podman machine list` `Currently running` gösteriyor.
- [ ] `podman run --rm quay.io/podman/hello` karşılama mesajını yazdırdı.
- [ ] `podman exec -it linux-lab bash` ile `linux-lab`'e girip `cat /etc/os-release` çalıştırdınız (veya alternatif Linux ortamınızda aynı kontrolü yaptınız).
- [ ] Adım 8 tablosu dolu; ön kontrol betiği varsa çıktısında `OK` ya da gerekçeli `WARN` dışında satır yok.
- [ ] Sonuç eğitmeninize iletildi (veya kendi notlarınıza eklendi).
- [ ] [`START_HERE.md`](../../../START_HERE.md) kontrol listesindeki M00 maddelerinin hepsi işaretli.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `podman machine init` veya `start` sanallaştırma / VT-x / Hypervisor hatası veriyor | BIOS/UEFI'de donanım sanallaştırma kapalı | `LAB-00-01` Adım 6 ile kontrol edin; BIOS/UEFI'de Intel VT-x / AMD-V (SVM) ayarını açın (kurumsal bilgisayarda BT ekibiyle). |
| Windows'ta `podman machine init` WSL ile ilgili hata veriyor | WSL kurulu değil, eski veya yeniden başlatma yapılmadı | Adım 1b: `wsl --install` veya `wsl --update`, ardından yeniden başlatın. |
| macOS/Windows'ta `podman ps` "Cannot connect to Podman" / "unable to connect" diyor | Podman machine çalışmıyor (ör. bilgisayar yeniden başladı) veya hiç oluşturulmadı | `podman machine list`; durmuşsa `podman machine start`, listede yoksa `podman machine init` ve ardından `start`. |
| `podman: command not found` / "tanınmıyor" | Terminal kurulumdan önce açılmıştı | Terminali kapatıp yeniden açın. |
| Linux'ta Podman komutlarını `sudo` ile çalıştırdım; container'larım görünmüyor | `sudo podman` ve `podman` ayrı container listeleri kullanır (root ve rootless) | Podman'ı her zaman `sudo` olmadan kullanın; `sudo` ile oluşturduklarınızı `sudo podman rm` ile kaldırın. |
| Linux'ta rootless Podman "subuid" / "subgid" / "newuidmap" hatası veriyor | Kullanıcınız için alt kimlik aralıkları tanımlı değil | Eğitmeninize danışın; Podman'ın rootless çalışma dokümantasyonundaki adımlar uygulanır (bu labda ayrıntı verilmez). |
| Image indirme `timeout` / `i/o timeout` / `TLS handshake` hatası veriyor | Kurumsal proxy, VPN veya güvenlik duvarı | Adım 1c ile erişimi kontrol edin; farklı bir ağ deneyin; kurumsal ağda BT ekibinden proxy bilgisi isteyin. |
| `podman run ... linux-lab` "name is already in use" diyor | Aynı adda bir container zaten var (önceki deneme) | `podman ps -a` ile durumuna bakın: durmuşsa `podman start linux-lab`; sıfırlamak istiyorsanız (yıkıcı: içindeki dosyalar silinir) `podman rm -f linux-lab` ve Adım 6b. |
| `podman exec` "container is not running" diyor | `linux-lab` durdurulmuş | `podman start linux-lab` ve tekrar `podman exec -it linux-lab bash`. |
| `podman exec -it linux-lab bash` "executable file not found" diyor | Image'da `bash` yok | `bash` yerine `sh` deneyin ve durumu eğitmeninize bildirin (image doğrulanmalı). |
| `linux-lab` başlıyor ama hemen kapanıyor (`STATUS: Exited`) | systemd container içinde başlayamadı | `podman logs linux-lab` çıktısını eğitmeninize iletin. Fedora/RHEL tabanlı bir Linux bilgisayarda SELinux ile ilgili bir izin hatası görürseniz SELinux'u **kapatmayın**; Podman dokümantasyonu systemd container'ları için `container_manage_cgroup` ayarından söz eder, eğitmeninizle değerlendirin. |
| `/proc/1/comm` `systemd` yerine başka bir ad gösteriyor | Image systemd ile başlatılmıyor veya alternatif ortamdasınız | Kabul edilebilir; M01'deki `systemctl` adımlarında farklılık olur. Durumu not edin (doğrulanmalı). |

## Temizlik

> **Dikkat — bilinçli istisna:** `linux-lab` M01'de kullanılacağı için bu labın temizliğinde **silinmez, yalnızca durdurulur**. Podman da kurulu kalır.

Test image'ını silin ve `linux-lab`'i durdurun:

```shell
podman rmi quay.io/podman/hello
podman stop linux-lab
```

**Açıklama:** `podman rmi` (remove image) bir image'ı siler. `podman stop` çalışan container'ı durdurur; container ve içindeki dosyalar korunur. `linux-lab` systemd ile çalıştığı için durması birkaç saniye sürebilir.

**Temizliği doğrulama:**

```shell
podman images
podman ps -a --filter name=linux-lab
```

Beklenen: `podman images` listesinde `quay.io/podman/hello` yok; `linux-lab` image'ı duruyor. `podman ps -a` çıktısında `linux-lab` satırının `STATUS` sütununda `Exited ...` yazıyor. (`-a`, durmuş container'ları da listeler.)

macOS ve Windows'ta isterseniz son olarak Podman machine'i de durdurun; böylece kullandığı bellek serbest kalır:

```shell
podman machine stop
```

**Bir sonraki çalışma oturumunda (M01'in başında) `linux-lab`'e dönmek için:**

```shell
podman machine start
podman start linux-lab
podman exec -it linux-lab bash
```

İlk satır yalnızca macOS ve Windows içindir; Linux'ta atlayın.

### Tam kaldırma (yalnızca kursu bıraktığınızda veya baştan başlamak istediğinizde)

> **Uyarı (yıkıcı işlem):** Aşağıdaki komutlar `linux-lab`'i, içindeki bütün dosyaları ve image'ını kalıcı olarak siler. `podman machine rm` ise Podman machine'i ve **içindeki bütün container ve image'ları** siler. Bu komutları M01'den önce çalıştırırsanız Adım 3 ve Adım 6'yı yeniden yapmanız gerekir.

```shell
podman rm -f linux-lab
podman rmi "$LINUX_LAB_IMAGE"
podman machine rm
```

**Açıklama:** `podman rm -f` container'ı (çalışıyorsa önce durdurarak) siler; `-f` (force) çalışan container'ın da silinmesini sağlar. `podman rmi` image'ı siler (`LINUX_LAB_IMAGE` değişkeni bu terminalde tanımlı olmalıdır). `podman machine rm` Podman machine'i siler ve silmeden önce onay isteyebilir; yalnızca macOS ve Windows'ta kullanılır. Podman programının kendisini kaldırmak için Windows'ta **Ayarlar → Uygulamalar**, Linux'ta paket yöneticiniz kullanılır; macOS'ta kaldırma yolu doğrulanmalı.

## Challenge

`linux-lab`'in "durdurma" ile "sıfırlama" arasındaki farkını kendiniz gözlemleyin:

1. `linux-lab`'i başlatın, içine girin ve `/root` klasöründe içinde adınızın yazdığı bir dosya oluşturun.
2. `linux-lab`'i durdurup yeniden başlatın. Dosya hâlâ orada mı?
3. Şimdi `linux-lab`'i **sıfırlayın** (silip aynı komutla yeniden oluşturun). Dosya hâlâ orada mı?

   > **Uyarı (yıkıcı işlem):** Sıfırlama (`podman rm -f linux-lab`), `linux-lab` içinde oluşturduğunuz bütün dosyaları kalıcı olarak siler. Bu challenge'da yalnızca deneme dosyanız kaybolur; başka önemli bir dosya bıraktıysanız önce kişisel reponuza kopyalayın.
4. Gözleminizi notlarınıza bir cümleyle yazın: "Durdurmak ... , sıfırlamak ... ."
5. Sonunda `linux-lab`'in çalışır (veya durdurulmuş) halde var olduğundan emin olun; M01'de ona ihtiyacınız olacak.

**İpucu 1:** Dosya oluşturmak için `echo "metin" > /root/dosya.txt` biçimindeki bir komut yeterli. `>` işaretini M01'de ayrıntılı öğreneceksiniz.
**İpucu 2:** Sıfırlama komutlarını ders notunun 5.10 bölümündeki tabloda bulabilirsiniz.
**İpucu 3:** Sıfırlamadan sonra dosyanın neden kaybolduğu sorusunun cevabı M03'te: container'ın yazılabilir katmanı nerede durur?

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre:** En uzun bekleme `podman machine init` sırasındaki image indirmesidir. Sınıfta bu süre boyunca ders notunun 5.11 bölümünü (güvenlik ve maliyet kuralları) anlatın. Zayıf ağda kurulum dosyalarını ve mümkünse `linux-lab` image arşivini yerel olarak dağıtın (bkz. `instructor/notes.md`).
- `LINUX_LAB_IMAGE` değeri kesinleşene kadar bu labı sınıfta kullanmayın veya değeri ders öncesinde kendiniz doğrulayıp öğrencilere verin.
- En sık görülen sorunlar: Windows'ta WSL'in kurulmamış olması (kurulum programı artık WSL kurmuyor), macOS'ta `podman machine init`'in unutulması, Linux'ta Podman'ın `sudo` ile kullanılması.
- `sudo podman` ile `podman` farkını şimdilik yalnızca "iki ayrı liste" olarak açıklayın; rootless kavramı M03'te.
- "Önce elle, sonra otomasyon" ilkesini burada açıkça adlandırın: elle doldurulan tablo, betiğin ne yaptığını anlamanın yoludur.
- Ön kontrol çıktılarında öğrenci kişisel bilgisi olabilir; bunları repoya veya ortak bir kanala koymayın.
- Challenge M03'e merak bırakır; cevabı söylemeyin, M03'te hatırlatın.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-07 |
| Ortam | — (henüz çalıştırılmadı) |
| Ürün sürümleri | — (bkz. `versions.yaml`) |
| Kanıt | — (`evidence/LAB-00-05/` henüz yok) |
| Açık engeller | `LINUX_LAB_IMAGE` değeri; `scripts/preflight/` betikleri; `scripts/linux-lab/` dosyaları |

## Kaynaklar

- Podman kurulumu (macOS, Linux; Homebrew notu): <https://podman.io/docs/installation> (2026-12-07)
- Podman for Windows kılavuzu (Windows 11, WSL v2.5.1+, kurulum programının WSL kurmaması, `podman machine init/start`): <https://github.com/containers/podman/blob/main/docs/tutorials/podman-for-windows.md> (2026-12-07)
- Podman v6.0.0 sürüm notları (Intel Mac ve Windows 10 desteğinin kaldırılması): <https://github.com/containers/podman/releases/tag/v6.0.0> (2026-12-07)
- WSL temel komutları (`wsl --install --no-distribution`): <https://learn.microsoft.com/en-us/windows/wsl/basic-commands> (2026-12-07)
- `podman run` başvurusu (`--systemd`, `-d`, `--name`, `--hostname`, `--rm`, `-i`, `-t`): <https://docs.podman.io/en/latest/markdown/podman-run.1.html> (2026-12-07)
- `podman machine init` başvurusu: <https://docs.podman.io/en/latest/markdown/podman-machine-init.1.html> (2026-12-07)
- WSL kurulumu ve sürüm kontrolü: <https://learn.microsoft.com/en-us/windows/wsl/install> (2026-12-07)
- `quay.io/podman/hello` image'ı (çok mimarili; `amd64`, `arm64` dahil): <https://quay.io/repository/podman/hello> (2026-12-07)
