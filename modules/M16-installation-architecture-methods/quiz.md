# M16 — Değerlendirme

Bu belge, M16 Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum modülünün öğrenme hedeflerini (H1–H6) ölçen soruları içerir. Cevaplar, çeldirici açıklamaları ve puanlama anahtarı eğitmen dosyasındadır: `instructor/quiz-answers.md`.

**Seviye:** Seviye 2 — Orta / Yönetici · **Süre:** ~60 dakika (Bölüm A–D: ~45 dk; Bölüm E sözlü: ~15 dk) · **Soru sayısı:** 28
**Not:** Soru başındaki `(H2)` gibi etiketler sorunun ölçtüğü öğrenme hedefini gösterir (hedefler `README.md` bölüm 2'dedir). Çıktı blokları temsilîdir (Örnek çıktı). Sürüm ve destek bilgileri 2026-12-08 tarihinde doğrulanan OpenShift 4.22.24 / 5.0.3 ve OpenShift Local 2.64.0 / 2.65.0 sürümlerine dayanır. Bu sınavda hiçbir gerçek parola, token, SSH anahtarı veya pull secret kullanılmaz ve istenmez.

## İçindekiler

- Bölüm A — Çoktan Seçmeli (12 soru)
- Bölüm B — Doğru / Yanlış, Gerekçesiyle (5 soru)
- Bölüm C — Komut Yazma (4 soru)
- Bölüm D — Sorun Giderme ve Mimari Senaryoları (2 soru)
- Bölüm E — Mülakat Soruları (5 soru)

---

## Bölüm A — Çoktan Seçmeli

Her soru için yalnızca **bir** doğru seçenek vardır.

**A1.** (H1) OpenShift kurulum yöntemlerinde altyapı sorumluluğu ("sunucuyu kim oluşturur, RHCOS'u diske kim yazar?") hakkında hangi ifade doğrudur?

- a) Bare metal'de IPI seçildiğinde kurulum programı fiziksel sunucuları, ağı ve yük dengeleme altyapısını da kendisi hazırlar.
- b) UPI'de hem altyapıyı (sunucular, ağ, DNS, yük dengeleyici) siz sağlarsınız hem de RHCOS'u diske siz yazarsınız; Agent-based ve Assisted yöntemlerinde sunucu sizin, RHCOS'u ajan yazar.
- c) Agent-based Installer, AWS üzerinde EC2 makinelerini ve Route 53 kayıtlarını otomatik oluşturmak için kullanılır.
- d) Assisted Installer, kurulum sırasında sunucu ve ağ donanımını Red Hat bulutunda otomatik oluşturur.

**A2.** (H1) Yüksek erişilebilirlik (HA) sağlayan topolojiler ve makine gereksinimleri hakkında hangi ifade doğrudur?

- a) Yalnızca iki fiziksel sunucuda yüksek erişilebilirlik sağlayan topoloji Two Node OpenShift with Fencing (TNF) olup BMC fencing gerektirir; Two Node + Arbiter ise 2 control plane + 1 küçük arbiter olmak üzere toplam 3 makine kullanır (ikisi de 4.22 ve 5.0'da GA).
- b) Single Node OpenShift (SNO), tek makinede iki etcd üyesi çalıştırarak bir disk arızasına karşı yüksek erişilebilirlik sağlar.
- c) UPI kurulumunda 3 control plane + 1 compute (worker) en küçük desteklenen çok node'lu topolojidir.
- d) Compact cluster, 2 control plane ve 1 worker node'dan oluşur; iş yükleri yalnızca worker node'da çalışır.

**A3.** (H2) Kurulum programının (`openshift-install`) varlık zinciri ve sertifika süresi hakkında hangi ifade doğrudur?

- a) `openshift-install create manifests` çalıştırıldıktan sonra `install-config.yaml` dosyası korunur ve ilerideki kurulumlar için aynı dizinde bırakılır.
- b) Tek bir `openshift-install` ikilisi, komut satırı bayrağıyla istenen herhangi bir OpenShift sürümünü kurabilir.
- c) `install-config.yaml` manifest'lere, manifest'ler Ignition dosyalarına dönüştürülür; `install-config.yaml` tüketilir ve Ignition sertifikaları 24 saat geçerli olduğu için dosyaların üretildikten sonraki 12 saat içinde kullanılması önerilir.
- d) Ignition dosyaları yalnızca düz yapılandırma metni içerir; sertifika veya sır taşımadığı için sürüm kontrolüne (Git) eklenebilir.

**A4.** (H2) Klasik bir kurulumun (IPI/UPI) bootstrap'tan CVO'ya doğru mantıksal sırası hangisidir?

- a) Worker node'lar açılır → CVO çalışır → kalıcı control plane kurulur → bootstrap makinesi açılır.
- b) Bootstrap geçici etcd ve geçici control plane başlatır → control plane makineleri kaynakları bootstrap'tan alıp kalıcı control plane'i alır → CVO etcd Operator'ını kurup etcd'yi control plane node'larına ölçekler → bootstrap devreder ve kapatılır → compute node'ları ve ek Operator'lar kurulur.
- c) Kalıcı control plane makineleri 3 üyeli etcd ile doğrudan açılır → bootstrap yalnızca worker node'lara Ignition sunmak için en sonda çalıştırılır.
- d) Bootstrap makinesi cluster'ın ömrü boyunca çalışır ve tüm güncellemeleri CVO yerine kendisi uygular.

**A5.** (H3) `api.<cluster>.<alan>`, `api-int.<cluster>.<alan>` ve `22623` portu hakkında hangi ifade doğrudur?

- a) `22623` portu Ingress router'ın HTTPS portudur ve internete açık olmalıdır.
- b) `api-int` yalnızca dış istemcilerin (`oc login`) kullandığı genel adrestir; `api` ise yalnızca node'lar içindir.
- c) `api-int`, yalnızca cluster içi iletişim (node'lar, kubelet, Ignition isteği) içindir; `22623` portundaki machine config server node sertifikaları ve yapılandırması sunduğu için hiçbir zaman cluster dışına açılmaz.
- d) OpenShift 5.0'da `api-int` adı kaldırılmıştır; bütün node'lar `*.apps` üzerinden API'ye bağlanır.

**A6.** (H3) Kullanıcının yönettiği altyapıda (UPI veya harici yük dengeleyicili kurulum) DNS kayıtları ve yük dengeleyici hakkında hangi ifade doğrudur?

- a) API yük dengeleyicisi Katman 4 (TCP) çalışır, `/readyz` sağlık kontrolünü kullanır; compact cluster'da Ingress yük dengeleyicisinin hedefi control plane node'larıdır; PTR kayıtları node host adları ve CSR'lar için gereklidir.
- b) etcd keşfi için her control plane node'una ait DNS SRV kaydı oluşturmak OpenShift 4.22 ve 5.0'da hâlâ zorunludur.
- c) `install-config.yaml` dosyasında 4.22 ve 5.0 için tekil `apiVIP` ve `ingressVIP` alanları önerilen güncel biçimdir.
- d) API yük dengeleyicisinde `6443` ve `22623` havuzlarında bootstrap makinesi kurulum tamamlandıktan sonra da yedek olarak tutulmalıdır.

**A7.** (H4) OpenShift Local'da 5.0.0'dan 4.22.14'e geçiş (veya sürüm değiştirme) süreci hakkında hangi ifade doğrudur?

- a) `oc adm upgrade` komutuyla çalışan OpenShift Local instance'ı yerinde diğer sürüme geçirilir.
- b) `crc stop` → `crc delete -f` → `crc` sembolik bağını diğer sürüme çevir → `crc setup` → `crc start` adımları izlenir; `crc delete -f` instance'ı siler ama bundle önbelleğini ve `crc config` ayarlarını korur.
- c) Yalnızca `~/.local/bin/crc` sembolik bağını `crc-2.64.0`'a çevirip `crc start` çalıştırmak mevcut instance'ı otomatik olarak 4.22.14'e dönüştürür.
- d) `crc delete --clear-cache` komutu instance'ı korur, yalnızca geçici günlük dosyalarını temizler.

**A8.** (H4) `openshift` preset'i ile çalışan OpenShift Local yapılandırması hakkında hangi ifade doğrudur?

- a) `crc config set memory 8192` komutu kabul edilir ve cluster 8 GiB bellekle düşük bellek kipinde açılır.
- b) `cpus` ve `memory` değişiklikleri çalışan bir instance'a anında, yeniden başlatma olmadan uygulanır.
- c) `openshift` preset asgarisi 4 vCPU, 10,5 GB (10752 MiB) bellek ve 35 GB disktir; asgarinin altındaki değerler `crc config set` tarafından reddedilir ve kaynak değişiklikleri `crc stop` + `crc start` sonrasında etkinleşir.
- d) `enable-cluster-monitoring` ayarı `crc config` ile açıldıktan sonra istenildiği zaman `false` yapılarak kolayca geri kapatılabilir.

**A9.** (H5) OpenShift Local'ın varsayılan `user` (user-mode) ağ kipi ve ad çözümü hakkında hangi ifade doğrudur?

- a) API (`6443`) ve VM SSH (`2222`) yalnızca `127.0.0.1` üzerinde, HTTP (`80`) ve HTTPS (`443`) ise host'un bütün arayüzlerinde (`*` / `0.0.0.0`) dinlenir; adlar `/etc/hosts` dosyasında tutulur, `getent hosts api.crc.testing` `127.0.0.1` dönerken `dig +short api.crc.testing` boş döner.
- b) OpenShift Local host üzerinde tam yetkili bir DNS sunucusu kurar; `dig +short api.crc.testing` boş dönüyorsa DNS servisi bozulmuş demektir.
- c) `/etc/hosts` dosyasına tek bir `*.apps-crc.testing` joker satırı yazıldığı için yeni oluşturulan Route'lar ayrıca eklenmez.
- d) User-mode ağ kipinde `6443` portu da host'un bütün arayüzlerinde (`0.0.0.0`) dinlenir, bu yüzden uzak istemciler doğrudan bağlanabilir.

**A10.** (H5) OpenShift Local'ın iç yapısı, sır dosyaları ve gerçek bir HA cluster'dan farkları hakkında hangi ifade doğrudur?

- a) `oc get infrastructure cluster` çıktısında platform türü `BareMetal` görünür ve `MachineSet` ile yeni worker node eklenebilir.
- b) OpenShift Local bir kurulum değil önceden kurulmuş bir bundle görüntüsüdür; `platformStatus.type` değeri `None`, etcd tek üyeli (0 kayıp toleransı), CVO üzerinde 8 girdilik `spec.overrides` ve `baselineCapabilitySet: None` vardır; `~/.crc/machines/crc/` altında dört sır dosyası (`kubeconfig`, `kubeadmin-password`, `developer-password`, `id_ed25519`) bulunur.
- c) `crc-bundle-info.json` dosyası boş bir RHCOS kalıbı taşır; `crc start` her seferinde sıfırdan bootstrap ve Ignition akışını çalıştırır.
- d) `~/.crc/machines/crc/` dizininde yalnızca `kubeconfig` sır sayılır; diğer dosyalar paylaşılabilir yapılandırma dosyalarıdır.

**A11.** (H6) İnternete **hiçbir zaman** çıkamayan bir savunma tesisi, 5 fiziksel sunucu üzerinde (hepsinde BMC var) tekrarlanabilir, desteklenen ve yüksek erişilebilir bir OpenShift cluster'ı kurmak istiyor. Henüz mevcut bir yönetim cluster'ları yok. En uygun yöntem, topoloji ve bağlantısız kurulum gereksinimi hangisidir?

- a) Assisted Installer (Hybrid Cloud Console SaaS) + SNO + doğrudan Red Hat registry erişimi.
- b) Agent-based Installer + 3 control plane + 2 worker (HA) + `oc-mirror` v2 ile hazırlanmış iç mirror registry (`install-config.yaml` içinde `additionalTrustBundle` ve `imageDigestSources`).
- c) AWS IPI + Compact cluster + `oc adm release mirror`.
- d) OpenShift Local + 5 ayrı VM + `/etc/hosts` paylaşımı.

**A12.** (H6) 30 mağazalı bir perakende zinciri her mağazada yalnızca **tek bir sunucu** barındırabiliyor; mağazalarda BT personeli yok ve kesinti anında kasalar yerel önbellekle kısa süre idare edebiliyor. Mimari karar kaydı (ADR) ve karar matrisi disiplinine göre en doğru yaklaşım hangisidir?

- a) Her mağaza için SNO seçmek, yüksek erişilebilirlik olmamasını ADR'nin "Sonuçlar" bölümünde kabul edilen risk ve telafi planı (yedek donanım / hızlı yeniden kurulum) olarak belgelemek; karar matrisinde zorunlu kısıtları ağırlıklı veya eleme ölçütü olarak kullanmak.
- b) Her mağazada tek sunucu üzerinde 3 sanal makine açıp iç içe sanallaştırma ile destekli 3 node'lu Compact cluster kurmak.
- c) Karar matrisinde bütün ölçütlere eşit ağırlık verip gerekçesiz puanlarla en yüksek puanlı aracı seçmek, ADR'ye ayrıntılı kurulum komutları ve donanım fiyatları yazmak.
- d) Mağaza başına tek sunucu kısıtını göz ardı edip her mağaza için 3+2 HA cluster önermek.

---

## Bölüm B — Doğru / Yanlış (Gerekçesiyle)

Her ifade için **"Doğru"** veya **"Yanlış"** yazın ve **1–2 cümleyle gerekçelendirin**.

**B1.** (H2, H1) OpenShift 4.22.24'ün `release.txt` dosyasında `machine-os` satırında `Red Hat Enterprise Linux CoreOS 10.2` yazdığı için, 4.22.24 kurulum programıyla yapılan bir kurulumda node'lar varsayılan olarak RHCOS 10 ile açılır.

**B2.** (H1, H5) İki fiziksel sunucuda yüksek erişilebilirlik elde etmek için **Two Node + Arbiter** topolojisi yalnızca iki makineyle kurulabilir.

**B3.** (H3, H5) OpenShift Local'ın varsayılan user-mode ağ kipinde API (`6443`), VM SSH (`2222`), HTTP (`80`) ve HTTPS (`443`) portlarının tamamı host'un yalnızca `127.0.0.1` arayüzünde dinlenir.

**B4.** (H4) `crc cleanup` komutu yalnızca host'taki yapılandırma ayarlarını temizleyen zararsız bir komuttur; çalışan veya durdurulmuş OpenShift Local instance'ını silmez.

**B5.** (H6, H1) Bağlantısız (disconnected) bir veri merkezinde `install-config.yaml` dosyasına iç ağdaki mirror registry'nin sertifikası için `additionalTrustBundle` ve image yönlendirmesi için `imageDigestSources` alanları eklenir; Hybrid Cloud Console üzerindeki Assisted Installer SaaS bu ortamda kullanılamaz.

---

## Bölüm C — Komut Yazma

Yalnızca M16 modülünde öğretilen komut ve seçenekleri yazın. Prompt işareti (`$`) kullanmayın.

**C1.** (H2) LAB-16-02'deki gibi `~/m16/lab-16-02/5.0.3` dizinindesiniz. Dört komut yazın:
- (a) İndirdiğiniz arşivlerin bütünlüğünü `sha256sum.txt` ile (indirilmeyen dosyaları atlayarak) doğrulayan;
- (b) Bulunduğunuz dizindeki `openshift-install` programının sürümünü ve sabitlendiği release image digest'ini yazdıran;
- (c) Aynı programın varsayılan RHCOS akış meta verisini JSON olarak basan;
- (d) `install-config.yaml` içindeki platform alanlarını programın kendisinden açıklayan.

**C2.** (H4) `ENV-01` host'unda OpenShift Local yapılandırması ve sürüm geçişi yapıyorsunuz (LAB-16-03). Komutları yazın:
- (a) `cpus` değerini `6`, `memory` değerini `24576` MiB ve `disk-size` değerini `80` GiB olarak ayarlayan üç komut;
- (b) Host üzerinde hiçbir değişiklik yapmadan `crc setup` ön kontrollerini çalıştıran komut;
- (c) Mevcut 5.0 instance'ını kapatıp onay sormadan silen ve `~/.local/bin/crc` sembolik bağını `~/.local/bin/crc-2.64.0` programına çeviren üç komut.

**C3.** (H3, H5) Çalışan bir OpenShift Local host'unda ağ, ad çözümü ve libvirt incelemesi yapıyorsunuz (LAB-16-04). Komutları yazın:
- (a) Sistem libvirt örneğindeki `crc` VM'inin vCPU ve bellek bilgisini gösteren komut;
- (b) `api.crc.testing` adını önce sistem çözümleyicisiyle (`/etc/hosts` dahil), ardından doğrudan DNS sunucusuyla sorgulayan iki komut;
- (c) Host'ta `6443`, `443`, `80` ve `2222` TCP portlarını dinleyen süreçleri sayısal olarak filtreleyen komut;
- (d) API sunucusunun sağlık kontrolü uç noktasını kendinden imzalı sertifikayı kabul ederek yoklayan komut.

**C4.** (H5) OpenShift Local cluster'ına `kubeadmin` ile bağlısınız; `$NODE` değişkeninde tek node'un adı, `$ETCD_POD` değişkeninde etcd Pod'unun adı var (LAB-16-05). Komutları yazın:
- (a) Node'un dosya sistemindeki `/etc/kubernetes/manifests` dizinini salt okunur listeleyen `oc debug` komutu;
- (b) `$ETCD_POD` içindeki `etcdctl` container'ında etcd üye listesini tablo biçiminde yazdıran komut;
- (c) Cluster'ın platform türünü (`status.platformStatus.type`) `jsonpath` ile yazdıran komut;
- (d) `ClusterVersion` ve `ClusterOperator` durumlarını gösteren iki komut.

---

## Bölüm D — Sorun Giderme ve Mimari Senaryoları

Her alt soruyu gerekçesi ve ilgili kontrol/çözüm adımlarıyla yanıtlayın.

**D1.** (H2, H3, H1) Bir kurum, internete kapalı (disconnected) veri merkezinde bare metal UPI kurulumu yürütüyor. Pazartesi sabahı `openshift-install create manifests` ve `openshift-install create ignition-configs` çalıştırılıp Ignition dosyaları üretiliyor; kurulum araya giren işler nedeniyle ancak **30 saat sonra** (salı öğleden sonra) aynı dosyalarla başlatılıyor. Kurulum ve doğrulama sırasında şu sorunlarla karşılaşılıyor:
1. Ignition aşamasında sertifika doğrulama hataları çıkıyor ve kurulum ilerlemiyor.
2. `install-config.yaml` incelendiğinde mirror registry yönlendirmesi için eski `imageContentSources` alanının yazıldığı ve mirror registry CA sertifikasının eklenmediği görülüyor.
3. Kurulum yenilendikten sonra `https://api.ocp.lab.example.com:6443/readyz` yanıt veriyor, ancak Web Console (`console-openshift-console.apps.ocp.lab.example.com`) açılmıyor ve açılan worker node'lar cluster'a katılmıyor.

Yanıtlayın:
- a) 30 saat önce üretilen Ignition dosyaları neden başarısız oldu? 24 saat / 12 saat kuralı nedir ve nasıl düzeltilir?
- b) Bağlantısız kurulumda image'lar mirror registry'ye hangi araçla kopyalanır ve `install-config.yaml` içinde hangi iki güncel alan tanımlanmalıdır?
- c) API (`6443`) yanıt verirken Web Console'un açılmamasının ilk şüphelisi nedir (hangi DNS kaydı ve yük dengeleyici havuzu)?
- d) UPI kurulumunda bootstrap tamamlandıktan sonra bootstrap makinesiyle ilgili hangi adım atlanmamalıdır ve worker node'ların cluster'a katılması için yöneticinin hangi elle işlemi yapması gerekir?

**D2.** (H4, H5, H3) İki farklı günde OpenShift Local kullanan geliştiricilerden aşağıdaki kayıt dökümleri (Örnek çıktı, kurgusal) geliyor:

**Olay 1:**
```text
[komut] oc get nodes
Unable to connect to the server: dial tcp 127.0.0.1:6443: connect: connection refused
[komut] crc status
crc does not seem to be setup correctly, have you run 'crc setup'?
[komut] dig +short api.crc.testing
(boş çıktı)
```
Geliştirici `dig` çıktısının boş olduğunu görüp "DNS sunucusu bozulmuş, `crc delete` ile silip yeniden kuracağım" diyor.

**Olay 2:**
```text
[komut] crc start
ERRO Error waiting for apiserver: x509: certificate has expired or is not yet valid: current time 2026-05-02T08:14:03Z is before 2026-11-13T09:40:12Z
[komut] timedatectl
               Local time: Sat 2026-05-02 11:14:12 +03
           Universal time: Sat 2026-05-02 08:14:12 UTC
System clock synchronized: no
              NTP service: inactive
```

Yanıtlayın:
- a) Olay 1'de geliştiricinin `dig` çıktısına bakıp "DNS bozulmuş" demesi neden yanlıştır? Ad çözümü hangi komutla kontrol edilmelidir?
- b) Olay 1'de kök neden hangi katmandadır? Yalnızca `crc-daemon.service` ve soket birimlerini yeniden başlatmak neden tek başına yeterli olmaz; eksiksiz geri alma adımı nedir?
- c) Olay 2'de sorun süresi dolmuş bir sertifika mı, yoksa saat kayması mıdır? Hangi ifade bunu kanıtlar ve nasıl çözülür? Gerçek bir bare metal kurulumunda bu sorunun karşılığı nedir?
- d) Geliştirici sorun giderme çıktısı paylaşırken `~/.crc/machines/crc/` dizinindeki hangi **dört** sır dosyasını kesinlikle paylaşmamalıdır?

---

## Bölüm E — Mülakat Soruları

Her soruya 1–2 dakikalık sözlü teknik mülakat cevabı verir gibi, somut kavram ve gerekçelerle yanıtlayın.

**E1.** (H1, H6) "Veri merkezimizde bare metal OpenShift kuracağız. IPI, UPI ve Agent-based Installer (ABI) arasındaki temel farklar nelerdir (altyapı sahipliği, RHCOS yazımı, bootstrap, CSR onayı, bağlantısız kurulum)? Bare metal'de IPI seçsek bile hâlâ bizim ekibimizin hazırlaması gereken işler nelerdir?"

**E2.** (H2, H3) "OpenShift kurulumunda geçici bootstrap makinesi neden vardır, hangi adımlardan sonra neden kaldırılır? `api`, `api-int` ve `22623` portunun bu süreçteki rolü nedir? Agent-based Installer ve SNO'da bootstrap nerededir?"

**E3.** (H1, H6) "Farklı lokasyonlarımız (uç şubeler, iki sunuculu küçük odalar, küçük veri merkezi, ana üretim) için topoloji seçiyoruz. SNO, Compact, İki Node + Arbiter, İki Node + Fencing (TNF) ve HA (3+N) topolojilerini makine sayısı, etcd quorum dayanıklılığı ve kullanım alanı açısından nasıl karşılaştırırsınız? Yalnızca iki sunucusu olan bir lokasyonda neden düz 2 üyeli etcd kullanılmaz?"

**E4.** (H2, H6) "OpenShift kurulumunda birinci gün (day-1) ve ikinci gün (day-2) kararları arasındaki fark nedir? `install-config.yaml` içindeki en az dört birinci gün kararını, bunların sonradan değiştirilmesinin neden zor veya imkânsız olduğunu açıklayarak verin; ikinci gün işlerine üç örnek sayın."

**E5.** (H4, H5) "Ekibimizden biri 'OpenShift Local da tek node, SNO da tek node; küçük bir üretim şubesinde OpenShift Local kullanalım, kurulumu daha hızlı' önerisinde bulundu. Bu öneriye nasıl yanıt verirsiniz? Kurulum mekanizması, yükseltme, DNS/ağ, izleme ve CVO override'ları, node ekleme ve destek açısından en az beş somut fark verin."
