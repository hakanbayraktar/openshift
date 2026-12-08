# LAB-01-01 — Shell ve Dosya Sisteminde Gezinme

Bu labda lab makinenizde kabuğu (shell) tanır, komut yapısını ve yardım kaynaklarını kullanır, dosya sisteminde gezinir ve kendi çalışma dizin ağacınızı oluşturursunuz.

| | |
|---|---|
| **Modül** | M01 — Linux Temelleri |
| **Seviye** | Seviye 0 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol) · `linux-lab` container'ı (yedek yol) |
| **Gerekli yetki** | Normal kullanıcı (bu labda `sudo` gerekmez) |
| **Öğrenci başına ortam** | Kendi lab makinesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-07) |

## Amaç

Bu lab sonunda:

- Prompt'u **okuyabilecek**, bir komutun komut/seçenek/argüman parçalarını **ayırt edebileceksiniz**.
- `--help`, `man` ve `type` ile bir komut hakkında bilgi **bulabileceksiniz**.
- Ortam değişkenlerini ve çıkış kodunu (`$?`) **yorumlayabileceksiniz**.
- Mutlak ve göreli yollarla dosya sisteminde **gezinebilecek**, bir dizin ağacı **oluşturabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** 28 dk · **Temizlik:** 2 dk + challenge (isteğe bağlı) 10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] M00 tamamlandı; M01 ders notunun 5.1 ve 5.2 bölümlerini okudunuz.
- [ ] Lab makinesinde bir shell açtınız (ders notu, bölüm 3.2).
- [ ] Ön kontrol:

```bash
cat /etc/os-release | head -n 2
whoami
```

Beklenen: İlk satırlarda dağıtım adı (`Red Hat Enterprise Linux` veya kullandığınız dağıtım); ikinci komut kullanıcı adınızı yazar.

> **Not:** Bu labdaki örnek çıktılar İngilizce mesajlarla verilmiştir. Lab makinenizin dili Türkçe ayarlıysa hata mesajları Türkçe görünebilir; anlamları aynıdır.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 lab makinesi (GCP VM, yerel VM, WSL2) | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, 2026-12-07) | GCP image'ında `tree` ve `man-pages` kurulu gelmez |
| RHEL 9, AlmaLinux, Rocky Linux, CentOS Stream | DOCUMENTED (beklenen uyum) | Yok |
| Ubuntu / Debian | DOCUMENTED (beklenen uyum) | `type ls` çıktısı ve `man` kurulumu farklı olabilir |
| `linux-lab` container'ı | DOCUMENTED | Root olarak girersiniz (prompt `#`, ev dizini `/root`). `man`, `tree`, `less` kurulu olmayabilir (doğrulanmalı). |

## Senaryo

Yeni bir sunucuya ilk kez bağlandınız. Ne yapacağınızı bilmeden bir şey değiştirmek yerine önce **nerede olduğunuzu, kim olduğunuzu ve neyin nerede durduğunu** öğreneceksiniz. Sonra bu modülde kullanacağınız küçük bir çalışma dizini kuracaksınız.

Oluşturulacaklar: `~/lab01` dizin ağacı ve içinde birkaç boş dosya; bir shell değişkeni (`SEHIR`). Temizlikte hepsi kaldırılır.

```mermaid
flowchart LR
    H["~ (ev dizini)"] --> L[lab01]
    L --> B[belgeler]
    L --> BT[betikler]
    L --> Y[yedek]
    B --> N[notlar.txt]
    B --> C[cevaplar.txt]
    B --> R[raporlar]
    R --> O[ocak.txt]
    R --> S[subat.txt]
```

## Adımlar

### Adım 1 — Prompt'u okuyun ve kim olduğunuzu öğrenin

```bash
whoami
hostname
pwd
```

**Açıklama:** `whoami` oturumdaki kullanıcıyı, `hostname` makinenin adını, `pwd` (print working directory) bulunduğunuz dizinin mutlak yolunu yazar. Bu üç bilgi prompt'ta da görünür: `[kullanici@makine dizin]$`.

**Örnek çıktı:**

```text
ogrenci
lab01
/home/ogrenci
```

Prompt'unuza bakın ve üç bilgiyi orada bulun. Sondaki işaret `$` ise normal kullanıcı, `#` ise root'sunuz.

**Doğrulama:** `pwd` çıktısı `/home/KULLANICI_ADINIZ` (container'da `/root`) olmalı.

### Adım 2 — Komut, seçenek, argüman

Aynı komutu farklı seçenek ve argümanlarla çalıştırın:

```bash
ls
ls -l
ls -la
ls -l /etc/hostname /etc/os-release
ls -ld /etc
```

**Açıklama:**

- `ls` tek başına bulunduğunuz dizini listeler.
- `-l` uzun biçim: izinler, sahip, boyut, tarih.
- `-la` iki kısa seçeneğin birleşimidir (`-l` + `-a`); `-a` adı nokta ile başlayan **gizli** dosyaları da gösterir (`.bashrc`, `.bash_profile`).
- `/etc/hostname /etc/os-release` iki **argümandır**; `ls` her birini listeler.
- `-d`, bir dizinin **içini** değil **kendisini** listeler.

Şimdi büyük harfle yazmayı deneyin ve hemen ardından çıkış kodunu görün:

```bash
LS
echo $?
ls /olmayan-dizin
echo $?
ls /etc > /dev/null
echo $?
```

**Açıklama:** Linux büyük-küçük harfe duyarlıdır; `LS` adında bir komut yoktur. `$?`, **bir önceki** komutun çıkış kodunu tutar. `0` başarı demektir; sıfırdan farklı her değer bir hata türünü gösterir. Shell'in "komut bulunamadı" kodu `127`'dir. `ls` erişemediği bir argüman için `2` döndürür. `> /dev/null` çıktıyı atar (yönlendirmeyi LAB-01-06'da ayrıntılı göreceksiniz).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
bash: LS: command not found
127
ls: cannot access '/olmayan-dizin': No such file or directory
2
0
```

### Adım 3 — Yardım kaynakları

```bash
ls --help | head -n 15
```

**Açıklama:** `--help` kısa bir kullanım özeti yazar. `| head -n 15` çıktının yalnızca ilk 15 satırını gösterir (pipe'ı LAB-01-06'da ayrıntılı göreceksiniz).

Kılavuz sayfasını açın:

```bash
man ls
```

Kılavuz sayfasında şunları deneyin: aşağı/yukarı ok ile gezinin; `/sort` yazıp `Enter`'a basarak "sort" kelimesini arayın; `n` ile sonraki eşleşmeye gidin; `q` ile çıkın.

Aynı adda farklı kılavuz bölümlerini görün:

```bash
man -k passwd
man 5 passwd
```

**Açıklama:** `man -k KELİME`, açıklamasında kelime geçen sayfaları bölüm numaralarıyla listeler. `passwd (1)` parola değiştirme **komutudur**; `passwd (5)` ise `/etc/passwd` **dosyasının biçimidir**. `man 5 passwd` ikincisini açar (`q` ile çıkın).

> **Not:** GCP'deki RHEL 10.3 image'ında `man-db` kuruludur ama bölüm 5 ve 7 sayfalarının çoğunu taşıyan `man-pages` paketi kurulu değildir. Bu durumda `man -k passwd` listesinde yalnızca `passwd (1)` görünür ve `man 5 passwd` şu hatayı verir: `No manual entry for passwd in section 5`. Paketi kurup dizini güncelleyin (paket kurmayı LAB-01-04'te ayrıntılı göreceksiniz):
>
> ```bash
> sudo dnf install -y man-pages
> sudo mandb
> ```

> **İpucu:** `man -k` "nothing appropriate" diyorsa kılavuz dizini oluşturulmamıştır. `sudo mandb` çalıştırıp tekrar deneyin. `man: command not found` görüyorsanız (bazı küçük image'larda) `--help` ile devam edin; kurulum ders notunun 5.1 bölümündeki İpucu kutusundadır.

Bir adın ne olduğunu öğrenin:

```bash
type cd
type ls
type -a ls
type ll
```

**Açıklama:** `type`, shell'in bir adı nasıl yorumlayacağını söyler. `cd` bir **yerleşik komuttur** (builtin): ayrı bir program değil, shell'in kendisinin bir parçasıdır (dizin değiştirmek shell'in kendi durumunu değiştirdiği için böyle olmak zorundadır). RHEL'de `ls` genellikle bir **takma addır** (alias): `ls --color=auto`. `type -a` bütün olasılıkları gösterir: önce takma ad, sonra diskteki program dosyası (`/usr/bin/ls`). `ll` RHEL'de `ls -l` için tanımlanmış bir takma addır.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; SSH ile açılmış etkileşimli terminal):**

```text
cd is a shell builtin
ls is aliased to `ls --color=auto'
ls is aliased to `ls --color=auto'
ls is /usr/bin/ls
ll is aliased to `ls -l --color=auto'
```

Takma adlar oturum açılışında okunan dosyalardan gelir; `linux-lab` gibi ortamlarda tanımlı olmayabilir. O durumda `type ls` doğrudan `ls is /usr/bin/ls` yazar ve `type ll` "not found" der. RHEL'de bu takma adları tanımlayan `/etc/profile.d/colorls.sh` dosyası, terminale bağlı olmayan oturumlarda (ör. `ssh makine 'type ls'` veya bir betik içinde) hiç çalışmaz; orada da `ls is /usr/bin/ls` görürsünüz.

Yerleşik komutların yardımı `man` ile değil `help` ile alınır:

```bash
help cd | head -n 5
```

### Adım 4 — Ortam değişkenleri, `PATH` ve tırnaklar

```bash
echo $HOME
echo $USER
echo $SHELL
echo $PATH
```

**Açıklama:** `$` işareti shell'e "bu adı değişkenin değeriyle değiştir" der. `PATH`, iki nokta ile ayrılmış dizin listesidir; shell komutları bu dizinlerde arar.

**Örnek çıktı:**

```text
/home/ogrenci
ogrenci
/bin/bash
/home/ogrenci/.local/bin:/home/ogrenci/bin:/usr/local/bin:/usr/bin:/usr/local/sbin:/usr/sbin
```

`ls` programının `PATH`'teki hangi dizinde bulunduğunu görün:

```bash
command -v ls
ls -l /usr/bin/ls
```

Kendi değişkeninizi tanımlayın ve tırnakların etkisini görün:

```bash
SEHIR=Ankara
echo $SEHIR
echo "Yaşadığım şehir: $SEHIR"
echo 'Yaşadığım şehir: $SEHIR'
echo "Ev dizinim \$HOME değişkeninde"
```

**Açıklama:** `=` işaretinin iki yanında boşluk **olmamalı** (`SEHIR = Ankara` yazarsanız shell `SEHIR` adlı bir komut arar). Çift tırnak içinde değişken açılır; tek tırnak içinde hiçbir şey açılmaz. `\$` yalnızca o dolar işaretinin özel anlamını kapatır.

**Örnek çıktı:**

```text
Ankara
Yaşadığım şehir: Ankara
Yaşadığım şehir: $SEHIR
Ev dizinim $HOME değişkeninde
```

Çıkış kodunun `&&` ve `||` ile kullanımını görün:

```bash
true && echo "ilk komut basarili oldu"
false || echo "ilk komut basarisiz oldu"
```

**Açıklama:** `true` hiçbir şey yapmadan `0` ile, `false` hiçbir şey yapmadan `1` ile biten iki küçük komuttur. `&&` sağdaki komutu yalnızca soldaki başarılıysa, `||` yalnızca soldaki başarısızsa çalıştırır.

### Adım 5 — Dosya sisteminde gezinin (mutlak yol)

Kök dizinden başlayarak ders notundaki tabloyu kendi gözünüzle görün:

```bash
cd /
pwd
ls
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
/
afs  bin  boot  dev  etc  home  lib  lib64  media  mnt  opt  proc  root  run  sbin  srv  sys  tmp  usr  var
```

Birkaç önemli dizine bakın:

```bash
ls /etc | head -n 10
cat /etc/hostname
ls -l /var/log | head -n 10
ls /home
head -n 5 /proc/cpuinfo
cat /proc/loadavg
ls /dev | head -n 10
```

**Açıklama:**

- `/etc` düz metin yapılandırma dosyalarıyla doludur; `/etc/hostname` makinenin adını içerir.
- `/var/log` log dosyalarının yeridir. Bazı dosyaları yalnızca root okuyabilir; `ls -l` ile izinlerini görebilirsiniz.
- `/proc` diskte değil, çekirdeğin bellekte ürettiği **sanal** dosyalardır: `/proc/cpuinfo` işlemci bilgisi, `/proc/loadavg` sistem yükü. Her okuduğunuzda güncel değer gelir.
- `/dev` aygıt dosyalarını içerir.

Mutlak yollarla doğrudan bir yere gidin:

```bash
cd /usr/share/doc
pwd
cd
pwd
```

**Açıklama:** `/` ile başlayan her yol mutlaktır: nerede olursanız olun aynı yeri gösterir. Argümansız `cd` sizi her zaman ev dizininize götürür.

### Adım 6 — Göreli yol, `.`, `..`, `~` ve `cd -`

```bash
cd /usr/share
pwd
cd doc
pwd
cd ..
pwd
cd ../..
pwd
cd -
pwd
cd ~
pwd
```

**Açıklama:** `doc` göreli bir yoldur ve "bulunduğum dizinin içindeki `doc`" anlamına gelir. `..` bir üst dizindir; `../..` iki üst. `cd -` bir önceki dizine döner ve gittiği yeri yazar. `~` ev dizininizdir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
/usr/share
/usr/share/doc
/usr/share
/
/usr/share
/usr/share
/home/ogrenci
```

> **Dikkat:** En sık hata, göreli yolu yanlış dizindeyken kullanmaktır. Bir komut "No such file or directory" diyorsa önce `pwd` ile nerede olduğunuza bakın.

### Adım 7 — Çalışma dizin ağacınızı oluşturun

Ev dizininizde, bu labın dizin ağacını tek komutla kurun:

```bash
cd ~
mkdir -p lab01/belgeler/raporlar lab01/betikler lab01/yedek
```

**Açıklama:** `mkdir -p` ara dizinleri de oluşturur (`lab01` ve `lab01/belgeler` yoksa önce onları yapar) ve dizin zaten varsa hata vermez. Birden çok yolu tek komutta verebilirsiniz.

Dosyaları oluşturun:

```bash
touch lab01/belgeler/notlar.txt
touch lab01/belgeler/raporlar/ocak.txt lab01/belgeler/raporlar/subat.txt
```

**Açıklama:** `touch` dosya yoksa boş bir dosya oluşturur, varsa yalnızca değişiklik zamanını günceller.

Ağacı görün:

```bash
find lab01 | sort
```

**Açıklama:** `find YOL`, verilen yolun altındaki her dosya ve dizini listeler. `| sort` çıktıyı alfabetik sıraya koyar, böylece sonuç her zaman aynı düzende görünür.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
lab01
lab01/belgeler
lab01/belgeler/notlar.txt
lab01/belgeler/raporlar
lab01/belgeler/raporlar/ocak.txt
lab01/belgeler/raporlar/subat.txt
lab01/betikler
lab01/yedek
```

`tree` kuruluysa aynı ağacı çizerek de görebilirsiniz:

```bash
tree lab01
```

`tree: command not found` görürseniz sorun değil (GCP'deki RHEL 10.3 image'ında `tree` kurulu gelmez); `find` aynı bilgiyi verir. (Paket kurmayı LAB-01-04'te öğreneceksiniz.)

### Adım 8 — Tab tamamlama ve geçmiş

1. `cd ~/lab01/be` yazın ve **iki kez Tab**'a basın. Shell `belgeler/` ve `betikler/` seçeneklerini listeler.
2. Bir harf daha ekleyin (`l`) ve **bir kez Tab**'a basın: `cd ~/lab01/belgeler/` tamamlanır. `Enter`'a basın.
3. `cat ra` yazıp Tab'a basın; `raporlar/` tamamlanır. Ardından `o` ve Tab: `raporlar/ocak.txt`. `Enter` (dosya boş olduğu için hiçbir şey yazmaz).

Geçmişinize bakın:

```bash
history | tail -n 5
```

**Açıklama:** `history` bu oturumda (ve kaydedilmiş önceki oturumlarda) yazdığınız komutları numaralarıyla listeler. Yukarı ok tuşu bir önceki komutu getirir; `Ctrl+R` yazdığınız harfleri geçmişte arar (aramadan çıkmak için `Ctrl+G` veya `Esc`).

### Adım 9 — Cevaplarınızı kaydedin

Bu labda gözlemlediğiniz iki bilgiyi bir dosyaya yazın. Yer tutucuları kendi gözleminizle değiştirin:

```bash
cd ~/lab01/belgeler
echo "ls /olmayan-dizin cikis kodu: BURAYA_SAYI" > cevaplar.txt
echo "type cd sonucu: BURAYA_SONUC" >> cevaplar.txt
cat cevaplar.txt
```

**Açıklama:** `>` dosyayı oluşturur (varsa içeriğini siler), `>>` sonuna ekler. Komutu kopyaladıktan sonra `Enter`'a basmadan önce yer tutucuyu düzeltebilir ya da dosyayı sonradan `nano cevaplar.txt` ile düzenleyebilirsiniz (`Ctrl+O`, `Enter` kaydeder; `Ctrl+X` çıkar).

## Doğrulama

```bash
cd ~
find lab01 | sort
cat lab01/belgeler/cevaplar.txt
```

Beklenen:

- `find` çıktısı Adım 7'deki ağaçla aynıdır ve ek olarak `lab01/belgeler/cevaplar.txt` satırını içerir (toplam 9 satır).
- `cevaplar.txt` iki satır içerir: çıkış kodu olarak `2` (sıfırdan farklı bir değer) ve `type cd` için "shell builtin" ifadesi.

Kendinize sorun (cevaplarınızı notlarınıza yazın):

1. `/etc/hosts` mutlak mı göreli mi? `belgeler/notlar.txt` ne?
2. `echo $?` yazdığınızda `127` görüyorsanız bir önceki komutta ne oldu?
3. `cd` neden diskte bir program dosyası değil de shell'in yerleşik komutudur?

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `bash: LS: command not found` | Büyük harf; Linux harf duyarlıdır | Küçük harfle yazın |
| `cd: belgeler: No such file or directory` | Yanlış dizindesiniz (göreli yol) | `pwd` ile bakın; mutlak yol kullanın (`cd ~/lab01/belgeler`) |
| `SEHIR: command not found` | `=` etrafında boşluk bıraktınız | `SEHIR=Ankara` (boşluksuz) |
| `man` sayfasından çıkamıyorum | — | `q` tuşu |
| `man: command not found` veya `No manual entry for ...` | Kılavuz sayfaları kurulu değil | `--help` kullanın; kurulum için ders notu 5.1 |
| `No manual entry for passwd in section 5` | `man-pages` paketi kurulu değil (GCP RHEL 10.3 image'ında varsayılan durum) | `sudo dnf install -y man-pages`, ardından `sudo mandb` |
| `man -k` "nothing appropriate" | Kılavuz dizini oluşturulmamış | `sudo mandb` |
| `find lab01` "No such file or directory" | Ev dizininde değilsiniz | Önce `cd ~` |
| `Ctrl+R` ile geçmiş arama ekranından çıkamıyorum | — | `Ctrl+G` veya `Esc` |

## Temizlik

> **Uyarı (yıkıcı işlem):** Aşağıdaki `rm -rf` komutu `~/lab01` dizinini içindekilerle birlikte, onay sormadan siler. Yazmadan önce yolun `~/lab01` olduğunu kontrol edin; `~/` ile `lab01` arasında boşluk **olmamalı**.

```bash
cd ~
ls -d ~/lab01
rm -rf ~/lab01
unset SEHIR
```

**Açıklama:** Önce `ls -d` ile neyi sileceğinizi görürsünüz. `rm -rf` dizini (`-r`) sormadan (`-f`) siler. `unset` shell değişkenini kaldırır (oturumu kapatınca da kaybolurdu).

**Temizliği doğrulama:**

```bash
ls -d ~/lab01
echo "SEHIR=[$SEHIR]"
```

Beklenen: `ls` "No such file or directory" der; ikinci satır `SEHIR=[]` yazar.

> **Not:** Challenge'ı yapacaksanız temizliği challenge'dan sonra yapın.

## Challenge

Rehbersiz üç küçük görev. Her biri için kullandığınız komutu ve sonucu notlarınıza yazın.

1. `/etc` dizininin **yalnızca ilk düzeyinde** adı `.conf` ile biten kaç dosya var? Sonucu tek bir komut zinciriyle bulun.
2. `ls -ld /bin /usr/bin` komutunun çıktısına bakın. `/bin` ile `/usr/bin` arasındaki ilişki nedir? `/bin/ls` ile `/usr/bin/ls` aynı dosya mı? Kanıtlayın.
3. `pwd` komutu hem shell'in yerleşik komutu hem de diskte bir program olarak bulunur. Bunu hangi komutla gösterirsiniz? Ayrıca shell'in `pwd` için hangisini kullandığını nasıl anlarsınız?

**İpucu 1:** `find` komutunun derinliği sınırlayan bir seçeneği vardır; `man find` içinde `depth` kelimesini arayın. Satır saymak için `wc -l`.
**İpucu 2:** `ls -l` çıktısındaki ilk harf ve `->` işareti. Aynı dosya olup olmadığını anlamak için `ls -li` (inode numarası) veya `readlink -f`.
**İpucu 3:** Adım 3'te `type` komutunun bütün olasılıkları gösteren seçeneğini kullandınız.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–4 (shell) ~15 dk, Adım 5–6 (gezinme) ~8 dk, Adım 7–9 ~10 dk. Hızlı öğrencileri challenge'a yönlendirin.
- **Takılma noktaları:** `man` sayfasından çıkamama (`q`); `=` etrafında boşluk; göreli yolda yanlış dizin. Öğrenci "No such file" dediğinde ilk sorunuz her zaman "`pwd` ne diyor?" olsun.
- `$?` değerinin **yalnızca bir önceki** komuta ait olduğunu vurgulayın: araya `echo` girdiğinde değer değişir (`echo` başarılıdır, `0` döndürür).
- `type ls` sonucu ortamdan ortama değişir (alias / dosya). Bu farkı sorun olarak değil, "ortamınızı tanıyın" fırsatı olarak sunun.
- Türkçe karakterler: `echo "Yaşadığım şehir"` UTF-8 terminalde sorunsuz görünmelidir. Bozuk görünüyorsa öğrencinin terminal kodlamasını (M00) kontrol edin; dosya adlarında Türkçe karakter kullanmamaları gerektiğini hatırlatın.
- Ortak/paylaşımlı makinede çalışılıyorsa her öğrencinin kendi kullanıcısı olmalı; `~/lab01` kullanıcıya özel olduğu için çakışma olmaz.
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-07) |
| Tarih | 2026-12-07 |
| Ortam | RHEL 10.3 GCP VM (prova); sahibin çalıştırması bekleniyor |
| Ürün sürümleri | RHEL 10.3 |
| Kanıt | `evidence/LAB-01-01.md` (VM provası) |
| Açık engeller | `linux-lab` image adı ve içerdiği araçlar (`man`, `tree`, `less`) doğrulanmalı |

## Kaynaklar

- `bash(1)` — yerleşik komutlar, `type`, `help`, değişkenler, tırnaklar: lab makinesinde `man bash`; çevrimiçi <https://man7.org/linux/man-pages/man1/bash.1.html> (2026-12-07)
- `ls(1)` (çıkış kodları: 0, 1, 2): <https://man7.org/linux/man-pages/man1/ls.1.html> (2026-12-07)
- `man(1)`, `find(1)`, `mkdir(1)`: lab makinesinde `man KOMUT`
- Dosya sistemi hiyerarşisi: `man hier` (lab makinesinde)
- RHEL 10 belgeleri ana sayfası: <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10> (2026-12-07)
