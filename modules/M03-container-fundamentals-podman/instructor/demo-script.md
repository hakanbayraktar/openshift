# M03 — Demo Senaryosu: Container'ın Geçiciliği ve Root Varsayan Image

Bu dosya, M03'te yapılacak iki ana demonun ve isteğe bağlı bir mimari demosunun adım adım senaryosudur: çalıştırılacak komut, ekranda gösterilecek şey ve o sırada söylenecek söz. Demolar planın "eğitmen notu odağı"ndaki iki fikri uygular.

| | |
|---|---|
| **Süre** | Demo A ~10 dk (S3, LAB-03-03'ten önce) · Demo B ~8 dk (S6, LAB-03-06'dan önce) · Demo C (isteğe bağlı) ~4 dk (S1 veya S8) |
| **Ortam** | Eğitmenin RHEL 10 makinesi (ör. GCP VM), rootless Podman, SSH ile bağlı terminal. Demo C için ayrıca macOS/Windows'ta Podman machine. |
| **Yetki** | Normal kullanıcı; `sudo` gerekmez |
| **Hazırlık** | Bkz. "Demodan önce" |
| **Durum** | DOCUMENTED · Demo A ve B, RHEL 10.3 GCP VM'de prova edildi (rootless Podman 6.1.4, 2026-12-08); Demo C prova edilmedi (macOS/Windows gerekir) |

Demo nesnelerinin adı `m03-demo-` ile başlar. Böylece öğrenci lablarının `m03-` adlarıyla karışmaz ama `scripts/m03/cleanup.sh` ders sonunda unutulanları da listeler. Demo portları **8091–8093** ve **8095–8096**'dır; lablardaki 8080–8083 ve 5050 ile çakışmaz.

---

## Demodan önce (ders başlamadan)

- [ ] Terminal yazı boyutunu büyütün; kişisel bildirimleri kapatın. Projeksiyonda kullanıcı adınız ve makine adınız istemde görünüyorsa sorun değil; genel IP, GCP proje kimliği, `auth.json` içeriği **görünmemeli**.
- [ ] Önceki provadan kalan nesne yok:

```bash
podman ps -a --filter name=m03-demo- --format '{{.Names}}'
podman volume ls --filter name=m03-demo- --format '{{.Name}}'
podman ps --format '{{.Names}} {{.Ports}}' | grep -E ':(809[1-6])->' || echo "demo portlari bos"
```

  Beklenen: ilk iki komut boş, sonuncusu `demo portlari bos`. Değilse "Demodan sonra temizlik" bölümünü çalıştırın.

- [ ] Image'lar önceden çekilmiş (demo sırasında indirme beklemesi olmasın):

```bash
podman pull registry.access.redhat.com/ubi10/httpd-24:10.3
podman pull registry.access.redhat.com/ubi10/ubi:10.3
podman image exists localhost/hello-web:v1 && echo "hello-web:v1 hazir"
```

  `hello-web:v1` yoksa LAB-03-04 Adım 1–4'ü kendi makinenizde yapın (`~/m03/hello-web`). Demo B bu image'ı kullanır.

- [ ] Demo B'nin sonunda göstermek isterseniz `localhost/hello-web:v3` de hazır olsun (LAB-03-06 Adım 4–5). Ders öncesi bu build'i yapmanız zaten gerekir: çok aşamalı yöntem RHEL 10.3 GCP VM provasında çalıştı; sizin ortamınızda başarısızsa sınıfa doğrudan B planını vereceksiniz (`notes.md` bölüm 6).
- [ ] İkinci bir terminal (veya `tmux` bölmesi) açık olsun; Demo A'da `podman logs -f` için isteğe bağlı.

---

## Demo A — "Container silinince ne kalır?" (~10 dk, S3)

**Amaç:** Container'ın yazılabilir katmanının geçici olduğunu ve volume'un veriyi nasıl kalıcı kıldığını, öğrenciler LAB-03-03'ü yapmadan önce tek bir hikâyede göstermek. LAB-03-01 Adım 7d ve LAB-03-03 Adım 4–5 bu demonun öğrenci versiyonudur.

### A0 — Soruyu sorun (30 sn)

**Söyleyin:** "Bir container'ın içine dosya yazdım. Container'ı durdurup başlatırsam dosya durur mu? Silip aynı komutla yeniden oluşturursam?" İki soruya el kaldırarak oy toplayın; sonucu tahtaya yazın.

### A1 — Aynı image'dan üç container (1,5 dk)

```bash
for n in 1 2 3; do
  podman run -d --name m03-demo-web$n -p 809$n:8080 registry.access.redhat.com/ubi10/httpd-24:10.3
done
podman ps --filter name=m03-demo- --format 'table {{.Names}}\t{{.Ports}}\t{{.Status}}'
```

**Söyleyin:** "Tek image, üç container. Her biri kendi yazılabilir katmanıyla, kendi ağ namespace'iyle başladı. İçeride üçü de 8080'i dinliyor; çakışma yok, çünkü ana makinede farklı portlara yayımladım: 8091, 8092, 8093."

**Sınıfa sorun:** "Diskte bu image'dan kaç kopya var?" (Beklenen: bir; katmanlar paylaşılır, her container'ın yalnızca ince bir yazılabilir katmanı vardır.)

### A2 — Yalnızca ikincisinde dosya değiştirin (1,5 dk)

```bash
podman exec m03-demo-web2 bash -c 'echo "<h1>Yalnizca web2 - demo</h1>" > /var/www/html/index.html'
for n in 1 2 3; do echo "web$n: $(curl -s -o /dev/null -w '%{http_code}' http://localhost:809$n/)"; done
curl -s http://localhost:8092/
```

**Gösterin:** `web1: 403`, `web2: 200`, `web3: 403` ve web2'nin sayfası.

**Söyleyin:** "403, Apache'nin boş belge dizininde verdiği test yanıtı; sunucu çalışıyor. Değişiklik yalnızca web2'nin yazılabilir katmanında. Image değişmedi; diğer iki container hiçbir şey görmüyor." (403 davranışı VM provasında doğrulandı: `web1: 403`, `web2: 200`, `web3: 403`.)

> **Not (eğitmen):** Demo A'da `localhost` kullanılabilir, çünkü Apache hem IPv4 hem IPv6 dinler. Demo B'deki `hello-web` yalnızca IPv4 dinler; orada `127.0.0.1` yazılır (`localhost` ile `curl` boş döner, çıkış kodu `56`; LAB-03-03 Adım 2'deki not).

### A3 — Durdur ve başlat: veri durur (1 dk)

```bash
podman stop -t 2 m03-demo-web2
podman start m03-demo-web2
sleep 1
curl -s http://localhost:8092/
```

**Gösterin:** Sayfa hâlâ orada.

**Söyleyin:** "Durdurmak container'ı silmez. Yazılabilir katman diskte bekliyor. Tahtadaki ilk sorunun cevabı: durur."

### A4 — Sil ve aynı komutla yeniden oluştur: veri gider (1,5 dk)

```bash
podman rm -f m03-demo-web2
podman run -d --name m03-demo-web2 -p 8092:8080 registry.access.redhat.com/ubi10/httpd-24:10.3
sleep 1
curl -s -o /dev/null -w 'web2: %{http_code}\n' http://localhost:8092/
```

**Gösterin:** `web2: 403`.

**Söyleyin:** "Aynı ad, aynı komut, ama **yeni** bir container. Image'ın temiz halinden başladı. Kubernetes'te Pod'lar her gün silinip yeniden oluşturulur: bir Deployment güncellendiğinde, bir node bakıma girdiğinde. Container'ın içine yazdığınız her şey o an gider."

**Sınıfa sorun:** "Bir veritabanını böyle çalıştırsaydınız ne olurdu?" (Beklenen: her yeniden oluşturmada veri kaybolur.)

### A5 — Volume ile kalıcı kılın (3 dk)

```bash
podman rm -f m03-demo-web2
podman volume create m03-demo-html
podman run -d --name m03-demo-web2 -p 8092:8080 -v m03-demo-html:/var/www/html registry.access.redhat.com/ubi10/httpd-24:10.3
sleep 1
podman exec m03-demo-web2 bash -c 'echo "<h1>Volume uzerinde - demo</h1>" > /var/www/html/index.html'
curl -s http://localhost:8092/
podman rm -f m03-demo-web2
podman run -d --name m03-demo-web2 -p 8092:8080 -v m03-demo-html:/var/www/html registry.access.redhat.com/ubi10/httpd-24:10.3
sleep 1
curl -s http://localhost:8092/
podman volume inspect --format '{{.Mountpoint}}' m03-demo-html
```

**Gösterin:** Container silinip yeniden oluşturulduktan sonra sayfa **duruyor**; son satır volume'un diskteki yeri.

**Söyleyin:** "Veri artık container'ın katmanında değil, Podman'ın yönettiği volume'da. Container gelip geçiyor, volume kalıyor. OpenShift'teki karşılığı kalıcı birim talebi, yani `PersistentVolumeClaim`; M07'de göreceksiniz."

**Not (eğitmen):** `httpd-24` UID 1001 ile çalışır. Boş adlandırılmış volume ilk bağlandığında Podman image'daki `/var/www/html`'in içeriğini ve iznini volume'a kopyalar; bu yüzden 1001 yazabilir (VM provasında volume içindeki dizin `drwxr-xr-x 1001 0`, `exec` adımı sorunsuz). `exec` adımında `Permission denied` alırsanız yedek plan tablosuna bakın.

### A6 — Kapanış (30 sn)

**Söyleyin:** "Tahtadaki cevaplar: durdur-başlat veriyi korur, sil-yeniden oluştur korumaz; kalıcı veri volume'a. Şimdi aynısını LAB-03-03'te kendiniz yapacaksınız; orada bir de ana makinedeki bir dizini bağlayacağız ve SELinux'la tanışacaksınız."

```bash
podman rm -f m03-demo-web1 m03-demo-web2 m03-demo-web3
podman volume rm m03-demo-html
```

---

## Demo B — "Bende çalışıyor": root varsayan image ve `--user 12345:0` (~8 dk, S6)

**Amaç:** OpenShift'in container'ı rastgele bir UID ile çalıştırmasının root varsayan bir image'ı nasıl bozduğunu cluster olmadan göstermek. LAB-03-06 Adım 2'de öğrenciler aynı arızayı kendileri üretip düzeltir; demo arızayı gösterir, **düzeltmeyi göstermez** (yalnızca ipucu verir).

### B0 — Hikâye (30 sn)

**Söyleyin:** "LAB-03-04'te yazdığımız `hello-web:v1`'i bir ekip OpenShift'e koydu. Pod çalışıyor, sağlık kontrolü yeşil, ama ana sayfa 500 veriyor. Ekip 'OpenShift bozuk' diyor. Cluster'a hiç dokunmadan bakalım."

### B1 — Yerelde "çalışıyor" (1 dk)

```bash
podman run -d --name m03-demo-v1 -p 8095:8080 localhost/hello-web:v1
sleep 1
curl -s http://127.0.0.1:8095/
```

**Gösterin:** `uid: 0 gid: 0` ve `visits: 1`.

**Söyleyin:** "Her şey yolunda. Ama `uid: 0`: uygulama container içinde root. Rootless Podman'da bu root ana makinede ben oluyorum; yani makinem korunuyor. Peki container'ın kendisi?"

### B2 — OpenShift gibi çalıştırın (2 dk)

```bash
podman run -d --name m03-demo-v1-random --user 12345:0 -p 8096:8080 localhost/hello-web:v1
sleep 1
curl -s -w 'HTTP %{http_code}\n' http://127.0.0.1:8096/
curl -s http://127.0.0.1:8096/healthz
podman logs --tail 3 m03-demo-v1-random
```

**Gösterin:** `error: cannot write to /app/data: Permission denied`, `HTTP 500`, `/healthz` → `ok`, logdaki `cannot write visit counter: [Errno 13] Permission denied` satırı ve onu izleyen `"GET / HTTP/1.1" 500` satırı. (`--tail 2` yalnızca son iki erişim satırını gösterir; hata satırı üçüncü sıradadır.)

**Söyleyin:** "`--user 12345:0`: UID 12345, grup 0. OpenShift de tam olarak bunu yapar: image'daki kullanıcıyı değil, projeye ayrılmış aralıktan rastgele bir UID'yi kullanır ve grubu 0 yapar. Neden 12345 de 1000680000 değil? Rootless Podman'da yalnızca alt UID aralığımdaki sayıları kullanabiliyorum; image'da tanımlı olmayan herhangi bir UID taklit için yeter."

**Sınıfa sorun:** "Sağlık kontrolü `ok` diyor ama sayfa 500. Pod 'çalışıyor' mu?" (Beklenen: süreç ayakta ama iş yapamıyor; sağlık kontrolünün neyi ölçtüğü önemli. M04'te probe tasarımında dönülecek.)

### B3 — Kanıt: image ne varsayıyor? (2 dk)

```bash
podman image inspect --format 'user=[{{.Config.User}}]' localhost/hello-web:v1
podman exec m03-demo-v1-random id
podman exec m03-demo-v1-random ls -ld /app/data
podman image inspect --format 'user=[{{.Config.User}}]' registry.access.redhat.com/ubi10/httpd-24:10.3
```

**Gösterin:** `user=[]` (boş = root), `uid=12345(12345) gid=0(root)`, `drwxr-xr-x. root root ... /app/data`, ve karşılaştırma için `httpd-24`'te `user=[1001]`.

**Söyleyin:** "Kök neden tek cümle: dizin root'a ait ve grubun yazma hakkı yok; rastgele UID root grubunda ama yazamıyor. Red Hat'in `httpd-24` image'ı ise bu kurala göre hazırlanmış: kullanıcı 1001, yazılan dizinler gruba açık. Labda bu farkı iki satırla kapatacaksınız."

**İpucu (düzeltmeyi göstermeden tahtaya yazın):** `chgrp -R 0 DİZİN && chmod -R g=u DİZİN` ve `USER 1001`. "Hangi sırayla? Neden?" sorusunu labda cevaplatın.

### B4 — Yanlış çözümler (1 dk)

**Söyleyin:** "Şu iki çözüm her ekipten gelir ve ikisi de yanlış: `chmod 777` (herkese yazma; sorunu gizler) ve OpenShift'te container'ın root çalışmasına izin vermek için güvenlik kısıtını gevşetmek (`anyuid`). Doğru çözüm image'ı düzeltmek."

### B5 — (İsteğe bağlı, zaman varsa) düzeltilmiş image (1 dk)

`hello-web:v3` hazırsa ve sınıf LAB-03-06'yı demodan hemen sonra yapacaksa **göstermeyin**; yalnızca sonuçtan söz edin. Lab ödev olarak verilecekse şunu gösterebilirsiniz:

```bash
podman run --rm -d --name m03-demo-v3-random --user 12345:0 -p 8096:8080 localhost/hello-web:v3 2>/dev/null || echo "8096 dolu: once B6'daki temizlik"
```

Port doluysa önce `podman rm -f m03-demo-v1-random`, sonra komutu tekrarlayın ve `curl -s -w 'HTTP %{http_code}\n' http://127.0.0.1:8096/` ile `200` gösterin (VM provasında `HTTP 200`).

### B6 — Temizlik (30 sn)

```bash
podman rm -f m03-demo-v1 m03-demo-v1-random m03-demo-v3-random 2>/dev/null
```

---

## Demo C (isteğe bağlı) — "Container gerçekte nerede çalışıyor?" (~4 dk)

**Ne zaman:** Sınıfta macOS/Windows kullanan öğrenci çoksa S1'de (5.1, "macOS ve Windows'ta neden Podman machine var?") veya S8'de (6, mimari). Eğitmenin Mac'i veya Windows'u gerekir.

```bash
podman machine list
podman info --format 'os={{.Host.OS}} arch={{.Host.Arch}} kernel={{.Host.Kernel}}'
uname -sr
podman run -d --name m03-demo-sleep registry.access.redhat.com/ubi10/ubi:10.3 sleep 300
ps -ef | grep '[s]leep 300' || echo "bu bilgisayarda yok"
podman machine ssh "ps -ef | grep '[s]leep 300'"
podman rm -f -t 0 m03-demo-sleep
```

**Gösterin:** `podman info` Linux çekirdeği bildiriyor, `uname -sr` ise Darwin (veya Windows'ta MINGW/MSYS). `sleep` süreci bilgisayarınızın süreç listesinde **yok**, Podman machine'in içinde **var**.

**Söyleyin:** "Container Linux çekirdeği ister. Mac'te yazdığım `podman` komutu, arka plandaki küçük bir Linux sanal makinesindeki Podman'a gidiyor; container orada çalışıyor. Image'larım da orada. `podman machine rm` dersem hepsi gider."

---

## Bir şey ters giderse (yedek plan)

| Sorun | Ne yapın |
|---|---|
| Demo sırasında image indirmeye başladı (uzun bekleme) | Hazırlık atlanmış. Beklerken README 5.3'teki katman diyagramını anlatın; bir dahaki derste "Demodan önce" listesini uygulayın. |
| A2'de `curl` 403 yerine 200 veya başka bir kod döndü | Sorun değil; önemli olan web2'nin diğerlerinden farklı yanıt vermesi. Gözlemi `field-notes.md`'ye yazın (RHEL 10.3 provasında 403 geldi). |
| B1/B2'de `curl` hiçbir şey yazmıyor | Adres `localhost` yazılmış; `hello-web` yalnızca IPv4 dinliyor. `127.0.0.1` kullanın. |
| A5'te `exec` adımında `Permission denied` | Volume'a kopyalanan izinler 1001'e yazma vermiyor. Demoyu `httpd-24` yerine LAB-03-03'teki gibi `ubi10/ubi:10.3` + `python3 -m http.server` ile yapın (container root çalışır): `podman run -d --name m03-demo-web2 -p 8092:8000 -v m03-demo-html:/srv/site registry.access.redhat.com/ubi10/ubi:10.3 bash -c 'test -f /srv/site/index.html \|\| echo "<h1>Volume - demo</h1>" > /srv/site/index.html; exec python3 -m http.server 8000 --directory /srv/site'`. Gözlemi `field-notes.md`'ye yazın. |
| `address already in use` (8091–8096) | `podman ps --format '{{.Names}} {{.Ports}}'` ile kimin kullandığına bakın; demo portlarını 8191–8196 gibi başka bir aralığa kaydırın (bütün komutlarda). |
| B2'de `500` yerine `200` geldi | `v1` yerine yanlışlıkla `v3` kullanılmış veya `--user` unutulmuş. `podman inspect --format '{{.Config.User}} {{.ImageName}}' m03-demo-v1-random` ile kontrol edin. |
| `hello-web:v1` yok | Demo B'yi aynı mantıkla `ubi10/ubi:10.3` üzerinde yapın: `podman run --rm --user 12345:0 registry.access.redhat.com/ubi10/ubi:10.3 bash -c 'touch /root/x; id'` → `Permission denied` ve `uid=12345`. Hikâye zayıflar ama mesaj aynıdır. |
| Demo C'de `podman machine ssh` çalışmıyor | `podman machine list` ile makinenin çalıştığını doğrulayın; olmazsa README 6'daki Podman machine diyagramı üzerinden anlatın. |
| Projeksiyonda gizli bilgi göründü (ör. `auth.json`, token) | Ekranı hemen kapatın; token ise ilgili hesapta iptal edip yenisini oluşturun. Bu, kursun "sır yayımlanmış sayılır" kuralının canlı örneğidir. |

## Demodan sonra temizlik

```bash
podman rm -f -t 0 m03-demo-web1 m03-demo-web2 m03-demo-web3 m03-demo-v1 m03-demo-v1-random m03-demo-v3-random m03-demo-sleep 2>/dev/null
podman volume rm m03-demo-html 2>/dev/null
podman ps -a --filter name=m03-demo- --format '{{.Names}}'
podman volume ls --filter name=m03-demo- --format '{{.Name}}'
```

Beklenen: son iki komut boş. Image'lar (`httpd-24`, `ubi`, `hello-web:*`) sonraki demolar ve lablar için kalır.
