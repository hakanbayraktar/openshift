# OpenShift Local'ı Google Cloud'daki Bir Linux VM'e Kurma

Bu rehber, OpenShift Local'ı (CRC) Google Cloud Compute Engine üzerindeki bir Red Hat Enterprise Linux 10 sanal makinesine adım adım kurmayı anlatır. Ardından kendi bilgisayarınızdan güvenli bağlanmayı, OpenShift 4.22 ile 5.0 arasında geçişi, günlük kullanımı, sorun gidermeyi ve faturalandırılan hiçbir şey bırakmadan temizlemeyi gösterir. ENV-01 profilinin **varyant B**'sidir; profilin genel tanıtımı için [README.md](README.md) dosyasına bakın.

| | |
|---|---|
| **Ortam** | ENV-01 (OpenShift Local) — varyant B: Google Cloud Linux VM |
| **Seviye** | Ön koşul rehberi (Seviye 1 lablarından önce) |
| **Süre** | İlk kurulum ~2–3 saat, çoğu bekleme (tahmin). İsteğe bağlı BYOS yolunu seçerseniz, Red Hat Cloud Access bağlantısının etkinleşmesi için ayrıca tek seferlik 3–4 saat bekleme. Günlük açılış ~10–20 dk (tahmin) |
| **Gerekli yetki** | Google Cloud projesinde Owner (veya Compute Admin + IAM yönetimi); bütçe için faturalandırma hesabında bütçe oluşturma yetkisi; VM içinde `sudo` yetkili normal kullanıcı; cluster içinde `kubeadmin` (cluster-admin) ve `developer` |
| **Öğrenci başına ortam** | Her öğrenciye kendi Google Cloud projesi, kendi Red Hat hesabı (pull secret için) ve kendi VM'i. Paylaşımlı VM uygun değildir |
| **Maliyet** | **Ücretli.** Oturum başına birkaç USD (ana yoldaki RHEL PAYG imajının saatlik lisans ücreti dahil), VM dururken aylık disk ücreti; ayrıntı [Maliyet](#maliyet) bölümünde |
| **Doğrulama durumu** | `DOCUMENTED` — kısmen çalıştırıldı (Faz A–E, 2026-12-07); `FUNCTIONALLY_VERIFIED` değil |

> **Not — Gerçek çalıştırma durumu (2026-12-07):** Bu rehberin **Faz A–E** adımları (isteğe bağlı BYOS adımları A.3 ve D.3 hariç), bir Google Cloud ücretsiz deneme (Free Trial) projesinde gerçekten uygulandı: `n2-standard-8`, `europe-west1-b`, 150 GB `pd-balanced`, iç içe sanallaştırma açık, RHEL 10 PAYG imajı (açılan sürüm RHEL 10.3). İki OpenShift Local sürümü (2.65.0 ve 2.64.0) yan yana kuruldu ve `crc setup` RHEL 10.3 üzerinde "Your system is correctly setup for using CRC" iletisiyle tamamlandı. **Faz F–H (`crc start`, ilk giriş, günlük düzen, sürüm geçişi) henüz çalıştırılmadı** (pull secret bekleniyor); bu fazlar ve Faz J (temizlik) resmî dokümana dayanarak yazıldığı haliyle duruyor. Ayrıntılı tablo: [Doğrulama durumu](#doğrulama-durumu). Rehberdeki ekran görüntüleri bu çalıştırmadan alınmıştır (proje kimliği ve IP adresleri maskelendi). Metindeki çıktı blokları hâlâ "Örnek çıktı"dır.

> **Uyarı — Desteklenmeyen yapılandırma:** OpenShift Local'ın resmî dokümanı açıkça **"CRC does not support nested virtualization."** der (kaynak: <https://crc.dev/docs/installing/>, doğrulama 2026-12-07). Bakımcılar GitHub'da da bulut VM'leri içinde iç içe kullanımı desteklemediklerini yazmıştır (<https://github.com/crc-org/crc/issues/4909>). Bu rehberdeki kurulum **desteklenmiyor / deneysel** bir yapılandırmadır. Pratikte bunun anlamı şudur:
>
> - Sorun çıktığında Red Hat'ten veya OpenShift Local projesinden destek beklenemez; çözümü kendiniz bulursunuz.
> - Yeni bir OpenShift Local sürümü bu kurulumu bozabilir (geçmişte 2.53 sürümünde bulut VM'lerinde ağ bozulmuş, 2.55.1'de düzeltilmişti). Bu yüzden kurs belirli sürümleri sabitler.
> - İç içe sanallaştırma performansı düşürür. Google Cloud, CPU ağırlıklı işlerde %10 veya daha fazla, disk/ağ ağırlıklı işlerde daha fazla kayıp olabileceğini belirtir. Cluster'ın açılması dizüstündekinden uzun sürebilir.
> - Bu ortam öğrenme içindir; üretim, müşteri demosu veya veri saklama için kullanmayın.

> **Not — İki OpenShift sürümü:** Kurs hem **OpenShift 4.22** hem **OpenShift 5.0** öğretir. Her OpenShift Local sürümü tek bir OpenShift sürümü paketler:
>
> | OpenShift Local | Paketlenen OpenShift | Sıkıştırılmış bundle | Yayın |
> |---|---|---|---|
> | **2.65.0** | **OpenShift 5.0.0** | 5.35 GB (5,345,623,457 bayt) | 2026-11-13 |
> | **2.64.0** | **OpenShift 4.22.14** | 6.33 GB (6,332,459,209 bayt) | 2026-09-24 |
>
> İki sürümü aynı VM'e kurabilirsiniz, ama **aynı anda yalnızca bir cluster** çalışır. Geçiş için mevcut cluster silinir, diğer `crc` programı seçilir, `crc setup` ve `crc start` yeniden çalıştırılır ([Faz H.5](#h5-openshift-422-ile-50-arasında-geçiş)). Kaynak: `versions.yaml`; bundle boyutları Red Hat aynasından 2026-12-07 tarihinde okundu.

## İçindekiler

- [Bu rehberde geçen terimler](#bu-rehberde-geçen-terimler)
- [Host işletim sistemi seçimi](#host-işletim-sistemi-seçimi)
- [Mimari](#mimari)
- [Maliyet](#maliyet)
- [Ön koşullar](#ön-koşullar)
- [Yardımcı betikler hakkında](#yardımcı-betikler-hakkında)
- [Faz A — Google Cloud projesi, gcloud ve (isteğe bağlı) Red Hat Cloud Access](#faz-a--google-cloud-projesi-gcloud-ve-isteğe-bağlı-red-hat-cloud-access)
- [Faz B — İç içe sanallaştırmalı VM'i oluşturma](#faz-b--iç-içe-sanallaştırmalı-vmi-oluşturma)
- [Faz C — Otomatik durdurma zamanlaması](#faz-c--otomatik-durdurma-zamanlaması)
- [Faz D — VM'e bağlanma ve host hazırlığı](#faz-d--vme-bağlanma-ve-host-hazırlığı)
- [Faz E — OpenShift Local kurulumu ve `crc setup`](#faz-e--openshift-local-kurulumu-ve-crc-setup)
- [Faz F — Pull secret ve `crc start`](#faz-f--pull-secret-ve-crc-start)
- [Faz G — İlk giriş: VM'den ve Mac'ten](#faz-g--i̇lk-giriş-vmden-ve-macten)
- [Faz H — Günlük çalışma düzeni ve sürüm geçişi](#faz-h--günlük-çalışma-düzeni-ve-sürüm-geçişi)
- [Faz I — Sorun giderme](#faz-i--sorun-giderme)
- [Faz J — Tam temizlik ve faturalandırma kontrolü](#faz-j--tam-temizlik-ve-faturalandırma-kontrolü)
- [Ek A — Yedek yollar: RHEL 9 ve CentOS Stream](#ek-a--yedek-yollar-rhel-9-ve-centos-stream)
- [Ek B — Bu ortamda hangi lablar çalışır](#ek-b--bu-ortamda-hangi-lablar-çalışır)
- [Eğitmen Notu](#eğitmen-notu)
- [Doğrulama durumu](#doğrulama-durumu)
- [Kaynaklar](#kaynaklar)

## Bu rehberde geçen terimler

| Terim | Açıklama |
|---|---|
| Sanal makine (virtual machine, VM) | Fiziksel bir bilgisayarın üzerinde yazılımla oluşturulan, kendi işletim sistemi olan bilgisayar |
| Hipervizör (hypervisor) | VM'leri çalıştıran katman. Linux'ta KVM; onu yöneten araç libvirt |
| İç içe sanallaştırma (nested virtualization) | Bir VM'in içinde başka bir VM çalıştırmak. Burada: Google Cloud VM'i içinde CRC VM'i |
| Compute Engine | Google Cloud'un VM hizmeti |
| Proje (Google Cloud project) | Google Cloud'da kaynakların, izinlerin ve faturalandırmanın toplandığı kap |
| Bölge (region) / zone | Veri merkezi konumu. `europe-west1` bölgedir (Belçika), `europe-west1-b` o bölgedeki bir zone'dur |
| On-demand VM | Normal fiyatlı, siz durdurana kadar çalışan VM |
| Spot VM | Çok daha ucuz, ama Google'ın kapasite gerektiğinde her an durdurabildiği (preemption) VM |
| Kota (quota) | Projenizin aynı anda kullanabileceği kaynak üst sınırı (ör. vCPU sayısı) |
| Cloud Shell | Tarayıcıda açılan, `gcloud` kurulu, ücretsiz geçici Linux terminali |
| IAP (Identity-Aware Proxy) | Google'ın, VM'e internete port açmadan kimlik doğrulamalı SSH bağlantısı sağlayan hizmeti |
| Kullandıkça öde (pay-as-you-go, PAYG) imajı | RHEL lisansının Google tarafından saatlik olarak VM faturasına eklendiği imaj (`rhel-cloud` projesi). Hesap bağlama ve kayıt gerekmez |
| Red Hat Update Infrastructure (RHUI) | PAYG RHEL imajlarının paketleri aldığı, Google Cloud içindeki Red Hat paket deposu altyapısı |
| Kendi aboneliğini getirme (bring your own subscription, BYOS) | Lisansı Red Hat'ten (burada ücretsiz Developer Subscription), altyapıyı Google'dan almak. Bu rehberde isteğe bağlı yol |
| Red Hat Cloud Access | Red Hat aboneliğinizi bir bulut sağlayıcısındaki hesabınıza bağlayan Red Hat hizmeti. Yalnızca BYOS için gerekir |
| Pull secret | Red Hat imaj depolarından OpenShift imajlarını indirmek için gereken kişisel kimlik dosyası. Gizlidir |
| Bundle | OpenShift Local'ın indirdiği, hazır OpenShift diskini içeren büyük paket dosyası |
| Preset | OpenShift Local'ın hangi platformu çalıştıracağı: `openshift`, `okd` veya `microshift` |
| SOCKS tüneli | SSH bağlantısı üzerinden açılan, tarayıcı ve `oc` trafiğini uzak makineden çıkaran yerel vekil sunucu (proxy) |

## Host işletim sistemi seçimi

Host, OpenShift Local'ı çalıştıran Google Cloud VM'idir. Bu rehberin ana yolu **Red Hat Enterprise Linux 10 (RHEL 10), Google'ın kullandıkça öde (PAYG) imajı** (`rhel-cloud` projesi, `rhel-10` ailesi) ile. Kendi Red Hat aboneliğinizle çalışan **BYOS imajı** isteğe bağlı bir yoldur; Red Hat Cloud Access bağlantısını kurduktan sonra kullanılabilir.

**Neden RHEL 10 PAYG:**

- **Hızlı başlangıç:** Hesap bağlama, Google Grubu ve bekleme yoktur; imaj her Google Cloud projesinde hemen görünür. 2026-12-07 tarihli gerçek çalıştırmada RHEL 10 BYOS imajları (`rhel-byos-cloud`) erişilebilir **değildi**, çünkü BYOS önce Red Hat Cloud Access bağlantısı ister. Çalıştırma bu yüzden `IMAGE_PROJECT=rhel-cloud`, `IMAGE_FAMILY=rhel-10` ile yapıldı ve VM RHEL 10.3 ile açıldı.
- **Kayıt gerekmez:** PAYG imajları paketleri Google'ın RHUI depolarından alır; `subscription-manager` ile kayıt yapılmaz (Faz D.3 yalnızca BYOS içindir).
- **Bedeli:** Google, RHEL lisansını saatlik olarak VM faturasına ekler: 8 veya daha az vCPU'lu VM'lerde vCPU başına saatte 0.0144 USD, yani `n2-standard-8` için saatte ≈ 0.1152 USD (<https://cloud.google.com/compute/disks-image-pricing>, doğrulama 2026-12-07). Ayrıntı [Maliyet](#maliyet) bölümünde.
- **RHCSA ile uyum:** Red Hat'in EX200 (RHCSA) sınav sayfası "This exam is based on Red Hat® Enterprise Linux® 10." der (<https://www.redhat.com/en/services/training/ex200-red-hat-certified-system-administrator-rhcsa-exam>, doğrulama 2026-12-07). Host'u yönetirken sınavda kullanılan sürümü pratik edersiniz.

**İsteğe bağlı BYOS yolu ne zaman mantıklı:** Lisans ücretini ödemek istemiyorsanız ve Red Hat Cloud Access bağlantısını (A.3) kurmaya, etkinleşmesi için 3–4 saat beklemeye hazırsanız. BYOS'ta lisans ücretsiz Red Hat Developer Subscription for Individuals'tan gelir (bireyler için, en fazla 16 sistem, Cloud Access dahil); Google'a lisans ücreti ödenmez, ama VM'i `subscription-manager` ile kaydetmeniz gerekir (D.3). Abonelik, kayıt ve paket deposu akışını öğrenmek için de iyi bir alıştırmadır.

> **Uyarı — RHEL 10 host desteği resmî olarak doğrulanmadı:** OpenShift Local dokümanı RHEL için yalnızca "Latest two minor releases" ve host'un "Red Hat Customer Portal'a kayıtlı" olmasını der; hiçbir güncel resmî sayfa RHEL 10'u host olarak **adıyla** anmıyor. PAYG host'un bu kayıt şartını nasıl karşıladığı da resmî olarak doğrulanmadı. Gerçek çalıştırmada `crc setup`, RHEL 10.3 PAYG host'ta başarıyla tamamlandı; `crc start` henüz denenmedi. RHEL 10 üzerinde `crc start` başarısız olursa şu sırayla yedek yola geçin: **(1) RHEL 9 → (2) CentOS Stream 9 → (3) CentOS Stream 10.** Yedek yollar [Ek A](#ek-a--yedek-yollar-rhel-9-ve-centos-stream)'dadır; rehberin geri kalanı aynıdır.

| Seçenek | Google Cloud imajı | Ek lisans ücreti | Hesap bağlama | OpenShift Local listesinde | Rehberdeki yeri |
|---|---|---|---|---|---|
| **RHEL 10 PAYG (kullandıkça öde)** | `rhel-cloud` / `rhel-10` | **vCPU başına saatte 0.0144 USD** (8 vCPU'ya kadar) → 8 vCPU için ≈ 0.1152 USD/saat (6 saatlik oturumda ≈ +0.69 USD); 2026-12-07 | Yok | RHEL "son iki minor sürüm" — RHEL 10 adıyla geçmiyor; `crc setup` gerçek çalıştırmada geçti | **Ana yol** |
| RHEL 10 BYOS | `rhel-byos-cloud` projesi; aile adı doğrulanmalı (Faz B.0) | Yok | Gerekli (Cloud Access), 3–4 saat | Kayıt şartı `subscription-manager` ile karşılanır; RHEL 10 adıyla geçmiyor | İsteğe bağlı (A.3 sonrası) |
| RHEL 9 PAYG / BYOS | `rhel-cloud` / `rhel-9` veya `rhel-byos-cloud` projesi, ör. `rhel-9-byos` | PAYG'de var, BYOS'ta yok | PAYG'de yok, BYOS'ta gerekli | Evet (RHEL) | Ek A, yedek 1 |
| CentOS Stream 9 | `centos-cloud` / `centos-stream-9` (destek sonu 2027-05-31) | Yok | Yok | Evet ("CentOS 8 ve 9") | Ek A, yedek 2 — **lisans ücreti olmadan** |
| CentOS Stream 10 | `centos-cloud` / `centos-stream-10` (destek sonu 2030-01-01) | Yok | Yok | Listede adıyla yok, doğrulanmalı | Ek A, yedek 3 |

> **Not — CentOS Linux ile CentOS Stream farkı:** Eski **CentOS Linux**, RHEL'in yeniden derlenmiş bir kopyasıydı ve RHEL'in *arkasından* gelirdi. CentOS Linux 8'in desteği 2021 sonunda, CentOS Linux 7'nin desteği 2024 ortasında sona erdi; artık güncelleme almazlar. **CentOS Stream** ise RHEL'in *önünden* giden, sürekli güncellenen geliştirme dağıtımıdır: bir sonraki RHEL minor sürümüne girecek değişiklikler önce Stream'e gelir. Red Hat'in sponsor olduğu CentOS Projesi tarafından, Red Hat mühendislerinin katkısıyla geliştirilir. Bu kursta "CentOS" dendiğinde her zaman CentOS Stream kastedilir.

> **Not — Host ile OpenShift node'u farklı şeylerdir:** Hangi host işletim sistemini seçerseniz seçin, OpenShift'in kendisi CRC VM'i içinde **Red Hat Enterprise Linux CoreOS (RHCOS)** üzerinde çalışır (`openshift` preset'i). Host seçimi yalnızca OpenShift Local'ı çalıştıran dış katmanı etkiler; cluster içinde gördüğünüz node işletim sistemi değişmez.

## Mimari

```mermaid
flowchart LR
  subgraph L["Sizin tarafınız"]
    MAC["Mac<br/>tarayıcı + oc"]
    CS["Cloud Shell veya<br/>yerel terminal: gcloud"]
  end
  subgraph G["Google Cloud — europe-west1-b"]
    subgraph VM["GCP VM: crc-host<br/>n2-standard-8, RHEL 10 (PAYG)<br/>(L1, iç içe sanallaştırma açık)"]
      SSHD["sshd :22"]
      LV["libvirt (virtqemud) / KVM"]
      subgraph CRC["CRC VM (L2), RHCOS"]
        OCP["Tek node OpenShift 4.22 veya 5.0<br/>api.crc.testing:6443<br/>*.apps-crc.testing:443"]
      end
      LV --> CRC
    end
  end
  RH["Google RHUI (RHEL paketleri)<br/>Red Hat CDN (bundle, imajlar)"]
  CS -- "gcloud compute ssh<br/>--tunnel-through-iap" --> SSHD
  MAC -- "ssh -D 1080<br/>(SOCKS tüneli)" --> SSHD
  SSHD -. "VM içinden 127.0.0.1<br/>üzerinden" .-> OCP
  VM -- "geçici dış IP ile<br/>internete çıkış" --> RH
```

Katmanlar:

1. **L0 — Google'ın fiziksel sunucusu.** Sizin göremediğiniz katman.
2. **L1 — GCP VM'i (`crc-host`).** Sizin yönettiğiniz RHEL 10 makinesi. İç içe sanallaştırma açık olduğu için içinde KVM çalışır.
3. **L2 — CRC VM'i.** OpenShift Local'ın libvirt ile oluşturduğu VM. OpenShift burada, RHCOS üzerinde çalışır.

Ağ yolu:

- OpenShift Local, varsayılan "user-mode" ağ kipinde OpenShift API'sini ve uygulama adreslerini GCP VM'inin içinde `127.0.0.1` üzerinden sunar ve `api.crc.testing`, `console-openshift-console.apps-crc.testing` gibi adları VM'in `/etc/hosts` dosyasına yazar.
- Siz VM'e yalnızca **SSH (port 22)** ile bağlanırsınız. Mac'ten açtığınız SSH SOCKS tüneli, tarayıcınızın ve `oc`'un isteklerini VM'in içinden çıkarır; ad çözümlemesi de VM'de yapılır. Böylece 80, 443 ve 6443 portlarını internete hiç açmazsınız.

> **Uyarı:** OpenShift Local'ın resmî "uzak sunucu" prosedürü (portları açıp başka bilgisayardan erişme) "Perform this procedure only on a local network." uyarısı taşır. Bulut VM'inde 80, 443 veya 6443 için güvenlik duvarı kuralı **açmayın**.

## Maliyet

> **Uyarı:** Bu rehberdeki VM **ücretlidir**. Aşağıdaki fiyatlar 2026-12-07 tarihinde Google Cloud fiyat sayfalarından alınmıştır; USD, vergi hariçtir ve değişebilir. Spot fiyatları günde bir kez değişebilir. Kendi hesabınızda güncel fiyatı kontrol edin: <https://cloud.google.com/products/compute/pricing/general-purpose>, <https://cloud.google.com/spot-vms/pricing>.

**Birim fiyatlar (europe-west1, Belçika):**

| Kalem | Fiyat |
|---|---|
| `n2-standard-8` on-demand | 0.427336 USD/saat |
| `n2-standard-8` Spot (2026-12-07 anlık değer) | 0.095856 USD/saat |
| Geçici (ephemeral) dış IP, çalışan normal VM'de | 0.005 USD/saat |
| Geçici dış IP, çalışan Spot VM'de | 0.0025 USD/saat |
| Balanced Persistent Disk (`pd-balanced`) | 0.10 USD/GiB-ay → 150 GB ≈ 15 USD/ay, 100 GB ≈ 10 USD/ay |
| RHEL PAYG imajı (`rhel-cloud`, **ana yol**) | 8 veya daha az vCPU'lu VM'de vCPU başına 0.0144 USD/saat → `n2-standard-8` için ≈ 0.1152 USD/saat. 1 dakika asgari, sonrası saniye bazında; Spot VM bu ücreti düşürmez (<https://cloud.google.com/compute/disks-image-pricing>, 2026-12-07) |
| RHEL BYOS imajı (isteğe bağlı) | Google'a lisans ücreti yok (lisans Red Hat'ten; Developer Subscription ücretsiz) |

**Senaryo maliyetleri** (`n2-standard-8` + **150 GB** `pd-balanced` + geçici IP; giden trafik hariç):

| Senaryo | 4 saatlik oturum | 6 saatlik oturum | VM durdurulmuşken (yalnızca disk) | 7/24 açık bir ay |
|---|---|---|---|---|
| **europe-west1, on-demand, RHEL 10 PAYG (ana yol)** | ≈ 2.19 USD | ≈ 3.29 USD | ≈ 15.00 USD/ay | ≈ 414.70 USD (sürekli kullanım indirimiyle ≈ 352.31 USD) |
| europe-west1, on-demand, lisans ücretsiz imaj (RHEL BYOS / CentOS Stream) | ≈ 1.73 USD | ≈ 2.59 USD | ≈ 15.00 USD/ay | ≈ 330.61 USD (sürekli kullanım indirimiyle ≈ 268.22 USD) |
| europe-west1, Spot, lisans ücretsiz imaj — **ücretsiz denemede kullanılamaz** | ≈ 0.39 USD | ≈ 0.59 USD | ≈ 15.00 USD/ay | ≈ 86.80 USD |
| europe-west3 (Frankfurt), on-demand, lisans ücretsiz imaj — karşılaştırma | ≈ 2.02 USD | ≈ 3.03 USD | ≈ 18.00 USD/ay | ≈ 387.01 USD |
| europe-west3, Spot, lisans ücretsiz imaj — karşılaştırma | ≈ 0.95 USD | ≈ 1.43 USD | ≈ 18.00 USD/ay | ≈ 191.95 USD |

Hesap yöntemi: oturum = saat × (makine + IP + varsa RHEL lisansı). PAYG satırında saatlik toplam 0.427336 + 0.005 + 0.1152 = 0.547536 USD'dir. Disk, VM durmuş olsa da her saat ücretlenir (europe-west1'de 150 GB için ≈ 0.0205 USD/saat); oturum sütunlarına eklenmedi. Aylık = 730 saat × (makine + IP + lisans) + disk. Sürekli kullanım indirimi (sustained use discount) N2 makinelerinde en fazla %20'dir, yalnızca makine ücretine uygulanır (lisans ücretine uygulanmadığı varsayıldı) ve yalnızca ayın büyük kısmında açık kalan VM'de anlamlıdır. PAYG ile Spot birlikte kullanılırsa lisans ücreti indirimsiz eklenir (≈ +0.1152 USD/saat). Yalnızca tek OpenShift sürümü kullanacaksanız 100 GB disk yeter; bu durumda disk ücreti ayda ≈ 10 USD olur (Faz B'deki disk hesabına bakın).

Bilmeniz gerekenler:

- **VM durdurulduğunda makine ve lisans ücreti durur, disk ücreti durmaz.** Disk ücreti VM'i silene kadar sürer. (RHEL lisansı, VM'in çalıştığı süreye göre saniye bazında ücretlenir.)
- **Unutulan VM pahalıdır:** europe-west1'de RHEL 10 PAYG imajlı on-demand VM açık kaldığı her gün ≈ 13.14 USD tutar (lisans ücretsiz imajla ≈ 10.38 USD). Bu rehber üç koruma kullanır: çalışma süresi sınırı (Faz B), gece otomatik durdurma (Faz C) ve bütçe uyarısı (aşağıda).
- **Statik IP kullanmayın.** Statik IP, VM durmuşken de ücretlenir. Geçici IP, VM durunca bırakılır ve ücretlenmez; dezavantajı, her açılışta IP adresinin değişmesidir.
- **İndirmeler ücretsizdir.** İnternetten VM'e gelen trafik (paketler, bundle) ücretlendirilmez. VM'den size giden trafik (SSH tüneli, Console) ayda ilk 1 GiB'tan sonra ücretlenir (Premium katman, Avrupa'ya ≈ 0.12 USD/GiB); lab kullanımında küçük bir tutardır.
- **Spot VM ücretsiz denemede oluşturulamaz.** 2026-12-07 tarihli gerçek çalıştırmada ücretsiz deneme projesinin kotaları `CPUS_ALL_REGIONS = 16` ve `PREEMPTIBLE_CPUS = 0` idi (A.7); Spot VM'ler bu kotayı kullanır ve deneme hesabında kota artışı istenemez. Ücretli bir hesapta Spot, pratik ve hazırlık için ucuz bir seçenektir; ama Google kapasiteye ihtiyaç duyduğunda VM'i en fazla ~30 saniyelik uyarıyla durdurur, CRC VM temiz kapanmaz ve cluster bozulabilir. Canlı derste on-demand kullanın.
- **Ücretsiz deneme (Free Trial):** 300 USD kredi, 90 gün. RHEL 10 PAYG ile 6 saatlik on-demand oturumlarda, 90 günlük disk ücreti (≈ 45 USD) düşüldükten sonra kabaca 75 oturuma yeter (lisans ücretsiz imajla kabaca 95 oturum; tahmin).

### Bütçe uyarısı kurun (zorunlu öneri)

Bütçe (budget), harcamanız belirlediğiniz tutarın belirli yüzdelerine ulaştığında size e-posta gönderir. **Harcamayı durdurmaz**, yalnızca uyarır. İlk uyarı birkaç saat gecikebilir.

> **Uyarı — Ücretsiz denemede krediler bütçeyi susturur:** Google, bütçe uyarılarını indirimler ve krediler düşüldükten sonraki tutara göre hesaplar; kredi harcamayı karşıladığı sürece eşik hiç aşılmaz ve **e-posta gelmez** (<https://docs.cloud.google.com/billing/docs/how-to/budgets>, doğrulama 2026-12-07). Bu yüzden varsayılan ayarlarla (aylık dönem, krediler dahil) kurulan bir bütçe ücretsiz denemede hiç uyarmaz. 2026-12-07 tarihli gerçek çalıştırmada bunun yerine **kredileri hariç tutan** (`EXCLUDE_ALL_CREDITS`), deneme süresini kapsayan **özel dönemli** (custom range) ve yalnızca bu projeyi kapsayan bir bütçe kullanıldı. Böylece bütçe, kredinizden ne kadar tükettiğinizi brüt tutar olarak izler.

**Console'da:**

1. Sol üstteki menüden **Billing (Faturalandırma)** → **Cost management** → **Budgets & alerts** sayfasını açın.
2. **Create budget**'a tıklayın. Seçenek sorulursa **Alerts only** (yalnızca uyarı) seçin. Bütçeye bir ad verin, ör. `crc-kredi-esigi`. **Next**.
3. **Scope (Kapsam):**
   - **Time range:** **Custom range** seçin; başlangıç olarak bugünü, bitiş olarak ücretsiz denemenin bittiği günü girin. (Ücretli hesapta **Monthly** kalabilir.)
   - **Projects:** Yalnızca bu rehber için açtığınız projeyi seçin.
   - **Krediler:** Kredi/indirim kutularının **hepsinin işaretini kaldırın** (özellikle **Promotions**). Console sürümüne göre bu bölüm **Credits** veya **Savings** adıyla görünür. Bu, "kredileri hariç tut" demektir.
   - **Next**.
4. **Amount (Tutar):** **Specified amount** seçip tutarı faturalandırma hesabınızın para birimiyle girin. Krediler hariç tutulduğu için bu tutar, deneme kredinizin ne kadarını tüketince uyarılmak istediğinizi gösterir (ör. kredinin tamamı veya bir kısmı). **Next**.
5. **Actions (Eylemler):** Varsayılan eşikler %50, %90 ve %100'dür (gerçekleşen harcama). İsterseniz bir de **Forecasted** (öngörülen) %100 eşiği ekleyin. E-posta alıcıları varsayılan olarak faturalandırma hesabı yöneticileri ve kullanıcılarıdır; tek projelik bütçede proje sahiplerine de gönderilebilir. **Finish**.

**Aynı işi `gcloud` ile (Cloud Shell'de veya yerel terminalde):** Önce faturalandırma hesabınızın kimliğini ve para birimini öğrenin:

```bash
gcloud billing accounts list
export BILLING_ACCOUNT="000000-000000-000000"
gcloud billing accounts describe "$BILLING_ACCOUNT" --format="value(displayName,currencyCode,open)"
```

- `gcloud billing accounts list`: Erişebildiğiniz faturalandırma hesaplarını ve kimliklerini (`ACCOUNT_ID`) listeler. İkinci satırdaki örnek kimliği kendi kimliğinizle değiştirin.
- `--format="value(...)"`: Hesabın adını, para birimini (ör. `USD`, `TRY`) ve açık olup olmadığını gösterir. Bütçe tutarı bu para biriminde yazılmalıdır.

Sonra bütçeyi oluşturun (tutarı, para birimini ve tarihleri kendinize göre değiştirin):

```bash
gcloud billing budgets create \
  --billing-account="$BILLING_ACCOUNT" \
  --display-name="crc-kredi-esigi" \
  --budget-amount=300USD \
  --filter-projects="projects/$PROJECT_ID" \
  --credit-types-treatment=exclude-all-credits \
  --start-date=2026-12-07 \
  --end-date=2027-03-06 \
  --threshold-rule=percent=0.5 \
  --threshold-rule=percent=0.9 \
  --threshold-rule=percent=1.0
```

- `--budget-amount=300USD`: Bütçe tutarı. Para birimi yazılırsa faturalandırma hesabının para birimiyle aynı olmalıdır (ör. hesap `TRY` ise `...TRY`).
- `--filter-projects="projects/$PROJECT_ID"`: Bütçeyi yalnızca bu projeyle sınırlar. Verilmezse hesaptaki tüm projeler sayılır. (`$PROJECT_ID` değişkeni A.5'te tanımlanır; bütçeyi A.5'ten önce kuruyorsanız proje kimliğinizi doğrudan yazın.)
- `--credit-types-treatment=exclude-all-credits`: Kredileri hesaba katmaz; ücretsiz denemede uyarının çalışmasını sağlayan ayar budur.
- `--start-date` / `--end-date`: Yinelenmeyen özel dönem. Bitiş tarihi olarak denemenizin bittiği günü yazın. Özel dönem kullanırken `--calendar-period` **verilmez**; ikisi birlikte kullanılamaz. Ücretli hesapta özel dönem yerine `--calendar-period=month` yazabilirsiniz.
- `--threshold-rule=percent=0.5`: Uyarı eşiği, 0.0–1.0 arası oran (0.5 = %50). Birden çok kez verilebilir. Öngörülen harcamaya göre eşik için `percent=1.0,basis=forecasted-spend` yazılır.

Bayraklar resmî `gcloud billing budgets create` başvurusundan doğrulandı (<https://docs.cloud.google.com/sdk/gcloud/reference/billing/budgets/create>, 2026-12-07). Başvuru tarih biçimini belirtmez; `YYYY-AA-GG` biçimi gerçek çalıştırmada kullanıldı. Gerçek çalıştırmada bütçe önce dönem verilmeden oluşturuldu, ardından `gcloud billing budgets update BUTCE_KIMLIGI --billing-account="$BILLING_ACCOUNT" --start-date=... --end-date=...` ile özel döneme çevrildi; iki yol aynı sonucu verir. Komut Cloud Billing Budget API'sinin etkin olmadığını söylerse hata iletisindeki API'yi etkinleştirip tekrar deneyin.

Kontrol edin:

```bash
gcloud billing budgets list --billing-account="$BILLING_ACCOUNT" --format="value(name,displayName)"
gcloud billing budgets describe BUTCE_KIMLIGI --billing-account="$BILLING_ACCOUNT" --format="yaml(displayName,amount.specifiedAmount,budgetFilter.customPeriod,budgetFilter.creditTypesTreatment)"
```

- `BUTCE_KIMLIGI`: `list` çıktısındaki `name` değerinin son parçası (`billingAccounts/.../budgets/` sonrası).
- Beklenen: `creditTypesTreatment: EXCLUDE_ALL_CREDITS` ve `customPeriod` altında başlangıç ve bitiş tarihleri.

![Bütçe: kredileri hariç tutan, özel dönemli bütçenin gcloud ile oluşturulması ve describe çıktısı](images/a-budget.png)

*Gerçek çalıştırma (2026-12-07): bütçe `exclude-all-credits` ile oluşturuldu, `update` ile özel döneme çevrildi; `describe` çıktısında `EXCLUDE_ALL_CREDITS` ve `customPeriod` görünüyor.*

> **Not:** Bazı hizmetler için "spend cap" (harcama tavanı) türü bütçe de vardır; tavan aşılınca ilgili hizmetler durdurulur. Compute Engine'in bu türe uygun olup olmadığı doğrulanmadı (doğrulanmalı). Bu rehber yalnızca uyarı bütçesine dayanır.

## Ön koşullar

- [ ] **Google hesabı** (Gmail veya Google Workspace).
- [ ] **Google Cloud faturalandırma hesabı** veya **ücretsiz deneme**. Kayıt sırasında kredi kartı veya başka bir ödeme yöntemi istenir. Ücretsiz deneme koşulları (2026-12-07, <https://docs.cloud.google.com/free/docs/free-cloud-features>):
  - 300 USD kredi, 90 gün; müşteri başına bir kez.
  - Deneme hesabıyla **kota artışı istenemez**, GPU eklenemez, Windows Server VM çalıştırılamaz, Marketplace kullanılamaz.
  - Süre veya kredi bitince kaynaklar durdurulur; ücretli hesaba geçmezseniz bir süre sonra silinir. Ücretli hesaba kendiniz geçmedikçe kartınızdan ücret alınmaz.
  - Deneme hesabının varsayılan vCPU kotası güncel dokümanda yazmıyor. 2026-12-07 tarihli gerçek çalıştırmadaki deneme projesinde `CPUS_ALL_REGIONS` kotası **16**, `PREEMPTIBLE_CPUS` kotası **0** idi. Bu rehberdeki VM 8 vCPU ister ve 16'ya sığar; Faz A.7'de kendi kotanızı kontrol edeceksiniz. Kota yetmezse deneme hesabında artıramazsınız.
  - İç içe sanallaştırma deneme hesabında çalıştı (gerçek çalıştırma, Faz D.2). **Spot VM ücretsiz denemede oluşturulamaz** (`PREEMPTIBLE_CPUS = 0`); on-demand VM kullanın.
- [ ] **Red Hat hesabı** (ücretsiz): pull secret'ı indirmek için gerekir. Ana yoldaki RHEL 10 PAYG host için Red Hat aboneliği veya kayıt gerekmez.
- [ ] *(Yalnızca isteğe bağlı BYOS yolu için)* **Developer Subscription for Individuals** (ücretsiz): <https://developers.redhat.com> üzerinden Red Hat Developer programına katılın; abonelik hesabınıza eklenir. Koşullar (<https://developers.redhat.com/articles/faqs-no-cost-red-hat-enterprise-linux>, doğrulama 2026-12-07): bireyler için; 1 yıllık, yenilenebilir; en fazla 16 fiziksel veya sanal sistem; Cloud Access dahil; destek yok (self-support).
- [ ] *(Yalnızca isteğe bağlı BYOS yolu için)* **Google Grubu:** Red Hat Cloud Access, BYOS imajlarını bir Google Grubu e-posta adresine açar (Faz A.3'te oluşturacaksınız).
- [ ] **Pull secret:** Red Hat hesabınızla <https://console.redhat.com/openshift/create/local> sayfasından indirilir (Faz F). Sayfadaki düğme adları giriş gerektirdiği için doğrulanmadı.
- [ ] **Bilgisayarınızda:** güncel bir tarayıcı ve macOS'un kendi `ssh` istemcisi. `gcloud` komutları için iki yol da geçerlidir: tarayıcıdaki **Cloud Shell** (kurulum gerekmez) veya bilgisayarınıza kurduğunuz **Google Cloud CLI** ile yerel terminal. Komutlar iki yerde de aynıdır.
- [ ] **Bilgi:** Linux komut satırına temel aşinalık (M01) ve SSH'nin ne olduğu (M02). Bilmiyorsanız da komutlar tek tek açıklanmıştır.

> **Uyarı — Gizli bilgiler:** Pull secret, Red Hat parolanız, `kubeadmin` parolası, SSH özel anahtarı ve oturum token'ları gizlidir. Bunları hiçbir repoya, ekran görüntüsüne, sohbet kanalına veya `evidence/` dosyasına koymayın. Kanıt kaydederken proje kimliğinizi, grup e-postanızı ve IP adreslerinizi de maskeleyin.

## Yardımcı betikler hakkında

Her fazda önce komutları **elle** çalıştırmayı öğreneceksiniz; ardından aynı işi yapan yardımcı betik (script) gösterilir. Betikler `environments/ENV-01-openshift-local/gcp/` klasöründedir:

| Betik | Nerede çalışır | Ne yapar | Onay |
|---|---|---|---|
| `config.env.example` | — | Ayar şablonu. `config.env` adıyla kopyalayıp düzenlersiniz. Gizli bilgi içermez. İmaj (`IMAGE_PROJECT`, `IMAGE_FAMILY`/`IMAGE_NAME`), disk, SSH erişimi (`SSH_SOURCE_RANGE`) ve OpenShift Local sürümü (`CRC_VERSION`) buradan seçilir | — |
| `01-preflight-local.sh` | Cloud Shell / yerel gcloud | Salt okunur ön kontroller: kimlik, proje, faturalandırma, API, ağ, makine tipi, imaj (BYOS seçildiyse erişim dahil), kota | Değişiklik yapmaz |
| `02-create-vm.sh` | Cloud Shell / yerel gcloud | SSH güvenlik duvarı kuralını ve VM'i oluşturur; VM'e betikleri kopyalama komutunu yazdırır | `--yes` + `yes` yazma; **ücretli** |
| `03-auto-stop-schedule.sh` | Cloud Shell / yerel gcloud | Gece otomatik durdurma zamanlamasını kurar; hizmet hesabı rolünü yalnızca `--grant-service-agent-role` ile verir | `--yes` (rol için ayrıca onay) |
| `04-tunnel.sh` | Mac (gcloud gerekir) veya Cloud Shell | SOCKS tünelini yalnızca `127.0.0.1` üzerinde açar; `oc` ve tarayıcı ayarlarını yazdırır | Değişiklik yapmaz |
| `05-stop-vm.sh` | Cloud Shell / yerel gcloud | Önce VM içinde `crc stop`, sonra VM'i durdurur | `--yes` |
| `06-start-vm.sh` | Cloud Shell / yerel gcloud | Durmuş VM'i başlatır | `--yes` + `yes` yazma; **ücretli** |
| `99-delete-vm.sh` | Cloud Shell / yerel gcloud | VM'i ve diskini siler; isteğe bağlı kural ve zamanlamayı da; kalan ücretli kaynakları listeler | `--yes` + VM adını yazma; **yıkıcı** |
| `vm/10-host-prep.sh` | GCP VM içinde | Host kontrolleri; paket kurulumu, libvirt soketleri, `libvirt` grubu, linger | `--yes` |
| `vm/20-install-crc.sh` | GCP VM içinde | Bir OpenShift Local sürümünü indirir, doğrular, `~/.local/bin/crc-<sürüm>` olarak kurar; etkin sürümse yapılandırır ve `crc setup` çalıştırır | `--yes` |
| `vm/25-switch-crc-version.sh <SÜRÜM>` | GCP VM içinde | Etkin sürümü değiştirir: mevcut cluster'ı durdurur ve **siler**, `crc` bağlantısını yeni sürüme çevirir | `--yes` + `delete` yazma; **cluster için yıkıcı** |
| `vm/30-start-crc.sh <pull-secret-yolu>` | GCP VM içinde | Pull secret dosyasını denetler (içeriğini göstermez) ve cluster'ı başlatır | `--yes` |

Ortak davranış:

- Değişiklik yapan her betik `--yes` verilmezse **yalnızca planı yazdırır**, hiçbir şeyi değiştirmez. Önce planı okuyun, sonra `--yes` ile çalıştırın.
- Ücretli veya yıkıcı betikler `--yes` ile bile etkileşimli onay ister (`yes`, VM adı veya `delete` yazmanız gerekir) ve bir terminale bağlı değillerse (ör. bir boru hattında) çalışmayı reddeder.
- `SSH_SOURCE_RANGE="35.235.240.0/20"` ise tüm `ssh`/`scp` işlemleri IAP üzerinden (`--tunnel-through-iap`) yapılır; başka bir aralık (ör. kendi IP'niz `/32`) verirseniz doğrudan SSH kullanılır. `0.0.0.0/0` reddedilir.

Betiklerin seçeneklerini her zaman önce `--help` ile okuyun. Betikleri anlamadan çalıştırmayın; her biri, rehberdeki elle adımların otomatik halidir. Betiklerin kendi özeti: [gcp/README.md](gcp/README.md). BYOS yolunda gereken Red Hat kaydı (`subscription-manager register`) ve Cloud Access bağlantısı betiklere bırakılmaz; elle yapılır. Ana yoldaki PAYG imajında kayıt gerekmez.

---

## Faz A — Google Cloud projesi, gcloud ve (isteğe bağlı) Red Hat Cloud Access

**Ne ve neden:** Tüm kaynakları yalnızca bu kurs için açılmış ayrı bir projede toplayacaksınız. Böylece maliyeti tek yerden izler, işiniz bitince projeyi bütünüyle kapatabilirsiniz. İsteğe bağlı BYOS yolunu seçerseniz Red Hat aboneliğinizi Google Cloud'a da bağlarsınız (A.3); ana yoldaki PAYG imajı için bu adım gerekmez. `gcloud` komutlarını Cloud Shell'de veya Google Cloud CLI kurulu yerel terminalinizde çalıştırabilirsiniz; ikisi de geçerlidir.

### A.1 Ücretsiz deneme veya faturalandırma

1. <https://cloud.google.com/free> adresinden Google hesabınızla kaydolun ve ücretsiz denemeyi başlatın (veya mevcut faturalandırma hesabınızı kullanın).
2. Console'da **Billing** sayfasında faturalandırma hesabınızın göründüğünü kontrol edin.

### A.2 Proje oluşturma

Console'da sol üstteki proje seçicisinden **New project**'e tıklayın. Proje adı serbesttir; **proje kimliği (project ID)** ise:

- 6–30 karakter, küçük harf, rakam ve tire içerir, harfle başlar,
- tüm Google Cloud'da benzersizdir ve **sonradan değiştirilemez**.

Proje oluşunca projenin faturalandırma hesabına bağlı olduğunu kontrol edin (**Billing** → **Account management** veya proje ayarları).

> **İpucu:** Aynı işi Cloud Shell'den de yapabilirsiniz: `gcloud projects create PROJE_ID` ve ardından `gcloud billing accounts list` ile hesap kimliğini bulup `gcloud billing projects link PROJE_ID --billing-account=HESAP_KIMLIGI`. İlk seferde Console yolu daha anlaşılırdır.

### A.3 (İsteğe bağlı, yalnızca BYOS) Red Hat Cloud Access bağlantısını başlatın

> **Not:** Ana yolu (RHEL 10 PAYG) izliyorsanız bu adımı **atlayın** ve A.4'e geçin. A.3 yalnızca, lisans ücreti ödemeden kendi Developer Subscription'ınızla BYOS imajını kullanmak istiyorsanız gerekir. 2026-12-07 tarihli gerçek çalıştırmada Cloud Access bağlantısı kurulmadığı için `rhel-byos-cloud` imajları erişilebilir değildi; çalıştırma PAYG imajıyla yapıldı.

Red Hat, BYOS imajlarını Google Cloud'da `rhel-byos-cloud` adlı herkese açık bir projede yayınlar, ama bu imajları yalnızca Red Hat aboneliğine bağlanmış Google kimliklerine gösterir. Bağlantı, tek tek kullanıcılarla değil bir **Google Grubu** ile kurulur (<https://docs.cloud.google.com/compute/docs/instances/create-rhel-byos-vm>, doğrulama 2026-12-07).

1. **Google Grubu oluşturun:** <https://groups.google.com> adresinde **Create group** ile bir grup açın (ör. `adiniz-rhel-byos`). Grubu oluşturan siz olduğunuz için üyesisiniz. Grubun e-posta adresini (ör. `adiniz-rhel-byos@googlegroups.com`) not edin. Google Cloud'a hangi hesapla giriyorsanız o hesabın grupta üye olduğundan emin olun.
2. **Red Hat Customer Portal'da Cloud Access'i açın:** <https://access.redhat.com> adresine Red Hat hesabınızla girin, menüden **Cloud Access**'i seçin.
3. **Enable a new provider** → **Google Compute Engine**'i seçin.
4. **Google Compute Engine ID** alanına grubun e-posta adresini yazın.
5. Etkinleştirilecek ürünlerde Red Hat Enterprise Linux'u seçip **Enable**'a tıklayın.

Google'ın dokümanına göre bağlantının etkinleşmesi **3–4 saat** sürebilir. Bu sürede Faz A'nın kalanını yapabilirsiniz; BYOS imajıyla VM oluşturmak (Faz B.3) için bağlantının etkinleşmesini beklersiniz. Developer Subscription'ın Cloud Access ürün listesinde nasıl göründüğü ve bu akışın uçtan uca çalıştığı doğrulanmalı.

> **İpucu:** Beklemek istemiyorsanız ana yoldaki PAYG imajıyla hemen başlayın. PAYG'den BYOS'a sonra geçmek, VM'i silip BYOS imajıyla yeniden oluşturmak demektir (J.1 + J.2, sonra B.0 ve B.3).

### A.4 Cloud Shell'i veya yerel terminali açma

`gcloud` komutlarını iki yerden çalıştırabilirsiniz; ikisi de geçerlidir ve komutlar aynıdır:

- **Cloud Shell** (aşağıda): kurulum gerektirmez.
- **Yerel terminal:** Google Cloud CLI'ı bilgisayarınıza kurup (<https://cloud.google.com/sdk/docs/install>) `gcloud init` ile hesabınızı ve projenizi seçtiyseniz rehberdeki tüm `gcloud` komutları orada da aynen çalışır. Rehberde "Cloud Shell'de" yazan her yer, sizin için "`gcloud` çalıştırdığınız terminalde" demektir.

Console'un sağ üstündeki **Activate Cloud Shell** (`>_`) simgesine tıklayın. Alt tarafta bir terminal açılır. Cloud Shell'de `gcloud` kurulu ve hesabınızla oturum açılmış durumdadır.

Cloud Shell sınırları (<https://docs.cloud.google.com/shell/docs/quotas-limits>, doğrulama 2026-12-07):

- Ev dizininiz (`$HOME`) için 5 GB kalıcı disk; diğer her şey oturum bitince silinir.
- 40 dakika işlem yapılmazsa oturum kapanır; bir oturum en fazla 12 saat sürer.
- Haftalık varsayılan kullanım kotası 50 saattir.
- 120 gün hiç kullanılmazsa ev dizini silinir.

> **Not:** Google Cloud CLI kurulumu birkaç yüz MB disk kaplar; disk alanınız azsa Cloud Shell'de kalın.

### A.5 Oturum değişkenleri

Komutları her seferinde proje kimliği yazmadan, hatasız çalıştırmak için değişkenleri bir dosyada tutacaksınız. Cloud Shell'in ev dizini kalıcı olduğu için dosya oturumlar arasında korunur; yerel terminalde de ev dizininizde kalır.

```bash
cat > ~/crc-env.sh <<'EOF'
export PROJECT_ID="kendi-proje-kimliginiz"
export REGION="europe-west1"
export ZONE="europe-west1-b"
export VM_NAME="crc-host"
# Host image. Main path: RHEL 10 pay-as-you-go (PAYG), license billed hourly by Google.
export IMAGE_PROJECT="rhel-cloud"
export IMAGE_FAMILY="rhel-10"
# Optional: RHEL 10 BYOS, only after Red Hat Cloud Access is linked (A.3);
# family name to be confirmed in Faz B.0.
#   RHEL 10 BYOS:     IMAGE_PROJECT="rhel-byos-cloud" IMAGE_FAMILY="rhel-10-byos"
# Fallbacks (Ek A):
#   RHEL 9 PAYG:      IMAGE_PROJECT="rhel-cloud"      IMAGE_FAMILY="rhel-9"
#   RHEL 9 BYOS:      IMAGE_PROJECT="rhel-byos-cloud" IMAGE_FAMILY="rhel-9-byos"
#   CentOS Stream 9:  IMAGE_PROJECT="centos-cloud"    IMAGE_FAMILY="centos-stream-9"
#   CentOS Stream 10: IMAGE_PROJECT="centos-cloud"    IMAGE_FAMILY="centos-stream-10"
EOF
nano ~/crc-env.sh
```

`nano` düzenleyicisinde `kendi-proje-kimliginiz` yerine kendi proje kimliğinizi yazın, `Ctrl+O` ve `Enter` ile kaydedin, `Ctrl+X` ile çıkın. Ardından değişkenleri yükleyin:

```bash
source ~/crc-env.sh
echo "$PROJECT_ID $REGION $ZONE $VM_NAME $IMAGE_PROJECT/$IMAGE_FAMILY"
```

- `cat > dosya <<'EOF' ... EOF`: İki `EOF` arasındaki metni dosyaya yazar. `#` ile başlayan satırlar açıklamadır.
- `source`: Dosyadaki `export` satırlarını mevcut terminale yükler.

> **Uyarı:** Cloud Shell her yeniden açıldığında değişkenler kaybolur. Her yeni oturumda önce `source ~/crc-env.sh` çalıştırın. Aşağıdaki tüm komutlar bu değişkenleri kullanır.

### A.6 Varsayılan proje ve API'ler

```bash
gcloud config set project "$PROJECT_ID"
gcloud config set compute/region "$REGION"
gcloud config set compute/zone "$ZONE"
gcloud services enable compute.googleapis.com iap.googleapis.com
```

- `gcloud config set project`: Sonraki `gcloud` komutlarının hangi projede çalışacağını belirler.
- `compute/region`, `compute/zone`: Varsayılan bölge ve zone. Rehberdeki komutlar bunları ayrıca `--zone` ile de verir; bu ayar bir güvenlik ağıdır.
- `gcloud services enable`: Compute Engine API'sini (VM'ler için) ve IAP API'sini (internete port açmadan SSH için) projede etkinleştirir. API'yi etkinleştirmek tek başına ücret doğurmaz. İlk seferde bir iki dakika sürebilir. IAP üzerinden SSH için IAP API'sinin mutlaka etkin olması gerekip gerekmediği doğrulanmalı; etkinleştirmek zarar vermez.

### A.7 Makine tipi ve kota kontrolü

Önce seçtiğiniz zone'da `n2-standard-8` makine tipinin bulunduğunu doğrulayın:

```bash
gcloud compute machine-types describe n2-standard-8 --zone="$ZONE" --format="value(name,guestCpus,memoryMb)"
```

**Örnek çıktı:**

```text
n2-standard-8	8	32768
```

Şimdi kotaları kontrol edin. VM 8 vCPU ister; hem bölgesel N2 kotası hem de tüm bölgeler için toplam CPU kotası en az 8 boş vCPU bırakmalıdır. `PREEMPTIBLE_CPUS` satırı, Spot VM oluşturup oluşturamayacağınızı gösterir.

```bash
gcloud compute regions describe "$REGION" --flatten="quotas[]" --format="table(quotas.metric,quotas.limit,quotas.usage)" | grep -E "METRIC|^CPUS |^N2_CPUS |^PREEMPTIBLE_CPUS |^DISKS_TOTAL_GB |^IN_USE_ADDRESSES "
gcloud compute project-info describe --flatten="quotas[]" --format="table(quotas.metric,quotas.limit,quotas.usage)" | grep -E "METRIC|CPUS_ALL_REGIONS"
```

- `--flatten="quotas[]"`: Kota listesini satır satır açar.
- `--format="table(...)"`: Yalnızca kota adı, sınır ve kullanım sütunlarını gösterir.
- `grep -E`: İlgili satırları süzer.

**Örnek çıktı** (sayılar hesabınıza göre değişir; değerler 2026-12-07 tarihli ücretsiz deneme projesindeki gerçek çalıştırmadan):

```text
METRIC                LIMIT   USAGE
CPUS                  200.0   0.0
DISKS_TOTAL_GB        2458.0  0.0
IN_USE_ADDRESSES      8.0     0.0
N2_CPUS               200.0   0.0
PREEMPTIBLE_CPUS      0.0     0.0
METRIC                LIMIT   USAGE
CPUS_ALL_REGIONS      16.0    0.0
```

Beklenen: `N2_CPUS`, `CPUS` ve `CPUS_ALL_REGIONS` için `LIMIT - USAGE` en az 8; `DISKS_TOTAL_GB` için en az 150. Aynı bilgiyi Console'da **IAM & Admin** → **Quotas & system limits** sayfasında da görebilirsiniz. Komut çıktısındaki sütun düzeni gcloud sürümüne göre değişebilir. (Örnekteki `IN_USE_ADDRESSES` satırı gerçek çalıştırmada süzülmedi; değeri örnektir.)

Ücretsiz denemede tablodaki en dar kota `CPUS_ALL_REGIONS = 16`'dır: bölgesel `CPUS` ve `N2_CPUS` 200 görünse bile tüm projede aynı anda en fazla 16 vCPU kullanabilirsiniz. 8 vCPU'luk bir VM buna sığar.

> **Uyarı — Ücretsiz denemede Spot yok:** `PREEMPTIBLE_CPUS` sınırı `0` ise Spot VM oluşturamazsınız. Ücretsiz denemede bu kota artırılamaz; B.3'teki **on-demand** komutu kullanın, Spot varyantını atlayın.

![A.7 kota kontrolü: n2-standard-8 makine tipi, PREEMPTIBLE_CPUS 0, N2_CPUS 200 ve CPUS_ALL_REGIONS 16](images/a7-quota.png)

*Gerçek çalıştırma (ücretsiz deneme, 2026-12-07): `n2-standard-8` zone'da mevcut; `PREEMPTIBLE_CPUS` 0 (Spot yok), `CPUS_ALL_REGIONS` 16.*

> **Uyarı:** Kota yetersizse ücretsiz deneme hesabında artış isteyemezsiniz. Seçenekleriniz: başka bir bölgeyi denemek, ücretli hesaba geçmek (sizin kararınız, maliyet doğurur) veya bu rehber yerine Developer Sandbox'ı (ENV-00) kullanmak. Daha küçük bir makine (ör. 4 vCPU) **önerilmez**: OpenShift Local en az 4 CPU ister ve host'a hiç pay kalmaz.

### A.8 Aynı işi betikle yapmak

Kurs reposunu Cloud Shell'e alın ve ayar dosyasını hazırlayın (repo özelse erişim izniniz olmalıdır):

```bash
git clone https://github.com/hakanbayraktar/openshift.git ~/openshift
cd ~/openshift/environments/ENV-01-openshift-local/gcp
cp config.env.example config.env
nano config.env
```

`config.env` içinde en az `PROJECT_ID`, `IMAGE_PROJECT`, `IMAGE_FAMILY` (veya `IMAGE_NAME`), `BOOT_DISK_SIZE_GB`, `SSH_SOURCE_RANGE` ve `CRC_VERSION` değerlerini kontrol edin. Cloud Shell'den çalışıyorsanız `SSH_SOURCE_RANGE="35.235.240.0/20"` (IAP) olarak kalmalıdır; Cloud Shell'in sabit IP'si yoktur. Bu dosya repoya girmez (`.gitignore`). Sonra salt okunur ön kontrolleri çalıştırın; hiçbir şey oluşturmaz:

```bash
./01-preflight-local.sh
```

`config.env.example` varsayılan olarak ana yoldaki PAYG imajını (`IMAGE_PROJECT="rhel-cloud"`, `IMAGE_FAMILY="rhel-10"`) kullanır; BYOS satırları açıklama olarak durur. İsteğe bağlı Red Hat Cloud Access bağlantısı (A.3) betikle yapılmaz; her zaman Console'dan elle yapılır.

### Doğrulama (Faz A)

```bash
gcloud config list
gcloud services list --enabled --filter="config.name:compute.googleapis.com OR config.name:iap.googleapis.com" --format="value(config.name)"
```

**Örnek çıktı:**

```text
[compute]
region = europe-west1
zone = europe-west1-b
[core]
account = ornek.kullanici@gmail.com
disable_usage_reporting = True
project = ornek-proje-123456

Your active configuration is: [cloudshell-12345]
compute.googleapis.com
iap.googleapis.com
```

Beklenen: `project` sizin proje kimliğiniz; iki API de listede; A.7'de kota yeterli; bütçe krediler hariç ve proje kapsamlı olarak kurulu. Yerel terminalde `Your active configuration is` satırında `default` gibi farklı bir ad görebilirsiniz. BYOS yolunu seçtiyseniz A.3'teki Cloud Access sağlayıcısı Red Hat portalında görünüyor.

---

## Faz B — İç içe sanallaştırmalı VM'i oluşturma

**Ne ve neden:** OpenShift Local'ı çalıştıracak GCP VM'ini oluşturacaksınız. Seçimlerin gerekçesi:

| Seçim | Değer | Neden |
|---|---|---|
| Makine tipi | `n2-standard-8` (8 vCPU, 32 GiB) | Intel işlemcili; iç içe sanallaştırmayı destekler. 8 vCPU = 4 fiziksel çekirdek × 2 iş parçacığı; OpenShift Local'ın "4 fiziksel çekirdek" asgarisini karşılar. 32 GiB, CRC VM'ine 24 GiB verip izlemeyi açmaya yeter |
| Desteklenmeyen seriler | E2, Arm, AMD (N4D hariç), bellek optimize (M4/M4N hariç) | Google Cloud bu serilerde iç içe sanallaştırma sunmaz |
| İşlemci seviyesi | x86-64-v3 | RHEL 10, x86-64-v3 (AVX2 gibi komut setleri) gerektirir. N2'nin Intel Cascade Lake / Ice Lake işlemcileri bu seviyeyi karşılar; Google Cloud'un RHEL 10 için hariç tuttuğu seriler arasında N2 yoktur. Faz D.2'de kontrol edeceksiniz |
| İşletim sistemi | RHEL 10 PAYG (`rhel-cloud` / `rhel-10`); isteğe bağlı RHEL 10 BYOS (`rhel-byos-cloud`) | [Host işletim sistemi seçimi](#host-işletim-sistemi-seçimi) |
| Disk | **150 GB** `pd-balanced` | İki OpenShift sürümünün bundle'ını birlikte tutmak için (hesap aşağıda) |
| Çalışma süresi sınırı | 8 saat, sonra `STOP` | Unutulan VM'e karşı güvenlik ağı. Süre VM her başlatıldığında yeniden sayılır |
| Ağ etiketi | `crc-host-ssh` | Yalnızca bu VM'e uygulanan SSH güvenlik duvarı kuralı için |

**Disk hesabı** (2026-12-07 tarihli gerçek çalıştırmadaki ölçümlerle güncellendi):

| Kalem | Boyut | Dayanak |
|---|---|---|
| OpenShift 5.0.0 bundle (sıkıştırılmış, indirilen) | 5,345,623,457 bayt ≈ 5.0 GiB | `versions.yaml`, doğrulandı |
| OpenShift 4.22.14 bundle (sıkıştırılmış, indirilen) | 6,332,459,209 bayt ≈ 5.9 GiB | `versions.yaml`, doğrulandı |
| Bir sürümün bundle önbelleği (`~/.crc/cache`, sıkıştırılmış + açılmış) | ≈ 25 GB | **Ölçüldü** (gerçek çalıştırma, `crc setup` sonrası) |
| İki sürümün önbelleği birlikte | ≈ 50 GB | Tahmin: ölçülen değerin iki katı. İkinci sürümün önbelleği ölçülmedi; 4.22 bundle'ı daha büyük olduğu için biraz fazla olabilir |
| Çalışan tek cluster'ın diski | En fazla 80 GiB (`disk-size 80`, Faz F.3) | Aynı anda tek instance; ölçülmedi (Faz F çalıştırılmadı) |
| İşletim sistemi, paketler, `crc` programları, indirilen arşivler | ≈ 7 GB | **Ölçüldü**: `crc setup` sonrası toplam kullanım 32 GB − önbellek 25 GB |
| **Toplam** | ≈ 137 GB | 150 GB seçildi, ~13 GB pay kalır |

- Ölçüm: Gerçek çalıştırmada iki OpenShift Local programı kurulu ve bir sürümün önbelleği hazırken kök dosya sisteminde 150 GB'ın 32 GB'ı kullanılıyordu. Kendi değerlerinizi `df -h /` ve `du -sh ~/.crc/cache` ile ölçüp `field-notes.md`'ye yazın; disk daralırsa kullanmadığınız sürümün önbelleğini silin (H.5).
- Yalnızca tek sürüm kullanacaksanız 100 GB disk ile `disk-size 60` yeterli olmalıdır.
- Disk sonradan büyütülebilir ama küçültülemez.

### B.0 İmajı kontrol edin (Cloud Shell'de)

**Ana yol — RHEL 10 PAYG:** `rhel-cloud` projesindeki imajlar her projede görünür. Ailenin hangi imaja çözümlendiğini kontrol edin:

```bash
gcloud compute images describe-from-family "$IMAGE_FAMILY" --project="$IMAGE_PROJECT" --format="value(name,family,status)"
```

- `describe-from-family`: Ailenin (`rhel-10`) o anki en güncel imajını gösterir. `IMAGE_PROJECT` ve `IMAGE_FAMILY` A.5'te tanımlandı.

**Örnek çıktı** (imaj adındaki tarih değişir):

```text
rhel-10-v20261201	rhel-10	READY
```

Komut bir imaj adı döndürüyorsa B.1'e geçin. 2026-12-07 tarihli gerçek çalıştırmada bu aileden açılan VM RHEL 10.3 ile geldi.

**İsteğe bağlı — RHEL 10 BYOS:** A.3'teki Cloud Access bağlantısı etkinleştiyse RHEL BYOS imajlarını görebilirsiniz:

```bash
gcloud compute images list --project=rhel-byos-cloud --filter="name~rhel-10" --format="table(name,family,status)"
```

- `--project=rhel-byos-cloud`: Red Hat'in BYOS imajlarının bulunduğu proje.
- `--filter="name~rhel-10"`: Adında `rhel-10` geçenleri süzer.

**Örnek çıktı** (adlar ve aileler doğrulanmalı):

```text
NAME                       FAMILY        STATUS
rhel-10-byos-v20261201     rhel-10-byos  READY
```

- Listede bir `FAMILY` değeri görüyorsanız `~/crc-env.sh` içindeki `IMAGE_PROJECT="rhel-byos-cloud"` ve `IMAGE_FAMILY`'yi ona eşitleyin, `source ~/crc-env.sh` çalıştırın. Aile her zaman en güncel imajı seçer.
- `FAMILY` boşsa B.3'teki komutta `--image-family="$IMAGE_FAMILY"` yerine `--image=IMAJ_ADI` kullanın.
- Liste boşsa bağlantı henüz etkinleşmemiştir veya Google Cloud'a girdiğiniz hesap grupta değildir. 2026-12-07 tarihli gerçek çalıştırmada Cloud Access kurulmadığı için BYOS imajları erişilebilir değildi. Bekleyin veya ana yoldaki PAYG imajıyla devam edin.

### B.1 SSH için güvenlik duvarı kuralı (IAP)

Cloud Shell'in sabit bir IP adresi yoktur. Bu yüzden Cloud Shell'den (ve yerel terminalden `gcloud` ile) VM'e **IAP üzerinden** bağlanacaksınız. IAP bağlantıları Google'ın `35.235.240.0/20` adres aralığından gelir; bu aralığa yalnızca 22. portu açan bir kural oluşturun:

```bash
gcloud compute firewall-rules create crc-host-allow-ssh \
  --project="$PROJECT_ID" \
  --network=default \
  --direction=INGRESS \
  --action=ALLOW \
  --rules=tcp:22 \
  --source-ranges=35.235.240.0/20 \
  --target-tags=crc-host-ssh
```

- `crc-host-allow-ssh`: Kuralın adı.
- `--network=default`: Projeyle gelen varsayılan VPC ağı.
- `--direction=INGRESS --action=ALLOW`: Dışarıdan içeri gelen trafiğe izin verir.
- `--rules=tcp:22`: Yalnızca SSH portu.
- `--source-ranges=35.235.240.0/20`: Yalnızca IAP'nin adres aralığı.
- `--target-tags=crc-host-ssh`: Kural yalnızca bu etiketi taşıyan VM'lere uygulanır.

Güvenlik duvarı kuralı tek başına ücret doğurmaz.

### B.2 Varsayılan, herkese açık SSH kuralını gözden geçirin

Yeni projelerdeki `default` ağında genellikle tüm internete (`0.0.0.0/0`) 22. portu açan `default-allow-ssh` kuralı bulunur. Listeleyin:

```bash
gcloud compute firewall-rules list --project="$PROJECT_ID" --format="table(name,network,direction,sourceRanges.list(),allowed[].map().firewall_rule().list(),targetTags.list())"
```

**Örnek çıktı:**

```text
NAME                    NETWORK  DIRECTION  SRC_RANGES       ALLOW                         TARGET_TAGS
crc-host-allow-ssh      default  INGRESS    35.235.240.0/20  tcp:22                        crc-host-ssh
default-allow-icmp      default  INGRESS    0.0.0.0/0        icmp
default-allow-internal  default  INGRESS    10.128.0.0/9     tcp:0-65535,udp:0-65535,icmp
default-allow-rdp       default  INGRESS    0.0.0.0/0        tcp:3389
default-allow-ssh       default  INGRESS    0.0.0.0/0        tcp:22
```

2026-12-07 tarihli gerçek çalıştırmadaki projede de `default-allow-ssh` kuralı (kaynak `0.0.0.0/0`) hazır bulunuyordu. Bu adım bir **öneridir**; rehberin geri kalanı bu kurallar silinse de silinmese de çalışır, çünkü bağlantı B.1'deki IAP kuralıyla yapılır. Bu proje yalnızca bu kurs içinse, tüm internete açık SSH ve RDP kurallarını silmenizi öneririz:

> **Uyarı:** Aşağıdaki komut güvenlik duvarı kurallarını siler. Aynı projede başka VM'leriniz varsa ve onlara bu kurallarla bağlanıyorsanız bağlantınız kesilir. Yalnızca bu kurs için açtığınız projede çalıştırın. Komut onay ister.

```bash
gcloud compute firewall-rules delete default-allow-ssh default-allow-rdp --project="$PROJECT_ID"
```

### B.3 VM'i oluşturun

> **Uyarı — Ücretli adım:** Bu komut ücretli bir VM oluşturur ve VM **hemen çalışmaya başlar**. europe-west1'de on-demand fiyatla saatte ≈ 0.43 USD makine ücreti, RHEL 10 PAYG imajıyla saatte ≈ 0.12 USD lisans ücreti (toplam ≈ 0.55 USD/saat, IP dahil) ve ayda ≈ 15 USD disk ücreti başlar. Devam etmeden önce bütçe uyarısını (krediler hariç) kurduğunuzdan emin olun.

```bash
gcloud compute instances create "$VM_NAME" \
  --project="$PROJECT_ID" \
  --zone="$ZONE" \
  --machine-type=n2-standard-8 \
  --enable-nested-virtualization \
  --image-family="$IMAGE_FAMILY" \
  --image-project="$IMAGE_PROJECT" \
  --boot-disk-size=150GB \
  --boot-disk-type=pd-balanced \
  --tags=crc-host-ssh \
  --no-service-account \
  --no-scopes \
  --max-run-duration=8h \
  --instance-termination-action=STOP
```

- `--machine-type=n2-standard-8`: 8 vCPU, 32 GiB bellek.
- `--enable-nested-virtualization`: VM'e Intel VT-x uzantısını iletir; VM içinde KVM çalışabilir. **Bu bayrak olmadan OpenShift Local çalışmaz.**
- `--image-family="$IMAGE_FAMILY" --image-project="$IMAGE_PROJECT"`: B.0'da doğruladığınız imaj ailesi. Ana yolda `rhel-10` / `rhel-cloud` (PAYG). İsteğe bağlı BYOS yolunda aile yoksa bu iki satır yerine `--image=IMAJ_ADI --image-project=rhel-byos-cloud` yazın.
- `--boot-disk-size=150GB --boot-disk-type=pd-balanced`: 150 GB dengeli kalıcı disk.
- `--tags=crc-host-ssh`: B.1'deki güvenlik duvarı kuralı bu VM'e uygulanır.
- `--no-service-account --no-scopes`: VM'e hiçbir Google Cloud hizmet hesabı ve API yetkisi verilmez. VM'in Google Cloud API'lerini çağırması gerekmez; bu yüzden en az yetki ilkesine uygun olarak yetki vermeyiz. VM yine internete çıkabilir, paket ve bundle indirebilir.
- `--max-run-duration=8h`: VM her başlatılışından 8 saat sonra otomatik olarak sonlandırma eylemine girer. Değer `30m`, `6h`, `1d2h` biçiminde yazılır.
- `--instance-termination-action=STOP`: Süre dolunca VM'i **siler değil, durdurur**. `--max-run-duration` kullanıldığında bu bayrak zorunludur. Asla `DELETE` yazmayın.

> **Not:** 8 saatlik bir ders gününde süre dolabilir; VM durursa yeniden başlatırsınız ve süre sıfırdan sayılır. Daha kısa bir güvenlik ağı isterseniz `--max-run-duration=6h` kullanın.

**Spot varyantı (yalnızca ücretli hesapta; pratik için, daha ucuz):**

> **Uyarı:** Ücretsiz denemede Spot VM oluşturulamaz (`PREEMPTIBLE_CPUS = 0`, bkz. A.7). Ücretsiz denemedeyseniz bu varyantı atlayın. PAYG imajında RHEL lisans ücreti Spot'ta da indirimsiz ödenir.

Aynı komuta `--provisioning-model=SPOT` satırını ekleyin:

```bash
gcloud compute instances create "$VM_NAME" \
  --project="$PROJECT_ID" \
  --zone="$ZONE" \
  --machine-type=n2-standard-8 \
  --enable-nested-virtualization \
  --image-family="$IMAGE_FAMILY" \
  --image-project="$IMAGE_PROJECT" \
  --boot-disk-size=150GB \
  --boot-disk-type=pd-balanced \
  --tags=crc-host-ssh \
  --no-service-account \
  --no-scopes \
  --provisioning-model=SPOT \
  --max-run-duration=8h \
  --instance-termination-action=STOP
```

- `--provisioning-model=SPOT`: Spot VM. Google kapasiteye ihtiyaç duyduğunda VM'i durdurabilir; `STOP` eylemi sayesinde silinmez, durur.

Aynı adla iki VM oluşturamazsınız; on-demand **veya** Spot'tan yalnızca birini seçin.

**Örnek çıktı:**

```text
Created [https://www.googleapis.com/compute/v1/projects/ornek-proje-123456/zones/europe-west1-b/instances/crc-host].
WARNING: Some requests generated warnings:
 - Disk size: '150 GB' is larger than image size: '20 GB'. You might need to resize the root repartition manually if the operating system does not support automatic resizing.
NAME      ZONE            MACHINE_TYPE   PREEMPTIBLE  INTERNAL_IP  EXTERNAL_IP   STATUS
crc-host  europe-west1-b  n2-standard-8               10.132.0.2   203.0.113.25  RUNNING
```

Disk boyutu imaj boyutundan büyük olduğu için yukarıdaki uyarıyı görürsünüz. **Elle bir şey yapmanız gerekmez:** 2026-12-07 tarihli gerçek çalıştırmada RHEL 10 PAYG imajının kök dosya sistemi ilk açılışta 150 GB diske kendiliğinden büyüdü (`growpart` / `xfs_growfs` gerekmedi). Faz D.2'de bunu yalnızca `df -h /` ile kontrol edeceksiniz; büyümediyse [Faz I](#faz-i--sorun-giderme)'ya bakın.

![B.1–B.3: SSH güvenlik duvarı kuralı ve VM oluşturma çıktısı, disk boyutu uyarısı ve RUNNING durumu](images/b3-create-vm.png)

*Gerçek çalıştırma (2026-12-07): IAP SSH kuralı oluşturuldu, VM `RUNNING`; "Disk size ... larger than image size" uyarısı göründü ama elle büyütme gerekmedi.*

### B.4 Aynı işi betikle yapmak

```bash
cd ~/openshift/environments/ENV-01-openshift-local/gcp
./02-create-vm.sh --help
./02-create-vm.sh
./02-create-vm.sh --yes
```

- `./02-create-vm.sh` (seçeneksiz): Yalnızca planı yazdırır: VM adı, makine tipi, disk, imaj, bölge/zone, fiyatlandırma modeli, iç içe sanallaştırma, SSH kuralı. Hiçbir şey oluşturmaz.
- `./02-create-vm.sh --yes`: Planı yeniden gösterir ve sizden `yes` yazmanızı ister. Onaydan sonra, yoksa, SSH kuralını (`crc-host-allow-ssh`, kaynak `SSH_SOURCE_RANGE`) ve VM'i oluşturur. Var olan kural veya VM'e dokunmaz. VM'i `--no-service-account --no-scopes` ve `MAX_RUN_DURATION` (varsayılan `8h`, sonra `STOP`) ile oluşturur. Bir terminale bağlı değilseniz çalışmayı reddeder.
- Değerler `config.env`'den gelir: imaj için `IMAGE_PROJECT` ve `IMAGE_FAMILY`/`IMAGE_NAME` (varsayılan `rhel-cloud` / `rhel-10`, PAYG), disk için `BOOT_DISK_SIZE_GB` (varsayılan 150), Spot için `PROVISIONING_MODEL="SPOT"` (ücretsiz denemede kullanılamaz).
- Betik B.2'deki varsayılan kuralları **silmez**; `01-preflight-local.sh` yalnızca listeler.
- Betik sonunda VM'e yardımcı betikleri kopyalama komutunu yazdırır (D.6'da kullanacaksınız).

### Doğrulama (Faz B)

```bash
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="yaml(status,machineType.basename(),advancedMachineFeatures,scheduling,tags.items)"
```

**Örnek çıktı:**

```text
advancedMachineFeatures:
  enableNestedVirtualization: true
machineType: n2-standard-8
scheduling:
  automaticRestart: true
  instanceTerminationAction: STOP
  maxRunDuration:
    nanos: 0
    seconds: '28800'
  onHostMaintenance: MIGRATE
  preemptible: false
  provisioningModel: STANDARD
status: RUNNING
tags:
  items:
  - crc-host-ssh
```

Beklenen: `enableNestedVirtualization: true`, `instanceTerminationAction: STOP`, `maxRunDuration` 28800 saniye (8 saat), etiket `crc-host-ssh`. Spot seçtiyseniz (yalnızca ücretli hesapta) `provisioningModel: SPOT`. Alanların tam görünümü gcloud sürümüne göre değişebilir; yukarıdaki alanlar 2026-12-07 tarihli gerçek çalıştırmadakiyle aynıdır.

![Faz B doğrulaması: iç içe sanallaştırma açık, STOP eylemi, 28800 saniye çalışma sınırı ve crc-host-ssh etiketi](images/b-verify-vm.png)

*Gerçek çalıştırma (2026-12-07): `enableNestedVirtualization: true`, `instanceTerminationAction: STOP`, `maxRunDuration` 28800 saniye, etiket `crc-host-ssh`.*

---

## Faz C — Otomatik durdurma zamanlaması

**Ne ve neden:** Çalışma süresi sınırına ek olarak, VM'i her gece belirli bir saatte otomatik durduran bir **örnek zamanlaması (instance schedule)** kuracaksınız. Böylece akşam VM'i durdurmayı unutsanız bile en geç gece yarısından önce durur.

Bilmeniz gerekenler (<https://docs.cloud.google.com/compute/docs/instances/schedule-instance-start-stop>, doğrulama 2026-12-07):

- Zamanlanan işlem **15 dakikaya kadar gecikebilir**.
- Bir VM yalnızca bir zamanlamaya bağlanabilir; zamanlama VM ile aynı bölgede olmalıdır.
- Zamanlamanın VM'i durdurabilmesi için **Compute Engine Service Agent** adlı Google hizmet hesabına projede `roles/compute.instanceAdmin.v1` rolü verilmelidir. Bu rolü kendi kullanıcınıza değil, hizmet hesabına verirsiniz.
- Elle başlatma/durdurma, bir sonraki zamanlanmış işleme kadar zamanlamanın önüne geçer.

### C.1 Hizmet hesabına izin verin

Önce proje numaranızı öğrenin (proje kimliğinden farklıdır, yalnızca rakamdır):

```bash
export PROJECT_NUMBER="$(gcloud projects describe "$PROJECT_ID" --format='value(projectNumber)')"
echo "$PROJECT_NUMBER"
```

Sonra rolü verin:

```bash
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:service-${PROJECT_NUMBER}@compute-system.iam.gserviceaccount.com" \
  --role="roles/compute.instanceAdmin.v1" \
  --condition=None
```

- `--member`: Compute Engine Service Agent'ın e-posta biçimi `service-PROJE_NUMARASI@compute-system.iam.gserviceaccount.com`'dur.
- `--role`: VM başlatma/durdurma izinlerini (`compute.instances.start`, `compute.instances.stop`) içeren rol. Geniş bir roldür; daha sıkı güvenlik isteyen ortamlarda yalnızca bu iki izni içeren özel rol tanımlanabilir.
- `--condition=None`: Koşulsuz bağlama. Projede koşullu bağlama yoksa gcloud bu bayrağı sormadan geçebilir.
- İsterseniz komutun sonuna `--format=none` ekleyin: komut projenin tüm IAM politikasını ekrana basmaz, yalnızca `Updated IAM policy for project [...]` satırını yazar.

### C.2 Zamanlamayı oluşturun ve VM'e bağlayın

```bash
gcloud compute resource-policies create instance-schedule crc-host-auto-stop \
  --project="$PROJECT_ID" \
  --region="$REGION" \
  --vm-stop-schedule="0 23 * * *" \
  --timezone="Europe/Istanbul"
```

- `instance-schedule crc-host-auto-stop`: Zamanlama politikasının adı.
- `--vm-stop-schedule="0 23 * * *"`: cron biçimi; "her gün saat 23:00". Alanlar sırasıyla dakika, saat, ayın günü, ay, haftanın günü.
- `--timezone="Europe/Istanbul"`: Saat dilimi. Verilmezse UTC kullanılır.
- Başlatma zamanlaması (`--vm-start-schedule`) bilerek **verilmez**: VM'i yalnızca siz başlatırsınız.

```bash
gcloud compute instances add-resource-policies "$VM_NAME" \
  --project="$PROJECT_ID" \
  --zone="$ZONE" \
  --resource-policies=crc-host-auto-stop
```

### C.3 Aynı işi betikle yapmak

```bash
cd ~/openshift/environments/ENV-01-openshift-local/gcp
./03-auto-stop-schedule.sh --help
./03-auto-stop-schedule.sh
./03-auto-stop-schedule.sh --yes --grant-service-agent-role
```

- Seçeneksiz çalıştırma yalnızca planı gösterir. Hizmet hesabının rolü eksikse, rolü veren komutu (C.1) ekrana yazdırır ama çalıştırmaz.
- `--yes`: Zamanlamayı oluşturur ve VM'e bağlar.
- `--grant-service-agent-role`: Ek olarak `roles/compute.instanceAdmin.v1` rolünü `service-PROJE_NUMARASI@compute-system.iam.gserviceaccount.com` hesabına verir. Bu bir IAM değişikliği olduğu için ayrıca onay ister. Rolü C.1'deki gibi elle verdiyseniz bu seçeneği kullanmayın.
- Saat ve saat dilimi `config.env` içindeki `AUTO_STOP_TIME` ve `AUTO_STOP_TIMEZONE` değerlerinden gelir.

> **Not:** Zamanlanmış durdurma VM'i doğrudan kapatır; öncesinde `crc stop` çalıştırmaz. Bu bir güvenlik ağıdır; oturum sonunda VM'i her zaman H.2'deki sırayla kendiniz kapatın.

### Doğrulama (Faz C)

```bash
gcloud compute resource-policies describe crc-host-auto-stop --region="$REGION" --format="yaml(name,status,instanceSchedulePolicy)"
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="value(resourcePolicies)"
```

**Örnek çıktı:**

```text
instanceSchedulePolicy:
  timeZone: Europe/Istanbul
  vmStopSchedule:
    schedule: 0 23 * * *
name: crc-host-auto-stop
status: READY
https://www.googleapis.com/compute/v1/projects/ornek-proje-123456/regions/europe-west1/resourcePolicies/crc-host-auto-stop
```

Beklenen: politika `READY`, VM'in `resourcePolicies` alanında politikanın adresi görünüyor.

![Faz C: hizmet hesabına rol verilmesi, 23:00 durdurma zamanlamasının oluşturulup VM'e bağlanması](images/c-auto-stop.png)

*Gerçek çalıştırma (2026-12-07): IAM rolü verildi, `crc-host-auto-stop` zamanlaması oluşturuldu ve VM'in `resourcePolicies` alanında görünüyor.*

İlk gece VM'in 23:00–23:15 arasında durduğunu Console'daki VM sayfasından veya ertesi gün `gcloud compute operations list --filter="targetLink~$VM_NAME" --limit=5` ile kontrol edin.

---

## Faz D — VM'e bağlanma ve host hazırlığı

**Ne ve neden:** VM'e SSH ile bağlanıp iç içe sanallaştırmanın gerçekten çalıştığını doğrulayacak, (yalnızca BYOS'ta) RHEL'i Red Hat'e kaydedecek, OpenShift Local'ın ihtiyaç duyduğu paketleri kuracak ve kullanıcınızı hazırlayacaksınız.

### D.1 Cloud Shell'den (veya yerel terminalden) bağlanın

```bash
gcloud compute ssh "$VM_NAME" --zone="$ZONE" --tunnel-through-iap
```

- `gcloud compute ssh`: VM'e SSH bağlantısı açar. İlk seferde Cloud Shell'de (veya yerel bilgisayarınızda) bir SSH anahtar çifti (`~/.ssh/google_compute_engine`) oluşturur ve genel anahtarı projeye ekler. Anahtar için parola (passphrase) sorar; bir parola belirlemeniz önerilir.
- `--tunnel-through-iap`: Bağlantıyı IAP üzerinden kurar (B.1'deki kural sayesinde).

Bağlandığınızda komut istemi `kullaniciadi@crc-host` biçimine döner. Bu kullanıcı **root değildir** ve parolasız `sudo` yetkisine sahiptir. OpenShift Local root ile çalıştırılmaz; tüm `crc` komutlarını bu kullanıcıyla çalıştıracaksınız.

> **Not:** Bundan sonraki komutlarda hangi makinede olduğunuza dikkat edin. Bu rehberde her bloğun önünde "Cloud Shell'de", "VM'de" veya "Mac'te" yazar.

### D.2 Host kontrolleri (VM'de)

```bash
cat /etc/os-release | head -n 2
nproc
free -g
df -h /
grep -cwE 'vmx|svm' /proc/cpuinfo
ls -l /dev/kvm
lsmod | grep kvm
/lib64/ld-linux-x86-64.so.2 --help | grep -E 'x86-64-v[234]'
```

- `/etc/os-release`: Dağıtım ve sürüm.
- `nproc`: Görünen vCPU sayısı (8 beklenir).
- `free -g`: Bellek, GiB cinsinden (toplam ~31 beklenir).
- `df -h /`: Kök dosya sisteminin boyutu (~150G beklenir). Bu yalnızca bir kontroldür: gerçek çalıştırmada kök dosya sistemi ilk açılışta diske kendiliğinden büyüdü; elle `growpart` / `xfs_growfs` gerekmedi.
- `grep -cwE 'vmx|svm' /proc/cpuinfo`: CPU bayraklarında Intel `vmx` veya AMD `svm` geçen satırları sayar. **0'dan büyük her sonuç** iç içe sanallaştırmanın açık olduğunu gösterir (Google Cloud dokümanındaki doğrulama komutu). Sayının vCPU sayısına eşit olması beklenmez: güncel çekirdekler her CPU için `flags` satırına ek olarak ayrı bir `vmx flags` satırı da yazar. Gerçek çalıştırmada `n2-standard-8` (8 vCPU) üzerinde sonuç **16** idi.
- `ls -l /dev/kvm`: KVM aygıt dosyası. OpenShift Local'ın ön kontrolü bu dosyayı arar.
- `lsmod | grep kvm`: Yüklü KVM çekirdek modülleri (`kvm_intel` ve `kvm`).
- `ld-linux-x86-64.so.2 --help`: Sistem kütüphane yükleyicisinin, işlemcinin hangi x86-64 seviyelerini desteklediğini gösteren çıktısı. RHEL 10 için `x86-64-v3 (supported, ...)` beklenir. VM RHEL 10 ile açıldıysa bu zaten sağlanmıştır; komut bunu kayıt altına almanızı sağlar.

**Örnek çıktı:**

```text
NAME="Red Hat Enterprise Linux"
VERSION="10.3 (Coughlan)"
8
               total        used        free      shared  buff/cache   available
Mem:              31           0          30           0           0          30
Swap:              0           0           0
Filesystem      Size  Used Avail Use% Mounted on
/dev/sda2       150G  5.7G  145G   4% /
16
crw-rw-rw-. 1 root kvm 10, 232 Dec  7 14:04 /dev/kvm
kvm_intel             540672  0
kvm                  1437696  1 kvm_intel
irqbypass              12288  1 kvm
  x86-64-v4 (supported, searched)
  x86-64-v3 (supported, searched)
  x86-64-v2 (supported, searched)
```

![D.2 host kontrolleri: RHEL 10.3, 150G kök dosya sistemi, vmx sayısı 16, /dev/kvm, kvm_intel ve x86-64-v3 desteği](images/d2-host-checks.png)

*Gerçek çalıştırma (2026-12-07, RHEL 10.3 PAYG): kök dosya sistemi kendiliğinden 150G olmuş, `vmx|svm` sayısı 16 (8 vCPU), `/dev/kvm` ve `kvm_intel` mevcut, x86-64-v3 destekleniyor.*

> **Uyarı:** `grep -cwE` sonucu `0` ise veya `/dev/kvm` yoksa **devam etmeyin**. VM iç içe sanallaştırma olmadan oluşturulmuştur veya desteklenmeyen bir makine serisi seçilmiştir. Çözüm: [Faz I](#faz-i--sorun-giderme), ilk satırlar.

### D.3 RHEL'i Red Hat'e kaydedin (VM'de, yalnızca RHEL BYOS)

> **Not — PAYG ana yolunda bu adımı atlayın:** RHEL 10 PAYG imajı (`rhel-cloud`) paketleri Google'ın RHUI depolarından alır; `subscription-manager` ile kayıt **gerekmez**, yapmayın. Paket depolarının geldiğini görmek için yalnızca `sudo dnf repolist` çalıştırın; BaseOS ve AppStream depoları listelenmelidir (depo adları BYOS'takinden farklıdır). Doğrudan D.4'e geçin. Aşağıdaki adımlar yalnızca isteğe bağlı BYOS yolu içindir.

BYOS imajı kayıtsız gelir; kayıt olmadan Red Hat paket depolarına erişemezsiniz ve OpenShift Local'ın "Customer Portal'a kayıtlı host" şartı karşılanmaz.

```bash
sudo subscription-manager register
```

- Red Hat kullanıcı adınızı ve parolanızı sorar. Parolayı komut satırına (`--password`) **yazmayın**; komut geçmişinde kalır.
- Developer Subscription hesapları "Simple Content Access" kipinde çalıştığı için ayrıca abonelik eklemeniz (`attach`) gerekmemelidir (doğrulanmalı).

```bash
sudo subscription-manager status
sudo dnf repolist
```

**Örnek çıktı:**

```text
Registering to: subscription.rhsm.redhat.com:443/subscription
Username: ornek-kullanici
Password:
The system has been registered with ID: 00000000-0000-0000-0000-000000000000
The registered system name is: crc-host
+-------------------------------------------+
   System Status Details
+-------------------------------------------+
Overall Status: Registered

Content Access Mode is set to Simple Content Access. This host has access to content, regardless of subscription status.

repo id                                         repo name
rhel-10-for-x86_64-appstream-rpms               Red Hat Enterprise Linux 10 for x86_64 - AppStream (RPMs)
rhel-10-for-x86_64-baseos-rpms                  Red Hat Enterprise Linux 10 for x86_64 - BaseOS (RPMs)
```

> **Not:** Kayıt için alternatif araç `sudo rhc connect`'tir; hangisinin önerileceği doğrulanmalı. Kayıtlı her sistem Developer Subscription'ın 16 sistem hakkından birini kullanır; VM'i silmeden önce kaydı kaldırmayı unutmayın (Faz J.1).

RHEL PAYG veya CentOS Stream kullanıyorsanız bu adımı atlayın.

### D.4 Paketleri kurun (VM'de)

İlk kurulumda sistemi güncellemek, eski paketlerden doğan sorunları önler:

```bash
sudo dnf -y upgrade
```

- `dnf`: RHEL ailesinin paket yöneticisi. `upgrade` tüm paketleri günceller, `-y` onay sormadan "evet" der.

Güncelleme çekirdeği (kernel) de yenilediyse VM'i yeniden başlatın ve 1–2 dakika sonra D.1'deki komutla yeniden bağlanın:

```bash
sudo reboot
```

> **Not:** Yeniden başlatmadan hemen sonraki ilk `gcloud compute ssh ... --tunnel-through-iap` denemesi IAP hatası **4003** ile başarısız olabilir: VM henüz SSH bağlantısı kabul edecek kadar açılmamıştır. Gerçek çalıştırmada (2026-12-07) bu hata görüldü; yaklaşık 1 dakika bekleyip aynı komutu tekrar çalıştırınca bağlantı kuruldu. Hata sürerse [Faz I](#faz-i--sorun-giderme)'ya bakın.

OpenShift Local'ın resmî olarak istediği paketleri kurun:

```bash
sudo dnf -y install libvirt NetworkManager
```

- `libvirt`: KVM sanal makinelerini yöneten servis ve araçlar. OpenShift Local, CRC VM'ini libvirt ile oluşturur.
- `NetworkManager`: Ağ yönetim servisi; bulut imajlarında genellikle zaten kuruludur.

Eksik kalan sanallaştırma paketlerini (ör. `qemu-kvm`, `libvirt-daemon-kvm`) `crc setup` gerekirse kendisi kurar.

**Modüler libvirt servisleri:** RHEL 9'dan itibaren libvirt, eski tek parça `libvirtd` servisi yerine sürücü başına ayrı servislerle (modüler daemon'lar; QEMU/KVM için `virtqemud`) çalışır. RHEL 10'da tek parça `libvirtd` **kullanımdan kaldırılmış (deprecated)** durumdadır ve gelecekteki bir ana sürümde çıkarılması planlanır (RHEL 10.0 sürüm notları). OpenShift Local'ın ön kontrolü `virtqemud.socket`'i çalışan libvirt servisi olarak kabul eder; ama kendi düzeltme adımı `libvirtd`'yi başlatmaya çalışır (2.65.0 kaynak kodu). Bu yüzden `virtqemud.socket`'i kendiniz etkinleştirin:

```bash
sudo systemctl enable --now virtqemud.socket
systemctl is-active virtqemud.socket
```

- `systemctl enable --now`: Servisi açılışta otomatik başlayacak şekilde ayarlar ve hemen başlatır.
- `.socket`: Servis, ilk bağlantı geldiğinde otomatik başlar (socket activation).

> **Not:** RHEL 10 sürüm notları, `virtqemud` gibi modüler libvirt servislerinin SELinux politikasında geçici olarak "permissive" kipte çalıştığını bilinen sorun olarak listeler. Bu sizin yapmanız gereken bir şey değildir. SELinux'u **kapatmayın**; sorunları SELinux'u kapatarak gizlemek bu kursta kabul edilmez.

### D.5 Kullanıcıyı hazırlayın (VM'de)

```bash
sudo usermod -aG libvirt "$USER"
sudo loginctl enable-linger "$USER"
```

- `usermod -aG libvirt "$USER"`: Kullanıcınızı `libvirt` grubuna ekler (`-a` ekle, `-G` ek grup). OpenShift Local'ın ön kontrolü bunu ister; `crc setup` de yapabilir ama grup üyeliği ancak yeniden oturum açınca etkinleşir.
- `loginctl enable-linger "$USER"`: Siz SSH oturumunu kapattığınızda da kullanıcınızın systemd servislerinin çalışmaya devam etmesini sağlar. Neden önemli: OpenShift Local'ın varsayılan ağ kipinde ağ trafiğini taşıyan `crc daemon` bir **kullanıcı servisi** olarak çalışır. "Linger" kapalıysa son SSH oturumunuz kapandığında bu servis durabilir ve cluster'a erişim kesilebilir. Bakımcılar uzak kullanım için bu çözümü önermiştir (<https://github.com/crc-org/crc/issues/2690>); bu kurulumda gerekliliği doğrulanmalı. Zararsız bir önlem olduğu için baştan açıyoruz.

Grup üyeliğinin etkinleşmesi için oturumu kapatıp yeniden bağlanın:

```bash
exit
```

Cloud Shell'de:

```bash
gcloud compute ssh "$VM_NAME" --zone="$ZONE" --tunnel-through-iap
```

### D.6 Aynı işi betikle yapmak

Betikleri Cloud Shell'den VM'e kopyalayın, sonra VM'de çalıştırın. BYOS yolundaysanız Red Hat kaydı (D.3) betiğe dahil değildir; önce elle yapın. PAYG ana yolunda kayıt gerekmez. `02-create-vm.sh` sizin ayarlarınıza göre tam kopyalama komutunu yazdırır; IAP kullanıyorsanız şu biçimdedir.

Cloud Shell'de:

```bash
cd ~/openshift/environments/ENV-01-openshift-local/gcp
gcloud compute scp --recurse --zone="$ZONE" --tunnel-through-iap vm "$VM_NAME":~/crc-gcp
gcloud compute scp --zone="$ZONE" --tunnel-through-iap config.env "$VM_NAME":~/crc-gcp/config.env
```

- `gcloud compute scp`: SSH üzerinden dosya kopyalar. `--recurse` klasörü içeriğiyle kopyalar.
- İlk komut yereldeki `vm` klasörünü VM'de `~/crc-gcp` adıyla oluşturur; betikler `~/crc-gcp/10-host-prep.sh` gibi yollarda olur.
- İkinci komut `config.env`'yi betiklerin yanına koyar. VM betikleri, yanlarında bulunan `config.env` dosyasından `CRC_VERSION`, `CRC_CPUS`, `CRC_MEMORY_MIB`, `CRC_DISK_SIZE_GIB` değerlerini okur; dosya yoksa kendi varsayılanlarını kullanır.

> **Uyarı:** İlk komutu `~/crc-gcp` VM'de **zaten varken** tekrar çalıştırırsanız klasör iç içe kopyalanır ve betikler `~/crc-gcp/vm/` altına düşer. Betikleri güncellemek için önce VM'de `rm -rf ~/crc-gcp` çalıştırın (klasörde kendi dosyanız yoksa), sonra kopyalayın.

VM'de:

```bash
~/crc-gcp/10-host-prep.sh --help
~/crc-gcp/10-host-prep.sh
~/crc-gcp/10-host-prep.sh --yes
```

- Seçeneksiz çalıştırma yalnızca kontrolleri yapar: root olmama, `sudo`, `vmx`/`svm`, `/dev/kvm`, işletim sistemi (RHEL 10/9, CentOS Stream 10/9), RHEL paket deposu erişimi, bellek ve disk, SELinux kipi (yalnızca raporlar, değiştirmez).
- RHEL paket deposu kontrolü: Sistem `subscription-manager` ile kayıtlıysa (BYOS) veya kayıtsız olup etkin `dnf` depoları varsa (PAYG imajındaki RHUI depoları) devam eder. Kayıtsız ve hiç etkin depo yoksa paket kurmaz, kayıt komutunu yazdırır.
- `--yes`: D.4–D.5'teki işleri yapar: `libvirt`, `libvirt-daemon-kvm`, `qemu-kvm`, `NetworkManager`, `tar`, `xz` kurulumu; NetworkManager ve libvirt soketlerinin etkinleştirilmesi; `libvirt` grubu; linger.
- Betik çalıştıktan sonra oturumu kapatıp yeniden bağlanın (grup üyeliği için).

### Doğrulama (Faz D)

VM'de:

```bash
id -nG
loginctl show-user "$USER" --property=Linger
rpm -q libvirt NetworkManager
systemctl is-active virtqemud.socket
```

Yalnızca BYOS yolunda ek olarak kaydı kontrol edin:

```bash
sudo subscription-manager status | grep -i "overall status"
```

**Örnek çıktı** (ilk dört komut):

```text
kullaniciadi adm google-sudoers libvirt
Linger=yes
libvirt-11.5.0-1.el10.x86_64
NetworkManager-1.54.0-1.el10.x86_64
active
```

Beklenen: grup listesinde `libvirt` var, `Linger=yes`, iki paket kurulu (sürüm numaraları farklı olabilir), `virtqemud.socket` `active`. BYOS yolunda ayrıca `Overall Status: Registered`.

---

## Faz E — OpenShift Local kurulumu ve `crc setup`

**Ne ve neden:** OpenShift Local'ın `crc` programını Red Hat'in resmî indirme adresinden alacak, dosyanın bozulmadığını ve değiştirilmediğini SHA256 özetiyle doğrulayacak, kuracak ve `crc setup` ile host'u hazırlatacaksınız. `crc setup` ayrıca seçtiğiniz sürümün OpenShift bundle'ını indirir (5.0 için 5.35 GB, 4.22 için 6.33 GB).

İki sürümü yan yana tutmak için her `crc` programını `~/.local/bin` klasöründe sürüm numarasıyla adlandıracak (`crc-2.65.0`, `crc-2.64.0`) ve `crc` adını, o anda kullandığınız sürüme bağlayan bir **sembolik bağlantı (symlink)** ile seçeceksiniz. Yardımcı betikler de aynı düzeni kullanır.

### E.1 Sürümü seçin ve indirin (VM'de)

```bash
CRC_VERSION="2.65.0"
mkdir -p ~/crc-downloads/"$CRC_VERSION"
cd ~/crc-downloads/"$CRC_VERSION"
curl -L -o crc-linux-amd64.tar.xz "https://developers.redhat.com/content-gateway/file/pub/cgw/crc/${CRC_VERSION}/crc-linux-amd64.tar.xz"
curl -L -o sha256sum.txt "https://developers.redhat.com/content-gateway/rest/mirror/pub/cgw/crc/${CRC_VERSION}/sha256sum.txt"
```

- `CRC_VERSION="2.65.0"`: OpenShift 5.0.0 için. OpenShift 4.22.14 için `2.64.0` yazın. İki sürümü de kuracaksanız E.1–E.3'ü her sürüm için bir kez çalıştırın.
- `curl -L`: Yönlendirmeleri izler (adres Red Hat'in içerik dağıtım ağına yönlenir). `-o dosya`: İndirileni bu adla kaydeder.
- İki adres de 2026-12-07 tarihinde her iki sürüm için erişilebilir durumdaydı.

### E.2 Bütünlüğü doğrulayın (VM'de)

```bash
sha256sum --ignore-missing -c sha256sum.txt
```

- `sha256sum -c`: Listedeki özetlerle dosyaları karşılaştırır.
- `--ignore-missing`: Listede olup indirmediğiniz dosyaları (macOS, Windows paketleri) atlar.

**Örnek çıktı:**

```text
crc-linux-amd64.tar.xz: OK
```

> **Uyarı:** `OK` yerine `FAILED` görürseniz dosyayı **kullanmayın**; silip yeniden indirin.

### E.3 Kurun ve sürümü seçin (VM'de)

```bash
tar -xJf crc-linux-amd64.tar.xz
mkdir -p ~/.local/bin
cp crc-linux-*-amd64/crc ~/.local/bin/crc-"$CRC_VERSION"
ln -sfn ~/.local/bin/crc-"$CRC_VERSION" ~/.local/bin/crc
command -v crc || echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
ls -l ~/.local/bin/
crc version
```

- `tar -xJf`: `.tar.xz` arşivini açar (`x` aç, `J` xz sıkıştırması, `f` dosya).
- `cp ... ~/.local/bin/crc-"$CRC_VERSION"`: Programı sürüm numaralı adla kopyalar.
- `ln -sfn HEDEF ~/.local/bin/crc`: `crc` adını seçilen sürüme bağlar (`-s` sembolik, `-f` varsa üzerine yaz, `-n` mevcut bağlantıyı klasör gibi izleme). Sürüm değiştirmek bu komutla yapılır (H.5). İkinci bir sürümü yalnızca kurmak, etkin sürümü değiştirmeden yapmak isterseniz bu satırı atlayın.
- `command -v crc || echo ... >> ~/.bashrc`: `crc` bulunamazsa `~/.local/bin`'i kalıcı olarak `PATH`'e ekler (RHEL'de `~/.local/bin` genellikle zaten `PATH` içindedir).
- `crc version`: Etkin sürümü ve paketlediği OpenShift sürümünü gösterir.

İki sürümü de kurduysanız etkin olmayan sürümü, programı tam adıyla çağırarak kontrol edebilirsiniz (etkin sürümü değiştirmez):

```bash
crc-2.64.0 version
```

**Örnek çıktı** (iki sürüm kurulduktan sonra; dosya boyutları ve sürüm sonekleri 2026-12-07 tarihli gerçek çalıştırmadaki gibidir):

```text
lrwxrwxrwx. 1 kullaniciadi kullaniciadi        40 Dec  7 14:09 crc -> /home/kullaniciadi/.local/bin/crc-2.65.0
-rwxr-xr-x. 1 kullaniciadi kullaniciadi 111421672 Dec  7 14:09 crc-2.64.0
-rwxr-xr-x. 1 kullaniciadi kullaniciadi 114497856 Dec  7 14:09 crc-2.65.0
CRC version: 2.65.0+e202c0
OpenShift version: 5.0.0
MicroShift version: 5.0.0
CRC version: 2.64.0+458092
OpenShift version: 4.22.14
MicroShift version: 4.22.13
```

![E.1–E.3: iki sürümün SHA256 doğrulaması, ~/.local/bin içindeki crc bağlantısı ve iki programın sürüm çıktısı](images/e3-two-versions.png)

*Gerçek çalıştırma (2026-12-07): iki arşiv de `OK`; `crc` bağlantısı 2.65.0'ı gösteriyor; 2.65.0 OpenShift 5.0.0, 2.64.0 OpenShift 4.22.14 paketliyor.*

### E.4 Ayarlar ve `crc setup` (VM'de)

```bash
crc config set consent-telemetry no
crc config set preset openshift
crc setup
```

- `crc config set consent-telemetry no`: Anonim kullanım verisi gönderilmesini kapatır; ayrıca `crc setup`'ın bunu sormasını önler. İsterseniz `yes` yazabilirsiniz.
- `crc config set preset openshift`: Tam OpenShift. Linux'ta varsayılandır; açıkça yazmak niyeti belgeler.
- `crc setup`: Ön kontrolleri (preflight) çalıştırır ve eksikleri düzeltir: sanallaştırma ve KVM kontrolü, libvirt kurulumu ve servisi, `libvirt` grubu, `crc daemon` kullanıcı servisi, ağ ayarları. Sonra **etkin `crc` sürümünün** bundle'ını `~/.crc/cache` altına indirir ve açar. Gerektiğinde `sudo` kullanır.

`crc config` ayarları `~/.crc` altında tutulur ve iki sürüm tarafından ortak kullanılır (sürümler arası uyumluluk doğrulanmalı). İndirme ve açma, bağlantı hızına göre 5–20 dakika sürebilir (tahmin; gerçek süreyi `field-notes.md`'ye yazın).

**Örnek çıktı** (kısaltılmış):

```text
INFO Using bundle path /home/kullaniciadi/.crc/cache/crc_libvirt_5.0.0_amd64.crcbundle
INFO Checking if running as non-root
INFO Checking if running inside WSL2
INFO Checking if crc-admin-helper executable is cached
INFO Checking if running on a supported CPU architecture
INFO Checking if Virtualization is enabled
INFO Checking if KVM is enabled
INFO Checking if libvirt is installed
INFO Checking if user is part of libvirt group
INFO Checking if active user/process is currently part of the libvirt group
INFO Checking if libvirt daemon is running
INFO Checking if a supported libvirt version is installed
INFO Checking if crc-driver-libvirt is installed
INFO Checking crc daemon systemd socket units
INFO Checking if vsock is correctly configured
INFO Getting bundle for the CRC executable
INFO Downloading bundle: /home/kullaniciadi/.crc/cache/crc_libvirt_5.0.0_amd64.crcbundle...
INFO Uncompressing /home/kullaniciadi/.crc/cache/crc_libvirt_5.0.0_amd64.crcbundle
Your system is correctly setup for using CRC. Use 'crc start' to start the instance
```

> **Not:** `Checking if active user/process is currently part of the libvirt group` adımında hata alırsanız D.5'teki yeniden bağlanmayı atlamışsınızdır. `exit` ile çıkın, yeniden bağlanın ve `crc setup`'ı tekrar çalıştırın.

> **Not — RHEL 10'da `crc setup` gerçek çalıştırmada geçti:** 2026-12-07 tarihli gerçek çalıştırmada `crc setup`, RHEL 10.3 PAYG host'ta "Your system is correctly setup for using CRC" iletisiyle tamamlandı. RHEL 10'un host olarak asıl sınavı Faz F'deki `crc start`'tır (henüz denenmedi). `crc setup` sizde libvirt sürümü, ağ veya başka bir ön kontrolde çözülemeyen bir hata verirse hatayı `field-notes.md`'ye kaydedip yedek yola geçin: RHEL 9, sonra CentOS Stream 9 ([Ek A](#ek-a--yedek-yollar-rhel-9-ve-centos-stream)).

### E.5 Aynı işi betikle yapmak (VM'de)

```bash
~/crc-gcp/20-install-crc.sh --help
~/crc-gcp/20-install-crc.sh
~/crc-gcp/20-install-crc.sh --yes
```

- Seçeneksiz çalıştırma yalnızca planı gösterir.
- `--yes`: E.1–E.3'ü yapar (indirme `~/crc-downloads/SÜRÜM/` altına, SHA-256 doğrulaması, kurulum `~/.local/bin/crc-SÜRÜM`). Henüz etkin sürüm yoksa `~/.local/bin/crc` bağlantısını bu sürüme yöneltir. Kurulan sürüm **etkin sürümse** E.4'ü ve F.3'ün kaynak ayarlarını da yapar: `consent-telemetry no`, `preset openshift`, `cpus`, `memory`, `disk-size`, ardından `crc setup`.
- Sürüm ve kaynaklar `~/crc-gcp/config.env`'den (`CRC_VERSION`, `CRC_CPUS`, `CRC_MEMORY_MIB`, `CRC_DISK_SIZE_GIB`) veya betiğin varsayılanlarından (2.65.0, 6, 24576, 80) gelir; `--version`, `--cpus`, `--memory`, `--disk-size` ile değiştirilebilir.
- İkinci sürümü etkin sürümü değiştirmeden eklemek için:

  ```bash
  ~/crc-gcp/20-install-crc.sh --version 2.64.0 --yes
  ```

  Bu komut yalnızca `~/.local/bin/crc-2.64.0`'ı kurar; `crc setup` çalıştırmaz. Geçiş H.5'te anlatılır.

### Doğrulama (Faz E)

```bash
crc version
crc setup --check-only
crc config view
ls -lh ~/.crc/cache
du -sh ~/.crc/cache
df -h /
```

- `crc setup --check-only`: Yalnızca ön kontrolleri çalıştırır, hiçbir şeyi değiştirmez.
- `crc config view`: Kaydedilmiş ayarları listeler.
- `ls -lh` / `du -sh ~/.crc/cache`: Bundle dosyaları ve önbelleğin toplam boyutu. Gerçek çalıştırmada bir sürümün önbelleği yaklaşık **25 GB** tuttu; o noktada kök dosya sisteminde 150 GB'ın **32 GB**'ı kullanılıyordu (iki `crc` programı kurulu, bir sürümün bundle'ı hazır). Kendi değerlerinizi `field-notes.md`'ye yazın.

**Örnek çıktı** (önbellek ve disk değerleri gerçek çalıştırmadaki ölçümlere yuvarlandı):

```text
CRC version: 2.65.0+e202c0
OpenShift version: 5.0.0
MicroShift version: 5.0.0
...
Your system is correctly setup for using CRC. Use 'crc start' to start the instance
- consent-telemetry                     : no
- preset                                : openshift
total 5.0G
drwxr-xr-x. 2 kullaniciadi kullaniciadi 4.0K Dec  7 14:30 crc_libvirt_5.0.0_amd64
-rw-r--r--. 1 kullaniciadi kullaniciadi 5.0G Dec  7 14:25 crc_libvirt_5.0.0_amd64.crcbundle
25G	/home/kullaniciadi/.crc/cache
Filesystem      Size  Used Avail Use% Mounted on
/dev/sda2       150G   32G  119G  22% /
```

---

## Faz F — Pull secret ve `crc start`

> **Not:** Faz F, G ve H, 2026-12-07 tarihli gerçek çalıştırmada **henüz uygulanmadı** (pull secret bekleniyor). Bu fazlar resmî dokümana ve kaynak koda dayanır; çıktılar yalnızca örnektir.

**Ne ve neden:** `openshift` preset'i, Red Hat imaj depolarından imaj çekebilmek için hesabınıza özel bir **pull secret** ister. Dosyayı VM'e güvenle koyacak, CRC VM'inin kaynaklarını ayarlayacak ve cluster'ı ilk kez başlatacaksınız. Pull secret iki OpenShift sürümü için de aynıdır.

### F.1 Pull secret'ı indirin (Mac'te, tarayıcıda)

1. <https://console.redhat.com/openshift/create/local> adresine Red Hat hesabınızla girin.
2. Sayfadaki pull secret bölümünden dosyayı indirin veya içeriği panoya kopyalayın (düğme adları doğrulanmadı).

Dosya, tek satırlık bir JSON metnidir. İçeriğini kimseyle paylaşmayın.

### F.2 Pull secret'ı VM'e koyun

**Yol 1 — Yapıştırarak (önerilen; dosya Cloud Shell'de kopya bırakmaz).** VM'de:

```bash
install -m 600 /dev/null ~/pull-secret.txt
cat > ~/pull-secret.txt
```

- `install -m 600 /dev/null ~/pull-secret.txt`: Boş dosyayı baştan yalnızca sizin okuyup yazabileceğiniz izinle (600) oluşturur.
- `cat > ~/pull-secret.txt`: Klavyeden (yapıştırmadan) gelen metni dosyaya yazar.

İkinci komuttan sonra pull secret içeriğini yapıştırın, `Enter`'a basın, ardından `Ctrl+D` ile bitirin. Yapıştırılan metin komut geçmişine yazılmaz.

**Yol 2 — Cloud Shell üzerinden dosya olarak.** Cloud Shell penceresinin menüsündeki **Upload** ile dosyayı Cloud Shell'e yükleyin, sonra Cloud Shell'de:

```bash
gcloud compute scp --zone="$ZONE" --tunnel-through-iap ~/pull-secret.txt "$VM_NAME":~/pull-secret.txt
rm -f ~/pull-secret.txt
```

İkinci satır Cloud Shell'deki kopyayı siler. Ardından VM'de `chmod 600 ~/pull-secret.txt` çalıştırın. Yüklediğiniz dosyanın adı farklıysa komuttaki adı ona göre değiştirin.

**Kontrol (VM'de):**

```bash
ls -l ~/pull-secret.txt
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print("pull secret JSON is valid" if "auths" in d else "auths key missing")' ~/pull-secret.txt
```

- `ls -l`: İznin `-rw-------` (600) olduğunu ve dosyanın sahibinin siz olduğunu gösterir.
- `python3 -c '...'`: Dosyanın geçerli bir JSON olduğunu ve içinde `auths` anahtarı bulunduğunu denetler; içeriği ekrana basmaz.

**Örnek çıktı:**

```text
-rw-------. 1 kullaniciadi kullaniciadi 2771 Dec  7 10:05 /home/kullaniciadi/pull-secret.txt
pull secret JSON is valid
```

Dosyayı bir git deposunun içine (ör. kurs reposunu VM'e klonladığınız klasöre) **koymayın**; ev dizininizin kökünde tutun. `30-start-crc.sh` betiği de bu kuralları denetler: dosya sizin olmalı, izni 600 veya 400 olmalı, geçerli JSON ve `auths` içermeli, bir git çalışma ağacının içinde olmamalı.

> **Uyarı:** Pull secret dosyasını `cat` ile ekrana basmayın, ekran görüntüsü almayın, repoya koymayın. Repo `.gitignore` dosyası `pull-secret*` adlarını zaten engeller, ama ilk savunma sizsiniz.

### F.3 CRC VM'inin kaynaklarını ayarlayın (VM'de)

```bash
crc config set cpus 6
crc config set memory 24576
crc config set disk-size 80
crc config set pull-secret-file ~/pull-secret.txt
```

- `cpus 6`: CRC VM'ine 6 vCPU. Host'a 2 vCPU kalır.
- `memory 24576`: CRC VM'ine 24 GiB (MiB cinsinden). Host'a ~8 GiB kalır; izlemeyi açmaya (en az 14 GiB önerilir) yeter.
- `disk-size 80`: CRC VM'inin diski, GiB cinsinden (varsayılan 31). Build, imaj ve PVC'ler için pay bırakır; Faz B'deki 150 GB disk hesabı bu değere göre yapıldı. Tek sürüm ve 100 GB disk kullanıyorsanız `60` yazın.
- `pull-secret-file`: Pull secret dosyasının yolu. Böylece `crc start` dosyayı sormaz.

Bu değerler varsayılanlardan küçük olamaz; ilk `crc start`'tan **önce** ayarlayın.

> **Not:** İzlemeyi (Cluster Monitoring) baştan açmak isterseniz `crc config set enable-cluster-monitoring true` ekleyin. İzleme sonradan **kapatılamaz**; kapatmak için instance'ı silmeniz gerekir. M06–M07 için gerekmez. M08'deki HPA labı için gerekebilir (Ek B).

### F.4 Cluster'ı başlatın (VM'de)

```bash
crc start
```

`crc start`, CRC VM'ini oluşturur ve OpenShift'i başlatır. Resmî doküman en az dört dakika sürdüğünü söyler; iç içe sanallaştırmada daha uzun sürebilir. Bundle sertifikalarının yenilenmesi gerekirse süreye 5 dakikaya kadar eklenir. Gerçek süreyi `field-notes.md`'ye yazın.

**Örnek çıktı** (sonu; parola maskelendi):

```text
Started the OpenShift cluster.

The server is accessible via web console at:
  https://console-openshift-console.apps-crc.testing

Log in as administrator:
  Username: kubeadmin
  Password: *****-*****-*****-*****

Log in as user:
  Username: developer
  Password: developer

Use the 'oc' command line interface:
  $ eval $(crc oc-env)
  $ oc login -u developer https://api.crc.testing:6443
```

- `kubeadmin`: **cluster-admin** yetkili kullanıcı. Parolası her instance için rastgele üretilir; `crc console --credentials` ile tekrar görebilirsiniz. Parolayı kimseyle paylaşmayın.
- `developer`: Normal (yetkisiz) kullanıcı; parolası `developer`. Seviye 1 lablarında bu kullanıcıyı kullanacaksınız.

### F.5 Aynı işi betikle yapmak (VM'de)

```bash
~/crc-gcp/30-start-crc.sh --help
~/crc-gcp/30-start-crc.sh ~/pull-secret.txt
~/crc-gcp/30-start-crc.sh ~/pull-secret.txt --yes
```

- Seçeneksiz çalıştırma yalnızca denetler: root olmama, `crc` kurulu, `libvirt` grubu bu oturumda etkin, pull secret dosyası F.2'deki kurallara uygun. Dosyanın içeriğini asla ekrana basmaz.
- `--yes`: Cluster çalışmıyorsa `crc start -p ~/pull-secret.txt`, ardından `crc status` çalıştırır. Dosya yolu `--pull-secret ~/pull-secret.txt` biçiminde de verilebilir.
- Betik pull secret'ı `crc config set pull-secret-file` ile kalıcı olarak kaydetmez, her çalıştırmada `-p` ile verir. Günlük açılışta da aynı betiği kullanın (H.1).
- CPU, bellek ve disk ayarlarını betik değil `20-install-crc.sh` yapar (E.5); değerleri bu rehberdekilerle (6 / 24576 / 80) aynı tutun.

> **Uyarı:** `crc start` çıktısının sonu `kubeadmin` parolasını gösterir. Bu çıktıyı dosyaya yönlendirmeyin, kanıt olarak kaydederken parolayı maskeleyin.

### Doğrulama (Faz F)

```bash
crc status
crc console --url
getent hosts api.crc.testing console-openshift-console.apps-crc.testing
df -h /
```

- `crc status`: CRC VM'inin ve OpenShift'in durumunu, CRC VM içindeki disk kullanımını gösterir.
- `crc console --url`: Web Console adresi.
- `getent hosts`: Adların VM'de neye çözümlendiğini gösterir; user-mode ağ kipinde `127.0.0.1` beklenir.

**Örnek çıktı:**

```text
CRC VM:          Running
OpenShift:       Running (v5.0.0)
RAM Usage:       9.8GB of 24.5GB
Disk Usage:      21.4GB of 85.3GB (Inside the CRC VM)
Cache Usage:     27.2GB
Cache Directory: /home/kullaniciadi/.crc/cache
https://console-openshift-console.apps-crc.testing
127.0.0.1       api.crc.testing
127.0.0.1       console-openshift-console.apps-crc.testing
Filesystem      Size  Used Avail Use% Mounted on
/dev/sda2       150G   62G   89G  41% /
```

Beklenen: `CRC VM: Running` ve `OpenShift: Running` (4.22 kullanıyorsanız `v4.22.14`).

---

## Faz G — İlk giriş: VM'den ve Mac'ten

**Ne ve neden:** Önce cluster'a VM'in içinden `oc` ile bağlanıp çalıştığını kanıtlayacak, sonra Mac'inizden SSH SOCKS tüneliyle hem `oc`'u hem de Web Console'u kullanacaksınız.

### G.1 VM'in içinden `oc` ile giriş (VM'de)

```bash
eval $(crc oc-env)
oc login -u developer https://api.crc.testing:6443
oc whoami
oc whoami --show-server
```

- `eval $(crc oc-env)`: OpenShift Local'ın, etkin cluster sürümüyle eşleşen `oc` programını bu terminalin `PATH`'ine ekler. Her yeni SSH oturumunda tekrarlayın (veya satırı `~/.bashrc` dosyasına ekleyin).
- `oc login -u developer`: `developer` kullanıcısıyla giriş. Parola sorulunca `developer` yazın.
- `oc whoami`: Kim olarak girdiğinizi gösterir. `--show-server`: Hangi API sunucusuna bağlı olduğunuzu.

**Örnek çıktı:**

```text
Login successful.

You don't have any projects. You can try to create a new project, by running

    oc new-project <projectname>

developer
https://api.crc.testing:6443
```

Şimdi yönetici olarak cluster'ı inceleyin. `crc start` sırasında `kubeconfig` dosyasına `crc-admin` (kubeadmin) ve `crc-developer` adlı bağlamlar (context) eklenir:

```bash
oc config get-contexts
oc config use-context crc-admin
oc whoami
oc get nodes
oc get clusterversion
oc get clusteroperators
oc config use-context crc-developer
```

- `oc config get-contexts`: Kayıtlı bağlamları listeler; `*` etkin olanı gösterir.
- `oc config use-context crc-admin`: `kubeadmin` bağlamına geçer (cluster-admin).
- `oc get nodes`: Tek node'u gösterir; rolleri `control-plane,master,worker`.
- `oc get clusterversion`: OpenShift sürümü (5.0.0 veya 4.22.14).
- `oc get clusteroperators`: Platform bileşenlerinin durumu; izleme kapalı olduğu için bazı Operator'lar farklı görünebilir.
- Son satır: Günlük işlerde yeniden `developer`'a dönün. Yönetici bağlamında çalışmayı alışkanlık haline getirmeyin.

**Örnek çıktı** (kısaltılmış):

```text
CURRENT   NAME            CLUSTER               AUTHINFO                         NAMESPACE
          crc-admin       api-crc-testing:6443  kubeadmin/api-crc-testing:6443   default
*         crc-developer   api-crc-testing:6443  developer/api-crc-testing:6443
kubeadmin
NAME   STATUS   ROLES                         AGE   VERSION
crc    Ready    control-plane,master,worker   12d   v1.36.5
NAME      VERSION   AVAILABLE   PROGRESSING   SINCE   STATUS
version   5.0.0     True        False         10m     Cluster version is 5.0.0
```

> **Not:** Bağlam adları (`crc-admin`, `crc-developer`) ve node adı doğrulanmalıdır. `crc-admin` bağlamı yoksa `oc login -u kubeadmin https://api.crc.testing:6443` ile giriş yapın; parolayı `crc console --credentials` ile görün ve komut satırına yazmak yerine sorulduğunda girin.

### G.2 Mac'ten SSH bağlantısını hazırlayın

Mac'ten VM'e bağlanmanın iki yolu var. Disk alanınız azsa **Yol A**'yı kullanın.

| | Yol A — macOS'un kendi `ssh`'ı | Yol B — Mac'te gcloud CLI |
|---|---|---|
| Mac'e kurulum | Yok | Google Cloud CLI (birkaç yüz MB) |
| Güvenlik duvarı | Mac'inizin genel IP adresine 22. port için ek kural | Ek kural yok (IAP kullanılır) |
| IP değişince | VM'in yeni IP'sini `~/.ssh/config`'e yazarsınız; ev IP'niz değişirse kuralı güncellersiniz | Bir şey yapmazsınız |
| Yardımcı betik | — | `04-tunnel.sh` |

#### Yol A — macOS'un kendi `ssh`'ı ile

**1. Mac'te bir SSH anahtarı oluşturun.** Önce VM'deki kullanıcı adınızı öğrenin (VM'de `whoami`). Bu adı aşağıda `KULLANICI_ADINIZ` yerine yazacaksınız; Mac'ten de aynı kullanıcıyla bağlanırsanız `crc` komutlarını Mac oturumundan da çalıştırabilirsiniz.

Mac'te:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/crc-gcp -C "KULLANICI_ADINIZ"
cat ~/.ssh/crc-gcp.pub
```

- `-t ed25519`: Modern, kısa anahtar türü.
- `-f ~/.ssh/crc-gcp`: Anahtar dosyalarının adı. Özel anahtar `~/.ssh/crc-gcp`, genel anahtar `~/.ssh/crc-gcp.pub`.
- `-C "KULLANICI_ADINIZ"`: Anahtarın sonundaki açıklama. Google Cloud Console, anahtarı eklerken kullanıcı adını bu açıklamadan alır.
- Parola (passphrase) sorulunca bir parola belirleyin.

**2. Genel anahtarı VM'e ekleyin.** Console'da **Compute Engine** → **VM instances** → `crc-host` → **Edit** → **Security and access** bölümündeki **SSH Keys** → **Add item**; `cat` çıktısındaki tek satırı yapıştırıp **Save**'e tıklayın. (Menü adları Console sürümüne göre değişebilir.)

Aynı işi Cloud Shell'den yapmak isterseniz:

```bash
printf '%s\n' "KULLANICI_ADINIZ:ssh-ed25519 AAAA...GENEL_ANAHTARINIZ... KULLANICI_ADINIZ" > ~/mac-ssh-key.txt
gcloud compute instances add-metadata "$VM_NAME" --zone="$ZONE" --metadata-from-file=ssh-keys="$HOME/mac-ssh-key.txt"
```

- Biçim `kullanıcı:genel_anahtar_satırı`dır.

> **Uyarı:** `add-metadata ... ssh-keys=` komutu VM'in **örnek düzeyindeki** `ssh-keys` değerini tümüyle değiştirir; orada daha önce eklenmiş anahtarlar varsa silinir. Cloud Shell'in `gcloud compute ssh` anahtarı varsayılan olarak proje düzeyinde tutulduğu için genellikle etkilenmez. Emin değilseniz Console yolunu kullanın; Console yeni satır ekler.

**3. Mac'inizin genel IP adresine SSH izni verin.** Mac'inizin internete çıktığı genel IP'yi bir "IP adresim nedir" sayfasından öğrenin. Cloud Shell'de (`203.0.113.10` örnek adresini kendi adresinizle değiştirin):

```bash
gcloud compute firewall-rules create crc-host-allow-ssh-mac \
  --project="$PROJECT_ID" \
  --network=default \
  --direction=INGRESS \
  --action=ALLOW \
  --rules=tcp:22 \
  --source-ranges=203.0.113.10/32 \
  --target-tags=crc-host-ssh
```

- `/32`: Yalnızca tek bir IP adresi.

Ev internetinizin IP'si değişirse kuralı güncelleyin:

```bash
gcloud compute firewall-rules update crc-host-allow-ssh-mac --source-ranges=YENI_IP/32
```

**4. VM'in dış IP adresini öğrenin.** Geçici IP kullandığınız için adres **her başlatmada değişir**. Cloud Shell'de:

```bash
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="get(networkInterfaces[0].accessConfigs[0].natIP)"
```

**Örnek çıktı:**

```text
203.0.113.25
```

**5. Mac'te SSH ayarını yazın.** `~/.ssh/config` dosyasını açın (yoksa oluşur):

```bash
nano ~/.ssh/config
```

Şu bloğu ekleyin, `VM_DIS_IP_ADRESI` ve `KULLANICI_ADINIZ` değerlerini değiştirin:

```text
Host crc-gcp
    HostName VM_DIS_IP_ADRESI
    User KULLANICI_ADINIZ
    IdentityFile ~/.ssh/crc-gcp
    IdentitiesOnly yes
    HostKeyAlias crc-gcp
    ServerAliveInterval 30
```

- `Host crc-gcp`: Bundan sonra `ssh crc-gcp` yazmanız yeter.
- `HostKeyAlias crc-gcp`: VM'in host anahtarını IP yerine bu adla hatırlar; IP değiştiğinde gereksiz "host key" uyarısı almazsınız.
- `ServerAliveInterval 30`: 30 saniyede bir canlılık sinyali gönderir; boşta kalan tünelin kopmasını azaltır.

**6. Deneyin.** Mac'te:

```bash
ssh crc-gcp 'hostname; crc status'
```

İlk bağlantıda host anahtarını onaylamanız istenir (`yes`).

**7. SOCKS tünelini açın.** Mac'te ayrı bir terminal penceresinde:

```bash
ssh -N -D 127.0.0.1:1080 crc-gcp
```

- `-D 127.0.0.1:1080`: Mac'inizde yalnızca yerel olarak dinleyen bir SOCKS5 vekil sunucusu açar; bu porta gelen bağlantılar VM'in içinden çıkar.
- `-N`: Uzakta komut çalıştırmaz; yalnızca tüneli tutar.

Komut ekrana bir şey yazmadan bekler; bu normaldir. Tünel, bu pencere açık kaldığı sürece çalışır. Kapatmak için `Ctrl+C`.

#### Yol B — Mac'te gcloud CLI ile

Google Cloud CLI kuruluysa ve `gcloud init` ile projenizi seçtiyseniz, tüneli IAP üzerinden tek komutla açarsınız; ek güvenlik duvarı kuralı ve IP takibi gerekmez:

```bash
gcloud compute ssh crc-host --zone=europe-west1-b --tunnel-through-iap -- -N -D 127.0.0.1:1080
```

- `--` işaretinden sonrası doğrudan `ssh` programına iletilir.

Aynı işi betikle (repo ve `config.env` Mac'inizdeyse; betik gcloud CLI gerektirir):

```bash
cd ~/openshift/environments/ENV-01-openshift-local/gcp
./04-tunnel.sh --help
./04-tunnel.sh --print-only
./04-tunnel.sh
```

- `--print-only`: Bağlanmadan, çalıştıracağı komutu ve `oc`/tarayıcı ayarlarını yazdırır.
- Seçeneksiz: `gcloud compute ssh VM -- -D 127.0.0.1:1080 -N` komutunu çalıştırır (`SSH_SOURCE_RANGE` IAP aralığıysa `--tunnel-through-iap` ile). Vekil sunucu yalnızca `127.0.0.1` üzerinde dinler. Port `--port N` ile değiştirilebilir.

> **Uyarı — Cloud Shell'deki tünel Mac'e hizmet etmez:** `04-tunnel.sh`'ı Cloud Shell'de çalıştırırsanız SOCKS vekil sunucusu Cloud Shell makinesinin içinde açılır; yalnızca Cloud Shell'de çalışan araçlar onu kullanabilir. Mac'inizdeki tarayıcı bu tünele bağlanamaz. Web Console için tünel **Mac'te** açılmalıdır: Yol A (`ssh -D`) veya Yol B (Mac'te gcloud).

### G.3 Mac'e `oc` kurun

`oc` sürümünün cluster sürümüyle eşleşmesi önerilir. İki OpenShift sürümüyle çalışacağınız için iki `oc`'u da sürüm numaralı adla kurup `oc` adını etkin sürüme bağlayın (Apple silicon, her biri ~31 MB indirme):

```bash
mkdir -p ~/bin
for v in 5.0.0 4.22.14; do
  curl -L -o /tmp/oc-mac.tar.gz "https://mirror.openshift.com/pub/openshift-v4/clients/ocp/${v}/openshift-client-mac-arm64.tar.gz"
  tar -xzf /tmp/oc-mac.tar.gz -C /tmp oc
  mv /tmp/oc ~/bin/oc-"$v"
  rm /tmp/oc-mac.tar.gz
done
ln -sfn ~/bin/oc-5.0.0 ~/bin/oc
grep -q 'HOME/bin' ~/.zshrc || echo 'export PATH="$HOME/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
oc version --client
```

- Adresler Red Hat'in resmî istemci aynasıdır; iki sürüm için de 2026-12-07 tarihinde erişilebilirdi. Intel işlemcili Mac'te dosya adı `openshift-client-mac.tar.gz`'dir.
- `for v in ...; do ... done`: Aynı adımları her sürüm için tekrarlar.
- `tar -xzf ... -C /tmp oc`: Arşivden yalnızca `oc` dosyasını çıkarır; `mv` onu sürüm numaralı adla `~/bin`'e taşır.
- `ln -sfn ~/bin/oc-5.0.0 ~/bin/oc`: Etkin `oc`'u seçer. 4.22 cluster'ıyla çalışırken `ln -sfn ~/bin/oc-4.22.14 ~/bin/oc` çalıştırın.
- macOS'ta varsayılan shell `zsh` olduğu için `PATH` ayarı `~/.zshrc` dosyasına eklenir.

> **Not:** Dosyayı `curl` yerine tarayıcıyla indirirseniz macOS, programı "doğrulanamayan geliştirici" gerekçesiyle engelleyebilir. Bu durumda `xattr -d com.apple.quarantine ~/bin/oc-5.0.0` komutu karantina işaretini kaldırır. Bunu yalnızca resmî adresten indirdiğiniz dosya için yapın.

### G.4 Mac'ten `oc` ile giriş

Tünel açıkken, **başka bir** terminal penceresinde:

```bash
export HTTPS_PROXY=socks5h://127.0.0.1:1080
oc login -u developer https://api.crc.testing:6443
oc whoami --show-server
oc get projects
```

- `HTTPS_PROXY=socks5h://...`: Bu terminaldeki `oc` isteklerini SOCKS tünelinden geçirir. **`socks5h`** içindeki `h`, ad çözümlemesinin VM tarafında yapılmasını sağlar; `api.crc.testing` adı yalnızca VM'de çözülebildiği için gereklidir. Kubernetes dokümanı bu yöntemi `kubectl` için anlatır; `oc` ile tüm giriş akışında çalıştığı doğrulanmalıdır.
- İlk girişte "The server uses a certificate signed by an unknown authority" uyarısı çıkar; OpenShift Local kendi imzaladığı sertifikayı kullanır. Bu lab ortamı için `y` ile devam edebilirsiniz. Gerçek bir cluster'da bu uyarıyı onaylamadan önce sertifikayı doğrulamanız gerekir.

**Örnek çıktı:**

```text
The server uses a certificate signed by an unknown authority.
You can bypass the certificate check, but any data you send to the server could be intercepted by others.
Use insecure connections? (y/n): y

Authentication required for https://api.crc.testing:6443 (openshift)
Username: developer
Password:
Login successful.

You don't have any projects. You can try to create a new project, by running

    oc new-project <projectname>

https://api.crc.testing:6443
No resources found.
```

> **Uyarı:** `HTTPS_PROXY` değişkeni bu terminaldeki **tüm** HTTPS isteklerini tünelden geçirir. Developer Sandbox gibi başka bir cluster'a bağlanacağınız terminalde `unset HTTPS_PROXY` çalıştırın veya ayrı bir terminal kullanın.

> **İpucu:** Değişken yerine vekil sunucuyu yalnızca bu cluster'ın kaydına yazabilirsiniz: `oc config set-cluster api-crc-testing:6443 --proxy-url=socks5h://127.0.0.1:1080`. Kubernetes istemcileri `proxy-url` alanını destekler; `oc config set-cluster` komutunun bu bayrağı kabul ettiği ve cluster adının bu olduğu doğrulanmalıdır (`oc config get-clusters` ile bakın).

**`socks5h` çalışmazsa yedek yol (yalnızca `oc` için):** VM'de `oc login -u developer https://api.crc.testing:6443` ile girip `oc whoami -t` ile token alın. Mac'te bir terminalde `ssh -N -L 6443:127.0.0.1:6443 crc-gcp` ile yalnızca API portunu yönlendirin, Mac'in `/etc/hosts` dosyasına `127.0.0.1 api.crc.testing` satırını ekleyin (`sudo nano /etc/hosts`) ve `oc login --token=TOKEN --server=https://api.crc.testing:6443` ile girin. Token gizlidir; işiniz bitince `oc logout` yapın ve `/etc/hosts` satırını silin.

### G.5 Mac'ten Web Console

Tarayıcının da tüneli kullanması gerekir. Disk alanınızı korumak için bilgisayarınızda zaten kurulu olan tarayıcıyı seçin.

**Firefox (ayarları tarayıcıya özeldir, önerilen):**

1. **Settings** → **General** → en altta **Network Settings** → **Settings…**
2. **Manual proxy configuration** seçin. **SOCKS Host**: `127.0.0.1`, **Port**: `1080`, **SOCKS v5** işaretli.
3. **Proxy DNS when using SOCKS v5** kutusunu işaretleyin (adların VM'de çözülmesi için şart). **OK**.
4. Adres çubuğuna `https://console-openshift-console.apps-crc.testing` yazın.

**Google Chrome (ayrı bir profille):** Mac'te:

```bash
open -na "Google Chrome" --args --user-data-dir="$HOME/.crc-chrome-profile" --proxy-server="socks5://127.0.0.1:1080"
```

- `--user-data-dir`: Ayrı bir Chrome profili açar; normal tarama alışkanlıklarınız tünelden geçmez.
- `--proxy-server="socks5://..."`: Bu pencerenin trafiğini SOCKS tünelinden geçirir. Chrome'un SOCKS5'te ad çözümlemesini vekil sunucuya bıraktığı bilinir; bu kurulumda doğrulanmalıdır.

Tarayıcı, OpenShift Local'ın kendinden imzalı sertifikası için uyarı gösterir (Console ve giriş sayfası `oauth-openshift.apps-crc.testing` için ayrı ayrı). Lab ortamında **Advanced** → **Accept the risk / Proceed** ile devam edin. Giriş ekranında `developer` / `developer` ile girin. Yönetici görünümü için `kube:admin` seçeneğiyle `kubeadmin` ve parolasını kullanın.

> **Uyarı:** İşiniz bitince Firefox'ta proxy ayarını **No proxy** konumuna geri alın; yoksa tünel kapalıyken internete çıkamazsınız.

### G.6 Mac'ten Web Console — normal tarayıcıyla, 443 tüneli üzerinden

G.5'teki SOCKS yöntemi ayrı bir tarayıcı profili ister. Bu bölüm başka bir yol anlatır: Mac'inizdeki normal tarayıcı, Console adreslerini doğrudan açar. Bunun için iki şey yapılır: Mac'e iki ad satırı eklenir ve VM'deki 443 portu SSH tüneliyle Mac'e getirilir. Tünel yalnızca `127.0.0.1` üzerinde dinler; ağınızdaki başka cihazlar ona erişemez.

Aşağıdaki sıra, bir çalışma oturumunun baştan sona akışıdır. Komutlar Mac'te çalışır; "VM'de" yazanlar SSH üzerinden VM'de çalışır.

> **Not:** Mac'te `gcloud` için `CLOUDSDK_PYTHON` ayarı gerekiyorsa (ör. Homebrew Python), her `gcloud` komutunun başına `CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.14` ekleyin. Aşağıdaki komutlar bu öneki taşır.

**1. VM'i başlatın.**

```bash
CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.14 gcloud compute instances start crc-host --zone europe-west1-b
```

- VM'in dış IP adresi her açılışta değişir. Bu önemli değildir: `gcloud` VM'i adıyla (`crc-host`) ve bölgesiyle bulur, `--tunnel-through-iap` ile bağlantı Google'ın IAP tünelinden geçer, dış IP kullanılmaz.
- VM açıldıktan hemen sonraki ilk bağlantı `4003: failed to connect to backend` hatası verebilir. 20–30 saniye bekleyip aynı komutu tekrarlayın.

**2. Pull secret'ı VM'e koyun (yalnızca ilk sefer).** Pull secret'ı <https://console.redhat.com/openshift/create/local> sayfasındaki **Download pull secret** düğmesiyle indirin, sonra:

```bash
CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.14 gcloud compute scp ~/Downloads/pull-secret.txt crc-host:~/pull-secret.txt --zone europe-west1-b --tunnel-through-iap
CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.14 gcloud compute ssh crc-host --zone europe-west1-b --tunnel-through-iap --command 'chmod 600 ~/pull-secret.txt'
```

- Pull secret tek kullanımlık değildir: aynı dosyayla istediğiniz kadar kurulum yapabilirsiniz; kaybederseniz aynı sayfadan yeniden indirirsiniz.
- `chmod 600`: dosyayı yalnızca sizin kullanıcınız okuyabilir. İçeriğini ekrana basmayın, sohbete veya repoya koymayın.

**3. Cluster'ı izleme açık başlatın (VM'de).** İlk kurulum 15–25 dakika sürer; sonraki açılışlar daha kısadır.

```bash
CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.14 gcloud compute ssh crc-host --zone europe-west1-b --tunnel-through-iap
crc config set enable-cluster-monitoring true
crc config view
crc start -p ~/pull-secret.txt
```

- `enable-cluster-monitoring true`: Prometheus/Alertmanager ve Console'daki **Observe** menüsünü açar. HPA (M08) ve izleme labları (M10-B) bunu ister; bellek 24 GiB'ye (`crc config set memory 24576`) ayarlı olmalıdır.
- `crc start` sonunda kubeadmin parolasını ekrana yazar. Ekran paylaşıyorsanız çıktıyı göstermeyin. Parolayı sonra da `crc console --credentials` ile (VM'de) okuyabilirsiniz.
- `crc status` çıktısında `OpenShift: Running` görünce cluster hazırdır.

**4. Mac'e iki ad satırı ekleyin (yalnızca ilk sefer).** Console ve giriş sayfasının adları yalnızca VM'de çözülür; Mac'e "bu adlar kendi bilgisayarımda" dersiniz, tünel de onları VM'e taşır. Mac şifrenizi sorar:

```bash
echo '127.0.0.1 console-openshift-console.apps-crc.testing oauth-openshift.apps-crc.testing' | sudo tee -a /etc/hosts
dscacheutil -q host -a name console-openshift-console.apps-crc.testing
```

- `sudo tee -a /etc/hosts`: satırı Mac'in ad dosyasının sonuna ekler.
- `dscacheutil -q host`: adın `127.0.0.1`'e çözüldüğünü gösterir.
- Lablarda kendi uygulamanızın Route'unu (ör. `notes-app-lab08-notes.apps-crc.testing`) tarayıcıda açacaksanız o adı da aynı satıra ekleyin.

**5. Tüneli iki terminalde açın.** macOS, 443 gibi 1024'ten küçük bir portu belirli bir adreste (`127.0.0.1`) açmak için yönetici izni ister. `gcloud`'u yönetici olarak çalıştırmak yerine iş ikiye bölünür: IAP tüneli normal kullanıcıyla, yalnızca 443 portunu açan SSH yönetici izniyle çalışır.

Terminal 1 (açık bırakın):

```bash
CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.14 gcloud compute start-iap-tunnel crc-host 22 --local-host-port=localhost:2222 --zone europe-west1-b
```

- `start-iap-tunnel crc-host 22`: VM'in SSH portunu (22) IAP üzerinden Mac'inizdeki `localhost:2222`'ye getirir. Çıktıda `Listening on port [2222]` görünür.

Terminal 2 (açık bırakın; Mac şifrenizi sorar, sonra çıktı vermeden bekler):

```bash
sudo ssh -i ~/.ssh/google_compute_engine -p 2222 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -N -L 127.0.0.1:443:127.0.0.1:443 "$USER"@localhost
```

- `-i ~/.ssh/google_compute_engine`: `gcloud compute ssh`'in ilk kullanımda oluşturduğu anahtar. `~`, `sudo`'dan önce sizin ev dizininize açılır.
- `-p 2222 ... @localhost`: Terminal 1'in açtığı IAP tüneline bağlanır. Kullanıcı adı VM'deki kullanıcınızdır; `gcloud` bunu Mac kullanıcı adınızla aynı açar (`$USER`). Farklıysa VM'deki kullanıcı adını yazın.
- `-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null`: `localhost:2222` her seferinde aynı VM'e gittiği için ana makine anahtarını kaydetmez. Yalnızca bu tünel için kullanın.
- `-N -L 127.0.0.1:443:127.0.0.1:443`: Komut çalıştırmaz; Mac'teki `127.0.0.1:443`'ü VM'deki `127.0.0.1:443`'e (OpenShift Local'ın router'ı) bağlar.

> **Uyarı:** `-L 0.0.0.0:443:...` biçimini kullanmayın. O biçim portu Mac'inizin bütün ağ arayüzlerinde açar ve aynı ağdaki herkes Console giriş sayfasına ulaşır.

**6. Console'a girin.** Tarayıcıda <https://console-openshift-console.apps-crc.testing> adresini açın.

- Kendinden imzalı sertifika uyarısı iki kez çıkar (Console ve `oauth-openshift`): **Advanced / Gelişmiş** → **Proceed / Devam et**.
- Yönetici olarak: **kube:admin** sağlayıcısı, kullanıcı `kubeadmin`, parola VM'de `crc console --credentials` ile okunur. Geliştirici olarak: **developer** sağlayıcısı, `developer` / `developer`.
- Parolayı sohbete, ekran görüntüsüne veya not dosyasına yazmayın.

**7. Oturumu kapatın.** Sırayla:

```bash
# Terminal 2 ve Terminal 1'de Ctrl+C (tünelleri kapatır)
CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.14 gcloud compute ssh crc-host --zone europe-west1-b --tunnel-through-iap --command 'crc stop'
CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.14 gcloud compute instances stop crc-host --zone europe-west1-b
CLOUDSDK_PYTHON=/opt/homebrew/bin/python3.14 gcloud compute instances describe crc-host --zone europe-west1-b --format='value(status)'
```

- Son komut `TERMINATED` yazmalıdır; VM çalıştığı her saat ücretlendirilir (deneme kredisinden düşer).
- `/etc/hosts` satırını kalıcı bırakabilirsiniz; tünel kapalıyken bu adlar zaten hiçbir yere gitmez. Silmek isterseniz:

```bash
sudo sed -i '' '/apps-crc.testing/d' /etc/hosts
```

**Sık karşılaşılan durumlar:**

| Belirti | Neden | Çözüm |
|---|---|---|
| Tarayıcı "DNS adresi bulunamadı" / `ERR_NAME_NOT_RESOLVED` | `/etc/hosts` satırı yok veya tarayıcı eski sonucu önbellekte tutuyor | `dscacheutil -q host -a name ...` ile kontrol edin; Chrome'da `chrome://net-internals/#dns` → **Clear host cache** |
| `ERR_CONNECTION_REFUSED` | Tünel açık değil (Terminal 1 veya 2 kapalı) | İki terminali yeniden açın |
| `bind [127.0.0.1]:443: Permission denied` | Terminal 2 `sudo` olmadan çalıştırıldı | Komutu `sudo` ile çalıştırın |
| Terminal 2 `Connection refused` (port 2222) | Terminal 1 açık değil | Önce Terminal 1'i başlatın |
| Console açılıyor ama giriş sonrası "Application is not available" | Cluster henüz dengelenmedi | VM'de `crc status`; `oc get co` hepsi `Available=True` olana kadar bekleyin |

> **Not:** Bu bölümdeki yöntem 2026-12-10'da OpenShift Local 5.0.0 (crc 2.65.0) ile kuruldu. `127.0.0.1:443`'e `sudo`'suz bağlanmanın reddedildiği gerçek çıktıyla görüldü; iki terminalli tünelin uçtan uca çalışması ve giriş akışı sahibin ilk kullanımıyla doğrulanacaktır.

### Doğrulama (Faz G)

| Kontrol | Nerede | Beklenen |
|---|---|---|
| `oc whoami` | VM | `developer` |
| `oc get nodes` (crc-admin bağlamında) | VM | Tek node, `Ready` |
| `oc get clusterversion` (crc-admin bağlamında) | VM | Seçtiğiniz sürüm: 5.0.0 veya 4.22.14 |
| `oc whoami --show-server` (`HTTPS_PROXY` ayarlı) | Mac | `https://api.crc.testing:6443` |
| Console adresi | Mac tarayıcısı | Giriş sayfası açılıyor, `developer` ile giriş yapılabiliyor |

---

## Faz H — Günlük çalışma düzeni ve sürüm geçişi

**Ne ve neden:** Her çalışma oturumu aynı sırayla açılır ve aynı sırayla kapanır. Sıra önemlidir: CRC VM'ini durdurmadan GCP VM'ini kapatmak cluster'ı bozabilir; GCP VM'ini durdurmayı unutmak ise para yakar.

```text
Başlangıç:  GCP VM'i başlat → IP'yi al → bağlan → crc start → tünel → çalış
Bitiş:      crc stop → GCP VM'i durdur → durduğunu doğrula
```

### H.1 Oturumu açmak

> **Uyarı — Ücretli adım:** VM'i başlattığınız anda saatlik makine ücreti yeniden başlar.

Cloud Shell'de:

```bash
source ~/crc-env.sh
gcloud compute instances start "$VM_NAME" --zone="$ZONE"
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="get(networkInterfaces[0].accessConfigs[0].natIP)"
```

Betikle: önce `./06-start-vm.sh` (durumu ve güvenlik ağlarını gösterir), sonra `./06-start-vm.sh --yes` (sizden `yes` yazmanızı ister ve VM'i başlatır). Betik OpenShift Local'ı başlatmaz.

Yol A kullanıyorsanız Mac'teki `~/.ssh/config` dosyasında `HostName` satırını yeni IP ile güncelleyin.

> **İpucu:** VM'i başlattıktan hemen sonra `gcloud compute ssh ... --tunnel-through-iap` IAP hatası 4003 verirse VM henüz açılmamıştır; yaklaşık 1 dakika bekleyip tekrar deneyin (D.4'teki nota bakın).

VM'de (Cloud Shell'den `gcloud compute ssh ... --tunnel-through-iap` ile veya Mac'ten `ssh crc-gcp` ile):

```bash
crc version
crc start
crc status
```

Cluster'ı betiklerle kurduysanız (pull secret `crc config`'e kaydedilmediği için) `crc start` yerine `~/crc-gcp/30-start-crc.sh ~/pull-secret.txt --yes` kullanın.

`crc version` ile hangi OpenShift sürümünün etkin olduğunu görün. Mevcut instance'ı başlatmak ilk açılıştan kısadır ama yine birkaç dakika sürer. Sonra Mac'te tüneli açın (`ssh -N -D 127.0.0.1:1080 crc-gcp` veya `./04-tunnel.sh`) ve çalışın.

### H.2 Oturumu kapatmak

VM'de:

```bash
crc stop
```

Cloud Shell'de:

```bash
gcloud compute instances stop "$VM_NAME" --zone="$ZONE"
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="value(status)"
```

Betikle: `./05-stop-vm.sh --yes`. Betik VM çalışıyorsa önce SSH ile bağlanıp `crc stop` çalıştırır (en fazla 10 dakika bekler), sonra VM'i durdurur; yani VM içindeki `crc stop` adımını da sizin yerinize yapar. `crc stop`'u `gcloud compute ssh`'ın bağlandığı kullanıcıyla çalıştırır; CRC'yi başka bir kullanıcıyla kurduysanız önce `crc stop`'u kendiniz çalıştırın. Seçeneksiz çalıştırma yalnızca durumu gösterir.

**Örnek çıktı:**

```text
Stopping instance(s) crc-host...done.
Updated [https://compute.googleapis.com/compute/v1/projects/ornek-proje-123456/zones/europe-west1-b/instances/crc-host].
TERMINATED
```

Beklenen: `TERMINATED`. Google Cloud'da durdurulmuş VM'in durumu `TERMINATED` olarak görünür; bu, VM'in silindiği anlamına **gelmez**. Disk ve veriler yerinde durur; yalnızca disk ücreti devam eder.

> **İpucu:** Mac'teki tünel penceresini de `Ctrl+C` ile kapatın ve Firefox proxy ayarını geri alın.

### H.3 Hatırlatma çizelgesi

| Ne zaman | Ne yapılır |
|---|---|
| Her oturum sonu | `crc stop` → GCP VM'i durdur → `TERMINATED` gör |
| Haftada bir | Console'da **Billing** → **Reports**'ta proje harcamasına bakın |
| Spot kullanıyorsanız | Beklenmedik durmalar için H.4 |
| Ayda bir | `sudo dnf -y upgrade` (RHEL güncellemeleri); `crc version` ile `versions.yaml`'ı karşılaştırın |

### H.4 Spot VM durdurulduysa (yalnızca ücretli hesap)

Spot VM'iniz siz durdurmadan `TERMINATED` olduysa Google kapasite için durdurmuş (preemption) olabilir. Cloud Shell'de:

```bash
gcloud compute operations list --filter="operationType=compute.instances.preempted" --limit=5
```

VM'i yeniden başlatın (H.1). CRC VM'i temiz kapanmamış olabilir; `crc start` sorun çıkarırsa [Faz I](#faz-i--sorun-giderme)'ya bakın.

### H.5 OpenShift 4.22 ile 5.0 arasında geçiş

**Ne ve neden:** Aynı VM'de aynı anda yalnızca bir OpenShift Local instance'ı bulunabilir ve bir instance'ın OpenShift sürümü yükseltilemez ya da düşürülemez. Bu yüzden geçiş, OpenShift Local'ın resmî yükseltme prosedürüyle aynı adımlardan oluşur: mevcut instance silinir, diğer `crc` programı seçilir, `crc setup` ve `crc start` yeniden çalıştırılır (<https://crc.dev/docs/installing/>, "Upgrading" bölümü). Resmî prosedürde `crc cleanup` adımı **yoktur**.

> **Uyarı — Yıkıcı adım:** `crc delete` mevcut cluster'ı içindeki tüm project, uygulama ve verilerle birlikte siler. Saklamak istediğiniz YAML dosyalarını önce dışarı alın (ör. `oc get -o yaml ... > dosya.yaml`).

Örnek: 5.0'dan 4.22'ye geçiş. VM'de:

```bash
crc stop
crc delete -f
ln -sfn ~/.local/bin/crc-2.64.0 ~/.local/bin/crc
crc version
crc setup
crc start
```

- `crc delete -f`: Mevcut instance'ı onay sormadan siler. **Bundle önbelleğini silmez**; 5.0 bundle'ı `~/.crc/cache` içinde kalır, geri dönüşte yeniden indirilmez.
- `ln -sfn ~/.local/bin/crc-2.64.0 ~/.local/bin/crc`: Etkin programı 2.64.0'a (OpenShift 4.22.14) çevirir. Program henüz yoksa önce E.1–E.3'ü `CRC_VERSION="2.64.0"` ile, son `ln` satırı olmadan çalıştırın (veya `~/crc-gcp/20-install-crc.sh --version 2.64.0 --yes`).
- `crc setup`: 2.64.0'ın ön kontrollerini ve `crc daemon` servisini yeniden ayarlar; bundle önbellekte yoksa indirir (6.33 GB).
- `crc start`: 4.22.14 cluster'ını oluşturur. `cpus`, `memory`, `disk-size` ve `pull-secret-file` ayarları korunur.

5.0'a dönmek için aynı adımlarda `crc-2.64.0` yerine `crc-2.65.0` yazın. Mac'te `oc` bağlantısını da çevirin (`ln -sfn ~/bin/oc-4.22.14 ~/bin/oc` veya `oc-5.0.0`) ve yeniden `oc login` yapın: yeni cluster'ın sertifikası ve kullanıcı token'ları farklıdır.

**Aynı işi betikle yapmak (VM'de):**

```bash
~/crc-gcp/20-install-crc.sh --version 2.64.0 --yes
~/crc-gcp/25-switch-crc-version.sh 2.64.0
~/crc-gcp/25-switch-crc-version.sh 2.64.0 --yes
crc setup
~/crc-gcp/30-start-crc.sh ~/pull-secret.txt --yes
```

- İlk satır hedef sürüm kurulu değilse gerekir; etkin sürümü değiştirmez.
- `25-switch-crc-version.sh 2.64.0` (seçeneksiz): Yalnızca planı gösterir.
- `--yes`: Sizden `delete` yazmanızı ister; ardından `crc stop` → `crc delete --force` → `~/.local/bin/crc` bağlantısını `crc-2.64.0`'a çevirir ve sonraki adımları (`crc setup`, `30-start-crc.sh`) yazdırır. Bu iki adımı siz çalıştırırsınız.
- `--cleanup`: Geçişten önce eski sürümle `crc cleanup` da çalıştırır. Resmî prosedürde zorunlu değildir; yalnızca host ayarlarında sorun görürseniz kullanın.
- `--clear-cache`: `crc delete`'e `--clear-cache` geçirir ve **tüm** bundle önbelleğini siler; bir sonraki `crc setup` bundle'ı yeniden indirir. Yalnızca disk açmanız gerekiyorsa kullanın.

**Disk yönetimi:** İki bundle'ı birlikte tutmak Faz B'deki 150 GB hesabına dayanır. Disk daralırsa kullanmadığınız sürümün önbelleğini silebilirsiniz. Önce dosya adlarına bakın:

```bash
ls -lh ~/.crc/cache
```

Ardından kullanmadığınız sürüme ait `.crcbundle` dosyasını ve aynı adlı klasörü silin, ör. 4.22'de çalışırken 5.0 önbelleği için:

```bash
rm -rf ~/.crc/cache/crc_libvirt_5.0.0_amd64 ~/.crc/cache/crc_libvirt_5.0.0_amd64.crcbundle
```

Önbellekteki dosya ve klasör adları doğrulanmalıdır; komutu yazmadan önce `ls` çıktısıyla karşılaştırın. `crc delete --clear-cache` **tüm** önbelleği (iki sürümü de) siler; yalnızca her şeyi sıfırlamak istediğinizde kullanın.

> **Not:** İki sürümün `crc config` ayarlarını ortak kullanabildiği ve `crc daemon` servisinin `crc setup` ile doğru programa yeniden bağlandığı doğrulanmalıdır. İlk geçişte `crc setup --check-only` çıktısını `field-notes.md`'ye kaydedin.

---

## Faz I — Sorun giderme

Önce teşhis bilgisi toplayın:

```bash
crc version
crc status
crc --log-level debug start
systemctl --user status crc-daemon.service
journalctl --user -u crc-daemon.service --since "30 min ago"
free -h
df -h /
```

- `crc --log-level debug start`: Ayrıntılı günlükle başlatır; hatanın hangi adımda olduğunu gösterir.
- `systemctl --user status crc-daemon.service`: Ağ trafiğini taşıyan kullanıcı servisinin durumu.

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `grep -cwE 'vmx\|svm' /proc/cpuinfo` sonucu `0` | VM `--enable-nested-virtualization` olmadan oluşturuldu veya desteklenmeyen seri (E2, AMD, Arm) seçildi | En temiz yol: VM'i silip (Faz J) Faz B'deki komutla yeniden oluşturmak. Mevcut VM için Google'ın yöntemi: `gcloud compute instances export` ile YAML'a alın, `advancedMachineFeatures: enableNestedVirtualization: true` ekleyin, `gcloud compute instances update-from-file ... --most-disruptive-allowed-action=RESTART` ile uygulayın |
| `/dev/kvm` yok | `vmx` yok veya `kvm_intel` modülü yüklenmedi | Önce üst satır. `vmx` varsa `sudo modprobe kvm_intel` ve `lsmod \| grep kvm` |
| B.0'da BYOS imajları görünmüyor veya erişilemiyor | Cloud Access bağlantısı kurulmadı, henüz etkinleşmedi veya Google Cloud hesabınız grupta değil (gerçek çalıştırmada Cloud Access kurulmadığı için BYOS imajları erişilebilir değildi) | Ana yoldaki PAYG imajını kullanın (`IMAGE_PROJECT="rhel-cloud"`, `IMAGE_FAMILY="rhel-10"`). BYOS'ta ısrar ediyorsanız A.3'ü yapın, 3–4 saat bekleyin; grup üyeliğini ve Red Hat portalındaki sağlayıcı kaydını kontrol edin |
| VM oluştururken imaj bulunamadı (`was not found`) | `IMAGE_FAMILY` adı yanlış veya o adla bir aile yok | B.0 çıktısındaki `FAMILY` değerini kullanın; aile yoksa `--image=IMAJ_ADI` |
| VM oluştururken `Quota 'N2_CPUS' exceeded` veya `CPUS_ALL_REGIONS` | Projenin vCPU kotası 8'den az veya başka VM'ler kotayı kullanıyor (ücretsiz denemede `CPUS_ALL_REGIONS` = 16) | Faz A.7; `gcloud compute instances list` ile çalışan başka VM var mı bakın. Ücretsiz denemede kota artırılamaz: başka bölge, ücretli hesap (sizin kararınız) veya ENV-00 |
| Spot VM oluştururken `PREEMPTIBLE_CPUS` kota hatası | Ücretsiz denemede `PREEMPTIBLE_CPUS` = 0 | Ücretsiz denemede Spot kullanılamaz; B.3'teki on-demand komutunu kullanın |
| `ZONE_RESOURCE_POOL_EXHAUSTED` | Zone'da o an yeterli kapasite yok | `ZONE`'u aynı bölgede `europe-west1-c` veya `europe-west1-d` yapıp tekrar deneyin |
| `df -h /` 150G yerine çok daha küçük gösteriyor | Kök bölüm ilk açılışta büyümedi (RHEL 10 PAYG imajında gerçek çalıştırmada kendiliğinden büyüdü; başka imajlarda farklı olabilir) | `lsblk` ile bölümleme yapısına bakın; durumu kaydedip VM'i bir kez yeniden başlatmayı deneyin. Yine büyümezse bölüm ve dosya sistemi elle büyütülmelidir (bu rehberin kapsamı dışında; imajın dokümanına bakın) |
| `dnf`: `This system is not registered` veya hiç depo yok (BYOS) | RHEL BYOS kaydı yapılmadı | D.3'ü uygulayın; `sudo subscription-manager status` ile kontrol edin |
| `dnf` depo hatası (PAYG imajı) | Google RHUI depolarına ulaşılamıyor; kayıt eksikliği **değildir** | `sudo dnf repolist` ile depoları görün; VM'in internete çıkışını kontrol edin. PAYG VM'i `subscription-manager` ile **kaydetmeyin** |
| `subscription-manager register` kimlik hatası veya abonelik bulunamadı | Yanlış kullanıcı adı/parola, Developer programına katılım veya abonelik etkin değil | <https://developers.redhat.com> hesabınızda aboneliğin göründüğünü kontrol edin; 16 sistem sınırını aşmadığınızdan emin olun (eski VM'lerin kaydını Customer Portal'dan kaldırın) |
| RHEL 10'da `crc setup` / `crc start` aşılamayan bir hata veriyor | RHEL 10 host desteği resmî olarak doğrulanmadı (`crc setup` RHEL 10.3 PAYG'de gerçek çalıştırmada geçti; `crc start` henüz denenmedi) | Hatayı ve `crc --log-level debug setup` çıktısını kaydedin. Yedek yol sırası: RHEL 9 → CentOS Stream 9 → CentOS Stream 10 (Ek A) |
| `crc setup`: `active user/process is currently part of the libvirt group` | Grup üyeliği henüz etkin değil | `exit`, yeniden bağlanın, `crc setup`'ı tekrarlayın |
| `crc setup`: `found no active libvirtd systemd unit` veya libvirt servisi başlamıyor | Modüler libvirt servisi etkin değil; OpenShift Local'ın düzeltme adımı eski `libvirtd`'yi başlatmaya çalışıyor | `sudo systemctl enable --now virtqemud.socket` (D.4), sonra `crc setup`. Paket eksikse `sudo dnf -y install libvirt libvirt-daemon-kvm qemu-kvm` |
| `crc setup` bundle indirirken kesildi | Ağ kesintisi, Cloud Shell/SSH oturumu kapandı | `crc setup`'ı tekrar çalıştırın. Uzun işlemleri `tmux` gibi bir oturum yöneticisinde çalıştırmak bağlantı kopmasına karşı korur (`sudo dnf -y install tmux`) |
| `crc start` zaman aşımı, Operator'lar hazır olmuyor | İç içe sanallaştırma yavaşlığı, bellek yetersizliği | Bekleyip `crc status` ile bakın; `crc stop` ve `crc start` deneyin. `free -h` ile host belleğini kontrol edin. Son çare: `crc delete -f` ve `crc start` (instance içindeki her şey silinir) |
| `crc status`: `OpenShift: Unreachable`, özellikle SSH oturumu kapandıktan sonra | `crc daemon` kullanıcı servisi durdu (linger kapalı) | `loginctl show-user "$USER" --property=Linger` → `yes` değilse `sudo loginctl enable-linger "$USER"`. Sonra `crc stop` ve `crc start`. Kullanıcı ağ kipinde benzer bir sorun açık olarak izleniyor: crc-org/crc#4730 |
| Sürüm geçişinden sonra `crc start` eski sürümü başlatıyor veya hata veriyor | Eski instance silinmedi veya `crc` bağlantısı yanlış programı gösteriyor | `ls -l ~/.local/bin/crc` ve `crc version`; H.5'i baştan uygulayın (`crc delete -f` → `ln -sfn` → `crc setup` → `crc start`) |
| Mac'te `oc`: `lookup api.crc.testing: no such host` | `HTTPS_PROXY` ayarlı değil, `socks5` yazılmış (`socks5h` olmalı) veya tünel kapalı | `echo $HTTPS_PROXY` ile kontrol edin; tünel penceresinin açık olduğundan emin olun. Olmazsa G.4'teki yedek yol |
| Mac'te `oc`: sürüm uyarısı veya beklenmedik davranış | Mac'teki `oc` sürümü cluster sürümüyle eşleşmiyor | `ln -sfn ~/bin/oc-SURUM ~/bin/oc` ile eşleşen sürüme geçin (G.3) |
| Tünel: `bind [127.0.0.1]:1080: Address already in use` | Başka bir tünel zaten açık | `lsof -i :1080` ile bulup kapatın veya başka port kullanın (her yerde aynı portu yazın) |
| `gcloud compute ssh ... --tunnel-through-iap`: IAP hatası `4003`, özellikle `sudo reboot` veya VM başlatıldıktan hemen sonra | VM henüz SSH bağlantısı kabul edecek kadar açılmadı. IAP SSS'si 4003'ü bağlantı veya güvenlik duvarı sorunu olarak tanımlar: VM'deki sürecin çalışıp ilgili portu dinlediğini ve güvenlik duvarının o porta izin verdiğini kontrol edin der (<https://docs.cloud.google.com/iap/docs/faq>, 2026-12-07) | Yaklaşık 1 dakika bekleyip aynı komutu tekrar çalıştırın (gerçek çalıştırmada bu yeterli oldu). Sürerse VM'in `RUNNING` olduğunu (`gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="value(status)"`) ve B.1'deki IAP kuralının durduğunu kontrol edin |
| Mac'ten `ssh`: `Connection timed out` | VM durmuş, VM'in IP'si değişmiş veya ev IP'niz değişmiş | VM'in `RUNNING` olduğunu ve IP'sini kontrol edin (H.1); güvenlik duvarı kuralındaki IP'nizi güncelleyin (G.2 Yol A, adım 3) |
| Mac'ten `ssh`: `Permission denied (publickey)` | Anahtar eklenmemiş veya kullanıcı adı yanlış | G.2 Yol A adım 2'yi tekrarlayın; `User` satırı VM'deki `whoami` ile aynı olmalı |
| Tarayıcı: "Server not found" | Proxy ayarlı değil veya "Proxy DNS" işaretsiz | G.5 adımlarını kontrol edin |
| Kendi uygulamanızın Route adresi Mac'ten açılmıyor | Route adı VM'de çözülemiyor | VM'de `getent hosts ROUTE_ADI` deneyin. Boşsa VM'e elle ekleyin: `echo "127.0.0.1 ROUTE_ADI" \| sudo tee -a /etc/hosts`. (OpenShift Local'ın user-mode ağ kipinde Route adlarını host'un `/etc/hosts` dosyasına otomatik eklediği kaynak koddan anlaşılıyor; bu kurulumda doğrulanmalı) |
| `x509: certificate has expired` | Bundle sertifikaları sürümün yayınından 1 yıl sonra dolar (2.64.0 için ~2027-09, 2.65.0 için ~2027-11) | Önce `crc start`'ı bekleyin; otomatik yenileme 5 dakikaya kadar sürebilir. Yenilenmezse resmî prosedür: verilerinizi kaydedin, `crc delete`, yeni `crc` sürümü, `crc setup`, `crc start` |
| `No space left on device` veya `crc status`'ta disk dolu | GCP diski veya CRC diski doldu | Host'ta `df -h /` ve `du -sh ~/.crc/cache`; kullanmadığınız sürümün önbelleğini silin (H.5); cluster'da kullanılmayan project'leri silin |
| VM her gün 23:00 civarı veya 8 saat sonra kendiliğinden durdu | Faz C zamanlaması veya Faz B çalışma süresi sınırı | Beklenen davranış. Yeniden başlatın (H.1) |
| Spot VM beklenmedik anda durdu | Preemption | H.4 |
| Bütçe uyarısı e-postası geldi | Harcama eşiğe ulaştı | Billing → Reports'ta kaynağı bulun; açık kalan VM var mı bakın (`gcloud compute instances list`) |

---

## Faz J — Tam temizlik ve faturalandırma kontrolü

**Ne ve neden:** Kursu bitirdiğinizde veya ortamı bir süre kullanmayacağınızda, faturalandırılan **hiçbir şey** kalmamalıdır. VM durdurulmuş olsa da disk ücreti işlemeye devam eder; tek gerçek temizlik silmektir. RHEL BYOS kullandıysanız sistemin Red Hat kaydını da kaldırırsınız; aksi halde silinmiş VM, Developer Subscription'ın 16 sistem hakkından birini işgal etmeye devam eder.

> **Uyarı — Yıkıcı adımlar:** Bu fazdaki komutlar geri alınamaz. CRC instance'ı, GCP VM'i ve diski içindeki **her şeyle birlikte** silinir. Saklamak istediğiniz YAML dosyalarını, notları ve temizlenmiş kanıtları önce kendi bilgisayarınıza veya repoya alın.

### J.1 VM içinde

VM'de:

```bash
crc delete -f
crc cleanup
shred -u ~/pull-secret.txt
```

Yalnızca BYOS yolunda (D.3'te kayıt yaptıysanız):

```bash
sudo subscription-manager unregister
```

- `crc delete -f`: CRC instance'ını onay sormadan siler (`-f` = force). VM'i tümüyle sileceğiniz için isteğe bağlıdır.
- `crc cleanup`: `crc setup`'ın host'ta yaptığı yapılandırma değişikliklerini geri alır. VM'i tümüyle sileceğiniz için isteğe bağlıdır.
- `shred -u`: Pull secret dosyasının içeriğini üzerine yazarak siler.
- `subscription-manager unregister`: **RHEL BYOS'ta zorunlu.** Sistemin Red Hat kaydını kaldırır, abonelik hakkınızı serbest bırakır. Ana yoldaki RHEL PAYG imajında ve CentOS Stream'de kayıt yapılmadığı için bu komutu atlayın; PAYG lisansı VM silinince kendiliğinden biter.

VM'e artık erişemiyorsanız (ör. önce sildiyseniz), kaydı Red Hat Customer Portal'daki sistem listesinden kaldırın (menü yolu doğrulanmalı).

### J.2 Google Cloud kaynaklarını silin (Cloud Shell'de)

```bash
source ~/crc-env.sh
gcloud compute instances delete "$VM_NAME" --zone="$ZONE"
gcloud compute resource-policies delete crc-host-auto-stop --region="$REGION"
gcloud compute firewall-rules delete crc-host-allow-ssh
gcloud compute firewall-rules delete crc-host-allow-ssh-mac
```

- `instances delete`: VM'i siler. Önyükleme diski varsayılan olarak VM ile birlikte silinir. Onay ister.
- `resource-policies delete`: Faz C'deki zamanlamayı siler (VM silindikten sonra artık bağlı değildir).
- `firewall-rules delete`: Faz B ve G'de oluşturduğunuz kuralları siler. Yol A'yı kullanmadıysanız son satır "not found" hatası verir; bu normaldir.

Hizmet hesabına verdiğiniz rolü de geri alın:

```bash
export PROJECT_NUMBER="$(gcloud projects describe "$PROJECT_ID" --format='value(projectNumber)')"
gcloud projects remove-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:service-${PROJECT_NUMBER}@compute-system.iam.gserviceaccount.com" \
  --role="roles/compute.instanceAdmin.v1" \
  --condition=None
```

**Betikle:**

```bash
./99-delete-vm.sh
./99-delete-vm.sh --yes --delete-firewall --delete-schedule
```

- Seçeneksiz: Neyin silineceğini ve neyin ücretlenmeye devam edeceğini gösterir.
- `--yes`: Sizden **VM'in adını yazmanızı** ister; sonra VM'i (ve onunla oluşturulan diski) siler.
- `--delete-firewall`: `crc-host-allow-ssh` kuralını da siler. Yol A'da elle oluşturduğunuz `crc-host-allow-ssh-mac` kuralını betik bilmez; onu J.2'deki komutla siz silin.
- `--delete-schedule`: Faz C zamanlamasını da siler.
- Betik sonunda ücretlenebilecek artıkları listeler: bağlı olmayan diskler, ayrılmış statik IP'ler, snapshot'lar, özel imajlar ve machine image'lar.
- Hizmet hesabı rolünü geri alma ve Red Hat kaydının kaldırılması (J.1) betiğe dahil değildir.

### J.3 Hiçbir şey kalmadığını doğrulayın (Cloud Shell'de)

```bash
gcloud compute instances list
gcloud compute disks list
gcloud compute addresses list
gcloud compute snapshots list
gcloud compute images list --no-standard-images
gcloud compute resource-policies list
gcloud compute firewall-rules list --filter="name~crc-host"
```

**Örnek çıktı:**

```text
Listed 0 items.
Listed 0 items.
Listed 0 items.
Listed 0 items.
Listed 0 items.
Listed 0 items.
Listed 0 items.
```

Beklenen: Her komut boş liste döndürür. `disks list` boş değilse VM silinirken diskin korunduğu anlamına gelir; `gcloud compute disks delete DISK_ADI --zone="$ZONE"` ile silin. `addresses list` boş değilse statik IP ayrılmış demektir; `gcloud compute addresses delete ADRES_ADI --region="$REGION"` ile silin.

Faturalandırma kontrolü: Console'da **Billing** → **Reports** sayfasında projeyi seçin. Ücretler gecikmeli yansır; 1–2 gün sonra günlük harcamanın sıfıra indiğini tekrar kontrol edin.

### J.4 Projeyi kapatma (isteğe bağlı)

Projeyi tümüyle kapatmak, içinde unutulmuş bir kaynak kalma ihtimalini de ortadan kaldırır.

> **Uyarı — Yıkıcı adım:** Proje kapatıldığında içindeki tüm kaynaklar durdurulur ve proje silinmek üzere işaretlenir. Google Cloud kapatılan projeyi belirli bir süre (genellikle 30 gün) geri yüklenebilir tutar, sonra kalıcı olarak siler. Proje kimliği bir daha kullanılamaz.

```bash
gcloud projects delete "$PROJECT_ID"
```

Bütçe uyarısını faturalandırma hesabında tutabilir veya **Budgets & alerts** sayfasından silebilirsiniz. Red Hat Cloud Access sağlayıcı kaydı ve Google Grubu ücret doğurmaz; ileride yeniden kullanmak için bırakabilirsiniz.

### J.5 Kendi bilgisayarınızda

- `~/.ssh/config` içindeki `crc-gcp` bloğunu silin; anahtarı artık kullanmayacaksanız `rm ~/.ssh/crc-gcp ~/.ssh/crc-gcp.pub`.
- `oc` kayıtlarını temizleyin: `oc config get-contexts` ile `api-crc-testing` içeren bağlamları bulun, `oc config delete-context BAGLAM_ADI` ile silin.
- Firefox proxy ayarını **No proxy** yapın; Chrome için `rm -rf ~/.crc-chrome-profile`.
- Mac'e indirdiğiniz pull secret dosyasını silin.
- Cloud Shell'de: `rm -f ~/crc-env.sh ~/mac-ssh-key.txt ~/pull-secret.txt`.

---

## Ek A — Yedek yollar: RHEL 9 ve CentOS Stream

Ana yol (RHEL 10 PAYG) çalışmazsa veya RHEL lisans ücreti ödemek istemiyorsanız aşağıdaki yollardan birini kullanın. **Rehberin geri kalanı aynıdır;** yalnızca aşağıdaki farklar uygulanır.

| Sıra | Yol | Ne zaman | `~/crc-env.sh` değerleri | Farklar |
|---|---|---|---|---|
| 1 | **RHEL 9** (PAYG veya BYOS) | RHEL 10'da `crc setup`/`crc start` başarısız olduysa | PAYG: `IMAGE_PROJECT="rhel-cloud"`, `IMAGE_FAMILY="rhel-9"`. BYOS: `IMAGE_PROJECT="rhel-byos-cloud"`, `IMAGE_FAMILY` = B.0'da `name~rhel-9` süzgeciyle bulduğunuz aile (Google'ın dokümanındaki örnek ad `rhel-9-byos`) | PAYG'de fark yok (kayıt yok, lisans ücreti var). BYOS'ta A.3 ve D.3'teki kayıt yapılır. RHEL 9 da modüler libvirt servislerini kullanır |
| 2 | **CentOS Stream 9** | Lisans ücreti ödemek istemiyorsanız (hesap bağlama da yok) veya RHEL yolları başarısızsa | `IMAGE_PROJECT="centos-cloud"`, `IMAGE_FAMILY="centos-stream-9"` | Faz A.3 atlanır; D.3 (Red Hat kaydı) ve J.1'deki `unregister` atlanır. Google Cloud imajının destek sonu 2027-05-31'dir |
| 3 | **CentOS Stream 10** | Yalnızca diğerleri başarısızsa | `IMAGE_PROJECT="centos-cloud"`, `IMAGE_FAMILY="centos-stream-10"` | CentOS Stream 9 ile aynı farklar. OpenShift Local'ın resmî listesi "CentOS 8 ve 9" dediği için host desteği doğrulanmalı; x86-64-v3 gerektirir (N2 karşılar) |

Yol değiştirmek için mevcut VM'i silin (J.1 + J.2; RHEL BYOS'tan çıkıyorsanız önce `unregister`), `~/crc-env.sh` dosyasındaki iki değeri değiştirin, `source ~/crc-env.sh` çalıştırın ve Faz B.3'ten devam edin. Betiklerle çalışıyorsanız aynı değerleri `config.env` içindeki `IMAGE_PROJECT` ve `IMAGE_FAMILY` alanlarına yazın.

> **Not:** Google Cloud'un `rhel-cloud` projesindeki RHEL imajları (`rhel-10`, `rhel-9`) **ücretli (premium)** imajlardır: 8 veya daha az vCPU'lu VM'de vCPU başına saatte 0.0144 USD, yani bu rehberdeki 8 vCPU'luk VM için saatte ≈ 0.1152 USD ek ücret (<https://cloud.google.com/compute/disks-image-pricing>, 2026-12-07). Kayıt ve hesap bağlama gerektirmezler; bu rehber hızlı başlangıç için `rhel-10`'u ana yol olarak kullanır. Bu imajların OpenShift Local'ın "Customer Portal'a kayıtlı host" şartını resmî olarak nasıl karşıladığı doğrulanmadı; `crc setup` gerçek çalıştırmada bu konuda hata vermedi.

---

## Ek B — Bu ortamda hangi lablar çalışır

Kurs hem OpenShift 4.22 hem 5.0 öğretir. Bir lab hangi sürüm için yazıldıysa o sürümün cluster'ını çalıştırın (H.5); labın başlığında hedef sürüm belirtilir.

| Modül / lab | Durum | Not |
|---|---|---|
| M06 — LAB-06-01 … LAB-06-06 | Çalışır | `developer` kullanıcısıyla. LAB-06-03'te proje oluşturma burada tam yapılabilir |
| M06 — LAB-06-07 (OpenShift Local'e ilk bağlantı) | Çalışır, bu ortam için yazıldı | Bu rehberin Faz G ve H'sine dayanır |
| M07 — LAB-07-01 … LAB-07-07 | Çalışır | Route adreslerine Mac'ten SOCKS tüneliyle erişilir (Faz G.5). Route adının VM'de çözüldüğünü kontrol edin (Faz I) |
| M08 — LAB-08-01, 02, 03, 05, 06, 07 | Çalışır | PVC'ler OpenShift Local'ın yerel depolamasıyla karşılanır |
| M08 — LAB-08-04 (HPA) | Koşullu | HPA için kaynak metrikleri gerekir. İzleme kapalıyken metriklerin olup olmadığı doğrulanmalı; gerekirse `enable-cluster-monitoring true` (sonradan kapatılamaz) |
| M09, M10 (tek node'da yapılabilen kısımlar) | Kısmen | Çok node'lu konular anlatılır, uygulanamaz |
| M14, M15 (tek node'da yapılabilen kısımlar) | Kısmen | |
| M28, M29 (hafif lablar) | Kısmen | Operator kurulumu kaynak ister; 24 GiB ile doğrulanmalı |
| M18 (kurulum), M19 (yaşam döngüsü, yükseltme) | Çalışmaz | OpenShift Local'da yükseltme yolu yok; kurulum yöntemi farklı. 4.22 → 5.0 farkını bu ortamda iki ayrı cluster kurarak *karşılaştırabilirsiniz*, ama yükseltme işlemi yapılamaz |
| Machine API, autoscaler, çok node, HA | Çalışmaz | İlgili Operator'lar kapalı; tek node |
| Seviye 3 VM lablar (M22–M26, VM-01…VM-30) | Çalışmaz | OpenShift Virtualization burada üç kat iç içe sanallaştırma gerektirir |

> **Not:** GCP VM'inin kendisi (RHEL 10) RHCSA tarzı Linux yönetim alıştırmaları ve Seviye 0 container alıştırmaları için de kullanılabilir. Ancak CRC'nin kullandığı libvirt ve ağ ayarlarını bozmamak için host'ta deneysel ağ ve sanallaştırma değişiklikleri yapmayın; bu tür alıştırmalar için ayrı bir VM daha güvenlidir.

---

## Eğitmen Notu

**Ne zaman bu ortam:** Donanımı OpenShift Local'a yetmeyen öğrenciler için ücretli bir seçenektir. Seviye 1 lablarının hepsi ücretsiz Developer Sandbox (ENV-00) ile de yapılabilir; hiçbir öğrenciyi bu ortama zorlamayın.

**Öğrenci başına maliyet:** Her öğrenciye kendi projesi ve kendi VM'i gerekir. 6 saatlik bir ders gününde europe-west1 on-demand, RHEL 10 PAYG ile ≈ 3.29 USD (lisans ücretsiz imajla ≈ 2.59 USD; Spot yalnızca ücretli hesapta, ≈ 0.59 USD + varsa lisans), artı VM durdurulmuşken ≈ 15 USD/ay disk (150 GB; tek sürüm yeterliyse 100 GB ile ≈ 10 USD/ay). 5 günlük bir Seviye 1 bloğu, VM her akşam durdurulursa öğrenci başına kabaca 16 USD (PAYG, on-demand) + disk eder; 2026-12-07 fiyatlarıyla tahmindir, güncel fiyatla yeniden hesaplayın.

**Ücretsiz deneme kullanan öğrenciler:** Spot VM oluşturamazlar (`PREEMPTIBLE_CPUS = 0`) ve toplam 16 vCPU ile sınırlıdırlar (gerçek çalıştırma, 2026-12-07). Varsayılan ayarlarla kurulan bütçe kredi yüzünden hiç uyarmaz; Maliyet bölümündeki "krediler hariç, özel dönemli" bütçeyi kurdurun.

**Kim öder:** Ders öncesinde netleştirin: öğrencinin kendi ücretsiz deneme kredisi mi, kurumun faturalandırma hesabı mı? Kurum öderse her öğrenci projesine bütçe uyarısı kurun ve kurs sonunda projeleri kapatın. Ücretli kaynak açmak için yetki ve bütçe onayı yazılı olmalıdır.

**Red Hat hesapları:** Her öğrencinin pull secret için kendi Red Hat hesabı olmalıdır. Ana yol (RHEL 10 PAYG) başka bir Red Hat hazırlığı istemez; ders günü hemen başlanabilir. İsteğe bağlı BYOS yolunu seçen öğrenci kendi Developer Subscription'ını, kendi Google Grubunu ve kendi Cloud Access bağlantısını kullanır; bağlantının etkinleşmesi 3–4 saat sürebildiği için A.3'ü **ders öncesinde** yapmalıdır. Lisans ücreti ödemek istemeyen öğrenciyi CentOS Stream 9 yedek yoluna (Ek A) yönlendirebilirsiniz.

**Spot mı on-demand mı:** Ücretsiz denemede Spot yoktur. Ücretli hesapta evde pratik ve hazırlık için Spot önerilebilir. Canlı derste on-demand kullanın: Spot kesintisi bir öğrencinin cluster'ını ders ortasında bozabilir.

**Paylaşımlı VM uygun değildir:** OpenShift Local tek kullanıcılı bir geliştirici aracıdır; bakımcılar çok geliştiricili kullanım için tam OpenShift kurulumunu önerir. Bir VM'de aynı anda tek instance çalışır; tek cluster'ı paylaşmak ise `kubeadmin` parolasını paylaşmak demektir. Paylaşımlı ortam gerekiyorsa ENV-04/ENV-07 gibi gerçek bir cluster ve öğrenci başına namespace + kota kullanın.

**İki sürüm:** Sınıfta aynı gün hem 4.22 hem 5.0 labı yaptırmayın; geçiş (H.5) cluster silip yeniden kurmak demektir ve iç içe sanallaştırmada uzun sürer. Gün başında hedef sürümü duyurun.

**Ders öncesi hazırlık:** Kurulumu (Faz A–F) derse bırakmayın; ilk kurulum, çoğu bekleme olmak üzere 2–3 saat sürebilir (tahmin); BYOS yolunda buna Cloud Access beklemesi eklenir. Öğrencilerden ders öncesinde Faz F doğrulamasının çıktısını (parola, proje kimliği ve IP'ler maskelenmiş) isteyin. Kota sorununu erken yakalamak için Faz A.7'yi ilk gün yaptırın.

**Sık karşılaşılan öğrenci hataları:**

- `--enable-nested-virtualization` bayrağını unutmak veya E2 makine seçmek → `vmx` 0 çıkar.
- BYOS yolunda Cloud Access beklenmeden VM oluşturmaya çalışmak → imaj bulunamadı. (PAYG ana yolunda bu sorun yoktur.)
- BYOS yolunda RHEL kaydını (D.3) atlamak → `dnf` depo bulamaz. Tersi de hatadır: PAYG VM'i `subscription-manager` ile kaydetmeye çalışmak.
- Ücretsiz denemede Spot VM komutunu denemek → kota hatası (`PREEMPTIBLE_CPUS = 0`).
- Bütçeyi varsayılan ayarlarla (krediler dahil) kurmak → ücretsiz denemede hiç uyarı gelmez.
- `sudo reboot` sonrası hemen bağlanmaya çalışıp IAP 4003 hatasında takılmak → 1 dakika bekleyip tekrar deneyin.
- D.5'teki yeniden bağlanmayı atlamak → `crc setup` libvirt grubu hatası.
- Cloud Shell'de `source ~/crc-env.sh` çalıştırmadan komut girmek → boş değişkenler, "zone gerekli" hataları.
- `socks5` yazmak (`socks5h` yerine) veya Firefox'ta "Proxy DNS" kutusunu işaretlememek.
- Sürüm geçişinde `crc delete` yapmadan diğer `crc` programını çalıştırmak.
- Akşam `crc stop` yapmadan VM'i kapatmak veya VM'i hiç kapatmamak. Her lab sonunda "VM'i durdurun" hatırlatması yapın.
- Pull secret'ı sohbet kanalına veya ekran görüntüsüne koymak.

**Ders sonrası sıfırlama:** Kurs bitince her öğrenciye Faz J'yi uygulatın (RHEL BYOS'ta `unregister` dahil) ve J.3 çıktısını (boş listeler) teslim aldırın.

## Doğrulama durumu

**Durum: `DOCUMENTED` (kısmen çalıştırıldı).** Bu rehber resmî dokümanlara ve kaynak koda dayanarak yazıldı. `FUNCTIONALLY_VERIFIED` **değildir**: uçtan uca çalıştırılmadı ve gerçek çıktılar henüz `evidence/` altına kaydedilmedi. Rehberdeki çıktı blokları **örnek çıktıdır**; bazıları gerçek çalıştırmadaki değerlerle güncellendi ve bu, bloğun başlığında belirtildi.

**2026-12-07 tarihli gerçek çalıştırma (ücretsiz deneme projesi):**

| Faz | Durum | Gözlem |
|---|---|---|
| A — Proje, gcloud, kota, bütçe | Çalıştırıldı | Kotalar: `CPUS_ALL_REGIONS` 16, `PREEMPTIBLE_CPUS` 0 (Spot yok). Bütçe: proje kapsamlı, `EXCLUDE_ALL_CREDITS`, deneme süresini kapsayan özel dönem. A.3 (Cloud Access) yapılmadı |
| B — VM | Çalıştırıldı | `n2-standard-8`, `europe-west1-b`, 150 GB `pd-balanced`, iç içe sanallaştırma açık; RHEL 10 PAYG (`rhel-cloud` / `rhel-10`). BYOS imajları erişilebilir değildi (Cloud Access yok). Projede `default-allow-ssh` (0.0.0.0/0) kuralı hazır vardı |
| C — Otomatik durdurma | Çalıştırıldı | Rol, zamanlama ve VM bağlantısı oluşturuldu |
| D — Host hazırlığı | Çalıştırıldı | RHEL 10.3; kök dosya sistemi kendiliğinden 150 GB; `vmx\|svm` sayısı 16; x86-64-v3 destekleniyor. PAYG'de kayıt yapılmadı (RHUI). `sudo reboot` sonrası ilk IAP bağlantısı 4003 verdi, ~1 dakika sonra bağlandı |
| E — OpenShift Local ve `crc setup` | Çalıştırıldı | 2.65.0 (OpenShift 5.0.0) ve 2.64.0 (OpenShift 4.22.14) yan yana kuruldu; `crc setup` "Your system is correctly setup for using CRC" ile bitti. Bir sürümün önbelleği ≈ 25 GB; toplam disk kullanımı 32 / 150 GB |
| F–H — `crc start`, giriş, günlük düzen, sürüm geçişi | **Çalıştırılmadı** | Pull secret bekleniyor |
| I, J | Çalıştırılmadı | — |

Rehberi uygulayan kişi (kursun sahibi):

1. Her fazın komutlarını çalıştırır, karşılaştığı sorunları ve süreleri [field-notes.md](field-notes.md) dosyasına yazar.
2. Gerçek çıktıları **temizleyerek** (proje kimliği, proje numarası, grup e-postası, IP adresleri, kullanıcı adı, Red Hat sistem kimliği, `kubeadmin` parolası, token'lar, pull secret maskelenmiş) `evidence/ENV-01-gcp/` altına kaydeder.
3. Bu iki adımdan sonra rehberin durumu güncellenebilir. Örnek çıktılar gerçek çıktılarla değiştirilir.

Bu rehberde "doğrulanmalı" olarak işaretlenen noktalar:

- **RHEL 10'un OpenShift Local host'u olarak `crc start` ile çalışması** (resmî sayfalar RHEL 10'u adıyla anmıyor; `crc setup` gerçek çalıştırmada geçti); CentOS Stream 10 host desteği.
- (İsteğe bağlı BYOS yolu) RHEL 10 BYOS imajının `rhel-byos-cloud` içindeki adı ve aile adı (`rhel-10-byos` varsayımı); Developer Subscription ile Cloud Access → Google Grubu → BYOS imajı akışının uçtan uca çalışması; Cloud Access ürün listesindeki görünüm.
- (İsteğe bağlı BYOS yolu) `subscription-manager register` sonrası ayrıca abonelik eklemenin gerekmemesi (Simple Content Access); `subscription-manager` / `rhc` tercihi; Customer Portal'da sistem kaydı kaldırma menü yolu.
- `crc setup`'ın modüler libvirt (`virtqemud`) ile ayrıntılı davranışı (gerçek çalıştırmada `crc setup` başarıyla bitti; ön kontrol çıktısı kaydedilmedi).
- İki OpenShift Local sürümünün `crc config` ayarlarını ortak kullanması, `crc daemon` servisinin `crc setup` ile doğru programa yeniden bağlanması; `~/.crc/cache` içindeki dosya ve klasör adları.
- İkinci sürümün önbellek boyutu ve 150 GB disk hesabının çalışan cluster ile yeterliliği (bir sürümün önbelleği ≈ 25 GB ölçüldü; tek sürüm için 100 GB + `disk-size 60`).
- IAP üzerinden SSH için IAP API'sinin etkinleştirilmesinin gerekip gerekmediği.
- `loginctl enable-linger`'ın bu kurulumda gerekli olup olmadığı.
- `oc`'un `socks5h://` vekil sunucusuyla tüm giriş akışında (OAuth dahil) çalışması; Chrome'un SOCKS5 ad çözümlemesi.
- `oc config set-cluster --proxy-url` bayrağı ve cluster kayıt adı.
- User-mode ağ kipinde kullanıcı Route adlarının host'un `/etc/hosts` dosyasına otomatik eklenmesi (kaynak koddan çıkarıldı).
- `crc-admin` / `crc-developer` bağlam adları; örnek çıktılardaki biçimler.
- Ücretsiz deneme kotalarının (16 / 0) tüm deneme hesaplarında aynı olup olmadığı (resmî dokümanda yazmıyor; yalnızca bir projede gözlendi).
- Console'daki bütçe Scope adımında kredi kutularının adı (**Credits** / **Savings**, **Promotions**); `gcloud billing budgets create` için `--start-date` / `--end-date` tarih biçimi (başvuru biçimi belirtmiyor; `YYYY-AA-GG` gerçek çalıştırmada `update` ile kullanıldı).
- Sürekli kullanım indiriminin RHEL lisans ücretine uygulanmadığı varsayımı.
- Compute Engine'in "spend cap" bütçe türüne uygunluğu.
- Pull secret sayfasındaki düğme adları.
- PAYG RHEL imajlarının OpenShift Local'ın "Customer Portal'a kayıtlı host" şartını resmî olarak karşılayıp karşılamadığı.
- LAB-08-04 (HPA) için izlemenin gerekip gerekmediği.

## Kaynaklar

Tümü 2026-12-07 tarihinde erişildi. Tam liste: `docs/references.md`.

**OpenShift Local**

- Kurulum, gereksinimler, yükseltme prosedürü, iç içe sanallaştırma ifadesi: <https://crc.dev/docs/installing/>
- Upstream doküman kaynağı (ağ, izleme, sorun giderme, sertifika süresi): <https://github.com/crc-org/docs/tree/main/modules/ROOT/pages>
- 2.65.0 / 2.64.0 sürümleri: <https://github.com/crc-org/crc/releases/tag/v2.65.0>, <https://github.com/crc-org/crc/releases/tag/v2.64.0>
- İndirme ve SHA256: <https://developers.redhat.com/content-gateway/rest/mirror/pub/cgw/crc/2.65.0/sha256sum.txt>, <https://developers.redhat.com/content-gateway/rest/mirror/pub/cgw/crc/2.64.0/sha256sum.txt>
- Bundle aynası (boyutlar): <https://mirror.openshift.com/pub/openshift-v4/clients/crc/bundles/openshift/5.0.0/>, <https://mirror.openshift.com/pub/openshift-v4/clients/crc/bundles/openshift/4.22.14/>
- Ayarlar ve varsayılanlar (kaynak kodu): <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/config/settings.go>
- Linux ön kontrolleri, libvirt servis kontrolü (kaynak kodu): <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/preflight/preflight_checks_linux.go>
- User-mode ağda `/etc/hosts` davranışı (kaynak kodu): <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/services/dns/dns.go>
- Bulut VM'leri ve iç içe kullanım: <https://github.com/crc-org/crc/issues/4909>
- Uzak kullanımda `loginctl enable-linger`: <https://github.com/crc-org/crc/issues/2690>
- User-mode ağda "Unreachable" sorunu: <https://github.com/crc-org/crc/issues/4730>
- `oc` istemci aynası: <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/>

**Red Hat Enterprise Linux**

- Developer Subscription for Individuals SSS: <https://developers.redhat.com/articles/faqs-no-cost-red-hat-enterprise-linux>
- RHEL 10.0 sürüm notları (x86-64-v3, `libvirtd` kullanımdan kaldırılması, modüler daemon SELinux bilinen sorunu): <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html-single/10.0_release_notes/index>
- x86-64-v3 gereksinimi (bilgi bankası): <https://access.redhat.com/solutions/7066628>
- EX200 (RHCSA) sınav sayfası: <https://www.redhat.com/en/services/training/ex200-red-hat-certified-system-administrator-rhcsa-exam>

**Google Cloud**

- İç içe sanallaştırma: <https://docs.cloud.google.com/compute/docs/instances/nested-virtualization/overview>, <https://docs.cloud.google.com/compute/docs/instances/nested-virtualization/enabling>
- `gcloud compute instances create`: <https://docs.cloud.google.com/sdk/gcloud/reference/compute/instances/create>
- Spot VM: <https://docs.cloud.google.com/compute/docs/instances/spot>
- Çalışma süresi sınırı: <https://docs.cloud.google.com/compute/docs/instances/limit-vm-runtime>
- Örnek zamanlaması: <https://docs.cloud.google.com/compute/docs/instances/schedule-instance-start-stop>
- Hizmet hesapları (Compute Engine Service Agent): <https://docs.cloud.google.com/iam/docs/service-agents>
- IAP ile SSH: <https://docs.cloud.google.com/iap/docs/using-tcp-forwarding>
- İşletim sistemi imajları (RHEL, CentOS Stream aileleri, RHEL 10 hariç tutulan seriler, BYOS lisansları): <https://docs.cloud.google.com/compute/docs/images/os-details>
- RHEL BYOS ve Cloud Access: <https://docs.cloud.google.com/compute/docs/instances/create-rhel-byos-vm>
- Bütçe ve uyarılar (kredilerin uyarıya etkisi, özel dönem): <https://docs.cloud.google.com/billing/docs/how-to/budgets>
- `gcloud billing budgets create`: <https://docs.cloud.google.com/sdk/gcloud/reference/billing/budgets/create>
- IAP hata kodları (4003): <https://docs.cloud.google.com/iap/docs/faq>
- Spot VM ve preemptible kota: <https://docs.cloud.google.com/compute/resource-usage>
- Cloud Shell sınırları: <https://docs.cloud.google.com/shell/docs/quotas-limits>
- Ücretsiz deneme: <https://docs.cloud.google.com/free/docs/free-cloud-features>
- Fiyatlar: <https://cloud.google.com/products/compute/pricing/general-purpose>, <https://cloud.google.com/spot-vms/pricing>, <https://cloud.google.com/compute/disks-image-pricing> (RHEL premium imaj: 8 vCPU'ya kadar vCPU başına 0.0144 USD/saat, Spot indirimi yok), <https://cloud.google.com/vpc/network-pricing>

**Kubernetes**

- SSH SOCKS5 tüneli ile API erişimi: <https://kubernetes.io/docs/tasks/extend-kubernetes/socks5-proxy-access-api/>
