# M03 — Quiz Cevap Anahtarı

Bu belge `quiz.md` sorularının doğru cevaplarını, çeldiricilerin neden yanlış olduğunu, ilgili ders notu bölümünü ve lab adımını verir. **Öğrencilere dağıtılmaz.**

## Hedef kapsama özeti

| Hedef | Sorular |
|---|---|
| H1 — Container/VM farkı, namespace ve cgroup | A1, A2, B5, C1, E1, G5 |
| H2 — Image, katman, tag, digest, registry | A3, A4, B1, D1, E3, G2 |
| H3 — Çalıştırma, durdurma, silme, `exec`, `logs` | A5, C2, D2, E1, E2, F1, F2 |
| H4 — Port, ortam değişkeni, volume | A6, A7, B2, C3, E2, F1 |
| H5 — `Containerfile`, build, önbellek, registry'ye gönderme | A8, A9, D3, E3, E4, E5, G4 |
| H6 — Rootless, root olmayan kullanıcı, boyut ve saldırı yüzeyi | A10, B4, C4, D4, E4, F2, G1, G3, G4 |
| H7 — `podman pod`, Kubernetes YAML, Docker karşılaştırması | B3, D5, E5, G5 |

Her hedef en az dört soruyla ölçülür.

**Soru sayıları:** A 10 çoktan seçmeli · B 5 doğru/yanlış · C 4 kısa cevap · D 5 komut/çıktı okuma · E 5 pratik görev · F 2 sorun giderme · G 5 mülakat = **36**.

**Puanlama önerisi (toplam 76):** A ve B soru başına 1 puan (B'de gerekçe dahil) = 15 · C ve D soru başına 2 puan = 18 · E görev başına 4 puan (komutların doğruluğu 3, yorum 1) = 20 · F soru başına 4 puan = 8 · G soru başına 3 puan (aşağıdaki anahtar noktaların en az üçte ikisi) = 15. Geçme eşiği önerisi: 46 puan (yaklaşık yüzde 60).

> **Not:** Örnek çıktılar temsilidir. Eğitmen, sınıfa vermeden önce pratik görevleri kendi lab makinesinde bir kez çalıştırmalıdır (modül durumu `DOCUMENTED`; komutlar henüz gerçek ortamda doğrulanmadı). Pratik görevleri deneyen öğrenciler için temizlik: `podman rm -f -t 0 m03-sleep m03-vol m03-registry m03-v1-random m03-v3-random m03-ters 2>/dev/null`, `podman pod rm -f m03-pod 2>/dev/null`, `podman volume rm m03-data m03-registry-data 2>/dev/null`.

---

## Bölüm A — Çoktan Seçmeli

**A1. Doğru: b)** Container, çekirdeği ana makineyle paylaşan sıradan bir Linux sürecidir; namespace "neyi görürüm", cgroup "ne kadar kullanırım" sorusunu yönetir. VM'in kendi çekirdeği ve taklit edilmiş donanımı vardır.
Çeldiriciler: a) tersine çevrilmiş; çekirdeği paylaşan container'dır. c) Taklit edilen donanım VM'e aittir. d) Linux container'ı Linux çekirdeği ister; macOS ve Windows'ta bu yüzden Podman machine (küçük bir Linux VM) vardır.
Hedef: H1 · Ders notu 5.1 · LAB-03-01 Adım 3 ve 6.

**A2. Doğru: b)** Bellek ve CPU sınırlarını cgroup uygular; sınır aşılırsa çekirdek süreci sonlandırır (OOM). OpenShift'te Pod `limits` değerleri aynı mekanizmayla uygulanır.
Çeldiriciler: a) PID namespace yalnızca süreç kimliklerini yalıtır. c) Mount namespace dosya sistemi bağlamalarını yalıtır. d) UTS namespace makine adını yalıtır.
Hedef: H1 · Ders notu 5.2 (namespace tablosu, "cgroup: ne kadar kullanabilirim?") · LAB-03-01 Adım 6 (`podman stats --no-stream`).

**A3. Doğru: b)** `registry.access.redhat.com` registry, `ubi10` ad alanı, `ubi` depo, `10.3` tag'dir.
Çeldiriciler: a) Registry sunucunun adresidir (`registry.access.redhat.com`). c) Depo `ubi`'dır; aynı image'ın sürümlerini barındıran addır. d) Tag `:` işaretinden sonra gelir.
Hedef: H2 · Ders notu 5.4 ("Image adının anatomisi") · LAB-03-02 Adım 1.

**A4. Doğru: c)** Digest, image içeriğinden hesaplanan SHA-256 özetidir; içerik bir bayt değişirse digest değişir. Digest ile çekilen image her zaman aynıdır.
Çeldiriciler: a) `latest` "tag yazılmadığında kullanılan ad"dır, yarın başka image'a kayabilir. b) `10.3` de bir tag'dir: her güvenlik güncellemesinde yeni bir image'a kayar (zaman damgalı tag'ler ve digest sabittir). d) `localhost/` yerel bir addır; içerik garantisi vermez.
Hedef: H2 · Ders notu 5.3 ("Tag ve latest tuzağı", "Digest: değişmeyen kimlik") · LAB-03-02 Adım 7.

**A5. Doğru: b)** Container'ın ömrü ana sürecinin ömrüdür. `echo` işini bitirince ana süreç sona erer ve container `Exited (0)` olur; bu bir hata değildir.
Çeldiriciler: a) `Exited (0)` başarıyla bittiğini gösterir; image gayet sağlıklıdır. c) `podman ps` rootless kullanıcının çalışan container'larını listeler; durmuş olanlar için `-a` gerekir. d) `-d` yalnızca arka planda çalıştırır; silmeyi `--rm` yapar ve bu komutta `--rm` yoktur (container `podman ps -a`'da durur).
Hedef: H3 · Ders notu 5.5 ("Ana süreç (PID 1) bitince container biter") · LAB-03-01 Adım 2.

**A6. Doğru: b)** Sıra her zaman "önce ana makine, sonra container"dır: `-p ANA_MAKİNE:CONTAINER`, "dışarıdan içeriye".
Çeldiriciler: a) Yönü ters çevirir. c) Aynı numara değildir; sol ve sağ ayrı portlardır. d) Rastgele port atamasını `-P` yapar (ve yalnızca `EXPOSE` edilen portlar için).
Hedef: H4 · Ders notu 5.6 · LAB-03-03 Adım 2.

**A7. Doğru: c)** Adlandırılmış volume (`-v m03-data:/srv/site`) container silinince silinmez; yeni container aynı volume'u bağlayıp veriyi görür.
Çeldiriciler: a) `-e` ortam değişkeni verir, veri saklamaz. b) `EXPOSE` portu yalnızca belgeler. d) `--rm` container bitince onu **siler**; veriyle ilgisi yoktur (yazılabilir katman yok olur).
Hedef: H4 · Ders notu 5.6 ("Kalıcı veri: volume ve bind mount") · LAB-03-03 Adım 4 ve 5.

**A8. Doğru: b)** `podman run IMAGE KOMUT` yazıldığında `CMD` tamamen yerine geçilir: uygulama başlamaz, `python3 --version` çalışır ve container biter. (Argümanların sona eklenmesi `ENTRYPOINT` davranışıdır.)
Çeldiriciler: a) ve d) `CMD` ezilmediğini varsayar. c) Podman böyle bir hata vermez; komut ezme normal ve desteklenen bir kullanımdır.
Hedef: H5 · Ders notu 5.7 ("ENTRYPOINT ile CMD farkı") · LAB-03-04 Adım 5 ("Komutu ezin").

**A9. Doğru: b)** Bir adım değiştiğinde o adım ve **sonraki bütün adımlar** yeniden çalışır. Sık değişeni (`COPY app.py`) sona, seyrek değişeni (paket kurulumu) başa yazınca `dnf` katmanı `Using cache` ile yeniden kullanılır.
Çeldiriciler: a) `COPY` önce olursa `app.py` her değiştiğinde `dnf install` da baştan çalışır. c) Önbellek bağımsız değil, sıralıdır: değişen adımdan sonrası geçersiz olur. d) Kurulum ve temizlik aynı `RUN`'da olmalıdır (`dnf install ... && dnf clean all`), ama `COPY` ile birleştirmek önbelleği bozar.
Hedef: H5 · Ders notu 5.7 ("Katman önbelleğini verimli kullanmak") · LAB-03-04 Adım 7.

**A10. Doğru: c)** Çok aşamalı build'de `dnf` ve build araçları son image'a girmez; `ubi-micro` (~24 MB) ve içinde paket yöneticisinin olmaması hem boyutu hem saldırı yüzeyini azaltır.
Çeldiriciler: a) `gcc`, `git`, `nano` saldırı yüzeyidir; hata ayıklama araçları image'a değil, gerektiğinde geçici bir container'a konur. b) `latest` tekrarlanabilirliği bozar, boyuta etkisi yoktur. d) `chmod 777` güvenlik açığıdır; doğru çözüm `chgrp -R 0` + `chmod -R g=u`'dur.
Hedef: H6 · Ders notu 5.9 ("Kontrol listesi") · LAB-03-06 Adım 4–7.

---

## Bölüm B — Doğru / Yanlış

**B1. Yanlış.** `latest` yalnızca "tag yazılmadığında kullanılan ad"dır; yeni sürüm çıkınca başka bir image'a kayar. Aynı `Containerfile` ertesi gün farklı bir işletim sistemi sürümüyle build olabilir. Kursta her zaman sürüm tag'i (`10.3`), daha katı durumda digest kullanılır.
Hedef: H2 · Ders notu 5.3 · LAB-03-02 Adım 7c.

**B2. Yanlış.** `EXPOSE` yalnızca "bu uygulama bu portu dinler" diye **belgeler**. Yayımlama her zaman `podman run -p` ile (veya Pod düzeyinde `podman pod create -p` ile) yapılır. (`-P` yalnızca `EXPOSE` edilen portları rastgele ana makine portlarına yayımlar.)
Hedef: H4 · Ders notu 5.6 (Not kutusu) · LAB-03-01 Adım 4 (`8443/tcp` yayımlanmaz).

**B3. Yanlış.** Podman daemon kullanmaz; her `podman` komutu işini yapıp çıkar. Container'ı ayakta tutan, container başına çalışan küçük `conmon` izleyicisidir. "Daemon çöktü, bütün container'lar gitti" durumu Podman'da yoktur (Docker mimarisinde root yetkili `dockerd` vardır).
Hedef: H7 · Ders notu 5.11 ve 6 ("Okuma ipuçları").

**B4. Yanlış.** İki ayrı kavramdır. Rootless Podman **ana makineyi** korur (container'dan kaçan saldırgan yalnızca sizin yetkilerinize sahip olur). `USER` ise container **içindeki** sürecin UID'sini belirler; OpenShift'in rastgele UID'si ve root grubuyla çalışabilmek için image'ın root olmayan bir kullanıcıya ve root grubuna açık dizinlere göre hazırlanması gerekir.
Hedef: H6 · Ders notu 5.8 (iki kavram tablosu) · LAB-03-06 Adım 1–2.

**B5. Doğru.** Container, ana makinenin çekirdeğini paylaşır; image yalnızca kullanıcı alanı dosyalarını (`/etc`, `/usr`, `/bin`) getirir. `cat /etc/os-release` RHEL yazar ama `uname -r` ana makinenin (macOS/Windows'ta Podman machine'in) çekirdeğini gösterir.
Hedef: H1 · Ders notu 5.1 ("`linux-lab` aslında neydi?") · LAB-03-01 Adım 3.

---

## Bölüm C — Kısa Cevap

**C1.**
a) (iki fark yeterli) Çekirdek: VM'in kendi çekirdeği vardır, container ana makinenin çekirdeğini paylaşır. Başlama süresi ve boyut: VM bir işletim sistemi açılışı kadar sürer ve GB düzeyindedir; container bir süreç başlatmak kadar sürer ve MB düzeyindedir. Yalıtım: VM'de donanım sınırıyla güçlü; container'da aynı çekirdek, SELinux/seccomp gibi katmanlarla desteklenir. Yoğunluk: aynı sunucuda container sayısı çok daha fazladır.
b) **Ağ namespace'i**: container'ın kendi ağ arayüzü, IP'si ve kendi `localhost`'u vardır. Container içindeki `localhost` container'ın kendisidir; ana makinedeki veritabanı değil. (Aynı Pod'daki container'lar ise `localhost`'u paylaşır.)
Hedef: H1 · Ders notu 5.1, 5.2 ("Container içindeki localhost").

**C2.**
a) `podman stop` önce ana sürece `SIGTERM` gönderir, 10 saniye içinde kapanmazsa `SIGKILL` gönderir. `sleep` container'da PID 1'dir ve kendi sinyal işleyicisi yoktur; Linux'ta PID 1 böyle bir durumda `SIGTERM`'i görmezden gelir.
b) 137 = 128 + 9: süreç `SIGKILL` (9) ile öldürüldü.
c) `hello-web`, `app.py` içinde `signal.signal(signal.SIGTERM, stop)` ile `SIGTERM`'i yakalar ve düzgün kapanır (çıkış kodu 0); ayrıca `CMD` JSON (exec) biçimindedir, bu yüzden Python PID 1 olur ve sinyali alır.
Hedef: H3 · Ders notu 5.5 (Not — PID 1 ve sinyaller) · LAB-03-01 Adım 7a · LAB-03-04 Adım 6.

**C3.**
a) Adlandırılmış volume'u Podman yönetir (yer: `~/.local/share/containers/storage/volumes/`, rootless), izinleri genellikle sorunsuzdur ve veritabanı verisi gibi veriler için uygundur. Bind mount ana makinedeki **sizin seçtiğiniz** dizindir; geliştirirken kaynak kodu veya yapılandırmayı container'a vermek için uygundur, ama ana makinedeki sahiplik ve SELinux etiketine bağlıdır. (Kaynak bir ad ise volume, `/` veya `./` ile başlayan bir yol ise bind mount.)
b) RHEL'de SELinux açıktır; ev dizinindeki dosyalar `user_home_t` etiketini taşır ve container süreçleri yalnızca container'lar için etiketlenmiş dosyalara erişebilir. Çözüm bağlamanın sonuna `:Z` (yalnızca bu container) veya `:z` (birden fazla container) eklemektir: `-v "$HOME/m03/site":/srv/site:Z`.
c) `/home`, `/etc`, `/usr` gibi sistem dizinlerine veya ev dizininin tamamına. Yalnızca lab için oluşturulmuş alt dizinlere (ör. `~/m03/site`) uygulanır. SELinux'u kapatmak çözüm değildir.
Hedef: H4 · Ders notu 5.6 ("SELinux ve :Z") · LAB-03-03 Adım 5–6.

**C4.**
a) Her `Containerfile` adımı bir katmandır; `rm` sonraki katmanda dosyayı yalnızca gizler, dosya `COPY` katmanında durmaya devam eder. Katmanı dışa aktaran veya image'ı çeken herkes dosyayı okuyabilir.
b) `podman inspect` (container için) ve `podman image inspect` ile; ayrıca `podman history --no-trunc` çıktısında. Image registry'ye gittiyse herkes görebilir.
c) Sırlar image'a **hiç** girmez; çalışırken verilir: Podman'da `podman secret`, OpenShift'te `Secret` kaynağı (M07). Sır image'a bir kez girdiyse image yayımlanmış sayılır ve sır değiştirilir. Ayrıca `.containerignore` ile `COPY . /app`'in yanlışlıkla gizli dosya almasını önleyin.
Hedef: H6 · Ders notu 5.9 ("Silinen sır silinmez") · LAB-03-02 Adım 6 (Uyarı) · LAB-03-08.

---

## Bölüm D — Komut ve Çıktı Okuma

**D1.**
a) `user=1001`: root değil. (Kullanıcı UID 1001 ve root grubu GID 0 ile çalışır; LAB-03-01 Adım 5a'da `uid=1001 gid=0(root)`.)
b) Hayır. `ExposedPorts` yalnızca image'ın `EXPOSE` ile belgelediği portlardır. Ana makineden erişmek için `-p 8443:8443` gibi açıkça yayımlamak gerekir (LAB-03-01'de yalnızca `8080` yayımlandığı için `podman ps`'te `8443/tcp` ayrıca görünür ama ana makineye bağlı değildir).
c) `ENTRYPOINT`, `CMD`, `USER`, `EXPOSE` ve `WORKDIR`.
Hedef: H2 (H5, H6 ile ilişkili) · Ders notu 5.7, 5.8 · LAB-03-02 Adım 5.

**D2.**
a) `m03-web` çalışıyor (`Up`); `http://localhost:8080` adresinden erişilir (`0.0.0.0:8080->8080/tcp`).
b) Hayır. `Exited (0)` ana sürecin (`echo`) 0 çıkış koduyla, yani başarıyla bittiğini gösterir.
c) `Error: cannot remove container ... as it is running ...` hatası alırsınız; çalışan container sormadan silinmez. İki yol: önce `podman stop m03-web`, sonra `podman rm m03-web`; ya da tek adımda `podman rm -f m03-web`.
d) Hayır. `podman start` durmuş container'ı yeniden başlatır; yeni container oluşturmaz (yeni container için `podman run` gerekir ve aynı ad kullanılırsa "container name is already in use" hatası alınır). Ek: `m03-sleep` `Exited (137)`: `SIGKILL` ile sonlandı.
Hedef: H3 · Ders notu 5.5, 11 (belirti tablosu) · LAB-03-01 Adım 2, 7a, 7b.

**D3.**
a) 2. ve 3. adımlar (`RUN dnf install ...` ve `WORKDIR /app`); `FROM` taban katmanı zaten yereldedir.
b) Önbellek **sıralıdır**: 4. adımda (`COPY app.py`) dosya değiştiği için önbellek bozuldu ve o adımdan sonraki **her** adım yeniden çalıştı; 5. adım komutu aynı olsa da yeniden çalışır.
c) `podman build --no-cache ...`; paket deposundaki güncellemeleri almak istediğinizde (önbellekteki eski paket katmanını kullanmak istemediğinizde) gerekir.
Hedef: H5 · Ders notu 5.7 · LAB-03-04 Adım 7.

**D4.**
a) 1000'e, yani sizin kendi UID'nize (`ogrenci`). Container'daki root, ana makinede sizden fazlası değildir; `podman top` çıktısındaki `HUSER 1000` bunu gösterir.
b) 524288–589823 aralığına (65536 UID); bu aralık `/etc/subuid` ve `/etc/subgid` dosyalarında kullanıcınıza ayrılmış alt kullanıcı kimliği aralığıdır (örnek satır: `ogrenci:524288:65536`).
c) Rootless Podman **ana makineyi** korur; ama container'ın **içindeki** uygulama hâlâ root olduğundan uygulamadaki bir açık container içindeki her dosyayı değiştirebilir ve OpenShift'in rastgele UID'siyle uyumlu değildir. İki ayrı kavram: (a) Podman'ı ana makinede kimin çalıştırdığı (rootless); (b) container içindeki sürecin hangi UID ile çalıştığı (`USER`).
Hedef: H6 · Ders notu 5.8 · LAB-03-06 Adım 1.

**D5.**
a) `kind: Pod` tanımlanan nesnenin türünü, `apiVersion: v1` tanımın hangi Kubernetes API sürümüne göre yazıldığını söyler (Pod çekirdek `v1` API'sindedir).
b) İnfra container Podman'a özgüdür (Pod'un namespace'lerini tutar); Kubernetes onu kendisi oluşturur (pause container), bu yüzden YAML'da yoktur. YAML yalnızca uygulama container'larını (`m03-pod-web`, `m03-pod-probe`) listeler.
c) `image: localhost/hello-web:v3`: `localhost/` yalnızca sizin makinenizde oluşturulmuş image'ı işaret eder; cluster bunu göremez. Çözüm: image'ı bir registry'ye göndermek (LAB-03-05) ve satırı registry adresiyle değiştirmek (CAP-00'da yapılacak).
d) `podman kube play ~/m03/m03-pod.yaml` ve `podman kube down ~/m03/m03-pod.yaml`. (Eski sürümlerde `podman generate kube` biçimi vardı; kurs yeni biçimi kullanır.)
Hedef: H7 · Ders notu 5.10 ("Kubernetes YAML'ına ilk bakış") · LAB-03-07 Adım 5–6.

---

## Bölüm E — Pratik Görevler

**E1. (H1, H3) — Aynı süreç, iki görünüm**

```bash
podman run -d --name m03-sleep registry.access.redhat.com/ubi10/ubi:10.3 sleep 600
podman exec m03-sleep cat /proc/1/comm
ps -o pid,user,cmd -p "$(podman inspect --format '{{.State.Pid}}' m03-sleep)"
podman top m03-sleep pid user huser args
podman rm -f -t 0 m03-sleep
```

Beklenen: (1) `sleep`; (2) ana makinede PID 1 **değil**, başka bir PID (ör. 48390) ve kullanıcı **sizin kullanıcınız**; (3) `huser` sütununda ana makinedeki karşılık; (4) container silinir. `-t 0` gerekir çünkü `sleep` PID 1'dir ve `SIGTERM`'i görmezden gelir; `-t 0` durdurma beklemesini sıfırlar ve `SIGKILL` hemen gönderilir (kaybedecek veri yok). macOS/Windows'ta üçüncü komut `podman machine ssh "ps -o pid,user,cmd -p ..."` ile çalıştırılır.
Puanlama: komutlar 3, `-t 0` açıklaması 1.
Hedef: H1 (PID namespace, kullanıcı namespace'i), H3 · LAB-03-01 Adım 6, 7b.

**E2. (H4, H3) — Duyuru sayfası ve kalıcı veri**

```bash
podman volume create m03-data
podman run -d --name m03-vol -p 8080:8000 -e MESAJ="Volume ilk mesaj" -v m03-data:/srv/site registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'test -f /srv/site/index.html || echo "<h1>$MESAJ</h1>" > /srv/site/index.html; exec python3 -m http.server 8000 --directory /srv/site'
podman exec m03-vol bash -c 'echo "<p>Kalici duyuru</p>" >> /srv/site/index.html'
podman rm -f -t 0 m03-vol
podman run -d --name m03-vol -p 8080:8000 -e MESAJ="Bu mesaj gorunmemeli" -v m03-data:/srv/site registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'test -f /srv/site/index.html || echo "<h1>$MESAJ</h1>" > /srv/site/index.html; exec python3 -m http.server 8000 --directory /srv/site'
sleep 1
curl -s http://127.0.0.1:8080/
podman volume inspect --format '{{.Mountpoint}}' m03-data
podman volume rm m03-data
```

Beklenen: (4) `<h1>Volume ilk mesaj</h1>` ve `<p>Kalici duyuru</p>`; dosya volume'da zaten olduğu için `test -f` yeni mesajı yazdırmaz. (5) Rootless'ta `~/.local/share/containers/storage/volumes/m03-data/_data`. (6) `Error: volume m03-data is being used by the following container(s): ...`; kullanımdaki volume silinemez. Önce `podman rm -f -t 0 m03-vol`, sonra `podman volume rm m03-data`.
Önemli: `-v` sol tarafı bir ad olduğu için volume'dur (yol olsaydı bind mount). Port sırası ana makine → container (`8080:8000`).
Puanlama: komutlar 3, (4) ve (6) yorumları 1.
Hedef: H4, H3 · LAB-03-03 Adım 4–5.

**E3. (H2, H5) — Image'ı yerel registry'ye göndermek**

```bash
podman search --list-tags --limit 1000 registry.access.redhat.com/ubi10/ubi | grep -E ' (10\.[0-9]+|latest)$'
podman run -d --name m03-registry -p 5050:5000 -v m03-registry-data:/var/lib/registry ghcr.io/distribution/distribution:3.1.3
podman tag localhost/hello-web:v2 localhost:5050/hello-web:v2
podman push --tls-verify=false localhost:5050/hello-web:v2
curl -s http://localhost:5050/v2/hello-web/tags/list
```

Beklenen: (1) `10.0`–`10.3` ve `latest` (2026-12-07 itibarıyla); (5) `{"name":"hello-web","tags":["v2"]}`. (6) `podman push` hedef registry'yi image adından okur; `localhost/hello-web:v2` adında registry yoktur ("yerel" işaretidir), bu yüzden önce `localhost:5050/...` adını taşıyan bir tag verilir. `podman tag` kopya oluşturmaz; aynı IMAGE ID'ye ikinci bir ad verir. `--tls-verify=false` Podman'ın varsayılan HTTPS beklentisini kapatır; **yalnızca** kendi makinenizdeki, HTTP konuşan lab registry'si için kullanılır. Gerçek bir registry'de TLS hatası alırsanız çözüm doğrulamayı kapatmak değil, sertifika sorununu çözmektir.
Puanlama: komutlar 3, (6) açıklaması 1.
Hedef: H2 (tag listeleme, tag verme), H5 (registry'ye gönderme) · LAB-03-02 Adım 2, 4 · LAB-03-05 Adım 1–3.

**E4. (H6, H5) — OpenShift'in rastgele UID'sini taklit etmek**

```bash
podman run -d --name m03-v1-random --user 12345:0 -p 8081:8080 localhost/hello-web:v1
curl -s -w 'HTTP %{http_code}\n' http://127.0.0.1:8081/
```

(2) Beklenen: `error: cannot write to /app/data: Permission denied` ve `HTTP 500` (uygulama ayakta, `/healthz` çalışır ama sayaç dosyasına yazamaz).

(3) `Containerfile.v3`'te:

```dockerfile
RUN mkdir -p /app/data \
    && chgrp -R 0 /app \
    && chmod -R g=u /app
# ...
USER 1001
```

`USER`, `RUN`'lardan **sonra** gelmelidir; `chgrp` root yetkisi ister (`USER`'ı önce yazarsanız `chgrp: changing group of '/app': Operation not permitted` hatası alınır).

```bash
podman rm -f m03-v1-random
podman build -f Containerfile.v3 -t localhost/hello-web:v3 .
podman run -d --name m03-v3-random --user 12345:0 -p 8081:8080 localhost/hello-web:v3
sleep 1
podman exec m03-v3-random id
curl -s -w 'HTTP %{http_code}\n' http://127.0.0.1:8081/
```

(5) Beklenen: `uid=12345(12345) gid=0(root) groups=0(root)` ve `HTTP 200`. Podman, image'da tanımlı olmayan UID için container başlarken `/etc/passwd`'e adı UID'nin kendisi olan bir satır ekler. (6) Rootless Podman'da container içinde yalnızca kullanıcı namespace'inde eşlenmiş UID'ler kullanılabilir (0 ve `/etc/subuid` aralığı kadarı); `1000680000` gibi aralık dışı bir UID ile container başlamaz. Aralık içinde, image'da tanımlı olmayan herhangi bir UID OpenShift'in davranışını taklit etmeye yeter. (`m03-v1-random` kaldırılmazsa 8081 portu çakışır.)
Puanlama: komutlar ve Containerfile satırları 3, (2)/(5)/(6) yorumları 1.
Hedef: H6, H5 · LAB-03-06 Adım 2, 4–6.

**E5. (H7, H5) — Pod ve Kubernetes YAML'ı**

```bash
podman pod create --name m03-pod -p 8080:8080
podman run -d --pod m03-pod --name m03-pod-web localhost/hello-web:v3
podman run --rm --pod m03-pod registry.access.redhat.com/ubi10/ubi:10.3 curl -s http://localhost:8080/
podman kube generate m03-pod -f ~/m03/m03-pod.yaml
podman pod rm -f m03-pod
podman kube play ~/m03/m03-pod.yaml
podman kube down ~/m03/m03-pod.yaml
```

Beklenen: (3) `hello-web` yanıtı (`Merhaba`, `version: v3`, `uid: 1001 gid: 0`); geçici container Pod'un `localhost`'unu paylaşır. (4) `apiVersion: v1`, `kind: Pod`, iki container (infra yok). (5) Pod, container'larıyla birlikte dosyadan yeniden oluşur (container adları Pod adıyla öneklenir, ör. `m03-pod-m03-pod-web`). `-p` yazılmaz çünkü port yayımlama container'a değil **Pod'a** yapılır (`podman pod create -p`); `--pod` ile birlikte container'a `-p` verilirse `published or exposed ports must be defined when the pod is created` hatası alınır. Pod içindeki container'lar tek bir port alanını paylaşır; ikinci bir `hello-web` 8080'i dinleyemez ve `Exited (1)` ile biter.
Puanlama: komutlar 3, `-p` açıklaması 1.
Hedef: H7, H5 (image'ın registry'ye gitmesi gerektiği notu) · LAB-03-07 Adım 1–6.

---

## Bölüm F — Sorun Giderme Senaryosu

**F1.**
a) `-p 8000:8080` "ana makinenin 8000'i → container'ın **8080**'i" demektir; ama sunucu container içinde **8000**'i dinliyor, 8080'i dinleyen yok. Bağlantı container'a ulaşır ve orada reddedilir/sıfırlanır; `curl` sıfırdan farklı çıkış kodu verir (56; ortama göre 52 olabilir). Container `Up` olduğu için `podman ps` sorunu göstermez.
b) Önce `podman rm -f -t 0 m03-ters`, sonra:

```bash
podman run -d --name m03-site -p 8080:8000 -e MESAJ="Merhaba M03" registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'mkdir -p /srv/site && echo "<h1>$MESAJ</h1>" > /srv/site/index.html && exec python3 -m http.server 8000 --directory /srv/site'
```

c) `-p DIŞARISI:İÇERİSİ`: önce ana makine (sizin `curl`'ün bağlanacağı port), sonra container içindeki port.
d) `podman port m03-site` → `8000/tcp -> 0.0.0.0:8080`; ek olarak `curl -s http://127.0.0.1:8080/`. (Öğrenci `localhost` yazarsa tam puan verin, ama Python sunucusunda `localhost`'un boş döneceğini hatırlatın: README 5.6 notu.)
Hedef: H4, H3 · Ders notu 5.6, 11 · LAB-03-03 Adım 2.

**F2.**
a) Image, uygulamanın yazdığı `/app/data` dizinini yalnızca root'a açmış (`root:root`, `755`); OpenShift container'ı rastgele bir UID ve root grubuyla (GID 0) çalıştırdığı için uygulama bu dizine yazamıyor. Sorun "OpenShift'te" değil image'dadır; `--user 12345:0` ile yerelde de yeniden üretilir.
b) Doğru çözüm image'ı düzeltmektir:

```dockerfile
RUN mkdir -p /app/data && chgrp -R 0 /app && chmod -R g=u /app
USER 1001
```

Düzeltilen image yerelde `--user 12345:0` ile test edilip sonra gönderilir. Mümkünse taban image Red Hat UBI ile değiştirilir.
c) (iki tanesi yeterli) `chmod 777` (herkese yazma hakkı); OpenShift'te güvenlik kısıtlarını gevşetip container'ı root olarak çalıştırmak (`anyuid`); "bizde çalışıyor" diyerek Docker'a geri dönmek; kontrolleri/SELinux'u kapatmak.
d) Genel akış (ders notu bölüm 11): `podman ps -a --filter name=AD` (durum), `podman logs AD` (ilk hata satırı), `podman inspect --format '{{.State.ExitCode}}' AD` (çıkış kodu). Ayrıca `podman inspect --format '{{.Config.Cmd}} {{.Config.User}}' AD` ile komut ve kullanıcı bakılır. Kodlar: `0` iş bitti, `1` uygulama hatası, `125` Podman container'ı oluşturamadı, `126` komut çalıştırılamadı, `127` komut bulunamadı, `137` `SIGKILL`/bellek.
Hedef: H6, H3 · Ders notu 5.8, 11, 12 · LAB-03-06 Adım 2 · LAB-03-08.

---

## Bölüm G — Mülakat Soruları

Aşağıdaki anahtar noktaların en az üçte ikisi (G başına 3 puan için) sözlü/yazılı cevapta bulunmalıdır.

**G1. Rootless ve rootful (H6)**
Anahtar noktalar:
- Rootless: `podman` komutlarını `sudo`'suz, kendi kullanıcınızla çalıştırmak; container'lar sizin yetkilerinizle çalışır. Anahtar **kullanıcı namespace'i**: container'daki UID 0 → sizin UID'niz (ör. 1000), UID 1–65536 → `/etc/subuid` aralığı (ör. 524288–589823). `podman unshare cat /proc/self/uid_map` ile görülür.
- Güvenlik: container'dan kaçan saldırgan yalnızca sizin yetkilerinize sahip olur (rootful'da root olur).
- Pratik sonuçlar: image ve container'lar kullanıcıya özeldir (`~/.local/share/containers/storage`; `sudo podman images` başka bir liste gösterir; root için `/var/lib/containers/storage`); 1024 altı port yayımlanamaz (`net.ipv4.ip_unprivileged_port_start`, varsayılan 1024; `-p 80:8080` `pasta` hatası verir); rootless ağ varsayılan olarak `pasta` ile sağlanır (`slirp4netns` Podman 6'da kaldırıldı); `/etc/subuid` boşsa `potentially insufficient UIDs or GIDs` hatası.
- Sınır: rootless **ana makineyi** korur; container içindeki uygulamanın root olması başka bir sorundur ve `USER` ile çözülür. OpenShift tarafı rastgele UID verir.
- Bonus: Docker'ın varsayılan kurulumu root daemon'dur; Podman varsayılan olarak rootless'tır.
Hedef: H6 · Ders notu 5.8, 5.11 · LAB-03-06 Adım 1, 3.

**G2. Katman, tag, digest (H2)**
Anahtar noktalar:
- Image salt okunur katmanlardan oluşur; container başlayınca üstüne yazılabilir ince bir katman eklenir, container silinince bu katman gider.
- Aynı taban katmanı kullanan image'lar o katmanı diskte **bir kez** saklar ve registry'den bir kez indirilir (`skipped: already exists`; `.RootFS.Layers` ilk katman özetleri aynı). `hello-web:v1`'in taban katmanı `ubi10/ubi:10.3` ile aynıdır.
- Tag bir **işaretçidir**, değiştirilebilir (`podman tag` kopya oluşturmaz, aynı IMAGE ID). `latest` yalnızca "tag yazılmadığında kullanılan ad"dır; yeni sürümde kayar, "dün çalışıyordu bugün build kırıldı" nedenidir. `10.3` de her güvenlik güncellemesinde yeni yapıya kayar.
- Digest içerikten hesaplanan SHA-256 özetidir; değişmez. Tam tekrarlanabilirlik, denetim ve OpenShift bileşenlerinde digest kullanılır. IMAGE ID ile digest aynı şey değildir; çok mimarili image'larda index digest'i ile mimariye ait digest de farklıdır.
- `podman history --no-trunc` her adımın tam komutunu gösterir; `ENV PAROLA=...` veya komut satırındaki token burada görünür. Silinen sır önceki katmanda durur.
Hedef: H2 · Ders notu 5.3, 5.9 · LAB-03-02 Adım 4, 6, 7 · LAB-03-05 Adım 4.

**G3. OpenShift'te rastgele UID (H6)**
Anahtar noktalar:
- OpenShift varsayılan güvenlik ayarında (`restricted-v2`) container'ı image'daki `USER` ile değil, projeye ayrılmış aralıktan **rastgele bir UID** ile çalıştırır (ör. 1000680000); bu UID image'ın `/etc/passwd`'inde yoktur (CRI-O başlarken bir satır ekler) ve kullanıcı **root grubunun (GID 0) üyesidir**.
- Sonuç: image root varsayıyorsa veya dizinleri yalnızca sabit bir UID'ye (ör. 1001) açtıysa `Permission denied` ile çöker.
- Çözüm: uygulamanın yazacağı dizinler için `chgrp -R 0 DİZİN && chmod -R g=u DİZİN`, ve `USER 1001` (RUN'lardan sonra). `chmod 777` ve `anyuid` yanlıştır. 1024 altı port yerine 8080/8443 dinlenmelidir.
- Yerelde test: `podman run --rm --user 12345:0 -p 8080:8080 IMAGE` (12345 image'da tanımsız bir UID, 0 root grubu); rootless Podman'da yalnızca alt aralıktaki UID'ler kullanılabildiği için 1000680000 değil 12345 gibi küçük bir sayı. Red Hat UBI tabanlı uygulama image'ları (ör. `ubi10/httpd-24`: `USER 1001`, port 8080) bu kurala göre hazırlanır.
- Kaynak: OCP 4.22 belgesi "Supporting arbitrary user ids".
Hedef: H6 · Ders notu 5.8, 12 · LAB-03-06 Adım 2, 6.

**G4. Çok aşamalı build (H5, H6)**
Anahtar noktalar:
- Uygulamayı **oluşturmak** için gereken araçlar (paket yöneticisi, derleyici) onu **çalıştırmak** için gerekmez; ayrı `FROM` aşamalarıyla yalnızca gereken çıktı son image'a `COPY --from` ile alınır. Sonuç: daha küçük image ve daha küçük saldırı yüzeyi.
- LAB-03-06: Aşama 1 (`micro`): `ubi-micro:10.3` (komut yok, yalnızca dosya sistemine `--from=micro` ile ulaşmak için ad). Aşama 2 (`build`): `ubi:10.3` (içinde `dnf` var); `COPY --from=micro / /rootfs/` ile micro'nun kökünü kopyalar, `dnf install --installroot=/rootfs --releasever=/ ... python3` ile Python'u oraya kurar. Aşama 3: yine `ubi-micro:10.3`; `COPY --from=build /rootfs/ /` ile hazırlanan dosya sistemi üstüne kopyalanır; sonra `WORKDIR`, `COPY app.py`, `chgrp 0`/`chmod g=u`, `USER 1001`, JSON `CMD`.
- Neden boş dizin değil micro'nun kopyası: RPM veritabanı (`/usr/lib/sysimage/rpm/rpmdb.sqlite`) paket listesini tutar. Boş dizine kurulup üstüne kopyalanırsa yeni veritabanı micro'nunkini ezer; micro'dan gelen paketler image'da durur ama veritabanında görünmez, güvenlik tarayıcıları (M33) açıklarını göremez. Micro'nun kopyasına kurunca `dnf` mevcut paketleri tanır, yalnızca eksikleri ekler.
- Ek: `--setopt=reposdir=/etc/yum.repos.d` ile UBI depoları kullanılır (yalnızca UBI paketli image serbestçe dağıtılır); son `FROM` satırı tam adla yazılır (`...ubi-micro:10.3`) ki her `FROM`'da sürüm tag'i kontrolü geçsin. Gerçek ortamda henüz doğrulanmadı; B planı: `ubi-minimal` + `microdnf`.
- Bonus: `ubi` ~220 MB, `ubi-minimal` ~88 MB, `ubi-micro` ~24 MB (amd64, `10.3`).
Hedef: H5, H6 · Ders notu 5.9 · LAB-03-06 Adım 4–7 · LAB-03-08.

**G5. Pod, Podman ve Docker (H7, H1)**
Anahtar noktalar:
- Pod, **ağ namespace'ini paylaşan** (aynı IP, aynı `localhost`, aynı port alanı) bir veya daha fazla container'ın grubudur; Kubernetes ve OpenShift'in en küçük çalıştırma birimi. Container ise tek bir ana süreç için tasarlanmış tek bir yalıtılmış süreçtir.
- Podman'da `podman pod create -p ...`: port Pod'a yayımlanır; her Pod için bir **infra container** namespace'leri tutar (Kubernetes'te "pause"). Dosya sistemleri paylaşılmaz (paylaşım için volume). İki container aynı portu dinleyemez (`Address already in use`).
- `podman kube generate POD -f dosya.yaml` çalışan Pod'dan `apiVersion: v1`, `kind: Pod` YAML'ı üretir; `podman kube play` aynı Pod'u dosyadan yeniden oluşturur, `podman kube down` siler. Bu, Kubernetes'in **bildirimsel** çalışma biçiminin ilk örneğidir; M04'te okunup yazılacaktır. Üretilen YAML'daki `localhost/` image'ının cluster'da çalışmayacağı (registry gerekir) bilinmelidir.
- Docker/Podman farkı (bir cümle): Docker root yetkili bir arka plan servisi (`dockerd`) kullanır, Podman daemon'suzdur ve varsayılan olarak rootless çalışır; image biçimi (OCI) ve çoğu komut aynıdır, `Containerfile` ile `Dockerfile` aynı biçimdir.
Hedef: H7, H1 · Ders notu 5.10, 5.11 · LAB-03-07 Adım 1–6.
