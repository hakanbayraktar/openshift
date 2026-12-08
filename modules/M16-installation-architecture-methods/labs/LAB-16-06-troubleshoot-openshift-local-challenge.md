# LAB-16-06 — Challenge: Açılmayan OpenShift Local ve Temiz Kaldırma

Bu challenge labında OpenShift Local'ın açılmadığı veya erişilemediği altı durumu (yedi parça: 1a, 1b ve 2–6) katman katman teşhis edersiniz: dördünü (1a, 2, 3, 4) kendi ortamınızda (veya eşinizin ortamında) geri alınabilir biçimde uygulayıp gerçekten yaşar, üçünü (1b bellek/OOM, 5 saat kayması, 6 süresi dolmuş sertifika) verilen günlük çıktılarından kâğıt üzerinde çözersiniz. Her senaryo için bir teşhis notu yazarsınız. Son olarak, isteğe bağlı ve yıkıcı bir adımda instance'ı temiz biçimde kaldırıp kalıntı kalmadığını kanıtlarsınız.

| | |
|---|---|
| **Modül** | M16 — Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~50 dk (+ isteğe bağlı temiz kaldırma ve yeniden kurma ~35 dk) |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel, Linux)` |
| **Gerekli yetki** | Host'ta `sudo` (Senaryo 2 `/etc/hosts` düzenler); OpenShift Local'da `kubeadmin` yalnızca doğrulama için |
| **Öğrenci başına ortam** | Kendi `crc-host` VM'i. Sınıfta ikili çalışma: herkes eşinin ortamına bir senaryo kurar, eş teşhis eder |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Senaryo 1a bugün, cluster olmadan çalıştırılabilir. Senaryo 1b, 5 ve 6 kâğıt üzerindedir. Senaryo 2, 3 ve 4 çalışan bir instance ister (pull secret sonrası). Senaryoların gerçek belirtileri henüz gözlenmedi. Senaryo 2, 3 ve 4'teki ileti metinleri `crc` v2.65.0 kaynak kodundan alındı; hangi komutta ve tam hangi biçimde görünecekleri ilk provada gözlenecek.

> **Uyarı — Yalnızca kendi lab ortamınızda:** Bu senaryolar bir sistemi kasıtlı olarak bozar. Yalnızca kendi `crc-host` VM'inizde veya kendi lab bilgisayarınızda, aşağıdaki **yedek alma ve geri alma** adımlarıyla birlikte uygulayın. Hiçbir senaryoda host'un saatini değiştirmeyin, SELinux'u veya güvenlik duvarını kapatmayın.

## Amaç

Bu lab sonunda:

- Açılmayan bir OpenShift Local'ı katman sırasıyla (host → `crc` servisleri → libvirt → ad çözümü → cluster) **sorun giderebileceksiniz**.
- Her sorun için belirtiden kök nedene giden kanıt zincirini bir teşhis notunda **yazabileceksiniz**.
- Saat kayması ile süresi dolmuş sertifikayı aynı hata iletisinden **ayırt edebileceksiniz**.
- OpenShift Local'ı host'ta kalıntı bırakmadan **kaldırabilecek** ve bunu **doğrulayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** challenge (rehbersiz teşhis; kurulum kartları rehberli)
- **Dağılım:** Hazırlık ~3 dk · Senaryo 1 ~6 dk · Senaryo 2 ~7 dk · Senaryo 3 ~10 dk (geri alma `crc stop`/`crc start` gerektirebilir) · Senaryo 4 ~6 dk · Senaryo 5–6 ~10 dk · Teşhis notlarını tamamlama ~8 dk · İsteğe bağlı temiz kaldırma ~10 dk + yeniden kurma ~25 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 5.12 (yaşam döngüsü) ve 5.14 (sorun giderme yaklaşımı) bölümleri; 11. bölümdeki tablo.
- [ ] LAB-16-04 tamamlandı: sağlıklı bir OpenShift Local'ın "röntgeni" çalışma sayfanızda.
- [ ] Senaryo 2–4 için instance çalışıyor; iki `crc` sürümü kurulu (Senaryo 4).
- [ ] Saklamak istediğiniz YAML'lar dışarı alındı (isteğe bağlı temiz kaldırma adımı instance'ı siler).
- [ ] Kurs reposu VM'de klonlu (`REPO=~/openshift`; farklı bir dizine klonladıysanız `REPO` değerini düzeltin). Arızaları kuran ve geri alan betikler `scripts/m16/` altındadır.

**Hazırlık:**

```bash
mkdir -p ~/m16/lab-16-06
REPO=~/openshift
crc version
crc status
ls -l ~/.local/bin/crc
bash "$REPO/scripts/m16/restore-crc.sh"
bash "$REPO/scripts/m16/crc-inspect.sh" --no-cluster | tee ~/m16/lab-16-06/baseline.txt
```

**Açıklama:**

- `crc version`, `crc status`, `ls -l ~/.local/bin/crc`: Başlangıçtaki sağlıklı durum; her senaryodan sonra bu duruma döndüğünüzü bu komutlarla doğrularsınız.
- `restore-crc.sh` (seçeneksiz): **Salt okunur** sağlık denetimi. Kayıtlı bir arıza olup olmadığını (türünü söylemeden), `crc` sürümünü, `api.crc.testing` çözümünü, üç `crc` kullanıcı birimini ve `crc status`'u denetler. Başlamadan önce kayıtlı arıza olmamalı.
- `crc-inspect.sh --no-cluster`: Host'un salt okunur "röntgeni" (LAB-16-04'teki inceleme); `--no-cluster` cluster bölümünü atlar. Teşhis sırasında karşılaştırma için saklanır.

Betikler `STATICALLY_VALIDATED` durumundadır (sözdizimi ve sahte komutlarla mantık denemesi; çalışan bir OpenShift Local'da henüz denenmedi, `scripts/README.md`).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` | DOCUMENTED | Deneysel — desteklenmiyor. Senaryo 3'ün geri alınması bir `crc stop` + `crc start` (~25 dk) gerektirebilir |
| `ENV-01 (yerel, Linux)` | DOCUMENTED | Aynı |
| Paylaşımlı makine | Uygun değil | Senaryolar host'u değiştirir |

## Senaryo

Destek ekibine dört geliştiriciden "OpenShift Local'ım çalışmıyor" talebi geldi; ayrıca iki eski talebin yalnızca günlük çıktıları elinizde. Her talep için belirtiyi kaydedecek, README 5.14'teki sıraya göre katman katman ilerleyecek, kök nedeni kanıtla bulacak, düzeltecek ve bir teşhis notu yazacaksınız.

```mermaid
flowchart LR
    B["Belirti"] --> L1["1 · Host<br/>kaynak · KVM · saat"]
    L1 --> L2["2 · crc ve servisleri<br/>sürüm · crc daemon"]
    L2 --> L3["3 · libvirt<br/>domain 'crc'"]
    L3 --> L4["4 · Ad çözümü<br/>/etc/hosts · getent"]
    L4 --> L5["5 · Cluster<br/>crc status · oc get co"]
    L5 --> K["Kök neden →<br/>çözüm → önleme"]
```

**Teşhis notu şablonu** — her senaryo için `~/m16/lab-16-06/senaryo-N.md`:

```text
Senaryo: N
Belirti (kullanıcının gördüğü, birebir):
Katman katman kontroller (komut → sonuç):
  1.
  2.
Kök neden:
Çözüm (uygulanan komutlar):
Doğrulama (sağlıklı duruma dönüldüğünün kanıtı):
Önleme (bir daha olmaması için):
Gerçek bir cluster kurulumunda karşılığı:
```

## Adımlar

Senaryo 2, 3 ve 4'ü **kurulum kartlarıyla** (Ek A) kurarsınız. Her kartın iki yolu vardır:

- **Betikle (önerilen):** `scripts/m16/break-crc.sh` kartı uygular ve geri alma bilgisini kaydeder; `scripts/m16/restore-crc.sh --apply` tam olarak geri alır ve doğrular. Betik seçeneksiz çalışınca yalnızca planı gösterir; `--confirm` ile ve sizden `break` yazmanızı istedikten sonra uygular. Aynı anda yalnızca bir arıza kaydeder.
- **Elle:** Kartta yazan komutlar. Betiğin yaptığı işi anlamak için kartı bir kez elle okuyun; ama aynı arızayı iki yolla birden kurmayın.

Sınıfta: eşinize bir kart seçin ve kartı ona göstermeden **onun** ortamında uygulayın (ya da eşiniz sizin ortamınızda uygular). Kendi başınıza çalışıyorsanız arızayı betiğe gizlice seçtirin; böylece hangi kartın uygulandığını bilmeden yalnızca belirtiden yola çıkarsınız:

```bash
bash "$REPO/scripts/m16/break-crc.sh" random
bash "$REPO/scripts/m16/break-crc.sh" random --confirm
```

**Açıklama:** İlk komut yalnızca planı gösterir ve hiçbir şeyi değiştirmez. İkincisi sizden `break` yazmanızı ister, sonra Kart 2, 3 veya 4'ten uygulanabilir olanlardan birini seçip uygular; hangisini seçtiğini söylemez. Geri alma bilgisi `~/.local/state/m16-crc/` altına kaydedilir. Teşhisi bitirmeden bu dizini **okumayın**; challenge'ı bozar. Teşhis ve düzeltmeden sonra:

```bash
bash "$REPO/scripts/m16/restore-crc.sh"
bash "$REPO/scripts/m16/restore-crc.sh" --show
```

**Açıklama:** İlk komut salt okunur denetimle sağlıklı duruma dönüp dönmediğinizi söyler. Kendi düzeltmeniz arızayı tam gidermediyse `--show` kayıtlı arızanın türünü gösterir; `--apply` geri alır (Ek A). Kartın içeriğine bakmadan teşhis notunuzu yazın.

> **Not — Çıktı bloklarının okunuşu:** Belirti bloklarında `[komut]` ile başlayan satır, kullanıcının çalıştırdığı komutu; altındaki satırlar o komutun çıktısını gösterir. Bunlar kopyalanacak komutlar değil, kayıt dökümleridir.

### Senaryo 1 — Kaynak

**1a (uygulamalı, cluster gerekmez):** Yeni bir geliştirici "kurulum standardını" uygularken şu komutların hata verdiğini söylüyor:

```bash
crc config set cpus 2
crc config set memory 8192
```

Belirtiyi kendiniz üretin, hata iletisini kaydedin ve teşhis notuna "neden reddedildi, doğru değer ne olmalı, bu kural nereden geliyor" sorularının yanıtını yazın. Ayarlar reddedildiği için geri alınacak bir şey yoktur; `crc config view` ile değerlerin değişmediğini doğrulayın.

**1b (kâğıt üzerinde):** Başka bir geliştiricinin 32 GiB bellekli VM'inden alınan çıktılar:

```text
[komut] crc config view
- cpus                                  : 6
- memory                                : 30720
- preset                                : openshift
[komut] free -g
               total        used        free      shared  buff/cache   available
Mem:              31          30           0           0           0           0
[komut] crc status
CRC VM:          Running
OpenShift:       Unreachable (v5.0.0)
[komut] journalctl -k --since "10 min ago" | tail -2
kernel: Out of memory: Killed process 4321 (crc) total-vm:…
kernel: oom_reaper: reaped process 4321 (crc) …
```

Bu çıktılar **kurgusaldır** (gerçek bir çalıştırmadan alınmadı). İpucu: Linux'ta user-mode ağ yığını ayrı bir süreç değildir, `crc daemon` sürecinin (`crc`) içinde çalışır. Kök neden nedir? Hangi ayar, hangi değere çekilmelidir? Önleme kuralını "host'a en az … bırakın" biçiminde yazın (README 5.9, LAB-16-03 Adım 3 gerekçeleri).

### Senaryo 2 — "API adı bulunamıyor"

Kurulum kartı: Ek A, Kart 2. Belirti (örnek):

```text
[komut] oc login -u kubeadmin https://api.crc.testing:6443
error: dial tcp: lookup api.crc.testing on 169.254.169.254:53: no such host
```

Katman sırasını izleyin. İpucu yok; LAB-16-04 çalışma sayfanızdaki ve `baseline.txt`'teki sağlıklı durumla karşılaştırın. Düzelttikten sonra `oc whoami` ve `curl -sk https://api.crc.testing:6443/readyz` ile doğrulayın.

> **Not:** Çalışan bir instance'ta `crc start` yazmak bu sorunu çözmez: VM zaten çalışıyorsa `crc start` "already running" deyip erken döner ve `/etc/hosts`'a dokunmaz (`crc` v2.65.0 `cmd/crc/cmd/start.go`). Satırları `crc`'ye yeniden yazdırmanın yolu `crc stop` + `crc start`'tır (~25 dk); daha hızlısı yedekten geri yüklemektir.

### Senaryo 3 — "Dün çalışıyordu, bugün cluster'a ulaşılamıyor"

Kurulum kartı: Ek A, Kart 3. Belirti (örnek):

```text
[komut] oc get nodes
Unable to connect to the server: dial tcp 127.0.0.1:6443: connect: connection refused
[komut] crc status
crc does not seem to be setup correctly, have you run 'crc setup'?
```

Kullanıcı "dün çalışıyordu" diyor; `crc setup`'ı hiç unutmadığından emin. `crc status` ileti metni `crc` v2.65.0 kaynak kodundandır (`pkg/crc/machine/status.go`): `crc status` bilgiyi `crc daemon`'dan alır ve daemon'a ulaşamayınca bu iletiyi verir. Hangi katmanda kopukluk var? Kanıtlayın, düzeltin, `crc status` ve `oc get nodes` ile doğrulayın. Düzeltme bir `crc stop` + `crc start` gerektirirse bekleme sırasında Senaryo 5–6'ya geçin.

> **İpucu:** İletinin önerdiği `crc setup`'ı hemen çalıştırmayın. Önce iletinin **neden** çıktığını kanıtlayın; kör uygulanan bir "çözüm" kök nedeni gizler.

### Senaryo 4 — "`crc` garip bir hata veriyor"

Kurulum kartı: Ek A, Kart 4. Belirti (örnek):

```text
[komut] crc status
CRC VM:          Running
OpenShift:       Running (v5.0.0)
…
[komut] crc start
… The executable version (2.64.0) doesn't match the daemon version (2.65.0) …
```

Kullanıcı "`crc status` her şey yolunda diyor ama `crc start` hata veriyor, `crc version` da tuhaf" diyor. İleti metni `crc` v2.65.0 kaynak kodundandır (`pkg/crc/daemonclient/client.go`); hangi komutta ve tam hangi biçimde görüneceği gözlenmeli. Aynı durumda `Bundle '…' was requested, but the existing VM is using '…'` iletisi de görülebilir (`cmd/crc/cmd/start.go`). `crc status` normal görünebilir, çünkü bilgiyi hâlâ eski sürümle çalışan `crc daemon`'dan alır.

> **Uyarı:** Bu senaryoyu teşhis ederken `crc setup`, `crc delete` veya `crc cleanup` **çalıştırmayın**; yanlış durumda çalıştırılan bu komutlar sorunu büyütür. Yalnızca okuyan komutlarla teşhis edin.

### Senaryo 5 — Saat (kâğıt üzerinde)

Bir geliştiricinin kendi Linux dizüstünden alınan çıktılar (**kurgusal**):

```text
[komut] crc start
…
INFO Waiting for kube-apiserver availability… [takes around 2min]
ERRO Error waiting for apiserver: x509: certificate has expired or is not yet valid: current time 2026-05-02T08:14:03Z is before 2026-11-13T09:40:12Z
[komut] date -u
Sat May  2 08:14:10 UTC 2026
[komut] timedatectl
               Local time: Sat 2026-05-02 11:14:12 +03
           Universal time: Sat 2026-05-02 08:14:12 UTC
System clock synchronized: no
              NTP service: inactive
[komut] crc version
CRC version: 2.65.0+e202c0
OpenShift version: 5.0.0
```

Soru: Sertifika mı dolmuş, yoksa saat mi yanlış? Hangi satır bunu kanıtlıyor? Çözüm komutları ne olur (README M01 systemd; `chronyd`)? Bu durumun gerçek bir cluster kurulumundaki karşılığı nedir (M18'de neden NTP sunucusu kuruyoruz)?

> **Uyarı:** Bu senaryoyu kendi host'unuzda saat değiştirerek **denemeyin**. Saat kayması GCP kimlik doğrulamasını, paket depolarını ve SSH'ı da bozabilir.

### Senaryo 6 — Süresi dolmuş sertifika (kâğıt üzerinde)

Aynı dizüstü, bir yıl sonra (**kurgusal**):

```text
[komut] date -u
Fri Oct 15 07:02:44 UTC 2027
[komut] timedatectl | grep synchronized
System clock synchronized: yes
[komut] crc version
CRC version: 2.64.0+458092
OpenShift version: 4.22.14
[komut] crc start
…
INFO Kubelet client certificate has expired, renewing it… [will take up to 5 minutes]
ERRO Failed to renew TLS certificates: please check if a newer CRC release is available
```

Soru: Bu kez saat doğru mu? Kök neden nedir (README 5.12: bundle sertifikası ne zaman dolar)? Resmî çözüm yolu hangi adımlardan oluşur? Geliştirici 4.22'de kalmak zorundaysa hangi soruyu araştırması gerekir? Bu kararı verirken hangi bilgiyi **doğrulanmalı** olarak işaretlersiniz?

## İsteğe bağlı — Temiz kaldırma ve doğrulama (YIKICI)

> **Uyarı — Yıkıcı ve geri alınamaz:** Bu adım OpenShift Local instance'ını içindeki **bütün** proje ve verilerle siler ve `crc setup`'ın host'ta yaptığı değişiklikleri geri alır. `crc cleanup` yalnızca "ayarları temizlemez": instance'ı da siler (CRC VM'i, `~/.crc/machines/`, libvirt depolama havuzu, `/etc/hosts` kayıtları, `crc` kullanıcı birimleri ve anahtarlıktaki pull secret kaydı; `crc` v2.65.0 `pkg/crc/preflight/preflight_checks_common.go`, `preflight_linux.go`; crc.dev sorun giderme belgesi). M06 ve sonrasında aynı instance'ı kullanacaksanız ya bu adımı **atlayın** ya da sonunda yeniden kurmaya (~25 dk) zaman ayırın. Sınıfta bu adım önerilmez.

**Önce kontrol edin** (hiçbir şeyi değiştirmez):

```bash
hostname
crc version
crc status
bash "$REPO/scripts/m16/restore-crc.sh"
```

**Açıklama:** Doğru makinede olduğunuzu (`hostname`), hangi `crc` sürümünün etkin olduğunu ve kayıtlı bir LAB-16-06 arızası kalmadığını görürsünüz. Kayıtlı bir arıza varsa önce `restore-crc.sh --apply` ile geri alın; yoksa kaldırma sonrası kalıntı kontrolü yanıltıcı olur. Saklamak istediğiniz YAML'ları (`oc get … -o yaml > dosya.yaml`) bu noktada dışarı aldığınızdan emin olun.

**Onaylı kaldırma:**

```bash
read -r -p "This deletes the OpenShift Local instance and undoes crc setup. Type DELETE to continue: " ANSWER
if [ "$ANSWER" = "DELETE" ]; then
  crc stop
  crc delete -f
  crc cleanup
else
  echo "Cancelled, nothing was changed."
fi
```

**Açıklama:**

- `read -r -p … ANSWER`: Sizden bir yanıt ister ve `ANSWER` değişkenine yazar. Yalnızca tam olarak `DELETE` yazarsanız kaldırma çalışır; başka her yanıt (boş Enter dahil) hiçbir şeyi değiştirmeden çıkar. Bu, yıkıcı bir komut bloğunu yanlışlıkla yapıştırmaya karşı bir emniyettir.
- `crc stop`: CRC VM'ini düzgünce kapatır.
- `crc delete -f`: Instance'ı (CRC VM'i ve diskini, `~/.crc/machines/crc/` içeriğini) onay sormadan siler. Bundle önbelleği kalır.
- `crc cleanup`: `crc setup`'ın host'ta yaptığı değişiklikleri geri alır: `crc` kullanıcı birimleri, `/etc/hosts` kayıtları, libvirt depolama havuzu ve (`system` kipindeyse) ağ, anahtarlıktaki pull secret kaydı. Instance hâlâ varsa onu da siler; bu yüzden tek başına çalıştırıldığında da yıkıcıdır. `crc` programları, `crc config` ayarları (`pull-secret-file` dahil) ve bundle önbelleği kalır.
- Her şeyi, önbellek dahil silmek isterseniz `crc delete --clear-cache` kullanılır; iki sürümün bundle'larını (~11,7 GB indirme) yeniden indirmek gerektiği için bu labda önerilmez.

**Kalıntı kontrolü:**

```bash
crc status
virsh -c qemu:///system list --all
systemctl --user list-unit-files 'crc-*'
grep -c 'crc.testing' /etc/hosts
ls -la ~/.crc ~/.crc/machines 2>&1 | head -20
du -sh ~/.crc/cache
```

**Açıklama:** Her komutun "temiz" yanıtı: `crc status`, `crc daemon` artık olmadığı için `crc does not seem to be setup correctly, have you run 'crc setup'?` der (Senaryo 3'teki iletinin aynısı; bu kez beklenen budur); `virsh` listesinde `crc` domain'i yoktur; `crc-*` kullanıcı birimleri listelenmez; `/etc/hosts`'ta `crc.testing` satırı sayısı `0`'dır; `~/.crc/machines` boştur veya yoktur; önbellek boyutu yerindedir. Kalıntıların kaynak koda göre beklenen hâli budur; gerçekte gördüğünüzü teşhis notuna ve `field-notes.md`'ye yazın.

**Geri dönüş (çalışmaya devam edecekseniz):**

```bash
crc setup
crc start
```

`crc config` ayarları (`cpus`, `memory`, `disk-size`, `pull-secret-file`) korunduğu için `crc start` yeni bir instance'ı aynı değerlerle oluşturur. `crc cleanup` anahtarlıktaki pull secret kaydını sildiği için `crc start` pull secret'ı yeniden `pull-secret-file` ayarındaki dosyadan okur; dosyanın yerinde ve mod 600 olduğunu kontrol edin. GCP VM'ini ve bütün bulut kaynaklarını tamamen kaldırmak bu labın konusu değildir: ENV-01 Faz J.

## Sonuç Doğrulaması

- [ ] Altı teşhis notu (`senaryo-1.md` … `senaryo-6.md`) şablondaki bütün alanlarla dolu.
- [ ] Uygulamalı senaryoların (2, 3, 4) her birinden sonra sağlıklı duruma dönüldü: `crc version` başlangıçtakiyle aynı, `crc status` iki satırda `Running`, `oc whoami` → `kube:admin`.
- [ ] Kayıtlı arıza kalmadı (`restore-crc.sh` seçeneksiz çalışınca kayıt olmadığını söylüyor); Kart 2'yi elle uyguladıysanız `/etc/hosts` yedeği geri yüklendi ve yedek dosyası silindi.
- [ ] (İsteğe bağlı) Temiz kaldırmanın kalıntı kontrolü kaydedildi.
- [ ] Notlarda sır yok.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Teşhise doğrudan `crc delete` ile başlandı | "Kapat-aç" refleksi | Önce katman sırasıyla kanıt toplayın; silme son çaredir |
| Senaryo 2'de `dig` boş döndü diye DNS sunucusu suçlandı | OpenShift Local'da DNS kaydı zaten yok | `getent hosts` ve `/etc/hosts` (README 5.10) |
| Senaryo 3'te birimler yeniden başlatıldı, `crc status` düzeldi ama `OpenShift: Unreachable` ve 6443 hâlâ kapalı | Port yönlendirmeleri yalnızca `crc start` sırasında, VM açılırken kurulur; birimleri başlatmak onları geri getirmez | `crc stop` + `crc start` (veya `restore-crc.sh --apply --restart-vm`) |
| Senaryo 3'te iletiye uyup `crc setup` çalıştırıldı | İletinin nedeni araştırılmadan önerisi uygulandı | Sorunu çözebilir ama kök neden kaydedilmez; teşhis notuna `systemctl --user status` kanıtını ekleyin |
| Senaryo 4'te `crc setup` çalıştırıldı | Uyarı atlandı | Etkin sürümü doğru programa döndürüp `crc setup`'ı **o** sürümle yeniden çalıştırın; `crc version` ve `crc status` ile doğrulayın |
| Senaryo 5'te "sertifika dolmuş, yeni `crc` indirelim" denildi | `current time … is before …` ifadesi okunmadı | "before" = saat geride; "after" = sertifika gerçekten dolmuş |
| `/etc/hosts.m16-backup` unutuldu | Kart 2 elle uygulandı, geri alma eksik | Kart 2'nin elle geri alma adımı |
| `break-crc.sh`: `A fault is already recorded` | Önceki arıza geri alınmadı | `restore-crc.sh --apply`, sonra yeni arıza |

## Temizlik

Her uygulamalı senaryonun geri alma adımı Ek A'dadır. Lab sonunda:

```bash
bash "$REPO/scripts/m16/restore-crc.sh"
ls -l ~/.local/bin/crc
crc version
crc status
ls /etc/hosts.m16-backup 2>/dev/null && echo "WARNING: backup file still present" || echo "no backup file left"
systemctl --user is-active crc-daemon.service crc-http.socket crc-vsock.socket
```

**Açıklama:** `restore-crc.sh` (seçeneksiz, salt okunur) kayıtlı arıza kalmadığını ve sağlık denetimlerinin geçtiğini söylemeli. Kayıt kaldıysa `restore-crc.sh --apply` çalıştırın. Ardından elle de kontrol edin: `crc` bağı başlangıçtaki sürümü göstermeli; `crc status` sağlıklı olmalı; elle alınmış yedek dosyası kalmamalı; üç `crc` kullanıcı birimi `active` olmalı (birim adları `crc` v2.65.0 kaynak kodundan; servisin talep üzerine başlatıldığı durumda `crc-daemon.service`'in `inactive` görünüp görünmediği gözlenmeli). Teşhis notlarınız `~/m16/lab-16-06/` altında kalır; sır içermez.

Oturumu kapatacaksanız `crc stop` ve GCP VM'ini durdurun (ENV-01 H.2).

## Challenge (ek)

1. **Kendi senaryonuz:** README 11. bölümdeki tablodan bu labda kullanılmayan bir satırı seçin; geri alınabilir bir kurulum kartı ve geri alma adımı yazın (yıkıcı olmamalı, saat ve güvenlik ayarlarına dokunmamalı). Eşinize uygulatın.
2. **Gerçek cluster'a çeviri:** Altı senaryonun her biri için gerçek bir bare metal kurulumda (M18) karşılık gelen hatayı bir cümleyle yazın (ör. Senaryo 2 ↔ eksik `api-int` kaydı).

(Çözümler ve teşhis notu model yanıtları: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Kartları ders öncesi hazırlayın (Ek A'yı yazdırıp kesin). İkililer: A, kartı `break-crc.sh <kart> --confirm` ile B'nin ortamına uygular, B teşhis eder; sonra rol değişir. Senaryo 3'ün geri alınması `crc stop` + `crc start` gerektirir (~25 dk); o senaryoyu en sona koymayın, beklemeyi kâğıt senaryolarıyla doldurun.
- **Betikler:** `break-crc.sh` yalnızca Kart 2, 3, 4'ü uygular; saat, SELinux, güvenlik duvarı, VM diski ve pull secret'a dokunmaz, `crc delete/cleanup/setup` çalıştırmaz. `restore-crc.sh --apply` geri alır ve doğrular. Ders sonunda herkese seçeneksiz `restore-crc.sh` çalıştırtın.
- **Vurgulanacak noktalar:** (1) Katman sırası: host → servisler → libvirt → ad → cluster; M18'deki gerçek kurulum teşhisi aynı sırayı izler. (2) "before" / "after" farkı: saat mi sertifika mı? (3) Yıkıcı komut son çaredir. (4) Her teşhisin bir "önleme" satırı vardır.
- **Takılma noktaları:** Öğrenciler belirtiyi okumadan komut çalıştırmaya başlar; hata metnini birebir kaydetmelerini isteyin. Senaryo 3'teki `crc setup` önerisi ve Senaryo 4'teki normal görünen `crc status` bilerek yanıltıcıdır; ikisinde de `crc setup` çalıştırma eğilimi yüksektir, uyarıyı sesli okuyun.
- **Güvenlik:** Hiçbir öğrencinin host saatini değiştirmediğini, SELinux'u veya `firewalld`'yi kapatmadığını kontrol edin. `/etc/hosts` yedeğinin geri yüklendiğini ders sonunda kontrol ettirin.
- **Ortamı olmayan öğrenci:** Senaryo 1, 5 ve 6 tamamen kâğıt üzerinde yapılabilir; 2–4 için eğitmenin kayıtlı kanıtı (`evidence/LAB-16-06/`, sahip doldurduktan sonra) kullanılır.
- Model teşhis notları: `instructor/challenge-solutions.md`. Rubrik: `instructor/rubric.md`.

## Ek A — Kurulum kartları

Her kartın **geri alma** adımı vardır. Kartı uygulayan kişi, teşhis bitince geri almanın yapıldığını kontrol eder. Her kart iki yolla uygulanabilir; birini seçin, ikisini birden kullanmayın:

- **Betikle (önerilen):** `break-crc.sh KART` planı gösterir, `break-crc.sh KART --confirm` (ve `break` yazmak) uygular; geri alma `restore-crc.sh --apply`. Betik geri alma bilgisini `~/.local/state/m16-crc/` altına kaydeder ve aynı anda tek arıza kabul eder.
- **Elle:** Kartın altındaki komutlar.

### Kart 2 — Ad çözümü

**Betikle:**

```bash
bash "$REPO/scripts/m16/break-crc.sh" hosts
bash "$REPO/scripts/m16/break-crc.sh" hosts --confirm
```

**Açıklama:** İlk komut planı gösterir. İkincisi `break` yazmanızı ister, `/etc/hosts`'un bir kopyasını ve silinecek satırları durum dizinine kaydeder, sonra `crc.testing` içeren satırları `sudo` ile siler. Dosyanın sahibi, izni ve SELinux etiketi korunur.

**Elle:**

```bash
sudo cp -a /etc/hosts /etc/hosts.m16-backup
sudo sed -i '/crc\.testing/d' /etc/hosts
```

**Açıklama:** Önce `/etc/hosts`'un izin ve SELinux bağlamını koruyan bir yedeği alınır (`cp -a`). Sonra `crc.testing` içeren satırlar silinir (`sed -i` dosyayı yerinde düzenler; `/…/d` eşleşen satırları siler).

**Geri alma (betikle):**

```bash
bash "$REPO/scripts/m16/restore-crc.sh" --apply
getent hosts api.crc.testing
```

**Geri alma (elle):**

```bash
sudo cp -a /etc/hosts.m16-backup /etc/hosts
sudo rm -f /etc/hosts.m16-backup
getent hosts api.crc.testing
```

Beklenen: `127.0.0.1       api.crc.testing`. Çalışan bir instance'ta `crc start` bu satırları yeniden yazmaz ("already running" deyip erken döner); yazdırmak için `crc stop` + `crc start` gerekir. Arıza sürerken yeni bir Route oluşturulursa `crc daemon` o Route'un adını `/etc/hosts`'a yeniden ekleyebilir; `api.crc.testing` bir Route olmadığı için eklenmez (gözlenmeli). `restore-crc.sh` bu durumu bilir: dosya arıza sonrası değiştiyse yalnızca eksik satırları ekler.

### Kart 3 — `crc daemon`

**Betikle:**

```bash
bash "$REPO/scripts/m16/break-crc.sh" daemon
bash "$REPO/scripts/m16/break-crc.sh" daemon --confirm
```

**Elle:**

```bash
systemctl --user stop crc-daemon.service crc-http.socket crc-vsock.socket
```

**Açıklama:** OpenShift Local'ın kullanıcı servisi ve onu talep üzerine başlatan iki soket birimi durdurulur (birim adları `crc` v2.65.0 kaynak kodundan). User-mode ağda VM'in ağ yığını ve host'taki port yönlendirmeleri bu servisin içindedir; servis durunca 6443/443/80 kapanır ve `crc status` daemon'a ulaşamaz. Betik yalnızca o anda etkin olan birimleri durdurur ve hangilerini durdurduğunu kaydeder.

**Geri alma (betikle):**

```bash
bash "$REPO/scripts/m16/restore-crc.sh" --apply --restart-vm
```

**Açıklama:** Önce birimleri (önce soketler, sonra servis) yeniden başlatır. OpenShift hâlâ `Running` değilse `--restart-vm` sayesinde `crc stop` + `crc start` yapar (instance ve veriler korunur, ~25 dk).

**Geri alma (elle):**

```bash
systemctl --user start crc-http.socket crc-vsock.socket crc-daemon.service
crc status
crc stop
crc start
```

**Açıklama:** Birimleri başlatmak `crc status`'u düzeltir, ama **yetmez**: port yönlendirmeleri yalnızca `crc start` sırasında, VM açılırken kurulur (`crc` v2.65.0 `cmd/crc/cmd/start.go`). Bu yüzden `crc status` `OpenShift: Unreachable` gösterir ve 6443 kapalı kalır; `crc stop` + `crc start` gerekir. ENV-01 Faz I aynı yolu önerir.

### Kart 4 — Yanlış `crc` sürümü

Ön koşul: İki `crc` sürümü kurulu (`~/.local/bin/crc-2.65.0`, `~/.local/bin/crc-2.64.0`), etkin sürüm 2.65.0 ve bir 5.0 instance'ı var.

**Betikle:**

```bash
bash "$REPO/scripts/m16/break-crc.sh" version --to 2.64.0
bash "$REPO/scripts/m16/break-crc.sh" version --to 2.64.0 --confirm
```

**Elle:**

```bash
ln -sfn ~/.local/bin/crc-2.64.0 ~/.local/bin/crc
```

**Açıklama:** `crc` sembolik bağı, mevcut instance'ı oluşturan programdan farklı bir sürüme çevrilir. Bu, ENV-01 H.5'teki geçişin `crc delete` adımı atlanarak yarıda bırakılmasına benzer. `crc daemon` birimi bu bağı değil, `crc setup`'ın oluşturduğu `~/.crc/bin/crc` bağını çalıştırır (`ExecStart=~/.crc/bin/crc daemon`); bu yüzden daemon eski (2.65.0) sürümle çalışmayı sürdürür. `crc status` bilgiyi daemon'dan aldığı için normal görünebilir; uyuşmazlık `crc start` gibi komutlarda ortaya çıkar. Etkin sürüm başlangıçta 2.64.0 idiyse `--to 2.65.0` kullanın veya sürüm numaralarını ters çevirin.

**Geri alma (betikle):**

```bash
bash "$REPO/scripts/m16/restore-crc.sh" --apply
```

**Geri alma (elle):**

```bash
ln -sfn ~/.local/bin/crc-2.65.0 ~/.local/bin/crc
crc version
crc status
```

Bu kart uygulandıktan sonra yanlışlıkla `crc setup` çalıştırıldıysa, geri almadan sonra `crc setup`'ı doğru sürümle bir kez daha çalıştırın (`~/.crc/bin/crc` bağı ve daemon birimi yeniden doğru programa yönelir).

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (hedef: `ENV-01 (GCP VM)`, OpenShift Local 2.65.0 ve 2.64.0) |
| Kanıt | — (`evidence/LAB-16-06/` henüz yok) |
| Statik kontrol | `crc` kullanıcı birimi adları, `crc config` asgari değerleri ve hata iletileri, `crc status`'un daemon'a bağımlılığı, `crc start`'ın çalışan VM'de erken dönmesi, port yönlendirmelerinin yalnızca `crc start`'ta kurulması, sürüm uyuşmazlığı iletisi, daemon biriminin `~/.crc/bin/crc daemon` çalıştırması ve `crc cleanup`'ın kapsamı `crc-org/crc` v2.65.0 kaynak kodunda doğrulandı (teknik inceleme, 2026-12-08). `scripts/m16/` betikleri `STATICALLY_VALIDATED`. Senaryo 1b, 5 ve 6 çıktıları kurgusaldır |
| Açık engeller | Pull secret bekleniyor (Senaryo 2–4, temiz kaldırma). Gözlenmeli (VM provası): Senaryo 1a iletilerinin terminaldeki biçimi; Senaryo 2, 3, 4'ün gerçek belirtileri ve iletilerin hangi komutta göründüğü; `break-crc.sh` / `restore-crc.sh`'nin çalışan OpenShift Local'da ilk çalıştırması; Kart 2 sürerken Route adlarının yeniden eklenip eklenmediği; 4.22 bundle'ı taşıyan daha yeni bir `crc` sürümünün olup olmadığı (Senaryo 6) |

## Kaynaklar

- OpenShift Local sorun giderme ve sertifika yenileme: <https://crc.dev/docs/installing/> ve ENV-01 Faz I — 2026-12-07
- `crc` kullanıcı birimleri, ön kontroller ve `crc cleanup` kapsamı: <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/preflight/preflight_checks_linux.go>, <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/preflight/preflight_linux.go>, <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/preflight/preflight_checks_common.go> — 2026-12-08
- `crc start` ve `crc status` davranışı: <https://github.com/crc-org/crc/blob/v2.65.0/cmd/crc/cmd/start.go>, <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/machine/status.go>, <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/daemonclient/client.go> — 2026-12-08
- Arıza betikleri: [`scripts/m16/`](../../../scripts/m16/) ve [`scripts/README.md`](../../../scripts/README.md)
- Bundle sertifika süresi: `versions.yaml` → `openshift_local.bundle_cert_validity` — 2026-12-07
- Kurulum sertifikaları ve saat: `openshift-docs` `enterprise-5.0` → `modules/installation-process-details.adoc` — 2026-12-08
