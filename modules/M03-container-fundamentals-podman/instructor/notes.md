# M03 — Eğitmen Notları

Bu dosya, M03'ü (Container Temelleri: Podman) sınıfta anlatacak eğitmen için zaman planını, demo özetini, vurgulanacak noktaları, sınıf sorularını, sık öğrenci hatalarını, ders öncesi hazırlığı (image'ların önceden çekilmesi ve çevrimdışı paket dahil) ve ders sonrası sıfırlamayı içerir. Öğrencilere dağıtılmaz.

## İçindekiler

1. Bölüm bazında zaman planı
2. Demo senaryosu
3. Vurgulanacak noktalar
4. Sınıfa sorulacak sorular
5. Sık yapılan öğrenci hataları
6. Ders öncesi ortam hazırlığı
7. Ders sonrası sıfırlama
8. Ek: Plan – README – slayt eşlemesi

İlgili dosyalar: [`demo-script.md`](demo-script.md) (adım adım demolar), [`challenge-solutions.md`](challenge-solutions.md) (cevap anahtarı, LAB-03-08 tam çözümü), [`rubric.md`](rubric.md) (mini proje ölçütleri), [`field-notes.md`](field-notes.md) (sahibinin çalışma notları ve "doğrulanmalı" kontrol listesi).

---

## 1. Bölüm bazında zaman planı

M03'ün planlanan süresi teori ~180 dk + lab ~215 dk'dır (README başlığı). Lablar her öğrencinin kendi Podman'ında yapılır: ana yol GCP'deki RHEL 10 VM (PAYG, depolar RHUI'den), alternatifler kendi Linux bilgisayarı veya macOS/Windows'ta Podman machine. Paylaşımlı küme yoktur. İki model uygulanabilir; **önerilen model A'dır** (iki oturum).

Sabit kural: LAB-03-04'te oluşturulan `~/m03/hello-web` dizini ve `hello-web` image'ları LAB-03-05, LAB-03-06, LAB-03-07, LAB-03-08 ve mini projede kullanılır. Oturumlar arasında öğrencilere **silmemelerini** söyleyin.

### Model A (önerilen): iki oturum

#### Oturum 1 — Container nedir, image, registry, port/env/volume (~3 sa 20 dk)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 15 dk | Açılış: "Benim makinemde çalışıyordu" (README 1); herkesle ortak ön kontrol (README 3.2) | S1 | Ön kontrolü **ilk iş** yaptırın: `rootless=true`, `/etc/subuid` satırı, macOS/Windows'ta `podman machine start`. Sorunlu öğrenciyi ilk molada çözün. |
| 0:15 | 25 dk | Container ile VM farkı, `linux-lab` aslında neydi (5.1); namespace/cgroup (5.2); yaşam döngüsü ve PID 1 (5.5) | S1 | "Container küçük bir VM değildir" kutusunu yüksek sesle okuyun. 5.2'deki tek gözlemi canlı gösterin (4 komut). |
| 0:40 | 30 dk | `LAB-03-01` | S1 | İlk `podman run` iki image indirir; bekleme sırasında image/container farkını anlatın. Adım 7d'yi (yazılabilir katman gider) atlatmayın. |
| 1:10 | 10 dk | Mola | | Ön kontrolü geçemeyenlerle ilgilenin (subuid, Podman machine). |
| 1:20 | 20 dk | Image, katman, tag, digest, OCI (5.3); registry, ad anatomisi, kısa ad, kimlik bilgisi uyarısı (5.4) | S2 | Ad anatomisini tahtaya çizin ve LAB-03-02 boyunca silmeyin. |
| 1:40 | 25 dk | `LAB-03-02` | S2 | Adım 7a–7b (digest) zaman daralırsa atlanabilir; 7c (`latest` tuzağı) sözlü de olsa verilmeli. |
| 2:05 | 10 dk | Mola | | |
| 2:15 | 10 dk | Port yayımlama, ortam değişkeni, volume, bind mount, `:Z` (5.6) | S3 | `-p DIŞARISI:İÇERİSİ` kuralını tahtaya yazın. |
| 2:25 | 10 dk | **Demo A** — geçicilik ve volume (`demo-script.md`) | S3 | |
| 2:35 | 35 dk | `LAB-03-03` | S3 | Adım 6a'yı (SELinux reddi) bir RHEL öğrencisinin ekranından gösterin; macOS/Windows'ta görülmez. Adım 7 tablosunu sınıfla doldurun. |
| 3:10 | 10 dk | Oturum özeti; temizlik kontrolü (`podman ps -a --filter name=m03-`, `podman volume ls --filter name=m03-`); ödev: README 5.7 ön okuması | S3 | GCP VM'lerini durdurtun. |

#### Oturum 2 — Image oluşturma, registry, rootless, Pod, challenge (~4 sa 5 dk)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 5 dk | Tekrar: image ↔ container, `-p` yönü, volume | S3 | `podman images` ve `podman ps -a` ile kalan durum. |
| 0:05 | 20 dk | `Containerfile`, `ENTRYPOINT`/`CMD`, build bağlamı, `.containerignore`, önbellek (5.7) | S4 | **Atlanamaz.** Kötü/iyi sıra tablosunu yansıtın. |
| 0:25 | 40 dk | `LAB-03-04` | S4 | **Atlanamaz.** Adım 4'teki build beklemesinde `STEP` ve `-->` satırlarını anlatın. |
| 1:05 | 10 dk | Mola | | Here-document'ı bozan öğrencilerin dosyalarını referans kopyayla karşılaştırın (`applications/hello-web/`). |
| 1:15 | 10 dk | Registry'ye gönderme: `tag` + `push`, `--tls-verify=false` ne zaman, `auth.json`, `--password-stdin` (5.4 push kısmı) | S5 | Projeksiyonda parola alanı ve `auth.json` içeriği görünmesin. |
| 1:25 | 20 dk | `LAB-03-05` | S5 | quay.io bölümünü ödeve verin (hesap açmak sınıfta zaman alır); CAP-00 için önerin. |
| 1:45 | 20 dk | Rootless ile `USER` farkı, UID eşleme, 1024 altı port, OpenShift'in rastgele UID'si (5.8); image boyutu, UBI ailesi, çok aşamalı build, sırlar (5.9) | S6 | **Atlanamaz.** 5.8'deki iki sütunlu tabloyu tahtada bırakın. |
| 2:05 | 8 dk | **Demo B** — `--user 12345:0` ile root varsayan image (`demo-script.md`) | S6 | Düzeltmeyi göstermeyin; ipucunu tahtaya yazın. |
| 2:13 | 25 dk | `LAB-03-06` | S6 | **Atlanamaz.** Çok aşamalı build ders öncesi sizde çalışmadıysa doğrudan B planını verin (bölüm 6.2). |
| 2:38 | 10 dk | Mola | | |
| 2:48 | 12 dk | `podman pod`, infra container, `kube generate` (5.10); Docker karşılaştırması (5.11) | S7 | 5.11 zaman daralırsa 2 dakikada sözlü. |
| 3:00 | 20 dk | `LAB-03-07` | S7 | **Atlanamaz** (Adım 3 ve 5): M04 bu YAML'ı açarak başlar. |
| 3:20 | 15 dk | Mimari (6), işletim ve `prune` uyarısı (9), sorun giderme akışı (11), gerçek hayat senaryosu (12) | S8 | 11'deki "Container çalışmıyor" akışını yansıtın; LAB-03-08 boyunca ekranda kalsın. |
| 3:35 | 20 dk | `LAB-03-08` (challenge) | S8 | Kötü image build'i uzun sürer; build sırasında öğrenciler `Containerfile`'ı okusun. Seviye 3 ipucunu 12. dakikadan önce açtırmayın. |
| 3:55 | 10 dk | Kapanış: LAB-03-08 tartışması ("registry'ye gitmiş olsaydı?", 5 dk); mini proje ve quiz tanıtımı; `field-notes.md` hatırlatması | S8 | Mini proje = CAP-00'ın ilk yarısı; `hello-web` dizinini saklatın. |

Toplam: ~7 sa 25 dk. Dağılım: teori ve demo ~190 dk (açılış, özet ve kapanış dahil; planın 180 dk'lık tahmininden ~10 dk fazla), lab 215 dk, mola 40 dk.

### Model B: üç oturum

Oturum 2 uzundur (4 saati aşar). Bölmek isterseniz:

- **Oturum 1:** Model A'daki gibi (~3 sa 20 dk).
- **Oturum 2 (~1 sa 50 dk):** Tekrar (5 dk) → 5.7 (20 dk) → LAB-03-04 (40 dk) → mola (10 dk) → 5.4 push (10 dk) → LAB-03-05 (20 dk) → özet (5 dk).
- **Oturum 3 (~2 sa 40 dk):** Tekrar (5 dk) → 5.8–5.9 + Demo B (28 dk) → LAB-03-06 (25 dk) → mola (10 dk) → 5.10–5.11 (12 dk) → LAB-03-07 (20 dk) → 6/9/11/12 (15 dk) → LAB-03-08 (20 dk) → kapanış (15 dk).

Oturum 3'ün başında herkeste `localhost/hello-web:v1` ve `~/m03/hello-web/` olduğunu kontrol edin; GCP VM'i silen öğrenci LAB-03-04'ü 10 dakikada yeniden yapabilir (referans kopya `applications/hello-web/`).

### Profil bazlı hız

- **Docker kullanmış geliştiriciler** S1–S4'ü hızlı geçer. Onlara her labın challenge'ını ve LAB-03-06 Challenge 2'nin "geçici hata ayıklama container'ı" yolunu verin; sınıfa yardımcı olarak eşleyin. Dikkat: bu grup `sudo podman` ve `docker` alışkanlığıyla gelir; rootless farkını (5.8) atlamasın.
- **Linux yöneticileri** `Containerfile`'da ve build önbelleğinde yavaşlar; ama SELinux (`:Z`) ve UID eşlemesini (LAB-03-06 Adım 1) hızlı kavrar. 5.8'de `/etc/subuid`'i M01'deki kullanıcı/grup konusuna bağlayın.
- **Tamamen yeni başlayanlar** image ile container'ı karıştırır ve `-p` yönünde takılır. Her labın başında "bu labda hangi image'lar, hangi container'lar oluşacak?" sorusunu sordurun (lab Senaryo bölümündeki "Oluşturulacaklar" satırı).
- **macOS/Windows öğrencileri** Podman machine, Git Bash yol dönüşümü ve `:Z` farkında yavaşlar. Windows'ta ilk dersin başında `export MSYS_NO_PATHCONV=1` alışkanlığını kazandırın.

### Zaman daralırsa

- **Atlanamaz:** LAB-03-01 Adım 2, 3, 7 (PID 1, yaşam döngüsü, yazılabilir katman); LAB-03-03 Adım 2 (port yönü), 4–6 (geçicilik, volume, `:Z`); **LAB-03-04 tamamı**; **LAB-03-06 tamamı**; **LAB-03-07 Adım 3 ve 5**.
- **Kısaltılabilir veya atlanabilir:** LAB-03-02 Adım 7a–7b (digest); LAB-03-04 Adım 6'daki `time` ölçümü (sözlü); LAB-03-05 Adım 3'teki "bayraksız deneme" (hata metnini yansıtarak geçin); 5.11 Docker karşılaştırması (2 dk sözlü); Demo C.
- **Ödeve kaydırılabilir:** LAB-03-05 quay.io bölümü; bütün lab challenge'ları; mini proje. LAB-03-08 son çare olarak ödeve verilebilir; o durumda öğrenciler `scripts/m03/check-image.sh` çıktısını ve `RAPOR.md`'yi teslim eder (değerlendirme `challenge-solutions.md` 8.6).

### Uzun bekleme noktaları (anlatım yerleştirilebilir)

| Bekleme | Yaklaşık | Bu sırada anlatın |
|---|---|---|
| LAB-03-01 Adım 2: `ubi10/ubi` + `httpd-24` ilk indirme (~80 MB + ~100 MB sıkıştırılmış) | ağa bağlı (ölçülmedi) | Image ↔ container farkı (sınıf/nesne benzetmesi); `Copying blob` satırlarının katman olduğu |
| LAB-03-02 Adım 3: `ubi-minimal` + `ubi-micro` (~35 MB + ~8 MB) | kısa | Ad anatomisi; çok mimarili image |
| LAB-03-04 Adım 4: build, `dnf install procps-ng` | 1–3 dk (lab tahmini) | `STEP n/8` ve `--> KİMLİK` satırları; önbellek kuralı |
| LAB-03-05 Adım 1: registry image'ı (`ghcr.io/distribution/distribution:3.1.3`) | kısa (image 52.2 MB, VM provası) | Neden ghcr.io, neden Docker Hub değil (hız sınırı) |
| LAB-03-06 Adım 5: çok aşamalı build, Python kurulumu | 1–3 dk (lab tahmini) | `Containerfile.v3`'ü satır satır; RPM veritabanı neden korunuyor |
| LAB-03-08 Adım 1: kötü image build'i (`gcc`, `git` vb.) | GCP VM'de ~20 sn (96 paket, 84 MB indirme); yavaş ağda birkaç dakika | Öğrenciler `Containerfile`'ı okuyup sorun listesi çıkarsın; build bitmeden inceleme başlar |

Süreler tahminidir; sahibin `field-notes.md` ölçümleriyle güncellenecektir.

---

## 2. Demo senaryosu

Ayrıntılı, adım adım senaryo: [`demo-script.md`](demo-script.md).

**Demo A — "Container silinince ne kalır?" (~10 dk, S3, LAB-03-03'ten önce):** Aynı `httpd-24` image'ından üç container → yalnızca birinde sayfa değiştirme (diğerleri etkilenmez) → durdur/başlat (veri durur) → sil/yeniden oluştur (veri gider) → aynı işi adlandırılmış volume ile yapıp verinin kaldığını gösterme. Planın birinci demo fikrini uygular.

**Demo B — "Bende çalışıyor" (~8 dk, S6, LAB-03-06'dan önce):** `hello-web:v1` normal çalışır (`uid: 0`) → `--user 12345:0` ile `500` ve `PermissionError` → `podman image inspect` ile boş `User`, `ls -ld /app/data` ile `root root 755` → `httpd-24`'ün `User 1001` olduğunu karşılaştırma → yanlış çözümler (`chmod 777`, `anyuid`). Düzeltme labda. Planın ikinci demo fikrini uygular; README 12'deki senaryonun canlı halidir.

**Demo C — isteğe bağlı (~4 dk):** macOS/Windows'ta container'ın Podman machine'in içinde çalıştığını süreç listesiyle göstermek.

**Yedek plan:** Sınıf ağından registry'ye erişim yoksa demolar önceden çekilmiş image'larla yapılır (bölüm 6.2). Projeksiyon yoksa README 5.5 durum diyagramı ve 5.8 tablosu basılı dağıtılır.

---

## 3. Vurgulanacak noktalar

1. **Container bir süreçtir, küçük bir VM değildir.** Çekirdek paylaşılır; namespace "ne görebilirim", cgroup "ne kadar kullanabilirim" sorusunun cevabıdır. `linux-lab`'deki "garip" davranışların nedeni budur (README 5.1).
2. **Ana süreç (PID 1) biterse container biter.** `Exited (0)` her zaman hata değildir. `CrashLoopBackOff`'u ileride aynı soruyla teşhis edecekler: "ana süreç neden bitti?" → önce `logs` (README 5.5, 11).
3. **Image değişmez; container'ın yazdığı her şey container silinince gider.** Kalıcı veri volume'dadır. Durdurmak ≠ silmek (Demo A, LAB-03-01 Adım 7d, LAB-03-03 Adım 4).
4. **Tag bir işaretçidir; `latest` "en yeni" demek değildir.** Kursta her zaman tam ad ve sürüm tag'i; üretimde gerekirse digest (README 5.3–5.4).
5. **`-p DIŞARISI:İÇERİSİ`.** `EXPOSE` yayımlamaz, belgeler. Container içindeki `localhost` container'ın kendisidir (README 5.2 uyarısı, 5.6).
6. **SELinux'u kapatmak çözüm değildir.** Bind mount için `:Z`, yalnızca kendi lab dizinlerinize. `chmod 777` de çözüm değildir (kurs kuralı).
7. **Önbellek sırası:** seyrek değişen başa, sık değişen sona; kurulum ve temizlik aynı `RUN`'da. Silinen dosya önceki katmanda durur.
8. **Sır image'a bir kez girdiyse yayımlanmış sayılır.** `podman history`, `podman inspect` okur. `podman login`'deki `auth.json` şifreli değildir. Parola komut satırına yazılmaz (`--password-stdin`).
9. **Rootless ve `USER` iki ayrı katmandır.** Rootless ana makineyi korur, `USER` container'ın içini. OpenShift container'ı rastgele UID + GID 0 ile çalıştırır: yazılan dizinler `chgrp -R 0` + `chmod -R g=u`, `USER` sona (README 5.8). Bu, M06–M08'de en sık görecekleri image sorunudur.
10. **Pod ağı paylaştırır, dosya sistemini paylaştırmaz.** Port yayımlama Pod düzeyindedir; aynı port iki kez dinlenemez. `localhost/...` image adı cluster'da çalışmaz; image registry'de olmalıdır (LAB-03-07).
11. **Önce yerelde yeniden üret.** "OpenShift'te bozuk" şikâyetinin çoğu `podman run --user 12345:0` ile kendi makinenizde görülebilir (README 12).

---

## 4. Sınıfa sorulacak sorular

| Soru | Ne zaman | Beklenen yanıtın özü |
|---|---|---|
| "Benim makinemde çalışıyordu' sorununu kim yaşadı? Ne farklıydı?" | Açılış (S1) | Serbest yanıtlar: sürüm, kütüphane, yapılandırma farkı. Container "çevreyi de paketler". |
| "Container küçük bir VM midir?" | 5.1 (S1) | Hayır: çekirdek paylaşılır, donanım taklidi yoktur, tek ana süreç için tasarlanır; içine SSH ile girilip "güncellenmez". |
| "`linux-lab`'de `uname -r` neden RHEL'in değil ana makinenin çekirdeğini gösteriyordu?" | 5.1 (S1) | Çünkü `linux-lab` bir container'dı; dosya sistemi image'dan, çekirdek ana makineden (veya Podman machine'den). |
| "Mac'te Linux container'ı nasıl çalışıyor?" | 5.1 / Demo C (S1) | Podman machine: arka planda küçük bir Linux VM; container'lar onun çekirdeğini paylaşır. |
| "Aynı süreç container içinde PID 1, ana makinede 48390. Bu nasıl olur?" | 5.2 (S1) | PID namespace'i: container kendi süreç numaralandırmasını görür. |
| "`echo merhaba` çalıştıran container hemen bitti. Hata mı?" | 5.5 / LAB-03-01 (S1) | Hayır; ana süreç işini bitirdi, `Exited (0)`. |
| "`podman stop` neden 10 saniye sürdü?" | LAB-03-01 Adım 7a sonrası (S1) | PID 1 kendi işleyicisi yoksa `SIGTERM`'i yok sayar; Podman 10 sn bekleyip `SIGKILL` gönderir (137). `hello-web` işleyici kurduğu için LAB-03-04'te anında kapanır. |
| "Diskte bu image'dan kaç kopya var?" (üç container varken) | Demo A / 5.3 (S2–S3) | Bir; katmanlar paylaşılır. Her container'ın yalnızca ince bir yazılabilir katmanı vardır. |
| "`latest` en yeni sürüm mü demek?" | 5.3 (S2) | Hayır; yalnızca tag yazılmadığında kullanılan ad. Yayımlayan istediği image'a taşıyabilir. |
| "Tag ile digest farkı nedir? Üretimde hangisi?" | 5.3 / LAB-03-02 Adım 7 (S2) | Tag okunaklı ve değişebilir; digest içerikten hesaplanır, değişmez. Kesinlik gerekiyorsa digest. |
| "Neden `ubi` yerine her seferinde uzun adı yazıyoruz?" | 5.4 (S2) | Kısa ad belirsizdir ve taklit riski taşır; betiklerde `enforcing` kipte hata verir. Tam ad her yerde aynı sonucu verir. |
| "`-p 8080:8000`'de hangisi container'ın portu?" | 5.6 (S3) | 8000; sıra dışarısı:içerisi. |
| "Image'da `EXPOSE 8080` var; neden yine de `-p` yazdık?" | 5.6 / LAB-03-04 (S3–S4) | `EXPOSE` yalnızca belgeler; yayımlama `-p` ile yapılır. |
| "Container içindeki `localhost:8000` ile ana makinedeki `localhost:8080` aynı yer mi?" | LAB-03-03 (S3) | Hayır; her container'ın kendi ağ namespace'i ve kendi `localhost`'u var. |
| "Container'ı durdurup başlatırsam dosya durur mu? Silip yeniden oluşturursam?" | Demo A (S3) | Durdur/başlat: durur. Sil/oluştur: gider. Kalıcılık için volume. |
| "Dosya izinleri doğru, container içinde root'um; neden `Permission denied`?" | LAB-03-03 Adım 6a (S3) | SELinux etiketi (`user_home_t`); çözüm `:Z`, SELinux'u kapatmak değil. |
| "`ENV` ile `-e` çakışırsa hangisi kazanır?" | 5.7 / LAB-03-04 (S4) | `-e` (çalışırken verilen değer image'daki varsayılanı ezer). |
| "`COPY app.py`'yi neden `RUN dnf install`'dan sonra yazdık?" | 5.7 (S4) | Önbellek: kod sık değişir; değişen adımdan sonrası yeniden çalışır. |
| "`COPY parola.txt` ve sonra `RUN rm parola.txt` sırrı siler mi?" | 5.9 (S6) | Hayır; dosya önceki katmanda durur. Sır image'a girdiyse yayımlanmış sayılır. |
| "`podman push` hedef registry'yi nereden biliyor?" | 5.4 push / LAB-03-05 (S5) | Image adından; bu yüzden önce `podman tag` ile registry adını taşıyan bir ad verilir. |
| "`auth.json` şifreli mi?" | 5.4 uyarısı (S5) | Hayır, base64; okuyan çözer. Git'e girmez, ekranda gösterilmez, iş bitince `logout`. |
| "Rootless Podman zaten güvenliyse neden `USER` gerekli?" | 5.8 (S6) | Rootless ana makineyi korur; `USER` container içini. OpenShift ayrıca root çalışmaya izin vermez (rastgele UID). |
| "Neden OpenShift için hazırlanan image'lar 80 değil 8080 dinler?" | 5.8 (S6) | Root olmayan süreç 1024 altını dinleyemez; dış 80/443 `Route`'un işi (M06). |
| "Sağlık kontrolü `ok` diyor, sayfa 500. Pod çalışıyor mu?" | Demo B (S6) | Süreç ayakta ama iş yapamıyor; sağlık kontrolünün neyi ölçtüğü önemli (M04 probe). |
| "`ubi-micro`'da paket yöneticisi yok. Python'u nasıl koyarız?" | 5.9 / LAB-03-02 sonrası (S2 → S6) | Çok aşamalı build: `dnf`'i olan bir aşamada `--installroot` ile kur, sonucu `ubi-micro`'ya kopyala. |
| "`ubi-micro`'da `ps` yokken bir sorunu nasıl teşhis edersiniz?" | LAB-03-06 sonrası (S6) | `podman top` (ana makineden), `/proc`, ya da araçlı bir container'ı `--pid container:AD` ile katmak (`challenge-solutions.md` 6). |
| "Pod'daki iki container aynı anda 8080'i dinleyebilir mi?" | 5.10 / LAB-03-07 (S7) | Hayır; tek ağ namespace'i, tek port alanı. |
| "Üretilen YAML'da infra container neden yok?" | LAB-03-07 Adım 5 (S7) | Kubernetes onu (pause container) kendisi oluşturur; YAML yalnızca istenen durumu anlatır. |
| "Bu YAML'ı bir cluster'a versek çalışır mı?" | LAB-03-07 Adım 5 (S7) | Hayır: `image: localhost/hello-web:v3` cluster'dan görünmez; image bir registry'de olmalı (LAB-03-05). |
| "Podman ile Docker'ın en önemli iki farkı?" | 5.11 (S7) | Daemon yok; varsayılan rootless. Ayrıca `podman pod` ve Kubernetes YAML. Komutlar büyük ölçüde aynı. |
| "Bu image bir registry'ye gitmiş olsaydı parolayı image'dan silmek yeterli olur muydu?" | LAB-03-08 sonrası (S8) | Hayır; eski image ve katmanları durur. Parola değiştirilir, eski image silinir. |

---

## 5. Sık yapılan öğrenci hataları

Önce ipucu verin, çözümü söylemeyin; hata mesajını okumayı ve `podman ps -a` / `podman logs` refleksini kazandırmak bu modülün asıl hedeflerinden biridir.

| Belirti | Neden | Eğitmenin yaklaşımı (önce ipucu) |
|---|---|---|
| "Image'ı sildim ama container duruyor" / `image used by container` | Image ile container'ı karıştırmak | "`podman images` neyi, `podman ps -a` neyi listeliyor?" Sınıf/nesne benzetmesine dönün. |
| `-p 8000:8080` yazıp `curl` boş yanıt / reset | `-p` sırasını ters yazmak | "Uygulama container içinde hangi portu dinliyor? `podman port AD` ne diyor?" Tahtadaki "dışarısı:içerisi" kuralını gösterin. |
| `the container name "m03-..." is already in use` | Aynı `podman run` komutunu tekrar çalıştırmak | "Bu komut yeni bir container mı oluşturuyor, var olanı mı başlatıyor?" → `podman start` veya önce `podman rm`. |
| `cannot remove container ... as it is running` | Çalışan container'ı silmeye çalışmak | "Container şu an ne durumda?" → `podman stop` ya da `podman rm -f`. |
| `podman run -it ... bash` yerine `-it`'siz çalıştırıp "shell gelmedi" | Terminalsiz `bash` hemen biter | "`podman ps -a` durum sütununda ne yazıyor? Ana süreç neden bitmiş olabilir?" |
| `podman exec m03-web echo ... > /var/www/html/index.html` → dosya ana makinede oluşuyor veya hata | Yönlendirmeyi ana makinedeki shell yapıyor | "`>` işaretini hangi shell yorumluyor?" → `bash -c '...'` (M01 yönlendirme). |
| Kısa ad yazmak (`podman pull ubi`) ve registry seçim sorusu / `short-name` hatası | Tam ad kuralını unutmak | "Bu image hangi registry'den gelecek? Siz mi seçtiniz, Podman mı?" README 5.4 kuralına döndürün. |
| `latest`'e güvenmek ("dün çalışıyordu") | Tag'i içerik sanmak | "Bu tag'in bugün hangi image'ı gösterdiğini nasıl kanıtlarsınız?" → IMAGE ID / digest. |
| `podman images` image'ı göstermiyor | Bir kez `sudo podman`, bir kez `podman` | "Image'ı hangi kullanıcıyla oluşturdunuz?" → `sudo podman images`. Lablarda `sudo` yok. |
| `Cannot connect to Podman` (macOS/Windows) | Podman machine kapalı | "`podman machine list` ne diyor?" → `podman machine start`. Her oturumun ilk komutu olsun. |
| Bind mount'ta `Permission denied` (RHEL) | SELinux etiketi | "Dosya izinleri doğru mu? `ls -Z` ne diyor?" → `:Z`. "SELinux'u kapatsak?" sorusuna net hayır. |
| `:Z`'yi `$HOME`'a veya sistem dizinine uygulamak | Kuralı bilmemek | **Hemen durdurun.** Yalnızca `~/m03/...` alt dizinlerine; etiket bozulduysa `restorecon -Rv` ile geri alınabileceğini söyleyin (M11). |
| macOS'ta `lsetxattr ... operation not supported` | macOS dosyasında SELinux etiketi yok | "Bu hata hangi seçenekten gelmiş olabilir?" → `:Z`'yi kaldırın. |
| Windows Git Bash'te `-v` yolu bozuluyor, dizin boş görünüyor | Yol dönüşümü | "Oturumun başında hangi değişkeni ayarlamıştık?" → `export MSYS_NO_PATHCONV=1`. |
| `--env-file`'da değerin tırnaklı gelmesi | Dosyada tırnak kullanmak | "`podman inspect --format '{{.Config.Env}}'` çıktısında değer nasıl görünüyor?" |
| Sayfada `<h1></h1>` (boş başlık) | `bash -c` içeriğini çift tırnakla yazmak; `$MESAJ` ana makinede açıldı | "`$MESAJ`'ı hangi shell açıyor?" → tek tırnak. |
| `podman build -t ad` → "requires at least 1 argument" | Sondaki `.` unutuldu | "Build bağlamı nerede?" |
| `COPY ...: no such file or directory` | Yanlış dizinde build, bağlam dışından `COPY`, `.containerignore` dışladı | "`ls` ile bağlamda ne var? `cat .containerignore`?" |
| Here-document'tan sonra terminal girdi bekliyor | Son `EOF` satırı kopyalanmadı | `Ctrl+C`, bloğu baştan kopyalatın. Bozulan dosyayı referans kopyayla `diff` ettirin. |
| Her build'de `dnf` baştan çalışıyor | `COPY` paket kurulumundan önce | "Build çıktısında `Using cache` hangi adımda kesiliyor?" |
| Windows'ta `python3\r: No such file` | CRLF satır sonu | "Dosya hangi editörde, hangi satır sonuyla kaydedildi?" → LF (M00). |
| `podman push localhost/hello-web:v2` ile yanlış hedefe gitmeye çalışmak | Tag'lemeden push | "Push hedefi nereden okunuyor? Bu adın ilk parçası ne?" → `podman tag ... localhost:5050/...`. |
| `-p PAROLA` ile `podman login` | Kolay yol | Geçmişe ve süreç listesine düştüğünü gösterin (`history \| tail`); parolayı değiştirtin, `--password-stdin`. |
| `--user 1000680000` ile container başlamıyor | Rootless'ta UID aralık dışı | "`/etc/subuid`'deki aralık kaç UID içeriyor?" → 65536'dan küçük bir UID. |
| `USER 1001`'i başa yazıp build'de `chgrp: Operation not permitted` | `USER` sonraki `RUN`'ları da etkiler | "`chgrp` hangi kullanıcıyla çalıştı?" → `USER` sona. |
| Rastgele UID ile hâlâ `500` | `chgrp`/`chmod g=u` eksik veya `USER`'dan sonra | "`/app/data`'nın grubu ve grup izni ne?" (`ls -ld`). |
| Çok aşamalı build'de `USER`'ın ara aşamada kalması (LAB-03-08 K1 `EKSIK`) | Aşama kavramı | "Son image hangi `FROM`'dan sonra başlıyor?" |
| `--pod` ile birlikte container'a `-p` yazmak | Port yayımlamanın Pod düzeyinde olduğunu bilmemek | "Bu container'ın ağ namespace'i kimin?" → portu `podman pod create -p`'ye taşıyın. |
| Ana makineden `curl http://localhost:PORT/` yazıp boş yanıt almak (`hello-web`, Python sunucusu) | `localhost` → IPv6 `::1`; uygulama yalnızca IPv4 dinliyor | "`curl -v` hangi adrese bağlanıyor?" → `127.0.0.1` (README 5.6 notu). |
| Container içinden `localhost`'la ana makinedeki servise ulaşmaya çalışmak | Ağ namespace'i | "Container'ın `localhost`'u kim?" → `host.containers.internal` veya aynı Pod (README 11). |
| `podman image prune -a` / `podman system prune -a` çalıştırmak | Yer açma refleksi | **Önce durdurun.** "Ne silineceğini nasıl görürsünüz?" UBI image'ları ve `hello-web` sürümleri gider; LAB-03-04'ü baştan yapmak gerekir. |
| `linux-lab` container'ının içinde `podman` çalıştırmak | Ortam karışıklığı | "Şu an hangi makinedesiniz? `hostname`, `cat /etc/os-release`?" README 3.1 uyarısı. |
| LAB-03-08'de kontrol bloğunu değiştirmek veya `chmod 777` | Ölçütü "geçmek" | Kuralı okutun; puan verilmez (`challenge-solutions.md` 8.4). |

---

## 6. Ders öncesi ortam hazırlığı

### 6.1 Bir hafta önce

- [ ] Öğrencilere duyuru gönderin: M03 lablarının ortamı. Ana yol GCP'deki RHEL 10 VM'i (M01–M02'deki makine); alternatif kendi Linux bilgisayarı veya macOS/Windows'ta Podman machine (M00, LAB-00-05). M03 komutları `linux-lab` container'ının **içinde değil**, Podman'ın kurulu olduğu sistemde çalıştırılır.
- [ ] Duyuruya şu ön kontrolü ekleyin (RHEL / Linux):

```bash
podman --version || sudo dnf install -y container-tools
podman info --format 'rootless={{.Host.Security.Rootless}} cgroup={{.Host.CgroupsVersion}} runtime={{.Host.OCIRuntime.Name}}'
grep "^$(id -un):" /etc/subuid /etc/subgid
grep -q "^$(id -un):" /etc/passwd && echo "yerel kullanici" || echo "yerel degil (GCP OS Login olabilir)"
df -h "$HOME" | tail -n 1
podman run --rm registry.access.redhat.com/ubi10/ubi:10.3 echo "Podman hazir"
```

  **Açıklama:** İlk iki satır README 3.2'nin ön kontrolüdür (`rootless=true cgroup=v2 runtime=crun` beklenir). Üçüncü satır alt UID/GID aralığını gösterir; boşsa rootless Podman image çekemez. Dördüncü satır kullanıcının `/etc/passwd`'de olup olmadığına bakar: GCP **OS Login** kullanıcıları ağ üzerinden tanımlıdır, `/etc/subuid` satırları eksik olabilir ve `usermod --add-subuids` başarısız olur; bu öğrencilere README 3.2'deki `tee` yöntemini önceden uygulatın (yöntem OS Login'de doğrulanmalı). Beşinci satır boş alanı gösterir (en az 5 GB önerilir, README 3). Son satır ilk image'ı indirir ve uçtan uca çalıştığını kanıtlar.

- [ ] macOS/Windows öğrencileri için:

```bash
podman machine list
podman machine start
podman info --format 'rootless={{.Host.Security.Rootless}} os={{.Host.OS}} arch={{.Host.Arch}}'
podman run --rm registry.access.redhat.com/ubi10/ubi:10.3 echo "Podman hazir"
```

  Intel Mac ve Windows 10 kullanan öğrencileri önceden belirleyin: Podman 6 bu platformları desteklemez (README 7); bu öğrenciler GCP VM yolunu izlesin.

- [ ] GCP VM kullananlara maliyet kuralını hatırlatın: VM yalnızca ders sırasında çalışsın; OpenShift Local (`crc`) aynı VM'de çalışıyorsa `crc stop` ile durdurulsun (bellek). M03 yeni bulut kaynağı oluşturmaz.
- [ ] quay.io bölümünü yapmak isteyenler Red Hat hesabıyla quay.io'ya bir kez giriş yapıp kullanıcı adı seçsin (LAB-03-05 Adım 5a). Sınıfta hesap açtırmayın.
- [ ] Windows öğrencilerine Git Bash'te `export MSYS_NO_PATHCONV=1` ve dosyaların LF satır sonuyla kaydedilmesi gerektiğini hatırlatın (README 3.3).

### 6.2 Bir gün önce

- [ ] **Bütün labları kendi makinenizde baştan sona yapın** (GCP RHEL 10.3 VM ve mümkünse bir macOS Podman machine). Örnek çıktılardan sapmaları ve "doğrulanmalı" maddelerini `field-notes.md`'ye yazın. Özellikle:
  - **LAB-03-06 Adım 5 — üç aşamalı `ubi-micro` build'i.** RHEL 10.3 GCP VM provasında (2026-12-08) çalıştı: 123 MB, RPM veritabanında 53 paket (`ubi-micro`'nun 26'sı dahil). Sizin ortamınızda çalışmazsa sınıfa doğrudan B planını (`applications/hello-web/Containerfile.v3-minimal`, provada 154 MB) verin ve LAB-03-08'de de B planı çözümünü kabul edeceğinizi duyurun.
  - **`localhost` yerine `127.0.0.1`.** Provada `hello-web` ve `python3 -m http.server`'a ana makineden `curl http://localhost:PORT/` boş döndü (çıkış kodu `56`): `pasta` IPv6 bağlantısını kabul edip container'da IPv6 dinleyen olmadığı için kapatıyor. Lablar, kontrol bloğu, `check-image.sh` ve SSH tüneli komutu (README 3.1) `127.0.0.1` kullanır. Apache (`httpd-24`) ve registry iki protokolü de dinlediği için onlarda `localhost` çalışır. Öğrenci eski bir kopyadan `localhost` yazarsa ilk bakılacak yer burası.
  - Provada doğrulananlar (yeniden kontrol gerekmez, ama sınıf makinesi farklıysa bakın): `pasta` ve `rootlessport` hata metinleri, LAB-03-08 boyutları (kötü 481 MB, düzeltilmiş 123 MB), `check-image.sh` çıktısı, LAB-03-01'deki `403` yanıtı, LAB-03-07'de infra container'ın image'sız başlaması.
- [ ] Demo makinenizi hazırlayın: `demo-script.md` → "Demodan önce" listesi (`hello-web:v1` ve isteğe bağlı `v3` hazır).
- [ ] **Image'ları önceden çekin** (sınıf ağı yavaş veya kesintiliyse yedek):

```bash
for i in \
  registry.access.redhat.com/ubi10/ubi:10.3 \
  registry.access.redhat.com/ubi10/httpd-24:10.3 \
  registry.access.redhat.com/ubi10/ubi-minimal:10.3 \
  registry.access.redhat.com/ubi10/ubi-micro:10.3 \
  ghcr.io/distribution/distribution:3.1.3
do podman pull "$i"; done
```

  **Açıklama:** M03 lablarının çektiği bütün image'lar bunlardır. `ubi10/ubi:latest` (LAB-03-02 Adım 7c, LAB-03-08 kötü image) 2026-12-08 itibarıyla `10.3` ile aynı image'dır; ayrıca indirme gerektirmez. Infra container için image çekilmez ve oluşturulmaz: Podman 6.1.4 onu kendi hazırladığı bir kök dizinden başlatır (VM provası, LAB-03-07).

- [ ] **Çevrimdışı image paketi (fikir ve komutlar):** Sınıfta internet yoksa veya registry'ler yavaşsa image'ları bir kez çekip dosya olarak dağıtın.

```bash
mkdir -p ~/m03-bundle
cd ~/m03-bundle
IMAGES="registry.access.redhat.com/ubi10/ubi:10.3 registry.access.redhat.com/ubi10/httpd-24:10.3 registry.access.redhat.com/ubi10/ubi-minimal:10.3 registry.access.redhat.com/ubi10/ubi-micro:10.3 ghcr.io/distribution/distribution:3.1.3"
podman save -m -o "m03-images-$(uname -m).tar" $IMAGES
sha256sum m03-images-*.tar > SHA256SUMS
ls -lh
```

  **Açıklama:** `podman save -m` (multi-image archive) birden fazla image'ı adlarıyla birlikte tek bir tar dosyasına yazar. `$IMAGES` bilerek tırnaksızdır; shell onu boşluklardan beş ayrı argümana böler. `sha256sum` öğrencinin dosyayı bozulmadan aldığını doğrulaması içindir (`sha256sum -c SHA256SUMS`). Öğrenci tarafı:

```bash
podman load -i m03-images-x86_64.tar
podman images --format '{{.Repository}}:{{.Tag}}' | grep -E 'ubi10|distribution'
```

  **Dikkat — mimari:** Paket yalnızca onu oluşturan makinenin mimarisindeki image'ları içerir. GCP VM'inde oluşturulan paket `x86_64` (amd64), Apple Silicon Mac'teki Podman machine'de oluşturulan paket `aarch64`/`arm64` içindir; birbirinin yerine kullanılamaz. İki ayrı paket hazırlayın. Aynı Podman deposunda iki mimariyi aynı adla tutmaya çalışmayın (`podman pull --arch` aynı tag'in üzerine yazar; doğrulanmalı).

  **Dikkat — build'ler internet ister:** Paket image çekmeyi çözer, ama LAB-03-04, LAB-03-06 ve LAB-03-08'deki build'ler UBI paket deposundan (`cdn-ubi.redhat.com`) paket indirir. Paket deposuna erişim yoksa:
  - LAB-03-04: `RUN dnf install procps-ng` satırını çıkartın (lab Eğitmen Notu); lab geri kalanıyla çalışır.
  - LAB-03-06: Python'u kendiniz kurup küçük bir taban hazırlayın ve pakete ekleyin (ör. `localhost/m03-micro-python:10.3`, kendi makinenizde LAB-03-06'daki ilk iki aşamayla build edilmiş). Öğrenciler `Containerfile.v3`'ün ilk üç aşamasının yerine `FROM localhost/m03-micro-python:10.3` yazar. Bu bir **acil durum** yoludur; ders içinde nedenini açıklayın. Tag sayısal olduğu için LAB-03-08'in K5 kontrolü bu satırı kabul eder.
  - LAB-03-08: Kötü image'ı kendiniz build edip pakete ekleyin: `podman save -o m03-challenge-bad.tar localhost/m03-challenge:bad`. Düzeltmede yukarıdaki acil durum tabanı kullanılır.

  **Dağıtım:** USB bellek, sınıfın paylaşımlı klasörü veya yerel ağda bir dosya sunucusu. Paketlerde sır yoktur (yalnızca herkese açık image'lar); yine de kendi `hello-web` image'larınızı veya `auth.json`'u pakete koymayın.

  **İleri fikir (doğrulanmadı):** Sınıf ağında bir ayna registry (pull-through cache) çalıştırıp öğrencilerin `registries.conf`'una ayna olarak eklemek. Kurulumu ve sınıf ağı kurallarını gerektirir; ilk derste önerilmez.

- [ ] Paylaşımlı bir Linux makinesi kullanılacaksa (ana yol değil) her öğrenciye kendi kullanıcı hesabını ve bir port aralığı verin (ör. öğrenci N için `81N0`–`81N9`). Lablardaki ana makine portları: 8080, 8081, 8082, 8083 (challenge), 8090 (LAB-03-03 challenge), 8000 (LAB-03-03 Adım 2'deki ters port denemesi), 5050 (registry). `check-image.sh` için `--port` kullanılır.

### 6.3 Ders günü, başlamadan önce

- [ ] **Sınıf ağından registry ve paket deposu erişimini deneyin:**

```bash
curl -sI https://registry.access.redhat.com/v2/ | head -n 1
curl -sI https://cdn-ubi.redhat.com | head -n 1
curl -sI https://ghcr.io/v2/ | head -n 1
curl -sI https://quay.io/v2/ | head -n 1
podman pull registry.access.redhat.com/ubi10/ubi-micro:10.3
```

  **Açıklama:** Her `curl` satırı bir `HTTP/` satırı yazmalıdır; `401` yanıtı normaldir (registry ayakta, yalnızca kimlik istiyor). Sırasıyla: UBI image'ları (bütün lablar), UBI paket deposu (LAB-03-04, 06, 08 build'leri), registry image'ı (LAB-03-05), quay.io (LAB-03-05 isteğe bağlı). Son satır uçtan uca bir çekme dener. Bir satır başarısızsa bölüm 6.2'deki çevrimdışı paketi devreye alın.

- [ ] Kurumsal vekil sunucu (proxy) varsa öğrencilerin Podman'ının ve build içindeki `dnf`'in proxy ayarı gerekir; ayarın yeri (`containers.conf`, ortam değişkenleri) bu modülde anlatılmaz, doğrulanmalı. Mümkünse proxy'siz bir ağ isteyin.
- [ ] Projeksiyonda `auth.json` içeriği, parola alanı, GCP proje kimliği ve genel IP görünmeyeceğinden emin olun.
- [ ] Ön kontrolü geçemeyen öğrenciler için eşleşme (pair) planı.

---

## 7. Ders sonrası sıfırlama

Lablar her öğrencinin kendi makinesinde ve kendi rootless Podman'ında yapılır; paylaşımlı küme veya namespace yoktur. Ama unutulan container'lar portları tutar, volume'lar ve image'lar disk doldurur ve sonraki modüllerde (`address already in use`, "image'ım hangisi?") şaşırtıcı hatalara yol açar.

**Öğrenci makinelerinde (ders sonunda herkese çalıştırtın):**

```bash
REPO=~/openshift
bash "$REPO/scripts/m03/cleanup.sh"
podman secret ls --filter name=m03-
podman images --format '{{.Repository}}:{{.Tag}}' | grep -E 'localhost:5050|m03-challenge|quay.io/' || echo "ek tag yok"
ls ~/.config/containers/registries.conf.d/ 2>/dev/null
podman login --get-login quay.io 2>&1 | head -n 1
ls ~/m03
```

**Açıklama:**

- `cleanup.sh` adı `m03-` ile başlayan Pod, container ve volume'ları **yalnızca listeler**. Listede bir şey varsa öğrenci `bash "$REPO/scripts/m03/cleanup.sh" --delete` ile onaylayarak siler. Betik image'lara ve `~/m03` dosyalarına dokunmaz. `--delete`, listede görünüyorsa `m03-registry-data`'yı da siler: mini projeyi yerel registry ile yapacak öğrenci bunu projeden **sonra** çalıştırsın.
- `podman secret ls`: LAB-03-08 ileri görev 3'te oluşturulan sır kalmış mı? Varsa `podman secret rm AD` (`cleanup.sh` sırları silmez).
- Üçüncü satır: registry'ye gönderim için verilen ek tag'ler ve challenge image'ları. Silme komutları LAB-03-05 ve LAB-03-08 Temizlik bölümlerindedir.
- `registries.conf.d`: LAB-03-05'teki isteğe bağlı "güvensiz registry" dosyası oluşturulduysa silinmeli.
- `podman login --get-login quay.io` "not logged in" benzeri bir yanıt vermeli; vermiyorsa `podman logout quay.io` (veya `podman logout --all`).

**Kalmasında sakınca olmayanlar (ve kalması gerekenler):** `~/m03/hello-web/` dizini, `localhost/hello-web:v3` (mini proje ve CAP-00), `~/m03/m03-pod.yaml` (M04'ün ilk labı), UBI image'ları. Öğrenci M03'ü tamamen kapatmak isterse LAB-03-08'in "M03'ü tamamen bitirdiyseniz" bölümünü uygular.

**macOS/Windows:** Ders sonunda `podman machine stop`. Podman machine'i silmek (`podman machine rm`) bütün image ve container'ları siler; yalnızca bozulduğunda ve son çare olarak (`podman machine rm` + `podman machine init`), öğrenciye ne kaybedeceğini söyledikten sonra.

**GCP VM:** Öğrencilere VM'i durdurtun (maliyet). VM'i silmek gerekmez; M04 aynı VM'de devam eder.

**Eğitmen tarafı:**

- [ ] `demo-script.md` → "Demodan sonra temizlik" adımlarını uygulayın; `cleanup.sh`'ı kendi makinenizde de çalıştırın.
- [ ] Sınıflar arası tam sıfırlama yalnızca **demo için ayrılmış** bir kullanıcıda/makinede yapılır:

```bash
podman system reset
```

  > **Uyarı (yıkıcı işlem):** `podman system reset` o kullanıcının **bütün** Podman verisini (image, container, Pod, volume, ağ, sır, build önbelleği) geri dönüşsüz siler. Kişisel kullanıcınızda veya başka işler için kullandığınız makinede çalıştırmayın. Komut onay ister; ne silineceğini okuyun. Sıfırlamadan sonra bölüm 6.2'deki image'ları yeniden çekin veya çevrimdışı paketten yükleyin.

- [ ] Paylaşımlı makine kullanıldıysa her öğrenci kendi kullanıcısıyla `cleanup.sh --delete` çalıştırsın; dönem sonunda öğrenci hesapları silinecekse `/etc/subuid` ve `/etc/subgid`'deki satırları da temizleyin (`userdel` bunu yapıyor mu, doğrulanmalı).
- [ ] GCP VM'inizi durdurun.
- [ ] Toplanan LAB-03-08 raporlarında gerçek parola veya iç ağ bilgisi varsa saklamayın; öğrenciye geri bildirim verin.
- [ ] Sınıfta gözlemlediğiniz yeni hataları, süre sapmalarını ve "doğrulanmalı" maddelerinin sonuçlarını `field-notes.md`'ye yazın.

---

## 8. Ek: Plan – README – slayt eşlemesi

Modül planı (`M03.md`) konu başlıklarını 1–16 olarak numaralandırır; README ise şablon gereği konu başlıklarını 5. bölümün altında toplar ve mimari, işletim ve sorun gidermeyi ayrı bölümlerde verir. Slayt taslağı (`slides/outline.md`) henüz yazılmadı; aşağıdaki slayt sütunu plandaki S1–S8 bölümlemesidir.

| Plan bölümü | README bölümü | Slayt | Ardından gelen lab / demo |
|---|---|---|---|
| 1 Genel bakış | 1 | S1 | — (açılış sorusu) |
| 2 Container nedir, VM farkı (+ `linux-lab`) | 5.1 | S1 | `LAB-03-01`; Demo C (isteğe bağlı) |
| 3 Namespace ve cgroup | 5.2 | S1 | `LAB-03-01` Adım 6 |
| 6 Container yaşam döngüsü | 5.5 | S1 | `LAB-03-01` |
| 4 Image, katman, tag | 5.3 | S2 | `LAB-03-02` |
| 5 Registry'ler (arama, `pull`, `login`, kimlik bilgisi) | 5.4 | S2 | `LAB-03-02` |
| 7 Port, ortam değişkeni, volume | 5.6 | S3 | Demo A → `LAB-03-03` |
| 8 `Containerfile` ile image oluşturma | 5.7 | S4 | `LAB-03-04` |
| 5 Registry'ler (push kısmı) | 5.4 (push, `auth.json` uyarısı) | S5 | `LAB-03-05` |
| 9 Rootless ve root olmayan kullanıcı | 5.8 | S6 | Demo B → `LAB-03-06` |
| 10 Image boyutu ve güvenliğine giriş | 5.9 | S6 | `LAB-03-06` |
| 11 `podman pod` ile Pod'a geçiş | 5.10 | S7 | `LAB-03-07` |
| 12 Docker ile karşılaştırma | 5.11 | S7 | — |
| 13 Mimari | 6 | S8 (S1'de Podman machine diyagramı) | — |
| 14 İşletim | 9 | S8 | — |
| 15 Sorun giderme | 11 | S8 | `LAB-03-08` |
| 16 Gerçek hayat senaryosu | 12 | S8 | `LAB-03-08`, mini proje |
| — (planda yok) RHCSA notu | 2.1 | S1 (bir cümle) | — |
| — (planda yok) Lab ortamı, ortak ön kontrol, Windows komut satırı | 3.1–3.3 | S1 (ön kontrol) | Bütün lablar |
| — (planda yok) Desteklenen yapılandırmalar ve sürüm notları | 7 | S8 | — |
| — (planda yok) Otomasyon (M28 köprüsü) | 10 | S8 (bir cümle) | — |
| — Mini proje | 13 | S8 | [`rubric.md`](rubric.md) |
