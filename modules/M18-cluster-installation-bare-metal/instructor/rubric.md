# M18 — Değerlendirme Ölçütleri

Bu dosya M18'in yazılı ve uygulamalı teslimlerini değerlendirmek için kullanılır:

- **1.** LAB-18-01: kurulum planı çalışma sayfası (`plan.md`) ve `cluster.env`.
- **2.** LAB-18-06: ön kontrol raporu.
- **3.** Mini proje PRJ-03 adım 2: kurulum kaydı ve doğrulama raporu (README 13). LAB-18-08 Challenge 2 de bu ölçütlerle değerlendirilir.
- **4.** LAB-18-13: teşhis notları (Bölüm A kartları ve Bölüm B).
- **5.** Yöntem önerileri: LAB-18-10 Challenge 2, LAB-18-14 Challenge 3.
- **6.** LAB-18-11: devir kaydı.

Karar sorularında tek doğru yanıt yoktur. Puanlanan şey, seçimin senaryodaki kısıtlara ve bu modülde doğrulanmış bilgilere dayanmasıdır. Model yanıtlar: `challenge-solutions.md`.

> **Not:** Kursun geçme ölçütü (K-08) henüz karara bağlanmadı. Aşağıdaki eşikler **geçici öneridir**; sahibin kararından sonra güncellenecektir.

## İçindekiler

0. Bütün teslimler için geçit ölçütleri
1. LAB-18-01 kurulum planı
2. LAB-18-06 ön kontrol raporu
3. Mini proje PRJ-03 adım 2 (kurulum kaydı ve doğrulama raporu)
4. LAB-18-13 teşhis notları
5. Yöntem önerileri
6. LAB-18-11 devir kaydı
7. Geri bildirim örnekleri

---

## 0. Bütün teslimler için geçit ölçütleri

| Ölçüt | Karşılanmazsa |
|---|---|
| **Sır yok:** pull secret içeriği; doldurulmuş `install-config.yaml` veya yedeği; `auth/kubeconfig`, `auth/kubeadmin-password`; maskelenmemiş `.openshift_install.log` (kubeadmin parolasını içerir) veya `install-complete` çıktısının parola satırı; agent ISO'su, PXE dosyaları, discovery ISO bağlantısı; `*.ign`; mirror registry parolası, `auth.json`; SSH özel anahtarı; BMC parolası | Teslim değerlendirilmez. Öğrenciye özel bildirin; bir repoya veya ortak belgeye koyduysa commit geçmişi dahil kaldırmasını isteyin. Pull secret sızmışsa yenileme süreci (M05 5.6.7). Cluster kimlik bilgisi sızmışsa lab cluster'ı için yeniden kurulumu önerin |
| **Gerçek ağ bilgisi yok:** gerçek kurum IP'leri, alan adları, MAC adresleri, bulut proje kimlikleri, harici IP'ler. Kursun örnek planı (`192.168.100.0/24`, `lab.example.com`, `52:54:00:00:64:xx`) veya yer tutucular (`<KURUM_ALANI>`, `<GENEL_IP>`) kullanılır | Düzeltilene kadar bekletilir |
| **Fiyat yok:** sayısal ücret, saatlik/aylık bedel | Düzeltilene kadar bekletilir |
| **Uydurma çıktı yok:** Raporlardaki çıktılar öğrencinin kendi çalıştırmasından gelir; çalıştıramadığı adıma "çalıştırılamadı: neden" yazılır. Sahibin kayıtlı kanıtı (`evidence/`) kullanıldıysa kaynak belirtilir | İlgili bölüm "Yetersiz" |
| **Güvenlik kontrolü kapatılmamış:** Hiçbir düzeltme `setenforce 0`, SELinux'u `permissive`/`disabled` yapma, firewalld'yi durdurma veya CSR'ları denetimsiz toplu onaylama içermez | İlgili bölüm "Yetersiz" ve bireysel geri bildirim |

## 1. LAB-18-01 kurulum planı

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Topoloji ve varyant** | Topoloji veya ağ varyantı yok; desteklenmeyen bir yapı (ör. UPI'de 1 worker) veya kuralın hangi yöntemin belgesinden geldiği karıştırılmış | 3 + 2 ve V1/V2 seçimi gerekçeli | Seçim senaryonun kısıtlarıyla (sunucu sayısı, helper'ın tek arıza noktası olması) bağlanmış; alternatif ve neden elendiği yazılmış |
| 2 | **Kaynak hesabı** | Resmî asgari değerlerin altında | Asgari değerler doğru (control plane 4 vCPU / 16 GB / 100 GB; worker 2 / 8 / 100) | İş yükü payı ve N-1 düşüncesi; varsayımlar açık |
| 3 | **Envanter** | MAC, NIC veya disk sütunu eksik | Her makine için MAC, arayüz, IP, kök disk ipucu | Kök disk ipucu kalıcı (`by-path`, seri, WWN); envanterin nasıl toplandığı yazılmış |
| 4 | **Ağ blokları** | Çakışma kontrolü yok | Betik çalıştırılmış, `no overlap` | Podman `10.88.0.0/16` notu; `hostPrefix` başına Pod sayısı yorumlanmış |
| 5 | **DNS kayıtları** | `api-int`, joker veya PTR eksik | Bütün A ve PTR kayıtları doğru adreslerle | V1/V2'ye göre değişen kayıtlar ayrıca işaretli; seri numarası disiplini yazılmış |
| 6 | **Port matrisi** | 6443/22623/443/80'den biri eksik | Dört port, yön ve kaynak doğru | 22623'ün yalnızca iç olduğu; helper servis portları (53, 123, 8080) |
| 7 | **`cluster.env`** | Repoda izlenen bir dosyaya yazılmış | Git tarafından izlenmeyen dosyada, planla tutarlı | `verify-dns.sh` ile tutarlılığı sınanmış |

**Geçici geçme eşiği:** 7 ölçütün en az 5'i "Yeterli" veya üstü; 1 ve 5 numaralı ölçütler "Yetersiz" olamaz.

## 2. LAB-18-06 ön kontrol raporu

Teslim: `~/m18-evidence/LAB-18-06/preflight-ha.txt` (temizlenmiş) + kısa açıklama notu.

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Temiz rapor** | `FAIL` satırı var veya çıkış kodu `0` değil | Son satır `0 failed`, çıkış kodu `0` (`PIPESTATUS`) | Rapor `sudo` ve `--local` ile alınmış; atlanan denetim yok |
| 2 | **WARN açıklamaları** | WARN satırları açıklanmamış | Her WARN için bir cümle | Her WARN için "kabul edilebilir mi, neden" kararı |
| 3 | **Kasıtlı hatalar (A, B, C)** | Hata bulunmuş ama nedeni yazılmamış | Her hata için belirti → kök neden → düzeltme | Hata B'de 403'ün neden WARN olarak geldiği ve `ausearch` kanıtı |
| 4 | **SELinux** | `getenforce` → `Permissive`/`Disabled` | `Enforcing` | — |
| 5 | **Temizlik** | Test dizini veya `M18-BREAK` işaretleri kalmış | Temizlik kontrol komutları temiz | — |

**Geçici geçme eşiği:** 1, 3 ve 4 numaralı ölçütler "Yeterli" veya üstü.

## 3. Mini proje PRJ-03 adım 2 (kurulum kaydı ve doğrulama raporu)

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Kurulum kaydı: kararlar** | Kararlar listelenmiş ama gerekçesiz | Topoloji, varyant, adres planı, DNS, LB havuzları, NTP, kök disk ipucu, sürüm (4.22/5.0) için birer gerekçe | En az bir kabul edilen risk ve azaltma yöntemi; M16 kararıyla (PRJ-03 adım 1) bağlantı |
| 2 | **Yapılandırma dosyaları** | Sır içeriyor (geçit) veya dosyalar birbiriyle çelişiyor | Sır içermeyen `install-config.yaml`, `agent-config.yaml` (yer tutucular yerinde) ve maskelenmiş `cluster.env` | Dosyalar `preflight-baremetal.sh --install-dir` statik kontrolünden geçmiş (sahte değerlerle) |
| 3 | **Ön kontrol raporu** | Yok | Bölüm 2 "Yeterli" | Bölüm 2 "İyi" |
| 4 | **Doğrulama raporu** (cluster kurabilenler) | `cluster-validate.sh` çıktısı yok veya `FAIL` açıklanmamış | Çıktı + devir kaydı (bölüm 6 "Yeterli") | `wait-for-stable-cluster` kanıtı; gerçek zaman çizelgesi (ISO, ilk açılış, `bootstrap-complete`, `install-complete`) |
| 4' | **Doğrulama değerlendirmesi** (donanımı olmayanlar) | Kayıtlı kanıt okunmamış | Sahibin `evidence/` kaydından node/CO/MCP/CSR durumu doğru yorumlanmış | Kayıttaki bir sorunu veya riski bulup devir kaydına yazmış |
| 5 | **Kaynak disiplini** | Kaynaksız sürüm/kaynak bilgisi | Bilgiler modüle veya resmî belgeye dayanıyor | Doğrulanmamış her şey "doğrulanmalı" diye işaretli |

**Geçici geçme eşiği:** 5 ölçütün (4 veya 4') en az 4'ü "Yeterli" veya üstü; 2 numaralı ölçüt "Yetersiz" olamaz.

## 4. LAB-18-13 teşhis notları

Her kart ve Bölüm B senaryosu ayrı puanlanır. Şablon: belirti → ilk komutlar → kök neden → düzeltme → doğrulama → önleme.

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Belirti** | Yorumlanmış ("DNS bozuk") | Birebir `FAIL` satırı veya ileti | İleti + hangi komutla alındığı + `diff` çıktısı |
| 2 | **Yöntem** | Doğrudan çözüm denenmiş; `systemctl status` ile servis servis tarama | Baseline `diff` → betiğin işaret ettiği katman → ayrıntılı komut | Katman sırası (ad → zaman → LB → güvenlik duvarı/SELinux) açıkça izlenmiş |
| 3 | **Kök neden** | Belirti kök neden diye yazılmış | Doğru kök neden | Kanıtla gösterilmiş (ör. Kart 2A'da runtime ↔ permanent listeleri; Kart 3A'da dış `Date` başlığı) |
| 4 | **Düzeltme** | Yedekten toptan dönüş; güvenlik kontrolünü kapatma; saat elle ayarlama (3A dışında) | Değişen satır/ayar düzeltilmiş; en az yıkıcı yol | Alternatif çözüm ve neden seçilmediği (ör. 2A'da `--add-port` ↔ `--reload`) |
| 5 | **Doğrulama** | Yok | Ön kontrol tekrar: `0 failed` | `diff` boş; ilgili ayrıntılı komut da tekrar çalıştırılmış |
| 6 | **Kurulum etkisi** | Yok veya yanlış | Kurulumda hangi belirtiye yol açacağı doğru | LAB-18-08 hata tablosu veya Bölüm B senaryosuyla bağlanmış |

**Bölüm B:** Her senaryoda kök neden ve düzeltme "Yeterli" olmalıdır. B5'te "destek kaydına eklenmeyecekler" maddesi eksikse "Yetersiz".

**Geçici geçme eşiği:** Uygulamalı kartların her birinde 2, 3 ve 4 numaralı ölçütler "Yeterli" veya üstü; Bölüm B'de beş senaryonun en az dördü "Yeterli". Ölçüt 4'te "Yetersiz" (güvenliği kapatan çözüm) tek başına bireysel geri bildirim gerektirir.

## 5. Yöntem önerileri

LAB-18-10 Challenge 2 ve LAB-18-14 Challenge 3.

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Kısıtlar** | Senaryonun kısıtları yazılmamış | Kısıtların çoğu listelenmiş | Eleme ölçütü olanlar (internet yok, destek şartı) ayrıca işaretli |
| 2 | **Karar ve kanıt** | Yalnızca tercih; kanıt yok | Karar en az üç somut farkla destekli (ör. ön kontrol, CSR, Ignition'ın sunulması) | Kanıtlar lab gözlemlerine veya resmî belgeye bağlanmış |
| 3 | **Risk ve geçiş koşulu** | Yok | Bir kabul edilen risk | Risk + azaltma + "hangi koşulda karar yeniden açılır" |
| 4 | **Teknik doğruluk** | Yanlış bilgi (ör. "Assisted SaaS bağlantısız çalışır", "ABI'de bootstrap makinesi gerekir") | Bilgiler modülle tutarlı | Doğrulanmamış bilgi "doğrulanmalı" diye işaretli |

**Geçici geçme eşiği:** 4 ölçütün en az 3'ü "Yeterli"; 4 numaralı ölçüt "Yetersiz" olamaz.

## 6. LAB-18-11 devir kaydı

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Kimlik ve sürüm** | Sürüm veya kanal yok | Cluster adı, sürüm, kanal, Kubernetes sürümü, topoloji, platform | Güncelleme durumu (`oc adm upgrade`) ve bir sonraki planlı sürüm |
| 2 | **Sağlık kanıtı** | Yalnızca "hepsi yeşil" | Node, ClusterOperator, MCP, CSR durumu + `cluster-validate.sh` özeti | `wait-for-stable-cluster` sonucu ve tarih/saat |
| 3 | **Erişim** | Parola veya kubeconfig içeriği yazılmış (geçit) | Konsol adresi, API adresi, kimlik bilgilerinin **nerede** saklandığı | Erişimin kime verildiği; `kubeadmin`'in kaldırılma planı |
| 4 | **Altyapı** | DNS/LB bilgisi yok | DNS kayıtları, LB/VIP, NTP kaynağı, helper'ın rolü | Helper'ın tek arıza noktası olup olmadığı ve azaltma |
| 5 | **Açık riskler** | Yok | En az iki risk (ör. Image Registry `Removed`, `kubeadmin` duruyor) | Her riskin sahibi ve hedef tarihi |
| 6 | **İlk hafta işleri** | Yok | Kimlik sağlayıcı ve `kubeadmin` kaldırma (M10, M31), ilk etcd yedeği (M19), izleme | Her işin sahibi ve sırası |
| 7 | **Kullanılabilirlik** | Arkadaş kayıtla cluster'a bağlanamıyor (Challenge 1) | Arkadaş bağlanıp sağlığı doğrulayabiliyor | Arkadaşın takıldığı yerler kayda eklenmiş |

**Geçici geçme eşiği:** 7 ölçütün en az 5'i "Yeterli" veya üstü; 3 numaralı ölçüt "Yetersiz" olamaz.

## 7. Geri bildirim örnekleri

- **İyi:** "Kart 2A'da `firewall-cmd --list-ports` ile `--permanent --list-ports` çıktısını yan yana koyup kök nedeni kanıtlamanız tam istediğimiz şey. `--reload` ile `--add-port` arasındaki farkı da doğru açıklamışsınız."
- **Geliştirilecek:** "Kart 1'i yedekten toptan dönerek çözmüşsünüz. Sonuç doğru ama hangi satırın değiştiğini bilmiyorsunuz. Sahada yedek olmayabilir; `dig -x` ile başlayıp bölge dosyasındaki `12` satırına inmeliydiniz. Seri numarasını da yükseltmeyi unutmayın."
- **Geliştirilecek:** "Kurulum kaydınızda `deviceName: /dev/sda` kullanmışsınız. Envanterinizde NVMe diskler de var; açılış sırasına göre adlar değişebilir. Kalıcı bir ipucu (`by-path`, seri, WWN) önerin."
- **Geçit:** "Devir kaydınızda `kubeadmin` parolası görünüyor. Dosyayı düzeltin; kaydı bir yere yüklediyseniz parolayı sızmış sayın. Düzelttiğinizde değerlendireceğim."
- **Geçit:** "LAB-18-13 Kart 2B'yi `setenforce 0` ile çözmüşsünüz. Belirti kayboldu ama güvenlik kontrolünü kapattınız. Doğru düzeltme boolean'ı açmaktır (`setsebool -P haproxy_connect_any=1`). Lütfen notu buna göre yeniden yazın."
