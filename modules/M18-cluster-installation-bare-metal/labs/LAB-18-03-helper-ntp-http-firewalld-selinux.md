# LAB-18-03 — Helper: NTP, HTTP Dosya Sunucusu, firewalld ve SELinux

Bu labda helper'ın kalan üç temel görevini kurarsınız. `chronyd` makine ağına zaman sunacak, `httpd` 8080. porttan kurulum dosyalarını yayınlayacak, firewalld da node'ların bu servislere ulaşmasına izin verecek. SELinux'u hiçbir adımda kapatmazsınız. Bunun yerine bir dosya bağlamı (context) hatasını bilerek üretir, denetim günlüğünde (audit log) bulur ve `restorecon` ile düzeltirsiniz. Son olarak HAProxy'nin (LAB-18-04) ihtiyaç duyduğu SELinux boole değerini açarsınız. Pull secret gerekmez.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 |
| **Süre** | ~40 dk |
| **Uyumlu ortamlar** | RHEL 10 helper: `crc-host` (`ENV-01 (GCP VM)`, kursun prova ortamı), `ENV-07 (tek host)` helper VM'i, `ENV-08` helper makinesi |
| **Gerekli yetki** | Helper'da `sudo` yetkili normal kullanıcı. Cluster yetkisi gerekmez |
| **Öğrenci başına ortam** | Kendi helper makinesi (LAB-18-02'deki makine) |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## İçindekiler

- [Amaç](#amaç) · [Seviye & Süre](#seviye--süre) · [Ön Koşullar](#ön-koşullar) · [Uyumlu Ortamlar](#uyumlu-ortamlar) · [Senaryo](#senaryo)
- [Adımlar](#adımlar): 0 değişkenler ve başlangıç durumu · 1 NTP · 2 httpd · 3 SELinux bağlamı deneyi · 4 firewalld · 5 HAProxy boole değeri · 6 betikle doğrulama
- [Sonuç Doğrulaması](#sonuç-doğrulaması) · [Sık Karşılaşılan Hatalar](#sık-karşılaşılan-hatalar) · [Temizlik](#temizlik) · [Challenge](#challenge) · [Eğitmen Notu](#eğitmen-notu) · [Doğrulama Durumu](#doğrulama-durumu)

## Amaç

Bu lab sonunda:

- `chronyd`'yi makine ağına zaman sunan bir NTP sunucusu olarak **yapılandırabilecek**, `allow` ve `local stratum` satırlarının işlevini **açıklayabileceksiniz**.
- `httpd`'yi 8080. portta, yalnızca makine ağına dosya sunacak şekilde **kurabileceksiniz**.
- SELinux kaynaklı bir `403 Forbidden` hatasını `ls -Z` ve `ausearch` ile **teşhis edip** `restorecon` ile **giderebileceksiniz**.
- firewalld'de doğru bölgeye (zone) servis ve port **ekleyebilecek**, kuralların hangi trafik için geçerli olduğunu **açıklayabileceksiniz**.
- HAProxy için gereken SELinux boole değerini (boolean) kalıcı olarak **açabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Adım 0 ~5 dk · Adım 1 (NTP) ~8 dk · Adım 2 (httpd) ~8 dk · Adım 3 (SELinux deneyi) ~7 dk · Adım 4 (firewalld) ~5 dk · Adım 5–6 ~5 dk · Temizlik ~2 dk · Challenge (isteğe bağlı) ~15 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] LAB-18-02 tamamlandı: helper adresi `192.168.100.10` mevcut, `named` çalışıyor, helper kendi DNS'ini kullanıyor.
- [ ] Ders notunun 5.2 bölümü (helper servis haritası) ve [architecture.md §3](../architecture.md#3-helper-servis-haritası-ve-port-matrisi-d11) (port matrisi).
- [ ] M01'den: `systemctl`, `journalctl`, firewalld bölgeleri, SELinux kipleri ve bağlamları. Hatırlatma gerekirse M01'in SELinux bölümünü yeniden okuyun.
- [ ] Ön kontrol:

```bash
getenforce
systemctl is-active named
ip -4 -br addr | grep -w '192.168.100.10'
ls ~/openshift/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-03/
```

**Açıklama:**

- `getenforce`: `Enforcing` olmalı ve lab boyunca öyle kalacak.
- `systemctl is-active named`: LAB-18-02'deki DNS sunucusu `active` olmalı.
- `ip -4 -br addr | grep -w …`: Helper adresi bir arayüzde görünmeli (`crc-host`'ta `virbr-ocp`).
- `ls …/lab-18-03/`: Üç örnek dosya görünmeli.

**Örnek çıktı:**

```text
Enforcing
active
virbr-ocp        UP             192.168.100.1/24 192.168.100.10/24
chrony.conf  firewalld-services.txt  httpd-ocp.conf
```

## Uyumlu Ortamlar

| Ortam | Durum | Güvenlik duvarı bölgesi | NTP üst kaynağı | Bilinen kısıtlar |
|---|---|---|---|---|
| `crc-host` (`ENV-01 (GCP VM)`) | DOCUMENTED | `libvirt` (köprü `virbr-ocp` bu bölgededir) | Google Cloud meta veri sunucusu (`metadata.google.internal`) | `libvirt` bölgesinin hedefi `ACCEPT` olsa da en düşük öncelikli bir `reject` kuralı vardır; betikler bu bölgeyi "her şeyi kabul eder" saymaz ve servisleri tek tek denetler (Adım 6). Helper ile "dış istemci" aynı makinede olduğu için güvenlik duvarının gerçek testi LAB-18-05 ve LAB-18-07'de yapılır |
| `ENV-07 (tek host)` helper VM'i | DOCUMENTED | Helper VM'inin varsayılan bölgesi (genellikle `public`) | Dosyadaki `pool` satırı (internet) | Yok. Dış test hipervizör host'undan (`192.168.100.1`) yapılabilir |
| `ENV-08` helper makinesi | DOCUMENTED | Makine ağı arayüzünün bölgesi | Sahanın NTP sunucusu | Kurumsal güvenlik politikası 22623'ün açılmasını kısıtlayabilir (Challenge 1) |
| Developer Sandbox / OpenShift Local | Uygulanmaz | — | — | Helper bir RHEL makinesidir; cluster değil |

## Senaryo

Ege Tekstil kurulum planında (LAB-18-01) helper'ın DNS'i hazır. Kurulum ekibi şimdi üç şey istiyor. Node'lar aynı saati kullanmalı, çünkü saat farkı (clock skew) sertifika doğrulamasını ve etcd'yi bozar. UPI provası (LAB-18-14) ve PXE (LAB-18-05) için bir dosya sunucusu gerekiyor. Güvenlik ekibinin şartı da açık: SELinux kapatılmayacak ve yalnızca port matrisindeki portlar açılacak.

```mermaid
flowchart LR
    N["Node'lar<br/>192.168.100.0/24"] -- "123/udp" --> C["chronyd<br/>(allow 192.168.100.0/24)"]
    N -- "8080/tcp" --> H["httpd<br/>/var/www/html/ocp"]
    C -- "üst kaynak" --> U["NTP havuzu / meta veri sunucusu / saha NTP"]
    subgraph helper["Helper 192.168.100.10 — firewalld + SELinux enforcing"]
        C
        H
    end
```

Oluşturulacaklar: `/etc/chrony.conf` (özgünü `.orig`); `httpd` paketi, `Listen 8080`, `/etc/httpd/conf.d/ocp.conf`, `/var/www/html/ocp/`; firewalld kuralları; `haproxy_connect_any` boole değeri. Başlangıç durumunu Adım 0'da bir dosyaya kaydedersiniz; temizlik bu kayda göre yapılır.

## Adımlar

### Adım 0 — Değişkenler ve başlangıç durumu

```bash
F=~/openshift/modules/M18-cluster-installation-bare-metal/labs/files
IFACE="$(ip -4 -o addr show | awk '$4 ~ /^192\.168\.100\.10\// {print $2; exit}')"
ZONE="$(sudo firewall-cmd --get-zone-of-interface="${IFACE}" 2>/dev/null || sudo firewall-cmd --get-default-zone)"
echo "interface: ${IFACE}  zone: ${ZONE}"
echo "${ZONE}" > ~/m18-fw-zone.txt
getsebool haproxy_connect_any | tee ~/m18-sebool-before.txt
sudo firewall-cmd --zone="${ZONE}" --list-all | tee ~/m18-fw-before.txt
```

**Açıklama:**

- `F=…`: Örnek dosyaların dizini (LAB-18-02'deki gibi).
- `ip -4 -o addr show | awk …`: Her adresi tek satırda (`-o`) yazar. `awk`, dördüncü alanı `192.168.100.10/` ile başlayan satırın arayüz adını (ikinci alan) alır.
- `firewall-cmd --get-zone-of-interface=ARAYÜZ`: Arayüzün bağlı olduğu firewalld bölgesini yazar. Arayüz hiçbir bölgeye açıkça atanmamışsa komut hata verir. O durumda varsayılan bölge geçerlidir; `||` sonrası onu alır.
- Neden bölge önemli: firewalld bir paketi, geldiği arayüzün (veya kaynak adresinin) bölgesindeki kurallarla değerlendirir. Kuralı yanlış bölgeye eklerseniz node'lar yine engellenir. `crc-host`'ta libvirt köprüyü `libvirt` bölgesine koyar. Bu bölge yönlendirilen trafiğe izin verir, host'un kendisine gelen trafikte ise yalnızca `dhcp`, `dhcpv6`, `dns`, `ssh`, `tftp` ve ICMP'yi kabul edip gerisini reddeder (libvirt'in `libvirt.zone` dosyası).
- `getsebool haproxy_connect_any`: Boole değerinin şimdiki hâli; temizlikte geri dönmek için kaydedilir.
- `--list-all`: Bölgedeki servisler, portlar ve kaynaklar. Çıktı da temizlik için saklanır.

**Örnek çıktı (`crc-host`, doğrulanmadı):**

```text
interface: virbr-ocp  zone: libvirt
haproxy_connect_any --> off
libvirt (active)
  target: ACCEPT
  ingress-priority: 0
  egress-priority: 0
  icmp-block-inversion: no
  interfaces: virbr-ocp
  sources:
  services: dhcp dhcpv6 dns ssh tftp
  ports:
  protocols: icmp ipv6-icmp
  ...
  rich rules:
	rule priority="32767" reject
```

`ENV-07`/`ENV-08`'de bölge genellikle `public` olur. Yeni bir terminal açarsanız `ZONE="$(cat ~/m18-fw-zone.txt)"` ile geri alın.

> **Uyarı — Varsayılan bölgeye güvenmeyin:** Bazı bulut imajlarında firewalld'nin varsayılan bölgesi `trusted`'dır (hedef `ACCEPT`); kursun 2026-12-08 VM provasında da böyleydi. Makine ağı arayüzü ise başka bir bölgede (`public`, `libvirt`) olabilir. `--zone` vermeden eklenen kural varsayılan bölgeye gider ve node'ları etkilemez. Bu labdaki bütün `firewall-cmd` komutları bu yüzden `--zone="${ZONE}"` ile yazılmıştır. firewalld bir paketin bölgesini şu sırayla seçer: önce kaynak (source) bağlaması, sonra arayüz bağlaması, en son varsayılan bölge.

### Adım 1 — NTP sunucusu (`chronyd`)

Önce kurs dosyasını okuyun:

```bash
grep -vE '^\s*(#|$)' "$F/lab-18-03/chrony.conf"
```

**Açıklama:** Yorum ve boş satırları gizler. Okurken şu satırları bulun:

| Satır | Anlamı |
|---|---|
| `pool 2.rhel.pool.ntp.org iburst` | Üst zaman kaynağı. `iburst`, açılışta ilk birkaç sorguyu hızlı göndererek eşzamanlamayı kısaltır |
| `makestep 1.0 3` | Saat 1 saniyeden fazla saparsa ilk 3 güncellemede saati kademeli değil, bir anda düzeltir |
| `allow 192.168.100.0/24` | **Sunucu satırı:** Bu ağdan gelen NTP isteklerine yanıt ver. Bu satır yoksa `chronyd` yalnızca istemcidir |
| `local stratum 10` | Üst kaynağa ulaşılamasa da yerel saati "düşük kaliteli" (katman 10) kaynak olarak sunmaya devam et; izole lab ağında node'lar zaman alabilsin |

Node'lar bu sunucuyu `agent-config.yaml` içindeki `additionalNTPSources` alanından öğrenir (LAB-18-07, LAB-18-08).

Paketi denetleyip yapılandırmayı yerleştirin. `crc-host`'ta ENV-04 Faz E.2'yi yaptıysanız yedek zaten vardır; komut özgün yedeği ezmez:

```bash
rpm -q chrony || sudo dnf -y install chrony
[ -e /etc/chrony.conf.orig ] || sudo cp -a /etc/chrony.conf /etc/chrony.conf.orig
sudo cp "$F/lab-18-03/chrony.conf" /etc/chrony.conf
```

**Açıklama:**

- `rpm -q chrony || sudo dnf -y install chrony`: Paket kurulu değilse kurar (`||` yalnızca ilk komut başarısız olursa ikinciyi çalıştırır). RHEL'de `chrony` genellikle kuruludur.
- `[ -e DOSYA ] || cp -a …`: Yedek yoksa alır. Böylece labı ikinci kez çalıştırdığınızda özgün dosyanın yedeği kurs dosyasıyla ezilmez.

Üst kaynağı ortama göre ayarlayın:

| Ortam | Ne yapılır |
|---|---|
| `crc-host` | Aşağıdaki `sed` (Google Cloud'da önerilen kaynak meta veri sunucusudur) |
| `ENV-07 (tek host)` | Hiçbir şey; `pool` satırı internete çıkar |
| `ENV-08` | `pool` satırını sahanın NTP sunucusuyla değiştirin: `server <saha-ntp> iburst` |

```bash
sudo sed -i 's/^pool 2\.rhel\.pool\.ntp\.org iburst$/server metadata.google.internal iburst/' /etc/chrony.conf
grep -nE '^(pool|server|allow|local)' /etc/chrony.conf
```

**Açıklama:** `sed` yalnızca tam eşleşen `pool` satırını değiştirir; `grep -n` sonucu gösterir. Kurs dosyasının başlığına göre RHEL 10.3'ün Google Cloud imajı zaten `server metadata.google.internal iburst` satırıyla gelir; yani `crc-host`'ta sonuç, kaynak satırı açısından özgün dosyayla aynıdır. Fark yalnızca `allow` ve `local` satırlarıdır: `diff /etc/chrony.conf.orig /etc/chrony.conf` ile görün.

Uygulayın ve izleyin:

```bash
sudo restorecon -v /etc/chrony.conf
sudo systemctl enable chronyd
sudo systemctl restart chronyd
sleep 10
chronyc sources -v
chronyc tracking
```

**Açıklama:**

- `restorecon -v`: Dosyanın SELinux bağlamını politikadaki varsayılana (`etc_t`) getirir. `cp` hedefin bağlamını verir, bu yüzden genellikle değişiklik yazmaz; alışkanlık olarak her yapılandırma dosyasından sonra çalıştırılır.
- `enable` + `restart`: Açılışta başlamasını sağlar ve yeni yapılandırmayı yükler.
- `sleep 10`: `iburst` sorgularının yanıt alması için kısa bir bekleme.
- `chronyc sources -v`: Kaynak listesi; `-v` sütunların açıklamasını da basar. Satır başındaki `^*` "şu an eşzamanlanılan kaynak", `^?` "ulaşılamıyor" demektir.
- `chronyc tracking`: Yerel saatin durumu. `Leap status : Normal` eşzamanlı demektir; `System time` satırı farkı gösterir.

**Örnek çıktı (`crc-host`, kısaltılmış; VM provasında helper stratum 3'te eşzamanlandı, diğer değerler örnektir):**

```text
MS Name/IP address         Stratum Poll Reach LastRx Last sample
===============================================================================
^* metadata.google.internal      2   6    17     5   +12us[  +20us] +/-  350us

Reference ID    : A9FEA9FE (metadata.google.internal)
Stratum         : 3
...
Leap status     : Normal
```

> **Uyarı — `crc-host`'ta `^?` görürseniz:** LAB-18-02 Adım 7'den sonra helper adları kendi BIND'ine sorar. `metadata.google.internal` adı DNSSEC doğrulamasına takılıyorsa çözülmez ve kaynak `^?` kalır. Çözüm LAB-18-02 Adım 7'deki `.internal` uyarısındadır (`validate-except`). Kontrol: `getent hosts metadata.google.internal`.

Sunucu tarafını kontrol edin:

```bash
sudo ss -lunp 'sport = :123'
sudo chronyc serverstats
```

**Açıklama:**

- `ss -lunp 'sport = :123'`: UDP 123'ü dinleyen süreç `chronyd` olmalıdır. `allow` satırı olmadan `chronyd` bu portu açmaz.
- `chronyc serverstats`: Sunucu olarak alınan ve yanıtlanan NTP isteklerinin sayaçları. Bazı `chronyc` komutları yalnızca yerel yönetim soketinden çalışır; bu yüzden `sudo` ile çalıştırın. Henüz istemci olmadığı için sayılar sıfır veya küçüktür; LAB-18-07'de SNO node'u bağlandıktan sonra artar.

**Örnek çıktı (doğrulanmadı):**

```text
State  Recv-Q Send-Q Local Address:Port Peer Address:PortProcess
UNCONN 0      0            0.0.0.0:123       0.0.0.0:*    users:(("chronyd",pid=1234,fd=7))
NTP packets received       : 0
NTP packets dropped        : 0
...
```

### Adım 2 — HTTP dosya sunucusu (`httpd`, 8080)

Kurs dosyasını okuyun:

```bash
grep -vE '^\s*(#|$)' "$F/lab-18-03/httpd-ocp.conf"
```

**Açıklama:** Dosya üç şey yapar. `/var/www/html/ocp` dizinini listelenebilir yapar (`Options +Indexes`), erişimi makine ağına ve helper'ın kendisine kısıtlar (`Require ip 192.168.100.0/24 127.0.0.1 ::1`) ve `.ign` uzantısına JSON türü verir.

> **Not — Neden 8080?** Aynı helper'da HAProxy (LAB-18-04) 80 ve 443'ü Ingress için kullanacak. Bir portu yalnızca bir süreç dinleyebilir; bu yüzden httpd 8080'e taşınır. Aynı nedenle `mod_ssl` kurmayın: onun `ssl.conf` dosyası 443'ü dinler.

Paketleri kurun ve portların boş olduğunu görün:

```bash
sudo dnf -y install httpd policycoreutils-python-utils
sudo ss -ltnp '( sport = :80 or sport = :8080 )'
```

**Açıklama:**

- `httpd`: Apache HTTP sunucusu. `policycoreutils-python-utils`: `semanage` komutunu sağlar (SELinux port ve dosya bağlamı yönetimi).
- `ss -ltnp '( sport = :80 or sport = :8080 )'`: TCP 80 ve 8080'i dinleyen süreçler. Çıktı boş olmalıdır. `crc-host`'ta OpenShift Local çalışıyorsa 80/443'ü tutabilir; `crc stop` ile durdurun (LAB-18-04 Adım 0).

`Listen` satırını 8080 yapın ve SELinux port türünü kontrol edin:

```bash
[ -e /etc/httpd/conf/httpd.conf.orig ] || sudo cp -a /etc/httpd/conf/httpd.conf /etc/httpd/conf/httpd.conf.orig
sudo sed -i 's/^Listen 80$/Listen 8080/' /etc/httpd/conf/httpd.conf
grep -n '^Listen' /etc/httpd/conf/httpd.conf
sudo semanage port -l | grep -w 8080
```

**Açıklama:**

- `sed -i 's/^Listen 80$/Listen 8080/'`: Yalnızca tam olarak `Listen 80` olan satırı değiştirir.
- `semanage port -l`: SELinux'un hangi portu hangi türle (type) etiketlediğini listeler. Bir servis (ör. `httpd_t` alanında çalışan Apache) yalnızca politikanın izin verdiği port türlerini dinleyebilir. RHEL politikasında 8080 `http_cache_port_t` türündedir ve Apache'nin bu türü dinlemesine izin verilir. Kurs dosyasının (`httpd-ocp.conf`) başlığındaki not, RHEL 10.3'te httpd'nin 8080'i politika değişikliği olmadan dinlediğini kaydeder. Başka bir port seçerseniz (ör. 8090) durum farklıdır: "Sık Karşılaşılan Hatalar" tablosuna bakın.

**Örnek çıktı (doğrulanmadı):**

```text
42:Listen 8080
http_cache_port_t              tcp      8080, 8118, 8123, 10001-10010
```

Dizin ve yapılandırmayı yerleştirip servisi başlatın:

```bash
sudo mkdir -p /var/www/html/ocp
sudo cp "$F/lab-18-03/httpd-ocp.conf" /etc/httpd/conf.d/ocp.conf
sudo restorecon -Rv /etc/httpd/conf.d/ocp.conf /var/www/html/ocp
sudo apachectl configtest
sudo systemctl enable --now httpd
sudo ss -ltnp 'sport = :8080'
```

**Açıklama:**

- `/etc/httpd/conf.d/`: Apache bu dizindeki her `*.conf` dosyasını ana yapılandırmadan sonra okur; paketin dosyalarına dokunmadan ayar eklemenin yoludur.
- `restorecon -Rv`: Dizini ve içeriğini (`-R`) varsayılan bağlama getirir. `/var/www/html` altı `httpd_sys_content_t` olmalıdır; Apache yalnızca bu türdeki dosyaları okuyabilir.
- `apachectl configtest`: Sözdizimi denetimi; `Syntax OK` yazmalıdır.
- `enable --now`: Açılışta başlat ve şimdi başlat.

Bir test dosyası koyup indirin:

```bash
echo "m18 helper http ok" | sudo tee /var/www/html/ocp/hello.txt
curl -s http://192.168.100.10:8080/ocp/hello.txt
curl -sI http://192.168.100.10:8080/ocp/hello.txt | head -n 1
curl -s http://192.168.100.10:8080/ocp/ | grep -o 'hello.txt' | head -n 1
```

**Açıklama:**

- `sudo tee DOSYA`: `echo` çıktısını `root` yetkisiyle dosyaya yazar. `sudo echo … > dosya` çalışmaz, çünkü yönlendirmeyi (`>`) `sudo` değil sizin kabuğunuz yapar.
- `curl -s`: Sessiz kipte indirir. `-I` yalnızca başlıkları (HEAD isteği) alır; ilk satır durum kodudur.
- Son komut dizin listesinde dosyanın göründüğünü kontrol eder (`Options +Indexes`).

**Örnek çıktı:**

```text
m18 helper http ok
HTTP/1.1 200 OK
hello.txt
```

### Adım 3 — SELinux bağlamı deneyi: `mv` ile gelen 403

Bu adımda gerçek hayatta en sık görülen SELinux hatalarından birini bilerek üretirsiniz. Ev dizininde bir dosya oluşturup `cp` yerine `mv` ile taşıyacaksınız.

```bash
echo "context test" > ~/ctx-test.txt
ls -Z ~/ctx-test.txt
sudo mv ~/ctx-test.txt /var/www/html/ocp/
ls -lZ /var/www/html/ocp/
curl -sI http://192.168.100.10:8080/ocp/ctx-test.txt | head -n 1
```

**Açıklama:**

- `ls -Z`: Dosyanın SELinux bağlamını gösterir. Ev dizinindeki dosyalar `user_home_t` türündedir.
- `mv`: Aynı dosya sistemi içinde dosyayı yeniden adlandırır. İzinleri, sahibi ve **SELinux bağlamını** korur. `cp` ise yeni bir dosya oluşturur ve hedef dizinin varsayılan bağlamını verir. Fark buradan gelir.
- `curl -sI`: Apache dosyayı okuyamaz ve `403 Forbidden` döner. Dosya izinleri (`-rw-r--r--`) okumaya izin verdiği hâlde engel SELinux'tur.

**Örnek çıktı** (VM provasında aynı deney bir `.ign` dosyasıyla yapıldı: `restorecon` öncesi `403`, sonrası `200`; aşağıdaki satırlar örnektir):

```text
unconfined_u:object_r:user_home_t:s0 /home/<kullanıcı>/ctx-test.txt
-rw-r--r--. 1 <kullanıcı> <kullanıcı> unconfined_u:object_r:user_home_t:s0 13 Dec  8 10:20 ctx-test.txt
-rw-r--r--. 1 root      root      unconfined_u:object_r:httpd_sys_content_t:s0 19 Dec  8 10:15 hello.txt
HTTP/1.1 403 Forbidden
```

Nedeni günlükte bulun:

```bash
sudo ausearch -m AVC -ts recent -c httpd
```

**Açıklama:**

- `ausearch`: Denetim günlüğünde (`/var/log/audit/audit.log`) arama yapar. `-m AVC` yalnızca SELinux erişim reddi (Access Vector Cache) kayıtlarını, `-ts recent` son 10 dakikayı, `-c httpd` yalnızca `httpd` komutunun kayıtlarını seçer.
- Kayıtta `denied { read }`, `scontext=…httpd_t` (isteyen süreç) ve `tcontext=…user_home_t` (hedef dosya) görünür. Okuması şöyle: "`httpd_t` alanındaki süreç, `user_home_t` türündeki dosyayı okumak istedi; politika izin vermedi."

**Örnek çıktı (kısaltılmış, doğrulanmadı):**

```text
type=AVC msg=audit(…): avc:  denied  { read } for  pid=… comm="httpd" name="ctx-test.txt" … scontext=system_u:system_r:httpd_t:s0 tcontext=unconfined_u:object_r:user_home_t:s0 tclass=file permissive=0
```

Düzeltin ve tekrar deneyin:

```bash
sudo restorecon -v /var/www/html/ocp/ctx-test.txt
curl -s http://192.168.100.10:8080/ocp/ctx-test.txt
sudo rm -f /var/www/html/ocp/ctx-test.txt
```

**Açıklama:**

- `restorecon -v`: Dosyanın bağlamını, bulunduğu yer için politikada tanımlı varsayılana (`httpd_sys_content_t`) getirir ve değişikliği yazar.
- Düzeltme dosyanın etiketidir; SELinux'u kapatmak (`setenforce 0`) sorunu yalnızca gizler ve helper'ı korumasız bırakır. Bu kursta hiçbir adımda SELinux kapatılmaz.

**Örnek çıktı:**

```text
Relabeled /var/www/html/ocp/ctx-test.txt from unconfined_u:object_r:user_home_t:s0 to unconfined_u:object_r:httpd_sys_content_t:s0
context test
```

> **İpucu — Sahada:** UPI'de Ignition dosyalarını (LAB-18-14) veya PXE dosyalarını (LAB-18-05) ev dizininde üretip `/var/www/html/ocp`'ye taşıdığınızda aynı hatayı görürsünüz. Alışkanlık: kopyalayın (`cp`) ve ardından `sudo restorecon -Rv /var/www/html/ocp` çalıştırın.

### Adım 4 — firewalld: node'ların helper'a ulaşması

Kurs dosyası komut listesidir; betik değildir. Önce okuyun:

```bash
grep -vE '^\s*(#|$)' "$F/lab-18-03/firewalld-services.txt"
```

**Açıklama:** Dosya varsayılan bölgenin `public` olduğunu varsayar ve komutları `--zone` olmadan verir. Siz aynı komutları Adım 0'da bulduğunuz bölgeye (`${ZONE}`) uygulayacaksınız. Helper'ın port matrisi (V2, HAProxy helper'da):

| Port | Servis | Kim kullanır | Bu labda mı? |
|---|---|---|---|
| 53/udp+tcp | `dns` | Node'lar, istemciler | Evet (LAB-18-02'nin sunucusu) |
| 123/udp | `ntp` | Node'lar | Evet |
| 8080/tcp | — | UPI/PXE açılışındaki node'lar | Evet |
| 6443/tcp | — | Node'lar, `oc` kullanıcıları | Evet (HAProxy LAB-18-04'te dinlemeye başlar) |
| 22623/tcp | — | Yalnızca node'lar (Machine Config Server) | Evet |
| 80, 443/tcp | `http`, `https` | Uygulama kullanıcıları (Ingress) | Evet |

Kuralları ekleyin:

```bash
ZONE="$(cat ~/m18-fw-zone.txt)"
sudo firewall-cmd --permanent --zone="${ZONE}" --add-service=dns
sudo firewall-cmd --permanent --zone="${ZONE}" --add-service=ntp
sudo firewall-cmd --permanent --zone="${ZONE}" --add-port=8080/tcp
sudo firewall-cmd --permanent --zone="${ZONE}" --add-port=6443/tcp
sudo firewall-cmd --permanent --zone="${ZONE}" --add-port=22623/tcp
sudo firewall-cmd --permanent --zone="${ZONE}" --add-service=http
sudo firewall-cmd --permanent --zone="${ZONE}" --add-service=https
sudo firewall-cmd --reload
sudo firewall-cmd --zone="${ZONE}" --list-all
```

**Açıklama:**

- `--permanent`: Kuralı kalıcı yapılandırmaya yazar; tek başına çalışan kurallara etki etmez.
- `--reload`: Kalıcı yapılandırmayı çalışan güvenlik duvarına yükler. İki adımlı yöntemin avantajı, kuralların yeniden başlatmadan sonra da kalmasıdır.
- `--add-service=dns`: firewalld'nin hazır servis tanımı (53/udp ve 53/tcp). `crc-host`'ta `libvirt` bölgesinde `dns` zaten açıktır; komut `ALREADY_ENABLED` uyarısı verir, sorun değildir.
- `--add-port=8080/tcp`: Hazır servis tanımı olmayan portlar doğrudan port olarak eklenir.
- `--list-all`: Sonucu gösterir.

**Örnek çıktı (`crc-host`, kısaltılmış, doğrulanmadı):**

```text
Warning: ALREADY_ENABLED: dns
success
...
libvirt (active)
  target: ACCEPT
  interfaces: virbr-ocp
  services: dhcp dhcpv6 dns http https ntp ssh tftp
  ports: 8080/tcp 6443/tcp 22623/tcp
  ...
```

> **Not — 22623 neden hassas?** Machine Config Server, node'lara Ignition yapılandırmasını verir; bu yapılandırma cluster sertifikaları içerir. Bu yüzden yalnızca makine ağından erişilebilmelidir. `crc-host`'ta `libvirt` bölgesi zaten yalnızca köprüyü (makine ağını) kapsar. `public` bölgesi kullanan bir helper'da daha sıkı yöntem dosyanın "Optional hardening" bölümündedir (Challenge 1).

> **Uyarı — Kendi kendine test güvenlik duvarını kanıtlamaz:** Helper'dan kendi adresine (`192.168.100.10`) giden trafik yerel teslim edilir ve firewalld'nin gelen trafik kurallarından geçmez. Adım 2'deki `curl` bu yüzden kural eklenmeden önce de çalışıyordu. Gerçek test başka bir makineden yapılır. `ENV-07`'de hipervizör host'undan şunu çalıştırın: `curl -s http://192.168.100.10:8080/ocp/hello.txt`. `ENV-08`'de makine ağındaki bir dizüstü bilgisayardan aynı komutu deneyin. `crc-host`'ta helper ile köprü aynı makinededir. Orada dış istemci rolünü LAB-18-05'teki PXE test VM'i (8080) ve LAB-18-07'deki SNO node'u (DNS, NTP) üstlenir.

### Adım 5 — HAProxy için SELinux boole değeri

HAProxy (LAB-18-04) 6443 ve 22623 gibi portları dinleyecek ve arka uçlara bu portlardan bağlanacak. RHEL'in SELinux politikası `haproxy_t` alanına bunu varsayılan olarak izin vermez. Resmî UPI yük dengeleyici örneği bu boole değerini açmayı söyler:

```bash
sudo setsebool -P haproxy_connect_any=1
getsebool haproxy_connect_any
```

**Açıklama:**

- `setsebool`: Bir SELinux boole değerini (politikanın hazır açma/kapama anahtarı) değiştirir. `-P` (persistent) değeri politikaya yazar; yeniden başlatmadan sonra da kalır. `-P` birkaç saniye sürebilir.
- Boole değeri, politikanın tamamını gevşetmeden yalnızca tek bir davranışa izin verir. SELinux'u `permissive` kipe almak ise bütün korumaları kaldırır.
- Boole değerlerinin açıklamasını görmek için: `sudo semanage boolean -l | grep haproxy`.
- Neden gerekli: `sudo semanage port -l | grep -wE '6443|22623'` hiçbir satır döndürmez. Bu portların özel bir türü yoktur (`unreserved_port_t`), 80, 443 ve 9000 ise `http_port_t` türündedir. Kurs dosyası (`haproxy.cfg`) başlığındaki not, RHEL 10.3'te boole değeri kapalıyken HAProxy'nin `cannot bind socket (Permission denied) for [0.0.0.0:6443]` hatasıyla açılmadığını kaydeder.

> **İpucu — Daha dar alternatif:** Boole değeri HAProxy'ye her porta bağlanma izni de verir. Daha dar bir yol, iki portu HTTP türüyle etiketlemektir: `sudo semanage port -a -t http_port_t -p tcp 6443` ve aynısı 22623 için. Resmî belge boole değerini gösterir; kurs da onu kullanır. Etiket yöntemi Challenge düzeyinde bir alternatiftir.

**Örnek çıktı:**

```text
haproxy_connect_any --> on
```

### Adım 6 — Betikle doğrulama

```bash
cd ~/openshift/scripts/m18
sudo ./verify-ntp.sh --local --zone "$(cat ~/m18-fw-zone.txt)"
echo "exit code: $?"
```

**Açıklama:**

- `verify-ntp.sh --local`: Önce `chronyd -Q` ile `NTP_SERVER`'a (`192.168.100.10`) sorgu gönderip saat farkını ölçer. `-Q` saati değiştirmez, yalnızca ölçer. Ardından bu host'ta `chronyd`'nin çalıştığını, eşzamanlı olduğunu, `allow` satırını ve (`sudo` ile) güvenlik duvarını kontrol eder. Fark 1 saniyeyi aşarsa WARN, 5 saniyeyi aşarsa FAIL verir.
- `--zone`: Güvenlik duvarı kontrolünün hangi bölgede yapılacağı. Vermezseniz betik bölgeyi kendisi bulur: önce makine ağı bir bölgeye kaynak (source) olarak bağlı mı diye bakar, sonra `192.168.100.10`'u taşıyan arayüzün bölgesine, en son varsayılan bölgeye. firewalld de bölgeyi aynı sırayla seçer. Burada Adım 0'da bulduğunuz bölgeyi açıkça veriyoruz.
- `echo "exit code: $?"`: Betiğin çıkış kodu: `0` hata yok, `1` en az bir kontrol başarısız.

**Beklenen:** FAIL yok, çıkış kodu `0`.

> **Not — Hedefi `ACCEPT` olan bölgeler:** Betik bölgenin hedefine de bakar. Hedefi `ACCEPT` olan ve reddetme kuralı içermeyen bir bölge (ör. `trusted`) için `firewalld zone trusted accepts all traffic (target ACCEPT), NTP included` yazar. `libvirt` bölgesinin hedefi de `ACCEPT`'tir, ama en düşük öncelikli `reject` kuralı listede olmayan servislerin host'a gelen trafiğini reddeder (Adım 0); betik bu bölgeyi "her şeyi kabul eder" saymaz ve `ntp` servisini arar. Kuralı kendiniz de görün: `sudo firewall-cmd --zone=libvirt --list-services` çıktısında `ntp` olmalı. Asıl kanıt, LAB-18-07'de SNO node'unun bu sunucudan saat almasıdır.

**Gerçek çıktı · VM provası 2026-12-08 (RHEL 10.3)** (prova makinesinde makine ağı `public` bölgesindeydi, varsayılan bölge `trusted`'dı; son satırlar):

```text
PASS  /etc/chrony.conf has an 'allow' line: allow 192.168.100.0/24
PASS  firewalld zone public opens ntp (123/udp)
verify-ntp: 5 passed, 0 warnings, 0 failed
```

Provada betiğin eski sürümü yalnızca varsayılan bölgeye bakıyordu ve bu düzende yanlış bir FAIL veriyordu; betik bölge farkında olacak şekilde düzeltildi. Kendi çıktınızda bölge adının makine ağı arayüzünün bölgesi olduğunu kontrol edin.

Yanlış bölge verirseniz betik düzeltme komutunu da yazar, ör. `FAIL  firewalld zone work: ntp (123/udp) not open (sudo firewall-cmd --permanent --zone=work --add-service=ntp; sudo firewall-cmd --reload)`. Sorgu kısmı provada normal kullanıcıyla `PASS  offset to 192.168.100.10: -0.000014 s` verdi; güvenlik duvarı denetimi `sudo` ister.

**Örnek çıktı (`crc-host`, `libvirt` bölgesi, kısaltılmış, doğrulanmadı):**

```text
== NTP server 192.168.100.10 ==
PASS  offset to 192.168.100.10: 0.000012 s
== chronyd on this host ==
PASS  chronyd.service is active
PASS  synchronised (stratum 3)
INFO  sources:
...
PASS  /etc/chrony.conf has an 'allow' line: allow 192.168.100.0/24
PASS  firewalld zone libvirt opens ntp (123/udp)

verify-ntp: 5 passed, 0 warnings, 0 failed
exit code: 0
```

HTTP tarafını `preflight-baremetal.sh`'nin "6. HTTP file server" bölümü de kontrol eder; tam ön kontrol LAB-18-06'dadır.

## Sonuç Doğrulaması

- [ ] `chronyc sources` çıktısında `^*` ile işaretli bir kaynak var; `chronyc tracking` → `Leap status : Normal`.
- [ ] `sudo ss -lunp 'sport = :123'` → `chronyd`.
- [ ] `curl -s http://192.168.100.10:8080/ocp/hello.txt` → `m18 helper http ok`; `systemctl is-enabled httpd` → `enabled`.
- [ ] `sudo firewall-cmd --zone="$(cat ~/m18-fw-zone.txt)" --list-all` → `dns ntp http https` servisleri ve `8080/tcp 6443/tcp 22623/tcp` portları.
- [ ] `getsebool haproxy_connect_any` → `on`.
- [ ] `getenforce` → `Enforcing`.
- [ ] (`ENV-07`/`ENV-08`) Başka bir makineden `curl` ile `hello.txt` indirildi.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `chronyc sources` yalnızca `^?` | Üst kaynağa ulaşılamıyor veya adı çözülemiyor | `getent hosts <kaynak>`; `crc-host`'ta `.internal` uyarısı (Adım 1); `ENV-08`'de saha NTP'sine UDP 123 açık mı? |
| `ss` 123'te `chronyd` göstermiyor | `allow` satırı yok veya `chronyd` yeniden başlatılmadı | `grep ^allow /etc/chrony.conf`; `sudo systemctl restart chronyd` |
| `httpd` açılmıyor: `Address already in use` | 8080'i (veya `Listen 80` kaldıysa 80'i) başka bir süreç tutuyor | `sudo ss -ltnp 'sport = :8080'`; `grep -n ^Listen /etc/httpd/conf/httpd.conf` |
| `httpd` açılmıyor: `(13)Permission denied: AH00072: make_sock: could not bind to address` | Seçilen portun HTTP türü yok (8080 dışında bir port, ör. 8090) | `sudo ausearch -m AVC -ts recent -c httpd` → `denied { name_bind }`. Portu etiketleyin: `sudo semanage port -a -t http_port_t -p tcp <PORT>`. Portun zaten bir türü varsa `semanage` "already defined, modifying instead" yazar ve türü değiştirir. Geri alma: `sudo semanage port -d -t http_port_t -p tcp <PORT>`. SELinux'u kapatmayın |
| `curl` → `403 Forbidden` | Dosyanın bağlamı yanlış (`mv` ile taşındı) veya istemci `Require ip` dışında | `ls -Z`; `sudo restorecon -Rv /var/www/html/ocp`; istemci adresi makine ağında mı? |
| `curl` → `404 Not Found` | Dosya yanlış dizinde veya URL'de `/ocp/` eksik | `ls /var/www/html/ocp/` |
| `curl: (7) Failed to connect` (başka makineden) | Kural yanlış bölgede veya `--reload` unutuldu | `firewall-cmd --get-active-zones`; doğru bölgede `--list-all`; `--reload` |
| `apachectl configtest` → `Invalid command 'Require'` | Erişim modülü yüklenmemiş (varsayılan RHEL yapılandırması değişmiş) | `httpd -M \| grep authz_core`; özgün `httpd.conf`'u geri yükleyin |
| `setsebool -P` uzun sürüyor | Politika yeniden derleniyor | Bekleyin (birkaç saniye ile bir dakika arası) |

## Temizlik

Bu servisler sonraki lablarda (LAB-18-04..07, 13, 14) kullanılır; modülün helper bölümü bitene kadar **kaldırmayın**. Bu labın kendi geçici kaynağı yalnızca test dosyasıdır:

```bash
sudo rm -f /var/www/html/ocp/hello.txt
```

Tam geri alma (modül sonunda veya yeniden başlamak için):

```bash
ZONE="$(cat ~/m18-fw-zone.txt)"
for p in 8080/tcp 6443/tcp 22623/tcp; do sudo firewall-cmd --permanent --zone="${ZONE}" --remove-port="${p}"; done
for s in ntp http https; do sudo firewall-cmd --permanent --zone="${ZONE}" --remove-service="${s}"; done
sudo firewall-cmd --reload
sudo systemctl disable --now httpd
sudo rm -f /etc/httpd/conf.d/ocp.conf
sudo cp -a /etc/httpd/conf/httpd.conf.orig /etc/httpd/conf/httpd.conf
sudo rm -rf /var/www/html/ocp
sudo cp -a /etc/chrony.conf.orig /etc/chrony.conf
sudo systemctl restart chronyd
cat ~/m18-sebool-before.txt
```

**Açıklama:**

- Döngüler eklediğiniz port ve servisleri kaldırır. `dns` servisini burada kaldırmayın: `crc-host`'ta `libvirt` bölgesinde varsayılan olarak açıktır ve ENV-04 de kullanır. `ENV-07`/`ENV-08`'de DNS sunucusunu da kaldırdıysanız (LAB-18-02 temizliği) `--remove-service=dns` ekleyin. Başlangıç durumu `~/m18-fw-before.txt` dosyasındadır; karşılaştırın.
- `crc-host`'ta ENV-04 SNO ortamını kullanmaya devam ediyorsanız `ntp` servisini ve `chrony.conf`'u geri almayın; ENV-04 Faz J bunları kendi temizliğinde yapar.
- Son satır boole değerinin başlangıç hâlini gösterir. `off` ise ve HAProxy'yi de kaldırdıysanız (LAB-18-04 temizliği): `sudo setsebool -P haproxy_connect_any=0`.

**Temizliği doğrulama:**

```bash
systemctl is-active httpd
sudo firewall-cmd --zone="$(cat ~/m18-fw-zone.txt)" --list-all
ls -d /var/www/html/ocp 2>/dev/null || echo "ocp dir removed"
```

Beklenen: `inactive`; bölge `~/m18-fw-before.txt`'teki hâline dönmüş; `ocp dir removed`. Son olarak `rm -f ~/m18-fw-zone.txt ~/m18-fw-before.txt ~/m18-sebool-before.txt`.

## Challenge

1. **22623'ü daralt (`public` bölgesi kullanan helper):** `firewalld-services.txt` dosyasındaki "Optional hardening" bölümünü uygulayın: 22623 port satırını kaldırıp yerine yalnızca `192.168.100.0/24` kaynağından gelen bağlantıyı kabul eden bir zengin kural (rich rule) ekleyin. Makine ağındaki bir istemciden ve makine ağı dışından 22623'e bağlanmayı deneyin. Sonra yazılı olarak yanıtlayın: Aynı işi makine ağını `internal` bölgesine **kaynak (source)** olarak ekleyerek yapsaydınız, node'lardan gelen DNS ve NTP sorguları hangi bölgenin kurallarıyla değerlendirilirdi ve ne olurdu? (`crc-host`'ta bu challenge `libvirt` bölgesi zaten köprüyle sınırlı olduğu için yalnızca yazılı yanıt olarak yapılır.)
2. **Dosyaları başka bir dizinden yayınlama:** Kurulum dosyalarını `/srv/ocp` altında tutmak istiyorsunuz. `/etc/httpd/conf.d/ocp-srv.conf` ile `/ocp-srv/` adresini bu dizine bağlayın (`Alias` ve `<Directory>`), bir test dosyası koyun. `403` alacaksınız. Nedenini `ausearch` ile bulun ve kalıcı çözümü uygulayın. Çözüm `restorecon`'un tek başına yetmediği bir durumdur; ipucu: `semanage fcontext`. Bitince geri alın.
3. **`local stratum 10` ne işe yarar?** Üst kaynak erişilemez olsaydı (`chronyc offline`) `chronyc tracking` ve `chronyd -Q 'server 192.168.100.10 iburst'` ne gösterirdi? Deneyin, sonra `chronyc online` ile geri alın. `local` satırı olmasaydı node'lar ne yaşardı?

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** En çok zaman Adım 3 (SELinux deneyi) ve Adım 4'teki bölge kavramına gider. Adım 1'de `crc-host`'ta `.internal` DNSSEC sorunu çıkarsa (LAB-18-02 Adım 7 uyarısı) 5 dk ekleyin.
- **Canlı demo:** Adım 3'ü yansıtın. `ls -Z` ile iki dosyanın bağlamını yan yana gösterin, `403`'ü alın, `ausearch` çıktısında `scontext` ve `tcontext`'i sınıfla birlikte okuyun, `restorecon` ile düzeltin. Ardından "Adım 2'deki `curl` neden güvenlik duvarı kuralı yokken de çalıştı?" sorusunu sorun (yerel teslim).
- **Vurgulanacak noktalar:** (1) `mv` bağlamı korur, `cp` hedefin bağlamını verir. (2) Kural doğru **bölgeye** eklenmezse hiç eklenmemiş gibidir. (3) Boole değeri dar bir izin verir; `permissive` her şeyi açar. (4) `allow` satırı olmadan `chronyd` sunucu değildir.
- **Sınıfa sorular:** "Node'lar saati neden helper'dan alsın, doğrudan internetten değil?" (bağlantısız saha, tek kaynak, tutarlılık) · "22623 dışarı açık olsa ne sızardı?" · "httpd neden 80'de değil?"
- **Takılma noktaları:** `ZONE` değişkeninin yeni terminalde kaybolması (dosyadan okuyun); `sudo echo … >` yazımı; `crc-host`'ta betiğin güvenlik duvarı PASS'ini kanıt sanmak (`libvirt` bölgesinin hedefi `ACCEPT`); OpenShift Local'ın 80/443'ü tutması (LAB-18-04'e taşınır).
- **Paylaşımlı sınıf:** Her öğrencinin kendi helper'ı vardır; ortak bir helper'da bu lab yapılmaz (servis portları tektir).

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | `crc-host`, RHEL 10.3, SELinux Enforcing; makine ağı yerine veth + ağ ad alanı düzeni (`public` bölgesinde; `libvirt` köprüsü değil) |
| Ürün sürümleri | RHEL 10.3; `chrony 4.8`, `httpd 2.4.63` |
| Kanıt | Prova çıktıları lab metnine "Gerçek çıktı" etiketiyle işlendi; temizlenmiş kanıt dosyası (`evidence/LAB-18-03/`) henüz yok |
| Statik kontrol | Port matrisi ve `haproxy_connect_any` gereği `openshift-docs` (`installation-network-user-infra.adoc`, `installation-load-balancing-user-infra-example.adoc`, iki dal) ile karşılaştırıldı; `libvirt` bölgesinin içeriği libvirt kaynak deposundaki `libvirt.zone` ile karşılaştırıldı; betik seçenekleri `--help` çıktısından alındı. Komutlar çalıştırılmadı. |
| Açık engeller | VM provası (2026-12-08): chrony stratum 3; `verify-ntp.sh` sorgu ve `--local` PASS, node ad alanından PASS; httpd 8080'de `/` `403`, `/ocp/` `200`, `.ign` `application/json`; `Require ip` dışından `403`; `mv` sonrası `403`, `restorecon` sonrası `200`; 8099 için `AH00072` ve `name_bind` AVC'si; zengin kuralla 22623 daraltması. Gözlenmedi: `crc-host`'ta `virbr-ocp`'nin `libvirt` bölgesindeki davranışı (prova `public` bölgesinde yapıldı); `metadata.google.internal` adının helper BIND'i üzerinden DNSSEC ile çözülmesi |

## Kaynaklar

- Port matrisi ve NTP gereksinimi: `openshift-docs` → `modules/installation-network-user-infra.adoc` — `enterprise-4.22`, `enterprise-5.0`, 2026-12-08
- HAProxy ve `setsebool -P haproxy_connect_any=1`: `modules/installation-load-balancing-user-infra-example.adoc` — 2026-12-08
- Node'lara NTP sunucusu verme (`additionalNTPSources`): `modules/agent-configuration-parameters.adoc` — 2026-12-08
- libvirt firewalld bölgesi: libvirt kaynak deposu, `src/network/libvirt.zone` — https://github.com/libvirt/libvirt/blob/master/src/network/libvirt.zone — 2026-12-08
- Kursun örnek dosyaları: `labs/files/lab-18-03/` (`chrony.conf`, `httpd-ocp.conf`, `firewalld-services.txt`); betik: `scripts/m18/verify-ntp.sh`
- `crc-host` ağı ve NTP: [`environments/ENV-04-local-sno/gcp-vm.md`](../../../environments/ENV-04-local-sno/gcp-vm.md) Faz D, E.2
