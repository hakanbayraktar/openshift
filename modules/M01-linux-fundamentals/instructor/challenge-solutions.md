# M01 — Challenge Çözümleri

Bu dosya, M01 lablarındaki challenge görevlerinin örnek çözümlerini, değerlendirmede bakılacak noktaları ve `LAB-01-08`'in arıza kataloğunu içerir. Öğrencilerle paylaşılmaz; önce lablardaki ipuçlarını kullanmalarını isteyin.

Aksi belirtilmedikçe çıktılar **örnek çıktıdır**; gerçek bir çalıştırmadan alınmamıştır (durum: DOCUMENTED). İstisnalar: `LAB-01-06`'daki sayılar sabit girdi dosyasından (`labs/files/access.log`) hesaplanmıştır ve RHEL 10.3 GCP VM provasında birebir doğrulanmıştır (2026-12-07). "Gerçek çıktı" diye işaretlenen bloklar da aynı provadan alınmıştır.

## İçindekiler

1. LAB-01-01 — Shell ve dosya sistemi
2. LAB-01-02 — Dosyalar, izinler, sahiplik
3. LAB-01-03 — Kullanıcılar, gruplar, `sudo`
4. LAB-01-04 — Süreçler ve paketler
5. LAB-01-05 — `systemd` ve `journalctl`
6. LAB-01-06 — Metin işleme
7. LAB-01-07 — SSH ve temel ağ
8. LAB-01-08 — Başlamayan servis: arıza kataloğu, eşli çalışma komutları, seviye 2 ve ek sorular
9. Ek: `scripts/m01/broken-service.sh` için gereksinimler

---

## 1. LAB-01-01 — Shell ve dosya sistemi

### Görev 1 — `/etc`'nin ilk düzeyindeki `.conf` dosyaları

```bash
find /etc -maxdepth 1 -type f -name '*.conf' | wc -l
```

- `-maxdepth 1` yalnızca `/etc`'nin kendisine bakar, alt dizinlere inmez. GNU `find`, `-maxdepth`'in diğer koşullardan **önce** yazılmasını ister; sonra yazılırsa uyarı verir.
- `-type f` yalnızca normal dosyaları sayar. `-type f` olmadan adı `.conf` ile biten sembolik bağlar ve dizinler de sayılır.
- `wc -l` satır sayısını, yani dosya sayısını verir.

Sayı sistemden sisteme değişir; tek doğru sayı yoktur. Kabul edilebilir alternatif: `ls -d /etc/*.conf | wc -l` (sembolik bağları da sayar; öğrenci farkı açıklayabiliyorsa tam puan).

**Sık yanlış:** `find /etc -name '*.conf'` (derinlik sınırı yok; `/etc` altındaki bütün düzeyleri sayar ve okunamayan dizinler için "Permission denied" satırları basar). `-name *.conf` tırnaksız yazılırsa shell kalıbı önce kendisi açabilir.

### Görev 2 — `/bin` ile `/usr/bin`

```bash
ls -ld /bin /usr/bin
ls -li /bin/ls /usr/bin/ls
readlink -f /bin/ls
```

**Örnek çıktı:**

```text
lrwxrwxrwx. 1 root root     7 Oct  1 12:00 /bin -> usr/bin
dr-xr-xr-x. 2 root root 36864 Dec  7 09:10 /usr/bin
1180123 -rwxr-xr-x. 1 root root 141512 Oct  1 12:00 /bin/ls
1180123 -rwxr-xr-x. 1 root root 141512 Oct  1 12:00 /usr/bin/ls
/usr/bin/ls
```

**Yanıt:** `/bin`, `/usr/bin`'e işaret eden bir **sembolik bağdır** (satırın başındaki `l` ve `-> usr/bin`). Bu nedenle `/bin/ls` ile `/usr/bin/ls` **aynı dosyadır**: `ls -li` ikisi için aynı inode numarasını gösterir, `readlink -f` gerçek yolu `/usr/bin/ls` olarak çözer. RHEL 7'den beri `/bin`, `/sbin`, `/lib`, `/lib64` dizinleri `/usr` altındaki karşılıklarına bağdır ("/usr birleştirmesi").

**Değerlendirme:** Öğrencinin "sembolik bağ" kavramını kullanması ve bir kanıt (inode veya `readlink`) göstermesi yeterlidir.

### Görev 3 — `pwd` hem yerleşik hem program

```bash
type -a pwd
type pwd
```

**Örnek çıktı:**

```text
pwd is a shell builtin
pwd is /usr/bin/pwd
pwd is a shell builtin
```

**Yanıt:** `type -a` bütün olasılıkları sırayla gösterir: önce yerleşik komut, sonra `PATH`'teki program dosyası. Shell, listede **ilk** sırada olanı kullanır; `type pwd` (seçeneksiz) bu yüzden yalnızca `pwd is a shell builtin` yazar. Öncelik sırası: takma ad → fonksiyon → yerleşik komut → `PATH`'teki program. Diskteki programı açıkça çalıştırmak için tam yolu yazılır: `/usr/bin/pwd`. Kabul edilen alternatif: `command -V pwd`.

**Ek soru (sınıfta):** "`cd` için neden diskte bir program yok?" → Dizin değiştirmek shell'in kendi durumunu değiştirir; ayrı bir süreç bunu yapamaz.

---

## 2. LAB-01-02 — Dosyalar, izinler, sahiplik

### Görev 1 — İzni tam olarak `600` olan dosyalar

```bash
find ~/izin-lab -type f -perm 600
```

**Örnek çıktı (sıra farklı olabilir):**

```text
/home/ogrenci/izin-lab/belgeler/notlar.txt
/home/ogrenci/izin-lab/notlar-sabit
/home/ogrenci/izin-lab/gizli.txt
```

**Açıklama:**

- `-perm 600` izni **tam olarak** `600` olanları bulur.
- `-perm -600` "en az bu bitler açık" demektir; sahibinin okuma-yazma hakkı olan hemen her dosya eşleşir (`644`, `700` …). Öğrencinin bu farkı açıklaması beklenir (ipucu 1).
- `-perm /600` "bu bitlerden herhangi biri açık" demektir.
- `notlar-sabit` listede çıkar, çünkü `belgeler/notlar.txt`'nin **sabit bağıdır**: aynı inode, aynı izin. Bunu fark eden öğrenciye artı puan.
- `acilan/belgeler/notlar.txt` çıkmaz: arşiv Adım 4'te, `chmod 600` ise Adım 7'de yapıldı; arşivdeki kopya eski izni taşır.

### Görev 2 — Sembolik bağa `chmod`

Öğrencinin umask değeri `0022` ise `belgeler/rapor2.txt` zaten `644`'tür ve `chmod 644 son-rapor` görünür bir değişiklik yapmaz. Farkı görünür kılmak için önce hedefin iznini değiştirin:

```bash
cd ~/izin-lab
chmod 600 belgeler/rapor2.txt
stat -c '%A %a %n' son-rapor belgeler/rapor2.txt
chmod 644 son-rapor
stat -c '%A %a %n' son-rapor belgeler/rapor2.txt
stat -L -c '%A %a %n' son-rapor
```

**Örnek çıktı:**

```text
lrwxrwxrwx 777 son-rapor
-rw------- 600 belgeler/rapor2.txt
lrwxrwxrwx 777 son-rapor
-rw-r--r-- 644 belgeler/rapor2.txt
-rw-r--r-- 644 son-rapor
```

**Yanıt:** Değişen **hedef dosyadır**. Linux'ta sembolik bağın kendi izni kullanılmaz ve her zaman `lrwxrwxrwx` görünür; `chmod`, komut satırında verilen bir sembolik bağı izleyip hedefin iznini değiştirir. `stat -L` bağı izleyerek hedefin bilgisini gösterir.

**Değerlendirme:** Öğrenci `chmod 644`'ü doğrudan çalıştırıp "hiçbir şey değişmedi" dediyse yanıt eksiktir; önce hedefi farklı bir izne çekmesi gerektiğini ipucuyla buldurun ("Değişikliği görmek için önce ne farklı olmalı?").

### Görev 3 — `640` dosya / `750` dizin için `umask`

```bash
cd ~/izin-lab
(umask 027; touch umask-deneme.txt; mkdir umask-dizin; stat -c '%a %n' umask-deneme.txt umask-dizin; umask -S)
umask
```

**Örnek çıktı:**

```text
640 umask-deneme.txt
750 umask-dizin
u=rwx,g=rx,o=
0022
```

**Yanıt:** `umask 027`. Dosyalar `666`'dan başlar: gruptan `w` (2), diğerlerinden her şey (7) kalkınca `640`. Dizinler `777`'den başlar: aynı bitler kalkınca `750`. Son `umask` komutu ana shell'in değerinin değişmediğini kanıtlar (alt shell). `umask -S` maskeyi harflerle gösterir.

**Sık yanlış:** `026` → dosyalar `640` olur ama dizinler `751` olur (diğerlerinde `x` kalır). `750`'yi doğrudan `umask` sanmak (umask izin değil, **kaldırılan** bitlerdir).

**Temizlik notu:** Bu dosyalar `~/izin-lab` içinde olduğu için lab temizliğiyle silinir.

---

## 3. LAB-01-03 — Kullanıcılar, gruplar, `sudo`

### Görev 1 — Yeni dosyalar otomatik olarak `proje` grubunu alsın (setgid)

```bash
sudo chmod g+s /srv/proje
ls -ld /srv/proje
sudo -u ogrenci1 touch /srv/proje/setgid-deneme.txt
sudo ls -l /srv/proje
```

**Örnek çıktı:**

```text
drwxrws---. 2 root proje 64 Dec  7 11:20 /srv/proje
total 0
-rw-r--r--. 1 ogrenci1 proje    0 Dec  7 11:21 setgid-deneme.txt
-rw-r--r--. 1 ogrenci1 ogrenci1 0 Dec  7 11:12 ogrenci1-notu.txt
...
```

**Yanıt:** Dizinin grup üçlüsündeki `s` (setgid) yeni dosyaların dizinin grubunu (`proje`) almasını sağlar. **Önceden oluşturulmuş** dosyalar eski gruplarını korur; onlar için `sudo chgrp proje /srv/proje/ogrenci1-notu.txt` gerekir. Yeni dosyanın izni (`644` veya `664`) `ogrenci1`'in o anki umask'ına bağlıdır; bu farkı fark eden öğrenciye "gruba yazma hakkını da garanti etmek için ne gerekir?" sorusu sorulabilir (umask veya ACL; M11).

**Sekizlik karşılığı:** `sudo chmod 2770 /srv/proje` (baştaki `2` setgid).

### Görev 2 — Sahibi `ogrenci1` olan bütün dosyalar

```bash
sudo find / -user ogrenci1 2>/dev/null
```

**Örnek çıktı:**

```text
/var/spool/mail/ogrenci1
/home/ogrenci1
/home/ogrenci1/.bash_logout
/home/ogrenci1/.bash_profile
/home/ogrenci1/.bashrc
/srv/proje/ogrenci1-notu.txt
/srv/proje/dogrulama-1.txt
/srv/proje/setgid-deneme.txt
```

**Açıklama:** `sudo` olmadan `find` başka kullanıcıların dizinlerine (ör. `/home/ogrenci1`, `700`) giremez ve sonuç eksik kalır. `2>/dev/null` hata kanalını (stderr) atar. `ogrenci1`'in çalışan süreci varsa `/proc` altında da satırlar görünebilir; `-xdev` (yalnızca kök dosya sistemi) veya `-path /proc -prune -o ... -print` ile dışlanabilir. Dosya listesi ve ev dizinindeki gizli dosyalar sisteme göre değişebilir.

**Kabul edilebilir:** `sudo find / -user ogrenci1 2>/dev/null` dışında `-xdev` eklenmiş biçimler.

### Görev 3 — `userdel` `-r` olmadan

**Beklenen yanıt:**

- Kalanlar: `/home/ogrenci1` ev dizini ve içindekiler, posta kutusu (`/var/spool/mail/ogrenci1`), `/srv/proje` gibi başka yerlerde oluşturduğu dosyalar.
- `ls -l` bu dosyalarda sahip olarak ad yerine **sayı** (UID, ör. `1001`) gösterir, çünkü dosyalar sahibin adını değil UID'sini saklar ve `/etc/passwd`'de artık bu UID'ye karşılık gelen bir ad yoktur. Kullanıcının özel grubu da silindiyse grup sütununda da sayı görünür.
- Risk: Daha sonra oluşturulan yeni bir kullanıcı **aynı UID'yi** alabilir ve bu "sahipsiz" dosyaların sahibi oluverir. Bu bir güvenlik sorunudur.
- Bulma komutu (bonus): `sudo find / -nouser -o -nogroup 2>/dev/null`.

**Değerlendirme:** UID kavramı ve "yeni kullanıcı eski dosyaları devralır" riski yanıtta varsa tam puan. Bu düşünce görevi; komut çalıştırılması gerekmez (temizlikte `-r` kullanılır).

---

## 4. LAB-01-04 — Süreçler ve paketler

### Görev 1 — Üç `sleep 900`'ü tek komutla sonlandırma

```bash
sleep 900 & sleep 900 & sleep 900 &
pgrep -af 'sleep 900'
pkill -f 'sleep 900'
sleep 1
pgrep -af 'sleep 900' || echo "sleep 900 sureci kalmadi"
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; etkileşimli shell):**

```text
[1]   Terminated              sleep 900
[2]-  Terminated              sleep 900
[3]+  Terminated              sleep 900
sleep 900 sureci kalmadi
```

**Açıklama:** `pkill`, `pgrep`'in sinyal gönderen kardeşidir (ipucu 1); varsayılan sinyal `SIGTERM`'dir. `-f` tam komut satırında eşleşme arar; böylece yalnızca `sleep 900` süreçleri seçilir.

**Kabul edilebilir alternatifler:** `kill %1 %2 %3` (iş numaralarıyla, aynı shell'de); `kill $(pgrep -f 'sleep 900')`. `killall sleep` de çalışır; `killall` `psmisc` paketindedir (GCP'deki RHEL 10.3 image'ında kurulu geldiği görüldü: `psmisc-23.6-8.el10`, 2026-12-07; başka image'larda kurulu olmayabilir).

**Uyarı (değerlendirmede tartışın):** `pkill sleep` (kalıpsız) kullanıcının **bütün** `sleep` süreçlerini, örneğin başka betiklerin içindekileri de öldürür. Kalıbı dar tutmak iyi alışkanlıktır. Normal kullanıcı yalnızca kendi süreçlerine sinyal gönderebilir.

### Görev 2 — `ss` hangi pakete ait?

```bash
command -v ss
rpm -qf "$(command -v ss)"
rpm -ql iproute | grep bin
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; dosya listesi kısaltılmış):**

```text
/usr/sbin/ss
iproute-7.0.0-2.el10.x86_64
/usr/sbin/bridge
...
/usr/sbin/ip
...
/usr/sbin/ss
...
```

**Yanıt:** `ss`, `iproute` paketindedir. Aynı paket bu modülde kullanılan **`ip`** komutunu da içerir (`ip addr`, `ip route`; ders notu 5.12, LAB-01-07). `$(...)` komut yerine koymadır: önce `command -v ss` çalışır, çıktısı (`/usr/sbin/ss`) `rpm -qf`'ye argüman olur. RHEL 10.3'te sürüm `iproute-7.0.0` ve `ss`'nin yolu `/usr/sbin/ss`'dir; yol ileride `/usr/bin` olabilir, `$(command -v ss)` biçimi bu yüzden daha sağlamdır.

### Görev 3 — `httpd` kurulum işlemi

```bash
dnf history list httpd
dnf history info ISLEM_NUMARASI
```

`ISLEM_NUMARASI` yerine ilk komutun `ID` sütunundaki numarayı yazın. Alternatif: `dnf history | head` ile "Command line" sütununda `install httpd` geçen satırı bulmak.

**Gerçek çıktı (RHEL 10.3, GCP PAYG VM, 2026-12-07; kısaltılmış; işlem numarası ve komut satırı sizde farklıdır — provada `-y` kullanıldı):**

```text
ID     | Command line             | Date and time    | Action(s)      | Altered
-------------------------------------------------------------------------------
    14 | install -y httpd         | 2026-12-07 20:40 | Install        |   12
Transaction ID : 14
...
Command Line   : install -y httpd
...
Packages Altered:
    Install redhat-logos-httpd-100.3-2.el10.noarch     @rhui-rhel-10-for-x86_64-appstream-rhui-rpms
    Install apr-1.7.5-3.el10.x86_64                    @rhui-rhel-10-for-x86_64-appstream-rhui-rpms
    Install apr-util-1.6.3-23.el10_2.1.x86_64          @rhui-rhel-10-for-x86_64-appstream-rhui-rpms
    Install apr-util-lmdb-1.6.3-23.el10_2.1.x86_64     @rhui-rhel-10-for-x86_64-appstream-rhui-rpms
    Install apr-util-openssl-1.6.3-23.el10_2.1.x86_64  @rhui-rhel-10-for-x86_64-appstream-rhui-rpms
    Install httpd-2.4.63-13.el10_2.8.x86_64            @rhui-rhel-10-for-x86_64-appstream-rhui-rpms
    Install httpd-core-2.4.63-13.el10_2.8.x86_64       @rhui-rhel-10-for-x86_64-appstream-rhui-rpms
    Install httpd-filesystem-2.4.63-13.el10_2.8.noarch @rhui-rhel-10-for-x86_64-appstream-rhui-rpms
    Install httpd-tools-2.4.63-13.el10_2.8.x86_64      @rhui-rhel-10-for-x86_64-appstream-rhui-rpms
    Install mod_lua-2.4.63-13.el10_2.8.x86_64          @rhui-rhel-10-for-x86_64-appstream-rhui-rpms
    Install mod_http2-2.0.29-5.el10_3.1.x86_64         @rhui-rhel-10-for-x86_64-appstream-rhui-rpms
    Install mailcap-2.1.54-8.el10.noarch               @rhui-rhel-10-for-x86_64-baseos-rhui-rpms
```

Kayıtlı (BYOS / yerel) sistemde depo sütununda `@rhel-10-for-x86_64-appstream-rpms` gibi adlar görünür. `dnf history` komutları GCP PAYG'de de `sudo` gerektirmez.

**Açıklama:** `dnf history list PAKET` yalnızca o paketi etkileyen işlemleri gösterir; `dnf history info NUMARA` o işlemde kurulan, güncellenen veya kaldırılan bütün paketleri listeler. Paket adları, sayısı ve depo kimlikleri sürüme ve mimariye göre değişir (RHEL 10.3 GCP PAYG'de 12 paket). `httpd` birden fazla kez kurulup kaldırıldıysa birden fazla işlem görünür; en sonuncusu doğru yanıttır.

**Ek (sınıfta, isteğe bağlı):** `sudo dnf history undo NUMARA` bir işlemi geri alır. Gösterilebilir ama yaptırmayın; yıkıcıdır ve LAB-01-05 `httpd`'ye ihtiyaç duyar.

---

## 5. LAB-01-05 — `systemd` ve `journalctl`

### Görev 1 — `sshd` nasıl başlatılıyor, etkin mi?

```bash
systemctl cat sshd | grep '^ExecStart'
systemctl is-enabled sshd
systemctl status sshd --no-pager | head -n 3
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; son satır kısaltılmış):**

```text
ExecStart=/usr/sbin/sshd -D $OPTIONS
enabled
● sshd.service - OpenSSH server daemon
     Loaded: loaded (/usr/lib/systemd/system/sshd.service; enabled; preset: enabled)
     Active: active (running) since ...
```

**Yanıt:** `ExecStart` satırı servisi başlatan komuttur; `-D` `sshd`'nin ön planda kalmasını (arka plana çatallanmamasını) sağlar ki `systemd` onu izleyebilsin (LAB-01-05 Adım 3'teki `httpd -DFOREGROUND` ile aynı mantık). `is-enabled` → `enabled`: açılışta başlar. `ExecStart` satırı RHEL 10.3'te yukarıdaki gibidir.

### Görev 2 — Son bir saatteki `sudo` kullanımları

```bash
sudo journalctl _COMM=sudo --since "1 hour ago" --no-pager | grep 'COMMAND='
sudo journalctl _COMM=sudo --since "1 hour ago" --no-pager | grep -c 'COMMAND='
```

**Örnek çıktı (ilk komut, kısaltılmış):**

```text
Dec 07 12:01:05 lab01 sudo[7201]:  ogrenci : TTY=pts/0 ; PWD=/home/ogrenci ; USER=root ; COMMAND=/usr/bin/tee /var/www/html/index.html
Dec 07 12:02:10 lab01 sudo[7305]:  ogrenci : TTY=pts/0 ; PWD=/home/ogrenci ; USER=root ; COMMAND=/usr/bin/systemctl start httpd
...
```

**Açıklama:** `_COMM=sudo` journal'daki `sudo` kayıtlarını, `--since "1 hour ago"` son bir saati seçer.

**Değerlendirme noktası:** İpucu `wc -l` önerir; öğrenci `wc -l` ile saydıysa sayının **gerçek kullanım sayısından fazla** çıkabileceğini fark edip etmediğine bakın. `sudo` her kullanımda yalnızca `COMMAND=` satırını değil, oturum açma/kapama satırlarını da (`pam_unix(sudo:session): session opened ...`) yazar. Doğru sayım `grep -c 'COMMAND='` ile yapılır. Ayrıca sayıma bu `journalctl` komutunun kendisi de dahildir (o da `sudo` ile çalıştı). Bu iki ayrıntıyı fark eden öğrenciye artı puan; `wc -l` kullanıp farkı açıklayamayan öğrenci de görevi geçer ama geri bildirim alır.

**Kabul edilebilir alternatif:** `sudo journalctl -t sudo --since "1 hour ago" --no-pager` (`-t` sistem log tanımlayıcısına göre süzer).

### Görev 3 — `httpd`'yi kilitleme (`mask`)

```bash
sudo systemctl mask --now httpd
systemctl is-enabled httpd
sudo systemctl start httpd
ls -l /etc/systemd/system/httpd.service
sudo systemctl unmask httpd
sudo systemctl start httpd
systemctl is-active httpd
systemctl is-enabled httpd
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
Created symlink '/etc/systemd/system/httpd.service' → '/dev/null'.
masked
Failed to start httpd.service: Unit httpd.service is masked.
lrwxrwxrwx. 1 root root 9 Dec  7 12:30 /etc/systemd/system/httpd.service -> /dev/null
Removed '/etc/systemd/system/httpd.service'.
active
enabled
```

**Yanıt:** `mask`, `/etc/systemd/system/` altında birim adıyla `/dev/null`'a giden bir sembolik bağ oluşturur. `/etc` altındaki dosya önceliklidir; "boş" bir birim dosyası olduğu için servis ne elle ne de bağımlılık yoluyla başlatılabilir. `--now` servisi aynı anda durdurur (onsuz `mask` çalışan servisi durdurmaz). Kilitliyken `is-enabled` → `masked`. `unmask` bağı siler; servis Adım 6'da etkinleştirildiği için `is-enabled` yeniden `enabled` döner.

**Değerlendirme:** Öğrenci `disable` ile yetindiyse eksiktir: `disable` yalnızca açılışta başlatmayı kaldırır, elle `start` hâlâ çalışır. Bu ayrım RHCSA'ya hazırlanan öğrenciler için önemlidir.

---

## 6. LAB-01-06 — Metin işleme

Girdi sabit olduğu için aşağıdaki sayılar her ortamda aynı olmalıdır (yalnızca `uniq -c` çıktısının baştaki boşlukları değişebilir). Sayılar `labs/files/access.log` dosyasından hesaplandı; dosyanın labdaki here-document ile birebir aynı olduğu karşılaştırıldı.

### Görev 1 — Saat başına istek sayısı

```bash
cut -d ' ' -f 4 access.log | cut -d ':' -f 2 | sort | uniq -c
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
     17 09
     14 10
      6 11
```

**Açıklama:** İlk `cut` boşluğa göre 4. sütunu (`[07/Dec/2026:09:00:12`) alır; ikinci `cut` `:` karakterine göre 2. alanı, yani saati verir. `sort | uniq -c` her saati sayar. Toplam `17 + 14 + 6 = 37` satır sayısını tutar; öğrenciye bu sağlamayı yaptırın.

**Kabul edilebilir alternatif:** `awk '{split($4, z, ":"); print z[2]}' access.log | sort | uniq -c`.

### Görev 2 — En çok `404` alan IP

```bash
awk '$9 == 404 {print $1}' access.log | sort | uniq -c | sort -rn | head -n 1
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
      3 192.0.2.8
```

**Açıklama:** `$9 == 404` yalnızca durum kodu sütunu `404` olan satırları seçer. Tam liste (`head` olmadan): `3 192.0.2.8`, `2 203.0.113.99`, `1 198.51.100.200`.

**Sık yanlış:** `grep 404 access.log` her yerde "404" geçen satırı seçer (bu dosyada sonuç değişmez, ama ör. `/urun/404` yolu veya `4040` bayt boyutu olsaydı yanlış sayardı). `awk` ile sütun koşulu daha güvenlidir; bunu tartışın.

### Görev 3 — `python-requests` kullanan farklı IP'ler

```bash
grep 'python-requests' access.log | awk '{print $1}' | sort -u
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
192.0.2.8
203.0.113.99
```

**Açıklama:** `sort -u` sıralar ve tekrarları atar (`sort | uniq` ile aynı). Bu iki adres, `/yonetim`, `/.env`, `/wp-login.php`, `/phpmyadmin`, `/config.php` gibi yolları deneyen "tarayıcı" istemcilerdir; senaryodaki "bazı adresler bizi tarıyor" şikâyetinin yanıtı budur. Sınıfta bu yorumu öğrenciden isteyin.

### Görev 4 (ileri) — `/api/` yollarının ortalama yanıt boyutu

```bash
awk '$7 ~ /^\/api\// {toplam += $10; adet++} END {print toplam / adet}' access.log
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
167.286
```

**Açıklama:** 14 `/api/` isteği vardır; yanıt boyutlarının toplamı 2342 bayttır; `2342 / 14 ≈ 167,29`. `awk` varsayılan olarak 6 anlamlı basamak yazar. Yuvarlamak için: `END {printf "%.1f\n", toplam / adet}` → `167.3`. `$7 ~ /^\/api\//` "7. sütun `/api/` ile başlıyorsa" demektir; `/` karakterleri düzenli ifade içinde `\/` olarak kaçırılır.

**Değerlendirme:** `167` veya `167.3` gibi yuvarlanmış değerler kabul edilir. Öğrenci `grep '/api/' | awk ...` kullandıysa sonuç aynı çıkar; ama `grep` satırın herhangi bir yerinde eşleşir, sütun koşulu daha kesindir.

---

## 7. LAB-01-07 — SSH ve temel ağ

### Görev 1 — `authorized_keys` gruba yazılabilir olursa

```bash
sudo chmod 660 /home/uzak1/.ssh/authorized_keys
ssh -F ~/ssh-lab/config -o BatchMode=yes lab-uzak whoami
sudo journalctl -u sshd --since "5 min ago" --no-pager | grep -i 'bad ownership'
sudo chmod 600 /home/uzak1/.ssh/authorized_keys
ssh -F ~/ssh-lab/config -o BatchMode=yes lab-uzak whoami
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; makine adı `lab01`):**

```text
uzak1@localhost: Permission denied (publickey,gssapi-keyex,gssapi-with-mic).
Dec 07 20:48:04 lab01 sshd-session[6522]: Authentication refused: bad ownership or modes for file /home/uzak1/.ssh/authorized_keys
uzak1
```

**Yanıt:** `sshd`, varsayılan `StrictModes yes` ayarıyla `authorized_keys` dosyası (veya `~/.ssh` dizini, ev dizini) sahibinden başkasınca yazılabiliyorsa anahtarı **reddeder**: başka biri bu dosyaya kendi anahtarını ekleyebilirdi. `BatchMode=yes` parola sormadığı için doğrudan hata verir. Nedeni sunucu tarafı journal'ında (`journalctl -u sshd`) ve `/var/log/secure`'da yazar; istemcide görünmez. `ssh -v` istemci tarafında yalnızca anahtarın kabul edilmediğini gösterir. RHEL 10.3'te (OpenSSH 9.9p1) süreç adı `sshd-session`'dır ve log metni yukarıdaki gibidir; `ssh` istemcisinin çıkış kodu `255`'tir.

**Değerlendirme:** "Sorunun nedeni sunucunun logunda" alışkanlığı bu görevin asıl hedefidir.

### Görev 2 — Ters yönde aktarma

```bash
ssh -F ~/ssh-lab/config lab-uzak 'echo "uzak1den merhaba" > ~/geri.txt'
scp -F ~/ssh-lab/config lab-uzak:~/geri.txt ~/ssh-lab/
ls -l ~/ssh-lab/geri.txt
cat ~/ssh-lab/geri.txt
```

**Örnek çıktı:**

```text
geri.txt                                      100%   17    20.1KB/s   00:00
-rw-r--r--. 1 ogrenci ogrenci 17 Dec  7 13:25 /home/ogrenci/ssh-lab/geri.txt
uzak1den merhaba
```

**Açıklama:** Tek tırnak, `>` yönlendirmesinin ve `~`'nin **uzak tarafta** yorumlanmasını sağlar; tırnaksız yazılırsa yönlendirme yerel shell'de yapılır ve dosya sizin makinenizde oluşur. `scp` ile kaynak uzak (`lab-uzak:~/geri.txt`), hedef yerel dizindir. İndirilen dosyanın sahibi **sizsiniz**: yerel kopyayı sizin süreciniz yazdı. `geri.txt` `~/ssh-lab` içinde olduğu için lab temizliğiyle silinir; uzaktaki kopya `userdel -r uzak1` ile gider.

### Görev 3 — 22 numaralı portu dinleyen süreç ve üst süreci

```bash
sudo ss -tlnp | grep -E ':22\s'
ps -o pid,ppid,user,comm -p 1012
ps -p 1 -o comm=
systemctl show -p MainPID sshd
```

`1012` yerine `ss` çıktısındaki `pid=` değerini yazın.

**Örnek çıktı (RHEL 10.3 provasında yapı aynı çıktı; PID ve `fd` numaraları farklıydı: `pid=2307`, `fd=7`/`fd=8`):**

```text
LISTEN 0      128          0.0.0.0:22        0.0.0.0:*    users:(("sshd",pid=1012,fd=3))
LISTEN 0      128             [::]:22           [::]:*    users:(("sshd",pid=1012,fd=4))
    PID    PPID USER     COMMAND
   1012       1 root     sshd
systemd
MainPID=1012
```

**Yanıt:** Portu dinleyen süreç ana `sshd` sürecidir; üst süreci **PID 1, yani `systemd`**'dir, çünkü `sshd` bir `systemd` servisidir ve onu açılışta `systemd` başlatmıştır. `systemctl show -p MainPID` aynı PID'yi verir. Ek gözlem: her SSH bağlantısı için ana `sshd` bir alt süreç oluşturur; RHEL 10.3'te bunlar `sshd-session: KULLANICI [priv]` ve `sshd-session: KULLANICI@pts/0` adlarıyla görünür, PPID'leri ana `sshd`'nin PID'sidir (`ps --ppid 1012 -o pid,comm`). Ana süreç `ps -ef` çıktısında `sshd: /usr/sbin/sshd -D [listener] 0 of 10-100 startups` olarak görünür.

---

## 8. LAB-01-08 — Başlamayan servis

### 8.1 Arıza kataloğu

Her arıza "beklenen doğru durum" (lab, Senaryo bölümü) kurulu ve `httpd` çalışır haldeyken uygulanır. `break` (seviye 1) **F1–F3** arasından rastgele birini seçer. `break 2` (seviye 2) farklı türden iki arıza seçer; F4 yalnızca SELinux `Enforcing` iken havuza girer.

| Kod | Tür | Seviye | Journal'daki ilk ipucu (özet) | `httpd -t` | Doğru düzeltme |
|---|---|---|---|---|---|
| F1 | Yapılandırmada yazım hatası | 1 | `AH00526: Syntax error on line 3 of /etc/httpd/conf.d/m01-lab.conf` | Hata, dosya ve satır | Yönergeyi düzelt |
| F2 | Eksik log dizini | 1 | `(2)No such file or directory: AH02291: Cannot access directory '/etc/httpd/logs/' for main error log` | Aynı hata (`AH02291`, `AH00014`) | `/var/log/httpd`'yi doğru sahip/izin/etiketle yeniden oluştur |
| F3 | Port çakışması (yeniden başlayan süreç) | 1 | `(98)Address already in use: AH00072: make_sock: could not bind to address ...:80` | `Syntax OK` | Portu tutan **birimi** durdur |
| F4 | Yapılandırma dosyasında yanlış SELinux etiketi ("izin hatası") | 2 | `httpd: Syntax error on line 358 of /etc/httpd/conf/httpd.conf: Could not open configuration file /etc/httpd/conf.d/m01-lab.conf: Permission denied` | `Syntax OK` | `restorecon` |

Tablodaki ve aşağıdaki journal metinleri RHEL 10.3 GCP VM provasında (2026-12-07, `httpd-2.4.63-13.el10_2.8`, SELinux `Enforcing`) hem eşli çalışma komutlarıyla hem `broken-service.sh` ile doğrulandı. Her arızada `systemd` ayrıca şu satırları yazar (gerçek çıktı):

```text
systemd[1]: httpd.service: Main process exited, code=exited, status=1/FAILURE
systemd[1]: httpd.service: Failed with result 'exit-code'.
systemd[1]: Failed to start httpd.service - The Apache HTTP Server.
```

Öğrencinin bu satırlarda takılmayıp **üstteki** `httpd[...]` satırına gitmesi beklenir (lab İpucu 1).

---

#### F1 — Yapılandırmada yazım hatası

**Eşli çalışma komutları** (partner, öğrencinin makinesinde):

```bash
sudo sed -i 's/^DirectoryIndex /DirectoryIndx /' /etc/httpd/conf.d/m01-lab.conf
sudo systemctl restart httpd
clear
```

**Açıklama:** `sed -i` dosyayı yerinde değiştirir; `DirectoryIndex` yönergesinin adındaki bir harf silinir. `restart` başarısız olur (hata mesajını öğrenciye göstermeyin, `clear`).

**Beklenen belirti (gerçek çıktı, RHEL 10.3):**

```text
httpd[9120]: AH00526: Syntax error on line 3 of /etc/httpd/conf.d/m01-lab.conf:
httpd[9120]: Invalid command 'DirectoryIndx', perhaps misspelled or defined by a module not included in the server configuration
```

**Teşhis yolu:** `systemctl status httpd` → `failed` → `sudo journalctl -u httpd -n 30 --no-pager` → dosya ve satır → `sudo httpd -t` aynı mesajı verir → `sudo cat -n /etc/httpd/conf.d/m01-lab.conf` → 3. satırı "beklenen doğru durum"la karşılaştırma.

**Doğru düzeltme:**

```bash
sudo sed -i 's/^DirectoryIndx /DirectoryIndex /' /etc/httpd/conf.d/m01-lab.conf
sudo httpd -t
sudo systemctl restart httpd
```

(`sudo nano` ile elle düzeltme de doğrudur.)

**Kök neden (örnek cümle):** "`/etc/httpd/conf.d/m01-lab.conf` dosyasının 3. satırında `DirectoryIndex` yönergesi `DirectoryIndx` olarak yanlış yazılmıştı; `httpd` tanımadığı bir yönerge yüzünden yapılandırmayı okuyamadığı için başlamadı."

**Çözüm sayılmayanlar:** Satırı `#` ile yorum yapmak veya dosyayı silmek (servis başlar ama "beklenen doğru durum" bozulur; `check` `FAIL` verir).

---

#### F2 — Eksik log dizini

**Eşli çalışma komutları:**

```bash
sudo systemctl stop httpd
sudo mkdir -p /var/lib/m01-lab-08
sudo mv /var/log/httpd /var/lib/m01-lab-08/httpd-logs
sudo systemctl start httpd
clear
```

**Açıklama:** Log dizini başka bir yere taşınır (silinmez; geri almak için `mv` geri yapılır). Hikâye: "Disk doldu diye biri `/var/log/httpd`'yi sildi."

**Beklenen belirti (gerçek çıktı, RHEL 10.3; `sudo httpd -t` de aynı iki satırı yazar):**

```text
httpd[9230]: (2)No such file or directory: AH02291: Cannot access directory '/etc/httpd/logs/' for main error log
httpd[9230]: AH00014: Configuration check failed
```

**Teşhis yolu:** Mesajdaki yol `/etc/httpd/logs/` → `ls -l /etc/httpd/` → `logs -> ../../var/log/httpd` (sembolik bağ; LAB-01-02) → `ls -ld /var/log/httpd` → "No such file or directory" → bağ **kırık**. `namei -l /etc/httpd/logs/error_log` yolu parça parça gösterir. Bu arıza, LAB-01-02'deki "hedefi kaybolan sembolik bağ" deneyini sahada yeniden görmek için çok iyidir.

**Doğru düzeltme:**

```bash
sudo mkdir -m 700 /var/log/httpd
sudo restorecon -v /var/log/httpd
ls -ldZ /var/log/httpd
sudo systemctl start httpd
```

**Açıklama:** `mkdir -m 700` dizini `700` izinle oluşturur; `sudo` ile oluşturulduğu için sahibi `root:root`'tur (paketin kurduğu dizinle aynı: RHEL 10.3'te `drwx------. root root ... httpd_log_t`). `restorecon` dizine `httpd`'nin yazabileceği varsayılan SELinux etiketini (`httpd_log_t`) verir. `restorecon` atlanırsa dizin üst dizinden genel log etiketini (`var_log_t`) alır (RHEL 10.3 provasında görüldü: `Relabeled /var/log/httpd from unconfined_u:object_r:var_log_t:s0 to unconfined_u:object_r:httpd_log_t:s0`); `httpd`'nin bu etiketle `(13)Permission denied` verip vermediği denenmedi (doğrulanmalı). Bu durumda belirti **değişir**; öğrenciyi İpucu 3'e (SELinux, `ls -Z`) yönlendirin.

Kabul edilebilir alternatif: Öğrenci taşınan dizini bulursa (`sudo find / -name error_log -path '*httpd*' 2>/dev/null`) geri taşıması da doğrudur: `sudo mv /var/lib/m01-lab-08/httpd-logs /var/log/httpd`. Ama labın kuralı gereği `/var/lib/m01-lab-08/` okunmamalıydı; öğrenci `find` ile kendi bulduysa sorun yok.

**Kök neden (örnek cümle):** "`httpd`'nin log dizini `/var/log/httpd` silinmişti; `/etc/httpd/logs` sembolik bağı kırık kaldığı için `httpd` hata logunu açamadı ve başlamadı."

**Çözüm sayılmayanlar:** `sudo dnf reinstall httpd` (dizini yeniden oluşturur ama "sil-kur"dur, kök nedeni açıklamaz); `/etc/httpd/logs` bağını silip yerine gerçek bir dizin koymak (loglar `/var/log/httpd`'ye gitmez; `check` `FAIL`); `chmod 777`.

---

#### F3 — Port çakışması (yeniden başlayan süreç)

**Eşli çalışma komutları:**

```bash
sudo systemctl stop httpd
sudo mkdir -p /var/lib/m01-lab-08/empty
sudo systemd-run --unit=m01-cache-helper -p Restart=always -p RestartSec=2 -p DynamicUser=yes -p AmbientCapabilities=CAP_NET_BIND_SERVICE /usr/bin/python3 -m http.server 80 --bind 127.0.0.1 --directory /var/lib/m01-lab-08/empty
sudo systemctl start httpd
clear
```

**Açıklama:**

- `systemd-run --unit=AD` bir komutu geçici bir `systemd` birimi olarak başlatır; `Restart=always` süreç ölünce `systemd`'nin onu 2 saniye sonra (`RestartSec=2`) yeniden başlatmasını sağlar.
- `DynamicUser=yes` süreci root yerine geçici, yetkisiz bir kullanıcıyla çalıştırır; `AmbientCapabilities=CAP_NET_BIND_SERVICE` bu kullanıcıya yalnızca 1024'ün altındaki bir porta bağlanma hakkı verir.
- `python3 -m http.server 80 --bind 127.0.0.1 --directory BOŞ_DİZİN` yalnızca makinenin kendisinden erişilebilen, boş bir dizini sunan küçük bir web sunucusudur.

> **Uyarı (güvenlik):** `--bind 127.0.0.1` ve `--directory` seçeneklerini **atlamayın**. Onlar olmadan `http.server` çalıştığı dizini (root olarak çalışsaydı bütün dosya sistemini) ağdaki herkese listeleyebilirdi.

**Beklenen belirti (gerçek çıktı, RHEL 10.3):**

```text
httpd[9350]: (98)Address already in use: AH00072: make_sock: could not bind to address [::]:80
httpd[9350]: (98)Address already in use: AH00072: make_sock: could not bind to address 0.0.0.0:80
httpd[9350]: no listening sockets available, shutting down
httpd[9350]: AH00015: Unable to open logs
```

`curl -s http://localhost` bu arızada **yanıt verir**: `httpd`'nin sayfası yerine `Directory listing for /` başlıklı boş bir dizin listesi döner. Bu, öğrencinin Adım 3'te not etmesi gereken önemli bir gözlemdir ("80'de birisi var ama `httpd` değil").

**Teşhis yolu:** Journal `(98)` → README 11 belirti tablosu → `sudo ss -tlnp | grep -E ':80\s'` → `users:(("python3",pid=NNNN,...))` → `ps -o pid,ppid,user,comm -p NNNN` (PPID 1) → `systemctl status NNNN` → `m01-cache-helper.service` (geçici birim; `Loaded:` satırında `transient`).

**Beklenen "tuzak":** Öğrenci `sudo kill NNNN` yapar; 2 saniye sonra `ss` yeni bir PID ile aynı süreci gösterir (lab İpucu 4). Bu, Kubernetes'te silinen bir Pod'un `Deployment` tarafından yeniden oluşturulmasının Linux'taki karşılığıdır; sınıfta bu bağlantıyı mutlaka kurun (M04, M06).

**Doğru düzeltme:**

```bash
sudo systemctl stop m01-cache-helper
sudo ss -tlnp | grep -E ':80\s' || echo "80 numarali port bos"
sudo systemctl start httpd
```

**Açıklama:** Geçici birim durdurulunca kaybolur; yeniden açılışta da gelmez.

**Kök neden (örnek cümle):** "80 numaralı portu `m01-cache-helper` adlı geçici bir `systemd` birimi altında çalışan `python3` süreci tutuyordu; `httpd` porta bağlanamadığı için başlamadı ve süreç birim tarafından yeniden başlatıldığı için `kill` yetmedi, birimi durdurmak gerekti."

**Çözüm sayılmayanlar:** `httpd`'yi başka bir porta (`Listen 8080`) taşımak; `kill -9` döngüsü; `python3` paketini kaldırmaya çalışmak (`dnf` buna bağımlıdır; tehlikeli).

---

#### F4 — Yanlış SELinux etiketi ("izin doğru görünüyor ama reddediliyor") — yalnızca seviye 2

**Ön koşul:** `getenforce` → `Enforcing`. Değilse bu arızayı kullanmayın; belirti oluşmaz.

**Eşli çalışma komutları** (öğrencinin `sudo` yetkili normal kullanıcısıyla):

```bash
getenforce
sudo systemctl stop httpd
sudo cp /etc/httpd/conf.d/m01-lab.conf ~/m01-lab.conf
sudo mv -f ~/m01-lab.conf /etc/httpd/conf.d/m01-lab.conf
sudo systemctl start httpd
clear
```

**Açıklama:** Sahadaki klasik hata taklit edilir: yönetici dosyayı kendi ev dizininde hazırlar ve `mv` ile yerine taşır. `cp` ev dizininde yeni bir dosya oluşturur ve dosya o dizinin etiketini (`user_home_t`) alır; `mv` dosyayı taşırken etiketi **korur**. `httpd` (SELinux türü `httpd_t`) ev dizini etiketli dosyayı okuyamaz. `ls -l` çıktısı (`-rw-r--r--. root root`) tamamen normal görünür.

> **Uyarı — `/root` kullanmayın:** Dosya `/root` altında hazırlanırsa etiketi `admin_home_t` olur. RHEL 10.3 provasında (2026-12-07) `httpd` bu dosyanın özniteliklerini bile okuyamadı (`denied { getattr }`); `IncludeOptional conf.d/*.conf` dosyayı **sessizce atladı** ve `httpd` lab ayarları olmadan **başladı** (`active`). Arıza oluşmaz. Aynı şey `var_t`, `default_t`, `samba_share_t` için de görüldü; `user_home_t`, `user_tmp_t` ve `tmp_t` ise başlatmayı durdurdu. Betik bu yüzden `chcon -t user_home_t` kullanır.

**Beklenen belirti (gerçek çıktı, RHEL 10.3):**

```text
httpd[10231]: httpd: Syntax error on line 358 of /etc/httpd/conf/httpd.conf: Could not open configuration file /etc/httpd/conf.d/m01-lab.conf: Permission denied
```

`httpd.conf`'un 358. satırı `IncludeOptional conf.d/*.conf` satırıdır.

**Teşhis yolu:** Journal "Permission denied" → `ls -l` izin ve sahip doğru → `sudo httpd -t` → `Syntax OK` (çünkü `httpd -t`'yi öğrencinin shell'i SELinux kısıtlaması olmadan çalıştırır; servis ise `httpd_t` olarak çalışır — lab İpucu 2'deki "ikisinin aynı sonucu vermemesi" ipucu budur) → README 11 akışı 5. adım → `ls -Z /etc/httpd/conf.d/` → diğer dosyalar `httpd_config_t`, `m01-lab.conf` `user_home_t` → `sudo ausearch -m avc -ts recent` (isteğe bağlı) `avc:  denied  { read } ... comm="httpd" ... tcontext=unconfined_u:object_r:user_home_t:s0`.

**Doğru düzeltme:**

```bash
sudo restorecon -v /etc/httpd/conf.d/m01-lab.conf
sudo systemctl start httpd
```

**Gerçek çıktı (`restorecon`, RHEL 10.3):**

```text
Relabeled /etc/httpd/conf.d/m01-lab.conf from unconfined_u:object_r:user_home_t:s0 to unconfined_u:object_r:httpd_config_t:s0
```

**Kök neden (örnek cümle):** "`m01-lab.conf` dosyası yöneticinin ev dizininde hazırlanıp `mv` ile taşındığı için ev dizini SELinux etiketini (`user_home_t`) korumuştu; `httpd` bu etiketli dosyayı okuyamadığı için başlamadı."

**Çözüm sayılmayanlar:** `setenforce 0` veya SELinux'u kapatmak (kursun kesin kuralı; README 9 ve 11); `chmod 777` (etkisizdir, sorun DAC izni değil). `sudo chcon -t httpd_config_t DOSYA` servisi çalıştırır ama varsayılan etiketi elle yazmaktır; doğru araç `restorecon`'dur — kabul edin, farkı konuşun.

**RHCSA bağlantısı:** "Varsayılan dosya bağlamlarını geri yükleme" EX200 hedefidir. Ayrıntı M11'de.

### 8.2 Seviye 2 (`break 2`) önerilen birleşimler

| Birleşim | Ne öğretir? | Not |
|---|---|---|
| F1 + F3 | Yapılandırma hatası port hatasını **gizler**; F1 düzelince mesaj `(98)`'e döner | En öğretici birleşim; `httpd` önce yapılandırmayı okur, sonra porta bağlanır |
| F4 + F1 | Aynı dosyada iki sorun: `restorecon` sonrası yazım hatası ortaya çıkar | Yalnızca `Enforcing` |
| F2 + F3 | İki farklı ortam sorunu | RHEL 10.3'te önce F2 (`AH02291`) görünür; log dizini düzelince `(98)` gelir |

Eşli çalışmada partner iki arızanın komutlarını sırayla uygular; aradaki `systemctl start httpd` satırını yalnızca en sonda bir kez çalıştırır.

### 8.3 Challenge ek soruları

**Kişisel kontrol listesi (örnek, en fazla altı adım):**

1. `systemctl status SERVIS --no-pager` → `Active:` ve son satırlar
2. `sudo journalctl -u SERVIS -n 50 --no-pager` → "Failed" satırının üstündeki **ilk** hata
3. Uygulamanın kendi denetimi → `sudo httpd -t` (diğer servisler: `sshd -t` vb.)
4. Mesajdaki hata numarası → `(2)` yol/dizin: `ls -ld`, `namei -l`; `(13)` izin: `ls -l`, `ls -Z`; `(98)` port: `sudo ss -tlnp`
5. En küçük düzeltme (önce `cp DOSYA DOSYA.yedek`)
6. `sudo systemctl restart SERVIS` → `systemctl is-active` → işlevsel test (`curl`)

**Değerlendirme:** Sıra "önce gözlem, sonra değişiklik" mantığına uyuyorsa ve her adımda bir komut varsa kabul edin.

**Kalıcılık (yeniden başlatmadan iki komut):**

```bash
systemctl is-enabled httpd
ls -l /etc/systemd/system/multi-user.target.wants/httpd.service
```

**Yanıt:** `is-enabled` → `enabled` ve `multi-user.target.wants/` altındaki sembolik bağın varlığı (LAB-01-05 Adım 6). Kabul edilebilir ek: `systemctl get-default` ile varsayılan hedefin `multi-user.target` (veya onu içeren `graphical.target`) olduğunu göstermek. `is-active` tek başına yeterli değildir (yalnızca "şu an çalışıyor" der).

### 8.4 Arızayı geri alma (öğrenci çözemediyse)

| Kod | Geri alma komutları |
|---|---|
| F1 | `sudo sed -i 's/^DirectoryIndx /DirectoryIndex /' /etc/httpd/conf.d/m01-lab.conf` |
| F2 | `sudo mv /var/lib/m01-lab-08/httpd-logs /var/log/httpd` |
| F3 | `sudo systemctl stop m01-cache-helper` |
| F4 | `sudo restorecon -v /etc/httpd/conf.d/m01-lab.conf` |

Ardından: `sudo systemctl reset-failed httpd` (kısa sürede çok sayıda başarısız başlatma olduysa; aşağıdaki Not), `sudo systemctl start httpd`, `systemctl is-active httpd`, `sudo rm -rf /var/lib/m01-lab-08`.

> **Uyarı (yıkıcı işlem):** `rm -rf /var/lib/m01-lab-08` dizini onay sormadan siler. F2 geri alınmadan çalıştırırsanız taşınmış log dizini de silinir; önce F2'yi geri alın.

> **Not — `Start request repeated too quickly`:** `httpd.service` 10 saniye içinde 5 kez başarısız başlatılırsa (`StartLimitIntervalUSec=10s`, `StartLimitBurst=5`) `systemd` yeni başlatma isteklerini reddeder; journal'da `httpd.service: Start request repeated too quickly.` görünür ve arıza düzeltilmiş olsa bile `start`/`restart` başarısız olur. RHEL 10.3 provasında arka arkaya `restart` denemeleriyle yeniden üretildi. Çözüm: `sudo systemctl reset-failed httpd`, ardından `sudo systemctl start httpd`. Bu durum özellikle `break 2`'de ve "hemen restart deneyen" öğrencilerde görülür.

---

## 9. Ek: `scripts/m01/broken-service.sh` için gereksinimler

Betik RHEL 10.3 GCP VM'de (SELinux `Enforcing`) prova edildi (2026-12-07; `modules/M01-linux-fundamentals/evidence/LAB-01-08.md`): `setup` (iki kez, idempotent), `check`, `break` (F1, F2, F3), `break 2` (F1+F3, F2+F3, F1+F4), `reset`, root olmadan çalıştırma ve `setup`'sız `break` denendi. Provada F4'ün `admin_home_t` etiketiyle etkisiz kaldığı görüldü ve betik `user_home_t` kullanacak şekilde düzeltildi. Lab metni betiğin şu davranışına dayanır.

Betikte bu tablodan küçük uygulama farkları:

- F4, ev dizinine kopyalayıp `mv` yapmak yerine aynı sonucu doğrudan `chcon -t user_home_t` ile üretir (betik hiçbir ev dizinine dokunmaz).
- `break 2`, 8.2'deki önerilen birleşimlerden birini seçer (F1+F3, F2+F3; `Enforcing` ise F1+F4 de).
- `break`, servis "beklenen doğru durum"da değilse çalışmayı reddeder; arıza uygulandıktan sonra `httpd` hâlâ `active` ise arızayı söylemeden hata verir (`reset` ve `setup` önerir).
- `check`, runbook'taki "`httpd.conf` değiştirilmemiş" satırını da `rpm -V` ile denetler; SELinux kapalıysa etiket satırını `SKIP` yazar.
- `setup` ve `reset`, içeriği labın olmayan bir `index.html` veya `m01-lab.conf` dosyasını ezmez/silmez; uyarı verir.
- Desteklenmeyen ortamda (`linux-lab` ve diğer container'lar, Debian ailesi, `systemd` olmayan sistem) `NOT SUPPORTED` yazar ve `3` ile çıkar.

| Alt komut | Beklenen davranış |
|---|---|
| `setup` | Root olarak çalıştığını denetler (değilse açıklayıcı hata ve sıfırdan farklı çıkış). `httpd` kurulu değilse `dnf install -y httpd`. `/var/www/html/index.html` → `M01 LAB-01-08 calisiyor`. `/etc/httpd/conf.d/m01-lab.conf` → labdaki üç satır. `restorecon` ile bu dosyaların etiketlerini düzeltir. `systemctl enable --now httpd`. Sonunda `check` çalıştırır. Tekrar çalıştırılabilir olmalı (idempotent). |
| `break` | Durum dizini `/var/lib/m01-lab-08/` (sahibi root, `755`; içindeki durum dosyası `600`) oluşturur. Dizin `755` olmalıdır, çünkü F3'teki yetkisiz kullanıcı `empty/` alt dizinine girebilmelidir. F1–F3'ten birini rastgele seçer, seçimi durum dosyasına yazar, ekrana **yazmaz**. Arızayı uygular, `systemctl restart httpd` dener ve hatayı bastırır. Önceden uygulanmış bir arıza varsa önce onu geri alır veya reddeder. |
| `break 2` | Farklı türden iki arıza seçer. F4'ü yalnızca `getenforce` → `Enforcing` ise havuza ekler. |
| `check` | "Beklenen doğru durum" tablosunun her satırı için `OK`/`FAIL`: paket kurulu; `is-active` ve `is-enabled`; port 80'de yalnızca `httpd`; `m01-lab.conf` içeriği beklenenle aynı; `httpd -t` başarılı; `index.html` içeriği ve izni (herkesçe okunabilir); `/var/log/httpd` var; `m01-lab.conf` SELinux türü `httpd_config_t` (SELinux etkinse); `curl -s http://localhost` beklenen metni döndürür. Hepsi `OK` ise `0`, değilse `1` ile çıkar. |
| `reset` | Durum dosyasına göre her arızayı geri alır (8.4 tablosu), `m01-cache-helper` birimini durdurur, `m01-lab.conf` ve `index.html` dosyalarını, durum dizinini siler. `httpd` paketini **kaldırmaz** (lab temizliği bunu ayrıca yapar). Arıza uygulanmamış olsa da hatasız çalışır. |

Ek gereksinimler:

- Yalnızca lab metnindeki "Betik hakkında" kutusunda listelenen yollara dokunur.
- F3'teki `http.server` mutlaka `127.0.0.1`'e bağlanır, boş bir dizini sunar ve root olmayan bir kullanıcıyla çalışır (yukarıdaki güvenlik uyarısı). `httpd`'nin, `127.0.0.1:80`'i tutan bir süreç karşısında başlayamadığı RHEL 10.3'te doğrulandı (`(98)Address already in use ... [::]:80` ve `0.0.0.0:80`).
- Çıktı mesajları İngilizce; arıza adı veya kodu ekrana, journal'a ya da betik dışındaki bir dosyaya yazılmaz.
- RHEL 10.3 `x86_64`'te denendi; `aarch64`, RHEL 9 ve RHEL uyumlu dağıtımlarda henüz denenmedi. `linux-lab` ve Debian ailesinde açık bir "desteklenmiyor" mesajıyla çıkmalı (denenmedi).
