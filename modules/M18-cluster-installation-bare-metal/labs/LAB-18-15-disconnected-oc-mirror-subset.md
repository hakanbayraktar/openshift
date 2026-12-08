# LAB-18-15 — Bağlantısız Kurulumun Alt Kümesi: Mirror Registry ve `oc-mirror` v2

Bu labda internete çıkamayan (bağlantısız, disconnected) bir sahada OpenShift kurmak için gereken ek işleri küçük ve güvenli bir alt kümeyle uygularsınız: helper'a **mirror registry for Red Hat OpenShift** (3.0.0, **Teknoloji Önizlemesi**, Technology Preview; bkz. B.2) kurar, `oc-mirror` v2 ile küçük bir imaj kümesini önce diske sonra bu registry'ye aktarır, üretilen `ImageDigestMirrorSet`/`ImageTagMirrorSet` dosyalarını incelersiniz. OpenShift release'inin tamamını aynalamak onlarca GB veri ve saatler ister; bunu yalnızca **kuru çalıştırma (dry run)** ile ölçersiniz; kurulum dosyalarına yansıyan değişiklikleri plan düzeyinde okursunuz.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 (ileri konu önizlemesi) |
| **Süre** | ~60 dk (Bölüm A ~10 · B ~15 · C ~15 · D ~10 · E ~10; tahmin, ölçülmedi) |
| **Uyumlu ortamlar** | `ENV-12` (sınırlı uygulama: tek RHEL VM'de mirror registry + küçük imaj kümesi) · ENV-07/ENV-08 helper'ı (aynı adımlar) · Bölüm E: plan düzeyi |
| **Gerekli yetki** | Helper/VM'de `sudo` (registry kurulumu, sertifika güveni, firewalld). Kurulu bir cluster'a uygulama adımları (Bölüm E) `cluster-admin` ister |
| **Öğrenci başına ortam** | Bir RHEL 9+ VM, ~20 GB boş disk (alt küme için tahmin), internet erişimi (`registry.redhat.io`). Sınıfta öğrenci başına bir VM veya eğitmen demosu |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu lab hiçbir ortamda çalıştırılmadı. Komutlar openshift-docs `enterprise-5.0` ve `enterprise-4.22` modüllerinden alındı; çalıştırılmadıkları için çıktıları **örnek çıktıdır** ve komutların hepsi bir prova turunda **doğrulanmalıdır**.

> **Uyarı — Maliyet ve disk:** Kursun onaylı bulut bütçesi sıfırdır. `ENV-12` mevcut bir VM'de (ör. kursun prova VM'i) yalnızca **var olan disk** üzerinde çalışır; bu lab için yeni disk, yeni VM veya daha büyük makine tipi açmak ücretli kaynaktır ve önce sahibin açık onayını ister. Bölüm D'deki release aynalamasını **kuru çalıştırma dışında** yapmayın: resmî doküman mirror registry için en az ~50 GB, sürüm akışı başına 1 TB'a kadar disk önerir.

> **Uyarı — Sırlar:** Pull secret, mirror registry yönetici parolası (`/var/lib/quay/auth/admin-password`) ve kimlik bilgisi dosyası (`auth.json`) sırdır. Ekrana basmayın, `evidence/` altına koymayın. ENV-12'de VM'in iç alan adı (`hostname -f`) bulut proje adını içerebilir; dosyalara ve kanıtlara yazmayın, bu labda yerine `mirror.lab.example.com` kullanılır.

## İçindekiler

- [Amaç](#amaç) · [Seviye & Süre](#seviye--süre) · [Ön Koşullar](#ön-koşullar) · [Uyumlu Ortamlar](#uyumlu-ortamlar) · [Senaryo](#senaryo)
- [Adımlar](#adımlar): A Kavram ve akışlar · B Araçlar ve mirror registry · C Alt kümeyi aynalama (diske, sonra registry'ye) · D Release için kuru çalıştırma · E Kurulum ve cluster tarafı (plan düzeyi)
- [Sonuç Doğrulaması](#sonuç-doğrulaması) · [Sık Karşılaşılan Hatalar](#sık-karşılaşılan-hatalar) · [Temizlik](#temizlik) · [Challenge](#challenge) · [Eğitmen Notu](#eğitmen-notu) · [Doğrulama Durumu](#doğrulama-durumu) · [Kaynaklar](#kaynaklar)

## Amaç

Bu lab sonunda:

- Bağlantısız kurulumun bağlantılı kuruluma göre ek gereklerini (mirror registry, imaj eşlemesi, güven paketi, yerel DNS/NTP) **listeleyebileceksiniz**.
- `oc-mirror` v2'nin üç akışını (diske, diskten registry'ye, registry'den registry'ye) **ayırt edebileceksiniz**.
- Mirror registry for Red Hat OpenShift'i **kurabilecek** ve bir `ImageSetConfiguration` dosyası **yazabileceksiniz**.
- Küçük bir imaj kümesini diske ve diskten registry'ye **aynalayabilecek**, üretilen `cluster-resources` dosyalarını **açıklayabileceksiniz**.
- Agent-based kurulum için `install-config.yaml`'a eklenecek alanları (`imageDigestSources`, `additionalTrustBundle`) ve dokümandaki alan adı tutarsızlığını **açıklayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli, kısmen plan düzeyi
- **Dağılım:** A ~10 dk (okuma) · B ~15 dk · C ~15 dk (indirme hızına bağlı) · D ~10 dk · E ~10 dk (okuma, tartışma) · Temizlik ~5 dk
- Süreler tahminidir. İndirme süresi bağlantınıza göre çok değişir.

## Ön Koşullar

- [ ] M16 5.7 (bağlantısız kavramı) ve M18 README 5.12 okundu.
- [ ] RHEL 9 veya üstü bir makine: ENV-07/ENV-08 helper'ı ya da ENV-12 VM'i. Podman 4.4 veya üstü.
- [ ] `oc` kurulu (`oc version --client`).
- [ ] Pull secret `~/pull-secret.txt` (mod `600`).
- [ ] İnternet erişimi: `registry.redhat.io`, `quay.io` ve Red Hat indirme sayfası.
- [ ] Boş disk: alt küme için ~20 GB yeterli olmalı (tahmin, doğrulanmalı). Kontrol aşağıda.

**Ön kontrol:**

```bash
cat /etc/redhat-release
podman --version
oc version --client
df -h /var/lib "$HOME"
umask
```

**Açıklama:**

- `podman --version`: Mirror registry for Red Hat OpenShift, Podman 4.4 veya üstünü ister.
- `df -h /var/lib "$HOME"`: Registry verisi `/var/lib/quay` altına, `oc-mirror` arşivi ve önbelleği ev dizininize yazılır. İkisinde de yer olmalı.
- `umask`: Resmî doküman `oc-mirror` kullanan sistemde `umask` değerinin `0022` olmasını ister. Farklıysa bu oturum için `umask 0022` çalıştırın.

**Örnek çıktı:**

```text
Red Hat Enterprise Linux release 10.1 (...)
podman version 5.x.x
Client Version: 5.0.3
Filesystem      Size  Used Avail Use% Mounted on
/dev/sda3        99G   31G   68G  32% /
/dev/sda3        99G   31G   68G  32% /
0022
```

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-12` (tek RHEL VM) | Bölüm A–D uygulanabilir (doğrulanmalı) | Yalnızca küçük alt küme; release aynalaması kuru çalıştırma. Yeni disk/VM ücretlidir, onay ister. Registry portu bulut güvenlik duvarında **açılmaz** |
| ENV-07 / ENV-08 helper | Bölüm A–D uygulanabilir (doğrulanmalı) | Helper diski yetmeyebilir; release'in tamamı için ayrı disk gerekir |
| Kurulu bir cluster (ENV-07/08) | Bölüm E'nin cluster adımları | `cluster-admin`. Gerçek bağlantısız kurulum bu labda planlanmadı |
| Developer Sandbox / OpenShift Local | Uygun değil | Cluster düzeyinde imaj eşlemesi ve registry kurulumu yetki ister |

## Senaryo

Bir savunma sanayii müşterisinin veri merkezi internete kapalı. Kurulumun her adımını, internete çıkan ayrı bir "aktarma" makinesinde hazırlayıp çıkarılabilir bir diskle içeri taşımanız gerekiyor. Müşteri sizden şunu istiyor: "Bize hangi makinenin, ne kadar diskin, hangi dosyaların içeri girmesi gerektiğini gösterin." Bu labda aynı makineyi hem dışarıdaki aktarma makinesi hem içerideki registry sunucusu gibi kullanarak akışı küçük ölçekte prova edersiniz.

## Adımlar

### Bölüm A — Kavram: bağlantısız kurulumda neler değişir?

Bağlantılı kurulumda node'lar imajları doğrudan `quay.io` ve `registry.redhat.io`'dan çeker. Bağlantısız kurulumda bu imajlar önce iç ağdaki bir **mirror registry**'ye kopyalanır; cluster'a "şu kaynağı istediğinde şu aynaya git" diyen eşlemeler verilir.

| Gerek | Neden | Bu labda |
|---|---|---|
| Mirror registry | Node'ların imaj çekeceği iç kaynak. Cluster'daki her makine erişebilmeli; resmî doküman bu registry'nin üretimde yüksek erişilebilir olmasını ister | Bölüm B (mirror registry for Red Hat OpenShift) |
| `oc-mirror` v2 | Release, Operator ve ek imajları aynalar; cluster'a uygulanacak eşleme dosyalarını üretir | Bölüm C, D |
| İmaj eşlemesi | Kurulumda `install-config.yaml` içinde, kurulumdan sonra `ImageDigestMirrorSet` / `ImageTagMirrorSet` nesneleriyle | Bölüm C (üretim), E (kullanım) |
| Güven paketi | Mirror registry çoğunlukla kendinden imzalı sertifika kullanır; node'lar bu CA'ya güvenmeli (`additionalTrustBundle`) | Bölüm B (CA), E |
| Yerel DNS ve NTP | Genel DNS ve genel NTP havuzu yoktur | LAB-18-02/03; `verify-dns.sh --offline` |
| Kurulum yöntemi | Agent-based Installer bu ortam için tasarlanmıştır. Assisted Installer'ın bulut hizmeti (SaaS) bağlantısız sahada **kullanılamaz** | Bölüm E |

**`oc-mirror` v2 akışları** (resmî doküman):

| Akış | Komut biçimi | Ne zaman |
|---|---|---|
| Diske (mirror to disk) | `oc mirror -c <isc> file://<dizin> --v2` | Dışarıdaki aktarma makinesinde; imajlar bir arşive yazılır |
| Diskten registry'ye (disk to mirror) | `oc mirror -c <isc> --from file://<dizin> docker://<registry> --v2` | İçeride; arşiv iç registry'ye yüklenir |
| Registry'den registry'ye (mirror to mirror) | `oc mirror -c <isc> --workspace file://<dizin> docker://<registry> --v2` | Kısmen bağlantısız: aynı makine hem internete hem iç registry'ye erişir |

> **Not:** Resmî doküman, diske ve diskten registry'ye adımlarında **aynı `oc-mirror` sürümünü** kullanmanızı ister; farklı sürümler farklı katalog etiketleri üretebilir ve ikinci adım başarısız olur. Eski `oc adm release mirror` komutu kullanımdan kaldırılmıştır (README 5.12); bu kursta yalnızca `oc-mirror` v2 kullanılır ve v2 hâlâ `--v2` bayrağıyla çağrılır.

**Doğrulama:** Senaryodaki müşteri için hangi akışı seçerdiniz? (Beklenen: veri merkezi tamamen kapalı olduğu için "diske" + "diskten registry'ye".)

### Bölüm B — Araçlar ve mirror registry

**B.1 — `oc-mirror` eklentisini kurun.** Resmî doküman eklentiyi Red Hat Hybrid Cloud Console'un **Downloads** sayfasından ("OpenShift disconnected installation tools" bölümü, "OpenShift Client (oc) mirror plugin") indirmenizi söyler. İşletim sisteminize uyan derlemeyi seçin. İndirdiğiniz arşiv `~/Downloads/oc-mirror.tar.gz` olsun:

```bash
mkdir -p ~/m18/lab-18-15/bin && cd ~/m18/lab-18-15/bin
tar xvzf ~/Downloads/oc-mirror.tar.gz
chmod +x oc-mirror
sudo mv oc-mirror /usr/local/bin/
oc mirror --v2 --help | head -5
```

**Açıklama:**

- `tar xvzf`: Arşivi açar; içinden tek bir `oc-mirror` dosyası çıkar.
- `chmod +x`: Dosyayı çalıştırılabilir yapar.
- `sudo mv … /usr/local/bin/`: `oc`, `PATH` içinde `oc-<ad>` biçimindeki dosyaları eklenti olarak bulur; `oc mirror` komutu bu dosyayı çalıştırır. **Dosyanın adını değiştirmeyin**; resmî doküman bunu açıkça yasaklar.
- `oc mirror --v2 --help`: Kurulumu doğrular.

> **Not — 4.22 ve 5.0 farkı (doğrulanmalı):** 2026-12-08 tarihinde `mirror.openshift.com` üzerindeki `stable-4.22` istemci dizininde `oc-mirror.tar.gz` ve `oc-mirror.rhel9.tar.gz` bulunuyordu; `stable-5.0` dizininde ise `oc-mirror` arşivi yoktu. Bu yüzden resmî yola, yani konsolun Downloads sayfasına gidin. RHEL 10 için ayrı bir derleme olup olmadığı doğrulanmalıdır.

**B.2 — Mirror registry for Red Hat OpenShift'i indirin.** Resmî doküman bu aracın da konsolun Downloads sayfasından indirilmesini söyler. Bu lab, doküman sürümü **3.0** olan aracı anlatır: tek bir Go ikilisi, Podman konteyneri olarak çalışan ve systemd Quadlet birimiyle yönetilen (`quay.service`) hafif bir OCI registry; web arayüzü yoktur.

> **Uyarı — Teknoloji Önizlemesi:** Mirror registry for Red Hat OpenShift 3.0.0 bir **Teknoloji Önizlemesidir** (Technology Preview; sürüm notu: 23 Kasım 2026). Teknoloji Önizlemesi özellikleri Red Hat'in üretim hizmet seviyesi anlaşmaları (SLA) kapsamında değildir, işlevsel olarak eksik olabilir ve üretimde kullanılması önerilmez. Desteklenen GA hattı 2.0.x'tir; 2.0.x'in kurulum bayrakları farklıdır ve bu labdaki komutlarla çalışmaz. Bu lab 3.0'ı yalnızca öğrenme amacıyla kullanır; müşteri sahasında destek durumunu güncel sürüm notundan kontrol edin.

> **Uyarı — Sürüm farkı (doğrulanmalı):** 2026-12-08 tarihinde `mirror.openshift.com/pub/cgw/mirror-registry/latest/` dizini 2.0.13 dosyalarını gösteriyordu; 3.0.0 ayrı bir dizindeydi. 2.0.x sürümlerinin kurulum bayrakları farklıdır. İndirdiğiniz sürümün 3.0 veya üstü olduğundan emin olun; değilse aşağıdaki komutlar çalışmaz.

```bash
mkdir -p ~/m18/lab-18-15/mirror-registry && cd ~/m18/lab-18-15/mirror-registry
tar -xzf ~/Downloads/mirror-registry-amd64.tar.gz
chmod +x mirror-registry
ls -lh
```

**Açıklama:** Arşivden `mirror-registry` ikilisi ve bağlantısız kurulum için registry konteyner imajını içeren `image-archive.tar` çıkar (dosya adları doğrulanmalı).

**B.3 — Registry adını belirleyin.** Registry'nin TLS sertifikası bu adla üretilir ve istemciler bu adla bağlanır.

- **Helper (ENV-07/08):** LAB-18-02 DNS'inde `helper.lab.example.com` zaten çözülür:

  ```bash
  MIRROR_HOST=helper.lab.example.com
  ```

- **ENV-12 (tek VM):** Kurgusal bir ad kullanın ve yalnızca bu makinede çözülmesini sağlayın:

  ```bash
  MIRROR_HOST=mirror.lab.example.com
  echo "127.0.0.1 ${MIRROR_HOST}  # m18-lab-18-15" | sudo tee -a /etc/hosts
  getent hosts "${MIRROR_HOST}"
  ```

**Açıklama:** `tee -a` satırı `/etc/hosts` dosyasının sonuna ekler; sondaki `# m18-lab-18-15` yorumu Temizlik'te bu satırı bulmanızı sağlar. `getent hosts` adın çözüldüğünü gösterir. Resmî doküman, adın DNS'te veya registry'ye erişecek **her istemcinin** `/etc/hosts` dosyasında çözülmesini ister; ENV-12'de istemci yalnızca bu makinedir.

**B.4 — Kurun.** Bağlantısız kurulum yolunu (konteyner imajını arşivden yükleme) kullanın; böylece içerideki sunucuda yapacağınız işin aynısını prova edersiniz:

```bash
cd ~/m18/lab-18-15/mirror-registry
sudo ./mirror-registry install \
  -data-dir /var/lib/quay \
  -hostname "${MIRROR_HOST}" \
  -image-archive image-archive.tar
sudo systemctl status quay.service --no-pager | head -5
sudo ss -ltnp | grep ':8443'
```

**Açıklama:**

- `-data-dir /var/lib/quay`: Veritabanı, imaj deposu, TLS sertifikaları ve kimlik bilgileri bu dizinde durur (varsayılan da budur). Disk planı bu dizine göre yapılır.
- `-hostname`: Sertifikanın ve registry adresinin adı. Verilmezse makinenin tam adı (FQDN) otomatik algılanır; ENV-12'de bu, proje adını içeren iç bulut adı olabileceğinden açıkça verin.
- `-image-archive image-archive.tar`: Registry konteyner imajını internetten çekmek yerine arşivden yükler. Bağlı bir makinede bu bayrak verilmezse imaj otomatik çekilir.
- Varsayılan port `8443`'tür. Kurulum sonunda yönetici kullanıcı adı ve registry adresi ekrana yazılır; parolayı **ekran görüntüsüne almayın**. Parola ayrıca `/var/lib/quay/auth/admin-password` dosyasında durur.
- `systemctl status quay.service`: Registry'nin systemd hizmeti olarak çalıştığını gösterir.
- `ss -ltnp | grep ':8443'`: 8443 portunun dinlendiğini gösterir. Helper'da 8443 başka bir hizmette değildir (HAProxy: 6443, 22623, 80, 443, 9000; httpd: 8080).

**Örnek çıktı (son iki komut):**

```text
● quay.service - ...
     Loaded: loaded (/etc/containers/systemd/quay.container; generated)
     Active: active (running) since ...
LISTEN 0      4096       *:8443       *:*    users:(("conmon",...))
```

> **Not:** Kurulum günlük biçimi varsayılan olarak JSON'dur. Okumayı kolaylaştırmak için `-log-format text` ekleyebilirsiniz (resmî bayrak listesi).

**B.5 — Sertifikaya güvenin ve giriş yapın.**

```bash
sudo cp /var/lib/quay/ssl.cert /etc/pki/ca-trust/source/anchors/m18-mirror-registry.crt
sudo update-ca-trust
umask 0022
mkdir -p "${XDG_RUNTIME_DIR}/containers"
install -m 0600 ~/pull-secret.txt "${XDG_RUNTIME_DIR}/containers/auth.json"
sudo cat /var/lib/quay/auth/admin-password | podman login -u admin --password-stdin "${MIRROR_HOST}:8443"
python3 -c 'import json,os; print(sorted(json.load(open(os.path.expandvars("${XDG_RUNTIME_DIR}/containers/auth.json")))["auths"]))'
```

**Açıklama:**

- `cp … anchors/` + `update-ca-trust`: Registry'nin kendinden imzalı sertifikasını sistemin güven deposuna ekler. Böylece `podman` ve `oc-mirror` `--tls-verify=false` olmadan bağlanır. Dosyaya ayırt edici bir ad verdiniz; Temizlik'te bu adla silinecek.
- `install -m 0600 ~/pull-secret.txt …/auth.json`: Resmî doküman pull secret'ı `oc-mirror` için `$XDG_RUNTIME_DIR/containers/auth.json` olarak kaydetmenizi söyler; `oc-mirror` bu dosyayı varsayılan kimlik dosyası olarak okur. `0600` yalnızca sizin okuyabileceğiniz anlamına gelir.
- `sudo cat … | podman login --password-stdin`: Parolayı ekrana veya komut satırına (`ps` çıktısına) düşürmeden girer. Dokümandaki `-p $(cat …)` biçimi de çalışır ama parolayı süreç listesinde görünür kılar. `podman login` mirror registry kimlik bilgisini aynı `auth.json` dosyasına ekler.
- `python3 -c …`: `auth.json` içindeki registry **adlarını** yazar, kimlik bilgilerini yazmaz.

**Örnek çıktı (son iki komut):**

```text
Login Succeeded!
['cloud.openshift.com', 'mirror.lab.example.com:8443', 'quay.io', 'registry.connect.redhat.com', 'registry.redhat.io']
```

> **Uyarı:** Bu `auth.json` dosyası artık hem Red Hat kimlik bilgilerinizi hem de mirror registry'ye **yazma** yetkisi veren yönetici bilgisini taşır. Resmî doküman bu dosyanın cluster kurulumunda pull secret olarak **kullanılmamasını** açıkça söyler: kullanılırsa cluster'daki her makine mirror registry'ye yazabilir.

**B.6 — (Yalnızca helper'da, isteğe bağlı) Node'ların erişimi.** Gerçek bir bağlantısız kurulumda node'lar 8443'e bağlanmalıdır:

```bash
sudo firewall-cmd --permanent --zone="$(cat ~/m18-fw-zone.txt)" --add-port=8443/tcp
sudo firewall-cmd --reload
```

**Açıklama:** LAB-18-03'teki firewalld düzenine bir port ekler. `--zone`, LAB-18-03 Adım 0'da kaydettiğiniz makine ağı bölgesidir; vermezseniz kural varsayılan bölgeye gider ve bu bölge makine ağının bölgesi olmayabilir (bazı bulut imajlarında varsayılan bölge `trusted`'dır). **ENV-12'de bu adımı atlayın** ve bulut güvenlik duvarında 8443'ü açmayın; registry yalnızca yerelden kullanılır.

### Bölüm C — Küçük bir alt kümeyi aynalama

Önce yalnızca tek bir küçük imajdan oluşan bir imaj kümesi tanımlayın. Bu, akışın tamamını (diske → diskten registry'ye → `cluster-resources`) birkaç dakikada ve az diskle gösterir.

Dosya kursta hazırdır: [`labs/files/lab-18-15/isc-subset.yaml`](files/lab-18-15/isc-subset.yaml). Çalışma dizinine kopyalayıp okuyun:

```bash
mkdir -p ~/m18/lab-18-15/{config,archive,cache}
cp ~/openshift/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-15/isc-subset.yaml ~/m18/lab-18-15/config/isc-subset.yaml
grep -vE '^\s*(#|$)' ~/m18/lab-18-15/config/isc-subset.yaml
```

Dosyanın YAML kısmı (yorumlar hariç):

```yaml
kind: ImageSetConfiguration
apiVersion: mirror.openshift.io/v2alpha1
mirror:
  additionalImages:
    - name: registry.redhat.io/ubi9/ubi-minimal:latest
```

**Açıklama:**

- `kind: ImageSetConfiguration`, `apiVersion: mirror.openshift.io/v2alpha1`: `oc-mirror` v2'nin imaj kümesi biçimi (5.0 ve 4.22 dokümanlarında aynı).
- `mirror.additionalImages`: Release ve Operator dışındaki ek imajlar. Resmî doküman bu listede registry adının **açıkça** yazılmasını ister (`registry.redhat.io/...`); yazılmazsa imajlar beklenmedik yollara aynalanır.
- `ubi-minimal`: Küçük bir Red Hat temel imajıdır; boyutu bağlantı ve disk açısından sınıf için uygundur.

**C.1 — Kuru çalıştırma.** Hiçbir imaj kopyalamadan neyin kopyalanacağını görün:

```bash
cd ~/m18/lab-18-15
oc mirror -c config/isc-subset.yaml file://$HOME/m18/lab-18-15/archive \
  --cache-dir $HOME/m18/lab-18-15/cache --dry-run --v2
ls archive/working-dir/dry-run/ 2>/dev/null || find archive -name 'mapping.txt' -o -name 'missing.txt'
```

**Açıklama:**

- `-c`: İmaj kümesi dosyası.
- `file://…/archive`: Diske akışının hedef dizini. Mutlak yol kullanın.
- `--cache-dir`: İmaj katmanlarının kalıcı önbelleği. Varsayılanı ev dizininizin altındadır; açıkça vermek, Temizlik'te neyi sileceğinizi bilmenizi sağlar. Resmî doküman bu önbelleğin her başarılı aynalamadan sonra yedeklenmesini önerir; artımlı aynalama buna dayanır.
- `--dry-run`: Yalnızca `mapping.txt` (kaynak → hedef eşlemesi) ve `missing.txt` (önbellekte olmayan imajlar) dosyalarını yazar.
- İkinci satır bu dosyaların yerini bulur (konumu doğrulanmalı).

**C.2 — Diske aynalama:**

```bash
oc mirror -c config/isc-subset.yaml file://$HOME/m18/lab-18-15/archive \
  --cache-dir $HOME/m18/lab-18-15/cache --v2
ls -lh archive/
du -sh archive cache
```

**Açıklama:** İmajlar önbelleğe indirilir ve `archive/` altında `mirror_*.tar` biçiminde bir arşive paketlenir. Resmî doküman ayrıca `working-dir` altında **özete sabitlenmiş** (pinned by digest) bir `ImageSetConfiguration` ve `DeleteImageSetConfiguration` üretildiğini söyler; böylece içeride her zaman aynı imaj kurulur. Gerçek sahada içeri taşıyacağınız şey bu arşiv dosyası ve aynı `oc-mirror` ikilisidir.

**Örnek çıktı (kısaltılmış):**

```text
... [INFO]   : mirroring images ...
... [INFO]   : === Results ===
... [INFO]   : ✓ 1 / 1 additional images mirrored successfully
...
-rw-r--r--. 1 user user  38M Dec  8 11:02 mirror_000001.tar
drwxr-xr-x. 5 user user 4.0K Dec  8 11:02 working-dir
39M  archive
38M  cache
```

**C.3 — Diskten registry'ye:**

```bash
oc mirror -c config/isc-subset.yaml --from file://$HOME/m18/lab-18-15/archive \
  docker://${MIRROR_HOST}:8443 --cache-dir $HOME/m18/lab-18-15/cache --v2
ls archive/working-dir/cluster-resources/
```

**Açıklama:**

- `--from file://…`: Arşivin bulunduğu dizin.
- `docker://${MIRROR_HOST}:8443`: Hedef registry. Dahili OpenShift imaj registry'si (Image Registry) aynalama hedefi **olamaz**; resmî doküman Docker V2-2 destekleyen ayrı bir registry ister.
- `cluster-resources/`: Cluster'a uygulanacak eşleme dosyaları burada üretilir.

**Örnek çıktı (`ls`):**

```text
itms-oc-mirror.yaml
```

Resmî dokümana göre `ImageTagMirrorSet` (ITMS), en az bir imaj **etiketle** (`:latest`) aynalandığında; `ImageDigestMirrorSet` (IDMS) en az bir imaj **özetle** (`@sha256:…`) aynalandığında üretilir. Bu alt kümede tek imaj etiketle istendiği için yalnızca ITMS beklenir (doğrulanmalı). Release aynalamasında release imajları özetle istendiği için `idms-oc-mirror.yaml` ve imza dosyası (`signature-configmap`) da üretilir.

```bash
cat archive/working-dir/cluster-resources/itms-oc-mirror.yaml
podman pull "${MIRROR_HOST}:8443/ubi9/ubi-minimal:latest"
```

**Açıklama:** ITMS dosyası sır içermez; `source: registry.redhat.io/ubi9/ubi-minimal` ve `mirrors: [ mirror.lab.example.com:8443/ubi9/ubi-minimal ]` benzeri bir eşleme görmelisiniz (alan adları ve yol doğrulanmalı). `podman pull` imajın gerçekten registry'den çekilebildiğini kanıtlar.

**Örnek çıktı (`cat`, kısaltılmış):**

```yaml
apiVersion: config.openshift.io/v1
kind: ImageTagMirrorSet
metadata:
  name: itms-generic-0
  annotations:
    createdBy: oc-mirror v2
spec:
  imageTagMirrors:
    - mirrors:
        - mirror.lab.example.com:8443/ubi9
      source: registry.redhat.io/ubi9
```

### Bölüm D — Release için kuru çalıştırma (ölçme, aynalama yok)

Şimdi gerçek bir kurulumda gereken release imaj kümesini tanımlayın, ama **yalnızca kuru çalıştırın**:

Dosya kursta hazırdır: [`labs/files/lab-18-15/isc-release.yaml`](files/lab-18-15/isc-release.yaml). YAML kısmı:

```yaml
kind: ImageSetConfiguration
apiVersion: mirror.openshift.io/v2alpha1
mirror:
  platform:
    channels:
      - name: stable-5.0
        minVersion: 5.0.3
        maxVersion: 5.0.3
    graph: false
```

```bash
cp ~/openshift/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-15/isc-release.yaml ~/m18/lab-18-15/config/isc-release.yaml
oc mirror -c ~/m18/lab-18-15/config/isc-release.yaml file://$HOME/m18/lab-18-15/archive-release \
  --cache-dir $HOME/m18/lab-18-15/cache --dry-run --v2
MAP="$(find ~/m18/lab-18-15/archive-release -name mapping.txt | head -1)"; echo "$MAP"
wc -l < "$MAP"
head -3 "$MAP"
```

**Açıklama:**

- `channels.name: stable-5.0`, `minVersion`/`maxVersion: 5.0.3`: Tek bir sürüm. 4.22 hedefliyorsanız `stable-4.22` ve `4.22.24` yazın; başka hiçbir şey değişmez.
- `graph: false`: Güncelleme grafiği imajını (OpenShift Update Service için) dahil etmez. Gerçek bir sahada güncelleme planınız varsa `true` yaparsınız; bu, `UpdateService` nesnesi de üretir.
- Kuru çalıştırma imajları indirmez; release meta verisini okuyup `mapping.txt` yazar. Meta veriyi okumak için bir miktar indirme yine yapılır (miktarı doğrulanmalı).
- `wc -l`: Aynalanacak imaj sayısını verir. Release yüzlerce imajdan oluşur.

**Doğrulama:** `mapping.txt` satır sayısını not edin ve resmî dokümanın disk önerisiyle (~50 GB'tan başlar, akış başına 1 TB'a kadar) karşılaştırın. Gerçek boyutu ölçmeden müşteriye sayı vermeyin; bu labda ölçülmedi.

> **Uyarı:** Bu yapılandırmayla `--dry-run` olmadan çalıştırmak release'in tamamını indirir. ENV-12'de bunu **yapmayın** (disk ve süre; ek disk ücretli kaynaktır).

**Operator'lar:** Gerçek sahada genellikle birkaç Operator da gerekir. `mirror.operators` altında katalog (`registry.redhat.io/redhat/redhat-operator-index:v5.0`) ve yalnızca gereken paketler listelenir; paketin varsayılan kanalı her zaman dahil edilmelidir. Paket ve kanal adlarını `oc mirror list operators --catalog=<katalog> --package=<paket> --v2` ile bulursunuz (resmî doküman). OLM ve Operator kavramları M10-B'de, bağlantısız güncelleme M19'da işlenir.

### Bölüm E — Kurulum ve cluster tarafı (plan düzeyi)

Gerçek bir bağlantısız Agent-based kurulumda `install-config.yaml` dosyasına (LAB-18-08) şu üç değişiklik yapılır:

```yaml
# Excerpt only - added to install-config.yaml for a disconnected install.
pullSecret: '<PULL_SECRET_FOR_MIRROR_REGISTRY_ONLY>'
additionalTrustBundle: |
  -----BEGIN CERTIFICATE-----
  <CONTENT_OF_/var/lib/quay/ssl.cert>
  -----END CERTIFICATE-----
imageDigestSources:
  - mirrors:
      - mirror.lab.example.com:8443/openshift/release
    source: quay.io/openshift-release-dev/ocp-v4.0-art-dev
  - mirrors:
      - mirror.lab.example.com:8443/openshift/release-images
    source: quay.io/openshift-release-dev/ocp-release
```

**Alanlar:**

| Alan | Ne yazılır | Dikkat |
|---|---|---|
| `pullSecret` | Yalnızca mirror registry'ye **okuma** erişimi veren kimlik bilgisi | B.5'teki `auth.json` dosyasını kullanmayın (yazma yetkisi). Mirror registry 3.0'da salt okunur ayrı kullanıcı oluşturma yöntemi doğrulanmalı |
| `additionalTrustBundle` | Mirror registry sertifikasının **içeriği** (`/var/lib/quay/ssl.cert`) | Dosya yolu değil, PEM içeriği. Sertifika sır değildir ama özel anahtar (`ssl.key`) asla buraya girmez |
| `imageDigestSources` | Release imajları için kaynak → ayna eşlemesi | Değerler **elle yazılmaz**: release aynalaması sonrası `working-dir/cluster-resources/idms-oc-mirror.yaml` içindeki **her** `imageDigestMirrors` girdisi buraya kopyalanır. Yukarıdaki yollar örnektir |

> **Not — Alan adı tutarsızlığı (dokümanla kaynak kodu arasında):** Resmî dokümanın Agent-based bölümü (`agent-install-configuring-for-disconnected-registry`) hâlâ `oc-mirror` v1'in `imageContentSourcePolicy.yaml` dosyasından ve `imageContentSources` alanından söz eder. Bare metal kurulum dokümanı ise v2 için "`idms-oc-mirror.yaml` içindeki her `imageDigestMirrors` girdisini `imageContentSources` bölümüne kopyalayın" der (yalnızca 5.0 dokümanı; `enterprise-4.22` dalındaki aynı dosyada bu not yoktur). Kurulum programının kaynak kodunda (`release-4.22` ve `release-5.0`, `pkg/types/installconfig.go`) `imageContentSources` **kullanımdan kaldırılmış** olarak işaretlidir ve yerine `imageDigestSources` önerilir; aynı yapıyı (`mirrors`, `source`) kullanır. İkisi **aynı anda** yazılamaz (doğrulama hatası: "cannot set imageContentSources and imageDigestSources at the same time"); eski alanı kullanırsanız program uyarı verir. Bu kurs `imageDigestSources` kullanır; sahada dokümanın güncel hâlini kontrol edin.

**Bağlantısız kurulumun diğer farkları:**

- **DNS:** Helper'ın üst çözücüsü yoktur. Kontrol: `~/openshift/scripts/m18/verify-dns.sh --offline` (genel ad özyineleme testini atlar).
- **NTP:** `agent-config.yaml`'daki `additionalNTPSources` helper'ı göstermelidir (LAB-18-03); genel havuza erişim yoktur.
- **ISO üretimi:** `openshift-install agent create image` çalıştığı makinede release imajına (aynadan) erişmelidir.
- **UPI:** `coreos-installer install` komutuna `--offline` eklenir (LAB-18-14 Adım 8).
- **Assisted Installer SaaS:** Kullanılamaz (servis Red Hat'in bulutunda çalışır).

**Kurulumdan sonra (cluster-admin, plan düzeyi):**

```bash
oc apply -f ~/m18/lab-18-15/archive/working-dir/cluster-resources
oc get imagedigestmirrorset,imagetagmirrorset
oc get catalogsource -n openshift-marketplace
oc patch OperatorHub cluster --type json -p '[{"op": "add", "path": "/spec/disableAllDefaultSources", "value": true}]'
```

**Açıklama:**

- `oc apply -f …/cluster-resources`: IDMS, ITMS, `CatalogSource`, `ClusterCatalog` ve (varsa) `UpdateService` nesnelerini uygular. Release aynaladıysanız resmî doküman `signature-configmap.json` dosyasının da uygulanmasını ister; bu, bağlantısız güncellemelerde imza doğrulaması içindir. Yalnızca Operator aynaladıysanız bu dosya yoktur ve komut hata verir.
- v2'de IDMS ve ITMS dosyaları **bütün imaj kümesini** kapsar (v1'deki ICSP'lerden farklı olarak); artımlı aynalamada da her seferinde tamamı uygulanır.
- `oc get …`: Nesnelerin oluştuğunu gösterir. Yalnızca `oc-mirror`'ın oluşturduklarını görmek için resmî doküman `createdBy: oc-mirror v2` açıklamasına (annotation) göre süzen `jsonpath` sorguları verir.
- `oc patch OperatorHub cluster … disableAllDefaultSources`: İnternetteki varsayılan Operator kataloglarını kapatır; bağlantısız cluster'da bu kaynaklar zaten erişilemez ve hata üretir.

> **Not:** Bir IDMS/ITMS uygulandığında Machine Config Operator node'lardaki `registries.conf` dosyasını günceller. Bu, node'larda yeniden başlatma gerektirebilir (sürüme ve değişiklik türüne göre; doğrulanmalı). Üretim cluster'ında bakım penceresinde uygulayın.

## Sonuç Doğrulaması

- [ ] `oc mirror --v2 --help` çalışıyor.
- [ ] `quay.service` etkin ve 8443 dinleniyor; `podman login` başarılı.
- [ ] `isc-subset.yaml` ile diske ve diskten registry'ye aynalama tamamlandı; `podman pull ${MIRROR_HOST}:8443/ubi9/ubi-minimal:latest` başarılı.
- [ ] `cluster-resources` altında üretilen dosyanın türünü (ITMS / IDMS) ve nedenini açıklıyorsunuz.
- [ ] Release kuru çalıştırmasının `mapping.txt` satır sayısını not ettiniz.
- [ ] `imageDigestSources` ile `imageContentSources` arasındaki farkı ve neden ikisinin birlikte yazılamadığını açıklıyorsunuz.

## Sık Karşılaşılan Hatalar

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `oc mirror` "unknown command" veya eklenti bulunamıyor | İkili `PATH` içinde değil ya da adı değiştirilmiş | `/usr/local/bin/oc-mirror` adıyla yerleştirin; `oc plugin list` |
| `x509: certificate signed by unknown authority` (registry'ye bağlanırken) | Registry sertifikası güven deposunda değil | B.5'teki `cp` + `update-ca-trust`. `--dest-tls-verify=false` yalnızca geçici tanı için |
| `unauthorized` / `authentication required` (`registry.redhat.io`) | `auth.json` yok veya yanlış yerde; pull secret süresi dolmuş | `ls -l ${XDG_RUNTIME_DIR}/containers/auth.json`; yeni oturumda `XDG_RUNTIME_DIR` değişmiş olabilir. `--authfile` ile yolu açıkça verin |
| `mirror-registry install` "already installed" benzeri hata | Aynı makinede önceki kurulum var | `mirror-registry upgrade` veya Temizlik'teki `uninstall`; yeni kurulum komutu yalnızca ilk kurulum içindir |
| Diskten registry'ye adımı "tag not found" ile başarısız | İki adım farklı `oc-mirror` sürümleriyle çalıştırıldı | Aynı ikiliyi kullanın; arşivi yeniden üretin |
| Kurulum `ImagePullBackOff` ile takılıyor | `imageDigestSources` eksik kopyalandı veya registry'ye node'lardan erişilemiyor (firewalld 8443) | `idms-oc-mirror.yaml` girdilerinin hepsini kopyalayın; node'dan `curl -k https://<registry>:8443/v2/` |
| Disk doldu | Önbellek ve arşiv aynı diskte, release kuru çalıştırma dışında başlatıldı | `du -sh ~/m18/lab-18-15/*`; arşivi silin, önbelleği koruyun veya Temizlik |
| `podman` ile registry hizmeti başlamıyor, SELinux reddi | Veri dizini yanlış bağlamda (elle taşındı) | `sudo ausearch -m AVC -ts recent`; dizini taşımayın, `-data-dir` ile yeniden kurun. SELinux'u kapatmayın |

## Temizlik

> **Uyarı — Yıkıcı adım:** `mirror-registry uninstall … -auto-approve` registry'yi ve **veri dizinini** (`/var/lib/quay`, aynalanan bütün imajlar) siler. Bu makinede başka bir lab veya kişi bu registry'yi kullanıyorsa çalıştırmayın.

```bash
cd ~/m18/lab-18-15/mirror-registry
sudo ./mirror-registry uninstall -data-dir /var/lib/quay -auto-approve
sudo rm -f /etc/pki/ca-trust/source/anchors/m18-mirror-registry.crt
sudo update-ca-trust
podman logout "${MIRROR_HOST}:8443"
shred -u "${XDG_RUNTIME_DIR}/containers/auth.json"
sudo sed -i '/# m18-lab-18-15$/d' /etc/hosts
podman rmi "${MIRROR_HOST}:8443/ubi9/ubi-minimal:latest" 2>/dev/null || true
rm -rf ~/m18/lab-18-15/archive ~/m18/lab-18-15/archive-release ~/m18/lab-18-15/cache
ls ~/m18/lab-18-15/
```

**Açıklama:**

- `mirror-registry uninstall -data-dir /var/lib/quay -auto-approve`: `quay.service`'i durdurur, Quadlet birim dosyasını kaldırır ve `-auto-approve` ile onay sormadan veri dizinini siler. Kurulumdaki `-data-dir` ile **aynı** yol verilmelidir.
- `rm -f …anchors/m18-mirror-registry.crt` + `update-ca-trust`: Güven deposuna eklediğiniz sertifikayı kaldırır.
- `podman logout` ve `shred -u …auth.json`: Kimlik dosyasını güvenli siler. (Dosya `tmpfs` üzerindedir; makine kapanınca zaten kaybolur.)
- `sed -i '/# m18-lab-18-15$/d' /etc/hosts`: Yalnızca bu labın eklediği satırı siler (ENV-12). Helper'da bu satırı hiç eklemediyseniz komut bir şey değiştirmez.
- `rm -rf …/archive …/archive-release …/cache`: Arşivleri ve önbelleği siler. `config/` (imaj kümesi dosyaları) ve `bin/`, `mirror-registry/` kalabilir; sır içermezler.

**Helper'da B.6'yı uyguladıysanız:**

```bash
sudo firewall-cmd --permanent --remove-port=8443/tcp
sudo firewall-cmd --reload
```

**Kontrol:**

```bash
systemctl is-active quay.service; sudo ss -ltn | grep -c ':8443'; grep -c 'm18-lab-18-15' /etc/hosts
```

**Beklenen:** `inactive` (veya `unknown`), `0`, `0`.

## Challenge

1. **Kapalı veri merkezi planı:** Senaryodaki müşteri için bir "içeri taşıma listesi" hazırlayın: hangi ikililer (`oc`, `oc-mirror`, `openshift-install`, `mirror-registry` + `image-archive.tar`), hangi arşivler, hangi yapılandırma dosyaları. Her biri için "sır mı?" sütunu ekleyin. Sürüm uyumu kuralını (aynı `oc-mirror`) listede nasıl güvenceye alırsınız?
2. **Operator ekleyin:** `isc-release.yaml` dosyasına bir Operator paketini (ör. `kubernetes-nmstate-operator`) varsayılan kanalıyla ekleyin ve **yalnızca kuru çalıştırın**. `mapping.txt` satır sayısı ne kadar arttı? Paketin varsayılan kanalını nasıl buldunuz?
3. **Alan seçimi:** Bir meslektaşınız eski bir notundan `imageContentSources` bloğunu yeni `install-config.yaml`'a kopyalamış, siz de `imageDigestSources` eklemişsiniz. `agent create image` ne der? Hangi alanı tutarsınız, neden? Kanıtınızı kaynak koddan ve dokümandan gösterin.

**İpucu:** 2 için resmî dokümandaki `oc mirror list operators … --v2` komutuna bakın. (Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Ne zaman yapılır:** S12'nin ikinci yarısında. Sınıfta genellikle eğitmen Bölüm B–C'yi demo olarak yapar (indirme süresi öğrenciler arasında çok değişir), öğrenciler Bölüm A ve E'yi tartışır. ENV-12'de öğrenci başına VM varsa Bölüm B–D bireysel yapılabilir.
- **Vurgulanacak noktalar:** (0) Mirror registry 3.0.0 Teknoloji Önizlemesidir; üretim önerisi olarak sunmayın, GA hattının 2.0.x olduğunu söyleyin. (1) Bağlantısız kurulum "bir registry kurmak"tan ibaret değildir; DNS, NTP, güven paketi ve kurulum yöntemi de değişir. (2) Diske ve diskten registry'ye adımlarında aynı `oc-mirror` sürümü. (3) Kimlik dosyası (`auth.json`) cluster pull secret'ı olarak kullanılmaz. (4) `imageDigestSources` değerleri elle yazılmaz, üretilen IDMS'ten kopyalanır. (5) Disk ve süre ölçülmeden müşteriye söz verilmez.
- **Takılma noktaları:** Yanlış mirror registry sürümü (2.0.x) indirmek; yeni terminalde `MIRROR_HOST` ve `XDG_RUNTIME_DIR` farkı; `file://` yolunda göreli yol kullanmak; release yapılandırmasını kuru çalıştırma olmadan başlatmak (en pahalı hata; önceden uyarın).
- **Sınıfa sorular:** "İçerideki registry çökerse cluster'da ne bozulur, ne bozulmaz?" · "Neden tek bir mirror registry'yi birden çok cluster için kullanmak önerilmiyor?" (Doküman: güncellemelerde tek hata noktası.)
- Zaman planı: `instructor/notes.md` S12.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08); `ImageSetConfiguration` dosyaları `labs/files/lab-18-15/` altına taşındı (yalnızca YAML ayrıştırması yapıldı, `oc mirror` çalıştırılmadı) |
| Tarih | 2026-12-08 |
| Ortam | — (hedef: `ENV-12`, RHEL 10 VM; OpenShift 5.0.3 ve 4.22.24 için `oc-mirror` v2) |
| Kanıt | — (`evidence/LAB-18-15/` henüz yok) |
| Statik kontrol | `oc-mirror` v2 komutları, `ImageSetConfiguration` `v2alpha1` biçimi, üç akış, kuru çalıştırma, `--cache-dir`, IDMS/ITMS üretim kuralı, `cluster-resources` uygulama ve doğrulama komutları, mirror registry 3.0 kurulum/kaldırma bayrakları ve önkoşulları openshift-docs `enterprise-5.0` (ve 4.22 karşılaştırması) modüllerinde doğrulandı. `imageContentSources`'ın kullanımdan kaldırıldığı ve iki alanın birlikte yazılamadığı installer `release-5.0` kaynak kodunda doğrulandı. Dosyaların indirme dizinleri `mirror.openshift.com` üzerinde 2026-12-08'de gözlendi |
| Açık engeller (doğrulanmalı) | Bütün komutların gerçek çalıştırması; `image-archive.tar` dosya adı; `quay.service` birim yolu; kuru çalıştırma dosyalarının konumu; alt kümede yalnızca ITMS üretildiği ve ITMS'teki ayna yolu; release meta verisi için indirilen miktar ve `mapping.txt` satır sayısı; 5.0 için `oc-mirror` derlemesinin indirme yeri ve RHEL 10 derlemesi; mirror registry 3.0'da salt okunur kullanıcı; IDMS/ITMS uygulamasının node yeniden başlatması gerektirip gerektirmediği; disk ihtiyacı |

## Kaynaklar

- `oc-mirror` v2 kurulumu (`umask 0022`, adı değiştirmeme, `--v2 --help`): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/oc-mirror-installing-plugin.adoc> — 2026-12-08
- `ImageSetConfiguration` oluşturma: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/oc-mirror-building-image-set-config-v2.adoc> — 2026-12-08
- Diske / diskten registry'ye / registry'den registry'ye: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/oc-mirror-mirror-to-disk-v2.adoc>, <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/oc-mirror-disk-to-mirror-v2.adoc>, <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/oc-mirror-workflows-partially-disconnected-v2.adoc>, <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/oc-mirror-workflows-fully-disconnected-v2.adoc> — 2026-12-08
- Kuru çalıştırma: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/oc-mirror-dry-run-v2.adoc>, <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/oc-mirror-v2-about-dry-run.adoc> — 2026-12-08
- Önbellek ve çalışma dizini: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/oc-mirror-about-cache-and-workspace-dirs.adoc> — 2026-12-08
- Üretilen kaynaklar ve cluster'a uygulama: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/oc-mirror-idms-itms-about.adoc>, <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/oc-mirror-updating-cluster-manifests-v2.adoc> — 2026-12-08
- Mirror registry 3.0.0 sürüm notu (Teknoloji Önizlemesi): openshift-docs `modules/mirror-registry-release-notes-3-0.adoc`; Teknoloji Önizlemesi kapsamı: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/disconnected/installing-mirroring-creating-registry.adoc> (`snippets/technology-preview.adoc` içerir) — 2026-12-08
- Mirror registry for Red Hat OpenShift (kurulum, bayraklar, kısıtlar, kaldırma): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/mirror-registry-localhost.adoc>, <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/mirror-registry-flags.adoc>, <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/mirror-registry-introduction.adoc>, <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/mirror-registry-uninstall.adoc> — 2026-12-08
- Kimlik dosyası ve "cluster pull secret'ı olarak kullanmayın" uyarısı: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-adding-registry-pull-secret.adoc> — 2026-12-08
- Agent-based bağlantısız yapılandırma: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/agent-install-configuring-for-disconnected-registry.adoc> — 2026-12-08; bare metal `install-config` (`imageContentSources` ve v2 notu): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-bare-metal-config-yaml.adoc> — 2026-12-08
- Installer kaynak kodu: <https://github.com/openshift/installer/blob/release-5.0/pkg/types/installconfig.go>, <https://github.com/openshift/installer/blob/release-5.0/pkg/types/validation/installconfig.go> — 2026-12-08
