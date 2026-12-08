# M05 — Değerlendirme

Bu belge, M05 Red Hat Ekosistemi ve OpenShift'e Giriş modülünün öğrenme hedeflerini (H1–H6) ölçen soruları içerir. Cevaplar ve açıklamalar eğitmen dosyasındadır: `instructor/quiz-answers.md`.

**Süre:** ~60 dakika (A–D: ~30 dk; E–G: ~25 dk; H sözlü: ~5 dk) · **Soru sayısı:** 45
**Not:** Soru metninin başındaki "(H3)" gibi etiket, sorunun hangi öğrenme hedefini ölçtüğünü gösterir. Hedefler ders notunun 2. bölümündedir. Çıktılar temsilîdir (Örnek çıktı); sürümlere ve ortama göre ayrıntıları değişebilir. Ürün koşulları ders notunda 2026-12-07 tarihinde doğrulanan haliyle sorulur; sınavı çözerken ders notunu kaynak alın, güncel koşullar için resmî sayfalara bakın. Bu sınavda hiçbir gerçek parola, token veya pull secret kullanılmaz ve istenmez.

## İçindekiler

- Bölüm A — Çoktan Seçmeli (12 soru)
- Bölüm B — Doğru / Yanlış, Gerekçesiyle (7 soru)
- Bölüm C — Kısa Cevap (5 soru)
- Bölüm D — Senaryo: Ürün ve Ortam Seçimi (4 soru)
- Bölüm E — Çıktı Okuma (3 soru)
- Bölüm F — Komut Yazma (5 soru)
- Bölüm G — Sorun Giderme Senaryosu (3 soru)
- Bölüm H — Mülakat Tarzı Sorular (6 soru)

---

## Bölüm A — Çoktan Seçmeli

**A1.** (H1) Red Hat Enterprise Linux CoreOS (RHCOS) için hangi ifade doğrudur?

- a) Sunucularda `dnf` ile paket kurulan genel amaçlı işletim sistemidir.
- b) OpenShift node'ları için tasarlanmış, tek amaçlı, değişmez (immutable) yapıda ve güncellemeleri cluster tarafından bir bütün olarak yapılan işletim sistemidir.
- c) OKD node'larının işletim sistemidir.
- d) Developer Sandbox'ın tarayıcı arayüzüdür.

**A2.** (H1) Güncel OKD sürümlerinin node işletim sistemi hangisidir?

- a) RHCOS
- b) RHEL 10.3
- c) CentOS Stream CoreOS (SCOS)
- d) Fedora CoreOS (FCOS)

**A3.** (H1) OpenShift Virtualization hakkında hangi ifade doğrudur?

- a) Ayrı satın alınan, OpenShift'ten bağımsız bir üründür.
- b) Red Hat Virtualization (RHV) ürününün yeni adıdır.
- c) Yalnızca OKD üzerinde çalışır.
- d) Upstream KubeVirt projesine dayanır; ayrı bir ürün değildir, kendi yönettiğiniz OpenShift aboneliklerine, OpenShift Virtualization Engine'e ve ROSA'ya dahildir ve Operator olarak kurulur.

**A4.** (H1) Red Hat OpenShift Service on AWS (ROSA) için hangisi doğrudur?

- a) AWS'de sizin kurup işlettiğiniz, kendi yönettiğiniz OpenShift'tir.
- b) AWS ve Red Hat'in birlikte sunduğu yönetilen bir hizmettir; cluster yönetimini Red Hat SRE ekibi yapar, faturada ROSA hizmet ücreti ile AWS altyapı ücretleri bulunur.
- c) AWS'nin OpenShift ile ilgisi olmayan kendi Kubernetes hizmetidir.
- d) OKD'nin ücretsiz AWS sürümüdür.

**A5.** (H2) Aşağıdakilerden hangisi upstream Kubernetes çekirdeğinde bulunmayan, OpenShift'e özgü bir kaynak türüdür?

- a) `Deployment`
- b) `Service`
- c) `ConfigMap`
- d) `Route` (`route.openshift.io/v1`)

**A6.** (H2) M04'teki `agnhost` Deployment dosyasını hiç değiştirmeden hem `kind` cluster'ına hem OpenShift'e uyguluyorsunuz. En belirgin fark nedir?

- a) OpenShift'te `apiVersion` değerini değiştirmeniz gerekir.
- b) `kind`'da container root (UID 0) olarak, OpenShift'te projeye ayrılmış aralıktan rastgele, root olmayan bir UID ile çalışır.
- c) OpenShift'te Pod'lar sürekli `Pending` kalır.
- d) `kind`'da Service çalışmaz, OpenShift'te çalışır.

**A7.** (H3) Aşağıdakilerden hangisi bedelsiz **değildir**; bulut faturasına yansır?

- a) Developer Sandbox (30 günlük)
- b) `registry.access.redhat.com` üzerindeki UBI image'larını çekmek
- c) Bir ROSA cluster'ı çalıştırmak
- d) `oc` istemcisini indirmek

**A8.** (H3) Developer Subscription for Individuals (RHEL) için hangisi doğrudur?

- a) Şirketinizin üretim sunucuları için kullanabileceğiniz bir ekip aboneliğidir.
- b) 90 günlük, yenilenemeyen bir değerlendirme hakkıdır.
- c) Bireyler içindir; en fazla 16 sistem, 1 yıllık ve yenilenebilir, kendi kendine destekli (destek vakası açılamaz) ücretsiz bir aboneliktir.
- d) Red Hat destek vakası açma hakkı verir.

**A9.** (H4) Bir UBI image'ının sertifikalı olup olmadığına ve sağlık notuna bakmak istiyorsunuz. Hangi siteye gidersiniz?

- a) `catalog.redhat.com` (Red Hat Ecosystem Catalog)
- b) `console.redhat.com`
- c) `docs.redhat.com`
- d) `developers.redhat.com`

**A10.** (H4) OpenShift Local indirmesini ve pull secret sayfasını hangi sitede bulursunuz?

- a) `access.redhat.com` (Customer Portal)
- b) `catalog.redhat.com`
- c) `console.redhat.com` (Hybrid Cloud Console, OpenShift bölümü)
- d) `docs.redhat.com`

**A11.** (H5) Pull secret hakkında hangi ifade doğrudur?

- a) Herkese açık bir yapılandırma dosyasıdır; repoya konabilir.
- b) Route için kullanılan TLS sertifikasıdır.
- c) `oc login` sonrası üretilen kısa ömürlü token'dır.
- d) Hesabınıza özel kimlik bilgileri içeren bir JSON dosyasıdır; `auths` altında `cloud.openshift.com`, `quay.io`, `registry.connect.redhat.com` ve `registry.redhat.io` girdileri bulunur ve bir parola gibi korunur.

**A12.** (H4, H5) Kimlik doğrulamadan, `podman pull registry.redhat.io/...` ile bir Red Hat ürün image'ı çekmeye çalışıyorsunuz. Ne olur?

- a) Çekilir; bu registry kimlik doğrulama istemez.
- b) `unauthorized` hatası alırsınız; `registry.redhat.io` Red Hat girişi veya registry service account ister.
- c) Yalnızca OKD cluster'larında hata verir.
- d) Yalnızca ROSA cluster'larında hata verir.

---

## Bölüm B — Doğru / Yanlış (Gerekçesiyle)

Her ifade için "Doğru" veya "Yanlış" yazın ve **bir cümleyle gerekçelendirin**.

**B1.** (H1) OKD, OpenShift'in ücretsiz deneme sürümüdür.

**B2.** (H1, H3) Red Hat Virtualization (RHV) 4.4, bu modülün doğrulama tarihinde (2026-12-07) hâlâ tam destek altındadır.

**B3.** (H2) Kubernetes'ten OpenShift'e geçmek için M04'teki `Deployment` ve `Service` manifest'lerini yeniden yazmak zorundasınız.

**B4.** (H5) Bir hata mesajıyla yardım isterken pull secret dosyasının tamamını sınıf sohbet kanalına yapıştırmak, sorunun çözülmesini hızlandırdığı için kabul edilebilir.

**B5.** (H3) Developer Subscription for Individuals, çalıştığınız şirketin üretim sistemlerini kapsayacak şekilde kullanılabilir.

**B6.** (H1, H2) Bir OpenShift node'una SSH ile girip `dnf install` ile paket kurmak desteklenen yapılandırma yoludur.

**B7.** (H3, H5) Red Hat'in yalnızca OpenShift için sunduğu içeriği, bir OKD cluster'ında Red Hat pull secret'ınızla çekmek Red Hat Hizmet Koşullarının ihlalidir.

---

## Bölüm C — Kısa Cevap

**C1.** (H1) "Red Hat yazılımı değil, aboneliği satar" cümlesini açıklayın. Abonelik size hangi dört şeyi verir? Bu kursta geçen üç upstream → ürün çifti yazın.

**C2.** (H2) OpenShift'in Kubernetes'in üstüne eklediği en az dört bileşeni ve varsayılan güvenlikte yaptığı değişikliği (hangi kullanıcıyla çalışılır, root isteyen Pod'a ne olur) yazın.

**C3.** (H3) Aşağıdaki sekiz maddeyi **Ücretsiz**, **Abonelik**, **Değerlendirme**, **Topluluk** veya **Ücretli hizmet** olarak sınıflandırın: OKD · OpenShift Container Platform denemesi · Developer Sandbox · ARO · OpenShift Container Platform (üretim) · AlmaLinux · UBI image'ları (`registry.access.redhat.com`) · Windows Server 2025 değerlendirme sürümü (Microsoft).

**C4.** (H4) Aşağıdaki sekiz ihtiyacın her biri için hangi siteye (`console.redhat.com`, `access.redhat.com`, `catalog.redhat.com`, `developers.redhat.com`, `docs.redhat.com`) gideceğinizi yazın: (1) pull secret, (2) bir bilgi bankası (knowledge base) makalesi, (3) bir image'ın sertifikasyon bilgisi, (4) OpenShift 4.22 belgeleri, (5) Developer Sandbox'ı başlatma, (6) ürün yaşam döngüsü sayfası, (7) OpenShift kurulum programının indirme sayfası, (8) registry service account oluşturma.

**C5.** (H5) Pull secret'ı güvenli saklamak için dört kural yazın. Dosyayı git çalışma ağacının neden dışında tutmalısınız ve izin değeri ne olmalıdır?

---

## Bölüm D — Senaryo: Ürün ve Ortam Seçimi

Her senaryo için bir ürün veya ortam seçin; **en az iki gerekçe** ve **bir risk veya sınır** yazın. Yalnızca ders notunda doğrulanmış koşulları kullanın; fiyat yazmayın. Tek doğru cevap yoktur; gerekçelerin doğruluğu puanlanır.

**D1.** (H6, H3) Mehmet'in 16 GB RAM'li, 4 çekirdekli bir dizüstü bilgisayarı var; kredi kartı yok. Üç ay içinde hem uygulama dağıtmayı hem de bir cluster'ı yönetici gözüyle (cluster-admin ile) incelemeyi öğrenmek istiyor. Bilgi: OpenShift Local indirmesi ücretsizdir (Red Hat Developer üyeliği + pull secret), `openshift` preset'i en az 4 fiziksel CPU çekirdeği ve 10,5 GB bellek ister, `kubeadmin` ile cluster-admin verir. Developer Sandbox'ta cluster-admin yoktur. Hangi ortamı önerirsiniz?

**D2.** (H6, H1) Bir lojistik şirketi VMware üzerindeki yaklaşık 150 Linux ve 20 Windows sanal makinesinden çıkmak istiyor; aynı ekip yeni uygulamaları container olarak da çalıştırmak istiyor. Üretimde Red Hat desteği şart, veri şirket dışına çıkmayacak. Hangi ürün ailesini önerirsiniz? Yalnızca sanal makine çalıştıracak olsalardı seçim nasıl değişirdi?

**D3.** (H6, H1) AWS kullanan, platform ekibi olmayan küçük bir girişim, hızlı biçimde yönetilen bir OpenShift istiyor. Ne önerirsiniz? Faturada neler görünür? Bu öneri kursun "sıfır bulut bütçesi" kuralıyla nasıl ilişkilidir?

**D4.** (H6, H3) Bir açık kaynak topluluğu, destek bütçesi olmadan OpenShift'e benzer bir platform üzerinde proje geliştirmek istiyor. Ne önerirsiniz? Hangi desteği alamazlar ve hangi kullanım koşullara aykırı olur?

---

## Bölüm E — Çıktı Okuma

**E1.** (H2) LAB-05-02'nin Adım B4 komutları OpenShift Local'da çalıştırıldı. Çıktı aşağıdadır (Örnek çıktı):

```text
web-7f9c6b5d48-5xk2p
uid=1000680000(1000680000) gid=0(root) groups=0(root),1000680000
1000680000
restricted-v2
1000680000/10000
```

a) Satırlar sırasıyla hangi komutların çıktısıdır?
b) Container hangi UID ile çalışıyor? Bu UID'yi manifest'e kim yazdı ve neye göre seçildi?
c) Projenin UID aralığı hangi iki sayı arasındadır?
d) `gid=0(root)` ne anlama gelir? Container root kullanıcı mıdır?
e) Aynı Deployment `kind` cluster'ında çalışsaydı `id` çıktısı ne olurdu?

**E2.** (H2) `developer` kullanıcısıyla `oc apply -f root-pod.yaml` çalıştırıyorsunuz. Dosyada `spec.securityContext.runAsUser: 0` yazıyor. Çıktı (Örnek çıktı, kısaltılmış):

```text
Error from server (Forbidden): error when creating "root-pod.yaml": pods "root-test" is forbidden: unable to validate against any security context constraint: [provider "anyuid": Forbidden: not usable by user or serviceaccount, provider restricted-v2: .spec.securityContext.runAsUser: Invalid value: 0: must be in the ranges: [1000680000, 1000689999], provider restricted-v3: .spec.hostUsers: Invalid value: null: Host Users must be set to false, ...]
Error from server (NotFound): pods "root-test" not found
```

a) Pod oluştu mu? İkinci satırdaki `NotFound` bunu nasıl doğruluyor?
b) `anyuid`, `restricted-v2` ve `restricted-v3` Pod'u neden kabul etmedi? Her biri için bir cümle yazın.
c) Sıradan bir Pod'a neden `restricted-v3` değil `restricted-v2` uygulanır?
d) Bu hatayı gidermek için "kullanıcıya `anyuid` verelim" önerisine ne dersiniz? Doğru çözüm yönü nedir?

**E3.** (H2) LAB-05-02 Challenge 2'de iki proje için aynı komutla UID aralığı sorgulandı (temsilî değerler):

```text
oc get project lab05  -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
1000680000/10000
oc get project lab05b -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
1000690000/10000
```

a) `BAŞLANGIÇ/UZUNLUK` biçimini kullanarak `lab05b` için izin verilen UID aralığını yazın.
b) `lab05b`'de aynı `web` Deployment'ının Pod'ları hangi UID'yle çalışır? `lab05`'teki UID ile aynı mı olur?
c) JSONPath ifadesinde `openshift\.io` ve `sa\.scc\.uid-range` içindeki ters bölüler (`\.`) neden gereklidir?

---

## Bölüm F — Komut Yazma

Yalnızca komutları yazın; modülde kullandığınız komut ve seçenekleri kullanın. Prompt işareti (`$`) yazmayın.

**F1.** (H2) ENV-01'de (OpenShift Local) yeni bir SSH oturumu açtınız. Dört komut yazın: (a) `oc`'yi bu terminalin `PATH`'ine ekleyen; (b) `developer` kullanıcısıyla `https://api.crc.testing:6443` adresine giriş yapan; (c) hangi kullanıcıyla girdiğinizi yazan; (d) istemci ve sunucu sürümlerini gösteren.

**F2.** (H2) (a) `lab05` adlı yeni bir proje oluşturan; (b) `web-deploy.yaml` ve `web-svc.yaml` dosyalarını tek komutla uygulayan; (c) `web` Deployment'ının hazır olmasını en çok 180 saniye bekleyen; (d) `app=web` label'lı Pod'ları IP ve node bilgisiyle listeleyen komutu yazın.

**F3.** (H2) `POD` kabuk değişkeninde ilk `web` Pod'unun adı var. Üç komut yazın: (a) Pod içinde `id` çalıştıran; (b) Pod'a OpenShift'in yazdığı `runAsUser` değerini `jsonpath` ile yazdıran; (c) `lab05` projesinin UID aralığı açıklamasını (`openshift.io/sa.scc.uid-range`) `jsonpath` ile yazdıran.

**F4.** (H2) (a) `web` Route'unun adresini (`spec.host`) `HOST` değişkenine koyan; (b) `route.openshift.io` API grubundaki kaynak türlerini listeleyen; (c) görme yetkiniz olan projeleri listeleyen; (d) `web-route.yaml`, `web-svc.yaml` ve `web-deploy.yaml` ile oluşturduklarınızı tek komutla silen komutu yazın.

**F5.** (H4, H5) (a) Kendi makinenizin mimarisini (`x86_64` veya `arm64`/`aarch64`) öğrenen komutu yazın; (b) `~/m05/portal-map.md` dosyasında `@`, `auths`, `password`, `parola` veya `token` geçen satır olup olmadığını arayan, bulunamazsa `tabloda hassas veri bulunmadi` yazan LAB-05-01 komutunu yazın (arama büyük/küçük harfe duyarsız ve satır numaralı olsun). Bu kontrol neden gereklidir?

---

## Bölüm G — Sorun Giderme Senaryosu

**G1.** (H2) Bir meslektaşınız, root olarak çalışması gereken bir Pod'un OpenShift'te `Forbidden` hatasıyla (`unable to validate against any security context constraint`) reddedildiğini söylüyor ve "hızlıca `anyuid` SCC'sini verip geçelim" öneriyor.

a) Hatanın kök nedeni nedir? OpenShift bu davranışla neyi korur?
b) "`anyuid` verelim" neden varsayılan çözüm olmamalıdır? Bu karar kimin ve hangi gerekçeyle verilebilir?
c) Kalıcı çözüm yönü nedir? (Hangi modülde ayrıntılanır?)

**G2.** (H4, H5) Bir öğrenci `podman pull registry.redhat.io/...` komutunda `unauthorized` hatası alıyor. Aynı öğrencinin `registry.access.redhat.com/ubi10/ubi-minimal:10.3` çekimi sorunsuz çalışıyor.

a) İki registry arasındaki fark nedir?
b) İşi kimlik doğrulamasız bitirebilir mi? Nasıl?
c) Kimlik doğrulama gerekiyorsa paylaşılan bir ortamda (CI sunucusu, ortak cluster) kişisel Red Hat parolası yerine ne kullanılır ve nereden oluşturulur?

**G3.** (H3, H4) Bir öğrenci, şirket e-postasıyla açtığı Red Hat hesabıyla giriş yaptığında portalda başka bir şirketin adını ve kendisine ait olmayan abonelikleri görüyor; Developer Subscription görünmüyor.

a) Olası neden nedir?
b) Hangi bilgiye bakarak teşhis edersiniz?
c) Çözüm nedir ve neden kurs için bu önerilir?

---

## Bölüm H — Mülakat Tarzı Sorular

Her soruya 1–2 dakikalık sözlü cevap verir gibi, kısa ve örnekli yanıtlayın.

**H1.** (H1, H3) "OKD ücretsiz; OpenShift'e neden para verelim? OKD ile OpenShift arasındaki fark nedir?"

**H2.** (H1, H6) "ROSA veya ARO gibi yönetilen bir hizmet ile kendi veri merkezimizde kurduğumuz OpenShift arasında kim neyden sorumludur? Hangi etkenlere bakarak karar verirsiniz?"

**H3.** (H1, H2) "OpenShift node'larına neden elle paket kurmayız veya yama yapmayız? RHCOS'un güncelleme modeli nasıl çalışır ve node yapılandırması nasıl yapılır?"

**H4.** (H2) "Kubernetes `Ingress` ile OpenShift `Route` arasındaki fark nedir? OpenShift'te bir `Ingress` nesnesi oluşturursanız ne olur?"

**H5.** (H2) "OpenShift'te container'lar neden varsayılan olarak root çalışmaz? `restricted-v2` SCC'si ne yapar? `restricted-v3` ile ilişkisi nedir ve bir Pod'a hangisi uygulanır?"

**H6.** (H5) "Bir geliştirici pull secret'ı yanlışlıkla herkese açık bir Git reposuna gönderdi. Ne yaparsınız? Yeni pull secret'ı aldıktan sonra kendi kurduğunuz cluster'larda ve OpenShift Local'da hangi güncellemeler gerekir?"
