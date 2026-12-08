# M01 — Linux Temelleri

Bu ders notu, OpenShift yolculuğunda her gün kullanacağınız Linux becerilerini sıfırdan anlatır: kabuk (shell), dosya sistemi, izinler, kullanıcılar, süreçler, paketler, servisler, günlük kayıtları (log), metin işleme, SSH ve temel ağ komutları.

> **Seviye:** Seviye 0 — Ön Hazırlık · **Süre:** ~7 saat (teori 180 dk + lab ~240 dk) · **Durum:** DOCUMENTED · VM provası: geçti (2026-12-07)
> **Uyumlu ortamlar:** RHEL 10 lab makinesi (ana yol: GCP VM, yerel VM veya WSL2) · `linux-lab` container'ı (yedek yol, bazı lablarda kısıtlı) · **Gerekli yetki:** Lab makinesinde `sudo` yetkili normal kullanıcı
> **Ön koşul modül:** M00

## İçindekiler

1. [Genel Bakış](#1-genel-bakış)
2. [Öğrenme Hedefleri](#2-öğrenme-hedefleri) — 2.1 RHCSA bağlantısı
3. [Ön Koşullar](#3-ön-koşullar) — 3.1 Lab ortamı · 3.2 Lab makinesine girme
4. [Terimler](#4-terimler)
5. [Konu Anlatımı](#5-konu-anlatımı)
   - 5.1 Shell ve komut yapısı · 5.2 Dosya sistemi hiyerarşisi · 5.3 Dosya ve dizin işlemleri · 5.4 İzinler ve sahiplik · 5.5 Kullanıcılar ve gruplar · 5.6 Süreçler · 5.7 Paket yönetimi · 5.8 `systemd` ile servislere giriş · 5.9 `journald` ile log okumaya giriş · 5.10 Metin işleme · 5.11 SSH ile uzak bağlantı · 5.12 Temel ağ komutları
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

OpenShift bir Linux platformudur. Kümeyi (cluster) oluşturan her düğüm (node) Linux çalıştırır; her container, Linux çekirdeğinin (kernel) yalıtım özellikleriyle çalışan sıradan bir Linux sürecidir. İleride bir Pod'un içine `oc rsh` ile girdiğinizde ya da bir node'u `oc debug node/...` ile incelediğinizde karşınıza çıkan şey bir Linux shell'idir. Orada dosya izinlerini okuyamıyor, bir sürecin neden durduğunu anlayamıyor veya bir servisin logunu süzemiyorsanız OpenShift'teki sorunları da çözemezsiniz.

Bu modülde Linux'u "sistem yöneticisi olacak kadar" değil, **OpenShift ile rahat çalışacak kadar** öğreneceksiniz. Ama sağlam öğreneceksiniz: her komutun ne yaptığını, neden öyle davrandığını ve hata verdiğinde nereye bakacağınızı.

Modülün ana çalışma ortamı bir **RHEL 10** makinesidir (Red Hat Enterprise Linux 10). Kurs boyunca Red Hat ekosistemiyle çalışacağımız için `dnf`, `systemd`, `journald` ve SELinux gibi Red Hat ailesi araçlarını baştan kullanırız. Debian/Ubuntu kullananlar için farklar not kutularında verilir.

> **Not:** Kapsam sınırı: Disk bölümleme ve LVM, SELinux ayrıntısı, güvenlik duvarı (firewall), çekirdek, açılış süreci (boot), zamanlanmış görevler ve performans ayarı bu modülde **anlatılmaz**. Bunlar ileri sistem yönetimi modülündedir (M11). Metinde "ileride: M11" diye işaretlenir.

## 2. Öğrenme Hedefleri

Bu modülün sonunda katılımcı:

- **H1** — Shell'de komut, seçenek ve argüman yapısını **açıklayabilir**; yardım kaynaklarını (`--help`, `man`) **kullanabilir**.
- **H2** — Dosya sistemi hiyerarşisinde **gezinebilir**; dosya ve dizin **oluşturabilir, kopyalayabilir, taşıyabilir, silebilir**.
- **H3** — İzinleri ve sahipliği **yorumlayabilir** ve `chmod`/`chown` ile **değiştirebilir**; kullanıcı ve grup **oluşturabilir**.
- **H4** — Çalışan süreçleri **listeleyebilir** ve **sonlandırabilir**; paket **kurabilir** ve **kaldırabilir**.
- **H5** — `systemctl` ile bir servisi **başlatabilir, durdurabilir, etkinleştirebilir**; `journalctl` ile servis loglarını **süzebilir**.
- **H6** — `grep`, `sed`, `awk`, yönlendirme ve pipe ile metinden istenen bilgiyi **çıkarabilir**.
- **H7** — SSH ile uzak makineye **bağlanabilir**, anahtar tabanlı girişi **yapılandırabilir**; temel ağ komutlarıyla bağlantıyı **doğrulayabilir**.

### Hedef izlenebilirlik tablosu

| Hedef | Lab adımı | Quiz | Mini proje |
|---|---|---|---|
| H1 | `LAB-01-01` adım 1–4 | `quiz.md` (komut yapısı, çıkış kodu) | — |
| H2 | `LAB-01-01` adım 5–8; `LAB-01-02` adım 1–5 | `quiz.md` (yol, tamamlama) | — |
| H3 | `LAB-01-02` adım 6–10; `LAB-01-03` | `quiz.md` (izin okuma, sekizlik çeviri) | — |
| H4 | `LAB-01-04` | `quiz.md` (SIGTERM/SIGKILL) | En çok bellek kullanan 3 süreç |
| H5 | `LAB-01-05`; `LAB-01-08` | `quiz.md` (`enable`/`start`, log süzme) | Çalışan servis sayısı, son 10 hata logu |
| H6 | `LAB-01-06` | `quiz.md` (pipe çıktısı tahmini) | Tüm rapor (pipe kullanımı) |
| H7 | `LAB-01-07` | `quiz.md` (anahtar dosyalarının yeri) | Dinlenen portlar |

### 2.1 RHCSA bağlantısı

Red Hat Certified System Administrator (RHCSA) sınavı EX200'ün güncel sürümü **RHEL 10** tabanlıdır (kaynak: redhat.com EX200 sayfası, 2026-12-07). Bu sınava hazırlanıyorsanız M01'in bazı hedefleri sınav hedefleriyle örtüşür. Aşağıdaki tablo bu örtüşmeyi gösterir.

> **Not:** M01 bir sınav hazırlık modülü **değildir**. Amaç OpenShift için gereken Linux temelidir. Tabloda "kısmen" veya "M11" yazan konular ileri sistem yönetimi modülünde (M11) derinleştirilir. Sınav hedeflerinin resmî ve güncel listesi için her zaman Red Hat'in kendi sayfasına bakın (bölüm 15).

| EX200 hedef alanı (resmî İngilizce adın kısaltması) | M01'de karşılığı | Nerede | Kapsam |
|---|---|---|---|
| Shell açma, doğru sözdizimiyle komut çalıştırma ("Open a shell and run commands") | Komut + seçenek + argüman, çıkış kodu | 5.1, `LAB-01-01` | Tam |
| Girdi/çıktı yönlendirme ("Redirect input and output") | `>`, `>>`, `2>`, `<`, `|`, `tee` | 5.10, `LAB-01-06` | Tam |
| `grep` ve düzenli ifadelerle arama | Temel düzenli ifade, `grep -E` | 5.10, `LAB-01-06` | Temel |
| SSH ile uzak sisteme bağlanma | `ssh`, `known_hosts` | 5.11, `LAB-01-07` | Tam |
| Oturum açma ve kullanıcı değiştirme | `su -`, `sudo -i` | 5.5, `LAB-01-03` | Kısmen (hedefler/targets: M11) |
| `tar`, `gzip`, `bzip2` ile arşivleme | `tar -czf` / `-xzf` | 5.3, `LAB-01-02` | Temel |
| Metin dosyası oluşturma ve düzenleme | `nano`; `vi`'dan çıkış | 5.3, `LAB-01-02` | Kısmen (`vi` ayrıntısı: M11) |
| Dosya ve dizin oluşturma, silme, kopyalama, taşıma | `mkdir`, `cp`, `mv`, `rm` | 5.3, `LAB-01-01`, `LAB-01-02` | Tam |
| Sabit ve sembolik bağ oluşturma | `ln`, `ln -s` | 5.3, `LAB-01-02` | Tam |
| ugo/rwx izinlerini görme ve değiştirme | `ls -l`, `chmod`, `chown` | 5.4, `LAB-01-02` | Tam |
| Sistem dokümantasyonunu bulma (man, info, `/usr/share/doc`) | `man`, `man -k`, `--help` | 5.1, `LAB-01-01` | Tam |
| RPM paketi kurma ve kaldırma | `dnf install/remove`, `rpm -q` | 5.7, `LAB-01-04` | Tam |
| RPM depolarına erişimi yapılandırma | `dnf repolist` ile yalnızca görme | 5.7 | M11 |
| Flatpak depoları ve paketleri | — | — | M11 |
| Basit shell betikleri (`if`, `for`, `$1`) | Tek bir örnek betik | 10 | M11 |
| CPU ve bellek kullanan süreçleri bulup durdurma | `ps --sort`, `top`, `kill` | 5.6, `LAB-01-04` | Tam |
| Süreç önceliğini ayarlama (`nice`) | — | — | M11 |
| Sistem loglarını ve journal'ı bulup yorumlama | `journalctl -u/-p/--since`, `/var/log` | 5.9, `LAB-01-05` | Temel |
| Journal'ı kalıcı hale getirme | Yalnızca durumu kontrol etme | 5.9 | M11 |
| Ağ servislerini başlatma, durdurma, durumunu kontrol etme | `systemctl start/stop/status` | 5.8, `LAB-01-05` | Tam |
| Sistemler arasında güvenli dosya aktarma | `scp` | 5.11, `LAB-01-07` | Tam |
| Servisleri açılışta etkinleştirme | `systemctl enable` | 5.8, `LAB-01-05` | Tam |
| Yerel kullanıcı hesabı oluşturma, silme, değiştirme | `useradd`, `usermod`, `userdel` | 5.5, `LAB-01-03` | Tam |
| Parola değiştirme ve parola yaşlandırma | `passwd` | 5.5, `LAB-01-03` | Kısmen (`chage`: M11) |
| Yerel grup ve üyelik yönetimi | `groupadd`, `usermod -aG`, `gpasswd -d` | 5.5, `LAB-01-03` | Tam |
| Ayrıcalıklı erişimi yapılandırma | `wheel` grubu ve `sudo` | 5.5, `LAB-01-03` | Kısmen (`sudoers` ayrıntısı: M11) |
| Varsayılan dosya izinlerini yönetme | `umask` | 5.4, `LAB-01-02` | Temel |
| Anahtar tabanlı SSH kimlik doğrulaması | `ssh-keygen`, `authorized_keys` | 5.11, `LAB-01-07` | Tam |
| Dosya izin sorunlarını teşhis edip düzeltme | İzin okuma, sorun giderme akışı | 5.4, 11, `LAB-01-02`, `LAB-01-08` | Kısmen |
| Varsayılan SELinux dosya bağlamlarını geri yükleme | `restorecon` yalnızca bir adımda kullanılır | `LAB-01-07` | Değinilir (ayrıntı: M11) |
| Ad çözümleme, IP yapılandırma | `ip`, `hostname` ile yalnızca okuma | 5.12 | M02, M11 |
| Depolama, dosya sistemleri, açılış, SELinux, firewall, zaman, zamanlanmış görevler | — | — | M11 |

## 3. Ön Koşullar

- **Bilgi:** M00 tamamlanmış olmalı. Terminal açabiliyor, bir metin editörü kullanabiliyor ve kopyala-yapıştır yapabiliyor olmanız yeterli. Linux bilgisi **varsayılmaz**.
- **Ortam:** Bir RHEL 10 lab makinesi (bölüm 3.1). Bulamazsanız M00'da hazırladığınız `linux-lab` container'ı yedek yoldur; ancak bazı lablar orada tam yapılamaz.
- **Yetki:** Lab makinesinde **`sudo` yetkili normal bir kullanıcı**. Root olarak sürekli çalışmayacaksınız; yönetici yetkisi gereken komutları `sudo` ile çalıştıracaksınız (neden: bölüm 5.5).
- **Hesap/abonelik:** `dnf`'nin paket depolarına erişebilmesi (LAB-01-04'te paket kurarken gerekir) RHEL'i nasıl edindiğinize bağlıdır. İki yol vardır:
  - **GCP'de kullandıkça öde (pay-as-you-go, PAYG) image'ı — ana yol.** Kursun GCP yolunda kullanılan `rhel-cloud/rhel-10` image'ının RHEL lisansı VM ücretine dahildir. Paket depoları Google Cloud üzerindeki **Red Hat Update Infrastructure (RHUI)** sunucularından gelir. Bu VM'i `subscription-manager` ile Red Hat'e **kaydetmeniz gerekmez ve kaydetmemelisiniz**.
  - **Kendi aboneliğinizi getirdiğiniz (bring your own subscription, BYOS) image, yerel VM veya fiziksel makine.** Bu durumda sistemi ücretsiz **Red Hat Developer Subscription for Individuals** ile `subscription-manager` üzerinden Red Hat'e kaydetmeniz gerekir; kayıt olmadan `dnf` depolara erişemez.

  GCP kurulum adımları ENV-01 kılavuzundadır: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md). `subscription-manager` ile kayıt adımı orada Faz D.3'tedir ve **yalnızca BYOS** içindir; GCP'de BYOS image'ı kullanabilmek için ayrıca Red Hat Cloud Access bağlantısı gerekir (kılavuz, A.3).
- **Sürümler:** Hedef işletim sistemi RHEL 10'dur. RHEL 9 ile farklı davranan yerler bölüm 7'de ve ilgili lab adımlarında not olarak verilir.

### 3.1 Lab ortamı

Bu modülde iki ortam yolu vardır.

**Ana yol — RHEL 10 lab makinesi.** `systemd`'nin gerçekten çalıştığı, SSH sunucusu olan, kullanıcıların gerçekten oturum açabildiği bir Linux makinesi. Şunlardan biri olabilir:

| Seçenek | Kimin için | Not |
|---|---|---|
| Google Cloud'da RHEL 10 sanal makinesi | Kendi başına çalışan ve ENV-01 VM'ini zaten kuran katılımcı | Aynı VM'i kullanabilirsiniz; kurulum: [`gcp-vm-install.md`](../../environments/ENV-01-openshift-local/gcp-vm-install.md). PAYG image'ı (`rhel-cloud/rhel-10`) kullanıldığında depolar RHUI'den gelir, `subscription-manager` kaydı **gerekmez**. **Ücretlidir** (RHEL lisansı VM ücretine dahildir). |
| Kendi bilgisayarınızda RHEL 10 (veya RHEL uyumlu) sanal makine | Bilgisayarında sanallaştırma açık olan öğrenci | RHEL 10 ISO'su Developer Subscription ile ücretsiz indirilir; kurulumdan sonra sistemi `subscription-manager` ile kaydetmeniz gerekir. AlmaLinux, Rocky Linux ve CentOS Stream 10 gibi RHEL uyumlu dağıtımlarda komutlar büyük ölçüde aynıdır. |
| Windows'ta WSL2 içinde RHEL | Windows kullanan öğrenci | Red Hat, RHEL için WSL image'ı yayımlar (Developer Subscription ile). WSL2'de `systemd`'nin etkin olup olmadığı ve SSH sunucusu kurulumu **doğrulanmalı**. |
| Sınıfın sağladığı VM | Eğitmen eşliğinde ders | Eğitmeniniz bağlantı bilgisini verir. |

**Yedek yol — `linux-lab` container'ı.** M00'da (LAB-00-05) Podman üzerinde başlattığınız hafif Linux ortamı. Gerçek bir makine değildir: kullanıcı oturumu, SSH sunucusu ve kalıcı `systemd` davranışı sınırlı veya **doğrulanmamıştır**. Image adı (`LINUX_LAB_IMAGE`) da henüz kesinleşmedi (**doğrulanmalı**).

Hangi lab nerede yapılabilir:

| Lab | RHEL 10 lab makinesi | `linux-lab` container'ı | Neden |
|---|---|---|---|
| LAB-01-01 Shell ve dosya sistemi | Evet | Evet | Yalnızca shell ve dosya işlemleri |
| LAB-01-02 Dosyalar, izinler, sahiplik | Evet | Evet (kısıtlı) | Container'da root olduğunuz için "başka kullanıcı" testi `runuser` ile yapılır |
| LAB-01-03 Kullanıcılar, gruplar, `sudo` | Evet | Kısmen | Gerçek oturum açma (`su -` ile parola) container'da doğrulanmadı |
| LAB-01-04 Süreçler ve paketler | Evet | Evet (paket kurulumu doğrulanmalı) | Container'ın paket depolarında `httpd` olup olmadığı doğrulanmalı |
| LAB-01-05 `systemd` ve `journalctl` | Evet | **Gerçek makine önerilir** | Gerçek `systemd` ve `journald` gerekir; container'da yalnızca systemd'li image ile ve doğrulandıktan sonra |
| LAB-01-06 Metin işleme | Evet | Evet | Yalnızca metin araçları |
| LAB-01-07 SSH ve ağ | Evet | **Hayır (doğrulanmadı)** | SSH sunucusu ve gerçek oturum gerekir |
| LAB-01-08 Challenge: başlamayan servis | Evet | **Gerçek makine önerilir** | LAB-01-05'e dayanır |

> **Uyarı (maliyet):** Google Cloud VM'i çalıştığı her saat için ücretlendirilir; durdurulmuş VM'in diski de ücretlidir. Her çalışma oturumunun sonunda VM'i durdurun (kılavuzdaki "Günlük çalışma düzeni" bölümü). M01 için OpenShift Local'ın 8 vCPU'luk VM'ine gerek yoktur; yalnızca M01–M02 için ayrı bir VM açacaksanız daha küçük bir makine tipi yeterlidir. Fiyatları Google Cloud'un resmî fiyat sayfasından kontrol edin; bu ders notu fiyat vermez.

> **Dikkat — Aynı VM'de OpenShift Local:** GCP VM'inize OpenShift Local'ı (ENV-01) kurduysanız M01 lablarından önce cluster'ı durdurun (`crc stop`). Lablarda bir web sunucusu kuracak ve 80 numaralı portu kullanacaksınız; ayrıca kullanıcı ve grup oluşturacaksınız. Bunlar OpenShift Local'ı bozmaz ama ağ ve güvenlik duvarı ayarlarıyla deneme yapmayın (bunlar zaten M01 kapsamında değildir). Her labın temizlik adımı oluşturduğu her şeyi kaldırır.

### 3.2 Lab makinesine girme

Bütün lablar "lab makinesinde bir shell açtınız" varsayımıyla başlar. Bunun yolu ortama göre değişir; lab gövdeleri her ortamda aynıdır.

| Ortam | Shell açma |
|---|---|
| GCP VM | Cloud Shell'den `gcloud compute ssh "$VM_NAME" --zone="$ZONE" --tunnel-through-iap` (kılavuz, Faz D.1) |
| Yerel VM | Sanallaştırma yazılımının konsolu veya bilgisayarınızdan `ssh kullanici@VM_IP_ADRESI` |
| WSL2 | Windows Terminal'de dağıtımın sekmesi veya PowerShell'de `wsl -d DAGITIM_ADI` |
| `linux-lab` | `podman start linux-lab` ve `podman exec -it linux-lab bash` (M00, LAB-00-05) |

Girdikten sonra şu üç komutla nerede olduğunuzu doğrulayın:

```bash
cat /etc/os-release
whoami
sudo -v && echo "sudo calisiyor"
```

**Açıklama:** `/etc/os-release` dağıtımın adını ve sürümünü içeren bir metin dosyasıdır; `cat` dosyayı ekrana yazar. `whoami` hangi kullanıcıyla çalıştığınızı söyler. `sudo -v` (validate) `sudo` yetkinizi doğrular ve bir komut çalıştırmaz; gerekiyorsa parolanızı sorar. Başarılı olursa `&&` sayesinde sağdaki `echo` çalışır.

> **Not — GCP VM'lerinde `sudo` parola sormaz:** `gcloud compute ssh` ile bağlandığınızda Google'ın misafir ajanı (guest agent) sizin için bir kullanıcı oluşturur ve onu `google-sudoers` grubuna ekler. Bu grubun kuralı `/etc/sudoers.d/google_sudoers` dosyasındadır: `%google-sudoers ALL=(ALL:ALL) NOPASSWD:ALL`. `NOPASSWD` nedeniyle `sudo -v` parola sormaz; zaten bu kullanıcıların bir parolası yoktur, giriş SSH anahtarıyla yapılır. Projede **OS Login** etkinse kullanıcı ve `sudo` yetkisi IAM rollerinden gelir (yönetici yetkisi için "Compute OS Admin Login" rolü). Yerel VM'de ise `sudo -v` kurulumda belirlediğiniz parolayı sorar. Kaynak: Google Cloud, "Troubleshooting the sudoers file" ve "Guest agent functions" (bölüm 15).

**Örnek çıktı:**

```text
NAME="Red Hat Enterprise Linux"
VERSION="10.x (...)"
ID="rhel"
...
ogrenci
sudo calisiyor
```

Sürüm numarası ve kod adı sizde farklı olabilir. `linux-lab` içinde `whoami` büyük olasılıkla `root` yazar; bu durumda `sudo` önekine gerek yoktur (bkz. bölüm 7).

---

## 4. Terimler

| Terim | Açıklama |
|---|---|
| çekirdek (kernel) | İşletim sisteminin donanımı yöneten, süreçleri ve belleği denetleyen çekirdek parçası. Container'lar node'un çekirdeğini paylaşır. |
| dağıtım (distribution) | Çekirdek + araçlar + paket yöneticisi bütünü: RHEL, Fedora, Ubuntu. |
| shell (kabuk) | Komutlarınızı okuyup çalıştıran program. RHEL'de varsayılan `bash`. |
| komut istemi (prompt) | Shell'in komut beklediğini gösteren satır başı, ör. `[ogrenci@lab ~]$`. |
| seçenek (option) | Komutun davranışını değiştiren, genellikle `-` veya `--` ile başlayan parça (`-l`, `--all`). |
| argüman (argument) | Komutun üzerinde çalışacağı şey: dosya adı, dizin, kullanıcı adı. |
| çıkış kodu (exit status) | Komut bittiğinde döndürdüğü sayı. `0` başarı, başka her değer hata. `$?` ile görülür. |
| ortam değişkeni (environment variable) | Shell'in ve programların okuduğu ad=değer çiftleri: `HOME`, `PATH`, `USER`. |
| mutlak yol (absolute path) | `/` ile başlayan, kökten itibaren tam yol: `/etc/hosts`. |
| göreli yol (relative path) | Bulunduğunuz dizine göre yol: `belgeler/not.txt`, `../yedek`. |
| ev dizini (home directory) | Her kullanıcının kişisel dizini; `~` ile gösterilir (ör. `/home/ogrenci`). |
| joker karakter (wildcard, glob) | Birden çok dosya adıyla eşleşen kalıp: `*`, `?`, `[abc]`. |
| sembolik bağ (symbolic link) | Başka bir dosyanın yolunu gösteren kısayol dosyası. |
| sabit bağ (hard link) | Aynı dosya içeriğine ikinci bir ad. |
| izin (permission) | Okuma (`r`), yazma (`w`), çalıştırma (`x`) hakları; sahip, grup ve diğerleri için ayrı ayrı. |
| sekizlik gösterim (octal notation) | İzinlerin sayıyla yazılışı: `755`, `640`. |
| `umask` | Yeni dosya ve dizinlerden hangi izinlerin varsayılan olarak kaldırılacağını belirleyen maske. |
| kullanıcı (user) / grup (group) | Linux'ta kimlik ve yetki birimleri; her kullanıcının bir UID'si, her grubun bir GID'si vardır. |
| root / süper kullanıcı (superuser) | UID'si 0 olan, izin denetimlerine takılmayan yönetici hesabı. |
| `sudo` | Yetkili bir kullanıcının tek bir komutu başka bir kullanıcı (varsayılan root) olarak çalıştırmasını sağlayan araç. |
| süreç (process) | Çalışmakta olan bir program örneği. |
| süreç kimliği (process ID, PID) | Her sürece verilen benzersiz sayı. |
| üst süreç (parent process, PPID) | Bir süreci başlatan süreç. |
| sinyal (signal) | Bir sürece gönderilen kısa bildirim: `SIGTERM` (kibarca kapan), `SIGKILL` (hemen öl). |
| paket (package) | Bir programın dosyalarını ve bilgilerini içeren arşiv; RHEL'de `.rpm`. |
| paket deposu (repository) | Paketlerin indirildiği sunucu veya dizin: `BaseOS`, `AppStream`. |
| bağımlılık (dependency) | Bir paketin çalışmak için ihtiyaç duyduğu başka paket. |
| paket yöneticisi (package manager) | Paketleri depolardan bulup bağımlılıklarıyla kuran araç: `dnf`. |
| servis (service) | Arka planda sürekli çalışan program (web sunucusu, SSH sunucusu). |
| birim (unit) | `systemd`'nin yönettiği her şey: servis, zamanlayıcı, hedef, bağlama noktası. |
| `journald` / journal | `systemd`'nin log toplayan bileşeni ve tuttuğu log kaydı. |
| standart girdi/çıktı/hata (stdin/stdout/stderr) | Her sürecin üç veri kanalı; numaraları 0, 1, 2. |
| yönlendirme (redirection) | Bir kanalı dosyaya bağlama: `>`, `>>`, `2>`, `<`. |
| pipe (boru) | Bir komutun çıktısını diğerinin girdisi yapma: `|`. |
| düzenli ifade (regular expression, regex) | Metin kalıbı tanımlama dili: `^ERROR`, `[0-9]+`. |
| SSH (Secure Shell) | Uzak makineye şifreli bağlantı protokolü; varsayılan port 22. |
| anahtar çifti (key pair) | SSH'de birlikte üretilen özel anahtar (private key, gizli) ve genel anahtar (public key, paylaşılabilir). |
| dinlenen port (listening port) | Bir servisin bağlantı beklediği port numarası. Ayrıntısı M02'de. |

Kursun bütün terimleri için tek kaynak: [`docs/glossary.md`](../../docs/glossary.md).

---

## 5. Konu Anlatımı

### 5.1 Shell ve komut yapısı

#### Terminal ve shell farkı

Terminal, yazdığınız metni gösteren penceredir. **Shell** ise yazdığınızı yorumlayan programdır. RHEL'de varsayılan shell `bash`'tir. Terminal'i açtığınızda bir shell başlar ve sizi bir **komut istemi** (prompt) ile karşılar:

```text
[ogrenci@lab01 ~]$
```

| Parça | Anlamı |
|---|---|
| `ogrenci` | Oturum açmış kullanıcı |
| `lab01` | Makinenin adı (hostname) |
| `~` | Bulunduğunuz dizin; `~` ev dizininiz demektir |
| `$` | Normal kullanıcı. Root iseniz `#` görürsünüz |

> **Not:** Bu materyaldeki komut bloklarında prompt yazmaz; komutu olduğu gibi kopyalayabilirsiniz. `#` işaretini görürseniz bu prompt değil, komutun yanındaki **açıklama satırıdır**; shell `#`'tan sonrasını çalıştırmaz.

#### Komut + seçenek + argüman

Neredeyse her Linux komutu aynı yapıdadır:

```text
komut  [seçenekler]  [argümanlar]
ls     -l -a         /etc
```

- **Komut:** Ne yapılacak (`ls`: listele).
- **Seçenek:** Nasıl yapılacak. Kısa biçim tek tire ve tek harftir (`-l`); kısa seçenekler birleştirilebilir (`-la` = `-l -a`). Uzun biçim çift tire ve kelimedir (`--all`).
- **Argüman:** Neyin üzerinde yapılacak (`/etc` dizini).

Komut, seçenek ve argümanlar **boşlukla** ayrılır. Linux **büyük-küçük harfe duyarlıdır**: `ls` ile `LS` farklıdır, `Belge.txt` ile `belge.txt` iki ayrı dosyadır.

#### Yardım kaynakları

Bir komutun seçeneklerini ezberlemeniz gerekmez; nereye bakacağınızı bilmeniz gerekir.

| Kaynak | Örnek | Ne verir |
|---|---|---|
| `--help` | `ls --help` | Kısa seçenek listesi. Çoğu komutta vardır. |
| `man` (kılavuz sayfası) | `man ls` | Ayrıntılı kılavuz. Ok tuşlarıyla gezinin, `/kelime` ile arayın, `q` ile çıkın. |
| `man -k` | `man -k password` | Açıklamasında kelime geçen kılavuz sayfalarını listeler. |
| `man BÖLÜM AD` | `man 5 passwd` | Aynı addaki farklı sayfalar: bölüm 1 komutlar, 5 dosya biçimleri, 8 yönetim komutları. |
| `info` | `info coreutils` | Bazı GNU araçlarının uzun belgeleri. |
| `/usr/share/doc/` | `ls /usr/share/doc/` | Paketlerin örnek yapılandırmaları ve ek belgeleri. |
| `type` | `type cd` | Bir adın ne olduğunu söyler: shell yerleşik komutu (builtin), dosyadaki program, takma ad (alias). |

> **İpucu:** `man -k` "nothing appropriate" diyorsa kılavuz dizini henüz oluşturulmamıştır; `sudo mandb` ile oluşturabilirsiniz. Lab makinenizde `man` hiç yoksa (bazı küçük image'larda kurulu değildir) `--help` kullanın veya `sudo dnf install -y man-db man-pages` ile kurun (iki paket de RHEL 10 BaseOS deposundadır).

#### Tamamlama ve geçmiş

- **Tab** tuşu komut, dosya ve dizin adlarını tamamlar. Bir kez basınca tek eşleşme varsa tamamlar; iki kez basınca seçenekleri listeler. Tab kullanmak hem hızlandırır hem yazım hatasını önler.
- **Yukarı/aşağı ok** önceki komutlar arasında gezinir. `history` geçmişin tamamını numaralarıyla gösterir. `Ctrl+R` geçmişte arama yapar.
- `Ctrl+C` çalışan komutu durdurur; `Ctrl+L` ekranı temizler (`clear` ile aynı).

#### Ortam değişkenleri ve `PATH`

Shell, bazı bilgileri **ortam değişkenlerinde** tutar. Değerini görmek için başına `$` koyup `echo` ile yazdırırsınız:

```bash
echo $HOME
echo $USER
echo $PATH
```

`PATH`, iki nokta (`:`) ile ayrılmış dizin listesidir. `ls` yazdığınızda shell bu dizinlere sırayla bakar ve `ls` adında çalıştırılabilir bir dosya bulduğu ilk yerden çalıştırır. "command not found" hatasının iki olası nedeni vardır: komut yanlış yazılmıştır ya da programın bulunduğu dizin `PATH`'te değildir (veya program hiç kurulu değildir).

Kendi değişkeninizi tanımlayabilirsiniz:

```bash
SEHIR=Ankara
echo $SEHIR
export SEHIR
```

`=` işaretinin iki yanında **boşluk olmaz**. `export`, değişkeni bu shell'den başlatılan programlara da aktarır. Bu değişkenler shell kapanınca kaybolur; kalıcı yapmak için `~/.bashrc` dosyasına yazılır.

#### Tırnak ve kaçış

Shell bazı karakterlere özel anlam verir: boşluk (ayırıcı), `$` (değişken), `*` (joker), `#` (açıklama). Bu anlamı kapatmak için:

| Yazım | Sonuç | Açıklama |
|---|---|---|
| `echo $HOME` | `/home/ogrenci` | Değişken açılır. |
| `echo "$HOME"` | `/home/ogrenci` | Çift tırnak: değişken açılır, boşluklar korunur. |
| `echo '$HOME'` | `$HOME` | Tek tırnak: hiçbir şey açılmaz, olduğu gibi yazılır. |
| `echo \$HOME` | `$HOME` | Ters bölü (`\`) yalnızca kendinden sonraki karakterin özel anlamını kapatır. |
| `touch "yeni dosya.txt"` | Tek dosya: `yeni dosya.txt` | Tırnaksız yazsaydınız iki dosya oluşurdu: `yeni` ve `dosya.txt`. |

> **İpucu:** Dosya adlarında boşluk ve Türkçe karakter kullanmayın. Linux bunlara izin verir ama komut satırında sürekli tırnak gerektirir ve betiklerde hataya yol açar. `yeni-dosya.txt` tercih edin.

#### Çıkış kodu: `$?`

Her komut bittiğinde bir sayı döndürür. Hemen ardından `echo $?` yazarak bu sayıyı görürsünüz:

```bash
ls /etc > /dev/null
echo $?
ls /olmayan-dizin
echo $?
```

İlk `echo $?` `0` (başarı), ikincisi `2` gibi sıfırdan farklı bir değer yazar. `/dev/null` yazılan her şeyi yutan özel bir dosyadır; burada çıktıyı ekrana basmamak için kullandık. Çıkış kodu, betiklerin ve ileride Kubernetes'in bir şeyin başarılı olup olmadığına karar verme yoludur: container'daki ana süreç sıfırdan farklı bir kodla biterse Kubernetes bunu hata sayar.

`&&` ve `||` çıkış koduna göre çalışır: `komut1 && komut2` yalnızca komut1 başarılıysa komut2'yi çalıştırır; `komut1 || komut2` yalnızca komut1 başarısızsa.

### 5.2 Dosya sistemi hiyerarşisi

Linux'ta Windows'taki gibi `C:` veya `D:` sürücüleri yoktur. Her şey tek bir ağacın altındadır ve ağacın kökü `/` (root, kök dizin) olarak yazılır. Disk, USB bellek veya ağ paylaşımı bu ağacın bir dalına **bağlanır** (mount; ayrıntısı M11).

| Dizin | İçeriği | OpenShift ile bağlantısı |
|---|---|---|
| `/` | Kök; her şeyin başladığı yer | — |
| `/etc` | Sistem yapılandırma dosyaları (metin) | Node yapılandırması; container'larda `/etc/passwd` |
| `/var` | Değişen veriler: loglar (`/var/log`), önbellek, kuyruk | Container image'ları node'da `/var/lib/containers` altında |
| `/home` | Kullanıcıların ev dizinleri | — |
| `/root` | Root kullanıcısının ev dizini (`/home` altında değil) | — |
| `/usr` | Programlar ve kitaplıklar (`/usr/bin`, `/usr/lib`); salt okunur kabul edilir | RHEL CoreOS node'larında `/usr` değiştirilemez |
| `/tmp` | Geçici dosyalar; herkes yazabilir, sistem zaman zaman temizler | — |
| `/proc` | Çekirdeğin süreçler ve sistem hakkında sunduğu **sanal** dosyalar; diskte yer kaplamaz | Container içinde `/proc/1` ana süreçtir |
| `/dev` | Aygıt dosyaları: diskler (`/dev/sda`), `/dev/null` | — |
| `/run` | Çalışma anı verileri (PID dosyaları, soketler); her açılışta sıfırlanır | — |
| `/srv` | Bu makinenin sunduğu servislerin verileri (ör. paylaşımlı proje dizini) | — |

#### Mutlak ve göreli yol

- **Mutlak yol** `/` ile başlar ve nerede olursanız olun aynı yeri gösterir: `/etc/hosts`.
- **Göreli yol** `/` ile başlamaz ve bulunduğunuz dizine göre yorumlanır: `belgeler/not.txt`.
- `.` bulunduğunuz dizin, `..` bir üst dizin, `~` ev dizininiz, `-` (yalnızca `cd -` ile) bir önceki dizindir.

#### Gezinme komutları

| Komut | Ne yapar | Sık seçenekler |
|---|---|---|
| `pwd` | Bulunduğunuz dizinin mutlak yolunu yazar (print working directory) | — |
| `ls` | Dizin içeriğini listeler | `-l` uzun biçim, `-a` gizli dosyalar dahil, `-h` okunabilir boyut, `-d` dizinin kendisi, `-R` alt dizinlerle |
| `cd` | Dizin değiştirir | `cd` (tek başına) ev dizinine döner, `cd -` önceki dizine |
| `tree` | Dizin ağacını çizer | `-L 2` derinlik sınırı; kurulu değilse `find` kullanın |
| `file` | Dosyanın türünü tahmin eder | — |

Adı `.` ile başlayan dosyalar **gizlidir** (`.bashrc`); `ls -a` olmadan görünmez.

### 5.3 Dosya ve dizin işlemleri

| İşlem | Komut | Not |
|---|---|---|
| Boş dosya oluşturma / zamanını güncelleme | `touch dosya.txt` | Dosya varsa içeriğine dokunmaz. |
| Dizin oluşturma | `mkdir dizin` | `-p` ara dizinleri de oluşturur ve dizin varsa hata vermez: `mkdir -p a/b/c`. |
| Kopyalama | `cp kaynak hedef` | Dizin kopyalamak için `-r` (recursive, özyinelemeli). `-i` üzerine yazmadan önce sorar. |
| Taşıma / yeniden adlandırma | `mv eski yeni` | Aynı komut hem taşır hem ad değiştirir. |
| Silme | `rm dosya` | `-r` dizinleri içeriğiyle, `-i` sorarak, `-f` sormadan siler. Boş dizin için `rmdir`. |
| İçerik gösterme | `cat dosya` | Kısa dosyalar için. |
| Sayfa sayfa okuma | `less dosya` | Boşluk ileri, `b` geri, `/kelime` arama, `q` çıkış. |
| Baş / son satırlar | `head -n 5 dosya`, `tail -n 5 dosya` | `tail -f` dosyaya eklenen satırları canlı izler; `Ctrl+C` ile çıkılır. |
| Dosya arama | `find YOL -name 'kalıp'` | `-type f` dosya, `-type d` dizin, `-user ad` sahibe göre, `-mmin -10` son 10 dakikada değişen. |

> **Uyarı (yıkıcı işlem):** Linux'ta "çöp kutusu" yoktur; `rm` ile silinen dosya geri gelmez. `rm -rf` hem alt dizinleri siler (`-r`) hem de hiçbir şey sormaz (`-f`). Özellikle `sudo rm -rf` ile **yolu yazmadan önce iki kez okuyun**. Değişkenle yazılan yollarda değişken boşsa (`rm -rf $DIZIN/`) komut `rm -rf /` anlamına gelebilir. Emin değilseniz önce `ls` ile aynı yolu listeleyin, sonra `rm`'yi çalıştırın.

#### Joker karakterler

Shell, joker karakterleri komutu çalıştırmadan **önce** eşleşen dosya adlarına açar:

| Kalıp | Eşleşir | Örnek |
|---|---|---|
| `*` | Sıfır veya daha çok karakter | `*.log` → `.log` ile biten her dosya |
| `?` | Tam olarak bir karakter | `rapor?.txt` → `rapor1.txt`, `raporA.txt` |
| `[abc]` | Köşeli parantezdeki karakterlerden biri | `dosya[12].txt` → `dosya1.txt`, `dosya2.txt` |
| `{a,b}` | Küme genişletme (brace expansion): her öğe için ayrı ad üretir, dosya var olmasa bile | `mkdir -p proje/{src,docs,test}` |

> **İpucu:** `rm *.log` gibi bir komuttan önce aynı kalıbı `ls *.log` ile deneyin. Shell'in neyi seçeceğini önceden görürsünüz.

#### Sabit ve sembolik bağ (kısa)

Linux'ta bir dosyanın içeriği diskte bir **inode** (dosya düğümü) ile tutulur; dosya adı bu inode'a işaret eden bir etikettir.

- **Sabit bağ** (`ln hedef yeni-ad`): Aynı inode'a ikinci bir ad. Biri silinse içerik diğer adla yaşamaya devam eder. Dizinler ve farklı dosya sistemleri için kullanılamaz.
- **Sembolik bağ** (`ln -s hedef yeni-ad`): Hedefin **yolunu** tutan küçük bir dosya; Windows'taki kısayola benzer. Hedef silinirse bağ "kırık" kalır. Dizinler ve farklı dosya sistemleri için kullanılabilir. `ls -l` çıktısında `l` türüyle ve `ad -> hedef` biçiminde görünür.

OpenShift'te ConfigMap ve Secret'lar Pod'a bağlandığında arka planda sembolik bağlar kullanılır; bu yüzden `ls -l` ile `->` işaretini tanımanız işe yarayacak.

#### Arşivleme: `tar` (kısa)

Birden çok dosyayı tek dosyada toplamak (yedek almak, taşımak) için `tar` kullanılır:

| Görev | Komut |
|---|---|
| gzip ile sıkıştırılmış arşiv oluşturma | `tar -czf yedek.tar.gz dizin/` |
| İçeriği açmadan listeleme | `tar -tzf yedek.tar.gz` |
| Arşivi açma | `tar -xzf yedek.tar.gz` |

Seçenekler: `-c` oluştur (create), `-t` listele, `-x` aç (extract), `-z` gzip sıkıştırması, `-f` arşiv dosyasının adı (hemen ardından gelir). `bzip2` için `-z` yerine `-j`, `xz` için `-J` kullanılır.

#### Terminal editörü: `nano` ve `vi`'dan çıkış

Lab makinesinde dosya düzenlemek için bir terminal editörü gerekir. Bu modülde **`nano`** kullanacağız, çünkü kısayolları ekranın altında yazar:

| Tuş | İşlev |
|---|---|
| `Ctrl+O`, ardından `Enter` | Kaydet |
| `Ctrl+X` | Çık (kaydedilmemiş değişiklik varsa sorar) |
| `Ctrl+W` | Ara |
| `Ctrl+K` / `Ctrl+U` | Satırı kes / yapıştır |

`nano` kurulu değilse: `sudo dnf install -y nano`.

> **Dikkat — `vi`'dan nasıl çıkılır?** Bazı komutlar (ör. `visudo`, `crontab -e`, `git commit`) sizi `vi`/`vim` editörüne atabilir. Panik yapmayın: önce `Esc` tuşuna basın, sonra `:q!` yazıp `Enter`'a basın (kaydetmeden çık). Kaydedip çıkmak için `Esc`, `:wq`, `Enter`. `vi`'yı ayrıntılı kullanmak M11'de. Varsayılan editörü `nano` yapmak için `export EDITOR=nano` yazabilirsiniz.

### 5.4 İzinler ve sahiplik

#### `ls -l` çıktısını okumak

```text
-rwxr-x---. 1 ogrenci proje 120 Dec  7 10:15 betik.sh
│└┬┘└┬┘└┬┘│ │ └──┬──┘ └─┬─┘ └┬┘ └────┬─────┘ └──┬───┘
│ │  │  │ │ │    │      │    │       │          └ ad
│ │  │  │ │ │    │      │    │       └ son değişiklik zamanı
│ │  │  │ │ │    │      │    └ boyut (bayt)
│ │  │  │ │ │    │      └ grup
│ │  │  │ │ │    └ sahip (kullanıcı)
│ │  │  │ │ └ sabit bağ sayısı
│ │  │  │ └ "." SELinux bağlamı var demektir (ayrıntı M11)
│ │  │  └ diğerleri (others): ---
│ │  └ grup (group): r-x
│ └ sahip (user): rwx
└ tür: - dosya, d dizin, l sembolik bağ
```

Her dosyanın bir **sahibi** (user, u), bir **grubu** (group, g) vardır; bu ikisi dışındaki herkes **diğerleri**dir (others, o). Her biri için üç hak ayrı ayrı tanımlanır:

| Hak | Dosyada anlamı | Dizinde anlamı |
|---|---|---|
| `r` (read) | İçeriği okuma | İçindeki adları listeleme (`ls`) |
| `w` (write) | İçeriği değiştirme | İçinde dosya oluşturma, silme, ad değiştirme |
| `x` (execute) | Program/betik olarak çalıştırma | İçine girme (`cd`) ve içindeki dosyalara erişme |

> **Dikkat:** Bir dosyayı silme hakkı dosyanın kendi izninden değil, **bulunduğu dizinin** `w` izninden gelir. Ayrıca bir dosyaya erişmek için yol üzerindeki **her dizinde** `x` izniniz olmalıdır. RHEL'de ev dizinleri varsayılan olarak `700` (`drwx------`) izinlidir; bu yüzden başka bir kullanıcı, dosyanızın izni ne olursa olsun ev dizininizdeki dosyalara ulaşamaz.

Linux izin denetiminde sıra şöyledir: süreç dosyanın sahibiyse yalnızca sahip hakları; değilse ve dosyanın grubundaysa yalnızca grup hakları; hiçbiri değilse diğerleri hakları uygulanır. **Root bu denetimlere takılmaz** (bu yüzden izin testlerini root ile yapmak yanıltıcıdır).

#### Sekizlik gösterim

Her hak bir sayıya karşılık gelir: `r = 4`, `w = 2`, `x = 1`. Her üçlü için toplanır:

| Üçlü | Hesap | Sayı |
|---|---|---|
| `rwx` | 4+2+1 | 7 |
| `rw-` | 4+2+0 | 6 |
| `r-x` | 4+0+1 | 5 |
| `r--` | 4+0+0 | 4 |
| `---` | 0 | 0 |

Böylece `rwxr-x---` = `750`, `rw-r--r--` = `644`, `rw-------` = `600` olur.

#### `chmod`, `chown`, `chgrp`

| Komut | Ne yapar | Örnek |
|---|---|---|
| `chmod` (sembolik) | Belirli hakları ekler (`+`), çıkarır (`-`), eşitler (`=`) | `chmod u+x betik.sh`, `chmod go-w rapor.txt`, `chmod g=r rapor.txt` |
| `chmod` (sekizlik) | Bütün hakları tek seferde ayarlar | `chmod 640 rapor.txt` |
| `chown` | Sahibi (ve isteğe bağlı grubu) değiştirir; root yetkisi gerekir | `sudo chown ogrenci1:proje rapor.txt` |
| `chgrp` | Yalnızca grubu değiştirir | `chgrp proje rapor.txt` (siz o grubun üyesiyseniz) |
| `stat` | Ayrıntılı bilgi; izni sayıyla gösterebilir | `stat -c '%a %U:%G %n' rapor.txt` |

`-R` seçeneği (`chmod -R`, `chown -R`) bir dizindeki her şeye uygular; dikkatli kullanın.

#### `umask`: yeni dosyaların varsayılan izni

Yeni bir dosya oluşturulduğunda program genellikle `666` (dosya) veya `777` (dizin) ister; `umask` bu değerden bazı hakları **kaldırır**. `umask` `0022` ise yeni dosya `644`, yeni dizin `755` olur; `0002` ise `664` ve `775`. Kendi değerinizi `umask` komutuyla görürsünüz. RHEL'de normal kullanıcılar için hangi değerin geleceği sürüm ve yapılandırmaya bağlıdır (GCP'deki RHEL 10.3 image'ında `0022` ölçüldü, 2026-12-07); bu yüzden her zaman kendi sisteminizde kontrol edin: `umask` o anki shell'in değerini, `grep -i umask /etc/login.defs` ise sistemin yeni oturumlar için tanımladığı varsayılanı gösterir. Kalıcı ayarı M11'de göreceğiz.

#### Çalıştırma izni ve betikler

Bir betik (script), komutları sırayla yazdığınız metin dosyasıdır. İlk satırdaki `#!/bin/bash` (shebang) dosyanın hangi programla çalıştırılacağını belirtir. Betiği `./betik.sh` biçiminde çalıştırmak için dosyada `x` izni olmalıdır; yoksa "Permission denied" alırsınız. Başındaki `./` gereklidir, çünkü bulunduğunuz dizin `PATH`'te değildir.

#### Özel izinler (yalnızca tanıyın)

`ls -l` çıktısında bazen `s` veya `t` görürsünüz:

- `/tmp` dizini `drwxrwxrwt` izinlidir. Sondaki `t` (**sticky bit**), herkesin yazabildiği bu dizinde herkesin yalnızca **kendi** dosyasını silebilmesini sağlar.
- Bir dizinin grup üçlüsündeki `s` (**setgid**), o dizinde oluşturulan yeni dosyaların dizinin grubunu almasını sağlar. Paylaşımlı proje dizinlerinde kullanılır (LAB-01-03 challenge).

#### Neden `chmod 777` bir çözüm değildir?

"Permission denied" görünce `chmod 777` yazmak sorunu kaybettirir ama yeni bir sorun yaratır: dosyayı **herkes** değiştirebilir ve çalıştırabilir hale gelir. Doğru yol, hatayı alan sürecin **hangi kullanıcı** ile çalıştığını bulmak ve yalnızca ona gereken hakkı vermektir.

#### OpenShift bağlantısı: container'da izin hatası ve rastgele UID

OpenShift, varsayılan güvenlik ayarlarıyla container'ları image'da yazan kullanıcıyla değil, proje için ayrılmış aralıktan **rastgele bir kullanıcı kimliğiyle (UID)** çalıştırır; bu kullanıcı root grubunun (GID 0) üyesidir. Image'ı hazırlayan kişi uygulamanın yazacağı dizinleri yalnızca belirli bir kullanıcıya açtıysa container "Permission denied" ile çöker. Çözüm `777` değil, dizinleri root grubuna verip gruba yazma hakkı tanımaktır (`chgrp -R 0 dizin && chmod -R g=u dizin`). Bu konuya container modülünde (M03) ve güvenlik modülünde (M33) döneceğiz; burada öğrendiğiniz izin okuma becerisi oradaki sorunu anlamanın anahtarıdır.

### 5.5 Kullanıcılar ve gruplar

#### Kimlik dosyaları

| Dosya | İçeriği | Kim okuyabilir |
|---|---|---|
| `/etc/passwd` | Kullanıcı hesapları (parola **içermez**) | Herkes |
| `/etc/shadow` | Parola özetleri (hash) ve parola yaşlandırma bilgisi | Yalnızca root |
| `/etc/group` | Gruplar ve üyeleri | Herkes |

`/etc/passwd`'deki bir satır iki noktayla ayrılmış yedi alandan oluşur:

```text
ogrenci1:x:1001:1001::/home/ogrenci1:/bin/bash
│        │ │    │    │ │              └ oturum shell'i
│        │ │    │    │ └ ev dizini
│        │ │    │    └ açıklama (GECOS), burada boş
│        │ │    └ birincil grup kimliği (GID)
│        │ └ kullanıcı kimliği (UID)
│        └ parola /etc/shadow'da
└ kullanıcı adı
```

RHEL'de UID `0` root'tur; sistem servis hesapları düşük UID'ler alır; normal kullanıcılar `1000`'den başlar. Her yeni kullanıcı için varsayılan olarak **aynı adda özel bir grup** (user private group) oluşturulur.

#### Komutlar

| Görev | Komut | Not |
|---|---|---|
| Kim olduğumu göster | `whoami`, `id` | `id` UID, GID ve bütün grupları gösterir. |
| Başka kullanıcının bilgisi | `id ogrenci1` | |
| Kullanıcı oluştur | `sudo useradd ogrenci1` | RHEL'de ev dizini varsayılan olarak oluşturulur (`-m` ile açıkça da istenebilir). |
| Parola belirle | `sudo passwd ogrenci1` | Kendi parolanız için yalnızca `passwd`. |
| Ek gruba ekle | `sudo usermod -aG proje ogrenci1` | **`-a` olmadan `-G` kullanıcının diğer ek gruplarını siler.** |
| Gruptan çıkar | `sudo gpasswd -d ogrenci1 proje` | |
| Grup oluştur / sil | `sudo groupadd proje`, `sudo groupdel proje` | |
| Kullanıcı sil | `sudo userdel -r ogrenci1` | `-r` ev dizinini ve posta kutusunu da siler. |
| Kullanıcı değiştir | `su - ogrenci1` | Hedef kullanıcının parolasını ister; `-` tam oturum ortamı açar. Çıkmak için `exit`. |

> **Dikkat:** Grup üyeliği **oturum açılırken** okunur. Kendinizi bir gruba eklediyseniz `id` çıktısında yeni grubu görmek için oturumu kapatıp yeniden açmanız gerekir. `id KULLANICI_ADI` ise dosyadaki güncel durumu hemen gösterir. Bu fark sık karışıklık yaratır.

#### Root ve `sudo`

Root her şeyi yapabilir: her dosyayı silebilir, her süreci öldürebilir. Bu yüzden günlük işler normal kullanıcıyla yapılır; yönetici yetkisi gerektiren **tek bir komut** için `sudo` kullanılır:

```bash
sudo dnf install -y nano
```

Neden her şeyi root ile yapmıyoruz?

1. **Hata payı:** Root olarak yanlış yazılan bir `rm` sistemi bozabilir; normal kullanıcıyla yalnızca kendi dosyalarınız etkilenir.
2. **İz:** `sudo` her kullanımı loglar; kimin ne yaptığı sonradan görülebilir.
3. **En az yetki ilkesi:** Bir program ele geçirilirse saldırgan, programın çalıştığı kullanıcının yetkisini alır. OpenShift'in container'ları root olmayan kullanıcıyla çalıştırması da aynı ilkedir.

RHEL'de `wheel` grubunun üyeleri `sudo` kullanabilir; bu kural `/etc/sudoers` dosyasındadır. Bu dosya yalnızca `visudo` ile düzenlenir (sözdizimi hatası `sudo`'yu kullanılamaz hale getirebilir; ayrıntı M11). Tam bir root shell'i gerekiyorsa `sudo -i` kullanılır; işiniz bitince hemen `exit` ile çıkın.

> **Dikkat:** `sudo` ile oluşturduğunuz dosyanın sahibi **root** olur. Sonra aynı dosyayı normal kullanıcıyla düzenlemeye çalışınca "Permission denied" alırsınız. Ev dizininizde `sudo` ile dosya oluşturmayın.

### 5.6 Süreçler

Bir program çalıştığında çekirdek onun için bir **süreç** oluşturur ve ona bir **PID** verir. Her süreç başka bir süreç tarafından başlatılır (üst süreç, PPID). En tepede PID 1 vardır; RHEL'de bu `systemd`'dir. Container'larda ise PID 1, container'ın ana sürecidir (ör. web sunucusu); PID 1 biterse container da biter.

#### Süreçleri görme

| Komut | Ne gösterir |
|---|---|
| `ps` | Yalnızca bu terminalde başlattığınız süreçler |
| `ps -ef` | Bütün süreçler; UID, PID, PPID, başlangıç zamanı, komut |
| `ps aux` | Bütün süreçler; %CPU, %MEM, durum (BSD tarzı seçenekler, tiresiz) |
| `ps aux --sort=-%mem \| head -n 4` | En çok bellek kullanan 3 süreç (+ başlık satırı) |
| `pgrep -a sleep` | Adında `sleep` geçen süreçlerin PID'si ve komutu |
| `top` | Canlı tablo. `M` belleğe, `P` CPU'ya göre sıralar; `q` ile çıkılır |

#### Ön plan, arka plan ve iş denetimi

Normalde bir komut **ön planda** çalışır: bitene kadar shell'i meşgul eder. Komutun sonuna `&` koyarsanız **arka planda** çalışır ve shell size hemen geri döner:

| Eylem | Komut / tuş |
|---|---|
| Arka planda başlat | `sleep 300 &` |
| Bu shell'in işlerini listele | `jobs` |
| Ön plandaki işi duraklat | `Ctrl+Z` |
| Duraklatılmış işi arka planda sürdür | `bg` |
| Arka plandaki işi ön plana al | `fg %1` |
| Ön plandaki işi kes | `Ctrl+C` (`SIGINT` gönderir) |

#### Sinyaller ve `kill`

`kill`, adının aksine, bir sürece **sinyal** gönderen komuttur. En önemli sinyaller:

| Sinyal | Numara | Anlamı | Süreç yakalayabilir mi? |
|---|---|---|---|
| `SIGTERM` | 15 | "Lütfen düzgünce kapan." `kill`'in varsayılanı. | Evet; süreç işini bitirip temiz kapanabilir. |
| `SIGKILL` | 9 | "Hemen öl." Çekirdek süreci anında sonlandırır. | Hayır; süreç temizlik yapamaz. |
| `SIGINT` | 2 | `Ctrl+C` ile gönderilen kesme. | Evet |
| `SIGHUP` | 1 | Terminal kapandı; birçok servis bunu "yapılandırmayı yeniden oku" diye yorumlar. | Evet |

```bash
kill 12345
kill -9 12345
pkill sleep
```

**Açıklama:** İlki PID'si 12345 olan sürece `SIGTERM` gönderir. İkincisi `SIGKILL` gönderir. `pkill` PID yerine adla eşleştirir. Başka kullanıcının sürecine sinyal göndermek için root yetkisi gerekir.

> **Dikkat — `kill -9` son çaredir.** `SIGKILL` alan süreç açık dosyalarını kapatamaz, geçici dosyalarını silemez, yarım kalan işini kaydedemez; veri bozulabilir. Önce `SIGTERM` gönderin, birkaç saniye bekleyin, ancak süreç hâlâ yaşıyorsa `SIGKILL` kullanın.

**Kubernetes bağlantısı:** Bir Pod silindiğinde Kubernetes container'ın ana sürecine önce `SIGTERM` gönderir, bir bekleme süresi tanır (varsayılan 30 saniye) ve süreç hâlâ kapanmadıysa `SIGKILL` gönderir. `SIGTERM`'i düzgün işlemeyen bir uygulama her silinişte 30 saniye bekletir ve sonunda zorla öldürülür. Bunu M04 ve M08'de göreceğiz.

### 5.7 Paket yönetimi

Linux'ta yazılım genellikle bir **paket** olarak kurulur. RHEL'de paketler `.rpm` biçimindedir ve **paket depolarında** (repository) durur. Bir paket başka paketlere **bağımlı** olabilir; örneğin web sunucusu `httpd` birkaç kitaplık paketine ihtiyaç duyar. Paket yöneticisi `dnf` bu bağımlılıkları bulup birlikte kurar.

RHEL'in iki ana deposu vardır: **BaseOS** (işletim sisteminin çekirdek paketleri) ve **AppStream** (uygulamalar, diller, veritabanları). Bu depolara nasıl erişildiği RHEL'i nasıl edindiğinize bağlıdır: GCP'deki kullandıkça öde (PAYG) image'ında depolar Google Cloud içindeki Red Hat Update Infrastructure (RHUI) sunucularından gelir ve kayıt gerekmez; kendi aboneliğinizi getirdiğiniz (BYOS) image'da, yerel VM'de veya fiziksel makinede ise sistemin `subscription-manager` ile Red Hat aboneliğine kayıtlı olması gerekir (bölüm 3). Depo **adları** da bu iki durumda farklıdır; `dnf repolist` ile kendi sisteminizde görün.

| Görev | Komut |
|---|---|
| Etkin depoları listele | `dnf repolist` |
| Paket ara (ad ve özet içinde) | `dnf search httpd` |
| Paket hakkında bilgi | `dnf info httpd` |
| Kur | `sudo dnf install httpd` (`-y` onay sormaz) |
| Kaldır | `sudo dnf remove httpd` |
| Kurulu paketleri listele | `dnf list --installed` |
| Bir dosyayı hangi paket sağlar? | `dnf provides /usr/bin/tree` |
| Güncellemeleri kontrol et / uygula | `dnf check-update`, `sudo dnf upgrade` |
| İşlem geçmişi | `dnf history` |
| Kurulu mu? (yerel veritabanı) | `rpm -q httpd` |
| Paketin dosyaları | `rpm -ql httpd` |
| Bu dosya hangi kurulu paketten? | `rpm -qf /etc/httpd/conf/httpd.conf` |

`dnf` depolarla konuşur (internet gerekir); `rpm -q` ise yalnızca **bu makinede kurulu** paketlerin yerel veritabanına bakar.

> **Uyarı — GCP PAYG image'ında `sudo dnf search/info/provides`:** RHUI istemci sertifikasını (`/etc/pki/rhui/product/content.crt`) yalnızca root okuyabildiği için GCP PAYG image'ında depo meta verisi okuyan `dnf search`, `dnf info`, `dnf provides`, `dnf check-update` komutları normal kullanıcıyla `Curl error (58): Problem with the local SSL certificate ... Permission denied` hatası verir; bu komutları `sudo` ile çalıştırın. `dnf repolist`, `dnf history`, `dnf list --installed` ve `rpm` komutları `sudo` olmadan çalışır (RHEL 10.3 GCP VM'de denendi, 2026-12-07). Kayıtlı (BYOS / yerel) sistemlerde bu kısıt yoktur.

> **Not — RHEL 10 farkları:** RHEL 10'da `dnf`, depo meta verisinden "dosya listeleri" (filelists) bölümünü varsayılan olarak indirmez; bir komut buna ihtiyaç duyarsa (ör. `dnf provides` ile dosya yolu sorgusu) otomatik yüklenir. Ayrıca RHEL 9'daki modüler paket akışları (`dnf module`) RHEL 10'da kullanılmaz. Temel `dnf` komutları aynıdır. (Kaynak: RHEL 10 "Considerations in adopting RHEL 10" belgesi; bölüm 15.)

#### Debian/Ubuntu karşılıkları

| İş | RHEL ailesi | Debian/Ubuntu |
|---|---|---|
| Depo bilgisini tazele | (otomatik) | `sudo apt update` |
| Kur / kaldır | `sudo dnf install PAKET` / `sudo dnf remove PAKET` | `sudo apt install PAKET` / `sudo apt remove PAKET` |
| Ara / bilgi | `dnf search` / `dnf info` | `apt search` / `apt show` |
| Kurulu mu? | `rpm -q PAKET` | `dpkg -l PAKET` |
| Dosya hangi paketten? | `rpm -qf DOSYA` | `dpkg -S DOSYA` |
| Web sunucusu paket/servis adı | `httpd` | `apache2` |
| SSH sunucusu servis adı | `sshd` | `ssh` |

### 5.8 `systemd` ile servislere giriş

**Servis**, arka planda sürekli çalışan bir programdır: web sunucusu, SSH sunucusu, zaman eşitleyici. RHEL'de servisleri **`systemd`** yönetir. `systemd` açılışta PID 1 olarak başlar ve hangi servislerin hangi sırayla başlayacağına karar verir.

`systemd`'nin yönettiği her şeye **birim** (unit) denir. Birim türü dosya uzantısından anlaşılır: `.service` (servis), `.socket`, `.timer` (zamanlayıcı), `.target` (birim grubu, ör. `multi-user.target`), `.mount`.

#### `systemctl` komutları

| Görev | Komut | Kalıcı mı? |
|---|---|---|
| Durumu göster | `systemctl status httpd` | — |
| Şimdi başlat | `sudo systemctl start httpd` | Hayır; yeniden açılışta başlamaz |
| Şimdi durdur | `sudo systemctl stop httpd` | Hayır |
| Yeniden başlat | `sudo systemctl restart httpd` | — |
| Yapılandırmayı yeniden yükle (servis destekliyorsa) | `sudo systemctl reload httpd` | — |
| Açılışta başlat | `sudo systemctl enable httpd` | Evet; ama **şimdi başlatmaz** |
| İkisi birden | `sudo systemctl enable --now httpd` | Evet + şimdi |
| Açılışta başlatma | `sudo systemctl disable httpd` | Evet |
| Tek kelimelik durum | `systemctl is-active httpd`, `systemctl is-enabled httpd` | — |
| Çalışan servisler | `systemctl list-units --type=service --state=running` | — |
| Başarısız birimler | `systemctl --failed` | — |
| Birim dosyasını göster | `systemctl cat httpd` | — |

> **Dikkat — `start` ile `enable` farkı:** `start` servisi **şimdi** çalıştırır; `enable` servisi **açılışta** başlayacak şekilde işaretler. Biri diğerini yapmaz. "Servisi başlattım, çalışıyordu, sunucu yeniden başlayınca gelmedi" şikâyetinin nedeni neredeyse her zaman `enable` unutulmasıdır. RHCSA sınavında da yapılandırmaların yeniden açılıştan sonra çalışması istenir.

#### `systemctl status` çıktısını okumak

```text
● httpd.service - The Apache HTTP Server
     Loaded: loaded (/usr/lib/systemd/system/httpd.service; enabled; preset: disabled)
     Active: active (running) since Mon 2026-12-07 10:20:31 +03; 2min ago
   Main PID: 4321 (httpd)
     ...
Dec 07 10:20:31 lab01 systemd[1]: Started httpd.service - The Apache HTTP Server.
```

(Örnek çıktı.) Bakılacak üç yer: **Loaded** satırında birim dosyasının yeri ve `enabled`/`disabled`; **Active** satırında `active (running)`, `inactive (dead)` veya `failed`; en altta servisin **son log satırları**. Servis başlamıyorsa ilk ipucu genellikle bu son satırlardadır.

#### Birim dosyasını okumak (yazımı M11'de)

```text
[Unit]
Description=The Apache HTTP Server
After=network.target remote-fs.target nss-lookup.target
...
[Service]
Type=notify
ExecStart=/usr/sbin/httpd $OPTIONS -DFOREGROUND
ExecReload=/usr/sbin/httpd $OPTIONS -k graceful
...
[Install]
WantedBy=multi-user.target
```

(Örnek; gerçek dosyayı `systemctl cat httpd` ile görün.)

| Bölüm / satır | Anlamı |
|---|---|
| `[Unit]` → `Description`, `After` | Açıklama; hangi birimlerden **sonra** başlayacağı |
| `[Service]` → `ExecStart` | Servisi başlatan komut |
| `[Service]` → `ExecReload` | `reload` edildiğinde çalışan komut |
| `[Install]` → `WantedBy` | `enable` edilince hangi hedefe bağlanacağı; `multi-user.target` normal açılış hedefidir |

Paketlerin getirdiği birim dosyaları `/usr/lib/systemd/system/` altındadır; yöneticinin değişiklikleri `/etc/systemd/system/` altına konur ve öncelik ondadır. Birim dosyası değişince `sudo systemctl daemon-reload` gerekir. Paket dosyasını doğrudan düzenlemeyin (paket güncellemesi ezer); doğru yöntem M11'de.

### 5.9 `journald` ile log okumaya giriş

**Log**, bir programın ne yaptığını ve hangi hataları aldığını zaman damgasıyla yazdığı kayıttır. RHEL'de `systemd`'nin bir parçası olan **`journald`**, çekirdekten, servislerden ve `systemd`'nin kendisinden gelen mesajları tek bir yerde toplar. Bu kayda **journal** denir ve `journalctl` ile okunur.

| Görev | Komut |
|---|---|
| Bir servisin logları | `journalctl -u httpd` |
| Son N satır | `journalctl -u httpd -n 20` |
| Canlı izleme | `journalctl -u httpd -f` (`Ctrl+C` ile çıkılır) |
| Zaman aralığı | `journalctl --since "10 min ago"`, `--since today`, `--since "2026-12-07 09:00" --until "2026-12-07 10:00"` |
| Önem düzeyine göre | `journalctl -p err` (err ve daha ciddi olanlar) |
| Bu açılıştan beri | `journalctl -b` |
| Sayfalamasız çıktı (pipe için) | `journalctl -u httpd --no-pager` |
| En yeni üstte | `journalctl -r` |

Önem düzeyleri (en ciddiden aza): `emerg` (0), `alert` (1), `crit` (2), `err` (3), `warning` (4), `notice` (5), `info` (6), `debug` (7). `-p err`, 0–3 arasını gösterir.

Normal kullanıcı yalnızca kendi loglarını görebilir; sistem loglarının tamamı için `sudo journalctl` kullanın (veya kullanıcınızın `wheel`, `adm` ya da `systemd-journal` grubunda olması gerekir; GCP VM'de misafir ajanı kullanıcınızı `adm` grubuna eklediği için `sudo`suz da sistem kayıtlarını görürsünüz).

#### Klasik `/var/log` ile ilişkisi

RHEL'de `rsyslog` servisi journal'daki mesajların bir kısmını klasik metin dosyalarına da yazar: `/var/log/messages` (genel), `/var/log/secure` (kimlik doğrulama, `sudo`, SSH). Bazı uygulamalar ise kendi log dosyalarını tutar: örneğin `httpd`'nin erişim ve hata kayıtları `/var/log/httpd/access_log` ve `/var/log/httpd/error_log` dosyalarındadır, journal'da değil. Kural: önce `journalctl -u SERVIS`, sonra uygulamanın kendi log dizini.

> **Not — Journal kalıcı mı?** Red Hat'in bilgi bankasına göre RHEL 7–10'da journal varsayılan olarak **kalıcı yapılandırılmamıştır**: `/var/log/journal` dizini yoksa kayıtlar bellekte (`/run/log/journal`) tutulur ve yeniden açılışta kaybolur. GCP'deki RHEL 10.3 image'ında da durum budur (2026-12-07 provası: `/var/log/journal` yok, kayıtlar `/run/log/journal` altında). Kendi sisteminizde `journalctl --list-boots` birden fazla açılış gösteriyorsa kayıtlar kalıcıdır. RHEL 10'da `journald.conf` ana dosyası `/usr/lib/systemd/journald.conf` konumundadır (RHEL 10.3'te görüldü; `/etc/systemd/journald.conf` yoktur); kalıcılığı yapılandırmak M11 (ve RHCSA'nın "journal'ı koruma" hedefi) konusudur.

### 5.10 Metin işleme

Linux'ta yapılandırma dosyaları, loglar ve komut çıktıları düz metindir. Küçük araçları birleştirerek büyük metinlerden istediğiniz bilgiyi çıkarabilirsiniz. Bu, OpenShift'te `oc get ... | grep` ve `oc logs ... | grep` olarak her gün kullanacağınız beceridir.

#### Üç kanal: stdin, stdout, stderr

Her süreç üç kanalla başlar: **standart girdi** (stdin, 0), **standart çıktı** (stdout, 1) ve **standart hata** (stderr, 2). Normalde stdin klavyeden gelir, stdout ve stderr ekrana gider. Yönlendirme ile bunları dosyalara bağlarsınız:

| Yazım | Anlamı |
|---|---|
| `komut > dosya` | stdout'u dosyaya yaz; dosya varsa **içeriğini siler** |
| `komut >> dosya` | stdout'u dosyanın sonuna ekle |
| `komut 2> dosya` | Yalnızca hataları dosyaya yaz |
| `komut > dosya 2>&1` | Hem çıktıyı hem hatayı aynı dosyaya yaz (sıra önemlidir) |
| `komut &> dosya` | Aynı şeyin `bash` kısaltması |
| `komut < dosya` | stdin'i dosyadan oku |
| `komut1 \| komut2` | komut1'in stdout'unu komut2'nin stdin'ine bağla (pipe) |
| `komut \| tee dosya` | Çıktıyı hem ekrana hem dosyaya yaz |

> **Uyarı (yıkıcı işlem):** `>` hedef dosyayı sormadan sıfırlar. `sort dosya > dosya` gibi bir komut, `sort` okumaya başlamadan dosyayı boşaltır ve içeriği kaybedersiniz. Sonucu her zaman **farklı** bir dosyaya yazın.

> **Dikkat — `sudo` ve yönlendirme:** `sudo echo metin > /etc/dosya` çalışmaz; çünkü `>` yönlendirmesini `sudo` değil, **sizin** shell'iniz (normal kullanıcı) yapar. Doğrusu: `echo metin | sudo tee /etc/dosya` (eklemek için `sudo tee -a`).

#### Araçlar

| Araç | Ne yapar | Örnek |
|---|---|---|
| `grep` | Kalıba uyan satırları seçer | `grep 'ERROR' app.log`; `-i` büyük-küçük harf duyarsız, `-v` uymayanlar, `-c` sayı, `-n` satır numarası, `-r` dizinde, `-E` genişletilmiş regex |
| `sort` | Satırları sıralar | `-n` sayısal, `-r` ters, `-k 2` ikinci sütuna göre, `-t ':'` ayırıcı |
| `uniq` | **Ardışık** tekrarları birleştirir | `-c` tekrar sayısını yazar. Önce `sort` gerekir. |
| `wc` | Sayar | `-l` satır, `-w` kelime, `-c` bayt |
| `cut` | Sütun keser | `cut -d ':' -f 1 /etc/passwd` |
| `sed` | Akış editörü; en sık kullanım yerine koyma | `sed 's/eski/yeni/g' dosya`; `-n '5,10p'` yalnızca 5–10. satırlar |
| `awk` | Sütun tabanlı işleme | `awk '{print $1}'` ilk sütun; `awk -F ':' '{print $1}'` ayırıcı; `awk '$9 >= 500'` koşul |

> **Uyarı (yıkıcı işlem):** `sed -i` dosyayı **yerinde** değiştirir; geri alma yoktur. Önce `-i` olmadan çalıştırıp çıktıyı kontrol edin, sonra `-i` ekleyin. Daha güvenlisi `sed -i.bak` ile yedek alarak değiştirmektir.

#### Temel düzenli ifadeler

| Kalıp | Anlamı | Örnek eşleşme |
|---|---|---|
| `^abc` | Satır başında `abc` | `^ERROR` |
| `abc$` | Satır sonunda `abc` | `\.conf$` |
| `.` | Herhangi bir karakter | `h.t` → `hat`, `hit` |
| `*` | Önceki öğeden sıfır veya daha çok | `ab*c` → `ac`, `abc`, `abbc` |
| `[0-9]` | Bir rakam | `[0-9][0-9][0-9]` → üç basamak |
| `\.` | Gerçek nokta karakteri | `192\.0\.2\.` |
| `(a\|b)` (`grep -E` ile) | `a` veya `b` | `"(POST\|DELETE) "` |

> **Dikkat:** Shell joker karakteri `*` ile düzenli ifadedeki `*` farklıdır. `grep` kalıplarını her zaman **tek tırnak** içine yazın; yoksa shell kalıbı dosya adlarına açmaya çalışabilir.

#### Zincir kurmak: gerçek bir log satırından rapora

Bir web sunucusu erişim logundaki satır şöyledir:

```text
203.0.113.10 - - [07/Dec/2026:09:00:12 +0300] "GET /index.html HTTP/1.1" 200 1043 "-" "curl/8.9.1"
```

Boşluklara göre sütunlar: `$1` istemci IP adresi, `$4` zaman, `$6`–`$8` istek, `$9` HTTP durum kodu, `$10` yanıt boyutu. "En çok istek atan 5 adres" zinciri:

```bash
awk '{print $1}' access.log | sort | uniq -c | sort -rn | head -n 5
```

Adım adım: `awk` yalnızca IP sütununu alır → `sort` aynı IP'leri alt alta getirir → `uniq -c` ardışık aynı satırları sayar → `sort -rn` sayıya göre büyükten küçüğe sıralar → `head -n 5` ilk beşi gösterir. Bu zinciri LAB-01-06'da hazır bir log dosyası üzerinde kuracaksınız.

> **İpucu:** Uzun bir zinciri **parça parça** kurun: önce ilk komutu çalıştırıp çıktıya bakın, sonra `| sort` ekleyin, tekrar bakın. Böylece hangi adımın beklemediğiniz sonucu ürettiğini hemen görürsünüz.

### 5.11 SSH ile uzak bağlantı

**SSH** (Secure Shell), başka bir makinede şifreli bir shell açmanızı sağlar. İki taraf vardır: bağlantıyı başlatan **istemci** (`ssh` komutu) ve bağlantıyı kabul eden **sunucu** (`sshd` servisi, varsayılan port 22).

```bash
ssh kullanici@sunucu-adresi
```

İlk bağlantıda istemci, sunucunun **host anahtarının parmak izini** gösterir ve "Are you sure you want to continue connecting (yes/no)?" diye sorar. `yes` derseniz parmak izi `~/.ssh/known_hosts` dosyasına kaydedilir. Sonraki bağlantılarda parmak izi değişirse SSH sizi uyarır; bu ya sunucu yeniden kurulduğu ya da araya biri girdiği (ortadaki adam saldırısı) anlamına gelir.

#### Parola ve anahtar

İki yaygın kimlik doğrulama yöntemi vardır:

- **Parola:** Basit ama tahmin edilebilir, kaba kuvvet saldırısına açık. Bulut VM'lerinde genellikle kapalıdır.
- **Anahtar çifti:** `ssh-keygen` ile iki dosya üretilir. **Özel anahtar** (private key) sizde kalır; **genel anahtar** (public key, `.pub` uzantılı) sunucudaki hedef kullanıcının `~/.ssh/authorized_keys` dosyasına eklenir. Bağlanırken sunucu, özel anahtarın sizde olduğunu kriptografik olarak doğrular; özel anahtar ağdan hiç geçmez.

| Dosya | Nerede | İzin | Paylaşılır mı? |
|---|---|---|---|
| `~/.ssh/id_ed25519` (özel anahtar) | İstemci | `600` | **Asla** |
| `~/.ssh/id_ed25519.pub` (genel anahtar) | İstemci | `644` | Evet |
| `~/.ssh/authorized_keys` | Sunucu, hedef kullanıcının ev dizini | `600` | — |
| `~/.ssh/` dizini | Her iki taraf | `700` | — |
| `~/.ssh/known_hosts` | İstemci | `644` | — |

`sshd`, `~/.ssh` ve `authorized_keys` izinleri fazla açıksa (ör. başkası yazabiliyorsa) anahtarı **kabul etmez**; bu, "anahtarı ekledim ama hâlâ parola soruyor" sorununun en sık nedenidir.

Genel anahtarı sunucuya kopyalamanın olağan yolu `ssh-copy-id kullanici@sunucu` komutudur; ancak bunun için sunucuda parola ile girişin açık olması gerekir. LAB-01-07'de parola girişi kapalı olabileceği için anahtarı elle yerleştireceksiniz.

> **Uyarı:** Özel anahtar sizin dijital kimliğinizdir. E-postayla göndermeyin, sohbet kanalına yapıştırmayın, **hiçbir Git reposuna commit etmeyin**, ekran görüntüsünde göstermeyin. Gerçek kullanımda anahtarı bir parola (passphrase) ile koruyun; her seferinde parola yazmamak için `ssh-agent` kullanılır. Bu modülde lab anahtarı kolaylık için parolasız üretilir ve labın sonunda silinir.

> **Not — RHEL 9 ve 10:** OpenSSH sunucusu varsayılan olarak root'un **parola ile** girişine izin vermez (`PermitRootLogin prohibit-password`). Ayrıca `scp` arka planda SFTP protokolünü kullanır; komutun kullanımı değişmez.

#### Dosya aktarma: `scp`

```bash
scp rapor.txt kullanici@sunucu:/home/kullanici/
scp kullanici@sunucu:/var/log/uygulama.log .
```

İlki yerel dosyayı uzağa, ikincisi uzaktaki dosyayı bulunduğunuz dizine (`.`) kopyalar. Uzak yol `kullanici@sunucu:YOL` biçimindedir; iki nokta unutulursa `scp` yerel bir kopya yapar.

### 5.12 Temel ağ komutları

Bu bölüm yalnızca "bak ve oku" düzeyindedir. IP adresi, alt ağ, yönlendirme ve DNS kavramlarını M02'de öğreneceksiniz.

| Komut | Ne gösterir | Okunacak yer |
|---|---|---|
| `hostname` | Makinenin adı | — |
| `hostnamectl` | Ad + işletim sistemi + çekirdek bilgisi | `Static hostname`, `Operating System` |
| `ip -br addr` | Ağ arayüzleri ve IP adresleri, kısa biçim | `lo` (127.0.0.1, makinenin kendisi) ve asıl arayüz (`eth0`, `ens4` vb.) |
| `ip route` | Yönlendirme tablosu | `default via X.X.X.X` satırı: varsayılan ağ geçidi |
| `ping -c 3 HEDEF` | Hedefe ICMP paketleri gönderir | `0% packet loss`, gecikme (`time=`) |
| `ss -tlnp` | Dinlenen TCP portları ve süreçleri | `LISTEN` satırlarında `:22` (SSH), `:80` (web) |
| `curl -I URL` | Bir web adresinin yalnızca başlıklarını getirir | İlk satırdaki durum kodu (`200`, `301`, `404`) |

`ss` seçenekleri: `-t` TCP, `-l` yalnızca dinleyenler (listening), `-n` port numaralarını sayı olarak göster, `-p` portu açan süreci göster (başka kullanıcıların süreçleri için `sudo` gerekir).

> **Not:** Bazı ağlar ve bulut ortamları `ping`'in kullandığı ICMP paketlerini engeller. `ping` başarısız olup `curl` başarılıysa ağ çalışıyordur. Eski kaynaklarda geçen `ifconfig` ve `netstat` komutları RHEL'de varsayılan olarak kurulu değildir; yerlerine `ip` ve `ss` kullanılır.

---

## 6. Mimari

Linux'ta yazdığınız bir komutun yolculuğu:

```mermaid
flowchart TB
    U[Siz] -->|klavye| T[Terminal]
    T --> S["Shell (bash)<br/>komutu okur, değişkenleri ve joker karakterleri açar"]
    S -->|yerleşik komut: cd, echo, export| S
    S -->|program: ls, grep, dnf| P["Süreç<br/>PID, sahip kullanıcı, stdin/stdout/stderr"]
    P -->|sistem çağrısı: dosya aç, belleğe yaz, ağa bağlan| K["Çekirdek (kernel)<br/>izin denetimi, süreç ve bellek yönetimi"]
    K --> FS["Dosya sistemi<br/>/etc, /var, /home, /proc"]
    K --> HW["Donanım<br/>CPU, bellek, disk, ağ kartı"]
    SD["systemd (PID 1)"] -->|servisleri başlatır| SV["Servisler<br/>sshd, httpd"]
    SV --> K
    SV -->|mesajlar| J["journald<br/>journalctl ile okunur"]
    K -->|çekirdek mesajları| J
```

Okuma ipuçları:

- Shell bir aracıdır: komutu yorumlar, ya kendisi yapar (yerleşik komutlar) ya da bir **süreç** başlatır.
- Her süreç bir **kullanıcı** adına çalışır. Bir dosyaya erişmek istediğinde **çekirdek** o kullanıcının izinlerini denetler; "Permission denied" bu denetimden gelir.
- `systemd` açılışta ilk başlayan süreçtir (PID 1) ve servisleri başlatır; servislerin ve çekirdeğin mesajları `journald`'da toplanır.
- Container'da da aynı resim geçerlidir, tek farkla: container'ın ana süreci kendi yalıtılmış görünümünde PID 1'dir ve çekirdek node ile paylaşılır (M03).

## 7. Desteklenen / Desteklenmeyen Yapılandırmalar ve Sürüm Uyumu

| Ortam | Durum | Not |
|---|---|---|
| RHEL 10 (fiziksel, yerel VM, GCP VM) | Ana hedef | Bütün lablar bu ortama göre yazıldı. GCP'de ana yol PAYG image'ıdır (`rhel-cloud/rhel-10`): depolar RHUI'den gelir, `subscription-manager` kaydı gerekmez. BYOS image, yerel VM ve fiziksel makinede Developer Subscription ile kayıt gerekir. Durum: `DOCUMENTED`; 8 lab RHEL 10.3 GCP PAYG VM'de prova edildi (2026-12-07, `evidence/`), sahibin çalıştırması bekleniyor. |
| RHEL 9 | Uyumlu | Bütün komutlar aynıdır; farklar aşağıdaki tabloda. |
| AlmaLinux / Rocky Linux / CentOS Stream 10 | Uyumlu (beklenen) | Abonelik kaydı gerekmez; paket depo adları farklı olabilir. Doğrulanmadı. |
| RHEL for WSL (Windows) | Uyumlu (koşullu) | `systemd`'nin etkin olması ve SSH sunucusunun kurulması gerekir; doğrulanmalı. |
| Ubuntu / Debian (yerel, WSL2) | Kısmen | `dnf` → `apt`, `httpd` → `apache2`, `sshd` → `ssh`; SELinux yerine AppArmor. Bölüm 5.7'deki tabloyu kullanın. |
| `linux-lab` container'ı | Yedek yol | Bölüm 3.1'deki lab tablosu. Container'da genellikle root'sunuz; bazı komutlar (`ping`, `ss -p`, `systemctl`) farklı davranabilir. Image adı ve davranışı doğrulanmalı. |
| macOS terminali | Desteklenmez | macOS'un komutları BSD kökenlidir; seçenekler farklıdır (ör. `sed -i`, `stat -c`). Labları macOS terminalinde değil, lab makinesinde yapın. |

### RHEL 9 ile RHEL 10 arasında bu modülü etkileyen farklar

| Konu | RHEL 9 | RHEL 10 | Kaynak / durum |
|---|---|---|---|
| `dnf` dosya listesi meta verisi | Varsayılan indirilir | Varsayılan indirilmez; gerekince otomatik yüklenir | RHEL 10 "Considerations in adopting RHEL 10", yazılım yönetimi bölümü |
| Modüler paket akışları (`dnf module`) | Var | Kullanılmaz | Aynı belge |
| `dnf` sürümü | DNF 4 | DNF 4 (4.20 serisi) | RHEL 10 errata kayıtları; `dnf --version` ile kontrol edin |
| `journald.conf` ana dosyası | `/etc/systemd/journald.conf` | `/usr/lib/systemd/journald.conf`; yerel ayar `/etc/systemd/journald.conf` veya `.d` dizininde | Red Hat bilgi bankası; RHEL 10.3 GCP VM'de görüldü (2026-12-07) |
| Journal kalıcılığı | Varsayılan kalıcı değil | Varsayılan kalıcı değil | Red Hat bilgi bankası (RHEL 7–10) |
| `PermitRootLogin` varsayılanı | `prohibit-password` | `prohibit-password` (beklenen) | RHEL 10 paket varsayılanı doğrulanmalı. GCP'deki RHEL 10.3 image'ı `/etc/ssh/sshd_config` içinde `PermitRootLogin no` ve `PasswordAuthentication no` ayarlar (`sudo sshd -T`, 2026-12-07) |

## 8. Uygulamalı Çalışma

Labları sırayla yapın; her lab bir öncekinde öğrendiklerinizi kullanır ama oluşturduğu her şeyi kendi temizlik adımında kaldırır.

| Lab | Başlık | Süre | Tür | Ortam |
|---|---|---|---|---|
| [`LAB-01-01`](labs/LAB-01-01-shell-and-filesystem.md) | Shell ve Dosya Sisteminde Gezinme | 35 dk | rehberli | RHEL 10 · `linux-lab` |
| [`LAB-01-02`](labs/LAB-01-02-files-permissions-ownership.md) | Dosyalar, İzinler ve Sahiplik | 40 dk | rehberli | RHEL 10 · `linux-lab` (kısıtlı) |
| [`LAB-01-03`](labs/LAB-01-03-users-groups-sudo.md) | Kullanıcılar, Gruplar ve `sudo` | 25 dk | rehberli | RHEL 10 · `linux-lab` (kısmen) |
| [`LAB-01-04`](labs/LAB-01-04-processes-and-packages.md) | Süreçler ve Paket Yönetimi | 30 dk | rehberli | RHEL 10 · `linux-lab` (doğrulanmalı) |
| [`LAB-01-05`](labs/LAB-01-05-systemd-and-journald.md) | `systemd` Servisleri ve `journalctl` | 35 dk | rehberli | RHEL 10 (gerçek makine) |
| [`LAB-01-06`](labs/LAB-01-06-text-processing-pipes.md) | Metin İşleme: `grep`, `sed`, `awk`, Pipe | 35 dk | rehberli | RHEL 10 · `linux-lab` |
| [`LAB-01-07`](labs/LAB-01-07-ssh-and-basic-network.md) | SSH ile Uzak Bağlantı ve Temel Ağ Komutları | 25 dk | rehberli | RHEL 10 (gerçek makine) |
| [`LAB-01-08`](labs/LAB-01-08-broken-service-challenge.md) | Challenge: Başlamayan Servis | 15 dk | challenge | RHEL 10 (gerçek makine) |

**Öğrenci başına ortam:** Her öğrencinin kendi lab makinesi (kendi VM'i, WSL2 dağıtımı veya `linux-lab`'i). LAB-01-03 ve LAB-01-05 sistem genelinde değişiklik yaptığı (kullanıcı, servis, port 80) için paylaşımlı bir makinede birden çok öğrenciyle yapılamaz.

## 9. Günlük Operasyon, Güvenlik, Performans, Yüksek Erişilebilirlik, Yedekleme

- **Günlük operasyon:** Bir sunucuya bağlandığınızda alışkanlık haline getirin: `hostnamectl` (doğru makinede miyim?), `whoami` (doğru kullanıcı mıyım?), `systemctl --failed` (başarısız servis var mı?), `df -h` (disk doluyor mu?), `journalctl -p err -b` (bu açılıştan beri hatalar).
- **Güvenlik:** En az yetki (`sudo`, root shell'de oyalanmama); `chmod 777` yok; özel anahtarlar paylaşılmaz ve repoya girmez; parola giriş yerine anahtar; SELinux sorunları kapatılarak çözülmez (M11). Lab parolalarını başka hiçbir yerde kullanmayın.
- **Performans:** Yalnızca gözlem düzeyinde: `top`, `ps aux --sort=-%mem`, `free -h`, `df -h`. Ayar ve analiz M11 ve M35'te.
- **Yüksek erişilebilirlik:** Bu modülde uygulanmaz.
- **Yedekleme:** Bu modülde uygulanmaz. Tek alışkanlık: bir yapılandırma dosyasını değiştirmeden önce kopyasını alın (`sudo cp dosya dosya.yedek`) veya `tar` ile arşivleyin.

## 10. Otomasyon

Bu modülde otomasyon araçları (Ansible vb.) kullanılmaz; ilke "önce elle, sonra otomasyon"dur. Elle çalıştırdığınız komutları bir dosyaya yazarak ilk otomasyonunuzu yapabilirsiniz. Mini projenin ileri adımı için örnek bir başlangıç:

```bash
#!/bin/bash
# Prints a short status summary of this machine.
echo "Host: $(hostname)"
echo "OS: $(grep '^PRETTY_NAME=' /etc/os-release | cut -d '"' -f 2)"
echo "Root disk usage: $(df -h / | awk 'NR==2 {print $5}')"
echo "Running services: $(systemctl list-units --type=service --state=running --no-legend | wc -l)"
```

**Açıklama:** `$( ... )` (komut yerine koyma) içindeki komutu çalıştırıp çıktısını metne yerleştirir. `NR==2` `awk`'ta "ikinci satır" demektir (ilk satır `df` başlığıdır). `--no-legend` `systemctl`'in başlık ve özet satırlarını gizler, böylece `wc -l` yalnızca servisleri sayar. Dosyayı `durum.sh` olarak kaydedip `chmod u+x durum.sh` ve `./durum.sh` ile çalıştırabilirsiniz. Koşullar (`if`), döngüler (`for`) ve argümanlar (`$1`) M11'de.

## 11. Sık Karşılaşılan Sorunlar ve Sorun Giderme

### Üç temel akış

**"Permission denied"**

1. Komutu hangi kullanıcıyla çalıştırdınız? → `whoami`, `id`
2. Dosyanın sahibi, grubu ve izinleri ne? → `ls -l dosya`
3. Yol üzerindeki dizinlerde `x` izniniz var mı? → `namei -l /tam/yol/dosya` (yoldaki her parçanın iznini gösterir)
4. Çalıştırmaya mı çalışıyorsunuz? → `x` izni var mı?
5. İzinler doğru görünüyor ama hâlâ reddediliyorsa SELinux olabilir (`ls -Z`, `sudo ausearch -m avc -ts recent`); **kapatmayın**, M11'de çözülür.
6. Çözüm: en az yetkiyle (`chmod u+x`, `chgrp` + `chmod g+w`, `sudo` ile tek komut). `777` değil.

**"command not found"**

1. Yazım doğru mu? (büyük-küçük harf)
2. Kurulu mu? → `type komut` "not found" diyorsa kurulu değildir (veya `PATH`'te değildir). Hangi pakette olduğunu `dnf provides '*/bin/komut'` ile bulun, sonra `sudo dnf install PAKET`.
3. Bulunduğunuz dizindeki bir betik mi? → `./betik.sh` yazın.
4. `PATH`'te mi? → `echo $PATH`

**Servis başlamıyor**

1. `systemctl status SERVIS` → `Active:` satırı ve en alttaki log satırları
2. `journalctl -u SERVIS -n 50 --no-pager` → ilk hata mesajını bulun (son değil, **ilk** hata çoğu zaman kök nedene en yakın olanıdır)
3. Servisin kendi yapılandırma denetimi varsa çalıştırın (ör. `sudo httpd -t`, `sudo sshd -t`; yapılandırma ve anahtar dosyalarını okuyabilmeleri için root yetkisi gerekir)
4. Port meşgul mü? → `sudo ss -tlnp`
5. Uygulamanın kendi log dosyası → `/var/log/SERVIS/`
6. Düzelttikten sonra: `sudo systemctl restart SERVIS` → `systemctl is-active SERVIS` → servisin işini yaptığını doğrulayın (ör. `curl`)

### Belirti tablosu

| Belirti | Olası neden | Teşhis komutu | Çözüm |
|---|---|---|---|
| `bash: ./betik.sh: Permission denied` | Dosyada çalıştırma izni yok | `ls -l betik.sh` | `chmod u+x betik.sh` |
| `bash: betik.sh: command not found` (dosya orada) | `./` yazılmadı | `ls`, `echo $PATH` | `./betik.sh` |
| `cd: /home/baskasi: Permission denied` | Ev dizini `700` | `ls -ld /home/baskasi` | Beklenen davranış; paylaşım için ortak dizin kullanın |
| Gruba eklendim ama hâlâ erişemiyorum | Oturum yenilenmedi | `id` ile `id KULLANICI` karşılaştırması | Oturumu kapatıp açın |
| `... is not in the sudoers file` veya `Sorry, user ... may not run sudo on ...` (`sudo -v`) | Kullanıcı `wheel` grubunda değil | `id` | Yetkili bir yöneticiye `usermod -aG wheel` yaptırın |
| Dosyamı düzenleyemiyorum, sahibi root | Dosya `sudo` ile oluşturuldu | `ls -l` | `sudo chown $USER:$USER dosya` |
| `dnf` "This system is not registered" / depo hatası (BYOS, yerel VM, fiziksel makine) | RHEL aboneliğe kayıtlı değil | `sudo subscription-manager status` (yalnızca kayıtlı sistem yolunda anlamlıdır) | `subscription-manager` ile kayıt (GCP BYOS için ENV-01 kılavuzu Faz D.3) |
| `dnf` depo hatası (GCP PAYG image'ı) | RHUI depolarına ulaşılamıyor; kayıt eksikliği **değildir** | `dnf repolist`, `rpm -qa \| grep -i rhui` (RHUI istemci paketi kurulu mu?) | VM'in internete/RHUI'ye çıkışını kontrol edin; PAYG VM'i `subscription-manager` ile **kaydetmeyin** |
| Servis yeniden açılışta gelmiyor | `enable` yapılmadı | `systemctl is-enabled SERVIS` | `sudo systemctl enable SERVIS` |
| `Address already in use` | Port başka süreçte | `sudo ss -tlnp` | Diğer süreci durdurun veya portu değiştirin |
| `>` sonrası dosya boş | Aynı dosyayı hem okuyup hem yazdınız | — | Farklı bir hedef dosya kullanın |
| `vi`'dan çıkamıyorum | — | — | `Esc`, `:q!`, `Enter` |
| SSH anahtarı eklendi ama hâlâ parola soruyor / reddediliyor | `~/.ssh` veya `authorized_keys` izni/sahibi yanlış | `ls -ld ~/.ssh; ls -l ~/.ssh` (sunucuda), `ssh -v` | `700` / `600`, sahip hedef kullanıcı |
| Yapıştırılan betik `\r: command not found` hatası veriyor | Windows satır sonları (CRLF) | `file betik.sh` ("with CRLF line terminators") | `sed -i 's/\r$//' betik.sh` |

## 12. Gerçek Hayat Senaryosu

**Durum:** Bir ekip, yeni yazdığı bir web uygulamasını container olarak test ortamına koydu. Container başlıyor, birkaç saniye sonra kapanıyor. Geliştirici "bende çalışıyor" diyor. Sizden container'ın içine girip izinlere ve loglara bakmanız isteniyor.

**Bu modülle nasıl yaklaşırsınız:**

1. **Log'a bakın.** Container'ın son çıktısında (ileride `oc logs`) şu satırı görürsünüz: `open /var/cache/app/session.db: permission denied`. Bu bir Linux izin hatasıdır.
2. **Kim olarak çalışıyor?** Container'a bir shell açıp (ileride `oc rsh` veya `oc debug`) `id` çalıştırırsınız: `uid=1000680000 gid=0(root) groups=0(root),1000680000`. Rastgele bir UID ve root grubu (bölüm 5.4).
3. **Dizinin izni ne?** `ls -ld /var/cache/app` → `drwxr-xr-x. 1 1001 root ... /var/cache/app`. Dizinin sahibi UID 1001, grup `root` ama grubun yazma hakkı yok (`r-x`).
4. **Kök neden (tek cümle):** Uygulama, sahibi UID 1001 olan ve gruba yazma izni vermeyen bir dizine yazmaya çalışıyor; OpenShift ise container'ı başka bir UID ve root grubuyla çalıştırıyor.
5. **Doğru çözüm:** Image'ı oluştururken bu dizini root grubuna verip gruba yazma izni tanımak (`chgrp -R 0 /var/cache/app && chmod -R g=u /var/cache/app`). **Yanlış çözümler:** `chmod 777` (herkese yazma), container'ı root olarak çalıştırmak için güvenlik ayarlarını gevşetmek.

Bu senaryonun OpenShift tarafını M03 (image hazırlama) ve M08 (sorun giderme) modüllerinde uygulayacaksınız. Burada önemli olan, sorunun özünün `id`, `ls -l` ve log okumayla çözülen bir Linux sorusu olduğunu görmenizdir.

## 13. Mini Proje

### "Sunucu durum raporu"

Lab makinenizde, betik yazmak zorunda olmadan, komut zincirleriyle (`|`, `>`, `>>`) aşağıdaki bilgileri `~/durum-raporu.txt` dosyasına yazın. Her bölümün başına okunabilir bir başlık satırı ekleyin (ör. `echo "== Disk doluluk ==" >> ~/durum-raporu.txt`).

1. İşletim sistemi adı ve sürümü
2. Kök dosya sisteminin (`/`) doluluk oranı
3. En çok bellek kullanan 3 süreç (komut adı ve %MEM)
4. Şu anda çalışan servis sayısı
5. Bu açılıştan beri `err` ve daha ciddi düzeydeki son 10 journal kaydı
6. Dinlenen TCP portları

**Teslim edilecekler:**

- Kullandığınız komutlar (bir `komutlar.md` dosyasında, her biri kod bloğu içinde ve kısa açıklamalı)
- Oluşan `durum-raporu.txt` dosyası

> **Dikkat:** Raporda IP adresi, makine adı veya kullanıcı adı gibi kişisel/kurumsal bilgiler bulunabilir. Paylaşmadan veya kişisel reponuza koymadan önce bunları `x.x.x.x`, `HOSTNAME` gibi yer tutucularla değiştirin (bunu `sed` ile yapabilirsiniz).

**Değerlendirme ölçütleri:** doğruluk (her bilgi doğru komutla alınmış), pipe kullanımı (gereksiz ara dosya yok), okunabilirlik (başlıklar, düzen). Ayrıntılı ölçütler eğitmendedir.

**İleri isteyenler için:** Aynı işi bölüm 10'daki örnekten yola çıkarak çalıştırılabilir bir shell betiğine çevirin (`durum.sh`) ve çıktısını bir dosyaya yönlendirin.

**Temizlik:** Projeyi teslim ettikten sonra `rm ~/durum-raporu.txt` (ve betik yazdıysanız `rm ~/durum.sh`).

## 14. Değerlendirme

- **Quiz:** [`quiz.md`](quiz.md) — 20 soru (çoktan seçmeli, gerekçeli doğru/yanlış, komut çıktısı yorumlama, komut yazma, sorun giderme senaryosu) ve RHEL 10 lab makinesinde çözülecek 5 RHCSA tarzı uygulamalı görev; süre ~45 dk + ~30 dk. Sorular H1–H7 hedeflerine etiketlidir. Cevap anahtarı eğitmen dosyasındadır (`instructor/quiz-answers.md`).
- **Hızlı not sayfası:** [`cheatsheet.md`](cheatsheet.md) — yazdırılabilir tek sayfa: konu başlıklarına göre komutlar (shell, dosya, izin, süreç ve paket, servis ve log, metin işleme, SSH ve ağ, hızlı sorun giderme) ve en sık üç hata: izin reddinde `chmod 777`, `enable` unutmak, `rm -rf` öncesi yolu kontrol etmemek.
- **Challenge lab:** [`LAB-01-08`](labs/LAB-01-08-broken-service-challenge.md) — başlamayan bir servisi rehbersiz teşhis edip kök nedeni tek cümleyle yazma.
- **Mülakat soruları:** Seviye 0'da yoktur.

## 15. Kaynaklar

Doğrulama tarihi: 2026-12-07. docs.redhat.com sayfaları otomatik erişime HTTP 403 döndürdüğü için bazı RHEL 10 içerikleri arama sonuçlarındaki özetlerden ve Red Hat bilgi bankası başlıklarından doğrulandı; bu maddeler ilk gerçek çalıştırmada kontrol edilmelidir.

- Red Hat, EX200 RHCSA sınav sayfası (RHEL 10 tabanlı olduğu, sınav hedefleri): <https://www.redhat.com/en/services/training/ex200-red-hat-certified-system-administrator-rhcsa-exam>
- Red Hat, EX200 sınav hedefleri: <https://www.redhat.com/training/courses/ex200/examobjective>
- RHEL 10 belgeleri ana sayfası: <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10>
- RHEL 10, "Managing software with the DNF tool": <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html-single/managing_software_with_the_dnf_tool/index>
- RHEL 10, "Considerations in adopting RHEL 10" — yazılım yönetimi (filelists, modülerlik): <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/considerations_in_adopting_rhel_10/software-management>
- Red Hat bilgi bankası, "How to enable persistent logging for the systemd journal" (RHEL 7–10): <https://access.redhat.com/solutions/696893>
- RHEL 10, UBI init image'ları (yedek yol için): <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/building_running_and_managing_containers/understanding-the-ubi-init-images>
- Red Hat Developer, RHEL'i WSL'de kullanmaya başlama: <https://developers.redhat.com/articles/2025/05/20/getting-started-rhel-windows-subsystem-linux>
- `journald.conf(5)` kılavuz sayfası: <https://man7.org/linux/man-pages/man5/journald.conf.5.html>
- `bash(1)`, `ls(1)`, `chmod(1)`, `useradd(8)`, `systemctl(1)`, `journalctl(1)`, `ssh(1)`, `ssh-keygen(1)`, `ss(8)`, `ip(8)`: lab makinesinde `man KOMUT`; çevrimiçi: <https://man7.org/linux/man-pages/>
- OpenShift, rastgele kullanıcı kimliği desteği (image yazarları için): <https://docs.redhat.com/en/documentation/openshift_container_platform/4.22/html/images/creating-images> (bölüm "Supporting arbitrary user ids"; sayfa yolu doğrulanmalı)
- Google Cloud, "Troubleshooting the sudoers file" (`google-sudoers` grubu, `/etc/sudoers.d/google_sudoers`): <https://docs.cloud.google.com/compute/docs/troubleshooting/troubleshooting-sudoers-file>
- Google Cloud, "Guest agent functions" (kullanıcı oluşturma, `google-sudoers` üyeliği, OS Login): <https://docs.cloud.google.com/compute/docs/images/guest-agent-functions>
- Örnek log dosyasındaki IP adresleri belgelendirme için ayrılmış aralıklardandır (RFC 5737): <https://www.rfc-editor.org/rfc/rfc5737>

## 16. Kabul Kriterleri ve Doğrulama Durumu

- [ ] Bütün lablar en az bir kez sahibi tarafından RHEL 10 lab makinesinde çalıştırıldı (`evidence/LAB-01-NN.md`; şu an yalnızca VM provası kayıtları var, 2026-12-07)
- [ ] "Doğrulanmalı" maddeleri (`instructor/field-notes.md` listesi) gerçek çalıştırmada kontrol edildi ve metin güncellendi
- [x] `LAB-01-08` bozma betiği gerçek makinede prova edildi (RHEL 10.3 GCP VM, 2026-12-07; F4 düzeltildi; `evidence/LAB-01-08.md`)
- [ ] `LINUX_LAB_IMAGE` hazır
- [ ] Slayt taslağı, quiz ve hızlı not sayfası üretildi
- [ ] Teknik inceleme ve dil incelemesi yapıldı
- **Durum:** `DOCUMENTED` · VM provası: geçti (2026-12-07)
