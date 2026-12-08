# LAB-03-05 — Image'ı Registry'ye Gönderme

Bu labda kendi bilgisayarınızda (veya lab VM'inizde) hesapsız bir yerel registry çalıştırır, `hello-web` image'ını registry adını taşıyacak şekilde etiketleyip gönderir, yerel kopyayı silip registry'den geri çekerek çalıştırırsınız. İsteğe bağlı bölümde aynı işi quay.io'daki kişisel hesabınızla, parolanızı ekrana ve shell geçmişine düşürmeden yaparsınız.

| | |
|---|---|
| **Modül** | M03 — Container Temelleri: Podman |
| **Seviye** | Seviye 0 |
| **Süre** | ~20 dk (quay.io bölümü +10 dk, isteğe bağlı) |
| **Uyumlu ortamlar** | RHEL 10 lab makinesi (ana yol: GCP VM) · kendi Linux bilgisayarınız · macOS / Windows'ta Podman machine |
| **Gerekli yetki** | Normal kullanıcı (rootless Podman). quay.io bölümü için ücretsiz quay.io hesabı. |
| **Öğrenci başına ortam** | Kendi Podman'ı ve kendi yerel registry'si; paylaşımlı makinede 5050 portu çakışır |
| **Doğrulama durumu** | DOCUMENTED · VM provası: kısmen (2026-12-08; yerel registry geçti, quay.io bölümü denenmedi) |

## Amaç

Bu lab sonunda:

- Bir registry'yi container olarak **çalıştırabileceksiniz**.
- Bir image'ı hedef registry'nin adını taşıyacak şekilde **etiketleyip gönderebileceksiniz** (`tag` + `push`).
- Registry'deki depo ve tag'leri **listeleyebilecek**, image'ı registry'den **geri çekip çalıştırabileceksiniz**.
- `podman login` ile kimlik doğrulamanın nerede saklandığını **açıklayabilecek**, parolayı `--password-stdin` ile güvenli **verebileceksiniz**.
- TLS'siz (HTTP) bir registry'ye neden özel bir bayrakla erişildiğini **açıklayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 2 dk · **Uygulama:** 15 dk · **Temizlik:** 3 dk · quay.io (isteğe bağlı): 10 dk
- **Uzun bekleme:** Registry image'ının ilk indirilmesi (küçük bir image; yerelde açılmış boyutu 52,2 MB, amd64, VM provası 2026-12-08).
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-03-04` tamamlandı: `localhost/hello-web:v2` yerelde.
- [ ] M03 ders notunun 5.4 bölümünü (özellikle kimlik bilgisi uyarısını) okudunuz.
- [ ] Ön kontrol:

```bash
podman info --format 'rootless={{.Host.Security.Rootless}} os={{.Host.OS}}'
podman image exists localhost/hello-web:v2 && echo "hello-web:v2 hazir"
podman ps --format '{{.Ports}}' | grep -E ':(5050|8080)->' || echo "5050 ve 8080 bos"
```

Beklenen: `rootless=true os=linux`; `hello-web:v2 hazir`; `5050 ve 8080 bos`. `hello-web:v2` yoksa LAB-03-04 Adım 7'yi tamamlayın.

> **Neden 5000 değil 5050?** Registry yazılımı container içinde 5000 portunu dinler. macOS'un yeni sürümlerinde 5000 portu sistemin bir servisi (AirPlay alıcısı) tarafından kullanılabildiği için ana makinede 5050'yi kullanıyoruz: `-p 5050:5000`.

> **macOS / Windows:** Önce `podman machine start`. Windows'ta Git Bash ve `export MSYS_NO_PATHCONV=1`.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 (GCP VM, yerel VM), rootless | DOCUMENTED · VM provası: geçti (RHEL 10.3 GCP VM, Podman 6.1.4, 2026-12-08; Adım 1–4, challenge) | `hello-web`'e `curl` `127.0.0.1` ile (LAB-03-03 Adım 2'deki not); registry'ye `localhost:5050` sorunsuz |
| Diğer Linux | DOCUMENTED (beklenen uyum) | — |
| macOS (Apple Silicon) Podman machine | DOCUMENTED | `podman push` komutu Podman machine içinde çalışır; `localhost:5050` VM içinde de çözülür (doğrulanmalı). Registry yapılandırma dosyası değiştirilecekse VM içinde değiştirilir. |
| Windows 11 Podman machine | DOCUMENTED (koşullu) | macOS ile aynı; Git Bash'te `read -rs` doğrulanmalı |
| quay.io bölümü | DOCUMENTED (koşullu) | Ücretsiz hesap koşulları, deponun varsayılan görünürlüğü ve CLI parolası yöntemi doğrulanmalı |

## Senaryo

`hello-web` image'ınız şu an yalnızca sizin makinenizde. Bir başka makinenin (ileride bir Kubernetes veya OpenShift cluster'ının) onu çalıştırabilmesi için image'ın bir **registry**'de olması gerekir. Önce hiçbir hesap gerektirmeyen yerel bir registry ile süreci öğreneceksiniz; sonra isteğe bağlı olarak gerçek bir genel registry'ye (quay.io) göndereceksiniz. Seviye 0 bitirme projesi (CAP-00) için quay.io önerilir.

Yerel registry olarak CNCF Distribution projesinin resmî image'ını (`ghcr.io/distribution/distribution`) kullanıyoruz. Bu image GitHub'ın registry'sinden kimlik doğrulamasız çekilir; Docker Hub'daki eşdeğerinin aksine sınıfta hız sınırına takılma riski düşüktür (VM provasında giriş yapmadan çekildi; ghcr.io'nun anonim çekme sınırları doğrulanmalı).

```mermaid
flowchart LR
    L["localhost/hello-web:v2"] -- "podman tag" --> T["localhost:5050/hello-web:v2<br/>(aynı IMAGE ID)"]
    T -- "podman push --tls-verify=false" --> R[("m03-registry<br/>container :5000<br/>ana makine :5050<br/>volume m03-registry-data")]
    R -- "podman pull" --> P["Geri çekilen image"]
    P -- "podman run" --> C["m03-from-registry"]
    T -. "isteğe bağlı: tag + login + push" .-> Q[("quay.io/KULLANICI/hello-web")]
```

Oluşturulacaklar: `m03-registry` container'ı ve `m03-registry-data` volume'u; `localhost:5050/hello-web:v2` tag'i; `m03-from-registry` container'ı; (isteğe bağlı) quay.io'da `hello-web` deposu. Temizlikte yerel registry, volume ve ek tag'ler kaldırılır; quay.io deposu CAP-00 için saklanabilir.

## Adımlar

### Adım 1 — Yerel registry'yi başlatın

```bash
podman run -d --name m03-registry -p 5050:5000 -v m03-registry-data:/var/lib/registry ghcr.io/distribution/distribution:3.1.3
sleep 2
curl -s http://localhost:5050/v2/_catalog
```

**Açıklama:**

- `ghcr.io/distribution/distribution:3.1.3`: registry sunucusu image'ı. Tam ad ve sabit sürüm tag'i (2026-12-07'de en güncel 3.x sürümü; GitHub Container Registry'nin tag listesinden). Image `amd64` ve `arm64` için yayımlanmıştır ve container içinde 5000 portunu dinler (image meta verisi).
- `-v m03-registry-data:/var/lib/registry`: registry'nin image'ları sakladığı dizini adlandırılmış bir volume'a bağlar (LAB-03-03). Registry container'ı silinse bile gönderdiğiniz image'lar kalır.
- `curl http://localhost:5050/v2/_catalog`: registry'nin standart HTTP arayüzüne (Distribution API) "hangi depolar var?" diye sorar. Henüz boştur.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; kısaltılmış):**

```text
Trying to pull ghcr.io/distribution/distribution:3.1.3...
Getting image source signatures
Copying blob sha256:26d748bc7f979b03efaeac56d2dbdf6144976722b895e64cbdf56b5051a0b3ef
...
Writing manifest to image destination
d2bfa186c76d...
{"repositories":[]}
```

> **Not:** Bu registry **HTTP** kullanır, TLS (HTTPS) yoktur ve kimlik doğrulaması istemez. Yalnızca kendi makinenizde öğrenmek içindir; asla internete açık bir yerde böyle çalıştırmayın.

### Adım 2 — Hedef registry'nin adıyla etiketleyin

```bash
podman tag localhost/hello-web:v2 localhost:5050/hello-web:v2
podman images --format '{{.ID}}  {{.Repository}}:{{.Tag}}' | grep 'hello-web:v2'
```

**Açıklama:** `podman push` image'ın **nereye** gideceğini adından okur. `localhost/hello-web:v2` adında registry yoktur ("yerel" işaretidir); `localhost:5050/hello-web:v2` ise "`localhost:5050` adresindeki registry'nin `hello-web` deposu, `v2` tag'i" demektir (ders notu 5.4). `podman tag` kopya oluşturmaz.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
d68c8acb3521  localhost:5050/hello-web:v2
d68c8acb3521  localhost/hello-web:v2
```

Beklenen: İki ad, **aynı** IMAGE ID.

### Adım 3 — Gönderin (push)

Önce bayraksız deneyin:

```bash
podman push localhost:5050/hello-web:v2
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; özetler kısaltıldı):**

```text
Getting image source signatures
Copying blob sha256:44ece297...
Copying blob sha256:90c31ed9...
Copying blob sha256:560c2a81...
Copying blob sha256:8baf9733...
Error: trying to reuse blob sha256:8baf9733346f389768e9f256373685498ca59dbfeaf3ddd78fc63bb67133394e at destination: pinging container registry localhost:5050: Get "https://localhost:5050/v2/": http: server gave HTTP response to HTTPS client
```

**Açıklama:** Podman varsayılan olarak registry'lerle **HTTPS** üzerinden ve sertifikasını doğrulayarak konuşur (M02, TLS). Yerel registry'miz HTTP konuştuğu için bağlantı reddedilir. Bu hatayı görmeniz beklenir; Podman 6.1.4 `localhost:5050` için de bu hatayı verdi. Başka bir sürümde hata almazsanız sorun değil, gönderim zaten başarılı olmuştur.

Şimdi TLS doğrulamasını **yalnızca bu komut için** kapatarak gönderin:

```bash
podman push --tls-verify=false localhost:5050/hello-web:v2
```

**Açıklama:** `--tls-verify=false` HTTP'ye ve doğrulanamayan sertifikalara izin verir. Bunu yalnızca kendi makinenizdeki lab registry'si için kullanın; gerçek bir registry'de TLS hatası alırsanız çözüm doğrulamayı kapatmak değil, sertifika sorununu çözmektir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; özetler kısaltıldı):**

```text
Getting image source signatures
Copying blob sha256:44ece297...
Copying blob sha256:560c2a81...
Copying blob sha256:8baf9733...
Copying blob sha256:90c31ed9...
Copying config sha256:d68c8acb...
Writing manifest to image destination
```

Etkileşimli bir terminalde satırların sonunda bir ilerleme çubuğu ve `done` görürsünüz. Her `Copying blob` satırı bir katmandır (dört katman: UBI tabanı, `RUN dnf`, `COPY`, `RUN mkdir`). Taban katman (`ubi10/ubi`) dahil bütün katmanlar gönderilir, çünkü hedef registry boştur.

**Doğrulama:**

```bash
curl -s http://localhost:5050/v2/_catalog
curl -s http://localhost:5050/v2/hello-web/tags/list
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08):**

```text
{"repositories":["hello-web"]}
{"name":"hello-web","tags":["v2"]}
```

> **Not — Sürekli bayrak yazmamak için:** Bir registry'yi kalıcı olarak "güvensiz" tanımlamak `registries.conf` dosyasıyla yapılır:
>
> ```toml
> [[registry]]
> location = "localhost:5050"
> insecure = true
> ```
>
> Rootless kullanıcı için bu satırlar `~/.config/containers/registries.conf.d/` altında `.conf` uzantılı bir dosyaya konabilir; macOS/Windows'ta dosya Podman machine **içinde** oluşturulmalıdır (`podman machine ssh`). Bu lab bayrakla ilerler; dosyayı oluşturursanız temizlikte silin. VM provasında `~/.config/containers/registries.conf.d/m03-local.conf` dosyası okundu: dosya varken bayraksız `podman push localhost:5050/hello-web:v2` başarılı oldu, silinince HTTPS hatası geri geldi. `~/.config/containers/registries.conf` adında **tam** bir dosya oluşturmayın: o dosya varsa sistemin dosyasının yerine geçer ve diğer ayarlar (kısa ad listesi dahil) kaybolur.

### Adım 4 — Yerel kopyayı silin, registry'den geri çekin

```bash
podman rmi localhost:5050/hello-web:v2 localhost/hello-web:v2
podman images --format '{{.Repository}}:{{.Tag}}' | grep 'hello-web:v2' || echo "v2 yerelde yok"
podman pull --tls-verify=false localhost:5050/hello-web:v2
```

**Açıklama:** İki tag'i silince image'ın son adı da gider ve image yerelden silinir (`hello-web:v2`'den oluşturulmuş bir container kalmışsa `podman rmi` hata verir; önce onu silin). Ardından registry'den geri çekeriz. Bu, başka bir makinenin image'ınızı nasıl aldığının birebir aynısıdır.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; özetler kısaltıldı):**

```text
Untagged: localhost:5050/hello-web:v2
Untagged: localhost/hello-web:v2
Deleted: d68c8acb3521fc22383384b61687f3c690c7db4bf74326a739fbd89e18bd39e7
Deleted: 5bb6dc694d87...
...
v2 yerelde yok
Trying to pull localhost:5050/hello-web:v2...
Getting image source signatures
Copying blob sha256:42844af3...
Copying blob sha256:22bc1717...
Copying blob sha256:0d9bc735...
Copying blob sha256:710bd389...
Copying config sha256:d68c8acb...
Writing manifest to image destination
d68c8acb3521fc22383384b61687f3c690c7db4bf74326a739fbd89e18bd39e7
```

Geri gelen image'ın kimliği (`d68c8acb3521`) silinenle **aynıdır**: içerik değişmedi. Ek `Deleted:` satırları, `v2` build'inin ara image'larıdır. Taban katman ve `v1` ile ortak katmanlar zaten yerelde olduğu için etkileşimli bir terminalde bu satırların bazılarının sonunda `skipped: already exists` görmeniz beklenir (katman paylaşımı; provada betikle çalıştırıldığı için bu ek görünmedi).

Geri gelen image'ı çalıştırın:

```bash
podman run -d --name m03-from-registry -p 8080:8080 localhost:5050/hello-web:v2
sleep 1
curl -s http://127.0.0.1:8080/healthz
```

Beklenen: `ok (v2)`. Registry'ye `localhost:5050` ile, `hello-web`'e `127.0.0.1` ile istek gönderiyoruz: registry iki IP sürümünü de dinler, `hello-web` yalnızca IPv4'ü (LAB-03-03 Adım 2'deki not).

Sonraki lablar `localhost/hello-web:v2` adını kullanır; yerel adı geri verin:

```bash
podman tag localhost:5050/hello-web:v2 localhost/hello-web:v2
```

> **İpucu (Linux):** RHEL'de `container-tools` ile gelen `skopeo`, bir registry'deki image'ı **indirmeden** inceler: `skopeo inspect --tls-verify=false docker://localhost:5050/hello-web:v2`. Registry'ler arası kopyalama (`skopeo copy`) için de kullanılır; OpenShift'in bağlantısız (disconnected) kurulumlarında sık karşılaşacaksınız.

### Adım 5 — (İsteğe bağlı) quay.io'ya gönderin

Bu bölüm ücretsiz bir quay.io hesabı ister. Hesap açmak istemiyorsanız atlayın; mini proje ve CAP-00 yerel registry ile de yapılabilir.

> **Uyarı — Kimlik bilgisi hijyeni:** Bu bölümde bir parola veya token kullanacaksınız. Komut satırına `-p PAROLA` biçiminde **yazmayın**: shell geçmişine (`~/.bash_history`) ve süreç listesine düşer. Ekran paylaşımı veya ekran görüntüsü sırasında parola alanını göstermeyin. Parolayı bir dosyaya, nota veya Git reposuna koymayın.

**5a. Hesap ve depo (tarayıcıda):**

1. <https://quay.io/> adresinde oturum açın. quay.io, Red Hat hesabıyla giriş kullanır (M00'da oluşturduğunuz hesap). İlk girişte bir quay.io kullanıcı adı seçmeniz istenir.
2. **Create New Repository** ile `hello-web` adında bir depo oluşturun ve görünürlüğü **Public** seçin. Red Hat'in belgelerine göre depoyu oluşturmadan doğrudan komut satırından gönderim yaparsanız depo özel (private) olarak oluşturulabilir; quay.io'nun ücretsiz katmanı ise özel depoya izin vermediği için bu gönderim reddedilebilir. Bu yüzden depoyu önce web arayüzünden açık olarak oluşturun (koşullar doğrulanmalı).
3. Komut satırı için bir parola veya token edinin. Red Hat hesabıyla giriş yapan kullanıcıların `podman login` için hesap ayarlarından ayrı bir komut satırı parolası (veya şifrelenmiş parola) oluşturması ya da bir **robot hesabı** kullanması gerekir (yöntem ve menü adları doğrulanmalı). Robot hesabı yalnızca belirli depolara yazma izni verdiği için daha güvenlidir.

**5b. Giriş (parola ekrana ve geçmişe düşmeden):**

En basit güvenli yol, `podman login`'in parolayı kendisinin sormasıdır:

```bash
podman login quay.io
```

**Açıklama:** Kullanıcı adınızı ve parolanızı sorar; parola yazılırken ekranda görünmez. Başarılı olursa `Login Succeeded!` yazar.

Betiklerde ve otomasyonda ise parola standart girdiden verilir:

```bash
read -r -p "quay.io kullanici adi: " QUAY_USER
read -r -s -p "quay.io parolasi/token: " QUAY_TOKEN; echo
printf '%s' "$QUAY_TOKEN" | podman login quay.io --username "$QUAY_USER" --password-stdin
unset QUAY_TOKEN
```

**Açıklama:**

- `read -r -p "..." DEĞİŞKEN` bir istem gösterip girdiyi değişkene yazar. `-s` (silent) yazılanı ekranda göstermez. Sondaki `echo` imleci yeni satıra alır.
- `printf '%s' "$QUAY_TOKEN" | ... --password-stdin` parolayı komut satırına değil, **standart girdiye** verir; böylece süreç listesinde ve shell geçmişinde görünmez.
- `unset QUAY_TOKEN` değişkeni bellekten siler.

**Örnek çıktı:**

```text
quay.io kullanici adi: ogrenci123
quay.io parolasi/token:
Login Succeeded!
```

Kimlik bilginin nereye yazıldığını görün (içeriğini **ekrana basmayın**):

```bash
podman login --get-login quay.io
ls -l "${XDG_RUNTIME_DIR:-$HOME/.config}/containers/auth.json" 2>/dev/null || ls -l ~/.config/containers/auth.json
```

**Açıklama:** `--get-login` yalnızca hangi kullanıcıyla giriş yapıldığını yazar. İkinci komut `auth.json` dosyasının yerini ve iznini gösterir: Linux'ta varsayılan `${XDG_RUNTIME_DIR}/containers/auth.json` (genellikle `/run/user/UID/...`), macOS/Windows'ta `~/.config/containers/auth.json` (ders notu 5.4). Dosyadaki bilgi **şifrelenmemiştir** (base64); bu yüzden `cat` ile açıp ekran paylaşmayın.

**5c. Etiketleyin ve gönderin:**

```bash
podman tag localhost/hello-web:v2 "quay.io/$QUAY_USER/hello-web:v2"
podman push "quay.io/$QUAY_USER/hello-web:v2"
```

**Açıklama:** quay.io gerçek bir HTTPS registry'si olduğu için `--tls-verify=false` **gerekmez ve kullanılmamalıdır**. `podman login quay.io` ile etkileşimli giriş yaptıysanız `QUAY_USER` değişkenini önce `QUAY_USER=kullanici-adiniz` ile tanımlayın.

**5d. Çıkış yapın ve herkese açık mı kontrol edin:**

```bash
podman logout quay.io
podman rmi "quay.io/$QUAY_USER/hello-web:v2"
podman pull "quay.io/$QUAY_USER/hello-web:v2"
```

**Açıklama:** Çıkış yaptıktan sonra image'ı çekebiliyorsanız depo gerçekten herkese açıktır; bir OpenShift cluster'ı da onu kimlik bilgisi olmadan çekebilir. `unauthorized` hatası alırsanız depo özeldir; quay.io web arayüzünde depo ayarlarından görünürlüğü değiştirin.

## Doğrulama

```bash
curl -s http://localhost:5050/v2/hello-web/tags/list
podman ps --filter name=m03-from-registry --format '{{.Names}} {{.Image}} {{.Status}}'
curl -s http://127.0.0.1:8080/healthz
```

| Kontrol | Beklenen |
|---|---|
| Registry tag listesi | `{"name":"hello-web","tags":["v2"]}` |
| Çalışan container | `m03-from-registry localhost:5050/hello-web:v2 Up ...` (image registry'den gelen adla) |
| `healthz` | `ok (v2)` |
| (İsteğe bağlı) quay.io | Çıkış yapılmışken `podman pull quay.io/KULLANICI/hello-web:v2` başarılı |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `http: server gave HTTP response to HTTPS client` | Yerel registry HTTP, Podman HTTPS bekliyor | `--tls-verify=false` (yalnızca yerel lab registry'si) |
| `Error: pasta failed with exit code 1: Listen failed for HOST TCP port */5050: Address already in use` | Port dolu | `podman ps`; başka bir port seçin ve bütün komutlarda değiştirin |
| `Error: ... requested access to the resource is denied` / `unauthorized` (push) | Giriş yapılmadı, yanlış kullanıcı adı veya depo başkasına ait | `podman login`; image adındaki kullanıcı adını kontrol edin |
| `podman push localhost/hello-web:v2` → üç kez `Failed, retrying in 1s ... (1/3)` uyarısı, ardından `Error: trying to reuse blob ... pinging container registry localhost: Get "https://localhost/v2/": dial tcp [::1]:443: connect: connection refused` | Image'ı registry adresi içeren hedef adla etiketlemeden gönderdiniz. Adın ilk parçası (`localhost`) registry adresi olarak yorumlanır; Podman bu yüzden HTTPS'in varsayılan portunda (443) `localhost` adlı bir registry arar ve bulamaz. Image yanlış hedefe gitmeye çalışır, sizin `localhost:5050` registry'nize değil | Önce tam hedef adla etiketleyin (`podman tag localhost/hello-web:v2 localhost:5050/hello-web:v2`), sonra o adı gönderin |
| `Error: localhost:5050/hello-web:yok: image not known` (push) | Etiketlemeyi unuttunuz veya ad yazım hatası | `podman images` ile tam adı kontrol edin |
| `podman rmi` → `image used by container` | Image'dan oluşturulmuş container var | `podman rm -f AD`, sonra `podman rmi` |
| quay.io: `unauthorized` (pull, çıkış yapılmışken) | Depo özel | Web arayüzünden **Public** yapın |
| quay.io girişinde `invalid username/password` | Red Hat hesabının parolası doğrudan kabul edilmiyor | Hesap ayarlarından CLI parolası/token veya robot hesabı (5a.3) |
| `curl .../v2/_catalog` boş dönüyor ama push başarılıydı | Farklı bir registry'ye (başka port) gönderdiniz | Image adındaki portu kontrol edin |

## Temizlik

```bash
podman rm -f m03-from-registry m03-registry
podman volume rm m03-registry-data
podman rmi localhost:5050/hello-web:v2
podman ps -a --filter name=m03-
podman volume ls --filter name=m03-
podman images --format '{{.Repository}}:{{.Tag}}' | grep hello-web
```

**Açıklama:** Registry container'ını ve gönderilen image'ları tutan volume'u siler; `localhost:5050/...` tag'ini kaldırır (image, `localhost/hello-web:v2` adıyla kalır).

> **Uyarı (yıkıcı işlem):** `podman volume rm m03-registry-data` registry'ye gönderdiğiniz her şeyi siler. Mini projeyi yerel registry ile yapacaksanız bu iki satırı mini projeden sonra çalıştırın.

Beklenen: İlk iki liste yalnızca başlık; son komut `localhost/hello-web:v1` ve `localhost/hello-web:v2` (ve isteğe bağlı bölümü yaptıysanız `quay.io/.../hello-web:v2`; bunu `podman rmi` ile silebilirsiniz).

İsteğe bağlı:

- Registry image'ını silmek için: `podman rmi ghcr.io/distribution/distribution:3.1.3`
- `registries.conf.d` altına dosya oluşturduysanız silin.
- quay.io'da oturum açık kalmadığından emin olun: `podman login --get-login quay.io` "not logged in" benzeri bir yanıt vermeli.
- quay.io'daki deponuzu CAP-00 için saklayabilirsiniz; silmek isterseniz web arayüzünden depo ayarlarını kullanın.

## Challenge

1. `hello-web:v1`'i de yerel registry'ye gönderin; registry'nin `hello-web` deposunda iki tag olduğunu gösterin.
2. Registry container'ını **silip aynı volume ile yeniden oluşturun**; image'ların hâlâ orada olduğunu gösterin.
3. `podman save` ile `localhost/hello-web:v2`'yi bir dosyaya aktarın, image'ı silin, dosyadan geri yükleyin. Bu yöntem hangi durumda registry'nin yerini tutar?

**İpucu 1:** Adım 2 ve 3, `v1` ile.
**İpucu 2:** Adım 1'deki `podman run` komutu ve aynı `-v`.
**İpucu 3:** `podman save -o ~/m03/hello-web-v2.tar ...`, `podman load -i ...`. İşiniz bitince `.tar` dosyasını silin.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~5 dk, Adım 3 ~5 dk (HTTPS hatasını bilerek gösterin), Adım 4 ~5 dk; quay.io bölümü ders içinde yalnızca demo olarak, ekranda parola alanı **görünmeden** yapılabilir.
- **Birincil yol:** Yerel registry (hesapsız). quay.io bölümü isteğe bağlıdır ama CAP-00 için önerilir; sınıfta herkese hesap açtırmak zaman alır, ödev olarak verin.
- **Vurgu:** Push hedefi image adından okunur (`podman tag` + `podman push`); `--tls-verify=false` yalnızca lab registry'si içindir; parola asla komut satırına yazılmaz; `auth.json` şifreli değildir.
- **Takılma noktaları:** Tag'lemeden push etmeye çalışma; `localhost/` ile `localhost:5050/` farkını görememe; macOS'ta 5000 portu çakışması (bu yüzden 5050); Red Hat hesabı parolasıyla `podman login quay.io` deneyip reddedilme.
- **Sınıf ağı ve hız sınırı:** Registry image'ı ghcr.io'dan çekilir; sınıfta önceden çekilip `podman save`/`podman load` ile dağıtılabilir.
- **Gizlilik:** Projeksiyonda `podman login` yaparken terminal geçmişini ve `auth.json` içeriğini göstermeyin; demo sonunda `podman logout`.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: kısmen (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3 GCP PAYG VM, rootless (prova; Adım 1–4, Doğrulama, Challenge, Temizlik); sahibin çalıştırması bekleniyor |
| Ürün sürümleri | `podman-6.1.4-1.el10_3`; `ghcr.io/distribution/distribution:3.1.3` (yerelde 52,2 MB, amd64) |
| Kanıt | `evidence/LAB-03-05.md` (VM provası) |
| Açık engeller | Bayraksız push hata metni (6.1.4'te `localhost:5050` için de hata), yanlış hedef adla push hatası, kullanıcı düzeyi `registries.conf.d` ve challenge provada doğrulandı; `hello-web` `curl`'leri `127.0.0.1`'e çevrildi. **Adım 5 (quay.io) hesap gerektirdiği için denenmedi:** ücretsiz hesap koşulları, CLI'dan oluşturulan deponun görünürlüğü, Red Hat hesabıyla CLI parolası yöntemi — doğrulanmalı. Podman machine içinde `localhost:5050`; ghcr.io anonim çekme sınırları; terminalde `skipped: already exists` satırları; Git Bash'te `read -s` — doğrulanmalı |

## Kaynaklar

- `podman-push(1)`, `podman-login(1)` (`--password-stdin`, `--get-login`), `podman-tag(1)`, `podman-save(1)`: <https://docs.podman.io/en/latest/Commands.html> (2026-12-07)
- `containers-auth.json(5)` (dosya yerleri, base64): <https://github.com/containers/container-libs/blob/main/image/docs/containers-auth.json.5.md> (2026-12-07)
- `containers-registries.conf(5)` (`insecure`, `registries.conf.d`): <https://github.com/containers/container-libs/blob/main/image/docs/containers-registries.conf.5.md> (2026-12-07)
- CNCF Distribution (registry sunucusu ve HTTP API): <https://github.com/distribution/distribution> (2026-12-07)
- Red Hat Quay, "Red Hat Quay repository overview" (quay.io depo oluşturma ve görünürlük): <https://docs.redhat.com/en/documentation/red_hat_quay/3/html/about_quay_io/use-quay-create-repo> (2026-12-07)
- quay.io yardım sayfası: <https://access.redhat.com/articles/quayio-help> (2026-12-07; içerik arama sonucu özetinden)
