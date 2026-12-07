# M01 — Quiz Cevap Anahtarı

Bu belge `quiz.md` sorularının doğru cevaplarını, çeldiricilerin neden yanlış olduğunu, ilgili ders notu bölümünü ve lab adımını verir. **Öğrencilere dağıtılmaz.**

## Hedef kapsama özeti

| Hedef | Sorular |
|---|---|
| H1 — komut yapısı, yardım, çıkış kodu | A1, A2, C1 |
| H2 — dosya sistemi, dosya/dizin işlemleri | B1, D3, F4 |
| H3 — izinler, sahiplik, kullanıcı/grup | A3, A4, B2, C2, E1, F1 |
| H4 — süreçler, paketler | A5, B4, E2, F2, F3 |
| H5 — `systemctl`, `journalctl` | A6, C3, D2, E2, F2, F4 |
| H6 — `grep`/`sed`/`awk`, yönlendirme, pipe | A7, C4, D1, F4 |
| H7 — SSH, temel ağ komutları | B3, E1, F5 |

Her hedef en az iki soruyla ölçülür. Puanlama önerisi: A–C bölümleri soru başına 1 puan; D ve E bölümleri soru başına 3 puan (komut doğruluğu, açıklama, doğrulama adımı); F görevleri görev başına 4 puan (4 puan: komutlar doğru ve doğrulama kanıtlı; 2 puan: çalışıyor ama doğrulama yok veya `chmod 777` benzeri gevşek çözüm; 0 puan: çalışmıyor).

> **Not:** Eğitmen, bu dosyadaki komutları sınıfa vermeden önce kendi lab makinesinde bir kez çalıştırmalıdır. Örnek çıktı satırları temsilidir; sürümlere göre biçim farkı olabilir.

---

## Bölüm A — Çoktan Seçmeli

**A1. Doğru: d)** `/etc`.
Komut + seçenek + argüman yapısında `ls` komuttur, `-l` ve `-a` seçeneklerdir (komutun nasıl çalışacağını belirler), `/etc` ise komutun üzerinde çalıştığı şeydir, yani argümandır.
Çeldiriciler: a) komutun kendisidir; b) ve c) seçeneklerdir. Seçenek ile argüman karışıklığı, yeni başlayanların en sık hatasıdır.
Hedef: H1 · Ders notu 5.1 · LAB-01-01 adım 1–4.

**A2. Doğru: b)** `$HOME`.
Tek tırnak hiçbir şeyi açmaz; `$HOME` olduğu gibi yazılır. Çift tırnak (`"$HOME"`) veya tırnaksız yazım olsaydı `/home/ogrenci` çıkardı.
Çeldiriciler: a) çift tırnak/tırnaksız davranışıdır; c) `$USER` değerine benzer bir tuzaktır; d) tanımsız değişkenin davranışıdır, burada değişken açılmaz bile.
Hedef: H1 · Ders notu 5.1 ("Tırnak ve kaçış") · LAB-01-01.

**A3. Doğru: b)** `640`.
`rw-` = 4+2 = 6, `r--` = 4, `---` = 0 → `640`.
Çeldiriciler: a) `604` basamak sırasını (sahip-grup-diğer) karıştırır; c) `460` sırayı ters çevirir; d) `750` `rwxr-x---` değeridir.
Hedef: H3 · Ders notu 5.4 ("Sekizlik gösterim") · LAB-01-02 adım 6–7.

**A4. Doğru: b)** Kullanıcı yalnızca `muhasebe` ek grubunun üyesi kalır.
`-a` (append, ekle) olmadan `-G`, kullanıcının ek gruplarını verilen listeyle **değiştirir**. Doğru komut `sudo usermod -aG muhasebe ogrenci1` olurdu.
Çeldiriciler: a) `-aG` ile olacak sonuçtur; c) `-G` tek başına geçerli bir kullanımdır, hata vermez (asıl tehlike sessizce çalışmasıdır); d) `-G` birincil grubu değil ek grupları ayarlar (birincil grup için `-g` gerekir; bu modülde anlatılmaz).
Hedef: H3 · Ders notu 5.5 (Komutlar tablosundaki uyarı) · LAB-01-03.

**A5. Doğru: c)** `SIGTERM` (15).
`kill`'in varsayılan sinyali `SIGTERM`'dir: süreç yakalayıp işini bitirerek temiz kapanabilir. `SIGKILL` (`kill -9`) yalnızca süreç `SIGTERM`'e yanıt vermiyorsa son çare olarak kullanılır. Kubernetes de Pod silerken aynı sırayı izler: önce `SIGTERM`, bekleme süresi (varsayılan 30 saniye) sonunda `SIGKILL`.
Çeldiriciler: a) `-9` yazılsaydı doğru olurdu; b) `SIGINT` `Ctrl+C`'nin sinyalidir; d) `SIGHUP` terminal kapanması sinyalidir.
Hedef: H4 · Ders notu 5.6 ("Sinyaller ve `kill`") · LAB-01-04 (`kibar.sh` / `inatci.sh`).

**A6. Doğru: b)**
`start` servisi şimdi başlatır ama kalıcı değildir; `enable` servisi açılışta başlayacak şekilde işaretler ama şimdi başlatmaz. İkisini birden `sudo systemctl enable --now httpd` yapar.
Çeldiriciler: a) en yaygın yanlış kanıdır ("servis başlattım, her zaman gelir"); c) `reload` yapılandırmayı yeniden yükler, açılışla ilgisi yoktur; d) paketle gelen servisler genellikle `disabled` kurulur (örnekteki `preset: disabled`).
Hedef: H5 · Ders notu 5.8 · LAB-01-05 (`reboot` sonrası kontrol).

**A7. Doğru: c)**
`>` yönlendirmesini komuttan önce shell yapar. `sudo` yalnızca `echo`'yu yükseltir; dosyayı ise sizin yetkisiz shell'iniz açmaya çalışır. Doğrusu: `echo "satir" | sudo tee /etc/ornek.conf` (eklemek için `sudo tee -a`).
Çeldiriciler: a) `sudo echo` çalışır, sorun orada değildir; b) root `/etc` altına yazabilir; d) `>` her yerde çalışır, yetkiye tabidir.
Hedef: H6 · Ders notu 5.10 (uyarı kutusu) · LAB-01-06.

---

## Bölüm B — Doğru / Yanlış

**B1. Yanlış.** Linux komut satırında "çöp kutusu" yoktur; `rm` ile silinen dosya geri gelmez. Bu yüzden `rm -rf` ve değişkenli yollarda dikkat gerekir; emin değilseniz önce aynı kalıbı `ls` ile deneyin.
Hedef: H2 · Ders notu 5.3 (yıkıcı işlem uyarısı) · LAB-01-01.

**B2. Yanlış.** Dosyayı silme hakkı dosyanın kendi iznine değil, **bulunduğu dizinin** `w` iznine bağlıdır (ve dizinde `x` gerekir). Dosyanın kendisinde `w` olmasa bile dizinde `w` varsa silebilirsiniz; tersine, dosyada `w` olsa da dizinde yoksa silemezsiniz (`/tmp`'deki sticky bit bu kuralı ek olarak sınırlar).
Hedef: H3 · Ders notu 5.4 ("Dikkat" kutusu) · LAB-01-02.

**B3. Yanlış.** `authorized_keys` dosyasına **genel anahtar** (`.pub`) eklenir; özel anahtar istemcide kalır ve ağdan hiç geçmez. Özel anahtarı sunucuya koymak, onu ifşa etmektir.
Hedef: H7 · Ders notu 5.11 · LAB-01-07 adım 5–6.

**B4. Yanlış.** `rpm -q` yalnızca **bu makinede kurulu** paketlerin yerel veritabanına bakar; depolara bağlanmaz. Depodaki sürümü `dnf info httpd` gösterir (internet/abonelik gerekir).
Hedef: H4 · Ders notu 5.7 · LAB-01-04 adım 6–8.

---

## Bölüm C — Komut Çıktısı Yorumlama

**C1.**
a) İlk `echo $?` → `0` (başarı). İkincisi → sıfırdan farklı bir sayı, tipik olarak `2` (hata). Çıkış kodu `0` = başarı, başka her değer hata demektir; betikler ve Kubernetes (container'ın ana süreci sıfırdan farklı kodla biterse hata) buna bakar.
b) `ls` önce hata mesajını yazar (`ls: cannot access '/olmayan-dizin': No such file or directory`), ardından `||` sayesinde (komut başarısız olduğu için) `yok` yazılır. `||` yalnızca soldaki komut başarısızsa sağdakini çalıştırır.
Puanlama ipucu: yalnızca "yok" yazanlar hata mesajının (stderr) de ekrana gittiğini atlamıştır.
Hedef: H1 · Ders notu 5.1 ("Çıkış kodu: `$?`") · LAB-01-01.

**C2.**
a) Sahip `ogrenci1`, grup `proje`, izin `drwxr-x---` = `750`.
b) `ogrenci2` grup üçlüsüne (`r-x`) tabidir: dizini **listeleyebilir** (`r`) ve içine **girebilir** (`x`); yeni dosya oluşturamaz/silemez (`w` yok).
c) `ogrenci3` "diğerleri" üçlüsüne (`---`) tabidir: listeleyemez, giremez, hiçbir şey yapamaz. (Root bu denetimlere takılmaz.)
Çözümde `w` ve `x` anlamlarının dizinde farklı olduğunu vurgulayın.
Hedef: H3 · Ders notu 5.4 (dizinde `r`/`w`/`x` tablosu) · LAB-01-02, LAB-01-03.

**C3.**
a) Evet; `Active: active (running)`.
b) Hayır; `Loaded` satırındaki `disabled` servisin açılışta başlamayacağını gösterir (`start` yapılmış ama `enable` yapılmamıştır).
c) `sudo systemctl enable httpd` (isterseniz `enable --now` ile; servis zaten çalıştığı için `enable` yeterlidir). Doğrulama: `systemctl is-enabled httpd` → `enabled`.
Hedef: H5 · Ders notu 5.8 ("`systemctl status` çıktısını okumak") · LAB-01-05.

**C4.**
a)
```text
      3 kedi
      2 kopek
```
(`uniq -c` sayıyı başa yazar; `sort -rn` sayıya göre büyükten küçüğe sıralar; `head -n 2` ilk iki satırı alır. `kus` 1 kez geçtiği için dışarıda kalır.)
b) `uniq` yalnızca **ardışık** tekrarları birleştirir. `sort` olmadan `kedi`, `kopek`, `kedi`, ... ardışık olmadığı için hepsi ayrı satırlar olarak `1` sayısıyla çıkar.
Hedef: H6 · Ders notu 5.10 ("Zincir kurmak") · LAB-01-06.

---

## Bölüm D — Komut Yazma

**D1.** Kabul edilen cevaplar:

```bash
awk '$9 == 500' access.log | wc -l
```

Eşdeğer: `awk '{print $9}' access.log | grep -c '^500$'` veya `awk '{print $9}' access.log | sort | uniq -c` çıktısından 500'ün sayısına bakmak. Lab dosyasında sonuç `4` (`/api/urunler/42` isteği dört kez 500 döndürür).
Yaygın hata: `grep 500 access.log` yazmak; 500 sayısı başka sütunlarda da geçebilir (ör. boyut). Sütuna göre koşul daha güvenlidir.
Hedef: H6 · Ders notu 5.10 · LAB-01-06.

**D2.**
a) `sudo journalctl -u httpd -n 20 --no-pager`
b) `sudo journalctl -p err -b --no-pager | tail -n 10`
Notlar: `-u` birim, `-n` son N satır, `-p err` önem düzeyi (err ve daha ciddi), `-b` bu açılış, `--no-pager` sayfalamasız çıktı. Kısmi puan: `sudo` olmadan yazılan komutlar normal kullanıcıda yalnızca kendi loglarını gösterir.
Hedef: H5 · Ders notu 5.9 · LAB-01-05.

**D3.**
```bash
tar -czf belgeler.tar.gz belgeler
tar -tzf belgeler.tar.gz
mkdir acilan
tar -xzf belgeler.tar.gz -C acilan
```
`-c` oluştur, `-t` listele, `-x` aç, `-z` gzip, `-f` arşiv adı (hemen ardından gelir), `-C` hedef dizin. Sık hata: `-f`'den sonra başka bir seçenek yazmak (`tar -cfz ...` arşive `z` adını verir).
Hedef: H2 · Ders notu 5.3 ("Arşivleme: `tar`") · LAB-01-02.

---

## Bölüm E — Sorun Giderme Senaryosu

**E1.**
a) (1) `.ssh` dizini ve `authorized_keys` dosyasının **sahibi root**; olması gereken hedef kullanıcı `uzak1`. (2) `.ssh` dizini `775` ve dosya `664`: grup ve diğerleri yazabiliyor; `sshd` fazla açık izinleri güvenlik için reddeder. Doğru değerler: dizin `700`, dosya `600`. (Kısmen: SELinux etiketi de yanlış olabilir.)
b)
```bash
sudo chown -R uzak1:uzak1 /home/uzak1/.ssh
sudo chmod 700 /home/uzak1/.ssh
sudo chmod 600 /home/uzak1/.ssh/authorized_keys
sudo restorecon -Rv /home/uzak1/.ssh
```
c) İstemcide `ssh -v ...` (hangi anahtarın denendiği, nerede reddedildiği); sunucuda `sudo journalctl -u sshd -n 20` (sshd'nin "bad ownership or modes" gibi nedeni burada yazar).
Puanlama: a) 1 puan, b) 1 puan, c) 1 puan. `chmod 777` veya `PermitRootLogin`/`sshd_config` değiştirmek yanlış yönlendirmedir.
Hedef: H7, H3 · Ders notu 5.11 (dosya/izin tablosu), 11 (belirti tablosu) · LAB-01-07 adım 6–7.

**E2.** Örnek akış (bölüm 11 "Servis başlamıyor"):
1. `systemctl status httpd` → `Active:` satırı (`failed`/`inactive`) ve en alttaki son log satırları.
2. `sudo journalctl -u httpd -n 50 --no-pager` → ilk hata mesajı (kök nedene en yakın olan genellikle **ilk** hatadır).
3. Servisin kendi yapılandırma denetimi: `httpd -t` → yapılandırma sözdizimi hatası ve satır numarası.
4. `sudo ss -tlnp` → port 80 başka bir süreç tarafından tutuluyor mu ("Address already in use").
5. Uygulamanın kendi log dizini: `/var/log/httpd/error_log`.
Çözdükten sonra: `sudo systemctl restart httpd`, ardından (1) `systemctl is-active httpd` → `active` ve (2) servisin işini yaptığını doğrulamak, örn. `curl -I http://localhost` ile durum kodu (`curl -I` ve `ss` modülde anlatılır). Açılışta gelmesi isteniyorsa `systemctl is-enabled httpd` de eklenebilir.
Hedef: H5, H4 · Ders notu 11 ("Servis başlamıyor"), 5.8, 5.9 · LAB-01-05.

> **Not:** README `LAB-01-08` (başlamayan servis challenge'ı) için bir çözüm anahtarı gerektirir; bu belge yalnızca quiz içindir. Challenge çözümü `instructor/challenge-solutions.md` dosyasında tutulur.

---

## Bölüm F — RHCSA Tarzı Uygulamalı Görevler (RHEL 10)

Hedef: Her görev "komutları yaz, sonucu kanıtla" biçimindedir. Birden çok doğru yol olabilir; sonuç ve kanıt belirleyicidir. RHEL 10'da `useradd` ev dizinini varsayılan olarak oluşturur ve her kullanıcıya aynı adlı özel grup verir.

**F1. Kullanıcılar, gruplar ve ortak dizin** (H3) — Ders notu 5.4, 5.5 · LAB-01-03 (challenge)

```bash
sudo groupadd proje
sudo useradd ali
sudo useradd veli
sudo usermod -aG proje ali
sudo mkdir /srv/proje
sudo chgrp proje /srv/proje
sudo chmod 2770 /srv/proje
id ali
id veli
ls -ld /srv/proje
```

Beklenen: `id ali` çıktısında `proje` grubu var, `id veli` çıktısında yok. `ls -ld` çıktısı `drwxrws---` ile başlar ve grup `proje`'dir (`s` = setgid, `770` = sahip ve grup tam, diğerleri hiç).
Sık hatalar: `-a` olmadan `-G` kullanmak (`ali`'nin diğer ek gruplarını siler); `chmod 770` yazıp setgid'i unutmak (yeni dosyalar oluşturanın birincil grubunu alır); `chmod 777` yapmak. Not: `su - ali` ile oturum açmak parola gerektirir (`sudo passwd ali`); görevde gerekmez.
Temizlik:
```bash
sudo userdel -r ali
sudo userdel -r veli
sudo groupdel proje
sudo rmdir /srv/proje
```

**F2. Paket ve servis** (H4, H5) — Ders notu 5.7, 5.8 · LAB-01-04, LAB-01-05

```bash
sudo dnf install -y httpd
sudo systemctl enable --now httpd
systemctl is-active httpd
systemctl is-enabled httpd
rpm -q httpd
```

Beklenen: `active`, `enabled`, `httpd-<sürüm>` biçiminde paket adı. Kısmi puan: `start` ve `enable` ayrı iki komutla yapılmışsa tam puan; yalnızca `start` yapılmışsa açılışta gelmez (A6).
Temizlik: `sudo systemctl disable --now httpd` ve `sudo dnf remove -y httpd`.

**F3. Süreç yönetimi** (H4) — Ders notu 5.6 · LAB-01-04

```bash
sleep 600 &
sleep 700 &
pgrep -a sleep
kill PID_OF_SLEEP_700
pkill -f 'sleep 600'
ps aux --sort=-%mem | head -n 4
pgrep -a sleep || echo "sleep sureci kalmadi"
```

(`PID_OF_SLEEP_700`, `pgrep -a sleep` çıktısındaki sayıdır.) Beklenen: son komut `sleep sureci kalmadi` yazar; `head -n 4` başlık + 3 süreç satırı gösterir. İş denetimi alternatifi: `kill %2`. Dikkat: `pkill sleep` ad ile eşleştirdiği için **her** `sleep` sürecini öldürür; görevde tek hedef istendiğinde `-f` ile komut satırı kalıbını kullanmak veya PID'yi kullanmak doğrudur. `kill -9` ilk tercih olarak yazılmışsa puan kırılır (A5).

**F4. Arşiv, yönlendirme ve log** (H2, H6, H5) — Ders notu 5.3, 5.9, 5.10 · LAB-01-02, LAB-01-05, LAB-01-06

```bash
sudo tar -czf /tmp/ssh-yedek.tar.gz /etc/ssh
tar -tzf /tmp/ssh-yedek.tar.gz
sudo journalctl -p err -b --no-pager | tail -n 10 > ~/hatalar.txt
wc -l ~/hatalar.txt
```

Beklenen: arşiv listesinde `etc/ssh/...` yolları (`tar` baştaki `/` karakterini atar); `wc -l` en fazla 10 gösterir (az hata varsa daha az). `sudo` önekine rağmen `> ~/hatalar.txt` yönlendirmesi sizin kendi ev dizininize yazıldığı için çalışır; hedef `/etc` gibi bir yer olsaydı `sudo tee` gerekirdi (A7). Sık hata: `--no-pager` yazmayıp `less`'e düşmek.
Temizlik: `rm /tmp/ssh-yedek.tar.gz ~/hatalar.txt`.

**F5. Anahtar tabanlı SSH** (H7) — Ders notu 5.11 · LAB-01-07

```bash
ssh-keygen -t ed25519 -N '' -f ~/.ssh/id_ed25519
cat ~/.ssh/id_ed25519.pub >> ~/.ssh/authorized_keys
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
ssh localhost 'whoami; hostname'
```

Beklenen: kullanıcı adı ve makine adı, parola sorulmadan yazılır. İlk bağlantıda host parmak izi sorusu çıkar (`yes`). `ssh-keygen` zaten bir anahtar varsa üzerine yazmak için onay ister; mevcut anahtarınızı ezmemek için `n` deyin ve başka bir `-f` yolu kullanın. İzinler yanlışsa `sshd` anahtarı reddeder (E1). `ssh -F`/`ssh-copy-id` yerine `localhost` kullanımı lab makinesinde tek makineyle pratik yapmak içindir.
Temizlik: eklediğiniz satırı `authorized_keys`'ten silin (GCP VM'de dosyanın geri kalanına dokunmayın) ve oluşturduğunuz `id_ed25519` / `id_ed25519.pub` dosyalarını kaldırın; kendi anahtarlarınız varsa onları silmeyin.

---

## Genel değerlendirme notları (eğitmen)

- **En sık yanlış kavramlar:** `start` ile `enable` (A6, C3, F2); `usermod -G` ile `-aG` (A4, F1); silme hakkının dizinden gelmesi (B2); `sudo` ile yönlendirme (A7, F4); `rpm` ile `dnf` farkı (B4).
- **Eşik önerisi:** A–E toplamı 20 sorudan en az 14 doğru; H başına en az bir doğru cevap. Eşiğin altındaki öğrenciye zayıf kaldığı hedefin ilgili labını tekrarlatın (hedef–lab tablosu: README bölüm 2).
- **Bölüm F** puanlaması: sonuçtan çok **doğrulama kanıtına** bakın; RHCSA sınavı da sonucu çalışır halde, yeniden başlatmadan sonra bile geçerli ister.
