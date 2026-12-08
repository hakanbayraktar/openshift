# M06 — OpenShift ile İlk Adımlar: Slayt Metni ve Konuşmacı Notları

M06 destesinin (`M06-openshift-first-steps.pptx`) slayt metinleri ve konuşmacı notları.

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. OpenShift ile İlk Adımlar
<!-- type: cover -->

- MODÜL 06 · SEVİYE 1 — BAŞLANGIÇ
- Web Console, oc ve projeler: giriş yapın, kaynakları inceleyin, ilk uygulamanızı dağıtın ve sınırlarınızı kanıtla söyleyin.
- Süre
- Teori 120 dk + lab 180 dk
- Ön koşul
- M04 Kubernetes · M05 ürün haritası
- Ortam
- ENV-00 Sandbox · ENV-01 OpenShift Local
- Sizin bilgisayarınız
- Tarayıcı (Console) · oc
- OAuth ve API sunucusu
- Giriş · token · RBAC
- Project
- Namespace + erişim kuralları
- Kaynaklar
- Pod · Deployment · Service · Route
- Developer Sandbox · OpenShift Local

::: notes
Süre: 2 dk.
M06'ya hoş geldiniz. M04'te Kubernetes'i kendi cluster'ınızda cluster-admin olarak kullandınız; M05'te ürün haritasını çizdik. Bugün OpenShift'i günlük kullanıcı gibi kullanmaya başlıyoruz: iki kapıdan, Web Console ve oc ile giriyoruz.
Sağdaki katmanlar modülün haritası: en üstte sizin bilgisayarınız, altında giriş ve yetkiyi yöneten OAuth ve API sunucusu, sonra Project, kaynaklar ve altta çalıştığımız ortam.
Süre: yaklaşık beş saat; 120 dakika anlatım, 180 dakika lab. ENV-01 kullananlar için 20 dakika ek lab var. Bu modülün menü yolları ve bayrakları 2026-12-08'de belgelerin ve kaynak kodun kendisinden doğrulandı; gerçek bir cluster'da henüz çalıştırılmadı.
Soru: Bir kurumda OpenShift'e ilk erişim aldığınızda ilk beş dakikada ne yapmak istersiniz?
:::

## 2. M04'te cluster-admin'diniz, bugün günlük kullanıcısınız
<!-- type: compare -->

*Aynı kavramlar (Pod, Deployment, Service, Namespace); yeni olan kimlik ve yetkidir.*

- M04 · kendi kind cluster'ınız
- Her şeyin sahibi
- cluster-admin; istediğiniz namespace'i açarsınız
- Kimse hayır demez
- Her komut çalışır; Forbidden görmezsiniz
- Tek kullanıcı
- Giriş yok; kubeconfig'i kind yazar
- Sınır yok
- Kota ve LimitRange kendi kararınız
- M06 · OpenShift'te kullanıcı
- Giriş yaparsınız
- OAuth ve token; kim olduğunuz bellidir
- Yalnızca izinli olanı görürsünüz
- Projeniz, rolünüz, Forbidden mesajı
- İki kapı, bir API
- Web Console ve oc aynı API'ye gider
- Kota vardır
- Projenin ResourceQuota ve LimitRange'i

**Ana mesaj:** M04 bilginizin neredeyse tamamı geçerli; değişen araç değil, yetkidir.

::: notes
Süre: 3 dk.
M04'te kind ile kurduğunuz cluster'da her şeyin sahibi sizdiniz. Bugünden itibaren bir kullanıcısınız: giriş yapıyorsunuz, yalnızca size izin verilen şeyleri görüyorsunuz ve bir kota altında çalışıyorsunuz. Bir kurumda OpenShift'e ilk erişim aldığınızda yaşayacağınız deneyim tam olarak bu.
Güzel haber: M04'teki Pod, Deployment, Service, Namespace bilginiz burada aynen geçerli. oc, kubectl'in yaptığı her şeyi yapar. Yeni olan şey kimlik ve yetki.
Kapsam sınırı: OpenShift Local'ı kurmuyoruz; kurulum ENV-01 kılavuzunda. Build ve Route ayrıntısı M07, yapılandırma M08, kullanıcı ve rol yönetimi M10, OAuth ayrıntısı M31'de.
Soru: M04'te cluster-admin olmanın size ne kolaylık, ne kötü alışkanlık kazandırdığını düşünüyorsunuz?
:::

## 3. Bu modülün sonunda neler yapabileceksiniz?
<!-- type: cards -->

- H1 · Console
- Birleşik görünümde gezinir; durum, log, event ve YAML'ı bulur.
- H2 · oc ve giriş
- oc'u kurar, token ile girer ve token'ı sır olarak korur.
- H3 · Project
- Project ile Namespace'i açıklar; geçiş yapar; admin, edit, view'u ayırt eder.
- H4 · İnceleme
- oc ile kubectl ilişkisini açıklar; get, describe, logs, rsh, explain ile inceler.
- H5 · Katalog
- Katalogdan uygulama dağıtır; oluşan kaynakları listeler.
- H6 · Sınırlar
- Sandbox yetki ve kotasını can-i ile belirler; Forbidden'ı yorumlar.

**Ana mesaj:** Her hedef bir labla ölçülür: H1 → LAB-06-01 ... H6 → LAB-06-06.

::: notes
Süre: 2 dk.
Altı hedef, fiillere dikkat edin: gezinir, kurar ve girer, açıklar, inceler, dağıtır, belirler. Her biri bir labla ölçülüyor ve quizde karşılığı var.
İzlenebilirlik: H1 LAB-06-01'de, H2 LAB-06-02 ve LAB-06-07'de, H3 LAB-06-03'te, H4 LAB-06-04'te, H5 LAB-06-05'te, H6 LAB-06-06'da. Mini proje hepsini bir rapor içinde birleştirir.
Vurgu: modülün sonunda bir ortamda neyi yapıp neyi yapamayacağınızı tahminle değil kanıtla söyleyeceksiniz.
Soru: Bu altı hedeften hangisi işinizde en çok işe yarayacak?
:::

## 4. Altı durak, yedi lab
<!-- type: chevrons -->

*Her durak bir lab ile biter; sıra konu anlatımı → demo → lab.*

- Ortam ve Console
- ENV-00, ENV-01, Console
- oc ve giriş
- Kurulum, token, context
- Project
- Namespace, roller
- İnceleme
- oc ve kubectl, get, logs
- Katalog
- İlk uygulama, kaynak zinciri
- Sınırlar
- Sandbox, can-i, Forbidden
- LAB-06-01
- LAB-06-02
- LAB-06-03
- LAB-06-04
- LAB-06-05
- LAB-06-06
- LAB-06-07 (yalnızca ENV-01): OpenShift Local'a ilk bağlantı; ilk durağın önünde.

**Ana mesaj:** ENV-01 kullanıyorsanız önce LAB-06-07; hiçbir lab ENV-01'i zorunlu kılmaz.

::: notes
Süre: 1 dk.
Gündem altı durak. Her durağın altında ona bağlı lab var: Console turu, oc kurulumu ve giriş, Project ve Namespace, oc ile inceleme, katalogdan ilk uygulama ve en sonda yetki ve kota keşfi.
ENV-01 kullanan sınıfta LAB-06-07 en başa eklenir: OpenShift Local'a ilk bağlantı. Yalnızca Sandbox kullananlar bu labı atlar.
Önemli zamanlama kararı: LAB-06-02 en çok vakit alan labdır. Mümkünse bir önceki dersin sonunda oc kurulumunu ödev verin; derste yalnızca giriş ve context doğrulamasını yapalım.
Soru: Developer Sandbox hesabınız etkin ve süresi dolmamış mı? 30 günden fazla geçtiyse yeni başvuru gerekir.
:::

## 5. ENV-00 mı, ENV-01 mi?
<!-- type: compare -->

*Bu modülün labları iki ortamdan biriyle tamamlanır; farklar her labda yazılıdır.*

- ENV-00 · Developer Sandbox
- Nerede
- Red Hat'in paylaşımlı cluster'ı; tarayıcıdan
- Kullanıcı ve proje
- Tek proje: <KULLANICI>-dev; yeni proje beklenmez
- Süre
- 30 gün; 12 saat çalışan Pod'lar durdurulur
- Maliyet
- Ücretsiz
- ENV-01 · OpenShift Local
- Kursun GCP RHEL 10.3 VM'i; tek node
- Kullanıcılar
- developer ve kubeadmin; proje açabilirsiniz
- Siz silene kadar; her oturumda crc start
- VM çalıştığı sürece ücretli; ders sonunda durdurun
- ve

**Ana mesaj:** Sandbox kısıtlı kullanıcıyı, OpenShift Local yönetici bakışını öğretir: ikisi birlikte en iyisi.

::: notes
Süre: 4 dk.
İki ortamımız var. Developer Sandbox, Red Hat'in paylaşımlı cluster'ında size verilen tek proje: ücretsiz, 30 gün, tarayıcıdan erişim. Gerçek bir kurumdaki kısıtlı kullanıcı deneyimini yaşatır.
OpenShift Local, kursta GCP üzerindeki bir RHEL 10.3 VM'inde çalışan tek node'lu OpenShift. developer ve kubeadmin kullanıcıları var, proje açabilirsiniz. Ama VM çalıştığı sürece ücretli: her oturumun sonunda crc stop ve VM'i durdurmayı unutmayın. Bu materyal fiyat vermez.
Hangisini seçmeli? Yalnızca tarayıcı ve zayıf bir bilgisayar varsa ENV-00. Bütçesi olan ve kursun VM'ine erişimi olanlar ikisini birlikte kullanmalı. ENV-01 adımlarının provası henüz yapılmadı; ENV-01 çıktıları örnek.
Soru: Sizin için hangisi daha uygun ve neden?
:::

## 6. Hangi lab hangi ortamda, ne fark ediyor?
<!-- type: table -->

*Hiçbir lab ENV-01'i zorunlu kılmaz; ENV-00'da yapılamayan adımlar labda açıkça yazılıdır.*

- Lab
- ENV-00 Sandbox
- ENV-01 OpenShift Local
- LAB-06-07 İlk bağlantı
- Atlanır
- Diğer lablardan önce
- LAB-06-01 Console turu
- Tam
- Tam; Console SOCKS tüneliyle
- LAB-06-02 oc kurulumu
- Kendi bilgisayarınıza kurulum, token ile giriş
- VM'de hazır oc, developer ile giriş
- LAB-06-03 Project
- Proje açma reddedilir; gözlem
- Tam: oluşturma, geçiş, silme
- LAB-06-04 İnceleme
- LAB-06-05 Katalog
- Tam (katalog doğrulanmalı)
- Tam; Route'a tünelle erişim
- LAB-06-06 Challenge
- Birincil ortam
- developer ile karşılaştırma

**Ana mesaj:** Yalnızca Sandbox kullanan öğrenci LAB-06-07'yi atlar; geri kalan her lab iki ortamda da vardır.

::: notes
Süre: 3 dk.
Bu tablo her labın iki ortamdaki farkını özetliyor. Üç önemli fark: LAB-06-02'de Sandbox öğrencisi oc'u kendi bilgisayarına kurar, ENV-01'de VM'deki hazır oc kullanılır. LAB-06-03'te Sandbox'ta proje oluşturma reddedilir ve bu reddi yorumlarsınız, ENV-01'de tam akışı uygularsınız. LAB-06-06 Sandbox için birincil lab; ENV-01'de developer ile karşılaştırma yapılır.
Ayrıca ENV-01'de Console ve Route adreslerine Mac'ten SOCKS tüneliyle erişilir; bu ayrıntı ENV-01 kılavuzunda.
Soru: Kendi ortamınızda hangi lab satırı sizin için en çok farklılaşıyor?
:::

## 7. Developer perspektifi artık varsayılan değil
<!-- type: compare -->

*4.22 ve 5.0 belgeleri: perspektifler birleşmiştir; yerleşim ve menüler iki sürümde aynıdır.*

- 4.19 öncesi (kitaplar, videolar)
- İki perspektif
- Administrator ve Developer; sol üstteki menüyle geçiş
- Developer'da
- +Add, Topology, Observe, Search
- Geliştirici beklentisi
- Developer seçilir, iş biter
- 4.19 sonrası: 4.22 ve 5.0
- Tek birleşik menü
- Topology ve katalog bu menünün içinde
- Menü yetkiye göre
- Compute yalnızca node listeyebilene görünür
- Developer görünümü kapalı
- Yalnızca cluster-admin açar

**Ana mesaj:** Developer görünümünü bulamıyorsanız bozuk bir şey yok: birleşik menüdeki yolları kullanın.

::: notes
Süre: 4 dk.
Bu slayt modülün en önemli uyarısı. İnternetteki eski videolarda ve kitaplarda Console'un iki perspektifi anlatılır: Administrator ve Developer; sol üstteki bir menüyle geçilir. OpenShift 4.19 ile bu düzen değişti. Belgelerin ifadesiyle perspektifler birleşti, Developer perspektifi varsayılan olarak etkin değil.
Pratikte: tek bir menü var; Topology ve katalog da bu menüde. Menüde ne gördüğünüz yetkinize bağlı. Developer görünümü hâlâ var ama bir cluster-admin'in açması gerekiyor. 5.0'da görsel tema değişti ama yerleşim ve menüler aynı.
Dikkat: Sandbox'ı Red Hat yönetir; Developer görünümünü açmış olabilir. Sandbox'taki gerçek durum doğrulanmalı. Bu yüzden her adımda önce birleşik yolu, sonra varsa Developer yolunu veriyoruz.
Soru: Eski bir videoda gördüğünüz Developer perspektifi sizin ekranınızda yoksa ne yaparsınız?
:::

## 8. Sol menüde ne görürsünüz? Yetkiye ve izlemeye bağlı
<!-- type: board -->

*Menü yolları OpenShift 4.22 ve 5.0 kaynaklarından doğrulandı (2026-12-08).*

- Herkes görür
- Bu modülde kullanacaklarınız
- Home: Projects, Search, API Explorer, Events
- Ecosystem: Software Catalog
- Workloads: Topology, Pods, Deployments
- Networking: Services, Routes
- Storage ve Builds
- İzlemeye bağlı
- Bileşen kapalıysa görünmez
- Observe: metrikler, uyarılar
- Home → Overview panosu
- Pod sayfasında Metrics sekmesi
- OpenShift Local'da izleme kapalı: doğrulanmalı
- Yetkiye bağlı
- Sandbox'ta büyük kısmı görmezsiniz
- Compute: Nodes, Machines
- User Management: Users, Groups, Roles
- Administration: Cluster Settings
- Developer görünümünü açma: cluster-admin

**Ana mesaj:** "Bu menü bende yok" çoğu zaman hata değil, yetkidir; oc auth can-i list nodes ile doğrulayın.

::: notes
Süre: 3 dk.
Birleşik menünün ana bölümleri. Yeşil sütun herkesin gördüğü ve bu modülde kullanacağımız yerler: Home altında Projects, Search, API Explorer ve Events; Ecosystem altında Software Catalog; Workloads altında Topology, Pods ve Deployments; Networking altında Services ve Routes.
Turuncu sütun izlemeye bağlı: Observe ve Home altındaki Overview panosu izleme bileşenleri çalışıyorsa görünür. OpenShift Local'da izleme varsayılan olarak kapalı; açmak ek bellek ister.
Kırmızı sütun yetkiye bağlı: Compute bölümü yalnızca node listeleyebilen kullanıcılara görünür, yani Sandbox'ta görmezsiniz. Bu bir hata değil, beklenen sınır; LAB-06-06'da kanıtlayacaksınız.
Soru: Menüde Compute yoksa bunun nedeni ne olabilir ve bunu hangi komutla doğrularsınız?
:::

## 9. Üst çubukta üç düğme: +, ? ve kullanıcı adınız
<!-- type: diagram -->

*Menüden bağımsızdırlar; her sayfada aynı yerdedirler.*

- OpenShift Web Console
- +
- ?
- kullanıcı
- + · Quick create
- Import YAML · Import from Git · Container images
- ? · Yardım
- Command line tools (oc indirme) · Quick starts · Documentation · About
- Kullanıcı adınız
- Copy login command · User preferences · Log out
- User preferences: dil, tema ve açılışta hangi projeyle başlayacağınız; 5.0'da yüksek kontrast kipi.

**Ana mesaj:** oc'u indirmek için ? → Command line tools; giriş komutu için kullanıcı adı → Copy login command.

::: notes
Süre: 3 dk.
Console'un en üstündeki çubukta menüden bağımsız üç yer var. Artı simgesi hızlı oluşturma menüsü: Import YAML, Import from Git ve Container images. Soru işareti yardım menüsü; oc indirme sayfası olan Command line tools burada. Kullanıcı adınız: Copy login command, User preferences ve Log out.
Kullanıcı tercihlerinden Console'un dilini, temasını ve açılışta hangi projeyle başlayacağını seçebilirsiniz.
Uyarı: Copy login command bir token üretir. Sınıfta projeksiyondayken Display Token sayfasını açmayın; bunu birazdan oc login bölümünde ayrıntılı göreceğiz.
Soru: oc'u indirmek için Console'da nereye bakarsınız?
:::

## 10. Her kaynak sayfasında aynı sekmeler: bir kez öğrenin
<!-- type: table -->

*Console'da yaptığınız her şey arka planda bir API çağrısıdır; her sekmenin bir oc karşılığı var.*

- Sekme
- Ne gösterir
- oc karşılığı
- Details
- Ad, etiketler, sahibi, durum, kopya sayısı
- oc describe (üst kısmı), oc get -o wide
- YAML
- Nesnenin tam hali; düzenleyip Save
- oc get -o yaml, oc edit
- Pods (Deployment'ta)
- Bu Deployment'ın Pod'ları
- oc get pods -l ...
- Logs (Pod'da)
- Container çıktısı; birden çok container seçici
- oc logs
- Events
- Nesneyle ilgili son olaylar
- oc describe (alt kısmı), oc get events
- Terminal (Pod'da)
- Container içinde bir kabuk
- oc rsh, oc exec -it

**Ana mesaj:** Pod'un Terminal sekmesi ile üst çubuktaki web terminali farklıdır; web terminali Operator ister.

::: notes
Süre: 3 dk.
Pod, Deployment, Service gibi her nesnenin sayfası benzer sekmelerden oluşur: Details, YAML, Events; Pod'da Logs ve Terminal; Deployment'ta Pods. Bir kez öğrendiğinizde hepsinde aynı yerden bakarsınız. Sağ sütun her sekmenin oc karşılığı: Console ve oc aynı API'ye gittiği için bilgi aynı.
Pod'un Terminal sekmesi container içinde komut çalıştırır; pods/exec yetkisi yeter. Üst çubuktaki web terminali ise kendi Pod'unda oc kurulu bir terminal açan ayrı bir özellik; Web Terminal Operator'ın kurulu olmasını gerektirir ve Sandbox'ta kurulu olup olmadığı doğrulanmalı.
Soru: Bir Pod'un neden başlamadığını Console'da hangi iki sekmeye bakarak anlarsınız?
:::

## 11. Demo D1: Console'da yön bulma (6 dk)
<!-- type: flow -->

*Eski videolardaki Developer perspektifi farkını baştan açıklayın.*

- ? → About
- 1 · Sürümü bulun
- Yardım menüsünden About: 4.19 veya üzeri olmalı.
- Project: <proje>
- 2 · Projeyi seçin
- Project seçici, hangi projeyi gördüğünüzü belirler.
- Workloads → Topology
- 3 · Topology
- Daire = Deployment; tıklayınca ayrıntı paneli açılır.
- Pod → Logs · Events
- 4 · Pod sekmeleri
- Details, YAML, Logs, Events; Terminal ile id.

**Ana mesaj:** Console'daki Project seçici ile oc project birbirinden bağımsızdır.

::: notes
Süre: 6 dk.
Eğitmen demosu D1. Sırayla gösterin: yardım menüsünden About ile sürümü, ardından Project seçiciyi ve kendi projemizi, sonra Workloads altında Topology'yi ve bir Deployment dairesini, en sonda bir Pod'un Details, YAML, Logs ve Events sekmelerini.
Kritik uyarı: Copy login command ve Display Token sayfaları açılmaz; ekran paylaşımında token görünmesin. İsterseniz ENV-01'de Developer görünümünü açıp kapatmayı (cluster ayarı, kubeadmin) 4 dakikalık ek demo olarak gösterebilirsiniz; Sandbox'ta yapılamaz.
Vurgu: Project seçici Console'a, oc project terminale aittir; birini değiştirmek diğerini değiştirmez.
Soru: Topology'deki daire ile Workloads altındaki Deployments sayfası aynı nesne mi?
:::

## 12. LAB-06-07 — OpenShift Local'a İlk Bağlantı ve Sağlık Kontrolü
<!-- type: lab -->

- LAB-06-07
- OpenShift Local'a İlk Bağlantı ve Sağlık Kontrolü
- Süre
- ~20 dk (crc start hariç)
- Ortam
- ENV-01 · GCP VM
- Yetki
- developer; gözlem: kubeadmin
- Tür
- Rehberli
- Bu labda
- GCP VM'i başlatın ve bağlanın
- crc start ile cluster'ı açın
- oc'u hazırlayın, developer ile girin
- kubeadmin ile yalnızca sağlık gözlemi
- crc stop ve VM'i durdurun (maliyet)
- Başarı ölçütü: crc status Running; developer girişi başarılı; Console açıldı; ders sonunda cluster ve VM durduruldu.

**Ana mesaj:** crc status Running; developer girişi başarılı; Console açıldı; ders sonunda cluster ve VM durduruldu.

::: notes
Süre: 20 dk.
Lab dosyası: labs/LAB-06-07-openshift-local-first-connection.md. Yalnızca ENV-01 kullanan sınıfta ve diğer lablardan önce yapılır; ENV-00 öğrencileri atlar. Lab kurulum yapmaz: kurulum ENV-01 kılavuzunda ve bu labın ön koşulu. Süre tahminidir, crc start bekleme süresi hariç.
Dersten 15 dakika önce öğrencilerden VM'i ve crc start'ı başlatmalarını isteyin. kubeadmin yalnızca gözlem için kullanılır; oturum sonunda crc stop ve VM'in durdurulması bir maliyet uyarısıdır: öğrencilerle birlikte teyit edin.
Uyarı: sertifika uyarısına y demek yalnızca bu lab ortamı için uygundur.
Soru: Ders sonunda VM'i durdurmazsanız ne olur?
:::

## 13. LAB-06-01 — Web Console Turu
<!-- type: lab -->

- LAB-06-01
- Web Console Turu
- Süre
- 30 dk
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- Console'u açın, sürümü not edin (About)
- Üst çubuğu ve sol menüyü tanıyın
- Import YAML ile hello-console Deployment'ı oluşturun
- Topology'de ölçekleyin; Deployments sayfasında bulun
- Pod'un Details, YAML, Logs, Events, Terminal sekmeleri
- Başarı ölçütü: hello-console 2 Pod; log, event ve YAML Console'da bulundu; Terminal'de id çıktısı uid=0 değil.

**Ana mesaj:** hello-console 2 Pod; log, event ve YAML Console'da bulundu; Terminal'de id çıktısı uid=0 değil.

::: notes
Süre: 30 dk.
Lab dosyası: labs/LAB-06-01-web-console-tour.md. Öğrenci YAML ile küçük bir Deployment oluşturur; aynı iş yükünü Topology'de, Deployments sayfasında, Pod sayfalarında ve aramada bulur. Bu, iki perspektifin yerine birleşik menüde aynı nesnenin yerini göstermektir.
Adım 10 (Developer görünümünü aç/kapat) yalnızca ENV-01'de ve kubeadmin ile; sınıfta demo olarak gösterip labda atlayabilirsiniz. Adım 9 (User preferences) kısaltılabilir.
Sık hata: yanlış projede çalışmak ve Console'daki Project seçiciyi unutmak.
Soru: Topology'deki daire ile Deployments sayfası aynı nesne mi? Kanıtınız ne?
:::

## 14. oc nereden iner, hangi paketi seçersiniz?
<!-- type: diagram -->

*Tek bir çalıştırılabilir dosyadır; kurulum onu PATH üzerindeki bir dizine koymaktır.*

- Üç resmî yol
- Console → ? → Command line tools
- Önerilen: bağlandığınız cluster'ın sürümü
- Customer Portal veya Hybrid Cloud Console
- Cluster'a henüz erişim yoksa; hesapla giriş
- Resmî istemci aynası (mirror)
- Betikle belirli sürüm; ENV-01 kılavuzu bunu kullanır
- Hangi paket?
- uname -m = arm64
- macOS ARM 64 (Apple silicon)
- uname -m = x86_64
- macOS x86_64 (Intel)
- Linux x86_64
- Ayarlar → Hakkında
- Windows (.zip)

**Ana mesaj:** Sandbox'ta da ? → Command line tools yolunu kullanın: cluster sürümüne uygun oc'u verir.

::: notes
Süre: 3 dk.
oc, OpenShift'in komut satırı istemcisi; tek bir çalıştırılabilir dosya. İndirdiğiniz arşivde yanında aynı sürüme uygun bir kubectl de gelir.
Üç resmî yol var. Önerilen: Console'da soru işaretinden Command line tools; bağlandığınız cluster'ın sürümüne uygun oc'u verir ve Sandbox'ta da bunu kullanıyoruz. İkincisi Customer Portal veya Hybrid Cloud Console: cluster'a henüz erişiminiz yoksa. Üçüncüsü resmî istemci aynası: betikle belirli sürüm indirmek için; ENV-01 kılavuzu bunu kullanır.
Hangi paket? uname -m komutuyla mimarinizi öğrenin: Apple silicon için arm64, Intel için x86_64. Arşiv adları aynada ve Console'da farklı görünebilir; gördüğünüz gerçek sayfayı field-notes dosyasına yazın, doğrulanmalı.
Soru: Bilgisayarınızın mimarisini hangi komutla öğrenirsiniz?
:::

## 15. Dört adımda kurulum: yönetici yetkisi gerekmez
<!-- type: flow -->

*Bütün işletim sistemlerinde aynı fikir; ayrıntılı komutlar LAB-06-02'dedir.*

- openshift-client-*
- 1 · İndirin
- Arşivi indirin; Console'dan doğru sürüm.
- tar -xzf ARŞİV
- 2 · Açın
- Arşivde oc ve kubectl birlikte gelir.
- mv oc ~/bin/
- 3 · PATH'e koyun
- Ev dizininde ~/bin yeter; Windows'ta PATH'e ekleyin.
- oc version --client
- 4 · Deneyin
- Yeni bir terminal açın; yalnızca istemciyi sorun.

**Ana mesaj:** oc: command not found çoğunlukla PATH'e eklenmemiş ya da yeni terminal açılmamıştır.

::: notes
Süre: 3 dk.
Kurulumun dört adımı her işletim sisteminde aynı: arşivi indirin, açın, oc dosyasını PATH üzerindeki bir dizine taşıyın, yeni bir terminalde deneyin. Yönetici yetkisi gerekmez: oc kendi ev dizininize kurulur.
Sık takılma noktaları: macOS'ta tarayıcıyla indirilen dosya karantinaya alınır, 'developer cannot be verified' uyarısı çıkar; yalnızca resmî adresten indirdiyseniz xattr ile karantina işareti kaldırılır. Windows'ta PATH ayarı ve PowerShell. Kurumsal proxy arkasında x509 hatası. Bunlar LAB-06-02'nin sorun giderme bölümünde.
Zamanlama kararı: bu lab sınıfta en çok vakit alandır. Kurulumu ödev yapıp derste yalnızca giriş ve context doğrulamasını birlikte yapın.
Soru: oc: command not found hatasında ilk hangi iki şeye bakarsınız?
:::

## 16. oc version: üç sürüm yan yana
<!-- type: diagram -->

*Resmî öneri: oc sürümü cluster sürümüyle aynı olsun.*

- Örnek çıktı · 5.0 cluster'ı, girişten sonra
- oc version
- Client Version: 5.0.0
- Kustomize Version: v5.6.0
- Server Version: 5.0.0
- Kubernetes Version: v1.36.5
- Client Version
- Sizin oc'unuz
- Server Version
- OpenShift sürümü
- Kubernetes Version
- OpenShift'in içindeki Kubernetes
- Giriş yapmadıysanız yalnızca istemci satırlarını ve bir bağlantı hatası görürsünüz: önce oc login.
- Kontrol: Client Version ile Server Version aynı X.Y mi? (LAB-06-02 doğrulama tablosu)

**Ana mesaj:** Eski oc yeni özellikleri kullanamaz; yeni oc eski cluster'ın desteklemediği seçenekler sunabilir.

::: notes
Süre: 2 dk.
oc version üç şey gösterir: Client Version sizin oc'unuz, Server Version OpenShift sürümü, Kubernetes Version OpenShift'in içindeki Kubernetes. Çıktı bir örnektir; Kustomize sürümü örnek değerdir.
Resmî belgeye göre en iyisi oc sürümünün cluster sürümüyle aynı olması; uyumluluk matrisi aynı X.Y için tam uyumu söyler. M04'teki kubectl sürümü OpenShift'in Kubernetes sürümüyle bir veya iki alt sürüm farklı olabilir; OpenShift'te oc arşivinden gelen kubectl'i kullanın.
Giriş yapmadan oc version çalıştırırsanız sunucu satırı yoktur; bu bir hata değil, giriş yapılmadığının işaretidir.
Soru: Client ve Server sürümü farklıysa ne olabilir?
:::

## 17. oc login: üç yol, üç durum
<!-- type: table -->

*Sandbox'ta token yolu: kullanıcı adınız → Copy login command → Display Token.*

- Yol
- Komut
- Ne zaman
- Kullanıcı adı ve parola
- oc login -u developer https://api.crc.testing:6443
- Parola tabanlı cluster: OpenShift Local
- Token
- oc login --token=<TOKEN> --server=<API_ADRESİ>
- Kurumsal SSO cluster'ları; Developer Sandbox
- Tarayıcıyla
- oc login <API_ADRESİ> --web
- Token'ı komut satırına yazmadan; tarayıcısı olan makinede
- Varsayılan token ömrü 24 saat; OpenShift Local'da 365 gün; Sandbox'taki süre doğrulanmalı.

**Ana mesaj:** --web geçici yerel bir HTTP sunucusu açar: çok kullanıcılı paylaşımlı makinelerde dikkatli kullanın.

::: notes
Süre: 3 dk.
Üç giriş yolu. Parola tabanlı cluster'larda, örneğin OpenShift Local'da, kullanıcı adı ve parola. Kurumsal tek oturum açma kullanan cluster'larda ve Developer Sandbox'ta token. Üçüncüsü tarayıcıyla giriş: token'ı komut satırına hiç yazmazsınız; ama oc bilgisayarınızda geçici bir yerel HTTP sunucusu açar; çok kullanıcılı paylaşımlı makinelerde dikkatli olun ve tarayıcısı olmayan GCP VM'de bu yol uygun değil.
Sandbox'ta token yolu: Console'da kullanıcı adınıza tıklayıp Copy login command; açılan sekmede Display Token. Sayfada token ve hazır bir oc login komutu çıkar.
Varsayılan token ömrü 24 saat; cluster yöneticisi değiştirebilir. Süresi dolan token Unauthorized hatası verir ve yeniden giriş yeterlidir.
Soru: Sınıfta projeksiyon açıkken Display Token sayfasını açmak neden yanlış?
:::

## 18. Token bir paroladır: geçmişe yazmadan girin
<!-- type: diagram -->

*Token'ı bilen herkes, geçerli olduğu sürece sizin yerinize her şeyi yapabilir.*

- Riskli: token kabuk geçmişine yazılır
- oc login --token=<TOKEN> --server=<API_ADRESİ>
- Güvenli: token yalnızca bellekte
- read -rs OC_TOKEN
- oc login --token="$OC_TOKEN" \
-    --server=<API_ADRESİ>
- unset OC_TOKEN
- Ekranda göstermeyin
- Paylaşım, ekran görüntüsü, sohbet, e-posta
- Geçmişe yazılır
- bash_history, zsh_history, PSReadLine
- oc logout
- Token'ı sunucudan da siler
- kubeconfig paylaşılmaz
- ~/.kube/config token içerir; Git'e girmez
- Kontrol: token geçmişte kalmadı mı? history ile sha256 kalıbını arayın; çıktı yoksa temiz.

**Ana mesaj:** Sızdıysa oc logout: token sunucudan da silinir. Örnek komutlarda yalnızca yer tutucu kullanın.

::: notes
Süre: 4 dk.
Token bir paroladır: onu bilen herkes geçerli olduğu sürece sizin yerinize her şeyi yapabilir. Dört kural.
Bir: ekran paylaşımında, ekran görüntüsünde, sohbette, e-postada göstermeyin. İki: oc login --token komutunu doğrudan yapıştırırsanız token kabuk geçmişine yazılır. Çözüm: read -rs ile token'ı gizli okuyup bir değişkene koymak. Dikkat edin: -s yazdığınızı göstermez; geçmişe yalnızca dolar OC_TOKEN yazılır, token'ın kendisi değil. İşiniz bitince unset ile değişkeni silin. Üç: sızdıysa oc logout; bu komut token'ı sunucudan da siler. Dört: token kubeconfig dosyasına yazılır; o dosyayı paylaşmayın, Git'e koymayın.
LAB-06-02'nin doğrulama adımında history ile geçmişte sha256 kalıbı aranır; çıktı yoksa temizsiniz. Slayttaki komutlar yer tutucu içerir; gerçek token hiçbir slayta ve lab raporuna yazılmaz.
Soru: Hangi iki yerde token'ınız farkında olmadan kalmış olabilir?
:::

## 19. Girişten sonra ilk iş: kim, nerede, hangi projede?
<!-- type: diagram -->

*Her terminal oturumunun başında üç saniyelik kontrol; yanlış cluster ve proje hatalarını önler.*

- Örnek çıktı · ENV-01, developer
- oc whoami
- developer
- oc whoami --show-server
- https://api.crc.testing:6443
- oc whoami --show-context
- lab06-a/api-crc-testing:6443/developer
- oc project
- Using project "lab06-a" on server
- whoami
- Hangi kullanıcıyla girdiniz?
- whoami --show-server
- Hangi cluster'a bağlısınız? kind mı, Sandbox mı?
- whoami --show-context
- kubeconfig'teki etkin bağlam
- project
- Etkin proje; -n vermezseniz işlem burada
- oc whoami -t token'ı yazar: sınıfta, ekran paylaşırken çalıştırmayın.

**Ana mesaj:** Alışkanlık: oc whoami · oc whoami --show-server · oc project, ardından işe başlayın.

::: notes
Süre: 3 dk.
Girişten sonra ilk iş nerede olduğunuzu doğrulamak. Bu dört komutu alışkanlık yapın. whoami hangi kullanıcıyla girdiğinizi söyler. whoami show-server hangi cluster'a bağlı olduğunuzu: M04'teki kind cluster'ı mı, Sandbox mı, OpenShift Local mı? Cevap burada. show-context kubeconfig'teki etkin bağlamın adını verir; kubectl config current-context ile aynı bilgi. project etkin projeyi söyler.
Slayttaki çıktı ENV-01'den bir örnek; sizde adlar farklı olacak. Kullanıcı ve proje adlarınız Sandbox'ta size özgüdür, kopyalayıp paylaşırken maskeleyin.
Demo D2 (7 dk): güvenli girişi, context ayrımını ve scripts/m06/preflight.sh salt okunur ön kontrol betiğini gösterin. kubectl config current-context ile aynı dosyayı okuduklarını kanıtlayın.
Soru: oc whoami --show-server sonucu sizi hangi hatadan kurtarabilir?
:::

## 20. oc ve kubectl aynı dosyayı okur: tuzak context'tedir
<!-- type: diagram -->

*oc login, ~/.kube/config dosyasına cluster, kullanıcı ve bunları bağlayan context yazar.*

- oc
- login · project
- kubectl
- M04 aracı
- ~/.kube/config
- kind-m04
- crc-developer
- * lab06-a/…/developer
- M04 kind cluster'ı
- Route yok; OpenShift API'leri yok
- OpenShift Local
- ENV-01
- Etkin: OpenShift
- Sandbox veya OpenShift Local
- En sık hata: kind-m04'te kalıp oc get routes çalıştırmak: "the server doesn't have a resource type routes".
- Çözüm her zaman aynı: oc whoami --show-server ile nerede olduğunuza bakın; oc config use-context ile geçin.

**Ana mesaj:** İkisi ayrı cluster'lara bağlı değildir: etkin context hangisiyse ikisi de oraya gider.

::: notes
Süre: 3 dk.
oc login, M04'te tanıdığınız kubeconfig dosyasına üç kayıt ekler: bir cluster, bir kullanıcı ve bunları bağlayan bir context. oc'un ürettiği context adları proje, sunucu adı ve kullanıcıyı içerir; tam biçimi doğrulanmalı.
Çok önemli nokta: M04'ün kind-m04 context'i aynı dosyada durabilir. oc ile kubectl aynı dosyayı okur; ikisi ayrı cluster'a bağlı değildir. Etkin context hangisiyse ikisi de oraya gider. Yıldız etkin context'i gösterir.
En sık hata: kind cluster'ında kalıp oc get routes demek; cluster'ın böyle bir kaynak türü yok. Çözüm her zaman whoami show-server. Bağlam değiştirmek için oc config use-context.
Soru: oc get routes komutu 'resource type routes yok' derse cluster bozuk mu?
:::

## 21. Console ve oc aynı kapıdan girer
<!-- type: diagram -->

*Her tıklama ve her komut, token ile API sunucusuna giden bir istektir.*

- Sizin bilgisayarınız
- Console
- tarayıcıda
- oc
- kubeconfig
- OAuth sunucusu
- oauth-openshift
- Kimlik sağlayıcı
- htpasswd (Local) · Red Hat SSO (Sandbox)
- 1 · giriş
- 2 · token döner
- 3 · istek + token
- API sunucusu
- RBAC
- rol bağlaması
- Kabul denetimi
- SCC · kota · LimitRange
- etcd
- rol yok → 403
- kota/SCC aşımı → ret
- 4 · kayıt

**Ana mesaj:** Console size oc'tan fazla yetki vermez; Forbidden hatası istemciden değil, sunucudan gelir.

::: notes
Süre: 5 dk.
Soldaki iki istemci aynı yere gider. Adım bir: tarayıcı ya da oc, OpenShift'in OAuth sunucusuna gider. OAuth sunucusu kimlik bilgilerinizi bir kimlik sağlayıcıya sorar: OpenShift Local'da bu developer adlı bir htpasswd sağlayıcısı, Sandbox'ta Red Hat hesabınızla tek oturum açma. Adım iki: doğrulanınca token döner; oc onu kubeconfig'e yazar, Console tarayıcı oturumunda tutar.
Adım üç: bundan sonraki her istek, bir Console tıklaması ya da bir oc komutu, token ile API sunucusuna gider. API sunucusu önce RBAC'a bakar: bu kullanıcının bu projede, bu fiil ve kaynak için rol bağlaması var mı? Yoksa 403 Forbidden. Yetki varsa kabul denetimleri çalışır: SCC, kota, LimitRange; aşım varsa yine hata. Her şey uygunsa nesne etcd'ye yazılır.
İki sonuç: Console oc'tan fazla yetki vermez, çünkü ikisi de aynı token'la aynı API'ye gider. Ve Forbidden'ın kaynağı istemci değil sunucudur: aracı değiştirmek sonucu değiştirmez. OAuth ayrıntıları M31'de.
Soru: Console'da yapamadığınız bir işlemi oc ile yapabilir misiniz?
:::

## 22. LAB-06-02 — oc Kurulumu ve Giriş
<!-- type: lab -->

- LAB-06-02
- oc Kurulumu ve Giriş
- Süre
- 30 dk (ödev önerilir)
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- Mimarinizi öğrenin, arşivi indirin
- oc'u ~/bin dizinine kurun
- Token ile geçmişe yazmadan girin
- whoami, --show-server ve oc version ile doğrulayın
- kind-m04 context'ini OpenShift'ten ayırın
- Başarı ölçütü: Client ve Server aynı X.Y; geçmişte token yok; etkin context OpenShift; kind-m04 ayrı satırda.

**Ana mesaj:** Client ve Server aynı X.Y; geçmişte token yok; etkin context OpenShift; kind-m04 ayrı satırda.

::: notes
Süre: 30 dk.
Lab dosyası: labs/LAB-06-02-install-oc-and-login.md. Atlanamaz. Yol A Sandbox için: kendi bilgisayarınıza oc kurulumu ve token ile giriş. Yol B ENV-01 için: VM'deki hazır oc ile developer girişi; Mac'e kurulum isteğe bağlı.
Kurulum bir önceki dersin sonunda ödev olarak verildiyse derste yaklaşık 15 dakikada biter; artan süreyi LAB-06-04'e aktarın. Kabuk tamamlama (Adım C) ödeve bırakılabilir.
Dolaşın ve macOS karantinası, Windows PATH, kurumsal proxy x509 hatalarına masa başı destek verin. Ekranda token'ı kimsenin göstermediğinden emin olun.
Soru: Doğrulama tablosundaki hangi satır sizin için en şaşırtıcıydı?
:::

## 23. Project, ek bilgileri olan bir Namespace'tir
<!-- type: compare -->

*Resmî tanım: Project, ek annotation'ları olan bir namespace'tir; erişim projeler üzerinden yönetilir.*

- Namespace (Kubernetes)
- Listeleme
- Cluster genelinde yetki ister; developer için Forbidden
- Oluşturma
- oc create namespace: cluster kapsamlı yetki
- Oluşturan
- Ek yetki almaz
- Ek bilgi
- Yok
- Project (OpenShift)
- oc get projects: yalnızca erişiminiz olanlar
- oc new-project: self-provisioner rolü yeter
- Projenin admin'i olur
- display-name, description, requester annotation'ları
- =

**Ana mesaj:** Her namespace bir projedir: oc get project ve oc get namespace aynı nesnenin iki görünümüdür.

::: notes
Süre: 3 dk.
Resmî tanım kısa: Project, ek annotation'ları olan bir Kubernetes namespace'idir ve normal kullanıcıların kaynaklara erişiminin yönetildiği temel birimdir. Her namespace bir proje; oc get project ile oc get namespace aynı nesnelerin iki görünümü.
Farklar kullanıcı gözüyle: namespace listelemek cluster genelinde yetki ister, developer için Forbidden döner; oc get projects ise herkes çalıştırabilir ve yalnızca erişiminiz olan projeleri döndürür. Namespace oluşturmak cluster kapsamlı yetki ister; oc new-project ise self-provisioner rolü olan herkese açık ve sizi projenin admin'i yapar. Ayrıca display-name, description, requester annotation'ları gelir.
Ad kuralı: 63 karakter, küçük harf, rakam ve tire; openshift- ve kube- ile başlayan adlar new-project ile açılamaz.
Soru: Normal bir kullanıcı neden namespace oluşturamaz ama proje oluşturabilir?
:::

## 24. Altı komut: listele, geç, oluştur, incele, sil
<!-- type: diagram -->

*oc project, M04'teki kubectl config set-context --current --namespace komutunun kısa yoludur.*

- komutlar
- oc projects
- oc project
- oc project PROJE_ADI
- oc new-project lab06-a --display-name="LAB-06 A"
- oc get project lab06-a -o yaml
- oc delete project lab06-a
- projects · project
- Erişebildiğiniz projeler
- project AD
- Etkin projeyi değiştirir
- new-project
- Proje açar; sizi admin yapar
- delete project
- İçindekilerle birlikte siler
- Sandbox'ta size verilen projeyi silmeye çalışmayın; ENV-01'de yalnızca kendi açtığınız lab projelerini silin.

**Ana mesaj:** Silmeden önce oc whoami --show-server ve oc project: oc delete project geri alınamaz.

::: notes
Süre: 3 dk.
Altı komut. oc projects erişebildiğiniz projeleri listeler ve etkin olanı işaretler. oc project etkin projeyi söyler; dash q ile yalnızca adı yazar. oc project ve proje adı etkin projeyi değiştirir; bundan sonraki komutlar tire n verilmezse orada çalışır. oc new-project bir proje talebi gönderir, projeyi şablona göre oluşturur, sizi admin yapar ve otomatik olarak yeni projeye geçirir. oc get project çıktısında requester ve UID aralığı annotation'ları var; UID aralığını M05'ten hatırlayın.
oc delete project projeyi ve içindeki her şeyi siler; önce Terminating durumuna geçer. Geri alınamaz: silmeden önce hangi cluster'da ve hangi projede olduğunuzu kontrol edin.
Soru: oc new-project çalıştırınca hangi proje etkin olur?
:::

## 25. oc new-project arkada ne yapar?
<!-- type: flow -->

*self-provisioner varsayılan olarak herkese bağlıdır; yönetici kaldırabilir.*

- oc new-project lab06-a
- 1 · Siz
- Normal kullanıcı; namespace oluşturma yetkisi yok.
- self-provisioner
- 2 · ProjectRequest
- Talep API'ye gider; self-provisioners bağlaması denetlenir.
- admin → siz
- 3 · Proje şablonu
- Namespace + annotation'lar + sizin için admin RoleBinding.
- oc project
- 4 · Sonuç
- oc sizi yeni projeye geçirir: Now using project.

**Ana mesaj:** Sandbox'ta yeni proje beklenmez: can-i create projectrequests ile kanıtlayın.

::: notes
Süre: 3 dk.
Normal bir kullanıcı Namespace oluşturamaz ama ProjectRequest oluşturabilir. Bunun nedeni self-provisioner cluster rolünün, self-provisioners adlı bir cluster rol bağlamasıyla bütün kimliği doğrulanmış kullanıcılara verilmiş olması. Yönetici bu bağlamayı kaldırarak kullanıcıların kendi projelerini açmasını engelleyebilir; proje şablonunu değiştirerek her yeni projeye otomatik kota ve ağ politikası ekleyebilir. Bu ayrıntı M10'da.
Bu yüzden iki ortamda farklı sonuç görürsünüz: ENV-01'de developer ile new-project çalışır. Sandbox'ta size tek proje verilir ve yeni proje açmanız beklenmez; LAB-06-03'te bunu can-i create projectrequests ile kanıtlarsınız. Gerçek sonuç doğrulanmalı.
Soru: Bir kurumda yeni proje açma yetkisini neden kısıtlamak isteyebilirsiniz?
:::

## 26. Projede kim ne yapabilir: admin, edit, view
<!-- type: board -->

*Erişim, rol bağlamalarıyla (RoleBinding) verilir: oc get rolebindings. Ayrıntı M10'da.*

- admin
- Projeyi yönetir
- Her nesneyi görür ve değiştirir
- Rol ve rol bağlamalarını yönetir
- Projeyi başkalarıyla paylaşabilir
- Kotayı değiştiremez
- edit
- Çoğu nesneyi değiştirir
- Deployment, Service, Route, ConfigMap, Secret
- Oluşturur, değiştirir, siler
- Rolleri ve bağlamaları göremez
- Değiştiremez
- view
- Yalnızca okur
- Çoğu nesneyi görür
- Hiçbir şeyi değiştiremez
- Güvenli keşif için ideal

**Ana mesaj:** ENV-01'de projede admin, Sandbox'ta edit beklenir; gerçeği oc ile görün.

::: notes
Süre: 3 dk.
Bir projeye erişim rol bağlamalarıyla verilir. Günlük hayatta üç hazır rol karşınıza çıkar. admin: projedeki her nesneyi görür ve değiştirir, rolleri ve bağlamaları yönetir, yani projeyi başkalarıyla paylaşabilir; ama kotayı değiştiremez. edit: çoğu nesneyi oluşturur, değiştirir, siler; ama rolleri ve bağlamaları göremez. view: çoğu nesneyi görür, hiçbir şeyi değiştiremez ve bağlamaları da göremez.
Ayrıca cluster-admin, self-provisioner, basic-user, cluster-reader gibi roller var; M10'da. Console'da aynı bilgi proje sayfasındaki RoleBindings sekmesinde.
Sandbox şablonu kullanıcıya edit rolüne ek olarak kendi projesinde rol yönetebilen rbac-edit adlı bir rol verir; bu yüzden bağlamaları görebilmeniz beklenir ama doğrulanmalı.
Soru: Bir meslektaşınıza yalnızca bakması için hangi rolü verirsiniz?
:::

## 27. Bu projelerde iş yükü çalıştırmayın
<!-- type: diagram -->

*Cluster bileşenleri içindir; resmî belgeye göre SCC, Pod güvenlik denetimi ve kota burada çalışmaz.*

- Dokunmayın
- default
- kube-system
- kube-public
- openshift
- openshift-*
- Kendi işiniz için kendi projenizi kullanın.
- Denetimler kapalı
- SCC, Pod güvenliği ve kota bu projelerde çalışmaz
- crc-admin tuzağı
- kubeadmin bağlamının NAMESPACE sütunu: default
- Önce bakın
- oc project ve oc whoami --show-server
- oc new-project ile openshift- veya kube- ile başlayan ad açılamaz; bu adlar rezervdir.

**Ana mesaj:** Önce oc project: kubeadmin bağlamı varsayılan olarak default projesindedir.

::: notes
Süre: 2 dk.
default, kube-system, kube-public, openshift ve openshift- ile başlayan projeler cluster bileşenleri içindir; bunlarda iş yükü çalıştırmayın. Resmî belgeye göre bu yüksek ayrıcalıklı projelerde SCC, Pod güvenlik denetimi ve kota gibi denetimler çalışmaz; yani buraya koyduğunuz şey bütün güvenlik ağlarını atlar.
ENV-01'de kubeadmin bağlamı, yani crc-admin, varsayılan olarak default projesindedir. kubeadmin ile bir şey oluşturursanız yanlışlıkla oraya oluşturabilirsiniz. Önce oc project ile bakın; D5 demosunda crc-admin'i gösterip hemen developer'a döneceğiz.
Soru: kubeadmin ile oc create çalıştırmadan önce hangi komutla nerede olduğunuza bakarsınız?
:::

## 28. LAB-06-03 — Project ve Namespace
<!-- type: lab -->

- LAB-06-03
- Project ve Namespace
- Süre
- 25 dk
- Ortam
- ENV-00 kısıtlı · ENV-01 tam
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- oc projects ile projelerinizi görün
- Aynı nesne: Project ve Namespace görünümü
- oc get projects çalışır, namespaces Forbidden
- can-i create projectrequests; ENV-01: iki proje açın
- oc get rolebindings ile rolünüzü okuyun
- Başarı ölçütü: İki görünüm aynı nesne; listeleme farkı gözlendi; ENV-00'da proje açma reddi yorumlandı, ENV-01'de proje açıldı ve silindi.

**Ana mesaj:** İki görünüm aynı nesne; listeleme farkı gözlendi; ENV-00'da proje açma reddi yorumlandı, ENV-01'de proje açıldı ve silindi.

::: notes
Süre: 25 dk.
Lab dosyası: labs/LAB-06-03-projects-and-namespaces.md. Yol A Sandbox: proje oluşturma kısıtlı, mevcut projede gözlem; Yol B ENV-01: tam akış, iki proje oluşturma, geçiş, silme. Sandbox ve ENV-01 öğrencilerini eşleştirip oc new-project sonuçlarını karşılaştırtın.
ENV-01 kısmı ve kubeadmin okuma adımı (B7) zaman daralırsa atlanabilir. Silme adımlarında önce oc whoami show-server ve oc project ile nerede olduğunuzu kontrol ettirin.
Sık hata: kubectl create namespace ile proje oluşturmaya çalışmak ve Forbidden almak; bu beklenen davranış.
Soru: Sandbox'ta new-project reddedildiğinde mesajı kendi cümlenizle nasıl açıklarsınız?
:::

## 29. oc, kubectl'in üst kümesidir
<!-- type: diagram -->

*kubectl'in bütün komutları oc'ta aynı adla ve aynı bayraklarla çalışır.*

- oc · OpenShift CLI
- kubectl komutları (aynı)
- get
- describe
- logs
- exec
- apply
- delete
- explain
- auth can-i
- oc'a özgü eklemeler
- login
- logout
- whoami
- project
- new-project
- new-app
- rsh
- debug
- status
- start-build
- expose
- adm
- OpenShift'te oc kullanın
- Route, BuildConfig, ImageStream ve login için gerekli
- Taşınabilir betik: kubectl
- Yalnızca standart nesneler; oc arşivindeki kubectl'i seçin
- M04 bilginiz geçerli
- LAB-05-02: manifest aynen çalışır

**Ana mesaj:** M04 manifest'leri OpenShift'te değişmeden çalışır; değişen şey araç değil, yetkidir.

::: notes
Süre: 3 dk.
oc, kubectl'in bir üst kümesi: kubectl'in bütün komutları oc'ta aynı adla ve aynı bayraklarla çalışır. oc buna OpenShift kaynakları için tam destek, yerleşik login ve proje komutları ve uygulama oluşturmayı kolaylaştıran komutlar ekler. kubectl ise OpenShift'te, Kubernetes'ten gelen kullanıcıların alışkanlıklarını ve betiklerini korumaları için sunulur ve oc arşivinde gelir.
Hangi durumda hangisi? OpenShift cluster'ında oc kullanın. Hem Kubernetes hem OpenShift'te koşacak, yalnızca standart nesneli bir betik yazıyorsanız kubectl uygundur; yine de oc arşivinden gelen ve cluster sürümüne uygun olanı seçin.
Güzel haber: M04'te yazdığınız manifest'ler OpenShift'te değişmeden çalışır; değişen şey yetkidir: M04'te cluster-admin'diniz, burada değilsiniz.
Soru: Bir betiğiniz hem kind'da hem OpenShift'te çalışacaksa oc mi kubectl mi kullanırsınız?
:::

## 30. M04'te kubectl, M06'da oc: hangi fark var?
<!-- type: table -->

*oc get/describe/exec/api-resources/auth can-i hepsi aynı çalışır.*

- M04 · kubectl
- M06 · oc
- Fark
- get, describe, logs, exec, apply, delete, explain
- Aynı adlar
- Aynı
- config current-context
- oc whoami --show-context
- Kısayol
- config set-context --current --namespace=X
- oc project X
- exec -it POD -- sh
- oc rsh POD
- create namespace X
- oc new-project X
- Farklı işlem: ProjectRequest
- Ingress manifest'i
- oc expose service → Route
- M07'de
- (kind kubeconfig'i kendisi yazar)
- oc login, logout, whoami, status
- oc'a özgü

**Ana mesaj:** create namespace ile new-project farklıdır: ikincisi ProjectRequest gönderir.

::: notes
Süre: 3 dk.
M04'te öğrendiğiniz komutların karşılıkları. Üstteki satır: get, describe, logs, exec, apply, delete, explain oc'ta aynı adla çalışır. api-resources, auth can-i ve config get-contexts da aynı; aynı kubeconfig dosyasını okurlar.
Kısayollar: config current-context yerine oc whoami show-context; set-context namespace yerine oc project; exec dash it sh yerine oc rsh.
Gerçek fark: kubectl create namespace ile oc new-project aynı işlem değildir. Birincisi cluster kapsamlı yetki ister, ikincisi bir ProjectRequest gönderir. Ingress yerine Route kullanılır; oc expose service. Bunu M07'de ayrıntılı işleyeceğiz.
oc'a özgü olanlar: login, logout, whoami, status, new-app, start-build, adm. oc adm yönetici komutlarıdır ve çoğu cluster-admin ister; M09 ve M10'da.
Soru: oc rsh ile oc exec dash it arasında ne fark var?
:::

## 31. oc get: altı bayrak, bir tuzak
<!-- type: diagram -->

*Aynı komut, farklı bakış: ne istediğinize göre bayrak seçin.*

- -o wide
- Ek sütunlar: Pod IP'si ve NODE
- -o yaml
- spec ve status birlikte
- -o name
- Yalnızca tür/ad; betiklerde
- -l app=web
- Etikete göre süzer
- -w
- İzleme kipi; Ctrl+C ile çıkış
- A,B,C
- Birden çok türü tek komutta
- oc get all kapsar
- Pod, Service, Deployment, ReplicaSet, StatefulSet, Job; OpenShift'te ayrıca Route, ImageStream, BuildConfig, Build, DeploymentConfig.
- oc get all kapsamaz
- ConfigMap, Secret, PersistentVolumeClaim, ServiceAccount, RoleBinding, NetworkPolicy. all bir tür değil, bir kategoridir.

**Ana mesaj:** Temizlikte oc delete all -l ... çalıştırdıktan sonra all dışında kalan türlere ayrıca bakın.

::: notes
Süre: 3 dk.
Altı bayrak. dash o wide ek sütunlar verir; Pod için IP ve NODE, yani hangi node'da çalıştığı. dash o yaml nesnenin tam hali: spec istenen, status gerçek durum. dash o name yalnızca tür ve ad. dash l etikete göre süzer; M04 label ve selector. dash w izleme kipi. Virgülle ayrılmış türler birden çok türü tek komutta listeler.
Tuzak: oc get all her şeyi göstermez. All bir tür değil, bir kategoridir. Pod, Service, Deployment, ReplicaSet gibi iş yüklerini; OpenShift'te ayrıca Route, ImageStream, BuildConfig, Build ve DeploymentConfig'i kapsar. ConfigMap, Secret, PVC, ServiceAccount, RoleBinding ve NetworkPolicy'yi kapsamaz. Bu yüzden temizlikte oc delete all dash l komutundan sonra bu türlere ayrıca bakmalısınız; yoksa Sandbox kotanız dolar.
Atlanamaz nokta: spec ile status farkı ve all kapsamı. LAB-06-04 bunu bire bir gösteriyor.
Soru: oc get all çıktısında ConfigMap'iniz yoksa silinmiş midir?
:::

## 32. Teşhis sırası: get → describe → logs → events
<!-- type: flow -->

*M04'teki teşhis sırası OpenShift'te de aynen geçerlidir; oc status tek bakışta ilişkiyi verir.*

- oc get pods -o wide
- 1 · get
- READY, RESTARTS ve STATUS sütunları ilk ipucudur.
- oc describe pod POD
- 2 · describe
- Conditions ve en altta Events: bir sorunda ilk bakılacak yer.
- oc logs --previous POD
- 3 · logs
- Container çıktısı; çöken container için --previous.
- oc get events
- 4 · events
- Projedeki olaylar zaman sırasıyla; eskiler saklanmayabilir.

**Ana mesaj:** CrashLoopBackOff için --previous: şu anki container henüz bir şey yazmamış olabilir.

::: notes
Süre: 3 dk.
M04'ten tanıdığınız teşhis sırası burada aynen geçerli. Önce get: READY, RESTARTS, STATUS. Sonra describe: Conditions ve en altta Events; bir sorun olduğunda bakılacak ilk yer. Sonra logs: dash f canlı izler, dash c birden çok container'da seçer, deployment slash ad ile Pod adını bilmeden log alırsınız. Son olarak events: zaman sırasına koyun; en yeni en altta. Eventler sınırlı süre saklanır.
Önemli: dash dash previous. Container yeniden başladıysa önceki container'ın logunu gösterir. CrashLoopBackOff durumundaki bir Pod'un neden çöktüğünü görmenin yolu budur.
OpenShift'e özgü ek: oc status Service, Deployment, build ve Route arasındaki ilişkiyi tek bakışta gösterir; dash dash suggest olası sorunlar için öneri ekler. kubectl'de yoktur.
Soru: Pod CrashLoopBackOff, oc logs boş: ne yaparsınız?
:::

## 33. Container'ın içine ve API şemasına bakmak
<!-- type: cards -->

- oc rsh POD
- Etkileşimli kabuk; çıkış exit. id: rastgele UID, root değil.
- oc exec
- Tek komut çalıştırır ve çıkar: oc exec POD -- id; -- sonrası container'a gider.
- oc explain
- Alanın anlamı, bağlandığınız sürümün şemasından: deployment.spec.replicas.
- oc api-resources
- Türler, kısa adlar ve API grupları (route.openshift.io).
- oc status
- Service → Deployment → Route ilişkisi; OpenShift'e özgü.
- oc debug
- Pod kopyasında hata ayıklama kabuğu (M08).

**Ana mesaj:** İnternette aramadan önce oc explain: bağlandığınız cluster'ın sürümüne uygun yanıtı verir.

::: notes
Süre: 3 dk.
Altı yardımcı komut. oc rsh container'ın içinde etkileşimli kabuk açar; id çalıştırdığınızda M05'te gördüğünüz rastgele UID'yi göreceksiniz, root değil. oc exec tek komut çalıştırır; çift tireden sonrası container'a gider. Kabuğu olmayan, distroless image'larda rsh çalışmaz; o zaman oc debug kullanılır, M08'de.
oc explain bir alanın anlamını ve türünü cluster'ın kendi şemasından yazar; dash dash recursive alt alanların hepsini ağaç olarak gösterir. oc api-resources cluster'daki bütün türleri, kısa adları ve API gruplarını listeler; OpenShift'te route.openshift.io gibi gruplar da çıkar. dash dash namespaced eşittir false cluster kapsamlı türleri gösterir; Sandbox'ta bunların çoğunu okuyamazsınız.
Soru: Bir manifest'te bir alanın ne işe yaradığını internette aramadan nasıl öğrenirsiniz?
:::

## 34. Demo D3: üç yoldan aynı değişiklik (10 dk)
<!-- type: diagram -->

*Bir Deployment'ı 1'den 3 kopyaya çıkarın: önce Console, sonra oc, sonra YAML.*

- 1 · Console
- Topology: Pod sayısı okuyla 3
- 2 · oc
- oc scale deployment/web --replicas=3
- 3 · YAML
- spec.replicas: 3 → Save
- API sunucusu
- aynı nesne
- Deployment web
- spec.replicas: 3
- ReplicaSet
- Pod
- Kontrol: her yoldan sonra oc get deployment web ve Topology aynı sayıyı göstermeli.

**Ana mesaj:** Üç yol da aynı API nesnesini değiştirir; Console oc'tan fazla yetki vermez.

::: notes
Süre: 10 dk.
Modülün ana demosu. Aynı işlemi üç farklı yoldan yapıyoruz: bir Deployment'ı bir kopyadan üç kopyaya çıkarma. Önce Console'da Topology'de Pod sayısını okla artırın. Sonra terminalde oc scale ile. Sonra Deployment'ın YAML sekmesinde spec.replicas alanını değiştirip Save.
Her adımdan sonra diğer iki yerden de bakın: terminalde oc get deployment, Console'da Topology ve YAML. Hepsi aynı sayıyı gösterir; çünkü üçü de aynı API nesnesini değiştirdi. Console size ek yetki vermez: oc ile yapamadığınızı Console ile de yapamazsınız.
Bu, mimari slayttaki iki sonucun canlı kanıtı. Yanlış beklentiyi kırın: Console 'daha güçlü' bir araç değildir, farklı bir arayüzdür.
Soru: Bu Deployment'ı biri Console'dan, biri oc'tan değiştirirse son değişiklik nerede görünür?
:::

## 35. LAB-06-04 — oc ile Kaynakları İnceleme
<!-- type: lab -->

- LAB-06-04
- oc ile Kaynakları İnceleme
- Süre
- 35 dk
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Rehberli · atlanamaz
- Bu labda
- inspect-web Deployment, Service, ConfigMap ve çöken Pod'u oluşturun
- oc get all'ın sınırını görün
- Sekiz soruyu yalnızca oc ile yanıtlayın
- Yanıt tablosunu doldurun
- oc api-resources ile türleri keşfedin
- Başarı ölçütü: inspect-web READY 2/2; logs --previous satırı bulundu; ConfigMap yalnızca ikinci komutta; ENV-00'da list nodes: no.

**Ana mesaj:** inspect-web READY 2/2; logs --previous satırı bulundu; ConfigMap yalnızca ikinci komutta; ENV-00'da list nodes: no.

::: notes
Süre: 35 dk.
Lab dosyası: labs/LAB-06-04-inspect-resources-with-oc.md. Atlanamaz. Öğrenci iki container'lı bir Deployment, bir Service, bir ConfigMap ve sürekli çöken bir Pod oluşturur; sonra sekiz soruyu yalnızca oc ile yanıtlar: Pod hangi node'da, hangi image, kaç kopya hazır, Service kime gidiyor, son olay ne, container hangi kullanıcıyla çalışıyor, çöken container ne yazdı, bir alanın anlamı ne.
Bilinçli köprü: Sandbox'ta 'Pod hangi node'da' sorusu node adını gösterir ama oc get nodes yasaktır; bu LAB-06-06'ya hazırlıktır. Sekizinci soru LimitRange'e götürür.
Yanıt anahtarı instructor/challenge-solutions.md. Kaynakları lab sonunda etiketle silin: kota sonraki lablar için önemli.
Soru: oc get nodes yasakken Pod'unuzun node adını nasıl öğrendiniz?
:::

## 36. Software Catalog: hazır uygulamanın tek yeri
<!-- type: cards -->

*Yol: Ecosystem → Software Catalog (4.22 ve 5.0). Eski adı Developer Catalog.*

- Örnekler (Samples)
- Hazır Git deposu + builder image; tek tıkla dağıtılır.
- Builder image'lar
- Node.js, Python, Java, httpd image'ları.
- Helm chart'ları
- Paketlenmiş uygulamalar ve değerleri.
- Şablonlar ve devfile
- Birden çok nesne üreten tarifler.
- Operator destekli hizmetler
- Veritabanı gibi yönetilen bileşenler (M10).
- Yedek yol
- + → Container images; build olmaz.

**Ana mesaj:** Samples Operator deprecated ama 4.22 ve 5.0'da mevcut; Sandbox kataloğu doğrulanmalı.

::: notes
Süre: 3 dk.
OpenShift'in Kubernetes'e eklediği en görünür kolaylıklardan biri: Console'daki katalogdan tek tıkla uygulama dağıtmak. Yol: birleşik görünümde Ecosystem altında Software Catalog; Developer görünümü açıksa +Add ve Samples. Eski adı Developer Catalog.
Katalogda örnekler, builder image'lar, Helm chart'ları, şablonlar, devfile'lar ve Operator destekli hizmetler var. Örneklerin ve şablonların bir kısmını Cluster Samples Operator sağlar; bu Operator 4.21, 4.22 ve 5.0 sürüm notlarında kullanımdan kaldırılacak olarak işaretli ama bu sürümlerde hâlâ var. Sandbox'taki katalog içeriği doğrulanmalı.
Katalogdaki örnek o gün çalışmıyorsa yedek yol: artı menüsünden Container images ile hazır bir image'dan dağıtım; bu durumda build ve BuildConfig oluşmaz. Bu bilgi dersten önce katalog örneğinin o gün çalıştığını denemeniz için bir uyarıdır.
Soru: Katalog boşsa uygulamanızı nasıl dağıtırsınız?
:::

## 37. Bir örnek dağıttığınızda arkada ne oluşur?
<!-- type: diagram -->

*LAB-06-05'te httpd örneğini dağıtacaksınız; Console sizin yerinize bu nesneleri üretir.*

- Git deposu
- sclorg/httpd-ex
- BuildConfig
- kaynaktan image tarifi
- ImageStream
- uygulamanın image'ı
- Deployment
- M04 zinciri
- Builder ImageStream
- openshift/httpd
- ReplicaSet
- Pod
- Route
- dış adres
- Service
- sabit iç adres
- Build ilk çalışmada birkaç dakika sürebilir.
- OpenShift'e özgü
- M04'ten tanıdık
- kaynak

**Ana mesaj:** Tanışma düzeyi yeter: BuildConfig, ImageStream ve Route'un ayrıntısı M07'de.

::: notes
Süre: 5 dk.
Katalogdaki httpd örneğini dağıttığınızda Console sizin yerinize bir nesne zinciri oluşturur. Soldan sağa: Git deposundaki kaynak kod, builder image ile birleşip yeni bir image üretir; bunu BuildConfig tarifler ve Build çalıştırır. Üretilen image bir ImageStream'e düşer; Deployment bu image'ı kullanır. Deployment, ReplicaSet ve Pod'u M04'ten tanıyorsunuz.
Altta Service Pod'lara sabit bir iç adres verir; Route cluster dışından erişilen bir adres sağlar. Kırmızı kutular OpenShift'e özgü, mavi kutular M04'ten tanıdık. Webhook Secret'ları da oluşabilir; onlar all kapsamında değil.
Katalog çalışmazsa yedek yolda yalnızca Deployment, Service ve Route oluşur; build olmaz. Ayrıntı M07'de, burada yalnızca tanışıyoruz. Build beklerken bu diyagramı sınıfla gözden geçirin.
Soru: Bu zincirde hangi nesneleri M04'ten tanıyorsunuz, hangileri yeni?
:::

## 38. İsteğin yolu: tarayıcı → Route → Service → Pod
<!-- type: diagram -->

*M04'teki Ingress'in OpenShift karşılığı; üç halkayı oc ile kendiniz görebilirsiniz.*

- Tarayıcı · curl
- Route adresi
- curl ROUTE_ADRESİ
- Route
- Router üzerinden dış adres
- oc get routes
- Service
- Pod'lara sabit iç adres
- oc get svc
- Pod
- Container çalışır
- oc get pods -o wide
- Demo D4 (5 dk): httpd ImageStream'i ve kaynak zinciri; build beklememek için m06-demo projesi önceden hazırlanabilir.
- Yedek yol: + → Container images; build ve BuildConfig oluşmaz, yalnızca Deployment, Service ve Route.

**Ana mesaj:** Route adresi tarayıcıda ve curl ile yanıt veriyorsa zincirin üç halkası da çalışıyor demektir.

::: notes
Süre: 3 dk.
İsteğin yolu M04'teki Ingress'in OpenShift karşılığı: tarayıcı Route'a gelir, router isteği Service'e iletir, Service de Pod'a. Bunu M07'de ayrıntılı işleyeceğiz; burada oc get routes, oc get svc ve oc get pods ile üç halkayı görmeniz yeterli.
Demo D4: katalogdan hızlı ön izleme. Build beklememek için m06-demo projesi derse önceden hazırlanabilir. Önce openshift projesindeki httpd ImageStream'ini, sonra oluşan kaynak zincirini gösterin.
Uyarı: yedek yolda, yani Container images ile hazır image'dan dağıtımda, build ve BuildConfig oluşmaz; Adım 3'ü atlayıp doğrudan erişim adımına geçilir.
Soru: Route adresine tarayıcıdan ulaşamıyorsanız hangi üç komutla hangi halkanın kopuk olduğunu bulursunuz?
:::

## 39. LAB-06-05 — Katalogdan İlk Uygulama
<!-- type: lab -->

- LAB-06-05
- Katalogdan İlk Uygulama
- Süre
- 30 dk (build dahil)
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- Software Catalog'ta httpd örneğini bulun
- Formu doldurun: hello-httpd
- Build'i Topology'de izleyin
- Route'a tarayıcı ve curl ile erişin
- oc get all -l app=hello-httpd ile zinciri listeleyin
- Başarı ölçütü: hello-httpd READY 1/1; Route yanıt veriyor; BuildConfig, ImageStream, Service, Route listelendi; Secret ayrıca arandı.

**Ana mesaj:** hello-httpd READY 1/1; Route yanıt veriyor; BuildConfig, ImageStream, Service, Route listelendi; Secret ayrıca arandı.

::: notes
Süre: 30 dk.
Lab dosyası: labs/LAB-06-05-first-app-from-catalog.md. Build ilk çalışmada birkaç dakika sürebilir; bu sırada 5.7 diyagramını sınıfla üzerinden geçin. Katalog örneğinin o gün çalıştığını dersten önce denediğinizden emin olun.
Yedek yol: katalogda örnek yoksa ya da build başarısız olursa artı menüsünden Container images ile hazır UBI image'ından dağıtın; build adımını atlayın. Adım 7 (oc new-app ile komut satırından) M07'de ayrıntılı işlenecek, kısaltılabilir.
ENV-01'de Route adresine Mac tarayıcısından SOCKS tüneliyle erişilir. Sonunda lab kaynaklarını etiketle silin ve all dışındaki türlere ayrıca bakın.
Soru: oc get all çıktısında göremediğiniz ama oluşmuş olabilecek nesne türü hangisi?
:::

## 40. Sandbox size ne verir? Şablondaki değerler
<!-- type: stats -->

*Kaynak: Sandbox'ı işleten açık kaynak proje şablonu (2026-12-08); canlı değerler farklı olabilir.*

- proje
- <KULLANICI>-dev; yeni proje beklenmez.
- CPU istek kotası
- Limit 30 CPU; bellek 30 GiB (compute-deploy).
- PVC · 80 GiB
- Depolama kotası; geçici depolama 15 GiB.
- 12 sa
- boşta bekletme
- Kesintisiz çalışan Pod'lar durdurulur.
- Süre: 30 gün
- Nesne kotası: Pod 50, Deployment 30, Route 30
- LoadBalancer Service: 0

**Ana mesaj:** Gerçek değerleri kendi projenizde oc ile okuyun: LAB-06-06.

::: notes
Süre: 3 dk.
Sandbox'ta binlerce kullanıcı aynı cluster'ı paylaşır. Bir kullanıcının cluster genelinde bir şeyi değiştirebilmesi herkesi etkiler; bu yüzden size yalnızca kendi projenizde yetki verilir ve kaynak kullanımınız kotayla sınırlanır. Bu, gerçek bir kurumda uygulama ekibinin durumuna çok benzer.
Sandbox'ı işleten açık kaynak projenin kullanıcı projesi şablonu 2026-12-08'de şunları içeriyordu: tek proje, uzun çalışan container'lar için 3 CPU istek ve 30 GiB bellek, en fazla 10 PVC ve toplam 80 GiB depolama, 12 saat sonra boşta bekletme, Deployment ve Route için 30'ar nesne, LoadBalancer Service sıfır. Süre 30 gün.
Dürüstlük notu: bunlar şablondaki değerler; canlı ortam farklı olabilir. Bu yüzden gerçek değerleri kendi projenizde oc ile okuyacaksınız.
Soru: Bir LoadBalancer Service oluşturmayı denerseniz ne olur ve neden?
:::

## 41. Sandbox'ta beklenen sonuçlar
<!-- type: table -->

- İşlem
- Beklenen
- Neden
- oc get nodes
- Forbidden
- Node cluster kapsamlı; ama oc get pods -o wide node adını gösterir
- oc get namespaces
- Cluster kapsamlı listeleme; oc get projects çalışır
- oc new-project
- Reddedilir (doğrulanmalı)
- Sandbox tek proje verir
- Kotayı veya LimitRange'i değiştirmek
- edit ve admin kotayı değiştiremez
- LoadBalancer türünde Service
- Kota aşımı
- services.loadbalancers: 0
- Operator kurmak, cluster ayarı
- Beklenmez (doğrulanmalı)
- Cluster düzeyinde yetki; M10
- Root ile Pod çalıştırmak
- SCC reddeder
- M05: restricted-v2
- Projeye başka kullanıcı eklemek
- Yapılabilir (beklenen)
- rbac-edit rolü

**Ana mesaj:** "Beklenen" sonuçlar kanıt değildir: LAB-06-06'da her satırı oc auth can-i ile doğrulayın.

::: notes
Süre: 3 dk.
Bu tablo şablondan ve OpenShift'in varsayılan rollerinden çıkarılmış beklentileri gösteriyor. Henüz hiçbirini bir Sandbox'ta çalıştırıp doğrulamadık; bu yüzden hepsi beklenen sonuç. Tek tek kanıtlamak LAB-06-06'nın işi.
Dikkat çekici satırlar: oc get nodes Forbidden ama oc get pods dash o wide node adını gösterir; yani node adını bilmek node'u görmek değildir. oc get namespaces Forbidden ama oc get projects çalışır. Kotayı değiştirememek: edit ve admin rolleri kotaya dokunamaz. LoadBalancer Service kotası sıfır. Son satır: başka bir kullanıcıyı kendi projenize ekleyebilmek beklenen bir yetki.
Operator kurmak ve proje oluşturma için 'doğrulanmalı' etiketi var: bunları öğrenci Sandbox'ta ilk kez gözleyecek ve field-notes dosyasına yazacak.
Soru: Hangi satır sizi en çok şaşırttı?
:::

## 42. Kota okunur, yetki sorulur
<!-- type: diagram -->

*Bir işlemi denemeden önce can-i ile sormak, kota ve temizlik yükünü azaltır.*

- Örnek çıktı · oc describe quota (kısaltılmış)
- Name:       compute-deploy
- Namespace:  <KULLANICI>-dev
- Resource         Used     Hard
- limits.cpu       1        30
- limits.memory    1000Mi   30Gi
- requests.cpu     10m      3
- requests.memory  64Mi     30Gi
- oc auth can-i · yalnızca soru
- oc auth can-i create deployments
- oc auth can-i list nodes
- oc auth can-i create projectrequests
- oc auth can-i delete resourcequotas
- oc auth can-i --list
- describe quota
- Used ve Hard: exceeded quota hatasında buraya bakın
- describe limitrange
- resources yazmazsanız container başına varsayılan
- can-i FİİL KAYNAK
- yes veya no; -n ile başka proje

**Ana mesaj:** can-i yalnızca soru sorar; hiçbir şey oluşturmaz veya silmez.

::: notes
Süre: 3 dk.
Sol pencerede oc describe quota çıktısından kısaltılmış bir örnek; şablon değerleriyle, gerçek bir ölçüm değil. Used sütunu kullandığınız, Hard sütunu üst sınır. Yeni bir Pod exceeded quota hatası alıyorsa buraya bakarsınız. LimitRange ise container başına varsayılan istek ve limitleri gösterir; manifest'inizde resources yoksa Pod bu değerleri alır; bu yüzden Sandbox'ta her Pod'un bir limiti vardır.
Sağ pencere oc auth can-i: API sunucusuna bu işlemi yapabilir miyim diye sorar ve yes ya da no yazar; işlemi yapmaz. Fiiller Kubernetes API fiilleridir: get, list, watch, create, update, patch, delete. dash n başka bir projeyi sorar; dash dash list etkin projede yapabildiğiniz her şeyi listeler.
Sonuçlar bu slaytta yok çünkü onları LAB-06-06'da kendiniz kanıtlayacaksınız; çıktıları tahmin etmeyin.
Soru: Bir Deployment'ı silmeden önce silme yetkinizi nasıl sorarsınız?
:::

## 43. Bir Forbidden mesajı beş soruya yanıt verir
<!-- type: diagram -->

*Mesajı parçalara ayırın: kim, ne yapmak istedi, hangi tür, hangi grup, hangi kapsam?*

- Error from server (Forbidden): nodes is forbidden:
- User "<KULLANICI>" cannot list resource "nodes" in API group "" at the cluster scope
- 1 · Kim
- Hangi kimlikle denediniz? oc whoami ile bakın.
- 2 · Fiil
- Ne yapmak istediniz? get, list, create...
- 3 · Kaynak
- Hangi tür üzerinde? nodes, pods...
- 4 · API grubu
- "" çekirdek; apps, route.openshift.io.
- 5 · Kapsam
- Cluster scope mu, in the namespace X mi?
- Kota aşımı da Forbidden ile başlayabilir: mesajın devamında exceeded quota yazar.

**Ana mesaj:** Aracı değiştirmek sonucu değiştirmez: yetkiyi sunucu verir.

::: notes
Süre: 4 dk.
Tahtada birlikte ayırın. Mesaj: Error from server Forbidden, nodes is forbidden, User ve kullanıcı adı, cannot list resource nodes in API group boş, at the cluster scope. Beş parça. Kim: hangi kimlikle denediniz; beklediğiniz kullanıcı mı? Fiil: list. Kaynak: nodes. API grubu: boş tırnak çekirdek gruptur; apps veya route.openshift.io gibi gruplar da görünebilir. Kapsam: cluster scope; bir projede olsaydı in the namespace ve proje adı yazardı.
Bu mesajdan hemen bir eylem cümlesi çıkarmayı öğrenin: 'node'ları cluster genelinde listeleme yetkim yok; bu Sandbox'ta beklenen bir sınır.' Mesajdaki kullanıcı adını paylaşırken kendi adınız yerine kullanıcı yer tutucusu yazın.
LAB-06-06'nın Görev 3'ü tam olarak bu: kendi aldığınız bir Forbidden mesajını beş parçaya ayırmak.
Soru: Aynı hatayı Console'da alırsanız mesajın hangi parçası değişir?
:::

## 44. Unauthorized, Forbidden ve kota: üç ayrı sorun
<!-- type: board -->

*Yetki ve kota farklı şeylerdir: ikisi de çoğu zaman aynı kelimeyle başlar.*

- Unauthorized (401)
- Kimliğiniz doğrulanamadı
- You must be logged in to the server
- Token süresi doldu veya giriş yok
- Teşhis: oc whoami
- Çözüm: yeniden oc login
- Forbidden (403)
- Kimlik tamam, yetki yok
- User ... cannot list resource ...
- Rol bağlamanız yok
- Teşhis: oc auth can-i
- Çözüm: rol iste veya başka yol
- exceeded quota
- Forbidden ile başlar, sorun kota
- pods is forbidden: exceeded quota
- Yetki var, kota dolu
- Teşhis: oc describe quota
- Çözüm: kullanılmayanı silin

**Ana mesaj:** Mesajın devamını okuyun: exceeded quota görürseniz rol istemek çözmez.

::: notes
Süre: 2 dk.
Üç ayrı sorun. Unauthorized, yani 401 ya da 'You must be logged in to the server': kimliğiniz hiç doğrulanamadı. Token'ın süresi dolmuştur ya da giriş yapılmamıştır; yeniden oc login yeterlidir. Forbidden yani 403: kimliğiniz tanındı ama yetkiniz yok. Yöneticiden rol istemeniz ya da başka bir yol bulmanız gerekir; Sandbox'ta bunların çoğu beklenen sınırdır.
Üçüncüsü ayırt etmesi zor: kota aşımı da bazen Forbidden ile başlar. Mesajın devamında exceeded quota yazar; burada sorun yetki değil kotadır. Çözüm kullanmadığınız Deployment'ları silmek ya da ölçeğini düşürmek.
LAB-06-06 Görev 4 yetki ile kotanın farklı şeyler olduğunu gösterir: can-i yes der ama kota yüzünden yine de olmaz.
Soru: can-i yes diyor ama komut yine de reddediliyor: ilk neye bakarsınız?
:::

## 45. Dört güvenlik alışkanlığı
<!-- type: cards -->

- Token ve parolalar sırdır
- Ekranda göstermeyin, geçmişe yazmayın, kubeconfig'i paylaşmayın.
- En az yetki
- Günlük işi developer ile yapın; kubeadmin'i yalnızca gerektiğinde açın, sonra crc-developer'a dönün.
- Paylaşımlı ekran
- oc whoami -t, Display Token ve kubeconfig içeriği asla açılmaz.
- Sertifika uyarısı
- Kendinden imzalı sertifikaya y demek yalnızca lab ortamında; gerçekte CA dosyasını isteyin.

**Ana mesaj:** cluster-admin ile uygulama dağıtmak, bir hatanın tüm cluster'ı etkilemesi demektir.

::: notes
Süre: 2 dk.
Dört alışkanlık. Token'lar ve parolalar sırdır. En az yetki: günlük işleri her zaman normal kullanıcıyla yapın; kubeadmin bağlamını yalnızca gerektiğinde açın ve işiniz bitince oc config use-context ile developer'a dönün. Paylaşımlı ekranda oc whoami dash t, Display Token sayfası ve kubeconfig içeriği asla açılmaz. Sertifika uyarısı: kendinden imzalı sertifikayı yalnızca lab ortamında kabul edin; gerçek bir cluster'da yöneticiden CA dosyasını isteyin ve dash dash certificate-authority ile verin; insecure-skip-tls-verify kalıcı bir çözüm değildir.
Kendi projenizi paylaşırken: Sandbox'ta başka bir kullanıcıya rol verebilirsiniz; vermeden önce view mu edit mi gerektiğini düşünün.
Soru: Bir meslektaşınız ekran paylaşırken token'ını gösterirse ne yaparsınız?
:::

## 46. Sorun giderme: belirtiden çözüme
<!-- type: table -->

*ENV-01: connection refused → VM'de crc status ve crc start; Mac'te tünel kapalıysa Unable to connect.*

- Belirti
- Teşhis
- Çözüm
- oc: command not found
- echo $PATH
- PATH'e ekleyin; yeni terminal açın
- macOS: developer cannot be verified
- xattr -l ~/bin/oc
- Resmî adresten indirdiyseniz karantinayı kaldırın
- x509: unknown authority
- oc login çıktısı
- ENV-01: y; kurumsal ağda CA dosyası isteyin
- You must be logged in
- oc whoami
- Yeniden oc login; Sandbox'ta yeni token
- no resource type "routes"
- oc whoami --show-server
- Doğru context'e geçin
- No resources found
- oc project
- Doğru projeyi seçin; Console'da da
- exceeded quota
- oc describe quota
- Kullanılmayanı silin veya ölçeği düşürün

**Ana mesaj:** Teşhis hep aynı iki soruyla başlar: hangi cluster, hangi proje?

::: notes
Süre: 2 dk.
Sık karşılaşılan yedi belirti. oc command not found: PATH. macOS karantina uyarısı: xattr. x509 sertifika hatası: ENV-01'de kendinden imzalı sertifika için y; kurumsal ağda proxy'nin araya girmesi olabilir, BT ekibinden CA dosyasını isteyin. You must be logged in: token süresi doldu, yeniden giriş. Routes kaynak türü yok: kind cluster'ında kalmışsınız. No resources found: yanlış proje, hem terminalde hem Console'da. Exceeded quota: kota dolu.
ENV-01'e özgü: oc login connection refused ise OpenShift Local çalışmıyor, VM'de crc status ve crc start. Mac'te oc 'Unable to connect to the server' derse SOCKS tüneli kapalı ya da HTTPS_PROXY ayarlı değil.
Sandbox'ta uygulamalar kendiliğinden durmuşsa 12 saatlik boşta bekletme olabilir: oc scale ile yeniden ölçekleyin.
Soru: 'Uygulamam kayboldu' şikâyetinde ilk hangi komutu çalıştırırsınız?
:::

## 47. Yeni ekipteki ilk gününüz: yedi soruluk keşif turu
<!-- type: diagram -->

*"kanal-test: view yetkiniz var. Değiştirmeyin; ne çalışıyor, sağlıklı mı, kim erişiyor?"*

- Nereye bağlıyım?
- oc whoami --show-server
- Ne yapabilirim?
- oc auth can-i --list
- Ne çalışıyor?
- oc status
- Sağlıklı mı?
- oc get pods
- Dışarıya açık mı?
- oc get routes
- Ne kadar kaynak?
- oc describe quota
- Kim erişebiliyor?
- oc get rolebindings
- view rolü bağlamaları göremez: "erişim listesini göremiyorum" da bir bulgudur.

**Ana mesaj:** Rapor, mini projeyle aynı yapıda: her bulgunun altında onu bulduğunuz komut.

::: notes
Süre: 3 dk.
Bir bankanın kanal uygulamaları ekibine katıldınız. Takım lideri size yalnızca şunu yazdı: kanal-test projesine view yetkiniz açıldı, bugün bir şey değiştirmeyin, projede ne çalıştığını, sağlıklı olup olmadığını ve kimlerin erişebildiğini öğrenin.
Modülde öğrendiklerinizle yedi adım: nereye bağlı olduğunuzu doğrulayın; ne yapabileceğinizi can-i ile görün; oc status ve get ile envanteri çıkarın; Pod'ların sağlığına ve gerekirse logs previous ile event'lere bakın; Route var mı; kota kullanımı; ve kim erişebiliyor.
Dikkat: view rolü rol bağlamalarını göremez. Bu durumda erişim listesini Console'da da bulamazsınız; bilgiyi takım liderinden istemeniz gerekir ve bu da bir bulgudur: en az yetki ilkesi gereği erişim listesini göremiyorum. Toplantıdaki rapor, mini projenizle aynı yapıda.
Soru: Bu yedi adımdan hangisi view yetkisiyle sonuç vermeyebilir?
:::

## 48. Demo D5: developer ve kubeadmin aynı komutu çalıştırınca
<!-- type: diagram -->

*Sandbox'ta göremediğiniz cluster kapsamlı görünümü yöneticinin gözüyle gösterin (6 dk).*

- developer · örnek çıktı
- oc whoami
- developer
- oc get nodes
- Error from server (Forbidden):
- nodes is forbidden: User "developer"
- cannot list resource "nodes" ...
- kubeadmin · örnek çıktı
- oc config use-context crc-admin
- kubeadmin
- NAME  STATUS  ROLES
- (tek node: Ready)
- crc-admin bağlamı default projesindedir: gösterip hemen oc config use-context crc-developer ile dönün.
- Sandbox öğrencileri bu demoyu izler; kendi ortamlarında yalnızca developer bakışı vardır.

**Ana mesaj:** M09 ve M10'da buradasınız: yönetici bakışı; günlük iş yine developer ile yapılır.

::: notes
Süre: 6 dk.
Yalnızca ENV-01 kullanılan sınıfta. Aynı komutu iki kullanıcıyla çalıştırın: developer ile oc get nodes Forbidden döner; kubeadmin ile aynı komut node'ları listeler. Sandbox'ta göremedikleri cluster kapsamlı görünümü böylece görürler: M09 ve M10'da buradasınız.
Çıktılar örnektir; gerçek çıktı ENV-01 provasında evidence altına kaydedilecek. İsterseniz Console'da Compute bölümünü ve Developer görünümü açma ayarını da gösterin.
Uyarı: crc-admin bağlamı default projesindedir ve kubeadmin cluster-admin'dir. Gösterip hemen developer bağlamına dönün; kubeadmin ile hiçbir şey oluşturmayın. Bu, en az yetki ilkesinin canlı örneği.
Soru: Günlük işinizi neden kubeadmin ile yapmamalısınız?
:::

## 49. LAB-06-06 — Challenge: Yetki ve Kota Sınırlarını Keşfedin
<!-- type: lab -->

- LAB-06-06
- Challenge: Yetki ve Kota Sınırlarını Keşfedin
- Süre
- 30 dk
- Ortam
- ENV-00 birincil
- Yetki
- developer
- Tür
- Challenge · atlanamaz
- Bu labda
- On "yapabilir miyim?" sorusu: tahmin sonra can-i
- Kota ve LimitRange değerlerini tabloya çıkarın
- Bir Forbidden mesajını beş parçaya ayırın
- Yetki var ama kota dolu: farkı gösterin
- Beş senaryoda ortam seçimi
- Başarı ölçütü: Rapor: 10 satırlık can-i kanıtı, kota tablosu, beş parçalı Forbidden analizi; raporda token veya kullanıcı adı yok.

**Ana mesaj:** Rapor: 10 satırlık can-i kanıtı, kota tablosu, beş parçalı Forbidden analizi; raporda token veya kullanıcı adı yok.

::: notes
Süre: 30 dk.
Lab dosyası: labs/LAB-06-06-sandbox-limits-explorer-challenge.md. Atlanamaz; Görev 1 ile 5 zorunlu, ENV-01 karşılaştırması (Görev 6) ödeve bırakılabilir. Önce tahmin sütununu doldurtun, sonra can-i ile kanıtlatın; tahminle kanıt arasındaki fark öğrenmenin kendisidir.
Rapor sır içermemeli: token, parola, kubeconfig içeriği yok; Sandbox kullanıcı adı yerine kullanıcı yer tutucusu. Forbidden mesajı paylaşırken de aynı kural geçerli.
Sandbox'ta yönetici geçmişi olan öğrenciler new-project ve get nodes reddedilince ortamı bozuk sanabilir: çok kiracılı geliştirici deneyimi olduğunu vurgulayın. Bu lab hiçbir kalıcı kaynak oluşturmaz; Sandbox kotasını da harcamaz.
Soru: Tahmininiz ile can-i sonucunun farklı çıktığı bir satır oldu mu?
:::

## 50. Mini proje — Proje keşif raporu
<!-- type: lab -->

- Mini proje
- Proje keşif raporu
- Teslim
- Markdown rapor
- Ölçüt
- Doğruluk · komut uygunluğu · yorum · sır yok
- Bu labda
- Hangi iş yükleri, hangi image, kaç kopya?
- Hangisi dışarıya açık (Route)?
- Sağlıksız olan var mı? Son event ve log
- Kota kullanımı: en çok dolan kalem
- Rolünüz ve erişenler
- Başarı ölçütü: Her yanıtın altında komut ve çıktının ilgili kısmı var; raporda token, parola, kubeconfig yok; kullanıcı adı yerine <KULLANICI>.

**Ana mesaj:** Her yanıtın altında komut ve çıktının ilgili kısmı var; raporda token, parola, kubeconfig yok; kullanıcı adı yerine <KULLANICI>.

::: notes
Süre: 3 dk.
Eğitmenin ya da scripts/m06/seed-mini-project.sh betiğinin projenize bıraktığı iki ya da üç iş yükünü yalnızca oc ile inceleyip bir rapor yazın; Console'u yalnızca karşılaştırma için kullanın. Kendi kendinize çalışıyorsanız betiği kendi projenizde çalıştırın; betik önce ne oluşturacağını gösterir ve yalnızca dash dash apply ile oluşturur.
Rapor yedi soruyu yanıtlar. Teslim bir Markdown dosyası: her yanıtın altında onu bulmak için kullandığınız komut ve çıktının ilgili kısmı. Rapor sır içermez: token, parola, kubeconfig içeriği ya da kullanıcı adı yok.
Değerlendirme ölçütleri instructor klasöründeki rubric dosyasında: doğruluk, komutların uygunluğu, bulguların yorumu, sır hijyeni. Betikle oluşturduysanız dash dash delete ile temizleyin.
Soru: Raporunuzda hangi bulguyu en çok vurgulardınız?
:::

## 51. Tartışma ve mülakat soruları: sınıfla birlikte
<!-- type: cards -->

- Project farkı
- Project ile namespace arasındaki fark nedir?
- oc ve kubectl
- Aralarındaki fark nedir; OpenShift'te hangisini kullanırsınız?
- Forbidden
- Forbidden ile Unauthorized farkı nedir?
- oc get all
- Neden her şeyi göstermez? Hangi türler dışarıda kalır?
- Token sızarsa
- Token'ınızın sızdığını düşünüyorsanız ilk ne yaparsınız?
- Sandbox sınırı
- Hangi lab Sandbox'ta yapılamaz ve neden?

**Ana mesaj:** Önce kendiniz yazın, sonra ikili konuşun; bilmiyorsanız ilgili slayta dönün: hepsi bu destede.

::: notes
Süre: 3 dk.
Altı soru, hepsi bir hedefe bağlı. Project ve namespace: bir annotation'lı namespace, yetki farkları. oc ve kubectl: üst küme, OpenShift'te oc. Forbidden ve Unauthorized: yetki ve kimlik. oc get all: kategori, ConfigMap ve Secret dışarıda. Token sızarsa: oc logout ile sunucudan silinir, sonra yeni giriş. Sandbox sınırı: node ve cluster kapsamlı işlemler.
Quiz: quiz.md 12 soru içerir: Console'da nerede bulunur, giriş komutu tamamlama ve token güvenliği, Project ve Namespace doğru-yanlış, oc mi kubectl mi, logs previous, rsh ve exec, katalogda oluşan kaynaklar, Forbidden yorumlama ve hangi lab Sandbox'ta yapılamaz.
Önce herkes kendi cevabını yazsın, sonra ikili konuşsun. Zaman kalırsa bir öğrenciyi mülakatçı, diğerini aday yapın.
Soru: Hangi soru en çok tartışma çıkardı? Bir sonraki dersin başında o konuya dönün.
:::

## 52. Özet: M06'da neler öğrendik?
<!-- type: closing -->

- İki kapı, bir API: Web Console ve oc aynı token ile aynı API sunucusuna gider
- oc login: token paroladır; whoami ile nerede olduğunuzu doğrulayın; context tuzağına dikkat
- Project = Namespace + ek bilgiler; admin, edit, view; varsayılan projelere dokunmayın
- oc ile inceleme: get, describe, logs --previous, rsh, explain; oc get all her şeyi göstermez
- Katalogdan uygulama; Sandbox sınırları can-i ve kotayla kanıtlanır; Forbidden beş parçadır
- Sıradaki: quiz.md, cheatsheet.md ve M07: uygulama dağıtma, build ve Route.

::: notes
Süre: 2 dk.
Bugün OpenShift'e iki kapıdan girdik. Web Console ve oc aynı token'la aynı API'ye gider; Console ek yetki vermez. oc login'de token bir paroladır, geçmişe yazmadan girin; her oturumun başında whoami, show-server ve project ile nerede olduğunuzu doğrulayın; kind-m04 context tuzağına düşmeyin.
Project, ek bilgileri olan bir namespace'tir; admin, edit ve view rolleri; default ve openshift projelerine dokunmayın. oc ile incelemede get, describe, logs previous, rsh, explain; oc get all her şeyi göstermez. Katalogdan ilk uygulamayı dağıttık ve arkasındaki kaynak zincirini gördük. Sandbox'ın sınırlarını tahminle değil kanıtla söylemeyi öğrendik: can-i, kota ve beş parçalı Forbidden.
Durum: bu materyal DOCUMENTED aşamasında; menü yolları ve bayraklar belge ve kaynak koddan doğrulandı, lablar henüz sahibi tarafından gerçek bir cluster'da çalıştırılmadı. Doğrulanmalı maddeleri field-notes dosyasında.
Soru: Bu modülden yarın işinizde kullanacağınız tek şey ne?
:::

## 53. Kaynaklar
<!-- type: table -->

- Konu
- Kaynak
- Ne için
- Birleşik görünüm
- openshift-docs: snip-unified-perspective-web-console
- Developer görünümü varsayılan kapalı
- oc kurulum ve giriş
- openshift-docs: cli-installing-cli-*, cli-logging-in
- İndirme, login, token, --web
- oc ve kubectl
- openshift-docs: oc-usage-oc, oc-usage-kubectl
- Uyumluluk matrisi, kubectl arşivde
- Projeler ve roller
- openshift-docs: rbac-projects-namespaces, about-project-creation
- Project, self-provisioner, roller
- Developer Sandbox
- developers.redhat.com/developer-sandbox; codeready-toolchain
- Süre, kota, roller
- Ders notu
- M06 README, bölüm 15
- Tam liste; doğrulama 2026-12-08

**Ana mesaj:** Doğrulama 2026-12-08: belge ve kaynak kod; gerçek cluster'da çalıştırılmadı.

::: notes
Süre: 1 dk.
Kaynakların tam listesi ders notunun 15. bölümünde. Doğrulama tarihi 2026-12-08. docs.redhat.com otomatik erişimde HTTP 403 döndürdüğü için OpenShift belge içerikleri openshift-docs deposunun enterprise-4.22 ve enterprise-5.0 dallarından, menü yapısı ve oc bayrakları ise openshift/console ve openshift/oc kaynak kodundan doğrulandı.
Birincil kaynak resmî belgelerdir. Sandbox değerleri açık kaynak şablondan alındı ve canlı ortamda farklı olabilir; ders öncesi Sandbox sürümünü, görünüm düzenini ve katalog içeriğini kontrol edip field-notes dosyasına yazın.
Soru: Takıldığınızda ilk hangi kaynağa bakacaksınız?
:::
