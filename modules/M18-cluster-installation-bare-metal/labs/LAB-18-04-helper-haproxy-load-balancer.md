# LAB-18-04 — Helper: HAProxy Yük Dengeleyici (V2)

Bu labda helper'a, `platform: none` cluster'larının ihtiyaç duyduğu kullanıcı yönetimli yük dengeleyiciyi (user-managed load balancer) kurarsınız. HAProxy 6443 (API), 22623 (Machine Config Server), 443 ve 80 (Ingress) portlarını dinleyecek. Henüz cluster olmadığı için bütün arka uçlar (backend) `DOWN` görünür. Sağlık denetimini (health check) gerçekten görmek için helper üzerinde ayrı bir ağ ad alanında (network namespace) sahte bir `worker0` çalıştırırsınız. Onu `UP` yapar, trafiği üzerinden geçirir, sonra durdurup `DOWN`'a düşmesini izlersiniz. Pull secret gerekmez.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 |
| **Süre** | ~50 dk |
| **Uyumlu ortamlar** | RHEL 10 helper: `crc-host` (`ENV-01 (GCP VM)`, OpenShift Local durdurulduktan sonra), `ENV-07 (tek host)` helper VM'i, `ENV-08` helper makinesi |
| **Gerekli yetki** | Helper'da `sudo` yetkili normal kullanıcı. Cluster yetkisi gerekmez |
| **Öğrenci başına ortam** | Kendi helper makinesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## İçindekiler

- [Amaç](#amaç) · [Seviye & Süre](#seviye--süre) · [Ön Koşullar](#ön-koşullar) · [Uyumlu Ortamlar](#uyumlu-ortamlar) · [Senaryo](#senaryo)
- [Adımlar](#adımlar): 0 portlar · 1 dosyayı okuma · 2 kurulum ve denetim · 3 başlatma · 4 istatistik sayfası · 5 sahte arka uç · 6 trafik ve L4 geçişi · 7 arka ucu düşürme · 8 betikle doğrulama
- [Sonuç Doğrulaması](#sonuç-doğrulaması) · [Sık Karşılaşılan Hatalar](#sık-karşılaşılan-hatalar) · [Temizlik](#temizlik) · [Challenge](#challenge) · [Eğitmen Notu](#eğitmen-notu) · [Doğrulama Durumu](#doğrulama-durumu)

## Amaç

Bu lab sonunda:

- Bir HAProxy yapılandırmasındaki `listen` bölümlerini, dengeleme yöntemini ve sağlık denetimi parametrelerini **açıklayabileceksiniz**.
- HAProxy'yi SELinux enforcing açıkken **kurabilecek**, yapılandırmayı `haproxy -c` ile **denetleyebileceksiniz**.
- İstatistik sayfasından arka uçların durumunu **okuyabilecek**, `UP`/`DOWN` geçişini sağlık denetimi süreleriyle **ilişkilendirebileceksiniz**.
- 4. katman (L4) yük dengelemenin TLS'i sonlandırmadığını bir deneyle **gösterebileceksiniz**.
- Yük dengeleyiciyi `verify-lb.sh` ile **doğrulayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Adım 0–1 ~10 dk · Adım 2–4 ~10 dk · Adım 5 (sahte arka uç) ~10 dk · Adım 6–7 ~10 dk · Adım 8 ~5 dk · Temizlik ~5 dk · Challenge (isteğe bağlı) ~20 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] LAB-18-02: DNS çalışıyor **ve helper kendi DNS'ini kullanıyor** (Adım 7). HAProxy arka uç adlarını açılışta helper'ın çözücüsüyle çözer; çözülemeyen bir ad HAProxy'nin açılmasını engeller.
- [ ] LAB-18-03: firewalld'de 6443, 22623, 80, 443 açık; `haproxy_connect_any` boole değeri `on`.
- [ ] Ders notunun 5.3 bölümü ve [architecture.md §6](../architecture.md#6-v1-vip--v2-haproxy-d14) (V1 ↔ V2).
- [ ] Ön kontrol:

```bash
getent hosts master0.ocp.lab.example.com worker1.ocp.lab.example.com
getsebool haproxy_connect_any
getenforce
```

**Açıklama:**

- `getent hosts AD…`: Adları sistemin çözücüsüyle çözer; HAProxy aynı yolu kullanır. İki satır da adres döndürmelidir.
- `getsebool haproxy_connect_any`: `on` olmalı (LAB-18-03 Adım 5).
- `getenforce`: `Enforcing`.

**Örnek çıktı:**

```text
192.168.100.11  master0.ocp.lab.example.com
192.168.100.22  worker1.ocp.lab.example.com
haproxy_connect_any --> on
Enforcing
```

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `crc-host` (`ENV-01 (GCP VM)`) | DOCUMENTED | OpenShift Local ile **aynı anda çalışmaz**: ikisi de 80, 443 ve 6443'ü ister (Adım 0). Sahte arka uç bu VM'de kurulabilir |
| `ENV-07 (tek host)` helper VM'i | DOCUMENTED | Sahte arka uç yalnızca `worker0` sanal makinesi henüz yokken kurulmalı (aynı IP) |
| `ENV-08` helper makinesi | DOCUMENTED | Aynı kısıt: `192.168.100.21` adresi sahada kullanılmıyor olmalı. Kullanılıyorsa sahte arka uç adımlarını (5–7) atlayın |
| Developer Sandbox / OpenShift Local | Uygulanmaz | Helper bir RHEL makinesidir; cluster değil |

> **Not — V1 (VIP) yolunu seçtiyseniz:** `platform: baremetal` cluster'ı API ve Ingress VIP'lerini kendi içinde (keepalived + HAProxy) yönetir; helper'da HAProxy gerekmez. Bu labı yine de yapın: L4 yük dengeleme ve sağlık denetimi kavramları her iki yolda da aynıdır ve LAB-18-14 (UPI) bu yapılandırmayı kullanır.

## Senaryo

Ege Tekstil'in ağ ekibinin donanım yük dengeleyicisi kurulum tarihine yetişmeyecek. Geçici çözüm olarak helper'da HAProxy çalışacak (V2). Ekip iki şeyden emin olmak istiyor. Birincisi, bir node bozulduğunda yük dengeleyicinin onu yaklaşık 30 saniye içinde devreden çıkarması. İkincisi, TLS sertifikalarının yük dengeleyicide değil OpenShift'te kalması. İkisini de cluster kurulmadan önce, sahte bir arka uçla kanıtlayacaksınız.

```mermaid
flowchart LR
    C["İstemci / node"] --> H["HAProxy @ 192.168.100.10"]
    H -- "6443 /readyz" --> M["master0-2"]
    H -- "22623" --> M
    H -- "443, 80" --> W["worker0-1"]
    subgraph ns["Ağ ad alanı m18fake (bu lab)"]
        F["sahte worker0<br/>192.168.100.21:80, :443"]
    end
    H -. "Adım 5-7" .-> F
```

Oluşturulacaklar: `haproxy` paketi; `/etc/haproxy/haproxy.cfg` (özgünü `.orig`); çalışan `haproxy` servisi. Geçici olarak: `m18fake` ağ ad alanı, `m18veth0`/`m18veth1` sanal ethernet çifti, `192.168.100.21/32` rotası, `/srv/m18fake` dizini ve iki Python HTTP sunucusu. Geçici kaynaklar bu labın temizliğinde silinir; HAProxy kalır.

## Adımlar

### Adım 0 — Portlar boş mu?

```bash
sudo ss -ltnp '( sport = :80 or sport = :443 or sport = :6443 or sport = :22623 or sport = :9000 )'
```

**Açıklama:** HAProxy'nin dinleyeceği beş portu tutan bir süreç var mı diye bakar (`9000`: istatistik sayfası, yalnızca `127.0.0.1`). Çıktı yalnızca başlık satırı olmalıdır.

**`crc-host`'ta** OpenShift Local çalışıyorsa bu portların bir kısmını tutabilir. Durdurun ve tekrar bakın:

```bash
crc status
crc stop
sudo ss -ltnp '( sport = :80 or sport = :443 or sport = :6443 )'
```

**Açıklama:**

- `crc status` / `crc stop`: OpenShift Local'ın durumunu gösterir ve sanal makinesini kapatır. Sildirmez; `crc start` ile geri gelir.
- Portlar `crc stop` sonrasında da bir `crc` süreci tarafından tutuluyorsa, kullanıcı oturumundaki `crc` arka plan servisinin (daemon) portları bırakıp bırakmadığı **doğrulanmalı**. Süreç adını `ss -p` çıktısından okuyup not edin (`instructor/field-notes.md`).

> **Uyarı — OpenShift Local'a dönerken:** `crc start` öncesinde HAProxy'yi durdurun (`sudo systemctl stop haproxy`). Aksi hâlde OpenShift Local portları alamaz. M18 helper'ı ile OpenShift Local aynı VM'de **sırayla** kullanılır, aynı anda değil.

### Adım 1 — Yapılandırmayı okuyun

```bash
F=~/openshift/modules/M18-cluster-installation-bare-metal/labs/files
grep -vE '^\s*(#|$)' "$F/lab-18-04/haproxy.cfg"
```

**Açıklama:** Yorumları gizleyerek okursunuz; dosya başlığındaki açıklamaları ayrıca okuyun. Bölümleri şu tabloyla eşleyin:

| Bölüm / satır | Anlamı |
|---|---|
| `global` → `log /dev/log local0 info` | Günlükler journald'ye gider: `journalctl -u haproxy` |
| `defaults` → `mode tcp` | Varsayılan 4. katman: HAProxy baytları iletir, HTTP'yi veya TLS'i açmaz |
| `timeout connect/client/server` | Bağlantı kurma ve boşta bekleme sınırları |
| `listen stats` → `bind 127.0.0.1:9000`, `mode http` | Durum sayfası; yalnızca helper'ın kendisinden erişilir |
| `listen api-server-6443` → `balance roundrobin` | API istekleri control plane node'larına sırayla dağıtılır; oturum yapışkanlığı (persistence) yoktur |
| `option httpchk` + `http-check send meth GET uri /readyz` + `check-ssl verify none` | Sağlık denetimi: her node'un `https://<node>:6443/readyz` adresine TLS ile istek gönderilir, sertifika doğrulanmaz, `200` beklenir |
| `default-server … inter 5s fall 3 rise 2` | 5 saniyede bir denetle; 3 ardışık hata → `DOWN`, 2 ardışık başarı → `UP`. `defaults` içindeki `timeout check 5s` tek bir denetimin aralıktan uzun sürmesini engeller |
| `init-addr last,libc,none` | Açılışta sunucu adını önce son bilinen adresle, sonra sistem çözücüsüyle (`libc`) çözmeyi dener; çözülemezse (`none`) HAProxy yine de başlar ve o sunucu bakım durumunda (`MAINT (resolution)`) bekler. Bu seçenek olmasaydı **tek bir** çözülemeyen ad HAProxy'nin hiç açılmamasına, yani API ve Ingress'in birlikte düşmesine yol açardı |
| `resolvers helperdns` → `nameserver helper 127.0.0.1:53` | Çalışma sırasında adları helper'ın kendi DNS'ine (LAB-18-02) sorar; sonradan eklenen bir kayıt `reload` gerekmeden sunucuyu devreye alır |
| `#server bootstrap … backup` | Yalnızca UPI'de (LAB-18-14): bootstrap makinesi yedek sunucu olarak; kurulum ortasında kaldırılır |
| `listen machine-config-server-22623` | Node'lara Ignition veren servis; yalnızca makine ağından erişilmeli |
| `listen ingress-router-443/80` → `balance source` | Aynı istemci adresi aynı router'a gider. Arka uçlar router Pod'larının çalıştığı node'lardır: varsayılan olarak worker'lar, kompakt cluster'da master'lar (yorumlu satırlar) |
| `default-server check inter 5s fall 3 rise 2 …` (22623, 443, 80) | Ingress ve 22623 için basit TCP bağlantı denetimi |

Resmî gereksinimle karşılaştırın: API yük dengeleyicisi 4. katmanda çalışmalı, oturum yapışkanlığı olmamalı, 5–10 saniyelik aralıklarla yoklamalı ve bozuk bir örneği 30 saniye içinde devreden çıkarmalıdır. Bu dosyada `inter 5s fall 3`, yaklaşık 15 saniye demektir; denetim zaman aşımı (`timeout check 5s`) eklense bile en kötü durum 20 saniye civarında kalır. Hesabı kendiniz yapın: üç denetim × 5 saniye (+ son denetimin zaman aşımı).

### Adım 2 — Kurulum ve yapılandırma denetimi

```bash
sudo dnf -y install haproxy
haproxy -v | head -n 1
[ -e /etc/haproxy/haproxy.cfg.orig ] || sudo cp -a /etc/haproxy/haproxy.cfg /etc/haproxy/haproxy.cfg.orig
sudo cp "$F/lab-18-04/haproxy.cfg" /etc/haproxy/haproxy.cfg
sudo restorecon -v /etc/haproxy/haproxy.cfg
sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK
```

**Açıklama:**

- `haproxy -v`: Sürümü yazar. Dosyadaki `http-check send` sözdizimi HAProxy 2.2 ve sonrasında geçerlidir; RHEL 10'un paketi bundan yenidir. Kurs dosyasının başlığı RHEL 10.3'te `haproxy-3.0.5` paketiyle denendiğini kaydeder; kendi çıktınızı not edin.
- `cp -a … .orig` (yoksa): Özgün dosyanın yedeği.
- `restorecon -v`: Dosyaya `etc_t` bağlamını verir.
- `haproxy -c -f DOSYA`: Yapılandırmayı yükler ve denetler, servisi başlatmaz. Hata varsa ilgili satırı yazar ve sıfırdan farklı bir çıkış koduyla döner. Geçerli bir dosyada ne yazdığı sürüme göre değişir: kurs dosyasının başlığı RHEL 10.3'teki HAProxy 3.0'ın hiçbir şey yazmadığını kaydeder; bazı sürümler `Configuration file is valid` yazar. Bu yüzden karar her zaman **çıkış koduna** göre verilir: `&& echo CONFIG-OK` yalnızca çıkış kodu `0` ise çalışır. Kursun bütün lablarında aynı kalıp kullanılır.
- Denetim sırasında sunucu adları helper'ın sistem çözücüsüyle (`/etc/resolv.conf`) çözülmeye çalışılır. Bu dosyada `init-addr last,libc,none` olduğu için çözülemeyen bir ad denetimi **durdurmaz**: HAProxy `NOTICE … could not resolve address '…', disabling server.` benzeri bir satır yazar ve yine `0` çıkış koduyla döner; o sunucu çalışırken `MAINT (resolution)` durumunda görünür ve kayıt gelince kendiliğinden devreye girer (kurs dosyasının başlığı, RHEL 10.3 provası). Helper'ın kendi DNS'ini kullandığından emin olun (LAB-18-02 Adım 7; `getent hosts master0.ocp.lab.example.com`).

**Örnek çıktı** (VM provasında paket `haproxy-3.0.5-7.el10_3` idi ve denetim yalnızca `CONFIG-OK` yazdı; sürüm satırının tamamı kaydedilmedi):

```text
HAProxy version 3.0.5-… - https://haproxy.org/
CONFIG-OK
```

Sürümünüz `CONFIG-OK` satırından önce `Configuration file is valid` da yazabilir; ikisi birlikte görünmesi sorun değildir. `CONFIG-OK` görünmüyorsa denetim başarısız olmuştur.

**Açılış sırası:** Helper yeniden başladığında HAProxy, DNS servisi hazır olmadan açılırsa adları çözemez ve sunucular bir süre `MAINT (resolution)` kalır. HAProxy'yi DNS servisinden sonra başlatan küçük bir systemd ek dosyası (drop-in) ekleyin:

```bash
sudo mkdir -p /etc/systemd/system/haproxy.service.d
printf '[Unit]\nWants=named.service\nAfter=named.service\n' | sudo tee /etc/systemd/system/haproxy.service.d/10-after-dns.conf
sudo systemctl daemon-reload
systemctl show haproxy -p After | tr ' ' '\n' | grep -c named.service
```

**Açıklama:**

- `/etc/systemd/system/haproxy.service.d/*.conf`: Paketle gelen birim dosyasını değiştirmeden ona ek ayar ekler; `sudo systemctl edit haproxy` aynı dosyayı etkileşimli olarak açar.
- `Wants=named.service`: HAProxy başlatılırken named de başlatılmaya çalışılır. `After=named.service`: HAProxy, named başladıktan **sonra** başlar.
- LAB-18-02'de `dnsmasq` alternatifini seçtiyseniz iki satırda `named.service` yerine `dnsmasq.service` yazın.
- Son komut `1` yazmalıdır (named, HAProxy'nin `After` listesinde).
- Bu ek dosya 2026-12-08 provasında **denenmedi** (kurs dosyasının başlığı); ilk kullanımda helper'ı yeniden başlatıp `systemctl status haproxy` ile gözleyin ve sonucu `field-notes.md`'ye yazın.

### Adım 3 — Başlatın

```bash
sudo systemctl enable --now haproxy
systemctl is-active haproxy
sudo ss -ltnp | grep haproxy
sudo journalctl -u haproxy --since "-2min" --no-pager | tail -n 15
```

**Açıklama:**

- `enable --now`: Açılışta başlat ve şimdi başlat.
- `ss -ltnp | grep haproxy`: HAProxy'nin dinlediği soketler: `*:6443`, `*:22623`, `*:443`, `*:80` ve `127.0.0.1:9000`.
- `journalctl -u haproxy --since "-2min"`: Son iki dakikanın günlüğü. Her arka uç için `Server … is DOWN` satırları görürsünüz; bu **beklenen** durumdur, çünkü henüz node yok.

**Örnek çıktı (kısaltılmış, doğrulanmadı):**

```text
active
LISTEN 0 3000   0.0.0.0:6443   0.0.0.0:*  users:(("haproxy",pid=2345,fd=7))
LISTEN 0 3000   0.0.0.0:22623  0.0.0.0:*  users:(("haproxy",pid=2345,fd=8))
LISTEN 0 3000   0.0.0.0:443    0.0.0.0:*  users:(("haproxy",pid=2345,fd=9))
LISTEN 0 3000   0.0.0.0:80     0.0.0.0:*  users:(("haproxy",pid=2345,fd=10))
LISTEN 0 3000 127.0.0.1:9000   0.0.0.0:*  users:(("haproxy",pid=2345,fd=6))
… Server api-server-6443/master0 is DOWN, reason: Layer4 connection problem, info: "No route to host" …
… proxy api-server-6443 has no server available!
```

### Adım 4 — İstatistik sayfası

```bash
curl -s 'http://127.0.0.1:9000/stats;csv' | cut -d, -f1,2,18 | column -t -s,
```

**Açıklama:**

- `stats;csv`: İstatistik sayfasının makine tarafından okunabilir CSV biçimi.
- `cut -d, -f1,2,18`: Virgülle ayrılmış alanlardan 1 (`pxname`, `listen` bölümü), 2 (`svname`, sunucu) ve 18 (`status`) seçilir.
- `column -t -s,`: Sütunları hizalar.
- Tarayıcıda görmek isterseniz helper'a SSH tüneli açın: `ssh -L 9000:127.0.0.1:9000 <helper>`, sonra kendi bilgisayarınızda `http://127.0.0.1:9000/stats`. `crc-host` için tünel yöntemi ENV-01 Faz G'dedir.

**Örnek çıktı (kısaltılmış, doğrulanmadı):**

```text
# pxname                      svname    status
stats                         FRONTEND  OPEN
api-server-6443               FRONTEND  OPEN
api-server-6443               master0   DOWN
api-server-6443               master1   DOWN
api-server-6443               master2   DOWN
api-server-6443               BACKEND   DOWN
...
ingress-router-80             worker0   DOWN
ingress-router-80             worker1   DOWN
```

> **Not — `OPEN` ile `UP` farkı:** `FRONTEND OPEN`, HAProxy'nin portu dinlediğini söyler. Sunucu satırındaki `UP`/`DOWN` ise arka ucun sağlık denetimini geçip geçmediğini söyler. Portun açık olması (ör. `ss` veya `nc` testi) arka ucun sağlıklı olduğunu **kanıtlamaz**.

### Adım 5 — Sahte arka uç: ağ ad alanında `worker0`

Gerçek bir node olmadan sağlık denetimini görmek için helper'da ayrı bir ağ ad alanı (network namespace) oluşturup içine `192.168.100.21` (`worker0`) adresini vereceksiniz. Ağ ad alanı kendi arayüzleri, adresleri ve rota tablosu olan yalıtılmış bir ağ yığınıdır; container'ların ağ yalıtımı da aynı çekirdek özelliğine dayanır.

Bu işi kurs betiği `labs/files/lab-18-04/fake-backend.sh` yapar. Betik aşağıda tek tek açıklanan komutları çalıştırır, her adımdan önce denetim yapar ve `teardown` ile oluşturduğu her şeyi geri alır. Önce ne yaptığını okuyun, sonra çalıştırın.

> **Uyarı — Adres çakışması:** Betik helper'a `192.168.100.21/32` için özel bir rota ekler. Bu rota, aynı adresi kullanan gerçek bir makineye giden trafiği ad alanına çeker. `worker0` makinesi (sanal veya fiziksel) zaten bu adresle çalışıyorsa Adım 5–7'yi atlayın. Temizlikte rota silinir.

Önce adresin boş olduğunu görün ve betiğin yardım metnini okuyun:

```bash
ping -c 1 -W 1 192.168.100.21 && echo "IN USE - skip steps 5-7" || echo "free"
"$F/lab-18-04/fake-backend.sh" --help
```

**Açıklama:**

- `ping -c 1 -W 1`: Tek paket, 1 saniye bekleme. Yanıt gelirse adres kullanımdadır.
- `--help`: Alt komutları listeler: `status` (yalnızca okur, varsayılan), `setup`, `stop-http`, `start-http`, `teardown`. Yardım metni root gerektirmez; diğer alt komutlar `sudo` ister.

**Betik `setup` ile ne yapar?** Aşağıdaki komutlar betiğin içindekilerle aynıdır; elle çalıştırmanız gerekmez, ama her satırı anlamanız beklenir:

```text
ip netns add m18fake
ip link add m18veth0 type veth peer name m18veth1
ip link set m18veth1 netns m18fake
ip link set m18veth0 up
ip -n m18fake link set lo up
ip -n m18fake addr add 192.168.100.21/32 dev m18veth1
ip -n m18fake link set m18veth1 up
ip -n m18fake route add 192.168.100.10/32 dev m18veth1
ip route add 192.168.100.21/32 dev m18veth0 src 192.168.100.10
nsenter --net=/run/netns/m18fake python3 -m http.server 80  --bind 192.168.100.21 --directory /srv/m18fake
nsenter --net=/run/netns/m18fake python3 -m http.server 443 --bind 192.168.100.21 --directory /srv/m18fake
```

- `ip netns add m18fake`: `m18fake` adlı boş bir ağ ad alanı oluşturur (`/run/netns/m18fake`).
- `ip link add m18veth0 type veth peer name m18veth1`: İki ucu olan bir sanal ethernet kablosu (veth çifti). Bir uçtan giren paket diğer uçtan çıkar.
- `ip link set m18veth1 netns m18fake`: Kablonun bir ucunu ad alanına taşır; diğer ucu (`m18veth0`) helper'da kalır.
- `ip -n m18fake …`: Komutu o ad alanının içinde çalıştırır (`-n` = netns).
- `addr add 192.168.100.21/32`: Ad alanına `worker0`'ın adresini, yalnızca kendisini kapsayan `/32` maskeyle verir.
- `route add 192.168.100.10/32 dev m18veth1`: Ad alanı, helper'a (yanıtların gideceği yer) kablo üzerinden ulaşır.
- `ip route add 192.168.100.21/32 dev m18veth0 src 192.168.100.10`: Helper'da, `192.168.100.21`'e giden trafiği kablonun bu ucuna yönlendirir. `/32` rota, `192.168.100.0/24` ağ rotasından daha özel olduğu için önceliklidir. `src`, paketlerin kaynak adresini helper adresi yapar.
- `nsenter --net=/run/netns/m18fake KOMUT`: Komutu yalnızca o ad alanının **ağıyla** çalıştırır; dosya sistemi ve süreç görünümü helper'ınkidir.
- `python3 -m http.server PORT --bind IP --directory DİZİN`: Python'un yerleşik, test amaçlı HTTP sunucusu. 443'teki sunucu da **düz HTTP** konuşur, TLS değil. Bu bilerek yapılır (Adım 6). Betik iki sunucuyu `setsid nohup` ile başlatır; böylece betik bittikten sonra da çalışmaya devam ederler. Günlükleri `/run/m18fake/http-80.log` ve `/run/m18fake/http-443.log` dosyalarına yazılır; sayfa `/srv/m18fake/index.html`'dir.
- Betik başlamadan önce üç şeyi denetler ve bir sorun görürse **hiçbir şeyi değiştirmeden** durur: helper adresi (`192.168.100.10`) bu makinede mi, `192.168.100.21` zaten yerel bir adres mi, `m18fake` veya `m18veth0` zaten var mı.

Şimdi çalıştırın ve sonucu denetleyin:

```bash
sudo "$F/lab-18-04/fake-backend.sh" setup
sudo "$F/lab-18-04/fake-backend.sh" status
ping -c 2 192.168.100.21
curl -s http://192.168.100.21/
```

**Açıklama:**

- `setup`: Yukarıdaki nesneleri oluşturur ve iki sunucuyu başlatır.
- `status`: Yalnızca okur: ad alanı var mı, helper tarafındaki arayüz ve rota, ad alanındaki adres ve dinlenen portlar, iki sunucunun çalışıp çalışmadığı.
- `ping -c 2`: Yol çalışıyor mu? İki yanıt gelmelidir.
- `curl -s http://192.168.100.21/`: Sahte sayfayı doğrudan (HAProxy'den geçmeden) ister.

**Gerçek çıktı · VM provası 2026-12-08 (RHEL 10.3)** (`setup` ve `curl` satırları; `status` ve `ping` çıktısı provada kaydedilmedi):

```text
fake backend ready on 192.168.100.21:80 and :443 (netns m18fake)
worker0 fake backend (netns m18fake)
```

> **Not — SELinux:** Provada `sudo` + `nsenter` ile başlatılan Python sunucuları `unconfined_t` alanında çalıştı ve ad alanındaki 80 ile 443'e **AVC kaydı olmadan** bağlandı (`sudo ausearch -m AVC -ts recent` → `<no matches>`). Bunlar bir sistem servisi değil, yönetici kabuğundan başlatılan süreçlerdir; bu yüzden httpd gibi servislere uygulanan `http_port_t` kısıtı onlara uygulanmaz. Kendi makinenizde aynı denetimi yapın: `ps -eZ | grep http.server`.

Yaklaşık 10 saniye bekleyip istatistik sayfasına tekrar bakın:

```bash
sleep 10
curl -s 'http://127.0.0.1:9000/stats;csv' | cut -d, -f1,2,18 | grep -E 'ingress|pxname' | column -t -s,
sudo journalctl -u haproxy --since "-1min" --no-pager | grep -i worker0
```

**Açıklama:** `rise 2` ve `inter 5s` nedeniyle iki başarılı TCP denetiminden (~10 sn) sonra `worker0` `UP` olur; `worker1` `DOWN` kalır. Günlükte `Server ingress-router-80/worker0 is UP` satırı görünür. Aynı satırın günlükte iki kez görünmesi olağandır (provada da böyleydi).

**Örnek çıktı** (sunucu satırlarının `UP` durumu provada `ingress-router-443,worker0,UP` ve `ingress-router-80,worker0,UP` olarak gözlendi; tablo biçimi ve diğer satırlar örnektir):

```text
# pxname            svname    status
ingress-router-443  FRONTEND  OPEN
ingress-router-443  worker0   UP
ingress-router-443  worker1   DOWN
ingress-router-443  BACKEND   UP
ingress-router-80   FRONTEND  OPEN
ingress-router-80   worker0   UP
ingress-router-80   worker1   DOWN
ingress-router-80   BACKEND   UP
… Server ingress-router-80/worker0 is UP, reason: Layer4 check passed …
```

### Adım 6 — Trafik ve L4 geçişi (passthrough)

Bir uygulama adı üzerinden, yani gerçek kullanıcının izleyeceği yoldan istek gönderin:

```bash
curl -s http://console-openshift-console.apps.ocp.lab.example.com/
curl -s http://rastgele-$RANDOM.apps.ocp.lab.example.com/
```

**Açıklama:**

- Ad, joker kayıt (`*.apps`) üzerinden HAProxy adresine (`192.168.100.10`) çözülür. HAProxy 80'deki bağlantıyı tek sağlıklı arka uca, sahte `worker0`'a iletir ve sahte sayfa döner.
- Gerçek cluster'da aynı yolun sonunda router Pod'u vardır. Router, `Host` başlığına bakarak isteği doğru Route'a gönderir.

**Örnek çıktı:**

```text
worker0 fake backend (netns m18fake)
worker0 fake backend (netns m18fake)
```

Şimdi 443'ü deneyin. Önce düz HTTP ile, sonra TLS ile:

```bash
curl -s http://test.apps.ocp.lab.example.com:443/
curl -sk https://test.apps.ocp.lab.example.com/ ; echo "curl exit code: $?"
```

**Açıklama:**

- Birinci komut 443. porta **düz HTTP** gönderir ve sayfayı alır. HAProxy `mode tcp` ile baytları olduğu gibi iletir; ne konuşulduğuna bakmaz.
- İkinci komut TLS el sıkışması (handshake) başlatır. Arka uç TLS bilmediği için el sıkışma başarısız olur ve `curl` sıfırdan farklı bir çıkış koduyla döner. Hata, TLS'in HAProxy'de sonlandırılmadığını gösterir. Gerçek cluster'da TLS'i router sonlandırır ve sertifikalar OpenShift'te kalır. Senaryodaki ikinci şart böylece kanıtlanır.
- `-k`: Sertifika doğrulamasını atlar. Burada sorun sertifika değil, karşı tarafın TLS konuşmamasıdır.

**Örnek çıktı (hata metni sürüme göre değişir, doğrulanmadı):**

```text
worker0 fake backend (netns m18fake)
curl exit code: 35
```

### Adım 7 — Arka ucu düşürün

Yalnızca 80'deki sahte sunucuyu durdurun ve `DOWN`'a düşüşü izleyin:

```bash
sudo pkill -f 'http.server 80 --bind 192.168.100.21'
date +%T
for i in $(seq 1 8); do
  sleep 3
  printf '%s ' "$(date +%T)"
  curl -s 'http://127.0.0.1:9000/stats;csv' | awk -F, '$1=="ingress-router-80" && $2=="worker0" {print $18}'
done
curl -s -o /dev/null -w 'HTTP %{http_code}\n' http://console-openshift-console.apps.ocp.lab.example.com/ ; echo "curl exit code: $?"
sudo journalctl -u haproxy --since "-2min" --no-pager | grep -iE 'worker0|no server'
```

**Açıklama:**

- `pkill -f 'ŞABLON'`: Komut satırı şablona uyan süreci durdurur; yalnızca 80'deki sunucu kapanır. Betiğin `stop-http` alt komutu **iki** sunucuyu birden durdurur; burada her havuzun kendi denetimini yaptığını görmek için yalnızca birini durduruyoruz.
- Döngü: 3 saniyede bir `worker0`'ın durumunu yazar. Önce `UP`, sonra geçiş sırasında `UP 1/3`, `UP 2/3` gibi ara durumlar, en sonunda `DOWN` görürsünüz. `fall 3` × `inter 5s` ≈ 15 saniye; provada `DOWN` yaklaşık 12 saniye sonra görüldü.
- Son `curl`: Sağlıklı arka uç kalmadığında `mode tcp` HAProxy bağlantıyı yanıt vermeden kapatır. `curl` HTTP kodu `000` yazar ve sıfırdan farklı bir çıkış koduyla döner (ör. 52, "Empty reply from server"). `mode http` olsaydı HAProxy `503` dönerdi.
- Günlükte `Server ingress-router-80/worker0 is DOWN` ve `proxy ingress-router-80 has no server available!` satırları görünür.

**Örnek çıktı (saatler ve `curl` kodu örnektir; ara durumlar ve ~12 sn'lik düşüş provada gözlendi):**

```text
10:42:01
10:42:04 UP
10:42:07 UP 1/3
10:42:10 UP 2/3
10:42:13 DOWN
10:42:16 DOWN
...
HTTP 000
curl exit code: 52
… Server ingress-router-80/worker0 is DOWN, reason: Layer4 connection problem, info: "Connection refused" …
… proxy ingress-router-80 has no server available!
```

443 havuzundaki `worker0` hâlâ `UP`'tır: her `listen` bölümü kendi denetimini yapar. Sahada router Pod'u bir node'da durursa o node her iki havuzda birden düşer.

İsterseniz bu durumu da görün ve sonra sunucuları geri getirin:

```bash
sudo "$F/lab-18-04/fake-backend.sh" stop-http
sleep 20
curl -s 'http://127.0.0.1:9000/stats;csv' | awk -F, '$2=="worker0" {print $1","$2","$18}'
sudo "$F/lab-18-04/fake-backend.sh" start-http
```

**Açıklama:** `stop-http` iki sunucuyu durdurur; 20 saniye sonra `worker0` her iki havuzda `DOWN` olur. `start-http` ad alanı yerinde durduğu sürece iki sunucuyu yeniden başlatır (`http.server running on 192.168.100.21:80 and :443`); yaklaşık 10 saniye sonra ikisi de `UP` olur.

### Adım 8 — Betikle doğrulama

```bash
cd ~/openshift/scripts/m18
sudo ./verify-lb.sh --local --zone "$(cat ~/m18-fw-zone.txt)"
echo "exit code: $?"
```

**Açıklama:**

- Uzak kontroller: `api`, `api-int`, `*.apps` adlarının çözüldüğü adreste 6443, 22623, 443 ve 80 portlarına TCP bağlantısı açılabiliyor mu? Bu yalnızca dinleyiciyi (listener) kanıtlar, arka ucun sağlığını değil.
- `--local`: Helper üzerindeki kontroller. Servis etkin mi, `haproxy -c` geçiyor mu, portlar HAProxy'de mi, SELinux ve `haproxy_connect_any` durumu, güvenlik duvarı (verilen bölgede) ve istatistik sayfasındaki arka uç durumları.
- `--zone`: LAB-18-03'te bulduğunuz bölge. Betik bölgenin hedefine de bakar: hedefi `ACCEPT` olan ve reddetme kuralı içermeyen bir bölge (ör. `trusted`) için "accepts all traffic" yazar. `libvirt` bölgesinin hedefi `ACCEPT` olsa da en düşük öncelikli bir `reject` kuralı içerir; betik bu bölgeyi "her şeyi kabul eder" saymaz ve portları tek tek denetler (2026-12-08 provası). Kuralları LAB-18-03 Adım 4'teki gibi `--list-all` ile kendiniz de doğrulayın.

**Beklenen:** FAIL yok. Arka uç durumları `INFO` satırlarıyla listelenir. Bir havuzda hem `UP` hem `DOWN` sunucu varsa betik `WARN` yazar (ör. 443 havuzunda `worker0 UP`, `worker1 DOWN`); bütün sunucuları `DOWN` olan havuzlar kurulumdan önce beklendiği için `INFO` olarak geçer. `WARN` çıkış kodunu değiştirmez; FAIL yoksa çıkış kodu `0`'dır.

**Gerçek çıktı · VM provası 2026-12-08 (RHEL 10.3)** (kısaltılmış; provada bütün node adreslerinde sahte dinleyici vardı, bu yüzden sayılar sizin ortamınızdakinden farklıdır):

```text
PASS  haproxy -c: /etc/haproxy/haproxy.cfg is valid
PASS  SELinux boolean haproxy_connect_any is on
PASS  firewalld zone public opens 6443/tcp
PASS  firewalld zone public opens 22623/tcp
...
verify-lb: 16 passed, 0 warnings, 0 failed
```

**Örnek çıktı (bu labın düzeninde, kısaltılmış; doğrulanmadı):**

```text
== Listeners through DNS names (from this host) ==
PASS  TCP  api.ocp.lab.example.com:6443 open (Kubernetes API; listener only, backend health not implied)
...
== Backend states (stats page) ==
INFO  api-server-6443              master0    DOWN
...
INFO  ingress-router-443           worker0    UP
INFO  ingress-router-443           worker1    DOWN
WARN  ingress-router-443: 1 of 2 backends DOWN (node off, service stopped or health check failing)
INFO  api-server-6443: every backend is DOWN (expected until the nodes are installed)
...
verify-lb: 14 passed, 1 warnings, 0 failed
exit code: 0
```

Provada bir arka uç arızasından sonra aynı uyarı şöyle görüldü: `WARN  ingress-router-80: 1 of 2 backends DOWN (node off, service stopped or health check failing)`.

## Sonuç Doğrulaması

- [ ] `systemctl is-active haproxy` → `active`; `systemctl is-enabled haproxy` → `enabled`.
- [ ] `sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK` → `CONFIG-OK` (çıkış kodu `0`).
- [ ] `systemctl show haproxy -p After` çıktısında `named.service` (veya `dnsmasq.service`) var.
- [ ] `ss -ltnp` çıktısında 6443, 22623, 443, 80 ve `127.0.0.1:9000` HAProxy'de.
- [ ] Sahte arka uç `UP` olduğunda `*.apps` adına gelen istek sahte sayfayı döndürdü; durdurulduğunda ~15 saniye içinde `DOWN` oldu.
- [ ] 443'e düz HTTP geçti, TLS denemesi başarısız oldu ve nedenini açıklayabiliyorsunuz.
- [ ] `verify-lb.sh --local` çıkış kodu `0`.
- [ ] `getenforce` → `Enforcing`.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| İstatistik sayfasında bir sunucu `MAINT (resolution)` | Ad çözülmüyor: kayıt yok, yanlış yazılmış veya helper'daki DNS kapalı | `getent hosts master0.ocp.lab.example.com`; `dig @127.0.0.1 master0.ocp.lab.example.com`; `systemctl is-active named`. Kayıt düzelince sunucu `reload` gerekmeden devreye girer |
| Servis açılmıyor: `could not resolve address 'master0.ocp.lab.example.com'` | `init-addr … none` seçeneği dosyadan çıkarılmış (ör. eski bir kopya) ve bir ad çözülemiyor; HAProxy tek bir çözülemeyen adda tamamen durur, API ve Ingress birlikte düşer | Kurs dosyasını yeniden kopyalayın; helper'ın çözücüsünü düzeltin (LAB-18-02 Adım 7). Belirti yük dengeleyicide görünse de kök neden DNS'tir |
| Helper yeniden başladıktan sonra sunucular bir süre `MAINT (resolution)` | HAProxy named'den önce açıldı | Adım 2'deki `10-after-dns.conf` ek dosyası; `systemctl show haproxy -p After` |
| Servis açılmıyor: `cannot bind socket [0.0.0.0:80]` | Portu başka süreç tutuyor (httpd hâlâ 80'de, OpenShift Local) | `sudo ss -ltnp 'sport = :80'`; httpd 8080'de mi (LAB-18-03)? `crc stop` |
| Servis açılmıyor: `cannot bind socket (Permission denied) for [0.0.0.0:6443]` | `haproxy_connect_any` kapalı; 6443 ve 22623'ün HTTP türü yok (`unreserved_port_t`) | `sudo ausearch -m AVC -ts recent -c haproxy` → `denied { name_bind } … src=6443`; `sudo setsebool -P haproxy_connect_any=1` (LAB-18-03 Adım 5). SELinux'u kapatmayın |
| Bütün arka uçlar `DOWN` | Kurulumdan önce beklenen durum | Node'lar kurulunca `UP` olur (LAB-18-08) |
| Sahte `worker0` `UP` olmuyor | Rota veya ad alanı adresi eksik; sunucu başlamadı | `ping 192.168.100.21`; `ip route get 192.168.100.21`; `sudo "$F/lab-18-04/fake-backend.sh" status`; `sudo cat /run/m18fake/http-80.log` |
| `ping 192.168.100.21` yanıt yok | Ad alanındaki dönüş rotası (`192.168.100.10/32`) eksik veya arayüz kapalı | `sudo ip -n m18fake route`; `sudo ip -n m18fake link` |
| `fake-backend.sh setup`: `m18fake or m18veth0 already exists` | Önceki deneme temizlenmedi | `sudo "$F/lab-18-04/fake-backend.sh" status`, sonra `teardown` ve yeniden `setup` |
| `fake-backend.sh setup`: `helper address 192.168.100.10 is not on this host` | Makine ağı arayüzünde helper adresi yok (LAB-18-02 ön koşulu) | `ip -4 -br addr`; helper adresini makine ağı arayüzüne verin. Betik hiçbir şeyi değiştirmeden durmuştur |
| `curl … apps …` başka bir sayfa döndürüyor | Ad helper dışında bir adrese çözülüyor | `getent hosts test.apps.ocp.lab.example.com` → `192.168.100.10` olmalı |
| Değişiklik etkisiz | `reload` yapılmadı | `sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK && sudo systemctl reload haproxy` |

## Temizlik

Sahte arka ucu ve geçici ağ kaynaklarını mutlaka silin:

```bash
sudo "$F/lab-18-04/fake-backend.sh" teardown
```

**Açıklama:** `teardown` yalnızca `setup`'ın oluşturduklarını kaldırır: iki Python sunucusunu durdurur (biri Adım 7'de zaten durdu), helper'daki `192.168.100.21/32` rotasını siler, `m18fake` ad alanını siler (içindeki `m18veth1` silinince veth çiftinin diğer ucu `m18veth0` da gider; kalırsa ayrıca silinir) ve `/srv/m18fake` ile `/run/m18fake` dizinlerini kaldırır. Son satır `teardown done` olmalıdır.

**Temizliği doğrulama:**

```bash
ip netns list | grep -c m18fake
ip link show m18veth0 2>&1 | head -n 1
ip route get 192.168.100.21 | head -n 1
pgrep -fc 'http.server .* --bind 192.168.100.21'
```

Beklenen: `0`; `Device "m18veth0" does not exist.`; rota artık `m18veth0` değil, makine ağı arayüzünü (`crc-host`'ta `virbr-ocp`) gösterir; `0`.

HAProxy sonraki lablarda (LAB-18-06, 08, 09, 14) kullanılır; **kaldırmayın**. Tam geri alma (modül sonunda):

```bash
sudo systemctl disable --now haproxy
sudo cp -a /etc/haproxy/haproxy.cfg.orig /etc/haproxy/haproxy.cfg
sudo rm -rf /etc/systemd/system/haproxy.service.d
sudo systemctl daemon-reload
cat ~/m18-sebool-before.txt
```

**Açıklama:** Servisi durdurup açılışta başlamasını engeller, özgün yapılandırmayı geri yükler ve Adım 2'deki açılış sırası ek dosyasını kaldırır (`daemon-reload` systemd'nin birim tanımlarını yeniden okumasını sağlar). Boole değeri başlangıçta `off` idiyse: `sudo setsebool -P haproxy_connect_any=0`. `crc-host`'ta OpenShift Local'a dönecekseniz en azından `sudo systemctl stop haproxy` yeterlidir.

## Challenge

1. **API havuzunu `UP` yapın:** `master0` (`192.168.100.11`) için ikinci bir ad alanı kurun. İçinde, `/readyz` isteğine TLS üzerinden `200` dönen bir sunucu çalıştırın (kendinden imzalı sertifika: `openssl req -x509 …`; Python'un `ssl` modülü). `api-server-6443` havuzunda `master0`'ın `UP` olduğunu ve `curl -k https://api.ocp.lab.example.com:6443/readyz` isteğinin yanıt aldığını gösterin. Sonra sunucuyu `/readyz` için `500` döndürecek şekilde değiştirin: TCP bağlantısı açık olduğu hâlde neden `DOWN` olur? Temizleyin.
2. **Kompakt cluster'a çevirin:** Yapılandırmanın bir kopyasında Ingress havuzlarını kompakt düzene (master0-2) çevirin, `sudo haproxy -c -f DOSYA && echo CONFIG-OK` ile denetleyin ve `reload` edin. Bağlantıları kesmeden yeniden yükleme (`reload`) ile yeniden başlatma (`restart`) arasındaki farkı günlükten gösterin. Özgün yapılandırmaya geri dönün.
3. **Bootstrap satırı:** UPI'de `bootstrap` sunucusu neden `backup` olarak tanımlanır ve neden `wait-for bootstrap-complete` sonrasında kaldırılmalıdır? Yalnızca yazılı yanıt; LAB-18-14'te uygulanır.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 5 (ağ ad alanı) en çok soru alan bölümdür; kavramı tahtada bir kutu ve bir kabloyla çizin (helper ↔ veth ↔ ad alanı). `crc-host`'ta `crc stop` ve port kontrolü 5 dk ekleyebilir.
- **Canlı demo:** Adım 7'yi yansıtın. Bir terminalde döngüyü, diğerinde `journalctl -u haproxy -f`'yi açın ve sunucuyu durdurun. Sınıftan `DOWN`'a kaç saniyede düşeceğini önceden tahmin etmelerini isteyin (`fall × inter`). Ardından API havuzunun `inter 5s fall 3` (+ `timeout check 5s`) ile resmî 30 saniye sınırının neden rahatça içinde kaldığını hesaplatın.
- **Vurgulanacak noktalar:** (1) `OPEN` ≠ `UP`: port açık olması sağlık demek değildir. (2) L4 yük dengeleyici TLS'i açmaz; sertifikalar router'dadır. (3) API'de oturum yapışkanlığı yoktur. (4) 22623 yalnızca makine ağına açılır. (5) SELinux için boole değeri yeterlidir.
- **Sınıfa sorular:** "Ingress havuzunda neden `balance source`, API'de neden `roundrobin`?" · "Helper bozulursa ne olur? (tek arıza noktası; V1 veya çift HAProxy + keepalived)" · "Kompakt cluster'da Ingress arka uçları neden master'lar?"
- **Takılma noktaları:** `fake-backend.sh`'yi `sudo` olmadan çalıştırmak (`run as root` hatası); Adım 7'deki `curl`'ün `000` yazmasını hata sanmak; temizlikte `teardown`'ın unutulması (rota kalır; sonraki labda `192.168.100.21`'e giden trafik ad alanına gider; LAB-18-08 öncesinde mutlaka kontrol edin); `crc-host`'ta OpenShift Local'ın portları tutması.
- **Paylaşımlı sınıf:** Her öğrencinin kendi helper'ı vardır. Ortak bir helper'da yapılmaz.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | `crc-host`, RHEL 10.3, SELinux Enforcing; makine ağı yerine veth + ağ ad alanı düzeni (gerçek libvirt köprüsü `virbr-ocp` değil) |
| Ürün sürümleri | RHEL 10.3; `haproxy-3.0.5-7.el10_3` |
| Kanıt | Prova çıktıları lab metnine "Gerçek çıktı" etiketiyle işlendi; temizlenmiş kanıt dosyası (`evidence/LAB-18-04/`) henüz yok |
| Statik kontrol | Yük dengeleyici gereksinimleri (L4, oturum yapışkanlığı yok, `/readyz`, 30 sn, 22623 iç) `openshift-docs` (`installation-load-balancing-user-infra.adoc`, `installation-load-balancing-user-infra-example.adoc`, `agent-install-load-balancing-none.adoc`, iki dal) ile karşılaştırıldı; `haproxy.cfg` okunup tabloyla eşlendi; `verify-lb.sh` seçenekleri `--help` çıktısından ve betik kaynağından alındı. Komutlar çalıştırılmadı. |
| Açık engeller | VM provası (2026-12-08): SELinux boole değeri kapalıyken 6443/22623 `name_bind` reddi, boole değeri veya port etiketiyle bütün sunucuların `UP` olması, `verify-lb.sh` (uzak 4/4, `--local` 16/16), uçtan uca round robin, `fake-backend.sh` (`setup`/`stop-http`/`start-http`/`teardown`, AVC'siz 80/443), `UP 2/3` ara durumu ve ~12 sn'de `DOWN` gözlendi. Gözlenmedi: Adım 2'deki `After=named` ek dosyası; `fake-backend.sh`'nin gerçek libvirt köprüsü üzerinde çalışması; `crc stop` sonrasında portların boşalması; Adım 6–7'deki `curl` çıkış kodları |

## Kaynaklar

- Kullanıcı yönetimli yük dengeleyici gereksinimleri: `openshift-docs` → `modules/installation-load-balancing-user-infra.adoc` — `enterprise-4.22`, `enterprise-5.0`, 2026-12-08
- Örnek HAProxy yapılandırması ve SELinux boole değeri: `modules/installation-load-balancing-user-infra-example.adoc` — 2026-12-08
- Agent-based Installer, `platform: none` yük dengeleme: `modules/agent-install-load-balancing-none.adoc` — 2026-12-08
- Kursun örnek dosyası: `labs/files/lab-18-04/haproxy.cfg`; betik: `scripts/m18/verify-lb.sh`
- HAProxy yapılandırma kılavuzu (`http-check send`, `inter`/`fall`/`rise`, istatistik CSV alanları): https://docs.haproxy.org/ — 2026-12-08 (sürüme göre bölüm; ek kaynak)
