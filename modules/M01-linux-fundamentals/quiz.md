# M01 — Değerlendirme

Bu belge, M01 Linux Temelleri modülünün öğrenme hedeflerini (H1–H7) ölçen soruları içerir. Cevaplar ve açıklamalar eğitmen dosyasındadır: `instructor/quiz-answers.md`.

**Süre:** ~45 dakika (Bölüm A–E) + ~30 dakika (Bölüm F, lab makinesinde) · **Soru sayısı:** 20 soru + 5 uygulamalı görev
**Not:** Soru metninin başındaki "(H3)" gibi etiket, sorunun hangi öğrenme hedefini ölçtüğünü gösterir. Bölüm F'yi RHEL 10 lab makinenizde, kitaba bakmadan, yalnızca `man` ve `--help` ile çözmeye çalışın.

## İçindekiler

- Bölüm A — Çoktan Seçmeli (7 soru)
- Bölüm B — Doğru / Yanlış, Gerekçesiyle (4 soru)
- Bölüm C — Komut Çıktısı Yorumlama (4 soru)
- Bölüm D — Komut Yazma (3 soru)
- Bölüm E — Sorun Giderme Senaryosu (2 soru)
- Bölüm F — RHCSA Tarzı Uygulamalı Görevler, RHEL 10 (5 görev)

---

## Bölüm A — Çoktan Seçmeli

**A1.** (H1) Aşağıdaki komutta hangisi **argümandır**?

```text
ls -l -a /etc
```

- a) `ls`
- b) `-l`
- c) `-a`
- d) `/etc`

**A2.** (H1) `echo '$HOME'` komutunun çıktısı nedir? (Kullanıcı `ogrenci`, ev dizini `/home/ogrenci`.)

- a) `/home/ogrenci`
- b) `$HOME`
- c) `ogrenci`
- d) Boş bir satır

**A3.** (H3) `ls -l` çıktısında bir dosyanın izinleri `-rw-r-----` görünüyor. Sekizlik (octal) karşılığı nedir?

- a) `604`
- b) `640`
- c) `460`
- d) `750`

**A4.** (H3) `ogrenci1` kullanıcısı `proje` ve `gelistirici` gruplarının üyesidir. Bir yönetici şu komutu çalıştırıyor:

```bash
sudo usermod -G muhasebe ogrenci1
```

Sonuçta ne olur?

- a) `ogrenci1` üç grubun (`proje`, `gelistirici`, `muhasebe`) üyesi olur.
- b) `ogrenci1` yalnızca `muhasebe` ek grubunun üyesi kalır; diğer ek gruplardan çıkarılır.
- c) Komut hata verir, çünkü `-G` tek başına kullanılamaz.
- d) `muhasebe` grubu `ogrenci1`'in birincil grubu olur.

**A5.** (H4) Bir terminalde `kill 12345` yazdınız ve `-9` gibi bir seçenek eklemediniz. Süreç 12345'e hangi sinyal gönderilir?

- a) `SIGKILL` (9), süreç hemen ölür.
- b) `SIGINT` (2), `Ctrl+C` ile aynı.
- c) `SIGTERM` (15), süreç temiz kapanma fırsatı bulur.
- d) `SIGHUP` (1), süreç yapılandırmasını yeniden okur.

**A6.** (H5) Bir meslektaşınız şöyle söylüyor: "`sudo systemctl start httpd` yazdım, servis çalışıyor. Sunucu yeniden başlayınca da çalışacak." Bu söz için doğru değerlendirme hangisidir?

- a) Doğru; `start` servisi hem şimdi hem açılışta başlatır.
- b) Yanlış; `start` yalnızca şimdi başlatır. Açılışta başlaması için `sudo systemctl enable httpd` gerekir.
- c) Yanlış; açılışta başlaması için `sudo systemctl reload httpd` gerekir.
- d) Doğru; `httpd` gibi paketle gelen servisler her zaman açılışta başlar.

**A7.** (H6) Normal kullanıcıyla `sudo echo "satir" > /etc/ornek.conf` komutunu çalıştırıyorsunuz ve "Permission denied" alıyorsunuz. Neden?

- a) `echo` komutu `sudo` ile çalıştırılamaz.
- b) `/etc` dizini yazmaya tamamen kapalıdır, root bile yazamaz.
- c) `>` yönlendirmesini `sudo` değil, sizin (normal kullanıcı) shell'iniz yapar; dosya sizin yetkinizle açılmaya çalışılır.
- d) `>` yalnızca `/tmp` altında çalışır.

---

## Bölüm B — Doğru / Yanlış (Gerekçesiyle)

Her ifade için "Doğru" veya "Yanlış" yazın ve **bir cümleyle gerekçelendirin**.

**B1.** (H2) `rm rapor.txt` ile silinen dosya çöp kutusuna taşınır ve oradan geri alınabilir.

**B2.** (H3) Bir dosyayı silebilmek için, dosyanın kendisinde yazma (`w`) izninizin olması gerekir.

**B3.** (H7) Anahtar tabanlı SSH girişini kurarken **özel anahtar** (`id_ed25519`) sunucudaki hedef kullanıcının `~/.ssh/authorized_keys` dosyasına eklenir.

**B4.** (H4) `rpm -q httpd` komutu paket depolarına bağlanır ve `httpd` paketinin depodaki en güncel sürümünü gösterir.

---

## Bölüm C — Komut Çıktısı Yorumlama

**C1.** (H1) Aşağıdaki komutları sırayla çalıştırıyorsunuz. `/olmayan-dizin` diye bir dizin yoktur.

```bash
ls /etc > /dev/null
echo $?
ls /olmayan-dizin
echo $?
ls /olmayan-dizin || echo "yok"
```

a) İki `echo $?` hangi değerleri yazar (ikincisi için "sıfırdan farklı bir sayı" demeniz yeterlidir)? Bunlar ne anlama gelir?
b) Son satır ekrana ne yazdırır?

**C2.** (H3) Bir ortak dizinin `ls -ld` çıktısı şöyledir:

```text
drwxr-x---. 2 ogrenci1 proje 4096 Dec  7 10:15 /srv/rapor
```

a) Dizinin sahibi, grubu ve sekizlik izni nedir?
b) `proje` grubunun üyesi olan, ama dizinin sahibi olmayan `ogrenci2` bu dizinde ne yapabilir, ne yapamaz? (Listeleme, içine girme, yeni dosya oluşturma.)
c) Ne `ogrenci1` ne de `proje` üyesi olan `ogrenci3` ne yapabilir?

**C3.** (H5) Bir servisin durumu şöyle görünüyor:

```text
● httpd.service - The Apache HTTP Server
     Loaded: loaded (/usr/lib/systemd/system/httpd.service; disabled; preset: disabled)
     Active: active (running) since Mon 2026-12-07 10:20:31 +03; 2min ago
   Main PID: 4321 (httpd)
```

a) Servis şu an çalışıyor mu?
b) Sunucu yeniden başlatılırsa servis kendiliğinden başlar mı? Neden?
c) Bunu düzeltmek için tek komut yazın.

**C4.** (H6) Aşağıdaki zincirin çıktısını tahmin edin.

```bash
printf 'kedi\nkopek\nkedi\nkus\nkedi\nkopek\n' | sort | uniq -c | sort -rn | head -n 2
```

a) İki çıktı satırı nedir (boşlukları önemsemeyin)?
b) Zincirdeki ilk `sort` silinirse sonuç neden bozulur?

---

## Bölüm D — Komut Yazma

Yalnızca komutu yazın; modülde öğrendiğiniz araçları kullanın.

**D1.** (H6) Elinizde modülle birlikte gelen `access.log` dosyası var (her satırda 9. sütun HTTP durum kodudur). Durum kodu **500** olan satırların sayısını tek bir pipe zinciriyle yazdırın. (Beklenen sonuç, lab dosyasında `4`.)

**D2.** (H5) İki komut yazın:
a) `httpd` servisinin son 20 log satırını, sayfalamasız (`less` açmadan) gösteren komut.
b) Bu açılıştan beri `err` ve daha ciddi düzeydeki kayıtlardan **son 10 tanesini** gösteren komut.

**D3.** (H2) Ev dizininizdeki `belgeler` dizinini gzip ile sıkıştırılmış `belgeler.tar.gz` arşivine koyun; arşivin içeriğini açmadan listeleyin; sonra arşivi, önceden oluşturduğunuz `acilan` dizinine açın. Gerekli komutları yazın (`acilan` dizinini oluşturan komut dahil toplam dört komut).

---

## Bölüm E — Sorun Giderme Senaryosu

**E1.** (H7, H3) `uzak1` kullanıcısı için sunucuya genel anahtarı yerleştirdiniz, ama istemciden bağlanırken hâlâ parola soruyor (veya `Permission denied (publickey)` alıyorsunuz). Sunucuda kontrol ettiğinizde şunu görüyorsunuz:

```text
drwxrwxr-x. 2 root   root   4096 Dec  7 13:03 .ssh
-rw-rw-r--. 1 root   root     98 Dec  7 13:03 authorized_keys
```

a) Sorunları belirtin (en az iki).
b) Düzeltmek için gereken komutları yazın.
c) İstemci tarafında ve sunucuda sorunun ayrıntısını nereden okursunuz?

**E2.** (H5, H4) `sudo systemctl start httpd` komutu hata verdi: servis başlamıyor. İlk beş adımda hangi komutlarla ilerlersiniz? Her komutun neyi göstereceğini bir cümleyle açıklayın. Düzelttikten sonra "çözüldü" demek için hangi iki kontrolü yaparsınız?

---

## Bölüm F — RHCSA Tarzı Uygulamalı Görevler (RHEL 10)

> **Not:** M01 bir sınav hazırlık modülü değildir; bu görevler, RHCSA sınavındaki çalışma biçimini (kısa görev tanımı, sonucu **kendiniz doğrulama**, yeniden başlatmadan sonra da çalışma) denemeniz içindir. Görevleri **RHEL 10 lab makinesinde**, `sudo` yetkili normal kullanıcıyla çözün. Her görevin sonunda sonucu bir komutla kanıtlayın. Görevleri bitirince oluşturduğunuz kullanıcı, grup, dosya ve paketleri temizleyin. Ayrıntılar bölüm 2.1'deki RHCSA tablosundadır; `sudoers`, SELinux, depolama ve güvenlik duvarı bu modülün dışındadır (M11).

**F1.** (H3) **Kullanıcılar, gruplar ve ortak dizin.**
- `proje` adlı bir grup oluşturun.
- `ali` ve `veli` adlı iki kullanıcı oluşturun. Yalnızca `ali`'yi `proje` grubuna ek grup olarak ekleyin (başka grupları silmeden).
- `/srv/proje` dizinini oluşturun. Grubu `proje` olsun; `proje` grubunun üyeleri dizinde dosya oluşturup silebilsin, diğerleri hiçbir şey yapamasın. Dizinde oluşturulan yeni dosyalar otomatik olarak `proje` grubuna ait olsun (setgid).
- Sonucu `id ali`, `id veli` ve `ls -ld /srv/proje` ile kanıtlayın.

**F2.** (H4, H5) **Paket ve servis.**
- `httpd` paketini kurun.
- Servisi **hem şimdi başlatın hem açılışta başlayacak şekilde** etkinleştirin (tek komutla).
- Doğrulama: `systemctl is-active httpd` ve `systemctl is-enabled httpd` çıktılarını gösterin. Paketin kurulu olduğunu `rpm -q httpd` ile kanıtlayın.

**F3.** (H4) **Süreç yönetimi.**
- Arka planda iki süreç başlatın: `sleep 600 &` ve `sleep 700 &`.
- `pgrep -a sleep` ile PID'lerini bulun; `sleep 700` sürecini **nazikçe** (varsayılan sinyalle) sonlandırın, `sleep 600` sürecini ise `pkill` ile adına/komutuna göre sonlandırın.
- Ayrıca sistemde **en çok bellek kullanan 3 süreci** gösteren komutu yazıp çalıştırın.
- Doğrulama: `pgrep -a sleep || echo "sleep sureci kalmadi"`.

**F4.** (H2, H6, H5) **Arşiv, yönlendirme ve log.**
- `/etc/ssh` dizinini `/tmp/ssh-yedek.tar.gz` adlı gzip'li bir arşive koyun (not: bazı dosyalar için `sudo` gerekebilir) ve arşivin içeriğini listeleyin.
- Bu açılıştan beri `err` düzeyindeki **son 10** journal kaydını `~/hatalar.txt` dosyasına yazın (sayfalamasız).
- `~/hatalar.txt` dosyasındaki satır sayısını gösterin.

**F5.** (H7) **Anahtar tabanlı SSH.**
- Kendi kullanıcınız için parolasız bir `ed25519` anahtar çifti üretin (`~/.ssh/id_ed25519`).
- Genel anahtarı kendi `~/.ssh/authorized_keys` dosyasına ekleyin; `~/.ssh` dizini `700`, `authorized_keys` dosyası `600` olsun.
- `ssh localhost 'whoami; hostname'` komutunun **parola sormadan** çalıştığını gösterin. (Sunucu `sshd` çalışıyor olmalıdır: `systemctl is-active sshd`.)

> **Uyarı:** F5'te kendi `~/.ssh/authorized_keys` dosyanızı düzenlediğiniz için, GCP VM'de çalışıyorsanız bulut aracısının yönettiği dosyayı bozmayın: satırı **ekleyin** (`>>`), dosyayı `>` ile ezmeyin. Bu görevi mümkünse yerel VM'de yapın.
