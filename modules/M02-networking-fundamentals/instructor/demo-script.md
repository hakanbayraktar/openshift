# M02 — Demo Senaryosu: Tek Bir `curl -v` Çıktısını Katmanlara Ayırmak ve `/etc/hosts` ile Bozmak

Bu dosya, S5 slayt bölümünde (README 5.6–5.7) yapılacak ~10 dakikalık ana demonun ve LAB-02-02'yi container yolunda yapan öğrenciler için isteğe bağlı ek demonun adım adım senaryosudur: çalıştırılacak komut, ekranda gösterilecek şey ve o sırada söylenecek söz.

| | |
|---|---|
| **Süre** | Demo A ~10 dk (+2 dk soru) · Demo B (isteğe bağlı) ~7 dk |
| **Ortam** | Eğitmenin RHEL 10 makinesi (ör. GCP VM), SSH ile bağlı terminal |
| **Yetki** | `sudo` (`/etc/hosts`; Demo B'de root Podman ve `tcpdump`) |
| **Hazırlık** | Bkz. "Demodan önce" |
| **Durum** | DOCUMENTED (prova edilmedi) |

Demoda değiştirilen satırlar `# M02-DEMO` işaretini taşır; öğrencilerin `# M02-LAB` işaretiyle karışmaz.

---

## Demodan önce (ders başlamadan)

- [ ] Terminal yazı boyutunu büyütün; kişisel bildirimleri kapatın.
- [ ] Demo makinesinde `/etc/hosts` temiz ve yedekli:

```bash
grep -c 'M02-' /etc/hosts
sudo cp -p /etc/hosts /etc/hosts.m02demo.bak
```

  Beklenen: `0`. Değilse önceki provadan kalan satırları bölüm "Demodan sonra temizlik"teki komutla silin.

- [ ] `curl -sI https://example.com | head -1` bir `HTTP/2 200` (veya `HTTP/1.1 200`) satırı veriyor. Vermiyorsa sınıf ağında HTTPS çıkışı sorunludur; yedek plana bakın.
- [ ] Projeksiyona yansıtmayacağınız şeyler: `ss -tn` çıktısındaki kendi genel IP'niz, GCP proje kimliği içeren `search` satırı, harici IP. Demo bu komutları içermez; doğaçlama yaparken dikkat edin.
- [ ] Demo B yapılacaksa: `sudo podman pull registry.access.redhat.com/ubi10/ubi` ders öncesi çalıştırılmış olsun; ikinci bir SSH oturumu (veya `tmux` bölmesi) hazır olsun.

---

## Demo A — Bir HTTPS isteğinin yedi durağı ve `/etc/hosts` tuzağı (~10 dk)

### Adım 0 — Soruyu sorun (30 sn)

**Söyleyin:** "Modülün başında sorduğumuz soruya dönüyoruz: tarayıcıya `https://example.com` yazınca ne oluyor? Şimdi bunu tek bir komutla, satır satır göreceğiz."

### Adım 1 — `curl -v` çıktısını okuyun (4 dk)

```bash
curl -v -o /dev/null https://example.com/
```

**Söyleyin:** "`-v` her adımı yazdırıyor, `-o /dev/null` sayfanın kendisini atıyor; yalnızca yolculuğu görüyoruz."

Çıktının üstüne doğru kaydırıp satır gruplarını sırayla işaretleyin. Her grupta durun ve sınıfa "bu hangi durak?" diye sorun:

| Göstereceğiniz satır(lar) | Durak | Söyleyeceğiniz |
|---|---|---|
| `Host example.com:443 was resolved`, `IPv4: …` | 2 — DNS | "Ad bir IP'ye çevrildi. Birden çok adres var; büyük siteler böyle çalışır." |
| `Trying …:443`, `Connected to …` | 5 — TCP | "Üçlü el sıkışma bitti. 443, HTTPS'in iyi bilinen portu." |
| `TLS handshake, Client hello` … `SSL connection using TLSv1.3` | 6 — TLS | "Şifreleme pazarlığı. Client hello içinde SNI var: hangi siteyi istediğimizi daha şifreleme başlamadan söylüyoruz." |
| `Server certificate:` → `subject`, `subjectAltName … matched`, `issuer`, `expire date`, `SSL certificate verify ok` | 6 — kimlik | "Sunucu kimliğini gösterdi; ad SAN'da var, imzalayan güvendiğimiz bir CA, süresi dolmamış. Üçü de doğruysa `verify ok`." |
| `> GET / HTTP/2`, `> Host: example.com` | 7 — istek | "`>` giden, `<` gelen. `Host` başlığına dikkat: bunu birazdan konuşacağız." |
| `< HTTP/2 200` | 7 — yanıt | "200: başarılı. Bütün duraklar geçildi." |

**Sorulmayan durakları siz tamamlayın (30 sn):** "1. durak (benim adresim) ve 3–4. duraklar (ağ geçidi, NAT) bu çıktıda görünmüyor; çünkü `curl` onları işletim sistemine bırakıyor. Onları `ip route` ve LAB-02-02'de gördük."

**Sınıfa sorun:** "Aynı IP adresinde onlarca site nasıl barınır?" Birkaç yanıt alın, sonra `> Host: example.com` satırını gösterin: "Sunucu hangi siteyi istediğinizi bu başlıktan ve TLS'teki SNI'den anlar. OpenShift'te `Route` tam olarak buna dayanır."

### Adım 2 — DNS ve uygulama aynı şeyi söylüyor (1 dk)

```bash
dig +short example.com A
getent ahostsv4 example.com
```

**Gösterin:** İki komut aynı adresleri veriyor. **Söyleyin:** "`dig` doğrudan DNS'e sorar. `getent` ise uygulamaların kullandığı yolu izler: önce `/etc/hosts`, sonra DNS. Şu an ikisi aynı. Şimdi bunu bozacağım."

### Adım 3 — Adı yanlış ve ulaşılamayan bir IP'ye yönlendirin (2 dk)

```bash
echo "203.0.113.10 example.com # M02-DEMO" | sudo tee -a /etc/hosts
dig +short example.com A
getent ahostsv4 example.com
```

**Söyleyin:** "`203.0.113.10` dokümantasyona ayrılmış, internette yönlendirilmeyen bir adres. Şimdi `dig` hâlâ gerçek adresi söylüyor, `getent` ise benim yazdığım yanlış adresi."

```bash
time curl -v --connect-timeout 5 -o /dev/null https://example.com/
```

**Gösterin:** `Trying 203.0.113.10:443...` satırı ve 5 saniye sonra gelen `curl: (28) Connection timed out after 5002 milliseconds` (RHEL 10.3'teki `curl-8.12.1` metni; bazı ağlarda `No route to host`).

**Sınıfa sorun:** "Hata bir zaman aşımı. Zaman aşımı görünce aklınıza hangi katman gelir?" (Beklenen: yol, güvenlik duvarı.) "Peki kök neden hangi katmanda?" (Beklenen: ad çözümleme.) **Söyleyin:** "Belirti 5. durakta görünüyor, kök neden 2. durakta. Bu yüzden sorun giderirken her zaman sırayla gidiyoruz ve `Trying` satırındaki adresi okuyoruz."

### Adım 4 — Aynı adı makinenin kendisine yönlendirin: refused (1,5 dk)

```bash
grep -v '# M02-DEMO$' /etc/hosts | sudo tee /etc/hosts.m02demo.tmp >/dev/null
echo "127.0.0.1 example.com # M02-DEMO" | sudo tee -a /etc/hosts.m02demo.tmp >/dev/null
sudo cp /etc/hosts.m02demo.tmp /etc/hosts
sudo rm -f /etc/hosts.m02demo.tmp
time curl -v --connect-timeout 5 -o /dev/null https://example.com/
```

**Açıklama (söyleyin):** "İlk dört satır, önceki demo satırını silip yerine yenisini koyuyor; `sed -i` yerine bu kalıbı labda da kullanıyoruz. Şimdi ad `127.0.0.1`'e, yani bu makineye gidiyor ve bu makinede 443'te kimse dinlemiyor."

**Gösterin:** `Trying 127.0.0.1:443...` ve **anında** gelen `curl: (7) … Could not connect to server`; `time` satırındaki süre milisaniyeler.

**Söyleyin:** "Aynı ad, aynı arıza türü (yanlış `/etc/hosts` satırı), ama bu kez hata **anında** geldi: refused. Makineye ulaştık, portta kimse yok. Timeout bekletir, refused hızlı gelir."

### Adım 5 — Geri alın ve `--resolve`'u gösterin (1 dk)

```bash
grep -v '# M02-DEMO$' /etc/hosts | sudo tee /etc/hosts.m02demo.tmp >/dev/null
sudo cp /etc/hosts.m02demo.tmp /etc/hosts
sudo rm -f /etc/hosts.m02demo.tmp
grep -c 'M02-DEMO' /etc/hosts
IP=$(dig +short example.com A | head -1)
curl -s -o /dev/null -w '%{http_code}\n' --resolve "example.com:443:$IP" https://example.com/
```

**Gösterin:** `grep -c` → `0`; son komut → `200`.

**Söyleyin:** "`/etc/hosts`'u düzenlemek bütün makineyi etkiler ve unutulursa saatler kaybettirir. Tek bir test için `--resolve` kullanın: yalnızca o komut için adı bir IP'ye eşler; `Host` başlığı ve SNI yine doğru gider. M07'de bir `Route`'u DNS kaydı olmadan test ederken bunu kullanacaksınız."

**Sınıfa sorun (kapanış):** "DNS kaydını değiştirdim, neden herkes hâlâ eski adresi görüyor?" (Beklenen: TTL ve önbellek; LAB-02-03'te göreceğiz / gördük.)

---

## Demo B (isteğe bağlı) — Podman köprüsünde NAT'ı izlemek (~7 dk)

**Ne zaman:** LAB-02-02'yi `linux-lab` container yolunda, macOS/Windows'ta veya WSL2'de yapan öğrenciler Adım 6g–6i'yi yapamaz; LAB-02-02 bu kısmı "eğitmen demosundan izleyin" diye bırakır. Sınıfta böyle öğrenciler varsa LAB-02-02'den hemen sonra yapın.

**Hazırlık:** İki SSH oturumu (A ve B). UBI image'ı önceden indirilmiş.

### B1 — Ağı ve container'ı kurun (oturum A, 1,5 dk)

```bash
sudo podman network create m02demo
sudo podman run -d --name m02demo-a --network m02demo registry.access.redhat.com/ubi10/ubi sleep infinity
BR=$(sudo podman network inspect m02demo --format '{{.NetworkInterface}}')
ip -br addr show "$BR"
sysctl net.ipv4.ip_forward
```

**Söyleyin:** "Podman ana makinede bir köprü arayüzü açtı ve ona container'ların ağ geçidi adresini verdi. `ip_forward = 1`: bu makine artık paketleri bir arayüzden diğerine iletebilir, yani bir yönlendirici."

### B2 — Maskeleme kuralını gösterin (oturum A, 1 dk)

```bash
sudo nft list ruleset | grep -n -i masquerade
```

**Söyleyin:** "Evdeki modemin içinde gizli duran kural bu. Kaynağı container ağı olan paketler dışarı çıkarken kaynak adresi bu makinenin adresine çevriliyor." (RHEL 10.3 / netavark 2.1.0'da eşleşen satır `ip daddr != 224.0.0.0/4 masquerade`'dir ve ağ başına ayrı bir zincirdedir; kaynak ağı göstermek için `sudo nft list table inet netavark | grep -B2 'daddr != 224.0.0.0/4 masquerade'` kullanın. Bkz. LAB-02-02 Adım 6h. Bu demo adımı provada ayrıca çalıştırılmadı; komutlar lab provasında çalıştı.)

### B3 — Kaynak adresin değiştiğini canlı gösterin (oturum A + B, 3 dk)

Oturum A:

```bash
sudo tcpdump -ni any -c 6 'tcp dst port 80 and tcp[tcpflags] & tcp-syn != 0'
```

Oturum B:

```bash
sudo podman exec m02demo-a curl -s -o /dev/null -w '%{http_code}\n' http://example.com/
```

**Gösterin:** Aynı SYN paketinin köprü tarafında container adresiyle (`10.89.x.x`), asıl arayüzde (`eth0`) makinenin adresiyle görünmesi. Aynı kaynak port numarasını işaretleyin.

**Söyleyin:** "Aynı paket, aynı kaynak port, iki farklı kaynak adres. NAT budur. GCP'de bu paket VPC'den çıkarken bir kez daha harici adrese çevrilir: iki NAT."

**Sınıfa sorun:** "Container bu makinenin kendi adresine `ping` atsa kaynak adres değişir mi?" (LAB-02-02 challenge'ı; yanıtı vermeyin, labda denesinler.)

### B4 — Temizlik (oturum A, 30 sn)

```bash
sudo podman rm -f m02demo-a
sudo podman network rm m02demo
unset BR
```

---

## Bir şey ters giderse (yedek plan)

| Sorun | Ne yapın |
|---|---|
| Sınıf ağında HTTPS çıkışı yok / `example.com`'a ulaşılamıyor | Adım 1'i README 5.7'deki açıklamalı örnek çıktı üzerinden anlatın. Adım 3–5'i `https://localhost:8443/` ile yapın: LAB-02-04 Adım 7a–7b'deki `openssl s_server`'ı önceden başlatın, `/etc/hosts`'ta `localhost` yerine `m02demo.test` adını kullanın. |
| Kurumsal TLS denetim proxy'si var | `issuer` satırında kurumun CA'sı görünür. Bunu öğretim anına çevirin: "ortadaki biri" burada kurumun kendisidir; güven deposuna kurumun CA'sı eklendiği için `verify ok` görüyoruz. |
| Adım 3'te zaman aşımı yerine anında `No route to host` geldi | Sorun değil: "yoldaki bir yönlendirici 'bu adrese yol yok' diye haber verdi". Refused ile farkını `curl` mesajının metninden okuyun. |
| `sudo tee` parola soruyor, demo akışı bozuluyor | Demodan hemen önce bir `sudo -v` çalıştırın; `sudo` kimlik bilgisini birkaç dakika önbelleğe alır. |
| Demo B'de `tcpdump` hiçbir şey yakalamıyor | İsteğin `http://` ile gittiğini ve yakalamanın önce başlatıldığını kontrol edin. Olmazsa LAB-02-02 Adım 6i'deki örnek çıktıyı yansıtın. |
| `/etc/hosts` bozuldu | `sudo cp /etc/hosts.m02demo.bak /etc/hosts` |

## Demodan sonra temizlik

```bash
grep -v '# M02-DEMO$' /etc/hosts | sudo tee /etc/hosts.m02demo.tmp >/dev/null
sudo cp /etc/hosts.m02demo.tmp /etc/hosts
sudo rm -f /etc/hosts.m02demo.tmp
grep -c 'M02-DEMO' /etc/hosts
sudo podman ps -a --filter name=m02demo --format '{{.Names}}'
unset IP
```

Beklenen: `0` ve boş bir container listesi. Ardından yedeği silin:

```bash
sudo rm -f /etc/hosts.m02demo.bak
```

> **Uyarı:** Yedeği, `grep -c` `0` yazdıktan ve `/etc/hosts` içeriğini `cat /etc/hosts` ile gözle kontrol ettikten **sonra** silin.
