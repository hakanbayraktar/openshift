# M03 — Challenge Çözümleri ve Cevap Anahtarı

Bu dosya, M03'teki lab challenge'larının (LAB-03-01 … LAB-03-08) örnek çözümlerini, LAB-03-03'teki ders içi tablonun ve ders notundaki gerçek hayat senaryosunun cevaplarını, LAB-03-08'in tam çözümünü (düzeltilmiş `Containerfile`) ve değerlendirmede bakılacak noktaları içerir. Öğrencilerle paylaşılmaz; önce lablardaki ipuçlarını kullanmalarını isteyin.

Çıktıların çoğu RHEL 10.3 GCP VM provasında (rootless Podman 6.1.4, 2026-12-08) alınmış **gerçek çıktıdır** ve başlığında öyle yazar; başlığında "Örnek çıktı" yazanlar hâlâ örnektir. Durum: DOCUMENTED (sahibin kendi çalıştırması bekleniyor). "Doğrulanmalı" diye işaretlenen maddeler ilk gerçek çalıştırmada kontrol edilip `field-notes.md`'ye yazılmalıdır.

> **Not:** README'de numaralı bir alıştırma seti yoktur. Ders notundaki düşünme soruları bölüm 9'da (README 12 senaryosu), LAB-03-03 Adım 7'deki "Hangisi ne zaman?" tablosu bölüm 3'te cevaplanmıştır.

## İçindekiler

1. LAB-03-01 — `ps` biçimi, çıkış kodu 3, Apache'nin ana makinedeki kullanıcısı
2. LAB-03-02 — Boyuta göre sıralama, image meta verisi, tag sayma, `latest` = `10.3` mı?
3. LAB-03-03 — Adım 7 tablosu ve challenge (yalnızca `127.0.0.1`, paylaşımlı volume, volume'u dışarıdan okuma)
4. LAB-03-04 — Kötü sıra ve önbellek, `LABEL`, `ENTRYPOINT`
5. LAB-03-05 — İkinci tag, registry'nin yeniden oluşturulması, `podman save`/`load`
6. LAB-03-06 — `--read-only`, `ps`'siz hata ayıklama, `LABEL` ile belgeleme
7. LAB-03-07 — YAML'ı düzenleyip yeniden oynatma, `--service`, paylaşımlı dizin
8. LAB-03-08 — Tam çözüm: bulgular, düzeltilmiş `Containerfile`, kontrol çıktısı, örnek rapor, ileri görevler
9. README 12 — Gerçek hayat senaryosu: tartışma soruları

---

## 1. LAB-03-01 — Challenge

Challenge temizlikten **önce** yapılır; `m03-web` çalışır durumda olmalıdır.

### Görev 1 — Yalnızca dört sütunlu `ps -a` tablosu

```bash
podman ps -a --format 'table {{.Names}}\t{{.Image}}\t{{.Command}}\t{{.Status}}'
```

**Açıklama:** `table` anahtar kelimesi başlık satırını ekler ve sütunları hizalar; `\t` sütun ayırıcıdır. Alan adları büyük harfle başlar (Go şablonu büyük-küçük harfe duyarlıdır).

**Örnek çıktı:**

```text
NAMES       IMAGE                                           COMMAND               STATUS
m03-hello   registry.access.redhat.com/ubi10/ubi:10.3       echo Merhaba cont...  Exited (0) 12 minutes ago
m03-shell   registry.access.redhat.com/ubi10/ubi:10.3       bash                  Exited (0) 9 minutes ago
m03-web     registry.access.redhat.com/ubi10/httpd-24:10.3  /usr/bin/run-http...  Up 7 minutes
```

**Kabul edilebilir alternatif:** `table` olmadan `--format '{{.Names}} {{.Image}} {{.Command}} {{.Status}}'` (başlıksız). Görev "tablo" dediği için `table` kullanan tam puan alır; kullanmayana ipucu 1'i hatırlatın.

### Görev 2 — Çıkış kodu 3 olan container

```bash
podman run --name m03-exit3 registry.access.redhat.com/ubi10/ubi:10.3 bash -c 'sleep 3; exit 3'
echo "podman run cikis kodu: $?"
podman inspect --format '{{.State.ExitCode}}' m03-exit3
podman ps -a --filter name=m03-exit3 --format '{{.Names}} {{.Status}}'
podman rm m03-exit3
```

**Açıklama:** `bash -c 'sleep 3; exit 3'` 3 saniye bekleyip 3 koduyla biter; bu bash container'ın ana süreci (PID 1) olduğu için container da 3 koduyla biter. Ön planda çalışan `podman run`, container'ın çıkış kodunu kendi çıkış kodu olarak döndürür; `$?` bunu gösterir. `--rm` kullanılmadığı için container durmuş halde kalır ve `inspect` ile okunabilir.

**Örnek çıktı:**

```text
podman run cikis kodu: 3
3
m03-exit3 Exited (3) 2 seconds ago
m03-exit3
```

**Değerlendirme:** Asıl ölçülen, `ExitCode`'u `inspect` ile okumaktır. `--rm` ile çalıştırıp sonra `inspect` deneyen öğrenci `no such container` alır; "neden?" diye sorun (container zaten silindi).

### Görev 3 — Apache ana sürecinin ana makinedeki PID'si ve kullanıcısı

```bash
PID=$(podman inspect --format '{{.State.Pid}}' m03-web)
echo "Ana makinedeki PID: $PID"
ps -o pid,user,cmd -p "$PID"
podman top m03-web pid user huser args
unset PID
```

**Açıklama:** `.State.Pid` container'ın ana sürecinin (container içinde PID 1 olan `httpd`) **ana makinedeki** PID'sidir. `ps` bu PID'yi ana makinenin süreç listesinde gösterir. `podman top` aynı bilgiyi iki taraftan birden verir.

**Örnek çıktı:**

```text
Ana makinedeki PID: 48211
    PID USER     CMD
  48211 525288   httpd -D FOREGROUND
PID         USER        HUSER       COMMAND
1           default     525288      httpd -D FOREGROUND
...
```

**Okunacak nokta:** `USER` sütununda bir ad değil **sayı** (ör. `525288`) görünür. Container içinde UID 1001 olan süreç, ana makinede alt kullanıcı aralığınızdan bir UID'ye eşlenir: aralık başlangıcı + 1001 − 1 (ör. 524288 + 1000 = 525288). Bu UID'nin ana makinenin `/etc/passwd` dosyasında karşılığı olmadığı için `ps` sayıyı yazar. Adım 6'daki `sleep` ise container içinde root olduğu için ana makinede **sizin** adınızla görünmüştü. Bu iki gözlemi yan yana koyan öğrenci, LAB-03-06'nın UID eşleme konusunu önceden yakalamış olur.

**macOS / Windows:**

```bash
podman machine ssh "ps -o pid,user,cmd -p $(podman inspect --format '{{.State.Pid}}' m03-web)"
```

**VM provası (RHEL 10.3, GCP VM, 2026-12-08):** `/etc/subuid` başlangıcı `524288` olan kullanıcıda `ps` çıktısındaki `USER` değeri `525288` (= 524288 + 1000) çıktı; Görev 1 ve 2'nin çıktıları da yukarıdakilerle aynı biçimdeydi.

---

## 2. LAB-03-02 — Challenge

### Görev 1 — Boyuta göre küçükten büyüğe

Lab ipucundaki yol:

```bash
podman images --sort size --format 'table {{.Repository}}:{{.Tag}}\t{{.Size}}'
```

**Açıklama:** `--sort size` listeyi boyuta göre **küçükten büyüğe** sıralar (Podman 6.1.4'te provada doğrulandı).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; temizlikten önce):**

```text
REPOSITORY:TAG                                     SIZE
registry.access.redhat.com/ubi10/ubi-micro:10.3    24.4 MB
registry.access.redhat.com/ubi10/ubi-minimal:10.3  88 MB
registry.access.redhat.com/ubi10/ubi:latest        220 MB
localhost/benim-ubi:deneme                         220 MB
registry.access.redhat.com/ubi10/ubi:10.3          220 MB
registry.access.redhat.com/ubi10/httpd-24:10.3     286 MB
```

Kesin, bayt cinsinden bir sıralama istenirse `sort -n` kullanın:

```bash
podman images -q | sort -u | xargs podman image inspect --format '{{.Size}} {{.RepoTags}}' | sort -n
```

**Açıklama:** `podman images -q` yalnızca IMAGE ID'leri yazar; aynı image'ın birden fazla tag'i varsa ID tekrarlanır, `sort -u` tekrarı atar. `xargs` ID'leri `podman image inspect`'e argüman olarak verir. `.Size` bayt cinsindendir; `sort -n` sayısal sıralar. `podman images`'ın `SIZE` sütunu ("24.3 MB") birim ve boşluk içerdiği için doğrudan `sort -n` ile sıralanamaz.

**Gerçek çıktı (ikinci komut; RHEL 10.3, GCP VM, amd64, 2026-12-08):**

```text
24371361 [registry.access.redhat.com/ubi10/ubi-micro:10.3]
87957404 [registry.access.redhat.com/ubi10/ubi-minimal:10.3]
220411939 [registry.access.redhat.com/ubi10/ubi:latest localhost/benim-ubi:deneme registry.access.redhat.com/ubi10/ubi:10.3]
285702091 [registry.access.redhat.com/ubi10/httpd-24:10.3]
```

(Temizlikten önce yapıldığı için `ubi` satırında üç tag görünür.)

### Görev 2 — `httpd-24`'ün çalışma dizini ve ortam değişkenleri (çalıştırmadan)

```bash
podman image inspect --format 'workdir={{.Config.WorkingDir}}' registry.access.redhat.com/ubi10/httpd-24:10.3
podman image inspect --format '{{range .Config.Env}}{{println .}}{{end}}' registry.access.redhat.com/ubi10/httpd-24:10.3
```

**Açıklama:** `podman image inspect` image'ın meta verisini okur; container başlatmaz. `{{range .Config.Env}}{{println .}}{{end}}` listedeki her değişkeni ayrı bir satıra yazar (tek satırlık `{{.Config.Env}}` da kabul edilir).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; kısaltılmış):**

```text
workdir=/opt/app-root/src
container=oci
VERSION=10
STI_SCRIPTS_URL=image:///usr/libexec/s2i
STI_SCRIPTS_PATH=/usr/libexec/s2i
APP_ROOT=/opt/app-root
HOME=/opt/app-root/src
PATH=/opt/app-root/src/bin:/opt/app-root/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
PLATFORM=el10
HTTPD_VERSION=2.4
...
HTTPD_DATA_PATH=/var/www
HTTPD_LOG_PATH=/var/log/httpd
```

Provada toplam 27 değişken listelendi.

`workdir` değeri LAB-03-02 Adım 5'teki çıktıyla aynı olmalıdır. Öğrencinin bulduğu değişken listesi image'dan okunduğu sürece doğrudur; tek tek ezberletmeyin.

### Görev 3 — `ubi-minimal`'da kaç tane `10.x` ana tag'i var?

```bash
podman search --list-tags --limit 1000 registry.access.redhat.com/ubi10/ubi-minimal | grep -cE ' 10\.[0-9]+$'
```

**Açıklama:** Adım 2'deki komutun aynısı; `grep -c` eşleşen satırları sayar. Desen `latest`'i ve zaman damgalı tag'leri (`10.3-1794483856`) dışarıda bırakır: `$` satır sonunu ister, zaman damgalı tag'lerde `.3`'ten sonra `-` gelir.

**Beklenen:** **4** (`10.0`–`10.3`; VM provası, 2026-12-08). `ubi-minimal` deposunda bu tarihte ~2400 tag vardı; sürüm tag'leri alfabetik sırada önde geldiği için `--limit 1000` yeterlidir. Daha sonra yapılan derslerde sayı artmış olabilir; öğrencinin sayısını kendi komut çıktısıyla karşılaştırın.

### Görev 4 (ileri) — `ubi-minimal:latest` ile `ubi-minimal:10.3` aynı image dizinini mi gösteriyor?

İki ayrı yol; ikisi de image indirmez.

**Yol A — Podman ile manifestleri karşılaştırma (lab ipucu):**

```bash
podman manifest inspect registry.access.redhat.com/ubi10/ubi-minimal:latest > /tmp/m03-latest.json
podman manifest inspect registry.access.redhat.com/ubi10/ubi-minimal:10.3 > /tmp/m03-103.json
diff -q /tmp/m03-latest.json /tmp/m03-103.json && echo "AYNI image dizini" || echo "FARKLI"
rm -f /tmp/m03-latest.json /tmp/m03-103.json
```

**Açıklama:** `podman manifest inspect` registry'deki manifesti (çok mimarili image'larda image dizinini) JSON olarak yazar; image indirmez. İki tag aynı dizini gösteriyorsa içerik aynıdır. VM provasında (2026-12-08) uzak adı okudu: çıktı `"mediaType": "application/vnd.oci.image.index.v1+json"` ile başlayan bir image dizini ve `diff` sonucu `AYNI image dizini` oldu.

**Yol B — Skopeo ile özet hesaplama (RHEL'de `container-tools` ile gelir; yalnızca `podman` paketi kuruluysa `sudo dnf install -y skopeo`):**

```bash
skopeo inspect --raw docker://registry.access.redhat.com/ubi10/ubi-minimal:latest | sha256sum
skopeo inspect --raw docker://registry.access.redhat.com/ubi10/ubi-minimal:10.3 | sha256sum
```

**Açıklama:** `--raw` manifesti olduğu gibi yazar; manifestin baytlarının SHA-256 özeti, registry'deki digest'tir (OCI kuralı). İki satır aynıysa iki tag aynı image dizinini gösterir. Skopeo çıktının sonuna yeni satır ekliyorsa özet registry digest'iyle birebir aynı olmaz ama iki satırın karşılaştırması yine geçerlidir (doğrulanmalı; prova VM'inde yalnızca `podman` paketi kurulu olduğu için Yol B denenmedi). macOS'ta Skopeo kurulu değilse Yol A'yı kullanın.

**Beklenen:** 2026-12-07 itibarıyla `ubi10/ubi:latest` ile `ubi10/ubi:10.3` aynı digest'i gösteriyordu (README 5.3). `ubi-minimal` için de 2026-12-08 VM provasında aynıydı (Yol A: `AYNI image dizini`). RHEL 10.4 yayımlandıktan sonra yapılan derslerde **farklı** çıkması beklenir; bu, `latest` tuzağını canlı göstermek için iyi bir fırsattır.

---

## 3. LAB-03-03 — Adım 7 tablosu ve challenge

### Adım 7 — "Hangisi ne zaman?" cevapları

| Soru | Adlandırılmış volume | Bind mount |
|---|---|---|
| Verinin diskteki yerini kim seçti? | Podman (`~/.local/share/containers/storage/volumes/AD/_data`; macOS/Windows'ta Podman machine içinde) | Siz (`~/m03/site`) |
| Container silinince veri kaldı mı? | Evet | Evet (dizin zaten ana makinede) |
| Ana makinede dosyayı bir editörle düzenlemek kolay mı? | Hayır; yol gizli ve dosyalar alt kullanıcı aralığına ait olabilir | Evet; değişiklik container'da anında görünür |
| RHEL'de ek SELinux ayarı gerekti mi? | Hayır; Podman etiketler | Evet, `:Z` (veya `:z`) |
| Bir veritabanının verisi için hangisini seçersiniz? | **Volume** (izinler ve etiket Podman'da; dosyayı yanlışlıkla düzenleme riski yok) | — |
| Geliştirirken kodu container'a vermek için hangisini seçersiniz? | — | **Bind mount** (editörde değiştir, container'da hemen gör) |

Sınıfta tabloyu birlikte doldururken "OpenShift'te hangisinin karşılığı var?" diye sorun: kalıcı veri için `PersistentVolumeClaim` (volume'un karşılığı) kullanılır; node'daki bir dizini Pod'a bağlamak (`hostPath`) normal uygulamalarda kullanılmaz (M07, M15).

### Görev 1 — Yalnızca `127.0.0.1` üzerinden, 8090 portunda

```bash
podman run -d --name m03-local -p 127.0.0.1:8090:8000 -e MESAJ="Yalnizca yerel" registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'mkdir -p /srv/site && echo "<h1>$MESAJ</h1>" > /srv/site/index.html && exec python3 -m http.server 8000 --directory /srv/site'
sleep 1
podman port m03-local
curl -s http://127.0.0.1:8090/
podman rm -f -t 0 m03-local
```

**Açıklama:** `-p IP:HOST:CONTAINER` biçiminde ilk alan, ana makinede hangi adreste dinleneceğidir. `127.0.0.1` verildiğinde port yalnızca ana makinenin kendisinden erişilebilir; aynı ağdaki başka bir makineden erişilemez.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
8000/tcp -> 127.0.0.1:8090
<h1>Yalnizca yerel</h1>
m03-local
```

**Okunacak fark:** Adım 2'de `podman port` çıktısı `0.0.0.0:8080` idi (bütün arayüzler); burada `127.0.0.1:8090`. İsteyen öğrenci `ss -tln | grep 8090` ile de görebilir (rootless'ta portu `pasta` dinler; provada `LISTEN 0 128 127.0.0.1:8090 0.0.0.0:*`). Bu durumda `curl http://localhost:8090/` da çalışır: `pasta` `::1`'de dinlemediği için `curl` IPv6 denemesi reddedilir ve IPv4'e geçer (LAB-03-03 Adım 2'deki notun tersi).

**Ne zaman kullanılır:** Yerel bir veritabanını veya yönetim arayüzünü yalnızca kendi makinenize açmak istediğinizde. GCP VM'de port zaten güvenlik duvarıyla kapalıdır; ama "dışarı açmamayı" komutla da garanti etmek iyi bir alışkanlıktır.

### Görev 2 — Aynı volume iki container'da

Lab temizliği `m03-data`'yı sildiyse volume yeniden oluşturulur; komut bunu kendisi yapar.

```bash
podman run -d --name m03-vol -p 8080:8000 -e MESAJ="Paylasimli volume" -v m03-data:/srv/site registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'test -f /srv/site/index.html || echo "<h1>$MESAJ</h1>" > /srv/site/index.html; exec python3 -m http.server 8000 --directory /srv/site'
podman run -d --name m03-writer -v m03-data:/srv/site registry.access.redhat.com/ubi10/ubi:10.3 sleep 300
sleep 1
podman exec m03-writer bash -c 'echo "<p>m03-writer tarafindan eklendi</p>" >> /srv/site/index.html'
curl -s http://127.0.0.1:8080/
podman rm -f -t 0 m03-vol m03-writer
```

**Açıklama:** İki container aynı volume'u aynı anda bağlar. `m03-writer`'ın yazdığı satır, `m03-vol`'deki sunucunun bir sonraki isteğinde görünür; `http.server` dosyayı her istekte yeniden okur. Sunucusuz container'ı ayakta tutmak için `sleep 300` kullanılır.

**Örnek çıktı:**

```text
<h1>Paylasimli volume</h1>
<p>m03-writer tarafindan eklendi</p>
```

(Volume lab temizliğinden önce duruyorsa ilk satır `Volume ilk mesaj` ve `Kalici duyuru` olur; VM provasında böyleydi ve üçüncü satır olarak `m03-writer` satırı geldi.)

**Not:** Adlandırılmış volume'ları iki container'ın aynı anda kullanabilmesi Podman'ın varsayılan SELinux etiketlemesine bağlıdır; RHEL 10.3'te (SELinux `Enforcing`) ek seçenek gerekmeden çalıştı (VM provası, 2026-12-08). Bind mount'ta aynı iş için `:z` (küçük harf, paylaşımlı) gerekir; `:Z` dizini tek bir container'a özel etiketler.

**Pod köprüsü:** Bu düzen, LAB-03-07 Challenge 3'teki "Pod'da paylaşımlı dizin" görevinin aynısıdır.

### Görev 3 — Volume'daki dosyayı container başlatmadan okumak

```bash
MP=$(podman volume inspect --format '{{.Mountpoint}}' m03-data)
echo "$MP"
ls -ln "$MP"
cat "$MP/index.html"
unset MP
```

**Açıklama:** `Mountpoint` volume'un diskteki yeridir. Dosyayı container içindeki **root** yazdıysa (bu labdaki durum), rootless Podman'da container root'u sizin UID'nize eşlendiği için dosya sizindir ve doğrudan `cat` ile okunur (`ls -ln` sizin UID'nizi gösterir). Dosyayı container içinde root olmayan bir UID (ör. 1001) yazdıysa dosya ana makinede alt aralığınızdan bir UID'ye ait olur; okuma izni yoksa Podman'ın kullanıcı namespace'ine girerek okuyun:

```bash
podman unshare cat "$(podman volume inspect --format '{{.Mountpoint}}' m03-data)/index.html"
```

**Alternatif (tar akışı):** `podman volume export m03-data | tar -tf -` volume içeriğini tar olarak dışa aktarır ve listeler; `podman volume export m03-data | tar -xOf - index.html` tek dosyayı ekrana yazar. Tar içindeki ad `./` öneksizdir (`index.html`); `./index.html` yazılırsa `tar: ./index.html: Not found in archive` hatası alınır (VM provası, 2026-12-08).

**macOS / Windows:** Volume Podman machine'in içindedir:

```bash
podman machine ssh "cat $(podman volume inspect --format '{{.Mountpoint}}' m03-data)/index.html"
```

**Temizlik (challenge sonrası):** `podman volume rm m03-data` (lab Temizlik bölümündeki komut).

---

## 4. LAB-03-04 — Challenge

### Görev 1 — Kötü sıra: önbellek nasıl bozulur?

Görev `Containerfile`'ı "kötü sırayla yeniden yazın, sonra eski haline getirin" der. Asıl dosyayı bozmamak için ayrı bir dosya kullanmak da tam puandır (ve önerilir):

```bash
cd ~/m03/hello-web
cp app.py app.py.orig
cat > Containerfile.kotu-sira <<'EOF'
# hello-web - bad instruction order (cache demo only)
FROM registry.access.redhat.com/ubi10/ubi:10.3
WORKDIR /app
COPY app.py /app/app.py
RUN dnf install -y procps-ng && dnf clean all
RUN mkdir -p /app/data
ENV GREETING="Merhaba" \
    APP_VERSION="v2"
EXPOSE 8080
CMD ["python3", "/app/app.py"]
EOF
time podman build -f Containerfile.kotu-sira -t localhost/hello-web:kotu-sira .
echo "# cache test" >> app.py
time podman build -f Containerfile.kotu-sira -t localhost/hello-web:kotu-sira .
cp app.py.orig app.py
rm -f app.py.orig Containerfile.kotu-sira
```

**Açıklama:** `COPY app.py` artık `RUN dnf install`'dan **önce**. `app.py`'nin sonuna bir yorum satırı eklemek dosyanın içeriğini değiştirir; Podman `COPY` adımının önbelleğini dosya içeriğinin özetiyle karşılaştırdığı için o adım ve **sonraki bütün adımlar** yeniden çalışır. Son iki satır `app.py`'yi eski haline getirir ve deneme dosyasını siler.

**Beklenen gözlem:**

- İkinci build'de `COPY app.py` adımından sonra `Using cache` **yoktur**; `RUN dnf install` paketleri yeniden indirir.
- İki build de paket deposunu yeniden okur ve paketi yeniden indirir; LAB-03-04 Adım 7'deki `v2` build'i ise önbellekten gelmişti. Süre farkı ağa bağlıdır: GCP VM provasında iki `kotu-sira` build'i ~5,1 ve ~4,5 sn, önbellekli `v2` build'i ~1,7 sn sürdü (GCP'nin ağı çok hızlı olduğu için fark küçük; sınıf ağında dakikalara çıkabilir). Öğrenciye süreden çok `Using cache` satırlarını saydırın.
- İlk `kotu-sira` image'ı, ikinci build tag'i aldığında adsız (`<none>`) kalır; temizlikte `podman image prune -f` ile silinir (lab Temizlik bölümü).

**Gerçek çıktı (ikinci build; RHEL 10.3, GCP VM, 2026-12-08; kısaltılmış):**

```text
STEP 1/8: FROM registry.access.redhat.com/ubi10/ubi:10.3
STEP 2/8: WORKDIR /app
--> Using cache cbf6aa9b069e4f5185b73624046563f89fb46cd7e3cb03eb6c394f58ddb3e793
STEP 3/8: COPY app.py /app/app.py
STEP 4/8: RUN dnf install -y procps-ng && dnf clean all
Red Hat Universal Base Image 10 (RPMs) - BaseOS 384 kB/s | 181 kB     00:00
Red Hat Universal Base Image 10 (RPMs) - AppStr 884 kB/s | 420 kB     00:00
Red Hat Universal Base Image 10 (RPMs) - CodeRe 388 kB/s |  27 kB     00:00
...
real    0m4.462s
```

**Değerlendirme:** Öğrenci kuralı tek cümleyle söyleyebilmeli: "Bir adım değişince o adım ve sonrası yeniden çalışır; bu yüzden sık değişen dosya sona yazılır." `app.py`'yi geri getirmeyi unutan öğrencinin `/healthz` çıktısı değişmez (yorum satırı davranışı etkilemez) ama bir sonraki `v2` build'inde önbellek bozulur; bunu fark ettirin.

### Görev 2 — `LABEL` ekleme ve okuma

İki yol da doğrudur.

**Yol A — `Containerfile`'a ekleme (önerilen):** `CMD` satırının hemen üstüne şunu ekleyin; sona yakın eklemek önbelleği korur:

```dockerfile
LABEL org.opencontainers.image.authors="Ad Soyad" \
      org.opencontainers.image.version="v2"
```

```bash
podman build -t localhost/hello-web:v2 .
```

**Yol B — Dosyayı değiştirmeden:**

```bash
podman build --label org.opencontainers.image.authors="Ad Soyad" --label org.opencontainers.image.version="v2" -t localhost/hello-web:v2 .
```

**Okuma (container başlatmadan):**

```bash
podman image inspect --format '{{index .Labels "org.opencontainers.image.authors"}} / {{index .Labels "org.opencontainers.image.version"}}' localhost/hello-web:v2
podman image inspect --format '{{json .Labels}}' localhost/hello-web:v2
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; ilk komut ve ikincinin kısaltılmışı):**

```text
Ad Soyad / v2
{"architecture":"x86_64","build-date":"2026-12-07T09:19:20Z","com.redhat.component":"ubi10-container",...,"name":"ubi10/ubi","org.opencontainers.image.authors":"Ad Soyad",...,"org.opencontainers.image.version":"v2",...,"vendor":"Red Hat, Inc.","version":"10.3"}
```

**Okunacak nokta:** İkinci komut çok daha uzun bir liste verir: image, taban image'ın (`ubi10/ubi`) etiketlerini de **devralır** (`vendor`, `version` gibi; `name` hâlâ `ubi10/ubi` yazar). Bu yüzden kendi etiketlerinizde standart `org.opencontainers.image.*` adlarını kullanmak, taban image'ın etiketleriyle çakışmayı önler.

**Not:** Bu görev `v2` tag'ini yeni image'a taşır (IMAGE ID değişir). LAB-03-05 bu yeni `v2` ile sorunsuz çalışır.

### Görev 3 — `ENTRYPOINT` ile `v-entry`

```bash
cd ~/m03/hello-web
sed 's|^CMD \["python3", "/app/app.py"\]$|ENTRYPOINT ["python3", "/app/app.py"]|' Containerfile > Containerfile.v-entry
grep -nE '^(ENTRYPOINT|CMD)' Containerfile.v-entry
podman build -f Containerfile.v-entry -t localhost/hello-web:v-entry .
podman run --rm --name m03-entry-test localhost/hello-web:v-entry python3 --version
```

**Ne olur:** Python sürümü yazılmaz; bunun yerine uygulama başlar ve `hello-web v2 listening on 0.0.0.0:8080` yazıp **çalışmaya devam eder**. Terminal geri gelmez.

**Neden:** `ENTRYPOINT` tanımlıyken `podman run IMAGE ARGÜMANLAR` yazıldığında argümanlar `CMD`'nin yerine geçer ve `ENTRYPOINT`'in **sonuna eklenir**. Çalışan komut `python3 /app/app.py python3 --version` olur. `app.py` komut satırı argümanlarını okumadığı için onları yok sayar ve sunucuyu başlatır (README 5.7 tablosu).

Kanıt için ikinci bir terminalde:

```bash
podman inspect --format '{{.Path}} {{.Args}}' m03-entry-test
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
python3 [/app/app.py python3 --version]
```

İlk terminalde `Ctrl+C` ile durdurun. Podman `SIGINT`'i ana sürece iletir; Python bunu `KeyboardInterrupt` olarak yakalayıp çıkar (ekranda `KeyboardInterrupt` ile biten bir Python hata izi görünür, `podman run` çıkış kodu `130`) ve `--rm` container'ı siler. VM provasında böyle oldu; `podman ps -a` boştu. Durmazsa ikinci terminalde `podman rm -f m03-entry-test`.

**Doğru yol:** `ENTRYPOINT`'i geçici olarak değiştirmek için `--entrypoint` kullanılır:

```bash
podman run --rm --entrypoint python3 localhost/hello-web:v-entry --version
rm -f Containerfile.v-entry
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
Python 3.12.16
```

**Değerlendirme:** "Argümanlar ENTRYPOINT'in sonuna eklenir" cümlesi ve `--entrypoint` çözümü beklenir. `Ctrl+C` sonrası kalan container'ı `podman ps -a` ile kontrol edip silmek de ipucunda istenmiştir.

---

## 5. LAB-03-05 — Challenge

Challenge'lar lab temizliğinden **önce** yapılır (registry ve volume duruyor olmalı).

### Görev 1 — `v1`'i de gönderin

```bash
podman tag localhost/hello-web:v1 localhost:5050/hello-web:v1
podman push --tls-verify=false localhost:5050/hello-web:v1
curl -s http://localhost:5050/v2/hello-web/tags/list
```

**Gerçek çıktı (son komut; RHEL 10.3, GCP VM, 2026-12-08):**

```text
{"name":"hello-web","tags":["v1","v2"]}
```

Tag sırası registry'ye göre değişebilir. Push sırasında `v1` ile `v2`'nin ortak katmanları için etkileşimli terminalde `Copying blob ... skipped: already exists` benzeri satırlar görülebilir (provada betikle çalıştırıldığı için görülmedi); registry aynı katmanı ikinci kez saklamaz.

**Temizlik:** `podman rmi localhost:5050/hello-web:v1` (yalnızca tag'i kaldırır).

### Görev 2 — Registry'yi silip aynı volume ile yeniden oluşturma

```bash
podman rm -f m03-from-registry m03-registry
podman volume ls --filter name=m03-registry-data
podman run -d --name m03-registry -p 5050:5000 -v m03-registry-data:/var/lib/registry ghcr.io/distribution/distribution:3.1.3
sleep 2
curl -s http://localhost:5050/v2/_catalog
curl -s http://localhost:5050/v2/hello-web/tags/list
```

**Açıklama:** Registry container'ı silindi ama volume duruyor. Aynı volume'u yeni container'a bağlayınca registry, depoladığı image'ları volume'dan okur.

**Gerçek çıktı (son iki komut; RHEL 10.3, GCP VM, 2026-12-08):**

```text
{"repositories":["hello-web"]}
{"name":"hello-web","tags":["v1","v2"]}
```

**Not:** `m03-from-registry` de silindiği için lab Doğrulama bölümündeki üçüncü satır (`curl .../healthz`) bu görevden sonra çalışmaz; gerekirse LAB-03-05 Adım 4'teki `podman run` komutuyla yeniden başlatın.

**Ders:** Container geçicidir, veri volume'dadır (LAB-03-03). Bir registry'nin "kendisi" de yalnızca bir container'dır; değerli olan depoladığı veridir.

### Görev 3 — `podman save` / `podman load`

```bash
podman save -o ~/m03/hello-web-v2.tar localhost/hello-web:v2
ls -lh ~/m03/hello-web-v2.tar
podman rm -f m03-from-registry 2>/dev/null
podman rmi localhost/hello-web:v2 localhost:5050/hello-web:v2
podman images --format '{{.Repository}}:{{.Tag}}' | grep 'hello-web:v2' || echo "v2 yerelde yok"
podman load -i ~/m03/hello-web-v2.tar
podman images --format '{{.ID}} {{.Repository}}:{{.Tag}}' | grep 'hello-web:v2'
rm -f ~/m03/hello-web-v2.tar
```

**Açıklama:**

- `podman save -o DOSYA IMAGE` image'ı bütün katmanları ve meta verisiyle tek bir tar dosyasına yazar. Dosyaya verilen ad (`localhost/hello-web:v2`) da kaydedilir.
- Image'ı gerçekten silmek için **bütün** tag'leri kaldırmak ve o image'dan oluşturulmuş container'ları silmek gerekir; aksi halde `podman rmi` yalnızca bir tag'i kaldırır veya `image used by container` hatası verir. Bu yüzden önce `m03-from-registry` silinir.
- `podman load -i DOSYA` image'ı geri yükler; IMAGE ID değişmez.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; kısaltılmış):**

```text
-rw-r--r--. 1 kullaniciadi kullaniciadi 231M Dec  8 07:09 /home/kullaniciadi/m03/hello-web-v2.tar
Untagged: localhost/hello-web:v2
Untagged: localhost:5050/hello-web:v2
Deleted: d68c8acb3521fc22383384b61687f3c690c7db4bf74326a739fbd89e18bd39e7
v2 yerelde yok
Getting image source signatures
Copying blob sha256:44ece297...
...
Writing manifest to image destination
Loaded image: localhost/hello-web:v2
d68c8acb3521 localhost/hello-web:v2
```

**Cevap — Hangi durumda registry'nin yerini tutar?**

- Registry'ye erişimi olmayan (bağlantısız, air-gapped) bir ortama image taşımak: dosyayı USB bellekle veya `scp` ile götürüp `podman load`.
- Sınıfta yavaş internet: eğitmen image'ları bir kez çekip dosya olarak dağıtır (`notes.md` bölüm 6, çevrimdışı paket).
- Bir image'ı arşivlemek veya hata raporuna eklemek.

**Yerini tutmadığı yer:** Kubernetes/OpenShift node'ları image'ı bir registry'den çeker; her node'a elle `load` yapmak ölçeklenmez, sürüm ve tag takibi yoktur. Bağlantısız OpenShift kurulumlarında bu yüzden dosya değil **ayna registry** (mirror registry) kullanılır; image'lar oraya `oc-mirror` / `skopeo copy` ile taşınır (M16, M18).

**Değerlendirme:** "Container'ı silmeden image silinemedi" ve "iki tag'i de kaldırmak gerekti" gözlemlerini yapan öğrenci konuyu anlamıştır.

---

## 6. LAB-03-06 — Challenge

### Görev 1 — `v3`'ü `--read-only` ile çalıştırma

```bash
podman run -d --name m03-v3-ro --read-only -p 8082:8080 localhost/hello-web:v3
sleep 1
curl -s -w 'HTTP %{http_code}\n' http://127.0.0.1:8082/
curl -s http://127.0.0.1:8082/healthz
podman rm -f m03-v3-ro
```

**Beklenen:** Ana sayfa `500` döner; `/healthz` `ok (v3)` der. Uygulama ayakta ama `/app/data/visits.txt`'ye yazamıyor.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
error: cannot write to /app/data: Read-only file system
HTTP 500
ok (v3)
m03-v3-ro
```

**Düzeltme (image'ı değiştirmeden):** Yazılan tek dizine yazılabilir bir bağlama verin.

```bash
podman run -d --name m03-v3-ro --read-only --tmpfs /app/data -p 8082:8080 localhost/hello-web:v3
podman run -d --name m03-v3-ro-random --read-only --tmpfs /app/data --user 12345:0 -p 8083:8080 localhost/hello-web:v3
sleep 1
curl -s -w 'HTTP %{http_code}\n' http://127.0.0.1:8082/
curl -s -w 'HTTP %{http_code}\n' http://127.0.0.1:8083/
podman rm -f m03-v3-ro m03-v3-ro-random
```

**Açıklama:**

- `--read-only` container'ın kök dosya sistemini salt okunur bağlar; uygulama kendi dosyalarını değiştiremez (saldırı yüzeyini daraltır). Podman bu kipte `/tmp`, `/var/tmp` ve `/run`'a varsayılan olarak geçici bellek dosya sistemi (tmpfs) bağlar (`--read-only-tmpfs`, varsayılan açık).
- `--tmpfs /app/data` yalnızca `/app/data`'ya bellekte duran, yazılabilir bir dosya sistemi bağlar. Podman image'daki dizinin sahibini ve iznini tmpfs'e taşır: provada `/app/data` tmpfs'i `775 root root` idi. Yani tmpfs herkese açık değildir; UID 1001 de rastgele UID de **root grubunun** üyesi olduğu için yazabilir (image'daki `chgrp 0` + `g=u` düzeltmesi burada da işe yarar). Veri container'la birlikte gider.
- Kalıcı olsun isteniyorsa tmpfs yerine volume: `-v m03-ro-data:/app/data`. Yeni ve boş bir adlandırılmış volume ilk bağlandığında Podman image'daki `/app/data`'nın içeriğini ve iznini volume'a kopyalar; provada `--user 12345:0` ile `HTTP 200` alındı ve dizin `drwxrwxr-x. 2 0 0` görüntülendi. Bu yolu seçen öğrenci volume'u `podman volume rm m03-ro-data` ile silmelidir.

**Gerçek çıktı (düzeltilmiş; RHEL 10.3, GCP VM, 2026-12-08; kısaltılmış):**

```text
Merhaba
version: v3
host: 6a7de7877495
uid: 1001 gid: 0
visits: 1
HTTP 200
Merhaba
version: v3
host: a18bf98e2963
uid: 12345 gid: 0
visits: 1
HTTP 200
```

**Köprü:** OpenShift'te karşılığı `readOnlyRootFilesystem: true` güvenlik ayarı ve yazılan dizin için `emptyDir` volume'udur (M10, M33). `--tmpfs` ≈ bellek ortamlı `emptyDir`.

### Görev 2 — İçinde `ps` olmayan container'ın süreçlerini görmek

**Yol 1 — Ana makine tarafından:**

```bash
podman top m03-v3 pid user huser args
```

`podman top` bilgiyi ana makineden okur; container içinde hiçbir araç gerekmez. Provada `USER` sütunu `ubuntu` yazdı (ana makinede UID 1001'li bir hesap vardı; LAB-03-06 Adım 6 açıklaması), `HUSER` `525288`.

**Yol 2 — `/proc` ile, container içinden:**

```bash
podman exec m03-v3 bash -c 'for p in /proc/[0-9]*; do echo "$(basename "$p") $(tr "\0" " " < "$p/cmdline")"; done'
```

**Açıklama:** Her sürecin `/proc/PID/cmdline` dosyası komut satırını boş baytlarla (`\0`) ayrılmış olarak tutar; `tr` bunları boşluğa çevirir. `ubi-micro`'da `bash`, `basename` ve `tr` bulunur (`coreutils-single`; provada çalıştı).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
1 python3 /app/app.py
4 bash -c for p in /proc/[0-9]*; do echo "$(basename "$p") $(tr "\0" " " < "$p/cmdline")"; done
```

**Yol 3 (ileri) — Geçici hata ayıklama container'ı:** Araçları olan başka bir image'ı, hedef container'ın PID namespace'ine katarak çalıştırın. `hello-web:v1`'de `procps-ng` kurulu olduğu için iyi bir araç kutusudur:

```bash
podman run --rm --pid container:m03-v3 localhost/hello-web:v1 ps -ef
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
UID          PID    PPID  C STIME TTY          TIME CMD
1001           1       0  1 07:12 ?        00:00:00 python3 /app/app.py
root          11       0 66 07:12 ?        00:00:00 ps -ef
```

**Açıklama:** `--pid container:AD` yeni container'ı hedefin PID namespace'ine koyar; `ps` hedefin süreçlerini görür. Hedef image değişmez. Kubernetes/OpenShift'teki karşılığı geçici hata ayıklama container'ı (`oc debug`, `kubectl debug`; M09, M36). Bu yol rootless Podman 6.1.4'te çalıştı (VM provası, 2026-12-08).

**Değerlendirme:** İki yol yeterlidir. Yol 3'ü bulan öğrenciye "OpenShift'te neden image'a `ps` koymak yerine bunu tercih ederiz?" diye sorun (image küçük ve sade kalır; araçlar yalnızca gerektiğinde gelir).

### Görev 3 — `LABEL` ile belgeleme, `v3.1`

`~/m03/hello-web/Containerfile.v3` dosyasında `USER 1001` satırının hemen üstüne şunu ekleyin:

```dockerfile
LABEL org.opencontainers.image.description="hello-web: runs as UID 1001 and supports arbitrary UIDs in group 0 (OpenShift restricted-v2)" \
      io.k8s.description="hello-web demo app; writable paths are group 0 with g=u"
```

```bash
cd ~/m03/hello-web
podman build -f Containerfile.v3 -t localhost/hello-web:v3.1 .
podman image inspect --format '{{index .Labels "org.opencontainers.image.description"}}' localhost/hello-web:v3.1
podman image inspect --format 'user={{.Config.User}}' localhost/hello-web:v3.1
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
hello-web: runs as UID 1001 and supports arbitrary UIDs in group 0 (OpenShift restricted-v2)
user=1001
```

Provada `LABEL` satırından önceki bütün adımlar (`EXPOSE` dahil) `Using cache` ile geldi.

**Açıklama:** `LABEL` yalnızca meta veri ekler; davranışı değiştirmez. Etiketi sona yakın eklemek önceki katmanların önbellekten gelmesini sağlar; build hızlıdır. `io.k8s.description` gibi etiketler Red Hat image'larında da kullanılır; OpenShift web konsolu bazılarını gösterir (ayrıntı doğrulanmadı, zorunlu değil).

**Uyarı (LAB-03-08 ile ilişki):** Öğrenci aynı `Containerfile.v3`'ü LAB-03-08'de başlangıç noktası alırsa etiket metninde `password`, `secret`, `gizli`, `parola`, `api key` kelimeleri **olmamalıdır**; `LABEL` satırları `podman history` çıktısında görünür ve K4 kontrolü bunları sır sanar.

---

## 7. LAB-03-07 — Challenge

### Görev 1 — Probe aralığını 2 saniyeye düşürmek

```bash
sed -i.bak 's/sleep 5/sleep 2/' ~/m03/m03-pod.yaml
rm -f ~/m03/m03-pod.yaml.bak
grep -n 'sleep' ~/m03/m03-pod.yaml
podman kube play --replace ~/m03/m03-pod.yaml
sleep 9
podman logs "$(podman ps --filter pod=m03-pod --filter name=probe --format '{{.Names}}')" | tail -n 4
```

**Açıklama:** `sed -i.bak` dosyayı yerinde düzenler (LAB-03-04 Adım 7'deki yöntem); editörle elle değiştirmek de doğrudur. `podman kube play --replace` aynı adlı Pod varsa önce onu kaldırıp dosyadaki tanımla yeniden oluşturur (VM provasında çalıştı; eski Pod kaldırılırken probe için 10 saniyelik `SIGTERM` uyarısı görünür. Alternatif: önce `podman kube down ~/m03/m03-pod.yaml`, sonra `podman kube play`).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; son komut):**

```text
07:16:57 healthz: 200
07:16:59 healthz: 200
07:17:01 healthz: 200
07:17:03 healthz: 200
```

**Okunacak nokta:** Zaman damgaları artık 2 saniye arayla. Değişikliği komutla değil **dosyayla** yaptınız; Kubernetes'te de yapılandırma değişiklikleri YAML üzerinden yapılır (M04).

**Sık hata:** Editörde girintiyi bozmak (tab karakteri veya eksik boşluk). `podman kube play` YAML ayrıştırma hatası verir; `sed` ile yapılan değişiklik bu riski taşımaz.

### Görev 2 — `--service` ile ne eklenir?

Pod çalışır durumdayken:

```bash
podman kube generate --service m03-pod -f ~/m03/m03-pod-svc.yaml
grep -nE '^(---|kind:|apiVersion:)|type:|nodePort|selector' ~/m03/m03-pod-svc.yaml
```

**Beklenen:** Dosyada `---` ile ayrılmış **iki belge** vardır: biri `kind: Pod`, diğeri `kind: Service`. Podman'ın belgesine göre Pod'da port yayımlama olduğunda Service `NodePort` türünde üretilir ve Podman rastgele bir `nodePort` atar; Service, `selector` ile `app: m03-pod` etiketli Pod'ları seçer.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; `grep` çıktısı):**

```text
5:apiVersion: v1
6:kind: Service
15:    nodePort: 31232
18:  selector:
20:  type: NodePort
21:---
22:apiVersion: v1
23:kind: Pod
```

Service belgesi önce, Pod belgesi `---`'dan sonra gelir. `nodePort` değeri her üretimde rastgeledir (30000–32767 aralığı).

**Cevap — Ne işe yarar?** Kubernetes'te Pod'lar gelip gider ve her yeni Pod yeni bir IP alır. `Service`, etiketle seçtiği Pod'lara **sabit bir ad ve adres** verir ve isteği o Pod'lar arasında dağıtır. `NodePort` türü ayrıca her node'un bir portunu açar. M04'te `Service` ayrıntılı işlenir; OpenShift'te dış erişim için `NodePort` yerine çoğunlukla `Route` kullanılır (M06).

**Değerlendirme:** `kind: Service` ve "Pod'lara sabit erişim noktası" fikri yeterlidir; türlerin ayrıntısı M04'ündür.

**Temizlik:** `rm -f ~/m03/m03-pod-svc.yaml`.

### Görev 3 — Pod'da paylaşımlı dizin

**Cevap:** Pod ağı paylaştırır, dosya sistemini paylaştırmaz (Adım 4). Paylaşımlı dizin için iki container'a **aynı volume** bağlanır.

```bash
podman kube down ~/m03/m03-pod.yaml 2>/dev/null
podman pod rm -f m03-pod 2>/dev/null
podman pod create --name m03-pod -p 8080:8080
podman run -d --pod m03-pod --name m03-pod-web -v m03-pod-data:/app/data localhost/hello-web:v3
sleep 1
podman run -d --pod m03-pod --name m03-pod-probe -v m03-pod-data:/app/data:ro registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'while true; do curl -s -o /dev/null http://localhost:8080/; echo "$(date +%T) visits: $(cat /app/data/visits.txt 2>/dev/null || echo yok)"; sleep 5; done'
sleep 12
podman logs m03-pod-probe
podman exec m03-pod-web ls -ln /app/data
```

**Açıklama:**

- `m03-pod-web` başlarken `m03-pod-data` volume'u henüz yok ve boştur; Podman onu oluşturur ve image'daki `/app/data` içeriğini ve iznini (root grubu, `g=u`) volume'a kopyalar. Bu yüzden UID 1001 ile çalışan `hello-web` volume'a yazabilir.
- `m03-pod-probe` her turda ana sayfayı isteyerek sayacı artırır ve aynı volume'dan `visits.txt`'yi okur. `:ro` probe tarafını salt okunur bağlar; probe'un yazmasına gerek yoktur.
- Bağlama sırası önemlidir: volume'u ilk bağlayan container'ın image'ında `/app/data` yoksa kopyalama olmaz ve izinler farklı olabilir. Bu yüzden önce web container'ı başlatılır.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; `podman logs` ve `ls -ln`):**

```text
07:17:16 visits: 1
07:17:21 visits: 2
07:17:26 visits: 3
total 4
-rw-r--r--. 1 1001 0 1 Dec  8 07:17 visits.txt
```

Volume'daki `/app/data` dizini `drwxrwxr-x 0 0` (image'dan kopyalandı); `visits.txt` UID 1001, grup 0. Probe container'ı (root) `:ro` bağlamayı sorunsuz okudu; SELinux engeli yok (adlandırılmış volume'lar Podman tarafından otomatik etiketlenir).

**Kubernetes karşılığı (M04 köprüsü):** Aynı Pod'daki container'ların ortak dizini için `emptyDir` volume'u tanımlanır ve iki container'ın `volumeMounts` alanına eklenir. Öğrenci `podman kube generate m03-pod` çalıştırırsa YAML'da `volumes:` altında `persistentVolumeClaim` ve `claimName: m03-pod-data` görür (Podman adlandırılmış volume'u bu biçimde yazar; VM provasında doğrulandı). Dikkat: provada üretilen YAML'da volume düzeyinde `readOnly: true` da vardı (probe'daki `:ro` bağlamadan geldi). Kubernetes belgesine göre bu alan o PVC'yi kullanan **bütün** bağlamaları salt okunur yapar (kümede doğrulanmadı). Podman ise bu alanı yok sayar: provada YAML olduğu gibi `kube play` edildi, web container'ının bağlaması `rw=true` kaldı ve sayaç artmaya devam etti (`visits: 2`, `3`, `4`). Öğrenciye "üretilen YAML'ı körü körüne uygulamayın, okuyun" mesajı için iyi bir örnektir.

**Temizlik:** LAB-03-07 Temizlik bölümü bu görevin Pod'unu ve `m03-pod-data` volume'unu da siler.

---

## 8. LAB-03-08 — Tam çözüm

### 8.1 Bulgular (cevap anahtarı)

Kötü `Containerfile`'da öğrencinin bulması beklenen sorunlar. **En az yedisini** kanıtıyla bulan öğrenci tam puan alır (lab Eğitmen Notu).

| # | Sorun | Satır | Kanıt komutu (örnek çıktı satırı) | Risk (tek cümle) | Düzeltme | Kontrol |
|---|---|---|---|---|---|---|
| 1 | Taban image `latest` | `FROM ...ubi:latest` | `grep -n '^FROM' Containerfile.bad` → `2:FROM registry.access.redhat.com/ubi10/ubi:latest` | `latest` başka bir sürüme kaydığında aynı dosya farklı bir işletim sistemiyle build olur; build tekrarlanamaz. | Her `FROM`'da sürüm tag'i: `:10.3` | K5 |
| 2 | Gereksiz paketler | `RUN dnf install -y python3 procps-ng iproute net-tools iputils less nano wget git gcc` | `podman run --rm localhost/m03-challenge:bad bash -c 'command -v gcc git wget nano'` → dört yol | Derleyici, `git`, `wget` çalışma zamanında gerekmez; bir saldırgana araç kutusu verir ve boyutu büyütür. `python3` zaten `ubi` image'ında vardır. | Hiçbir araç kurmamak; Python'u yalnızca son image'a gereken kadar koymak | K3, saldırı yüzeyi |
| 3 | `dnf clean all` ayrı satırda | `RUN dnf clean all` | `podman history --format '{{.Size}}\t{{.CreatedBy}}' localhost/m03-challenge:bad` → `260MB  /bin/sh -c dnf install ...`, `153kB  /bin/sh -c dnf clean all` | Silinen önbellek bir önceki katmanda durmaya devam eder; image küçülmez. | Kurulum ve temizlik aynı `RUN`'da (`&&`) — ya da hiç `dnf` kullanmamak | K3 |
| 4 | Bütün bağlam kopyalanıyor, `.containerignore` yok | `COPY . /app` | `podman run --rm localhost/m03-challenge:bad ls -a /app` → `Containerfile`, `app.py`, `data`, `notlar-gizli.txt` | Gizli notlar, anahtarlar ve gereksiz dosyalar image'a girer; image'ı alan herkes okuyabilir. | `.containerignore` + yalnızca `COPY app.py /app/app.py` | K4 (files) |
| 5 | Sır image'da | `ENV ... ADMIN_PASSWORD="..."` | `podman history --no-trunc --format '{{.CreatedBy}}' localhost/m03-challenge:bad \| grep -i password` → `ENV ... ADMIN_PASSWORD=...`; `podman image inspect --format '{{.Config.Env}}'` | Parola, image'ı çekebilen herkes tarafından `history` ve `inspect` ile okunur. | Satırı tamamen silmek; gerekirse çalışırken `podman secret` / OpenShift `Secret` | K4 (history, env) |
| 6 | `USER` yok | (satır yok) | `podman image inspect --format 'user=[{{.Config.User}}]' localhost/m03-challenge:bad` → `user=[]` | Uygulama container içinde root çalışır; uygulamadaki bir açık container'daki her dosyayı değiştirebilir. | `USER 1001` (son aşamada, `RUN`'lardan sonra) | K1 |
| 7 | Yazılan dizin root grubuna açık değil | `RUN mkdir -p /app/data` | `podman run --rm localhost/m03-challenge:bad ls -ld /app/data` → `drwxr-xr-x. root root`; `--user 23456:0` ile `/` → `HTTP 500` | OpenShift'in rastgele UID'si `/app/data`'ya yazamaz; uygulama `500` verir. | `chgrp -R 0 /app && chmod -R g=u /app` | K2 (ve K6) |
| 8 | Shell biçiminde `CMD` | `CMD python3 /app/app.py` | `podman image inspect --format '{{.Config.Cmd}}' localhost/m03-challenge:bad` → `[/bin/sh -c python3 /app/app.py]` | PID 1 shell olabilir ve `SIGTERM` uygulamaya ulaşmayabilir; düzgün kapanma garanti değildir. | `CMD ["python3", "/app/app.py"]` | Bonus |
| 9 | Tek aşama, büyük taban, paket yöneticisi son image'da | `FROM ...ubi:...` | `podman run --rm localhost/m03-challenge:bad bash -c 'command -v dnf'` → `/usr/bin/dnf` | Son image'da `dnf` olan bir saldırgan istediği aracı kurabilir; boyut büyür. | Çok aşamalı build, son aşama `ubi-micro` | K3, bonus |

**Küçük bulgular (puan getirmez, geri bildirimde söyleyin):** `COPY . /app` satırının `ENV` ve `RUN mkdir`'den önce gelmesi her kod değişikliğinde sonraki katmanları yeniden oluşturur (önbellek sırası); `WORKDIR`'in `COPY`'den sonra gelmesi zararsızdır ama okunabilirlik için önce yazılır.

**8 numara hakkında not:** Bash, `-c` ile verilen tek bir basit komutu çoğu zaman kendisi yerine doğrudan çalıştırır (`exec`); bu yüzden bu image'da `python3` pratikte PID 1 olur (VM provasında `podman exec m03-bad cat /proc/1/comm` → `python3`). Bu bir kabuk ayrıntısıdır ve garanti değildir; komuta bir `;` veya ikinci bir komut eklendiği anda PID 1 kabuk olur. Kural değişmez: JSON biçimi.

**Kontrol bloğunun kötü image'la çıktısı** (`FIX=localhost/m03-challenge:bad`, RHEL 10.3, GCP VM, 2026-12-08):

```text
K1 EKSIK (User='')
K2 EKSIK (HTTP 500)
K3 EKSIK (480576407 >= 480576407/2)
K4 EKSIK (history=1 env=1 files=1)
K5 EKSIK
K6 EKSIK
```

K3 bu durumda anlamsızdır (image kendisiyle karşılaştırılır). K6, K2'nin rastgele UID'li container'ını kullandığı için ana sayfanın ilk satırı `Merhaba` değil hata metnidir (`error: cannot write to /app/data: Permission denied`); bu da `EKSIK` verir. Taban image'ın (`ubi:10.3`) geçmişinde K4 desenine uyan satır yoktur (provada `0`); `history=1` yalnızca `ENV ... ADMIN_PASSWORD=...` satırından gelir.

> **Dikkat:** Öğrenci kontrol bloğunda `localhost` yazarsa (eski kopyalar, kendi notları) K2 `EKSIK (HTTP 000)` ve K6 `EKSIK` alır; düzeltilmiş image'da bile. Lab bloğu ve `check-image.sh` `127.0.0.1` kullanır (LAB-03-03 Adım 2'deki not).

### 8.2 Düzeltme — adım adım

```bash
cd ~/m03/challenge
cp Containerfile Containerfile.bad
cat > .containerignore <<'EOF'
# Keep notes, reports and backup files out of the build context
.git
*.bak
*.bad
*.log
*.tar
RAPOR.md
notlar*
*gizli*
EOF
cat > Containerfile <<'EOF'
# m03-challenge (fixed) - multi-stage, non-root, small runtime image

# Stage 1 (micro): the tiny runtime base; it has no package manager
FROM registry.access.redhat.com/ubi10/ubi-micro:10.3 AS micro

# Stage 2 (build): install python3 into a copy of micro's root filesystem
FROM registry.access.redhat.com/ubi10/ubi:10.3 AS build
COPY --from=micro / /rootfs/
RUN dnf install -y --installroot=/rootfs --releasever=/ \
        --setopt=reposdir=/etc/yum.repos.d \
        --setopt=install_weak_deps=false --nodocs \
        python3 \
    && dnf --installroot=/rootfs clean all

# Stage 3 (runtime): micro again, overlaid with the prepared root filesystem
FROM registry.access.redhat.com/ubi10/ubi-micro:10.3
COPY --from=build /rootfs/ /

WORKDIR /app
# Copy only the application; notes and other files stay out of the image
COPY app.py /app/app.py

# Random UID in group 0 (OpenShift): give the root group the owner's rights
RUN mkdir -p /app/data \
    && chgrp -R 0 /app \
    && chmod -R g=u /app

# Runtime settings only; credentials are supplied at run time, never baked in
ENV GREETING="Merhaba" \
    APP_VERSION="fixed"

EXPOSE 8080
USER 1001
CMD ["python3", "/app/app.py"]
EOF
podman build -t localhost/m03-challenge:fixed .
```

**Açıklama (kötü dosyayla eşleştirme):**

| Kötü dosyada | Düzeltilmiş dosyada | Bulgu |
|---|---|---|
| `FROM ...ubi:latest` | Üç `FROM`, hepsi `:10.3`; son aşama da tam adla yazıldı (K5 `FROM micro` gibi tag'siz satırı `EKSIK` sayar) | 1 |
| `RUN dnf install ... gcc` + ayrı `RUN dnf clean all` | `dnf` yalnızca `build` aşamasında, yalnızca `python3`, temizlik aynı `RUN`'da; `dnf` son image'a girmez | 2, 3, 9 |
| `COPY . /app`, `.containerignore` yok | `COPY app.py /app/app.py` + `.containerignore` | 4 |
| `ENV ... ADMIN_PASSWORD=...` | Satır yok | 5 |
| `USER` yok | `USER 1001`, son aşamada ve `RUN`'dan sonra | 6 |
| `RUN mkdir -p /app/data` | `mkdir` + `chgrp -R 0 /app` + `chmod -R g=u /app` | 7 |
| `CMD python3 /app/app.py` | `CMD ["python3", "/app/app.py"]` | 8 |

Dosya, LAB-03-06'daki `Containerfile.v3` (repoda `applications/hello-web/Containerfile.v3`) ile aynı yapıdadır; yalnızca yorumlar ve `APP_VERSION` farklıdır. Seviye 3 ipucu da öğrenciyi buraya yönlendirir.

> **Dikkat — K5 ve satır sonu boşlukları:** K5'in deseni (`^FROM [^ ]+:[0-9]+(\.[0-9]+)*( [Aa][Ss] [^ ]+)?$`) satırın tam olarak bitmesini ister. `FROM` satırının sonunda boşluk varsa (editörden kopyalarken sık olur) K5 `EKSIK` der. Kontrol: `grep -nE '^FROM .* $' Containerfile` hiçbir şey yazmamalı. Windows'ta CRLF satır sonu da aynı etkiyi yapar.

> **Dikkat — K4 ve yorum/etiket metinleri:** `Containerfile` yorumları image geçmişine girmez; ama `LABEL`, `ENV` ve `RUN` satırları girer. Bu satırlarda `password`, `parola`, `gizli`, `secret`, `api key` kelimeleri geçerse K4 yanlış alarm verir.

### 8.3 Doğrulama

Önce dosya ve image'a gözle bakın:

```bash
podman run --rm localhost/m03-challenge:fixed ls -la /app
podman image inspect --format 'user={{.Config.User}} cmd={{.Config.Cmd}}' localhost/m03-challenge:fixed
podman run --rm localhost/m03-challenge:fixed bash -c 'command -v dnf microdnf || echo "paket yoneticisi yok"'
podman images --format 'table {{.Repository}}:{{.Tag}}\t{{.Size}}' | grep -E 'REPOSITORY|m03-challenge'
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
total 4
drwxrwxr-x. 1 root root   32 Dec  8 07:22 .
dr-xr-xr-x. 1 root root   28 Dec  8 07:22 ..
-rw-rw-r--. 1 root root 2233 Dec  8 07:21 app.py
drwxrwxr-x. 2 root root    6 Dec  8 07:22 data
user=1001 cmd=[python3 /app/app.py]
paket yoneticisi yok
REPOSITORY:TAG                                     SIZE
localhost/m03-challenge:fixed                      123 MB
localhost/m03-challenge:bad                        481 MB
```

Düzeltilmiş image `hello-web:v3` ile neredeyse aynı boyuttadır (aynı yapı). Build provada ~21 saniye sürdü.

Sonra lab Doğrulama bloğunu ya da aynı kontrolleri yapan betiği çalıştırın:

```bash
REPO=~/openshift
bash "$REPO/scripts/m03/check-image.sh" localhost/m03-challenge:fixed
echo "cikis kodu: $?"
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; betik):**

```text
Checking image: localhost/m03-challenge:fixed
Reference (bad) image: localhost/m03-challenge:bad
Containerfile: ./Containerfile
Host port: 8080

K1 PASS (User=1001)
K2 PASS
K3 PASS (122666574 < 480576407/2)
K4 PASS
K5 PASS
K6 PASS

Result: 6 passed, 0 failed (of 6).
Bonus items (.containerignore, JSON-form CMD, no package manager) are not checked; see LAB-03-08.
cikis kodu: 0
```

Lab bloğu aynı sonucu `K1 TAMAM (User=1001)` … `K6 TAMAM` biçiminde verir. Betik bütün ölçütler geçtiğinde 0, en az biri geçmediğinde 1 ile biter. Betik `~/m03/challenge` içinden çalıştırılmalıdır; K5 varsayılan olarak `./Containerfile`'ı okur (başka dizinden çalıştırılırsa `--containerfile` ile yol verin; dosya bulunamazsa `K5 FAIL (Containerfile not found: ./Containerfile)`). Kötü image'la (`--bad` ile kendisi) betik `0 passed, 6 failed` yazar ve 1 ile biter; K6 satırında nedeni görünür: `healthz='ok (bozuk)' first line of /='error: cannot write to /app/data: Permission denied'`.

**Bonus kontrolü:** `.containerignore` var (`ls -a`), `CMD` JSON biçiminde (`[python3 /app/app.py]`), son image'da paket yöneticisi yok. Üçü de bu çözümde karşılanır.

### 8.4 Kabul edilebilir alternatif çözümler

| Çözüm | K1–K6 | Bonus | Not |
|---|---|---|---|
| Yukarıdaki üç aşamalı `ubi-micro` | Hepsi beklenir | Hepsi | Referans çözüm |
| **B planı:** tek aşama `FROM registry.access.redhat.com/ubi10/ubi-minimal:10.3` + `RUN microdnf install -y --nodocs --setopt=install_weak_deps=0 python3 && microdnf clean all` + aynı `WORKDIR`/`COPY`/`chgrp`/`USER`/`CMD` (repoda `applications/hello-web/Containerfile.v3-minimal`) | Hepsi geçer (provada 154 MB < 481/2 MB) | "Paket yöneticisi yok" karşılanmaz (`microdnf` kalır) | LAB-03-06'daki çok aşamalı build sınıfta çalışmadıysa öğrencilerin çoğu bunu kullanır; tam puan verin, bonus eksiğini geri bildirimde söyleyin. |
| Tek aşama `FROM ...ubi:10.3`, hiç `dnf` yok (Python zaten var), `COPY app.py`, `chgrp`, `USER` | Hepsi geçer: provada 220 MB < 481/2 MB; K3 kıl payı geçer | `dnf` kalır | Kabul edin, ama geri bildirimde boyut ve `dnf` farkını söyleyin: üç aşamalı çözüm bunun yaklaşık yarısıdır. Kötü image daha küçük çıkarsa (farklı paket sürümleri) bu çözüm K3'te kalabilir. |
| Sırrı silmek yerine yorum satırı yapmak (`# ENV ADMIN_PASSWORD=...`) | K4 geçer (yorumlar geçmişe girmez) | — | Kabul edin ama düzeltin: sır dosyada durursa Git'e girer. Lab metni "satırı tamamen kaldırın" der. |

**Kabul edilmeyenler (puan verilmez):** `chmod 777` / `chmod -R a+rwx`; `USER root` veya `USER 0`; kontrol bloğunu ya da `check-image.sh`'ı değiştirmek; `--bad` ile daha büyük bir referans image vermek; `app.py`'yi değiştirmek (lab kuralı: uygulamanın davranışı değiştirilmez).

### 8.5 Örnek `RAPOR.md`

```markdown
# LAB-03-08 Raporu - m03-challenge

## Bulgular

| Sorun | Kanıt | Risk | Düzeltme |
|---|---|---|---|
| Taban image `latest` | `grep -n '^FROM' Containerfile.bad` -> `FROM ...ubi:latest` | Yarın başka bir sürümle build olur | Bütün `FROM` satırlarında `:10.3` |
| Gereksiz paketler (gcc, git, wget, nano...) | `podman run --rm ...:bad bash -c 'command -v gcc git'` -> iki yol | Saldırgana araç, büyük image | Paket yok; çok aşamalı build |
| `dnf clean all` ayrı satırda | `podman history ...:bad` -> install katmanı büyük | Önbellek önceki katmanda kalıyor | `dnf` yalnızca build aşamasında, temizlik aynı RUN'da |
| `COPY . /app`, `.containerignore` yok | `ls -a /app` -> `notlar-gizli.txt` | Gizli not image'da | `.containerignore` + yalnızca `app.py` |
| ENV'de parola | `podman history --no-trunc ...:bad \| grep -i password` -> ENV satırı | Image'ı çeken herkes okur | Satır silindi; gerekirse `podman secret` |
| USER yok | `podman image inspect ... User` -> boş | Uygulama container içinde root | `USER 1001` |
| `/app/data` root:root 755 | `--user 23456:0` ile `/` -> HTTP 500 | OpenShift'te çalışmaz | `chgrp -R 0 /app && chmod -R g=u /app` |
| Shell biçiminde CMD | `.Config.Cmd` -> `[/bin/sh -c ...]` | SIGTERM uygulamaya ulaşmayabilir | JSON biçimi |

## Kök neden

Image, uygulamanın yazdığı `/app/data` dizinini yalnızca root'a açmış ve root olarak çalışmayı varsaymış; OpenShift ise container'ı rastgele bir UID ve root grubu (GID 0) ile çalıştırdığı için uygulama bu dizine yazamıyor.

## Boyut

- Kötü image: (kendi `podman images` değeriniz)
- Düzeltilmiş image: (kendi değeriniz)

## Sır hakkında

Image bir registry'ye gönderilmiş olsaydı parolayı image'dan silmek yetmezdi: eski image ve katmanları registry'de ve onu çekenlerde durur. Parola yayımlanmış sayılır ve hemen değiştirilir; ardından eski image registry'den silinir.
```

### 8.6 Değerlendirme

| Ölçüt | Yeterli | İyi |
|---|---|---|
| Kontrol listesi | Bütün satırlar `TAMAM` (veya betikte `PASS`) | Ek olarak bonus maddelerin üçü de karşılanmış |
| Bulgular | En az yedi bulgu, her birinde kanıt komutu ve çıktıdan bir satır | Risk ve düzeltme sütunları her satırda doğru ve tek cümle |
| Kök neden | Cümlede "rastgele UID" ve "root grubu" kavramları geçiyor | Neden yerelde çalıştığı da açıklanmış (yerelde root olarak çalışıyordu) |
| Sır sorusu | "Silmek yetmez, parola değiştirilir" | Registry'deki eski image'ın da silinmesi ve `podman secret` / `Secret` alternatifi |

Raporda gerçek bir parola veya iç ağ bilgisi varsa (sahte değerler bile yazılmışsa) geri bildirimde "değeri değil, varlığını yazın" kuralını hatırlatın.

### 8.7 İleri görevler (lab Challenge bölümü)

#### Görev 1 — Digest ile sabitleme ve K5

```bash
podman image inspect --format '{{.Digest}}' registry.access.redhat.com/ubi10/ubi-micro:10.3
podman image inspect --format '{{.Digest}}' registry.access.redhat.com/ubi10/ubi:10.3
```

`FROM` satırları şu biçime çevrilir (digest'ler öğrencinin kendi çıktısından):

```dockerfile
FROM registry.access.redhat.com/ubi10/ubi-micro@sha256:<micro-digest> AS micro
FROM registry.access.redhat.com/ubi10/ubi@sha256:<ubi-digest> AS build
FROM registry.access.redhat.com/ubi10/ubi-micro@sha256:<micro-digest>
```

**Neden K5 `EKSIK` der:** Desen, adın sonunda `:` ve ardından **yalnızca rakam ve noktadan** oluşan bir tag ister (`:10.3`). `@sha256:1c1666...` biçiminde `:` işaretinden sonra harf içeren onaltılık bir özet gelir; desen tutmaz.

**Digest'i de kabul eden desen (öneri):**

```text
^FROM [^ @]+(:[0-9]+(\.[0-9]+)*|@sha256:[0-9a-f]{64})( [Aa][Ss] [^ ]+)?$
```

**Açıklama:** `[^ @]+` adı `@` görmeden okur; ardından ya sürüm tag'i ya da `@sha256:` + tam 64 onaltılık karakter gelmelidir. Hem tag hem digest (`ad:10.3@sha256:...`) yazan satırları da kabul etmek için `(:[0-9]+(\.[0-9]+)*)?(@sha256:[0-9a-f]{64})?` ile "en az biri" koşulu ayrıca denetlenmelidir. VM provasında bu desen üç digest'li `FROM` satırını ve mevcut `:10.3` satırlarını kabul etti, `:latest` satırını reddetti; digest'li `Containerfile` sorunsuz build oldu. Değerlendirmede deseni kâğıt üzerinde doğru kuran öğrenci tam puan alır; repodaki `check-image.sh` değiştirilmez.

**Not:** `podman image inspect` ile okunan `.Digest`, Podman'ın yerelde kaydettiği digest'tir; çok mimarili image'larda bu, image dizininin digest'i veya sizin mimarinize ait image'ın digest'i olabilir (LAB-03-02 Adım 7a). İkisi de `FROM` satırında çalışır; dizin digest'i her mimaride çalışan dosyayı korur.

#### Görev 2 — `--read-only` ile K2

```bash
podman run -d --name m03-fix-ro --read-only --tmpfs /app/data --user 23456:0 -p 8080:8080 localhost/m03-challenge:fixed
sleep 2
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8080/
podman rm -f m03-fix-ro
```

Beklenen: `200` (VM provasında alındı). Açıklama LAB-03-06 Challenge 1 ile aynıdır (bölüm 6).

#### Görev 3 — `ADMIN_PASSWORD`'ü `podman secret` ile vermek

```bash
read -r -s -p "Deneme parolasi (sahte bir deger yazin): " M03_PW; echo
printf '%s' "$M03_PW" | podman secret create m03-admin-password -
unset M03_PW
podman secret ls --filter name=m03-
podman run -d --name m03-secret-test --secret m03-admin-password,type=env,target=ADMIN_PASSWORD localhost/m03-challenge:fixed
podman exec m03-secret-test sh -c 'test -n "$ADMIN_PASSWORD" && echo "ADMIN_PASSWORD container icinde tanimli"'
podman inspect --format '{{.Config.Env}}' m03-secret-test | grep -c ADMIN_PASSWORD
podman image inspect --format '{{.Config.Env}}' localhost/m03-challenge:fixed | grep -c ADMIN_PASSWORD
```

**Açıklama:**

- `read -s` parolayı ekrana ve shell geçmişine düşürmeden okur (LAB-03-05). `podman secret create AD -` sırrı standart girdiden okur ve Podman'ın sır deposuna yazar.
- `--secret AD,type=env,target=DEĞİŞKEN` sırrı container'a ortam değişkeni olarak verir. Varsayılan tür `mount`'tur: sır `/run/secrets/AD` dosyası olarak bağlanır. Dosya biçimi daha güvenlidir (ortam değişkenleri alt süreçlere geçer); uygulama hangisini okuyorsa o seçilir.
- `exec` satırı değeri yazdırmadan yalnızca tanımlı olduğunu kanıtlar; projeksiyonda değeri asla göstermeyin.
- Container satırındaki `grep -c` `1` yazar, image satırındaki `0`. Container yapılandırmasında değişkenin **adı** görünür, değeri maskelenir: `podman inspect --format '{{range .Config.Env}}{{println .}}{{end}}' m03-secret-test | grep ADMIN_PASSWORD` → `ADMIN_PASSWORD=*******`. VM provasında `podman inspect m03-secret-test` çıktısının tamamında sahte değer `0` kez geçti. Image'da ise değişken hiç yoktur.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; parola `read` yerine betikte `printf` ile verildi, kimlikler kısaltıldı):**

```text
f016506037f9...
ID                         NAME                DRIVER      CREATED                 UPDATED
f016506037f946a5067d26563  m03-admin-password  file        Less than a second ago  Less than a second ago
4b7377b65da6...
ADMIN_PASSWORD container icinde tanimli
1
0
```

**Temizlik:**

```bash
podman rm -f m03-secret-test
podman secret rm m03-admin-password
```

`scripts/m03/cleanup.sh` yalnızca Pod, container ve volume'ları temizler; **sırları silmez**. `podman secret ls` ile kontrol edin.

**Köprü:** OpenShift'te karşılığı `Secret` kaynağıdır ve Pod'a ortam değişkeni veya dosya olarak verilir (M07).

---

## 9. README 12 — Gerçek hayat senaryosu: tartışma soruları

Ders notunun 12. bölümü bir sorun giderme hikâyesidir; sınıfta S8 bölümünde tartışılır. Önerilen sorular ve beklenen cevaplar:

| Soru | Beklenen cevabın özü |
|---|---|
| "Ekip 'OpenShift'te bir sorun var' diyor. İlk adımınız ne?" | Log okumak (`oc logs`, burada `podman logs`); tahmin değil kanıt. |
| "Hata neden geliştiricinin bilgisayarında çıkmadı?" | Docker/Podman image'ı image'daki kullanıcıyla (burada root) çalıştırdı; OpenShift rastgele UID ile çalıştırır. Ortam farkı, image hatası. |
| "Sorunu cluster'a dokunmadan nasıl yeniden üretirsiniz?" | `podman run --user 12345:0 ...` (rootless'ta aralık içinde, image'da tanımlı olmayan bir UID). |
| "`chmod 777` neden yanlış?" | Herkese yazma verir; sorunu gizler ve dizini başka süreçlere açar. Doğru olan: root grubu + `g=u` (yalnızca root grubuna, sahibin hakları kadar). |
| "`anyuid` vermek neden yanlış?" | Container'ın root çalışmasına izin vermek için güvenlik kısıtını gevşetir; image'ın hatasını platforma taşır. Rastgele bir ekibin kolayca isteyip alacağı bir yetki olmamalıdır (M10, M33). |
| "Düzeltmeyi nasıl kanıtlarsınız?" | Düzeltilmiş image'ı yerelde `--user 12345:0` ile çalıştırıp `/` ve `/healthz`'den `200` almak; sonra registry'ye yeni bir **sürüm tag'iyle** göndermek. |
| "Taban image'ı neden UBI ile değiştirmek önerildi?" | Bilinen yayımcı, güvenlik güncellemeleri, rastgele UID kuralına göre hazırlanmış uygulama image'ları, serbestçe dağıtılabilir; Docker Hub hız sınırı yok. |

**Değerlendirme notu:** Bu tartışmada "rastgele UID", "root grubu (GID 0)" ve "yerelde yeniden üretme" kavramlarını kendiliğinden kullanan öğrenci, LAB-03-08'i ipucusuz bitirmeye hazırdır.

---

## Doğrulanmalı (bu dosyaya özgü)

VM provasında (2026-12-08) şunlar doğrulandı ve listeden çıkarıldı: `--sort size` yönü, `podman manifest inspect`, `ubi-minimal` tag sayısı ve `latest` = `10.3` (iki manifestin SHA-256'sı aynı), volume'a içerik ve izin kopyalama, `volume export` dosya adı, `Ctrl+C`, `--tmpfs` modu ve `--read-only` ile `/tmp`, `/var/tmp`, `/run` tmpfs'leri, `--pid container:`, `kube play --replace`, `--service` çıktısı, `persistentVolumeClaim`, LAB-03-08 boyutları ve K3/K4 sonuçları, `podman secret` davranışı.

- `skopeo inspect --raw` çıktısının sonuna yeni satır eklenip eklenmediği (prova VM'inde Skopeo kurulu değildi).
- LAB-03-07 Challenge 3'ten üretilen YAML'daki volume düzeyi `readOnly: true` alanının **Kubernetes'te** etkisi (Podman `kube play` bu alanı yok saydı; web container'ı yazabildi).
- Kontrol bloğunun ve betiklerin macOS (`bash` 3.2, Podman machine) ve Windows Git Bash'te çalışması.
