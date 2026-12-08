# LAB-03-01 — İlk Container'lar: Çalıştırma, İnceleme, Silme

Bu labda ilk container'larınızı çalıştırır, bir web sunucusu container'ını arka planda başlatıp `exec`, `logs`, `inspect` ve `top` ile inceler, container'ın yaşam döngüsünü (durdurma, yeniden başlatma, silme) uygular ve aynı sürecin container içinden ve dışından nasıl göründüğünü gözlemlersiniz.

| | |
|---|---|
| **Modül** | M03 — Container Temelleri: Podman |
| **Seviye** | Seviye 0 |
| **Süre** | ~30 dk (ilk image indirme beklemesi hariç) |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol: GCP VM) · kendi Linux bilgisayarınız · macOS / Windows'ta Podman machine |
| **Gerekli yetki** | Normal kullanıcı (rootless Podman); `sudo` gerekmez |
| **Öğrenci başına ortam** | Kendi Podman'ı. Paylaşımlı Linux makinesinde 8080/8081 portları çakışır; her öğrenciye ayrı port verin. |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## Amaç

Bu lab sonunda:

- `podman run` ile bir container'ı ön planda, etkileşimli (`-it`) ve arka planda (`-d`) **çalıştırabileceksiniz**.
- Çalışan bir container'ı `ps`, `logs`, `exec`, `inspect`, `top` ve `port` ile **inceleyebileceksiniz**.
- Container'ı **durdurabilecek, yeniden başlatabilecek ve silebileceksiniz**; çalışan container'ı silmenin neden reddedildiğini **açıklayabileceksiniz**.
- Ana süreç (PID 1) bitince container'ın neden bittiğini ve container'ın yazılabilir katmanının ne zaman kaybolduğunu **açıklayabileceksiniz**.
- Aynı sürecin container içinde PID 1, ana makinede başka bir PID olduğunu **gözlemleyebileceksiniz** (PID namespace'i).

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** 23 dk · **Temizlik:** 4 dk + challenge (isteğe bağlı) 10 dk
- **Uzun bekleme:** İlk `podman run` iki image indirir (`ubi10/ubi` ~80 MB, `ubi10/httpd-24` ~100 MB sıkıştırılmış; registry katman boyutları, 2026-12-07). Bağlantı hızınıza göre birkaç dakika sürebilir.
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] M03 ders notunun 5.1, 5.2 ve 5.5 bölümlerini okudunuz.
- [ ] M00 LAB-00-05: Podman kurulu (macOS/Windows'ta Podman machine oluşturulmuş).
- [ ] Ön kontrol (ders notu 3.2):

```bash
podman --version
podman info --format 'rootless={{.Host.Security.Rootless}} os={{.Host.OS}}'
podman ps -a --filter name=m03-
```

**Açıklama:** İlk iki komut Podman'ın kurulu ve rootless çalıştığını doğrular. Üçüncüsü adı `m03-` ile başlayan container olup olmadığını listeler; bu lab o adları kullanacak.

Beklenen: bir sürüm satırı; `rootless=true os=linux`; üçüncü komutta yalnızca başlık satırı (hiç container yok).

> **macOS / Windows:** `Cannot connect to Podman` hatası alırsanız önce `podman machine start` çalıştırın. Windows'ta komutları Git Bash'te çalıştırın ve oturumun başında `export MSYS_NO_PATHCONV=1` yazın (ders notu 3.3).

> **RHEL VM:** `podman: command not found` alırsanız `sudo dnf install -y container-tools` ile kurun (ders notu 3.2).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 (GCP VM, yerel VM), rootless | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, Podman 6.1.4, 2026-12-08) | Yok |
| Diğer Linux (Fedora, Ubuntu…) | DOCUMENTED (beklenen uyum) | Ubuntu'da Podman sürümü eski olabilir; çıktı biçimi biraz farklı olabilir |
| macOS (Apple Silicon) Podman machine | DOCUMENTED | Adım 6'daki ana makine süreç listesi Podman machine içinde görülür (`podman machine ssh`) |
| Windows 11 Podman machine | DOCUMENTED (koşullu) | Git Bash ile çalıştırma doğrulanmalı; Adım 6 için `podman machine ssh` |

## Senaryo

Bir ekibe yeni katıldınız ve size "uygulamalarımız container olarak çalışıyor" dendi. Henüz hiç container çalıştırmadınız. Bu labda bir Red Hat taban image'ıyla birkaç kısa ömürlü container, sonra Red Hat'in Apache web sunucusu image'ıyla (`ubi10/httpd-24`) arka planda sürekli çalışan bir container başlatacak ve ekibin her gün kullandığı inceleme komutlarını öğreneceksiniz.

```mermaid
flowchart LR
    REG[("registry.access.redhat.com")] -- "pull" --> IMG["Yerel image'lar<br/>ubi10/ubi:10.3<br/>ubi10/httpd-24:10.3"]
    IMG --> C1["m03-hello<br/>echo ve biter"]
    IMG --> C2["m03-shell<br/>etkileşimli bash"]
    IMG --> C3["m03-sleep<br/>sleep 600"]
    IMG --> C4["m03-web<br/>httpd :8080"]
    U["curl localhost:8080"] -- "-p 8080:8080" --> C4
```

Oluşturulacaklar: `m03-hello`, `m03-shell`, `m03-sleep`, `m03-web`, `m03-web-yeni` container'ları; `ubi10/ubi:10.3` ve `ubi10/httpd-24:10.3` image'ları. Temizlikte bütün container'lar silinir; image'lar sonraki lablarda kullanıldığı için **silinmez** (isteğe bağlı silme komutu verilmiştir).

## Adımlar

### Adım 1 — Hazırlık

```bash
mkdir -p ~/m03
cd ~/m03
podman ps --format '{{.Names}} {{.Ports}}' | grep -E ':(8080|8081)->' || echo "8080 ve 8081 bos"
```

**Açıklama:** Bütün M03 lablarının dosyaları `~/m03` altında tutulur. Üçüncü komut, 8080 veya 8081 portunu yayımlamış bir container olup olmadığına bakar. `--format` seçeneği `podman ps` çıktısından yalnızca istediğiniz alanları seçer (Go şablonu, ders notu 3.2).

Beklenen: `8080 ve 8081 bos`. Bir container bu portları kullanıyorsa onu durdurun veya eğitmeninize danışın. RHEL VM'de portu container dışında bir süreç kullanıyor olabilir; `ss -tln | grep -E ':(8080|8081)\b'` ile kontrol edin.

### Adım 2 — İlk container: çalış ve bit

```bash
podman run --rm registry.access.redhat.com/ubi10/ubi:10.3 cat /etc/os-release
```

**Açıklama:**

- `podman run IMAGE KOMUT`, image'dan yeni bir container oluşturur, içinde `KOMUT`'u çalıştırır. Image yerelde yoksa önce indirir (pull).
- `registry.access.redhat.com/ubi10/ubi:10.3` image'ın **tam adıdır**: registry + depo + tag (ders notu 5.4). Kısa ad (`ubi`) kullanmıyoruz.
- `cat /etc/os-release` container'ın ana süreci olur. Dosyayı yazar ve biter; ana süreç bittiği için container da biter.
- `--rm` container bittiğinde onu otomatik siler.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; kısaltılmış):**

```text
Trying to pull registry.access.redhat.com/ubi10/ubi:10.3...
Getting image source signatures
Checking if image destination supports signatures
Copying blob sha256:710bd3897bca3deb157ba79e1d7b345202472c5729c06ea222aa97377f152685
Copying config sha256:4929566bf3d42cc39216e687055f83a72721729cb8cdcb75e7f17c68486ec770
Writing manifest to image destination
Storing signatures
NAME="Red Hat Enterprise Linux"
VERSION="10.3 (Coughlan)"
RELEASE_TYPE=stable
ID="rhel"
...
```

Etkileşimli bir terminalde `Copying blob` satırlarında bir ilerleme çubuğu görürsünüz; özet (digest) değerleri image güncellendikçe değişir.

İkinci kez çalıştırırsanız indirme satırları görünmez; image artık yereldedir.

Şimdi `--rm` olmadan, bir ad vererek çalıştırın:

```bash
podman run --name m03-hello registry.access.redhat.com/ubi10/ubi:10.3 echo "Merhaba container"
podman ps
podman ps -a --filter name=m03-
```

**Açıklama:** `--name m03-hello` container'a sabit bir ad verir. `podman ps` yalnızca **çalışan** container'ları, `-a` (all) durmuş olanları da gösterir; `--filter name=m03-` adı `m03-` içerenleri süzer.

**Gerçek çıktı (son komut; RHEL 10.3, GCP VM, 2026-12-08):**

```text
CONTAINER ID  IMAGE                                      COMMAND               CREATED       STATUS                   PORTS       NAMES
293184a085c7  registry.access.redhat.com/ubi10/ubi:10.3  echo Merhaba cont...  1 second ago  Exited (0) 1 second ago              m03-hello
```

`podman ps` boştur, çünkü `echo` bitti ve container durdu. `STATUS` sütunundaki `Exited (0)` "ana süreç 0 çıkış koduyla (başarıyla) bitti" demektir. Container silinmedi; diskte durmuş halde bekliyor.

**Doğrulama:** `m03-hello` listede, durumu `Exited (0)`.

### Adım 3 — Etkileşimli shell

```bash
podman run -it --name m03-shell registry.access.redhat.com/ubi10/ubi:10.3 bash
```

**Açıklama:** `-i` standart girdiyi açık tutar, `-t` bir terminal ayırır; birlikte container içinde etkileşimli bir `bash` verirler. İstem değişir: `[root@4c1d2e3f4a5b /]#`. Makine adı yerinde container kimliği görünür.

Container'ın **içinde** şu komutları çalıştırın:

```bash
cat /etc/os-release | head -n 2
uname -r
id
cat /proc/1/comm
ls /proc | grep -E '^[0-9]+$'
echo "container icinde yazildi" > /tmp/izim.txt
exit
```

**Açıklama:**

- `uname -r` çekirdek sürümünü yazar. Bu, image'ın değil **ana makinenin** (veya Podman machine'in) çekirdeğidir.
- `id` container içinde root olduğunuzu gösterir (`uid=0(root)`). Rootless Podman'da bu root ana makinede sizin kullanıcınıza eşlenir (LAB-03-06).
- `cat /proc/1/comm` PID 1'in adını yazar: `bash`. Bu container'ın ana süreci sizin shell'inizdir.
- `ls /proc | grep -E '^[0-9]+$'` çalışan süreçlerin PID'lerini listeler (UBI image'ında `ps` kurulu değildir). Yalnızca birkaç PID görürsünüz: ana makinenin yüzlerce süreci bu container'dan görünmez.
- `echo ... > /tmp/izim.txt` container'ın yazılabilir katmanına bir dosya yazar.
- `exit` shell'i, yani PID 1'i bitirir; container durur.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; komut satırları çıkarıldı):**

```text
NAME="Red Hat Enterprise Linux"
VERSION="10.3 (Coughlan)"
6.12.0-264.24.1.el10_3.x86_64
uid=0(root) gid=0(root) groups=0(root)
bash
1
17
18
exit
```

PID listesinde `1` (bash) ile birlikte o anda çalışan `ls` ve `grep`'in PID'leri görünür; sayılar sizde farklı olabilir.

Şimdi ana makinede (container dışında) çekirdek sürümüne bakın ve aynı container'ı yeniden başlatın:

```bash
uname -r
podman start -ai m03-shell
```

**Açıklama:** Ana makinede `uname -r` aynı çekirdek sürümünü yazar (macOS/Windows'ta sizin bilgisayarınızın değil Podman machine'in çekirdeği container'da görünür; macOS terminalinde `uname -r` bir Darwin sürümü yazar). `podman start` durmuş container'ı **yeniden başlatır**, yeni container oluşturmaz. `-a` (attach) çıktısına bağlanır, `-i` girdiyi açar; yani aynı `bash`'e geri dönersiniz.

Container içinde:

```bash
cat /tmp/izim.txt
exit
```

Beklenen: `container icinde yazildi`. Durdurup başlatmak yazılabilir katmanı **korur**. Container silindiğinde ise katman da gider (Adım 7).

### Adım 4 — Arka planda bir web sunucusu

```bash
podman run -d --name m03-web -p 8080:8080 registry.access.redhat.com/ubi10/httpd-24:10.3
podman ps
```

**Açıklama:**

- `-d` (detach) container'ı arka planda başlatır ve terminali geri verir; ekrana container'ın uzun kimliği yazılır.
- `-p 8080:8080` ana makinenin 8080 portunu container'ın 8080 portuna yönlendirir. Sıra **önce ana makine, sonra container**dır (ders notu 5.6). Bu image root olmayan bir kullanıcıyla çalıştığı için Apache 80 değil 8080'i dinler.

**Gerçek çıktı (`podman ps`; RHEL 10.3, GCP VM, 2026-12-08):**

```text
CONTAINER ID  IMAGE                                           COMMAND               CREATED                 STATUS                 PORTS                             NAMES
4196111d72f5  registry.access.redhat.com/ubi10/httpd-24:10.3  /usr/bin/run-http...  Less than a second ago  Up Less than a second  0.0.0.0:8080->8080/tcp, 8443/tcp  m03-web
```

`PORTS` sütununda `0.0.0.0:8080->8080/tcp` yayımlanan portu, `8443/tcp` ise image'ın belgelediği ama yayımlamadığınız portu gösterir.

Sunucuya istek gönderin:

```bash
curl -s -o /dev/null -w '%{http_code}\n' http://localhost:8080/
```

**Açıklama:** `-o /dev/null` yanıt gövdesini atar, `-w '%{http_code}\n'` yalnızca HTTP durum kodunu yazar (M02).

Beklenen: `403` (RHEL 10.3 VM provasında gözlendi). Henüz hiçbir içerik koymadığınız için Apache kendi test sayfasını "403 Forbidden" koduyla döndürür. Bu bir hata değildir: sunucu çalışıyor ve isteğinize yanıt veriyor.

> **macOS / Windows:** Aynı `curl` komutu bilgisayarınızın terminalinde çalışır; Podman machine yayımlanan portu bilgisayarınızın `localhost`'una yönlendirir. Tarayıcıda `http://localhost:8080` da açabilirsiniz.

### Adım 5 — `exec`, `logs`, `inspect`, `top`, `port`

**5a. Çalışan container'ın içinde komut çalıştırın:**

```bash
podman exec m03-web id
podman exec m03-web bash -c 'echo "<h1>M03 LAB-03-01 calisiyor</h1>" > /var/www/html/index.html'
curl -s http://localhost:8080/
```

**Açıklama:** `podman exec AD KOMUT`, **çalışan** bir container'ın içinde ek bir süreç başlatır; ana süreç etkilenmez. İlk komut Apache'nin hangi kullanıcıyla çalıştığını gösterir. İkinci komut Apache'nin belge dizinine bir sayfa yazar. `bash -c '...'` gerekli, çünkü `>` yönlendirmesinin ana makinedeki shell'inizde değil container içinde yapılması gerekir; tek tırnak bunu sağlar.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
uid=1001(default) gid=0(root) groups=0(root)
<h1>M03 LAB-03-01 calisiyor</h1>
```

`uid=1001` ve `gid=0(root)`: bu image, OpenShift'in beklediği gibi root olmayan bir kullanıcıyla ve root grubuyla çalışır (ders notu 5.8). Kullanıcının image içindeki adı `default`'tur; önemli olan UID ve GID'dir.

**5b. Logları okuyun:**

```bash
podman logs --tail 5 m03-web
```

**Açıklama:** `podman logs`, container'ın ana sürecinin standart çıktı ve hata akışına yazdıklarını gösterir. Bu image Apache'nin erişim ve hata kayıtlarını dosyaya değil standart çıktıya yönlendirir; container'larda doğru yöntem budur, çünkü log toplayıcılar (OpenShift'te dahil) bu akışı okur. `--tail 5` son 5 satırı gösterir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; IPv6 adresi kısaltıldı):**

```text
[Tue Dec 08 06:54:11.846007 2026] [mpm_event:notice] [pid 1:tid 1] AH00489: Apache/2.4.63 (Red Hat Enterprise Linux) OpenSSL/3.5.9 configured -- resuming normal operations
[Tue Dec 08 06:54:11.846023 2026] [core:notice] [pid 1:tid 1] AH00094: Command line: 'httpd -D FOREGROUND'
[Tue Dec 08 06:54:13.672832 2026] [autoindex:error] [pid 77:tid 184] [client fe80::...%ens4:45530] AH01276: Cannot serve directory /var/www/html/: No matching DirectoryIndex (index.html) found, and server-generated directory index forbidden by Options directive
fe80::...%ens4 - - [08/Dec/2026:06:54:13 +0000] "GET / HTTP/1.1" 403 5909 "-" "curl/8.12.1"
fe80::...%ens4 - - [08/Dec/2026:06:54:13 +0000] "GET / HTTP/1.1" 200 33 "-" "curl/8.12.1"
```

Satır başındaki istemci adresi ortamınıza göre farklı olabilir: rootless Podman'ın `pasta` ağ aracı isteği container'a ana makinenin kendi adresinden (burada ağ kartının `fe80::` ile başlayan bağlantı-yerel IPv6 adresi) iletir. İlk istekte 403 ve onun nedenini açıklayan `AH01276` hata satırı, sayfayı yazdıktan sonraki istekte 200 olduğuna dikkat edin.

Canlı izleme için **ikinci bir terminal** açın (GCP VM'de ikinci bir SSH oturumu) ve şunu çalıştırın:

```bash
podman logs -f m03-web
```

Birinci terminalde birkaç istek gönderin:

```bash
for i in 1 2 3; do curl -s -o /dev/null http://localhost:8080/; done
```

İkinci terminalde üç yeni erişim satırının anında belirdiğini görün; `Ctrl+C` ile izlemeyi bitirin (container durmaz, yalnızca izleme biter).

**5c. Ayrıntılara bakın:**

```bash
podman inspect --format 'durum={{.State.Status}} pid={{.State.Pid}} kullanici={{.Config.User}} image={{.ImageName}}' m03-web
podman port m03-web
podman top m03-web pid user huser args
```

**Açıklama:**

- `podman inspect` container'ın bütün ayrıntılarını JSON olarak verir; `--format` ile yalnızca istediğiniz alanları seçeriz. `.State.Pid` ana sürecin **ana makinedeki** PID'sidir.
- `podman port` yayımlanan portları gösterir.
- `podman top` container'daki süreçleri listeler: `user` container içindeki kullanıcı, `huser` ana makinedeki karşılığıdır.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; kısaltılmış):**

```text
durum=running pid=10057 kullanici=1001 image=registry.access.redhat.com/ubi10/httpd-24:10.3
8080/tcp -> 0.0.0.0:8080
PID         USER        HUSER       COMMAND
1           default     525288      httpd -D FOREGROUND
48          default     525288      /usr/bin/coreutils --coreutils-prog-shebang=cat /usr/bin/cat
...
52          default     525288      httpd -D FOREGROUND
...
```

`cat` süreçleri, image'ın Apache loglarını standart çıktıya aktarmak için başlattığı yardımcılardır. RHEL 10'da `cat`, `sleep` gibi temel araçlar tek bir `coreutils` programına bağlıdır; süreç listesinde bu yüzden `/usr/bin/coreutils --coreutils-prog-shebang=...` biçiminde görünürler. `HUSER` sütunundaki büyük sayı, container içindeki UID 1001'in ana makinede eşlendiği alt kullanıcı kimliğidir (`/etc/subuid` aralığınızdan; ders notu 5.8). Değerler sizde farklı olacaktır.

### Adım 6 — Aynı süreç, iki görünüm (PID namespace'i)

```bash
podman run -d --name m03-sleep registry.access.redhat.com/ubi10/ubi:10.3 sleep 600
podman exec m03-sleep cat /proc/1/comm
podman exec m03-sleep uname -n
podman inspect --format '{{.State.Pid}}' m03-sleep
ps -o pid,user,cmd -p "$(podman inspect --format '{{.State.Pid}}' m03-sleep)"
```

**Açıklama:**

- `sleep 600` 600 saniye bekleyen bir süreçtir; container'ı ayakta tutmak için kullanıyoruz.
- Container içinde PID 1 `sleep`'tir. `uname -n` container'ın makine adını yazar: container kimliğinin kısa hali (UTS namespace'i).
- `podman inspect --format '{{.State.Pid}}'` aynı sürecin **ana makinedeki** PID'sini verir.
- `ps -o pid,user,cmd -p PID` o PID'yi ana makinenin süreç listesinde gösterir. `$( ... )` içindeki komutun çıktısını yerine koyar (M01).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
sleep
3e83472aaac7
10484
    PID USER     CMD
  10484 kullaniciadi /usr/bin/coreutils --coreutils-prog-shebang=sleep /usr/bin/sleep 600
```

Aynı `sleep` süreci container içinde **PID 1**, ana makinede **10484**. Ana makinede bu süreç **sizin kullanıcınızla** (burada `kullaniciadi`) çalışıyor; container içindeki "root" ana makinede sizsiniz. Bu iki gözlem, PID namespace'i ve kullanıcı namespace'inin özeti.

> **macOS / Windows:** Son komut sizin bilgisayarınızda bir şey bulmaz; süreç Podman machine'in içindedir. Şöyle bakın:
>
> ```bash
> podman machine ssh "ps -o pid,user,cmd -p $(podman inspect --format '{{.State.Pid}}' m03-sleep)"
> ```
>
> `$( ... )` sizin terminalinizde çalışır ve PID'yi komuta yerleştirir; tırnak içindeki `ps` ise Podman machine'de çalışır. Kullanıcı adı Podman machine'in kullanıcısı olur (ör. `user` veya `core`; doğrulanmalı).

Kaynak kullanımına da bakın:

```bash
podman stats --no-stream
```

**Açıklama:** Çalışan container'ların anlık CPU, bellek ve süreç sayısını gösterir. Bu değerler çekirdeğin cgroup'larından okunur (ders notu 5.2). `--no-stream` tek ölçüm alıp çıkar.

### Adım 7 — Yaşam döngüsü: durdur, başlat, sil, yeniden oluştur

**7a. `podman stop` ve PID 1 sinyali:**

```bash
time podman stop m03-sleep
podman ps -a --filter name=m03-sleep --format '{{.Names}} {{.Status}}'
```

**Açıklama:** `podman stop` ana sürece `SIGTERM` gönderir; süreç 10 saniye içinde kapanmazsa `SIGKILL` gönderir. `time` komutun ne kadar sürdüğünü ölçer.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
WARN[0010] StopSignal SIGTERM failed to stop container m03-sleep in 10 seconds, resorting to SIGKILL
m03-sleep

real    0m11.599s
...
m03-sleep Exited (137) 1 second ago
```

Neden 10 saniye? `sleep` container içinde PID 1'dir ve kendi sinyal işleyicisi yoktur; Linux'ta PID 1 böyle bir durumda `SIGTERM`'i **görmezden gelir** (ders notu 5.5). Podman bekler ve sonunda `SIGKILL` gönderir. Çıkış kodu 137 = 128 + 9 (`SIGKILL`). Komutu bir betik içinde (terminalsiz) çalıştırırsanız aynı uyarı `time="..." level=warning msg="StopSignal SIGTERM failed ..."` biçiminde yazılır.

**7b. Çalışan container'ı silmeye çalışın:**

```bash
podman start m03-sleep
podman rm m03-sleep
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
m03-sleep
Error: cannot remove container 3e83472aaac7... as it is running - running or paused containers cannot be removed without force: container state improper
```

**Açıklama:** Podman çalışan bir container'ı sormadan silmez. İki yol vardır: önce `podman stop`, sonra `podman rm`; ya da tek adımda `podman rm -f` (önce durdurur, sonra siler):

```bash
podman rm -f -t 0 m03-sleep
```

**Açıklama:** `-t 0` durdurma için beklenecek süreyi 0 saniye yapar; `SIGKILL` hemen gönderilir. Bu container'ın kaybedecek verisi olmadığı için bunu yapabiliriz.

**7c. Ad çakışması:**

```bash
podman run -d --name m03-web -p 8081:8080 registry.access.redhat.com/ubi10/httpd-24:10.3
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
Error: creating container storage: the container name "m03-web" is already in use by 4196111d72f5.... You have to remove that container to be able to reuse that name: that name is already in use, or use --replace to instruct Podman to do so.
```

**Açıklama:** Her container adı tektir. Aynı komutu "tekrar çalıştırmak" yeni bir container oluşturmaya çalışır. Mevcut container'ı yeniden başlatmak istiyorsanız `podman start`, baştan oluşturmak istiyorsanız önce `podman rm` kullanın. Hata metninin önerdiği `--replace` seçeneği eski container'ı sormadan siler; içindeki yazılabilir katman da gider.

**7d. Yazılabilir katman ne zaman kaybolur?**

```bash
podman stop m03-web
podman start m03-web
sleep 2
curl -s http://localhost:8080/
podman run -d --name m03-web-yeni -p 8081:8080 registry.access.redhat.com/ubi10/httpd-24:10.3
sleep 2
curl -s -o /dev/null -w '%{http_code}\n' http://localhost:8081/
podman rm -f m03-web-yeni
```

**Açıklama:** İlk dört komut `m03-web`'i durdurup başlatır ve Apache'nin açılmasını bekler; Adım 5a'da yazdığınız sayfa hâlâ oradadır. (`sleep 2` olmadan `curl` hiçbir şey yazmayabilir: provada `start`'tan hemen sonraki istek bağlantı hatasıyla bitti, 2 saniye sonra yanıt geldi.) Sonra **aynı image'dan** yeni bir container (`m03-web-yeni`, ana makinede 8081 portu) başlatırız. `sleep 2` Apache'nin açılması için kısa bir bekleme verir. Yeni container'da sayfanız **yoktur**: `403` (test sayfası) dönmesi beklenir. Her container image'ın temiz halinden başlar; Adım 5a'daki değişiklik yalnızca `m03-web`'in yazılabilir katmanındaydı. Son komut yeni container'ı siler.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
m03-web
m03-web
<h1>M03 LAB-03-01 calisiyor</h1>
c86f79adf2f2...
403
m03-web-yeni
```

Bu davranışı kalıcı veriyle nasıl çözeceğinizi LAB-03-03'te (volume) öğreneceksiniz.

## Doğrulama

Temizlikten **önce** çalıştırın:

```bash
podman ps --filter name=m03-web --format '{{.Names}} {{.Status}}'
podman logs m03-web 2>&1 | grep -c '"GET / HTTP/1.1"'
podman exec m03-web cat /var/www/html/index.html
podman ps -a --filter name=m03- --format '{{.Names}} {{.Status}}'
```

**Açıklama:** `2>&1` standart hatayı da standart çıktıya katar; Podman, container'ın hata akışına yazılanları `podman logs`'ta standart hata olarak verir.

| Kontrol | Beklenen |
|---|---|
| `podman ps` | `m03-web Up ...` |
| `logs` sayımı | `1` veya daha büyük bir sayı (erişim satırları var) |
| `exec` | `<h1>M03 LAB-03-01 calisiyor</h1>` |
| `ps -a` | `m03-hello` ve `m03-shell` `Exited (0)`, `m03-web` `Up`; `m03-sleep` ve `m03-web-yeni` **yok** |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `Cannot connect to Podman...` (macOS/Windows) | Podman machine kapalı | `podman machine start` |
| `Error: short-name resolution enforced but cannot prompt without a TTY` (betikte) veya Podman `? Please select an image:` diye registry seçtirmek istiyor (terminalde) | Kısa image adı yazıldı | Tam adı kullanın: `registry.access.redhat.com/ubi10/ubi:10.3` |
| `Error: pasta failed with exit code 1: Listen failed for HOST TCP port */8080: Address already in use` | 8080 başka container veya süreçte | `podman ps --format '{{.Names}} {{.Ports}}'`; diğerini durdurun veya `-p 8082:8080` |
| `the container name "m03-..." is already in use` | Aynı adla bir container zaten var (durmuş olabilir) | `podman ps -a`; `podman rm AD` veya `podman start AD` |
| `cannot remove container ... as it is running` | Çalışan container silinmeye çalışıldı | `podman stop AD && podman rm AD` veya `podman rm -f AD` |
| `podman run -it ... bash` hemen bitiyor, shell gelmiyor | `-it` unutuldu; `bash` terminalsiz başlayıp hemen çıktı | `-it` ile tekrar deneyin |
| `podman exec` → `can only create exec sessions on running containers` | Container durmuş | `podman start AD` |
| `curl: (7) Failed to connect to localhost port 8080` veya `curl: (56)` | Container çalışmıyor, port yayımlanmadı ya da container az önce başladı ve Apache henüz açılmadı | 1–2 saniye bekleyip tekrar deneyin; `podman ps`; `PORTS` sütununda `8080->8080` var mı? |
| `exec` ile sayfa yazarken `Permission denied` | Yanlış dizin; container UID 1001 yalnızca belirli dizinlere yazabilir | Yol tam olarak `/var/www/html/index.html` olmalı |
| İlk `podman run` çok uzun sürüyor | Image indiriliyor | Bekleyin; `podman pull` ile ayrıca indirip ilerlemeyi görebilirsiniz |
| `potentially insufficient UIDs or GIDs available in user namespace` | `/etc/subuid` girişi yok | Ders notu bölüm 11 |

## Temizlik

Bu labın oluşturduğu bütün container'ları silin:

```bash
podman rm -f m03-web m03-shell m03-hello
podman ps -a --filter name=m03-
```

**Açıklama:** `podman rm -f` birden fazla adı aynı anda kabul eder; çalışan `m03-web`'i önce durdurur. `m03-sleep` ve `m03-web-yeni` Adım 7'de silindi; listede kalmışsa onları da ekleyin.

Beklenen: İkinci komut yalnızca başlık satırını yazar.

**Image'lar:** `ubi10/ubi:10.3` ve `ubi10/httpd-24:10.3` sonraki lablarda kullanılır; silmeyin. M03'ü tamamen bitirdiyseniz ve yer açmak istiyorsanız:

```bash
podman rmi registry.access.redhat.com/ubi10/httpd-24:10.3
```

`ubi10/ubi:10.3` image'ını LAB-03-04'e kadar saklayın.

## Challenge

Temizlikten **önce** yapın.

1. `podman ps -a` çıktısını yalnızca **ad, image, ana komut ve durum** sütunlarından oluşan bir tablo olarak yazdırın.
2. `ubi10/ubi:10.3` image'ından, yaklaşık 3 saniye sonra kendiliğinden biten ve **çıkış kodu 3** olan bir container çalıştırın (adı `m03-exit3`). Çıkış kodunu `podman inspect` ile okuyun, sonra container'ı silin.
3. `m03-web` içindeki Apache ana sürecinin ana makinedeki PID'sini bulun ve o PID'nin ana makinede hangi kullanıcıyla çalıştığını gösterin.

**İpucu 1:** `podman ps --help` çıktısında `--format` seçeneğine bakın; şablonda `table` anahtar kelimesi başlık satırı ekler. Alan adları: `.Names`, `.Image`, `.Command`, `.Status`.
**İpucu 2:** `bash -c 'sleep 3; exit 3'`. Çıkış kodu alanı: `.State.ExitCode`.
**İpucu 3:** Adım 6'daki yöntem.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–3 ~8 dk (ilk indirme beklemesi buraya düşer; bu sırada image/container farkını anlatın), Adım 4–5 ~9 dk, Adım 6 ~3 dk, Adım 7 ~6 dk.
- **Vurgu (atlanamaz):** "Ana süreç biterse container biter" (Adım 2, 3, 7a) ve "container silinince yazılabilir katman gider" (Adım 7d). İkincisi LAB-03-03'ün motivasyonudur; demo olarak kendiniz de gösterin.
- **Sınıf sorusu:** Adım 7a'dan sonra "`podman stop` neden 10 saniye sürdü?" diye sorun. Cevabı LAB-03-04'teki `hello-web`'in `SIGTERM` işleyicisine bağlayın.
- **Takılma noktaları:** Image ile container'ı karıştırma ("image'ı sildim ama container duruyor" / tersi); `-p` sırasını ters yazma; aynı komutu tekrar çalıştırıp ad çakışması alma; `-it` unutup shell'in neden gelmediğini sorma; `bash -c` olmadan `podman exec m03-web echo ... > dosya` yazıp dosyayı ana makinede oluşturma.
- **Sınıf ağı:** 20 öğrenci aynı anda ~180 MB indirir. İndirme yavaşsa önceden çekilmiş image'ları `podman save`/`podman load` ile dağıtma yedeğini kullanın (`instructor/notes.md`).
- **macOS/Windows öğrencileri:** Adım 6'da `podman machine ssh` ile ana makine süreç listesine bakmayı gösterin; "container'ın gerçekte nerede çalıştığı" sorusu burada netleşir.
- **Paylaşımlı makine:** Aynı Linux makinesinde birden fazla öğrenci rootless çalışabilir ama 8080/8081 portları çakışır; her öğrenciye bir port aralığı (ör. 8100–8109) verin ve komutlardaki portları değiştirtin.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3 GCP PAYG VM, rootless (prova); sahibin çalıştırması bekleniyor |
| Ürün sürümleri | `podman-6.1.4-1.el10_3`, `crun-1.30.1`, `passt-0^20260728`; `ubi10/ubi:10.3`, `ubi10/httpd-24:10.3` (Apache 2.4.63); macOS 6.2.x denenmedi |
| Kanıt | `evidence/LAB-03-01.md` (VM provası) |
| Açık engeller | `403` yanıtı, `exec ... id` kullanıcı adı (`default`), `podman stop` uyarı metni ve challenge provada doğrulandı; Adım 7d'ye `sleep 2` eklendi. Podman machine içindeki kullanıcı adı; Git Bash ile çalıştırma — doğrulanmalı |

## Kaynaklar

- Podman belgeleri — `podman-run(1)`, `podman-ps(1)`, `podman-exec(1)`, `podman-logs(1)`, `podman-inspect(1)`, `podman-top(1)`, `podman-stop(1)`: <https://docs.podman.io/en/latest/Commands.html> (2026-12-07)
- RHEL 10, "Building, running, and managing containers": <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html-single/building_running_and_managing_containers/index> (2026-12-07)
- UBI 10 image'ları, Red Hat Ecosystem Catalog: <https://catalog.redhat.com/> (2026-12-07); image yapılandırması (`User 1001`, port 8080/8443, `run-httpd`) `registry.access.redhat.com/ubi10/httpd-24:10.3` manifestinden okundu
- `ps(1)`, `time(1)`: lab makinesinde `man KOMUT`
