# M01 — Demo Senaryosu: Bozuk Servis ve Log Okuma

Bu dosya, S5 slayt bölümünde (README 5.8–5.9) ve `LAB-01-05`'ten hemen önce yapılacak 12 dakikalık canlı demonun adım adım senaryosudur: çalıştırılacak komut, ekranda gösterilecek şey ve o sırada söylenecek söz. Demo, `LAB-01-08` challenge'ının hazırlığıdır; öğrenciler `systemctl status` → `journalctl -u` → kanıt → düzeltme akışını bir kez sizinle birlikte görür.

| | |
|---|---|
| **Süre** | ~12 dk (+3 dk soru) |
| **Ortam** | Eğitmenin RHEL 10 makinesi (GCP VM veya yerel VM); projeksiyonda terminal |
| **Yetki** | `sudo` yetkili kullanıcı |
| **Hazırlık** | `httpd` kurulu, etkin ve çalışıyor; test sayfası hazır (aşağıda); terminal yazı boyutu büyük; mümkünse ekranı iki bölmeye ayırın (sol: komutlar, sağ: `journalctl -f`) |
| **Durum** | DOCUMENTED (prova edilmedi) |

> **Not:** Demo iki perdedir. **Perde 1** başlamayan servis (kapanmamış yapılandırma bölümü), **Perde 2** "çalışıyor görünen ama işini yapmayan" servis (dosya izni). Bu iki arıza `LAB-01-08`'in arıza kataloğunda **yoktur**; öğrenciler yöntemi görür ama labdaki arızaların cevabını görmez.

---

## Ders öncesi hazırlık (5 dk, ders başlamadan)

```bash
rpm -q httpd || sudo dnf install -y httpd
echo "Demo sayfasi calisiyor" | sudo tee /var/www/html/index.html
sudo systemctl enable --now httpd
curl -s http://localhost
```

Beklenen son satır: `Demo sayfasi calisiyor`. İkinci bölmede canlı izlemeyi açık tutun:

```bash
sudo journalctl -u httpd -f
```

## Adım 0 — Ortamı göster (1 dk)

**Söyleyin:** "Bir web sunucumuz var. Önce sağlıklı halini görelim; bir şey bozulduğunda karşılaştıracağımız şey bu."

```bash
hostnamectl | head -n 3
systemctl is-active httpd
systemctl is-enabled httpd
curl -s http://localhost
```

**Gösterin:** `active`, `enabled`, sayfa metni. **Vurgulayın:** "Sağlıklı halin çıktısını bilmek, sorun gidermenin yarısıdır."

## Perde 1 — Başlamayan servis

### Adım 1 — Bir arkadaşımız "küçük bir ayar" ekliyor (1 dk)

**Söyleyin:** "Ekipten biri dizin listelemeyi kapatmak için yeni bir ayar dosyası ekledi ve servisi yeniden başlattı."

```bash
sudo tee /etc/httpd/conf.d/demo.conf > /dev/null <<'EOF'
# Demo: broken on purpose
<Directory "/var/www/html">
    Options -Indexes
EOF
sudo systemctl restart httpd
```

**Gösterin:** `restart` komutunun hata mesajı:

```text
Job for httpd.service failed because the control process exited with error code.
See "systemctl status httpd.service" and "journalctl -xeu httpd.service" for details.
```

(Örnek çıktı.) **Söyleyin (yavaş):** "Hata mesajını okuyun. Bize nereye bakacağımızı **kendisi söylüyor**: `systemctl status` ve `journalctl`."

**Sınıfa sorun:** "Şu an `curl` yaparsam ne olur?" (Beklenen: bağlanamaz.) `curl -s http://localhost || echo "curl baglanamadi"` ile gösterin.

### Adım 2 — `systemctl status` (2 dk)

```bash
systemctl status httpd --no-pager
```

**Gösterin:** Üç yeri sırayla işaret edin:

1. `Loaded:` → birim dosyası ve `enabled` (yapılandırma kalıcı; sorun bu değil).
2. `Active: failed (Result: exit-code)` → servis başlamaya çalıştı ve hata koduyla çıktı.
3. En alttaki log satırları → genellikle ilk ipucu burada.

**Söyleyin:** "`status` bize ne olduğunu söyledi: başarısız. Ama **neden** olduğunu tam söylemedi. Neden için journal'a gidiyoruz."

### Adım 3 — `journalctl -u`: son satır değil, ilk hata (2 dk)

```bash
sudo journalctl -u httpd -n 20 --no-pager
```

**Gösterin:** Önce en alttaki `systemd` satırlarını (`Failed with result 'exit-code'`, `Failed to start ...`), sonra **onların üstündeki** `httpd[...]` satırını:

```text
httpd[5210]: AH00526: Syntax error on line 2 of /etc/httpd/conf.d/demo.conf:
httpd[5210]: /etc/httpd/conf.d/demo.conf:2: <Directory> was not closed.
```

(Örnek çıktı; RHEL 10'daki tam metin doğrulanmalı.) **Söyleyin:** "En alttaki satırlar `systemd`'nin 'başaramadım' demesi. Asıl neden, ondan önce uygulamanın kendisinin yazdığı satırda: **hangi dosya, hangi satır, ne sorun**. Kural: son satır değil, ilk hata."

**Sınıfa sorun:** "Bu satır bize hangi dosyaya bakmamızı söylüyor?" (Beklenen: `/etc/httpd/conf.d/demo.conf`, 2. satır.)

### Adım 4 — Uygulamanın kendi denetimi ve kanıt (1 dk)

```bash
sudo httpd -t
sudo cat -n /etc/httpd/conf.d/demo.conf
```

**Söyleyin:** "`httpd -t` servisi başlatmadan yapılandırmayı denetler; düzeltmeden **önce ve sonra** kullanırız. `cat -n` satır numaralarıyla gösteriyor: 2. satırda `<Directory>` açılmış ama hiç kapanmamış. Artık tahmin etmiyoruz, kanıtımız var."

### Adım 5 — En küçük düzeltme ve doğrulama (1,5 dk)

```bash
echo '</Directory>' | sudo tee -a /etc/httpd/conf.d/demo.conf
sudo httpd -t
sudo systemctl restart httpd
systemctl is-active httpd
curl -s http://localhost
```

**Açıklama (söyleyin):** "`tee -a` (append) dosyanın sonuna ekler; `-a` olmadan dosyayı ezerdi. `Syntax OK` gördükten sonra yeniden başlatıyoruz, `active` olduğunu ve sayfanın geldiğini doğruluyoruz. Doğrulamanın son adımı hep **işlevsel test**: servis gerçekten işini yapıyor mu?"

**Gösterin:** Sağ bölmedeki `journalctl -f` çıktısında `Started httpd.service` satırının belirdiğini.

## Perde 2 — Çalışıyor görünen ama işini yapmayan servis

### Adım 6 — "Servis active ama sayfa gelmiyor" (2,5 dk)

**Söyleyin:** "Şimdi farklı bir şikâyet: 'Sunucu çalışıyor ama sayfa açılmıyor.'"

```bash
sudo chmod 600 /var/www/html/index.html
systemctl is-active httpd
curl -s -o /dev/null -w '%{http_code}\n' http://localhost/index.html
```

**Gösterin:** `active` ve `403`. **Söyleyin:** "`active`, 'süreç çalışıyor' demek; 'doğru çalışıyor' demek değil."

```bash
sudo journalctl -u httpd -n 5 --no-pager
sudo tail -n 3 /var/log/httpd/error_log
ls -l /var/www/html/index.html
ps -ef | grep [h]ttpd | head -n 3
```

**Gösterin:** Journal'da yeni bir hata yok; hata, uygulamanın **kendi** log dosyasında:

```text
[...] [core:error] [pid 5302:tid 5302] (13)Permission denied: [client ::1:41022] AH00132: file permissions deny server access: /var/www/html/index.html
```

(Örnek çıktı; tam metin doğrulanmalı.) Sonra `ls -l` → `-rw-------. root root`, `ps` → istekleri işleyen süreçler `apache` kullanıcısıyla çalışıyor.

**Söyleyin:** "Kural: önce `journalctl -u`, sonra uygulamanın kendi log dizini. `(13)` 'Permission denied' demek. Dosyanın sahibi root ve yalnızca root okuyabiliyor; istekleri işleyen süreç ise `apache` kullanıcısı."

**Sınıfa sorun:** "Düzeltmek için `chmod 777` yapsam olur mu?" (Beklenen: Çalışır ama yanlış; `apache`'nin yalnızca **okumaya** ihtiyacı var. Herkese yazma hakkı vermek yeni bir güvenlik sorunu yaratır.)

```bash
sudo chmod 644 /var/www/html/index.html
curl -s -o /dev/null -w '%{http_code}\n' http://localhost/index.html
```

**Gösterin:** `200`.

## Adım 7 — Kapanış (30 sn)

**Söyleyin:** "Akışı tahtaya yazalım: **status → journalctl -u (ilk hata) → uygulamanın kendi denetimi ve logu → kanıt → en küçük düzeltme → restart → işlevsel test.** Bu sırayı `LAB-01-05`'te birlikte, `LAB-01-08`'de tek başınıza kullanacaksınız. OpenShift'te aynı akışın adı `oc get pods` → `oc describe` → `oc logs` olacak."

Tahtaya yazdığınız akışı ders sonuna kadar silmeyin.

---

## Bir şey ters giderse (yedek plan)

| Sorun | Ne yapın |
|---|---|
| `restart` hata vermedi, servis başladı | `demo.conf` yanlış oluşmuş olabilir: `sudo cat -n /etc/httpd/conf.d/demo.conf`. Son satırda `</Directory>` varsa silip tekrar deneyin. "Hatayı yaratamamak" da bir öğretim anıdır: doğrulama yapmadan "bozdum" demeyin. |
| Journal'da `httpd` satırı yok, yalnızca `systemd` satırları | `sudo` ile çalıştırdığınızdan emin olun; `-n 50` ile daha geriye bakın. |
| Perde 2'de `curl` `403` yerine `200` döndü | Tarayıcı/proxy önbelleği değil, büyük olasılıkla izin uygulanmadı: `ls -l /var/www/html/index.html`. |
| Perde 2'de `curl http://localhost` (yolsuz) `403` ile uzun bir "Test Page" HTML'i döndürüyor | RHEL'in karşılama sayfası yapılandırması dizin isteğinde devreye girer. Bu yüzden komutta `/index.html` yolunu açıkça yazın. |
| `error_log` boş | İstek gerçekten gitti mi? `curl` komutunu tekrar çalıştırıp `sudo tail -f /var/log/httpd/error_log` ile izleyin. |
| Projeksiyon çalışmıyor | Komutları tahtaya yazın; öğrenciler aynı akışı `LAB-01-05` Adım 7–8'de görecek. |

## Demodan sonra temizlik

Ders sonunda (bkz. `notes.md` bölüm 7) demo makinesini sıfırlayın.

> **Uyarı (yıkıcı işlem):** Aşağıdaki komutlar demo yapılandırmasını ve test sayfasını siler, `httpd`'yi durdurup kaldırır ve log dizinini siler. Yalnızca demo makinesinde çalıştırın.

```bash
sudo rm -f /etc/httpd/conf.d/demo.conf /var/www/html/index.html
sudo systemctl disable --now httpd
sudo dnf remove -y httpd
sudo rm -rf /var/log/httpd
rpm -q httpd
```

Beklenen son satır: `package httpd is not installed`. Aynı makinede bir sonraki sınıfta da demo yapacaksanız `httpd`'yi kaldırmak yerine yalnızca ilk satırı çalıştırıp test sayfasını yeniden oluşturabilirsiniz.
