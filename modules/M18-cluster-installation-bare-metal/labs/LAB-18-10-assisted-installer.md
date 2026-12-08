# LAB-18-10 — Assisted Installer (Hybrid Cloud Console) ile Kurulum ve Karşılaştırma

Bu isteğe bağlı labda LAB-18-08'deki 3 control plane + 2 worker cluster'ını bu kez Red Hat Hybrid Cloud Console üzerindeki Assisted Installer ile, web arayüzünden kurarsınız: cluster tanımını oluşturur, statik ağ yapılandırmasını keşif imajına (discovery ISO) gömer, makineleri bu imajla açar, host envanterini ve ön doğrulamaları okur, rolleri ve ağ modelini seçer, kurulumu başlatırsınız. Sonunda Agent-based Installer ile Assisted Installer'ı aynı ölçütlerle karşılaştırırsınız.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 |
| **Süre** | ~150 dk (bunun ~75 dakikası kurulum beklemesi; tahmin, ölçülmedi) |
| **Uyumlu ortamlar** | ENV-08 · `ENV-07 (tek host)` (deneysel). Konsol turu (Adım 1–4) için yalnızca tarayıcı |
| **Gerekli yetki** | Red Hat hesabı (Hybrid Cloud Console); helper'da ve ENV-07 host'unda `sudo`; ENV-08'de BMC/konsol erişimi; kurulumdan sonra `kubeadmin` (cluster-admin) |
| **Öğrenci başına ortam** | Konsol turu: herkes kendi Red Hat hesabıyla, ISO indirme adımına kadar. Kurulum: paylaşılamaz (helper + beş makine); eğitmen veya donanımı olan öğrenci |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu ve donanım:** Kurulum kısmı ENV-08 veya `ENV-07 (tek host)` donanımı ister; sahibi bu ortamı **henüz kurmadı**. Adım 1–4 (konsolda cluster tanımı ve keşif imajının üretilmesi) bugün herhangi bir tarayıcıdan yapılabilir; kurulum başlatılmadığı sürece hiçbir şey kurulmaz. Konsol ekranlarının, düğme ve alan adlarının 2026-12 tarihli hâli **doğrulanamadı** (ürün belgesi otomatik erişime kapalı; yalnızca açık kaynak `assisted-service` deposu incelendi). Bu labdaki ekran adları "beklenen" adlardır; ilk provada gerçek adları `field-notes.md`'ye yazın. Bütün çıktılar **örnek çıktıdır**.

> **Uyarı — Bağlantı gereği:** Assisted Installer'ın SaaS sürümü internete bağlıdır: konsol bulutta çalışır, makineleriniz keşif sırasında ona kaydolur ve image'ları internetten çeker. Makine ağınızın internete çıkışı yoksa bu lab yapılamaz; bağlantısız senaryo için Agent-based Installer (LAB-18-08) ve mirror registry (LAB-18-15) kullanılır. Makinelerin erişmesi gereken uç noktaların tam listesi **doğrulanmalı**.

> **Uyarı — Sırlar:** Keşif imajı (discovery ISO) ve onun indirme adresi, pull secret'ınızla ilişkili kimlik bilgileri içerir; ISO'yu ve indirme bağlantısını paylaşmayın. Kurulumdan sonra konsoldan indirdiğiniz `kubeconfig` ve `kubeadmin` parolası sırdır.

## Amaç

Bu lab sonunda:

- Agent-based Installer'daki her yapılandırma kararının Assisted Installer'daki karşılığını **eşleyebileceksiniz**.
- Hybrid Cloud Console'da bir cluster tanımı **oluşturabilecek** ve statik ağ yapılandırmasını keşif imajına **gömebileceksiniz**.
- Host envanterini ve ön doğrulama sonuçlarını **yorumlayabilecek**, yetersiz (`Insufficient`) bir host'u **düzeltebileceksiniz**.
- Cluster tarafından yönetilen ağ (VIP) ile kullanıcı tarafından yönetilen ağ (harici yük dengeleyici) arasında **seçim yapabileceksiniz**.
- Assisted Installer ile kurulumu **gerçekleştirebilecek** ve iki yolu **karşılaştırabileceksiniz** (`architecture.md` T6).

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli, isteğe bağlı
- **Dağılım:** Adım 1 ~10 dk · Adım 2–3 ~20 dk · Adım 4 ~10 dk · Adım 5 ~15 dk · Adım 6–7 ~20 dk · Adım 8 ~75 dk (çoğu bekleme) · Adım 9 ~10 dk · Adım 10 ~10 dk · Temizlik ~5 dk
- Süreler tahminidir.

## Ön Koşullar

- [ ] LAB-18-08 tamamlandı veya en az okundu (karşılaştırma bu labın konusu).
- [ ] Red Hat hesabı; Hybrid Cloud Console'a giriş yapabiliyorsunuz (<https://console.redhat.com>). Hesabınızda iki adımlı doğrulama önerilir.
- [ ] OpenShift aboneliği veya deneme süresi (ENV-08 Faz C.3). Assisted Installer SaaS'ın ücret durumu **doğrulanmalı**; konsol bir ücret veya abonelik onayı isterse durun ve sahibin onayını alın.
- [ ] Helper hazır (LAB-18-02..04, 06). Kullanıcı tarafından yönetilen ağ (V2) seçecekseniz HAProxy ve DNS olduğu gibi kullanılır; cluster tarafından yönetilen ağ (V1) seçecekseniz DNS'i VIP'lere çevirmeniz gerekir (Adım 7).
- [ ] Makine ağından internete çıkış var (ENV-07: libvirt NAT; ENV-08: kurum ağı/vekil — vekil gerekiyorsa adresi ve izin listesi hazır).
- [ ] Bu makinelerde başka bir cluster yok (LAB-18-08/09 cluster'ı aynı makinelerdeyse önce söküm).
- [ ] SSH genel anahtarınız (`~/.ssh/ocp-lab.pub`) elinizin altında.

**Ön kontrol (helper'da):**

```bash
REPO=~/openshift
dig +short quay.io @192.168.100.10
curl -sI https://console.redhat.com | head -n 1
"$REPO/scripts/m18/verify-dns.sh" --topology ha
```

**Açıklama:**

- `dig +short quay.io @192.168.100.10`: Helper DNS'inin genel adları çözdüğünü (özyineleme) gösterir; makineler image'ları ada göre çeker.
- `curl -sI https://console.redhat.com`: Helper'dan Red Hat SaaS uç noktasına HTTPS ile ulaşılabildiğini kaba bir şekilde gösterir (`HTTP/2 200` veya bir yönlendirme kodu beklenir). Makinelerin ulaşması gereken adreslerin tamamı bu değildir.
- `verify-dns.sh --topology ha`: LAB-18-02'deki DNS kontrolü.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| Tarayıcı + Red Hat hesabı (Adım 1–4) | DOCUMENTED | Kurulum başlatılmaz; yalnızca tanım ve keşif imajı |
| ENV-08 | DOCUMENTED | İnternet çıkışı zorunlu. Donanım henüz kurulmadı |
| `ENV-07 (tek host)` | DOCUMENTED | **Deneysel**; bulut host'ta iç içe sanallaştırma: **deneysel — desteklenmiyor**. libvirt ağında DHCP yok: statik ağ yapılandırması zorunlu (Adım 3) |
| Bağlantısız ortam | Uygulanmaz | SaaS internete bağlıdır |

**4.22 ↔ 5.0:** Açık kaynak `assisted-service` deposunun varsayılan release listesi 2026-12-07 itibarıyla 4.22.24 ve 5.0.3'ü içeriyor (x86_64'te varsayılan 5.0.3). Bu, servisin iki sürümü tanıdığını gösterir; ancak Hybrid Cloud Console'daki SaaS'ın 5.0'ı sunduğu **doğrulanmalı** (konsoldaki sürüm listesine bakın). Akış iki sürümde aynıdır.

## Senaryo

LAB-18-08'deki lojistik firmasının ikinci veri merkezi internete bağlı ve oradaki ekip komut satırı yerine web arayüzü istiyor. Aynı helper ve aynı IP planıyla bu kez Assisted Installer'ı kullanacak, kurulumun her kararını LAB-18-08'dekiyle eşleyecek ve yönetime "hangi veri merkezinde hangi yöntem" önerisini kanıtla sunacaksınız.

```mermaid
flowchart LR
    C["Adım 2<br/>Cluster tanımı<br/>(konsol)"] --> N["Adım 3<br/>Statik ağ<br/>(NMState, MAC)"]
    N --> I["Adım 4<br/>Keşif ISO'su"]
    I --> B["Adım 5<br/>Makineleri açma"]
    B --> H["Adım 6<br/>Host envanteri,<br/>doğrulamalar, roller"]
    H --> NW["Adım 7<br/>Ağ modeli:<br/>VIP ↔ harici LB"]
    NW --> K["Adım 8<br/>Kurulum"]
    K --> V["Adım 9–10<br/>Erişim, doğrulama,<br/>karşılaştırma"]
```

## Adımlar

### Adım 1 — Kararları eşleyin: Agent-based ↔ Assisted

`~/m18/lab-18-10/esleme.md` dosyasına aşağıdaki tabloyu kopyalayın; sağ sütunu lab boyunca doldurun.

| Karar | Agent-based Installer (LAB-18-08) | Assisted Installer (bu lab) |
|---|---|---|
| Cluster adı, temel alan | `install-config.yaml`: `metadata.name`, `baseDomain` | Cluster ayrıntıları ekranı |
| Sürüm | Kullandığınız `openshift-install` programının sürümü | Konsoldaki sürüm listesi |
| Pull secret | `install-config.yaml` (sizin yerleştirdiğiniz) | Hesabınızdan otomatik |
| Node ağı (statik IP) | `agent-config.yaml` → `hosts[].networkConfig` | Keşif imajına gömülen statik ağ yapılandırması |
| Makine ↔ kayıt eşleşmesi | MAC (`interfaces[].macAddress`) | MAC (statik ağ yapılandırmasındaki eşleme) |
| Rol | `hosts[].role` | Host envanterinde rol atama (otomatik veya elle) |
| Kurulum diski | `rootDeviceHints` | Host başına disk seçimi |
| Yük dengeleme | `platform: none` (V2) veya `baremetal` + VIP (V1) | Kullanıcı tarafından yönetilen ağ ↔ cluster tarafından yönetilen ağ |
| Kurulumu kim yönetir | Rendezvous host'taki geçici Assisted Service | Buluttaki Assisted Service |
| İzleme | `openshift-install agent wait-for …` | Konsoldaki ilerleme ve olaylar |
| `kubeconfig` | `auth/kubeconfig` (yerel) | Konsoldan indirme |

**Açıklama:** Agent-based Installer, Assisted Installer'ın servisini rendezvous host üzerinde **yerel ve geçici** olarak çalıştırır. Bu yüzden iki yolun kavramları neredeyse birebir örtüşür; fark, servisin nerede çalıştığı ve kararları dosyayla mı arayüzle mi verdiğinizdir.

### Adım 2 — Cluster tanımını oluşturun

Tarayıcıda Hybrid Cloud Console'a girin ve Assisted Installer'ın yeni cluster sayfasını açın:

```text
https://console.redhat.com/openshift/assisted-installer/clusters/~new
```

**Açıklama:** Bu adres resmî belgede verilen Assisted Installer giriş adresidir. Konsol menüsünde aynı sayfaya genellikle *OpenShift → Clusters → Create cluster → Datacenter → Bare Metal (x86_64) → Interactive* yoluyla gelinir (menü yolu **doğrulanmalı**).

İlk ekranda (beklenen alan adları, **doğrulanmalı**) şunları girin:

| Alan | Değer | Not |
|---|---|---|
| *Cluster name* | `ocp` | DNS kayıtlarınızdaki cluster adı |
| *Base domain* | `lab.example.com` | DNS bölgeniz |
| *OpenShift version* | `5.0.x` veya `4.22.x` | Listede gördüğünüz sürümü `esleme.md`'ye yazın |
| *CPU architecture* | `x86_64` | |
| *Control plane nodes* (varsa) | `3` | Sürüme göre bu alan olmayabilir |
| *Hosts' network configuration* | **Static IP, bridges, and bonds** | `ENV-07`'de DHCP yoktur; ENV-08'de statik IP planı kullanıyoruz |

Pull secret alanı hesabınızdan doldurulur; içeriğini görüntülemeyin. Bir sonraki ekrana geçin.

**Doğrulama:** Konsoldaki cluster listesinde `ocp` adlı, durumu "taslak" benzeri (ör. *Draft*) bir kayıt görünür. Bu kayıt henüz hiçbir şey kurmaz.

> **Not:** Aynı adla birden fazla taslak oluşturabilirsiniz; karışıklık olmaması için denemeden önce eskileri silin.

### Adım 3 — Statik ağ yapılandırmasını girin

DHCP olmayan bir ağda keşif imajıyla açılan makinenin ağa çıkabilmesi için IP bilgisini imaja gömmeniz gerekir. Konsol bunun için host başına bir form veya YAML görünümü sunar (beklenen adlar: *Form view* / *YAML view*, **doğrulanmalı**). YAML görünümü, LAB-18-08'deki `networkConfig` bloklarını yeniden kullanmanızı sağlar.

Helper'da `master0` bloğunu görün:

```bash
cd "$REPO/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-08"
awk '/hostname: master0/{f=1} f&&/networkConfig:/{p=1;next} p&&/^  - hostname:/{exit} p' agent-config.ha.yaml
```

**Açıklama:** `awk` betiği `master0` kaydını bulur, `networkConfig:` satırından sonrasını bir sonraki host kaydına (`  - hostname:`) kadar yazar. Çıktı, konsolun YAML görünümüne yapıştıracağınız NMState içeriğidir; girinti konsolda düzeltilmelidir (en soldaki girinti kaldırılır). Diğer host'lar için `master0`'ı `master1`, `master2`, `worker0`, `worker1` ile değiştirin.

**Örnek çıktı (repodaki dosyadan, kısaltılmış):**

```text
      interfaces:
        - name: enp1s0
          type: ethernet
          state: up
          mac-address: "52:54:00:00:64:11"
          ipv4:
            enabled: true
            dhcp: false
            address:
              - ip: 192.168.100.11
                prefix-length: 24
          ...
      dns-resolver:
        config:
          server:
            - 192.168.100.10
      routes:
        config:
          - destination: 0.0.0.0/0
            next-hop-address: 192.168.100.1
            next-hop-interface: enp1s0
            table-id: 254
```

Konsolda her host için:

1. NMState YAML'ını yapıştırın.
2. **MAC ↔ arayüz eşlemesini** girin: MAC `52:54:00:00:64:11` → arayüz `enp1s0` (diğer host'lar için kendi MAC'leri). Bu, Agent-based'deki `interfaces[].macAddress` + `name` çiftinin karşılığıdır.
3. Beş host için tekrarlayın.

> **İpucu:** Konsol, NMState sözdizimini doğrulayıp hatalı satırı gösterebilir. Hata alırsanız önce girintiye bakın; YAML'da sekme (tab) kullanmayın.

**Doğrulama:** Statik ağ ekranında beş host yapılandırması, her birinde bir MAC eşlemesi var. `esleme.md`'ye bu ekranın gerçek adını ve form/YAML seçeneğinin nasıl göründüğünü yazın.

Operatör seçimi ekranı gelirse hiçbir ek Operator seçmeden geçin (kurulum süresini ve kaynak gereksinimini artırır).

### Adım 4 — Keşif imajını üretin ve indirin

Host keşfi ekranında (beklenen ad: *Host discovery*) *Add hosts* benzeri düğmeyle imaj seçeneklerini açın (**doğrulanmalı**):

| Seçenek | Değer | Açıklama |
|---|---|---|
| İmaj türü | *Full image file* | Bütün içerik ISO'dadır; makinenin açılışta ayrıca indirme yapması gerekmez. *Minimal image file* daha küçüktür ama açılışta kök dosya sistemini internetten indirir |
| SSH public key | `~/.ssh/ocp-lab.pub` içeriği | Keşif sırasında ve kurulumdan sonra `core` kullanıcısıyla girmek için. **Genel** anahtar |
| Vekil (proxy) | Yalnızca ENV-08'de gerekiyorsa | |

İmajı üretin. Konsol size bir indirme bağlantısı ve hazır bir `wget` komutu gösterir. **Bu bağlantı kimlik bilgisi taşır**; ekran paylaşırken göstermeyin, not dosyasına yazmayın.

İmajı helper'a indirin (komutu konsoldan kopyalayın; aşağıdaki yalnızca biçimdir):

```bash
mkdir -p ~/ocp-install/assisted && chmod 700 ~/ocp-install/assisted
cd ~/ocp-install/assisted
wget -O discovery.iso '<KONSOLDAKI_INDIRME_ADRESI>'
chmod 600 discovery.iso
ls -lh discovery.iso
```

**Açıklama:**

- `wget -O discovery.iso '…'`: Dosyayı `discovery.iso` adıyla kaydeder. Adresi tek tırnak içine alın; içindeki `&` ve `?` karakterleri kabuk tarafından yorumlanmasın.
- `chmod 600`: ISO'yu yalnızca siz okuyabilirsiniz.
- Bu komut kabuk geçmişinize indirme adresini yazar. Bitince `history -d $(history 1 | awk '{print $1}')` ile o satırı silebilir veya komutu başına bir boşluk koyarak çalıştırabilirsiniz (`HISTCONTROL=ignorespace` ayarlıysa; ayarı `echo $HISTCONTROL` ile görün).

**Örnek çıktı:**

```text
-rw-------. 1 <KULLANICI> <KULLANICI> 1.2G Dec  8 14:02 discovery.iso
```

Boyut örnektir.

> **Not — Sınıfta konsol turu burada biter.** Donanımı olmayan öğrenciler Adım 6–8'i eğitmenin ekranından veya kayıtlı kanıttan izler. Taslak cluster'ı silmek için Temizlik bölümüne geçin.

### Adım 5 — Makineleri keşif imajıyla açın

Beş makineyi (3 + 2) keşif imajıyla açın. Agent-based'den farklı olarak burada açılış sırası önemsizdir: bütün makineler buluttaki servise kaydolur.

**`ENV-07 (tek host)`** (host'ta):

```bash
scp -i ~/.ssh/ocp-lab cloud-user@192.168.100.10:ocp-install/assisted/discovery.iso ~/ocp-discovery.iso
sudo mv ~/ocp-discovery.iso /var/lib/libvirt/images/ocp-discovery.iso
sudo restorecon -v /var/lib/libvirt/images/ocp-discovery.iso
```

Ardından LAB-18-08 Adım 6a'daki `NODES` listesi ve `while … virt-install …` döngüsünü, ISO yolunu `/var/lib/libvirt/images/ocp-discovery.iso` olarak değiştirerek çalıştırın. MAC'ler, Adım 3'te konsola girdiğiniz eşlemeyle **aynı** olmalıdır.

**ENV-08:** ISO'yu helper'ın httpd dizinine koyup BMC sanal medyası olarak takın (LAB-18-08 Adım 6b; dosya adı `discovery.iso`) ve beş sunucuyu açın.

**Doğrulama:** Birkaç dakika içinde konsoldaki host listesinde makineler görünmeye başlar.

### Adım 6 — Host envanterini ve ön doğrulamaları okuyun; rolleri atayın

Host listesinde her makine için şu bilgiler görünür (beklenen sütunlar, **doğrulanmalı**): host adı, rol, durum, keşif zamanı, CPU çekirdeği, bellek, disk.

**Host durumları:** Açık kaynak `assisted-service` deposundaki host durum makinesine göre bir host şu durumlardan geçer: `discovering` (bilgi toplanıyor) → `known` (gereksinimler sağlanıyor; arayüzde genellikle *Ready*) veya `insufficient` (asgari gereksinim sağlanmıyor; arayüzde *Insufficient*) veya `pending-for-input` (sizden bilgi bekleniyor). Üç dakika boyunca haber alınamayan host `disconnected` olur. Kurulum sırasında `installing` → `installing-in-progress` → `installed`; yanlış önyükleme sırasında `installing-pending-user-action`.

**Ön doğrulamalar:** Assisted Service her host'u donanım ve ağ açısından sınar. `assisted-service` deposundaki varsayılan donanım gereksinimleri (2026-12-07): control plane 4 çekirdek / 16 GiB / 100 GB disk, worker 2 / 8 GiB / 100 GB; disk yazma gecikmesi eşiği 10 ms. Bir host'un neden `Insufficient` olduğunu, host satırını genişletip doğrulama listesini okuyarak bulursunuz.

**Rolleri atayın:**

| Host adı | Rol |
|---|---|
| `master0`, `master1`, `master2` | Control plane |
| `worker0`, `worker1` | Worker |

**Açıklama:**

- Host adı, makinenin PTR kaydından (LAB-18-02) gelir. `localhost` veya beklenmeyen bir ad görürseniz ters DNS'i kontrol edin; konsol üzerinden ad değiştirmek de mümkündür ama kalıcı çözüm DNS'tir.
- Otomatik rol atama seçeneği varsa kullanmayın; hangi makinenin hangi rolü alacağı **sizin planınızdır**.
- Her host için kurulum diskini kontrol edin (beklenen ekran: *Storage*). Sanal makinede 120 GiB'lık `vda`; ISO sürücüsü kurulum diski olmamalıdır.

**Doğrulama:** Beş host'un hepsi *Ready* (veya `known`); rol sayıları 3 + 2. `esleme.md`'ye bir host'un doğrulama listesindeki başlıkları (ör. CPU, bellek, disk, NTP, ağ) kendi ekranınızdan kopyalayın.

> **İpucu — Bilerek bir hata üretin (isteğe bağlı, ENV-07):** Bir worker'ı 4 GiB bellekle açarsanız `Insufficient` görmeniz beklenir. Doğrulama iletisini okuyup kaydedin, makineyi kapatıp belleği `sudo virsh setmaxmem ocp-worker1 16G --config` ve `sudo virsh setmem ocp-worker1 16G --config` ile artırın, yeniden açın. Bu deney planlı kurulumu geciktirir; zamanınız varsa yapın.

### Adım 7 — Ağ modelini seçin

Ağ ekranında (beklenen ad: *Networking*) iki yol vardır:

| Seçenek (beklenen ad) | Ne demek | Helper'da gereken |
|---|---|---|
| *Cluster-Managed Networking* | Cluster, API ve Ingress için iki sanal IP'yi (VIP) kendisi taşır; harici yük dengeleyici gerekmez. LAB-18-08'deki V1'in karşılığı | DNS: `api`, `api-int` → `192.168.100.5`; `*.apps` → `192.168.100.7` (`forward.zone`/`reverse.zone` içindeki V1 blokları). Helper HAProxy durdurulur |
| *User-Managed Networking* | Yük dengeleyiciyi siz sağlarsınız. LAB-18-08'deki V2'nin karşılığı | Helper DNS ve HAProxy olduğu gibi |

**Kursun önerisi:** *User-Managed Networking* (V2). Helper'ınız zaten hazırdır ve sonuç LAB-18-08 ile doğrudan karşılaştırılabilir. Çok node'lu kurulumda kullanıcı tarafından yönetilen ağın konsolda sunulduğu **doğrulanmalı**; sunulmuyorsa *Cluster-Managed Networking* seçin ve DNS'i V1'e çevirin:

```bash
sudo cp -a /var/named/lab.example.com.zone /var/named/lab.example.com.zone.v2
sudo cp -a /var/named/100.168.192.in-addr.arpa.zone /var/named/100.168.192.in-addr.arpa.zone.v2
sudo vi /var/named/lab.example.com.zone /var/named/100.168.192.in-addr.arpa.zone
```

**Açıklama:** Önce iki bölge dosyasının V2 yedeğini alırsınız. Sonra `vi` ile ileri bölgedeki üç uç nokta kaydını V1 bloğundaki değerlerle değiştirir, ters bölgede `api`/`api-int` PTR'larını `10`'dan `5`'e taşırsınız (dosyalardaki V1 yorumları tam olarak bunu gösterir). Her iki dosyada seri numarasını artırın; `vi` yerine elle hesap yapmamak için LAB-18-12 Adım 2'deki `OLD + 1` döngüsünü kullanabilirsiniz. Ardından:

```bash
sudo named-checkzone lab.example.com /var/named/lab.example.com.zone
sudo named-checkzone 100.168.192.in-addr.arpa /var/named/100.168.192.in-addr.arpa.zone
sudo rndc reload
sudo systemctl stop haproxy
dig +short api.ocp.lab.example.com @192.168.100.10
```

**Açıklama:** `named-checkzone` bölge dosyasının sözdizimini ve kayıtlarını sınar (`OK` beklenir); `rndc reload` named'i yeniden başlatmadan bölgeleri yükler; HAProxy V1'de veri yolunda olmadığı ve VIP adresleriyle çakışmasın diye durdurulur (helper zaten başka bir adreste olduğu için çakışmaz, ama karışıklığı önler); son `dig` `192.168.100.5` döndürmelidir.

Diğer ağ alanları:

- *Machine network*: Konsol host'ların adreslerinden `192.168.100.0/24`'ü bulur.
- *Cluster network* / *Service network*: Varsayılanlar (`10.128.0.0/14`, `172.30.0.0/16`) LAB-18-08 ile aynıdır; değiştirmeyin.
- *API IP* / *Ingress IP* (yalnızca cluster tarafından yönetilen ağda): `192.168.100.5` ve `192.168.100.7`.

**Doğrulama:** Ağ ekranı hatasız; host'lar hâlâ *Ready*. Seçtiğiniz modeli ve gerekçesini `esleme.md`'ye yazın.

### Adım 8 — Kurulumu başlatın ve izleyin

Özet ekranında (beklenen ad: *Review and create*) bütün kararları LAB-18-08 planınızla son kez karşılaştırın ve kurulumu başlatın (*Install cluster*).

**Konsolda izleyin:**

- Her host için ilerleme çubuğu ve aşama adı (diske yazma, yeniden başlama, yapılandırma, katılma).
- *Events* (olaylar) listesi: Agent-based'deki `wait-for` günlüğünün karşılığı. Bir hata olursa ilk bakılacak yer burasıdır.
- Kurulum sırasında bir host'a, Agent-based'deki rendezvous host gibi geçici bootstrap rolü verilir; konsolda bunun nasıl gösterildiğini gözleyin ve not edin.

**Helper'da** (V2 seçtiyseniz) HAProxy arka uçlarını izleyin:

```bash
watch -n 10 "curl -s 'http://127.0.0.1:9000/stats;csv' | cut -d, -f1,2,18"
```

> **Uyarı — Önyükleme sırası:** Makine diske yazıp yeniden başladığında yine keşif ISO'sundan açılırsa host `installing-pending-user-action` (yanlış önyükleme sırası) durumuna düşer. ENV-07'deki `--boot hd,cdrom` bunu önler; ENV-08'de ISO'yu "tek seferlik" önyükleme olarak takın veya host yeniden başlarken sanal medyayı çıkarın.

**Beklerken:** `esleme.md`'deki karşılaştırma tablosunu tamamlayın (Adım 10).

### Adım 9 — Erişim bilgilerini alın ve doğrulayın

Kurulum bitince cluster sayfasında (beklenen öğeler, **doğrulanmalı**) Web Console adresi, `kubeadmin` kullanıcı adı ve parolası (gizli, göster/kopyala düğmesiyle) ve `kubeconfig` indirme bağlantısı görünür.

- Parolayı ekrana açmadan doğrudan parola yöneticinize kopyalayın.
- `kubeconfig` dosyasını tarayıcıdan indirip helper'a aktarın:

```bash
mkdir -p ~/ocp-install/assisted/auth && chmod 700 ~/ocp-install/assisted/auth
mv ~/kubeconfig ~/ocp-install/assisted/auth/kubeconfig
chmod 600 ~/ocp-install/assisted/auth/kubeconfig
export KUBECONFIG=~/ocp-install/assisted/auth/kubeconfig
oc get nodes
"$REPO/scripts/m18/cluster-validate.sh" --masters 3 --workers 2
```

**Açıklama:**

- `mv ~/kubeconfig …`: Dosyayı tarayıcıdan helper'ın ev dizinine nasıl aktardığınıza göre (ör. `scp`) kaynak yolu değişir. Dosya adı da indirmede farklı olabilir; `ls -t ~ | head` ile bakın.
- `cluster-validate.sh --masters 3 --workers 2`: LAB-18-08'deki doğrulamanın aynısı; iki yolun sonucunun aynı olduğunu bu çıktı kanıtlar.

**Doğrulama:** `0 failed`; Web Console'a `kubeadmin` ile giriş yapıldı.

> **Not — İkinci gün (day 2):** Assisted Installer ile kurulan cluster'a sonradan worker eklemek için resmî belge üç yol sayar: Hybrid Cloud Console, Assisted Installer REST API veya ISO + Ignition ile elle ekleme. Kursun genel yolu (`oc adm node-image create`) LAB-18-12'dedir ve kurulum yönteminden bağımsız çalışır.

### Adım 10 — İki yolu karşılaştırın

`~/m18/lab-18-10/karsilastirma.md` dosyasına aşağıdaki tabloyu kendi deneyiminizle doldurun ve senaryodaki iki veri merkezi için bir öneri yazın (`architecture.md` T6 ile karşılaştırın).

| Ölçüt | Agent-based Installer | Assisted Installer (SaaS) |
|---|---|---|
| İnternet gereksinimi | | |
| Tekrarlanabilirlik (aynı kurulumu yarın yeniden yapmak) | | |
| Sürüm kontrolüne alınabilirlik (dosyalar) | | |
| Ön doğrulamaların görünürlüğü | | |
| Hata ayıklama (günlüklere erişim) | | |
| Sırların konumu (pull secret, `kubeconfig`) | | |
| Otomasyona uygunluk (M27) | | |
| Öğrenme eğrisi | | |
| Bu labda harcadığınız toplam süre | | |

## Sonuç Doğrulaması

- [ ] `esleme.md` ve `karsilastirma.md` dolu ve sır içermiyor (indirme adresi, parola, pull secret yok).
- [ ] Konsoldaki cluster durumu "kuruldu" (*Installed*).
- [ ] `oc get nodes`: 5 node `Ready`; `cluster-validate.sh --masters 3 --workers 2` → `0 failed`.
- [ ] `kubeconfig` helper'da mod `600`; parola parola yöneticisinde.
- [ ] Keşif ISO'su helper'dan, ENV-07 host'undan ve httpd dizininden silindi (Temizlik).

## Sık Karşılaşılan Hatalar

| Belirti | Olası neden | Çözüm |
|---|---|---|
| Makine açıldı ama konsolda hiç görünmüyor | Statik ağ yapılandırmasındaki MAC, makinenin MAC'iyle aynı değil; internete çıkış yok; DNS özyinelemesi yok | `virsh domiflist`; makine konsolunda `ip -br addr`; helper'da `dig quay.io @192.168.100.10` |
| Host `Insufficient` | CPU/bellek/disk asgarinin altında; disk yavaş; NTP senkronize değil | Doğrulama listesini okuyun; kaynakları artırın; `verify-ntp.sh` |
| Host adı `localhost` | PTR kaydı yok veya yanlış | `verify-dns.sh`; LAB-18-02 |
| Host `disconnected` | Makine kapandı veya buluta erişimi kesildi | Makine konsolu; internet çıkışı; vekil ayarı |
| `installing-pending-user-action` | Makine yeniden başlarken yine ISO'dan açıldı | Önyükleme sırası disk önce; sanal medyayı çıkarın |
| Kurulum bitti, Console açılmıyor (V2) | HAProxy Ingress hedefleri veya `*.apps` | `verify-lb.sh --readyz` |
| Kurulum bitti, API'ye ulaşılmıyor (V1) | DNS hâlâ helper'ı gösteriyor; VIP adresi başka bir cihazda | `dig api.ocp.lab.example.com @192.168.100.10` → `.5`; `ping` ile adres çakışması (kurulumdan önce) |
| NMState YAML'ı konsolda reddediliyor | Girinti veya sekme karakteri | Boşlukla girintileyin; `awk` çıktısının en soldaki ortak girintisini kaldırın |

## Temizlik

**Cluster'ı tutacaksanız:** `kubeconfig` ve parola güvende; keşif ISO'sunu silin:

```bash
shred -u ~/ocp-install/assisted/discovery.iso
sudo rm -f /var/www/html/ocp/discovery.iso
```

ENV-07 host'unda: `sudo rm -f /var/lib/libvirt/images/ocp-discovery.iso` (önce sanal makinelerin CD sürücüsünden LAB-18-08 Adım 11'deki döngüyle çıkarın: çalışan makinede `virsh change-media … --eject --live --config`, kapalı makinede yalnızca `--config`. Yalnızca `--config` ile çıkarılan ISO çalışan makinede açık kalır ve silinen dosyanın disk alanı makine kapanana kadar geri gelmez).

**Yalnızca konsol turu yaptıysanız:** Konsoldaki taslak cluster'ı silin (cluster listesinde satırın menüsünden *Delete* benzeri seçenek; **doğrulanmalı**) ve indirdiğiniz ISO'yu `shred -u` ile silin.

**Tam söküm (yıkıcı):**

> **Uyarı — Yıkıcı adım:** Cluster geri alınamaz şekilde silinir.

1. Node'ları silin: LAB-18-08 Temizlik bölümündeki `virsh` döngüsü (ENV-07) veya ENV-08 Faz H.2.
2. Helper'da: `find ~/ocp-install/assisted -type f -exec shred -u {} +` ve `rm -rf ~/ocp-install/assisted`.
3. V1'e çevirdiyseniz DNS'i ve HAProxy'yi V2'ye döndürün:

```bash
sudo cp -a /var/named/lab.example.com.zone.v2 /var/named/lab.example.com.zone
sudo cp -a /var/named/100.168.192.in-addr.arpa.zone.v2 /var/named/100.168.192.in-addr.arpa.zone
for Z in lab.example.com 100.168.192.in-addr.arpa; do
  F="/var/named/${Z}.zone"
  LIVE="$(dig +short SOA "$Z" @192.168.100.10 | awk '{print $3}')"; NEW=$((LIVE + 1))
  OLD="$(sudo awk '/; serial/ {print $1}' "$F")"
  sudo sed -i -E "s/^([[:space:]]+)${OLD}([[:space:]]+; serial)/\1${NEW}\2/" "$F"
done
sudo named-checkzone lab.example.com /var/named/lab.example.com.zone
sudo named-checkzone 100.168.192.in-addr.arpa /var/named/100.168.192.in-addr.arpa.zone
sudo rndc reload
sudo systemctl start haproxy
"$REPO/scripts/m18/preflight-baremetal.sh" --topology ha --variant haproxy
```

4. Hybrid Cloud Console'daki cluster listesinde cluster'ı arşivleyin veya silin (menü adı doğrulanmalı).

**Açıklama:** `.v2` yedeğindeki seri, V1 için yayınladığınız seriden küçüktür. Döngü, named'in yayınladığı seriyi (`dig +short SOA`, üçüncü alan) okur ve dosyaya onun bir fazlasını yazar (LAB-18-12 Temizlik ile aynı yöntem); ardından bölgeler sınanır ve yüklenir.

**Temizliği doğrulama:** `ls ~/ocp-install/` çıktısında `assisted` yok; ön kontrol V2 için `0 failed`; konsolda etkin bir `ocp` kaydı kalmadı.

## Challenge

1. **Bilerek yetersiz host:** Adım 6'daki ipucunu uygulayın (4 GiB bellekli worker). Konsolun gösterdiği doğrulama iletisini birebir kaydedin; Agent-based Installer'da aynı durumun nerede ve nasıl görüneceğini tahmin edin.
2. **Yöntem önerisi:** Senaryodaki firma için iki sayfalık bir öneri yazın: hangi veri merkezinde hangi yöntem, neden; her yöntemin kabul edilen riski; geçiş koşulu (ör. "internet bağlantısı kaldırılırsa…").
3. **Kurum içi Assisted:** Assisted Service'in SaaS dışında kurum içinde çalıştırılabildiğini (multicluster engine üzerinde) okuyun. Bu seçenek hangi sorunu çözer, hangi yeni ön koşulu getirir? (Kâğıt üzerinde; kaynaklarınızı yazın.)

**İpucu:** 1 için Agent-based Installer'da ön doğrulama sonuçlarını rendezvous host'taki servis toplar; `wait-for` günlüğüne ve `agent-gather` çıktısına bakılır. (Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Sınıf düzeni:** Adım 1–4 herkes tarafından kendi Red Hat hesabıyla yapılabilir (~40 dk); kurulum başlatılmaz. Eğitmen, varsa ENV-07/ENV-08 ortamında Adım 5–9'u gösterir. Konsol ekranları zaman içinde değişir; ders öncesi haftada turu bir kez yapıp ekran adlarını güncelleyin.
- **Bekleme yerleşimi:** S9 (Assisted Installer ve karşılaştırma) bu labın anlatımıdır; LAB-18-08 kurulumu beklenirken konsol turu demo olarak yapılabilir (`demo-script.md` Demo D).
- **Vurgulanacak noktalar:** (1) Agent-based, Assisted Service'in yerel ve geçici çalıştırılmasıdır; kavramlar aynı. (2) SaaS internet ister; bağlantısız ortamda elenir. (3) Statik ağ = keşif imajına gömülen NMState + MAC eşlemesi. (4) VIP ↔ harici yük dengeleyici kararı her iki yolda da sizindir. (5) İndirme adresi ve ISO sırdır.
- **Takılma noktaları:** Statik ağ YAML'ında girinti; MAC eşlemesinin unutulması; otomatik rol atamanın yanlış dağıtması; V1 seçip DNS'i çevirmemek; ENV-08'de ISO'nun takılı kalması.
- **Ücret ve abonelik:** Konsol bir ücret, abonelik veya deneme başlatma onayı isterse sınıfta durun; öğrencilerin kendi hesaplarında onay vermeleri kendi kararlarıdır.
- Zaman planı: `instructor/notes.md` S9.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08); cluster kurulumu provası yapılmadı |
| Tarih | 2026-12-08 |
| Ortam | — (hedef: ENV-08 veya `ENV-07 (tek host)` + Hybrid Cloud Console). Donanım henüz kurulmadı; konsol turu yapılmadı |
| Kanıt | — (`evidence/LAB-18-10/` henüz yok) |
| Statik kontrol | Giriş adresi (`/openshift/assisted-installer/clusters/~new`) openshift-docs `installing-on-prem-assisted.adoc` ile; host durumları, varsayılan donanım gereksinimleri ve release listesi açık kaynak `assisted-service` deposuyla; day-2 seçenekleri `post-install-adding-nodes-assisted.adoc` ile doğrulandı (4.22 ve 5.0 dallarında aynı) |
| Açık engeller (doğrulanmalı) | SaaS'ın 5.0 desteği ve ücret durumu; bütün ekran, düğme ve alan adları; menü yolu; statik ağ form/YAML görünümü; çok node'da kullanıcı tarafından yönetilen ağın sunulması; makinelerin erişmesi gereken uç noktalar; keşif ISO'sunun içeriği; taslak/kurulmuş cluster'ı silme/arşivleme menüsü; gerçek süreler |

## Kaynaklar

- Assisted Installer girişi: openshift-docs `installing/installing_on_prem_assisted/installing-on-prem-assisted.adoc` (`enterprise-5.0`) — <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/installing/installing_on_prem_assisted/installing-on-prem-assisted.adoc> — 2026-12-08
- Assisted Installer ile kurulmuş cluster'a node ekleme: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/post-install-adding-nodes-assisted.adoc> — 2026-12-08
- Assisted Service açık kaynak deposu (host durum makinesi `docs/HostStatus.dot`, bare metal rehberi `docs/user-guide/deploy-on-bare-metal.md`, varsayılanlar `data/`): <https://github.com/openshift/assisted-service> — 2026-12-08
- Assisted Installer ürün belgesi (otomatik erişime kapalı; elle doğrulanmalı): <https://access.redhat.com/documentation/en-us/assisted_installer_for_openshift_container_platform>
