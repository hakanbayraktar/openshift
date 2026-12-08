# M18 — Quiz Cevap Anahtarı

Bu belge `quiz.md` sorularının doğru cevaplarını, çeldiricilerin neden yanlış olduğunu, beklenen gerekçe ve komutları, puanlama anahtarını ve ilgili ders notu/lab bölümlerini içerir. **Öğrencilere dağıtılmaz.**

## Hedef kapsama özeti

| Hedef | Sorular | Adet |
|---|---|---|
| H1 — Envanter, IP/DNS planı, port matrisi tasarlar | A1, A2, B1, E1 | 4 |
| H2 — Helper servislerini (DNS, NTP, HTTP, HAProxy) kurar ve doğrular | A3, A4, A5, B1, C1, C2, D1, D2, E1, E3 | 10 |
| H3 — `install-config.yaml` / `agent-config.yaml` yazar, ISO üretir | A6, A7, B2, C3, E2, E3 | 6 |
| H4 — Agent-based kurulum, compact farkı | A8, A9, B2, C3, D1, D2, E2 | 7 |
| H5 — Assisted Installer ve karşılaştırma | A10, B3, E5 | 3 |
| H6 — Kurulum sonrası doğrulama ve devir | A11, B5, C4, E6 | 4 |
| H7 — Kurulum hatalarını sorun giderir | A12, B5, C2, D1, D2, E4 | 6 |
| H8 — UPI akışı ve bağlantısız kurulumun ek gerekleri | B3, B4, E5, E6 | 4 |

Her öğrenme hedefi sınav genelinde en az 3 kez ölçülür. Bölüm A'da H1–H4 ikişer veya daha fazla soruyla, H5–H7 birer soruyla temsil edilir; H5–H8 Bölüm B, C, D ve E ile tamamlanır (H8 Bölüm A'da yoktur; B3, B4, E5, E6 ile ölçülür). Toplam **29 soru**: Bölüm A 12, Bölüm B 5, Bölüm C 4, Bölüm D 2, Bölüm E 6. (Bir soru birden fazla hedefi ölçebilir.)

**Puanlama önerisi (toplam 100 puan):**
- **Bölüm A:** 12 × 2 = **24 puan**
- **Bölüm B:** 5 × 4 = **20 puan** (Doğru/Yanlış 1 puan + doğru gerekçe 3 puan; gerekçesiz doğru yanıta en fazla 1 puan)
- **Bölüm C:** 4 × 6 = **24 puan** (alt komutlar arasında eşit dağıtılır)
- **Bölüm D:** 2 × 16 = **32 puan** (D1: a 6, b 6, c 4; D2: a–d her biri 4)
- **Bölüm E:** Puanlanmaz (**0 puan**); sözlü değerlendirme için kontrol listesi
- **Toplam:** 100 puan. **Geçme notu önerisi:** 70.

> **Not:** Çıktılar temsilîdir. Modül durumu `DOCUMENTED`'dır; sınavı uygulamadan önce `instructor/field-notes.md` içindeki "doğrulanmalı" maddelerine bakın. Sınav dosyalarında gerçek parola veya log içeriği yoktur ve istenmez.

---

## Bölüm A — Çoktan Seçmeli

**A1. Doğru: b)** Kurulumun keşif ve bootstrap aşamasında bütün host'lardan rendezvous host'a TCP 8090 açık olmalıdır (Assisted Service API'si). Bu trafik yük dengeleyiciden geçmez; kurulum bitince port kapanır.
- Çeldiriciler: a) 8090 HAProxy'nin dağıttığı bir port değildir; helper 8090'ı açmaz (`firewalld-services.txt`). c) httpd'nin portu 8080'dir; 8090 değildir. d) 8090 tam olarak Agent-based akışa özgüdür.
- Hedef: H1 · README 5.3 (Agent-based'e özgü), 5.5 · `labs/files/lab-18-03/firewalld-services.txt`.

**A2. Doğru: b)** V1'de `api` ve `api-int` API VIP'ine, `*.apps` Ingress VIP'ine çözülür. VIP'ler `machineNetwork` içinde, node'larla aynı L2'de ve boş adreslerdir.
- Çeldiriciler: a) Bu V2'nin (HAProxy) düzenidir. c) `api-int` de VIP'e çözülür. d) VIP kullanan varyantta da DNS kayıtları zorunludur.
- Hedef: H1 · README 5.3 (V1 ↔ V2 tablosu).

**A3. Doğru: b)** HAProxy aynı helper'da 80 ve 443'ü Ingress için tutar; bu yüzden httpd 8080'de dinler ve `mod_ssl` kurulmaz (`ssl.conf` 443'ü dinler).
- Çeldiriciler: a) httpd 80'i kullanabilir; sorun port çakışmasıdır. c) 8080 SELinux'ta `http_cache_port_t`'dir ve httpd bağlayabilir; gerekçe SELinux değil çakışmadır. d) Ignition/ISO dosyaları başka portta da sunulabilir; 8080 kurs tercihidir.
- Hedef: H2 · README 5.2 · LAB-18-03.

**A4. Doğru: b)** Belgelenmiş çözüm `sudo setsebool -P haproxy_connect_any=1`'dir; SELinux enforcing kalır. Daha dar alternatif `semanage port -a -t http_port_t -p tcp 6443` ve `22623` etiketleridir (`haproxy.cfg` başlık yorumu).
- Çeldiriciler: a) Kursta SELinux'u kapatmak yasaktır; "SELinux'u kapatınca çalıştı" bir çözüm değil teşhis ipucudur. c) Port 6443 API için sabittir. d) `restorecon` dosya bağlamı (httpd 403) sorunudur; port bağlama sorunu değildir.
- Hedef: H2 · README 5.2 (güvenlik duvarı ve SELinux), 11 · LAB-18-03, LAB-18-04.

**A5. Doğru: b)** Belgeye göre RHCOS host adını DHCP vermiyorsa ters DNS'ten alır ve CSR'lar bu adlarla üretilir. Yanlış PTR, `localhost` ya da başka bir node'un adıyla açılmaya ve CSR uyuşmazlığına yol açar.
- Çeldiriciler: a) Etkiler. c) Joker kayıt için PTR gerekmez. d) etcd için SRV kaydı 4.4'ten beri gerekmez.
- Hedef: H2 · README 5.2 "Üç kuralı ezberleyin" · LAB-18-02, LAB-18-13 Kart 1.

**A6. Doğru: a)** `controlPlane.replicas` etcd üye sayısıdır; `compute[0].replicas` keşfetmeyi beklediği worker sayısıdır; `rendezvousIP` bir `master` host'una ait olmalıdır.
- Çeldiriciler: b) `agent-config.yaml`'daki `metadata.name` yok sayılır. c) `hosts` kayıt sayısı `controlPlane.replicas + compute.replicas` toplamını aşamaz. d) Eşleştirme MAC ile yapılır; arayüz adı gerçek adla aynı olmak zorunda değildir.
- Hedef: H3 · README 5.4 "Bilinmesi gereken kurallar".

**A7. Doğru: a)** SNO için `platform: none` zorunludur ve bu durumda yük dengeleyici gerekmez (üç ad node adresine çözülür).
- Çeldiriciler: b) `baremetal`'de `apiVIPs` ve `ingressVIPs` zorunludur. c) Tekil alanlar 4.21'den beri kullanımdan kaldırılmıştır. d) `machineNetwork`, `10.88.0.0/16` ile çakışmamalıdır; çakışırsa kurulum başarısız olur.
- Hedef: H3 · README 5.3 uyarısı, 5.4, 7.

**A8. Doğru: b)** README 5.5'teki akış: aynı ISO → node 0 Assisted Service'i başlatır → TCP 8090 kayıt ve doğrulama → RHCOS yazımı, rendezvous dışı node'lar yeniden başlar → rendezvous host bootstrap rolünü üstlenir, en son yeniden başlar.
- Çeldiriciler: a) Bu UPI/klasik akıştır; Agent-based'de ayrı bootstrap makinesi yoktur. c) Rendezvous host en son yeniden başlar. d) Bu Assisted Installer SaaS'ın düzenidir.
- Hedef: H4 · README 5.5 · LAB-18-07, LAB-18-08 · `architecture.md` D13.

**A9. Doğru: a)** Compact'ta `compute[0].replicas: 0`'dır; control plane iş yükü ve router Pod'larını taşır; HAProxy 443/80 havuzu `master0..2`'yi göstermelidir.
- Çeldiriciler: b) Compact da 3 control plane = 3 etcd üyesidir. c) `rendezvousIP` her Agent-based kurulumda gerekir (DHCP'de de yazılmalıdır). d) 6443 havuzu her zaman control plane'i gösterir.
- Hedef: H4 · README 5.8 · LAB-18-09.

**A10. Doğru: b)** Aynı motor (Assisted Service); servis Assisted Installer'da Red Hat bulutunda, Agent-based'de rendezvous host'ta çalışır. SaaS bağlantısız sahada kullanılamaz.
- Çeldiriciler: a) Motor aynıdır. c) İkisinde de CSR'ı ajan onaylar; UPI'de siz onaylarsınız. d) Terstir: Assisted web konsoludur, Agent-based komut satırı + iki YAML.
- Hedef: H5 · README 5.9 (T6 karşılaştırma) · LAB-18-10.

**A11. Doğru: b)** `wait-for install-complete` ve `agent wait-for install-complete` `kubeadmin` parolasını terminale ve `.openshift_install.log` dosyasına açık metin yazar; kapatan bir seçenek yoktur. `--skip-password-print` yalnızca `create cluster` komutunda vardır.
- Çeldiriciler: a) Log'a da yazılır. c) Seçenek bu komutta yoktur. d) Parola kurulum dizininde ve log'dadır.
- **Uyarı (eğitmen):** Log dosyası sırdır; `chmod 600`, repo dışı, kasada saklanır; destek kaydına yalnızca maskelenmiş kopya girer.
- Hedef: H6 · README 5.6, 5.12, 9 (Güvenlik) · LAB-18-07 Adım 4, LAB-18-08 Adım 5, LAB-18-11.

**A12. Doğru: b)** `*.apps` kaydı veya Ingress havuzu; compact'ta havuz hedefi control plane olmalıdır (belirti tablosu: "Console açılmıyor ama `oc` çalışıyor").
- Çeldiriciler: a) `api-int` sorunu bootstrap/kurulum sırasında beklenir; `oc` çalışıyorsa API uç noktası sağlamdır. c) httpd Console'u etkilemez. d) 22623'ün açık olması normaldir (yalnızca makine ağına).
- Hedef: H7 · README 5.12 belirti tablosu, 11 · LAB-18-13.

---

## Bölüm B — Doğru / Yanlış

**B1. Yanlış.** 8090 trafiği node'lar ile rendezvous host arasındadır ve helper'dan geçmez; helper 8090'ı açmaz. Güvenlik duvarında gereken, node'lar arası erişimin engellenmemesidir.
- Hedef: H1, H2 · README 5.3 · `firewalld-services.txt`.

**B2. Yanlış.** `agent create image` iki girdi dosyasını tüketir (siler); önce yedek alınmalıdır (yedek de pull secret içerir). Yedek yoksa sonraki çalıştırmada "`install-config.yaml` bulunamadı" hatası gelir.
- Hedef: H3, H4 · README 5.4 uyarısı, 11 · LAB-18-07 Adım 4, LAB-18-08.

**B3. Yanlış.** Assisted Installer SaaS Red Hat'in bulutunda çalışır, internet gerektirir. Bağlantısız sahada Agent-based Installer (veya mirror ile UPI) kullanılır.
- Hedef: H5, H8 · README 5.9, 5.12, 7.

**B4. Doğru.** "Mirror registry for Red Hat OpenShift" 3.0.0 Teknoloji Önizlemesidir; üretim SLA'sı yoktur, desteklenen GA hattı 2.0.x'tir (bayrakları farklıdır).
- Hedef: H8 · README 5.12 (son madde), 7 · LAB-18-15.

**B5. Yanlış.** `.openshift_install.log` `kubeadmin` parolasını açık metin içerir. `auth/` çıkarılsa bile log olduğu gibi paylaşılmaz; yalnızca `sed -E 's/(password: )"[^"]*"/\1"<REDACTED>"/'` ile maskelenmiş kopya paylaşılır ve gözle kontrol edilir.
- Hedef: H6, H7 · README 5.12 · `challenge-solutions.md` LAB-18-13 B5.

---

## Bölüm C — Komut Yazma

**C1.** (H2) Beklenen komutlar:

```bash
dig @192.168.100.10 api.ocp.lab.example.com +short
dig @192.168.100.10 -x 192.168.100.11 +short
dig @192.168.100.10 "rastgele-$RANDOM.apps.ocp.lab.example.com" +short
sudo named-checkzone lab.example.com /var/named/lab.example.com.zone
sudo rndc reload lab.example.com
```

- (c) herhangi bir rastgele ad kabul edilir; beklenen sonuç `192.168.100.10`.
- (d) Seri numarası `YYYYMMDDnn` biçimindedir ve her değişiklikte artırılır; artırılmazsa değişiklik görünmez (`dig` eski yanıtı verir).
- Hedef: H2 · README 3.1, 5.2, 11 · LAB-18-02.

**C2.** (H2, H7) Beklenen komutlar:

```bash
sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK
sudo setsebool -P haproxy_connect_any=1
sudo firewall-cmd --permanent --add-port=6443/tcp
sudo firewall-cmd --permanent --add-port=22623/tcp
sudo firewall-cmd --reload
curl -s 'http://127.0.0.1:9000/stats;csv' | cut -d, -f1,2,18
```

- Kurs `firewalld-services.txt` ve LAB-18-03 bölge belirtiyorsa `--zone="${ZONE}"` eklenmesi kabul edilir. HAProxy 3.0 geçerli dosyada hiçbir şey yazmaz; `CONFIG-OK` görülmeden devam edilmez.
- Yaygın hata: `systemctl reload` öncesi `haproxy -c` atlamak; SELinux'u kapatmak (puan kırılır).
- Hedef: H2, H7 · README 5.2, 5.3, 9 · LAB-18-03, LAB-18-04.

**C3.** (H3, H4) Beklenen komutlar:

```bash
cp -p ~/ocp-install/ocp/install-config.yaml ~/ocp-install/ocp/agent-config.yaml ~/ocp-install/backup/
openshift-install agent create image --dir ~/ocp-install/ocp --log-level=info
openshift-install agent wait-for bootstrap-complete --dir ~/ocp-install/ocp --log-level=info
openshift-install agent wait-for install-complete --dir ~/ocp-install/ocp --log-level=info
```

- (d) `--log-level=info` zorunlu değildir; `--dir` zorunludur. Yedek komutu ISO üretiminden **önce** gelmelidir.
- Hedef: H3, H4 · README 5.4 komut tablosu · LAB-18-08 Adım 5–8.

**C4.** (H6) Beklenen komutlar:

```bash
export KUBECONFIG=~/ocp-install/ocp/auth/kubeconfig
oc get clusteroperators --no-headers | awk '$3!="True" || $4!="False" || $5!="False"'
oc get csr --no-headers | awk '$NF=="Pending"'
oc adm certificate approve <CSR_ADI>
sed -E 's/(password: )"[^"]*"/\1"<REDACTED>"/' .openshift_install.log >openshift_install.masked.log
```

- (c) Onay öncesinde isteğin sahibini görmek iyi pratiktir: `oc get csr <CSR_ADI> -o jsonpath='{.spec.username}{"\n"}{.spec.signerName}{"\n"}'` (LAB-18-11). Toplu onay önerilmez.
- (d) `sed` asıl log'u değiştirmez; maskelenmiş kopyayı gözle de kontrol edin.
- Hedef: H6 · README 5.11, 5.12 · LAB-18-11.

---

## Bölüm D — Sorun Giderme Senaryoları

**D1. Beklenen yanıt:**

- **a)** Console, `*.apps` üzerinden Ingress havuzuna gider. Compact'ta router Pod'ları control plane'dedir; HAProxy'nin 443/80 havuzu hâlâ `worker0` ve `worker1`'i gösterir ve ikisi de `DOWN`'dır. `oc` ise 6443 havuzuna (control plane) gittiği için çalışır. DNS kaydı `*.apps` → `192.168.100.10` (HAProxy) doğru çözülüyor; sorun hedef havuzdadır. (6 puan)
- **b)** `/etc/haproxy/haproxy.cfg` içinde `ingress-router-443` ve `ingress-router-80` bölümlerinde worker satırları yerine `master0..2` satırları (dosyadaki "Compact 3-node" yorumlu satırları) kullanılır. Önce `sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK`, sonra `sudo systemctl reload haproxy`; denetim `curl -s 'http://127.0.0.1:9000/stats;csv' | cut -d, -f1,2,18` ile (sunucuların `UP` olması). Değişiklik öncesi yedek alınır (LAB-18-12'deki `cp -a` yöntemi). (6 puan)
- **c)** Compact'ta uygulamalar etcd ve API ile aynı node'lardadır; kaynak yalıtımı yoktur, bir control plane kaybı hem platformu hem iş yükünü etkiler. (4 puan)
- Sık hata: DNS'i değiştirmeye çalışmak; HAProxy'yi denetlemeden `reload` etmek.
- Hedef: H7, H2, H4 · README 5.8, 5.12, 9 (Yüksek erişilebilirlik) · LAB-18-09, LAB-18-13.

**D2. Beklenen yanıt:**

- **a)** Helper DNS'in dış ad özyinelemesi bozuktur (`quay.io` için `SERVFAIL`); node'lar release image'ı çekemez (TUI kırmızı). Doğrulama: `dig @192.168.100.10 quay.io` ve üst çözücüye doğrudan sorgu; ardından `sudo journalctl -u named -n 50` ve `named.conf`'taki `forwarders`. İç kayıtlar (`api`) çözülüyor olabilir; bu bozukluğu gizler. (4 puan)
- **b)** Sertifika hatalarının en sık kaynağı yanlış saattir. Saati birkaç dakika geri olan node, yeni sertifikayı "henüz geçerli değil" diye reddeder. Önce helper'da `chronyc tracking`, `systemctl status chronyd`; node'da `chronyc sources`, `timedatectl` bakılır. `Reach 0`, kaynağa ulaşılamadığını gösterir. Node saatini elle değiştirmek çözüm değildir. (4 puan)
- **c)** `ssh core@<node-ip> agent-gather -O >agent-gather.tar.xz` (rendezvous host'tan). Destek kaydına **eklenmeyecekler:** `auth/` dizini, maskelenmemiş `.openshift_install.log` (`kubeadmin` parolası), pull secret ve doldurulmuş `install-config.yaml`, agent ISO'su, SSH özel anahtarı. (4 puan)
- **d)** Önce altyapı (DNS, saat, yük dengeleyici, ağ), sonra cluster. İki belirti de ön kontrol betikleriyle (`verify-dns.sh`, `verify-ntp.sh`, `verify-lb.sh --local`) dakikalar içinde ölçülürdü; LAB-18-06 bu betiği kasıtlı hatalarla çalıştırır. (4 puan)
- Hedef: H7, H2, H4 · README 5.6, 5.12 · LAB-18-06, LAB-18-13 (Kart 1, 3A, B1, B3).

---

## Bölüm E — Mülakat Soruları (puansız, model cevap kontrol listesi)

Ayrıntılı model yanıtlar `instructor/challenge-solutions.md` bölüm 2'dedir (README 14 mülakat soruları). Aşağıdaki liste yalnızca beklenen anahtar noktaları verir.

**E1.** (README mülakat 1) `api` ve `api-int` (A + PTR; `api-int` node'lardan çözülmeli), `*.apps` joker A kaydı, her node için A + PTR; UPI'de ek olarak geçici `bootstrap`. PTR: host adı ters DNS'ten gelebilir, CSR adları bununla üretilir; yanlış PTR `localhost`/yanlış ad ve CSR uyuşmazlığı demektir. etcd SRV kaydı 4.4'ten beri gerekmez; joker kayıt için PTR gerekmez. · README 5.2, 3.1.

**E2.** (README mülakat 3 ve 4) Ayrı bootstrap makinesi yoktur; rendezvous host (`rendezvousIP`) geçici kontrol düzlemini ve Assisted Service'i çalıştırır, diğer host'lar TCP 8090 ile kaydolur, rendezvous host en son yeniden başlayıp katılır. `install-config.yaml` cluster'ı (ad, alan, ağlar, platform, replika sayıları, pull secret, SSH anahtarı), `agent-config.yaml` host'ları (rendezvous IP, ad, rol, MAC, NMState, kök disk ipucu, NTP) tanımlar. `compute.replicas`: kurulumun keşfetmeyi beklediği worker sayısı. · README 5.4, 5.5.

**E3.** (README mülakat 2 ve 5) API durumsuzdur, her istek kimlik doğrulamalıdır; kalıcılık sağlıksız sunucuya bağlı kalmaya yol açar (resmî belge yasaklar). Ingress'te uygulama oturumları için bağlantı/oturum tabanlı kalıcılık önerilir (kurs: `balance source`). Sağlık kontrolü `/readyz` (6443). `none`: VIP yok, harici LB ve DNS zorunlu; `baremetal`: `apiVIPs`/`ingressVIPs` cluster içinde keepalived ile taşınır. SNO: `none`. · README 5.3, 5.4.

**E4.** (README mülakat 7) İlk beş: (1) node konsolu/TUI (release image, ağ), (2) DNS (`api`, `api-int`, `quay.io`), (3) yük dengeleyici (6443/22623 arka uçları, güvenlik duvarı), (4) saat (`x509 … not yet valid`), (5) günlükler (`--log-level=debug`, `agent-gather -O`). MAC/IP eşleşmesi ve host sayısı da eklenebilir. Paylaşılmayanlar: `auth/`, maskelenmemiş log, pull secret, ISO, SSH özel anahtarı. · README 5.12.

**E5.** (README mülakat 9) Aynı motor, farklı konum; bağlantısız sahada Agent-based (SaaS kullanılamaz; kurum içi Assisted Service bir yönetim cluster'ı gerektirir). Ek gerekler: `oc-mirror` v2 ile mirror registry (eski `oc adm release mirror` kullanımdan kaldırılmıştır), `additionalTrustBundle` ve `imageDigestSources` (eski `imageContentSources` kullanımdan kaldırıldı), yerel NTP, yerel DNS üst çözücüsü. Mirror registry 3.0.0 Teknoloji Önizlemesidir; desteklenen GA hattı 2.0.x. · README 5.9, 5.12.

**E6.** (README mülakat 8 ve 10) UPI makineleri için `Machine` nesnesi yoktur; makine onaylayıcı doğrulayamaz, CSR'lar elle onaylanır: önce istemci (`node-bootstrapper`), sonra sunucu CSR'ları (`system:node:<ad>`); bir saat içinde onaylanmazsa yenileri oluşur. Worker ekleme: önce DNS A + PTR, (router alacaksa) Ingress havuzu, güvenlik duvarı, envanter; sonra `oc adm node-image create` → ISO ile açma → `oc adm node-image monitor --ip-addresses <adresler>` → CSR onayı → `oc get nodes`. Devir kaydına parola konmaz; yalnızca kimlik bilgilerinin **nerede** saklandığı yazılır. · README 5.6, 5.8, 5.11 · LAB-18-11, LAB-18-12.
