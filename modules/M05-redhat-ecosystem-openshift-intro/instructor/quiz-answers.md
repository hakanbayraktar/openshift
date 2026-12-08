# M05 — Quiz Cevap Anahtarı

Bu belge `quiz.md` sorularının doğru cevaplarını, çeldiricilerin neden yanlış olduğunu, ilgili ders notu bölümünü ve lab adımını verir. **Öğrencilere dağıtılmaz.**

## Hedef kapsama özeti

| Hedef | Sorular | Adet |
|---|---|---|
| H1 — Ürünleri tanımlama, upstream → ürün, kendi yönettiğiniz → yönetilen | A1, A2, A3, A4, B1, B2, B6, C1, D2, D3, H1, H2, H3 | 13 |
| H2 — Kubernetes ile OpenShift farkları | A5, A6, B3, B6, C2, E1, E2, E3, F1, F2, F3, F4, G1, H3, H4, H5 | 16 |
| H3 — Ücretsiz / abonelik / değerlendirme / topluluk | A7, A8, B2, B5, B7, C3, D1, D4, G3, H1 | 10 |
| H4 — Portallar: nerede ne bulunur | A9, A10, A12, C4, F5, G2, G3 | 7 |
| H5 — Pull secret ve güvenli saklama | A11, A12, B4, B7, C5, F5, G2, H6 | 8 |
| H6 — Ürün ve ortam seçimi, gerekçelendirme | D1, D2, D3, D4, H2 | 5 |

Her hedef en az beş soruyla ölçülür. Toplam 45 soru: A 12, B 7, C 5, D 4, E 3, F 5, G 3, H 6. (Bir soru birden fazla hedefi ölçebilir; tablo bu yüzden 45'ten fazla satır sayar.)

**Puanlama önerisi (toplam 100 puan):** A soru başına 1 (12); B soru başına 2, gerekçe dahil (14); C soru başına 4 (20); D soru başına 5 (20); E soru başına 4 (12); F soru başına 2 (10); G soru başına 4 (12); H puanlanmaz, değerlendirme görüşmesinde kullanılır (0). Toplam: 12 + 14 + 20 + 20 + 12 + 10 + 12 = 100. Geçme notu önerisi: 70. Bölüm B'de yalnızca "Doğru/Yanlış" yazan ve gerekçe vermeyen öğrenciye yarım puan verin. Bölüm D'de her senaryo: ürün/ortam seçimi 1, iki gerekçe 2, risk veya sınır 1, ders notuyla çelişen koşul kullanılmaması 1.

> **Not — Bakım:** Bu modülde ürün koşulları sık değişir. Sınavı vermeden önce ders notunun 5.6–5.7 bölümlerindeki koşulları (süreler, 16 sistem sınırı, 60/90 gün, Sandbox 30 gün, RHV tarihleri) resmî sayfalarla yeniden kontrol edin ve değişen soruyu güncelleyin. Çıktılar (E bölümü) temsilîdir; LAB-05-02 henüz gerçek cluster'da çalıştırılmadığı için (durum `DOCUMENTED`) sınıf öncesinde ENV-01'de bir kez çalıştırıp çıktıları karşılaştırın.

> **Not — "doğrulanmadı" maddeleri:** Ders notunda "doğrulanmadı" diye işaretlenen koşullar (OpenShift değerlendirmesi bitince cluster'ın davranışı, pull secret yenileme adımlarının ayrıntısı, OpenShift Dedicated denemesinin silinme koşulları, Sandbox verisinin silinme zamanı, eğitim/sınıf kullanımının koşullara uygunluğu) bu sınavda **olgu olarak sorulmaz**. H6 cevabında yenileme adımları için yalnızca "Red Hat'in yenileme isteği makalesini izleme" yönü aranır, adım adım prosedür aranmaz.

---

## Bölüm A — Çoktan Seçmeli

**A1. Doğru: b)** RHCOS yalnızca OpenShift node'ları için tasarlanmış, tek amaçlı, değişmez yapıda bir işletim sistemidir; güncellemeler `rpm-ostree` ile bir bütün olarak gelir ve Machine Config Operator tarafından yönetilir.
Çeldiriciler: a) bu RHEL'dir (`dnf`, `subscription-manager`); c) OKD node'ları SCOS kullanır; d) Developer Sandbox bir ortamdır, işletim sistemi değil.
Hedef: H1 · Ders notu 5.2 (RHCOS) · LAB yok (teori).

**A2. Doğru: c)** OKD, 4.16 sürümünden itibaren Fedora CoreOS'tan CentOS Stream CoreOS'a (SCOS) geçmiştir; sürüm adlarındaki `okd-scos` eki bunu gösterir.
Çeldiriciler: a) RHCOS, OpenShift'in node işletim sistemidir; b) RHEL genel amaçlı sunucu OS'idir; d) FCOS eski OKD sürümlerinin ve bazı dokümantasyon menülerinin adıdır, güncel sürümlerin node OS'i değildir.
Hedef: H1 · Ders notu 5.2 (Fedora CoreOS ve SCOS) ve 5.3 (OKD).

**A3. Doğru: d)** OpenShift Virtualization upstream KubeVirt'e dayanır, ayrı ürün değildir; kendi yönettiğiniz OpenShift aboneliklerine, OpenShift Virtualization Engine'e ve ROSA'ya dahildir ve OpenShift üzerine Operator olarak kurulur.
Çeldiriciler: a) ayrı bir ek paket değildir; b) RHV oVirt'e dayanan, ömrünü tamamlamış ayrı bir üründür; c) OKD'ye özgü değildir, OpenShift'in parçasıdır.
Hedef: H1 · Ders notu 5.4 (OpenShift Virtualization), 5.3 paket tablosu.

**A4. Doğru: b)** ROSA, AWS ve Red Hat'in birlikte sunduğu yönetilen hizmettir; cluster yönetimi Red Hat SRE ekibindedir; faturada ROSA hizmet ücreti ve AWS altyapı ücretleri bulunur.
Çeldiriciler: a) bu "kendi yönettiğiniz" modeldir; c) ROSA, OpenShift'in yönetilen biçimidir, aynı `oc` ve API'lerle gelir; d) OKD ayrı bir topluluk dağıtımıdır, ROSA ücretli hizmettir.
Hedef: H1 · Ders notu 5.3 (yönetilen hizmetler tablosu), 5.7.

**A5. Doğru: d)** `Route`, `route.openshift.io` API grubundadır; Kubernetes çekirdeğinde yoktur. `kind` cluster'ında `no matches for kind "Route"` hatası verir.
Çeldiriciler: a), b), c) M04'teki çekirdek Kubernetes nesneleridir ve OpenShift'te aynen çalışır.
Hedef: H2 · Ders notu 5.5 · LAB-05-02 adım A5/B5, A6/B6.

**A6. Doğru: b)** Manifest aynıdır; fark container kullanıcısıdır. `agnhost` image'ında `USER` satırı olmadığı için `kind`'da root (UID 0) çalışır; OpenShift'te SCC, projenin UID aralığından rastgele, root olmayan bir UID verir (ör. `1000680000`).
Çeldiriciler: a) Deployment ve Service dosyaları değişmeden çalışır (`apps/v1`, `v1`); c) Pod'lar `Running` olur; d) Service iki ortamda da çalışır.
Hedef: H2 · Ders notu 5.5 ("Kubernetes manifest'leri OpenShift'te çalışır") · LAB-05-02 adım B3–B4.

**A7. Doğru: c)** ROSA hizmet ücreti ve AWS altyapı ücreti bulut faturasına yansır (ders notu 5.7: "Ücretli hizmet").
Çeldiriciler: a) Sandbox ücretsizdir (30 gün, kredi kartı yok); b) UBI image'ları kimlik doğrulamasız ve ücretsiz çekilir; d) `oc` ücretsiz indirilir (`mirror.openshift.com` girişsiz erişilebilir).
Hedef: H3 · Ders notu 5.7 "Ücretsiz mi?" tablosu.

**A8. Doğru: c)** Bireyler içindir, "kuruluşlar veya ekipler için değildir"; en fazla 16 sistem; 1 yıllık, yenilenebilir; kendi kendine destek (destek vakası açılamaz).
Çeldiriciler: a) hak bireyseldir ve bir kurum adına kullanılamaz; ekipler için ayrı Developer Subscription for Teams vardır; b) 90 gün, denemelerde yeniden deneme için beklenen süredir; bu abonelik 1 yıldır ve yenilenir; d) destek vakası açma hakkı yoktur.
Hedef: H3 · Ders notu 5.6.2.

**A9. Doğru: a)** Ecosystem Catalog (`catalog.redhat.com`): sertifikalı yazılımlar, container image'ları (sağlık notu, etiketler, çekme komutu).
Çeldiriciler: b) console.redhat.com hesap, indirme ve pull secret işleri içindir; c) docs.redhat.com ürün belgeleridir; d) developers.redhat.com Developer programı, ISO ve Sandbox içindir.
Hedef: H4 · Ders notu 5.6.5 (ipucu kutusu) · LAB-05-01 (UBI image sayfası).

**A10. Doğru: c)** OpenShift Local indirmesi (`console.redhat.com/openshift/create/local`) ve pull secret sayfası (`console.redhat.com/openshift/install/pull-secret`) Hybrid Cloud Console'dadır.
Çeldiriciler: a) Customer Portal bilgi bankası, yaşam döngüsü, destek vakası ve registry service account içindir; b) Catalog image ve sertifikasyon içindir; d) docs yalnızca belge sunar.
Hedef: H4 · Ders notu 5.6.5, 5.6.7 · LAB-05-01.

**A11. Doğru: d)** Pull secret hesaba özel kimlik bilgileri içeren bir JSON dosyasıdır; `auths` altında dört adres (`cloud.openshift.com`, `quay.io`, `registry.connect.redhat.com`, `registry.redhat.io`) bulunur. Bir paroladır.
Çeldiriciler: a) repoya, sohbete, e-postaya, ekran görüntüsüne girmez; b) TLS sertifikası değildir; c) `oc login` token'ı farklı bir sırdır (o da paylaşılmaz).
Hedef: H5 · Ders notu 5.6.7.

**A12. Doğru: b)** `registry.redhat.io` Red Hat girişi veya registry service account ister; kimlik doğrulamasız `unauthorized` verir.
Çeldiriciler: a) kimlik doğrulamasız erişim `registry.access.redhat.com` içindir (UBI image'ları); c) ve d) ürünle ilgisi yoktur, registry'nin kuralıdır.
Hedef: H4, H5 · Ders notu 5.6.6 · bölüm 11 tablosu (`unauthorized`).

---

## Bölüm B — Doğru / Yanlış

**B1. Yanlış.** OKD ayrı bir topluluk dağıtımıdır: kendi sürüm takvimi, kendi node OS'i (SCOS) ve topluluk desteği vardır. OpenShift'in denemesi ise 60 günlük, kendi kendine destekli bir değerlendirme aboneliğidir.
Hedef: H1 · Ders notu 5.1 (Uyarı — En sık yanılgı), 5.3 OKD.

**B2. Yanlış.** RHV 4.4'ün tam desteği 2022-08-31'de, bakım desteği 2024-08-31'de bitti; uzatılmış ömür evresi ve ömür sonu 2026-08-31'dir. 2026-12-07'de ömrünü tamamlamıştır.
Hedef: H1, H3 · Ders notu 5.4 (RHV), 5.7 son satırlar.

**B3. Yanlış.** OpenShift'in API'si Kubernetes API'sini kapsar; `Deployment`, `Service` dosyaları değişmeden `oc apply -f` ile çalışır. Değişen, container'ın hangi kullanıcıyla çalıştığıdır.
Hedef: H2 · Ders notu 5.5 (Not) · LAB-05-02 adım B3.

**B4. Yanlış.** Pull secret bir paroladır; sohbet kanalında paylaşılmaz. Yardım için hata mesajı paylaşılır, dosya asla paylaşılmaz; eğitmen de pull secret istemez.
Hedef: H5 · Ders notu 5.6.7 (kural 1 ve 4), bölüm 9 Güvenlik.

**B5. Yanlış.** Hak "kişisel sıfatla, bireysel kullanım içindir"; devredilemez ve bir kurum adına kullanılamaz. Koşulların dışına çıkan kullanım ilgili abonelik ücretinin ödenmesini gerektirir. Ekipler için Developer Subscription for Teams (uygun Red Hat müşterisi kurumlara, ek ücret olmadan) vardır. "Küçük üretim" ifadesi şirket üretimi anlamına gelmez.
Hedef: H3 · Ders notu 5.6.2 (Uyarı), 7. bölüm tablosunun son satırı.

**B6. Yanlış.** RHCOS node'una elle paket kurmak, dosya değiştirmek desteklenen yol değildir; değişiklikler bir sonraki güncellemede kaybolabilir veya Machine Config Operator ile çakışabilir. Yapılandırma `MachineConfig` nesneleriyle yapılır (M09, M19).
Hedef: H1, H2 · Ders notu 5.2 (Uyarı — RHCOS'a RHEL gibi davranmayın), 7. bölüm.

**B7. Doğru.** OKD SSS'i, Red Hat'in yalnızca OpenShift için sunduğu içeriğe (ör. Red Hat Operator'larına) OKD cluster'ında Red Hat pull secret'ı ile erişmenin Red Hat Hizmet Koşullarının ihlali olduğunu yazar.
Hedef: H3, H5 · Ders notu 5.3 (OKD), 5.6.7 (Uyarı), 7. bölüm.

---

## Bölüm C — Kısa Cevap

**C1.** Beklenen: Kaynak kod açıktır; Red Hat topluluk projesinden (upstream) bir sürümü alır, test eder, güvenlik düzeltmelerini uzun yıllar uygular, ortaklarla sertifikalar ve destek hattı sunar. Ürün (downstream) abonelikle kullanılır. Abonelik dört şey verir: **destek**, **yaşam döngüsü** (yayımlanmış destek takvimi, ör. EUS), **sertifikasyon**, **güncellenmiş içerik** (imzalı paketler/image'lar, kimlik doğrulamalı registry'ler). Upstream → ürün çiftleri (üç tanesi yeterli): Fedora → CentOS Stream → RHEL; Kubernetes + OKD → OpenShift Container Platform; KubeVirt → OpenShift Virtualization.
Puan (4): açıklama 1, dört madde 2 (her iki doğru madde 1), üç çift 1.
Hedef: H1 · Ders notu 5.1.

**C2.** Beklenen bileşenler (en az dört): Web Console, `oc` CLI, `Project` ve `Route`, `BuildConfig`/Source-to-Image/`ImageStream` ve yerleşik registry, OLM + software catalog, yerleşik OAuth sunucusu, platform izleme yığını, Operator'larla yönetilen kurulum/güncelleme ve RHCOS node'ları. Güvenlik: SCC (`restricted-v2`) + Pod Security Admission; container projeye ayrılmış aralıktan rastgele, root olmayan UID ile çalışır; root isteyen Pod reddedilir.
Puan (4): dört bileşen 2, kullanıcı/UID 1, reddetme 1.
Hedef: H2 · Ders notu 5.5 (karşılaştırma tablosu) · LAB-05-02.

**C3.** Beklenen: OKD → Topluluk · OpenShift Container Platform denemesi → Değerlendirme (60 gün, kendi kendine destek) · Developer Sandbox → Ücretsiz (süreli, 30 gün) · ARO → Ücretli hizmet (Azure faturası) · OpenShift Container Platform (üretim) → Abonelik · AlmaLinux → Topluluk · UBI image'ları (`registry.access.redhat.com`) → Ücretsiz (kimlik doğrulamasız) · Windows Server 2025 değerlendirme (Microsoft) → Değerlendirme (180 gün).
Puan (4): her iki doğru madde 1. Not: Sandbox için "Değerlendirme" yazan öğrenciye de kabul edin; ders notunun deneme tablosunda Sandbox 30 günlük deneme olarak listelenir, ücret açısından 5.7'de "Ücretsiz (süreli)" yazar.
Hedef: H3 · Ders notu 5.7.

**C4.** Beklenen: (1) pull secret → `console.redhat.com` · (2) bilgi bankası makalesi → `access.redhat.com` · (3) image sertifikasyonu → `catalog.redhat.com` · (4) OpenShift 4.22 belgeleri → `docs.redhat.com` · (5) Developer Sandbox → `developers.redhat.com` · (6) ürün yaşam döngüsü sayfası → `access.redhat.com` · (7) kurulum programı indirme sayfası → `console.redhat.com` (OpenShift → Cluster Type) · (8) registry service account → `access.redhat.com` (`terms-based-registry`).
Puan (4): her iki doğru cevap 1.
Hedef: H4 · Ders notu 5.6.5, 5.6.6, 5.6.8 · LAB-05-01.

**C5.** Beklenen kurallar (dördü): (1) paroladır; repoya, sohbet kanalına, e-postaya, ekran görüntüsüne, `evidence/` dosyalarına, paylaşılan belgelere girmez; (2) ev dizininde `600` izniyle ve git çalışma ağacının dışında saklanır; (3) `cat` ile ekrana basılmaz, ekran paylaşımında açılmaz; (4) yardım isterken hata mesajı paylaşılır, dosya asla paylaşılmaz (eğitmen de istemez). Git çalışma ağacının dışında tutulur, çünkü yanlışlıkla `git add` ile commit'lenme riski vardır; `.gitignore` (`pull-secret*`) yalnızca ikinci savunmadır.
Puan (4): dört kural 3, izin ve ağaç dışı gerekçesi 1.
Hedef: H5 · Ders notu 5.6.7 (Güvenli saklama kuralları), 9. bölüm Güvenlik.

---

## Bölüm D — Senaryo: Ürün ve Ortam Seçimi

Tek doğru cevap yoktur. Aşağıdakiler beklenen çekirdek gerekçelerdir.

**D1.** Önerilen: **OpenShift Local (ENV-01)**, çünkü (1) cluster-admin (`kubeadmin`) verir ve yönetici tarafını inceleme isteğini karşılar; Sandbox'ta cluster-admin yoktur; (2) donanım uygun: 4 çekirdek ve 16 GB, `openshift` preset'inin 4 çekirdek / 10,5 GB isteğini karşılar; (3) ücretsiz indirme (Developer üyeliği + pull secret), kredi kartı gerekmez, 30 günlük süre sınırı yoktur. Riskler: tek node, üretim için değil ("yalnızca yerel geliştirme, deneme ve test"), yükseltme yok (yeni sürüm = sil ve yeniden kur), makinenin RAM'inin büyük kısmını kullanır. Yedek: Developer Sandbox (uygulama tarafı için). Yanlış sayılanlar: ROSA/ARO (ücretli, sıfır bütçe), OKD'yi "OpenShift" diye sunmak.
Hedef: H6, H3 · Ders notu 5.3 (öğrenme ortamları tablosu), 5.7 · LAB-05-03 senaryo 1 ile aynı mantık.

**D2.** Önerilen: kendi veri merkezinde **OpenShift Container Platform aboneliği** ve içinde **OpenShift Virtualization** (VM'ler ve container'lar aynı platformda). Gerekçeler: OpenShift Virtualization ayrı ürün değil, OpenShift aboneliğine dahildir; üretim için Red Hat desteği ve yaşam döngüsü gerekir (OKD veya denemeler yetmez); veri şirket dışına çıkmaz (kendi yönettiğiniz model). Yalnızca VM olsaydı: **OpenShift Virtualization Engine (OVE)** paketi (abone olunan host'larda sınırsız VM, ama container olarak uygulama çalıştırma hakkı yok); bu kurum yeni uygulamaları da container olarak çalıştıracağı için OCP daha uygundur. Önce denemek için OCP veya OVE'nin 60 günlük, kendi kendine destekli denemesi vardır; deneme bitişindeki davranış doğrulanmadığı için süre dolmadan gerçek aboneliğe geçiş planlanmalıdır. Riskler: gerçek donanım sanallaştırması gerekir (iç içe sanallaştırma üzerinde desteklenmez); taşıma ayrı bir iştir (M26).
Hedef: H6, H1 · Ders notu 5.3, 5.4, 5.6.4, 12. bölüm · LAB-05-03 senaryo 2.

**D3.** Önerilen: **ROSA**. Gerekçeler: AWS ve Red Hat cluster'ı birlikte işletir (yönetim Red Hat SRE ekibinde); platform ekibi olmayan girişim güncelleme, yedekleme, izleme yükünü azaltır; aynı `oc`, Web Console ve API'ler. Faturada ROSA hizmet ücreti ve AWS altyapı ücretleri görünür. Kurs kuralı: varsayılan bulut bütçesi sıfırdır; ROSA kursta yalnızca anlatılır, açmak ücretli kaynak oluşturmaktır ve önce açık onay gerekir. Girişim için öğrenme aşamasında Sandbox/OpenShift Local önerilebilir. Risk: bulut ücreti ve sağlayıcıya bağımlılık. Dikkat: "OKD'yi AWS'de kendimiz kuralım" cevabı destek ve işletim yükü gerekçesiyle zayıftır.
Hedef: H6, H1 · Ders notu 5.3 (yönetilen hizmetler), 9. bölüm Maliyet, 12. bölüm · LAB-05-03 senaryo 3.

**D4.** Önerilen: **OKD** (Kubernetes'in topluluk dağıtımı, "OpenShift'e güç veren"; güncel sürüm 5.0). Gerekçeler: abonelik yok, topluluk tarafından desteklenir; OpenShift ile aynı kod tabanına dayanır. Alamayacakları: Red Hat destek hattı; node'larda RHCOS değil SCOS çalışır; sürüm takvimi topluluğa bağlıdır. Koşullara aykırı kullanım: Red Hat'in yalnızca OpenShift için sunduğu içeriği (ör. Red Hat Operator'ları) OKD cluster'ında Red Hat pull secret'ı ile çekmek. Alternatif olarak öğrenme için Developer Sandbox/OpenShift Local.
Hedef: H6, H3 · Ders notu 5.3 (OKD), 5.6.10, 5.7.

---

## Bölüm E — Çıktı Okuma

**E1.** a) Sırasıyla: `echo "$POD"` (Pod adı), `oc exec "$POD" -- id`, `runAsUser` sorgusu, `openshift.io/scc` sorgusu, `openshift.io/sa.scc.uid-range` sorgusu.
b) UID `1000680000`. Manifest'e siz yazmadınız; OpenShift, Pod oluşturulurken SCC'ye (`restricted-v2`) göre ekledi. Değer, projenin UID aralığının ilk değeridir.
c) `1000680000/10000` → 1000680000 ile 1000689999 arası.
d) Kullanıcı root **grubunun** üyesidir; root kullanıcısı değildir (UID 0 değil). M03'teki "yazılacak dizinleri root grubuna açın" (`chgrp -R 0 ... && chmod -R g=u ...`) kuralı bu yüzden işe yarar.
e) `kind`'da `agnhost` root çalışır: `uid=0(root) gid=0(root) groups=0(root),...`.
Hedef: H2 · Ders notu 5.5 · LAB-05-02 adım A4/B4. Puan: a 1, b 1, c 0,5, d 1, e 0,5.

**E2.** a) Pod oluşmadı: SCC denetimi Pod kaydedilmeden önce yapılır; `NotFound` (`pods "root-test" not found`) Pod'un hiç var olmadığını gösterir.
b) `anyuid`: bu kullanıcıya/servis hesabına açık değil (`not usable by user or serviceaccount`); `restricted-v2`: `runAsUser: 0` projenin aralığı dışında (`[1000680000, 1000689999]`); `restricted-v3`: Pod'da `hostUsers: false` yok.
c) `restricted-v3` Pod'un kullanıcı namespace'inde (`hostUsers: false`) çalışmasını zorunlu kılar; sıradan Pod'lar bu alanı yazmadığı için bu SCC'nin doğrulamasından geçemez ve `restricted-v2` uygulanır (`restricted-v3` 4.20'den beri yeni kurulumlarda bütün kimliği doğrulanmış kullanıcılara açıktır).
d) Doğru çözüm SCC'yi gevşetmek değil, image'ı root gerektirmeyecek şekilde hazırlamaktır (M03). `anyuid` verme bir yöneticinin güvenlik kararıdır ve gerekçe ister (M10, M33); varsayılan çözüm olamaz.
Hedef: H2 · Ders notu 5.5 (`restricted-v3` notu), 9. bölüm Güvenlik · LAB-05-02 adım A7/B7. Puan: a 1, b 1,5, c 0,75, d 0,75.

**E3.** a) `lab05b` için 1000690000/10000 → 1000690000 ile 1000699999 arası (bu değerler temsilîdir).
b) `lab05b`'deki Pod'lar kendi projelerinin aralığından bir UID alır (aralığın ilk değeri, ör. `1000690000`); `lab05`'teki UID ile aynı olmaz, çünkü her projenin aralığı farklıdır.
c) JSONPath'te nokta alan ayırıcıdır; anahtar adındaki noktalar (`openshift.io`, `sa.scc.uid-range`) alan ayırıcı sanılmasın diye `\.` ile kaçırılır.
Hedef: H2 · Ders notu 5.5 · LAB-05-02 adım B4 yorum ve Challenge 2. Puan: a 1, b 2, c 1.

---

## Bölüm F — Komut Yazma

Her komut yarım puan sayılır (F1–F4 için 4 komut = 2 puan; F5 için üç unsur).

**F1.**

```bash
eval $(crc oc-env)
oc login -u developer https://api.crc.testing:6443
oc whoami
oc version
```

Notlar: Parola sorulunca yazılır, komut satırına `-p` ile yazılmaz (geçmişe kaydolur). `kubeadmin` bağlamı kullanılmaz. Çeldirici: `crc status` ön kontrolün parçasıdır, ama sorunun istediği değildir.
Hedef: H2 · LAB-05-02 ENV-01 ön kontrolü.

**F2.**

```bash
oc new-project lab05
oc apply -f web-deploy.yaml -f web-svc.yaml
oc rollout status deployment/web --timeout=180s
oc get pods -l app=web -o wide
```

Not: `kubectl apply` ile aynı komuttur; `kubectl create namespace` yerine `oc new-project` kullanılır.
Hedef: H2 · LAB-05-02 adım B1, B3.

**F3.**

```bash
oc exec "$POD" -- id
oc get pod "$POD" -o jsonpath='{.spec.containers[0].securityContext.runAsUser}{"\n"}'
oc get project lab05 -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
```

Not: SCC adını gösteren ek sorgu `{.metadata.annotations.openshift\.io/scc}` ile yapılır (sorulmadı, ama kabul edilir). `{"\n"}` yazılmadıysa puan kırılmaz.
Hedef: H2, H5 · LAB-05-02 adım B4.

**F4.**

```bash
HOST=$(oc get route web -o jsonpath='{.spec.host}')
oc api-resources --api-group=route.openshift.io
oc get projects
oc delete -f web-route.yaml -f web-svc.yaml -f web-deploy.yaml
```

Not: Temizlikten önce `oc whoami` ve `oc project` ile doğru kullanıcı ve projede olunduğu doğrulanır (yıkıcı işlem uyarısı).
Hedef: H2 · LAB-05-02 adım B5, B6, Temizlik.

**F5.** (a)

```bash
uname -m
```

(b)

```bash
grep -n -i -E '@|auths|password|parola|token' ~/m05/portal-map.md || echo "tabloda hassas veri bulunmadi"
```

Gerekçe: Portal haritası paylaşılacak veya repoya girecek bir belgedir; e-posta, hesap numarası, pull secret içeriği veya token'ın yanlışlıkla yazılmadığı doğrulanır ("sır içermeyen harita" mini proje ölçütüdür).
Hedef: H4, H5 · Ders notu 5.6.8 (Not — Mimari seçimi), 5.6.7 · LAB-05-01 (mimari ve sır kontrolü adımları). Puan: a 0,5, b 1, gerekçe 0,5.

---

## Bölüm G — Sorun Giderme Senaryosu

**G1.** a) Pod `runAsUser: 0` istiyor; kullanıcının erişebildiği SCC'ler (`restricted-v2`) UID'yi projenin aralığıyla sınırlar, hiçbir SCC isteği karşılamaz. OpenShift, root çalışan container'dan kaynaklanan riskleri (ayrıcalık yükseltme, node'a yayılma) varsayılan olarak engeller; bu bir engel değil, bir korumadır.
b) `anyuid` bir güvenlik kararıdır; kullanıcıya/servis hesabına verilmesi cluster-admin yetkisi ister, gerekçe belgelenir ve rastgele verilmez. Sorunu çözmenin varsayılan yolu değildir (M10, M33).
c) Image'ı root gerektirmeyecek şekilde hazırlamak (rastgele UID ile çalışacak izinler, yazılacak dizinlerin root grubuna açılması; M03).
Hedef: H2, H5 · Ders notu 5.5, 9. bölüm Güvenlik · LAB-05-02 adım A7/B7. Puan: a 1,5, b 1,5, c 1.

**G2.** a) `registry.access.redhat.com` kimlik doğrulaması gerektirmez (kursta kullanılan UBI image'ları); `registry.redhat.io` Red Hat girişi veya registry service account ister.
b) Evet: kimlik doğrulamasız iş için `registry.access.redhat.com` üzerindeki UBI image'larını kullanır.
c) Registry service account; <https://access.redhat.com/terms-based-registry/> adresinden oluşturulur (kişisel parola yerine; siz silene kadar geçerlidir). Kişisel kullanımda `podman login registry.redhat.io`.
Hedef: H4, H5 · Ders notu 5.6.6 · bölüm 11 tablosu.
Puan: a 1, b 1, c 2.

**G3.** a) Hesap, şirketin Red Hat kurumsal organizasyonuna bağlı olabilir; bu durumda şirket abonelikleri görünür, bireysel Developer aboneliği alınamayabilir veya kurum yöneticisinin kurallarına tabi olunur.
b) Hesap menüsündeki kuruluş bilgisi ve abonelik listesi. Ekran paylaşırken bu alanlar görünür bırakılmaz.
c) Kurs için kişisel e-posta ile ayrı bir hesap açmak; kurumsal hesapta yapılan işlemler şirketin aboneliklerini etkileyebilir.
Hedef: H3, H4 · Ders notu 5.6.1 (İpucu), 9. bölüm, 11. bölüm tablosu.
Puan: a 1,5, b 1, c 1,5.

---

## Bölüm H — Mülakat Tarzı Sorular

Puanlanmaz; sözlü değerlendirmede aşağıdaki "iyi cevap" noktalarıyla karşılaştırılır. "Doğrulanmadı" olan konularda aday emin olmadığını söylüyorsa bu olumlu sayılır.

**H1. OKD ve OpenShift.** İyi cevap: Aynı kod tabanına dayanırlar; OKD "OpenShift'e güç veren Kubernetes topluluk dağıtımı"dır. Fark: OKD'de Red Hat destek aboneliği yoktur (topluluk desteği: Slack, e-posta grubu, GitHub); node'larda SCOS çalışır, RHCOS değil; sürüm takvimi topluluğa bağlıdır, EUS gibi yayımlanmış yaşam döngüsü ve sertifikasyon yoktur; Red Hat'e özgü içeriği OKD'de Red Hat pull secret'ı ile çekmek koşullara aykırıdır. Para verilen şey yazılım değil abonelik: destek, yaşam döngüsü (ör. 4.22 EUS), sertifikalı ekosistem, güncellenmiş içerik. Karar etkenleri: üretimde destek ihtiyacı, sertifikalı yazılım, ekibin kendi başına çözüm kapasitesi, denetim/uyumluluk. "OKD, OpenShift'in deneme sürümüdür" cevabı yanlıştır; OpenShift denemesi 60 günlük değerlendirme aboneliğidir.
Hedef: H1, H3 · Ders notu 5.1, 5.3, 12. bölüm (soru 1).

**H2. ROSA/ARO ve kendi yönettiğiniz OpenShift.** İyi cevap: Kendi yönettiğiniz OpenShift'te kurulum, güncelleme, yedekleme, izleme ve 7/24 işletim sizin ekibinizdedir; veri ve donanım kontrolü sizdedir. ROSA (AWS) ve ARO (Azure) yönetilen hizmetlerdir: cluster'ı Red Hat ve bulut sağlayıcısı işletir (ROSA'da Red Hat SRE), siz uygulamalarınızı çalıştırırsınız; faturada hizmet ücreti ve altyapı ücreti (ARO'da Azure faturası) vardır. Aynı `oc`, Web Console, API'ler. Karar etkenleri: verinin nerede durması gerektiği, ekip büyüklüğü, mevcut bulut taahhütleri, ağ gecikmesi ve bağlantı gereksinimleri. Tek doğru yok; "hangisi en iyi" değil, "bu kurum için cevap" sorusu.
Hedef: H1, H6 · Ders notu 5.3, 12. bölüm (soru 2).

**H3. RHCOS ve elle yama.** İyi cevap: RHCOS değişmez bir işletim sistemidir; paket paket değil, `rpm-ostree` ile yeni işletim sistemi görüntüsü bir bütün olarak indirilir, diske yazılır ve node bir sonraki açılışta yeni sürümle başlar. Bu işi Machine Config Operator yönetir ve OS güncellemesi cluster güncellemesinin parçasıdır. `/etc`, `/boot`, `/var` yazılabilir olsa da yalnızca MCO tarafından değiştirilmek üzere tasarlanmıştır; elle yapılan değişiklik güncellemede kaybolabilir veya MCO ile çakışır. İlk yapılandırma Ignition ile, sonraki yapılandırma `MachineConfig` nesneleriyle yapılır (M09, M19). RHCOS, OpenShift'te bütün node türleri için desteklenen tek işletim sistemidir.
Hedef: H1, H2 · Ders notu 5.2, 7. bölüm.

**H4. Route ve Ingress.** İyi cevap: `Ingress` Kubernetes'in HTTP/HTTPS yönlendirme nesnesidir ve ayrı kurulan bir Ingress denetleyicisi ister. `Route` OpenShift'in kendi API grubundaki (`route.openshift.io/v1`) karşılığıdır ve HAProxy tabanlı yerleşik Ingress Controller (Ingress Operator yönetir) ile hazır gelir. OpenShift `Ingress` nesnelerini de destekler ve onlardan `Route` üretir. LAB-05-02'de `Route` `spec.host` yazılmadan oluşturuldu (OpenShift adresi üretir), `tls.termination: edge` ile TLS router'da sonlandı. `Route` `kind` cluster'ında `no matches for kind "Route"` hatası verir. Aday ayrıca cookie ile oturum yapışkanlığı ve varsayılan `random` algoritmasından söz ederse artı. (Ayrıntı M07, M14.)
Hedef: H2 · Ders notu 5.5 tablo (Dışa açma), 6. bölüm · LAB-05-02 adım A5/B5.

**H5. Root olmayan container ve SCC.** İyi cevap: OpenShift güvenliği varsayılan olarak sıkıdır: SCC (`restricted-v2`) + Pod Security Admission. Container projeye ayrılmış UID aralığından (`openshift.io/sa.scc.uid-range`) rastgele, root olmayan bir UID ile, root grubuyla (`gid=0`) çalışır; root isteyen Pod reddedilir (`unable to validate against any security context constraint`). Pod'a uygulanan SCC `openshift.io/scc` açıklamasında görünür. `restricted-v3` 4.20'den beri yeni kurulumlarda bütün kimliği doğrulanmış kullanıcılara açıktır ama `hostUsers: false` (kullanıcı namespace'i) zorunlu kılar; bu alanı yazmayan sıradan Pod'lar ona uymaz, bu yüzden `restricted-v2` uygulanır. Doğru çözüm SCC gevşetmek değil image'ı root gerektirmeyecek şekilde hazırlamaktır (M03); `anyuid` bir güvenlik kararıdır.
Hedef: H2, H5 · Ders notu 5.5 (`restricted-v3` notu), LAB-05-02 adım B4, B7.

**H6. Pull secret sızdı.** İyi cevap: Pull secret bir paroladır; sızdığı anda yeni bir pull secret istenir. Red Hat'in "How to request pull-secret rotation" bilgi bankası makalesi (access.redhat.com/solutions/6992996) izlenir; makalenin çözüm adımları giriş gerektirdiği için ders notunda doğrulanmadı, aday ayrıntıyı uydurmaz. Ayrıca repodan kaldırmakla yetinilmez: dosya git geçmişinde ve kopyalarda da durur; geçmiş temizliği ve sızıntının kapsamı değerlendirilir, eski sır geçersiz sayılır. Yeni pull secret alındıktan sonra: kendi kurduğunuz OpenShift cluster'larında cluster genelindeki pull secret `openshift-config` namespace'indeki `pull-secret` Secret'ıdır ve yalnızca cluster-admin değiştirir (M19); OpenShift Local'da yeni dosya `crc config set pull-secret-file` ile gösterilir (mevcut instance'ın yeni dosyayı yeniden başlatmada kullanıp kullanmadığı doğrulanmalıdır). Önleme: `600` izin, git ağacı dışında saklama, `.gitignore` (`pull-secret*`), repo taraması.Hedef: H5 · Ders notu 5.6.7, 9. bölüm Güvenlik, 12. bölüm / bölüm 14 mülakat listesi.
