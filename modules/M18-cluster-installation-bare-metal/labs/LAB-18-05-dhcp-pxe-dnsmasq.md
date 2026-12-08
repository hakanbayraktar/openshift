# LAB-18-05 — DHCP ve PXE: `dnsmasq` ile Adres Rezervasyonu ve Ağdan Açılış

Bu labda helper'a, ağdan açılışın (PXE) ilk halkalarını kurarsınız. `dnsmasq` yalnızca planlı MAC adreslerine sabit IP veren bir DHCP sunucusu ve bir TFTP sunucusu olacak. httpd (LAB-18-03) iPXE betiğini yayınlayacak. Diski olmayan küçük bir test sanal makinesini ağdan açar ve zinciri halka halka kanıtlarsınız: DHCP günlüğü, TFTP günlüğü (varsa) ve httpd erişim günlüğü. Gerçek bir Agent-based kurulumu PXE ile açmak bu labın kapsamı dışındadır; nasıl yapılacağı "Uzantı" bölümünde ve Challenge'da anlatılır. Pull secret gerekmez.

> **Uyarı — İkinci DHCP sunucusu açmayın:** Bir ağda iki DHCP sunucusu olursa makineler rastgele birinden adres alır; üretim ağında bu kesinti demektir. Bu lab **yalnızca DHCP'si olmayan izole bir libvirt ağında** yapılır (`crc-host`'ta ENV-04 Faz D'nin `ocp-lab` ağı, `ENV-07`'nin `ocp-lab` ağı). `ENV-08`'de ağ ekibinin yazılı onayı ve ağın izole olduğu kanıtlanmadan dnsmasq'ın DHCP kısmını başlatmayın.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 (isteğe bağlı lab) |
| **Süre** | ~45 dk |
| **Uyumlu ortamlar** | `crc-host` (`ENV-01 (GCP VM)`) + ENV-04 Faz D ağı; `ENV-07 (tek host)`; `ENV-08` yalnızca koşullu (aşağıdaki tablo) |
| **Gerekli yetki** | Helper'da ve sanallaştırma host'unda `sudo`. Cluster yetkisi gerekmez |
| **Öğrenci başına ortam** | Kendi helper'ı + aynı libvirt ağında bir test sanal makinesi (2 GiB RAM, diskisiz) |
| **Doğrulama durumu** | DOCUMENTED · VM provası: kısmen, yalnızca dosyalar (2026-12-08) |

## İçindekiler

- [Amaç](#amaç) · [Seviye & Süre](#seviye--süre) · [Ön Koşullar](#ön-koşullar) · [Uyumlu Ortamlar](#uyumlu-ortamlar) · [Senaryo](#senaryo)
- [Adımlar](#adımlar): 0 ağ denetimi · 1 paketler · 2 TFTP dosyaları · 3 iPXE betiği · 4 dnsmasq yapılandırması · 5 test sanal makinesi · 6 rezervasyonsuz makine · 7 betikle kontrol
- [Uzantı: Agent-based PXE dosyaları](#uzantı-agent-based-pxe-dosyaları) · [Sonuç Doğrulaması](#sonuç-doğrulaması) · [Sık Karşılaşılan Hatalar](#sık-karşılaşılan-hatalar) · [Temizlik](#temizlik) · [Challenge](#challenge) · [Eğitmen Notu](#eğitmen-notu) · [Doğrulama Durumu](#doğrulama-durumu)

## Amaç

Bu lab sonunda:

- PXE/iPXE açılış zincirini (DHCP → TFTP → HTTP → çekirdek) **açıklayabilecek**, her halkanın hangi günlükte iz bıraktığını **gösterebileceksiniz**.
- `dnsmasq`'ı DNS'i kapalı, yalnızca rezervasyonlu adres veren bir DHCP ve TFTP sunucusu olarak **yapılandırabileceksiniz**.
- Klasik PXE istemcisi ile iPXE istemcisini DHCP seçenekleriyle **ayırt edip** farklı açılış dosyası **verebileceksiniz**.
- Ağdan açılış sorunlarını `journalctl` ve httpd erişim günlüğüyle **giderebileceksiniz**.
- Agent-based Installer'ın PXE dosyalarının (`agent create pxe-files`, `bootArtifactsBaseURL`) bu zincire nasıl oturduğunu **açıklayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli (isteğe bağlı lab)
- **Dağılım:** Adım 0–1 ~8 dk · Adım 2–3 ~7 dk · Adım 4 ~10 dk · Adım 5 ~10 dk · Adım 6–7 ~5 dk · Temizlik ~5 dk · Challenge (isteğe bağlı) ~30 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] LAB-18-02 (DNS) ve LAB-18-03 (httpd 8080, firewalld) tamamlandı.
- [ ] Ders notunun 5.10 bölümü (ağdan açılış) ve [architecture.md §8](../architecture.md#8-upi-akışı-bootstrap-node-d16) (PXE zinciri).
- [ ] Helper adresi `192.168.100.10` bir libvirt ağında ve o ağda libvirt'in DHCP'si **kapalı**.
- [ ] Sanallaştırma host'unda `virt-install` ve `virsh` çalışıyor (`crc-host`'ta ENV-04 Faz C; `ENV-07`'de host hazırlığı).
- [ ] Ön kontrol (`crc-host`'ta helper ile sanallaştırma host'u aynı makinedir):

```bash
sudo virsh net-list --all
sudo virsh net-dumpxml ocp-lab | grep -cE '<dhcp|<range'
systemctl is-active httpd
which virt-install
```

**Açıklama:**

- `virsh net-list --all`: libvirt ağları; `ocp-lab` `active` olmalı.
- `virsh net-dumpxml ocp-lab | grep -cE '<dhcp|<range'`: Ağ tanımında libvirt DHCP'si var mı? `0` olmalı. `0` değilse bu ağda libvirt zaten DHCP veriyordur; bu labı o ağda yapmayın.
- `systemctl is-active httpd`: `active` (LAB-18-03).
- `which virt-install`: Test sanal makinesini oluşturacak araç.

**Örnek çıktı:**

```text
 Name      State    Autostart   Persistent
--------------------------------------------
 default   active   yes         yes
 ocp-lab   active   yes         yes

0
active
/usr/bin/virt-install
```

## Uyumlu Ortamlar

| Ortam | Bu labda yapılabilen | Yapılamayan / dikkat | Durum |
|---|---|---|---|
| `crc-host` (`ENV-01 (GCP VM)`) + ENV-04 Faz D | Tam lab: DHCP rezervasyonu, iPXE ile HTTP'den betik, (UEFI ise) TFTP ile iPXE yükleme, rezervasyonsuz makinenin reddi | Gerçek bir Agent-based PXE kurulumu (çok node için kaynak yetmez). OpenShift Local'ı durdurmak önerilir (bellek). İç içe sanallaştırma üzerinde çalışır; bu, Red Hat tarafından desteklenen bir üretim yapılandırması değildir, yalnızca lab amaçlıdır | DOCUMENTED |
| `ENV-07 (tek host)` | Tam lab. dnsmasq helper VM'inde çalışır; test sanal makinesi aynı `ocp-lab` ağında host'ta açılır | Helper VM'inin arayüz adı `virbr-ocp` değildir (Adım 4'te `IFACE`) | DOCUMENTED |
| `ENV-08` (fiziksel) | Yalnızca ağ izole ise ve ağ ekibi onay verdiyse. Aksi hâlde: yapılandırmayı okuma, Adım 4'teki dosyayı `dnsmasq --test` ile denetleme ve rezervasyon tablosunu sahadaki DHCP sunucusu için hazırlama | Sahada başka bir DHCP sunucusu varken dnsmasq'ın DHCP'sini **asla** açmayın. PXE seçenekleri sahadaki DHCP sunucusunda tanımlanır | DOCUMENTED (koşullu) |
| Developer Sandbox / OpenShift Local | — | Uygulanmaz: sanal makine ve ağ kontrolü yok | NOT_APPLICABLE |

## Senaryo

Ege Tekstil'in ikinci veri merkezinde 12 sunucu var ve BMC sanal medyası lisanslı değil. Her sunucuya tek tek ISO takmak yerine ağdan açmak istiyorlar. Ağ ekibi bir DHCP rezervasyon listesi ve PXE seçenekleri istiyor. Siz önce izole lab ağında zinciri kanıtlayacaksınız: doğru MAC doğru adresi ve adı alıyor mu, iPXE helper'dan betiği indiriyor mu, listede olmayan bir makine adres alamıyor mu?

```mermaid
sequenceDiagram
    participant VM as Test VM (52:54:00:00:64:99)
    participant D as dnsmasq (DHCP/TFTP)
    participant H as httpd :8080
    VM->>D: DHCPDISCOVER (PXE, client-arch, user-class)
    D-->>VM: OFFER 192.168.100.99, hostname pxetest, filename
    alt Klasik PXE ROM
        VM->>D: TFTP undionly.kpxe / ipxe-snponly-x86_64.efi
        VM->>D: DHCP tekrar (artık iPXE, seçenek 175)
    end
    D-->>VM: filename = http://192.168.100.10:8080/ocp/pxe/boot.ipxe
    VM->>H: GET /ocp/pxe/boot.ipxe
    VM->>H: GET /ocp/pxe/hello.txt?mac=...
    Note over VM,H: Gerçek kurulumda: vmlinuz, initrd, rootfs
```

Oluşturulacaklar: `dnsmasq` ve iPXE açılış imajı paketleri; `/etc/dnsmasq.d/ocp-dhcp-pxe.conf`; `/var/lib/tftpboot/` altında iki iPXE dosyası; `/var/www/html/ocp/pxe/` altında `boot.ipxe` ve `hello.txt`; `pxetest` ve `pxenoreserv` adlı iki diskisiz sanal makine (temizlikte silinir).

## Adımlar

### Adım 0 — Ağ ve arayüz

```bash
F=~/openshift/modules/M18-cluster-installation-bare-metal/labs/files
IFACE="$(ip -4 -o addr show | awk '$4 ~ /^192\.168\.100\.10\// {print $2; exit}')"
echo "helper interface: ${IFACE}"
sudo ss -lunp '( sport = :67 or sport = :69 )'
```

**Açıklama:**

- `F=…`: Örnek dosyaların dizini. Bu labın iki dosyası `$F/lab-18-05/` altındadır: `dnsmasq-dhcp-pxe.conf` ve `boot.ipxe`. Yeni bir terminal açarsanız `F` ve `IFACE` satırlarını yeniden çalıştırın.

- `IFACE`: Helper adresinin bulunduğu arayüz (`crc-host`'ta `virbr-ocp`, `ENV-07` helper VM'inde örneğin `enp1s0`). dnsmasq yalnızca bu arayüzde DHCP verecek.
- `ss -lunp '( sport = :67 or sport = :69 )'`: UDP 67 (DHCP sunucusu) ve 69 (TFTP) portlarını dinleyen süreçler. `crc-host`'ta libvirt'in **diğer** ağları (`default`, OpenShift Local'ın ağı) için çalışan dnsmasq süreçleri burada görünebilir. Bunlar kendi köprülerine bağlıdır; sorun değildir.

**Örnek çıktı (`crc-host`, doğrulanmadı):**

```text
helper interface: virbr-ocp
State  Recv-Q Send-Q    Local Address:Port  Peer Address:Port Process
UNCONN 0      0        0.0.0.0%virbr0:67         0.0.0.0:*     users:(("dnsmasq",pid=1500,fd=4))
```

### Adım 1 — Paketler

```bash
sudo dnf -y install dnsmasq ipxe-bootimgs-x86
rpm -ql ipxe-bootimgs-x86 | grep -E 'undionly\.kpxe|snponly-x86_64\.efi'
grep -vE '^\s*(#|$)' /etc/dnsmasq.conf
```

**Açıklama:**

- `dnsmasq`: Küçük bir DNS, DHCP ve TFTP sunucusu. Bu labda yalnızca DHCP ve TFTP kısmını kullanırsınız.
- `ipxe-bootimgs-x86`: Hazır derlenmiş iPXE açılış dosyaları. `undionly.kpxe` klasik BIOS PXE ROM'ları içindir. `ipxe-snponly-x86_64.efi` UEFI içindir ve firmware'in ağ sürücüsünü kullanır. 2026-12-08 VM provasında RHEL 10.3 deposunda paket `ipxe-bootimgs-x86-20240119-5.gitde8a0821.el10` idi ve iki dosyayı `/usr/share/ipxe/` altına koyuyordu (`dnf repoquery` ile; paket kurulmadan). Kendi `rpm -ql` çıktınızdaki yolları sonraki adımda kullanın.
- `grep -vE … /etc/dnsmasq.conf`: Varsayılan ayarlar. `conf-dir=/etc/dnsmasq.d…` satırı görünmelidir; dnsmasq bu dizindeki dosyaları okur.

**Örnek çıktı** (iki yol VM provasındaki paket listesiyle aynıdır; `dnsmasq.conf` satırları örnektir):

```text
/usr/share/ipxe/ipxe-snponly-x86_64.efi
/usr/share/ipxe/undionly.kpxe
user=dnsmasq
group=dnsmasq
conf-dir=/etc/dnsmasq.d,.rpmnew,.rpmsave,.rpmorig
```

### Adım 2 — TFTP dosyaları

```bash
sudo mkdir -p /var/lib/tftpboot
sudo cp /usr/share/ipxe/undionly.kpxe /usr/share/ipxe/ipxe-snponly-x86_64.efi /var/lib/tftpboot/
sudo restorecon -Rv /var/lib/tftpboot
ls -lZ /var/lib/tftpboot
```

**Açıklama:**

- `/var/lib/tftpboot`: RHEL'de TFTP için ayrılmış dizin; SELinux politikası bu dizine TFTP içeriği türünü atar.
- `cp`: Dosyaları kopyalar. `mv` kullanmayın; LAB-18-03'teki bağlam dersini hatırlayın.
- `restorecon -Rv` ve `ls -lZ`: Bağlamı politikadaki varsayılana getirir ve gösterir. VM provasında elle oluşturulan dizin önce `var_lib_t` türündeydi; `restorecon` sonrası `tftpdir_rw_t` oldu ve dnsmasq'ın TFTP sunucusu dosyaları AVC kaydı olmadan verdi. `restorecon`'u atlarsanız TFTP indirmesi SELinux tarafından reddedilebilir.

**Örnek çıktı** (tür VM provasında gözlendi; boyut ve tarih örnektir):

```text
-rw-r--r--. 1 root root system_u:object_r:tftpdir_rw_t:s0 1069056 Dec  8 11:00 ipxe-snponly-x86_64.efi
-rw-r--r--. 1 root root system_u:object_r:tftpdir_rw_t:s0   71680 Dec  8 11:00 undionly.kpxe
```

### Adım 3 — iPXE betiği ve test dosyası

Betik kursun dosyasıdır: [`labs/files/lab-18-05/boot.ipxe`](files/lab-18-05/boot.ipxe). Önce okuyun, sonra httpd dizinine kopyalayın:

```bash
cat "$F/lab-18-05/boot.ipxe"
sudo mkdir -p /var/www/html/ocp/pxe
sudo cp "$F/lab-18-05/boot.ipxe" /var/www/html/ocp/pxe/boot.ipxe
echo "m18 pxe hello" | sudo tee /var/www/html/ocp/pxe/hello.txt
sudo restorecon -Rv /var/www/html/ocp/pxe
curl -s http://192.168.100.10:8080/ocp/pxe/boot.ipxe | head -n 3
```

**Açıklama:**

- `cp` (`mv` değil) ve ardından `restorecon -Rv`: Dosyalar httpd'nin okuyabileceği `httpd_sys_content_t` türünü alır (LAB-18-03 Adım 3).
- `${net0/mac}` gibi ifadeler kabuk değişkeni değil, iPXE'nin kendi değişkenleridir; dosya kopyalandığı için kabuk onlara dokunmaz ve sanal makinede iPXE doldurur.
- `#!ipxe`: Dosyanın iPXE betiği olduğunu söyleyen zorunlu ilk satır.
- `${net0/mac}`, `${net0/ip}`, `${hostname}`, `${filename}`: İlk ağ kartının MAC'i, DHCP'den gelen IP, DHCP'nin verdiği ad ve açılış dosyası adı.
- `imgfetch URL`: Bir dosyayı HTTP ile indirir ama çalıştırmaz. Burada amaç httpd günlüğünde MAC'li bir iz bırakmaktır. `&&`, indirme başarılıysa sonraki komutu çalıştırır.
- `shell`: iPXE komut satırında durur. Sanal makine böylece döngüye girmez; ekrana bakarsanız komut yazabilirsiniz (`ifstat`, `show net0/ip`).
- Gerçek bir kurulumda bu betik `kernel …vmlinuz` ve `initrd …initrd.img` satırlarıyla RHCOS'u yükler. Agent-based'de bu betiği `openshift-install` kendisi üretir (Uzantı).

**Örnek çıktı:**

```text
#!ipxe
# LAB-18-05 test script: proves that iPXE reached the helper over HTTP.
echo
```

### Adım 4 — dnsmasq yapılandırması

DNS için hangi sunucuyu kullandığınıza göre tek bir satır değişir:

| LAB-18-02'de DNS | Bu dosyada `port=0` satırı |
|---|---|
| BIND (`named`, ana yol) | **Kalır.** dnsmasq'ın DNS kısmı kapanır, 53. port BIND'de kalır |
| `dnsmasq` (alternatif yol veya ENV-04 Faz E.1) | **Silin.** Aynı dnsmasq servisi DNS'i de vermeye devam etmeli; `port=0` DNS'inizi kapatır |

Yapılandırma kursun dosyasıdır: [`labs/files/lab-18-05/dnsmasq-dhcp-pxe.conf`](files/lab-18-05/dnsmasq-dhcp-pxe.conf). Dosyada `interface=virbr-ocp` yazar; aşağıdaki komut bu satırı sizin arayüzünüzle değiştirerek kopyalar:

```bash
grep -vE '^\s*(#|$)' "$F/lab-18-05/dnsmasq-dhcp-pxe.conf"
sed "s/^interface=.*/interface=${IFACE}/" "$F/lab-18-05/dnsmasq-dhcp-pxe.conf" | sudo tee /etc/dnsmasq.d/ocp-dhcp-pxe.conf > /dev/null
sudo restorecon -v /etc/dnsmasq.d/ocp-dhcp-pxe.conf
grep -n '^interface=\|^port=' /etc/dnsmasq.d/ocp-dhcp-pxe.conf
```

**`dnsmasq` DNS yolundaysanız** (tabloda "Silin"), ardından `port=0` satırını kaldırın:

```bash
sudo sed -i '/^port=0$/d' /etc/dnsmasq.d/ocp-dhcp-pxe.conf
```

**Açıklama:**

- `grep -vE '^\s*(#|$)'`: Yorum ve boş satırları gizleyerek yalnızca ayarları gösterir. Dosyanın başındaki yorumlar aynı adımları ve uyarıları İngilizce olarak tekrar eder.
- `sed "s/^interface=.*/interface=${IFACE}/" … | sudo tee …`: `interface=` satırını Adım 0'daki arayüz adıyla değiştirir ve sonucu `root` yetkisiyle hedefe yazar. `IFACE` boşsa satır `interface=` olarak kalır ve dnsmasq hata verir; önce `echo "${IFACE}"` ile kontrol edin.
- Son `grep`: `interface=` satırında arayüz adınızı, BIND yolundaysanız `port=0` satırını görmelisiniz.
- `port=0`: DNS sunucusunu kapatır (yukarıdaki tablo).
- `interface=…` + `bind-interfaces`: Yalnızca makine ağı arayüzünde hizmet ver ve yalnızca ona bağlan. Aynı host'ta libvirt'in kendi dnsmasq süreçleri başka köprülerde çalışırken çakışmamak için gereklidir.
- `log-dhcp`: Her DHCP konuşmasını ve eşleşen etiketleri (tag) ayrıntılı olarak günlüğe yazar. Öğrenirken çok faydalıdır; sahada gürültüyü azaltmak için kaldırılabilir.
- `dhcp-range=192.168.100.0,static,…,1h`: **Statik kip.** Havuzdan rastgele adres dağıtılmaz; yalnızca `dhcp-host` satırındaki MAC'lere adres verilir. Kira süresi 1 saat.
- `dhcp-option=option:router|dns-server|ntp-server|domain-name`: Ağ geçidi, DNS, NTP ve alan adı seçenekleri.
- `dhcp-host=MAC,AD,IP`: Rezervasyon. `AD`, DHCP'nin ad seçeneği (seçenek 12) olarak gönderilir. RHCOS host adını DHCP verirse oradan, vermezse ters DNS'ten alır (ders notu 5.2). İki kaynak çelişirse sorun çıkar; bu yüzden adlar DNS planıyla aynıdır.
- `enable-tftp` + `tftp-root`: Yerleşik TFTP sunucusu ve kök dizini.
- `dhcp-match=set:ipxe,175`: İstemci DHCP isteğinde seçenek 175'i gönderiyorsa (iPXE bunu yapar) isteğe `ipxe` etiketi koyar.
- `dhcp-match=set:efi64,option:client-arch,7|9`: İstemci mimarisi seçeneği (seçenek 93) 7 veya 9 ise (x86-64 UEFI) `efi64` etiketi koyar. Etiket yoksa istemci BIOS'tur.
- `dhcp-boot=tag:…,DOSYA`: Etiketlere göre açılış dosyası (seçenek 67). iPXE'ye HTTP adresi, UEFI'ye EFI iPXE, BIOS'a `undionly.kpxe` verilir. `tag:!ipxe` "ipxe etiketi yoksa" demektir. Klasik ROM iPXE'yi TFTP'den yükler; iPXE açılınca DHCP'yi **yeniden** ister. Bu kez `ipxe` etiketini taşıdığı için HTTP adresini alır ve döngü kırılır.

> **Not — libvirt sanal makineleri:** libvirt'in sanal ağ kartlarının ROM'u genellikle zaten iPXE'dir. Bu yüzden test sanal makinesi TFTP adımını atlayıp doğrudan HTTP adresini alabilir. UEFI firmware ile açılan bir sanal makine ise önce firmware'in kendi PXE istemcisini kullanabilir ve TFTP yolunu izler. Hangisinin olduğunu Adım 5'teki günlükten okuyacaksınız; ikisi de doğru sonuçtur. Fiziksel sunucuların çoğu TFTP yolunu izler.

Sözdizimini denetleyin, güvenlik duvarını kontrol edin ve başlatın:

```bash
sudo dnsmasq --test
sudo firewall-cmd --zone="$(cat ~/m18-fw-zone.txt)" --list-services
sudo systemctl enable --now dnsmasq
sudo systemctl restart dnsmasq
systemctl is-active dnsmasq
sudo ss -lunp '( sport = :67 or sport = :69 )' | grep -v virbr0
```

**Açıklama:**

- `dnsmasq --test`: Bütün yapılandırmayı okur ve sözdizimini denetler; `dnsmasq: syntax check OK.` yazmalıdır.
- Güvenlik duvarı: `dhcp` ve `tftp` servisleri listede olmalıdır. `crc-host`'ta `libvirt` bölgesinde ikisi de varsayılan olarak açıktır. `ENV-07` helper VM'inde (`public` bölgesi) ekleyin: `sudo firewall-cmd --permanent --zone=public --add-service=dhcp --add-service=tftp && sudo firewall-cmd --reload`. iPXE betiği için 8080 LAB-18-03'te açıldı.
- `enable --now` ve ardından `restart`: Servis daha önce çalışıyorsa (ENV-04'teki dnsmasq DNS'i) yeni dosyayı okuması için yeniden başlatılır.
- `ss … | grep -v virbr0`: Yeni dnsmasq'ın 67 ve 69'u dinlediğini görürsünüz. libvirt'in `default` ağına ait satırlar gizlenir.

**Örnek çıktı** (`crc-host`; `dnsmasq: syntax check OK.` satırı VM provasında bu dosyayla birebir gözlendi, diğer satırlar örnektir):

```text
dnsmasq: syntax check OK.
dhcp dhcpv6 dns http https ntp ssh tftp
active
UNCONN 0 0  0.0.0.0%virbr-ocp:67  0.0.0.0:*  users:(("dnsmasq",pid=4100,fd=4))
UNCONN 0 0     192.168.100.10:69  0.0.0.0:*  users:(("dnsmasq",pid=4100,fd=6))
```

### Adım 5 — Test sanal makinesini ağdan açın

İki terminal açın. Birincisinde günlükleri izleyin:

```bash
sudo journalctl -u dnsmasq -f -o cat
```

İkincisinde (`crc-host`'ta aynı makine, `ENV-07`'de sanallaştırma host'u) httpd erişim günlüğünü izleyin. `ENV-07`'de bu komutu helper VM'inde çalıştırın:

```bash
sudo tail -n 0 -f /var/log/httpd/access_log
```

Üçüncü bir terminalde (sanallaştırma host'unda) test sanal makinesini oluşturun:

```bash
sudo virt-install \
  --name pxetest \
  --memory 2048 \
  --vcpus 1 \
  --osinfo rhel9.0 \
  --disk none \
  --pxe \
  --network network=ocp-lab,mac=52:54:00:00:64:99,model=virtio \
  --graphics vnc,listen=127.0.0.1 \
  --noautoconsole
```

**Açıklama:**

- `--name pxetest`: Sanal makinenin adı.
- `--memory 2048 --vcpus 1`: 2 GiB RAM, 1 sanal CPU. iPXE için fazlasıyla yeterli.
- `--osinfo rhel9.0`: İşletim sistemi profili; yalnızca varsayılan aygıt seçimini etkiler.
- `--disk none`: Disk yok. Makine yalnızca ağdan açılabilir.
- `--pxe`: Kurulum yöntemi olarak ağdan açılış; ilk açılış aygıtı ağ kartı olur.
- `--network network=ocp-lab,mac=52:54:00:00:64:99,model=virtio`: `ocp-lab` ağına, rezervasyon listesindeki MAC ile bağlan.
- `--graphics vnc,listen=127.0.0.1` + `--noautoconsole`: Ekran yalnızca yerel VNC'de; komut hemen döner. Ekranı görmek isterseniz `sudo virsh domdisplay pxetest` adresine SSH tüneliyle bağlanın. Görmeseniz de günlükler yeterlidir.

Birkaç saniye içinde ilk terminalde DHCP konuşması görünür.

**Örnek çıktı — dnsmasq (BIOS + iPXE ROM, kısaltılmış, doğrulanmadı):**

```text
DHCPDISCOVER(virbr-ocp) 52:54:00:00:64:99
tags: ipxe, known, virbr-ocp
DHCPOFFER(virbr-ocp) 192.168.100.99 52:54:00:00:64:99
DHCPREQUEST(virbr-ocp) 192.168.100.99 52:54:00:00:64:99
DHCPACK(virbr-ocp) 192.168.100.99 52:54:00:00:64:99 pxetest
sent size:  1 option: 53 message-type  5
sent size: 46 option: 67 bootfile-name  http://192.168.100.10:8080/ocp/pxe/boot.ipxe
sent size:  4 option:  3 router  192.168.100.1
sent size:  4 option:  6 dns-server  192.168.100.10
sent size:  7 option: 12 hostname  pxetest
```

UEFI ile açılmışsa önce `efi64` etiketli bir konuşma ve `sent /var/lib/tftpboot/ipxe-snponly-x86_64.efi to 192.168.100.99` satırı, ardından `ipxe` etiketli ikinci bir DHCP konuşması görürsünüz.

**Örnek çıktı — httpd erişim günlüğü (doğrulanmadı):**

```text
192.168.100.99 - - [08/Dec/2026:11:10:02 +0000] "GET /ocp/pxe/boot.ipxe HTTP/1.1" 200 512 "-" "iPXE/1.21.1"
192.168.100.99 - - [08/Dec/2026:11:10:02 +0000] "GET /ocp/pxe/hello.txt?mac=52:54:00:00:64:99 HTTP/1.1" 200 14 "-" "iPXE/1.21.1"
```

**Okuma rehberi:**

| Satır | Kanıtladığı halka |
|---|---|
| `tags: … known …` | MAC rezervasyon listesinde bulundu |
| `DHCPACK … 192.168.100.99 … pxetest` | Doğru IP ve doğru ad verildi |
| `option: 67 bootfile-name http://…` | İstemci iPXE olarak tanındı (`ipxe` etiketi) ve betik adresi verildi |
| `sent …ipxe-snponly-x86_64.efi` (varsa) | TFTP çalışıyor (UEFI yolu) |
| httpd `GET /ocp/pxe/boot.ipxe … 200` | iPXE, helper'a HTTP ile ulaştı; 8080 ve güvenlik duvarı gerçek bir dış istemci için açık |
| httpd `GET …hello.txt?mac=… 200` | Betik çalıştı; iPXE değişkenleri doldu |

> **Not — Güvenlik duvarının gerçek testi:** LAB-18-03'te helper'dan kendi adresine yapılan `curl` güvenlik duvarını kanıtlamıyordu. Buradaki `200` satırının kaynağı `192.168.100.99`'dur, yani başka bir makinedir. `crc-host`'ta 8080 kuralının doğru bölgede olduğunun ilk gerçek kanıtı budur.

Sanal makineyi ARP tablosundan da görün, sonra durdurun:

```bash
ip neigh show 192.168.100.99
sudo virsh destroy pxetest
```

**Açıklama:**

- `ip neigh show IP`: Helper'ın ARP tablosunda bu IP'nin MAC'i görünüyorsa sanal makine ağda o adresle konuşmuştur.
- `virsh destroy`: Sanal makineyi anında kapatır (fişi çekmek gibi). Tanımı silinmez; temizlikte silinir.

**Örnek çıktı:**

```text
192.168.100.99 dev virbr-ocp lladdr 52:54:00:00:64:99 REACHABLE
Domain 'pxetest' destroyed
```

### Adım 6 — Rezervasyonsuz bir makine adres alamaz

Statik kipin işe yaradığını görün. Rastgele MAC'li ikinci bir sanal makine açın:

```bash
sudo virt-install --name pxenoreserv --memory 1024 --vcpus 1 --osinfo rhel9.0 \
  --disk none --pxe --network network=ocp-lab,model=virtio \
  --graphics vnc,listen=127.0.0.1 --noautoconsole
sleep 20
sudo journalctl -u dnsmasq --since "-1min" -o cat | grep -E 'DHCPDISCOVER|no address'
sudo virsh destroy pxenoreserv
```

**Açıklama:**

- `--network network=ocp-lab,model=virtio`: MAC verilmedi; libvirt rastgele bir `52:54:00:…` adresi atar.
- Günlükte `DHCPDISCOVER` görünür ama `DHCPOFFER` görünmez. dnsmasq `no address available` yazar. Statik kipte listede olmayan makine adres alamaz. Sahada bu, yanlış makinenin kurulum ağına girip planlı bir adresi kapmasını engeller.

**Örnek çıktı** (VM provasında bir DHCP yoklayıcısıyla bilinmeyen bir MAC için `no address available` gözlendi; arayüz adı, MAC ve satır biçimi örnektir):

```text
DHCPDISCOVER(virbr-ocp) 52:54:00:3a:7c:01 no address available
DHCPDISCOVER(virbr-ocp) 52:54:00:3a:7c:01 no address available
Domain 'pxenoreserv' destroyed
```

### Adım 7 — Ön kontrol betiğiyle ilişki

`preflight-baremetal.sh --local`, DNS sunucusu olarak `named` ve `dnsmasq`'ın ikisinin birden çalıştığını görürse uyarır, çünkü 53. port tek bir sunucuya aittir. Bu labda dnsmasq DNS'i kapalı çalışır (`port=0`), dolayısıyla uyarı beklenen bir durumdur:

```bash
sudo ss -lunp 'sport = :53'
cd ~/openshift/scripts/m18
sudo ./preflight-baremetal.sh --local --zone "$(cat ~/m18-fw-zone.txt)" 2>&1 | grep -E 'DNS:'
```

**Açıklama:**

- `ss -lunp 'sport = :53'`: 53. portu yalnızca `named` dinlemelidir (BIND yolu). `dnsmasq` burada görünüyorsa `port=0` satırı eksiktir.
- `grep -E 'DNS:'`: Ön kontrol çıktısından yalnızca DNS servis satırlarını süzer. `named and dnsmasq both active` uyarısını görürsünüz. Bu labda bunun nedeni bilinçli bir tercihtir; `ss` çıktısı 53'ün kimde olduğunu kanıtlar. Tam ön kontrol LAB-18-06'dadır.

**Örnek çıktı (doğrulanmadı):**

```text
UNCONN 0 0 192.168.100.10:53 0.0.0.0:* users:(("named",pid=900,fd=30))
UNCONN 0 0      127.0.0.1:53 0.0.0.0:* users:(("named",pid=900,fd=28))
PASS  DNS: named.service active
WARN  DNS: named and dnsmasq both active; only one may own port 53 on the helper address
```

## Uzantı: Agent-based PXE dosyaları

Bu bölüm okumalıdır; çalıştırmak pull secret ve LAB-18-08'in sanal makinelerini ister. `ENV-07`'de veya izole bir `ENV-08` ağında yapılabilir. `crc-host`'ta kaynak yetmez.

1. `agent-config.yaml`'a dosyaların yayınlanacağı adresi ekleyin: `bootArtifactsBaseURL: http://192.168.100.10:8080/ocp/pxe/agent`. Belge, iPXE betiği kullanılacaksa dosyaların bu adreste olmasını şart koşar.
2. ISO yerine PXE dosyalarını üretin: `openshift-install agent create pxe-files --dir <kurulum-dizini>`. Çıktı `boot-artifacts/` altındadır: `agent.x86_64-vmlinuz`, `agent.x86_64-initrd.img`, `agent.x86_64-rootfs.img`, `agent.x86_64.ipxe`.
3. Dosyaları `/var/www/html/ocp/pxe/agent/` altına kopyalayın, `restorecon -Rv` çalıştırın ve dnsmasq'taki `dhcp-boot=tag:ipxe,…` satırını `…/agent/agent.x86_64.ipxe` adresine çevirin.
4. Node'ları rezervasyondaki MAC'lerle ağdan açın. Akışın geri kalanı ISO ile aynıdır (LAB-18-08).

> **Uyarı:** `boot-artifacts/` altındaki dosyalar, ISO gibi, pull secret ve cluster sertifikaları içerir. Yalnızca makine ağına yayınlayın (`Require ip`), kurulumdan sonra silin, repoya ve `evidence/` dizinine koymayın.

## Sonuç Doğrulaması

- [ ] `sudo dnsmasq --test` → `syntax check OK`; `systemctl is-active dnsmasq` → `active`.
- [ ] `pxetest` için günlükte `DHCPACK … 192.168.100.99 … pxetest` ve `bootfile-name http://…/boot.ipxe` satırları var.
- [ ] httpd erişim günlüğünde `192.168.100.99` kaynaklı `boot.ipxe` ve `hello.txt?mac=52:54:00:00:64:99` istekleri `200` ile görünüyor.
- [ ] Rezervasyonsuz makine için `no address available` satırı var, `DHCPOFFER` yok.
- [ ] 53. port yalnızca `named`'de (BIND yolu) veya DNS hâlâ çalışıyor (`dnsmasq` yolu: `dig @192.168.100.10 api.ocp.lab.example.com +short`).
- [ ] `getenforce` → `Enforcing`.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| dnsmasq açılmıyor: `failed to create listening socket for port 53: Address already in use` | `port=0` eksik; BIND 53'ü tutuyor | BIND yolundaysanız `port=0` ekleyin (Adım 4 tablosu) |
| `dnsmasq` yolunda DNS çalışmayı bıraktı | Dosyada `port=0` kaldı | Satırı silin, `sudo systemctl restart dnsmasq` |
| Günlükte `DHCPDISCOVER` hiç yok | Sanal makine başka ağda, dnsmasq başka arayüzde veya güvenlik duvarı `dhcp`'yi engelliyor | `sudo virsh domiflist pxetest`; `grep ^interface= /etc/dnsmasq.d/ocp-dhcp-pxe.conf`; bölgede `dhcp` servisi |
| `DHCPDISCOVER … no address available` (pxetest için) | MAC yanlış yazıldı | `sudo virsh domiflist pxetest` ile MAC'i `dhcp-host` satırıyla karşılaştırın |
| İki DHCP yanıtı / makine farklı adres aldı | Ağda başka bir DHCP sunucusu var (libvirt ağında `<dhcp>`) | `sudo virsh net-dumpxml ocp-lab`; bu ağda labı durdurun |
| TFTP: `file /var/lib/tftpboot/… not found` | Dosya adı paketten farklı | `ls /var/lib/tftpboot`; `dhcp-boot` satırındaki adı düzeltin |
| TFTP: `cannot access … Permission denied` | SELinux bağlamı yanlış (`mv` ile taşındı) | `sudo restorecon -Rv /var/lib/tftpboot`; `sudo ausearch -m AVC -ts recent -c dnsmasq` |
| iPXE sürekli DHCP → TFTP → DHCP döngüsünde | `ipxe` etiketi oluşmuyor; iPXE'ye yine `undionly.kpxe` veriliyor | `log-dhcp` çıktısında `tags:` satırı; `dhcp-match=set:ipxe,175` |
| httpd `403` (`boot.ipxe`) | Bağlam yanlış veya istemci `Require ip` dışında | `sudo restorecon -Rv /var/www/html/ocp/pxe`; istemci IP'si makine ağında mı? |
| httpd günlüğünde hiç istek yok, DHCP tamam | 8080 dış istemciye kapalı (yanlış bölge) | `sudo firewall-cmd --get-active-zones`; doğru bölgede `8080/tcp` (LAB-18-03 Adım 4) |
| `virt-install`: `Requested operation is not valid: network 'ocp-lab' is not active` | Ağ çalışmıyor | `sudo virsh net-start ocp-lab` |

## Temizlik

```bash
for vm in pxetest pxenoreserv; do sudo virsh destroy "$vm" 2>/dev/null; sudo virsh undefine "$vm"; done
sudo rm -f /etc/dnsmasq.d/ocp-dhcp-pxe.conf
sudo rm -f /var/lib/tftpboot/undionly.kpxe /var/lib/tftpboot/ipxe-snponly-x86_64.efi
rpm -qf /var/lib/tftpboot >/dev/null 2>&1 || sudo rmdir /var/lib/tftpboot
sudo rm -rf /var/www/html/ocp/pxe
```

**Açıklama:**

- `virsh destroy` + `virsh undefine`: Sanal makineleri kapatır ve tanımlarını siler. Disk olmadığı için silinecek depolama yoktur.
- dnsmasq dosyası, TFTP dosyaları ve iPXE betiği silinir.
- `rpm -qf /var/lib/tftpboot … || sudo rmdir /var/lib/tftpboot`: Dizin bir pakete aitse (`rpm -qf` başarılı döner; ör. `tftp-server` kuruluysa) dokunulmaz. Aksi hâlde dizini bu lab Adım 2'de `mkdir -p` ile oluşturmuştur ve `rmdir` onu kaldırır. `rmdir` yalnızca boş dizini siler; içinde başka dosya varsa hata verir ve hiçbir şey silmez. O durumda dosyaları inceleyin, bilmediğiniz dosyaları silmeyin.

İsteğe bağlı: Lab için kurulan iPXE paketini kaldırın (dnsmasq, `dnsmasq` DNS yolunda veya ENV-04'te kullanılabileceği için kalabilir):

```bash
sudo dnf -y remove ipxe-bootimgs-x86
```

dnsmasq'ı DNS için kullanmıyorsanız (BIND yolu) servisi durdurun; DNS için kullanıyorsanız yeniden başlatıp DHCP'siz hâline döndürün:

```bash
sudo systemctl disable --now dnsmasq
```

veya (`dnsmasq` DNS yolu):

```bash
sudo systemctl restart dnsmasq
dig @192.168.100.10 api.ocp.lab.example.com +short
```

`ENV-07` helper VM'inde `dhcp` ve `tftp` servislerini eklediyseniz kaldırın: `sudo firewall-cmd --permanent --zone=public --remove-service=dhcp --remove-service=tftp && sudo firewall-cmd --reload`. `crc-host`'ta bu iki servis `libvirt` bölgesinin varsayılanıdır; dokunmayın.

**Temizliği doğrulama:**

```bash
sudo virsh list --all | grep -cE 'pxetest|pxenoreserv'
ls /etc/dnsmasq.d/
sudo ss -lunp 'sport = :67' | grep -c virbr-ocp
```

Beklenen: `0`; listede `ocp-dhcp-pxe.conf` yok; `0`. `ls -d /var/lib/tftpboot` dizin bir pakete ait değilse `No such file or directory` vermelidir.

## Challenge

1. **Gerçek bir canlı ortam açın (ENV-07 veya kaynak yeten bir host):** iPXE betiğini, RHCOS canlı imajını (`kernel`, `initramfs`, `rootfs`) ağdan açacak şekilde değiştirin. Dosyaları `openshift-install coreos print-stream-json` çıktısındaki `pxe` bölümünden indirin; sağlama toplamlarını (`sha256`) doğrulayın. Kurulum yapmayın: canlı ortam açıldığında konsolda oturum açılabildiğini gösterin. İpucu: çekirdek satırında `coreos.live.rootfs_url=` parametresi gerekir.
2. **Agent PXE (yalnızca pull secret + ENV-07/izole ENV-08):** "Uzantı" bölümünü uygulayıp LAB-18-08'in ISO yerine PXE ile açılan sürümünü yapın. ISO yoluyla aradaki farkları (dosyalar, süre, `bootArtifactsBaseURL`, DHCP gereği) bir tabloda karşılaştırın.
3. **Sahadaki DHCP ekibine teslim:** Sahada DHCP sunucusu Windows Server veya ISC Kea olsaydı, bu labdaki dnsmasq satırlarının her birinin karşılığı olan DHCP seçeneklerini (3, 6, 12, 15, 42, 66, 67, 93, 175) bir tabloya yazın. Ağ ekibine hangi bilgileri vermeniz gerektiğini listeleyin.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 4'ün açıklaması (etiketler ve iki aşamalı açılış) en çok zaman alır. Tahtada önce zinciri çizin, sonra dosyayı satır satır okuyun. Adım 5 çoğu zaman ilk denemede çalışır; çalışmazsa sorun genellikle MAC yazımı veya `port=0`'dır.
- **Canlı demo:** Üç terminali yan yana yansıtın (dnsmasq günlüğü, httpd günlüğü, `virt-install`). Sanal makine açılırken sınıfa "Şimdi hangi satırı bekliyoruz?" diye sorun ve günlük ilerledikçe zinciri işaretleyin. Ardından Adım 6'yı yapıp `no address available` satırını gösterin.
- **Vurgulanacak noktalar:** (1) Üretim ağında ikinci DHCP sunucusu açılmaz. (2) Statik kip, planlı olmayan makineleri dışarıda tutar. (3) iPXE iki kez DHCP ister; etiket mantığı döngüyü kırar. (4) PXE dosyaları ISO kadar gizlidir. (5) Bu lab güvenlik duvarının dış istemci için ilk gerçek testidir.
- **Sınıfa sorular:** "Agent-based ISO statik IP kullanıyorsa PXE'de neden DHCP gerekir?" (firmware, canlı ortam açılmadan önce adres ister) · "DHCP'nin verdiği ad ile ters DNS farklı olursa ne olur?" · "Neden HTTP, neden yalnızca TFTP değil?" (hız, büyük `rootfs`)
- **Takılma noktaları:** `port=0` satırının yanlış yola uygulanması; `IFACE` değişkeninin boş kalması (yeni terminal); UEFI/BIOS farkının günlükte farklı görünmesi; VNC'yi görmeye uğraşmak (günlükler yeterli).
- **Paylaşımlı sınıf:** Her öğrencinin kendi izole ağı olmalıdır. Aynı L2 ağında iki öğrencinin dnsmasq'ı çakışır.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: kısmen, yalnızca dosyalar (2026-12-08) |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: `crc-host` + ENV-04 Faz D ağı, RHEL 10.3) |
| Ürün sürümleri | RHEL 10.3; `dnsmasq 2.90`; `ipxe-bootimgs-x86-20240119-5.gitde8a0821.el10` (depo sorgusu) |
| Kanıt | Prova gözlemleri lab metnine işlendi; temizlenmiş kanıt dosyası (`evidence/LAB-18-05/`) henüz yok |
| Statik kontrol | Agent PXE dosyaları ve `bootArtifactsBaseURL` şartı `openshift-docs` (`pxe-assets-ocp-agent.adoc`, iki dal) ile; UPI PXE/iPXE akışı `installation-user-infra-machines-pxe.adoc` ile karşılaştırıldı. dnsmasq yapılandırması ve iPXE betiği `labs/files/lab-18-05/` altındadır. |
| Açık engeller | VM provası (2026-12-08, yalnızca dosya testi): `dnsmasq --test` OK; `port=0` ile named yanında DHCP/TFTP; bir DHCP yoklayıcısıyla BIOS → `undionly.kpxe`, UEFI (arch 7) → `ipxe-snponly-x86_64.efi`, seçenek 175 → HTTP adresi, rezervasyonlu MAC → doğru IP ve ad, bilinmeyen MAC → `no address available`; TFTP indirmesi AVC'siz; `/var/lib/tftpboot` `restorecon` sonrası `tftpdir_rw_t`. Gözlenmedi: gerçek PXE açılışı (`virt-install --pxe`), sanal makinenin firmware'i ve ağ kartı ROM'u, `--osinfo rhel9.0` değeri, httpd günlüğündeki `imgfetch` izi |

## Kaynaklar

- Agent-based PXE dosyaları ve `bootArtifactsBaseURL`: `openshift-docs` → `modules/pxe-assets-ocp-agent.adoc` — `enterprise-4.22`, `enterprise-5.0`, 2026-12-08
- UPI ağdan açılış (PXE/iPXE, `coreos.live.rootfs_url`): `modules/installation-user-infra-machines-pxe.adoc` — 2026-12-08
- Host adının DHCP veya ters DNS'ten alınması: `modules/installation-network-user-infra.adoc` — 2026-12-08
- dnsmasq kılavuzu (`dhcp-range … static`, `dhcp-match`, `dhcp-boot`, `port=0`): https://thekelleys.org.uk/dnsmasq/docs/dnsmasq-man.html — 2026-12-08 (ek kaynak)
- iPXE komutları (`imgfetch`, `shell`, ayar değişkenleri): https://ipxe.org/cmd — 2026-12-08 (ek kaynak)
- `crc-host` ağı: [`environments/ENV-04-local-sno/gcp-vm.md`](../../../environments/ENV-04-local-sno/gcp-vm.md) Faz D
