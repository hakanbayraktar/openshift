# M03 — Container Temelleri: Podman

Bu ders notu, OpenShift'te çalışacak her uygulamanın paketlenme biçimi olan container'ı sıfırdan anlatır: container ile sanal makine farkı, image ve registry, container yaşam döngüsü, port/ortam değişkeni/volume, `Containerfile` ile image oluşturma, rootless çalışma ve root olmayan kullanıcı, image boyutu ve güvenliği, `podman pod` ile Kubernetes'e geçiş.

> **Seviye:** Seviye 0 — Ön Hazırlık · **Süre:** ~6,6 saat (teori 180 dk + lab ~215 dk) · **Durum:** DOCUMENTED
> **Uyumlu ortamlar:** RHEL 10 lab makinesi üzerinde Podman (ana yol: GCP VM) · kendi Linux bilgisayarınızda Podman · macOS / Windows'ta Podman machine (`podman machine`)
> **Gerekli yetki:** Normal kullanıcı (rootless Podman). `sudo` / yerel yönetici yalnızca şunlar için gerekir: Podman kurulumu, gerekirse `/etc/subuid` ve `/etc/subgid` düzeltmesi (`usermod` veya `tee`, bölüm 11) ve SELinux teşhisi (`ausearch`). OpenShift yetkisi gerekmez.
> **Ön koşul modüller:** M00 (Podman kurulu), M01 (shell, izinler, süreçler), M02 (port, DNS, NAT)

## İçindekiler

1. [Genel Bakış](#1-genel-bakış)
2. [Öğrenme Hedefleri](#2-öğrenme-hedefleri)
3. [Ön Koşullar](#3-ön-koşullar) — 3.1 Lab ortamı · 3.2 Ortak ön kontrol · 3.3 Windows'ta komut satırı
4. [Terimler](#4-terimler)
5. [Konu Anlatımı](#5-konu-anlatımı)
   - 5.1 Container nedir, sanal makineden farkı · 5.2 Namespace ve cgroup · 5.3 Image, katman ve tag · 5.4 Registry'ler · 5.5 Container yaşam döngüsü · 5.6 Port yayımlama, ortam değişkeni, volume · 5.7 `Containerfile` ile image oluşturma · 5.8 Rootless ve root olmayan kullanıcı · 5.9 Image boyutu ve güvenliğine giriş · 5.10 `podman pod` ile Pod kavramına geçiş · 5.11 Docker ile karşılaştırma
6. [Mimari](#6-mimari)
7. [Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu](#7-desteklenen--desteklenmeyen-yapılandırmalar-ve-sürüm-uyumu)
8. [Uygulamalı Çalışma](#8-uygulamalı-çalışma)
9. [Günlük Operasyon, Güvenlik, Performans, Yüksek Erişilebilirlik, Yedekleme](#9-günlük-operasyon-güvenlik-performans-yüksek-erişilebilirlik-yedekleme)
10. [Otomasyon](#10-otomasyon)
11. [Sık Karşılaşılan Sorunlar ve Sorun Giderme](#11-sık-karşılaşılan-sorunlar-ve-sorun-giderme)
12. [Gerçek Hayat Senaryosu](#12-gerçek-hayat-senaryosu)
13. [Mini Proje](#13-mini-proje)
14. [Değerlendirme](#14-değerlendirme)
15. [Kaynaklar](#15-kaynaklar)
16. [Kabul Kriterleri ve Doğrulama Durumu](#16-kabul-kriterleri-ve-doğrulama-durumu)

---

## 1. Genel Bakış

Yazılım dünyasının en eski cümlelerinden biri şudur: **"Benim makinemde çalışıyordu."** Geliştiricinin bilgisayarında Python 3.12 vardır, sunucuda 3.9; geliştiricide bir kütüphane kuruludur, test ortamında eksiktir; bir yapılandırma dosyası bir yerde `/etc` altında, başka yerde `/opt` altındadır. Uygulama aynıdır ama çevresi farklıdır ve sorun da çevreden çıkar.

**Container** bu sorunu, uygulamayı **çalışması için gereken her şeyle birlikte** (çalışma zamanı, kütüphaneler, yapılandırma, dosyalar) tek bir pakete koyarak çözer. Bu pakete **container image'ı** (container image) denir. Image bir kez oluşturulur; geliştiricinin dizüstü bilgisayarında, test sunucusunda ve OpenShift cluster'ında **aynı image** çalışır.

OpenShift açısından bu, kursun geri kalanının temelidir: **OpenShift'te çalışan her iş yükü bir container image'ından başlatılır.** `oc new-app` ile kaynak koddan uygulama oluşturduğunuzda bile OpenShift arka planda önce bir image üretir. Bir Pod çöktüğünde, "image çekilemiyor" (`ImagePullBackOff`) ya da "container sürekli yeniden başlıyor" (`CrashLoopBackOff`) hatası gördüğünüzde, bu modülde öğreneceğiniz kavramlarla düşüneceksiniz.

Bu modülde container'ları **Podman** ile öğreneceksiniz. Podman, Red Hat Enterprise Linux (RHEL) ile gelen, arka planda sürekli çalışan bir servis (daemon) gerektirmeyen ve varsayılan olarak **root yetkisi olmadan (rootless)** çalışabilen bir container aracıdır. Komutları Docker'la büyük ölçüde aynıdır; farkları bölüm 5.11'de göreceksiniz.

> **Not:** Kapsam sınırı: Container ağlarının iç yapısı (köprü, `netavark` ayrıntısı), Quadlet ile container'ı `systemd` servisi yapma, image imzalama ve tarama araçları bu modülde **anlatılmaz**. Namespace ve cgroup'un ayrıntısı M09/M11'de, image güvenliği M33'te, image build'in pipeline'a taşınması M28'de işlenir.

## 2. Öğrenme Hedefleri

Bu modülün sonunda katılımcı:

- **H1** — Container ile sanal makine arasındaki farkı ve Linux namespace ile cgroup'un rolünü **açıklayabilir**.
- **H2** — Image, katman, tag ve registry kavramlarını **açıklayabilir**; image **arayabilir, çekebilir, inceleyebilir**.
- **H3** — Container **çalıştırabilir, durdurabilir, silebilir**; `exec` ve `logs` ile **inceleyebilir**.
- **H4** — Port yayımlama, ortam değişkeni ve volume ile bir container'ı **yapılandırabilir**.
- **H5** — `Containerfile` yazarak image **oluşturabilir**, etiketleyip bir registry'ye **gönderebilir**.
- **H6** — Rootless çalışmayı ve image içinde root olmayan kullanıcıyı **uygulayabilir**; image boyutunu ve saldırı yüzeyini azaltan seçimleri **gerekçelendirebilir**.
- **H7** — `podman pod` ile çok container'lı bir Pod **oluşturabilir** ve Podman ile Docker'ı **karşılaştırabilir**.

### Hedef izlenebilirlik tablosu

| Hedef | Ders notu | Lab adımı | Quiz | Mini proje |
|---|---|---|---|---|
| H1 | 5.1, 5.2 | `LAB-03-01` Adım 6 | `quiz.md` (container/VM karşılaştırma; namespace/cgroup eşleştirme) | — |
| H2 | 5.3, 5.4 | `LAB-03-02` | `quiz.md` (image adı anatomisi; tag/digest) | Sürüm tag'i |
| H3 | 5.5 | `LAB-03-01` Adım 1–5, 7 | `quiz.md` (komut tamamlama; "container neden hemen çıktı?") | Çalıştırma komutu |
| H4 | 5.6 | `LAB-03-03` | `quiz.md` (`-p` yönü; volume/bind mount seçimi) | Çalıştırma komutu |
| H5 | 5.7, 5.4 | `LAB-03-04`, `LAB-03-05` | `quiz.md` (`CMD`/`ENTRYPOINT`; önbellek sırası) | `Containerfile`, push |
| H6 | 5.8, 5.9 | `LAB-03-06`, `LAB-03-08` | `quiz.md` (rootless ile `USER` farkı; sır gömme) | `USER`, çok aşamalı build |
| H7 | 5.10, 5.11 | `LAB-03-07` | `quiz.md` (Pod içi `localhost`; Docker farkı) | — |

### 2.1 RHCSA notu

Red Hat Certified System Administrator sınavının (EX200) güncel sürümü RHEL 10 tabanlıdır ve Red Hat'in sınav sayfasındaki hedef listesinde container başlığı **bulunmamaktadır** (kontrol: 2026-12-07). Yani M03 doğrudan bir sınav hazırlığı değildir; ancak RHEL 10'da Podman, Buildah ve Skopeo standart araçlardır ve RHEL yönetirken her gün karşınıza çıkarlar. Sınav hedefleri değişebilir; güncel listeyi her zaman Red Hat'in sayfasından kontrol edin (bölüm 15).

## 3. Ön Koşullar

- **Bilgi:** M00 (Podman kurulumu, LAB-00-05), M01 (shell, dosya izinleri, kullanıcı/grup, süreç ve sinyal, `systemd`), M02 (IP, port, DNS, NAT, `curl`). Container bilgisi **varsayılmaz**.
- **Ortam:** Podman kurulu ve çalışır durumda bir sistem (bölüm 3.1). İnternet erişimi (image indirmek için).
- **Yetki:** Normal kullanıcı. Bütün lablar **rootless** yazılmıştır: `podman` komutlarının başına `sudo` **koymayın** (neden: bölüm 5.8).
- **Hesap/abonelik:** Lablarda kullanılan Red Hat image'ları (`registry.access.redhat.com/ubi10/...`) **hesapsız** çekilebilir. LAB-03-05'teki quay.io adımı isteğe bağlıdır ve ücretsiz bir quay.io hesabı gerektirir. Ücretli hiçbir kaynak kullanılmaz; GCP VM kullanıyorsanız VM'in kendi saatlik ücreti geçerlidir (M01, bölüm 3.1'deki maliyet uyarısı).
- **Disk:** Lablar toplamda birkaç yüz MB ile 1–2 GB arasında image indirir ve oluşturur (tahmin; ölçülmedi). Başlamadan önce en az 5 GB boş alan olmasını öneririz.
- **Sürümler:** Kursun izlediği Podman sürümleri `versions.yaml` dosyasındadır (`tools.podman`). Komutlar Podman 5.x ve 6.x ile uyumlu olacak şekilde yazıldı; farklar bölüm 7'de.

### 3.1 Lab ortamı

| Ortam | Kimin için | Not |
|---|---|---|
| **RHEL 10 lab makinesi (ana yol)** — GCP'deki RHEL 10 VM (PAYG image), yerel RHEL VM | Kendi başına çalışan katılımcı, düşük donanımlı bilgisayarı olanlar | M01–M02'de kullandığınız makine. Podman'ı RHEL depolarından kurarsınız (bölüm 3.2). GCP PAYG image'ında depolar RHUI'den gelir; `subscription-manager` kaydı **gerekmez**. VM ücretlidir; çalışma bitince durdurun. |
| Kendi Linux bilgisayarınız (Fedora, RHEL ailesi, Ubuntu…) | Linux kullanan öğrenci | Podman machine gerekmez; container'lar doğrudan bilgisayarınızda çalışır. Dağıtım deposundaki Podman sürümü eski olabilir. |
| macOS (Apple Silicon) — Podman machine | Mac kullanan öğrenci | M00'da kurduğunuz Podman ve `podman-machine-default`. Her oturumun başında `podman machine start`. Intel Mac için bölüm 7. |
| Windows 11 — Podman machine (WSL) | Windows kullanan öğrenci | Komutları Git Bash'te çalıştırın (bölüm 3.3). Alternatif: WSL2 içindeki RHEL'e Podman kurup Linux yolunu izlemek (doğrulanmalı). |
| Podman Desktop | Grafik arayüz isteyen öğrenci | İsteğe bağlı; arkada aynı Podman çalışır. Lablar komut satırıyla yazıldı. |

> **Uyarı — `linux-lab` container'ının içinde değil:** M01–M02'de kullandığınız `linux-lab` **kendisi bir container'dır** (bölüm 5.1'de açılıyor). M03 komutlarını `linux-lab`'in içinde değil, Podman'ın kurulu olduğu sistemin terminalinde (RHEL VM'inizde ya da kendi bilgisayarınızda) çalıştırın. Container içinde Podman çalıştırmak (iç içe container) mümkündür ama ek yetki ve ayar ister; bu kursta **desteklenmez**.

> **Uyarı (maliyet):** GCP VM'i çalıştığı her saat için ücretlendirilir. Her çalışma oturumunun sonunda VM'i durdurun. M03 için OpenShift Local'ın büyük VM'ine gerek yoktur; aynı VM'i kullanıyorsanız `crc stop` ile cluster'ı durdurmanız bellek açısından rahatlatır. Fiyat için Google Cloud'un resmî fiyat sayfasına bakın; bu ders notu fiyat vermez.

**GCP VM'den tarayıcıyla bakmak isterseniz:** Lablarda yayımladığınız portlara VM içinden `curl` ile erişirsiniz; bu yeterlidir. Kendi tarayıcınızda görmek isterseniz SSH tüneli açabilirsiniz (port yönlendirme, M02):

```bash
gcloud compute ssh "$VM_NAME" --zone="$ZONE" --tunnel-through-iap -- -L 8080:127.0.0.1:8080
```

**Açıklama:** `--` işaretinden sonrası doğrudan `ssh` komutuna geçer. `-L 8080:127.0.0.1:8080`, kendi bilgisayarınızdaki 8080 numaralı portu VM'in `127.0.0.1:8080` adresine bağlar. Hedefi `localhost` yazmayın: VM tarafında `localhost` önce IPv6 `::1`'e gider ve yalnızca IPv4 dinleyen uygulamalarda (`hello-web`, `python3 -m http.server`) tünel boş yanıt döner (VM provasında `curl` çıkış kodu `52`; bölüm 5.6'daki not). Tünel açıkken tarayıcınızda `http://localhost:8080` adresi VM'deki container'a gider. VM'in güvenlik duvarında port açmanız **gerekmez** ve açmamalısınız.

### 3.2 Ortak ön kontrol

Her lab bu kontrolle başlar. Bir kez burada açıklıyoruz; lablarda kısa hali tekrar edilir.

#### RHEL 10 lab makinesi (ve diğer Linux)

```bash
podman --version || sudo dnf install -y container-tools
podman info --format 'rootless={{.Host.Security.Rootless}} cgroup={{.Host.CgroupsVersion}} runtime={{.Host.OCIRuntime.Name}}'
grep "^$(id -un):" /etc/subuid /etc/subgid
```

**Açıklama:**

- `podman --version` Podman kuruluysa sürümünü yazar. Kurulu değilse `||` sayesinde `container-tools` paketi kurulur. `container-tools`, RHEL'de Podman, Buildah, Skopeo ve ilgili araçları birlikte kuran bir üst pakettir (meta package). Ubuntu/Debian'da `sudo apt-get install -y podman` kullanın.
- `podman info --format '...'` uzun `podman info` çıktısından yalnızca üç alanı seçer. `{{.Host.Security.Rootless}}` gibi ifadeler **Go şablonudur** (Go template): Podman'ın iç veri yapısındaki bir alanı adıyla seçer. Kursta `--format` seçeneğini sık kullanacağız.
- Son komut, kullanıcınıza ait **alt kullanıcı kimliği aralığını** (subordinate UID/GID) gösterir. Rootless Podman, container içindeki kullanıcıları bu aralığa eşler (bölüm 5.8). `$(id -un)` kullanıcı adınızı yerine koyar.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
podman version 6.1.4
rootless=true cgroup=v2 runtime=crun
/etc/subuid:kullaniciadi:524288:65536
/etc/subgid:kullaniciadi:524288:65536
```

Beklenen: `rootless=true`; `cgroup=v2`; `/etc/subuid` ve `/etc/subgid` dosyalarında kullanıcınız için birer satır. Sürüm numarası ve aralık değerleri sizde farklı olabilir. RHEL 10.3 GCP PAYG image'ında `podman-6.1.4-1.el10_3` paketi kuruluydu (VM provası, 2026-12-08). Kendi sürümünüzü bu komutla görürsünüz.

> **Uyarı — `/etc/subuid` boşsa:** Son komut hiçbir şey yazmıyorsa rootless Podman image çekerken `potentially insufficient UIDs or GIDs available in user namespace` hatası verir. Kullanıcı `useradd` ile oluşturulduğunda bu satırlar normalde otomatik eklenir. GCP'de **OS Login** kullanılıyorsa kullanıcınız `/etc/passwd`'de değil, ağ üzerinden (NSS) tanımlıdır; bu durumda satırlar eklenmeyebilir ve `usermod --add-subuids` da "kullanıcı yok" benzeri bir hatayla başarısız olur (doğrulanmalı). Önce mevcut aralıklara bakın, sonra kendinize **çakışmayan** bir aralığı elle ekleyin:

```bash
cat /etc/subuid /etc/subgid
echo "$(id -un):524288:65536" | sudo tee -a /etc/subuid /etc/subgid
podman system migrate
```

**Açıklama:** `cat` dosyalardaki mevcut satırları gösterir; her satır `kullanici:BAŞLANGIÇ:ADET` biçimindedir. İkinci komut, kullanıcı adınız için 524288'den başlayan 65536 UID/GID'lik bir aralığı iki dosyanın sonuna ekler: `sudo tee -a` root yetkisiyle dosyaların sonuna yazar (`-a`, append) ve yazdığını ekrana da basar. Başka bir kullanıcı 524288–589823 aralığını zaten kullanıyorsa başlangıç değerini son satırın bitişinden sonraya kaydırın (ör. `589824`). `podman system migrate`, Podman'ın kullanıcı namespace'ini yeni aralıkla yeniden kurmasını sağlar (bunu yaparken çalışan container'larınızı durdurur). OS Login kullanıcılarında bu yöntem **doğrulanmalı**. Yerel kullanıcılar için `usermod` yöntemi bölüm 11'deki tablodadır.

#### macOS ve Windows (Podman machine)

```bash
podman machine list
podman machine start
podman info --format 'rootless={{.Host.Security.Rootless}} os={{.Host.OS}} arch={{.Host.Arch}}'
```

**Açıklama:** `podman machine list` Podman machine'lerinizi ve durumunu gösterir. `LAST UP` sütununda `Currently running` yazıyorsa makine zaten çalışıyordur; `podman machine start` bu durumda "already running" benzeri bir mesajla biter, bu bir sorun değildir. `podman info` bağlandığı Linux sanal makinesini raporlar; bu yüzden macOS ve Windows'ta da `os=linux` görürsünüz.

**Örnek çıktı (son komut):**

```text
rootless=true os=linux arch=arm64
```

Beklenen: `os=linux` ve hata yok. `Cannot connect to Podman` hatası alıyorsanız makine çalışmıyordur (bölüm 11).

### 3.3 Windows'ta komut satırı

Lablardaki komutlar `bash` sözdizimiyle yazıldı (ör. `$(...)`, `<<'EOF'`, `export`). Windows'ta üç yol vardır:

| Yol | Nasıl | Not |
|---|---|---|
| **Git Bash (önerilen)** | M00'da kurduğunuz Git for Windows ile gelen **Git Bash** terminalinde `podman` komutunu çalıştırın. Oturumun başında `export MSYS_NO_PATHCONV=1` yazın. | Git Bash, `/` ile başlayan argümanları Windows yoluna çevirmeye çalışır; bu, `-v` ve `--workdir` gibi container içi yolları bozar. `MSYS_NO_PATHCONV=1` bu çeviriyi kapatır. Podman'ın Git Bash'ten sorunsuz çağrılması **doğrulanmalı**. |
| WSL2 içindeki RHEL'de Podman | M01–M02'de WSL2 kullandıysanız oraya `sudo dnf install -y container-tools` ile Podman kurup Linux yolunu izleyin. | Podman machine'den bağımsız ikinci bir Podman olur; image'lar ikisi arasında paylaşılmaz. WSL2 içinde rootless Podman **doğrulanmalı**. |
| PowerShell | `podman` komutları aynıdır; dosya oluşturan `cat <<'EOF'` blokları çalışmaz. | Bu durumda dosyaları VS Code ile oluşturun; içerikleri lab metninde verilmiştir. |

---

## 4. Terimler

| Terim | Açıklama |
|---|---|
| container | Çekirdeğin yalıtım özellikleriyle (namespace, cgroup) diğer süreçlerden ayrılmış, kendi dosya sistemi görünümüne sahip süreç veya süreç grubu. |
| container image'ı (container image) | Bir container'ın başlatılması için gereken dosya sistemi katmanları ve meta veri (hangi komutun çalışacağı, ortam değişkenleri, port). Salt okunurdur. Metinde kısaca "image". |
| katman (layer) | Image'ı oluşturan, üst üste binen salt okunur dosya sistemi farklarından biri. |
| tag (etiket) | Bir image sürümüne verilen, değiştirilebilir okunaklı ad: `10.3`, `v1`, `latest`. |
| digest (özet) | Image içeriğinden hesaplanan, değişmez SHA-256 özeti: `sha256:7985bb…`. |
| registry (imaj deposu) | Image'ların saklandığı ve indirildiği sunucu: `registry.access.redhat.com`, `quay.io`. |
| depo (repository, registry içinde) | Registry içinde aynı image'ın farklı tag'lerini barındıran ad: `ubi10/ubi`. |
| tam nitelikli ad (fully qualified name) | Registry adresini de içeren image adı: `registry.access.redhat.com/ubi10/ubi:10.3`. |
| kısa ad (short name) | Registry'si yazılmamış image adı: `ubi`, `nginx`. Hangi registry'den geleceği belirsizdir. |
| OCI (Open Container Initiative) | Image biçimini ve container çalıştırma kurallarını tanımlayan açık standartlar. Podman ve Docker image'ları bu standarda uyar. |
| Linux namespace (ad alanı) | Çekirdeğin bir süreç grubuna sistemin bir parçasının (süreç listesi, ağ, dosya sistemi bağlamaları, kullanıcılar) ayrı bir görünümünü vermesi. |
| cgroup (kontrol grubu, control group) | Çekirdeğin bir süreç grubunun CPU, bellek ve süreç sayısı gibi kaynak kullanımını sınırlama ve ölçme mekanizması. |
| container çalışma zamanı (container runtime) | Container'ı çekirdek düzeyinde oluşturup başlatan düşük seviyeli program: `crun`, `runc`. |
| daemon (arka plan servisi) | Arka planda sürekli çalışan servis. Docker bir daemon kullanır; Podman kullanmaz. |
| rootless | Container'ları root yetkisi olmadan, normal kullanıcıyla çalıştırma. |
| kullanıcı namespace'i (user namespace) | Container içindeki UID'leri ana makinedeki başka UID'lere eşleyen namespace; rootless çalışmanın temeli. |
| alt kullanıcı kimliği (subordinate UID, subuid) | Bir kullanıcının kendi container'larında kullanabileceği ek UID aralığı (`/etc/subuid`). |
| port yayımlama (port publishing) | Ana makinedeki bir portu container'daki bir porta yönlendirme: `-p 8080:80`. |
| volume (depolama birimi) | Podman'ın yönettiği, container silinince silinmeyen veri alanı. |
| bind mount (dizin bağlama) | Ana makinedeki bir dizinin container içine doğrudan bağlanması. |
| `Containerfile` | Image'ın nasıl oluşturulacağını adım adım tanımlayan metin dosyası; `Dockerfile` ile aynı biçim. |
| build bağlamı (build context) | `podman build`'e verilen ve `COPY` komutlarının dosya alabildiği dizin. |
| çok aşamalı build (multi-stage build) | Bir `Containerfile`'da birden fazla `FROM` kullanıp yalnızca gereken çıktıyı son image'a kopyalama yöntemi. |
| UBI (Universal Base Image) | Red Hat'in RHEL tabanlı, ücretsiz kullanılabilen ve dağıtılabilen taban image ailesi. |
| Pod | Ağ namespace'ini paylaşan bir veya daha fazla container'dan oluşan grup. Kubernetes ve OpenShift'in en küçük çalıştırma birimi. |
| infra container | Podman'da Pod'un namespace'lerini tutan, kendisi iş yapmayan küçük container. |
| Podman machine | macOS ve Windows'ta container'ları çalıştırmak için Podman'ın yönettiği küçük Linux sanal makinesi. |

Kursun bütün terimleri için tek kaynak: [`docs/glossary.md`](../../docs/glossary.md).

---

## 5. Konu Anlatımı

### 5.1 Container nedir, sanal makineden farkı

#### Sanal makine: donanımı paylaşmak

Bir **sanal makine** (virtual machine, VM), hipervizör (hypervisor) denen yazılımın taklit ettiği bir bilgisayardır. Her VM'in kendi sanal CPU'su, belleği, diski ve **kendi işletim sistemi çekirdeği** vardır. Bir sunucuda on VM çalıştırıyorsanız on ayrı çekirdek, on ayrı açılış süreci ve on ayrı işletim sistemi kurulumu vardır.

#### Container: çekirdeği paylaşmak

Container'da taklit edilen bir donanım yoktur. Container, ana makinenin **çekirdeğini paylaşan sıradan bir Linux sürecidir**; çekirdek bu sürece sistemin yalnızca bir kısmını gösterir (namespace) ve kullanabileceği kaynakları sınırlar (cgroup). Container'ın içinde gördüğünüz `/etc`, `/usr`, `/bin` dosyaları image'dan gelir; ama altta çalışan çekirdek ana makinenindir.

```mermaid
flowchart TB
    subgraph VM["Sanal makineler"]
        direction TB
        A1[Uygulama A] --> G1["Konuk işletim sistemi<br/>+ kendi çekirdeği"]
        A2[Uygulama B] --> G2["Konuk işletim sistemi<br/>+ kendi çekirdeği"]
        G1 --> HV[Hipervizör]
        G2 --> HV
        HV --> HW1[Donanım]
    end
    subgraph CT["Container'lar"]
        direction TB
        C1["Uygulama A<br/>+ kütüphaneleri"] --> RT["Container aracı<br/>(Podman)"]
        C2["Uygulama B<br/>+ kütüphaneleri"] --> RT
        RT --> K["Ana makinenin çekirdeği<br/>(namespace + cgroup)"]
        K --> HW2[Donanım]
    end
```

| Özellik | Sanal makine | Container |
|---|---|---|
| Çekirdek | Her VM'in kendi çekirdeği | Ana makinenin çekirdeği paylaşılır |
| Başlama süresi | Bir işletim sisteminin açılışı kadar (onlarca saniye – dakikalar) | Bir süreç başlatmak kadar (genellikle saniyenin altı – birkaç saniye) |
| Boyut | GB düzeyinde disk görüntüsü | MB'lardan birkaç yüz MB'a kadar image |
| Yoğunluk | Bir sunucuda onlarca | Aynı sunucuda yüzlerce |
| Yalıtım | Güçlü (donanım sınırı) | Daha zayıf (aynı çekirdek); SELinux, seccomp gibi ek katmanlarla güçlendirilir |
| Farklı işletim sistemi | Linux üzerinde Windows VM çalışabilir | Linux container'ı Linux çekirdeği ister |

> **Uyarı — "Container küçük bir VM değildir":** Container'a SSH ile bağlanılmaz, içinde `systemd` ile onlarca servis çalıştırılmaz, içine girip paket kurarak "güncellenmez". Bir container **tek bir ana süreç** için tasarlanır; değişiklik gerektiğinde yeni bir image oluşturulur ve container yeniden başlatılır. Bu düşünce biçimi Kubernetes ve OpenShift'in temelidir.

#### macOS ve Windows'ta neden Podman machine var?

Container Linux çekirdeği ister. macOS ve Windows'un çekirdeği Linux değildir. Bu yüzden Podman bu sistemlerde arka planda küçük bir Linux VM'i (Podman machine) çalıştırır; container'lar bu VM'in çekirdeğini paylaşır. Terminalinizde yazdığınız `podman` komutu, komutları bu VM'deki Podman'a iletir (bölüm 6). Linux'ta bu ara katman yoktur.

#### `linux-lab` aslında neydi?

M00–M02'de "hafif bir Linux makinesi" olarak kullandığınız `linux-lab`, bir RHEL ailesi image'ından başlatılmış bir **container**dı. İçinde `cat /etc/os-release` RHEL yazıyordu, çünkü dosya sistemi RHEL tabanlı bir image'dan geliyordu. Ama `uname -r` ile gördüğünüz çekirdek sürümü, ana makinenin (veya Podman machine'in) çekirdeğiydi. Bazı komutların orada "farklı davranması" (`systemctl`, `ping`, ağ arayüzleri) bundandı: container sistemin yalnızca kendisine gösterilen kısmını görür. Bu modülün sonunda `linux-lab`'i nasıl başlattığımızı (`podman run -d --name linux-lab ...`) satır satır anlayacaksınız.

### 5.2 Namespace ve cgroup

Container'ı mümkün kılan iki çekirdek özelliği vardır. Bu modülde yalnızca **ne işe yaradıklarını** öğreneceksiniz; nasıl yapılandırıldıkları M09 ve M11'de.

#### Namespace: "neyi görebilirim?"

Bir **Linux namespace'i**, bir süreç grubuna sistemin bir parçasının ayrı bir kopyasını gösterir. Container içindeki süreç, kendi namespace'lerinin içinde yalnız olduğunu sanır.

| Namespace | Yalıttığı şey | Container'daki etkisi |
|---|---|---|
| PID | Süreç kimlikleri | Container içinde ana süreç **PID 1**'dir; ana makinenin süreçleri görünmez |
| Ağ (network) | Ağ arayüzleri, IP adresleri, portlar | Container'ın kendi IP'si ve kendi `localhost`'u vardır; iki container aynı portu dinleyebilir |
| Mount | Dosya sistemi bağlamaları | Container image'daki dosya sistemini kök (`/`) olarak görür |
| UTS | Makine adı (hostname) | Container'ın kendi makine adı olur |
| Kullanıcı (user) | Kullanıcı ve grup kimlikleri | Container içindeki root (UID 0), ana makinede yetkisiz bir kullanıcıya eşlenir (rootless, bölüm 5.8) |
| IPC | Süreçler arası iletişim kaynakları | Paylaşımlı bellek gibi kaynaklar ayrılır |

> **Uyarı — Container içindeki `localhost`:** Ağ namespace'i yüzünden container içinde `localhost` **container'ın kendisidir**, ana makine değil. Container içinden `curl localhost:5432` yazmak, ana makinede çalışan veritabanına değil, aynı container'daki (veya aynı Pod'daki, bölüm 5.10) 5432 portuna gider. Bu, öğrencilerin en sık karıştırdığı konudur.

#### cgroup: "ne kadar kullanabilirim?"

**cgroup** (kontrol grubu), bir süreç grubunun kullanabileceği CPU, bellek, süreç sayısı gibi kaynakları sınırlar ve ölçer. `podman run --memory 256m` dediğinizde Podman bu container için bir cgroup oluşturur ve bellek sınırını oraya yazar. Container sınırı aşarsa çekirdek onu sonlandırır (OOM, out of memory). OpenShift'te Pod'lara verdiğiniz `limits` değerleri (M04) aynı mekanizmayla uygulanır. RHEL 10 ve Podman 6 yalnızca **cgroup v2** ile çalışır.

#### Tek gözlem: aynı süreç, iki görünüm

```bash
podman run -d --name m03-sleep registry.access.redhat.com/ubi10/ubi:10.3 sleep 600
podman exec m03-sleep cat /proc/1/comm
podman top m03-sleep pid user huser args
ps -ef | grep '[s]leep 600'
podman rm -f m03-sleep
```

**Açıklama:** İlk komut arka planda (`-d`) `sleep 600` çalıştıran bir container başlatır. İkinci komut container'ın içinde PID 1'in adını okur: `sleep` görürsünüz. (UBI image'ında `ps` komutu kurulu değildir; çekirdeğin `/proc` altındaki sanal dosyaları aynı bilgiyi verir, M01.) Üçüncü komut aynı süreci Podman'ın gözünden gösterir: `user` container içindeki kullanıcı, `huser` ana makinedeki karşılığıdır. Dördüncü komut ana makinedeki süreç listesinde aynı süreci arar; PID burada **1 değildir**. (RHEL 10'da `sleep` gibi temel araçlar tek bir `coreutils` programına bağlıdır; `podman top` ve `ps` satırı bu yüzden `/usr/bin/coreutils --coreutils-prog-shebang=sleep /usr/bin/sleep 600` biçimindedir.) (macOS/Windows'ta bu son komut sizin bilgisayarınızda bir şey bulmaz, çünkü süreç Podman machine'de çalışır; `podman machine ssh "ps -ef | grep '[s]leep 600'"` ile bakabilirsiniz.) Aynı süreç, iki farklı PID: işte PID namespace'i. Son komut container'ı siler. Bu gözlemi LAB-03-01'de ayrıntılı yapacaksınız.

### 5.3 Image, katman ve tag

#### Image: salt okunur bir şablon

Image, container'ın başlatılacağı **salt okunur** bir şablondur: bir dosya sistemi ve "nasıl çalıştırılacağı" bilgisi (varsayılan komut, ortam değişkenleri, çalışma dizini, kullanıcı, açılan portlar). Bir image'dan istediğiniz kadar container başlatabilirsiniz. Benzetme: image bir **sınıf**, container o sınıftan oluşturulmuş bir **nesne**; ya da image bir kalıp, container o kalıptan dökülmüş parça.

> **Not:** Öğrencilerin en sık karıştırdığı ikili budur. **Image** diskte duran, değişmeyen pakettir (`podman images`). **Container** o paketten başlatılmış, çalışan veya durmuş örnektir (`podman ps -a`). Bir image silinmeden önce ondan oluşturulmuş container'lar silinmelidir.

#### Katmanlar

Image tek parça değildir; üst üste binen **katmanlardan** (layer) oluşur. Her katman bir öncekine göre eklenen, değişen veya silinen dosyaları tutar. Container başlatıldığında Podman bu salt okunur katmanların üstüne **yazılabilir ince bir katman** ekler; container'ın çalışırken yaptığı her değişiklik oraya yazılır.

```mermaid
flowchart TB
    W["Yazılabilir katman<br/>(yalnızca bu container'a ait; container silinince gider)"]
    L3["Katman 3: COPY app.py"]
    L2["Katman 2: RUN dnf install ..."]
    L1["Katman 1: taban image (ubi10/ubi)"]
    W --> L3 --> L2 --> L1
```

Bu tasarımın üç sonucu vardır:

1. **Paylaşım:** On farklı image aynı taban katmanı kullanıyorsa o katman diskte **bir kez** durur ve bir kez indirilir.
2. **Önbellek:** Image oluştururken değişmeyen adımların katmanları yeniden kullanılır (bölüm 5.7).
3. **Geçicilik:** Container'ın yazılabilir katmanı container'la birlikte silinir. Kalıcı veri için volume gerekir (bölüm 5.6).

#### Tag ve `latest` tuzağı

**Tag**, bir image sürümüne verilen okunaklı addır: `registry.access.redhat.com/ubi10/ubi:10.3` adındaki `10.3`. Tag yazmazsanız Podman `latest` varsayar.

Tag bir **işaretçidir** (pointer), içeriğin kendisi değildir. Image'ı yayımlayan kişi aynı tag'i yarın başka bir image'a taşıyabilir. Örnek: 2026-12-07 itibarıyla `ubi10/ubi:latest` ile `ubi10/ubi:10.3` aynı image'ı gösterir (aynı digest); RHEL 10.4 çıktığında `latest` yeni sürüme kayacaktır. Bu yüzden:

- `latest` "en yeni" değil, yalnızca "tag yazılmadığında kullanılan ad" demektir; güncel olduğunun garantisi yoktur.
- Bugün çalışan bir `podman pull ...:latest` yarın farklı bir image indirebilir. "Dün çalışıyordu, bugün bozuldu" sorunlarının sık bir nedenidir.
- Lablarda ve üretimde **sürüm tag'i** kullanın (`10.3`, `v1.4.2`).

#### Digest: değişmeyen kimlik

**Digest**, image içeriğinden hesaplanan SHA-256 özetidir (`sha256:7985bb8d...`). İçerik bir bayt bile değişirse digest değişir; bu yüzden digest ile çekilen image **her zaman aynıdır**:

```text
registry.access.redhat.com/ubi10/ubi@sha256:7985bb8dd16479e7661f067fc612559d9043e7d49febae2298c94929fd305be8
```

Tag okunaklıdır ama değişebilir; digest okunaksızdır ama değişmez. Üretim ortamlarında ve OpenShift'in kendi bileşenlerinde image'lar sıklıkla digest ile belirtilir.

> **Not:** `podman images` çıktısındaki `IMAGE ID` sütunu digest ile aynı şey değildir. IMAGE ID, yerel image'ın yapılandırma özetinin kısaltmasıdır; digest ise registry'deki manifestin özetidir. Çok mimarili image'larda (aşağıda) registry'deki "liste" digest'i ile sizin mimarinize ait image'ın digest'i de farklıdır.

#### Çok mimarili image'lar ve OCI

Aynı image adı arkasında birden fazla işlemci mimarisi için ayrı image'lar bulunabilir. Örneğin `ubi10/ubi:10.3`, registry'de `amd64`, `arm64`, `s390x` ve `ppc64le` için ayrı image'lar içeren bir **image dizinidir** (image index) (kontrol: registry API'si, 2026-12-07). Podman, çalıştığı makinenin mimarisine uygun olanı seçer; Apple Silicon Mac'te `arm64`, GCP'deki x86 VM'de `amd64` iner.

Image biçimi ve container çalıştırma kuralları **OCI** (Open Container Initiative) standartlarıyla tanımlanır; bu yüzden Podman'la oluşturduğunuz image Docker'da, OpenShift'te ve diğer OCI uyumlu araçlarda çalışır.

### 5.4 Registry'ler

#### Image adının anatomisi

```text
registry.access.redhat.com / ubi10 / ubi : 10.3
└────────── registry ─────┘ └ ad alanı ┘ └ depo ┘ └ tag ┘
                            └──── depo yolu (repository) ┘

quay.io / kullanici-adiniz / hello-web : v1
localhost / hello-web : v1          ← yerelde oluşturulmuş, registry'ye gönderilmemiş image
```

| Parça | Anlamı | Örnek |
|---|---|---|
| Registry | Image'ın saklandığı sunucunun adresi (gerekirse port ile) | `registry.access.redhat.com`, `quay.io`, `localhost:5000` |
| Ad alanı (namespace / organizasyon) | Registry'deki hesap veya ürün grubu | `ubi10`, `podman`, kullanıcı adınız |
| Depo (repository) | Aynı image'ın sürümlerini barındıran ad | `ubi`, `httpd-24`, `hello-web` |
| Tag veya digest | Sürüm | `:10.3`, `@sha256:...` |

`podman build` ile oluşturduğunuz ve registry adı vermediğiniz image'lar `localhost/` önekiyle görünür: `localhost/hello-web:v1`. Bu bir registry değil, "bu makinede oluşturuldu" işaretidir.

#### Kısa ad sorunu ve "her zaman tam ad" kuralı

`podman pull ubi` gibi **kısa bir ad** yazarsanız Podman bu image'ı hangi registry'de arayacağını yapılandırmadan öğrenir: `registries.conf` dosyasındaki `unqualified-search-registries` listesi. Bu liste birden fazla registry içerdiğinde iki risk vardır:

1. **Belirsizlik:** Aynı ad birden fazla registry'de farklı içerikle bulunabilir.
2. **Taklit (squatting):** Kötü niyetli biri popüler bir adı başka bir registry'de yayımlayabilir; kısa ad sizi yanlış image'a götürebilir.

Bu yüzden `registries.conf`'ta `short-name-mode` ayarı vardır:

| Değer | Davranış |
|---|---|
| `enforcing` | Birden fazla aday registry varsa ve terminal açıksa size hangisini istediğinizi **sorar**; terminal yoksa (betik, CI) **hata verir**. |
| `permissive` | Terminal varsa sorar; yoksa listedeki registry'leri sırayla dener. Ayar boşsa varsayılan budur. |
| `disabled` | Sormadan listedeki registry'leri sırayla dener. |

RHEL'de bu ayar `enforcing` olarak gelir; kendi sisteminizde kontrol edin:

```bash
grep -rh 'short-name-mode' /etc/containers/ /usr/share/containers/ 2>/dev/null
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
short-name-mode="enforcing"
```

**Açıklama:** `grep -r` dizinleri alt dizinleriyle tarar, `-h` dosya adlarını yazmaz. Podman 6 ile birlikte dağıtımın varsayılan yapılandırma dosyaları `/etc/containers`'tan `/usr/share/containers`'a taşındı; sizin `/etc/containers` altındaki değişiklikleriniz önceliklidir. Bu yüzden iki dizine birden bakıyoruz. RHEL 10.3'te (`containers-common-6.1-2.el10_3`) ayar `/usr/share/containers/registries.conf.d/00-vendor.conf` dosyasındadır; `/etc/containers/registries.conf` dosyası hiç yoktur. Terminal yokken kısa ad hatası: `Error: short-name resolution enforced but cannot prompt without a TTY`; terminalde ise Podman `? Please select an image:` diye sorar. macOS/Windows'ta bu komutu `podman machine ssh` ile Podman machine içinde çalıştırın.

> **Kural:** Bu kursta image'ları **her zaman tam adla** yazacağız: `registry.access.redhat.com/ubi10/ubi:10.3`. Uzun ama belirsizlik yoktur, betiklerde de çalışır, OpenShift'te de aynı adı kullanırsınız.

#### Genel ve özel registry'ler

| Registry | Ne bulunur | Kimlik doğrulama |
|---|---|---|
| `registry.access.redhat.com` | Red Hat'in herkese açık image'ları (UBI ailesi, bazı çalışma zamanı image'ları) | Çekmek için **gerekmez** |
| `registry.redhat.io` | Red Hat ürün image'larının çoğu | Red Hat hesabı gerekir (M05) |
| `quay.io` | Red Hat'in işlettiği genel registry; açık kaynak projeler ve kişisel hesaplar | Herkese açık depoları çekmek için gerekmez; göndermek için hesap |
| `docker.io` (Docker Hub) | Çok sayıda topluluk ve resmî image | Anonim çekmede **hız sınırı** vardır |
| `ghcr.io` | GitHub'ın registry'si | Herkese açık image'lar için gerekmez |
| Kurum içi registry | Şirketin kendi image'ları (ör. Red Hat Quay, OpenShift'in dahili registry'si) | Kurum kuralları |

Red Hat image'larını tarayıcıdan aramak için **Red Hat Ecosystem Catalog** kullanılır: <https://catalog.redhat.com/>. Katalog bir image'ın açıklamasını, tag'lerini, desteklenen mimarilerini ve güvenlik durumunu gösterir.

> **Uyarı — Çekme hız sınırları:** Docker Hub, kimlik doğrulamasız (anonim) çekmeleri IP adresi başına sınırlar. Bir sınıfta herkes aynı ağ çıkışından (aynı genel IP) çektiğinde sınıra hızla ulaşılır ve `toomanyrequests` hatası alınır. Güncel sınır değeri Docker'ın belgesindedir (bölüm 15); bu ders notu sayı vermez. Bu nedenle lablarda Docker Hub image'ı kullanılmaz; Red Hat (`registry.access.redhat.com`) ve GitHub (`ghcr.io`) image'ları kullanılır.

#### Temel registry komutları

| İş | Komut |
|---|---|
| Bir deponun tag'lerini listeleme | `podman search --list-tags registry.access.redhat.com/ubi10/ubi` |
| Image indirme | `podman pull registry.access.redhat.com/ubi10/ubi:10.3` |
| Yerel image'ı yeni adla etiketleme | `podman tag localhost/hello-web:v1 quay.io/KULLANICI/hello-web:v1` |
| Registry'ye giriş | `podman login quay.io` |
| Image gönderme | `podman push quay.io/KULLANICI/hello-web:v1` |
| Registry'den çıkış | `podman logout quay.io` |

Bir image'ı registry'ye göndermek için önce onu **o registry'nin adını taşıyacak şekilde etiketlersiniz**; `podman push` hedefi image adından okur. `podman tag` yeni bir kopya oluşturmaz, aynı image'a ikinci bir ad verir (aynı IMAGE ID).

> **Uyarı — Kimlik bilgileri nerede saklanır?** `podman login` başarılı olunca kullanıcı adı ve parolanız (veya token'ınız) bir `auth.json` dosyasına yazılır. Linux'ta varsayılan yer `${XDG_RUNTIME_DIR}/containers/auth.json`'dır (genellikle `/run/user/UID/...`; yeniden açılışta silinir); macOS ve Windows'ta `$HOME/.config/containers/auth.json`. Bilgiler **şifrelenmez**, yalnızca base64 ile kodlanır; dosyayı okuyabilen herkes parolanızı çözebilir. Bu dosyayı asla bir Git reposuna koymayın, ekran görüntüsünde göstermeyin; işiniz bitince `podman logout` yapın. Parolayı komut satırına yazmayın (`-p PAROLA` shell geçmişine düşer); ya `podman login`'in sorduğu yere yazın ya da `--password-stdin` kullanın (LAB-03-05). Mümkünse kişisel parolanız yerine registry'nin ürettiği **token** veya **robot hesabı** kullanın.

### 5.5 Container yaşam döngüsü

#### Durumlar

```mermaid
stateDiagram-v2
    [*] --> Created: podman create
    [*] --> Running: podman run
    Created --> Running: podman start
    Running --> Exited: ana süreç bitti / podman stop
    Exited --> Running: podman start
    Running --> Paused: podman pause
    Paused --> Running: podman unpause
    Exited --> [*]: podman rm
    Running --> [*]: podman rm -f
```

#### Temel komutlar

| Komut | Ne yapar | Sık seçenekler |
|---|---|---|
| `podman run IMAGE [KOMUT]` | Image'dan **yeni** bir container oluşturur ve başlatır; image yoksa önce indirir | `-d` arka planda (detach), `-it` etkileşimli terminal, `--name AD`, `--rm` bitince sil, `-p`, `-e`, `-v` |
| `podman ps` | Çalışan container'ları listeler | `-a` durmuş olanlar dahil, `--filter name=m03-` ada göre süz |
| `podman stop AD` | Ana sürece `SIGTERM` gönderir; 10 saniye içinde kapanmazsa `SIGKILL` | `-t 2` bekleme süresini 2 saniye yapar |
| `podman start AD` | Durmuş bir container'ı yeniden başlatır (yeni container oluşturmaz) | `-a` çıktıya bağlan |
| `podman restart AD` | Durdurur ve başlatır | — |
| `podman rm AD` | Durmuş container'ı siler | `-f` çalışıyorsa önce durdurup siler |
| `podman exec AD KOMUT` | **Çalışan** container'ın içinde ek bir komut çalıştırır | `-it` etkileşimli (ör. `podman exec -it AD bash`) |
| `podman logs AD` | Ana sürecin standart çıktı ve hata akışını gösterir | `-f` canlı izle, `--tail 20` son 20 satır |
| `podman inspect AD` | Container'ın bütün ayrıntılarını JSON olarak verir | `--format '{{.State.Status}}'` tek alan seç |
| `podman top AD` | Container'daki süreçleri gösterir | `pid user huser args` sütun seç |
| `podman port AD` | Yayımlanan portları gösterir | — |

`-it` aslında iki seçenektir: `-i` (interactive) standart girdiyi açık tutar, `-t` (tty) bir terminal ayırır. Container içinde etkileşimli bir shell istiyorsanız ikisi birlikte gerekir.

> **İpucu:** Container'lara her zaman `--name` ile anlamlı bir ad verin. Ad vermezseniz Podman `quirky_turing` gibi rastgele bir ad atar ve hangisinin ne olduğunu karıştırırsınız. Bu kursta lab container'larının adı `m03-` ile başlar; temizlik için `podman ps -a --filter name=m03-` kullanılır.

#### Ana süreç (PID 1) bitince container biter

Container'ın ömrü **ana sürecinin** ömrüdür. Image'ın varsayılan komutu (veya `podman run`'a verdiğiniz komut) container içinde PID 1 olarak başlar; bu süreç bittiği anda container `Exited` durumuna geçer. Bu yüzden:

- `podman run registry.access.redhat.com/ubi10/ubi:10.3 echo merhaba` "merhaba" yazar ve container hemen biter. Bu bir hata değildir; ana süreç işini bitirmiştir.
- Bir web sunucusu container'ı ön planda çalışan bir sunucu süreci gerektirir (ör. `httpd -D FOREGROUND`). Sunucu kendini arka plana atarsa (daemonize) PID 1 biter ve container kapanır.
- Ana süreç hata koduyla biterse (`Exited (1)`) neden `podman logs` ile görülür.

Container'ın çıkış kodunu `podman ps -a` çıktısındaki `STATUS` sütununda (`Exited (0)`, `Exited (137)`) veya `podman inspect --format '{{.State.ExitCode}}' AD` ile görürsünüz. 137 = 128 + 9, yani süreç `SIGKILL` (9) ile öldürülmüştür (M01 sinyaller).

> **Not — `CrashLoopBackOff`'un ön bilgisi:** Kubernetes ve OpenShift'te ana süreci sürekli hata vererek biten bir container defalarca yeniden başlatılır ve Pod `CrashLoopBackOff` durumunu gösterir. Teşhis yöntemi burada öğrendiğinizle aynıdır: önce logs (`oc logs`), sonra ana sürecin neden bittiği.

> **Not — PID 1 ve sinyaller:** Linux'ta PID 1 olan süreç, kendi sinyal işleyicisini tanımlamadıkça `SIGTERM`'i **görmezden gelir**. Bu yüzden bazı container'larda `podman stop` 10 saniye bekler ve sonra `SIGKILL` gönderir (çıkış kodu 137). İyi yazılmış container uygulamaları `SIGTERM`'i yakalayıp düzgün kapanır; LAB-03-04'teki `hello-web` bunu yapar.

### 5.6 Port yayımlama, ortam değişkeni, volume

#### Port yayımlama: `-p HOST:CONTAINER`

Container'ın kendi ağ namespace'i vardır. Container içinde 8080 numaralı portu dinleyen bir web sunucusu, siz yayımlamadıkça ana makineden erişilemez. **Port yayımlama**, ana makinedeki bir portu container'daki bir porta yönlendirir (M02'deki NAT/port yönlendirme mantığı):

```text
podman run -p 8081:8080 ...
              │    └── container içindeki port (uygulamanın dinlediği)
              └─────── ana makinedeki port (sizin curl ile bağlanacağınız)
```

Sıra her zaman **önce ana makine, sonra container**'dır. Akılda tutmak için: "dışarıdan içeriye". `curl http://127.0.0.1:8081` isteği ana makinenin 8081 portuna gelir ve container'ın 8080 portuna iletilir.

> **Not — `localhost` değil `127.0.0.1`:** Rootless Podman'ın varsayılan ağ aracı `pasta`, ana makinede yayımlanan portu hem IPv4 hem IPv6 için dinler ve isteği container'a aynı protokolle iletir. `localhost` önce IPv6 adresi `::1`'e çözülür. Container'daki uygulama yalnızca IPv4 dinliyorsa (bu modüldeki `hello-web` ve `python3 -m http.server` örnekleri) bağlantı kabul edilip hemen kapanır ve `curl` boş döner (çıkış kodu `56`; `curl` IPv4'e geçmez). Apache (`httpd-24`) ve registry image'ı iki protokolü de dinlediği için onlarda `localhost` çalışır. Lablarda tutarlılık için Python sunucularına hep `127.0.0.1` ile bağlanırız (RHEL 10.3 GCP VM provasında gözlendi, 2026-12-08; ayrıntı LAB-03-03 Adım 2).

| Yazım | Anlamı |
|---|---|
| `-p 8080:8080` | Ana makinenin 8080'i → container'ın 8080'i (bütün arayüzlerde) |
| `-p 127.0.0.1:8080:8080` | Yalnızca ana makinenin kendisinden erişilebilir |
| `-p 8081:8080` | Ana makinede 8081, container'da 8080 |
| `-P` | Image'da `EXPOSE` ile belirtilen portları rastgele yüksek portlara yayımlar |

Aynı ana makine portu aynı anda yalnızca bir container'a (veya sürece) verilebilir; ikincisi `address already in use` hatası alır. Rootless Podman'da 1024'ün altındaki ana makine portları kullanılamaz (bölüm 5.8).

> **Not:** Image'daki `EXPOSE 8080` satırı portu **yayımlamaz**; yalnızca "bu uygulama 8080'i dinler" diye belgeler. Yayımlama her zaman `podman run -p` ile yapılır.

#### Ortam değişkeni: `-e` ve `--env-file`

Aynı image'ı farklı ortamlarda (test, üretim) farklı ayarlarla çalıştırmanın en yaygın yolu **ortam değişkenidir** (M01). Image yeniden oluşturulmaz; değer çalıştırırken verilir:

```bash
podman run -d --name m03-env-demo -e GREETING="Merhaba OpenShift" -e APP_VERSION=test registry.access.redhat.com/ubi10/ubi:10.3 sleep 300
podman exec m03-env-demo env | grep -E 'GREETING|APP_VERSION'
podman rm -f m03-env-demo
```

**Açıklama:** `-e AD=DEĞER` container'a bir ortam değişkeni verir; birden fazla `-e` yazılabilir. `podman exec ... env` container içindeki bütün ortam değişkenlerini yazar, `grep -E` ikisini süzer. Çok sayıda değişken için `--env-file dosya.env` kullanılır; dosyada her satır `AD=DEĞER` biçimindedir. Image'ın kendi varsayılanları (`Containerfile`'daki `ENV`) `-e` ile ezilir.

> **Uyarı:** Parola ve token gibi sırları `-e` ile vermek yaygındır ama `podman inspect` çıktısında açıkça görünür. Gerçek sırlar için Podman'da `podman secret`, OpenShift'te `Secret` kaynağı kullanılır (M07). Sırları **asla** image'ın içine (`ENV` veya dosya olarak) gömmeyin (bölüm 5.9).

#### Container dosya sistemi geçicidir

Container'ın çalışırken yazdığı her şey yazılabilir katmandadır (bölüm 5.3). `podman stop` / `podman start` ile bu veri korunur, ama `podman rm` ile container silindiğinde **veri de gider**. Aynı image'dan yeni bir container başlattığınızda image'ın temiz hali gelir. Kubernetes'te Pod'lar sık sık silinip yeniden oluşturulduğu için bu davranış orada daha da önemlidir.

#### Kalıcı veri: volume ve bind mount

| | Adlandırılmış volume (named volume) | Bind mount (dizin bağlama) |
|---|---|---|
| Ne | Podman'ın yönettiği, adı olan veri alanı | Ana makinedeki **sizin seçtiğiniz** bir dizin |
| Oluşturma | `podman volume create m03-data` (veya `-v` ilk kullanımda oluşturur) | Dizin önceden var olmalı |
| Kullanım | `-v m03-data:/srv/site` | `-v "$HOME/m03/site":/srv/site:Z` |
| Diskte nerede | Podman'ın depolama dizininde (rootless: `~/.local/share/containers/storage/volumes/`) | Sizin verdiğiniz yolda |
| Ne zaman | Veritabanı verisi, uygulamanın ürettiği dosyalar | Geliştirirken kaynak kodu / yapılandırmayı container'a vermek |
| İzinler | Podman ayarlar; genellikle sorunsuz | Ana makinedeki sahiplik ve SELinux etiketine bağlı; sık hata kaynağı |

`-v KAYNAK:HEDEF[:SEÇENEKLER]` biçiminde: kaynak bir adsa volume, `/` veya `./` ile başlayan bir yolsa bind mount'tur. Volume'ları `podman volume ls`, `podman volume inspect AD`, `podman volume rm AD` ile yönetirsiniz.

#### SELinux ve `:Z` (Linux)

RHEL'de SELinux açıktır ve container süreçleri yalnızca container'lar için etiketlenmiş dosyalara erişebilir. Ev dizininizdeki bir klasörü bind mount ile verdiğinizde container süreci onu okuyamaz ve `Permission denied` alırsınız, **dosya izinleri doğru olsa bile**. Çözüm, bağlamanın sonuna `:Z` veya `:z` eklemektir; Podman dizini uygun SELinux etiketiyle yeniden etiketler:

| Seçenek | Anlamı |
|---|---|
| `:Z` | Dizini **yalnızca bu container** kullanabilecek şekilde etiketler (özel etiket) |
| `:z` | Dizini **birden fazla container** paylaşabilecek şekilde etiketler |

> **Uyarı:** `:Z`'yi `/home`, `/etc`, `/usr` gibi sistem dizinlerine veya ev dizininizin tamamına **uygulamayın**; bu dizinlerin SELinux etiketini değiştirir ve sistemi bozabilir. Yalnızca lab için oluşturduğunuz alt dizinlere (ör. `~/m03/site`) uygulayın. SELinux'u kapatmak bir çözüm değildir (M11).

#### macOS ve Windows'ta bind mount farkı

Podman machine'de container'lar Linux VM'inde çalıştığı için bind mount edilen dizin önce sizin bilgisayarınızdan VM'e paylaşılır, sonra container'a bağlanır. Sonuçları:

- Varsayılan olarak yalnızca belirli dizinler VM ile paylaşılır (macOS'ta ev dizininiz dahil). Lab dizinlerini ev dizininizin altında tutun (`$HOME/m03/...`). Varsayılan paylaşım listesi **doğrulanmalı**.
- macOS'ta `:Z` ile etiketleme bazı sürümlerde `lsetxattr ... operation not supported` hatası verebilir. Bu hatayı alırsanız `:Z`'yi kaldırarak deneyin; macOS'taki dosyalarda SELinux etiketi yoktur.
- Windows'ta yol yazımı ve `:Z` davranışı **doğrulanmalı**; Git Bash'te `MSYS_NO_PATHCONV=1` gerekir (bölüm 3.3).
- Dosya paylaşımı, Linux'taki yerel diske göre daha yavaştır.

### 5.7 `Containerfile` ile image oluşturma

Kendi uygulamanızın image'ını oluşturmak için bir **`Containerfile`** yazarsınız: taban image'dan başlayarak hangi adımlarla son image'a varılacağını anlatan bir tarif. Biçim Docker'ın `Dockerfile`'ı ile **aynıdır**; Podman iki dosya adını da tanır (önce `Containerfile`, yoksa `Dockerfile`). Image'ı `podman build` oluşturur (arka planda Buildah kütüphanesini kullanır).

#### Örnek: `hello-web`

Bu modülün lablarında küçük bir Python web uygulamasını (`hello-web`) paketleyeceksiniz. Uygulama 8080 portunu dinler, `GREETING` ortam değişkenindeki karşılama metnini ve bir ziyaret sayacını döndürür, `/healthz` adresinde `ok` yanıtı verir (M04'te sağlık kontrolü için kullanılacak). İlk `Containerfile` şöyledir:

```dockerfile
# hello-web v1 - a first, intentionally simple image
FROM registry.access.redhat.com/ubi10/ubi:10.3

# Debug tools; LAB-03-06 asks whether we really need them
RUN dnf install -y procps-ng && dnf clean all

WORKDIR /app
COPY app.py /app/app.py
RUN mkdir -p /app/data

ENV GREETING="Merhaba" \
    APP_VERSION="v1"

EXPOSE 8080
CMD ["python3", "/app/app.py"]
```

#### Yönergeler

| Yönerge (instruction) | Ne yapar | Katman üretir mi? |
|---|---|---|
| `FROM image` | Taban image'ı seçer. Her `Containerfile` bununla başlar. | Taban katmanları getirir |
| `RUN komut` | Build sırasında, image'ın içinde bir komut çalıştırır (paket kurma, dizin oluşturma) | Evet |
| `COPY kaynak hedef` | Build bağlamındaki dosyaları image'a kopyalar | Evet |
| `WORKDIR yol` | Sonraki komutların ve container'ın çalışma dizinini ayarlar (yoksa oluşturur) | Meta veri |
| `ENV AD=DEĞER` | Image'a varsayılan ortam değişkeni koyar; build sırasında ve çalışırken geçerlidir | Meta veri |
| `EXPOSE port` | Uygulamanın dinlediği portu **belgeler** (yayımlamaz) | Meta veri |
| `USER uid` | Sonraki `RUN` komutlarının ve container'ın hangi kullanıcıyla çalışacağını belirler | Meta veri |
| `ENTRYPOINT [...]` | Container'ın **sabit** ana komutu | Meta veri |
| `CMD [...]` | Varsayılan komut veya `ENTRYPOINT`'e varsayılan argümanlar; `podman run IMAGE KOMUT` ile **ezilir** | Meta veri |
| `LABEL anahtar=değer` | Image'a açıklayıcı meta veri ekler (sürüm, sahip) | Meta veri |
| `ARG AD` | Yalnızca build sırasında geçerli değişken (`--build-arg`) | — |

#### `ENTRYPOINT` ile `CMD` farkı

| Tanım | `podman run IMAGE` | `podman run IMAGE python3 --version` |
|---|---|---|
| Yalnızca `CMD ["python3", "/app/app.py"]` | `python3 /app/app.py` çalışır | `python3 --version` çalışır (CMD tamamen ezilir) |
| `ENTRYPOINT ["python3"]` + `CMD ["/app/app.py"]` | `python3 /app/app.py` | `python3 python3 --version` (argümanlar ENTRYPOINT'in sonuna eklenir; muhtemelen hata) |

Kural: "Bu image her zaman şu programı çalıştırır" diyorsanız `ENTRYPOINT`; "varsayılan budur ama değiştirilebilir" diyorsanız `CMD`. Başlangıçta yalnızca `CMD` kullanmak hata ayıklamayı kolaylaştırır (`podman run -it IMAGE bash` ile içine bakabilirsiniz). `ENTRYPOINT`'i geçici olarak değiştirmek için `podman run --entrypoint` kullanılır.

> **Not — JSON biçimi (exec form):** `CMD ["python3", "/app/app.py"]` biçimi komutu doğrudan çalıştırır; uygulama PID 1 olur ve `podman stop`'un gönderdiği `SIGTERM`'i alır. `CMD python3 /app/app.py` (shell form) ise komutu `/bin/sh -c` içinde çalıştırır; PID 1 shell olur ve sinyaller uygulamaya ulaşmayabilir. Her zaman JSON biçimini tercih edin.

#### Build bağlamı ve `.containerignore`

```bash
podman build -t localhost/hello-web:v1 .
```

Sondaki `.` **build bağlamıdır**: Podman bu dizindeki dosyaları build'e gönderir ve `COPY` yalnızca bu dizinin içinden dosya alabilir. `COPY ../baska/dosya .` çalışmaz. `-t` (tag) image'a ad verir. `-f YOL` farklı adda veya yerde bir `Containerfile` belirtir.

Build bağlamında image'a girmemesi gereken dosyalar varsa (`.git`, notlar, gizli dosyalar, büyük test verileri) bağlam dizinine bir **`.containerignore`** dosyası koyarsınız; biçimi `.gitignore`'a benzer. Podman `.containerignore` yoksa `.dockerignore`'u da okur.

#### Katman önbelleğini verimli kullanmak

Podman her yönergenin sonucunu bir katman olarak saklar. Bir sonraki build'de bir yönerge **ve ondan öncekilerin hepsi** değişmemişse katman yeniden oluşturulmaz, önbellekten kullanılır (çıktıda `Using cache`). Bir adım değiştiği anda o adım ve **sonraki bütün adımlar** yeniden çalışır.

Bu yüzden sık değişen şeyler (uygulama kodu) sona, seyrek değişen şeyler (paket kurulumu) başa yazılır:

| Kötü sıra | İyi sıra |
|---|---|
| `COPY app.py` → `RUN dnf install ...` | `RUN dnf install ...` → `COPY app.py` |
| Her kod değişikliğinde paket kurulumu baştan çalışır (dakikalar) | Kod değişince yalnızca `COPY` ve sonrası çalışır (saniyeler) |

Ayrıca `RUN dnf install ... && dnf clean all` gibi kurulum ve temizlik **aynı `RUN` satırında** yapılır. Ayrı satırlarda yapılırsa silinen dosyalar önceki katmanda durmaya devam eder ve image küçülmez.

### 5.8 Rootless ve root olmayan kullanıcı

Bu bölümde birbirine çok karıştırılan **iki ayrı kavram** var:

| | (a) Rootless Podman | (b) Image içindeki kullanıcı (`USER`) |
|---|---|---|
| Soru | Podman'ı ve container'ları **ana makinede kim** çalıştırıyor? | Container **içindeki süreç** hangi UID ile çalışıyor? |
| Nasıl belirlenir | Podman'ı `sudo`'suz çalıştırmak | `Containerfile`'daki `USER` veya `podman run --user` |
| Koruduğu şey | Ana makine: container'dan kaçan bir saldırgan yalnızca sizin yetkilerinize sahip olur | Container'ın kendisi ve paylaşılan veriler: uygulama içeride de root değildir |
| OpenShift karşılığı | Node'da CRI-O ve güvenlik politikaları (M09, M33) | OpenShift container'ı **rastgele bir UID** ile çalıştırır |

#### (a) Rootless Podman nasıl çalışır?

Docker geleneksel olarak root yetkili bir daemon ile çalışır; Podman ise daemon kullanmaz ve container'ları sizin kullanıcınızla başlatabilir. Rootless çalışmanın anahtarı **kullanıcı namespace'idir**: container içindeki UID'ler ana makinedeki başka UID'lere eşlenir.

```text
Container içi UID            Ana makinedeki UID (kullanıcı ogrenci, UID 1000)
0 (root)          ───────>   1000 (ogrenci — sizin kendi UID'niz)
1 … 65536         ───────>   524288 … 589823 (/etc/subuid'deki alt aralık)
```

Yani container içinde `id` komutu `uid=0(root)` yazsa da ana makinede o süreç **sizin kullanıcınızla** çalışır ve sizin yapamadığınız hiçbir şeyi yapamaz. Bu eşlemeyi `podman unshare cat /proc/self/uid_map` ile görebilirsiniz (LAB-03-06).

Rootless çalışmanın pratik sonuçları:

- **Image'lar ve container'lar kullanıcıya özeldir.** Rootless image'larınız `~/.local/share/containers/storage` altındadır. `sudo podman images` başka (root'un) bir listeyi gösterir. "Image'ım kayboldu" diyen öğrencilerin çoğu bir kez `sudo podman`, bir kez `podman` çalıştırmıştır.
- **1024 altı portlar:** Linux'ta normal kullanıcılar 1024'ün altındaki portları dinleyemez (`net.ipv4.ip_unprivileged_port_start`, varsayılan 1024). Bu yüzden rootless Podman'da `-p 80:8080` hata verir. Varsayılan rootless ağ kipinde (`pasta`) portu `pasta` aracı kendisi açar ve hata şudur: `Error: pasta failed with exit code 1:` ardından `Listen failed for HOST TCP port */80: Permission denied` ve `Couldn't listen on requested ports`. Container'ı kullanıcı tanımlı bir köprü ağına (`podman network create` ile oluşturulan ağ) bağladığınızda ise portu `rootlessport` açar ve hata `Error: rootlessport cannot expose privileged port 80, you can add 'net.ipv4.ip_unprivileged_port_start=80' to /etc/sysctl.conf (currently 1024), or choose a larger port number (>= 1024): listen tcp :80: bind: permission denied` olur (iki metin de RHEL 10.3 GCP VM provasından, 2026-12-08). Çözüm her iki durumda da yüksek bir port kullanmaktır (`-p 8080:8080`). Bu ayarı değiştirmek mümkündür ama sistem genelinde bir güvenlik ayarıdır; lablarda yapmayacağız. macOS'ta Podman machine ile davranış farklı olabilir (doğrulanmalı).
- **Ağ:** Rootless container'ların ağ bağlantısı varsayılan olarak kullanıcı alanında çalışan `pasta` aracıyla sağlanır; `-p` ile yayımlanan portları da `pasta` dinler ve istemcinin gerçek kaynak adresini container'a iletir. Bu yüzden uygulama loglarında gördüğünüz istemci adresi ortama göre değişir. (Eski `slirp4netns` desteği Podman 6'da kaldırıldı.)
- **Kalıcılık:** Rootless container'lar oturumunuza bağlı süreçlerdir. SSH oturumunu kapattığınızda container'ların çalışmaya devam edip etmemesi `systemd` oturum ayarlarına bağlıdır (`loginctl enable-linger`; ayrıntısı M11). Lablar oturum içinde biter.

#### (b) Image içinde root olmayan kullanıcı

Rootless Podman'da container içindeki root ana makinede yetkisizdir; yine de container **içinde** uygulamanın root olarak çalışması iyi bir uygulama değildir: uygulamadaki bir açık, container içindeki her dosyayı değiştirmeye izin verir. Bu yüzden image'lar uygulamayı root olmayan bir kullanıcıyla çalıştırmalıdır:

```dockerfile
RUN mkdir -p /app/data && chgrp -R 0 /app && chmod -R g=u /app
USER 1001
```

#### OpenShift bağlantısı: rastgele UID ve root grubu

OpenShift varsayılan güvenlik ayarlarıyla (`restricted-v2` güvenlik bağlamı kısıtı, M09) container'ı image'da yazan `USER` ile değil, projeye ayrılmış aralıktan **rastgele bir UID** ile çalıştırır (ör. `1000680000`). Bu UID image'ın `/etc/passwd` dosyasında tanımlı değildir; OpenShift 4'te container çalışma zamanı CRI-O, container başlarken bu UID için `/etc/passwd`'e bir satır ekler (OCP 4.22 belgeleri, bölüm 15). Kullanıcı **root grubunun (GID 0) üyesidir**. Sonuçları:

1. Image root varsayıyorsa (ör. `/var/cache/app`'e root olarak yazmayı bekliyorsa) container `Permission denied` ile çöker.
2. Image sabit bir UID'ye (ör. 1001) güveniyorsa ve dizinleri yalnızca o UID'ye açmışsa yine çöker; çünkü çalışan UID 1001 değildir.
3. Doğru yaklaşım: uygulamanın **yazacağı** dizinleri root grubuna verip gruba sahiple aynı hakları tanımak: `chgrp -R 0 DİZİN && chmod -R g=u DİZİN`. Böylece hangi UID ile çalışırsa çalışsın, root grubunun üyesi olarak yazabilir.

Red Hat'in OpenShift belgesi bu kuralı "rastgele kullanıcı kimliklerini destekleme" (supporting arbitrary user IDs) başlığı altında anlatır (bölüm 15). Red Hat'in UBI tabanlı uygulama image'ları (ör. `ubi10/httpd-24`) bu kurala göre hazırlanır: varsayılan kullanıcı `1001`'dir, uygulama 8080'i dinler ve yazılan dizinler root grubuna açıktır. Bunu yerelde `podman run --user 12345:0 ...` ile taklit edebilirsiniz (LAB-03-06): `12345` image'da tanımlı olmayan bir UID, `0` root grubudur.

> **Not — Neden 12345, neden OpenShift'teki gibi büyük bir sayı değil?** Rootless Podman'da container içinde yalnızca kullanıcı namespace'inde eşlenmiş UID'ler kullanılabilir: 0 (sizin UID'niz) ve `/etc/subuid`'deki aralığın büyüklüğü kadarı (çoğu sistemde 1–65536). `--user 1000680000` gibi aralık dışı bir UID ile container başlatılamaz. Yerel testte aralık içinde, image'da tanımlı olmayan herhangi bir UID OpenShift'in davranışını taklit etmeye yeter.

> **Not:** `USER` yönergesinde yalnızca UID verirseniz (`USER 1001`) ve bu kullanıcının image'ın `/etc/passwd` dosyasında bir girişi yoksa süreç root grubuyla (GID 0) çalışır. Bu, OpenShift'in davranışıyla uyumludur. Podman da `--user` veya `USER` ile verilen ve image'da tanımlı olmayan bir UID için container başlarken `/etc/passwd`'e adı UID'nin kendisi olan bir satır ekler; bu yüzden container içinde `id` komutu `uid=1001(1001)` gibi bir çıktı verir.

> **Not — Neden image'lar 8080 dinler?** Root olmayan süreçler 1024 altı portları varsayılan olarak dinleyemez. OpenShift için hazırlanan image'lar bu yüzden 80 yerine 8080, 443 yerine 8443 gibi portları dinler. Dışarıya 80/443 üzerinden sunmak OpenShift'te `Route`'un işidir (M06).

### 5.9 Image boyutu ve güvenliğine giriş

Image'ın her baytı indirilir, saklanır ve taranır. Image'daki her paket, bir gün güvenlik açığı çıkabilecek bir yazılımdır. Küçük ve sade image hem daha hızlı hem daha güvenlidir.

#### Taban image seçimi: UBI ailesi

Red Hat'in **UBI** (Universal Base Image) image'ları RHEL paketlerinden oluşur, Red Hat hesabı olmadan çekilebilir ve kendi image'ınızın tabanı olarak serbestçe dağıtılabilir. UBI 10 ailesinden bu modülde kullandıklarımız:

| Image | İçerik | Paket yöneticisi | Açılmış boyut (amd64, `10.3`) |
|---|---|---|---|
| `registry.access.redhat.com/ubi10/ubi:10.3` | Standart: `bash`, `dnf`, `python3` (3.12), `curl`, `vi` | `dnf` | ~220 MB |
| `registry.access.redhat.com/ubi10/ubi-minimal:10.3` | Küçültülmüş: `bash`, `curl`; Python yok | `microdnf` | ~88 MB |
| `registry.access.redhat.com/ubi10/ubi-micro:10.3` | En küçük: `bash`, temel komutlar; paket yöneticisi yok | Yok | ~24 MB |
| `registry.access.redhat.com/ubi10/httpd-24:10.3` | Apache HTTP Server; `USER 1001`, port 8080 | `dnf` | ~285 MB |

Boyutlar ve içerik bilgisi registry'deki `10.3` image'larının katmanlarından okunmuştur (2026-12-07, yalnızca amd64). `podman images`'ın göstereceği boyut biraz farklı olabilir. Dört image da `amd64` ve `arm64` için yayımlanmaktadır.

> **Not:** UBI'nın kendi paket deposu, RHEL paketlerinin bir alt kümesini içerir ve abonelik gerektirmez. Abonelikli bir RHEL makinesinde build yaptığınızda container'a makinenin abonelik depoları da açılabilir; ama yalnızca UBI depolarından kurulan paketlerle oluşturulan image'ı serbestçe dağıtabilirsiniz. GCP PAYG (RHUI) makinesinde build sırasında yalnızca UBI depoları kullanıldı; build çıktısındaki `subscription-manager` uyarısı zararsızdır (RHEL 10.3 GCP VM provası, 2026-12-08; LAB-03-04).

#### Çok aşamalı build

Bir uygulamayı **oluşturmak** için gereken araçlar (derleyici, paket yöneticisi, test araçları) onu **çalıştırmak** için gerekmez. Çok aşamalı build'de bu iki iş ayrılır:

```dockerfile
# Stage 1: just a name for the tiny runtime base
FROM registry.access.redhat.com/ubi10/ubi-micro:10.3 AS micro

# Stage 2: copy micro's root filesystem and install python3 into it with dnf
FROM registry.access.redhat.com/ubi10/ubi:10.3 AS build
COPY --from=micro / /rootfs/
RUN dnf install -y --installroot=/rootfs --releasever=/ ... python3

# Stage 3: the tiny base again, overlaid with the result
FROM registry.access.redhat.com/ubi10/ubi-micro:10.3
COPY --from=build /rootfs/ /
```

Okuma: `ubi-micro`'da paket yöneticisi yoktur. Bu yüzden `ubi-micro`'nun dosya sistemi, `dnf`'i olan tam `ubi` image'ına `/rootfs` dizini olarak kopyalanır; `dnf --installroot=/rootfs` paketleri bu dizine kurar; son aşama yine `ubi-micro`'dan başlar ve hazırlanan dosya sistemini üstüne kopyalar. İkinci aşamadaki `dnf` ve bütün build araçları son image'a **girmez**; yalnızca `COPY --from=build` ile alınan dosyalar girer. Sonuç: daha küçük image ve içinde paket yöneticisi olmadığı için daha küçük saldırı yüzeyi.

Neden boş bir dizine değil de `ubi-micro`'nun kopyasına kuruyoruz? Her RHEL tabanlı image'da, içindeki paketlerin listesini tutan bir RPM veritabanı vardır (`/usr/lib/sysimage/rpm/rpmdb.sqlite`). Boş bir dizine kurup sonucu `ubi-micro`'nun üstüne kopyalasaydınız, yeni veritabanı `ubi-micro`'nunkinin **üzerine yazılırdı**: image'da `ubi-micro`'dan gelen paketler dururken veritabanı yalnızca sonradan kurulanları bilirdi ve güvenlik tarayıcıları (M33) bu paketleri göremezdi. `ubi-micro`'nun kopyasına kurunca `dnf` mevcut paketleri tanır, yalnızca eksikleri ekler ve veritabanı eksiksiz kalır. Ayrıca `--setopt=reposdir=/etc/yum.repos.d` build image'ındaki depo tanımlarını, yani UBI depolarını kullandırır; yalnızca UBI depolarından gelen paketlerle oluşturulan image serbestçe dağıtılabilir (yukarıdaki not; abonelikli makinedeki ek depolar için doğrulanmalı).

Yöntem, Red Hat'in RHEL 10 belgesindeki "Using the UBI micro images" anlatımını izler (bölüm 15). Red Hat'in örneğinde son aşama `FROM micro` (ilk aşamanın adı) diye yazılır; biz aynı image'ı tam adıyla yazıyoruz, çünkü LAB-03-08'deki kontrol her `FROM` satırında sürüm tag'i arar. İkisi aynı image'dır. Tam hali LAB-03-06'da; RHEL 10.3 GCP VM provasında (2026-12-08) sorunsuz build edildi: 27 paket kuruldu, son image 123 MB, RPM veritabanında 53 paket (`ubi-micro`'nun 26'sı dahil).

#### Kontrol listesi

| Kural | Neden | Nasıl |
|---|---|---|
| Küçük taban | Daha az paket = daha az açık, daha hızlı çekme | `ubi-minimal`, `ubi-micro`, çok aşamalı build |
| Gereksiz paket kurmama | "Belki lazım olur" diye kurulan `vim`, `gcc`, `git` saldırı yüzeyidir | Hata ayıklama araçlarını image'a değil, gerektiğinde geçici bir container'a koyun |
| Kurulum ve temizlik aynı `RUN`'da | Ayrı katmanda silinen dosya image'da kalır | `RUN dnf install -y X && dnf clean all` |
| Sırları image'a gömmeme | Her katman ve `ENV` değeri `podman history` / `podman inspect` ile okunabilir; image bir registry'ye gidince herkes görebilir | Sırları çalışırken verin (`podman secret`, OpenShift `Secret`) |
| Root olmayan kullanıcı | Uygulamadaki açığın etkisini sınırlar; OpenShift uyumu | `USER 1001`, `chgrp 0` + `chmod g=u` |
| Güvenilir kaynak | Kimin yayımladığı belli olmayan image'da ne olduğunu bilemezsiniz | Resmî/doğrulanmış yayımcılar, Red Hat Ecosystem Catalog |
| Tag sabitleme | `latest` her an değişebilir | `FROM ...:10.3`; daha katı: digest |
| `.containerignore` | `.git`, notlar, anahtarlar yanlışlıkla `COPY . /app` ile image'a girmesin | Bağlam dizinine `.containerignore` |

> **Uyarı — Silinen sır silinmez:** Bir `Containerfile`'da `COPY parola.txt` ve sonraki satırda `RUN rm parola.txt` yazarsanız dosya **önceki katmanda durmaya devam eder**. Katmanı dışa aktaran herkes dosyayı okuyabilir. `ENV DB_PASSWORD=...` ise doğrudan `podman inspect` ve `podman history` çıktısında görünür. Sır image'a bir kez girdiyse o image'ı yayımlanmış sayın ve sırrı değiştirin.

Image'ları bilinen güvenlik açıklarına karşı tarayan araçlar (ör. Red Hat Advanced Cluster Security, açık kaynak tarayıcılar) M33'te anlatılır.

### 5.10 `podman pod` ile Pod kavramına geçiş

Bazen iki container birbirine çok sıkı bağlıdır: bir web uygulaması ve onun loglarını toplayan yardımcı süreç, ya da bir uygulama ve önündeki küçük bir vekil sunucu (proxy). Bunları ayrı ayrı yayımlayıp ağ üzerinden konuşturmak yerine **aynı ağ namespace'ini paylaşan** bir grup halinde çalıştırabilirsiniz. Bu gruba **Pod** denir. Ad, Kubernetes'ten gelir ve anlamı aynıdır.

```mermaid
flowchart LR
    U["curl localhost:8080<br/>(ana makine)"] -->|"-p 8080:8080<br/>(Pod düzeyinde)"| P
    subgraph P["Pod: m03-pod (ortak ağ namespace'i, tek IP)"]
        I["infra container<br/>(namespace'leri tutar)"]
        W["web<br/>httpd :8080"]
        C["client<br/>curl localhost:8080"]
        C -->|localhost| W
    end
```

Pod'un özellikleri:

- Pod içindeki container'lar **aynı IP adresini ve aynı `localhost`'u** paylaşır. Biri 8080'i dinliyorsa diğeri `localhost:8080` ile ona ulaşır. Bu nedenle iki container aynı portu dinleyemez.
- Port yayımlama container'a değil **Pod'a** yapılır (`podman pod create -p ...`).
- Podman her Pod için küçük bir **infra container** başlatır; namespace'leri o tutar, diğer container'lar ona katılır. Kubernetes'teki karşılığı "pause" container'ıdır.
- Dosya sistemleri **paylaşılmaz**; her container'ın kendi image'ı ve dosya sistemi vardır (paylaşım için volume gerekir).

| Komut | Ne yapar |
|---|---|
| `podman pod create --name m03-pod -p 8080:8080` | Pod'u (ve infra container'ını) oluşturur |
| `podman run -d --pod m03-pod --name m03-web IMAGE` | Container'ı Pod'a katarak başlatır |
| `podman pod ps` | Pod'ları listeler |
| `podman ps -a --pod` | Container'ları ait oldukları Pod ile listeler |
| `podman pod stop/start/rm m03-pod` | Pod'u bütün container'larıyla yönetir |

#### Kubernetes YAML'ına ilk bakış

Podman çalışan bir Pod'un **Kubernetes YAML** tanımını üretebilir:

```bash
podman kube generate m03-pod -f m03-pod.yaml
```

Çıkan dosyada `apiVersion: v1`, `kind: Pod` ve `spec.containers` altında iki container görürsünüz. Bu, Kubernetes'in **bildirimsel** (declarative) çalışma biçiminin ilk örneğidir: "şu komutları çalıştır" yerine "istediğim durum budur" diyen bir dosya. M04'te bu dosyayı okumayı ve yazmayı öğreneceksiniz. Podman aynı dosyadan Pod'u yeniden oluşturabilir: `podman kube play m03-pod.yaml` (silmek için `podman kube down m03-pod.yaml`).

> **Not — Komut adı:** Eski Podman sürümlerinde komut `podman generate kube` biçimindeydi. Güncel belgelerde `podman kube generate` kullanılır; eski biçim hâlâ alt komut olarak listelenir (podman.io belgeleri, 2026-12-07). Bu kurs yeni biçimi kullanır.

### 5.11 Docker ile karşılaştırma

| Konu | Docker (Docker Engine) | Podman |
|---|---|---|
| Mimari | İstemci (`docker`) + root yetkili arka plan servisi (`dockerd`) | Daemon yok; her `podman` komutu container'ı doğrudan başlatır (`conmon` + `crun`) |
| Rootless | Destekler, ama varsayılan kurulum root daemon'dur | Varsayılan olarak rootless kullanılır |
| Komutlar | `docker run`, `docker build`, `docker ps` … | Büyük ölçüde aynı: `podman run`, `podman build`, `podman ps` …; `alias docker=podman` çoğu durumda çalışır |
| Image biçimi | OCI / Docker | OCI / Docker; aynı image'lar iki tarafta da çalışır |
| Tarif dosyası | `Dockerfile` | `Containerfile` veya `Dockerfile` (aynı biçim) |
| Pod | Yok | Var (`podman pod`), Kubernetes YAML üretip oynatabilir |
| `systemd` ile servis yapma | Daemon'a bağlı yeniden başlatma politikaları | `systemd` ile doğal bütünleşme (Quadlet; M11) |
| Çok container'lı uygulama | Docker Compose | `podman compose` (harici bir Compose sağlayıcısını çağırır) veya `podman kube play` |
| Grafik arayüz | Docker Desktop | Podman Desktop (ücretsiz, açık kaynak; Red Hat'in kendi derlemesi de vardır) |
| RHEL'de | Red Hat tarafından dağıtılmaz | RHEL ile gelir ve Red Hat tarafından desteklenir |

Compose hakkında kısa not: Docker Compose, birden fazla container'ı bir YAML dosyasıyla tanımlayıp birlikte başlatmaya yarar. Podman'da `podman compose` komutu sistemde kurulu bir Compose sağlayıcısını (ör. `docker-compose` veya `podman-compose`) çağırır. Bu kursta Compose kullanılmaz; çok container'lı uygulamaları Kubernetes YAML'ı ile tanımlayacağız (M04).

> **Not — Lisans:** Bazı container araçlarının masaüstü sürümleri, kurum büyüklüğüne göre ticari lisans koşullarına tabi olabilir. Bir aracı iş bilgisayarınıza kurmadan önce **kurumunuzun yazılım kurallarını kontrol edin**. Podman ve Podman Desktop açık kaynaktır.

---

## 6. Mimari

### Linux'ta Podman

```mermaid
flowchart TB
    U["Siz<br/>podman run ..."] --> P["podman (CLI)<br/>daemon yok; komut bitince çıkar"]
    P --> S["containers/storage<br/>image ve katmanlar<br/>~/.local/share/containers"]
    P --> I["containers/image<br/>registry ile konuşur<br/>(pull / push, auth.json)"]
    P --> CM["conmon<br/>container başına izleyici<br/>(log, çıkış kodu)"]
    CM --> RT["OCI runtime: crun<br/>container'ı oluşturur"]
    P --> NET["Ağ: netavark + pasta (rootless)"]
    RT --> K["Linux çekirdeği<br/>namespace · cgroup v2 · SELinux · seccomp"]
    K --> C1["Container süreci<br/>(PID 1 kendi namespace'inde)"]
    REG[("Registry<br/>registry.access.redhat.com<br/>quay.io · localhost:5000")] <--> I
```

Okuma ipuçları:

- `podman` komutu işini yapıp çıkar; container'ı ayakta tutan şey container başına bir küçük izleyici süreç olan **`conmon`**'dur. Bu yüzden Podman'da "daemon çöktü, bütün container'lar gitti" durumu yoktur.
- Container'ı çekirdek düzeyinde oluşturan **OCI runtime**'dır; RHEL 10'da varsayılan ve tek desteklenen runtime `crun`'dır, `runc` RHEL 10.0'da kaldırıldı (RHEL 10.0 sürüm notları, bölüm 15). Ön kontroldeki `runtime=` alanında bunu görürsünüz.
- Image'lar ve katmanlar `containers/storage` kütüphanesinin yönettiği dizinde durur: rootless için `~/.local/share/containers/storage`, root için `/var/lib/containers/storage`. M01'de OpenShift node'larında image'ların `/var/lib/containers` altında durduğunu söylemiştik: OpenShift'in container motoru **CRI-O** da aynı kütüphaneleri kullanır.
- Buildah (`podman build`) ve Skopeo (registry'deki image'ları indirmeden incelemek ve kopyalamak) aynı kütüphane ailesini paylaşır.

### macOS ve Windows'ta Podman machine

```mermaid
flowchart LR
    subgraph PC["Bilgisayarınız (macOS / Windows)"]
        CLI["podman (istemci)"]
        GV["Port yönlendirme<br/>localhost:8080 → VM"]
        FS["Ev dizininiz<br/>(bind mount kaynağı)"]
    end
    subgraph VM["Podman machine (Linux VM)<br/>macOS: libkrun/applehv · Windows: WSL"]
        SVC["Podman servisi (API)"]
        CT["Container'lar"]
        ST["Image deposu"]
    end
    CLI -- "SSH üzerinden API" --> SVC
    SVC --> CT
    SVC --> ST
    GV --> CT
    FS -. "dosya paylaşımı" .-> CT
```

- Terminalinizdeki `podman`, komutları VM içindeki Podman'a iletir; image'lar ve container'lar **VM'in içindedir**. Podman machine silinirse (`podman machine rm`) hepsi gider.
- `-p 8080:8080` ile yayımlanan port, bilgisayarınızın `localhost:8080` adresine yönlendirilir; tarayıcınızdan erişebilirsiniz.
- Podman 6 ile macOS'ta varsayılan sanal makine sağlayıcısı `libkrun` oldu (v6.0.0 sürüm notları). Windows'ta WSL kullanılır.
- Podman machine kapalıysa hiçbir `podman` komutu çalışmaz (bölüm 11).

## 7. Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu

| Ortam | Durum | Not |
|---|---|---|
| RHEL 10 (GCP PAYG VM, yerel VM), rootless Podman | Ana hedef | `container-tools` RHEL depolarından (GCP'de RHUI) kurulur. RHEL 10.3'te `podman-6.1.4-1.el10_3` (GCP PAYG VM, 2026-12-08). Durum: `DOCUMENTED` · VM provası yapıldı. |
| RHEL 9 | Uyumlu (beklenen) | Podman 5.x. Komutlar aynıdır; UBI 9 image'ları da vardır ama lablar UBI 10 kullanır. |
| Fedora, CentOS Stream, AlmaLinux, Rocky Linux 10 | Uyumlu (beklenen) | Doğrulanmadı. |
| Ubuntu / Debian | Kısmen | Depodaki Podman sürümü eski olabilir; SELinux yerine AppArmor vardır, `:Z` etkisizdir. |
| macOS Apple Silicon + Podman machine | Uyumlu | `arm64` image'lar iner; UBI 10 image'ları `arm64` yayımlanır. Bind mount ve `:Z` farkları bölüm 5.6. |
| macOS Intel | Kısıtlı | Podman 6.0 ile Intel Mac desteği kaldırıldı; 5.8.x bakım çizgisi (`versions.yaml`, `tools.podman.maintenance_line`) veya Linux VM. |
| Windows 11 + WSL + Podman machine | Uyumlu (koşullu) | Git Bash ile komutlar doğrulanmalı. |
| Windows 10 | Desteklenmez (Podman 6) | Podman 6.0 ile Windows 10 desteği kaldırıldı. Linux VM veya WSL2 içinde Podman (doğrulanmalı). |
| `linux-lab` container'ının içinde Podman | Desteklenmez (bu kursta) | İç içe container; ek yetki ister. M03'ü Podman'ın kurulu olduğu sistemde yapın. |
| Rootful Podman (`sudo podman`) | Lablarda kullanılmaz | Çalışır, ama rootless kavramlarını gizler ve image'lar ayrı depoda durur. |
| Docker | Lablarda kullanılmaz | Çoğu komut `docker` ile de çalışır; doğrulanmadı. |

### Sürüm notları

| Konu | Bilgi | Kaynak / durum |
|---|---|---|
| Podman güncel sürüm | v6.2.1; bakım çizgisi v5.8.11 | GitHub sürüm sayfası, `versions.yaml` (2026-12-07) |
| RHEL 10.1'deki Podman | 5.6 | Red Hat Jira RHEL-88463 (arama sonucu özeti) |
| RHEL 10.3'teki Podman | `podman-6.1.4-1.el10_3` (Buildah 1.45.2, `crun` 1.30.1, `conmon` 2.2.1) | RHEL 10.3 GCP PAYG VM'de `rpm -q` (2026-12-08) |
| Podman 6'da kaldırılanlar | cgroup v1, CNI, iptables, `slirp4netns`, BoltDB, Intel Mac, Windows 10 | Podman v6.0.0 sürüm notları |
| Podman 6 davranış değişikliği | `podman volume prune` varsayılan olarak yalnızca **adsız** (anonymous) volume'ları siler; adlandırılmışlar için `--all` | Sürüm notları ve `podman-volume-prune(1)` |
| Yapılandırma yeri | Dağıtım varsayılanları `/usr/share/containers`'a taşındı; `/etc/containers` yerel ayar için | RHEL 10.3 GCP VM'de doğrulandı (`containers-common-6.1-2.el10_3`; `short-name-mode` `/usr/share/containers/registries.conf.d/00-vendor.conf` içinde, 2026-12-08) |
| `podman kube generate` | Güncel ad; `podman generate kube` alt komut olarak listelenir | podman.io belgeleri |
| UBI 10 tag'leri | `10.0`, `10.1`, `10.2`, `10.3`, `latest` (`latest` = `10.3`, 2026-12-07) | `registry.access.redhat.com` tag listesi ve manifest digest'leri |

## 8. Uygulamalı Çalışma

Labları sırayla yapın. LAB-03-04'te oluşturduğunuz `hello-web` image'ı LAB-03-05, LAB-03-06 ve LAB-03-08'de kullanılır; bu yüzden LAB-03-04'ün temizliği image'ı **silmez**. Diğer her lab kendi oluşturduğu container, Pod ve volume'ları temizler.

| Lab | Başlık | Süre | Tür | Ortam |
|---|---|---|---|---|
| [`LAB-03-01`](labs/LAB-03-01-run-first-containers.md) | İlk Container'lar: Çalıştırma, İnceleme, Silme | 30 dk | rehberli | RHEL 10 · Linux · Podman machine |
| [`LAB-03-02`](labs/LAB-03-02-images-layers-tags.md) | Image, Katman, Tag ve Registry'de Arama | 25 dk | rehberli | RHEL 10 · Linux · Podman machine |
| [`LAB-03-03`](labs/LAB-03-03-ports-env-volumes.md) | Port, Ortam Değişkeni ve Volume | 35 dk | rehberli | RHEL 10 · Linux · Podman machine (bind mount farkı) |
| [`LAB-03-04`](labs/LAB-03-04-build-image-containerfile.md) | `Containerfile` ile Image Oluşturma | 40 dk | rehberli | RHEL 10 · Linux · Podman machine |
| [`LAB-03-05`](labs/LAB-03-05-push-to-registry.md) | Image'ı Registry'ye Gönderme | 20 dk | rehberli | RHEL 10 · Linux · Podman machine; quay.io isteğe bağlı |
| [`LAB-03-06`](labs/LAB-03-06-rootless-nonroot-slim-image.md) | Rootless, Root Olmayan Kullanıcı ve Küçük Image | 25 dk | rehberli | RHEL 10 · Linux · Podman machine (1024 altı port farkı) |
| [`LAB-03-07`](labs/LAB-03-07-podman-pod-to-kube-yaml.md) | `podman pod` ve Kubernetes YAML'ına İlk Bakış | 20 dk | rehberli | RHEL 10 · Linux · Podman machine |
| [`LAB-03-08`](labs/LAB-03-08-harden-image-challenge.md) | Challenge: Bozuk ve Şişkin Image'ı Onarın | 20 dk | challenge | RHEL 10 · Linux · Podman machine |

**Öğrenci başına ortam:** Her öğrencinin kendi Podman'ı (kendi bilgisayarı veya kendi RHEL VM'i). Rootless Podman kullanıcıya özel olduğu için paylaşımlı bir Linux makinesinde her öğrenci kendi kullanıcısıyla çalışabilir; ancak yayımlanan portlar (8080, 8081, 5000) makine genelinde tektir, bu durumda her öğrenciye ayrı port aralığı verilmelidir.

**Lab çalışma dizini:** Bütün lablar dosyalarını `~/m03/` altında tutar.

## 9. Günlük Operasyon, Güvenlik, Performans, Yüksek Erişilebilirlik, Yedekleme

### Günlük operasyon: yer açma ve Podman machine

Container ve image'lar zamanla diskte yer kaplar. Önce ne kadar yer kullanıldığına bakın:

```bash
podman system df
```

**Açıklama:** Image'ların, container'ların ve volume'ların toplam ve geri kazanılabilir (`RECLAIMABLE`) boyutunu gösterir. `-v` ile ayrıntılı liste verir.

**Örnek çıktı:**

```text
TYPE           TOTAL       ACTIVE      SIZE        RECLAIMABLE
Images         6           2           812.4MB     403.1MB (50%)
Containers     3           1           1.2MB       0B (0%)
Local Volumes  1           1           4.1kB       0B (0%)
```

Hedefli temizlik her zaman önce gelir: `podman rm AD`, `podman rmi IMAGE`, `podman volume rm AD`.

> **Uyarı (yıkıcı işlem):** Aşağıdaki "prune" komutları **yalnızca bu kursa ait olanları değil**, kullanıcınıza ait bütün kullanılmayan nesneleri siler. Başka projeleriniz için tuttuğunuz image'lar ve volume'lardaki veriler de gidebilir. Çalıştırmadan önce `podman ps -a`, `podman images` ve `podman volume ls` ile ne silineceğini görün.
>
> | Komut | Ne siler |
> |---|---|
> | `podman container prune` | Durmuş bütün container'lar |
> | `podman image prune` | Adı/tag'i olmayan (`<none>`) image'lar |
> | `podman image prune -a` | Hiçbir container'ın kullanmadığı **bütün** image'lar |
> | `podman volume prune` | Podman 6: kullanılmayan adsız volume'lar; `--all` ile adlandırılmışlar da (Podman 5'te varsayılan davranış farklıydı) |
> | `podman system prune` | Durmuş container'lar, kullanılmayan ağlar, adsız image'lar ve derleme önbelleği; `-a` ve `--volumes` ile çok daha fazlası |

**Podman machine (macOS/Windows):**

| İş | Komut |
|---|---|
| Başlat / durdur | `podman machine start` / `podman machine stop` |
| Durum | `podman machine list`, `podman machine info` |
| VM içine shell | `podman machine ssh` |
| Ayarları değiştir (makine durmuşken) | `podman machine set --cpus 4 --memory 4096` |
| Sıfırdan oluşturma (son çare; bütün image ve container'lar silinir) | `podman machine rm` ve ardından `podman machine init` |

Çalışmanız bitince `podman machine stop` ile VM'i durdurmak bilgisayarınızın belleğini rahatlatır.

### Güvenlik

- Rootless çalışın; `sudo podman` alışkanlık olmasın.
- Image'ları tam adla ve sürüm tag'iyle çekin; güvenilir yayımcıları tercih edin.
- Sırlar image'a girmez; `podman login` sonrası `auth.json`'u koruyun, iş bitince `podman logout`.
- Image içinde root olmayan kullanıcı; yazılan dizinler root grubuna (`chgrp 0`, `chmod g=u`).
- SELinux'u kapatmayın; bind mount için `:Z` (yalnızca kendi lab dizinlerinize).

### Performans

Yalnızca gözlem düzeyinde: `podman stats --no-stream` container'ların anlık CPU ve bellek kullanımını gösterir; `podman run --memory 256m --cpus 0.5 ...` cgroup sınırı koyar. Ayrıntılı kaynak yönetimi M04 (`requests`/`limits`) ve M35'te.

### Yüksek erişilebilirlik

Bu modülde uygulanmaz. Tek bir makinedeki container'ın yüksek erişilebilirliği yoktur; bu ihtiyaç Kubernetes/OpenShift'in (birden fazla node, `Deployment`) işidir.

### Yedekleme

Bu modülde uygulanmaz. Akılda tutulacak ilke: image'lar registry'de saklanır ve yeniden oluşturulabilir; **veri** volume'dadır ve yedeklenmesi gereken odur. Registry erişimi olmayan bir sınıf için image'ı dosyaya aktarmak mümkündür (`podman save -o dosya.tar IMAGE` / `podman load -i dosya.tar`).

## 10. Otomasyon

Bu modülde her şey elle yapılır; "önce elle, sonra otomasyon" ilkesi. İki ileri adımın yerini bilin:

- **Bildirimsel tanım:** `podman kube generate` / `podman kube play` (bölüm 5.10) bir Pod'u dosyadan yeniden oluşturmanın ilk adımıdır; Kubernetes'te bu yöntemin kendisini kullanacaksınız (M04).
- **Image build'in pipeline'a taşınması:** `podman build` ve `podman push` adımları M28'de bir CI/CD hattına (OpenShift Pipelines) taşınacak. Elle yazdığınız `Containerfile` orada da aynı kalır.

## 11. Sık Karşılaşılan Sorunlar ve Sorun Giderme

### Genel akış: "Container çalışmıyor"

1. **Durum ne?** → `podman ps -a --filter name=AD` (`Up`, `Exited (N)`, `Created`)
2. **Ana süreç ne dedi?** → `podman logs AD` (son satırlar değil, **ilk** hata satırı çoğu zaman köke yakındır)
3. **Çıkış kodu ne?** → `podman inspect --format '{{.State.ExitCode}}' AD` (`0` işi bitti, `1` uygulama hatası, `125` Podman'ın kendisi container'ı oluşturamadı, `126` komut çalıştırılamadı, `127` komut bulunamadı, `137` `SIGKILL`/bellek)
4. **Hangi komutla başladı, hangi kullanıcıyla?** → `podman inspect --format '{{.Config.Cmd}} {{.Config.User}}' AD`
5. **İçine bakmak gerekirse** → çalışıyorsa `podman exec -it AD bash`; çıkıyorsa aynı image'ı shell ile başlatın: `podman run --rm -it --entrypoint bash IMAGE`
6. **Ağ mı?** → `podman port AD`, ana makinede `ss -tlnp`, container içinde uygulamanın hangi adreste dinlediği (`127.0.0.1` değil `0.0.0.0` olmalı)

### Belirti tablosu

| Belirti | Olası neden | Teşhis komutu | Çözüm |
|---|---|---|---|
| `Error: ... bind: address already in use` | Ana makine portu başka container veya süreçte | `podman ps --format '{{.Names}} {{.Ports}}'`, `ss -tlnp \| grep :8080` | Diğerini durdurun veya başka port kullanın (`-p 8081:8080`) |
| `the container name "m03-web" is already in use` | Aynı adla durmuş bir container var | `podman ps -a --filter name=m03-web` | `podman rm m03-web` veya `podman start m03-web` (yeniden oluşturmak yerine) |
| `cannot remove container ... as it is running` | Çalışan container silinmeye çalışıldı | `podman ps` | Önce `podman stop`, sonra `podman rm`; ya da `podman rm -f` |
| Container başlıyor ve hemen `Exited (0)` | Ana süreç işini bitirdi (ör. `bash` terminalsiz başladı, `echo`) | `podman ps -a`, `podman inspect --format '{{.Config.Cmd}}'` | Uzun süren bir süreç çalıştırın veya etkileşimli için `-it` kullanın |
| Container hemen `Exited (1)` veya başka hata kodu | Uygulama hatası | `podman logs AD` | Log'daki ilk hatayı düzeltin |
| `Error: short-name resolution enforced but cannot prompt without a TTY` (betikte) veya `? Please select an image:` sorusu (terminalde) | Kısa image adı | — | Tam adı yazın: `registry.access.redhat.com/ubi10/ubi:10.3` |
| `manifest unknown` / `name unknown` | Image adı veya tag yanlış | `podman search --list-tags REGISTRY/DEPO` | Doğru tag'i seçin |
| `toomanyrequests` | Registry hız sınırı (Docker Hub) | — | Başka registry'deki eşdeğer image'ı kullanın veya giriş yapın |
| Bind mount: container içinde `Permission denied` (RHEL) | SELinux etiketi | `ls -Z ~/m03/site`, `sudo ausearch -m avc -ts recent` | `:Z` ekleyin (yalnızca lab dizinine) |
| Bind mount: dosyaları görüyor ama **yazamıyor** | Container içindeki UID (ör. 1001) ana makinede sizin UID'nize eşlenmiyor | `podman exec AD id`, `podman unshare ls -ln ~/m03/site` | Lab için `podman unshare chown` veya `--userns=keep-id` (ileri konu; LAB-03-03 notu) |
| macOS: `lsetxattr ... operation not supported` | macOS dosyasında SELinux etiketi ayarlanamıyor | — | `:Z`'yi kaldırın |
| `Error: pasta failed with exit code 1: Listen failed for HOST TCP port */80: Permission denied` (varsayılan ağ) veya `Error: rootlessport cannot expose privileged port 80, ...` (kullanıcı tanımlı köprü ağı) | Rootless'ta 1024 altı port | `cat /proc/sys/net/ipv4/ip_unprivileged_port_start` | `-p 8080:...` gibi yüksek port |
| `Error: pasta failed with exit code 1: Listen failed for HOST TCP port */8080: Address already in use` | Ana makinedeki port başka bir container'da veya süreçte | `podman ps --format '{{.Names}} {{.Ports}}'` | Diğer container'ı silin veya başka port seçin |
| `curl http://localhost:PORT/` boş dönüyor (çıkış kodu `56`), container `Up` | `localhost` önce IPv6 `::1`'e gidiyor; uygulama yalnızca IPv4 dinliyor | `curl -s http://127.0.0.1:PORT/` | `127.0.0.1` kullanın (bölüm 5.6'daki not) |
| `Cannot connect to Podman. Please verify your connection to the Linux system...` (macOS/Windows) | Podman machine çalışmıyor | `podman machine list` | `podman machine start` |
| `potentially insufficient UIDs or GIDs available in user namespace` | `/etc/subuid`/`/etc/subgid` girişi yok | `grep "^$(id -un):" /etc/subuid /etc/subgid` | Yerel kullanıcı için: `sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 $(id -un)` ve `podman system migrate`. GCP OS Login kullanıcısında `usermod` başarısız olur (kullanıcı `/etc/passwd`'de değil); önce `cat /etc/subuid` ile mevcut aralıklara bakıp çakışmayan bir aralığı elle ekleyin: `echo "$(id -un):524288:65536" \| sudo tee -a /etc/subuid /etc/subgid`, ardından `podman system migrate` (bölüm 3.2; OS Login'de doğrulanmalı). |
| `podman images` image'ımı göstermiyor | Image'ı `sudo podman` ile oluşturdunuz (veya tersi) | `sudo podman images` | Hep aynı kullanıcıyla çalışın; lablarda `sudo`'suz |
| Image çok büyük | Büyük taban, gereksiz paket, ayrı katmanda temizlik | `podman history IMAGE` | Bölüm 5.9 kontrol listesi |
| Her build'de paket kurulumu baştan çalışıyor | `COPY` paket kurulumundan önce | Build çıktısında `Using cache` yok | Sırayı değiştirin (bölüm 5.7) |
| `COPY failed: ... no such file or directory` | Dosya build bağlamında değil veya `.containerignore` dışladı | `ls` ile bağlam dizini, `cat .containerignore` | Dosyayı bağlama taşıyın; `podman build` komutunu doğru dizinde çalıştırın |
| `podman push` → `http: server gave HTTP response to HTTPS client` | Yerel registry HTTP, Podman HTTPS bekliyor | — | `--tls-verify=false` (yalnızca kendi yerel lab registry'niz için) |
| Container içinden `localhost:PORT` ana makinedeki servise ulaşmıyor | Container'ın `localhost`'u kendisidir | — | Ana makineye `host.containers.internal` adıyla ulaşılır (rootless `pasta` kipinde Podman bu adı varsayılan olarak `--map-guest-addr` ile ayarlanan bir adrese yönlendirir) veya iki container'ı aynı Pod'a koyun |
| OpenShift'te (veya `--user 12345:0` ile) `Permission denied` | Image root veya sabit UID varsayıyor | `podman run --rm --user 12345:0 IMAGE id` | Yazılan dizinlere `chgrp -R 0` + `chmod -R g=u` (bölüm 5.8) |

## 12. Gerçek Hayat Senaryosu

**Durum:** Bir geliştirme ekibi, kendi bilgisayarlarında Docker ile sorunsuz çalışan bir web uygulamasını OpenShift'e taşıdı. Image, Docker Hub'daki bir topluluk image'ını taban alıyor. OpenShift'te Pod başlıyor, birkaç saniye sonra kapanıyor ve durumu `CrashLoopBackOff`. Ekip "OpenShift'te bir sorun var" diyor. Sizden bakmanız isteniyor.

**Bu modülle nasıl yaklaşırsınız:**

1. **Logs:** Pod'un logunda (ileride `oc logs`) şu satır var: `PermissionError: [Errno 13] Permission denied: '/app/data/visits.txt'`. Bir dosya izni sorunu.
2. **Yerelde yeniden üretin:** OpenShift'in davranışını kendi makinenizde taklit edin:

   ```bash
   podman run --rm --user 12345:0 -p 8080:8080 EKIBIN-IMAGE-ADI
   ```

   Aynı hata yerelde de çıkıyor. Artık sorun "OpenShift'te" değil, image'da.
3. **Image'ı inceleyin:** `podman image inspect --format '{{.Config.User}}' EKIBIN-IMAGE-ADI` boş dönüyor, yani image root olarak çalışmayı varsayıyor. `podman run --rm --entrypoint ls EKIBIN-IMAGE-ADI -ld /app/data` → `drwxr-xr-x. 1 root root ...`: dizin root'a ait, grubun yazma hakkı yok.
4. **Kök neden (tek cümle):** Image, uygulamanın yazdığı `/app/data` dizinini yalnızca root'a açmış; OpenShift ise container'ı rastgele bir UID ve root grubuyla çalıştırdığı için uygulama bu dizine yazamıyor.
5. **Doğru çözüm:** `Containerfile`'a `RUN chgrp -R 0 /app && chmod -R g=u /app` ve `USER 1001` eklemek; mümkünse taban image'ı Red Hat UBI ile değiştirmek. Düzeltilmiş image'ı yerelde `--user 12345:0` ile test edip sonra göndermek.
6. **Yanlış çözümler:** `chmod 777` (herkese yazma), container'ı root olarak çalıştırmak için OpenShift'te güvenlik kısıtlarını gevşetmek (`anyuid`), "bizde çalışıyor" diyerek Docker'a geri dönmek.

Bu senaryonun neredeyse aynısını LAB-03-06'da adım adım, LAB-03-08'de rehbersiz yapacaksınız. OpenShift tarafındaki karşılığını M07 ve M08'de göreceksiniz.

## 13. Mini Proje

### "Kendi `hello-web`'iniz"

LAB-03-04 ve LAB-03-06'da oluşturduğunuz `hello-web`'i kişiselleştirip yayımlanabilir hale getirin. Bu çıktı, Seviye 0'ın bitirme projesi **CAP-00**'ın ilk yarısıdır (ikinci yarısı M04'te Kubernetes manifest'leri).

**Gereksinimler:**

1. Karşılama metni ve içerik size ait olsun (ör. adınız ve kısa bir tanıtım; `GREETING` varsayılanını değiştirin veya `app.py`'ye bir alan ekleyin).
2. `Containerfile` **çok aşamalı** olsun ve son aşama `USER` ile root olmayan bir kullanıcı tanımlasın; yazılan dizin root grubuna açık olsun.
3. Image `--user 12345:0` ile de çalışsın ve `/healthz` `ok` dönsün.
4. Image'a **sürüm tag'i** verin (`v1.0.0` gibi; `latest` değil) ve yerel registry'ye veya quay.io'ya gönderin (LAB-03-05).
5. Kısa bir `README.md` yazın: image'ın tam adı, çalıştırma komutu (`podman run ...`), image boyutu (`podman images` çıktısından), hangi kontrolleri yaptığınız.

**Teslim edilecekler:** `Containerfile`, `app.py` (değiştirdiyseniz), `.containerignore`, `README.md`. Bunları kişisel GitHub reponuza koyabilirsiniz.

> **Uyarı:** Repoya `auth.json`, parola, token veya quay.io robot hesabı bilgisi **koymayın**. README'de registry kullanıcı adınızın görünmesi sorun değildir; parola ve token asla.

**Değerlendirme ölçütleri:** çalışırlık (image başlıyor, `/` ve `/healthz` yanıt veriyor), root olmama (rastgele UID ile çalışıyor), tag disiplini (sürüm tag'i, `FROM` satırında sabit tag), README'nin açıklığı. Ayrıntılı ölçütler eğitmendedir.

**Temizlik:** Proje bittikten sonra yerel kopyaları silebilirsiniz: `podman rmi` ile image'lar; registry'deki kopyayı CAP-00 için saklayın.

## 14. Değerlendirme

- **Quiz:** [`quiz.md`](quiz.md) — 36 soru, yaklaşık 60 dakika: çoktan seçmeli, gerekçeli doğru/yanlış, kısa cevap, komut ve çıktı okuma, beş pratik görev ve iki sorun giderme senaryosu. Konular: container/VM karşılaştırması, namespace ve cgroup, image adı anatomisi, tag/digest, yaşam döngüsü, `-p` yönü, volume ve bind mount, `CMD`/`ENTRYPOINT`, build önbelleği, rootless ve rastgele UID, Pod ve `podman kube`. Cevap anahtarı eğitmen klasöründedir.
- **Hızlı not sayfası:** [`cheatsheet.md`](cheatsheet.md) — yaşam döngüsü ve image komutları, `run` seçenekleri, `Containerfile` yönergeleri, registry ve `podman pod` komutları, temizlik; en sık üç hata: port çakışması, kısa image adı, bind mount izni.
- **Challenge lab:** [`LAB-03-08`](labs/LAB-03-08-harden-image-challenge.md) — bozuk ve şişkin bir image'ı kontrol listesine göre rehbersiz onarma.
- **Mülakat soruları:** Quiz'in G bölümünde beş soru vardır: rootless ve rootful, katman/tag/digest, OpenShift'te rastgele UID, çok aşamalı build, Pod ve Podman/Docker farkı.

## 15. Kaynaklar

Doğrulama tarihi: 2026-12-07. docs.redhat.com sayfalarının bir kısmı otomatik erişime kapalı olduğundan bazı Red Hat içerikleri arama sonucu özetlerinden doğrulandı; bu maddeler ilk gerçek çalıştırmada kontrol edilmelidir. UBI image tag'leri, mimarileri, içerikleri ve boyutları doğrudan `registry.access.redhat.com` registry API'sinden okundu.

**Red Hat**

- RHEL 10, "Building, running, and managing containers": <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html-single/building_running_and_managing_containers/index>
- RHEL 10, "Adding software to a UBI container" — "Using the UBI micro images" (`ubi-micro`'nun kök dosya sistemine `dnf --installroot` ile yazılım ekleme): <https://docs.redhat.com/en/documentation/Red_Hat_Enterprise_Linux/10/html/building_running_and_managing_containers/adding-software-to-a-ubi-container>
- RHEL 10.0 sürüm notları, "Removed features — Containers" (`runc` kaldırıldı, `crun` varsayılan): <https://docs.redhat.com/zh-cn/documentation/red_hat_enterprise_linux/10/html/10.0_release_notes/removed-features-containers> (bulunan sürüm Çince yol altında; İngilizce yolu doğrulanmalı)
- RHEL 10, "Special considerations for rootless containers": <https://docs.redhat.com/ja/documentation/red_hat_enterprise_linux/10/deploy-special_considerations_for_rootless_containers> (yalnızca Japonca sürümü arama sonucunda bulundu; İngilizce yolu doğrulanmalı)
- Red Hat bilgi bankası, "Rootless podman is unable to use host ports less than 1024": <https://access.redhat.com/solutions/7044059> (başlık arama sonucundan)
- Red Hat Ecosystem Catalog (UBI ve diğer image'lar): <https://catalog.redhat.com/>
- UBI 10 image'ları (registry): `registry.access.redhat.com/ubi10/ubi`, `ubi10/ubi-minimal`, `ubi10/ubi-micro`, `ubi10/httpd-24` — tag listesi `https://registry.access.redhat.com/v2/ubi10/ubi/tags/list`
- OpenShift Container Platform 4.22, "Creating images" — "Supporting arbitrary user ids": <https://docs.redhat.com/en/documentation/openshift_container_platform/4.22/html/images/creating-images> (sayfa yolu doğrulanmalı)
- Red Hat Quay / quay.io, "Red Hat Quay repository overview" (depo oluşturma, görünürlük): <https://docs.redhat.com/en/documentation/red_hat_quay/3/html/about_quay_io/use-quay-create-repo>
- Red Hat, EX200 sınav sayfası: <https://www.redhat.com/en/services/training/ex200-red-hat-certified-system-administrator-rhcsa-exam>
- Red Hat Developer, "What's new for developers in RHEL 10.3 and 9.9": <https://developers.redhat.com/articles/2026/11/11/new-for-developers-in-rhel-10-3-and-9-9>
- Red Hat Jira RHEL-88463 (RHEL 10.1 container-tools: Podman 5.6): <https://issues.redhat.com/browse/RHEL-88463> (arama sonucu özeti)

**Podman ve container kütüphaneleri**

- Podman belgeleri: <https://docs.podman.io/> ve <https://podman.io/docs>
- Podman sürümleri (v6.0.0 kırıcı değişiklikler, v6.2.1, v5.8.11): <https://github.com/containers/podman/releases>
- Podman `--network` seçeneği belgesi (`pasta` varsayılan rootless ağ, port yönlendirmede kaynak adresin korunması, `--map-guest-addr`, köprü ağlarında `rootlessport`): <https://github.com/containers/podman/blob/main/docs/source/markdown/options/network.md>
- `podman-kube-generate(1)`: <https://docs.podman.io/en/latest/markdown/podman-kube-generate.1.html>
- `podman-generate(1)`: <https://docs.podman.io/en/latest/markdown/podman-generate.1.html>
- `podman-volume-prune(1)`: <https://docs.podman.io/en/latest/markdown/podman-volume-prune.1.html>
- `containers-registries.conf(5)` (`short-name-mode`, `insecure`, dosya yerleri): <https://github.com/containers/container-libs/blob/main/image/docs/containers-registries.conf.5.md>
- `containers-auth.json(5)` (kimlik bilgisi dosyası yerleri, base64): <https://github.com/containers/container-libs/blob/main/image/docs/containers-auth.json.5.md>
- Podman Desktop: <https://podman-desktop.io/>

**Diğer**

- AlmaLinux 10.3 sürüm notları (RHEL 10.3 uyumlu türev; Podman 6.1.1, yapılandırma yeri): <https://wiki.almalinux.org/release-notes/10.3>
- CNCF Distribution (yerel registry image'ı `ghcr.io/distribution/distribution`): <https://github.com/distribution/distribution>
- Docker Hub kullanım ve çekme sınırları: <https://docs.docker.com/docker-hub/usage/>
- Open Container Initiative: <https://opencontainers.org/>
- macOS'ta `:Z` ve `lsetxattr` sorunu (topluluk kaydı, ek kaynak): <https://github.com/containers/podman/issues/19852>

## 16. Kabul Kriterleri ve Doğrulama Durumu

- [ ] Bütün lablar en az bir kez sahibi tarafından RHEL 10 lab makinesinde (GCP VM) çalıştırıldı (`evidence/LAB-03-NN/`)
- [ ] En az bir lab turu macOS (Apple Silicon) Podman machine üzerinde çalıştırıldı; bind mount ve 1024 altı port farkları not edildi
- [ ] "Doğrulanmalı" maddeleri (RHEL 10.3 Podman sürümü, `short-name-mode`, çok aşamalı UBI micro build'i, Git Bash, quay.io koşulları) kontrol edildi ve metin güncellendi
- [ ] `applications/hello-web` referans kopyası repoya eklendi ve lab metniyle aynı
- [ ] Slayt taslağı, quiz, hızlı not sayfası ve eğitmen notları üretildi
- [ ] Teknik inceleme ve dil incelemesi yapıldı
- **Durum:** `DOCUMENTED` · VM provası: LAB-03-01…08 RHEL 10.3 GCP VM'de prova edildi (2026-12-08); LAB-03-05 kısmen (quay.io adımları hesap gerektirdiği için çalıştırılmadı). Kanıt: `evidence/LAB-03-NN.md`. Sahibin kendi çalıştırması bekleniyor.
