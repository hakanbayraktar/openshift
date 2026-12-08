# M18 — Değerlendirme

Bu belge, M18 Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node modülünün öğrenme hedeflerini (H1–H8) ölçen soruları içerir. Cevaplar, çeldirici açıklamaları ve puanlama anahtarı eğitmen dosyasındadır: `instructor/quiz-answers.md`.

**Seviye:** Seviye 2 — Orta / Yönetici · **Süre:** ~75 dakika (Bölüm A–D: ~55 dk; Bölüm E sözlü: ~20 dk) · **Soru sayısı:** 29
**Not:** Soru başındaki `(H2)` gibi etiketler sorunun ölçtüğü öğrenme hedefini gösterir (hedefler `README.md` bölüm 2'dedir). Alan adı, IP ve MAC değerleri kurs planından (`192.168.100.0/24`, `ocp.lab.example.com`) alınmıştır. Çıktı blokları temsilîdir (Örnek çıktı). Bu sınavda hiçbir gerçek parola, token, SSH anahtarı, kubeconfig veya pull secret kullanılmaz ve istenmez.

## İçindekiler

- Bölüm A — Çoktan Seçmeli (12 soru)
- Bölüm B — Doğru / Yanlış, Gerekçesiyle (5 soru)
- Bölüm C — Komut Yazma (4 soru)
- Bölüm D — Sorun Giderme Senaryoları (2 soru)
- Bölüm E — Mülakat Soruları (6 soru)

---

## Bölüm A — Çoktan Seçmeli

Her soru için yalnızca **bir** doğru seçenek vardır.

**A1.** (H1) Kursun referans mimarisinde (V2: HAProxy helper'da) bir port matrisi hazırlıyorsunuz. Agent-based kurulumun keşif ve bootstrap aşamasında TCP 8090 trafiği hakkında hangi ifade doğrudur?

- a) 8090, helper'daki HAProxy'nin 6443 ile birlikte dağıttığı ikinci API portudur; helper'ın güvenlik duvarında açılmalıdır.
- b) 8090, bütün host'lardan rendezvous host'a (Assisted Service API'si) açık olmalıdır; trafik yük dengeleyiciden geçmez ve kurulum bitince port kapanır.
- c) 8090, httpd'nin Ignition dosyalarını sunduğu porttur; bu yüzden httpd 8080 yerine 8090'da dinler.
- d) 8090 yalnızca UPI kurulumunda kullanılır; Agent-based Installer hiçbir ek port istemez.

**A2.** (H1) V1 ağ varyantında (`platform: baremetal` + VIP) DNS kayıtları nasıl planlanır?

- a) `api`, `api-int` ve `*.apps` kayıtlarının üçü de helper'daki HAProxy adresine çözülür.
- b) `api` ve `api-int` API VIP'ine, `*.apps` joker kaydı Ingress VIP'ine çözülür.
- c) `api` API VIP'ine, `api-int` ise yalnızca ilk control plane node'una çözülür.
- d) V1'de DNS kaydı gerekmez; keepalived adları kendisi dağıtır.

**A3.** (H2) Helper'da httpd neden 80 yerine 8080'de dinler ve neden `mod_ssl` kurulmaz?

- a) Çünkü RHEL 10'da httpd 80 portunu kullanamaz.
- b) Çünkü HAProxy aynı helper'da 80 ve 443'ü Ingress için tutar; `mod_ssl`'in `ssl.conf` dosyası 443'ü dinleyeceği için kurulmaz.
- c) Çünkü 8080 SELinux'ta yasaklı değildir, 80 ise `http_port_t` değildir.
- d) Çünkü Ignition dosyaları yalnızca 8080 üzerinden sunulabilir.

**A4.** (H2) Helper'da HAProxy `cannot bind socket (Permission denied)` hatasıyla 6443 ve 22623 üzerinde açılamıyor; `getenforce` çıktısı `Enforcing`. Kurs ve OpenShift belgesine göre doğru çözüm hangisidir?

- a) `setenforce 0` ile SELinux'u kapatmak; sorun böylece kalıcı çözülür.
- b) `sudo setsebool -P haproxy_connect_any=1` ile belgelenmiş boolean'ı açmak (SELinux enforcing kalır).
- c) HAProxy'yi 6443 yerine 80 portunda çalıştırmak.
- d) `restorecon -Rv /var/www/html/ocp` komutunu çalıştırmak.

**A5.** (H2) Helper DNS'inde node'lar için PTR kayıtları neden girilir?

- a) PTR kayıtları yalnızca `dig` çıktısının daha okunur olması içindir; eksik olmaları kurulumu etkilemez.
- b) RHCOS, host adını DHCP vermiyorsa ters DNS'ten alır ve CSR'lar bu adlarla üretilir; yanlış PTR node'un `localhost` ya da başka bir node'un adıyla açılmasına yol açabilir.
- c) PTR kaydı `*.apps` joker kaydının çalışması için zorunludur.
- d) PTR kayıtları yalnızca etcd SRV kaydının yerini tutar.

**A6.** (H3) Agent-based Installer'da `install-config.yaml` ve `agent-config.yaml` kuralları hakkında hangi ifade doğrudur?

- a) `controlPlane.replicas` etcd üye sayısıdır; `compute[0].replicas`, installer'ın kurulumu başlatmadan önce keşfetmeyi beklediği worker sayısıdır; `rendezvousIP` bir `master` host'una ait olmalıdır.
- b) `agent-config.yaml` içindeki `metadata.name`, cluster adını belirler ve `install-config.yaml`'daki adı geçersiz kılar.
- c) `hosts` listesi, `controlPlane.replicas + compute.replicas` toplamından fazla kayıt içerebilir; fazlalar yedek olarak kullanılır.
- d) Host ile ağ arayüzü eşleştirmesi arayüz adıyla (`enp1s0`) yapılır; MAC adresi yalnızca bilgi içindir.

**A7.** (H3) Aşağıdakilerden hangisi doğrudur?

- a) SNO için `platform: none` zorunludur ve `platform: none` ile SNO kurarken yük dengeleyici gerekmez.
- b) `platform: baremetal` kullanan Agent-based kurulumda `apiVIPs` ve `ingressVIPs` isteğe bağlıdır.
- c) 4.22 ve 5.0'da tekil `apiVIP` ve `ingressVIP` alanları önerilen güncel biçimdir.
- d) `machineNetwork` için Podman'ın varsayılan köprü ağı `10.88.0.0/16` tercih edilmelidir.

**A8.** (H4) Agent-based Installer akışının doğru sırası hangisidir?

- a) Ayrı bir bootstrap makinesi açılır → control plane'ler ondan Ignition alır → bootstrap kapatılır.
- b) Bütün makineler aynı ISO'dan açılır → `rendezvousIP`'deki host Assisted Service'i başlatır → ajanlar TCP 8090 ile kaydolur ve doğrulanır → RHCOS diske yazılır, rendezvous host dışındaki node'lar yeniden başlar → rendezvous host bootstrap rolünü üstlenir ve en son yeniden başlayıp cluster'a katılır.
- c) Rendezvous host önce diske yazılıp yeniden başlar; diğer host'lar ondan sonra ISO ile açılır.
- d) Assisted Service Red Hat'in bulutunda çalışır; host'lar internet üzerinden ona kaydolur.

**A9.** (H4) Compact (3 node) cluster, 3 + 2 HA cluster'dan hangi noktada farklıdır?

- a) Compact'ta `compute[0].replicas: 0`'dır; iş yükleri ve router Pod'ları control plane'dedir, bu yüzden HAProxy'nin 443/80 havuzu `master0..2`'yi göstermelidir.
- b) Compact'ta etcd üye sayısı 1'dir.
- c) Compact'ta `rendezvousIP` gerekmez.
- d) Compact'ta HAProxy 6443 havuzu worker'lara bakar.

**A10.** (H5) Assisted Installer (SaaS) ile Agent-based Installer arasındaki temel fark hangisidir?

- a) İkisi farklı motor kullanır; Agent-based'in motoru yalnızca bare metal'de çalışır.
- b) Aynı motoru (Assisted Service) kullanırlar; fark servisin nerede çalıştığıdır: Assisted Installer'da Red Hat'in bulutunda, Agent-based'de rendezvous host'ta. Bu yüzden SaaS bağlantısız sahada kullanılamaz.
- c) Assisted Installer'da CSR'ları siz onaylarsınız, Agent-based'de ajan onaylar.
- d) Agent-based Installer bir web konsolu gerektirir, Assisted Installer komut satırıyla çalışır.

**A11.** (H6) `openshift-install agent wait-for install-complete` komutu hakkında hangi ifade doğrudur?

- a) `kubeadmin` parolasını yalnızca `auth/kubeadmin-password` dosyasına yazar; log dosyasına yazmaz.
- b) `kubeadmin` parolasını terminale ve `.openshift_install.log` dosyasına açık metin yazar; bu davranışı kapatan bir seçenek yoktur, bu yüzden log dosyası sır sayılır.
- c) Parolayı yalnızca `--skip-password-print` verilmezse yazar; seçenek bu komutta da vardır.
- d) Parolayı yazmaz; parola yalnızca Assisted Installer konsolunda görünür.

**A12.** (H7) "Console açılmıyor ama `oc` komutları çalışıyor" belirtisinde, compact bir cluster'da ilk şüpheli hangisidir?

- a) `api-int` kaydının eksik olması.
- b) `*.apps` joker kaydı veya HAProxy Ingress havuzunun yanlış hedefi (compact'ta hedef control plane node'ları olmalıdır).
- c) Helper'daki httpd'nin 8080 yerine 80'de dinlemesi.
- d) 22623 portunun güvenlik duvarında açık olması.

---

## Bölüm B — Doğru / Yanlış (Gerekçesiyle)

Her ifade için **"Doğru"** veya **"Yanlış"** yazın ve **1–2 cümleyle gerekçelendirin**.

**B1.** (H1, H2) Agent-based kurulumda node'ların rendezvous host'a TCP 8090 ile kaydolabilmesi için helper'ın güvenlik duvarında 8090 portu açılmalıdır.

**B2.** (H3, H4) `openshift-install agent create image` çalıştırıldıktan sonra `install-config.yaml` ve `agent-config.yaml` dosyaları kurulum dizininde değişmeden kalır; bu yüzden yedek almak gerekmez.

**B3.** (H5, H8) Assisted Installer SaaS ile, internete hiç çıkamayan bir veri merkezinde kurulum yapılabilir.

**B4.** (H8) LAB-18-15'te kullanılan "mirror registry for Red Hat OpenShift" 3.0.0 sürümü Teknoloji Önizlemesidir (Technology Preview); üretim SLA'sı yoktur.

**B5.** (H6, H7) Destek kaydına kurulum dizinini eklerken `auth/` dizinini çıkarmak yeterlidir; `.openshift_install.log` dosyası olduğu gibi paylaşılabilir.

---

## Bölüm C — Komut Yazma

Yalnızca M18 modülünde öğretilen komut ve seçenekleri yazın. Prompt işareti (`$`) kullanmayın.

**C1.** (H2) Helper DNS'i (`192.168.100.10`) kuruldu. Komutları yazın:
- (a) `api.ocp.lab.example.com` adını helper DNS'inden kısa çıktıyla sorgulayan;
- (b) `192.168.100.11` adresinin PTR kaydını aynı sunucudan kısa çıktıyla sorgulayan;
- (c) Rastgele bir `*.apps` adının (`$RANDOM` ile) çözüldüğünü doğrulayan;
- (d) Bölge dosyasında seri numarasını artırdıktan sonra dosyayı denetleyen (`lab.example.com`, `/var/named/lab.example.com.zone`) ve `lab.example.com` bölgesini yükleyen iki komut.

**C2.** (H2, H7) Helper'da HAProxy'yi kuruyorsunuz. Komutları yazın:
- (a) Yapılandırma geçerliyse `CONFIG-OK` yazan denetim komutu (`/etc/haproxy/haproxy.cfg`);
- (b) HAProxy'nin 6443 ve 22623 portlarına bağlanabilmesi için kalıcı SELinux boolean ayarı;
- (c) 6443/tcp ve 22623/tcp portlarını kalıcı olarak açan iki komut ve kuralları etkinleştiren komut;
- (d) İstatistik sayfasından (`127.0.0.1:9000`) CSV çıktısını alıp yalnızca 1., 2. ve 18. alanları gösteren komut.

**C3.** (H3, H4) Kurulum dizini `~/ocp-install/ocp` ve iki girdi dosyası hazır. Komutları yazın:
- (a) İki girdi dosyasını yedek dizine (`~/ocp-install/backup/`) zaman damgalarını koruyarak kopyalayan;
- (b) `--log-level=info` ile agent ISO'sunu üreten;
- (c) Bootstrap'ın bitmesini bekleyen;
- (d) Kurulumun bitmesini bekleyen komut.

**C4.** (H6) Kurulum bitti. Komutları yazın:
- (a) `oc`'a kurulum dizinindeki kimlik dosyasını (`~/ocp-install/ocp/auth/kubeconfig`) kullandıran komut;
- (b) Sağlıksız ClusterOperator'ları (`AVAILABLE` ≠ `True` veya `PROGRESSING` ≠ `False` veya `DEGRADED` ≠ `False`) `awk` ile süzen komut;
- (c) Bekleyen (`Pending`) CSR'ları listeleyen komut ve bir CSR'ı onaylayan komut (`<CSR_ADI>`);
- (d) `.openshift_install.log` dosyasındaki `password: "..."` kalıbını `<REDACTED>` ile maskeleyip `openshift_install.masked.log` dosyasına yazan `sed` komutu.

---

## Bölüm D — Sorun Giderme Senaryoları

Her alt soruyu gerekçesi ve ilgili kontrol/çözüm adımlarıyla yanıtlayın.

**D1.** (H7, H2, H4) 3 control plane + 2 worker cluster'ı kurduktan sonra ekip, cluster'ı küçültüp **compact (3 node)** yapıya taşımaya karar verdi (worker'lar kaldırıldı). Aynı günden itibaren şu belirtiler görülüyor:

```text
oc get nodes                  -> 3 node Ready (master0..2)
oc get clusteroperators       -> console: Available False (Örnek çıktı)
https://console-openshift-console.apps.ocp.lab.example.com  -> bağlanamıyor
oc login / oc get pods        -> çalışıyor
dig @192.168.100.10 x.apps.ocp.lab.example.com +short        -> 192.168.100.10
```

HAProxy istatistik sayfasında `ingress-router-443` ve `ingress-router-80` havuzlarındaki `worker0` ve `worker1` satırları `DOWN` görünüyor.

Yanıtlayın:
- a) API çalışırken Console'un açılmamasının nedeni nedir? DNS kaydı neden suçlu değildir?
- b) Hangi dosyada ne değiştirilmelidir? Değişiklikten önce ve sonra hangi komutla denetim yapılır?
- c) Bu durum, compact'ın 3+N'e göre iş yükü yalıtımı açısından hangi sonucunu da hatırlatır?

**D2.** (H7, H2, H4) LAB-18-08 kurulumunda bir ekip `agent wait-for bootstrap-complete` komutunun zaman aşımına uğradığını bildiriyor. Elinizdeki bilgiler:

```text
master0 konsolu (agent TUI): release image çekme denetimi kırmızı (Örnek çıktı)
dig @192.168.100.10 api.ocp.lab.example.com +short   -> 192.168.100.10
dig @192.168.100.10 quay.io +short                   -> SERVFAIL
worker0 günlüğü: x509: certificate has expired or is not yet valid
chronyc sources (worker0)                            -> Reach 0
```

Yanıtlayın:
- a) İlk şüpheli hangi helper servisidir ve hangi iki komutla doğrulanır?
- b) `x509 ... not yet valid` hatası için neden sertifikanın süresinin dolduğunu varsaymadan önce saate bakmalısınız? Hangi komutlar kullanılır?
- c) Bootstrap ilerlemiyorsa rendezvous host'tan hangi komutla teşhis paketi alınır? Destek kaydına bu paketle birlikte hangi dosyalar **eklenmez**?
- d) Bu belirtiler, README'deki "teşhisin altın kuralı" ile nasıl ilişkilidir?

---

## Bölüm E — Mülakat Soruları

Her soruya 1–2 dakikalık sözlü teknik mülakat cevabı verir gibi, somut kavram ve gerekçelerle yanıtlayın.

**E1.** (H1, H2) "Bare metal bir OpenShift kurulumu için hangi DNS kayıtları zorunludur? PTR kayıtları neden önemlidir? etcd için SRV kaydı gerekir mi?"

**E2.** (H4, H3) "Agent-based Installer'da bootstrap nerede çalışır? Rendezvous host'un kurulum sırasındaki rolü ve 8090 portu nedir? `install-config.yaml` ile `agent-config.yaml` arasındaki iş bölümü nedir; `compute.replicas` bu yöntemde ne anlama gelir?"

**E3.** (H2, H3) "API yük dengeleyicisinde neden oturum kalıcılığı kullanılmaz, Ingress'te neden önerilir? Sağlık kontrolü hangi yolu yoklar? `platform: none` ile `platform: baremetal` arasındaki fark nedir?"

**E4.** (H7) "Bir müşteri 'kurulum `bootstrap-complete`'te zaman aşımına uğradı' diyor. İlk beş kontrolünüz nedir? Hangi günlükleri toplarsınız, neyi paylaşmazsınız?"

**E5.** (H5, H8) "Agent-based ile Assisted Installer'ı karşılaştırın. Bağlantısız bir sahada hangisi, neden? Bağlantısız kurulumun ek gerekleri nelerdir?"

**E6.** (H6, H8) "UPI'de CSR onayı neden gerekir ve hangi sırayla onaylanır? Kurulumdan sonra bir worker eklemek için hangi altyapı değişikliklerini ve hangi komutları kullanırsınız? Kurulum sonrası devir kaydına parola konur mu?"
