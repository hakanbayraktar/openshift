# ENV-01 — Google Cloud VM üzerinde OpenShift Local: yardımcı scriptler

Bu klasördeki scriptlerle OpenShift Local'ı (CRC), iç içe sanallaştırması (nested virtualization) açık bir Google Cloud Compute Engine VM'ine kurarsınız. Adım adım anlatım için [../gcp-vm-install.md](../gcp-vm-install.md) rehberini izleyin. Bu dosya scriptleri yalnızca kısaca özetler.

> **Uyarı:** OpenShift Local resmî olarak iç içe sanallaştırmayı **desteklemez**. Bu kurulum **desteklenmiyor / deneysel** bir yapılandırmadır. Sorun çıktığında Red Hat'ten veya CRC ekibinden destek alamazsınız. Canlı dersten önce ortamı mutlaka kendiniz deneyin.
>
> **Not:** Kanıt durumu: `STATICALLY_VALIDATED`. Scriptlerin yalnızca sözdizimi denetlendi ve sahte (stub) bir `gcloud` ile çevrimdışı kuru çalıştırma yapıldı. Rehberin Faz A–E komutları 2026-12-07 tarihinde gerçek bir ücretsiz deneme projesinde uygulandı; o çalıştırmanın bulguları (PAYG imajı, kotalar, disk kullanımı) scriptlerin varsayılanlarına ve iletilerine işlendi. Scriptlerin kendisi için kaydedilmiş bir gerçek çalıştırma kanıtı yoktur. Kodda `TODO(verify)` ile işaretli satırlar henüz doğrulanmamış varsayımlardır.

## İçindekiler

- [Scriptler nerede çalışır?](#scriptler-nerede-çalışır)
- [Sıra](#sıra)
- [Host işletim sistemi](#host-işletim-sistemi)
- [İki OpenShift sürümü yan yana](#i̇ki-openshift-sürümü-yan-yana)
- [Disk boyutu](#disk-boyutu)
- [Cloud Shell mi, yerel gcloud mu?](#cloud-shell-mi-yerel-gcloud-mu)
- [Güvenlik notları](#güvenlik-notları)
- [Maliyet notları](#maliyet-notları)

## Scriptler nerede çalışır?

| Script | Nerede | Ne yapar | Değişiklik yapar mı? |
| --- | --- | --- | --- |
| `01-preflight-local.sh` | Bilgisayarınız veya Cloud Shell | gcloud girişini, projeyi, faturalandırmayı, Compute API'yi, ağı, makine tipini, imajı (BYOS erişimi dahil) ve CPU kotasını kontrol eder; maliyeti hatırlatır | Hayır (salt okunur) |
| `02-create-vm.sh` | Bilgisayarınız veya Cloud Shell | Planı yazdırır. `--yes` ile yalnızca SSH (TCP 22) izni veren firewall kuralını ve iç içe sanallaştırması açık VM'i oluşturur | `--yes` + onay ile; **ücretli** |
| `03-auto-stop-schedule.sh` | Bilgisayarınız veya Cloud Shell | VM'i her gün `AUTO_STOP_TIME` saatinde durduran bir instance schedule oluşturur ve VM'e bağlar | `--yes` ile |
| `04-tunnel.sh` | Bilgisayarınız (tarayıcı için) veya Cloud Shell | SSH SOCKS5 tüneli açar; `oc` ve tarayıcı ayarlarını yazdırır | Hayır |
| `05-stop-vm.sh` | Bilgisayarınız veya Cloud Shell | Önce VM içinde `crc stop` çalıştırır, sonra VM'i durdurur | `--yes` ile |
| `06-start-vm.sh` | Bilgisayarınız veya Cloud Shell | Durmuş VM'i başlatır | `--yes` + onay ile; **ücretli** |
| `99-delete-vm.sh` | Bilgisayarınız veya Cloud Shell | VM'i ve boot diskini siler; isterseniz firewall kuralını ve schedule'ı da siler; geride kalan ücretli kaynakları listeler | `--yes` + VM adını yazma; **yıkıcı** |
| `vm/10-host-prep.sh` | **VM içinde**, normal kullanıcı | vmx ve `/dev/kvm` kontrolü, işletim sistemi tespiti, RHEL paket deposu kontrolü (BYOS'ta kayıt, PAYG'de RHUI depoları), libvirt ve NetworkManager kurulumu, `libvirt` grubu | `--yes` ile |
| `vm/20-install-crc.sh` | **VM içinde**, normal kullanıcı | Seçilen CRC sürümünü indirir, SHA-256 ile doğrular, `~/.local/bin/crc-<sürüm>` olarak kurar; etkin sürümse `crc config set` ve `crc setup` çalıştırır | `--yes` ile |
| `vm/25-switch-crc-version.sh` | **VM içinde**, normal kullanıcı | Etkin CRC sürümünü değiştirir: mevcut kümeyi durdurur ve **siler**, `crc` bağlantısını yeni sürüme yöneltir | `--yes` + `delete` yazma; **küme verisi için yıkıcı** |
| `vm/30-start-crc.sh` | **VM içinde**, normal kullanıcı | Pull secret dosyasını denetler (izin 600, içerik gösterilmez), `crc start -p` ve `crc status` çalıştırır | `--yes` ile |

`lib/common.sh` yerel scriptlerin ortak yardımcı fonksiyonlarını içerir; tek başına çalıştırılmaz.

## Sıra

1. `cp config.env.example config.env` komutuyla yapılandırma dosyasını oluşturun. En az `PROJECT_ID` değerini girin ve imaj seçimini kontrol edin (varsayılan: RHEL 10 PAYG). Başlamadan önce krediler hariç bir bütçe uyarısı kurun (rehberin "Maliyet" bölümü).
2. `./01-preflight-local.sh`
3. `./02-create-vm.sh` ile planı okuyun, ardından `./02-create-vm.sh --yes` çalıştırın.
4. `./03-auto-stop-schedule.sh`, ardından `./03-auto-stop-schedule.sh --yes`
5. `vm/` klasörünü VM'e kopyalayın (tam komutu `02-create-vm.sh` yazdırır) ve VM'e bağlanın.
6. Yalnızca RHEL BYOS kullanıyorsanız VM içinde sistemi etkileşimli olarak kaydedin: `sudo subscription-manager register`. Varsayılan PAYG imajında bu adımı atlayın; paketler Google'ın RHUI depolarından gelir.
7. VM içinde `~/crc-gcp/10-host-prep.sh --yes` çalıştırın, ardından oturumu kapatıp yeniden bağlanın.
8. VM içinde: `~/crc-gcp/20-install-crc.sh --yes`
9. Pull secret dosyasını VM'e kopyalayıp `chmod 600` uygulayın. Ardından VM içinde: `~/crc-gcp/30-start-crc.sh ~/pull-secret.txt --yes`
10. Bilgisayarınızda ayrı bir terminalde: `./04-tunnel.sh`
11. Ders sonunda `./05-stop-vm.sh --yes` çalıştırın. Ortamla işiniz tamamen bittiğinde: `./99-delete-vm.sh --yes`

Her script `--help` ile kullanımını gösterir. Değişiklik yapan scriptler `--yes` verilmezse yalnızca planı yazdırır.

## Host işletim sistemi

| Seçenek | `IMAGE_PROJECT` / `IMAGE_FAMILY` | Not |
| --- | --- | --- |
| **Varsayılan:** RHEL 10 PAYG (kullandıkça öde, **lisans ücretli**) | `rhel-cloud` / `rhel-10` | Her projede hemen görünür; hesap bağlama ve `subscription-manager` kaydı gerekmez (paketler Google RHUI depolarından). Google, RHEL lisansını VM ücretine ek olarak vCPU-saat başına faturalandırır: 8 vCPU'ya kadar vCPU başına 0.0144 USD/saat, `n2-standard-8` için ≈ 0.1152 USD/saat (<https://cloud.google.com/compute/disks-image-pricing>, 2026-12-07). 2026-12-07 tarihli gerçek çalıştırmada kullanıldı (RHEL 10.3); `crc setup` geçti. OpenShift Local dokümanı RHEL 10'u host olarak henüz adıyla anmıyor. |
| İsteğe bağlı: RHEL 10 BYOS | `rhel-byos-cloud` / `rhel-10-byos` | Ücretsiz Red Hat Developer Subscription for Individuals ile kullanılır; Google'a lisans ücreti ödenmez. Önce bir kerelik Red Hat Cloud Access kurulumu gerekir (Google Compute Engine sağlayıcısı + Google Group; bağlantının etkinleşmesi 3–4 saat sürebilir). Bağlantı olmadan BYOS imajlarına erişilemez (gerçek çalıştırmada görüldü). |
| RHEL 9 PAYG / BYOS | `rhel-cloud` / `rhel-9` veya `rhel-byos-cloud` / `rhel-9-byos` | RHEL 10'da `crc setup` veya `crc start` başarısız olursa bu seçeneğe geçin. BYOS, aynı Cloud Access kurulumunu kullanır. |
| CentOS Stream 9 / 10 | `centos-cloud` / `centos-stream-9` veya `centos-stream-10` | Host için Red Hat hesabı gerekmez, lisans ücreti yoktur. CentOS Stream 9 yedek yoldur. CentOS Stream 10'un CRC host desteği doğrulanmadı. |

> **Not:** BYOS imaj ailesi adları (`rhel-10-byos`, `rhel-9-byos`) doğrulanmadı. Cloud Access bağlantısı tamamlandıktan sonra `gcloud compute images list --project=rhel-byos-cloud --filter="name~rhel"` komutuyla gerçek adları kontrol edin. `01-preflight-local.sh` imaj görünmüyorsa bunu bildirir.
>
> **Not:** RHEL 10 ve CentOS Stream 10, x86-64-v3 uyumlu bir işlemci ister. Varsayılan `n2` serisi bu şartı karşılar. `n1` seçerseniz scriptler sizden `MIN_CPU_PLATFORM` belirlemenizi ister.

RHEL BYOS'ta kayıt işlemini kendiniz, etkileşimli olarak yaparsınız. Kullanıcı adı, parola veya etkinleştirme anahtarı hiçbir script ya da dosyaya yazılmaz. PAYG imajı kayıt gerektirmez; `vm/10-host-prep.sh` kayıtsız ama etkin `dnf` depoları olan sistemi PAYG olarak kabul eder.

## İki OpenShift sürümü yan yana

Kursta iki sürüm de işlenir:

| CRC | OpenShift | `versions.yaml` anahtarı |
| --- | --- | --- |
| 2.65.0 | 5.0.0 | `openshift_local` |
| 2.64.0 | 4.22.14 | `openshift_local_previous` |

- `vm/20-install-crc.sh --version 2.64.0 --yes` ikinci sürümü `~/.local/bin/crc-2.64.0` olarak kurar. Etkin sürüm değişmez.
- `vm/25-switch-crc-version.sh 2.64.0 --yes` etkin sürümü değiştirir. OpenShift Local'da sürümler arasında yükseltme yolu yoktur. Bu yüzden mevcut küme `crc delete` ile silinir. Ardından `crc setup` ve `30-start-crc.sh` çalıştırırsınız.
- Aynı anda yalnızca bir küme çalışır. İki sürümün bundle dosyaları `~/.crc/cache` altında saklanır. Böylece sürüm değiştirirken bundle'ı yeniden indirmeniz gerekmez. `--clear-cache` seçeneği tüm bundle'ları siler.

> **Uyarı:** Sürüm değiştirmek, kümedeki tüm projeleri, imajları ve PVC verilerini siler. Saklamak istediğiniz kaynakları önce dışa aktarın.

## Disk boyutu

`BOOT_DISK_SIZE_GB` varsayılanı **150**'dir. Hesap şöyledir (doğrulanmamış varsayımlar işaretlidir). 2026-12-07 tarihli gerçek çalıştırmada bir sürümün bundle önbelleği (`~/.crc/cache`) yaklaşık **25 GB** tuttu ve `crc setup` sonrası toplam disk kullanımı 150 GB'ın **32 GB**'ıydı; bu ölçüme göre güncel hesap rehberin "Disk hesabı" tablosundadır ([../gcp-vm-install.md](../gcp-vm-install.md#faz-b--iç-içe-sanallaştırmalı-vmi-oluşturma)). Kök dosya sistemi ilk açılışta diske kendiliğinden büyüdü.

| Kalem | Boyut | Dayanak |
| --- | --- | --- |
| OpenShift 5.0.0 bundle (sıkıştırılmış) | 5.345.623.457 bayt ≈ 5,0 GiB | `versions.yaml` |
| OpenShift 4.22.14 bundle (sıkıştırılmış) | 6.332.459.209 bayt ≈ 5,9 GiB | `versions.yaml` |
| Açılmış bundle'lar | sıkıştırılmış boyutun en fazla 3 katı kabul edildi ≈ 32,7 GiB | **Varsayım, doğrulanmadı** (açılmış boyut ölçülmedi) |
| Etkin CRC instance diski | en fazla `CRC_DISK_SIZE_GIB` = 80 GiB | `config.env`; aynı anda tek instance |
| İşletim sistemi, paketler, CRC binary'leri | ≈ 10 GiB | **Varsayım** |
| **Toplam** | ≈ 134 GiB | 150 seçildi, yaklaşık 16 GiB pay kalır |

Yalnızca tek sürüm kullanacaksanız `BOOT_DISK_SIZE_GB="100"` ile `CRC_DISK_SIZE_GIB="60"` yeterli olur. Durmuş VM'de de disk ücretlendiği için büyük disk aylık maliyeti artırır (fiyat kaynağı: `docs/references.md`).

## Cloud Shell mi, yerel gcloud mu?

İkisi de geçerlidir; scriptler ve rehberdeki `gcloud` komutları iki yerde de aynı çalışır.

- **Cloud Shell:** Bilgisayarınıza hiçbir şey kurmanız gerekmez. Disk alanı veya belleği kısıtlı bilgisayarlar için uygundur. Cloud Shell'in sabit bir dış IP adresi yoktur. Bu yüzden `SSH_SOURCE_RANGE` değerini `35.235.240.0/20` (Identity-Aware Proxy, IAP) olarak bırakın. Cloud Shell'de açılan SOCKS tüneli yalnızca Cloud Shell içinde çalışan araçlara hizmet eder; kendi bilgisayarınızdaki tarayıcı bu tünele bağlanamaz.
- **Yerel gcloud:** Tüm adımlar için kullanılabilir. OpenShift Web Console'a tarayıcıyla `04-tunnel.sh` üzerinden erişmek için gerekir; `04-tunnel.sh` bilgisayarınızda çalışmalıdır. Google Cloud CLI kurulumu disk alanı ister, kurmadan önce boş alanınızı kontrol edin.

## Güvenlik notları

- Firewall'da yalnızca TCP 22 açılır. Kaynak, IAP aralığı (`35.235.240.0/20`) ya da kendi IP adresinizdir (`/32`). 80, 443 ve 6443 portları internete **asla** açılmaz. Scriptler `0.0.0.0/0` değerini reddeder.
- Yeni projelerin `default` ağında `default-allow-ssh` gibi kaynağı `0.0.0.0/0` olan kurallar bulunabilir. `01-preflight-local.sh` bu kuralları listeler ama değiştirmez; konsoldan kendiniz gözden geçirin.
- VM'e Google Cloud servis hesabı verilmez (`--no-service-account --no-scopes`).
- Pull secret'ı <https://console.redhat.com/openshift/create/local> adresinden alırsınız. Bu dosya yalnızca VM'de, `600` izniyle durur. Repoya, sohbete veya ekran görüntüsüne girmez.
- `crc start` çıktısının sonu ve `crc console --credentials` parolaları terminale yazar. Bu çıktıları dosyaya yönlendirmeyin, paylaşmayın.
- `config.env` git tarafından yok sayılır. İçine parola, anahtar veya pull secret yazmayın.
- SELinux kapatılmaz. Bir hatayı aşmak için SELinux'u devre dışı bırakmayın.

## Maliyet notları

- Çalışan VM saniye bazında ücretlendirilir. VM durmuşken de boot diski ücretlenmeye devam eder.
- Güncel fiyat kaynakları için [docs/references.md](../../../docs/references.md) dosyasının "Google Cloud: fiyatlandırma ve ücretsiz deneme" bölümüne bakın. Başlamadan önce Billing → Budgets & alerts altında bir bütçe uyarısı tanımlayın. Ücretsiz denemede bütçe **kredileri hariç** tutmalıdır (`--credit-types-treatment=exclude-all-credits`); krediler dahil bir bütçe hiç uyarmaz.
- `MAX_RUN_DURATION` (varsayılan `8h`) ve günlük otomatik durdurma, unutulan VM'e karşı güvenlik ağıdır. Zamanlanmış durdurma 15 dakikaya kadar gecikebilir ve öncesinde `crc stop` çalıştırmaz.
- `SPOT` modeli daha ucuzdur ama VM her an durdurulabilir; içerideki küme temiz kapanmayabilir. Canlı derste `STANDARD` kullanın. Ücretsiz denemede `SPOT` kullanılamaz (gerçek çalıştırmada `PREEMPTIBLE_CPUS` kotası 0, `CPUS_ALL_REGIONS` 16 idi).
- Varsayılan `rhel-cloud` (PAYG) imajı, VM çalıştığı sürece ek lisans ücreti getirir (Spot'ta da indirimsiz). İsteğe bağlı BYOS ve CentOS Stream seçenekleri lisans ücreti getirmez.
