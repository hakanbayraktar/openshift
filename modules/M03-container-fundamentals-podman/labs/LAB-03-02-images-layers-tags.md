# LAB-03-02 — Image, Katman, Tag ve Registry'de Arama

Bu labda bir registry'deki tag'leri listeler, aynı ailenin üç farklı boyuttaki image'ını indirip karşılaştırır, bir image'a ikinci bir tag verir, image'ın meta verisini ve katmanlarını inceler, digest'i okuyup bir container'ı digest ile başlatırsınız.

| | |
|---|---|
| **Modül** | M03 — Container Temelleri: Podman |
| **Seviye** | Seviye 0 |
| **Süre** | ~25 dk |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol: GCP VM) · kendi Linux bilgisayarınız · macOS / Windows'ta Podman machine |
| **Gerekli yetki** | Normal kullanıcı (rootless Podman) |
| **Öğrenci başına ortam** | Kendi Podman'ı |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## Amaç

Bu lab sonunda:

- Bir image adını registry, depo ve tag parçalarına **ayırabileceksiniz**.
- Bir registry deposundaki tag'leri **listeleyebilecek** ve image **çekebileceksiniz**.
- Bir image'a ek tag **verebilecek** ve iki tag'in aynı image'ı gösterdiğini IMAGE ID ile **doğrulayabileceksiniz**.
- `podman image inspect` ve `podman history` ile image'ın meta verisini ve katmanlarını **inceleyebileceksiniz**.
- Tag ile digest farkını **açıklayabilecek**, bir image'ı digest ile **çalıştırabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** 20 dk · **Temizlik:** 3 dk + challenge (isteğe bağlı) 10 dk
- **Uzun bekleme:** Adım 3'te iki küçük image (~35 MB ve ~8 MB sıkıştırılmış) indirilir.
- Zaman daralırsa Adım 6 (digest) atlanabilir; eğitmeniniz söyleyecektir.
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-03-01` tamamlandı (`ubi10/ubi:10.3` ve `ubi10/httpd-24:10.3` yerelde).
- [ ] M03 ders notunun 5.3 ve 5.4 bölümlerini okudunuz.
- [ ] Ön kontrol:

```bash
podman info --format 'rootless={{.Host.Security.Rootless}} os={{.Host.OS}}'
podman images --format '{{.Repository}}:{{.Tag}}' | grep ubi10
```

Beklenen: `rootless=true os=linux`; listede en az `registry.access.redhat.com/ubi10/ubi:10.3`. `httpd-24`'ü sildiyseniz Adım 5'te yeniden indirilir.

> **macOS / Windows:** Önce `podman machine start`. Windows'ta Git Bash ve `export MSYS_NO_PATHCONV=1` (ders notu 3.3).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 (GCP VM, yerel VM), rootless | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, Podman 6.1.4, 2026-12-08) | Yok |
| Diğer Linux | DOCUMENTED (beklenen uyum) | Eski Podman sürümlerinde `podman search --list-tags` çıktı biçimi farklı olabilir |
| macOS (Apple Silicon) Podman machine | DOCUMENTED | `arm64` image'lar iner; boyutlar ve digest'ler amd64'ten farklıdır |
| Windows 11 Podman machine | DOCUMENTED (koşullu) | Git Bash ile doğrulanmalı |

## Senaryo

Ekibiniz yeni bir uygulama için taban image seçecek. Seçenekler Red Hat'in UBI 10 ailesindeki üç image: standart (`ubi`), küçültülmüş (`ubi-minimal`) ve en küçük (`ubi-micro`). Sizden hangi sürümlerin bulunduğunu, boyutlarını, içeriklerini ve "hangi sürümü kullandığımızı nasıl kesinleştiririz?" sorusunun cevabını çıkarmanız isteniyor.

```mermaid
flowchart LR
    R[("registry.access.redhat.com")] -- "search --list-tags" --> T["Tag listesi<br/>10.0 … 10.3, latest"]
    R -- "pull :10.3" --> L["Yerel image'lar"]
    L -- "tag" --> N["localhost/benim-ubi:deneme<br/>(aynı IMAGE ID)"]
    L -- "inspect / history" --> M["Meta veri ve katmanlar"]
    R -- "run @sha256:..." --> D["Digest ile container"]
```

Oluşturulacaklar: yerel `ubi10/ubi-minimal:10.3`, `ubi10/ubi-micro:10.3`, `ubi10/ubi:latest` image'ları ve `localhost/benim-ubi:deneme` tag'i. Temizlikte ek tag'ler kaldırılır; `ubi-minimal` ve `ubi-micro` LAB-03-06 için saklanır.

## Adımlar

### Adım 1 — Yereldeki image'lar

```bash
podman images
```

**Açıklama:** Bu kullanıcının yerel image deposundaki image'ları listeler. Sütunlar: `REPOSITORY` (registry + depo yolu), `TAG`, `IMAGE ID` (yerel kimliğin kısaltması), `CREATED` (image'ın oluşturulma zamanı; sizin indirdiğiniz zaman değil), `SIZE` (açılmış, diskteki boyut).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
REPOSITORY                                 TAG         IMAGE ID      CREATED       SIZE
registry.access.redhat.com/ubi10/httpd-24  10.3        b1041e6ecf38  19 hours ago  286 MB
registry.access.redhat.com/ubi10/ubi       10.3        4929566bf3d4  22 hours ago  220 MB
```

Kendi listenizdeki bir satırı parçalarına ayırın (ders notu 5.4): registry `registry.access.redhat.com`, ad alanı `ubi10`, depo `ubi`, tag `10.3`.

### Adım 2 — Registry'de tag'leri listeleyin

```bash
podman search --list-tags --limit 1000 registry.access.redhat.com/ubi10/ubi | grep -E ' (10\.[0-9]+|latest)$'
```

**Açıklama:**

- `podman search --list-tags DEPO` bir registry deposundaki tag'leri listeler; image indirmez.
- `--limit 1000` listelenecek tag sayısının üst sınırıdır. Red Hat her güncellemede zaman damgalı yeni tag'ler (`10.3-1794483856` gibi) yayımladığı için depoda yüzlerce tag vardır.
- `grep -E ' (10\.[0-9]+|latest)$'` yalnızca "ana" tag'leri (`10.0`, `10.1`, …, `latest`) süzer.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
registry.access.redhat.com/ubi10/ubi  10.0
registry.access.redhat.com/ubi10/ubi  10.1
registry.access.redhat.com/ubi10/ubi  10.2
registry.access.redhat.com/ubi10/ubi  10.3
registry.access.redhat.com/ubi10/ubi  latest
```

2026-12-08 itibarıyla `10.0`–`10.3` ve `latest` tag'leri bulunuyordu. Daha sonra çalışıyorsanız listede yeni sürümler olabilir. Depoda bu tarihte 3000'den fazla tag vardı; çoğu imza ve onay kayıtlarıdır (`sha256-...sig`, `sha256-...att`). Liste alfabetik sıralı geldiği için sürüm tag'leri ve `latest` ilk ~330 satırdadır; `--limit 1000` bu yüzden yeterlidir. `--limit` vermezseniz yalnızca ilk 25 tag listelenir.

> **Not:** Bir tag'in yanındaki zaman damgalı tag'ler (`10.3-1794483856`) **değişmeyen** sürüm tag'leridir: aynı içerik, aynı ad. `10.3` ise her güvenlik güncellemesinde yeni bir image'a kayar. "10.3 serisinin en güncel hali" istiyorsanız `10.3`, "tam olarak bu yapı" istiyorsanız zaman damgalı tag veya digest kullanırsınız.

Tarayıcıyla da bakın: <https://catalog.redhat.com/> adresinde `ubi10` arayın. Katalog, her image için açıklamayı, desteklenen mimarileri ve tag'leri gösterir.

> **İpucu:** Anahtar kelimeyle arama (`podman search httpd`) hangi registry'lerde arayacağını `registries.conf`'tan alır ve sonuç registry'nin arama desteğine bağlıdır. Red Hat image'ları için Ecosystem Catalog daha güvenilir bir arama yeridir. `podman search --limit 5 quay.io/podman` gibi registry'yi açıkça yazdığınız aramalar quay.io'da çalışır (VM provasında `quay.io/containers/podman` dahil beş sonuç döndü).

### Adım 3 — Aynı aileden küçük image'ları indirin

```bash
podman pull registry.access.redhat.com/ubi10/ubi-minimal:10.3
podman pull registry.access.redhat.com/ubi10/ubi-micro:10.3
podman images --format 'table {{.Repository}}:{{.Tag}}\t{{.Size}}' | grep -E 'REPOSITORY|ubi10/ubi'
```

**Açıklama:** `podman pull` image'ı yalnızca indirir, container başlatmaz. Son komut `--format 'table ...'` ile yalnızca ad ve boyut sütunlarını içeren bir tablo yazdırır; `\t` sütunlar arasına sekme koyar. `grep` başlık satırını ve UBI satırlarını bırakır.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
REPOSITORY:TAG                                     SIZE
registry.access.redhat.com/ubi10/ubi-minimal:10.3  88 MB
registry.access.redhat.com/ubi10/ubi:10.3          220 MB
registry.access.redhat.com/ubi10/ubi-micro:10.3    24.4 MB
```

Satırlar boyuta göre sıralı gelmez (sıralamayı Challenge 1'de yapacaksınız). Boyutlar amd64 içindir; sizinkiler biraz farklı olabilir, Apple Silicon'da da farklıdır. Fark açık: aynı aile, yaklaşık 9 kat boyut farkı.

Neden bu kadar fark var? İçlerinde ne olduğuna bakın:

```bash
for img in ubi ubi-minimal ubi-micro; do
  echo "== $img"
  podman run --rm "registry.access.redhat.com/ubi10/$img:10.3" bash -c 'for c in dnf microdnf python3 curl; do command -v "$c" >/dev/null && echo "  var: $c" || echo "  yok: $c"; done'
done
```

**Açıklama:** Bir `for` döngüsü (M01) üç image'ın her biri için geçici bir container (`--rm`) başlatır. Container içinde `command -v KOMUT` komut bulunursa yolunu yazar ve başarıyla biter; çıktıyı `/dev/null`'a atıp yalnızca sonuca göre `var` veya `yok` yazdırıyoruz.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
== ubi
  var: dnf
  yok: microdnf
  var: python3
  var: curl
== ubi-minimal
  yok: dnf
  var: microdnf
  yok: python3
  var: curl
== ubi-micro
  yok: dnf
  yok: microdnf
  yok: python3
  yok: curl
```

`ubi-micro`'da paket yöneticisi bile yoktur: içine sonradan paket kuramazsınız, ama saldırgan da kuramaz. Bu bilgileri LAB-03-06'da kullanacaksınız.

### Adım 4 — Ek tag: aynı image, ikinci ad

```bash
podman tag registry.access.redhat.com/ubi10/ubi:10.3 localhost/benim-ubi:deneme
podman images --format '{{.ID}}  {{.Repository}}:{{.Tag}}' | grep -E 'ubi10/ubi:10.3|benim-ubi'
```

**Açıklama:** `podman tag KAYNAK YENİ_AD` var olan bir image'a ikinci bir ad verir. Kopya **oluşturmaz**; disk kullanımı değişmez. `localhost/` öneki "bu ad bir registry'ye ait değil, yerel" demektir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
4929566bf3d4  localhost/benim-ubi:deneme
4929566bf3d4  registry.access.redhat.com/ubi10/ubi:10.3
```

**Doğrulama:** İki satırda **aynı IMAGE ID**. Tag'in bir işaretçi olduğunun kanıtı budur (ders notu 5.3). LAB-03-05'te bir image'ı registry'ye göndermeden önce aynı yöntemle registry adını taşıyan bir tag vereceksiniz.

### Adım 5 — Meta veri: image ne çalıştırır, kim olarak?

```bash
podman image inspect --format 'mimari={{.Architecture}} os={{.Os}} cmd={{.Config.Cmd}} user={{.Config.User}} surum={{index .Labels "version"}}' registry.access.redhat.com/ubi10/ubi:10.3
podman image inspect --format 'entrypoint={{.Config.Entrypoint}} cmd={{.Config.Cmd}} user={{.Config.User}} portlar={{.Config.ExposedPorts}} workdir={{.Config.WorkingDir}}' registry.access.redhat.com/ubi10/httpd-24:10.3
```

**Açıklama:** `podman image inspect` bir image'ın bütün meta verisini JSON olarak verir; `--format` ile istediğimiz alanları seçeriz. `{{index .Labels "version"}}` image'ın `version` etiketini (label) okur. İlk komut taban image'ı, ikincisi uygulama image'ını inceler. `httpd-24` yerelde yoksa Podman önce onu indirmez, hata verir; bu durumda `podman pull registry.access.redhat.com/ubi10/httpd-24:10.3` çalıştırın.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
mimari=amd64 os=linux cmd=[/bin/bash] user= surum=10.3
entrypoint=[container-entrypoint] cmd=[/usr/bin/run-httpd] user=1001 portlar=map[8080/tcp:{} 8443/tcp:{}] workdir=/opt/app-root/src
```

Yorum:

- `ubi`'ın varsayılan komutu `bash`'tir ve `USER` tanımlı değildir (boş = root). Taban image'dır; tek başına bir uygulama çalıştırmaz.
- `httpd-24`'ün `ENTRYPOINT`'i ve `CMD`'si ayrı ayrı tanımlıdır (ders notu 5.7), kullanıcısı `1001`'dir ve 8080/8443 portlarını belgeler (`EXPOSE`). LAB-03-01'de gördüğünüz davranışın kaynağı bu meta veridir.
- Apple Silicon'da `mimari=arm64` görürsünüz.

### Adım 6 — Katmanlar: `podman history`

```bash
podman history registry.access.redhat.com/ubi10/httpd-24:10.3
podman image inspect --format '{{len .RootFS.Layers}} katman' registry.access.redhat.com/ubi10/ubi:10.3
podman image inspect --format '{{len .RootFS.Layers}} katman' registry.access.redhat.com/ubi10/httpd-24:10.3
```

**Açıklama:**

- `podman history` image'ın nasıl oluşturulduğunu en yeni adımdan en eskiye doğru listeler. `CREATED BY` sütunu her adımın yönergesini, `SIZE` o adımın eklediği boyutu gösterir. Boyutu `0 B` olan satırlar yalnızca meta veri değiştiren adımlardır (`ENV`, `LABEL`, `CMD`, `USER`).
- `.RootFS.Layers` image'ın dosya sistemi katmanlarının listesidir; `len` uzunluğunu verir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; `history` kısaltılmış):**

```text
ID            CREATED       CREATED BY                                     SIZE        COMMENT
b1041e6ecf38  19 hours ago  /bin/sh -c #(nop) LABEL "org.opencontainer...  30.7MB
<missing>     19 hours ago  /bin/sh -c #(nop) COPY dir:0b5a44532bf1761...  0B
<missing>     19 hours ago  /bin/sh -c #(nop) CMD ["/usr/bin/run-httpd"]   0B
<missing>     19 hours ago  /bin/sh -c #(nop) USER 1001                    0B
<missing>     19 hours ago  /bin/sh -c /usr/libexec/httpd-prepare && r...  0B
...
<missing>     19 hours ago  /bin/sh -c #(nop) EXPOSE 8443                  0B
<missing>     19 hours ago  /bin/sh -c #(nop) EXPOSE 8080                  0B
...
<missing>     19 hours ago  /bin/sh -c #(nop) LABEL "io.buildah.stage....  0B          FROM registry.access.redhat.com/ubi10/s2i-core:10.3-1796619199
<missing>     26 hours ago  /bin/sh -c #(nop) LABEL "org.opencontainer...  34.5MB
...
<missing>     26 hours ago  /bin/sh -c #(nop) ENV SUMMARY="Base image ...  0B          FROM registry.access.redhat.com/ubi10:10.3-1796317848
<missing>     4 days ago    /bin/sh -c #(nop) LABEL "org.opencontainer...  220MB
<missing>     4 days ago    /bin/sh -c #(nop) CMD ["/bin/bash"]            0B
...
```

```text
1 katman
3 katman
```

`<missing>` bir hata değildir: o ara adımlar ayrı image olarak yerelinizde bulunmaz, yalnızca geçmiş kaydı vardır. Bu image'da paket kuran `RUN` satırlarının boyutu `0B` görünür; çünkü Red Hat her yapı aşamasının değişikliklerini tek bir katmanda toplar ve boyut, aşamanın son satırına (`LABEL "org.opencontainer...`) yazılır. Üç boyutlu satır, üç katmana karşılık gelir: UBI taban (`220MB`), `s2i-core` ara image'ı (`34.5MB`) ve `httpd-24` (`30.7MB`). `COMMENT` sütunundaki `FROM ...` notları, image'ın hangi image üzerine kurulduğunu gösterir.

> **Uyarı:** `podman history --no-trunc` her adımın tam komutunu gösterir. Bir image'ın oluşturulmasında `ENV PAROLA=...` veya komut satırında bir token kullanılmışsa **burada görünür**. LAB-03-08'de bunu bir güvenlik açığı olarak arayacaksınız.

**Katman paylaşımı:** İki image aynı taban katmanını kullanıyorsa o katman diskte bir kez durur. Bunu `.RootFS.Layers` listelerini karşılaştırarak görebilirsiniz:

```bash
podman image inspect --format '{{index .RootFS.Layers 0}}' registry.access.redhat.com/ubi10/ubi:10.3
podman image inspect --format '{{index .RootFS.Layers 0}}' registry.access.redhat.com/ubi10/httpd-24:10.3
```

İlk katmanların özeti aynıysa paylaşılıyordur. 2026-12-08'deki VM provasında bu iki image'ın taban katmanları **farklıydı** (`sha256:8baf9733...` ve `sha256:00b7338f...`): `httpd-24`, `ubi:10.3`'ün daha eski bir yapısı üzerine kurulmuştu (yukarıdaki `history` çıktısında taban satırı `4 days ago`). Yani ikisi de diskte ayrı yer kaplar. LAB-03-04'te kendi image'ınızı `ubi:10.3` üzerine kurduğunuzda taban katmanın paylaşıldığını göreceksiniz.

### Adım 7 — Digest ve `latest` tuzağı

**7a. Digest'i okuyun:**

```bash
podman images --digests --format '{{.Repository}}:{{.Tag}} {{.Digest}}' | grep 'ubi10/ubi:10.3'
podman image inspect --format '{{json .RepoDigests}}' registry.access.redhat.com/ubi10/ubi:10.3
```

**Açıklama:** `--digests` digest sütununu ekler. `RepoDigests`, bu image'ın registry'deki digest'li adlarını listeler. Çok mimarili image'larda bu listede iki farklı digest görürsünüz: biri bütün mimarileri içeren image dizininin (index), diğeri sizin mimarinize ait image'ın digest'i (ders notu 5.3).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; digest'ler kısaltıldı):**

```text
registry.access.redhat.com/ubi10/ubi:10.3 sha256:7985bb8dd16479e7661f067fc612559d9043e7d49febae2298c94929fd305be8
["localhost/benim-ubi@sha256:0463e3a64140...","localhost/benim-ubi@sha256:7985bb8dd164...","registry.access.redhat.com/ubi10/ubi@sha256:0463e3a64140...","registry.access.redhat.com/ubi10/ubi@sha256:7985bb8dd164..."]
```

`podman images --digests` image dizininin digest'ini (`7985bb8d...`) yazar. `0463e3a6...` ise amd64 image'ının kendi digest'idir (`podman manifest inspect registry.access.redhat.com/ubi10/ubi:10.3` çıktısında `amd64` satırının üstünde görünür); Doğrulama bölümündeki `{{.Digest}}` bu değeri verir. `localhost/benim-ubi` satırları Adım 4'teki ek tag'den gelir: aynı image'a verilmiş her ad, aynı digest'lerle listelenir.

**7b. Digest ile çalıştırın:**

```bash
podman run --rm registry.access.redhat.com/ubi10/ubi@sha256:7985bb8dd16479e7661f067fc612559d9043e7d49febae2298c94929fd305be8 cat /etc/redhat-release
```

**Açıklama:** `@sha256:...` biçimi image'ı tag yerine **içerik özetiyle** belirtir. Bu digest, 2026-12-07'de `ubi10/ubi:10.3` tag'inin gösterdiği image dizininin digest'idir (registry API'sinden okundu). Red Hat eski image'ları registry'de tuttuğu sürece bu komut **her zaman aynı** image'ı çalıştırır, `10.3` tag'i yeni bir yapıya kaysa bile. Image yerelde zaten olduğundan yeniden indirilmemesi beklenir; tag yeni bir yapıya kaydıysa ve sizde yeni yapı varsa eski yapı indirilir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
Red Hat Enterprise Linux release 10.3 (Coughlan)
```

Provada image yeniden indirilmedi; digest, yereldeki `10.3` image'ıyla aynıydı.

**7c. `latest` tuzağı:**

```bash
podman pull registry.access.redhat.com/ubi10/ubi:latest
podman images --format '{{.ID}}  {{.Repository}}:{{.Tag}}' | grep 'ubi10/ubi:'
```

**Açıklama:** `latest` tag'ini çekiyoruz. Bugün `latest` ve `10.3` aynı image'ı gösteriyorsa yeni bir image oluşmaz ve iki satırda aynı IMAGE ID görürsünüz. `podman pull` çıktısında `Copying blob sha256:...` satırları yine görünebilir; önemli olan son satırdaki image kimliğinin `10.3` ile aynı olmasıdır.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
4929566bf3d4  registry.access.redhat.com/ubi10/ubi:latest
4929566bf3d4  registry.access.redhat.com/ubi10/ubi:10.3
```

Şimdi düşünün: RHEL 10.4 yayımlandığında `latest` 10.4'e kayar. `FROM ...ubi:latest` yazan bir `Containerfile` aynı gün, hiçbir satırı değişmeden, farklı bir işletim sistemi sürümüyle build olur. "Dün çalışıyordu, bugün build kırıldı" böyle başlar. Bu yüzden kursta her zaman sürüm tag'i (`10.3`) kullanıyoruz.

## Doğrulama

```bash
podman images --format '{{.ID}} {{.Repository}}:{{.Tag}}' | grep -E 'ubi10/ubi:10.3|benim-ubi'
podman history --format '{{.CreatedBy}}' registry.access.redhat.com/ubi10/httpd-24:10.3 | head -n 3
podman image inspect --format '{{.Digest}}' registry.access.redhat.com/ubi10/ubi:10.3
```

| Kontrol | Beklenen |
|---|---|
| İki tag | İki satır, **aynı** IMAGE ID |
| `history` | `#(nop)` ile başlayan yönerge satırları (provada ilk üçü `LABEL`, `COPY`, `COPY`) |
| Digest | `sha256:` ile başlayan bir değer |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `Error: ... reading manifest 10.9 in registry.access.redhat.com/ubi10/ubi: manifest unknown` | Tag yanlış veya yok (ör. `10.9`) | Adım 2'deki gibi tag'leri listeleyin |
| `Error: ... name unknown: Repo not found` | Depo adı yanlış (ör. `ubi10/ubi-mini`) | Catalog'da doğru adı arayın |
| `podman search --list-tags` hiçbir şey göstermiyor | `grep` kalıbı tag biçimine uymadı veya ağ sorunu | `grep` olmadan çalıştırıp ilk satırlara bakın; `curl -sI https://registry.access.redhat.com` |
| `podman image inspect` → `image not known` | Image yerelde yok | Önce `podman pull` |
| `podman rmi` → `Error: image used by ...: image is in use by a container` | Image'dan oluşturulmuş bir container var (durmuş olsa bile) | `podman ps -a --filter ancestor=IMAGE`; container'ı silin |
| `podman rmi` image'ı silmedi, yalnızca "Untagged" yazdı | Image'ın başka tag'leri var | Beklenen davranış; son tag silinince image da silinir |
| `Error: template: ... can't evaluate field config in type interface {}` (veya `field Usr`) ya da `index .Labels "..."` boş satır yazıyor | Alan adı veya etiket adı yanlış yazıldı (büyük-küçük harfe duyarlı) | `podman image inspect IMAGE` ile tam JSON'a bakın |
| Digest ile çalıştırma `manifest unknown` veriyor | Digest yanlış kopyalandı veya registry eski yapıyı kaldırdı | Adım 7a'daki kendi digest'inizi kullanın |

## Temizlik

```bash
podman rmi localhost/benim-ubi:deneme registry.access.redhat.com/ubi10/ubi:latest
podman images --format '{{.Repository}}:{{.Tag}}' | grep -E 'benim-ubi|ubi10/ubi:latest' || echo "ek tag'ler kaldirildi"
```

**Açıklama:** `podman rmi` burada yalnızca **tag'leri** kaldırır (`Untagged: ...`); aynı image `ubi10/ubi:10.3` adıyla kaldığı için silinmez. Ad olarak IMAGE ID verseydiniz Podman image'ın birden fazla tag'i olduğu için hata verirdi: `Error: unable to delete image "4929566b..." by ID with more than one tag ([...]): please force removal`.

Beklenen: `ek tag'ler kaldirildi`.

**Saklananlar:** `ubi10/ubi:10.3`, `ubi10/ubi-minimal:10.3`, `ubi10/ubi-micro:10.3` (LAB-03-04 ve LAB-03-06'da kullanılır), `ubi10/httpd-24:10.3` (LAB-03-07). Bu lab hiçbir container bırakmaz; kontrol için `podman ps -a --filter name=m03-` boş olmalıdır.

## Challenge

1. Yereldeki bütün image'ları **boyuta göre küçükten büyüğe** sıralı, yalnızca ad ve boyut sütunlarıyla listeleyin.
2. `ubi10/httpd-24:10.3` image'ını **çalıştırmadan**, container'ın varsayılan olarak hangi dizinde başlayacağını ve hangi ortam değişkenlerinin tanımlı olduğunu bulun.
3. `ubi10/ubi-minimal` deposunda kaç tane `10.x` biçiminde ana tag bulunduğunu tek bir komut zinciriyle sayın.
4. (İleri) `ubi10/ubi-minimal:latest` ile `ubi10/ubi-minimal:10.3` tag'lerinin registry'de aynı image dizinini gösterip göstermediğini **image indirmeden** bulun.

**İpucu 1:** `podman images --sort size`.
**İpucu 2:** `.Config.WorkingDir` ve `.Config.Env`.
**İpucu 3:** Adım 2'deki komut ve `grep -c`.
**İpucu 4:** `podman manifest inspect REGISTRY/DEPO:TAG` registry'deki manifesti yazdırır; çıktıdaki digest'leri karşılaştırın veya iki çıktıyı `diff` ile kıyaslayın.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–3 ~8 dk (indirme sırasında image adı anatomisini tahtada çizin), Adım 4–5 ~5 dk, Adım 6 ~4 dk, Adım 7 ~5 dk.
- **Atlanabilir:** Zaman daralırsa Adım 7a–7b (digest) atlanabilir; 7c (`latest` tuzağı) kısa ve önemlidir, sözlü anlatın.
- **Vurgu:** Tag bir işaretçidir (Adım 4: aynı IMAGE ID); `latest` "en yeni" demek değildir; `podman history` sır sızdırır (LAB-03-08'in habercisi).
- **Sınıf sorusu:** "`ubi-micro`'da paket yöneticisi yoksa içine nasıl Python koyarız?" Cevabı LAB-03-06'ya bırakın (çok aşamalı build).
- **Takılma noktaları:** Go şablonunda alan adlarını küçük harfle yazma (`.config.user`); `podman rmi`'ye IMAGE ID verip "birden fazla tag" hatası alma; IMAGE ID ile digest'i aynı sanma.
- **Mimari farkı:** Apple Silicon kullanan öğrencilerin boyut ve digest değerleri farklı çıkar; bunu "çok mimarili image" konusunu canlı göstermek için kullanın.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3 GCP PAYG VM, rootless (prova); sahibin çalıştırması bekleniyor |
| Ürün sürümleri | `podman-6.1.4-1.el10_3`; UBI 10 `10.3` image'ları (amd64) |
| Kanıt | `evidence/LAB-03-02.md` (VM provası) |
| Açık engeller | `--list-tags --limit`, quay.io araması, `history` metinleri, `RepoDigests`, `podman manifest inspect` ve challenge provada doğrulandı. Apple Silicon boyut/digest değerleri; Skopeo yolu (Challenge 4 Yol B; VM'de `skopeo` kurulu değildi) — doğrulanmalı |

## Kaynaklar

- `podman-search(1)`, `podman-pull(1)`, `podman-tag(1)`, `podman-image-inspect(1)`, `podman-history(1)`, `podman-rmi(1)`: <https://docs.podman.io/en/latest/Commands.html> (2026-12-07)
- Red Hat Ecosystem Catalog: <https://catalog.redhat.com/> (2026-12-07)
- UBI 10 tag listesi (registry API'si): `https://registry.access.redhat.com/v2/ubi10/ubi/tags/list` (2026-12-07)
- RHEL 10, "Building, running, and managing containers" — UBI image türleri: <https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html-single/building_running_and_managing_containers/index> (2026-12-07)
- OCI Image Specification (image dizini, manifest, digest): <https://github.com/opencontainers/image-spec> (2026-12-07)
