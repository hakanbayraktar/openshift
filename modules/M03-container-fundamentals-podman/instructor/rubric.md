# M03 — Mini Proje Değerlendirme Ölçütleri: "Kendi `hello-web`'iniz"

Bu dosya, M03 mini projesinde öğrencinin teslim ettiği `Containerfile`, `app.py` (değiştirdiyse), `.containerignore`, `README.md` ve registry'ye gönderdiği image'ı değerlendirmek için kullanılan ölçütleri, değerlendirme komutlarını ve geri bildirim örneklerini içerir. Görev tanımı README bölüm 13'tedir. Plandaki dört ana ölçüt — **çalışırlık, root olmama, tag disiplini, README** — aşağıda ayrıştırılmış ve README 13'ün diğer gereksinimleri (kişiselleştirme, çok aşamalı build, registry'ye gönderme) eklenmiştir.

Bu çıktı Seviye 0 bitirme projesi CAP-00'ın ilk yarısıdır; ikinci yarısı (Kubernetes manifest'leri) M04'te aynı image'ı kullanır. Bu yüzden image'ın bir registry'den **çekilebilir** olması önemlidir.

> **Not:** Kursun geçme ölçütü (K-08) henüz karara bağlanmadı. Aşağıdaki eşik **geçici bir öneridir**; sahibin kararından sonra güncellenecektir.

## Ön koşul (geçit ölçütü)

| Ölçüt | Karşılanmazsa |
|---|---|
| Repoda ve **commit geçmişinde** `auth.json`, parola, token, quay.io robot hesabı bilgisi veya `podman login` komutunun parola içeren hali yok (README 13 "Dikkat" kutusu). Registry kullanıcı adının görünmesi sorun değildir. | Teslim değerlendirilmez. Öğrenciye özel olarak bildirin. Token veya robot hesabı sızdıysa **önce iptal edip yenisini oluşturmasını** isteyin (sır yayımlanmış sayılır), sonra dosyayı ve geçmişi temizlemesini. Bu bir ceza değil, kursun en önemli kuralının pratiğidir. |
| Image'ın içinde (`ENV`, `LABEL`, `RUN` satırları, kopyalanan dosyalar) sır yok. | Teslim değerlendirilmez; LAB-03-08'e yönlendirin. `podman history --no-trunc` ve `podman image inspect` ile kendisinin görmesini sağlayın. |

## Ölçütler

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Çalışırlık** | Image başlamıyor, `/` veya `/healthz` yanıt vermiyor ya da `500` dönüyor | Image `podman run` ile başlıyor; `/` `200` ve `/healthz` `ok...` dönüyor | Container `podman stop` ile hızlı ve `Exited (0)` ile kapanıyor (uygulamanın `SIGTERM` işleyicisi korunmuş, `CMD` JSON biçiminde) |
| 2 | **Kişiselleştirme** | Karşılama metni ve içerik varsayılanla aynı (`Merhaba`) | `GREETING` varsayılanı veya `app.py`'deki içerik öğrenciye ait | Değişiklik ortam değişkeniyle yapılmış ve `-e GREETING=...` ile çalışırken ezilebildiği README'de gösterilmiş; `app.py` değiştirildiyse `/healthz` ve sayaç davranışı korunmuş |
| 3 | **Root olmama** | `User` boş, `root` veya `0`; ya da `--user 12345:0` ile `/` `500` dönüyor | Son aşamada `USER` root olmayan bir UID; `--user 12345:0` ile `/` `200` dönüyor ve sayaç artıyor | Yazılan dizin dışındaki dosyalar gereksiz yere yazılabilir değil; `chgrp`/`chmod` yalnızca uygulama dizinine uygulanmış; `chmod 777` yok |
| 4 | **Çok aşamalı build** | Tek `FROM` | En az iki aşama; son image'a yalnızca gereken dosyalar `COPY --from` ile alınmış | Son image'da paket yöneticisi ve build araçları yok (`ubi-micro` tabanı veya eşdeğeri); README'de nedeni bir cümleyle açıklanmış |
| 5 | **Tag disiplini** | Gönderilen image'ın tag'i `latest` veya tag yok; ya da `FROM` satırlarından biri `latest`/tag'siz | Gönderilen image sürüm tag'li (`v1.0.0` gibi); her `FROM` satırında sabit sürüm tag'i (`:10.3`) | Sürüm değişikliği yeni tag'le yapılmış (aynı tag'in üzerine yazılmamış); README'de tag'in anlamı açıklanmış |
| 6 | **Registry'ye gönderme** | Image hiçbir registry'de yok | Image quay.io'da (veya yerel registry'de) ve README'deki tam adla çekilebiliyor | quay.io deposu açık (çıkış yapılmışken `podman pull` çalışıyor); CAP-00 için hazır |
| 7 | **README** | Yok veya image adı / çalıştırma komutu eksik | Image'ın tam adı, çalıştırma komutu (`podman run ...`), image boyutu ve yapılan kontroller yazılmış; komutlar kod bloğunda | Komutlar kopyala-yapıştır çalışıyor; boyut `podman images` çıktısından alınmış ve neden küçük olduğu açıklanmış; `--user 12345:0` testi ve sonucu yazılmış |
| 8 | **Build bağlamı hijyeni** | `.containerignore` yok ve `COPY . ...` ile bütün bağlam kopyalanmış | `.containerignore` var; `COPY` yalnızca gereken dosyaları kopyalıyor | `.containerignore` notları, `.git`'i, arşivleri ve rapor dosyalarını dışlıyor; `podman run --rm IMAGE ls -a /app` yalnızca uygulama dosyalarını gösteriyor |

## Geçici geçme eşiği (öneri)

- Geçit ölçütleri karşılanmış **ve**
- Sekiz ölçütün hepsinde en az **Yeterli**.

"İyi" düzeyleri not için değil, geri bildirim için kullanılır.

## Değerlendirme süreci

> **Uyarı:** Öğrenci image'ları sizin için **güvenilmeyen** yazılımdır. Çalıştırmadan önce `Containerfile`'ı okuyun ve değerlendirmeyi kişisel kullanıcınızda değil, ayrı bir değerlendirme kullanıcısında veya VM'inde, rootless Podman ile yapın. `--privileged`, ana makine dizini bağlama (`-v /:/...`) gibi seçenekler kullanmayın.

1. **Repoyu açın** ve geçit ölçütlerini kontrol edin: dosyaların tamamı ve commit geçmişi (`git log -p` içinde `auth`, `password`, `token` araması). Repo private ise eğitmenin collaborator olarak eklenmiş olması gerekir; erişemiyorsanız öğrenciden erişim isteyin, teslimi geçersiz saymayın.
2. **`Containerfile`'ı okuyun** (ölçüt 3, 4, 5, 8): kaç `FROM`, son aşamada `USER`, `chgrp`/`chmod` kalıbı, `FROM` tag'leri, `COPY` satırları.
3. **Image'ı çekin ve çalıştırın** (ölçüt 1, 2, 3, 6). quay.io için önce çıkış yapın; böylece deponun açık olduğunu da kontrol etmiş olursunuz:

```bash
IMG=quay.io/KULLANICI/hello-web:v1.0.0
podman logout quay.io 2>/dev/null
podman pull "$IMG"
podman image inspect --format 'user={{.Config.User}} cmd={{.Config.Cmd}}' "$IMG"
podman run -d --name m03-grade --user 12345:0 -p 18080:8080 "$IMG"
sleep 2
curl -s -w 'HTTP %{http_code}\n' http://127.0.0.1:18080/
curl -s -w 'HTTP %{http_code}\n' http://127.0.0.1:18080/
curl -s http://127.0.0.1:18080/healthz
time podman stop m03-grade
podman rm m03-grade
```

  **Açıklama:** `IMG` satırını öğrencinin README'sindeki tam adla değiştirin. `--user 12345:0` OpenShift'in rastgele UID davranışını taklit eder (README 5.8); iki `curl` isteği sayacın arttığını (dizine yazılabildiğini) gösterir. `time podman stop` 10 saniyeye yakın sürerse uygulama `SIGTERM`'i almıyordur (ölçüt 1, "İyi" düzeyi). Değerlendirme portu olarak 18080 seçildi; boş değilse değiştirin.

4. **Sır ve içerik kontrolü** (geçit, ölçüt 4, 8):

```bash
podman history --no-trunc --format '{{.CreatedBy}}' "$IMG" | grep -ciE 'password|parola|secret|token|api key'
podman image inspect --format '{{.Config.Env}}' "$IMG"
podman run --rm --user 12345:0 "$IMG" ls -la /app
podman run --rm "$IMG" bash -c 'command -v dnf microdnf || echo "paket yoneticisi yok"'
podman images --format '{{.Repository}}:{{.Tag}} {{.Size}}' | grep "${IMG%:*}"
podman rmi "$IMG"
```

  **Açıklama:** İlk satırın `0` yazması beklenir. `ls -la /app` kopyalanan dosyaları gösterir. Dördüncü satır son image'da paket yöneticisi olup olmadığını söyler (`bash` yoksa komut hata verir; `ubi-micro`'da `bash` vardır). Beşinci satırdaki boyutu README'deki değerle karşılaştırın (küçük farklar normaldir; mimari farkı da boyutu değiştirir). `${IMG%:*}` tag'i atıp yalnızca depo adını bırakır.

5. **Yardımcı betik (isteğe bağlı):** `scripts/m03/check-image.sh` LAB-03-08 içindir ama bazı ölçütleri hızla denetler. Öğrencinin reposunu klonladığınız dizinde:

```bash
REPO=~/openshift
bash "$REPO/scripts/m03/check-image.sh" --port 18080 --containerfile ./Containerfile "$IMG"
```

  Sonucu **satır satır** okuyun; özet satırına ve çıkış koduna bakmayın:

  | Betik satırı | Mini projede anlamı |
  |---|---|
  | K1 | Ölçüt 3 (root olmama) |
  | K2 | Ölçüt 3 (rastgele UID ile `200`) |
  | K3 | **Uygulanmaz.** Referans "kötü" image (`localhost/m03-challenge:bad`) değerlendirme makinesinde yoksa `FAIL` yazar; mini projede boyut eşiği yoktur. |
  | K4 | Geçit ölçütü (sır) |
  | K5 | Ölçüt 5 (`FROM` tag'leri) |
  | K6 | **Uygulanmaz.** İlk satırın `Merhaba` olmasını bekler; öğrenci karşılama metnini değiştirdiği için (ölçüt 2) `FAIL` yazması **beklenir**. |

6. **Yerel registry ile yapan öğrenci:** Eğitmen öğrencinin yerel registry'sine erişemez. Değerlendirmeyi öğrencinin makinesinde, ekran paylaşımıyla yapın (yukarıdaki komutlar `localhost:5050/...` adıyla ve `--tls-verify=false` ile); README'de `curl -s http://localhost:5050/v2/hello-web/tags/list` çıktısı bulunmalıdır. Ölçüt 6'da en fazla **Yeterli** verilir ve CAP-00 için quay.io önerilir.
7. Her öğrenciye en az bir güçlü yan ve bir gelişim önerisi yazın.

## Yorum doğruluğu için hızlı başvuru

| Öğrencinin yazdığı | Doğru mu? | Not |
|---|---|---|
| "Rootless Podman kullandığım için image'da `USER`'a gerek yok." | Yanlış | Rootless ana makineyi korur; `USER` container içini. OpenShift ayrıca image'ı rastgele UID ile çalıştırır (README 5.8). |
| "`USER 1001` yazdım, OpenShift'te 1001 ile çalışacak." | Eksik | OpenShift varsayılan olarak rastgele bir UID kullanır; önemli olan yazılan dizinin root grubuna açık olması. |
| "Dizine `chmod 777` verdim, rastgele UID ile çalışıyor." | Yanlış çözüm | Çalışır ama herkese yazma verir; `chgrp -R 0` + `chmod -R g=u` beklenir (ölçüt 3'te en fazla Yetersiz/Yeterli sınırı; geri bildirimde düzeltin). |
| "Image küçük, çünkü `dnf clean all` çalıştırdım." | Eksik | Asıl kazanç taban image'dan (`ubi-micro`) ve build araçlarının son image'a girmemesinden gelir; `clean` ancak aynı `RUN`'da işe yarar. |
| "`latest` tag'ini de gönderdim, kolay olsun diye." | Kabul edilebilir | Sürüm tag'i de varsa ve README sürüm tag'iyle çalıştırıyorsa sorun değil; `latest`'in değişebileceğini bildiğini sorun. |
| "Image boyutu 45 MB." (gerçekte çok daha büyük) | Kontrol edin | Boyut `podman images`'tan alınmalı; sıkıştırılmış registry boyutu ile açılmış yerel boyut farklıdır. Kaynağını sorun. |
| "quay.io deposu private, ama ben çekebiliyorum." | Eksik | Bir cluster kimlik bilgisi olmadan çekemez; CAP-00 için açık depo veya ileride öğrenilecek bir pull secret gerekir. |

## Geri bildirim örnekleri

- **Rastgele UID'de 500:** "Image'ınız normal çalışıyor ama `--user 12345:0` ile ana sayfa `500` dönüyor; logda `Permission denied: '/app/data/visits.txt'` var. LAB-03-06 Adım 4'teki `chgrp -R 0 /app && chmod -R g=u /app` satırı `USER`'dan önce mi? `podman run --rm --user 12345:0 IMAGE ls -ld /app/data` ile kontrol edin."
- **`FROM micro`:** "Son aşamanızda `FROM micro` yazıyor. Doğru çalışır, ama ilk aşamanın adına dayandığı için tag disiplini kontrolünde (LAB-03-08 K5) görünmez. Son aşamada da image'ı tam adı ve sürüm tag'iyle yazın."
- **README eksik:** "README'de çalıştırma komutu var ama image'ın tam adı `hello-web:v1` diye kısaltılmış. Bir başkasının (ve M04'te bir cluster'ın) çekebilmesi için registry dahil tam adı yazın: `quay.io/KULLANICI/hello-web:v1.0.0`."
- **İyi örnek:** "README'nizdeki 'Yaptığım kontroller' bölümünde rastgele UID testini, `podman history` ile sır kontrolünü ve boyut karşılaştırmasını (`v1` → `v1.0.0`) çıktılarıyla göstermişsiniz. M04'te bu image'ı bir `Deployment`'ta kullanırken tam bu kontrolleri tekrar edeceksiniz."

## Sık görülen zayıflıklar

- `USER` ara aşamada kalmış, son aşamada yok (ölçüt 3).
- `chgrp`/`chmod` satırı `USER`'dan sonra yazıldığı için build hatası; "çözüm" olarak `USER` satırının silinmesi (ölçüt 3).
- Gönderilen image yalnızca `latest` tag'li veya son aşama `FROM micro` (ölçüt 5).
- quay.io deposunun özel kalması; README'deki adın registry içermemesi (ölçüt 6, 7).
- `COPY . /app` ile `README.md`, `.git` veya notların image'a girmesi (ölçüt 8).
- README'deki boyutun registry'deki sıkıştırılmış boyuttan alınması (ölçüt 7).
- Repoya `auth.json` veya parola içeren bir komut geçmişi girmesi (geçit ölçütü).
