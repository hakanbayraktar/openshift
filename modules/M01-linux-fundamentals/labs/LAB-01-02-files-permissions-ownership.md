# LAB-01-02 — Dosyalar, İzinler ve Sahiplik

Bu labda dosya ve dizinleri oluşturur, kopyalar, taşır, arar, arşivler ve bağlar; ardından izinleri okuyup `chmod`, `chown` ve `umask` ile değiştirir, bir betiği yalnızca sahibinin çalıştırabileceği hale getirirsiniz.

| | |
|---|---|
| **Modül** | M01 — Linux Temelleri |
| **Seviye** | Seviye 0 |
| **Süre** | ~40 dk |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol) · `linux-lab` container'ı (yedek yol, kısıtlı) |
| **Gerekli yetki** | Normal kullanıcı + `sudo` (Adım 9 ve 10'da) |
| **Öğrenci başına ortam** | Kendi lab makinesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-07) |

## Amaç

Bu lab sonunda:

- Dosya ve dizinleri **oluşturabilecek, kopyalayabilecek, taşıyabilecek, silebilecek**; joker karakterler ve `find` ile **bulabileceksiniz**.
- `tar` ile bir arşiv **oluşturup açabilecek**, sabit ve sembolik bağ **oluşturabileceksiniz**.
- `nano` ile bir dosyayı **düzenleyebilecek**, `vi`'dan **çıkabileceksiniz**.
- `ls -l` çıktısındaki izinleri **yorumlayabilecek**, `chmod` (sembolik ve sekizlik), `chown` ve `umask` ile **değiştirebileceksiniz**.
- Bir betiğin yalnızca sahibince çalıştırılabildiğini **doğrulayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** 35 dk · **Temizlik:** 3 dk + challenge (isteğe bağlı) 10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-01-01` tamamlandı; ders notunun 5.3 ve 5.4 bölümlerini okudunuz.
- [ ] Lab makinesinde bir shell açtınız.
- [ ] Ön kontrol:

```bash
whoami
sudo -v && echo "sudo calisiyor"
command -v nano || echo "nano kurulu degil"
```

Beklenen: Kullanıcı adınız; `sudo calisiyor`; `nano`'nun yolu (`/usr/bin/nano`). GCP'deki RHEL 10.3 image'ında `nano` kurulu gelmez (yalnızca `vi`/`vim` vardır); `nano kurulu degil` yazıyorsa şimdi kurun (paket yönetimini LAB-01-04'te ayrıntılı göreceksiniz):

```bash
sudo dnf install -y nano
```

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 lab makinesi (GCP VM, yerel VM, WSL2) | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, 2026-12-07) | GCP image'ında `nano` kurulu gelmez (ön kontroldeki kurulum komutu) |
| RHEL 9, AlmaLinux, Rocky Linux, CentOS Stream | DOCUMENTED (beklenen uyum) | `umask` varsayılanı farklı olabilir; lab bunu kendi sisteminizde ölçmenizi ister |
| Ubuntu / Debian | DOCUMENTED (beklenen uyum) | Ev dizini izni `750` veya `755` olabilir; `nano` kurulumu `sudo apt install nano` |
| `linux-lab` container'ı | DOCUMENTED (kısıtlı) | Root olduğunuz için izin denetimleri size uygulanmaz. Adım 9'da `sudo -u nobody` yerine `runuser -u nobody --` kullanın; Adım 10 (root dosyası) anlamını yitirir, okuyup geçin. `runuser` ve `nobody` kullanıcısının image'da bulunması doğrulanmalı. |

## Senaryo

Bir ekip arkadaşınız size bir rapor klasörü ve küçük bir bakım betiği bıraktı. Klasörü düzenleyecek, yedekleyecek ve betiği **yalnızca sizin** çalıştırabileceğiniz şekilde koruyacaksınız. Sonra "sudo ile oluşturulan dosya" tuzağını ve yeni dosyaların varsayılan iznini göreceksiniz.

Oluşturulacaklar: `~/izin-lab` dizini ve içindeki dosyalar, bir arşiv, iki bağ, bir betik; `/tmp/izin-test` dizini. Temizlikte hepsi kaldırılır.

## Adımlar

### Adım 1 — Çalışma dizini ve dosyalar

```bash
mkdir -p ~/izin-lab/belgeler
cd ~/izin-lab
echo "Ocak raporu" > belgeler/rapor1.txt
echo "Subat raporu" > belgeler/rapor2.txt
echo "Ek rapor" > belgeler/raporA.txt
echo "Toplanti notlari" > belgeler/notlar.txt
ls -l belgeler
```

**Açıklama:** `echo "metin" > dosya` metni yeni bir dosyaya yazar. `ls -l belgeler` dizinin içini uzun biçimde listeler.

Kopyalama, taşıma ve yeniden adlandırma:

```bash
cp belgeler/rapor1.txt rapor1-kopya.txt
mv rapor1-kopya.txt belgeler/rapor1-eski.txt
cp -r belgeler belgeler-yedek
ls
ls belgeler belgeler-yedek
```

**Açıklama:** `cp KAYNAK HEDEF` dosya kopyalar. `mv` hem taşır hem ad değiştirir; burada ikisini birden yaptık. Dizin kopyalamak için `cp -r` (recursive) gerekir; `-r` olmadan `cp` "omitting directory" der.

Joker karakterleri önce `ls` ile deneyin:

```bash
ls belgeler/*.txt
ls belgeler/rapor?.txt
ls belgeler/rapor[12].txt
```

**Açıklama:** `*` sıfır veya daha çok karakterle, `?` tam bir karakterle, `[12]` yalnızca `1` veya `2` ile eşleşir. `rapor?.txt` kalıbı `rapor1-eski.txt`'yi **seçmez**, çünkü `?` tek karakterdir.

**Örnek çıktı (son komut):**

```text
belgeler/rapor1.txt  belgeler/rapor2.txt
```

Yedek dizinini silin:

```bash
ls -d belgeler-yedek
rm -r belgeler-yedek
```

> **Uyarı (yıkıcı işlem):** `rm -r` dizini içindekilerle birlikte siler; geri dönüşüm kutusu yoktur. Önce `ls -d` ile neyi sileceğinizi gördünüz. Bu alışkanlığı koruyun.

### Adım 2 — Dosya okuma: `cat`, `less`, `head`, `tail -f`

```bash
cat belgeler/rapor1.txt
head -n 3 /etc/services
tail -n 3 /etc/services
less /etc/services
```

**Açıklama:** `cat` kısa dosyalar içindir. `head`/`tail -n N` ilk/son N satırı gösterir. `less` uzun dosyaları sayfa sayfa açar: boşluk ileri, `b` geri, `/http` arama, `q` çıkış.

Canlı log izlemeyi deneyin. Önce arka planda her 2 saniyede bir dosyaya satır ekleyen küçük bir döngü başlatın, sonra dosyayı izleyin:

```bash
(for i in 1 2 3 4 5; do echo "satir $i $(date +%T)"; sleep 2; done >> canli.log) &
tail -f canli.log
```

**Açıklama:** Parantez içindeki döngü 5 kez bir satır yazar ve 2 saniye bekler; sondaki `&` onu arka planda çalıştırır. `tail -f` (follow) dosyanın sonuna eklenen satırları geldikçe gösterir. 10 saniye kadar izleyin, ardından `Ctrl+C` ile `tail`'i durdurun. Döngü kendiliğinden biter.

**Örnek çıktı:**

```text
satir 1 10:15:02
satir 2 10:15:04
satir 3 10:15:06
^C
```

### Adım 3 — `find` ile arama

```bash
find ~/izin-lab -name '*.txt'
find ~/izin-lab -type d
find ~/izin-lab -type f -mmin -30
find /etc -maxdepth 1 -name '*.conf' | head -n 5
```

**Açıklama:** `find YOL KOŞULLAR`. `-name 'kalıp'` ada göre (kalıbı **tek tırnak** içine yazın, yoksa shell `*`'ı önce kendisi açar); `-type d` yalnızca dizinler, `-type f` yalnızca dosyalar; `-mmin -30` son 30 dakikada değişenler; `-maxdepth 1` yalnızca ilk düzey.

### Adım 4 — Arşivleme ve bağlar

`belgeler` dizinini arşivleyin, içeriğini listeleyin ve başka bir yerde açın:

```bash
cd ~/izin-lab
tar -czf belgeler.tar.gz belgeler
ls -lh belgeler.tar.gz
tar -tzf belgeler.tar.gz
mkdir acilan
tar -xzf belgeler.tar.gz -C acilan
find acilan | sort
```

**Açıklama:** `-c` oluştur, `-z` gzip ile sıkıştır, `-f` arşiv dosyası adı. `-t` içeriği açmadan listeler, `-x` açar. `-C DİZİN` arşivi o dizine açar. Arşiv `belgeler/...` yollarını saklar; bu yüzden `acilan/belgeler/...` oluşur.

Şimdi bağları deneyin:

```bash
ln -s belgeler/rapor2.txt son-rapor
ln belgeler/notlar.txt notlar-sabit
ls -li son-rapor notlar-sabit belgeler/notlar.txt belgeler/rapor2.txt
cat son-rapor
```

**Açıklama:** `ln -s HEDEF AD` sembolik bağ, `ln HEDEF AD` sabit bağ oluşturur. `ls -li` en başta **inode** numarasını gösterir: sabit bağ ile asıl dosyanın inode'u **aynıdır** (aynı içerik, iki ad); sembolik bağın inode'u farklıdır ve satırı `l` ile başlayıp `son-rapor -> belgeler/rapor2.txt` biçiminde görünür.

**Örnek çıktı:**

```text
1052170 -rw-r--r--. 2 ogrenci ogrenci 17 Dec  7 10:12 belgeler/notlar.txt
1052169 -rw-r--r--. 1 ogrenci ogrenci 13 Dec  7 10:12 belgeler/rapor2.txt
1052170 -rw-r--r--. 2 ogrenci ogrenci 17 Dec  7 10:12 notlar-sabit
1052175 lrwxrwxrwx. 1 ogrenci ogrenci 19 Dec  7 10:20 son-rapor -> belgeler/rapor2.txt
Subat raporu
```

Hedefi kaldırınca ne olduğunu görün:

```bash
mv belgeler/rapor2.txt belgeler/rapor2.gecici
cat son-rapor
mv belgeler/rapor2.gecici belgeler/rapor2.txt
cat son-rapor
```

**Açıklama:** Hedef yerinde olmadığında sembolik bağ "kırık" kalır ve `cat` "No such file or directory" der. Hedef geri gelince bağ yeniden çalışır; çünkü bağ yalnızca bir **yol** saklar.

### Adım 5 — `nano` ile düzenleme ve `vi`'dan çıkış

```bash
nano belgeler/notlar.txt
```

Dosyanın sonuna `Karar: yedekler her cuma alinacak` satırını ekleyin. `Ctrl+O`, ardından `Enter` ile kaydedin; `Ctrl+X` ile çıkın. Sonucu kontrol edin:

```bash
cat belgeler/notlar.txt
cat notlar-sabit
```

**Açıklama:** İki komut da aynı iki satırı gösterir; sabit bağ aynı içeriğe ikinci bir ad olduğu için değişiklik ikisinde de görünür.

Şimdi bilerek `vi`'yı açıp çıkmayı deneyin:

```bash
vi belgeler/vi-denemesi.txt
```

Ekranda `~` işaretleriyle dolu bir sayfa açılır. Çıkmak için: `Esc` tuşuna basın, `:q!` yazın, `Enter`. Dosya oluşturulmaz, çünkü kaydetmeden çıktınız.

```bash
ls belgeler/vi-denemesi.txt
```

Beklenen: "No such file or directory".

### Adım 6 — İzinleri okuyun

```bash
cd ~/izin-lab
ls -l belgeler
stat -c '%A %a %U:%G %n' belgeler/rapor1.txt belgeler
ls -ld ~
```

**Açıklama:** `stat -c BİÇİM` dosya bilgisini istediğiniz biçimde yazar: `%A` izin harfleri, `%a` sekizlik izin, `%U` sahip, `%G` grup, `%n` ad. `ls -ld ~` ev dizininizin **kendi** iznini gösterir.

**Örnek çıktı:**

```text
-rw-r--r-- 644 ogrenci:ogrenci belgeler/rapor1.txt
drwxr-xr-x 755 ogrenci:ogrenci belgeler
drwx------. 9 ogrenci ogrenci 4096 Dec  7 10:20 /home/ogrenci
```

Kendinize sorun: `rapor1.txt` için sahibiniz ne yapabilir, grup ne yapabilir, diğerleri ne yapabilir? Ev dizininiz `drwx------` ise başka bir kullanıcı `rapor1.txt`'yi okuyabilir mi? (Cevap Adım 9'da.)

> **Not:** Değerler sizde farklı olabilir; özellikle yeni dosyaların izni `umask` değerinize bağlıdır (Adım 11). Dizinin sahibi ve grubu kullanıcı adınızdır, çünkü RHEL her kullanıcı için aynı adda bir grup oluşturur.

### Adım 7 — `chmod`: sembolik ve sekizlik

```bash
chmod g+w belgeler/rapor1.txt
stat -c '%A %a %n' belgeler/rapor1.txt
chmod o-r belgeler/rapor1.txt
stat -c '%A %a %n' belgeler/rapor1.txt
chmod 640 belgeler/rapor1.txt
stat -c '%A %a %n' belgeler/rapor1.txt
chmod 600 belgeler/notlar.txt
stat -c '%A %a %n' belgeler/notlar.txt
```

**Açıklama:** Sembolik biçimde `u` sahip, `g` grup, `o` diğerleri, `a` hepsi; `+` ekle, `-` çıkar, `=` eşitle. Sekizlik biçimde her basamak bir üçlüdür (`r=4`, `w=2`, `x=1`): `640` = sahip `rw-`, grup `r--`, diğerleri `---`.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; başlangıç `644`):**

```text
-rw-rw-r-- 664 belgeler/rapor1.txt
-rw-rw---- 660 belgeler/rapor1.txt
-rw-r----- 640 belgeler/rapor1.txt
-rw------- 600 belgeler/notlar.txt
```

### Adım 8 — Betik ve çalıştırma izni

Küçük bir betik oluşturun:

```bash
cat > betik.sh <<'EOF'
#!/bin/bash
# Prints who runs this script and from where.
echo "Bu betigi calistiran kullanici: $(whoami)"
echo "Calisma dizini: $(pwd)"
EOF
ls -l betik.sh
```

**Açıklama:** `cat > dosya <<'EOF' ... EOF` (here-document) iki `EOF` satırı arasındaki metni olduğu gibi dosyaya yazar. `'EOF'` tek tırnaklı olduğu için içerideki `$(whoami)` şimdi değil, betik çalışırken açılır. İlk satırdaki `#!/bin/bash` dosyanın `bash` ile çalıştırılacağını söyler.

Çalıştırmayı deneyin:

```bash
./betik.sh
```

**Örnek çıktı:**

```text
bash: ./betik.sh: Permission denied
```

Dosyada çalıştırma (`x`) izni yok. Yalnızca sahibe verin ve tekrar deneyin:

```bash
chmod u+x betik.sh
./betik.sh
chmod 700 betik.sh
stat -c '%A %a %U:%G %n' betik.sh
```

**Örnek çıktı:**

```text
Bu betigi calistiran kullanici: ogrenci
Calisma dizini: /home/ogrenci/izin-lab
-rwx------ 700 ogrenci:ogrenci betik.sh
```

`700` = sahip okuyabilir, yazabilir, çalıştırabilir; grup ve diğerleri hiçbir şey yapamaz.

### Adım 9 — Başka bir kullanıcı çalıştırabilir mi?

Linux'ta her sistemde bulunan, hiçbir yetkisi olmayan `nobody` kullanıcısıyla deneyeceğiz. `sudo -u KULLANICI KOMUT` bir komutu o kullanıcı olarak çalıştırır.

Önce ev dizininizdeki betiği deneyin:

```bash
sudo -u nobody ~/izin-lab/betik.sh
```

**Örnek çıktı:**

```text
sudo: unable to execute /home/ogrenci/izin-lab/betik.sh: Permission denied
```

RHEL 10.3'te mesaj tam olarak yukarıdaki gibidir. Başka sürümlerde metin değişebilir; örneğin `sudo: /home/ogrenci/izin-lab/betik.sh: Permission denied` biçiminde de görünebilir. Önemli olan sondaki `Permission denied` ifadesidir.

Bu ret iki nedenle olabilir: betiğin izni `700` **ve** ev dizininiz `700` (yol üzerindeki bir dizinde `x` izni yok). Hangisinin etkili olduğunu ayırmak için betiği herkesin girebildiği bir dizine kopyalayın:

```bash
mkdir /tmp/izin-test
chmod 755 /tmp/izin-test
cp -p betik.sh /tmp/izin-test/
cd /tmp/izin-test
ls -ld /tmp/izin-test
ls -l betik.sh
sudo -u nobody /tmp/izin-test/betik.sh
```

**Açıklama:** `cp -p` (preserve) izinleri ve zamanları koruyarak kopyalar; kopya da `700` olur. Dizin `755` olduğu için `nobody` dizine girebilir ama betik `700` olduğu için çalıştıramaz. `cd /tmp/izin-test` ile `nobody`'nin de erişebildiği bir dizine geçtik; böylece "Çalışma dizini" satırı `nobody`'nin gerçekten girebildiği bir yeri gösterir. Ev dizininizdeyken çalıştırsaydınız betik yine çalışır, ama "Çalışma dizini" satırında `nobody`'nin giremediği ev dizininiz görünürdü (RHEL 10.3'te ek bir uyarı çıkmaz).

**Örnek çıktı (son komut):**

```text
sudo: unable to execute /tmp/izin-test/betik.sh: Permission denied
```

Şimdi diğerlerine okuma ve çalıştırma izni verin ve tekrar deneyin:

```bash
chmod 755 /tmp/izin-test/betik.sh
sudo -u nobody /tmp/izin-test/betik.sh
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
Bu betigi calistiran kullanici: nobody
Calisma dizini: /tmp/izin-test
```

Çalışma dizinine geri dönün:

```bash
cd ~/izin-lab
```

> **Not:** Betiği çalıştırmak için `x` iznine ek olarak `r` izni de gerekir; çünkü `bash` betiğin içindeki satırları **okumak** zorundadır. Yalnızca `x` verilmiş (`711`) bir betiği başka kullanıcı çalıştıramaz. `sudo` çalışma dizinini değiştirmez; "Çalışma dizini" satırı komutu çalıştırdığınız dizindir.

> **`linux-lab` container'ında:** `sudo -u nobody` yerine `runuser -u nobody -- /tmp/izin-test/betik.sh` yazın. Root olarak çalışırken `chmod 700` dosyayı **sizden** korumaz; izin testlerini her zaman normal bir kullanıcıyla yapın.

### Adım 10 — `sudo` ile oluşturulan dosya ve `chown`

```bash
cd ~/izin-lab
sudo touch kok-dosyasi.txt
ls -l kok-dosyasi.txt
echo "deneme" >> kok-dosyasi.txt
```

**Örnek çıktı:**

```text
-rw-r--r--. 1 root root 0 Dec  7 10:31 kok-dosyasi.txt
bash: kok-dosyasi.txt: Permission denied
```

**Açıklama:** `sudo` ile çalışan `touch` root olarak çalıştı; dosyanın sahibi root oldu. Siz sahip değilsiniz, grupta da değilsiniz; "diğerleri" olarak yalnızca `r` hakkınız var.

Sahipliği size geri verin:

```bash
sudo chown "$USER":"$USER" kok-dosyasi.txt
ls -l kok-dosyasi.txt
echo "deneme" >> kok-dosyasi.txt
cat kok-dosyasi.txt
```

**Açıklama:** `chown SAHİP:GRUP DOSYA` sahibi ve grubu birlikte değiştirir. Bir dosyanın sahibini değiştirmek root yetkisi ister; bu yüzden `sudo`. `"$USER"` sizin kullanıcı adınızdır.

### Adım 11 — `umask`: yeni dosyaların varsayılan izni

```bash
umask
touch varsayilan.txt
mkdir varsayilan-dizin
stat -c '%a %n' varsayilan.txt varsayilan-dizin
```

**Açıklama:** `umask` yeni dosyalardan **kaldırılacak** izinleri gösterir. Dosyalar `666`'dan, dizinler `777`'den başlar; `umask` `0022` ise sonuç `644` ve `755`, `0002` ise `664` ve `775` olur. Sizin değerinizi not edin. (GCP'deki RHEL 10.3 image'ında normal kullanıcı için ölçülen değer `0022`'dir: `644 varsayilan.txt`, `755 varsayilan-dizin`.)

Geçici olarak daha sıkı bir `umask` ile dosya oluşturun:

```bash
(umask 077; touch gizli.txt; mkdir gizli-dizin)
stat -c '%a %n' gizli.txt gizli-dizin
umask
```

**Açıklama:** Parantez `( ... )` içindeki komutlar ayrı bir alt shell'de çalışır; `umask 077` yalnızca orada geçerlidir ve ana shell'inizin `umask`'ı değişmez (son `umask` komutu bunu kanıtlar). `077` grup ve diğerlerinden her şeyi kaldırır: dosya `600`, dizin `700`.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
600 gizli.txt
700 gizli-dizin
0022
```

## Doğrulama

```bash
cd ~/izin-lab
stat -c '%a %U:%G %n' belgeler/rapor1.txt belgeler/notlar.txt betik.sh gizli.txt gizli-dizin kok-dosyasi.txt
ls -l son-rapor
tar -tzf belgeler.tar.gz | sort
chmod 700 /tmp/izin-test/betik.sh
(cd /tmp/izin-test && sudo -u nobody ./betik.sh); echo "cikis kodu: $?"
./betik.sh
```

Beklenen:

| Kontrol | Beklenen |
|---|---|
| `belgeler/rapor1.txt` | `640 KULLANICI:KULLANICI` |
| `belgeler/notlar.txt` | `600 KULLANICI:KULLANICI` |
| `betik.sh` | `700 KULLANICI:KULLANICI` |
| `gizli.txt` / `gizli-dizin` | `600` / `700` |
| `kok-dosyasi.txt` | Sahip ve grup sizsiniz (root değil) |
| `son-rapor` | `l` ile başlar ve `-> belgeler/rapor2.txt` gösterir |
| Arşiv listesi | `belgeler/` ve içindeki rapor/not dosyaları |
| `nobody` ile çalıştırma | `Permission denied` ve sıfırdan farklı çıkış kodu |
| Sahibi olarak `./betik.sh` | Kullanıcı adınızı yazar |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `cp: -r not specified; omitting directory` | Dizini `-r` olmadan kopyaladınız | `cp -r` |
| `rm: cannot remove 'x': Is a directory` | Dizini `rm` ile silmeye çalıştınız | `rm -r` (önce `ls -d` ile kontrol) |
| `find` "paths must precede expression" | Kalıp tırnaksız; shell `*`'ı açtı | `-name '*.txt'` (tek tırnak) |
| `./betik.sh: Permission denied` | `x` izni yok | `chmod u+x betik.sh` |
| `betik.sh: command not found` | `./` yazılmadı | `./betik.sh` |
| `/bin/bash^M: bad interpreter` | Betik Windows'ta yazıldı (CRLF satır sonları) | `sed -i 's/\r$//' betik.sh` |
| `chown: changing ownership ...: Operation not permitted` | `sudo` olmadan `chown` | `sudo chown ...` |
| Dosyam düzenlenmiyor, sahibi root | `sudo` ile oluşturuldu | Adım 10: `sudo chown "$USER":"$USER" DOSYA` |
| `tar: Removing leading '/' from member names` | Mutlak yol arşivlendi | Uyarıdır; arşiv göreli yollarla oluşturulur |
| `vi`'dan çıkamıyorum | — | `Esc`, `:q!`, `Enter` |
| `nano` kaydederken "Permission denied" | Dosyaya yazma izniniz yok | `ls -l` ile sahibi/izni kontrol edin |

## Temizlik

> **Uyarı (yıkıcı işlem):** Aşağıdaki komutlar `~/izin-lab` ve `/tmp/izin-test` dizinlerini içindekilerle birlikte, onay sormadan siler. Yolları kontrol edin.

```bash
cd ~
ls -d ~/izin-lab /tmp/izin-test
rm -rf ~/izin-lab /tmp/izin-test
```

**Açıklama:** `/tmp/izin-test` sizin tarafınızdan oluşturulduğu için `sudo` gerekmez. `~/izin-lab` içindeki `kok-dosyasi.txt`'nin sahibini Adım 10'da size geri verdiğiniz için o da sorunsuz silinir.

**Temizliği doğrulama:**

```bash
ls -d ~/izin-lab /tmp/izin-test
```

Beklenen: Her iki yol için "No such file or directory".

> **Not:** `rm -rf` "Permission denied" diyorsa Adım 10'daki `chown` atlanmış ve root'a ait bir dosya kalmıştır. `sudo rm -f ~/izin-lab/kok-dosyasi.txt` ile silip komutu tekrarlayın.

## Challenge

Temizlikten **önce** yapın. Her görev için komutu ve sonucu notlarınıza yazın.

1. `~/izin-lab` altında izni **tam olarak** `600` olan dosyaları tek bir `find` komutuyla listeleyin.
2. `chmod 644 son-rapor` komutunu çalıştırın. Değişen bağın kendisi mi, yoksa hedef dosya (`belgeler/rapor2.txt`) mi? Önce ve sonra `stat` ile kanıtlayın.
3. Yeni dosyaların `640`, yeni dizinlerin `750` izinle oluşması için `umask` değeri ne olmalı? Bir alt shell içinde deneyerek doğrulayın.

**İpucu 1:** `man find` içinde `-perm` seçeneğini arayın; `-perm 600` ile `-perm -600` farklı şeyler arar.
**İpucu 2:** `stat` sembolik bağı ve hedefi farklı gösterir; `stat -L` ise bağı izler. `ls -l` sembolik bağın iznini her zaman `lrwxrwxrwx` gösterir.
**İpucu 3:** Dosyalar `666`'dan, dizinler `777`'den başlar. Hangi bitleri kaldırmanız gerekiyor?

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–5 (dosya işlemleri) ~17 dk, Adım 6–9 (izinler, betik) ~15 dk, Adım 10–11 ~6 dk. Zaman daralırsa Adım 4'teki bağ bölümü ve Adım 5'teki `vi` denemesi kısaltılabilir; Adım 6–10 **atlanamaz**.
- **Takılma noktaları:** `tail -f`'ten çıkamama (`Ctrl+C`); here-document'ta son `EOF` satırının başında boşluk bırakılması (shell bitişi bulamaz ve `>` istemiyle bekler — `Ctrl+C` ile çıkıp tekrar yapıştırın); `sudo -u nobody` çıktısındaki iki ayrı ret nedenini karıştırma.
- **Vurgu:** Adım 9'daki "iki neden" ayrımı izin sorunlarını teşhis etmenin özüdür: **dosyanın izni** ve **yol üzerindeki dizinlerin izni**. `namei -l /tmp/izin-test/betik.sh` ile yolu tek seferde göstermek iyi bir tahta örneğidir.
- `chmod 777` öneren öğrenciye "kimin, neye, hangi hakla erişmesi gerekiyor?" sorusunu sordurun; README 5.4'teki OpenShift rastgele UID bağlantısını burada kısaca hatırlatın.
- Root'un izin denetimine takılmadığını `linux-lab` kullanan öğrencilerle özellikle konuşun; aksi halde "`chmod 000` yaptım ama hâlâ okuyabiliyorum" şaşkınlığı yaşarlar.
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-07) |
| Tarih | 2026-12-07 |
| Ortam | RHEL 10.3 GCP VM (prova); sahibin çalıştırması bekleniyor |
| Ürün sürümleri | RHEL 10.3 |
| Kanıt | `evidence/LAB-01-02.md` (VM provası) |
| Açık engeller | RHEL 10.3 GCP image'ında normal kullanıcının `umask` değeri `0022` olarak ölçüldü (çözüldü). `linux-lab` için `runuser` ve `nobody` doğrulanmalı |

## Kaynaklar

- `chmod(1)`, `chown(1)`, `stat(1)`, `ln(1)`, `tar(1)`, `find(1)`, `umask` (`bash(1)` yerleşik komutlar): lab makinesinde `man KOMUT`; çevrimiçi <https://man7.org/linux/man-pages/> (2026-12-07)
- `sudo(8)` (`-u` seçeneği), `runuser(1)`: lab makinesinde `man sudo`, `man runuser`
- `path_resolution(7)` — yol üzerindeki dizinlerde arama (`x`) izni gerekliliği: <https://man7.org/linux/man-pages/man7/path_resolution.7.html> (2026-12-07)
