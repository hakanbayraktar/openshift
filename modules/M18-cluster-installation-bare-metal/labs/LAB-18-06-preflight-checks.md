# LAB-18-06 — Ön Kontrol: `preflight-baremetal.sh` ile Doğrulama ve Kasıtlı Hatalar

Bu labda LAB-18-02..05'te kurduğunuz helper'ı tek bir ön kontrol (preflight) betiğiyle uçtan uca ölçersiniz. Önce temiz bir raporu nasıl okuyacağınızı öğrenirsiniz. Ardından üç kasıtlı hata üretirsiniz: eksik bir DNS kaydı, SELinux bağlamı bozulmuş bir dosya dizini ve hatalı bir kurulum dizini. Her birinde betiğin ne dediğini okur, nedeni bulur ve düzeltirsiniz. Lab, kendinize koyduğunuz gizli bir hatayla (mini teşhis) biter. Kurulum dizini denetimi sahte değerlerle yapılır; gerçek pull secret gerekmez.

| | |
|---|---|
| **Modül** | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node |
| **Seviye** | Seviye 2 |
| **Süre** | ~30 dk (+ isteğe bağlı mini teşhis ~10 dk) |
| **Uyumlu ortamlar** | RHEL 10 helper: `crc-host` (`ENV-01 (GCP VM)`), `ENV-07 (tek host)` helper VM'i, `ENV-08` helper makinesi |
| **Gerekli yetki** | Helper'da `sudo` yetkili normal kullanıcı. Cluster yetkisi gerekmez |
| **Öğrenci başına ortam** | Kendi helper makinesi |
| **Doğrulama durumu** | DOCUMENTED · VM provası: geçti (2026-12-08) |

## İçindekiler

- [Amaç](#amaç) · [Seviye & Süre](#seviye--süre) · [Ön Koşullar](#ön-koşullar) · [Uyumlu Ortamlar](#uyumlu-ortamlar) · [Senaryo](#senaryo)
- [Adımlar](#adımlar): 1 betiği tanıma · 2 temiz rapor · 3 adres çakışması · 4 hata A: eksik `api-int` · 5 hata B: SELinux ve 403 · 6 hata C: kurulum dizini · 7 kanıtı saklama · 8 mini teşhis
- [Sonuç Doğrulaması](#sonuç-doğrulaması) · [Sık Karşılaşılan Hatalar](#sık-karşılaşılan-hatalar) · [Temizlik](#temizlik) · [Challenge](#challenge) · [Eğitmen Notu](#eğitmen-notu) · [Doğrulama Durumu](#doğrulama-durumu)

## Amaç

Bu lab sonunda:

- Ön kontrol betiğinin bölümlerini, `PASS`/`WARN`/`FAIL`/`INFO` satırlarını ve çıkış kodlarını **yorumlayabileceksiniz**.
- Eksik bir DNS kaydını, yanlış bir SELinux bağlamını ve hatalı bir kurulum dosyasını betik çıktısından **teşhis edip giderebileceksiniz**.
- Bir `WARN` satırının ne zaman gerçek bir sorunu gizlediğini **ayırt edebileceksiniz**.
- Kurulum gününden önce helper'ın hazır olduğunu temizlenmiş bir raporla **kanıtlayabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli + mini teşhis
- **Dağılım:** Adım 1–2 ~8 dk · Adım 3 ~2 dk · Adım 4 ~6 dk · Adım 5 ~5 dk · Adım 6 ~7 dk · Adım 7 ~2 dk · Adım 8 (isteğe bağlı) ~10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] LAB-18-02 (DNS), LAB-18-03 (NTP, httpd, firewalld, SELinux) ve LAB-18-04 (HAProxy) tamamlandı; LAB-18-04'ün sahte arka ucu **temizlendi**. LAB-18-05 isteğe bağlıdır.
- [ ] Ders notunun 5.3 ve 5.12 bölümleri.
- [ ] `~/m18-fw-zone.txt` dosyası var (LAB-18-03 Adım 0).
- [ ] Ön kontrol:

```bash
for s in named chronyd httpd haproxy; do printf '%-8s %s\n' "$s" "$(systemctl is-active "$s")"; done
ip netns list | grep -c m18fake
cat ~/m18-fw-zone.txt
```

**Açıklama:**

- `for … systemctl is-active`: Dört helper servisinin durumu; hepsi `active` olmalı. DNS için `dnsmasq` yolunu seçtiyseniz `named` yerine `dnsmasq` aktiftir.
- `ip netns list | grep -c m18fake`: LAB-18-04'ün sahte arka ucu kaldırılmış olmalı (`0`).
- `cat ~/m18-fw-zone.txt`: LAB-18-03'te bulunan güvenlik duvarı bölgesi.

**Örnek çıktı (`crc-host`):**

```text
named    active
chronyd  active
httpd    active
haproxy  active
0
libvirt
```

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `crc-host` (`ENV-01 (GCP VM)`) | DOCUMENTED · VM provası: geçti (2026-12-08) | Betikler `libvirt` bölgesindeki `reject` kuralını tanır ve servisleri tek tek denetler (LAB-18-03 Adım 6). Helper'da `openshift-install`, `oc`, `nmstatectl` yoksa "1. Host" bölümünde WARN beklenir |
| `ENV-07 (tek host)` helper VM'i | DOCUMENTED | Yok |
| `ENV-08` helper makinesi | DOCUMENTED | Hata A ve B üretim öncesi bir helper'da yapılır; cluster kurulduktan sonra yapmayın |
| Developer Sandbox / OpenShift Local | Uygulanmaz | Helper bir RHEL makinesidir |

## Senaryo

Ege Tekstil'de kurulum yarın sabah. Proje yöneticisi bir soru soruyor: "Helper hazır mı? Kanıtı ne?" Sizin cevabınız, betiğin temiz raporu ve raporu nasıl okuduğunuzu gösteren kısa bir not olacak. Öncesinde, sahada en sık görülen üç hazırlık hatasını bilerek yapıp betiğin onları yakaladığını göreceksiniz.

```mermaid
flowchart LR
    P["preflight-baremetal.sh"] --> H1["1. Host"]
    P --> H2["2. Servisler (--local)"]
    P --> D["3. DNS → verify-dns.sh"]
    P --> L["4. LB → verify-lb.sh"]
    P --> N["5. NTP → verify-ntp.sh"]
    P --> W["6. HTTP"]
    P --> I["7. Ignition (UPI)"]
    P --> C["8. Kurulum dizini (--install-dir)"]
    P --> F["9. Adres çakışması (--check-free-ips)"]
```

Oluşturulacaklar: kalıcı bir değişiklik yok. Kasıtlı hatalar aynı adımda geri alınır. Geçici olarak `~/m18-preflight-test/` dizini (sahte değerli kurulum dosyaları) ve `~/m18-evidence/` altında temizlenmiş raporlar oluşur.

## Adımlar

### Adım 1 — Betiği tanıyın

```bash
cd ~/openshift/scripts/m18
./preflight-baremetal.sh --help
```

**Açıklama:** Betik yalnızca okur: hiçbir ayarı değiştirmez ve sırları ekrana basmaz. Seçenekler:

| Seçenek | Ne ekler |
|---|---|
| `--env DOSYA` | IP/DNS planı. Verilmezse sırayla `$CLUSTER_ENV`, `labs/files/common/cluster.env`, `cluster.env.example` aranır |
| `--topology ha\|compact\|upi\|sno` | Hangi kayıt ve node listesinin denetleneceği (`verify-dns.sh`'ye geçer) |
| `--variant haproxy\|vip` | V2 (helper'da HAProxy, varsayılan) veya V1 (VIP; yük dengeleyici denetimi atlanır) |
| `--local` | Helper'ın kendi servisleri, `haproxy -c`, güvenlik duvarı, `chronyd` sunucu ayarı. Tam set için `sudo` |
| `--zone BÖLGE` | `--local` güvenlik duvarı denetiminin bölgesi |
| `--offline` | Bağlantısız saha: `quay.io` özyineleme denetimini atlar |
| `--install-dir DİZİN` | `agent create image` öncesi `install-config.yaml` ve `agent-config.yaml` statik denetimi |
| `--ignition DOSYA` | UPI: yerel Ignition dosyası ile httpd'den sunulan kopyanın aynı olduğunu (`sha512`) ve yaşını denetler: 12 saatten eskiyse WARN (resmî belge Ignition dosyalarını 12 saat içinde kullanmayı söyler), 24 saatten eskiyse FAIL (sertifikaların süresi dolmuş olabilir) |
| `--check-free-ips` | Node adreslerine `ping`; kurulumdan önce yanıt gelmesi adres çakışması demektir |

Çıkış kodları: `0` FAIL yok (WARN olabilir), `1` en az bir FAIL, `2` kullanım hatası. Satır türleri: `PASS` geçti, `WARN` dikkat (kurulumu tek başına engellemez ama okunmalı), `FAIL` kurulumu engeller, `INFO` bilgi.

### Adım 2 — Temiz rapor

```bash
sudo ./preflight-baremetal.sh --local --zone "$(cat ~/m18-fw-zone.txt)" --topology ha | tee ~/m18-preflight-ha.txt
echo "exit code: ${PIPESTATUS[0]}"
```

**Açıklama:**

- `--local --zone …`: Helper üzerinde çalıştığınız için helper denetimlerini de açar.
- `--topology ha`: 3 control plane + 2 worker planı (LAB-18-08).
- `| tee DOSYA`: Çıktıyı hem ekrana hem dosyaya yazar.
- `${PIPESTATUS[0]}`: Bir boru hattında (`|`) `$?` son komutun (`tee`) kodunu verir. Betiğin kendi kodunu `PIPESTATUS` dizisinin ilk elemanından okursunuz.

**Beklenen:** FAIL yok, çıkış kodu `0`. "1. Host" bölümünde helper'da kurulu olmayan araçlar (`openshift-install`, `oc`, `nmstatectl`) için WARN görebilirsiniz; bu araçlar ISO'yu üreteceğiniz makinede gereklidir (LAB-18-07). LAB-18-05'i yaptıysanız ve dnsmasq DHCP için çalışıyorsa `named and dnsmasq both active` uyarısı da beklenir (LAB-18-05 Adım 7).

**Gerçek çıktı · VM provası 2026-12-08 (RHEL 10.3)** (sağlıklı helper, `--local`; provada ayrıca `--ignition` ile bir test dosyası verildi, bu yüzden "7. Ignition files" bölümü doludur; son satırlar):

```text
== 7. Ignition files ==
PASS  test.ign: valid JSON
PASS  test.ign: served copy matches (sha512) at http://192.168.100.10:8080/ocp/test.ign
INFO  test.ign: local copy is world-readable; it holds cluster credentials, keep the install dir private
preflight-baremetal: 18 passed, 3 warnings, 0 failed
```

Üç uyarı, prova helper'ında `oc`, `openshift-install` ve `nmstatectl` bulunmamasından geldi. Ön kontrol her alt betiğin (`verify-dns`, `verify-lb`, `verify-ntp`) sonucunu **tek satırda** sayar; alt betikte bir WARN varsa özet satırı `WARN  verify-lb: no failed check, 2 warning(s) (see the lines above)` biçimindedir. Bu yüzden toplam sayılar alt betiklerin kendi sayılarından küçüktür.

**Örnek çıktı (`crc-host`, kısaltılmış; bölüm başlıkları ve satır biçimleri betikten, sayılar örnektir):**

```text
== 1. Host ==
PASS  OS: RHEL 10.3
PASS  SELinux: Enforcing
PASS  tool: dig
...
WARN  tool: openshift-install not found (needed on the machine that creates the agent ISO / runs checks)
== 2. Helper services ==
PASS  DNS: named.service active
PASS  service: chronyd active
PASS  service: httpd active
PASS  service: haproxy active
== 3. DNS ==
...
PASS  verify-dns: no failed check
== 4. Load balancer ==
...
PASS  verify-lb: no failed check
== 5. NTP ==
...
PASS  verify-ntp: no failed check
== 6. HTTP file server ==
PASS  GET http://192.168.100.10:8080/ocp/ -> 200
== 7. Ignition files ==
INFO  skipped (UPI only: --ignition <dir>/bootstrap.ign --ignition <dir>/master.ign ...)
== 8. Install directory ==
INFO  skipped (--install-dir DIR)
== 9. Address conflicts ==
INFO  skipped (--check-free-ips)

preflight-baremetal: 17 passed, 3 warnings, 0 failed
exit code: 0
```

SNO köprü labı (LAB-18-07) için de çalıştırın:

```bash
sudo ./preflight-baremetal.sh --local --zone "$(cat ~/m18-fw-zone.txt)" --topology sno | tail -n 3
```

**Açıklama:** `--topology sno` `sno` cluster'ının kayıtlarını denetler. "4. Load balancer" bölümü atlanır, çünkü tek node'lu `platform: none` cluster'ında yük dengeleyici gerekmez; `api` ve `*.apps` doğrudan node'u gösterir.

### Adım 3 — Adres çakışması

```bash
./preflight-baremetal.sh --topology ha --check-free-ips | sed -n '/9. Address/,$p'
```

**Açıklama:** Node adreslerinin her birine tek bir `ping` atar. Kurulumdan **önce** hiçbiri yanıt vermemelidir. Yanıt veren bir adres, ağda o IP'yi kullanan başka bir makine olduğu anlamına gelir; kurulum sırasında rastgele bağlantı kopmalarına yol açar. `sudo` gerekmez.

**Örnek çıktı** (satır biçimi betikten; provada bir adres yanıt verdiğinde `WARN  192.168.100.11 answers ping: already in use (fine only if that node is installed already)` görüldü):

```text
== 9. Address conflicts ==
PASS  192.168.100.11 does not answer ping (looks free)
PASS  192.168.100.12 does not answer ping (looks free)
PASS  192.168.100.13 does not answer ping (looks free)
PASS  192.168.100.21 does not answer ping (looks free)
PASS  192.168.100.22 does not answer ping (looks free)
```

> **Not:** LAB-18-04'ün sahte arka ucunu temizlemediyseniz `192.168.100.21 answers ping` uyarısını görürsünüz. Bu, çakışma denetiminin işe yaradığının canlı bir örneğidir. LAB-18-04 temizliğini yapın ve tekrar çalıştırın. `ping`'e yanıt vermeyen ama IP'yi kullanan cihazlar da olabilir. Bu denetim bir ipucudur, kesin kanıt değildir; ENV-08'de ağ ekibinin IP kayıtlarıyla karşılaştırın.

### Adım 4 — Hata A: eksik `api-int` kaydı

`api-int`, node'ların Machine Config Server'a (22623) ve API'ye iç ağdan ulaştığı addır. Kayıt yoksa node'lar yapılandırmalarını alamaz ve kuruluma katılamaz. Kaydı bilerek devre dışı bırakın.

**BIND yolu:**

```bash
Z=/var/named/lab.example.com.zone
OLD="$(sudo awk '/; serial/ {print $1}' "$Z")"; NEW=$((OLD + 1))
sudo sed -i -e "s/${OLD}  ; serial/${NEW}  ; serial/" -e 's/^\(api-int\.ocp[[:space:]]\)/;M18-BREAK \1/' "$Z"
sudo named-checkzone lab.example.com "$Z" && sudo rndc reload lab.example.com
```

**Açıklama:**

- `OLD`/`NEW`: Bölge dosyasındaki güncel seri numarasını okur ve bir artırır. LAB-18-02'de seriyi değiştirmiş olabilirsiniz; komut bu yüzden sabit bir değer varsaymaz. `/var/named` normal kullanıcıya kapalı olduğu için `awk` da `sudo` ile çalışır.
- İkinci `sed` ifadesi: `api-int.ocp` ile başlayan satırın başına `;M18-BREAK ` ekler. `;` bölge dosyasında yorum demektir, yani kayıt devre dışı kalır. İşaret, geri alırken satırı bulmayı kolaylaştırır.
- `named-checkzone && rndc reload`: Dosya geçerliyse bölgeyi yeniden yükler.

**`dnsmasq` yolu:** `sudo sed -i 's|^address=/api-int\.ocp\.|#M18-BREAK address=/api-int.ocp.|' /etc/dnsmasq.d/ocp-dns.conf && sudo systemctl restart dnsmasq`

Betiği çalıştırın:

```bash
./preflight-baremetal.sh --topology ha | grep -E 'FAIL|api-int|preflight-baremetal:'
echo "exit code: ${PIPESTATUS[0]}"
```

**Örnek çıktı** (ilk satır VM provasında birebir gözlendi; diğer satırlar ve sayılar örnektir):

```text
FAIL  A    api-int.ocp.lab.example.com: no answer (expected 192.168.100.10)
FAIL  verify-dns: at least one check failed (see the lines above)
FAIL  TCP  api-int.ocp.lab.example.com:22623 not reachable (Machine Config Server): DNS, firewalld, HAProxy running?
FAIL  verify-lb: at least one check failed (see the lines above)
preflight-baremetal: 37 passed, 1 warnings, 4 failed
exit code: 1
```

**Okuma:** Tek bir eksik kayıt iki bölümde FAIL üretti. Yük dengeleyici denetimi `api-int` adıyla bağlandığı için o da başarısız oldu, oysa HAProxy sağlam. Her zaman **ilk** FAIL'den başlayın; sonrakiler çoğu zaman onun sonucudur. PTR denetimi geçer, çünkü ters bölgedeki `api-int` kaydına dokunmadınız.

Geri alın ve doğrulayın:

```bash
OLD="$(sudo awk '/; serial/ {print $1}' "$Z")"; NEW=$((OLD + 1))
sudo sed -i -e "s/${OLD}  ; serial/${NEW}  ; serial/" -e 's/^;M18-BREAK //' "$Z"
sudo named-checkzone lab.example.com "$Z" && sudo rndc reload lab.example.com
dig @192.168.100.10 api-int.ocp.lab.example.com +short
```

**`dnsmasq` yolu:** `sudo sed -i 's|^#M18-BREAK ||' /etc/dnsmasq.d/ocp-dns.conf && sudo systemctl restart dnsmasq`

**Açıklama:** Seri yine artırılır (geri dönüş de bir değişikliktir) ve işaret kaldırılır. `dig` `192.168.100.10` yazmalıdır.

### Adım 5 — Hata B: SELinux bağlamı ve gizlenen 403

Ev dizininde hazırlanıp `mv` ile taşınan bir dizinin bağlamını taklit edin:

```bash
sudo chcon -t user_home_t /var/www/html/ocp
ls -dZ /var/www/html/ocp
./preflight-baremetal.sh --topology ha | sed -n '/6. HTTP/,/7. Ignition/p'
echo "exit code: ${PIPESTATUS[0]}"
```

**Açıklama:**

- `chcon -t user_home_t DİZİN`: Dizinin SELinux türünü geçici olarak değiştirir. Burada, ev dizininden `mv` ile gelmiş bir dizinin bağlamını taklit eder. `chcon` ile yapılan değişiklik `restorecon` ile geri alınır.
- Betik, dosya sunucusunun kök adresinden `403` alır ve bunu **WARN** olarak yazar. Çünkü `403`, dizin listelemesinin kapalı olması veya istemcinin `Require ip` dışında olması gibi zararsız nedenlerle de oluşabilir.

**Örnek çıktı (doğrulanmadı):**

```text
system_u:object_r:user_home_t:s0 /var/www/html/ocp
== 6. HTTP file server ==
WARN  GET http://192.168.100.10:8080/ocp/ -> 403 (directory listing off, or this host is outside 'Require ip')
== 7. Ignition files ==
exit code: 0
```

**Okuma:** Çıkış kodu `0`, yani "FAIL yok". Ama bu dizinden Ignition veya PXE dosyası indirilemez; UPI'de ve PXE'de kurulum ilk dakikada durur. Ders: WARN satırlarını tek tek okuyun ve nedenini bilmediğiniz bir WARN'ı geçmeyin. Nedeni kanıtlayın:

```bash
curl -sI http://192.168.100.10:8080/ocp/ | head -n 1
sudo ausearch -m AVC -ts recent -c httpd | tail -n 2
```

**Açıklama:** `curl -sI` durum kodunu, `ausearch` SELinux reddini gösterir (`tcontext=…user_home_t`). Kanıt SELinux'u gösteriyor; listeleme ayarı veya `Require ip` değil.

Düzeltin:

```bash
sudo restorecon -Rv /var/www/html/ocp
./preflight-baremetal.sh --topology ha | sed -n '/6. HTTP/,/7. Ignition/p'
```

**Örnek çıktı:**

```text
Relabeled /var/www/html/ocp from unconfined_u:object_r:user_home_t:s0 to unconfined_u:object_r:httpd_sys_content_t:s0
== 6. HTTP file server ==
PASS  GET http://192.168.100.10:8080/ocp/ -> 200
== 7. Ignition files ==
```

### Adım 6 — Hata C: kurulum dizini (sahte değerlerle)

`openshift-install agent create image` çalıştırılmadan önce iki YAML dosyasında yapılan hatalar, en pahalı hatalardır: ISO üretilir, makineler açılır ve sorun ancak dakikalar sonra ortaya çıkar. Betiğin `--install-dir` denetimi bu hataların bir kısmını önceden yakalar. Burada **gerçek pull secret kullanmazsınız**; denetim yalnızca metni okur.

Önce dizinin repo içinde olmasının ne dediğini görün:

```bash
./preflight-baremetal.sh --topology sno --install-dir ~/openshift/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-07 | sed -n '/8. Install/,/9. Address/p'
```

**Açıklama:** Örnek dosyaların bulunduğu dizin bir git çalışma ağacının içindedir. Betik bunu FAIL olarak işaretler, çünkü kurulum dizinine pull secret, kubeconfig ve Ignition dosyaları girecektir ve bunlar asla commit edilmemelidir. Dosya adları da beklenenden farklıdır (`install-config.sno.yaml`), bu yüzden "not found" FAIL'leri de görürsünüz.

**Örnek çıktı (doğrulanmadı):**

```text
== 8. Install directory ==
FAIL  install dir is inside a git work tree; move it out (pull secret, kubeconfig, Ignition must never be committed)
FAIL  install-config.yaml not found in /home/<kullanıcı>/openshift/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-07 (already consumed by a previous 'agent create image'?)
FAIL  agent-config.yaml not found in /home/<kullanıcı>/openshift/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-07
== 9. Address conflicts ==
```

Şimdi repo dışında bir test dizini hazırlayın:

```bash
F=~/openshift/modules/M18-cluster-installation-bare-metal/labs/files
mkdir -p ~/m18-preflight-test
cp "$F/lab-18-07/install-config.sno.yaml" ~/m18-preflight-test/install-config.yaml
cp "$F/lab-18-07/agent-config.sno.yaml" ~/m18-preflight-test/agent-config.yaml
./preflight-baremetal.sh --topology sno --install-dir ~/m18-preflight-test | sed -n '/8. Install/,/9. Address/p'
```

**Açıklama:** Örnek dosyalar değiştirilmeden kopyalanır. Betik, yer tutucuların (`<PULL_SECRET_JSON>`, `<SSH_PUBLIC_KEY>`) değiştirilmediğini FAIL olarak yakalar. Dosyalar herkesin okuyabileceği izinlerle (`644`) oluştuğu için de bir WARN verir.

**Örnek çıktı** (iki FAIL satırı ve `apiVersion v1beta1` satırı VM provasında birebir gözlendi; provada `ha` dosyaları kullanıldığı için `rendezvousIP` orada `192.168.100.11` idi):

```text
== 8. Install directory ==
PASS  install dir is not inside a git work tree
FAIL  install-config.yaml: <PULL_SECRET_JSON> placeholder not replaced
FAIL  install-config.yaml: <SSH_PUBLIC_KEY> placeholder not replaced
PASS  install-config.yaml: metadata.name sno found
PASS  install-config.yaml: baseDomain lab.example.com
WARN  install-config.yaml is world-readable and contains the pull secret (chmod 600)
PASS  agent-config.yaml: apiVersion v1beta1
PASS  agent-config.yaml: rendezvousIP 192.168.100.30
```

Yer tutucuları açıkça **sahte** değerlerle doldurun ve izinleri düzeltin:

```bash
FAKE_AUTH=$(printf 'fake:fake' | base64)
sed -i -e "s|<PULL_SECRET_JSON>|{\"auths\":{\"example.invalid\":{\"auth\":\"${FAKE_AUTH}\"}}}|" \
       -e 's|<SSH_PUBLIC_KEY>|ssh-ed25519 AAAAC3NzaFAKEFAKEFAKE m18-preflight-test|' ~/m18-preflight-test/install-config.yaml
chmod 600 ~/m18-preflight-test/*.yaml
./preflight-baremetal.sh --topology sno --install-dir ~/m18-preflight-test | grep -cE '^FAIL.*(install-config|agent-config)'
```

**Açıklama:**

- `FAKE_AUTH=$(printf 'fake:fake' | base64)`: "fake:fake" metninin base64 karşılığını üretir. Bu bir kimlik bilgisi değildir; yalnızca biçim denetiminden geçer.
- `sed -i -e … -e …`: İki yer tutucuyu sahte değerlerle değiştirir. `example.invalid` hiçbir zaman var olmayacak bir alan adıdır. Bu dosyayla `openshift-install` **çalıştırmayın**.
- `chmod 600`: Dosyaları yalnızca sahibinin okuyabileceği hâle getirir. Gerçek kurulumda zorunlu bir alışkanlıktır.
- `grep -c`: Kurulum dosyalarıyla ilgili FAIL sayısı; `0` olmalı.

Şimdi gerçekte sık yapılan iki hatayı ekleyin:

```bash
sed -i 's|cidr: 192.168.100.0/24|cidr: 10.88.0.0/24|' ~/m18-preflight-test/install-config.yaml
sed -i 's|^apiVersion: v1beta1|apiVersion: v1alpha1|' ~/m18-preflight-test/agent-config.yaml
./preflight-baremetal.sh --topology sno --install-dir ~/m18-preflight-test | sed -n '/8. Install/,/9. Address/p'
```

**Açıklama:**

- Birinci hata: makine ağı `10.88.0.0/24` yapıldı. Agent kurulumu sırasında Podman'ın varsayılan ağı `10.88.0.0/16`'dır; çakışan bir makine ağı kurulumu bozar (ders notu 5.4). Ayrıca node adresi (`192.168.100.30`) artık makine ağının içinde değildir.
- İkinci hata: `AgentConfig` için eski `apiVersion`. Bazı belge örnekleri hâlâ `v1alpha1` gösterir; kurs `v1beta1` kullanır. Betik bunu WARN olarak işaretler.

**Örnek çıktı (kısaltılmış, doğrulanmadı):**

```text
FAIL  install-config.yaml: a network overlaps 10.88.0.0/16 (Podman default network)
WARN  agent-config.yaml: apiVersion is not v1beta1
```

> **Not — Betiğin sınırları:** `--install-dir` denetimi metin tabanlıdır. YAML sözdizimini, MAC adreslerinin gerçek makinelerle eşleşmesini veya `machineNetwork`'ün node IP'sini kapsayıp kapsamadığını denetlemez. Asıl doğrulamayı `openshift-install agent create image` ISO'yu üretirken ve Assisted Service node'ları keşfederken yapar (ders notu 5.5). Betik ucuz ve hızlı bir ilk filtredir.

Test dizinini silin:

```bash
rm -rf ~/m18-preflight-test
```

### Adım 7 — Kanıtı saklayın

Kurulum öncesi temiz raporu saklayın. Kanıtta gerçek alan adı, IP ve MAC görünmemelidir. Kursun örnek planı (`lab.example.com`, `192.168.100.0/24`) zaten temsilîdir. `ENV-08`'de kendi değerlerinizi maskeleyin:

```bash
mkdir -p ~/m18-evidence/LAB-18-06
sudo ./preflight-baremetal.sh --local --zone "$(cat ~/m18-fw-zone.txt)" --topology ha --check-free-ips 2>&1 \
  | sed -E 's/\x1b\[[0-9;]*m//g' \
  | sed -E 's/([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}/XX:XX:XX:XX:XX:XX/g' \
  > ~/m18-evidence/LAB-18-06/preflight-ha.txt
tail -n 1 ~/m18-evidence/LAB-18-06/preflight-ha.txt
```

**Açıklama:**

- `2>&1`: Hata akışını da dosyaya alır.
- Birinci `sed`: Terminal renk kodlarını (ANSI) temizler; dosya düz metin olur.
- İkinci `sed`: MAC biçimindeki her şeyi maskeler.
- `ENV-08`'de ayrıca kendi alan adınızı ve IP bloğunuzu değiştirin, örneğin `sed -e 's/sirket\.local/lab.example.com/g'`.
- Bu dosya sahibin gözden geçirmesinden sonra repodaki `evidence/LAB-18-06/` altına konur. Pull secret, kubeconfig veya parola içermediğini kontrol edin (betik bunları basmaz).

### Adım 8 — Mini teşhis (isteğe bağlı)

Bir arkadaşınızdan veya eğitmeninizden helper'ınıza gizli bir hata koymasını isteyin. Kendi başınıza çalışıyorsanız aşağıdaki komut dört helper servisinden birini rastgele durdurur ve hangisi olduğunu söylemez:

```bash
sudo systemctl stop "$(printf '%s\n' named chronyd httpd haproxy | shuf -n 1)"; clear
```

**Açıklama:** `shuf -n 1` listeden rastgele bir satır seçer. `clear` ekranı temizler, böylece komutun hangi servisi seçtiğini görmezsiniz. DNS için `dnsmasq` yolundaysanız listede `named` yerine `dnsmasq` yazın.

Görev: yalnızca ön kontrol betiğini ve onun önerdiği komutları kullanarak hatayı bulun, düzeltin ve temiz raporu tekrar alın. Bulana kadar `systemctl status` ile servislere tek tek bakmayın; amaç betiğin çıktısını okumaktır. Düzeltmeden önce çıktıdaki **ilk** FAIL satırını ve neden o satır olduğunu not edin.

## Sonuç Doğrulaması

- [ ] Adım 2'deki rapor FAIL içermiyor, çıkış kodu `0`; her WARN satırının nedenini açıklayabiliyorsunuz.
- [ ] Hata A'da `api-int` için FAIL gördünüz, kaydı geri yüklediniz; `dig` `192.168.100.10` döndürüyor.
- [ ] Hata B'de 403'ün WARN olarak geldiğini gördünüz, nedenini `ausearch` ile kanıtlayıp `restorecon` ile düzelttiniz.
- [ ] Hata C'de repo içi dizin, yer tutucu, izin, `10.88.0.0/16` çakışması ve `apiVersion` bulgularını gördünüz; `~/m18-preflight-test` silindi.
- [ ] `~/m18-evidence/LAB-18-06/preflight-ha.txt` var; son satırında `0 failed` yazıyor.
- [ ] `getenforce` → `Enforcing`.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `ERROR: unknown argument` (çıkış kodu 2) | Seçenek yanlış yazıldı | `--help`; `--topology` değerleri yalnızca `ha`, `compact`, `upi`, `sno` |
| Güvenlik duvarı ve `haproxy -c` denetimleri `INFO … skipped` | `sudo` olmadan çalıştırıldı | `--local` ile birlikte `sudo` kullanın |
| `exit code: 0` ama hata olduğu biliniyor | `$?`, `tee`'nin kodunu verdi | `${PIPESTATUS[0]}` kullanın |
| `rndc reload` sonrası değişiklik görünmüyor | Seri artmadı (desen eşleşmedi) | `sudo grep serial /var/named/lab.example.com.zone`; Adım 4'teki `OLD`/`NEW` değerlerini `echo` ile kontrol edin |
| Hata A sonrası `api-int` hâlâ çözülüyor | Helper'ın veya istemcinin önbelleği | `sudo rndc flush`; betik doğrudan helper DNS'ine sorar, önbellek etkisi kısa sürer |
| `restorecon` sonrası hâlâ 403 | Dizin içindeki dosyaların bağlamı da yanlış | `sudo restorecon -Rv /var/www/html/ocp` (`-R` önemli) |
| `WARN  git not found; cannot check that the install dir is outside a git work tree` | Helper'da `git` kurulu değil; betik bu durumda dizinin bir git çalışma ağacında olup olmadığını denetleyemez | `sudo dnf -y install git` veya dizini kendiniz kontrol edin. Eski sürümde bu durum yanlışlıkla PASS veriyordu (2026-12-08 provasında düzeltildi) |
| `--install-dir` "not found" diyor | Dosya adları `install-config.yaml` / `agent-config.yaml` değil, ya da `agent create image` dosyaları zaten tüketti | `ls -l <dizin>`; yedekten geri kopyalayın |
| Mini teşhiste servis bulundu ama başlamıyor | Önceki adımlardan kalan bir değişiklik (ör. `;M18-BREAK`) | `sudo grep -n M18-BREAK /var/named/*.zone /etc/dnsmasq.d/*.conf 2>/dev/null` |

## Temizlik

Bu lab kalıcı bir değişiklik bırakmaz. Kontrol edin:

```bash
sudo grep -rn 'M18-BREAK' /var/named/lab.example.com.zone /etc/dnsmasq.d/ 2>/dev/null | wc -l
ls -dZ /var/www/html/ocp
ls -d ~/m18-preflight-test 2>/dev/null || echo "test dir removed"
for s in named chronyd httpd haproxy; do printf '%-8s %s\n' "$s" "$(systemctl is-active "$s")"; done
```

**Açıklama:** Kasıtlı hata işareti kalmamalı (`0`). Dizin bağlamı `httpd_sys_content_t` olmalı. Test dizini silinmiş olmalı. Mini teşhisten sonra dört servis yeniden `active` olmalı. Değilse `sudo systemctl start <servis>`.

`~/m18-evidence/` ve `~/m18-preflight-ha.txt` dosyalarını kanıt olarak saklayabilir veya silebilirsiniz. İçlerinde sır yoktur. Helper servisleri sonraki lablarda kullanılır; kaldırmayın.

## Challenge

1. **Kendi kasıtlı hatanız:** Betiğin yakalamadığı bir helper hatası bulun (ipucu: helper'la node'lar arasındaki ağda ayrı bir güvenlik duvarı olması; bölge dosyası değiştirilip seri numarası artırılmadan ve `rndc reload` yapılmadan bırakılması, yani diskteki dosya ile named'in yayınladığı verinin farklı olması; NTP saat farkı). Not: ters kaydın yanlış ada işaret etmesi bu listede **yoktur**, çünkü `verify-dns.sh` PTR yanıtını beklenen adla karşılaştırır ve bu hatayı yakalar. Hatayı üretin ve betiğin neden yakalamadığını açıklayın. Yakalaması için hangi denetimin eklenmesi gerektiğini bir paragrafla önerin. Bu öneriler kursun betik geliştirmesine geri beslenir.
2. **Kompakt ve V1 için ön kontrol:** `--topology compact` ve `--variant vip` ile çalıştırın. Hangi bölümler değişti, hangi denetimler atlandı? V1'de VIP adreslerinin `--check-free-ips` ile neden denetlendiğini açıklayın.
3. **Bağlantısız saha:** `--offline` seçeneği hangi denetimi atlıyor? Bağlantısız bir sahada (LAB-18-15; ders notu §5.12) helper'a ek olarak hangi servis gerekir ve bu betik onu denetliyor mu?

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 2'deki raporu okumak düşündüğünüzden uzun sürer. Bölüm bölüm yansıtıp her satır türünü (`PASS/WARN/FAIL/INFO`) sınıfla birlikte okuyun. Hata A ve B hızlıdır; Hata C'de `10.88.0.0/16` konusunu ders notu 5.4 ile bağlayın.
- **Canlı demo:** Hata A'yı yansıtın ve FAIL'lerin zincirlenmesini gösterin (DNS → LB). "Hangi FAIL'den başlarsınız?" diye sorun. Hata B'de çıkış kodunun `0` olduğunu vurgulayın: otomasyonda yalnızca çıkış koduna bakmak bu hatayı kaçırır.
- **Vurgulanacak noktalar:** (1) İlk FAIL'den başla. (2) WARN'ın nedenini bil. (3) Betik okuyucudur, düzeltici değil; önerdiği komutu anlayarak çalıştır. (4) Kurulum dizini repo dışında ve `600` izinli olur. (5) Kanıt temizlenmiş saklanır.
- **Sınıfa sorular:** "Ön kontrol temizse kurulum kesin başarılı olur mu?" (hayır: BMC, disk, MAC, firmware, kablolama denetlenmez) · "Bu betiği CI'da çalıştırsaydınız hangi çıkış kodunda süreci durdururdunuz?"
- **Takılma noktaları:** `PIPESTATUS` yerine `$?` okumak; seri numarası deseninin eşleşmemesi (iki boşluk); `--local`'ı `sudo`'suz çalıştırmak; mini teşhiste doğrudan `systemctl status`'a gitmek.
- **Sınıfta mini teşhis:** Öğrenciler çiftler hâlinde birbirinin helper'ına hata koyabilir. Hata listesi ve geri alma komutları eğitmen notlarındadır (`instructor/notes.md`).

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Kaynak inceleme | `DOCUMENTED` · teknik inceleme bulguları işlendi (2026-12-08) |
| Tarih | 2026-12-08 |
| Ortam | `crc-host`, RHEL 10.3, SELinux Enforcing; node'lar yerine ağ ad alanı içindeki adresler |
| Ürün sürümleri | RHEL 10.3 |
| Kanıt | Prova çıktıları lab metnine "Gerçek çıktı" etiketiyle işlendi; temizlenmiş kanıt dosyası (`evidence/LAB-18-06/`) henüz yok |
| Statik kontrol | Betik seçenekleri, bölümleri ve ileti metinleri `scripts/m18/preflight-baremetal.sh`, `verify-dns.sh`, `verify-lb.sh`, `verify-ntp.sh` kaynak kodundan okundu; `10.88.0.0/16` ve `v1beta1` kuralları `openshift-docs` (`agent-install-networking.adoc`, `agent-configuration-parameters.adoc`, iki dal) ile karşılaştırıldı. Komutlar çalıştırılmadı. |
| Açık engeller | VM provası (2026-12-08): sağlıklı helper `--local` 18/3/0; yer tutuculu `--install-dir` 2 FAIL; `--check-free-ips` WARN; `--variant vip --topology upi` kullanım hatası (çıkış kodu 2); Ignition yaşı 1 saat PASS, 13 saat WARN, 25 saat FAIL; `api-int` arızası FAIL. Gözlenmedi: bu labdaki komut dizisinin tamamı sırasıyla (ör. Hata A'da LB denetiminin de FAIL vermesi, Hata B'de `chcon` sonrası WARN, `10.88.0.0/16` ve `v1alpha1` bulguları, `shuf` ile mini teşhis) |

## Kaynaklar

- Kursun betikleri: `scripts/m18/preflight-baremetal.sh`, `verify-dns.sh`, `verify-lb.sh`, `verify-ntp.sh`, `lib-m18.sh`
- ISO oluşturmadan önceki doğrulamalar: `openshift-docs` → `modules/validations-before-agent-iso-creation.adoc` — `enterprise-4.22`, `enterprise-5.0`, 2026-12-08
- Agent ağ gereksinimleri (`10.88.0.0/16`): `modules/agent-install-networking.adoc` — 2026-12-08
- `AgentConfig` parametreleri: `modules/agent-configuration-parameters.adoc` — 2026-12-08
- DNS gereksinimleri: `modules/agent-install-dns-none.adoc` — 2026-12-08
