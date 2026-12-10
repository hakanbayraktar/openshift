# M07 — Uygulama Dağıtımı: Deployment, Service, Route ve Build: Slayt Metni ve Konuşmacı Notları

M07 destesinin (`M07-application-deployment.pptx`) slayt metinleri ve konuşmacı notları.

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. Uygulama Dağıtımı
<!-- type: cover -->

- MODÜL 07 · SEVİYE 1 — BAŞLANGIÇ
- Deployment, Service, Route ve build: hazır image'dan ve Git'ten uygulama dağıtın, TLS ile dışarıya açın, sürüm yükseltin, geri alın ve kademeli yayımlayın.
- Süre
- Teori 205 dk + lab 240 dk
- Ön koşul
- M02 · M03 · M04 · M06
- Ortam
- ENV-00 Sandbox · ENV-01 OpenShift Local
- Kullanıcı
- Tarayıcı · curl · HTTPS
- Route ve router
- host · TLS · ağırlık
- Service
- sabit ad · EndpointSlice
- Deployment
- revizyon · rollout · ölçek
- Image ve build
- ImageStream · S2I · BuildConfig

::: notes
Süre: 2 dk.
M07'ye hoş geldiniz. M06'da katalogdan tek tıkla bir uygulama açtınız ve oluşan nesneleri listelediniz. Bugün aynı nesneleri tek tek, elle ve bilerek kuracaksınız: Deployment, Service, Route, build ve ImageStream.
Sağdaki katmanlar modülün haritası. En altta image ve build, üstünde Deployment, sonra Service, sonra Route ve router, en üstte kullanıcı. Her bölüm bu katmanlardan birini açar ve bir labla biter.
Süre: teori 205 dakika, lab 240 dakika, ENV-01 ve Sandbox için ortak. Komutlar ve bayraklar 2026-12-08'de OpenShift 4.22 belgelerinden ve oc kaynak kodundan doğrulandı; gerçek bir cluster'da henüz çalıştırılmadı, çıktılar örnektir.
Soru: Bir uygulamayı internetten erişilebilir hale getirmek için sizce kaç farklı nesne gerekir? Tahminleri tahtaya yazın; modülün sonunda sayıyı karşılaştıracağız.
:::

## 2. M06'da katalogdan açtınız, bugün her halkayı kurarsınız
<!-- type: compare -->

*Aynı nesneler; fark, onları tanıyarak ve sorun çıktığında izleyerek kullanmaktır.*

- M06 · katalogdan tek tık
- Form doldurursunuz
- Console nesneleri sizin yerinize üretir
- Sonucu listelersiniz
- oc get all ile ne oluştu diye bakarsınız
- Hazır örnek
- Katalogdaki şablon ve image'lar
- Neden bilinmez
- Hangi nesnenin ne işe yaradığı gizli kalır
- M07 · elle ve bilerek
- Komutla kurarsınız
- oc create, expose, new-app, set, rollout
- Her halkayı izlersiniz
- Pod, Service, EndpointSlice, Route
- Kendi image ve kodunuz
- Hazır image ve Git'ten S2I build
- Nedenini açıklarsınız
- 503'ün, geri dönüşün ve TLS'in nedeni

**Ana mesaj:** M04'te Kubernetes kısmını, M06'da Console'u gördünüz; bugün OpenShift'in kendi nesneleri gelir.

::: notes
Süre: 2 dk.
M06'da katalogdan bir uygulama dağıttınız ve Console'un oluşturduğu nesneleri listelediniz. Güzeldi ama iki eksik kaldı: o nesnelerin her birinin ne işe yaradığını ve bir şey bozulduğunda hangisine bakacağınızı bilmiyorsunuz.
Bugün tersini yapıyoruz: her halkayı komutla kuruyoruz ve kopardığımızda ne olduğunu görüyoruz. M04'teki Deployment, Service, Ingress bilginiz aynen geçerli; yeni olanlar güvenlik varsayılanı, Route ve router, build'ler, ImageStream ve Route ağırlıklarıyla kademeli yayın.
Kapsam sınırı: yapılandırma, sağlık kontrollerinin ayrıntısı ve kalıcı veri M08'de; HPA M08'de; Ingress Controller ayarları ve NetworkPolicy tasarımı M14'te; Tekton M28'de; GitOps M29'da.
Soru: M06'da oluşturduğunuz uygulamanın Service'ini ve Route'unu elle yeniden kurabilir miydiniz?
:::

## 3. Kaynaktan kullanıcıya zincir: altı halka
<!-- type: diagram -->

*İki başlangıç noktası, tek hedef: internetten bir adresle erişilen, kesintisiz güncellenebilen uygulama.*

- Git deposu
- kaynak kod
- Hazır image
- registry
- Build
- S2I · BuildConfig
- ImageStream
- etiket + geçmiş
- Deployment
- kopya · sürüm
- Service
- sabit iç adres
- Route
- dış adres · TLS
- Kullanıcı
- HTTPS
- LAB-07-04
- LAB-07-01
- LAB-07-02 · 03
- Git yolu
- Build image üretir (5.7)
- Image yolu
- Build adımı yoktur (5.6)
- Sonra
- Rollout, geri dönüş, strateji

**Ana mesaj:** Her halkanın bir oc komutu ve bir sorun belirtisi vardır; modül bu zinciri baştan sona yürür.

::: notes
Süre: 3 dk.
Bir ekibin elinde iki şeyden biri vardır: hazır bir container image'ı ya da bir Git deposunda kaynak kod. İkisinden de aynı hedefe gidilir.
Soldan sağa okuyun. Git yolunda OpenShift'in build sistemi image'ı sizin yerinize üretir ve bir ImageStream'e koyar. Hazır image yolunda bu adım yoktur. Her iki durumda da image bir Deployment ile çalışır, Service ile cluster içinde sabit bir adrese kavuşur, Route ile dışarıya açılır. Altlardaki etiketler her halkanın ders notu bölümünü ve labını gösterir.
Sonra yeni sürümler yayımlanır, gerekirse geri alınır ve trafiğin yeni sürüme nasıl geçeceğine karar verilir; bunlar modülün ikinci yarısı.
Vurgu: zincirde her halkanın bir komutu ve bir sorun belirtisi var. Route 503 veriyorsa suçlu çoğu zaman Route değil, onun gerisindeki halkadır.
Soru: Bir Route 503 veriyor. Zincirin hangi halkasına ilk bakarsınız ve neden içten dışa gideriz?
:::

## 4. Bu modülün sonunda neler yapabileceksiniz?
<!-- type: diagram -->

- H1 · Dağıtım
- Hazır image'dan dağıtır, Service ile erişilebilir kılar.
- H2 · Route ve TLS
- Route ile açar; edge, passthrough, re-encrypt'i seçer.
- H3 · Build
- S2I build başlatır; BuildConfig, Build, ImageStream'i açıklar.
- H4 · Rollout
- Yayımlar, izler, geri alır, ölçekler.
- H5 · Strateji
- Rolling ile Recreate'i karşılaştırır; kanarya uygular.
- H6 · Teşhis
- Başarısız build ve rollout'u log ve event ile bulur.
- H7 · İstek yolu
- Pod, Service, Route yolunu izler; NetworkPolicy okur.

**Ana mesaj:** Her hedef bir labla ölçülür: H1 → LAB-07-01 ... H5 → LAB-07-06, LAB-07-07.

::: notes
Süre: 1 dk.
Yedi hedef, fiillere dikkat edin: dağıtır, açar ve seçer, başlatır ve açıklar, geri alır, uygular, bulur, izler. Her biri bir labla ölçülüyor ve quizde karşılığı var.
İzlenebilirlik: H1 LAB-07-01'de, H2 LAB-07-02 ve 03'te, H3 LAB-07-04'te, H4 LAB-07-05'te, H5 LAB-07-06 ve 07'de, H6 build ve rollout labları ile LAB-07-07'de, H7 LAB-07-01 ve 02'de, NetworkPolicy ek adımı dahil.
Bu modülde cluster-admin gerekmez; her şeyi kendi projenizde developer yetkisiyle yapacaksınız.
Soru: Bu yedi hedeften hangisi bugünkü işinizde en çok işinize yarayacak?
:::

## 5. Altı durak, yedi lab
<!-- type: chevrons -->

*Her durak bir lab ile biter; sıra konu anlatımı → demo → lab.*

- Dağıtım ve Service
- Image, güvenlik, Service
- Route
- Router, istek yolu
- TLS türleri
- Edge, passthrough, re-encrypt
- Build
- S2I, ImageStream
- Rollout
- Geri alma, ölçek
- Stratejiler
- Rolling, mavi-yeşil, kanarya
- LAB-07-01
- LAB-07-02
- LAB-07-03
- LAB-07-04
- LAB-07-05
- LAB-07-06 · 07

**Ana mesaj:** İki blok: Blok 1 dağıtım, Route ve TLS; Blok 2 build, rollout ve stratejiler.

::: notes
Süre: 1 dk.
Altı durak, yedi lab. Sıra hep aynı: kavram, eğitmen demosu, rehberli lab. Birinci blokta dağıtımı, Route'u ve TLS'i bitiriyoruz; ikinci blokta build, rollout ve stratejiler var.
Zamanlama notu: ilk S2I build'i cluster'a göre üç ile sekiz dakika sürebilir; build başlar başlamaz anlatıma geçeceğiz. Son lab bir challenge: kanarya yayını ve geri dönüş, raporla birlikte.
Önemli hazırlık: Developer Sandbox hesabınız etkin ve süresi dolmamış olmalı; eski M06 uygulamalarını kota için silin.
Soru: Sandbox hesabınız hazır mı, yoksa OpenShift Local mı kullanıyorsunuz?
:::

## 6. ENV-00 mı, ENV-01 mi? Route'a erişim farkı
<!-- type: compare -->

*Kurs image'ı ghcr.io/hakanbayraktar/hello-web:v3 her iki ortamda da çekilir.*

- ENV-00 · Developer Sandbox
- Route adresi
- İnternetten herkes erişebilir; lab bitince silin
- Sertifika
- Genel olarak güvenilen olması beklenir (doğrulanmalı)
- NetworkPolicy
- Hazır politikalar gelir; yalnız okunur
- Kota
- Var; build ve ölçekleme kotayı yer
- ENV-01 · OpenShift Local
- apps-crc.testing; yalnız VM'in içinden çözülür
- Kendinden imzalı; curl için -k gerekir
- Yok; ek adımda siz eklersiniz
- Maliyet
- VM çalıştıkça ücretli; crc stop, sonra VM durdur
- ve

**Ana mesaj:** Sandbox'ta açtığınız Route herkese açıktır: içine kişisel veri koymayın.

::: notes
Süre: 1 dk.
İki ortamda adımlar aynı, farklar şunlar. Sandbox'ta Route adresiniz internetten herkese açık: lab uygulamasında kişisel veri, parola, token olmasın ve lab bitince Route'ları silin. ENV-01'de adresler yalnızca VM'in içinden çözülür; curl komutlarını VM'de çalıştırır, Route adlarını 127.0.0.1'e yönlendiren CURL_OPTS değişkenini kullanırsınız.
Sertifika farkı: Sandbox'ta güvenilen bir sertifika beklenir, doğrulanmalı; ENV-01'de kendinden imzalı, curl için -k. NetworkPolicy ek adımında Sandbox öğrencileri yalnızca okur, ENV-01 öğrencileri iki politika ekleyip etkisini gösterir.
Maliyet: GCP VM'i çalıştığı sürece ücretlidir; sıra kritik: önce crc stop, sonra VM'i durdurun. Bu materyal fiyat vermez.
Soru: Hangi ortamı kullanıyorsunuz ve Route'unuza kim erişebilir?
:::

## 7. Dört iş yükü türü, bu modülde yalnızca biri
<!-- type: cards -->

- Deployment
- Durumsuz uygulama: istenen sayıda özdeş Pod, kesintisiz sürüm geçişi. Bu modülün bütün uygulamaları.
- StatefulSet
- Her Pod'un kalıcı kimliği ve kendi diski var; veritabanları. Ayrıntı M08.
- DaemonSet
- Her node'da bir Pod: log toplayıcı, izleme ajanı. Ayrıntı M10.
- Job ve CronJob
- Bitip giden ya da zamanlanmış iş. M04'te gördünüz.

**Ana mesaj:** Pod'u doğrudan çalıştırmazsınız: Pod'ları yöneten bir iş yükü nesnesi oluşturursunuz.

::: notes
Süre: 2 dk.
Kubernetes'te bir uygulamayı doğrudan Pod olarak çalıştırmazsınız; Pod'ları yöneten bir iş yükü nesnesi oluşturursunuz. Dört temel tür var. Deployment durumsuz uygulamalar için: istenen sayıda özdeş Pod ve kesintisiz sürüm geçişi. StatefulSet kalıcı kimlikli ve diskli uygulamalar için, M08'de. DaemonSet her node'da bir Pod, M10'da. Job ve CronJob bitip giden işler, M04'te gördünüz.
Bu modülün bütün uygulamaları Deployment ile çalışır. M04'te öğrendiğiniz her şey geçerli: Deployment bir ReplicaSet yönetir, ReplicaSet Pod'ları; Pod şablonu değişince yeni ReplicaSet açılır.
Soru: Bir veritabanını neden Deployment yerine StatefulSet ile çalıştırırız?
:::

## 8. oc create deployment ile oc new-app aynı şeyi üretmez
<!-- type: compare -->

*Önizleme için: oc new-app ... -o yaml nesneleri oluşturmadan yazdırır.*

- oc create deployment
- Yalnızca Deployment
- kubectl create deployment ile aynıdır
- Etiket app=AD
- Pod ve Deployment'a konur
- --port Service üretmez
- Portu yazar; Service için oc expose gerekir
- Tetikleyici yok
- ImageStream da oluşmaz
- oc new-app
- Birden çok nesne
- ImageStream, Deployment, Service
- Tetikleyici ekler
- image.openshift.io/triggers annotation'ı
- Port otomatik
- Image'ın açtığı portlardan Service
- Route üretmez
- Dışarıya açmak ayrı komut: oc expose
- ve

**Ana mesaj:** Ne istediğinizi tam biliyorsanız create deployment; hızlı başlangıç için new-app.

::: notes
Süre: 3 dk.
OpenShift'te Deployment oluşturmanın iki komut satırı yolu var ve ürettikleri farklı. oc create deployment kubectl ile aynıdır: yalnızca bir Deployment oluşturur, Pod'lara app etiketini koyar; port bayrağı Service üretmez.
oc new-app ise image'ı inceler ve tek komutla birden çok nesne üretir: image'ı izleyen bir ImageStream, bir Deployment ve image'ın açtığı portlar için bir Service. Deployment'a, ImageStream değişince kendini güncelleyen bir tetikleyici annotation'ı ekler. Route oluşturmaz.
Pratik ipucu: new-app'in ne üreteceğini önceden görmek için dash o yaml verin, nesneler oluşmaz. Gerçek projelerde her iki yolun sonunda YAML dosyaları Git'te tutulur; bunu M29'da yapacağız.
Soru: new-app bir image'dan hangi üç nesneyi üretir ve hangisini üretmez?
:::

## 9. oc new-app ne üretir? Nesne grafiği
<!-- type: diagram -->

*Aynı komut iki başlangıç noktasından başlar; Git yolunda BuildConfig de eklenir.*

- oc new-app IMAGE
- oc new-app BUILDER~GIT
- Hazır image yolu
- Git yolu
- BuildConfig + ilk Build
- ImageStream
- Deployment
- Service
- çıktı
- tetikleyici
- Deployment'ın ReplicaSet'leri
- Revizyon 1 · image " " (yer tutucu) · Pod yok
- Revizyon 2 · gerçek image · Pod'lar çalışır
- Route yok: oc expose service gerekir
- Sandbox ve ENV-01 çıktısı farklı olabilir; gerçek çıktıyı LAB-07-01'de göreceksiniz.

**Ana mesaj:** Revizyon 1 yer tutucudur: ilk gerçek image genellikle revizyon 2'dedir.

::: notes
Süre: 4 dk.
Bu şema oc new-app'in ürettiklerini gösteriyor. Soldaki iki komuttan biriyle başlarsınız: hazır image ya da BUILDER tilde GIT. Her iki yolda da bir ImageStream, bir Deployment ve bir Service oluşur. Git yolunda ayrıca BuildConfig ve hemen başlayan ilk Build vardır; build'in çıktısı ImageStream'e gider ve oradan Deployment'a tetikleyiciyle akar. Route oluşmaz, kırmızı kutu bunu hatırlatır.
Sağdaki küçük şema bir tuzağı açıklıyor: oc new-app, tetikleyicili container'ın image alanına başlangıçta tek bir boşluk yazar. Deployment denetleyicisi bu şablonla revizyon 1'i açar ama boşluklu image ile Pod oluşturulamaz. Gerçek image'ı tetikleyici yazınca revizyon 2 oluşur. Bu yüzden oc get rs çıktısında genellikle sıfır kopyalı bir ReplicaSet görürsünüz; bozuk bir şey yok.
Konuşma notu: revizyon numarasını ezberletmeyin; geri dönmeden önce revision bayrağıyla image'ı okumayı öğretin, bunu rollout bölümünde uygulayacağız.
Soru: oc get rs çıktısında sıfır kopyalı iki ReplicaSet görürseniz önce ne düşünürsünüz?
:::

## 10. DeploymentConfig: eski kitaplarda var, kursta kullanılmaz
<!-- type: compare -->

*Eski belgede oc rollout latest dc/... görürseniz karşılığı bu modülün rollout bölümündedir.*

- DeploymentConfig (dc)
- Eski OpenShift nesnesi
- apps.openshift.io/v1; kısaca dc
- 4.14'ten beri deprecated
- Yalnız güvenlik ve kritik hata düzeltmesi
- 4.22 ve 5.0'da mevcut
- Yeni kurulumlarda önerilmez
- Yalnız bayrakla
- oc new-app --as-deployment-config
- Deployment
- Önerilen nesne
- apps/v1; Kubernetes standardı
- oc rollout aynı
- oc rollout undo deployment/AD
- Tetikleyici annotation ile
- image.openshift.io/triggers
- new-app varsayılanı
- Bu kursta yalnız Deployment

**Ana mesaj:** Yeni uygulamada her zaman Deployment; dc yalnızca eski cluster'larda karşınıza çıkar.

::: notes
Süre: 2 dk.
Eski OpenShift belgelerinde, kitaplarda ve forumlarda DeploymentConfig, kısaca dc adlı bir nesne görürsünüz. Kubernetes Deployment'ı olgunlaşmadan önce OpenShift'in kendi dağıtım nesnesiydi; yaşam döngüsü kancaları ve image tetikleyicileri sunuyordu.
OpenShift 4.14'ten beri kullanımdan kaldırılacak durumda: hâlâ desteklenir ama yeni kurulumlarda önerilmez, yalnızca güvenlik ve kritik hatalar düzeltilir. 4.22 ve 5.0'da mevcut. oc new-app varsayılan olarak Deployment üretir; dc ancak açık bayrakla oluşur. Bu kursta hiç kullanmıyoruz.
Soru: Eski bir belgede oc rollout undo dc/uygulama gördünüz. Bugünkü karşılığını yazabilir misiniz?
:::

## 11. Image'ınızdaki USER ne olursa olsun: rastgele UID
<!-- type: diagram -->

*Normal projede Pod'lar restricted-v2 SCC ile kabul edilir; root yok, yetki yükseltme yok.*

- Image
- USER 1001 · port 8080
- restricted-v2 SCC
- proje UID aralığı
- Pod
- UID 1000680000 · GID 0 (örnek)
- Aralık: sa.scc.uid-range annotation'ı (M06)
- Yasak
- Root, ayrıcalık yükseltme, çoğu capability
- Rastgele UID
- Projeye ayrılmış aralıktan seçilir
- Grup 0
- Dizinler root grubuna yazılabilir olmalı
- Kanıt: LAB-07-01 Adım 3: Pod'un runAsUser değeri 0 değil, aralığın ilk değeri; SCC restricted-v2.

**Ana mesaj:** M03'te hazırladığınız root olmayan image'ın nedeni budur: image'ı düzeltin, yetkiyi gevşetmeyin.

::: notes
Süre: 3 dk.
M03'te image'ınızı root olmadan, rastgele bir UID ile çalışacak şekilde hazırlamıştınız. Nedeni şimdi somutlaşıyor. OpenShift normal bir kullanıcının projesindeki Pod'ları varsayılan olarak restricted-v2 adlı SCC ile kabul eder. Bu kural container'ı, image'daki USER ne olursa olsun, projeye ayrılmış aralıktan rastgele bir UID ile çalıştırır; birincil grup sıfırdır. Root olarak çalışmayı, yetki yükseltmeyi ve çoğu Linux yeteneğini yasaklar.
Lab sorusu şu: image'da USER 1001 yazıyor ama Pod 1000680000 ile çalışıyor, neden? Çünkü restricted-v2 image'daki USER'ı değil, projenin aralığındaki değeri kullanır. UID değerleri örnektir, sizin projenizde farklı olur.
Bu yüzden grup sıfır önemli: yazması gereken dizinler root grubuna ait ve grup yazabilir olmalı, böylece hangi UID verilirse verilsin yazabilir.
Soru: Image'daki USER 1001 ise Pod hangi UID ile çalışır ve neden?
:::

## 12. Hangi image hazırdır? Üç koşul ve yanlış çözüm
<!-- type: diagram -->

*Docker Hub'daki birçok popüler image root varsayar; OpenShift'te CrashLoopBackOff verir.*

- Root gerektirmez
- 1024 üstü port dinler; genellikle 8080
- Grup 0 yazabilir
- chgrp -R 0 DİZİN ve chmod -R g=u DİZİN
- /etc/passwd'e güvenmez
- Kullanıcı adının tanımlı olması beklenmez
- Örnek çıktı · oc logs --previous
- nginx: [emerg] mkdir()
- "/var/cache/nginx/client_temp" failed
- (13: Permission denied)
- Resmî nginx 80 portunu dinler ve root dizinine yazar: Pod CrashLoopBackOff durumuna düşer.
- anyuid gibi geniş bir SCC cluster-admin ister, güvenlik sınırını gevşetir ve sorunu gizler.

**Ana mesaj:** Yanlış çözüm: anyuid SCC. Doğru çözüm: image'ı düzeltmek veya hazır eşdeğerini seçmek.

::: notes
Süre: 2 dk.
OpenShift'e hazır image şu üç koşulu sağlar. Bir: root gerektirmez, 1024'ün üstünde bir portu dinler, genellikle 8080. İki: yazması gereken dizinler root grubuna aittir ve grup yazabilir; chgrp ve chmod g eşittir u ile. Üç: kullanıcı adının passwd dosyasında olmasına güvenmez. Red Hat'in UBI tabanlı image'ları ve kurs image'ımız hello-web v3 bu koşulları sağlar.
Belirti: Docker Hub'daki resmî nginx image'ı 80 portunu dinler ve açılışta var cache nginx altına dizin açmaya çalışır; OpenShift'te Pod CrashLoopBackOff'a düşer, logda Permission denied görürsünüz. Çıktı örnektir.
Çok önemli: doğru çözüm image'ı düzeltmek ya da hazır bir eşdeğerini seçmektir. Pod'a anyuid vermek cluster-admin yetkisi ister, güvenlik sınırını gevşetir, sorunu gizler ve Sandbox'ta zaten yapılamaz. İstisnai durumlarda bir yöneticinin bilinçli kararıdır.
Soru: Root isteyen bir image CrashLoopBackOff'a düştü. İlk çözümünüz nedir?
:::

## 13. Service: seçici, EndpointSlice ve hazır Pod'lar
<!-- type: diagram -->

*Service sabit bir sanal IP ve DNS adı verir; hedefleri etiket seçicisiyle bulur.*

- Service hello-web
- ClusterIP · hello-web:8080
- selector: app=hello-web
- EndpointSlice
- yalnız hazır Pod IP'leri
- kubernetes.io/service-name
- Pod · app=hello-web · Ready
- Pod · app=hello-web · hazır değil
- listede yok
- Pod · app=başka
- oc expose deployment hello-web --port=8080
- oc get endpointslices -l kubernetes.io/service-name=hello-web
- Cluster içinden: http://hello-web:8080 (aynı proje) · http://hello-web.PROJE.svc:8080 (başka proje).

**Ana mesaj:** EndpointSlice boşsa seçici yanlıştır ya da hiçbir Pod hazır değildir.

::: notes
Süre: 3 dk.
M04'ten hatırlatma: Service, değişen Pod IP'lerinin önüne sabit bir sanal IP ve DNS adı koyar. Hangi Pod'lara gideceğini etiket seçicisiyle bulur; hazır Pod'ların IP'leri EndpointSlice nesnesinde listelenir.
Şemada üçüncü Pod hazır değil, dördüncü Pod'un etiketi farklı: ikisi de EndpointSlice'a girmez, yani Service onlara trafik göndermez. Bu yüzden EndpointSlice boşsa ya seçici yanlıştır ya da hiçbir Pod hazır değildir.
En kısa yol oc expose deployment: Pod seçicisini kopyalayan bir ClusterIP Service oluşturur. Cluster içinden aynı projede servis adıyla, başka projeden servis adı nokta proje nokta svc ile erişilir.
Soru: Service'in seçicisi Pod etiketleriyle eşleşmezse EndpointSlice'ta ne görürsünüz?
:::

## 14. Service olmadan Route olmaz
<!-- type: diagram -->

*Route bir Pod'a ya da Deployment'a değil, bir Service'e işaret eder: spec.to.kind yalnızca Service.*

- Deployment
- Pod'lar
- Service
- sabit ad ve port
- Route
- dış adres
- oc expose deployment
- oc expose service
- Route → Deployment: olmaz
- Port adları
- Birden çok portta Route targetPort ile ad veya numara seçer; tek portta boş kalabilir.
- 503'ün ilk iki nedeni
- targetPort container portundan farklı ya da seçici etiketlerle eşleşmiyor.
- Teşhis
- EndpointSlice boş mu, port doğru mu: oc get endpointslices -l kubernetes.io/service-name=AD

**Ana mesaj:** Önce Service, sonra Route: oc expose deployment Service üretir, oc expose service Route üretir.

::: notes
Süre: 1 dk.
Önce Service'i kurarsınız, sonra Route'u. Route bir Pod'a ya da Deployment'a değil, bir Service'e işaret eder: spec to kind alanı yalnızca Service olabilir. Öğrencilerin sık yaptığı hata Route'u Deployment'a açmaya çalışmaktır; oc expose deployment Service üretir, oc expose service Route üretir, bu iki adımlı zinciri tahtaya çizin.
Port adları: bir Service'in birden çok portu olabilir, Route hangi porta gideceğini targetPort alanında ad ya da numarayla belirtir.
En sık 503 nedeni: targetPort container'ın gerçekten dinlediği portla aynı değil ya da seçici etiketlerle eşleşmiyor. Teşhis hep aynı: EndpointSlice boş mu, port doğru mu?
Soru: Route'u doğrudan Deployment'a açmaya çalışırsak API ne der ve neden?
:::

## 15. Hazır image'dan dağıtımın üç yolu
<!-- type: table -->

*Image adını tam yazın: registry, depo ve sürüm tag'i. Kurs image'ı: ghcr.io/hakanbayraktar/hello-web:v3*

- Yol
- Komut veya menü
- Oluşan nesneler
- oc new-app
- oc new-app REGISTRY/AD:TAG --name=AD
- ImageStream, Deployment, Service
- create + expose
- oc create deployment AD --image=... --port=8080, sonra oc expose deployment AD
- Deployment, Service
- Console
- + → Container images
- Deployment, Service, isteğe bağlı Route (doğrulanmalı)
- Özel registry için pull secret gerekir (M08 ve M10); bu modülde yalnızca herkese açık image'lar kullanılır.

**Ana mesaj:** Kısa ad ve latest belirsizdir; Docker Hub hız sınırına takılabilir, kurs bu yüzden ondan kaçınır.

::: notes
Süre: 2 dk.
Hazır bir image'dan uygulama kurmanın üç yolu: oc new-app, oc create deployment artı oc expose, ya da Console'da artı menüsünden Container images. Çıktıları farklı; tablodaki son sütuna bakın.
Image adını tam yazın: registry, depo ve sürüm tag'i. Kısa adlar ve latest tag'i hangi registry'den ve hangi sürümle geleceğini belirsiz bırakır. Sınıfta herkes için önerdiğimiz yol, herkese açık kurs image'ı ghcr.io hakanbayraktar hello-web v3. Cluster ghcr.io'ya erişemiyorsa yedek yol, Red Hat'in ubi10 httpd image'ı; kurs image'ı gerektirmez.
Docker Hub çalışır ama anonim çekmeler hız sınırına tabidir; paylaşımlı cluster'larda toomanyrequests görebilirsiniz. Özel registry için pull secret gerekir; bu M08 ve M10'un konusu.
Soru: latest yerine sürüm tag'i ya da digest kullanmanın üretimde ne faydası var?
:::

## 16. Demo D1: iki komut, bir kök neden (8 dk)
<!-- type: flow -->

*Root image hatasını bilerek yaşatın; çözüm yetki değil, image'dır.*

- oc get all
- 1 · create deployment
- Yalnızca Deployment; Service için ayrıca oc expose.
- oc get all -o name
- 2 · oc new-app
- ImageStream, Deployment, Service; Route yok.
- oc logs --previous
- 3 · Root nginx
- Pod CrashLoopBackOff; logda Permission denied.
- oc exec POD -- id
- 4 · UID kanıtı
- Hazır image'ın Pod'u rastgele UID ile çalışır.

**Ana mesaj:** Demo bitince öğrenciler LAB-07-01'e başlar; Yol A' ile (kurs image'ı) başlayın, Yol B yedektir.

::: notes
Süre: 8 dk.
Eğitmen demosu D1. Sırayla: oc create deployment ile bir Deployment oluşturup oc get all ile yalnızca bir nesne olduğunu gösterin. Sonra aynı image için oc new-app çalıştırıp ImageStream, Deployment ve Service'i listeleyin; Route olmadığını vurgulayın.
Üçüncü adım demonun kalbi: root isteyen resmî nginx image'ını dağıtın, Pod'un CrashLoopBackOff'a düşmesini bekleyin, oc logs previous ile Permission denied satırını gösterin. Sonra hazır bir image ile aynı işi yapın ve oc exec ile id çıktısında rastgele UID'yi gösterin.
Mesaj: OpenShift'e hazır image'ı seçin; çözüm yetki değil image'dır. Demo ortamında Docker Hub hız sınırına takılırsanız root-image adımını anlatarak geçin.
Ekranda token, kubeconfig ya da proje kimliği görünmesin. Çıktılar örnektir.
Soru: Bu Pod neden CrashLoopBackOff'ta ve ilk baktığınız yer neresi?
:::

## 17. LAB-07-01 — Hazır Image'dan Dağıtım ve Service
<!-- type: lab -->

- LAB-07-01
- Hazır Image'dan Dağıtım ve Service
- Süre
- 35 dk
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- Projeyi hazırlayın, APP_IMAGE seçin
- oc create deployment ile dağıtın
- Pod'un UID ve SCC değerini gösterin
- oc expose deployment ile Service oluşturun
- EndpointSlice ve cluster içi curl: 200
- Aynı image'ı oc new-app ile karşılaştırın
- Başarı ölçütü: hello-web 1/1 hazır; UID 0 değil, SCC restricted-v2; Service uç noktası dolu; curl 200; new-app farkı tablosu dolu.

**Ana mesaj:** hello-web 1/1 hazır; UID 0 değil, SCC restricted-v2; Service uç noktası dolu; curl 200; new-app farkı tablosu dolu.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-07-01-deploy-from-image.md. Sınıfı Yol A' ile başlatın: APP_IMAGE değişkeni ghcr.io hakanbayraktar hello-web v3. Yol B yedek: ubi10 httpd. Her iki yolda sonraki adımlar aynı.
İlk image çekilmesi 15 ile 60 saniye sürebilir; beklerken restricted-v2 ve UID aralığını anlatın. Adım 3'te UID'yi kanıtlayın, Adım 6'da new-app karşılaştırma tablosunu doldurtun.
Sık hatalar: yanlış projede çalışmak, port eşleşmemesi, Docker Hub hız sınırı. Challenge: root nginx, bozuk Service, new-app önizleme.
Temizlik adımı labın sonunda; Sandbox kotası için mutlaka uygulatın.
Soru: Service'in arkasında EndpointSlice boş olsaydı curl ne derdi?
:::

## 18. Router: kapıdaki görevli
<!-- type: diagram -->

*Dışarıdan gelen HTTP ve HTTPS isteğini Route kurallarına göre Pod'a ileten HAProxy bileşeni.*

- İstemci
- tarayıcı · curl
- openshift-ingress projesi
- Router (HAProxy)
- Route başına bir kural
- Ingress Operator
- router'ı yönetir
- Pod'lar
- Service arkasındaki hazır Pod'lar
- Route nesneleri
- host · tls · to
- Edge ve re-encrypt'te TLS router'da çözülür; ayarlar (Ingress Controller, sharding) cluster-admin işidir ve M14'te anlatılır.

**Ana mesaj:** Router isteği Service'in sanal IP'sine değil, EndpointSlice'taki Pod IP'lerine doğrudan gönderir.

::: notes
Süre: 3 dk.
Pod ve Service IP'leri yalnızca cluster'ın içinden erişilebilir. Dışarıdan gelen bir HTTP isteğini içeri alan bileşen router'dır. OpenShift'te router, Ingress Operator'ın yönettiği, HAProxy tabanlı bir Ingress Controller'dır ve openshift-ingress projesinde Pod olarak çalışır.
Router cluster'daki bütün Route nesnelerini izler ve her biri için HAProxy yapılandırmasına bir kural ekler: şu host adıyla gelen istekleri şu Service'in arkasındaki Pod'lara ilet.
Kritik ayrıntı: router isteği Service'in sanal IP'sine değil, EndpointSlice'taki Pod IP'lerine doğrudan gönderir. Route'un yük dengelemesi, yani birazdan göreceğiniz ağırlıklar ve oturum yapışkanlığı, bu yüzden router'da yapılır.
Soru: Router, Service'in ClusterIP'sini kullanmıyorsa Service'in Route'daki işlevi nedir?
:::

## 19. Route'un adresi nereden gelir?
<!-- type: diagram -->

*Host adı vermezseniz OpenShift üretir; joker DNS kaydı bütün alt adları router'a götürür.*

- hello-web
- Route adı
- lab07-web
- Proje adı
- apps-crc.testing
- Uygulama alan adı
- İstemci
- adı DNS'e sorar
- DNS · *.apps.alan-adı
- joker kayıt → router IP
- Router
- host eşleşmesi → Route
- ENV-01: hello-web-lab07-web.apps-crc.testing
- Sandbox: hello-web-<KULLANICI>-dev.apps.<sandbox-alan-adı>

**Ana mesaj:** Joker kayıt sayesinde Route adresleri DNS'e tek tek eklenmez.

::: notes
Süre: 2 dk.
M02'de joker DNS kaydını gördünüz. OpenShift kurulumunda cluster'ın uygulama alan adı için böyle bir kayıt oluşturulur ve router'ı gösterir. Route oluştururken host adı vermezseniz ad şu biçimde üretilir: route adı, tire, proje adı, nokta, uygulama alan adı.
Joker kayıt sayesinde bu adı DNS'e kimsenin tek tek eklemesi gerekmez: istemci adı sorar, DNS router'ın IP'sini döndürür, router host adına bakıp doğru Route'u bulur. ENV-01 ve Sandbox örnekleri alttaki iki şeritte.
Kendi alan adınızı da verebilirsiniz, ama o adın DNS kaydını ve sertifikasını sağlamak sizin işinizdir; Sandbox'ta özel host adlarının kabul edilip edilmediği doğrulanmalı. Cluster'ın uygulama alan adını cluster-admin ingresses config nesnesinden okur; siz Route'un host adına bakmanız yeterli.
Soru: Kendi Route adresinizin dört parçasını söyleyebilir misiniz?
:::

## 20. Route oluşturmanın dört yolu
<!-- type: table -->

*Hepsi hedef Service'in etiketlerini Route'a kopyalar; --hostname, --path, --name ile ayarlanır.*

- Komut
- Sonuç
- Router → Pod
- oc expose service AD
- TLS'siz (HTTP) Route; adı Service adı
- HTTP
- oc create route edge AD --service=S --insecure-policy=Redirect
- Edge TLS; HTTP isteği HTTPS'e yönlenir
- oc create route passthrough AD --service=S --port=https
- TLS Pod'a kadar gider; router içeriği görmez
- Aynı TLS bağlantısı
- oc create route reencrypt AD --service=S --port=https
- Router çözer, Pod'a yeniden şifreler
- Yeni TLS bağlantısı

**Ana mesaj:** oc get route: TERMINATION sütunu boşsa Route'ta TLS yoktur.

::: notes
Süre: 2 dk.
Route oluşturmanın dört yolu. oc expose service TLS'siz bir Route oluşturur: adı Service adıdır ve Service'in etiketlerini taşır. TLS'li Route için oc create route alt komutları var: edge, passthrough ve reencrypt. Bunların farkını bir sonraki bölümde ayrıntılı çizeceğiz; şimdi komut biçimlerini tanıyın.
oc get route çıktısı HOST/PORT, SERVICES, PORT ve TERMINATION sütunlarını gösterir; TERMINATION boşsa TLS yok demektir. oc describe route hangi router tarafından kabul edildiğini ve arkasındaki uç noktaları gösterir.
Soru: Bir Route'un TLS'li olup olmadığını hangi sütundan anlarsınız?
:::

## 21. Route'un alanları: dört satırda dış adres
<!-- type: diagram -->

*apiVersion route.openshift.io/v1; hedef yalnızca bir Service olabilir.*

- Route · örnek
- kind: Route
- spec:
-   host: hello-web-secure.apps-crc.testing
-   to:
-     kind: Service
-     name: hello-web
-     weight: 100
-   port:
-     targetPort: 8080
-   tls:
-     termination: edge
-     insecureEdgeTerminationPolicy: Redirect
- host
- Dış adres; boşsa üretilir
- to ve alternateBackends
- Hedef Service; 0–256 ağırlık; en çok 3 ek Service
- port.targetPort
- Service'in hangi portuna gidileceği
- tls
- termination ve insecureEdgeTerminationPolicy

**Ana mesaj:** Alan yoksa varsayılan: host üretilir, weight 100, TLS yok, insecure politika None.

::: notes
Süre: 3 dk.
Soldaki YAML bir edge Route. Dört alan grubunu sağdaki kartlarla eşleştirin. Host dış adresi verir; boşsa üretilir. To hedef Service ve ağırlığıdır: kind yalnızca Service olabilir, weight sıfır ile 256 arası, varsayılan 100. Trafiği bölmek için alternateBackends alanı en fazla üç ek Service alır; bunu strateji bölümünde kullanacağız. Port targetPort Service'in hangi portuna gidileceğini söyler. Tls bölümünde termination edge, passthrough ya da reencrypt olur; insecureEdgeTerminationPolicy düz HTTP isteğine ne yapılacağını belirler.
Path alanı yalnızca o yolla başlayan istekleri bu Route'a yönlendirir. Özel sertifika için certificate, key ve caCertificate alanları var; bunlar M14'te.
Soru: tls bölümünü hiç yazmazsanız Route nasıl davranır?
:::

## 22. Ingress de çalışır: arkasında yine Route vardır
<!-- type: compare -->

*Yeni nesil Gateway API OpenShift'te de vardır; M14'te ele alınır.*

- Kubernetes Ingress
- M04'te kullandınız
- networking.k8s.io/v1 standardı
- OpenShift Route üretir
- Adı Ingress adı + rastgele sonek
- Manifest'ler taşınır
- M04 YAML'ları OpenShift'te çalışır
- Sınırlı özellik
- Passthrough, re-encrypt, ağırlık annotation ile
- OpenShift Route
- OpenShift'e özgü
- route.openshift.io/v1
- Üç TLS türü doğrudan
- edge, passthrough, re-encrypt
- alternateBackends
- Ağırlıklı trafik bölme
- Annotation'lar
- Zaman aşımı, balance, disable_cookies

**Ana mesaj:** Bu kursta OpenShift uygulamaları için Route kullanılır.

::: notes
Süre: 2 dk.
M04'te Kubernetes'in standart Ingress nesnesini kullandınız. OpenShift Ingress nesnelerini de destekler: bir Ingress oluşturduğunuzda OpenShift onu okuyup karşılık gelen bir ya da birkaç Route oluşturur; adı Ingress adı artı rastgele sonektir. Yani M04'teki Ingress manifest'leriniz burada çalışır, arkada yine router ve Route vardır.
Route ise OpenShift'e özgüdür ve Ingress'te standart olmayan özellikleri doğrudan sunar: passthrough ve re-encrypt TLS, ağırlıklı alternateBackends, annotation'larla zaman aşımı ve yük dengeleme ayarları. Bu kursta OpenShift uygulamaları için Route kullanıyoruz.
Soru: Hangi durumda Ingress'i, hangi durumda Route'u seçerdiniz?
:::

## 23. Bir isteğin yolu: istemci → DNS → router → Pod
<!-- type: diagram -->

*Route kuralı router'a, EndpointSlice Pod IP'lerine götürür; NetworkPolicy router'a izin verir.*

- İstemci
- curl · tarayıcı
- DNS
- *.apps → router
- 1 ad
- openshift-ingress
- Router
- HAProxy · TLS burada biter
- Sizin projeniz
- Route
- host · tls · to
- Service
- selector
- EndpointSlice
- Pod IP'leri
- Pod v1
- 2 HTTPS
- 3 doğrudan Pod IP'sine
- NetworkPolicy
- Router host ağında çalışıyorsa (OpenShift Local, bare metal) NetworkPolicy iki seçici ister: sonraki slayt.

**Ana mesaj:** Router Pod IP'sine doğrudan gider; Service ve EndpointSlice hedef listesini bilen taraftır.

::: notes
Süre: 4 dk.
Bu slayt modülün en önemli şeması; öğrenciler kendi defterlerine çizsin. Okuma sırası: bir, istemci Route'un host adını DNS'e sorar, joker kayıt router'ın adresini döndürür. İki, istemci router'a bağlanır; HTTPS'te TLS el sıkışmasındaki SNI alanı host adını taşır, HTTP'de Host başlığından anlaşılır; router hangi Route'a gideceğini buradan bilir. Edge ve re-encrypt'te TLS burada çözülür.
Üç, router Route'un hedef Service'inin EndpointSlice'ındaki hazır Pod IP'lerinden birini seçer ve isteği doğrudan Pod'a gönderir. Re-encrypt'te yeniden şifreleyerek, passthrough'da şifreli bağlantıyı olduğu gibi. Projede NetworkPolicy varsa, router'dan gelen trafiğe izin veren bir politika gerekir; sarı kutu bunu hatırlatıyor.
Alt şerit önemli bir not içeriyor: router her cluster'da aynı şekilde yayınlanmaz. Bulutta bir yük dengeleyici ile, OpenShift Local ve bare metal'de host ağında çalışır; bunun NetworkPolicy'ye etkisini iki slayt sonra çizeceğiz.
Soru: Bu yolun hangi halkası koparsa 503 görürsünüz, hangisinde DNS hatası?
:::

## 24. Route çalışmıyor: içten dışa beş halka
<!-- type: table -->

*Önce cluster içinden deneyin: oc exec m07-client -- curl http://AD:8080/ → 200 ise sorun Route'tadır.*

- Halka
- Ne kontrol edilir
- Bozuksa belirti
- 1 · Pod
- oc get pods -l app=AD -o wide: READY 1/1, Running
- Route 503 (Application is not available)
- 2 · Service
- oc get svc AD: seçici ve targetPort
- EndpointSlice boş → 503
- 3 · EndpointSlice
- oc get endpointslices -l kubernetes.io/service-name=AD
- Boş ya da yanlış port → 503
- 4 · Route
- oc get route AD: doğru Service, port, TLS türü
- 503, TLS hatası, yanlış uygulama
- 5 · DNS ve router
- getent hosts HOST: router IP'sine çözülüyor mu
- Could not resolve host, zaman aşımı

**Ana mesaj:** Teşhis hep içten dışa: Pod, Service, EndpointSlice, Route, DNS.

::: notes
Süre: 3 dk.
Bir Route çalışmıyor dendiğinde sorunu bulmanın yolu, isteğin geçtiği halkaları içten dışa tek tek doğrulamaktır. Pod hazır mı; Service seçicisi ve targetPort doğru mu; EndpointSlice'ta Pod IP'si ve portu var mı; Route doğru Service'e ve porta mı gidiyor, TLS türü doğru mu; DNS adı router'a çözülüyor mu.
Hızlı bir ayrım yöntemi: cluster içinden Service'i doğrudan deneyin. agnhost image'ı argümansız çalışınca hiçbir şey yapmadan bekler ve içinde curl bulunur; oc exec ile Service adına istek atın, yalnızca durum kodunu yazdırın. 200 geliyorsa Pod ve Service sağlam; sorun Route'ta, router'da ya da DNS'tedir.
Soru: Cluster içinden 200, dışarıdan 503 alıyorsunuz. Hangi iki halkaya bakarsınız?
:::

## 25. NetworkPolicy okumak: varsayılan açık, seçilince kapalı
<!-- type: table -->

*Pod bir politika tarafından seçilince yalnızca izin verilenleri kabul eder; politikalar toplanır (additive).*

- Politika
- İzin verdiği
- Neden gerekir
- allow-same-namespace
- Aynı projedeki Pod'lardan gelen her bağlantı
- Uygulamanın parçaları birbirine erişsin
- allow-from-openshift-ingress
- Router'ın bulunduğu projeden gelenler
- Route çalışsın
- allow-from-openshift-monitoring
- İzleme bileşenlerinden gelenler
- Metrikler toplansın

**Ana mesaj:** Sandbox'ta hazır gelen politikaları silmeyin veya değiştirmeyin; Route çalışmaz hale gelebilir.

::: notes
Süre: 2 dk.
Varsayılan olarak bir projedeki Pod'lar her yerden bağlantı kabul eder. Bir Pod herhangi bir NetworkPolicy tarafından seçildiğinde ise yalnızca o politikaların izin verdiği bağlantıları kabul eder. Politikalar toplanır: birden çok politika bir Pod'u seçiyorsa, herhangi birinin izin verdiği bağlantı geçer.
Çok kiracılı projelerde tipik üç politika var: aynı proje, router, izleme. Bu düzende başka bir projedeki Pod sizin Service'inize erişemez ama Route üzerinden gelen istekler router'dan geçtiği için çalışır.
Sandbox'ta bu üç politika hazır gelir; oc get networkpolicy ve oc describe ile okuyun, oc auth can-i ile politika oluşturma yetkinizi sorun. Sandbox'a özgü ek bir engel olup olmadığı doğrulanmalı. NetworkPolicy tasarımı, yani varsayılan reddetme ve mikro segmentasyon, M14'ün konusudur.
Soru: Aynı projede iki politika bir Pod'u seçiyor; biri izin veriyor, diğeri vermiyor. Sonuç ne olur?
:::

## 26. Router host ağındaysa iki namespaceSelector gerekir
<!-- type: diagram -->

*from altındaki maddeler "veya" ile bağlanır; iki router yayınlama biçimini birlikte kapsar.*

- openshift-ingress
- policy-group …/ingress · bulut (LoadBalancer)
- openshift-host-network
- policy-group …/host-network · OpenShift Local, bare metal
- allow-from-openshift-ingress
- namespaceSelector: ingress
- VEYA
- namespaceSelector: host-network
- Kendi yazdığınız politikada ikisi birlikte
- Pod
- hello-web
- Ingress Operator'ın kendi canary politikası da bu yüzden iki seçici kullanır; platform None kurulumda router varsayılan olarak HostNetwork'tür.

**Ana mesaj:** HostNetwork'te host ağı projesi ingress etiketini taşımıyorsa, yalnızca ingress seçicili politika Route'u bozar: 503 veya zaman aşımı.

::: notes
Süre: 3 dk.
Router'ın Pod'larınıza bağlantısının hangi namespace'ten geliyormuş gibi görüneceği, router'ın nasıl yayınlandığına bağlıdır. Bulut sağlayıcıdaki cluster'larda ve Sandbox'ta router bir yük dengeleyici ile yayınlanır ve trafik openshift-ingress projesinden gelmiş görünür; policy-group ingress etiketi bunu seçer.
Platformu None olan kurulumlarda, yani bare metal'de ve OpenShift Local'da, router HostNetwork ile çalışır. OVN-Kubernetes bu trafiği node'un kendi ağı olarak, openshift-host-network projesi olarak değerlendirir; host-network etiketi bunu seçer.
Belgelerdeki allow-from-openshift-ingress örneği yalnızca ingress etiketini seçer. Router HostNetwork ile çalışıyorsa sonuç, openshift-host-network projesinin ingress etiketini de taşıyıp taşımadığına bağlıdır. Eski sürümlerde bu etiket yoktu (OCPBUGS-29299); o durumda router'ın istekleri reddedilir ve Route 503 ya da zaman aşımı verir. Kursun OpenShift Local 5.0.0 provasında proje iki etiketi de taşıyordu ve tek seçicili politika Route'u bozmadı. Genel öneri: kendi yazdığınız politikada iki namespaceSelector maddesini birlikte kullanın; from altındaki maddeler veya ile bağlandığı için iki biçimi de kapsar.
Bu bir eğitmen ipucu: ENV-01 demo ortamında önce oc get namespace openshift-host-network --show-labels ile etiketlere bakın; 5.0.0'da tek seçicili politika Route'u bozmaz, bu yüzden bozulmayı canlı göstermeye çalışmayın, etiket farkını anlatın. Host ağı ayrıntısı bu modülün sınırıdır; yönetici geçmişi olan öğrencileri M14 ve M11'e yönlendirin.
Soru: Host ağı projesi ingress etiketini taşımayan bir HostNetwork cluster'ında yalnızca ingress seçicili politika eklerseniz Route'a ne olur?
:::

## 27. Demo D2: Route, istek yolu ve 503 (6 dk)
<!-- type: flow -->

*503 sayfası uygulamanın değil, router'ın sayfasıdır.*

- oc get route
- 1 · Route açın
- oc expose service; host adını ve TERMINATION sütununu okuyun.
- oc get svc,route
- 2 · Yolu izleyin
- Pod, Service, EndpointSlice ve Route sırayla.
- oc scale --replicas=0
- 3 · Kopya 0
- Router'ın 503 sayfası: gönderecek Pod'um yok.
- oc scale --replicas=1
- 4 · Kopya 1
- Pod hazır olunca EndpointSlice dolar, yanıt 200.

**Ana mesaj:** 503 görünce önce EndpointSlice: boşsa router'ın gideceği Pod yoktur.

::: notes
Süre: 6 dk.
Eğitmen demosu D2. oc expose service ile TLS'siz bir Route açın, oc get route ile host adını ve TERMINATION sütununu okuyun. Sonra oc get pods, svc, endpointslices ve route komutlarıyla yolu içten dışa gezin.
Demonun vurucu kısmı: Deployment'ı sıfır kopyaya ölçekleyin, Route'a istek atın ve router'ın Application is not available sayfasını gösterin. Mesaj: bu sayfa uygulamanın değil router'ın sayfasıdır; gönderecek Pod'u yoktur. Sonra kopyayı bire çıkarın, EndpointSlice'ın dolmasını izleyin ve yanıtın 200 olduğunu gösterin.
Ek adım zaman yoksa bu demonun sonuna üç dakika NetworkPolicy gösterimi olarak eklenir. Çıktılar örnektir; ENV-01'de adresler VM içinden çözülür.
Soru: Kopya sıfırken sayfayı kim üretti?
:::

## 28. LAB-07-02 — Route ile Dışarıya Açma
<!-- type: lab -->

- LAB-07-02
- Route ile Dışarıya Açma
- Süre
- 35 dk
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- TLS'siz Route oluşturun, curl ile 200
- ENV-01: CURL_OPTS ayarını yapın
- Route'u inceleyin (describe, jsonpath)
- Edge + Redirect Route; HTTP → HTTPS
- Yolu izleyin; kopya 0 ile 503'ü üretin
- Başarı ölçütü: HTTP Route 200; edge Route 200; HTTP isteği 3xx ve location https; kopya 0 → 503, kopya 1 → 200.

**Ana mesaj:** HTTP Route 200; edge Route 200; HTTP isteği 3xx ve location https; kopya 0 → 503, kopya 1 → 200.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-07-02-expose-with-route.md. Atlanamaz. LAB-07-01'deki hello-web uygulamasını kullanır; yapmayanlar için hızlı kurulum bloğu var. ENV-01 öğrencileriyle CURL_OPTS adımını birlikte yapın; yeni bir Route host'u eklendiğinde bu değişkeni yeniden tanımlamak gerekir.
Sık hata: https yerine http ile edge Route denemek (Redirect yok) ve router hata sayfası almak. Edge Route'u TLS konuşan Pod'a açmak da bir tuzak; bunu bir sonraki labda göreceğiz.
Challenge: path Route, Redirect yerine Allow, Route'u doğrudan Deployment'a açma denemesi. Sandbox Route'ları internete açıktır; lab bitince silin.
Soru: Redirect ayarı olmadan http isteği neden 503 verir?
:::

## 29. LAB-07-02 — Ek Adım: NetworkPolicy'yi Okuyun
<!-- type: lab -->

- LAB-07-02
- Ek Adım: NetworkPolicy'yi Okuyun
- Süre
- +10 dk
- Ortam
- ENV-00 okur · ENV-01 ekler
- Yetki
- developer
- Tür
- Ek adım
- Bu labda
- oc get ve describe networkpolicy
- oc auth can-i create networkpolicies
- ENV-01: iki politikayı ekleyin
- Başka projeden curl: engellenir
- Route'un çalışmaya devam ettiğini doğrulayın
- Başarı ölçütü: ENV-01: başka projeden 000 (bağlantı yok), Route 200; Sandbox: politikalar okundu ve yorumlandı.

**Ana mesaj:** ENV-01: başka projeden 000 (bağlantı yok), Route 200; Sandbox: politikalar okundu ve yorumlandı.

::: notes
Süre: 10 dk lab.
Bu ek adım LAB-07-02 içindedir; ayrı bir saat dilimi değil, 10 dakikalık bir uzantıdır. ENV-01'de iki politika eklenir: aynı proje ve router. Politika dosyası iki namespaceSelector maddeli biçimdedir; yalnızca ingress seçicili sürüm 5.0.0'da Route'u bozmaz (host ağı projesi ingress etiketini de taşır), eski sürümlerde bozar.
Sandbox öğrencileri hazır politikaları yalnızca okur ve yorumlar; silmeyin ya da değiştirmeyin. Zaman yoksa bu adım D2 sonunda 3 dakikalık demo olarak gösterilir.
Challenge sorusu: Sandbox'ta başka bir öğrencinin Pod'u sizin Service'inize erişebilir mi? Cevap: hayır; aynı proje ve router, izleme istisnaları dışında bağlantı kabul edilmez.
Soru: Başka projedeki Pod'dan curl neden engellendi, Route neden çalışıyor?
:::

## 30. TLS nerede çözülüyor, istemci kimin sertifikasını görüyor?
<!-- type: diagram -->

- Güvensiz (HTTP)
- İstemci
- HTTP
- Router
- HTTP görür
- Pod
- :8080 / :8443
- edge
- HTTPS · router sertifikası
- TLS burada biter
- passthrough
- HTTPS · Pod sertifikası
- içeriği görmez (SNI)
- aynı TLS bağlantısı
- re-encrypt
- çözer, yeniden şifreler
- yeni HTTPS · Pod sertifikası

**Ana mesaj:** Edge varsayılan; passthrough uygulamanın TLS'i için; re-encrypt uçtan uca + HTTP özellikleri için.

::: notes
Süre: 5 dk.
Bu şemanın okuma anahtarı: yeşil ok şifreli, kırmızı ok düz metin. Route'ta asıl soru şu: şifreli bağlantı nerede çözülüyor ve istemci kimin sertifikasını görüyor?
Birinci satır güvensiz HTTP: yalnızca deneme için, üretimde kullanılmaz. Edge: istemci router'ın sertifikasını görür, TLS router'da biter, router Pod'a düz HTTP konuşur; uygulamanızda değişiklik gerekmez. Passthrough: router TLS'i çözmez, bağlantıyı olduğu gibi Pod'a geçirir ve hangi Pod'a gideceğini SNI alanındaki host adından anlar; istemci Pod'un sertifikasını görür. Re-encrypt: router istemciyle kendi sertifikasıyla konuşur, isteği çözer, sonra Pod'a yeni bir TLS bağlantısı açar; Pod'un sertifikasına güvenmesi gerekir.
Edge'de cluster içi ağda router ile Pod arası şifresizdir; bu yüzden uçtan uca şifreleme gerekiyorsa passthrough ya da re-encrypt seçilir.
Soru: Uygulama istemci sertifikasını doğrulayacak, yani mTLS yapacak. Hangi tür?
:::

## 31. Hangi türü ne zaman seçersiniz?
<!-- type: table -->

- Tür
- İstemci hangi sertifikayı görür
- Router → Pod
- Router içeriği görür mü
- Ne zaman
- edge
- Router'ınki (joker veya özel)
- HTTP
- Evet
- Varsayılan tercih; uygulama TLS bilmez
- passthrough
- Pod'unki
- Aynı TLS bağlantısı
- Hayır (yalnız SNI)
- mTLS, uçtan uca şifreleme, HTTP dışı TLS
- re-encrypt
- Router'ınki
- Yeni TLS bağlantısı
- Uçtan uca şifreleme ve yol, çerez, başlık
- Güvensiz
- Yok
- Yalnızca deneme

**Ana mesaj:** Kural: kullanıcıya açık her Route en az edge + Redirect olmalıdır.

::: notes
Süre: 3 dk.
Bu tablo seçim rehberi; öğrenciler sağ sütunu ezberlemesin, sorular üzerinden düşünsün. Edge varsayılan tercih: sertifika tek yerde yönetilir, uygulama TLS bilmez. Passthrough: uygulama TLS'i kendisi yönetmeli; istemci sertifikası, uçtan uca şifreleme zorunluluğu ya da HTTP olmayan TLS protokolleri. Re-encrypt: uçtan uca şifreleme gerekir ama router'ın HTTP özelliklerini, yani yol, çerez ve başlık işlemlerini de kullanmak istersiniz.
Quizde sık görülen iki senaryo: istemci sertifikası doğrulayan uygulama passthrough ister; Pod'a kadar şifreleme isteyen ama yol tabanlı yönlendirme de kullanan uygulama re-encrypt ister.
Soru: Sertifikayı tek yerde yönetmek istiyorsunuz ve uygulama düz HTTP konuşuyor. Hangi tür?
:::

## 32. insecureEdgeTerminationPolicy: düz HTTP isteğine ne olur?
<!-- type: diagram -->

*Politika, TLS'li Route'a http:// ile gelen isteği yönetir. Varsayılan None.*

- http://host/
- Düz HTTP isteği
- None
- varsayılan
- 503 · Application is not available
- İstek Route'a eşlenmez; uygulamaya ulaşmaz
- Allow
- geçici
- 200 · uygulama HTTP ile yanıtlar
- Düz HTTP'ye izin verir; bilinçli kullanın
- Redirect
- önerilen
- 302 → https://host/ → 200
- location başlığı HTTPS adresini verir
- Passthrough'da yalnızca None veya Redirect kullanılabilir; Allow desteklenmez.

**Ana mesaj:** Tarayıcıya yazılan adreslerde HTTP'yi Redirect ile HTTPS'e çevirin; Allow yalnızca geçici.

::: notes
Süre: 3 dk.
Edge Route'ta TLS router'da sonlanır; Pod düz HTTP konuşur. Komut: oc create route edge ad, service, insecure-policy Redirect. Ayarı vermezseniz varsayılan None olur: aynı host'a düz HTTP ile gelen istek bu Route'a hiç eşlenmez ve router'ın Application is not available hata sayfasını alırsınız; uygulamaya ulaşmaz. Durum kodu canlı provada doğrulanmalı.
Üç değer: None reddeder, Allow izin verir, Redirect HTTPS'e yönlendirir. Kural: kullanıcıların tarayıcıya yazdığı adreslerde Redirect kullanın; Allow yalnızca bilinçli, geçici durumlar için.
Passthrough'da Allow desteklenmez: yalnızca None ya da Redirect.
Soru: Edge Route'a http ile gittiniz ve 503 aldınız. Uygulama mı bozuk, ayar mı eksik?
:::

## 33. Pod TLS sunuyorsa iki seçenek: passthrough ve re-encrypt
<!-- type: compare -->

*Passthrough'da Pod sertifikası iç ada geçerliyse tarayıcı uyarı verir: lab'da beklenen.*

- passthrough
- Pod sertifikası görünür
- İstemci Pod'un sertifikasını görür
- SNI ile Pod bulunur
- Router yalnız host adını okur
- Yol ve çerez yok
- --path ve HTTP çerezleri kullanılamaz
- Varsayılan: source
- Aynı istemci IP'si aynı Pod'a
- re-encrypt
- Router sertifikası görünür
- Sonra Pod'a yeni TLS bağlantısı
- Pod CA'sına güvenir
- destinationCACertificate; boşsa Service CA
- HTTP özellikleri açık
- Yol, çerez, başlık işlenebilir
- Service CA ile kolay
- Pod sertifikası OpenShift ürettiyse ek iş yok
- ve

**Ana mesaj:** Passthrough router'ı kör geçişe çevirir; re-encrypt router'ın HTTP gücünü korur.

::: notes
Süre: 3 dk.
İkisi de Pod'un TLS sunmasını gerektirir. Passthrough: router TLS'i çözmez; hangi Pod'a gideceğini, TLS el sıkışmasının başında istemcinin açıkça gönderdiği SNI alanındaki host adından anlar. Route'a sertifika verilmez, Pod kendi sertifikasını sunar. Router içeriği görmediği için yol tabanlı yönlendirme ve HTTP çerezleri kullanılamaz; yük dengeleme varsayılanı source'tur.
Dikkat: Pod sertifikası Route host adı için değil de iç ad için üretilmişse, tarayıcı ve curl ad uyuşmuyor uyarısı verir. Lab'da bu beklenen bir durum; gerçek kullanımda Pod'a Route host adına geçerli bir sertifika verilir.
Re-encrypt: router istemciyle kendi sertifikasıyla konuşur, isteği çözer, Pod'a yeni bir TLS bağlantısı açar. Router'ın Pod sertifikasına güvenmesi gerekir: dest-ca-cert verilmezse oc yardım metnine göre varsayılan Service CA'dır; Pod'un sertifikası OpenShift'in ürettiği bir service serving certificate ise ek bir şey vermeniz gerekmez. Sınıfa sorun: Re-encrypt'te router Pod sertifikasına neden güveniyor?
Soru: Passthrough'da router hangi bilgiyle doğru Pod'u buluyor?
:::

## 34. Pod'a kolay sertifika: service-ca denetleyicisi
<!-- type: flow -->

*Sertifika süresi dolmadan kendiliğinden yenilenir; Sandbox'ta çalıştığı doğrulanmalı.*

- oc annotate service
- 1 · Annotation ekleyin
- Service'e serving-cert annotation'ı eklenir.
- oc get secret
- 2 · Secret oluşur
- tls.crt ve tls.key; yalnız servis.proje.svc adına geçerli.
- volumeMount
- 3 · Pod bağlar
- Secret volume olarak bağlanır; Pod TLS sunar.
- oc create route
- 4 · Route açın
- Passthrough ya da re-encrypt; yenileme otomatik.

**Ana mesaj:** Re-encrypt'te Service CA'dan gelen sertifikaya router varsayılan olarak güvenir; ek CA vermezsiniz.

::: notes
Süre: 3 dk.
Passthrough ve re-encrypt için Pod'un bir sertifikası olmalı. OpenShift bunu sizin için üretebilir. Service'e service dot beta dot openshift dot io slash serving-cert-secret-name annotation'ını eklersiniz. service-ca denetleyicisi bunu görünce aynı projede o adla bir Secret oluşturur: tls.crt ve tls.key anahtarları vardır; sertifika yalnızca servis, proje, svc iç adı için geçerlidir ve süresi dolmadan kendiliğinden yenilenir.
Pod bu Secret'ı volume olarak bağlayıp sertifikayı kullanır. Lab'da kullandığımız agnhost image'ı M04'ten tanıdık: bir TLS sunucusu olarak çalışır. Bu annotation'ı normal bir proje kullanıcısının ekleyebilmesi beklenir; Sandbox'ta çalıştığı doğrulanmalı.
Bekleme noktası: Secret'ın oluşması ve Pod'un başlaması birkaç saniye ile bir dakika sürer; bu sırada service-ca ve otomatik yenilemeyi anlatın.
Soru: Service serving certificate neden yalnızca iç ad için geçerlidir ve bu passthrough'da ne sorun çıkarır?
:::

## 35. Hangi sertifikayı görüyorum? Varsayılan joker sertifika
<!-- type: diagram -->

*SNI ile host adını gönderin; sunulan sertifikanın konusuna ve imzalayanına bakın.*

- Komut (openssl varsa)
- openssl s_client -connect HOST:443 \
-   -servername HOST </dev/null 2>/dev/null \
-   | openssl x509 -noout -subject -issuer
- edge ve re-encrypt
- Router'ın varsayılan joker sertifikası: *.apps.<alan-adı>
- passthrough
- Pod'un sertifikası: CN=servis.proje.svc
- ENV-01 ve yeni cluster
- Kendinden imzalı; tarayıcı güvenmez, curl için -k
- Kurumsal cluster'larda yönetici varsayılan sertifikayı kurum CA'sıyla değiştirir (M14).
- Windows'ta openssl yoksa curl -vk https://HOST/ çıktısındaki sertifika satırlarına bakın veya komutu GCP VM'de çalıştırın.

**Ana mesaj:** Edge ve re-encrypt'te router'ın joker sertifikasını, passthrough'da Pod'un sertifikasını görmelisiniz.

::: notes
Süre: 2 dk.
Edge ve re-encrypt Route'lara sertifika vermezseniz router, Ingress Controller'ın varsayılan sertifikasını sunar: yıldız nokta apps nokta cluster alan adına geçerli joker sertifika. Yeni kurulmuş cluster'da ve OpenShift Local'da bu Ingress Operator'ın kendi imzaladığı bir sertifikadır; tarayıcı güvenmez, curl için dash k gerekir. Kurumsal cluster'larda yönetici bunu kurumun CA'sıyla imzalanmış bir sertifikayla değiştirir. Sandbox'ta güvenilen bir sertifika beklenir, doğrulanmalı.
Hangi sertifikayı gördüğünüzü openssl s_client ile okursunuz: servername ile SNI gönderilir, router hangi Route'a gideceğini buna bakarak anlar; x509 komutu sunulan sertifikanın konusunu ve imzalayanını yazar.
Kendi alan adınız için özel sertifika, sertifikayı bir Secret'tan okumak ve cert-manager ile otomatik yenileme M14'ün konusu.
Soru: curl dash k neden yalnızca lab ortamında kabul edilebilir?
:::

## 36. Demo D3: üç türde sunulan sertifika (6 dk)
<!-- type: flow -->

*Aynı Pod, üç Route; istemci üç farklı sertifika görür.*

- show_cert EDGE
- 1 · edge
- Router'ın joker sertifikası sunulur.
- show_cert PT
- 2 · passthrough
- Pod'un sertifikası sunulur: servis iç adı.
- show_cert RE
- 3 · re-encrypt
- Yine router'ın sertifikası; Pod'a yeni TLS.

**Ana mesaj:** Passthrough'da istemci Pod'un sertifikasını görür: fark bu kadar somut.

::: notes
Süre: 6 dk.
Eğitmen demosu D3. Demo ortamında tls-app Pod'unu ve üç Route'u önceden hazırlayın; show_cert yardımcı fonksiyonu openssl çıktısından yalnızca konu ve imzalayanı yazdırır. Sırayla edge, passthrough ve re-encrypt adreslerine bakın.
Beklenen sonuç: edge ve re-encrypt'te router'ın joker sertifikası, passthrough'da Pod'un servis iç adı için üretilmiş sertifikası. Subject satırlarını yan yana okutun. Çıktılar örnektir.
D3'ün Sandbox'ta çalıştığı doğrulanmalı; çalışmazsa ENV-01 demo ortamında gösterin.
Soru: Hangi Route'ta istemci Pod'un sertifikasını görüyor ve bunu nasıl anladınız?
:::

## 37. LAB-07-03 — Route TLS Sonlandırma Türleri
<!-- type: lab -->

- LAB-07-03
- Route TLS Sonlandırma Türleri
- Süre
- 30 dk
- Ortam
- ENV-01 · ENV-00 (doğrulanmalı)
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- show_cert ve CURL_OPTS ayarı
- Service'e serving-cert annotation'ı
- TLS sunan tls-app uygulamasını başlatın
- Passthrough Route
- Re-encrypt Route
- Üç türü yan yana karşılaştırın
- Başarı ölçütü: Secret tls-app-cert var; passthrough'ta CN=tls-app.PROJE.svc, re-encrypt'te joker sertifika; karşılaştırma tablosu dolu.

**Ana mesaj:** Secret tls-app-cert var; passthrough'ta CN=tls-app.PROJE.svc, re-encrypt'te joker sertifika; karşılaştırma tablosu dolu.

::: notes
Süre: 30 dk lab.
Lab dosyası: labs/LAB-07-03-route-tls-termination.md. Sandbox'ta passthrough ve re-encrypt izni ile service serving certificate üretimi doğrulanmalı; doğrulanmadıysa ENV-01 öğrencileri yapar, Sandbox öğrencileri eşleşip izler. Re-encrypt kısmı zaman daralırsa demo olarak geçilebilir.
Dikkat: LAB-07-03'ten itibaren curl için bütün adları kapsayan connect-to ile 127.0.0.1 kullanılır. Tuzak: Pod sertifikası dış ada değil iç ada geçerli, passthrough'da uyarı beklenen.
Challenge: tls-app'i edge ile açma, hello-web'i re-encrypt ile açma, passthrough'a path ekleme; her biri bir kavramı pekiştirir.
Soru: Edge Route'u TLS konuşan Pod'a açtığımızda router Pod'a hangi protokolle gider, Pod ne bekler?
:::

## 38. Blok 1 özeti: dağıtımdan TLS'e altı karar
<!-- type: cards -->

- Image
- OpenShift'e hazır image: root yok, rastgele UID, grup 0.
- Service
- Seçici ve targetPort doğru; EndpointSlice dolu.
- Route
- Service'e işaret eder; host adı joker DNS'ten.
- İstek yolu
- İçten dışa beş halka; 503'ü router üretir.
- NetworkPolicy
- Router için iki seçici: ingress ve host-network.
- TLS
- Edge + Redirect varsayılan; passthrough ve re-encrypt bilinçli.

**Ana mesaj:** Soru-cevap: hangi karar sizde net değil? Ders notunun 5.1-5.5 bölümlerine dönün.

::: notes
Süre: 8 dk.
Blok kapanışı, ilk sekiz dakika. Altı kartı birlikte gözden geçirin; her kart bir kararı özetliyor. Image: OpenShift'e hazır, root yok. Service: seçici ve port doğru, EndpointSlice dolu. Route: Service'e işaret eder. İstek yolu: içten dışa, 503'ü router üretir. NetworkPolicy: router için iki seçici. TLS: edge artı Redirect varsayılan.
Sınıfa tek tek sorun: hangi kart sizin için belirsiz? Açık kalan soruları tahtaya yazın ve ikinci blokta ilgili anda dönün.
Quiz yönlendirmesi: new-app neler üretir, TLS türü seçimi iki senaryo, sertifikanın nerede olduğu, 503 veren Route.
Soru: Blok 1'den bir şeyi komşunuza iki cümleyle anlatacak olsanız hangisini seçerdiniz?
:::

## 39. Blok 1 temizliği: kotayı LAB-07-04 için boşaltın
<!-- type: diagram -->

*Her lab kendi nesnelerini etiketle siler; kalıntı build'in kotasına takılır.*

- ENV-00: oc delete all -l app=... ile hello-web, hello-app, m07-client ve tls-app nesnelerini silin; tls-app-cert Secret'ını da.
- Sandbox'ta size verilen <KULLANICI>-dev projesini silmeyin ve hazır NetworkPolicy'lere dokunmayın.
- ENV-01: lab07-web projesi silinebilir; önce oc whoami ve oc whoami --show-server ile cluster'ı doğrulayın.
- Route'ları silin: Sandbox adresleri internetten erişilebilir. Raporlara token, kubeconfig ve sır koymayın.

**Ana mesaj:** Temizlik komutları LAB-07-01..03 sonlarında; betikli liste için scripts/m07/reset.sh.

::: notes
Süre: 7 dk.
Kalan yedi dakika temizlik ve kota kontrolüne ayrılıyor. Sandbox'ta size verilen proje silinmez; yalnızca labların oluşturduğu nesneler etiketle silinir. Son kontrol komutu No resources found döndürmelidir. Build Pod'ları Completed durumunda kalır; kota için bunlara da bakın.
ENV-01'de lab07-web projesi silinebilir; yıkıcı işlem olduğu için önce oc whoami ve sunucu adresini doğrulatın. Silme geri alınamaz.
Gün sonu disiplini daha sonra: ENV-01 öğrencileri oturum bitince önce crc stop, sonra VM'i durdurur; bu sınıf sonunda teyit edilir.
Sandbox Route'larını mutlaka silin; internete açıktır.
Soru: Kotanız doluyken yeni bir build neden Pending'de kalır, hangi komutla bakarsınız?
:::

## 40. Üç build stratejisi: kurs S2I kullanır
<!-- type: cards -->

- Source (S2I)
- Kaynak kod + builder image. Containerfile gerekmez. Python, Node.js, Java, Go, PHP, Ruby, .NET, httpd. Kursun yolu.
- Docker
- Kaynakta Containerfile varsa. oc new-build --strategy=docker yalnızca Dockerfile adını tanır; Containerfile için YAML.
- Custom
- Kendi build image'ınız; nadiren, çoğu zaman yalnız yöneticiye açık.
- Pipeline (Jenkins)
- Kullanımdan kaldırıldı; modern CI/CD için OpenShift Pipelines (Tekton), M28.

**Ana mesaj:** Tarife BuildConfig, tarifin her çalıştırılmasına Build denir.

::: notes
Süre: 3 dk.
OpenShift kaynak koddan image üretmeyi cluster'ın içinde yapabilir. Bunun tarifine BuildConfig, tarifin her çalıştırılmasına Build denir. Üç strateji var. Source ya da S2I: kaynak kod ve builder image; kodunuz için hazır bir builder varsa Containerfile yazmanız gerekmez. Docker: kaynakta bir Containerfile varsa. Custom: kendi build image'ınız, nadiren ve çoğu zaman yalnızca yöneticiye açık.
Pipeline stratejisi, yani Jenkins, kullanımdan kaldırılmıştır; modern CI/CD için OpenShift Pipelines, Tekton, M28'de.
Docker stratejisinde bir tuzak: kısa yol oc new-build strategy docker depoda yalnızca Dockerfile adlı dosyayı tanır. notes-app api dizinindeki dosyanın adı Containerfile olduğu için No Dockerfile was found hatası alırsınız; LAB-07-04 challenge'ında BuildConfig'i YAML ile kuracaksınız. Docker stratejisinin Sandbox'ta izinli olduğu doğrulanmalı.
Soru: Elinizde Containerfile'lı bir depo var. Hangi stratejiyi seçersiniz ve new-build neden hata verebilir?
:::

## 41. S2I akışı: kaynak + builder image'dan rollout'a
<!-- type: diagram -->

*BuildConfig tarifi, Build çalıştırmayı, Pod'u builder image ile kaynağı birleştiren işi yapar.*

- Git deposu
- alt dizin: notes-app/api
- Builder image
- python:3.12-ubi9
- Build Pod'u
- 1 · kaynağı çek
- 2 · assemble: bağımlılıkları kur
- 3 · yeni image + run betiği
- ImageStream
- notes-api:latest → sha256
- Dahili registry
- image burada durur
- Deployment
- yeni revizyon
- tetikleyici: image.openshift.io/triggers
- BuildConfig
tarif: kaynak, strateji, çıktı
- Build notes-api-N
her çalıştırma
- Pod notes-api-N-build
Completed kalır; log okunur

**Ana mesaj:** Yeni build → etiket yeni digest'e taşınır → tetikleyici → yeni revizyon yayımlanır.

::: notes
Süre: 5 dk.
Bu şema S2I'nin tam akışı. Solda iki girdi: Git deposu ve builder image. Build Pod'u ikisini birleştirir: bir, kaynağı çeker; iki, builder image'ın assemble betiği kaynağı yerine kopyalar ve dile özgü hazırlığı yapar, Python builder'ı için requirements dosyasındaki paketleri kurar; üç, sonuç yeni bir image olarak kaydedilir, çalıştırma komutu builder'ın run betiğidir.
Image cluster'ın dahili registry'sine gönderilir ve ImageStreamTag, örneğin notes-api latest, yeni digest'e işaret eder. Deployment'taki image tetikleyicisi bu değişikliği görür ve image alanını günceller; normal bir rollout başlar.
Alt şerit nesne ilişkisini verir: BuildConfig tarif, Build her çalıştırma, build Pod'u işi yapan Pod. Build bitince Pod Completed durumunda kalır ki logunu sonradan okuyabilin.
Bekleme zamanı: ilk build 3 ile 8 dakika sürebilir; LAB-07-04'te build başlar başlamaz ImageStream bölümüne geçeceğiz.
Soru: Build Pod'u neden Completed olarak kalıyor?
:::

## 42. Git'ten uygulama: BUILDER~GIT_URL
<!-- type: diagram -->

*Tilde "bu Git deposunu bu builder ile derle" demektir.*

- python:3.12-ubi9~GIT_URL
- Builder ve kaynak; python ImageStream'i openshift projesindedir
- --context-dir=applications/notes-app/api
- Deponun kökü değil bu alt dizinden build
- --name=notes-api
- Bütün nesnelerin adı
- oc logs -f bc/notes-api
- Son build'in logunu canlı izler
- Oluşan nesneler
- ImageStream
- BuildConfig + ilk Build
- Deployment (tetikleyicili)
- Service
- Route yok

**Ana mesaj:** Kurs, sürümü sabitlemek için builder'ı açıkça yazar: python:3.12-ubi9.

::: notes
Süre: 3 dk.
Komutu parçalarına ayıralım. BUILDER tilde GIT_URL: bu Git deposunu bu builder ile derle. python iki nokta üç nokta on iki tire ubi9, paylaşımlı openshift projesindeki python ImageStream'inin üç nokta on iki tire ubi9 etiketidir. Builder vermezseniz oc new-app depodaki dosyalara bakıp dili tahmin eder; kurs sürümü sabitlemek için builder'ı açıkça yazar.
Context-dir kurs reposu birden çok uygulama içerdiği için gerekli. Name oluşan bütün nesnelerin adı. oc logs dash f bc notes-api son build'in logunu canlı izler; build bitince komut kendiliğinden sona erer.
Sağdaki kutu oluşanları listeliyor: ImageStream, BuildConfig ve hemen başlayan ilk Build, tetikleyicili Deployment, Service. Route oluşturmaz. Kaynak deposu herkese açık olmalı; özel depo için kaynak Secret gerekir, M08.
Soru: Builder'ı yazmazsak oc new-app ne yapar ve neden kurs yine de yazar?
:::

## 43. BuildConfig'in dört alanı: kaynak, strateji, çıktı, tetikleyici
<!-- type: diagram -->

*oc get bc notes-api -o yaml çıktısından özet; gizli değerler çıkarıldı.*

- BuildConfig · özet
- kind: BuildConfig
- spec:
-   source:
-     git: https://github.com/…/openshift.git
-     contextDir: applications/notes-app/api
-   strategy:
-     sourceStrategy: python:3.12-ubi9
-   output:
-     to: notes-api:latest
-   triggers:
-     GitHub · Generic · ConfigChange · ImageChange
- spec.source
- Kaynak nerede: Git adresi, dal, alt dizin
- spec.strategy
- Nasıl: Source ve builder, veya Docker
- spec.output.to
- Sonuç nereye: bir ImageStreamTag
- spec.triggers
- Ne zaman: webhook'lar, ConfigChange, ImageChange

**Ana mesaj:** Webhook sırları BuildConfig içindedir: YAML'ı paylaşmayın (sonraki slayt).

::: notes
Süre: 3 dk.
BuildConfig'in dört önemli alanı. Source: kaynak nerede, yani Git adresi, dal ve alt dizin. Strategy: nasıl; Source ve builder image ya da Docker ve Containerfile yolu. Output: sonuç nereye, genellikle bir ImageStreamTag. Triggers: ne zaman kendiliğinden build başlar; ConfigChange BuildConfig ilk oluşturulduğunda, ImageChange builder image güncellenince, GitHub ve Generic webhook'ları Git'e push olunca.
Ekrandaki YAML gerçek çıktıdan kısaltılmış; gizli değerler çıkarılmıştır, bunun nedenini sonraki slaytta anlatacağım. Vurgu: oc new-app webhook gizli değerlerini BuildConfig'in içine yazar.
Soru: Hangi alan BuildConfig'in sonucunun nereye gideceğini belirler?
:::

## 44. BuildConfig YAML'ı sır içerir: paylaşmayın
<!-- type: compare -->

*Build logları ve BuildConfig, projede view yetkisi olan herkese açıktır.*

- Riskli
- oc get bc -o yaml
- Webhook secret değeri açıkta görünür
- Sohbete, issue'ya, Git'e
- Değeri bilen build'inizi tetikleyebilir
- Rapor ve ekran görüntüsü
- Teslim edilen notlarda da yer almaz
- Yalnız --from-github
- Mevcut tetikleyicinin yanına ek ekler; sızan değer geçerli kalır
- Güvenli
- oc describe bc
- Gizli değer yerine <secret> yazar
- Sızdıysa önce --remove
- oc set triggers bc/AD --from-github --remove, sonra yeniden ekleyin
- Kalıcı çözüm
- Değeri Secret'ta tutun; secretReference ile başvurun
- Raporlarda yok
- LAB-07-07 raporunda sır bulunmaz

**Ana mesaj:** Sızan webhook sırrı için kaldırıp yeniden ekleyin; yalnızca yeniden eklemek çözmez.

::: notes
Süre: 2 dk.
Atlanamaz uyarı: oc new-app webhook gizli değerlerini BuildConfig'in içine yazar. Bu değeri bilen biri build'inizi tetikleyebilir. oc get bc dash o yaml çıktısını sohbete, issue'ya ya da bir Git deposuna yapıştırmayın; oc describe bc webhook adresini gizli değer yerine secret ile gösterir.
Değer sızarsa: önce eski tetikleyiciyi kaldırın, oc set triggers bc ad dash dash from-github dash dash remove, ardından yenisini ekleyin. Yalnızca from-github çalıştırmak mevcut tetikleyicinin yanına ek bir tane ekler ve sızan sır geçerli kalır; öğrenciler sık burada yanılıyor. Generic webhook için aynısı from-webhook ile.
Kalıcı çözüm gizli değeri bir Secret'ta tutup BuildConfig'te secretReference ile başvurmaktır; sızınca yalnızca Secret'ı değiştirirsiniz. Build loglarına da parola yazmayın; build-env ile parola vermeyin, build Secret'ları M08'de.
Soru: Öğrenci bc yaml'ını sohbete yapıştırdı. Sıfırdan ilk komutunuz ne olur?
:::

## 45. Build'i başlatmak, izlemek, durdurmak
<!-- type: table -->

*Build adları BUILDCONFIG-NUMARA biçimindedir; build Pod'u AD-N-build adını taşır.*

- Komut
- Ne yapar
- oc get builds
- Build'ler ve STATUS: New, Pending, Running, Complete, Failed, Cancelled
- oc logs -f bc/AD · oc start-build AD --follow
- Son build'in logu · yeni build başlatır ve izler
- oc start-build AD --wait · --commit=SHA
- Bitene kadar bekler (betik) · belirli commit'i build eder
- oc describe build AD-N
- Kaynak commit, süre, çıktı image, event'ler; hatada ikinci yer
- oc cancel-build AD-N
- Çalışan build'i durdurur

**Ana mesaj:** Build başarısızsa önce log, sonra describe; build Pod'ları Sandbox kotasını yer.

::: notes
Süre: 3 dk.
Build komutları. oc get builds listeler ve STATUS sütunu New, Pending, Running, Complete, Failed ya da Cancelled gösterir. oc logs dash f bc ad son build'in logunu canlı izler. oc start-build yeni bir build başlatır; follow logu izler, wait build bitene kadar bekler ve başarısızsa sıfırdan farklı çıkış koduyla döner, betiklerde kullanışlıdır, commit belirli bir commit'i build eder.
Başarısız bir build'de önce log, sonra oc describe build bakılacak yerlerdir. Build Pod'u Completed durumunda kalır; Sandbox'ta build Pod'ları compute-build kotasını kullanır. Eski build nesneleri birikir; BuildConfig'in successfulBuildsHistoryLimit ve failedBuildsHistoryLimit alanları bunu sınırlar, varsayılan beş artı beş. Kota için eski build'leri silebilirsiniz.
Soru: Build Failed oldu. İlk iki komutunuz ne olur?
:::

## 46. Git push sonrası build başlasın: akış ve üç önkoşul
<!-- type: diagram -->

*Bu modülde build'leri oc start-build ile elle başlatırsınız; otomatik CI/CD M28'dedir.*

- Geliştirici
- git push
- GitHub deposu
- Webhook
- API sunucusu
- Payload URL
- BuildConfig
- secret doğrulanır
- Yeni Build
- S2I akışı başlar
- 1 · Erişim
- GitHub, cluster API adresine erişebilmeli. Sandbox: evet; OpenShift Local: dışarıya kapalı, webhook çalışmaz.
- 2 · Kimliksiz çağrı izni
- system:unauthenticated grubuna projede system:webhook rolü gerekir (RoleBinding). Sandbox'ta oluşturulabilmesi doğrulanmalı.
- 3 · İçerik türü
- GitHub formunda Content type: application/json olmalı; varsayılan x-www-form-urlencoded.

**Ana mesaj:** Gizli değer, adresi bilenin build başlatmasına karşı tek korumadır; bu yüzden sır hijyeni.

::: notes
Süre: 3 dk.
Webhook değinme düzeyinde. Gerçek projelerde Git'e her push'ta build'in kendiliğinden başlaması istenir. Akış: geliştirici push yapar, GitHub deposundaki webhook cluster'ın API sunucusuna HTTP isteği gönderir, BuildConfig'teki gizli değer doğrulanır, yeni Build başlar. oc describe bc çıktısındaki Webhook GitHub adresi, GitHub deposunun Settings Webhooks sayfasında Payload URL alanına eklenir.
4.22 belgesine göre üç koşul var. Bir, erişim: GitHub'ın API adresine ulaşabilmesi; Sandbox'ta API sunucusu internetten erişilebilir, OpenShift Local'da dışarıya kapalı olduğundan webhook çalışmaz. İki, kimliksiz çağrı izni: GitHub isteği kimlik bilgisi olmadan gönderir; belge system:unauthenticated grubunun ilgili projede system:webhook rolüne erişimini ister, proje düzeyinde bir RoleBinding. Bu bağlamadan sonra adresteki gizli değer tek korumadır. Sandbox kullanıcısının bunu oluşturabilmesi doğrulanmalı. Üç, içerik türü application json.
Build'ler bu modülde elle başlatılır; pipeline ile otomasyon M28'de, GitOps M29'da.
Soru: Kullanıcı webhook'u ENV-01'de denedi ve çalışmadı. İlk şüpheniz?
:::

## 47. Demo D4: canlı S2I build logu ve tetikleyici zinciri (8 dk)
<!-- type: flow -->

*Build sürerken ImageStream bölümüne geçin; builder image'ı ders öncesi ısıtın.*

- oc new-app ...
- 1 · Build'i başlatın
- oc new-app BUILDER~GIT; ilk Build otomatik başlar.
- oc logs -f bc/notes-api
- 2 · Logu okuyun
- Kaynağı çek, assemble, image'ı registry'ye gönder.
- oc describe is
- 3 · ImageStream'e bakın
- latest bir digest'e işaret eder; geçmiş görünür.
- oc start-build --follow
- 4 · İkinci build
- start-build; etiket taşınır, yeni revizyon açılır.

**Ana mesaj:** Yeni build → etiket değişir → tetikleyici → rollout.

::: notes
Süre: 8 dk.
Eğitmen demosu D4. Ders öncesi bir kez build edip silin ki builder image önbellekte olsun; demo günü projeyi yeniden oluşturabilir ya da hazır build'i gösterebilirsiniz.
Sırayla: oc new-app ile BUILDER tilde GIT çalıştırın ve logu canlı izleyin; S2I aşamalarını logdan okutun: kaynağı çekme, bağımlılık kurma, image'ı registry'ye gönderme. Log akarken bir sonraki bölüme, ImageStream'e geçin ve D4'teki build bu sırada biter. Sonra oc describe is ile ImageStream geçmişini gösterin. Son olarak oc start-build ile ikinci build'i başlatın ve yeni revizyonu izleyin.
Mesaj: yeni build, etiket değişir, tetikleyici, rollout. Webhook sırrı çıkmasın diye bc YAML'ını ekrana yansıtmayın.
Soru: İkinci build bittiğinde Deployment'ta ne değişti ve bunu hangi komutla gösterirsiniz?
:::

## 48. ImageStream bir registry değildir: işaretçi ve geçmiş
<!-- type: diagram -->

*Etiketler digest'lere işaret eder; image'ın kendisi dahili registry'dedir.*

- ImageStream notes-api
- Deployment ve BuildConfig bunu görür
- latest
- sha256:9f8e… (şu an) *
- latest (önceki)
- sha256:4c3b… (6 dk önce)
- v1 (oc tag ile)
- sha256:4c3b…
- Dahili registry
- image'lar burada
- Neden kullanılır: kısa ve kararlı ad · değişiklik bildirimi (tetikleyici) · geçmiş (eski digest'e dönmek kolay).
- Digest değerleri örnektir; * işareti etiketin şu anki hedefidir (oc describe is).

**Ana mesaj:** Deployment ve BuildConfig uzun registry adresi yerine notes-api:latest gibi kısa ada başvurur.

::: notes
Süre: 4 dk.
ImageStream bir registry değildir. Image'ların kendisini saklamaz; image'lara cluster içinde işaret eden bir takma ad ve geçmiş tutar. Her etiket, ImageStreamTag, belirli bir image digest'ine işaret eder ve önceki işaret ettiklerinin listesini saklar. Build çıktıları cluster'ın dahili registry'sinde, image registry nokta openshift-image-registry nokta svc iki nokta 5000 adresinde durur; ImageStream bu image'ları gösterir. Harici bir registry'deki image'ı da izleyebilir.
Neden kullanılır: kısa ve kararlı ad; değişiklik bildirimi, yani bir etiket yeni image'a işaret edince Deployment ve BuildConfig'ler güncellenebilir; geçmiş, yani eski bir image'a dönmek kolaylaşır.
Şemada latest yeni digest'te, önceki digest geçmişte ve oc tag ile verilmiş v1 eski digest'te. Lab sorusu: v1 etiketi neden latest'ten farklı olarak değişmedi? Çünkü oc tag o anki digest'i kopyalar; v1 build çıktısı değildir, yalnızca latest güncellenir. Sorun giderme: build bitmeden oc tag çalıştırırsanız not found alırsınız.
Soru: ImageStream bir registry midir? Neden değildir?
:::

## 49. ImageStream'i incelemek ve etiketlemek
<!-- type: table -->

- Komut
- Ne yapar
- oc get is · oc get istag
- ImageStream ve etiketler; registry adresi ve son güncellenme
- oc describe is AD
- Her etiketin şu anki digest'i; altında önceki digest'ler
- oc tag AD:latest AD:v1
- v1'i şu anki image'a bağlar; sonra latest değişse v1 sabit kalır
- oc tag --source=docker IMG AD:ET
- Harici registry'deki image'ı bir etikete bağlar
- oc import-image AD:ET
- Harici kaynaktan bilgiyi yeniden okur; oc tag -d etiketi siler

**Ana mesaj:** oc tag sürüm disiplininin ImageStream karşılığıdır: çalışan sürüme kalıcı bir ad verin.

::: notes
Süre: 2 dk.
Üç inceleme komutu: oc get is, oc describe is ve oc get istag. Describe her etiketin şu anki digest'ini ve altında girintili olarak önceki digest'leri gösterir; ikinci build'den sonra latest altında iki satır görürsünüz, yıldızlı satır şu anki hedef.
Etiketleme: oc tag kaynak hedef, hedef etiketi kaynağın şu anki image'ına işaret ettirir. notes-api latest'ten notes-api v1'e demek, şu an çalışan sürüme v1 adını ver demektir; sonra latest değişse bile v1 aynı digest'te kalır. Harici bir image için tag ile source docker, bilgiyi yeniden okumak için import-image.
Soru: v1 etiketi ne zaman latest ile aynı digest'te olur, ne zaman farklı?
:::

## 50. Etiket değişince Deployment kendini günceller: ve iki tuzak
<!-- type: diagram -->

*Tetikleyiciyi OpenShift, image.openshift.io/triggers annotation'ı ile ekler.*

- oc new-app bunu ekler
- image.openshift.io/triggers:
-   from: ImageStreamTag notes-api:latest
-   fieldPath: container notes-api .image
- Etiket yeni image'a işaret eder
- Image alanı güncellenir
- Normal rollout başlar
- Tuzak 1: oc set image ya da farklı image'lı bir revizyona oc rollout undo, tetikleyici ImageStreamTag'in gösterdiği image'ı geri yazabilir. Önce: oc set triggers deployment/AD --from-image=AD:latest -c AD --manual (geri açmak için --auto).
- Tuzak 2: oc set triggers deployment/AD --manual komutunu --from-image olmadan çalıştırmak Deployment'ı duraklatır (spec.paused true); değişiklikler uygulanmaz. Çıkış: oc rollout resume deployment/AD.

**Ana mesaj:** Image'ı elle değiştirmeden önce yalnız image tetikleyicisini duraklatın: --from-image ile --manual.

::: notes
Süre: 4 dk.
Kubernetes Deployment'ının kendisinde tetikleyici alanı yoktur. OpenShift bunu image dot openshift dot io slash triggers annotation'ı ile ekler. Anlamı: notes-api latest etiketi yeni bir image'a işaret ettiğinde bu Deployment'taki notes-api adlı container'ın image alanını o image ile güncelle. Image alanı değişince Pod şablonu değişir ve normal bir rollout başlar. oc new-app bu annotation'ı kendiliğinden ekler; elle eklemek için oc set triggers deployment ad from-image.
Atlanamaz iki tuzak. Bir: tetikleyicisi olan bir Deployment'ta oc set image ile image'ı elle değiştirirseniz, tetikleyici bunu ImageStreamTag'in gösterdiği image ile geri yazabilir; aynı şey rollout undo ile farklı image'lı bir revizyona döndüğünüzde de olur. LAB-07-05 Challenge 1 bunu inceler. İki: manual bayrağını from-image olmadan çalıştırırsanız oc bütün tetikleyicileri el kipine alır ve Deployment'ın spec paused alanını true yapar; hiçbir değişiklik rollout başlatmaz, çıkış yolu rollout resume.
Build'in bittiği sırada bu iki tuzağı anlatmak zamanı iyi kullanır.
Soru: Undo yaptınız ama image eski sürüme dönmedi. İlk şüpheniz?
:::

## 51. LAB-07-04 — Git Kaynağından Build: S2I, BuildConfig, ImageStream
<!-- type: lab -->

- LAB-07-04
- Git Kaynağından Build: S2I, BuildConfig, ImageStream
- Süre
- 45 dk
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- oc new-app BUILDER~GIT ile build ve dağıtım
- Build logunu izleyin; S2I aşamalarını okuyun
- BuildConfig'i sır açığa çıkarmadan inceleyin
- Route ile açın; /api/version v1
- ImageStream: oc tag ile v1 etiketi
- oc start-build; otomatik rollout
- Başarı ölçütü: notes-api-1 ve -2 Complete; notes-api:latest ve :v1 farklı digest; en az 3 revizyon; /api/version v1.

**Ana mesaj:** notes-api-1 ve -2 Complete; notes-api:latest ve :v1 farklı digest; en az 3 revizyon; /api/version v1.

::: notes
Süre: 45 dk lab.
Lab dosyası: labs/LAB-07-04-build-from-git-s2i.md. Atlanamaz. Önce preflight ile builder etiketini kontrol edin: oc get istag python 3.12-ubi9 openshift projesinde. Yoksa yedek builder komutunu verin.
Build beklemesinde ders notunun ImageStream bölümünü birlikte okuyun. Bekleme noktaları: ilk build 3 ile 8 dakika, ikinci build 2 ile 6 dakika; süreler ölçülmedi, field-notes'a yazın. Sandbox'ta build kotası dolarsa describe build ve describe quota.
Sık hatalar: bc yaml'ını yapıştırmak, build bitmeden Route'u denemek, kota. Adım 7 ikinci build'i zaman daralırsa D4'te gösterilmiş olur. Challenge: Docker stratejisi YAML'ı, fork'tan build, webhook adresini ekrana basmadan bulma, belirli commit build.
Soru: Revizyon 1 neden Pod üretmedi?
:::

## 52. Revizyonlar: her şablon değişikliği yeni bir ReplicaSet
<!-- type: timeline -->

*Numaralar örnektir; --revision=N ile image'ı okuyun. Ölçekleme revizyon üretmez.*

- revizyon 1
- Yer tutucu
- 0 kopya, ilk yer tutucu
- new-app: image " ", Pod yok
- revizyon 2
- İlk image
- ilk build
- Tetikleyici image yazar; Pod'lar açılır
- revizyon 3
- Yeni sürüm
- rollout bitti
- İkinci build ya da set env v2
- revizyon 4
- Bozuk sürüm
- eski Pod'lar sürer
- Bozuk image; yeni Pod'lar hazır olmaz
- revizyon 5
- undo
- rev 3 listeden kalkar
- Rev 3 şablonu yeni numarayla döner

**Ana mesaj:** Eski ReplicaSet'ler 0 kopyada saklanır (varsayılan son 10): geri dönüş bu sayede mümkündür.

::: notes
Süre: 4 dk.
Deployment'ın Pod şablonunda her değişiklik, yani image, ortam değişkeni, etiket, probe, yeni bir revizyon ve yeni bir ReplicaSet oluşturur. Kopya sayısını değiştirmek revizyon oluşturmaz. Eski ReplicaSet'ler 0 kopyaya indirilip saklanır, varsayılan son 10 tane; geri dönüş bu sayede mümkündür.
Çizelge LAB-07-05 senaryosunu izliyor, numaralar örnektir. Revizyon bir: oc new-app'in yer tutucusu, hiç Pod üretmedi. Revizyon iki ilk gerçek image. Revizyon üç yeni sürüm. Revizyon dört bozuk sürüm: yeni Pod'lar hazır olmadığı için rollout takılır ama eski Pod'lar kapanmaz. Revizyon beş undo: geri dönüş de yeni bir revizyon numarası alır, dönülen eski revizyon en yüksek numaraya taşınır ve eski numarası listeden kalkar.
Lab sorusu: revizyon 1 neden hiç Pod üretmedi? Çünkü new-app image alanına tek boşluk yazar; Deployment denetleyicisi bu şablonla revizyon 1'i açar ama boşluklu image ile Pod oluşturulamaz.
Tüyo: change-cause annotation'ını yazarsanız oc rollout history okunabilir olur.
Soru: Undo sonrası revizyon numarası neden yükseldi?
:::

## 53. Rollout komut ailesi
<!-- type: table -->

*Her değişiklikten sonra "bitti" demeden önce oc rollout status ile doğrulayın.*

- Komut
- Ne yapar
- oc rollout status deployment/AD
- Bitene kadar ilerlemeyi yazar; başarıda 0, zaman aşımında hata (--timeout=60s)
- oc rollout history deployment/AD [--revision=N]
- Revizyon listesi · N. revizyonun Pod şablonu
- oc rollout undo deployment/AD [--to-revision=N]
- Önceki ya da belirli revizyonun şablonuna döner
- oc rollout restart · pause · resume
- Kademeli yeniden başlatma · duraklat · tek rollout ile uygula
- oc set image · oc set env
- Image ya da ortam değişkeni değiştirir; her ikisi yeni revizyon

**Ana mesaj:** oc get rs -l deployment=AD revizyonların ReplicaSet'lerini ve kopya sayılarını gösterir.

::: notes
Süre: 3 dk.
Rollout komut ailesi. status ilerlemeyi yazar; başarılıysa sıfır döner, zaman aşımında hata koduyla. History revizyon listesini verir, revision bayrağı o revizyonun Pod şablonunu ayrıntılı gösterir. Undo bir önceki revizyonun Pod şablonuna döner, to-revision ile belirli bir revizyona. Restart şablona zaman damgası annotation'ı ekleyerek bütün Pod'ları kademeli yeniden başlatır ve yeni revizyon oluşturur. Pause değişiklikleri biriktirir; resume hepsini tek rollout ile uygular. set image ve set env yeni revizyon oluşturur.
Üretimde bir değişiklikten sonra bitti demeden önce rollout status ile rollout'un gerçekten bittiğini doğrulayın.
İpucu: new-app Deployment'ının seçicisinde deployment etiketi var; başka yolla oluşturduysanız app etiketini kullanın. LAB-07-05 Adım 4'te rollout status'un zaman aşımına düşmesi beklenen bir hatadır, önceden söyleyin.
Soru: pause ve resume ne zaman işinize yarar?
:::

## 54. undo etiketi değil, Pod şablonunun tamamını geri alır
<!-- type: compare -->

*Önce --revision=N ile aradığınız revizyonun image'ını okuyun; numarayı tahmin etmeyin.*

- Geri alınan
- Image alanı
- Önceki revizyondaki image'a döner
- Ortam değişkenleri
- Şablondaki env değerleri birlikte döner
- Probe'lar
- Şablonun parçası olduğu için geri gelir
- Yeni revizyon numarası
- Dönülen revizyon en yükseğe taşınır
- Dikkat
- :latest taşındıysa
- Önceki revizyon sizi önceki image'a götürmeyebilir
- Tetikleyici geri yazar
- Farklı image'lı revizyonda ImageStreamTag image'ı yazılabilir
- Digest ya da sürüm tag'i
- Üretimde @sha256 veya değişmeyen tag kullanın
- Önce okuyun
- oc rollout history --revision=N ile image'a bakın

**Ana mesaj:** Ölçekleme revizyon değildir; undo Pod şablonunun tamamıdır ve yeni bir revizyon numarası alır.

::: notes
Süre: 3 dk.
oc rollout undo neyi geri alır? Bir image etiketini değil, Pod şablonunun tamamını önceki revizyondaki haline döndürür: image alanı, ortam değişkenleri, probe'lar birlikte. Geri dönüş de yeni bir revizyon numarası alır; eski numara listeden kalkar ve en yüksek numaraya taşınır.
Dikkat edilecek iki şey. Image bir etiketle, latest gibi, yazılmışsa ve o etiket bu arada başka bir image'a taşındıysa, önceki revizyona dönmek sizi önceki image'a götürmeyebilir; bu yüzden üretimde image'lar digest ya da değişmeyen sürüm tag'iyle yazılır. İkincisi tetikleyici: farklı image'lı bir revizyona döndüğünüzde ImageStreamTag'in gösterdiği image geri yazılabilir; LAB-07-05 Challenge 1 bunu gösterir.
Sık yanlış anlama: undo sonrası image neden değişmedi ya da neden geri değişti? Cevap bu slaytta.
Soru: undo'dan önce hangi komutla aradığınız revizyonun image'ını okursunuz?
:::

## 55. Ölçekleme revizyon üretmez
<!-- type: stats -->

*Console'da Topology okları ya da YAML ile ölçeklemek de aynı alanı değiştirir.*

- 2 → 3
- Kopya sayısı
- oc scale yalnızca spec.replicas alanını değiştirir.
- Yeni revizyon
- Pod şablonu değişmez; ReplicaSet aynı kalır.
- +1
- EndpointSlice
- Pod hazır olunca Service'e eklenir; router ona da istek gönderir.
- ≤ 3
- Sandbox sınırı
- Kota tüketir: 3 kopyadan fazlasına çıkmayın, sonra geri indirin.
- oc scale deployment/notes-api --replicas=3
- oc get endpointslices -l kubernetes.io/service-name=notes-api

**Ana mesaj:** Yük arttıkça kopya sayısını kendiliğinden değiştiren HorizontalPodAutoscaler M08'dedir.

::: notes
Süre: 2 dk.
Ölçekleme: oc scale yalnızca spec dot replicas alanını değiştirir; revizyon oluşturmaz. Yeni Pod'lar hazır olunca Service'in EndpointSlice'ına eklenir ve router da onlara istek göndermeye başlar. Console'daki Topology okları ya da YAML ile kopya sayısını değiştirmek de aynı alanı değiştirir; M06 demosundan hatırlarsınız.
Sandbox notu: kopya sayısını artırmak kotanızı tüketir; labda üç kopyadan fazlasına çıkmayın ve işiniz bitince geri indirin. Otomatik ölçekleme, yani HPA, M08'in konusu.
Quiz'de sık çıkan soru: ölçekleme revizyon oluşturur mu? Hayır; sorulursa buraya dönün.
Soru: Kopya sayısını 2'den 3'e çıkardınız. rollout history'de ne değişir?
:::

## 56. Demo D5: yayın, bozuk sürüm ve geri dönüş (8 dk)
<!-- type: flow -->

*Bozuk sürüm hazır olmadığı sürece eski Pod'lar kapanmaz: kullanıcı farkı görmez.*

- while true; curl ...
- 1 · Döngüyü başlatın
- Ayrı terminalde sürekli curl; ekranı ikiye bölün.
- oc set image
- 2 · Yeni sürüm
- agnhost 2.67.0 → 2.68.0; kesinti yok.
- oc get pods
- 3 · Hatalı tag
- ImagePullBackOff; eski Pod'lar kapanmaz.
- oc rollout undo
- 4 · Geri dönün
- Şablon önceki sürüme döner; yine kesinti yok.

**Ana mesaj:** Rollout'un güvencesi hazır olma kontrolüdür: kesintisizliğin ön koşulu readiness probe.

::: notes
Süre: 8 dk.
Eğitmen demosu D5. Ekranı ikiye bölün: solda sürekli curl döngüsü, sağda rollout komutları. Önceden agnhost 2.67.0 ve 2.68.0 image'larını cluster'a çekin; image çekme beklemesi dersten çıkar.
Sırayla: oc set image ile 2.67.0'dan 2.68.0'a geçin; döngüde yalnızca 200 görünür. Sonra var olmayan bir tag verin: yeni Pod ImagePullBackOff'a düşer, rollout takılır ama eski Pod'lar hazır olmadığı sürece kapanmaz; kullanıcı hata görmez. Son olarak oc rollout undo ile geri dönün; döngü yine kesintisiz.
Mesaj: bozuk sürüm hazır olmadığı sürece eskiler kapanmaz. Çıktılar örnektir.
Soru: Bozuk sürüm için rollout status neden bitmedi ama kullanıcılar etkilenmedi?
:::

## 57. LAB-07-05 — Rollout, Rollback ve Ölçekleme
<!-- type: lab -->

- LAB-07-05
- Rollout, Rollback ve Ölçekleme
- Süre
- 35 dk
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- İki kopya ve readiness probe ekleyin
- İkinci terminalde curl döngüsünü başlatın
- v2 yayımlayın (oc set env)
- Bozuk sürüm: CrashLoopBackOff, logs --previous
- oc rollout undo ile geri dönün
- Ölçekleyin; revizyon oluşmadığını gösterin
- Başarı ölçütü: Yayın, bozuk sürüm ve geri dönüş boyunca yalnızca 200; geçmiş v2, bozuk sürüm ve geri dönüş satırları var.

**Ana mesaj:** Yayın, bozuk sürüm ve geri dönüş boyunca yalnızca 200; geçmiş v2, bozuk sürüm ve geri dönüş satırları var.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-07-05-rollout-rollback-scale.md. Atlanamaz. LAB-07-04'teki notes-api image'ını kullanır. Adım 4'teki rollout status zaman aşımı hatasının beklendiğini önceden söyleyin; öğrenciler bunu hata sanabilir.
Beklemede maxSurge ve maxUnavailable hesabını iki kopya için anlatın. Lab sorusu: kopya sayısı bir olsaydı kullanıcılar etkilenir miydi? Hayır: maxUnavailable sıfır, maxSurge bir; eski Pod yeni Pod hazır olana kadar kalır.
Sık hata: değişkenleri ikinci terminalde tanımlamamak ve boş adrese curl atmak. Challenge: farklı image'lı revizyona dönmek ve tetikleyici etkileşimi, hesap, hazır olmayan sürüm, rollout restart.
Soru: Undo sonrası v2 neden eski numarasında kalmadı?
:::

## 58. RollingUpdate: maxSurge ve maxUnavailable hesabı
<!-- type: diagram -->

*replicas: 4, varsayılan ayarlar: %25 yukarı yuvarlanır (surge 1), %25 aşağı yuvarlanır (unavailable 1).*

- Başlangıç
- 4 hazır
- 1 · surge
- en çok 5 Pod
- 2 · eski kapanır
- en az 3 hazır
- Bitiş
- 4 yeni hazır
- eski hazır
- yeni hazırlanıyor
- kapanan
- yeni hazır
- maxSurge
- İstenenin üstünde en fazla kaç Pod; varsayılan 25%
- maxUnavailable
- İstenenin altına en fazla kaç Pod; varsayılan 25%
- N-1 uyumluluğu
- Geçişte iki sürüm birlikte çalışır

**Ana mesaj:** replicas: 2 olsaydı surge 1, unavailable 0: önce yeni Pod, sonra eski kapanır; kapasite kaybı olmaz.

::: notes
Süre: 4 dk.
RollingUpdate varsayılan stratejidir: Pod'lar yeni sürümle kademeli değiştirilir; yeni Pod'lar açılır, hazır oldukça eskileri kapatılır. Bir süre iki sürüm birlikte çalışır; bu yüzden uygulamanın eski ve yeni sürümünün aynı anda çalışmaya uygun olması, yani N eksi bir uyumluluk, gerekir.
Hızı iki ayar belirler, ikisi de varsayılan yüzde 25. Hesap örneği tahtada: replicas dört. maxSurge yüzde 25 çarpı 4 eşittir 1, yukarı yuvarlanır, yani en çok beş Pod. maxUnavailable yüzde 25 çarpı 4 eşittir 1, aşağı yuvarlanır, yani en az üç Pod hazır kalır. Şemada dört anı görün. Replicas iki olsaydı maxSurge 0,5 yukarı 1, maxUnavailable 0,5 aşağı 0: önce bir yeni Pod açılır, hazır olunca bir eski kapanır; hiç kapasite kaybı olmaz.
Tahtada replicas 4 ve 2 için hesabı öğrencilerle yapın. Bunu LAB-07-05 challenge'ı da sorar: replicas 10 ve varsayılan ayarlarda surge 2,5 yukarı yuvarlanıp 3, unavailable 2,5 aşağı yuvarlanıp 2 olur; yani en çok 13 Pod, en az 8 hazır. Sıfır surge ile sıfır unavailable birlikte geçersizdir, çünkü geçiş ilerleyemez.
Soru: replicas 10 için aynı anda en çok kaç Pod olur, en az kaçı hazır kalır?
:::

## 59. Kesintisiz geçişin ön koşulu: hazır olma kontrolü
<!-- type: compare -->

*oc set probe deployment/notes-api --readiness --get-url=http://:8080/readyz*

- Probe yok
- Container başlar başlamaz hazır
- Kubernetes Pod'u hemen hazır sayar
- Uygulama henüz hazır değil
- Yeni Pod'a giden istekler hata verir
- Eski Pod erken kapanır
- Kullanıcı hata ya da kesinti görür
- Probe var: /readyz
- Gerçekten hazır olunca
- Pod yalnızca o zaman Service'e eklenir
- Eski Pod sonra kapanır
- Kapasite kaybı olmadan geçiş
- Kullanıcı farkı görmez
- Rollout sağlıklı Pod'lara kadar sürer

**Ana mesaj:** Probe türleri ve ayarları M08'de; burada yalnızca kesintisizliğin ön koşulu olarak.

::: notes
Süre: 2 dk.
Hazır kararını readiness probe verir. Probe yoksa Kubernetes container başlar başlamaz Pod'u hazır sayar; uygulama henüz istek kabul etmiyorsa kullanıcılar hata görür. Probe varsa, örneğin notes-api'nin readyz adresi, Pod ancak gerçekten hazır olduğunda Service'e eklenir ve eski Pod ancak o zaman kapatılır. Kesintisiz geçişin ön koşulu budur.
oc set probe OpenShift'e özgü bir kısayoldur: Pod şablonuna HTTP readiness probe ekler ve yeni bir revizyon oluşturur. Get-url ile Pod'un kendi IP'sinde 8080 portuna readyz isteği gönderilir. Ayrıntılar M08'de.
Uygulamamızda ısınma süresi ve hata kipleri var: STARTUP_DELAY_SECONDS ve FAULT_MODE, readiness ve crash kipleri; lablarda bunlarla kesintiyi görünür kılacağız.
Soru: Probe yokken rolling update neden yine de kesinti üretebilir?
:::

## 60. Recreate: önce hepsi kapanır, sonra yenisi açılır
<!-- type: diagram -->

*Arada uygulama hiç çalışmaz; kısa bir kesinti kesindir.*

- v1
- v1 Pod'ları çalışır
- KESİNTİ · 503
- v2 Pod'ları çalışır
- zaman →
- Şema uyuşmazlığı
- İki sürüm aynı anda çalışamıyor: veritabanı şemasını değiştiren sürüm
- ReadWriteOnce volume
- Eski Pod bırakmadan yeni Pod volume'u bağlayamaz (M08)
- Stratejiyi değiştirmek
- oc patch deployment/notes-blue --type=merge
- -p '{"spec":{"strategy":{"type":"Recreate",
- "rollingUpdate":null}}}'
- rollingUpdate: null unutulursa API Recreate için rollingUpdate verilemez diye reddeder.

**Ana mesaj:** Gerçekten gerekmiyorsa RollingUpdate seçin; Recreate yalnızca iki sürüm bir arada çalışamıyorsa.

::: notes
Süre: 2 dk.
Recreate: önce bütün eski Pod'lar kapatılır, sonra yeni Pod'lar açılır. Arada uygulama hiç çalışmaz; kısa bir kesinti kesindir. Şemada yeşil v1, kırmızı kesinti, mavi v2.
Ne zaman gerekir? İki durumda. Uygulamanın iki sürümü aynı anda çalışamıyorsa, örneğin veritabanı şemasını değiştiren bir sürüm. Ya da Pod'lar tek yazarlı ReadWriteOnce bir volume'u paylaşıyorsa: eski Pod bırakmadan yeni Pod volume'u bağlayamaz; bu M08'in konusu.
Stratejiyi oc patch dash dash type merge ile değiştirirsiniz; Recreate yaparken rollingUpdate alanının da null ile silinmesi gerekir, aksi halde API isteği reddeder. Öğrenciler sık bunu unutuyor; LAB-07-06 Adım 4 komutu aynen kullanılır. Geri almak için type RollingUpdate yeterli.
Lab sorusu: Recreate kesintisini kısaltmak için ne yapabilirsiniz? Açılış süresini kısaltmak, image'ı node'lara önceden çekmek, hazır olma kontrolünü sıkılaştırmak, ya da gerçekten gerekmiyorsa RollingUpdate seçmek.
Soru: Recreate'i hangi iki durumda seçmek zorundasınız?
:::

## 61. Dört strateji: Recreate, Rolling, mavi-yeşil, kanarya
<!-- type: diagram -->

- Recreate
- Deployment
- v1 ■■■
- boş
- v2 ■■■
- Kesinti
- Var
- Kaynak
- 1×
- Geri dönüş
- Yeni rollout
- RollingUpdate
- Deployment · varsayılan
- ■■■
- ■■▲
- ▲▲▲
- Yok (probe ile)
- 1× + surge
- oc rollout undo
- Mavi-yeşil
- Route hedefi çevrilir
- mavi 100
- →
- yeşil 100
- Yok
- 2× bir süre
- Tek hamle
- Kanarya
- Route ağırlıkları
- → 100
- Küçük pay + v1
- Ağırlık 0

**Ana mesaj:** Deployment stratejileri tek Deployment'ı, Route stratejileri iki Deployment ve iki Service'i yönetir.

::: notes
Süre: 3 dk.
Dört strateji yan yana. Recreate: tek Deployment, kesinti var, kaynak bir kat, geri dönüş yeni bir rollout. RollingUpdate: varsayılan, tek Deployment, probe varsa kesintisiz, kaynak bir kat artı surge, geri dönüş oc rollout undo.
Mavi-yeşil ve kanarya Deployment seviyesinde değil Route seviyesindedir. İki sürümü iki ayrı Deployment ve iki ayrı Service olarak yan yana çalıştırırsınız. Mavi-yeşil: yeni sürüm, yeşil, hazır olup denendikten sonra Route'un hedefi tek hamlede maviden yeşile çevrilir; sorun çıkarsa tek hamlede geri çevrilir; bir süre iki kat kaynak kullanılır. Kanarya: trafiğin küçük bir payı yüzde 10 yeni sürüme verilir, hata oranı ve loglar izlenir, sorun yoksa pay kademeli artırılır. A/B testi teknik olarak aynı mekanizma; amaç kullanıcı davranışını karşılaştırmaktır.
Geri dönüş sütunu önemli: kanaryada tek komutla ağırlığı sıfıra çekersiniz, tarayıcı çerezini beklemezsiniz.
Soru: Hangi stratejide kaynak ihtiyacı iki katına çıkar ve neden?
:::

## 62. Route ağırlıkları: kanarya ve mavi-yeşil aynı mekanizma
<!-- type: diagram -->

*İlk yazılan Service birincil hedeftir; diğerleri alternateBackends olur. Ağırlıklar görecelidir.*

- Kullanıcılar
- Route notes
- Service notes-blue
- Service notes-green
- notes-blue · v1
- Deployment
- notes-green · v2
- ağırlık 90
- ağırlık 10
- oc set route-backends notes notes-blue=90 notes-green=10
- oc set route-backends notes --adjust notes-green=+40%
- Ağırlık 0–256; en çok 1 birincil + 3 ek Service; --equal hepsini 100 yapar, --zero hepsini 0 (bütün istekler 503).

**Ana mesaj:** route-backends ölçeklemez: yüzde 90'ı alacak sürümün yeterli kopyası olmalı.

::: notes
Süre: 2 dk.
Route'un hedefini ya da ağırlıklarını değiştirmek bütün Route tabanlı stratejilerin ortak mekanizması. Şemada Route iki Service'e ağırlık 90 ve 10 ile bölünüyor. oc set route-backends Route Servis eşittir ağırlık komutunda ilk yazılan Service birincil hedef, diğerleri alternateBackends olur. Ağırlıklar görecelidir: 90 ve 10 trafiğin yüzde 90'ı ve yüzde 10'u demektir. Ağırlık sıfır, o Service'e hiç istek gitmez demektir. En fazla dört Service: bir birincil artı üç ek.
Bayraksız komut mevcut ağırlıkları tablo olarak gösterir; adjust tek bir Service'in ağırlığını görece değiştirir; equal hepsini 100 yapar; zero hepsini sıfır yapar ki bütün istekler 503 olur. Dikkat: komut bayraksız kullanımda hedef listesini yeniden yazar; bir Service Route'tan kayboluyorsa ağırlık sıfır ile tutmak gerekir; LAB-07-07 Görev 5 ipucu.
Uyarı: route-backends Deployment'ları ölçeklemez; yüzde 90'ı alacak sürümün yeterli kopyası olduğundan emin olun.
Soru: Ağırlıkları 1 ve 1 yapsanız dağılım nasıl olur, 90/10 ile 9/1 farklı mıdır?
:::

## 63. Router isteği hangi arka uca gönderir? Varsayılan algoritmalar
<!-- type: table -->

*4.22 router şablonu: birden çok etkin hedefte roundrobin; belge yalnızca random der.*

- Route'un durumu
- Varsayılan algoritma
- Not
- Tek hedefli, ya da yalnızca biri etkin
- random (passthrough'ta source)
- Cluster yöneticisi router genelinde başka varsayılan koymuş olabilir
- Birden çok etkin hedef (ağırlık > 0 ve hazır uç nokta, en az iki Service)
- roundrobin
- Ağırlıklı dağılım; balance=roundrobin annotation'ı bunu değiştirmez
- annotation: balance=source
- Aynı istemci IP'si hep aynı arka uç
- Tek makineden curl döngüsü hep aynı sürümü görür
- Çerez (oturum yapışkanlığı)
- Tarayıcı aynı Pod'da kalır
- curl çerez saklamaz; disable_cookies=true ile kapatılır

**Ana mesaj:** Dağılım sayımı için curl döngüsü kullanın; tarayıcı çerezi yüzünden hep aynı sürümü görebilir.

::: notes
Süre: 2 dk.
Router'ın bir isteği hangi arka uca göndereceğini seçme yöntemine yük dengeleme algoritması denir ve Route'a haproxy dot router dot openshift dot io slash balance annotation'ı ile açıkça verilebilir. Annotation yoksa tek hedefli Route ya da yalnızca biri etkin olan ağırlıklı Route'ta random, passthrough'ta source; ağırlığı sıfırdan büyük ve hazır uç noktası olan en az iki Service varsa roundrobin.
Belgeler non-passthrough Route'lar için varsayılanı yalnızca random olarak verir; 4.22 router'ının yapılandırma şablonu ise birden çok etkin hedef varsa roundrobin yazar. Yani oc set route-backends ile iki sürüme trafik böldüğünüzde router zaten ağırlıklı roundrobin kullanır.
Çerez: router tarayıcıyı aynı Pod'a götürmek için çerez bırakır; curl çerez saklamadığı için her istekte yeniden seçim yapılır ve ağırlıklara yakın dağılım görürsünüz; tarayıcı çerez yüzünden hep aynı sürümde kalabilir. balance source ile tek makineden curl döngüsü hep aynı sürümü görür.
Soru: Tarayıcıda yüzde 50 ağırlık verdiniz ama hep aynı sürümü görüyorsunuz. Neden?
:::

## 64. Demo D6: ağırlıklar ve dağılım sayımı (5 dk)
<!-- type: flow -->

*Aynı Route, iki Service; dağılımı ölçmekle gözle görmek farklıdır.*

- oc set route-backends
- 1 · 50/50 verin
- Route ağırlıklarını eşitleyin; tabloya bakın.
- curl ... | sort | uniq -c
- 2 · 20 istek sayın
- curl döngüsü ile sürüm dağılımı; yaklaşık 10/10.
- disable_cookies
- 3 · Tarayıcıyla deneyin
- Çerez yüzünden hep aynı sürümü görebilirsiniz.

**Ana mesaj:** Ağırlıklar görecelidir; tarayıcı çerezle aynı Pod'da kalır.

::: notes
Süre: 5 dk.
Eğitmen demosu D6. Hazır iki Deployment ve iki Service ile bir Route'u 50 ve 50 ağırlığa getirin; oc set route-backends çıktısındaki yüzde sütununu gösterin. Sonra yirmi istekte sürüm dağılımını sayın; yaklaşık on ve on beklenir, tam eşit değil.
Ardından tarayıcıda deneyin; çerez yüzünden hep aynı sürümü görebilirsiniz. İsterseniz disable cookies annotation'ını gösterin. Mesaj: ağırlıklar görecelidir; tarayıcı çerezle aynı Pod'da kalır.
Çıktılar örnektir. Süre kısa: üç adımı akıcı geçin.
Soru: Dağılımı sayarken neden tarayıcı yerine curl döngüsü kullandık?
:::

## 65. LAB-07-06 — Dağıtım Stratejileri: Rolling, Recreate, Mavi-Yeşil
<!-- type: lab -->

- LAB-07-06
- Dağıtım Stratejileri: Rolling, Recreate, Mavi-Yeşil
- Süre
- 30 dk
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- notes-blue'yu açın; Route maviye bağlı
- Rolling: yeniden başlatma, yalnız 200
- Recreate: 503 aralığını ölçün
- Mavi-yeşil: tek hamlede geçiş ve geri dönüş
- Ağırlıkla bölün: 90/10 sayımı
- Başarı ölçütü: Rolling'de yalnız 200; Recreate'te ölçülmüş 503 aralığı; strateji RollingUpdate'e geri döndü; 90/10 dağılım sayıldı.

**Ana mesaj:** Rolling'de yalnız 200; Recreate'te ölçülmüş 503 aralığı; strateji RollingUpdate'e geri döndü; 90/10 dağılım sayıldı.

::: notes
Süre: 30 dk lab.
Lab dosyası: labs/LAB-07-06-deployment-strategies.md. Recreate adımında öğrencilere 503 aralığını saydırın: kaç saniye kesinti oldu, kendi defterlerine yazsınlar. Zaman daralırsa Adım 4 eğitmen ekranında gösterilir.
Sık hata: Recreate patch'inde rollingUpdate null'ı unutmak. Challenge: balance annotation'larıyla üç durumda 50'lik sayım, Recreate'in gerçek nedeni, hızlı rolling, ağırlık sıfır.
Lab sorusu: mavi-yeşilde veritabanı şeması değişiyorsa ne olur? Geri dönüş zorlaşır; şema değişiklikleri geriye uyumlu, yani genişlet sonra daralt, yapılmalı.
Soru: Hangi stratejide en uzun kesintiyi ölçtünüz?
:::

## 66. Her halkanın bir komutu ve bir belirtisi var
<!-- type: stack -->

- Route
- oc get route · 503, TLS hatası, yanlış uygulama
- Service ve EndpointSlice
- oc get endpointslices · boş liste, yanlış port
- Deployment ve rollout
- oc rollout status · takılan rollout, CrashLoopBackOff
- ImageStream ve tetikleyici
- oc describe is · beklenmeyen image
- Build
- oc logs bc/AD · Failed, Pending
- Nasıl bakılır?
- Genel teşhis sırası
- oc get (durum) → oc describe (event) → oc logs → oc get events --sort-by=.lastTimestamp
- Route sorunlarında
- İsteğin yolunu içten dışa izleyin: Pod, Service, EndpointSlice, Route, DNS

**Ana mesaj:** Build yolunu ve istek yolunu çizdiniz: sorun, halkayı bulmaktır.

::: notes
Süre: 2 dk.
Mimari özetini tek yığın olarak toparlayalım. Yukarıdan aşağı: Route, Service ve EndpointSlice, Deployment ve rollout, ImageStream ve tetikleyici, build. Her halkanın bir komutu ve bir sorun belirtisi var. Böylece sorun çıktığında halkayı daraltabilirsiniz.
Genel teşhis sırası: oc get durum, oc describe event'ler, oc logs uygulama ya da build logu, oc get events sort by last timestamp. Route sorunlarında isteğin yolunu içten dışa izleyin.
Alt çizgideki iki cümle iki ana yolu özetler: build yolu ve istek yolu. İkisini de zaten çizdik; öğrencilerden defterlerinden kontrol etmelerini isteyin.
Soru: 'Uygulamam açılmıyor' diyen birine ilk hangi üç soruyu sorarsınız?
:::

## 67. Yedi sık belirti ve ilk bakılacak yer
<!-- type: table -->

- Belirti
- İlk bakılacak yer
- Çözüm
- Route 503, Pod Running
- EndpointSlice; Service seçici ve targetPort
- Portu ve etiketi düzeltin; readiness
- Build Failed, fatal: unable to access
- oc logs bc/AD; Git adresi
- Adresi düzeltin; depo herkese açık mı?
- Pod ImagePullBackOff
- oc describe pod: Events
- Tam ad ve tag; depoyu public yapın
- CrashLoopBackOff, Permission denied
- oc logs --previous
- OpenShift'e hazır image; SCC gevşetmeyin
- rollout status bitmiyor
- oc get pods; describe pod
- Nedeni düzeltin ya da oc rollout undo
- undo sonrası beklenmeyen image
- oc set triggers deployment/AD
- Tetikleyiciyi duraklatıp geri dönün
- NetworkPolicy sonrası Route 503
- oc get networkpolicy -o yaml
- host-network seçicisini ekleyin (eski sürüm)

**Ana mesaj:** Build Pending uzun sürüyorsa: oc describe build ve oc describe quota; eski build Pod'larını silin.

::: notes
Süre: 3 dk.
Yedi sık belirti. Route 503 ama Pod Running: EndpointSlice'a bakın, Service seçicisi ve targetPort, readiness. Build Failed, fatal unable to access: Git adresi ya da depo özel. Pod ImagePullBackOff: image adı ya da tag, depo özel, Docker Hub hız sınırı. CrashLoopBackOff ve Permission denied: image root varsayıyor; SCC gevşetmeyin. rollout status bitmiyor: yeni Pod'lar hazır olmuyor; nedeni düzeltin ya da undo. Undo sonrası beklenmeyen image: tetikleyici ImageStreamTag'in image'ını geri yazdı. NetworkPolicy ekledikten sonra Route 503: router HostNetwork'te, host-network seçicisini ekleyin.
Sınıfa sorulacak: Route 503, Pod Running; ilk üç kontrol? Beklenen: READY sütunu ve readiness, EndpointSlice boş mu, Service seçicisi ve targetPort. Build kotası için Pending: describe build ve describe quota.
ENV-01: curl Could not resolve host ise CURL_OPTS, curl 60 sertifika hatası ise lab ortamında dash k.
Soru: Bu yedi belirtiden hangisinde önce log, hangisinde önce describe, hangisinde önce get bakarsınız?
:::

## 68. Cuma akşamı yayımlanan sürüm hatalı: kesintisiz geri dönün
<!-- type: diagram -->

*Üç kopyalı sipariş API'si; 19:10'da "bazı kullanıcılar hata alıyor". Nöbetçi sizsiniz.*

- Durumu görün
- oc rollout status deployment/orders --timeout=10s
- Kanamayı durdurun
- oc rollout undo deployment/orders (önce tetikleyiciyi duraklatın)
- Kanıtlayın
- curl döngüsü eski sürümü göstersin; EndpointSlice sayısı = kopya
- Nedeni bulun
- oc rollout history --revision=N · logs --previous · describe build
- Kanaryaya geçin
- oc set route-backends orders orders-stable=100 orders-canary=0

**Ana mesaj:** Bir dahaki sefere kanarya: %10, %50, %100; geri dönüş tek komut.

::: notes
Süre: 3 dk.
Cuma akşamı senaryosu. Bir e-ticaret şirketinin sipariş API'si OpenShift'te üç kopyayla çalışıyor. 19:00'da bir geliştirici yeni sürümü build edip yayımladı; 19:10'da müşteri hizmetleri bazı kullanıcıların sipariş verirken hata aldığını söylüyor. Nöbetçi sizsiniz.
Adımlar. Bir: rollout bitti mi, takıldı mı; Pod'lar hangi ReplicaSet'ten. İki: önce kanamayı durdurun; son iyi revizyonu bulun ve undo yapın; image tetikleyicisi varsa önce onu duraklatın, yoksa tetikleyici hatalı image'ı geri yazabilir. Üç: geri döndüğünüzü kanıtlayın; bir terminalde curl döngüsü eski sürümü göstersin, EndpointSlice sayısı kopya sayısıyla eşleşsin. Dört: nedeni sakin kafayla bulun; hatalı revizyonun şablonu, kalan Pod'ların logları, build logu ve commit. Beş: bir dahaki sefere kanarya.
Sınıfla adım adım konuşun. LAB-07-05 geri dönüşün, LAB-07-07 kanaryanın ve hatalı v3'ün küçük bir provasıdır.
Soru: İkinci adımda neden önce nedeni araştırmıyoruz, önce geri dönüyoruz?
:::

## 69. Desteklenen, önerilmeyen ve sürüm farkları
<!-- type: table -->

- Yapılandırma
- Durum
- Not
- Deployment (apps/v1)
- Önerilen
- oc new-app varsayılanı
- DeploymentConfig
- Deprecated (4.14'ten)
- 4.22 ve 5.0'da mevcut; yeni uygulamada kullanılmaz
- Pipeline build stratejisi (Jenkins)
- Deprecated
- Yerine OpenShift Pipelines (M28)
- Passthrough + insecure Allow
- Desteklenmez
- Yalnızca None veya Redirect
- anyuid SCC ile root image
- Önerilmez
- Cluster-admin ister; Sandbox'ta yapılamaz
- OpenShift Local'ı bulut VM'inde iç içe sanallaştırmayla çalıştırmak
- Desteklenmez / deneysel
- Kursun GCP yolu bilinçli tercih (ENV-01)
- python:3.12-ubi9 builder etiketi
- 4.22 ve 5.0'da var
- 3.11-* ve 3.12-ubi8 etiketleri 5.0'da yok

**Ana mesaj:** Kullanılan API'ler iki sürümde aynıdır: lablar 4.22 ve 5.0'da aynı adımlarla yapılır.

::: notes
Süre: 2 dk.
Desteklenen ve desteklenmeyen yapılandırmalar. Deployment önerilen; DeploymentConfig 4.14'ten beri deprecated ama 4.22 ve 5.0'da mevcut. Pipeline build stratejisi, yani Jenkins, deprecated. Passthrough Route'ta insecureEdgeTerminationPolicy Allow desteklenmez. Root isteyen image'ı anyuid ile çalıştırmak önerilmez ve Sandbox'ta yapılamaz.
OpenShift Local'ı bir bulut VM'inde iç içe sanallaştırmayla çalıştırmak desteklenmez, deneyseldir; kursun GCP yolu bilinçli bir deneysel tercihtir. Cluster Samples Operator da deprecated; builder ImageStream'leri ondan gelir.
Sürüm farkı: kullanılan API'ler ve oc komutları 4.22 ve 5.0'da aynı. Tek fark python ImageStream etiketleri: 5.0'da 3.11 etiketleri ve 3.12-ubi8 yok, kurs bu yüzden 3.12-ubi9 kullanır.
Soru: DeploymentConfig görürseniz ne yaparsınız?
:::

## 70. LAB-07-07 — Challenge: Kanarya Yayını ve Geri Dönüş
<!-- type: lab -->

- LAB-07-07
- Challenge: Kanarya Yayını ve Geri Dönüş
- Süre
- 30 dk
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Challenge
- Bu labda
- v1'i sabitleyin; v2'yi ayrı uygulama olarak build edin
- Kanarya yüzde 10, sonra 50, sonra 100
- Hatalı v3'ü kanarya olarak deneyin
- Hata oranını ölçün; trafiği geri çekin
- Yayın raporunu yazın
- Başarı ölçütü: Son ağırlıklar v2 yüzde 100; yalnız 200; v3 silindi; v1 hazırda; rapor altı satır ve beş soru dolu, sır yok.

**Ana mesaj:** Son ağırlıklar v2 yüzde 100; yalnız 200; v3 silindi; v1 hazırda; rapor altı satır ve beş soru dolu, sır yok.

::: notes
Süre: 30 dk lab.
Lab dosyası: labs/LAB-07-07-canary-release-challenge.md. Challenge; raporla birlikte ödeve kaydırılabilir. İsterseniz Görev 2'nin build'ini LAB-07-06'dan önce başlatın: notes-api-v2 build'i 3 ile 8 dakika sürebilir, Sandbox'ta iki build'in kotaya sığıp sığmadığını önceden kontrol edin.
Görev 5 ipucu: oc set route-backends listeyi yeniden yazar; bir Service Route'tan kayboluyorsa ağırlık sıfır ile tutun. Sağlık kontrolleri her hatayı yakalamaz: FAULT_MODE errors hatayı yalnızca ölçümle görürsünüz.
Rapor şablonunu doldurmaya zaman bırakın; raporlarda webhook sırrı, token, kubeconfig olmasın.
Soru: v3'ü yüzde 10 yerine yüzde 1 ile denemiş olsaydık hatayı 100 istekte görebilir miydik?
:::

## 71. Mini proje — notes-api'yi yayına alın
<!-- type: lab -->

- Mini proje
- notes-api'yi yayına alın
- Teslim
- Markdown dağıtım notu
- Ölçüt
- Çalışırlık · TLS · sürümleme · geri dönüş kanıtı
- Bu labda
- Kurs reposunu fork edin; kendi deponuzdan S2I build
- Edge TLS ve Redirect ile Route; HTTP → HTTPS
- Çalışan sürüme ImageStream'de v1 etiketi
- DEFAULT_APP_VERSION v2; ayrı Deployment ve Service
- Kanarya %10 → %50 → %100; her adımda dağılım sayımı
- Geri dönüşü bir kez uygulayın; dağıtım notunu yazın
- Başarı ölçütü: Komutlar, TLS türü, digest'ler, her kanarya adımının sayımı ve geri dönüş kanıtı var; raporda token, parola, bc yaml ve kubeconfig yok.

**Ana mesaj:** Komutlar, TLS türü, digest'ler, her kanarya adımının sayımı ve geri dönüş kanıtı var; raporda token, parola, bc yaml ve kubeconfig yok.

::: notes
Süre: 2 dk.
Mini proje kurs bitirme projesi CAP-01'in ilk parçasıdır. Kurs reposunu kendi GitHub hesabınıza çatallayın, notes-app API'sini kendi deponuzdan S2I ile build edin, edge TLS ve Redirect ile yayımlayın, çalışan sürüme ImageStream'de v1 etiketini verin. Sonra DEFAULT_APP_VERSION değerini v2 yapıp commit edin, v2'yi ayrı bir Deployment ve Service olarak build edip kanaryayla devreye alın; her adımda curl döngüsüyle dağılımı kanıtlayın. Geri dönüşü bir kez gerçekten uygulayın ve dağıtım notunu yazın.
Teslim bir Markdown dosyası. Token, parola, oc get bc dash o yaml çıktısı ve kubeconfig içeriği bulunmaz. Değerlendirme ölçütleri instructor klasöründeki rubric dosyasında: çalışırlık, TLS, sürümleme, geri dönüş kanıtı, notların açıklığı.
Temizlik: mini projeyi bitirince LAB-07-07'nin temizlik adımlarını uygulayın; CAP-01'e devam edecekseniz fork'unuzu silmeyin.
Soru: Dağıtım notunuzda hangi bulguyu en çok vurgulardınız?
:::

## 72. Tartışma ve mülakat soruları: sınıfla birlikte
<!-- type: cards -->

- new-app
- new-app bir Git adresinden hangi nesneleri oluşturur?
- TLS türleri
- Edge, passthrough, re-encrypt: istemci hangi sertifikayı görür?
- ImageStream
- ImageStream bir registry midir?
- undo
- oc rollout undo neyi geri alır?
- Route 503 döndürüyor, Pod Running. İlk üç kontrolünüz?
- Strateji
- Rolling'de kesintisizliği ne sağlar? Mavi-yeşil, kanarya farkı?

**Ana mesaj:** Önce kendiniz yazın, sonra ikili konuşun; bilmiyorsanız ilgili slayta dönün: hepsi bu destede.

::: notes
Süre: 1 dk.
Altı soru, hepsi bir hedefe bağlı. new-app: ImageStream, tetikleyicili Deployment ve Service; Route yok. TLS türleri: istemcinin gördüğü sertifika. ImageStream işaretçi ve geçmiştir, registry değil. Undo Pod şablonunun tamamını geri alır. Route 503: hazır Pod, EndpointSlice, Service seçicisi ve targetPort. Strateji: kesintisizliği hazır olma kontrolü sağlar; mavi-yeşil tek hamlede, kanarya kademeli.
Quiz 13 ile 15 soru: new-app neler üretir, TLS türü seçimi iki senaryo, sertifika nerede, BuildConfig Build ImageStream eşleştirme, S2I adımlarını sıralama, rollout komut tamamlama, revizyon mantığı, strateji seçimi, maxSurge ve maxUnavailable hesabı, 503 kök neden, build logu yorumlama.
Önce herkes kendi cevabını yazsın, sonra ikili konuşsun. Zaman kalırsa bir öğrenciyi mülakatçı, diğerini aday yapın.
Soru: Hangi soru en çok tartışma çıkardı? Bir sonraki dersin başında o konuya dönün.
:::

## 73. Özet: M07'de neler öğrendik?
<!-- type: closing -->

- Zincir: kaynak → build → image → Deployment → Service → Route; her halkanın komutu var
- Image OpenShift'e hazır olsun (rastgele UID); yetki gevşetmeyin; 503'ü router üretir
- TLS: edge + Redirect varsayılan; passthrough Pod'un TLS'i; re-encrypt uçtan uca + HTTP
- S2I: kaynak + builder → image → ImageStream → tetikleyici → rollout; BuildConfig sır içerir
- undo Pod şablonunu geri alır; kesintisizlik readiness ister; kanarya Route ağırlıklarıyla
- Sıradaki: quiz.md, cheatsheet.md ve M08: yapılandırma, kalıcı veri ve sorun giderme.

::: notes
Süre: 1 dk.
Bugün bir uygulamayı hazır image'dan ve Git'ten dağıttık. Zincir: kaynak, build, image, Deployment, Service, Route. Image OpenShift'e hazır olmalı, yani rastgele UID ile çalışmalı; çözüm yetki gevşetmek değil image'ı düzeltmektir. 503'ü uygulama değil router üretir; teşhis içten dışa.
TLS: edge artı Redirect varsayılan tercih; passthrough Pod'un kendi TLS'i için; re-encrypt uçtan uca şifreleme ve HTTP özellikleri birlikte gerekirse. S2I'de kaynak ve builder image yeni bir image üretir, ImageStream işaretçidir, tetikleyici rollout başlatır; BuildConfig webhook sırrı içerir. Undo Pod şablonunun tamamını geri alır; kesintisizliğin ön koşulu readiness probe; kanarya ve mavi-yeşil Route ağırlıklarıyla yapılır.
Durum: modül DOCUMENTED; komutlar belge ve kaynak koddan doğrulandı, lablar henüz sahibi tarafından gerçek bir cluster'da çalıştırılmadı. Doğrulanmalı maddeleri field-notes dosyasında.
Gün sonu disiplini: ENV-01 kullananlar önce crc stop, sonra VM'i durdurur ve sözlü teyit verir.
Soru: Bu modülden yarın işinizde kullanacağınız tek şey ne?
:::

## 74. Kaynaklar
<!-- type: table -->

- Konu
- Kaynak
- Ne için
- Deployment ve strateji
- openshift-docs: deployments-rolling-strategy, deployments-recreate-strategy
- maxSurge, Recreate, geri dönüş
- Route ve TLS
- openshift-docs: securing-routes, nw-route-specific-annotations
- Edge, passthrough, re-encrypt, balance
- Route stratejileri
- openshift-docs: deployments-blue-green, deployments-canary-deployments
- Ağırlıklı trafik, set route-backends
- Build ve ImageStream
- openshift-docs: builds-*, images-imagestream-use, images-tag
- S2I, BuildConfig, webhook, oc tag
- NetworkPolicy
- openshift-docs: nw-networkpolicy-about, multitenant-isolation
- Çok kiracılı düzen, host-network
- Ders notu
- M07 README, bölüm 15 ve 17
- Tam liste; doğrulama 2026-12-08

**Ana mesaj:** Doğrulama 2026-12-08: belge ve kaynak kod; gerçek cluster'da çalıştırılmadı.

::: notes
Süre: 1 dk.
Kaynakların tam listesi ders notunun 15. bölümünde, resmî doküman eşlemesi 17. bölümünde. Doğrulama tarihi 2026-12-08. docs.redhat.com otomatik erişimde HTTP 403 döndürdüğü için OpenShift belge içerikleri openshift-docs deposunun enterprise-4.22 dalından, oc bayrakları ve router davranışı openshift/oc ve openshift/router kaynak kodundan doğrulandı; 5.0 dalıyla karşılaştırıldı.
Birincil kaynak resmî belgelerdir. Sandbox kısıtları, yani passthrough, serving certificate, özel host adı, NetworkPolicy yetkisi ve webhook bağlaması, doğrulanmalı olarak işaretli; ders öncesi bir kez deneyip field-notes dosyasına yazın.
Soru: Takıldığınızda ilk hangi kaynağa bakacaksınız?
:::
