# LAB-01-04 — Süreçler ve Paket Yönetimi

Bu labda çalışan süreçleri listeler, arka planda süreç başlatır, `SIGTERM` ile `SIGKILL` arasındaki farkı kendi gözünüzle görür; ardından `dnf` ve `rpm` ile bir web sunucusu paketini arar, kurar ve inceler.

| | |
|---|---|
| **Modül** | M01 — Linux Temelleri |
| **Seviye** | Seviye 0 |
| **Süre** | ~30 dk |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol) · `linux-lab` container'ı (yedek yol; paket kurulumu doğrulanmalı) |
| **Gerekli yetki** | Normal kullanıcı (süreçler) + `sudo` (paket kurma/kaldırma) |
| **Öğrenci başına ortam** | Kendi lab makinesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-07) |

## Amaç

Bu lab sonunda:

- `ps`, `pgrep` ve `top` ile süreçleri **listeleyebilecek**, en çok bellek/CPU kullananları **bulabileceksiniz**.
- Bir süreci arka planda **başlatabilecek**, ön plana/arka plana **taşıyabileceksiniz**.
- `kill` ile `SIGTERM` ve `SIGKILL` **gönderebilecek**, aralarındaki farkı **açıklayabileceksiniz**.
- `dnf` ile paket **arayabilecek, kurabilecek, kaldırabilecek**; `rpm -q` ile kurulu paketleri **sorgulayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** 25 dk · **Temizlik:** 3 dk + challenge (isteğe bağlı) 10 dk
- **Bekleme:** Paket indirme süresi ağ hızınıza bağlıdır.
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-01-02` tamamlandı (betik ve `chmod u+x`); ders notunun 5.6 ve 5.7 bölümlerini okudunuz.
- [ ] RHEL'in paket depolarına erişiminiz var. GCP'deki kullandıkça öde (PAYG) image'ında (`rhel-cloud/rhel-10`, kursun ana yolu) depolar Red Hat Update Infrastructure (RHUI) üzerinden gelir; **kayıt gerekmez, VM'i kaydetmeyin**. Kendi aboneliğinizi getirdiğiniz (BYOS) image'da, yerel VM'de veya fiziksel makinede sistem Red Hat Developer Subscription ile `subscription-manager` üzerinden kayıtlı olmalıdır (ders notu, bölüm 3).
- [ ] Ön kontrol:

```bash
command -v ps pgrep top
sudo dnf repolist
```

**Açıklama:** `command -v` her komutun yolunu yazar; eksik olan için hiçbir şey yazmaz. `dnf repolist` etkin paket depolarını listeler.

**Örnek çıktı (RHEL 10 — BYOS/kayıtlı sistem örneği):**

```text
/usr/bin/ps
/usr/bin/pgrep
/usr/bin/top
Updating Subscription Management repositories.
repo id                                      repo name
rhel-10-for-x86_64-appstream-rpms            Red Hat Enterprise Linux 10 for x86_64 - AppStream (RPMs)
rhel-10-for-x86_64-baseos-rpms               Red Hat Enterprise Linux 10 for x86_64 - BaseOS (RPMs)
```

Bu örnek `subscription-manager` ile kayıtlı bir sistemden (BYOS image, yerel VM, fiziksel makine) alınmış biçimdedir; depo kimlikleri mimariye göre de değişir. **GCP PAYG image'ında** depolar RHUI'den geldiği için `Updating Subscription Management repositories.` satırı görünmez ve depo kimlikleri **farklıdır**:

**Gerçek çıktı (RHEL 10.3, GCP PAYG VM, 2026-12-07; kısaltılmış):**

```text
repo id                                                    repo name
google-cloud-sdk                                           Google Cloud SDK
google-compute-engine                                      Google Compute Engine
rhui-codeready-builder-for-rhel-10-x86_64-rhui-rpms        Red Hat CodeReady Linux Builder for RHEL 10 x86_64 (RPMs) from RHUI
rhui-rhel-10-for-x86_64-appstream-rhui-rpms                Red Hat Enterprise Linux 10 for x86_64 - AppStream from RHUI (RPMs)
rhui-rhel-10-for-x86_64-baseos-rhui-rpms                   Red Hat Enterprise Linux 10 for x86_64 - BaseOS from RHUI (RPMs)
rhui-rhel-10-for-x86_64-extensions-rhui-rpms               Red Hat Enterprise Linux 10 for x86_64 - Extensions (RPMs) from RHUI
rhui-rhel-10-for-x86_64-supplementary-rhui-rpms            Red Hat Enterprise Linux 10 for x86_64 - Supplementary (RPMs) from RHUI
...
```

GCP listesinde her deponun ayrıca `-debug-rpms` ve `-source-rpms` eşleri de görünür (yukarıda kısaltıldı). Hangi yolda olursanız olun, listede bir BaseOS ve bir AppStream deposu görmeniz yeterlidir.

> **Uyarı — GCP PAYG'de depo okuyan `dnf` komutları `sudo` ister:** RHUI istemci sertifikası (`/etc/pki/rhui/product/content.crt`) yalnızca root tarafından okunabilir. Normal kullanıcıyla `dnf search`, `dnf info`, `dnf provides`, `dnf check-update` çalıştırırsanız şu hatayı alırsınız: `Curl error (58): Problem with the local SSL certificate ... could not load PEM client certificate from /etc/pki/rhui/product/content.crt ... Permission denied`. Bu labda bu komutlar bu yüzden `sudo` ile yazılmıştır. `dnf repolist`, `dnf history` ve `rpm` komutları `sudo` olmadan da çalışır.

Depo listesi boşsa veya hata alıyorsanız:

- **BYOS / yerel VM / fiziksel makine:** "This system is not registered" görüyorsanız sistemi `subscription-manager` ile kaydedin (GCP BYOS için ENV-01 kılavuzu, Faz D.3) veya eğitmeninize danışın.
- **GCP PAYG:** Kayıt **yapmayın**; sorun büyük olasılıkla VM'in RHUI sunucularına erişimidir. Eğitmeninize danışın.

> **`linux-lab` container'ında:** `ps` yoksa `dnf install -y procps-ng` ile kurun (container'da root olduğunuz için `sudo` gerekmez). Container'ın paket depoları (UBI depoları) abonelik gerektirmez ama içerdikleri paketler sınırlıdır.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 lab makinesi (GCP VM, yerel VM, WSL2) | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP PAYG VM, 2026-12-07) | GCP PAYG image'ında depolar RHUI'den gelir, kayıt gerekmez ama depo okuyan `dnf` komutları `sudo` ister; BYOS image, yerel VM ve WSL2'de abonelik kaydı gerekir |
| RHEL 9 | DOCUMENTED (beklenen uyum) | Yok |
| AlmaLinux, Rocky Linux, CentOS Stream | DOCUMENTED (beklenen uyum) | Depo adları farklı; abonelik gerekmez |
| Ubuntu / Debian | DOCUMENTED (kısmen) | `dnf` → `apt`, `httpd` → `apache2`, `rpm -q` → `dpkg -l` (ders notu 5.7 tablosu) |
| `linux-lab` container'ı | DOCUMENTED (doğrulanmalı) | `httpd` paketinin container depolarında bulunması doğrulanmalı; `top` ve `ps` için `procps-ng` gerekebilir |

## Senaryo

Bir sunucuda "takılı kalmış" bir süreç var ve sizden onu düzgünce durdurmanız isteniyor. Ardından bir sonraki labda kullanacağınız web sunucusu paketini kuracaksınız. İki işin ortak noktası: sistemde **neyin çalıştığını** ve **neyin kurulu olduğunu** bilmek.

Oluşturulacaklar: `~/surec-lab` dizini ve iki küçük betik; geçici arka plan süreçleri; `httpd` paketi ve bağımlılıkları. Temizlikte hepsi kaldırılır.

## Adımlar

### Adım 1 — Süreçleri listeleyin

```bash
ps
ps -ef | head -n 5
ps -p 1 -o pid,ppid,user,comm
```

**Açıklama:**

- `ps` tek başına yalnızca bu terminalde başlattığınız süreçleri gösterir (en azından `bash` ve `ps`'in kendisi).
- `ps -ef` bütün süreçleri gösterir: `UID` (sahip), `PID`, `PPID` (üst süreç), `STIME` (başlangıç), `CMD` (komut).
- `ps -p 1 -o ...` yalnızca PID 1'i, istediğiniz sütunlarla gösterir. RHEL'de PID 1 `systemd`'dir.

**Örnek çıktı (son komut):**

```text
    PID    PPID USER     COMMAND
      1       0 root     systemd
```

Bir süreci adıyla bulun:

```bash
pgrep -a sshd
ps -ef | grep sshd
```

**Açıklama:** `pgrep -a AD` adı eşleşen süreçlerin PID'sini ve tam komutunu yazar. `ps -ef | grep` de aynı işi yapar ama sonuçta `grep sshd` satırının **kendisi** de görünür; bu yanıltıcı olabilir. `pgrep` bu sorunu yaşamaz.

> **Not:** `linux-lab` container'ında `sshd` çalışmıyor olabilir; çıktı boşsa `pgrep -a bash` deneyin.

### Adım 2 — Kaynak kullanımı: `ps --sort` ve `top`

```bash
ps aux --sort=-%mem | head -n 4
ps aux --sort=-%cpu | head -n 4
```

**Açıklama:** `ps aux` (tiresiz BSD tarzı seçenekler) `%CPU`, `%MEM`, `RSS` (kullanılan fiziksel bellek, KB) ve `STAT` (durum) sütunlarını da gösterir. `--sort=-%mem` belleğe göre büyükten küçüğe sıralar (`-` azalan demektir). `head -n 4` başlık + ilk 3 süreç.

Canlı görünüm:

```bash
top
```

`top` açıkken: `M` belleğe göre, `P` CPU'ya göre sıralar; `1` her CPU'yu ayrı gösterir; `q` çıkar. Üst satırlardaki `load average` (sistem yükü) ve `MiB Mem` (bellek) değerlerine bakın.

### Adım 3 — Arka plan süreci ve iş denetimi

```bash
mkdir -p ~/surec-lab
cd ~/surec-lab
sleep 600 &
echo "son arka plan surecinin PID'si: $!"
jobs
```

**Açıklama:** `sleep 600` 600 saniye hiçbir şey yapmadan bekler. Sondaki `&` onu arka planda başlatır; shell hemen size döner. `$!` en son arka planda başlatılan sürecin PID'sidir. `jobs` bu shell'in işlerini (iş numarası `[1]` ile) listeler.

**Örnek çıktı:**

```text
[1] 6021
son arka plan surecinin PID'si: 6021
[1]+  Running                 sleep 600 &
```

İşi ön plana alın, duraklatın ve tekrar arka plana gönderin:

```bash
fg %1
```

Şimdi `sleep` ön planda; shell meşgul. **`Ctrl+Z`** tuşlarına basın: iş duraklar (`Stopped`). Sonra:

```bash
jobs
bg %1
jobs
```

**Açıklama:** `fg %1` 1 numaralı işi ön plana getirir. `Ctrl+Z` ön plandaki işi duraklatır (`SIGTSTP` sinyali). `bg %1` duraklatılmış işi arka planda **devam ettirir**.

**Örnek çıktı:**

```text
[1]+  Stopped                 sleep 600
[1]+ sleep 600 &
[1]+  Running                 sleep 600 &
```

### Adım 4 — `SIGTERM` ile sonlandırma

```bash
pgrep -a sleep
kill %1
sleep 1
pgrep -a sleep || echo "sleep sureci kalmadi"
```

**Açıklama:** `kill %1` 1 numaralı işe (iş numarasıyla) varsayılan sinyal olan `SIGTERM`'i (15) gönderir. `kill PID` ile PID kullanarak da aynı şeyi yapabilirsiniz. `pgrep` eşleşme bulamazsa `1` çıkış koduyla biter; `||` bu durumda mesajı yazar.

**Örnek çıktı:**

```text
6021 sleep 600
[1]+  Terminated              sleep 600
sleep sureci kalmadi
```

Bütün sinyallerin listesini görün:

```bash
kill -l | head -n 4
```

### Adım 5 — Sinyali yakalayan ve yok sayan süreçler

Bir uygulama `SIGTERM` aldığında ne yapacağına kendisi karar verir. İki betikle bunu görün. Birincisi sinyali yakalar ve düzgünce kapanır:

```bash
cat > kibar.sh <<'EOF'
#!/bin/bash
# Exits cleanly when it receives SIGTERM.
trap 'echo "SIGTERM alindi, temizlik yapilip cikiliyor"; exit 0' TERM
echo "kibar.sh basladi, PID $$"
while true; do sleep 1; done
EOF
```

İkincisi sinyali yok sayar:

```bash
cat > inatci.sh <<'EOF'
#!/bin/bash
# Ignores SIGTERM; only SIGKILL can stop it.
trap '' TERM
echo "inatci.sh basladi, PID $$"
while true; do sleep 1; done
EOF
chmod u+x kibar.sh inatci.sh
```

**Açıklama:** `trap 'KOMUTLAR' TERM` bu betik `SIGTERM` aldığında çalışacak komutları tanımlar. `trap '' TERM` (boş komut) sinyali yok sayar. `$$` betiğin kendi PID'sidir. `while true; do sleep 1; done` sonsuza kadar bekleyen bir döngüdür.

Kibar betiği başlatın ve sonlandırın:

```bash
./kibar.sh > kibar.log 2>&1 &
KIBAR_PID=$!
sleep 1
kill "$KIBAR_PID"
wait "$KIBAR_PID"
echo "kibar.sh cikis kodu: $?"
cat kibar.log
```

**Açıklama:** `> kibar.log 2>&1` betiğin hem çıktısını hem hatalarını dosyaya yazar. PID'yi bir değişkende saklıyoruz. `kill` `SIGTERM` gönderir; `wait PID` süreç bitene kadar bekler ve onun çıkış kodunu `$?`'e koyar. Betik döngüdeki `sleep 1` bitince sinyali işler; bu bir saniye kadar sürebilir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; PID sizde farklı):**

```text
[1]+  Done                    ./kibar.sh > kibar.log 2>&1
kibar.sh cikis kodu: 0
kibar.sh basladi, PID 3741
SIGTERM alindi, temizlik yapilip cikiliyor
```

İlk satırı etkileşimli shell yazar: `wait` bittiğinde iş listesinden çıkan işi `Done` olarak bildirir.

İnatçı betiği başlatın ve aynı şeyi deneyin:

```bash
./inatci.sh > inatci.log 2>&1 &
INATCI_PID=$!
sleep 1
kill "$INATCI_PID"
sleep 2
pgrep -af inatci.sh
```

**Örnek çıktı:**

```text
6140 /bin/bash ./inatci.sh
```

Süreç `SIGTERM`'e rağmen yaşıyor. Şimdi son çareyi kullanın:

```bash
kill -9 "$INATCI_PID"
wait "$INATCI_PID"
echo "inatci.sh cikis kodu: $?"
pgrep -af inatci.sh || echo "inatci.sh sonlandi"
```

**Örnek çıktı:**

```text
[1]+  Killed                  ./inatci.sh > inatci.log 2>&1
inatci.sh cikis kodu: 137
inatci.sh sonlandi
```

**Açıklama:** İş numarası `[1]`'dir, çünkü `wait` `kibar.sh`'ı bitirip iş listesinden kaldırmıştı; listede başka iş kalmadığı için `inatci.sh` yine 1 numarayı aldı. `kill -9` `SIGKILL` gönderir; bu sinyal yakalanamaz ve yok sayılamaz, çekirdek süreci hemen sonlandırır. Sinyalle öldürülen bir sürecin çıkış kodu **128 + sinyal numarasıdır**: `128 + 9 = 137`. OpenShift'te bir container'ın "exit code 137" ile bittiğini gördüğünüzde (örneğin bellek sınırını aştığı için öldürüldüğünde) bu hesabı hatırlayın.

> **Dikkat:** Gerçek uygulamalarda `kill -9` son çaredir: süreç açık dosyalarını kapatamaz, yarım kalan işini kaydedemez. Önce `SIGTERM` gönderin ve bekleyin. Kubernetes da Pod'u silerken önce `SIGTERM`, bekleme süresi dolunca `SIGKILL` gönderir.

### Adım 6 — Paket arama ve bilgi

Web sunucusu `httpd`'nin kurulu olup olmadığına bakın, sonra depolarda arayın:

```bash
rpm -q httpd
echo "rpm cikis kodu: $?"
sudo dnf search httpd | head -n 10
sudo dnf info httpd
```

**Açıklama:**

- `rpm -q PAKET` yalnızca **bu makinedeki** kurulu paket veritabanına bakar; kurulu değilse "package httpd is not installed" der ve `1` ile biter.
- `dnf search` depolarda ad ve özet içinde arar.
- `dnf info` paketin sürümünü, deposunu, boyutunu ve açıklamasını gösterir. `Repository` alanı kurulu değilse paketin geldiği AppStream deposunun kimliğini (kayıtlı sistemde `rhel-10-...-appstream-rpms` gibi; GCP PAYG'de `rhui-rhel-10-for-x86_64-appstream-rhui-rpms`), kuruluysa `@System` yazar. GCP'de kaynak depoları da etkin olduğu için `dnf info httpd` iki kayıt gösterir: `Architecture : src` (kaynak paket) ve `Architecture : x86_64` (kurulacak paket).
- `sudo` yalnızca GCP PAYG (RHUI) image'ında gereklidir (yukarıdaki Uyarı); kayıtlı sistemlerde bu iki komut normal kullanıcıyla da çalışır.

**Örnek çıktı (`rpm -q`):**

```text
package httpd is not installed
rpm cikis kodu: 1
```

### Adım 7 — Paketi kurun

```bash
sudo dnf install httpd
```

`dnf` kurulacak paketlerin listesini ve toplam indirme boyutunu gösterip onay ister. Listeyi okuyun: `httpd`'nin yanında `httpd-core`, `apr`, `apr-util`, `httpd-filesystem`, `httpd-tools` gibi **bağımlılıklar** da kurulacaktır (adlar ve sayılar sürüme göre değişir; RHEL 10.3'te toplam 12 paket). `y` yazıp `Enter`'a basın.

**Açıklama:** `dnf` paketi indirir, dijital imzasını doğrular, bağımlılıklarını çözer ve hepsini birlikte kurar. `-y` seçeneği onay sormadan kurar; ilk seferde listeyi görmek için kullanmadık.

**Gerçek çıktı (RHEL 10.3, GCP PAYG VM, 2026-12-07; kısaltılmış, sürümler zamanla değişir):**

```text
Dependencies resolved.
===================================================================================================
 Package              Arch    Version            Repository                                    Size
===================================================================================================
Installing:
 httpd                x86_64  2.4.63-13.el10_2.8 rhui-rhel-10-for-x86_64-appstream-rhui-rpms   58 k
Installing dependencies:
 apr                  x86_64  1.7.5-3.el10       rhui-rhel-10-for-x86_64-appstream-rhui-rpms  127 k
 apr-util             x86_64  1.6.3-23.el10_2.1  rhui-rhel-10-for-x86_64-appstream-rhui-rpms  104 k
 apr-util-lmdb        x86_64  1.6.3-23.el10_2.1  rhui-rhel-10-for-x86_64-appstream-rhui-rpms   19 k
 httpd-core           x86_64  2.4.63-13.el10_2.8 rhui-rhel-10-for-x86_64-appstream-rhui-rpms  1.5 M
 httpd-filesystem     noarch  2.4.63-13.el10_2.8 rhui-rhel-10-for-x86_64-appstream-rhui-rpms   21 k
 httpd-tools          x86_64  2.4.63-13.el10_2.8 rhui-rhel-10-for-x86_64-appstream-rhui-rpms   91 k
 mailcap              noarch  2.1.54-8.el10      rhui-rhel-10-for-x86_64-baseos-rhui-rpms      37 k
 redhat-logos-httpd   noarch  100.3-2.el10       rhui-rhel-10-for-x86_64-appstream-rhui-rpms   22 k
Installing weak dependencies:
 apr-util-openssl     x86_64  1.6.3-23.el10_2.1  rhui-rhel-10-for-x86_64-appstream-rhui-rpms   21 k
 mod_http2            x86_64  2.0.29-5.el10_3.1  rhui-rhel-10-for-x86_64-appstream-rhui-rpms  171 k
 mod_lua              x86_64  2.4.63-13.el10_2.8 rhui-rhel-10-for-x86_64-appstream-rhui-rpms   67 k

Transaction Summary
===================================================================================================
Install  12 Packages

Total download size: 2.2 M
Installed size: 6.1 M
Is this ok [y/N]: y
...
Complete!
```

Kayıtlı (BYOS / yerel) sistemde `Repository` sütununda `rhel-10-for-x86_64-appstream-rpms` gibi adlar görünür. "Weak dependencies" (zayıf bağımlılıklar) önerilen ama zorunlu olmayan paketlerdir.

### Adım 8 — Kurulu paketi inceleyin

```bash
rpm -q httpd
rpm -qi httpd | head -n 8
rpm -ql httpd | head -n 10
rpm -qc httpd-core
rpm -qf /usr/sbin/httpd
dnf history | head -n 5
```

**Açıklama:**

- `rpm -qi` (info) paket bilgisi; `rpm -ql` (list) paketin kurduğu dosyalar.
- `rpm -qc` (configfiles) yalnızca yapılandırma dosyalarını listeler. RHEL 10'da ana `httpd.conf` dosyası `httpd-core` alt paketindedir (RHEL 10.3'te doğrulandı: `rpm -qf /etc/httpd/conf/httpd.conf` → `httpd-core-...`); `rpm -qc httpd` yalnızca iki modül dosyası (`00-brotli.conf`, `00-systemd.conf`) gösterir. `rpm -qf /usr/sbin/httpd` de `httpd-core` yanıtını verir.
- `rpm -qf DOSYA` (file) bir dosyanın hangi pakete ait olduğunu söyler.
- `dnf history` `dnf` işlemlerinin geçmişini numaralarıyla gösterir; en üstte az önceki kurulum vardır.

Bir dosyanın hangi **depodaki** pakette olduğunu (kurulu olmasa bile) bulmak için:

```bash
sudo dnf provides /usr/bin/tree
```

**Açıklama:** `dnf provides` depolarda arar (GCP PAYG'de `sudo` gerekir; Ön Koşullar'daki Uyarı). Yanıt `tree-...el10.x86_64 : File system tree viewer`, depo BaseOS'tur. RHEL 10'da dosya listeleri meta verisi varsayılan olarak indirilmez; bu komut gerektiğinde onu otomatik indirir, bu yüzden ilk çalıştırmada biraz bekleyebilirsiniz.

## Doğrulama

```bash
pgrep -af 'sleep 600|kibar.sh|inatci.sh' || echo "lab surecleri kalmadi"
rpm -q httpd
cat ~/surec-lab/kibar.log
```

Beklenen:

| Kontrol | Beklenen |
|---|---|
| `pgrep` | `lab surecleri kalmadi` (hiçbir lab süreci yaşamıyor) |
| `rpm -q httpd` | `httpd-2.4.…el10….x86_64` biçiminde bir sürüm (mimari sizde `aarch64` olabilir) |
| `kibar.log` | "SIGTERM alindi" satırı |
| Adım 5 | `kibar.sh` çıkış kodu `0`, `inatci.sh` çıkış kodu `137` |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `fg: no current job` / `%1: no such job` | İş başka bir terminalde başlatıldı veya bitti | `jobs` ile kontrol edin; PID ile `kill PID` kullanın |
| `kill: (PID) - No such process` | Süreç zaten bitmiş | `pgrep` ile kontrol edin |
| `kill: (PID) - Operation not permitted` | Başka kullanıcının süreci | Kendi süreçlerinizle çalışın; gerekirse `sudo kill` (dikkatle) |
| `ps -ef \| grep` sonucunda `grep` satırı görünüyor | `grep` kendisini de buluyor | `pgrep -a AD` kullanın |
| `This system is not registered with an entitlement server` / depo hatası (BYOS, yerel VM, fiziksel makine) | RHEL abonelik kaydı yok | `sudo subscription-manager status`; `subscription-manager` ile kayıt (GCP BYOS için ENV-01 kılavuzu, Faz D.3) |
| `Curl error (58): Problem with the local SSL certificate ... content.crt ... Permission denied` (GCP PAYG) | `dnf search/info/provides` normal kullanıcıyla çalıştırıldı; RHUI sertifikasını yalnızca root okuyabilir | Komutu `sudo` ile çalıştırın |
| Depo hatası (GCP PAYG image'ı) | RHUI depolarına ulaşılamıyor; kayıt eksikliği değildir | `dnf repolist`, `rpm -qa \| grep -i rhui`; VM'i `subscription-manager` ile **kaydetmeyin**, eğitmene bildirin |
| `Error: Unable to find a match: httpd` | Depolar etkin değil veya container depolarında paket yok | `dnf repolist`; container'da durumu eğitmene bildirin (doğrulanmalı) |
| `Error: This command has to be run with superuser privileges` | `sudo` olmadan `dnf install` | `sudo dnf install ...` |
| `top`'tan çıkamıyorum | — | `q` |
| Betik `Ctrl+Z` sonrası "Stopped" kaldı | Duraklatılmış iş | `bg` ile sürdürün ya da `kill %N` ile sonlandırın |

## Temizlik

Arka planda kalmış lab süreçleri varsa sonlandırın ve çalışma dizinini silin:

```bash
pkill -f 'sleep 600' ; pkill -f kibar.sh ; pkill -9 -f inatci.sh
cd ~
rm -rf ~/surec-lab
```

**Açıklama:** `pkill -f KALIP` tam komut satırında kalıp geçen süreçlere sinyal gönderir (çalışan süreç yoksa bir şey yapmaz). `inatci.sh` yalnızca `SIGKILL` ile durduğu için `-9`.

> **Not — `httpd` paketi:** Bir sonraki lab (`LAB-01-05`) `httpd`'yi kullanır. **LAB-01-05'e hemen geçecekseniz** paketi kaldırmayın; LAB-01-05'in temizliği kaldıracak. Ara veriyorsanız ya da LAB-01-05'i yapmayacaksanız şimdi kaldırın:

```bash
sudo dnf remove httpd
```

**Açıklama:** `dnf remove` paketi ve onunla birlikte yalnızca onun için kurulmuş, artık başka bir pakete gerekmeyen bağımlılıkları kaldırır (RHEL'de `clean_requirements_on_remove` varsayılan olarak açıktır). Listeyi okuyup `y` ile onaylayın.

**Temizliği doğrulama:**

```bash
ls -d ~/surec-lab
pgrep -af 'sleep 600|kibar.sh|inatci.sh' || echo "lab surecleri kalmadi"
rpm -q httpd
```

Beklenen: `ls` "No such file or directory"; `lab surecleri kalmadi`; `httpd`'yi kaldırdıysanız `package httpd is not installed` (LAB-01-05'e geçiyorsanız sürüm görünmesi normaldir).

## Challenge

1. Arka planda üç ayrı `sleep 900` süreci başlatın. Üçünü **tek bir komutla** sonlandırın ve hiçbirinin kalmadığını kanıtlayın.
2. `ss` komutu hangi pakete ait? Bu paket başka hangi tanıdık komutu (bu modülde kullandığınız) içeriyor?
3. `dnf history` çıktısında `httpd` kurulumunun işlem numarasını bulun. O işlemde kurulan bütün paketleri listeleyin.

**İpucu 1:** Adım 1'de süreçleri adla bulan bir komut kullandınız; onun sinyal gönderen kardeşi var.
**İpucu 2:** Önce komutun tam yolunu bulun (`command -v`), sonra Adım 8'deki dosyadan pakete giden `rpm` sorgusunu kullanın. Paketin dosya listesinde `bin` geçen satırlara bakın.
**İpucu 3:** `dnf history info NUMARA`.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~5 dk, Adım 3–5 (süreçler, sinyaller) ~12 dk, Adım 6–8 (paketler) ~10 dk. Paket indirme yavaşsa Adım 7'yi derse başlamadan önce herkese başlatın veya Adım 6–8'i süreç adımlarından önce yapın.
- **Vurgu:** Adım 5 bu labın kalbidir; `137 = 128 + 9` hesabını tahtaya yazın ve M08'deki `OOMKilled` / `exit code 137` ile bağlayın. Kubernetes'in `SIGTERM` → bekleme → `SIGKILL` sırasını burada bir kez söyleyin.
- **Takılma noktaları:** `fg` sonrası terminalin "donduğunu" sanma (`Ctrl+Z` hatırlatın); `kill %1` ile `kill 1` karıştırma — **`sudo kill 1` PID 1'e (`systemd`) sinyal gönderir; asla denemeyin.** Here-document'ta son `EOF` satırının başında boşluk bırakma.
- **Sınıf ağı:** 20 kişi aynı anda `httpd` indirirse indirme (kayıtlı sistemlerde Red Hat CDN, GCP PAYG'de RHUI) yavaşlayabilir; zayıf ağda Adım 7'yi ders öncesi ödev yapın.
- **Abonelik:** GCP PAYG image'ında (`rhel-cloud/rhel-10`) depolar RHUI'den gelir; öğrencilere bu VM'i **kaydettirmeyin**. BYOS image, yerel VM veya fiziksel makinede kayıt yapılmamışsa Adım 6–8 çalışmaz. Her iki durumda da ders öncesi kontrol listesine `sudo dnf repolist` ekleyin (`instructor/notes.md`).
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-07) |
| Tarih | 2026-12-07 |
| Ortam | RHEL 10.3 GCP PAYG VM (prova); sahibin çalıştırması bekleniyor |
| Ürün sürümleri | RHEL 10.3; DNF 4.20.0; `httpd-2.4.63-13.el10_2.8` |
| Kanıt | `evidence/LAB-01-04.md` (VM provası) |
| Açık engeller | `httpd` bağımlılık listesi, `httpd.conf`'un `httpd-core`'da olması ve GCP RHUI depo kimlikleri provada doğrulandı. BYOS/yerel VM yolu denenmedi; `linux-lab` depolarında `httpd` — doğrulanmalı |

## Kaynaklar

- `ps(1)`, `pgrep(1)`/`pkill(1)`, `top(1)`, `kill(1)`, `signal(7)`: lab makinesinde `man KOMUT`; çevrimiçi <https://man7.org/linux/man-pages/man7/signal.7.html> (2026-12-07)
- `bash(1)` — iş denetimi (`jobs`, `fg`, `bg`), `trap`, `wait`, sinyalle sonlanan sürecin çıkış kodu (128 + N): <https://man7.org/linux/man-pages/man1/bash.1.html> (2026-12-07)
- RHEL 10, "Managing software with the DNF tool": <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html-single/managing_software_with_the_dnf_tool/index> (2026-12-07; otomatik erişim 403, arama özetinden doğrulandı)
- RHEL 10, "Considerations in adopting RHEL 10" — yazılım yönetimi (filelists meta verisi): <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/considerations_in_adopting_rhel_10/software-management> (2026-12-07)
- `rpm(8)`, `dnf(8)`, `dnf.conf(5)`: lab makinesinde `man KOMUT`
- Kubernetes, Pod sonlandırma (`SIGTERM`, bekleme süresi, `SIGKILL`): <https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/#pod-termination> (2026-12-07)
