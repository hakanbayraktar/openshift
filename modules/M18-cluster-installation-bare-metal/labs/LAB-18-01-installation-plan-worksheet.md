# LAB-18-01 — Kurulum Planı: Düğüm Envanteri, IP/DNS Planı ve Port Matrisi

Bu labda bare metal bir OpenShift kurulumunun planını çıkarırsınız: topolojiyi seçer, kaynak hesabını yapar, her makinenin envanterini (rol, ad, IP, MAC, kök disk) doldurur, ağ bloklarının çakışmadığını bir komutla kanıtlar, DNS kayıt listesini ve port matrisini yazar, sonunda planı modülün betiklerinin okuyacağı `cluster.env` dosyasına dökersiniz. Hiçbir sunucu açılmaz; pull secret gerekmez.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 |
| **Süre** | ~45 dk |
| **Uyumlu ortamlar** | Kâğıt / Markdown; komut adımları için herhangi bir Linux veya macOS (Python 3 ve `git` yeterli). Kursta `crc-host` |
| **Gerekli yetki** | Yok (normal kullanıcı). Cluster yetkisi gerekmez |
| **Öğrenci başına ortam** | Kendi defteri veya kendi makinesi |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Bir müşteri senaryosu için topoloji ve ağ varyantı **seçebilecek** ve gerekçelendirebileceksiniz.
- Resmî asgari değerlerden toplam kaynak ihtiyacını **hesaplayabileceksiniz**.
- Her node için kurulumda gereken envanter bilgisini (MAC, NIC adı, kalıcı kök disk) **listeleyebileceksiniz**.
- Makine, Pod, Service ve Podman ağlarının çakışmadığını **kanıtlayabileceksiniz**.
- Zorunlu DNS kayıtlarını ve port matrisini **yazabilecek**, planı `cluster.env` dosyasına **dökebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli çalışma sayfası
- **Dağılım:** Adım 1–2 (topoloji, kaynak) ~10 dk · Adım 3 (envanter) ~10 dk · Adım 4 (ağ blokları) ~5 dk · Adım 5–6 (DNS, port) ~10 dk · Adım 7 (`cluster.env`) ~5 dk · Doğrulama ve temizlik ~5 dk · Challenge (isteğe bağlı) ~20 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 3.1, 5.1, 5.2 ve 5.3 bölümlerini okudunuz.
- [ ] M16 README 5.5 (topolojiler) ve 5.6 (uç noktalar) bölümleri.
- [ ] Komut adımları için: `git` ve `python3` olan bir makine. Ön kontrol:

```bash
python3 --version
git --version
```

**Açıklama:** İki komut da sürümünü yazıyorsa yeterlidir. `python3` Adım 4'te ağ çakışmasını hesaplamak için, `git` Adım 3'te repoyu almak ve Adım 7'de `cluster.env` dosyasının git dışında kaldığını kontrol etmek için kullanılır. Kâğıt üzerinde çalışıyorsanız Adım 3'teki kontrolü, Adım 4'ü ve Adım 7'yi daha sonra bir makinede yapın.

**Örnek çıktı:**

```text
Python 3.12.x
git version 2.47.x
```

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| Kâğıt / Markdown | DOCUMENTED | Adım 3'teki dosya kontrolü, Adım 4 ve Adım 7 sonradan bir makinede yapılır |
| `crc-host` (GCP VM, RHEL 10.3) veya herhangi bir Linux | DOCUMENTED | Yok |
| macOS | DOCUMENTED | Aynı komutlar (Python 3 gerekir) |
| Developer Sandbox (`ENV-00`) | Uygulanmaz | Lab cluster kullanmaz |

## Senaryo

Kurgusal **Ege Tekstil** üretim planlama uygulamasını kendi veri merkezinde OpenShift'e taşımak istiyor. Elinizde beş fiziksel sunucu, bir RHEL 10 helper sanal makinesi, tek bir VLAN ve `192.168.100.0/24` adres bloğu var. Kurum DNS'i yok; helper DNS'i yetkili olacak. Node'lar internete doğrudan çıkabiliyor. Sizden kurulum gününden önce eksiksiz bir plan istendi.

Bu labın sonunda elinizde şunlar olacak: `~/m18/lab-18-01/plan.md` (doldurulmuş çalışma sayfası) ve repo kopyanızda `labs/files/common/cluster.env` (git tarafından izlenmeyen plan dosyası).

```mermaid
flowchart LR
    S["Senaryo"] --> T["1 Topoloji + ağ varyantı"]
    T --> R["2 Kaynak hesabı"]
    R --> I["3 Envanter<br/>MAC · NIC · disk"]
    I --> N["4 Ağ blokları<br/>çakışma testi"]
    N --> D["5 DNS kayıtları"]
    D --> P["6 Port matrisi"]
    P --> E["7 cluster.env"]
```

## Adımlar

### Adım 1 — Topoloji ve ağ varyantı

Çalışma dizinini ve plan dosyasını oluşturun:

```bash
mkdir -p ~/m18/lab-18-01
cd ~/m18/lab-18-01
printf '# Kurulum planı — Ege Tekstil\n\n' > plan.md
ls -l plan.md
```

**Açıklama:**

- `mkdir -p`: Dizini (gerekirse üst dizinleriyle) oluşturur; varsa hata vermez.
- `printf '…' > plan.md`: Dosyayı bir başlık satırıyla oluşturur. Bu labın bütün tablolarını bu dosyaya kopyalayıp dolduracaksınız. Kâğıt kullanıyorsanız aynı tabloları deftere çizin.

Aşağıdaki karar tablosunu `plan.md` dosyasına kopyalayıp doldurun:

| Karar | Seçenekler | Seçiminiz | Gerekçe (bir cümle) |
|---|---|---|---|
| Topoloji | SNO · compact 3 · HA 3 + 2 | | |
| Ağ varyantı | V1 VIP (`platform: baremetal`) · V2 HAProxy (`platform: none`) | | |
| Kurulum yöntemi | Agent-based · Assisted · UPI | | |
| OpenShift sürümü | 4.22.24 · 5.0.3 | | |
| IP ataması | Statik (NMState) · DHCP rezervasyonu | | |

> **İpucu:** Beş sunucu ve "yüksek erişilebilirlik isteniyor" ifadesi HA 3 + 2'yi; "helper'ı gerçekten kullanmak, her ortamda prova etmek" V2'yi; "internet var ama tekrarlanabilir kurulum isteniyor" Agent-based'i gösterir (README 5.3, 5.9). Başka bir seçim yaparsanız gerekçesini yazın; tek doğru yanıt yoktur.

### Adım 2 — Kaynak hesabı

Resmî asgari değerler (`installation-minimum-resource-requirements.adoc`) ve Agent-based önerisi (`understanding-agent-install.adoc`):

| Rol | Asgari CPU / RAM / disk | ABI önerisi |
|---|---|---|
| Control plane | 4 / 16 GB / 100 GB | 8 / 16 GB / 120 GB |
| Compute | 2 / 8 GB / 100 GB | 8 / 16 GB / 120 GB (HA satırı) |

Seçtiğiniz topoloji için toplamı hesaplayıp tabloya yazın:

| | vCPU | RAM | Disk |
|---|---|---|---|
| Control plane toplamı (asgari) | 3 × 4 = | 3 × 16 = | 3 × 100 = |
| Compute toplamı (asgari) | | | |
| **Cluster toplamı (asgari)** | | | |
| Cluster toplamı (ABI önerisi) | | | |
| Helper (kurs tahmini: 2 / 4 GB / 50 GB) | 2 | 4 | 50 |

**Doğrulama:** HA 3 + 2 için asgari toplam **16 vCPU, 64 GB RAM, 500 GB disk**; ABI önerisiyle **40 vCPU, 80 GB, 600 GB** olmalıdır (README 5.1). Compact için 12 / 48 / 300 ve 24 / 48 / 360.

> **Not:** Bare metal'de 1 CPU, SMT (Hyper-Threading) kapalıyken bir fiziksel çekirdektir. SMT açıkken `iş parçacığı × çekirdek × soket` hesabı yapılır (ENV-08 Faz A.1). etcd diski SSD/NVMe olmalı (p99 fsync ≤ 10 ms).

### Adım 3 — Düğüm envanteri

Her makine için bir satır. Ege Tekstil sunucularının MAC ve disk bilgileri sunucu etiketlerinden ve BMC envanterinden alınır; bu labda kursun örnek planını kullanın (sanal makine değerleri), fiziksel sahada kendi değerlerinizi yazarsınız.

Kursun boş bir çalışma sayfası da vardır: [`labs/files/common/inventory-worksheet.md`](files/common/inventory-worksheet.md). Cluster kimliği, düğüm envanteri, ağ blokları, DNS kayıtları ve helper servisleri tabloları orada örnek planla birlikte durur; kendi değerleriniz için boş sütunlar ve satırlar vardır. İsterseniz `plan.md` yerine bu dosyanın bir kopyasını doldurun (repo dışında: `cp ~/openshift/modules/M18-cluster-installation-bare-metal/labs/files/common/inventory-worksheet.md ~/m18/plan-worksheet.md`). Sayfaya parola, BMC kimlik bilgisi veya pull secret yazılmaz.

| Ad (FQDN) | Rol | IP | Kurulum NIC'inin MAC'i | RHCOS NIC adı | Kök disk (kalıcı tanım) | BMC |
|---|---|---|---|---|---|---|
| `helper.lab.example.com` | Helper | `192.168.100.10` | — | — | — | — |
| `master0.ocp.lab.example.com` | Control plane, **rendezvous** | `192.168.100.11` | `52:54:00:00:64:11` | `enp1s0` | `/dev/vda` | — |
| `master1.ocp.lab.example.com` | Control plane | `192.168.100.12` | `52:54:00:00:64:12` | `enp1s0` | `/dev/vda` | — |
| `master2.ocp.lab.example.com` | Control plane | `192.168.100.13` | `52:54:00:00:64:13` | `enp1s0` | `/dev/vda` | — |
| `worker0.ocp.lab.example.com` | Compute | `192.168.100.21` | `52:54:00:00:64:21` | `enp1s0` | `/dev/vda` | — |
| `worker1.ocp.lab.example.com` | Compute | `192.168.100.22` | `52:54:00:00:64:22` | `enp1s0` | `/dev/vda` | — |

Değerler `labs/files/lab-18-08/agent-config.ha.yaml` dosyasıyla aynıdır. Kontrol edin:

```bash
cd ~
git clone https://github.com/hakanbayraktar/openshift.git ~/openshift 2>/dev/null || git -C ~/openshift pull --ff-only
grep -nE 'hostname:|macAddress:|deviceName:|- ip:' ~/openshift/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-08/agent-config.ha.yaml
```

**Açıklama:**

- `git clone … || git -C ~/openshift pull --ff-only`: Repo yoksa kopyalar; varsa yalnızca ileri sararak günceller (`--ff-only`, yerel değişikliklerinizi ezmez). `2>/dev/null`, "dizin zaten var" hata mesajını gizler.
- `grep -nE 'a|b|c'`: Dosyada bu kalıplardan birini içeren satırları satır numarasıyla (`-n`) gösterir. Her host için ad, `interfaces` tablosundaki MAC, kök disk ve IP görmelisiniz. Aynı MAC, `networkConfig` içinde `mac-address:` adıyla bir kez daha geçer; kalıp onu yakalamaz, isterseniz `grep -n 'mac-address'` ile ayrıca bakın.

**Örnek çıktı (ilk host; dosyanın 2026-12-08 tarihli hâlinden):**

```text
31:  - hostname: master0
35:        macAddress: "52:54:00:00:64:11"
37:      deviceName: /dev/vda
48:              - ip: 192.168.100.11
```

Satır numaraları dosya güncellenirse değişebilir.

> **Uyarı — Fiziksel sahada:** `/dev/vda` sanal makine diskidir. Fiziksel sunucuda `/dev/sda` gibi adlar açılıştan açılışa değişebilir; `/dev/disk/by-path/…`, seri numarası veya WWN kullanın (README 5.7). Yanlış kök disk seçimi veri diskini siler. MAC ve NIC adını öğrenme yöntemleri: ENV-08 Faz A.3 ve A.6.

### Adım 4 — Ağ blokları ve çakışma testi

Dört ağın birbiriyle çakışmaması gerekir: makine ağı, Pod ağı, Service ağı ve Agent-based kurulum sırasında kullanılan Podman varsayılan ağı. Planınızı tabloya yazın:

| Blok | Değer | Kural |
|---|---|---|
| Makine ağı (`machineNetwork`) | `192.168.100.0/24` | Bütün node IP'leri (ve V1'de VIP'ler) burada |
| Pod ağı (`clusterNetwork`) | `10.128.0.0/14`, `hostPrefix: 23` | Sahadaki hiçbir ağla çakışmaz |
| Service ağı (`serviceNetwork`) | `172.30.0.0/16` | Sahadaki hiçbir ağla çakışmaz |
| Podman varsayılan ağı | `10.88.0.0/16` | Makine ağı bununla çakışmaz (`agent-install-networking.adoc`) |
| Sahadaki diğer ağlar (ofis, VPN, depolama) | | Yukarıdakilerle çakışmaz |

Çakışmayı gözle değil, hesapla kontrol edin:

```bash
python3 - <<'EOF'
# Check that the planned networks do not overlap each other.
import ipaddress, itertools
nets = {
    "machine": "192.168.100.0/24",
    "cluster": "10.128.0.0/14",
    "service": "172.30.0.0/16",
    "podman":  "10.88.0.0/16",
}
ok = True
for (a, na), (b, nb) in itertools.combinations(nets.items(), 2):
    if ipaddress.ip_network(na).overlaps(ipaddress.ip_network(nb)):
        print(f"OVERLAP  {a} {na}  <->  {b} {nb}")
        ok = False
print("no overlap" if ok else "fix the plan")
pods = 2 ** (32 - 23) - 2
print(f"hostPrefix 23 -> {pods} pod IPs per node")
EOF
```

**Açıklama:**

- `python3 - <<'EOF' … EOF`: Python'a betiği standart girdiden verir (`-`); tırnaklı `'EOF'`, kabuğun betik içindeki `$` gibi karakterleri yorumlamasını engeller.
- `ipaddress.ip_network(…).overlaps(…)`: İki ağın ortak adresi olup olmadığını hesaplar.
- `itertools.combinations(…, 2)`: Her ağ çiftini bir kez karşılaştırır.
- Son satır, `hostPrefix: 23` ile her node'a düşen Pod adresi sayısını hesaplar (belgedeki formül: 2^(32 − 23) − 2).

**Örnek çıktı:**

```text
no overlap
hostPrefix 23 -> 510 pod IPs per node
```

Bu çıktı formülün kendisidir: 510 sayısı belgedeki örnekle aynıdır.

**Doğrulama:** Betikteki `"machine"` değerini geçici olarak `"10.88.10.0/24"` yapıp yeniden çalıştırın; `OVERLAP machine … <-> podman …` satırını görmelisiniz. Değeri geri alın. Sahanızdaki diğer ağları da `nets` sözlüğüne ekleyip deneyin.

### Adım 5 — DNS kayıt listesi

Zorunlu kayıtlar (`agent-install-dns-none.adoc`). Seçtiğiniz varyanta göre hedef sütununu doldurun:

| Kayıt | Tür | V2 hedefi | V1 hedefi | Sizin planınız |
|---|---|---|---|---|
| `api.ocp.lab.example.com` | A + PTR | `192.168.100.10` | `192.168.100.5` | |
| `api-int.ocp.lab.example.com` | A + PTR | `192.168.100.10` | `192.168.100.5` | |
| `*.apps.ocp.lab.example.com` | A (joker) | `192.168.100.10` | `192.168.100.7` | |
| `master0..2.ocp.lab.example.com` | A + PTR | `.11–.13` | `.11–.13` | |
| `worker0..1.ocp.lab.example.com` | A + PTR | `.21–.22` | `.21–.22` | |

Kayıtları kursun örnek bölge dosyasıyla karşılaştırın:

```bash
F=~/openshift/modules/M18-cluster-installation-bare-metal/labs/files
grep -E '^(api|api-int|\*\.apps|master|worker)[^ ]*\.ocp' "$F/lab-18-02/forward.zone"
grep -E 'PTR' "$F/lab-18-02/reverse.zone" | grep -v '^;'
```

**Açıklama:**

- `F=…`: Örnek dosyaların dizini; sonraki komutları kısaltır.
- İlk `grep`: İleri bölgede `ocp` cluster'ının uç nokta ve node satırlarını süzer (`\*\.apps`, `*` ve `.` karakterlerini kalıp içinde düz karakter yapar).
- İkinci `grep`: Ters bölgedeki PTR satırlarını alır; `grep -v '^;'` yorum satırlarını (V1 için hazır bekleyenler) çıkarır.

**Örnek çıktı (ilk komut, kısaltılmış):**

```text
api.ocp         IN  A   192.168.100.10
api-int.ocp     IN  A   192.168.100.10
*.apps.ocp      IN  A   192.168.100.10
master0.ocp     IN  A   192.168.100.11
...
```

**Doğrulama:** Tablonuzdaki her A kaydının (joker hariç) ters bölgede bir PTR karşılığı olmalı. `bootstrap` satırı yalnızca UPI içindir (LAB-18-14); Agent-based planınızda gerekmez.

### Adım 6 — Port matrisi

Güvenlik ekibine verilecek tablo. Kaynaklar: `agent-install-load-balancing-none.adoc`, `agent-install-networking.adoc`, `installation-network-user-infra.adoc` (ders notu `architecture.md` D11'de tam tablo).

| Kaynak → hedef | Port / protokol | Ne için | Ne zaman |
|---|---|---|---|
| İstemciler → helper (HAProxy) | 6443/TCP | API | Her zaman |
| Node'lar → helper (HAProxy) | 6443, 22623/TCP | API, machine config server | Her zaman |
| Bütün makineler → control plane | 6443/TCP | Kubernetes API (node'lar arası resmî tablo satırı) | Her zaman |
| İstemciler → helper (HAProxy) | 443, 80/TCP | Uygulamalar, Console | Her zaman |
| Node'lar → helper | 53/UDP+TCP, 123/UDP | DNS, NTP | Her zaman |
| Node'lar, BMC'ler → helper | 8080/TCP | ISO / Ignition / PXE dosyaları | Kurulumda |
| **Bütün host'lar → rendezvous host** | **8090/TCP** | Assisted Service API | **Yalnızca kurulumda** |
| Control plane ↔ control plane | 2379–2380/TCP | etcd | Her zaman |
| Bütün node'lar ↔ bütün node'lar | ICMP; 1936/TCP; 9000–9999/TCP+UDP; 10250–10259/TCP; 22623/TCP; 6081/UDP; 500, 4500/UDP ve ESP; 30000–32767/TCP+UDP | Erişilebilirlik, router metrikleri, host servisleri, kubelet ve control plane bileşenleri, MCS, Geneve overlay, IPsec, NodePort | Her zaman |
| Node'lar → internet | 443/TCP (`quay.io`, `registry.redhat.io` …) | İmaj çekme | Her zaman (bağlantılı kurulum) |

Bu tabloyu `plan.md`'ye kopyalayın ve kendi sahanız için bir sütun ekleyin: "Arada güvenlik duvarı var mı? Kural kimde?" Node'lar arası satır resmî tablonun özetidir. Güvenlik ekibine verilecek tam liste kursun port matrisi sayfasındadır: [`labs/files/common/port-matrix.md`](files/common/port-matrix.md). Sayfa her satırın yanında helper'da onu açan firewalld kuralını da gösterir (LAB-18-03) ve `architecture.md` D11'deki "Node'lar arası trafik" tablosuyla aynı kaynaklara dayanır.

> **Not:** 22623 yalnızca makine ağından erişilmelidir; dışarıya açılmaz. Lab tasarımında node'lar arasında filtre yoktur (aynı anahtar).

### Adım 7 — Planı `cluster.env` dosyasına yazın

Modülün bütün betikleri planı tek bir dosyadan okur. Örnek dosyayı kopyalayıp kendi değerlerinizle değiştirin:

```bash
cd ~/openshift/modules/M18-cluster-installation-bare-metal/labs/files/common
cp cluster.env.example cluster.env
grep -vE '^\s*(#|$)' cluster.env
git -C ~/openshift status --short
git -C ~/openshift check-ignore -v modules/M18-cluster-installation-bare-metal/labs/files/common/cluster.env
```

**Açıklama:**

- `cp cluster.env.example cluster.env`: Örneği çalışma kopyasına çevirir. Ege Tekstil senaryosunda örnek plan aynen kullanılabilir; kendi sahanızda IP'leri ve adları değiştirirsiniz (`vi cluster.env`).
- `grep -vE '^\s*(#|$)'`: Yorum ve boş satırları gizleyip yalnızca `KEY=VALUE` satırlarını gösterir.
- `git status --short`: `cluster.env` listede **görünmemelidir**.
- `git check-ignore -v`: Dosyanın hangi `.gitignore` kuralıyla dışarıda tutulduğunu yazar. Çıktı boşsa dosya izleniyor demektir: **durun** ve kuralı kontrol edin; gerçek IP planınız repoya girmemelidir.
- Dosya yalnızca okunur, betikler onu `source` ile çalıştırmaz (`lib-m18.sh`). İçine sır (parola, pull secret) yazılmaz.

**Örnek çıktı (`check-ignore` satırı):**

```text
.gitignore:57:cluster.env	modules/M18-cluster-installation-bare-metal/labs/files/common/cluster.env
```

Bu satır 2026-12-08 tarihinde reponun `.gitignore` dosyasına karşı `git check-ignore` ile alındı; satır numarası dosya değişirse değişir.

**Doğrulama:**

```bash
~/openshift/scripts/m18/verify-dns.sh --help | head -20
```

Beklenen: betiğin yardım metni ve `--env FILE` açıklamasında `common/cluster.env` dosyasının varsayılan sıradaki yeri. Betik henüz bir DNS sunucusu olmadığı için bu labda **çalıştırılmaz**; LAB-18-02'de çalıştıracaksınız.

## Sonuç Doğrulaması

- [ ] `plan.md` içinde beş karar, kaynak hesabı, envanter, ağ blokları, DNS listesi ve port matrisi var.
- [ ] Kaynak toplamı README 5.1'deki değerlerle tutuyor.
- [ ] Çakışma testi `no overlap` verdi; kasıtlı çakışma denemesi `OVERLAP` gösterdi.
- [ ] Her A kaydının (joker hariç) PTR karşılığı planlandı.
- [ ] `cluster.env` oluştu ve `git check-ignore` onu dışarıda tutulan dosya olarak gösteriyor.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Kaynak toplamı tutmuyor | Compute için control plane değerleri kullanıldı veya helper cluster'a eklendi | Rolleri ayrı hesaplayın; helper cluster toplamına girmez |
| `python3: command not found` | Python kurulu değil | Adım 4'ü kâğıt üzerinde yapın veya Python kurulu bir makinede çalıştırın |
| Adım 3'te repo güncellenmedi; `grep` eski değerleri gösteriyor | `git pull --ff-only` yerel değişiklik yüzünden reddetti (hata iletisi `2>/dev/null` ile değil, `pull` tarafından yazılır) | `git -C ~/openshift status` ile değişikliklerinize bakın |
| `git check-ignore` boş çıktı | `cluster.env` izleniyor | Dosyayı commit etmeyin; `.gitignore` kuralını kontrol edin ve sorunu eğitmene bildirin |
| PTR listesinde `api` ve `api-int` için ayrı IP'ler | V1 ve V2 karıştı | V2'de ikisi de helper adresine, V1'de API VIP'ine gider |
| Planda tek worker | "Bir worker yeter" varsayımı | UPI'de 1 worker desteklenmez; 0 (compact) veya en az 2. Agent-based belgesi compact için 0 veya 1 compute listeler, HA için 2 veya daha fazla worker önerir. Kuralın hangi yöntemin belgesinden geldiğini plana yazın |

## Temizlik

Bu lab yalnızca iki dosya üretti ve ikisi de sonraki lablarda kullanılır; **silmeyin**. Lab dizinini tamamen kaldırmak isterseniz:

```bash
rm -rf ~/m18/lab-18-01
```

**Açıklama:** `rm -rf`, dizini içeriğiyle birlikte siler. `cluster.env`'i silmeyin; LAB-18-02..06 onu okur. Silerseniz betikler `cluster.env.example`'a döner.

**Temizliği doğrulama:** `ls ~/m18/` çıktısında `lab-18-01` yok (sildiyseniz). Bu lab hiçbir servis veya cluster kaynağı oluşturmadı.

## Challenge

**Senaryo değişikliği:** Ege Tekstil'in güvenlik ekibi "helper tek arıza noktası olamaz" dedi ve satın alma yalnızca **üç** sunucu onayladı.

1. Topolojiyi ve ağ varyantını yeniden seçin; `install-config.yaml`'da değişecek alanları yazın.
2. DNS kayıt listesini yeni varyanta göre yeniden yazın (hangi kayıtlar kalkar, hangileri değişir?).
3. V1'de iki VIP'in hangi koşulları sağlaması gerekir? Adım 4'teki betiğe VIP'lerin makine ağında olduğunu kontrol eden iki satır ekleyin.
4. Yük dengeleyici olmadan bu topolojide Ingress trafiği hangi node'lara gider?

**İpucu 1:** `ipaddress.ip_address("192.168.100.5") in ipaddress.ip_network("192.168.100.0/24")`.
**İpucu 2:** README 5.3 ve 5.8; `labs/files/lab-18-09/install-config.compact.yaml` ve `lab-18-08/install-config.ha-vip.yaml` başlıklarındaki notlar.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–3 sınıfta tartışmalı yapılır (~20 dk); Adım 4–7 bireysel. Kâğıtla çalışan öğrenciler Adım 4 ve 7'yi LAB-18-02'nin başında yapabilir.
- **Canlı demo:** Adım 4'teki betiği yansıtın ve kasıtlı çakışmayı (`10.88.10.0/24`) sınıfla birlikte deneyin; "Podman ağı nereden çıktı?" sorusuyla README 5.4'e köprü kurun (Assisted Service rendezvous host'ta bir Podman pod'u olarak çalışır).
- **Vurgulanacak noktalar:** (1) MAC adresi, ISO ile host kaydını eşleştiren anahtardır. (2) PTR kayıtları host adını ve CSR'ları belirler. (3) 8090 yalnızca kurulumda, yalnızca rendezvous host'a. (4) Gerçek plan repoya girmez.
- **Sınıfa sorular:** "Compact'ta Ingress havuzu nereye gider?" · "Helper kapanırsa V2'de ne çalışmaz?" · "Kurumsal DNS'e kayıt talebi neden plan aşamasında açılır?"
- **Takılma noktaları:** Kaynak hesabında compute ile control plane değerlerini karıştırmak; V1/V2 DNS hedeflerini karıştırmak; `cluster.env`'in git tarafından izlenip izlenmediğini kontrol etmemek.
- **Sınıf ortamı:** Paylaşımlı makine kullanılıyorsa her öğrenci kendi ev dizininde çalışır; `cluster.env` öğrenci başına ayrıdır.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08); boş çalışma sayfası ve port matrisi `labs/files/common/` altında |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı) |
| Ürün sürümleri | OpenShift 4.22.24 ve 5.0.3 (plan değerleri sürümden bağımsız) |
| Kanıt | — (`evidence/LAB-18-01/` henüz yok) |
| Statik kontrol | Kaynak değerleri, DNS kayıtları, port tabloları ve Podman ağı kuralı 2026-12-08 tarihinde `openshift-docs` (`enterprise-4.22`, `enterprise-5.0`) kaynak dosyalarından doğrulandı. Örnek dosyalardaki değerler (`agent-config.ha.yaml`, `forward.zone`, `reverse.zone`, `cluster.env.example`) okunarak tablolarla karşılaştırıldı. Komutlar çalıştırılmadı. |
| Açık engeller | Reponun `.gitignore` dosyasında `cluster.env` kuralının bulunduğu gözlenmeli (`git check-ignore`) |

## Kaynaklar

- Asgari kaynaklar: `openshift-docs` → `modules/installation-minimum-resource-requirements.adoc` — `enterprise-4.22`, `enterprise-5.0`, 2026-12-08
- Agent-based önerilen kaynaklar, topolojiler: `modules/understanding-agent-install.adoc` — 2026-12-08
- Podman ağı ve 8090: `modules/agent-install-networking.adoc` — 2026-12-08
- DNS ve yük dengeleme (`platform: none`): `modules/agent-install-dns-none.adoc`, `modules/agent-install-load-balancing-none.adoc` — 2026-12-08
- Node'lar arası portlar: `modules/installation-network-user-infra.adoc` — 2026-12-08
- `hostPrefix` formülü: `modules/installation-bare-metal-agent-installer-config-yaml.adoc` — 2026-12-08
- Ortam kontrol listesi: [`environments/ENV-08-physical-bare-metal/README.md`](../../../environments/ENV-08-physical-bare-metal/README.md) Faz A–B
