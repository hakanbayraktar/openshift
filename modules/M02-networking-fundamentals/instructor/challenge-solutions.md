# M02 — Challenge Çözümleri ve Cevap Anahtarı

Bu dosya, M02'deki alıştırma ve challenge görevlerinin örnek çözümlerini, LAB-02-05 arıza kataloğunu ve değerlendirmede bakılacak noktaları içerir. Öğrencilerle paylaşılmaz; önce lablardaki ipuçlarını kullanmalarını isteyin.

Bütün çıktılar **örnek çıktıdır**; lab makinesinde gerçek bir çalıştırmadan alınmamıştır (durum: DOCUMENTED). "Yazar gözlemi" diye işaretlenen değerler 2026-12-07'de bir yazar bilgisayarından herkese açık DNS ve TLS sorgularıyla gözlenmiştir; kanıt (`evidence/`) sayılmaz ve zamanla değişebilir.

## İçindekiler

1. README 5.2 — Alıştırma seti (10 soru)
2. LAB-02-01 — Çalışma kâğıdı (S1–S4) ve challenge
3. LAB-02-02 — Challenge: container'dan ana makineye `ping`
4. LAB-02-03 — Challenge: yetkili sunucu, SOA, joker kayıt
5. LAB-02-04 — Challenge: sertifika zinciri ve SAN'a ad ekleme
6. LAB-02-05 — Arıza kataloğu (F1–F8), seviye 2 bileşimleri, değerlendirme

---

## 1. README 5.2 — Alıştırma seti

Öğrenciden önce blok yöntemiyle elle çözmesini, sonra `ipcalc` ile doğrulamasını isteyin. Aşağıdaki "Yol" satırları tahtada gösterilecek akıl yürütmedir.

| # | Yanıt | Yol |
|---|---|---|
| 1 | Ağ `192.168.50.192`, yayın `192.168.50.223`, ilk host `.193`, son host `.222`, **30** host | `/27` → maske `255.255.255.224`, blok boyu 256 − 224 = 32. Bloklar 0, 32, …, 192, 224; 200 → **192–223** bloğu. 2^5 − 2 = 30. |
| 2 | Ağ `10.32.0.0`, yayın `10.47.255.255` | `/12` → maske `255.240.0.0`; ilginç oktet **2.** oktet (240). Blok boyu 16; bloklar 0, 16, 32, 48; 45 → **32–47**. 3. ve 4. oktetler tamamen host'a aittir: ağda `0.0`, yayında `255.255`. |
| 3 | **16** | 2^(24 − 20) = 2^4 = 16. Alternatif: `/20` 4.096 adres, `/24` 256 adres → 4096 / 256 = 16. |
| 4 | `172.31.255.255` **özel**, `172.32.0.1` **genel** | `172.16.0.0/12` aralığı `172.16.0.0` – `172.31.255.255`'tir. `172.31.255.255` aralığın son adresidir (o `/12` bloğu tek bir alt ağ olarak kullanılsaydı yayın adresi olurdu) ama aralığın içindedir. `172.32.x.x` aralığın dışındadır. |
| 5 | `255.255.248.0` | 21 bit = 8 + 8 + 5. 3. oktette ilk 5 bit 1: 128 + 64 + 32 + 16 + 8 = 248. |
| 6 | İlk çift **aynı**, ikinci çift **farklı** alt ağda | `/28` → blok 16. 5 ve 14 → 0–15 bloğu (ağ `10.1.1.0`). 17 → 16–31 bloğu (ağ `10.1.1.16`). |
| 7 | **`/26`** (62 kullanılabilir host) | `/27` yalnızca 30 host verir, yetmez. `/26` 62 verir; 12 adres boşta kalır. |
| 8 | Her biri **`/26`**: `192.168.1.0/26`, `192.168.1.64/26`, `192.168.1.128/26`, `192.168.1.192/26` | Dörde bölmek için 2 bit ödünç alınır (2^2 = 4): 24 + 2 = 26. Blok boyu 64. |
| 9 | **512** node'a blok verilebilir; her node'da **510** Pod IP adresi | 2^(23 − 14) = 2^9 = 512 adet `/23`. Her `/23` 2^9 = 512 adrestir; OpenShift kurulum dokümantasyonu `hostPrefix: 23` için "510 (2^(32 − 23) − 2) pod IP addresses" der. |
| 10 | `2001:db8::1:0:0:1` | Baştaki sıfırlar atılır: `2001:db8:0:0:1:0:0:1`. İki adet ikişer gruplu sıfır dizisi var (3.–4. ve 6.–7. gruplar). `::` yalnızca **bir kez** kullanılabilir; eşit uzunlukta diziler varsa **ilki** kısaltılır (RFC 5952). |

**Soru 9 için ek not (yalnızca meraklı öğrenciye):** 510 adres kuramsal sınırdır. Gerçekte node başına çalışabilecek Pod sayısını kubelet'in `maxPods` ayarı belirler ve bu değer 510'dan küçüktür; ağ eklentisi de node alt ağından birkaç adresi kendi işleri için ayırır. Bu ayrıntılar M09 ve M14'te gelir; burada amaç yalnızca CIDR aritmetiğidir.

**Sık yanlışlar:**

- Soru 2'de 4. okteti ilginç oktet seçip `10.45.200.16` gibi bir sonuç bulmak. Düzeltme: "Maskenin 255 olmayan **ilk** okteti hangisi?" sorusunu sordurun.
- Soru 10'da `::` işaretini iki kez kullanmak (`2001:db8::1::1`). Bu geçersizdir; adres belirsiz hale gelir.
- Soru 4'te `172.31.255.255`'in "yayın adresi olduğu için özel değil" sanılması. Özel olmak bir aralık üyeliğidir.

Kaynak (soru 9): <https://github.com/openshift/openshift-docs/blob/enterprise-4.22/modules/installation-configuration-parameters.adoc> (`networking.clusterNetwork.hostPrefix` açıklaması, 2026-12-07'de kontrol edildi).

---

## 2. LAB-02-01 — Çalışma kâğıdı ve challenge

### Çalışma kâğıdı (S1–S4)

| # | Yanıt | Yol |
|---|---|---|
| S1 | Ağ `10.0.5.128`, yayın `10.0.5.255`, ilk host `10.0.5.129`, son host `10.0.5.254`, **126** host | `/25` → blok 128; 130 → 128–255 bloğu. 2^7 − 2 = 126. |
| S2 | `/24` ile **farklı** alt ağlar (`192.168.1.0` ve `192.168.2.0`). `/22` ile **aynı** alt ağ (`192.168.0.0/22`). | `/22` → maske `255.255.252.0`, ilginç oktet 3. oktet, blok 4: 0–3, 4–7, … 1 ve 2 aynı bloğa (0–3) düşer. Ön ek kısaldıkça alt ağ büyür ve daha fazla adresi kapsar. |
| S3 | **`/26`**, maske `255.255.255.192`; 62 − 50 = **12** adres boşta | Hızlı CIDR tablosu: `/27` → 30 (yetmez), `/26` → 62. |
| S4 | Ağ `172.16.96.0`, yayın `172.16.111.255`, **4.094** host; **evet**, özel aralıkta (`172.16.0.0/12`) | `/20` → 3. oktette blok 16; 100 → 96–111 bloğu. 2^12 − 2 = 4.094. |

`ipcalc` ile kontrol komutları (öğrencinin çalıştırması beklenir):

```bash
ipcalc 10.0.5.130/25
ipcalc -n 192.168.1.10/22
ipcalc -n 192.168.2.20/22
ipcalc 172.16.100.1/20
```

S2'de iki `ipcalc -n` komutu da `NETWORK=192.168.0.0` yazmalıdır.

**Değerlendirme:** S2'nin ikinci kısmında yalnızca "evet" yazan öğrenciye "neden?" diye sorun. Beklenen gerekçe: "`/22` ile iki adres de `192.168.0.0`–`192.168.3.255` aralığındadır; ağ adresleri aynıdır."

### Challenge 1 — Kira saati

**Toplam kira süresi:**

```bash
IFACE=$(ip -4 route show default | awk '{print $5; exit}')
nmcli -f DHCP4 device show "$IFACE" | grep -E 'dhcp_lease_time|expiry'
```

`dhcp_lease_time` sunucunun verdiği **toplam** kira süresidir (saniye). `expiry` kiranın biteceği anın Unix zaman damgasıdır (1970'ten beri geçen saniye); okunur hale getirmek için:

```bash
date -d @1796630400
```

(Sayıyı kendi `expiry` değerinizle değiştirin.)

**Kalan süre:**

```bash
ip -4 addr show "$IFACE" | grep valid_lft
```

`valid_lft` adresin geçerli kalacağı **kalan** süredir ve kira alındığından ya da son yenilendiğinden beri geçen süre kadar azalmıştır.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07):**

```text
DHCP4.OPTION[2]:                        dhcp_lease_time = 3600
DHCP4.OPTION[7]:                        expiry = 1796678969
       valid_lft 1920sec preferred_lft 1920sec
```

Bu provada `date -d @1796678969` komutu `Mon Dec  7 09:29:29 PM UTC 2026` yazdı; komut çalıştığında saat `08:57:29 PM` idi, yani kalan süre yaklaşık 32 dakika (1920 sn) ile tutarlıydı. GCP 1 saatlik kira verir; ev yönlendiricilerinde 86400 sn (1 gün) sık görülür.

**Neden farklı?** Biri sözleşmenin toplam süresi, diğeri sözleşmenin kalan süresidir.

**Yarı sürede ne olur?** İstemci, kira süresinin yaklaşık yarısında (DHCP'de T1 zamanlayıcısı, varsayılan olarak kiranın %50'si) kirayı veren sunucuya doğrudan bir REQUEST göndererek **yenileme** (renew) yapar. Sunucu yanıt vermezse kiranın yaklaşık %87,5'inde (T2) ağdaki herhangi bir sunucuya yayınla sorar (rebind). Kira tamamen biterse istemci adresi bırakır. Öğrencinin T1/T2 adlarını bilmesi beklenmez; "yarıda yenilemeye çalışır" yeterlidir.

**Kabul edilen diğer yollar:** `nmcli -f DHCP4` yerine `nmcli -g DHCP4 device show "$IFACE"`; GCP'de kalan süreyi `valid_lft` dışında göremeyen öğrencinin metadata ile uğraşması gerekmez.

**Sık yanlış:** `valid_lft` değerini toplam kira süresi sanmak. Statik adreste `valid_lft forever` görünür ve DHCP bölümü boştur; bu durumda doğru yanıt "kira yok, adres statik"tir.

### Challenge 2 — IPv6 tarafı

```bash
ip -6 addr show "$IFACE"
```

**Örnek çıktı (yerel VM; GCP'de alt ağ IPv6 etkin değilse yalnızca `fe80::` satırı görünür):**

```text
2: enp1s0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 ...
    inet6 2001:db8:1234:5678:5054:ff:fe12:3456/64 scope global dynamic noprefixroute
       valid_lft 86218sec preferred_lft 14218sec
    inet6 fe80::5054:ff:fe12:3456/64 scope link noprefixroute
       valid_lft forever preferred_lft forever
```

- `scope link` + `fe80::` → **yerel bağlantı** (link-local) adresi. Her IPv6 etkin arayüzde kendiliğinden oluşur.
- `scope global` → **genel** adres (varsa). Örnekteki `2001:db8::` öneki dokümantasyon önekidir; gerçek makinede sağlayıcının öneki görünür.

**Yerel bağlantı adresiyle dışarıya ulaşılabilir mi?** **Hayır.** `fe80::/10` adresleri yalnızca aynı fiziksel/yerel bağlantı üzerinde geçerlidir; yönlendiriciler bu adresleri kaynak veya hedef olarak taşıyan paketleri başka bir bağlantıya iletmez. Aynı ad her arayüzde tekrar kullanılabildiği için bu adreslere bağlanırken arayüz de belirtilmelidir (ör. `ping fe80::1%eth0`). Öğrencinin bu son ayrıntıyı bilmesi beklenmez.

**Değerlendirme:** "`scope link` = yalnızca bu bağlantı" ilişkisini kurması yeterlidir. GCP'de genel IPv6 adresi görmeyen öğrenciye "alt ağınız IPv6 etkin değil, bu normal" deyin.

---

## 3. LAB-02-02 — Challenge: `m02-a` ana makinenin kendi adresine `ping` atarsa

**Beklenen yanıt:** Lab makinesi paketleri **container'ın adresiyle** (`10.89.0.x`) görür; kaynak adres **değişmez**.

**Gerekçe:** Podman'ın maskeleme kuralı, paket ana makineden **dışarı çıkarken** (nftables'ta `postrouting` aşamasında) uygulanır. Hedef, ana makinenin kendi adreslerinden biri olduğunda paket köprüden gelir ve doğrudan ana makinenin kendisine teslim edilir (yerel teslim); hiçbir çıkış arayüzüne yönlendirilmediği için çıkış aşamasından geçmez ve maskelenmez. Ayrıca paket asıl arayüze (`eth0`) hiç uğramaz: hedef "yerel" olduğundan çekirdek onu köprüden alıp kendisine verir.

**Kanıt komutları:**

Hazırlık (Adım 6b–6d):

```bash
sudo podman network create m02net
sudo podman run -d --name m02-a --network m02net registry.access.redhat.com/ubi10/ubi sleep infinity
sudo podman exec m02-a dnf install -y iproute iputils
HOSTIP=$(ip -4 route show default | awk '{for (i=1; i<=NF; i++) if ($i=="src") {print $(i+1); exit}}')
echo "Ana makine adresi: $HOSTIP"
```

**Açıklama:** `HOSTIP` satırı varsayılan rota satırındaki `src` kelimesinden sonraki değeri, yani ana makinenin asıl adresini alır. (`m02-b`'ye bu challenge'da gerek yoktur.)

Birinci oturumda yakalama:

```bash
sudo tcpdump -ni any -c 4 icmp
```

İkinci oturumda (`HOSTIP`'i bu oturumda da tanımlayın):

```bash
sudo podman exec m02-a ping -c 2 "$HOSTIP"
```

**Gerçek çıktı (RHEL 10.3, GCP VM, Podman 6.1.4, 2026-12-08; ana makine adresi maskelendi):**

```text
06:27:22.951137 veth0 P   IP 10.89.0.2 > 10.0.0.10: ICMP echo request, id 6, seq 1, length 64
06:27:22.951140 podman1 In  IP 10.89.0.2 > 10.0.0.10: ICMP echo request, id 6, seq 1, length 64
06:27:22.951206 podman1 Out IP 10.0.0.10 > 10.89.0.2: ICMP echo reply, id 6, seq 1, length 64
06:27:22.951208 veth0 Out IP 10.0.0.10 > 10.89.0.2: ICMP echo reply, id 6, seq 1, length 64
```

(`veth0 P`: paket köprünün bağlantı noktasında "başka bir host'a giden" olarak görülür; hedef MAC köprünün kendisidir. Ayrıntısı lab 6i'de.)

Okunacak noktalar:

1. İstek `podman1` arayüzüne **`10.89.0.2` kaynağıyla** geliyor; dönüştürülmemiş.
2. Çıktıda asıl arayüzün (`ens4` / `eth0`) satırı **yok**: paket asıl arayüze gitmedi.
3. Yanıt, ana makinenin asıl adresinden (`10.0.0.10`) container'a dönüyor; kaynağı `10.89.0.0/24` olmadığı için o da maskelenmiyor.

**Karşılaştırma (LAB-02-02 Adım 6i):** `example.com`'a giden paket ana makineden asıl arayüz (`ens4`) üzerinden **dışarı çıktı**, bu yüzden kaynağı ana makinenin adresine (`10.0.0.10`) çevrildi. Fark, paketin makineden çıkıp çıkmamasıdır.

**Temizlik:**

```bash
sudo podman rm -f m02-a
sudo podman network rm m02net
unset HOSTIP
```

**Değerlendirme:** Tahmin yanlış olsa bile (çoğu öğrenci "kendi adresiyle görür" der) `tcpdump` çıktısını doğru okuyup gerekçeyi "NAT yalnızca dışarı çıkarken uygulanır" diye yazan öğrenci tam puan alır. Kanıt olarak yalnızca `podman1`/`veth` satırlarını gösterip `eth0` satırının yokluğunu yorumlamayan öğrenciye "paket `eth0`'a hiç gitti mi?" diye sorun.

**Prova (2026-12-08, RHEL 10.3 GCP VM):** Yukarıdaki komutlar aynen çalıştı ve tahmin edilen sonuç gözlendi. Container tarafı arayüz adı `veth0`'dır; netavark 2.1.0'ın maskeleme kuralı ağ başına ayrı bir zincirdedir (`ip daddr != 224.0.0.0/4 masquerade`; kaynak koşulu `POSTROUTING`'deki `jump` kuralında, bkz. lab 6h). `HOSTIP` satırı doğru adresi verdi.

---

## 4. LAB-02-03 — Challenge

### Görev 1 — `kubernetes.io` yetkili sunucusuna doğrudan soru

```bash
dig +short kubernetes.io NS
NS=$(dig +short kubernetes.io NS | head -1)
dig @"$NS" www.kubernetes.io
```

**Örnek çıktı (yazar gözlemi, 2026-12-07; kısaltılmış — 2026-12-08 RHEL 10.3 GCP VM provasında aynı kayıtlar ve `aa` bayrağı görüldü, yalnızca NS sırası farklıydı):**

```text
ns-cloud-a4.googledomains.com.
ns-cloud-a2.googledomains.com.
ns-cloud-a1.googledomains.com.
ns-cloud-a3.googledomains.com.
;; flags: qr aa rd; QUERY: 1, ANSWER: 3, AUTHORITY: 0, ADDITIONAL: 1
;; WARNING: recursion requested but not available
;; ANSWER SECTION:
www.kubernetes.io.      3600    IN      CNAME   kubernetes.io.
kubernetes.io.          3600    IN      A       15.197.167.90
kubernetes.io.          3600    IN      A       3.33.186.135
```

**Yorum:**

- Yanıt türü **`CNAME`**: `www.kubernetes.io` bir takma addır ve `kubernetes.io`'yu gösterir. Hedef ad aynı bölgede (zone) olduğu için yetkili sunucu `A` kayıtlarını da aynı yanıta eklemiştir.
- `aa` bayrağı **var**: yanıt bölgenin asıl sahibinden geliyor.
- TTL'ler tam değerdir (3600); önbellekten değil, bölge verisinden gelir.
- `recursion requested but not available`: yetkili sunucu başka alanlar için özyineleme yapmaz; hata değildir.

Ad sunucuları veya adresler değişmişse öğrencinin çıktısı farklı olur; değerlendirme yöntemi aynıdır.

### Görev 2 — `example.com` SOA kaydı

```bash
dig +noall +answer example.com SOA
```

**Örnek çıktı (yazar gözlemi, 2026-12-07; 2026-12-08 GCP VM provasında aynı SOA değerleri, TTL `1800`):**

```text
example.com.            1160    IN      SOA     elliott.ns.cloudflare.com. dns.cloudflare.com. 2422151317 10000 2400 604800 1800
```

SOA'daki yedi değer sırasıyla: birincil ad sunucusu, yöneticinin e-posta adresi (ilk nokta `@` yerine), seri numarası, yenileme (refresh), yeniden deneme (retry), sona erme (expire) ve **son değer**.

**Son değer neyi belirler?** Bu bölgedeki adlar için **olumsuz yanıtların** (`NXDOMAIN`, "bu ad için bu türde kayıt yok") önbellekte ne kadar tutulacağını. Kesin kural RFC 2308'dedir: olumsuz yanıtın önbellek süresi, SOA kaydının kendi TTL'si ile bu son değerden **küçük olanıdır**. Örnekte son değer 1800 saniyedir.

**Adım 4 ile ilişkisi:** Adım 4'teki `m02-boyle-bir-ad-yok.test` sorgusunun `NXDOMAIN` yanıtı, `AUTHORITY SECTION`'da **kök bölgenin** SOA kaydını taşıyordu (`.test` diye bir TLD kökte yok). O kaydın son değeri (örnekte 86400) çözümleyicinin bu "yok" yanıtını ne kadar hatırlayacağını belirler. README 12'deki senaryoda kayıt eklendikten sonra bazı geliştiricilerin hâlâ hata görmesinin nedeni budur.

**Değerlendirme:** "Son değer = olumsuz önbellek süresi" eşleşmesi yeterlidir. "SOA TTL'si ile küçük olanı" ayrıntısı artı puandır. Eski kaynaklarda son değer "minimum TTL" diye geçer; öğrenci bu adı kullanırsa yanlış değildir ama bugünkü anlamının olumsuz önbellek olduğunu belirtin.

### Görev 3 — Neden joker kayıt?

Örnek yanıt (iki cümle):

> "Bir OpenShift cluster'ında geliştiriciler her gün yeni `Route`'lar oluşturur; her biri için DNS'e tek tek `A` kaydı eklemek, DNS ekibine sürekli iş ve her dağıtımda bekleme demektir. `*.apps.<cluster>.<alan>` joker kaydı bütün bu adları önceden Ingress Controller'ın adresine yönlendirir; router da isteği `Host` başlığına (HTTPS'te SNI'ye) bakarak doğru uygulamaya iletir."

**Değerlendirme:** İki öğe aranır: (1) her yeni `Route` için DNS değişikliği gerekmemesi, (2) bütün adların aynı yere (router/Ingress Controller) gitmesi ve ayrımın `Host` başlığıyla yapılması. Yalnızca (1)'i yazan öğrenciye "Peki bütün adlar aynı IP'ye gidiyorsa router hangi uygulamayı seçeceğini nereden biliyor?" diye sorun.

---

## 5. LAB-02-04 — Challenge

### Görev 1 — `example.com` sertifika zinciri

```bash
openssl s_client -connect example.com:443 -servername example.com -showcerts < /dev/null 2>/dev/null \
  | grep -E '^ *[0-9]+ s:|^ +i:'
```

**Açıklama:** `-showcerts` sunucunun gönderdiği **bütün** sertifikaları yazdırır. Her sertifika için `N s:` satırı konuyu (subject), altındaki `i:` satırı vereni (issuer) gösterir. OpenSSL 3.x ayrıca anahtar ve geçerlilik bilgisi içeren `a:` ve `v:` satırları yazar; `grep` bunları süzer.

**Gerçek çıktı (RHEL 10.3 GCP VM, OpenSSL 3.5.9, 2026-12-08; 2026-12-07 yazar gözlemiyle aynı):**

```text
 0 s:CN=example.com
   i:C=US, O=SSL Corporation, CN=Cloudflare TLS Issuing ECC CA 3
 1 s:C=US, O=SSL Corporation, CN=Cloudflare TLS Issuing ECC CA 3
   i:C=US, O=SSL Corporation, CN=SSL.com TLS Transit ECC CA R2
 2 s:C=US, O=SSL Corporation, CN=SSL.com TLS Transit ECC CA R2
   i:C=US, O=SSL Corporation, CN=SSL.com TLS ECC Root CA 2022
 3 s:C=US, O=SSL Corporation, CN=SSL.com TLS ECC Root CA 2022
   i:C=GB, ST=Greater Manchester, L=Salford, O=Comodo CA Limited, CN=AAA Certificate Services
```

**Beklenen ok diyagramı (bu gözleme göre):**

```text
AAA Certificate Services (kök, istemcinin güven deposunda; zincirde YOK)
        │ imzaladı
        ▼
SSL.com TLS ECC Root CA 2022 (çapraz imzalı sürüm; zincirde 3 numara)
        │ imzaladı
        ▼
SSL.com TLS Transit ECC CA R2 (ara CA; 2)
        │ imzaladı
        ▼
Cloudflare TLS Issuing ECC CA 3 (ara CA; 1)
        │ imzaladı
        ▼
example.com (sunucu sertifikası; 0)
```

**Kök CA zincirde var mı? Neden?** Kendi kendini imzalamış (subject = issuer) bir kök sertifika zincirde **yoktur**. Sunucunun kökü göndermesi işe yaramaz: istemci bir köke, sunucu onu gönderdiği için değil, **kendi güven deposunda zaten bulunduğu için** güvenir. Bu yüzden sunucular yalnızca sunucu sertifikasını ve ara sertifikaları gönderir; TLS 1.3 belirtimi (RFC 8446) de kendinden imzalı kökün gönderilmeyebileceğini söyler.

**Bu gözlemdeki ilginç ayrıntı (artı puan):** Zincirdeki 3 numaralı sertifikanın adı "Root CA" olmasına rağmen subject ile issuer farklıdır: bu, `SSL.com TLS ECC Root CA 2022` kökünün daha eski bir kök (`AAA Certificate Services`) tarafından **çapraz imzalanmış** (cross-signed) sürümüdür. Yeni kökü güven deposunda henüz bulundurmayan eski istemciler, zinciri eski köke kadar izleyebilsin diye gönderilir. Güncel bir RHEL 10 güven deposu yeni köke zaten sahipse doğrulama 2 numarada da bitebilir.

**Değerlendirme:** Zincir uzunluğu ve CA adları öğrencinin çıktısında farklı olabilir (CA değişikliği, CDN bölgesi). Aranan şey yöntemdir: `s:`/`i:` satırlarını eşleyerek "her sertifikanın issuer'ı bir sonrakinin subject'idir" ilişkisini kurmak ve kökün neden gönderilmediğini açıklamak. Kurumsal bir TLS denetim proxy'si arkasındaki öğrencide zincirin tepesinde kurumun CA'sı görünür; bu da doğru bir gözlemdir (LAB-02-04 Eğitmen Notu).

### Görev 2 — `shop.m02.test` için geçerli sertifika

**Ne değişir?** Sertifikanın SAN listesine `DNS:shop.m02.test` eklenir; sunucu yeni sertifikayla **yeniden başlatılır**; `--cacert` yeni sertifikayı gösterir.

```bash
pkill -f 's_server -accept 127.0.0.1:8443'
mkdir -p ~/m02-tls && chmod 700 ~/m02-tls
openssl req -x509 -newkey rsa:2048 -noenc -days 1 \
  -keyout ~/m02-tls/key.pem -out ~/m02-tls/cert.pem \
  -subj "/CN=localhost" -addext "subjectAltName=DNS:localhost,IP:127.0.0.1,DNS:shop.m02.test"
openssl x509 -in ~/m02-tls/cert.pem -noout -ext subjectAltName
openssl s_server -accept 127.0.0.1:8443 -cert ~/m02-tls/cert.pem -key ~/m02-tls/key.pem -www < /dev/null > ~/m02-tls/server.log 2>&1 &
sleep 1
curl -sS --cacert ~/m02-tls/cert.pem --resolve shop.m02.test:8443:127.0.0.1 \
  -o /dev/null -w '%{http_code}\n' https://shop.m02.test:8443/
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
X509v3 Subject Alternative Name:
    DNS:localhost, IP Address:127.0.0.1, DNS:shop.m02.test
200
```

**Açıklama:**

- `pkill` eski sunucuyu durdurur; çalışan `s_server` sertifikayı yalnızca başlarken okur. Sertifikayı yenileyip sunucuyu yeniden başlatmayan öğrenci yine `(60)` ad uyuşmazlığı hatası alır (LAB-02-04 Sık Karşılaşılan Hatalar'daki son satırlardan biri).
- `-subj "/CN=shop.m02.test"` yapmak tek başına yeterli değildir: SAN varsa istemciler ad kontrolünü yalnızca SAN'a göre yapar, CN'ye bakmaz. CN'yi değiştirip SAN'ı eski haliyle bırakan öğrenci hata almaya devam eder; bu iyi bir öğrenme anıdır.
- Joker ad (`DNS:*.m02.test`) eklemek de kabul edilir; bu durumda hem `shop.m02.test` hem `baska.m02.test` çalışır. Öğrenci bunu yaptıysa `*.apps` joker sertifikasıyla bağlantısını kurmasını isteyin.

**Temizlik:**

```bash
pkill -f 's_server -accept 127.0.0.1:8443'
rm -rf ~/m02-tls
```

**Değerlendirme:** `200` çıktısı + "SAN'a ad ekledim ve sunucuyu yeniden başlattım" cümlesi. `-k` kullanan çözüm geçersizdir.

---

## 6. LAB-02-05 — Arıza kataloğu

Bu bölüm iki amaçla kullanılır: (1) eşli çalışmada partnerin uygulayacağı arıza komutları, (2) `scripts/m02/site-challenge.sh` betiğinin uyguladığı arızaların tanımı (kodlar betikle aynıdır). Betik repodadır ve RHEL 10.3 GCP VM'de prova edildi (2026-12-08, `evidence/LAB-02-05.md`). Arayüzü bu bölümün sonundaki "Betik: `scripts/m02/site-challenge.sh`" başlığındadır.

> **Uyarı:** Komutlar öğrencinin **kendi** lab makinesinde, LAB-02-05 Adım 1'deki sağlıklı kurulumdan sonra çalıştırılır. Yalnızca `# M02-LAB` ile biten `/etc/hosts` satırlarına, `~/m02-site/` klasörüne ve labın `http.server` sürecine dokunurlar. Partnere tek bir arıza kartı verin; komutları çalıştırdıktan sonra `clear` yapmasını isteyin.

**Belirtiler ve süreler RHEL 10.3 GCP VM provasından (2026-12-08) alınmıştır; sekiz arızanın hepsi betikle uygulandı ve aşağıdaki düzeltme komutlarıyla giderildi (her düzeltmeden sonra `check` dört satırda `OK`).** Kendi sınıf makinenizde her arızayı bir kez deneyin ve sapmaları `field-notes.md`'ye yazın.

### Özet tablo

| Kod | Arıza | Belirti (`curl -v` son satırı) | Belirtinin katmanı | Kök nedenin katmanı | Zorluk |
|---|---|---|---|---|---|
| F1 | Servis durdurulmuş | `curl: (7) … Could not connect to server` (anında) | Port | Port / servis | Kolay |
| F2 | `/etc/hosts` yanlış geri döngü adresi (`127.0.0.2`) | `(7)` refused; `Trying 127.0.0.2:8080` | Port | **Ad çözümleme** | Orta (belirti ≠ kök neden) |
| F3 | `index.html` okuma izni kaldırılmış | HTTP `404` | HTTP | **Dosya izinleri (M01)** | Orta (belirti ≠ kök neden) |
| F4 | Servis yanlış portta (8008) | `(7)` refused | Port | Port / servis yapılandırması | Kolay |
| F5 | Servis yanlış adreste dinliyor (`127.0.0.2`) | `(7)` refused; `Trying 127.0.0.1:8080` | Port | Servis dinleme adresi | Orta |
| F6 | `/etc/hosts` satırı silinmiş | `curl: (6) Could not resolve host` | Ad çözümleme | Ad çözümleme | Kolay |
| F7 | `/etc/hosts` yönlendirilmeyen adrese (`192.0.2.10`) | Uzun bekleme (~2 dk 14 sn), sonra `curl: (28)` | Yol / güvenlik duvarı | **Ad çözümleme** | İleri (belirti ≠ kök neden) |
| F8 | Süreç dondurulmuş (`SIGSTOP`) | Bağlanıyor ama yanıt gelmiyor; asılı kalıyor | HTTP / taşıma | Servis süreci | İleri |

Eğitmen notunda geçen "F2 ve F3" bu tablodaki iki "belirti ≠ kök neden" arızasıdır. F7 ve F8 seviye 2 ve hızlı öğrenciler içindir; ilk denemede vermeyin.

### Ortak yardımcı: `/etc/hosts` satırını değiştirme kalıbı

Arızalar ve düzeltmeler LAB-02-03 Adım 7c'deki güvenli kalıbı kullanır (`sed -i` yerine; container'da da çalışır):

```bash
grep -v '# M02-LAB$' /etc/hosts | sudo tee /etc/hosts.m02.tmp >/dev/null
echo "YENİ_SATIR # M02-LAB" | sudo tee -a /etc/hosts.m02.tmp >/dev/null
sudo cp /etc/hosts.m02.tmp /etc/hosts
sudo rm -f /etc/hosts.m02.tmp
```

`YENİ_SATIR` yerine arızaya göre satır yazılır. Doğru durum satırı: `127.0.0.1 shop.m02.test`.

---

### F1 — Servis durdurulmuş

**Partnerin komutu:**

```bash
pkill -CONT -f 'http.server.*m02-site'; pkill -f 'http.server.*m02-site'
clear
```

**Açıklama:** Desen port numarasına değil site klasörünün adına (`m02-site`) bakar; LAB-02-05 temizliğiyle aynı kalıptır. Önce `-CONT` gönderilir, çünkü durdurulmuş (F8) bir süreç `SIGTERM`'i devam ettirilene kadar bekletir.

**Beklenen belirti (gerçek çıktı, RHEL 10.3 GCP VM, `curl-8.12.1`, 2026-12-08):**

```text
* Host shop.m02.test:8080 was resolved.
* IPv4: 127.0.0.1
*   Trying 127.0.0.1:8080...
* connect to 127.0.0.1 port 8080 from 127.0.0.1 port 56268 failed: Connection refused
* Failed to connect to shop.m02.test port 8080 after 1 ms: Could not connect to server
curl: (7) Failed to connect to shop.m02.test port 8080 after 1 ms: Could not connect to server
```

**Teşhis yolu:** Ad doğru çözülüyor (`getent ahosts shop.m02.test` → `127.0.0.1`), `Trying` satırındaki adres doğru → port katmanı: `ss -tlnp | grep 8080` boş, `ps -ef | grep '[h]ttp.server'` boş.

**Düzeltme:**

```bash
nohup python3 -m http.server 8080 --bind 127.0.0.1 --directory ~/m02-site > ~/m02-site.log 2>&1 &
```

**Örnek kök neden:** "Web sunucusu süreci çalışmıyordu; 127.0.0.1:8080'de dinleyen olmadığı için bağlantı reddediliyordu."

---

### F2 — `/etc/hosts` yanlış geri döngü adresi

**Partnerin komutu:**

```bash
grep -v '# M02-LAB$' /etc/hosts | sudo tee /etc/hosts.m02.tmp >/dev/null
echo "127.0.0.2 shop.m02.test # M02-LAB" | sudo tee -a /etc/hosts.m02.tmp >/dev/null
sudo cp /etc/hosts.m02.tmp /etc/hosts
sudo rm -f /etc/hosts.m02.tmp
clear
```

**Neden bu belirti?** Linux'ta `127.0.0.0/8` aralığının tamamı makinenin kendisidir. Paket `127.0.0.2`'ye gider, ama sunucu yalnızca `127.0.0.1`'de dinlediği için o adreste dinleyen yoktur ve çekirdek bağlantıyı reddeder. Belirti port katmanında görünür, kök neden ad çözümlemededir.

**Beklenen belirti (gerçek çıktı, RHEL 10.3 GCP VM, `curl-8.12.1`, 2026-12-08):**

```text
* IPv4: 127.0.0.2
*   Trying 127.0.0.2:8080...
* connect to 127.0.0.2 port 8080 from 127.0.0.1 port 43054 failed: Connection refused
curl: (7) Failed to connect to shop.m02.test port 8080 after 3 ms: Could not connect to server
```

**Teşhis yolu:** Öğrenci büyük olasılıkla önce `ss`'e bakar ve servisin **çalıştığını** görür (`127.0.0.1:8080`). Kilit gözlem: `Trying 127.0.0.2` ile `ss`'teki `127.0.0.1` uyuşmuyor. `getent ahosts shop.m02.test` → `127.0.0.2`; `grep -n shop.m02.test /etc/hosts` yanlış satırı gösterir. Takılırsa İpucu 2.

**Düzeltme:**

```bash
grep -v '# M02-LAB$' /etc/hosts | sudo tee /etc/hosts.m02.tmp >/dev/null
echo "127.0.0.1 shop.m02.test # M02-LAB" | sudo tee -a /etc/hosts.m02.tmp >/dev/null
sudo cp /etc/hosts.m02.tmp /etc/hosts
sudo rm -f /etc/hosts.m02.tmp
```

**Yanlış "çözüm":** Servisi `--bind 127.0.0.2` ile yeniden başlatmak. `curl` `200` döner ama "beklenen doğru durum"a aykırıdır; `check` port satırında `FAIL` verir. Bunu yapan öğrenciyle "belirtiyi mi, kök nedeni mi düzelttin?" konuşmasını yapın.

**Örnek kök neden:** "`/etc/hosts`'ta `shop.m02.test` adı `127.0.0.1` yerine `127.0.0.2`'ye eşlenmişti; istemci, sunucunun dinlemediği bir adrese bağlanmaya çalıştığı için bağlantı reddediliyordu."

---

### F3 — `index.html` okuma izni kaldırılmış

**Partnerin komutu:**

```bash
chmod 000 ~/m02-site/index.html
clear
```

**Neden bu belirti?** Python'un `http.server` modülü klasör istendiğinde `index.html`'in var olup olmadığına bakar, sonra dosyayı açmaya çalışır; açamazsa (izin hatası) `404 File not found` döner. Sunucu çalışıyor, ağ sağlam, ama içerik okunamıyor.

> **Not:** Sunucu root olarak çalışıyorsa izinler root'u durdurmaz ve arıza görünmez. LAB-02-05'te sunucu öğrencinin kendi kullanıcısıyla başlatılır.

**Beklenen belirti (gerçek çıktı, RHEL 10.3 GCP VM, `curl-8.12.1`, 2026-12-08):** (kısaltılmış)

```text
* Connected to shop.m02.test (127.0.0.1) port 8080
> GET / HTTP/1.1
> Host: shop.m02.test:8080
< HTTP/1.0 404 File not found
```

Sunucu kaydında (`tail ~/m02-site.log`): `code 404, message File not found`.

**Teşhis yolu:** Ad, yol ve port katmanları sağlam (`Connected`); HTTP katmanında `404`. Dosya var mı? `ls -l ~/m02-site/` → `----------` izinleri. Takılırsa İpucu 3.

**Düzeltme:**

```bash
chmod 644 ~/m02-site/index.html
```

(`chmod u+r` da yeterlidir; "sizin tarafınızdan okunabilir" koşulunu sağlar.)

**Örnek kök neden:** "`~/m02-site/index.html` dosyasının bütün izinleri kaldırılmıştı; sunucu süreci dosyayı okuyamadığı için `404` dönüyordu."

---

### F4 — Servis yanlış portta

**Partnerin komutu:**

```bash
pkill -f 'http.server 8080'
nohup python3 -m http.server 8008 --bind 127.0.0.1 --directory ~/m02-site > ~/m02-site.log 2>&1 &
clear
```

**Beklenen belirti:** F1 ile aynı (`(7)`, `Trying 127.0.0.1:8080`).

**Teşhis yolu:** F1'den farkı: `ps -ef | grep '[h]ttp.server'` bir süreç gösterir; `ss -tlnp | grep python3` → `127.0.0.1:8008`.

**Düzeltme:**

```bash
pkill -f 'http.server 8008'
nohup python3 -m http.server 8080 --bind 127.0.0.1 --directory ~/m02-site > ~/m02-site.log 2>&1 &
```

**Yanlış "çözüm":** `curl http://shop.m02.test:8008/` ile `200` almak ve "düzeldi" demek. Runbook'a aykırıdır (siteyi başka bir porta taşımak çözüm sayılmaz).

**Temizlikte dikkat:** Öğrenci arızayı düzeltmeden bırakırsa 8008'deki süreç çalışmaya devam eder. Labın temizlik komutları (`pkill -CONT -f 'http.server.*m02-site'; pkill -f 'http.server.*m02-site'`) ve betiğin `reset` alt komutu süreci port numarasına değil site klasörüne göre bulduğu için onu da durdurur; port numarasına göre yazılmış eski bir komut (`pkill -f 'http.server 8080'`) durdurmaz. Ders sonu kontrolünde 8008'i de arayın (`notes.md` bölüm 7).

**Örnek kök neden:** "Sunucu 8080 yerine 8008 portunda başlatılmıştı; istemci 8080'e bağlandığı için bağlantı reddediliyordu."

---

### F5 — Servis yanlış adreste dinliyor

**Partnerin komutu:**

```bash
pkill -f 'http.server 8080'
nohup python3 -m http.server 8080 --bind 127.0.0.2 --directory ~/m02-site > ~/m02-site.log 2>&1 &
clear
```

**Beklenen belirti:** `(7)` refused; `Trying 127.0.0.1:8080`.

**Teşhis yolu:** `ss -tlnp | grep 8080` → `127.0.0.2:8080`. Port doğru, adres yanlış. F2'nin aynası: F2'de istemci yanlış adrese gidiyordu, burada sunucu yanlış adreste dinliyor. İki öğrenci bu iki arızayı aldıysa kapanışta yan yana karşılaştırın.

**Düzeltme:**

```bash
pkill -f 'http.server 8080'
nohup python3 -m http.server 8080 --bind 127.0.0.1 --directory ~/m02-site > ~/m02-site.log 2>&1 &
```

**Örnek kök neden:** "Sunucu `127.0.0.1` yerine `127.0.0.2` adresinde dinliyordu; ad `127.0.0.1`'e çözüldüğü için bağlantı reddediliyordu."

---

### F6 — `/etc/hosts` satırı silinmiş

**Partnerin komutu:**

```bash
grep -v '# M02-LAB$' /etc/hosts | sudo tee /etc/hosts.m02.tmp >/dev/null
sudo cp /etc/hosts.m02.tmp /etc/hosts
sudo rm -f /etc/hosts.m02.tmp
clear
```

**Beklenen belirti (gerçek çıktı, RHEL 10.3 GCP VM, `curl-8.12.1`, 2026-12-08):**

```text
* Could not resolve host: shop.m02.test
curl: (6) Could not resolve host: shop.m02.test
```

**Teşhis yolu:** `getent ahosts shop.m02.test` boş; `grep shop.m02.test /etc/hosts` boş. `dig shop.m02.test` → `NXDOMAIN`; bu **beklenen** bir sonuçtur, çünkü ad DNS'te hiçbir zaman yoktu (LAB-02-05 Sık Karşılaşılan Hatalar, 2. satır).

**Düzeltme:** F2'deki düzeltme komutu (doğru satırı ekler).

**Örnek kök neden:** "`/etc/hosts`'taki `shop.m02.test` satırı silinmişti; ad başka hiçbir kaynakta tanımlı olmadığı için çözülemiyordu."

---

### F7 — `/etc/hosts` yönlendirilmeyen adrese (ileri)

**Partnerin komutu:**

```bash
grep -v '# M02-LAB$' /etc/hosts | sudo tee /etc/hosts.m02.tmp >/dev/null
echo "192.0.2.10 shop.m02.test # M02-LAB" | sudo tee -a /etc/hosts.m02.tmp >/dev/null
sudo cp /etc/hosts.m02.tmp /etc/hosts
sudo rm -f /etc/hosts.m02.tmp
clear
```

**Beklenen belirti:** Labdaki sağlık kontrolü komutunda zaman sınırı olmadığı için `curl` **uzun süre asılı kalır**: provada (RHEL 10.3 GCP VM, 2026-12-08) 2 dk 14 sn bekledi ve `curl: (28) Failed to connect to shop.m02.test port 8080 after 133737 ms: Could not connect to server` yazdı (çekirdeğin SYN yeniden deneme süresi). Öğrenciye `Ctrl+C` ile kesip `--connect-timeout 5` eklemesini önerin:

```bash
curl -v --connect-timeout 5 http://shop.m02.test:8080/
```

**Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08):**

```text
*   Trying 192.0.2.10:8080...
curl: (28) Connection timed out after 5002 milliseconds
```

Bazı ağlarda anında `No route to host` gelebilir. Betiğin `check` alt komutu F7 sırasında `curl -m 5` kullandığı için yaklaşık 5 saniyede biter (provada 5,2 sn).

**Teşhis yolu:** Belirti "timeout = yol veya güvenlik duvarı" diye okunur ve öğrenci rotaya, güvenlik duvarına bakmaya başlar. Kilit gözlem yine `Trying` satırıdır: `192.0.2.10` beklenen adres değil. Bu arıza, bölüm 11'deki sıranın (önce ad çözümleme, sonra yol) neden önemli olduğunu gösterir.

**Düzeltme:** F2'deki düzeltme komutu.

**Örnek kök neden:** "`/etc/hosts`'ta `shop.m02.test` internette yönlendirilmeyen bir dokümantasyon adresine (`192.0.2.10`) eşlenmişti; paketler yanıtsız kaldığı için bağlantı zaman aşımına uğruyordu."

---

### F8 — Süreç dondurulmuş (ileri)

**Partnerin komutu:**

```bash
pkill -STOP -f 'http.server 8080'
clear
```

**Açıklama:** `-STOP` sürece `SIGSTOP` sinyali gönderir: süreç ölmez, yalnızca **durur** ve CPU'ya hiç çıkmaz. Dinleyen soket açık kalır.

**Neden bu belirti?** TCP üçlü el sıkışmasını uygulama değil **çekirdek** tamamlar; bağlantı, uygulama onu kabul edene kadar dinleyen soketin kuyruğunda bekler. Bu yüzden `curl` bağlanır ve isteğini gönderir, ama donmuş uygulama hiç yanıt vermez.

**Beklenen belirti (gerçek çıktı, RHEL 10.3 GCP VM, 2026-12-08; zaman sınırıyla, kısaltılmış):**

```bash
curl -v -m 5 http://shop.m02.test:8080/
```

```text
*   Trying 127.0.0.1:8080...
* Connected to shop.m02.test (127.0.0.1) port 8080
> GET / HTTP/1.1
> Host: shop.m02.test:8080
>
* Request completely sent off
* Operation timed out after 5003 milliseconds with 0 bytes received
* closing connection #0
curl: (28) Operation timed out after 5003 milliseconds with 0 bytes received
```

**Teşhis yolu:**

- `Connected` satırı var: ad, yol ve port sağlam. Bu bir **ağ** zaman aşımı değildir (README 5.6'daki timeout'ta `Connected` satırı hiç görünmez).
- `ps -o pid,stat,cmd -C python3` → `STAT` sütununda `T` (stopped, durdurulmuş).
- `ss -tln | grep 8080` → dinleyen sokette `Recv-Q` sıfırdan büyük: kabul edilmeyi bekleyen bağlantılar kuyrukta. Provada bir `curl` denemesinden sonra `LISTEN 1      5          127.0.0.1:8080` görüldü; `ps` `STAT` sütunu `T` idi.

**Düzeltme:**

```bash
pkill -CONT -f 'http.server 8080'
```

Alternatif: süreci öldürüp yeniden başlatmak. **Tuzak:** Durdurulmuş bir sürece düz `kill PID` (`SIGTERM`) gönderildiğinde sinyal süreç devam ettirilene kadar bekler; süreç ölmez ve yeni sunucu `OSError: [Errno 98] Address already in use` hatası verir (provada gözlendi; `kill -CONT PID` gönderilince bekleyen `SIGTERM` işlenir ve süreç kapanır). Öğrenci bu tuzağa düşerse `kill -9 PID` veya önce `kill -CONT PID` gerektiğini birlikte bulun.

**Örnek kök neden:** "Web sunucusu süreci durdurulmuş (`SIGSTOP`) durumdaydı; çekirdek bağlantıları kabul ediyor ama uygulama istekleri işlemediği için yanıt gelmiyordu."

---

### Seviye 2 — İki arıza bileşimleri (`break 2`)

Kural: biri **ad çözümleme** grubundan (F2, F6, F7), biri **servis/içerik** grubundan (F1, F3, F4, F5, F8). Akış şemasında yukarıdan aşağı ilerleyen öğrenci önce ad arızasını bulur; düzelttiğinde belirti değişir.

| Bileşim | Belirti 1 | Birinci düzeltmeden sonraki belirti 2 | Öğretilen şey |
|---|---|---|---|
| F6 + F1 | `(6)` çözülemiyor | `(7)` refused | En basit iki aşamalı teşhis |
| F2 + F3 | `(7)` refused, `Trying 127.0.0.2` | `404` | "Belirti ≠ kök neden" iki kez |
| F7 + F4 | Zaman aşımı | `(7)` refused (servis 8008'de) | Timeout'tan refused'a geçiş: ağ yolu düzeldi, sorun artık serviste |
| F6 + F5 | `(6)` | `(7)` refused, `ss` → `127.0.0.2:8080` | Dinleme adresi okuma |
| F2 + F8 | `(7)` refused | Bağlanıyor ama yanıt yok | En zor bileşim; yalnızca hızlı öğrencilere |

**Değerlendirme:** Teşhis kaydında iki ayrı bölüm ve "birinci düzeltmeden sonra belirti X'ten Y'ye değişti" cümlesi.

### LAB-02-05 değerlendirme ölçütü

| Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|
| Teşhis sırası | Rastgele komutlar; servis hemen yeniden başlatılmış | En az üç katman için komut ve gözlem yazılı | Katmanlar akış şeması sırasıyla; her katmanda "sağlam/bozuk" kararı kanıta dayalı |
| Kök neden cümlesi | "Site bozuktu", "DNS sorunu" gibi genel | Neyin bozulduğunu söylüyor | "Neyin, nerede, neden" üçünü de içeriyor (örnek cümleler yukarıda) |
| Düzeltme | Runbook dışı (başka port, `0.0.0.0`, `127.0.0.2`'de dinletme) | Runbook'a uygun | Runbook'a uygun **ve** en küçük değişiklik (ör. F3'te yalnızca `chmod`) |

### Betik: `scripts/m02/site-challenge.sh`

Betik normal kullanıcıyla çalıştırılır (`sudo` ile değil); yalnızca `/etc/hosts` düzenlerken kendisi `sudo` çağırır. Doğrulama durumu: `DOCUMENTED` · VM provası: geçti (RHEL 10.3 GCP VM, 2026-12-08; bütün alt komutlar, F1–F8, `break 2`, grup kuralı, `sudo` reddi, `reset` ve `reset --yes`). Provada `status` alt komutunun `Tagged hosts` satırı F6 etkinken `0` yazıp arızayı ele veriyordu; betik bu sayıyı arıza etkinken gizleyecek biçimde düzeltildi.

| Alt komut | Davranış |
|---|---|
| `setup` | Runbook'taki sağlıklı durumu kurar (`~/m02-site/index.html`, `/etc/hosts` içinde tek `127.0.0.1 shop.m02.test # M02-LAB` satırı, `127.0.0.1:8080`'de `http.server`), ardından `check` çalıştırır. Tekrar çalıştırılabilir. |
| `break [1\|2]` | 1 (varsayılan) veya 2 rastgele arıza uygular. Seçimi yalnızca `~/.m02-site-challenge.state` dosyasına yazar, ekrana yazmaz. `break 2` yukarıdaki grup kuralına uyar (biri F2/F6/F7, biri F1/F3/F4/F5/F8). Seviye 1 havuzu F1–F6'dır. Betik root olarak çalışıyorsa F3 havuzdan çıkar (root her dosyayı okur). |
| `break --fault F2[,F3]` | Eğitmen provası için belirli arızaları uygular ve kodları ekrana yazar. İki kod verilirse grup kuralı denetlenir. |
| `check` | Runbook'un dört satırını (ad çözümleme, içerik, servis, sağlık kontrolü) ayrı ayrı `OK`/`FAIL` yazar; hepsi `OK` ise `0` ile çıkar. Ad çözümleme satırı `getent ahostsv4` ile IPv4 sonucuna bakar; sağlık kontrolü `curl -m 5` kullanır (F7 ve F8'de asılı kalmaz); servis satırı yalnızca `127.0.0.1:8080`'de dinleyen, durdurulmamış (F8) lab sürecini kabul eder. |
| `status` | Kurulumun ve arızanın etkin olup olmadığını arıza kodunu göstermeden yazar. Arıza etkinken `/etc/hosts` satır sayısını da gizler (`Tagged hosts : hidden while a break is active`). |
| `reveal` | Uygulanan arıza kodlarını ve kısa açıklamalarını yazar (challenge'ı bitirir). |
| `reset [--yes]` | `~/m02-site`'ı sunan `http.server` süreçlerini port numarasından bağımsız durdurur (F4'teki 8008 dahil; F8'de önce `SIGCONT`), `# M02-LAB` satırlarını ve `/etc/hosts.m02.tmp` dosyasını kaldırır, `~/m02-site`, `~/m02-site.log`, `~/m02-site.pid` ve durum dosyasını siler. `~/m02-site` içinde labın oluşturmadığı dosyalar varsa onay ister; `--yes` sormadan siler. |

`/etc/hosts` değişiklikleri yalnızca `# M02-LAB` ile biten satırlara dokunur ve `sed -i` yerine yukarıdaki "geçici dosya + `cp`" kalıbını kullanır (dosyanın inode'u, izni ve SELinux etiketi korunur).
