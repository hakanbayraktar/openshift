# M03 — Değerlendirme

Bu belge, M03 Container Temelleri: Podman modülünün öğrenme hedeflerini (H1–H7) ölçen soruları içerir. Cevaplar ve açıklamalar eğitmen dosyasındadır: `instructor/quiz-answers.md`.

**Süre:** ~60 dakika · **Soru sayısı:** 36 (5 pratik görev dahil)
**Not:** Soru metninin başındaki "(H2)" gibi etiket, sorunun hangi öğrenme hedefini ölçtüğünü gösterir. Komutlar lablardaki biçimiyle yazılmıştır; image adlarını her zaman tam adıyla yazın (`registry.access.redhat.com/ubi10/ubi:10.3`). Örnek çıktılar temsilidir; kimlikler, süreler ve UID değerleri sizde farklı olabilir. Pratik görevleri bir Podman makinesinde (rootless) deneyebilirsiniz; deneyecekseniz `m03-` önekli adları kullanın ve işiniz bitince temizleyin.

## İçindekiler

- Bölüm A — Çoktan Seçmeli (10 soru)
- Bölüm B — Doğru / Yanlış, Gerekçesiyle (5 soru)
- Bölüm C — Kısa Cevap (4 soru)
- Bölüm D — Komut ve Çıktı Okuma (5 soru)
- Bölüm E — Pratik Görevler (5 görev)
- Bölüm F — Sorun Giderme Senaryosu (2 soru)
- Bölüm G — Mülakat Soruları (5 soru)

---

## Bölüm A — Çoktan Seçmeli

**A1.** (H1) Aşağıdakilerden hangisi container ile sanal makine (VM) arasındaki farkı **doğru** anlatır?

- a) Container kendi işletim sistemi çekirdeğini çalıştırır; VM ise ana makinenin çekirdeğini paylaşır.
- b) Container, ana makinenin çekirdeğini paylaşan ve namespace ile cgroup sayesinde yalıtılmış bir Linux sürecidir; VM'in ise kendi çekirdeği vardır.
- c) Container, hipervizör üzerinde taklit edilmiş donanım çalıştırır.
- d) Container içinde çekirdeği Windows olan uygulamalar bir Linux ana makinede doğrudan çalışır.

**A2.** (H1) `podman run --memory 256m ...` ile konan bellek sınırı hangi çekirdek özelliğiyle uygulanır ve sınır aşılırsa ne olur?

- a) PID namespace; süreçler yeniden numaralanır ve bellek sınırı otomatik büyür.
- b) cgroup; çekirdek süreci bellek yetersizliği (OOM) nedeniyle sonlandırır.
- c) Mount namespace; container'ın dosya sistemi salt okunur olur.
- d) UTS namespace; container'ın makine adı değişir.

**A3.** (H2) `registry.access.redhat.com/ubi10/ubi:10.3` adındaki `ubi10` hangi parçadır?

- a) Registry (imaj deposu sunucusu)
- b) Ad alanı (namespace / organizasyon)
- c) Depo (repository)
- d) Tag

**A4.** (H2) Bir image'ın bugün de iki yıl sonra da **bayt bayt aynı** olduğunu garanti etmek istiyorsunuz. Hangi başvuru biçimi bunu sağlar?

- a) `registry.access.redhat.com/ubi10/ubi:latest`
- b) `registry.access.redhat.com/ubi10/ubi:10.3`
- c) `registry.access.redhat.com/ubi10/ubi@sha256:...` (digest ile)
- d) `localhost/benim-ubi:deneme`

**A5.** (H3) Aşağıdaki komutu çalıştırdıktan sonra `podman ps` çıktısı boş, `podman ps -a` ise container'ı `Exited (0)` olarak gösteriyor. Bunun nedeni nedir?

```bash
podman run --name m03-hello registry.access.redhat.com/ubi10/ubi:10.3 echo "Merhaba container"
```

- a) Image bozuktur; container hiç başlamamıştır.
- b) Container'ın ana süreci (`echo`) işini bitirdi; ana süreç bitince container da biter.
- c) `podman ps` yalnızca root yetkisiyle başlatılan container'ları listeler.
- d) Komutta `-d` bulunmadığı için container otomatik silindi.

**A6.** (H4) `podman run -d -p 8081:8080 ...` komutu için hangisi doğrudur?

- a) Container içindeki 8081 portu ana makinenin 8080 portuna yönlendirilir.
- b) Ana makinenin 8081 portuna gelen bağlantılar container içindeki 8080 portuna yönlendirilir.
- c) Her iki taraf da 8081 portunu kullanır; 8080 yalnızca belgelenir.
- d) Container'ın 8080 portu rastgele bir ana makine portuna yayımlanır.

**A7.** (H4) Container silinip yeniden oluşturulsa bile bir uygulamanın yazdığı dosyaların kaybolmaması için aşağıdakilerden hangisi kullanılır?

- a) `-e MESAJ="Merhaba"`
- b) `EXPOSE 8080`
- c) `-v m03-data:/srv/site`
- d) `--rm`

**A8.** (H5) `hello-web:v1` image'ının `Containerfile`'ında `CMD ["python3", "/app/app.py"]` yazıyor. Aşağıdaki komutu çalıştırdığınızda ne olur?

```bash
podman run --rm localhost/hello-web:v1 python3 --version
```

- a) Uygulama başlar ve `--version` argümanı uygulamaya iletilir.
- b) `CMD` tamamen ezilir; `python3 --version` çalışır, sürümü yazar ve container biter.
- c) Podman "komut zaten tanımlı" hatası verir.
- d) `--version` yok sayılır ve uygulama normal şekilde başlar.

**A9.** (H5) Yalnızca `app.py` sık değişiyor. Aşağıdaki iki `Containerfile` sıralamasından hangisi yeniden build süresini **en çok** kısaltır?

- a) `COPY app.py /app/app.py` satırı önce, `RUN dnf install -y procps-ng && dnf clean all` satırı sonra.
- b) `RUN dnf install -y procps-ng && dnf clean all` satırı önce, `COPY app.py /app/app.py` satırı sonra.
- c) Sıra fark etmez; Podman her satırın önbelleğini bağımsız değerlendirir.
- d) İki satır tek bir `RUN` içinde birleştirilmelidir.

**A10.** (H6) Aşağıdaki seçimlerden hangisi image'ın boyutunu **ve** saldırı yüzeyini birlikte azaltır?

- a) Son image'a hata ayıklama kolaylığı için `gcc`, `git` ve `nano` eklemek
- b) `FROM registry.access.redhat.com/ubi10/ubi:latest` kullanmak
- c) Çok aşamalı build ile `dnf` ve build araçlarını son image'a almamak; `ubi-micro` tabanı kullanmak
- d) Uygulama dizinine `chmod -R 777 /app` uygulamak

---

## Bölüm B — Doğru / Yanlış (Gerekçesiyle)

Her ifade için "Doğru" veya "Yanlış" yazın ve **bir cümleyle gerekçelendirin**.

**B1.** (H2) `ubi10/ubi:latest` her zaman en güncel image'ı gösterir; bu yüzden `FROM` satırında `latest` kullanmak üretim için güvenlidir.

**B2.** (H4) `Containerfile`'a `EXPOSE 8080` yazmak, container'ın 8080 portunu ana makineye yayımlar.

**B3.** (H7) Podman, container'ları çalıştırmak için root yetkili bir arka plan servisine (daemon) ihtiyaç duyar; bu servis çökerse bütün container'lar durur.

**B4.** (H6) Podman'ı rootless (sudo'suz) kullanıyorsanız image içinde `USER` tanımlamaya gerek yoktur.

**B5.** (H1) Bir container'ın içinde `uname -r` komutu, image'ın RHEL sürümüne ait bir çekirdek değil, ana makinenin (veya Podman machine'in) çekirdek sürümünü gösterir.

---

## Bölüm C — Kısa Cevap

**C1.** (H1) a) Container ile VM arasındaki iki temel farkı yazın. b) Bir öğrenci container içinden `curl localhost:5432` yazarak ana makinedeki veritabanına ulaşmayı bekliyor ve bağlanamıyor. Nedenini hangi Linux özelliğiyle açıklarsınız?

**C2.** (H3) `sleep 600` çalıştıran bir container'ı `podman stop m03-sleep` ile durdurduğunuzda komut yaklaşık 10 saniye sürüyor ve durum `Exited (137)` oluyor. a) Neden 10 saniye beklendi? b) 137 sayısı neyi gösterir? c) LAB-03-04'teki `hello-web` neden hızlı kapanır?

**C3.** (H4) a) Adlandırılmış volume ile bind mount arasındaki iki farkı yazın. b) RHEL'de bir bind mount'ta dosya izinleri doğru olduğu halde container içinde `Permission denied` alıyorsunuz; nedeni ve çözümü nedir? c) Bu çözümü hangi dizinlere **uygulamamalısınız**?

**C4.** (H6) Bir `Containerfile`'da önce `COPY parola.txt /app/` sonra `RUN rm /app/parola.txt` yazıldı; ayrıca `ENV DB_PASSWORD=...` satırı var. a) Silinen dosya neden hâlâ risklidir? b) `ENV` ile verilen değer hangi komutlarla okunabilir? c) Sırlar doğru yöntemle nasıl verilir?

---

## Bölüm D — Komut ve Çıktı Okuma

**D1.** (H2) Aşağıdaki komutun (temsili) çıktısını yorumlayın:

```bash
podman image inspect --format 'entrypoint={{.Config.Entrypoint}} cmd={{.Config.Cmd}} user={{.Config.User}} portlar={{.Config.ExposedPorts}} workdir={{.Config.WorkingDir}}' registry.access.redhat.com/ubi10/httpd-24:10.3
```

```text
entrypoint=[container-entrypoint] cmd=[/usr/bin/run-httpd] user=1001 portlar=map[8080/tcp:{} 8443/tcp:{}] workdir=/opt/app-root/src
```

a) Container hangi kullanıcıyla çalışır; root mudur? b) `portlar=` alanı 8443'ü listeliyor. Ana makineden 8443'e erişmek için yeterli midir? Neden? c) Bu alanlar bir `Containerfile`'daki hangi yönergelerden gelir? (Dört yönerge adı yazın.)

**D2.** (H3) Aşağıdaki `podman ps -a --filter name=m03-` çıktısını (temsili, bazı sütunlar çıkarıldı) yorumlayın:

```text
IMAGE                                           COMMAND               STATUS                     PORTS                   NAMES
registry.access.redhat.com/ubi10/ubi:10.3       echo Merhaba cont...  Exited (0) 5 minutes ago                           m03-hello
registry.access.redhat.com/ubi10/httpd-24:10.3  /usr/bin/run-http...  Up 4 minutes               0.0.0.0:8080->8080/tcp  m03-web
registry.access.redhat.com/ubi10/ubi:10.3       sleep 600             Exited (137) 1 minute ago                          m03-sleep
```

a) Hangi container çalışıyor ve hangi porttan erişilir? b) `m03-hello` için `Exited (0)` bir hata mıdır? c) `podman rm m03-web` komutunu çalıştırırsanız ne olur ve hangi iki yolla silebilirsiniz? d) `podman start m03-hello` yeni bir container mı oluşturur?

**D3.** (H5) Aşağıdaki build çıktısını (temsili, kısaltılmış) yorumlayın. Yalnızca `app.py` değişti.

```text
STEP 1/8: FROM registry.access.redhat.com/ubi10/ubi:10.3
STEP 2/8: RUN dnf install -y procps-ng && dnf clean all
--> Using cache 3a4b5c6d7e8f
STEP 3/8: WORKDIR /app
--> Using cache 4b5c6d7e8f9a
STEP 4/8: COPY app.py /app/app.py
--> a1b2c3d4e5f6
STEP 5/8: RUN mkdir -p /app/data
--> b2c3d4e5f6a7
```

a) Hangi adımlar önbellekten geldi? b) Hiç değişmeyen 5. adım (`RUN mkdir -p /app/data`) neden önbellekten gelmedi? c) Önbelleği bilerek devre dışı bırakmak için hangi seçenek kullanılır ve ne zaman gerekir?

**D4.** (H6) Aşağıdaki çıktıları (temsili) yorumlayın. Ana makinedeki kullanıcınız `ogrenci` (UID 1000).

```text
podman unshare cat /proc/self/uid_map
         0       1000          1
         1     524288      65536

podman top m03-v1 user huser pid args
USER        HUSER       PID         COMMAND
root        1000        1           python3 /app/app.py
```

a) Container içindeki UID 0 ana makinede hangi UID'ye karşılık gelir? b) Container içindeki UID 1–65536 ana makinede nereye eşlenir ve bu aralık nereden gelir? c) Uygulama container'da hâlâ `root` olarak çalışıyor. Rootless çalışma bunu neden yeterince çözmez? Hangi iki ayrı kavram söz konusudur?

**D5.** (H7) `podman kube generate m03-pod -f ~/m03/m03-pod.yaml` komutunun ürettiği dosyadan (kısaltılmış) bir bölüm:

```yaml
apiVersion: v1
kind: Pod
metadata:
  labels:
    app: m03-pod
  name: m03-pod
spec:
  containers:
  - image: localhost/hello-web:v3
    name: m03-pod-web
    ports:
    - containerPort: 8080
      hostPort: 8080
  - args:
    - bash
    - -c
    - while true; do ...; sleep 5; done
    image: registry.access.redhat.com/ubi10/ubi:10.3
    name: m03-pod-probe
```

a) `kind` ve `apiVersion` neyi söyler? b) Pod'da `podman ps` çıktısında üç container görünürdü; YAML'da neden iki container var? c) Bu dosya bir OpenShift cluster'ında olduğu gibi çalışmaz; hangi satır sorun çıkarır ve çözüm nedir? d) Bu dosyadan Pod'u yeniden oluşturan ve silen iki komutu yazın.

---

## Bölüm E — Pratik Görevler

Her görevde komutları sırasıyla yazın ve beklediğiniz sonucu bir cümleyle belirtin. Gerekli yerlerde başlangıç komutu verilmiştir.

**E1.** (H1, H3) **Aynı süreç, iki görünüm.** `registry.access.redhat.com/ubi10/ubi:10.3` image'ından arka planda `sleep 600` çalıştıran, adı `m03-sleep` olan bir container başlatın. Ardından sırasıyla: (1) container içinde PID 1'in adını okuyun; (2) aynı sürecin **ana makinedeki** PID'sini bulup `ps` ile kullanıcısını ve komutunu gösterin; (3) `podman top` ile sütunları `pid user huser args` olarak listeleyin; (4) container'ı 10 saniye beklemeden silin. Son adımda neden `-t 0` gerektiğini de yazın.

**E2.** (H4, H3) **Duyuru sayfası ve kalıcı veri.** Python'un yerleşik web sunucusuyla bir sayfa yayımlayacaksınız. Container içinde çalışacak başlangıç komutu şudur:

```text
bash -c 'test -f /srv/site/index.html || echo "<h1>$MESAJ</h1>" > /srv/site/index.html; exec python3 -m http.server 8000 --directory /srv/site'
```

(1) `m03-data` adında bir volume oluşturun. (2) `ubi10/ubi:10.3` image'ından, adı `m03-vol` olan, arka planda çalışan, ana makinenin **8080** portunu container'ın **8000** portuna yönlendiren, `MESAJ="Volume ilk mesaj"` ortam değişkenini alan ve `m03-data` volume'unu `/srv/site` dizinine bağlayan container'ı yukarıdaki komutla başlatın. (3) Çalışan container'ın içinde `index.html` dosyasının sonuna `<p>Kalici duyuru</p>` satırını ekleyin. (4) Container'ı silip aynı komutla `MESAJ="Bu mesaj gorunmemeli"` değeriyle yeniden oluşturun ve `curl` ile sayfayı okuyun; hangi içeriği görürsünüz? (5) Volume'un ana makinedeki yerini gösteren komutu yazın. (6) Container hâlâ varken `podman volume rm m03-data` ne sonuç verir?

**E3.** (H2, H5) **Image'ı yerel registry'ye göndermek.** `localhost/hello-web:v2` image'ınız hazır. (1) `registry.access.redhat.com/ubi10/ubi` deposundaki yalnızca `10.x` ve `latest` tag'lerini listeleyen komutu yazın (`podman search --list-tags` kullanın). (2) Adı `m03-registry` olan yerel registry'yi (`ghcr.io/distribution/distribution:3.1.3`) ana makinenin 5050 portundan, registry'nin `/var/lib/registry` dizinini `m03-registry-data` volume'una bağlayarak başlatın. (3) Image'a `localhost:5050/hello-web:v2` adını verin. (4) Image'ı HTTP konuşan bu registry'ye gönderin. (5) `curl` ile registry'deki `hello-web` deposunun tag listesini okuyun. (6) Gönderimden önce neden yeniden etiketlemek zorunda olduğunuzu ve `--tls-verify=false` seçeneğini ne zaman kullanabileceğinizi yazın.

**E4.** (H6, H5) **OpenShift'in rastgele UID'sini taklit etmek.** `localhost/hello-web:v1` (root olarak çalışır, `/app/data` dizini `root:root`, `755`) ve düzeltilmiş `Containerfile.v3` elinizde. (1) `v1`'i `m03-v1-random` adıyla, UID 12345 ve GID 0 ile, ana makinenin 8081 portundan 8080'e yönlendirerek başlatın. (2) Ana sayfayı HTTP durum koduyla birlikte yazdıran `curl` komutunu yazın; hangi durum kodunu beklersiniz? (3) `Containerfile.v3`'te `/app` dizinini root grubuna açan `RUN` satırını ve `USER` satırını doğru sırayla yazın. (4) `Containerfile.v3` dosyasından `localhost/hello-web:v3` image'ını build edin. (5) `v3`'ü aynı biçimde (`m03-v3-random`, `--user 12345:0`) çalıştırıp container içindeki kimliği gösterin; hangi çıktıyı beklersiniz? (6) Neden `--user 1000680000` yerine `12345` kullanıyoruz?

**E5.** (H7, H5) **Pod ve Kubernetes YAML'ı.** `localhost/hello-web:v3` image'ı hazır. (1) Adı `m03-pod` olan, 8080 portunu **Pod düzeyinde** yayımlayan bir Pod oluşturun. (2) `hello-web:v3` image'ını `m03-pod-web` adıyla bu Pod'a katarak arka planda başlatın. (3) Aynı Pod'a katılan geçici bir `ubi10/ubi:10.3` container'ından `curl -s http://localhost:8080/` isteği gönderin. (4) Pod'un Kubernetes YAML'ını `~/m03/m03-pod.yaml` dosyasına üretin. (5) Pod'u silin ve dosyadan yeniden oluşturun. (6) Dosyada tanımlı Pod'u dosya üzerinden kaldırın. Ayrıca `podman run --pod ...` komutuna neden `-p` yazmadığınızı açıklayın.

---

## Bölüm F — Sorun Giderme Senaryosu

**F1.** (H4, H3) Bir öğrenci LAB-03-03'teki sunucuyu şu komutla başlatıyor; sunucu container içinde **8000** portunu dinliyor:

```bash
podman run -d --name m03-ters -p 8000:8080 -e MESAJ="Ters" registry.access.redhat.com/ubi10/ubi:10.3 \
  bash -c 'mkdir -p /srv/site && echo "<h1>$MESAJ</h1>" > /srv/site/index.html && exec python3 -m http.server 8000 --directory /srv/site'
curl -s http://127.0.0.1:8000/ ; echo "curl cikis kodu: $?"
```

Çıktı: `curl cikis kodu: 56`

a) `podman ps` container'ı `Up` gösteriyor; sorun nerede? b) Doğru `podman run` komutunu yazın (ana makine portu 8080 olsun). c) `-p` sırasını akılda tutmak için hangi kuralı söylersiniz? d) Düzelttikten sonra yayımlanan portu hangi komutla doğrularsınız?

**F2.** (H6, H3) Bir ekip, Docker ile sorunsuz çalışan uygulamasını OpenShift'e taşıdı. Pod `CrashLoopBackOff` durumunda; logda şu satır var:

```text
PermissionError: [Errno 13] Permission denied: '/app/data/visits.txt'
```

Siz sorunu kendi makinenizde yeniden üretmek için `podman run --rm --user 12345:0 -p 8080:8080 EKIBIN-IMAGE-ADI` komutunu çalıştırıyorsunuz ve aynı hatayı görüyorsunuz. `podman image inspect --format '{{.Config.User}}' EKIBIN-IMAGE-ADI` boş dönüyor; `podman run --rm --entrypoint ls EKIBIN-IMAGE-ADI -ld /app/data` çıktısı `drwxr-xr-x. 1 root root ...`.

a) Kök nedeni tek cümleyle yazın. b) Doğru çözümü `Containerfile` satırlarıyla yazın. c) Kabul edilmeyecek iki "çözüm" yazın. d) `Exited (1)` veya başka bir hata koduyla biten bir container için genel teşhis sırasını (üç komut) yazın.

---

## Bölüm G — Mülakat Soruları

Her soruya 2–3 dakikalık sözlü cevap verecekmişsiniz gibi yazın.

**G1.** (H6) Rootless Podman ile rootful (sudo ile çalışan) Podman arasındaki farkı anlatın. Kullanıcı namespace'i, image depolarının nerede durduğu, 1024 altı portlar ve ağ açısından ne değişir? Rootless çalışmanın sınırı nedir ve image içindeki `USER` ile karıştırılmaması gerektiğini nasıl açıklarsınız?

**G2.** (H2) Katman (layer), tag ve digest kavramlarını bir mülakatçıya anlatın. Aynı taban image'ı kullanan iki image diskte nasıl durur? `latest` neden üretimde riskli? Bir image'ın "10.3" yerine neden digest ile çekilmesini isteyebilirsiniz? `podman history` neden bir güvenlik aracı gibi de kullanılabilir?

**G3.** (H6) "Uygulamamız lokalde çalışıyor ama OpenShift'te `Permission denied` ile çöküyor" diyen bir geliştiriciye OpenShift'in rastgele UID davranışını nasıl açıklarsınız? Çözüm için `Containerfile`'a ne yazarsınız ve bunu cluster'a hiç dokunmadan yerelde nasıl test edersiniz?

**G4.** (H5, H6) Çok aşamalı build nedir ve neden kullanılır? LAB-03-06'daki üç aşamalı `ubi-micro` yöntemini anlatın: her aşama ne yapar? Paketleri boş bir dizine değil, `ubi-micro`'nun kopyasına kurmanın nedeni nedir?

**G5.** (H7, H1) "Pod ile container aynı şeydir" diyen bir meslektaşınıza ne söylersiniz? Podman'daki `podman pod` ile Kubernetes'teki Pod'u, infra container'ı, Pod içindeki `localhost`'u ve `podman kube generate` / `podman kube play` komutlarının neden önemli olduğunu anlatın. Podman ile Docker'ın mimari farkını bir cümleyle ekleyin.
