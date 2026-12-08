# M18 — Model Yanıtlar ve Challenge Çözümleri

Bu dosyada M18'in model yanıtları bulunur: README 12'deki gerçek hayat senaryosu (Anadolu Lojistik), README 14'teki mülakat soruları, LAB-18-01..15 challenge'ları, LAB-18-13 kart teşhisleri ve Bölüm B yanıtları. Öğrencilere dağıtılmaz. Karar sorularında tek doğru yanıt yoktur; model yanıt, kısıtlara dayanan **bir** iyi yanıttır. Değerlendirme ölçütleri `rubric.md` dosyasındadır.

> **Not — Durum:** Hiçbir lab çalıştırılmadı. Komut çıktısına dayanan yanıtlar beklenen davranışı anlatır; "doğrulanmalı" işaretli olanlar ilk provada kontrol edilecektir (`field-notes.md`).

## İçindekiler

1. README 12 — Anadolu Lojistik
2. README 14 — Mülakat soruları
3. LAB-18-01 — Challenge
4. LAB-18-02 — Challenge
5. LAB-18-03 — Challenge
6. LAB-18-04 — Challenge
7. LAB-18-05 — Challenge
8. LAB-18-06 — Challenge
9. LAB-18-07 — Challenge
10. LAB-18-08 — Challenge
11. LAB-18-09 — Challenge
12. LAB-18-10 — Challenge
13. LAB-18-11 — Challenge
14. LAB-18-12 — Challenge
15. LAB-18-13 — Kart teşhisleri, Bölüm B ve challenge
16. LAB-18-14 — Challenge
17. LAB-18-15 — Challenge

---

## 1. README 12 — Anadolu Lojistik

**Kısıtların özeti:** beş fiziksel sunucu (iDRAC); tek VLAN, `10.20.30.0/24`, DHCP yok; kurumsal DNS'e kayıt eklemek iki gün; internet yalnızca HTTP vekil sunucusu üzerinden; internet NTP'si kapalı, kurum NTP'si var; ekibin Kubernetes deneyimi az.

**1. Yöntem ve topoloji.** Agent-based Installer, 3 control plane + 2 worker.

- *Neden ABI:* DHCP yok, bu yüzden statik ağ gerekir; NMState ile `agent-config.yaml` bunu dosya olarak taşır. Kurulum tekrarlanabilir ve belgelenebilir olur (ekip için önemli). Vekil sunucu desteklenir.
- *Neden Assisted SaaS değil:* Yasak değildir; vekil üzerinden bağlantı mümkün olabilir. Ama discovery ISO'sunun ve sürekli bulut bağlantısının güvenlik ekibinden ayrıca onay alması gerekir. Bu belirsizlik nedeniyle ikinci seçenek olarak yazılır.
- *Neden UPI değil:* Bootstrap makinesi, HTTP üzerinden Ignition sunma ve elle CSR onayı bu ekip için gereksiz iş ve risk getirir.
- *Neden compact değil:* Beş sunucu var ve uygulama iş yükü control plane'den ayrılmak isteniyor. Compact da savunulabilir, ama iki sunucu boşa kalır.

**2. Kurumsal DNS talebi** (plan aşamasında, kurulumdan en az bir hafta önce açılır; iki günlük süreç + test + düzeltme payı):

| Kayıt | Tür | Değer (örnek plan) |
|---|---|---|
| `api.ocp.<kurum-alanı>` | A | API VIP (ör. `10.20.30.5`) |
| `api-int.ocp.<kurum-alanı>` | A | API VIP (aynı) |
| `*.apps.ocp.<kurum-alanı>` | A | Ingress VIP (ör. `10.20.30.7`) |
| `master0..2.ocp.<kurum-alanı>` | A + PTR | `10.20.30.11–13` |
| `worker0..1.ocp.<kurum-alanı>` | A + PTR | `10.20.30.21–22` |

Ek talep: VIP'lerin ve node adreslerinin başka bir cihaza verilmeyeceğine dair IP rezervasyonu. Alternatif olarak `ocp.<kurum-alanı>` alt alanının helper'a devredilmesi (delegation) istenebilir. Bu yol kayıt değişikliklerini hızlandırır ama helper'ı kritik bir bileşen yapar; bu durumda helper'ın yedeği de planlanmalıdır.

**3. Yük dengeleyici.** V1 (VIP, `platform: baremetal`). VIP'leri cluster kendi içinde (keepalived) taşır; helper veri yolunda değildir. V2'de helper (HAProxy) çökerse hem dış API hem `api-int` hem de uygulama trafiği kesilir; node'lar `api-int` üzerinden API'ye ulaşamadığı için cluster da bozulur. V1'in ön koşulu, iki boş IP'nin aynı L2 ağında olmasıdır ve tek VLAN bunu sağlar. Kurumda kurumsal bir yük dengeleyici varsa V2'nin "harici LB" biçimi de geçerlidir (`platform: none` + kurumsal LB).

**4. Kök disk ipucu.** RAID 1 mantıksal birimi (2 × 960 GB) kurulum diski olmalıdır, NVMe veri diskleri değil.

- Envanter günü her sunucuda (RHEL live veya agent konsolunun kabuğu) şu komutu çalıştırın: `lsblk -o NAME,SIZE,TYPE,MODEL,SERIAL,WWN,HCTL` ve `ls -l /dev/disk/by-path/`.
- `agent-config.yaml`'daki her host için `rootDeviceHints` alanına kalıcı bir ipucu yazın: RAID denetleyicisinin mantıksal biriminin `deviceName: /dev/disk/by-path/pci-…` yolu, `wwn` değeri veya `serialNumber`. `deviceName: /dev/sda` yazmayın; açılış sırasında NVMe ve SAS adları değişebilir.
- `minSizeGigabytes` tek başına işe yaramaz: NVMe diskleri RAID biriminden büyüktür.

**5. Vekil sunucu ve NTP.**

- **Vekil:** `install-config.yaml` → `proxy.httpProxy`, `proxy.httpsProxy`, `proxy.noProxy`. `noProxy` listesine makine ağı (`10.20.30.0/24`), cluster alan adı (`.ocp.<kurum-alanı>`), kurum NTP ve iç servisler yazılır. Cluster ve servis ağlarının otomatik eklenip eklenmediği doğrulanmalıdır.
- **NTP:** `agent-config.yaml` → `additionalNTPSources` (kurum NTP sunucuları). DHCP olmadığı için NTP kaynağı başka bir yoldan gelmez. Kurulumdan sonra bu ayarın node'lardaki kalıcı chrony yapılandırmasına yansıdığı `oc debug node/<ad> -- chroot /host chronyc sources` ile kontrol edilir. Yansımıyorsa bir `MachineConfig` ile chrony yapılandırılır (doğrulanmalı; M19).

**6. Kurulum günü ve devir.**

- *Sabah:*
  - Gerçek değerlerle doldurulmuş `cluster.env` ile `preflight-baremetal.sh --variant vip --check-free-ips --local`;
  - kurumsal DNS'e karşı `verify-dns.sh --server <kurum-DNS>`;
  - helper'dan vekil üzerinden `curl -x <vekil> -I https://quay.io`;
  - iDRAC erişimi ve sanal medya testi;
  - beş sunucunun saatinin kurum NTP'siyle uyumu;
  - ISO'nun o gün üretilmesi.
- *Devir kaydı (LAB-18-11):* sürüm ve kanal; node ve Operator durumu; `wait-for-stable-cluster` sonucu; kimlik bilgilerinin saklandığı yer (içeriği değil); VIP'ler ve DNS kayıtları; açık riskler (Image Registry `Removed`, `kubeadmin` henüz duruyor); ilk hafta işleri (kimlik sağlayıcı ve `kubeadmin`'in kaldırılması (M10, M31); ilk etcd yedeği (M19); izleme ve uyarılar).

---

## 2. README 14 — Mülakat soruları

1. **Zorunlu DNS kayıtları:** `api.<cluster>.<alan>` ve `api-int.<cluster>.<alan>` (API uç noktası; `api-int` node'lardan çözülmeli), `*.apps.<cluster>.<alan>` (Ingress), her node için A ve PTR. UPI'de geçici `bootstrap` kaydı da gerekir. **PTR'nin önemi:** Ad verilmemiş node'lar adını ters DNS'ten alabilir. Ad CSR'larda ve sertifikalarda kullanılır; yanlış PTR, yanlış veya yinelenen node adı demektir. `oc adm node-image monitor` PTR yoksa CSR kontrolünü atlar.
2. **Oturum kalıcılığı:** API durumsuzdur ve her istek kimlik doğrulamasıyla gelir. Kalıcılık, sağlıksız bir sunucuya bağlı kalmaya yol açar; sağlık kontrolü (`/readyz`, HTTPS, 6443) trafiği hemen keser. Ingress'te uygulamalar oturum tutabileceği için kaynak IP kalıcılığı önerilir. Resmî doküman API yük dengeleyicisinde oturum kalıcılığını açıkça yasaklar ve sağlık kontrolü için `/readyz` uç noktasını zorunlu tutar; Ingress'te bağlantı veya oturum tabanlı kalıcılık önerir. Kursun `haproxy.cfg`'sinde API havuzu `GET /readyz` (HTTPS) ile, MCS ve Ingress havuzları TCP denetimiyle sınanır; Ingress'te `balance source` kaynak IP kalıcılığı sağlar.
3. **ABI'de bootstrap:** Ayrı makine yoktur. Rendezvous host (`rendezvousIP`) geçici kontrol düzlemini ve Assisted Service'i çalıştırır; diğer host'lar TCP 8090'dan ona kaydolur, doğrulanır ve kurulur. Rendezvous host en son yeniden başlar ve control plane'e katılır.
4. **İş bölümü:** `install-config.yaml` cluster'ı tanımlar: ad, alan, ağlar, platform, replika sayıları, pull secret, SSH anahtarı, vekil. `agent-config.yaml` ise makineleri: rendezvous IP, host'lar (ad, rol, MAC, NMState, kök disk ipucu), NTP kaynakları. ABI'de `compute.replicas`, kuruluma katılması beklenen worker sayısıdır; kurulum o sayıda host'u bekler.
5. **`none` ↔ `baremetal`:** `none`'da cluster VIP taşımaz; harici yük dengeleyici ve DNS zorunludur, platform entegrasyonu yoktur. `baremetal`'de API ve Ingress VIP'leri cluster içinde (keepalived) taşınır, harici LB gerekmez; isteğe bağlı BMC ile Bare Metal Operator yönetimi gelir. Kurumsal LB varsa veya node'lar farklı L2 ağlarındaysa `none`; LB yoksa ve tek L2 varsa `baremetal`.
6. **Ingress LB hedefi:** Compact'ta control plane node'ları (router Pod'ları orada). 3+N'de router Pod'larının çalıştığı worker'lar (veya `nodePlacement` ile seçilen altyapı node'ları).
7. **`bootstrap-complete` zaman aşımı, ilk beş kontrol:**
   - (1) Node konsolu ve agent TUI: release image denetimi, ağ.
   - (2) DNS: `api`, `api-int`, `quay.io` çözümü (`verify-dns.sh`).
   - (3) Yük dengeleyici: 6443/22623 arka uçları ve güvenlik duvarı (`verify-lb.sh --local`, istatistik sayfası).
   - (4) Saat: `verify-ntp.sh`, `x509 … not yet valid`.
   - (5) Günlükler: `wait-for bootstrap-complete --log-level=debug`, rendezvous host'tan `agent-gather -O`.
   - MAC/IP eşleşmesi ve host sayısı da listeye girer.
8. **Kurulumdan sonra worker:** Önce altyapı: DNS A + PTR, (router alacaksa) Ingress LB havuzu, güvenlik duvarı, envanter. Sonra `nodes-config.yaml` → `oc adm node-image create` → makineyi ISO ile açma → `oc adm node-image monitor --ip-addresses …` → CSR'ları inceleyip onaylama → `oc get nodes`. Alternatifler: Assisted Installer ile ikinci gün host ekleme; UPI'de `worker-user-data-managed` secret'ından alınan `worker.ign` ile `coreos-installer`.
9. **ABI ↔ Assisted:** Aynı motor (Assisted Service). Assisted SaaS Red Hat'in bulutunda çalışır; web arayüzü, doğrulamaları görsel gösterme ve discovery ISO sunar, internet ister. ABI'de servis rendezvous host'ta çalışır; ISO yerel dosyalardan üretilir ve internet gerekmez. **Bağlantısız sahada ABI** kullanılır, çünkü SaaS kullanılamaz. Kurum içi Assisted Service (multicluster engine) de bir seçenektir, ama önce bir yönetim cluster'ı gerektirir.
10. **UPI'de CSR:** UPI makineleri için Machine nesnesi yoktur. Bu yüzden makine onaylayıcı kubelet istemci sertifikası isteklerini doğrulayamaz ve elle onay gerekir. Sıra: önce istemci CSR'ları (istek sahibi `system:serviceaccount:openshift-machine-config-operator:node-bootstrapper`), sonra sunucu CSR'ları (`system:node:<ad>`). İstemci CSR'ları yaklaşık bir saat içinde onaylanmazsa yenileri oluşur.

---

## 3. LAB-18-01 — Challenge (Ege Tekstil, üç sunucu, helper tek arıza noktası olamaz)

1. **Topoloji ve varyant:** compact (3 node) + V1 (`platform: baremetal`, VIP). `install-config.yaml` değişiklikleri:
   - `compute[0].replicas: 0`;
   - `platform: baremetal: { apiVIPs: [192.168.100.5], ingressVIPs: [192.168.100.7] }`;
   - `platform: none` kalkar.

   `agent-config.yaml`'da worker host kayıtları silinir. Dosya örnekleri `lab-18-09/install-config.compact.yaml` ve `lab-18-08/install-config.ha-vip.yaml`.
2. **DNS:**
   - `api` ve `api-int` → `192.168.100.5`; `*.apps` → `192.168.100.7` (artık helper'ı göstermezler).
   - `worker0/1` A ve PTR kayıtları kalkar; `master0..2` A + PTR kalır.
   - Helper'ın DNS'i hâlâ tek arıza noktasıdır. Güvenlik ekibinin isteği tam karşılanacaksa DNS de yedekli bir sunucuya (kurumsal DNS veya ikinci bir BIND) taşınmalıdır. Model yanıt bunu belirtmelidir.
3. **VIP koşulları:** makine ağında olmalı; hiçbir node'a veya cihaza atanmamış olmalı (`--check-free-ips`); DHCP aralığının dışında olmalı; node'larla aynı L2 ağında olmalı; iki VIP birbirinden farklı olmalı. Betiğe eklenecek satırlar:

   ```python
   for vip in ("192.168.100.5", "192.168.100.7"):
       print(vip, "in machine network:", ipaddress.ip_address(vip) in ipaddress.ip_network(nets["machine"]))
   ```

4. **Yük dengeleyici olmadan Ingress:** Trafik Ingress VIP'ine gelir. VIP, router Pod'u çalışan bir node'da keepalived tarafından taşınır. Compact'ta bu node'lar control plane node'larıdır (zamanlanabilir oldukları için). Node düşerse VIP başka bir node'a geçer.

## 4. LAB-18-02 — Challenge

1. **worker2:** `forward.zone`'a `worker2.ocp IN A 192.168.100.23`, `reverse.zone`'a `23 IN PTR worker2.ocp.lab.example.com.`, iki dosyada seri artışı. Ardından `named-checkzone` ve `rndc reload`. Kanıt: `dig +short worker2.ocp.lab.example.com @192.168.100.10` ve `dig +short -x 192.168.100.23 @192.168.100.10`. `cluster.env` kopyasında `WORKER_NAMES="worker0 worker1 worker2"`, `WORKER_IPS="… 192.168.100.23"`; `verify-dns.sh --topology ha` yeni satırları da `PASS` göstermelidir. Geri alma: iki satırı silin, seriyi **yine artırın** (geri almak da bir değişikliktir) ve yükleyin. Aynı işlem LAB-18-12 Adım 2'de tekrar yapılır.
2. **V1'e geçiş:** `verify-dns.sh`, `api`, `api-int` ve `*.apps` kontrollerinde `FAIL` verir. Betik beklenen adresi `cluster.env`'den (`API_IP`, `API_INT_IP`, `APPS_IP` = `192.168.100.10`) okur, DNS ise artık `.5` ve `.7` döndürür. Ders: betik "doğru" olanı bilmez, **planla** karşılaştırır. Plan değişince `cluster.env` de değişmelidir. Geri alma: V2 bloklarına dönüş + seri artışı.
3. **Yanlış PTR (`12` → `master2`):**
   - Ad DHCP veya ters DNS'ten gelen yöntemlerde (UPI, `hostname` verilmemiş ABI host'u) node `master2` adını alır. İki node aynı adı ister: ikinci kayıt başarısız olur ya da CSR'lar yanlış adla gelir; kurulum takılır.
   - ABI'de `agent-config.yaml`'da `hostname` açıkça verildiği için node adı etkilenmeyebilir. Ama ters DNS'e dayanan doğrulamalar ve araçlar (ör. `node-image monitor` CSR eşleştirmesi) yanlış sonuç verir. Ayrıntılı davranış doğrulanmalı.
   - LAB-18-13 Kart 1 bu durumu üretir.

## 5. LAB-18-03 — Challenge

1. **22623'ü zengin kuralla (rich rule) daraltmak:** Uygulama (`public` bölgesi örneği):

   ```bash
   sudo firewall-cmd --permanent --zone=public --remove-port=22623/tcp
   sudo firewall-cmd --permanent --zone=public --add-rich-rule='rule family="ipv4" source address="192.168.100.0/24" port port="22623" protocol="tcp" accept'
   sudo firewall-cmd --reload
   sudo firewall-cmd --zone=public --list-rich-rules
   ```

   Beklenen: makine ağındaki istemci 22623'e bağlanır, dışarıdaki istemci bağlanamaz (2026-12-08 VM provasında node tarafı `200`, dış taraf `000` döndü). Yazılı sorunun yanıtı: `192.168.100.0/24` kaynağı `internal` bölgesine eklenseydi bu kaynaktan gelen **bütün** trafik `internal` bölgesinin kurallarıyla değerlendirilirdi; firewalld'de kaynak bağlaması arayüz bağlamasından önce gelir. `internal` bölgesinde `dns`, `ntp`, `8080/tcp`, `6443/tcp`, `443/tcp`, `80/tcp` açık değilse node'lar DNS, NTP ve HTTP'ye ulaşamaz; `public` bölgesindeki kurallar artık uygulanmaz. Provada bu yol gerçekten DNS/HTTP/NTP'yi kesti; bu yüzden kurs dosyası zengin kuralı önerir. Kontrol: `verify-lb.sh --local --zone public` ve `verify-ntp.sh --local --zone public`. Ders: sertleştirme bir bölgeyi daraltırken diğer servisleri de kapatabilir; her değişiklikten sonra ön kontrol çalıştırılır.
2. **`/srv/ocp` ve 403:**
   - `sudo ausearch -m AVC -ts recent -c httpd` çıktısında `httpd_t`'nin `var_t` (veya `default_t`) türündeki dosyayı okuması reddedilmiştir.
   - `restorecon` tek başına yetmez: `/srv/ocp` için politikada `httpd_sys_content_t` kuralı yoktur, varsayılan bağlam zaten `var_t`'dir.
   - Kalıcı çözüm:

     ```bash
     sudo semanage fcontext -a -t httpd_sys_content_t "/srv/ocp(/.*)?"
     sudo restorecon -Rv /srv/ocp
     ```

   - Geri alma: `sudo semanage fcontext -d "/srv/ocp(/.*)?"`, `sudo restorecon -Rv /srv/ocp`, `ocp-srv.conf`'u silin, `sudo systemctl reload httpd`.
   - `chcon` geçicidir: bir sonraki `restorecon` veya yeniden etiketlemede kaybolur.
3. **`local stratum 10`:**
   - `chronyc offline` ile üst kaynak erişilemez olunca `chronyc tracking` bir süre son referansı gösterir. Sonra yerel saate geçer (`Reference ID … ()`, `Stratum: 10`; ayrıntılı görünüm doğrulanmalı).
   - `chronyd -Q 'server 192.168.100.10 iburst'` yine yanıt alır ve stratum 10 görür.
   - `local` satırı olmasaydı helper, eşzamanlanmamış bir sunucu olarak yanıt verirdi (leap status "not synchronised"). İstemciler bu kaynağı seçmez, node'ların saati kayar; yeni node'larda `x509 … not yet valid` / `expired` hataları görülebilir.
   - Bağlantısız sahada `local` satırı veya yerel bir referans saat zorunluluktur. Geri alma: `chronyc online`.

## 6. LAB-18-04 — Challenge

1. **API havuzunu `UP` yapmak:** `m18fake` gibi ikinci bir ad alanı (`m18fake0`) oluşturun ve içine `192.168.100.11/32` adresini verin (LAB-18-04'teki veth adımlarının aynısı, farklı adlarla). İçinde TLS sunucusu:

   ```bash
   sudo ip netns exec m18fake0 openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=master0 -keyout /tmp/m18.key -out /tmp/m18.crt
   sudo ip netns exec m18fake0 python3 - <<'EOF'
   # Minimal HTTPS server answering /readyz with 200 (LAB-18-04 challenge).
   import http.server, ssl
   class H(http.server.BaseHTTPRequestHandler):
       def do_GET(self):
           self.send_response(200 if self.path == "/readyz" else 404)
           self.end_headers(); self.wfile.write(b"ok\n")
   srv = http.server.HTTPServer(("192.168.100.11", 6443), H)
   ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); ctx.load_cert_chain("/tmp/m18.crt", "/tmp/m18.key")
   srv.socket = ctx.wrap_socket(srv.socket, server_side=True)
   srv.serve_forever()
   EOF
   ```

   İstatistik sayfasında `api-server-6443/master0` `UP` olur; `curl -k https://api.ocp.lab.example.com:6443/readyz` → `ok`. `200` yerine `500` döndürülünce TCP bağlantısı açık olduğu hâlde arka uç `DOWN` olur, çünkü havuz `http-check expect status 200` ister: sağlık kontrolü uygulama katmanındadır. Temizlik: Python sürecini durdurun, ad alanını ve veth'i silin, `/tmp/m18.*` dosyalarını kaldırın. `ip netns exec` varsayılan olarak aynı dosya sistemini kullanır (doğrulanmalı).
2. **Compact'a çevirme:** LAB-18-09 Adım 2'deki `sed` desenleri (worker satırları yoruma, master satırları açığa). `sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK && sudo systemctl reload haproxy`. Günlükte `reload`, mevcut bağlantıları bırakmadan yeni bir süreç başlatır (ör. "Reloading HAProxy" ve eski sürecin "exiting" satırları; metin doğrulanmalı). `restart` ise süreci durdurup başlatır ve açık bağlantıları keser. Geri alma: `.orig` veya `.ha` yedeğinden dönüş + `reload`.
3. **Bootstrap `backup`:** UPI'de API'yi ilk ayağa kaldıran bootstrap'tır. `backup` olduğu için yalnızca havuzdaki bütün master'lar sağlıksızken trafik alır; master'lar hazır olunca trafik kendiliğinden onlara geçer. `bootstrap-complete` sonrasında bootstrap kapatılır. Havuzda kalması yanıltıcı bir arka uç bırakır; açık kalırsa eski geçici kontrol düzlemi istek alabilir. Resmî doküman bootstrap'ın bu noktada yük dengeleyiciden çıkarılmasını zorunlu tutar (LAB-18-14 Adım 10).

## 7. LAB-18-05 — Challenge

1. **RHCOS canlı ortamı ağdan açmak:**
   - Dosya adreslerini alın: `openshift-install coreos print-stream-json | jq -r '.architectures.x86_64.artifacts.metal.formats.pxe'`. Bu komut `kernel`, `initramfs` ve `rootfs` için `location` ve `sha256` değerlerini verir.
   - İndirin, `sha256sum` ile doğrulayın ve `/var/www/html/ocp/pxe/rhcos/` altına koyun (`restorecon -Rv`).
   - iPXE betiği:

     ```text
     #!ipxe
     kernel http://192.168.100.10:8080/ocp/pxe/rhcos/rhcos-live-kernel-x86_64 initrd=main coreos.live.rootfs_url=http://192.168.100.10:8080/ocp/pxe/rhcos/rhcos-live-rootfs.x86_64.img ignition.firstboot ignition.platform.id=metal
     initrd --name main http://192.168.100.10:8080/ocp/pxe/rhcos/rhcos-live-initramfs.x86_64.img
     boot
     ```

   - Dosya adları `print-stream-json` çıktısındaki adlarla değiştirilmelidir (yukarıdakiler örnek, doğrulanmalı). `coreos.inst.*` parametreleri **verilmez**; bunlar kurulum yapar.
   - Kanıt: konsolda canlı ortama oturum açma (otomatik giriş veya `core` kabuğu).
2. **ISO ↔ PXE karşılaştırması:**

   | | ISO (LAB-18-08) | PXE (LAB-18-05 uzantısı) |
   |---|---|---|
   | Dosyalar | Tek `agent.x86_64.iso` | `vmlinuz`, `initrd.img`, `rootfs.img`, `.ipxe` |
   | Ulaştırma | Sanal medya / USB / `virt-install --cdrom` | DHCP + TFTP + HTTP |
   | Ek yapılandırma | Yok | `bootArtifactsBaseURL`, dnsmasq `dhcp-boot` |
   | DHCP gereği | Yok (statik ağ olabilir) | Var (en azından açılış için) |
   | Ölçek | Makine başına medya bağlama | Çok makinede daha hızlı |
   | Sır | ISO sırdır | `boot-artifacts/` sırdır; HTTP'de açıkta durur |

3. **DHCP seçenekleri:**

   | Seçenek | Anlam | Bu labdaki karşılık |
   |---|---|---|
   | 3 | Router (ağ geçidi) | `option:router,192.168.100.1` |
   | 6 | DNS sunucuları | `option:dns-server,192.168.100.10` |
   | 12 | Host adı | `dhcp-host=…,master0,…` |
   | 15 | Alan adı | `option:domain-name,ocp.lab.example.com` |
   | 42 | NTP sunucuları | `option:ntp-server,192.168.100.10` |
   | 66 | TFTP sunucu adı (next-server) | dnsmasq'ın kendisi (`enable-tftp`) |
   | 67 | Açılış dosyası adı | `dhcp-boot=…undionly.kpxe` / `ipxe-snponly-x86_64.efi` / iPXE URL'si |
   | 93 | İstemci mimarisi | `dhcp-match=set:efi64,option:client-arch,7/9` |
   | 175 | iPXE (istemcinin iPXE olduğunu belirtir) | `dhcp-match=set:ipxe,175` |

   Ağ ekibine verilecekler: MAC → IP → ad rezervasyon listesi; ağ geçidi, DNS, NTP; next-server ve mimariye göre açılış dosyası; iPXE zincir URL'si; kira süresi; VIP'lerin ve statik adreslerin DHCP havuzundan **hariç** tutulması.

## 8. LAB-18-06 — Challenge

1. **Betiğin yakalamadığı hata:** Model örnekler:
   - (a) Güvenlik duvarının yanlış bölgede denetlenmesi artık bir kör nokta **değildir**: 2026-12-08 VM provasından sonra betikler bölgeyi makine ağının kaynak bağlamasından, sonra helper adresini taşıyan arayüzden bulur ve `libvirt` bölgesindeki `reject` kuralını tanır. Kalan kör nokta: betik helper'ın **kendisinden** ölçer; makine ağıyla helper arasındaki bir ara güvenlik duvarı veya VLAN kuralı (ENV-08) görünmez. Öneri: denetimin bir node adresinden (veya ağ ad alanından) tekrarlanması.
   - (b) Bölge dosyasının değiştirilip seri artırılmadan ve `rndc reload` yapılmadan bırakılması: named eski veriyi yayınlamaya devam eder, betik de yayınlanan veriyi ölçtüğü için `PASS` verir; ama bir sonraki `reload` veya yeniden başlatmada beklenmeyen bir değişiklik devreye girer. Öneri: `named-checkzone` çıktısındaki seriyi `dig SOA` ile karşılaştıran bir denetim. (Not: Yanlış ada işaret eden PTR bir kör nokta **değildir**; `verify-dns.sh` `check_ptr` ile PTR yanıtını beklenen adla karşılaştırır ve `FAIL` verir. Öğrenci bunu önerirse, betiği okuyup kendisinin doğrulamasını isteyin.)
   - (c) Saat farkı: betik helper'ın NTP **yanıt verdiğini** ölçer, helper'ın saatinin **doğru** olduğunu ölçmez (LAB-18-13 Kart 3A).

   Öneri (c için): helper saatini dış bir HTTPS `Date` başlığı veya ikinci bir NTP referansıyla karşılaştıran ve eşiği aşınca `WARN` veren bir denetim. Bu öneriler `scripts/m18` geliştirmesine geri beslenir.
2. **`--topology compact` / `--variant vip`:**
   - `compact`: DNS bölümü worker kayıtlarını aramaz.
   - `vip`: yük dengeleyici denetimleri atlanır (yardım metni: "the helper load balancer is not used, LB checks are skipped"); `api`/`apps` beklenen adresleri VIP'lerdir.
   - `--check-free-ips` VIP'leri ping'ler: kurulumdan **önce** bir VIP yanıt veriyorsa o adres başka bir cihazdadır. Kurulumdan sonra keepalived aynı adresi alınca adres çakışması API'yi veya Ingress'i rastgele keser.
3. **`--offline`:** Genel bir adın (`quay.io`) helper DNS'i üzerinden özyinelemeli çözümü denetimini atlar. Bağlantısız sahada ek servis mirror registry'dir (ve imaj eşlemesi). Betik registry'yi denetlemez (LAB-18-15).

   Lab metni bağlantısız konunun işlendiği yeri LAB-18-15 ve README §5.12 olarak gösterir (M17 AWS kurulumudur).

## 9. LAB-18-07 — Challenge

1. **Manifest'lerin içi** (dosya adları doğrulanmalı; LAB-18-08 Adım 4 ile aynı liste):

   | Bilgi | Beklenen dosya (`cluster-manifests/`) |
   |---|---|
   | NMState bloğu (statik ağ) | `nmstateconfig.yaml` (`kind: NMStateConfig`, host başına bir belge) |
   | Cluster adı ve temel alan | `cluster-deployment.yaml` (`clusterName`, `baseDomain`) |
   | Control plane / worker sayısı, platform | `agent-cluster-install.yaml` |
   | Release image | `cluster-image-set.yaml` |
   | Pull secret | `pull-secret.yaml` (**sır**) |
   | `rendezvousIP` | Bu manifest'lerde beklenmez; `agent-config.yaml`'da kalır ve ISO'ya ayrıca gömülür (doğrulanmalı) |

   Puanlanan: tablonun gözleme dayanması (`grep` ile alan adları, `cat` olmadan) ve geçici dizinin `shred` ile silinmesi.
2. **Bozuk `macAddress`:** ISO büyük olasılıkla üretilir. Biçimsel olarak geçerli bir MAC, kurulum programı için hata değildir; geçersiz biçim (ör. `52:54:00:00:64:3G`) ise doğrulamada reddedilir (davranış doğrulanmalı). Açılışta makinenin MAC'i hiçbir host kaydıyla eşleşmez. Sonuç olarak statik IP (NMState) uygulanmaz: SNO'da DHCP de yoksa makine adres alamaz, rendezvous IP'si (`192.168.100.30`) hiçbir makinede olmaz ve kurulum başlamaz. Teşhis: konsolda `ip -br addr` (IP yok), `sudo virsh domiflist <vm>` ↔ yedekteki `macAddress`, `wait-for bootstrap-complete` çıktısının ilerlememesi. Düzeltme: MAC'i düzeltip ISO'yu yeniden üretmek veya VM'in MAC'ini plana uydurmak.
3. **`agent-gather` provası:** `tar tf agent-gather.tar.xz` ile listelenir. Sır içerebilecekler şunlardır: Assisted Service veritabanı dökümü veya yapılandırma dosyaları, kurulum manifest'leri, ağ yapılandırmaları (NMState), journal günlükleri (komut satırlarında token geçebilir). Pull secret'ın arşivde olup olmadığı **doğrulanmalı**. Arşiv destek kaydına eklenmeden önce kontrol edilir; repoya ve `evidence/` dizinine konmaz (yalnızca dosya **listesi**, temizlenmiş olarak, kanıt olabilir).
4. **Minimal ISO:** `minimalISO: true` ile üretilen ISO rootfs image'ını içermez, nereden indirileceği bilgisini taşır; bu yüzden belirgin biçimde küçüktür (boyutlar ölçülerek yazılır). Açılışta rootfs `bootArtifactsBaseURL` adresinden indirilir. Bu adres verilmezse kurulum programı internete erişilebilen varsayılan bir adres gömer (resmî doküman, `agent-configuration-parameters.adoc`). Bağlantısız sahada bu varsayılan adrese erişilemez. Ya tam ISO kullanılır ya da rootfs iç ağdaki bir HTTP sunucusuna (helper, `/var/www/html/ocp/…`) konup `bootArtifactsBaseURL` ile gösterilir.

## 10. LAB-18-08 — Challenge

1. **Rendezvous kanıtı:** `oc get nodes --sort-by=.metadata.creationTimestamp -o custom-columns=NAME:.metadata.name,CREATED:.metadata.creationTimestamp`. `master0` en son oluşturulan control plane node'u olarak görünür, çünkü rendezvous host en son yeniden başlar ve kaydolur. Bu kanıt "tutarlı"dır ama "kesin" değildir: yavaş açılan başka bir master da geç kaydolabilir. Kesin kanıt kurulum dizinindeki `rendezvousIP` dosyası, `agent-config.yaml` yedeği veya `agent-gather` / kurulum günlükleridir.
2. **Kurulum kaydı:** Rubrik bölüm 3'e göre değerlendirilir. İyi bir kayıtta her karar için bir gerekçe bulunur:
   - V2: kurumsal LB yok, lab ağı;
   - `/dev/vda` (ENV-07) veya `by-path` (ENV-08);
   - NTP: helper.

   Ayrıca gerçek zaman damgalarıyla bir zaman çizelgesi ve "sorun → kök neden → çözüm" tablosu olur.
3. **V1 ile yeniden kurulum:** VIP'leri `platform: baremetal` cluster'larında keepalived taşır. Statik Pod'lar `openshift-kni-infra` namespace'inde çalışır (doğrulanmalı). Bulma yolları:
   - `oc get pods -n openshift-kni-infra -o wide | grep keepalived`;
   - her node'da `oc debug node/<ad> -- chroot /host ip -br addr | grep -E '192\.168\.100\.(5|7)'`.

   API VIP genellikle bir control plane node'unda, Ingress VIP router çalışan bir node'dadır.

## 11. LAB-18-09 — Challenge

1. **Compact'a worker eklemek:**
   - `mastersSchedulable` kendiliğinden değişmez; `true` kalır.
   - Varsayılan Ingress Controller router Pod'larını `node-role.kubernetes.io/worker` etiketli node'lara yerleştirir. Compact'ta master'lar da bu etikete sahiptir, yeni worker'lar da. Router Pod'ları yeniden zamanlanırsa yeni worker'lara geçebilir ya da master'larda kalabilir; davranış öngörülemez (doğrulanmalı).
   - Doğru yaklaşım: Ingress Controller'ın `nodePlacement` ayarıyla router'ları belirli node'lara sabitlemek ve HAProxy Ingress havuzunu **tam bu node'larla** eşleştirmek. Geçiş döneminde havuza hem master'lar hem worker'lar yazılabilir; sağlık kontrolü router'ı olmayan node'u `DOWN` gösterir.
   - İş yükünü master'lardan çekmek için `oc edit scheduler cluster` ile `mastersSchedulable: false` yapılabilir.
2. **Kaynak hesabı (model yaklaşım):**
   - Compact'ta bir node kaybında uygulama **iki** node'a sığmalıdır. Uygulama başına 12 vCPU / 32 GiB ise iki node'un her biri 6 vCPU / 16 GiB uygulama yükü taşır.
   - Her node'a resmî asgari control plane (4 vCPU / 16 GB) eklenir. Kurulum ve platform bileşenleri asgarinin üstünde tüketir; bunun için pay bırakın (ölçülmedi; yüzde 25–50 gibi bir pay varsayım olarak yazılır).
   - Başlangıç önerisi: node başına en az 16 vCPU / 64 GiB, ölçümle doğrulanacak.

   Puanlanan şey sayının kendisi değil, N-1 mantığı ve varsayımların açıkça yazılmasıdır.
3. **Şablon değişkenleri:**
   - cluster adı, temel alan;
   - makine ağı, ağ geçidi, DNS sunucusu;
   - `control_plane_count`, `worker_count` (0 ise compact);
   - host listesi (ad, rol, MAC, arayüz, IP, kök disk ipucu);
   - `rendezvous_ip`;
   - ağ varyantı (`none` + LB adresleri / `baremetal` + VIP'ler);
   - NTP kaynakları, sürüm.

   Topoloji (compact / 3+N) `worker_count` değerinden türetilir; HAProxy Ingress havuzu da aynı değişkenden üretilir.

## 12. LAB-18-10 — Challenge

1. **Yetersiz host:**
   - Konsol, host'u `insufficient` durumunda gösterir. Bellek doğrulaması başarısızdır ve rol için gereken belleği (worker varsayılanı 8 GiB) ve bulunanı yazar. İletinin metni doğrulanmalı.
   - ABI'de aynı doğrulamayı rendezvous host'taki Assisted Service yapar. `wait-for bootstrap-complete` günlüğünde host doğrulama iletisi görünür ve kurulum "Cluster is not ready for install. Check validations" durumunda bekler. Ayrıntı `agent-gather` arşivindedir.
2. **Yöntem önerisi:** Rubrik bölüm 5 ile değerlendirilir. İyi bir öneri şunları içerir:
   - internete açık veri merkezinde Assisted (hız, görsel doğrulama);
   - kapalı veya kısıtlı veri merkezinde ABI;
   - her biri için bir kabul edilen risk (Assisted: bulut bağımlılığı ve discovery ISO bağlantısının sır olması; ABI: dosya disiplini);
   - geçiş koşulu ("internet kaldırılırsa ABI'ye geçilir; dosyalar zaten hazır").
3. **Kurum içi Assisted:** multicluster engine Operator ve Infrastructure Operator (Central Infrastructure Management) üzerinde çalışan Assisted Service.
   - *Çözdüğü sorun:* İnternet ve SaaS bağımlılığını kaldırır; bağlantısız sahada Assisted deneyimi ve çok cluster yönetimi.
   - *Yeni ön koşullar:* Önce bir yönetim (hub) cluster'ı; servis için kalıcı depolama; bağlantısızsa imaj aynalama; ek abonelik koşulları (doğrulanmalı).

## 13. LAB-18-11 — Challenge

1. **Devir provası:** Değerlendirme rubrik bölüm 6'ya göredir. Arkadaşın takıldığı tipik yerler:
   - kubeconfig'in nereden alınacağı;
   - konsol adresinin yazılmamış olması;
   - ilk hafta maddesinin sahibinin belirtilmemiş olması.
2. **Sunucu CSR'ı otomatik onay tasarımı (sözde kod):**

   ```text
   for csr in pending CSRs:
     if csr.spec.signerName == "kubernetes.io/kubelet-serving":
       name = strip_prefix(csr.spec.username, "system:node:")      # who sent it
       require "system:nodes" in csr.spec.groups                    # which group
       req  = decode_pem(csr.spec.request)
       require req.subject.CN == "system:node:" + name and req.subject.O == "system:nodes"
       require node_exists(name)                                    # node already joined (client cert issued)
       require req.SAN.dns  subset_of { name, inventory[name].fqdn }
       require req.SAN.ip   subset_of { inventory[name].ip }        # inventory / DNS A record, not the CSR itself
       approve(csr); log(csr, "approved")
     else if csr.spec.signerName == "kubernetes.io/kube-apiserver-client-kubelet":
       require csr.spec.username == "system:serviceaccount:openshift-machine-config-operator:node-bootstrapper"
       require CN name in inventory.expected_new_nodes and not node_exists(name)
       approve(csr); log(...)
     otherwise: leave pending, alert a human
   ```

   "Hepsini onayla" yöntemi isteği gönderenin kimliğini ve adını hiç denetlemez; ağa giren herhangi bir makine node olabilir. Tasarım, kimliği isteğin **dışındaki** bir kaynakla (envanter, DNS) karşılaştırır.
3. **OpenShift Local:** Beklenen `FAIL` kaynakları şunlardır:
   - tek node (`--masters 1 --workers 0` ile eşleşir, ama HA kontrolleri olabilir);
   - izleme ve bazı Operator'ların kapalı olması (`ClusterVersion` override'ları);
   - `platform` türü `None`;
   - Image Registry durumu.

   Her `FAIL` "kurulum değil, önceden kurulmuş görüntü" farkıyla açıklanmalıdır (LAB-16-05 kanıt tablosu). Hangi satırların `FAIL` vereceği betik çıktısıyla doğrulanmalı.

## 14. LAB-18-12 — Challenge

1. **İki node, tek ISO:** `nodes-config.yaml`'daki her host kaydı, MAC adresiyle (`interfaces[].macAddress`) eşleştirilir. ISO aynıdır; açılan makine kendi MAC'ine uyan kaydın adını, IP'sini ve kök diskini alır. İzleme: `oc adm node-image monitor --ip-addresses 192.168.100.23,192.168.100.24` (virgüllü liste; doğrulanmalı). Altyapı her iki node için ayrı ayrı hazırlanır (A + PTR, LB havuzu).
2. **Beklenmeyen CSR (`system:node:worker9`):**
   - Kontrol: `oc get csr <ad> -o jsonpath='{.spec.username}{"\n"}{.spec.groups}{"\n"}'` (istek sahibi: node-bootstrapper mı, başka bir kimlik mi?); `oc get csr <ad> -o jsonpath='{.spec.request}' | base64 -d | openssl req -noout -subject` (CN `system:node:worker9`); envanterde, DNS'te ve DHCP/ARP kayıtlarında `worker9` var mı?
   - Karar: envanterde yoksa **reddet**: `oc adm certificate deny <ad>`.
   - Araştırma: node ISO'su veya bootstrap kimlik bilgisi kimin elinde? ISO paylaşılmış mı? Kim üretti?
   - Kayıt: olay kaydına zaman, CSR adı, istek sahibi, alınan karar ve takip işi (ISO'ların silinmesi, gerekiyorsa kimlik bilgisinin yenilenmesi; doğrulanmalı).
3. **Altyapı kontrol listesi:**
   - IP rezervasyonu;
   - DNS A + PTR (+ seri);
   - LB havuzları (router alacaksa);
   - güvenlik duvarı (node'lar arası portlar, helper'a erişim);
   - izleme ve uyarı hedefleri;
   - envanter/CMDB (Machine nesnesi oluşmaz);
   - kapasite planı ve lisans/abonelik sayımı;
   - yedekleme kapsamı;
   - BMC kaydı.

   Otomasyona uygun olanlar (M27): DNS, LB, envanter, `nodes-config.yaml` üretimi. İnsan onayında kalması gerekenler: CSR onayı (denetimli otomasyon dışında), kapasite kararı.

## 15. LAB-18-13 — Kart teşhisleri, Bölüm B ve challenge

### Bölüm A — Kart teşhisleri

**Kart 1 — Yanlış PTR.**

- *Belirti:* `verify-dns.sh` → `FAIL PTR 192.168.100.12: got master2… (expected master1…)`.
- *Kanıt:* `dig +short -x 192.168.100.12 @192.168.100.10`; `sudo grep -n '^12' /var/named/100.168.192.in-addr.arpa.zone`; `dig SOA 100.168.192.in-addr.arpa @192.168.100.10 +short` (kartın bir artırdığı seri; düzeltmede yine bir artırılır).
- *Düzeltme:* satırı `12 IN PTR master1.ocp.lab.example.com.` yapın, seriyi güncel değerin bir fazlasına yükseltin (`OLD + 1`, LAB-18-06 Adım 4 yöntemi), `named-checkzone`, `rndc reload`.
- *Neden önemli:* yanlış veya yinelenen node adı, CSR adı uyuşmazlığı.
- *Sık hata:* seriyi yükseltmemek (değişiklik yayınlanmaz) veya yedekten dönmek (kural 3).

**Kart 2A — 22623 runtime'dan kaldırılmış.**

- *Belirti:* `--local` bölümünde `FAIL firewalld: 22623/tcp not open …`. Helper'ın kendisinden yapılan uzak kontrol `PASS` verebilir.
- *Kanıt:* `sudo firewall-cmd --list-ports` (22623 yok) ↔ `sudo firewall-cmd --permanent --list-ports` (var).
- *Düzeltme:* `sudo firewall-cmd --add-port=22623/tcp` veya kalıcı yapılandırma doğru olduğu için `sudo firewall-cmd --reload`. İkisi de kabul edilir; öğrenci farkı açıklamalıdır.
- *Ders:* runtime ↔ permanent sapması. Gece yapılan "geçici" değişiklik bir sonraki yeniden yüklemeye kadar yaşar.

**Kart 2B — `haproxy_connect_any` kapalı.**

- *Belirti:* `haproxy.service` etkin değil ve/veya `FAIL SELinux boolean haproxy_connect_any is off`.
- *Kanıt:* `getsebool haproxy_connect_any`; `journalctl -u haproxy -n 20` (bind hatası); `sudo ausearch -m avc -ts recent -c haproxy`.
- *Düzeltme:* `sudo setsebool -P haproxy_connect_any=1 && sudo systemctl restart haproxy`.
- *Kabul edilmez:* `setenforce 0`. Bu çözüm rubrikte "Yetersiz" sayılır ve bireysel geri bildirim gerektirir.

**Kart 3A — Saat kaymış, chronyd durmuş (ayrılmış helper).**

- *Belirti:* `FAIL chronyd.service is not active`, `FAIL no NTP answer …`.
- *Kanıt:* `date -u` ile `curl -sI https://quay.io | grep -i '^date:'` arasında ~15 dakika fark; `timedatectl` (NTP service inactive).
- *Düzeltme:* `sudo systemctl start chronyd`, `sudo chronyc makestep`, `chronyc tracking`.
- *Ders:* "NTP yanıt veriyor" ile "saat doğru" farklı şeylerdir. Helper saati yanlışsa node'lara yanlış saat dağıtır ve `x509 … not yet valid` hataları gelir.

**Kart 3B — `allow` satırı yorumda.**

- *Belirti:* `FAIL /etc/chrony.conf has no 'allow' line …`.
- *Kanıt:* `grep -n allow /etc/chrony.conf`; `sudo chronyc clients` boş; servis `active`.
- *Düzeltme:* yorumu kaldırıp `systemctl restart chronyd`.
- *Ders:* çalışan servis ≠ hizmet veren servis.

### Bölüm B — Yanıtlar

**B1 — Bootstrap zaman aşımı, release image denetimi kırmızı.**

- *Kök neden:* Helper'ın DNS özyinelemesi bozuk (`quay.io` için `SERVFAIL`). İç kayıtlar çözülüyor ama node'lar release image'ını çekemiyor.
- *İlk iki komut:* `dig quay.io @192.168.100.10` ve `dig quay.io @<UPSTREAM_DNS>` (üst çözücü yanıt veriyor mu?); ardından `sudo journalctl -u named -n 50` ve `named.conf`'taki `forwarders`.
- *Düzeltme:* `forwarders` adresini veya helper'ın üst çözücüye erişimini (yol, güvenlik duvarı) düzeltin; `rndc flush`; node konsolunda release image denetiminin yeşile dönmesini bekleyin. Kurulum zaman aşımına uğradıysa ISO ile yeniden başlatma gerekebilir.

**B2 — master2 hiç kaydolmuyor.**

- *Kök neden:* VM'in MAC'i (`52:54:00:00:64:31`) ile `agent-config.yaml` kaydı (`52:54:00:00:64:13`) uyuşmuyor; `13` ↔ `31` yazım hatası. Host eşleşmediği için master2 kimliğini ve statik ağını alamıyor.
- *İlk iki komut:* `sudo virsh domiflist ocp-master2`; `grep -A6 'hostname: master2' ~/ocp-install/backup/agent-config.yaml`. Ek olarak master2 konsolunda `ip -br addr` (IP yok veya beklenmeyen).
- *Düzeltme:* En az yıkıcı yol VM'in MAC'ini plana uydurmaktır (VM kapalıyken `virsh edit ocp-master2` veya arayüzü doğru MAC'le yeniden ekleme), çünkü ISO ve plan doğru. Plan yanlışsa `agent-config.yaml` düzeltilir, ISO yeniden üretilir ve **bütün** makineler yeniden açılır. ENV-08'de MAC donanımdan gelir; değişen plandır.

**B3 — Sertifika henüz geçerli değil.**

- *Kök neden:* Helper'da chronyd çalışmıyor; worker0'ın tek NTP kaynağına ulaşılamıyor (`Reach 0`). Node'un saati sertifika başlangıcından ~1 sa 45 dk geride.
- *İlk iki komut:* helper'da `systemctl status chronyd` ve `chronyc tracking`; worker0'da `chronyc sources` ve `timedatectl`.
- *Düzeltme:* helper'da `sudo systemctl enable --now chronyd` (neden durduğunu `journalctl -u chronyd` ile bulun). Node chrony'si kaynağa ulaşınca saati düzeltir (`makestep` davranışı node yapılandırmasına bağlı; doğrulanmalı). Ardından kubelet'in yeniden denediğini ve gerekiyorsa bekleyen CSR'ları kontrol edin. Node saatini elle değiştirmek çözüm değildir.

**B4 — worker2 NotReady, 6 bekleyen CSR.**

- *Kök neden:* İkinci gün işlemiyle eklenen worker2'nin CSR'ları onaylanmamış. Client CSR'lar süresi dolunca yeniden gönderildiği için sayı birikmiş. Çıktıdaki `master0`'ın `AGE` değerinin daha küçük olması, rendezvous host'un en son katılmasıyla tutarlıdır (LAB-18-08 Challenge 1).
- *İlk iki komut:* `oc get csr -o custom-columns=NAME:.metadata.name,SIGNER:.spec.signerName,USER:.spec.username,COND:.status.conditions[0].type`; bir isteğin CN'si (`… | base64 -d | openssl req -noout -subject`).
- *Düzeltme:* worker2'ye ait olduklarını doğruladıktan sonra önce client CSR'ları, sonra (birkaç dakika içinde gelen) serving CSR'ları onaylayın. Eski, yinelenen client CSR'ları onaylamak gerekmez; güncel olanlar yeterlidir (davranış doğrulanmalı). Önleme: ikinci gün işleminde "CSR onayı" adımı tamamlanmadan işi bırakmamak; devir kaydına yazmak.

**B5 — Hangi günlük, ne zaman?**

1. `wait-for bootstrap-complete` hata veriyor veya ilerlemiyor: komutu `--log-level=debug` ile çalıştırın. Ardından rendezvous host'tan `ssh core@<rendezvous-ip> agent-gather -O > agent-gather.tar.xz`.
2. Host'lar kaydolmadı: aynı `agent-gather` (rendezvous host'un gördüğü host'lar ve doğrulamalar). Ayrıca kaydolmayan host'un konsolu (TUI, `ip -br addr`, MAC).
3. Bootstrap bitti, `install-complete` hata verdi: `oc adm must-gather` (kurulum dizinindeki kubeconfig ile). Kurulum günlüğü: `.openshift_install.log` (sırdır; bkz. madde 4).
4. Destek kaydına **eklenmeyecekler:** `auth/` dizini (`kubeconfig`, `kubeadmin-password`); maskelenmemiş `.openshift_install.log` (`wait-for install-complete` `kubeadmin` parolasını buraya açık metin yazar; yalnızca `sed -E 's/(password: )"[^"]*"/\1"<REDACTED>"/'` ile maskelenmiş kopya); pull secret ve doldurulmuş `install-config.yaml` (veya yedeği); agent ISO'su; SSH özel anahtarı. "Kurulum dizini `auth/` hariç" yanıtı **eksiktir**: log dosyası parolayı taşır. Arşivleri eklemeden önce içlerinde sır olmadığını kontrol edin.

### Challenge

1. **Dördüncü kart:** Puanlanan şey kartın geri alınabilir olması, güvenlik kontrolünü kapatmaması ve "beklenen belirti"nin doğru öngörülmesidir. Örnek "`*.apps` joker kaydı silindi":
   - *Uygula:* joker satırını yoruma al + seri + `rndc reload`.
   - *Belirti:* `verify-dns.sh` `FAIL A *.apps…`; cluster varsa konsol açılmaz ama `oc` çalışır.
   - *Geri al:* satırı aç + seri.
2. **Ön kontrolün kör noktaları:**
   - (a) Helper ile node'lar arasındaki ara güvenlik duvarı veya VLAN hatası. Betik helper'dan ölçer. *Fikir:* node ağındaki bir test makinesinden (ya da agent konsolundan) bağlantı testi.
   - (b) Helper saati yanlış ama NTP yanıt veriyor. *Fikir:* dış referansla saat karşılaştırması.
   - (c) MAC planı ile gerçek donanımın uyuşmaması. *Fikir:* BMC/`virsh` envanterini `agent-config.yaml` ile karşılaştıran bir kontrol.
   - (d) Disk gecikmesi (etcd). *Fikir:* `fio` ölçümü.
   - (e) MTU uyuşmazlığı. *Fikir:* `ping -M do -s <boyut>`.
3. **Runbook taslağı (RB-001 girdisi):**
   - *Belirti sınıfları:* zaman aşımı, host kaydolmuyor, x509, Console açılmıyor.
   - *İlk üç komut:* `preflight-baremetal.sh … | diff baseline`, `wait-for … --log-level=debug`, node konsolu/TUI.
   - *Karar ağacı:* ad → zaman → LB → güvenlik duvarı/SELinux → node ağı → disk.
   - *Toplanacak günlükler:* `agent-gather`, `must-gather`, `.openshift_install.log`.
   - *Eklenmeyecekler:* B5 madde 4.

## 16. LAB-18-14 — Challenge

1. **UPI compact:**
   - *Adım 3:* `mastersSchedulable` **`true` bırakılır** (dokümandaki "üç node'lu cluster'da bu adımı atlayın" uyarısı).
   - *Adım 7:* HAProxy Ingress havuzları master0–2'ye çevrilir (LAB-18-09 `sed`); bootstrap satırları yine açılır.
   - *Adım 11:* Worker yoktur. Kurulum sırasında master'ların CSR'larının durumu kontrol edilir (master'lar bootstrap sırasında katılır). Bekleyen CSR kalmamalıdır; varsa aynı inceleme ve onay kuralları uygulanır.
2. **`worker.ign` neden küçük:**
   - `master.ign` ve `worker.ign` işaretçi yapılandırmalardır: yalnızca `api-int…:22623` adresini ve Machine Config Server'a güvenmek için bir CA sertifikası taşırlar. Asıl yapılandırma kurulum anında cluster'dan alınır.
   - `bootstrap.ign` geçici kontrol düzleminin bütün dosyalarını, CA anahtarlarını ve geçici kubeconfig'leri taşır; bu yüzden büyüktür. 24 saat kuralı esas olarak bu dosyadaki kısa ömürlü sertifikalar içindir.
   - Bir ay sonra worker eklemek için:
     - (a) `oc extract -n openshift-machine-api secret/worker-user-data-managed --keys=userData --to=- > worker.ign` ile cluster'dan güncel işaretçi + `coreos-installer`;
     - (b) `oc adm node-image create` (LAB-18-12);
     - (c) Assisted ikinci gün.

     Model tercih (b) veya (a)'dır: güncel bilgi cluster'dan gelir ve eski bir dosyayı saklamak gerekmez.
3. **Müşteriye öneri:** İyi bir öneri ABI'yi önerir ve şu kanıtları kullanır:
   - ön kontrol yok ↔ var;
   - Ignition dosyalarının HTTP'de açıkta durması;
   - elle CSR onayı;
   - bootstrap makinesi ve LB değişikliği.

   UPI'nin hâlâ mantıklı olabileceği durumlar: ABI'nin desteklemediği bir platform/donanım birleşimi; müşterinin mevcut PXE/Ignition otomasyonu ve bu konuda deneyimli ekibi; özel disk bölümlendirme ihtiyaçları (doğrulanmalı).

## 17. LAB-18-15 — Challenge

1. **İçeri taşıma listesi:**

   | Öğe | Sır mı? | Not |
   |---|---|---|
   | `oc`, `openshift-install` (hedef sürüm) | Hayır | Sürüm numarası listeye yazılır |
   | `oc-mirror` ikilisi | Hayır | **Diske adımında kullanılan ikilinin aynısı**; özetini (`sha256sum`) listeye yazın ve içeride doğrulayın |
   | `mirror-registry` + `image-archive.tar` | Hayır | Sürüm 3.0+ (3.0.0 Teknoloji Önizlemesi; üretimde GA 2.0.x hattı ve onun bayrakları) |
   | `mirror_*.tar` arşiv(ler)i | Hayır (imaj içeriği) | Boyutu ve özetleri listeye yazılır |
   | `isc-*.yaml` ve özete sabitlenmiş `ImageSetConfiguration` | Hayır | `working-dir` içinden |
   | Pull secret / `auth.json` | **Evet** | İçeride gerekmez (d2m registry kimliğiyle yapılır); taşınmaz |
   | `install-config.yaml`, `agent-config.yaml` (yer tutuculu) | Hayır (doldurulana kadar) | İçeride doldurulur |
   | Mirror registry CA sertifikası | Hayır | `additionalTrustBundle` için |

   Sürüm uyumu: ikilinin özeti hem dışarıda hem içeride listeyle karşılaştırılır; tek bir "taşıma paketi" dizini kullanılır.
2. **Operator ekleme:** `mirror.operators` altında katalog `registry.redhat.io/redhat/redhat-operator-index:v5.0` (4.22 için `v4.22`), paket `kubernetes-nmstate-operator` ve varsayılan kanalı. Varsayılan kanal `oc mirror list operators --catalog=registry.redhat.io/redhat/redhat-operator-index:v5.0 --package=kubernetes-nmstate-operator --v2` ile bulunur (resmî doküman). `mapping.txt` satır sayısı artışı ölçülerek yazılır; tahmin edilmez.
3. **İki alan birlikte:** Installer doğrulaması hata verir: "cannot set imageContentSources and imageDigestSources at the same time" (`pkg/types/validation/installconfig.go`, `release-5.0`). `imageDigestSources` tutulur; `imageContentSources` kaynak kodunda kullanımdan kaldırılmıştır ("The field is deprecated. Please use imageDigestSources.", `pkg/types/installconfig.go`). İki alanın yapısı aynıdır (`mirrors`, `source`). Değerler `idms-oc-mirror.yaml` içindeki **bütün** `imageDigestMirrors` girdilerinden kopyalanır. Dokümanın bare metal bölümü (yalnızca 5.0 dalındaki v2 notu; 4.22 dalında bu not yoktur) hâlâ `imageContentSources` adını kullanır; bu tutarsızlık LAB-18-15'te not edilmiştir.
