# M16 — Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum: Slayt Metni ve Konuşmacı Notları

M16 destesinin (`M16-installation-architecture-methods.pptx`) slayt metinleri ve konuşmacı notları.

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum
<!-- type: cover -->

- MODÜL 16 · SEVİYE 2 — ORTA / YÖNETİCİ
- Bir cluster nasıl doğar? IPI, UPI, Agent-based ve Assisted yöntemleri, topolojiler, DNS ve yük dengeleyici; ardından OpenShift Local'ın içi.
- Süre
- Teori 175 dk + lab 320 dk
- Ön koşul
- M04 · M05 · önerilen M01, M02
- Ortam
- Kâğıt · Linux · OpenShift Local
- Yerel cluster
- OpenShift Local · tek node
- Uç noktalar
- api · api-int · *.apps · LB
- Topolojiler
- SNO · compact · 3+N · HCP
- Yöntemler
- IPI · UPI · Agent · Assisted
- Temel
- release image · Ignition · CVO

::: notes
Süre: 2 dk.
M16'ya hoş geldiniz. Şimdiye kadar cluster hep vardı; bu modülde soruyu tersine çeviriyoruz: cluster nereden geldi?
Sağdaki katmanlar modülün haritası. En altta her kurulumun ortak temeli: release image, Ignition, CVO. Üstünde dört kurulum yöntemi, sonra topolojiler, sonra DNS ve yük dengeleyici, en üstte elimizdeki tek cluster olan OpenShift Local.
Kapsam sınırı: bu modülde çok node'lu cluster kurmuyoruz. AWS kurulumu M17'de, bare metal M18'de. Burada doğru haritayı çiziyoruz. Bilgiler 2026-12-08 tarihinde 4.22 ve 5.0 belgelerinden doğrulandı.
Soru: Bir OpenShift kurulumu için ilk toplantıda hangi soruları sorardınız? Yanıtları tahtaya yazın, gün sonunda bu listeye döneceğiz.
:::

## 2. Kurulum toplantısının ilk sorusu: "kim kuracak?"
<!-- type: diagram -->

*Her kurulum, bu altı sorunun yanıtlarından doğar. Modül, bunları doğru terimlerle yanıtlatır.*

- Kim kuracak?
- Installer mı, biz mi, ajan mı
- Nerede?
- Bulut mu, veri merkezi mi
- İnternet var mı?
- Kurulumda ve işletimde
- Kaç sunucu?
- Topoloji ve boyut
- DNS ve LB?
- Hangi kayıt, hangi port
- 4.22 mi 5.0 mı?
- Sürüm ve destek
- Blok A · teori ağırlıklı
Mimari, yöntemler, topolojiler, uç noktalar, karar
- Blok B · lab ağırlıklı
OpenShift Local: kur, yapılandır, içini aç
- Sıra: Blok A (S1-S5) → LAB-16-02 → LAB-16-01 → Blok B (S6-S9) → LAB-16-03 … 06

**Ana mesaj:** Blok A soruların altısını yanıtlar; Blok B cevabı elimizdeki cluster'da gösterir.

::: notes
Süre: 3 dk.
Bir kurumda 'OpenShift kuracağız' dendiğinde ilk toplantıda şu altı soru sorulur: kurulumu installer mı yapsın, biz mi? Sunucular bulutta mı, veri merkezinde mi? Kurulumda internet olacak mı? Kaç sunucu, hangi boyutta? DNS'e hangi kayıtları girmeliyiz, yük dengeleyiciye hangi portları açmalıyız? 4.22 mi 5.0 mı?
Modül iki blok. Blok A teori ağırlıklı: yapı taşları, yöntemler, topolojiler, uç noktalar, karar. Sonunda bir müşteri senaryosu için yöntem seçip ADR ile gerekçelendireceksiniz. Blok B lab ağırlıklı: OpenShift Local'ı kurar, içini açar ve neyi yapamadığını kanıtlarsınız.
Önerilen model iki gün: birinci gün Blok A, ikinci gün Blok B. Her öğrenci kendi pull secret'ı ve kendi VM'iyle çalışır.
Soru: Bu altı sorudan hangisini işinizde en çok duydunuz?
:::

## 3. Bu modülün sonunda neler yapabileceksiniz?
<!-- type: cards -->

- H1 · Karşılaştırma
- Yöntem, topoloji ve bağlantısız kurulumu karşılaştırır.
- H2 · Yapı taşları
- Release image'dan CVO'ya yapı taşlarını ve sırayı açıklar.
- H3 · Uç noktalar
- api, api-int, *.apps ve yük dengeleyicinin rolünü çizer.
- H4 · OpenShift Local
- Kurar, yapılandırır; 4.22 ile 5.0 arasında geçer.
- H5 · İnceleme
- Bundle, VM, DNS, tek node'u inceler; sınırları kanıtlar.
- H6 · Karar
- Senaryoya göre yöntem seçer, ADR ile gerekçelendirir.

**Ana mesaj:** Ölçüm: H1, H6 LAB-16-01; H2 LAB-16-02; H4 LAB-16-03; H5 LAB-16-04..06.

::: notes
Süre: 2 dk.
Altı hedef; fiillere dikkat: karşılaştırır, açıklar, çizer, kurar, inceler, seçer.
İzlenebilirlik: H1 ve H6 LAB-16-01'de karar matrisi ve ADR ile; H2 LAB-16-02'de installer'ı tanıyarak; H3 LAB-16-04'ün dördüncü adımında; H4 LAB-16-03'te; H5 LAB-16-04, 05 ve 06'da ölçülür. Ders notundaki hedef tablosunda quiz ve mini proje bağlantıları da var.
Soru: Altı hedeften hangisi işinizde en çok işe yarayacak?
:::

## 4. Dokuz bölüm, altı lab, iki blok
<!-- type: chevrons -->

*Önce harita, sonra karar, sonra elimizdeki tek cluster'ın içi.*

- Anatomi
- Yapı taşları · sıra
- Yöntemler
- IPI · UPI · ABI · AI
- Topolojiler
- SNO · compact · HA
- Uç noktalar
- DNS · yük dengeleyici
- OpenShift Local
- Bundle · ağ · iç yapı
- Sorun giderme
- Katman katman
- LAB-16-01
- Karar matrisi, ADR · 60 dk
- LAB-16-02
- Installer, release image · 40 dk
- LAB-16-03
- OpenShift Local kurulum · 75 dk
- LAB-16-04
- OpenShift Local anatomisi · 50 dk
- LAB-16-05
- Tek node'un içi, sınırlar · 45 dk
- LAB-16-06
- Challenge: sorun giderme · 50 dk

**Ana mesaj:** Blok A kâğıt ve tarayıcıyla; Blok B OpenShift Local ile ilerler.

::: notes
Süre: 1 dk.
Gündem altı durak; slayt bölümleri S1'den S9'a numaralı. Anatomi S1, yöntemler S2, topolojiler S3, uç noktalar S4, karar çalışması S5, OpenShift Local S6 ve S7, tek node'un içi S8, sorun giderme S9.
Altı lab: LAB-16-01 karar matrisi ve ADR 60 dakika, LAB-16-02 installer 40, LAB-16-03 OpenShift Local kurulumu 75, LAB-16-04 anatomi 50, LAB-16-05 tek node'un içi 45, LAB-16-06 challenge 50 dakika.
Soru: OpenShift Local için pull secret'ınız hazır mı? Blok B'nin çoğu onsuz ilerlemez.
:::

## 5. Kurulum, dosyaların dönüşümüdür
<!-- type: diagram -->

*openshift-install bir dizi dosyayı adım adım başka dosyalara çeviren Go programıdır.*

- Pull secret
- SSH açık anahtarı
- Kararlar: ad, alan, ağlar, platform
- openshift-install
(bir release image'a sabit)
- install-config.yaml
- Birinci gün kararları; program çalışınca tüketilir.
- create install-config
- manifests/
- Kubernetes nesneleri; çoğunlukla dokunulmaz.
- create manifests
- *.ign
- bootstrap, master, worker: RHCOS'un ilk açılış dosyası.
- create ignition-configs
- auth/
- kubeconfig ve kubeadmin parolası.
- cluster
- Makineler Ignition ile açılır, CVO kurar.
- Pull secret, install-config, *.ign, auth/ sırdır: repoya girmez.

**Ana mesaj:** Cluster, Ignition dosyalarıyla açılan makinelerden oluşur; paket kurulmaz.

::: notes
Süre: 4 dk.
Kurulum denince akla paket kurmak gelir; oysa OpenShift node'larına paket kurulmaz. Node'lar değişmez işletim sistemiyle, yani RHCOS ile açılır ve ilk açılışta ne olacaklarını bir yapılandırma dosyasından öğrenir.
Soldan sağa okuyun. Sizin verdikleriniz: pull secret, SSH açık anahtarı ve kararlarınız. Bunlar install-config.yaml olur. create manifests komutu onu Kubernetes manifest'lerine, create ignition-configs komutu da bootstrap, master ve worker Ignition dosyalarına çevirir. Aynı adımda auth dizini oluşur: kubeconfig ve kubeadmin parolası.
Önemli: program var olan bir varlığı yeniden üretmez, tüketir. install-config.yaml'ı çalıştırmadan önce yedekleyin.
Kırmızı kutu: pull secret, install-config, Ignition dosyaları ve auth dizini sırdır. Repoya, ekran görüntüsüne, kanıt dizinine girmez.
Soru: install-config.yaml'ı yedeklemeden create manifests çalıştırsak ne kaybederiz?
:::

## 6. Her kurulumun dokuz yapı taşı, sırasıyla
<!-- type: diagram -->

- Release image
- Sürümün bütün image'ları; installer tek digest'e sabit
- Pull secret
- Red Hat registry'lerinden çekme kimliği
- install-config.yaml
- Birinci gün kararları; yedek alın
- Manifest'ler
- Belgesiz değişiklik desteklenmez
- Ignition dosyaları
- bootstrap, master, worker; 24 saat
- Bootstrap
- Geçici etcd ve control plane
- RHCOS
- Sürüme uygun node işletim sistemi
- CVO
- Release manifest'lerini uygular
- kubeconfig + kubeadmin
- İlk kimlikler; sonra kimlik sağlayıcı (M10)

**Ana mesaj:** Bunlar IPI'da da UPI'da da aynıdır; yöntem, hangisini kimin yaptığını değiştirir.

::: notes
Süre: 4 dk.
Dokuz yapı taşını sırayla okuyun; her birinde sizin göreviniz farklı.
Bir: release image. openshift-install'ın her sürümü tek bir release image'a sabittir; doğru sürümün programını indirmek LAB-16-02'nin konusu. İki: pull secret, release image'ı çekme kimliği. Üç: install-config.yaml. Dört: manifest'ler; çoğunlukla dokunmuyoruz. Belgelenmemiş değişiklik desteklenmez: 'manifest'i elle düzelttim, kurulum geçti' bir başarı değil, risktir. Beş: Ignition dosyaları. Altı: bootstrap. Yedi: RHCOS. Sekiz: CVO. Dokuz: ilk kimlikler.
UPI'de Ignition'ı bir HTTP sunucusundan sizin sunmanız, bootstrap'ı sizin oluşturup kaldırmanız gerekir; IPI ve Agent-based'de bunu installer veya ISO halleder.
Soru: Dokuz maddeden hangisi bir müşteri toplantısında en çok atlanır, sizce?
:::

## 7. install-config.yaml: alanlar ne anlatır?
<!-- type: diagram -->

- install-config.yaml · örnek, kısaltılmış
- apiVersion: v1
- baseDomain: lab.example.com
- metadata:
-   name: ocp
- controlPlane: {name: master, replicas: 3}
- compute:
- - {name: worker, replicas: 2}
- networking:
-   networkType: OVNKubernetes
-   machineNetwork: [{cidr: 192.168.100.0/24}]
-   clusterNetwork:
-   - {cidr: 10.128.0.0/14, hostPrefix: 23}
-   serviceNetwork: [172.30.0.0/16]
- platform: {none: {}}
- pullSecret: '<PULL_SECRET_JSON>'
- sshKey: '<SSH_PUBLIC_KEY>'
- baseDomain + name
- Üç ad türer: api, api-int, *.apps. Kurulumdan sonra değişmez.
- replicas
- 3+0 compact · 1+0 SNO · 3+2 HA
- Üç ayrı ağ
- machine, cluster, service: çakışmamalı
- pullSecret · sshKey
- Sır taşır; dosya repoya girmez

**Ana mesaj:** Alan açıklamalarını internete gitmeden programdan okuyun: openshift-install explain installconfig.

::: notes
Süre: 5 dk.
Bu dosya M18'de kullanacağımız örnek değerlerle yazıldı: cluster adı ocp, alan adı lab.example.com. Platform none: installer altyapıyla hiç bütünleşmez, DNS ve yük dengeleyici sizindir. Bu modülde dosyayı kullanmıyoruz; alanları tanımak için okuyoruz.
Renklere bakın. Mavi: baseDomain ve name. Bu ikisinden bütün adlar türer: api.ocp.lab.example.com, api-int ve *.apps. Kurulumdan sonra değiştirilemez. Yeşil: replicas topolojiyi belirler. Sarı: üç ayrı ağ; çakışmamalı. Kurum ağında 10.128.0.0/14 veya 172.30.0.0/16 zaten kullanılıyorsa bunları değiştirmeniz gerekir; kurulumdan sonra değiştirmek ya çok zor ya imkânsız. Kırmızı: sır taşıyan iki alan. Gerçek değerler asla slayta, repoya veya ekran görüntüsüne girmez.
osImageStream alanı da var: 4.22'de varsayılan rhel-9, 5.0'da rhel-10.
İpucu: alanların resmî açıklaması kurulum programının kendisinde: openshift-install explain installconfig.
Soru: Cluster adını yanlış yazdığımızı kurulumdan sonra fark etsek ne olur?
:::

## 8. Tavuk mu yumurta mı? Geçici iskele kurulur, sonra sökülür
<!-- type: diagram -->

- Bootstrap · geçici
- Control plane ×3
- Compute (worker)
- Açılır, kaynakları sunar
- Tek etcd + geçici control plane
- Kaynakları bootstrap'tan alır
- Kalıcı control plane'i yerleştirir
- CVO çalışır; etcd 3'e ölçeklenir
- Geçici control plane devreder
- Bileşenleri aktarır
- Kurulum bootstrap'ı kapatır
- Control plane worker'ları kurar
- Kalan servisler Operator olarak

**Ana mesaj:** UPI'de 1, 3 ve 8. adımlarda elle müdahale gerekir; Agent-based'de ayrı bootstrap makinesi yoktur.

::: notes
Süre: 5 dk.
Sorun şu: API sunucusu etcd'ye, etcd çalışan bir node'a, node da API sunucusuna kaydolmaya ihtiyaç duyar. Hiçbir şey yokken ilk control plane nasıl kalkar? Cevap: geçici bir iskele, yani bootstrap.
Resmî belgedeki on adım, üç şeritte. Bir: bootstrap açılır ve control plane makinelerinin açılması için gereken kaynakları sunar. İki: tek üyeli etcd ve geçici control plane. Üç: control plane makineleri kaynakları bootstrap'tan alır. Dört: geçici control plane kalıcıyı yerleştirir. Beş: CVO çalışır, etcd Operator'ını kurar, etcd üç node'a ölçeklenir. Altı ve yedi: denetim ve bileşenler kalıcı control plane'e geçer. Sekiz: bootstrap kapatılır. Dokuz: worker'lar kurulur. On: kalan servisler Operator olarak gelir.
Kendi altyapınızda, yani UPI'de, birinci, üçüncü ve sekizinci adımlar elle müdahale ister. IPI'de installer yapar.
Agent-based ve SNO'da ayrı bootstrap makinesi yoktur: rendezvous host bootstrap rolünü üstlenir; SNO'da tek node kendi üzerinde bootstrap yapar.
Soru: Bootstrap neden kurulum bitince kapatılır, kalsa ne olur?
:::

## 9. Bu sıradan çıkan dört pratik sonuç
<!-- type: stats -->

- 24 sa
- Ignition sertifikası
- Dosyalar üretildikten 24 saat sonra dolar; ertesi gün devam edilemez.
- 12 sa
- Önerilen kullanım
- Belge, 12 saat içinde kullanmayı önerir: yenileme kurulumla çakışabilir.
- Manifest · 5.0.3
- 5.0.3 release image 939, 4.22.24 ise 877 manifest içerir; CVO uygular.
- Bootstrap portları
- 6443 ve 22623 (machine config server); 22623 hiç dışarı açılmaz.
- Yeni cluster'ı ilk gün kapatmayın: 24 saat sonra bekleyen CSR'lar elle onaylanır
- Yük dengeleyici 6443 ve 22623'ü kurulumda bootstrap'a da yönlendirir

**Ana mesaj:** Yarım kalan kurulum aynı dosyalarla sürdürülmez; Ignition dosyalarını yeniden üretin.

::: notes
Süre: 3 dk.
Dört sayı, dört pratik sonuç. Ignition sertifikaları 24 saat geçerli; belge 12 saat içinde kullanmanızı önerir, çünkü 24 saatlik sertifika kurulumdan 16 ile 22 saat sonra yenilenir ve yenileme kurulumla çakışırsa kurulum başarısız olabilir. 'Dün ürettik, bugün devam ederiz' diyen müşteriye cevabınız: dosyaları yeniden üretin.
939 ve 877: 5.0.3 release image'ı 939, 4.22.24 ise 877 manifest içerir. Kurulumun ikinci yarısı CVO'nun bu manifest'leri uygulamasıdır; oc get co çıktısında satırların teker teker AVAILABLE olması bunun ilerlemesidir.
22623: machine config server. Control plane makineleri Ignition'larının asıl içeriğini api-int üzerinden bu porttan alır. Bu yüzden yük dengeleyici kurulumda bu portu bootstrap'a da yönlendirir.
Alttaki iki şerit: cluster'ı kurduktan hemen sonra kapatmayın; ilk sertifika yenilemesinden önce kapatılıp 24 saat sonra açılan cluster'da bekleyen node-bootstrapper CSR'ları elle onaylanır.
Soru: Bir müşteri kurulumu cuma akşamı yarıda bırakıp pazartesi devam etmek istiyor. Ne dersiniz?
:::

## 10. Mini quiz: altı olayı kurulum sırasına dizin
<!-- type: diagram -->

*Karışık verilmiş olayları 1'den 6'ya numaralandırın; sonra bootstrap diyagramıyla karşılaştırın.*

- CVO çalışır, etcd Operator'ını kurar
- Ignition dosyaları üretilir
- install-config.yaml hazırlanır
- Bootstrap kapatılır
- Manifest'ler üretilir
- Bootstrap açılır

**Ana mesaj:** Cevap yukarıdaki iki diyagramda: varlık zinciri ve bootstrap akışı.

::: notes
Süre: 3 dk.
Sınıf çalışması. Solda altı olay karışık; sağda altı boş kutu. İkili gruplarda iki dakika verin: olayları kurulum sırasına dizsinler.
Doğru sıra: install-config.yaml hazırlanır; manifest'ler üretilir; Ignition dosyaları üretilir; bootstrap açılır; CVO çalışır ve etcd Operator'ını kurar; bootstrap kapatılır. Bu dizilim quiz'deki sıralama sorusuna hazırlıktır.
Sık hata: bootstrap'ı kapatmayı CVO'dan önce koymak. Bootstrap'ın kapanması için kalıcı control plane'in etcd'yi devralmış olması gerekir.
Soru: Hangi iki olayı yer değiştirmek sıralamayı bozmaz? Neden?
:::

## 11. Altyapıyı kim sağlar, işi kim yapar?
<!-- type: diagram -->

*Ayırt etme kuralı: sunucuyu kim oluşturuyor, RHCOS'u diske kim yazıyor?*

- IPI
- UPI
- Agent-based
- Assisted
- Sunucuları oluşturur
- Installer*
- Siz
- RHCOS'u diske yazar
- Installer
- Ajan · ISO
- Ignition'ı dağıtır
- Siz · HTTP
- Ajan
- DNS ve yük dengeleyici
- Installer · bulutta
- Bootstrap ve CSR
- Siz · CSR elle
- installer
- siz
- ajan (ISO)
- * Bare metal IPI: sunucuları, ağı ve LB altyapısını siz hazırlarsınız; installer BMC ile OS kurar.

**Ana mesaj:** IPI: ikisi installer; UPI: ikisi siz; Agent ve Assisted: sunucu sizin, RHCOS'u ajan yazar.

::: notes
Süre: 3 dk.
Resmî belge iki temel model sayar. IPI: altyapının hazırlanmasını kurulum programına devredersiniz; ağı, makineleri ve işletim sistemlerini o oluşturur. UPI: bütün altyapıyı siz sağlarsınız; program yalnızca Ignition dosyalarını üretir. Agent-based ve Assisted bu ikisinin arasında durur: altyapı sizin, ama makinelere işletim sistemini yazmak, Ignition'ı dağıtmak, bootstrap'ı yürütmek ve CSR'ları onaylamak gibi zahmetli adımları bir ajan yapar.
Matrise bakın: turkuaz installer, turuncu siz, mavi ajan. Tek istisna yıldızlı hücre: bare metal'de IPI kullansanız bile sunucuları, ağı ve yük dengeleme altyapısını siz hazırlarsınız; installer sunucuların BMC'sini, yani uzaktan yönetim kartını kullanarak işletim sistemini kurar.
Bir cümlelik kural: 'Sunucuyu kim oluşturuyor, RHCOS'u diske kim yazıyor?' Sınıfa söyletin.
Soru: UPI'de CSR'ları neden elle onaylıyoruz, IPI'de neden gerekmiyor?
:::

## 12. Dört yöntem aynı hedefe farklı yollarla gider
<!-- type: diagram -->

- IPI
- install-config.yaml
- create cluster
- Installer: ağ, DNS, LB, bootstrap + 3 CP
- Machine API worker'ları kurar
- Installer bootstrap'ı siler
- UPI
- Siz: DNS, LB, HTTP, makineler
- create manifests → ignition-configs
- Siz: coreos-installer + Ignition URL
- wait-for bootstrap-complete; LB'den çıkar
- CSR onayı → install-complete
- Agent-based
- Siz: DNS, (LB), makineler
- install-config + agent-config
- agent create image → ISO
- ISO'dan açılır; rendezvous host bootstrap olur
- agent wait-for install-complete
- Assisted
- Console'da cluster tanımı
- Discovery ISO indirilir
- Host'lar ISO'dan açılır, SaaS'a bağlanır
- Konsolda doğrulama ve kurulum
- kubeconfig konsoldan indirilir
- installer
- siz
- ajan

**Ana mesaj:** Fark: altyapıyı kimin sağladığı ve bootstrap'ın nerede çalıştığı.

::: notes
Süre: 4 dk.
Dört şerit, her adımın rengi kimin yaptığını gösteriyor: turkuaz installer, turuncu siz, mavi ajan.
IPI: install-config.yaml yazarsınız, create cluster dersiniz; ağ, DNS, yük dengeleyici ve makineleri installer oluşturur, worker'ları Machine API kurar, bootstrap'ı installer siler. UPI: DNS, yük dengeleyici, HTTP sunucusu ve makineler sizin; manifest ve Ignition üretirsiniz, coreos-installer ile makineleri kurarsınız, bootstrap'ı yük dengeleyiciden çıkarırsınız, CSR'ları onaylarsınız.
Agent-based: install-config ve agent-config yazarsınız, agent create image ile ISO üretirsiniz; bütün host'lar ISO'dan açılır, rendezvous host bootstrap rolünü üstlenir. Assisted: Hybrid Cloud Console'da cluster tanımlarsınız, discovery ISO indirirsiniz; host'lar ISO'dan açılıp SaaS'a bağlanır, doğrulama ve kurulum konsoldan yürür.
Soru: Hangi şeritte en çok turuncu var? Bu neyin maliyetidir, neyin kazancı?
:::

## 13. Dört yöntemin tek tabloda karşılaştırması
<!-- type: table -->

- IPI
- UPI
- Agent-based
- Assisted
- Arayüz
- CLI
- CLI + kendi araçlarınız
- CLI (ISO üretimi)
- Web arayüzü veya REST API
- Ayrı bootstrap
- Var (installer yönetir)
- Var (siz yönetirsiniz)
- Yok: rendezvous host
- Yok: bir control plane host'u
- Bağlantısız
- Mümkün
- Bunun için tasarlandı
- SaaS: hayır · kurum içi: evet
- Bare metal
- Var (BMC gerekir)
- Var
- Var (baremetal, none)
- AWS
- Var (varsayılan)
- Var (CloudFormation)
- Yok
- Kursta
- M17 (AWS)
- M18 LAB-18-14
- M18 ana yol
- M18 ikinci yol

**Ana mesaj:** Agent-based platformları: baremetal, vsphere, nutanix, external, none; AWS'de kullanılmaz.

::: notes
Süre: 3 dk.
Aynı tabloyu cheatsheet'te de bulacaksınız. Üç satıra dikkat.
Ayrı bootstrap: IPI'de var ve installer yönetir, UPI'de var ve siz yönetirsiniz; Agent-based'de yok, rendezvous host üstlenir; Assisted'de control plane host'larından biri bootstrap'ı yürütür.
Bağlantısız: Agent-based tam bu ortam için tasarlandı. Assisted Installer'ın SaaS hizmeti internete bağlıdır, bağlantısız ortamda kullanılamaz; kurum içinde çalışan Assisted Service ise mirror registry ile çalışabilir, ama önce bir yönetim cluster'ı gerektirir; bu yüzden ilk cluster'da genellikle Agent-based seçilir.
AWS: Agent-based'de AWS platformu yok. Assisted Installer'ın SaaS'ta OpenShift 5.0'ı desteklemesi doğrulanmalı; assisted-service deposunda 5.0.3 varsayılan release image olarak görünüyor ama resmî destek ifadesi bulunamadı.
Soru: Hastane veri merkezinde internet yok. Tablodan hangi sütunu seçersiniz?
:::

## 14. Belge kolaydan zora doğru önerir
<!-- type: ladder -->

*Belge: Assisted → Agent-based → IPI/UPI. Kurs ise önce UPI mantığını öğretir.*

- 1 · en kolay
- Assisted Installer
- Web arayüzü, kurulum öncesi doğrulamalar. Belge: mümkünse bunu kullanın.
- 2 · bağlantısız
- Agent-based
- ISO ile dosya tabanlı, tekrarlanabilir kurulum.
- 3 · otomatik
- IPI
- Installer altyapıyı kurar; bulut veya BMC'li bare metal.
- 4 · tam denetim
- UPI
- Her şey sizde; en çok iş, en yüksek özelleştirme.

**Ana mesaj:** Kurs "önce elle" ilkesiyle UPI mantığını, sonra Agent-based'i ana yol olarak işler.

::: notes
Süre: 2 dk.
Resmî belgenin öneri sırası: mümkünse Assisted Installer'ı kullanın; bağlantısız ortamda Agent-based; bootstrap VM'li bir provisioner kurup altyapıyı kendiniz işletmekten kaçınabiliyorsanız kaçının. Yani kolaydan zora: Assisted, Agent-based, IPI, UPI.
Kurs bilinçli olarak farklı: 'önce elle, sonra otomasyon' ilkesiyle UPI mantığını, yani bootstrap'ı, DNS'i, yük dengeleyiciyi elle anlatıyoruz; M18'de Agent-based ana yol, Assisted ikinci yol, UPI ise referans tur.
Dört yöntem de varsayılan olarak tek hata noktası olmayan, yüksek erişilebilir bir altyapı kurar ve güncellemelerin ne zaman uygulanacağını yönetici belirler.
Soru: Kurs neden en kolay yolla başlamıyor? Önce elle öğrenmenin kazancı ne?
:::

## 15. Yöntem olmayanlar ve platform türleri
<!-- type: cards -->

- Yönetilen hizmetler
- ROSA, ARO, OpenShift Dedicated: openshift-install kullanılmaz.
- Hosted Control Planes
- Control plane'ler yönetim cluster'ında Pod; kursta kavram düzeyinde.
- OpenShift Local
- Kurulum yöntemi değil: önceden kurulmuş bir cluster görüntüsü (Blok B).
- platform: aws
- Installer AWS API'leriyle her şeyi oluşturur (M17).
- platform: baremetal
- VIP'ler cluster içinde taşınır, isteğe bağlı BMC (M18).
- platform: none
- Hiç bütünleşme yok; DNS ve yük dengeleyici tamamen sizin (M18).

**Ana mesaj:** Agent-based platformları: baremetal, vsphere, nutanix, external, none; liste için explain komutu var.

::: notes
Süre: 3 dk.
Üst sıra dört yöntemin dışında kalanlar. Yönetilen hizmetlerde openshift-install hiç kullanılmaz; ROSA'yı rosa CLI ve Hybrid Cloud Console ile oluşturursunuz, cluster'ı Red Hat SRE ekibi ve bulut sağlayıcısı işletir.
Hosted Control Planes bir topoloji ve işletim modelidir: control plane'ler ayrı bir yönetim cluster'ında Pod olarak çalışır, yalnızca worker'lar ayrı makinelerdir. 5.0'da genel kullanıma açık platformlar AWS, IBM Power, IBM Z, OpenShift Virtualization, bare metal ve yalnızca 5.0'da Azure. Bare metal dışı Agent platformu ve Red Hat OpenStack teknoloji önizlemesidir. Kursta kavram düzeyinde kalır.
OpenShift Local bir kurulum yöntemi değil, önceden kurulmuş bir görüntüdür; Blok B'de.
Alt sıra install-config'deki platform alanı: installer'ın altyapıyla ne kadar bütünleşeceğini söyler. Kursta üç tanesi var: aws, baremetal, none. Bütün platformları openshift-install explain installconfig.platform ile görürsünüz; LAB-16-02'de yapacağız.
Soru: platform none seçerseniz hangi işler tamamen size kalır?
:::

## 16. Yöntem karar ağacı: önce kısıt, sonra araç
<!-- type: diagram -->

- Amaç öğrenme veya yerel geliştirme mi?
- OpenShift Local · tek node
- Evet
- Cluster'ı başkası işletse olur mu?
- Hayır
- Yönetilen: ROSA · ARO · OSD
- Altyapı nerede?
- Installer kaynak oluşturabilir mi?
- Bulut
- IPI · installer kurar (M17)
- UPI veya mevcut VPC'ye IPI
- Tam denetim
- UPI · bootstrap, DNS, LB, CSR elle
- Kurulumda internet var mı?
- Veri merkezi
- Web arayüzü ve SaaS kabul mü?
- Assisted Installer
- Agent-based + mirror registry
- Agent-based Installer
- Topoloji ayrı bir karardır
- SNO, compact, 3+N aynı yöntemle kurulabilir. Çok sayıda cluster: Hosted Control Planes (kavram).

**Ana mesaj:** Ağaç başlangıç noktasıdır; destek, güvenlik kuralları, ekip becerisi ve bütçe de tartılır.

::: notes
Süre: 4 dk.
Karar ağacı ortak mimari belgedeki D0. İlk soru 'hangi araç daha kolay' değil: altyapıyı kim sağlayacak ve cluster internete erişebilecek mi?
Soldaki sütundan aşağı inin. Amaç öğrenme veya yerel geliştirmeyse OpenShift Local. Değilse: cluster'ı başkası işletse olur mu? Evet ise yönetilen hizmet. Hayırsa altyapı nerede? Bulutta: installer kaynak oluşturabiliyorsa IPI; izin yoksa UPI veya mevcut VPC'ye IPI, bu M17'nin karşılaştırma konusu. Veri merkezinde: kurulumda internet yoksa Agent-based ve mirror registry. İnternet varsa: web arayüzü ve Red Hat SaaS kabul mü? Evet ise Assisted; hayır ise Agent-based. Tam denetim isteniyor ve desteklenen otomasyon yoksa UPI.
Topoloji ayrı bir karar: aynı yöntemle SNO, compact veya 3+N kurulabilir.
Uyarı: karar ağacı kural değil. Gerçek kararda resmî destek matrisi, kurumun güvenlik kuralları, ekibin becerisi ve bütçe birlikte tartılır; bunu LAB-16-01'de karar matrisi ve ADR ile yapacağız.
Soru: Bir banka veri merkezinde internet yok, ekip UPI'yi biliyor. Ağaç ne önerir, siz ne önerirsiniz?
:::

## 17. Demo A: installer tek bir release image'a sabittir
<!-- type: diagram -->

- bash · crc-host · örnek çıktı, prova edilmedi
- ./openshift-install version
- release image …@sha256:2537…
- grep "Pull From:" release.txt
- Pull From: …@sha256:2537…
- openshift-install coreos print-stream-json
- 4.22 varsayılan 9.8…, 5.0 varsayılan 10.2…
- openshift-install explain installconfig.platform
- aws · baremetal · none · vsphere …
- Sürüme özel
- Her program bir release image digest'ine sabit
- Digest eşleşir
- Program ve release.txt aynı şeyi söyler
- machine-os yanıltır
- Varsayılan akış başka bir satırdan okunur
- Çıktılar örnektir; digest'ler kısaltıldı. Gerçek değerler LAB-16-02 sırasında kendi çıktınızdan okunur.

**Ana mesaj:** Programın digest'i ile release.txt'teki digest aynıysa doğru sürümü indirdiniz.

::: notes
Süre: 8 dk.
Demo A. Programlar önceden indirilmiş olmalı: iki sürüm için ayrı klasörlerde 4.22.24 ve 5.0.3.
Bir: openshift-install version; release image satırındaki digest'i gösterin. 'Bu program yalnızca bu digest'teki sürümü kurar.' İki: aynadaki release.txt'in Pull From satırı aynı digest'i söylüyor. Üç: openshift-install coreos print-stream-json ile varsayılan RHCOS: 4.22'de 9.8, 5.0'da 10.2. Burada sınıfa sorun: 4.22 node'ları hangi RHCOS ile açılır? Yanıtları dinleyin, düzeltmeyin; release.txt tuzağını S3'te açacağız. Dört: explain ile platform listesi; kursta aws, baremetal ve none'u kullanacağız.
Ekrandaki çıktılar örnek; prova edilmedi, gerçek çıktılar kendi makinenizde farklı görünebilir.
Soru: release.txt'in machine-os satırına bakarak '4.22 RHCOS 10 ile gelir' demek neden yanlış olabilir?
:::

## 18. LAB-16-02 — Installer'ı Tanıma: İndirme, Release Image, explain
<!-- type: lab -->

- LAB-16-02
- Installer'ı Tanıma: İndirme, Release Image, explain
- Süre
- 40 dk
- Ortam
- Linux iş istasyonu (crc-host)
- Yetki
- Normal kullanıcı
- Tür
- Rehberli
- Bu labda
- İki sürüm için çalışma dizinleri; indirme ve sha256 doğrulama
- Programları açın; version ile release image'ı görün
- release.txt ile 4.22 ve 5.0'ın kimlik kartını çıkarın
- Varsayılan RHCOS'u programdan sorun: release.txt tuzağı
- explain ile install-config alanlarını okuyun
- Başarı ölçütü: Her iki sürümde digest release.txt ile aynı; varsayılan RHCOS akışları kanıtla yazıldı; pull secret gerekmez.

**Ana mesaj:** Her iki sürümde digest release.txt ile aynı; varsayılan RHCOS akışları kanıtla yazıldı; pull secret gerekmez.

::: notes
Süre: 40 dk lab (indirme hızına bağlı; her sürüm yaklaşık 510 MB).
Lab dosyası: labs/LAB-16-02-installer-and-release-image.md.
Atlanamayacak adımlar: dördüncü adım, yani digest eşleşmesi, ve altıncı adım, yani varsayılan RHCOS. Challenge'ı ödeve bırakın. Pull secret gerekmez.
Eğitmen notu: indirme sırasında öğrencilerin VM'leri ders öncesinde başlatılmış olmalı; sınıfta tek IP'den çok sayıda indirme yavaşlayabilir.
Soru: Hangi iki dosyayı karşılaştırarak doğru sürümü indirdiğinizi kanıtlıyorsunuz?
:::

## 19. Topoloji, yöntemden bağımsız ikinci karardır
<!-- type: diagram -->

- SNO · tek node
- HA yok
- etcd ×1; uç konum, şube, lab. Asgari 4 vCPU / 16 GB / 120 GB
- CP + worker
- İki node + arbiter
- HA var
- Arbiter etcd üyesidir, iş yükü çalıştırmaz; 4.22 ve 5.0'da GA
- CP
- Arbiter
- İki node + fencing (TNF)
- BMC ile fencing; GA; yalnız baremetal, external, none
- BMC
- Compact · 3 node
- Worker yok; iş yükü control plane'de. Küçük üretim, lab
- CP + W
- HA · 3 + N
- HA var · 1 üye kaybı
- Kurulumun varsayılan biçimi; genel üretim
- Worker
- Worker …
- Hosted Control Planes
- Yönetim cluster'ına bağlı
- Çok sayıda cluster; kursta kavram düzeyinde
- Yönetim cluster'ı: CP'ler Pod

**Ana mesaj:** Aynı yöntemle SNO, compact, HA ve iki node + arbiter kurulabilir.

::: notes
Süre: 5 dk.
Altı kutu altı topoloji. Topoloji yöntemden bağımsız ikinci karardır: aynı yöntemle farklı topolojiler kurulabilir.
SNO: tek makine, control plane ve worker bir arada, etcd tek üyeli; yüksek erişilebilirlik yok, node giderse cluster gider. Uç konum, şube, lab için. İki node artı arbiter: iki control plane ve küçük bir üçüncü node; arbiter etcd üyesidir ama iş yükü çalıştırmaz; 4.22 ve 5.0'da GA. İki node artı fencing, TNF: yalnızca iki sunucu; fencing, sağlıksız node'u BMC üzerinden güvenle kapatmak demek; 4.21'de önizlemeydi, 4.22 ve 5.0'da GA; yalnızca baremetal, external ve none platformlarında.
Compact: üç control plane, iş yükü de onlarda, worker yok. HA yani 3 artı N: üç control plane ve en az iki worker. Üç üyeli etcd bir üye kaybını tolere eder. Hosted Control Planes: control plane'ler ayrı bir yönetim cluster'ında Pod; çok sayıda cluster işleten kurumlar için.
Soru: Rafta iki güçlü sunucu ve bir küçük sunucunuz var. Hangi topoloji? Neden arbiter iş yükü çalıştırmıyor?
:::

## 20. Rol başına resmî asgari kaynaklar (4.22 = 5.0)
<!-- type: table -->

- Rol
- vCPU
- RAM
- Depolama
- IOPS
- Bootstrap
- 16 GB
- 100 GB
- Control plane
- Compute
- 8 GB
- etcd diski: p99 fsync gecikmesi 10 ms'yi geçmemeli. Yavaş disk en sinsi sorundur.
- UPI: en az 1 bootstrap + 3 control plane + 2 compute. 1 compute desteklenmez; 0 desteklenir.
- Bare metal: SMT kapalıyken 1 vCPU = 1 fiziksel çekirdek.
- AWS IPI varsayılanı: 1 bootstrap (installer siler) + 3 control plane + 3 worker.

**Ana mesaj:** Asgari değerler kurulumun geçmesi içindir; gerçek iş yükü eklenince ihtiyaç hızla büyür.

::: notes
Süre: 3 dk.
Resmî asgari kaynaklar: bootstrap ve control plane 4 vCPU, 16 GB RAM, 100 GB depolama, 300 IOPS; compute 2 vCPU, 8 GB, 100 GB, 300 IOPS. Dört iki sürümde aynı.
Dört uyarı. Bir: etcd diskinin p99 fsync gecikmesi 10 milisaniyeyi geçmemeli; yavaş disk kurulum geçse bile cluster'ı kararsız yapar, en sinsi sorundur. İki: UPI'de en az bir geçici bootstrap, üç control plane ve iki compute; tek compute desteklenmez, sıfır compute, yani compact, desteklenir. Üç: bare metal'de 1 vCPU, SMT yani Hyper-Threading kapalıyken 1 fiziksel çekirdektir. Dört: AWS IPI varsayılanı bir bootstrap, üç control plane, üç worker; instance tipi belge ile kaynak kod arasında çelişkili olduğu için M17'de install-config'e açıkça yazılır.
Uyarı: kâğıt üzerindeki asgari, pratikteki asgari değildir. İzleme, günlük toplama, OpenShift Virtualization eklenince ihtiyaç büyür; kapasite planlaması M19 ve M32'de.
Soru: Test cluster'ınızda disk gecikmesini kurulumdan önce nasıl ölçerdiniz?
:::

## 21. Topolojiye göre önerilen kaynaklar
<!-- type: stats -->

- vCPU · SNO asgarisi
- 16 GB RAM, 120 GB disk. Belge: 4 vCPU iş yüklerine çok az pay bırakır.
- vCPU · Agent önerisi
- 16 GB RAM, 120 GB disk: SNO, compact ve HA için Agent-based önerisi.
- vCPU · arbiter
- 8 GB RAM, 50 GB disk: iki node + arbiter topolojisindeki küçük üçüncü node.
- vCPU · TNF
- 16 GB RAM, 120 GB disk: iki node + fencing için Agent-based önerisi.
- Asgari değerler kurulumu geçirmek içindir, iş yükü için değil
- Rol başına asgari tablo bir önceki slaytta

**Ana mesaj:** SNO için asgari var, ama Agent-based önerisi iki katı vCPU'dur.

::: notes
Süre: 2 dk.
Üç sayı: vCPU, bellek, disk. SNO için resmî asgari 4 vCPU, 16 GB, 120 GB; belge 4 vCPU'nun iş yüklerine çok az pay bıraktığını söyler. Agent-based Installer'ın önerisi SNO, compact ve HA için 8 vCPU, 16 GB, 120 GB. Arbiter 2 vCPU, 8 GB, 50 GB. TNF için 4 vCPU, 16 GB, 120 GB.
Bu değerler kurulumu geçirmek içindir. Kursun OpenShift Local önerisi ise 6 vCPU ve 24 GiB; resmî asgarisi 4 vCPU, 10,5 GB, 35 GB; bunu Blok B'de göreceğiz.
Soru: Küçük bir şube için SNO'yu 4 vCPU ile kurmak neden riskli?
:::

## 22. Kurulum anında kaç makine gerekir?
<!-- type: diagram -->

- UPI (en az)
- B
- CP
- W
- 6 makine
- UPI compact
- 4 makine
- AWS IPI (varsayılan)
- 7 makine
- Agent-based HA · M18 yolu
- 5 makine
- Agent / Assisted SNO
- 1 makine
- OpenShift Local
- VM
- B bootstrap (geçici)
- CP control plane
- W worker
- VM tek VM

**Ana mesaj:** UPI'de 1 compute desteklenmez; 0 (compact) desteklenir.

::: notes
Süre: 2 dk.
Bu slayt makine sayılarını görünür kılar. Turuncu kutu geçici bootstrap, kırmızı control plane, mavi worker.
UPI en az altı: bootstrap, üç control plane, iki compute. UPI compact dört. AWS IPI varsayılanı yedi: installer bootstrap'ı kendisi siler. Agent-based HA için kursun M18 yolu beş makine; ayrı bootstrap yok, rendezvous host control plane'lerden biri. SNO bir makine. OpenShift Local bir VM.
Rol başına kaynaklar bir önceki slaytlardaki tabloda.
Soru: AWS IPI kurulumunun ilk saatinde kaç makine faturalanır, kurulum bitince kaç?
:::

## 23. Kurs iki sürüm öğretir: 4.22 ve 5.0 (2026-12-08, stable)
<!-- type: table -->

- OpenShift 4.22
- OpenShift 5.0
- Son z-sürümü
- Kubernetes
- Varsayılan node OS
- RHCOS 9.8 (rhel-9)
- RHCOS 10.2 (rhel-10)
- Yaşam döngüsü
- EUS sürümü (eus-4.22 kanalı)
- Yeni ana sürüm; GA 2026-11-03
- OpenShift Local
- 2.64.0 → 4.22.14
- 2.65.0 → 5.0.0
- 4.23.0-rc.0 aday sürümü 2026-12-03'te yayımlandı: 4.x hattı 4.22'de bitmiyor.
- Sürüm numaralarını ders öncesi haftada yeniden doğrulayın.

**Ana mesaj:** Kurulum mimarisi iki sürümde aynıdır: yöntemler, platformlar, kaynaklar, DNS ve yük dengeleme.

::: notes
Süre: 3 dk.
2026-12-08 itibarıyla stable kanalındaki son sürümler: 4.22.24 ve 5.0.3. Kubernetes 1.35.10 ve 1.36.6. Varsayılan node işletim sistemi: 4.22'de RHCOS 9.8, 5.0'da RHCOS 10.2. 4.22 bir EUS sürümü; 5.0 yeni ana sürüm, GA 3 Kasım 2026.
OpenShift Local tarafında 2.64.0 sürümü 4.22.14'ü, 2.65.0 sürümü 5.0.0'ı paketler.
Kurulum mimarisi iki sürümde aynıdır: yöntemler, platform listesi, kaynak tabloları, DNS ve yük dengeleme gereksinimleri, Agent-based komutları değişmedi; 5.0'da kurulumla ilgili kaldırılan özellik yoktur.
Bu sürüm numaralarını ders öncesi haftada yeniden doğrulayın; 4.23.0-rc.0 aday sürümü 3 Aralık 2026'da yayımlandı, yani 4.x hattı 4.22'de bitmiyor.
Soru: Yeni bir proje için 4.22 mi 5.0 mı seçersiniz? Hangi bilgiye ihtiyacınız olur?
:::

## 24. "4.22 RHCOS 10 ile gelir" sonucu yanlıştır
<!-- type: compare -->

*İki kaynak çelişir gibi görünür; doğru kaynak kurulum programının kendisidir.*

- 4.22.24 release.txt
- machine-os satırı
- Red Hat Enterprise Linux CoreOS 10.2 yazar
- Neden?
- Payload'da rhel-coreos-10 image'ı da bulunur
- Yanıltır
- Bu satır varsayılanı değil, payload içeriğini gösterir
- 4.22 kurulum programı
- Varsayılan akış
- rhel-9: RHCOS 9.8 (DefaultOSImageStream)
- osImageStream
- install-config'te rhel-9 veya rhel-10 seçilebilir
- Kanıt
- openshift-install coreos print-stream-json
- ≠

**Ana mesaj:** Varsayılan RHCOS akışını release.txt'ten değil, kurulum programından okuyun (LAB-16-02).

::: notes
Süre: 2 dk.
Bu tuzak LAB-16-02'de kanıtla yaşanacak. 4.22.24'ün release.txt dosyasında machine-os 10.2, yani Red Hat Enterprise Linux CoreOS 10.2 satırı var; çünkü 4.22 payload'unda RHCOS 10 image'ı da bulunur. Buna bakıp '4.22 RHCOS 10 ile gelir' demek yanlış.
Varsayılan akış kurulum programında belli: 4.22 programında sabit rhel-9. 5.0 programında sürümün ana numarasından türetilir ve 5.x için rhel-10. İsterseniz install-config'teki osImageStream alanıyla akışı siz seçersiniz.
Kanıt komutu: openshift-install coreos print-stream-json.
Soru: Bir meslektaşınız release.txt'e bakıp 4.22'nin RHCOS 10 getirdiğini söylese ona hangi komutu gösterirdiniz?
:::

## 25. Kurulumu etkileyen dört fark
<!-- type: cards -->

- Node işletim sistemi
- Varsayılan RHCOS 10.2. RHCOS 9.x 5.0'da kullanımdan kaldırıldı, 5.3'te çıkarılacak. Karışık çalışma desteklenmez.
- runC → crun
- 5.0'da runC kullanan cluster, RHCOS 10'a geçmeden önce crun'a geçmelidir.
- AWS
- Kullanıcı DNS'i 4.22'de teknoloji önizlemesi, 5.0'da GA. Dual-stack notları çelişkili: doğrulanmalı.
- Yükseltme
- 4.22.17–4.22.24'ten doğrudan 5.0.3'e yükseltme release.txt'te görünür. Konu M19'da.

**Ana mesaj:** OpenShift Local'da yükseltme yoktur: yeni sürüm = sil ve yeniden oluştur.

::: notes
Süre: 2 dk.
Dört fark. Bir: node işletim sistemi. 5.0'da varsayılan RHCOS 10.2; RHCOS 9.x 5.0'da kullanımdan kaldırıldı ve 5.3'te çıkarılması planlanıyor; aynı cluster'da 9.x ve 10.2 node'larının karışık çalışması desteklenmez. İki: 5.0'da runC kullanan bir cluster RHCOS 10'a geçmeden önce crun'a geçmelidir. Üç: AWS tarafında kullanıcının sağladığı DNS 4.22'de teknoloji önizlemesi, 5.0'da GA. Dual-stack için 5.0 sürüm notları kendi içinde çelişkili: bir yerde GA, başka yerde teknoloji önizlemesi; bu doğrulanmalı. Dört: 5.0.3'ün release.txt dosyası 4.22.17 ile 4.22.24 arası sürümlerden doğrudan yükseltmeyi gösterir; yükseltme M19'un konusu.
Sürüm notlarındaki 5.0 AWS etkileşimli install-config oluşturma, ec2.us-east-1.amazonaws.com:443 adresine çıkış ister; M17'de hatırlatacağız.
Soru: 4.22 cluster'ınızı 5.0'a taşımayı planlasanız node işletim sistemi için neyi kontrol edersiniz?
:::

## 26. Bağlantısız kurulum: önce image'ları içeri taşıyın
<!-- type: diagram -->

- Red Hat registry
- Release ve Operator image'ları
- oc-mirror v2
- Image'ları kopyalar
- Mirror registry
- İç ağda
- Kapalı cluster
- İnternete çıkmaz
- install-config.yaml'a iki alan (yalnız mirror kullanılırsa zorunlu)
- additionalTrustBundle  ·  mirror sertifikası
- imageDigestSources  ·  image kaynak eşlemesi
- oc adm release mirror 4.21'den beri kullanımdan kaldırıldı; oc-mirror v2 kullanın.
- imageContentSources 4.14'ten beri kullanımdan kaldırıldı; imageDigestSources yazın.
- Assisted Installer SaaS internete bağlıdır: bağlantısız ortamda kullanılamaz.
- Kurum içi Assisted Service mirror ile çalışabilir; önce yönetim cluster'ı gerekir.

**Ana mesaj:** SaaS Assisted bağlantısız ortamda kullanılamaz; ilk cluster için genelde Agent-based.

::: notes
Süre: 3 dk.
Bazı kurumlarda, yani savunma, kamu, finans, endüstriyel tesislerde cluster internete hiç çıkamaz. Kurulum yine mümkün, ama release ve Operator image'larını önce iç ağdaki bir mirror registry'ye kopyalamanız gerekir. Bunun için oc-mirror v2 kullanılır; eski oc adm release mirror komutu 4.21'den beri kullanımdan kaldırıldı.
Agent-based Installer bu ortam için tasarlandı. install-config.yaml'a iki alan eklenir: additionalTrustBundle ile mirror registry'nin sertifikası, imageDigestSources ile image kaynak eşlemesi. Eski imageContentSources alanı 4.14'ten beri kullanımdan kaldırıldı. Bu iki alan yalnızca mirror registry kullanıldığında zorunlu.
Hybrid Cloud Console'daki Assisted Installer SaaS'tır, internete bağlıdır; bağlantısız ortamda kullanılamaz. Kurum içinde çalışan biçimi, multicluster engine ve Infrastructure Operator ile kurulan Assisted Service, mirror registry ile bağlantısız çalışabilir; ama önce bir yönetim cluster'ı ister, bu yüzden ilk cluster'da genellikle Agent-based seçilir. Uygulama: M18 LAB-18-15.
Soru: Mirror registry'yi kim işletir, güncel tutma sorumluluğu kimde?
:::

## 27. Desteklenmeyen veya dikkat isteyen sekiz durum
<!-- type: diagram -->

- Üretimde OpenShift Local
- Yalnızca yerel geliştirme, deneme ve test
- Bulut VM'inde iç içe sanallaştırma
- Desteklenmez; kursun ENV-01 ortamı deneysel
- Belgesiz manifest veya Ignition değişikliği
- Desteklenmez (installation-process)
- 24 saati geçmiş Ignition
- Sertifika dolar; 12 saat içinde kullanın
- UPI'de 1 compute node
- Desteklenmez; 0 veya en az 2
- RHCOS 9.x ve 10.2 aynı cluster'da
- 5.0'da desteklenmez
- Agent-based ile AWS
- Yok; platformlar baremetal, vsphere, nutanix, external, none
- RHEL 10 host'ta OpenShift Local
- Resmî sayfada adıyla doğrulanamadı

**Ana mesaj:** Kasıtlı kullanılan desteksiz yapı etiketlenir: GCP'deki OpenShift Local "deneysel".

::: notes
Süre: 2 dk.
Sekiz satır, üç renk. Kırmızı: kesin desteklenmeyen. OpenShift Local'ın üretimde kullanımı; bulut VM'inde iç içe sanallaştırmayla çalışması, bu yüzden kursun GCP'deki OpenShift Local ortamı deneysel, desteklenmiyor etiketli; belgelenmemiş manifest veya Ignition değişikliği.
Turuncu: sınırlı veya başarısız olan. Yirmi dört saati geçmiş Ignition; UPI'de tek compute; aynı cluster'da RHCOS 9.x ve 10.2.
Mavi: bilgi. Agent-based ile AWS yok. RHEL 10 host üzerinde OpenShift Local, resmî sayfada adıyla doğrulanamadı; kursun gerçek çalıştırmasında crc setup RHEL 10.3'te geçti, crc start henüz denenmedi.
Bir kurulumun destekli sayılması için yöntem, platform ve topoloji üçlüsünün resmî destek listesinde olması gerekir.
Soru: Bir müşteri 'laptop'ta çalışıyor, üretime de alalım' dese OpenShift Local için ne dersiniz?
:::

## 28. Üç ad, iki yük dengeleyici, node grupları
<!-- type: diagram -->

- İstemci
- DNS adı
- Yük dengeleyici · L4 TCP
- Cluster
- Yönetici
oc · kubectl · CI/CD
- Node'lar
kubelet · Ignition isteği
- Uygulama kullanıcısı
tarayıcı
- api.ocp.lab.example.com
- api-int.ocp.lab.example.com
(yalnızca iç)
- *.apps.ocp.lab.example.com
(joker kayıt)
- API yük dengeleyici
6443 iç + dış
22623 yalnız iç
sağlık: /readyz
- Ingress yük dengeleyici
443 · 80
- Control plane ×3
kube-apiserver :6443
machine config :22623
- Bootstrap · yalnız kurulumda
- Router Pod'ları
(worker; compact'ta CP)
- 22623: Ignition içeriği sertifika taşır; dışarı açılmaz.
- Console ve OAuth birer Route: *.apps yoksa Console açılmaz.

**Ana mesaj:** Dış istemciye yalnızca 6443 açılır; 22623 (machine config server) cluster dışına hiç açılmaz.

::: notes
Süre: 5 dk.
Bu diyagramı tahtaya da çizin. Soldan sağa: istemci, DNS adı, yük dengeleyici, cluster.
Birinci şerit: yönetici oc veya CI/CD ile api adına gider; API yük dengeleyicinin 6443 portundan control plane'e ulaşır. Kurulum sırasında bootstrap da bu havuzdadır, kurulum bitince havuzdan çıkarılır; ince kesikli ok onu gösteriyor.
İkinci şerit: node'lar ve kubelet api-int adını kullanır; aynı yük dengeleyicinin iç yüzü; hem 6443 hem 22623. Neden api-int ayrı? İç ve dış trafiği ayırmak için. Dış istemcilere yalnızca 6443 açarsınız; 22623 hiçbir zaman cluster dışına açılmaz, çünkü Ignition içeriği sertifikaları ve yapılandırmayı taşır. Bulutta api ve api-int ayrı yük dengeleyicilere gidebilir; veri merkezinde aynı yük dengeleyicinin iki yüzü olabilir.
Üçüncü şerit: *.apps joker kaydı, Ingress yük dengeleyicinin 443 ve 80 portlarına gider; hedef router Pod'larının çalıştığı node'lar; compact cluster'da control plane node'ları. Web Console ve OAuth birer Route'tur: API cevap veriyor ama Console açılmıyorsa ilk şüpheli *.apps tarafıdır.
Soru: Kurulum hiç ilerlemiyor, control plane node'ları bootstrap'ı bulamıyor. İlk neye bakarsınız?
:::

## 29. Kendi altyapınızda zorunlu DNS kayıtları
<!-- type: table -->

*Her kaydın soneki .ocp.lab.example.com; IP'ler örnektir.*

- Kayıt
- Tür
- Örnek IP
- Çözüm
- Not
- api
- A + PTR
- API yük dengeleyici
- İç ve dış çözülmeli
- api-int
- API LB (iç yüz)
- Bütün node'lar çözmeli
- *.apps
- A (joker)
- Ingress LB
- Router node'ları
- bootstrap
- Bootstrap
- Yalnız kurulumda
- cp0 … cp2
- ….10 – 12
- Control plane
- Her node için
- w0 … wN
- ….20 …
- Compute

**Ana mesaj:** PTR kayıtları CSR'ların doğru adla oluşması için gerekir; etcd SRV kaydı 4.4'ten beri gerekmez.

::: notes
Süre: 3 dk.
Kendi altyapınızda yani UPI ve platform none için zorunlu kayıtlar. Hepsinin sonuna .ocp.lab.example.com eklenir. IP adresleri M18 planındaki örneklerdir; kendi ortamınızda farklıdır.
api ve api-int aynı yük dengeleyiciye çözülür; api iç ve dış istemcilerce, api-int bütün node'larca çözülebilmelidir. *.apps tek bir joker kayıt, Ingress yük dengeleyiciye. Bootstrap yalnızca kurulumda. Her control plane ve compute node'u için A ve PTR.
PTR, yani ters DNS kayıtları, node'ların kendi host adlarını öğrenmesi ve sertifika imzalama isteklerinin doğru adla oluşması için gereklidir. Yanlış PTR, M18'deki bozuk helper challenge'ının ilk senaryosudur. Eski rehberlerde etcd için SRV kaydı görürseniz atlayın: 4.4'ten beri gerekmez.
Kurumsal bir DNS ekibinin kayıtları değişiklik talebiyle açtığını düşünün: bu liste tam olarak o talebin içeriğidir.
Soru: Ağ ekibine hangi kayıtları, kaç satır olarak talep edersiniz? 3 control plane ve 2 worker için sayın.
:::

## 30. Yük dengeleyici havuzları ve portlar
<!-- type: table -->

- Havuz
- Port
- Hedef
- Yüz
- Sağlık
- API
- Bootstrap + control plane
- İç + dış
- /readyz
- Machine config
- Yalnız iç
- —
- Ingress HTTPS
- Router çalışan node'lar
- Ingress HTTP
- Sağlık örneği: 5-10 sn'de bir yoklama, 2 başarıda sağlıklı, 3 başarısızlıkta sağlıksız.
- Ingress: bağlantı tabanlı kalıcılık önerilir; compact'ta hedef control plane node'ları.
- HAProxy'de SELinux kapatılmaz: setsebool -P haproxy_connect_any=1 (M18).
- Yük dengeleyici bir RHEL sunucusundaysa o sunucu için de RHEL aboneliği gerekir.

**Ana mesaj:** Katman 4 (TCP), durumsuz, oturum kalıcılığı yok; bootstrap kurulum bitince havuzdan çıkar.

::: notes
Süre: 3 dk.
Dört havuz. API havuzu 6443, bootstrap ve control plane hedefli, iç ve dış yüzlü, sağlık kontrolü /readyz. Machine config havuzu 22623, yine bootstrap ve control plane, yalnızca iç. Ingress iki havuz: 443 ve 80, router Pod'larının çalıştığı node'lar.
Hepsi katman 4, yani TCP: durumsuz, oturum kalıcılığı yok. Ingress için bağlantı tabanlı kalıcılık önerilir. Compact cluster'da router'lar control plane node'larında çalıştığı için hedef onlardır.
Belgedeki sağlık kontrolü örneği: beş ile on saniyede bir yoklama, iki başarılı yoklamada sağlıklı, üç başarısızda sağlıksız. Bootstrap, kurulum bitince API havuzundan çıkarılır.
HAProxy örneğinde SELinux kapatılmaz; HAProxy'nin bu portlara bağlanabilmesi için setsebool -P haproxy_connect_any=1 kullanılır. Bu M18'de. Yük dengeleyici bir RHEL sunucusunda çalışıyorsa o sunucu için ayrıca RHEL aboneliği gerekir.
Soru: 22623'ü yanlışlıkla dış yüze açan bir yük dengeleyici yapılandırması neden güvenlik sorunudur?
:::

## 31. VIP mi, harici yük dengeleyici mi?
<!-- type: compare -->

*platform: none + SNO'da yük dengeleyici gerekmez; diğer none kurulumlarda LB ve DNS zorunludur.*

- V1 · yerleşik VIP
- Nasıl
- apiVIPs ve ingressVIPs cluster içinde taşınır
- DNS
- api ve *.apps, VIP adreslerine çözülür
- Koşul
- platform: baremetal; VIP'ler machineNetwork içinde
- Kursta
- M18'de fark dosyası ve anlatım
- V2 · kullanıcının yönettiği LB
- HAProxy gibi harici LB bütün havuzları taşır
- api, api-int, *.apps yük dengeleyiciye çözülür
- platform: none, ya da baremetal + loadBalancer UserManaged
- M18 ana lab: helper'daki HAProxy
- vs

**Ana mesaj:** Tekil apiVIP ve ingressVIP 4.21'den beri kullanımdan kaldırıldı: apiVIPs, ingressVIPs yazın.

::: notes
Süre: 3 dk.
İki ağ varyantı. V1: platform baremetal ile cluster, apiVIPs ve ingressVIPs adreslerini kendi içinde, yerleşik keepalived ile taşır; harici yük dengeleyici gerekmez. VIP'ler machineNetwork içinde olmalı. DNS'te api ve *.apps VIP'lere çözülür.
V2: kullanıcının yönettiği yük dengeleyici. platform none ya da platform baremetal artı loadBalancer.type UserManaged; varsayılan değer OpenShiftManagedDefault. platform none'da harici yük dengeleyici ve DNS zorunludur; tek istisna platform none ile SNO: orada yük dengeleyici gerekmez.
Uyarı: tekil apiVIP ve ingressVIP alanları 4.21'den beri kullanımdan kaldırıldı; 4.22 ve 5.0'da çoğul biçimi kullanın. Eski blog yazılarındaki örnekler tekil biçimi gösterebilir.
Soru: Kurumun mevcut bir yük dengeleyicisi ve DNS ekibi var. Hangi varyantı seçersiniz?
:::

## 32. Demo: OpenShift Local'da adlar, DNS'te değil /etc/hosts'ta
<!-- type: diagram -->

- bash · crc-host · örnek çıktı
- dig +short api.crc.testing
- (boş)
- getent hosts api.crc.testing
- 127.0.0.1       api.crc.testing
- curl -sk https://api.crc.testing:6443/readyz
- ok
- ss -tlnp | grep -E ":(6443|443|80)"
- 127.0.0.1:6443 · *:443 · *:80
- dig: DNS'e sorar
- Boş döner: DNS sunucusu yok
- getent: /etc/hosts okur
- Adlar 127.0.0.1'e yazılı
- /readyz
- Yük dengeleyicinin sağlık yolu
- /etc/hosts joker kayıt bilmez: her Route ayrı satırdır. Gerçek cluster'da tek *.apps kaydı yeter. api-int ve 22623 burada görünmez: LAB-16-04.

**Ana mesaj:** Gerçek cluster'da dig ve getent aynı yanıtı vermeli; vermiyorsa DNS kaydı eksiktir.

::: notes
Süre: 8 dk.
Demo B; tahtada D2 çizili olsun. Eğitmenin OpenShift Local'ı çalışıyor olmalı.
Bir: dig +short api.crc.testing. Boş çıktı: 'DNS'e sordum, kimse bilmiyor.' İki: getent hosts, sistemin çözümleyicisine sorar; 127.0.0.1 döner, çünkü ad /etc/hosts'ta. Üç: grep ile /etc/hosts'ta her Route'un ayrı bir satırı olduğunu gösterin: gerçek cluster'da bunun yerine tek bir joker kayıt var, /etc/hosts joker bilmez. Dört: ss ile host'ta kimin dinlediğini gösterin: API sunucusu host'ta çalışmıyor, host'ta bir yönlendirici var; 6443 yalnızca 127.0.0.1'de, 443 ve 80 bütün arayüzlerde; bulutta bunları güvenlik duvarı korur. Gerçek cluster'da bu kutunun adı yük dengeleyici. Beş: curl ile /readyz: ok. Yük dengeleyici bir control plane node'unun sağlıklı olup olmadığına tam olarak bu yola bakarak karar verir.
Ekrandaki çıktılar örnek; VM provasında gözlenecek. Kapanış: api-int ve 22623 burada yok gibi görünüyor; nerede olduklarını LAB-16-04'te bulacaksınız.
Soru: dig boş döndü ama oc login çalışıyor. Bu bir hata mı?
:::

## 33. Karar matrisi ve ADR: tartıyı görünür kılın
<!-- type: diagram -->

- Karar matrisi · örnek ölçütler ve ağırlıklar
- Ölçüt (ağırlık)
- Agent
- Assisted
- UPI
- Bağlantısız çalışma · 30
- puan + gerekçe
- Ekip becerisi · 20
- Otomasyon · 20
- İşletim yükü · 15
- Destek durumu · 15
- ADR · dört başlık
- Bağlam
- Hangi kısıtlar vardı?
- Seçenekler
- Neler değerlendirildi, neler reddedildi?
- Karar
- Ne seçildi ve neden?
- Sonuçlar
- Kabul edilen risk, yeniden bakma koşulu

**Ana mesaj:** Önce kısıt, sonra araç: ağırlıklar toplamı 100, her hücrede puan ve gerekçe.

::: notes
Süre: 4 dk.
Karar ağacı bir başlangıç noktasıdır; gerçek kararda destek durumu, kurumun güvenlik kuralları, ekibin becerisi ve bütçe birlikte tartılır. Bu tartıyı görünür kılmanın yolu iki araç.
Solda karar matrisi: seçenekleri satırlara, ölçütleri sütunlara yazarsınız; slayttaki satır ve sütun düzeni bir örnek, sizinki farklı olabilir. Her ölçüte ağırlık vermek 'her şey önemli' tuzağından kurtarır. Ağırlıkların toplamı 100 olsun, her hücreye puan ve gerekçe koyun.
Sağda ADR, yani mimari karar kaydı. Dört başlık yeterli: bağlam, seçenekler, karar, sonuçlar. İyi bir ADR altı ay sonra 'neden böyle yapmışız?' sorusunu yanıtlar. Reddedilen seçenek ve kabul edilen risk olmadan ADR eksiktir.
Şablonlar labs/files/lab-16-01 altında: decision-matrix.md ve adr-template.md.
Soru: Ağırlıkları kim belirlemeli: mimar mı, müşteri mi, ikisi birlikte mi?
:::

## 34. Kursun ortam merdiveni de bir ADR'dir
<!-- type: ladder -->

*Kısıtlar: küçük bilgisayar (8 GB RAM), bulut bütçesi varsayılan sıfır, iç içe sanallaştırma desteksiz.*

- ENV-00
- Developer Sandbox
- Ücretsiz, bulutta. cluster-admin yok: Blok B lablarının hiçbiri burada yapılamaz.
- ENV-01 · deneysel
- OpenShift Local
- Tek GCP VM'de, iç içe sanallaştırma: desteklenmiyor. Kursun ana prova ortamı.
- Planlı oturum
- Çok node ortamlar
- M17 ve M18: yalnızca planlı oturumlarda, sahibin bütçe onayıyla.

**Ana mesaj:** ADR-0001 öneri durumunda; LAB-16-01'in ilk senaryosu bu kararı yeniden tartışır.

::: notes
Süre: 3 dk.
Kursun ortamları da bir ADR ile seçildi; ortam stratejisi taslağı, ADR-0001, henüz öneri durumunda. Kısıtlar: sahibin bilgisayarı küçük, 8 GB RAM; bulut bütçesi varsayılan olarak sıfır; Red Hat ürünlerinin iç içe sanallaştırmada desteklenmemesi.
Sonuç bir ortam merdiveni. Birinci basamak ücretsiz Developer Sandbox, ama cluster-admin yok. İkinci basamak tek GCP VM'de OpenShift Local: deneysel, desteklenmiyor. Üçüncü basamak çok node'lu ortamlar, yalnızca planlı oturumlarda. Blok B ikinci basamağı inceler.
Bu bir vaka: LAB-16-01'in birinci senaryosu sizden bu kararı yeniden tartışmanızı ister. Kararı hangi koşulda yeniden açardınız?
Soru: Bütçe sıfır değil de küçük bir miktar olsaydı merdivenin hangi basamağı değişirdi?
:::

## 35. Vaka: Marmara Gıda, üç ihtiyaç, üç karar
<!-- type: cards -->

*Altı kişilik BT ekibi: VMware deneyimi var, Kubernetes deneyimi az.*

- Merkez veri merkezi
- Altı sunucu (BMC var). DNS değişiklik talebiyle açılır. Üretim ağı internete çıkamaz; yalnız vekil var.

Soru: yöntem, topoloji, hangi DNS kayıtları?
- Üç fabrika
- Her fabrikada tek güçlü sunucu. Bakım personeli BT bilmiyor.

Soru: hangi topoloji? HA yokluğunun riski nedir?
- Geliştiriciler
- Beş geliştirici dizüstünde OpenShift'e yakın bir ortam istiyor.

Soru: ne önerirsiniz, sınırları neler?

**Ana mesaj:** Sorular: yöntem, topoloji, DNS talebi ve hangi kararların birinci gün kararı olduğu.

::: notes
Süre: 4 dk.
Kurgusal şirket: Marmara Gıda. Altı kişilik BT ekibi, VMware deneyimi var, Kubernetes deneyimi az. Üç ihtiyaç.
Birinci: merkez veri merkezi; altı fiziksel sunucu, BMC'ler var; DNS'i ağ ekibi yönetiyor ve her kayıt bir değişiklik talebiyle açılıyor; güvenlik ekibi üretim ağındaki sunucuların internete çıkmasına izin vermiyor, yalnızca bir vekil üzerinden belirli adreslere çıkış var. İkinci: üç fabrika; her birinde tek güçlü sunucu, bakım personeli BT bilmiyor. Üçüncü: beş geliştirici dizüstü bilgisayarlarında OpenShift'e yakın bir ortam istiyor.
Sorular: merkez için yöntem ve topoloji; ağ ekibinden hangi DNS kayıtları; fabrikalar için hangi topoloji ve yüksek erişilebilirlik olmamasının riski; geliştiriciler için ne ve sınırları; hangileri birinci gün kararı.
Model yaklaşım özeti: merkezde Agent-based Installer, mirror registry ile; altı sunucuyla 3 control plane artı 3 worker; ağ ekibinden api, api-int, *.apps ve her node için A ve PTR; ya iki VIP ya da mevcut yük dengeleyici. Fabrikalarda SNO, aynı dosya kalıbından üretilmiş ISO'larla. Geliştiricilere OpenShift Local, üretim değil. Ayrıntı instructor/challenge-solutions.md'de.
Soru: Fabrikalardaki tek sunucunun arızalanma riskini nasıl azaltırdınız?
:::

## 36. LAB-16-01 — Kurulum Yöntemi Karar Matrisi ve ADR
<!-- type: lab -->

- LAB-16-01
- Kurulum Yöntemi Karar Matrisi ve ADR
- Süre
- 60 dk
- Ortam
- Kâğıt / tarayıcı
- Yetki
- Gerekmez
- Tür
- Rehberli karar çalışması
- Bu labda
- Üç senaryodan kısıtları çıkarın
- Karar ağacıyla aday yöntemleri bulun
- Karar matrisini doldurun: en az dört seçenek, ağırlıklar 100
- Senaryo 2 için ADR yazın
- Kendi kendinize kontrol: fiyat ve sır yok
- Başarı ölçütü: Matriste ağırlıklar toplamı 100, ADR'de reddedilen seçenek, kabul edilen risk ve yeniden açma koşulu var.

**Ana mesaj:** Matriste ağırlıklar toplamı 100, ADR'de reddedilen seçenek, kabul edilen risk ve yeniden açma koşulu var.

::: notes
Süre: 60 dk lab, 2-3 kişilik gruplar.
Lab dosyası: labs/LAB-16-01-installation-method-decision-adr.md; şablonlar labs/files/lab-16-01/.
Dağılım: kısıtlar 10 dakika, karar ağacı 10, matris 20, ADR 15, kontrol 5. Her grup ikinci senaryoyu tam yapar. Son 10 dakikada iki grubun kararını ikişer dakikada sunmasını isteyin.
İlk senaryo kursun kendi ortam kararı; üçüncüsü sorulara göre hafif tutulur. Hiçbir dosyada fiyat, hesap bilgisi veya sır olmasın.
Eğitmen notu: 'önce kısıt, sonra araç' cümlesini tekrarlayın; öğrenciler genelde aracı seçip kısıtı sonradan uydurur.
Soru: Matriste hangi ölçüte en çok ağırlık verdiniz, neden?
:::

## 37. OpenShift Local: kurulum değil, hazır görüntü
<!-- type: diagram -->

- RED HAT TARAFI · bir kez, önceden
- openshift-install
- tek node, bootstrap-in-place
- Tek node'lu VM
- cluster kurulmuş
- Disk + meta veri
- crc-bundle-info.json
- Bundle
- .crcbundle dosyası
- SİZİN MAKİNENİZ · her seferinde
- Hazır cluster
- tek node, dakikalar
- Uyarlama
- sertifika, pull secret, parola
- crc start
- diskten VM açar
- crc setup
- host hazırlar, bundle indirir
- Bundle içindeki crc-bundle-info.json hangi installer ve snc sürümüyle üretildiğini yazar.

**Ana mesaj:** crc start dakikalar sürer; gerçek kurulum saatler sürer, çünkü bootstrap çalışır.

::: notes
Süre: 3 dk.
Asıl önemli nokta: OpenShift Local bir kurulum değildir. Üstteki kırmızı şerit Red Hat'in bir kez, önceden yaptığı iş: OpenShift'i openshift-install ile tek node'lu bir VM'e kurar, tek node'da kendi üzerinde bootstrap yaparak, bu VM'in diskini ve meta verisini bir bundle dosyasına paketler. Bundle'ın içindeki crc-bundle-info.json dosyası hangi openshift-install sürümüyle ve hangi snc, yani single node cluster betik sürümüyle üretildiğini yazar.
Alttaki turkuaz şerit sizin makinenizde olan: crc setup host'u hazırlar ve bundle'ı indirir; crc start bu disk görüntüsünden bir VM açar, cluster'ı sizin makinenize uyarlar: sertifikaları gerekirse yeniler, pull secret'ınızı yerleştirir, kullanıcı parolalarını ayarlar.
Bu yüzden 5.2'deki bootstrap akışı sizin makinenizde çalışmaz. crc start dakikalar sürer, gerçek kurulum saatler.
Soru: Bootstrap'ı hiç görmeden bir kurulumu öğrenmek mümkün mü? OpenShift Local'ın bize öğretmediği şey ne?
:::

## 38. Dört yanılgı, dört gerçek
<!-- type: table -->

- Yanılgı
- Gerçek
- "OpenShift Local küçük bir SNO'dur."
- SNO installer ile kurulur, yükseltilir, desteklenir. OpenShift Local hazır görüntüdür; üretimde desteklenmez.
- "Kurulumu OpenShift Local'da öğrenirim."
- Bootstrap ve Ignition görünmez; kurulumun sonucunu incelersiniz. Kurulum M17 ve M18'de.
- "crc güncellenince cluster da güncellenir."
- Yükseltme yolu yok: yeni sürüm = instance'ı silip yenisini oluşturmak.
- "Bulut VM'inde desteklenir."
- Resmî belge iç içe sanallaştırmayı desteklemez; kursun ENV-01 ortamı deneysel bir tercihtir.
- Bulut VM'inde iç içe sanallaştırma: kursun ENV-01 ortamı bu yüzden "deneysel, desteklenmiyor" etiketlidir.
- Üretimde kullanmayın: ücretsizdir ama yalnızca yerel geliştirme, deneme ve test içindir.

**Ana mesaj:** OpenShift Local'da kurulumun sonucunu incelersiniz, kurulumu değil.

::: notes
Süre: 3 dk.
Yanılgı tablosunu sınıfla birlikte okuyun; her satırda önce yanılgıyı bir öğrenciye okutun, sonra gerçeği siz söyleyin.
Birincisi: SNO ve OpenShift Local ikisi de tek node, ama SNO kurulum programıyla sizin donanımınıza kurulur, yükseltilebilir ve desteklenen bir topolojidir. İkincisi: kurulum sırasını, bootstrap'ı, Ignition'ı OpenShift Local'da göremezsiniz. Üçüncüsü: yükseltme yolu yok, resmî yükseltme prosedürü instance'ı silip yenisini oluşturmak. Dördüncüsü: bulut VM'inde iç içe sanallaştırma desteklenmez; kursun GCP ortamı bilinçli bir deneysel tercihtir.
Soru: Hangi yanılgıya siz de düşmüştünüz?
:::

## 39. Üç iç içe katman: L0 ⊃ L1 ⊃ L2
<!-- type: diagram -->

- L0 · Google'ın fiziksel sunucusu (görünmez)
- L1 · crc-host: GCP VM · RHEL 10.3 · n2-standard-8
- crc programı
- ~/.local/bin/crc → crc-2.65.0
- crc daemon
- kullanıcı servisi, user-mode ağ
- libvirt + KVM
- VM'i çalıştırır
- ~/.crc/cache
- bundle: crc_libvirt_5.0.0
- L2 · CRC VM · RHCOS
- Tek node
- control plane + worker
- etcd ×1 · kube-apiserver
- router · registry
- Operator'lar (izleme varsayılan kapalı)
- L0 · siz ne yönetirsiniz?
- Siz hiçbir şey yönetmezsiniz
- L1 · siz ne yönetirsiniz?
- Paketler, kullanıcı, crc setup, crc config
- L2 · siz ne yönetirsiniz?
- oc ile cluster nesneleri; crc start, stop, delete

**Ana mesaj:** İçine bir de OpenShift Virtualization VM'i koymak üç kat iç içe olur: çalışmaz.

::: notes
Süre: 3 dk.
Üç iç içe katman. L0 Google'ın fiziksel sunucusu, siz görmezsiniz ve hiçbir şey yönetmezsiniz. L1 kursun crc-host adlı GCP VM'i: RHEL 10.3, n2-standard-8, iç içe sanallaştırma açık; içinde crc programı, crc daemon kullanıcı servisi, libvirt ve KVM, ve ~/.crc/cache altında bundle. Siz L1'de paketleri, kullanıcıyı, crc setup ve crc config'i yönetirsiniz. L2, libvirt'te crc adlı domain olan CRC VM'i; içinde RHCOS ve tek node'lu OpenShift; buraya oc ile cluster nesneleriyle dokunursunuz.
Kendi bilgisayarında çalışan öğrencide L0 ve L1 aynı fiziksel makine olur; iç içe sanallaştırma sorunu olmaz.
Uyarı: OpenShift Local'ın resmî belgesi iç içe sanallaştırmayı desteklemez; ENV-01 bu yüzden deneysel, desteklenmiyor. Bu katmanın içine bir de OpenShift Virtualization VM'i koymak üç kat iç içe olur ve bu ortamda çalışmaz.
Soru: crc start'ın yavaş olmasından hangi katman sorumlu olabilir?
:::

## 40. OpenShift Local, SNO ve HA cluster
<!-- type: table -->

- OpenShift Local
- SNO
- HA (3+N)
- Nasıl oluşur
- Hazır görüntü (crc start)
- Kurulum programı
- Node · etcd
- 1 VM · 1 üye
- 1 · 1 üye
- 3 CP + N · 3 üye
- Yüksek erişilebilirlik
- Yok
- Var
- Yükseltme
- Yok: sil ve yeniden oluştur
- Desteklenir
- Adlar ve DNS
- Sabit crc.testing, /etc/hosts
- Kendi alan adınız, DNS
- Alan adı, DNS, LB veya VIP
- Node eklemek
- Worker eklenebilir
- Destek
- Yalnız yerel geliştirme
- Desteklenen topoloji

**Ana mesaj:** LAB-16-05 OpenShift Local sütununu kendi cluster'ınızdan kanıtla doldurmanızı ister.

::: notes
Süre: 4 dk.
Üç sütun, yedi satır. OpenShift Local önceden kurulmuş bir görüntü; SNO ve HA kurulum programıyla oluşur.
Node ve etcd: OpenShift Local ve SNO tek node, tek etcd üyesi; HA'da üç control plane ve üç üye, bir üye kaybını tolere eder. Yüksek erişilebilirlik: yalnızca HA'da. Yükseltme: OpenShift Local'da yok, yeni sürüm demek sil ve yeniden oluştur; SNO ve HA'da desteklenir. Adlar: OpenShift Local'da sabit crc.testing ve host'un /etc/hosts dosyası; diğerlerinde sizin alan adınız, gerçek DNS, ve HA'da yük dengeleyici veya VIP. Node eklemek: OpenShift Local'da yok; SNO'ya worker eklenebilir, 4.11'den itibaren.
Cluster izleme de farklı: OpenShift Local'da varsayılan kapalı, açılabilir ama sonradan kapatılamaz; diğerlerinde açık. Abonelik: OpenShift Local ücretsiz, Red Hat hesabı ve pull secret; diğerleri OpenShift aboneliği veya 60 günlük değerlendirme.
Soru: Bir ekip 'SNO'da denedik' diyor ama OpenShift Local kullanmış. Hangi sonuçları SNO'ya taşıyamazlar?
:::

## 41. crc-host oturumu: açılış ve kapanış sırası önemlidir
<!-- type: flow -->

*crc-host ücretlidir: makine, RHEL PAYG lisansı ve disk. Bu derste fiyat verilmez.*

- ENV-01 H.1
- 1 · VM'i başlat
- GCP VM açılır; SSH ile bağlanın.
- crc start · crc status
- 2 · Cluster'ı başlat
- crc start, sonra durumu kontrol edin.
- crc version
- 3 · Çalış
- Labları yapın; sürümü kontrol edin.
- crc stop
- 4 · Önce crc
- Önce cluster'ı durdurun.
- ENV-01 H.2
- 5 · Sonra VM
- VM'i durdurun; TERMINATED görün.

**Ana mesaj:** CRC VM'ini durdurmadan host'u kapatmak cluster'ı bozabilir.

::: notes
Süre: 2 dk.
Oturum düzeni: açılışta GCP VM'i başlatın, sonra crc start, crc status; kapanışta önce crc stop, sonra VM'i durdurun ve TERMINATED durumunu görün. Sıra önemli: CRC VM'ini durdurmadan host'u kapatmak cluster'ı bozabilir.
Maliyet: crc-host ücretlidir. VM çalıştığı her saat makine ve RHEL PAYG lisansı, durduğu her gün disk ücretlenir. Bu derste fiyat vermiyoruz; fiyatlar ENV-01 kılavuzunun maliyet bölümünde. Varsayılan bulut bütçesi sıfır; kendi bilgisayarında çalışanlar için bu bölüm geçerli değil.
Her çalışma sonunda crc stop ve VM'i durdurun. Bu bir alışkanlık olmalı: M17'de AWS'de aynı disiplin saatlik ücretlenen kaynaklarda yaşamsal.
Soru: Kapanış sırasını tersine çevirirsek, yani önce VM'i durdurup crc stop çalıştırmazsak ne olabilir?
:::

## 42. LAB-16-03 — OpenShift Local'ı Kurma ve Yapılandırma
<!-- type: lab -->

- LAB-16-03
- OpenShift Local'ı Kurma ve Yapılandırma
- Süre
- 75 dk · bekleme ~25
- Ortam
- ENV-01 · pull secret
- Yetki
- sudo + cluster-admin
- Tür
- Rehberli
- Bu labda
- Host'u resmî asgarilerle karşılaştırın
- Kurulu sürümleri görün
- crc config ile kaynakları ayarlayın
- crc setup --check-only ile ön kontroller
- crc start (bekleme: S7 anlatılır)
- kubeadmin ile girin; sürüm ve sağlık
- İsteğe bağlı: 4.22 ↔ 5.0 geçişi
- Başarı ölçütü: crc status iki satırda Running; oc whoami kube:admin; oc get clusterversion AVAILABLE=True.

**Ana mesaj:** crc status iki satırda Running; oc whoami kube:admin; oc get clusterversion AVAILABLE=True.

::: notes
Süre: 75 dk lab: adım 1-4 yaklaşık 30 dk, adım 5 crc start bekleme ~25 dk, adım 6 ~10 dk.
Lab dosyası: labs/LAB-16-03-openshift-local-install-configure.md. Pull secret gerekir; adım 1-4 pull secret olmadan çalışır.
Eğitmen notu: adım 7, yani sürüm geçişi, herkese yaptırılmaz; eğitmen demosu, kayıtlı kanıt veya ödev. crc start çalışırken sınıfla S7 slaytlarını anlatın: bundle, crc setup, crc config, ağ ve yaşam döngüsü.
Pull secret'ı kimse ekrana basmasın, ekran paylaşımında dosyanın içeriği görünmesin. crc config set memory 8192 gibi asgari altı bir değerin reddedilmesini bilerek deneyeceksiniz.
Soru: crc start'ın en az dört dakika sürmesinin nedeni nedir? Bu süre gerçek bir kurulumdan neden çok daha kısa?
:::

## 43. Bundle: sürümü ve sürücüyü adında taşıyan disk görüntüsü
<!-- type: stats -->

- 5,35
- GB · bundle 5.0.0
- OpenShift Local 2.65.0; libvirt sürücüsü, amd64.
- 6,33
- GB · bundle 4.22.14
- OpenShift Local 2.64.0; libvirt sürücüsü, amd64.
- 10,5
- GB · bellek asgarisi
- 10752 MiB; ayrıca 4 vCPU ve 35 GB disk (openshift preset).
- ~25
- GB · açılmış önbellek
- Bir sürümün ~/.crc/cache boyutu, kursun gerçek çalıştırmasında.
- Preset: openshift (bu kurs) · microshift · okd
- Varsayılan disk 31 GiB; kursta cpus 6, memory 24576, disk 80

**Ana mesaj:** crc setup bundle'ı indirir ve ~/.crc/cache altına açar; crc start oradan VM açar.

::: notes
Süre: 2 dk.
Bundle: crc setup etkin crc programının bundle'ını indirip ~/.crc/cache altına açar. Adı sürümü ve sanallaştırma sürücüsünü taşır: crc_libvirt_5.0.0_amd64.crcbundle 5,35 GB; 4.22 için crc_libvirt_4.22.14_amd64.crcbundle 6,33 GB. Kursun gerçek çalıştırmasında bir sürümün önbelleği açılmış hâliyle yaklaşık 25 GB tuttu; disk planı buna göre.
Preset: OpenShift Local üç ürün çalıştırabilir: openshift, microshift, okd. Bu kurs openshift preset'ini kullanır; asgarisi 4 vCPU, 10,5 GB yani 10752 MiB bellek, 35 GB disk; varsayılan disk boyutu 31 GiB. Kursun önerisi 6 vCPU, 24 GiB bellek ve 80 GiB disk.
Soru: Aynı makinede iki sürümün önbelleği kaç GB tutar? Disk planınıza yeter mi?
:::

## 44. crc setup: host'u hazırlayan ön kontroller (preflight)
<!-- type: cards -->

- İşlemci mimarisi
- Desteklenen mimari mi?
- Sanallaştırma ve KVM
- vmx veya svm var mı, /dev/kvm açık mı?
- libvirt
- Kurulu mu, servisi çalışıyor mu?
- libvirt grubu
- Kullanıcı grupta mı?
- crc daemon
- Kullanıcı servisi kurulu mu?
- vsock
- Ağ yapılandırması tamam mı?

**Ana mesaj:** crc setup --check-only hiçbir şeyi değiştirmez; M18'de helper için aynı mantık: önce ön kontrol.

::: notes
Süre: 3 dk.
crc setup host'u hazırlar ve ön kontrolleri, yani preflight'ı çalıştırır: işlemci mimarisi, sanallaştırma ve KVM, libvirt kurulumu ve servisi, kullanıcının libvirt grubunda olması, crc daemon kullanıcı servisi, vsock yapılandırması; ardından bundle'ı indirir. crc setup --check-only hiçbir şeyi değiştirmeden yalnızca kontrolleri çalıştırır.
Bu liste gerçek bir kurulumdaki ön kontrol disiplininin küçük bir örneğidir: M18'de helper sunucusu için aynı mantıkla bir ön kontrol betiği çalıştıracaksınız. Önce kontrol, sonra değişiklik.
Sık hata: libvirt grubu hatası. Grup üyeliği bu oturumda etkin değildir; çıkıp yeniden bağlanın.
Soru: Kurulumdan önce kontrol etmeyi neden bir alışkanlık yapmalıyız?
:::

## 45. crc config: kursta kullanılan anahtarlar
<!-- type: table -->

- Anahtar
- Anlamı
- Kursta
- preset
- Çalıştırılacak ürün
- openshift
- cpus
- CRC VM'inin vCPU sayısı; asgarinin altına inemez
- memory
- MiB cinsinden bellek; asgari 10752
- disk-size
- GiB cinsinden disk; varsayılan ve asgari 31
- pull-secret-file
- Pull secret dosyasının yolu
- ~/pull-secret.txt, mod 600
- enable-cluster-monitoring
- İzlemeyi açar; sonradan kapatılamaz
- false (varsayılan)
- network-mode
- user (varsayılan) veya system
- user

**Ana mesaj:** cpus ve memory çalışan instance'a hemen uygulanmaz: crc stop ve crc start gerekir.

::: notes
Süre: 3 dk.
Ayarlar ~/.crc/crc.json dosyasında tutulur. Okumak için crc config get, yazmak için crc config set, hepsini görmek için crc config view; bütün anahtarlar crc config --help'te.
Kursta: preset openshift; cpus 6; memory 24576 MiB; disk-size 80; pull-secret-file ~/pull-secret.txt, dosya modu 600. enable-cluster-monitoring varsayılan false; açılırsa sonradan kapatılamaz. network-mode varsayılan user. Telemetri izni kursta no, şifre sabitleme anahtarları kullanılmaz.
İpucu: crc config set memory 8192 gibi asgarinin altında bir değer vermeye çalışmak, crc'nin ayarı reddetmesiyle sonuçlanır. Bu LAB-16-03'te bilerek denenir: ayar doğrulaması sizi kötü bir başlangıçtan korur.
cpus ve memory gibi ayarlar çalışan bir instance'a hemen uygulanmaz.
Soru: izlemeyi neden varsayılan kapalı bırakıyoruz, açtığımızda ne kaybederiz?
:::

## 46. Mac'ten OpenShift Local'a: yalnızca SSH tüneli
<!-- type: diagram -->

- Mac (sizin bilgisayarınız)
- Tarayıcı
SOCKS proxy, uzak DNS
- oc
HTTPS_PROXY socks5h
- ssh -D 1080
tünel
- 6443, 443 ve 80 internete açılmaz.
- crc-host (GCP VM)
- sshd :22
- /etc/hosts
- 127.0.0.1 api.crc.testing
- 127.0.0.1 console-…
- 127.0.0.1 oauth-…
- her Route ayrı satır
- crc daemon yönlendirmesi
127.0.0.1:6443 · :2222
*:443 · *:80
- CRC VM
- kube-apiserver :6443
- router :443 · :80
- tek node, RHCOS
- yalnız 22

**Ana mesaj:** Ad çözümü VM'de olur (socks5h); uygulamaları internetten ayıran şey bulut güvenlik duvarıdır.

::: notes
Süre: 4 dk.
OpenShift Local 2.65.0'da varsayılan ağ kipi user. Bu kipte CRC VM'inin ağ yığını crc daemon kullanıcı servisinin içinde çalışır. crc start, VM açılırken host'ta port yönlendirmeleri kurar: API'nin 6443'ü ve VM'e SSH portu 2222 yalnızca 127.0.0.1'de, uygulama portları 443 ve 80 host'un bütün arayüzlerinde dinlenir. Adlar host'un /etc/hosts dosyasına 127.0.0.1 olarak yazılır; gerçek bir DNS sunucusu yoktur.
Mac'ten erişim: kursun GCP ortamında 6443, 443 veya 80 internete açılmaz. Yalnızca SSH 22 üzerinden açılan SOCKS tüneliyle erişilir; tarayıcı ve oc proxy'yi kullanır, ad çözümü VM'de olur, bu yüzden socks5h. Kurulum ENV-01 G.2-G.5'te.
Üç ders: adlar sabit, crc.testing ve apps-crc.testing; dikkat, apps nokta değil tire ile. Joker kayıt yok. dig ile getent farklı.
Uyarı: OpenShift Local'ın resmî uzak sunucu prosedürü yalnızca yerel ağ içindir. Host 443 ve 80'i bütün arayüzlerde dinlediği için uygulamalarınızı internetten ayıran şey bulut güvenlik duvarıdır; bu portlar için kural açmayın.
Soru: GCP güvenlik duvarında 443 için bir kural açmak neden kabul edilemez?
:::

## 47. Sürüm geçişi 4.22 ↔ 5.0: sil ve yeniden oluştur
<!-- type: chevrons -->

*Bir makinede tek instance bulunur; her crc sürümü tek bir OpenShift sürümü paketler.*

- crc stop
- Instance durur
- crc delete -f
- Instance silinir; önbellek kalır
- Bağı çevirin
- crc → diğer sürüm
- crc setup
- Yeni sürümün ön kontrolleri
- crc start
- Yeni cluster açılır
- Ayarlar korunur: cpus, memory, disk-size, pull-secret-file.
- Bundle önbelleği silinmez: geri dönüşte yeniden indirilmez.
- Sertifika ve token yeni: yeniden oc login yapın.

**Ana mesaj:** LAB-16-03 adım 7 isteğe bağlıdır; geçiş süresi büyük ölçüde crc start'tır.

::: notes
Süre: 3 dk.
Her OpenShift Local sürümü tek bir OpenShift sürümü paketler ve bir makinede aynı anda yalnızca bir instance bulunur. Kursun düzeni: iki crc programı, ~/.local/bin/crc-2.65.0 ve crc-2.64.0 adlarıyla; ~/.local/bin/crc sembolik bağı etkin olanı gösterir.
Geçiş, resmî yükseltme prosedürünün adımlarıyla: crc stop, crc delete -f, crc bağını diğer sürüme çevirmek, crc setup, crc start. crc delete instance'ı içindeki her şeyle siler ama bundle önbelleğine dokunmaz; geri dönüşte bundle yeniden indirilmez. cpus, memory, disk-size ve pull-secret-file ayarları korunur. Yeni cluster'ın sertifikaları ve kullanıcı token'ları farklıdır; yeniden oc login gerekir.
Dikkat: crc delete geri alınamaz. Saklamak istediğiniz YAML dosyalarını önce oc get ile dışarı alın.
Süre notu: crc start iç içe sanallaştırmada dizüstündekinden uzun sürer; ölçümü field-notes'a yazın.
Soru: Hatalı sürümde çalışmamak için her oturumun başında hangi komutu çalıştırırsınız? (crc version)
:::

## 48. crc komutları: ne yapar, ne kalır?
<!-- type: table -->

- Komut
- Ne yapar
- Ne kalır
- crc start
- Yoksa oluşturur, varsa başlatır; gerekirse sertifikayı yeniler
- —
- crc stop
- CRC VM'ini düzgünce kapatır
- Instance ve veriler
- crc status
- VM ve OpenShift durumu, bellek ve disk
- crc delete -f
- Instance'ı onay sormadan siler
- Bundle önbelleği, ayarlar
- crc delete --clear-cache
- Instance ve bütün bundle önbelleğini siler
- Yalnız ayarlar
- crc cleanup
- YIKICI: setup'ı geri alır ve instance'ı da siler
- Programlar, ayarlar, önbellek
- crc console --credentials
- kubeadmin ve developer parolasını gösterir
- Çıktı sırdır

**Ana mesaj:** crc cleanup instance'ı da siler; credentials çıktısını ekran paylaşımında göstermeyin.

::: notes
Süre: 3 dk.
Komut tablosu. crc start: instance yoksa oluşturur, varsa başlatır; gerekirse sertifikaları yeniler, 5 dakikaya kadar ek süre. Port yönlendirmelerini ve /etc/hosts satırlarını VM açılırken kurar; VM zaten çalışıyorsa 'already running' deyip erken döner ve bunlara dokunmaz. crc stop düzgünce kapatır; instance ve veriler kalır. crc status bilgiyi crc daemon'dan alır; daemon çalışmıyorsa crc setup yapılmamış gibi bir ileti verir.
crc delete -f onay sormadan siler, bundle önbelleği ve ayarlar kalır. crc delete --clear-cache önbelleği de siler.
crc cleanup yıkıcıdır: crc setup'ın host'ta yaptığı değişiklikleri geri alır ve instance'ı da siler: CRC VM'i, ~/.crc/machines, libvirt depolama havuzu, /etc/hosts kayıtları, kullanıcı birimleri, anahtarlıktaki pull secret. Onu 'ayarları temizleyen zararsız komut' sanmayın.
Sertifika süresi: bundle sertifikaları sürümün yayınından 1 yıl sonra dolar; crc start gerektiğinde yeniler.
Soru: Instance'ı silmeden önce hangi dosyaları dışarı alırdınız?
:::

## 49. LAB-16-04 — OpenShift Local Anatomisi: Bundle, libvirt, DNS, kubeconfig
<!-- type: lab -->

- LAB-16-04
- OpenShift Local Anatomisi: Bundle, libvirt, DNS, kubeconfig
- Süre
- 50 dk
- Ortam
- ENV-01 · çalışan cluster
- Yetki
- sudo + cluster-admin
- Tür
- Rehberli, salt okunur
- Bu labda
- ~/.crc dosya düzeni; sır dosyalarını ayırt edin
- crc-bundle-info.json: sürüm, ad, installer sürümü
- libvirt'teki VM ve crc config karşılaştırması
- Adlar, portlar ve API yolu: dig, getent, ss, /readyz
- kubeconfig ve üç yönetici kimliği
- Başarı ölçütü: Çalışma sayfası dolu; sır dosyalarını adlarıyla biliyorsunuz, hiçbirini açmadınız; API yolunu bir cümleyle anlatabiliyorsunuz.

**Ana mesaj:** Çalışma sayfası dolu; sır dosyalarını adlarıyla biliyorsunuz, hiçbirini açmadınız; API yolunu bir cümleyle anlatabiliyorsunuz.

::: notes
Süre: 50 dk lab: adım 1 ~8 dk, adım 2 ~8, adım 3 ~10, adım 4 ~12, adım 5 ~8.
Lab dosyası: labs/LAB-16-04-openshift-local-anatomy.md. Adım 1 ve 2 pull secret olmadan çalışır; adım 3 ve sonrası çalışan instance ister. Bütün komutlar salt okunurdur.
Eğitmen notu: dördüncü adımı, yani dig, getent, ss ve /readyz'i birlikte yorumlayın. Sır taşıyan dosyaları adlarıyla öğrenin ama açmayın: kubeadmin-password, developer-password, SSH özel anahtarı, kubeconfig ve ~/.kube/config. Ekran paylaşımında hiçbir sır görünmesin.
Bu lab, S4'te çizdiğimiz api, api-int, *.apps düzeninin OpenShift Local'daki küçültülmüş hâlini eşlemenizi ister.
Soru: kubeadmin, developer ve system:admin kimliklerinin farkı nedir?
:::

## 50. Tek node, üç rol: control plane, worker ve etcd
<!-- type: diagram -->

- CRC VM · tek node · RHCOS · roller: control-plane, master, worker
- kubelet
- Statik Pod'lar · /etc/kubernetes/manifests
- etcd ×1
- kube-apiserver
- controller
manager
- scheduler
- Platform ve uygulama Pod'ları
- router
- registry
- Operator Pod'ları
- sizin uygulamanız
- etcd tek üyeli: çoğunluk 1, tolere edilen kayıp 0. Node veya VM kapanırsa cluster kapanır.
- oc debug node
- chroot /host ile node'un dosya sistemine bakın
- Salt okunur
- Node'da dosya değiştirme, paket kurma yok
- Değişiklik yolu
- MachineConfig nesneleri (M19)

**Ana mesaj:** Control plane bileşenleri statik Pod'dur: kubelet manifest dosyasından başlatır, API'ye sormaz.

::: notes
Süre: 3 dk.
OpenShift Local'ın tek node'u control plane, worker ve etcd rollerini birlikte taşır. oc get nodes tek satır gösterir; ROLES sütununda control-plane, master ve worker birlikte görünür.
Control plane bileşenleri, yani etcd, kube-apiserver, kube-controller-manager ve kube-scheduler, node'un /etc/kubernetes/manifests dizinindeki manifest dosyalarından kubelet tarafından başlatılan statik Pod'lardır. API sunucusu çökse bile kubelet onları yeniden başlatabilir. Bootstrap'ın kalıcı control plane'e devrettiği şey bunlardır.
Bunları görmek için node'a SSH ile girmek yerine oc debug node ile bir hata ayıklama Pod'u açar, chroot /host ile node'un dosya sistemine geçersiniz. Bu yol cluster-admin yetkisi ister ve RHCOS'u değiştirmez; yalnızca bakarsınız.
Uyarı: RHCOS'a RHEL gibi davranmayın. Node'da dosya değiştirmek, paket kurmak veya servis ayarlamak desteklenen yol değildir; node yapılandırması MachineConfig ile yapılır, M19'da. Bu modüldeki bütün node komutları salt okunurdur.
Soru: kube-apiserver Pod'unu silersek ne olur? (Çalıştırmadan tartışın.)
:::

## 51. Demo: statik Pod, tek etcd üyesi, platform None
<!-- type: diagram -->

- bash · oc · örnek çıktı, prova edilmedi
- oc get nodes
- crc  Ready  control-plane,master,worker
- oc debug node/crc -- chroot /host ls /etc/kubernetes/manifests
- etcd-pod.yaml  kube-apiserver-pod.yaml …
- etcdctl member list -w table
- yalnız bir satır: tek üye
- oc get infrastructure cluster -o jsonpath=…
- None
- Üç rol, bir makine
- ROLES sütunu
- Statik Pod'lar
- Kubelet dosyadan başlatır
- Çalıştırmayın
- oc delete pod yalnız tartışılır
- Demo hiçbir nesne oluşturmaz; oc debug geçici Pod'u kendiliğinden silinir. Etiket farklıysa LAB-16-05 tablosuna bakın.

**Ana mesaj:** Silerseniz kubelet kube-apiserver Pod'unu yeniden oluşturur; tek node'da kısa kesinti olur.

::: notes
Süre: 8 dk.
Demo C; eğitmenin OpenShift Local'ı çalışıyor ve kubeadmin ile girilmiş olmalı. Ekran paylaşımında parola veya kubeconfig görünmesin.
Bir: oc get nodes: control-plane, master, worker, 'Üç rol, bir makine.' İki: oc debug node ile chroot /host altında /etc/kubernetes/manifests: etcd-pod.yaml, kube-apiserver-pod.yaml. 'Bu dosyaları kubelet okur ve Pod'ları API'ye sormadan başlatır.' Üç: kube-apiserver Pod'unu gösterin ve sorun: bu Pod'u silersek ne olur? Komutu çalıştırmayın. Yanıt: kubelet yeniden oluşturur; tek node'da kısa kesinti. Dört: etcd üye listesi tek satır: 'bir üye, çoğunluk 1, tolere edilen kayıp 0, HA yok.' Beş: ClusterVersion üzerindeki override listesi sekiz girdi; OpenShift Local bazı bileşenleri CVO yönetiminden çıkarır, üretimde bunu yapmazsınız. Altı: platform türü None: installer altyapıyla konuşmuyor, Machine API ile node eklenemez.
Çıktılar örnektir ve VM provasında gözlenecek. Etiket veya container adı farklıysa LAB-16-05 hata tablosuyla adı bulup field-notes'a yazın. Geçiş cümlesi: şimdi bulguların her birini kanıt tablosuna çevireceksiniz.
Soru: Statik Pod ile Deployment'ın Pod'u arasındaki fark nedir?
:::

## 52. Quorum: çift sayı dayanıklılığı artırmaz
<!-- type: diagram -->

*Yazma için üyelerin çoğunluğu ayakta olmalıdır: n üyede n/2 + 1 (aşağı yuvarlanır).*

- 1 üye
- Çoğunluk
- Tolere edilen kayıp
- OpenShift Local · SNO
- 2 üye
- iki node: ek mekanizma şart
- 3 üye
- compact · HA
- 4 üye
- 3'ten iyi değil
- 5 üye
- çok nadir

**Ana mesaj:** 3 control plane bir node kaybını tolere eder; tek node'lu cluster hiçbirini.

::: notes
Süre: 3 dk.
etcd, cluster'ın bütün durumunu tutan anahtar-değer veritabanı. Yazma için üyelerin çoğunluğunun, yani quorum'un ayakta olması gerekir. Bir üyede çoğunluk 1, tolere edilen kayıp 0. İki üyede çoğunluk 2, kayıp yine 0: ikinci üye dayanıklılık eklemez. Üç üyede çoğunluk 2, bir üye kaybı tolere edilir: compact ve HA'nın mantığı. Dört üye de yalnızca bir kaybı tolere eder, yani üçten iyi değil. Beş üyede iki kayıp tolere edilir; OpenShift'in standart topolojilerinde nadirdir.
Bu yüzden iki node'lu topolojiler ayrıca bir arbiter veya fencing mekanizması ister: arbiter üçüncü üye gibi çoğunluğu sağlar, fencing ise sağlıksız node'u güvenle kapatır.
Notlar: OpenShift Local ve SNO'da tek üye var; ders notunda 'tek üye, HA yok' diye geçen ifadeyi şöyle okuyun: çoğunluk bir, tolere edilen kayıp sıfır.
Soru: 2 üyeli bir etcd'de bir üye düşerse ne olur? Neden 4 üye kurmayız?
:::

## 53. OpenShift Local bazı bileşenleri bilerek yönetmez
<!-- type: compare -->

*İki neden: cluster yetenekleri (capabilities) ve ClusterVersion override listesi.*

- Gerçek cluster
- CVO
- Release image'daki manifest'leri uygular, cluster'ı sürümde tutar
- ClusterOperator
- Hepsi AVAILABLE True, PROGRESSING False, DEGRADED False
- Platform türü
- aws, baremetal …: installer altyapıyla konuşur
- Node ekleme
- Machine API ile node eklenir (ör. AWS IPI)
- OpenShift Local
- Yetenekler
- baselineCapabilitySet None + dar liste; bazı Operator'lar hiç görünmez
- Override'lar
- 4 bileşen CVO dışında, 8 girdi: monitoring, cloud-credential …
- None; bootstrapInPlace ile üretildi
- Machine API yok
- vs

**Ana mesaj:** oc get clusterversion CVO'nun gözünden sürümü, oc get co bileşen sağlığını gösterir.

::: notes
Süre: 3 dk.
Sol sütun gerçek cluster. CVO release image'daki manifest'leri uygular ve cluster'ı o sürümde tutar; ClusterOperator'ların hepsi sağlıklıda AVAILABLE True, PROGRESSING False, DEGRADED False. Platform türü aws veya baremetal gibi; installer altyapıyla konuşur; Machine API ile node eklenir.
Sağ sütun OpenShift Local. Bazı bileşenler kaynak tasarrufu için kapalı ve bunun iki nedeni var. Bir: cluster yetenekleri. Bundle baselineCapabilitySet None ile ve dar bir ek yetenek listesiyle kurulmuştur; listede olmayan isteğe bağlı bileşenler hiç kurulmaz; bu yüzden oc get co çıktısında bazı ClusterOperator'lar hiç görünmez. ClusterVersion nesnesinin status.capabilities alanında görürsünüz. İki: override'lar. ClusterVersion nesnesindeki spec.overrides listesi dört bileşeni CVO yönetiminden çıkarır: monitoring, cloud-credential, cluster-autoscaler ve cloud-controller-manager; her biri için Operator Deployment'ı ve ClusterOperator, toplam sekiz girdi. 4.22 ve 5.0 bundle'larında aynı.
Platform türü None: bundle platform none ve tek node'da kendi üzerinde bootstrap ile üretilir. Machine API ile otomatik node ekleme yoktur.
Soru: Üretim cluster'ında bir bileşeni CVO yönetiminden çıkarmak neden riskli?
:::

## 54. OpenShift Local neyi yapamaz? Kanıt tablosunun iskeleti
<!-- type: cards -->

- Yüksek erişilebilirlik
- Tek etcd üyesi, tek API sunucusu, tek router.
- Yükseltme
- Yol yok: sil ve yeniden oluştur.
- Node ekleme
- Platform None; Machine API yok.
- Gerçek DNS ve LB
- /etc/hosts ve yönlendirici; joker kayıt yok.
- İzleme
- Varsayılan kapalı; açılırsa 14336 MiB önerilir, sonradan kapanmaz.
- Üretim desteği
- Yalnızca yerel geliştirme ve test.

**Ana mesaj:** LAB-16-05: her satır bir kanıta veya "kanıtlanamadı + neden" notuna sahip olmalı.

::: notes
Süre: 2 dk.
Altı sınır, LAB-16-05'in kanıt tablosunun iskeleti. Yüksek erişilebilirlik: tek etcd üyesi, tek API sunucusu, tek router. Yükseltme: yol yok. Node ekleme: platform None, Machine API yok. Gerçek DNS ve yük dengeleyici: /etc/hosts ve bir yönlendirici. İzleme: varsayılan kapalı; açılırsa 14336 MiB bellek önerilir ve sonradan kapatılamaz. Üretim desteği yok.
LAB-16-05'te her sınır için bir komut çıktısı veya gözlem bulacaksınız; kanıtlayamadığınız satıra 'kanıtlanamadı' ve nedenini yazın. İyi bir mühendis iddiasını kanıtlar.
Soru: Bu altı sınırdan hangisi geliştirme amaçlı kullanımı en az etkiler?
:::

## 55. LAB-16-05 — Tek Node'un İçi ve "OpenShift Local Neyi Yapamaz?" Kanıt Tablosu
<!-- type: lab -->

- LAB-16-05
- Tek Node'un İçi ve "OpenShift Local Neyi Yapamaz?" Kanıt Tablosu
- Süre
- 45 dk
- Ortam
- ENV-01 · çalışan cluster
- Yetki
- cluster-admin
- Tür
- Rehberli, ikili
- Bu labda
- Tek node, üç rol
- Control plane statik Pod'ları
- Tek üyeli etcd ve quorum
- CVO, ClusterOperator, yönetilmeyen bileşenler
- Platform türü ve Machine API
- Node işletim sistemi
- Kanıt tablosu: 10 satır
- Başarı ölçütü: evidence-table.md: her satır kanıt veya "kanıtlanamadı + neden"; tabloda sır, token, parola, IP yok.

**Ana mesaj:** evidence-table.md: her satır kanıt veya "kanıtlanamadı + neden"; tabloda sır, token, parola, IP yok.

::: notes
Süre: 45 dk lab, ikili çalışma: adım 1 ~5 dk, adım 2 ~8, adım 3 ~6, adım 4 ~7, adım 5 ~4, adım 6 ~4, adım 7 ~8.
Lab dosyası: labs/LAB-16-05-single-node-internals-limits.md. Çalışan cluster ister; pull secret gerekir.
oc debug node ilk kez çalışırken bir araç image'ı çekilebilir; bekleyin. Bir ikili 5.0, diğeri 4.22'deyse Challenge 3 kendiliğinden tartışılır.
Birçok gözlem doğrulanmalı olarak işaretlidir; ilk provanın sonuçları materyale geri beslenecek. Tabloda sır olmasın: token, parola, IP adresi yerine yer tutucu.
Soru: Tablonuzda kanıtlayamadığınız satır var mı? Neden?
:::

## 56. Açılmayan OpenShift Local: katman katman arayın
<!-- type: stack -->

- L1 · host
- free -h · df -h / · nproc · /dev/kvm · timedatectl
- crc ve servisleri
- crc version · crc-daemon.service · linger
- libvirt
- virsh -c qemu:///system list --all
- Ad çözümü
- getent hosts api.crc.testing → 127.0.0.1
- Cluster
- crc status · oc get co: hangi Operator DEGRADED?
- Neden bu sıra?
- Sıra
- altyapı → servisler → ağ ve ad → cluster
- M18'de aynı
- Gerçek kurulumun teşhisinde aynı sırayı izleyeceksiniz.
- Tek komut
- scripts/m16/crc-inspect.sh: salt okunur, sır içermez.

**Ana mesaj:** Üst katman bozukken alt katmanı aramayın: her katmanın tek bir kontrolü vardır.

::: notes
Süre: 4 dk.
OpenShift Local açılmıyorsa sorunu katman katman arayın. Birinci katman host: kaynak var mı, yani free, df, nproc; sanallaştırma açık mı, /dev/kvm; saat doğru mu; crc setup --check-only temiz mi? İkinci: crc sürümü doğru mu, crc-daemon kullanıcı servisi çalışıyor mu, kullanıcı linger açık mı? Üçüncü: libvirt'te crc domain'i çalışıyor mu? Dördüncü: ad çözümü; getent api.crc.testing 127.0.0.1 mi? Beşinci: cluster; crc status, sonra oc get co, hangi Operator DEGRADED?
Bu sıra M18'de gerçek bir kurulumun teşhisinde kullanacağınız sıranın aynısı: altyapı, servisler, ağ ve ad, cluster. Bu beş katmanı tek komutla, salt okunur denetlemek için scripts/m16/crc-inspect.sh betiği var; sır dosyalarının içeriğini okumaz.
Ayrıntılı günlük için crc --log-level debug start; günlükler ~/.crc/crc.log ve ~/.crc/crcd.log.
Tahtaya sırayı yazın: öğrenciler M18'de bu sırayı aynen kullanacak.
Soru: 'oc login: no such host' hatasında hangi katmanda başlarsınız?
:::

## 57. Belirti, olası neden, ilk komut
<!-- type: table -->

- Belirti
- Olası neden
- İlk komut
- crc config set memory 8192 reddedildi
- Değer preset asgarisinin altında
- crc config get memory
- crc status: OpenShift Unreachable
- crc daemon durdu; linger kapalı
- systemctl --user status crc-daemon
- oc login: no such host api.crc.testing
- /etc/hosts satırı yok veya bozuk
- getent hosts api.crc.testing
- dig boş ama oc çalışıyor
- Beklenen: ad /etc/hosts'ta, DNS'te değil
- x509: certificate has expired
- Saat yanlış veya sertifika doldu
- timedatectl · crc version
- crc start zaman aşımı
- Bellek yetersiz; iç içe yavaşlık
- free -h · oc get co

**Ana mesaj:** Saat kayması ve süresi dolmuş sertifika aynı hatayı verir: önce saati kontrol edin.

::: notes
Süre: 3 dk.
Altı belirti. Memory 8192 reddedildi: değer preset asgarisinin altında; bu bilerek denediğimiz bir koruma. crc status OpenShift Unreachable: crc daemon durdu, genellikle SSH oturumu kapanınca linger kapalı olduğu için; çözüm sudo loginctl enable-linger, sonra crc stop ve crc start. oc login no such host: /etc/hosts satırı yok; VM çalışırken crc start 'already running' deyip erken döner ve /etc/hosts'a dokunmaz; crc stop ve crc start gerekir. dig boş ama oc çalışıyor: beklenen davranış. x509 expired: önce saati düzeltin; sertifika gerçekten dolmuşsa crc start'ın yenilemesini bekleyin, olmazsa yeni crc sürümü ve sil, yeniden oluştur. crc start zaman aşımı: bellek yetersiz veya iç içe sanallaştırma yavaşlığı; bekleyin, crc stop ve crc start, son çare crc delete -f.
Not: crc setup libvirt grubu hatası, çıkıp yeniden bağlanmakla çözülür.
Soru: x509 hatasında saati mi, sertifikayı mı önce kontrol edersiniz? Neden?
:::

## 58. LAB-16-06 — Challenge: Açılmayan OpenShift Local ve Temiz Kaldırma
<!-- type: lab -->

- LAB-16-06
- Challenge: Açılmayan OpenShift Local ve Temiz Kaldırma
- Süre
- 50 dk
- Ortam
- ENV-01 · kendi crc-host
- Yetki
- sudo
- Tür
- Challenge, rehbersiz teşhis
- Bu labda
- Hazırlık: sağlıklı durumun kaydı (crc-inspect.sh)
- Altı senaryo kartı: belirtiden kök nedene
- Saat kayması ile süresi dolmuş sertifikayı ayırt edin
- Her uygulamalı senaryodan sonra sağlıklı duruma dönün
- Teşhis notları; isteğe bağlı temiz kaldırma (YIKICI)
- Başarı ölçütü: Altı teşhis notu dolu; crc version başlangıçla aynı, crc status iki satırda Running, oc whoami kube:admin.

**Ana mesaj:** Altı teşhis notu dolu; crc version başlangıçla aynı, crc status iki satırda Running, oc whoami kube:admin.

::: notes
Süre: 50 dk lab, ikili, kurulum kartlarıyla (Ek A kartlarını dağıtın).
Lab dosyası: labs/LAB-16-06-troubleshoot-openshift-local-challenge.md. Yalnızca kendi crc-host VM'inizde veya kendi bilgisayarınızda, yedek alma ve geri alma adımlarıyla birlikte; hiçbir senaryoda host'un saatini değiştirmeyin.
Üçüncü senaryoyu en sona koymayın: geri alma crc stop ve crc start gerektirebilir ve uzun sürebilir. Temiz kaldırma adımı isteğe bağlıdır ve sınıfta önermiyoruz: sonraki modüller için instance lazım. Yaparsanız onay yazarak, crc cleanup'ın instance'ı da sildiğini bilerek yapın.
Bu challenge M18'de gerçek bir kurulumun teşhisinde kullanacağınız yöntemin provasıdır.
Kapanışta herkes crc stop ve VM'i durdurur; TERMINATED görmeden kimse ayrılmasın.
Soru: Hangi senaryoda kök nedeni ilk denemede buldunuz, hangisinde yanlış katmana baktınız?
:::

## 59. Mini proje PRJ-03 adım 1: kurulum yöntemi kararı
<!-- type: diagram -->

- Kurgusal Ege Sağlık Grubu
- İki hastane, bir merkez ofis. Hasta kayıtları kurum dışına çıkamaz; internet yalnızca güncelleme penceresinde, onaylı vekille. Merkez, randevu uygulaması için AWS düşünüyor. Sekiz kişilik ekip; bütçe donanım için var, yönetilen hizmet için yok.
- 1 · Karar matrisi
- En az dört seçenek, en az beş ağırlıklı ölçüt.
- 2 · ADR
- Hastane veri merkezleri için yöntem ve topoloji kararı.
- 3 · Taslak
- Makine listesi, DNS kayıtları, yük dengeleyici veya VIP.
- 4 · Birinci gün
- Sonradan değişmeyen kararlar ve neden şimdi.

**Ana mesaj:** Teslim: sır ve fiyat yok; ADR'de en az bir reddedilen seçenek ve bir kabul edilen risk.

::: notes
Süre: 2 dk.
Mini proje PRJ-03'ün birinci adımı; M17 ve M18'de bu kararın uygulanmasıyla devam eder. Senaryo kurgusal Ege Sağlık Grubu: iki hastane ve bir merkez ofis; hasta kayıtları yasal olarak kurum dışına çıkamaz; hastane veri merkezleri internete yalnızca güncelleme penceresinde, onaylı bir vekilden çıkar; merkez ofis yeni bir randevu uygulaması için AWS düşünüyor; BT ekibi sekiz kişi, ikisi Red Hat sertifikalı; bütçe donanım için var, yönetilen hizmet aboneliği için yok.
Dört görev: en az dört seçeneği en az beş ağırlıklı ölçütle karşılaştıran karar matrisi; hastane veri merkezleri için ADR; seçilen topoloji için bir sayfalık taslak: makine listesi, DNS kayıtları, yük dengeleyici veya VIP kararı; birinci gün kararlarının listesi.
Teslim kriterleri: sır ve fiyat yok; her kaynak ve sürüm bilgisi bu modüle veya resmî belgeye dayanır; ADR'de en az bir reddedilen seçenek ve en az bir kabul edilen risk var. Değerlendirme instructor/rubric.md'de.
Soru: Birinci gün kararlarından hangisini en çok riskli buluyorsunuz?
:::

## 60. Tartışma ve mülakat soruları: sınıfla birlikte
<!-- type: cards -->

- IPI ↔ UPI
- Aralarındaki fark nedir? Bare metal IPI'da sizin işiniz ne?
- Bootstrap
- Ne yapar, neden kaldırılır? Agent-based'de nerede?
- api ↔ api-int
- Neden ayrı? 22623 neden dışarı açılmaz?
- Ignition 24 saat
- "Dün ürettik, bugün devam edeceğiz" diyen müşteriye ne dersiniz?
- İnternetsiz DC
- Hangi yöntem, hangi ek bileşenler?
- OpenShift Local
- Üretimde neden kullanılamaz? Üç teknik gerekçe.

**Ana mesaj:** Önce kendiniz yazın, sonra ikili konuşun; takıldığınız yerde ilgili slayta dönün.

::: notes
Süre: 3 dk.
Altı soru ders notunun mülakat listesinden; hepsi bir hedefe bağlı. IPI ve UPI farkı ve bare metal'de hâlâ sizin yapmanız gerekenler. Bootstrap'ın işi, kaldırılma nedeni, Agent-based'deki yeri. api ve api-int'in neden ayrı olduğu ve 22623. Ignition dosyalarının 24 saat kuralı. İnternete çıkamayan veri merkezine yöntem: Agent-based, mirror registry, oc-mirror v2. OpenShift Local'ın üretimde kullanılamama gerekçeleri: yükseltme yok, HA yok, destek yok; iç içe sanallaştırma desteksiz; Machine API ile node eklenemiyor.
Ders notunda iki soru daha var: compact ve 3+N'de Ingress yük dengeleyicinin hedefi, ve 4.22 ile 5.0 arasında kurulumu etkileyen en önemli fark; model yanıtlar instructor/challenge-solutions.md'de. Quiz hedef eşlemeli: yöntem-senaryo eşleştirme, sıralama, uç nokta ve port, OpenShift Local sınırları.
Soru: Hangi soru en çok tartışma çıkardı? Sonraki dersin başında oradan başlayın.
:::

## 61. Özet: M16'da neler öğrendik?
<!-- type: closing -->

- Yapı taşları: release image → install-config → manifest → Ignition → bootstrap → CVO
- Yöntemler: IPI, UPI, Agent-based, Assisted; fark: altyapıyı ve bootstrap'ı kim yürütür
- Topoloji ayrı karar: SNO, compact, 3+N, arbiter, TNF, HCP; etcd quorum
- Uç noktalar: api (6443), api-int (+22623, yalnız iç), *.apps (443, 80)
- OpenShift Local: kurulum değil hazır görüntü; HA, yükseltme, Machine API yok
- Sıradaki: quiz.md, cheatsheet.md ve M17: AWS üzerinde IPI kurulumu.

::: notes
Süre: 2 dk.
Bugün cluster'ın nereden geldiğini çizdik. Kurulum, dosyaların dönüşümüdür: release image ve pull secret'tan install-config'e, manifest'lere, Ignition'a; bootstrap geçici iskeledir, CVO ikinci yarıyı yürütür. Dört yöntem aynı hedefe gider; fark, altyapıyı ve bootstrap'ı kimin yürüttüğü. Topoloji yöntemden bağımsız ikinci karar; etcd çoğunluğu HA'yı belirler. Üç ad ve iki yük dengeleyici: api, api-int, *.apps; 22623 hiçbir zaman dışarı açılmaz. OpenShift Local bir kurulum değil, hazır bir görüntü: sonucunu inceleriz, yapamadıklarını kanıtlarız.
Doğrulanmayan noktalar işaretli: Assisted Installer SaaS'ta OpenShift 5.0, 5.0'da AWS dual-stack durumu, RHEL 10 host'ta OpenShift Local'ın resmî desteği.
Durum: bu materyal DOCUMENTED aşamasında; hiçbir lab henüz sahibi tarafından çalıştırılıp doğrulanmadı. Sonraki modüller M17 ve M18'dir.
Soru: Bu modülden yarın işinizde kullanacağınız tek şey ne? Gün başında tahtaya yazdığımız ilk toplantı sorularına dönün.
:::

## 62. Kaynaklar
<!-- type: table -->

- Konu
- Kaynak
- Ne için
- Kurulum süreci
- openshift-docs · installation-process*
- Yapı taşları, bootstrap, 24/12 saat
- Yöntemler
- openshift-docs · understanding-agent-install
- IPI, UPI, Agent matrisi
- DNS ve yük dengeleme
- openshift-docs · installation-dns-user-infra
- Kayıtlar ve portlar
- Kaynak kod
- github.com/openshift/installer · release-5.0
- osImageStream, komutlar
- İstemciler
- mirror.openshift.com · clients/ocp
- Programlar, release.txt
- OpenShift Local
- crc.dev/docs/installing · crc-org/crc v2.65.0
- Bundle, ağ, ayarlar
- Ders notu
- M16 README bölüm 15; architecture.md
- Tam liste

**Ana mesaj:** Birincil kaynak resmî belgelerdir; doğrulanmamış noktalar ders notunda işaretlidir.

::: notes
Süre: 1 dk.
Kaynakların tam listesi ders notunun 15. bölümünde. Doğrulama tarihi 2026-12-08. docs.redhat.com otomatik erişime kapalı olduğu için OpenShift belge içerikleri openshift-docs deposunun enterprise-4.22 ve enterprise-5.0 dallarındaki kaynak dosyalardan, installer ve crc davranışları kaynak kodundan, sürümler mirror.openshift.com'dan doğrulandı.
Birincil kaynak resmî belgelerdir; blog ve forumlar yalnızca ek kaynak. Sürüm numaraları, abonelik koşulları ve adresler sık değişir; ders öncesi haftada yeniden doğrulayın.
Soru: Takıldığınızda ilk hangi kaynağa bakacaksınız?
:::
