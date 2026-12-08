# hello-web

Bu klasör, M03 lablarında adım adım yazdığınız küçük Python web uygulaması `hello-web`'in referans kopyasını içerir. Dosyalar, labların içindeki `cat <<'EOF'` bloklarıyla bayt bayt aynıdır; labı yaparken bir dosyayı bozduysanız buradakiyle karşılaştırabilirsiniz.

> **Not:** Esas olan labdaki adımlardır. Dosyaları kendiniz yazmanız öğrenmenin parçasıdır; bu klasörü kopya kaynağı olarak değil, karşılaştırma ve kurtarma için kullanın. İkisi arasında fark görürseniz eğitmeninize bildirin.

## Uygulama ne yapar?

- 8080 portunu dinler (`PORT` ortam değişkeniyle değiştirilebilir).
- `/` adresinde `GREETING` metnini, `APP_VERSION` sürümünü, makine adını, UID/GID'yi ve bir ziyaret sayacını döndürür.
- Ziyaret sayacını `DATA_DIR` (varsayılan `/app/data`) altındaki `visits.txt` dosyasına yazar; yazamazsa HTTP 500 ve açıklayıcı bir mesaj döndürür.
- `/healthz` adresinde `ok` döndürür.
- `SIGTERM` aldığında düzgün kapanır.
- Yalnızca Python standart kütüphanesini kullanır; ek paket gerekmez.

## Dosyalar ve kullanan lablar

| Dosya | İçerik | Kaynak lab | Kullanan lablar |
|---|---|---|---|
| [`app.py`](app.py) | Uygulama (ilk sürüm) | LAB-03-04 Adım 1 | LAB-03-04, LAB-03-06, LAB-03-08 (kopyalanır) |
| [`Containerfile`](Containerfile) | `v1`: ilk, bilerek basit image (root, büyük taban, `procps-ng`) | LAB-03-04 Adım 2 | LAB-03-04 (`v1`, Adım 7'de `v2`); LAB-03-05 `v2` image'ını gönderir |
| [`.containerignore`](.containerignore) | Build bağlamından hariç tutulan dosyalar | LAB-03-04 Adım 3 | LAB-03-04, LAB-03-06 |
| [`Containerfile.v3`](Containerfile.v3) | `v3`: üç aşamalı (python3, `ubi-micro`'nun kopyasına `dnf --installroot` ile kurulur; RPM veritabanı eksiksiz kalır), `USER 1001`, `ubi-micro` tabanlı, rastgele UID uyumlu | LAB-03-06 Adım 4 | LAB-03-06, LAB-03-07 (image), LAB-03-08 (başlangıç noktası) |
| [`Containerfile.v3-minimal`](Containerfile.v3-minimal) | `v3` B planı: tek aşamalı, `ubi-minimal` tabanlı | LAB-03-06 Adım 5 (B planı) | Yalnızca çok aşamalı build başarısız olursa |

`v2` için ayrı dosya yoktur: LAB-03-04 Adım 7, `app.py` ve `Containerfile` üzerinde `sed` ile iki küçük değişiklik yaparak `v2`'yi üretir.

`Containerfile.v3-minimal` dosyasında `WORKDIR /app` satırından sonrası `Containerfile.v3` ile aynıdır; `WORKDIR`'den önceki üç aşamanın yerine LAB-03-06'daki B planı satırları ve bunu açıklayan bir yorum bloğu vardır.

## Bu klasörden build etme

Labdaki dizin yerine doğrudan bu klasörü build bağlamı olarak kullanmak isterseniz (repo kökünden):

```bash
cd applications/hello-web
podman build -t localhost/hello-web:v1 .
podman build -f Containerfile.v3 -t localhost/hello-web:v3 .
```

B planı gerekiyorsa:

```bash
podman build -f Containerfile.v3-minimal -t localhost/hello-web:v3 .
```

Container olmadan, yerelde hızlı bir deneme (Python 3 gerekir; `DATA_DIR` yazılabilir bir dizin olmalıdır):

```bash
mkdir -p /tmp/hello-web-data
PORT=18080 DATA_DIR=/tmp/hello-web-data python3 app.py
```

Başka bir terminalde `curl -s http://localhost:18080/` ve `curl -s http://localhost:18080/healthz`; durdurmak için `Ctrl+C`.

## Doğrulama durumu

| Dosya | Durum | Ne yapıldı |
|---|---|---|
| `app.py` | `DOCUMENTED` · VM provası: geçti (2026-12-08) | 2026-12-07: `python3 -m py_compile` (Python 3.9.6, macOS) ve container dışında kısa yerel deneme. 2026-12-08: RHEL 10.3 GCP VM'de container dışında (Python 3.12.16) yukarıdaki yerel deneme komutları çalıştı (`localhost` burada sorunsuz: uygulama ana makinede çalıştığı için IPv6 bağlantısı reddedilir ve `curl` IPv4'e geçer); LAB-03-04, 03-06, 03-07 ve 03-08'de `ubi10/ubi:10.3` ve `ubi-micro` tabanlı container'larda (Python 3.12) çalıştı. Container'a ana makineden `127.0.0.1` ile bağlanılır (M03 README 5.6 notu). |
| `Containerfile`, `Containerfile.v3`, `Containerfile.v3-minimal`, `.containerignore` | `DOCUMENTED` · VM provası: geçti (2026-12-08) | İçerikler lab metinleriyle aynı (VM'de lab metninden oluşturulan dosyalarla karşılaştırıldı). RHEL 10.3 GCP VM'de rootless Podman 6.1.4 ile build edildi: `v1` 241 MB, `v3` (üç aşamalı) 123 MB, `v3` B planı (`Containerfile.v3-minimal`) 154 MB; `v3` ve B planı `--user 12345:0` ile `HTTP 200` verdi. Containerfile linter'ı ile denetlenmedi. |

İşlevsel doğrulama (`FUNCTIONALLY_VERIFIED`) için lablar gerçek bir RHEL 10 makinesinde çalıştırılıp çıktıları `evidence/` altına kaydedilmelidir.
