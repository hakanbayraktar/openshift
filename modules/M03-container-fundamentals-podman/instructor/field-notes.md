# M03 — Öğrenirken Notlarım

Bu dosya, M03'ü öğrenci gözüyle RHEL 10 lab makinemde (GCP, RHEL 10.3 PAYG VM, rootless Podman) ve mümkünse macOS'taki Podman machine'de çalışırken aldığım notlar içindir: takıldığım yerler, beklenmedik çıktılar, ölçtüğüm süreler ve materyalde düzeltilmesi gerekenler. Dosyayı ben doldururum; her madde modül kapanmadan önce materyale işlenir ve "işlendi → hedef" olarak işaretlenir.

> **Not:** Gerçek komut çıktılarını buraya değil, `evidence/LAB-03-NN/` altına koyun; burada yalnızca bağlantısını verin. Kaydetmeden önce şunları temizleyin:
>
> - `auth.json` içeriği, parola, token, quay.io robot hesabı bilgisi → **hiçbir zaman kaydedilmez** (ne buraya ne `evidence/`'a)
> - GCP proje kimliği, VM adı, genel/harici IP adresleri → `<PROJE_ID>`, `<VM_ADI>`, `<GENEL_IP>`
> - Kullanıcı adı (istemde, `id`, `ps`, `ls -l`, `/etc/subuid` çıktılarında) → `<KULLANICI>`
> - quay.io kullanıcı adı isteğe bağlı olarak `<QUAY_USER>`
>
> Container kimlikleri, image kimlikleri, digest'ler, `/etc/subuid` aralık sayıları ve özel adresler (`10.x`, `10.88.x`) kalabilir.

---

## Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih | |
| Lab makinesi | (ör. GCP VM, bölge, makine türü / kendi Linux / macOS Podman machine) |
| İşletim sistemi | `cat /etc/redhat-release`: · `uname -r`: · `uname -m`: |
| Depolar | `sudo dnf repolist` (RHUI depo adları; `subscription-manager` kaydı yok): |
| Podman ve bileşenler | `podman --version`: · `rpm -q podman containers-common crun passt buildah skopeo`: |
| `podman info` özeti | `podman info --format 'rootless={{.Host.Security.Rootless}} cgroup={{.Host.CgroupsVersion}} runtime={{.Host.OCIRuntime.Name}} net={{.Host.NetworkBackend}}'`: |
| Kullanıcı türü | `grep -q "^$(id -un):" /etc/passwd && echo yerel \|\| echo "yerel degil (OS Login?)"`: |
| Alt UID/GID | `grep "^$(id -un):" /etc/subuid /etc/subgid` (aralık; kullanıcı adını temizleyin): · elle ekledim mi? (README 3.2 `tee` yöntemi): |
| SELinux | `getenforce`: |
| `short-name-mode` | `grep -rh 'short-name-mode' /etc/containers/ /usr/share/containers/ 2>/dev/null`: |
| macOS Podman machine (varsa) | `podman --version`: · `podman machine list` (VM TYPE sütunu): · `podman info --format '{{.Host.Arch}}'`: |
| Ağ ortamı | (ev / ofis / kurumsal proxy var mı / GCP) |

## Ölçtüğüm süreler

| Lab / iş | Planlanan | Ölçülen | Bekleme (çekme, build) | Not |
|---|---|---|---|---|
| README okuma (1–16) | 180 dk (teori) | | | |
| Ortak ön kontrol (README 3.2) | 5 dk | | `container-tools` kurulumu: | |
| LAB-03-01 | 30 dk | | `ubi` + `httpd-24` ilk çekme: | |
| LAB-03-02 | 25 dk | | `ubi-minimal` + `ubi-micro` çekme: | |
| LAB-03-03 | 35 dk | | — | |
| LAB-03-04 | 40 dk | | `v1` build (dnf): · `v2` build (önbellek): | |
| LAB-03-05 | 20 dk | | registry image çekme: · push: | quay.io bölümü (+10 dk): |
| LAB-03-06 | 25 dk | | `v3` build (çok aşamalı): | B planı gerekti mi? |
| LAB-03-07 | 20 dk | | — | |
| LAB-03-08 | 20 dk | | kötü image build: · düzeltilmiş build: | |
| Challenge'lar (toplam) | ~80 dk | | | Hangileri: |
| Mini proje | — | | quay.io push: | |
| Demo A provası | ~10 dk | | | |
| Demo B provası | ~8 dk | | | |
| macOS Podman machine turu (varsa) | — | | | Hangi lablar: |

## Image boyutları (gerçek değerler)

LAB-03-06 ve LAB-03-08'de "yaklaşık" bırakılan boyutlar. `podman images` (SIZE) ve `podman image inspect --format '{{.Size}}'` (bayt) değerlerini yazın.

| Image | amd64 (GCP) | arm64 (Mac) | Not |
|---|---|---|---|
| `ubi10/ubi:10.3` | | | README 5.9: ~220 MB |
| `ubi10/ubi-minimal:10.3` | | | ~88 MB |
| `ubi10/ubi-micro:10.3` | | | ~24 MB |
| `ubi10/httpd-24:10.3` | | | ~285 MB |
| `localhost/hello-web:v1` | | | |
| `localhost/hello-web:v3` (üç aşamalı) | | | |
| `localhost/hello-web:v3` (B planı, `ubi-minimal`) | | | |
| `localhost/m03-challenge:bad` | | | |
| `localhost/m03-challenge:fixed` | | | K3: fixed < bad/2 mi? |

## Takıldığım yerler

| # | Lab / adım | Ne oldu? | Nasıl çözdüm? | İşlendi → hedef |
|---|---|---|---|---|
| 1 | | | | |

## Beklenmedik çıktılar ve hatalar

| # | Lab / adım | Komut | Beklenen | Gördüğüm (özet; tam çıktı `evidence/`) | İşlendi → hedef |
|---|---|---|---|---|---|
| 1 | | | | | |

## "Keşke baştan söylenseydi" dediklerim

- 

## Aklıma gelen sorular

- 

## Malzemede düzeltilmesi gerekenler

| # | Dosya / bölüm | Sorun | Önerilen düzeltme | İşlendi → hedef |
|---|---|---|---|---|
| 1 | | | | |

---

## Gerçek çıktıyla değiştirilecek örnek çıktılar

Labları çalıştırdıktan sonra aşağıdaki "Örnek çıktı" bloklarının yerine (temizlenmiş) gerçek çıktı konabilir. Kanıt dosyasının yolunu sağ sütuna yazın; materyal güncellenirken blok başlığı "Örnek çıktı"dan "Gerçek çıktı (RHEL 10.3, tarih)" biçimine çevrilir.

| # | Yer | Blok | Kanıt dosyası |
|---|---|---|---|
| 1 | README 3.2 | ön kontrol (`podman --version`, `podman info`, `/etc/subuid`) | |
| 2 | README 9 | `podman system df` | |
| 3 | LAB-03-01 Adım 2–7 | `pull`, `ps -a`, `exec id`, `logs`, `inspect`, `top`, `stop` uyarısı, ad çakışması | |
| 4 | LAB-03-02 Adım 1–7 | `images`, `search --list-tags`, `image inspect`, `history`, digest | |
| 5 | LAB-03-03 Adım 2–6 | ters port `curl` çıkış kodu, `--env-file`, volume, SELinux reddi, `ls -Z` | |
| 6 | LAB-03-04 Adım 4–7 | build çıktısı (`STEP n/8`, `Using cache`), `curl`, `ls -la /app`, `stop` süresi | |
| 7 | LAB-03-05 Adım 1–4 | registry, bayraksız push hatası, push, `_catalog`, pull | |
| 8 | LAB-03-06 Adım 1–7 | `uid_map`, `--user 12345:0` → 500, port 80 hatası, `v3` build, boyut tablosu | |
| 9 | LAB-03-07 Adım 1–6 | `pod ps`, infra container, probe logu, `kube generate` YAML, `kube play` adları | |
| 10 | LAB-03-08 | kötü image kontrol çıktısı, düzeltilmiş image `check-image.sh` çıktısı | |
| 11 | `challenge-solutions.md` | challenge çıktıları (özellikle 6.2 Yol 3, 7.3, 8.7 Görev 3) | |

---

## Çalıştırırken kontrol edilecek "doğrulanmalı" maddeleri

Materyalde "doğrulanmalı" diye işaretlenen ve gerçek bir çalıştırmada kolayca gözlemlenebilecek maddeler. Gözleminizi sağ sütuna yazın; materyal buna göre güncellenir.

> **Not:** Bu listedeki maddelerin çoğu RHEL 10.3 GCP VM provasında (2026-12-08) gözlendi ve materyale işlendi; sonuçlar `evidence/LAB-03-01.md` … `LAB-03-08.md` dosyalarındadır. Provada **gözlenmeyenler:** 3 (OS Login; prova kullanıcısı yereldi), 6 (`container-tools` kurulu değildi, yalnızca `podman`), 9, 14 ve 26 (macOS), 11 (`host.containers.internal`), 20'nin Skopeo kısmı, 27 (quay.io), 28. Kendi gözleminizi sağ sütuna yine yazın; provayla farklıysa materyal sizin gözleminize göre güncellenir. Provada çıkan yeni bir madde: ana makineden `hello-web` ve Python sunucularına `localhost` yerine `127.0.0.1` ile bağlanmak gerekiyor (README 5.6 notu).

### Ortam ve sürüm

| # | Madde | Nerede | Nasıl kontrol | Gözlemim |
|---|---|---|---|---|
| 1 | RHEL 10.3'teki Podman sürümü (6.1.x bekleniyor; kaynak bir RHEL türevinin sürüm notları) | README 3.2, 7 | `podman --version`; `rpm -q podman` | |
| 2 | `short-name-mode` değeri (`enforcing` bekleniyor) ve dağıtım yapılandırmasının `/usr/share/containers`'a taşınmış olması | README 5.4, 7 | README 5.4'teki `grep -rh` komutu; `ls /usr/share/containers /etc/containers` | |
| 3 | GCP OS Login kullanıcısında `/etc/subuid` satırı var mı; `usermod --add-subuids` hata metni; `tee` + `podman system migrate` yöntemi çalışıyor mu | README 3.2, 11 | README 3.2 kutusu | |
| 4 | GCP PAYG (RHUI) makinesinde build içindeki `dnf`'in yalnızca UBI depolarını kullanması | README 5.9 notu, LAB-03-04 | `v1` build çıktısındaki depo adları (`Red Hat Universal Base Image 10 ...`) | |
| 5 | `crun` varsayılan ve tek runtime; `runtime=crun` | README 6 | ön kontrol | |
| 6 | `container-tools` meta paketinin RHEL 10.3'teki içeriği (`podman`, `buildah`, `skopeo`) | README 3.2 | `dnf info container-tools`; `rpm -q buildah skopeo` | |

### Rootless, ağ ve portlar

| # | Madde | Nerede | Nasıl kontrol | Gözlemim |
|---|---|---|---|---|
| 7 | 1024 altı port için `pasta` hata metninin tam hali | README 5.8, 11; LAB-03-06 Adım 3 | `podman run -d --name m03-port80 -p 80:8080 localhost/hello-web:v1` | |
| 8 | Kullanıcı tanımlı köprü ağında `rootlessport` hata metni (isteğe bağlı) | README 5.8 | `podman network create m03-net` ile aynı deneme; sonra `podman network rm m03-net` | |
| 9 | macOS Podman machine'de `-p 80:8080` davranışı | LAB-03-06 Adım 3 | aynı komut, Mac'te | |
| 10 | Log satırlarındaki istemci adresi (`pasta` kaynak adresi koruması) | LAB-03-01 Adım 5b, LAB-03-04 Adım 5 | `podman logs` | |
| 11 | `host.containers.internal` adının rootless `pasta` kipinde ana makineye çözülmesi | README 11 | `podman run --rm registry.access.redhat.com/ubi10/ubi:10.3 getent hosts host.containers.internal` | |
| 12 | Aralık dışı `--user 1000680000` hata metni | LAB-03-06 Sık Hatalar | `podman run --rm --user 1000680000 registry.access.redhat.com/ubi10/ubi:10.3 id` | |
| 13 | `--user 12345:0` için Podman'ın `/etc/passwd`'e `12345(12345)` satırı eklemesi | README 5.8, LAB-03-06 Adım 2 | `podman exec ... id` | |
| 14 | `podman unshare`'in uzak (macOS/Windows) kullanımdaki hata metni | LAB-03-06 Adım 1 | Mac'te `podman unshare id` | |
| 15 | `podman top` `HUSER` değerinin subuid başlangıcı + 1000 olması (UID 1001 için) | LAB-03-01 Adım 5c, challenge 3 | `podman top m03-web pid user huser args` | |

### Image ve registry

| # | Madde | Nerede | Nasıl kontrol | Gözlemim |
|---|---|---|---|---|
| 16 | `httpd-24` boş belge dizininde `403` döndürüyor mu; `exec id` kullanıcı adı (`default`?) | LAB-03-01 Adım 4–5 | lab komutları | |
| 17 | `podman stop` uyarı satırının metni (`StopSignal SIGTERM failed ...`) | LAB-03-01 Adım 7a | lab komutu | |
| 18 | `podman search --list-tags --limit` davranışı ve çıktı biçimi; `ubi-minimal`'da `10.x` tag sayısı | LAB-03-02 Adım 2, challenge 3 | lab komutu | |
| 19 | `podman history` `CREATED BY` biçimi; `RepoDigests` içeriği (iki digest?) | LAB-03-02 Adım 6–7 | lab komutları | |
| 20 | `podman manifest inspect` ile uzak manifest okuma; `skopeo inspect --raw \| sha256sum`'ın registry digest'iyle aynı olması | LAB-03-02 challenge 4 | `challenge-solutions.md` 2 | |
| 21 | `podman images --sort size` sıralama yönü | LAB-03-02 challenge 1 | komut | |
| 22 | Build çıktı biçimi (`STEP n/8`, `--> Using cache`); çok aşamalıda `[1/3]` önekleri | LAB-03-04 Adım 4, 7; LAB-03-06 Adım 5 | build çıktıları | |
| 23 | `ghcr.io/distribution/distribution:3.1.3` boyutu; ghcr.io anonim çekme | LAB-03-05 Adım 1 | `podman images` | |
| 24 | Bayraksız push hata metni; `localhost` için özel davranış var mı | LAB-03-05 Adım 3 | lab komutu | |
| 25 | Kullanıcı düzeyi `~/.config/containers/registries.conf.d/*.conf` dosyasının okunması | LAB-03-05 Adım 3 notu | dosyayı oluşturup bayraksız push; sonra dosyayı silin | |
| 26 | Podman machine içinde `localhost:5050` push'u (macOS) | LAB-03-05 | Mac'te Adım 1–4 | |
| 27 | quay.io koşulları: ücretsiz hesap, CLI'dan oluşturulan deponun görünürlüğü, Red Hat hesabıyla CLI parolası / robot hesabı menü adları | LAB-03-05 Adım 5 | quay.io web arayüzü | |
| 28 | `podman save -m` çok image'lı arşiv ve `podman load`; `podman pull --arch` aynı tag'in üzerine yazıyor mu | `notes.md` 6.2 | komutlar | |

### Çok aşamalı build ve RPM veritabanı

| # | Madde | Nerede | Nasıl kontrol | Gözlemim |
|---|---|---|---|---|
| 29 | Üç aşamalı `ubi-micro` build'inin UBI 10.3'te çalışması (`COPY --from=micro`, `--releasever=/`, `--setopt=reposdir`, GPG) | README 5.9, LAB-03-06 Adım 4–5 | `podman build -f Containerfile.v3 -t localhost/hello-web:v3 .` | |
| 30 | Son image'daki RPM veritabanının `ubi-micro` paketlerini de içermesi | README 5.9, LAB-03-06 | Aşağıdaki "RPM veritabanı kontrolü" bloğu | |
| 31 | `Installed:` listesinde `bash`/`glibc`'nin olmaması (micro'da zaten var) | LAB-03-06 Adım 5 | build çıktısı | |
| 32 | B planı (`Containerfile.v3-minimal`) build'i ve boyutu | LAB-03-06 Adım 5 | `podman build -f "$REPO/applications/hello-web/Containerfile.v3-minimal" -t localhost/hello-web:v3 .` | |
| 33 | `ubi-micro`'da `basename`, `tr`, `ls` bulunması | `challenge-solutions.md` 6.2 | `podman run --rm registry.access.redhat.com/ubi10/ubi-micro:10.3 bash -c 'command -v basename tr ls'` | |

**RPM veritabanı kontrolü (madde 30):** `ubi-micro`'da `rpm` komutu yoktur; image'ların dosya sistemini `rpm` olan tam `ubi` container'ına salt okunur bağlayıp `rpm -qa --root` ile okuyun:

```bash
podman run --rm --mount type=image,source=registry.access.redhat.com/ubi10/ubi-micro:10.3,target=/micro registry.access.redhat.com/ubi10/ubi:10.3 rpm -qa --root /micro --qf '%{NAME}\n' | sort > ~/m03/rpms-micro.txt
podman run --rm --mount type=image,source=localhost/hello-web:v3,target=/v3 registry.access.redhat.com/ubi10/ubi:10.3 rpm -qa --root /v3 --qf '%{NAME}\n' | sort > ~/m03/rpms-v3.txt
wc -l ~/m03/rpms-micro.txt ~/m03/rpms-v3.txt
comm -23 ~/m03/rpms-micro.txt ~/m03/rpms-v3.txt
grep -x python3 ~/m03/rpms-v3.txt
```

**Açıklama:** `--mount type=image,source=IMAGE,target=YOL` bir image'ın dosya sistemini container içinde bir dizine bağlar (varsayılan salt okunur). `rpm -qa --root YOL` o dizindeki RPM veritabanını okur; `--qf '%{NAME}\n'` yalnızca paket adlarını yazar (sürüm farkları karşılaştırmayı bozmasın). `comm -23` yalnızca birinci dosyada olan satırları yazar. **Beklenen:** `comm` hiçbir şey yazmaz (micro'nun bütün paketleri `v3`'ün veritabanında da var), `v3` listesi daha uzun ve `grep` `python3` yazar. `--mount type=image`'ın rootless Podman'da çalışmaması halinde alternatif: `podman unshare sh -c 'm=$(podman image mount localhost/hello-web:v3); rpm -qa --root "$m" --qf "%{NAME}\n" | sort; podman image unmount localhost/hello-web:v3'` (ana makinede `rpm` gerekir; RHEL'de vardır). İşiniz bitince `rm -f ~/m03/rpms-*.txt`.

### Volume, SELinux, bind mount

| # | Madde | Nerede | Nasıl kontrol | Gözlemim |
|---|---|---|---|---|
| 34 | Ters port yazımında `curl` çıkış kodu (`52` / `56`) | LAB-03-03 Adım 2 | lab komutu | |
| 35 | SELinux reddinde Python sunucusunun döndürdüğü sayfa; `ls -Z` etiket metni (`container_file_t:s0:cX,cY`) | LAB-03-03 Adım 6 | lab komutları | |
| 36 | macOS'ta `:Z` davranışı (Podman 6, libkrun): `lsetxattr` hatası var mı | README 5.6, LAB-03-03 Adım 6b | Mac'te lab komutu | |
| 37 | Podman machine'de varsayılan paylaşılan dizinler (macOS'ta ev dizini) | README 5.6 | `podman machine inspect` (mount bilgisi) | |
| 38 | Adlandırılmış volume'u iki container'ın aynı anda kullanması; boş volume'a image içeriği ve izinlerinin kopyalanması (UID 1001 yazabiliyor mu) | LAB-03-03 challenge 2, LAB-03-07 challenge 3, Demo A | `challenge-solutions.md` 3, 7; `demo-script.md` A5 | |
| 39 | `podman volume prune`'un Podman 6'da yalnızca adsız volume'ları silmesi | README 7, 9 | yalnızca `podman volume prune --help` çıktısını okuyun; **çalıştırmayın** | |
| 40 | `--read-only` ile `/tmp`, `/var/tmp`, `/run` tmpfs'leri; `--tmpfs` varsayılan izin modu | `challenge-solutions.md` 6.1 | `podman run --rm --read-only --tmpfs /app/data localhost/hello-web:v3 ls -ld /app/data /tmp` | |

### Pod ve Kubernetes YAML

| # | Madde | Nerede | Nasıl kontrol | Gözlemim |
|---|---|---|---|---|
| 41 | Infra image adı (`localhost/podman-pause:...`) ve sürüm biçimi; çekilmediği, yerelde oluşturulduğu | LAB-03-07 Adım 1 | `podman ps -a --pod` | |
| 42 | Pod içinde makine adı (UTS) paylaşımının varsayılan olması (`host: m03-pod`) | LAB-03-07 Adım 3–4 | lab komutları | |
| 43 | `kube generate` çıktısının biçimi (alan sırası, `args`/`command`, etiketler); `--service` ile Service türü (`NodePort`) | LAB-03-07 Adım 5, challenge 2 | lab komutu | |
| 44 | `kube play` ile oluşan container adları (`m03-pod-m03-pod-web`); `kube play --replace` | LAB-03-07 Adım 6, challenge 1 | lab komutları | |
| 45 | `--pod` ile birlikte `-p` verildiğinde hata metni | LAB-03-07 Sık Hatalar | `podman run -d --pod m03-pod -p 9999:8080 --name m03-x localhost/hello-web:v3` | |

### LAB-03-08 ve betikler

| # | Madde | Nerede | Nasıl kontrol | Gözlemim |
|---|---|---|---|---|
| 46 | Kötü image build süresi ve boyutu; K3 eşiğinin üç aşamalı ve B planı çözümlerinde sağlanması; tek aşamalı `ubi:10.3` çözümünün K3'te kalması | LAB-03-08, `challenge-solutions.md` 8.4 | boyut tablosu | |
| 47 | Kontrol bloğunun kötü image ile çıktısı (`history=1 env=1 files=1`?); taban image geçmişinde K4 desenine uyan satır var mı | `challenge-solutions.md` 8.1 | `FIX=localhost/m03-challenge:bad` ile blok | |
| 48 | Shell biçimindeki `CMD`'de PID 1'in ne olduğu (`/proc/1/comm`) | `challenge-solutions.md` 8.1 not | `podman exec m03-bad cat /proc/1/comm` | |
| 49 | `scripts/m03/check-image.sh` ve `scripts/m03/cleanup.sh`'ın gerçek Podman ile çalışması (yalnızca statik kontrol yapıldı); macOS `bash` 3.2'de lab kontrol bloğu | LAB-03-08 | betikler ve blok | |
| 50 | `podman secret` `type=env` sırrının `podman inspect` çıktısında görünmemesi | `challenge-solutions.md` 8.7 Görev 3 | komutlar | |

### Windows / Git Bash (varsa)

| # | Madde | Nerede | Nasıl kontrol | Gözlemim |
|---|---|---|---|---|
| 51 | Git Bash'ten `podman` çağrısı, `MSYS_NO_PATHCONV=1` etkisi, here-document blokları, `sed -i.bak`, `read -s` | README 3.3; LAB-03-03, 04, 05 | ilgili adımlar | |
| 52 | Bind mount yol yazımı (`/c/Users/...`) ve `:Z` | LAB-03-03 Adım 6 | lab komutu | |
| 53 | WSL2 içindeki RHEL'de rootless Podman | README 3.1, 3.3 | ön kontrol | |
