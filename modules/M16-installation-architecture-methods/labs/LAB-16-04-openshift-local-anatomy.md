# LAB-16-04 — OpenShift Local Anatomisi: Bundle, libvirt, DNS, kubeconfig, `kubeadmin`

Bu labda OpenShift Local'ı dışarıdan, host'un (L1) gözünden açarsınız: `~/.crc` dizininin düzeni, bundle'ın meta verisi, libvirt'teki VM ve diski, adların nasıl çözüldüğü, API'nin hangi portta kimin tarafından sunulduğu ve üç farklı yönetici kimliği. Her bulguyu, gerçek bir cluster'daki karşılığıyla (README 5.1–5.6) bir çalışma sayfasında eşlersiniz.

| | |
|---|---|
| **Modül** | M16 — Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~50 dk |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel, Linux)` |
| **Gerekli yetki** | Host'ta `libvirt` grubunda normal kullanıcı (`sudo` yalnızca isteğe bağlı bir komutta); OpenShift Local'da `kubeadmin` (cluster-admin) |
| **Öğrenci başına ortam** | Kendi `crc-host` VM'i veya kendi Linux bilgisayarı; LAB-16-03'te oluşturulan instance |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Adım 1 ve 2 (dosya düzeni, bundle meta verisi) bugün, pull secret olmadan çalıştırılabilir: `crc setup` bundle'ı zaten indirip açtı (ENV-01 Faz E gerçek çalıştırması). Adım 3–5 çalışan bir instance ister (pull secret sonrası). Bütün komutlar **salt okunurdur**; hiçbir şey değiştirmez. Bütün çıktılar örnektir.

## Amaç

Bu lab sonunda:

- OpenShift Local'ın host'taki dosya düzenini **açıklayabilecek** ve sır taşıyan dosyaları **ayırt edebileceksiniz**.
- Bundle meta verisinden OpenShift sürümünü, cluster adını, alan adlarını ve bundle'ı üreten kurulum programı sürümünü **bulabileceksiniz**.
- CRC VM'ini libvirt'te **inceleyebilecek**, kaynaklarını `crc config` ayarlarıyla **karşılaştırabileceksiniz**.
- `api.crc.testing` adının nasıl çözüldüğünü ve API'ye hangi yoldan ulaşıldığını **kanıtlayabilecek**, bunu gerçek cluster'daki `api` / `api-int` / `*.apps` düzeniyle **eşleyebileceksiniz**.
- `kubeadmin`, `developer` ve `system:admin` kimliklerinin farkını **açıklayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Ön kontrol ~2 dk · Adım 1 ~8 dk · Adım 2 ~8 dk · Adım 3 ~10 dk · Adım 4 ~12 dk · Adım 5 ~8 dk · Temizlik ~2 dk · Challenge (isteğe bağlı) ~15 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 5.8–5.10 bölümleri ve [`architecture.md` D3, D4](../architecture.md#9-openshift-local-katmanları-d3).
- [ ] LAB-16-03 tamamlandı (Adım 3–5 için instance çalışıyor).
- [ ] Çalışma sayfası: [`files/lab-16-04/crc-anatomy-worksheet.md`](files/lab-16-04/crc-anatomy-worksheet.md) — kopyasını `~/m16/lab-16-04/` altına alın.
- [ ] `jq` ve `dig` kurulu (`command -v jq dig`); `dig` için `bind-utils` paketi (M02).

**Ön kontrol:**

```bash
mkdir -p ~/m16/lab-16-04
crc version
crc status
command -v jq dig virsh
```

**Açıklama:** `crc status` Adım 1–2 için `Stopped` da olabilir; Adım 3'ten önce `crc start` ile başlatın. `virsh` libvirt istemcisidir; `crc setup` libvirt'i kurduğu için bulunması beklenir (bulunmazsa paket adı **doğrulanmalı**: `libvirt-client`).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` | DOCUMENTED | Deneysel — desteklenmiyor. Adım 3–5 pull secret sonrası |
| `ENV-01 (yerel, Linux)` | DOCUMENTED | Aynı komutlar |
| `ENV-01 (yerel, macOS / Windows)` | Kapsam dışı | libvirt yerine başka sanallaştırma sürücüsü; dosya yolları ve komutlar farklı |

## Senaryo

Bir geliştirici "OpenShift Local'ım açılmıyor" diye geliyor. Yardım edebilmek için önce sağlıklı bir OpenShift Local'ın **nasıl göründüğünü** bilmeniz gerekir: hangi dosya nerede, VM hangi kaynaklarla çalışıyor, adlar neye çözülüyor, API'ye hangi yoldan gidiliyor. Bu labda sağlıklı durumun "röntgenini" çekiyorsunuz; LAB-16-06'da bozuk durumlarla karşılaştıracaksınız.

```mermaid
flowchart TB
    subgraph L1["crc-host (L1)"]
        A1["Adım 1<br/>~/.crc dosya düzeni"]
        A2["Adım 2<br/>bundle: crc-bundle-info.json"]
        A3["Adım 3<br/>libvirt: domain, disk"]
        A4["Adım 4<br/>/etc/hosts · 127.0.0.1 · crc daemon"]
        A5["Adım 5<br/>kubeconfig, kimlikler"]
    end
    subgraph L2["CRC VM (L2)"]
        API["kube-apiserver"]
    end
    A3 --> L2
    A4 --> API
    A5 --> API
```

## Adımlar

### Adım 1 — `~/.crc` dosya düzeni

```bash
find ~/.crc -maxdepth 2 -printf '%M %10s  %p\n' | sort -k3
cat ~/.crc/crc.json
```

**Açıklama:**

- `find ~/.crc -maxdepth 2 -printf …`: `~/.crc` altındaki dosya ve dizinleri iki seviye derinliğe kadar, izin, boyut ve yol olarak listeler; `sort -k3` yola göre sıralar.
- `cat ~/.crc/crc.json`: `crc config` ayarlarının saklandığı dosya. Pull secret'ın **içeriğini değil, yolunu** tutar; ekrana basmak güvenlidir.

`crc` v2.65.0 kaynak kodundaki sabitlere göre beklenen düzen:

| Yol | Ne | Sır mı? |
|---|---|---|
| `~/.crc/crc.json` | `crc config` ayarları | Hayır (yalnızca dosya yolları) |
| `~/.crc/crc.log`, `~/.crc/crcd.log`, `~/.crc/admin-helper.log` | `crc`, `crc daemon` ve yardımcı programın günlükleri | Genellikle hayır; paylaşmadan önce gözden geçirin |
| `~/.crc/bin/` | `crc`'nin yardımcı programları (ör. libvirt sürücüsü, `oc`) | Hayır |
| `~/.crc/cache/` | Bundle dosyaları (Adım 2) | Hayır |
| `~/.crc/machines/crc/` | Instance'a ait dosyalar (VM diski, kimlikler) | **Kısmen evet** |
| `~/.crc/machines/crc/kubeconfig` | `system:admin` sertifikalı kubeconfig | **Evet** |
| `~/.crc/machines/crc/kubeadmin-password` | `kubeadmin` parolası | **Evet** |
| `~/.crc/machines/crc/developer-password` | `developer` kullanıcısının parolası | **Evet** |
| `~/.crc/machines/crc/id_ed25519` | CRC VM'inin SSH özel anahtarı | **Evet** |
| `~/.kube/config` (`~/.crc` dışında) | `crc start` buraya `crc-admin` ve `crc-developer` bağlamlarını **token'larıyla** yazar; `oc login` da token ekler | **Evet** |

**Örnek çıktı (kısaltılmış):**

```text
drwxr-xr-x.        4096  /home/kullaniciadi/.crc
drwxr-xr-x.        4096  /home/kullaniciadi/.crc/bin
drwxr-xr-x.        4096  /home/kullaniciadi/.crc/cache
-rw-------.         214  /home/kullaniciadi/.crc/crc.json
-rw-r--r--.      182311  /home/kullaniciadi/.crc/crc.log
-rw-r--r--.       40122  /home/kullaniciadi/.crc/crcd.log
drwxr-xr-x.        4096  /home/kullaniciadi/.crc/machines
drwx------.        4096  /home/kullaniciadi/.crc/machines/crc
{
  "consent-telemetry": "no",
  "cpus": 6,
  "disk-size": 80,
  "memory": 24576,
  "preset": "openshift",
  "pull-secret-file": "/home/kullaniciadi/pull-secret.txt"
}
```

İzinler, boyutlar ve JSON'daki sayıların tür biçimi örnektir. Instance hiç oluşturulmadıysa `machines/crc` dizini görünmeyebilir.

> **Uyarı:** `~/.crc/machines/crc/` altındaki `kubeconfig`, `kubeadmin-password`, `developer-password` ve `id_ed25519` dosyalarını ve `~/.kube/config`'i `cat` ile **açmayın**, kopyalamayın, kanıta eklemeyin. Varlıklarını ve izinlerini `ls -l` ile görmek yeterlidir.

**Doğrulama:** Çalışma sayfasının 1. bölümünü doldurun: her yolun karşısına gerçek cluster kurulumundaki karşılığını yazın (ör. `~/.crc/machines/crc/kubeconfig` ↔ kurulum dizinindeki `auth/kubeconfig`).

### Adım 2 — Bundle'ın içi: `crc-bundle-info.json`

```bash
ls -lh ~/.crc/cache/
B=$(ls -d ~/.crc/cache/crc_libvirt_*_amd64/ | head -1)
echo "$B"
ls -lh "$B"
jq '{version, type, name,
     buildInfo,
     clusterInfo: (.clusterInfo | {openshiftVersion, clusterName, baseDomain, appsDomain}),
     nodes: [.nodes[] | {kind, hostname, internalIP}]}' "$B/crc-bundle-info.json"
```

**Açıklama:**

- `ls -lh ~/.crc/cache/`: İndirilmiş `.crcbundle` dosyaları ve açılmış dizinleri. İki sürümü de kullandıysanız iki çift görürsünüz.
- `B=$(ls -d … | head -1)`: İlk açılmış bundle dizininin yolunu değişkene alır. Belirli bir sürüme bakmak için yolu elle yazın (ör. `~/.crc/cache/crc_libvirt_5.0.0_amd64/`).
- `ls -lh "$B"`: Bundle dizininin içeriği: disk görüntüsü, meta veri dosyası ve yardımcı dosyalar.
- `jq '{…}'`: `crc-bundle-info.json` dosyasından bu lab için önemli alanları seçer. Alan adları `crc` v2.65.0 kaynak kodundaki (`pkg/crc/machine/bundle/metadata.go`) yapıdan alınmıştır:
  - `buildInfo.openshiftInstallerVersion`, `buildInfo.sncVersion`: Bundle'ın **hangi kurulum programıyla** ve hangi `snc` (single node cluster) betik sürümüyle üretildiği. README 5.8'deki "OpenShift Local önceden kurulmuş bir görüntüdür" cümlesinin kanıtı budur.
  - `clusterInfo.clusterName`, `baseDomain`, `appsDomain`: Gerçek cluster'da `install-config.yaml`'daki `metadata.name` ve `baseDomain`'den türeyen adların OpenShift Local'daki sabit karşılıkları.
  - `nodes[].internalIP`: Node'un VM içindeki IP'si.

> **Not:** Meta veri dosyasında `sshPrivateKeyFile` ve `kubeConfig` alanları dosya **adlarını** tutar. Yukarıdaki `jq` filtresi bu alanları bilerek seçmez. Dosyayı bütünüyle ekrana basmak yerine filtreyle çalışın.

**Örnek çıktı:**

```text
total 5.0G
drwxr-xr-x. 2 kullaniciadi kullaniciadi 4.0K Dec  7 14:30 crc_libvirt_5.0.0_amd64
-rw-r--r--. 1 kullaniciadi kullaniciadi 5.0G Dec  7 14:25 crc_libvirt_5.0.0_amd64.crcbundle
/home/kullaniciadi/.crc/cache/crc_libvirt_5.0.0_amd64/
total 20G
-rw-r--r--. 1 kullaniciadi kullaniciadi  2.1K Nov 13 10:00 crc-bundle-info.json
-rw-r--r--. 1 kullaniciadi kullaniciadi   20G Nov 13 10:00 crc.qcow2
...
{
  "version": "1.x",
  "type": "openshift",
  "name": "crc_libvirt_5.0.0_amd64",
  "buildInfo": {
    "buildTime": "2026-11-…",
    "openshiftInstallerVersion": "./openshift-install v5.0.0 …",
    "sncVersion": "git…"
  },
  "clusterInfo": {
    "openshiftVersion": "5.0.0",
    "clusterName": "crc",
    "baseDomain": "testing",
    "appsDomain": "apps-crc.testing"
  },
  "nodes": [
    { "kind": ["master", "worker"], "hostname": "crc", "internalIP": "192.168.126.11" }
  ]
}
```

İlk iki satır ENV-01 Faz E'deki gerçek çalıştırmayla aynı biçimdedir. Dosya boyutları, tarihler ve `buildInfo` değerleri örnektir. `baseDomain` (`testing`), `hostname` (`crc`) ve `clusterName` (`crc`) bundle'ı üreten `crc-org/snc` deposundaki değerlerdir; `internalIP` bundle üretilirken VM'e verilen adrestir ve `192.168.126.0/24` ağındadır. Bundle dizininde disk görüntüsünün yanında `oc` programı, bir `kubeconfig` ve `id_ecdsa_crc` adlı SSH anahtarı da bulunur; sonuncusu da bir özel anahtardır, açmayın.

**Doğrulama:** Çalışma sayfasının 2. bölümüne `openshiftVersion`, `clusterName`, `baseDomain`, `appsDomain`, `openshiftInstallerVersion` değerlerini yazın. `api.<clusterName>.<baseDomain>` kuralı `api.crc.testing` adını veriyor mu?

### Adım 3 — libvirt'teki VM

> Bu adımdan itibaren instance çalışıyor olmalı: `crc status` → `CRC VM: Running`.

```bash
virsh -c qemu:///system list --all
virsh -c qemu:///system dominfo crc
virsh -c qemu:///system domblklist crc
virsh -c qemu:///system net-list --all
crc config get cpus
crc config get memory
```

**Açıklama:**

- `virsh -c qemu:///system`: Sistem genelindeki libvirt örneğine bağlanır. `crc` CRC VM'ini burada oluşturur; `libvirt` grubundaki kullanıcı bu bağlantıyı `sudo` olmadan kullanabilir.
- `list --all`: Bütün domain'leri (VM'leri) durumlarıyla listeler. Adı `crc` olan domain'i görmelisiniz (`crc` kaynak kodunda varsayılan ad `crc`).
- `dominfo crc`: vCPU sayısı, en yüksek ve kullanılan bellek, durum.
- `domblklist crc`: VM'in diskinin host'taki dosya yolu.
- `net-list --all`: libvirt ağları. `crc` adlı libvirt ağı yalnızca `system` ağ kipinde oluşturulur; varsayılan `user` kipinde listede **yoktur**, çünkü VM'in ağ yığını `crc daemon`'ın içindedir (`crc-org/machine-driver-libvirt` 0.13.11, `crc` v2.65.0).
- `crc config get cpus/memory`: `dominfo` çıktısıyla karşılaştırmak için.

**Örnek çıktı:**

```text
 Id   Name   State
----------------------
 1    crc    running

Id:             1
Name:           crc
UUID:           0f0e0d0c-…
OS Type:        hvm
State:          running
CPU(s):         6
Max memory:     25165824 KiB
Used memory:    25165824 KiB
Persistent:     yes
Autostart:      disable
...
 Target   Source
-----------------------------------------------------
 vda      /home/kullaniciadi/.crc/machines/crc/crc.qcow2

 Name      State    Autostart   Persistent
--------------------------------------------
 default   active   yes         yes

cpus : 6
memory : 24576
```

Bütün değerler örnektir. 25165824 KiB = 24576 MiB = 24 GiB.

**İsteğe bağlı — disk katmanı:**

```bash
qemu-img info -U "$(virsh -c qemu:///system domblklist crc | awk '/vda/{print $2}')"
```

**Açıklama:** `qemu-img info` disk görüntüsünün biçimini, sanal boyutunu ve varsa **arka plan dosyasını (backing file)** gösterir. `-U` (`--force-share`), VM çalışırken dosyayı kilitlemeden okumayı sağlar. Instance diski, bundle'daki disk görüntüsünün üzerine yazma anında kopyalanan (copy-on-write) bir `qcow2` katmanıdır (`backing file`, `crc` libvirt sürücüsü): `backing file` satırı bundle dizinini gösterir. Bu, instance'ın "kurulum değil, görüntüden açılış" olduğunun ikinci kanıtıdır. Bundle önbelleğini silmenin neden instance'ı da kullanılamaz bıraktığını da açıklar. Komut `qemu-img` bulunamadı derse paket adı doğrulanmalı (`qemu-img`); bu adımı atlayabilirsiniz.

**Doğrulama:** Çalışma sayfasının 3. bölümü: `dominfo`'daki vCPU ve bellek `crc config` ile aynı mı? Disk dosyasının yolu nedir? Gerçek bir bare metal cluster'da bu satırın karşılığı nedir (fiziksel disk, `rootDeviceHints`)?

### Adım 4 — Adlar, portlar ve API yolu

```bash
crc config get network-mode
grep -n 'crc.testing' /etc/hosts
getent hosts api.crc.testing console-openshift-console.apps-crc.testing
dig +short api.crc.testing
ss -tlnp | grep -E ':(6443|443|80|2222)\b'
systemctl --user status crc-daemon.service --no-pager | head -5
curl -sk https://api.crc.testing:6443/readyz; echo
curl -sk -o /dev/null -w '%{http_code}\n' https://console-openshift-console.apps-crc.testing
```

**Açıklama:**

- `crc config get network-mode`: Ağ kipi. Ayarlanmadıysa `Configuration property 'network-mode' is not set. Default value 'user' is used` iletisini görürsünüz; 2.65.0'da varsayılan `user`'dır (README 5.10).
- `grep -n 'crc.testing' /etc/hosts`: `crc`'nin `/etc/hosts`'a yazdığı satırlar. Kaç Route adı var? Joker (`*`) satır var mı?
- `getent hosts …`: Sistem çözümleyicisinin yanıtı (önce `/etc/hosts`). `127.0.0.1` beklenir.
- `dig +short api.crc.testing`: Doğrudan DNS sunucusuna sorar; `/etc/hosts`'u okumaz. **Boş** yanıt beklenir: OpenShift Local'da bu adlar için DNS kaydı yoktur.
- `ss -tlnp | grep …`: Host'ta 6443, 443, 80 ve 2222 portlarını dinleyen süreçler. `-t` TCP, `-l` dinleyen, `-n` sayısal, `-p` süreç adı (yalnızca kendi süreçlerinizin adını görürsünüz). Bu portları kimin ve **hangi adreste** dinlediğini not edin: OpenShift'in API sunucusu host'ta değil CRC VM'inde çalışır; host'taki dinleyici bir **yönlendiricidir** (user-mode ağda `crc daemon`). 6443 ve 2222 yalnızca `127.0.0.1`'de, 443 ve 80 ise bütün arayüzlerde (`*`) dinlenir; `crc setup`, `crc` programına 1024 altı portları açabilmesi için `cap_net_bind_service` yeteneğini verir (`crc` v2.65.0 `pkg/crc/machine/vsock.go`, `preflight_linux.go`). 2222, user-mode'da CRC VM'ine SSH için ayrılmış porttur. Sonuç: bulut VM'inde 80/443'ü internetten koruyan şey güvenlik duvarıdır.
- `systemctl --user status crc-daemon.service`: Yönlendirmeyi taşıyan kullanıcı servisi.
- `curl -sk https://api.crc.testing:6443/readyz`: API sunucusunun hazır olma uç noktası. Gerçek bir cluster'da **yük dengeleyicinin sağlık kontrolü bu yolu yoklar** (README 5.6). `-k` kendinden imzalı sertifikayı kabul eder; `-s` ilerleme çubuğunu gizler. `ok` beklenir: `/readyz` kimlik doğrulamasız erişime açıktır; yük dengeleyicilerin sağlık kontrolü bu sayede çalışır (`modules/installation-load-balancing-user-infra.adoc`).
- `curl … -w '%{http_code}'`: Console adresinin HTTP durum kodu. Bu istek `*.apps` yolundan (router) geçer.

**Örnek çıktı:**

```text
Configuration property 'network-mode' is not set. Default value 'user' is used
3:127.0.0.1        api.crc.testing canary-openshift-ingress-canary.apps-crc.testing console-openshift-console.apps-crc.testing default-route-openshift-image-registry.apps-crc.testing downloads-openshift-console.apps-crc.testing oauth-openshift.apps-crc.testing host.crc.testing
127.0.0.1       api.crc.testing
127.0.0.1       console-openshift-console.apps-crc.testing

LISTEN 0  4096  127.0.0.1:6443  0.0.0.0:*  users:(("crc",pid=2345,fd=12))
LISTEN 0  4096          *:443         *:*  users:(("crc",pid=2345,fd=14))
LISTEN 0  4096          *:80          *:*  users:(("crc",pid=2345,fd=13))
LISTEN 0  4096  127.0.0.1:2222  0.0.0.0:*  users:(("crc",pid=2345,fd=11))
● crc-daemon.service - CRC daemon
     Loaded: loaded (/home/kullaniciadi/.config/systemd/user/crc-daemon.service; static)
     Active: active (running) since Mon 2026-12-08 09:20:11 UTC; 35min ago
ok
200
```

Satırların biçimi örnektir. Kaynak koddan bilinenler: `/etc/hosts`'taki yedi ad (`api`, `host`, `oauth-openshift`, `console-openshift-console`, `downloads-openshift-console`, `canary-openshift-ingress-canary`, `default-route-openshift-image-registry`; sıra değişebilir), dinleme adresleri (6443 ve 2222 `127.0.0.1`, 443 ve 80 `*`) ve `/readyz`'nin `ok` dönmesi. Gözlenmesi gerekenler: dinleyen sürecin adı ve PID'i, `ss` sütun hizası. `dig +short` satırının boş olması beklenendir.

**Doğrulama:** Çalışma sayfasının 4. bölümünü doldurun:

| Gerçek cluster'da | OpenShift Local'da (sizin gözleminiz) |
|---|---|
| `api.<cluster>.<alan>` → API yük dengeleyici :6443 | |
| `api-int.<cluster>.<alan>` (yalnız iç) | `oc get infrastructure cluster -o jsonpath='{.status.apiServerInternalURI}{"\n"}'` çıktısı (beklenen: `https://api-int.crc.testing:6443`): |
| `*.apps.<cluster>.<alan>` joker DNS → Ingress yük dengeleyici :443/:80 | |
| DNS sunucusu | |
| Yük dengeleyicinin sağlık kontrolü `/readyz` | |

> **İpucu:** `oc get infrastructure cluster` komutu cluster'a sorar ve cluster-admin ister; önce Adım 5'teki gibi giriş yapmanız gerekebilir. Çıktıdaki `api-int` adı host'un `/etc/hosts` dosyasında var mı? Yoksa bu adı kim çözüyor olabilir? (Yanıt: cluster'ın içindeki DNS; gözleminizi not edin.)

### Adım 5 — kubeconfig ve üç yönetici kimliği

```bash
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
oc whoami
oc whoami --show-server
oc config get-contexts
ls -l ~/.crc/machines/crc/kubeconfig ~/.crc/machines/crc/kubeadmin-password
KUBECONFIG=~/.crc/machines/crc/kubeconfig oc whoami
oc get secret kubeadmin -n kube-system
oc config view --minify | head -30
```

**Açıklama:**

- `oc login -u kubeadmin …`: OAuth üzerinden, parolayla giriş (parolayı LAB-16-03 Adım 6'daki gibi `crc console --credentials` ile alın). Giriş, `~/.kube/config` dosyanıza bir **token** yazar.
- `oc whoami` → `kube:admin`; `--show-server` → `https://api.crc.testing:6443`.
- `oc config get-contexts`: `~/.kube/config`'teki bağlamlar (M04): hangi cluster, hangi kullanıcı. `oc login` yapmadan önce bile burada iki bağlam vardır: `crc start` her açılışta `~/.kube/config`'e `crc-admin` ve `crc-developer` bağlamlarını, `kubeadmin` ve `developer` için alınmış **token'larla** yazar (`crc` v2.65.0 `pkg/crc/machine/kubeconfig.go`). `oc login` bunlara bir bağlam daha ekler. Bu yüzden `~/.kube/config` de bir sır dosyasıdır.
- `ls -l …`: OpenShift Local'ın kendi kubeconfig'i ve `kubeadmin` parolası; izinleri sizin dışınızda kimsenin okuyamayacağı biçimde olmalı. İçeriklerini açmayın.
- `KUBECONFIG=… oc whoami`: Ortam değişkeniyle yalnızca bu komut için başka bir kubeconfig kullanır. Bu dosya parola veya token değil, **istemci sertifikası** taşır ve `system:admin` kimliğiyle bağlanır. Gerçek kurulumda kurulum programının ürettiği `auth/kubeconfig` aynı türdendir: OAuth çalışmasa bile cluster'a girmenizi sağlayan "kırık cam" (break-glass) anahtarı.
- `oc get secret kubeadmin -n kube-system`: `kubeadmin` kullanıcısının parola özetinin saklandığı Secret'ın **varlığını** gösterir (içeriğini değil). Gerçek cluster'da bir kimlik sağlayıcısı kurulduktan sonra bu Secret silinerek `kubeadmin` kaldırılır (M10); bu labda **silmeyin**.
- `oc config view --minify`: Geçerli bağlamın kubeconfig'ini gösterir; sertifika ve token alanlarını `DATA+OMITTED` / `REDACTED` olarak gizler.

**Örnek çıktı:**

```text
kube:admin
https://api.crc.testing:6443
CURRENT   NAME                                            CLUSTER               AUTHINFO                          NAMESPACE
          crc-admin                                       api-crc-testing:6443  kubeadmin                         default
          crc-developer                                   api-crc-testing:6443  developer                         default
*         default/api-crc-testing:6443/kube:admin         api-crc-testing:6443  kube:admin/api-crc-testing:6443   default
-rw-------. 1 kullaniciadi kullaniciadi    23 Dec  8 09:20 /home/kullaniciadi/.crc/machines/crc/kubeadmin-password
-rw-------. 1 kullaniciadi kullaniciadi 15702 Dec  8 09:20 /home/kullaniciadi/.crc/machines/crc/kubeconfig
system:admin
NAME        TYPE     DATA   AGE
kubeadmin   Opaque   1      30d
apiVersion: v1
clusters:
- cluster:
    insecure-skip-tls-verify: true
    server: https://api.crc.testing:6443
  name: api-crc-testing:6443
contexts:
...
users:
- name: kube:admin/api-crc-testing:6443
  user:
    token: REDACTED
```

`crc-admin` ve `crc-developer` bağlam adları kaynak koddandır; `AUTHINFO` ve `NAMESPACE` sütunları, dosya boyutları ve izinler, `insecure-skip-tls-verify` satırı örnektir.

**Doğrulama:** Çalışma sayfasının 5. bölümü: üç kimliği (`kube:admin`, `developer`, `system:admin`) nasıl kimlik doğruladıklarına (parola + OAuth token / istemci sertifikası), yetkilerine ve gerçek cluster'daki karşılıklarına göre tabloya yazın.

> **Uyarı:** `oc config view --raw` ve `cat ~/.kube/config` token'ları açık gösterir; çalıştırmayın, kanıta eklemeyin.

### İsteğe bağlı — Aynı incelemeyi betikle yapın ve sağlıklı durumu kaydedin

Adım 1–5'i elle yaptıktan sonra, kurs reposundaki salt okunur inceleme betiğiyle aynı bulguları tek raporda toplayın. Bu rapor LAB-16-06'da "sağlıklı durum" referansınız olur.

```bash
REPO=~/openshift
bash "$REPO/scripts/m16/crc-inspect.sh" --help
bash "$REPO/scripts/m16/crc-inspect.sh" | tee ~/m16/lab-16-04/inspect-baseline.txt
```

**Açıklama:**

- `REPO=~/openshift`: Kurs reposunu VM'e klonladığınız dizin; farklıysa düzeltin.
- `crc-inspect.sh`: Host, `crc` ve sürümleri, kullanıcı birimleri, libvirt, `~/.crc`, adlar ve portlar ve (`oc` ile giriş yaptıysanız) cluster bölümlerini `PASS` / `WARN` / `FAIL` / `INFO` satırlarıyla raporlar. **Salt okunur**dur: `crc start/stop/setup/delete/cleanup`, `oc login`, `oc debug` çalıştırmaz; pull secret, parola, kubeconfig ve SSH anahtarının içeriğini okumaz, yalnızca varlık ve izinlerini yazar.
- `--section NAME`: Yalnızca bir bölümü çalıştırır; `--no-cluster` cluster bölümünü atlar; `--crc-kubeconfig` cluster bölümü için `~/.crc/machines/crc/kubeconfig`'i (`system:admin`) kullanır.
- `tee`: Çıktıyı hem ekrana hem dosyaya yazar.

Betik `STATICALLY_VALIDATED` durumundadır: sözdizimi ve mantığı denendi, çalışan bir OpenShift Local'da henüz çalıştırılmadı (`scripts/README.md`). Raporu elle bulduklarınızla karşılaştırın; bir fark görürseniz `field-notes.md`'ye yazın. Raporda sır yoktur, ama kullanıcı adınız ve dosya yolları vardır; `evidence/`'a koymadan önce temizleyin.

## Sonuç Doğrulaması

- [ ] Çalışma sayfasının beş veri bölümü ve 6. gözlem/soru bölümü dolu; her OpenShift Local bulgusu gerçek cluster karşılığıyla eşlenmiş.
- [ ] Sır taşıyan dosyaları (`~/.crc/machines/crc/` altındaki dördü, bundle'daki `id_ecdsa_crc`, `~/.kube/config`) adlarıyla biliyorsunuz ve hiçbirini açmadınız.
- [ ] `getent` ↔ `dig` farkını ve API'ye giden yolu (ad → `127.0.0.1` → yönlendirici → CRC VM) bir cümleyle açıklayabiliyorsunuz.
- [ ] `/readyz` yolunun gerçek cluster'daki rolünü (yük dengeleyici sağlık kontrolü) yazdınız.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `virsh list` boş | `-c qemu:///system` yazılmadı (oturum libvirt'ine bağlandı) | Komuta `-c qemu:///system` ekleyin |
| `virsh: … authentication failed` | Kullanıcı bu oturumda `libvirt` grubunda değil | `id -nG`; çıkıp yeniden bağlanın |
| `jq: … crc-bundle-info.json: No such file` | `B` değişkeni boş veya yanlış dizin | `ls -d ~/.crc/cache/*/`; yolu elle yazın |
| `dig api.crc.testing` boş | Beklenen davranış | `getent hosts` ile karşılaştırın (README 5.10) |
| `ss` süreç adını göstermiyor | Süreç başka kullanıcınınsa `-p` göstermez | `sudo ss -tlnp …` (isteğe bağlı; `sudo` gerektirir) |
| `curl …/readyz`: `Could not resolve host` | `/etc/hosts` satırı yok veya instance kapalı | `crc status`, `getent hosts api.crc.testing` |
| `oc whoami`: `Unauthorized` | Token'ın süresi doldu veya instance yeniden oluşturuldu | Yeniden `oc login` |

## Temizlik

Bu lab yalnızca okur; cluster'da veya host'ta bir şey değiştirmez. Oluşan tek dosya çalışma sayfanızdır (sır içermez; içine sır yazmadığınızı kontrol edin). Oturumu kapatacaksanız:

```bash
crc stop
```

Ardından GCP VM'ini durdurun (ENV-01 H.2) ve `TERMINATED` durumunu görün.

## Challenge

1. **Günlükte açılış:** `~/.crc/crc.log` dosyasında son `crc start`'ın adımlarını bulun (`grep -n 'INFO' ~/.crc/crc.log | tail -40`). Sertifika yenilemesi yapıldı mı? Pull secret'ın cluster'a yerleştirildiğini gösteren bir satır var mı? Günlükten alıntı yapacaksanız sır içermediğini kontrol edin.
2. **İki bundle:** İki sürümün bundle'ı da önbellekteyse `crc-bundle-info.json` dosyalarını karşılaştırın: `openshiftInstallerVersion`, `clusterName`, `appsDomain` farklı mı?
3. **Kendi Route'unuz:** `developer` ile bir proje ve Route oluşturun (M05 LAB-05-02'deki gibi), sonra `grep` ile `/etc/hosts`'a bakın. Route adınız eklendi mi? Eklendiyse kim ekledi? Temizlikte projeyi silin.

**İpucu 3:** README 5.10 ve 11. bölümdeki "Route adresi Mac'ten açılmıyor" satırı. Kaynak koda göre beklenen davranış README'de yazılıdır; gerçekten öyle olup olmadığını gözleyin, gözleminiz materyale geri beslenecek. (Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1–2 ~16 dk (cluster gerektirmez; sınıfta `crc start` beklerken yaptırılabilir), Adım 3 ~10 dk, Adım 4 ~12 dk, Adım 5 ~8 dk.
- **Canlı demo:** Adım 4'ü yansıtın: önce `dig` (boş), sonra `getent` (`127.0.0.1`), sonra `ss` (host'ta dinleyen yönlendirici), sonra `curl /readyz` (`ok`). Ardından tahtaya D2'yi çizin ve "gerçek cluster'da bu dört satırın her birinin karşılığı ne?" diye sorun.
- **Vurgulanacak noktalar:** (1) Bundle meta verisi kurulum programının izini taşır: OpenShift Local önceden kurulmuştur. (2) `/etc/hosts` joker kayıt bilmez; gerçek cluster'da tek `*.apps` kaydı yeter. (3) `/readyz` yük dengeleyicinin sağlık kontrolüdür. (4) `system:admin` kubeconfig'i "kırık cam" anahtarıdır; kurulum dizinindeki `auth/kubeconfig` da öyledir.
- **Takılma noktaları:** `virsh` bağlantı URI'si; `jq` filtresinde tırnaklar; `ss -p`'nin başka kullanıcının süreç adını göstermemesi; öğrencilerin merakla `cat ~/.crc/machines/crc/kubeadmin-password` yazması (önceden uyarın).
- **Sınıf ortamı:** Ekran paylaşımında `crc console --credentials` ve `oc config view --raw` çalıştırmayın. Öğrenci kanıtlarında parola, token ve özel anahtar olmadığını kontrol edin.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (hedef: `ENV-01 (GCP VM)`, OpenShift Local 2.65.0 / 5.0.0) |
| Kanıt | — (`evidence/LAB-16-04/` henüz yok) |
| Statik kontrol | `~/.crc` dosya adları, `crc-bundle-info.json` alan adları, varsayılan domain adı `crc`, `ClusterDomain`/`AppsDomain`, user-mode SSH portu 2222, `network-mode` varsayılanı `user`, libvirt ağ ve havuz adları `crc-org/crc` v2.65.0 kaynak kodunda doğrulandı. Komutlar çalıştırılmadı |
| Açık engeller | Adım 3–5 pull secret bekliyor. Gözlenmeli (VM provası): 6443/443/80/2222 dinleyicisinin süreç adı; `virsh` paket adı; challenge 1 (`crc.log` satırları) ve challenge 2 (iki bundle karşılaştırması). Teknik incelemede kaynak koddan çözülenler (2026-12-08): bundle meta verisi ve dizin içeriği; instance diskinin backing file'ı; user-mode'da `crc` libvirt ağının yokluğu; `/etc/hosts` adları; dinleme adresleri; `/readyz`; `apiServerInternalURI`; `crc-admin`/`crc-developer` bağlamları; `crc config get` biçimi |

## Kaynaklar

- `crc` v2.65.0 kaynak kodu — dosya yolları ve adlar: <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/constants/constants.go>; bundle meta verisi: <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/machine/bundle/metadata.go>; ayarlar: <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/config/settings.go>; libvirt sabitleri: <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/machine/libvirt/constants.go> — 2026-12-08
- Yük dengeleyici sağlık kontrolü (`/readyz`): `openshift-docs` → `modules/installation-load-balancing-user-infra.adoc` — 2026-12-08
- Kurs ortamı ve ağ diyagramı: [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md) (Mimari, Faz F, Faz I)
