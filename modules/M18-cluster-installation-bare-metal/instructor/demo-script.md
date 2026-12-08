# M18 — Demo Senaryosu

Bu dosya M18'deki eğitmen demolarının adım adım senaryosudur: çalıştırılacak komut, ekranda gösterilecek şey ve o sırada söylenecek söz. Zamanlama `notes.md` bölüm 1'dedir.

| | |
|---|---|
| **Süre** | A ~10 + 10 dk · B ~15 dk · C 180 dk içinde parça parça · D ~10 dk · E ~10 dk · F ~10 dk · G ~30 dk (çoğu bekleme) · H ~30 dk (isteğe bağlı) |
| **Ortam** | A, B, F: eğitmenin RHEL 10 helper'ı (LAB-18-02..04 uygulanmış, LAB-18-06 `0 failed`). C, E, G: ENV-07 (tek host) veya ENV-08 (**henüz kurulmadı**; kurulana kadar kayıtlı kanıtla). D: tarayıcı + Red Hat hesabı. H: helper veya ENV-12 VM |
| **Yetki** | Helper'da `sudo`; cluster'da `kubeadmin` (cluster-admin). Demo G cluster'a bir node ekler; Demo H helper'a bir registry kurar. Diğer demolar yalnızca okur |
| **Durum** | DOCUMENTED (prova edilmedi; bütün çıktılar örnektir) |

> **Uyarı — Ekran paylaşımı:** Paylaşılan terminalde `cat` ile `install-config.yaml`, `auth/kubeadmin-password`, `auth/kubeconfig`, `.openshift_install.log`, `*.ign`, `~/pull-secret.txt`, `auth.json` veya `/var/lib/quay/auth/admin-password` **açılmaz**. `wait-for install-complete` ve `agent wait-for install-complete` son satırlarında `kubeadmin` parolasını açık metin yazar (kapatma seçeneği yoktur); bu komutlar biterken paylaşımı durdurun. Assisted konsolundaki discovery ISO bağlantısı gösterilmez. Demo sırasında bir sır ekrana düşerse kaydı durdurun ve sırrın sızmış sayılacağını sınıfa açıkça söyleyin.

---

## Demodan önce (ders başlamadan)

- [ ] Helper'da `REPO=~/openshift` ve `sudo "$REPO/scripts/m18/preflight-baremetal.sh" --topology ha --variant haproxy --local` → `0 failed`.
- [ ] Ekran paylaşımı için yeni, temiz bir terminal; büyük yazı.
- [ ] HAProxy istatistik sayfası için ayrı bir terminalde SSH tüneli (eğitmen dizüstünde):

```bash
ssh -N -L 9000:127.0.0.1:9000 <KULLANICI>@<HELPER_ADRESI>
```

  **Açıklama:** `-L 9000:127.0.0.1:9000` dizüstündeki 9000 portunu helper'ın yalnızca kendine açık istatistik sayfasına bağlar; `-N` uzak komut çalıştırmaz. Tarayıcıda `http://127.0.0.1:9000/` açılır (yol LAB-18-04'teki yapılandırmaya göre; doğrulanmalı).

- [ ] Demo C/G ortamı varsa: `sudo virsh list --all` ile `ocp-*` makinelerinin kapalı olduğunu ve ISO'nun bağlı olduğunu kontrol edin.

---

## Demo A — Helper doğrulama turu (S2 sonu ve S3 sonu, ~10 + 10 dk)

**Amaç:** "Kurulumun başarısı helper'da başlar" cümlesini her servis için bir komutla göstermek.

**İlk yarı (S2 sonu):**

| # | Komut | Ekranda gösterin | Söyleyin |
|---|---|---|---|
| A1 | `dig +short api.ocp.lab.example.com @192.168.100.10` ve aynısını `api-int` için | İkisi de `192.168.100.10` (V2) | "İki ad aynı adrese gidiyor ama rolleri farklı: `api` dışarıya, `api-int` node'lara." |
| A2 | `dig +short anything.apps.ocp.lab.example.com @192.168.100.10` | Joker kayıt yanıtı | "Console, OAuth ve bütün uygulama Route'ları bu tek kayıtla çözülür." |
| A3 | `dig +short -x 192.168.100.12 @192.168.100.10` | `master1.ocp.lab.example.com.` | "Ters kayıt yanlışsa node yanlış adla kalkar. Bunu LAB-18-13'te bozacağız." |
| A4 | `dig quay.io @192.168.100.10 \| grep -E 'status\|ANSWER'` | `status: NOERROR` | "Helper'ın özyinelemesi bozuksa node'lar release image'ını çekemez; agent konsolunda release image denetimi kırmızı olur." |
| A5 | `chronyc sources` ve `chronyc clients` (sudo) | Üst kaynak `^*`; istemci listesi | "Helper hem istemci hem sunucu. `allow` satırı olmadan node'lara saat vermez." |
| A6 | `"$REPO/scripts/m18/verify-dns.sh" --topology ha \| tail -n 5` | Özet satırı | "Bu betikleri ezberlemeyin; ne ölçtüklerini anlayın. Hangi satır hangi `dig` komutu?" |

**İkinci yarı (S3 sonu):**

| # | Komut | Ekranda gösterin | Söyleyin |
|---|---|---|---|
| A7 | `sudo ss -ltnp \| grep -E ':(6443\|22623\|443\|80\|9000\|8080) '` | HAProxy ve httpd dinleyicileri | "80 HAProxy'de, bu yüzden httpd 8080'de. Port çakışmasını tasarımda çözeriz." |
| A8 | Tarayıcı: istatistik sayfası | Arka uçların hepsi `DOWN` (cluster yok) | "Ön uç dinliyor ama arka uç yok. Kurulum sırasında bunların `UP` olmasını izleyeceğiz (Demo C)." |
| A9 | `sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK` | `CONFIG-OK` (bazı sürümler önce `Configuration file is valid` da yazar) | "Her değişiklikten sonra önce bu, sonra `reload`. Karar çıkış koduyla verilir: RHEL 10.3'teki HAProxy 3.0 geçerli dosyada hiçbir şey yazmaz." |
| A10 | `sudo "$REPO/scripts/m18/verify-lb.sh" --local \| tail -n 8` | firewalld ve SELinux boolean satırları | "Yerel kontroller firewalld bölgesini ve `haproxy_connect_any`'yi okur." |

**Örnek çıktı (A1–A3):**

```text
192.168.100.10
192.168.100.10
192.168.100.10
master1.ocp.lab.example.com.
```

---

## Demo B — Agent dosyalarından ISO'ya (S4, ~15 dk)

**Amaç:** İki dosyanın bir ISO'ya dönüşmesini ve dosyaların tüketilmesini canlı göstermek. Komutlar LAB-18-08 Adım 3–5 ile aynıdır; demo için ayrı bir dizin kullanılır.

> **Not:** Demo C için gerçek ISO'yu sabah üretmiş olmalısınız. Bu demo ayrı bir dizinde (`~/ocp-install/demo-b`) aynı akışı gösterir ve sonunda ISO silinir.

| # | Komut | Ekranda gösterin | Söyleyin |
|---|---|---|---|
| B1 | `mkdir -p ~/ocp-install/demo-b && chmod 700 ~/ocp-install/demo-b && cp "$REPO/modules/M18-cluster-installation-bare-metal/labs/files/lab-18-08/"{install-config.ha.yaml,agent-config.ha.yaml} ~/ocp-install/demo-b/` | — | "Dosyaları repo dışına kopyalıyoruz. Dolduracağımız sırlar repoya asla girmez." |
| B2 | `cd ~/ocp-install/demo-b && mv install-config.ha.yaml install-config.yaml && mv agent-config.ha.yaml agent-config.yaml` | — | "Program bu iki adı arar; başka ad kabul etmez." |
| B3 | LAB-18-08 Adım 3'teki `python3` yer tutucu betiği (dizin yolunu `demo-b` yapın) | `install-config.yaml updated` | "Pull secret'ı ekrana basmadan yerleştirdik. `cat` yok." |
| B4 | `grep -c pullSecret install-config.yaml; mkdir -p ../demo-b-backup && cp -p *.yaml ../demo-b-backup/` | `1` | "Yedek şart: bir sonraki komut bu dosyaları silecek." |
| B5 | `sudo "$REPO/scripts/m18/preflight-baremetal.sh" --topology ha --install-dir ~/ocp-install/demo-b \| sed -n '/== 8/,$p'` | `== 8. Install directory ==` bölümü | "Statik kontrol: yer tutucular gitmiş mi, dizin git deposunda mı?" |
| B6 | `openshift-install agent create image --dir ~/ocp-install/demo-b --log-level=info` | `Generated ISO at …` benzeri satır | Sınıfa sorun: "Şimdi dizinde ne kaldı?" |
| B7 | `ls -la ~/ocp-install/demo-b` | `agent.x86_64.iso`, `auth/`, `rendezvousIP`, `.openshift_install.log`; iki YAML **yok** | "Tüketildi. ISO'nun içinde pull secret ve sertifikalar var; ISO da sırdır. Log dosyası `-rw-r--r--` oluştu; kurulum bitince parolayı da içereceği için hemen `chmod 600` yapıyoruz." |

**Örnek çıktı (B7, kısaltılmış):**

```text
drwx------. 3 user user        ... .
-rw-r--r--. 1 user user 1.2G   ... agent.x86_64.iso
drwxr-x---. 2 user user        ... auth
-rw-r-----. 1 user user   15   ... rendezvousIP
...
```

**Demodan sonra:** `find ~/ocp-install/demo-b ~/ocp-install/demo-b-backup -type f -exec shred -u {} + && rm -rf ~/ocp-install/demo-b ~/ocp-install/demo-b-backup`

---

## Demo C — Çok node kurulumu canlı izleme (S7–S10, 180 dk içinde)

**Amaç:** LAB-18-08 kurulumunun aşamalarını sınıfla birlikte okumak. Eğitmen ISO'yu sabah üretmiş, makineleri öğle arasında açmıştır.

> **Not — Ortam yoksa:** ENV-07/08 kurulana kadar bu demo sahibin kayıtlı kanıtıyla (`evidence/LAB-18-08/`) yapılır. Kanıt da henüz yoksa D13 diyagramı ve LAB-18-08'deki örnek çıktılar "örnek" olduğu söylenerek kullanılır.

| # | Ne zaman | Komut / ekran | Söyleyin |
|---|---|---|---|
| C1 | Açılıştan hemen sonra | Bir makinenin konsolu (`virt-viewer` veya BMC): agent uygulaması (TUI), release image denetimi | "İlk ekran ağ ve release image erişimini sınar. Kırmızıysa helper'ın DNS'ine veya yoluna bakarız." |
| C2 | +5 dk | `openshift-install agent wait-for bootstrap-complete --dir ~/ocp-install/ocp --log-level=info` | "Host'lar rendezvous host'a (master0, 8090) kaydoluyor. Beş host görmeden kurulum başlamaz." |
| C3 | Kayıt sürerken | `ssh core@192.168.100.11 'systemctl list-units --no-pager "agent*" "assisted*" "start-cluster*"'` | "Rendezvous host'ta Assisted Service ve kurulumu başlatan birim çalışıyor. Diğer host'larda yalnızca `agent` birimi var." (Birim adları installer kaynağındaki `data/data/agent/systemd/units` dizininden; çıktısı doğrulanmalı.) |
| C4 | Kurulum başlayınca | İstatistik sayfası | "6443 ve 22623 havuzlarında master'lar teker teker `UP` oluyor. Ingress havuzu henüz `DOWN`; router yok." |
| C5 | `bootstrap-complete` | `wait-for` çıktısının son satırları | "Bootstrap tamam. master0 şimdi kendini kuracak; bu yüzden en son yeniden başlar." |
| C6 | Hemen ardından | `openshift-install agent wait-for install-complete --dir ~/ocp-install/ocp` | "Şimdi Operator'ları bekliyoruz. Bu komut sonunda parolayı yazacak; o an ekranı kapatacağım." |
| C7 | Beklerken | `export KUBECONFIG=~/ocp-install/ocp/auth/kubeconfig; oc get nodes; oc get co \| awk '$3!="True"'` | "Henüz hazır olmayan Operator'lar. Kurulum bitene kadar bu liste kısalır." |
| C8 | Ingress kalkınca | İstatistik sayfası | "443/80 havuzunda worker'lar `UP`: router Pod'ları worker'larda." |
| C9 | `install-complete` | Paylaşım **kapalıyken** `wait-for` son satırları; sonra paylaşımı açıp yalnızca `INFO Install complete!` satırını gösterin | "Son satır `kubeadmin` parolasını açık metin yazar ve aynı satır `.openshift_install.log`'a da düşer. Bu yüzden log dosyası da sırdır: destek kaydına yalnızca maskelenmiş kopyası gider." |
| C10 | Bitiş | `oc get nodes -o wide` | "master0'ın `AGE` değeri diğer master'lardan küçük: rendezvous host en son katıldı (LAB-18-08 Challenge 1)." |

**Örnek çıktı (C9, kısaltılmış):**

```text
INFO Cluster is installed
INFO Install complete!
INFO To access the cluster as the system:admin user when using 'oc', run
INFO     export KUBECONFIG=/home/<KULLANICI>/ocp-install/ocp/auth/kubeconfig
INFO Access the OpenShift web-console here: https://console-openshift-console.apps.ocp.lab.example.com
INFO Login to the console with user: "kubeadmin", and password: "*****-*****-*****-*****"
```

> **Uyarı:** Gerçek `install-complete` çıktısı parolayı her zaman açık metin olarak yazar (yukarıda maskelendi; `openshift/installer` `cmd/openshift-install/command/waitfor.go`, `release-4.22` ve `release-5.0`). Bu adımda ekran paylaşımını kapatın veya çıktıyı paylaşılmayan bir terminalde alın. Parola göründüyse ders sonunda cluster'ı silin veya kimlik sağlayıcı kurulduktan sonra `kubeadmin`'i kaldırın.

---

## Demo D — Assisted Installer konsol turu (S9, ~10 dk)

**Amaç:** Aynı kurulumun SaaS tarafındaki karşılığını göstermek; ABI ile eşleme tablosunu (LAB-18-10 Adım 1) canlı doldurmak.

| # | Ekran | Söyleyin |
|---|---|---|
| D1 | `https://console.redhat.com/openshift/assisted-installer/clusters/~new` | "Aynı motor (Assisted Service), ama Red Hat'in bulutunda. Bu yüzden internet şart." |
| D2 | Cluster ayrıntıları: ad, temel alan, sürüm listesi | "Sürüm listesinde 5.0 görünüyor mu? Görünmüyorsa bu, LAB-18-10'daki 'doğrulanmalı' maddesidir." (Ekran adları doğrulanmalı.) |
| D3 | Statik ağ (NMState YAML) seçeneği | "LAB-18-08'deki `networkConfig` bloğunu buraya yapıştırırsınız; MAC eşlemesi aynı mantık." |
| D4 | Host discovery: "Add hosts" / discovery ISO ekranı | **Bağlantıyı göstermeyin.** "Bu bağlantı pull secret taşır; sohbet kanalına yapıştırmayın." |
| D5 | (Önceden kayıtlı ekran görüntüsü veya kayıt) Host durumları | "`discovering` → `known` / `insufficient`. ABI'de bu doğrulamaları rendezvous host'taki servis yapar." |
| D6 | Cluster tanımını silin | "Deneme tanımlarını bırakmayın." |

---

## Demo E — Kurulum sonrası doğrulama (S11, ~10 dk)

**Amaç:** LAB-18-11'in iskeletini göstermek; öğrenciler sonra kendi cluster'larında tekrarlar.

| # | Komut | Söyleyin |
|---|---|---|
| E1 | `oc get clusterversion` ve `oc adm upgrade` | "Sürüm, kanal ve güncelleme durumu: devir kaydının ilk satırı." |
| E2 | `oc get nodes -L node-role.kubernetes.io/master,node-role.kubernetes.io/worker` | "Rol sayıları planla aynı mı?" |
| E3 | `oc get co --no-headers \| awk '$3!="True" \|\| $4!="False" \|\| $5!="False"'` | "Boş çıktı iyi haberdir." |
| E4 | `oc adm wait-for-stable-cluster --minimum-stable-period 5m --timeout 30m` | "Anlık 'hepsi yeşil' yetmez; beş dakika boyunca kararlı mı?" (Beklerken E5–E6.) |
| E5 | `oc get mcp` ve `oc get csr --no-headers \| awk '$NF=="Pending"'` | "Bekleyen CSR varsa kimden geldiğine bakmadan onaylamayın." |
| E6 | `oc get configs.imageregistry.operator.openshift.io cluster -o jsonpath='{.spec.managementState}{"\n"}'` | "Bare metal'de `Removed` başlar. Hata değil; depolama kararı sizin." |
| E7 | `"$REPO/scripts/m18/cluster-validate.sh" --masters 3 --workers 2 \| tail -n 5` | "Betik bir özettir; kanıt ise yukarıdaki komutların kendisidir." |

---

## Demo F — Helper'ı boz ve teşhis et (S12, ~10 dk)

**Amaç:** LAB-18-13 yöntemini tek kartla göstermek: baseline → `diff` → katman → kanıt → en az yıkıcı düzeltme.

| # | Komut | Söyleyin |
|---|---|---|
| F0 | (Ders öncesi) `sudo "$REPO/scripts/m18/preflight-baremetal.sh" --topology ha --variant haproxy --local > ~/m18/lab-18-13/baseline.txt` | — |
| F1 | Ekran paylaşımı kapalıyken Kart 3B'yi uygulayın: `sudo "$REPO/scripts/m18/break-helper.sh" ntp-allow --confirm` (terminalde `break` yazın) veya LAB-18-13 Ek A'daki elle komutlar | — |
| F2 | `sudo "$REPO/scripts/m18/preflight-baremetal.sh" --topology ha --variant haproxy --local > ~/m18/lab-18-13/now.txt; diff <(grep -E '^(PASS\|WARN\|FAIL)' ~/m18/lab-18-13/baseline.txt) <(grep -E '^(PASS\|WARN\|FAIL)' ~/m18/lab-18-13/now.txt)` | "Betik bize nerede olduğunu söyledi: NTP katmanı. Neden olduğunu biz bulacağız." |
| F3 | `systemctl is-active chronyd; grep -n allow /etc/chrony.conf; sudo chronyc clients` | "Servis çalışıyor ama `allow` satırı yorumda. Çalışan servis ≠ hizmet veren servis." |
| F4 | `sudo sed -i -E 's/^#(allow[[:space:]]+192\.168\.100\.0\/24)/\1/' /etc/chrony.conf && sudo systemctl restart chronyd` | "Yedekten toptan dönmedik; değişen satırı düzelttik." |
| F5 | F2'deki komutları tekrar; F1'i betikle yaptıysanız ardından `sudo "$REPO/scripts/m18/restore-helper.sh" --apply` | "`diff` boş: sağlıklı duruma döndük. Betik, satırı zaten düzelttiğimizi görür ve dokunmaz (`allow line already active`); yalnızca kaydı kapatır." |

---

## Demo G — İkinci gün (day 2) worker ekleme (3. gün, ~30 dk)

**Amaç:** LAB-18-12'yi canlı yürütmek; CSR akışını gerçek nesnelerle göstermek. Komutlar LAB-18-12 Adım 1–9 ile aynıdır.

| # | Adım | Söyleyin |
|---|---|---|
| G1 | LAB-18-12 Adım 1–3: adres boş mu, DNS (A + PTR + seri), HAProxy Ingress havuzu | "Cluster'a dokunmadan önce altyapı. DNS ve LB değişikliği unutulursa node katılır ama trafik gelmez." |
| G2 | Adım 4: `nodes-config.yaml` (MAC, ad, statik ağ) | "Tek fark: bu dosya `agent-config.yaml`'ın host bölümüne benzer, ama cluster zaten var." |
| G3 | Adım 5: `oc adm node-image create --dir … -a …` | "ISO cluster'dan üretilir; bu yüzden cluster-admin gerekir. ISO da sırdır." |
| G4 | Adım 6: makineyi ISO ile açın | — |
| G5 | Adım 7: `oc adm node-image monitor --ip-addresses 192.168.100.23` | "PTR yoksa monitor CSR kontrolünü atlar; DNS'i neden önce yaptığımızı hatırlayın." |
| G6 | Adım 8: `oc get csr`; bir client CSR'ın `spec.username` alanı; onay; sonra serving CSR | "Önce client (node-bootstrapper), sonra serving (`system:node:worker2…`). Bir saatte onaylanmazsa yenileri gelir." |
| G7 | Adım 9: `oc get nodes`; `cluster-validate.sh --masters 3 --workers 3` | "Bu node için Machine veya BareMetalHost nesnesi oluşmadı; envanteri siz tutarsınız." |

---

## Demo H — (isteğe bağlı) `oc-mirror` alt kümesi (S12, ~30 dk)

**Amaç:** LAB-18-15 Bölüm B–C'yi göstermek. Araçlar ders öncesinde indirilmiş olmalıdır.

| # | Adım | Söyleyin |
|---|---|---|
| H1 | LAB-18-15 B.4: `mirror-registry install … -image-archive image-archive.tar` | "İçerideki sunucuda internet yok; registry imajını arşivden yüklüyoruz." Parola satırı ekrana gelirken paylaşımı kapatın. |
| H2 | B.5: güven deposu + `podman login --password-stdin` | "Parola komut satırına yazılmadı; `ps` çıktısında görünmez." |
| H3 | C: `isc-subset.yaml`, `--dry-run`, diske, diskten registry'ye | "Aynı `oc-mirror` ikilisi iki uçta. Farklı sürüm farklı katalog etiketi üretebilir." |
| H4 | `ls …/cluster-resources/`, ITMS içeriği | "Bu dosyalar cluster'a `oc apply` ile verilir. Kurulumda ise IDMS girdileri `imageDigestSources`'a kopyalanır." |
| H5 | D: release kuru çalıştırma, `wc -l mapping.txt` | "Release'in tamamını burada indirmiyoruz. Satır sayısı disk planının başlangıç noktasıdır." |

---

## Demodan sonra temizlik

- [ ] Demo B dizinleri `shred` ile silindi.
- [ ] Demo F: `diff` boş; betikle yapıldıysa `sudo "$REPO/scripts/m18/restore-helper.sh"` "fault recorded" demiyor; baseline dosyası sonraki sınıf için saklanabilir (sır içermez).
- [ ] Demo G: worker2 kalacak mı? Kalmayacaksa LAB-18-12 Temizlik.
- [ ] Demo H: LAB-18-15 Temizlik (registry, sertifika, `/etc/hosts` satırı, `auth.json`) veya bilinçli olarak bırakıldı.
- [ ] Demo D: Assisted konsolundaki deneme cluster tanımları silindi.
- [ ] Gözlenen gerçek çıktılar (sır içermeyen biçimde) `field-notes.md`'ye; temizlenmiş kanıtlar `evidence/` altına.
