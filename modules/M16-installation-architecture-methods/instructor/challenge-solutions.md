# M16 — Model Yanıtlar ve Challenge Çözümleri

Bu dosya; README 12. bölümdeki gerçek hayat senaryosunun, 14. bölümdeki mülakat sorularının, LAB-16-01..06 senaryo ve challenge'larının model yanıtlarını içerir. Yalnızca eğitmen içindir; öğrencilere dağıtılmaz.

> **Not:** Karar çalışmalarında (LAB-16-01, mini proje) tek bir "doğru yanıt" yoktur. Aşağıdakiler **model** yanıtlardır; öğrencinin gerekçesi kısıtlarla tutarlıysa ve eleme ölçütlerini doğru uyguluyorsa farklı bir karar da tam puan alır (`rubric.md`). Komut çıktısına dayanan yanıtlarda değerler örnektir; sahibinin gerçek çalıştırması (`field-notes.md`, `evidence/`) gelince güncellenir. "doğrulanmalı" işaretli maddeler henüz doğrulanmamıştır.

## İçindekiler

1. README 12 — Marmara Gıda model yanıtı
2. README 14 — Mülakat soruları
3. LAB-16-01 — Senaryolar ve challenge
4. LAB-16-02 — Challenge
5. LAB-16-03 — Challenge
6. LAB-16-04 — Challenge
7. LAB-16-05 — Kanıt tablosu ve challenge
8. LAB-16-06 — Teşhis notları ve ek challenge

---

## 1. README 12 — Marmara Gıda

**Merkez veri merkezi (6 sunucu, BMC, internet yok / vekil var, DNS değişiklik talebiyle):**

- **Yöntem:** Agent-based Installer. Gerekçe: dosya tabanlı ve tekrarlanabilir; Assisted Installer'ın SaaS bağlantısına ihtiyaç duymaz; bağlantısız kurulumu destekler; BMC ile ISO takılabilir. Vekil üzerinden bağlantılı bir kurulum da mümkündür (`install-config.yaml` `proxy` alanı); ancak vekilin izin listesi her sürümde değişebilir. Bir mirror registry (M18'de `oc-mirror`) ile tamamen bağlantısız kurmak uzun vadede daha öngörülebilirdir. İki yol da kabul edilir; öğrenci seçtiği yolun ek bileşenlerini (vekil: izin listesi ve `proxy` yapılandırması; bağlantısız: mirror registry, `imageDigestSources`, ek güven paketi) yazmalıdır.
- **Reddedilenler:** Assisted Installer (SaaS bağlantısı; vekille mümkün olabilir ama güvenlik ekibi onayı gerekir — doğrulanmalı). Bare metal IPI (provisioning ağı, BMC kimlik bilgilerinin installer'a verilmesi; ekip deneyimi az). UPI (destekli ama elle iş çok; denetçinin "tekrarlanabilir" talebi için Agent-based'in tek dosya seti daha uygun).
- **Topoloji:** 3 control plane + 3 worker. Compact (3) da savunulabilir; 6 sunucu varken iş yükünü control plane'den ayırmak daha iyidir. 3+3'te Ingress yük dengeleyici yalnızca worker'lara yönlendirir.
- **DNS talebi (ağ ekibine tek değişiklik talebi):**
  - `api.<cluster>.<domain>` ve `api-int.<cluster>.<domain>`: VIP veya LB adresi.
  - `*.apps.<cluster>.<domain>`: Ingress VIP veya LB adresi.
  - Altı node için A + PTR.
  - (Bağlantısız seçildiyse) mirror registry adı.
- **Yük dengeleyici:** İki yol var.
  - `platform: baremetal` ile iki VIP (`apiVIPs`, `ingressVIPs`): harici LB gerekmez; VIP'ler makine ağında boş, DHCP dışı adreslerdir.
  - Kurumun mevcut LB'si (`UserManaged`): 6443 ve 22623 havuzu control plane (kurulum süresince bootstrap/rendezvous dahil), 443/80 havuzu worker'lar, sağlık kontrolü `/readyz`.
- **Riskler:** DNS talebinin uzun sürmesi (kurulumdan haftalar önce açın); NTP (bütün node'lar aynı saat kaynağına); 24 saat kuralı (Ignition/ISO'yu kurulum günü üretin).

**Fabrikalar (tek sunucu, BT personeli yok, 3 fabrika):**

- **Topoloji:** SNO (en az 4 vCPU / 16 GB / 120 GB).
- **Yöntem:** Agent-based Installer; her fabrika için aynı kalıptan üretilmiş ISO. Merkez bağlantılıysa Assisted Installer da olur.
- **HA yokluğunun riski:** Sunucu kaybı = hizmet kaybı; yükseltme sırasında kesinti.
- **Riski azaltma:** Yedek sunucu veya parça; belgelenmiş "yeniden kurulum + uygulamayı Git'ten dağıtma" prosedürü; etcd yedeği (M35); uygulamanın yerel önbellekle bir süre çalışabilmesi.
- **İleri ve isteğe bağlı:** Yalnızca iki sunucu barındırılabiliyorsa topoloji **iki node + fencing (TNF)**'dir (BMC üzerinden fencing gerekir; 4.22 ve 5.0'da `baremetal`, `external` ve `none` platformlarında GA). Yanına küçük bir üçüncü sunucu eklenebiliyorsa **iki node + arbiter** (toplam üç makine; 4.22 ve 5.0'da GA) seçilebilir.

**Geliştiriciler:** OpenShift Local, her geliştiricinin kendi makinesinde, yalnızca geliştirme için. Sınırları:

- Tek node, HA yok, yükseltilemez.
- Bazı bileşenler yönetim dışı.
- En az 4 vCPU / 10,5 GB bellek ister.
- OpenShift sürümü `crc` sürümüne bağlıdır; üretim sürümüyle aynı tutmak için doğru `crc` sürümü seçilmelidir.

Alternatif: merkez cluster'da geliştirici başına bir namespace (quota ile).

**Birinci gün kararları:**

- Cluster adı ve `baseDomain`: bütün adlar ve sertifikalar bunlardan türer.
- `clusterNetwork`, `serviceNetwork` ve `machineNetwork`: kurum ağıyla çakışmamalı; sonradan değiştirmek çok zordur.
- Topoloji: control plane sayısı.
- Platform türü.
- Ağ eklentisi ayarları.
- FIPS gerekiyorsa FIPS: yalnızca kurulumda açılır.
- Bağlantısız ise mirror yapısı.

---

## 2. README 14 — Mülakat soruları

1. **IPI ↔ UPI:** IPI'de altyapıyı (makine, ağ, LB, DNS) kurulum programı oluşturur. UPI'de siz hazırlarsınız; program yalnızca Ignition üretir. Bare metal IPI'de bile sizde kalanlar: sunucuların kablolanması, BMC erişimi ve kimlik bilgileri, makine ağı, DNS kayıtları (`api`, `*.apps`), VIP adresleri, NTP, (varsa) provisioning ağı ve DHCP.
2. **Bootstrap:** Geçici control plane'i (tek üyeli etcd, geçici API) çalıştırır; control plane makinelerine Ignition sunar (22623). Kalıcı control plane hazır olunca devreder. Kaldırılır, çünkü kaynak tüketir ve LB havuzunda kalırsa trafik bozulur. Agent-based'de ayrı bootstrap makinesi yoktur: rendezvous host bootstrap'ı geçici olarak üstlenir, sonra kendisi control plane üyesi olur. SNO'da bootstrap-in-place.
3. **`api` ↔ `api-int`:** `api` dış istemciler içindir (kullanıcılar, `oc`); `api-int` cluster içi bileşenler içindir. Ayrı olmaları farklı ağ yolları ve farklı LB'ler kullanmaya izin verir; `api-int` dışarıdan çözülmemelidir. 22623 Machine Config Server'dır: node'lara Ignition yapılandırmasını sunar. İçinde sertifika ve gizli yapılandırma bulunduğu için yalnızca iç ağa açılır.
4. **Dünkü Ignition:** Ignition'daki sertifikalar 24 saat geçerlidir; belge 12 saat içinde kullanmayı söyler. Dün üretildiyse yeniden üretin. `install-config.yaml` tüketildiği için yedekten yeni bir kurulum dizini hazırlayın. Ek kural: kurulumdan sonraki ilk 24 saatte cluster kapatılmaz (sertifika döndürme).
5. **İnternetsiz veri merkezi:** Agent-based Installer (veya UPI). Ek bileşenler:
   - Mirror registry ve `oc-mirror`.
   - `install-config.yaml` içinde `imageDigestSources` ve `additionalTrustBundle`.
   - Taşınabilir ortamla içeri alınan release image ve Operator katalogları.
   - Yerel DNS ve NTP.
   - Kurulum sonrası software catalog'un (eski adı OperatorHub; `OperatorHub` CR'ı) mirror kataloglarına yöneltilmesi.

   Assisted Installer SaaS bu senaryoda elenir.
6. **Compact ↔ 3+N Ingress:** Compact'ta node'lar hem control plane hem worker'dır; Ingress LB üç node'a da yönlendirir. 3+N'de router Pod'ları worker'larda çalışır; LB worker'lara (veya ayrılmış infra node'larına) yönlendirir.
7. **OpenShift Local üretimde neden kullanılmaz:**
   - Tek node: HA yok; etcd tek üyeli.
   - Yükseltilemez: yeni sürüm = silip yeniden oluşturma.
   - Bazı bileşenler yönetim dışı (`ClusterVersion` override), izleme varsayılan kapalı.
   - Bundle sertifikaları yaklaşık bir yılda dolar.
   - Üretim için destek kapsamında değildir.
   - Gerçek DNS yok; `/etc/hosts` ile çalışır.

   Bunlardan herhangi üçü yeterlidir.
8. **4.22 ↔ 5.0 kurulum farkı:** Kurulum mimarisi ve yöntemleri aynıdır. En önemli fark varsayılan node işletim sistemidir: 4.22'de RHCOS RHEL 9.8 tabanlı (`rhel-9` akışı), 5.0'da RHEL 10.2 tabanlı (`rhel-10`). `install-config.yaml`'daki `osImageStream` alanıyla seçilir. Etkisi: donanım ve sürücü uyumluluğu, MachineConfig'ler, node üzerindeki araçlar. Tuzak: 4.22.24'ün `release.txt`'inde `machine-os 10.2` satırı görünür ama varsayılan akış rhel-9'dur. Ek: Kubernetes sürümü 1.35 ↔ 1.36.

---

## 3. LAB-16-01 — Senaryolar ve challenge

### Senaryo 1 — Kursun bare metal prova ortamı

| Seçenek | Değerlendirme |
|---|---|
| `ENV-08` fiziksel | Sunucu yok, ne zaman geleceği belirsiz → şimdilik elenir (eleme: "elde olmayan donanım") |
| `ENV-07 (tek host)` | Tek büyük GCP VM, içinde libvirt guest'leri (3+2). Amaca (Agent-based, 3+2, kayıt) uyan tek seçenek. Ücretli kaynak → açık onay. İç içe sanallaştırma **desteklenmiyor / deneysel** olarak etiketlenmeli |
| `ENV-04 (GCP VM)` | Yalnızca SNO → "3+2" amacını karşılamaz; eleme ölçütü |
| `ENV-10 (AWS bare metal)` | AWS hesabı yok; metal instance'lar maliyetli; deneyim GCP'de → düşük puan |

**Model karar:** `ENV-07 (tek host)`. Kabul edilen riskler:

- Desteklenmeyen iç içe sanallaştırma: kurs bunu bilerek kabul eder.
- Maliyet: süreli ve onaylı açma, otomatik durdurma.
- Performans: guest'ler yavaş olabilir.

Yeniden açma koşulu: fiziksel sunucular gelirse `ENV-08`. Bu, kursun kendi ADR'siyle (ADR-0001 / M18 planı) tutarlıdır; ayrıntılar ilgili ADR'de.

### Senaryo 2 — Anadolu Elektronik

- **Eleme:** İnternet hiçbir zaman yok → Assisted Installer (SaaS) elenir. Destekli yapılandırma şart → desteklenmeyen hiçbir şey kabul edilmez.
- **Model karar:** Agent-based Installer + mirror registry (`oc-mirror` ile taranmış ortamda hazırlanıp taşınabilir diskle içeri alınır), `platform: baremetal`.
- **Topoloji:** 3 control plane + 2 worker (5 sunucu). Compact + 2 yedek de savunulabilir.
- **VIP mi kurum LB'si mi:** Ağ ekibi LB'yi yönetiyorsa `UserManaged` LB ve talep listesi (6443/22623/443/80, `/readyz`); ya da VIP'ler için iki adres talebi.
- **Denetçi talebi:** `install-config.yaml` ve `agent-config.yaml` sürüm kontrolünde (sırlar hariç).
- **Gerekçe:**
  - Tekrarlanabilir dosya seti.
  - Bootstrap makinesi gerekmez (rendezvous host).
  - BMC ile ISO takma.
  - Ekip VMware/Linux biliyor; ISO ile açma alışık oldukları bir yöntem.
- **Reddedilen:** Bare metal IPI. Provisioning ağı ve BMC kimlik bilgileri programa verilir; deneyimsiz ekip için hata yüzeyi büyük. Bağlantısız IPI de mümkündür ama daha karmaşıktır. UPI daha çok elle iş gerektirir.
- **Kabul edilen riskler:** Mirror güncelleme süreci (her z-sürümünde taşıma), sertifika güven paketi yönetimi.

### Senaryo 3 — Kuzey Market

- **Topoloji:** Her mağazada SNO (BT personeli yok, tek sunucu).
- **Yöntem:** Merkez web arayüzü istiyor ve internet var → Assisted Installer (her mağaza için discovery ISO). Alternatif: Agent-based, aynı kalıp, otomasyonla.
- **Kesintili internet:**
  - Kurulum sırasında bağlantı gerekir; kurulum penceresini planlayın.
  - Çalışma sırasında SNO bağlantısız çalışabilir; kasalar yerel önbellekle devam eder.
  - Image çekme ve güncellemeler bağlantıya bağlıdır.
- **Çok sayıda cluster:** 30 cluster'ın merkezi yönetimi ileri bir konudur. Kursta ileri modüllerde ele alınır; burada yalnızca "ölçek nedeniyle merkezi yönetim gerekecek" notu beklenir. Ürün adı ve yöntemi doğrulanmalı.
- **Kabul edilen risk:** Mağaza başına HA yok. Prosedür: yedek sunucu + yeniden kurulum.

### Challenge 1 — Duyarlılık analizi (vekil izni)

- **Kararın değişip değişmediği:** Değişmesi gerekmez. "Hiçbir zaman internet yok" kısıtı "onaylı vekil var" olunca Assisted Installer (vekil üzerinden SaaS) ve bağlantılı Agent-based seçenekleri artık elenmez.
- **Ağırlıkların değişimi:** "Bağlantı gereksinimi" ölçütünün eleme niteliği kalkar. "Denetlenebilirlik/tekrarlanabilirlik" ağırlığı aynı kalır.
- **Model yanıt:** Agent-based kalır (denetçi talebi, dosya tabanlılık). Mirror registry zorunlu olmaktan çıkar ama tercih edilebilir.
- **ADR'ye eklenecek yeniden açma koşulu:** "Vekil üzerinden Red Hat adreslerine sürekli çıkış onaylanırsa mirror registry yerine vekil yapılandırması yeniden değerlendirilir."

### Challenge 2 — AWS e-ticaret (IPI / mevcut VPC'ye IPI / ROSA)

- **D0'ın ikinci sorusu, "cluster'ı kim işletecek?":** Ekip küçük → yönetilen hizmet (ROSA) güçlü aday. Control plane işletimi Red Hat/AWS'ye geçer.
- **Mevcut VPC'ye IPI:** Kurumun ağ politikası (mevcut alt ağlar, güvenlik ekibinin VPC'yi yönetmesi) varsa uygundur.
- **Varsayılan IPI:** Programın kendi VPC'sini oluşturduğu en hızlı yoldur; kurum ağıyla bütünleşme sonradan zorlaşır.
- **Model yanıt:** İşletim kapasitesi düşükse ROSA; kurumsal ağ kısıtı varsa mevcut VPC'ye IPI.
- **İşaretlenmesi beklenen:** ROSA'nın destek ve sorumluluk dağılımının ayrıntıları ve 5.0 için ROSA kullanılabilirliği doğrulanmalı. Fiyat karşılaştırması **yazılmaz** (kural); "maliyet modeli farklıdır, finans ekibiyle değerlendirilir" yeterlidir.

---

## 4. LAB-16-02 — Challenge

### Challenge 1 — Bileşen farkı

`release.txt` `Images:` listeleri (2026-12-08 tarihinde aynadan alınıp `comm` ile karşılaştırıldı; 4.22.24'te 191, 5.0.3'te 197 image):

| Yalnızca 5.0.3 | Yalnızca 4.22.24 |
|---|---|
| `agentic-skills`, `cluster-update-console-plugin`, `driver-toolkit-10`, `haproxy-router-haproxy28`, `haproxy-router-haproxy32`, `karpenter-operator`, `kube-vip` | `oc-mirror` |

Model tahminler. Hepsi **doğrulanmalı**; öğrenci de böyle işaretlemelidir:

- `driver-toolkit-10`: RHEL 10 tabanlı node'lar için çekirdek modülü derleme araç seti. RHCOS 10'a geçişle tutarlı.
- `haproxy-router-haproxy28/32`: Ingress router'ın farklı HAProxy sürümleriyle derlenmiş varyantları.
- `kube-vip`: Sanal IP yönetimi; API/Ingress VIP'leri için olası bir mekanizma.
- `karpenter-operator`: Talebe göre node sağlayan otomatik ölçekleyici.
- `cluster-update-console-plugin`: Console'da güncelleme arayüzü eklentisi.
- `agentic-skills`: Adından anlamı çıkarılamaz; belgeye bakılmalı.
- `oc-mirror`'ın 5.0.3 payload'unda olmaması: aracın ayrı dağıtıldığını düşündürür.

İyi bir yanıt, tahmini doğrulayacak kaynağı (sürüm notları) da yazar.

### Challenge 2 — `create manifests` (sahte pull secret)

Beklenen davranış (**doğrulanmalı**):

- `platform: none`, tek node için `install-config.yaml` geçerlidir.
- `create manifests` çoğunlukla çevrimdışı çalışır; pull secret içeriği o aşamada doğrulanmaz.
- Program `manifests/` ve `openshift/` dizinlerini üretir.
- `install-config.yaml` **tüketilir** (silinir); bilgisi `.openshift_install_state.json` ve `manifests/cluster-config.yaml` içine taşınır.
- Üretilen dosya sayısı sürüme göre değişir. Öğrencinin bulduğu sayı kabul edilir, gerçek değer `field-notes.md`'ye işlenir.

Olası hata ve sonuç olarak kabulü:

- Tek control plane'de `compute[0].replicas: 0` ve `platform: none` ile bazı alan doğrulamaları hata verebilir: ör. `machineNetwork` adresi, `sshKey` eksikliği uyarısı.
- Hata metnini kaydetmek de geçerli sonuçtur.

**Kontrol:** Öğrenci dizini `rm -rf` ile silmiş olmalı. `.openshift_install_state.json` özel anahtar içerir.

---

## 5. LAB-16-03 — Challenge

### Challenge 1 — Elle ↔ betik

| Labda elle | Betikteki karşılığı |
|---|---|
| Adım 1 host kontrolü (`nproc`, `free`, `df`, KVM, `libvirt` grubu) | `10-host-prep.sh` (ENV-01 Faz D) ve `20-install-crc.sh` ön kontrolleri |
| Adım 2 `crc version` | `20-install-crc.sh` kurulan sürümü raporlar; etkin sürüm bağı `~/.local/bin/crc` |
| Adım 3 `crc config set` (`consent-telemetry`, `preset`, `cpus`, `memory`, `disk-size`) | `20-install-crc.sh --yes`: etkin sürümse bu ayarları `config.env` değerleriyle yapar |
| Adım 4 `crc setup --check-only` / `crc setup` | `20-install-crc.sh --yes`: `crc setup` çalıştırır |
| Adım 5 pull secret ile `crc start` | `30-start-crc.sh <yol> --yes` |
| Adım 7 sürüm geçişi | `25-switch-crc-version.sh` |

**Betiğin elle yapılmayan denetimi:** `30-start-crc.sh` pull secret dosyasını içeriğini göstermeden denetler. Koşullar:

- Dosya kullanıcıya ait olmalı.
- Mod 600 veya 400 olmalı.
- Geçerli JSON olmalı ve `auths` içermeli.
- Bir git çalışma ağacının içinde olmamalı.

Ek olarak indirme sırasında SHA-256 doğrulaması yapılır. Ayrıntı: ENV-01 E.5 ve F.

### Challenge 2 — Bellek deneyi (20480 MiB)

- `crc status` `RAM Usage` satırının ikinci değeri (toplam) yaklaşık 20 GiB'e düşer.
- Cluster açılmalıdır: asgari 10752 MiB'in üstündedir ve izleme kapalıdır.
- Açılış süresi ve kullanım oranı ölçülmeli.
- Değerlendirme noktası: öğrenci ayarın yalnızca `crc start`'ta etkili olduğunu fark etmeli; `crc stop` gerektiğini söylemeli.
- Gerçek değerler **doğrulanmalı**; sahibin ölçümü `field-notes.md`'ye.
- Sonunda değer 24576'ya geri alınmış olmalı.

### Challenge 3 — Standart belgesi

Beklenen başlıklar ve asgari içerik:

- **Amaç:** Kim için, ne için; "yalnızca geliştirme" uyarısı.
- **Ön koşul:** Host asgarisi (4 vCPU / 10752 MiB / 35 GB) ve kurs değeri; KVM; `libvirt` grubu; RHEL 10 host'un "desteklenmiyor / deneysel" notu.
- **Ayarlar ve gerekçeleri:**
  - `consent-telemetry no`.
  - `preset openshift`.
  - `cpus 6`, `memory 24576`, `disk-size 80`: host'a 2 vCPU ve ~8 GiB bırakmak.
  - İzleme kapalı (açılacaksa 14336 MiB+).
- **Başarı ölçütleri:**
  - `crc status` iki satırda `Running`.
  - `ClusterVersion` `AVAILABLE=True`, `PROGRESSING=False`.
  - `DEGRADED=True` Operator yok.
- **Geçiş prosedürü:** ENV-01 H.5 özetiyle.
- **Sır kuralları:**
  - Pull secret mod 600, git dışında.
  - `crc console --credentials` paylaşılmaz.
  - `~/.crc/machines/crc/` içindeki dört dosya (`kubeconfig`, `kubeadmin-password`, `developer-password`, `id_ed25519`) sırdır.

Rubrik: `rubric.md` 3.

---

## 6. LAB-16-04 — Challenge

1. **Günlükte açılış:** `crc.log` içinde, `crc start` adımlarını izleyen `INFO` satırları beklenir:
   - bundle denetimi;
   - VM'in başlatılması;
   - SSH bekleme;
   - kubelet sertifikası denetimi/yenilemesi;
   - pull secret'ın cluster'a eklenmesi;
   - Operator'ların beklenmesi.

   Satır metinleri **doğrulanmalı**; öğrenci gerçek satırları alıntılar. Değerlendirilen nokta: alıntıda parola, token veya pull secret içeriği olmaması.
2. **İki bundle:** `openshiftInstallerVersion` farklıdır (4.22.14 ↔ 5.0.0). `clusterName` (`crc`) ve `appsDomain` (`apps-crc.testing`) aynı olmalıdır. Kaynak kodundaki sabitlerle tutarlıdır; bundle içinde gerçek değer **doğrulanmalı**.
3. **Kendi Route'unuz:** Beklenen davranış: `crc` `modify-hosts-file` açıkken, `crc daemon` yeni Route adlarını `/etc/hosts`'a ekler (doğrulanmalı).
   - Ekleniyorsa ekleyen `crc daemon` (kullanıcı servisi) veya yardımcı programıdır.
   - Eklenmiyorsa öğrenci bunu gözlem olarak yazar; Route'a `curl --resolve` ile ulaşılabilir.
   - Her iki gözlem de `field-notes.md`'ye işlenir.
   - Temizlik: proje silinmiş olmalı.

---

## 7. LAB-16-05 — Kanıt tablosu ve challenge

### Model kanıt tablosu (değerler beklenen; doğrulanmalı)

| # | Yetenek | OpenShift Local'daki kanıt (model) |
|---|---|---|
| 1 | Yüksek erişilebilirlik | `oc get nodes` → tek node, rolleri `control-plane,master,worker`; etcd `member list` → 1 üye; çoğunluk 1, tolerans 0 |
| 2 | Node ekleme | `oc get machinesets -A` → kaynak yok; `infrastructure` `platformStatus.type=None` |
| 3 | Sürüm yükseltme | `oc adm upgrade` → kanal yok veya güncelleme önerisi yok; resmî yol yeni `crc` sürümü |
| 4 | Yönetilen bileşenler | `ClusterVersion` `spec.overrides` içinde `unmanaged: true` girdiler |
| 5 | Cluster izleme | `monitoring` ClusterOperator'ı yok, `Available=False` veya override'da (`enable-cluster-monitoring` kapalı). Görünüş doğrulanmalı |
| 6 | Gerçek DNS | `dig` boş; `getent` → `127.0.0.1` (`/etc/hosts`) |
| 7 | Uzaktan erişim | API (6443) ve SSH (2222) yalnızca `127.0.0.1`'de, 443 ve 80 host'un bütün arayüzlerinde (`*` / `0.0.0.0`, dışarıdan bulut güvenlik duvarıyla korunur) dinlenir; Mac'ten erişim SSH tüneliyle yapılır |
| 8 | OpenShift Virtualization | `/proc/cpuinfo`'da `vmx`/`svm` yok veya iç içe sanallaştırma; desteklenmez |
| 9 | Üretim desteği | Belge: yalnızca geliştirme ve test |
| 10 | Sertifika yaşam döngüsü | `crc start` günlüğünde kubelet sertifikası denetimi/yenilemesi; bundle bir yılda dolar |

### Challenge 1 — İki node'lu topolojiler

- **Arbiter:** Üçüncü, küçük bir node (asgari 2 vCPU / 8 GB / 50 GB) etcd üyesi olarak oy verir. Üç üye → çoğunluk 2 → bir kayıp tolere edilir.
- **Arbiter neden iş yükü çalıştırmaz:** Görevi yalnızca quorum sağlamaktır. Küçük kaynakla tasarlanır; iş yükü çalıştırsa etcd'nin gecikme gereksinimini bozabilir.
- **Fencing (TNF):** İki üye vardır. Bir node düştüğünde kalan node, diğerinin gerçekten kapandığını BMC üzerinden **zorla kapatarak** (fencing) güvenceye alır. Sonra tek üyeli çalışmaya geçer; böylece iki tarafın da kendini lider sanması (split-brain) engellenir. Mekanizmanın ayrıntısı doğrulanmalı.

### Challenge 2 — En yavaş Operator

- Beklenen: genellikle `authentication`, `console` veya `ingress` gibi Route/OAuth'a bağlı Operator'lar en son `Available` olur. Gerçek sıra doğrulanmalı.
- Bağlantı: README 5.2'deki gibi, bootstrap ve control plane hazır olduktan sonra CVO payload'daki Operator'ları sırayla getirir. OpenShift Local'da bu kurulum zaten yapılmıştır. `crc start` sonrası görülen bekleme, Operator'ların yeniden uzlaşmasıdır (yeniden açılış), kurulum değildir.

### Challenge 3 — 4.22 ↔ 5.0

| Alan | 4.22 (crc 2.64.0) | 5.0 (crc 2.65.0) |
|---|---|---|
| OpenShift | 4.22.14 | 5.0.0 |
| Kubernetes | 1.35.x | 1.36.x |
| `OS-IMAGE` | RHCOS 9.8 tabanlı (beklenen) | RHCOS 10.2 tabanlı (beklenen) |
| ClusterOperator sayısı | Ölçülecek | Ölçülecek |

OpenShift Local bundle sürümleri (4.22.14, 5.0.0), aynadaki son z-sürümlerinden (4.22.24, 5.0.3) farklıdır. Kubernetes ara sürümü ve ClusterOperator sayısı bundle'da ölçülmelidir (doğrulanmalı).

---

## 8. LAB-16-06 — Teşhis notları ve ek challenge

Her senaryo için beklenen teşhis notu özeti. Rubrik: `rubric.md` 4.

### Senaryo 1a — `cpus 2`, `memory 8192`

- **Belirti:** İki ayar da reddedilir. İleti metinleri `crc` v2.65.0 kaynak kodundandır:
  - `Value '8192' for configuration property 'memory' is invalid, reason: requires memory in MiB >= 10752`
  - `cpus` için: `… reason: requires CPUs >= 4`
- **Kök neden:** `openshift` preset'inin asgarileri: 4 vCPU, 10752 MiB, 35 GB disk.
- **Kuralın kaynağı:** `crc` kaynak kodundaki preset asgarileri ve belge.
- **Çözüm:** Kurs değerleri `cpus 6`, `memory 24576`; kişisel makinede en az 4 / 10752.
- **Doğrulama:** `crc config view` değişmedi (`crc config get memory` → `memory : 24576` veya, hiç ayarlanmadıysa, `Configuration property 'memory' is not set. Default value '…' is used`).
- **Önleme:** Standart belgesinde asgari ve önerilen değerler ayrı ayrı yazılır.

### Senaryo 1b — Bellek / OOM (kurgusal)

- **Kök neden:**
  - 32 GiB host'ta CRC VM'ine 30720 MiB verilmiş; host'a ~1–2 GiB kalmış.
  - Çekirdek, bellek yetersizliğinde `crc` sürecini (`crc daemon`) sonlandırmış (OOM killer).
  - Linux'ta user-mode ağ yığını ayrı bir süreç (ör. `gvproxy`) olarak değil, `crc daemon`'ın içinde çalışır. Daemon ölünce VM çalışsa da API'ye ulaşılamaz. Soket birimleri daemon'ı yeniden başlatsa bile port yönlendirmeleri yalnızca `crc start`'ta kurulduğu için OpenShift `Unreachable` kalır.
  - Aynı tabloda OOM kurbanı `qemu-kvm` de olabilirdi; o zaman VM'in kendisi kapanır ve `crc status` `CRC VM: Stopped` gösterirdi. Öğrenci bu ayrımı yazarsa "İyi".
- **Çözüm:**

  ```bash
  crc stop
  crc config set memory 24576
  crc start
  ```

- **Doğrulama:**
  - `crc status` → `Running`.
  - `free -g` → `available` sütununda birkaç GiB.
  - `journalctl -k` → yeni OOM yok.
- **Önleme:** "Host'a en az ~8 GiB ve 2 vCPU bırakın"; bu, kurs gerekçesiyle aynıdır.
- **Gerçek cluster karşılığı:** Node'da bellek baskısı ve kubelet eviction; control plane node'larının asgari 16 GB olması.

### Senaryo 2 — `/etc/hosts` satırları silinmiş

- **Katmanlar:**
  1. Host sağlam.
  2. `crc status` → `Running` (cluster sağlıklı; `crc status` bilgiyi daemon'dan alır, ada ihtiyaç duymaz).
  3. libvirt domain çalışıyor.
  4. `getent hosts api.crc.testing` → **boş**.
  5. `grep crc.testing /etc/hosts` → boş.
- **Hata iletisi neden yanıltıcı:** `169.254.169.254:53` sorgusu, adın DNS'e (GCP meta veri DNS'i) sorulduğunu gösterir. Ad `/etc/hosts`'ta olmadığı için sistem DNS'e düşmüştür.
- **Kök neden:** `crc.testing` satırları silinmiş.
- **Çözüm:** Yedekten geri yükleme (Kart 2 geri alma; betikle `restore-crc.sh --apply`) veya `crc stop` + `crc start`. VM çalışırken yalnızca `crc start` yazmak işe yaramaz: "already running" deyip erken döner ve `/etc/hosts`'a dokunmaz (`crc` v2.65.0 `cmd/crc/cmd/start.go`). Öğrenci bunu denediyse ve neden işe yaramadığını açıklıyorsa ölçüt 4'te "İyi".
- **Doğrulama:** `getent` → `127.0.0.1`; `oc whoami`; `/readyz` → `ok`.
- **Önleme:** `/etc/hosts`'u elle düzenlemeyin; `modify-hosts-file` ayarını değiştirmeyin.
- **Gerçek cluster karşılığı:** Eksik veya yanlış `api` / `api-int` DNS kaydı. Bootstrap'ta node'lar Ignition'ı alamaz; ya da kurulum sonrası istemciler API'yi bulamaz.

### Senaryo 3 — `crc daemon` ve soketler durdurulmuş

- **Belirti:** `oc get nodes` → `connection refused` (127.0.0.1:6443); `crc status` → `crc does not seem to be setup correctly, have you run 'crc setup'?`. Bu ileti bilerek yanıltıcıdır: `crc status` daemon'a ulaşamayınca bunu yazar (`pkg/crc/machine/status.go`).
- **Katmanlar:**
  - Host sağlam; `crc version` doğru.
  - `systemctl --user status crc-daemon.service crc-http.socket crc-vsock.socket` → `inactive`. **Kök neden kanıtı burada.**
  - `virsh -c qemu:///system list` → `crc` domain'i hâlâ `running`.
  - Ad çözümü doğru (`getent` → `127.0.0.1`).
  - `ss -tlnp | grep -E ':(6443|443|80)\b'` → **dinleyen yok**.
- **Kök neden:** User-mode ağda VM'in ağ yığını ve host'taki 6443/443/80 dinleyicileri `crc daemon`'ın içindedir. Servis ve soketleri durdurulmuş.
- **Çözüm:**
  1. Birimleri başlatın: `systemctl --user start crc-http.socket crc-vsock.socket crc-daemon.service`. Artık `crc status` çalışır ama `OpenShift: Unreachable` der ve 6443 hâlâ kapalıdır.
  2. `crc stop` + `crc start`: port yönlendirmeleri yalnızca `crc start` sırasında, VM açılırken kurulur (`cmd/crc/cmd/start.go`).
  3. Betikle tek komut: `restore-crc.sh --apply --restart-vm`.
- **Doğrulama:** `ss` dinleyicileri gösterir (6443 `127.0.0.1`'de, 443/80 `*`'da); `crc status` → `Running`; `oc get nodes`.
- **Kabul edilebilir alternatif:** İletiye uyup `crc setup` çalıştırmak birimleri yeniden kurar ve sorunu çözebilir; ama teşhis notunda kök neden (`inactive` birimler) yoksa ölçüt 3 "Yetersiz".
- **Önleme:** `systemctl --user` birimlerini durdurmayın. Kullanıcı oturumu kapanınca servislerin sürmesi için ENV-01'deki `loginctl enable-linger` ayarı korunur (README 11).
- **Gerçek cluster karşılığı:** LB'nin ölmesi veya havuzun boşalması. Node'lar sağlıklı ama 6443'e ulaşılamaz.

### Senaryo 4 — Yanlış `crc` sürümü

- **Belirti:** `crc status` normal görünebilir; `crc start` → `The executable version (2.64.0) doesn't match the daemon version (2.65.0)` (`pkg/crc/daemonclient/client.go`). `Bundle '…' was requested, but the existing VM is using '…'` iletisi de görülebilir (`cmd/crc/cmd/start.go`). Hangi komutta hangisinin göründüğü ilk provada gözlenecek.
- **Katmanlar (yalnızca okuyan komutlar):**
  - `crc version` → 2.64.0 / 4.22.14; oysa `oc get clusterversion` veya `crc status` → 5.0.0.
  - `ls -l ~/.local/bin/crc` → bağ `crc-2.64.0`'ı gösteriyor.
  - `systemctl --user cat crc-daemon.service` → `ExecStart=…/.crc/bin/crc daemon`; `readlink -f ~/.crc/bin/crc` → hâlâ 2.65.0 (`crc setup`'ın oluşturduğu bağ).
  - `virsh -c qemu:///system dominfo crc` → var olan instance.
  - `ls ~/.crc/cache` → 5.0.0 bundle'ı.
- **Kök neden:** Etkin program, instance'ı oluşturan ve daemon'ı çalıştıran sürümle uyuşmuyor. ENV-01 H.5'teki geçişin `crc delete` adımı atlanmış gibi.
- **Neden `crc status` normal görünür:** Bilgiyi hâlâ 2.65.0 ile çalışan daemon'dan alır.
- **Çözüm:** Bağı doğru sürüme geri çevirin (Kart 4 geri alma; betikle `restore-crc.sh --apply`). Gerçekten geçiş isteniyorsa H.5'in tam sırası: `crc delete -f` → bağ → `crc setup` → `crc start`.
- **Önleme:** Sürüm geçişini yalnızca `25-switch-crc-version.sh` veya H.5 sırasıyla yapın.
- **Gerçek cluster karşılığı:** Yanlış sürümdeki `openshift-install` veya `oc` ile çalışmak. Kurulum programı sürüme özeldir; LAB-16-02.

### Senaryo 5 — Saat geride (kurgusal)

- **Teşhis:** Saat yanlış; sertifika dolmamış.
- **Kanıt:**
  - `current time 2026-05-02… is before 2026-11-13…`: sertifikanın geçerlilik başlangıcı henüz gelmemiş. "before" = saat geride.
  - `timedatectl` → `System clock synchronized: no`, `NTP service: inactive`.
  - `crc 2.65.0` (2026 sonbaharı sürümü) ile 2026 Mayıs tarihi tutarsız.
- **Çözüm (RHEL ailesi, host'ta):**

  ```bash
  sudo systemctl enable --now chronyd
  sudo chronyc makestep
  timedatectl
  ```

  Sonra `crc start`.
- **Doğrulama:** `System clock synchronized: yes`; `crc status` → `Running`.
- **Önleme:** NTP her zaman açık (M01 systemd).
- **Gerçek cluster karşılığı:** Node'lar arası saat farkı. Sertifika hataları, etcd sorunları, bootstrap'ta Ignition TLS hataları. M18'de bu yüzden tüm node'lar aynı NTP kaynağını kullanır.

### Senaryo 6 — Bundle sertifikası dolmuş (kurgusal)

- **Kanıt:**
  - Saat doğru: `synchronized: yes`, tarih makul.
  - `crc 2.64.0` / 4.22.14. Sürüm yayınından ~1 yıl sonra, 2027 Ekim'de: README 5.12 ve ENV-01 Faz I'ya göre 2.64.0 bundle sertifikası ~2027 Eylül'de doldu.
  - Yenileme `Failed to renew … check if a newer CRC release is available`.
- **Kök neden:** Bundle'daki sertifikalar yenilenemeyecek kadar eski.
- **Resmî yol:**
  1. Verileri dışarı alın (`oc get … -o yaml`).
  2. `crc delete`.
  3. Yeni `crc` sürümünü kurun.
  4. `crc setup`.
  5. `crc start`.
  6. Verileri geri yükleyin.
- **4.22'de kalmak zorundaysa araştırılacak soru:** "4.22 bundle'ı taşıyan daha yeni bir `crc` sürümü yayımlandı mı?" Bu **doğrulanmalı** (crc sürüm notları). Yoksa seçenekler: 5.0'a geçiş veya 4.22 için başka bir ortam (paylaşımlı cluster'da namespace).
- **Önleme:** Bundle bitiş tarihini takvime yazın; eğitmen notlarındaki sınıf öncesi kontrol.
- **Gerçek cluster karşılığı:** Kurulumdan sonraki ilk 24 saatte cluster'ın kapatılması nedeniyle süresi dolan sertifikalar. Ya da uzun süre kapalı kalan cluster'da onaylanmamış CSR'lar (`oc get csr`, `oc adm certificate approve`).

### Ek Challenge 1 — Kendi senaryonuz

- **Kabul ölçütleri:**
  - Kart geri alınabilir.
  - Yıkıcı değil: `crc delete`, disk silme yok.
  - Saat, SELinux veya güvenlik duvarını kapatmıyor.
  - Bir belirti üretiyor.
  - Geri alma adımı ve doğrulaması var.
- **Uygun örnek:** `crc stop` sonrası `crc config set memory 8192` denemesi zaten 1a.
- **Daha iyi örnek:** `oc` istemcisinin `PATH`'ten çıkarılması; `crc oc-env` unutulmuş. Belirti: `oc: command not found` veya yanlış sürüm `oc`; geri alma: `eval $(crc oc-env)`.
- **Diğer kabul edilebilirler:** Yanlış `KUBECONFIG` değişkeni (`export KUBECONFIG=/nonexistent`), `oc` ile yanlış bağlam.
- **Reddedilecek kartlar:**
  - `setenforce 0`;
  - `firewalld`'yi kapatma;
  - saati değiştirme;
  - `crc delete`.

### Ek Challenge 2 — Gerçek cluster'a çeviri

| Senaryo | M18 karşılığı |
|---|---|
| 1 Kaynak | Control plane node'unun asgari 4 vCPU / 16 GB / 100 GB ve 300 IOPS'u karşılamaması; etcd gecikmesi, kurulum zaman aşımı |
| 2 Ad çözümü | Eksik `api-int` veya `*.apps` kaydı ya da PTR eksikliği; node'lar Ignition alamaz veya node adları `localhost` olur |
| 3 crc daemon | Harici LB'nin kapalı olması veya 6443/22623 havuzunda sağlıklı üye olmaması |
| 4 Yanlış sürüm | Yanlış `openshift-install` sürümüyle üretilmiş Ignition; RHCOS ISO ile sürüm uyuşmazlığı |
| 5 Saat | NTP yapılandırılmamış node'lar; TLS ve etcd hataları |
| 6 Sertifika | Kurulumdan sonraki 24 saat içinde kapatılan cluster; onay bekleyen CSR'lar |
