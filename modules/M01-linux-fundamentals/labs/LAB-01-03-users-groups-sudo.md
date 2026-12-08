# LAB-01-03 — Kullanıcılar, Gruplar ve `sudo`

Bu labda kullanıcı ve grup oluşturur, bir kullanıcıyla gerçekten oturum açar, grup üyeliğine dayalı bir paylaşımlı dizin kurar ve `sudo` yetkisinin nereden geldiğini görürsünüz.

| | |
|---|---|
| **Modül** | M01 — Linux Temelleri |
| **Seviye** | Seviye 0 |
| **Süre** | ~25 dk |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol) · `linux-lab` container'ı (kısmen) |
| **Gerekli yetki** | `sudo` yetkili normal kullanıcı (kullanıcı ve grup yönetimi root yetkisi ister) |
| **Öğrenci başına ortam** | Kendi lab makinesi. Paylaşımlı bir makinede yapılmaz (sistem genelinde kullanıcı ve grup oluşturur). |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-07) |

## Amaç

Bu lab sonunda:

- `/etc/passwd`, `/etc/group` ve `id` çıktısını **yorumlayabileceksiniz**.
- `useradd`, `passwd`, `groupadd`, `usermod -aG`, `gpasswd -d` ile kullanıcı ve grup **oluşturup değiştirebileceksiniz**.
- `su -` ile başka bir kullanıcı olarak **oturum açabileceksiniz**.
- Grup üyeliğine dayalı bir paylaşımlı dizin **kurabilecek** ve üyenin yazıp üye olmayanın yazamadığını **doğrulayabileceksiniz**.
- `sudo` yetkisinin `wheel` grubundan geldiğini **açıklayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** 20 dk · **Temizlik:** 3 dk + challenge (isteğe bağlı) 10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-01-02` tamamlandı (izin okuma); ders notunun 5.5 bölümünü okudunuz.
- [ ] Ön kontrol:

```bash
id
sudo -v && echo "sudo calisiyor"
getent passwd ogrenci1 ogrenci2 || echo "kullanicilar yok, devam edebilirsiniz"
getent group proje || echo "grup yok, devam edebilirsiniz"
ls -d /srv/proje 2>/dev/null || echo "dizin yok, devam edebilirsiniz"
```

**Açıklama:** `getent` kullanıcı ve grup veritabanını sorgular. Bu lab `ogrenci1`, `ogrenci2`, `proje` adlarını kullanır; ön kontrol bunların daha önce oluşturulmadığını doğrular. Herhangi biri zaten varsa önceki denemenin temizliğini yapın (bu labın Temizlik bölümü).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 lab makinesi (GCP VM, yerel VM) | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, 2026-12-07) | GCP VM'de kendi kullanıcınız Google'ın misafir ajanı (guest agent) tarafından yönetilir; bu labda kendi kullanıcınızı **değiştirmeyin** (özellikle grup üyeliklerini). |
| RHEL 9, AlmaLinux, Rocky Linux, CentOS Stream | DOCUMENTED (beklenen uyum) | Yok |
| WSL2 (RHEL) | DOCUMENTED (beklenen uyum) | `su -` davranışı doğrulanmalı |
| Ubuntu / Debian | DOCUMENTED (kısmen) | `sudo` grubu `wheel` değil `sudo`'dur; `useradd` varsayılan olarak ev dizini oluşturmaz (`-m` gerekir) |
| `linux-lab` container'ı | DOCUMENTED (kısmen) | Root olduğunuz için `su - ogrenci1` parola sormaz; gerçek oturum açma deneyimi yoktur. `useradd`, `passwd` komutlarının image'da bulunması doğrulanmalı. `sudo -u` yerine `runuser -u` kullanın. |

## Senaryo

Bir proje ekibine iki stajyer katılıyor. `ogrenci1` proje ekibinde, `ogrenci2` başka bir ekipte. Proje dosyaları `/srv/proje` dizininde duracak; yalnızca `proje` grubunun üyeleri bu dizine girip yazabilecek. Siz sistemin yöneticisi olarak hesapları açacak, dizini kuracak ve kuralın çalıştığını kanıtlayacaksınız.

Oluşturulacaklar: `proje` grubu; `ogrenci1` (grup üyesi) ve `ogrenci2` (üye değil) kullanıcıları ve ev dizinleri; `/srv/proje` dizini ve içindeki deneme dosyaları. Temizlikte hepsi kaldırılır.

```mermaid
flowchart LR
    O1[ogrenci1] -->|üye| G[(proje grubu)]
    O2[ogrenci2] -.->|üye değil| G
    G -->|rwx| D["/srv/proje<br/>drwxrwx--- root:proje"]
    O2 -.->|Permission denied| D
```

## Adımlar

### Adım 1 — Kendinizi tanıyın

```bash
id
grep "^$USER:" /etc/passwd
sudo -l | tail -n 3
```

**Açıklama:**

- `id` UID'nizi, birincil grubunuzu ve bütün ek gruplarınızı gösterir.
- `grep "^$USER:" /etc/passwd` kendi satırınızı bulur (`^` satır başı demektir). Yedi alanı ders notunun 5.5 bölümündeki şemayla karşılaştırın.
- `sudo -l` (list) `sudo` ile neler yapabileceğinizi gösterir.

`sudo` yetkinizin nereden geldiği, lab makinenizi nasıl edindiğinize bağlıdır. Aşağıda iki durumun örneği var; kendi çıktınızı hangisine benzediğine göre okuyun.

**Örnek çıktı (GCP VM — ana yol):**

```text
uid=1000(ogrenci) gid=1000(ogrenci) groups=1000(ogrenci),4(adm),...(google-sudoers)
ogrenci:x:1000:1000::/home/ogrenci:/bin/bash
User ogrenci may run the following commands on lab01:
    (ALL : ALL) NOPASSWD: ALL
```

GCP'de `gcloud compute ssh` ile bağlandığınızda Google'ın misafir ajanı (guest agent) sizin için bir kullanıcı oluşturur ve onu `google-sudoers` grubuna ekler. RHEL 10.3 GCP VM provasında (2026-12-07) ek gruplar `adm`, `video`, `google-sudoers`, `dip`, `docker`, `lxd`, `plugdev` idi ve kullanıcının birincil grubu GID `1000` değil `1005` almıştı (`1000`–`1004` numaralarını misafir ajanının grupları tutuyordu). `groups=` listesindeki ek grupların adı, sayısı ve GID numaraları sizde farklı olabilir; önemli olan `google-sudoers` grubunun listede bulunmasıdır. `NOPASSWD: ALL` "parola sormadan her komutu çalıştırabilir" demektir; bu yüzden GCP'de `sudo` sizden parola istemez (bu kullanıcının zaten bir parolası yoktur, giriş SSH anahtarıyla yapılır). Kuralın kendisini görün:

```bash
sudo cat /etc/sudoers.d/google_sudoers
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
%google-sudoers ALL=(ALL:ALL) NOPASSWD:ALL
```

**Açıklama:** `%google-sudoers` "google-sudoers grubunun üyeleri" demektir; `ALL=(ALL:ALL)` "her makinede, herhangi bir kullanıcı ve grup olarak", `NOPASSWD:ALL` "parola sormadan her komutu" anlamına gelir. `/etc/sudoers.d/` dizini, ana `/etc/sudoers` dosyasına eklenen ek kural dosyalarını tutar.

> **Not — OS Login:** GCP projenizde **OS Login** etkinse kullanıcı hesabınız ve `sudo` yetkiniz yerel gruplardan değil, Google Cloud IAM rollerinden gelir (yönetici yetkisi için "Compute OS Admin Login" rolü). Bu durumda `id` çıktınız yukarıdakinden farklı görünür; `sudo -l` yine yetkinizi gösterir.

**Örnek çıktı (yerel VM veya fiziksel makine):**

```text
uid=1000(ogrenci) gid=1000(ogrenci) groups=1000(ogrenci),10(wheel)
ogrenci:x:1000:1000::/home/ogrenci:/bin/bash
User ogrenci may run the following commands on lab01:
    (ALL) ALL
```

Kurulumda "yönetici" olarak işaretlenen kullanıcı `wheel` grubuna eklenir ve `sudo` yetkisi bu gruptan gelir. Kuralın kendisini görün:

```bash
sudo grep -E '^%wheel' /etc/sudoers
```

**Örnek çıktı:**

```text
%wheel	ALL=(ALL)	ALL
```

**Açıklama:** `%wheel` "wheel grubunun üyeleri" demektir; `ALL=(ALL) ALL` "her makinede, herhangi bir kullanıcı olarak, her komutu çalıştırabilir" anlamına gelir. Burada `NOPASSWD` olmadığı için `sudo` sizden **kendi** parolanızı ister. GCP VM'de de bu satır `/etc/sudoers` dosyasında bulunur; ama siz `wheel` grubunda olmadığınız için size uygulanmaz.

Bu dosyaları **yalnızca okuyoruz**; düzenlemek `visudo` ile yapılır ve M11'in konusudur.

### Adım 2 — Grup ve kullanıcıları oluşturun

```bash
sudo groupadd proje
sudo useradd ogrenci1
sudo useradd ogrenci2
sudo usermod -aG proje ogrenci1
```

**Açıklama:**

- `groupadd proje` yeni bir grup oluşturur.
- `useradd AD` yeni bir kullanıcı oluşturur. RHEL'de ev dizini (`/home/AD`) ve kullanıcıyla aynı adda özel bir grup otomatik oluşturulur.
- `usermod -aG proje ogrenci1` kullanıcıyı `proje` grubuna **ekler**. `-G` ek grup listesini belirtir; `-a` (append) mevcut ek grupları koruyarak ekleme yapar.

> **Dikkat:** `-a` olmadan `usermod -G proje KULLANICI` yazarsanız kullanıcının diğer bütün ek grupları (örneğin `wheel`) **silinir** ve yalnızca `proje` kalır. Bunu kendi kullanıcınıza yaparsanız `sudo` yetkinizi kaybedersiniz. Her zaman `-aG` yazın.

Sonucu inceleyin:

```bash
id ogrenci1
id ogrenci2
tail -n 2 /etc/passwd
grep '^proje:' /etc/group
ls -ld /home/ogrenci1 /home/ogrenci2
```

**Örnek çıktı:**

```text
uid=1001(ogrenci1) gid=1002(ogrenci1) groups=1002(ogrenci1),1001(proje)
uid=1002(ogrenci2) gid=1003(ogrenci2) groups=1003(ogrenci2)
ogrenci1:x:1001:1002::/home/ogrenci1:/bin/bash
ogrenci2:x:1002:1003::/home/ogrenci2:/bin/bash
proje:x:1001:ogrenci1
drwx------. 3 ogrenci1 ogrenci1 78 Dec  7 11:02 /home/ogrenci1
drwx------. 3 ogrenci2 ogrenci2 78 Dec  7 11:02 /home/ogrenci2
```

UID/GID numaraları sizde farklı olabilir (örneğin GCP'de misafir ajanının oluşturduğu gruplar bazı numaraları önceden almış olabilir). Bu örnekte sistemdeki tek normal kullanıcı UID/GID `1000` almıştır; komutlar sırayla çalıştığı için önce `proje` grubu GID `1001`'i alır, ardından `ogrenci1` UID `1001`'i ve (1001 dolu olduğu için) özel grubu GID `1002`'yi, `ogrenci2` ise UID `1002` ve GID `1003`'ü alır. `/etc/group` satırının son alanı grubun ek üyeleridir. Ev dizinleri `700`'dür: kullanıcılar birbirinin ev dizinine giremez.

### Adım 3 — Parola belirleyin

`ogrenci1` için bir parola belirleyin. Komut parolayı iki kez sorar; yazdığınız karakterler ekranda **görünmez**, bu normaldir.

```bash
sudo passwd ogrenci1
```

**Açıklama:** `passwd KULLANICI` (root olarak) başka bir kullanıcının parolasını belirler. Parola özeti `/etc/shadow` dosyasına yazılır; bu dosyayı yalnızca root okuyabilir.

> **Uyarı:** Yalnızca bu lab için kısa ömürlü bir parola seçin ve **başka hiçbir yerde kullandığınız bir parolayı yazmayın**. Parolayı notlarınıza, ekran görüntüsüne veya bir dosyaya yazmayın. Kullanıcı labın sonunda silinecek. Çok basit bir parola seçerseniz `passwd` "BAD PASSWORD" uyarısı verebilir; root olarak yine de kabul eder.

```bash
sudo grep '^ogrenci1:' /etc/shadow | cut -d ':' -f 1,3
sudo grep '^ogrenci2:' /etc/shadow | cut -d ':' -f 1,2
```

**Açıklama:** İlk komut yalnızca kullanıcı adını ve parolanın son değiştirildiği günü (1970'ten bu yana gün sayısı) gösterir; parola özetini ekrana basmıyoruz. İkinci komut `ogrenci2`'nin parola alanını gösterir: `!!` veya `!` parola belirlenmemiş, hesabın parolayla giriş için kilitli olduğu anlamına gelir.

### Adım 4 — Gerçek oturum açma: `su -`

```bash
su - ogrenci1
```

Parola sorulduğunda Adım 3'te belirlediğiniz parolayı girin. Prompt değişir. `ogrenci1` olarak şunları çalıştırın:

```bash
whoami
pwd
id
ls /home/ogrenci2
sudo -v
```

**Örnek çıktı (UID/GID numaraları Adım 2'deki örnekle uyumlu; mesaj metinleri RHEL 10.3 GCP VM provasından, 2026-12-07):**

```text
ogrenci1
/home/ogrenci1
uid=1001(ogrenci1) gid=1002(ogrenci1) groups=1002(ogrenci1),1001(proje) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
ls: cannot open directory '/home/ogrenci2': Permission denied
Sorry, user ogrenci1 may not run sudo on lab01.
```

**Açıklama:** `su -` (substitute user) hedef kullanıcının parolasını ister ve `-` sayesinde onun tam oturum ortamını açar (ev dizini, değişkenler). `ogrenci1` başka birinin ev dizinine giremez ve `wheel` grubunda olmadığı için `sudo` kullanamaz. RHEL 10.3'teki `sudo` 1.9.17, `sudo -v` için **parola sormadan** doğrudan reddeder (son satırdaki makine adı sizde farklıdır). `ogrenci1` gerçek bir komut denerse (`sudo whoami`) önce kısa bir uyarı metni ve `[sudo] password for ogrenci1:` sorusu gelir; parolayı girince `ogrenci1 is not in the sudoers file.` mesajı görünür. `id` çıktısındaki `context=...` SELinux bilgisidir (M11).

`ogrenci1` oturumundan çıkın ve kendi kullanıcınıza dönün:

```bash
exit
whoami
```

Beklenen: Kendi kullanıcı adınız.

> **`linux-lab` container'ında:** Root olduğunuz için `su - ogrenci1` parola sormaz. Bu adımı gözlem amaçlı yapın; gerçek oturum açma deneyimi için RHEL lab makinesi gerekir.

### Adım 5 — Paylaşımlı proje dizini

```bash
sudo mkdir /srv/proje
sudo chgrp proje /srv/proje
sudo chmod 770 /srv/proje
ls -ld /srv/proje
```

**Açıklama:** Dizini root oluşturur ve sahibi root kalır. `chgrp proje` dizinin grubunu `proje` yapar. `770` = sahip (root) ve grup (`proje`) her şeyi yapabilir; diğerleri hiçbir şey yapamaz (giremez bile).

**Örnek çıktı:**

```text
drwxrwx---. 2 root proje 6 Dec  7 11:10 /srv/proje
```

### Adım 6 — Kuralı test edin

`sudo -u KULLANICI KOMUT` ile komutları bu kullanıcılar adına çalıştırın (parola sormaz; siz yöneticisiniz):

```bash
sudo -u ogrenci1 touch /srv/proje/ogrenci1-notu.txt
sudo -u ogrenci2 touch /srv/proje/ogrenci2-notu.txt
sudo ls -l /srv/proje
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
touch: cannot touch '/srv/proje/ogrenci2-notu.txt': Permission denied
total 0
-rw-r--r--. 1 ogrenci1 ogrenci1 0 Dec  7 11:12 ogrenci1-notu.txt
```

**Açıklama:** `ogrenci1` `proje` grubunun üyesi olduğu için grup hakları (`rwx`) uygulandı. `ogrenci2` ne sahip ne grup üyesi; "diğerleri" hakları (`---`) uygulandı. Son komutta `sudo ls` kullandık, çünkü siz de `proje` grubunda değilsiniz ve dizine giremezsiniz.

Dikkat edin: oluşan dosyanın grubu `proje` değil, `ogrenci1`'in kendi grubudur. Diğer ekip üyeleri bu dosyayı düzenlemek isteyince sorun çıkar. Bunun çözümü challenge'da.

### Adım 7 — Üyelik ekleme ve çıkarma

`ogrenci2`'yi gruba ekleyip tekrar deneyin, sonra çıkarın:

```bash
sudo usermod -aG proje ogrenci2
sudo -u ogrenci2 touch /srv/proje/ogrenci2-notu.txt && echo "ogrenci2 yazabildi"
sudo gpasswd -d ogrenci2 proje
sudo -u ogrenci2 touch /srv/proje/ogrenci2-ikinci.txt || echo "ogrenci2 artik yazamiyor"
```

**Açıklama:** `gpasswd -d KULLANICI GRUP` kullanıcıyı gruptan çıkarır. `sudo -u` her çalıştırmada kullanıcının güncel gruplarını yeniden okur; bu yüzden değişiklik hemen etkili olur.

> **Dikkat:** Gerçek bir oturumda durum farklıdır: grup üyeliği **oturum açılırken** okunur. Bir kullanıcı oturumu açıkken gruba eklenirse, kendi `id` çıktısında yeni grubu görmek için oturumu kapatıp yeniden açması gerekir. `id KULLANICI` ise dosyadaki güncel durumu hemen gösterir.

### Adım 8 — `sudo` iz bırakır

Az önce yaptığınız `sudo` işlemlerinin kaydına bakın:

```bash
sudo journalctl _COMM=sudo -n 5 --no-pager
```

**Açıklama:** `journalctl _COMM=sudo` journal'da `sudo` programının yazdığı kayıtları süzer; `-n 5` son 5 kaydı gösterir; `--no-pager` çıktıyı sayfalamadan basar. Her satırda kimin, hangi dizinde, hangi kullanıcı olarak, hangi komutu çalıştırdığı yazar. Aynı kayıtlar `/var/log/secure` dosyasında da bulunabilir (`rsyslog` kuruluysa). Journal'ı LAB-01-05'te ayrıntılı göreceksiniz.

**Örnek çıktı:**

```text
Dec 07 11:14:02 lab01 sudo[5123]:  ogrenci : TTY=pts/0 ; PWD=/home/ogrenci ; USER=root ; COMMAND=/usr/bin/gpasswd -d ogrenci2 proje
...
```

## Doğrulama

```bash
id ogrenci1
id ogrenci2
ls -ld /srv/proje
sudo -u ogrenci1 touch /srv/proje/dogrulama-1.txt && echo "UYE: yazabildi"
sudo -u ogrenci2 touch /srv/proje/dogrulama-2.txt || echo "UYE DEGIL: yazamadi"
```

Beklenen:

| Kontrol | Beklenen |
|---|---|
| `id ogrenci1` | `groups=` içinde `proje` var |
| `id ogrenci2` | `groups=` içinde `proje` yok |
| `ls -ld /srv/proje` | `drwxrwx---` ve `root proje` |
| `ogrenci1` yazma | `UYE: yazabildi` |
| `ogrenci2` yazma | `Permission denied` ve `UYE DEGIL: yazamadi` |
| Adım 4 | `su - ogrenci1` ile parola sorularak oturum açıldı |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `useradd: user 'ogrenci1' already exists` | Önceki denemenin temizliği yapılmadı | Temizlik bölümünü çalıştırıp baştan başlayın |
| `su: Authentication failure` | Parola yanlış ya da `ogrenci1` için parola belirlenmedi | `sudo passwd ogrenci1` ile tekrar belirleyin; büyük-küçük harf ve klavye düzenine dikkat |
| `usermod: group 'proje' does not exist` | Grup oluşturulmadan üyelik verildi | Önce `sudo groupadd proje` |
| Kullanıcı gruba eklendi ama oturumunda erişemiyor | Grup üyeliği oturum açılışında okunur | Kullanıcı oturumu kapatıp yeniden açmalı; `id KULLANICI` ile dosyadaki durumu kontrol edin |
| Kendi `sudo` yetkimi kaybettim | `usermod -G` (`-a` olmadan) kendi kullanıcınıza uygulandı | Root erişimi olan başka bir yoldan (`linux-lab`'de root, VM konsolu, eğitmen) `usermod -aG wheel KULLANICI`. GCP VM'de kılavuzdaki yeniden bağlanma yolunu kullanın. |
| `sudo` olmadan `ls /srv/proje` "Permission denied" veriyor | Siz `proje` grubunda değilsiniz | Beklenen davranış; `sudo ls` kullanın |
| `userdel: user ogrenci1 is currently used by process ...` | `ogrenci1` oturumu hâlâ açık | `su -` oturumundan `exit` ile çıkın; gerekirse `sudo pkill -u ogrenci1` |

## Temizlik

> **Uyarı (yıkıcı işlem):** Aşağıdaki komutlar `ogrenci1` ve `ogrenci2` kullanıcılarını **ev dizinleriyle birlikte**, `proje` grubunu ve `/srv/proje` dizinini kalıcı olarak siler. Kullanıcı adlarını yazarken dikkat edin; kendi kullanıcınızı yazmayın.

```bash
sudo rm -rf /srv/proje
sudo userdel -r ogrenci1
sudo userdel -r ogrenci2
sudo groupdel proje
```

**Açıklama:** Önce dizini sileriz; böylece sahibi silinmiş kullanıcı olan "sahipsiz" dosyalar kalmaz. `userdel -r` kullanıcıyı ev dizini ve posta kutusuyla birlikte siler; kullanıcının özel grubu (`ogrenci1` grubu) da otomatik silinir. `userdel` "mail spool ... not found" uyarısı verebilir; zararsızdır (RHEL 10.3 provasında `/var/spool/mail/ogrenci1` vardı ve uyarı çıkmadı). Son olarak `proje` grubunu sileriz.

**Temizliği doğrulama:**

```bash
getent passwd ogrenci1 ogrenci2 || echo "kullanicilar silindi"
getent group proje ogrenci1 ogrenci2 || echo "gruplar silindi"
ls -d /srv/proje /home/ogrenci1 /home/ogrenci2
```

Beklenen: `kullanicilar silindi`, `gruplar silindi`; `ls` her üç yol için "No such file or directory".

## Challenge

Temizlikten **önce** yapın.

1. `/srv/proje` dizininde oluşturulan **yeni** dosyaların, oluşturan kullanıcının grubu yerine otomatik olarak `proje` grubunu almasını sağlayın. `ogrenci1` ile yeni bir dosya oluşturup `ls -l` ile kanıtlayın.
2. Sistemde sahibi `ogrenci1` olan **bütün** dosyaları tek bir komutla bulun (hata mesajları ekranı doldurmasın).
3. Düşünün ve notlarınıza yazın: `userdel` komutunu `-r` olmadan çalıştırsaydınız ne kalırdı ve `ls -l` bu kalıntıları nasıl gösterirdi?

**İpucu 1:** Ders notunun 5.4 bölümündeki "Özel izinler" kutusu. Dizinin grup üçlüsüne eklenen bir harf; `chmod g+?`.
**İpucu 2:** `find /` ile `-user` seçeneği; erişilemeyen dizinlerin hata mesajlarını `2>/dev/null` ile atabilirsiniz.
**İpucu 3:** Dosyalar sahibin adını değil UID numarasını saklar.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–3 ~8 dk, Adım 4 ~4 dk, Adım 5–7 ~8 dk, Adım 8 ~2 dk.
- **Takılma noktaları:** Parola yazarken ekranda bir şey görünmemesi ("klavyem bozuk"); `su -` sonrası hangi kullanıcıda olduğunu unutma (prompt'a baktırın); `-aG` yerine `-G`.
- **Kritik uyarı:** Öğrencilerin **kendi** kullanıcılarına `usermod -G` uygulamamalarını açıkça söyleyin. GCP VM'de bu, `sudo` erişimini kaybettirebilir ve kurtarma zaman alır.
- "Neden her şeyi root ile yapmıyoruz?" sorusunu Adım 8'deki `sudo` kaydıyla bağlayın: iz bırakmak ve en az yetki.
- `linux-lab` kullananlarda Adım 4 anlamsızdır; bu öğrencileri bir RHEL makinesi olan arkadaşıyla eşleştirmeyi düşünün.
- Paylaşımlı sınıf makinesinde bu lab yapılmaz: aynı adlı kullanıcılar çakışır. Her öğrencinin kendi VM'i olmalı.
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-07) |
| Tarih | 2026-12-07 |
| Ortam | RHEL 10.3 GCP VM (prova); sahibin çalıştırması bekleniyor |
| Ürün sürümleri | RHEL 10.3, `sudo` 1.9.17 |
| Kanıt | `evidence/LAB-01-03.md` (VM provası: `id`, `sudo -l`, `google_sudoers`, `sudo` ret mesajları) |
| Açık engeller | Yerel VM'deki `wheel` yolu denenmedi; `linux-lab`'de `useradd`/`passwd` varlığı — doğrulanmalı |

## Kaynaklar

- `useradd(8)`, `usermod(8)`, `userdel(8)`, `groupadd(8)`, `gpasswd(1)`, `passwd(1)`, `su(1)`, `sudo(8)`, `sudoers(5)`, `passwd(5)`, `group(5)`, `shadow(5)`: lab makinesinde `man KOMUT`; çevrimiçi <https://man7.org/linux/man-pages/> (2026-12-07)
- Google Cloud, "Troubleshooting the sudoers file" (`/etc/sudoers.d/google_sudoers`): <https://docs.cloud.google.com/compute/docs/troubleshooting/troubleshooting-sudoers-file> (2026-12-07)
- Google Cloud, "Guest agent functions" (kullanıcı oluşturma, `google-sudoers`, OS Login): <https://docs.cloud.google.com/compute/docs/images/guest-agent-functions> (2026-12-07)
- RHEL 10 belgeleri — kullanıcı ve grup yönetimi başlıkları: <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10> (2026-12-07; ilgili kılavuz sayfası adı doğrulanmalı)
