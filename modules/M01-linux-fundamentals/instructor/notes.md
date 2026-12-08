# M01 — Eğitmen Notları

Bu dosya, M01'i sınıfta anlatacak eğitmen için zaman planını, demo özetini, vurgulanacak noktaları, sınıf sorularını, sık öğrenci hatalarını, ders öncesi hazırlığı ve ders sonrası sıfırlamayı içerir. Öğrencilere dağıtılmaz.

## İçindekiler

1. Bölüm bazında zaman planı
2. Demo senaryosu
3. Vurgulanacak noktalar
4. Sınıfa sorulacak sorular
5. Sık yapılan öğrenci hataları
6. Ders öncesi ortam hazırlığı
7. Ders sonrası sıfırlama
8. Ek: README – plan – slayt eşlemesi

---

## 1. Bölüm bazında zaman planı

M01'in planlanan süresi teori 180 dk + lab ~240 dk'dır; demo, molalar, açılış ve kapanışla birlikte toplam ~8,5 saat eder. Bu kadar komut yoğun bir modülü tek günde vermek öğrenciyi yorar. **Önerilen model: üç oturum.**

### Model A (önerilen): üç oturum, her biri ~3 saat

**Oturum 1 — Shell, dosya sistemi, izinler (S1–S2)**

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 15 dk | Açılış; herkes lab makinesine girdi mi? (bölüm 6.3'teki ön kontrol komutları) | — | Giremeyen öğrenciyi hemen bir arkadaşıyla eşleyin; sorunu molada çözün. |
| 0:15 | 30 dk | README 1–5.2: neden Linux, shell ve komut yapısı, dosya sistemi hiyerarşisi | S1 | `$?` ve `type`'ı canlı gösterin. |
| 0:45 | 35 dk | `LAB-01-01` | S1 | Hızlı bitenleri challenge'a yönlendirin. |
| 1:20 | 10 dk | Mola | | |
| 1:30 | 30 dk | README 5.3–5.4: dosya işlemleri, izinler ve sahiplik | S2 | Sekizlik tabloyu tahtaya yazın, ders boyunca kalsın. |
| 2:00 | 40 dk | `LAB-01-02` | S2 | Adım 6–10 **atlanamaz**. |
| 2:40 | 5 dk | Özet; ödev: kaçırılan challenge'lar | — | |

Toplam: ~2 sa 45 dk.

**Oturum 2 — Kullanıcılar, süreçler, paketler, servisler (S3–S5)**

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 5 dk | Önceki oturumun tekrarı: "`rwxr-x---` kim ne yapar?" | — | |
| 0:05 | 15 dk | README 5.5: kullanıcılar, gruplar, `sudo` | S3 | GCP uyarısını (kendi kullanıcınıza `usermod -G` yok) burada söyleyin. |
| 0:20 | 25 dk | `LAB-01-03` | S3 | |
| 0:45 | 20 dk | README 5.6–5.7: süreçler, sinyaller, paket yönetimi | S4 | Ağ zayıfsa anlatımın başında herkese `LAB-01-04` Adım 7'yi (`sudo dnf install httpd`) başlattırın, paket listesini okutup `y` dedirtin; indirme anlatım sırasında biter. |
| 1:05 | 30 dk | `LAB-01-04` | S4 | `137 = 128 + 9` hesabını tahtaya yazın. |
| 1:35 | 10 dk | Mola | | |
| 1:45 | 25 dk | README 5.8–5.9: `systemd`, `journald` | S5 | `start`/`enable` farkı **atlanamaz**. |
| 2:10 | 12 dk | Demo: bozuk servis ([`demo-script.md`](demo-script.md)) | S5 | Tahtaya yazılan akış ders sonuna kadar kalır. |
| 2:22 | 35 dk | `LAB-01-05` | S5 | Yeniden başlatma adımını yalnızca kendi makinenizde gösterin. |
| 2:57 | 3 dk | Kapanış: `LAB-01-08`'e geçecek olanlar `httpd`'yi kaldırmasın | — | |

Toplam: ~3 sa.

**Oturum 3 — Metin işleme, SSH, sorun giderme (S6–S8)**

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 5 dk | Tekrar: "Servis neden yeniden başlatınca düzelir ama yeniden açılışta gelmez?" | — | |
| 0:05 | 20 dk | README 5.10: metin işleme, pipe | S6 | Zinciri parça parça kurun, her `|`'dan önce çıktıyı tahmin ettirin. |
| 0:25 | 35 dk | `LAB-01-06` | S6 | Adım 5 ve 8 **atlanamaz**. |
| 1:00 | 10 dk | Mola | | |
| 1:10 | 20 dk | README 5.11–5.12: SSH, temel ağ komutları | S7 | "Hangi anahtar nerede" tablosunu tahtaya çizin. |
| 1:30 | 25 dk | `LAB-01-07` | S7 | Özel anahtar paylaşma uyarısını yüksek sesle yapın. |
| 1:55 | 10 dk | Mola | | |
| 2:05 | 20 dk | README 6, 11, 12: mimari, sorun giderme akışları, gerçek hayat senaryosu | S8 | Demo akışını tahtadan hatırlatın. |
| 2:25 | 20 dk | `LAB-01-08` (15 dk) + teşhis kayıtlarının sesli okunması (5 dk) | S8 | Eşli çalışma düzeni: lab Eğitmen Notu. |
| 2:45 | 10 dk | Mini proje tanıtımı, quiz hatırlatması, modül özeti | S8 | Mini proje ödevdir. |

Toplam: ~2 sa 55 dk.

### Model B: iki tam gün

Gün 1 = Oturum 1 + Oturum 2'nin ilk yarısı (`LAB-01-04`'e kadar); Gün 2 = Oturum 2'nin ikinci yarısı (S5, demo, `LAB-01-05`) + Oturum 3. Her gün ~4 sa 15 dk (molalar dahil). Gün 2'nin başında `httpd`'nin kurulu olduğunu kontrol edin.

### Zaman daralırsa

- **Atlanamaz:** İzinler (README 5.4, `LAB-01-02` Adım 6–10); `systemctl`/`journalctl` (`LAB-01-05`, özellikle `start`/`enable` farkı); pipe (`LAB-01-06` Adım 5 ve 8); demo.
- **Kısaltılabilir:** `awk` ayrıntısı (`END`, `-F`); sabit ve sembolik bağlar (`LAB-01-02` Adım 4); `vi` denemesi; `LAB-01-05` Adım 9 (journal kalıcılığı); `LAB-01-07` Adım 8 (SSH `config`).
- **Ödeve kaydırılabilir:** Bütün challenge'lar; `LAB-01-08` seviye 2; mini proje.
- **P3 profili** (sistem yönetimi geçmişi olanlar): Oturum 1'i 60 dakikaya indirip yalnızca `LAB-01-02` Adım 6–11'i yaptırın; Oturum 2 ve 3'ü olduğu gibi verin.

### Uzun bekleme noktaları (anlatım yerleştirilebilir)

| Bekleme | Yaklaşık | Bu sırada anlatın |
|---|---|---|
| `dnf install httpd` (20 kişi aynı anda) | ağa bağlı | README 5.6 süreçler (anlatımı indirmeyle paralel yürütün) |
| `dnf provides` ilk çalıştırma (RHEL 10'da dosya listesi meta verisi o anda iner) | birkaç dk olabilir | RHEL 9/10 farkı (README 7) |
| `LAB-01-05` isteğe bağlı yeniden başlatma | 1–3 dk | Yalnızca eğitmen makinesinde; bu sırada `enable`'ın oluşturduğu sembolik bağı tahtada çizin |

Süreler tahminidir; sahibin `field-notes.md` ölçümleriyle güncellenecektir.

---

## 2. Demo senaryosu

Ayrıntılı, adım adım senaryo: [`demo-script.md`](demo-script.md).

**Özet (12 dk):** Çalışan `httpd`'ye kapanmamış bir `<Directory>` bölümü içeren ayar dosyası eklenir → `restart` başarısız olur → `systemctl status` → `journalctl -u httpd` ile **ilk** hata satırı (dosya + satır numarası) bulunur → `httpd -t` ve `cat -n` ile kanıtlanır → en küçük düzeltme → `restart` → `curl`. İkinci perdede `index.html` `600` yapılır: servis `active` ama `403` döner; hata journal'da değil `/var/log/httpd/error_log`'dadır; `chmod 644` ile düzeltilir, `777` neden yanlış tartışılır.

**Demonun amacı:** Öğrenciler `LAB-01-05`'te aynı araçları rehberli, `LAB-01-08`'de rehbersiz kullanacak. Demodaki iki arıza `LAB-01-08` kataloğunda yoktur; yöntem gösterilir, labın cevabı verilmez.

**Yedek plan:** Arıza oluşmazsa dosyayı birlikte inceleyin ("doğrulamadan 'bozdum' demeyin" mesajı). Projeksiyon yoksa komutları tahtaya yazın; `LAB-01-05` Adım 7–8 aynı araçları içerir.

---

## 3. Vurgulanacak noktalar

1. **Linux, OpenShift'in zeminidir.** `oc rsh` ve `oc debug node/...` ile düşülen yer bir Linux shell'idir; izin, süreç ve log okuyamayan OpenShift'te de sorun çözemez. Her bölümde en az bir OpenShift bağlantısı kurun (rastgele UID → M03/M33; `SIGTERM`/`SIGKILL` → Pod sonlandırma; `exit code 137` → M08; journal → `oc logs`).
2. **En az yetki.** Root shell'de oyalanmayın; `sudo` ile tek komut. `chmod 777` asla çözüm değildir: "kimin, neye, hangi hakla erişmesi gerekiyor?" sorusunu sordurun.
3. **`start` ≠ `enable`.** "Şimdi" ve "açılışta" ayrı işlerdir. RHCSA'da yapılandırmalar yeniden açılıştan sonra da çalışmalıdır.
4. **Son satır değil, ilk hata.** Journal'da `systemd`'nin "Failed" satırı belirtidir; nedenin kendisi üstteki uygulama satırındadır. Önce kanıt, sonra düzeltme.
5. **Özel anahtar ve parola hiçbir yere yapıştırılmaz.** Ekran paylaşımında, sohbet kanalında, repoda yok. Lab parolası başka hiçbir yerde kullanılmaz.
6. **Yıkıcı komutlardan önce bak.** `rm -rf`'ten önce `ls -d`; yapılandırma değişikliğinden önce `cp dosya dosya.yedek`.
7. **"Örnek çıktı" birebir eşleşme beklemez; `DOCUMENTED` lab henüz denenmemiştir.** Öğrencinin gördüğü farklılık materyali iyileştirme fırsatıdır; bildirmeye teşvik edin ve `field-notes.md`'ye yazın.

---

## 4. Sınıfa sorulacak sorular

| Soru | Ne zaman | Beklenen yanıtın özü |
|---|---|---|
| "Bir container'ın içine girdiğinizde karşınıza ne çıkar?" | Açılış (S1) | Bir Linux shell'i; aynı komutlar, aynı izin kuralları. |
| "`ls /olmayan` komutundan sonra `echo $?` ne yazar? Araya bir `echo` girerse?" | S1 | Sıfırdan farklı (ör. `2`); araya giren `echo` başarılı olduğu için `0`. |
| "`cd` neden diskte bir program değil?" | S1 | Dizin değiştirmek shell'in kendi durumudur; ayrı süreç bunu değiştiremez. |
| "`rwxr-x---` izinli bir dosyada grup üyesi ne yapabilir, diğerleri ne yapabilir? Sekizlik karşılığı?" | S2 | Grup okur ve çalıştırır, yazamaz; diğerleri hiçbir şey; `750`. |
| "İzinleri doğru bir dosyaya hâlâ erişemiyorsanız başka nereye bakarsınız?" | S2 | Yol üzerindeki dizinlerin `x` izni (`namei -l`); sonra SELinux (M11). |
| "Neden her şeyi root ile yapmıyoruz?" | S3 | Hata yapınca etki alanı büyük; iz bırakmak (`sudo` kaydı); en az yetki. |
| "Kendinize `usermod -G proje` yazarsanız ne olur?" | S3 | Diğer ek grupları (`wheel`) silinir; `sudo` yetkisini kaybedersiniz. `-aG`. |
| "`kill -9` neden son çaredir?" | S4 | Süreç temizlik yapamaz, açık dosyaları kapatamaz, yarım işi kaydedemez; Kubernetes de önce `SIGTERM` gönderir. |
| "Bir container `exit code 137` ile bitti. Ne düşünürsünüz?" | S4 | `128 + 9`: `SIGKILL` ile öldürülmüş; çoğu zaman bellek sınırı (M08). |
| "Bir servis neden yeniden başlatınca düzelir ama yeniden açılışta gelmez?" | S5 | `enable` yapılmamıştır. |
| "Journal'da 'Failed to start' satırını gördünüz. Neden orada durmamalısınız?" | Demo | O satır belirtidir; neden üstteki uygulama satırındadır. |
| "`sudo echo metin > /etc/dosya` neden çalışmaz?" | S5 / `LAB-01-05` | Yönlendirmeyi `sudo` değil normal kullanıcının shell'i yapar; `| sudo tee`. |
| "Bu zincir kaç satır yazar: `awk '{print $1}' access.log \| sort -u \| wc -l`?" | S6 | Çalıştırmadan tahmin ettirin; farklı IP sayısı. |
| "Anahtar tabanlı girişte özel anahtar nerede, `authorized_keys` nerede durur?" | S7 | Özel anahtar istemcide; `authorized_keys` sunucuda, hedef kullanıcının `~/.ssh` dizininde. |
| "`authorized_keys` doğru ama giriş reddediliyor. Nedeni nerede yazar?" | S7 | Sunucunun logunda (`journalctl -u sshd`, `/var/log/secure`); istemcide değil. |
| "Sorun gidermede 'sil-kur' neden kötü bir alışkanlıktır?" | S8 / `LAB-01-08` | Kök nedeni bulmaz, sorun tekrar eder; yapılandırmayı ve kanıtı siler. |

---

## 5. Sık yapılan öğrenci hataları

Öğrenciye doğrudan çözümü söylemek yerine önce ipucu verin; hata mesajını **okumayı** alışkanlık haline getirmek M01'in gizli hedeflerinden biridir.

| Belirti | Neden | Eğitmenin yaklaşımı (önce ipucu) |
|---|---|---|
| "No such file or directory" ama dosya orada | Göreli/mutlak yol karışıklığı; yanlış dizindeyiz | İlk soru her zaman: "`pwd` ne diyor?" Sonra `ls` ile birlikte bakın. |
| `rm`, `cp`, `cd` boşluklu dosya adında garip davranıyor | Boşluk argümanı ikiye böldü | "Shell bu satırı kaç argüman olarak görüyor?" Tırnak veya `\ ` ile kaçış; dosya adlarında boşluk ve Türkçe karakter kullanmamayı önerin. |
| "Permission denied" → `chmod 777` | Alışkanlık | "Hatayı alan süreç hangi kullanıcıyla çalışıyor? Ona hangi hak gerekiyor?" (README 5.4). OpenShift'te `777` image'ları ve rastgele UID'yi (M03/M33) hatırlatın. |
| Kendi dosyasını düzenleyemiyor, sahibi root | Dosya `sudo` ile oluşturuldu | `ls -l` baktırın; `sudo chown "$USER":"$USER" DOSYA` (`LAB-01-02` Adım 10). |
| `sudo echo ... > /etc/...` "Permission denied" | Yönlendirmeyi kullanıcının shell'i yapar | "`>` işaretini kim yorumluyor?" → `echo ... \| sudo tee DOSYA`. |
| `>` ile dosyanın içeriği kayboldu | `>` ezer, `>>` ekler; ya da aynı dosyayı hem okuyup hem yazdı | Kaybolan içerik geri gelmez; yedek alışkanlığını konuşun. |
| `vi` açıldı, çıkamıyor | — | `Esc`, `:q!`, `Enter`. Panik normal; bir kez birlikte yapın. |
| `man`, `less`, `top`, `systemctl status` içinde takıldı | Sayfalayıcı | `q`. `systemctl` için `--no-pager`. |
| `tail -f` / `journalctl -f` bitmiyor | Bitmesi beklenmez | `Ctrl+C`. |
| Here-document `>` istemiyle bekliyor | Son `EOF` satırının başında boşluk var | `Ctrl+C`, bloğu yeniden yapıştırın. |
| `useradd: user ... already exists` | Önceki denemenin temizliği yapılmadı | İlgili labın temizlik bölümüne yönlendirin. |
| Kendi kullanıcısının `sudo` yetkisini kaybetti | `usermod -G` (`-a` olmadan) kendi kullanıcısına | Önlem en iyisi: `LAB-01-03` öncesi uyarı. Olduysa root erişimli başka bir yoldan `usermod -aG wheel KULLANICI` (GCP'de kılavuzdaki yeniden bağlanma yolu; zaman alır). |
| `sudo kill 1` / `kill %1` ile `kill 1` karışıklığı | `%` unutuldu | **PID 1 `systemd`'dir; asla sinyal göndertmeyin.** `jobs` ve `%N` farkını gösterin. |
| Servis çalışıyordu, VM yeniden başlayınca gelmedi | `start` edildi, `enable` edilmedi | "`systemctl is-enabled` ne diyor?" |
| `journalctl` "No journal files were found" / çok az kayıt | `sudo` olmadan çalıştırıldı | `sudo journalctl ...` |
| Özel anahtarı sohbet kanalına yapıştırdı | Hangi dosyanın gizli olduğu karıştı | Anahtarı hemen geçersiz sayın: labdakini silip yeniden üretin; gerçek bir anahtarsa her yerden kaldırılır. Sınıfa genel hatırlatma yapın, öğrenciyi teşhir etmeyin. |
| `Permission denied (publickey)` | `authorized_keys`/`.ssh` izni, sahibi veya SELinux etiketi | "Sunucu bunun nedenini nerede yazar?" → `sudo journalctl -u sshd -n 20`; `restorecon` adımı atlandı mı? |
| Betik `\r: command not found` / `bad interpreter: /bin/bash^M` | Windows'tan yapıştırılan satır sonları (CRLF) | `file betik.sh`; `sed -i 's/\r$//' betik.sh`. Editörün satır sonu ayarını (M00) kontrol edin. |
| `dnf` "This system is not registered" (BYOS image, yerel VM, fiziksel makine) | RHEL aboneliğe kayıtlı değil | Ders öncesi kontrol listesinin amacı bu; dersi durdurmayın, öğrenciyi eşleyin ve molada ENV-01 kılavuzundaki kayıt adımını (Faz D.3, yalnızca BYOS) birlikte yapın. |
| `dnf` depo hatası (GCP PAYG image'ı) | RHUI depolarına ulaşılamıyor; kayıt eksikliği **değildir** | `sudo dnf repolist`, `rpm -qa \| grep -i rhui`; VM'in dışarı çıkışını kontrol edin. PAYG VM'i `subscription-manager` ile **asla kaydettirmeyin**. |
| `httpd` başlamıyor, `(98)Address already in use` (`LAB-01-05`) | Aynı VM'de OpenShift Local veya başka web sunucusu | `sudo ss -tlnp \| grep -E ':80\s'`; OpenShift Local ise öğrencinin onayıyla `crc stop`. |
| `LAB-01-08`'de "sil-kur" veya `setenforce 0` | Hızlı çözüm isteği | "Bu, kök nedeni bize söyler mi? Yarın aynı şey olursa ne yapacağız?" Kuralı hatırlatın; teşhis kaydına dönün. |

---

## 6. Ders öncesi ortam hazırlığı

### 6.1 Bir hafta önce

- [ ] Her öğrencinin lab ortamını belirleyin: GCP VM (kendi hesabı, **ücretli**), yerel VM (RHEL 10 veya uyumlu), WSL2 içinde RHEL ya da sınıfın sağladığı VM (README 3.1). Hiçbir öğrenciyi ücretli seçeneğe zorlamayın.
- [ ] `dnf` depolarına erişim `LAB-01-04`'ten itibaren gerekir; öğrencinin ortamına göre ayırın (README 3):
  - **GCP PAYG image'ı (`rhel-cloud/rhel-10`):** Depolar RHUI'den gelir; kayıt ödevi **yok**. Bu VM'ler `subscription-manager` ile hiçbir zaman kaydedilmez.
  - **BYOS image, yerel VM, fiziksel makine, WSL2 içinde RHEL:** Red Hat Developer Subscription for Individuals hesabını ve sistem kaydını (ENV-01 kılavuzu Faz D.3) **ödev** olarak verin.
  - **AlmaLinux, Rocky Linux, CentOS Stream:** Kayıt gerekmez.
- [ ] Öğrencilere bölüm 6.3'teki ön kontrol komutlarını gönderin; sonuçlarını derse gelmeden kendileri denesinler.
- [ ] Kurs reposunun lab makinesinde klonlu olmasını isteyin (`LAB-01-06` için `labs/files/access.log`, `LAB-01-08` için `scripts/m01/broken-service.sh`). Repo private ise erişim yöntemi M00'daki gibidir.
- [ ] GCP kullanan öğrencilere maliyet kuralını hatırlatın: her oturum sonunda VM durdurulur (README 3.1 uyarısı).

### 6.2 Bir gün önce

- [ ] Bütün labları temiz bir RHEL 10 makinesinde baştan sona kendiniz yapın; farkları `field-notes.md`'ye yazın. (İlk sınıftan önce bu, materyalin `FUNCTIONALLY_VERIFIED` olabilmesi için de gereklidir.)
- [ ] `scripts/m01/broken-service.sh` repodadır (`setup`, `break`, `break 2`, `check`, `reset`; `sudo` ile çalışır) ve RHEL 10.3 GCP VM'de prova edildi (2026-12-07; `evidence/LAB-01-08.md`). Kendi sınıf makinenizde bütün alt komutları bir kez deneyin; `break`'in her arızayı gerçekten uyguladığını `sudo cat /var/lib/m01-lab-08/state` ile görüp sonuçları `field-notes.md`'ye yazın. Prova edilene kadar eşli çalışma yolunu yedek olarak hazırlayın: `challenge-solutions.md` bölüm 8.1'deki F1–F3 komutlarını kartlara yazdırın (her karta tek arıza; F4 yalnızca seviye 2 ve `Enforcing` makineler için ayrı kart). Kartlarda cevap değil yalnızca arıza komutları ve geri alma komutları olsun.
- [ ] Demo makinesini hazırlayın: `demo-script.md` "Ders öncesi hazırlık" bölümü. Demoyu bir kez prova edin ve journal mesajlarının metnini not edin.
- [ ] `linux-lab` kullanacak öğrenci varsa: `LAB-01-05`, `LAB-01-07` ve `LAB-01-08` container'da yapılamaz/doğrulanmadı; bu öğrencileri bu lablar için RHEL makinesi olan bir arkadaşıyla eşleyin.
- [ ] Lab kullanıcı adlarının (`ogrenci1`, `ogrenci2`, `uzak1`) ve grup adının (`proje`) öğrenci makinelerinde zaten kullanılmadığını hatırlatın; labların ön kontrolü bunu da denetler.

### 6.3 Ders günü, başlamadan önce

- [ ] Sınıf ağından paket depolarına erişimi test edin: bir RHEL makinesinde `sudo dnf repolist` BaseOS ve AppStream depolarını listelemeli (depo kimlikleri ortama göre değişir; `field-notes.md` madde 5). GCP PAYG VM'lerinde depolar RHUI'dendir; bu VM'ler `subscription-manager` ile **asla kaydedilmez**, kontrol yalnızca `sudo dnf repolist`'tir. Kayıt kontrolü (`sudo subscription-manager status`) yalnızca BYOS, yerel VM ve fiziksel makinelerde anlamlıdır.
- [ ] Projeksiyonda parolanızın, kişisel e-postanızın, IP adreslerinizin ve özel anahtar içeriğinin görünmeyeceğinden emin olun; terminal yazı boyutunu büyütün.
- [ ] Derse başlarken herkese şu ön kontrolü çalıştırtın (5 dk):

```bash
cat /etc/os-release | head -n 2
sudo -v && echo "sudo calisiyor"
ps -p 1 -o comm=
sudo dnf repolist
systemctl is-active sshd
sudo ss -tlnp | grep -E ':80\s' || echo "80 numarali port bos"
```

**Açıklama:** Dağıtım adı; `sudo` yetkisi; PID 1'in `systemd` olması (`LAB-01-05`, `LAB-01-08` için); etkin paket depoları (`LAB-01-04` için; GCP PAYG'de RHUI depoları görünür, kayıt gerekmez); `sshd`'nin çalışması (`LAB-01-07` için); 80 numaralı portun boş olması (`LAB-01-05` için). Sorun çıkan öğrencileri listeleyin ve ilk molada çözün.

- [ ] Aynı GCP VM'de OpenShift Local kurulu olan öğrencilere `crc stop` yaptırın (README 3.1 "Dikkat" kutusu); cluster'da kaydedilmemiş işleri olmadığından emin olun.
- [ ] Eşli çalışma için eşleşme planını hazır tutun (bilgisayarı uygun olmayan veya `linux-lab` kullanan öğrenciler).

---

## 7. Ders sonrası sıfırlama

### 7.1 Öğrenci makineleri

Her lab kendi temizliğini içerir. Son oturumun sonunda herkese aşağıdaki kontrolü çalıştırtın; çıktı **boş** olmalı ve `systemctl --failed` "0 loaded units listed" demelidir:

```bash
for u in ogrenci1 ogrenci2 uzak1; do getent passwd "$u" > /dev/null && echo "KALDI (kullanici): $u"; done
getent group proje > /dev/null && echo "KALDI (grup): proje"
rpm -q httpd > /dev/null && echo "KALDI (paket): httpd"
ls -d ~/lab01 ~/izin-lab /tmp/izin-test ~/surec-lab ~/metin-lab ~/ssh-lab /srv/proje /var/lib/m01-lab-08 2>/dev/null
pgrep -af 'sleep 600|sleep 900|kibar.sh|inatci.sh'
systemctl --failed --no-pager
```

**Açıklama:** Döngü üç lab kullanıcısının kalıp kalmadığına bakar; `getent` bulursa `&&` sonrası "KALDI" satırını yazar. `rpm -q` `httpd` kuruluysa uyarır. `ls -d ... 2>/dev/null` yalnızca **var olan** lab dizinlerini yazar. `pgrep` arka planda kalmış lab süreçlerini gösterir. Bir satır çıkarsa ilgili labın temizlik bölümüne yönlendirin.

> **Not:** Mini proje dosyaları (`~/durum-raporu.txt`, `~/durum.sh`, `komutlar.md`) teslimden sonra öğrencinin kendisi tarafından silinir (README 13).

- [ ] **GCP kullanan öğrenciler:** VM'i durdurun (ENV-01 kılavuzu, "Günlük çalışma düzeni"). Durdurulmuş VM'in diski de ücretlidir; modül bittiyse ve VM'e M02'de ihtiyaç yoksa silme kararı öğrencinindir.
- [ ] **`linux-lab` kullananlar:** Container'ı silip yeniden oluşturarak sıfırlayın (M00, `LAB-00-05` challenge'ındaki komutlar):

> **Uyarı (yıkıcı işlem):** `podman rm -f` container'ı ve içinde sonradan oluşturulan bütün dosyaları siler.

```bash
podman rm -f linux-lab
podman run -d --name linux-lab --hostname linux-lab "$LINUX_LAB_IMAGE"
```

### 7.2 Eğitmen tarafı

- [ ] Demo makinesini `demo-script.md` sonundaki "Demodan sonra temizlik" adımlarıyla sıfırlayın.
- [ ] Eşli çalışma kartlarını toplayın (bir sonraki sınıfta tekrar kullanılacak; öğrencide kalmasın).
- [ ] Sınıf için açılan VM'ler varsa durdurun veya silin; sınıf VM'lerinde lab kullanıcıları kaldıysa bölüm 7.1'deki kontrolü orada da çalıştırın.
- [ ] Sınıfta gözlemlediğiniz yeni hataları, süre sapmalarını ve "Örnek çıktı"dan farklı gerçek çıktıları `field-notes.md`'ye yazın.

---

## 8. Ek: README – plan – slayt eşlemesi

Modül planı (`M01` planı) "Genel bakış"ı 1, konu başlıklarını 2–16 olarak numaralandırır; README ise şablon gereği konu başlıklarını 5. bölümün altında toplar. Slayt yazarı ve eğitmen için eşleme:

| Plan bölümü | README bölümü | Slayt | Ardından gelen lab |
|---|---|---|---|
| 1 Genel bakış | 1 | S1 | — |
| 2 Shell ve komut yapısı | 5.1 | S1 | `LAB-01-01` |
| 3 Dosya sistemi hiyerarşisi | 5.2 | S1 | `LAB-01-01` |
| 4 Dosya ve dizin işlemleri | 5.3 | S2 | `LAB-01-02` |
| 5 İzinler ve sahiplik | 5.4 | S2 | `LAB-01-02` |
| 6 Kullanıcılar ve gruplar | 5.5 | S3 | `LAB-01-03` |
| 7 Süreçler | 5.6 | S4 | `LAB-01-04` |
| 8 Paket yönetimi | 5.7 | S4 | `LAB-01-04` |
| 9 `systemd` ile servislere giriş | 5.8 | S5 (+ demo) | `LAB-01-05` |
| 10 `journald` ile log okumaya giriş | 5.9 | S5 (+ demo) | `LAB-01-05` |
| 11 Metin işleme | 5.10 | S6 | `LAB-01-06` |
| 12 SSH ile uzak bağlantı | 5.11 | S7 | `LAB-01-07` |
| 13 Temel ağ komutları | 5.12 | S7 | `LAB-01-07` |
| 14 Mimari | 6 | S8 | — |
| 15 Sorun giderme | 11 | S8 | `LAB-01-08` |
| 16 Gerçek hayat senaryosu | 12 | S8 | Mini proje |
