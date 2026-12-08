# M05 — Eğitmen Notları

Bu dosya, M05'i (Red Hat Ekosistemi ve OpenShift'e Giriş) sınıfta anlatacak eğitmen için zaman planını, demo özetini, vurgulanacak noktaları, sınıf sorularını, sık öğrenci hatalarını, ders öncesi hazırlığı, ders sonrası sıfırlamayı ve plan–README–lab eşlemesini içerir. Öğrencilere dağıtılmaz.

> **Not — Bakım yükü:** Bu modülün içeriği (ürün adları, abonelik koşulları, deneme süreleri, adresler, menü adları) sık değişir. Ders notu ve lablar **2026-12-07** tarihinde doğrulandı. Her sınıftan önceki hafta bölüm 6.1'deki yeniden doğrulama tablosunu doldurun ve son doğrulama tarihini aşağıya yazın.
>
> **Son doğrulama tarihi (eğitmen doldurur):** `2026-12-07` (ilk yazım) · sonraki: ____

## İçindekiler

1. Bölüm bazında zaman planı
2. Demo senaryosu
3. Vurgulanacak noktalar
4. Sınıfa sorulacak sorular
5. Sık yapılan öğrenci hataları
6. Ders öncesi ortam hazırlığı
7. Ders sonrası sıfırlama
8. Sınıf kullanımı ve hesap kuralları (K-09)
9. Ek: Plan – README – slayt – lab eşlemesi

---

## 1. Bölüm bazında zaman planı

Modül planı teori 2 saat + lab 1 saat öngörür. README'deki lab süreleri toplamı 65 dakikadır (LAB-05-01 25 dk, LAB-05-02 25 dk, LAB-05-03 15 dk); planda LAB-05-02 20 dakika olarak geçiyordu, README'de ENV-01 yolu eklenince 25 dakikaya çıktı. Aradaki 5 dakika aşağıdaki planda molalardan değil, bütün oturumun toplam süresinden karşılanır. Her öğrenci kendi Red Hat hesabıyla ve kendi Sandbox'ı **veya** kendi OpenShift Local'ıyla çalışır; paylaşımlı cluster yoktur.

**Önerilen model: tek oturum, ~3 sa 25 dk (iki mola dahil).**

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 8 dk | Açılış: "Kaç Red Hat ürün adı biliyorsunuz?" Sınıfa söyletip tahtaya rastgele yazın (README 1). Modülün dört sorusu: hangisi ne, hangisi ücretsiz, nereden indirilir, Kubernetes'ten farkı ne? | S1 | Tahtadaki ad yığınını oturum boyunca silmeyin; 0:32'de bu adları haritaya yerleştireceksiniz. |
| 0:08 | 12 dk | Açık kaynak modeli: upstream → ürün, aboneliğin dört bileşeni, Kubernetes'in ~1 yıllık yama süresi (5.1) | S1 | **Atlanamaz:** "OKD, OpenShift'in deneme sürümü değildir" uyarısı. Sınıf sorusu: "Kubernetes ücretsizken bir kurum neden OpenShift'e para verir?" |
| 0:20 | 12 dk | İşletim sistemleri: RHEL, RHCOS (değişmez, MCO yönetir), FCOS ve SCOS (5.2) | S1 | "RHCOS'a RHEL gibi davranmayın" uyarısını yüksek sesle okuyun. 4.22 → RHEL 9.8, 5.0 → RHEL 10.2 tablosunu tek cümleyle geçin. |
| 0:32 | 18 dk | OpenShift ailesi (5.3), sanallaştırma tarafı (5.4); ürün haritasını tahtada birlikte çizme (README 6) | S1 | Açılıştaki adları kutulara taşıyın: topluluk / Red Hat ürünü / yönetilen hizmet / öğrenme ortamı. RHV'yi haritanın **dışına** yazın (ömrü bitti). P4 profilindeki (VMware/RHV yöneticisi) öğrencilere 5.4'teki karşılık tablosunu gösterin. |
| 0:50 | 10 dk | Mola | | Ders öncesi hazırlıkta Sandbox'ı açamayan öğrencilerle konuşun (bölüm 5). |
| 1:00 | 20 dk | Hesap ve abonelik rehberi (5.6) **özet**; "Ücretsiz mi?" tablosu (5.7); pull secret ve güvenli saklama kuralları (5.6.7) | S2 | Rehberi okutmayın; 5.7 tablosunu anlatın, ayrıntıyı README'ye bırakın. **Atlanamaz:** pull secret'ın dört kuralı. "Pull secret paroladır" cümlesini sınıfa tekrar ettirin. |
| 1:20 | 8 dk | **Demo A** — Portal turu (`demo-script.md`) | S2 | Hesap bilgisi göstermeden; pull secret düğmelerine dokunmadan. |
| 1:28 | 25 dk | `LAB-05-01` | S2 | **Atlanamaz:** Adım 3 (pull secret'ın yeri, indirmeden) ve Adım 6 (gizlilik kontrolü). Challenge'ı ödeve bırakın. |
| 1:53 | 10 dk | Mola | | ENV-01 kullanan öğrencilerin `crc status` çıktısında iki `Running` olduğunu kontrol edin. |
| 2:03 | 15 dk | Kubernetes ile OpenShift arasındaki farklar: "OpenShift = Kubernetes + platform" diyagramı, karşılaştırma tablosu, `restricted-v3` notu (5.5); isteğin yolculuğu (6) | S3 | **Atlanamaz:** fark tablosu. M04'ün 2.1 köprü tablosuna geri dönün. |
| 2:18 | 12 dk | **Demo B** — Kubernetes manifest'i OpenShift Local'da: rastgele UID, SCC açıklaması, `Route` (`demo-script.md`) | S3 | Ardından gelen lab aynı adımları öğrenciye yaptırır; demoda hız değil "neye bakılacağı" önemlidir. |
| 2:30 | 25 dk | `LAB-05-02` | S3 | **Atlanamaz:** Adım A4/B4 (UID ve SCC). Adım A7/B7 isteğe bağlıdır; Demo B'de gösterdiyseniz atlatın. |
| 2:55 | 8 dk | Gerçek hayat senaryosu (12); maliyet ve güvenlik özeti (9) | S4 | Üç soruyu (OKD mi OpenShift mi, kendi veri merkezi mi yönetilen hizmet mi, VM'ler) tartışma olarak açın; model yanıt `challenge-solutions.md` bölüm 1. |
| 3:03 | 15 dk | `LAB-05-03` (bireysel veya 2–3 kişilik gruplar) | S4 | "Tek doğru cevap yok" cümlesiyle başlayın. Grup sunumu isterseniz +10 dk (README'nin sınırını aşar; zamanınız yoksa sunumları bir sonraki dersin başına alın). |
| 3:18 | 7 dk | Kapanış: mini proje (13), quiz, `field-notes.md` hatırlatması; ENV-01 öğrencilerine `crc stop` ve VM durdurma | S4 | Bölüm 7'deki öğrenci kontrolünü herkese çalıştırtın. |

Dağılım: teori ve demo 120 dk (açılış ve kapanış dahil), lab 65 dk, mola 20 dk.

### Kendi kendine çalışma temposu (sahibi ve sınıf dışı öğrenciler için)

İki oturum önerilir. ENV-01 kullanıyorsanız ikinci oturumdan önce `crc start` çalıştırın; birkaç dakika sürer.

| Oturum | İçerik | Tahmini süre |
|---|---|---|
| 1 | README 1–5.4, 5.6–5.7, 6, 7 + LAB-05-01 | ~1 sa 45 dk |
| 2 | README 5.5, 8–14 + LAB-05-02 + LAB-05-03 + mini proje | ~1 sa 45 dk (ENV-01'de `crc start` hariç) |

### Profil bazlı hız

- **Geliştirici geçmişi olanlar** 5.5'i ve LAB-05-02'yi hızlı geçer. Onlara LAB-05-02 challenge 4'ü (PodSecurity uyarısını kaldırmak) ve challenge 2'yi (iki projede UID karşılaştırması) verin.
- **VMware/RHV yöneticileri (P4)** 5.4'te ve LAB-05-03 Senaryo 2'de çok soru sorar. Ayrıntıyı M21–M26'ya erteleyin; bu modülde yalnızca "OpenShift Virtualization ayrı ürün değildir" ve "RHV'nin ömrü 2026-08-31'de bitti" mesajını verin.
- **Tamamen yeni başlayanlar** ad sayısından bunalır. Haritayı dört kutuyla (topluluk / ürün / yönetilen hizmet / öğrenme ortamı) sınırlayın; bir adı duyduklarında "hangi kutuda?" diye sordurun.
- **Kurumsal e-postayla hesap açmış öğrenciler** LAB-05-01'de farklı ekranlar görür. Ders öncesinde kişisel hesap açmalarını isteyin (bölüm 6.1).

### Zaman daralırsa

- **Atlanamaz:** OKD yanılgısı (5.1); RHCOS uyarısı (5.2); fark tablosu (5.5); "Ücretsiz mi?" tablosu (5.7); pull secret güvenliği (5.6.7); LAB-05-01 Adım 3 ve 6; LAB-05-02 Adım A4/B4.
- **Kısaltılabilir veya atlanabilir:** Windows değerlendirme lisansı (5.6.11, tek cümle); RHCOS dosyaları ve indirme ayrıntısı (5.6.8, "yerleri README'de" deyin); topluluk alternatifleri (5.6.10); Operator katalogları (5.6.9, tek cümle, ayrıntı M10); LAB-05-02 Adım A6/B6 (API grupları, Demo B'de gösterildiyse); Adım A7/B7.
- **Ödeve kaydırılabilir:** bütün lab challenge'ları; LAB-05-03'ün grup sunumu; mini proje.

### Uzun bekleme noktaları (anlatım yerleştirilebilir)

| Bekleme | Yaklaşık | Bu sırada anlatın |
|---|---|---|
| ENV-01: `crc start` (cluster kapalıysa) | Birkaç dakika (ölçülmedi) | Ders öncesinde başlatılmalı; derste başlatılırsa 5.2'deki RHCOS ve MCO konusunu anlatın: CRC VM'inin içinde de RHCOS çalışır. |
| ENV-00: Sandbox'ın ilk açılışı (**Launch**) | Ölçülmedi | Sandbox'ın 30 günlük, paylaşımlı yapısı; neden cluster-admin olmadığınız. |
| LAB-05-02 Adım A3/B3: `agnhost` image'ının ilk çekilmesi | 10–60 sn (ölçülmedi) | Sarı PodSecurity uyarısının neden hata olmadığı. |
| LAB-05-02 Adım B5: Route adının çözülmemesi ve `--resolve` yedeği | 1–2 dk | Router'ın isteği `Host` adına (SNI) göre eşlemesi; M04'teki Ingress `Host` başlığı. |

Süreler tahminidir; sahibin `field-notes.md` ölçümleriyle güncellenecektir.

---

## 2. Demo senaryosu

Ayrıntılı, adım adım senaryo: [`demo-script.md`](demo-script.md).

**Demo A — Portal turu (~8 dk, S2):** Hybrid Cloud Console (Downloads, OpenShift Local sayfası, pull secret bölümünün **yeri**, Cluster Type sayfası), Customer Portal (yaşam döngüsü sayfası, bilgi bankası araması), Ecosystem Catalog (`ubi10/httpd-24` sayfası), Red Hat Developer (RHEL indirme). Hesap menüsü açılmaz; abonelik sayfası canlı gösterilmez, anlatılır.

**Demo B — Kubernetes manifest'i OpenShift Local'da (~12 dk, S3):** M04'teki `web-deploy.yaml` ve `web-svc.yaml`'ın M04 kopyalarıyla aynı olduğunu `diff` ile gösterme; `developer` kullanıcısıyla `oc apply`; sarı PodSecurity uyarısı; `id` çıktısında rastgele UID, Pod'daki `runAsUser`, `openshift.io/scc` açıklaması ve projenin UID aralığı; `Route` ile `curl` döngüsü; `oc api-resources --api-group=route.openshift.io`; isteğe bağlı olarak root isteyen Pod'un reddedilmesi. Ayrı bir makinede `kind` cluster'ı varsa aynı dosyanın orada `uid=0(root)` ile çalıştığı ve `Route`'un `no matches for kind "Route"` hatası verdiği gösterilir.

**Demonun amacı:** Planın "eğitmen notu odağı"ndaki demo fikrini uygular. Plan karşılaştırmayı Sandbox'ta öngörüyordu; README'de kursun prova ortamı ENV-01 olduğu için demo OpenShift Local'da yapılır, Sandbox yedek yoldur.

**Yedek plan:** OpenShift Local yanıt vermezse aynı demoyu kendi Sandbox'ınızda Console ile yapın (LAB-05-02 Yol A); o da olmazsa LAB-05-02 Adım B4, B5 ve B7'deki örnek çıktılar üzerinden anlatın ve bunların örnek çıktı olduğunu söyleyin. Ayrıntı `demo-script.md` yedek plan tablosunda.

---

## 3. Vurgulanacak noktalar

1. **Red Hat yazılımı değil, aboneliği satar.** Abonelik dört şey verir: destek, yayımlanmış yaşam döngüsü (ör. 4.22 EUS), sertifikasyon, güncellenmiş içerik ve kimlik doğrulamalı registry erişimi (5.1). "Kubernetes ücretsizken neden para?" sorusunun yanıtı budur.
2. **OKD ≠ OpenShift denemesi.** OKD ayrı bir topluluk dağıtımıdır (SCOS node'ları, topluluk desteği, kendi sürüm takvimi). OpenShift'in denemesi 60 günlük, kendi kendine destekli bir değerlendirme aboneliğidir. Modülün en sık yanılgısıdır.
3. **ROSA ve ARO ayrı ürün değil, OpenShift'in yönetilen biçimleridir.** Aynı `oc`, aynı Web Console, aynı API'ler; fark, cluster'ı kimin işlettiği ve faturanın nereye gittiğidir.
4. **RHCOS bir "sunucu" değil, cluster'ın parçasıdır.** Node'a SSH ile girip `dnf install` yapmak desteklenen yol değildir; değişiklik `MachineConfig` ile yapılır (M09, M19).
5. **OpenShift Virtualization ayrı bir ürün değildir.** Kendi yönettiğiniz OpenShift aboneliklerine, OVE'ye ve ROSA'ya dahildir. RHV 4.4'ün ömrü 2026-08-31'de bitti.
6. **Developer Sandbox ve OpenShift Local öğrenme ortamıdır, üretim değil.** Sandbox 30 gün, paylaşımlı, cluster-admin yok, 12 saat Pod sınırı. OpenShift Local "yalnızca yerel geliştirme, deneme ve test" içindir.
7. **Developer Subscription for Individuals bireyseldir.** "Küçük üretim" ifadesi bir şirketin üretim sistemlerinde kullanılabileceği anlamına gelmez; kurumlar için Developer Subscription for Teams (uygun Red Hat müşterilerine ek ücret olmadan, satış temsilcisi üzerinden) veya kurumun kendi aboneliği vardır.
8. **Pull secret bir paroladır.** Repoya, sohbete, e-postaya, ekran görüntüsüne, `evidence/` altına girmez; `600` izinli dosyada, git çalışma ağacının dışında durur; `cat` ile ekrana basılmaz. Eğitmen pull secret istemez.
9. **Kubernetes manifest'leri OpenShift'te değişmeden çalışır; değişen, container'ın kullanıcısıdır.** SCC (`restricted-v2`) projenin aralığından root olmayan bir UID atar; root isteyen Pod reddedilir. `restricted-v3` 4.20'den beri vardır ama `hostUsers: false` ister; sıradan Pod'lar ona uymaz.
10. **"Hangi portalın işi?" sorusu menü yolundan değerlidir.** İndirme ve OpenShift hesap işi → console.redhat.com; çözüm makalesi, yaşam döngüsü, politika → access.redhat.com; sertifikalı image/ürün → catalog.redhat.com.
11. **60 günlük denemeyi erken başlatmayın.** Süre etkinleştirmeyle başlar; aynı deneme ancak son bitişten 90 gün sonra yeniden alınabilir. Gerçekten cluster kurulacak modüle (M18) kadar bekleyin.

---

## 4. Sınıfa sorulacak sorular

| Soru | Ne zaman | Beklenen yanıtın özü |
|---|---|---|
| "Kaç Red Hat ürün adı biliyorsunuz?" | Açılış (S1) | Serbest; tahtaya yazın, 0:32'de haritaya yerleştirin. |
| "Kubernetes ücretsizken bir kurum neden OpenShift'e para verir?" | 5.1 (S1); LAB-05-03 sonunda tekrar | Aboneliğin dört bileşeni (destek, yaşam döngüsü/EUS, sertifikasyon, güncellenmiş içerik) + hazır gelen platform bileşenleri (5.5). Kubernetes alt sürümü ~1 yıl yama alır. |
| "OKD, OpenShift'in ücretsiz sürümü müdür?" | 5.1 / 5.3 (S1) | Hayır. Ayrı topluluk dağıtımı; SCOS, topluluk desteği; Red Hat içeriğini OKD'de Red Hat pull secret'ı ile çekmek koşullara aykırı. |
| "Bir OpenShift node'unda bir paket eksik. SSH ile girip `dnf install` yapabilir misiniz?" | 5.2 (S1) | Desteklenen yol değil; değişiklik kaybolabilir veya MCO ile çakışır; `MachineConfig` kullanılır (M09, M19). |
| "ROSA'da `oc` farklı mıdır?" | 5.3 (S1) | Hayır; aynı `oc`, aynı API. Fark işletim sorumluluğu ve faturalama. |
| "OpenShift Virtualization için ayrı bir lisans mı alınır?" | 5.4 (S1) | Hayır; kendi yönettiğiniz OpenShift aboneliklerine, OVE'ye ve ROSA'ya dahildir. Yalnızca VM için OVE paketi vardır. |
| "Kurumunuz hâlâ RHV kullanıyorsa ne yapmalı?" | 5.4 (S1) | RHV 4.4'ün ömrü 2026-08-31'de bitti; desteklenen bir platforma taşınmalı (kursta hedef: OpenShift Virtualization + MTV, M26). |
| "Developer Subscription'ı şirketinizin üretim sunucusuna kurabilir misiniz?" | 5.6.2 (S2) | Hayır; bireysel, devredilemez, kurum adına kullanılamaz. Ekipler için Developer Subscription for Teams veya kurumun aboneliği. |
| "OpenShift'in 60 günlük denemesini bugün başlatalım mı?" | 5.6.4 / 9 (S2) | Hayır; süre etkinleştirmeyle başlar, 90 gün bekleme var. M18'e kadar bekleyin. |
| "Pull secret'ı neden bir parola gibi koruyoruz? İçinde ne var?" | 5.6.7 (S2) | Hesabınıza özel kimlik bilgileri: `cloud.openshift.com`, `quay.io`, `registry.connect.redhat.com`, `registry.redhat.io`. Sahibi adına image çekmeye ve sağlık verisi göndermeye yarar. |
| "Sınıf kanalına biri yanlışlıkla pull secret yapıştırdı. Ne yapılır?" | 5.6.7 (S2) | Mesaj silinir; sızmış sayılır; "How to request pull-secret rotation" makalesindeki yoldan yeni pull secret istenir (adımlar doğrulanmadı); kurulu cluster'larda güncellenir. |
| "Bir image'ın Red Hat tarafından yayımlandığını nereden anlarsınız?" | LAB-05-01 (S2) | Ecosystem Catalog (catalog.redhat.com). |
| "`registry.access.redhat.com` ile `registry.redhat.io` farkı?" | 5.6.6 (S2) | İlki kimlik doğrulaması istemez (UBI); ikincisi ister (Red Hat girişi veya registry service account). |
| "M04'teki manifest'leri OpenShift için yeniden yazmamız gerekir mi?" | 5.5 / Demo B (S3) | Hayır; `Deployment`, `Service` aynı API nesneleridir. Değişen container kullanıcısıdır. |
| "UID'yi biz yazmadık; kim yazdı ve neye göre?" | Demo B / LAB-05-02 Adım B4 (S3) | SCC (`restricted-v2`), projenin `openshift.io/sa.scc.uid-range` aralığının ilk değeri. |
| "`gid=0(root)` gördünüz. Container root mu?" | LAB-05-02 Adım B4 (S3) | Hayır; kullanıcı root **grubunun** üyesi, root kullanıcısı değil. M03'teki `chgrp -R 0 && chmod -R g=u` kuralının nedeni. |
| "`restricted-v3` bütün kullanıcılara açıksa Pod'umuz neden `restricted-v2` aldı?" | 5.5 / LAB-05-02 Adım B4 (S3) | `restricted-v3` `hostUsers: false` ister; manifest bu alanı yazmadığı için doğrulamadan geçemez. |
| "Sarı `would violate PodSecurity` uyarısı bir hata mı?" | LAB-05-02 Adım B3 (S3) | Hayır; nesne oluşturulur. Pod Security Admission eksik güvenlik alanlarını hatırlatır; SCC bunları Pod oluşturulurken doldurur. |
| "Tarayıcıda Route'u yenileyince hep aynı Pod adı geliyor. Yük dengeleme bozuk mu?" | LAB-05-02 Adım A5 (S3) | Hayır; router çerezle oturum yapışkanlığı uygular. `curl` çerez saklamaz, farklı Pod'lar görülür (varsayılan algoritma `random`). |
| "Sandbox'ta neden cluster-admin değilsiniz?" | LAB-05-02 (S3) | Paylaşımlı, çok kiracılı cluster; kendi projeniz dışında bir şeyi değiştirebilmek diğer kullanıcıları etkiler. |
| "OKD ücretsiz; OpenShift'e neden para verelim?" | README 12 (S4) | Karar etkenleri: üretimde destek ve yaşam döngüsü, sertifikalı yazılım, ekibin sorun çözme kapasitesi, denetim/uyumluluk. |

---

## 5. Sık yapılan öğrenci hataları

Önce ipucu verin, sonra yönlendirin. Bu modülde çoğu hata bir **kavram yanılgısıdır**; doğru yanıtı söylemek yerine öğrenciyi README'deki ilgili satıra götürün ve kendisinin okumasını isteyin.

| Belirti | Neden | Eğitmenin yaklaşımı (önce ipucu) |
|---|---|---|
| "OpenShift ücretli, öyleyse öğrenemem." | Ücretsiz öğrenme yollarını bilmemek | "5.7 tablosunda 'Ücretsiz' yazan satırları sayın." Sandbox, OpenShift Local indirmesi, `oc`, UBI image'ları, OKD. |
| "OKD, OpenShift'in deneme sürümü." | Topluluk dağıtımı ile değerlendirme aboneliğini karıştırmak | "OKD'nin node'larında hangi işletim sistemi çalışıyor? Desteği kim veriyor?" 5.1 uyarısını okutun. |
| ROSA/ARO'yu ayrı bir Kubernetes ürünü sanmak | Yönetilen hizmet ile ürünü karıştırmak | "ROSA'da hangi CLI'ı kullanırsınız?" 5.3'teki "ayrı ürünler değil" cümlesi. |
| RHCOS'a RHEL gibi davranmak ("node'a girip paket kurarım") | RHEL alışkanlığı | "Bir sonraki cluster güncellemesinde o paket ne olur? Node'un işletim sistemini kim güncelliyor?" 5.2 uyarısı. |
| "Developer Subscription küçük üretime izin veriyor, şirkette kullanırım." | "Küçük üretim" ifadesini bireysel kısıttan ayırmak | "Koşullar 'kimin adına' kullanılabildiğini söylüyor?" 5.6.2 uyarısı. |
| Şirket e-postasıyla kayıt; portalda başka şirketin adı ve aboneliği | Hesabın kurumsal organizasyona bağlanması | "Hesap menüsünde hangi kuruluş adı görünüyor?" Kişisel e-postayla ayrı hesap açtırın (README 11). |
| Pull secret'ı sohbet kanalına veya hata raporuna yapıştırmak | Pull secret'ın parola olduğunu kavramamak | Mesajı hemen sildirin; özel olarak konuşun; sızmış kabul edip yenileme yolunu gösterin (5.6.7). Sınıfta adı geçmeden "pull secret'ı paylaşmıyoruz" kuralını tekrar edin. |
| LAB-05-01'de pull secret'ı "denemek için" indirmek | Adım 3 uyarısını atlamak | "Bu dosyaya bugün ihtiyacınız var mı?" LAB-05-01 "Sık karşılaşılan hatalar" satırındaki silme adımı; paylaşmadıysa yenileme gerekmez. |
| Cluster Type sayfasında ROSA/ARO sihirbazını veya deneme düğmesini başlatmak | Merak | Bulut hesabı bağlama veya deneme etkinleştirme adımından **önce** durdurun. "Bu düğme neyi başlatır, ne kadar sürer?" 9 Maliyet. |
| Abonelik sayfasının ekran görüntüsünü hesap/sözleşme numaralarıyla paylaşmak | Gizlilik farkındalığı | "Bu görüntüde sizi tanımlayan hangi sayılar var?" Görüntüyü sildirin. |
| Sandbox'ı kalıcı ortam sanmak, manifest'leri yalnızca Console'da tutmak | 30 gün ve 12 saat kuralını bilmemek | "30 gün sonra bu uygulama nerede olacak?" Manifest'leri dosyada tutun (README 11, "expired" satırı). |
| ENV-01'de `oc: command not found` | Yeni SSH oturumunda `eval $(crc oc-env)` unutuldu | "Bu terminalde `crc oc-env` çalıştırdınız mı?" |
| ENV-01'de `kubeadmin` bağlamında lab yapmak | Ön kontroldeki `oc whoami` atlandı | "`oc whoami` ne diyor?" `kubeadmin`, root Pod adımında farklı (daha geniş) SCC'lere erişebilir; lab amacını bozar. `oc login -u developer https://api.crc.testing:6443`. |
| Sarı PodSecurity uyarısını hata sanıp manifest'i değiştirmeye çalışmak | Uyarı ile hatayı ayırmamak | "Son satırda `created` yazıyor mu?" Adım B3 yorumu; isteyene challenge 4. |
| `curl: (6) Could not resolve host` görüp Route'un bozuk olduğunu düşünmek | Route adının VM'de çözülmemesi | "`getent hosts` bu ad için ne diyor?" Adım B5'teki `--resolve` yedeği. |
| Tarayıcıda hep aynı Pod adını görüp "yük dengeleme çalışmıyor" demek | Oturum yapışkanlığı | "Tarayıcı bu siteden ne saklıyor?" Gizli pencere veya `curl` döngüsü. |
| Root Pod reddedilince SCC'yi gevşetmek istemek (`anyuid`) | Güvenlik kontrolünü engel sanmak | "Bu image gerçekten root'a mı ihtiyaç duyuyor?" M03'teki root olmayan image kuralı; SCC vermek bir güvenlik kararıdır (M10, M33). |
| Challenge 2'den sonra `lab05b`'de kalıp sonraki komutları orada çalıştırmak | `oc new-project` bağlamı yeni projeye geçirir | "`oc project` ne diyor?" `oc project lab05`. |
| LAB-05-03'te 8 GB dizüstüye OpenShift Local önermek | Donanım alt sınırını kontrol etmemek | "`openshift` preset'i en az ne kadar bellek istiyor?" (10.5 GB) |
| LAB-05-03'te kredi kartı olmayan öğrenciye GCP denemesini sorunsuz önermek | Senaryodaki "kredi kartı yok" kısıtını atlamak | "GCP ücretsiz denemesi kayıtta ne istiyor?" (ödeme bilgisi) |
| LAB-05-03'te fiyat yazmak | Kuralı atlamak | Kural 2'yi okutun: "ücretsiz", "abonelik", "bulut faturası" düzeyinde kalın. |

---

## 6. Ders öncesi ortam hazırlığı

### 6.1 Bir hafta önce

- [ ] **Öğrencilere duyuru gönderin.** Duyuruda şunlar olsun:
  - **Kişisel Red Hat hesabı:** Kişisel e-postayla açılmış bir hesap (M00, LAB-00-04). Şirket e-postasıyla açılmış hesap kurumsal bir organizasyona bağlı olabilir; kurs için ayrı, kişisel hesap açılsın.
  - **Red Hat Developer programı:** developers.redhat.com'da giriş yapılıp programa katılım tamamlanmış olsun (ücretsiz üyelik). Pull secret ve OpenShift Local sayfası buna bağlıdır.
  - **Developer Sandbox etkin olsun:** Sandbox 30 gün sürer; M00'dan bu yana 30 günden fazla geçtiyse yeni deneme başlatılmalı. Etkinleştirme telefon doğrulaması ister (`+90` seçili, numara başında `0` olmadan; README 11). Bunu ders günü değil, önceden yapın.
  - **ENV-01 kullananlar:** OpenShift Local GCP VM'inde kurulu ve Faz F–G tamamlanmış olsun (`crc start`, `oc login`). Ders günü `crc start` derse girmeden önce çalıştırılsın; VM ücreti yalnızca ders sırasında işlesin.
  - **Pull secret kuralları:** ENV-01 kullananlar pull secret'ı yalnızca ENV-01 kılavuzundaki F.2 yoluyla VM'e koyar (`install -m 600` ile boş dosya, ardından yapıştırma; git çalışma ağacının dışında, ev dizininin kökünde). İçerik `cat` ile basılmaz, sohbete, e-postaya, ekran görüntüsüne girmez. Eğitmen pull secret istemez; yardım için yalnızca hata mesajı paylaşılır.
  - **Ekran paylaşımı:** Uzaktan derste ekran paylaşan öğrenci yalnızca tarayıcı sekmesini paylaşsın; hesap menüsünü açmasın.
- [ ] **Koşulları ve adresleri yeniden doğrulayın.** Bu modülün en önemli hazırlığıdır. Aşağıdaki tabloyu doldurun; değişen bir madde varsa README'yi (yazarına) ve `field-notes.md`'yi güncelleyin, sınıfta resmî sayfadaki güncel hali söyleyin.

| # | Kontrol edilecek | Kaynak (README bölüm 15) | 2026-12-07 değeri | Son kontrol / sonuç |
|---|---|---|---|---|
| 1 | OpenShift 4.22 bakım bitişi, 5.0 tam destek bitişi | Customer Portal → OpenShift yaşam döngüsü | 2027-12-31 · 2027-11-30 | |
| 2 | RHV 4.4 ömür sonu | RHV yaşam döngüsü sayfası / API | 2026-08-31 | |
| 3 | Deneme listesi ve süreleri (OCP, OVE, OpenShift Dedicated, RHEL, Sandbox) | redhat.com/en/products/trials | 60/60/60/60/30 gün; 90 gün bekleme | |
| 4 | Sandbox koşulları (30 gün, kredi kartı yok, telefon, 12 saat Pod, VM'ler 1 saat) | developers.redhat.com/developer-sandbox/faq | Aynı | |
| 5 | Developer Subscription for Individuals (bireysel, 16 sistem, 1 yıl, kendi kendine destek) | developers.redhat.com/articles/faqs-no-cost-red-hat-enterprise-linux | Aynı | |
| 6 | RHEL'in en yeni sürümü (Developer indirme sayfası) | developers.redhat.com/products/rhel/download | 10.3 | |
| 7 | OKD güncel sürümü | okd.io | 5.0 (`5.0.0-okd-scos.9`), 5.1 geliştirme | |
| 8 | Pull secret sayfası ve OpenShift Local sayfası adresleri | console.redhat.com/openshift/install/pull-secret, /openshift/create/local | Aynı | |
| 9 | `oc` Downloads sayfası, Cluster Type sayfası | console.redhat.com/openshift/downloads, /openshift/install | Aynı | |
| 10 | Registry kimlik doğrulama makalesi, registry service account sayfası | access.redhat.com/articles/RegistryAuthentication, /terms-based-registry/ | Aynı | |
| 11 | "How to request pull-secret rotation" makalesi | access.redhat.com/solutions/6992996 | Başlık ve sorun bölümü | |
| 12 | Windows Server 2025 değerlendirme koşulları | microsoft.com/en-us/evalcenter/evaluate-windows-server-2025 | 180 gün, 10 günde etkinleştirme | |
| 13 | `versions.yaml` → `openshift_local` (2.65.0 / 5.0.0 ve 2.64.0 / 4.22.14), `openshift_local.presets.openshift` (10.5 GB) | crc.dev, crc sürüm notları | Aynı | |

- [ ] K-09 kararının güncel durumunu kontrol edin (bölüm 8). Değiştiyse README 5.6.12 ve bu dosya güncellenir.

### 6.2 Bir gün önce

- [ ] Kendi kişisel hesabınızla LAB-05-01'in on bir sayfasını bulun; menü adlarını ve doğrulanmamış düğme/alan adlarını `field-notes.md`'ye yazın. Pull secret sayfasının, düğmelere basılmadan içeriği ekranda gösterip göstermediğini kontrol edin (Demo A bunu varsayar).
- [ ] Sandbox'ınızda LAB-05-02 Yol A'yı baştan sona yapın: Import YAML, Terminal sekmesi, API Explorer menü adları; Sandbox'taki OpenShift sürümü; proje açıklamalarının görünürlüğü. Sonra temizleyin.
- [ ] ENV-01'de (GCP VM) LAB-05-02 Yol B'yi baştan sona yapın; "doğrulanmalı" maddelerini (`field-notes.md`'deki liste) işaretleyin. Özellikle: PodSecurity uyarısının görünmesi, SCC adı, Route adının VM'de çözülmesi, root Pod hata metni.
- [ ] Demo B hazırlığını yapın: `demo-script.md` → "Demodan önce".
- [ ] LAB-05-03 şablonunu (`labs/files/lab-05-03/decision-note.md`) kâğıt üzerinde çalışmak isteyen öğrenciler için basılı çoğaltın.

### 6.3 Ders günü, başlamadan önce

- [ ] Demo VM'ini başlatın ve `crc start` çalıştırın (birkaç dakika). `crc status` iki satırda `Running` göstermeli.
- [ ] Sınıf ağından şu adreslere erişimi tarayıcıda deneyin: console.redhat.com, access.redhat.com, catalog.redhat.com, developers.redhat.com. Kurumsal ağlarda çerez veya açılır pencere engeli giriş sayfalarını bozabilir.
- [ ] Demo VM'inden `agnhost` image'ının registry'sine erişimi deneyin:

```bash
curl -sI https://registry.k8s.io/v2/ | head -1
curl -sI https://registry.access.redhat.com/v2/ | head -1
```

  **Açıklama:** Birinci satır LAB-05-02'deki `agnhost` image'ının, ikinci satır isteğe bağlı adımdaki `ubi10/ubi-minimal` image'ının registry'sidir. Her satır bir `HTTP/…` durum satırı vermelidir; `401` erişimin olduğunu gösterir, sorun değildir.

- [ ] **Projeksiyona yansıtmayacağınız şeyler:** portalların hesap menüsü (e-posta, ad, hesap/kuruluş numarası); abonelik sayfasındaki hesap, sözleşme ve abonelik numaraları; pull secret içeriği; `crc console --credentials` çıktısı ve `kubeadmin` parolası; `oc login --token=...` satırı; GCP proje kimliği ve harici IP; `~/.kube/config`.
- [ ] Ders kaydı alınıyorsa portal turunda (Demo A ve LAB-05-01) yalnızca sekme paylaşımı yapın; emin değilseniz kaydı bu bölümde duraklatın.
- [ ] Tarayıcıda ayrı bir profil açın (yalnızca kişisel Red Hat hesabınız, yer imleri ve otomatik tamamlama önerileri boş). Yazı boyutunu %125–150'ye çıkarın.

---

## 7. Ders sonrası sıfırlama

Her öğrenci kendi hesabı ve kendi ortamıyla çalıştığı için sınıflar arası paylaşımlı sıfırlama yoktur. Ama bu modülde iki tür kalıntı önemlidir: **sır kalıntısı** (indirilmiş pull secret, paylaşılan bilgisayarda açık oturum) ve **ücret kalıntısı** (çalışır bırakılan GCP VM'i).

**Öğrenci tarafı (kapanışta herkese yaptırın):**

ENV-01 (VM'de):

```bash
oc whoami
oc get projects
oc get all -l app=web -n lab05 2>/dev/null || echo "lab05 project not found"
ls -l ~/pull-secret.txt
```

**Açıklama:**

- `oc whoami`: `developer` olmalıdır.
- `oc get projects`: `lab05` ve `lab05b` listede olmamalıdır (silme sürerken `Terminating` görünebilir).
- `oc get all -l app=web -n lab05 ...`: Proje silindiyse hata verir ve `2>/dev/null` hatayı gizleyip mesajı yazar. Proje silinmemişse LAB-05-02 Temizlik bölümünü uygulatın.
- `ls -l ~/pull-secret.txt`: Pull secret dosyasının izni `-rw-------` (600) olmalıdır; içerik gösterilmez. ENV-01 için bu dosya yerinde kalır.

Ardından VM'de `crc stop`, Cloud Shell'de VM'i durdurma (ENV-01 kılavuzu, Faz H.2; beklenen durum `TERMINATED`).

ENV-00 (Console): **Workloads → Deployments**, **Networking → Services** ve **Networking → Routes** sayfalarında `web` ve `web-plain` yok; `root-test` Pod'u yok. Proje silinmez.

Tarayıcı ve dosyalar (herkes):

```bash
grep -n -i -E '@|auths|password|parola|token' ~/m05/portal-map.md ~/m05/decision-note.md || echo "no sensitive data found"
ls ~/Downloads 2>/dev/null | grep -i 'pull' || echo "no pull secret in Downloads"
```

**Açıklama:** LAB-05-01 Adım 6'daki kontrolün iki dosyaya genişletilmiş halidir: tabloda ve karar notunda e-posta, pull secret içeriği, parola veya token kalıntısı arar; indirilenler klasöründe pull secret dosyası olup olmadığına bakar. Tarayıcı başka bir klasöre indiriyorsa yolu değiştirin.

- Ortak veya paylaşılan bir bilgisayar kullanan öğrenci bütün Red Hat sitelerinden çıkış yapar ve tarayıcı geçmişini temizler (LAB-05-01 Temizlik).

> **Uyarı (yıkıcı işlem):** Öğrencilere `oc delete project` komutundan önce `oc whoami` ve `oc project` çalıştırtın. Yanlış projede silme başka bir çalışmayı siler.

**Kalmasında sakınca olmayanlar:** `~/m05/portal-map.md` ve `~/m05/decision-note.md` (M06, ENV-01 ve mini projede kullanılır; sır içermediği kontrol edildi), `~/m05/lab-05-02/` altındaki manifest'ler, ENV-01'deki `~/pull-secret.txt` (600 izinli, git dışında), OpenShift Local instance'ı (durdurulmuş halde), Sandbox projesi.

**Eğitmen tarafı:**

- [ ] `demo-script.md` → "Demodan sonra temizlik" adımlarını uygulayın (`m05-demo` projesi; varsa `kind` tarafındaki `m05-demo` namespace'i).
- [ ] Demo tarayıcı profilinde bütün Red Hat sitelerinden çıkış yapın.
- [ ] İndirilenler klasörünüzde pull secret olmadığını kontrol edin.
- [ ] Demo VM'inde `crc stop`, ardından VM'i durdurun (ENV-01, H.2).
- [ ] Toplanan karar notlarında veya ürün haritalarında e-posta, hesap numarası veya telefon varsa saklamayın; `evidence/LAB-05-03/` altına yalnızca arındırılmış bir örnek konabilir.
- [ ] Sınıfta gözlemlediğiniz yeni hataları, süre sapmalarını, değişen menü adlarını ve "doğrulanmalı" sonuçlarını `field-notes.md`'ye yazın.

---

## 8. Sınıf kullanımı ve hesap kuralları (K-09)

K-09 kararı (bireysel abonelik ve değerlendirme haklarının ücretli sınıf eğitiminde kullanımı) **doğrulanmadı**; koşullar metni eğitim veya sınıf kullanımını ele almıyor. Karar verilene kadar README 5.6.12'deki kurallar geçerlidir:

- Her öğrenci **kendi** Red Hat hesabını, kendi Sandbox'ını ve kendi pull secret'ını kullanır.
- Eğitmen kendi hesabını, aboneliğini, deneme cluster'ını veya pull secret'ını öğrencilerle **paylaşmaz**. Demo B'deki OpenShift Local eğitmenin kendi ortamıdır; öğrencilere bu cluster'da kullanıcı açılmaz.
- Öğrenci kendi ortamını kuramıyorsa (ör. Sandbox telefon doğrulaması başarısız) çözüm, onun **kendi** hesabıyla bir yol bulmaktır (başka bir gün yeniden deneme, ENV-01'i kendi hesabıyla kurma). Geçici olarak projeksiyondan izleyebilir.
- Kurumsal bir eğitimde kurumun kendi aboneliği veya Red Hat ile yapılacak bir anlaşma gerekebilir; bu, eğitim sözleşmesi aşamasında konuşulur.

Doğrulama sonucu geldiğinde bu bölüm, README 5.6.12 ve `field-notes.md` birlikte güncellenir.

---

## 9. Ek: Plan – README – slayt – lab eşlemesi

Modül planı konu başlıklarını 1–12 olarak numaralandırır; README ise şablon gereği konuları 5. bölümün altında toplar ve mimari, desteklenen yapılandırmalar, sorun giderme, mini proje gibi bölümleri ayrıca verir. Slayt taslağı (`slides/outline.md`) henüz yazılmadı; slayt sütunu plandaki S1–S4 bölümlemesidir.

| Plan bölümü | README bölümü | Slayt | Lab / etkinlik |
|---|---|---|---|
| 1 Genel bakış | 1, 2 | S1 | Açılış sorusu |
| 2 Açık kaynak modeli: upstream → ürün | 5.1 | S1 | Haritayı tahtada çizme |
| 3 İşletim sistemleri | 5.2 | S1 | — |
| 4 OpenShift ailesi | 5.3 | S1 | Haritayı tahtada çizme |
| 5 Sanallaştırma tarafı | 5.4 | S1 | — |
| — (planda yok) Ürün haritası, isteğin yolculuğu | 6 | S1 (harita), S3 (isteğin yolculuğu) | — |
| 7 Hesap ve abonelik rehberi | 5.6.1–5.6.12 | S2 | `LAB-05-01` |
| 8 Özet tablo: "Ücretsiz mi?" | 5.7 | S2 | `LAB-05-01` |
| 9 Güvenlik (pull secret) | 5.6.7, 9 Güvenlik | S2 | `LAB-05-01` Adım 3 ve 6; Demo A |
| 10 Maliyet | 9 Maliyet | S2 (S4'te özet) | — |
| 6 Kubernetes ile OpenShift arasındaki farklar | 5.5 | S3 | Demo B, `LAB-05-02` |
| — (planda yok) Desteklenen/desteklenmeyen yapılandırmalar, sürüm uyumu | 7 | S3 (sürüm), S4 (destek) | — |
| 11 Sorun giderme | 11 | S4 | Labların "Sık karşılaşılan hatalar" tabloları |
| 12 Gerçek hayat senaryosu | 12 | S4 | `LAB-05-03` |
| Uygulanmayan: otomasyon, HA, yedekleme, performans | 9 (son alt bölüm), 10 | — | — |
| Mini proje | 13 | S4 | Ödev; `rubric.md` bölüm B |
| Quiz odağı | 14 | S4 | `quiz.md` (hazırlanıyor) |

**Plandan sapmalar (bilinçli):**

- Plan LAB-05-02'yi yalnızca ENV-00 (Console, `oc` yok) için öngörüyordu; README ve lab, kursun prova ortamı olan ENV-01 yolunu (`oc`) ana yol olarak ekledi. Süre 20 dakikadan 25 dakikaya çıktı.
- Plan, upstream çiftlerinde "Fedora CoreOS → RHCOS" diyordu; README, resmî bir ifade bulunamadığı için RHCOS'un karşılığını SCOS olarak verir ve FCOS'u "kardeş sistem" olarak anar (doğrulanmadı maddesi).
- Plan OperatorHub adını kullanıyordu; README 4.22 ve 5.0 belgelerine göre "software catalog" (Ecosystem → Software Catalog) adını kullanır, OperatorHub'ı eski ad olarak anar.
