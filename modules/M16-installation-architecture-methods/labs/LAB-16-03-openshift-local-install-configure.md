# LAB-16-03 — OpenShift Local'ı Kurma ve Yapılandırma; 4.22 ↔ 5.0

Bu labda OpenShift Local'ın host'tan istediklerini resmî asgarilerle karşılaştırır, `crc config` ile kaynakları bilinçli olarak ayarlar, `crc setup`'ın ön kontrollerini kurulum kavramlarıyla eşler, cluster'ı başlatıp `kubeadmin` ile ilk kez girer ve isteğe bağlı olarak OpenShift 4.22 ile 5.0 arasında geçiş yaparsınız. Kurulumun kendisi (indirme, SHA doğrulaması, ilk `crc setup`) ENV-01 kılavuzundadır; bu lab onu tekrar etmez, **anlamını** çıkarır.

| | |
|---|---|
| **Modül** | M16 — Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~75 dk (bunun ~25 dakikası `crc start` beklemesi); isteğe bağlı Adım 7 için +~60 dk |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` — kursun ana prova ortamı (deneysel — desteklenmiyor) · `ENV-01 (yerel)` |
| **Gerekli yetki** | Host'ta `sudo` yetkili normal kullanıcı (root değil); OpenShift Local'da `kubeadmin` (cluster-admin) |
| **Öğrenci başına ortam** | Kendi `crc-host` VM'i veya kendi bilgisayarında OpenShift Local; paylaşılamaz |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Adım 1–4 bugün pull secret olmadan çalıştırılabilir (ENV-01 Faz A–E gerçek çalıştırmada tamamlandı). Adım 5 ve sonrası çalışan bir cluster ister; bunun için pull secret gerekir (ENV-01 F.1–F.2). Bütün çıktılar örnektir.

## Amaç

Bu lab sonunda:

- OpenShift Local'ın host gereksinimlerini resmî asgarilerle **karşılaştırabilecek** ve host'unuzun uygun olduğunu kanıtlayabileceksiniz.
- `crc config` ile CPU, bellek, disk ve pull secret ayarlarını **yapılandırabilecek**; ayar doğrulamasının sizi nasıl koruduğunu **gösterebileceksiniz**.
- `crc setup` ön kontrollerini gerçek bir kurulumun ön kontrol (preflight) adımlarıyla **eşleyebileceksiniz**.
- Cluster'ı **başlatabilecek**, `kubeadmin` ile girip sürümünü ve sağlığını **doğrulayabileceksiniz**.
- (İsteğe bağlı) OpenShift 4.22 ile 5.0 arasında **geçiş yapabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Ön kontrol ~3 dk · Adım 1 ~7 dk · Adım 2 ~3 dk · Adım 3 ~10 dk · Adım 4 ~7 dk · Adım 5 ~30 dk (çoğu bekleme) · Adım 6 ~10 dk · Temizlik ~5 dk · İsteğe bağlı Adım 7 ~60 dk
- **Uzun bekleme:** `crc start`. Resmî belge en az dört dakika der; iç içe sanallaştırmada daha uzun sürer, sertifika yenilemesi gerekirse 5 dakikaya kadar eklenir. Kursta ~25 dk planlanmıştır (ölçülmedi). Beklerken README 5.10–5.12'yi okuyun.
- Süreler tahminidir.

## Ön Koşullar

- [ ] Ders notunun 5.8 ve 5.9 bölümlerini okudunuz.
- [ ] ENV-01 kılavuzunun Faz A–E'si tamamlandı: `crc-host` VM'i (RHEL 10.3, n2-standard-8, iç içe sanallaştırma açık), iki `crc` sürümü `~/.local/bin/` altında, `crc setup` en az bir kez başarılı: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md).
- [ ] **Adım 5 ve sonrası için:** Pull secret `~/pull-secret.txt` olarak, mod 600 ile VM'de (ENV-01 F.1–F.2). İçeriğini ekrana basmayın.
- [ ] VM'i başlattınız ve bağlandınız (ENV-01 H.1). VM'in çalıştığı her saat ücretlenir.
- [ ] Uzun komutları bağlantı kopmasına karşı `tmux` içinde çalıştırmanız önerilir (`sudo dnf -y install tmux`, kurulum onayınızla; `tmux new -s m16`).

**Ön kontrol:**

```bash
whoami
crc version
crc status
```

**Açıklama:**

- `whoami`: Root olmadığınızı doğrular. `crc` root ile çalıştırılmaz; `crc setup` gereken yerde kendisi `sudo` kullanır.
- `crc version`: Etkin `crc` sürümü ve paketlediği OpenShift sürümü.
- `crc status`: Durumu `crc daemon` kullanıcı servisinden öğrenir. `crc setup` yapılmış ama instance henüz oluşturulmamışsa `CRC VM: Stopped` ve `OpenShift: Stopped` görürsünüz; instance varsa durumunu gösterir. İki durumda da lab devam eder.

**Örnek çıktı:**

```text
kullaniciadi
CRC version: 2.65.0+e202c0
OpenShift version: 5.0.0
MicroShift version: 5.0.0
CRC VM:          Stopped
OpenShift:       Stopped
```

Son iki satır, `crc setup` yapılmış ama instance henüz oluşturulmamış durumdur (`crc` v2.65.0 `pkg/crc/machine/status.go`; satır hizalaması örnektir). Bunun yerine `crc does not seem to be setup correctly, have you run 'crc setup'?` görürseniz `crc daemon` çalışmıyordur: ya `crc setup` hiç yapılmadı (ENV-01 E.4'e dönün) ya da kullanıcı servisleri durdu (`systemctl --user status crc-daemon.service`; LAB-16-06 Senaryo 3).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — RHEL 10.3, OpenShift Local 2.65.0 / 2.64.0 | DOCUMENTED | **Deneysel — desteklenmiyor** (iç içe sanallaştırma). `crc setup` RHEL 10.3'te gerçek çalıştırmada geçti; `crc start` henüz denenmedi. VM 8 vCPU / 32 GiB olduğundan CRC VM'ine 6 vCPU / 24 GiB verilir |
| `ENV-01 (yerel)` — kendi Linux bilgisayarınız | DOCUMENTED | Desteklenen kullanım. Kaynak değerlerini bilgisayarınıza göre düşürün (asgari 4 / 10752 MiB / 35 GB) |
| `ENV-00` Developer Sandbox | Uygulanmaz | Sandbox paylaşımlı bir cluster'dır; kurulum ve cluster-admin yoktur |

## Senaryo

Ekibinize yeni katılan iki geliştirici OpenShift Local kuracak. Siz ekibin "kurulum standardını" yazıyorsunuz: hangi kaynak değerleri, hangi ayarlar, kurulumun başarılı olduğunu hangi komutlar kanıtlar, iki sürüm arasında nasıl geçilir. Bu standardı önce kendi ortamınızda uygulayacak, her ayarın gerekçesini not edeceksiniz.

```mermaid
flowchart LR
    H["Adım 1<br/>Host kontrolü<br/>(L1)"] --> V["Adım 2<br/>Sürümler"]
    V --> C["Adım 3<br/>crc config"]
    C --> P["Adım 4<br/>crc setup --check-only"]
    P --> S["Adım 5<br/>crc start<br/>(~25 dk)"]
    S --> L["Adım 6<br/>kubeadmin ile giriş,<br/>sürüm ve sağlık"]
    L -. "isteğe bağlı" .-> X["Adım 7<br/>4.22 ↔ 5.0 geçişi"]
```

Oluşturulacaklar: bir OpenShift Local instance'ı (yoksa); `crc config` ayarları; `~/m16/lab-16-03/standard.md` not dosyanız. Bu lab instance'ı **silmez**; LAB-16-04 ve LAB-16-05 aynı instance'ı kullanır.

## Adımlar

### Adım 1 — Host'u resmî asgarilerle karşılaştırın

```bash
mkdir -p ~/m16/lab-16-03
cat /etc/redhat-release
nproc
lscpu | grep -E '^(Model name|Thread\(s\) per core|Core\(s\) per socket)'
free -g
df -h /
grep -cwE 'vmx|svm' /proc/cpuinfo
ls -l /dev/kvm
id -nG | tr ' ' '\n' | grep -x libvirt
loginctl show-user "$USER" --property=Linger
```

**Açıklama:**

- `cat /etc/redhat-release`: Host işletim sistemi sürümü. OpenShift Local belgesi RHEL için "son iki alt sürüm" der; RHEL 10'un adıyla desteklendiği doğrulanamadı (README 7).
- `nproc`, `lscpu …`: Mantıksal işlemci sayısı ve çekirdek başına iş parçacığı. `openshift` preset asgarisi **4 çekirdektir**; `n2-standard-8`'in 8 vCPU'su, çekirdek başına 2 iş parçacığıyla 4 fiziksel çekirdeğe karşılık gelir.
- `free -g`: Bellek (GiB). Preset asgarisi 10,5 GB; kursta CRC VM'ine 24 GiB verilir, host'a ~8 GiB kalır.
- `df -h /`: Kök dosya sistemindeki boş alan. Preset asgarisi 35 GB; kursta CRC diski 80 GiB, iki bundle önbelleği de diskte durur (ENV-01 Faz B'deki 150 GB hesabı).
- `grep -cwE 'vmx|svm' /proc/cpuinfo`: Donanım sanallaştırma bayrağı olan mantıksal işlemci sayısı; `0` ise iç içe sanallaştırma kapalıdır ve OpenShift Local çalışmaz.
- `ls -l /dev/kvm`: KVM aygıtının varlığı.
- `id -nG … | grep -x libvirt`: Kullanıcınızın `libvirt` grubunda olduğunu bu oturumda doğrular.
- `loginctl … Linger`: `yes` ise kullanıcı servisleriniz (ör. `crc daemon`) SSH oturumu kapandığında da çalışmaya devam eder (ENV-01 Faz I).

**Örnek çıktı:**

```text
Red Hat Enterprise Linux release 10.3 (Coughlan)
8
Model name:                           Intel(R) Xeon(R) CPU @ 2.80GHz
Thread(s) per core:                   2
Core(s) per socket:                   4
               total        used        free      shared  buff/cache   available
Mem:              31           1          28           0           1          29
Swap:              0           0           0
Filesystem      Size  Used Avail Use% Mounted on
/dev/sda2       150G   32G  119G  22% /
8
crw-rw-rw-. 1 root kvm 10, 232 Dec  8 09:12 /dev/kvm
libvirt
Linger=yes
```

`/etc/redhat-release` içindeki kod adı ve işlemci modeli örnektir.

**Doğrulama:** Aşağıdaki tabloyu `~/m16/lab-16-03/standard.md` dosyasına kopyalayıp doldurun:

| Gereksinim | Resmî asgari (`openshift` preset) | Host'unuzda | Uygun mu? |
|---|---|---|---|
| Fiziksel çekirdek | 4 | | |
| Bellek | 10,5 GB (10752 MiB) | | |
| Boş disk | 35 GB | | |
| Sanallaştırma bayrağı / `/dev/kvm` | Gerekli | | |
| `libvirt` grubu | Gerekli | | |

### Adım 2 — Kurulu sürümleri görün

```bash
ls -l ~/.local/bin/crc*
crc version
crc-2.64.0 version
```

**Açıklama:**

- `ls -l ~/.local/bin/crc*`: `crc` sembolik bağının hangi programı gösterdiğini (`crc -> …/crc-2.65.0`) ve kurulu sürüm programlarını listeler.
- `crc-2.64.0 version`: Etkin olmayan sürümü, etkin sürümü değiştirmeden sorgular.

**Örnek çıktı:** ENV-01 E.3'teki gerçek çalıştırma çıktısıyla aynı biçimdedir (`crc -> /home/kullaniciadi/.local/bin/crc-2.65.0`, 2.65.0 → OpenShift 5.0.0, 2.64.0 → OpenShift 4.22.14).

**Doğrulama:** `standard.md`'ye etkin sürümü ve paketlediği OpenShift sürümünü yazın. Etkin sürüm 2.64.0 ise lab aynen geçerlidir; çıktılardaki 5.0.0 yerine 4.22.14 görürsünüz.

### Adım 3 — `crc config`: kaynakları bilinçli ayarlayın

Önce mevcut ayarlara ve bir ayarın açıklamasına bakın:

```bash
crc config view
crc config get memory
crc config --help | sed -n '1,60p'
```

**Açıklama:**

- `crc config view`: Sizin açıkça ayarladığınız değerleri listeler (`~/.crc/crc.json`). Ayarlamadığınız anahtarlar listelenmez; onların varsayılanı geçerlidir.
- `crc config get memory`: Tek bir anahtarın değerini yazar.
- `crc config --help`: Bütün anahtarları ve kısa açıklamalarını listeler. `memory` satırında asgari değeri (`must be greater than or equal to '10752'`) görmelisiniz.

Şimdi bilerek **asgarinin altında** bir değer deneyin:

```bash
crc config set memory 8192
crc config get memory
```

**Açıklama:** `crc`, `openshift` preset'inin asgarisinin altındaki bir bellek değerini kabul etmez ve bir hata iletisi verir. İkinci komut değerin değişmediğini gösterir. Gerçek kurulumlarda da aynı ilke geçerlidir: kurulum programı ve ön kontroller, asgarinin altındaki kaynakla başlamanızı engellemeye çalışır; bu engeli "aşmanın" yolunu aramayın.

**Örnek çıktı:**

```text
Value '8192' for configuration property 'memory' is invalid, reason: requires memory in MiB >= 10752
memory : 24576
```

Hata metni `crc` v2.65.0 kaynak kodundaki iletidir; `cpus` için benzeri `requires CPUs >= 4` der. İkinci satır, daha önce 24576 ayarladıysanız böyle görünür (`crc config get` çıktısının başında `-` yoktur; o biçim `crc config view`'a aittir). Hiç ayarlamadıysanız şu iletiyi görürsünüz: `Configuration property 'memory' is not set. Default value '…' is used` (`cmd/crc/cmd/config/get.go`).

Kursun standart değerlerini ayarlayın:

```bash
crc config set preset openshift
crc config set consent-telemetry no
crc config set cpus 6
crc config set memory 24576
crc config set disk-size 80
crc config set pull-secret-file ~/pull-secret.txt
crc config view
```

**Açıklama:**

- `preset openshift`: Tam OpenShift (Linux'ta varsayılan). Açıkça yazmak niyeti belgeler.
- `consent-telemetry no`: Anonim kullanım verisi gönderilmez.
- `cpus 6`, `memory 24576`, `disk-size 80`: CRC VM'inin kaynakları (vCPU, MiB, GiB). Gerekçeleri: host'a 2 vCPU ve ~8 GiB bırakmak; izlemeyi ileride açabilmek için bellek payı (açık izleme için 14336 MiB önerilir); build, image ve PVC'ler için disk payı.
- `pull-secret-file`: Pull secret dosyasının yolu. Dosya henüz yoksa bu satırı Adım 5'ten önce çalıştırın.
- Bir instance zaten varsa `cpus` ve `memory` değişiklikleri `crc stop` + `crc start` sonrasında geçerli olur. `disk-size` büyütülürse disk bir sonraki `crc start`'ta büyütülür ve VM içindeki bölüm genişletilir (`crc` v2.65.0: disk boyutu ayarı ve `growpart`). Küçültmenin desteklendiğine dair bir kanıt yoktur; disk boyutunu ilk `crc start`'tan önce ayarlayın ve sonradan yalnızca büyütün.

**Örnek çıktı (son komut):**

```text
- consent-telemetry                     : no
- cpus                                  : 6
- disk-size                             : 80
- memory                                : 24576
- preset                                : openshift
- pull-secret-file                      : /home/kullaniciadi/pull-secret.txt
```

**Doğrulama:** `standard.md`'ye her ayarı ve **bir cümlelik gerekçesini** yazın. Bu tablo ekibinizin "kurulum standardı"dır.

### Adım 4 — Ön kontroller: `crc setup --check-only`

```bash
crc setup --check-only
```

**Açıklama:** `--check-only`, `crc setup`'ın bütün ön kontrollerini çalıştırır ama hiçbir şeyi düzeltmez veya indirmez. Her `Checking …` satırı bir ön koşulu sınar.

**Örnek çıktı (kısaltılmış; ENV-01 E.4'teki gerçek `crc setup` çıktısıyla aynı kontrol satırları):**

```text
INFO Using bundle path /home/kullaniciadi/.crc/cache/crc_libvirt_5.0.0_amd64.crcbundle
INFO Checking if running as non-root
INFO Checking if running on a supported CPU architecture
INFO Checking if Virtualization is enabled
INFO Checking if KVM is enabled
INFO Checking if libvirt is installed
INFO Checking if user is part of libvirt group
INFO Checking if libvirt daemon is running
INFO Checking if a supported libvirt version is installed
INFO Checking crc daemon systemd socket units
INFO Checking if vsock is correctly configured
Your system is correctly setup for using CRC. Use 'crc start' to start the instance
```

**Doğrulama:** Aşağıdaki eşleme tablosunu `standard.md`'ye ekleyin. Sağ sütunu README 5.5–5.6'ya ve M18 planına bakarak siz doldurun: gerçek bir bare metal kurulumda bu kontrolün karşılığı nedir?

| `crc setup` kontrolü | Neyi sınar | Gerçek kurulumdaki karşılığı |
|---|---|---|
| `running as non-root` | Yetki modeli | |
| `supported CPU architecture` | x86_64 / arm64 | |
| `Virtualization is enabled`, `KVM is enabled` | Donanım sanallaştırma | |
| `libvirt is installed`, `daemon is running` | Sanallaştırma katmanı | |
| `crc daemon systemd socket units` | Ağ trafiğini taşıyan servis | |
| `Using bundle path …` | Kurulacak sürümün görüntüsü | |

### Adım 5 — Cluster'ı başlatın

> **Uyarı — Pull secret gerekir.** Bu adımdan itibaren `~/pull-secret.txt` dosyası gereklidir. Dosyayı `cat` ile ekrana basmayın, kopyasını başka yere koymayın.

```bash
ls -l ~/pull-secret.txt
time crc start
```

**Açıklama:**

- `ls -l ~/pull-secret.txt`: Dosyanın var olduğunu ve izninin `-rw-------` (600) olduğunu gösterir; içeriği göstermez.
- `crc start`: Instance yoksa bundle'daki disk görüntüsünden oluşturur, varsa başlatır. Pull secret'ı cluster'a yerleştirir, gerekirse sertifikaları yeniler ve cluster hazır olana kadar bekler. **Bu bir kurulum değildir** (README 5.8): kurulum, bundle üretilirken Red Hat'te yapıldı.
- `time`: Komutun ne kadar sürdüğünü sonunda yazar (`real` satırı). Bu ölçümü `field-notes.md`'ye yazın; ders planındaki ~25 dk tahmini bu ölçümle güncellenir.

**Beklerken:** README 5.10 (ağ ve DNS), 5.11 (iki sürüm) ve 5.12'yi (yaşam döngüsü) okuyun. Bağlantınız koparsa `tmux attach -t m16` ile geri dönün; `tmux` kullanmadıysanız yeniden bağlanıp `crc status` ile durumu kontrol edin.

**Örnek çıktı (sonu; parola maskelendi):**

```text
Started the OpenShift cluster.

The server is accessible via web console at:
  https://console-openshift-console.apps-crc.testing

Log in as administrator:
  Username: kubeadmin
  Password: *****-*****-*****-*****

Log in as user:
  Username: developer
  Password: developer
...
real    24m31.512s
user    0m3.120s
sys     0m1.904s
```

`real` süresi örnektir.

> **Uyarı:** `crc start` çıktısı `kubeadmin` parolasını açık metin olarak gösterir. Bu çıktıyı dosyaya yönlendirmeyin, ekran görüntüsü almayın; kanıt olarak kaydederken parolayı maskeleyin.

**Doğrulama:**

```bash
crc status
```

Beklenen: `CRC VM: Running` ve `OpenShift: Running (v5.0.0)` (4.22 kullanıyorsanız `v4.22.14`).

### Adım 6 — `kubeadmin` ile girin; sürümü ve sağlığı doğrulayın

```bash
eval $(crc oc-env)
crc console --credentials
oc login -u kubeadmin https://api.crc.testing:6443
oc whoami
oc get clusterversion
oc get nodes
oc get clusteroperators
```

**Açıklama:**

- `eval $(crc oc-env)`: Cluster sürümüyle eşleşen `oc`'u bu terminalin `PATH`'ine ekler. LAB-16-02'de indirdiğiniz `oc`'u değil, bunu kullanın.
- `crc console --credentials`: `kubeadmin` ve `developer` için giriş komutlarını **parolalarıyla birlikte** yazar. Parolayı bir sonraki komutta, sorulunca yapıştırmak için kullanın. Ekran paylaşıyorsanız bu komutu çalıştırmayın.
- `oc login -u kubeadmin …`: Cluster-admin yetkili geçici yönetici kullanıcısıyla giriş. Parola sorulur; komut satırına `-p` ile yazmayın (komut geçmişine kaydolur). İlk girişte cluster'ın kendinden imzalı sertifikası için onay isteyebilir.
- `oc whoami`: `kube:admin` yazmalıdır (`kubeadmin` kullanıcısının cluster içindeki adı).
- `oc get clusterversion`: CVO'nun gözünden sürüm (`VERSION`), kullanılabilirlik ve son durum iletisi.
- `oc get nodes`: Tek node ve rolleri.
- `oc get clusteroperators`: Bütün platform bileşenlerinin durumu (README 3.1).

**Örnek çıktı:**

```text
kube:admin
NAME      VERSION   AVAILABLE   PROGRESSING   SINCE   STATUS
version   5.0.0     True        False         12m     Cluster version is 5.0.0
NAME   STATUS   ROLES                         AGE   VERSION
crc    Ready    control-plane,master,worker   30d   v1.36.5
NAME                                       VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
authentication                             5.0.0     True        False         False      9m
console                                    5.0.0     True        False         False      10m
dns                                        5.0.0     True        False         False      12m
etcd                                       5.0.0     True        False         False      30d
ingress                                    5.0.0     True        False         False      11m
...
```

Node adı (`crc`), node'un `AGE` değeri ve Kubernetes sürümü **doğrulanmalı**. Node yaşının cluster'ı az önce başlatmanıza rağmen günler gösterebilmesi, OpenShift Local'ın önceden kurulmuş bir görüntü olmasının bir ipucudur; gerçek değeri gözlemleyin ve not edin.

**Doğrulama:** `standard.md`'ye "kurulum başarılı" ölçütlerini yazın: `crc status` iki satırda `Running`; `oc get clusterversion` `AVAILABLE=True`, `PROGRESSING=False`; `oc get co` çıktısında `DEGRADED=True` satır yok. Varsa adını not edin (LAB-16-05'te incelenecek).

> **İpucu:** `oc get co` çıktısında `AVAILABLE` sütunu boş veya `False` olan, ya da listede beklediğiniz hâlde görünmeyen bir Operator (ör. izleme) görebilirsiniz. OpenShift Local bazı bileşenleri kaynak tasarrufu için kapatır; bu LAB-16-05'in konusudur.

### Adım 7 — (İsteğe bağlı) 4.22 ↔ 5.0 geçişi

> **Uyarı — Yıkıcı adım:** Geçiş mevcut instance'ı içindeki **bütün** proje ve verilerle siler. Saklamak istediğiniz YAML'ları önce dışarı alın. Geçiş ve geri dönüş toplam ~1 saat sürebilir (iki `crc start`). Zamanınız yoksa bu adımı atlayın; LAB-16-04 ve LAB-16-05 iki sürümde de yapılabilir.

Bu adım ENV-01 kılavuzundaki H.5 prosedürüdür; burada yalnızca komutlar ve neyi gözlemleyeceğiniz verilir. Örnek: 5.0'dan 4.22'ye.

```bash
crc stop
crc delete -f
ln -sfn ~/.local/bin/crc-2.64.0 ~/.local/bin/crc
crc version
crc setup
time crc start
```

**Açıklama:** `crc delete -f` instance'ı siler ama bundle önbelleğini silmez; `ln -sfn` etkin programı 2.64.0'a çevirir; `crc setup` 2.64.0'ın ön kontrollerini ve `crc daemon` servisini yeniden ayarlar, bundle önbellekte yoksa indirir (6,33 GB); `crc start` 4.22.14 cluster'ını oluşturur. `cpus`, `memory`, `disk-size`, `pull-secret-file` ayarları korunur. Her komutun ayrıntısı ENV-01 H.5'tedir.

**Doğrulama:**

```bash
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
oc get clusterversion
oc version
```

Beklenen: `VERSION` sütununda `4.22.14`; `oc version` istemci ve sunucuda 4.22.14. Yeni cluster'ın sertifikası farklı olduğu için `oc login` yeniden onay isteyebilir.

5.0'a dönmek için aynı adımlarda `crc-2.64.0` yerine `crc-2.65.0` yazın. Hangi sürümde kalacağınızı `standard.md`'ye yazın.

**Gözlem soruları (`standard.md`'ye):** Geçişin hangi adımı en uzun sürdü? `crc setup` bundle indirdi mi? `oc get nodes` çıktısındaki Kubernetes sürümü ne oldu? Bu süreç gerçek bir cluster'ın "yükseltmesi" midir? (README 5.8, 5.11)

## Sonuç Doğrulaması

- [ ] `standard.md` dosyasında host gereksinim tablosu, `crc config` ayarları ve gerekçeleri, ön kontrol eşleme tablosu, "kurulum başarılı" ölçütleri var.
- [ ] `crc status`: `CRC VM: Running`, `OpenShift: Running`.
- [ ] `oc whoami` → `kube:admin`; `oc get clusterversion` → `AVAILABLE=True`.
- [ ] `crc start` süresi ölçüldü ve `instructor/field-notes.md` (sahibi) veya kendi notunuza yazıldı.
- [ ] (İsteğe bağlı) Diğer sürüme geçildi ve `oc get clusterversion` yeni sürümü gösterdi.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `crc config set memory 8192` hata verdi | Beklenen: değer preset asgarisinin altında | Adım 3'teki gibi 24576 (veya asgariden büyük bir değer) |
| `crc start`: `Failed to load pull secret` benzeri hata | `pull-secret-file` yolu yanlış veya dosya geçersiz JSON | `crc config get pull-secret-file`; ENV-01 F.2'deki `python3` kontrolü |
| `crc setup --check-only`: `user is part of libvirt group` hatası | Grup üyeliği bu oturumda etkin değil | Çıkıp yeniden bağlanın |
| `crc start` zaman aşımı | İç içe sanallaştırma yavaşlığı, bellek baskısı | `crc status`; `free -h`; `crc stop` + `crc start`; ENV-01 Faz I |
| SSH koptu, `crc start` yarıda kaldı mı bilinmiyor | Oturum kapanınca komut da durdu | Yeniden bağlanın, `crc status`; gerekirse `crc start`'ı tekrar çalıştırın. Bir dahaki sefere `tmux` |
| `oc login`: `x509: certificate signed by unknown authority` uyarısı | Kendinden imzalı sertifika | OpenShift Local'da beklenen; giriş sırasında onaylayın. Gerçek cluster'da güvenilir bir CA kullanılır |
| `oc whoami` `developer` yazıyor | Önceki bir labdan kalan bağlam | `oc login -u kubeadmin …` |
| Geçişten sonra `crc start` eski sürümü açtı | `crc delete` atlandı veya bağ yanlış | `ls -l ~/.local/bin/crc`, `crc version`; ENV-01 H.5'i baştan uygulayın |

## Temizlik

Instance'ı **silmeyin**; LAB-16-04 ve LAB-16-05 onu kullanır. Oturumu kapatacaksanız:

```bash
crc stop
crc status
```

**Açıklama:** `crc stop` CRC VM'ini düzgünce kapatır; instance ve ayarlar yerinde kalır. `crc status` `CRC VM: Stopped` göstermelidir.

Ardından Cloud Shell'de veya Mac'te GCP VM'ini durdurun (ENV-01 H.2):

```bash
gcloud compute instances stop "$VM_NAME" --zone="$ZONE"
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="value(status)"
```

Beklenen: `TERMINATED` (VM durduruldu; silinmedi).

**Temizliği doğrulama:** `crc config` ayarları ve `~/m16/lab-16-03/standard.md` kalır; bunlarda sır yoktur. `~/pull-secret.txt` yerinde ve mod 600'dür.

## Challenge

1. **Elle ↔ betik:** ENV-01 kılavuzundaki `20-install-crc.sh --help` ve `30-start-crc.sh --help` çıktılarını okuyun. Bu labda elle yaptığınız her adımın betikteki karşılığını bir tabloyla gösterin. Betik, sizin elle yapmadığınız hangi denetimi yapıyor?
2. **Kaynak deneyi:** `crc stop`, `crc config set memory 20480`, `crc start`. `crc status` çıktısındaki `RAM Usage` satırı nasıl değişti? Cluster sağlıklı açıldı mı? Sonra değeri 24576'ya geri alın ve yeniden başlatın.
3. **Standart belgesi:** `standard.md`'yi, yeni bir geliştiricinin yalnızca bu dosyayla kurulum yapabileceği bir "kurulum standardı" sayfasına dönüştürün (amaç, ön koşul, ayarlar ve gerekçeleri, başarı ölçütleri, geçiş prosedürü, sır kuralları).

**İpucu:** Betiklerin seçeneksiz çalıştırılması yalnızca planı gösterir; değişiklik yapmaz. (Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–4 ~30 dk, `crc start` ~25 dk (bekleme), Adım 6 ~10 dk, temizlik ~5 dk. Sınıfta `crc start`'ı ders öncesinde başlatmalarını isteyebilirsiniz; o durumda Adım 5'i `crc status` ile geçin ve beklemeyi Adım 3–4'ün tartışmasına kullanın.
- **Bekleme sırasında anlatılacak:** README 5.10 (user-mode ağ, `/etc/hosts`, `dig` ↔ `getent`) ve 5.12 (yaşam döngüsü komutları tablosu). Slaytlarda S7 bölümü bu bekleme için ayrılmıştır.
- **Vurgulanacak noktalar:** (1) `crc start` bir kurulum değildir; görüntüden açılıştır. (2) Ayar doğrulaması bir korumadır. (3) Ön kontrol listesi, M18'deki helper ön kontrolünün küçük kardeşidir. (4) `kubeadmin` parolası sırdır.
- **Takılma noktaları:** Pull secret dosyasının yolu ve izni; `libvirt` grubu için yeniden bağlanmayı unutmak; SSH kopunca `crc start`'ın yarıda kalması (`tmux` önerin); `eval $(crc oc-env)` unutulunca LAB-16-02'deki `oc`'un veya hiç `oc`'un bulunmaması.
- **Adım 7 kararı:** Sınıfta Adım 7'yi herkese yaptırmayın (~1 saat). Eğitmen demosu olarak gösterin veya ödeve verin. Öğrencilerin yarısı 4.22, yarısı 5.0'da kalırsa LAB-16-05'teki karşılaştırma zenginleşir.
- **Sınıf ortamı:** Her öğrencinin kendi GCP projesi ve VM'i vardır; ders sonunda herkesin `crc stop` + VM durdurma yaptığını kontrol edin (`TERMINATED`).
- Ayrıntılı zaman planı ve demo: `instructor/notes.md`, `instructor/demo-script.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (hedef: `ENV-01 (GCP VM)`, RHEL 10.3, OpenShift Local 2.65.0 / 5.0.0 ve 2.64.0 / 4.22.14). ENV-01 Faz A–E'nin gerçek çalıştırması (2026-12-07) bu labın Adım 1–4 ön koşullarını sağlar; labın kendisi çalıştırılmadı |
| Kanıt | — (`evidence/LAB-16-03/` henüz yok) |
| Statik kontrol | `crc config` anahtar adları (`cpus`, `memory`, `disk-size`, `pull-secret-file`, `preset`, `consent-telemetry`, `network-mode`, `modify-hosts-file`) ve bellek asgarisi açıklaması `crc-org/crc` v2.65.0 `pkg/crc/config/settings.go` içinde doğrulandı |
| Açık engeller | Pull secret bekleniyor (Adım 5–7). Gözlenmeli (VM provası): `crc start` süresi; node adı `crc`, node yaşı ve Kubernetes sürümü; `oc whoami` çıktısı `kube:admin`; geçiş süresi; RHEL 10.3'te `crc start`'ın başarısı. Teknik incelemede kaynak koddan çözülenler (2026-12-08): instance yokken `crc status` çıktısı; `memory` ve `cpus` hata metinleri; `crc config get` biçimi; `disk-size` büyütme davranışı |

## Kaynaklar

- OpenShift Local kurulum, asgari gereksinimler, yükseltme prosedürü, iç içe sanallaştırma: <https://crc.dev/docs/installing/> — 2026-12-07
- `crc config` anahtarları ve varsayılanlar: <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/config/settings.go> — 2026-12-08
- Preset asgarileri, bundle boyutları: `versions.yaml` → `openshift_local`, `openshift_local_previous` — 2026-12-07
- Kurs ortamı (Faz E–H, sürüm geçişi H.5, sorun giderme Faz I): [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md)
