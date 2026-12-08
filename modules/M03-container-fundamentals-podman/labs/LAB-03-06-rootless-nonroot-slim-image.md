# LAB-03-06 — Rootless, Root Olmayan Kullanıcı ve Küçük Image

Bu labda rootless Podman'ın container içindeki root'u ana makinede nasıl yetkisiz bir kullanıcıya eşlediğini görür, `hello-web:v1`'in OpenShift'in rastgele UID davranışında neden bozulduğunu yerelde yeniden üretir ve sorunu çok aşamalı, `USER` tanımlı, daha küçük bir `hello-web:v3` image'ıyla çözersiniz.

| | |
|---|---|
| **Modül** | M03 — Container Temelleri: Podman |
| **Seviye** | Seviye 0 |
| **Süre** | ~25 dk |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol: GCP VM) · kendi Linux bilgisayarınız · macOS / Windows'ta Podman machine (Adım 1 ve 3'te farklar var) |
| **Gerekli yetki** | Normal kullanıcı (rootless Podman) |
| **Öğrenci başına ortam** | Kendi Podman'ı; build sırasında internet erişimi (UBI paket deposu) |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## Amaç

Bu lab sonunda:

- Rootless Podman'da container içindeki UID'lerin ana makinedeki UID'lere nasıl eşlendiğini **gösterebileceksiniz**.
- Rootless Podman ile image içindeki `USER`'ın farklı şeyler olduğunu **açıklayabileceksiniz**.
- Root varsayan bir image'ın rastgele UID ile neden bozulduğunu yerelde **yeniden üretebileceksiniz**.
- Yazılan dizinleri root grubuna açan, `USER` tanımlı ve çok aşamalı bir `Containerfile` **yazabileceksiniz**.
- Yeni image'ın daha küçük ve daha az araç içerdiğini **ölçebilecek** ve bu seçimi **gerekçelendirebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** 20 dk · **Temizlik:** 3 dk + challenge (isteğe bağlı) 10 dk
- **Uzun bekleme:** Adım 5'teki build UBI deposundan Python ve bağımlılıklarını indirir (27 paket, ~20 MB; GCP VM'de birkaç saniye, yavaş ağda 1–3 dk).
- Bu lab **atlanamaz**; OpenShift'te en sık karşılaşılan image sorununun özüdür.
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-03-04` tamamlandı: `~/m03/hello-web/` dizini ve `localhost/hello-web:v1` image'ı var.
- [ ] `LAB-03-02` Adım 3: `ubi10/ubi-micro:10.3` yerelde (yoksa build sırasında indirilir).
- [ ] M03 ders notunun 5.8 ve 5.9 bölümlerini okudunuz.
- [ ] Ön kontrol:

```bash
podman info --format 'rootless={{.Host.Security.Rootless}} os={{.Host.OS}}'
podman image exists localhost/hello-web:v1 && echo "hello-web:v1 hazir"
ls ~/m03/hello-web
podman ps --format '{{.Ports}}' | grep -E ':(8080|8081)->' || echo "portlar bos"
```

Beklenen: `rootless=true os=linux`; `hello-web:v1 hazir`; `app.py Containerfile` (`.containerignore` gizli dosyadır, `ls -a` ile görünür); `portlar bos`.

> **macOS / Windows:** Önce `podman machine start`. Windows'ta Git Bash ve `export MSYS_NO_PATHCONV=1`.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 (GCP VM, yerel VM), rootless | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, Podman 6.1.4, 2026-12-08) | `curl` adresi `127.0.0.1` (LAB-03-03 Adım 2'deki not) |
| Diğer Linux | DOCUMENTED (beklenen uyum) | — |
| macOS (Apple Silicon) Podman machine | DOCUMENTED | Adım 1'deki `podman unshare` ve ana makine süreç listesi Podman machine içinde çalıştırılır; Adım 3'teki 1024 altı port davranışı farklı olabilir |
| Windows 11 Podman machine | DOCUMENTED (koşullu) | macOS ile aynı farklar; Git Bash doğrulanmalı |

## Senaryo

`hello-web:v1` sizin makinenizde sorunsuz çalışıyor. Ekipten biri onu bir OpenShift cluster'ına koyduğunda ana sayfa `500` hatası veriyor, `/healthz` ise `ok` diyor. Bu labda sorunu cluster'a hiç dokunmadan kendi makinenizde yeniden üretir ve düzeltirsiniz. Ayrıca image'ı küçültür, içindeki gereksiz araçları (paket yöneticisi, `ps`) çıkarırsınız.

```mermaid
flowchart TB
    subgraph V1["hello-web:v1"]
        A1["ubi10/ubi (~220 MB)<br/>+ procps-ng"]
        B1["/app/data → root:root 755"]
        C1["USER yok → root"]
    end
    subgraph V3["hello-web:v3"]
        A3["build aşaması: ubi10/ubi + dnf<br/>(son image'a girmez)"]
        B3["çalışma aşaması: ubi10/ubi-micro<br/>+ yalnızca python3"]
        C3["/app → root grubu, g=u<br/>USER 1001"]
    end
    R["--user 12345:0<br/>(OpenShift taklidi)"]
    R -- "500: yazamıyor" --> V1
    R -- "200: çalışıyor" --> V3
```

Oluşturulacaklar: `~/m03/hello-web/Containerfile.v3`; `localhost/hello-web:v3` image'ı; `m03-v1`, `m03-v1-random`, `m03-v3`, `m03-v3-random` container'ları. Temizlikte container'lar silinir; `Containerfile.v3` ve `v3` image'ı mini proje ve LAB-03-08 için saklanır.

## Adımlar

### Adım 1 — Rootless'ı gözlemleyin: container'daki root kimdir?

```bash
id
grep "^$(id -un):" /etc/subuid
podman unshare cat /proc/self/uid_map
```

**Açıklama:**

- `id` ana makinedeki kullanıcı kimliğinizi gösterir.
- `/etc/subuid` satırı size ayrılan alt UID aralığını gösterir: `kullanici:BAŞLANGIÇ:SAYI`.
- `podman unshare KOMUT`, komutu Podman'ın kullandığı **kullanıcı namespace'inin içinde** çalıştırır. `/proc/self/uid_map` bu namespace'teki eşlemeyi verir. Her satır: `İÇERİDEKİ_UID  DIŞARIDAKİ_UID  ADET`.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; grup listesi kısaltıldı):**

```text
uid=1000(kullaniciadi) gid=1005(kullaniciadi) groups=1005(kullaniciadi),4(adm),...,1000(google-sudoers),... context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
kullaniciadi:524288:65536
         0       1000          1
         1     524288      65536
```

Okuma: container içindeki **UID 0 (root)** ana makinede **1000'e (sizin kullanıcınız)**; container içindeki UID 1–65536 ana makinede 524288–589823'e eşlenir. Container'daki root ana makinede sizden fazlası değildir. Değerler sizde farklı olacaktır.

> **macOS / Windows:** `podman unshare` uzaktan (Podman machine üzerinden) çalışmaz. Aynı bilgiyi Podman machine içinde görün: `podman machine ssh "id; podman unshare cat /proc/self/uid_map"`.

Şimdi bunu çalışan bir container'da görün:

```bash
podman run -d --name m03-v1 -p 8080:8080 localhost/hello-web:v1
sleep 1
podman exec m03-v1 id
podman top m03-v1 user huser pid args
ps -o user,pid,args -p "$(podman inspect --format '{{.State.Pid}}' m03-v1)"
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
uid=0(root) gid=0(root) groups=0(root)
USER        HUSER       PID         COMMAND
root        1000        1           python3 /app/app.py
USER         PID COMMAND
kullaniciadi 22229 python3 /app/app.py
```

Container içinde `root`; ana makinede `1000`, yani siz. Rootless Podman **ana makineyi** korur. Ama container'ın **içinde** uygulama hâlâ root'tur: uygulamadaki bir açık container içindeki her dosyayı değiştirebilir. Bu ikinci sorunu `USER` çözer (ders notu 5.8 tablosu). macOS/Windows'ta son komutu `podman machine ssh` ile çalıştırın (LAB-03-01 Adım 6).

### Adım 2 — `v1`'i OpenShift gibi çalıştırın

OpenShift container'ı image'daki kullanıcıyla değil, rastgele bir UID ve root grubuyla (GID 0) çalıştırır. Bunu yerelde `--user` ile taklit edin:

```bash
podman run -d --name m03-v1-random --user 12345:0 -p 8081:8080 localhost/hello-web:v1
sleep 1
curl -s -w 'HTTP %{http_code}\n' http://127.0.0.1:8081/
curl -s http://127.0.0.1:8081/healthz
podman exec m03-v1-random id
podman exec m03-v1-random ls -ld /app/data
podman logs --tail 3 m03-v1-random
```

**Açıklama:**

- `--user 12345:0` container'ı UID 12345 ve GID 0 ile başlatır. 12345 image'da tanımlı olmayan bir kullanıcıdır. (OpenShift'teki UID'ler `1000680000` gibi çok daha büyüktür; rootless Podman'da yalnızca alt aralığınızdaki UID'ler kullanılabildiği için 65536'dan küçük bir sayı seçtik. Ders notu 5.8.)
- `curl -w 'HTTP %{http_code}\n'` yanıt gövdesinin ardından durum kodunu yazar.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
error: cannot write to /app/data: Permission denied
HTTP 500
ok
uid=12345(12345) gid=0(root) groups=0(root)
drwxr-xr-x. 2 root root 6 Dec  8 07:05 /app/data
10.0.0.10 - - [08/Dec/2026 07:11:06] cannot write visit counter: [Errno 13] Permission denied: '/app/data/visits.txt'
10.0.0.10 - - [08/Dec/2026 07:11:06] "GET / HTTP/1.1" 500 -
10.0.0.10 - - [08/Dec/2026 07:11:06] "GET /healthz HTTP/1.1" 200 -
```

Log satırlarının başındaki istemci adresi sizde farklı olacaktır: varsayılan rootless ağ kipinde (`pasta`) istek container'a ana makinenin ağ adresinden gelir (provada VM'in iç IP adresi). `id` çıktısındaki `12345(12345)`: Podman, image'da tanımlı olmayan bu UID için container başlarken `/etc/passwd`'e adı UID'nin kendisi olan bir satır ekler.

`/healthz` yanıtı yalnızca `ok`'tur (`ok (v2)` değil), çünkü `v1` image'ı LAB-03-04 Adım 7'deki değişiklikten önce oluşturuldu.

**Kök neden (tek cümle):** `/app/data` dizini `root:root` ve `755` (grup için yalnızca `r-x`); container UID 12345 ve root grubuyla çalıştığı için bu dizine yazamıyor. Uygulama ayakta (`/healthz` çalışıyor) ama işini yapamıyor. Ders notu bölüm 12'deki senaryonun aynısı.

> **Uyarı:** "Çözüm" olarak `chmod 777` veya container'ı root olarak çalıştırmaya zorlamak **yanlıştır** (M01, bölüm 5.4). Doğru çözüm image'ı düzeltmektir.

```bash
podman rm -f m03-v1-random
```

### Adım 3 — Rootless ve 1024 altı portlar

```bash
cat /proc/sys/net/ipv4/ip_unprivileged_port_start
podman run -d --name m03-port80 -p 80:8080 localhost/hello-web:v1
podman rm -f m03-port80 2>/dev/null
```

**Açıklama:** İlk komut, normal kullanıcıların dinleyebileceği en küçük port numarasını gösteren çekirdek ayarını okur. İkinci komut ana makinenin 80 portunu yayımlamaya çalışır. Üçüncüsü, oluşmuşsa container'ı siler.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; varsayılan rootless ağ):**

```text
1024
Error: pasta failed with exit code 1:
Listen failed for HOST TCP port */80: Permission denied
Couldn't listen on requested ports

m03-port80
```

**Yorum:** Rootless Podman sizin yetkilerinizle çalışır; siz 80'i dinleyemiyorsanız o da dinleyemez. Varsayılan rootless ağ kipinde yayımlanan portu `pasta` aracı kendisi açmaya çalışır; hata bu yüzden `pasta`'dan gelir. Container oluşturulmuş ama başlatılamamıştır; üçüncü komut onu siler (`m03-port80`). Container'ı kullanıcı tanımlı bir köprü ağına (`podman network create` ile oluşturulan ağ) bağlasaydınız portu `rootlessport` açardı ve hata şu olurdu (provada denendi): `Error: rootlessport cannot expose privileged port 80, you can add 'net.ipv4.ip_unprivileged_port_start=80' to /etc/sysctl.conf (currently 1024), or choose a larger port number (>= 1024): listen tcp :80: bind: permission denied`. Bu satır ayarı değiştirmeyi önerir. O ayar sistem genelinde bir güvenlik ayarıdır ve lablarda değiştirmiyoruz. Doğru yaklaşım yüksek port (`-p 8080:8080`) ve OpenShift'te `Route` (M06).

> **macOS / Windows:** İlk komutu `podman machine ssh cat /proc/sys/net/ipv4/ip_unprivileged_port_start` ile çalıştırın. Podman machine'de port yönlendirmesi sizin bilgisayarınızdaki bir süreç tarafından yapıldığı için `-p 80:8080` başarılı olabilir veya farklı bir hata verebilir (doğrulanmalı). Sonucu not edin; her durumda üçüncü komutla container'ı silin.

### Adım 4 — Düzeltilmiş `Containerfile`: çok aşamalı ve `USER` tanımlı

```bash
cd ~/m03/hello-web
cat > Containerfile.v3 <<'EOF'
# hello-web v3 - multi-stage, non-root, small runtime image

# Stage 1 (micro): the tiny runtime base; it has no package manager
FROM registry.access.redhat.com/ubi10/ubi-micro:10.3 AS micro

# Stage 2 (build): copy micro's root filesystem to /rootfs and use the dnf
# of the full UBI image to install python3 into it. micro's rpm database
# stays in /rootfs, so the final image keeps a complete package list.
FROM registry.access.redhat.com/ubi10/ubi:10.3 AS build
COPY --from=micro / /rootfs/
RUN dnf install -y --installroot=/rootfs --releasever=/ \
        --setopt=reposdir=/etc/yum.repos.d \
        --setopt=install_weak_deps=false --nodocs \
        python3 \
    && dnf --installroot=/rootfs clean all

# Stage 3 (runtime): the same micro image, overlaid with the prepared /rootfs
# (same image as "FROM micro"; the full name keeps the version tag visible)
FROM registry.access.redhat.com/ubi10/ubi-micro:10.3
COPY --from=build /rootfs/ /

WORKDIR /app
COPY app.py /app/app.py

# OpenShift runs the container with a random UID that belongs to group 0:
# give the root group the same rights as the owner on everything the app writes
RUN mkdir -p /app/data \
    && chgrp -R 0 /app \
    && chmod -R g=u /app

ENV GREETING="Merhaba" \
    APP_VERSION="v3"

EXPOSE 8080
USER 1001
CMD ["python3", "/app/app.py"]
EOF
```

**Açıklama (yeni olanlar):**

| Satır | Ne yapar |
|---|---|
| `FROM ...ubi-micro:10.3 AS micro` | Birinci aşamaya `micro` adını verir. Bu aşamada hiçbir komut yoktur; yalnızca `ubi-micro`'nun dosya sistemine bir sonraki aşamadan `--from=micro` ile ulaşmak için vardır. |
| `FROM ...ubi:10.3 AS build` | İkinci aşamaya `build` adını verir. Bu aşama yalnızca bir "atölye"dir; kendisi son image olmaz. Tam `ubi` image'ı seçilir, çünkü içinde `dnf` vardır. |
| `COPY --from=micro / /rootfs/` | `ubi-micro`'nun bütün dosya sistemini (RPM veritabanı dahil) build container'ında `/rootfs` dizinine kopyalar. |
| `dnf install --installroot=/rootfs ...` | Paketleri build container'ının kendisine değil, `/rootfs`'teki `ubi-micro` kopyasına kurar. `dnf` oradaki RPM veritabanını okur, `ubi-micro`'da zaten olan paketleri (ör. `bash`, `glibc`) tanır ve yalnızca eksikleri ekler. `--releasever=/` sürüm bilgisini build image'ının kendisinden alır; `--setopt=reposdir=/etc/yum.repos.d` build image'ındaki depo tanımlarını, yani UBI depolarını kullanır; `install_weak_deps=false` ve `--nodocs` isteğe bağlı paketleri ve belgeleri atlar. |
| `FROM registry.access.redhat.com/ubi10/ubi-micro:10.3` | Üçüncü (son) aşama yine en küçük UBI image'ından başlar. `dnf` ve diğer build araçları buraya **girmez**. |
| `COPY --from=build /rootfs/ /` | İkinci aşamada hazırlanan dosya sistemini (`ubi-micro` + Python ve bağımlılıkları) son image'ın köküne kopyalar. |
| `chgrp -R 0 /app && chmod -R g=u /app` | `/app` altındaki her şeyi root grubuna verir ve gruba sahiple aynı hakları tanır (`g=u`). Böylece hangi UID ile çalışırsa çalışsın, root grubunun üyesi olan süreç `/app/data`'ya yazabilir (ders notu 5.8). |
| `USER 1001` | Container varsayılan olarak UID 1001 ile çalışır. Image'ın `/etc/passwd` dosyasında bu kullanıcı yoktur; süreç root grubuyla (GID 0) çalışır. `USER` satırı `RUN`'lardan **sonra** gelir, çünkü `chgrp` root yetkisi ister. |
| `procps-ng` yok | `ps` ve `top` çalışma zamanında gerekmiyordu; hata ayıklama için gerektiğinde ayrı bir araç container'ı kullanılır. |

**Neden `ubi-micro`'nun kopyasına kuruyoruz?** RHEL tabanlı her image, içindeki paketlerin listesini bir RPM veritabanında tutar (`/usr/lib/sysimage/rpm/rpmdb.sqlite`). Paketleri boş bir dizine kurup sonucu `ubi-micro`'nun üstüne kopyalasaydınız, yeni veritabanı `ubi-micro`'nunkinin üzerine yazılırdı: `ubi-micro`'dan gelen paketler image'da dururken veritabanında görünmezdi ve güvenlik tarayıcıları (M33) bu paketlerdeki açıkları bulamazdı. `ubi-micro`'nun kopyasına kurunca veritabanı eksiksiz kalır. Paketlerin yalnızca UBI depolarından gelmesi de image'ı serbestçe dağıtılabilir tutar (ders notu 5.9).

Bu yöntem Red Hat'in RHEL 10 belgesindeki "Using the UBI micro images" anlatımını izler (Kaynaklar). Tek fark: Red Hat'in örneğinde son aşama `FROM micro` (birinci aşamanın adı) diye yazılır; biz aynı image'ı tam adıyla yazıyoruz, çünkü LAB-03-08'deki K5 kontrolü her `FROM` satırında sürüm tag'i arar. İkisi aynı image'dır.

> **Not:** Bu dosyanın referans kopyası kurs reposunda `applications/hello-web/Containerfile.v3` olarak durur ve bu bloktaki içerikle aynıdır. Dosyanızı bozduysanız karşılaştırın: `diff ~/m03/hello-web/Containerfile.v3 "$REPO/applications/hello-web/Containerfile.v3"` (`REPO`, repoyu klonladığınız dizindir; ör. `REPO=~/openshift`).

### Adım 5 — `v3`'ü oluşturun

```bash
podman build -f Containerfile.v3 -t localhost/hello-web:v3 .
```

**Açıklama:** `-f Containerfile.v3` varsayılan `Containerfile` yerine bu dosyayı kullanır. Bağlam yine bulunduğunuz dizindir (`.`).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; kısaltılmış):**

```text
[1/3] STEP 1/1: FROM registry.access.redhat.com/ubi10/ubi-micro:10.3 AS micro
--> a949e874e463
[2/3] STEP 1/3: FROM registry.access.redhat.com/ubi10/ubi:10.3 AS build
[2/3] STEP 2/3: COPY --from=micro / /rootfs/
--> 488aa77991e7
[2/3] STEP 3/3: RUN dnf install -y --installroot=/rootfs --releasever=/ ...
...
Installing:
 python3                    x86_64  3.12.16-3.el10_3                ubi-10-for-x86_64-baseos-rpms   34 k
Installing dependencies:
 alternatives               x86_64  1.30-2.el10                     ubi-10-for-x86_64-baseos-rpms   45 k
...
Transaction Summary
========================================================================================================
Install  27 Packages
...
Complete!
...
[3/3] STEP 1/10: FROM registry.access.redhat.com/ubi10/ubi-micro:10.3
[3/3] STEP 2/10: COPY --from=build /rootfs/ /
...
[3/3] STEP 10/10: CMD ["python3", "/app/app.py"]
[3/3] COMMIT localhost/hello-web:v3
Successfully tagged localhost/hello-web:v3
```

Çıktıdaki `[1/3]`, `[2/3]` ve `[3/3]` önekleri üç aşamayı gösterir. Kurulan 27 paketin arasında `bash` ve `glibc` **yoktur**: `ubi-micro`'da zaten kurulu oldukları için `dnf` onları yeniden kurmaz. Provada son image'ın RPM veritabanında 53 paket vardı: `ubi-micro`'nun 26 paketi (`bash`, `glibc`, `coreutils-single` dahil) ve yeni kurulan 27 paket. Veritabanını kendiniz saymak isterseniz (`ubi-micro`'da `rpm` komutu yoktur; image'ı ana makinede bağlayıp ana makinenin `rpm`'iyle okuruz):

```bash
podman unshare bash -c 'M=$(podman image mount localhost/hello-web:v3); rpm -qa --root "$M" | wc -l; podman image umount localhost/hello-web:v3'
```

**Açıklama:** `podman image mount` image'ın dosya sistemini ana makinede bir dizine bağlar ve yolunu yazar; rootless Podman'da bunu yalnızca `podman unshare` içinde yapabilirsiniz. `rpm -qa --root DİZİN` o dizindeki RPM veritabanının paket listesini verir. Son komut bağlamayı kaldırır. Beklenen: `53` (sürüme göre biraz değişebilir; `ubi-micro` tek başına `26`).

> **B planı — build `dnf` adımında hata verirse:** Bu çok aşamalı yöntem RHEL 10.3 GCP VM provasında (2026-12-08) sorunsuz çalıştı; başka bir ortamda `dnf` `--installroot` adımında hata alırsanız (ör. depo veya GPG anahtarı hatası), hata satırını not edip eğitmeninize iletin ve aşağıdaki tek aşamalı alternatifi kullanın. `WORKDIR` satırından önceki her şeyin (üç `FROM` aşaması) yerine şunu yazın; dosyanın geri kalanı (`WORKDIR`'den itibaren) aynı kalır:
>
> ```dockerfile
> FROM registry.access.redhat.com/ubi10/ubi-minimal:10.3
> RUN microdnf install -y --nodocs --setopt=install_weak_deps=0 python3 \
>     && microdnf clean all
> ```
>
> `ubi-minimal`'da `microdnf` son image'da kalır; boyut kazancı daha azdır ama `USER` ve root grubu düzeltmesi aynen geçerlidir.
>
> Dosyayı elle düzenlemek yerine repodaki hazır B planı dosyasıyla da build edebilirsiniz (`~/m03/hello-web` içindeyken; bağlam yine `.`, yani sizin `app.py`'niz; `REPO` değişkeni Adım 4 sonundaki nottaki gibi tanımlı olmalı, ör. `REPO=~/openshift`):
>
> ```bash
> podman build -f "$REPO/applications/hello-web/Containerfile.v3-minimal" -t localhost/hello-web:v3 .
> ```

### Adım 6 — `v3`'ü normal ve rastgele UID ile çalıştırın

```bash
podman rm -f m03-v1
podman run -d --name m03-v3 -p 8080:8080 localhost/hello-web:v3
podman run -d --name m03-v3-random --user 12345:0 -p 8081:8080 localhost/hello-web:v3
sleep 1
podman exec m03-v3 id
podman exec m03-v3-random id
curl -s http://127.0.0.1:8080/
curl -s -w 'HTTP %{http_code}\n' http://127.0.0.1:8081/
```

**Açıklama:** Önce `m03-v1`'i kaldırıp 8080'i boşaltırız, sonra `v3`'ten iki container başlatırız: biri image'ın kendi `USER`'ıyla (1001), diğeri OpenShift taklidiyle (`--user 12345:0`).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
uid=1001(ubuntu) gid=0(root) groups=0(root)
uid=12345(12345) gid=0(root) groups=0(root)
Merhaba
version: v3
host: 894d7c93cc71
uid: 1001 gid: 0
visits: 1
Merhaba
version: v3
host: 4731a7eb0556
uid: 12345 gid: 0
visits: 1
HTTP 200
```

**Doğrulama:** Her iki container'da `id` root olmayan bir UID gösteriyor; rastgele UID'li container `200` döndürüyor ve sayacı yazabiliyor. Parantez içindeki kullanıcı adı, Podman'ın image'da tanımlı olmayan UID için container başlarken `/etc/passwd`'e eklediği satırdan gelir (Adım 2). Ana makinede **aynı UID'ye sahip bir kullanıcı varsa** Podman onun adını kullanır: prova VM'inde UID 1001'e ait `ubuntu` adlı bir hesap olduğu için `1001(ubuntu)` göründü; böyle bir hesap yoksa `1001(1001)` görürsünüz. Ad önemsizdir; önemli olan UID'nin 1001, grubun 0 olmasıdır.

### Adım 7 — Boyut ve içerik karşılaştırması

```bash
podman images --format 'table {{.Repository}}:{{.Tag}}\t{{.Size}}' localhost/hello-web
podman image inspect --format '{{.RepoTags}} user={{.Config.User}}' localhost/hello-web:v1 localhost/hello-web:v3
podman run --rm localhost/hello-web:v1 bash -c 'command -v dnf; command -v ps'
podman run --rm localhost/hello-web:v3 bash -c 'command -v dnf || echo "dnf yok"; command -v ps || echo "ps yok"'
podman history --format '{{.Size}}\t{{.CreatedBy}}' localhost/hello-web:v3 | head -n 12
```

**Açıklama:** İlk komut `hello-web` deposundaki image'ların boyutlarını tablo halinde gösterir. İkincisi `v1` ve `v3`'ün tanımlı kullanıcısını karşılaştırır. Üçüncü ve dördüncü komutlar iki image'da paket yöneticisi ve `ps` olup olmadığını kontrol eder. Sonuncusu `v3`'ün katmanlarını gösterir: birinci aşamanın `dnf install` satırı burada **yoktur**.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; `history` kısaltılmış):**

```text
REPOSITORY:TAG          SIZE
localhost/hello-web:v3  123 MB
localhost/hello-web:v2  241 MB
localhost/hello-web:v1  241 MB
[localhost/hello-web:v1] user=
[localhost/hello-web:v3] user=1001
/usr/bin/dnf
/usr/bin/ps
dnf yok
ps yok
0B	/bin/sh -c #(nop) CMD ["python3", "/app/ap...
0B	/bin/sh -c #(nop) USER 1001
0B	/bin/sh -c #(nop) EXPOSE 8080
0B	/bin/sh -c #(nop) ENV GREETING="Merhaba"  ...
5.12kB	/bin/sh -c mkdir -p /app/data     && chgrp...
4.61kB	/bin/sh -c #(nop) COPY file:08d7c8f4c81f8e...
0B	/bin/sh -c #(nop) WORKDIR /app
98.4MB	/bin/sh -c #(nop) COPY dir:28fc3a7593982cd...
24.3MB	/bin/sh -c #(nop) LABEL "org.opencontainer...
...
```

Beklenen: `v3`, `v1`'in yaklaşık yarısı (`ubi-micro` ~24 MB + Python ve bağımlılıkları ~98 MB), `user=1001` ve içinde `dnf` ile `ps` yok. `98.4MB`'lık `COPY dir:` satırı, ikinci aşamada hazırlanan `/rootfs`'in son image'a kopyalandığı katmandır. (B planındaki `ubi-minimal` tabanlı image provada 154 MB çıktı.)

**Ne kazandınız?**

| | `v1` | `v3` |
|---|---|---|
| Container içinde kullanıcı | root | 1001 (veya OpenShift'in verdiği rastgele UID) |
| Rastgele UID ile çalışır mı? | Hayır (500) | Evet |
| Paket yöneticisi | Var (`dnf`) | Yok |
| Hata ayıklama araçları | `ps`, `top` | Yok |
| Boyut | Büyük | Küçük |

## Doğrulama

```bash
podman exec m03-v3 id -u
podman exec m03-v3-random id -u
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8081/
podman image inspect --format '{{.Size}}' localhost/hello-web:v1
podman image inspect --format '{{.Size}}' localhost/hello-web:v3
```

| Kontrol | Beklenen |
|---|---|
| `m03-v3` UID | `1001` (root değil) |
| `m03-v3-random` UID | `12345` |
| Rastgele UID ile `curl` | `200` |
| Boyut (bayt) | `v3` değeri `v1` değerinden küçük |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `--user 1000680000` ile container başlamıyor: `Error: OCI runtime error: crun: setresuid to `1000680000`: Invalid argument` | UID, rootless kullanıcı namespace'indeki aralığın dışında | 65536'dan küçük bir UID kullanın (ör. `12345`) |
| `v3` build'inde `dnf` `--installroot` adımı hata veriyor | Depo/GPG ayarı (RHEL 10.3 GCP VM'de sorunsuz çalıştı; başka ortamlarda farklı olabilir) | Adım 5'teki B planı; hata metnini eğitmeninize iletin |
| `v3` başlıyor ama `python3: not found` / `Exited (127)` | `build` aşaması Python'u `/rootfs`'e kurmadı veya `COPY --from` yolu yanlış | Build çıktısında `Installed:` listesinde `python3` var mı; `COPY --from=micro / /rootfs/` ve `COPY --from=build /rootfs/ /` satırları |
| `v3` rastgele UID ile hâlâ `500` | `chgrp`/`chmod g=u` satırı eksik veya `USER`'dan sonra yazıldı | `RUN mkdir ... chgrp ... chmod` satırı `USER`'dan **önce** olmalı |
| `chgrp: changing group of '/app': Operation not permitted` (build) | `USER 1001` satırı `RUN`'dan önce yazıldı | `USER`'ı sona taşıyın |
| `pasta failed with exit code 1: Listen failed for HOST TCP port */80: Permission denied` (köprü ağında: `rootlessport cannot expose privileged port 80`) | Rootless'ta 1024 altı port | Yüksek port kullanın; beklenen davranış |
| `podman unshare` → `cannot be used remotely` benzeri hata | macOS/Windows'ta uzak bağlantı | `podman machine ssh` ile VM içinde çalıştırın |
| `pasta failed ... Listen failed for HOST TCP port */8080: Address already in use` | `m03-v1` hâlâ çalışıyor |
| `curl http://localhost:8080/` boş yanıt (`curl` çıkış kodu `56`) | `localhost` önce IPv6 `::1`'e çözülüyor; `hello-web` yalnızca IPv4 dinliyor | `http://127.0.0.1:8080/` (LAB-03-03 Adım 2'deki not) | `podman rm -f m03-v1` |

## Temizlik

```bash
podman rm -f m03-v1 m03-v1-random m03-v3 m03-v3-random m03-port80 2>/dev/null
podman ps -a --filter name=m03-
```

Beklenen: Yalnızca başlık satırı.

Challenge 3'ü yaptıysanız `v3.1` image'ını da silin (`--ignore`: image yoksa hata vermez):

```bash
podman rmi --ignore localhost/hello-web:v3.1
```

**Saklananlar:** `~/m03/hello-web/Containerfile.v3` ve `localhost/hello-web:v3` mini projenin ve LAB-03-08'in başlangıç noktasıdır. Build sırasında oluşan ara image'lar (`build` aşaması) `podman images` listesinde `<none>` olarak görünebilir (provada 327 MB'lık bir `<none>` image kaldı); yer açmak için:

```bash
podman image prune
```

**Açıklama:** Adı ve tag'i olmayan (`<none>`) image'ları siler; adlı image'lara dokunmaz.

> **Uyarı (yıkıcı işlem):** `podman image prune -a` (`-a` ile) hiçbir container'ın kullanmadığı **bütün** image'ları siler; UBI taban image'ları ve `hello-web` sürümleri de gider. Burada `-a` kullanmayın.

## Challenge

1. `v3`'ü `--read-only` seçeneğiyle (container'ın kök dosya sistemi salt okunur) çalıştırın. Ana sayfa çalışıyor mu? Çalışmıyorsa, image'ı değiştirmeden yalnızca `podman run` seçenekleriyle düzeltin.
2. `v3` image'ında hata ayıklamanız gerekiyor ama içinde `ps` yok. Image'ı değiştirmeden, çalışan `m03-v3` container'ının süreçlerini nasıl görürsünüz? İki yol bulun.
3. `Containerfile.v3`'e `LABEL` ile image'ın hangi kullanıcıyla çalıştığını ve OpenShift'in rastgele UID'sini desteklediğini belgeleyen bir açıklama ekleyin; `v3.1` olarak build edin.

**İpucu 1:** Uygulama nereye yazıyor? Bir volume'u veya `--tmpfs` seçeneğini o dizine bağlayın.
**İpucu 2:** `podman top` (ana makine tarafından görür); ya da `/proc` dizini (LAB-03-01 Adım 3).
**İpucu 3:** LAB-03-04 Challenge 2.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1 ~4 dk, Adım 2 ~4 dk (sorunu birlikte teşhis edin), Adım 3 ~2 dk, Adım 4–5 ~8 dk (build beklemesinde `Containerfile.v3`'ü satır satır anlatın), Adım 6–7 ~5 dk.
- **Atlanamaz:** Bütün lab. Adım 2 ile ders notu bölüm 12'yi (gerçek hayat senaryosu) birbirine bağlayın.
- **Demo:** Bu labdan önce plan dosyasındaki ikinci demoyu yapın: `podman run --user 12345:0` ile root varsayan bir image'ın nasıl bozulduğu. Öğrenciler Adım 2'de bunu kendileri tekrarlar.
- **Vurgu:** "Rootless" ile "`USER`" iki ayrı katmandır (ders notu 5.8 tablosu); `chgrp 0` + `chmod g=u` kalıbı; `USER` satırının `RUN`'lardan sonra gelmesi; `chmod 777` ve `anyuid` yanlış çözümlerdir.
- **Takılma noktaları:** OpenShift'teki gibi büyük UID ile `--user` deneyip container'ın başlamaması (aralık açıklaması); `USER`'ı başa yazıp `chgrp` hatası; çok aşamalı build'de `COPY --from` adını yanlış yazma; Adım 2 örnek çıktısındaki `/healthz` değeri (v1'de `ok`).
- **Adım 5 provası:** `--installroot` yöntemi RHEL 10.3 GCP VM'de (2026-12-08) çalıştı; B planı (`Containerfile.v3-minimal`) da build edilip rastgele UID ile `200` verdi. Ders öncesi yine kendi makinenizde build edin; başarısızsa sınıfa doğrudan B planını verin.
- **Sınıf sorusu:** "Rootless Podman zaten güvenliyse neden `USER` gerekli?" ve "`ubi-micro`'da `ps` yokken bir sorunu nasıl teşhis edersiniz?" (Challenge 2.)
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3 GCP PAYG VM, rootless (prova); sahibin çalıştırması bekleniyor |
| Ürün sürümleri | `podman-6.1.4-1.el10_3`; `ubi10/ubi:10.3`, `ubi10/ubi-micro:10.3`; `python3-3.12.16-3.el10_3` |
| Kanıt | `evidence/LAB-03-06.md` (VM provası) |
| Açık engeller | Üç aşamalı `--installroot` build'i, RPM veritabanının `ubi-micro` paketlerini içermesi (53 paket), `v3` boyutu (123 MB), aralık dışı `--user` hatası, 1024 altı port hata metinleri, log istemci adresi ve challenge provada doğrulandı; Adım 2'de `--tail 3` düzeltildi; `curl` adresi `127.0.0.1`. Podman machine'de 1024 altı port davranışı ve `podman unshare`'in uzak kullanımdaki hata metni — doğrulanmalı |

## Kaynaklar

- RHEL 10, "Adding software to a UBI container" — "Using the UBI micro images" (`ubi-micro`'nun kök dosya sistemine `dnf --installroot` ile yazılım ekleme): <https://docs.redhat.com/en/documentation/Red_Hat_Enterprise_Linux/10/html/building_running_and_managing_containers/adding-software-to-a-ubi-container> (2026-12-07; sayfa otomatik erişime kapalı, yöntem teknik inceleme notundan alındı; sayfadan doğrulanmalı)
- Podman `--network` seçeneği belgesi (`pasta` varsayılan rootless ağ; yayımlanan portları `pasta` açar ve kaynak adresi korur; köprü ağlarında `rootlessport`): <https://github.com/containers/podman/blob/main/docs/source/markdown/options/network.md> (2026-12-07)
- OpenShift Container Platform 4.22, "Creating images" — "Supporting arbitrary user ids": <https://docs.redhat.com/en/documentation/openshift_container_platform/4.22/html/images/creating-images> (2026-12-07; sayfa yolu doğrulanmalı)
- Red Hat bilgi bankası, "Rootless podman is unable to use host ports less than 1024": <https://access.redhat.com/solutions/7044059> (2026-12-07; başlık arama sonucundan)
- `podman-unshare(1)`, `podman-run(1)` (`--user`, `--read-only`, `--tmpfs`), `podman-build(1)` (`-f`, çok aşamalı build): <https://docs.podman.io/en/latest/Commands.html> (2026-12-07)
- Podman, "rootless" belgesi (`podman-rootless(7)`): <https://docs.podman.io/en/latest/markdown/podman-rootless.7.html> (2026-12-07; yolu doğrulanmalı)
