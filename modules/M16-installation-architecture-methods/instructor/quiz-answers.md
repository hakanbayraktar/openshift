# M16 — Quiz Cevap Anahtarı

Bu belge `quiz.md` sorularının doğru cevaplarını, çeldiricilerin neden yanlış olduğunu, beklenen gerekçe ve komutları, puanlama anahtarını ve ilgili ders notu/lab adımlarını içerir. **Öğrencilere dağıtılmaz.**

## Hedef kapsama özeti

| Hedef | Sorular | Adet |
|---|---|---|
| H1 — Yöntemler, topolojiler, bağlantısız kurulum ve altyapı sorumluluğu | A1, A2, B1, B2, B5, D1, E1, E3 | 8 |
| H2 — Kurulum yapı taşları ve bootstrap → CVO sırası | A3, A4, B1, C1, D1, E2, E4 | 7 |
| H3 — `api`, `api-int`, `*.apps` uç noktaları ve yük dengeleyici | A5, A6, B3, C3, D1, D2, E2 | 7 |
| H4 — OpenShift Local kurulumu, yapılandırma, 4.22 ↔ 5.0 geçişi | A7, A8, B4, C2, D2, E5 | 6 |
| H5 — OpenShift Local iç yapısı (bundle, VM, DNS, tek node) ve sınırları | A9, A10, B2, B3, C3, C4, D2, E5 | 8 |
| H6 — Müşteri senaryosu için yöntem seçimi ve ADR gerekçelendirme | A11, A12, B5, E1, E3, E4 | 6 |

Her öğrenme hedefi Bölüm A içinde en az **2 kez**, sınav genelinde en az **6 kez** ölçülür. Toplam **28 soru**: Bölüm A 12, Bölüm B 5, Bölüm C 4, Bölüm D 2, Bölüm E 5. (Bir soru birden fazla hedefi ölçebilir.)

**Puanlama önerisi (toplam 100 puan):**
- **Bölüm A (Çoktan Seçmeli):** 12 × 2 = **24 puan**
- **Bölüm B (Doğru / Yanlış, gerekçesiyle):** 5 × 4 = **20 puan** (Doğru/Yanlış 1 puan + doğru gerekçe 3 puan; gerekçesiz doğru yanıta en fazla 1 puan verin)
- **Bölüm C (Komut Yazma):** 4 × 6 = **24 puan** (C1–C4 her biri 6 puan; alt komutlar arasında eşit dağıtılır)
- **Bölüm D (Sorun Giderme / Mimari Senaryosu):** 2 × 16 = **32 puan** (her alt soru a–d 4 puan)
- **Bölüm E (Mülakat Soruları):** Puanlanmaz (**0 puan**); sözlü değerlendirme ve teknik görüşme hazırlığında model cevap kontrol listesi olarak kullanılır.
- **Toplam:** 24 + 20 + 24 + 32 = **100 puan**. **Geçme notu önerisi:** 70.

> **Not — Doğrulama ve bakım:** Sürüm, kaynak ve komut bilgileri 2026-12-08 tarihli OpenShift 4.22.24 / 5.0.3 ve OpenShift Local 2.64.0 / 2.65.0 belgeleri ile kaynak koduna dayanır (`DOCUMENTED` durumu). Bölüm D'deki çıktılar temsilî/kurgusaldır. Sınavı uygulamadan önce `versions.yaml` ve `instructor/field-notes.md` içindeki güncel gözlemleri kontrol edin.

---

## Bölüm A — Çoktan Seçmeli

**A1. Doğru: b)** UPI'de altyapıyı (sunucular, ağ, DNS, yük dengeleyici) siz sağlarsınız ve RHCOS'u diske siz yazarsınız (`coreos-installer`). Agent-based ve Assisted yöntemlerinde sunucu/altyapı sizindir, RHCOS'u ISO'dan açılan ajan yazar.
- Çeldiriciler: a) Bare metal IPI'de bile sunucuları, ağı ve yük dengeleme altyapısını siz hazırlarsınız; installer yalnızca BMC üzerinden OS kurulumunu yürütür. c) Agent-based Installer'ın desteklediği platformlar `baremetal`, `vsphere`, `nutanix`, `external` ve `none`'dır; AWS'de kullanılmaz. d) Assisted Installer sunucu/ağ oluşturmaz; sizin sağladığınız host'ları discovery ISO ile keşfeder ve kurar.
- Hedef: H1 · README 5.3, 5.4 · LAB-16-01, ortak belge T1.

**A2. Doğru: a)** Yalnızca 2 fiziksel sunucuda yüksek erişilebilirlik sağlayan topoloji Two Node OpenShift with Fencing (TNF) olup BMC fencing gerektirir; Two Node + Arbiter ise 2 control plane + 1 küçük arbiter olmak üzere toplam 3 makine kullanır. İkisi de 4.22 ve 5.0'da genel kullanıma açıktır (GA).
- Çeldiriciler: b) SNO tek makine ve tek etcd üyesidir; yüksek erişilebilirlik sağlamaz. c) UPI'de 1 compute (worker) desteklenmez; 0 (compact) veya en az 2 compute gerekir. d) Compact cluster 3 control plane + 0 worker'dan oluşur ve iş yükleri control plane node'larında çalışır.
- Hedef: H1 · README 5.5, 7 · `architecture.md` bölüm 5, 8 · ortak belge T2.

**A3. Doğru: c)** Kurulum programı `install-config.yaml` → manifest'ler → Ignition dosyaları zincirini çalıştırır; `install-config.yaml` işlem sırasında tüketilir (yedek alınmalıdır). Ignition sertifikaları 24 saat geçerlidir; 16–22 saat arasındaki ilk yenilemeyle çakışmaması için 12 saat içinde kullanılması önerilir.
- Çeldiriciler: a) `create manifests` çalıştırılınca `install-config.yaml` tüketilir (silinir). b) Her `openshift-install` ikilisi tek bir release image digest'ine sabitlidir. d) Ignition dosyaları sertifika ve sır taşır, asla Git reposuna girmez.
- Hedef: H2 · README 5.1, 5.2 · `architecture.md` bölüm 2 · LAB-16-02 Adım 4.

**A4. Doğru: b)** Klasik on adımlı akış: bootstrap geçici tek üyeli etcd ve geçici control plane başlatır → control plane makineleri kaynakları bootstrap'tan alıp kalıcı control plane'i alır → CVO etcd Operator'ını kurar ve etcd'yi control plane node'larına ölçekler → geçici control plane devreder ve bootstrap kapatılır → compute node'ları ve kalan Operator'lar kurulur.
- Çeldiriciler: a) Sıra terstir; bootstrap en başta çalışır, worker'lar kalıcı control plane'den sonra kurulur. c) Kalıcı control plane'in ilk kurulumunu bootstrap sağlar; bootstrap en sonda değil en başta çalışır. d) Bootstrap geçici bir iskeledir, işi bitince kapatılır; güncellemeleri CVO yönetir.
- Hedef: H2 · README 5.2 · `architecture.md` D1-b · ortak belge D1.

**A5. Doğru: c)** `api-int.<cluster>.<alan>` yalnızca cluster içi iletişim (node'lar, kubelet, Ignition isteği) içindir. `22623` portundaki machine config server node sertifikalarını ve yapılandırmasını sunar; bu yüzden hiçbir zaman cluster dışına açılmaz.
- Çeldiriciler: a) Ingress router portları 443 ve 80'dir; 22623 machine config server'dır. b) Tam tersidir: dış istemciler `api` adresini, iç node'lar `api-int` adresini kullanır. d) `api-int` 4.22 ve 5.0'da aynı şekilde zorunludur.
- Hedef: H3 · README 5.6 · `architecture.md` D2 ve bölüm 7.

**A6. Doğru: a)** API yük dengeleyicisi Katman 4 (TCP, durumsuz) çalışır ve `/readyz` sağlık kontrolünü yoklar; compact cluster'da router Pod'ları control plane node'larında çalıştığı için Ingress yük dengeleyicisi control plane node'larına yönlendirir; PTR kayıtları node'ların host adlarını öğrenmesi ve CSR'ların doğru adla oluşması için gereklidir.
- Çeldiriciler: b) etcd için DNS SRV kaydı OpenShift 4.4'ten beri gerekmez. c) Tekil `apiVIP` / `ingressVIP` alanları 4.21'den beri kullanımdan kaldırılmıştır; çoğul `apiVIPs` / `ingressVIPs` kullanılır. d) Bootstrap makinesi kurulum tamamlanınca yük dengeleyici havuzundan çıkarılır ve kapatılır.
- Hedef: H3 · README 5.6 · `architecture.md` bölüm 7.

**A7. Doğru: b)** OpenShift Local'da yerinde sürüm yükseltme yoktur. Geçiş sırası: `crc stop` → `crc delete -f` → `crc` sembolik bağını diğer sürüme çevir → `crc setup` → `crc start`. `crc delete -f` instance'ı siler ancak bundle önbelleğini ve `crc config` ayarlarını korur.
- Çeldiriciler: a) OpenShift Local'da `oc adm upgrade` ile yükseltme yolu yoktur. c) Mevcut instance silinmeden sembolik bağ değiştirilirse ikili/daemon/bundle sürüm uyuşmazlığı oluşur (LAB-16-06 Senaryo 4). d) `crc delete --clear-cache` hem instance'ı hem bütün bundle önbelleğini siler.
- Hedef: H4 · README 5.11, 5.12 · LAB-16-03 Adım 7, LAB-16-06 Senaryo 4.

**A8. Doğru: c)** `openshift` preset'inin resmî asgarisi 4 vCPU, 10,5 GB (10752 MiB) bellek ve 35 GB disktir. Asgarinin altındaki bir değer (`memory 8192`, `cpus 2`) `crc config set` tarafından reddedilir; geçerli `cpus`/`memory` değişiklikleri çalışan bir instance'ta `crc stop` + `crc start` sonrasında etkinleşir.
- Çeldiriciler: a) 10752 MiB altındaki değer reddedilir (`requires memory in MiB >= 10752`). b) Kaynak değişiklikleri canlı uygulanmaz, yeniden başlatma gerekir. d) `enable-cluster-monitoring` bir kez açıldıktan sonra kapatılamaz.
- Hedef: H4 · README 5.9 · LAB-16-03 Adım 3, LAB-16-06 Senaryo 1a.

**A9. Doğru: a)** Varsayılan `user` (user-mode) ağ kipinde API (`6443`) ve VM SSH (`2222`) yalnızca `127.0.0.1`'de, HTTP (`80`) ve HTTPS (`443`) host'un bütün arayüzlerinde (`*` / `0.0.0.0`) dinlenir (dışarıdan bulut güvenlik duvarıyla korunur). Adlar `/etc/hosts`'a yazılır; `getent hosts` `/etc/hosts`'u okuduğu için `127.0.0.1` döner, `dig` doğrudan DNS sunucusuna sorduğu için boş döner.
- Çeldiriciler: b) Gerçek bir DNS sunucusu yoktur; `dig`'in boş dönmesi beklenen davranıştır. c) `/etc/hosts` joker (`*`) kayıt desteklemez; `crc daemon` yeni Route adlarını tek tek satır olarak ekler. d) `6443` yalnızca `127.0.0.1`'de dinlenir; uzak erişim SSH SOCKS tüneliyle yapılır.
- Hedef: H5 · README 5.10, 9 · `architecture.md` D4 · LAB-16-04 Adım 4.

**A10. Doğru: b)** OpenShift Local önceden kurulmuş bir bundle disk görüntüsüdür (`crc-bundle-info.json` içinde `openshiftInstallerVersion` vardır). `platformStatus.type=None`, tek üyeli etcd (0 kayıp toleransı), CVO'da 8 girdilik `spec.overrides` ve `baselineCapabilitySet: None` bulunur. `~/.crc/machines/crc/` altında dört sır dosyası vardır: `kubeconfig`, `kubeadmin-password`, `developer-password`, `id_ed25519`.
- Çeldiriciler: a) Platform türü `None`'dır ve Machine API ile node eklenemez (`No resources found`). c) `crc start` sıfırdan bootstrap/Ignition çalıştırmaz; önceden kurulmuş disk görüntüsünden VM açar. d) Dört dosyanın tamamı sır taşır; hiçbiri açılmaz, paylaşılmaz veya repoya konmaz.
- Hedef: H5 · README 5.8, 5.13, 9 · LAB-16-04 Adım 1–2, LAB-16-05 Adım 3–5.

**A11. Doğru: b)** İnternete hiç çıkamayan 5 fiziksel sunuculu ortamda en uygun seçenek: **Agent-based Installer** (bağlantısız ortamlar için tasarlanmıştır, tekrarlanabilir dosya tabanlıdır), **3 control plane + 2 worker** (5 sunucuyla etcd quorum'lu HA) ve **`oc-mirror` v2** ile hazırlanmış iç mirror registry (`install-config.yaml` içinde `additionalTrustBundle` ve `imageDigestSources`).
- Çeldiriciler: a) Assisted Installer SaaS internete bağlıdır ve bağlantısız ortamda kullanılamaz; SNO HA sağlamaz. c) AWS IPI veri merkezinde kullanılamaz ve `oc adm release mirror` 4.21'den beri kullanımdan kaldırılmıştır. d) OpenShift Local üretim için desteklenmez ve HA sağlamaz.
- Hedef: H6 · README 5.4, 5.5, 5.7 · LAB-16-01 Senaryo 2.

**A12. Doğru: a)** Mağaza başına tek sunucu zorunlu kısıttır; uygun topoloji **SNO**'dur. HA olmaması ADR'nin "Sonuçlar" bölümünde kabul edilen risk ve telafi planıyla (yedek donanım, hızlı yeniden kurulum) belgelenir. Karar matrisinde zorunlu kısıtlar yüksek ağırlık veya eleme ölçütü olur.
- Çeldiriciler: b) İç içe sanallaştırma desteklenmez ve tek fiziksel sunucu üzerinde 3 VM açmak donanım tek hata noktasını ortadan kaldırmaz. c) Gerekçesiz puan geçersizdir; ADR'ye kurulum adımları veya doğrulanmamış fiyatlar yazılmaz. d) Zorunlu kısıtı yok sayan karar uygulanamaz.
- Hedef: H6 · README 5.4, 5.5 · LAB-16-01 Senaryo 3, Adım 3–4.

---

## Bölüm B — Doğru / Yanlış (Gerekçesiyle)

**B1. Yanlış.**
- **Beklenen gerekçe:** 4.22.24 release payload'ında hem RHCOS 9 (`rhel-coreos`) hem RHCOS 10 (`rhel-coreos-10`) bulunur; `release.txt`'deki `machine-os` satırı yanıltıcıdır. 4.22 kurulum programının varsayılan akışı sabit `rhel-9` (RHCOS 9.8), 5.0'ın varsayılanı ise `rhel-10` (RHCOS 10.2)'dur; bu fark `openshift-install coreos print-stream-json` ile kanıtlanır.
- Hedef: H2, H1 · README 5.7 (`release.txt` tuzağı) · LAB-16-02 Adım 5–6.

**B2. Yanlış.**
- **Beklenen gerekçe:** Two Node + Arbiter topolojisi 2 control plane + 1 küçük arbiter olmak üzere toplam **3 makine** gerektirir. Yalnızca 2 fiziksel sunucuda yüksek erişilebilirlik sağlayan topoloji **Two Node OpenShift with Fencing (TNF)** olup BMC fencing gerektirir (ikisi de 4.22 ve 5.0'da GA'dır).
- Hedef: H1, H5 · README 5.5 · `architecture.md` bölüm 5 · ortak belge T2.

**B3. Yanlış.**
- **Beklenen gerekçe:** Varsayılan user-mode ağ kipinde yalnızca API (`6443`) ve VM SSH (`2222`) portları `127.0.0.1` üzerinde dinlenir. HTTP (`80`) ve HTTPS (`443`) portları host'un **bütün arayüzlerinde** (`*` / `0.0.0.0`) dinlenir; bulut VM'inde 80/443'ü internetten koruyan şey bulut güvenlik duvarıdır.
- Hedef: H3, H5 · README 5.10, 9 · `architecture.md` D4 · LAB-16-04 Adım 4.

**B4. Yanlış.**
- **Beklenen gerekçe:** `crc cleanup` **yıkıcıdır**: `crc setup`'ın host'ta yaptığı değişiklikleri geri alırken mevcut instance'ı, CRC VM'ini, `~/.crc/machines/` dizinini, libvirt depolama havuzunu, `/etc/hosts` kayıtlarını ve `crc` kullanıcı birimlerini de siler. Aksine `crc config` ayarları ve bundle önbelleği korunur.
- Hedef: H4 · README 5.12 (Uyarı — Yıkıcı komutlar) · LAB-16-06 Temiz kaldırma.

**B5. Doğru.**
- **Beklenen gerekçe:** Bağlantısız ortamda image'lar `oc-mirror` v2 ile iç ağdaki mirror registry'ye kopyalanır ve `install-config.yaml`'da `additionalTrustBundle` ile güncel `imageDigestSources` (kullanımdan kaldırılan `imageContentSources` yerine) tanımlanır. Hybrid Cloud Console'daki Assisted Installer SaaS internete bağlı olduğu için bağlantısız ortamda kullanılamaz (yalnızca bir yönetim cluster'ı üzerinde kurum içi Assisted Service mümkündür).
- Hedef: H6, H1 · README 5.4, 5.7 · LAB-16-01 Senaryo 2.

---

## Bölüm C — Komut Yazma

Her soru 6 puandır. Doğru sözdizimi ve modülde öğretilen seçenekler aranır; eşdeğer uzun/kısa biçimler (ör. `oc get co` ↔ `oc get clusteroperators`) tam puan alır.

**C1.** (6 puan: her alt komut 1,5 puan)

```bash
sha256sum --ignore-missing -c sha256sum.txt
./openshift-install version
./openshift-install coreos print-stream-json
./openshift-install explain installconfig.platform
```

- **Notlar:** (a) `--ignore-missing` indirilmeyen arşivler için hata vermemesi açısından önemlidir. (b) Bulunduğunuz dizindeki ikiliyi çağırmak için `./` gerekir. (c) `coreos print-stream-json` internete çıkmadan gömülü akış meta verisini basar. (d) `explain` yalnızca `installconfig` kaynağını destekler.
- Hedef: H2 · LAB-16-02 Adım 2, 4, 6, 7.

**C2.** (6 puan: a 2 puan, b 1,5 puan, c 2,5 puan)

```bash
crc config set cpus 6
crc config set memory 24576
crc config set disk-size 80
crc setup --check-only
crc stop
crc delete -f
ln -sfn ~/.local/bin/crc-2.64.0 ~/.local/bin/crc
```

- **Notlar:** (c) `crc delete -f` yerine etkileşimli `crc delete` yazan öğrenciye de 0,5 puan kırarak veya uyarıyla kabul edebilirsiniz (soru "onay sormadan" dediği için `-f` aranır). `ln -sfn` mevcut sembolik bağı güvenle günceller.
- Hedef: H4 · LAB-16-03 Adım 3, 4, 7.

**C3.** (6 puan: a 1,5 puan, b 1,5 puan, c 1,5 puan, d 1,5 puan)

```bash
virsh -c qemu:///system dominfo crc
getent hosts api.crc.testing
dig +short api.crc.testing
ss -tlnp | grep -E ':(6443|443|80|2222)\b'
curl -sk https://api.crc.testing:6443/readyz
```

- **Notlar:** (a) `-c qemu:///system` unutulursa oturum libvirt'ine bağlanır ve `crc` görünmez. (b) `dig api.crc.testing` (`+short` olmadan) da kabul edilir. (c) `ss -tlnp` üzerinde port filtresinde `\b` veya eşdeğer regex kabul edilir. (d) `-k` kendinden imzalı sertifika için gerekir (`-s` isteğe bağlı kabul edilir).
- Hedef: H3, H5 · LAB-16-04 Adım 3, 4.

**C4.** (6 puan: her alt madde 1,5 puan)

```bash
oc debug node/"$NODE" -- chroot /host ls -l /etc/kubernetes/manifests
oc rsh -n openshift-etcd -c etcdctl "$ETCD_POD" etcdctl member list -w table
oc get infrastructure cluster -o jsonpath='{.status.platformStatus.type}{"\n"}'
oc get clusterversion
oc get clusteroperators
```

- **Notlar:** (a) `chroot /host` ile node'un kök dosya sistemine geçilir; salt okunurdur. (b) `-c etcdctl` container seçimi sertifika ortam değişkenlerinin hazır olması için önemlidir. (c) `{"\n"}` yazılmasa da puan kırılmaz. (d) `oc get co` tam eşdeğerdir ve kabul edilir.
- Hedef: H5 · LAB-16-05 Adım 2, 3, 4, 5.

---

## Bölüm D — Sorun Giderme ve Mimari Senaryoları

Her senaryo 16 puandır (her alt soru a–d 4 puan).

**D1.** (H2, H3, H1 — 24 saat Ignition/CSR ve bağlantısız UPI kurulumu)
- **a) 24 saat / 12 saat kuralı (4 puan):** Ignition dosyalarındaki sertifikalar üretildikten **24 saat** sonra dolar; ayrıca ilk sertifika yenilemesi 16–22 saat sonra çalıştığı için kurulumla çakışmaması adına dosyaların **12 saat içinde** kullanılması önerilir. 30 saat geçmiş dosyalarla kuruluma devam edilemez. **Çözüm:** Yedeklenmiş `install-config.yaml` dosyasını yeni/temiz bir kurulum dizinine kopyalayıp `openshift-install create manifests` ve `openshift-install create ignition-configs` adımlarıyla Ignition dosyalarını yeniden üretmek ve yeni dosyalarla kurulumu başlatmak.
  - İlgili yer: README 5.2 (24 saat kuralı), 7 · `architecture.md` bölüm 2–3.
- **b) Bağlantısız mirror aracı ve `install-config.yaml` alanları (4 puan):** Image'lar **`oc-mirror` (v2)** ile iç mirror registry'ye kopyalanır (eski `oc adm release mirror` 4.21'den beri kullanımdan kaldırılmıştır). `install-config.yaml` içinde iki güncel alan zorunludur: mirror registry CA sertifikası için **`additionalTrustBundle`** ve image yönlendirmesi için **`imageDigestSources`** (kullanımdan kaldırılan `imageContentSources` yerine).
  - İlgili yer: README 5.7, 7.
- **c) API açıkken Web Console'un açılmaması (4 puan):** Web Console ve OAuth sunucusu birer OpenShift `Route`'udur. API (`6443`) çalışırken Console açılmıyorsa ilk şüpheli **`*.apps.<cluster>.<alan>` joker DNS kaydı** ve **Ingress yük dengeleyicisi (`443` ve `80` port havuzları)** ile bu havuzun hedeflediği router çalışan node'lardır (compact cluster'da control plane, HA'da worker node'lar).
  - İlgili yer: README 5.6 · `architecture.md` D2 (Not kutusu).
- **d) UPI bootstrap sonrası ve worker CSR onayı (4 puan):** Bootstrap tamamlandıktan sonra (`wait-for bootstrap-complete`) bootstrap makinesi **API yük dengeleyici havuzundan (`6443` ve `22623`) çıkarılmalı ve kapatılmalıdır**. Worker node'ların cluster'a katılması için ise UPI'de CSR'lar otomatik onaylanmaz; yöneticinin bekleyen **client ve serving CSR'larını** `oc adm certificate approve` ile elle onaylaması gerekir (ayrıca PTR kayıtlarının doğru olması CSR adları için kritiktir).
  - İlgili yer: README 5.2, 5.6 · `architecture.md` D1-c · ortak belge T1.

**D2.** (H4, H5, H3 — OpenShift Local erişim, port/hosts, saat/sertifika ve sırlar)
- **a) `dig` ↔ `getent` yanılgısı (4 puan):** OpenShift Local host üzerinde bir DNS sunucusu kurmaz; adlar `/etc/hosts` dosyasına yazılır. `dig` doğrudan DNS sunucusuna sorar ve `/etc/hosts`'u okumaz; bu yüzden `dig +short api.crc.testing` boş dönmesi **beklenen normal davranıştır**, arıza değildir. Ad çözümü **`getent hosts api.crc.testing`** ve `grep crc.testing /etc/hosts` ile kontrol edilmelidir (`127.0.0.1` dönmelidir).
  - İlgili yer: README 5.10, 11 · LAB-16-04 Adım 4 · LAB-16-06 Sık Karşılaşılan Hatalar.
- **b) Kök neden katmanı ve eksiksiz geri alma (4 puan):** Sorun **2. katmandadır (`crc` ve kullanıcı servisleri — `crc-daemon.service`, `crc-http.socket`, `crc-vsock.socket`)**; örneğin SSH oturumu kapanıp `linger` kapalı olduğu için veya servis durduğu için `crc daemon` çalışmıyordur. `crc status` bilgiyi daemon'dan aldığı için yanıltıcı biçimde `crc setup` önerir; körlemesine `crc setup` veya `crc delete` çalıştırılmamalıdır. Yalnızca birimleri yeniden başlatmak (`systemctl --user start crc-http.socket crc-vsock.socket crc-daemon.service`) tek başına yetmez, çünkü **port yönlendirmeleri (6443, 443, 80, 2222) yalnızca `crc start` sırasında VM açılırken kurulur**. Eksiksiz geri alma: birimleri başlatmak (ve gerekirse `sudo loginctl enable-linger "$USER"`), ardından **`crc stop` + `crc start`** (veya `scripts/m16/restore-crc.sh --apply --restart-vm`) çalıştırmaktır.
  - İlgili yer: README 5.10, 5.12, 5.14, 11 · LAB-16-06 Senaryo 3 ve Ek A Kart 3.
- **c) Saat kayması kanıtı ve çözümü (4 puan):** Sorun süresi dolmuş sertifika değil, **host saatinin geride olmasıdır (saat kayması)**. Kanıt: hata satırındaki **`current time 2026-05-02T08:14:03Z is before 2026-11-13T09:40:12Z`** (`before` = sistem saati sertifikanın geçerlilik başlangıcından önce) ve `timedatectl` çıktısındaki `System clock synchronized: no`, `NTP service: inactive` satırları. **Çözüm:** `chronyd` servisini etkinleştirip başlatmak (`sudo systemctl enable --now chronyd`) ve `timedatectl` / `chronyc tracking` ile saatin eşitlendiğini doğrulamak; ardından `crc start` çalıştırmak. **Gerçek kurulum karşılığı:** Bare metal/bağlantısız kurulumda bütün node'ların aynı zamana sahip olması için güvenilir bir **NTP sunucusu** şarttır (M18); saat kayması TLS el sıkışmasını, Ignition sertifikalarını ve etcd kararlılığını bozar.
  - İlgili yer: README 5.14, 11 · LAB-16-06 Senaryo 5.
- **d) `~/.crc/machines/crc/` altındaki dört sır dosyası (4 puan; her dosya 1 puan):**
  1. `kubeconfig` (`system:admin` istemci sertifikalı kubeconfig)
  2. `kubeadmin-password` (`kubeadmin` parolası)
  3. `developer-password` (`developer` parolası)
  4. `id_ed25519` (CRC VM'inin SSH özel anahtarı)
  (Ek olarak `~/.kube/config` ve pull secret da paylaşılmaz; aday bunları eklerse olumlu not verilir.)
  - İlgili yer: README 9 (Güvenlik) · LAB-16-04 Adım 1.

---

## Bölüm E — Mülakat Soruları (Model Cevap Kontrol Listesi)

Puanlanmaz; sözlü değerlendirmede aşağıdaki iyi cevap noktaları ve kırmızı bayraklar kullanılır.

**E1. IPI, UPI ve Agent-based Installer (ABI) karşılaştırması (H1, H6)**
- **İyi cevap noktaları:**
  - Temel ayırt edici soru: "Sunucuyu kim oluşturuyor, RHCOS'u diske kim yazıyor?"
  - **IPI:** Bulutta (ör. AWS) installer ağ, DNS, yük dengeleyici, sunucular, RHCOS, bootstrap ve CSR onayını yapar; Machine API ile worker ölçekler. **Bare metal IPI istisnası:** Fiziksel sunucuları, ağı ve yük dengeleme altyapısını hâlâ sizin ekibiniz hazırlar; installer yalnızca **BMC** üzerinden işletim sistemini kurar ve yerleşik VIP'leri yönetir.
  - **UPI:** Bütün altyapı (sunucular, ağ, DNS + PTR, harici yük dengeleyici, HTTP sunucusu, bootstrap VM) sizindir; RHCOS'u `coreos-installer` ile siz yazarsınız; bootstrap'ı yük dengeleyiciden çıkarıp kapatmak ve kurulum sırasındaki CSR'ları `oc adm certificate approve` ile onaylamak sizin işinizdir. En yüksek özelleştirme ama en yüksek işletim yükü.
  - **Agent-based Installer (ABI):** Altyapıyı (sunucular, ağ, DNS, isteğe bağlı LB) siz sağlarsınız; `install-config.yaml` + `agent-config.yaml` ile `openshift-install agent create image` ISO üretir. Host'lar ISO'dan açılır, RHCOS'u ajan yazar, ayrı bootstrap VM'i yoktur (**rendezvous host** bootstrap olur), kurulum CSR'larını `assisted-installer-controller` otomatik onaylar. **Bağlantısız (disconnected)** ortamlar için tasarlanmıştır.
- **Kırmızı bayraklar:** "Bare metal IPI her şeyi otomatik kurar, ağa/DNS'e dokunmayız" demek; "Agent-based AWS'de de kullanılır" demek.
- İlgili yer: README 5.3, 5.4, 14 · `architecture.md` D1-c · ortak belge T1.

**E2. Bootstrap yaşam döngüsü, `api` / `api-int` ve 22623 portu (H2, H3)**
- **İyi cevap noktaları:**
  - "Tavuk-yumurta" problemini çözen geçici iskeledir: tek üyeli geçici etcd ve geçici Kubernetes control plane çalıştırır; control plane makinelerine `22623` portundaki **machine config server** üzerinden Ignition içeriğini sunar.
  - Kalıcı control plane ayağa kalkıp CVO etcd Operator'ını kurarak etcd'yi 3 node'a ölçeklediğinde ve bileşenler aktarıldığında bootstrap'ın işi biter: kaynak israfını ve gereksiz saldırı yüzeyini önlemek için yük dengeleyiciden çıkarılıp kapatılır.
  - `api.<cluster>.<alan>` (`6443`) dış/iç API istemcileri içindir. `api-int.<cluster>.<alan>` (`6443` ve `22623`) **yalnızca cluster içi** node trafiği içindir; `22623` node sertifikaları ve yapılandırması dağıttığı için dışarıya asla açılmaz.
  - **Agent-based Installer'da** ayrı bootstrap makinesi yoktur: control plane host'larından biri (**rendezvous host**) Assisted Service'i ve bootstrap rolünü üstlenir, en son yeniden başlayıp kalıcı control plane'e katılır. **SNO'da** tek node kendi üzerinde bootstrap yapar (`bootstrap-in-place`).
- **Kırmızı bayraklar:** Bootstrap'ın kurulumdan sonra da çalışmaya devam ettiğini söylemek; 22623'ü dışarıya açılacak bir port sanmak.
- İlgili yer: README 5.2, 5.6, 14 · `architecture.md` D1-b, D2.

**E3. Topoloji seçimi: SNO, Compact, İki Node + Arbiter, TNF, HA (3+N) (H1, H6)**
- **İyi cevap noktaları:**
  - **etcd quorum formülü:** `⌊n/2⌋ + 1`. 1 üye → 0 kayıp; **2 üye → çoğunluk 2 olduğu için 0 kayıp** (bir node düşerse çoğunluk kaybolur, 2 düz üye 1 üyeden daha dayanıklı değildir, aksine arıza olasılığını artırır); 3 üye → çoğunluk 2, **1 kayıp tolere eder**.
  - **SNO (1 makine):** Control plane + worker tek node, etcd ×1, HA yok; uç şube, fabrika, lab. Kesinti riski yedek parça ve hızlı yeniden kurulumla yönetilir.
  - **Two Node OpenShift with Fencing (TNF — 2 makine):** Yalnızca 2 fiziksel sunucu + **BMC fencing** ile sağlıksız node güvenle kapatılarak split-brain önlenir ve HA sağlanır (4.22 ve 5.0'da GA; `baremetal`, `external`, `none`).
  - **Two Node + Arbiter (3 makine):** 2 güçlü control plane + iş yükü çalıştırmayan 1 küçük arbiter node (etcd çoğunluğunu sağlar; 4.22 ve 5.0'da GA).
  - **Compact (3 makine):** 3 control plane, 0 worker; iş yükleri ve Ingress router control plane node'larında çalışır; HA var; küçük üretim / sanallaştırma kümesi.
  - **HA (3+N — en az 5 makine):** 3 control plane + en az 2 worker; control plane ile uygulama iş yükleri ayrılır; genel üretim standardı.
- **Kırmızı bayraklar:** Two Node + Arbiter'ı 2 makine sanmak; 2 düz etcd üyesinin 1 kayıp tolere ettiğini söylemek; SNO'nun HA sağladığını iddia etmek.
- İlgili yer: README 3.1, 5.5 · `architecture.md` bölüm 5 · LAB-16-05 Adım 3 ve Challenge 1 · ortak belge T2.

**E4. Birinci gün (day-1) ve ikinci gün (day-2) kararları (H2, H6)**
- **İyi cevap noktaları:**
  - **Birinci gün (day-1):** Kurulum anında `install-config.yaml` ile sabitlenen, sonradan değiştirilmesi imkânsız veya yeniden kurulum gerektirecek kadar zor kararlar:
    1. **Cluster adı ve temel alan adı (`metadata.name`, `baseDomain`):** Tüm API/Ingress sertifikaları ve DNS adları bunlardan türer; sonradan değiştirilemez.
    2. **Ağ aralıkları (`machineNetwork`, `clusterNetwork`, `serviceNetwork`, `hostPrefix`, `networkType`):** Kurum ağıyla çakışmamalıdır; kurulumdan sonra değiştirmek imkânsız veya aşırı yıkıcıdır.
    3. **Platform türü (`platform: aws | baremetal | none | ...`):** Installer'ın altyapı API'leriyle bütünleşme ve Machine API yeteneğini belirler.
    4. **Topoloji ve varsayılan RHCOS akışı (`controlPlane.replicas`, `osImageStream`):** Özellikle SNO ↔ HA veya 5.0'da `rhel-9` ↔ `rhel-10` karışık çalışması desteklenmez. (Bağlantısız kurulumda `additionalTrustBundle` ve `imageDigestSources` da başlangıçta tanımlanır.)
  - **İkinci gün (day-2):** Kurulum sonrası yapılan işletim ve genişletme işleri (ör. en az üçü): kimlik sağlayıcısı (OAuth/IdP) yapılandırma ve `kubeadmin` kaldırma, worker node ekleme/ölçekleme, `MachineConfig` ile node yapılandırması, depolama/Operator kurulumu, sürüm yükseltme, etcd yedekleme ve izleme/uyarı yapılandırması.
- **Kırmızı bayraklar:** `baseDomain` veya `serviceNetwork` CIDR'ının kurulum sonrası kolayca değiştirilebileceğini söylemek.
- İlgili yer: README 4, 5.1, 12, 13.

**E5. OpenShift Local (CRC) ve gerçek SNO farkları (H4, H5)**
- **İyi cevap noktaları (en az beş somut fark):**
  1. **Kurulum mekanizması:** SNO `openshift-install` (Agent-based/Assisted) ile donanımınıza sıfırdan kurulur (`bootstrap-in-place`). OpenShift Local bir kurulum değildir; Red Hat'in önceden kurup paketlediği bir **bundle disk görüntüsüdür** (`crc-bundle-info.json`).
  2. **Yükseltme:** SNO `oc adm upgrade` ile destekli biçimde yükseltilir. OpenShift Local'da yükseltme yolu yoktur (yeni sürüm = `crc delete` ve yeniden oluşturma).
  3. **DNS ve ağ:** SNO kendi alan adınızı ve gerçek DNS kullanır. OpenShift Local sabit `api.crc.testing` / `apps-crc.testing` adlarını host'un `/etc/hosts` dosyasına yazar; user-mode ağda `6443`/`2222` `127.0.0.1`'de, `80`/`443` host'un tüm arayüzlerinde (`*`) dinlenir; joker DNS yoktur.
  4. **CVO, yetenekler ve izleme:** SNO'da izleme açıktır ve CVO override yoktur. OpenShift Local'da `baselineCapabilitySet: None` ve 4 bileşen (8 girdi: `monitoring`, `cloud-credential`, `cluster-autoscaler`, `cloud-controller-manager`) CVO `spec.overrides` ile yönetilmez; izleme varsayılan kapalıdır ve açılırsa kapatılamaz.
  5. **Node ekleme:** SNO'ya 4.11+'tan itibaren day-2 worker eklenebilir. OpenShift Local'da `platformStatus.type=None` ve tek VM yapısı nedeniyle node eklenemez.
  6. **Destek ve sertifika yaşam döngüsü:** SNO üretimde abonelikle desteklenen bir topolojidir; OpenShift Local yalnızca yerel geliştirme, deneme ve test içindir, üretimde ve iç içe sanallaştırmada desteklenmez; bundle sertifikaları 1 yıl sonra dolar.
- **Kırmızı bayraklar:** "İkisi de tek node olduğu için OpenShift Local üretimde küçük şubelerde kullanılabilir" demek; OpenShift Local'ın `oc adm upgrade` ile yükseltilebileceğini söylemek.
- İlgili yer: README 5.8, 5.10, 5.12, 5.13, 7, 14 · `architecture.md` T3 · LAB-16-05 Adım 7.
