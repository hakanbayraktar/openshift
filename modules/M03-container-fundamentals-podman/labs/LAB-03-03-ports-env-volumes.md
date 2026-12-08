# LAB-03-03 — Port, Ortam Değişkeni ve Volume

Bu labda küçük bir web sunucusu container'ını port yayımlama ile dışarı açar, aynı image'ı ortam değişkenleriyle farklı içerikle çalıştırır, container silinince verinin kaybolduğunu görür ve veriyi önce adlandırılmış bir volume'da, sonra ana makinedeki bir dizinde (bind mount) kalıcı hale getirirsiniz.

| | |
|---|---|
| **Modül** | M03 — Container Temelleri: Podman |
| **Seviye** | Seviye 0 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol: GCP VM) · kendi Linux bilgisayarınız · macOS / Windows'ta Podman machine (Adım 6'da farklar var) |
| **Gerekli yetki** | Normal kullanıcı (rootless Podman) |
| **Öğrenci başına ortam** | Kendi Podman'ı. Paylaşımlı Linux makinesinde 8000, 8080–8082 portları çakışır. |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## Amaç

Bu lab sonunda:

- `-p HOST:CONTAINER` ile port **yayımlayabilecek** ve sıranın ters yazılmasının sonucunu **açıklayabileceksiniz**.
- `-e` ve `--env-file` ile aynı image'ı farklı ayarlarla **çalıştırabileceksiniz**.
- Container dosya sisteminin geçici olduğunu **gösterebileceksiniz**.
- Adlandırılmış volume ve bind mount ile veriyi **kalıcı hale getirebilecek**, hangisini ne zaman kullanacağınızı **seçebileceksiniz**.
- RHEL'de bind mount için `:Z` seçeneğinin neden gerektiğini **açıklayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** 27 dk · **Temizlik:** 5 dk + challenge (isteğe bağlı) 10 dk
- Yeni image indirilmez (`ubi10/ubi:10.3` LAB-03-01'den yerelde).
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-03-01` tamamlandı.
- [ ] M03 ders notunun 5.6 bölümünü okudunuz.
- [ ] Ön kontrol:

```bash
podman info --format 'rootless={{.Host.Security.Rootless}} os={{.Host.OS}}'
podman ps -a --filter name=m03- --format '{{.Names}}'
podman volume ls --filter name=m03- --format '{{.Name}}'
podman ps --format '{{.Ports}}' | grep -E ':(8000|8080|8081|8082)->' || echo "portlar bos"
```

Beklenen: `rootless=true os=linux`; ikinci ve üçüncü komut boş; `portlar bos`.

> **macOS / Windows:** Önce `podman machine start`. Windows'ta Git Bash ve `export MSYS_NO_PATHCONV=1` (ders notu 3.3); bu labda `-v` ile container içi yol verdiğimiz için bu ayar **özellikle önemlidir**.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 (GCP VM, yerel VM), rootless, SELinux açık | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, Podman 6.1.4, 2026-12-08) | `curl` adresi `localhost` değil `127.0.0.1` olmalı (Adım 2'deki not); Adım 6'daki `:Z` davranışı bu ortama göre yazıldı |
| Diğer Linux | DOCUMENTED (beklenen uyum) | Ubuntu/Debian'da SELinux yoktur; Adım 6a'daki "izin hatası" görülmez |
| macOS (Apple Silicon) Podman machine | DOCUMENTED | Bind mount dizini ev dizininizin altında olmalı; `:Z` bazı sürümlerde `lsetxattr` hatası verir (Adım 6'daki not) |
| Windows 11 Podman machine | DOCUMENTED (koşullu) | Bind mount yol yazımı ve `:Z` davranışı doğrulanmalı |

## Senaryo

Ekip, basit bir duyuru sayfasını container ile yayınlamak istiyor. Üç ihtiyaç var: (1) sayfa ana makinenin bir portundan erişilebilir olmalı, (2) aynı image test ve üretimde farklı başlıkla çalışmalı, (3) sayfaya sonradan eklenen içerik container yeniden oluşturulunca kaybolmamalı.

Sunucu olarak Python'un yerleşik web sunucusunu kullanacağız (M02'de `python3 -m http.server` ile tanışmıştınız); `ubi10/ubi:10.3` image'ında Python 3.12 kuruludur. Sunucu container içinde **8000** portunu dinleyecek; bunu bilerek ana makine portundan farklı seçtik ki `-p` yönü net görünsün.

```mermaid
flowchart LR
    U["curl 127.0.0.1:8080"] -- "-p 8080:8000" --> C["m03-site<br/>python3 http.server :8000"]
    C -- "MESAJ (ortam değişkeni)" --> P["/srv/site/index.html"]
    V[("volume m03-data")] -. "-v m03-data:/srv/site" .-> C2["m03-vol"]
    B["~/m03/site (ana makine)"] -. "-v ~/m03/site:/srv/site:Z" .-> C3["m03-bind"]
```

Oluşturulacaklar: `m03-site`, `m03-site-test`, `m03-ters`, `m03-site-env`, `m03-vol`, `m03-bind` container'ları (her biri adımın sonunda silinir); `m03-data` volume'u; `~/m03/site/` dizini ve `~/m03/site.env` dosyası. Temizlik hepsini kaldırır.

## Adımlar

### Adım 1 — Hazırlık

```bash
mkdir -p ~/m03
cd ~/m03
```

Bu labda kullanacağımız container'ın başlangıç komutu her adımda aynı yapıdadır. Önce ne yaptığını anlayın:

```text
bash -c 'mkdir -p /srv/site && echo "<h1>$MESAJ</h1>" > /srv/site/index.html && exec python3 -m http.server 8000 --directory /srv/site'
```

- `bash -c '...'` tırnak içindeki komutları container içinde bir shell ile çalıştırır. **Tek tırnak** önemlidir: `$MESAJ` sizin terminalinizde değil, container içinde açılır; yani container'a verdiğiniz ortam değişkeninin değeri kullanılır.
- `mkdir -p /srv/site && echo ... > index.html` bir sayfa oluşturur.
- `exec python3 -m http.server 8000 --directory /srv/site` web sunucusunu başlatır. `exec`, shell'in yerine Python'u koyar; böylece Python container'ın ana süreci (PID 1) olur.

### Adım 2 — Port yayımlama

```bash
podman run -d --name m03-site -p 8080:8000 -e MESAJ="Merhaba M03" registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'mkdir -p /srv/site && echo "<h1>$MESAJ</h1>" > /srv/site/index.html && exec python3 -m http.server 8000 --directory /srv/site'
sleep 1
curl -s http://127.0.0.1:8080/
podman port m03-site
```

**Açıklama:**

- Satır sonundaki `\` komutun bir sonraki satırda devam ettiğini belirtir (M01); iki satırı tek komut olarak kopyalayın.
- `-p 8080:8000`: ana makinenin **8080** portuna gelen bağlantılar container'ın **8000** portuna iletilir.
- `-e MESAJ="Merhaba M03"` container'a bir ortam değişkeni verir.
- `sleep 1` sunucunun açılması için kısa bir bekleme.
- `curl` adresinde `localhost` yerine `127.0.0.1` yazıyoruz; nedeni aşağıdaki nottadır.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
11326de34aa4...
<h1>Merhaba M03</h1>
8000/tcp -> 0.0.0.0:8080
```

> **Not — Neden `localhost` değil de `127.0.0.1`?** RHEL'de `localhost` adı hem `127.0.0.1`'e (IPv4) hem `::1`'e (IPv6) çözülür ve `curl` önce IPv6'yı dener. Rootless Podman'ın `pasta` aracı ana makinenin `::1:8080` adresine gelen bağlantıyı container'ın içindeki `::1:8000`'e iletir. Python'un `http.server`'ı bu image'da yalnızca IPv4'te (`0.0.0.0`) dinlediği için bağlantı orada reddedilir ve `curl http://localhost:8080/` hiçbir şey yazmadan `56` koduyla biter (VM provasında gözlendi; `curl` IPv4'e geri dönmez). `127.0.0.1` doğrudan IPv4'ü seçer. LAB-03-01'deki Apache iki protokolü de dinlediği için orada `localhost` sorunsuz çalışmıştı. Bu lab ve sonraki M03 lablarında Python sunucularına hep `127.0.0.1` ile istek göndereceğiz.

**Doğrulama:** `curl` sayfayı döndürüyor; `podman port` çıktısı "container 8000 → ana makine 8080" diyor.

Şimdi sık yapılan hatayı bilerek yapın: sırayı ters yazın.

```bash
podman run -d --name m03-ters -p 8000:8080 -e MESAJ="Ters" registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'mkdir -p /srv/site && echo "<h1>$MESAJ</h1>" > /srv/site/index.html && exec python3 -m http.server 8000 --directory /srv/site'
sleep 1
curl -s http://127.0.0.1:8000/ ; echo "curl cikis kodu: $?"
podman rm -f -t 0 m03-ters
```

**Açıklama:** `-p 8000:8080` "ana makinenin 8000'i → container'ın 8080'i" demektir. Ama container'da 8080'i dinleyen kimse yok; sunucu 8000'dedir. Bağlantı container'a ulaşır ve orada reddedilir. `curl`'ün sıfırdan farklı çıkış kodu bunu gösterir. Son komut container'ı siler; `-t 0` durdurma beklemesini sıfır yapar (Python PID 1 olarak `SIGTERM`'i görmezden geldiği için aksi halde 10 saniye beklerdi; LAB-03-01 Adım 7a).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
curl cikis kodu: 56
m03-ters
```

`56`, "bağlantı sıfırlandı" demektir (`curl -v` ile bakarsanız `Recv failure: Connection reset by peer` görürsünüz): `pasta` bağlantıyı kabul edip container'a iletir, container'da o portu dinleyen olmadığı için bağlantı kapanır. Kural: **`-p DIŞARISI:İÇERİSİ`**.

### Adım 3 — Ortam değişkeniyle farklı ayar

Aynı image'ı başka bir başlıkla, başka bir portta ikinci kez çalıştırın:

```bash
podman run -d --name m03-site-test -p 8081:8000 -e MESAJ="TEST ORTAMI - kullanmayin" registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'mkdir -p /srv/site && echo "<h1>$MESAJ</h1>" > /srv/site/index.html && exec python3 -m http.server 8000 --directory /srv/site'
sleep 1
curl -s http://127.0.0.1:8080/
curl -s http://127.0.0.1:8081/
```

**Açıklama:** İki container aynı image'dan, aynı başlangıç komutuyla başladı; tek fark ortam değişkeni ve ana makine portu. İkisinin de container içinde 8000'i dinlemesi sorun değildir: her container'ın **kendi ağ namespace'i** vardır (ders notu 5.2). Çakışma yalnızca ana makine portunda olur.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
<h1>Merhaba M03</h1>
<h1>TEST ORTAMI - kullanmayin</h1>
```

Çok sayıda değişken için bir dosya kullanın:

```bash
cat > ~/m03/site.env <<'EOF'
MESAJ=Dosyadan gelen mesaj
APP_ORTAM=test
EOF
podman run -d --name m03-site-env -p 8082:8000 --env-file ~/m03/site.env registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'mkdir -p /srv/site && echo "<h1>$MESAJ</h1>" > /srv/site/index.html && exec python3 -m http.server 8000 --directory /srv/site'
sleep 1
curl -s http://127.0.0.1:8082/
podman exec m03-site-env env | grep -E '^(MESAJ|APP_ORTAM)='
podman inspect --format '{{.Config.Env}}' m03-site-env
```

**Açıklama:**

- `cat > dosya <<'EOF' ... EOF` (here-document) iki `EOF` arasındaki satırları dosyaya yazar. `'EOF'` tırnaklı olduğu için içerideki hiçbir şey shell tarafından açılmaz.
- `--env-file` dosyadaki her `AD=DEĞER` satırını bir ortam değişkeni yapar. Dosyada değerin etrafına tırnak koymayın; tırnaklar değerin parçası olur.
- `podman inspect --format '{{.Config.Env}}'` container'ın bütün ortam değişkenlerini gösterir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
<h1>Dosyadan gelen mesaj</h1>
MESAJ=Dosyadan gelen mesaj
APP_ORTAM=test
[PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin container=oci MESAJ=Dosyadan gelen mesaj APP_ORTAM=test HOME=/root HOSTNAME=5d2111c25e2e]
```

> **Uyarı:** Son çıktıya bakın: ortam değişkenleri `podman inspect` ile **açıkça** okunabilir. Parola ve token'ı `-e` ile vermek yaygındır ama makineye erişen herkes görebilir. Gerçek sırlar için `podman secret` (Podman) ve `Secret` (OpenShift, M07) kullanılır.

Bu iki container'ı silin; `m03-site` kalsın:

```bash
podman rm -f -t 0 m03-site-test m03-site-env
```

### Adım 4 — Container dosya sistemi geçicidir

```bash
podman exec m03-site bash -c 'echo "<p>Sonradan eklenen duyuru</p>" >> /srv/site/index.html'
curl -s http://127.0.0.1:8080/
podman rm -f -t 0 m03-site
podman run -d --name m03-site -p 8080:8000 -e MESAJ="Merhaba M03" registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'mkdir -p /srv/site && echo "<h1>$MESAJ</h1>" > /srv/site/index.html && exec python3 -m http.server 8000 --directory /srv/site'
sleep 1
curl -s http://127.0.0.1:8080/
```

**Açıklama:** Önce çalışan container'ın içine bir satır ekliyoruz (`>>` dosyanın sonuna ekler). Sonra container'ı silip **aynı komutla** yeniden oluşturuyoruz.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
<h1>Merhaba M03</h1>
<p>Sonradan eklenen duyuru</p>
m03-site
8364303eaaa3...
<h1>Merhaba M03</h1>
```

Eklenen duyuru **kayboldu**. Yeni container image'ın temiz halinden başladı; eski container'ın yazılabilir katmanı onunla birlikte silindi. Kubernetes'te Pod'lar sık sık silinip yeniden oluşturulduğu için bu, orada her gün karşılaşacağınız bir durumdur.

```bash
podman rm -f -t 0 m03-site
```

### Adım 5 — Adlandırılmış volume

```bash
podman volume create m03-data
podman volume ls --filter name=m03-
podman run -d --name m03-vol -p 8080:8000 -e MESAJ="Volume ilk mesaj" -v m03-data:/srv/site registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'test -f /srv/site/index.html || echo "<h1>$MESAJ</h1>" > /srv/site/index.html; exec python3 -m http.server 8000 --directory /srv/site'
sleep 1
podman exec m03-vol bash -c 'echo "<p>Kalici duyuru</p>" >> /srv/site/index.html'
curl -s http://127.0.0.1:8080/
```

**Açıklama:**

- `podman volume create m03-data` Podman'ın yöneteceği, `m03-data` adında bir veri alanı oluşturur.
- `-v m03-data:/srv/site` bu volume'u container içinde `/srv/site` dizinine bağlar. Sol taraf bir **ad** olduğu için Podman bunun bir volume olduğunu anlar.
- Başlangıç komutu değişti: `test -f DOSYA || ...` "dosya yoksa oluştur" demektir. Böylece volume'da önceden bir sayfa varsa üzerine yazılmaz. `;` önceki komutun sonucundan bağımsız olarak sunucuyu başlatır.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
m03-data
DRIVER      VOLUME NAME
local       m03-data
518c623f35d2...
<h1>Volume ilk mesaj</h1>
<p>Kalici duyuru</p>
```

Şimdi container'ı silin ve volume'u bu kez **farklı bir mesajla** yeni bir container'a bağlayın:

```bash
podman rm -f -t 0 m03-vol
podman run -d --name m03-vol -p 8080:8000 -e MESAJ="Bu mesaj gorunmemeli" -v m03-data:/srv/site registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'test -f /srv/site/index.html || echo "<h1>$MESAJ</h1>" > /srv/site/index.html; exec python3 -m http.server 8000 --directory /srv/site'
sleep 1
curl -s http://127.0.0.1:8080/
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
<h1>Volume ilk mesaj</h1>
<p>Kalici duyuru</p>
```

**Doğrulama:** Container silinip yeniden oluşturuldu ama sayfa ve eklenen duyuru **duruyor**; yeni mesaj yazılmadı, çünkü dosya volume'da zaten vardı.

Volume'un nerede durduğuna ve silinip silinemeyeceğine bakın:

```bash
podman volume inspect --format '{{.Mountpoint}}' m03-data
podman volume rm m03-data
```

**Açıklama:** `Mountpoint` volume'un Podman depolama alanındaki yeridir (rootless: ev dizininizin altında; macOS/Windows'ta Podman machine içinde). İkinci komut hata vermelidir: kullanımda olan bir volume silinemez.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
/home/kullaniciadi/.local/share/containers/storage/volumes/m03-data/_data
Error: volume m03-data is being used by the following container(s): 046da3d61de4...: volume is being used
```

```bash
podman rm -f -t 0 m03-vol
```

### Adım 6 — Bind mount ve SELinux

Bu kez veriyi Podman'ın değil **sizin seçtiğiniz** bir dizinde tutacaksınız. Ana makinede sayfayı oluşturun:

```bash
mkdir -p ~/m03/site
echo "<h1>Ana makineden gelen sayfa</h1>" > ~/m03/site/index.html
ls -l ~/m03/site
```

#### 6a. `:Z` olmadan (yalnızca RHEL ve SELinux açık Linux)

```bash
podman run -d --name m03-bind -p 8080:8000 -v "$HOME/m03/site":/srv/site registry.access.redhat.com/ubi10/ubi:10.3 \
  python3 -m http.server 8000 --directory /srv/site
sleep 1
curl -s http://127.0.0.1:8080/ | head -n 5
podman exec m03-bind ls /srv/site
podman rm -f -t 0 m03-bind
```

**Açıklama:** `-v "$HOME/m03/site":/srv/site` sol tarafı `/` ile başlayan bir **yol** olduğu için bind mount'tur. `$HOME` tırnak içinde yazılır ki yolda boşluk varsa bölünmesin. Bu kez sayfayı oluşturmuyoruz, doğrudan ana makinedeki dizini sunuyoruz.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
<!DOCTYPE HTML>
<html lang="en">
    <head>
        <meta charset="utf-8">
        <title>Error response</title>
ls: cannot open directory '/srv/site': Permission denied
m03-bind
```

Dosya izinleri doğru (`ls -l` ile gördünüz) ve container içinde root'sunuz; yine de `Permission denied`. Neden **SELinux**'tur: ev dizininizdeki dosyalar `user_home_t` etiketini taşır (`ls -Z ~/m03/site` → `unconfined_u:object_r:user_home_t:s0 index.html`), container süreçleri ise yalnızca container'lara ayrılmış etiketlere erişebilir. Python 3.12'nin yanıt sayfasının devamında `Error code: 404` ve `Message: No permission to list directory.` satırları vardır.

> **macOS / Windows / SELinux'suz Linux:** Bu alt adımda hata almayabilirsiniz; sayfa doğrudan görünebilir. Bu normaldir. 6b'ye geçin.

#### 6b. `:Z` ile

```bash
podman run -d --name m03-bind -p 8080:8000 -v "$HOME/m03/site":/srv/site:Z registry.access.redhat.com/ubi10/ubi:10.3 \
  python3 -m http.server 8000 --directory /srv/site
sleep 1
curl -s http://127.0.0.1:8080/
ls -Z ~/m03/site
```

**Açıklama:** `:Z` Podman'a dizini bu container'a özel bir SELinux etiketiyle yeniden etiketlemesini söyler. `ls -Z` dosyanın SELinux bağlamını gösterir (M01'deki `ls -l` çıktısında gördüğünüz `.` işaretinin ayrıntısı).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
<h1>Ana makineden gelen sayfa</h1>
system_u:object_r:container_file_t:s0:c28,c847 index.html
```

Etiket `user_home_t`'den `container_file_t`'ye değişti; sondaki `c28,c847` bu container'a özel kategorilerdir (sizde başka sayılar çıkar).

> **Uyarı:** `:Z`'yi yalnızca bu lab için oluşturduğunuz `~/m03/site` gibi dizinlere uygulayın. Ev dizininizin tamamına veya `/etc`, `/usr` gibi sistem dizinlerine **asla** uygulamayın; etiketleri değişir ve sistem bozulabilir. SELinux'u kapatmak da bir çözüm değildir.

> **macOS:** Bu komut `lsetxattr ... operation not supported` hatası verirse `:Z`'yi silip (`-v "$HOME/m03/site":/srv/site`) tekrar deneyin; macOS'taki dosyalarda SELinux etiketi ayarlanamaz. `ls -Z` macOS'ta farklı bir anlam taşır; atlayın.

> **Windows (Git Bash):** `$HOME` Git Bash'te `/c/Users/KULLANICI` biçimindedir. Podman'ın bu yolu Podman machine'e doğru aktarması ve `:Z` davranışı doğrulanmalı. Sorun yaşarsanız eğitmeninize danışın veya WSL2 içindeki Linux yolunu kullanın.

#### 6c. İki yönlü değişiklik

Ana makinede dosyayı değiştirin ve hemen tekrar isteyin:

```bash
echo "<p>Ana makinede duzenlendi</p>" >> ~/m03/site/index.html
curl -s http://127.0.0.1:8080/
podman exec m03-bind bash -c 'echo "<p>Container icinden yazildi</p>" >> /srv/site/index.html'
cat ~/m03/site/index.html
ls -ln ~/m03/site/index.html
```

**Açıklama:** Bind mount bir kopya değil, **aynı dizindir**: ana makinedeki değişiklik container'da, container'daki değişiklik ana makinede anında görünür. Container içindeki root rootless Podman'da sizin kullanıcınıza eşlendiği için container'ın yazdığı dosya ana makinede **sizin** UID'nize aittir (`ls -ln` sayısal UID gösterir).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
<h1>Ana makineden gelen sayfa</h1>
<p>Ana makinede duzenlendi</p>
<h1>Ana makineden gelen sayfa</h1>
<p>Ana makinede duzenlendi</p>
<p>Container icinden yazildi</p>
-rw-r--r--. 1 1000 1005 99 Dec  8 07:03 /home/kullaniciadi/m03/site/index.html
```

UID ve GID sizin `id -u` ve `id -g` değerlerinizdir (GCP'de kullanıcının birincil grubu genellikle 1000 değildir).

> **Not — Container root değilse:** Container'daki süreç root değil de UID 1001 ise (ör. `ubi10/httpd-24`), o UID ana makinede alt kullanıcı aralığınızdan bir sayıya eşlenir ve sizin dosyanıza **yazamaz**. Bu, bind mount'ta en sık görülen izin hatasıdır. Çözümler (`--userns=keep-id`, `:U` seçeneği, `podman unshare chown`) bu modülün kapsamı dışındadır; adlandırılmış volume kullanmak çoğu durumda sorunu ortadan kaldırır.

```bash
podman rm -f -t 0 m03-bind
```

### Adım 7 — Hangisi ne zaman?

Gördüklerinizi tabloya dökün (cevaplar ders notu 5.6'da):

| Soru | Adlandırılmış volume | Bind mount |
|---|---|---|
| Verinin diskteki yerini kim seçti? | | |
| Container silinince veri kaldı mı? | | |
| Ana makinede dosyayı bir editörle düzenlemek kolay mı? | | |
| RHEL'de ek SELinux ayarı gerekti mi? | | |
| Bir veritabanının verisi için hangisini seçersiniz? | | |
| Geliştirirken kodu container'a vermek için hangisini seçersiniz? | | |

## Doğrulama

Bu lab adım adım container'ları sildiği için doğrulamayı tek seferde yeniden kurarak yapın:

```bash
podman run -d --name m03-vol -p 8080:8000 -e MESAJ="Dogrulama" -v m03-data:/srv/site registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'test -f /srv/site/index.html || echo "<h1>$MESAJ</h1>" > /srv/site/index.html; exec python3 -m http.server 8000 --directory /srv/site'
sleep 1
curl -s http://127.0.0.1:8080/
podman exec m03-vol printenv MESAJ
podman rm -f -t 0 m03-vol
```

| Kontrol | Beklenen |
|---|---|
| `curl` | `Volume ilk mesaj` ve `Kalici duyuru` satırları (volume'daki veri iki silme sonrasında da duruyor) |
| `printenv MESAJ` | `Dogrulama` (ortam değişkeni container'a ulaştı; sayfada görünmemesinin nedeni dosyanın volume'da zaten olması) |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `curl: (56) Recv failure` / `(52) Empty reply` | `-p` sırası ters veya uygulama container'da başka portta | `podman port AD` ile karşılaştırın; `-p DIŞARISI:İÇERİSİ` |
| `curl -s http://localhost:8080/` hiçbir şey yazmıyor (`curl` çıkış kodu `56`), `127.0.0.1` ile çalışıyor | `localhost` önce `::1`'e çözülüyor; `pasta` IPv6 bağlantısını container'a iletiyor, Python sunucusu yalnızca IPv4 dinliyor | `http://127.0.0.1:PORT/` kullanın (Adım 2'deki not) |
| `curl: (7) Failed to connect` | Container çalışmıyor veya port yayımlanmadı | `podman ps -a`; `podman logs AD` |
| `Error: pasta failed with exit code 1: Listen failed for HOST TCP port */8080: Address already in use` | Ana makine portu dolu (önceki adımın container'ı silinmedi) | `podman ps --format '{{.Names}} {{.Ports}}'`; eskiyi silin |
| Sayfada `<h1></h1>` (boş başlık) | `$MESAJ` ana makinede açıldı (çift tırnak kullanıldı) veya `-e` unutuldu | `bash -c` içeriğini tek tırnakla yazın; `podman inspect --format '{{.Config.Env}}' AD` |
| `--env-file` ile değer tırnaklı geliyor (`"Dosyadan..."`) | Dosyada değerin etrafına tırnak konmuş | Tırnakları kaldırın |
| Bind mount: `Permission denied` (RHEL) | SELinux etiketi | `:Z` (yalnızca lab dizinine) |
| macOS: `lsetxattr ... operation not supported` | macOS dosyası yeniden etiketlenemiyor | `:Z`'yi kaldırın |
| Bind mount'ta dizin boş görünüyor | Yanlış yol (ör. `~` tırnak içinde açılmadı) veya Windows yol dönüşümü | `$HOME` kullanın; Git Bash'te `MSYS_NO_PATHCONV=1` |
| `Error: volume m03-data is being used` | Volume'u kullanan container var | Önce container'ı silin |
| `podman rm -f` 10 saniye bekliyor | Python PID 1 olarak `SIGTERM`'i görmezden geliyor | `-t 0` ekleyin |

## Temizlik

```bash
podman rm -f -t 0 m03-site m03-site-test m03-site-env m03-ters m03-vol m03-bind 2>/dev/null
podman volume rm m03-data
rm -rf ~/m03/site ~/m03/site.env
```

**Açıklama:** İlk komut bu labın bütün container adlarını, kalmış olabilecekleri ihtimaline karşı siler; `2>/dev/null` "böyle bir container yok" mesajlarını gizler. `podman volume rm` volume'u ve **içindeki veriyi** siler. Son komut ana makinedeki lab dosyalarını siler.

> **Uyarı (yıkıcı işlem):** `rm -rf` ile yolu iki kez okuyun; yalnızca `~/m03/site` ve `~/m03/site.env` silinmeli.

**Temizliği doğrulama:**

```bash
podman ps -a --filter name=m03-
podman volume ls --filter name=m03-
ls ~/m03
```

Beklenen: İlk iki komut yalnızca başlık satırı yazar; `ls ~/m03` boş çıktı verir (veya yalnızca diğer lablardan kalan dosyaları gösterir).

## Challenge

1. Adım 2'deki sunucuyu, ana makinede **yalnızca `127.0.0.1` adresinden** erişilebilecek şekilde 8090 portunda yayımlayın. `podman port` çıktısında farkı gösterin.
2. Aynı volume'u **iki container'a aynı anda** bağlayın: biri 8080'de sunsun, diğeri (sunucusuz, `sleep 300`) volume'a yeni bir satır yazsın. Satırın sunucuda göründüğünü `curl` ile gösterin.
3. Volume'daki `index.html` dosyasını container başlatmadan ana makineden okuyun.

**İpucu 1:** `-p IP:HOST:CONTAINER`.
**İpucu 2:** İki ayrı `podman run`, ikisinde de `-v m03-data:/srv/site`.
**İpucu 3:** Adım 5'teki `Mountpoint`. Rootless volume'larda dosyalar alt kullanıcı aralığınıza ait olabilir; `podman unshare cat YOL` kullanmanız gerekebilir. macOS/Windows'ta `podman machine ssh`.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~7 dk, Adım 3 ~6 dk, Adım 4 ~4 dk, Adım 5 ~7 dk, Adım 6 ~8 dk, Adım 7 ~3 dk (sınıfla birlikte doldurun).
- **Demo bağlantısı:** Bu labdan önce plan dosyasındaki demoyu yapın: aynı image'dan üç container, birinde dosya değiştir, sil ve yeniden başlat, değişikliğin kaybolduğunu göster; ardından volume ile kalıcı kıl. Adım 4–5 bu demonun öğrenci versiyonudur.
- **Vurgu:** `-p` yönü (Adım 2'deki bilerek yapılan hata); tek tırnak/çift tırnak (`$MESAJ`'ın nerede açıldığı); SELinux'u kapatmak değil `:Z` (Adım 6a/6b).
- **Takılma noktaları:** `\` ile bölünmüş komutları tek tek yapıştırma; `--env-file`'da tırnak; önceki adımın container'ını silmeyip port çakışması; Windows Git Bash'te `-v` yolunun bozulması (`MSYS_NO_PATHCONV=1`); macOS'ta `:Z` hatası.
- **Sınıf sorusu:** "Container içinde `localhost:8000` ile ana makinede `localhost:8080` aynı yer mi?" (Hayır; ağ namespace'i.)
- **macOS/Windows sınıfı:** Adım 6a'yı Linux/RHEL kullanan bir öğrencinin ekranından gösterin; diğerleri SELinux hatasını kendi makinelerinde görmez.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3 GCP PAYG VM, rootless, SELinux `Enforcing` (prova); sahibin çalıştırması bekleniyor |
| Ürün sürümleri | `podman-6.1.4-1.el10_3`, `passt-0^20260728`; `ubi10/ubi:10.3` (Python 3.12.16) |
| Kanıt | `evidence/LAB-03-03.md` (VM provası) |
| Açık engeller | Provada `curl http://localhost:...` Python sunucularında boş döndü (IPv6 `::1` + `pasta`); komutlar `127.0.0.1`'e çevrildi. Ters port çıkış kodu (`56`), SELinux reddi sayfası, `ls -Z` etiketi ve challenge provada doğrulandı. macOS'ta `:Z` davranışı (Podman 6, libkrun); macOS'ta `localhost` davranışı; Windows/Git Bash bind mount yolu; Podman machine'de varsayılan paylaşılan dizinler — doğrulanmalı |

## Kaynaklar

- `podman-run(1)` (`-p`, `-e`, `--env-file`, `-v` ve `:Z`/`:z` seçenekleri), `podman-volume(1)`: <https://docs.podman.io/en/latest/markdown/podman-run.1.html> (2026-12-07)
- RHEL 10, "Building, running, and managing containers" (volume ve SELinux): <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html-single/building_running_and_managing_containers/index> (2026-12-07)
- Python `http.server` modülü: <https://docs.python.org/3.12/library/http.server.html> (2026-12-07)
- macOS'ta `:Z` ve `lsetxattr` sorunu (topluluk kaydı, ek kaynak): <https://github.com/containers/podman/issues/19852> (2026-12-07)
