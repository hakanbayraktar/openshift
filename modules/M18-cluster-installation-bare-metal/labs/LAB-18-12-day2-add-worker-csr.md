# LAB-18-12 — İkinci Gün (Day 2): Worker Ekleme ve CSR Onayı

Bu isteğe bağlı labda, kurulu ve çalışan bir cluster'a (LAB-18-08'deki 3 + 2) üçüncü bir worker eklersiniz: yeni node için DNS ve yük dengeleyici kayıtlarını hazırlar, `oc adm node-image create` ile o node'a özel bir ISO üretir, makineyi açar, katılımını `oc adm node-image monitor` ile izler ve sertifika imzalama isteklerini (CSR) kimden geldiklerini doğrulayarak onaylarsınız. Son olarak node'u güvenli biçimde cluster'dan çıkarıp ortamı eski hâline döndürürsünüz.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 |
| **Süre** | ~60 dk (bunun ~20 dakikası node katılım beklemesi; tahmin, ölçülmedi) |
| **Uyumlu ortamlar** | ENV-08 (+1 sunucu) · `ENV-07 (tek host)` (deneysel; host'ta bir sanal makinelik ek kaynak) |
| **Gerekli yetki** | cluster-admin (CSR onayı, node silme); helper'da `sudo` (DNS, HAProxy); ENV-07'de host'ta `sudo`; ENV-08'de BMC/konsol erişimi |
| **Öğrenci başına ortam** | Paylaşılamaz: kurulu bir çok node'lu cluster + bir ek makine. Sınıfta eğitmen gösterir |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu ve donanım:** Kurulu bir ENV-08 veya `ENV-07 (tek host)` cluster'ı ve bir ek makine ister; sahibi bu ortamı **henüz kurmadı**. Adım 1–4 (planlama, DNS ve HAProxy değişiklikleri, `nodes-config.yaml`) bugün herhangi bir RHEL 10 helper'da kâğıt üzerinde veya cluster'sız yapılabilir. Bütün çıktılar **örnek çıktıdır**.

## Amaç

Bu lab sonunda:

- Bir node eklemeden önce gereken altyapı değişikliklerini (IP, DNS A/PTR, Ingress yük dengeleyici) **planlayabilecek** ve **uygulayabileceksiniz**.
- `nodes-config.yaml` dosyasını **hazırlayabilecek** ve `oc adm node-image create` ile node'a özel ISO **üretebileceksiniz**.
- Node'un katılımını `oc adm node-image monitor` ile **izleyebileceksiniz**.
- İstemci ve sunucu CSR'larını kimden geldiklerini doğrulayarak, doğru sırayla **onaylayabileceksiniz**.
- Bir worker'ı cluster'dan güvenli biçimde **çıkarabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli, isteğe bağlı
- **Dağılım:** Ön kontrol ~3 dk · Adım 1 ~5 dk · Adım 2 ~8 dk · Adım 3 ~5 dk · Adım 4 ~5 dk · Adım 5 ~5 dk · Adım 6 ~5 dk · Adım 7–8 ~20 dk (çoğu bekleme) · Adım 9 ~4 dk · Temizlik ~10 dk
- Süreler tahminidir.

## Ön Koşullar

- [ ] LAB-18-08 tamamlandı: 3 + 2 cluster çalışıyor; LAB-18-11 ile doğrulandı (`cluster-validate.sh` → `0 failed`).
- [ ] LAB-18-11 Adım 5 okundu (CSR türleri ve onay kuralları).
- [ ] Ek makine: ENV-08'de bir sunucu (worker asgari 2 çekirdek / 8 GB / 100 GB); `ENV-07 (tek host)`'ta host'ta 4 vCPU / 16 GiB / 120 GiB'lık bir sanal makine için yer.
- [ ] Helper'da `oc` (cluster sürümüyle aynı) ve `rsync` kurulu; pull secret `~/pull-secret.txt` (mod `600`).

**Ön kontrol (helper'da):**

```bash
REPO=~/openshift
export KUBECONFIG=~/ocp-install/ocp/auth/kubeconfig
oc whoami --show-server
oc get nodes
command -v rsync
oc adm node-image create --help | head -n 20
```

**Açıklama:**

- `oc whoami --show-server`: Doğru cluster'a bağlı olduğunuzu doğrular.
- `oc get nodes`: Başlangıç durumu: 5 node, hepsi `Ready`.
- `command -v rsync`: Resmî belge `oc adm node-image create` için Rsync aracını ön koşul sayar. Yol yazmazsa `sudo dnf install rsync` (kurulum onayınızla).
- `oc adm node-image create --help`: Komutun bu `oc` sürümünde bulunduğunu ve seçeneklerini gösterir.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-08 + 1 sunucu | DOCUMENTED | Donanım henüz kurulmadı |
| `ENV-07 (tek host)` | DOCUMENTED | **Deneysel**; bulut host'ta iç içe sanallaştırma: **deneysel — desteklenmiyor**. Host'un HA boyutuna ek olarak bir worker kadar kaynak gerekir |
| Compact cluster (LAB-18-09) | DOCUMENTED | Çalışır; Ingress hedefleri farkı için LAB-18-09 Challenge 1 |
| SNO, OpenShift Local, Sandbox | Uygulanmaz | Bu labın kapsamı dışında (SNO'ya worker ekleme ayrı bir konudur) |

**Desteklenen platformlar:** Resmî belgeye göre bu yöntem `baremetal`, `vsphere`, `nutanix` ve `none` platformlarında desteklenir ve cluster'ın **nasıl kurulduğundan bağımsız** çalışır. 4.22 ve 5.0 belgeleri bu konuda aynıdır. Yeni node, cluster'ın kendi release'indeki RHCOS ile açılır (5.0'da RHCOS 10.2 tabanı).

## Senaryo

Lojistik firmasında kış kampanyası yaklaşıyor; iki worker yetmeyecek. Rafa bir sunucu daha takıldı. Sizden cluster'ı durdurmadan bu sunucuyu worker olarak eklemeniz, her adımı bir değişiklik kaydına yazmanız ve kampanya bitince sunucuyu yine kesintisiz çıkarabileceğinizi göstermeniz isteniyor.

```mermaid
sequenceDiagram
    participant H as Helper (siz)
    participant C as Cluster (API)
    participant N as worker2
    H->>H: Adım 2–3: DNS A/PTR, HAProxy 443/80
    H->>C: Adım 5: oc adm node-image create
    C-->>H: node.x86_64.iso
    H->>N: Adım 6: ISO ile açılış
    N->>C: İstemci CSR (node-bootstrapper)
    H->>C: Adım 8: inceleme + onay
    N->>C: Sunucu CSR (system:node:worker2)
    H->>C: Adım 8: inceleme + onay
    C-->>H: Adım 9: worker2 Ready
```

**Yeni node'un planı** (örnek değerler; kendi planınıza göre değiştirin):

| Alan | Değer |
|---|---|
| Ad | `worker2` → `worker2.ocp.lab.example.com` |
| IP | `192.168.100.23/24` |
| MAC | `52:54:00:00:64:23` |
| Kök disk | `/dev/vda` (ENV-07) / kalıcı disk yolu (ENV-08) |

## Adımlar

### Adım 1 — Adresin boş olduğunu doğrulayın

```bash
mkdir -p ~/m18/lab-18-12
ping -c 2 -W 1 192.168.100.23
dig +short worker2.ocp.lab.example.com @192.168.100.10
dig +short -x 192.168.100.23 @192.168.100.10
```

**Açıklama:**

- `ping -c 2 -W 1`: İki yankı isteği, her biri için 1 saniye bekleme. Yanıt **gelmemeli** (`100% packet loss`); gelirse adres başka bir cihazda kullanılıyordur.
- `dig +short …` ve `dig +short -x …`: Ad ve ters kayıt henüz yok; ikisi de boş çıktı vermeli.

**Doğrulama:** Üç komut da "boş" sonuç verdi. Değişiklik kaydınızı (`~/m18/lab-18-12/degisiklik.md`) başlatın: tarih, amaç, plan tablosu.

### Adım 2 — DNS: A ve PTR kayıtlarını ekleyin

PTR kaydı önemlidir: node adı ve CSR içindeki kimlik bununla tutarlı olmalıdır; `oc adm node-image monitor` ters DNS kaydı yoksa bekleyen CSR kontrollerini atlar.

```bash
sudo cp -a /var/named/lab.example.com.zone /var/named/lab.example.com.zone.before-worker2
sudo cp -a /var/named/100.168.192.in-addr.arpa.zone /var/named/100.168.192.in-addr.arpa.zone.before-worker2
echo 'worker2.ocp     IN  A   192.168.100.23' | sudo tee -a /var/named/lab.example.com.zone
echo '23      IN  PTR worker2.ocp.lab.example.com.' | sudo tee -a /var/named/100.168.192.in-addr.arpa.zone
grep -n 'serial' /var/named/lab.example.com.zone /var/named/100.168.192.in-addr.arpa.zone
```

**Açıklama:**

- `cp -a … .before-worker2`: Geri dönüş için yedek.
- `echo … | sudo tee -a DOSYA`: Satırı dosyanın sonuna ekler (`-a`). `sudo echo … >> DOSYA` çalışmaz, çünkü yönlendirmeyi `sudo`'suz kabuk yapar.
- İleri bölgede ad bölgeye göredir (`worker2.ocp` → `worker2.ocp.lab.example.com`); ters bölgede tam ad sondaki noktayla (`.`) yazılır. Nokta unutulursa bölge adı sona eklenir ve kayıt bozulur.
- `grep -n serial`: Her iki dosyanın seri numarasını gösterir. Her değişiklikte seri **artırılır**. Tek bir birincil sunucuda `rndc reload` bölgeyi çoğunlukla dosyanın değişiklik zamanına bakarak yeniden yükler; ama ikincil (secondary) DNS sunucuları ve önbellekler değişikliği seri numarasından anlar. Seriyi artırmak bu yüzden tek sunuculu labda da vazgeçilmez bir alışkanlıktır.

Seri numarasını iki dosyada da artırın:

```bash
for Z in /var/named/lab.example.com.zone /var/named/100.168.192.in-addr.arpa.zone; do
  OLD="$(sudo awk '/; serial/ {print $1}' "$Z")"; NEW=$((OLD + 1))
  sudo sed -i -E "s/^([[:space:]]+)${OLD}([[:space:]]+; serial)/\1${NEW}\2/" "$Z"
  echo "$Z: $OLD -> $NEW"
done
grep -n 'serial' /var/named/lab.example.com.zone /var/named/100.168.192.in-addr.arpa.zone
```

**Açıklama:**

- `for Z in …; do … done`: Aynı işlemi iki bölge dosyası için ayrı ayrı yapar; iki dosyanın serisi farklı olabilir.
- `OLD="$(sudo awk '/; serial/ {print $1}' "$Z")"`: `; serial` yorumlu satırdaki güncel seriyi okur. `/var/named` normal kullanıcıya kapalı olduğu için `awk` da `sudo` ile çalışır.
- `NEW=$((OLD + 1))`: Seriyi bir artırır. Böylece yeni değer, LAB-18-02 veya LAB-18-06'da aynı gün kaç kez artırmış olursanız olun, **her zaman** eskisinden büyük olur (LAB-18-06 Adım 4'teki yöntem). Sabit bir son ek (`…02` gibi) bu garantiyi vermez.
- `sed -i -E "s/…/…/"`: Yalnızca eski seriyi içeren `; serial` satırını yenisiyle değiştirir; girinti (`\1`) ve yorum (`\2`) korunur. Desen, repodaki bölge dosyalarının biçimine göre yazılmıştır.
- `echo`: Her dosya için eski ve yeni değeri yazar; `OLD` boş görünüyorsa desen eşleşmemiştir, durun ve dosyayı kontrol edin.

Doğrulayıp yükleyin:

```bash
sudo named-checkzone lab.example.com /var/named/lab.example.com.zone
sudo named-checkzone 100.168.192.in-addr.arpa /var/named/100.168.192.in-addr.arpa.zone
sudo rndc reload
dig +short worker2.ocp.lab.example.com @192.168.100.10
dig +short -x 192.168.100.23 @192.168.100.10
```

**Açıklama:** `named-checkzone` her bölgeyi sınar ve yeni seriyi yazar (`OK` beklenir); `rndc reload` named'i yeniden başlatmadan bölgeleri yükler; iki `dig` artık yanıt vermelidir.

**Örnek çıktı (son iki komut):**

```text
192.168.100.23
worker2.ocp.lab.example.com.
```

**Doğrulama:** İki kayıt doğru. Kursun betiklerinin yeni node'u da sınaması için kendi `cluster.env` dosyanızda (repo içinde değil, git tarafından yok sayılan yerel kopya; LAB-18-01) `WORKER_NAMES` ve `WORKER_IPS` listelerine `worker2` / `192.168.100.23` ekleyin ve çalıştırın:

```bash
"$REPO/scripts/m18/verify-dns.sh" --topology ha
```

### Adım 3 — HAProxy: Ingress havuzlarına worker2'yi ekleyin

Router Pod'ları ileride worker2'ye de yerleşebilir; Ingress yük dengeleyicisi onu tanımalıdır. API (6443) ve 22623 havuzları değişmez: onlar yalnızca control plane'e gider.

```bash
sudo cp -a /etc/haproxy/haproxy.cfg /etc/haproxy/haproxy.cfg.before-worker2
sudo sed -i -E 's/^([[:space:]]+)server worker1 worker1\.ocp\.lab\.example\.com:(443|80)$/&\n\1server worker2 worker2.ocp.lab.example.com:\2/' /etc/haproxy/haproxy.cfg
grep -nE '^\s*server worker[0-9] .*:(443|80)$' /etc/haproxy/haproxy.cfg
sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK && sudo systemctl reload haproxy
```

**Açıklama:**

- `sed … 's/<worker1 satırı>/&\n\1server worker2 …:\2/'`: Ingress havuzlarındaki her `server worker1 …:443` ve `…:80` satırının hemen altına aynı girintiyle bir `worker2` satırı ekler (`&` eşleşen satırın kendisi, `\n` yeni satır, `\2` port).
- `haproxy -c … && echo CONFIG-OK && … reload`: Yapılandırmayı sınar; yalnızca çıkış kodu `0` ise `CONFIG-OK` yazar ve kesintisiz yeniden yüklemeyi (`reload`) çalıştırır (LAB-18-04 Adım 2'deki kalıp). Adım 2'deki DNS kaydı bu adımdan **önce** gelir: kayıt yoksa kurs dosyasındaki `init-addr … none` ayarı sayesinde HAProxy yine açılır ama `worker2` istatistik sayfasında `MAINT (resolution)` görünür; kayıt eklenince `resolvers helperdns` sayesinde kendiliğinden devreye girer.

**Örnek çıktı (`grep`):**

```text
166:    server worker0 worker0.ocp.lab.example.com:443
167:    server worker1 worker1.ocp.lab.example.com:443
168:    server worker2 worker2.ocp.lab.example.com:443
180:    server worker0 worker0.ocp.lab.example.com:80
181:    server worker1 worker1.ocp.lab.example.com:80
182:    server worker2 worker2.ocp.lab.example.com:80
CONFIG-OK
```

Satır numaraları örnektir (repodaki `haproxy.cfg`'nin 2026-12-08 hâline göre hesaplandı; dosya değişirse kayar). Bazı HAProxy sürümleri `CONFIG-OK`'tan önce `Configuration file is valid` da yazar.

> **Not:** Varsayılan Ingress Controller'ın router replika sayısı node sayısından azsa worker2'de router Pod'u çalışmayabilir; o zaman stats sayfasında worker2 `DOWN` görünür ve HAProxy ona trafik göndermez. Bu bir hata değildir.

### Adım 4 — `nodes-config.yaml` hazırlayın

`oc adm node-image create`, yeni node'ların ayarlarını `nodes-config.yaml` dosyasından okur; belirtmediğiniz her şeyi (sürüm, pull secret'ın kullanılacağı release image, SSH anahtarı vb.) çalışan cluster'dan alır. Dosya, `agent-config.yaml`'daki host kayıtlarına çok benzer.

Dosya kursta hazırdır: [`labs/files/lab-18-12/nodes-config.yaml`](files/lab-18-12/nodes-config.yaml). Repo dışındaki bir çalışma dizinine kopyalayın:

```bash
mkdir -p ~/ocp-install/day2 && chmod 700 ~/ocp-install/day2
cp "$REPO/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-12/nodes-config.yaml" ~/ocp-install/day2/nodes-config.yaml
grep -vE '^\s*(#|$)' ~/ocp-install/day2/nodes-config.yaml
```

**Açıklama:** `mkdir -p … && chmod 700`: Dizini oluşturur ve yalnızca size açar; bu dizinde birazdan node ISO'su üretilecek ve ISO cluster'a katılma bilgisi içerir. `cp`: Kurs dosyasını kopyalar. Dosyanın başındaki `#` satırları İngilizce kullanım notlarıdır; `grep -vE` onları gizleyerek yalnızca YAML'ı gösterir. Kendi ortamınızda MAC, IP, arayüz adı veya disk farklıysa kopyayı düzenleyin, kurs dosyasını değil.

Dosyanın YAML kısmı (yorumlar hariç):

```yaml
hosts:
  - hostname: worker2
    rootDeviceHints:
      deviceName: /dev/vda
    interfaces:
      - name: enp1s0
        macAddress: 52:54:00:00:64:23
    networkConfig:
      interfaces:
        - name: enp1s0
          type: ethernet
          state: up
          mac-address: 52:54:00:00:64:23
          ipv4:
            enabled: true
            dhcp: false
            address:
              - ip: 192.168.100.23
                prefix-length: 24
          ipv6:
            enabled: false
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

**Açıklama:**

- `hosts[].hostname`: İsteğe bağlıdır; verilirse DHCP veya ters DNS'ten gelen adı geçersiz kılar. Her node'un benzersiz bir adı olmalıdır.
- `interfaces` (ad + MAC): Makineyi bu kayda eşleyen anahtar. `networkConfig` verildiğinde bu tablo zorunludur ve değerleri `networkConfig` içindekilerle aynı olmalıdır.
- `rootDeviceHints.deviceName`: RHCOS'un yazılacağı disk.
- `networkConfig`: NMState biçiminde statik ağ; LAB-18-08'deki host kayıtlarıyla aynı yapı.
- Dosyada **sır yoktur**; yine de kurulum dizinlerinizle aynı düzende, repo dışında tutun.

**Doğrulama:**

```bash
grep -E 'macAddress|mac-address' ~/ocp-install/day2/nodes-config.yaml
grep -P '\t' ~/ocp-install/day2/nodes-config.yaml | wc -l
```

**Açıklama:** İlk komut MAC'in geçtiği iki satırı gösterir; ikisinde de aynı değer olmalıdır. İkinci komut sekme (tab) karakteri içeren satırları sayar; YAML girintisinde sekme kullanılamaz, `0` beklenir.

Beklenen: iki satırda `52:54:00:00:64:23` ve `0`.

### Adım 5 — Node ISO'sunu üretin

```bash
cd ~/ocp-install/day2
oc adm node-image create --dir ~/ocp-install/day2 --registry-config ~/pull-secret.txt
ls -lh ~/ocp-install/day2/
```

**Açıklama:**

- `oc adm node-image create`: `nodes-config.yaml`'ı okur, eksik ayarları cluster'dan alır ve yeni node'lar için önyüklenebilir bir ISO üretir. Komut, cluster sürümüyle eşleşen release image'ı çekebilmek için geçerli bir pull secret ister.
- `--dir`: Yapılandırma dosyasının bulunduğu ve çıktının yazılacağı dizin. Verilmezse geçerli dizin kullanılır.
- `--registry-config` (`-a`): Pull secret dosyası. Bunun yerine `REGISTRY_AUTH_FILE` ortam değişkeni de kullanılabilir.
- İsteğe bağlı `--report` (`-r`): İşlem başarılı olsa da bir rapor üretir (normalde yalnızca hata durumunda).
- Komutun ISO'yu üretmek için cluster'da geçici kaynaklar (ör. bir namespace ve Pod) oluşturup oluşturmadığı **doğrulanmalı**; ilk provada `oc get ns` ile önce/sonra karşılaştırın.

**Örnek çıktı (doğrulanmadı):**

```text
... (cluster'dan yapılandırma okunuyor, release image çekiliyor)
-rw-r--r--. 1 <KULLANICI> <KULLANICI> 1.1G Dec  8 15:20 node.x86_64.iso
-rw-r--r--. 1 <KULLANICI> <KULLANICI>  812 Dec  8 15:12 nodes-config.yaml
```

Dosya adı biçimi (`node.<mimari>.iso`) resmî belgeyle doğrulandı; ilerleme satırları ve boyut örnektir.

> **Uyarı:** Node ISO'su yeni node'un cluster'a katılmasını sağlayan bilgileri içerir; agent ISO'su gibi **gizli** kabul edin: `chmod 600 ~/ocp-install/day2/node.x86_64.iso`, paylaşmayın, iş bitince silin.

**Alternatif — yalnızca komut seçenekleriyle (tek node):** Basit bir tek node için dosya yazmadan:

```text
oc adm node-image create --mac-address=52:54:00:00:64:23 --hostname=worker2 \
  --network-config-path=<NMSTATE_DOSYASI> --root-device-hint=deviceName:/dev/vda \
  --registry-config ~/pull-secret.txt
```

Bu blok bilgi içindir; bu labda dosya yöntemini kullanın. `--root-device-hint` biçimi `<ipucu_adı>:<değer>`'dir; `--network-config-path` yalnızca NMState içeriğini (yukarıdaki `networkConfig` bloğunun içini) taşıyan bir dosyadır.

### Adım 6 — Yeni makineyi ISO ile açın

**`ENV-07 (tek host)`** (host'ta):

```bash
scp -i ~/.ssh/ocp-lab cloud-user@192.168.100.10:ocp-install/day2/node.x86_64.iso ~/ocp-node.iso
sudo mv ~/ocp-node.iso /var/lib/libvirt/images/ocp-node.iso
sudo restorecon -v /var/lib/libvirt/images/ocp-node.iso
sudo virt-install \
  --name ocp-worker2 \
  --memory 16384 \
  --vcpus 4 \
  --cpu host-passthrough \
  --osinfo rhel9.0 \
  --disk path=/var/lib/libvirt/images/ocp-worker2.qcow2,size=120,format=qcow2,bus=virtio \
  --disk path=/var/lib/libvirt/images/ocp-node.iso,device=cdrom,bus=sata \
  --network network=ocp-lab,mac=52:54:00:00:64:23,model=virtio \
  --boot hd,cdrom \
  --graphics vnc,listen=127.0.0.1 \
  --noautoconsole
sudo virsh list --all
```

**Açıklama:** LAB-18-08 Adım 6a'daki seçeneklerin aynısı, tek makine için. MAC `nodes-config.yaml` ile birebir aynıdır. Ad `ocp-` ile başladığı için LAB-18-08'deki söküm döngüsü bu makineyi de kapsar.

**ENV-08:** ISO'yu helper'ın httpd dizinine koyup (`/var/www/html/ocp/node.x86_64.iso`, `restorecon`) BMC sanal medyası olarak takın ve sunucuyu bir kez ISO'dan açın.

Resmî belgeye göre ISO açılırken ön doğrulama kontrolleri de çalışır ve sorun varsa node'u açmadan önce bilgi verir; makinenin konsolunu izleyin.

### Adım 7 — Katılımı izleyin

**Helper'da:**

```bash
oc adm node-image monitor --ip-addresses 192.168.100.23
```

**Açıklama:** `oc adm node-image monitor`, verilen IP adreslerindeki node'ların ekleme sürecini izler ve ilerlemeyi raporlar. Birden fazla node ekliyorsanız adresleri virgülle ayırarak verin (biçim **doğrulanmalı**). Ters DNS kaydı yoksa bekleyen CSR kontrolünü atlar; o zaman CSR'ları `oc get csr` ile kendiniz izlersiniz.

**Örnek çıktı (doğrulanmadı):**

```text
INFO Monitoring IPs: [192.168.100.23]
INFO Node 192.168.100.23: Assisted installer agent is running
INFO Node 192.168.100.23: Writing image to disk
INFO Node 192.168.100.23: Rebooting
INFO Node 192.168.100.23: First CSR pending approval
INFO CSR csr-7xk2p with signerName kubernetes.io/kube-apiserver-client-kubelet and username system:serviceaccount:openshift-machine-config-operator:node-bootstrapper is pending and awaiting approval
```

Satır metinleri **doğrulanmalı**; ilk provada gerçek çıktıyı (sırları çıkararak) `field-notes.md`'ye yazın.

### Adım 8 — CSR'ları inceleyin ve onaylayın

Ayrı bir terminalde (veya `monitor` CSR beklediğini söylediğinde):

```bash
oc get csr --no-headers | awk '$NF=="Pending"'
```

**Açıklama:** Yalnızca bekleyen istekleri gösterir. Yeni bir node önce **istemci** CSR'ı gönderir.

Her bekleyen isteği inceleyin:

```bash
oc get csr <CSR_ADI> -o jsonpath='{.spec.username}{"\n"}{.spec.signerName}{"\n"}'
oc get csr <CSR_ADI> -o jsonpath='{.spec.request}' | base64 -d | openssl req -noout -subject
```

**Açıklama:**

- İlk komut: İsteği gönderen kimlik ve imzalayıcı. İstemci CSR'ında `system:serviceaccount:openshift-machine-config-operator:node-bootstrapper` ve `kubernetes.io/kube-apiserver-client-kubelet` beklenir.
- İkinci komut: İsteğin içindeki sertifika talebini çözer (`base64 -d`) ve konu (subject) alanını yazar. İstemci CSR'ında `CN = system:node:worker2` görmelisiniz: istek **sizin eklediğiniz** node'un adını taşıyor mu? (`openssl` komutu helper'da yoksa `sudo dnf install openssl`.)

**Örnek çıktı:**

```text
system:serviceaccount:openshift-machine-config-operator:node-bootstrapper
kubernetes.io/kube-apiserver-client-kubelet
subject=O = system:nodes, CN = system:node:worker2
```

Değerler beklenen değerlerdir; gerçek cluster'da gözlenmeli.

İstek beklediğiniz node'dan geliyorsa onaylayın:

```bash
oc adm certificate approve <CSR_ADI>
```

Birkaç saniye sonra aynı node **sunucu** CSR'ını gönderir:

```bash
oc get csr --no-headers | awk '$NF=="Pending"'
oc get csr <YENI_CSR_ADI> -o jsonpath='{.spec.username}{"\n"}{.spec.signerName}{"\n"}'
oc adm certificate approve <YENI_CSR_ADI>
```

**Açıklama:** Sunucu CSR'ında gönderen `system:node:worker2`, imzalayıcı `kubernetes.io/kubelet-serving` beklenir. Bu sertifika olmadan API sunucusu worker2'deki kubelet'e bağlanamaz (`oc logs`, `oc exec` çalışmaz).

**Kurallar:** Önce istemci, sonra sunucu. Makineyi açtıktan sonraki **bir saat içinde** onaylayın; gecikirseniz node başına ikiden fazla CSR birikir ve hepsini onaylamanız gerekir.

> **Uyarı — Toplu onay komutu:** Resmî belgede bütün bekleyen CSR'ları onaylayan bir komut vardır:
>
> ```text
> oc get csr -o go-template='{{range .items}}{{if not .status}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' | xargs --no-run-if-empty oc adm certificate approve
> ```
>
> Bu komut, `status` alanı boş olan (yani hiç karara bağlanmamış) **her** isteği onaylar; kimden geldiğine bakmaz. Bu labda kullanmayın. Kullanacağınız tek durum: izole bir lab ağında, birçok node'u aynı anda eklediğiniz ve listeyi az önce gözle kontrol ettiğiniz an.

### Adım 9 — Node'un katıldığını doğrulayın

```bash
oc get nodes -o wide
oc get machineconfigpool worker
oc get machines -n openshift-machine-api 2>/dev/null | head
"$REPO/scripts/m18/cluster-validate.sh" --masters 3 --workers 3
```

**Açıklama:**

- `oc get nodes -o wide`: `worker2` `Ready`, rolü `worker`, IP `192.168.100.23`. Sunucu CSR'ı onaylandıktan sonra `Ready` olması birkaç dakika sürebilir.
- `oc get machineconfigpool worker`: `MACHINECOUNT` artık `3`; havuz `UPDATED=True` olana kadar bekleyin.
- `oc get machines -n openshift-machine-api`: Resmî belgeye göre bu yöntemle eklenen node için `Machine` veya `BareMetalHost` nesnesi **otomatik oluşturulmaz**. `platform: none` cluster'ında bu liste zaten boş olabilir.
- `cluster-validate.sh --masters 3 --workers 3`: Yeni sayıyla bütün kontroller; `0 failed` ve bekleyen CSR yok.

**Doğrulama:** Değişiklik kaydınıza ekleyin: ISO üretim zamanı, açılış zamanı, onaylanan iki CSR'ın adı/türü/gönderen kimliği, `Ready` olma zamanı.

## Sonuç Doğrulaması

- [ ] `worker2` A ve PTR kayıtları doğru; `verify-dns.sh` geçiyor.
- [ ] HAProxy Ingress havuzlarında `worker2` var; `sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK` → `CONFIG-OK`.
- [ ] `oc get nodes`: 6 node `Ready` (3 control plane, 3 worker).
- [ ] İki CSR (istemci, sunucu) incelenerek onaylandı; bekleyen CSR yok.
- [ ] `cluster-validate.sh --masters 3 --workers 3` → `0 failed`.
- [ ] `degisiklik.md` hazır ve sır içermiyor.

## Sık Karşılaşılan Hatalar

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `node-image create`: release image çekilemiyor / yetki hatası | Pull secret verilmedi veya yanlış | `--registry-config ~/pull-secret.txt`; dosya izni ve JSON geçerliliği |
| `node-image create`: `rsync` bulunamadı | Ön koşul eksik | `sudo dnf install rsync` |
| Makine açıldı, `monitor` hiçbir şey göstermiyor | MAC `nodes-config.yaml` ile uyuşmuyor; IP yanlış | `virsh domiflist ocp-worker2`; konsolda `ip -br addr` |
| `monitor` CSR kontrolünü atladığını söylüyor | PTR kaydı yok | Adım 2; CSR'ları `oc get csr` ile izleyin |
| Node `NotReady` kalıyor | Sunucu CSR'ı onaylanmadı | Adım 8, ikinci onay |
| Node başına çok sayıda Pending CSR | Bir saatten uzun beklendi; sertifikalar döndü | Hepsini inceleyip onaylayın |
| HAProxy reload sonrası açılmıyor | `worker2` adı çözülemiyor (DNS adımı atlandı) | Adım 2'yi tamamlayın; `journalctl -u haproxy -n 20` |
| Node adı `localhost` | `hostname` verilmedi ve PTR yok | `nodes-config.yaml`'a `hostname`; PTR |
| Yeni node yanlış diske yazdı | `rootDeviceHints` | Kalıcı disk yolu (ENV-08 Faz A.3) |

## Temizlik

Bu bölüm worker2'yi cluster'dan güvenle çıkarır ve helper'ı eski hâline döndürür. Kampanya senaryosunun "çıkarma" yarısıdır.

> **Uyarı — Yıkıcı adım:** Node silinir ve makinenin diski temizlenir. Yalnızca worker2 için uygulayın; komutlardaki adı iki kez kontrol edin.

**1. İş yükünü boşaltın** (helper'da):

```bash
oc adm cordon worker2
oc adm drain worker2 --ignore-daemonsets --delete-emptydir-data --timeout=10m
```

**Açıklama:**

- `cordon`: Node'a yeni Pod yerleştirilmesini durdurur.
- `drain`: Node'daki Pod'ları başka node'lara taşır (tahliye eder). `--ignore-daemonsets` her node'da çalışan DaemonSet Pod'larını atlar; `--delete-emptydir-data` geçici `emptyDir` verisi olan Pod'ların da tahliye edilmesine izin verir (o veri kaybolur); `--timeout` sınırsız beklemeyi önler.

**2. Makineyi kapatın, sonra node nesnesini silin.** Önce makineyi kapatın; açık kalırsa kubelet node'u yeniden kaydeder.

`ENV-07 (tek host)` (host'ta):

```bash
sudo virsh destroy ocp-worker2
sudo virsh undefine ocp-worker2 --nvram --storage vda
sudo rm -f /var/lib/libvirt/images/ocp-node.iso
```

ENV-08: Sunucuyu BMC'den kapatın; diski kurumunuzun kuralına göre temizleyin.

Helper'da:

```bash
oc delete node worker2
oc get nodes
```

**3. Helper'ı geri alın:**

```bash
sudo cp -a /etc/haproxy/haproxy.cfg.before-worker2 /etc/haproxy/haproxy.cfg
sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK && sudo systemctl reload haproxy
sudo cp -a /var/named/lab.example.com.zone.before-worker2 /var/named/lab.example.com.zone
sudo cp -a /var/named/100.168.192.in-addr.arpa.zone.before-worker2 /var/named/100.168.192.in-addr.arpa.zone
```

Yedek dosyalardaki seri numarası, az önce yayınladığınızdan **küçüktür**; ikincil DNS sunucusu olsaydı değişikliği almazdı. Bu labda tek sunucu olduğu için sorun değildir, ama alışkanlık olarak seriyi yine artırın. Adım 2'deki `OLD + 1` döngüsü burada işe yaramaz, çünkü yedekteki eski seriyi bir artırmak yayınlanmış seriden küçük kalabilir. Yayınlanmış seriyi DNS'ten okuyup onun bir fazlasını yazın:

```bash
for Z in lab.example.com 100.168.192.in-addr.arpa; do
  F="/var/named/${Z}.zone"
  LIVE="$(dig +short SOA "$Z" @192.168.100.10 | awk '{print $3}')"; NEW=$((LIVE + 1))
  OLD="$(sudo awk '/; serial/ {print $1}' "$F")"
  sudo sed -i -E "s/^([[:space:]]+)${OLD}([[:space:]]+; serial)/\1${NEW}\2/" "$F"
  echo "$Z: file $OLD, live $LIVE -> $NEW"
done
```

**Açıklama:** `dig +short SOA BÖLGE` yanıtının üçüncü alanı (`awk '{print $3}'`) named'in şu an yayınladığı seridir. `NEW` onun bir fazlasıdır; dosyadaki (yedekten gelen) eski seri `sed` ile bu değere çevrilir. Ardından:

```bash
sudo named-checkzone lab.example.com /var/named/lab.example.com.zone
sudo named-checkzone 100.168.192.in-addr.arpa /var/named/100.168.192.in-addr.arpa.zone
sudo rndc reload
dig +short worker2.ocp.lab.example.com @192.168.100.10
```

Beklenen: son `dig` boş. Kendi `cluster.env`'inizden `worker2`'yi çıkarın.

**4. Dosyaları silin:**

```bash
find ~/ocp-install/day2 -type f -exec shred -u {} +
rm -rf ~/ocp-install/day2
```

**Temizliği doğrulama:** `oc get nodes` → 5 node; `cluster-validate.sh --masters 3 --workers 2` → `0 failed`; `oc get csr --no-headers | awk '$NF=="Pending"'` → boş; `preflight-baremetal.sh --topology ha --variant haproxy --local` → `0 failed`.

## Challenge

1. **İki node birden:** `nodes-config.yaml`'a `worker2` ve `worker3`'ü yazıp tek ISO üretin. Tek bir ISO iki farklı makineye nasıl doğru kimliği verir? `monitor` komutuna iki IP'yi nasıl verirsiniz? (Yalnızca tasarım; donanım varsa deneyin.)
2. **Beklenmeyen CSR:** Laboratuvar ağında bilmediğiniz bir makine `system:node:worker9` adına istemci CSR'ı gönderdi. Hangi komutlarla neyi kontrol edersiniz, hangi kararı verirsiniz, bunu nasıl kayda geçirirsiniz?
3. **Altyapı listesi:** "Bir worker eklemek" için cluster dışında değişen her şeyi (DNS, yük dengeleyici, güvenlik duvarı, izleme, envanter, kapasite planı) bir kontrol listesine dönüştürün. Hangileri otomasyona (M27) uygun?

**İpucu:** 1 için `nodes-config.yaml`'daki eşleştirme anahtarına bakın. 2 için CSR'ın `spec.username` alanı ile isteğin içindeki CN'yi karşılaştırın; reddetme komutu `oc adm certificate deny`. (Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Ne zaman:** S8 (compact ↔ 3 + N; ikinci gün worker ekleme) ile; çoğu sınıfta eğitmen demosu (`demo-script.md` Demo G). Donanım yoksa Adım 1–4 öğrencilerin helper'ında yapılır (DNS ve HAProxy değişiklikleri cluster gerektirmez), Adım 5–9 kayıtlı kanıtla izletilir; kanıt yokken uydurma çıktı gösterilmez.
- **Vurgulanacak noktalar:** (1) Node eklemek cluster dışında değişiklik ister: IP, A/PTR, Ingress yük dengeleyici. (2) CSR onayı bir kimlik doğrulamasıdır; kimden geldiğine bakılmadan onaylanmaz; önce istemci, sonra sunucu; bir saat. (3) `node-image` yöntemi kurulum yönteminden bağımsızdır ve `Machine` nesnesi oluşturmaz. (4) Çıkarırken önce makineyi kapatın, sonra node'u silin.
- **Takılma noktaları:** Seri numarasını artırmamak (kayıt yayınlanmıyor); ters bölgede sondaki noktayı unutmak; HAProxy'yi DNS'ten önce yeniden yüklemek; ikinci (sunucu) CSR'ı unutmak; drain'den önce node'u silmek.
- **Sınıfa soru:** "Neden kubelet'in istemci CSR'ı ile sunucu CSR'ı ayrı ayrı onaylanıyor?"
- Zaman planı: `instructor/notes.md` S8.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08); cluster kurulumu provası yapılmadı |
| Tarih | 2026-12-08 |
| Ortam | — (hedef: ENV-08 veya `ENV-07 (tek host)` 3 + 2 cluster'ı + bir ek makine; OpenShift 5.0.3 ve 4.22.24). Donanım henüz kurulmadı |
| Kanıt | — (`evidence/LAB-18-12/` henüz yok) |
| Statik kontrol | `oc adm node-image create` / `monitor`, `nodes-config.yaml` alanları, seçenekler (`--dir`, `--registry-config`, `--report`, tek node seçenekleri), desteklenen platformlar, Rsync ön koşulu, `node.<mimari>.iso`, `Machine`/`BareMetalHost` oluşturulmaması openshift-docs `nodes/nodes/nodes-nodes-adding-node-iso.adoc` ve `modules/adding-node-iso-*.adoc` ile doğrulandı (4.22 = 5.0). Komutun `oc` `release-4.22` ve `release-5.0` kaynaklarında bulunduğu doğrulandı. CSR kuralları `installation-approve-csrs.adoc` |
| Açık engeller (doğrulanmalı) | `node-image create` ve `monitor` çıktı metinleri; komutun cluster'da geçici kaynak oluşturup oluşturmadığı; `--ip-addresses` çoklu adres biçimi; gerçek süreler; imzalayıcı adlarının gözlenmesi |

## Kaynaklar

- Worker node ekleme (ISO yöntemi): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/nodes/nodes/nodes-nodes-adding-node-iso.adoc> — 2026-12-08
- Yapılandırma dosyasıyla ekleme: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/adding-node-iso-yaml.adoc> — 2026-12-08
- Komut seçenekleriyle ekleme: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/adding-node-iso-flags.adoc> — 2026-12-08
- Yapılandırma ve seçenek başvurusu: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/adding-node-iso-configs.adoc> — 2026-12-08
- CSR onayı: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-approve-csrs.adoc> — 2026-12-08
