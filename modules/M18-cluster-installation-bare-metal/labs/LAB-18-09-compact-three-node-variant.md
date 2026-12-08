# LAB-18-09 — Compact 3 Node Varyantı: Fark Dosyaları ve Kurulum

Bu isteğe bağlı labda aynı helper ve aynı Agent-based Installer akışıyla worker'sız, üç node'lu (compact) bir cluster kurarsınız. Asıl öğrenilecek şey kurulumun kendisi değil, **farktır**: iki yapılandırma dosyasında neyin değiştiğini, helper'da (HAProxy Ingress hedefleri) neyin değişmesi gerektiğini ve kurulu cluster'da bunun nasıl göründüğünü (zamanlanabilir control plane, router Pod'larının yeri, boş worker havuzu) kanıtlarsınız.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 |
| **Süre** | ~120 dk (bunun ~60 dakikası kurulum beklemesi; tahmin, ölçülmedi) |
| **Uyumlu ortamlar** | ENV-08 (3 fiziksel sunucu) · `ENV-07 (tek host)` (deneysel) |
| **Gerekli yetki** | Helper'da `sudo`; ENV-07'de host'ta `sudo`; kurulumdan sonra `kubeadmin` (cluster-admin) |
| **Öğrenci başına ortam** | Paylaşılamaz: bir helper + üç makine. Sınıfta eğitmen kurar veya donanımı olan öğrenci yapar |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu ve donanım:** ENV-08 veya `ENV-07 (tek host)` donanımı ister; sahibi bu ortamı **henüz kurmadı**. Adım 1–3 (fark okuma, helper değişikliği, statik kontrol) bugün herhangi bir RHEL 10 helper'da yapılabilir; Adım 4–5 pull secret ve donanım ister. Bütün çıktılar **örnek çıktıdır**.

> **Uyarı — Aynı makineler, ayrı kurulum:** Compact cluster, LAB-18-08'deki 3 + 2 cluster'ın "dönüştürülmüş" hâli değildir; aynı adla (`ocp`) **yeni bir kurulumdur**. LAB-18-08 cluster'ı aynı makinelerdeyse önce onun Temizlik bölümündeki tam söküm adımlarını uygulamanız gerekir. Kurulu bir 3 + 2 cluster'ı compact'a çevirmenin desteklenen bir yolu yoktur.

## Amaç

Bu lab sonunda:

- Compact topolojinin `install-config.yaml` ve `agent-config.yaml` farkını satır satır **açıklayabileceksiniz**.
- Ingress yük dengeleyici hedeflerinin compact'ta neden control plane node'larına döndüğünü **açıklayabilecek** ve HAProxy yapılandırmasını buna göre **değiştirebileceksiniz**.
- Compact cluster'ı Agent-based Installer ile **kurabileceksiniz**.
- Kurulu cluster'da control plane node'larının iş yükü aldığını ve router Pod'larının nerede çalıştığını **kanıtlayabileceksiniz**.
- Compact ile 3 + N arasında bir müşteri için **seçim yapıp gerekçelendirebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli, isteğe bağlı
- **Dağılım:** Adım 1 ~10 dk · Adım 2 ~10 dk · Adım 3 ~15 dk · Adım 4 ~15 dk · Adım 5 ~60 dk (çoğu bekleme) · Adım 6 ~10 dk · Adım 7 ~5 dk · Temizlik ~5 dk
- Süreler tahminidir. Beklerken Adım 7'deki karşılaştırma tablosunu doldurun.

## Ön Koşullar

- [ ] LAB-18-08 tamamlandı veya en az Adım 1–5'i okundu: bu lab o akışı tekrar açıklamaz, yalnızca farkları gösterir.
- [ ] Helper hazır: LAB-18-02..04 ve 06; `preflight-baremetal.sh` sıfır hata.
- [ ] Ortam: ENV-08'de üç sunucu veya `ENV-07 (tek host)` (compact için tahmini 16+ iş parçacığı, 64 GiB RAM; ENV-07 "Boyut hesabı").
- [ ] Bu makinelerde başka bir cluster yok (yukarıdaki uyarı).
- [ ] Pull secret `~/pull-secret.txt` (mod `600`), SSH anahtarı `~/.ssh/ocp-lab.pub`, kurs reposu `~/openshift`.

**Ön kontrol (helper'da):**

```bash
REPO=~/openshift
openshift-install version
ls ~/ocp-install/ 2>/dev/null
sudo "$REPO/scripts/m18/preflight-baremetal.sh" --topology compact --variant haproxy --local
```

**Açıklama:**

- `ls ~/ocp-install/`: Eski kurulum dizinlerini görün. `ocp` dizini varsa ve içindeki cluster hâlâ çalışıyorsa önce LAB-18-08 Temizlik bölümünü uygulayın.
- `--topology compact`: DNS kontrolünde worker kayıtlarını aramaz; yalnızca `master0..2` ve uç nokta kayıtlarını sınar. Ingress kontrolü bu adımda henüz worker hedeflerini gösterir; Adım 2'de değiştireceksiniz.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-08 — 3 fiziksel sunucu + helper | DOCUMENTED | Sunucu başına asgari 4 çekirdek / 16 GB / 100 GB (ABI önerisi 8 vCPU / 16 GB / 120 GB). Compact'ta control plane iş yükü de taşıdığı için asgariden fazlası önerilir. Donanım henüz kurulmadı |
| `ENV-07 (tek host)` | DOCUMENTED | **Deneysel**; bulut host'ta iç içe sanallaştırma: **deneysel — desteklenmiyor** |
| ENV-04, ENV-01, ENV-00 | Uygulanmaz | Üç node'luk cluster sığmaz veya kurulum yetkisi yok. Adım 1–2 kâğıt üzerinde yapılabilir |

## Senaryo

Bir perakende zincirinin bölge deposunda yalnızca üç sunucu var ve rafta yer yok. Müşteri yüksek erişilebilirlik istiyor ama ayrı worker sunucularına bütçesi yok. Sizden aynı helper'la, üç sunucunun hem control plane hem worker olduğu bir cluster kurmanız ve "bu topoloji bize ne kazandırır, ne kaybettirir" sorusuna kanıtla yanıt vermeniz isteniyor.

```mermaid
flowchart LR
    subgraph V2["3 + 2 (LAB-18-08)"]
      LB1["HAProxy 443/80"] --> W0["worker0"] & W1["worker1"]
      A1["HAProxy 6443/22623"] --> M0a["master0..2"]
    end
    subgraph C["Compact (bu lab)"]
      LB2["HAProxy 443/80"] --> M0b["master0..2<br/>(control-plane + worker)"]
      A2["HAProxy 6443/22623"] --> M0b
    end
```

## Adımlar

### Adım 1 — Fark dosyalarını okuyun

```bash
cd "$REPO/modules/M18-cluster-installation-bare-metal/labs/files"
mkdir -p ~/m18/lab-18-09
diff <(grep -vE '^\s*(#|$)' lab-18-08/install-config.ha.yaml) <(grep -vE '^\s*(#|$)' lab-18-09/install-config.compact.yaml)
diff <(grep -vE '^\s*(#|$)' lab-18-08/agent-config.ha.yaml) <(grep -vE '^\s*(#|$)' lab-18-09/agent-config.compact.yaml) | head -20
grep -c 'hostname:' lab-18-08/agent-config.ha.yaml lab-18-09/agent-config.compact.yaml
```

**Açıklama:**

- `diff <(…) <(…)`: Yorumları ayıklanmış iki dosyayı karşılaştırır. Yorumlar farklı olduğu için ayıklamadan karşılaştırmak gürültü üretir.
- `head -20`: `agent-config` farkı uzun olduğu için ilk satırları gösterir.
- `grep -c 'hostname:'`: Her dosyadaki host kaydı sayısı.

**Örnek çıktı:**

```text
9c9
<     replicas: 2
---
>     replicas: 0
...
> (agent-config farkı: worker0 ve worker1 host kayıtları yok)
lab-18-08/agent-config.ha.yaml:5
lab-18-09/agent-config.compact.yaml:3
```

İlk fark satırının numarası örnektir; içerik repodaki dosyalardan gelir.

**Doğrulama:** `~/m18/lab-18-09/fark.md` dosyasına üç cümle yazın: (1) `install-config.yaml`'da ne değişti, (2) `agent-config.yaml`'da ne değişti, (3) neyin **değişmediği** (cluster adı, ağlar, `platform: none`, rendezvous host). `install-config.compact.yaml` başlık yorumunu okuyun ve tek compute makinesi hakkında ne dediğini not edin. Kaynakları karşılaştırın: Agent-based belgesinin topoloji tablosu compact cluster için "3 control plane, 0 veya 1 compute" listeler; "1 worker desteklenmez, 0 veya en az 2" kuralı ise UPI bare metal belgesine aittir. Bu lab 0 compute kullanır. Bir kuralı okurken hangi kurulum yönteminin belgesinden geldiğine neden bakmanız gerektiğini bir cümleyle yazın.

### Adım 2 — Helper: Ingress hedeflerini control plane'e çevirin

Compact'ta worker olmadığı için router Pod'ları control plane node'larında çalışır; HAProxy'nin 443 ve 80 havuzları bu node'lara gitmelidir. `haproxy.cfg` içinde bunun için yorum satırı olarak hazır bekleyen sunucu satırları vardır.

Önce mevcut hâli görün ve yedek alın:

```bash
grep -nE '^\s*#?server (worker|master)[0-9] .*:(443|80)$' /etc/haproxy/haproxy.cfg
sudo cp -a /etc/haproxy/haproxy.cfg /etc/haproxy/haproxy.cfg.ha
```

**Açıklama:**

- `grep -nE '^\s*#?server (worker|master)[0-9] .*:(443|80)$'`: Yalnızca Ingress havuzlarındaki (port 443 ve 80) sunucu satırlarını, yorumlu (`#server`) ya da etkin, satır numaralarıyla gösterir. 6443 ve 22623 havuzlarındaki satırlar bu desene uymaz.
- `cp -a … haproxy.cfg.ha`: 3 + 2 hâlinin yedeği; Temizlik'te geri dönmek için.

Şimdi worker satırlarını yoruma alın, master satırlarını açın:

```bash
sudo sed -i -E \
  -e 's/^(\s+)server (worker[0-9]) (worker[0-9]\.ocp\.lab\.example\.com:(443|80))$/\1#server \2 \3/' \
  -e 's/^(\s+)#server (master[0-2]) (master[0-2]\.ocp\.lab\.example\.com:(443|80))$/\1server \2 \3/' \
  /etc/haproxy/haproxy.cfg
grep -nE '^\s*#?server (worker|master)[0-9] .*:(443|80)$' /etc/haproxy/haproxy.cfg
sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK && sudo systemctl reload haproxy
```

**Açıklama:**

- `sed -i -E -e … -e …`: Dosyayı yerinde düzenler; `-E` genişletilmiş düzenli ifade kullanır. Birinci ifade `server workerN workerN.ocp…:443|80` satırlarının başına `#` koyar; ikincisi `#server masterN masterN.ocp…:443|80` satırlarındaki `#`'yi kaldırır. `\1` girintiyi korur. Desenler alan adını içerdiği için kendi alan adınız farklıysa düzeltin.
- İkinci `grep`: Sonucu görün; Ingress havuzlarında üç etkin `master` satırı, iki yorumlu `worker` satırı beklenir.
- `haproxy -c -f … && echo CONFIG-OK && … reload`: Yapılandırmayı sınar; yalnızca çıkış kodu `0` ise `CONFIG-OK` yazar ve `reload` çalışır (LAB-18-04 Adım 2'deki kalıp; bazı HAProxy sürümleri ayrıca `Configuration file is valid` yazar). `CONFIG-OK` görmezseniz yedekten dönün: `sudo cp -a /etc/haproxy/haproxy.cfg.ha /etc/haproxy/haproxy.cfg`.
- `systemctl reload haproxy`: Bağlantıları koparmadan yeni yapılandırmayı yükler.

**Örnek çıktı (ikinci `grep`):**

```text
166:    #server worker0 worker0.ocp.lab.example.com:443
167:    #server worker1 worker1.ocp.lab.example.com:443
169:    server master0 master0.ocp.lab.example.com:443
170:    server master1 master1.ocp.lab.example.com:443
171:    server master2 master2.ocp.lab.example.com:443
179:    #server worker0 worker0.ocp.lab.example.com:80
180:    #server worker1 worker1.ocp.lab.example.com:80
182:    server master0 master0.ocp.lab.example.com:80
183:    server master1 master1.ocp.lab.example.com:80
184:    server master2 master2.ocp.lab.example.com:80
CONFIG-OK
```

**Satır numaraları örnektir.** Yukarıdaki numaralar repodaki `labs/files/lab-18-04/haproxy.cfg` dosyasının 2026-12-08 tarihli hâlinden alındı; dosya güncellenirse kayar. Önemli olan sıradır: her Ingress havuzunda iki yorumlu `worker` satırı ve hemen altında üç etkin `master` satırı.

> **Not — DNS:** `forward.zone`'daki `worker0`/`worker1` kayıtları kalabilir; compact kurulum onları kullanmaz. Kaldırmanız gerekmez. `api`, `api-int` ve `*.apps` kayıtları V2'de yine helper'ı gösterir.

**Doğrulama:**

```bash
curl -s 'http://127.0.0.1:9000/stats;csv' | cut -d, -f1,2,18 | grep ingress
```

Beklenen: `ingress-router-443` ve `ingress-router-80` havuzlarında `master0..2` satırları (henüz `DOWN`; node yok). `worker` satırı görünmemeli.

### Adım 3 — Kurulum dizini ve statik kontrol

LAB-18-08 Adım 3'ün aynısıdır; yalnızca dizin ve kaynak dosyalar farklıdır.

```bash
mkdir -p ~/ocp-install/compact ~/ocp-install/backup-compact
chmod 700 ~/ocp-install ~/ocp-install/compact ~/ocp-install/backup-compact
cp "$REPO/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-09/install-config.compact.yaml" ~/ocp-install/compact/install-config.yaml
cp "$REPO/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-09/agent-config.compact.yaml" ~/ocp-install/compact/agent-config.yaml
```

MAC, NIC adı, kök disk veya IP'leriniz örnekten farklıysa `vi ~/ocp-install/compact/agent-config.yaml` ile düzeltin. Sonra yer tutucuları LAB-18-08 Adım 3'teki `python3` betiğiyle doldurun; betikteki ilk yolu `~/ocp-install/compact/install-config.yaml` olarak değiştirin. Ardından:

```bash
chmod 600 ~/ocp-install/compact/*.yaml
cp -p ~/ocp-install/compact/install-config.yaml ~/ocp-install/compact/agent-config.yaml ~/ocp-install/backup-compact/
"$REPO/scripts/m18/preflight-baremetal.sh" --topology compact --variant haproxy --install-dir ~/ocp-install/compact
```

**Açıklama:** Ayrı bir yedek dizini (`backup-compact`) kullanmak, 3 + 2 yedeğinizle karışmasını önler. `--topology compact` ve `--install-dir` birlikte, dosyaların compact plana uyduğunu sınar.

**Doğrulama:** Son satırda `0 failed`.

### Adım 4 — ISO'yu üretin ve yalnızca üç makineyi açın

```bash
openshift-install agent create image --dir ~/ocp-install/compact --log-level=info
chmod 600 ~/ocp-install/compact/agent.x86_64.iso ~/ocp-install/compact/auth/* ~/ocp-install/compact/.openshift_install.log
```

**Açıklama:** LAB-18-08 Adım 5 ile aynı; log dosyası da `600` yapılır, çünkü Adım 5'teki `install-complete` `kubeadmin` parolasını bu dosyaya yazar; bu kez çıktıda `0 worker replicas` benzeri bir satır beklenir (metin doğrulanmalı).

ISO'yu makinelere LAB-18-08 Adım 6'daki gibi ulaştırın. **`ENV-07 (tek host)`** için ISO'yu `scp` ile host'a alıp `restorecon` uyguladıktan sonra yalnızca üç satırlık listeyi kullanın:

```bash
NODES="master0,52:54:00:00:64:11,8,16384
master1,52:54:00:00:64:12,8,16384
master2,52:54:00:00:64:13,8,16384"
```

ve LAB-18-08 Adım 6a'daki `while … virt-install …` döngüsünü bu `NODES` değeriyle çalıştırın (scp kaynağını `ocp-install/compact/agent.x86_64.iso` olarak değiştirin).

> **Uyarı:** Compact kurulumda worker makinesi **açmayın**. Beklenmeyen bir makine kuruluma katılmaya çalışırsa kurulum ya bekler ya da fazla host uyarısı verir (davranış doğrulanmalı).

**ENV-08:** Yalnızca üç sunucuyu ISO'dan açın; `master0` önce.

### Adım 5 — Kurulumu izleyin

```bash
openshift-install agent wait-for bootstrap-complete --dir ~/ocp-install/compact --log-level=info
openshift-install agent wait-for install-complete --dir ~/ocp-install/compact --log-level=info
```

**Açıklama:** LAB-18-08 Adım 8–9 ile aynı.

> **Uyarı — Parola ekrana basılır:** `install-complete` komutunun son satırlarından biri `kubeadmin` parolasını açık metin olarak içerir ve aynı satır `.openshift_install.log` dosyasına da yazılır. Ekran görüntüsü almayın, çıktıyı not dosyalarına kopyalamayın, ekran paylaşırken komut bitmeden paylaşımı durdurun.

Farkı izlemek için ikinci terminalde HAProxy stats sayfasına bakın: bu kez Ingress havuzlarında `master0..2` `UP` olacak.

```bash
watch -n 10 "curl -s 'http://127.0.0.1:9000/stats;csv' | cut -d, -f1,2,18"
```

**Beklerken:** Adım 7'deki karşılaştırma tablosunu doldurmaya başlayın.

### Adım 6 — Compact olduğunu kanıtlayın

```bash
export KUBECONFIG=~/ocp-install/compact/auth/kubeconfig
oc get nodes
oc get scheduler cluster -o jsonpath='{.spec.mastersSchedulable}{"\n"}'
oc get pods -n openshift-ingress -o wide
oc get machineconfigpools
"$REPO/scripts/m18/cluster-validate.sh" --masters 3 --workers 0
"$REPO/scripts/m18/verify-lb.sh" --readyz
```

**Açıklama:**

- `oc get nodes`: Üç node; `ROLES` sütununda üçü de `control-plane,master,worker` göstermelidir.
- `oc get scheduler cluster -o jsonpath='{.spec.mastersSchedulable}'`: Cluster genelindeki zamanlayıcı ayarı. Compact'ta `true` beklenir: control plane node'ları normal iş yükü Pod'larını da alır. 3 + 2'de `false`'tur.
- `oc get pods -n openshift-ingress -o wide`: Varsayılan Ingress Controller'ın router Pod'ları ve çalıştıkları node (`NODE` sütunu). Compact'ta `master` node'larında olmalılar; HAProxy 443/80 hedeflerini bu yüzden değiştirdiniz.
- `oc get machineconfigpools`: `master` ve `worker` havuzları. Compact'ta `worker` havuzunda makine sayısı (`MACHINECOUNT`) `0` beklenir; node'lar `master` havuzundadır.
- `cluster-validate.sh --masters 3 --workers 0`: `--workers 0`, "yalnızca worker rolü taşıyan" node sayısının sıfır olmasını bekler; control plane node'larının worker rolü bu sayıma girmez.
- `verify-lb.sh --readyz`: Console yolunun yeni Ingress hedefleri üzerinden çalıştığını kanıtlar.

**Örnek çıktı:**

```text
NAME      STATUS   ROLES                         AGE   VERSION
master0   Ready    control-plane,master,worker   38m   v1.36.6
master1   Ready    control-plane,master,worker   55m   v1.36.6
master2   Ready    control-plane,master,worker   55m   v1.36.6
true
NAME                              READY   STATUS    RESTARTS   AGE   IP               NODE      ...
router-default-5f9c7d8b9d-abcde   1/1     Running   0          40m   192.168.100.12   master1   ...
router-default-5f9c7d8b9d-fghij   1/1     Running   0          40m   192.168.100.13   master2   ...
NAME     CONFIG                 UPDATED   UPDATING   DEGRADED   MACHINECOUNT   READYMACHINECOUNT   ...
master   rendered-master-...    True      False      False      3              3                   ...
worker   rendered-worker-...    True      False      False      0              0                   ...
```

Pod adları, IP'ler ve router replika sayısı örnektir; router'ın kaç replika çalıştırdığı ve hangi node'lara yerleştiği gözlenmeli.

**Doğrulama:** `cluster-validate.sh` → `0 failed`; Web Console açılıyor.

### Adım 7 — Compact mı, 3 + N mi?

`~/m18/lab-18-09/karar.md` dosyasına aşağıdaki tabloyu kendi gözlemlerinizle doldurun ve senaryodaki müşteri için bir öneri yazın.

| Ölçüt | Compact (3) | 3 + 2 |
|---|---|---|
| Sunucu sayısı | 3 | 5 |
| İş yükü nerede çalışır | | |
| Router Pod'ları / Ingress LB hedefleri | | |
| Bir node kaybında etcd quorum'u | | |
| Bir node kaybında iş yükü kapasitesi | | |
| Ağır bir uygulamanın control plane'i etkileme riski | | |
| Güncelleme sırasında kapasite | | |
| Sonradan worker ekleme | LAB-18-12 (ikinci gün) | LAB-18-12 |
| Hangi müşteriye uygun | | |

**İpucu:** `architecture.md` D15 ve ders notunun topoloji bölümü bu tablonun iskeletini verir; tabloyu kendi gözlemlerinizle (Adım 6) doldurun.

## Sonuç Doğrulaması

- [ ] `~/m18/lab-18-09/fark.md` ve `karar.md` dolu ve sır içermiyor.
- [ ] HAProxy 443/80 havuzları `master0..2`'yi gösteriyor; yedek `/etc/haproxy/haproxy.cfg.ha` var.
- [ ] `oc get nodes`: 3 node, `control-plane,master,worker`, hepsi `Ready`.
- [ ] `mastersSchedulable` → `true`; router Pod'ları master node'larında.
- [ ] `cluster-validate.sh --masters 3 --workers 0` → `0 failed`; `verify-lb.sh --readyz` geçiyor.

## Sık Karşılaşılan Hatalar

| Belirti | Olası neden | Çözüm |
|---|---|---|
| Kurulum bitti, Console açılmıyor; stats'ta Ingress havuzu `DOWN` | HAProxy 443/80 hâlâ worker'ları gösteriyor | Adım 2; `sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK && sudo systemctl reload haproxy` |
| `CONFIG-OK` yazmıyor (`haproxy -c` sıfırdan farklı kodla döndü) | `sed` deseni alan adınıza uymadı ya da satırlar elle bozuldu | Yedekten dönün, deseni kendi alan adınızla düzeltin veya satırları `vi` ile değiştirin |
| İstatistik sayfasında `master` satırları `MAINT (resolution)` | Ad çözülemiyor (kurs dosyasında `init-addr … none` olduğu için HAProxy açılır ama çözülemeyen sunucuyu bakımda tutar) | `verify-dns.sh --topology compact`; `getent hosts master0.ocp.lab.example.com`; helper'ın `/etc/resolv.conf`'u (LAB-18-04 Sık hatalar) |
| Kurulum "host bekleniyor"da kalıyor | Dördüncü bir makine açıldı veya bir master eksik | Yalnızca üç makine; `virsh list --all` |
| `cluster-validate.sh`: `worker-only nodes: 2, expected 0` | Yanlış kubeconfig: eski 3 + 2 cluster'a bakıyorsunuz | `echo $KUBECONFIG`; `~/ocp-install/compact/auth/kubeconfig` |
| `mastersSchedulable` `false` | Compact değil, 3 + N kuruldu (yanlış dosya) | `grep replicas` yedek dosyada; dosyaları karıştırmayın |

## Temizlik

**Compact cluster'ı tutacaksanız** (ör. LAB-18-11 veya LAB-18-12 için): `chmod 600 ~/ocp-install/compact/auth/* ~/ocp-install/compact/.openshift_install.log`; ISO'yu silin (`shred -u ~/ocp-install/compact/agent.x86_64.iso`; ENV-07'de host'taki `/var/lib/libvirt/images/ocp-agent.iso`; ENV-08'de httpd dizinindeki kopya ve sanal medya — LAB-18-08 Adım 11).

**Tam söküm ve 3 + 2'ye dönüş (yıkıcı):**

> **Uyarı — Yıkıcı adım:** Cluster geri alınamaz şekilde silinir.

1. Node'ları silin: LAB-18-08 Temizlik bölümündeki `virsh` döngüsü (ENV-07) veya ENV-08 Faz H.2.
2. Kurulum dizinini güvenle silin:

```bash
find ~/ocp-install/compact -type f -exec shred -u {} +
rm -rf ~/ocp-install/compact
```

3. HAProxy'yi 3 + 2 hâline döndürün:

```bash
sudo cp -a /etc/haproxy/haproxy.cfg.ha /etc/haproxy/haproxy.cfg
sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK && sudo systemctl reload haproxy
grep -nE '^\s*server (worker|master)[0-9] .*:(443|80)$' /etc/haproxy/haproxy.cfg
```

**Açıklama:** Son `grep` yalnızca etkin satırları gösterir; Ingress havuzlarında `worker0`/`worker1` beklenir.

4. Yedeğe ihtiyacınız yoksa: `shred -u ~/ocp-install/backup-compact/*.yaml`.

**Temizliği doğrulama:** `sudo virsh list --all` çıktısında `ocp-*` yok (ENV-07); `ls ~/ocp-install/` çıktısında `compact` yok; `preflight-baremetal.sh --topology ha --variant haproxy --local` 3 + 2 için yine `0 failed`.

## Challenge

1. **Compact'a worker eklemek:** Compact cluster'a LAB-18-12'deki yöntemle iki worker eklerseniz router Pod'ları nereye gider? HAProxy Ingress havuzunu nasıl değiştirmeniz gerekir? `mastersSchedulable` değeri kendiliğinden değişir mi? Önce tahmininizi yazın, sonra (donanım varsa) deneyin.
2. **Kaynak hesabı:** Müşterinin uygulaması toplam 12 vCPU ve 32 GiB bellek istiyor. Resmî asgari değerleri (control plane 4 / 16 GB) ve control plane bileşenlerinin de kaynak tükettiğini dikkate alarak compact için sunucu başına ne kadar CPU/RAM önerirsiniz? Varsayımlarınızı açıkça yazın; ölçmediğiniz bir sayıyı kesin bilgi gibi sunmayın.
3. **Tek dosya, iki topoloji:** `install-config` ve `agent-config` farklarını tek bir şablondan üretmek için hangi değişkenler yeterlidir? (Otomasyon M27'ye hazırlık; yalnızca değişken listesi ve gerekçesi.)

**İpucu:** 1 için Ingress Controller'ın router Pod'larını hangi node'lara yerleştirdiğini belirleyen ayara ve node rol etiketlerine bakın. (Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Ne zaman yapılır:** İsteğe bağlıdır. Donanım tek ise sınıfta ya LAB-18-08 ya bu lab canlı kurulur; ikisi aynı gün yapılmaz (yeniden kurulum yarım gün sürebilir). Çoğu sınıfta Adım 1–2 ve Adım 7 kâğıt üzerinde, Adım 6 kayıtlı kanıtla işlenir.
- **Vurgulanacak noktalar:** (1) Fark tek bir sayıdır (`replicas: 0`) ama etkisi helper'a kadar uzanır. (2) Ingress LB hedefi "router Pod'larının çalıştığı node'lar"dır; topoloji değişince hedef değişir. (3) Kural kaynağına bakın: UPI belgesi "0 veya en az 2 worker" der; Agent-based belgesi compact için "0 veya 1 compute" listeler. Bu lab 0 kullanır. (4) Compact ↔ 3 + N dönüşümü yoktur; yeniden kurulumdur.
- **Takılma noktaları:** HAProxy'yi değiştirmeyi unutmak (en sık); `sed` desenini kendi alan adına uyarlamamak; eski kubeconfig'le doğrulama yapmak; dördüncü makineyi açmak.
- **Sınıfa sorular:** "Compact'ta bir node düştü. etcd ne durumda, uygulamalar ne durumda?" · "Bu müşteri neden SNO değil de compact istiyor?"
- Zaman planı: `instructor/notes.md` S8.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08); cluster kurulumu provası yapılmadı |
| Tarih | 2026-12-08 |
| Ortam | — (hedef: ENV-08 veya `ENV-07 (tek host)`, OpenShift 5.0.3 ve 4.22.24). Donanım henüz kurulmadı |
| Kanıt | — (`evidence/LAB-18-09/` henüz yok) |
| Statik kontrol | Compact kuralları (UPI: 0 veya ≥2 compute; ABI topoloji tablosu: 0 veya 1 compute; compact'ta Ingress hedefleri control plane) openshift-docs UPI ve ABI modüllerinde doğrulandı. `sed` desenleri repodaki `haproxy.cfg` satırlarına göre yazıldı; RHEL 10 helper'da çalıştırılmadı |
| Açık engeller (doğrulanmalı) | ISO üretim çıktısındaki replika satırı; fazla makine açıldığındaki davranış; router replika sayısı ve yerleşimi; `agent-config` farkının `diff` çıktısı biçimi; gerçek süreler |

## Kaynaklar

- Üç node'lu cluster yapılandırması: openshift-docs `modules/installation-three-node-cluster.adoc` (`enterprise-5.0`) — <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-three-node-cluster.adoc> — 2026-12-08
- Yük dengeleme gereksinimleri (compact'ta Ingress hedefleri): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-load-balancing-user-infra.adoc> — 2026-12-08
- Agent-based Installer topolojileri: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/understanding-agent-install.adoc> — 2026-12-08
- Kursun örnek dosyaları: `labs/files/lab-18-09/`, `labs/files/lab-18-04/haproxy.cfg`
