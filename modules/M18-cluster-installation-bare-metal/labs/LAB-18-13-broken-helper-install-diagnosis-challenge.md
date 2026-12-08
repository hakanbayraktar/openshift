# LAB-18-13 — Challenge: Bozuk Helper ve Kurulum Teşhisi

Bu challenge labı iki bölümdür. **Bölüm A**'da (uygulamalı) eşinizin helper'ınıza gizlice kurduğu üç arızayı (yanlış PTR kaydı, kapalı yük dengeleyici kapısı, saat sorunu) yalnızca belirtilerden yola çıkarak, katman katman teşhis eder, en az yıkıcı yolla düzeltir ve her biri için bir teşhis notu yazarsınız. **Bölüm B**'de (kâğıt üzerinde) başarısız kurulumlardan alınmış günlük parçalarını okuyup kök nedeni bulur ve Agent-based kurulumun resmî log toplama akışını uygularsınız.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 |
| **Süre** | ~60 dk (Bölüm A ~35 dk, Bölüm B ~25 dk) |
| **Uyumlu ortamlar** | RHEL 10 helper (kursta kendi `crc-host` VM'iniz veya ENV-07/ENV-08 helper'ı) + kayıtlı kanıt |
| **Gerekli yetki** | Helper'da `sudo` (arıza kurma ve düzeltme); cluster gerekmez |
| **Öğrenci başına ortam** | Kendi helper'ı. Sınıfta ikili çalışma: herkes eşinin helper'ına bir kart kurar, eş teşhis eder |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti, Bölüm A (2026-12-08) |

> **Not — Prova durumu:** Bölüm A cluster gerektirmez; helper labları (LAB-18-02..06) tamamlanmış bir RHEL 10 makinesinde yapılabilir. Kart 1, 2A, 2B ve 3B ile `api-int` ve `backend` arızaları 2026-12-08'de kursun RHEL 10.3 prova VM'inde (`crc-host`) hem elle hem `break-helper.sh` ile uygulandı ve geri alındı; aşağıda **Gerçek çıktı** etiketli bloklar o provadan alınmış, temizlenmiş çıktılardır. Kart 3A (saat) `crc-host`'ta bilerek uygulanmadı; belirtisi örnektir. Bölüm B'deki günlük parçaları örnektir; sahibinin gerçek kurulum kanıtı (`evidence/`) geldiğinde onlarla değiştirilecektir.

> **Uyarı — Yalnızca kendi lab helper'ınızda:** Kartlar bir sistemi kasıtlı olarak bozar. Yalnızca kendi lab helper'ınızda, aşağıdaki **yedek alma** ve **geri alma** adımlarıyla uygulayın. Hiçbir kartta SELinux'u veya güvenlik duvarını kapatmayın; düzeltme olarak da kapatmayın. Kart 3A helper'ın saatini değiştirir: yalnızca **ayrılmış** bir helper sanal makinesinde (ENV-07/ENV-08) ve üzerinde başka bir cluster çalışmıyorken kullanın. Helper'ınız aynı zamanda OpenShift Local çalıştıran `crc-host` ise Kart 3B'yi kullanın.

## Amaç

Bu lab sonunda:

- Bir kurulum öncesi arızayı ön kontrol betikleriyle **ölçebilecek** ve katman sırasıyla (servis → DNS → yük dengeleyici → saat) **sorun giderebileceksiniz**.
- Belirtiden kök nedene giden kanıt zincirini bir teşhis notunda **yazabileceksiniz**.
- Yıkıcı veya güvenlik kontrolünü kapatan "çözümler" yerine en az yıkıcı düzeltmeyi **seçebileceksiniz**.
- Başarısız bir Agent-based kurulumun günlüklerinden kök nedeni **çıkarabilecek** ve resmî log toplama adımlarını (`agent-gather`, `must-gather`) **uygulayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** challenge (teşhis rehbersiz; kart kurulumu rehberli)
- **Dağılım:** Hazırlık ~5 dk · Kart 1 ~8 dk · Kart 2 ~8 dk · Kart 3 ~8 dk · Teşhis notları ~6 dk · Bölüm B ~25 dk
- Süreler tahminidir.

## Ön Koşullar

- [ ] LAB-18-02, 03, 04 ve 06 tamamlandı; helper sağlıklı: `preflight-baremetal.sh --local` sıfır hata.
- [ ] Ders notunun 5.12 bölümü (kurulum teşhisi) ve 11. bölümdeki tablo okundu.
- [ ] Kurs reposu helper'da `~/openshift` altında.
- [ ] (Bölüm B) LAB-18-08 okundu.

**Hazırlık — sağlıklı durumun kaydı ve yedekler:**

```bash
REPO=~/openshift
mkdir -p ~/m18/lab-18-13
sudo "$REPO/scripts/m18/preflight-baremetal.sh" --topology ha --variant haproxy --local | tee ~/m18/lab-18-13/baseline.txt
sudo mkdir -p /root/m18-lab13-backup
sudo cp -a /var/named/lab.example.com.zone /var/named/100.168.192.in-addr.arpa.zone /etc/haproxy/haproxy.cfg /etc/chrony.conf /root/m18-lab13-backup/
sudo ls -l /root/m18-lab13-backup/
```

**Açıklama:**

- `preflight-baremetal.sh … --local | tee baseline.txt`: Sağlıklı helper'ın "röntgeni". Teşhis sırasında karşılaştırma için saklanır. Son satırda `0 failed` görmeden başlamayın.
- `/root/m18-lab13-backup/`: Kartların dokunabileceği dört dosyanın yedeği. Yedek `root`'un dizininde durur; teşhisi yapan kişi bu dizine bakmaz (bakarsa challenge bozulur). `cp -a` sahiplik, izin ve SELinux bağlamını korur.
- DNS bölge dosyaları LAB-18-02'deki yollarda (`/var/named/…`), HAProxy ve chrony yapılandırmaları varsayılan yollarındadır. `dnsmasq` alternatifini kullandıysanız Kart 1'i kendi dosyanıza uyarlayın.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `crc-host` (GCP, RHEL 10.3) helper olarak | DOCUMENTED · VM provası: geçti (2026-12-08) | Kart 3A **kullanılmaz** (OpenShift Local aynı makinede; `break-helper.sh clock` burada reddedilir); Kart 3B kullanılır. HAProxy 80/443 için OpenShift Local durdurulmuş olmalı (LAB-18-04) |
| ENV-07 / ENV-08 helper sanal makinesi | DOCUMENTED | Bütün kartlar. Üzerinde kurulu bir cluster varsa önce kapatın veya kartları kurulum öncesi bir günde yapın |
| Paylaşımlı makine | Uygun değil | Kartlar sistem dosyalarını değiştirir |

## Senaryo

Kurulum günü sabahı. Helper'ı dün siz kurdunuz ve ön kontrol temizdi. Gece başka bir ekip "küçük bir bakım" yaptı ve kimse not bırakmadı. Kurulum ekibi şimdi "node'ların adları tuhaf", "bir şey kapıyı kapatmış" ve "saatler tutmuyor" diyor. Her şikâyet için belirtiyi kaydedecek, katman katman ilerleyecek, kök nedeni kanıtla bulacak, düzeltecek ve ekibe bir teşhis notu bırakacaksınız. Öğleden sonra da geçen hafta başka bir sahada başarısız olan iki kurulumun günlüklerini inceleyeceksiniz.

```mermaid
flowchart LR
    B["Belirti"] --> S["1 · Servisler<br/>systemctl, ss"]
    S --> D["2 · DNS<br/>A, PTR, özyineleme"]
    D --> L["3 · Yük dengeleyici<br/>HAProxy, firewalld, SELinux"]
    L --> T["4 · Saat<br/>chronyd, allow, offset"]
    T --> K["Kök neden → en az<br/>yıkıcı düzeltme → önleme"]
```

**Teşhis notu şablonu** — her kart için `~/m18/lab-18-13/kart-N.md`:

```text
Kart: N (teşhis eden: ...)
Belirti (birebir ileti ve hangi komutla alındığı):
Katman katman kontroller (komut -> sonuç):
  1.
  2.
Kök neden:
Düzeltme (uygulanan komutlar):
Doğrulama (sağlıklı duruma dönüldüğünün kanıtı; baseline.txt ile karşılaştırma):
Kurulumda ne olurdu? (bu arıza düzeltilmeden kuruluma başlansaydı):
Önleme:
```

## Adımlar

### Bölüm A — Bozuk helper (uygulamalı)

**Nasıl çalışılır:**

- **Sınıfta (önerilen):** Eşinizle helper'larınızı değiştirin. Ek A'daki kartlardan **üçünü** (1, 2A veya 2B, 3A veya 3B) eşinizin helper'ında, ona göstermeden uygulayın. Eşiniz de sizinkine uygular. Kartları uygularken eşiniz ekrana bakmasın.
- **Kendi başınıza (kör teşhis):** Kursun `scripts/m18/break-helper.sh` betiği uygulanabilir arızalardan birini rastgele seçer ve hangisini seçtiğini **söylemez**:

  ```bash
  sudo "$REPO/scripts/m18/break-helper.sh" random
  sudo "$REPO/scripts/m18/break-helper.sh" random --confirm
  ```

  **Açıklama:** `--confirm` olmadan betik yalnızca planı gösterir (`Plan: inject ONE random fault (the choice is not shown).` ve bu makinede uygulanabilir arıza sayısı). `--confirm` ile terminalde `break` yazmanız istenir; başka bir şey yazarsanız hiçbir şey değişmez. Betik aynı anda tek arıza kurar, SELinux'u veya firewalld'yi asla kapatmaz, saat arızasını (`clock`) yalnızca `--dedicated-helper` ile ve OpenShift Local bulunmayan bir makinede seçer. Ne değiştirdiğini `/root/.local/state/m18-helper/` altına kaydeder (dizin `700`, dosyalar `600`); teşhisten önce bu dizine bakmayın. Sonra teşhisi **yalnızca betik çıktısından** yazın. Takılırsanız `sudo "$REPO/scripts/m18/restore-helper.sh"` sağlık kontrolü yapar ve bir arıza kayıtlı olup olmadığını, hangisi olduğunu söylemeden yazar (`INFO  a fault is recorded (not shown).`); `--show` arızanın adını verir. Bölüm B'yi bu arada yapabilirsiniz.

**Kurallar:**

1. Teşhise her zaman aynı komutla başlayın:

   ```bash
   sudo "$REPO/scripts/m18/preflight-baremetal.sh" --topology ha --variant haproxy --local | tee ~/m18/lab-18-13/now.txt
   diff <(grep -E '^(PASS|WARN|FAIL)' ~/m18/lab-18-13/baseline.txt) <(grep -E '^(PASS|WARN|FAIL)' ~/m18/lab-18-13/now.txt)
   ```

   **Açıklama:** İlk komut bugünkü durumu kaydeder; ikinci komut yalnızca sonuç satırlarını (`PASS`/`WARN`/`FAIL`) sağlıklı durumla karşılaştırır. `diff` çıktısındaki `>` satırları yeni durumdur. Ön kontrol alt betiklerin sonucunu katman başına tek satırda özetler; ayrıntı için ilgili betiği (`verify-dns.sh`, `verify-lb.sh --local`, `verify-ntp.sh --local`) ayrıca çalıştırın.

   **Gerçek çıktı · VM provası 2026-12-08 (RHEL 10.3)** (üç arıza birlikte: yanlış PTR, durmuş bir arka uç, saat kayması; özet satırları):

   ```text
   FAIL  verify-dns: at least one check failed (see the lines above)
   WARN  verify-lb: no failed check, 2 warning(s) (see the lines above)
   FAIL  verify-ntp: at least one check failed (see the lines above)
   preflight-baremetal: 12 passed, 4 warnings, 2 failed
   ```

2. Betiğin işaret ettiği katmanda **ayrıntılı** komutlarla kanıt toplayın (`dig`, `ss`, `systemctl status`, `journalctl`, `firewall-cmd`, `getsebool`, `chronyc`, `timedatectl`). Betik "nerede" der; "neden"i siz bulursunuz.
3. Düzeltmeyi en az yıkıcı yolla yapın. **Yedekten toptan geri dönmek düzeltme sayılmaz**; değişen satırı bulup düzeltin. Yedek yalnızca en sonda, Temizlik'te karşılaştırma içindir.
4. Her karttan sonra teşhis notunu yazın ve ön kontrolü tekrar çalıştırın: `0 failed`.

Aşağıda her şikâyetin kullanıcıdan gelen hâli var. Kartın kendisi Ek A'dadır.

#### Şikâyet 1 — "Node adları tuhaf"

Kurulum ekibi bir node'u test ISO'suyla açtığında konsolda beklenen adın görünmediğini söylüyor.

**İpucu (gerekirse):** Node adının nereden geldiğini düşünün (`agent-config.yaml` `hostname` → DHCP → ters DNS). Hangi betik bunu ölçer? `verify-dns.sh` hem A hem PTR kaydını sınar.

**Gerçek çıktı · VM provası 2026-12-08 (RHEL 10.3)** (`verify-dns.sh --topology ha`, ilgili satırlar):

```text
FAIL  PTR  192.168.100.12: got master2.ocp.lab.example.com (expected master1.ocp.lab.example.com)
verify-dns: 16 passed, 0 warnings, 1 failed
```

Hangi kayıtta görüneceği eşinizin uyguladığı karta bağlıdır. `named-checkzone` bu arızada `OK` der: sözdizimi doğrudur, yanlış olan anlamdır.

#### Şikâyet 2 — "Bir şey kapıyı kapatmış"

Ağ ekibinden biri, bir node'dan helper'ın 22623 portuna bağlanamadığını söylüyor; ama helper'da `haproxy` çalışıyor görünüyor.

**İpucu (gerekirse):** Helper'ın kendisinden kendi IP'sine yapılan bağlantı, dışarıdan gelen bağlantıyla aynı kurallardan geçer mi? Yerel kontroller (`--local`) firewalld'nin **çalışan** (runtime) ve **kalıcı** (permanent) yapılandırmasını ayırt eder mi? `sudo firewall-cmd --list-ports` ile `sudo firewall-cmd --permanent --list-ports` çıktısını karşılaştırın.

**Gerçek çıktı · VM provası 2026-12-08 (RHEL 10.3)** (`verify-lb.sh --local`, ilgili satır; bölge adı makine ağı arayüzünün bölgesidir):

```text
FAIL  firewalld zone public: 22623/tcp not open (see lab-18-03/firewalld-services.txt)
```

#### Şikâyet 3 — "Saatler tutmuyor"

Test amaçlı açılan bir node'un günlüğünde saat kaynağına ulaşılamadığına dair satırlar var; bir başka testte `x509: certificate has expired or is not yet valid` görülmüş.

**İpucu (gerekirse):** Helper bir NTP **sunucusu** olarak (a) çalışıyor mu, (b) makine ağına hizmet vermeye izinli mi, (c) kendisi doğru saatte mi? Helper'ın saatini dışarıdaki bir referansla karşılaştırmak için bir HTTPS sunucusunun `Date` başlığını kullanabilirsiniz: `date -u; curl -sI https://quay.io | grep -i '^date:'`.

**Gerçek çıktı · VM provası 2026-12-08 (RHEL 10.3)** (`verify-ntp.sh` sorgu modu; olasılıklardan biri):

```text
FAIL  no NTP answer from 192.168.100.10 (Timeout reached; chronyd running there? 'allow' line? firewalld ntp open?)
```

Provada saat kayması da ayrıca denendi (sahte bir NTP kaynağıyla): `FAIL  offset to 192.168.100.19: 30.000054 s (more than 5 s)` ve `WARN  offset to 192.168.100.19: 3.000030 s (more than 1 s)`. Eşik değerleri betiğin kendisindedir: 1 saniyenin üstü WARN, 5 saniyenin üstü FAIL.

### Bölüm B — Kurulum teşhisi (kâğıt üzerinde)

Aşağıdaki günlük parçaları başarısız kurulumlardan alınmış **örnek**lerdir (sahibinin gerçek kanıtı geldiğinde değiştirilecek). Her biri için `~/m18/lab-18-13/b-N.md` dosyasına şu üç satırı yazın: **kök neden**, **onu kanıtlamak için çalıştıracağınız ilk iki komut**, **düzeltme**. Ardından B5'teki log toplama sorusunu yanıtlayın.

> **Not — Okuma biçimi:** `[komut]` ile başlayan satır, o anda çalıştırılan komuttur; altındaki satırlar onun çıktısıdır. Bunlar kopyalanacak komutlar değil, kayıt dökümleridir.

#### B1 — Bootstrap zaman aşımı, konsolda kırmızı kontrol

```text
[komut] openshift-install agent wait-for bootstrap-complete --dir ~/ocp-install/ocp --log-level=debug
DEBUG ...
ERROR Bootstrap failed to complete: : bootstrap process timed out: context deadline exceeded

[master0 konsolu, agent uygulaması]
Release image URL ... pull check: FAILED
Check Errors: lookup quay.io on 192.168.100.10:53: server misbehaving

[komut, helper] dig quay.io @192.168.100.10
;; ->>HEADER<<- opcode: QUERY, status: SERVFAIL, ...
[komut, helper] dig api.ocp.lab.example.com @192.168.100.10 +short
192.168.100.10
```

`ERROR Bootstrap failed to complete: … context deadline exceeded` satırı resmî belgedeki örnek hata iletisidir; diğer satırlar örnektir.

#### B2 — Bir host hiç kaydolmuyor

```text
[komut] openshift-install agent wait-for bootstrap-complete --dir ~/ocp-install/ocp --log-level=info
INFO Waiting for cluster install to initialize. Sleeping for 30 seconds
INFO Host master0: ... Host is ready to be installed
INFO Host master1: ... Host is ready to be installed
INFO Cluster is not ready for install. Check validations
... (master2 hiç görünmüyor; 40 dakika boyunca aynı)

[komut, ENV-07 host] sudo virsh domiflist ocp-master2
 Interface   Type      Source    Model    MAC
 vnet3       network   ocp-lab   virtio   52:54:00:00:64:31

[komut, helper] grep -A3 'hostname: master2' ~/ocp-install/backup/agent-config.yaml
  - hostname: master2
    role: master
    interfaces:
      - name: enp1s0
        macAddress: "52:54:00:00:64:13"
```

#### B3 — Sertifika henüz geçerli değil

```text
[komut, worker0 üzerinde] sudo journalctl -b -u kubelet --no-pager | tail -n 3
... x509: certificate has expired or is not yet valid: current time 2026-12-08T09:02:11Z is before 2026-12-08T10:47:30Z

[komut, worker0 üzerinde] chronyc sources
MS Name/IP address         Stratum Poll Reach LastRx Last sample
===============================================================================
^? 192.168.100.10                0   6     0     -     +0ns[   +0ns] +/-    0ns

[komut, helper] systemctl is-active chronyd
inactive
```

#### B4 — Kurulumdan iki saat sonra worker'lar NotReady

```text
[komut] oc get nodes
NAME      STATUS     ROLES                  AGE    VERSION
master0   Ready      control-plane,master   2h1m   v1.36.6
master1   Ready      control-plane,master   2h18m  v1.36.6
master2   Ready      control-plane,master   2h18m  v1.36.6
worker2   NotReady   worker                 2h3m   v1.36.6

[komut] oc get csr --no-headers | awk '$NF=="Pending"' | wc -l
6
```

(Bu cluster'a worker2 ikinci gün yöntemiyle eklenmiş; ekleyen kişi öğle yemeğine çıkmış.)

#### B5 — Hangi günlüğü, ne zaman?

Bir müşteri "kurulum bitmedi" diyor ve destek kaydı açmak istiyor. Resmî belgedeki Agent-based log toplama akışına göre aşağıdaki dört durum için hangi komutu çalıştırırsınız ve destek kaydına **neyi kesinlikle eklemezsiniz**?

1. `wait-for bootstrap-complete` hata verdi veya ilerlemiyor.
2. Bazı host'lar rendezvous host'a hiç kaydolmadı.
3. Bootstrap tamamlandı, node'lar yeniden başladı ama `wait-for install-complete` hata verdi.
4. Destek kaydına kurulum dizinini ekleyeceksiniz.

Resmî akıştaki rendezvous host komutu biçim olarak şudur (yalnızca bilgi; kendi ortamınız yoksa çalıştırmayın):

```text
ssh core@<rendezvous-ip> agent-gather -O > agent-gather.tar.xz
```

**Açıklama:** `agent-gather -O`, rendezvous host'ta teşhis verisini toplar ve standart çıktıya yazar; `>` ile helper'da bir arşiv dosyasına kaydedilir. Arşivi destek kaydına eklemeden önce içinde sır olup olmadığını kontrol edin; ne içerdiği **doğrulanmalı**.

## Sonuç Doğrulaması

- [ ] Üç kart için teşhis notları (`kart-1.md`, `kart-2.md`, `kart-3.md`) şablona uygun ve kanıtlı.
- [ ] Her karttan sonra `preflight-baremetal.sh --local` → `0 failed`; `baseline.txt` ile aynı sonuç satırları.
- [ ] Hiçbir düzeltmede SELinux, firewalld veya chronyd kalıcı olarak kapatılmadı; saat elle "tahminle" ayarlanmadı.
- [ ] Bölüm B için beş dosya (`b-1.md` … `b-5.md`).

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| PTR'ı düzelttiniz ama `dig -x` hâlâ eski yanıtı veriyor | Seri numarası artırılmadı veya bölge yeniden yüklenmedi | Seriyi artırın, `named-checkzone`, `rndc reload` |
| `rndc reload` sonrası bölge yüklenmiyor | Bölge dosyasında sözdizimi hatası (ör. ters bölgede sondaki nokta eksik) | `sudo named-checkzone 100.168.192.in-addr.arpa /var/named/100.168.192.in-addr.arpa.zone`; `journalctl -u named -n 20` |
| Port açıldı, reboot'tan sonra yine kapalı | Yalnızca runtime'a eklendi | `--permanent` ile ekleyin ve `firewall-cmd --reload` |
| `firewall-cmd --reload` sonrası açtığınız port kayboldu | Yalnızca runtime'a eklemiştiniz; reload kalıcı yapılandırmayı yükler | Kalıcıya ekleyin |
| HAProxy yeniden başlamıyor, `cannot bind socket` | SELinux boolean kapalı (Kart 2B) | `getsebool haproxy_connect_any`; `sudo setsebool -P haproxy_connect_any=1`. SELinux'u kapatmayın |
| `chronyc makestep` "501 Not authorised" | Komut `sudo` olmadan çalıştırıldı | `sudo chronyc makestep` |
| Saat düzeldi ama `verify-ntp.sh` hâlâ yanıt alamıyor | `allow` satırı yok veya firewalld `ntp` servisi kapalı | `/etc/chrony.conf`; `sudo firewall-cmd --list-services` |
| Teşhise yedekten geri dönerek başlamak | Kök neden bulunmadı | Kural 3; teşhis notu "Yetersiz" sayılır |

## Temizlik

Her kartı teşhis eden kişi düzeltir. Kartı `break-helper.sh` ile uyguladıysanız önce kayıtlı arızayı kapatın (öğrenci zaten düzelttiyse betik o adımda hiçbir şeyi değiştirmez):

```bash
sudo "$REPO/scripts/m18/restore-helper.sh" --apply
```

Beklenen son satır: `restore-helper: N passed, 0 warnings, 0 failed` (provada `9 passed`). Sonra, kartı **uygulayan** kişi helper'ın tam olarak sağlıklı duruma döndüğünü yedekle karşılaştırarak doğrular:

```bash
for f in lab.example.com.zone 100.168.192.in-addr.arpa.zone; do sudo diff -u /root/m18-lab13-backup/$f /var/named/$f; done
sudo diff -u /root/m18-lab13-backup/haproxy.cfg /etc/haproxy/haproxy.cfg
sudo diff -u /root/m18-lab13-backup/chrony.conf /etc/chrony.conf
getsebool haproxy_connect_any
sudo firewall-cmd --list-ports
sudo firewall-cmd --permanent --list-ports
timedatectl | grep -E 'synchronized|NTP service'
```

**Açıklama:**

- `diff -u`: Yedekle arasındaki farkı gösterir. Bölge dosyalarında yalnızca **seri numarası** farkı kabul edilir (düzeltme sırasında artırıldı). Başka fark varsa düzeltme eksik veya fazladır.
- `getsebool haproxy_connect_any`: `--> on` beklenir.
- İki `firewall-cmd` satırı: runtime ve kalıcı listelerde `6443/tcp`, `22623/tcp` ve `8080/tcp` bulunmalı; ikisi aynı olmalı.
- `timedatectl`: `System clock synchronized: yes` ve `NTP service: active` beklenir (senkronizasyon birkaç dakika sürebilir).

Eksik bir düzeltme kaldıysa, son çare olarak ilgili dosyayı yedekten geri koyun ve servisi yeniden yükleyin:

```bash
sudo cp -a /root/m18-lab13-backup/chrony.conf /etc/chrony.conf && sudo systemctl restart chronyd
```

(diğer dosyalar için aynı biçimde: bölge dosyaları → `sudo rndc reload`; `haproxy.cfg` → `sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK && sudo systemctl reload haproxy`).

Son olarak:

```bash
sudo "$REPO/scripts/m18/preflight-baremetal.sh" --topology ha --variant haproxy --local
sudo rm -rf /root/m18-lab13-backup
```

**Temizliği doğrulama:** Ön kontrol `0 failed`; yedek dizini silindi. Teşhis notlarınız `~/m18/lab-18-13/` altında kalır; içlerinde sır yoktur.

## Challenge

1. **Dördüncü kart:** Eşiniz için Ek A'da olmayan, geri alınabilir, güvenlik kontrolünü kapatmayan yeni bir arıza kartı tasarlayın (ör. `*.apps` joker kaydının silinmesi, `api-int` kaydının yanlış IP'ye çevrilmesi, httpd'nin 8080 yerine 80'e dönmesi). Kartta "uygula", "belirti (beklenen)", "geri al" satırları olsun. Eşinizin teşhis süresini ölçün.
2. **Ön kontrolün kör noktası:** `preflight-baremetal.sh`'in **yakalayamayacağı** ama kurulumu bozacak üç helper/ağ arızası bulun. Her biri için nasıl ölçülebileceğini önerin (betik değişikliği değil, kontrol fikri).
3. **Runbook taslağı:** Bölüm A ve B'den çıkardıklarınızla "Kurulum teşhisi" için bir sayfalık runbook taslağı yazın (RB-001 girdisi): belirti → ilk üç komut → karar ağacı → toplanacak günlükler → destek kaydına eklenmeyecekler.

**İpucu:** 2 için betiğin hangi yerden ölçtüğünü düşünün: helper'ın kendisinden yapılan bir bağlantı, node'ların gerçek ağ yolunu her zaman temsil etmez. (Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Kurulum:** İkili çalışma. Herkes önce `baseline.txt` ve yedekleri alır (~5 dk); sonra eşinin helper'ına üç kart kurar (~5 dk). Kart uygulanırken teşhis eden kişi ekrana bakmaz. `crc-host` kullanan sınıflarda Kart 3A'yı **yasaklayın**; 3B kullanılır.
- **Süre:** Bölüm A ~35 dk, Bölüm B ~25 dk. Zaman daralırsa Bölüm B'yi ödeve bırakın, ama B5'i (log toplama ve `auth/` dışlama) sınıfta mutlaka konuşun.
- **Vurgulanacak noktalar:** (1) "Önce altyapı, sonra cluster": kurulum hatalarının çoğu DNS, saat, yük dengeleyici, ağdır. (2) Betik "nerede" der, "neden"i ayrıntılı komutlar söyler. (3) Runtime ↔ kalıcı firewalld farkı. (4) Helper'dan kendine bağlantı dış dünyayı temsil etmez. (5) Saat sorunlarında saati elle "tahminle" ayarlamayın; chronyd'yi düzeltip `makestep` ile adımlayın. (6) Destek kaydına `auth/` eklenmez.
- **Takılma noktaları:** Seri numarasını artırmamak; düzeltmeyi yalnızca runtime'a yapmak; `chronyc` komutlarını `sudo`'suz çalıştırmak; yedekten toptan geri dönmek (kural 3); SELinux'u "geçici olarak" kapatmak.
- **Değerlendirme:** `instructor/rubric.md` bölüm 3. Model teşhisler ve kart davranışları: `instructor/challenge-solutions.md`.
- **Prova notu:** 2026-12-08 VM provasında Kart 1, 2A, 2B, 3B ve `api-int`/`backend` arızaları elle ve `break-helper.sh` ile uygulandı, belirtiler gerçek çıktılarla değiştirildi. Kart 3A yalnızca ayrılmış bir helper'da denenebilir; ilk denemenizi `field-notes.md`'ye yazın. Kendi başına çalışanlar için `break-helper.sh random` kör teşhis sağlar; sınıfta ikili kart yöntemi daha öğreticidir, çünkü kartı kuran kişi de bir şey öğrenir.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti, Bölüm A (2026-12-08); Bölüm B kâğıt üzerinde |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | `crc-host`, RHEL 10.3, SELinux Enforcing; node'lar yerine ağ ad alanı içindeki sahte servisler |
| Kanıt | Bölüm A prova çıktıları lab metnine "Gerçek çıktı" etiketiyle işlendi; temizlenmiş kanıt dosyası (`evidence/LAB-18-13/`) henüz yok |
| Statik kontrol | Belirti iletileri `scripts/m18/verify-dns.sh`, `verify-lb.sh`, `verify-ntp.sh`, `preflight-baremetal.sh` kaynak kodundan; `agent-gather` ve `must-gather` akışı ile örnek hata iletisi openshift-docs `installing-ocp-agent-gather-log.adoc` (`enterprise-5.0` = `enterprise-4.22`) ile doğrulandı |
| Açık engeller (doğrulanmalı) | Kart 3A (`clock`) ayrılmış bir helper'da; Kart 2A'da helper'ın kendisinden yapılan uzak kontrolün sonucu; Bölüm B günlük satırlarının gerçek biçimi; `agent-gather` arşivinin içeriği |

## Kaynaklar

- Başarısız Agent-based kurulumdan log toplama: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installing-ocp-agent-gather-log.adoc> — 2026-12-08
- DNS gereksinimleri (A/PTR): <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-dns-user-infra.adoc> — 2026-12-08
- Yük dengeleyici örneği ve SELinux boolean: <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/installation-load-balancing-user-infra-example.adoc> — 2026-12-08
- chrony: `man chrony.conf` (`allow`, `makestep`), `man chronyc` (`makestep`, `tracking`, `sources`) — RHEL 10
- Kursun betikleri: `scripts/m18/`

---

## Ek A — Arıza kartları

> **Uyarı:** Bu ek, kartı **uygulayan** kişi içindir. Teşhis edecekseniz okumayın.

Her kart **geri alınabilir**dir ve güvenlik kontrollerini kapatmaz. Her kartın "geri al" satırı yalnızca teşhis eden kişi düzeltemezse veya Temizlik sırasında kullanılır.

### Betikle uygulama (önerilen)

Kartları elle uygulamak yerine `scripts/m18/break-helper.sh` ile de uygulayabilirsiniz. Betik her kartın aşağıdaki komutlarını çalıştırır, önce kartın bu makinede uygulanabilir olup olmadığını denetler ve geri alma için ne değiştirdiğini kaydeder.

```bash
sudo "$REPO/scripts/m18/break-helper.sh" --help
sudo "$REPO/scripts/m18/break-helper.sh" ptr
sudo "$REPO/scripts/m18/break-helper.sh" ptr --confirm
```

**Açıklama:**

- Arıza adları: `ptr` (Kart 1), `api-int` (LAB-18-06 Hata A), `lb-port` (Kart 2A), `lb-selinux` (Kart 2B), `backend` (LAB-18-04'teki sahte `worker0` sunucuları durur; `fake-backend.sh setup` yapılmış olmalı), `ntp-allow` (Kart 3B), `clock` (Kart 3A), `random` (uygulanabilir olanlardan biri; seçim gösterilmez).
- `--confirm` yoksa yalnızca plan gösterilir. `--confirm` ile terminalde `break` yazmanız istenir; terminal bağlı değilse veya başka bir şey yazarsanız betik `Nothing was changed.` diyerek durur.
- Tek seferde tek arıza: bir arıza kayıtlıyken yenisini reddeder (`a fault is already recorded … Revert it first: sudo restore-helper.sh --apply`).
- `clock` yalnızca `--dedicated-helper` ile çalışır ve OpenShift Local bulunan bir makinede her durumda reddedilir (`card 3A is forbidden here, use ntp-allow`).
- Kayıt `/root/.local/state/m18-helper/` altındadır (dizin `700`, dosyalar `600`). Teşhis eden kişi bu dizine bakmaz.

Geri almak için:

```bash
sudo "$REPO/scripts/m18/restore-helper.sh"
sudo "$REPO/scripts/m18/restore-helper.sh" --apply
```

**Açıklama:** Seçeneksiz çalıştırma yalnızca okur: sağlık kontrollerini yapar ve bir arıza kayıtlıysa adını vermeden söyler. `--apply` yalnızca betiğin değiştirdiği satırı veya ayarı geri alır (ör. PTR satırını `master1`'e çevirir, seriyi bir artırır, bölgeyi yeniden yükler; 22623'ü yalnızca çalışan yapılandırmaya geri ekler, `firewall-cmd --reload` yapmaz). Öğrenci arızayı zaten düzelttiyse o adımda hiçbir şeyi değiştirmez. Ardından sağlık kontrollerini yapar ve kaydı siler.

**Gerçek çıktı · VM provası 2026-12-08 (RHEL 10.3)** (Kart 1, `--apply`):

```text
PASS  PTR 12 -> master1 restored, serial 2026120807, zone reloaded
restore-helper: 9 passed, 0 warnings, 0 failed
```

Seri numarası sizin ortamınızda farklıdır (bölgeye o güne kadar kaç kez dokunulduğuna bağlıdır).

### Kart 1 — Yanlış PTR

**Uygula:** `master1`'in ters kaydını `master2` adına çevirir.

```bash
sudo sed -i -E 's/^12([[:space:]]+IN[[:space:]]+PTR[[:space:]]+)master1\./12\1master2./' /var/named/100.168.192.in-addr.arpa.zone
Z=/var/named/100.168.192.in-addr.arpa.zone
OLD="$(sudo awk '/; serial/ {print $1}' "$Z")"; NEW=$((OLD + 1))
sudo sed -i -E "s/^([[:space:]]+)${OLD}([[:space:]]+; serial)/\1${NEW}\2/" "$Z"
sudo named-checkzone 100.168.192.in-addr.arpa /var/named/100.168.192.in-addr.arpa.zone
sudo rndc reload
dig +short -x 192.168.100.12 @192.168.100.10
```

**Açıklama:** İlk `sed`, `12 IN PTR master1.…` satırındaki adı `master2` yapar; `OLD`/`NEW` satırı güncel seriyi okuyup bir artırır ve ikinci `sed` yeni seriyi yazar (LAB-18-06 Adım 4'teki yöntem; sabit bir son ek, aynı gün daha önce artırılmış bir serinin altında kalabilir). `rndc reload` yükler. Son komut `master2.ocp.lab.example.com.` yazmalıdır. Teşhis eden kişi düzeltirken seriyi yine bir artırmalıdır.

**Beklenen belirti (VM provasında gözlendi):** `verify-dns.sh` → `FAIL  PTR  192.168.100.12: got master2.ocp.lab.example.com (expected master1.ocp.lab.example.com)` (sonda nokta yok). `named-checkzone` `OK` der.

**Geri al:** `sudo cp -a /root/m18-lab13-backup/100.168.192.in-addr.arpa.zone /var/named/` ve `sudo rndc reload`. (Seri yedekte daha küçüktür; tek sunuculu labda sorun değildir.)

### Kart 2A — Yük dengeleyici kapısı kapalı (runtime)

**Uygula:** 22623/tcp'yi firewalld'nin **çalışan** yapılandırmasından kaldırır; kalıcı yapılandırmaya dokunmaz.

```bash
sudo firewall-cmd --remove-port=22623/tcp
sudo firewall-cmd --list-ports
sudo firewall-cmd --permanent --list-ports
```

**Açıklama:** İki komuta da makine ağı bölgesini ekleyin: `--zone="$(cat ~/m18-fw-zone.txt)"` (LAB-18-03 Adım 0). LAB-18-03 Challenge 1'deki sertleştirmeyi uyguladıysanız 22623 port olarak değil zengin kuralla (rich rule) açıktır; o durumda kartı `break-helper.sh lb-port` ile uygulayın, betik zengin kuralı da tanır. `--permanent` olmadan yapılan değişiklik yalnızca çalışan kuralları etkiler; bir sonraki `firewall-cmd --reload` veya yeniden başlatmada geri gelir. Bu, "gece biri elle bir şey denemiş" durumunun gerçekçi bir taklididir. İki liste artık farklıdır.

**Beklenen belirti (VM provasında gözlendi):** `verify-lb.sh --local` (ön kontrolün `--local` bölümü) → `FAIL  firewalld zone public: 22623/tcp not open (see lab-18-03/firewalld-services.txt)`; bölge adı makine ağı arayüzünün bölgesidir. Provada `--list-ports` çalışan yapılandırmada `6443/tcp 8080/tcp`, kalıcıda `6443/tcp 8080/tcp 22623/tcp` gösterdi; `restore-helper.sh` bu farkı `FAIL  zone public: 22623/tcp permanent but missing in runtime` diye yazar. Helper'ın kendisinden yapılan uzak kontrol (kendi IP'sine bağlantı) `PASS` verebilir; yerel bağlantılar dış arayüzün kurallarından geçmez. Bu ayrıntı provada ayrıca kaydedilmedi.

**Geri al:** `sudo firewall-cmd --reload`.

### Kart 2B — HAProxy'nin SELinux izni kapalı (alternatif)

**Uygula:** HAProxy'nin standart dışı portlara bağlanma izni veren boolean'ı kapatır ve HAProxy'yi yeniden başlatır.

```bash
sudo setsebool -P haproxy_connect_any=0
sudo systemctl restart haproxy
systemctl is-active haproxy
```

**Açıklama:** `setsebool -P` boolean'ı kalıcı olarak değiştirir. Resmî HAProxy örneği bu boolean'ın açık olmasını ister. Kapalıyken HAProxy 6443 ve 22623'ü dinleyemez (bu portların SELinux türü `unreserved_port_t`'dir) ve servis başlamaz. Kart, 6443/22623'e daha önce `http_port_t` etiketi verilmiş bir helper'da (LAB-18-03'teki dar seçenek) belirti üretmez; `break-helper.sh` bu durumda kartı uygulanamaz sayar.

**Beklenen belirti — Gerçek çıktı · VM provası 2026-12-08 (RHEL 10.3)** (`verify-lb.sh --local`, ilgili satırlar):

```text
FAIL  haproxy.service is not active (systemctl status haproxy; journalctl -u haproxy)
FAIL  SELinux: haproxy_connect_any is off and 6443/22623 are not http_port_t (sudo setsebool -P haproxy_connect_any=1, or semanage port -a -t http_port_t -p tcp 6443 and 22623)
verify-lb: 6 passed, 0 warnings, 10 failed
```

`sudo ausearch -m avc -ts recent -c haproxy` içinde `denied { name_bind } … comm="haproxy" src=22623 … tcontext=system_u:object_r:unreserved_port_t:s0` biçiminde bir satır görünür (provada gözlendi).

**Geri al:** `sudo setsebool -P haproxy_connect_any=1` ve `sudo systemctl restart haproxy`.

### Kart 3A — Helper saati kaymış ve chronyd durmuş (yalnızca ayrılmış helper)

**Uygula:**

```bash
sudo systemctl stop chronyd
sudo date -s '+15 minutes'
date -u
```

**Açıklama:** chronyd'yi durdurur ve sistem saatini 15 dakika ileri alır. **Yalnızca ayrılmış bir helper sanal makinesinde** ve üzerinde cluster çalışmıyorken uygulayın; `crc-host`'ta kullanmayın. Betikle: `sudo "$REPO/scripts/m18/break-helper.sh" clock --dedicated-helper --confirm`; betik `--dedicated-helper` olmadan (`needs --dedicated-helper`) ve OpenShift Local bulunan makinede (`OpenShift Local (crc) found on this host`) kartı reddeder. Bu kart provada uygulanmadı (prova makinesinde OpenShift Local vardı); belirtiler örnektir.

**Beklenen belirti (örnek, doğrulanmadı):** `verify-ntp.sh --local` → `FAIL chronyd.service is not active`; sorgu modunda `FAIL no NTP answer from 192.168.100.10 …`; `date -u` ile bir HTTPS sunucusunun `Date` başlığı arasında ~15 dakika fark.

**Geri al:** `sudo systemctl start chronyd` ve `sudo chronyc makestep`; birkaç dakika sonra `chronyc tracking`.

### Kart 3B — NTP sunucusu makine ağına kapalı (`crc-host` için güvenli)

**Uygula:** chrony'nin makine ağına hizmet vermesini sağlayan `allow` satırını yoruma alır.

```bash
sudo sed -i -E 's/^(allow[[:space:]]+192\.168\.100\.0\/24)/#\1/' /etc/chrony.conf
sudo systemctl restart chronyd
grep -n 'allow' /etc/chrony.conf
```

**Açıklama:** `allow` satırı olmadan chronyd yalnızca kendi saatini tutar, istemcilere yanıt vermez. Saat değişmez; bu yüzden OpenShift Local çalışan bir makinede de güvenlidir.

**Beklenen belirti — Gerçek çıktı · VM provası 2026-12-08 (RHEL 10.3):**

```text
FAIL  no NTP answer from 192.168.100.10 (Timeout reached; chronyd running there? 'allow' line? firewalld ntp open?)
FAIL  /etc/chrony.conf has no 'allow' line; chronyd does not serve other hosts
```

Birinci satır sorgu modundan, ikincisi `--local`'dan gelir. Provada sorgu hem bir node adresinden hem helper'ın kendisinden FAIL verdi.

**Geri al:** `sudo cp -a /root/m18-lab13-backup/chrony.conf /etc/chrony.conf` ve `sudo systemctl restart chronyd`.
