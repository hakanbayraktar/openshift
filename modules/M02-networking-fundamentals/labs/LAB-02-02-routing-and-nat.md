# LAB-02-02 — Routing ve NAT'ı Gözlemleme

Bu labda lab makinenizin routing tablosunu okur, çekirdeğin bir paketi nereye göndereceğini sorgular, yolu izler, dışarıya hangi adresle çıktığınızı görür ve Podman ile kurduğunuz küçük bir container ağında yönlendirmeyi ve NAT'ı kendi gözünüzle izlersiniz.

| | |
|---|---|
| **Modül** | M02 — Ağ Temelleri |
| **Seviye** | Seviye 0 |
| **Süre** | ~25 dk (image indirme ve paket kurulum beklemesi hariç) |
| **Uyumlu ortamlar** | RHEL 10 makinesi (GCP VM / yerel VM); WSL2 kısmen; yedek: `linux-lab` container (kısmen) |
| **Gerekli yetki** | Adım 1–5 normal kullanıcı; Adım 6 `sudo` (root olarak Podman ağı, `tcpdump`, `nft`) |
| **Öğrenci başına ortam** | Kendi lab makinesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## Amaç

Bu lab sonunda:

- `ip route` çıktısındaki varsayılan rotayı ve doğrudan bağlı ağları **yorumlayabileceksiniz**.
- `ip route get` ile çekirdeğin belirli bir hedef için verdiği yönlendirme kararını **gösterebileceksiniz**.
- `ip neigh` ile ağ geçidinin MAC adresini, `tracepath` ile yol üzerindeki atlamaları **gözlemleyebileceksiniz**.
- Özel adresinizle dışarıdan göründüğünüz adres arasındaki farkı **gösterip** NAT ile **açıklayabileceksiniz**.
- Bir Linux makinesinin container'lar için nasıl yönlendirici ve NAT cihazı gibi davrandığını `tcpdump` ile **gösterebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** 18 dk · **Temizlik:** 4 dk
- **Uzun bekleme:** Adım 6'da UBI image'ının ilk indirilmesi ve container içinde paket kurulumu (ağ hızınıza göre 1–3 dk, ölçülmedi).
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] `LAB-02-01` tamamlandı (çalışma tablonuz elinizde).
- [ ] M02 ders notunun 5.3 (Routing ve NAT) bölümünü okudunuz.
- [ ] Araçlar: `ip`, `ping`, `tracepath` (README bölüm 3). Adım 6 için `podman` ve `tcpdump` (adımın içinde kurulur).
- [ ] Lab makinesi internete çıkabiliyor (UBI image'ı `registry.access.redhat.com` adresinden indirilecek).
- [ ] Ön kontrol:

```bash
ip -4 route show default
command -v ping tracepath
```

Beklenen: Bir `default via …` satırı ve iki komutun yolu.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 (yerel VM) | DOCUMENTED | — |
| RHEL 10 (GCP VM) | DOCUMENTED · VM provası: geçti (2026-12-08) | `/32` maske nedeniyle aynı alt ağdaki adresler de ağ geçidi üzerinden gider; ağ geçidi `ping`'e yanıt vermez ve `tracepath`'te hiçbir atlama yanıt vermez (Adım 3–4); harici adres arayüzde görünmez (Adım 5). |
| WSL2 içinde RHEL | Kısmen | Adım 1–5 çalışır; ağ geçidi Windows makinenizdir. Adım 6 (root olarak Podman) WSL2'de doğrulanmadı. |
| `linux-lab` container | Kısmen | Adım 1–4 container'ın kendi ağ görünümünü gösterir. Adım 6'nın yalnızca 6a–6f kısmı, ana bilgisayarınızda rootless Podman ile yapılabilir; 6g–6i (köprü, NAT kuralı, `tcpdump`) yapılamaz. "Container yolunda farklılıklar" kutusuna bakın. |

## Senaryo

LAB-02-01'de makinenizin adresini ve ağ geçidini buldunuz. Şimdi bir paketin bu bilgilerle **nereye** gittiğini izleyeceksiniz: önce makinenin kendi kararlarını, sonra yolun kendisini, sonra da evden veya buluttan dışarı çıkarken adresin nasıl değiştiğini. Son adımda Podman ile iki container'lık küçük bir ağ kuracaksınız. Burada Podman, Linux çekirdeğinin yönlendirme ve NAT özelliklerini kullanarak lab makinenizi küçük bir yönlendiriciye çevirir; bu sayede normalde modemin veya bulut ağının içinde gizli kalan NAT'ı doğrudan gözlemleyebilirsiniz.

```mermaid
flowchart LR
    A["m02-a<br/>10.89.0.x"] --- BR["Podman köprüsü<br/>10.89.0.1 (ağ geçidi)"]
    B["m02-b<br/>10.89.0.y"] --- BR
    BR -- "yönlendirme + maskeleme<br/>(lab makinesinin çekirdeği)" --> NIC["Lab makinesi arayüzü<br/>ör. 10.128.0.5"]
    NIC --> GW["Ev modemi / bulut ağı<br/>(ikinci NAT)"] --> NET(("İnternet"))
```

Oluşturulacaklar (Adım 6): `m02net` adlı Podman ağı, `m02-a` ve `m02-b` adlı iki container, UBI 10 image'ı. Temizlikte container'lar ve ağ kaldırılır; UBI image'ını silmek isteğe bağlıdır (M03'te yeniden kullanılabilir, Temizlik bölümündeki `podman rmi` komutu).

## Adımlar

### Adım 1 — Routing tablosunu okuyun

```bash
ip route
```

**Açıklama:** IPv4 routing tablosunu gösterir. Her satır bir kuraldır: "Bu hedefe giden paketleri şu ağ geçidine / şu arayüze gönder."

**Örnek çıktı (yerel VM):**

```text
default via 192.168.122.1 dev enp1s0 proto dhcp src 192.168.122.50 metric 100
192.168.122.0/24 dev enp1s0 proto kernel scope link src 192.168.122.50 metric 100
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; adresler maskelendi):**

```text
default via 10.0.0.1 dev ens4 proto dhcp src 10.0.0.10 metric 100
10.0.0.1 dev ens4 proto dhcp scope link src 10.0.0.10 metric 100
```

Satırları README 5.3'teki tabloya göre okuyun:

- Yerel VM'de ikinci satır **bütün alt ağın** (`/24`) doğrudan bağlı olduğunu söyler: o alt ağdaki bir adrese paket ağ geçidine uğramadan gider.
- GCP VM'de ikinci satır yalnızca **ağ geçidinin kendisine** giden bir host rotasıdır. Adres `/32` olduğu için alt ağın geri kalanı "doğrudan bağlı" sayılmaz; aynı alt ağdaki başka bir VM'e giden paket bile `default` kuralıyla ağ geçidine gider (README 5.9).

Sonraki adımlar için ağ geçidini ve arayüzü değişkenlere alın:

```bash
IFACE=$(ip -4 route show default | awk '{print $5; exit}')
GW=$(ip -4 route show default | awk '{print $3; exit}')
echo "Arayüz: $IFACE  Ağ geçidi: $GW"
```

**Açıklama:** Varsayılan rota satırında 3. kelime ağ geçidi adresi, 5. kelime arayüz adıdır.

**Doğrulama:** `echo` satırı boş olmayan iki değer yazdı ve ağ geçidi LAB-02-01 tablonuzdakiyle aynı.

### Adım 2 — Çekirdeğe sorun: "Bu paket nereye gider?"

`ip route get`, paketi göndermeden çekirdeğin hangi kuralı seçeceğini gösterir. Üç farklı hedef için sorun:

```bash
ip route get 8.8.8.8
ip route get 127.0.0.1
ip route get "$GW"
```

**Açıklama:** `8.8.8.8` Google'ın genel DNS çözümleyicisidir (internette bir hedef); `127.0.0.1` makinenin kendisidir; `$GW` ağ geçidinizdir.

**Örnek çıktı (GCP VM):**

```text
8.8.8.8 via 10.128.0.1 dev eth0 src 10.128.0.5 uid 1000
    cache
local 127.0.0.1 dev lo src 127.0.0.1 uid 1000
    cache <local>
10.128.0.1 dev eth0 src 10.128.0.5 uid 1000
    cache
```

| Hedef | Karar | Neden? |
|---|---|---|
| `8.8.8.8` | `via 10.128.0.1` | Hiçbir özel kurala uymuyor → `default` kuralı → ağ geçidine. |
| `127.0.0.1` | `local … dev lo` | Makinenin kendisi; paket hiç dışarı çıkmaz, `lo` arayüzünde kalır. |
| Ağ geçidi | `dev eth0` (via yok) | Doğrudan bağlı; ağ geçidine giderken başka bir ağ geçidi gerekmez. |

> **Düşünün:** `ip route get 10.128.0.3` (kendi alt ağınızda, başka bir adres) için ne yazar? Yerel VM'deyseniz kendi alt ağınızdan bir adresle deneyin (ör. `192.168.122.3`). Tahmininizi yazın, sonra çalıştırın. GCP ile yerel VM arasında fark var mı? (README 5.9)

**Doğrulama:** Üç komutun çıktısında `via` olan ve olmayan satırları ayırt edebiliyorsunuz.

### Adım 3 — Komşu tablosu: ağ geçidinin MAC adresi

Paket ağ geçidine gönderilirken IP başlığındaki hedef değişmez; değişen, Ethernet çerçevesindeki hedef MAC adresidir. Çekirdek bu MAC adresini ARP ile öğrenir. Önce ağ geçidine birkaç paket gönderin, sonra komşu tablosuna bakın:

```bash
ping -c 3 "$GW"
ip neigh show dev "$IFACE"
```

**Açıklama:**

- `ping -c 3` hedefe üç ICMP yankı isteği (echo request) gönderir ve yanıtları bekler. `-c` (count) vermezseniz `Ctrl+C`'ye basana kadar sürer.
- `ip neigh show dev …` o arayüzde öğrenilmiş IP–MAC eşleşmelerini gösterir.

**Örnek çıktı (ağ geçidi `ping`'e yanıt veren bir ağda):**

```text
PING 10.128.0.1 (10.128.0.1) 56(84) bytes of data.
64 bytes from 10.128.0.1: icmp_seq=1 ttl=64 time=0.412 ms
64 bytes from 10.128.0.1: icmp_seq=2 ttl=64 time=0.198 ms
64 bytes from 10.128.0.1: icmp_seq=3 ttl=64 time=0.205 ms

--- 10.128.0.1 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2034ms
rtt min/avg/max/mdev = 0.198/0.271/0.412/0.099 ms
10.128.0.1 lladdr 42:01:0a:80:00:01 REACHABLE
```

| Parça | Anlamı |
|---|---|
| `time=0.412 ms` | Gidiş-dönüş süresi (round-trip time). Aynı ağdaki bir cihaz için 1 ms'nin altı olağandır. |
| `0% packet loss` | Gönderilen bütün paketlere yanıt geldi. |
| `lladdr 42:01:…` | Ağ geçidinin MAC (bağlantı katmanı) adresi. |
| `REACHABLE` | Eşleşme yeni doğrulandı. Bir süre sonra `STALE` olur; bu bir hata değil, "yeniden doğrulanması gerekebilir" demektir. |

> **Not:** Ağ geçidi `ping`'e yanıt vermeyebilir (bazı ağlarda ICMP kapalıdır). Bu durumda `ping` `100% packet loss` der, ama `ip neigh` satırı yine de görünür; çünkü ARP, ICMP'den bağımsız çalışır ve ağ geçidinin MAC adresi zaten öğrenilmiştir. GCP VM'inde durum tam olarak budur:

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; adresler maskelendi):**

```text
PING 10.0.0.1 (10.0.0.1) 56(84) bytes of data.

--- 10.0.0.1 ping statistics ---
3 packets transmitted, 0 received, 100% packet loss, time 2053ms

10.0.0.1 lladdr 42:01:0a:00:00:01 REACHABLE
```

Aynı VM'den `ping -c 2 8.8.8.8` yanıt alır; yani ICMP'yi engelleyen VM değil, ağ geçidinin kendisidir.

**Doğrulama:** `ip neigh` çıktısında ağ geçidinizin adresi ve bir `lladdr` değeri var.

### Adım 4 — Yolu izleyin: `tracepath`

```bash
tracepath -n -m 15 8.8.8.8
```

**Açıklama:** `tracepath`, paketlerin hedefe giderken geçtiği yönlendiricileri (atlamaları) sırayla listeler. Çalışma ilkesi şudur: her yönlendirici paketi iletirken yaşam süresi sayacını (TTL) bir azaltır; sayaç sıfırlanınca gönderene haber verir. `-n` adları çözmeden yalnızca IP gösterir (daha hızlı); `-m 15` en fazla 15 atlamaya bakar. `tracepath` root yetkisi istemez.

**Örnek çıktı (kısaltılmış; atlamalar sizde tamamen farklı olacaktır):**

```text
 1?: [LOCALHOST]                      pmtu 1460
 1:  10.128.0.1                                            0.512ms
 2:  no reply
 3:  no reply
 4:  192.0.2.17                                            1.934ms
 5:  8.8.8.8                                               2.411ms reached
     Resume: pmtu 1460 hops 5 back 5
```

| Parça | Anlamı |
|---|---|
| `1: 10.128.0.1` | İlk atlama: varsayılan ağ geçidiniz. Adım 1'deki `via` adresiyle aynı olmalıdır. |
| `no reply` | O atlama yanıt göndermedi. Yönlendiriciler bu tür mesajları sık sık kısıtlar veya engeller; yolun koptuğu anlamına **gelmez**. |
| `reached` | Hedefe ulaşıldı. |
| `pmtu 1460` | Yol boyunca geçebilen en büyük paket boyu (MTU). Ayrıntısı M12'de. |

`traceroute` da aynı işi yapar ve farklı yöntemler sunar; kullanmak isterseniz `traceroute -n -m 15 8.8.8.8`.

> **Not:** Kurumsal ağlarda ve bazı bulut ağlarında `tracepath` hiç hedefe ulaşmayabilir ("no reply" satırlarıyla biter). Bu labda önemli olan **ilk atlamanın ağ geçidiniz olduğunu** görmektir.

> **Not (GCP VM):** GCP'de bu adımın sonucu farklıdır. Provada 15 atlamanın hepsi `no reply` oldu, ilk atlama (ağ geçidi) dahil; komut yaklaşık 50 saniye sürdü ve `Too many hops: pmtu 1460` satırıyla bitti. `ping -t 1 8.8.8.8` (TTL 1) denemesi de yanıt almadı: GCP ağı yolu izlemek için gereken ICMP "süre aşıldı" (time exceeded) mesajlarını VM'e döndürmüyor. GCP'de bu adımdan yalnızca `pmtu 1460` değerini not edin; ilk atlama gözlemini yerel VM'de veya kendi bilgisayarınızda (`tracepath`/`traceroute`, Windows'ta `tracert`) yapın. Beklemeyi kısaltmak için `-m 5` kullanabilirsiniz.
>
> **Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; kısaltılmış):**
>
> ```text
>  1?: [LOCALHOST]                      pmtu 1460
>  1:  no reply
>  2:  no reply
> ...
> 15:  no reply
>      Too many hops: pmtu 1460
>      Resume: pmtu 1460
> ```

**Doğrulama:** Çıktının ilk atlaması (`1:`) ağ geçidinizin adresi. İlk atlama da `no reply` ise ağ geçidiniz bu tür yanıtları göndermiyordur (GCP'de beklenen durum); bunu not edin ve devam edin.

### Adım 5 — Dışarıdan nasıl görünüyorsunuz? (NAT)

Makinenizin arayüzündeki adres özel bir adrestir (LAB-02-01). İnternetteki bir sunucu ise sizi **genel** bir adresle görür. Aradaki dönüşüm NAT'tır. Ortamınıza uyan yolu izleyin.

#### GCP VM

Harici adresinizi metadata sunucusundan okuyun ve arayüzünüzde olup olmadığına bakın:

```bash
EXT=$(curl -s -H "Metadata-Flavor: Google" http://metadata.google.internal/computeMetadata/v1/instance/network-interfaces/0/access-configs/0/external-ip)
echo "Harici adres metadata'da: ${EXT:-yok}"
[ -n "$EXT" ] && ip -4 addr show | grep -cF "$EXT"
```

**Açıklama:** İlk komut VM'in ilk ağ arayüzüne bağlı harici IPv4 adresini değişkene alır (çıktıyı ekrana yazdırmıyoruz). `${EXT:-yok}` değişken boşsa `yok` yazar; VM'inize harici adres verilmemişse bu normaldir. Üçüncü satırdaki `[ -n "$EXT" ]` değişkenin boş olmadığını sınar; `&&` sayesinde sayım yalnızca harici adres varsa yapılır (boş bir desenle `grep` her satırı eşleştirir ve yanıltıcı bir sayı verirdi). `grep -c` bu adresin arayüz listesinde kaç kez geçtiğini sayar; `-F` (fixed strings) deseni düz metin olarak arar, böylece adresteki noktalar "herhangi bir karakter" anlamına gelmez. Harici adres yoksa üçüncü satır hiçbir şey yazmaz.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; adresler maskelendi):**

```text
Harici adres metadata'da: 203.0.113.10
0
```

`0`, harici adresin VM'in hiçbir arayüzünde **bulunmadığını** gösterir. VM yalnızca iç adresini (`10.0.0.10`) bilir; dışarı çıkan paketlerin kaynak adresini Google'ın ağı bire bir NAT ile harici adrese çevirir (README 5.9). Harici adres "yok" ise VM'iniz internete Cloud NAT gibi paylaşımlı bir NAT üzerinden çıkıyor olabilir veya hiç çıkamıyordur.

> **Uyarı:** Harici adresinizi notlarınıza, ekran görüntülerine veya sohbet kanallarına yazmayın.

#### Yerel VM, WSL2 veya ev / ofis ağı

Dışarıdan göründüğünüz adresi, isteğinizi alan bir sunucuya sorarak öğrenebilirsiniz. Aşağıdaki sorgu, Cisco'nun OpenDNS çözümleyicisine "beni hangi adresten görüyorsun?" diye sorar:

```bash
dig -4 +short myip.opendns.com @resolver1.opendns.com
```

**Açıklama:** `dig` bir DNS sorgusu gönderir (ayrıntısı LAB-02-03'te). `@resolver1.opendns.com` sorgunun bu sunucuya gitmesini, `-4` IPv4 kullanılmasını, `+short` yalnızca yanıtın yazılmasını sağlar. Bu sunucu `myip.opendns.com` adına, sorguyu gönderen adresi yanıt olarak döner. Bu, üçüncü taraf bir hizmettir; çalışmazsa veya kurumunuzun ağı dış DNS sorgularını engelliyorsa adımı atlayın.

**Örnek çıktı:**

```text
198.51.100.7
```

Bu adresi `ip -4 -br addr` çıktısıyla karşılaştırın: arayüzünüzde görünmüyorsa aranızda en az bir NAT vardır (ev modemi; yerel VM'de ayrıca sanallaştırma yazılımının NAT'ı; WSL2'de Windows'un NAT'ı).

**Doğrulama:** Arayüzünüzdeki özel adres ile dışarıdan görünen adresin farklı olduğunu gösterdiniz ve bunun NAT'tan kaynaklandığını bir cümleyle yazabiliyorsunuz.

### Adım 6 — Kendi küçük yönlendiricinizi izleyin: Podman ağı

Bu adımda lab makinenizde Podman ile bir container ağı kurarsınız. Podman ana makinede bir köprü arayüzü oluşturur, container'lara bu köprünün alt ağından özel adresler verir ve dışarı giden trafiği ana makinenin adresine maskeler. Yani modemin içinde gizli kalan işi, burada lab makinenizin çekirdeği yapar ve siz hepsini görebilirsiniz.

> **Not:** Bu adımda Podman'ı `sudo` ile, yani root olarak çalıştırıyoruz. Nedeni şudur: root olarak kurulan container ağının köprüsü ve NAT kuralları doğrudan ana makinede görünür. Normal kullanıcıyla (rootless) çalışan Podman bu ağı gözden saklı ayrı bir ad alanında kurar. Container'ları günlük işte rootless çalıştırmak daha güvenlidir; bu M03'ün konusudur. Container kavramının kendisi de M03'te anlatılacak; şimdilik container'ı "kendi ağ arayüzü olan hafif bir Linux ortamı" olarak düşünün.

#### 6a — Araçları hazırlayın

```bash
sudo dnf install -y podman tcpdump
```

**Açıklama:** `podman` container aracı, `tcpdump` ağ arayüzlerinden geçen paketleri yakalayıp gösteren araçtır. Kuruluysa `dnf` "Nothing to do" der.

> **Not (GCP VM, 2026-12-08):** GCP'deki RHEL 10.3 imajında ikisi de kurulu gelmez. Provada `podman-6.1.4-1.el10_3` (ağ katmanı `netavark-2.1.0`, `aardvark-dns`, `passt` bağımlılıklarıyla, toplam 13 paket, 24 MB indirme) ve `tcpdump-4.99.4-10.el10` kuruldu. RHUI depolarıyla `sudo dnf` sorunsuz çalıştı.

#### 6b — Ağı oluşturun ve inceleyin

```bash
sudo podman network create m02net
sudo podman network inspect m02net
```

**Açıklama:** `podman network create` yeni bir köprü (bridge) ağı oluşturur ve ona boştaki bir özel alt ağ atar. `inspect` ağın ayrıntılarını JSON biçiminde gösterir.

**Gerçek çıktı (RHEL 10.3, Podman 6.1.4, 2026-12-08; kısaltılmış):**

```text
m02net
[
     {
          "name": "m02net",
          "driver": "bridge",
          "network_interface": "podman1",
          "subnets": [
               {
                    "subnet": "10.89.0.0/24",
                    "gateway": "10.89.0.1"
               }
          ],
          "dns_enabled": true,
          ...
     }
]
```

| Alan | Anlamı |
|---|---|
| `network_interface` | Ana makinede oluşturulacak köprü arayüzünün adı. |
| `subnet` | Container'lara adres verilecek alt ağ (README 5.2'deki hesapla: `/24` → 254 host). |
| `gateway` | Container'ların varsayılan ağ geçidi. Bu adres köprü arayüzüne, yani **ana makinenin kendisine** verilecek. |
| `dns_enabled` | Bu ağdaki container'lar birbirlerinin adını çözebilecek. |

Değerleri değişkenlere alın (kendi çıktınızdaki değerler kullanılır):

```bash
BR=$(sudo podman network inspect m02net --format '{{.NetworkInterface}}')
echo "Köprü arayüzü: $BR"
```

**Açıklama:** `--format` JSON'un tamamı yerine yalnızca istenen alanı yazdırır.

#### 6c — İki container başlatın

```bash
sudo podman run -d --name m02-a --network m02net registry.access.redhat.com/ubi10/ubi sleep infinity
sudo podman run -d --name m02-b --network m02net registry.access.redhat.com/ubi10/ubi sleep infinity
```

**Açıklama:**

- `podman run -d` bir image'dan yeni bir container başlatır ve arka plana alır. Image yoksa önce indirir.
- `--name` container'a bir ad verir; aynı ağdaki diğer container'lar bu adla ona ulaşabilecek.
- `--network m02net` container'ı az önce oluşturduğunuz ağa bağlar.
- `registry.access.redhat.com/ubi10/ubi` Red Hat'in ücretsiz dağıtılabilen RHEL 10 tabanlı image'ıdır (Universal Base Image).
- `sleep infinity` container'ın kapanmadan beklemesini sağlayan komuttur.

#### 6d — Ağ araçlarını container'a kurun

UBI image'ı küçüktür; `ping` komutu içinde gelmez (`ip` ve `curl` gelir; 2026-12-08'deki `ubi10/ubi` image'ında `iproute` ve `curl` kurulu, `iputils` kurulu değildi). `m02-a` container'ına kurun:

```bash
sudo podman exec m02-a dnf install -y iproute iputils
```

**Açıklama:** `podman exec CONTAINER KOMUT`, çalışan bir container'ın içinde komut çalıştırır. Paketler UBI'nin abonelik gerektirmeyen depolarından gelir. `iproute` zaten kurulu olduğu için `dnf` yalnızca `iputils`'i kurar (provada ~2,5 sn sürdü).

#### 6e — Container'ın gözünden ağ

```bash
sudo podman exec m02-a ip -br addr
sudo podman exec m02-a ip route
sudo podman exec m02-a cat /etc/resolv.conf
```

**Gerçek çıktı (RHEL 10.3 GCP VM, Podman 6.1.4, 2026-12-08; proje kimliği maskelendi):**

```text
lo               UNKNOWN        127.0.0.1/8 ::1/128
eth0@if4         UP             10.89.0.2/24 fe80::c836:66ff:feb2:a2da/64
default via 10.89.0.1 dev eth0 proto static metric 100
10.89.0.0/24 dev eth0 proto kernel scope link src 10.89.0.2
search dns.podman europe-west1-b.c.<PROJE_ID>.internal c.<PROJE_ID>.internal google.internal
nameserver 10.89.0.1
```

`search` satırında `dns.podman`'dan sonra ana makinenin arama alanları da görünür; Podman bunları ana makinenin `/etc/resolv.conf` dosyasından kopyalar.

Container'ın kendi arayüzü, kendi adresi (`10.89.0.2/24`) ve kendi routing tablosu var. Varsayılan ağ geçidi `10.89.0.1`, yani Adım 6b'deki `gateway`. DNS sunucusu da aynı adres: Podman'ın ağ için çalıştırdığı küçük DNS sunucusu bu adreste dinler.

#### 6f — Aynı ağda iletişim: ağ geçidi gerekmez

```bash
sudo podman exec m02-a ping -c 2 m02-b
sudo podman exec m02-a ip route get "$(sudo podman inspect m02-b --format '{{.NetworkSettings.Networks.m02net.IPAddress}}')"
```

**Açıklama:** İlk komut `m02-a`'dan `m02-b`'ye **adıyla** ping atar; ad, ağın DNS sunucusu tarafından çözülür. İkinci komut önce `podman inspect` ile `m02-b`'nin adresini bulur, sonra `m02-a`'nın içinde o adres için yönlendirme kararını sorar.

**Gerçek çıktı (RHEL 10.3, Podman 6.1.4, 2026-12-08; kısaltılmış):**

```text
PING m02-b.dns.podman (10.89.0.3) 56(84) bytes of data.
64 bytes from m02-b (10.89.0.3): icmp_seq=1 ttl=64 time=0.042 ms
64 bytes from m02-b (10.89.0.3): icmp_seq=2 ttl=64 time=0.098 ms
...
10.89.0.3 dev eth0 src 10.89.0.2 uid 0
    cache
```

`via` yok: iki container aynı alt ağda, paket doğrudan gider (README 5.3, birinci durum). Adla ping'in çalışması da 2. durağın (ad çözümleme) container ağındaki karşılığıdır.

#### 6g — Ana makinenin gözünden: ağ geçidi benim

```bash
ip -br addr show "$BR"
ip route | grep "$BR"
sysctl net.ipv4.ip_forward
```

**Açıklama:** İlk komut köprü arayüzünün adresini, ikincisi köprü için eklenmiş rotayı, üçüncüsü çekirdekte IP iletiminin açık olup olmadığını gösterir.

**Gerçek çıktı (RHEL 10.3, Podman 6.1.4, 2026-12-08):**

```text
podman1          UP             10.89.0.1/24 fe80::c4a3:f2ff:fe16:283c/64
10.89.0.0/24 dev podman1 proto kernel scope link src 10.89.0.1
net.ipv4.ip_forward = 1
```

Container'ların ağ geçidi olan `10.89.0.1` ana makinenin köprü arayüzündedir. `ip_forward = 1`, çekirdeğin bir arayüzden gelen paketi başka bir arayüze **iletmesine** izin verildiğini gösterir. Bu iki koşul, lab makinenizi container'lar için bir yönlendirici yapar (README 5.3, "Linux bir yönlendirici olabilir").

#### 6h — NAT kuralını bulun

Podman'ın ağ katmanı (netavark), dışarı çıkan trafiği maskeleyen bir kural ekler. Kuralı arayın:

```bash
sudo nft list ruleset | grep -n -i masquerade
```

**Açıklama:** `nft list ruleset` çekirdeğin paket filtreleme ve NAT kurallarını (nftables) listeler; `grep -i masquerade` maskeleme kurallarını süzer, `-n` satır numarasını gösterir.

**Gerçek çıktı (RHEL 10.3, Podman 6.1.4 / netavark 2.1.0, 2026-12-08; satır numaraları sizde farklı olur):**

```text
425:		meta mark & 0x00002000 == 0x00002000 masquerade
460:		ip daddr != 224.0.0.0/4 masquerade
```

İkinci satır aradığınız kuraldır, ama kaynak ağ bu satırda yazmaz. netavark, ağ başına ayrı bir zincir (chain) kurar; kaynak koşulu o zincire atlayan kuraldadır. Bağlamı görmek için:

```bash
sudo nft list table inet netavark | grep -B2 'daddr != 224.0.0.0/4 masquerade'
```

**Gerçek çıktı (aynı prova):**

```text
	chain nv_709c4762_10_89_0_0_nm24 {
		ip daddr 10.89.0.0/24 accept
		ip daddr != 224.0.0.0/4 masquerade
```

`POSTROUTING` zincirinde `ip saddr 10.89.0.0/24 jump nv_709c4762_10_89_0_0_nm24` kuralı vardır. İkisi birlikte kabaca şunu söyler: "Kaynağı `10.89.0.0/24` olan paketler, hedef yine aynı ağ değilse ve çoklu yayın (multicast) değilse, dışarı çıkarken kaynak adresini çıkış arayüzünün adresiyle değiştir." İlk satırdaki `meta mark … masquerade` kuralı, port yönlendirmesinde işaretlenen paketler içindir; bu labda kullanılmaz. Çıktı boşsa netavark iptables kullanacak biçimde yapılandırılmış olabilir; o durumda `sudo iptables -t nat -S | grep -i masq` deneyin (bu yol provada denenmedi; RHEL 10.3'te varsayılan nftables'tır).

#### 6i — Kaynak adresin değiştiğini görün

Şimdi `m02-a`'dan dışarıya bir HTTP isteği gönderirken paketleri iki ayrı noktada yakalayacaksınız: köprüde (NAT öncesi) ve asıl arayüzde (NAT sonrası).

Lab makinesine **ikinci bir SSH oturumu** açın. **Birinci oturumda** yakalamayı başlatın:

```bash
sudo tcpdump -ni any -c 6 'tcp dst port 80 and tcp[tcpflags] & tcp-syn != 0'
```

**Açıklama:**

- `tcpdump` arayüzlerden geçen paketleri yakalar. `-n` adresleri ada çevirmez (port numaraları yine `http` gibi adla görünür; onları da sayı görmek için `-nn` kullanılır); `-i any` bütün arayüzleri dinler ve her satırda paketin hangi arayüzde görüldüğünü yazar; `-c 6` altı paket yakalayınca durur.
- Tırnak içindeki filtre yalnızca hedef portu 80 olan ve SYN bayrağı taşıyan paketleri, yani **yeni bağlantıların ilk paketini** seçer.

**İkinci oturumda** container'dan bir istek gönderin:

```bash
sudo podman exec m02-a curl -s -o /dev/null -w '%{http_code}\n' http://example.com/
```

**Açıklama:** `curl` `example.com`'a düz HTTP isteği gönderir; `-w '%{http_code}\n'` yalnızca durum kodunu yazar. UBI 10 image'ında `curl` hazır gelir (`curl-8.12.1`, 2026-12-08); `curl: executable file not found` görürseniz `sudo podman exec m02-a dnf install -y curl` ile kurun. (UBI 10'da ayrı bir `curl-minimal` paketi yoktur.)

Birinci oturumda `Ctrl+C`'ye basın (altı paket yakalanmadıysa).

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-08; tek oturum yolu, kısaltılmış, iç adres maskelendi):**

```text
200
06:26:43.620772 veth0 P   IP 10.89.0.2.33612 > 172.66.147.243.http: Flags [S], seq 617234890, ...
06:26:43.620775 podman1 In  IP 10.89.0.2.33612 > 172.66.147.243.http: Flags [S], seq 617234890, ...
06:26:43.620800 ens4  Out IP 10.0.0.10.33612 > 172.66.147.243.http: Flags [S], seq 617234890, ...
```

Aynı SYN paketi üç noktada görünüyor. Kaynak adrese bakın:

- `veth0` ve `podman1` (container tarafı, NAT öncesi): kaynak **`10.89.0.2`**, yani container'ın adresi.
- `ens4` (asıl arayüz, NAT sonrası): kaynak **`10.0.0.10`**, yani lab makinesinin adresi.
- `veth0` satırındaki `P` yönü "başka bir host'a giden paket" demektir: `veth0` köprünün bir bağlantı noktasıdır ve paketin hedef MAC adresi `veth0`'ın değil köprünün (`podman1`) kendisidir.

Tek bağlantı yalnızca üç SYN satırı üretir; `-c 6`'ya ulaşılmadığı için yakalama, `Ctrl+C`'ye (tek oturum yolunda `timeout 20`'ye) kadar sürer. `example.com`'un adresi sizde farklı olabilir.

Kaynak adres, paket köprüden asıl arayüze geçerken maskelendi; kaynak port (`33612`) aynı kaldı. GCP'de bu paket VPC'den internete çıkarken bir kez daha (bire bir NAT ile harici adrese) dönüştürülür; ev ağında ise modeminiz aynı işi yapar. Toplam iki NAT.

> **Tek oturumla çalışıyorsanız:** Yakalamayı arka planda zaman sınırıyla başlatıp ardından isteği gönderebilirsiniz:
>
> ```bash
> sudo timeout 20 tcpdump -ni any -c 6 'tcp dst port 80 and tcp[tcpflags] & tcp-syn != 0' &
> sleep 2
> sudo podman exec m02-a curl -s -o /dev/null -w '%{http_code}\n' http://example.com/
> wait
> ```
>
> `timeout 20` yakalamayı en geç 20 saniyede durdurur; `&` arka plana alır; `wait` arka plandaki işin bitmesini bekler.

**Doğrulama:** `tcpdump` çıktısında aynı bağlantının (aynı kaynak port numarası) container adresiyle ve lab makinesi adresiyle görüldüğü iki satırı gösterebiliyorsunuz; `curl` `200` (veya bir `3xx`) yazdı.

> **Container yolunda farklılıklar (`linux-lab`):** Adım 1–4'ü `linux-lab` içinde çalıştırdığınızda container'ın kendi ağ görünümünü görürsünüz. Rootless Podman'ın varsayılan ağ yöntemi (`pasta`) ana makinenin adres ve rota bilgilerini container'a kopyalayabilir; bu yüzden çıktı ana makinenize benzeyebilir (davranış doğrulanmalı). Adım 6 için `linux-lab`'in içinden değil, **ana bilgisayarınızın terminalinden** ve `sudo` olmadan şunları yapın: `podman network create m02net`, ardından iki container'ı `"$LINUX_LAB_IMAGE"` image'ıyla `--network m02net` seçeneğiyle başlatın ve 6e–6f'yi `podman exec` ile tekrarlayın (`linux-lab` image'ında ağ araçları hazır olmalıdır; doğrulanmalı). 6g–6i yapılamaz: rootless ağın köprüsü ana makinede görünmez, macOS ve Windows'ta ise Podman machine sanal makinesinin içindedir. Bu kısmı eğitmen demosundan izleyin.

## Doğrulama

Lab başarıyla tamamlandıysa:

- [ ] `ip route` çıktısındaki varsayılan rotayı ve ağ geçidini gösterip satırın her parçasını açıklayabiliyorsunuz.
- [ ] `ip route get` ile `via` olan ve olmayan kararları ayırt ettiniz.
- [ ] `ip neigh` çıktısında ağ geçidinin MAC adresi var; `tracepath`'in ilk atlaması ağ geçidiniz (veya neden olmadığını açıklayabiliyorsunuz).
- [ ] Özel adresiniz ile dışarıdan görünen adresinizin farklı olduğunu gösterdiniz.
- [ ] `m02-a` ve `m02-b` birbirine adıyla `ping` atabildi.
- [ ] `tcpdump` çıktısında kaynak adresin container adresinden lab makinesi adresine dönüştüğünü gösterdiniz.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `ping` `100% packet loss` diyor | Hedef veya aradaki ağ ICMP'yi engelliyor | Hedef kapalı demek değildir. `ip neigh` (ağ geçidi için) veya `curl` (bir web sunucusu için) ile başka bir katmandan deneyin. |
| `ping: connect: Network is unreachable` | Varsayılan rota yok | `ip route` çıktısını kontrol edin; LAB-02-01 Adım 3–4'e dönün. |
| `tracepath` yalnızca `no reply` satırları gösteriyor | Ara yönlendiriciler yanıt vermiyor veya ağ bu trafiği engelliyor | Normaldir; ilk atlamaya ve `reached` satırına bakın. Kurumsal ağda farklı bir ağdan deneyin. |
| `dig … @resolver1.opendns.com` zaman aşımına uğruyor | Ağınız dış DNS sunucularına doğrudan sorguyu engelliyor | Adımı atlayın; durumu not edin. |
| `Error: netavark: network already exists m02net` | Önceki bir denemeden kalan ağ | `sudo podman network rm m02net` (önce o ağdaki container'ları silin) ve 6b'yi tekrarlayın. |
| `Error: … the container name "m02-a" is already in use` | Önceki denemeden kalan container | `sudo podman rm -f m02-a m02-b` ve 6c'yi tekrarlayın. |
| `podman exec m02-a dnf install …` depo hatası veriyor | Lab makinesi `registry.access.redhat.com` / UBI depolarına ulaşamıyor (proxy, güvenlik duvarı) | `curl -sI https://cdn-ubi.redhat.com` ile erişimi kontrol edin; kurumsal ağda proxy gerekebilir. |
| `ping m02-b` "Name or service not known" diyor | Container'lar farklı ağlarda veya ağ DNS'i kapalı | `sudo podman inspect m02-b --format '{{.NetworkSettings.Networks}}'` ile ağı kontrol edin; ikisini de `--network m02net` ile başlatın. |
| `nft list ruleset` çıktısında `masquerade` yok | Ağ katmanı iptables sürücüsü kullanıyor | `sudo iptables -t nat -S \| grep -i masq` deneyin. |
| `tcpdump` hiçbir şey yakalamıyor | Filtre yazım hatası (tırnaklar), istek 80 yerine 443'e gitti veya yakalama başlamadan istek gönderildi | Filtreyi tek tırnak içinde aynen yazın; isteği `http://` ile gönderin; önce yakalamayı başlatın. |

## Temizlik

Adım 6'da oluşturulan container'ları ve ağı kaldırın:

```bash
sudo podman rm -f m02-a m02-b
sudo podman network rm m02net
unset IFACE GW EXT BR
```

**Açıklama:** `podman rm -f` container'ları (çalışıyorlarsa önce durdurarak) siler; `-f` (force) çalışan container'ın da silinmesini sağlar. Komut her container için yaklaşık 10 saniye bekleyip `StopSignal SIGTERM failed to stop container m02-a in 10 seconds, resorting to SIGKILL` uyarısı yazar: `sleep infinity` kapatma sinyalini dikkate almaz, Podman da süre dolunca container'ı zorla kapatır. Bu bir hata değildir; beklemek istemezseniz `sudo podman rm -f -t 0 m02-a m02-b` yazın. `podman network rm` ağı ve ana makinedeki köprü arayüzünü kaldırır; netavark NAT kurallarını da temizler. `unset` shell değişkenlerini siler.

UBI image'ı diskte yaklaşık 220 MB yer kaplar (`podman images`, 2026-12-08). M03'te yeniden kullanılabilir; yer açmak isterseniz silin:

```bash
sudo podman rmi registry.access.redhat.com/ubi10/ubi
```

`podman` ve `tcpdump` paketlerini kaldırmanız gerekmez; sonraki modüllerde kullanılacak.

**Temizliği doğrulama:**

```bash
sudo podman ps -a --filter name=m02-
sudo podman network ls
```

Beklenen: İlk komut yalnızca başlık satırını yazar (container yok); ikinci komutun listesinde `m02net` yok (yalnızca Podman'ın varsayılan `podman` ağı kalır). `ip -br addr` çıktısında Adım 6g'deki köprü arayüzü artık görünmez.

## Challenge

Rehbersiz ek görev. Container'ları ve `m02net` ağını yeniden oluşturun (Adım 6b–6d) ve şu soruyu yanıtlayın:

**`m02-a`, lab makinesinin kendi asıl adresine (`$IFACE` üzerindeki adres) `ping` atarsa, lab makinesi bu paketleri hangi kaynak adresle görür: `10.89.0.x` mi, yoksa kendi adresi mi? Neden?**

Önce tahmininizi ve gerekçenizi yazın, sonra `tcpdump` ile kanıtlayın. Temizliği yeniden yapmayı unutmayın.

**İpucu 1:** Bir önceki `tcpdump` filtresini ICMP için uyarlayın: filtre olarak yalnızca `icmp` yazmak yeterlidir.
**İpucu 2:** NAT kuralı paket ana makineden **dışarı çıkarken** uygulanır. Ana makinenin kendisine gelen bir paket dışarı çıkar mı?

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–3: 7 dk · Adım 4–5: 5 dk · Adım 6: 13 dk (image indirme hariç). Image indirme ve 6d'deki `dnf` beklemesini kısaltmak için ders öncesi her makinede `sudo podman pull registry.access.redhat.com/ubi10/ubi` çalıştırılmasını isteyin.
- **Dürüstlük notu:** Podman ağı gerçek bir donanım yönlendiricisi değildir; ama yönlendirmeyi ve NAT'ı yapan şey gerçekten Linux çekirdeğidir. Öğrencilere "modemin içinde olan budur, burada şeffaf" deyin. M03'te aynı ağın rootless sürümüne dönülecek.
- **En sık takılma:** 6i'de iki oturum açmak. SSH ile çalışmayan (WSL2) veya ikinci oturumu açamayan öğrencilere tek oturum kutusunu gösterin.
- **GCP:** Provada (RHEL 10.3, 2026-12-08) ağ geçidi `ping`'e hiç yanıt vermedi ve `tracepath`'in 15 atlamasının hepsi `no reply` oldu (~50 sn). Öğrenciler bunu "ağım bozuk" diye yorumlamasın; Adım 3–4'teki GCP notlarını önceden okuyun ve ilk atlama gözlemini kendi bilgisayarlarında yapmalarını isteyin.
- **Kavram vurgusu:** 6f (via yok) ile 6i (kaynak değişiyor) arasındaki karşıtlık bu labın özüdür: aynı ağda doğrudan iletim, farklı ağa ağ geçidi + NAT.
- **Kurumsal ağ:** OpenDNS sorgusu engellenebilir; GCP yolu bu durumdan etkilenmez.
- Paylaşımlı bir eğitmen makinesinde demo yapıyorsanız ağ ve container adlarının öğrencilerinkilerle çakışmadığından emin olun (bu lab öğrenci başına kendi makinesinde yapılır).

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | RHEL 10.3, GCP VM (Adım 1–6 tek oturum yolu, temizlik, challenge). Yerel VM, ev ağındaki OpenDNS yolu, WSL2 ve `linux-lab` yolları çalıştırılmadı. |
| Ürün sürümleri | `podman-6.1.4-1.el10_3`, `netavark-2.1.0-1.el10`, `tcpdump-4.99.4-10.el10`, `iputils-20240905-5.el10`, image `registry.access.redhat.com/ubi10/ubi` (2026-12-08) |
| Kanıt | `evidence/LAB-02-02.md` (VM provası; sahibin kendi çalıştırması değildir) |

## Kaynaklar

- Google Cloud VM ağ maskeleri ve ağ geçidi davranışı — <https://docs.cloud.google.com/vpc/docs/compute-instance-netmasks> (2026-12-07)
- Google Cloud metadata anahtarları (`access-configs/0/external-ip`, bire bir NAT) — <https://docs.cloud.google.com/compute/docs/metadata/predefined-metadata-keys> (2026-12-07)
- Google Cloud IP adresleri (bire bir NAT yapılandırması) — <https://docs.cloud.google.com/vpc/docs/ip-addresses> (2026-12-07)
- Podman ağ eğitimi (varsayılan ağ, rootless `pasta`) — <https://github.com/containers/podman/blob/main/docs/tutorials/basic_networking.md> (2026-12-07)
- `containers.conf` (varsayılan alt ağ havuzu `10.89.0.0/24`'ten başlar, `firewall_driver`) — <https://github.com/containers/common/blob/main/docs/containers.conf.5.md> (2026-12-07)
- `podman network create` — <https://docs.podman.io/en/latest/markdown/podman-network-create.1.html> (2026-12-07)
- UBI 10 depoları (`iproute`, `iputils` paketleri) — <https://cdn-ubi.redhat.com/content/public/ubi/dist/ubi10/10/x86_64/baseos/os/Packages/> (2026-12-07)
