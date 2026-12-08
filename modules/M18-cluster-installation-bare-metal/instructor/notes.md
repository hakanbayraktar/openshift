# M18 — Eğitmen Notları

Bu dosya M18'i (Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node) sınıfta anlatacak eğitmen içindir. İçinde şunlar var: S1–S12 bölümlerinin zaman planı, demo özeti, vurgulanacak noktalar, sınıf soruları, sık öğrenci hataları ve nasıl ele alınacakları, ders öncesi ortam hazırlığı, ders sonrası sıfırlama ve plan–README–slayt–lab eşlemesi. Öğrencilere dağıtılmaz.

> **Not — Durum:** Modül `DOCUMENTED`. Hiçbir lab henüz çalıştırılmadı. LAB-18-02..06 kursun `crc-host` VM'inde prova edilebilir. LAB-18-08, 09, 10 ve 12 için ENV-08 veya `ENV-07 (tek host)` donanımı gerekir; sahibi bu donanımı **henüz kurmadı**. Süreler tahminidir; sahibin `field-notes.md` ölçümleriyle güncellenecektir. Bütün bilgiler 2026-12-08 tarihinde doğrulandı. Her sınıftan önceki hafta bölüm 6.1'deki yeniden doğrulama listesini uygulayın.
>
> **Son doğrulama tarihi (eğitmen doldurur):** `2026-12-08` (ilk yazım) · sonraki: ____

## İçindekiler

1. Bölüm bazında zaman planı
2. Demo özeti
3. Vurgulanacak noktalar
4. Sınıfa sorulacak sorular
5. Sık yapılan öğrenci hataları ve ele alınışı
6. Ders öncesi ortam hazırlığı
7. Ders sonrası sıfırlama
8. Ortamı olmayan öğrenci ve sınıf gerçekliği
9. Ek: Plan – README – slayt – lab eşlemesi

---

## 1. Bölüm bazında zaman planı

Slayt bölümlerinin toplamı 245 dakikadır (S1–S12). README'deki lab süreleri çekirdek yol için 630, isteğe bağlı lablar için 495 dakikadır. Bu kadar içerik tek günde verilemez. Önerilen model **üç gündür**:

- 1. gün: helper. Kurulum gerekmez, her öğrenci kendi RHEL 10 makinesinde çalışır.
- 2. gün: Agent-based kurulum. Öğrenciler kendi SNO'larını kurar; eğitmen çok node'lu kurulumu canlı yürütür.
- 3. gün: doğrulama, ikinci gün işlemleri, teşhis ve bağlantısız kurulum.

**Bekleme bölümleri (B):** Uzun kurulum adımları çalışırken anlatılan slaytlardır.

### 1. gün — Helper ve plan (~5 sa 40 dk, iki kısa mola ve öğle arası hariç)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 10 dk | Açılış: M16'daki yöntem kararından M18'e; modülün üç günü; donanım gerçekliği (kimin neyi kendi makinesinde yapacağı) | S1 başı | Sınıfa sorun: "Kurulum gününden önce ağ ekibinden neleri istersiniz?" Yanıtları tahtaya yazın; 3. günün sonunda bu listeye dönün. |
| 0:10 | 25 dk | 5.1 bare metal referans mimarisi, donanım asgarileri | S1 | **Atlanamaz:** D10 diyagramı; asgari kaynak tablosu; "UPI'de 1 worker desteklenmez (0 veya ≥ 2); ABI belgesi compact için 0 veya 1 compute listeler". |
| 0:35 | 45 dk | `LAB-18-01` plan çalışma sayfası | S1 | Grup çalışması (2–3 kişi). Adım 4'teki ağ çakışma betiğini herkes çalıştırsın. Challenge'ı ödeve bırakın. |
| 1:20 | 10 dk | Mola | | Öğrenciler `crc-host`'larını başlatsın; OpenShift Local **durdurulmuş** olmalı (LAB-18-04 portları). |
| 1:30 | 20 dk | 5.2 helper servisleri ve DNS kayıt düzeni (D11, D12) | S2 | Üç uç nokta adını (`api`, `api-int`, `*.apps`) ve PTR'nin rolünü tahtaya yazın. |
| 1:50 | 60 dk | `LAB-18-02` DNS (BIND) | S2 | En uzun helper labı. `named-checkzone` ve seri numarası alışkanlığını vurgulayın. |
| 2:50 | 40 dk | `LAB-18-03` chrony, httpd, firewalld, SELinux | S2 | **Atlanamaz:** SELinux bağlamı (`restorecon`) ve "SELinux kapatılmaz" kuralı. |
| 3:30 | — | Öğle arası | | |
| 3:30 | 10 dk | **Demo A** — helper doğrulama turu (dig, ss, chronyc) | S2 sonu | `demo-script.md` Demo A, ilk yarı. |
| 3:40 | 20 dk | 5.3 yük dengeleme: VIP ↔ HAProxy (D14) | S3 | V1/V2 kararını LAB-18-01 sonuçlarıyla bağlayın. Ingress'te kalıcılık, API'de değil. |
| 4:00 | 50 dk | `LAB-18-04` HAProxy + sahte arka uç | S3 | Sahte arka uç (ağ ad alanı) adımında takılan olur; ikinci bir eğitmen veya asistan iyi olur. |
| 4:50 | 10 dk | **Demo A** ikinci yarı — HAProxy istatistik sayfası (SSH tüneliyle) | S3 | Arka uçların `DOWN` → `UP` geçişi. |
| 5:00 | 30 dk | `LAB-18-06` ön kontrol | S3 | Herkes `0 failed` görmeden günü bitirmesin. Raporu rubriğe göre teslim alın. |
| 5:30 | 10 dk | Kapanış: ertesi günün ön koşulları (pull secret, ENV-04 VM'i, SSH anahtarı); VM'leri durdurma | | Bölüm 7.1 öğrenci listesi. `LAB-18-05` isteğe bağlıdır: ödev veya hızlı grup için. |

Dağılım: teori + demo ~95 dk, lab 225 dk, açılış/kapanış 20 dk, mola 10 dk (öğle arası hariç).

### 2. gün — Agent-based kurulum (~6 sa, iki kısa mola ve öğle arası hariç)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 25 dk | 5.4 Agent-based Installer: dosyalar ve ISO + **Demo B** | S4 | Demo B: Agent dosyalarından ISO'ya (`demo-script.md`). `install-config.yaml` ve `agent-config.yaml` iş bölümü. **Atlanamaz:** dosyaların tüketilmesi ve yedek. |
| 0:25 | 120 dk | `LAB-18-07` SNO köprü kurulumu (öğrenci başına ENV-04) | S4 | ISO açıldıktan sonra S5–S6'yı anlatın (aşağıda). Öğrencilerin VM boyutu yetmiyorsa eğitmenin kurulumunu izlesinler. |
| ~1:00 | 20 dk | 5.5 agent akışının içi: rendezvous host, Assisted Service (D13) | S5 | **B: SNO kurulumu.** 8090 portu; rendezvous host en son yeniden başlar. |
| ~1:20 | 15 dk | 5.6 sertifikalar, CSR, kubeconfig | S6 | **B: SNO kurulumu.** 24 saat kuralı; client ↔ serving CSR. |
| 2:25 | 10 dk | Mola | | |
| 2:35 | 20 dk | 5.7 çok node: NMState, kök disk ipuçları, BMC | S7 | `agent-config.ha.yaml`'ı ekranda satır satır okuyun. |
| 2:55 | — | Öğle arası | | **Eğitmen:** LAB-18-08 makinelerini öğle arasında açın (ISO sabah üretilmiş olmalı, bölüm 6.2). |
| 2:55 | 180 dk (bekleme ~75) | **Demo C** — `LAB-18-08` canlı izleme (eğitmenin ENV-07/08 ortamı) | S7 | Öğrenciler izler; `wait-for` çıktısını ve HAProxy istatistik sayfasını birlikte yorumlayın. Bekleme sırasında S8–S10 anlatılır. |
| ~3:10 | 20 dk | 5.8 compact ↔ 3+N; ikinci gün worker ekleme (D15) | S8 | **B: çok node kurulum.** LAB-18-09 fark dosyalarını ekranda gösterin. |
| ~3:30 | 20 dk | 5.9 Assisted Installer ve karşılaştırma (T6) + **Demo D** | S9 | **B: çok node kurulum.** Demo D: Assisted konsol turu (yalnızca ISO indirme ekranına kadar). |
| ~3:50 | 20 dk | 5.10 UPI referans akışı (D16) | S10 | **B: çok node kurulum.** |
| ~4:10 | 35 dk | `LAB-18-14` Adım 1–6 (öğrenciler kendi makinelerinde, sahte pull secret) | S10 | **B: çok node kurulum.** Donanım istemez. `cat *.ign` yasağını önceden söyleyin. |
| ~4:45 | 15 dk | Demo C sonu: `install-complete`, ilk `oc get nodes`, `oc get co` | S7–S10 | Kurulum bitmediyse bekleme süresinde LAB-18-14 Adım 7–12'yi tahtada tamamlayın. |
| 5:00 | 10 dk | Kapanış; öğrencilerin SNO'ları 3. gün için açık mı kalacak, kapatılacak mı? | | **İlk 24 saat** kuralı nedeniyle yeni kurulan cluster'lar kapatılmamalıdır; ENV-04 maliyetini öğrenciyle konuşun (bölüm 7.1). |

Dağılım: teori + demo ~140 dk (çoğu bekleme içinde), lab 120 + 35 dk, canlı izleme 180 dk (paralel), mola 10 dk.

### 3. gün — Doğrulama, ikinci gün işlemleri, teşhis (~5 sa 30 dk, iki kısa mola ve öğle arası hariç)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 15 dk | 5.11 kurulum sonrası doğrulama ve devir + **Demo E** | S11 | Demo E: eğitmen cluster'ında doğrulama turu. |
| 0:15 | 45 dk | `LAB-18-11` (öğrenciler kendi SNO'larında veya OpenShift Local'da) | S11 | Devir kaydını rubriğe göre teslim alın. SNO'da `--masters 1 --workers 0`. |
| 1:00 | 30 dk | **Demo G** — ikinci gün (day 2) worker ekleme (`LAB-18-12`, eğitmen ortamı) | S8 tekrar | ISO üretimi ~birkaç dk; node katılımı ~15–30 dk (tahmin). Beklerken CSR türlerini tartışın. |
| 1:30 | 10 dk | Mola | | |
| 1:40 | 25 dk | 5.12 kurulum teşhisi; bağlantısız ek gerekleri | S12 | RB-001 girdisi olarak teşhis akışı. |
| 2:05 | 10 dk | **Demo F** — helper'ı boz ve teşhis et (bir kart, eğitmen helper'ı) | S12 | Yöntemi gösterin: baseline → `diff` → katman. |
| 2:15 | 60 dk | `LAB-18-13` challenge (ikili çalışma) | S12 | Kart 3A'yı yalnızca ayrılmış helper'larda kullandırın; `crc-host`'ta Kart 3B. |
| 3:15 | — | Öğle arası | | |
| 3:15 | 30 dk | **Demo H** (isteğe bağlı) — `LAB-18-15` Bölüm B–C (mirror registry + alt küme) | S12 | İndirme hızına bağlı; ders öncesinde araçları indirin. Release aynalamasını **çalıştırmayın**. |
| 3:45 | 25 dk | Demo G sonuç kontrolü + Demo C ortamında `LAB-18-09` farkları (kâğıt) | S8 | Worker2 `Ready` mi? CSR'lar onaylandı mı? |
| 4:10 | 30 dk | Mini proje PRJ-03 adım 2 başlangıcı (grup) | | README 13; rubrik bölüm 3. |
| 4:40 | 20 dk | Kapanış: 1. günün tahtadaki "ağ ekibinden istenenler" listesine dönüş; quiz; `field-notes.md` hatırlatması; sıfırlama | | Bölüm 7. |

Dağılım: teori + demo ~110 dk, lab 105 dk, mini proje 30 dk, mola 10 dk, kapanış 20 dk.

### Kendi kendine çalışma temposu (sahibi ve sınıf dışı öğrenciler için)

| Oturum | İçerik | Tahmini süre | Gerekenler |
|---|---|---|---|
| 1 | README 1–5.1, `architecture.md` D10 + LAB-18-01 | ~1 sa 30 dk | Kâğıt / herhangi bir makine |
| 2 | README 5.2 + LAB-18-02 + LAB-18-03 | ~2 sa 15 dk | RHEL 10 helper (`crc-host`) |
| 3 | README 5.3 + LAB-18-04 + LAB-18-06 (+ isteğe bağlı LAB-18-05) | ~2 sa (+45 dk) | Aynı; OpenShift Local durdurulmuş |
| 4 | README 5.4–5.6 + LAB-18-07 | ~3 sa | ENV-04 VM, pull secret |
| 5 | README 5.7–5.8 + LAB-18-08 (+ LAB-18-09) | ~3 sa 30 dk (+2 sa) | ENV-07 veya ENV-08 (**henüz yok**) |
| 6 | README 5.9–5.10 + LAB-18-14 Adım 1–6 + LAB-18-10 (donanım varsa) | ~1 sa (+2 sa 30 dk) | Herhangi bir Linux; Red Hat hesabı |
| 7 | README 5.11 + LAB-18-11 + LAB-18-12 (donanım varsa) | ~45 dk (+1 sa) | Kurulu bir cluster |
| 8 | README 5.12 + LAB-18-13 + LAB-18-15 | ~2 sa | Helper; ENV-12 VM (isteğe bağlı) |
| 9 | README 6–14, quiz, mini proje | ~2 sa | — |

### Zaman daralırsa

- **Atlanamaz:** D10 ve asgari kaynaklar (5.1); üç uç nokta adı ve PTR (5.2); 6443/22623/443/80 ve `/readyz` (5.3); `install-config` ↔ `agent-config` iş bölümü ve dosyaların tüketilmesi (5.4); rendezvous host ve 8090 (5.5); client ↔ serving CSR (5.6); LAB-18-02 Adım `named-checkzone`/seri; LAB-18-03 SELinux bağlamı; LAB-18-06 `0 failed`; LAB-18-11 devir kaydı; LAB-18-13 en az bir kart.
- **Kısaltılabilir:** 5.7'deki BMC/Redfish kısmı (kavram olarak bırakın); 5.9'daki Assisted ayrıntıları (Demo D yerine T6 tablosu); LAB-18-04 sahte arka uç bölümünün ikinci yarısı; LAB-18-14 Adım 7–12 (README 5.10 yeterli).
- **Ödeve kaydırılabilir:** LAB-18-05; bütün challenge'lar; LAB-18-15; LAB-18-09; LAB-18-13 Bölüm B'nin B4–B5'i; mini proje.

### Uzun bekleme noktaları (anlatım yerleştirilebilir)

| Bekleme | Yaklaşık | Bu sırada anlatın |
|---|---|---|
| LAB-18-07 SNO kurulumu | ~60 dk (tahmin, ölçülmedi) | S5, S6 |
| LAB-18-08 `wait-for bootstrap-complete` | ~30–45 dk (tahmin) | S8, S9 (Demo D) |
| LAB-18-08 `wait-for install-complete` | ~30–45 dk (tahmin) | S10, LAB-18-14 Adım 1–6 |
| LAB-18-12 node katılımı | ~15–30 dk (tahmin) | CSR türleri; LAB-18-13 Bölüm B4 |
| LAB-18-15 alt küme indirmesi | Bağlantıya göre (ölçülmedi) | Bölüm A tablosu; `imageDigestSources` tutarsızlığı |
| LAB-18-10 Assisted kurulumu (yapılırsa) | ~60+ dk (tahmin) | ABI ↔ Assisted karşılaştırma tablosu |

## 2. Demo özeti

Ayrıntılı adımlar ve söylenecekler `demo-script.md` dosyasındadır.

| Demo | Bölüm | Süre | Ortam | Ne gösterir |
|---|---|---|---|---|
| A — Helper doğrulama turu | S2, S3 | ~10 + 10 dk | Eğitmenin RHEL 10 helper'ı (LAB-18-02..04 uygulanmış) | `dig` ile A/PTR/joker kayıt; `ss` ile dinleyiciler; `chronyc`; HAProxy istatistik sayfası (SSH tüneli); `verify-*.sh` çıktısı |
| B — Agent dosyalarından ISO'ya | S4 | ~15 dk | Helper; pull secret yerinde; `openshift-install` 5.0.3 | Yer tutucu doldurma (sır basmadan); yedek; `--install-dir` ön kontrolü; `agent create image`; dosyaların tüketildiğinin kanıtı |
| C — Çok node kurulumu canlı izleme | S7–S10 | 180 dk içinde parça parça | ENV-07 veya ENV-08 (**henüz yok**; yoksa kayıtlı kanıt) | Konsol TUI; `wait-for bootstrap-complete`; HAProxy havuzlarında arka uçların `UP` olması; rendezvous host'un en son yeniden başlaması; `install-complete` |
| D — Assisted Installer konsol turu | S9 | ~10 dk | Tarayıcı, Red Hat hesabı | Cluster oluşturma sihirbazı, statik ağ, discovery ISO ekranı (indirme bağlantısı gösterilmez), host doğrulama durumları |
| E — Kurulum sonrası doğrulama | S11 | ~10 dk | Demo C cluster'ı veya OpenShift Local | `oc get clusterversion/co/nodes/mcp/csr`; `wait-for-stable-cluster`; `cluster-validate.sh`; devir kaydı iskeleti |
| F — Helper'ı boz ve teşhis et | S12 | ~10 dk | Eğitmenin helper'ı | Baseline → kart uygulama → `preflight` `diff` → katman → düzeltme → `0 failed` |
| G — İkinci gün worker ekleme | 3. gün | ~30 dk (çoğu bekleme) | Demo C cluster'ı | DNS/HAProxy değişikliği; `nodes-config.yaml`; `oc adm node-image create/monitor`; CSR inceleme ve onay |
| H — (isteğe bağlı) `oc-mirror` alt kümesi | S12 | ~30 dk | Eğitmen helper'ı veya ENV-12 VM | Mirror registry kurulumu; `ImageSetConfiguration`; diske → diskten registry'ye; `cluster-resources` |

## 3. Vurgulanacak noktalar

1. **Kurulumun başarısı helper'da başlar:** DNS (A + PTR + joker), NTP, yük dengeleyici ve güvenlik duvarı. Kurulum hatalarının çoğu cluster'da değil, bu katmanda doğar.
2. **Üç ad, dört port:** `api` / `api-int` / `*.apps`; 6443, 22623 (yalnız iç), 443, 80. API sağlık kontrolü `/readyz`; API'de oturum kalıcılığı yok, Ingress'te önerilir.
3. **Ön kontrol bir alışkanlıktır:** `preflight-baremetal.sh` sıfır hata vermeden ISO üretilmez.
4. **İki dosya, iki sorumluluk:** `install-config.yaml` cluster'ı, `agent-config.yaml` makineleri tanımlar. Kurulum programı ikisini de **tüketir**; yedek alın.
5. **Rendezvous host** bootstrap görevini üstlenir, 8090 portunda servis verir ve en son yeniden başlar. Ayrı bir bootstrap makinesi yoktur (UPI'den farkı).
6. **Topoloji tek bir sayıyla değişir ama etkisi helper'a kadar uzanır:** compact'ta `compute.replicas: 0` ve Ingress hedefleri control plane'e döner. Kuralın kaynağına bakın: UPI belgesi "0 veya en az 2 worker" der; ABI topoloji tablosu compact için "0 veya 1 compute" listeler. Kurs 0 kullanır.
7. **CSR'lar körü körüne onaylanmaz:** client CSR (node-bootstrapper) önce, serving CSR (`system:node:<ad>`) sonra; istek sahibini ve adı kontrol edin.
8. **Sırlar:** pull secret, doldurulmuş `install-config.yaml` ve yedeği, agent ISO'su, PXE dosyaları, `*.ign`, `auth/`, `.openshift_install.log` (`wait-for install-complete` `kubeadmin` parolasını buraya da yazar), discovery ISO bağlantısı, mirror registry parolası, `auth.json`. Hiçbiri repoya, ekran görüntüsüne veya `evidence/` dizinine girmez. Destek kaydına kurulum dizini "`auth/` hariç" diye eklenmez; log dosyasının yalnızca maskelenmiş kopyası gider (README 5.12).
9. **4.22 ve 5.0 kurulum akışı aynıdır;** fark RHCOS tabanındadır (9.8 ↔ 10.2). `oc adm node-image` ve `oc-mirror` v2 iki sürümde aynı belgeyle çalışır.
10. **Teşhis katman sırasıyla yapılır:** ad → zaman → yük dengeleyici → güvenlik duvarı/SELinux → node → cluster. Güvenlik kontrolünü kapatmak çözüm değildir.

## 4. Sınıfa sorulacak sorular

| Ne zaman | Soru | Beklenen yanıtın özü |
|---|---|---|
| S1 | "Beş sunucumuz var. Neden 3 + 2; 4 + 1 değil?" | etcd quorum'u 3 control plane (veya 5) ister; 4 control plane quorum'a katkı yapmaz. UPI'de 1 worker desteklenen bir topoloji değildir; ABI belgesi HA için 2 veya daha fazla worker önerir |
| S1 | "Node'lar arasında neden tek bir L2 ağı istiyoruz?" | Basitlik ve VIP (V1) için aynı yayın alanı; ABI statik ağ planı |
| S2 | "PTR kaydı yoksa ne olur?" | Node adı ters DNS'ten gelebilir (`localhost` veya yanlış ad); CSR'larda ad uyuşmazlığı; `node-image monitor` CSR kontrolünü atlar |
| S2 | "`*.apps` joker kaydı neyi çözer?" | Console, OAuth ve bütün uygulama `Route`'ları |
| S3 | "API yük dengeleyicide neden oturum kalıcılığı yok?" | API durumsuzdur; sağlık kontrolü `/readyz` ile kesinti anında trafiği keser |
| S3 | "22623 neden yalnızca iç?" | Machine Config Server Ignition içeriği (sertifikalar, yapılandırma) sunar |
| S4 | "ISO'yu ürettik, `install-config.yaml` nerede?" | Tüketildi; yedekten dönülür |
| S5 | "ABI'de bootstrap nerede çalışır?" | Rendezvous host'ta; o host en son kurulur |
| S6 | "Kurulumdan iki saat sonra Pending CSR görüyorsunuz. Ne yaparsınız?" | Kimden geldiğine bakın; beklenen bir node ise önce client sonra serving; bilinmiyorsa reddedin ve araştırın |
| S7 | "`deviceName: /dev/sda` neden riskli?" | Disk adları açılıştan açılışa değişebilir; `by-path`, `serialNumber`, WWN gibi kalıcı ipuçları |
| S8 | "Compact cluster'a sonradan iki worker eklersek router Pod'ları nereye gider?" | Ingress Controller yerleşimine bağlı; worker rolü olan node'lara kayabilir; HAProxy havuzunu buna göre güncelleyin (LAB-18-09 Challenge 1) |
| S9 | "Assisted bu kadar kolaysa neden ABI öğreniyoruz?" | SaaS internet ister; ABI bağlantısız sahada ve dosya tabanlı tekrarlanabilirlikte üstündür |
| S10 | "`master.ign` neden bu kadar küçük?" | İşaretçi yapılandırmadır; asıl içerik `api-int:22623`'ten gelir |
| S11 | "Kurulum bitti. Devir kaydına ilk ne yazarsınız?" | Sürüm/kanal, node/CO durumu, kimlik bilgisinin nerede saklandığı (içeriği değil), açık riskler, ilk hafta işleri |
| S12 | "Ön kontrol temiz ama node'lar 22623'e bağlanamıyor. Ne olabilir?" | Helper'dan yapılan kontrol node'ların ağ yolunu temsil etmeyebilir: VLAN, ara güvenlik duvarı, runtime/permanent farkı |
| S12 | "Bağlantısız sahada en pahalı hata nedir?" | Disk/süre ölçmeden aynalamaya başlamak; farklı `oc-mirror` sürümleriyle iki uç |

## 5. Sık yapılan öğrenci hataları ve ele alınışı

| Hata | Nerede | Nasıl ele alınır |
|---|---|---|
| Bölge dosyasını değiştirip seri numarasını artırmamak | LAB-18-02, 12, 13 | `dig SOA` ile seri karşılaştırması; "değişiklik = seri" kuralı |
| `named-checkzone` çalıştırmadan `rndc reload` | LAB-18-02 | Hata iletisini birlikte okuyun; kontrol komutunu alışkanlık yapın |
| SELinux reddini `setenforce 0` ile "çözmek" | LAB-18-03, 04 | Durdurun. `ausearch -m AVC`, `restorecon`, `semanage`, boolean. Kural 05 |
| firewalld'de `--permanent` unutmak veya yalnızca `--permanent` yapıp `--reload` unutmak | LAB-18-03, 13 | `--list-ports` ↔ `--permanent --list-ports` karşılaştırması |
| OpenShift Local açıkken HAProxy kurmak (port çakışması) | LAB-18-04 | `crc stop`; `ss -ltnp` ile portu kim tutuyor |
| `haproxy -c` olmadan `restart` | LAB-18-04, 09, 12, 14 | `haproxy -c … && echo CONFIG-OK && systemctl reload haproxy` kalıbı; karar çıkış koduyla verilir (HAProxy 3.0 geçerli dosyada bir şey yazmaz) |
| İstatistik sayfasındaki `MAINT (resolution)`'ı HAProxy arızası sanmak | LAB-18-04, 09, 12 | Ad çözülmüyor: `getent hosts <ad>`, `systemctl is-active named`. Kurs dosyasındaki `init-addr … none` sayesinde HAProxy açık kalır; kök neden DNS'tir |
| `install-complete` biterken ekranı paylaşmak; kurulum dizinini "`auth/` hariç" diye destek kaydına koymak | LAB-18-07, 08, 09, 14; Demo C | Parola terminale ve `.openshift_install.log`'a açık metin yazılır. `chmod 600` log dosyası; maskelenmiş kopya (`sed -E 's/(password: )"[^"]*"/\1"<REDACTED>"/'`); göründüyse `kubeadmin`'i kaldırma planı |
| Doldurulmuş `install-config.yaml`'ı `cat` ile ekrana basmak | LAB-18-07, 08, 14 | Önceden uyarın; olursa pull secret'ın sızmış sayılacağını anlatın; `grep -c pullSecret` alışkanlığı |
| Yedek almadan `agent create image` çalıştırmak | LAB-18-07, 08 | Yedekten dönüş adımını gösterin; yedek de sırdır (`chmod 600`) |
| Yanlış MAC (yazım hatası) | LAB-18-08, 12, 13 B2 | `virsh domiflist` veya BMC ile karşılaştırma; ISO'yu yeniden üretme |
| Compact'ta HAProxy Ingress havuzunu değiştirmeyi unutmak | LAB-18-09 | Console açılmıyor belirtisi; `verify-lb.sh` |
| Fazladan makine açmak (replicas'tan fazla) | LAB-18-08, 09 | Açılan makineleri sayma alışkanlığı |
| Discovery ISO bağlantısını sohbet kanalına yapıştırmak | LAB-18-10 | Bağlantı sırdır (pull secret içerir); paylaşıldıysa cluster tanımını silip yeniden oluşturma |
| Bekleyen her CSR'ı toplu onaylamak | LAB-18-11, 12, 14 | İstek sahibi ve CN kontrolü; `oc adm certificate deny` |
| Devir kaydına `kubeadmin` parolasını yazmak | LAB-18-11 | Rubrik geçit ölçütü; yalnızca "nerede saklandığı" yazılır |
| Teşhiste yedekten toptan geri dönmek | LAB-18-13 | Kural 3: değişen satırı bulun; yedek yalnızca Temizlik'te |
| `crc-host`'ta Kart 3A (saat değiştirme) uygulamak | LAB-18-13 | Kart 3B'yi verin; 3A yalnızca ayrılmış helper'da |
| Release `ImageSetConfiguration`'ı `--dry-run` olmadan çalıştırmak | LAB-18-15 | Ctrl+C; disk kontrolü; önbellek dizinini silme |
| mirror registry 2.0.x indirip 3.0 bayraklarını kullanmak | LAB-18-15 | Sürüm uyarısı; doğru sürümü indirme. 3.0.0'ın Teknoloji Önizlemesi, 2.0.x'in GA hattı olduğunu ayrıca söyleyin |

## 6. Ders öncesi ortam hazırlığı

### 6.1 Her sınıftan önceki hafta — yeniden doğrulama

| # | Kontrol | Kaynak | Sonuç / tarih |
|---|---|---|---|
| 1 | `stable-4.22` ve `stable-5.0` son z-sürümleri hâlâ 4.22.24 ve 5.0.3 mü? Değiştiyse lablardaki sürüm numaraları ve `versions.yaml` | `mirror.openshift.com/pub/openshift-v4/clients/ocp/` | |
| 2 | Assisted Installer SaaS 5.0'ı listeliyor mu; sihirbaz adımlarının adları değişti mi? (LAB-18-10 "doğrulanmalı" UI etiketleri) | Hybrid Cloud Console | |
| 3 | Mirror registry for Red Hat OpenShift'in güncel sürümü (3.0+?), `latest/` dizininin gösterdiği sürüm ve 3.x hattının hâlâ Teknoloji Önizlemesi olup olmadığı (2026-12-08: 3.0.0 TP, GA hattı 2.0.x) | Console Downloads; `mirror.openshift.com/pub/cgw/mirror-registry/`; mirror registry sürüm notları | |
| 4 | `oc-mirror` 5.0 derlemesinin indirme yeri (2026-12-08'de `stable-5.0` dizininde yoktu) | Console Downloads | |
| 5 | `oc adm node-image` belgesinde değişiklik (desteklenen platformlar, bayraklar) | openshift-docs `nodes/nodes/nodes-nodes-adding-node-iso.adoc` | |
| 6 | Agent-based bağlantısız belgesi hâlâ `imageContentSources` diyor mu? (LAB-18-15 notu) | `modules/agent-install-configuring-for-disconnected-registry.adoc` | |
| 7 | `field-notes.md` "doğrulanmalı" listesinde kapanan maddeler materyale işlendi mi? | `field-notes.md` | |
| 8 | `scripts/m18/break-helper.sh` ve `restore-helper.sh` eğitmen helper'ında hâlâ çalışıyor mu? (`--help`, bir kartın planı, `restore-helper.sh` salt okunur kontrol). 2026-12-08 VM provasında altı arıza uygulanıp geri alındı; `clock` yalnızca `--dedicated-helper` ile ve OpenShift Local olmayan makinede | `scripts/m18/` | |

### 6.2 Eğitmen ortamı

**Ders haftasından önce:**

- [ ] Eğitmen helper'ı (RHEL 10): LAB-18-02, 03, 04 uygulanmış; LAB-18-06 `0 failed`; LAB-18-13 baseline kaydı (`~/m18/lab-18-13/baseline.txt`) ve yedekleri (`/root/m18-lab13-backup`) alınmış.
- [ ] Demo C/G ortamı: ENV-07 (tek host) veya ENV-08 hazır; `ocp-*` sanal makineleri tanımlı ve kapalı; makine MAC'leri `agent-config.ha.yaml` ile eşleşiyor. **Bu ortam henüz kurulmadı**; kurulana kadar Demo C/G kayıtlı kanıtla yapılır (bölüm 8).
- [ ] Demo D: Red Hat hesabına giriş; denemeler için eski cluster tanımları silinmiş.
- [ ] Demo H: `oc-mirror`, `mirror-registry` (3.0+) ve `image-archive.tar` önceden indirilmiş; `~/m18/lab-18-15/` hazır; diskte en az ~20 GB boş (tahmin).
- [ ] LAB-18-13 kartları (Ek A) yazdırılıp kesilmiş: her ikiliye Kart 1, 2A veya 2B, 3A veya 3B.

**Ders günü sabahı (2. gün):**

- [ ] Agent ISO'sunu **o gün** üretin (LAB-18-08 Adım 3–5); `install-config.yaml` ve `agent-config.yaml` yedekleri `~/ocp-install/backup/` altında. ISO içindeki sertifikaların geçerlilik süresi doğrulanmalıdır; eski ISO kullanmayın.
- [ ] `preflight-baremetal.sh --topology ha --variant haproxy --local` → `0 failed`.
- [ ] Ekran paylaşımı için ayrı terminal profili: büyük yazı; geçmişte parola/token yok. Paylaşılan ekranda `cat install-config.yaml`, `cat auth/kubeadmin-password`, `.openshift_install.log`, discovery ISO bağlantısı **gösterilmez**. `agent wait-for install-complete` biterken paylaşım kapatılır (son satır parolayı açık metin yazar).
- [ ] HAProxy istatistik sayfası için SSH tüneli hazır (`ssh -L 9000:127.0.0.1:9000 …`).

### 6.3 Öğrenci ortamı (ders öncesi duyuru)

- [ ] 1. gün: kendi RHEL 10 makinesi (kursta kendi `crc-host` VM'i), `sudo` yetkisi, OpenShift Local **durdurulmuş**; kurs reposu `~/openshift`.
- [ ] 2. gün: ENV-04 (GCP VM) hazır (LAB-18-07 ön koşulları); pull secret VM'de (`~/pull-secret.txt`, mod 600); SSH anahtarı `~/.ssh/ocp-lab` ve `.pub`.
- [ ] 2. gün: LAB-18-14 için `openshift-install` (5.0.3 veya 4.22.24) ve `python3` olan herhangi bir Linux ortamı.
- [ ] 3. gün (isteğe bağlı LAB-18-15): ENV-12 VM'inde ~20 GB boş disk; **yeni disk açmayın** (ücretli kaynak, onay gerekir).
- [ ] Bütçe uyarısı kurulmuş; VM durdurma disiplini biliniyor (ENV-01 H.2).

## 7. Ders sonrası sıfırlama

### 7.1 Öğrenci kontrol listesi

**Her gün sonunda:**

```bash
REPO=~/openshift
sudo "$REPO/scripts/m18/preflight-baremetal.sh" --topology ha --variant haproxy --local | tail -n 3
ls ~/ocp-install/ 2>/dev/null
ls "${XDG_RUNTIME_DIR:-/tmp}"/upi-tour.* 2>/dev/null || echo "no UPI tour directory left"
```

**Açıklama:** İlk komut helper'ın sağlıklı durumda bırakıldığını gösterir (LAB-18-13 kartları geri alınmış olmalı). İkinci komut kurulum dizinlerini listeler; içlerinde sır vardır (mod `700` olmalı). Üçüncü komut LAB-18-14 tur dizininin silindiğini kontrol eder.

**Son gün:**

- [ ] LAB-18-13: Temizlik bölümündeki `diff` kontrolü boş; `0 failed`.
- [ ] LAB-18-15 yapıldıysa: `mirror-registry uninstall`, güven deposu sertifikası, `/etc/hosts` satırı ve `auth.json` silindi (lab Temizlik bölümü).
- [ ] LAB-18-07 SNO'su: saklanacaksa kimlik bilgileri kasada; saklanmayacaksa LAB-18-07 Temizlik.
- [ ] GCP VM'leri durduruldu: `gcloud compute instances describe … --format="value(status)"` → `TERMINATED`.

### 7.2 Eğitmen

- [ ] Demo G: worker2 sınıflar arasında kalacaksa bırakın; kalmayacaksa LAB-18-12 Temizlik (cordon, drain, node silme, helper'ı geri alma).
- [ ] Demo C cluster'ı: bir sonraki sınıfa kadar saklanacaksa ilk 24 saat geçmeden kapatmayın; sonra ENV-07 Faz H kapatma sırası. Sökülecekse LAB-18-08 Temizlik (`grep '^ocp-'` süzgeçli döngü, `virsh undefine --nvram --storage vda`). Önce listeyi okuyun.
- [ ] Eğitmen helper'ı: LAB-18-13 kartları geri alındı; `diff` boş; LAB-18-12 DNS/HAProxy değişiklikleri sınıf planına göre geri alındı.
- [ ] Bütün ISO'lar, PXE dosyaları ve `.ign` dosyaları `shred -u` ile silindi (`/var/www/html/ocp/` dahil). Saklanan kurulum dizinlerinde `.openshift_install.log` mod `600`; sökülen cluster'ların log dosyası da `shred -u` ile silindi.
- [ ] Demo H: registry kaldırıldı veya bir sonraki sınıf için bilinçli olarak bırakıldı (disk kullanımı not edildi).
- [ ] Gözlenen gerçek hata metinleri ve süreler `field-notes.md`'ye (sır içermeyen biçimde) işlendi.
- [ ] Öğrenci teslimlerinde (plan, ön kontrol raporu, devir kaydı, teşhis notları) sır, gerçek IP veya alan adı yok.

## 8. Ortamı olmayan öğrenci ve sınıf gerçekliği

- **1. gün** her öğrencinin kendi RHEL 10 makinesini ister. Paylaşımlı bir helper'da yapılmaz: her öğrenci 53, 123, 6443, 22623 gibi portları kendi makinesinde kullanır.
- **LAB-18-07** öğrenci başına bir ENV-04 VM'i ister. Ücretsiz deneme kotası VM'i büyütmeye izin vermeyebilir; bu durumda öğrenci eğitmenin kurulumunu izler ve LAB-18-11'i OpenShift Local'da yapar.
- **LAB-18-08, 09, 10, 12** tek bir eğitmen ortamında (ENV-08 veya `ENV-07 (tek host)`) yürütülür. **Bu ortam henüz kurulmadı.** Kurulana ve sahibinin kayıtlı kanıtı (`evidence/LAB-18-08/` vb.) gelene kadar Demo C ve G yalnızca akış şemasıyla anlatılır; ilgili slaytlar "kayıt bekliyor" notu taşır. Uydurma çıktı gösterilmez.
- **LAB-18-14 Adım 1–6** donanım istemez; ortamı olmayan öğrencinin "kurulum dosyası üretme" deneyimini bu lab sağlar.
- **Developer Sandbox (ENV-00)** bu modülde kullanılamaz: kurulum ve cluster-admin yoktur.
- **Maliyet:** ENV-04 ve ENV-12 VM'leri ücretlidir; gün sonunda `TERMINATED` kontrolü zorunludur. ENV-07 bir bulut sunucusundaysa (bare metal örnek) onaylı bütçe olmadan açılmaz.

## 9. Ek: Plan – README – slayt – lab eşlemesi

| Plan (install-track §3, §7) | README | Mimari | Slayt | Lab | Demo | Hedef |
|---|---|---|---|---|---|---|
| Bare metal referans mimarisi, donanım | 5.1 | D10 | S1 | LAB-18-01 | — | H1 |
| Helper servisleri, DNS kayıt düzeni | 5.2 | D11, D12 | S2 | LAB-18-02, 03 | A | H1, H2 |
| Yük dengeleme VIP ↔ HAProxy; ön kontrol | 5.3 | D14 | S3 | LAB-18-04, (05), 06 | A | H2 |
| Agent-based: dosyalar ve ISO | 5.4 | D13 | S4 | LAB-18-07 | B | H3, H4 |
| Agent akışının içi | 5.5 | D13 | S5 (B) | LAB-18-07 | — | H4 |
| Sertifikalar, CSR, kubeconfig | 5.6 | — | S6 (B) | LAB-18-11 Adım 5 | — | H6 |
| Çok node: NMState, kök disk, BMC | 5.7 | D10, D17 | S7 | LAB-18-08 | C | H3, H4 |
| Compact ↔ 3+N; ikinci gün | 5.8 | D15 | S8 (B) | LAB-18-09, 12 | C, G | H4, H6 |
| Assisted Installer, karşılaştırma | 5.9 | T6 | S9 (B) | LAB-18-10 | D | H5 |
| UPI referans akışı, ağdan açılış | 5.10 | D16 | S10 (B) | LAB-18-05, 14 | — | H8 |
| Kurulum sonrası doğrulama, devir | 5.11 | — | S11 | LAB-18-11 | E | H6 |
| Teşhis; bağlantısız ek gerekleri | 5.12, 11 | — | S12 | LAB-18-13, 15 | F, H | H7, H8 |
| Mini proje PRJ-03 adım 2 | 13 | — | 3. gün | LAB-18-01, 06, 11 | — | H1, H6 |
