# M10 Blok A — OpenShift Yönetimi: Kiracı Yönetimi — Slayt Metni ve Konuşmacı Notları

M10 Blok A destesinin (`M10A-openshift-administration-tenants.pptx`) slayt metinleri ve konuşmacı notları. Blok B ayrı destedir (karar K-M10-1).

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. OpenShift Yönetimi: Kiracı Yönetimi
<!-- type: cover -->

- MODÜL 10 · BLOK A · SEVİYE 2 — ORTA / YÖNETİCİ
- Kim, ne yapabilir, hangi ayrıcalıkla, ne kadar, nereye: bir cluster'ı birden çok ekibin güvenle paylaştığı platforma çevirin ve her kuralı kanıtlayın.
- Süre
- Teori 180 dk + lab 330 dk
- Ön koşul
- M04 · M06 · M07 · M08 · M09
- Ortam
- ENV-01 OpenShift Local · kubeadmin
- Yeni projede hazır
- şablon · self-provisioner
- Nereye
- selector · taint · affinity · PDB
- Ne kadar
- Quota · LimitRange · ClusterQuota
- Hangi ayrıcalık
- SCC · Pod Security Admission
- Ne yapabilir
- Role · ClusterRole · bağlar
- Kim
- User · Group · ServiceAccount

::: notes
Süre: 1 dk.
M10 Blok A'ya hoş geldiniz. Sandbox'ta size verilen kotayı, rolü ve sınırları bugün siz tasarlıyorsunuz. Sağdaki yığın bloğun haritası: en altta kim olduğunuz, sonra ne yapabileceğiniz, hangi ayrıcalıkla çalıştığınız, ne kadar tüketebileceğiniz, nereye yerleştiğiniz ve en üstte bunların hepsinin yeni projede hazır gelmesi. Bloğun çıktısı Namespace-as-a-Service v1.
Her öğrenci kendi OpenShift Local instance'ında kubeadmin olarak çalışır; cluster genelini değiştiren adımlar var, bu yüzden her labın sonunda geri alma ve en son tam sıfırlama bulunur.
Süre: teori 180 dakika (S1-S9, demolar dahil), lab 330 dakika; açılış, kapanış ve sıfırlama ayrıca. Düzen iki gün: gün 1 kim, yetki ve ayrıcalık; gün 2 sınırlar, şablon ve yerleşim. Bilgiler 2026-12-10'da OpenShift 4.22 ve 5.0 belgelerinden ve kaynak koddan doğrulandı; lablar henüz gerçek bir cluster'da çalıştırılmadı, bütün çıktılar örnektir. Durum DOCUMENTED. Blok B (Operator'lar, OLM, Kustomize ve Helm, registry, izleme) ayrı bir destede.
Soru: Sandbox'ta size verilen kotayı ve rolü kimin, hangi kuralla belirlediğini hiç düşündünüz mü?
:::

## 2. Okumaktan tasarlamaya: aynı cluster, yazma yetkisi sizde
<!-- type: compare -->

*Blok A'nın sorusu: ekipler birbirinin işini bozmadan, platform ekibini beklemeden nasıl çalışır?*

- M09'un sonunda · okuyan yönetici
- Bileşen haritası
- Control plane, istek yolu, Operator modeli
- Üç kapı okundu
- Kimlik doğrulama, yetkilendirme, admission
- Salt okunur çalışma
- Kalıcı hiçbir ayar değişmedi
- Sandbox kullanıcısı
- Kotayı ve rolü hazır aldınız
- M10 Blok A'nın sonunda · tasarlayan yönetici
- Kiracıyı siz kurarsınız
- Kullanıcı, grup, ServiceAccount
- En az yetki
- Rol matrisi ve her hücre için kanıt
- Sınır ve yerleşim
- Kota, LimitRange, selector, taint
- Self-servis
- Her yeni proje güvenli doğar

**Ana mesaj:** M09'da üç kapıyı okudunuz; Blok A'da her kapının kuralını siz yazarsınız.

::: notes
Süre: 1 dk.
M09'da cluster'ın içini bir yönetici gözüyle okudunuz ve hiçbir şeyi değiştirmediniz. Bugün aynı üç kapıyı, yani kimlik doğrulama, yetkilendirme ve admission'ı, bu kez kuralları siz yazacaksınız.
Sağdaki sütun bloğun hedefi: kiracıyı kurmak, en az yetkiyi kanıtlamak, sınırları koymak ve self-servisi güvenli yapmak. Seviye 1'de Sandbox'ın size hazır verdiği şeyi, kotayı, rolü ve ağ kurallarını, sıfırdan tasarlayacaksınız.
Ön koşullar atlanmaz: M09'dan istek yolu ve ClusterOperator okuma; M06'dan oc auth can-i ve admin, edit, view rolleri; M08'den kaynak istekleri ve kota aşımı iletisi; M04'ten ServiceAccount ve Deployment; M07'den rastgele UID ve NetworkPolicy okuma.
Soru: M09'dan hangi kavramı bugün kullanacağınızı düşünüyorsunuz, 403 mü, admission mı?
:::

## 3. Bu bloğun sonunda neler yapabileceksiniz?
<!-- type: diagram -->

- H1 · Yönetici oc'si
- jsonpath, custom-columns, patch ve --as ile çalışır.
- H2 · Kimlik
- HTPasswd kurar; User, Identity, Group ilişkisini açıklar.
- H3 · RBAC
- En az yetkili rol modeli kurar; varsayılan rolleri karşılaştırır.
- H4 · Kanıt
- Matrisi can-i ve who-can ile kanıtlar; fazla yetkiyi geri alır.
- H5 · ServiceAccount
- SA ve kısa ömürlü token ile iş yükü erişimini doğrular.
- H6 · SCC ve PSA
- Root isteyen iş yükü için seçeneği gerekçelendirir ve uygular.
- H7 · Kota
- Quota, LimitRange, ClusterQuota kurar; Pod'suz Deployment'ı teşhis eder.
- H8 · Şablon
- Yeni projeyi hazır doğurur; self-provisioner'ı sınırlar.
- H9 · Yerleşim
- selector, taint, affinity, PDB ile yönetir; Pending'i teşhis eder.
- H10 · Tasarım
- Çok kiracılı modeli tasarlar ve uçtan uca sınar.

**Ana mesaj:** Her hedef bir labla ya da quizle ölçülür: H1 → LAB-10-01 ... H10 → LAB-10-08.

::: notes
Süre: 2 dk.
On hedef; fiillere dikkat edin: biçimlendirir, yapılandırır, kurar, kanıtlar, doğrular, gerekçelendirir, tasarlar. Her biri bir labla ya da quizle ölçülür.
İzlenebilirlik: H1 LAB-10-01; H2 LAB-10-02; H3 ve H4 LAB-10-03 ve LAB-10-08; H5 ve H6 LAB-10-04; H7 LAB-10-05; H8 LAB-10-06; H9 LAB-10-07; H10 LAB-10-08.
Yetki: bu blok kubeadmin ister ve cluster genelini değiştirir; her labın sonunda geri alma var. Developer Sandbox'ta cluster-admin olmadığı için çoğu lab yapılamaz; yalnızca LAB-10-01 Bölüm A ile LAB-10-03 ve LAB-10-05'in okuma adımları yapılır.
Soru: On hedeften hangisi bugünkü işinizde en çok işinize yarayacak?
:::

## 4. İki gün, dokuz bölüm, sekiz lab
<!-- type: chevrons -->

*Her durak: kavram, eğitmen demosu, rehberli lab; gün 2 challenge ile biter.*

- Kim
- oc, kimlik, HTPasswd
- Ne yapabilir
- RBAC ve ServiceAccount
- Ayrıcalık
- SCC ve PSA
- Ne kadar
- Quota, LimitRange
- Hazır proje
- Şablon, self-provisioner
- Nereye
- Zamanlama, çok kiracı
- LAB-10-01·02
- LAB-10-03·04
- LAB-10-04
- LAB-10-05
- LAB-10-06
- LAB-10-07·08

**Ana mesaj:** Gün 1: kim, yetki, ayrıcalık (S1-S5). Gün 2: sınır, şablon, yerleşim, NaaS (S6-S9).

::: notes
Süre: 1 dk.
Altı durak, iki gün. Gün 1: önce yönetici gözüyle oc ve kimlik modeli, HTPasswd; sonra RBAC ile ServiceAccount; sonra SCC ve PSA. Gün 2: kota ve LimitRange, proje şablonu, en son zamanlama ve çok kiracılı NaaS tasarımı.
Sıra hep aynı: kavram, eğitmen demosu (D1 oc raporu, D2 aynı rol iki bağ, D3 root isteyen image, D4 proje hazır doğdu), rehberli lab. Alttaki hapların soldan sağa labları gösterir.
Atlanamaz olanlar: LAB-10-02 çünkü sonraki bütün lablar onun kullanıcılarına dayanır; LAB-10-03; LAB-10-04'ün SCC kısmı; LAB-10-06 ve özellikle geri alma adımı. Ödeve kayabilecekler: challenge görevleri, LAB-10-08'in G6 ve G7'si, mini proje. Tam sıfırlama ödeve kaydırılmaz.
Önemli: gün 1'in sonunda kullanıcılar ve gruplar silinmez, gün 2 onlara dayanır.
Soru: Altı duraktan hangisini işinizde en sık ihtiyaç duyduğunuz için merakla bekliyorsunuz?
:::

## 5. ENV-01 kendi instance'ınız; Sandbox yalnızca okur
<!-- type: compare -->

*Her öğrenci kendi instance'ında cluster-admin; kimliği --as ve gerçek girişle sınar.*

- ENV-01 · OpenShift Local (ana ortam)
- Yetki
- kubeadmin (cluster-admin); oc whoami → kubeadmin
- Tek node
- Taint ve preemption yalnızca okunur
- GCP VM'de deneysel
- İç içe sanallaştırma: desteklenmiyor
- Parola ve token
- Ekrana, dosyaya, komut satırına yazılmaz
- Diğer ortamlar
- ENV-00 Sandbox
- LAB-10-01 Bölüm A; 03 ve 05 okuma
- ENV-07 çok node
- Taint, spread, preemption: kayıtlı örnek
- Paylaşımlı küme
- Cluster geneli adımlar eğitmen demosu
- "Örnek çıktı" etiketi
- Gerçek çalıştırma kanıtı değildir
- ve

**Ana mesaj:** Gün sonunda önce crc stop, sonra VM durdurma; TERMINATED görmeden kimse ayrılmasın.

::: notes
Süre: 2 dk.
Ortam: herkes kendi OpenShift Local instance'ında kubeadmin. OpenShift Local'da oc whoami kubeadmin döner; gerçek bir kurulumda kube:admin. GCP VM üzerinde OpenShift Local iç içe sanallaştırmadır: deneysel, desteklenmiyor; kursun bilinçli tercihi.
Tek node olduğu için taint ve preemption burada çalıştırılmaz, yalnızca okunur ve ENV-07 örnek çıktısıyla gösterilir; bunu her seferinde açıkça söyleyin. Sandbox'ta cluster-admin yok: kullanıcı, grup, cluster rolü ve kimliğe bürünme yapılamaz.
Güvenlik: HTPasswd kullanıcıları, erişim token'ları ve ServiceAccount token'larıyla çalışacaksınız. Parola hiçbir dosyaya, nota veya komut satırı argümanına yazılmaz; token ekrana basılmaz; kubeadmin parolası hiçbir adımda gösterilmez. Paylaşılan ekranda oc whoami -t, crc console --credentials ve oc config view --raw çalıştırılmaz.
Maliyet: GCP VM çalıştığı sürece ücretlidir; bu materyal fiyat vermez.
Soru: Instance'ınız şu an Running mi? crc status çıktısında iki satır da Running olmalı.
:::

## 6. Paylaşımlı sınıf: cluster geneli eğitmende, proje içi öğrencide
<!-- type: diagram -->

*Öğrencilere cluster-admin verilmez; dört lab için cluster geneli adımlar eğitmen demosudur.*

- LAB-10-02
- HTPasswd
- Eğitmen: yedek, kullanıcı ekleme, yayılım, gruplar, silme döngüsü
- Öğrenci: kendi kullanıcısıyla giriş; can-i ile yetkisiz görür
- LAB-10-04
- SCC
- Eğitmen: SCC listesi, use rolü, bağ (Adım 6, 8, 9, 11)
- Öğrenci: SA, token, reddi gözlemek, rollout doğrulama
- LAB-10-06
- Şablon
- Eğitmen: şablon, project.config, self-provisioner, geri alma
- Öğrenci: kendi adıyla oc new-project; NetworkPolicy sınaması
- LAB-10-08
- NaaS
- Eğitmen: kimlik, şablon, ekip kotası, tam sıfırlama
- Öğrenci: lider kullanıcısıyla projeler, rol matrisi, SA, belge

**Ana mesaj:** Sıfırlamayı yalnızca eğitmen yapar; öğrenci kendi projesinde ve kendi kullanıcısıyla çalışır.

::: notes
Süre: 2 dk.
Paylaşımlı cluster varyantı (sahip kararı K-M10A-5). Paylaşımlı bir cluster'da öğrencilere cluster-admin verilmez ve kimlik sağlayıcı, proje şablonu ve self-provisioners bağı cluster'da tektir: bir öğrencinin değişikliği herkesi etkiler. Bu yüzden dört labın cluster genelini değiştiren adımları eğitmen demosudur.
LAB-10-02: eğitmen kullanıcıları ve grupları ders öncesi açar, öğrenci başına önekli adlarla; öğrenci kendi kullanıcısıyla giriş yapar. LAB-10-04: SCC bağı yetki yükseltme engeli yüzünden yalnızca cluster yöneticisi tarafından verilir; eğitmen her öğrenci projesi için use rolünü uygular. LAB-10-06: şablon eğitmenin ekranından etkinleştirilir, öğrenciler oc new-project m10-tpl-numara ile kendi projelerini açar. LAB-10-08: eğitmen kimlik, şablon ve ekip kotasını kurar; öğrenci lider kullanıcısıyla projeleri açar.
Öğrenci --as kullanamaz, çünkü kimliğe bürünme cluster-admin ister; kanıtı kendi gerçek girişiyle alır. Sınıf sonunda tam sıfırlamayı yalnızca eğitmen uygular.
Soru: Paylaşımlı cluster'da bir öğrenci kendi başına şablonu değiştirseydi ne olurdu?
:::

## 7. Ders öncesi üç kontrol: kimlik, sağlık, araç
<!-- type: flow -->

*Üçü de yeşilse LAB-10-01'e geçebiliriz; kırmızı olan şimdi söylesin.*

- oc whoami
- 1 · Kimlik
- Kubeadmin ile giriş; OpenShift Local'da bu ad görünür.
- oc get co
- 2 · Sağlık
- Bütün Operator'lar kararlı: True False False.
- htpasswd -h
- 3 · Araç
- HTPasswd aracı çalışıyor; yoksa şimdi kurun, kuramayan eşine bakar.

**Ana mesaj:** HTPasswd aracını (httpd-tools) kendi VM'inizde kurun; Mac'inize hiçbir şey kurulmaz.

::: notes
Süre: 1 dk.
Ders öncesi kontrol; üç komut, bir dakika. oc whoami kubeadmin dönmeli. oc get co çıktısında bütün satırlar True False False olmalı; Progressing görünen varsa birkaç dakika bekleyin. htpasswd -h çalışmalı; araç httpd-tools paketindedir, RHEL'de sudo dnf install httpd-tools, ders öncesi hazırlık olarak. RHEL 10'da paket adının aynı olduğu doğrulanmalı.
Kuramayan öğrenci LAB-10-02'de eşine bakar; kurs sahibinin Mac'ine hiçbir şey kurulmaz, kurulum öğrencinin kendi VM'inde yapılır.
Soru: Kimin oc get co çıktısında True False False olmayan satır var?
:::

## 8. Kim, ne yapabilir, nereye yerleşir?
<!-- type: section -->

- BÖLÜM 01
- Gün 1: kiracı yönetimi zinciri, en az yetki ve yönetici gözüyle oc.
- Kiracı yönetimi zinciri
- Üç kapı ve altı araç
- En az yetkinin üç kuralı
- Rapor üretmek ve kimliğe bürünmek
- Kanıt: LAB-10-01

::: notes
Süre: 1 dk.
Gün 1'in haritası bu beş madde. Önce bloğun omurgası olan altı soruluk zincir; sonra istek yolundaki üç kapı ve bunların hangi kapıda hangi hatayı verdiği; sonra en az yetkinin üç kuralı; sonra yönetici gözüyle oc ve kimliğe bürünme. LAB-10-01 bunları pekiştirir.
Açılış sözü: yönetici olmak, başkalarının işini engellemek değil, başkalarının güvenle çalışabileceği çerçeveyi kurmaktır.
Soru: Bir ekibi cluster'a eklerken platform ekibinden hangi altı şeyi isterdiniz?
:::

## 9. En az yetki omurgası: altı soru, altı araç
<!-- type: diagram -->

*Bloğun tamamı bu zincirdir; her slayt hangi halkada olduğumuzu söyler.*

- 1 · Kim?
- User · Group · ServiceAccount
- LAB-10-02/04
- 2 · Ne yapabilir?
- RBAC: Role · ClusterRole · bağlar
- LAB-10-03
- 3 · Hangi ayrıcalık?
- SCC · Pod Security Admission
- LAB-10-04
- 4 · Ne kadar?
- Quota · LimitRange · ClusterQuota
- LAB-10-05
- 5 · Nereye?
- selector · taint · affinity · PDB
- LAB-10-07
- 6 · Yeni projede hazır?
- şablon · self-provisioner
- LAB-10-06/08
- 1 · Kişiye değil gruba bağlayın
- 2 · Cluster'a değil namespace'e bağlayın
- 3 · Kanıtlanmamış model, model değildir

**Ana mesaj:** Zincirin sonunda: ekip projesini kendi açar, kota, rol ve sınırla hazır alır.

::: notes
Süre: 2 dk.
Bu bloğun omurgası; tahtaya çizin ve gün boyunca ona dönün. Altı soru: kim, ne yapabilir, hangi ayrıcalıkla çalışır, ne kadar tüketebilir, nereye yerleşir, ve bunların hepsi yeni projede hazır gelir mi?
Her halkanın aracı ve labı kutuda: kim için User, Group, ServiceAccount ve LAB-10-02 ile 04; ne yapabilir için RBAC ve LAB-10-03; ayrıcalık için SCC ve PSA, LAB-10-04; ne kadar için Quota, LimitRange ve ClusterResourceQuota, LAB-10-05; nereye için nodeSelector, taint, affinity, PDB, LAB-10-07; hazır proje için şablon ve self-provisioner, LAB-10-06 ve bütünü LAB-10-08.
Altta en az yetkinin üç kuralı. Öğretim sırası biraz farklı: gün 2'de önce şablonu görürsünüz, sonra yerleşimi; zincirdeki sıra ise kavramsaldır.
Soru: Bu altı halkadan hangisi olmazsa bir ekip diğerinin işini bozar?
:::

## 10. Üç kapı ve zamanlayıcı: hata nereden gelir?
<!-- type: diagram -->

- Kimlik doğrulama
- Kimsiniz?
- OAuth token · SA token · sertifika
- 401 Unauthorized
- Blok A: HTPasswd, SA
- Yetkilendirme
- İzniniz var mı?
- RBAC: rol + bağ
- 403 Forbidden: cannot …
- Blok A: RBAC
- Admission
- Kurallara uyuyor mu?
- LimitRange · SCC · PSA · Quota
- forbidden: exceeded quota · unable to validate
- Blok A: SCC, kota
- Zamanlayıcı
- Hangi node?
- filtre → puan → bağlama
- Pending + FailedScheduling
- Blok A: selector, taint

**Ana mesaj:** Hata iletisi kapıyı söyler: 401, 403 cannot, forbidden ya da Pending.

::: notes
Süre: 2 dk.
Bu M09'daki istek yolunun Blok A'ya indirgenmiş hali. Üç kapı sırayla: kimlik doğrulama, yetkilendirme, admission; zamanlayıcı ise admission'dan sonra, Pod etcd'ye yazıldığında devreye girer.
Hata iletisi kapıyı söyler. 401 Unauthorized kimlik doğrulamadır: token ya da parola sorunu. 403 Forbidden ve cannot ile başlayan ileti yetkilendirmedir: RBAC kuralı eksik. forbidden: exceeded quota ya da unable to validate against any security context constraint admission'dır. Pending ile FailedScheduling zamanlama sorunudur; admission'dan geçmiş, Pod var ama yer yok.
Bu sıra sorun gidermede yol gösterir; gün sonunda sorun giderme slaytında aynı haritayı belirtiden komuta çevireceğiz.
Soru: Deployment oluştu ama Pod yok; hangi kapıda takıldığını nereden anlarsınız? İpucu: hata ekranınıza değil bir ReplicaSet olayına yazılır.
:::

## 11. En az yetkinin üç kuralı bloğun her labında döner
<!-- type: cards -->

- Kişiye değil gruba bağlayın
- Ekibe biri katılınca ya da ayrılınca yalnızca grup üyeliği değişir; bağlar sabit ve denetlenebilir kalır.
- Cluster'a değil namespace'e bağlayın
- ClusterRole'ü bile çoğunlukla RoleBinding ile tek projeye bağlarsınız.
- Kanıtlanmamış model, model değildir
- Her hücre can-i ile sınanır; en az bir kontrol gerçek girişle yapılır.

**Ana mesaj:** Bu üç cümleyi LAB-10-03 ve LAB-10-08'de tekrar duyacaksınız.

::: notes
Süre: 1 dk.
Plan'ın beş ana fikrinden ilk üçü. Birincisi kişiye değil gruba bağlayın: işe giriş ve çıkış yalnızca grup üyeliğiyle yapılır, bağlar değişmez. İkincisi cluster'a değil namespace'e bağlayın: ClusterRole bile çoğu zaman bir RoleBinding ile tek projeye verilir. Üçüncüsü kanıtlanmamış yetki modeli model değildir: her hücre oc auth can-i ile sınanır ve en az bir kontrol gerçek oc login ile yapılır.
Diğer iki fikir: RBAC API'de ne yapabilirsiniz, SCC ise Pod'un node'da ne yapabileceğini belirler; kota ve LimitRange birlikte anlamlıdır. Self-servis, güvenli varsayılanlarla doğan projedir.
Soru: Ekibinizdeki bir kişi ayrılınca hangi nesneleri değiştirmeniz gerekirdi, grup üyeliği mi yoksa bağlar mı?
:::

## 12. Yönetici oc ile seçer, biçimlendirir ve değiştirir
<!-- type: diagram -->

- Seçmek
- -l app=web
- --field-selector status.phase=Pending
- -A --sort-by=.metadata.name
- Biçimlendirmek
- -o custom-columns= NS:.metadata.name,…
- -o jsonpath='{range .items[*]}…{end}'
- openshift\.io/scc  (nokta kaçırılır)
- Değiştirmek
- oc patch … --type=merge -p …
- oc set resources | env | serviceaccount
- oc extract · --dry-run · oc diff

**Ana mesaj:** Çıktıyı rapora çevirmek yöneticinin işidir; nokta içeren anahtar ters bölüyle kaçırılır.

::: notes
Süre: 2 dk.
Geliştirici oc'yi tek bir nesneye bakmak için kullanır; yönetici yüzlerce nesneden rapor üretir ve başkasının gözünden bakar. Üç iş: seçmek, biçimlendirmek, değiştirmek.
Seçmek: etiket seçici, alan seçici (yalnızca belirli alanlar desteklenir), -A ile bütün namespace'ler ve sıralama. Biçimlendirmek: custom-columns her sütun için başlık ve JSON yolu alır; jsonpath serbest şablondur, range ile her öğe için tekrarlar. Anahtar adındaki nokta, openshift.io/scc gibi, ters bölüyle kaçırılır.
Değiştirmek: oc patch ile merge ya da json yaması; alanı null yapmak onu siler, bunu LAB-10-06'da kullanacağız. oc extract Secret içeriğini dosyaya çözer, HTPasswd yedeği için. --dry-run=server admission dahil sınar. Uyarı: oc get -o yaml çıktısını başka cluster'a uygulamayın; status, resourceVersion ve uid taşır, bildirimsel tanımı elle temiz yazın.
Soru: Hangi Pod'un hangi SCC ile çalıştığını tek satırda nasıl listelersiniz?
:::

## 13. --as yetkilendirmeyi sınar, kimlik doğrulamayı sınamaz
<!-- type: compare -->

*"--as ile yes aldım" cümlesi kullanıcının girebildiği anlamına gelmez.*

- --as ile görünür
- Yetkilendirme
- Bu kimlik bu işi yapabilir mi: yes ya da no
- --as-group
- Grup yetkisi sınanıyorsa grubu açıkça verin
- Rol matrisi
- Her hücre başkası adına sorulur
- sudoer rolü
- --as=system:admin için; günlük iş sıradan hesapta
- --as ile görünmez
- Parola ve IdP
- HTPasswd satırı ya da parola sorunu görünmez
- Token sorunu
- Süresi dolmuş ya da geçersiz token görünmez
- OpenShift grupları
- Yalnızca system:authenticated eklenir
- Çare
- Her labda en az bir gerçek oc login
- vs

**Ana mesaj:** Önce --as ile matrisi sınayın, sonra gerçek girişle bir hücreyi doğrulayın.

::: notes
Süre: 2 dk.
Kimliğe bürünme: oc auth can-i delete pods dash dash as zeynep dash dash as-group team-a-dev sorusunu zeynep adına sorar. Bürünme impersonate fiili ister; cluster-admin'de vardır.
İki sınır. Birincisi: Kubernetes bürünülen kullanıcıya yalnızca system:authenticated grubunu ekler; system:authenticated:oauth gibi OAuth gruplarını ve kullanıcının üyesi olduğu OpenShift gruplarını eklemez. Grup yetkisi sınıyorsanız as-group verin. İkincisi: bürünme yetkilendirmeyi sınar, kimlik doğrulamayı sınamaz: parola, HTPasswd satırı ya da token sorunu as ile görünmez.
Gerçek cluster'larda yöneticilerin günlük işini sıradan bir hesapla yapıp gerektiğinde as system:admin kullanması önerilir; bunun için sudoer cluster rolü verilir.
Soru: --as ile yes aldım; kullanıcı bunu gerçekten yapabilir mi? Beklenen: yetki evet, ama giriş ayrı; gerçek girişle sınayın.
:::

## 14. Demo D1: tek satırda rapor ve başkasının gözü (5 dk)
<!-- type: flow -->

*Yöneticinin iki aracı: çıktıyı biçimlendirmek ve başkasının gözünden bakmak.*

- custom-columns
- 1 · Rapor
- Pod'lar ve SCC'leri tek tabloda: custom-columns.
- jsonpath | sort | uniq -c
- 2 · Dağılım
- SCC başına Pod sayısı: jsonpath, sort, uniq.
- oc get nodes --as=developer
- 3 · Başkasının gözü
- developer adına node listesi: 403 iletisini okuyun.
- can-i list nodes
- 4 · Kanıt
- Kim, hangi fiil, hangi kaynak, hangi kapsam: no.

**Ana mesaj:** 403 iletisinin dört parçası: kim, fiil, kaynak ve API grubu, kapsam; eksik kural budur.

::: notes
Süre: 5 dk.
Eğitmen demosu D1, yaklaşık beş dakika, salt okunur, risk yok. Terminal yazı tipini büyütün; uzun custom-columns satırını önceden bir not dosyasına koyup kopyalayın.
Birincisi: oc get pods -A custom-columns ile NS, POD ve SCC sütunları, sort-by namespace, ilk on beş satır. İkincisi: jsonpath ile SCC annotation'larını çekip sort ve uniq -c ile sayın. Provada OpenShift Local 5.0.0'da 40 Pod restricted-v2, 7 Pod privileged ile çalışıyordu; 21 Pod'da SCC annotation'ı yoktu, çünkü run-level namespace'lerindeki Pod'lar SCC kabulünden geçmez. Platform Pod'larının bir kısmı ayrıcalıklıdır, sizin uygulamalarınız restricted-v2 ile çalışır; sayılar kuruluma göre değişir.
Üçüncüsü: oc get nodes dash dash as developer. Örnek çıktı: Error from server (Forbidden): nodes is forbidden: User developer cannot list resource nodes in API group at the cluster scope. İletiyi birlikte okuyun: kim, ne, hangi kaynak, hangi kapsam. Dördüncüsü oc auth can-i list nodes as developer: no.
Paylaşılan ekranda oc whoami -t, crc console --credentials ve -v=8 çalıştırmayın.
Soru: --as ile yes aldım; kullanıcı gerçekten giriş yapıp bunu yapabilir mi?
:::

## 15. LAB-10-01 — Yönetici Gözüyle oc: Çıktı, oc adm, patch, Bürünme
<!-- type: lab -->

- LAB-10-01
- Yönetici Gözüyle oc: Çıktı, oc adm, patch, Bürünme
- Süre
- 35 dk
- Ortam
- ENV-01 · Bölüm A ENV-00'da da
- Yetki
- A developer · B cluster-admin
- Tür
- Rehberli
- Bu labda
- İki iş yükü kurun; seçici ve sıralama (Adım 1-2)
- custom-columns ve jsonpath ile rapor (Adım 3)
- oc patch, oc set ve --dry-run (Adım 4-5)
- Context'leri tanıyın, üç yönetici raporu (Adım 6-7)
- --as ve --as-group ile başkasının gözü (Adım 8)
- system:admin'e bürünme (Adım 9)
- Başarı ölçütü: Üç rapor üretildi; --as kararı --as-group ile sınandı; gerçek girişle fark gösterildi; m10-oc projesi silindi.

**Ana mesaj:** Üç rapor üretildi; --as kararı --as-group ile sınandı; gerçek girişle fark gösterildi; m10-oc projesi silindi.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-10-01-oc-for-administrators.md. Bölüm A developer yetkisiyle ve Sandbox'ta da yapılır; Bölüm B kubeadmin ister. Zaman daralırsa Bölüm B'nin oc extract ve context adımları atlanır; --as adımı atlanamaz.
Sık hata: --as ile sınayıp gerçek girişte farklı sonuç almak; çare as-group, özellikle system:authenticated:oauth. Bu labın temizliği m10-oc projesini siler; paylaşılan ekranda token gösterilmez.
Challenge görevleri ödeve kayabilir. Çözümler instructor dosyasında; ekranda paylaşmayın.
Soru: --as ile proje açmak yes dönüyor ama gerçek girişte Forbidden alıyorsanız ilk neye bakarsınız?
:::

## 16. OpenShift'te üç tür kullanıcı vardır
<!-- type: table -->

*RBAC bağlarının öznesi bu üç türden biridir: User, Group ya da ServiceAccount.*

- Tür
- Örnek
- Nereden gelir
- Normal kullanıcı
- ayse, developer
- İlk girişte kimlik sağlayıcı üzerinden User nesnesi oluşur
- Sistem kullanıcısı
- system:admin, system:node:crc
- Platform tanımlar; çoğu sertifikayla bağlanır
- ServiceAccount
- system:serviceaccount:m10-sa-scc:report-reader
- Projede oc create sa ile oluşturulur
- Örnek çıktı · oc get users (kısaltılmış)
- NAME       UID                                   FULL NAME   IDENTITIES
- developer  3f2c…                                             developer:developer
- kubeadmin  9a71…                                             developer:kubeadmin

**Ana mesaj:** oc get users yalnızca en az bir kez giriş yapmış kullanıcıları gösterir.

::: notes
Süre: 3 dk.
Belge üç tür kullanıcı sayar. Normal kullanıcı ilk girişte kimlik sağlayıcı üzerinden otomatik oluşur; sistem kullanıcıları platformun tanımladıklarıdır; ServiceAccount projede oluşturulan makine kimliğidir ve tam adı system:serviceaccount, proje, ad biçimindedir.
Önemli sonuç: oc get users yalnızca en az bir kez giriş yapmış kullanıcıları gösterir. LAB-10-02'de kullanıcıyı HTPasswd'e ekledikten sonra listede görünmemesi hata değil, henüz giriş yapmamış olmasıdır.
OpenShift Local'da developer ve kubeadmin HTPasswd sağlayıcısındaki kullanıcılardır. Çıktı örnektir; UID'ler kısaltıldı.
Soru: ServiceAccount'u bir kullanıcı olarak oc get users çıktısında görür müsünüz? Neden?
:::

## 17. İlk girişte üç şey olur: Identity, User ve token
<!-- type: diagram -->

- Kimlik sağlayıcı
- HTPasswd: developer
- Identity
- developer:ayse
- User
- ayse
- ilk giriş
- claim
- Group team-a-dev
- users: ayse, zeynep
- ad listesi
- RoleBinding
- edit → Group
- Yetki burada
- rol bağdan gelir
- Üçü de cluster kapsamlıdır
- User, Identity ve Group bir projeye ait değildir.
- Oluşturma
- oc adm groups new, add-users, remove-users
- OAuth sunucusu Identity ve User'ı eşler (mappingMethod: claim) ve erişim token'ı verir.

**Ana mesaj:** Group yalnızca bir ad listesidir; yetki, gruba bağ kurulunca gelir.

::: notes
Süre: 4 dk.
Bu LAB-10-02'nin merkez şeması. Kullanıcı ilk kez giriş yapınca üç şey olur: OAuth sunucusu parolayı kimlik sağlayıcıya doğrulatır; yoksa bir Identity, sağlayıcı adı iki nokta kullanıcı biçiminde, ör. developer:ayse, ve bir User oluşturur ve ikisini eşler; sonunda bir erişim token'ı verir.
Group yalnızca bir ad listesidir; tek başına yetki vermez. Yetki, gruba bir RoleBinding kurulunca gelir; şemada sağ altta Group'a edit bağı. Kurumsal ortamlarda gruplar LDAP veya OIDC'den eşitlenir, M31'de.
Üç nesne de cluster kapsamlıdır. Bu şemayı authentication yayılımını beklerken LAB-10-02'de de gösterin.
Soru: Group nesnesi oluşturdum ama kimse bir şey yapamıyor; eksik olan ne? Beklenen: bağ.
:::

## 18. Sanal gruplar nesne değildir; kubeadmin iki dünyada farklıdır
<!-- type: compare -->

*Varsayılan self-provisioners bağı system:authenticated:oauth grubuna verilir: herkes proje açar.*

- Sunucunun atadığı sanal gruplar
- system:authenticated
- Kimliği doğrulanmış her istek
- system:authenticated:oauth
- OAuth ile giriş yapanlar; proje açma bağı bunda
- system:unauthenticated
- 4.17'den beri varsayılan olarak hiçbir cluster rolü yok
- system:serviceaccounts
- Bütün ServiceAccount'lar
- kubeadmin: OpenShift Local ↔ gerçek kurulum
- OpenShift Local
- HTPasswd kullanıcısı; oc whoami → kubeadmin
- Gerçek kurulum
- kube-system Secret; oc whoami → kube:admin
- Token ömrü
- Local: 365 gün · varsayılan: 24 saat
- Kalıcı dayanmayın
- IdP + başka cluster-admin, sonra kaldırın (M31)
- ve

**Ana mesaj:** OpenShift Local'da kubeadmin satırı ürünün tercihidir; kişiye bağ avında hata sayılmaz.

::: notes
Süre: 3 dk.
Sanal gruplar nesne olarak bulunmaz; sunucu otomatik atar. system:authenticated her kimliği doğrulanmış isteğe; system:authenticated:oauth OAuth ile giriş yapanlara; system:unauthenticated kimliği doğrulanmamış isteklere; system:serviceaccounts bütün ServiceAccount'lara. Varsayılan self-provisioners bağı system:authenticated:oauth grubuna verilmiştir: OAuth ile giriş yapan herkes proje açabilir; bunu gün 2'de sınırlayacağız.
OpenShift 4.17'den beri system:unauthenticated grubunun varsayılan olarak hiçbir cluster rolüne erişimi yoktur; 4.17 öncesinden güncellenen cluster'lar eski erişimi korur.
kubeadmin: gerçek kurulumda kube-system Secret'ına dayanır ve oc whoami kube:admin döner. OpenShift Local farklıdır: HTPasswd dosyasındaki bir kullanıcı ve cluster-admin'e bağlanmış bir ClusterRoleBinding; oc whoami kubeadmin. Local'da erişim token ömrü 365 gün, varsayılan 24 saat. LAB-10-03'teki kişiye bağ avında kubeadmin satırını görürsünüz: ürünün bilinçli tercihidir.
Soru: Neden kubeadmin'e kalıcı olarak dayanmamalıyız?
:::

## 19. HTPasswd: dosyadan oturuma altı durak
<!-- type: diagram -->

- htpasswd dosyası
- yerel · mod 600
- Secret
- openshift-config
- OAuth cluster
- identityProviders
- authentication
- Operator
- oauth-openshift
- Pod'lar
- oc login
- token · User
- oc set data
- yeniden yayılım
- Örnek çıktı · kimlik sağlayıcıları
- oc get oauth cluster -o jsonpath=…
- developer  HTPasswd  htpass-secret
- Dosya parola gibi korunur
- Bcrypt özetleri taşır: yalnızca yerel dizinde durur; repoya, evidence'a, sohbete girmez.
- Bozulursa kurtarma yolu: OAuth'a bağlı olmayan system:admin kubeconfig'i.

**Ana mesaj:** Secret anahtar adı mutlaka htpasswd olmalı; yayılım bitmeden giriş denemeyin.

::: notes
Süre: 4 dk.
Veri akışı soldan sağa. Bir htpasswd dosyası, kullanıcı adı ve bcrypt özetlerinden oluşan düz dosya; openshift-config namespace'indeki bir Secret'a konur, anahtar adı mutlaka htpasswd. OAuth cluster kaynağının identityProviders listesi bu Secret'ı gösterir. authentication ClusterOperator'ı değişikliği görür ve openshift-authentication namespace'indeki oauth-openshift Pod'larını yeniden yayar. Sonra oc login ile token, User ve Identity oluşur.
OpenShift Local'da hazır bir sağlayıcı var: adı developer, Secret htpass-secret; provada da böyle çıktı. HTPasswd küçük ortamlar ve laboratuvar içindir; üretimde kurumsal kimlik sağlayıcı kullanılır.
Uyarı: dosya parola özetleri taşır, parola gibi korunur. Kurtarma yolu system:admin kubeconfig'idir; OpenShift Local'da .crc altında, dosya ekranda gösterilmez ve paylaşılmaz.
Soru: Yayılım bitmeden giriş denerseniz ne görürsünüz? Beklenen: Login failed; oc get co authentication True False False olana kadar bekleyin.
:::

## 20. Kullanıcı eklemek: yedek, düzenle, uygula, bekle
<!-- type: flow -->

*Dosyayı sıfırdan oluşturan -c bayrağı mevcut kullanıcıları siler: asla kullanmayın.*

- oc extract secret/…
- 1 · Yedek alın
- Secret'tan dosyaya çıkarın; mod 600.
- htpasswd -B -i
- 2 · Kopyayı düzenleyin
- Parola standart girdiden okunur; komut satırında görünmez.
- oc set data secret/…
- 3 · Uygulayın
- Secret'ı kopyadan güncelleyin; anahtar adı htpasswd.
- oc get co authentication
- 4 · Yayılımı bekleyin
- authentication yeniden True False False olana kadar.

**Ana mesaj:** Kopya üzerinde çalışın; Secret'ı yedeksiz güncellemeyin.

::: notes
Süre: 4 dk.
LAB-10-02'nin çekirdeği; belgedeki kullanıcı ekleme döngüsü. Birincisi yedek: oc extract secret/htpass-secret ile htpasswd anahtarını yerel dosyaya çıkarın, modu 600 yapın. İkincisi düzenle: htpasswd -B -i dosya kullanıcı; -B bcrypt, -i parolayı standart girdiden okur, komut satırında parola görünmez. Parolayı read -rs ile ekrana yazdırmadan bir kabuk değişkenine alın; değişken hiçbir dosyaya yazılmaz. Üçüncüsü oc set data ile Secret'ı kopyadan güncelleyin. Dördüncüsü yayılımı izleyin: önce openshift-authentication'da yeni oauth-openshift Pod'u, sonra oc get co authentication. Provada oc set data'dan hemen sonra bakılan co eski True False False durumunu gösterdi; yayılım 1 ila 3 dakika sürdü ve tek kopyalı Pod yüzünden yaklaşık 25 saniye giriş yapılamadı.
Provadan bir tuzak: OpenShift Local'ın Secret'ındaki dosya son satır sonu olmadan gelir; htpasswd yeni kaydı son satırın devamına yazar ve o satırı bozar. LAB-10-02 Adım 2'deki satır sonu düzeltmesi bu yüzden var.
Tahtaya yazın: htpasswd -c asla. -c dosyayı sıfırdan oluşturur, developer ve kubeadmin dahil herkesi siler; kurtarma yedekten geri yüklemektir.
Bu sırada yayılım beklenirken User, Identity, Group şemasını anlatın ve neden kubeadmin'in geçici olduğunu konuşun.
Soru: Secret'ı --from-file ile yeniden oluşturursak ne olur? Beklenen: mevcut kullanıcılar silinir.
:::

## 21. Kullanıcıyı silmek üç adımdır; dosyadan silmek yetmez
<!-- type: compare -->

*Kullanıcı yönetimi ayrılan kişinin erişimini gerçekten kapatmak için üç nesneyi birlikte ele alır.*

- Offboarding: üç adım
- 1 · Dosyadan silin
- htpasswd -D ile kopyada; sonra Secret'ı güncelleyin
- 2 · User ve Identity
- oc delete user, oc delete identity <sağlayıcı>:<ad>
- 3 · Token kalır
- Silinmezse mevcut token'la çalışmaya devam eder
- Aynı adla yeniden
- Eski Identity kaldıysa giriş hatası
- Bozulursa: kurtarma
- Yedeği geri yükleyin
- oc set data ile ~/m10/backup/htpasswd
- system:admin kubeconfig
- OAuth'a bağlı değil; son çare yolu
- -c ya da yanlış anahtar
- Herkes giremez ya da Degraded olur
- Yayılımı bekleyin
- Kurtarma da yayılım ister
- vs

**Ana mesaj:** Silme: dosya + User + Identity; sonra token'ın artık çalışmadığını doğrulayın.

::: notes
Süre: 2 dk.
Silmede dosyadan kaldırmak yetmez. Belge uyarır: kullanıcıyı silmezseniz mevcut token'ıyla çalışmaya devam edebilir. Üç adım: HTPasswd satırı, User nesnesi ve Identity nesnesi. Aynı adla yeniden açılan kullanıcı eski Identity kaldıysa giremez; oc delete identity developer:ad ile temizlenir.
Sağ sütun kurtarma: yedek geri yüklenir; OAuth'a bağlı olmayan system:admin kubeconfig'i son çaredir. Her yedek ve kurtarma da authentication yayılımı bekler.
Provada User silindikten sonra eski token yaklaşık iki dakika daha kabul edildi ve token kaydı kaldı; bu yüzden offboarding'e oc delete oauthaccesstokens dash dash field-selector userName eşittir ad eklenir.
LAB-10-02 Adım 9 bu döngüyü geçici bir kullanıcıyla yapar; zaman daralırsa demo olur. Öğrenci kubeadmin'i bozarsa sakin kalın: yedekten geri yükleyin.
Soru: Ayrılan bir çalışanın token'ı hâlâ çalışıyorsa hangi iki nesneyi atladık?
:::

## 22. LAB-10-02 — HTPasswd Kimlik Sağlayıcısı, Kullanıcılar ve Gruplar
<!-- type: lab -->

- LAB-10-02
- HTPasswd Kimlik Sağlayıcısı, Kullanıcılar ve Gruplar
- Süre
- 35 dk
- Ortam
- ENV-01 OpenShift Local
- Yetki
- cluster-admin
- Tür
- Rehberli · atlanamaz
- Bu labda
- Mevcut düzeni okuyun; yedek alın (Adım 1-2)
- Parolayı ekranda görünmeden belirleyin (Adım 3)
- Kullanıcıları kopyaya ekleyin, Secret'ı güncelleyin (Adım 4-5)
- Gerçek giriş: User ve Identity doğar (Adım 6)
- Grupları kurun; mevcut girişler bozulmadı mı (Adım 7-8)
- Silme döngüsü, geçici kullanıcıyla (Adım 9)
- Başarı ölçütü: Beş kullanıcı ve dört grup var; developer ve kubeadmin hâlâ giriyor; parola hiçbir yerde yazılı değil.

**Ana mesaj:** Beş kullanıcı ve dört grup var; developer ve kubeadmin hâlâ giriyor; parola hiçbir yerde yazılı değil.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-10-02-htpasswd-users-groups.md. Atlanamaz: sonraki bütün lablar bu labın kullanıcılarına ve gruplarına dayanır. Kullanıcılar ayse, zeynep, mehmet, can ve denetci; gruplar team-a-dev, team-a-ops, team-a-leads ve auditors. Adım 9 zaman daralırsa demo olur.
Paylaşımlı sınıf varyantı bir önceki bölümde: cluster genelini değiştiren adımlar eğitmen demosudur. Yayılım sırasında beklerken User, Identity, Group şemasını anlatın ve LAB-10-03'e giriş yapın.
Sık hatalar: htpasswd -c, Secret anahtar adını yanlış vermek, yayılım bitmeden giriş denemek. Parola hiçbir dosyaya ve komut satırına yazılmaz; kullanıcılar ve gruplar gün 1 sonunda silinmez.
Soru: Yedeği almadan Secret'ı güncelleseydiniz kurtarma yolunuz ne olurdu?
:::

## 23. Ne yapabilir? RBAC ve ServiceAccount
<!-- type: section -->

- BÖLÜM 02
- Rol bir kurallar listesidir; bağ olmadan kimseye bir şey vermez. Kapsamı rol değil bağ belirler.
- Role, ClusterRole ve dört bağ kombinasyonu
- Varsayılan roller ve tuzakları
- Rol matrisi: kâğıtta tasarla, komutla kanıtla
- ServiceAccount ve kısa ömürlü token
- Kanıt: LAB-10-03 ve LAB-10-04

::: notes
Süre: 1 dk.
Kimden sonra ne yapabilirin sırası. Bu bölümde RBAC'ı baştan kuruyoruz: kural, rol ve bağ; dört kombinasyon, biri geçersiz; varsayılan roller; rol matrisi; sonra ServiceAccount ve token.
Not: bölüm 5 boyunca bir cümleyi tekrarlayacağım: rol bir listedir, bağ olmadan kimseye bir şey vermez. LAB-10-03 bloğun en değerli labı ve kısaltılmaz.
Soru: Bir kullanıcıya bir rolü verdiğimizde yetkinin kapsamını rol mü belirler yoksa bağ mı? Cevabı D2'de göreceğiz.
:::

## 24. Role, ClusterRole ve iki bağ: dörtgenin kapsamı bağdan gelir
<!-- type: diagram -->

- RoleBinding (namespace)
- ClusterRoleBinding
- Role
- namespace'te kurallar
- ClusterRole
- cluster kapsamlı kurallar
- Yalnızca o projede
- Projeye özel rol: deployer
- GEÇERSİZ
- CRB yalnızca ClusterRole'e başvurur
- En sık desen: edit, view, admin
- Bütün cluster'da
- node, namespace listesi; bilinçli geniş yetki
- RBAC yalnızca izin verir
- "Yasakla" kuralı yok; herhangi bir bağdan gelen izin yeter.

**Ana mesaj:** En sık desen: ClusterRole + RoleBinding. cluster-admin bile RoleBinding ile yalnızca o projede.

::: notes
Süre: 4 dk.
RBAC'ın yapı taşı kuraldır: hangi API gruplarında, hangi kaynaklarda, hangi fiillere, isteğe bağlı olarak hangi adlı nesnelere izin verildiği. Kurallar bir role toplanır; rol bir bağ ile öznelere verilir. RBAC yalnızca izin verir, yasakla kuralı yoktur; herhangi bir bağdan izin geliyorsa istek geçer.
Dört kombinasyon; tahtaya dörtgeni çizin. Role ile RoleBinding: yalnızca o projede. ClusterRole ile RoleBinding: rolün kuralları yalnızca o projede; en sık desen, edit, view ve admin'i bir projeye vermek. ClusterRole ile ClusterRoleBinding: bütün cluster'da, node ve namespace listesi gibi cluster kapsamlı kaynaklar için ya da bilinçli geniş yetki. Role ile ClusterRoleBinding geçersizdir: bir ClusterRoleBinding yalnızca ClusterRole'e başvurabilir.
İkinci satır cluster-admin için bile geçerli: cluster-admin'i RoleBinding ile bir projeye bağlarsanız kullanıcı yalnızca o projede her şeyi yapabilir.
Soru: Bir geliştiriciye üretim projesinde edit vermek için hangi iki nesne gerekir? Beklenen: edit ClusterRole'ü ve o projede bir RoleBinding.
:::

## 25. Sekiz varsayılan rol: ne verir, nereye dikkat?
<!-- type: table -->

- Rol
- Ne yapar
- Dikkat
- admin
- Projede her şeyi görür ve değiştirir; rol verebilir
- Kota hariç
- edit
- Projede çoğu nesneyi değiştirir
- Secret okur, pods/exec çalıştırır
- view
- Projede çoğu nesneyi görür
- Rol ve bağları göremez
- basic-user
- Projeler ve kullanıcılar hakkında temel bilgi
- Salt okunur
- self-provisioner
- Kendi projesini açar (ProjectRequest)
- Varsayılan: oauth grubunda
- cluster-reader
- Cluster nesnelerinin çoğunu okur
- Değiştiremez
- cluster-status
- Cluster durum bilgisini alır
- cluster-admin
- Her projede her işlem
- RoleBinding ile yalnız o projede

**Ana mesaj:** Varsayılan rolleri elle değiştirmeyin: API sunucusu başlangıçta onları varsayılana döndürür.

::: notes
Süre: 3 dk.
Sekiz varsayılan rol; oc describe clusterrole ile kapsamları okunur. Admin proje yöneticisidir; bir RoleBinding ile verilince projedeki her kaynağı görür ve değiştirir, kota hariç, ve projede başkalarına rol verebilir. Edit çoğu nesneyi değiştirir ama rolleri ve bağları göremez. View çoğu nesneyi görür, rolleri ve bağları göremez. Self-provisioner kendi projesini açar.
Cluster-reader cluster nesnelerinin çoğunu okur; cluster-status durum bilgisi; cluster-admin her projede her işlemi yapar, RoleBinding ile verilince yalnızca o projede.
Kural: varsayılan cluster rollerini elle değiştirmeyin. API sunucusu onları başlangıçta varsayılan haline döndürür; yeni yetki için yeni rol yazın. Bunu bölüm 7'deki desteklenmeyenler tablosunda göreceğiz.
Soru: Hangi iki rolün proje içindeki Secret'lara erişimi vardır? Beklenen: edit ve admin; view yok.
:::

## 26. Üç tuzak: edit Secret okur, roller büyür, yükseltme engeli
<!-- type: cards -->

- edit = üretim parolaları
- edit projedeki Secret'ları okur ve pods/exec çalıştırır. Üretimde geliştiriciye edit, parola vermektir; bu yüzden dar deployer rolü yazılır.
- Roller büyür: aggregation
- Etiketli ClusterRole'ler admin, edit, view'a otomatik eklenir. Operator yeni CRD kurunca yetki böyle genişler.
- Yetki yükseltme engeli
- Kendinizde olmayan yetkiyi rolle başkasına veremezsiniz; escalate ve bind fiilleri bilinçli verilir.

**Ana mesaj:** pods/exec, pods/* ya da get * veren her kural fiilen komut çalıştırma yetkisi verir.

::: notes
Süre: 3 dk.
Üç tuzak. Birincisi edit ve Secret: edit rolü projedeki Secret'ları okuyabilir ve Pod içinde komut çalıştırabilir. Bir geliştiriciye üretim projesinde edit vermek, üretim veritabanı parolasını vermek demektir. LAB-10-03'teki deployer rolü tam bu yüzden yazılır: Deployment güncelle, yamala, ölçekle; Pod ve log oku; oluşturma ve silme yok; Secret yok.
İkincisi aggregation: admin, edit, view ve cluster-reader sabit değildir; aggregate-to etiketi taşıyan ClusterRole'lerin kuralları otomatik eklenir. Operator yeni bir CRD kurunca proje rollerini böyle genişletir; Blok B'de göreceksiniz.
Üçüncüsü yetki yükseltme engeli: kullanıcı ancak kendisinde zaten olan yetkileri içeren bir rol oluşturabilir ya da bağlayabilir; aşmak için escalate ve bind fiilleri gerekir. Proje admin'inin edit ve view verebilmesi ama kotayı değiştiren rolü verememesi bundandır.
Soru: Bir geliştirici kendi projesinde kendine cluster-admin verebilir mi? Beklenen: hayır, yükseltme engeli.
:::

## 27. Tek kelimelik fark: add-role mü, add-cluster-role mü?
<!-- type: diagram -->

- RoleBinding · bir proje
- oc adm policy add-role-to-group edit team-a-dev -n m10-a-dev
- Yalnızca m10-a-dev'de yazar
- ClusterRoleBinding · bütün cluster
- oc adm policy add-cluster-role-to-group view auditors
- Bütün namespace'lerde okur
- --rolebinding-name
- Bağa sabit, anlamlı ad
- --role-namespace
- ClusterRole değil, projedeki Role
- -z AD
- Projedeki ServiceAccount
- remove-role-from-group
- Özneyi bağdan çıkarır

**Ana mesaj:** En sık karıştırılan iki komut: ikincisi bütün cluster'a, platform namespace'leri dahil, yetki verir.

::: notes
Süre: 3 dk.
Önce elle, sonra bildirimsel. Komutla: add-role-to-group edit team-a-dev, n m10-a-dev, projede bir RoleBinding oluşturur. add-cluster-role-to-group view auditors bir ClusterRoleBinding oluşturur: bütün cluster'da geçerlidir. Komutların farkı tek kelime; en sık karışan iki komut bunlardır ve D2'de bunu canlı göreceksiniz.
Dört yardımcı bayrak: rolebinding-name bağa sabit ve anlamlı bir ad verir, bildirimsel tanımla karşılaştırmayı kolaylaştırır; role-namespace bağın ClusterRole yerine projedeki aynı adlı Role'e başvurmasını sağlar; -z projedeki ServiceAccount'u gösterir; remove komutları özneyi bağdan çıkarır.
Bildirimsel yol tercih edilir: aynı bağları YAML olarak yazıp oc apply ile uygularsınız; Git'e girer, gözden geçirilir. LAB-10-03 önce komutla kurar, sonra YAML'dan kurup oc diff ile fark olmadığını gösterir.
Soru: add-role-to-user komutunda -n'i unutursanız ne olur? Beklenen: geçerli projeye bağlanır, yanlış projede yetki.
:::

## 28. Rol matrisi: önce kâğıtta tasarlanır, sonra kanıtlanır
<!-- type: table -->

*Satırlar personalar, sütunlar proje; hücreler evet ya da hayır.*

- Persona (grup)
- m10-a-dev
- m10-a-prod
- Cluster
- Geliştirici · team-a-dev
- edit
- view
- —
- Operatör · team-a-ops
- view + özel deployer
- Ekip lideri · team-a-leads
- admin
- Denetçi · auditors
- özel m10-quota-viewer
- Dar roller: view + pods/log (salt okunur operatör) · deployer (güncelle, yamala, ölçekle) · kota okuyucu (resourcequotas, limitranges, clusterresourcequotas: get, list, watch)

**Ana mesaj:** "Hayır" hücreleri asıl güvencedir: geliştirici prod'da silemez, operatör Secret okuyamaz.

::: notes
Süre: 3 dk.
Bir yetki modelinin tasarımı bir tablodur: satırlar personalar, sütunlar proje, hücreler evet ya da hayır. Önce kâğıtta doldurulur, sonra her hücre can-i ile kanıtlanır. Bu LAB-10-03'ün matrisi: geliştirici dev'de edit, prod'da view; operatör prod'da view ve özel deployer; lider dev'de admin, prod'da view; denetçi iki projede view ve cluster'da yalnızca özel kota okuyucu rolü.
Matriste hayır kadar evet de önemlidir: geliştirici prod'da Deployment silemez, operatör Secret okuyamaz. Bu ret hücreleri modelin asıl güvencesidir.
Alttaki üç dar rol: salt okunur operatör için view artı pods/log; dağıtımcı için Deployment güncelle, yamala, ölçekle, Pod ve log oku; oluşturma ve silme yok; kota okuyucu için üç kota kaynağında get, list, watch.
Soru: Matriste hangi hücreyi en zor kanıtlarsınız, evet mi hayır mı? Beklenen: hayır; çünkü hiçbir şey yapmamayı kanıtlamak için doğru kimlik ve grup gerekir.
:::

## 29. Her hücre bir komut: can-i, --as ve gerçek giriş
<!-- type: diagram -->

- Dev'de Deployment oluştur
- Prod'da Deployment yamala
- Prod'da Secret oku
- Geliştirici
- team-a-dev
- yes
- no
- Operatör
- team-a-ops
- Ekip lideri
- team-a-leads
- Denetçi
- auditors
- Beklenen değerler (örnek)
- oc auth can-i patch deployments -n m10-a-prod --as=mehmet --as-group=team-a-ops
- oc auth can-i --list -n m10-a-dev --as=ayse --as-group=team-a-dev
- oc adm policy who-can delete secrets -n m10-a-prod
- En az bir hücre gerçek oc login ile.

**Ana mesaj:** Hücre sınaması: --as ile toplu, gerçek girişle en az bir kez; bildirimsel kurulumda oc diff.

::: notes
Süre: 3 dk.
Kanıtlanmamış yetki modeli model değildir. Her hücre bir komuttur. Soldaki ızgara beklenen değerleri gösteriyor; örnektir. Geliştirici dev'de oluşturabilir ama prod'da yamalayamaz; operatör yalnızca prod'da yamalar; lider dev'de oluşturur ama prod'da yalnızca okur; denetçi hiçbirini yapamaz; hiçbiri Secret okuyamaz.
Sağdaki üç komut: oc auth can-i fiil kaynak ile yes ya da no alırsınız; as ve as-group ile başkası adına sorarsınız; --list bir kimliğin projedeki bütün izinlerini listeler. oc adm policy who-can tersini sorar: bu işlemi kimler yapabilir; fazla yetki avının ana aracıdır, cluster-admin'ler ve sistem hesapları da listelenir.
LAB-10-03 bu ızgarayı rbac-matrix.tsv ve check-matrix.sh ile toplu sınar. Grup yetkisi sınıyorsanız as-group unutulmaz. Mutlaka en az bir hücre gerçek girişle sınanır: bürünme kimlik doğrulamayı sınamaz.
Soru: Operatörün Secret okuyamadığını nasıl kanıtlarsınız? Beklenen: can-i get secrets as mehmet as-group team-a-ops, cevap no.
:::

## 30. Fazla yetki avı: denetlenecek dört yer
<!-- type: cards -->

- cluster-admin bağları
- Her satırın bir gerekçesi olmalı; sayım ve sahibi ayda bir gözden geçirilir.
- Kişiye ClusterRoleBinding
- LAB-10-03 Adım 6'da kurulup Adım 8'de bulunan kasıtlı fazla yetki.
- self-provisioners
- Kim proje açabilir? Varsayılan: oauth ile giriş yapan herkes.
- Kimliği doğrulanmamış erişim
- 4.17'den beri varsayılan olarak yok; eski cluster'lar eski erişimi korur.

**Ana mesaj:** Gerçek hayat: 14 kullanıcıda cluster-admin bulan bir denetim raporuyla başlar.

::: notes
Süre: 2 dk.
Fazla yetki avı için dört yer. Cluster-admin bağları: oc get clusterrolebindings -o wide ile süzülür, her satırın gerekçesi olmalı. Kişiye doğrudan ClusterRoleBinding: LAB-10-03 Adım 6'da kasıtlı olarak kurulacak ve Adım 8'de bulunacak; OpenShift Local'da kubeadmin satırını da göreceksiniz, ürünün tercihidir. self-provisioners: kim proje açabilir, gün 2'de sınırlayacağız. Kimliği doğrulanmamış erişim: OpenShift 4.17'den beri system:unauthenticated grubunun varsayılan olarak hiçbir cluster rolüne erişimi yoktur; 4.17 öncesinden güncellenen cluster'lar eski erişimi korur.
Operasyon önerisi: ayda bir erişim gözden geçirmesi; cluster-admin sayımı; who-can ile hassas işlemler.
Soru: Bankanın denetimi 14 kişide cluster-admin buldu; ilk komutunuz hangisi olurdu? Beklenen: cluster-admin'e başvuran bütün bağları listelemek.
:::

## 31. Demo D2: aynı rol, iki bağ, iki kapsam (8 dk)
<!-- type: flow -->

*Yetkinin kapsamını rol değil bağ belirler; komutların farkı tek kelime.*

- view → proje
- 1 · Proje bağı
- Denetçiye view, tek projede: orada yes, başka yerde no.
- view → cluster
- 2 · Cluster bağı
- Aynı rol, bu kez bütün cluster'da.
- can-i secrets
- 3 · Secret hâlâ no
- view Secret okutmaz; edit okutur. Kanıt: LAB-10-03.
- remove-cluster-role
- 4 · Geri alın
- Cluster bağını kaldırın; bağın silindiğini gösterin.

**Ana mesaj:** Demo sonunda cluster geneli view bağı mutlaka kaldırılır: oc get clusterrolebinding boş döner.

::: notes
Süre: 8 dk.
Eğitmen demosu D2, sekiz dakika. Risk: cluster geneli view bağı demo sonunda mutlaka kaldırılır. demo-auditor diye bir kullanıcı yok; RBAC bunu umursamaz, bağlar ada göre çalışır; yazım hatası bu yüzden tehlikelidir.
Sırayla: oc new-project m10-demo-d2; add-role-to-user view demo-auditor, rolebinding-name demo-view. can-i list pods kendi projede yes, openshift-console'da no, A ile no. Sonra add-cluster-role-to-user view demo-auditor; artık openshift-console'da yes, A ile yes, ama can-i list secrets no. Sonra remove-cluster-role-from-user ve oc get clusterrolebinding demo-view-everywhere NotFound dönmeli; bağ hâlâ duruyorsa oc delete clusterrolebinding ile silin.
Söyleyin: aynı view rolü, ilk bağ tek projeye, ikincisi platform namespace'leri dahil bütün cluster'a. Çıktılar örnektir. Soru: Hangisi en az yetki? Denetçiye hangisini verirdiniz? Temizlik: oc delete project m10-demo-d2.
:::

## 32. Çalışma sayfası: matrisi önce kâğıtta doldurun
<!-- type: table -->

*Varsayılan roller ve özel roller arasından seçin; kanıtlamadan önce tahmin edin.*

- Persona (grup)
- m10-a-dev
- m10-a-prod
- Cluster
- Bu rol Secret okur mu?
- Geliştirici
- …
- Operatör
- Ekip lideri
- Denetçi
- İpucu: varsayılan rolün kurallarını oc describe clusterrole ADI ile okuyun; Secret ve pods/exec kurallarına bakın.

**Ana mesaj:** Beklenen "hayır" hücrelerini önce kâğıtta işaretleyin; sonra komutla yanlışlayın.

::: notes
Süre: 5 dk lab.
Lab öncesi çalışma sayfası, LAB-10-03 Adım 2: matrisi kâğıtta doldurun. Her öğrenci dört persona için dev, prod ve cluster hücrelerini ve rolün Secret okuyup okumadığını yazar. Önce kendi tahmini, sonra komutla kanıt. Doğru cevap anahtarı instructor klasöründe, ekranda paylaşmayın.
Bu adımdan sonra öğrenciler projeleri açar, varsayılan rolleri gruplara bağlar, deployer ve kota okuyucu rollerini yazar, önce elle sonra YAML ile kurar ve oc diff ile fark olmadığını görür.
Soru: Hangi hücrede kararsız kaldınız ve hangi komut size karar verdirdi?
:::

## 33. LAB-10-03 — RBAC: En Az Yetkili Rol Matrisi
<!-- type: lab -->

- LAB-10-03
- RBAC: En Az Yetkili Rol Matrisi
- Süre
- 55 dk (sayfa 5 + lab 50)
- Ortam
- ENV-01 · okuma ENV-00
- Yetki
- cluster-admin · lab kullanıcıları
- Tür
- Rehberli · kısaltılmaz
- Bu labda
- Varsayılan rolleri okuyun; matrisi doldurun (Adım 1-2)
- Projeleri açın, rolleri gruplara bağlayın (Adım 3)
- deployer ve m10-quota-viewer rolleri (Adım 4)
- Aynı durumu YAML ile kurun; oc diff (Adım 5)
- Kasıtlı fazla yetki; matrisi kanıtlayın (Adım 6-7)
- Fazla yetkiyi bulun, geri alın; gerçek giriş (Adım 8-9)
- Başarı ölçütü: Matrisin her hücresi can-i ile doğrulandı; fazla yetki geri alındı; bir hücre gerçek girişle sınandı; course=m10 nesneleri silindi.

**Ana mesaj:** Matrisin her hücresi can-i ile doğrulandı; fazla yetki geri alındı; bir hücre gerçek girişle sınandı; course=m10 nesneleri silindi.

::: notes
Süre: 50 dk lab.
Lab dosyası: labs/LAB-10-03-rbac-least-privilege-matrix.md. Bloğun en değerli labı; kısaltılmaz. Kâğıt matrisini önce doldurtun (Adım 2), sonra kanıtlatın. Kasıtlı fazla yetki adımında herkesin FAIL'i görmesini bekleyin; Adım 8'de who-can ve kişiye ClusterRoleBinding avıyla bulunup geri alınır.
Sık hatalar: add-cluster-role-to-user ile add-role-to-user'ı karıştırmak; -n'i unutup rolü yanlış projeye bağlamak; ClusterRole'ün tek başına yetki verdiğini sanmak; Role'e cluster kapsamlı kaynak yazmak; --as ile sınayıp gerçek girişte farklı sonuç almak, özellikle as-group system:authenticated:oauth.
Temizlikte cluster kapsamlı course=m10 nesneleri unutulmasın: oc get clusterroles,clusterrolebindings -l course=m10. Paylaşımlı sınıfta eğitmen projeleri ve grupları önceden kurar, öğrenci bağları kendi projesinde admin olarak kurar. Sandbox'ta yalnızca okuma adımları.
Soru: Geliştirici prod'da neden Deployment silemiyor? Hangi komutla kanıtladınız?
:::

## 34. ServiceAccount: iş yükünün kimliği; adı üç parçadır
<!-- type: diagram -->

- system:serviceaccount
- tür
- :
- m10-sa-scc
- proje
- report-reader
- ad
- Otomatik gruplar
- system:serviceaccounts ve system:serviceaccounts:<proje>; bu gruba RBAC bağı verilebilir.
- Her projede hazır
- default; ayrıca builder (Build açıksa) ve deployer (DeploymentConfig açıksa). Local'da ikisi de açık.
- Image çekme
- Projedeki SA'lar system:image-puller ile projenin dahili registry image'larını çeker.

**Ana mesaj:** Pod'lar API'ye bir ServiceAccount kimliğiyle erişir; SA projededir ve gruplara otomatik girer.

::: notes
Süre: 3 dk.
Pod'lar API'ye bir ServiceAccount kimliğiyle erişir. SA proje içindedir; tam kullanıcı adı system:serviceaccount, proje, ad biçimindedir: üstteki üç parça. Otomatik olarak system:serviceaccounts ve system:serviceaccounts:proje gruplarının üyesidir.
Varsayılan SA'lar: her projede default vardır; builder Build capability'si açıksa, deployer DeploymentConfig capability'si açıksa oluşturulur; OpenShift Local'da ikisi de açık, crc-org snc yapılandırmasına göre. Projedeki SA'lar system:image-puller rolüyle dahili registry image'larını çekebilir.
SA'ya rol bağlarken de en az yetki geçerlidir: CI'ın dağıtım SA'sı yalnızca hedef projede ve yalnızca gereken fiillerle. M28'de CI ile birleşecek.
Soru: ServiceAccount adının üç parçasından hangisi onu projeye bağlar?
:::

## 35. Sınırlı token: kısa ömürlü ve Secret'ta saklanmaz
<!-- type: compare -->

*Token paroladır: kabuk değişkenine alınır, ekrana basılmaz.*

- Sınırlı (bound) token · tercih
- Süreli
- oc create token --duration=10m; asgari 10 dk
- Hedef kitle ve nesne
- İsteğe bağlı olarak bir Pod'a bağlanır
- Pod içinde yenilenir
- Projected volume; kubelet düzenli yeniler
- Secret yok
- Etcd'de süresiz kayıt bırakmaz
- Eski Secret tabanlı token
- Süresiz
- Çalındığında bitiş tarihi yok
- 4.16'dan beri otomatik üretilmez
- SA başına süresiz Secret açılmıyor
- dockercfg ayrı
- Yalnızca ImageRegistry capability'si açıksa
- Yeni iş için kullanmayın
- Bound token ya da oc create token
- vs

**Ana mesaj:** İş yükü için projected bound token, elle iş için kısa ömürlü oc create token.

::: notes
Süre: 4 dk.
İki token türü. Sınırlı token: Kubernetes Pod'a SA token'ını projected volume olarak bağlar, yolu /var/run/secrets/kubernetes.io/serviceaccount/token; token'ın hedef kitlesi ve süresi sınırlıdır ve kubelet onu düzenli yeniler. Elle kısa ömürlü token için oc create token ile duration; Kubernetes'te asgari süre 10 dakikadır.
Eski Secret tabanlı token: OpenShift 4.16'dan beri SA'lar için süresiz token Secret'ları otomatik üretilmez. Dahili registry pull secret'ları, dockercfg, yalnızca ImageRegistry capability'si açıksa oluşturulur.
Güvenlik: token'ı yalnızca bir kabuk değişkenine alın, ekrana basmayın; LAB-10-04'te TOKEN değişkeni asla echo edilmez. Kanıta, nota ve ekrana token girmez; token süresi 10 dakika doldu mu diye LAB-10-04 Adım 12'de bakacağız, tolerans için en az 11 dakika bekleyin.
Soru: Bir CI hattına süresiz token vermek yerine ne verirsiniz?
:::

## 36. SA kurmak: oluştur, bağla, Pod'a ver, doğrula
<!-- type: flow -->

*Önce elle, sonra bildirimsel; SA'ya verdiğiniz her yetki yalnızca gereken kadar olur.*

- oc create sa
- 1 · ServiceAccount
- Projede kendi SA'nızı açın; default'u kullanmayın.
- oc adm policy add-role-to-user -z
- 2 · Dar rol bağla
- view gibi rolü yalnızca bu SA'ya, -z ile bağlayın.
- oc set serviceaccount
- 3 · Pod şablonuna yaz
- Deployment'ın Pod şablonuna SA'yı yazın.
- oc create token --duration=10m
- 4 · Token ve doğrula
- Kısa ömürlü token; Pod içinden 200, yetkisiz kaynakta 403.

**Ana mesaj:** SA kimliğiyle gelen 403, RBAC'ın çalıştığının kanıtıdır.

::: notes
Süre: 4 dk.
SA'yı adım adım kuruyoruz; LAB-10-04 Bölüm A'nın akışı. Bir: oc create sa report-reader, proje m10-sa-scc. İki: oc adm policy add-role-to-user view -z report-reader; -z bu projedeki SA demek. Kısa biçim oc policy de vardır; kurs her yerde oc adm policy yazar. Üç: oc set serviceaccount deployment/api-check report-reader; Deployment'ın Pod şablonuna SA'yı yazar. Dört: token'ı yalnızca kabuk değişkenine alın: TOKEN, oc create token ile duration 10m; ekrana basılmaz.
Doğrulama iki yönlü: Pod içinden API'ye kendi kimliğiyle çağrı, izinli kaynakta başarılı, Secret gibi izinsiz kaynakta 403. Bu 403 RBAC'ın çalıştığını gösterir; yanlış değil. Token'ı curl'e Authorization başlığında verirken değişken içinde kalır, ekrana düşmez.
Soru: Pod içinden Secret okumayı denerseniz hangi kod gelmeli ve bu iyi mi kötü mü? Beklenen: 403, iyi.
:::

## 37. Token hijyeni ve default SA tuzağı
<!-- type: cards -->

- Token paroladır
- Ekrana, dosyaya, nota yazılmaz; echo yok. oc whoami -t paylaşılan ekranda çalıştırılmaz.
- default SA'ya yetki vermeyin
- Projedeki her Pod default'u kullanır; ona verilen yetki herkese verilmiş olur.
- Dar rol, dar proje
- CI SA'sı yalnızca hedef projede, yalnızca gereken fiillerle (M28).
- Süre ve çıkış
- Asgari 10 dk; işi biten oturum oc logout ile kapanır, dosyayı silmek token'ı geçersiz kılmaz.

**Ana mesaj:** Kanıta parola, token ve kubeconfig içeriği girmez; -v=8 çıktısı da girmez.

::: notes
Süre: 4 dk.
Dört hijyen kuralı. Token paroladır: ekrana basılmaz, dosyaya ya da nota yazılmaz; paylaşılan ekranda oc whoami -t çalıştırılmaz; -v=8 ve üstü çıktılar Authorization başlığı içerir, kanıta girmez. default SA'ya yetki vermeyin: projedeki her Pod default'u kullanır, ona verilen yetki herkese verilmiş olur. SA'ya rol bağlarken en az yetki: dar rol, dar proje. Süre ve çıkış: asgari 10 dakika; işi biten lab oturumları oc logout ile kapatılır; kubeconfig dosyasını silmek token'ı sunucuda geçersiz kılmaz.
LAB-10-04 Adım 5 default SA'nın neden kullanılmadığını gösterir; Adım 12 token süresinin dolduğunu doğrular. Bu sırada, en az 11 dakika beklerken PSA etiketlerini ve SCC ile PSA ilişkisini anlatın.
Soru: Bir öğrenci default SA'ya anyuid verirse hangi başka Pod'lar etkilenir? Beklenen: projedeki bütün Pod'lar.
:::

## 38. Pod hangi ayrıcalıkla çalışır?
<!-- type: section -->

- BÖLÜM 03
- RBAC API'de ne yapabileceğinizi belirler; SCC Pod'un node'da ne yapabileceğini.
- İki eksen: RBAC ve SCC
- securityContext ve varsayılan SCC'ler
- SCC seçimi ve kime verilir
- Root isteyen image ve PSA
- Kanıt: LAB-10-04 Bölüm B

::: notes
Süre: 1 dk.
Bu bölümde ikinci ekseni kuruyoruz. İlk eksen RBAC: API'de ne yapabilirsiniz. İkinci eksen SCC: Pod'un node'da ne yapabileceği. Projede admin olan bir kullanıcı root olarak çalışan bir Pod'u yine de çalıştıramayabilir.
Plan: iki eksen, securityContext ve varsayılan SCC'ler, kabul kararı, SCC'yi kime nasıl verirsiniz, root isteyen image için karar sırası, PSA. D3 canlı gösterir. Bu bölüm bloğun en güvenlik hassas bölümü: privileged bu kursta hiçbir labda verilmez.
Soru: Admin olan bir kullanıcı niçin root Pod çalıştıramaz?
:::

## 39. RBAC ve SCC iki ayrı eksendir: API ↔ node
<!-- type: compare -->

*Projede admin olan kullanıcı root olarak çalışan bir Pod'u yine de çalıştıramayabilir.*

- RBAC · API'de ne yapabilirsin?
- Soru
- Bu kimlik bu API işlemini yapabilir mi?
- Araç
- Role, ClusterRole, bağlar
- Kime
- Kullanıcı, grup, ServiceAccount
- Hata
- 403 Forbidden: cannot …
- SCC · Pod node'da ne yapabilir?
- Bu Pod'un güvenlik ayarları kabul edilir mi?
- securityContext aralığı, SCC, RBAC use fiili
- İş yükünün ServiceAccount'una
- unable to validate against any SCC
- ve

**Ana mesaj:** İki ayrı kapı: önce RBAC izin verir, sonra admission'da SCC Pod'u kabul eder.

::: notes
Süre: 3 dk.
İkinci eksen SCC: Security Context Constraints. Sol sütun RBAC: bu kimlik bu API işlemini yapabilir mi; araç rol ve bağlar; hata 403 cannot. Sağ sütun SCC: bu Pod'un güvenlik ayarları kabul edilir mi; araç, Pod securityContext alanları için izin verilen aralık; kime verilir: iş yükünün ServiceAccount'una, insana değil; hata unable to validate against any security context constraint.
İkisi ayrı eksen. Bir kullanıcı projesinde admin olabilir; ama image root istiyorsa ve SA'sının uygun SCC'si yoksa Pod reddedilir. D3'te bunu göreceğiz: Deployment oluşur ama Pod yok.
RBAC use fiili iki ekseni birleştirir: SCC'yi kullanma izni bir RBAC kuralıdır. Bunu birazdan göreceğiz.
Soru: SCC'yi kime veririz, insana mı yoksa ServiceAccount'a mı? Neden? Beklenen: SA'ya; Deployment Pod'larını ReplicaSet denetleyicisi SA ile oluşturur.
:::

## 40. Pod isteği ve SCC aralığı: kabul sırasında karşılaştırılır
<!-- type: diagram -->

- Pod securityContext alanları
- runAsUser · runAsNonRoot
- runAsGroup · fsGroup
- capabilities (ekle / çıkar)
- allowPrivilegeEscalation
- privileged · readOnlyRootFilesystem
- seccompProfile · seLinuxOptions
- SCC neleri denetler
- Kullanıcı kimliği (strateji)
- SELinux bağlamı
- Eklenebilir yetenekler
- İzin verilen volume türleri
- Host ağı, PID, IPC, dizinler
- Ayrıcalıklı container, seccomp
- aralık + varsayılan
- MustRunAsRange · MustRunAsNonRoot · RunAsAny

**Ana mesaj:** SCC izin verilen değer aralığını tanımlar ve gerekirse Pod'a varsayılan değer yazar (mutasyon).

::: notes
Süre: 3 dk.
Solda Pod'un securityContext alanları: runAsUser, runAsNonRoot, runAsGroup, fsGroup, yetenekler, allowPrivilegeEscalation, privileged, readOnlyRootFilesystem, seccomp, seLinux. SCC bu alanların izin verilen değer aralığını tanımlar ve gerekirse Pod'a varsayılan değer yazar; bu mutasyondur.
Sağda SCC'nin denetlediği şeyler: kullanıcı kimliği stratejisi, MustRunAsRange, MustRunAsNonRoot ya da RunAsAny; SELinux bağlamı; eklenebilir yetenekler; izin verilen volume türleri; host ağı, PID ve IPC ile host dizinleri; ayrıcalıklı container; seccomp profilleri.
Namespace UID aralığı: her projeye openshift.io/sa.scc.uid-range annotation'ıyla bir aralık atanır, ör. 1000700000 bölü 10000; restricted-v2 Pod'a bu aralıktan bir UID yazar. Image'ın USER satırı yok sayılır; M07'de gördüğünüz rastgele UID budur.
Soru: Rastgele UID neden bir image'ın USER satırını yok sayar? Beklenen: restricted-v2 aralıktan UID yazar.
:::

## 41. Varsayılan SCC'ler: restricted-v2 kapıdaki bekçi
<!-- type: table -->

- SCC
- Özet
- Kime açık
- restricted-v2
- Aralıktan UID, yetenekler düşer, seccomp runtime/default
- system:authenticated (CRB)
- restricted-v3
- Ek olarak hostUsers: false ister
- nonroot-v2
- Root dışında herhangi bir UID
- RBAC use ile
- anyuid
- Root dahil herhangi bir UID; öncelik 10
- cluster-admins; RBAC use ile
- hostnetwork-v2
- Host ağına erişim
- privileged
- Her şeye izin verir; yalnızca platform
- Bu kursta hiçbir labda verilmez

**Ana mesaj:** SCC insana değil, iş yükünün ServiceAccount'una verilir; privileged hiçbir labda verilmez.

::: notes
Süre: 3 dk.
Varsayılan SCC'ler; tam liste oc get scc. restricted-v2 kimliği doğrulanmış kullanıcılar ve ServiceAccount'lar için varsayılan: projenin UID aralığından rastgele UID, bütün yetenekler düşer, allowPrivilegeEscalation false, seccomp runtime/default. SCC'nin groups alanı boştur; erişimi system:openshift:scc:restricted-v2 ClusterRoleBinding'i system:authenticated grubuna verir. Yani sıradan Pod'lar restricted-v2 alır, RBAC yoluyla.
restricted-v3 benzeridir ve hostUsers false ister; hostUsers false yazmayan Pod restricted-v2 alır. nonroot-v2 root dışında herhangi bir UID. anyuid root dahil herhangi bir UID, öncelik 10, cluster-admins grubuna açık. hostnetwork-v2, privileged yalnızca platform bileşenleri için; bu kursta hiçbir labda verilmez.
restricted-v3 ve nested-container 4.22 ve 5.0'ın ikisinde de varsayılan SCC'dir, kaynaktan kapatıldı. Her varsayılan SCC için kurulum system:openshift:scc:ad adlı bir ClusterRole oluşturur; RBAC use yolu bu rollere dayanır. Varsayılan SCC'leri düzenlemeyin ya da silmeyin: CVO yeniden oluşturur.
Soru: Sıradan bir kullanıcının Pod'u neden restricted-v2 alır? Beklenen: system:authenticated'a bağlı ClusterRoleBinding.
:::

## 42. SCC seçimi: kabul denetleyicisi ilk uygun SCC'yi bulur
<!-- type: diagram -->

- Pod isteği
- kullanıcı + ServiceAccount
- Erişebildiği SCC'ler
- RBAC use ile toplanır
- Sırala
- öncelik → kısıtlı → ad
- İlk doğrulayan?
- Evet: Kabul · annotation openshift.io/scc
- Hayır: Ret · unable to validate against any security context constraint
- İki ayrıntı
- restricted-v2: SCC.groups boş; erişim system:openshift:scc:restricted-v2 ClusterRoleBinding'i ile system:authenticated'a gelir.
- kubeadmin ile doğrudan oluşturulan Pod anyuid alabilir: SCC'yi geliştirici kimliğiyle ya da Deployment üzerinden sınayın.

**Ana mesaj:** Deployment Pod'larını ReplicaSet oluşturur: pratikte SA'nın SCC erişimi belirleyicidir.

::: notes
Süre: 4 dk.
SCC karar akışı. Pod oluşturulurken kabul denetleyicisi, Pod'u oluşturan kullanıcının ve Pod'un ServiceAccount'unun erişebildiği SCC'leri toplar ve sıralar: önce öncelik, yüksek önce, sonra en kısıtlıdan en serbeste, sonra ada göre. Pod'u değiştirmeden ya da izin verilen mutasyonla doğrulayan ilk SCC seçilir ve Pod'a openshift.io/scc annotation'ı yazılır. Hiçbiri uymazsa Pod reddedilir: unable to validate against any security context constraint.
Deployment ile oluşturulan Pod'ları ReplicaSet denetleyicisi oluşturduğu için pratikte SA'nın SCC erişimi belirleyicidir; ret ReplicaSet'in olaylarında görünür.
Not: cluster-admin'in bütün SCC'lere erişimi vardır ve belgeye göre cluster yöneticisine verilen anyuid önceliklendirilir. Bu yüzden kubeadmin ile doğrudan oluşturulan Pod, sıradan kullanıcınınkinden farklı bir SCC alabilir. SCC davranışını geliştirici kimliğiyle ya da Deployment üzerinden sınayın.
Soru: Deployment oluştu ama Pod yok; ekranda neden hata görmedik? Beklenen: Pod'u ReplicaSet oluşturuyor, ret onun olaylarında.
:::

## 43. SCC'yi use fiiliyle verin; add-scc-to-user'da -n unutmayın
<!-- type: diagram -->

- Tercih edilen: RBAC use fiili
- oc create role use-scc-anyuid --verb=use --resource=scc --resource-name=anyuid
- Rol + SA'ya RoleBinding: yetki yalnızca o projede ve o SA'da kalır; YAML olarak Git'e girer.
- Kısa yol: oc adm policy
- oc adm policy add-scc-to-user anyuid -z SA -n PROJE
- -n verilirse RoleBinding; verilmezse ClusterRoleBinding: beklenenden geniş kapsam.
- Teşhis: bu Pod'u bu SA hangi SCC ile oluşturabilir?
- oc adm policy scc-subject-review -u system:serviceaccount:NS:SA -f pod.yaml
- -u olmadan soru sizin adınıza sorulur; cluster-admin için yanıt anyuid olur ve iş yükü hakkında bir şey söylemez.

**Ana mesaj:** Belgeye göre proje yöneticileri bile bir SCC'ye erişim veremez; bu cluster-admin'in işidir.

::: notes
Süre: 3 dk.
SCC insana değil iş yükünün ServiceAccount'una verilir; iki yol. Birincisi, tercih edilen: RBAC use fiili. oc create role use-scc-anyuid, verb use, resource scc, resource-name anyuid, ve bu rolü SA'ya bağlayan RoleBinding. Yetki yalnızca o projede ve yalnızca o SA'da kalır, YAML olarak Git'e girer.
İkincisi oc adm policy add-scc-to-user anyuid -z SA -n PROJE. oc kaynak koduna göre system:openshift:scc:anyuid adlı ClusterRole'ü yoksa oluşturur ve -n açıkça verildiyse RoleBinding, verilmediyse bir ClusterRoleBinding kurar. n'yi unutmak SCC'yi beklenenden geniş kapsamda verir; bu bölümün sık hatası.
Teşhis komutu: oc adm policy scc-subject-review, u system:serviceaccount, proje, SA, f pod.yaml. scc-subject-review'un z bayrağı SA kimliğini tam kurmaz, oc subject_review.go'ya göre; SA için u yazın. u olmadan soru sizin adınıza sorulur; cluster-admin için yanıt çoğu zaman anyuid olur.
Soru: Proje admin'i SCC verebilir mi? Beklenen: hayır, cluster-admin işi; yükseltme engeli.
:::

## 44. Root isteyen image: karar sırası üç basamaktır
<!-- type: ladder -->

*Düzeltilemiyorsa (üçüncü taraf, eski uygulama) ikinci basamak; üçüncüsü asla.*

- 3 · ASLA
- default SA'ya anyuid ya da privileged
- Projedeki her iş yükü root çalışabilir; privileged bu kursta verilmez.
- 2 · DAR ÇÖZÜM
- Özel SA + en dar SCC
- nonroot-v2 yetmiyorsa anyuid; use fiiliyle, yalnızca o projede ve o SA'da.
- 1 · EN İYİ ÇÖZÜM
- Image'ı düzeltin
- Dosya izinlerini grup 0'a verin; rastgele UID ile çalışır (M07, M08).

**Ana mesaj:** Önce image, sonra dar SCC; kolay görünen kısa yol bütün projeyi root'a açar.

::: notes
Süre: 3 dk.
Root isteyen image için karar sırası, merdivenin tabanından tepesine doğru okuyun ve üç basamak. Bir: image'ı düzeltin. Rastgele UID ile çalışacak şekilde dosya izinlerini grup 0'a verin; M07 ve M08'de gördüğünüz yöntem. En iyi ve kalıcı çözüm.
İki: düzeltilemiyorsa, üçüncü taraf ya da eski uygulama için, özel bir SA oluşturun ve yalnızca ona, yalnızca o projede, gereken en dar SCC'yi, nonroot-v2 yetmiyorsa anyuid, RBAC use ile verin.
Üç: asla default SA'ya anyuid vermek, çünkü projedeki her iş yükü root çalışabilir hale gelir; ya da privileged vermek. Uygulama SA'sına privileged vermek bölüm 7'de yapmayın listesinde.
Soru: Bir tedarikçi image'ı root istiyor ve değiştiremiyoruz; hangi basamakla başlarsınız? Beklenen: özel SA ve use fiilli dar rol.
:::

## 45. PSA: SCC engeller, PSA uyarır; etiket eşitleyici ikisini hizalar
<!-- type: diagram -->

- enforce
- …/enforce
- Uymayan Pod'u reddeder
- audit
- …/audit
- Denetim kaydı yazar
- warn
- …/warn
- Kullanıcıya uyarı gösterir
- Profiller: privileged · baseline · restricted
- Cluster geneli
- enforce privileged · warn, audit restricted
- Etiket eşitleyici
- SA'lar → en ayrıcalıklı profil
- LAB-10-04'te gözlem: SA'ya anyuid verince namespace'in warn ve audit etiketleri restricted'dan baseline'a döner.
- Eşitleme kullanıcıların değil, yalnızca namespace içindeki SA'ların yetkilerine bakar; security.openshift.io/scc.podSecurityLabelSync ile kapatılabilir.

**Ana mesaj:** OpenShift'te asıl engelleyici SCC'dir; PSA bu yapılandırmada uyarı ve denetim kaydı üretir.

::: notes
Süre: 2 dk.
Pod Security Admission Kubernetes'in yerleşik denetimi ve namespace etiketleriyle çalışır. Üç mod: enforce uymayan Pod'u reddeder; audit denetim kaydı yazar; warn kullanıcıya uyarı gösterir. Üç profil: privileged, baseline, restricted.
OpenShift düzeni: cluster genelinde privileged profili enforce, restricted profili warn ve audit için kullanılır. Namespace düzeyinde enforce eşitlemesini açan OpenShiftPodSecurityAdmission özelliği varsayılan özellik kümesinde kapalıdır, kaynaktan kapatıldı, 4.22 ve 5.0. Yani asıl engelleyici SCC'dir.
Etiket eşitleyici her namespace'teki ServiceAccount'ların hangi SCC'leri kullanabildiğine bakar, bunları PSA profillerine çevirir ve warn ile audit etiketlerini namespace'teki en ayrıcalıklı profile ayarlar. Eşitleme kullanıcıların yetkilerini değil yalnızca SA'ların yetkilerini dikkate alır; podSecurityLabelSync etiketiyle kapatılabilir; default, kube-public, kube-system gibi sistem namespace'leri eşitlenmez. anyuid'in hangi profile eşlendiği, yani beklenen yeni değer, doğrulanmalı. Ayrıntı M33-A'da.
Soru: SCC ile PSA arasındaki fark nedir? Beklenen: SCC bu kurulumda engeller, PSA uyarır ve kaydeder.
:::

## 46. Demo D3: root isteyen image, kötü ve iyi çözüm (8 dk)
<!-- type: flow -->

*Aynı image iki yoldan çalışır; fark, yetkinin kime ve ne kadar verildiği.*

- oc get pods
- 1 · Deployment var, Pod yok
- Root isteyen uygulama; Pod oluşmaz.
- FailedCreate
- 2 · Neden: olaylar
- FailedCreate: hiçbir SCC bu Pod'u doğrulamadı.
- subject-review
- 3 · Teşhis
- default SA için: ALLOWED BY none.
- DO NOT RUN
- 4 · Kötü çözüm
- default'a anyuid: yalnızca gösterin.
- scc annotation
- 5 · İyi çözüm
- Özel SA + use rolü; Pod anyuid alır.

**Ana mesaj:** Yetki yalnızca bu projede, yalnızca bu SA'da: YAML olarak Git'e girer, denetlenir.

::: notes
Süre: 8 dk.
Eğitmen demosu D3, sekiz dakika. Risk: kötü çözüm yalnızca gösterilir, çalıştırılmaz. Örnek çıktılar provadan önce gerçek çıktıyla değiştirilecek; ret iletisinin tam metni doğrulanmadı.
Sırayla: yeni proje m10-demo-d3; legacy-root-app Deployment'ını uygulayın; oc get pods No resources found döner. Neden ekranda hata görmedik? Pod'u ben değil ReplicaSet denetleyicisi oluşturuyor; ret onun olaylarında: oc get events field-selector reason=FailedCreate. İleti: hiçbir SCC bu Pod'u doğrulamadı; restricted-v2, sıfır numaralı UID'yi aralık dışı buldu. Sonra scc-subject-review, u system:serviceaccount, m10-demo-d3, default; sonuç none.
Kötü çözüm: add-scc-to-user anyuid, z default, n m10-demo-d3; yalnızca gösterin, çalıştırmayın. Söyleyin: çalışır ama projedeki her iş yükü root olabilir; ve n'yi unutursanız oc ClusterRoleBinding kurar.
İyi çözüm: oc create sa legacy-app; role-use-anyuid.yaml'ı sed ile namespace değiştirerek uygulayın; oc set serviceaccount; rollout status; Pod'un SA'sı legacy-app ve SCC'si anyuid, log running as uid=0. En iyi çözümün image'ı düzeltmek olduğunu hatırlatın. Temizlik: oc delete project m10-demo-d3.
Soru: SCC'yi kime veririz, insana mı, ServiceAccount'a mı? Neden?
:::

## 47. LAB-10-04 — ServiceAccount, Token ve SCC
<!-- type: lab -->

- LAB-10-04
- ServiceAccount, Token ve SCC
- Süre
- 45 dk
- Ortam
- ENV-01 OpenShift Local
- Yetki
- cluster-admin · iş yükü developer
- Tür
- Rehberli · SCC kısmı atlanamaz
- Bu labda
- SA kurun, dar rol bağlayın, kısa ömürlü token alın (Bölüm A)
- Pod içinden kendi kimliğiyle API'ye çağrı; 403'ü okuyun
- SCC'leri okuyun; root isteyen uygulamayı default ile dağıtın (Bölüm B)
- scc-subject-review -u ile hangi SCC gerekir
- Ayrı SA + use fiilli Role; Pod anyuid alır
- PSA etiketleri; add-scc-to-user ne üretir; token süresi doldu mu
- Başarı ölçütü: Token ekrana basılmadı; SCC yalnızca özel SA'da ve yalnızca bu projede; default SA temiz; ClusterRoleBinding kalmadı.

**Ana mesaj:** Token ekrana basılmadı; SCC yalnızca özel SA'da ve yalnızca bu projede; default SA temiz; ClusterRoleBinding kalmadı.

::: notes
Süre: 45 dk lab.
Lab dosyası: labs/LAB-10-04-serviceaccounts-and-scc.md. Bölüm A (SA, token) ve Bölüm B (root isteyen uygulama ve SCC). SCC kısmı atlanamaz. Token süresinin dolmasını, en az 11 dakika, beklerken PSA etiketlerini okutun ve SCC ile PSA ilişkisini anlatın.
Paylaşımlı sınıf varyantı: öğrenci SA'yı, token'ı ve reddi kendi projesinde yapar; SCC bağını yetki yükseltme engeli nedeniyle yalnızca eğitmen verir; Adım 11 yalnızca demo.
Sık hatalar: SCC'yi kullanıcıya verip Pod'un SA ile çalıştığını unutmak; anyuid'i default SA'ya vermek; token'ı echo etmek. Temizlikte default SA'da anyuid ve ClusterRoleBinding kontrolü; eğitmen sınıf sonunda system:openshift:scc:anyuid ClusterRoleBinding'inde öğrenci SA'sı kalmadığını denetler.
Soru: Pod'un hangi SA ile çalıştığını hangi jsonpath ile görürsünüz?
:::

## 48. Gün 1 özeti: kim, ne yapabilir, hangi ayrıcalık
<!-- type: stack -->

- Kim
- User · Identity · Group · HTPasswd · SA token
- Ne yapabilir
- Role · ClusterRole · bağlar · can-i · who-can
- Hangi ayrıcalık
- restricted-v2 · use fiili · anyuid · PSA
- Kanıt
- --as · gerçek giriş · scc-subject-review
- Hatırlatma
- Atlanamaz
- htpasswd -c asla · edit Secret okur · SCC SA'ya verilir · token ekrana basılmaz
- Hızlı test
- 403 → bağ ve rol · Pod yok → oc describe rs · yayılım → oc get co authentication

**Ana mesaj:** Gün 1'in tek cümlesi: her yetki bir gruba, bir projeye ve bir kanıta bağlıdır.

::: notes
Süre: 4 dk.
Gün 1'i dört katmanda toplayalım. Kim: User, Identity, Group, HTPasswd döngüsü ve ServiceAccount token'ı. Ne yapabilir: Role, ClusterRole ve bağlar, can-i ve who-can. Hangi ayrıcalık: restricted-v2, use fiili, anyuid ve PSA. Kanıt: as, gerçek giriş ve scc-subject-review.
Sağdaki kartlar sık hatalar: htpasswd -c asla; edit Secret okur; SCC SA'ya verilir; token ekrana basılmaz. Hızlı testler: 403 ise bağ ve rol; Deployment var Pod yok ise oc describe rs; giriş yoksa authentication yayılımı.
Öğrencilerin LAB-10-04 son durumunu kontrol edin: default SA'da anyuid olmamalı. Sınıfa iki soru sorun, cevapların oturduğunu görün.
Soru: Bugünkü üç katmandan hangisinin belirtisini en kolay yanlış yorumlarsınız?
:::

## 49. Gün sonu 1: temizlik, ama kullanıcılar ve gruplar kalır
<!-- type: flow -->

*Gruplar ve kullanıcılar kalır: gün 2'nin bütün lablarına dayanıyor.*

- grep m10-
- 1 · Projeleri silin
- m10-oc, m10-a-dev, m10-a-prod, m10-sa-scc.
- get clusterroles -l course=m10
- 2 · Kurs nesneleri
- course=m10 etiketli cluster rolü ve bağı kalmamalı.
- unset M10_PW TOKEN
- 3 · Sırları unutun
- Parola ve token değişkenlerini kabuktan silin.
- TERMINATED
- 4 · crc stop, VM durdur
- Önce crc stop, sonra VM; durum TERMINATED olmalı.

**Ana mesaj:** Silmeden önce oc whoami ve oc project -q; VM açık kaldıkça ücretlidir.

::: notes
Süre: 4 dk.
Gün sonu disiplini. Öğrenci kontrol listesi: kubeadmin ile giriş; 1. günün projeleri m10-oc, m10-a-dev, m10-a-prod ve m10-sa-scc silinmiş olmalı; course=m10 etiketli cluster rolü ve bağı kalmamalı, bu LAB-10-03 temizliğidir. Gruplar kalmalı: ertesi gün kullanılır. Kabuktan unset M10_PW TOKEN ile parola ve token değişkenleri silinir. Sonra crc stop, sonra VM durdurma ve durumun TERMINATED olduğunu doğrulayın; her öğrenciden sözlü teyit alın.
Maliyet: VM açık kaldıkça ücretlidir; bu materyal fiyat vermez. Sıra kritik: önce crc stop.
Önemli: bu gün lab kullanıcıları ve gruplar silinmez, tam sıfırlama gün 2'nin sonunda yapılır. Instance'ı yeniden kurarsanız LAB-10-02 Adım 3-7'yi hızlıca tekrarlamanız gerekir.
Soru: VM'i durdurmadan önce neden crc stop çalıştırıyoruz?
:::

## 50. Yarına hazırlık: üç kontrol ve bir söz
<!-- type: cards -->

- Instance 20 dk önce
- VM ve crc start ders başlamadan 20 dakika önce açılır.
- Gruplar duruyor mu?
- oc get groups -l course=m10 dört grup göstermeli.
- Operator'lar kararlı
- oc get co çıktısında True False False; yayılım bitmeli.

**Ana mesaj:** Yarın: kota ve LimitRange, proje şablonu, yerleşim ve NaaS challenge.

::: notes
Süre: 2 dk.
Yarın için üç kontrol. Instance'ı ders başlamadan en az 20 dakika önce başlatın. Gruplar duruyor mu: oc get groups -l course=m10, dört grup. Operator'lar kararlı mı: oc get co. Gruplar yoksa, instance yeniden kurulduysa, LAB-10-02 Adım 3-7'yi tekrarlayacağız.
Yarın gündemi: kota ve LimitRange, ClusterResourceQuota, proje şablonu ve self-provisioner'ı sınırlamak, Pod yerleşimi, sonra NaaS v1 challenge ve tam sıfırlama. Her öğrenciye ödev yok; yalnızca dinlenin.
Soru: Yarın en çok neyi merak ediyorsunuz: şablon mu, kota mı?
:::

## 51. Gün 2: zincirin ikinci yarısı, sınırdan şablona
<!-- type: diagram -->

*Dün kim, yetki ve ayrıcalık tamamlandı; bugün ne kadar, hazır proje ve nereye.*

- 1 · Kim?
- Kimlik
- 2 · Ne yapabilir?
- Yetki
- 3 · Hangi ayrıcalık?
- Ayrıcalık
- 4 · Ne kadar?
- Sınır
- 5 · Nereye?
- Yerleşim
- 6 · Yeni projede hazır?
- Şablon
- S6 · Kota ve LimitRange · LAB-10-05
- S7 · Proje şablonu · LAB-10-06
- S8 · Pod yerleşimi · LAB-10-07
- S9 · NaaS v1 · LAB-10-08
- Gün 1 bitti: kim, ne yapabilir ve hangi ayrıcalık kanıtlandı; kullanıcılar ve gruplar duruyor.

**Ana mesaj:** Bugünün çıktısı: Namespace-as-a-Service v1, kabul kontrolüyle kanıtlanmış.

::: notes
Süre: 4 dk.
Gün 2'ye hoş geldiniz. Omurgayı yeniden çiziyoruz: ilk üç halka dün kanıtlandı; bugün üç halka daha: ne kadar, yeni projede hazır ve nereye. Öğretim sırası: kota, şablon, yerleşim, sonra hepsini birleştiren NaaS challenge.
Bugünün haritası dört kutuda: S6 kota ve LimitRange ile LAB-10-05; S7 proje şablonu ve self-provisioner ile LAB-10-06; S8 Pod yerleşimi ile LAB-10-07; S9 NaaS v1 ile LAB-10-08. Gün sonunda tam sıfırlama sınıfça birlikte yapılır; ödeve kaydırılmaz.
Dünün kullanıcıları ve grupları bugün de lazım; birazdan kontrol edeceğiz.
Soru: Dünden aklınızda en çok kalan tek şey ne, bir cümleyle?
:::

## 52. Gün 2 ön kontrolü: gruplar duruyor mu, cluster kararlı mı?
<!-- type: flow -->

*Gruplar yoksa (instance yeniden kurulduysa) LAB-10-02 Adım 3-7'yi hızlıca tekrarlayacağız.*

- oc whoami
- 1 · Kimlik
- Hâlâ kubeadmin ile girişlisiniz.
- get groups -l course=m10
- 2 · Gruplar
- Dört grup görünmeli: auditors, team-a-dev, -leads, -ops.
- oc get co
- 3 · Sağlık
- Operator'lar True False False; yayılım bitmiş.

**Ana mesaj:** Temiz başlangıç: dünden kalan proje ve cluster nesnesi olmamalı.

::: notes
Süre: 3 dk.
Gün 2 ön kontrolü, üç dakika. oc whoami kubeadmin; oc get groups etiketli course=m10 dört grup göstermeli: auditors, team-a-dev, team-a-leads ve team-a-ops. oc get co kararlı olmalı.
Gruplar yoksa, yani instance yeniden kurulduysa ya da gün arasında silindiyse, LAB-10-02 Adım 3-7'yi hızlıca tekrarlatın; seed-users betiği yazıldığında onu kullanırsınız, henüz yok. Dünden kalan proje ya da course=m10 etiketli cluster nesnesi varsa şimdi temizletin.
Soru: Kimin grup listesi boş ya da eksik?
:::

## 53. Açılış sorusu: projede kota var, LimitRange yok. Ne olur?
<!-- type: diagram -->

*Önce kendiniz tahmin edin; cevabı kota bölümünde göreceğiz.*

- A · Pod oluşur
- Kota yalnızca sayar; değer yazmayan Pod yine de çalışır.
- B · Pod reddedilir
- Kota sayamadığı bir şeye izin vermez.
- C · Pod Pending kalır
- Zamanlayıcı yer bulamaz, event'te neden yazar.

**Ana mesaj:** Tahmininizi yazın: bu slayttaki seçeneklerden hangisi, neden?

::: notes
Süre: 3 dk.
Tekrar sorusu; cevabı vermeyin. Üç seçenek: A Pod oluşur; B Pod reddedilir; C Pod Pending kalır. Elle oy alın, sonra bir iki öğrenciye nedenini söyletin.
Cevap B ve gerekçe bölüm 5.11'de: projede requests.cpu gibi bir hesaplama kotası varsa kaynak değeri yazmayan Pod reddedilir, çünkü kota sayamayacağı bir şeye izin veremez. Hata iletisi must specify ile başlar. LimitRange varsayılanları bu boşluğu doldurur.
Önce tahmin ettirmek öğrenmeyi pekiştirir; LAB-10-05 Adım 2'de herkes bu hatayı kendi ekranında görecek ve Adım 3'te çözecek.
Soru: Hangi seçeneği seçtiniz ve neden?
:::

## 54. Ne kadar tüketebilir?
<!-- type: section -->

- BÖLÜM 04
- Kota toplamı sınırlar, LimitRange tek container'ı; ikisi birlikte anlamlıdır.
- ResourceQuota ve LimitRange
- Kota var, LimitRange yok: klasik tuzak
- İki belirti: ekranda ve ReplicaSet'te
- ClusterResourceQuota: ekip toplamı
- Kanıt: LAB-10-05

::: notes
Süre: 1 dk.
Zincirin dördüncü halkası: ne kadar tüketebilir. Beş madde: kota ve LimitRange'in farkı; kota var LimitRange yok tuzağı; iki belirti, bir doğrudan Pod'da ekranda, bir Deployment'ta ReplicaSet'in olaylarında; ClusterResourceQuota ve ekip toplamı. LAB-10-05 hepsini gösterir.
Dikkat: Deployment başarıyla oluşur ama Pod gelmezse ilk soru nereye bakacağınızdır; cevap ReplicaSet olayları.
Soru: Ekibin iki projesi var; her projeye ayrı kota koymak ekibin toplamını sınırlar mı?
:::

## 55. ResourceQuota projeyi, LimitRange tek container'ı sınırlar
<!-- type: compare -->

*Kotayı yalnızca cluster yöneticisi değiştirebilir; proje admin'i bile değiştiremez.*

- ResourceQuota · toplam
- Hesaplama
- requests.cpu, requests.memory, limits.*
- Nesne sayısı
- pods, services, secrets, count/deployments.apps
- Depolama
- requests.storage, sınıf bazında
- Kapsam
- Terminating, BestEffort, PriorityClass
- LimitRange · tek container
- defaultRequest
- Değer yazmayana varsayılan istek
- default
- Varsayılan sınır
- min ve max
- En küçük ve en büyük değer
- Oran
- maxLimitRequestRatio: sınır/istek
- ve

**Ana mesaj:** Kota projenin toplamını, LimitRange her container'ın makul değerini belirler.

::: notes
Süre: 3 dk.
ResourceQuota bir projenin toplam tüketimine üst sınır koyar: hesaplama, nesne sayısı, depolama; ve kapsamlar: Terminating ya da NotTerminating, BestEffort ya da NotBestEffort, PriorityClass için scopeSelector, yani kotayı yalnızca belirli Pod türlerine uygular.
LimitRange tek bir container, Pod ya da PVC için kurallar koyar: varsayılan istek, varsayılan sınır, en küçük, en büyük ve sınır istek oranı. Kotayı yalnızca cluster yöneticisi değiştirebilir; proje admin'i bile değiştiremez, bunu RBAC bölümünde de gördük.
oc describe quota her kaynak için Used ve Hard değerlerini yan yana gösterir; oc describe limitrange kuralları.
Soru: Tek bir container'ın 4 CPU istemesini hangi nesne engeller? Beklenen: LimitRange max.
:::

## 56. Kota var, LimitRange yok: Pod neden reddedilir?
<!-- type: flow -->

*Kotası olup LimitRange'i olmayan projede "Pod oluşmuyor" şikâyeti klasik bir sorundur.*

- ResourceQuota
- 1 · Kota koyun
- Projede requests.cpu gibi hesaplama kotası var.
- resources: yok
- 2 · Değersiz Pod
- Pod istek ve sınır yazmadı.
- must specify limits.cpu
- 3 · Ret
- Kota sayamayacağı bir şeye izin vermez: must specify.
- LimitRange default
- 4 · LimitRange çözer
- Varsayılan istek ve sınır kabulde eklenir; kota sayar.

**Ana mesaj:** Önce hata iletisini görün (Adım 2), sonra LimitRange ile çözün (Adım 3).

::: notes
Süre: 3 dk.
İkisi birlikte anlamlı. Projede requests.cpu gibi bir hesaplama kotası varsa, kaynak değeri yazmayan Pod reddedilir: kota sayamayacağı bir şeye izin veremez. Hata iletisi must specify limits.cpu gibi. LimitRange varsayılanları bu boşluğu doldurur: değer yazmayan container'lara kabul sırasında varsayılan istek ve sınır eklenir, böylece kota onları sayabilir.
Dikkat: LimitRange admission'da mutasyon yapar; yani Pod'un son hali, yazdığınızdan farklı olabilir. Kotası olup LimitRange'i olmayan bir projede Pod oluşmuyor şikâyeti klasik bir sorundur ve LAB-10-05 Adım 2 bunu bilerek yaşatır, Adım 3 çözer.
Açılış sorusunun cevabı: B, Pod reddedilir.
Soru: Hata ekranınıza mı geldi, yoksa bir olaya mı yazıldı? Beklenen: Pod doğrudan oluşturulduysa ekranınıza.
:::

## 57. Kota aşımı iki yerde görünür: ekranda ya da ReplicaSet'te
<!-- type: compare -->

*Klasik şikâyet: "Deployment var, Pod yok." İlk bakılacak yer ReplicaSet'in olaylarıdır.*

- Pod'u siz oluşturdunuz
- oc run, oc create -f pod.yaml
- İsteği kabul denetimi doğrudan reddeder
- Hata ekranınıza gelir
- forbidden: exceeded quota …
- Teşhis kolay
- İleti kota adını ve değerleri söyler
- Pod hiç oluşmaz
- Nesne yaratılmadan reddedilir
- Pod'u Deployment oluşturdu
- ReplicaSet denetleyicisi
- İsteği Deployment değil ReplicaSet yapar
- Ekranda hata yok
- oc apply başarılı; kopya sayısı tutmaz
- FailedCreate olayı
- oc describe rs ya da reason=FailedCreate
- Sessiz hata
- Olay Pod'da değil ReplicaSet'te
- vs

**Ana mesaj:** Deployment Available değilse olayı Pod'da değil ReplicaSet'te arayın.

::: notes
Süre: 3 dk.
Kota aşımının iki belirtisi. Pod'u doğrudan oluşturursanız, oc run ya da oc create dash f pod.yaml, kabul denetimi isteği reddeder ve hata ekranınıza gelir: forbidden: exceeded quota. Pod'u bir Deployment oluşturuyorsa isteği ReplicaSet denetleyicisi yapar; ret ReplicaSet'in olaylarına, FailedCreate olarak yazılır. Deployment oc apply ile başarıyla oluşur ama istenen kopya sayısına ulaşmaz.
Teşhis: oc describe rs dash l app eşittir ad, ya da oc get events field-selector reason eşittir FailedCreate. Bu hata D3'te SCC reddinde de karşımıza çıkmıştı: aynı yer, ReplicaSet olayları.
Sık hata: öğrenci olayı Pod'da arar ve event yok der. LAB-10-05 Adım 4 bu sessiz hatayı yaşatır.
Soru: Deployment Available değilse ilk hangi nesnenin olaylarına bakarsınız?
:::

## 58. Kota katmanları: ekip, proje ve container
<!-- type: diagram -->

- ClusterResourceQuota m10-team-a · team=a · pods 8 · requests.cpu 1500m
- ResourceQuota m10-quota-a · pods 6 · cpu 1
- LimitRange
- varsayılan 100m / 250m · en çok 500m
- Pod
- 4 Pod: proje kotası (6) yeter.
- ResourceQuota m10-quota-b · pods 6 · cpu 1
- 4 Pod daha: toplam 8; dokuzuncu Pod ekip kotasında reddedilir.

**Ana mesaj:** Bir Pod'un oluşabilmesi için hem proje kotasına hem ekip kotasına sığması gerekir.

::: notes
Süre: 4 dk.
Kota katmanları; tahtaya iç içe kutular çizin. En dışta ClusterResourceQuota, ekibin birden çok projesinin toplamı: LAB-10-05 senaryosunda en fazla 8 Pod ve 1500m CPU isteği. İçinde iki proje, her birinde ResourceQuota, en fazla 6 Pod ve 1 CPU. Her projede LimitRange: varsayılan 100m istek ve 250m sınır, en fazla 500m. En içte Pod'lar.
Bir Pod'un oluşabilmesi için hem proje kotasına hem cluster kotasına sığması gerekir. LAB-10-05'te iki projenin toplamı ekip kotasını aşınca dokuzuncu Pod'un reddedildiğini görürsünüz. Proje kotası tek başına ekibin toplamını sınırlamaz: bir ekibin iki projesi varsa kotalar toplanır, yani 6 artı 6, ama ekip sınırı 8.
Sayılar lab senaryosundan; gerçek değerler ekip ihtiyacına göre belirlenir ve kapasite planlamasının girdisidir, M32'de.
Soru: Ekip kotası neden proje kotalarının toplamından küçük olmalı? Beklenen: yoksa hiç devreye girmez.
:::

## 59. ClusterResourceQuota: seçici ve proje içinden yansıma
<!-- type: cards -->

- Etiket seçici
- team=a etiketini taşıyan bütün projeleri seçer. Etiketi cluster-admin koyar, kiracı kendini çıkaramaz.
- Annotation seçici
- requester annotation'ı: bir kullanıcının açtığı bütün projeleri seçer; kullanıcı başına toplam.
- Proje içi yansıma
- Salt okunur yansıma nesnesi: kiracı kendi projesine düşen payı buradan okur.

**Ana mesaj:** Proje admin'i namespace etiketini değiştiremez: seçiciyi kiracı değil platform ekibi yönetir.

::: notes
Süre: 3 dk.
ClusterResourceQuota bir seçiciyle eşleşen bütün projelerin toplam tüketimine sınır koyar. İki seçici. Etiket: project-label-selector team eşittir a; etiketi taşıyan bütün projeler; etiketi kimin koyabildiği önemli: proje admin'i namespace etiketlerini değiştiremez, yani kiracı kendini kotadan çıkaramaz. Annotation: project-annotation-selector openshift.io/requester eşittir kullanıcı; kullanıcının açtığı bütün projeler, kullanıcı başına toplam.
AppliedClusterResourceQuota: proje içinden görülen salt okunur yansıma; proje kullanıcısı cluster kotasını doğrudan göremese de kendi projesine düşen payı buradan okur: oc describe appliedclusterresourcequota.
LAB-10-05'in ClusterResourceQuota adımı zaman daralırsa demo olur; paylaşımlı sınıfta zaten eğitmen demosudur.
Soru: Kiracı kendi kotasından kurtulmak için neyi değiştirmeye çalışır? Beklenen: namespace etiketi; bunu yapamaz.
:::

## 60. Kota neyi sayar? Dört kategori
<!-- type: board -->

*Kota yalnızca belirli Pod türlerine uygulanabilir: kapsam, kotayı daraltır.*

- Hesaplama
- CPU ve bellek
- requests.cpu
- requests.memory
- limits.cpu
- limits.memory
- Nesne sayısı
- adet
- pods
- services
- secrets · configmaps
- count/deployments.apps
- Depolama
- PVC
- requests.storage
- persistentvolumeclaims
- sınıf başına istek
- Kapsam
- scope
- Terminating · NotTerminating
- BestEffort · NotBestEffort
- PriorityClass (scopeSelector)

**Ana mesaj:** LAB-10-05'te yalnızca pods ve requests.cpu kullanılır; diğerleri başvuru için.

::: notes
Süre: 3 dk.
Kota neyi sayar. Dört kategori. Hesaplama: requests.cpu ve memory, limits.cpu ve memory. Nesne sayısı: pods, services, secrets, configmaps, count/deployments.apps gibi. Depolama: requests.storage, depolama sınıfı bazında istekler, PVC sayısı. Kapsam: Terminating ve NotTerminating, BestEffort ve NotBestEffort, PriorityClass için scopeSelector; kotayı yalnızca belirli Pod türlerine uygular.
PriorityClass kapsamlı kota, düşük öncelikli iş yüklerinin yüksek öncelikliyi kötüye kullanmasını sınırlar; ayrıntısı M32'de. LAB-10-05'te yalnızca pods ve requests.cpu kullanılır; kalanı başvuru için.
Soru: Job ve CronJob Pod'ları kotaya sayılır mı? Beklenen: evet, sıradan Pod'lar gibi.
:::

## 61. LAB-10-05 — ResourceQuota, LimitRange ve ClusterResourceQuota
<!-- type: lab -->

- LAB-10-05
- ResourceQuota, LimitRange ve ClusterResourceQuota
- Süre
- 35 dk
- Ortam
- ENV-01 · okuma ENV-00
- Yetki
- cluster-admin · deneme developer
- Tür
- Rehberli
- Bu labda
- Okuyarak başlayın: kota ve LimitRange (Adım 1)
- Kota tek başına: must specify hatası (Adım 2)
- LimitRange: varsayılanlar ve üst sınır (Adım 3)
- Kotayı doldurun: Deployment'ın sessiz hatası (Adım 4)
- İkinci proje (Adım 5)
- ClusterResourceQuota: dokuzuncu Pod reddedilir (Adım 6)
- Başarı ölçütü: must specify hatası görüldü ve LimitRange ile çözüldü; sessiz hata ReplicaSet olayında bulundu; ekip kotası dokuzuncu Pod'u reddetti.

**Ana mesaj:** must specify hatası görüldü ve LimitRange ile çözüldü; sessiz hata ReplicaSet olayında bulundu; ekip kotası dokuzuncu Pod'u reddetti.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-10-05-quotas-limitranges-clusterquota.md. Senaryo: ekip A'nın iki projesi var, m10-quota-a ve m10-quota-b; her proje en fazla 6 Pod ve 1 CPU, her container'ın makul varsayılanı olmalı, kimse 500m'den büyük sınır yazamamalı, ekip iki projede toplam 8 Pod'u geçmemeli.
Adım 2 bilerek hata verdirir; beklenen öğrenme anı. ClusterResourceQuota adımı zaman daralırsa demo. Sandbox'ta yalnızca okuma adımları. Paylaşımlı sınıfta eğitmen kotaları kurar, öğrenciler Adım 2-4'ü kendi projelerinde gerçek kimlikleriyle yapar.
Sık hatalar: kota koyup LimitRange koymamak (beklenen); Deployment Available değilken olayı Pod'da aramak. Temizlikte cluster kapsamlı kota nesneleri course=m10 etiketiyle gider.
Soru: Dokuzuncu Pod'un reddedildiğini hangi nesnenin olayında gördünüz?
:::

## 62. Yeni proje güvenli doğsun
<!-- type: section -->

- BÖLÜM 05
- Self-servis, herkes proje açabilir demek değil; açılan her proje güvenli varsayılanlarla doğar demektir.
- ProjectRequest ve proje şablonu
- Şablonu etkinleştirmek: dört adım
- Üç kritik gerçek
- self-provisioner'ı sınırlamak
- Kanıt: LAB-10-06

::: notes
Süre: 1 dk.
Zincirin son halkası: yeni projede hazır. Self-servis, herkes proje açabilir demek değil; açılan her proje güvenli varsayılanlarla doğar demektir. Beş madde: ProjectRequest ve şablon, şablonu etkinleştirmenin dört adımı, üç kritik gerçek, self-provisioner'ı sınırlamak, ve LAB-10-06 kanıt.
Uyarı: bu bölüm cluster'daki tek şablonu değiştirir; etkin şablondaki bir hata bütün oc new-project çağrılarını bozar. LAB-10-06 bu yüzden bloğun en riskli ve en değerli ikinci labıdır; kısaltılmaz ve geri alma adımı herkesle birlikte yapılır.
Soru: Yeni bir ekip geldiğinde ilk gün platform ekibi hangi altı şeyi elle kurardı?
:::

## 63. Proje şablonu montaj hattı: tek komut, hazır proje
<!-- type: diagram -->

- oc new-project
- ProjectRequest
- Proje açma yetkisi var mı?
- Hayır: Forbidden + projectRequestMessage
- project-request
- Template · openshift-config
- evet
- Project + admin RoleBinding
- ResourceQuota + LimitRange
- auditors view RoleBinding
- NetworkPolicy seti (4)
- Yerleşik şablonda yalnızca Project ve isteyene admin bağı vardır.

**Ana mesaj:** Şablon openshift-config'te durur; oc new-project onu her çağrıda kullanır.

::: notes
Süre: 4 dk.
Montaj hattı. oc new-project aslında bir ProjectRequest isteğidir. openshift-apiserver bu isteği karşılarken bir şablon kullanır. Önce karar: kullanıcının self-provisioner yetkisi var mı? Yoksa Forbidden ve sizin projectRequestMessage iletiniz. Varsa openshift-config namespace'indeki project-request şablonu işlenir.
Yerleşik şablonda iki nesne var: Project ve isteyen kullanıcıya admin veren RoleBinding. Sağdaki hat bizim şablonumuz: Project ve admin bağı, ResourceQuota ve LimitRange, auditors grubuna view bağı, ve dört NetworkPolicy. NetworkPolicy seti belgedeki çoklu kiracı örneğinden: aynı namespace'ten gelene izin, Ingress router'ından izin, izleme bileşenlerinden izin, kube-apiserver-operator'dan izin. Sonuç: proje başka projelerden gelen trafiğe kapalı, Route ve izlemeye açık doğar; ayrıntısı M14'te.
Montaj hattı diyagramını openshift-apiserver yayılımını beklerken LAB-10-06'da da anlatın.
Soru: Şablonu değiştirdik; dünkü projeler değişir mi? Bir sonraki slaytta cevap.
:::

## 64. Şablonu etkinleştirmek: dört adım, hepsi cluster geneli
<!-- type: flow -->

*Yükleyip bildirmezseniz yeni proje boş doğar: sık hata.*

- bootstrap-template
- 1 · Yerleşiği alın
- Yerleşik şablonu dosyaya çıkarın ve temizleyin.
- objects: listesi
- 2 · Nesneler ekleyin
- Kota, LimitRange, grup bağları, NetworkPolicy seti.
- oc create -f -n …
- 3 · openshift-config'e yükleyin
- Şablon mutlaka bu namespace'te olmalı.
- project.config
- 4 · Cluster'a bildirin
- project.config nesnesine şablon adını yazın.

**Ana mesaj:** Önce oc process --local ve --dry-run ile sınayın; ayarın yedeğini alın.

::: notes
Süre: 3 dk.
Şablonu değiştirmek, belgedeki dört adım. Bir: oc adm create-bootstrap-project-template dash o yaml ile yerleşik şablonu alın. İki: objects listesine ResourceQuota, LimitRange, gruplara RoleBinding, varsayılan NetworkPolicy seti ekleyin. Üç: oc create dash f template.yaml dash n openshift-config; şablon mutlaka openshift-config'te olmalı. Dört: project.config.openshift.io cluster kaynağında spec.projectRequestTemplate.name alanına şablonun adını yazın.
Dördüncü adım openshift-apiserver yayılımı başlatır; provada her yayılım 2 ila 3 dakika sürdü ve bu sırada routes, projects, templates API'leri kısa süre ServiceUnavailable döndü. Beklerken montaj hattı diyagramını anlatın.
Sık hata: şablonu yükleyip projectRequestTemplate'i ayarlamamak; yeni proje boş çıkar. Teşhis: oc get project.config.openshift.io cluster jsonpath spec.
Soru: Hangi iki namespace adı bu dört adımda geçer ve ikisi birbirinden farklı mı? Beklenen: openshift-config; cluster nesnesi project.config.
:::

## 65. Şablon hakkında üç kritik gerçek
<!-- type: cards -->

- Yalnızca yeni projelere
- Var olan projeler değişmez; şablonu güncellemek geçmişe yansımaz.
- create namespace atlar
- Kubernetes yolu ProjectRequest'ten geçmez; boş namespace oluşur (cluster-admin ister).
- Hata herkesi bozar
- Etkin şablondaki hata bütün oc new-project çağrılarını bozar; yedek ve dry-run şart.

**Ana mesaj:** Şablonu sınayın, yedekleyin, geri alma adımını hazır tutun.

::: notes
Süre: 3 dk.
Üç kritik gerçek. Birincisi şablon yalnızca yeni ProjectRequest'lere uygulanır; var olan projeler değişmez, şablonu güncellemek geçmişe yansımaz. İkincisi oc create namespace şablonu atlar: Kubernetes yolu ProjectRequest'ten geçmez, boş bir namespace oluşur; bunu zaten cluster-admin yapabilir. Kullanıcılarınız oc new-project kullanmalı. Üçüncüsü etkin şablondaki bir hata bütün oc new-project çağrılarını bozar: şablon önce oc process --local ve dry-run ile sınanır, ayarın yedeği alınır.
Bu yüzden LAB-10-06'nın Adım 3 şablonu etkinleştirmeden sınar; Adım 9 zorunlu geri almadır ve herkesle birlikte yapılır.
Soru: Yarın şablonu değiştirsek bugün açılan projeler ne olur? Beklenen: değişmez.
:::

## 66. Proje açma yetkisini sınırlamak: bağ silinmez, boşaltılır
<!-- type: flow -->

*Varsayılan: system:authenticated:oauth grubu proje açabilir; yani giriş yapan herkes.*

- patch … subjects: null
- 1 · Özneyi boşaltın
- self-provisioners bağını silmeyin; öznesini boşaltın.
- autoupdate: "false"
- 2 · autoupdate kapatın
- Yoksa API sunucusu bağı varsayılana döndürür.
- self-provisioner
- 3 · Gruba verin
- Yetkiyi yalnızca seçilen gruba (ör. liderler) verin.
- requestMessage
- 4 · İleti yazın
- Proje açamayana gösterilecek yönlendirme iletisi.

**Ana mesaj:** Sınırladıktan sonra gerçek girişle sınayın: --as bu durumda yanıltabilir.

::: notes
Süre: 3 dk.
Proje açma yetkisini sınırlamak, belge disabling-project-self-provisioning. Varsayılan self-provisioners ClusterRoleBinding'i self-provisioner rolünü system:authenticated:oauth grubuna verir. Dört adım. Bağ silinmez, öznesi boşaltılır: oc patch clusterrolebinding.rbac self-provisioners ile subjects null. autoupdate annotation'ı false olmazsa API sunucusu bağı başlangıçta varsayılana döndürür. Yetki yalnızca seçilen gruba verilir: add-cluster-role-to-group self-provisioner, ekip liderleri. projectRequestMessage proje açamayan kullanıcıya gösterilen iletidir.
Sık hata: bağı silmek ya da autoupdate'i unutmak, özneler geri gelir. Teşhis: oc describe clusterrolebinding.rbac self-provisioners. Not: bağı silmeyi önermiyoruz; desteklenmeyenler tablosunda önerilmez.
Doğrulama: kimliğe bürünme as-group system:authenticated:oauth olmadan proje açma için yanıltabilir; gerçek girişle sınayın.
Soru: autoupdate false olmazsa ne olur? Beklenen: özneler geri gelir, herkes yeniden proje açar.
:::

## 67. Demo D4: "Proje hazır doğdu" (6 dk)
<!-- type: flow -->

*Şablon ders öncesi yüklenip etkinleştirildi; yayılımı sınıfta beklemiyoruz.*

- oc new-project
- 1 · Şablonlu proje
- oc new-project: hiçbir şey yazmadık.
- get quota,limitrange
- 2 · Hazır geldi
- Kota, LimitRange, dört NetworkPolicy, denetçi bağı.
- create namespace
- 3 · Karşı örnek
- create namespace: şablon uygulanmaz.
- template: null
- 4 · Hemen geri alın
- Şablonu etkisizleştirin; sonra yedekle karşılaştırın.

**Ana mesaj:** Demodan hemen sonra geri alma: öğrenciler LAB-10-06'da şablonu kendileri kuracak.

::: notes
Süre: 6 dk.
Eğitmen demosu D4, altı dakika. Hazırlık ders öncesi, on dakika artı yayılım: proje yapılandırmasını yedekleyin, şablonu yükleyip etkinleştirin ve oc get co openshift-apiserver ile kararlılığı izleyin. Demo: oc new-project m10-demo-team; oc get quota, limitrange, networkpolicy; rolebindings listesinde admin ve auditors-view. Sonra oc create namespace m10-demo-plain ve aynı komutlar: No resources found.
Söyleyin: ben hiçbir şey yazmadım; proje kota, sınır, denetçi erişimi ve ağ izolasyonuyla doğdu. create namespace Kubernetes yolu, şablon uygulanmaz. Şablonu yarın değiştirsem bu proje değişmez.
Soru: Bu şablondaki admin bağı kime gidiyor? Bu en az yetkiye uygun mu? LAB-10-08'e köprü: kişiye değil gruba olmalı.
Temizlik hemen: iki projeyi silin, projectRequestTemplate'i null yapın, şablonu silin, co openshift-apiserver'ı izleyin, spec yedekle aynı mı (provada OpenShift Local'da süslü parantez boştu) kontrol edin. Öğrenciler LAB-10-06'da kendi kuracağı için demo instance'ında şablon etkin bırakılmaz. Çıktılar örnektir.
:::

## 68. LAB-10-06 — Project Template ile Self-Servis ve Varsayılan NetworkPolicy
<!-- type: lab -->

- LAB-10-06
- Project Template ile Self-Servis ve Varsayılan NetworkPolicy
- Süre
- 40 dk
- Ortam
- ENV-01 OpenShift Local
- Yetki
- cluster-admin
- Tür
- Rehberli · geri alma zorunlu
- Bu labda
- Varsayılan şablonu okuyun; önce durumu kaydedin (Adım 1-2)
- Şablonu etkinleştirmeden sınayın (Adım 3)
- Şablonu yükleyin ve etkinleştirin (Adım 4)
- "Proje hazır doğdu"; NetworkPolicy'yi trafikle sınayın (Adım 5-6)
- Proje açma yetkisini sınırlayın; gerçek girişle sınayın (Adım 7-8)
- ZORUNLU geri alma: herkesle birlikte (Adım 9)
- Başarı ölçütü: Yeni proje kota, LimitRange, denetçi bağı ve dört NetworkPolicy ile doğdu; self-provisioners ve proje ayarı eski haline döndü.

**Ana mesaj:** Yeni proje kota, LimitRange, denetçi bağı ve dört NetworkPolicy ile doğdu; self-provisioners ve proje ayarı eski haline döndü.

::: notes
Süre: 40 dk lab.
Lab dosyası: labs/LAB-10-06-project-template-self-service.md. Bloğun en riskli ve en değerli ikinci labı; kısaltılmaz. openshift-apiserver yayılımı sırasında montaj hattı diyagramını anlatın. Adım 9 geri alma herkesle birlikte yapılır; her öğrencinin doğrulama çıktısını görün: proje ayarı süslü parantez boş, self-provisioners system:authenticated:oauth, şablon yok.
Paylaşımlı sınıf varyantı: şablon, proje yapılandırması ve self-provisioners bağı cluster'da tektir; eğitmen Adım 1, 3, 4, 7 ve 9'u kendi ekranından yapar, öğrenciler kendi adlarıyla oc new-project açar ve Adım 5-6'yı kendi projelerinde yapar.
Sık hatalar: şablonu yükleyip ayarlamamak; self-provisioners bağını silmek ya da autoupdate'i unutmak; oc create namespace ile açıp şablonun uygulanmamasına şaşırmak (bilerek gösterilen karşı örnek); Adım 9'u atlamak, sonraki labda beklenmedik davranış. LAB-10-08 ön kontrolü bunu yakalar.
Soru: Geri alma sonrasında hangi üç çıktıyı doğrulayacaksınız?
:::

## 69. Pod nereye yerleşir?
<!-- type: section -->

- BÖLÜM 06
- Zamanlayıcı filtreler, puanlar ve bağlar; siz ona kuralları verirsiniz.
- Zamanlama hunisi: filtre, puan, bağlama
- nodeSelector, taint ve toleration
- Affinity ve topology spread
- PriorityClass ve PodDisruptionBudget
- Kanıt: LAB-10-07 (tek node)

::: notes
Süre: 1 dk.
Son kavram bölümü: Pod nereye yerleşir. Beş madde: zamanlama hunisi; nodeSelector ve taint; affinity ve topology spread; PriorityClass ve PDB; LAB-10-07. Tek node gerçeği: taint ve preemption OpenShift Local'da çalıştırılmaz, yalnızca okunur; çok node çıktıları ENV-07 örneği olarak gösterilir, bunu her seferinde açıkça söyleyin.
Soru: Pod Pending'de ve hiç event yok; hangi bileşen işini yapmamıştır? Beklenen: zamanlayıcı henüz çalışmadı.
:::

## 70. Zamanlayıcı üç adım uygular: filtre, puan, bağlama
<!-- type: diagram -->

- Pending Pod
- etcd'ye yazıldı
- 1 · Filtre
- hiç yerleşemeyecek node'ları ele
- 2 · Puan
- kalanları sırala
- 3 · Bağlama
- seçilen node'u Pod'a yaz
- Örnek çıktı · FailedScheduling iletisi (biçim sürüme göre değişebilir)
- 0/1 nodes are available: 1 node(s) didn't match Pod's node affinity/selector.
- preemption: 0/1 nodes are available: 1 Preemption is not helpful for scheduling.
- Kaç node'dan kaçı uygun
- Hangi nedenden kaç node elendi
- Preemption denemesinin sonucu

**Ana mesaj:** Uygun node kalmazsa Pod Pending kalır ve FailedScheduling olayı nedenini söyler.

::: notes
Süre: 3 dk.
Scheduler Pending bir Pod için üç adım uygular: filtre, Pod'un hiç yerleşemeyeceği node'ları eler; puanlama, kalanları sıralar; bağlama, seçilen node'u Pod'a yazar. Uygun node kalmazsa Pod Pending kalır ve bir FailedScheduling olayı nedenini söyler.
Örnek ileti: 0 bölü 1 nodes are available; 1 node didn't match Pod's node affinity ya da selector; preemption denemesi de uygun değil. Biçim sürüme göre değişebilir: provada Kubernetes 1.36'da iki satırın arasında no new claims to deallocate parçası da vardı; bu DRA eklentisinden gelir ve teşhisi değiştirmez. 1.35 biçimi gözlenmedi. İletinin anatomisi altta: kaç node'dan kaçı uygun, her nedenden kaç node elendi, preemption denemesinin sonucu.
Teşhis komutu: oc get events field-selector reason eşittir FailedScheduling. Hata ekranınıza değil olaya gelir; Pod var, yer yok.
Soru: İletideki "didn't match Pod's node affinity ya da selector" ne söylüyor? Beklenen: nodeSelector ya da affinity hiçbir node'a uymuyor.
:::

## 71. Yerleşim araçları: filtre mi, puan mı?
<!-- type: table -->

- Araç
- Ne der
- Tür
- Tek node'da
- nodeSelector
- Yalnızca bu etiketli node'lara
- Filtre
- Denenir
- Proje node seçicisi
- Projenin bütün Pod'ları bu node'lara
- Kabul + filtre
- Taint / toleration
- Toleration yoksa gelmesin
- Yalnızca okunur
- Node affinity
- nodeSelector'ın gelişmiş hali
- required / preferred
- Denenebilir
- Pod anti-affinity
- Şu Pod'ların yanına değil
- Topology spread
- Kopyaları alanlara eşit dağıt
- DoNotSchedule / ScheduleAnyway
- Gözlenir
- PriorityClass
- Sıkışıklıkta önce ben
- Kuyruk + preemption
- Okunur

**Ana mesaj:** Toleration Pod'u çekmez, yalnızca girmesine izin verir; çekmek için selector ya da affinity gerekir.

::: notes
Süre: 4 dk.
Yerleşim araçlarının tek tablosu. nodeSelector: yalnızca bu etiketli node'lara, filtre. Proje node seçicisi, openshift.io/node-selector annotation'ı: bu projenin bütün Pod'ları bu node'lara; kullanıcı kaldıramaz, çelişen Pod reddedilir, kabul artı filtre. Taint ve toleration: node toleration'ı olmayanı istemez; NoSchedule, PreferNoSchedule, NoExecute; tek node'da yalnızca okunur. Node affinity nodeSelector'ın gelişmiş hali; required filtre, preferred puan. Pod affinity ve anti-affinity: şu Pod'ların yanına ya da yanına değil, topologyKey ile. Topology spread: kopyaları alanlara eşit dağıt; DoNotSchedule filtre, ScheduleAnyway puan. PriorityClass: kuyruk sırası ve preemption.
Son sütun öğrenci gerçeği: tek node'da hangisi denenir, hangisi okunur. Çelişen proje node seçicisinde ileti: pod node label selector conflicts with its project node label selector.
Soru: Bir node'u yalnızca bir ekibe ayırmak için hangi iki araç gerekir? Bir sonraki slaytta.
:::

## 72. Node'u ekibe ayırmak: taint + selector
<!-- type: diagram -->

- Ekip A Pod
- toleration + nodeSelector
- Başka ekip Pod'u
- toleration yok
- Yalnızca toleration
- selector yok
- node-a · ekip=a
- taint ekip=a:NoSchedule
- etiket ekip=a
- node-b · genel
- taint yok
- girer ve seçilir
- giremez
- giriş serbest, ama çekilmez
- NoExecute
- Tek node'da yapmayın: çalışan platform Pod'ları tahliye edilir.
- Pod'u çekmek
- nodeSelector ya da node affinity.

**Ana mesaj:** Taint başkalarını uzak tutar; ekibi oraya çekmek için nodeSelector ya da affinity gerekir.

::: notes
Süre: 3 dk.
Soru bir önceki slayttan: bir node'u yalnızca bir ekibe ayırmak için hangi iki araç gerekir? Taint ve nodeSelector ya da affinity birlikte. Diyagram. Üç Pod, iki node. node-a'ya ekip=a taint'i ve ekip=a etiketi konmuş. Birinci Pod hem toleration'a hem nodeSelector'a sahip: girer ve seçilir. İkinci Pod toleration'sız: giremez. Üçüncü Pod yalnızca toleration'a sahip: girebilir ama çekilmez; node-b'ye de gidebilir. Yani toleration Pod'u çekmez, yalnızca girmesine izin verir.
Tek node'da taint çalıştırılmaz: NoExecute taint'i çalışan platform Pod'larını tahliye eder. LAB-10-07'de yalnızca okunur; hata yaptıysanız hemen oc adm taint nodes ile eksi kullanarak kaldırın ve oc get co ile kontrol edin. Çok node çıktılarını ENV-07 örneği olarak gösterin.
Soru: Toleration yazdım ama Pod hâlâ başka node'a gidiyor; neden?
:::

## 73. Anti-affinity ile topology spread aynı şey değildir
<!-- type: compare -->

*İkisi de kopyaları ayırmak için kullanılır; ama biri yasaklar, öteki dengeler.*

- Pod anti-affinity
- Yasak koyar
- "Şu Pod'ların yanına gelme"
- required: filtre
- Yer yoksa Pod Pending kalır
- preferred: puan
- Yer yoksa yine de yerleşir
- Tek node'da denenir
- İkinci kopya Pending
- Topology spread
- Dengeler
- "Kopyaları alanlara eşit dağıt"
- maxSkew
- Alanlar arası kabul edilen en büyük fark
- DoNotSchedule / ScheduleAnyway
- Filtre ya da puan
- Tek node'da gözlenir
- Tek alan: dağıtmaz
- vs

**Ana mesaj:** Kopyalar farklı node'larda olsun diyorsanız anti-affinity, dengeli olsun diyorsanız spread.

::: notes
Süre: 3 dk.
İki araç, iki mantık. Pod anti-affinity yasak koyar: şu Pod'ların yanına gelme, topologyKey ile. required türü filtredir; yer yoksa Pod Pending kalır. preferred türü puandır; yer yoksa yine de yerleşir. Tek node'da denenir: zorunlu anti-affinity'de ikinci kopya Pending kalır; LAB-10-07 Adım 5.
Topology spread dengeler: kopyaları alanlara eşit dağıt, maxSkew alanlar arası kabul edilen en büyük fark; DoNotSchedule filtre, ScheduleAnyway puan. Tek node'da tek alan var, dağıtmaz; LAB-10-07 Adım 6'da bunu gözlersiniz.
Öğrenci karışıklığı: anti-affinity eşittir spread sanmak. Ayrım: anti-affinity yasaklar, spread dengeler. DaemonSet her uygun node'da bir Pod ister; hangi node'ların uygun olduğunu yine seçici, affinity ve toleration belirler. Descheduler, scheduler profilleri ve overcommit M32'de.
Soru: Üç kopya, üç node'da olsun ama bir node kaybedilirse de çalışsın; hangisini seçersiniz?
:::

## 74. PriorityClass: sıkışıklıkta düşük öncelikli Pod yer açar
<!-- type: diagram -->

- system-node-critical
- system-cluster-critical
- openshift-user-critical
- kullanıcı tanımlı (üst sınır)
- Preemption: yüksek öncelikli Pod sığmıyorsa, düşük öncelikli Pod'lar tahliye edilir. PriorityClass kullanmak için RBAC gerekmez; kötüye kullanım PriorityClass kapsamlı kotayla sınırlanır (M32).

**Ana mesaj:** Kullanıcı sınıfı en çok 1.000.000.000; üstü sistem sınıflarına ayrılmıştır.

::: notes
Süre: 2 dk.
PriorityClass Pod'lara sayısal öncelik veren cluster kapsamlı nesne: sıkışıklıkta önce ben; gerekirse düşük öncelikliyi tahliye et. Kullanıcı tanımlı PriorityClass değerleri en fazla 1 milyar olabilir; üstü sistem sınıflarına ayrılmıştır: system-node-critical 2.000.001.000, system-cluster-critical 2.000.000.000; OpenShift'in openshift-user-critical sınıfı 1 milyar.
PriorityClass kullanmak için RBAC gerekmez; yani herkes yüksek öncelik isteyebilir; kötüye kullanımı PriorityClass kapsamlı kota ile sınırlarsınız, bu M32'de. Preemption tek node'da güvenle üretilemez, yalnızca okunur; ENV-07 örnek çıktısı gösterilir.
LAB-10-07'de iki PriorityClass sınıfı oluşturulur ve course=m10 etiketiyle silinir. Sayılar belgeden; çubuk uzunlukları orantılıdır.
Soru: PriorityClass için bir kullanıcının yetkisi gerekmiyorsa ekipler bunu nasıl kötüye kullanır, siz nasıl önlersiniz?
:::

## 75. PodDisruptionBudget: drain'de kaç Pod gidebilir?
<!-- type: stats -->

*ALLOWED DISRUPTIONS = hazır Pod sayısı − minAvailable.*

- 3 − 2
- ALLOWED DISRUPTIONS = 1
- Üç hazır Pod, minAvailable 2: tek Pod gidebilir
- 3 − 3
- ALLOWED DISRUPTIONS = 0
- minAvailable 3: drain bekler, bakım takılır
- gönüllü
- Yalnızca drain ve eviction
- Node çökmesini engellemez

**Ana mesaj:** Drain takılmasının en yaygın nedeni: ALLOWED DISRUPTIONS sıfır (M19).

::: notes
Süre: 2 dk.
PodDisruptionBudget, minAvailable ya da maxUnavailable ile, yalnızca gönüllü kesintileri, drain ve eviction API ile tahliyeyi, sınırlar; node çökmesini engellemez. ALLOWED DISRUPTIONS eşittir hazır Pod sayısı eksi minAvailable. Üç hazır Pod ve minAvailable 2 ise bir Pod gidebilir. minAvailable 3 ise sıfır: drain bekler. Bakım pencerelerinde takılan drain'lerin en yaygın nedeni budur; M19'da node bakımında göreceğiz.
LAB-10-07'nin PDB ve preemption kısmı zaman daralırsa demo olur. Bu ders PDB'yi oluşturup oc get pdb çıktısındaki ALLOWED DISRUPTIONS değerini hesapla eşleştirmek içindir; drain çalıştırılmaz.
Soru: Tek kopyalı bir uygulamaya minAvailable 1 PDB koyarsak drain ne yapar? Beklenen: sıfır izin; drain takılır.
:::

## 76. Tek node'da hangi yerleşim aracı denenir?
<!-- type: compare -->

*Tek node gerçeği: taint ve preemption bu cluster'da çalıştırılmaz.*

- Tek node'da denenir
- nodeSelector
- Eşleşmeyen etiket: Pending + olay
- Proje node seçicisi
- Çelişen Pod reddedilir
- Zorunlu anti-affinity
- İkinci kopya Pending
- PriorityClass ve PDB
- Nesneler kurulur; hesap doğrulanır
- Yalnızca okunur · ENV-07 örnek
- Taint
- NoExecute platform Pod'larını tahliye eder
- Topology spread
- Tek alanda dağıtmaz; gözlenir
- Preemption
- Tek node'da güvenle üretilemez
- Çok node çıktıları
- "Örnek çıktı"; M18'de gerçek
- vs

**Ana mesaj:** Tek node'da taint ve preemption denemeyin; denendiyse hemen geri alın.

::: notes
Süre: 2 dk.
Tek node gerçeği. OpenShift Local tek node'dur; kontrol düzlemi ve iş node'u birlikte. Soldaki araçlar burada güvenle denenir: eşleşmeyen nodeSelector Pending ve olay; proje node seçicisi çelişen Pod'u reddeder; zorunlu anti-affinity'de ikinci kopya Pending kalır; PriorityClass ve PDB nesneleri kurulur ve hesap doğrulanır.
Sağdaki araçlar yalnızca okunur: taint, özellikle NoExecute, çalışan platform Pod'larını tahliye eder; topology spread tek alanda dağıtmaz; preemption güvenle üretilemez. Çok node çıktıları ENV-07 kanıtı gelene kadar Örnek çıktı etiketli; M18'de çok node'lu cluster kurulunca gerçek çıktı alınır.
Sık hata: tek node'da taint ya da preemption denemek; platform Pod'ları Pending olur. Hemen oc adm taint nodes ile ilgili anahtarı eksi ile silin ve oc get co çalıştırın.
Soru: Tek node'da taint koyduk ve Console Pod'ları Pending oldu; ilk komutunuz?
:::

## 77. LAB-10-07 — Pod Yerleşimi: Seçici, Taint, Affinity, Öncelik ve PDB
<!-- type: lab -->

- LAB-10-07
- Pod Yerleşimi: Seçici, Taint, Affinity, Öncelik ve PDB
- Süre
- 35 dk
- Ortam
- ENV-01 tek node · ENV-07 örnek
- Yetki
- cluster-admin · iş yükü developer
- Tür
- Rehberli
- Bu labda
- Eşleşmeyen nodeSelector: Pending ve olay (Adım 1-2)
- Proje düzeyi varsayılan node seçicisi (Adım 3)
- Taint ve toleration: yalnızca okuma (Adım 4)
- Zorunlu anti-affinity; topology spread (Adım 5-6)
- PriorityClass ve preemption okuma (Adım 7)
- PDB hesabı; DaemonSet'in yeri (Adım 8-9)
- Başarı ölçütü: FailedScheduling iletileri okundu; taint ve preemption çalıştırılmadı; PDB hesabı çıktıyla eşleşti; PriorityClass ve etiketler silindi.

**Ana mesaj:** FailedScheduling iletileri okundu; taint ve preemption çalıştırılmadı; PDB hesabı çıktıyla eşleşti; PriorityClass ve etiketler silindi.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-10-07-pod-placement-scheduling.md. Taint ve preemption yalnızca okunur; kimse tek node'da çalıştırmasın. Preemption ve PDB kısmı zaman daralırsa demo olur. Paylaşımlı sınıfta node etiketi ve PriorityClass eğitmen tarafından bir kez oluşturulur; öğrenci proje içi adımları kendi projesinde yapar.
Sık hatalar: tek node'da taint ya da preemption denemek, platform Pod'ları Pending olur; hemen taint'i kaldırın ve oc get co ile kontrol edin; temizlikte cluster kapsamlı PriorityClass ve m10-zone node etiketini unutmak: oc get clusterroles,clusterrolebindings,clusterresourcequotas,priorityclasses etiketli course=m10.
Çok node çıktıları ENV-07 örneğidir; gerçek çıktı M18 sonrası. Challenge görevleri ödeve kayabilir.
Soru: Pending kalan bir Pod'un nedenini hangi iki komutla bulursunuz?
:::

## 78. Belirtiden ilk komuta: sekiz sık sorun
<!-- type: table -->

- Belirti
- Olası neden
- İlk komut
- unable to validate … SCC
- Root ya da host erişimi; SA'nın SCC'si yok
- scc-subject-review -u …
- Deployment var, Pod yok
- Kota ya da SCC reddi ReplicaSet'te
- oc describe rs -l app=…
- must specify limits.cpu
- Kota var, LimitRange yok
- oc get limitrange
- Pod Pending, FailedScheduling
- Seçici, taint, kaynak, anti-affinity
- events reason=FailedScheduling
- HTPasswd sonrası giriş yok
- Yayılım bitmedi, anahtar adı, -c
- oc get co authentication
- Aynı adla açılan giremiyor
- Eski Identity kaldı
- oc delete identity developer:ad
- Yeni projede şablon yok
- Şablon ayarlanmadı ya da create namespace
- get project.config … cluster
- self-provisioners geri geldi
- autoupdate "false" değil
- describe clusterrolebinding.rbac

**Ana mesaj:** Belirti kapıyı söyler; ilk komut kanıtı verir, çözüm ondan sonra gelir.

::: notes
Süre: 3 dk.
Bölüm 11'in tek tablosu; sekiz sık sorun. Belirti, olası neden, ilk komut. Kapı haritasını hatırlayın: 401 kimlik doğrulama, 403 yetkilendirme, forbidden ve unable to validate admission, Pending zamanlama.
Ek: Forbidden iletisini okumak: kim, hangi fiil, hangi kaynak ve API grubu, hangi namespace; eksik kural budur. Sonraki slayt Rol verdim ama çalışmıyor için beş adımlık kontrol sırasıdır.
Sandbox'ta paylaşımlı kümede eğitmen bu tablonun satırlarını gerçek öğrenci hatalarıyla eşleştirir; gözlenen hata metinlerini field-notes'a işleyin, sırsız.
Soru: Tablodaki satırlardan hangisini bugün kendi ekranınızda gördünüz?
:::

## 79. Rol verdim ama çalışmıyor: beş soruluk kontrol sırası
<!-- type: flow -->

*"Rol verdim ama çalışmıyor" şikâyeti neredeyse her zaman bu beş sorudan birindedir.*

- get rolebindings -n … -o wide
- 1 · Doğru proje mi?
- -n unutuldu mu?
- describe rolebinding
- 2 · Doğru özne mi?
- Kullanıcı, grup, -z ile SA.
- get role, clusterrole
- 3 · Doğru rol mü?
- API grubu, kapsam.
- oc get group
- 4 · Üye misiniz?
- Kullanıcı grubun üyesi mi?
- oc login
- 5 · --as-group verildi mi?
- Gerçek girişle de deneyin.

**Ana mesaj:** Sırayla ilerleyin: proje, özne, rol, üyelik, giriş.

::: notes
Süre: 2 dk.
Rol verdim ama çalışmıyor için kontrol sırası, beş soru. Bir: bağ doğru projede mi, n unutuldu mu: oc get rolebindings dash n proje dash o wide. İki: bağ doğru özneye mi: kullanıcı ya da grup adı, SA için z; oc describe rolebinding. Üç: rol doğru mu; role-namespace gerekiyordu da ClusterRole'e mi bağlandı; kuralda API grubu doğru mu, deployments apps grubundadır. Dört: kullanıcı grubun üyesi mi: oc get group. Beş: as ile sınadıysanız as-group verdiniz mi; gerçek girişle deneyin.
Forbidden iletisi eksik kuralı söyler. Bu sırayı LAB-10-03 ve LAB-10-08'de birkaç öğrenci ekranında uygulayın.
Soru: Bu beş sorunun hangisi en sık kaçırılır? Beklenen: -n ve -z.
:::

## 80. Denetim bulgusu: 14 kullanıcıda cluster-admin var
<!-- type: chevrons -->

*Bir bankanın iç denetimi 30 gün içinde düzeltme planı istiyor; bu bloktaki her araç bir adımda.*

- Envanter
- cluster-admin bağlarını ve öznelerini çıkarın
- Acil temizlik
- Ayrılan 5 kişinin bağ, User, Identity, token
- Gerçek ihtiyaç
- 9 kişi: 2 yönetici, 4 proje admin, 3 okuyucu
- Gruplara taşıyın
- Üç grup: yönetici, lider, denetçi
- Günlük işi ayırın
- Sıradan hesap + sudoer ile as system:admin
- Kanıtlayın
- can-i, Git'te YAML, aylık gözden geçirme

**Ana mesaj:** Hedef: cluster-admin 1 grup, 2 üye, gerekçeli; kişiye doğrudan bağ kalmaz.

::: notes
Süre: 2 dk.
Gerçek hayat senaryosu, üç dakikada sınıfla konuşun. Bir bankanın iç denetim raporu üretim cluster'ında 14 kişinin doğrudan cluster-admin taşıdığını, bunların 5'inin artık şirkette çalışmadığını ve kimin neden bu yetkiye sahip olduğunun belgelenmediğini söylüyor; 30 gün içinde düzeltme planı isteniyor.
Altı adım. Envanter: cluster-admin'e başvuran bütün bağlar, LAB-10-03 Adım 8. Acil temizlik: ayrılan 5 kişinin bağları, User ve Identity kayıtları ve token'ları. Gerçek ihtiyaç: kalan 9 kişi; tipik sonuç 2 gerçek yönetici, 4 yalnızca birkaç projede admin, 3 yalnızca okuma. Gruplara taşıyın. Günlük işi ayırın: sıradan hesapla çalışıp gerektiğinde sudoer ile as system:admin. Kanıtlayın ve sürdürün: can-i, bağları Git'e, ayda bir erişim gözden geçirmesi. Rakamlar senaryodur, gerçek ölçüm değil.
Soru: Siz olsanız ilk gün hangi adımı yapardınız? Beklenen: envanter, sonra ayrılanların temizliği.
:::

## 81. Challenge haritası: Team B için Namespace-as-a-Service v1
<!-- type: diagram -->

- G1 · Kimlik
- elif
- team-b-dev
- burak
- team-b-ops
- deniz
- team-b-leads
- G2 · G3 · Self-servis
- team-b-leads → self-provisioner
- m10-b-dev
- şablondan
- m10-b-prod
- G4 · G5 · Sınırlar
- Rol matrisi: kişiye bağ yok
- ClusterResourceQuota team=b
- SA ci-deployer: dar yetki
- G6
- Ağ: dev'den prod'a erişim yok
- G7
- Tasarım belgesi + bilinen açıklar
- maddelik kabul kontrolü
- Düşünün: ekip kotası neden iki proje kotasının toplamından küçük olmalı? Deniz neyi yapamaz?

**Ana mesaj:** Yol dayatılmaz: kabul tablosunu herkes kendi doldurur; 15 madde PASS olmalı.

::: notes
Süre: 3 dk.
Challenge'ın haritası; çözüm yok, yol dayatılmaz. Şirkete ikinci bir ürün ekibi, Team B, katılıyor. Platform ekibi olarak Team A'da elle yaptığınızı bu sefer hizmet olarak vereceksiniz: Team B'nin lideri iki projeyi kendisi açabilmeli, projeler kota, sınır, denetçi erişimi ve ağ izolasyonuyla hazır doğmalı, kimse ihtiyacından fazla yetki taşımamalı ve her şey kanıtlanabilir olmalı.
Yedi gereksinim: G1 kimlik, elif, burak, deniz ve üç grup; G2 self-servis, şablon yeniden etkin ve yalnızca liderler proje açar; G3 iki proje, kişiye bağ yok; G4 rol matrisi, deployer Role'ü, bağlar; G5 sınırlar, ekip kotası ve CI ServiceAccount'u ile kısa ömürlü token; G6 ağ, dev'den prod'a erişim yok, Route üzerinden erişim var; G7 tasarım belgesi ve bilinen açıklar. Sonunda 15 maddelik kabul kontrolü ve tam sıfırlama.
İki düşünme sorusu: ekip kotası neden iki proje kotasının toplamından küçük olmalı; ve deniz neyi yapamaz, neden. Cevap anahtarı instructor klasöründe; ekranda paylaşmayın. Vurgu: self-servis, liderin projelerini kendi açması ve kendi bağlarını kurmasıdır; platform ekibi yalnızca çerçeveyi sağlar.
Soru: Siz hangi gereksinimle başlardınız ve neden?
:::

## 82. LAB-10-08 — Challenge: Namespace-as-a-Service v1
<!-- type: lab -->

- LAB-10-08
- Challenge: Namespace-as-a-Service v1
- Süre
- 50 dk
- Ortam
- ENV-01 OpenShift Local
- Yetki
- cluster-admin · Team B kullanıcıları
- Tür
- Challenge
- Bu labda
- G1 · Üç kullanıcı, üç grup, gerçek giriş
- G2-G3 · Self-servis: liderler iki projeyi açar
- G4 · Rol matrisi, deployer Role'ü, SA bağı
- G5 · Ekip kotası; 10 dk token, Secret yok
- G6 · Ağ izolasyonu; G7 · tasarım belgesi
- 15 maddelik kabul kontrolü; tam sıfırlama (sınıfça)
- Başarı ölçütü: 15 maddenin hepsi PASS; kişiye bağ yok; naas-design.md bilinen açıkları yazıyor; parola, token ve kubeconfig içermiyor.

**Ana mesaj:** 15 maddenin hepsi PASS; kişiye bağ yok; naas-design.md bilinen açıkları yazıyor; parola, token ve kubeconfig içermiyor.

::: notes
Süre: 50 dk lab.
Lab dosyası: labs/LAB-10-08-namespace-as-a-service-challenge.md. Cevap anahtarı instructor klasöründe, ekranda paylaşmayın. Süre dağılımı: tasarım 5, kimlik 8, şablon ve self-servis 8, rol matrisi 8, kota ve SA 6, kabul kontrolü 10, belge 5 dakika. Gün sonuna sıkışırsa G6 ve G7 ödeve; sıfırlama sınıfta yapılır.
Takılma noktaları: deniz'in önce kendi admin bağını silmesi, sıra: önce grup bağı, sonra admin silinir; team=b etiketini proje admin'i olarak koymaya çalışmak, etiketi cluster-admin koyar; SA bağında z unutmak; sıfırlamada m10-self-provisioners-b'yi unutmak; yeni kabukta M10_PW'nin boş olması. Öğrenci kubeadmin ile düzeltmeye çalışırsa oc whoami kontrolü.
Paylaşımlı sınıf varyantı: eğitmen kimlik, şablon ve ekip kotasını kurar; öğrenci lider kullanıcısıyla projeleri açar. Değerlendirme: rubric dosyası; iki ölçüt: kişiye bağ yok, kanıt eksiksiz. Kabul kontrolü yalnızca sonucu denetler.
Soru: İlk ayrımı hangi gereksinimden başlayarak yaparsınız?
:::

## 83. Blok A tam sıfırlama: dört adım, sınıfça birlikte
<!-- type: flow -->

*Bu bölüm LAB-10-02 … 08'in bütün kalıntılarını kaldırır; atlanan lab için hata vermez.*

- project.config · self-provisioners
- 1 · Proje ve self-servis
- Şablon ayarı, şablon ve proje açma bağı varsayılana.
- oc delete -l course=m10
- 2 · Projeler ve cluster nesneleri
- m10- projeleri; course=m10 etiketli kota, rol, bağ, PriorityClass.
- htpass-secret ← yedek
- 3 · Kimlik
- Secret yedekten döner; grup, User, Identity silinir.
- rm ~/m10/kc work
- 4 · Yerel dosyalar
- Kubeconfig'ler, çalışma dosyası ve yedek silinir.

**Ana mesaj:** Yayılımı bekleyin, sonra doğrulayın; tam sıfırlama ödeve kaydırılmaz.

::: notes
Süre: 7 dk.
Blok A tam sıfırlama, LAB-10-08 Temizlik bölümü; sınıfça birlikte, yaklaşık on beş dakikanın ilk yarısı. Dört adım. Bir: proje yapılandırması ve self-servis: projectRequestTemplate ve projectRequestMessage null, şablon silinir, m10-self-provisioners bağları silinir, self-provisioners bağı varsayılan özneye döndürülür ve autoupdate true yapılır. İki: m10- projeleri silinir; course=m10 etiketli ClusterResourceQuota, ClusterRoleBinding, ClusterRole ve PriorityClass tek komutla gider; node'lardaki m10-zone etiketi kaldırılır. Üç: kullanıcıların oturumu kapatılır, Secret yedekten döner, gruplar, User ve Identity silinir. Dört: yerel kubeconfig, çalışma dosyası ve HTPasswd yedeği silinir; kabukta M10_PW ve TOKEN unset.
Komutlar ignore-not-found ile yazıldı; bir lab atlandıysa hata vermez. Yedek dosyaları parola özetleri taşır; yerel dosyalar en son silinir. authentication ve openshift-apiserver yayılımlarını bekleyin; bu sırada kapanış sorularını sorun. naas-design.md ve rapor dosyaları sır içermez, mini proje için saklanabilir.
Soru: Neden yerel dosyalar en son siliniyor? Beklenen: önceki adımlar yedeğe ihtiyaç duyar.
:::

## 84. Sıfırlama doğrulaması: beklenen son durum
<!-- type: diagram -->

- Örnek çıktı · doğrulama komutları (kısaltılmış)
- authentication        True  False  False
- openshift-apiserver   True  False  False
- {}                                  ← proje ayarı
- system:authenticated:oauth autoupdate=true
- No resources found in openshift-config
- no m10 projects
- No resources found  ← course=m10
- user.user.openshift.io/developer
- user.user.openshift.io/kubeadmin
- 0   ← m10-zone etiketi
- Operator'lar kararlı
- Proje ayarı yedekle aynı (genellikle {})
- self-provisioners varsayılan, autoupdate=true
- Şablon, m10 projesi, course=m10 nesnesi yok
- Kullanıcılar yalnızca developer ve kubeadmin
- Node'da m10-zone etiketi yok
- Yerel kubeconfig ve yedek silinmiş

**Ana mesaj:** Her öğrencinin çıktısını görün: proje ayarı, self-provisioners ve kullanıcı listesi özellikle.

::: notes
Süre: 8 dk.
Doğrulama komutları tek tek çalıştırılır; sol pencere örnek çıktıdır, gerçek çalıştırma kanıtı değildir. Beklenen: kararlı Operator'lar; yedekle aynı proje spec'i, genellikle süslü parantez boş; varsayılan self-provisioners ve autoupdate true; şablon yok; m10 projesi yok; course=m10 nesnesi yok; kullanıcılar yalnızca developer ve kubeadmin, OpenShift Local'da yalnızca giriş yapmış olanlar listelenir; node etiketi yok; LAB-10-04'ün olası system:openshift:scc:anyuid ClusterRoleBinding'i yok.
Eğitmen kontrol listesi: her öğrencinin tam sıfırlama doğrulama çıktısı görüldü; D2 bağı, D3 ve D4 projeleri ve D4 şablonu kaldırıldı; sınıfta gözlenen gerçek hata metinleri, yayılım süreleri ve davranışlar field-notes'a işlendi, sırsız. Bozulmuş bir instance için son çare crc delete ve yeniden kurulum.
Öğrenci teslimlerinde, naas-design.md, raporlar, mini proje, parola, token, kubeconfig içeriği ya da harici IP olmamalı.
Soru: Hangi çıktı satırı sıfırlamanın eksik kaldığını ilk söylerdi? Beklenen: self-provisioners öznesi ya da proje ayarı.
:::

## 85. Tartışma ve mülakat soruları: sınıfla birlikte
<!-- type: cards -->

- Role ve ClusterRole
- Fark nedir? ClusterRole + RoleBinding neden en sık desen?
- SCC ve PSA
- Fark nedir? OpenShift'te birlikte nasıl çalışırlar?
- Pod yok
- Kota var, Deployment oluştu, Pod yok: nereye bakarsınız?
- ServiceAccount token
- Nasıl dar tutarsınız? Süre, hedef, bağlı nesne.
- Neden yapabiliyor?
- Bir kullanıcı bir işlemi neden yapabiliyor? Nasıl bulursunuz?
- Root isteyen image
- Seçenekleriniz ve tercihiniz nedir?

**Ana mesaj:** Önce kendiniz yazın, sonra ikili konuşun; bilmiyorsanız ilgili slayta dönün.

::: notes
Süre: 2 dk.
Altı mülakat sorusu, hepsi bir hedefe bağlı. Role ile ClusterRole: namespace kapsamlı kural listesi ile cluster kapsamlı; ClusterRole artı RoleBinding deseni en sık çünkü aynı rolü bağ kadar dar kapsamda yeniden kullanırsınız. SCC ile PSA: SCC bu kurulumda kabul eder ve engeller, PSA uyarır ve kaydeder; etiket eşitleyici ikisini hizalar. Kota var, Deployment oluştu, Pod yok: ReplicaSet olayları, FailedCreate. Token: kısa süre, hedef kitle, bağlı nesne, dar rol. Neden yapabiliyor: who-can, can-i list, bağlar ve gruplar. Root isteyen image: image'ı düzelt, özel SA artı dar SCC, asla default'a anyuid.
Quiz: bölüm 14, 15 soru ve 6 mülakat sorusu; cevap anahtarı instructor klasöründe, ekranda paylaşılmaz. Önce herkes kendi cevabını yazsın, sonra ikili konuşsun.
Soru: Hangi soru en çok tartışma çıkardı?
:::

## 86. Mini proje — Namespace-as-a-Service v1: naas paketi
<!-- type: lab -->

- Mini proje
- Namespace-as-a-Service v1: naas paketi
- Teslim
- naas/ dizini
- Ölçüt
- En az yetki · kanıt · tekrar üretilebilirlik
- Bu labda
- Proje şablonu: kota, LimitRange, denetçi bağı, NetworkPolicy
- Grup ve rol YAML'ları; kişiye bağ yok
- İki kota profili: küçük ve orta
- CI ServiceAccount'u ve dar rol bağı
- naas-design.md: matris, onboarding, offboarding, bilinen açıklar
- Kabul kontrolü çıktısı: 15 madde, sırsız
- Başarı ölçütü: Paket sıfırdan kurulabiliyor ve geri alınabiliyor; her hücre kanıtlı; parola, token ve kubeconfig yok.

**Ana mesaj:** Paket sıfırdan kurulabiliyor ve geri alınabiliyor; her hücre kanıtlı; parola, token ve kubeconfig yok.

::: notes
Süre: 2 dk.
Mini proje, PRJ-02 adım 1: LAB-10-08'de Team B için kurduğunuz düzeni bir paket haline getirin; naas dizininde şablon, grup ve rol YAML'ları, iki kota profili, CI ServiceAccount'u, naas-design.md ve kabul kontrolü çıktısı. Değerlendirme ölçütleri rubric dosyasında: en az yetki, kanıt, sınırların çalışması, tekrarlanabilirlik, geri alınabilirlik, belgenin açıklığı.
Bu paket Blok B'de Kustomize overlay'ine dönüşür, M29'da Git'ten yönetilir, M31'de gruplar kimlik sağlayıcıdan gelir, M33-A'da denetlenir. Kurallar: çıktılar sizin çalıştırmanızdan gelir; parola, token, kubeconfig içeriği yok. Teslim tarihini bugün duyurun.
Soru: Hangi iki kota profilini seçerdiniz ve neye göre?
:::

## 87. Gün sonu 2: sıfırlama doğrulandı, sonra crc stop ve VM
<!-- type: flow -->

*VM çalıştığı sürece ücretlidir; kimse TERMINATED görmeden ayrılmasın.*

- oc get users -o name
- 1 · Sıfırlamayı gösterin
- Doğrulama çıktısı eğitmene gösterildi.
- unset M10_PW TOKEN
- 2 · Sırları temizleyin
- Kabuk değişkenleri ve yerel dosyalar gitti.
- crc stop
- 3 · crc stop
- VM'de OpenShift Local'ı durdurun.
- TERMINATED
- 4 · VM durdur
- Durum TERMINATED olmalı; sözlü teyit verin.

**Ana mesaj:** Silmeden önce oc whoami ve oc project -q; naas paketi ve notlar saklanır.

::: notes
Süre: 2 dk.
Gün sonu disiplini. Önce tam sıfırlamanın doğrulama çıktısını eğitmene gösterin: oc get users yalnızca developer ve kubeadmin. Sonra kabuk değişkenlerini silin ve yerel dosyaları, kubeconfig ve çalışma dizini, kaldırın; naas-design.md ve mini proje dosyaları sır içermedikleri için tutabilirsiniz. Sonra crc stop, sonra VM durdurma ve durumun TERMINATED olduğunu doğrulayın; her öğrenciden sözlü teyit alın.
Eğitmen: eğitmen instance'ı da crc stop ve VM durdurma, TERMINATED. Maliyet: VM açık kaldıkça ücretlidir; bu materyal fiyat vermez. Öğrenci VM'leri gün 1'de yaklaşık altı, gün 2'de beş saat açık kalır.
Soru: Sıfırlamayı gösterdiniz mi? crc stop çalıştırdınız mı? TERMINATED gördünüz mü?
:::

## 88. Özet: Blok A'da neler öğrendik?
<!-- type: closing -->

- En az yetki: kişiye değil gruba, cluster'a değil namespace'e; her hücre kanıtlı
- RBAC API'de, SCC Pod'un node'daki gücünü belirler; SCC ServiceAccount'a verilir
- Kota ile LimitRange birlikte anlamlı; ekip toplamı ClusterResourceQuota ile
- Self-servis = güvenli varsayılanlarla doğan proje; şablon yalnızca yeni projelere
- Zamanlama: Pending'in nedeni olayda; toleration çekmez; tek node'da taint yok
- Sıradaki: M10 Blok B — Operator'lar, OLM, Kustomize ve Helm, registry, izleme.

::: notes
Süre: 2 dk.
Blok A'yı topluyoruz. Kimlik ve yetki: kişiye değil gruba, cluster'a değil namespace'e bağlayın; kanıtlanmamış model, model değildir. RBAC API'de ne yapabileceğinizi, SCC Pod'un node'da ne yapabileceğini belirler; SCC ServiceAccount'a verilir, use fiiliyle ve en dar kapsamda. Kota ile LimitRange birlikte anlamlı; ekip toplamı ClusterResourceQuota ile. Self-servis, güvenli varsayılanlarla doğan projedir; şablon yalnızca yeni projelere uygulanır ve oc create namespace onu atlar. Zamanlamada Pending'in nedeni olayda yazar; toleration çekmez; tek node'da taint ve preemption çalıştırılmaz.
Durum: DOCUMENTED; bilgiler 2026-12-10'da belge ve kaynak koddan doğrulandı; LAB-10-01'den 05'e kadar kursun VM'inde prova edildi ve çıktıları gerçek; LAB-10-06'dan 08'e henüz prova edilmedi; açık maddeler field-notes dosyasında.
Sıradaki: M10 Blok B, Operator'lar, OLM, Kustomize ve Helm, registry, izleme; Blok A'nın NaaS paketi Kustomize overlay'ine dönüşecek. Önce quiz, cheatsheet ve mini proje.
Soru: Bu bloktan yarın işinizde kullanacağınız tek şey ne?
:::

## 89. Kaynaklar
<!-- type: table -->

- Konu
- Kaynak
- Ne için
- Kimlik ve RBAC
- openshift-docs: rbac-overview, rbac-users, identity-provider-htpasswd-*
- Roller, bağlar, HTPasswd döngüsü
- ServiceAccount, SCC, PSA
- understanding-and-creating-service-accounts; security-context-constraints-*
- SA, token, SCC, PSA
- Kota, proje, ağ
- quotas-*; modifying-template-for-new-projects; nw-networkpolicy-project-defaults
- Kota, şablon, NetworkPolicy
- Zamanlama
- nodes-scheduler-*; nodes-pods-priority-*; nodes-pods-pod-disruption-about
- Seçici, taint, öncelik, PDB
- Kaynak kod
- openshift/oc modify_scc.go, subject_review.go; crc-org/snc; Kubernetes 1.35
- Komut davranışı, Local OAuth
- Ders notu
- M10 README, bölüm 15 ve 17
- Tam liste; doğrulama 2026-12-10

**Ana mesaj:** Doğrulama 2026-12-10: belge ve kaynak kod; LAB-10-01…05 VM'de prova edildi (DOCUMENTED).

::: notes
Süre: 2 dk.
Kaynakların tam listesi ders notunun 15. bölümünde, resmî doküman eşlemesi 17. bölümünde. Doğrulama tarihi 2026-12-10. docs.redhat.com otomatik erişime kapalı olduğu için belge içerikleri openshift-docs deposunun enterprise-4.22 ve enterprise-5.0 dallarından, komut davranışları oc ve openshift-apiserver kaynak kodundan, OpenShift Local davranışı crc-org snc ve crc kaynak kodundan, Kubernetes davranışı release-1.35 kaynak kodundan ve kubernetes.io'dan doğrulandı. Birincil kaynak resmî belgelerdir.
Gerçek bir cluster'da çalıştırılmayan her madde doğrulanmalı olarak işaretli. Provada kapananlar: anyuid'in PSA eşlemesi baseline, authentication yayılımı 1 ila 3 dakika, openshift-apiserver yayılımı 2 ila 3 dakika, Kubernetes 1.36'nın FailedScheduling biçimi, Forbidden artı projectRequestMessage biçimi. Açık kalanlar: 4.22.14 ve 1.35 davranışı, taint, spread ve preemption'ın çok node çıktıları. Ders öncesi bir kez deneyip field-notes dosyasına yazın.
Hızlı not sayfası cheatsheet.md ve quiz quiz.md Blok A bölümleriyle gelecek. Blok B ders notunun 18. bölümünde ayrıca ele alınır.
Soru: Takıldığınızda ilk hangi kaynağa bakacaksınız?
:::
