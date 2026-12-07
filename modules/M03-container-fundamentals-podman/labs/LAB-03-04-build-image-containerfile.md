# LAB-03-04 — `Containerfile` ile Image Oluşturma

Bu labda küçük bir Python web uygulaması olan `hello-web` için ilk `Containerfile`'ınızı yazar, `podman build` ile image oluşturur, image'dan container başlatıp test eder, uygulamayı değiştirip ikinci sürümü oluştururken katman önbelleğinin nasıl çalıştığını gözlemlersiniz.

| | |
|---|---|
| **Modül** | M03 — Container Temelleri: Podman |
| **Seviye** | Seviye 0 |
| **Süre** | ~40 dk |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol: GCP VM) · kendi Linux bilgisayarınız · macOS / Windows'ta Podman machine |
| **Gerekli yetki** | Normal kullanıcı (rootless Podman) |
| **Öğrenci başına ortam** | Kendi Podman'ı; build sırasında internet erişimi (UBI paket deposu) |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- `FROM`, `RUN`, `WORKDIR`, `COPY`, `ENV`, `EXPOSE`, `CMD` yönergeleriyle bir `Containerfile` **yazabileceksiniz**.
- `podman build -t` ile image **oluşturabilecek** ve build çıktısındaki adımları **yorumlayabileceksiniz**.
- Kendi image'ınızdan container **çalıştırabilecek**, varsayılan ortam değişkenini ve komutu çalışırken **ezebileceksiniz**.
- Yönerge sırasının katman önbelleğini nasıl etkilediğini **açıklayabileceksiniz**.
- Build bağlamını ve `.containerignore`'un amacını **açıklayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** 33 dk · **Temizlik:** 4 dk + challenge (isteğe bağlı) 10 dk
- **Uzun bekleme:** İlk build UBI paket deposundan paket indirir (Adım 4); bağlantınıza göre 1–3 dakika sürebilir.
- Bu lab **atlanamaz**: LAB-03-05, LAB-03-06 ve LAB-03-08 burada oluşturduğunuz dosyaları ve image'ları kullanır.
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-03-01`…`LAB-03-03` tamamlandı.
- [ ] M03 ders notunun 5.7 bölümünü okudunuz.
- [ ] Ön kontrol:

```bash
podman info --format 'rootless={{.Host.Security.Rootless}} os={{.Host.OS}}'
podman image exists registry.access.redhat.com/ubi10/ubi:10.3 && echo "ubi10/ubi:10.3 yerelde"
curl -sI https://cdn-ubi.redhat.com | head -n 1
podman ps --format '{{.Ports}}' | grep -E ':(8080|8081)->' || echo "portlar bos"
```

**Açıklama:** `podman image exists` image yerelde varsa başarıyla (çıkış kodu 0) biter ve hiçbir şey yazmaz; `&&` ile mesaj yazdırırız. Üçüncü komut, build sırasında paketlerin indirileceği UBI paket sunucusuna erişebildiğinizi kontrol eder.

Beklenen: `rootless=true os=linux`; `ubi10/ubi:10.3 yerelde`; `HTTP/` ile başlayan bir satır; `portlar bos`. Image yerelde yoksa build sırasında indirilir; sorun değildir.

> **macOS / Windows:** Önce `podman machine start`. Windows'ta dosyaları oluşturan `cat <<'EOF'` blokları Git Bash'te çalışır; PowerShell kullanıyorsanız dosyaları VS Code ile oluşturup içerikleri buradan kopyalayın (ders notu 3.3).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 (GCP PAYG VM), rootless | DOCUMENTED | Build içindeki `dnf`'in yalnızca UBI depolarını kullanması bekleniyor (RHUI makinesinde doğrulanmalı) |
| RHEL 10 (abonelikli, yerel VM) | DOCUMENTED | Abonelikli makinede build container'ına makinenin RHEL depoları da açılabilir; `dnf` çıktısında farklı depo adları görebilirsiniz |
| Diğer Linux | DOCUMENTED (beklenen uyum) | — |
| macOS (Apple Silicon) Podman machine | DOCUMENTED | Image `arm64` olarak oluşur |
| Windows 11 Podman machine | DOCUMENTED (koşullu) | Git Bash ile doğrulanmalı; dosyalarda satır sonu LF olmalı |

## Senaryo

Ekip, `hello-web` adında küçük bir web servisi yazdı. Servis:

- 8080 portunu dinler,
- `/` adresinde `GREETING` ortam değişkenindeki karşılama metnini, sürümü, container adını, çalıştığı kullanıcı kimliğini ve bir ziyaret sayacını döndürür,
- ziyaret sayacını `/app/data/visits.txt` dosyasında tutar,
- `/healthz` adresinde `ok` döndürür (M04'te sağlık kontrolü için kullanılacak),
- `SIGTERM` aldığında düzgün kapanır.

Sizden bu servisi bir image olarak paketlemeniz isteniyor. Bu image modülün geri kalanında ve Seviye 0 bitirme projesinde (CAP-00) büyüyerek kullanılacak.

> **Not:** Bu uygulamanın referans kopyası kurs reposunda `applications/hello-web/` altındadır (`app.py`, `Containerfile`, `.containerignore` ve sonraki lablardaki sürümler). Bu labdaki dosya içerikleri esastır; dosyaları kendiniz yazın, referans kopyayı yalnızca karşılaştırma ve kurtarma için kullanın. Bir dosyanız bozulursa farkı şöyle görebilirsiniz: `REPO=~/openshift` (repoyu klonladığınız dizin) ve ardından `diff ~/m03/hello-web/app.py "$REPO/applications/hello-web/app.py"`. İkisi arasında beklenmedik bir fark görürseniz eğitmeninize bildirin.

```mermaid
flowchart LR
    subgraph CTX["Build bağlamı: ~/m03/hello-web"]
        A[app.py]
        CF[Containerfile]
        CI[.containerignore]
    end
    CTX -- "podman build -t localhost/hello-web:v1 ." --> IMG["localhost/hello-web:v1"]
    BASE["ubi10/ubi:10.3"] -- "FROM" --> IMG
    IMG -- "podman run -p 8080:8080" --> C["m03-hello-web"]
    U["curl localhost:8080"] --> C
```

Oluşturulacaklar: `~/m03/hello-web/` dizini (`app.py`, `Containerfile`, `.containerignore`); `localhost/hello-web:v1` ve `localhost/hello-web:v2` image'ları; `m03-hello-web`, `m03-hello-web-tr` container'ları. Temizlikte container'lar silinir; **dizin ve image'lar sonraki lablar için saklanır**.

## Adımlar

### Adım 1 — Build bağlamını hazırlayın ve uygulamayı yazın

```bash
mkdir -p ~/m03/hello-web
cd ~/m03/hello-web
cat > app.py <<'EOF'
#!/usr/bin/env python3
"""hello-web: a tiny HTTP app for the M03/M04 labs (Python standard library only)."""
import os
import signal
import socket
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

PORT = int(os.environ.get("PORT", "8080"))
GREETING = os.environ.get("GREETING", "Merhaba")
APP_VERSION = os.environ.get("APP_VERSION", "dev")
DATA_DIR = Path(os.environ.get("DATA_DIR", "/app/data"))


def next_visit():
    """Increase the visit counter stored in DATA_DIR and return it."""
    counter = DATA_DIR / "visits.txt"
    count = int(counter.read_text()) + 1 if counter.exists() else 1
    counter.write_text(str(count))
    return count


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/healthz":
            self.reply(200, "ok\n")
        elif self.path == "/":
            try:
                visits = next_visit()
            except OSError as err:
                # Typical cause: the process user cannot write to DATA_DIR.
                self.log_message("cannot write visit counter: %s", err)
                self.reply(500, f"error: cannot write to {DATA_DIR}: {err.strerror}\n")
                return
            self.reply(200, (
                f"{GREETING}\n"
                f"version: {APP_VERSION}\n"
                f"host: {socket.gethostname()}\n"
                f"uid: {os.getuid()} gid: {os.getgid()}\n"
                f"visits: {visits}\n"
            ))
        else:
            self.reply(404, "not found\n")

    def reply(self, status, body):
        data = body.encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


def stop(signum, frame):
    # A process running as PID 1 ignores SIGTERM unless it installs a handler.
    print("received SIGTERM, shutting down", flush=True)
    sys.exit(0)


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, stop)
    print(f"hello-web {APP_VERSION} listening on 0.0.0.0:{PORT}", flush=True)
    HTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
EOF
ls -l
```

**Açıklama:** `cat > app.py <<'EOF' ... EOF` iki `EOF` arasındaki her satırı `app.py` dosyasına yazar (LAB-03-03). Python bilmeniz gerekmez; bilmeniz gerekenler:

| Satır | Anlamı |
|---|---|
| `os.environ.get("GREETING", "Merhaba")` | Ayarları **ortam değişkenlerinden** okur; tanımlı değilse varsayılanı kullanır. Böylece image değişmeden ayar değişir. |
| `DATA_DIR / "visits.txt"` | Uygulama çalışırken `/app/data` dizinine **yazar**. LAB-03-06'da bu satır önem kazanacak. |
| `except OSError` | Dosyaya yazamazsa çökmek yerine 500 hata kodu ve açıklayıcı bir mesaj döndürür. |
| `signal.signal(signal.SIGTERM, stop)` | `SIGTERM` gelince düzgün kapanır (ders notu 5.5, PID 1 notu). |
| `("0.0.0.0", PORT)` | Bütün arayüzlerde dinler. `127.0.0.1` olsaydı container'ın içinden başka yere erişilemezdi; container'larda sık bir hatadır. |
| `print(..., flush=True)` | Çıktıyı beklemeden yazar; `podman logs`'ta hemen görünür. |

### Adım 2 — İlk `Containerfile`

```bash
cat > Containerfile <<'EOF'
# hello-web v1 - a first, intentionally simple image
FROM registry.access.redhat.com/ubi10/ubi:10.3

# Debug tools; LAB-03-06 asks whether we really need them
RUN dnf install -y procps-ng && dnf clean all

WORKDIR /app
COPY app.py /app/app.py
RUN mkdir -p /app/data

ENV GREETING="Merhaba" \
    APP_VERSION="v1"

EXPOSE 8080
CMD ["python3", "/app/app.py"]
EOF
```

**Açıklama (satır satır):**

| Satır | Ne yapar |
|---|---|
| `#` ile başlayan satırlar | Açıklama; build'i etkilemez |
| `FROM registry.access.redhat.com/ubi10/ubi:10.3` | Taban image. Tam ad ve sabit tag (ders notu 5.4, 5.9). Bu image'da Python 3.12 zaten kuruludur (LAB-03-02 Adım 3). |
| `RUN dnf install -y procps-ng && dnf clean all` | Build sırasında `ps` ve `top` komutlarını sağlayan paketi kurar; aynı satırda `dnf`'in önbelleğini siler ki image'da yer kaplamasın. Paket UBI deposundan gelir. |
| `WORKDIR /app` | Çalışma dizinini `/app` yapar (yoksa oluşturur). |
| `COPY app.py /app/app.py` | Build bağlamındaki `app.py`'yi image'a kopyalar. |
| `RUN mkdir -p /app/data` | Ziyaret sayacının yazılacağı dizini oluşturur. Root olarak oluşturulur; sahibi root'tur. |
| `ENV GREETING=... APP_VERSION=...` | Varsayılan ortam değişkenleri. `\` ile iki satıra bölündü. |
| `EXPOSE 8080` | Uygulamanın 8080'i dinlediğini **belgeler**; yayımlamaz. |
| `CMD ["python3", "/app/app.py"]` | Container başlayınca çalışacak varsayılan komut; JSON biçiminde (exec form), böylece Python PID 1 olur ve `SIGTERM`'i alır. |

> **Not:** Bu `Containerfile` bilerek "ilk deneme" kalitesindedir: `USER` yok (container root olarak çalışır), büyük taban image, gereksiz bir paket. LAB-03-06'da bunları düzelteceksiniz.

### Adım 3 — `.containerignore`

```bash
cat > .containerignore <<'EOF'
# Keep these out of the build context
.git
*.log
*.tar
notlar*.txt
gizli*
EOF
echo "Bu dosya image'a girmemeli" > gizli-not.txt
ls -la
```

**Açıklama:** `.containerignore`, build bağlamından **hariç tutulacak** dosyaların kalıplarını listeler (biçimi `.gitignore`'a benzer). `podman build` bağlam dizinindeki dosyaları build'e gönderir; hariç tutulan dosyalar `COPY` ile de image'a giremez. Deneme için `gizli-not.txt` adında bir dosya oluşturduk; Adım 6'da image'da olmadığını doğrulayacaksınız.

### Adım 4 — Image'ı oluşturun

```bash
podman build -t localhost/hello-web:v1 .
```

**Açıklama:**

- `podman build` bulunduğunuz dizindeki `Containerfile`'ı okur (`-f YOL` ile başka bir dosya verilebilir).
- `-t localhost/hello-web:v1` image'a ad ve tag verir. `localhost/` öneki "yerelde oluşturuldu" demektir.
- Sondaki `.` **build bağlamıdır**: bulunduğunuz dizin. Bu noktayı unutmak en sık yapılan hatadır.

**Örnek çıktı (kısaltılmış):**

```text
STEP 1/8: FROM registry.access.redhat.com/ubi10/ubi:10.3
STEP 2/8: RUN dnf install -y procps-ng && dnf clean all
Red Hat Universal Base Image 10 (RPMs) - BaseOS      1.2 MB/s | 450 kB     00:00
...
Installed:
  procps-ng-4.0.x-x.el10.x86_64
Complete!
...
--> 3a4b5c6d7e8f
STEP 3/8: WORKDIR /app
--> 4b5c6d7e8f9a
STEP 4/8: COPY app.py /app/app.py
--> 5c6d7e8f9a0b
STEP 5/8: RUN mkdir -p /app/data
--> 6d7e8f9a0b1c
STEP 6/8: ENV GREETING="Merhaba"     APP_VERSION="v1"
--> 7e8f9a0b1c2d
STEP 7/8: EXPOSE 8080
--> 8f9a0b1c2d3e
STEP 8/8: CMD ["python3", "/app/app.py"]
COMMIT localhost/hello-web:v1
--> 9e8d7c6b5a4f
Successfully tagged localhost/hello-web:v1
9e8d7c6b5a4f...
```

Her yönerge bir `STEP`'tir; açıklama satırları sayılmaz. Her adımın sonundaki `--> KİMLİK` o adımdan sonra oluşan ara image'dır; önbellek bu ara image'larla çalışır. Paket deposu satırları ortamınıza göre değişir.

**Doğrulama:**

```bash
podman images localhost/hello-web
podman history localhost/hello-web:v1
```

Beklenen: `localhost/hello-web` deposunda `v1` tag'i; `history` çıktısında sizin yönergeleriniz en üstte (`CMD`, `EXPOSE`, `ENV`, `RUN mkdir`, `COPY`, `WORKDIR`, `RUN dnf`), altında taban image'ın satırları.

Taban katmanın **paylaşıldığını** da görün (LAB-03-02 Adım 6):

```bash
podman image inspect --format '{{index .RootFS.Layers 0}}' registry.access.redhat.com/ubi10/ubi:10.3
podman image inspect --format '{{index .RootFS.Layers 0}}' localhost/hello-web:v1
```

Beklenen: İki satır **aynı**. Image'ınız `ubi10/ubi:10.3`'ün katmanını kopyalamadı; üzerine kendi katmanlarını ekledi.

### Adım 5 — Image'dan container çalıştırın

```bash
podman run -d --name m03-hello-web -p 8080:8080 localhost/hello-web:v1
sleep 1
curl -s http://localhost:8080/
curl -s http://localhost:8080/
curl -s http://localhost:8080/healthz
podman logs m03-hello-web
```

**Açıklama:** Kendi image'ınızı, LAB-03-01'deki image'larla tamamen aynı şekilde çalıştırırsınız. Ana sayfayı iki kez isteyip sayacın arttığını görürüz.

**Örnek çıktı:**

```text
Merhaba
version: v1
host: 1c2d3e4f5a6b
uid: 0 gid: 0
visits: 1
Merhaba
version: v1
host: 1c2d3e4f5a6b
uid: 0 gid: 0
visits: 2
ok
hello-web v1 listening on 0.0.0.0:8080
10.88.0.1 - - [07/Dec/2026 10:40:01] "GET / HTTP/1.1" 200 -
10.88.0.1 - - [07/Dec/2026 10:40:01] "GET / HTTP/1.1" 200 -
10.88.0.1 - - [07/Dec/2026 10:40:02] "GET /healthz HTTP/1.1" 200 -
```

Log satırlarının başındaki istemci adresi sizde farklı olacaktır: varsayılan rootless ağ kipinde (`pasta`) istemcinin gerçek kaynak adresi container'a iletilir.

`uid: 0` dikkatinizi çeksin: uygulama container içinde **root** olarak çalışıyor, çünkü `Containerfile`'da `USER` yok. LAB-03-06'nın konusu.

**Ortam değişkenini ezin:** Aynı image'ı başka bir karşılama metniyle, başka portta çalıştırın:

```bash
podman run -d --name m03-hello-web-tr -p 8081:8080 -e GREETING="Hos geldiniz, OpenShift ogrencisi" localhost/hello-web:v1
sleep 1
curl -s http://localhost:8081/ | head -n 1
```

Beklenen: `Hos geldiniz, OpenShift ogrencisi`. `ENV` image'daki varsayılandır; `-e` onu ezer.

**Komutu ezin:**

```bash
podman run --rm localhost/hello-web:v1 python3 --version
podman run --rm localhost/hello-web:v1 ps -ef
```

**Açıklama:** `podman run IMAGE KOMUT` yazdığınızda `CMD` tamamen yerine geçer: uygulama başlamaz, verdiğiniz komut çalışır ve container biter (ders notu 5.7). İkinci komut, `procps-ng` paketiyle gelen `ps`'i kullanır; container'da yalnızca `ps`'in kendisinin PID 1 olduğunu görürsünüz.

**Örnek çıktı:**

```text
Python 3.12.x
UID          PID    PPID  C STIME TTY          TIME CMD
root           1       0  0 10:42 ?        00:00:00 ps -ef
```

### Adım 6 — Build bağlamı kontrolü ve düzgün kapanma

```bash
podman exec m03-hello-web ls -la /app
time podman stop m03-hello-web
podman logs --tail 1 m03-hello-web
podman ps -a --filter name=m03-hello-web --format '{{.Names}} {{.Status}}'
```

**Açıklama:**

- `ls -la /app` image'daki `/app` dizinini gösterir. `gizli-not.txt` **yoktur**: hem `COPY` yalnızca `app.py`'yi kopyaladı hem de `.containerignore` dosyayı bağlamdan çıkardı. `data` dizininin sahibi `root`'tur.
- `time podman stop` bu kez hızlı biter. LAB-03-01 Adım 7a'daki 10 saniyelik bekleme yoktur, çünkü `hello-web` `SIGTERM`'i yakalayıp kapanır.
- `podman logs --tail 1` kapanma mesajını gösterir; `Exited (0)` düzgün kapanma demektir.

**Örnek çıktı:**

```text
total 8
drwxr-xr-x. 1 root root   30 Dec  7 10:39 .
dr-xr-xr-x. 1 root root   12 Dec  7 10:40 ..
-rw-r--r--. 1 root root 2190 Dec  7 10:35 app.py
drwxr-xr-x. 1 root root   22 Dec  7 10:40 data
m03-hello-web

real    0m0.4s
...
received SIGTERM, shutting down
m03-hello-web Exited (0) 1 second ago
```

### Adım 7 — İkinci sürüm ve katman önbelleği

Uygulamada küçük bir değişiklik yapın ve sürüm numarasını artırın:

```bash
sed -i.bak 's|self.reply(200, "ok\\n")|self.reply(200, "ok (" + APP_VERSION + ")\\n")|' app.py
sed -i.bak 's|APP_VERSION="v1"|APP_VERSION="v2"|' Containerfile
rm -f app.py.bak Containerfile.bak
grep -n 'ok (' app.py
grep -n 'APP_VERSION=' Containerfile
```

**Açıklama:** `sed -i` dosyayı yerinde düzenler (M01). `-i.bak` biçimi hem Linux'taki GNU `sed` hem macOS'taki BSD `sed` ile çalışır; yedek dosyayı hemen sileriz. Birinci komut `/healthz` yanıtına sürüm bilgisini ekler, ikincisi `Containerfile`'daki sürümü `v2` yapar. `\\n` sed içinde `\n` karakter dizisini olduğu gibi eşleştirmek içindir.

**Örnek çıktı:**

```text
27:            self.reply(200, "ok (" + APP_VERSION + ")\n")
12:    APP_VERSION="v2"
```

Satır numaraları sizde farklı olabilir; önemli olan iki değişikliğin de yapılmış olması. `grep` hiçbir şey yazmıyorsa `sed` kalıbı eşleşmemiştir; dosyayı bir editörle elle düzenleyin.

Şimdi ikinci sürümü oluşturun ve süreyi ölçün:

```bash
time podman build -t localhost/hello-web:v2 .
```

**Örnek çıktı (kısaltılmış):**

```text
STEP 1/8: FROM registry.access.redhat.com/ubi10/ubi:10.3
STEP 2/8: RUN dnf install -y procps-ng && dnf clean all
--> Using cache 3a4b5c6d7e8f...
--> 3a4b5c6d7e8f
STEP 3/8: WORKDIR /app
--> Using cache 4b5c6d7e8f9a...
--> 4b5c6d7e8f9a
STEP 4/8: COPY app.py /app/app.py
--> a1b2c3d4e5f6
STEP 5/8: RUN mkdir -p /app/data
--> b2c3d4e5f6a7
...
Successfully tagged localhost/hello-web:v2

real    0m3.1s
```

**Yorum:** `RUN dnf install` ve `WORKDIR` adımlarında **`Using cache`** yazıyor: bu adımlar ve öncekiler değişmediği için katmanları yeniden kullanıldı; paket indirilmedi. `COPY app.py` adımında `app.py` değiştiği için önbellek bozuldu ve o adımdan **sonraki her adım** yeniden çalıştı. Süre ilk build'e göre belirgin biçimde kısa.

**Doğrulama:**

```bash
podman images localhost/hello-web
podman run -d --name m03-hello-web-v2 -p 8080:8080 localhost/hello-web:v2
sleep 1
curl -s http://localhost:8080/healthz
podman rm -f m03-hello-web-v2
```

Beklenen: `v1` ve `v2` iki ayrı IMAGE ID; `curl` çıktısı `ok (v2)`.

> **İpucu:** Önbelleği bilerek kullanmamak için (ör. paket deposundaki güncellemeleri almak istediğinizde) `podman build --no-cache` kullanılır.

## Doğrulama

```bash
podman images --format '{{.Repository}}:{{.Tag}}' | grep 'localhost/hello-web'
podman run --rm -d --name m03-check -p 8080:8080 localhost/hello-web:v2
sleep 1
curl -s http://localhost:8080/ | head -n 2
curl -s http://localhost:8080/healthz
podman stop m03-check
```

**Açıklama:** `--rm` ile başlatılan doğrulama container'ı `podman stop` ile durunca kendiliğinden silinir.

| Kontrol | Beklenen |
|---|---|
| Image listesi | `localhost/hello-web:v1` ve `localhost/hello-web:v2` |
| `curl /` | `Merhaba` ve `version: v2` |
| `curl /healthz` | `ok (v2)` |
| Adım 7 build çıktısı | `RUN dnf install` adımında `Using cache` |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `Error: no context directory and no Containerfile specified` / `requires at least 1 argument` | Sondaki `.` unutuldu | `podman build -t AD .` |
| `Error: ... no such file or directory` (`Containerfile` bulunamadı) | Yanlış dizindesiniz | `cd ~/m03/hello-web`; `ls` |
| `COPY ...: no such file or directory` | Dosya bağlamda değil, adı yanlış veya `.containerignore` dışladı | `ls`; `cat .containerignore` |
| `dnf` adımında `Curl error` / `Cannot download repomd.xml` | Build içinden UBI deposuna erişilemiyor | Ön kontroldeki `curl -sI https://cdn-ubi.redhat.com`; kurumsal vekil sunucu (proxy) varsa eğitmeninize danışın |
| `dnf` adımında `No match for argument` | Paket adı yanlış veya UBI deposunda yok | Paket adını kontrol edin; UBI deposu RHEL'in alt kümesidir |
| Her build'de `dnf` baştan çalışıyor | `Containerfile`'da `COPY` `RUN dnf`'ten önce | Sırayı düzeltin (ders notu 5.7) |
| `curl` → `Connection reset` / boş yanıt | Uygulama `127.0.0.1`'i dinliyor veya çöktü | `podman logs AD`; `app.py`'de `0.0.0.0` |
| Container hemen `Exited (1)` | Python hatası (ör. kopyalarken bozulmuş girinti) | `podman logs AD`; `app.py`'yi yeniden oluşturun |
| `sed` değişikliği yapmadı (`grep` boş) | Kalıp eşleşmedi | Dosyayı editörle elle düzenleyin |
| Windows: `python3\r: No such file` benzeri hata | Dosyalar CRLF satır sonuyla kaydedildi | VS Code'da satır sonunu LF yapın (M00) |
| `the container name ... is already in use` | Önceki denemenin container'ı duruyor | `podman rm -f AD` |

## Temizlik

```bash
podman rm -f m03-hello-web m03-hello-web-tr m03-hello-web-v2 m03-check 2>/dev/null
podman ps -a --filter name=m03-
rm -f ~/m03/hello-web/gizli-not.txt
ls -la ~/m03/hello-web
```

**Açıklama:** Bu labın container'larını siler ve deneme dosyasını kaldırır. `2>/dev/null` zaten silinmiş container'lar için çıkan mesajları gizler.

Beklenen: `podman ps -a` yalnızca başlık satırı; `~/m03/hello-web` içinde `app.py`, `Containerfile`, `.containerignore`.

Challenge 1 ve 3'ü yaptıysanız oluşan deneme image'larını da silin:

```bash
podman rmi --ignore localhost/hello-web:kotu-sira localhost/hello-web:v-entry
```

**Açıklama:** `--ignore`, listede yerelde bulunmayan bir image varsa (ör. o challenge'ı yapmadıysanız) hata vermeden diğerlerini silmeye devam eder.

**Saklananlar:** `~/m03/hello-web/` dizini ve `localhost/hello-web:v1`, `localhost/hello-web:v2` image'ları LAB-03-05, LAB-03-06 ve LAB-03-08'de kullanılır; **silmeyin**.

M03'ü tamamen bitirdiğinizde (LAB-03-08'den sonra) şu komutlarla kaldırabilirsiniz:

```bash
podman rmi localhost/hello-web:v1 localhost/hello-web:v2
rm -rf ~/m03/hello-web
```

## Challenge

1. `Containerfile`'ı kötü sırayla yeniden yazın: `COPY app.py` satırını `RUN dnf install` satırının **önüne** alın, `localhost/hello-web:kotu-sira` adıyla build edin, `app.py`'de küçük bir değişiklik yapıp tekrar build edin. `dnf` adımı bu kez önbellekten mi geldi? Süreleri karşılaştırın. Sonra dosyayı eski haline getirin.
2. Image'a, kimin oluşturduğunu ve sürümünü belirten iki `LABEL` ekleyin (`org.opencontainers.image.authors`, `org.opencontainers.image.version`) ve bunları container başlatmadan okuyun.
3. `CMD` yerine `ENTRYPOINT ["python3", "/app/app.py"]` kullanan bir `v-entry` sürümü oluşturun. `podman run --rm localhost/hello-web:v-entry python3 --version` ne yapar? Neden?

**İpucu 1:** `time podman build ...`; çıktıda `Using cache` satırlarını sayın.
**İpucu 2:** `podman image inspect --format '{{json .Labels}}'`.
**İpucu 3:** Ders notu 5.7'deki `ENTRYPOINT`/`CMD` tablosu. Komut sonlanmazsa `Ctrl+C`; sonra `podman ps -a` ile kalan container'ı silin.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–3 ~8 dk (dosyaları yazdırırken her satırı anlatın), Adım 4 ~7 dk (build beklemesinde `STEP` ve `-->` satırlarını açıklayın), Adım 5–6 ~9 dk, Adım 7 ~9 dk.
- **Atlanamaz:** Bu labın tamamı; sonraki üç lab buna dayanır. Zaman daralırsa Adım 6'daki `time` ölçümü sözlü geçilebilir.
- **Vurgu:** Sondaki `.` (build bağlamı); `Using cache` ve "değişen adımdan sonrası yeniden çalışır" kuralı; `uid: 0` (LAB-03-06'ya köprü); `hello-web`'in `SIGTERM` ile anında kapanması (LAB-03-01'deki 10 saniyeyle karşılaştırın).
- **Takılma noktaları:** Here-document bloklarını eksik kopyalama (son `EOF` satırı unutulursa terminal girdi beklemeye devam eder: `Ctrl+C` ile çıkıp tekrar); Python girintisinin bozulması; `COPY` yolunu bağlam dışından verme; macOS'ta `sed -i` farkı (komut iki platformda da çalışacak şekilde yazıldı); Windows'ta CRLF.
- **Sınıf ağı:** Build sırasında herkes UBI deposundan paket indirir. Ağ yavaşsa `RUN dnf install` satırını kaldırıp devam etmek mümkündür (`ps` örneği çalışmaz ama geri kalan lab etkilenmez).
- **Sınıf sorusu:** "`ENV` ile `-e` arasındaki fark nedir? Hangisi kazanır?" ve "Image'da `EXPOSE 8080` var; neden yine de `-p` yazdık?"
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-07 |
| Ortam | — (henüz çalıştırılmadı) |
| Ürün sürümleri | Podman 6.1.x / 6.2.x (beklenen); `ubi10/ubi:10.3` (Python 3.12); `procps-ng` (UBI 10 BaseOS deposunda bulunduğu depo meta verisinden doğrulandı, 2026-12-07) |
| Kanıt | — (`evidence/LAB-03-04/` henüz yok) |
| Açık engeller | Build çıktı biçimi (`STEP n/8`, `Using cache` satırları); RHUI'li GCP VM'de build içi `dnf`'in kullandığı depolar; `app.py`'nin container içinde çalıştırılması (yalnızca statik kontrol yapıldı: dosya yazım sırasında container dışında bir Python yorumlayıcısında derlendi ve kısa bir yerel denemede `/`, `/healthz`, yazılamayan dizinde 500 yanıtı ve `SIGTERM` ile kapanma beklendiği gibi davrandı; bu bir lab kanıtı değildir); Git Bash'te here-document ve `sed -i.bak` — doğrulanmalı |

## Kaynaklar

- `podman-build(1)` (`-t`, `-f`, `--no-cache`, `.containerignore`): <https://docs.podman.io/en/latest/markdown/podman-build.1.html> (2026-12-07)
- `Containerfile(5)` biçimi (Buildah/containers-common): <https://github.com/containers/common/blob/main/docs/Containerfile.5.md> (2026-12-07; yolu doğrulanmalı)
- RHEL 10, "Building, running, and managing containers" — UBI'ya yazılım ekleme: <https://docs.redhat.com/en/documentation/Red_Hat_Enterprise_Linux/10/html/building_running_and_managing_containers/adding-software-to-a-ubi-container> (2026-12-07)
- UBI 10 BaseOS paket deposu meta verisi: `https://cdn-ubi.redhat.com/content/public/ubi/dist/ubi10/10/x86_64/baseos/os/repodata/repomd.xml` (2026-12-07)
- Python `http.server`, `signal` modülleri: <https://docs.python.org/3.12/library/http.server.html>, <https://docs.python.org/3.12/library/signal.html> (2026-12-07)
