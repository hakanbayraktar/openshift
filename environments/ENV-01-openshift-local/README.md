# ENV-01 — OpenShift Local

Bu sayfa, kursta kullanılan **ENV-01 (OpenShift Local)** ortam profilini tanıtır: ne işe yaradığını, hangi varyantlarının olduğunu, donanım gereksinimlerini, destek durumunu, maliyetini, hangi modüllerde kullanıldığını ve sınırlarını anlatır. Kurulum adımları ayrı rehberlerdedir.

> **Doğrulama durumu:** `DOCUMENTED` (kısmen çalıştırıldı) — Varyant B'nin Faz A–E adımları 2026-12-07 tarihinde bir Google Cloud ücretsiz deneme projesinde gerçekten uygulandı (VM oluşturma, host hazırlığı, iki OpenShift Local sürümünün kurulumu ve `crc setup`). `crc start` ve sonrası (Faz F–H) henüz çalıştırılmadı. Profil `FUNCTIONALLY_VERIFIED` değildir; kanıtlar `evidence/ENV-01-gcp/` altına eklendiğinde durum güncellenecek.

## İçindekiler

- [1. Amaç](#1-amaç)
- [2. Varyantlar](#2-varyantlar)
- [3. Gereksinimler](#3-gereksinimler)
- [4. Destek durumu](#4-destek-durumu)
- [5. Mimari](#5-mimari)
- [6. Maliyet modeli](#6-maliyet-modeli)
- [7. Bu ortamı kullanan modüller ve lablar](#7-bu-ortamı-kullanan-modüller-ve-lablar)
- [8. Sınırlar](#8-sınırlar)
- [9. Kurulum, doğrulama ve sorun giderme](#9-kurulum-doğrulama-ve-sorun-giderme)
- [10. Temizlik](#10-temizlik)
- [11. Eğitmen notu](#11-eğitmen-notu)
- [12. Kaynaklar](#12-kaynaklar)

## 1. Amaç

OpenShift Local (eski adıyla CodeReady Containers, kısaca **CRC**), tek bir bilgisayarda küçük bir sanal makine (virtual machine, VM) içinde **tek node'lu bir OpenShift cluster'ı** çalıştıran, Red Hat'in geliştirme ve test amaçlı aracıdır. Bu kursta ENV-01 şu amaçlarla kullanılır:

- OpenShift'i kendi kontrolünüzdeki bir cluster'da, **cluster-admin** yetkisiyle (`kubeadmin` kullanıcısı) denemek.
- Web Console, `oc` komut satırı aracı, project, Deployment, Service, Route, build ve kalıcı birim talebi (PersistentVolumeClaim, PVC) lablarını yapmak.
- Developer Sandbox (ENV-00) üzerinde yetki nedeniyle yapılamayan gözlemleri (node, cluster Operator'ları, cluster sürümü) yapabilmek.

OpenShift Local bir üretim (production) ortamı değildir ve gerçek bir OpenShift kurulumunun yerini tutmaz. Ayrıntılar [Bölüm 8](#8-sınırlar)'de.

## 2. Varyantlar

| Varyant | Nerede çalışır | Kimler için | Destek durumu | Rehber |
|---|---|---|---|---|
| **A — Güçlü dizüstü/masaüstü** | Kendi bilgisayarınız: Windows 11, macOS 15 Sequoia veya üstü, desteklenen Linux | Gereksinimleri karşılayan bilgisayarı olanlar | **Destekleniyor** (resmî gereksinimler karşılanıyorsa) | Ayrı rehber planlandı; şimdilik resmî kurulum sayfası: <https://crc.dev/docs/installing/> |
| **B — Google Cloud'da Linux VM** | Google Cloud Compute Engine üzerinde bir RHEL 10 VM'i (Google'ın kullandıkça öde (PAYG) imajı; isteğe bağlı BYOS), içinde iç içe sanallaştırma (nested virtualization) | Bilgisayarı yetersiz olanlar (ör. 8 GB bellekli Apple M1) | **Desteklenmiyor / deneysel** | [gcp-vm-install.md](gcp-vm-install.md) |

**Varyant A notları:**

- Apple silicon (M serisi) işlemcili Mac'lerde `openshift` ve `microshift` preset'leri desteklenir; `okd` preset'i desteklenmez. macOS 15 Sequoia'dan eski sürümlerde OpenShift Local çalışmaz.
- Windows'ta tam güncel Windows 11 gerekir; Windows Home sürümünde çalışmaz.
- Linux'ta resmî olarak desteklenen dağıtımlar RHEL, CentOS ve Fedora'dır (sürüm ayrıntısı aşağıdaki tabloda). Ubuntu ve Debian "desteklenmiyor" olarak listelenir.

**Varyant B notları:**

- Kursun sahibi ve donanımı yetersiz öğrenciler için ana yoldur. Ağır işin tamamı Google Cloud'daki VM'de yapılır; kendi bilgisayarınızda yalnızca bir SSH istemcisi, bir tarayıcı ve isteğe bağlı olarak `oc` bulunur.
- Host işletim sistemi: ana yol **RHEL 10 PAYG** (`rhel-cloud` / `rhel-10`): hesap bağlama ve `subscription-manager` kaydı gerekmez, paketler Google'ın RHUI depolarından gelir; Google, RHEL lisansını saatlik olarak faturaya ekler. RHCSA sınavı da RHEL 10 tabanlıdır. Lisans ücreti ödemek istemeyenler için isteğe bağlı yol **RHEL 10 BYOS**'tur (ücretsiz Red Hat Developer Subscription for Individuals + Red Hat Cloud Access bağlantısı; bağlantı kurulmadan BYOS imajlarına erişilemez). OpenShift Local dokümanı RHEL 10'u host olarak adıyla anmıyor; gerçek çalıştırmada `crc setup` RHEL 10.3 üzerinde başarıyla tamamlandı, `crc start` henüz denenmedi. Yedek sıra: RHEL 9 → CentOS Stream 9 → CentOS Stream 10. Gerekçeler ve CentOS Linux / CentOS Stream farkı: [gcp-vm-install.md, Host işletim sistemi seçimi](gcp-vm-install.md#host-işletim-sistemi-seçimi).
- Aynı VM'e iki OpenShift sürümü (4.22 ve 5.0) kurulabilir; aynı anda yalnızca biri çalışır.
- **Ücretlidir.** Google Cloud ücretsiz deneme kredisi (Free Trial) kullanılabilir ama sınırları vardır: gerçek çalıştırmadaki deneme projesinde toplam vCPU kotası 16, Spot (preemptible) vCPU kotası 0 idi, yani Spot VM kullanılamaz. Krediler dahil kurulan bir bütçe ücretsiz denemede uyarı göndermez; krediler hariç bir bütçe kurulmalıdır. Ayrıntı: [gcp-vm-install.md, maliyet bölümü](gcp-vm-install.md#maliyet).

## 3. Gereksinimler

Kaynak: `versions.yaml` (`openshift_local` girdisi) ve <https://crc.dev/docs/installing/>, doğrulama tarihi 2026-12-07.

### 3.1 Sürüm

Kurs hem OpenShift 4.22 hem OpenShift 5.0 öğretir; her OpenShift Local sürümü tek bir OpenShift sürümü paketler.

| Bileşen | Kursta sabitlenen değer |
|---|---|
| OpenShift Local 2.65.0 (yayın: 2026-11-13) | OpenShift **5.0.0**; sıkıştırılmış bundle 5,345,623,457 bayt |
| OpenShift Local 2.64.0 (yayın: 2026-09-24) | OpenShift **4.22.14**; sıkıştırılmış bundle 6,332,459,209 bayt |
| Sürümler arası geçiş | Mevcut instance silinir (`crc delete`), diğer `crc` programı seçilir, `crc setup` + `crc start`. Ayrıntı: [gcp-vm-install.md, Faz H.5](gcp-vm-install.md#h5-openshift-422-ile-50-arasında-geçiş) |
| Yükseltme | Desteklenen yerinde yükseltme yolu yok; yeni sürüm için instance silinip yeniden oluşturulur |
| Sertifika ömrü | Paket (bundle) içindeki sertifikalar sürümün yayınından 1 yıl sonra dolar; `crc start` gerektiğinde otomatik yeniler |

### 3.2 Preset başına asgari donanım

Preset (ön ayar), OpenShift Local'ın hangi platformu çalıştıracağını seçer.

| Preset | Asgari CPU | Asgari boş bellek | Asgari disk | Varsayılan bellek | Mimari | Pull secret gerekir mi? |
|---|---|---|---|---|---|---|
| `openshift` (bu kursta kullanılan) | 4 fiziksel çekirdek | 10.5 GB | 35 GB | 10752 MiB | AMD64, Intel 64, Apple silicon | Evet |
| `okd` | 4 fiziksel çekirdek | 10.5 GB | 35 GB | 10752 MiB | Yalnızca AMD64 / Intel 64 | Hayır |
| `microshift` | 2 fiziksel çekirdek | 4 GB | 35 GB | 4096 MiB | AMD64, Intel 64, Apple silicon | Evet |

> **Not:** Bunlar **asgari** değerlerdir. Build, veritabanı ve izleme (monitoring) gibi iş yükleri daha fazla bellek ister. İzlemeyi açmak için en az 14 GiB (`14336` MiB) bellek önerilir.

### 3.3 İşletim sistemi

| İşletim sistemi | Koşul |
|---|---|
| Windows | Tam güncel Windows 11; Home sürümü desteklenmez |
| macOS | macOS 15 Sequoia veya üstü |
| RHEL | Son iki minor sürüm; host Red Hat Customer Portal'a kayıtlı; `libvirt` ve `NetworkManager` kurulu |
| CentOS | 8 ve 9 serisinin son iki minor sürümü; `libvirt` ve `NetworkManager` kurulu |
| Fedora | Son iki kararlı sürüm |
| Ubuntu 18.04+ / Debian 10+ | **Desteklenmez** (elle host hazırlığı gerekebilir) |

### 3.4 Hesap

- **Red Hat hesabı** (ücretsiz): `openshift` preset'inin istediği pull secret dosyasını indirmek için gerekir.
- **Google Cloud hesabı** ve faturalandırma: yalnızca varyant B için.
- **Red Hat Developer Subscription for Individuals** (ücretsiz) ve bir **Google Grubu**: yalnızca varyant B'nin isteğe bağlı RHEL 10 BYOS host'u için. Red Hat Cloud Access bağlantısının etkinleşmesi 3–4 saat sürebilir; bu yolu seçen öğrenci bunu ders öncesinde yapmalıdır. Ana yol (RHEL 10 PAYG) için gerekmez.

## 4. Destek durumu

| Yapılandırma | Durum | Dayanak |
|---|---|---|
| Varyant A, resmî gereksinimleri karşılayan bilgisayar | Destekleniyor | <https://crc.dev/docs/installing/> |
| Varyant B, RHEL 10 host | **Doğrulanmalı** | Resmî liste RHEL için "son iki minor sürüm" der; RHEL 10'u adıyla anan güncel bir resmî sayfa yok. Gerçek çalıştırmada (2026-12-07) `crc setup` RHEL 10.3 PAYG host'ta geçti; `crc start` henüz denenmedi |
| Varyant B, bulut VM'i içinde iç içe sanallaştırma | **Desteklenmiyor / deneysel** | Resmî dokümandaki ifade: "CRC does not support nested virtualization." Bakımcılar da bulut VM'lerinde iç içe kullanımı desteklemediklerini belirtiyor (crc-org/crc#4909). |
| OpenShift Virtualization'ı OpenShift Local içinde çalıştırmak | Pratik değil, desteklenmiyor | Resmî bir ifade yok; mimari değerlendirme: varyant B'de üç kat iç içe sanallaştırma oluşur (Google Cloud VM → CRC VM → KubeVirt VM). Google Cloud iç içe sanallaştırmayı yalnızca bir kat için sağlar. |

"Desteklenmiyor" şu anlama gelir: Bir sorun çıktığında Red Hat'ten veya OpenShift Local projesinden yardım bekleyemezsiniz, gelecekteki bir sürüm bu yapılandırmayı bozabilir. Yine de teknik olarak çalışabilir; Google Cloud, Intel tabanlı VM'lere donanım sanallaştırma uzantısını (VT-x) iletir.

## 5. Mimari

```mermaid
flowchart LR
  subgraph A["Varyant A — kendi bilgisayarınız"]
    A1["İşletim sistemi<br/>(Windows / macOS / Linux)"] --> A2["Hipervizör<br/>(Hyper-V / macOS Virtualization / KVM)"] --> A3["CRC VM<br/>tek node OpenShift"]
  end
  subgraph B["Varyant B — Google Cloud"]
    B0["Mac / Cloud Shell"] -- "SSH (IAP veya doğrudan)" --> B1["GCP VM<br/>RHEL 10 (PAYG)"] --> B2["libvirt / KVM"] --> B3["CRC VM<br/>tek node OpenShift"]
  end
```

Varyant B'nin ayrıntılı mimarisi ve ağ yolu: [gcp-vm-install.md](gcp-vm-install.md#mimari).

## 6. Maliyet modeli

| Varyant | Kurulum maliyeti | Kullanım maliyeti | Not |
|---|---|---|---|
| A — kendi bilgisayarınız | 0 | 0 (elektrik hariç) | Yeterli donanım gerekir |
| B — Google Cloud VM | 0 (ücretsiz deneme kredisi varsa kredi düşer) | Saatlik makine ücreti + saatlik RHEL lisans ücreti (PAYG) + aylık disk ücreti | Fiyatlar ve oturum başına tahmin: [gcp-vm-install.md, maliyet bölümü](gcp-vm-install.md#maliyet) |

Varyant B için özet (europe-west1, `n2-standard-8` + 150 GB disk — iki OpenShift sürümünün bundle'ı için; ana yoldaki RHEL 10 PAYG imajının lisans ücreti 8 vCPU'ya kadar vCPU başına 0.0144 USD/saat, yani ≈ 0.1152 USD/saat; fiyatlar 2026-12-07 tarihinde <https://cloud.google.com/products/compute/pricing/general-purpose> ve <https://cloud.google.com/compute/disks-image-pricing> sayfalarından doğrulandı, vergi hariç, USD):

| Kullanım | Tahmini maliyet |
|---|---|
| 6 saatlik oturum, on-demand VM, RHEL 10 PAYG (ana yol) | ≈ 3.29 USD |
| 6 saatlik oturum, on-demand VM, lisans ücretsiz imaj (RHEL BYOS / CentOS Stream) | ≈ 2.59 USD |
| 6 saatlik oturum, Spot VM, lisans ücretsiz imaj (yalnızca ücretli hesap; fiyat günlük değişir) | ≈ 0.59 USD |
| VM durdurulmuşken (yalnızca disk) | ≈ 15 USD / ay (tek sürüm ve 100 GB disk ile ≈ 10 USD / ay) |
| Unutulup 7/24 açık kalırsa (RHEL 10 PAYG) | ≈ 415 USD / ay (lisans ücretsiz imajla ≈ 330 USD / ay) |

> **Uyarı:** Varyant B'de en büyük risk, VM'i açık unutmaktır. Rehberdeki otomatik durdurma, çalışma süresi sınırı ve bütçe uyarısı adımlarını atlamayın.

## 7. Bu ortamı kullanan modüller ve lablar

| Modül | Kullanım | Not |
|---|---|---|
| M06 — OpenShift ile İlk Adımlar | Tüm lablar; LAB-06-07 yalnızca ENV-01 içindir | Ana ortamlardan biri (ENV-00 ile birlikte) |
| M07 — Uygulama Dağıtımı | Tüm lablar | Varyant B'de Route adreslerine Mac'ten SOCKS tüneli ile erişilir |
| M08 — Yapılandırma, Kalıcı Veri, Sorun Giderme | Tüm lablar | HPA labı (LAB-08-04) için izleme açılması gerekebilir — doğrulanmalı |
| M09 — OpenShift Mimarisi | Tek node'da yapılabilen gözlem lablar | Çok node'lu konular anlatılır, uygulanamaz |
| M10 — OpenShift Yönetimi | Kullanıcı, rol, kota gibi tek node'da yapılabilen kısımlar | |
| M14, M15 | Tek node'da yapılabilen ağ ve depolama kısımları | |
| M28, M29 | Hafif CI/CD ve GitOps lablar | Kaynak yeterliliği doğrulanmalı |

Yapılamayanlar: kurulum (M18), cluster yükseltme (M19), çok node'lu senaryolar, Machine API ve autoscaler, OpenShift Virtualization (Seviye 3 VM lablar). Ayrıntılı eşleme: [gcp-vm-install.md, Ek B](gcp-vm-install.md#ek-b--bu-ortamda-hangi-lablar-çalışır).

## 8. Sınırlar

- **Tek node:** Control plane ve worker aynı node'dadır. Yüksek erişilebilirlik (HA), node bakımı ve çok node'lu davranışlar gözlenemez.
- **Yükseltme yok:** OpenShift sürümü yükseltilemez. Yeni sürüm = `crc delete` + yeni `crc` + `crc setup` + `crc start`.
- **İzleme varsayılan olarak kapalı:** Cluster Monitoring Operator kapalıdır; Web Console'un izleme (Observe) bölümleri çalışmaz. `crc config set enable-cluster-monitoring true` ile açılabilir, ama sonradan kapatılamaz (instance silinmelidir).
- **Bazı Operator'lar kapalı:** Cloud Credential, Cluster Autoscaler ve Cloud Controller Manager Operator'ları kapalıdır.
- **Geçici ortam:** Cluster bir geliştirme ortamıdır; veriyi kalıcı saklamak için kullanmayın.
- **OpenShift Virtualization pratik değil:** Özellikle varyant B'de üç kat iç içe sanallaştırma gerekir; Seviye 3 VM lablar için ENV-04, ENV-07, ENV-08 veya ENV-10 gerekir.
- **Uzaktan erişim resmî olarak yalnızca yerel ağda:** Resmî uzak sunucu prosedürü "yalnızca yerel ağda uygulayın" uyarısı taşır. Bu yüzden varyant B'de 80, 443 ve 6443 portları internete **açılmaz**; erişim SSH tüneliyle yapılır.

## 9. Kurulum, doğrulama ve sorun giderme

| Konu | Varyant A | Varyant B |
|---|---|---|
| Kurulum | <https://crc.dev/docs/installing/> (kurs rehberi planlandı) | [gcp-vm-install.md](gcp-vm-install.md), Faz A–F; yardımcı betikler: [gcp/README.md](gcp/README.md) |
| İlk giriş ve doğrulama | `crc status`, `oc login` | [gcp-vm-install.md](gcp-vm-install.md), Faz G |
| Günlük kullanım ve sürüm geçişi | `crc start` / `crc stop` | [gcp-vm-install.md](gcp-vm-install.md), Faz H |
| Sorun giderme | <https://crc.dev/docs/troubleshooting/> | [gcp-vm-install.md](gcp-vm-install.md), Faz I |

Kendi kurulum notlarınız için: [field-notes.md](field-notes.md).

## 10. Temizlik

**Varyant A:**

```bash
crc stop
crc delete
crc cleanup
```

- `crc stop`: cluster'ı ve CRC VM'ini durdurur.
- `crc delete`: CRC VM'ini ve içindeki her şeyi siler (geri alınamaz; onay ister).
- `crc cleanup`: `crc setup`'ın işletim sisteminde yaptığı yapılandırma değişikliklerini geri alır.

**Varyant B:** Faturalandırılan hiçbir kaynağın kalmadığını doğrulamak dahil tam temizlik: [gcp-vm-install.md, Faz J](gcp-vm-install.md#faz-j--tam-temizlik-ve-faturalandırma-kontrolü).

## 11. Eğitmen notu

- Sınıfta ENV-01'i zorunlu tutmayın: M06–M08 labları ENV-00 (Developer Sandbox) ile de yapılabilir.
- Varyant A için öğrencilerden ders öncesinde gereksinim kontrolü isteyin (bellek, işletim sistemi sürümü, sanallaştırma desteği). Kurulum sorunlarını ders saatine bırakmayın.
- Varyant B ücretlidir; kimin ödeyeceği ve bütçe ders öncesinde netleşmelidir. Ana yol (RHEL 10 PAYG) Cloud Access beklemesi istemez; lisans ücreti ödemek istemeyen öğrenci CentOS Stream 9 yedek yoluyla başlayabilir. Ücretsiz denemedeki öğrenciler Spot kullanamaz ve bütçeyi krediler hariç kurmalıdır. Ayrıntılı sınıf notu: [gcp-vm-install.md, Eğitmen Notu](gcp-vm-install.md#eğitmen-notu).

## 12. Kaynaklar

Tümü 2026-12-07 tarihinde doğrulandı. Tam liste: `docs/references.md`.

- OpenShift Local kurulum ve gereksinimler: <https://crc.dev/docs/installing/>
- OpenShift Local upstream doküman kaynağı: <https://github.com/crc-org/docs/tree/main/modules/ROOT/pages>
- 2.65.0 sürüm notları: <https://github.com/crc-org/crc/releases/tag/v2.65.0>
- 2.64.0 sürüm notları: <https://github.com/crc-org/crc/releases/tag/v2.64.0>
- Bulut VM'lerinde iç içe kullanım hakkında bakımcı açıklaması: <https://github.com/crc-org/crc/issues/4909>
- Google Cloud iç içe sanallaştırma: <https://docs.cloud.google.com/compute/docs/instances/nested-virtualization/overview>
- Google Cloud RHEL BYOS ve Red Hat Cloud Access: <https://docs.cloud.google.com/compute/docs/instances/create-rhel-byos-vm>
- Google Cloud premium imaj (RHEL PAYG) fiyatları: <https://cloud.google.com/compute/disks-image-pricing>
- Red Hat Developer Subscription for Individuals: <https://developers.redhat.com/articles/faqs-no-cost-red-hat-enterprise-linux>
