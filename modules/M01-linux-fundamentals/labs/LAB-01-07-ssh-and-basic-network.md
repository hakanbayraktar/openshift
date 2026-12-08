# LAB-01-07 — SSH ile Uzak Bağlantı ve Temel Ağ Komutları

Bu labda lab makinenizin ağ bilgilerini okur, bir SSH anahtar çifti üretir, ikinci bir kullanıcıya anahtarla parolasız bağlanır ve `scp` ile dosya aktarırsınız.

| | |
|---|---|
| **Modül** | M01 — Linux Temelleri |
| **Seviye** | Seviye 0 |
| **Süre** | ~25 dk |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol; çalışan `sshd` gerekir) · `linux-lab` container'ı **desteklenmez** (doğrulanmadı) |
| **Gerekli yetki** | `sudo` yetkili normal kullanıcı (hedef kullanıcıyı oluşturmak ve anahtarını yerleştirmek için) |
| **Öğrenci başına ortam** | Kendi lab makinesi. Paylaşımlı makinede yapılmaz (kullanıcı oluşturur). |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-07) |

## Amaç

Bu lab sonunda:

- `hostname`, `ip`, `ping`, `ss`, `curl` ile makinenin ağ durumunu **okuyabileceksiniz**.
- `ssh-keygen` ile bir anahtar çifti **üretebilecek**, hangi dosyanın nerede durması gerektiğini **açıklayabileceksiniz**.
- Genel anahtarı hedef kullanıcının `authorized_keys` dosyasına doğru izinlerle **yerleştirebilecek** ve parolasız SSH girişini **doğrulayabileceksiniz**.
- `scp` ile dosya **aktarabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** 20 dk · **Temizlik:** 3 dk + challenge (isteğe bağlı) 10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-01-02` (izinler), `LAB-01-03` (kullanıcılar) ve `LAB-01-05` (`systemctl`) tamamlandı; ders notunun 5.11 ve 5.12 bölümlerini okudunuz.
- [ ] Ön kontrol:

```bash
systemctl is-active sshd
command -v ssh ssh-keygen scp
getent passwd uzak1 || echo "uzak1 yok, devam edebilirsiniz"
ls -d ~/ssh-lab 2>/dev/null || echo "ssh-lab yok, devam edebilirsiniz"
```

Beklenen: `active`; üç komutun yolu; iki "devam edebilirsiniz" satırı.

`sshd` `active` değilse (yerel VM'lerde veya WSL2'de olabilir):

```bash
sudo dnf install -y openssh-server
sudo systemctl enable --now sshd
```

> **Not:** GCP VM'inize zaten SSH ile bağlandığınız için `sshd` orada çalışır. Bu labda `sshd`'nin yapılandırmasını (`/etc/ssh/sshd_config`) **değiştirmeyeceğiz**; bulut VM'lerinde yanlış bir ayar sizi makineden kilitleyebilir.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 lab makinesi (GCP VM, yerel VM) | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, 2026-12-07) | Yok. Lab tek makinede çalışır (`localhost`'a bağlanılır). |
| RHEL 9, AlmaLinux, Rocky Linux, CentOS Stream | DOCUMENTED (beklenen uyum) | Yok |
| WSL2 (RHEL) | DOCUMENTED (koşullu) | `systemd` etkin olmalı ve `openssh-server` kurulmalı; doğrulanmalı |
| Ubuntu / Debian | DOCUMENTED (kısmen) | Servis adı `ssh`; `restorecon` yoktur (SELinux yerine AppArmor), o adımı atlayın; `useradd -m` gerekir |
| `linux-lab` container'ı | Desteklenmez | SSH sunucusu ve gerçek oturum doğrulanmadı; RHEL lab makinesi kullanın |

## Senaryo

Bir ekip arkadaşınız için yeni bir sunucu hesabı açtınız ve ona parola yerine anahtarla giriş vermek istiyorsunuz. Elinizde tek bir makine olduğu için "uzak sunucu" rolünü aynı makinedeki ikinci bir kullanıcı (`uzak1`) üstlenecek; bağlantı `localhost` üzerinden yapılacak. Ağ katmanı aynı makineye bağlanmakla başka bir makineye bağlanmak arasında fark gözetmez: `ssh`, `sshd`'ye TCP port 22 üzerinden bağlanır ve aynı kimlik doğrulama adımlarını uygular.

```mermaid
sequenceDiagram
    participant S as Siz (ssh istemcisi)<br/>~/ssh-lab/lab_anahtar (özel)
    participant D as sshd (port 22)
    participant U as uzak1<br/>~/.ssh/authorized_keys (genel)
    S->>D: Bağlan: uzak1@localhost
    D-->>S: Host anahtarı (parmak izi) → known_hosts
    S->>D: "Bu genel anahtarın özeli bende"
    D->>U: authorized_keys içinde var mı? İzinler doğru mu?
    D-->>S: Kanıtla (imza iste)
    S->>D: Özel anahtarla imza (özel anahtar ağdan geçmez)
    D-->>S: Giriş kabul edildi → uzak1 shell'i
```

Oluşturulacaklar: `uzak1` kullanıcısı ve ev dizini; `~/ssh-lab` dizini (anahtar çifti, `known_hosts`, `config`, aktarılacak dosya). Kendi `~/.ssh` dizininize **dokunulmaz**. Temizlikte hepsi kaldırılır.

## Adımlar

### Adım 1 — Ağ bilgilerini okuyun

```bash
hostname
hostnamectl
ip -br addr
ip route
```

**Açıklama:**

- `hostname` makinenin adını, `hostnamectl` ad ile birlikte işletim sistemi, çekirdek ve sanallaştırma bilgisini gösterir.
- `ip -br addr` (brief) her ağ arayüzünü tek satırda gösterir: ad, durum (`UP`/`DOWN`), IP adresleri. `lo` (loopback) makinenin kendisidir ve adresi `127.0.0.1`'dir.
- `ip route` yönlendirme tablosunu gösterir; `default via ...` satırı, makinenin kendi ağı dışındaki her yere giderken kullandığı **varsayılan ağ geçididir**.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; son iki komut, adresler maskelendi):**

```text
lo               UNKNOWN        127.0.0.1/8 ::1/128
ens4             UP             10.0.0.10/32 fe80::.../64
default via 10.0.0.1 dev ens4 proto dhcp src 10.0.0.10 metric 100
10.0.0.1 dev ens4 proto dhcp scope link src 10.0.0.10 metric 100
```

Arayüz adı (`eth0`, `ens4`, `enp0s3` …) ve adresler ortamınıza göre değişir; GCP VM'lerinde arayüz `ens4`'tür ve adres `/32` maskesiyle gelir. `hostnamectl` GCP'de `Virtualization: google` ve `Hardware Model: Google Compute Engine` satırlarını gösterir. Bu değerlerin ne anlama geldiğini M02'de ayrıntılı göreceksiniz.

> **Dikkat:** IP adresleri ve makine adı kurumsal ortamlarda hassas bilgi olabilir. Bu çıktıları paylaşırken veya `evidence/` altına koyarken maskeleyin.

### Adım 2 — Erişimi test edin

```bash
ping -c 3 127.0.0.1
ping -c 3 redhat.com
curl -sI https://www.redhat.com | head -n 1
```

**Açıklama:** `ping -c 3` hedefe 3 ICMP paketi gönderir ve yanıt sürelerini yazar; özet satırında `0% packet loss` iyi haberdir. `curl -sI` bir web adresinin yalnızca HTTP başlıklarını getirir (`-I`); ilk satır durum kodudur.

**Örnek çıktı (son komut):**

```text
HTTP/2 301
```

`301` (Moved Permanently) "bu sayfa kalıcı olarak başka bir adrese taşındı" demektir; site sizi başka bir adrese yönlendiriyor. Bu bir hata değildir: sunucuya ulaştınız ve yanıt aldınız. 2026-12-07 tarihinde `www.redhat.com` bu yanıtı veriyordu; site yapılandırması değişirse sizde `200` gibi başka bir kod görünebilir. Yönlendirmeyi izleyip son sayfanın kodunu görmek isterseniz `-L` seçeneğini ekleyin: `curl -sIL https://www.redhat.com`.

> **Not:** Bazı ağlar, bulut ortamları ve sunucular ICMP'yi engeller. 2026-12-07'deki GCP VM provasında `ping -c 3 redhat.com` adresi çözdü ama `100% packet loss` verdi; aynı VM'den `ping -c 3 google.com` yanıt aldı. Yani yanıt vermeyen `redhat.com`'un kendisiydi, VM'in bağlantısı değil. `ping redhat.com` yanıt vermiyor ama `curl` `200` veya `301` gibi bir kod döndürüyorsa internet erişiminiz vardır.

### Adım 3 — `sshd`'yi ve 22 numaralı portu görün

```bash
systemctl status sshd --no-pager | head -n 5
sudo ss -tlnp | grep -E ':22\s'
```

**Açıklama:** `ss -tlnp`: `-t` TCP, `-l` yalnızca dinleyen soketler, `-n` port numaralarını sayı olarak göster, `-p` portu açan süreç (root yetkisi ister). `0.0.0.0:22` bütün IPv4 adreslerinde, `[::]:22` bütün IPv6 adreslerinde dinleme demektir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; ikinci komut, PID sizde farklı):**

```text
LISTEN 0      128          0.0.0.0:22        0.0.0.0:*    users:(("sshd",pid=2307,fd=7))
LISTEN 0      128             [::]:22           [::]:*    users:(("sshd",pid=2307,fd=8))
```

### Adım 4 — Hedef kullanıcıyı oluşturun

```bash
sudo useradd uzak1
id uzak1
sudo grep '^uzak1:' /etc/shadow | cut -d ':' -f 1,2
```

**Açıklama:** `uzak1` için **parola belirlemiyoruz**: parola alanındaki `!!` veya `!` hesabın parolayla girişe kapalı olduğunu gösterir. Bu kullanıcıya yalnızca anahtarla girilebilecek.

### Adım 5 — Anahtar çiftini üretin

Anahtarları kendi `~/.ssh` dizininize değil, labın kendi dizinine üreteceğiz; böylece mevcut anahtarlarınız (ve GCP'nin yönettiği dosyalar) etkilenmez.

```bash
mkdir -p ~/ssh-lab
chmod 700 ~/ssh-lab
ssh-keygen -t ed25519 -f ~/ssh-lab/lab_anahtar -N '' -C 'm01-lab-anahtari'
ls -l ~/ssh-lab
cat ~/ssh-lab/lab_anahtar.pub
```

**Açıklama:**

- `-t ed25519` anahtar türü: günümüzde önerilen, kısa ve güçlü bir tür.
- `-f DOSYA` özel anahtarın yolu; genel anahtar aynı ada `.pub` eklenerek yazılır.
- `-N ''` parola (passphrase) **boş**. Bu yalnızca bu lab içindir; gerçek kullanımda bir parola belirleyin.
- `-C 'metin'` genel anahtarın sonuna eklenen açıklama; kimin anahtarı olduğunu tanımak için.

**Örnek çıktı:**

```text
Generating public/private ed25519 key pair.
Your identification has been saved in /home/ogrenci/ssh-lab/lab_anahtar
Your public key has been saved in /home/ogrenci/ssh-lab/lab_anahtar.pub
The key fingerprint is:
SHA256:... m01-lab-anahtari
...
-rw-------. 1 ogrenci ogrenci 411 Dec  7 13:01 lab_anahtar
-rw-r--r--. 1 ogrenci ogrenci  98 Dec  7 13:01 lab_anahtar.pub
ssh-ed25519 AAAAC3Nza... m01-lab-anahtari
```

İzinlere dikkat: özel anahtar `600` (yalnızca siz), genel anahtar `644` (herkes okuyabilir). Ekrana yalnızca **genel** anahtarı yazdırdık.

> **Uyarı:** `lab_anahtar` (uzantısız dosya) özel anahtarınızdır. İçeriğini ekrana basmayın, kopyalayıp bir yere yapıştırmayın, ekran görüntüsünde göstermeyin ve hiçbir Git reposuna eklemeyin. Bu anahtar labın sonunda silinecek.

### Adım 6 — Genel anahtarı hedef kullanıcıya yerleştirin

Normalde bu iş `ssh-copy-id uzak1@SUNUCU` ile yapılır; ancak o komut hedef kullanıcıya bir kez **parolayla** girebilmeyi gerektirir. `uzak1`'in parolası yok, siz de bu makinenin yöneticisisiniz; bu yüzden anahtarı elle yerleştireceksiniz. Bu, `ssh-copy-id`'nin arka planda yaptığı işi görmenizi de sağlar.

```bash
sudo mkdir -p /home/uzak1/.ssh
sudo cp ~/ssh-lab/lab_anahtar.pub /home/uzak1/.ssh/authorized_keys
sudo chown -R uzak1:uzak1 /home/uzak1/.ssh
sudo chmod 700 /home/uzak1/.ssh
sudo chmod 600 /home/uzak1/.ssh/authorized_keys
sudo restorecon -Rv /home/uzak1/.ssh
sudo ls -la /home/uzak1/.ssh
```

**Açıklama:**

- Dizini ve dosyayı root oluşturduğu için sahibi root olurdu; `chown -R` sahipliği `uzak1`'e verir.
- `sshd`, `~/.ssh` dizini ve `authorized_keys` dosyası başkaları tarafından yazılabiliyorsa anahtarı **reddeder** (güvenlik için). Bu yüzden `700` ve `600`.
- `restorecon` dosyaların SELinux etiketlerini varsayılana getirir; `sshd` yalnızca doğru etiketli `authorized_keys` dosyasını okuyabilir. Dosyalar başka yerden **taşındığında** (`mv`) etiket yanlış kalabilir. SELinux'un ayrıntısı M11'de; burada yalnızca "dosyaları yerleştirdikten sonra etiketleri düzelt" alışkanlığını kazanın. Etiketler zaten doğruysa komut bir şey yazmaz: RHEL 10.3 provasında `sudo mkdir` ve `sudo cp` ile oluşan dizin ve dosya zaten `ssh_home_t` etiketini almıştı (`sudo ls -Z /home/uzak1/.ssh`), `restorecon` hiçbir şey yazmadı.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; son komut):**

```text
total 4
drwx------. 2 uzak1 uzak1 29 Dec  7 20:47 .
drwx------. 3 uzak1 uzak1 74 Dec  7 20:47 ..
-rw-------. 1 uzak1 uzak1 98 Dec  7 20:47 authorized_keys
```

### Adım 7 — Anahtarla bağlanın

```bash
ssh -i ~/ssh-lab/lab_anahtar -o IdentitiesOnly=yes -o UserKnownHostsFile=~/ssh-lab/known_hosts uzak1@localhost
```

**Açıklama:**

- `-i DOSYA` kullanılacak özel anahtar.
- `-o IdentitiesOnly=yes` yalnızca `-i` ile verilen anahtarı dener; başka anahtarlarınız varsa sırayla denenip "Too many authentication failures" hatasına yol açmaz.
- `-o UserKnownHostsFile=...` sunucunun parmak izini kendi `~/.ssh/known_hosts` dosyanız yerine labın dizinine kaydeder.

İlk bağlantıda şuna benzer bir soru görürsünüz:

```text
The authenticity of host 'localhost (::1)' can't be established.
ED25519 key fingerprint is SHA256:....
This key is not known by any other names.
Are you sure you want to continue connecting (yes/no/[fingerprint])?
```

`yes` yazıp `Enter`'a basın; `Warning: Permanently added 'localhost' (ED25519) to the list of known hosts.` satırı gelir. **Parola sorulmadan** `uzak1` olarak oturum açılır (RHEL 10.3'te araya `1 device has a firmware upgrade available.` gibi bir oturum açılış bildirimi girebilir; görmezden gelin). Kontrol edin ve çıkın:

```bash
whoami
pwd
exit
```

Beklenen: `uzak1`, `/home/uzak1`; `exit` sonrası kendi kullanıcınıza dönersiniz.

> **Not:** Gerçek bir sunucuda bu parmak izini, sunucu yöneticisinden aldığınız değerle karşılaştırmalısınız. Burada `localhost`'a bağlandığınız için güvenle `yes` diyebilirsiniz.

### Adım 8 — Kısayol: SSH istemci yapılandırma dosyası

Uzun seçenekleri her seferinde yazmamak için bir istemci yapılandırma dosyası oluşturun:

```bash
cat > ~/ssh-lab/config <<'EOF'
Host lab-uzak
    HostName localhost
    User uzak1
    IdentityFile ~/ssh-lab/lab_anahtar
    IdentitiesOnly yes
    UserKnownHostsFile ~/ssh-lab/known_hosts
EOF
chmod 600 ~/ssh-lab/config
ssh -F ~/ssh-lab/config lab-uzak 'whoami; hostname'
```

**Açıklama:** `Host lab-uzak` bir takma ad tanımlar; altındaki satırlar o ada bağlanırken kullanılır. `ssh -F DOSYA` bu yapılandırma dosyasını kullanır. Komutun sonuna tırnak içinde bir komut yazarsanız `ssh` etkileşimli oturum açmadan o komutu uzakta çalıştırıp çıktısını getirir. Gerçek kullanımda bu ayarlar `~/.ssh/config` dosyasına yazılır ve `-F` gerekmez.

**Örnek çıktı:**

```text
uzak1
lab01
```

### Adım 9 — `scp` ile dosya aktarın

```bash
echo "scp ile aktarilan dosya - $(date +%F)" > ~/ssh-lab/aktar.txt
scp -F ~/ssh-lab/config ~/ssh-lab/aktar.txt lab-uzak:~/
ssh -F ~/ssh-lab/config lab-uzak 'ls -l ~/aktar.txt; cat ~/aktar.txt'
```

**Açıklama:** `scp KAYNAK HEDEF`; uzak taraf `KULLANICI@SUNUCU:YOL` veya burada olduğu gibi `TAKMA_AD:YOL` biçimindedir. `~/` hedef kullanıcının (`uzak1`) ev dizinidir. İki noktayı (`:`) unutursanız `scp` yerel bir kopya yapar. RHEL 9 ve sonrasında `scp` arka planda SFTP protokolünü kullanır; kullanımı aynıdır.

**Örnek çıktı:**

```text
aktar.txt                                     100%   38    45.2KB/s   00:00
-rw-r--r--. 1 uzak1 uzak1 38 Dec  7 13:08 /home/uzak1/aktar.txt
scp ile aktarilan dosya - 2026-12-07
```

Dosyanın sahibi `uzak1`'dir: dosyayı uzak tarafta `uzak1` olarak oturum açan `sshd` süreci yazdı.

### Adım 10 — Sunucu tarafındaki iz

```bash
sudo journalctl -u sshd --since "15 min ago" --no-pager | grep uzak1
```

**Açıklama:** `sshd` her başarılı ve başarısız girişi journal'a yazar. "Accepted publickey for uzak1" satırı, girişin anahtarla yapıldığını gösterir; satırın sonunda anahtarın türü ve parmak izi bulunur.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; kısaltılmış, makine adı `lab01`):**

```text
Dec 07 20:47:46 lab01 sshd-session[6246]: Accepted publickey for uzak1 from ::1 port 55160 ssh2: ED25519 SHA256:...
Dec 07 20:47:46 lab01 sshd-session[6246]: pam_unix(sshd:session): session opened for user uzak1(uid=1002) by uzak1(uid=0)
...
```

Süreç adı `sshd-session`'dır: OpenSSH 9.8 sürümünden itibaren her bağlantıyı ayrı bir `sshd-session` programı yönetir ve RHEL 10 OpenSSH 9.9p1 ile gelir. RHEL 9 gibi eski OpenSSH sürümlerinde aynı satırlarda `sshd` yazar.

## Doğrulama

```bash
ssh -F ~/ssh-lab/config -o BatchMode=yes lab-uzak whoami
sudo ss -tlnp | grep -E ':22\s'
sudo ls -l /home/uzak1/aktar.txt
sudo stat -c '%a %U %n' /home/uzak1/.ssh /home/uzak1/.ssh/authorized_keys
```

**Açıklama:** `-o BatchMode=yes` `ssh`'nin hiçbir şey sormamasını sağlar: anahtar çalışmıyorsa parola sormak yerine hata verip çıkar. Bu, girişin gerçekten parolasız olduğunun kanıtıdır.

Beklenen:

| Kontrol | Beklenen |
|---|---|
| `BatchMode` ile `whoami` | `uzak1` (parola sorulmadan) |
| `ss -tlnp` | `sshd` 22 numaralı portu dinliyor |
| `aktar.txt` | `/home/uzak1/aktar.txt` var, sahibi `uzak1` |
| İzinler | `.ssh` → `700 uzak1`, `authorized_keys` → `600 uzak1` |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `Permission denied (publickey,gssapi-keyex,gssapi-with-mic)` | Anahtar kabul edilmedi: yanlış dosya, yanlış izin/sahip veya SELinux etiketi | Adım 6'yı tekrarlayın (`chown`, `chmod 700/600`, `restorecon`); `ssh -v ...` ile ayrıntı; `sudo journalctl -u sshd -n 20` |
| `ssh` parola soruyor | Anahtar kabul edilmedi ve sunucu parola girişini deniyor | Yukarıdakiyle aynı; `uzak1`'in parolası yok, parola girmeye çalışmayın (`Ctrl+C`) |
| `Too many authentication failures` | `ssh` başka anahtarları da denedi | `-o IdentitiesOnly=yes` |
| `WARNING: UNPROTECTED PRIVATE KEY FILE!` | Özel anahtarın izni fazla açık | `chmod 600 ~/ssh-lab/lab_anahtar` |
| `Bad owner or permissions on .../config` | `~/.ssh/config` başkalarınca yazılabilir (bu denetim yalnızca `~/.ssh/config` için yapılır; RHEL 10.3'te `-F` ile verilen `~/ssh-lab/config` `666` iken bile kabul edildi) | `chmod 600 ~/.ssh/config`; lab dosyası için de `chmod 600` iyi alışkanlıktır |
| `ssh: connect to host localhost port 22: Connection refused` | `sshd` çalışmıyor | `sudo systemctl enable --now sshd` |
| `REMOTE HOST IDENTIFICATION HAS CHANGED!` | `known_hosts` içinde eski bir parmak izi | Lab için: `rm ~/ssh-lab/known_hosts`. Gerçek sunucuda önce nedenini araştırın. |
| `scp` dosyayı uzak yerine yerelde kopyaladı | Hedefte `:` unutuldu | `lab-uzak:~/` |
| `userdel: user uzak1 is currently used by process` | `uzak1` oturumu açık **veya** oturum yeni kapandı: SSH girişinde başlatılan `systemd --user` süreci çıkıştan sonra ~10 saniye daha yaşar (RHEL 10.3'te görüldü) | Oturumdan `exit`; 10–15 saniye bekleyip `userdel`'i tekrarlayın; gerekirse `sudo pkill -u uzak1` |

## Temizlik

> **Uyarı (yıkıcı işlem):** Aşağıdaki komutlar `uzak1` kullanıcısını ev dizini ile birlikte ve `~/ssh-lab` dizinini (lab anahtar çifti dahil) kalıcı olarak siler. Kendi `~/.ssh` dizininizi **silmeyin**; bu lab ona dokunmadı.

```bash
sudo userdel -r uzak1
ls -d ~/ssh-lab
rm -rf ~/ssh-lab
```

> **Not:** Son SSH bağlantısından hemen sonra çalıştırırsanız `userdel: user uzak1 is currently used by process ...` görebilirsiniz: `uzak1` için başlatılan `systemd --user` süreci oturum kapandıktan sonra birkaç saniye daha yaşar. 10–15 saniye bekleyip komutu tekrarlayın.

**Açıklama:** `userdel -r` kullanıcıyı, ev dizinini (içindeki `authorized_keys` ve `aktar.txt` dahil) ve özel grubunu siler; "mail spool not found" uyarısı zararsızdır. `rm -rf ~/ssh-lab` lab anahtarlarını, `known_hosts` ve `config` dosyasını siler.

**Temizliği doğrulama:**

```bash
getent passwd uzak1 || echo "uzak1 silindi"
ls -d /home/uzak1 ~/ssh-lab
```

Beklenen: `uzak1 silindi`; `ls` iki yol için "No such file or directory".

## Challenge

Temizlikten **önce** yapın.

1. `uzak1`'in `authorized_keys` dosyasını gruba yazılabilir yapın (`chmod 660`) ve `BatchMode` ile bağlanmayı deneyin. Ne oluyor? `sshd`'nin bunun nedenini nerede yazdığını bulun. Sonra izni düzeltip girişin yeniden çalıştığını kanıtlayın.
2. Ters yönde aktarın: `uzak1`'in ev dizininde bir dosya oluşturun (SSH ile uzaktan komut çalıştırarak) ve `scp` ile kendi `~/ssh-lab` dizininize çekin.
3. 22 numaralı portu dinleyen sürecin PID'sini ve bu sürecin üst sürecini (PPID) bulun. Üst süreç kim ve neden?

**İpucu 1:** Adım 10'daki journal komutu; "bad ownership or modes" ifadesini arayın.
**İpucu 2:** `ssh ... lab-uzak 'echo merhaba > ~/geri.txt'`, ardından `scp` komutunda kaynak ve hedefin yerini değiştirin.
**İpucu 3:** `ss -tlnp` çıktısındaki `pid=`; ardından LAB-01-04'teki `ps -o pid,ppid,comm -p PID`.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–3 (ağ, port) ~6 dk, Adım 4–7 (anahtar ve bağlantı) ~10 dk, Adım 8–10 ~7 dk.
- **Neden tek makine:** Öğrenci başına ikinci bir VM maliyet ve kurulum yükü getirir; `localhost` üzerinden bağlantı aynı kimlik doğrulama akışını öğretir. İki VM'i olan öğrenciler `HostName` satırına diğer makinenin IP adresini yazarak aynı labı yapabilir (ağ/güvenlik duvarı kuralları gerekebilir; bu M02 sonrası için iyi bir ek alıştırmadır).
- **Vurgu:** Hangi dosya nerede: özel anahtar **istemcide**, `authorized_keys` **sunucuda, hedef kullanıcının** ev dizininde. Quiz bunu sorar. Tahtaya ders notu 5.11'deki tabloyu çizin.
- **Güvenlik:** Öğrencilerin özel anahtar içeriğini sohbet kanalına yapıştırmamasını, ekran paylaşımında göstermemesini açıkça söyleyin. Gerçek kullanımda passphrase ve `ssh-agent` gerektiğini belirtin.
- **GCP uyarısı:** Öğrenciler kendi `~/.ssh/authorized_keys` dosyalarını düzenlememeli; GCP'nin misafir ajanı (guest agent) bu dosyayı yönetir ve yanlış düzenleme bağlantıyı koparabilir. Bu yüzden lab ayrı bir kullanıcı ve ayrı bir dizin kullanır. `sshd_config` değişikliği yaptırmayın.
- **Takılma noktaları:** `restorecon` adımının atlanması (çoğu zaman sorun çıkmaz, ama çıkarsa teşhisi zordur); `Permission denied (publickey)` karşısında `ssh -v` kullanmayı bilmeme; `exit` sonrası hangi kullanıcıda olduğunu karıştırma.
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-07) |
| Tarih | 2026-12-07 |
| Ortam | RHEL 10.3 GCP VM (prova); sahibin çalıştırması bekleniyor |
| Ürün sürümleri | RHEL 10.3; `openssh-server-9.9p1-34.el10_3` |
| Kanıt | `evidence/LAB-01-07.md` (VM provası) |
| Açık engeller | `sshd` journal metni ve `.ssh` SELinux etiketi (`ssh_home_t`, `restorecon` bir şey değiştirmedi) provada doğrulandı. WSL2'de `sshd` — doğrulanmalı |

## Kaynaklar

- `ssh(1)`, `ssh-keygen(1)`, `ssh_config(5)`, `sshd(8)` (`AUTHORIZED_KEYS FILE FORMAT`, `StrictModes`), `sshd_config(5)`, `scp(1)`, `ssh-copy-id(1)`: lab makinesinde `man KOMUT`; çevrimiçi <https://man.openbsd.org/ssh>, <https://man.openbsd.org/sshd> (2026-12-07)
- `ip(8)`, `ip-route(8)`, `ss(8)`, `ping(8)`, `hostnamectl(1)`, `curl(1)`: lab makinesinde `man KOMUT`; çevrimiçi <https://man7.org/linux/man-pages/man8/ss.8.html> (2026-12-07)
- `restorecon(8)`: lab makinesinde `man restorecon`
- RHEL 10 belgeleri ana sayfası (OpenSSH ve ağ yapılandırma başlıkları): <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10> (2026-12-07)
