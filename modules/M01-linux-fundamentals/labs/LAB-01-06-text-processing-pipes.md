# LAB-01-06 — Metin İşleme: `grep`, `sed`, `awk`, Pipe

Bu labda hazır bir web sunucusu erişim logu üzerinde yönlendirme ve pipe kullanarak `grep`, `cut`, `sort`, `uniq`, `wc`, `sed` ve `awk` ile soru yanıtlar ve sonunda "en çok istek atan 5 adres" raporunu üretirsiniz.

| | |
|---|---|
| **Modül** | M01 — Linux Temelleri |
| **Seviye** | Seviye 0 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol) · `linux-lab` container'ı (yedek yol) |
| **Gerekli yetki** | Normal kullanıcı (`sudo` gerekmez) |
| **Öğrenci başına ortam** | Kendi lab makinesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-07) |

## Amaç

Bu lab sonunda:

- stdout ve stderr'i `>`, `>>`, `2>` ile dosyalara **yönlendirebileceksiniz**.
- `grep` ve temel düzenli ifadelerle satır **seçebileceksiniz**.
- `cut`, `awk` ile sütun **çıkarabilecek**; `sort`, `uniq -c`, `wc` ile **sayıp sıralayabileceksiniz**.
- `sed` ile metinde yerine koyma **yapabileceksiniz**.
- Bu araçları pipe ile zincirleyip bir log dosyasından **rapor üretebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** 30 dk · **Temizlik:** 2 dk + challenge (isteğe bağlı) 15 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-01-01` ve `LAB-01-02` tamamlandı; ders notunun 5.10 bölümünü okudunuz.
- [ ] Ön kontrol:

```bash
command -v grep sed awk sort uniq cut wc
```

Beklenen: Yedi satır, her biri bir komutun yolu (`/usr/bin/grep` vb.).

> **Not:** Bu labdaki girdi dosyası sabit olduğu için örnek çıktıların **sayıları ve sıralaması** sizde de aynı olmalıdır (yalnızca `uniq -c` ve `wc` çıktısındaki baştaki boşlukların sayısı ortama göre değişebilir). Çıktılar RHEL 10.3 GCP VM provasında (GNU Awk 5.3.0, coreutils 9.5) birebir doğrulandığı için "Gerçek çıktı" olarak işaretlidir.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 lab makinesi (GCP VM, yerel VM, WSL2) | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, 2026-12-07) | Yok |
| RHEL 9, AlmaLinux, Rocky Linux, CentOS Stream, Ubuntu, Debian | DOCUMENTED (beklenen uyum) | Ubuntu/Debian'da varsayılan `awk` `mawk` olabilir; bu labdaki ifadeler onunla da çalışmalıdır (doğrulanmalı) |
| `linux-lab` container'ı | DOCUMENTED | Yok (yalnızca temel metin araçları gerekir) |
| macOS terminali | Desteklenmez | BSD araçlarının seçenekleri farklıdır (ör. `sed -i`) |

## Senaryo

Bir web uygulamasının destek ekibinden mesaj geldi: "Sabahtan beri bazı adresler bizi tarıyor gibi, ayrıca bir API ucunda hata var. Elimizde yalnızca erişim logu var." Logdaki 37 satırı tek tek okumak yerine küçük araçları zincirleyerek soruları birkaç saniyede yanıtlayacaksınız.

Log satırının biçimi (Apache "combined" biçimi), boşluklara göre sütunlar:

```text
203.0.113.10 - - [07/Dec/2026:09:00:12 +0300] "GET /index.html HTTP/1.1" 200 1043 "-" "curl/8.9.1"
```

| Sütun | Örnekteki değer | Anlamı |
|---|---|---|
| `$1` | `203.0.113.10` | İstemcinin IP adresi |
| `$2`, `$3` | `-`, `-` | Kimlik bilgileri (burada boş) |
| `$4`, `$5` | `[07/Dec/2026:09:00:12`, `+0300]` | Zaman ve saat dilimi |
| `$6` | `"GET` | HTTP yöntemi (başında tırnakla) |
| `$7` | `/index.html` | İstenen yol |
| `$8` | `HTTP/1.1"` | Protokol |
| `$9` | `200` | HTTP durum kodu |
| `$10` | `1043` | Yanıt boyutu (bayt) |
| `$11` ve sonrası | `"-"`, `"curl/8.9.1"` | Yönlendiren sayfa ve istemci yazılımı (User-Agent) |

Oluşturulacaklar: `~/metin-lab` dizini, içinde `access.log` ve labda üreteceğiniz çıktı dosyaları. Temizlikte dizin silinir.

> **Not:** Logdaki IP adresleri (`192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`) belgelendirme için ayrılmış aralıklardandır (RFC 5737); gerçek kişilere veya kurumlara ait değildir.

## Adımlar

### Adım 1 — Çalışma dizini ve log dosyası

Aşağıdaki bloğun **tamamını** kopyalayıp terminale yapıştırın. Blok, `access.log` dosyasını oluşturur:

```bash
mkdir -p ~/metin-lab
cd ~/metin-lab
cat > access.log <<'EOF'
203.0.113.10 - - [07/Dec/2026:09:00:12 +0300] "GET /index.html HTTP/1.1" 200 1043 "-" "curl/8.9.1"
198.51.100.7 - - [07/Dec/2026:09:01:40 +0300] "GET /urunler HTTP/1.1" 200 2310 "-" "Mozilla/5.0"
192.0.2.44 - - [07/Dec/2026:09:02:05 +0300] "GET /index.html HTTP/1.1" 200 1043 "-" "Mozilla/5.0"
203.0.113.10 - - [07/Dec/2026:09:03:51 +0300] "GET /api/saglik HTTP/1.1" 200 15 "-" "curl/8.9.1"
203.0.113.25 - - [07/Dec/2026:09:05:19 +0300] "GET /eski-sayfa HTTP/1.1" 301 230 "-" "Mozilla/5.0"
198.51.100.200 - - [07/Dec/2026:09:07:33 +0300] "GET /favicon.ico HTTP/1.1" 404 196 "-" "Mozilla/5.0"
203.0.113.10 - - [07/Dec/2026:09:10:02 +0300] "POST /api/giris HTTP/1.1" 200 88 "-" "curl/8.9.1"
192.0.2.44 - - [07/Dec/2026:09:12:47 +0300] "GET /urunler HTTP/1.1" 200 2310 "-" "Mozilla/5.0"
198.51.100.7 - - [07/Dec/2026:09:15:10 +0300] "GET /api/urunler/42 HTTP/1.1" 500 512 "-" "Mozilla/5.0"
192.0.2.8 - - [07/Dec/2026:09:18:26 +0300] "GET /yonetim HTTP/1.1" 404 196 "-" "python-requests/2.32"
203.0.113.10 - - [07/Dec/2026:09:20:44 +0300] "GET /api/saglik HTTP/1.1" 200 15 "-" "curl/8.9.1"
198.51.100.7 - - [07/Dec/2026:09:22:58 +0300] "GET /index.html HTTP/1.1" 200 1043 "-" "Mozilla/5.0"
203.0.113.25 - - [07/Dec/2026:09:25:03 +0300] "GET /index.html HTTP/1.1" 200 1043 "-" "Mozilla/5.0"
192.0.2.44 - - [07/Dec/2026:09:31:17 +0300] "POST /api/sepet HTTP/1.1" 201 64 "-" "Mozilla/5.0"
203.0.113.99 - - [07/Dec/2026:09:38:41 +0300] "GET /wp-login.php HTTP/1.1" 404 196 "-" "python-requests/2.32"
198.51.100.200 - - [07/Dec/2026:09:44:09 +0300] "GET /index.html HTTP/1.1" 200 1043 "-" "Mozilla/5.0"
203.0.113.10 - - [07/Dec/2026:09:52:30 +0300] "GET /urunler HTTP/1.1" 200 2310 "-" "curl/8.9.1"
198.51.100.7 - - [07/Dec/2026:10:00:55 +0300] "GET /api/urunler/42 HTTP/1.1" 500 512 "-" "Mozilla/5.0"
192.0.2.44 - - [07/Dec/2026:10:04:12 +0300] "GET /api/saglik HTTP/1.1" 200 15 "-" "Mozilla/5.0"
203.0.113.25 - - [07/Dec/2026:10:09:38 +0300] "GET /urunler HTTP/1.1" 200 2310 "-" "Mozilla/5.0"
192.0.2.8 - - [07/Dec/2026:10:13:21 +0300] "GET /.env HTTP/1.1" 404 196 "-" "python-requests/2.32"
203.0.113.10 - - [07/Dec/2026:10:17:46 +0300] "DELETE /api/sepet/7 HTTP/1.1" 204 0 "-" "curl/8.9.1"
198.51.100.7 - - [07/Dec/2026:10:21:04 +0300] "GET /urunler HTTP/1.1" 200 2310 "-" "Mozilla/5.0"
192.0.2.150 - - [07/Dec/2026:10:26:59 +0300] "GET /index.html HTTP/1.1" 200 1043 "-" "Mozilla/5.0"
203.0.113.25 - - [07/Dec/2026:10:30:15 +0300] "POST /api/giris HTTP/1.1" 401 52 "-" "Mozilla/5.0"
198.51.100.200 - - [07/Dec/2026:10:34:48 +0300] "GET /api/saglik HTTP/1.1" 200 15 "-" "Mozilla/5.0"
203.0.113.10 - - [07/Dec/2026:10:39:27 +0300] "GET /index.html HTTP/1.1" 200 1043 "-" "curl/8.9.1"
192.0.2.44 - - [07/Dec/2026:10:43:02 +0300] "GET /api/urunler/42 HTTP/1.1" 500 512 "-" "Mozilla/5.0"
198.51.100.7 - - [07/Dec/2026:10:47:36 +0300] "GET /index.html HTTP/1.1" 200 1043 "-" "Mozilla/5.0"
203.0.113.99 - - [07/Dec/2026:10:52:11 +0300] "GET /phpmyadmin HTTP/1.1" 404 196 "-" "python-requests/2.32"
192.0.2.8 - - [07/Dec/2026:10:55:40 +0300] "GET /config.php HTTP/1.1" 404 196 "-" "python-requests/2.32"
203.0.113.10 - - [07/Dec/2026:11:01:18 +0300] "GET /api/saglik HTTP/1.1" 200 15 "-" "curl/8.9.1"
198.51.100.7 - - [07/Dec/2026:11:06:50 +0300] "GET /api/urunler/42 HTTP/1.1" 500 512 "-" "Mozilla/5.0"
192.0.2.44 - - [07/Dec/2026:11:12:23 +0300] "GET /index.html HTTP/1.1" 200 1043 "-" "Mozilla/5.0"
203.0.113.25 - - [07/Dec/2026:11:18:07 +0300] "GET /api/saglik HTTP/1.1" 200 15 "-" "Mozilla/5.0"
198.51.100.200 - - [07/Dec/2026:11:24:44 +0300] "GET /urunler HTTP/1.1" 200 2310 "-" "Mozilla/5.0"
203.0.113.10 - - [07/Dec/2026:11:30:31 +0300] "GET /index.html HTTP/1.1" 200 1043 "-" "curl/8.9.1"
EOF
wc -l access.log
```

**Açıklama:** `cat > access.log <<'EOF'` ile `EOF` arasındaki satırları dosyaya yazar (LAB-01-02'de kullandınız). Aynı dosya kurs reposunda `modules/M01-linux-fundamentals/labs/files/access.log` yolunda da bulunur; repo lab makinenizde klonluysa oradan da kopyalayabilirsiniz.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
37 access.log
```

`37` görmüyorsanız yapıştırma eksik kalmıştır; `rm access.log` ile silip bloğu tekrar yapıştırın.

İlk ve son satırlara bakın:

```bash
head -n 3 access.log
tail -n 2 access.log
```

### Adım 2 — Yönlendirme: stdout, stderr, `>>`, `<`

```bash
ls access.log /olmayan-dosya > cikti.txt 2> hata.txt
cat cikti.txt
cat hata.txt
```

**Açıklama:** `ls` iki argüman aldı: biri var, biri yok. Başarılı kısmı stdout'a (kanal 1), hata mesajını stderr'e (kanal 2) yazdı. `> cikti.txt` stdout'u, `2> hata.txt` stderr'i ayrı dosyalara yönlendirdi; ekranda hiçbir şey görünmedi.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
access.log
ls: cannot access '/olmayan-dosya': No such file or directory
```

Ekleme ve ezme farkı:

```bash
echo "birinci satir" > deneme.txt
echo "ikinci satir" >> deneme.txt
cat deneme.txt
echo "ucuncu satir" > deneme.txt
cat deneme.txt
```

**Açıklama:** `>>` sona ekler; `>` dosyayı **sıfırlayıp** yazar. Son `cat` yalnızca `ucuncu satir` gösterir: ilk iki satır kayboldu.

Her iki kanalı aynı dosyaya yönlendirme ve stdin'den okuma:

```bash
ls access.log /olmayan-dosya > hepsi.txt 2>&1
cat hepsi.txt
wc -l < access.log
```

**Açıklama:** `2>&1` "stderr'i, stdout'un şu an gittiği yere gönder" demektir; bu yüzden `> hepsi.txt`'den **sonra** yazılır. `wc -l < access.log` dosyayı stdin'den okutur; `wc` dosya adını bilmediği için yalnızca sayıyı yazar (`37`).

### Adım 3 — `grep` ile satır seçme

```bash
grep '" 404 ' access.log
grep -c '" 404 ' access.log
```

**Açıklama:** `grep 'KALIP' DOSYA` kalıbın geçtiği satırları yazar; `-c` yalnızca sayısını verir. Kalıbı `" 404 ` olarak yazdık (tırnak, boşluk, 404, boşluk); böylece yalnızca durum kodu sütunundaki `404` eşleşir, örneğin boyut alanındaki bir `404` değil. Kalıbın içinde çift tırnak olduğu için dışını tek tırnakla çevirdik.

**Gerçek çıktı (ikinci komut; RHEL 10.3, GCP VM, 2026-12-07):**

```text
6
```

Diğer `grep` seçenekleri:

```bash
grep -n 'POST' access.log
grep -v 'curl' access.log | wc -l
grep -ci 'mozilla' access.log
grep -c '^192\.0\.2\.' access.log
grep -E '"(POST|DELETE) ' access.log | wc -l
```

**Açıklama:**

- `-n` satır numaralarını gösterir.
- `-v` kalıba **uymayan** satırları seçer; `wc -l` sayar.
- `-i` büyük-küçük harfe duyarsız arar (`Mozilla`, `mozilla`, `MOZILLA` hepsi eşleşir).
- `^192\.0\.2\.` "satır başında `192.0.2.`" demektir. `\.` gerçek nokta karakteridir; tek başına `.` "herhangi bir karakter" anlamına gelirdi.
- `-E` genişletilmiş düzenli ifade: `(POST|DELETE)` "POST veya DELETE".

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
7:203.0.113.10 - - [07/Dec/2026:09:10:02 +0300] "POST /api/giris HTTP/1.1" 200 88 "-" "curl/8.9.1"
14:192.0.2.44 - - [07/Dec/2026:09:31:17 +0300] "POST /api/sepet HTTP/1.1" 201 64 "-" "Mozilla/5.0"
25:203.0.113.25 - - [07/Dec/2026:10:30:15 +0300] "POST /api/giris HTTP/1.1" 401 52 "-" "Mozilla/5.0"
28
23
10
4
```

### Adım 4 — `cut` ile sütun kesme

```bash
cut -d ' ' -f 1 access.log | head -n 3
cut -d '"' -f 2 access.log | head -n 3
```

**Açıklama:** `cut -d AYIRICI -f ALAN`. İlk komut boşluğa göre böler ve 1. alanı (IP) alır. İkinci komut çift tırnağa göre böler; 2. alan tırnak içindeki istek metnidir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
203.0.113.10
198.51.100.7
192.0.2.44
GET /index.html HTTP/1.1
GET /urunler HTTP/1.1
GET /index.html HTTP/1.1
```

### Adım 5 — `sort`, `uniq -c`, `wc`: saymak ve sıralamak

Durum kodlarının dağılımını adım adım kurun. Her satırı çalıştırıp çıktıya bakın, sonra bir sonrakine geçin:

```bash
awk '{print $9}' access.log | head -n 5
awk '{print $9}' access.log | sort | head -n 5
awk '{print $9}' access.log | sort | uniq -c
awk '{print $9}' access.log | sort | uniq -c | sort -rn
```

**Açıklama:**

1. `awk '{print $9}'` her satırın 9. sütununu (durum kodu) yazar.
2. `sort` aynı değerleri alt alta getirir.
3. `uniq -c` **ardışık** aynı satırları tek satıra indirir ve başına kaç kez tekrarlandığını yazar. `sort` olmadan aynı kodlar dağınık kalır ve yanlış sayılır.
4. `sort -rn` sayıya göre (`-n`) büyükten küçüğe (`-r`) sıralar.

**Gerçek çıktı (son komut; RHEL 10.3, GCP VM, 2026-12-07):**

```text
     23 200
      6 404
      4 500
      1 401
      1 301
      1 204
      1 201
```

Kaç **farklı** IP adresi var?

```bash
awk '{print $1}' access.log | sort -u | wc -l
```

**Açıklama:** `sort -u` (unique) sıralar ve tekrarları atar; `wc -l` kalan satırları sayar. Beklenen: `8`.

### Adım 6 — `awk` ile sütun ve koşul

```bash
awk '{print $1, $9}' access.log | head -n 3
awk '$9 >= 500 {print $1, $7, $9}' access.log
awk '$9 == 404 {print $1, $7}' access.log
awk '{toplam += $10} END {print "Toplam bayt:", toplam}' access.log
awk -F '"' '{print $6}' access.log | sort | uniq -c | sort -rn
```

**Açıklama:**

- `{print $1, $9}` iki sütunu aralarında boşlukla yazar.
- `$9 >= 500 {...}` yalnızca koşulu sağlayan satırlar için süslü parantezi çalıştırır: sunucu hataları (5xx).
- `toplam += $10` her satırda 10. sütunu (bayt) toplar; `END {...}` bütün satırlar bittikten sonra bir kez çalışır.
- `-F '"'` ayırıcıyı çift tırnak yapar; 6. alan istemci yazılımıdır (User-Agent).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
203.0.113.10 200
198.51.100.7 200
192.0.2.44 200
198.51.100.7 /api/urunler/42 500
198.51.100.7 /api/urunler/42 500
192.0.2.44 /api/urunler/42 500
198.51.100.7 /api/urunler/42 500
198.51.100.200 /favicon.ico
192.0.2.8 /yonetim
203.0.113.99 /wp-login.php
192.0.2.8 /.env
203.0.113.99 /phpmyadmin
192.0.2.8 /config.php
Toplam bayt: 28038
     23 Mozilla/5.0
      9 curl/8.9.1
      5 python-requests/2.32
```

İlk soruya cevap: `/api/urunler/42` ucu tekrar tekrar `500` hatası veriyor. İkinci soruya ipucu: `404` alan istekler `/wp-login.php`, `/.env`, `/phpmyadmin` gibi bu uygulamada olmayan, saldırganların sık taradığı yollar.

### Adım 7 — `sed` ile yerine koyma

```bash
sed -n '10,12p' access.log
sed 's/Mozilla\/5.0/TARAYICI/' access.log | head -n 3
sed -E 's/^([0-9]+\.[0-9]+)\.[0-9]+\.[0-9]+/\1.x.x/' access.log | head -n 3
```

**Açıklama:**

- `sed -n '10,12p'` yalnızca 10–12. satırları yazar: `-n` otomatik yazdırmayı kapatır, `p` istenen satırları yazdırır.
- `s/ESKİ/YENİ/` her satırda ilk eşleşmeyi değiştirir (sonuna `g` eklenirse hepsini). Kalıptaki `/` karakteri ayırıcıyla karıştığı için `\/` yazdık.
- Üçüncü komut IP adresinin son iki bölümünü maskeler: `-E` genişletilmiş regex, `( ... )` yakalanan grup, `\1` yerine koymada o grubun içeriği. Raporlarda kişisel bilgiyi gizlemek için kullanışlıdır.

**Gerçek çıktı (son komut; RHEL 10.3, GCP VM, 2026-12-07):**

```text
203.0.x.x - - [07/Dec/2026:09:00:12 +0300] "GET /index.html HTTP/1.1" 200 1043 "-" "curl/8.9.1"
198.51.x.x - - [07/Dec/2026:09:01:40 +0300] "GET /urunler HTTP/1.1" 200 2310 "-" "Mozilla/5.0"
192.0.x.x - - [07/Dec/2026:09:02:05 +0300] "GET /index.html HTTP/1.1" 200 1043 "-" "Mozilla/5.0"
```

Bu komutların hiçbiri `access.log`'u **değiştirmedi**; `sed` sonucu ekrana yazdı. Dosyayı yerinde değiştirmek için `-i` kullanılır. Bunu yalnızca bir kopya üzerinde deneyin:

```bash
cp access.log maskeli.log
sed -i.bak -E 's/^([0-9]+\.[0-9]+)\.[0-9]+\.[0-9]+/\1.x.x/' maskeli.log
head -n 1 maskeli.log
head -n 1 maskeli.log.bak
```

**Açıklama:** `-i.bak` dosyayı yerinde değiştirir ve değişmeden önceki halini `maskeli.log.bak` olarak saklar.

> **Uyarı (yıkıcı işlem):** `sed -i` (yedek uzantısı olmadan) değişikliği geri alınamaz şekilde yazar. Önce `-i` olmadan çalıştırıp çıktıyı kontrol edin.

### Adım 8 — Ana görev: "En çok istek atan 5 adres" raporu

Zinciri parça parça kurun ve her adımda çıktıya bakın:

```bash
awk '{print $1}' access.log | head -n 3
awk '{print $1}' access.log | sort | uniq -c | head -n 3
awk '{print $1}' access.log | sort | uniq -c | sort -rn | head -n 5
```

**Gerçek çıktı (son komut; RHEL 10.3, GCP VM, 2026-12-07):**

```text
      9 203.0.113.10
      7 198.51.100.7
      6 192.0.2.44
      5 203.0.113.25
      4 198.51.100.200
```

Raporu okunabilir bir biçimde (`IP ADET`) dosyaya yazın ve aynı anda ekranda görün:

```bash
awk '{print $1}' access.log | sort | uniq -c | sort -rn | head -n 5 | awk '{print $2, $1}' | tee en-cok-istek.txt
```

**Açıklama:** Sondaki `awk '{print $2, $1}'` sütunların yerini değiştirir ve `uniq -c`'nin eklediği baştaki boşlukları atar. `tee DOSYA` çıktıyı hem dosyaya yazar hem ekrana basar.

Kısa bir özet raporu hazırlayın:

```bash
{
  echo "== Erisim logu ozeti =="
  echo "Toplam istek: $(wc -l < access.log)"
  echo "Farkli IP: $(awk '{print $1}' access.log | sort -u | wc -l)"
  echo "404 sayisi: $(grep -c '" 404 ' access.log)"
  echo "5xx sayisi: $(awk '$9 >= 500' access.log | wc -l)"
  echo "== En cok istek atan 5 adres =="
  cat en-cok-istek.txt
} > rapor.txt
cat rapor.txt
```

**Açıklama:** `{ ...; }` (süslü parantez grubu) içindeki bütün komutların çıktısını tek seferde `rapor.txt`'ye yönlendirir. `$( ... )` içindeki komutun çıktısını metne yerleştirir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
== Erisim logu ozeti ==
Toplam istek: 37
Farkli IP: 8
404 sayisi: 6
5xx sayisi: 4
== En cok istek atan 5 adres ==
203.0.113.10 9
198.51.100.7 7
192.0.2.44 6
203.0.113.25 5
198.51.100.200 4
```

## Doğrulama

Beklenen sonucu bir dosyaya yazın ve sizin ürettiğiniz dosyayla karşılaştırın:

```bash
cd ~/metin-lab
cat > beklenen.txt <<'EOF'
203.0.113.10 9
198.51.100.7 7
192.0.2.44 6
203.0.113.25 5
198.51.100.200 4
EOF
diff beklenen.txt en-cok-istek.txt && echo "DOGRULAMA BASARILI"
```

**Açıklama:** `diff A B` iki dosyayı satır satır karşılaştırır; aynıysa hiçbir şey yazmaz ve `0` ile biter, bu durumda `&&` sayesinde `DOGRULAMA BASARILI` yazılır. Farklıysa farklı satırları `<` ve `>` işaretleriyle gösterir.

Beklenen:

| Kontrol | Beklenen |
|---|---|
| `diff` | `DOGRULAMA BASARILI` |
| `rapor.txt` | Toplam 37, farklı IP 8, 404 sayısı 6, 5xx sayısı 4 |
| `deneme.txt` | Yalnızca `ucuncu satir` |
| `maskeli.log` / `maskeli.log.bak` | İlki maskeli, ikincisi orijinal IP ile |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `wc -l access.log` 37 değil | Yapıştırma eksik veya `EOF` satırı başında boşluk | `rm access.log`; bloğu tekrar yapıştırın; son `EOF` satırı tek başına ve satır başında olmalı |
| Terminal `>` istemiyle bekliyor | Here-document bitmedi (son `EOF` okunmadı) veya kapanmamış tırnak | `Ctrl+C`, sonra bloğu tekrar yapıştırın |
| `uniq -c` aynı IP'yi birden çok satırda sayıyor | `sort` atlandı | `sort | uniq -c` |
| Sayılar beklenmedik sırada (ör. `9`, `23`'ün önünde) | `-n` olmadan `sort` sayıları metin olarak, karakter karakter karşılaştırır. Sonuç baştaki boşluklara ve dil ayarına (locale) bağlıdır: `uniq -c` sayıları boşlukla aynı genişliğe hizaladığı için orada düz `sort -r` çoğu zaman doğru görünür, ama hizalanmamış sayılarda `9` `23`'ün önüne geçer | Sayı sıralarken her zaman `sort -rn` (veya `sort -n`) kullanın |
| `grep -c 404` beklenenden fazla | Kalıp başka sütunlarla da eşleşti | Bağlamlı kalıp: `'" 404 '` |
| `sed: -e expression #1, char N: unknown option to 's'` | Kalıptaki `/` ayırıcıyla karıştı | `\/` yazın veya başka ayırıcı kullanın: `s|eski|yeni|` |
| `awk` çıktısı boş | Tek tırnak yerine çift tırnak; shell `$1`'i açtı | `awk '{print $1}'` (tek tırnak) |
| `rapor.txt` boş | Aynı dosyayı hem okuyup hem `>` ile yazdınız | Farklı hedef dosya kullanın |
| `diff` boşluk farkı gösteriyor | `awk '{print $2, $1}'` adımı atlandı | Adım 8'deki tam zinciri kullanın |

## Temizlik

> **Uyarı (yıkıcı işlem):** `~/metin-lab` dizini içindekilerle birlikte silinir. Challenge yapacaksanız temizliği sonra yapın.

```bash
cd ~
ls -d ~/metin-lab
rm -rf ~/metin-lab
```

**Temizliği doğrulama:**

```bash
ls -d ~/metin-lab
```

Beklenen: "No such file or directory".

## Challenge

`access.log` üzerinde, her biri **tek bir komut zinciri** olacak şekilde:

1. Saat başına istek sayısını bulun (`09`, `10`, `11` saatleri için kaç istek var?).
2. `404` hatası en çok hangi IP adresinden geliyor ve kaç tane?
3. `python-requests` istemcisini kullanan bütün **farklı** IP adreslerini listeleyin.
4. (İleri) `/api/` ile başlayan yollara gelen isteklerin ortalama yanıt boyutunu (bayt) hesaplayın.

**İpucu 1:** Zaman sütunu `$4` (`[07/Dec/2026:09:00:12`). `cut -d ':' -f 2` saati verir.
**İpucu 2:** Önce `404` satırlarını seçin (`awk` koşulu veya `grep`), sonra IP sütunuyla Adım 8'deki sayma zincirini kurun.
**İpucu 3:** `grep` + `awk '{print $1}'` + `sort -u`.
**İpucu 4:** `awk` içinde hem toplamı hem satır sayısını tutun; `END` bloğunda bölün. Koşul: `$7 ~ /^\/api\//`.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~6 dk, Adım 3–4 ~7 dk, Adım 5–6 ~8 dk, Adım 7 ~4 dk, Adım 8 ~6 dk.
- **Atlanamaz:** Adım 5 (`sort | uniq -c | sort -rn` kalıbı) ve Adım 8. Zaman daralırsa `awk`'ın `END` ve `-F` örnekleri ile `sed -E` grubu kısaltılabilir.
- **Pedagoji:** Zinciri öğrencilere hep **parça parça** kurdurun; her `|`'dan önce çıktıya baktırın. Sınıfa çıktıyı **tahmin ettirin** ("Bu komut kaç satır yazar?"), sonra çalıştırın — quiz'deki "pipe çıktısını tahmin etme" sorularının hazırlığı.
- **Takılma noktaları:** Here-document yapıştırma (bazı terminaller uzun yapıştırmada satır kaybedebilir — `wc -l` kontrolü bunun için); tek/çift tırnak karışıklığı (`awk` içinde `$1`); `>` ile dosya ezme.
- `sudo` gerekmez; paylaşımlı makinede de yapılabilir (her öğrenci kendi ev dizininde).
- Bu labdaki sayılar (37, 8, 6, 4, ilk beş IP) girdi sabit olduğu için deterministiktir; RHEL 10.3 GCP VM provasında birebir tuttu (`evidence/LAB-01-06.md`). Öğrencide farklı çıkıyorsa girdi dosyası eksik/yanlış yapıştırılmıştır (`wc -l access.log` → `37`).
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-07) |
| Tarih | 2026-12-07 |
| Ortam | RHEL 10.3 GCP VM (prova); sahibin çalıştırması bekleniyor |
| Ürün sürümleri | RHEL 10.3; GNU Awk 5.3.0; GNU coreutils 9.5 |
| Kanıt | `evidence/LAB-01-06.md` (VM provası; bütün çıktı satırları birebir tuttu) |
| Açık engeller | Yok |

## Kaynaklar

- `grep(1)`, `sed(1)`, `awk(1)` (GNU awk: `gawk(1)`), `sort(1)`, `uniq(1)`, `cut(1)`, `wc(1)`, `tee(1)`, `diff(1)`: lab makinesinde `man KOMUT`; çevrimiçi <https://man7.org/linux/man-pages/> (2026-12-07)
- `regex(7)` — POSIX temel ve genişletilmiş düzenli ifadeler: <https://man7.org/linux/man-pages/man7/regex.7.html> (2026-12-07)
- `bash(1)` — yönlendirme, here-document, komut gruplama: <https://man7.org/linux/man-pages/man1/bash.1.html> (2026-12-07)
- Apache HTTP Server, log dosyaları ve "combined" biçimi: <https://httpd.apache.org/docs/2.4/logs.html> (2026-12-07)
- RFC 5737 — belgelendirme için ayrılmış IPv4 adres blokları: <https://www.rfc-editor.org/rfc/rfc5737> (2026-12-07)
