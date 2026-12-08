# LAB-02-01 — IP Adresleme, Subnetting ve DHCP Gözlemi

Bu labda lab makinenizin ve kendi bilgisayarınızın IP adresini, ön ekini, ağ geçidini ve DNS sunucusunu bulur, bu bilgilerin DHCP'den mi yoksa statik ayardan mı geldiğini gösterir ve alt ağ hesaplarını önce elle, sonra `ipcalc` ile yaparsınız.

| | |
|---|---|
| **Modül** | M02 — Ağ Temelleri |
| **Seviye** | Seviye 0 |
| **Süre** | ~30 dk |
| **Uyumlu ortamlar** | RHEL 10 makinesi (GCP VM / yerel VM / WSL2) + kendi bilgisayarınız (Windows / macOS / Linux); yedek: `linux-lab` container |
| **Gerekli yetki** | Normal kullanıcı (bu labda `sudo` gerekmez; araçlar eksikse kurulum için `sudo`) |
| **Öğrenci başına ortam** | Kendi lab makinesi ve kendi bilgisayarı |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-07) |

> **Not:** Bu lab hiçbir ağ ayarını **değiştirmez**. Kullanılan bütün komutlar yalnızca bilgi okur.

## Amaç

Bu lab sonunda:

- Bir Linux makinesinde IP adresini, ön eki, varsayılan ağ geçidini ve DNS sunucusunu `ip` komutu ve `/etc/resolv.conf` ile **bulabileceksiniz**.
- Bu bilgilerin DHCP'den mi yoksa statik ayardan mı geldiğini `nmcli` ile **gösterebilecek**, DHCP'nin verdiği bilgileri **listeleyebileceksiniz**.
- Aynı bilgileri kendi bilgisayarınızda (Windows, macOS veya Linux) **bulabileceksiniz**.
- CIDR gösterimindeki bir adres için ağ adresini, yayın adresini ve host aralığını elle **hesaplayıp** `ipcalc` ile **doğrulayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** 22 dk · **Temizlik:** 0 dk · **Not alma:** 5 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] M02 ders notunun 5.2 (IP adresleme ve subnetting) ve 5.5 (DHCP) bölümlerini okudunuz.
- [ ] Lab makinenize SSH ile (veya WSL2 terminaliyle) bağlanabiliyorsunuz (M00, M01).
- [ ] Araçlar: `ip`, `nmcli`, `ipcalc`. Kurulu değillerse README bölüm 3'teki `dnf install` komutunu çalıştırın.
- [ ] Ön kontrol:

```bash
command -v ip nmcli ipcalc
```

Beklenen: Üç satırda üç yol (ör. `/usr/sbin/ip`). `nmcli` için satır yoksa NetworkManager kurulu değildir (WSL2 ve container'da olabilir); Adım 4'teki not kutusuna bakın. Yalnızca iki satır görürseniz eksik olan araç `ipcalc`'tır; Adım 1'de kurulur.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| RHEL 10 (yerel VM) | DOCUMENTED | — |
| RHEL 10 (GCP VM) | DOCUMENTED · VM provası: geçti (2026-12-07) | Arayüzde `/32` maske görünür; gerçek alt ağ maskesi metadata sunucusundan okunur (Adım 4). |
| WSL2 içinde RHEL | DOCUMENTED | Adresler WSL'nin sanal NAT ağına aittir; NetworkManager çalışmıyorsa Adım 4 atlanır (doğrulanmalı). |
| `linux-lab` container | DOCUMENTED | Container'ın kendi adresi görünür (rootless Podman'da ana makinenin adresi kopyalanmış olabilir); DHCP ve NetworkManager yoktur, Adım 4 container'da yapılamaz. Adım 5 (kendi bilgisayarınız) ve Adım 6–7 aynen yapılır. |

## Senaryo

Kurs boyunca kullanacağınız lab makinesinin ağ kimliğini çıkaracaksınız: adres, ön ek, ağ geçidi, DNS ve bu bilgilerin kaynağı. Aynı işi kendi bilgisayarınızda tekrarlayıp iki ortamı karşılaştıracak, sonra alt ağ hesaplarıyla bu değerlerin ne anlama geldiğini çözeceksiniz.

Lab boyunca aşağıdaki **çalışma tablosunu** dolduracaksınız. Bir metin dosyasına veya kâğıda kopyalayın:

```text
ÇALIŞMA TABLOSU — LAB-02-01
                           Lab makinesi            Kendi bilgisayarım
Arayüz adı               :
IPv4 adresi / ön ek      :
Ağ maskesi (noktalı)     :
Varsayılan ağ geçidi     :
DNS sunucusu             :
Kaynak (DHCP / statik)   :
DHCP kira süresi (sn)    :
Ağ adresi (elle)         :
Yayın adresi (elle)      :
Host sayısı (elle)       :
ipcalc ile aynı mı?      :
```

> **Uyarı:** Tabloyu bir yerde paylaşacaksanız **genel IP adresinizi** (ev modeminizin veya bulut sanal makinenizin harici adresi) yazmayın. Bu labda yalnızca özel adreslerle (`10.x`, `172.16–31.x`, `192.168.x`) çalışıyorsunuz; onları yazmanızda sakınca yoktur.

## Adımlar

### Adım 1 — Lab makinesine bağlanın ve araçları doğrulayın

Lab makinenize M00'da öğrendiğiniz yöntemle bağlanın (GCP VM için tarayıcıdaki SSH düğmesi veya kendi bilgisayarınızdan `ssh`; WSL2 için terminal). Ardından araçların hazır olduğunu kontrol edin:

```bash
for c in ip nmcli ipcalc; do command -v "$c" >/dev/null && echo "OK    $c" || echo "EKSİK $c"; done
```

**Açıklama:** `for … do … done` döngüsü listedeki her ad için `command -v` çalıştırır. `&&` bir önceki komut başarılıysa, `||` başarısızsa sağındaki komutu çalıştırır.

**Örnek çıktı:**

```text
OK    ip
OK    nmcli
OK    ipcalc
```

`ipcalc` eksikse:

```bash
sudo dnf install -y ipcalc
```

> **Not (GCP VM):** GCP'deki RHEL 10.3 imajında `ip` ve `nmcli` hazır gelir, `ipcalc` gelmez. Provada yukarıdaki döngü `EKSİK ipcalc` yazdı; kurulum komutu `ipcalc` ile birlikte üç bağımlılık (`libmaxminddb`, `geolite2-city`, `geolite2-country`) kurdu (2026-12-07).

### Adım 2 — Arayüzleri ve adresleri okuyun

Önce bütün arayüzlerin kısa özetine bakın:

```bash
ip -br addr
```

**Açıklama:** `ip addr` arayüzlerin adreslerini gösterir; `-br` (brief) her arayüzü tek satıra indirir. Sütunlar: arayüz adı, durum (`UP` / `DOWN` / `UNKNOWN`), adresler.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; adresler maskelendi):**

```text
lo               UNKNOWN        127.0.0.1/8 ::1/128
ens4             UP             10.0.0.10/32 fe80::4001:aff:fe00:a/64
```

**Örnek çıktı (yerel VM):**

```text
lo               UNKNOWN        127.0.0.1/8 ::1/128
enp1s0           UP             192.168.122.50/24 fe80::5054:ff:fe12:3456/64
```

- `lo` geri döngü arayüzüdür; her Linux makinesinde vardır ve makinenin kendisini gösterir.
- Diğer satır asıl ağ arayüzünüzdür. Adı ortama göre değişir (`eth0`, `enp1s0`, `ens4`…).
- `fe80::` ile başlayan adres IPv6 yerel bağlantı (link-local) adresidir; her IPv6 etkin arayüzde kendiliğinden oluşur.

Asıl arayüzün adını bir değişkene alın. Böylece sonraki komutlar kendi makinenizde değişiklik yapmadan çalışır:

```bash
IFACE=$(ip -4 route show default | awk '{print $5; exit}')
echo "Arayüz: $IFACE"
```

**Açıklama:** `ip -4 route show default` varsayılan rotayı gösterir (Adım 3'te ayrıntılı göreceksiniz). Bu satırın 5. kelimesi (`dev`'den sonraki) arayüz adıdır; `awk '{print $5; exit}'` onu yazdırıp durur. `$( … )` komutun çıktısını değişkene koyar.

Şimdi bu arayüzün ayrıntısına bakın:

```bash
ip addr show "$IFACE"
```

**Örnek çıktı (yerel VM):**

```text
2: enp1s0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc fq_codel state UP group default qlen 1000
    link/ether 52:54:00:12:34:56 brd ff:ff:ff:ff:ff:ff
    inet 192.168.122.50/24 brd 192.168.122.255 scope global dynamic noprefixroute enp1s0
       valid_lft 3412sec preferred_lft 3412sec
    inet6 fe80::5054:ff:fe12:3456/64 scope link noprefixroute
       valid_lft forever preferred_lft forever
```

| Parça | Anlamı |
|---|---|
| `state UP` | Arayüz açık ve bağlantısı var. |
| `mtu 1500` | Bu arayüzden tek seferde gönderilebilecek en büyük paket boyu (bayt). Ayrıntısı M12'de. |
| `link/ether 52:54:00:…` | Arayüzün MAC adresi (bağlantı katmanı adresi). |
| `inet 192.168.122.50/24` | IPv4 adresi ve ön eki. |
| `brd 192.168.122.255` | Bu alt ağın yayın adresi. Çekirdek bunu ön ekten hesaplamıştır; Adım 6'da siz de hesaplayacaksınız. |
| `dynamic` | Adres dinamik olarak (DHCP ile) alınmış. Statik adreste bu kelime görünmez. |
| `valid_lft 3412sec` | Adresin geçerli kalacağı kalan süre. DHCP adreslerinde kiranın kalanını gösterir; statik adreste `forever` yazar. |

GCP VM'inde aynı komutun çıktısı biraz farklıdır:

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; adresler maskelendi):**

```text
2: ens4: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1460 qdisc mq state UP group default qlen 1000
    link/ether 42:01:0a:00:00:0a brd ff:ff:ff:ff:ff:ff
    altname enp0s4
    altname enx42010a00000a
    inet 10.0.0.10/32 scope global dynamic noprefixroute ens4
       valid_lft 1959sec preferred_lft 1959sec
    inet6 fe80::4001:aff:fe00:a/64 scope link noprefixroute
       valid_lft forever preferred_lft forever
```

- `mtu 1460`: GCP VPC ağlarının varsayılan MTU değeri 1500 değil 1460'tır.
- `inet` satırında `brd` yoktur: `/32` bir alt ağda yayın adresi olmaz.
- `altname`: Aynı arayüzün ikinci adları. Komutlarda `ens4` yerine bunlar da kullanılabilir.
- GCP'de MAC adresi VM'in iç IP adresinden türetilir (`0a:00:00:0a` = `10.0.0.10`); `fe80::` adresi de MAC'ten türediği için ikisi aynı bilgiyi taşır. Çıktınızı paylaşırken bu üç değeri birlikte maskeleyin.

Tablonuzun **Lab makinesi** sütununa arayüz adını, IPv4 adresini ve ön eki yazın.

> **Not (GCP VM):** `/32` görüyorsanız bu bir hata değildir. GCP, Linux sanal makinelerine `/32` maskeli adres verir; alt ağın gerçek boyu arayüzde görünmez (README 5.9). Gerçek maskeyi Adım 4'te metadata sunucusundan okuyacaksınız.

**Doğrulama:**

```bash
ip -4 -br addr show "$IFACE"
```

Beklenen: Arayüzünüzün adı, `UP` durumu ve bir IPv4 adresi.

### Adım 3 — Varsayılan ağ geçidini ve DNS sunucusunu bulun

```bash
ip -4 route show default
```

**Açıklama:** Varsayılan rotayı, yani "başka hiçbir kurala uymayan hedefler için" kullanılacak ağ geçidini gösterir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; adresler maskelendi):**

```text
default via 10.0.0.1 dev ens4 proto dhcp src 10.0.0.10 metric 100
```

`via`'dan sonraki adres varsayılan ağ geçidinizdir. `proto dhcp`, bu rotanın DHCP'den öğrenildiğini gösterir. Tablonuza yazın.

Şimdi DNS sunucusuna bakın:

```bash
cat /etc/resolv.conf
```

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; proje kimliği maskelendi):**

```text
# Generated by NetworkManager
search europe-west1-b.c.<PROJE_ID>.internal c.<PROJE_ID>.internal google.internal
nameserver 169.254.169.254
```

| Satır | Anlamı |
|---|---|
| `# Generated by NetworkManager` | Dosyayı NetworkManager yazmış; elle yapılan değişiklikler kalıcı olmaz. |
| `search …` | Kısa bir ad (ör. `vm2`) sorulduğunda sırayla eklenecek alan adları. |
| `nameserver …` | Sorguların gönderileceği DNS çözümleyicisi. GCP'de metadata sunucusu `169.254.169.254`'tür. |

`nameserver` değerini tablonuza yazın.

> **Container yolunda:** `linux-lab` içinde `/etc/resolv.conf` dosyasını Podman oluşturur; `nameserver` olarak ana makinenizin çözümleyicisini veya Podman'ın kendi DNS iletici adresini görürsünüz (davranış doğrulanmalı). Varsayılan rota da container'a özeldir.

**Doğrulama:** Tablonuzda "Varsayılan ağ geçidi" ve "DNS sunucusu" satırları dolu.

### Adım 4 — Bilgiler DHCP'den mi, statik mi? (NetworkManager)

RHEL 10'da ağ ayarlarını NetworkManager yönetir; `nmcli` onun komut satırı aracıdır. Bu adımda `nmcli`'yi **yalnızca okumak için** kullanacaksınız.

```bash
nmcli device status
```

**Açıklama:** NetworkManager'ın bildiği cihazları, türlerini, durumlarını ve bağlı oldukları **bağlantı profilini** (connection) listeler. Bağlantı profili, bir arayüzün nasıl yapılandırılacağını anlatan ayarlar kümesidir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07)** (profil adı sizde farklı olabilir):

```text
DEVICE  TYPE      STATE                   CONNECTION
ens4    ethernet  connected               ens4
lo      loopback  connected (externally)  lo
```

> **Not:** Bağlantı profilinin adı ortama göre değişir. RHEL 10'da eski `ifcfg` dosyaları kullanılmaz; profili kim oluşturduysa adı da ona göre olur. GCP'deki RHEL 10.3 imajında profil adı arayüz adıyla aynıdır (`ens4`); başka bulut imajlarında ör. `cloud-init eth0` görebilirsiniz (doğrulanmadı). Kurulum sırasında oluşturulan profillerde arayüz adı (ör. `enp1s0`), otomatik oluşturulan profillerde ör. `Wired connection 1` görebilirsiniz. Eski kılavuzlardaki `System eth0` adı RHEL 10'da beklenmez. Hangi ad çıkarsa çıksın, aşağıdaki komutlar adı otomatik olarak değişkene aldığı için aynen çalışır.

Arayüzünüze bağlı profilin adını alın ve IPv4 yöntemini sorun:

```bash
CONN=$(nmcli -g GENERAL.CONNECTION device show "$IFACE")
echo "Profil: $CONN"
nmcli -g ipv4.method connection show "$CONN"
```

**Açıklama:**

- `nmcli -g ALAN` (get values) yalnızca istenen alanın değerini, başlıksız yazdırır.
- `device show "$IFACE"` cihazın ayrıntılarını, `GENERAL.CONNECTION` alanı bağlı profilin adını verir. Profil adları boşluk içerebildiği için değişken tırnak içinde kullanılır.
- `ipv4.method` değeri `auto` ise adres **DHCP**'den, `manual` ise **statik** ayardan gelir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07)** (profil adı sizde farklı olabilir):

```text
Profil: ens4
auto
```

Şimdi DHCP sunucusunun gerçekte ne verdiğine bakın:

```bash
nmcli -f DHCP4 device show "$IFACE"
```

**Açıklama:** `-f DHCP4` (fields) çıktıyı DHCPv4 bölümüyle sınırlar. Her satır DHCP sunucusunun verdiği bir seçenektir.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; 32 seçenekten 6'sı gösterildi, adresler maskelendi):**

```text
DHCP4.OPTION[2]:                        dhcp_lease_time = 3600
DHCP4.OPTION[5]:                        domain_name_servers = 169.254.169.254
DHCP4.OPTION[7]:                        expiry = 1796678969
DHCP4.OPTION[10]:                       ip_address = 10.0.0.10
DHCP4.OPTION[31]:                       routers = 10.0.0.1
DHCP4.OPTION[32]:                       subnet_mask = 255.255.255.255
```

GCP'nin DHCP sunucusu 1 saatlik (3600 sn) kira verir; ev ve ofis yönlendiricilerinde 1 gün (86400 sn) sık görülen bir değerdir. Tam listede `host_name`, `domain_name` ve `interface_mtu = 1460` gibi seçenekler de vardır.

Burada README 5.5'teki tablonun canlı halini görüyorsunuz: adres (`ip_address`), maske (`subnet_mask`), ağ geçidi (`routers`), DNS (`domain_name_servers`) ve kira süresi (`dhcp_lease_time`, saniye). Tablonuzun "Kaynak" ve "DHCP kira süresi" satırlarını doldurun. `ipv4.method` `manual` ise DHCP bölümü boş gelir; kaynak "statik"tir.

> **Not:** `nmcli: command not found` veya "NetworkManager is not running" görüyorsanız (WSL2 veya container), bu adımı atlayın ve tabloya "NetworkManager yok" yazın. Adım 2'deki `dynamic` / `valid_lft` bilgisi yine de bir ipucu verir.

#### Yalnızca GCP VM: gerçek alt ağ maskesini metadata sunucusundan okuyun

GCP VM'inde `subnet_mask = 255.255.255.255` görürsünüz. Alt ağın gerçek maskesini ve ağ geçidini Google'ın metadata sunucusu söyler:

```bash
MD=http://metadata.google.internal/computeMetadata/v1/instance/network-interfaces/0
curl -s -H "Metadata-Flavor: Google" "$MD/ip"; echo
curl -s -H "Metadata-Flavor: Google" "$MD/subnetmask"; echo
curl -s -H "Metadata-Flavor: Google" "$MD/gateway"; echo
```

**Açıklama:** Metadata sunucusu, VM'in kendisi hakkındaki bilgileri yalnızca VM'in içinden erişilebilen bir HTTP adresinde sunar. `-H "Metadata-Flavor: Google"` başlığı zorunludur; olmadan sunucu isteği reddeder. `-s` (silent) ilerleme çubuğunu gizler; her satırın sonundaki `echo` yeni satır ekler. `network-interfaces/0` ilk ağ arayüzüdür.

**Gerçek çıktı (RHEL 10.3, GCP VM, 2026-12-07; adresler maskelendi):**

```text
10.0.0.10
255.255.240.0
10.0.0.1
```

`Metadata-Flavor` başlığı olmadan aynı istek HTTP `403` döndürür (provada denendi).

Tablonuza "ağ maskesi" olarak bu değeri (örnekte `255.255.240.0`, yani `/20`) yazın ve Adım 6'daki hesabı bu maskeyle yapın.

**Doğrulama:** Tablonuzda "Kaynak (DHCP / statik)" satırı dolu ve bunu gösteren komutun çıktısı (`ipv4.method` veya `DHCP4` bölümü) elinizde.

### Adım 5 — Aynı bilgileri kendi bilgisayarınızda bulun

Bu adımı lab makinesinde değil, **kendi bilgisayarınızın** terminalinde yapın. İşletim sisteminize uyan bölümü izleyin. Bulduklarınızı tablonun **Kendi bilgisayarım** sütununa yazın.

#### Windows

PowerShell'i (normal kullanıcı) açın:

```powershell
ipconfig /all
```

**Açıklama:** `ipconfig /all` bütün ağ bağdaştırıcılarının tam TCP/IP yapılandırmasını gösterir. İnternete bağlı olduğunuz bağdaştırıcının (Wi-Fi veya Ethernet) bölümünü bulun.

**Örnek çıktı (İngilizce Windows, kısaltılmış):**

```text
Wireless LAN adapter Wi-Fi:
   DHCP Enabled. . . . . . . . . . . : Yes
   IPv4 Address. . . . . . . . . . . : 192.168.1.25(Preferred)
   Subnet Mask . . . . . . . . . . . : 255.255.255.0
   Lease Obtained. . . . . . . . . . : Monday, December 7, 2026 9:02:11 AM
   Lease Expires . . . . . . . . . . : Tuesday, December 8, 2026 9:02:11 AM
   Default Gateway . . . . . . . . . : 192.168.1.1
   DHCP Server . . . . . . . . . . . : 192.168.1.1
   DNS Servers . . . . . . . . . . . : 192.168.1.1
```

`DHCP Enabled: Yes` kaynağın DHCP olduğunu; `Lease Obtained` ve `Lease Expires` kiranın başlangıç ve bitişini gösterir. Türkçe Windows'ta etiketler Türkçedir (ör. "DHCP Etkin", "Alt Ağ Maskesi", "Varsayılan Ağ Geçidi"); etiketlerin tam metni doğrulanmalı.

#### macOS

Terminal'i açın. Önce internete hangi arayüzden çıktığınızı bulun:

```bash
route -n get default | grep interface
```

**Örnek çıktı:**

```text
  interface: en0
```

Sonra bu arayüzün DHCP sunucusundan aldığı paketi görüntüleyin (`en0` yerine kendi arayüzünüzü yazın):

```bash
ipconfig getpacket en0
```

**Açıklama:** macOS'un `ipconfig getpacket` komutu, istemcinin DHCP sunucusundan kabul ettiği son paketi yazdırır. Çıktı boşsa arayüz DHCP kullanmıyordur (statik) veya yanlış arayüzü seçtiniz.

**Örnek çıktı (kısaltılmış):**

```text
yiaddr = 192.168.1.25
subnet_mask (ip): 255.255.255.0
router (ip_mult): {192.168.1.1}
domain_name_server (ip_mult): {192.168.1.1}
lease_time (uint32): 0x15180
server_identifier (ip): 192.168.1.1
```

`yiaddr` ("your IP address") size verilen adrestir. `lease_time` onaltılık (hexadecimal) yazılmıştır: `0x15180` = 86400 saniye = 1 gün. Onaltılık değeri ondalığa çevirmek için:

```bash
printf '%d\n' 0x15180
```

#### Linux

Kendi bilgisayarınız NetworkManager kullanan bir Linux ise (Fedora, RHEL ailesi, Ubuntu masaüstü) Adım 2–4'teki komutları aynen kendi bilgisayarınızda çalıştırın:

```bash
IFACE=$(ip -4 route show default | awk '{print $5; exit}')
ip -4 -br addr show "$IFACE"
ip -4 route show default
nmcli -f DHCP4 device show "$IFACE"
```

NetworkManager kullanmayan dağıtımlarda DHCP bilgisini gösteren araç farklıdır (ör. `networkctl status`); bu durumda Adım 2'deki `dynamic` ve `valid_lft` bilgisiyle yetinin.

**Doğrulama:** Tablonuzun **Kendi bilgisayarım** sütununda adres/ön ek, maske, ağ geçidi, DNS ve kaynak satırları dolu.

> **Düşünün:** Lab makinenizin ve kendi bilgisayarınızın adresleri hangi özel aralıktan (README 5.2)? İkisi aynı alt ağda mı? Değilse bu iki makine birbirine nasıl ulaşıyor? (Yanıt LAB-02-02'de.)

### Adım 6 — Kendi alt ağınızı elle hesaplayın, `ipcalc` ile doğrulayın

Tablonuzdaki lab makinesi adresi ve maskesiyle (GCP'de metadata'dan okuduğunuz maskeyle) README 5.2'deki **blok yöntemini** uygulayın:

1. İlginç okteti bulun (maskenin 255 olmayan ilk okteti).
2. Blok boyu = 256 − o oktetteki maske değeri.
3. Adresinizin düştüğü bloğu bulun.
4. Ağ adresi, yayın adresi, host sayısı = 2^(32 − ön ek) − 2.

Sonuçları tablonuzun "(elle)" satırlarına yazın. **Sonra** `ipcalc` ile kontrol edin. Aşağıdaki komutta adresi ve ön eki kendi değerlerinizle değiştirin (örnek: `10.128.0.5` ve `/20`):

```bash
ipcalc 10.128.0.5/20
```

**Açıklama:** `ipcalc`, verilen adres ve ön ek için ağ bilgilerini hesaplar. Seçeneksiz çalıştırıldığında özet bilgi yazar.

**Gerçek çıktı (RHEL 10.3, `ipcalc-1.0.3`, 2026-12-07):**

```text
Address:        10.128.0.5
Network:        10.128.0.0/20
Netmask:        255.255.240.0 = 20
Broadcast:      10.128.15.255

Address space:  Private Use
HostMin:        10.128.0.1
HostMax:        10.128.15.254
Hosts/Net:      4094
```

Yalnızca ağ ve yayın adresini görmek isterseniz:

```bash
ipcalc -n -b 10.128.0.5/20
```

**Açıklama:** `-n` (network) ağ adresini, `-b` (broadcast) yayın adresini `AD=değer` biçiminde yazar. Bu biçim betiklerde kullanışlıdır.

**Gerçek çıktı (RHEL 10.3, `ipcalc-1.0.3`, 2026-12-07):**

```text
BROADCAST=10.128.15.255
NETWORK=10.128.0.0
```

Seçenekleri hangi sırayla yazarsanız yazın `ipcalc-1.0.3` önce `BROADCAST`, sonra `NETWORK` satırını yazar.

Elle bulduğunuz değerlerle karşılaştırın ve tablonun son satırını doldurun.

> **Not (GCP VM):** GCP alt ağlarında yayın desteklenmez; `ipcalc`'ın yazdığı yayın adresi yalnızca hesap olarak doğrudur. Ayrıca GCP, alt ağın ilk iki ve son iki adresini VM'lere vermez (README 5.9); bu yüzden gerçekte kullanılabilir adres sayısı `ipcalc`'ın söylediğinden 2 eksiktir.

**Doğrulama:** "ipcalc ile aynı mı?" satırına "evet" yazabildiniz. "Hayır" ise hangi adımda farklılaştığınızı bulun (en sık hata: ilginç oktet olarak yanlış okteti seçmek).

### Adım 7 — Alt ağ çalışma kâğıdı

Aşağıdaki dört soruyu **önce elle** çözün, yanıtlarınızı yazın, sonra `ipcalc` ile kontrol edin.

| # | Soru | Yanıtınız |
|---|---|---|
| S1 | `10.0.5.130/25` için ağ adresi, yayın adresi, ilk ve son kullanılabilir host, host sayısı nedir? | |
| S2 | `192.168.1.10/24` ile `192.168.2.20/24` aynı alt ağda mı? Her iki adresin ön eki `/22` olsaydı yanıt değişir miydi? Neden? | |
| S3 | Bir ekip 50 sunucu için tek bir alt ağ istiyor. İhtiyacı karşılayan **en küçük** alt ağın ön eki ve maskesi nedir? Bu alt ağda kaç adres boşta kalır? | |
| S4 | `172.16.100.1/20` için ağ adresi, yayın adresi ve host sayısı nedir? Bu adres özel aralıkta mı? | |

> **İpucu:** S2'nin ikinci kısmında `ipcalc 192.168.1.10/22` ve `ipcalc 192.168.2.20/22` çıktılarındaki `Network` satırlarını karşılaştırın. S3'te README 5.2'deki hızlı CIDR tablosunun "Kullanılabilir host" sütununa bakın.

**Doğrulama:** Dört sorunun yanıtı yazılı ve her birini `ipcalc` ile kontrol ettiniz. (Cevap anahtarı eğitmendedir.)

## Doğrulama

Lab başarıyla tamamlandıysa:

- [ ] Çalışma tablonuzun **Lab makinesi** sütununda arayüz, adres/ön ek, maske, ağ geçidi, DNS ve kaynak satırları dolu.
- [ ] Kaynağın DHCP mi statik mi olduğunu bir komut çıktısıyla (`nmcli -g ipv4.method …`, `nmcli -f DHCP4 …`, `ip addr`'deki `dynamic` veya `ipconfig /all`'daki `DHCP Enabled`) gösterebiliyorsunuz.
- [ ] **Kendi bilgisayarım** sütunu dolu.
- [ ] Kendi alt ağınızın ağ adresini, yayın adresini ve host sayısını elle hesapladınız ve `ipcalc` ile aynı sonucu aldınız.
- [ ] Çalışma kâğıdındaki dört sorunun yanıtı yazılı.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `echo "$IFACE"` boş yazıyor | Makinede varsayılan rota yok (ağ bağlantısı yok) veya yalnızca IPv6 rota var | `ip route` ve `ip -6 route` çıktısına bakın; arayüz adını `ip -br addr` çıktısından elle `IFACE=eth0` biçiminde atayın. |
| `Error: Device '…' not found` (`nmcli`) | `IFACE` değişkeni yeni bir terminalde tanımlı değil | Değişkenler yalnızca tanımlandıkları shell'de geçerlidir. Adım 2'deki `IFACE=…` satırını yeniden çalıştırın. |
| `nmcli: command not found` / `NetworkManager is not running` | WSL2 veya container; NetworkManager yok | Adım 4'ü atlayın; kaynağı Adım 2'deki `dynamic` / `valid_lft` bilgisinden çıkarın. |
| `nmcli -g ipv4.method connection show` "no such connection profile" diyor | Profil adı boşluk içeriyor ve tırnaksız yazıldı | `"$CONN"` biçiminde tırnakla yazın. |
| GCP'de metadata `curl` komutu boş dönüyor veya `403` | `Metadata-Flavor: Google` başlığı eksik veya yanlış yazıldı | Başlığı komuttaki gibi aynen yazın. Komutu VM'in **içinde** çalıştırdığınızdan emin olun; metadata sunucusuna dışarıdan erişilemez. |
| `ipcalc` sonuçları elle bulduğunuzdan farklı | En sık: ilginç okteti yanlış seçmek (ör. `/20`'de 4. oktete bakmak) | README 5.2 Örnek 2'yi yeniden okuyun: `/17`–`/23` arası ön eklerde ilginç oktet 3. oktettir (`/24`'te 3. oktet tamamen ağa aittir; `/24`–`/31` arasında ilginç oktet 4. oktettir). |
| `ipcalc: command not found` | Paket kurulu değil | `sudo dnf install -y ipcalc` |
| macOS'ta `ipconfig getpacket en0` boş | Wi-Fi başka bir arayüzde (ör. `en1`) veya bağlantı statik | `route -n get default` ile doğru arayüzü bulun. |

## Temizlik

Bu labda hiçbir ayar değiştirilmedi ve hiçbir kaynak oluşturulmadı. İsterseniz shell değişkenlerini kaldırın:

```bash
unset IFACE CONN MD
```

**Açıklama:** `unset` shell değişkenlerini siler. Terminali kapatmak da aynı etkiyi yapar.

Kurduğunuz paketleri (`ipcalc`, `bind-utils` vb.) **kaldırmayın**; sonraki lablarda kullanılacak. Çalışma tablonuzu saklayın; mini projede kullanacaksınız.

Temizliği doğrulama: `echo "${IFACE:-tanımsız}"` komutu `tanımsız` yazar.

## Challenge

Rehbersiz iki ek görev:

1. **Kira saati:** Lab makinenizin DHCP kirasının toplam süresini ve kalan süresini iki farklı yoldan bulun. İki değer neden farklı? Kira süresinin yaklaşık yarısında ne olur?
2. **IPv6 tarafı:** Lab makinenizdeki bütün IPv6 adreslerini listeleyin. Hangisi yerel bağlantı (link-local) adresi, varsa hangisi genel (global) adres? Yerel bağlantı adresiyle makinenizin dışındaki bir hedefe ulaşabilir misiniz? Neden?

**İpucu 1:** Adım 2 ve Adım 4'teki çıktılarda saniye cinsinden iki farklı alan gördünüz. README 5.5'teki "Kira ve yenileme" paragrafını okuyun.
**İpucu 2:** `ip -6 addr show "$IFACE"` çıktısındaki `scope` alanına bakın. README 5.2'deki IPv6 paragrafında `fe80::/10` için ne yazıyor?

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–4: 10 dk · Adım 5: 7 dk · Adım 6: 6 dk · Adım 7: 7 dk. Adım 7 ödeve kaydırılabilir ama Adım 6 sınıfta yapılmalı; elle hesaplayıp araçla doğrulama alışkanlığı burada kazanılır.
- **En sık takılma:** GCP VM'inde `/32` görünce öğrenci "maskem yanlış" sanır. Adım 2'deki notu birlikte okuyun ve metadata adımına geçin. Bu, README 5.9'daki "bulut ağı farklıdır" mesajını somutlaştırmak için iyi bir fırsattır.
- **Değişken tuzağı:** Öğrenciler yeni bir SSH oturumu açınca `$IFACE`'in boş geldiğini fark etmez. Hata tablosundaki ilk iki satırı lab başında söyleyin.
- **Windows Türkçe etiketleri:** Sınıfta Türkçe Windows varsa `ipconfig /all` çıktısının gerçek etiketlerini bir öğrenciyle birlikte not edin ve `field-notes.md`'ye geçirin (doğrulanmalı madde).
- **İkilik korku:** Subnet hesabında takılanlara ikilik dönüşüm yerine blok yöntemini önerin; ikilik doğrulamayı yalnızca meraklılar için bırakın.
- **Paylaşım uyarısı:** Öğrenciler tablolarını sohbet kanalına yapıştırmadan önce genel IP'lerini sildiklerinden emin olun.
- Cevap anahtarı: `instructor/challenge-solutions.md` → "LAB-02-01 çalışma kâğıdı".

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-07) |
| Tarih | 2026-12-07 |
| Ortam | RHEL 10.3, GCP VM (Adım 1–4, 6–7, temizlik, challenge). Adım 5 (kendi bilgisayarınız), yerel VM, WSL2 ve `linux-lab` yolları çalıştırılmadı. |
| Ürün sürümleri | `iproute-7.0.0-2.el10`, `NetworkManager-1.58.0-4.el10_3`, `ipcalc-1.0.3-12.el10` |
| Kanıt | `evidence/LAB-02-01.md` (VM provası; sahibin kendi çalıştırması değildir) |

## Kaynaklar

- Google Cloud VM ağ maskeleri (Linux'ta `/32`) — <https://docs.cloud.google.com/vpc/docs/compute-instance-netmasks> (2026-12-07)
- Google Cloud metadata sunucusunu sorgulama (`Metadata-Flavor: Google` başlığı) — <https://docs.cloud.google.com/compute/docs/metadata/querying-metadata> (2026-12-07)
- Google Cloud önceden tanımlı metadata anahtarları (`ip`, `subnetmask`, `gateway`) — <https://docs.cloud.google.com/compute/docs/metadata/predefined-metadata-keys> (2026-12-07)
- Google Cloud iç DNS (`resolv.conf`, DHCP kirasıyla gelen DNS) — <https://docs.cloud.google.com/compute/docs/internal-dns> (2026-12-07)
- Windows `ipconfig` — <https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/ipconfig> (2026-12-07)
- macOS `ipconfig(8)` kılavuz sayfası (`getpacket`) — işletim sistemindeki `man ipconfig` (2026-12-07)
- CentOS Stream 10 BaseOS deposu (`ipcalc`, `iproute`, `NetworkManager` paket adları) — <https://mirror.stream.centos.org/10-stream/BaseOS/x86_64/os/Packages/> (2026-12-07)
