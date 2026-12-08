# LAB-01-08 — Challenge: Başlamayan Servis

Bu challenge'da lab makinenizdeki `httpd` web sunucusu kasıtlı olarak bozulur; siz de rehber adımlar olmadan, yalnızca M01'de öğrendiğiniz `systemctl status` → `journalctl -u` → kanıt → düzeltme akışıyla servisi yeniden çalıştırır ve kök nedeni tek cümleyle yazarsınız.

| | |
|---|---|
| **Modül** | M01 — Linux Temelleri |
| **Seviye** | Seviye 0 |
| **Süre** | ~15 dk (seviye 1); challenge (seviye 2) için +10 dk |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol; gerçek `systemd` gerekir) · `linux-lab` container'ı **desteklenmez** |
| **Gerekli yetki** | `sudo` yetkili normal kullanıcı (servis yönetimi, sistem logları, `/etc/httpd` altındaki dosyalar root yetkisi ister) |
| **Öğrenci başına ortam** | Kendi lab makinesi. Paylaşımlı makinede yapılmaz (80 numaralı portu ve sistem servisini kullanır). |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-07; betikle ve eşli komutlarla) |

> **Not:** Bu bir **challenge** labıdır. Adım adım çözüm verilmez; yalnızca yöntem, araçlar ve kademeli ipuçları verilir. Takıldığınızda ipuçlarını sırayla açın.

## Amaç

Bu lab sonunda:

- Başlamayan bir servisin nedenini `systemctl status`, `journalctl -u` ve uygulamanın kendi yapılandırma denetimiyle **teşhis edebileceksiniz**.
- Bir hata mesajındaki ipuçlarını (dosya yolu, satır numarası, `(2)`, `(13)`, `(98)` gibi hata numaraları) **yorumlayabileceksiniz**.
- Sorunu "beklenen doğru durum" tanımına göre **en küçük değişiklikle düzeltebileceksiniz**; rastgele deneme ve "sil-kur" yerine kanıta dayalı çalışacaksınız.
- Kök nedeni (root cause) **neyin, nerede, neden** bozulduğunu söyleyen tek bir cümleyle **yazabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** challenge
- **Hazırlık:** 3 dk · **Teşhis ve düzeltme:** 10 dk · **Kök neden yazımı:** 2 dk · **Temizlik:** 3 dk
- Challenge (seviye 2, iki arıza): +10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-01-05` tamamlandı (`systemctl`, `journalctl`); `LAB-01-02` (izinler) ve `LAB-01-07` (`ss -tlnp`) yapıldı.
- [ ] Ders notunun 11. bölümündeki "Servis başlamıyor" akışını ve belirti tablosunu okudunuz.
- [ ] `dnf` paket depolarına erişebiliyor (`httpd` kurulu değilse kurulacak; `sudo dnf repolist` en az bir depo listeler). GCP'deki kullandıkça öde (PAYG) image'ında depolar RHUI'den gelir, `subscription-manager` kaydı **gerekmez ve yapılmaz**. Kendi aboneliğinizi getirdiğiniz (BYOS) image, yerel VM veya fiziksel makinede sistem Developer Subscription ile kayıtlı olmalıdır (ders notu bölüm 3).
- [ ] Ön kontrol:

```bash
ps -p 1 -o comm=
sudo -v && echo "sudo calisiyor"
sudo ss -tlnp | grep -E ':80\s' || echo "80 numarali port bos"
```

**Açıklama:** İlk komut PID 1'in `systemd` olduğunu doğrular. İkinci komut `sudo` yetkinizi tazeler. Üçüncü komut 80 numaralı portu dinleyen süreci gösterir (LAB-01-05 ön kontrolüyle aynı).

Beklenen: `systemd`; `sudo calisiyor`; `80 numarali port bos` **ya da** yalnızca `httpd` süreçlerinin göründüğü satırlar (LAB-01-05'ten sonra temizlik yapmadıysanız `httpd` çalışıyor olabilir; bu sorun değildir).

> **Dikkat:** 80 numaralı portta `httpd` dışında bir süreç varsa (ör. aynı GCP VM'de çalışan OpenShift Local) devam etmeyin; önce onu durdurun (`crc stop`) veya eğitmeninize danışın.

- [ ] Arıza oluşturma yolu (ikisinden biri):
  - **Betikle (kendi başınıza):** Kurs reposundaki `scripts/m01/broken-service.sh` betiği. Alt komutları: `setup` (sağlıklı kurulum, sonunda `check`), `break` (bir gizli arıza), `break 2` (farklı türden iki gizli arıza), `check` ("beklenen doğru durum" kontrolü), `reset` (arızayı ve lab dosyalarını geri alır; `httpd` paketini kaldırmaz). Betik `sudo` ile, root olarak çalıştırılır. Betik RHEL 10.3 GCP VM'de bütün alt komutlarıyla prova edildi (2026-12-07); beklenmedik bir sonuç görürseniz eşli çalışma yolunu kullanın.
  - **Eşli çalışma (sınıfta):** Bir partneriniz veya eğitmeniniz, sizin bakmadığınız bir anda servisinizi bozar.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 lab makinesi (GCP VM, yerel VM) | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, SELinux `Enforcing`, 2026-12-07) | Yok |
| RHEL 9, AlmaLinux, Rocky Linux, CentOS Stream | DOCUMENTED (beklenen uyum) | Hata mesajlarının metni sürüme göre biraz farklı olabilir; betiğin bu dağıtımlarda çalışması doğrulanmalı |
| WSL2 (RHEL) | DOCUMENTED (koşullu) | `systemd` etkin olmalı (`ps -p 1 -o comm=` → `systemd`); bazı arızalar WSL2'de farklı davranabilir (doğrulanmalı) |
| Ubuntu / Debian | Desteklenmez | Servis, paket ve yapılandırma yolları farklı (`apache2`, `/etc/apache2`); betik yalnızca RHEL ailesi için yazılır |
| `linux-lab` container'ı | Desteklenmez | Gerçek `systemd` ve `journald` gerekir; betiğin container'da çalışması hedeflenmez |

## Senaryo

Bir ekip, LAB-01-05'te kurduğunuz iç durum sayfasını kullanıyor. Gece bakım yapan bir arkadaşınız sabah şu mesajı bırakmış: **"Birkaç şey değiştirdim, sonra web sunucusunu yeniden başlattım, ama gelmedi. Acil bakabilir misin?"** Neyi değiştirdiğini yazmamış ve şu an ulaşılamıyor. Göreviniz servisi yeniden çalıştırmak, aynı sorunun tekrarlanmaması için **kök nedeni** bulmak ve ekibe tek cümlelik bir açıklama yazmaktır.

### Beklenen doğru durum ("runbook")

Servisin sağlıklı halinin tanımı aşağıdadır. Düzeltirken bu tanıma dönmeniz gerekir; tanım dışında bir değişiklik (ör. servisi başka bir porta taşımak) "çözüm" sayılmaz.

| Bileşen | Doğru durum |
|---|---|
| Paket | `httpd` kurulu (`rpm -q httpd` bir sürüm yazar) |
| Servis | `httpd.service` hem çalışıyor (`active`) hem açılışta etkin (`enabled`) |
| Port | TCP 80'i yalnızca `httpd` süreçleri dinliyor |
| Yapılandırma | Paketle gelen `/etc/httpd/conf/httpd.conf` değiştirilmemiş; lab ayarları yalnızca `/etc/httpd/conf.d/m01-lab.conf` dosyasında ve içeriği aşağıdaki gibi; `sudo httpd -t` → `Syntax OK` |
| İçerik | `/var/www/html/index.html` var, herkesçe okunabilir, içinde `M01 LAB-01-08 calisiyor` yazıyor |
| Log | `httpd`'nin log dizini `/var/log/httpd` var; erişim ve hata kayıtları oraya yazılıyor |
| Sağlık kontrolü | `curl -s http://localhost` → `M01 LAB-01-08 calisiyor` |

`/etc/httpd/conf.d/m01-lab.conf` dosyasının doğru içeriği:

```apache
# M01 LAB-01-08 lab configuration
ServerName localhost
DirectoryIndex index.html
```

**Açıklama:** `httpd`, ana yapılandırma dosyasının sonundaki `IncludeOptional conf.d/*.conf` satırı sayesinde `/etc/httpd/conf.d/` altındaki her `.conf` dosyasını da okur. Ana dosyayı değiştirmek yerine kendi ayarlarınızı ayrı bir dosyaya koymak iyi bir alışkanlıktır: paket güncellemesi sizin dosyanıza dokunmaz ve değişikliklerinizi tek bakışta görürsünüz. `ServerName` sunucunun kendine verdiği addır; `DirectoryIndex` bir dizin istendiğinde hangi dosyanın gönderileceğini söyler.

```mermaid
flowchart LR
    S["systemctl status httpd"] --> J["journalctl -u httpd"]
    J --> K{"Mesaj ne diyor?"}
    K -->|"dosya + satır"| T["httpd -t, dosyayı oku"]
    K -->|"(2) / (13) / (98)"| E["ls -ld, namei -l, ss -tlnp"]
    T --> D["En küçük düzeltme"]
    E --> D
    D --> V["restart → is-active → curl"]
```

## Adımlar

### Adım 1 — Servisi kurun

#### Betikle

Kurs reposunun lab makinenizde klonlu olduğu yolu bir değişkene yazın (aşağıdaki yolu kendi klonunuza göre değiştirin) ve kurulumu çalıştırın:

```bash
REPO=~/openshift
ls "$REPO/scripts/m01/"
sudo bash "$REPO/scripts/m01/broken-service.sh" setup
```

**Açıklama:** `REPO=...` bir shell değişkeni tanımlar (LAB-01-01); sonraki komutlarda `"$REPO"` bu yola dönüşür. `ls` betiğin orada olduğunu doğrular. `sudo bash BETİK setup` betiği root olarak çalıştırır; `setup`, "beklenen doğru durum" tablosundaki her şeyi kurar (`httpd` kurulu değilse kurar) ve sonunda sağlık kontrolünü çalıştırır.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; `dnf` çıktısı kısaltıldı):**

```text
Installing httpd (dnf install -y httpd)...
...
Complete!
Package: httpd-2.4.63-13.el10_2.8.x86_64
Log directory: /var/log/httpd present.
Content: /var/www/html/index.html ready.
Configuration: /etc/httpd/conf.d/m01-lab.conf ready.
Service: httpd enabled and started.

Running check:
OK    Package
OK    Service active
OK    Service enabled
OK    Port 80
OK    Main configuration
OK    Lab configuration
OK    Configuration test
OK    Content
OK    Log directory
OK    SELinux label
OK    Health check

Setup complete. The service is healthy: curl -s http://localhost
``` Lab makinesinde repo yoksa M00'daki gibi `git clone` ile klonlayın (`git` yoksa `sudo dnf install -y git`).

> **Betik hakkında:** Betik kurs reposundandır ve yalnızca şunlara dokunur: `httpd` paketi ve servisi, `/etc/httpd/` altındaki lab yapılandırması, `/var/www/html/index.html`, `/var/log/httpd/`, kendi durum dizini `/var/lib/m01-lab-08/` ve kendi başlattığı geçici süreçler. Normalde root olarak çalıştıracağınız bir betiği **önce okumanız** gerekir (ders notu bölüm 9, güvenlik); bu labda betiğin **arıza üreten kısmını** okumak challenge'ı bozar. Kapsamı yukarıdaki listeyle sınırlıdır ve `reset` her şeyi geri alır. Challenge bittikten sonra betiği mutlaka okuyun.

#### Elle (eşli çalışma)

```bash
rpm -q httpd || sudo dnf install -y httpd
echo "M01 LAB-01-08 calisiyor" | sudo tee /var/www/html/index.html
sudo tee /etc/httpd/conf.d/m01-lab.conf > /dev/null <<'EOF'
# M01 LAB-01-08 lab configuration
ServerName localhost
DirectoryIndex index.html
EOF
sudo httpd -t
sudo systemctl enable --now httpd
```

**Açıklama:**

- `rpm -q httpd || sudo dnf install -y httpd`: `httpd` kurulu değilse kurar (LAB-01-04, LAB-01-05).
- `echo ... | sudo tee DOSYA`: root'a ait bir dizine yazmanın doğru yolu (LAB-01-05 Adım 4).
- `sudo tee DOSYA > /dev/null <<'EOF' ... EOF`: iki `EOF` arasındaki satırları root olarak çalışan `tee`'ye verir (here-document, LAB-01-02). `> /dev/null`, `tee`'nin aynı metni ekrana da basmasını engeller. Son `EOF` satırının başında boşluk olmamalıdır.
- `sudo httpd -t`: `httpd`'nin yapılandırmayı başlatmadan **denetlemesi**; her şey doğruysa `Syntax OK` yazar.
- `systemctl enable --now`: servisi açılışta etkinleştirir ve hemen başlatır (LAB-01-05 Adım 6).

### Adım 2 — Sağlıklı hali görün

Bozulmadan önce servisin çalıştığını kendi gözünüzle görün ve "sağlıklı" çıktıları not edin:

```bash
systemctl is-active httpd
systemctl is-enabled httpd
systemctl status httpd --no-pager | head -n 5
sudo ss -tlnp | grep -E ':80\s'
curl -s http://localhost
```

Beklenen: `active`, `enabled`, `Active: active (running)` satırı, `httpd` süreçlerinin dinlediği `*:80` satırı ve `M01 LAB-01-08 calisiyor`.

> **İpucu:** Sahada en değerli soru "normalde nasıl görünüyordu?" sorusudur. Sağlıklı haldeyken `sudo httpd -t`, `ls -ld /var/log/httpd` ve `ls -l /etc/httpd/conf.d/` çıktılarını da bir kez çalıştırıp notlarınıza yazın. Arızadan sonra karşılaştırma yapmak çok kolaylaşır.

### Adım 3 — Arızayı oluşturun

#### Betikle

```bash
sudo bash "$REPO/scripts/m01/broken-service.sh" break
clear
```

**Açıklama:** `break`, olası arızalardan birini rastgele seçip uygular, servisi yeniden başlatmayı dener ve hangi arızayı seçtiğini **söylemez** (seçim yalnızca root'un okuyabildiği durum dosyasına yazılır). Servis hâlâ çalışıyorsa, yani arıza bu makinede etkili olmadıysa betik bir hata mesajıyla çıkar; bu durumda `reset`, ardından `setup` çalıştırıp eğitmeninize haber verin. `break`, servis "beklenen doğru durum"da değilse çalışmayı reddeder; önce `setup` çalıştırın. `clear` ekranı temizler; betiğin çıktısına bakmadan başlayın.

#### Eşli çalışma

Arkanızı dönün; partneriniz veya eğitmeniniz terminalinizde arızayı oluşturup ekranı temizlesin (`clear`). Partner, arıza kartını eğitmenden alır.

Arızadan sonra servisin durumuna bakın:

```bash
systemctl is-active httpd
curl -s http://localhost || echo "curl baglanamadi"
```

`active` dışında bir durum (`failed`, `inactive`) görmelisiniz. `curl` ya bağlanamaz (`curl baglanamadi`) ya da beklenen metin yerine **başka bir yanıt** döndürür; ikisi de not edilmesi gereken bir gözlemdir. Saat tutmaya başlayın.

### Adım 4 — Teşhis edin

**Yöntem:** Ders notu bölüm 11'deki "Servis başlamıyor" akışını sırayla izleyin. Her adımda bir komut çalıştırın, gözleminizi **teşhis kaydına** yazın. Bir ipucu bulduğunuzda hemen değiştirmeye başlamayın; önce nedeni **kanıtlayın** (hangi dosya, hangi satır, hangi süreç, hangi dizin).

**Kullanabileceğiniz araçlar:** `systemctl status`, `systemctl cat`, `journalctl -u ... -n ... --no-pager`, `httpd -t`, `cat -n`, `ls -l`, `ls -ld`, `ls -Z`, `namei -l`, `ss -tlnp`, `ps`, `pgrep`, `curl` ve önceki lablarda öğrendiğiniz her salt-okunur komut.

**Kurallar:**

- Teşhis bitmeden `setup`, `reset` veya `break` çalıştırmayın; betiği veya `/var/lib/m01-lab-08/` dizinini okumayın.
- Rastgele değişiklik yapmayın: önce kanıt, sonra düzeltme.
- Şunlar **çözüm sayılmaz**: paketi kaldırıp yeniden kurmak (kök nedeni bulmaz ve sizin yapılandırmanızı siler), servisi başka bir porta taşımak, `chmod 777` ve SELinux'u kapatmak (`setenforce 0`). Sahada da bunlar sorunu gizler, çözmez.

**Teşhis kaydı** (kopyalayıp notlarınıza yapıştırın ve doldurun):

```text
TEŞHİS KAYDI — LAB-01-08
Başlangıç saati      :
Belirti (tam mesaj)  :

Adım                     Komut                          Gözlem
1 Durum (status)       :
2 Journal (ilk hata)   :
3 Uygulama denetimi    :
4 Port / süreç         :
5 Dosya / dizin / izin :

Kök neden (1 cümle)  :
Düzeltme komutu      :
Doğrulama            :
Bitiş saati          :
```

**Kademeli ipuçları** (yalnızca takıldığınızda, sırayla açın):

<details>
<summary>İpucu 1 — Son satır değil, ilk hata</summary>

`sudo journalctl -u httpd -n 30 --no-pager` çıktısında, `systemd`'nin "Failed to start" satırından **önceki** satırlara bakın. `httpd`'nin kendi mesajları çoğunlukla `AH` ile başlayan bir kod içerir (ör. `AH00526`). İlk `AH...` satırını teşhis kaydınıza tam olarak kopyalayın; kök nedene en yakın satır odur.

</details>

<details>
<summary>İpucu 2 — Uygulamaya kendi yapılandırmasını sorun</summary>

`sudo httpd -t` çalıştırın. Bir **dosya adı ve satır numarası** söylüyorsa o satırı `sudo cat -n DOSYA` ile görün ve "beklenen doğru durum"daki içerikle harf harf karşılaştırın. `Syntax OK` diyorsa ama servis yine başlamıyorsa sorun yazımda değil, **ortamdadır**: port, dizin veya erişim izni. Not: `httpd -t`'yi siz kendi shell'inizden çalıştırırsınız; servis ise `systemd` tarafından başlatılır. İkisinin aynı sonucu vermemesi de bir ipucudur.

</details>

<details>
<summary>İpucu 3 — Parantez içindeki sayı</summary>

Mesajda `(2)`, `(13)` veya `(98)` gibi bir sayı varsa bu, işletim sisteminin hata numarasıdır: `(2)` "No such file or directory" (bir dosya veya dizin yok), `(13)` "Permission denied" (erişim reddedildi), `(98)` "Address already in use" (port başka bir süreçte). Ders notu bölüm 11'deki belirti tablosunda karşılığını bulun. Sırasıyla `ls -ld YOL`, `namei -l YOL`, `sudo ss -tlnp` işinize yarar. İzinler `ls -l`'de doğru göründüğü halde erişim reddediliyorsa `ls -Z` ile dosyanın SELinux etiketine bakın ve LAB-01-07 Adım 6'daki `restorecon` adımını hatırlayın.

</details>

<details>
<summary>İpucu 4 — Sonlandırdığım süreç geri geliyor</summary>

Bir süreci `kill` ile durdurduğunuz halde birkaç saniye sonra yeni bir PID ile yeniden beliriyorsa, onu yeniden başlatan bir yönetici vardır. `systemctl status PID` komutu, o sürecin hangi `systemd` birimine ait olduğunu söyler. Süreci değil, **birimi** durdurun.

</details>

### Adım 5 — Düzeltin ve doğrulayın

Bulduğunuz sorunu "beklenen doğru durum" tablosuna göre **en küçük değişiklikle** düzeltin. Bir yapılandırma dosyasını değiştirmeden önce kopyasını alın (`sudo cp DOSYA DOSYA.yedek`; ders notu bölüm 9) ve düzeltme bitince bu kopyayı silin, çünkü `conf.d` altında `.conf` ile bitmeyen dosyalar okunmaz ama dizinde kalabalık yapar. Ardından servisi yeniden başlatıp sonucu kontrol edin:

```bash
sudo systemctl restart httpd
systemctl is-active httpd
```

**Açıklama:** `restart` servisi durdurup yeniden başlatır; başarısız durumdaki bir servis için `start` ile aynı işi görür. `is-active` `active` yazmıyorsa teşhise geri dönün: belki ikinci bir sorun vardır ya da düzeltme eksik kalmıştır.

#### Betikle

```bash
sudo bash "$REPO/scripts/m01/broken-service.sh" check
```

**Açıklama:** `check`, "beklenen doğru durum" tablosunun her satırını denetler ve her biri için `OK` veya `FAIL` yazar (SELinux kapalıysa etiket satırı `SKIP` olur). Hepsi `OK` ise sıfır, değilse sıfırdan farklı bir çıkış koduyla biter.

#### Betiksiz

```bash
systemctl is-active httpd
systemctl is-enabled httpd
sudo httpd -t
sudo ss -tlnp | grep -E ':80\s'
curl -s http://localhost
```

Beklenen: `active`; `enabled`; `Syntax OK`; yalnızca `httpd` süreçlerinin göründüğü `LISTEN` satırları; `M01 LAB-01-08 calisiyor`.

### Adım 6 — Kök nedeni yazın

Teşhis kaydınızın son satırlarını doldurun. Kök neden cümlesi **neyin, nerede, neden** bozulduğunu söylemelidir; "httpd çalışmıyordu" bir belirtidir, kök neden değildir. Örnek biçim (bu labda olmayan başka bir arızadan): "Sitenin `index.html` dosyası yalnızca root'un okuyabileceği `600` iznine sahipti; istekleri işleyen `apache` kullanıcısı dosyayı okuyamadığı için sayfa yerine `403 Forbidden` dönüyordu."

## Doğrulama

Lab başarıyla tamamlandıysa:

- [ ] `systemctl is-active httpd` → `active` ve `systemctl is-enabled httpd` → `enabled` (betikle: `check` bütün satırlarda `OK`).
- [ ] `curl -s http://localhost` → `M01 LAB-01-08 calisiyor`.
- [ ] Teşhis kaydınızda en az üç adım için komut ve gözlem yazılı; journal'daki ilk hata satırı tam olarak kopyalanmış.
- [ ] Kök nedeni **tek cümleyle** yazdınız; düzeltmeniz "beklenen doğru durum" tablosuna uyuyor ve "çözüm sayılmaz" listesindeki yollardan birini kullanmadınız.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Hemen `restart` denedim, yine `failed` | Teşhis atlandı; aynı arıza duruyor | `systemctl status` ve `journalctl -u httpd` ile başlayın; önce kanıt |
| `journalctl` yalnızca "Failed to start ..." gösteriyor, ayrıntı yok | Yalnızca son satırlara bakıldı veya `sudo` kullanılmadı | `sudo journalctl -u httpd -n 50 --no-pager`; "Failed" satırının **üstündeki** satırları okuyun |
| `status` çıktısında takıldım, komut istemi gelmiyor | Çıktı sayfalayıcıda açıldı | `q` ile çıkın veya `--no-pager` ekleyin |
| Dosyayı düzelttim, `httpd -t` `Syntax OK` diyor ama servis hâlâ `failed` | Düzeltmeden sonra servis yeniden başlatılmadı ya da ikinci bir sorun var | `sudo systemctl restart httpd`, ardından journal'a yeniden bakın |
| `nano` kaydederken "Permission denied" | Dosya root'a ait; `sudo` olmadan açıldı | `sudo nano DOSYA` |
| Bir süreci `kill` ettim ama geri geldi | Süreci `systemd` gibi bir yönetici yeniden başlatıyor | İpucu 4: `systemctl status PID` ile birimini bulun, `systemctl stop BIRIM` |
| Servis çalışıyor ama `curl` başka bir sayfa veya hata döndürüyor | Servis `active` olsa da içerik doğru değil | `active` "çalışıyor" demektir, "doğru çalışıyor" demek değildir; içerik satırını tabloya göre kontrol edin, `sudo tail /var/log/httpd/error_log` |
| `bash: .../broken-service.sh: No such file or directory` | `REPO` yolu yanlış veya klonunuz eski | `ls "$REPO/scripts/m01/"`; gerekirse `git -C "$REPO" pull` |
| `ERROR: Run as root: sudo bash ...` | Betik `sudo` olmadan çalıştırıldı | Komutun başına `sudo` ekleyin |
| `NOT SUPPORTED: ...` | Betik container'da (`linux-lab`), Debian/Ubuntu'da veya `systemd` olmayan bir ortamda çalıştırıldı | RHEL 10 lab makinesine geçin |
| `conf.d` altında `m01-lab.conf.yedek` kaldı | Yedek dosya silinmedi | Uzantısı `.conf` olmadığı için `httpd` onu okumaz; yine de düzeltme bitince silin |
| Düzelttim ama `restart` yine başarısız; journal'da `httpd.service: Start request repeated too quickly.` | 10 saniyede 5'ten fazla başarısız başlatma; `systemd` yeni başlatmaları geçici olarak reddediyor (RHEL 10.3'te görüldü) | `sudo systemctl reset-failed httpd`, ardından `sudo systemctl start httpd` |
| `ERROR: The previous break is not fixed yet. ...` | Önceki arıza düzeltilmeden yeniden `break` çalıştırıldı | Arızayı düzeltip `check` çalıştırın ya da `reset`, ardından `setup` |

## Temizlik

Önce arızayı ve labın kendi dosyalarını geri alın:

### Betikle

```bash
sudo bash "$REPO/scripts/m01/broken-service.sh" reset
```

**Açıklama:** `reset`, uygulanmış bir arıza kaldıysa onu geri alır, betiğin başlattığı geçici süreçleri durdurur, `/etc/httpd/conf.d/m01-lab.conf` (ve varsa `m01-lab.conf.yedek` kopyasını), `/var/www/html/index.html` dosyasını ve `/var/lib/m01-lab-08/` durum dizinini siler. Arıza uygulanmamış olsa da hatasız çalışır. İçeriği labın olmayan bir dosyayı silmez, uyarı verip bırakır. `httpd` paketini kaldırmaz; bunu aşağıdaki son adım yapar.

### Betiksiz (eşli çalışma)

Adım 5'te arızayı düzelttiyseniz ek bir geri alma gerekmez. Düzeltemediyseniz partnerinizden veya eğitmeninizden uyguladığı arızayı geri almasını isteyin. Ardından labın dosyalarını silin:

> **Uyarı (yıkıcı işlem):** Aşağıdaki komutlar lab yapılandırmasını, test sayfasını ve arıza için kullanılmış olabilecek `/var/lib/m01-lab-08` yardımcı dizinini onay sormadan siler.

```bash
sudo rm -f /etc/httpd/conf.d/m01-lab.conf /etc/httpd/conf.d/m01-lab.conf.yedek /var/www/html/index.html
sudo rm -rf /var/lib/m01-lab-08
```

### Her iki yolda: `httpd`'yi kaldırın

Son olarak `httpd`'yi LAB-01-05'in temizliğindeki gibi kaldırın:

> **Uyarı (yıkıcı işlem):** Aşağıdaki komutlar servisi durdurur, `httpd` paketini kaldırır ve web sunucusunun log dizinini siler.

```bash
sudo systemctl disable --now httpd
sudo dnf remove -y httpd
sudo rm -rf /var/log/httpd
sudo systemctl reset-failed
```

**Açıklama:** `disable --now` servisi açılıştan çıkarır ve durdurur. `dnf remove -y` paketi ve yalnızca onun için kurulmuş bağımlılıkları kaldırır. Log dizini paketin parçası olmadığı için elle silinir. `systemctl reset-failed`, başarısız birimlerin "failed" kaydını temizler; böylece `systemctl --failed` listesi bu labdan kalan kayıtları göstermez.

**Temizliği doğrulama:**

```bash
rpm -q httpd
ls -d /etc/httpd/conf.d/m01-lab.conf /var/www/html/index.html /var/log/httpd /var/lib/m01-lab-08 2>&1
systemctl --failed --no-pager
sudo ss -tlnp | grep -E ':80\s' || echo "80 numarali port bos"
```

Beklenen: `package httpd is not installed`; `ls` her yol için "No such file or directory"; `systemctl --failed` "0 loaded units listed"; `80 numarali port bos`.

## Challenge

**Seviye 2 — İki arıza birden.** Servisi yeniden kurun (`setup`) ve bu kez iki arızayı aynı anda oluşturun:

```bash
sudo bash "$REPO/scripts/m01/broken-service.sh" setup
sudo bash "$REPO/scripts/m01/broken-service.sh" break 2
clear
```

İki arıza farklı türdendir. Birincisini düzelttiğinizde servis yine başlamaz ama **mesaj değişir**; bu, doğru yolda olduğunuzun işaretidir. Teşhis kaydını iki arıza için ayrı ayrı doldurun ve mesajın nasıl değiştiğini yazın. Eşli çalışıyorsanız partneriniz eğitmenden iki farklı arıza kartı alır.

Ek olarak:

1. **Kendi kontrol listeniz:** Bu labdan öğrendiklerinizle "Servis başlamıyor" durumu için en fazla altı adımlık kişisel kontrol listenizi notlarınıza yazın. Her adımda bir komut olsun.
2. **Kalıcılık:** Düzelttiğiniz servisin sunucu yeniden başladıktan sonra da geleceğini, makineyi yeniden başlatmadan hangi iki komutla kanıtlarsınız? (RHCSA sınavında yapılandırmaların yeniden açılıştan sonra da çalışması beklenir.)

**İpucu:** Bir arızayı düzelttikten sonra `sudo systemctl restart httpd` ve ardından `sudo journalctl -u httpd -n 20 --no-pager` çalıştırın; **yeni** ilk hata satırını İpucu 1'deki gibi okuyun. Kalıcılık için LAB-01-05 Adım 6'yı hatırlayın.

(Arıza kataloğu, beklenen belirtiler ve çözümler: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre:** Seviye 1 için 15 dk. İlk 7 dakikada journal'daki ilk hata satırını bulamayanlara İpucu 1'i, 10. dakikada İpucu 2'yi açtırın. 15. dakikada çözemeyen öğrenciyle birlikte teşhis kaydını doldurun; çözümü söylemek yerine "bu satır size hangi dosyayı gösteriyor?" diye sorun.
- **Hazırlık:** Bu labdan önce `demo-script.md`'deki "bozuk servis" demosu yapılmış olmalı (LAB-01-05'ten hemen önce). Demo farklı bir arıza türü kullanır; öğrenciler yöntemi görmüş ama bu labdaki arızaları görmemiş olur.
- **Eşli çalışma düzeni:** Öğrencileri ikişer eşleyin; her öğrenci partnerinin makinesinde arıza oluşturur. Arıza komutları `instructor/challenge-solutions.md` → "Arıza kataloğu" bölümündedir. Kartları önceden yazdırın; aynı arızayı yan yana oturan öğrencilere vermeyin. SELinux etiketi arızasını (katalogda F4) yalnızca seviye 2'de ve SELinux'un `Enforcing` olduğu makinelerde kullanın.
- **Vurgu:** "Belirti ≠ kök neden" ve "önce kanıt, sonra düzeltme". "Sil-kur" ve `setenforce 0` önerilerini sınıfta açıkça tartışın: sorun gider gibi görünür ama neden bilinmediği için tekrar eder. OpenShift'te aynı akış `oc get pods` → `oc describe` → `oc logs` olarak karşınıza çıkacak (M08).
- **Kapanış (5 dk):** İki-üç öğrenciden teşhis kaydını sesli okumasını isteyin. Kök neden cümlelerini "neyin, nerede, neden" ölçütüne göre birlikte düzeltin.
- **RHCSA bağlantısı:** Servis sorunlarını teşhis etme, `systemctl enable` ile kalıcılık ve varsayılan SELinux dosya bağlamlarını `restorecon` ile geri yükleme EX200 hedefleriyle örtüşür; RHCSA'ya hazırlanan öğrencilere seviye 2'yi önerin.
- **Betik durumu:** `scripts/m01/broken-service.sh` RHEL 10.3 GCP VM'de (SELinux `Enforcing`) prova edildi (2026-12-07): `setup`, `break` (F1, F2, F3), `break 2` (F1+F3, F2+F3, F1+F4), `check`, `reset` beklendiği gibi çalıştı. Provada F4'ün eski hali (`admin_home_t` etiketi) etkisiz çıktı ve düzeltildi (`challenge-solutions.md` F4). İlk sınıftan önce alt komutları kendi makinenizde bir kez deneyin (`field-notes.md`); eşli çalışma yolunu yedek olarak hazır tutun.
- **`systemd` başlatma sınırı:** Arka arkaya başarısız `restart` deneyen öğrenci `Start request repeated too quickly` ile karşılaşır ve düzeltmesi doğru olsa bile servis başlamaz. Bunu bir "ikinci arıza" sanmasın; `sudo systemctl reset-failed httpd` gösterin.
- **Paylaşımlı makine yok:** Her öğrenci kendi makinesinde çalışır. Ders sonunda herkese temizlik doğrulamasını çalıştırtın.
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-07) |
| Tarih | 2026-12-07 |
| Ortam | RHEL 10.3 GCP VM, SELinux `Enforcing` (prova); sahibin çalıştırması bekleniyor |
| Ürün sürümleri | RHEL 10.3; `httpd-2.4.63-13.el10_2.8`; systemd 257 |
| Kanıt | `evidence/LAB-01-08.md` (VM provası: betiğin bütün alt komutları, F1–F4 journal mesajları, `httpd -t` davranışı) |
| Açık engeller | Betik RHEL 9 / uyumlu dağıtımlarda ve `aarch64`'te denenmedi; WSL2 davranışı — doğrulanmalı |

## Kaynaklar

- `systemctl(1)`, `journalctl(1)`, `systemd.service(5)`: lab makinesinde `man KOMUT`; çevrimiçi <https://man7.org/linux/man-pages/man1/systemctl.1.html>, <https://man7.org/linux/man-pages/man1/journalctl.1.html> (2026-12-07)
- Apache HTTP Server 2.4, `httpd` komut satırı seçenekleri (`-t`): <https://httpd.apache.org/docs/2.4/programs/httpd.html> (2026-12-07)
- Apache HTTP Server 2.4, yapılandırma dosyaları ve `Include`/`IncludeOptional`: <https://httpd.apache.org/docs/2.4/configuring.html>, <https://httpd.apache.org/docs/2.4/mod/core.html#includeoptional> (2026-12-07)
- Apache HTTP Server 2.4, log dosyaları ve `ErrorLog`: <https://httpd.apache.org/docs/2.4/logs.html> (2026-12-07)
- `errno(3)` — hata numaraları (`ENOENT` 2, `EACCES` 13, `EADDRINUSE` 98): <https://man7.org/linux/man-pages/man3/errno.3.html> (2026-12-07)
- RHEL 10 belgeleri ana sayfası (systemd ile servis yönetimi, SELinux başlıkları): <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10> (2026-12-07)
