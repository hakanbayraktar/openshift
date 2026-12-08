# LAB-03-08 — Challenge: Bozuk ve Şişkin Image'ı Onarın

Bu challenge'da bir ekipten "bende çalışıyor" notuyla gelen kötü bir `Containerfile` alırsınız. Rehber adımlar olmadan, yalnızca bir kontrol listesi ve kademeli ipuçlarıyla image'ın neden OpenShift'te çalışmayacağını ve neden güvensiz ve şişkin olduğunu bulur, düzeltir ve bulduklarınızı kısa bir raporla teslim edersiniz.

| | |
|---|---|
| **Modül** | M03 — Container Temelleri: Podman |
| **Seviye** | Seviye 0 |
| **Süre** | ~20 dk (build beklemeleri hariç) |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol: GCP VM) · kendi Linux bilgisayarınız · macOS / Windows'ta Podman machine |
| **Gerekli yetki** | Normal kullanıcı (rootless Podman) |
| **Öğrenci başına ortam** | Kendi Podman'ı; build sırasında internet erişimi (UBI paket deposu) |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

> **Not:** Bu bir **challenge** labıdır. Adım adım çözüm verilmez; yalnızca kurulum, "beklenen doğru durum" kontrol listesi, yöntem ve kademeli ipuçları verilir.

## Amaç

Bu lab sonunda:

- Bir `Containerfile`'daki güvenlik, boyut ve OpenShift uyumu sorunlarını rehbersiz **tespit edebileceksiniz**.
- Her sorunu `podman history`, `podman image inspect` ve `podman run --user` gibi araçlarla **kanıtlayabileceksiniz**.
- Image'ı kontrol listesindeki her ölçütü karşılayacak şekilde **düzeltebileceksiniz**.
- Bulduğunuz her sorunu ve düzeltmeyi tek cümleyle **gerekçelendirebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** challenge
- **Kurulum:** 3 dk · **İnceleme ve düzeltme:** 13 dk · **Rapor:** 2 dk · **Temizlik:** 2 dk
- **Uzun bekleme:** Kötü image'ın build'i gereksiz paketler (96 paket, ~84 MB indirme) kurar. RHEL 10.3 GCP VM provasında ~20 saniye sürdü; yavaş bir ağda birkaç dakika sürebilir. Bekleme sırasında incelemeye başlayabilirsiniz.
- Build süreleri dışındaki süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-03-04` ve `LAB-03-06` tamamlandı (`~/m03/hello-web/app.py` ve `Containerfile.v3` var).
- [ ] M03 ders notunun 5.8, 5.9 ve 11. bölümlerini okudunuz.
- [ ] Ön kontrol:

```bash
podman info --format 'rootless={{.Host.Security.Rootless}} os={{.Host.OS}}'
test -f ~/m03/hello-web/app.py && echo "app.py hazir"
test -d ~/m03/challenge && echo "UYARI: ~/m03/challenge zaten var" || echo "challenge dizini bos"
podman ps --format '{{.Ports}}' | grep -E ':8080->' || echo "8080 bos"
```

Beklenen: `rootless=true os=linux`; `app.py hazir`; `challenge dizini bos`; `8080 bos`. Dizin zaten varsa önceki denemeyi temizleyin (Temizlik bölümü).

> **macOS / Windows:** Önce `podman machine start`. Windows'ta Git Bash ve `export MSYS_NO_PATHCONV=1`.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 (GCP VM, yerel VM), rootless | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, Podman 6.1.4, 2026-12-08) | `curl` adresi `127.0.0.1` (LAB-03-03 Adım 2'deki not) |
| Diğer Linux | DOCUMENTED (beklenen uyum) | — |
| macOS (Apple Silicon) Podman machine | DOCUMENTED | Boyutlar `arm64` image'lara göre farklıdır; kontrol göreli olduğu için etkilenmez |
| Windows 11 Podman machine | DOCUMENTED (koşullu) | Git Bash ile doğrulanmalı |

## Senaryo

Bir geliştirme ekibi, `hello-web`'in kendi sürümünü hazırlamış ve şu mesajla size göndermiş:

> "Image bende çalışıyor, yarın OpenShift'e alıyoruz. Bir göz atar mısın? Not: `ADMIN_PASSWORD`'ü şimdilik image'a koyduk, sonra kaldırırız."

Platform ekibi olarak sizin göreviniz image'ı **yayımlanmadan önce** düzeltmek. Image'ın OpenShift'te rastgele UID ile çalışması, gereksiz araç ve sır içermemesi ve tekrarlanabilir (sabit sürümlü) olması gerekiyor.

### Beklenen doğru durum (kontrol listesi)

Düzeltilmiş image `localhost/m03-challenge:fixed` adını taşımalı ve aşağıdaki **her** ölçütü karşılamalıdır. Uygulamanın davranışı (`app.py`) değiştirilmez; yalnızca `Containerfile` ve build bağlamı düzeltilir.

| # | Ölçüt | Nasıl kontrol edilir (Doğrulama bölümünde hazır komutlar var) |
|---|---|---|
| K1 | Container root olmayan bir kullanıcıyla çalışır | Image'ın `User` alanı boş, `root` veya `0` değil |
| K2 | OpenShift'in rastgele UID'siyle çalışır | `--user 23456:0` ile başlatılan container'da `/` → HTTP `200` |
| K3 | Image küçüktür | Düzeltilmiş image, kötü image'ın boyutunun **üçte birinden** küçük |
| K4 | Image'da sır yoktur | `podman history --no-trunc`, `podman image inspect` ve `/app` içeriğinde parola veya gizli not yok |
| K5 | Taban image sabit sürümlüdür | Her `FROM` satırında `:latest` değil, sürüm tag'i (ör. `:10.3`) |
| K6 | Uygulama çalışır | `/healthz` → `ok...`; `GREETING` varsayılanı `Merhaba` |
| Bonus | İyi uygulamalar | `.containerignore` var; `CMD` JSON biçiminde; son image'da paket yöneticisi yok |

## Adımlar

### Adım 1 — Kurulum

Kötü dosyaları oluşturun ve kötü image'ı build edin:

```bash
mkdir -p ~/m03/challenge
cd ~/m03/challenge
cp ~/m03/hello-web/app.py .
cat > notlar-gizli.txt <<'EOF'
Internal notes - DO NOT SHIP
staging api key: SAHTE-ANAHTAR-0000-not-a-real-key
EOF
cat > Containerfile <<'EOF'
# "It works on my machine" - please review before we ship this to OpenShift
FROM registry.access.redhat.com/ubi10/ubi:latest

RUN dnf install -y python3 procps-ng iproute net-tools iputils less nano wget git gcc
RUN dnf clean all

COPY . /app
WORKDIR /app

ENV GREETING="Merhaba" \
    APP_VERSION="bozuk" \
    ADMIN_PASSWORD="Sup3rGizli-SAHTE"

RUN mkdir -p /app/data

EXPOSE 8080
CMD python3 /app/app.py
EOF
podman build -t localhost/m03-challenge:bad .
```

**Açıklama:** Dosyalar bilerek kötü yazılmıştır. `notlar-gizli.txt` içindeki anahtar ve `ADMIN_PASSWORD` değeri **sahtedir**; gerçek bir sırrı asla bu şekilde (ne lab'da ne işte) kullanmayın. `app.py` LAB-03-04'teki uygulamanın kendisidir.

Kötü image'ın "bende çalışıyor" halini görün:

```bash
podman run -d --name m03-bad -p 8080:8080 localhost/m03-challenge:bad
sleep 1
curl -s http://127.0.0.1:8080/
podman rm -f m03-bad
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; container kimliği kısaltıldı):**

```text
366e59cb8860...
Merhaba
version: bozuk
host: 366e59cb8860
uid: 0 gid: 0
visits: 1
m03-bad
```

Sayfa geliyor. Gerçekten "çalışıyor" (`uid: 0`: root olarak). Sorun başka yerde.

> **Not:** Bu labdaki bütün `curl` komutları `localhost` yerine `127.0.0.1` kullanır. `hello-web` yalnızca IPv4 dinler; rootless Podman'ın `pasta` ağında `localhost` önce IPv6 `::1`'e gider ve boş yanıt alır (LAB-03-03 Adım 2'deki not). Kontrol bloğunda `localhost` yazarsanız K2 `EKSIK (HTTP 000)` ve K6 `EKSIK` verir; image doğru olsa bile.

### Adım 2 — İnceleyin, düzeltin, raporlayın

1. Kötü image'ı **inceleyin** ve kontrol listesindeki (K1–K6) ölçütlerin hangilerini neden karşılamadığını **kanıtıyla** bulun. Her bulgu için bir komut ve onun çıktısından bir satır yeterlidir.
2. `~/m03/challenge/Containerfile`'ı **aynı dosya üzerinde** (ve gerekirse build bağlamını) düzeltin; image'ı `localhost/m03-challenge:fixed` adıyla build edin. Kontrol K5 bu dosyayı okur. Kötü hali raporunuzda karşılaştırmak isterseniz önce bir kopyasını alın: `cp Containerfile Containerfile.bad`.
3. Doğrulama bölümündeki kontrolleri çalıştırın; bütün satırlar `TAMAM` olana kadar düzeltmeye devam edin.
4. `~/m03/challenge/RAPOR.md` dosyasına kısa raporunuzu yazın (Teslim bölümü).

**Yöntem önerisi:** Önce **gözle** (`cat Containerfile`), sonra **araçla** (`podman history --no-trunc`, `podman image inspect`, `podman run --rm IMAGE ls -la /app`), sonra **davranışla** (`podman run --user 23456:0 ...`). Ders notunun 5.9 bölümündeki kontrol listesi ve 12. bölümdeki senaryo size yol gösterir.

> **Kural:** "Çözüm" olarak `chmod 777`, container'ı root olarak çalıştırmaya zorlamak veya kontrolleri değiştirmek kabul edilmez. Ölçütleri **image'ı düzelterek** karşılayın.

### İpuçları

İpuçlarına bakmadan önce en az 5 dakika kendiniz deneyin. Her seviyeyi yalnızca takıldığınızda açın.

<details>
<summary>İpucu seviye 1 — Nereye bakmalı?</summary>

- Kötü `Containerfile`'da en az **yedi** ayrı sorun var. Her satırı ders notu 5.7–5.9'daki kurallarla karşılaştırın.
- `podman history --no-trunc localhost/m03-challenge:bad` çıktısında bir sır görünüyor mu?
- `podman run --rm localhost/m03-challenge:bad ls -la /app` çıktısında image'a girmemesi gereken dosyalar var mı?
- `podman run --rm --user 23456:0 -p 8080:8080 ...` ile başlatıp `/` isteyin.

</details>

<details>
<summary>İpucu seviye 2 — Hangi araçla düzeltmeli?</summary>

- Sır: Ortam değişkeni ve dosya olarak image'a giren her şey kaldırılmalı; gerçek hayatta sır çalışırken verilir (`podman secret`, OpenShift `Secret`). Build bağlamından dosya dışlamak için hangi dosyayı kullanıyordunuz?
- `RUN dnf clean all` ayrı bir satırda neden işe yaramaz? (Katmanlar, ders notu 5.7.)
- Python zaten `ubi10/ubi` image'ında var; `git`, `gcc`, `wget`, `nano` çalışma zamanında gerekiyor mu?
- Rastgele UID sorunu için LAB-03-06'daki `chgrp`/`chmod` kalıbı ve `USER`.
- Boyut için LAB-03-06'daki çok aşamalı yöntem veya `ubi-minimal`.

</details>

<details>
<summary>İpucu seviye 3 — Neredeyse çözüm</summary>

- `~/m03/hello-web/Containerfile.v3` bu challenge'ın ölçütlerinin çoğunu zaten karşılar. Onu başlangıç noktası alın ve kötü dosyadaki her sorunun orada nasıl çözüldüğünü raporunuzda eşleştirin.
- Build bağlamına bir `.containerignore` ekleyin ve `COPY . /app` yerine yalnızca gereken dosyayı kopyalayın.
- `ADMIN_PASSWORD` satırını tamamen kaldırın; `FROM` satırlarında `:10.3` kullanın; `CMD`'yi JSON biçimine çevirin.

</details>

## Doğrulama

Düzeltilmiş image'ı build ettikten sonra aşağıdaki bloğun tamamını kopyalayıp çalıştırın. Her satır `TAMAM` veya `EKSIK` yazar.

```bash
cd ~/m03/challenge
BAD=localhost/m03-challenge:bad
FIX=localhost/m03-challenge:fixed

# K1 - non-root user
U=$(podman image inspect --format '{{.Config.User}}' "$FIX")
case "$U" in ""|root|0|0:*|root:*) echo "K1 EKSIK (User='$U')";; *) echo "K1 TAMAM (User=$U)";; esac

# K2 - works with a random UID in group 0
podman rm -f m03-fix-random >/dev/null 2>&1
podman run -d --name m03-fix-random --user 23456:0 -p 8080:8080 "$FIX" >/dev/null
sleep 2
CODE=$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8080/)
[ "$CODE" = "200" ] && echo "K2 TAMAM" || echo "K2 EKSIK (HTTP $CODE)"

# K3 - fixed image smaller than one third of the bad one
SB=$(podman image inspect --format '{{.Size}}' "$BAD")
SF=$(podman image inspect --format '{{.Size}}' "$FIX")
[ "$SF" -lt $((SB / 3)) ] && echo "K3 TAMAM ($SF < $SB/3)" || echo "K3 EKSIK ($SF >= $SB/3)"

# K4 - no secrets in history, env or /app
H=$(podman history --no-trunc --format '{{.CreatedBy}}' "$FIX" | grep -ciE 'password|parola|gizli|secret|api key')
E=$(podman image inspect --format '{{.Config.Env}}' "$FIX" | grep -ciE 'password|secret')
F=$(podman run --rm --user 23456:0 "$FIX" ls -a /app | grep -ciE 'gizli|notlar')
[ "$H$E$F" = "000" ] && echo "K4 TAMAM" || echo "K4 EKSIK (history=$H env=$E files=$F)"

# K5 - pinned base image tags (a file without any FROM line also fails)
FROMS=$(grep -E '^FROM ' Containerfile)
if [ -z "$FROMS" ]; then echo "K5 EKSIK (FROM satiri yok)"
elif echo "$FROMS" | grep -vqE '^FROM [^ ]+:[0-9]+(\.[0-9]+)*( [Aa][Ss] [^ ]+)?$'; then echo "K5 EKSIK"
else echo "K5 TAMAM"; fi

# K6 - application works
curl -s http://127.0.0.1:8080/healthz | grep -q '^ok' && curl -s http://127.0.0.1:8080/ | head -n 1 | grep -q '^Merhaba' && echo "K6 TAMAM" || echo "K6 EKSIK"

podman rm -f m03-fix-random >/dev/null
```

**Açıklama (kontrol bloğunun nasıl çalıştığı):**

- `$( ... )` komut çıktısını değişkene yazar; `[ ... ] && A || B` koşul doğruysa A'yı, değilse B'yi çalıştırır (M01).
- `case "$U" in ...` kullanıcı alanının boş, `root` veya `0` olup olmadığına bakar.
- K3'te `$((SB / 3))` shell'in tam sayı aritmetiğidir; `.Size` bayt cinsindendir.
- K4'te üç sayı (geçmişte, ortam değişkenlerinde ve `/app` içinde eşleşen satır sayısı) yan yana yazılır; üçü de `0` olmalıdır.
- K5'te önce `FROM` satırları `FROMS` değişkenine alınır. Hiç `FROM` satırı yoksa (ör. dosya yanlış dizinde veya boş) `EKSIK` yazar; aksi halde her `FROM` satırının `ad:sürüm` (isteğe bağlı `AS ad`) biçiminde olup olmadığına bakılır. `grep -v` deseni **tutmayan** satırları seçer, `-q` yalnızca bulup bulmadığını bildirir: uymayan bir satır bulunursa `EKSIK` yazar. Bu yüzden önceki bir aşamanın adına dayanan `FROM micro` gibi tag'siz bir satır da `EKSIK` sayılır; LAB-03-06'daki `Containerfile.v3` son aşamada image'ı tam adıyla yazar.
- Bu blok yalnızca okur ve kendi açtığı `m03-fix-random` container'ını siler; başka hiçbir şeye dokunmaz.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; düzeltilmiş image ile):**

```text
K1 TAMAM (User=1001)
K2 TAMAM
K3 TAMAM (122666574 < 480576407/3)
K4 TAMAM
K5 TAMAM
K6 TAMAM
```

Boyutlar sizin çözümünüze göre değişir (provada kötü image 481 MB, üç aşamalı çözüm 123 MB). Bonus maddeleri kendiniz kontrol edin: `ls -a` ile `.containerignore`; `podman image inspect --format '{{.Config.Cmd}}'` çıktısının `[python3 /app/app.py]` olması (shell biçiminde `[/bin/sh -c python3 /app/app.py]` görünür); `podman run --rm "$FIX" bash -c 'command -v dnf microdnf || echo "paket yoneticisi yok"'`.

> **İpucu:** Kontrolü önce **kötü** image ile çalıştırmak isterseniz `FIX=localhost/m03-challenge:bad` yazın (K3 o durumda anlamsızdır). Hangi ölçütlerin `EKSIK` çıktığını görmek iyi bir başlangıçtır.

> **İpucu — aynı kontroller tek komutla:** Kurs reposundaki `scripts/m03/check-image.sh` betiği yukarıdaki K1–K6 kontrollerini aynı komutlar ve aynı koşullarla çalıştırır. `~/m03/challenge` içindeyken (`REPO`, repoyu klonladığınız dizin):
>
> ```bash
> REPO=~/openshift
> bash "$REPO/scripts/m03/check-image.sh" localhost/m03-challenge:fixed
> ```
>
> Betik her ölçüt için `TAMAM`/`EKSIK` yerine `PASS`/`FAIL` yazar, sonda bir özet satırı verir ve yalnızca bütün ölçütler geçerse 0 çıkış koduyla biter. Varsayılan olarak 8080 portunu kullanır; paylaşımlı bir makinede size verilen portu `--port` ile belirtin (ör. `--port 18080`). Seçeneklerin listesi: `bash "$REPO/scripts/m03/check-image.sh" --help`. Labdaki blok gibi kendi açtığı `m03-fix-random` container'ı dışında hiçbir şeyi silmez. Önce bloğu elle çalıştırıp ne yaptığını anlamanız önerilir; betik bunun kısayoludur.

## Teslim: `RAPOR.md`

`~/m03/challenge/RAPOR.md` dosyasına şunları yazın:

1. **Bulgular tablosu:** Her sorun için bir satır: *sorun* — *kanıt (komut + çıktıdan bir satır)* — *risk (tek cümle)* — *düzeltme*.
2. **Kök neden (tek cümle):** Image neden OpenShift'te çalışmayacaktı?
3. **Boyut:** Kötü ve düzeltilmiş image'ın boyutu (`podman images` çıktısından).
4. **Sır hakkında:** Bu image bir registry'ye gönderilmiş olsaydı `ADMIN_PASSWORD` için ne yapmanız gerekirdi? (İpucu: ders notu 5.9, "Silinen sır silinmez".)

> **Uyarı:** Raporda gerçek bir parola, token veya iç ağ bilgisi kullanmayın. Bu labdaki değerler sahtedir; yine de raporda değerin kendisini değil "ENV'de parola var" gibi bir açıklamayı yazmanız yeterlidir.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| K1 `EKSIK` ama `Containerfile`'da `USER` var | `USER` bir ara aşamada kaldı, son aşamada yok | `USER` son `FROM`'dan sonraki bölümde olmalı |
| K2 `EKSIK (HTTP 500)` | Yazılan dizin root grubuna açık değil | `chgrp -R 0` + `chmod -R g=u`, `USER`'dan önce |
| K2 `EKSIK (HTTP 000)` | Container başlamadı | `podman logs m03-fix-random`; build hatası veya `python3` yok |
| K2 `EKSIK (HTTP 000)` ve K6 `EKSIK`, ama container çalışıyor | Kontrol bloğunda `localhost` yazılmış; `curl` IPv6'ya gidip boş yanıt aldı | `http://127.0.0.1:8080/` (Adım 1'deki not) |
| K3 `EKSIK` | Hâlâ büyük taban veya gereksiz paketler | Paket listesini sadeleştirin; çok aşamalı build veya `ubi-minimal` |
| K4 `history` sayısı sıfır değil | `ENV ADMIN_PASSWORD` veya komut satırında sır duruyor | Satırı tamamen kaldırın (yorum satırı yapmak `history`'yi temizler, ama yine de silin) |
| K4 `files` sayısı sıfır değil | `COPY . /app` gizli notu kopyaladı | `.containerignore` ve yalnızca `app.py`'yi kopyalamak |
| K5 `EKSIK` | `FROM ...:latest` veya tag'siz `FROM` | `:10.3` |
| `podman run ... ls` `Permission denied` | `/app` izinleri | K2 ile aynı düzeltme |
| Build `chgrp: Operation not permitted` veriyor | `USER` satırı `RUN`'lardan önce | `USER`'ı sona taşıyın |

## Temizlik

```bash
podman rm -f m03-bad m03-fix-random 2>/dev/null
podman rmi localhost/m03-challenge:bad localhost/m03-challenge:fixed
podman rmi registry.access.redhat.com/ubi10/ubi:latest
podman image prune
```

**Açıklama:** Challenge container'larını ve image'larını siler. Kötü `Containerfile` `ubi:latest`'i çektiği için yerelde `ubi10/ubi:latest` adı oluşmuştur; provada `ubi:10.3` ile aynı image olduğundan `podman rmi` yalnızca bu adı kaldırır (`Untagged:`), `ubi:10.3` yerinde kalır. `podman image prune` yalnızca adsız (`<none>`) ara image'ları siler ve önce `Are you sure you want to continue? [y/N]` diye sorar; `y` yazın (LAB-03-06 Temizlik uyarısı: `-a` kullanmayın).

`~/m03/challenge` dizinini, raporunuzu eğitmeninize teslim ettikten (veya kişisel reponuza kopyaladıktan) sonra silin:

> **Uyarı (yıkıcı işlem):** Aşağıdaki komut raporunuzu da siler.

```bash
rm -rf ~/m03/challenge
```

**Temizliği doğrulama:**

```bash
podman ps -a --filter name=m03-
podman images --format '{{.Repository}}:{{.Tag}}' | grep m03-challenge || echo "challenge image'lari silindi"
```

Beklenen: İlk komut yalnızca başlık; ikinci komut `challenge image'lari silindi`.

**Modülün bütün Podman kaynaklarını kontrol etme:** Kurs reposundaki `scripts/m03/cleanup.sh` betiği adı `m03-` ile başlayan bütün Pod, container ve volume'ları listeler (ör. LAB-03-05'in yerel registry'si `m03-registry` ve onun volume'u `m03-registry-data`, LAB-03-07'nin `m03-pod-data` volume'u). Varsayılan olarak yalnızca listeler, hiçbir şey silmez:

```bash
REPO=~/openshift
bash "$REPO/scripts/m03/cleanup.sh"
```

Listede kalan bir şey varsa silmek için:

```bash
bash "$REPO/scripts/m03/cleanup.sh" --delete
```

**Açıklama:** `--delete` önce listeyi gösterir, sonra onayınızı ister (`y`); onay vermezseniz hiçbir şey silinmez. Betik **image'lara** ve `~/m03` altındaki **dosyalara** dokunmaz; adı `m03-` ile başlamayan hiçbir şeyi silmez.

> **Uyarı (yıkıcı işlem):** `--delete`, listede görünüyorsa `m03-registry-data` volume'unu da siler; yerel registry'ye gönderdiğiniz image'lar gider. Mini projeyi yerel registry ile yapacaksanız bu komutu mini projeden sonra çalıştırın.

**M03'ü tamamen bitirdiyseniz:** Modül boyunca saklanan dosya ve image'ları kaldırın. Mini projeyi ve CAP-00'ı yapacaksanız `~/m03/hello-web` ve `hello-web:v3`'ü saklayın; o durumda yalnızca ilk komutu çalıştırın.

```bash
podman rmi --ignore localhost/hello-web:kotu-sira localhost/hello-web:v-entry localhost/hello-web:v3.1
podman rmi --ignore localhost/hello-web:v1 localhost/hello-web:v2 localhost/hello-web:v3
rm -rf ~/m03/hello-web
```

**Açıklama:** İlk satır challenge'larda oluşabilen deneme image'larını (LAB-03-04 Challenge 1 ve 3, LAB-03-06 Challenge 3) siler. İkinci satır `hello-web` sürümlerini, üçüncüsü uygulama dizinini siler. `--ignore`, yerelde bulunmayan image'lar için hata vermez. Bir image'dan oluşturulmuş container hâlâ duruyorsa `podman rmi` `image used by container` hatası verir; önce yukarıdaki `cleanup.sh` ile container'ları temizleyin.

> **Uyarı (yıkıcı işlem):** `rm -rf ~/m03/hello-web` LAB-03-04 ve LAB-03-06'da yazdığınız dosyaları geri dönüşsüz siler.

## Challenge

Temizlikten **önce** yapın. Kontrol listesinin bütün satırları `TAMAM` olduktan sonra, isteğe bağlı ileri görevler:

1. `FROM` satırlarını tag yerine **digest** ile sabitleyin (LAB-03-02 Adım 7) ve K5 kontrolünün neden artık `EKSIK` dediğini açıklayın. Kontrolü digest'i de kabul edecek şekilde nasıl yazardınız?
2. Düzeltilmiş image'ı `--read-only` ile çalıştırın ve K2'yi yeniden sağlayın (LAB-03-06 Challenge 1).
3. `ADMIN_PASSWORD`'ün uygulamaya gerçekten gerekli olduğunu varsayın: image'a gömmeden, çalışırken `podman secret` ile nasıl verirsiniz? `podman secret create` ve `podman run --secret` belgelerine bakın; sırrın `podman inspect` çıktısında görünmediğini gösterin.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Kurulum ve kötü image build'i ~5 dk (build beklemesinde öğrenciler `Containerfile`'ı okumaya başlasın), inceleme ve düzeltme ~13 dk, rapor ~2 dk. Seviye 3 ipucunu sınıfta 12. dakikadan önce açtırmayın.
- **Beklenen bulgular (cevap anahtarı `instructor/challenge-solutions.md`):** `latest` tag'i; gereksiz paketler; ayrı satırda `dnf clean all`; `COPY .` ile gizli notun kopyalanması (`.containerignore` yok); `ENV` içinde parola; `USER` yok (root); `/app/data` root grubuna yazılabilir değil; shell biçiminde `CMD`. En az yedisini bulan öğrenci tam puan alır.
- **Değerlendirme:** Kontrol bloğunun bütün satırları `TAMAM` + rapordaki kök neden cümlesi. Kök neden cümlesinde "rastgele UID" ve "root grubu" kavramlarının geçmesi beklenir.
- **Takılma noktaları:** `USER`'ı başa yazıp build'de `chgrp` hatası; çok aşamalı build'de `USER`'ı birinci aşamada bırakmak; `.containerignore`'u build bağlamı dışında oluşturmak; sırrı yalnızca "yorum satırı" yapıp bırakmak.
- **Sınıf tartışması (5 dk, lab sonrası):** "Bu image bir registry'ye gitmiş olsaydı parolayı image'dan silmek yeterli olur muydu?" Beklenen cevap: hayır; parola yayımlanmış sayılır, değiştirilmelidir.
- **Paylaşımlı makine:** 8080 portu çakışır; kontrol bloğundaki portu öğrenci başına değiştirin.
- Ayrıntılı zaman planı ve rubric: `instructor/notes.md`, `instructor/rubric.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3 GCP PAYG VM, rootless (prova); sahibin çalıştırması bekleniyor |
| Ürün sürümleri | `podman-6.1.4-1.el10_3`; `ubi10/ubi:latest` (= `10.3`, aynı image kimliği, 2026-12-08); kötü build 96 paket kurdu |
| Kanıt | `evidence/LAB-03-08.md` (VM provası) |
| Açık engeller | Kötü image 481 MB (~20 sn build); üç aşamalı çözüm (123 MB) ve B planı (154 MB) K3 eşiğini geçti; K3 eşiği provadan sonra yarıdan üçte bire (~160 MB) çekildi, böylece tek aşamalı `ubi:10.3` çözümü (220 MB) artık geçmez (prova boyutlarıyla hesap); `history` satırı, `check-image.sh` ve `cleanup.sh` provada çalıştı; kontrol bloğu `127.0.0.1` ile düzeltildi. Kontrol bloğunun Git Bash ve macOS'ta çalışması — doğrulanmalı |

## Kaynaklar

- `podman-history(1)`, `podman-image-inspect(1)`, `podman-build(1)`: <https://docs.podman.io/en/latest/Commands.html> (2026-12-07)
- OpenShift Container Platform 4.22, "Creating images" — genel kılavuz ve "Supporting arbitrary user ids": <https://docs.redhat.com/en/documentation/openshift_container_platform/4.22/html/images/creating-images> (2026-12-07; sayfa yolu doğrulanmalı)
- RHEL 10, "Building, running, and managing containers": <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html-single/building_running_and_managing_containers/index> (2026-12-07)
- UBI 10 paket depoları meta verisi: `https://cdn-ubi.redhat.com/content/public/ubi/dist/ubi10/10/x86_64/baseos/os/` ve `.../appstream/os/` (2026-12-07)
