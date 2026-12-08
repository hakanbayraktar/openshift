# LAB-18-02 — Helper: DNS (BIND; `dnsmasq` Alternatifi)

Bu labda RHEL 10 helper üzerinde BIND (`named`) ile `lab.example.com` alanının yetkili DNS sunucusunu kurarsınız: `api`, `api-int`, `*.apps` uç noktaları, her node için A ve PTR kayıtları ve dış adlar için özyineleme. Kayıtları `dig` ile tek tek, sonra `verify-dns.sh` betiğiyle toplu doğrularsınız; son olarak helper'ın kendi sorgularını da bu sunucuya yönlendirirsiniz. Aynı işi tek dosyayla yapan `dnsmasq` alternatifi ayrıca gösterilir. Pull secret gerekmez.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 |
| **Süre** | ~60 dk |
| **Uyumlu ortamlar** | RHEL 10 helper: `crc-host` (`ENV-01 (GCP VM)`, kursun prova ortamı), `ENV-07 (tek host)` helper VM'i, `ENV-08` helper makinesi |
| **Gerekli yetki** | Helper'da `sudo` yetkili normal kullanıcı. Cluster yetkisi gerekmez |
| **Öğrenci başına ortam** | Kendi helper makinesi (kendi `crc-host` VM'i). Paylaşımlı bir makinede yapılmaz: 53. port tek bir sunucuya aittir |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## Amaç

Bu lab sonunda:

- Bir BIND yapılandırmasını ve iki bölge dosyasını (ileri ve ters) **okuyabilecek**, kayıtların cluster'daki karşılığını **açıklayabileceksiniz**.
- `named`'i SELinux enforcing açıkken doğru izin ve bağlamlarla **kurabilecek**, sözdizimini `named-checkconf` / `named-checkzone` ile **denetleyebileceksiniz**.
- `dig` ile A, joker, PTR ve özyineleme sorgularını **yapabilecek**, `verify-dns.sh` ile planla **karşılaştırabileceksiniz**.
- Bir bölgeye kayıt **ekleyebilecek** (seri numarası + `rndc reload`) ve helper'ın kendi çözücüsünü **yapılandırabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Adım 0 (ortam) ~10 dk · Adım 1–2 ~10 dk · Adım 3–5 ~15 dk · Adım 6–7 ~10 dk · Adım 8 ~5 dk · Doğrulama ~5 dk · Temizlik ~5 dk · Challenge (isteğe bağlı) ~15 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] LAB-18-01 tamamlandı (plan ve `cluster.env`). `cluster.env` yoksa betikler örnek planı (`cluster.env.example`) kullanır; bu lab örnek planla yazılmıştır.
- [ ] Ders notunun 3.1 ve 5.2 bölümleri.
- [ ] RHEL 10 helper, abonelik kayıtlı (`dnf` paket indirebiliyor), `sudo` yetkiniz var.
- [ ] Repo helper'da: `~/openshift` (LAB-18-01 Adım 3 veya ENV-08 Faz D.4).
- [ ] Ön kontrol:

```bash
cat /etc/os-release | head -n 2
getenforce
sudo -v && echo "sudo ok"
ls ~/openshift/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-02/
```

**Açıklama:**

- `/etc/os-release`: İşletim sisteminin adı ve sürümü; RHEL 10 olmalı.
- `getenforce`: SELinux kipi; `Enforcing` olmalı ve öyle kalacak.
- `sudo -v`: Parolanızı sorup `sudo` yetkinizi doğrular; komut çalıştırmaz.
- `ls …/lab-18-02/`: Dört örnek dosya görünmelidir.

**Örnek çıktı:**

```text
NAME="Red Hat Enterprise Linux"
VERSION="10.3 (Coughlan)"
Enforcing
sudo ok
dnsmasq-dns.conf  forward.zone  named.conf  reverse.zone
```

## Uyumlu Ortamlar

| Ortam | Durum | Helper adresi `192.168.100.10` nerede | Üst çözücü (`forwarders`) | Bilinen kısıtlar |
|---|---|---|---|---|
| `crc-host` (`ENV-01 (GCP VM)`) | DOCUMENTED | libvirt `ocp-lab` köprüsünde ikinci adres ([ENV-04 Faz D](../../../environments/ENV-04-local-sno/gcp-vm.md#faz-d--libvirt-ağı)) | VM'in kendi çözücüsü (Google Cloud meta veri sunucusu, genellikle `169.254.169.254`) | libvirt DNS bu ağda kapalı; OpenShift Local 53. portu kullanmıyor olmalı (Adım 0) |
| `ENV-07 (tek host)` helper VM'i | DOCUMENTED | Helper VM'inin kendi arayüzü | libvirt DNS `192.168.100.1` (dosya değişmeden) | Yok |
| `ENV-08` helper makinesi | DOCUMENTED | Helper'ın kendi arayüzü (ENV-08 Faz D.1) | Sahanın DNS sunucusu | Kurumsal DNS varsa kayıtlar orada da olabilir (ENV-08 Faz B.4) |
| Developer Sandbox / OpenShift Local | Uygulanmaz | — | — | Helper bir RHEL makinesidir; cluster değil |

## Senaryo

LAB-18-01'deki Ege Tekstil planında kurum DNS'i yok; helper `lab.example.com` alanının yetkili sunucusu olacak. Node'lar kurulumun ilk saniyesinden itibaren `api-int` adını çözmek, kendi adlarını ters DNS'ten öğrenmek ve `quay.io`'yu bulmak zorunda. Siz bu sunucuyu kuracak ve kurulumdan önce her kaydı kanıtlayacaksınız.

```mermaid
flowchart LR
    N["Node'lar / istemciler"] -- "53 udp/tcp" --> B["named @ 192.168.100.10"]
    B -- "lab.example.com<br/>(yetkili)" --> Z1["/var/named/lab.example.com.zone"]
    B -- "100.168.192.in-addr.arpa<br/>(yetkili)" --> Z2["/var/named/100.168.192.in-addr.arpa.zone"]
    B -- "diğer adlar<br/>(forward only)" --> U["Üst çözücü"]
```

Oluşturulacaklar: `bind` ve `bind-utils` paketleri; `/etc/named.conf` (özgünü `/etc/named.conf.orig`); iki bölge dosyası; çalışan ve açılışta başlayan `named` servisi; helper'ın çözücü ayarı. Güvenlik duvarı izinleri LAB-18-03'te açılır.

## Adımlar

### Adım 0 — Helper adresi ve 53. port

DNS sunucusu `192.168.100.10` adresini dinleyecek; bu adres helper'da var olmalı.

**`crc-host` kullanıyorsanız:** [ENV-04 (GCP VM) Faz D](../../../environments/ENV-04-local-sno/gcp-vm.md#faz-d--libvirt-ağı)'yi uygulayın: `ocp-lab` adlı libvirt ağı, köprüye `192.168.100.1` (ağ geçidi) ve `192.168.100.10` (helper) adreslerini verir; libvirt'in kendi DNS'i bu ağda kapalıdır. Aynı ağ LAB-18-05 ve LAB-18-07'de de kullanılır. OpenShift Local'ı durdurun (`crc stop`); bu lab için gerekmez ve kaynakları serbest bırakır.

**`ENV-07` / `ENV-08` helper'ındaysanız:** Adres helper'ın kendi arayüzündedir (ENV-07 Faz C, ENV-08 Faz D.1).

Kontrol edin:

```bash
ip -4 -br addr | grep -w '192.168.100.10' || echo "helper address missing"
sudo ss -lunp 'sport = :53'
sudo ss -ltnp 'sport = :53'
```

**Açıklama:**

- `ip -4 -br addr`: IPv4 adreslerini arayüz başına tek satırda (`-br`, brief) listeler. `grep -w` tam kelime eşleşmesi arar; `192.168.100.100` gibi bir adresi yanlışlıkla eşlemez.
- `ss -lunp 'sport = :53'`: UDP 53'ü dinleyen (`-l`) süreçleri sayısal (`-n`) ve süreç adıyla (`-p`) gösterir; ikinci komut aynısını TCP (`-t`) için yapar. Filtre ifadesi `sport = :53` yalnızca kaynak portu 53 olan soketleri seçer.

**Beklenen:** İlk komut `192.168.100.10` içeren bir satır yazar (`crc-host`'ta arayüz adı `virbr-ocp`). `ss` komutları boş çıktı verir (yalnızca başlık satırı). 53. portu başka bir süreç (`dnsmasq`, `systemd-resolved`) tutuyorsa önce onu durdurun; LAB-18-07'de ENV-04 Faz E.1'deki `dnsmasq`'ı kurduysanız ya onu ya BIND'i kullanırsınız, ikisini birden değil.

**Örnek çıktı (`crc-host`):**

```text
virbr-ocp        UP             192.168.100.1/24 192.168.100.10/24
State  Recv-Q Send-Q Local Address:Port Peer Address:PortProcess
State  Recv-Q Send-Q Local Address:Port Peer Address:PortProcess
```

### Adım 1 — Örnek dosyaları okuyun

```bash
F=~/openshift/modules/M18-cluster-installation-bare-metal/labs/files
grep -vE '^\s*(//|$)' "$F/lab-18-02/named.conf" | sed -n '1,40p'
grep -vE '^\s*(;|$)' "$F/lab-18-02/forward.zone"
grep -vE '^\s*(;|$)' "$F/lab-18-02/reverse.zone"
```

**Açıklama:**

- `F=…`: Örnek dosyaların dizini; yeni bir terminal açarsanız bu satırı yeniden çalıştırın.
- `grep -vE '^\s*(//|$)'`: Yorum (`//`) ve boş satırları gizler; BIND yapılandırmasında yorum `//`, bölge dosyasında `;` ile başlar. Yorumları atlamak yalnızca okumayı kolaylaştırır; dosyaların başlığındaki açıklamaları ayrıca okuyun.

Okurken şu soruları yanıtlayın (`named.conf`):

| Satır | Anlamı |
|---|---|
| `listen-on port 53 { 127.0.0.1; 192.168.100.10; };` | Yalnızca loopback ve helper adresini dinler |
| `allow-query { localhost; 192.168.100.0/24; };` | Yalnızca helper ve makine ağı sorgulayabilir; açık çözücü değildir |
| `recursion yes;` + `allow-recursion …` | Node'lar `quay.io` gibi dış adları da bu sunucuya sorar; yalnızca makine ağına |
| `forwarders { 192.168.100.1; }; forward only;` | Dış adları yalnızca bu üst çözücüye sorar, kökten (root) kendisi çözmeye çalışmaz |
| `zone "lab.example.com" IN { type primary; file "lab.example.com.zone"; }` | Bu alanın yetkili (birincil) sunucusu; kayıtlar `/var/named/lab.example.com.zone` dosyasında |
| `zone "100.168.192.in-addr.arpa"` | `192.168.100.0/24` için ters bölge |

Bölge dosyalarında (`forward.zone`, `reverse.zone`):

| Satır | Anlamı |
|---|---|
| `$TTL 1H` | Kayıtların önbellekte tutulma süresi |
| `@ IN SOA ns1.lab.example.com. hostmaster.lab.example.com. ( 2026120801 …` | Bölgenin yetki kaydı; ilk sayı **seri numarası** |
| `IN NS ns1.lab.example.com.` | Bölgenin ad sunucusu |
| `api.ocp IN A 192.168.100.10` | Göreli ad: `@` = `lab.example.com.` eklenir → `api.ocp.lab.example.com` |
| `*.apps.ocp IN A …` | Joker kayıt |
| `11 IN PTR master0.ocp.lab.example.com.` | `11.100.168.192.in-addr.arpa` → node adı. Sondaki nokta, adın tam (FQDN) olduğunu söyler |

> **Uyarı — Sondaki nokta:** Bölge dosyasında `master0.ocp.lab.example.com.` (noktalı) tam addır. Noktayı unutursanız BIND bölge adını ekler ve kayıt `master0.ocp.lab.example.com.100.168.192.in-addr.arpa` gibi anlamsız bir ada döner. Bu, en sık yapılan bölge dosyası hatasıdır.

### Adım 2 — Paketleri kurun

```bash
sudo dnf -y install bind bind-utils
rpm -q bind bind-utils
named -v
```

**Açıklama:**

- `bind`: DNS sunucusu (`named` programı ve `named.service` birimi). `bind-utils`: `dig`, `host`, `nslookup` gibi istemci araçları.
- `rpm -q`: Paketin kurulu sürümünü yazar.
- `named -v`: BIND sürümünü yazar.

**Örnek çıktı** (VM provasında, RHEL 10.3'te `bind 9.18.33` kuruldu; tam paket adları kaydedilmedi):

```text
bind-9.18.x-x.el10.x86_64
bind-utils-9.18.x-x.el10.x86_64
BIND 9.18.x (Extended Support Version) <id:…>
```

Kurs dosyasının (`named.conf`) başlığı, dosyanın RHEL 10.3'teki `bind-9.18.33` varsayılanıyla karşılaştırıldığını kaydeder; kendi sürümünüzü not edin.

### Adım 3 — Yapılandırmayı yerleştirin ve üst çözücüyü ortama uydurun

Önce özgün dosyanın yedeğini alın ve paketin getirdiği varsayılanla kursun dosyasını karşılaştırın:

```bash
sudo cp -a /etc/named.conf /etc/named.conf.orig
diff <(grep -vE '^\s*(//|$)' /etc/named.conf.orig) <(grep -vE '^\s*(//|$)' "$F/lab-18-02/named.conf")
```

**Açıklama:**

- `cp -a`: İzinleri, sahipliği ve SELinux bağlamını koruyarak kopyalar; temizlikte bu yedeği geri yükleyeceksiniz.
- `diff <(…) <(…)`: Süreç ikamesiyle, yorumları atılmış iki dosyayı karşılaştırır. Kursun dosyası RHEL'in varsayılan `named.conf`'unu temel alır; farklar `listen-on`, `allow-query`, `allow-recursion`, `forwarders`/`forward only` ve iki bölge olmalıdır. Başka farklar (ör. RHEL 10'da eklenmiş yeni bir `include` satırı) görürseniz not edin; dosya başlığındaki "verify" notu bunun içindir.

Üst çözücüyü belirleyin. `crc-host`'ta libvirt DNS'i kapalı olduğu için örnek dosyadaki `192.168.100.1` yanıt vermez; VM'in kendi çözücüsünü yazmanız gerekir. Bu değeri **Adım 7'den önce** okuyun (Adım 7 çözücüyü değiştirir):

```bash
UPSTREAM="$(awk '/^nameserver/ {print $2; exit}' /etc/resolv.conf)"
echo "upstream resolver: ${UPSTREAM}"
echo "${UPSTREAM}" > ~/m18-upstream-dns.txt
```

**Açıklama:**

- `awk '/^nameserver/ {print $2; exit}'`: `/etc/resolv.conf` içindeki ilk `nameserver` satırının ikinci alanını (IP) yazar ve durur.
- Değeri bir dosyaya da yazarız; yeni bir terminalde `UPSTREAM="$(cat ~/m18-upstream-dns.txt)"` ile geri alırsınız. Bu dosya sır değildir.

Dosyaları yerleştirin:

```bash
sudo cp "$F/lab-18-02/named.conf" /etc/named.conf
sudo cp "$F/lab-18-02/forward.zone" /var/named/lab.example.com.zone
sudo cp "$F/lab-18-02/reverse.zone" /var/named/100.168.192.in-addr.arpa.zone
```

Ortama göre `forwarders` satırı:

| Ortam | Ne yapılır |
|---|---|
| `crc-host` | Aşağıdaki `sed` komutunu çalıştırın (`UPSTREAM` → meta veri sunucusu) |
| `ENV-07 (tek host)` | Hiçbir şey; `192.168.100.1` libvirt DNS'idir |
| `ENV-08` | `UPSTREAM` değişkenine sahanızın DNS sunucusunu yazıp aynı `sed`'i çalıştırın |

```bash
sudo sed -i "s/forwarders { 192\.168\.100\.1; };/forwarders { ${UPSTREAM}; };/" /etc/named.conf
grep -n 'forwarders' /etc/named.conf
```

**Açıklama:** `sed -i "s/eski/yeni/"` dosyada yerinde değiştirme yapar; noktalar `\.` ile kaçırılır, çünkü düzenli ifadede `.` "herhangi bir karakter" demektir. `grep -n` sonucu gösterir.

**Örnek çıktı (`crc-host`):**

```text
upstream resolver: 169.254.169.254
46:    forwarders { 169.254.169.254; };
```

### Adım 4 — İzinler, SELinux bağlamları ve sözdizimi denetimi

```bash
sudo chown root:named /etc/named.conf /var/named/lab.example.com.zone /var/named/100.168.192.in-addr.arpa.zone
sudo chmod 0640 /etc/named.conf /var/named/lab.example.com.zone /var/named/100.168.192.in-addr.arpa.zone
sudo restorecon -v /etc/named.conf /var/named/lab.example.com.zone /var/named/100.168.192.in-addr.arpa.zone
sudo ls -lZ /etc/named.conf /var/named/lab.example.com.zone /var/named/100.168.192.in-addr.arpa.zone
sudo named-checkconf /etc/named.conf && echo "named.conf OK"
sudo named-checkzone lab.example.com /var/named/lab.example.com.zone
sudo named-checkzone 100.168.192.in-addr.arpa /var/named/100.168.192.in-addr.arpa.zone
```

**Açıklama:**

- `chown root:named` + `chmod 0640`: Dosyanın sahibi `root`, grubu `named`; `named` kullanıcısı okuyabilir, başkaları okuyamaz. Bölge dosyalarını kopyaladığınız için sahipleri sizin kullanıcınız olabilirdi; `named` onları okuyamazsa servis açılmaz.
- `restorecon -v`: SELinux bağlamını politikadaki varsayılana getirir ve değişikliği yazar (`-v`). `/var/named` altındaki dosyalar `named_zone_t`, `/etc/named.conf` `named_conf_t` türünde olmalıdır. `cp` ile kopyalanan dosya hedef dizinin bağlamını alır; ama ev dizininden `mv` ile taşınan dosya `user_home_t` bağlamını taşır ve `named` onu okuyamaz. `restorecon` her iki durumda da doğru sonucu verir.
- `sudo ls -lZ`: İzinleri ve SELinux bağlamını birlikte gösterir. Dosyaları tek tek adlandırırız: `/var/named` dizinini normal kullanıcı okuyamaz, bu yüzden `/var/named/*.zone` gibi bir joker ifadeyi kabuğunuz genişletemez ve komut "No such file or directory" ile başarısız olur (`sudo` joker ifadeyi genişletmez; genişletmeyi sizin kabuğunuz yapar).
- `named-checkconf`: Yapılandırmanın sözdizimini denetler; hata yoksa hiçbir şey yazmaz (bu yüzden `&& echo`).
- `named-checkzone <bölge> <dosya>`: Bölge dosyasını yükleyip denetler ve yüklenen seri numarasını yazar. Yalnızca **sözdizimini** denetler: anlamca yanlış bir kayıt (ör. `master1`'in adresine `master2` adını veren bir PTR) için de `OK` der. Anlam denetimi Adım 8'deki `verify-dns.sh`'nin işidir (2026-12-08 VM provasında gözlendi).

**Örnek çıktı** (VM provasında üç denetim de hatasız geçti; izin, boyut ve tarih değerleri örnektir):

```text
-rw-r-----. 1 root named system_u:object_r:named_conf_t:s0 1923 Dec  8 10:00 /etc/named.conf
-rw-r-----. 1 root named system_u:object_r:named_zone_t:s0 2210 Dec  8 10:00 /var/named/100.168.192.in-addr.arpa.zone
-rw-r-----. 1 root named system_u:object_r:named_zone_t:s0 2795 Dec  8 10:00 /var/named/lab.example.com.zone
named.conf OK
zone lab.example.com/IN: loaded serial 2026120801
OK
zone 100.168.192.in-addr.arpa/IN: loaded serial 2026120801
OK
```

### Adım 5 — Servisi başlatın

```bash
sudo systemctl enable --now named
systemctl is-active named
sudo ss -lunp 'sport = :53'
sudo journalctl -u named -n 20 --no-pager
```

**Açıklama:**

- `systemctl enable --now named`: Servisi açılışta başlayacak şekilde etkinleştirir ve hemen başlatır.
- `systemctl is-active`: `active` yazmalı.
- `ss -lunp`: `named`'in `127.0.0.1:53` ve `192.168.100.10:53`'ü dinlediğini gösterir.
- `journalctl -u named -n 20 --no-pager`: Servisin son 20 kayıt satırı; `zone … loaded serial …` ve `running` satırlarını arayın. Hata varsa ilk ipucu buradadır.

**Örnek çıktı (kısaltılmış, doğrulanmadı):**

```text
active
UNCONN 0 0 192.168.100.10:53 0.0.0.0:* users:(("named",pid=12345,fd=33))
UNCONN 0 0      127.0.0.1:53 0.0.0.0:* users:(("named",pid=12345,fd=31))
... named[12345]: zone lab.example.com/IN: loaded serial 2026120801
... named[12345]: zone 100.168.192.in-addr.arpa/IN: loaded serial 2026120801
... named[12345]: running
```

### Adım 6 — `dig` ile tek tek doğrulayın

```bash
dig @192.168.100.10 api.ocp.lab.example.com +short
dig @192.168.100.10 api-int.ocp.lab.example.com +short
dig @192.168.100.10 "rastgele-$RANDOM.apps.ocp.lab.example.com" +short
dig @192.168.100.10 master0.ocp.lab.example.com +short
dig @192.168.100.10 -x 192.168.100.11 +short
dig @192.168.100.10 -x 192.168.100.10 +short
dig @192.168.100.10 quay.io +short | head -3
```

**Açıklama:**

- `dig @SUNUCU AD`: Sorguyu sistemin çözücüsüne değil, doğrudan verilen sunucuya gönderir. Böylece helper DNS'ini, helper'ın kendi çözücü ayarından bağımsız test edersiniz.
- `+short`: Yalnızca yanıt değerlerini yazar.
- `rastgele-$RANDOM.apps…`: Kabuk her seferinde rastgele bir sayı koyar; joker kaydın gerçekten **her** adı karşıladığını gösterir.
- `-x IP`: Ters (PTR) sorgu; `dig` adresi `11.100.168.192.in-addr.arpa` biçimine kendisi çevirir.
- `quay.io`: Özyineleme ve `forwarders` testi; bir veya birkaç IP adresi dönmelidir.

**Örnek çıktı (son komutun IP'leri örnektir):**

```text
192.168.100.10
192.168.100.10
192.168.100.10
192.168.100.11
master0.ocp.lab.example.com.
api.ocp.lab.example.com.
api-int.ocp.lab.example.com.
203.0.113.10
```

`-x 192.168.100.10` iki ad döndürür (`api` ve `api-int`); sıraları değişebilir. Ayrıntılı çıktıya bir kez bakın:

```bash
dig @192.168.100.10 api.ocp.lab.example.com
```

**Açıklama:** `+short` olmadan `dig`, başlıkta `status: NOERROR`, bayraklarda `aa` (authoritative answer, yetkili yanıt) ve yanıt bölümünü gösterir. `aa` bayrağı, yanıtın önbellekten değil bölgenin yetkili sunucusundan geldiğini kanıtlar. `quay.io` sorgusunda `aa` olmaz, `ra` (recursion available) olur.

### Adım 7 — Helper kendi DNS'ini kullansın

HAProxy (LAB-18-04) arka uç adlarını açılışta helper'ın **kendi** çözücüsüyle çözer; `openshift-install agent wait-for` da `api` adını helper'da çözmek zorundadır. Helper'ın çözücüsünü NetworkManager ile kendi DNS'ine yönlendirin.

Önce etkin bağlantıyı ve mevcut ayarı kaydedin:

```bash
nmcli -t -f NAME,DEVICE connection show --active
CONN="$(nmcli -t -f NAME,DEVICE connection show --active | awk -F: '$2 !~ /^(lo|virbr)/ {print $1; exit}')"
echo "connection: ${CONN}"
nmcli -g ipv4.dns,ipv4.ignore-auto-dns connection show "${CONN}" | tee ~/m18-resolver-before.txt
```

**Açıklama:**

- `nmcli -t -f NAME,DEVICE connection show --active`: Etkin bağlantıları ad:aygıt biçiminde (`-t`, terse) listeler.
- `awk -F: '$2 !~ /^(lo|virbr)/ …'`: Loopback ve libvirt köprüleri dışındaki ilk bağlantının adını alır (helper'ın asıl ağ bağlantısı; `crc-host`'ta Google Cloud ağ kartı). Çıktıyı gözle de kontrol edin; birden çok bağlantı varsa doğru olanı `CONN` değişkenine elle yazın.
- `nmcli -g ipv4.dns,ipv4.ignore-auto-dns`: Bağlantının elle verilmiş DNS sunucularını ve DHCP'den gelen DNS'in yok sayılıp sayılmadığını yazar; `tee` bunu temizlikte geri yüklemek için bir dosyaya da kaydeder.

Çözücüyü değiştirin:

```bash
sudo nmcli connection modify "${CONN}" ipv4.dns 127.0.0.1 ipv4.ignore-auto-dns yes
sudo nmcli connection up "${CONN}"
grep nameserver /etc/resolv.conf
getent hosts master0.ocp.lab.example.com
getent hosts quay.io | head -1
```

**Açıklama:**

- `ipv4.dns 127.0.0.1`: Helper'ın kendisi (named loopback'i de dinliyor).
- `ipv4.ignore-auto-dns yes`: DHCP'den gelen DNS sunucularını kullanma. `crc-host`'ta bu, Google Cloud'un verdiği meta veri sunucusunu çözücü listesinden çıkarır; ama `named` bütün dış adları zaten oraya ilettiği için VM ad çözmeye devam eder.
- `nmcli connection up`: Değişikliği uygular. Uzaktan (SSH ile) bağlıysanız bağlantı kısa bir an yenilenir; IP değişmediği için oturumunuz düşmez. Yine de bu komutu yerel konsolu olmayan bir makinede çalıştırırken dikkatli olun.
- `getent hosts AD`: Sistemin çözücüsünü (`/etc/nsswitch.conf` sırasıyla) kullanır; HAProxy ve `openshift-install` aynı yolu izler.

**Örnek çıktı:**

```text
nameserver 127.0.0.1
192.168.100.11  master0.ocp.lab.example.com
203.0.113.10    quay.io
```

> **Uyarı — `crc-host`'ta geri dönüş:** Bu değişiklik `crc-host`'un kendi ad çözümünü helper DNS'ine bağlar. `named` durursa VM ad çözemez (`dnf`, `gcloud` dahil). Lab dizisinin sonunda **Temizlik** bölümündeki geri alma komutunu çalıştırın. ENV-04 kılavuzu SNO için aynı işi `/etc/hosts` ile yapar; iki yaklaşımı aynı anda kullanmanız sorun çıkarmaz (`/etc/hosts` önce okunur).

> **Uyarı — `crc-host`'ta `.internal` adları:** Google Cloud iç adları (`metadata.google.internal`, `<vm>.c.<proje>.internal`) yalnızca meta veri sunucusunda vardır; `internal` alanı genel DNS'te tanımlı değildir. `dnssec-validation yes` açık bir BIND, üst çözücüden gelen bu yanıtları kök bölgenin "böyle bir alan yok" kanıtıyla çeliştiği için reddedebilir (`SERVFAIL`). Bu davranış bu ortamda **doğrulanmalı**; test edin:
>
> ```bash
> dig @192.168.100.10 metadata.google.internal +short
> ```
>
> Adres yerine boş çıktı alırsanız DNSSEC'i kapatmayın; yalnızca bu alan için doğrulamayı atlayın: `/etc/named.conf` içindeki `options { … }` bloğuna `validate-except { "internal"; };` satırını ekleyin, ardından `sudo named-checkconf && sudo rndc reconfig`. (Bu bir kurs dosyası değişikliği değil, `crc-host`'a özgü bir yerel ayardır.) LAB-18-03'te `chronyd` bu adı kullanır.

> **Not — `ENV-07` ve `ENV-08`:** Helper'ın çözücüsü ENV-08 Faz D.1'de `nmcli … ipv4.dns 192.168.100.1` ile verilmişti; aynı komutla `127.0.0.1` yapın. Helper'ın yönetimini DHCP yapmıyorsa `ipv4.ignore-auto-dns` gerekmez.

### Adım 8 — Kayıt ekleme alıştırması ve betikle toplu doğrulama

Gerçek hayatta en sık iş, bölgeye kayıt eklemektir. Geçici bir test kaydı ekleyin:

```bash
sudo sed -i 's/2026120801  ; serial/2026120802  ; serial/' /var/named/lab.example.com.zone
echo 'test.ocp        IN  A   192.168.100.99' | sudo tee -a /var/named/lab.example.com.zone
sudo named-checkzone lab.example.com /var/named/lab.example.com.zone
sudo rndc reload lab.example.com
dig @192.168.100.10 test.ocp.lab.example.com +short
dig @192.168.100.10 lab.example.com SOA +short
```

**Açıklama:**

- İlk `sed`: SOA kaydındaki seri numarasını bir artırır (`…01` → `…02`). Bu, "bölge değişti" sinyalidir; artırmazsanız ikincil sunucular ve bazı önbellekler değişikliği görmez.
- `tee -a`: Satırı dosyanın sonuna ekler (`sudo` ile yazabilmek için `>>` yerine `tee`).
- `rndc reload lab.example.com`: Yalnızca bu bölgeyi yeniden yükler; servisi yeniden başlatmaz.
- `SOA +short`: Yüklenen seri numarasını gösterir; `2026120802` olmalı.

**Örnek çıktı:**

```text
zone lab.example.com/IN: loaded serial 2026120802
OK
zone reload queued
192.168.100.99
ns1.lab.example.com. hostmaster.lab.example.com. 2026120802 10800 1800 1209600 3600
```

Test kaydını kaldırın (seri numarasını bir kez daha artırarak):

```bash
sudo sed -i '/^test\.ocp /d; s/2026120802  ; serial/2026120803  ; serial/' /var/named/lab.example.com.zone
sudo named-checkzone lab.example.com /var/named/lab.example.com.zone && sudo rndc reload lab.example.com
dig @192.168.100.10 test.ocp.lab.example.com +short
```

**Beklenen:** Son komut boş çıktı verir (kayıt yok).

Şimdi bütün planı betikle doğrulayın:

```bash
cd ~/openshift/scripts/m18
./verify-dns.sh --topology ha
./verify-dns.sh --topology sno
```

**Açıklama:**

- `verify-dns.sh --topology ha`: `cluster.env` (yoksa `cluster.env.example`) planındaki `api`, `api-int`, rastgele bir `*.apps` adı, üç control plane ve iki worker için A ve PTR kayıtlarını ve `quay.io` özyinelemesini `DNS_SERVER` (`192.168.100.10`) üzerinden sorgular ve beklenen değerle karşılaştırır.
- `--topology sno`: LAB-18-07'nin `sno` cluster'ı kayıtlarını (`SNO_*` değerleri) denetler; bölge dosyası onları da içerir.
- Betik salt okunurdur; yalnızca DNS sorgusu gönderir. Çıkış kodu `0` = hata yok.

**Gerçek çıktı · VM provası 2026-12-08 (RHEL 10.3)** (`--topology ha`, son bölümler):

```text
== Compute nodes ==
PASS  A    worker0.ocp.lab.example.com -> 192.168.100.21
PASS  PTR  192.168.100.21 -> worker0.ocp.lab.example.com
PASS  A    worker1.ocp.lab.example.com -> 192.168.100.22
PASS  PTR  192.168.100.22 -> worker1.ocp.lab.example.com

== Recursion ==
PASS  RR   quay.io resolves through 192.168.100.10 (nodes can reach public registries by name)

verify-dns: 17 passed, 0 warnings, 0 failed
```

Çıktı sırasıyla `DNS server 192.168.100.10` (SOA), `Cluster endpoints`, `Control plane nodes`, `Compute nodes` ve `Recursion` bölümlerinden oluşur; her node için bir `A` ve bir `PTR` satırı vardır. Provada öteki topolojiler de `0 failed` verdi. Bir PTR yanlışsa satır şöyle görünür (sonda nokta yoktur):

```text
FAIL  PTR  192.168.100.12: got master2.ocp.lab.example.com (expected master1.ocp.lab.example.com)
```

Kendi çıktınızı `evidence/LAB-18-02/verify-dns.txt` olarak saklayın (sır içermez).

### Alternatif — `dnsmasq` ile tek dosyalık DNS

BIND yerine `dnsmasq` da aynı kayıtları sunar: [`labs/files/lab-18-02/dnsmasq-dns.conf`](files/lab-18-02/dnsmasq-dns.conf). Bu yolu seçerseniz BIND'i hiç kurmayın veya durdurun (`sudo systemctl disable --now named`); ikisi aynı anda 53. portu alamaz. `crc-host`'ta bu yolun tam komutları [ENV-04 Faz E.1](../../../environments/ENV-04-local-sno/gcp-vm.md#e1-dns-dnsmasq)'dedir (üst çözücü satırını değiştiren `sed` dahil).

| | BIND | `dnsmasq` |
|---|---|---|
| Dosya sayısı | 3 (`named.conf` + iki bölge) | 1 |
| Joker kayıt | `*.apps.ocp IN A …` | `address=/apps.ocp.lab.example.com/…` (alt alanları da kapsar) |
| A + PTR | Ayrı kayıtlar, ayrı bölgeler | `host-record=` ikisini birden üretir |
| Kurumsal benzerlik | Yüksek (kurum DNS'lerinin çoğu bölge dosyası mantığıyla çalışır) | Düşük |
| DHCP/PXE | Yok | Aynı program yapar (LAB-18-05) |
| Ne zaman | Kursun ana yolu; ENV-08 | Hızlı prova, SNO köprüsü |
| SOA kaydı | Var (seri numarası) | Yok: `dig … lab.example.com SOA` boş yanıt (`NOERROR`) döner; beklenen davranıştır. `verify-dns.sh` bunu `PASS  DNS  192.168.100.10 answers for lab.example.com (no SOA record: normal for dnsmasq local=)` olarak yazar; `REFUSED` ise FAIL'dir (VM provasında `dnsmasq --test` ve `verify-dns.sh` geçti) |

## Sonuç Doğrulaması

- [ ] `systemctl is-active named` → `active`; `systemctl is-enabled named` → `enabled`.
- [ ] `named-checkconf` ve iki `named-checkzone` hatasız.
- [ ] `dig` ile `api`, `api-int`, joker, bir node A, bir node PTR, `api` PTR ve `quay.io` doğru yanıt verdi.
- [ ] Helper'da `getent hosts master0.ocp.lab.example.com` → `192.168.100.11`.
- [ ] `verify-dns.sh --topology ha` ve `--topology sno` çıkış kodu `0`.
- [ ] SELinux hâlâ `Enforcing`.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `named` açılmıyor; günlükte `permission denied` | Bölge dosyasının grubu `named` değil veya bağlamı yanlış | Adım 4'teki `chown`, `chmod`, `restorecon`; `ls -lZ` ile kontrol |
| `named-checkzone`: `ignoring out-of-zone data` veya garip adlar | PTR/NS hedefinde sondaki nokta unutuldu | Tam adları `.` ile bitirin |
| `named` açılıyor ama `192.168.100.10:53` dinlenmiyor | Adres servis başladığında yoktu (`crc-host`'ta `ocp-lab` ağı başlamamış) | `sudo virsh net-start ocp-lab`, sonra `sudo systemctl restart named`; Adım 0 |
| `dig` → `connection timed out; no servers could be reached` | `named` çalışmıyor, yanlış adres veya (başka makineden soruyorsanız) güvenlik duvarı | `systemctl status named`; LAB-18-03'te `dns` servisi açılır |
| `dig` → `status: REFUSED` | Sorgu `allow-query` dışındaki bir adresten geldi | İstemci makine ağında mı? `allow-query` satırı |
| Dış adlar `SERVFAIL` | `forwarders` yanlış veya erişilemiyor; üst çözücü DNSSEC kayıtlarını iletmiyorsa doğrulama başarısız olabilir | `grep forwarders /etc/named.conf`; `dig @${UPSTREAM} quay.io`; `sudo journalctl -u named \| grep -iE 'dnssec\|validat\|forward'`. Gözlemi `instructor/field-notes.md`'ye yazın; `dnssec-validation` ayarını sorunu anlamadan kapatmayın |
| `crc-host`'ta Adım 7'den sonra `metadata.google.internal` çözülmüyor | `internal` genel DNS'te yok; DNSSEC doğrulaması meta veri sunucusunun yanıtını reddediyor (**doğrulanmalı**) | Adım 7'deki uyarı: `validate-except { "internal"; };` + `rndc reconfig`; DNSSEC'i tümden kapatmayın |
| Değişiklik görünmüyor | Seri artırılmadı veya `rndc reload` yapılmadı | Adım 8 |
| `rndc: connect failed: 127.0.0.1#953: connection refused` | `named` çalışmıyor veya `rndc` anahtarı yok | `systemctl status named`; RHEL `named` ilk açılışta `rndc.key` üretir (**doğrulanmalı**); son çare `sudo systemctl reload named` |
| `nmcli connection up` sonrası SSH koptu | Yanlış bağlantı seçildi | Konsoldan (Google Cloud seri konsolu / BMC) bağlanıp `~/m18-resolver-before.txt` değerlerini geri yükleyin |

## Temizlik

Helper servisleri sonraki lablarda (LAB-18-03..07, 13) kullanılır; modülün helper bölümü bitene kadar **kaldırmayın**. Tam geri alma (modül sonunda veya yeniden başlamak için):

```bash
CONN="$(nmcli -t -f NAME,DEVICE connection show --active | awk -F: '$2 !~ /^(lo|virbr)/ {print $1; exit}')"
cat ~/m18-resolver-before.txt
sudo nmcli connection modify "${CONN}" ipv4.dns "" ipv4.ignore-auto-dns no
sudo nmcli connection up "${CONN}"
sudo systemctl disable --now named
sudo cp -a /etc/named.conf.orig /etc/named.conf
sudo rm -f /etc/named.conf.orig
sudo rm -f /var/named/lab.example.com.zone /var/named/100.168.192.in-addr.arpa.zone
rm -f ~/m18-upstream-dns.txt
```

**Açıklama:**

- `nmcli … ipv4.dns "" ipv4.ignore-auto-dns no`: Çözücüyü DHCP'nin verdiğine geri döndürür. `~/m18-resolver-before.txt` içinde elle verilmiş bir DNS vardıysa (ör. ENV-08'de `192.168.100.1`), `ipv4.dns` için o değeri yazın.
- `disable --now`: Servisi durdurur ve açılışta başlamasını engeller.
- `cp -a …orig`: Özgün yapılandırmayı geri yükler; bölge dosyaları silinir. Paketleri kaldırmak isterseniz `sudo dnf remove bind` (bu lab için gerekmez; `bind-utils` diğer lablarda `dig` için kalır).

**Temizliği doğrulama:**

```bash
systemctl is-active named
grep nameserver /etc/resolv.conf
sudo find /var/named -maxdepth 1 -name '*.zone' | wc -l
```

Beklenen: `inactive`; DHCP'nin verdiği çözücü (`crc-host`'ta meta veri sunucusu); `0`. `crc-host`'u yalnızca bu lab için açtıysanız durdurun (ENV-01).

## Challenge

1. **Yeni worker:** Plan, üçüncü bir worker ekliyor: `worker2.ocp.lab.example.com` → `192.168.100.23`. İleri ve ters bölgeye kayıtları ekleyin, seri numaralarını artırın, yükleyin ve `dig` ile kanıtlayın. Sonra `cluster.env` kopyanızda `WORKER_NAMES`/`WORKER_IPS` satırlarını güncelleyip `verify-dns.sh --topology ha`'yı çalıştırın. Bitince değişiklikleri geri alın.
2. **V1'e geçiş:** `forward.zone` ve `reverse.zone` içindeki yorumlu V1 bloklarını kullanarak `api`/`api-int`'i `192.168.100.5`'e, `*.apps`'i `192.168.100.7`'ye taşıyın. `verify-dns.sh` hangi kontrollerde başarısız olur, neden? (`cluster.env` hâlâ V2 diyor.) Geri alın.
3. **Neden PTR?** Ters bölgede `12` satırını kasıtlı olarak `master2`'yi gösterecek şekilde değiştirseydiniz kurulum sırasında hangi belirtiyi görürdünüz? (Bu senaryoyu LAB-18-13'te uygulayacaksınız; burada yalnızca yazılı yanıt.)

**İpucu:** Ters bölgede satır başındaki sayı adresin son baytıdır. `verify-dns.sh --help` hangi değişkenleri okuduğunu yazar.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** En uzun kısım Adım 0'dır (`crc-host`'ta ENV-04 Faz D yapılmamışsa ~10 dk). Ders öncesinde öğrencilerden ENV-04 Faz D'yi yapmalarını isteyin.
- **Canlı demo:** Adım 6'yı yansıtın; `+short` olmadan bir `dig` çıktısında `aa` ve `ra` bayraklarını gösterin. Ardından sondaki noktayı kasıtlı unutup `named-checkzone`'un ne dediğini sınıfla birlikte okuyun.
- **Vurgulanacak noktalar:** (1) PTR kayıtları host adını ve CSR'ları belirler. (2) Seri numarası + `named-checkzone` + `rndc reload` üçlüsü bir alışkanlıktır. (3) SELinux kapatılmaz; `restorecon` ve doğru grup yeter. (4) Helper açık çözücü olmamalıdır.
- **Sınıfa sorular:** "Joker kayıt için neden PTR yok?" · "`forward only` yerine `forward first` olsaydı ne değişirdi?" · "HAProxy neden helper'ın kendi çözücüsüne ihtiyaç duyar?"
- **Takılma noktaları:** Bölge dosyalarının `named` tarafından okunamaması; `UPSTREAM` değişkeninin yeni terminalde kaybolması (dosyadan geri okuyun); Adım 7'de yanlış bağlantının seçilmesi; `crc-host`'ta `ocp-lab` ağı başlamadan `named`'in açılması.
- **RHCSA bağlantısı:** `restorecon`, `ls -Z`, `systemctl enable --now`, `nmcli connection modify` RHCSA hedefleridir; öğrencilere bunu söyleyin.
- **Sınıf ortamı:** Her öğrenci kendi VM'inde. Paylaşımlı bir helper kullanılacaksa (önerilmez) eğitmen BIND'i bir kez kurar, öğrenciler yalnızca Adım 6 ve 8'in sorgu kısmını yapar.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | `crc-host`, RHEL 10.3, SELinux Enforcing; node'lar yerine ağ ad alanı içindeki adresler |
| Ürün sürümleri | RHEL 10.3; `bind 9.18.33`, `dnsmasq 2.90` |
| Kanıt | Prova çıktıları lab metnine "Gerçek çıktı" etiketiyle işlendi; temizlenmiş kanıt dosyası (`evidence/LAB-18-02/`) henüz yok |
| Statik kontrol | DNS kayıt gereksinimleri `openshift-docs` (`agent-install-dns-none.adoc`, `installation-dns-user-infra.adoc`, iki dal) ile karşılaştırıldı; örnek dosyalar okundu ve tablolarla eşlendi. Komutlar çalıştırılmadı. |
| Açık engeller | VM provası (2026-12-08): `named-checkconf`/`named-checkzone` temiz; `verify-dns.sh` ha 17/0/0, compact, upi ve sno `0 failed`; `dnsmasq` alternatifinde `dnsmasq --test` ve `verify-dns.sh` geçti. Gözlenmedi: `crc-host`'ta Google Cloud meta veri sunucusuna `forward only` ile DNSSEC doğrulaması (`validate-except`); `nmcli … ignore-auto-dns` değişikliği (provada çözücü geçici olarak elle değiştirildi); `rndc.key`'in ilk açılışta üretilmesi |

## Kaynaklar

- DNS gereksinimleri (`platform: none`) ve örnek BIND bölgeleri: `openshift-docs` → `modules/agent-install-dns-none.adoc` — `enterprise-4.22`, `enterprise-5.0`, 2026-12-08
- UPI DNS gereksinimleri: `modules/installation-dns-user-infra.adoc` — 2026-12-08
- Host adının DHCP veya ters DNS'ten alınması: `modules/installation-network-user-infra.adoc` — 2026-12-08
- Kursun örnek dosyaları: `labs/files/lab-18-02/` (`named.conf`, `forward.zone`, `reverse.zone`, `dnsmasq-dns.conf`); betik: `scripts/m18/verify-dns.sh`
- `crc-host` ağı ve `dnsmasq` yolu: [`environments/ENV-04-local-sno/gcp-vm.md`](../../../environments/ENV-04-local-sno/gcp-vm.md) Faz D, E
