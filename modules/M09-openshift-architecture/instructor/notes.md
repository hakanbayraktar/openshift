# M09 — Eğitmen Notları

Bu dosya, M09'u (OpenShift Mimarisi) sınıfta anlatacak eğitmen için bölüm bölüm zaman planını, demo özetini, vurgulanacak noktaları, sınıf sorularını, sık öğrenci hatalarını ve bunların nasıl ele alınacağını, ders öncesi ortam hazırlığını, ders sonrası sıfırlamayı ve plan–README–slayt–lab eşlemesini içerir. Öğrencilere dağıtılmaz.

> **Not — Durum:** Modül `DOCUMENTED`; hiçbir lab henüz çalıştırılmadı. Süreler tahminidir; sahibin `field-notes.md` ölçümleriyle güncellenecektir. 3 üyeli etcd ve HA `oc get nodes` çıktıları `ENV-07`/`ENV-08` kanıtı gelene kadar "Örnek çıktı" etiketlidir (K-M09-2). Bilgiler 2026-12-08 tarihinde `openshift-docs` `enterprise-4.22` ve `enterprise-5.0` dallarından doğrulandı; her sınıftan önceki hafta bölüm 6.1'deki listeyi uygulayın.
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

Plan teori 175 dk (S1–S9 satırlarının toplamı, demolar dahil) ve lab 170 dk (LAB-09-01..05) öngörür; net 345 dk, açılış ve kapanış 30 dk ayrıca. Deste bu değerleri kullanır. Molalar, açılış ve kapanışla birlikte bu yaklaşık 6,5 saattir. Önerilen model **3 + 3 saat** (K-M09-1): 1. gün "control plane ve istek yolu", 2. gün "Operator modeli ve node". 3 + 3'e sığdırmak için LAB-09-01 Adım 5 Demo D2 ile birleştirilir (yaklaşık −10 dk) ve LAB-09-05 gerekirse ödeve kaydırılır (−25 dk). Her öğrenci kendi OpenShift Local instance'ında (`ENV-01`) `kubeadmin` olarak çalışır.

### 1. gün — Control plane ve bir isteğin yolu (~3 sa 15 dk, bir mola dahil)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 5 dk | Açılış: "Şimdiye kadar platformu kullandınız; bugün içini açıyoruz." Modülün salt okunur olduğu; herkesin `oc whoami` → `kubeadmin` kontrolü | S1 başı | Instance'ı açılmamış öğrenci varsa `crc start`'ı şimdi başlatsın; D1'i sizin ekranınızdan izler. |
| 0:05 | 20 dk | 5.1 katmanlar, control plane ↔ node, 4.22 ↔ 5.0 tabanı + **Demo D1** (cluster'ın nabzı) | S1 | **Atlanamaz:** dört komutla sağlık özeti. "Bundan sonra her derse bu dört komutla başlayacağız" deyin. |
| 0:25 | 25 dk | 5.2 bileşenler, 5.3 statik Pod / Operator / operand / revizyon | S2 | Bileşen ↔ namespace "metro haritası"nı (D3) tahtaya çizin. `-operator` sonekli namespace kuralını sınıfa söyletin. |
| 0:50 | 30 dk | `LAB-09-01` (Adım 1–4, 6–7) | S2 | Adım 5'i (etcd) atlayın; D2'de birlikte yapılacak. Çalışma sayfasının "Bozulursa ilk belirti" sütununu boş bırakmalarına izin verin; S9'da dönülür. |
| 1:20 | 15 dk | 5.4 etcd: Raft, quorum, lider + **Demo D2** (= LAB-09-01 Adım 5 birlikte) | S3 | Quorum tablosunu tahtaya yazın: 1/2/3/4/5 üye → tolerans 0/0/1/1/2. 3 üyeli çıktı kayıtlı örnektir; bunu açıkça söyleyin. |
| 1:35 | 10 dk | Mola | | |
| 1:45 | 25 dk | 5.5 API yapısı (kısa), 5.6 bir isteğin yolculuğu + **Demo D3** | S4 | **Atlanamaz:** istek yolu sıra şeması (D6) ve "teşhis haritası" fikri. D3'te `-v=6` kullanın, `-v=8/9` kullanmayın (token). |
| 2:10 | 15 dk | 5.7 admission zinciri; mutating ↔ validating; iki farklı 403 | S5 | Aggregated API kısmı (5.5'in ikinci yarısı) zaman daralırsa README'ye bırakılır. |
| 2:25 | 45 dk | `LAB-09-02` | S4–S5 | **Atlanamaz:** Adım 5 (admission izleri), Adım 7 ve 9 (iki 403 farkı). Adım 11 (denetim günlüğü) isteğe bağlıdır; sınıfta yapmayın (K-M09-5). |
| 3:10 | 5 dk | Kapanış: 2. gün hazırlığı ("instance'ı ders başlamadan 20 dk önce başlatın"), `field-notes.md` hatırlatması | | `m09-*` projesinin silindiğini kontrol ettirin (LAB-09-02 Temizlik). |

Dağılım: teori + demo 100 dk, lab 75 dk, mola 10 dk, açılış/kapanış 10 dk (toplam 195 dk).

### 2. gün — Operator modeli ve node'un içi (~3 sa 15 dk, bir mola dahil)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 5 dk | Açılış: D1'in dört komutunu herkes kendi cluster'ında çalıştırsın | S6 başı | `Progressing=True` gören olursa "instance yeni açıldı, bekleyin" — bu, günün ilk dersi olur. |
| 0:05 | 20 dk | 5.8 uzlaştırma ve lider seçimi (D8; 1. gün S2/S4'te değinildi, burada pekiştirilir); 5.9 CVO, release image, ClusterOperator, capability + **Demo D4** | S6 | **Atlanamaz:** koşul matrisi (D10) ve "elle düzeltme geri alınır". D4 yalnızca sizin instance'ınızda. |
| 0:25 | 30 dk | `LAB-09-03` | S6 | Adım 3 (`oc adm release info`) provada (OpenShift Local 5.0.0) pull secret'sız ~3 sn sürdü; bekleme noktası değildir. CVO ↔ OLM şeridini (D9) Adım 6'dan önce anlatın. Çalışmazsa kayıtlı çıktıyı gösterin. |
| 0:55 | 25 dk | 5.10 node'un içi, 5.11 RHCOS + **Demo D5** | S7 | İlk `oc debug node` araç image'ını çeker; ders öncesi önceden çekilmemişse burada bekleme olur. "SSH yok, paket kurma yok." |
| 1:20 | 10 dk | Mola | | |
| 1:30 | 10 dk | 5.12 Ignition ve MCO (kavram) | S8 | MC → rendered → MCP → node sırasını tahtaya yazın; uygulama M45'te. |
| 1:40 | 35 dk | `LAB-09-04` | S7–S8 | Adım 6 (Ignition izi) isteğe bağlıdır; zaman daralırsa atlayın. Adım 3'te sandbox ↔ container ayrımını her masada kontrol edin. |
| 2:15 | 20 dk | 5.13 topolojiler; 11 arıza → bileşen haritası (D15); 12 gerçek hayat senaryosu; mülakat soruları | S9 | Senaryoyu ("konsol açılmıyor, `oc` çalışıyor") sınıfla birlikte okuyun; öğrenciler sıradaki komutu söylesin. |
| 2:35 | 25 dk | `LAB-09-05` (challenge) | S9 | Kurulum betiğini ders öncesi herkesin instance'ında çalıştırmak zaman kazandırır. Zaman daralırsa ödev; sınıfta yalnızca Bilet #2 birlikte çözülür. |
| 3:00 | 15 dk | Kapanış: quiz, mini proje teslim tarihi, sıfırlama listesi (bölüm 7), **`crc stop` + VM durdurma** | S9 sonu | `TERMINATED` görmeden kimse ayrılmasın. |

Dağılım: teori + demo 75 dk, lab 90 dk, mola 10 dk, açılış/kapanış 20 dk (toplam 195 dk).

### Kendi kendine çalışma temposu (sahibi ve sınıf dışı öğrenciler için)

| Oturum | İçerik | Tahmini süre |
|---|---|---|
| 1 | README 1–5.4, `architecture.md` D1–D5 + LAB-09-01 | ~1 sa 45 dk |
| 2 | README 5.5–5.8, `architecture.md` D6–D8 + LAB-09-02 | ~1 sa 45 dk |
| 3 | README 5.9 + LAB-09-03 | ~1 sa 15 dk |
| 4 | README 5.10–5.12 + LAB-09-04 | ~1 sa 30 dk |
| 5 | README 5.13–14 + LAB-09-05 + mini proje | ~2 sa |

Her oturumdan önce `crc start` (~10–25 dk; ölçülmedi) ve D1'in dört komutu; her oturumdan sonra `crc stop` ve VM'i durdurma.

### Zaman daralırsa

- **Atlanamaz:** S4 + LAB-09-02 (istek yolu, admission izleri, iki 403); S6 + LAB-09-03 (CVO, ClusterOperator koşulları, CVO ↔ OLM).
- **Kısaltılabilir:** 5.5'in aggregated API kısmı ve LAB-09-01 Adım 7; LAB-09-04 Adım 6 (Ignition izi); LAB-09-02 Adım 11 (denetim günlüğü; zaten isteğe bağlı).
- **Ödeve kaydırılabilir:** LAB-09-05; bütün challenge'lar; mini proje.

### Uzun bekleme noktaları (anlatım yerleştirilebilir)

| Bekleme | Yaklaşık | Bu sırada anlatın |
|---|---|---|
| İlk `oc debug node` (araç image'ı çekimi) | Provada LAB-09-01 Adım 3 (ilk `oc debug` dahil) ~28 sn; image node'dayken sonraki her çağrı ~2 sn (2026-12-10) | Statik Pod ↔ mirror Pod; "node'a neden SSH ile girmiyoruz" |
| LAB-09-03 Adım 3 `oc adm release info` | ~3 sn (provada; bekleme noktası değil) | Release image = platformun "malzeme listesi"; CVO ↔ OLM şeridi |
| LAB-09-05 `pod-cases.sh setup` | ~3 sn (image'lar önbellekteyken; ilk çekimde daha uzun); ardından ~30 sn bekleyin | Teşhis haritası (README 5.6) |
| `crc start` (ders başında açılmamış instance) | ~10–25 dk (tahmin) | Öğrenci sizin ekranınızdan D1'i izler |

## 2. Demo özeti

Ayrıntılı adımlar ve söylenecekler `demo-script.md` dosyasındadır.

| Demo | Bölüm | Süre | Ortam | Ne gösterir |
|---|---|---|---|---|
| D1 — Cluster'ın nabzı | S1 | ~5 dk | Eğitmenin OpenShift Local'ı | `clusterversion`, `co`, `nodes -o wide`, `/readyz?verbose`: dört komutla sağlık özeti |
| D2 — etcd'ye bakış | S3 | ~5 dk | Aynı + kayıtlı 3 üyeli çıktı | `member list`, `endpoint status -w table` (`IS LEADER`); tek üye ↔ üç üye |
| D3 — İsteği izlemek | S4 | ~8 dk | Aynı, iki terminal | `oc get events -w` ↔ `oc create deployment … -v=6`; Pod YAML'ında `nodeName`, `openshift.io/scc`, `managedFields` |
| D4 — Uzlaştırma canlı | S6 | ~6 dk | **Yalnızca eğitmenin instance'ı**, önceden prova edilmiş | Console Pod'unu silmek → ReplicaSet yeni Pod açar; ClusterOperator kararlı kalır. Statik Pod silme **çalıştırılmaz** |
| D5 — Node'a güvenli giriş | S7 | ~6 dk | Aynı | `oc debug node` → `chroot /host` → `crictl pods`, `systemctl status kubelet crio`, `rpm-ostree status` |

## 3. Vurgulanacak noktalar

1. **Her şey API'den geçer; tek doğruluk kaynağı etcd'dir.** `oc`, Web Console, controller'lar, scheduler, kubelet: hepsi API sunucusunun istemcisidir. etcd'ye API sunucuları dışında hiçbir bileşen yazmaz. Dikkat: "API sunucuları" çoğuldur. kube-apiserver'ın yanında toplanmış API sunucuları openshift-apiserver (Route, Project, BuildConfig…) ve oauth-apiserver (OAuth token, User…) kendi nesnelerini etcd'de **doğrudan** saklar. Sınıfta "yalnızca kube-apiserver etcd'ye konuşur" denirse düzeltin.
2. **Platformu Operator'lar ayakta tutar; elle düzeltme geri alınır.** Statik Pod'lar bile bir Operator'ın yazdığı revizyondan gelir. Değişiklik, Operator'ın okuduğu yapılandırma nesnesinden yapılır (M10+).
3. **İstek yolu bir teşhis haritasıdır.** Belirti, isteğin hangi durakta kesildiğini söyler: 403 "cannot" → authz; 403 "forbidden: … maximum" → admission; Deployment var Pod yok → ReplicaSet event'i; `Pending` + `FailedScheduling` → scheduler; `CrashLoopBackOff` → kubelet/uygulama.
4. **Node bir "cihaz"dır.** RHCOS değişmez köklüdür; yapılandırmayı MCO yönetir; erişim `oc debug node` ile denetlenebilir yoldandır. Node'a paket kurulmaz, dosya elle düzenlenmez.
5. **OpenShift Local tek node'dur.** HA davranışı (3 etcd üyesi, lider değişimi, kesintisiz güncelleme) burada görülmez; kayıtlı kanıtla gösterilir ve bu her seferinde söylenir.
6. **Sürüm farkı tabandadır.** 4.22 ↔ 5.0: Kubernetes 1.35 ↔ 1.36, RHCOS 9.8 ↔ 10.2; mimari aynı. 5.0'da `runc` kullanımdan kaldırılmış (deprecated), varsayılan zaten `crun`.
7. **Sırlar:** `-v=8/9` çıktısı ve `oc whoami -t` token içerir; ekran paylaşımında ve `evidence/` altında yalnızca `-v=6` ve maskelenmiş çıktı.

## 4. Sınıfa sorulacak sorular

| Ne zaman | Soru | Beklenen yanıtın özü |
|---|---|---|
| S1 | "kubelet neden Pod değil?" | Pod'ları çalıştıran odur; kendisini çalıştıracak bir şey gerekir (tavuk–yumurta). systemd servisidir, CRI-O da öyle. |
| S2 | "`kube-apiserver` Pod'unu `oc delete` ile silsek ne olur?" | Yalnızca API'deki ayna (mirror) kayıt silinir; kubelet onu hemen yeniden oluşturur, API sunucusu çalışmaya devam eder. Statik Pod'u gerçekten durduran tek şey `/etc/kubernetes/manifests/` altındaki dosyanın değişmesidir (kubernetes.io static-pod sayfası; README 5.3). Yine de **çalıştırmayın**: platform nesnesine gereksiz dokunmak kötü alışkanlıktır. |
| S2 | "Bir bileşenin iki namespace'i var: `openshift-etcd` ve `openshift-etcd-operator`. Hangisinde ne var?" | Operand ↔ Operator. Operator yönetir, operand işi yapar. |
| S3 | "etcd'yi 4 üyeye çıkarmak neden işe yaramaz?" | Quorum 3 olur; tolerans 3 üyedeki gibi 1'dir. Daha fazla yazma onayı, aynı dayanıklılık. |
| S3 | "Bir üye giderse? İki üye giderse?" | 3 üyede 1 kayıp: çalışır. 2 kayıp: quorum yok, yazmalar durur; okumalar ancak API sunucusunun önbelleğinden kısmen yanıtlanabilir. Pratikte cluster yönetilemez (README 5.2 ile aynı ifade). |
| S4 | "Scheduler çökerse çalışan Pod'lara ne olur?" | Hiçbir şey; yalnızca yeni Pod'lar `Pending` kalır ve event'leri olmaz. |
| S5 | "İki 403 aldınız. Hangisi yetki, hangisi kural?" | "cannot get resource" → RBAC (authz); "forbidden: maximum … usage" → admission. |
| S6 | "CVO durursa cluster durur mu?" | Hayır; çalışan bileşenler çalışır. Ama sürüm güncellemesi ve platform nesnelerinin uzlaştırılması durur; elle değişiklikler geri alınmaz. |
| S6 | "`Degraded=True` ama `Available=True`. Çalışıyor mu?" | Evet, hizmet veriyor ama istenen durumda değil (ör. bir kopya eksik). Önce `message`'a bakılır. |
| S7 | "`crictl pods` 30, `oc get pods -A --field-selector spec.nodeName=crc` 30 diyor. `crictl ps` neden daha fazla?" | Bir Pod birden çok container içerebilir; `crictl ps` container, `crictl pods` sandbox sayar. |
| S8 | "Node'daki bir dosyayı elle düzeltirsem MCD ne yapar?" | Yapılandırma kayması (configuration drift) olarak algılar, node `Degraded` olur; dosyayı geri yazmaz, insan müdahalesi ister. |
| S9 | "Konsol açılmıyor ama `oc` çalışıyor. İlk komutunuz?" | `oc get co console authentication ingress` |

## 5. Sık yapılan öğrenci hataları ve ele alınışı

| Hata | Nerede | Nasıl ele alınır |
|---|---|---|
| Ayna (mirror) Pod'u silip "yeniden geldi, bozuk mu?" sanmak (veya silmeyi denemek) | 5.3, LAB-09-01 | Önceden uyarın: bu modülde statik Pod'lara dokunulmaz. Silen olduysa: yalnızca API'deki ayna kayıt silinmiştir; kubelet onu hemen yeniden oluşturur ve API sunucusu çalışmaya devam eder. Statik Pod'u durduran tek şey `/etc/kubernetes/manifests/` altındaki dosyanın değişmesidir. Bu, mirror Pod kavramını yeniden anlatmak için iyi bir fırsattır. |
| `openshift-*-operator` namespace'i ile operand namespace'ini karıştırmak | LAB-09-01 Adım 2, 4 | Çalışma sayfasında iki ayrı sütun; "adında `-operator` varsa yöneten taraf". |
| `oc debug node` içinde `chroot /host` yazmayı unutup `crictl`'i bulamamak | LAB-09-02 Bölüm C, LAB-09-04 | Labda komutlar tek seferlik `-- chroot /host …` biçiminde. `oc` node debug'ında, komut verilse de verilmese de, "To use host binaries, run `chroot /host`. …" satırını yazar; öğrenciye bu satırı ekranda gösterin. |
| `crictl pods` çıktısındaki sandbox'ı container sanmak | LAB-09-04 Adım 3 | `crictl pods` ↔ `crictl ps` farkını tahtaya yazın; sandbox = Pod'un ağ/namespace kabuğu. |
| `Progressing=True`'yu arıza sanmak; `Degraded=True, Available=True`'yu "çalışmıyor" sanmak | LAB-09-03 Adım 4 | Koşul matrisi (D10); her koşulun `message` alanını okutun. |
| `oc get co`'da eksik satırı arıza sanmak | LAB-09-03 Adım 5 | Capability kapalı veya OpenShift Local override'ı; LAB-16-05'e atıf (M16 sonra işlenir; "ileride göreceğiz" deyin). |
| kubelet'i Pod olarak aramak | LAB-09-04 Adım 2 | `systemctl is-active kubelet crio`; S1'deki "kubelet neden Pod değil" sorusuna dönün. |
| Admission reddini RBAC reddiyle karıştırmak | LAB-09-02 Adım 7, 9 | İki iletiyi yan yana yazın; ayırt edici kelimeler: "cannot" ↔ "maximum … usage" / "exceeded quota". |
| `-v=8` veya `-v=9` ile çalıştırıp token'ı ekrana / ekran görüntüsüne almak | LAB-09-02 Adım 2, D3 | Uyarı kutusunu sesli okuyun. Olduysa: `oc logout` ile token'ı geçersiz kılın, yeniden giriş yapın; ekran görüntüsünü silin. |
| `NODE` veya `PROJECT` değişkenini yeni terminalde kaybetmek | LAB-09-02, LAB-09-04 | Hata tablosu; "her yeni terminalde değişken satırlarını yeniden çalıştırın". |
| LAB-09-02 Adım 9'u `kubeadmin` olarak `--as` olmadan çalıştırıp farklı SCC görmek | LAB-09-02 | `--as=developer` neden var: belgeye göre cluster-admin'in SCC kümesinde `anyuid` önceliklidir; `runAsUser` vermeyen, `kubeadmin`'in doğrudan oluşturduğu Pod `anyuid` alır (`security-context-constraints-about.adoc`; provada gözlenecek). |
| LAB-09-05'te `kubeadmin` ile "düzeltmek" (kotayı silmek) | LAB-09-05 | `oc whoami` kontrolü; `pod-cases.sh reset --yes` + `setup`; ek gözlem satırına dönüştürün. |
| LAB-09-05 Bilet #4 için `anyuid` SCC'sini çözüm olarak önermek | LAB-09-05 | Güvenlik istisnasıdır, yönetici kararıdır (M10-A); önerilen yol image'ı root gerektirmeyecek hale getirmek. |

## 6. Ders öncesi ortam hazırlığı

### 6.1 Her sınıftan önceki hafta — yeniden doğrulama

| # | Kontrol | Kaynak | Sonuç / tarih |
|---|---|---|---|
| 1 | OpenShift Local sürümleri hâlâ 2.64.0 (4.22.14) ve 2.65.0 (5.0.0) mı? Değiştiyse README 3.2 ve "Örnek çıktı"lar | `versions.yaml`, `github.com/crc-org/crc/releases` | |
| 2 | `ubi10/httpd-24:10.3` ve `ubi10/ubi-minimal:10.3` etiketleri hâlâ çekilebiliyor mu? | `registry.access.redhat.com` | |
| 3 | Varsayılan admission eklenti listesi değişti mi? | `openshift-docs` `modules/admission-plug-ins-default.adoc` (iki dal) | |
| 4 | Capability tablosu değişti mi? | `installing/overview/cluster-capabilities.adoc` | |
| 5 | `scripts/m09/pod-cases.sh` güncel mi (`--help`)? 2026-12-10'da OpenShift Local 5.0.0'da `setup`/`check`/`reset`/`reset --yes` gerçek cluster'da çalıştı (`field-notes.md` L5-01); betik değiştiyse yeniden deneyin | `scripts/README.md` | |
| 6 | `field-notes.md` "doğrulanmalı" listesinde kapanan maddeler materyale işlendi mi? | `field-notes.md` | |

### 6.2 Eğitmen ortamı (ders günü)

- [ ] Eğitmen instance'ı ders başlamadan **en az 20 dk önce** başlatılmış; `oc get co` bütün satırlarda `Available=True`, `Progressing=False`, `Degraded=False` (kararlı).
- [ ] `oc debug node` araç image'ı önceden çekilmiş: ders öncesi bir kez `oc debug node/"$NODE" -- chroot /host true` çalıştırın (ilk çalıştırma beklemesi derste olmasın). Ardından `openshift-debug-*` namespace'i kalmadığını kontrol edin.
- [ ] **D4 provası** aynı gün yapılmış: Console Pod'u silinip geri geldiği ve `co/console`'un kararlı kaldığı görülmüş. Prova sırasında kaydedilmiş çıktı yedek olarak hazır.
- [ ] 3 üyeli etcd (`endpoint status --cluster -w table`) ve HA `oc get nodes` kayıtlı çıktıları hazır; "Örnek çıktı" veya `evidence/` kaynaklı olduğu slaytta yazılı.
- [ ] `oc adm release info` instance'ta denenmiş (pull secret + ağ); çalışmıyorsa kayıtlı çıktı hazır, LAB-09-03 Adım 3'ün fallback'i (`-a ~/pull-secret.txt`) denenmiş. Pull secret ekranda **gösterilmez**.
- [ ] LAB-09-05 kurulumu: `pod-cases.sh setup` öğrenci instance'larında önceden çalıştırılabilir (veya ders sırasında); betik beklenmedik biçimde çalışmazsa `challenge-solutions.md` Ek A manifest'leri hazır.
- [ ] `scripts/m09/pod-cases.sh` (`setup`, `check`, `reset --yes`) hazır; paylaşımlı cluster'da öğrenci başına `--user <öğrenci>` ile çalıştırın (ayrıntı: `scripts/README.md`).
- [ ] Ekran paylaşımı için ayrı terminal profili: büyük yazı, geçmişte parola/token yok. Paylaşılan terminalde `crc console --credentials`, `oc whoami -t`, `-v=8/9`, `cat ~/.kube/config` **çalıştırılmaz**.

### 6.3 Öğrenci ortamı (ders öncesi duyuru)

- [ ] ENV-01 Faz A–F tamamlanmış; `crc start` en az bir kez başarılı (M06 LAB-06-07).
- [ ] Ders günü: "VM'i ve `crc start`'ı ders başlamadan 20 dk önce başlatın."
- [ ] `kubeadmin` parolası öğrencinin elinde (`crc console --credentials`, ekran paylaşımı kapalıyken).
- [ ] `developer` kullanıcısıyla giriş yapılabiliyor (LAB-09-02, LAB-09-05).
- [ ] Kurs deposu `~/openshift` altında güncel (`git pull`).

## 7. Ders sonrası sıfırlama

Modül cluster kapsamlı nesne oluşturmaz; instance yeniden kurulmaz.

### Öğrenci kontrol listesi (her gün sonunda)

```bash
oc login -u kubeadmin https://api.crc.testing:6443
oc get projects -o name | grep -E '/m09-' || echo "no m09 projects"
oc get ns -o name | grep -E 'openshift-debug' || echo "no debug namespaces"
rm -rf ~/m09/lab-09-03/inspect-kube-apiserver
crc stop
```

**Açıklama:**

- `grep -E '/m09-'`: LAB-09-02 (`m09-<kullanıcı>`) ve LAB-09-05 (`m09-lab05-<kullanıcı>`) projelerinden kalan var mı. Varsa `oc delete project <ad>` ile silin (LAB-09-05 için `pod-cases.sh reset --yes`; seçeneksiz `reset` yalnızca listeler).
- `grep -E 'openshift-debug'`: `oc debug node` (etkin projede Pod Security `enforce=privileged` etiketi yoksa) geçici bir namespace açar; komut yarıda kesildiğinde bu namespace kalabilir. Kalan varsa `oc delete ns <ad>`.
- `rm -rf …inspect-kube-apiserver`: LAB-09-03 Adım 7'nin yerel çıktısı (sertifika içerebilir).
- `~/m09/` altındaki notlar ve mini proje saklanır.

Ardından Cloud Shell'de veya Mac'te VM'i durdurun ve `TERMINATED` durumunu görün (ENV-01 H.2).

### Eğitmen

- [ ] D4'te silinen Console Pod'unun yerine yenisinin `Running` olduğu ve `co/console`'un kararlı olduğu kontrol edildi.
- [ ] D3'teki demo projesi silindi; `openshift-debug-*` namespace'i yok.
- [ ] Sınıfta gözlenen gerçek hata metinleri ve süreler `field-notes.md`'ye işlendi (sırsız).
- [ ] Öğrenci teslimlerinde (çalışma sayfası, `diagnosis.md`, mini proje) token, parola, kubeconfig içeriği veya harici IP yok.
- [ ] Eğitmen instance'ı `crc stop`; VM durduruldu, `TERMINATED`.

## 8. Ortamı olmayan öğrenci ve sınıf gerçekliği

- **Developer Sandbox (`ENV-00`):** Yalnızca LAB-09-02 Bölüm A yapılabilir (proje Sandbox'ın verdiği projedir; `PROJECT=$(oc project -q)`). Bölüm B–C ve diğer lablar cluster-admin ister.
- **Paylaşımlı cluster (K-M09-4 açık):** Plan, paylaşımlı cluster'da bu modülün yalnızca eğitmen demosu + kayıtlı kanıt olarak işlenmesini öngörür; node'a `oc debug` sınıfça yapılmaz. LAB-09-02 Bölüm A ve LAB-09-05 öğrenci başına proje + `admin` rolüyle yapılabilir (LimitRange/ResourceQuota'yı eğitmen kurar). Karar verilene kadar her öğrenci kendi instance'ında çalışır.
- **Instance'ı açılmayan öğrenci:** LAB-09-01, 03, 04'ü eğitmenin kayıtlı kanıtı (`evidence/`, oluştuğunda) üzerinden çalışma sayfasıyla analiz eder; LAB-09-02'yi Sandbox'ta Bölüm A olarak yapar.
- **Maliyet:** Her gün öğrenci VM'leri ~3,5 saat açık kalır. Ders sonunda `TERMINATED` kontrolü zorunludur.

## 9. Ek: Plan – README – slayt – lab eşlemesi

| Plan bölümü | README | Mimari | Slayt | Lab / Demo | Hedef |
|---|---|---|---|---|---|
| Katmanlar; 4.22 ↔ 5.0 tabanı | 5.1, 5.14 | D1, D2 | S1 | D1, LAB-09-01 Adım 1 | H9 |
| Control plane bileşenleri; statik Pod, Operator, operand, revizyon | 5.2, 5.3 | D3, D4 | S2 | LAB-09-01 | H1 |
| etcd: Raft, quorum, lider | 5.4 | D5 | S3 | D2, LAB-09-01 Adım 5 | H1, H8 |
| API yapısı; istek yolu | 5.5, 5.6 | D6 | S4 | D3, LAB-09-02 Bölüm A | H2 |
| Admission zinciri | 5.7 | D7 | S5 | LAB-09-02 Bölüm B, LAB-09-05 | H3 |
| Uzlaştırma ve lider seçimi | 5.8 | D8 | S2, S4 (D4 ile S6'da pekiştirilir) | D4, LAB-09-01 Adım 6 | H1 |
| CVO, ClusterOperator, capability; CVO ↔ OLM | 5.9 | D9, D10 | S6 | LAB-09-03 | H4, H5 |
| Node'un içi; RHCOS | 5.10, 5.11 | D11, D12 | S7 | D5, LAB-09-04 Adım 1–4 | H6 |
| Ignition ve MCO | 5.12 | D13 | S8 | LAB-09-04 Adım 5–6 | H7 |
| Topolojiler; arıza → bileşen | 5.13, 11, 12 | D14, D15 | S9 | LAB-09-05 | H8, H2, H3 |
| Mini proje | 13 | D6 | S9 sonu | — | H2, H3 |
