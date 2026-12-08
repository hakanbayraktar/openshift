# LAB-17-06 — IPI Kurulumu: `create cluster`, Bootstrap İzleme, Erişim

Bu labda önceki labların hazırlığıyla AWS üzerinde, kurulum programının altyapıyı kendisinin oluşturduğu (installer-provisioned infrastructure, IPI) bir OpenShift cluster'ı kurarsınız. Kurulumu başlatmadan önce son bir kapıdan geçer, kurulum sürerken installer'ın log mesajlarını ve AWS'de doğan kaynakları izler, kurulum bitince cluster'a erişir ve oluşan ücretli kaynakları sayarsınız. Lab, aynı gün **LAB-17-08 (imha)** ile kapanır.

| | |
|---|---|
| **Modül** | M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~90 dk (bunun ~45 dakikası bekleme; tahmin, ölçülmedi) |
| **Uyumlu ortamlar** | `ENV-10 (AWS IPI)` — rehber: [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../../environments/ENV-10-aws-bare-metal/aws-ipi.md) Faz D, E, F, G |
| **Gerekli yetki** | AWS'de kurulum kimliği (`ocp-installer`, `AdministratorAccess`, uzun ömürlü anahtar); kurulumdan sonra cluster'da `system:admin` / `kubeadmin` (cluster-admin). İş istasyonunda normal kullanıcı |
| **Öğrenci başına ortam** | Her kurulum için **ayrı** AWS hesabı, ayrı onaylı bütçe, ayrı alt alan adı ve ayrı pull secret. Varsayılan sınıf düzeni: eğitmen tek bir cluster kurar, öğrenciler izler |
| **Doğrulama durumu** | `BLOCKED` — onaylı AWS bütçesi yok (kursun bütçesi 0). Belge düzeyi: `DOCUMENTED` |

> **Uyarı — Bu lab para harcatır ve onay gerektirir:** `openshift-install create cluster` onlarca ücretli AWS kaynağı oluşturur: EC2 makineleri, EBS diskleri, NAT gateway'ler, Elastic IP ve diğer public IPv4 adresleri, yük dengeleyiciler, S3 bucket'ları, Route 53 kayıtları ve private zone. Ücret ilk kaynakla başlar ve **imhaya kadar** sürer. Bu lab ancak (1) yazılı onay kaydında "F" işaretliyken, (2) LAB-17-04'teki tarihli maliyet tahmini onaylı tutarın içindeyken ve (3) aynı gün LAB-17-08'i yapacak zamanınız varken başlatılır. Kursun varsayılan bütçesi **0 USD**'dir; bu koşullar sağlanmadan komutu çalıştırmayın.

> **Uyarı — Başarısız kurulum da ücretlenir:** Kurulum yarıda kalsa veya hata verse bile oluşturulan kaynaklar **kendiliğinden silinmez**; kurulum dizinini silmek de cluster'ı silmez. Her durumda LAB-17-08'deki `destroy cluster` ve yetim taraması yapılır.

> **Uyarı — Sırlar:** Kurulum bitince installer varsayılan olarak `kubeadmin` parolasını **terminale yazar** ve aynı bilgiyi kurulum dizinindeki `.openshift_install.log` dosyasına kaydeder. Bu lab `create cluster`'ı `--skip-password-print` ile çalıştırır (Adım 4); ama `wait-for install-complete` bu bayrağı tanımaz. `auth/kubeconfig` ve `auth/kubeadmin-password` cluster'a sınırsız erişim verir. Ekran paylaşıyorsanız kurulumun son satırlarında paylaşımı durdurun. Bu dosyalar ve log hiçbir repoya, ekran görüntüsüne veya maskelenmemiş kanıta girmez. Hesap kimliği, gerçek alan adı ve pull secret da girmez.

## Amaç

Bu lab sonunda:

- Kurulumu başlatmadan önce bütçe, kota, DNS, kimlik ve girdi kontrollerinden oluşan son kapıyı **uygulayabileceksiniz**.
- `openshift-install create cluster` ile AWS'de IPI kurulumu **yapabileceksiniz**.
- Installer'ın log mesajlarından kurulumun hangi aşamada olduğunu (API, bootstrap, bootstrap'ın silinmesi, Operator'lar) **izleyebilecek** ve her aşamanın zaman aşımını **açıklayabileceksiniz**.
- Kurulum bitince cluster'a `system:admin` olarak **erişebilecek** ve sağlığını **doğrulayabileceksiniz**.
- Oluşan ücretli kaynakları salt okunur komutlarla **sayabilecek**, maskeli kanıt **kaydedebileceksiniz**.
- Başarısız bir kurulumda log **toplayıp** imhaya **yönlendirebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Adım 1–3 (kapı, `tmux`, kurulum dizini) ~20 dk · Adım 4–5 (başlatma ve izleme) ~45 dk bekleme · Adım 6–8 (erişim, sayım, kanıt) ~20 dk · tampon ~5 dk
- **Ders akışı önerisi:** Kurulum beklerken ders notunun 5.8–5.10 bölümlerini (kurulum akışı, kimlik bilgisi kipleri, Machine API) işleyin; her aşama mesajı geldiğinde ekrana dönün.
- Kurulum süresi kursta ölçülmedi; OpenShift belgesindeki örnek çıktı `36m22s` gösterir. Kendi süreniz `aws-timeline.txt`'ye yazılır.

## Ön Koşullar

- [ ] LAB-17-02: `ocp-installer` profili, `~/ocp-install/aws-session.env`, onay kaydı; anahtar `Active` (devre dışı bıraktıysanız yönetici kimliğinizle Console'dan yeniden etkinleştirin).
- [ ] LAB-17-03: `BASE_DOMAIN` için tek bir public hosted zone, delegasyon doğrulanmış.
- [ ] LAB-17-04: seçilen dosya için ön kontrol `0 failed`; maliyet çalışma sayfası onaylı.
- [ ] LAB-17-05: dosya hazırlama yöntemini biliyorsunuz.
- [ ] ENV-10 **Faz D**: `openshift-install`, `oc` (ve STS kullanılacaksa `ccoctl`) `~/ocp-tools/$OCP_VERSION/` altında, `sha256sum` doğrulanmış; gerçek pull secret `~/.secrets/ocp/pull-secret.json` (mod `600`); SSH anahtarı `~/.ssh/ocp-aws` (D.3, D.4).
- [ ] İş istasyonu (`crc-host`) kurulum ve **imha bitene kadar** açık kalacak. Google Cloud tarafında da ücret işler (ENV-01); `crc-host`'un 8 saatlik en uzun çalışma süresi ve 23:00 otomatik durdurma zamanlaması oturumunuzu kesmemeli.
- [ ] Önünüzde kurulum + LAB-17-07 + LAB-17-08 için kesintisiz zaman var.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-10 (AWS IPI)` + `crc-host` iş istasyonu | `BLOCKED` (bütçe yok) | Ücretli; onay kaydı zorunlu |
| `ENV-10` + başka bir Linux iş istasyonu | `BLOCKED` | Aynı; kurulum dizini imhaya kadar o makinede kalır |
| macOS iş istasyonu | Kısmi | `openshift-install` çalışır; kursun komutları Linux varsayar; STS için `ccoctl` yalnızca Linux |
| Developer Sandbox / OpenShift Local | Uygun değil | Kurulum konusu bulut altyapısıdır |
| Kayıtlı kanıt (`evidence/LAB-17-06/`) | Henüz yok | İlk gerçek kurulumdan sonra öğrenciler kanıttan izler |

## Senaryo

Müşteri onayı verdi: bugün tek bir oturumda kurulum yapılacak, cluster kısa bir tur için kullanılacak ve gün bitmeden imha edilecek. Siz kurulumu başlatacak, ekibe her aşamada "şu an ne oluyor" diye anlatacak, kurulum bitince cluster'ın sağlıklı olduğunu kanıtlayacak ve finans ekibine "şu anda hesapta şu kadar ücretli kaynak açık" diyen bir sayım bırakacaksınız.

```mermaid
sequenceDiagram
  participant W as İş istasyonu (openshift-install)
  participant A as AWS
  participant B as Bootstrap makinesi
  participant C as Control plane (3)
  W->>W: Yerel geçici control plane (Cluster API)
  W->>A: VPC, subnet, NAT, yük dengeleyiciler, DNS, IAM
  W->>A: Bootstrap + 3 control plane makinesi
  B->>C: Geçici API, etcd'nin kurulmasına yardım
  W->>C: "API up" → "bootstrapping complete"
  W->>A: Bootstrap kaynaklarını sil
  C->>A: Machine API worker'ları oluşturur
  W->>C: Operator'lar hazır → "Install complete!"
```

Ayrıntılı akış ve kimin neyi oluşturduğu: [`architecture.md` D6](../architecture.md#3-d6--ipi-kurulum-akışı).

## Adımlar

### Adım 1 — Son kontrol (kapı)

```bash
source ~/ocp-install/aws-session.env
grep -E 'Approved budget ceiling|\[.\] F ' ~/ocp-install/aws-session-notes.md
"$REPO_DIR/scripts/m17/aws-preflight.sh" \
  --region "$AWS_REGION" \
  --base-domain "$BASE_DOMAIN" \
  --cluster-name "$CLUSTER_NAME" \
  --control-plane-type m6i.xlarge \
  --compute-type m6i.xlarge \
  --control-plane-replicas 3 \
  --compute-replicas 3 \
  --pull-secret ~/.secrets/ocp/pull-secret.json \
  --ssh-key ~/.ssh/ocp-aws.pub
echo "exit code: $?"
```

**Açıklama:**

- `grep …`: Onay kaydında bütçe tutarının dolu ve "F" satırının işaretli (`[x] F`) olduğunu gösterir.
- `aws-preflight.sh … --pull-secret … --ssh-key …`: LAB-17-04'teki kontrollere ek olarak pull secret dosyasının geçerli JSON olduğunu (içeriğini yazmadan) ve SSH açık anahtarının doğru biçimde olduğunu denetler. `--cluster-name`, zone'da aynı adlı eski bir cluster'ın kaydı kalmadığını kontrol eder.
- Küçük dosyayı (`aws-small`) kuracaksanız: `--compute-type m6i.large --compute-replicas 2 --zones 1`. LAB-17-05'teki gibi worker sayısını değiştirdiyseniz değerleri dosyanızla eşleştirin.

**Örnek çıktı (doğrulanmadı, son satırlar):**

```text
== 7. Installation inputs ==
PASS  pull secret is valid JSON with registries: cloud.openshift.com quay.io registry.connect.redhat.com registry.redhat.io
PASS  SSH public key looks valid: ssh-ed25519

aws-preflight: 19 passed, 0 warnings, 0 failed
exit code: 0
```

**Başlatmadan önce hepsi "evet" olmalı:**

- [ ] Onay kaydında "F" işaretli; bugünkü oturumun tarihli tahmini onaylı tutarın içinde.
- [ ] Ön kontrol `0 failed`.
- [ ] Takviminizde "cluster en geç şu saatte imha edilecek" hatırlatması var (ENV-10 0.4).
- [ ] İş istasyonu imha bitene kadar açık kalacak.
- [ ] LAB-17-08 için zaman ayrıldı.

Bir tanesi bile "hayır" ise **durun**. Bu noktaya kadar yaptığınız hiçbir şey (zone hariç) ücret doğurmadı.

### Adım 2 — `tmux` oturumu

```bash
tmux new -s ocp-aws
```

**Açıklama:**

- `tmux new -s ocp-aws`: Adı `ocp-aws` olan bir terminal oturumu açar. SSH bağlantınız koparsa kurulum durmaz; yeniden bağlanıp `tmux attach -t ocp-aws` ile dönersiniz.
- `tmux` yoksa `sudo dnf -y install tmux` ile kurulur (kurulum için onayınızı verin).
- Yeni pencere: `Ctrl-b` ardından `c`; pencereler arası geçiş: `Ctrl-b` ardından `n`. Oturumdan çıkmadan ayrılmak: `Ctrl-b` ardından `d`.

`tmux` içinde değişkenleri yeniden yükleyin ve SSH anahtarını agent'a ekleyin:

```bash
source ~/ocp-install/aws-session.env
eval "$(ssh-agent -s)" && ssh-add ~/.ssh/ocp-aws
ssh-add -l
```

**Açıklama:** Kurulum başarısız olursa installer bootstrap loglarını SSH ile toplamaya çalışır; bunun için kurulumda verdiğiniz anahtar agent'ta yüklü olmalıdır (ENV-10 D.4).

### Adım 3 — Kurulum dizinini gerçek sırlarla hazırlayın

ENV-10 **E.2–E.3**'teki komutları uygulayın. Özet:

```bash
source ~/ocp-install/aws-session.env
VARIANT=default
mkdir -p "$INSTALL_DIR" && chmod 700 "$INSTALL_DIR"
ls -A "$INSTALL_DIR"
cp "$REPO_DIR/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-05/install-config.aws-$VARIANT.yaml" \
  "$INSTALL_DIR/install-config.yaml"
sed -i \
  -e "s|<BASE_DOMAIN>|$BASE_DOMAIN|g" \
  -e "s|<CLUSTER_NAME>|$CLUSTER_NAME|g" \
  -e "s|<AWS_REGION>|$AWS_REGION|g" \
  -e "s|<OWNER_TAG>|$OWNER_TAG|g" \
  -e "s|<EXPIRY_DATE>|$EXPIRY_DATE|g" \
  "$INSTALL_DIR/install-config.yaml"
```

**Açıklama:**

- `VARIANT`: `default` (varsayılan) veya `small`. Küçük dosyada ayrıca `<AWS_ZONE>` doldurulur (ENV-10 E.2).
- `ls -A "$INSTALL_DIR"`: Dizin **boş** olmalı. `metadata.json` veya `.openshift_install_state.json` görürseniz durun: önceki bir cluster imha edilmemiş olabilir (LAB-17-08).
- `cp` ve `sed`: LAB-17-05 Adım 3 ile aynı; bu kez değerler gerçek.

Pull secret ve SSH açık anahtarını, ekrana basmadan, LAB-17-05 Adım 4'teki Python programıyla yerleştirin; bu kez **gerçek** dosyalarla:

```bash
python3 - "$INSTALL_DIR/install-config.yaml" ~/.secrets/ocp/pull-secret.json ~/.ssh/ocp-aws.pub <<'EOF'
# Replace <PULL_SECRET_JSON> and <SSH_PUBLIC_KEY> without printing secrets.
import json
import pathlib
import sys

cfg, pull_secret, ssh_key = (pathlib.Path(p) for p in sys.argv[1:4])
text = cfg.read_text()
compact = json.dumps(json.loads(pull_secret.read_text()), separators=(",", ":"))
text = text.replace("<PULL_SECRET_JSON>", compact)
text = text.replace("<SSH_PUBLIC_KEY>", ssh_key.read_text().strip())
cfg.write_text(text)
print("placeholders replaced")
EOF
chmod 600 "$INSTALL_DIR/install-config.yaml"
grep -nE '<[A-Z_]+>' "$INSTALL_DIR/install-config.yaml" | grep -v '^[0-9]*:#' || echo "no placeholders left outside comments"
cp "$INSTALL_DIR/install-config.yaml" ~/ocp-install/install-config.$CLUSTER_NAME.backup.yaml
chmod 600 ~/ocp-install/install-config.$CLUSTER_NAME.backup.yaml
```

**Açıklama:**

- Python programı: Pull secret'ı tek satıra sıkıştırıp yerleştirir; SSH **açık** anahtarını (`.pub`) ekler. Özel anahtar dosyaya girmez.
- `grep … || echo …`: Yorum dışı yer tutucu kalmadığını doğrular.
- `cp … backup.yaml`: Installer dosyayı **tüketir**; yedek repo dışında, mod `600`.

> **Uyarı:** Bu dosyayı `cat` ile ekrana basmayın; pull secret içerir. Alanları görmek için LAB-17-05 Adım 5'teki Python kontrolünü kullanın.

**İsteğe bağlı — STS dosyası:** `aws-sts` dosyasını kuracaksanız ENV-10 **E.4**'ü uygulayın. `ccoctl aws create-all` ek ücretli ve kalıcı kaynaklar (S3 bucket'ı, isteğe bağlı CloudFront) oluşturur ve `destroy cluster` bunları **silmez**; ek onay gerekir.

### Adım 4 — Kurulumu başlatın

> **Uyarı — Ücretli adım:** Bu komut çalıştığı anda AWS'de ücretli kaynaklar oluşmaya başlar. Adım 1'deki kapıdan geçmediyseniz çalıştırmayın. Komut bir kurulum dizini için **yalnızca bir kez** çalıştırılabilir.

```bash
source ~/ocp-install/aws-session.env
date -u +"start %Y-%m-%dT%H:%M:%SZ" | tee -a ~/ocp-install/aws-timeline.txt
openshift-install create cluster --dir "$INSTALL_DIR" --log-level=info --skip-password-print
date -u +"installer-exit %Y-%m-%dT%H:%M:%SZ rc=$?" | tee -a ~/ocp-install/aws-timeline.txt
```

**Açıklama:**

- `date -u … | tee -a aws-timeline.txt`: Başlangıç saatini repo dışındaki zaman çizelgesine yazar. Toplam açık kalma süresi (maliyet) bu dosyadan hesaplanır (LAB-17-08).
- `openshift-install create cluster --dir … --log-level=info`: Kurulumu başlatır. `--dir` `install-config.yaml`'ın bulunduğu dizindir. `--log-level` `debug`, `warn` veya `error` da olabilir; dizindeki `.openshift_install.log` her durumda ayrıntılı logu tutar.
- `--skip-password-print`: Kurulum bitince `kubeadmin` parolasını terminale **basmaz**; onun yerine parolanın bulunduğu dosyanın yolunu yazar. Böylece parola `tmux` kaydırma geçmişine ve ekran paylaşımına düşmez. Bayrak 4.22 ve 5.0'da yalnızca `create cluster` için vardır (installer kaynağı `cmd/openshift-install/create.go`).

> **Uyarı — Bayrak parolayı yok etmez:** Parola `auth/kubeadmin-password` dosyasında durur ve sırdır. `wait-for install-complete` komutunda bu bayrak **yoktur**: kurulumu Adım 5'teki "yarıda kesilirse" yoluyla bitirirseniz parola hem terminale hem `.openshift_install.log` dosyasına yazılır. Kaynak koda göre bayraklı `create cluster` parola satırını log dosyasına da yazmaz; bu gerçek kurulumda **doğrulanmalı**. Her iki durumda da `.openshift_install.log` dosyasını sır gibi ele alın (`chmod 600`, maskelemeden paylaşmayın). Kurulumdan sonra `tmux` kaydırma geçmişini `tmux clear-history` ile temizleyin.
- Son satır installer bittiğinde saati ve çıkış kodunu (`rc=0` başarılı) yazar. `$?` bir önceki komutun çıkış kodudur; bu yüzden satır doğrudan installer'dan sonra gelir.

Installer önce iş istasyonunda **geçici bir yerel control plane** (Cluster API için `kube-apiserver` + `etcd`) başlatır; AWS kaynaklarını bu yerel control plane'deki Cluster API sağlayıcısı (CAPA) oluşturur. AWS için Terraform kullanılmaz. Ayrıntı: ders notu 5.8.

### Adım 5 — İzleyin: aşama mesajları ve AWS tarafı

Komut çalışırken ilk pencerede `INFO` satırları akar. İkinci bir `tmux` penceresinde (`Ctrl-b c`) aşamaları kursun izleme betiğiyle süzerek izleyin:

```bash
source ~/ocp-install/aws-session.env
"$REPO_DIR/scripts/m17/install-watch.sh" --help
"$REPO_DIR/scripts/m17/install-watch.sh" --dir "$INSTALL_DIR" --phases --until-done
```

**Açıklama:**

- `install-watch.sh`: `.openshift_install.log` dosyasını `tail -F` ile izleyen **salt okunur** bir betiktir; installer'ı çalıştırmaz, bulut API'si çağırmaz, kurulum dizinine yazmaz. Log dosyası henüz yoksa oluşmasını bekler.
- `--dir`: `create cluster`'a verdiğiniz kurulum dizini.
- `--phases`: Yalnızca aşağıdaki tablodaki aşama mesajlarını (yerel control plane, API bekleme, bootstrap, Operator'lar, kurulum sonu, geçen süre) ve `warning`/`error`/`fatal` satırlarını gösterir. `error` ve `fatal` satırları `>>` ile ve renkli işaretlenir.
- `--until-done`: `Install complete!` (imhada `Uninstallation complete!`) veya bir `level=fatal` satırı görülünce izlemeyi kendisi bitirir. Bu durumda `fatal` görüldüyse çıkış kodu 1 olur.
- Betik içinde `password` geçen satırı **hiçbir zaman** basmaz, yerine `[masked]` notu yazar; AWS erişim anahtarı kimliklerini (`AKIA…`) ve 12 haneli hesap numaralarını maskeler. Bu bir güvenlik ağıdır, garanti değildir: paylaşmadan önce çıktıyı yine okuyun.
- Diğer seçenekler (`--lines`, `--from-start`, `--no-follow`, `--no-color`) `--help` çıktısındadır. Kayıtlı bir logu sonradan okumak için `--no-follow --from-start --phases` kullanılır (LAB-17-09).

> **İpucu — Betik yoksa:** Aynı süzgeç elle de kurulabilir: `tail -F "$INSTALL_DIR/.openshift_install.log" | grep --line-buffered -E 'local control plane|Waiting up to|API .* up|Destroying the bootstrap|cluster operator|Install complete|level=(error|fatal)'`. Bu süzgeç parola satırını tesadüfen dışarıda bırakır, maskeleme yapmaz; betik tercih edilir.

**Aşamalar ve zaman aşımları** (installer kaynak kodundan, `release-5.0` ve `release-4.22`, `cmd/openshift-install/create.go` ve `command/waitfor.go`):

| Sıra | Mesaj (özü) | Ne oluyor | Zaman aşımı |
|---|---|---|---|
| 1 | `Started local control plane with envtest` | İş istasyonunda geçici Cluster API control plane'i açıldı | — |
| 2 | Altyapı mesajları | VPC, subnet, NAT, yük dengeleyiciler, DNS kayıtları, IAM rolleri; bootstrap ve 3 control plane makinesi | — |
| 3 | `Waiting up to 20m0s (until …) for the Kubernetes API at https://api.<cluster>.<domain>:6443...` | API'nin yanıt vermesi bekleniyor (önce bootstrap'taki geçici API) | 20 dk |
| 4 | `API v1.xx.x up` | API yanıt verdi | — |
| 5 | `Waiting up to 45m0s (until …) for bootstrapping to complete...` | Control plane kendi etcd'si ve API'siyle ayağa kalkıyor | 45 dk (bazı durumlarda 60) |
| 6 | `Destroying the bootstrap resources...` | Bootstrap bitti; bootstrap makinesi ve geçici kaynakları siliniyor | — |
| 7 | `Waiting up to 40m0s (until …) for the cluster at https://api…:6443 to initialize...` | Machine API worker'ları açıyor; Operator'lar kuruluyor | 40 dk (bazı durumlarda 60) |
| 8 | `Waiting up to 30m0s (until …) to ensure each cluster operator has finished progressing...` → `All cluster operators have completed progressing` | Operator'ların kararlı hale gelmesi bekleniyor | 30 dk |
| 9 | `Install complete!` | Kurulum bitti; erişim bilgileri yazılır | — |

> **Not:** Mesaj metinleri installer kaynağından alınmıştır; sürümler arasında küçük farklar olabilir. Kendi kurulumunuzdaki gerçek satırları ve saatlerini maskeleyip kanıta ekleyin (Adım 8).

**AWS tarafında makinelerin doğuşunu izleyin** (üçüncü pencere, salt okunur):

```bash
source ~/ocp-install/aws-session.env
aws ec2 describe-instances --region "$AWS_REGION" \
  --filters "Name=tag:owner,Values=$OWNER_TAG" "Name=instance-state-name,Values=pending,running,shutting-down" \
  --query 'Reservations[].Instances[].[Tags[?Key==`Name`]|[0].Value,InstanceType,Placement.AvailabilityZone,State.Name]' \
  --output table
```

**Açıklama:**

- `--filters "Name=tag:owner,Values=$OWNER_TAG"`: `install-config.yaml`'daki `userTags.owner` etiketini taşıyan makineleri seçer. Bu etiket installer'ın oluşturduğu her kaynağa eklenir.
- `instance-state-name …`: Açılan, çalışan ve kapanmakta olan makineler.
- `--query …`: Her makinenin `Name` etiketi, tipi, AZ'si ve durumu.
- Bu komutu birkaç dakikada bir çalıştırın: önce bootstrap ve 3 control plane, 6. aşamadan sonra bootstrap'ın `shutting-down` olması, 7. aşamada worker'ların gelmesi.

**Örnek çıktı (doğrulanmadı):** Installer makine nesnelerini `<infraID>-bootstrap-0` ve `<infraID>-master-<n>` adlarıyla üretir (`pkg/asset/machines/aws/awsmachines.go`); EC2 `Name` etiketinin bu adla birebir aynı olduğu gerçek kurulumda **doğrulanmalı**. Bootstrap, control plane ile aynı instance tipindedir ve `publish: External` olduğunda public subnet'te public IP ile çalışır.

```text
----------------------------------------------------------------------
|                          DescribeInstances                          |
+--------------------------------+-------------+----------------+-----------+
|  ocp-ab1cd-bootstrap-0         |  m6i.xlarge |  eu-central-1a |  running  |
|  ocp-ab1cd-master-0            |  m6i.xlarge |  eu-central-1a |  running  |
|  ocp-ab1cd-master-1            |  m6i.xlarge |  eu-central-1b |  running  |
|  ocp-ab1cd-master-2            |  m6i.xlarge |  eu-central-1c |  running  |
+--------------------------------+-------------+----------------+-----------+
```

İsterseniz installer'ın yerel control plane çıktılarına da bakın:

```bash
ls -la "$INSTALL_DIR/.clusterapi_output/" 2>/dev/null | head
```

**Açıklama:** Installer'ın iş istasyonunda çalıştırdığı yerel `kube-apiserver` ve `etcd`'nin logları ve Cluster API nesneleri bu dizindedir (installer kaynağı, `pkg/clusterapi/localcontrolplane.go`). Kurulum takılırsa teşhiste kullanılır (LAB-17-09).

**Komut yarıda kesilirse** (terminal kapandı, zaman aşımı): kurulum AWS'de sürüyor olabilir. **`create cluster`'ı yeniden çalıştırmayın**; aynı dizinle beklemeye devam edin:

```bash
openshift-install wait-for bootstrap-complete --dir "$INSTALL_DIR" --log-level=info
openshift-install wait-for install-complete --dir "$INSTALL_DIR" --log-level=info
```

**Açıklama:**

- `wait-for bootstrap-complete`: Bootstrap aşamasının bitmesini bekler.
- `wait-for install-complete`: Kurulumun tamamlanmasını bekler; bitince erişim bilgilerini yeniden yazar. Bu komutta `--skip-password-print` yoktur: parola terminale ve log dosyasına yazılır. Komutu çalıştırmadan önce ekran paylaşımını durdurun, bittikten sonra `tmux clear-history` çalıştırın.

### Adım 6 — Kurulum bitti: erişim ve sağlık

Kurulum başarıyla bitince ilk pencerenin son satırları şöyledir:

**Örnek çıktı (resmî belgedeki örnekten ve `--skip-password-print` için installer kaynağındaki iletiden uyarlanmıştır; değerler örnektir):** Bayraksız kurulumda (veya `wait-for install-complete` ile bitişte) `Credentials omitted …` satırının yerinde `Login to the console with user: "kubeadmin", and password: "…"` satırı görünür.

```text
INFO Install complete!
INFO To access the cluster as the system:admin user when using 'oc', run
    export KUBECONFIG=/home/kullanici/ocp-install/aws/auth/kubeconfig
INFO Access the OpenShift web-console here: https://console-openshift-console.apps.ocp.aws.example.com
INFO Credentials omitted, if necessary verify the /home/kullanici/ocp-install/aws/auth/kubeadmin-password file
INFO Time elapsed: 36m22s
```

Dosyaları koruyun ve erişin:

```bash
source ~/ocp-install/aws-session.env
date -u +"installed %Y-%m-%dT%H:%M:%SZ" | tee -a ~/ocp-install/aws-timeline.txt
chmod 600 "$INSTALL_DIR/auth/kubeconfig" "$INSTALL_DIR/auth/kubeadmin-password" "$INSTALL_DIR/.openshift_install.log"
ls -la "$INSTALL_DIR" "$INSTALL_DIR/auth"
export KUBECONFIG="$INSTALL_DIR/auth/kubeconfig"
oc whoami
oc whoami --show-server
oc get clusterversion
oc get nodes -o wide
oc get clusteroperators
```

**Açıklama:**

- `chmod 600 …`: `kubeconfig` (sınırsız erişim), `kubeadmin-password` ve parolayı da içeren log yalnızca sizin okuyabileceğiniz hale gelir.
- `ls -la`: Kurulum dizininde `metadata.json` (imha için **zorunlu**), `auth/`, durum dosyası ve log görünür. **Bu dizini imha bitene kadar silmeyin**; aynı sürümdeki `openshift-install` da yerinde kalır.
- `export KUBECONFIG=…`: `oc`'un bu cluster'ın kimlik dosyasını kullanmasını sağlar; yalnızca bu terminalde geçerlidir.
- `oc whoami` → `system:admin`; `--show-server` → `https://api.<CLUSTER_NAME>.<BASE_DOMAIN>:6443`.
- `oc get clusterversion`: `AVAILABLE=True`, `PROGRESSING=False`, sürüm `OCP_VERSION`.
- `oc get nodes -o wide`: 3 control plane + 3 worker (küçük dosyada 2), hepsi `Ready`; `-o wide` iç IP'leri ve işletim sistemi görüntüsünü de gösterir.
- `oc get clusteroperators`: Her satırda `AVAILABLE=True`, `PROGRESSING=False`, `DEGRADED=False`.

**Örnek çıktı (doğrulanmadı, kısaltılmış):**

```text
system:admin
https://api.ocp.aws.example.com:6443
NAME      VERSION   AVAILABLE   PROGRESSING   SINCE   STATUS
version   5.0.3     True        False         5m      Cluster version is 5.0.3
NAME                                          STATUS   ROLES                  AGE   VERSION
ip-10-0-12-34.eu-central-1.compute.internal   Ready    control-plane,master   40m   v1.36.6
ip-10-0-56-78.eu-central-1.compute.internal   Ready    worker                 25m   v1.36.6
...
```

Web Console: `oc whoami --show-console` adresini tarayıcıda açın; kullanıcı `kubeadmin`, parola `auth/kubeadmin-password` dosyasında (ekrana basmadan dosyadan kopyalayın; ENV-10 G.2). `kubeadmin` geçici bir kullanıcıdır; kalıcı kimlik sağlayıcı M10'da anlatılır.

### Adım 7 — Ücretli kaynakları sayın (salt okunur)

```bash
source ~/ocp-install/aws-session.env
INFRA_ID=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["infraID"])' "$INSTALL_DIR/metadata.json")
echo "infraID: $INFRA_ID" | tee -a ~/ocp-install/aws-timeline.txt
VPC_ID=$(aws ec2 describe-vpcs --region "$AWS_REGION" \
  --filters "Name=tag:kubernetes.io/cluster/$INFRA_ID,Values=owned" --query 'Vpcs[0].VpcId' --output text)
echo "running instances: $(aws ec2 describe-instances --region "$AWS_REGION" \
  --filters "Name=tag:kubernetes.io/cluster/$INFRA_ID,Values=owned" Name=instance-state-name,Values=running \
  --query 'length(Reservations[].Instances[])' --output text)"
echo "NAT gateways:      $(aws ec2 describe-nat-gateways --region "$AWS_REGION" \
  --filter "Name=vpc-id,Values=$VPC_ID" Name=state,Values=available --query 'length(NatGateways)' --output text)"
echo "Elastic IPs:       $(aws ec2 describe-addresses --region "$AWS_REGION" \
  --filters "Name=tag:kubernetes.io/cluster/$INFRA_ID,Values=owned" --query 'length(Addresses)' --output text)"
echo "public IPv4 (ENI): $(aws ec2 describe-network-interfaces --region "$AWS_REGION" \
  --filters "Name=vpc-id,Values=$VPC_ID" --query 'length(NetworkInterfaces[?Association.PublicIp])' --output text)"
echo "EBS volumes:       $(aws ec2 describe-volumes --region "$AWS_REGION" \
  --filters "Name=tag:kubernetes.io/cluster/$INFRA_ID,Values=owned" --query 'length(Volumes)' --output text)"
aws elbv2 describe-load-balancers --region "$AWS_REGION" \
  --query "LoadBalancers[?VpcId=='$VPC_ID'].[Type,Scheme]" --output text
aws elb describe-load-balancers --region "$AWS_REGION" \
  --query "LoadBalancerDescriptions[?VPCId=='$VPC_ID'].[LoadBalancerName,Scheme]" --output text | awk '{print "classic", $2}'
```

**Açıklama:**

- `INFRA_ID`: Bu kurulumun AWS'deki kimliği (cluster adı + rastgele ek). Installer her kaynağa `kubernetes.io/cluster/<infraID>: owned` etiketini ekler; `destroy cluster` ve yetim taraması bu etikete dayanır. Zaman çizelgesine de yazılır.
- `VPC_ID`: Installer'ın oluşturduğu VPC; NAT, ağ arabirimi ve yük dengeleyici sorguları VPC'ye göre süzülür.
- `running instances`: Bootstrap silindikten sonra `oc get nodes` sayısıyla aynı olmalı.
- `NAT gateways`, `Elastic IPs`: Varsayılan dosyada AZ sayısı kadar (3 AZ'li bölgede 3). Küçük dosyada beklenen 1 (installer kaynak kodundan, `pkg/asset/manifests/aws/zones.go`; burada gözlemle teyit edin ve `field-notes.md` C-03'e yazın).
- `public IPv4 (ENI)`: VPC'deki public IPv4 taşıyan ağ arabirimleri (NAT EIP'leri, internete açık yük dengeleyicilerin adresleri). AWS bütün public IPv4 adreslerini ücretlendirir; bu sayı maliyet çalışma sayfasının 6. satırıdır.
- `EBS volumes`: Makine başına kök disk (ve varsa PVC'ler).
- `elbv2` / `elb`: VPC'deki yük dengeleyiciler. Beklenen: 2 `network` (biri `internal`, biri `internet-facing`; API için) ve 1 `classic` (`*.apps` router'ı için).

**Örnek çıktı (doğrulanmadı):**

```text
infraID: ocp-ab1cd
running instances: 6
NAT gateways:      3
Elastic IPs:       3
public IPv4 (ENI): 9
EBS volumes:       6
network	internal
network	internet-facing
classic internet-facing
```

Değerleri `~/ocp-install/worksheets/cost-worksheet.md` dosyasındaki "Adet" sütunlarıyla karşılaştırın ve farkları not edin. Bu sayım, aynı gün LAB-17-08 sonunda "hepsi sıfır" olarak tekrarlanacak.

> **Not:** Route 53 kayıtları ve private zone bölgesel değil küreseldir; yukarıdaki sorgular onları saymaz. Public zone'daki yeni kayıtları görmek için: `aws route53 list-resource-record-sets --hosted-zone-id "$ZONE_ID" --query 'ResourceRecordSets[].[Name,Type]' --output text` (`ZONE_ID` için LAB-17-03 Adım 5).

### Adım 8 — Maskeli kanıt

Kanıtı önce repo dışında, maskeli olarak hazırlayın:

```bash
source ~/ocp-install/aws-session.env
export KUBECONFIG="$INSTALL_DIR/auth/kubeconfig"
mkdir -p ~/ocp-install/evidence && chmod 700 ~/ocp-install/evidence
MASK_DOMAIN="${BASE_DOMAIN//./\\.}"
{
  echo "# LAB-17-06 evidence (masked) - $(date -u +%Y-%m-%d)"
  openshift-install version | head -n 1
  grep -E 'Waiting up to|API .* up|Destroying the bootstrap|All cluster operators|Install complete|Time elapsed' \
    "$INSTALL_DIR/.openshift_install.log" | grep -v -i 'password'
  oc get clusterversion
  oc get nodes
  oc get clusteroperators
  cat ~/ocp-install/aws-timeline.txt
} 2>&1 | sed -E -e "s/$MASK_DOMAIN/aws.example.com/g" -e 's/[0-9]{12}/************/g' \
  > ~/ocp-install/evidence/lab-17-06.txt
grep -ciE 'password|kubeadmin-|AKIA|BEGIN .*PRIVATE' ~/ocp-install/evidence/lab-17-06.txt
grep -cE '[A-Za-z0-9]{5}(-[A-Za-z0-9]{5}){3}' ~/ocp-install/evidence/lab-17-06.txt
```

**Açıklama:**

- `MASK_DOMAIN="${BASE_DOMAIN//./\\.}"`: Alan adındaki noktaları `sed` için kaçırır (`.` her karakterle eşleşmesin diye).
- `{ … } 2>&1 | sed …`: Parantez içindeki bütün komutların çıktısını tek akışta toplar; `sed` gerçek alan adını `aws.example.com` ile, 12 haneli sayıları (hesap kimliği) yıldızla değiştirir.
- `grep -v -i 'password'`: Log satırlarından parola içerenleri çıkarır.
- `grep -ciE …`: Kanıt dosyasında `password` kelimesi, `kubeadmin-password` dosya adı, erişim anahtarı (`AKIA…`) veya özel anahtar izi olup olmadığını sayar. Beklenen: `0`.
- Son `grep -cE '[A-Za-z0-9]{5}(-[A-Za-z0-9]{5}){3}'`: `kubeadmin` parolasının **biçimini** (tireyle ayrılmış dört adet beş karakterlik grup, `xxxxx-xxxxx-xxxxx-xxxxx`) arar. Parola "password" kelimesi olmadan başka bir satıra karışmışsa ilk kontrol onu yakalamaz, bu kontrol yakalar. Beklenen: `0`. Sıfırdan farklıysa eşleşen satırı ekrana basmadan dosyayı bir düzenleyicide açıp inceleyin.

Dosyayı gözle de okuyun. Ancak temiz olduğundan emin olduktan sonra repo içindeki `evidence/LAB-17-06/` dizinine kopyalanır; repoya gönderim (commit) kursun güvenli gönderim adımıyla yapılır ve bu labın parçası değildir.

### Başarısız kurulum yolu

Installer bir aşamada hata verirse (`level=error` / `level=fatal`, çıkış kodu sıfırdan farklı):

1. **Panik yapmayın, `create cluster`'ı yeniden çalıştırmayın.** Aynı dizinde ikinci kez çalıştırılamaz.
2. Installer kaynağına göre bootstrap aşamasında başarısız olan bir kurulum, bootstrap loglarını **kendiliğinden** toplamayı ve çözümlemeyi dener; çıktıdaki `Bootstrap gather logs captured here "…"` satırına bakın.
3. Toplanmadıysa ve bootstrap makinesi hâlâ çalışıyorsa elle toplayın (ENV-10 J.1):

```bash
source ~/ocp-install/aws-session.env
eval "$(ssh-agent -s)" && ssh-add ~/.ssh/ocp-aws
openshift-install gather bootstrap --dir "$INSTALL_DIR"
ls -la "$INSTALL_DIR"/log-bundle-*.tar.gz
```

**Açıklama:**

- `gather bootstrap --dir …`: IPI'da installer bootstrap ve control plane adreslerini kurulum dizininden kendisi bulur; `--bootstrap` / `--master` seçenekleri gerekmez (adres bulunamazsa elle verilir). SSH için installer'ın kendi ürettiği bootstrap anahtarını da ekler (installer kaynağı `cmd/openshift-install/gather.go`); kendi anahtarınızın agent'ta olması control plane loglarına erişimi kolaylaştırır (`--key` ile dosya da verilebilir).
- Çıktı `log-bundle-<zaman>.tar.gz`; gizli bilgi içerebilir, repoya girmez. Teşhis yöntemi LAB-17-09'dadır.
- `publish: External` kurulumda bootstrap public subnet'te public IP ile çalışır (installer kaynağı); iş istasyonundan SSH ile gerçekten ulaşılabildiği (güvenlik grubu kuralları) **doğrulanmalı**; bağlantı hatası alırsanız sonucu `field-notes.md`'ye yazın.

4. Kaynak kurulum dizinindeki `.openshift_install.log` ve `.clusterapi_output/` dosyalarını teşhis için saklayın (repo dışında).
5. **Aynı gün LAB-17-08 ile imha edin.** Kurulum başarısız oldu diye kaynaklar silinmiş değildir.

## Sonuç Doğrulaması

- [ ] `aws-timeline.txt` içinde `start`, `installer-exit … rc=0`, `installed` ve `infraID` satırları var.
- [ ] `oc whoami` → `system:admin`; `oc get clusterversion` → `AVAILABLE=True`, sürüm `OCP_VERSION`.
- [ ] Bütün node'lar `Ready`; bütün Operator'lar `AVAILABLE=True`, `DEGRADED=False`.
- [ ] AWS'deki çalışan makine sayısı node sayısıyla aynı; bootstrap makinesi yok.
- [ ] NAT, EIP, public IPv4, EBS ve yük dengeleyici sayıları not edildi ve maliyet çalışma sayfasıyla karşılaştırıldı.
- [ ] Maskeli kanıt dosyasında sır izi yok (`0`).
- [ ] LAB-17-08 için zaman ayrıldı; takvim hatırlatması duruyor.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Kurulumun başında kota hatası (`VcpuLimitExceeded`, `AddressLimitExceeded` gibi AWS hata kodları veya installer'ın kota uyarısı) | vCPU veya EIP kotası yetmiyor | LAB-17-04; yarım kalan kaynakları LAB-17-08 ile silin, sonra küçük dosya veya artış talebi |
| Public hosted zone bulunamadı | Zone adı `baseDomain` ile birebir aynı değil, zone private, başka hesapta veya yanlış profil | LAB-17-03 Adım 3 ve 5; `aws sts get-caller-identity` |
| İzin hatası (`UnauthorizedOperation`, `AccessDenied`) ve eksik izin listesi | Kurulum kimliğinde `AdministratorAccess` yok, yanlış profil veya kurum SCP'si | LAB-17-02 Adım 9; belge eksik izinle başlayan kurulumun eksik izinleri listeleyerek erken duracağını söyler |
| `ExpiredToken` | Geçici (MFA/SSO) oturum anahtarı kullanıldı | Uzun ömürlü anahtarlı `ocp-installer` profili |
| `Waiting up to 20m0s … for the Kubernetes API` zaman aşımı | `api` DNS kaydı çözülmüyor (delegasyon), yük dengeleyici veya bootstrap sorunu | `dig +short api.<cluster>.<domain> @1.1.1.1`; `gather bootstrap`; LAB-17-09 |
| Bootstrap 45 dakikada bitmiyor | Image çekme (pull secret), ağ, etcd | Otomatik toplanan log paketi; LAB-17-09 |
| `cluster to initialize` zaman aşımı, bazı Operator'lar `DEGRADED` | Worker'lar açılamadı (kota, AZ'de tip yok) veya Ingress yük dengeleyicisi oluşmadı | `oc get machines -n openshift-machine-api`; `oc get co`; çoğu zaman `wait-for install-complete` ile beklemek yeter |
| `create cluster` ikinci kez çalıştırıldı ve hata verdi | Dizin zaten kullanılmış | `wait-for` komutlarını kullanın; gerekirse imha edip boş dizinle baştan başlayın |
| SSH oturumu koptu | `tmux` kullanılmadı | Kurulum AWS'de sürüyor olabilir: yeniden bağlanın, `wait-for` |
| `crc-host` kurulum ortasında durdu | 8 saatlik süre sınırı veya 23:00 zamanlaması | VM'i başlatın, `tmux` yeniden, `wait-for`; kurulum dizini yerindeyse devam edilebilir |

## Temizlik

> **Uyarı — Bu labın temizliği LAB-17-08'dir ve aynı gün zorunludur:** Cluster açık kaldığı her saat ücretlenir. LAB-17-07 (kurulum sonrası tur) yapılacaksa hemen ardından, yapılmayacaksa doğrudan LAB-17-08'e geçin. "Yarın devam ederim" diye açık bırakmayın.

LAB-17-08'e geçmeden önce **silmeyin**: `$INSTALL_DIR` (içindeki `metadata.json` dahil), aynı sürümdeki `openshift-install`, `~/ocp-install/aws-timeline.txt`. LAB-17-08'in ilk adımı `metadata.json`'ı ayrı bir dizine kopyalamaktır.

**Acil durum (zamanınız bitti ve LAB-17-08'i şimdi tam yapamıyorsunuz):** En azından imha komutunu çalıştırın; yetim taramasını en kısa sürede LAB-17-08 Adım 1 ve sonrasıyla tamamlayın:

```bash
source ~/ocp-install/aws-session.env
mkdir -p ~/ocp-install/aws-scan && chmod 700 ~/ocp-install/aws-scan
cp "$INSTALL_DIR/metadata.json" ~/ocp-install/aws-scan/metadata.json
openshift-install destroy cluster --dir "$INSTALL_DIR" --log-level=info
```

**Açıklama:**

- `mkdir -p … && chmod 700 …`, `cp … metadata.json`: Başarılı bir `destroy cluster` `metadata.json`'ı da siler; yetim taraması için önce kopyalanır. Kopya, LAB-17-08 ve ENV-10 Faz I ile **aynı yere** (`~/ocp-install/aws-scan/metadata.json`) gider; böylece tarama betiği (`aws-orphan-scan.sh`) dosyayı varsayılan yolunda bulur ve LAB-17-08 Adım 1'i tekrar yapmanız gerekmez.
- `destroy cluster --dir …`: `metadata.json`'daki `infraID` etiketli bütün kaynakları siler. Komut "Uninstallation complete!" ile biter. Hata verirse aynı sürüm installer ve aynı dizinle yeniden çalıştırın (kurulum dizinindeki `metadata.json` silinmişse önce kopyayı geri koyun); ardından LAB-17-08'deki yetim taramasını yapın. İkinci pencerede `"$REPO_DIR/scripts/m17/install-watch.sh" --dir "$INSTALL_DIR" --phases --until-done` imha mesajlarını da izler.

> **Uyarı — Geri alınamaz:** `destroy cluster` cluster'ı ve içindeki bütün verileri siler. Kanıtınızı (Adım 8) önce alın.

## Challenge

1. **Zaman çizelgesi:** `aws-timeline.txt` ve `.openshift_install.log` dosyasından her aşamanın (Adım 5 tablosundaki 3, 5, 6, 7, 8, 9) başlangıç saatini çıkarın ve süreleri hesaplayın. En uzun aşama hangisi? Belgedeki örnek `36m22s` ile karşılaştırın. Sonucu `field-notes.md`'ye yazın.
2. **Kaynak ↔ etiket:** `aws resourcegroupstaggingapi get-resources` komutunu `kubernetes.io/cluster/<infraID>=owned` etiket süzgeciyle çalıştırın ve dönen ARN'leri hizmet ve kaynak türüne göre sayın (`ec2:instance`, `ec2:natgateway`, `elasticloadbalancing:loadbalancer` …). Adım 7'deki sayımla uyuşuyor mu? Uyuşmayan kalemlerin nedenini (küresel hizmetler, etiketlenmeyen kaynaklar) açıklayın.

**İpucu:** ARN biçimi `arn:aws:<hizmet>:<bölge>:<hesap>:<tür>/<kimlik>`'tir; `awk -F:` ile üçüncü ve altıncı alanları ayırabilirsiniz. Çıktıdaki hesap kimliğini kanıta koymayın.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Önce onay:** Bu labı sınıfta başlatmadan önce onay kaydını (tutar, en uzun süre, imhayı kim yapacak) sınıfa gösterin. Onay yoksa lab **yapılmaz**; kayıtlı kanıt (`evidence/LAB-17-06/`) üzerinden anlatılır. Kanıt henüz yoksa ders notu 5.8 ve `architecture.md` D6 ile anlatın.
- **Ders öncesi hazırlık:** Ön kontrol bir gün önce `0 failed` vermeli; zone ve delegasyon hazır; araçlar indirilmiş ve doğrulanmış; `tmux` kurulu; `crc-host`'un otomatik durdurma saati ders saatiyle çakışmıyor. Kota artışı gerekiyorsa günler önce istenmiş olmalı.
- **Ekran paylaşımı:** Adım 4 `--skip-password-print` kullandığı için `create cluster` parolayı basmaz; ama kurulum `wait-for install-complete` ile bitirilirse parola terminale yazılır (bu komutta bayrak yok). "Install complete!" yaklaşırken yine de paylaşımı durdurun veya yalnızca `install-watch.sh --phases` penceresini (Adım 5) paylaşın; kurulumdan sonra `tmux clear-history`.
- **Bekleme süresini kullanın:** 3. aşama mesajı gelince 5.8'i, bootstrap beklerken 5.9'u (kimlik bilgisi kipleri; CCO'nun mint kipinde bileşen kimlikleri ürettiği), 7. aşamada 5.10'u (Machine API; worker'ları installer değil cluster açar) anlatın. Her aşama mesajında AWS sorgusunu (Adım 5) yeniden çalıştırıp makinelerin doğuşunu gösterin.
- **Sınıfa sorular:** "Bootstrap neden var ve neden silinir?" "Worker'ları kim açtı: installer mı, cluster mı?" "Kurulum şu an başarısız olsa, AWS'de ne kalır?" "Adım 7'deki kalemlerden hangileri makineler dursa da ücretlenir?"
- **Sık öğrenci hataları:** `create cluster`'ı ikinci kez çalıştırmak; kurulum dizinini silmek veya `install-config.yaml`'ı sonradan düzenlemeye çalışmak; `KUBECONFIG`'i başka terminalde ayarlamayı unutmak; kanıta parola veya alan adı koymak.
- **Ders sonrası:** LAB-17-08 bitmeden ders kapanmaz. İmhadan sonra `aws-timeline.txt` ile gerçek açık kalma süresini hesaplayın ve `field-notes.md`'ye yazın; kurulum süresini ilk kez ölçmüş olacaksınız.
- Ayrıntılı zaman planı ve demo senaryosu: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `BLOCKED` (onaylı AWS bütçesi yok); belge düzeyi `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (çalıştırılmadı) |
| Ürün sürümleri | Hedef: OpenShift 5.0.3 (Kubernetes 1.36.6) / 4.22.24 (Kubernetes 1.35.10) |
| Kanıt | — (`evidence/LAB-17-06/` henüz yok) |
| Statik kontrol | Aşama mesajları ve zaman aşımları installer kaynağından (`cmd/openshift-install/create.go`, `cmd/openshift-install/command/waitfor.go`, `release-5.0` ve `release-4.22`); bootstrap hatasında otomatik log toplama ve `gather bootstrap` davranışı installer kaynağından (`create.go`, `gather.go`); yerel control plane `pkg/clusterapi/localcontrolplane.go`; `--skip-password-print` bayrağının yalnızca `create cluster`'da olduğu ve bitiş iletisi (`Credentials omitted, …`) `create.go` ve `command/waitfor.go` (`logComplete`); bootstrap makine adı ve yerleşimi `pkg/asset/machines/aws/awsmachines.go`, `pkg/asset/machines/clusterapi.go`; kurulum komutu ve örnek çıktı `openshift-docs` `modules/installation-launching-installer.adoc` (2026-12-08) |
| Açık engeller | Bütçe ve AWS hesabı yok. Doğrulanmalı: kurulum süresi; makine `Name` etiketi örüntüleri; küçük dosyada NAT/EIP sayısı (kaynak koddan 1); public IPv4 sayısı; bootstrap'a SSH erişimi; `--skip-password-print` ile log dosyasında parola satırı olmadığı; `install-watch.sh` çıktısının gerçek logda beklenen satırları süzmesi; ön kontrol betiğinin tam `PASS` sayısı; yük dengeleyici sorgularının VPC süzgeciyle beklenen sonucu vermesi |

## Kaynaklar

- OpenShift (`openshift-docs`, `enterprise-5.0` ve `enterprise-4.22`): `installing/installing_aws/ipi/installing-aws-default.adoc`, `modules/installation-launching-installer.adoc`, `modules/installation-aws-iam-user.adoc`, `modules/installation-aws-limits.adoc`, `modules/installation-bootstrap-gather.adoc`, `modules/cli-logging-in-kubeadmin.adoc` — <https://github.com/openshift/openshift-docs/tree/enterprise-5.0> — 2026-12-08
- Installer kaynağı (`release-5.0`, `release-4.22`): `cmd/openshift-install/create.go`, `cmd/openshift-install/gather.go`, `cmd/openshift-install/command/waitfor.go`, `pkg/clusterapi/localcontrolplane.go`, `pkg/infrastructure/aws/clusterapi/aws.go` — <https://github.com/openshift/installer> — 2026-12-08
- Kursun ortam rehberi: [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../../environments/ENV-10-aws-bare-metal/aws-ipi.md) Faz D, E, F, G, J
- Kurulum akışı diyagramı: [`architecture.md` D6](../architecture.md#3-d6--ipi-kurulum-akışı); kaynak envanteri: [`architecture.md` T4](../architecture.md#7-t4--kaynak-envanteri-kim-oluşturur-ne-ücretlenir)
- AWS public IPv4 ücretlendirmesi: <https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/elastic-ip-addresses-eip.html>, <https://aws.amazon.com/vpc/pricing/>
- Ön kontrol betiği: [`scripts/m17/aws-preflight.sh`](../../../scripts/m17/aws-preflight.sh)
