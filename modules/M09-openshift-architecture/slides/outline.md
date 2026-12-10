# M09 — OpenShift Mimarisi: Slayt Metni ve Konuşmacı Notları

M09 destesinin (`M09-openshift-architecture.pptx`) slayt metinleri ve konuşmacı notları.

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. OpenShift Mimarisi
<!-- type: cover -->

- MODÜL 09 · SEVİYE 2 — ORTA / YÖNETİCİ
- Control plane, bir isteğin yolu, Operator modeli ve node'un içi: platformun kapağını açın ve her iddiayı bir komutla kanıtlayın.
- Süre
- Teori 175 dk + lab 170 dk
- Ön koşul
- M01 · M03 · M04 · M06 · M08
- Ortam
- ENV-01 OpenShift Local · kubeadmin
- Eklentiler ve uygulamalar
- OLM · Deployment · VirtualMachine
- OpenShift servisleri
- Console · OAuth · Ingress · ağ
- Kubernetes çekirdeği
- API · etcd · scheduler · controller
- RHCOS
- kubelet · CRI-O · crun
- Altyapı
- bare metal · VM · bulut

::: notes
Süre: 1 dk.
M09'a hoş geldiniz. Şimdiye kadar OpenShift'i kullanıcı olarak kullandınız; bugün kapağı açıyoruz. Sağdaki yığın modülün haritası: en altta altyapı ve RHCOS, üstünde Kubernetes çekirdeği, sonra OpenShift servisleri, en üstte eklentiler ve uygulamalar. Her katmanı bir komutla tanıyacaksınız.
Bu bir okuma ve kanıt toplama modülüdür: cluster'da kalıcı hiçbir yapılandırmayı değiştirmezsiniz. Herkes kendi OpenShift Local instance'ında kubeadmin olarak çalışır; önce oc whoami ile kontrol edin. Instance'ı açılmamış öğrenci crc start'ı şimdi başlatsın.
Süre: teori 175 dakika (S1-S9, demolar dahil), lab 170 dakika; açılış ve kapanış ayrıca. Önerilen model iki gün, 3 + 3 saat. Bilgiler 2026-12-08'de OpenShift 4.22 ve 5.0 belgelerinden ve kaynak koddan doğrulandı; lablar henüz gerçek bir cluster'da çalıştırılmadı, bütün çıktılar örnektir. Modül durumu DOCUMENTED.
Soru: Bir Pod Pending kaldığında ve hiç event yoksa, sizce hangi bileşen işini yapmamıştır? Tahminleri tahtaya yazın; bugün kanıtlayacağız.
:::

## 2. Kullanıcıdan yöneticiye: aynı cluster, içeriden bakış
<!-- type: compare -->

*Bir yönetici için her arıza sonunda bir bileşene iner; harita, tahmini okumaya çevirir.*

- M08'in sonunda · kullanıcı gözü
- Pod düzeyinde teşhis
- describe, log, event ve oc debug
- Proje içinde developer
- Kendi uygulamanız, kendi namespace'iniz
- Platform kara kutu
- Pod gelmiyor; ama neden gelmiyor?
- Belirti çok, harita yok
- Tahmin ederek bileşen aranır
- M09'un sonunda · yönetici gözü
- Bileşen haritası
- Kim nerede çalışır, kim başlatır
- İsteğin 11 durağı
- Her durakta bir kanıt komutu
- Operator modeli
- CVO, ClusterOperator, uzlaştırma
- Belirtiden bileşene
- 403, Pending, NotReady kime gider

**Ana mesaj:** M08'de Pod'u teşhis ettiniz; M09'da platformun kendisini okuyacaksınız.

::: notes
Süre: 1 dk.
M08'in sonunda uygulamanızı Pod düzeyinde teşhis edebiliyordunuz: describe, log, event. Ama Pod hiç oluşmadığında ya da Pending kaldığında ve event yazmadığında elinizde harita yoktu.
Sağdaki sütun bugünün hedefi: bileşen haritası, isteğin 11 durağı, Operator modeli ve belirtiden bileşene giden okuma sırası.
Ön koşullar atlanmaz: Pod, Deployment ve API modeli M04'ten; oc, proje ve jsonpath M06'dan; event, log, oc debug M08'den; namespace ve cgroup M03'ten; systemd ve journalctl M01'den.
Soru: Son laboratuvarınızda bir Pod'un neden oluşmadığını ya da neden Pending kaldığını nasıl buldunuz?
:::

## 3. Bu modülün sonunda neler yapabileceksiniz?
<!-- type: diagram -->

- H1 · Bileşen haritası
- Bileşen, namespace ve Operator'ı eşleştirir; statik Pod'u ayırt eder.
- H2 · İsteğin yolu
- Kimlik doğrulamadan CRI-O'ya yolu açıklar, her adıma kanıt gösterir.
- H3 · Admission
- Pod'u neyin değiştirdiğini ve reddettiğini çıktıdan teşhis eder.
- H4 · ClusterOperator
- Available, Progressing, Degraded koşullarını okur; ilk bakışı belirler.
- H5 · CVO ve OLM
- Platform Operator'ını eklentiden ayırır; capability'yi açıklar.
- H6 · Node'un içi
- oc debug node, crictl, systemctl ile kubelet, CRI-O, RHCOS rollerini ayırır.
- H7 · Ignition ve MCO
- MachineConfig, rendered, havuz ve node ilişkisini açıklar.
- H8 · Topolojiler
- HA, compact, SNO, iki node ve HCP bileşen yerleşimini karşılaştırır.
- H9 · 4.22 ve 5.0
- Kubernetes, CRI-O ve RHCOS tabanını komut çıktısından karşılaştırır.

**Ana mesaj:** Her hedef bir labla ya da quizle ölçülür: H1 → LAB-09-01 ... H8 → quiz.

::: notes
Süre: 1 dk.
Dokuz hedef; fiillere dikkat edin: eşleştirir, açıklar, teşhis eder, okur, ayırt eder, karşılaştırır. Her biri bir labla ya da quizle ölçülür.
İzlenebilirlik: H1 LAB-09-01; H2 LAB-09-02; H3 LAB-09-02 ve LAB-09-05; H4 ve H5 LAB-09-03; H6 ve H7 LAB-09-04; H8 quizde topoloji ve etcd tolerans tablosu; H9 LAB-09-01 ve LAB-09-04 üzerinden oc get nodes -o wide çıktısı.
Yetki: bu modül kubeadmin ister ama yalnızca okur. Yazma işlemleri kendi m09 projenizde yapılır. Developer Sandbox'ta cluster-admin olmadığı için çoğu lab yapılamaz.
Soru: Dokuz hedeften hangisi bugünkü işinizde en çok işinize yarayacak?
:::

## 4. Altı durak, beş lab, beş demo
<!-- type: chevrons -->

*Her durak: kavram, eğitmen demosu, rehberli lab; son durak challenge ile biter.*

- Control plane
- Katmanlar, bileşenler, statik Pod
- etcd
- Raft, çoğunluk, kim bağlanır
- İstek yolu
- 11 durak ve admission
- Operator modeli
- CVO, OLM, koşullar
- Node ve MCO
- kubelet, CRI-O, RHCOS, Ignition
- Topoloji ve teşhis
- Arıza → bileşen haritası
- LAB-09-01
- D2 etcd
- LAB-09-02
- LAB-09-03
- LAB-09-04
- LAB-09-05

**Ana mesaj:** Gün 1: control plane ve istek yolu. Gün 2: Operator modeli ve node'un içi.

::: notes
Süre: 1 dk.
Altı durak. Gün 1'de ilk üçü: control plane bileşenleri, etcd ve bir isteğin 11 durağı ile admission. Gün 2'de Operator modeli, node'un içi ve son olarak topolojiler ile arıza haritası.
Beş demo: D1 cluster'ın nabzı, D2 etcd'ye bakış, D3 isteği izlemek, D4 uzlaştırma canlı, D5 node'a güvenli giriş. Alttaki hapların soldan sağa labları gösterir.
Zaman daralırsa atlanamaz olanlar: S4 ile LAB-09-02 (istek yolu, admission izleri, iki 403) ve S6 ile LAB-09-03 (CVO, ClusterOperator koşulları, CVO ve OLM). LAB-09-05 ve mini proje ödeve kayabilir.
Soru: Hangi durağı işinizde en sık ihtiyaç duyduğunuz için merakla bekliyorsunuz?
:::

## 5. ENV-01 kendi instance'ınız; diğer ortamlar sınırlı
<!-- type: compare -->

*HA davranışı tek node'da görülmez: lider değişimi ve üye kaybı kayıtlı çıktıyla gösterilir.*

- ENV-01 · OpenShift Local (ana ortam)
- Yetki
- kubeadmin (cluster-admin); yalnızca okuma
- Tek node
- Üç rol, tek etcd üyesi, yük dengeleyici yok
- GCP VM'de deneysel
- İç içe sanallaştırma: desteklenmiyor
- crc start
- ~10-25 dk (tahmin, ölçülmedi)
- Diğer ortamlar
- ENV-00 Sandbox
- Yalnızca LAB-09-02 Bölüm A
- ENV-04 · 07 · 08
- Üç üyeli etcd, HA: yalnızca kayıtlı kanıt
- Paylaşımlı küme
- Eğitmen demosu; sınıfça oc debug node yok
- "Örnek çıktı" etiketi
- Gerçek çalıştırma kanıtı değildir
- ve

**Ana mesaj:** Her gün başında VM ve crc start 20 dk önce; her gün sonunda crc stop, sonra VM durdurma.

::: notes
Süre: 1 dk.
Ortam: herkes kendi OpenShift Local instance'ında kubeadmin. Tek node olduğu için üç rol aynı kutuda, etcd tek üyeli ve yük dengeleyici yok; ad doğrudan node'a çözülür. GCP VM üzerinde OpenShift Local iç içe sanallaştırmadır: deneysel, desteklenmiyor; kursun bilinçli tercihi.
Sağdaki sütun: Sandbox'ta yalnızca LAB-09-02 Bölüm A yapılır. Çok node'lu ortamlar M18'de kurulacak; o zamana kadar 3 üyeli etcd ve HA çıktıları kayıtlı örnek olarak gösterilir ve bunu her seferinde açıkça söyleyin.
Maliyet: GCP VM çalıştığı sürece ücretlidir; gün sonunda önce crc stop sonra VM durdurma, TERMINATED görmeden kimse ayrılmasın. Bu materyal fiyat vermez.
Soru: Instance'ınız şu an Running mi? crc status çıktısında iki satır da Running olmalı.
:::

## 6. Control plane ve bir isteğin yolu
<!-- type: section -->

- BÖLÜM 01
- Gün 1: platformun içini açıyoruz. Bileşenler, nerede çalıştıkları ve kimin yönettiği.
- Katmanlar ve yerleşim
- Bileşenler, statik Pod, etcd
- Bir isteğin 11 durağı
- Admission: değiştirir veya reddeder
- Kanıt: LAB-09-01 ve LAB-09-02

::: notes
Süre: 2 dk.
Gün 1'in haritası bu beş madde. Önce katmanlar ve control plane'in yerleşimi; sonra bileşenler, statik Pod ve etcd; sonra modülün omurgası olan isteğin 11 durağı; sonra admission. İki lab kanıt toplar: LAB-09-01 bileşen haritası, LAB-09-02 isteğin kanıt tablosu.
Açılış sözü: şimdiye kadar platformu kullandınız, bugün içini açıyoruz. Bundan sonra her derse D1'deki dört komutla başlayacağız.
Soru: Düz Kubernetes ile OpenShift arasındaki en büyük fark sizce hangi katmanda başlar? Bir sonraki slayta kadar tahmin edin.
:::

## 7. OpenShift tek katman değil: altı katman, alttan üste
<!-- type: stack -->

- 6 · Uygulamalar
- Siz: Deployment, Route, VM
- 5 · Eklentiler
- OLM ile kurulan Operator'lar
- 4 · OpenShift servisleri
- CVO · ClusterOperator'lar
- 3 · Kubernetes çekirdeği
- Her biri kendi Operator'ıyla
- 2 · RHCOS
- Machine Config Operator
- 1 · Altyapı
- Siz ya da bulut sağlayıcı
- Neden önemli?
- Tek sürüm numarası
- 2-4. katmanlar tek sürümle gelir: oc get clusterversion işletim sistemi dahil hepsini kapsar.
- Düz Kubernetes'ten fark
- Orada 2. ve 3. katmanı siz kurar ve yönetirsiniz; burada Operator'lar yönetir.
- Sonuç
- Node'a paket kurmak ya da API sunucusu bayrağını elle değiştirmek desteklenmez.

**Ana mesaj:** OpenShift, Kubernetes'in üstüne bir arayüz değil; Operator'larla yönetilen bir platformdur.

::: notes
Süre: 4 dk.
Bu D1 diyagramı. Alttan üste: altyapı, RHCOS, Kubernetes çekirdeği, OpenShift servisleri, eklentiler, uygulamalar. Sık sorulan soru: OpenShift Kubernetes'in üstüne bir arayüz mü? Cevap hayır; birbirine dayanan altı katman.
2 ile 4 numaralı katmanlar tek bir OpenShift sürümüyle gelir ve Operator'lar tarafından yönetilir: işletim sistemini Machine Config Operator, Kubernetes çekirdeğini her bileşenin kendi Operator'ı, OpenShift servislerini CVO'nun yönettiği ClusterOperator'lar. Eklentiler OLM'e aittir ve ayrı bir kanalla güncellenir.
Pratik sonuç sağdaki: node'a paket kurayım ya da API sunucusunun bayrağını elle değiştireyim gibi işler desteklenmez, bunu bölüm 7'deki desteklenmeyenler tablosunda tekrar göreceğiz. M05'te katmanları dışarıdan görmüştünüz; burada her birinin içine bakıyoruz.
Soru: Düz Kubernetes'te hangi iki katmanı siz yönetirdiniz?
:::

## 8. Control plane ve worker: bileşenler nerede çalışır?
<!-- type: diagram -->

*HA cluster'da üç control plane; OpenShift Local'da hepsi tek kutuda.*

- Yük dengeleyici
- api · api-int :6443
- Control plane (×3)
- cp-0
- cp-1
- cp-2
- Statik Pod: etcd · kube-apiserver · kube-controller-manager · kube-scheduler
- Deployment: openshift-apiserver · OAuth · openshift-controller-manager
- systemd: kubelet · crio
- Worker (×N)
- worker-0
- worker-1
- DaemonSet: ağ · MCD · DNS
- Uygulama Pod'ları
- etcd üyeleri arasında peer :2380
- worker → api-int :6443
- OpenShift Local = tek kutu: üç rol, tek etcd üyesi, yük dengeleyici yok. Kanıt: oc get nodes, ROLES.

**Ana mesaj:** kubelet ve CRI-O her node'da systemd servisidir; control plane bileşenleri Pod'dur.

::: notes
Süre: 4 dk.
Bu D2 diyagramı. Ortada üç control plane node'u: her birinde dört statik Pod (etcd, kube-apiserver, kube-controller-manager, kube-scheduler), üç Deployment (openshift-apiserver, OAuth, openshift-controller-manager) ve systemd servisi olarak kubelet ile CRI-O. Sağda worker'lar: aynı iki systemd servisi, ağ ve MCD gibi DaemonSet'ler, sizin Pod'larınız.
Solda yük dengeleyici: api ve api-int adları 6443 portunda üç kube-apiserver'a gider; birinin düşmesi istemciye görünmez. Yük dengeleyici /readyz ile sağlık kontrolü yapar. Worker'lar ve cluster içindeki bileşenler api-int adını kullanır.
OpenShift Local'da hepsi tek kutuda: tek node üç rolü taşır, etcd tek üyeli, yük dengeleyici yok. Bu yüzden HA davranışı, yani lider değişimi ve üye kaybı burada görülmez; kayıtlı kanıtla göstereceğiz ve her seferinde söyleyeceğim.
Soru: oc get nodes çıktısının hangi sütunu OpenShift Local'ın tek kutu olduğunu kanıtlar?
:::

## 9. İki sürüm aynı mimari; fark tabanda
<!-- type: table -->

*Control plane bileşenleri, admission listesi ve ClusterOperator listesi iki sürümde aynı.*

- Konu
- Komutta nerede
- Kubernetes
- oc get nodes: VERSION
- RHCOS tabanı
- RHEL 9.8 paketleri
- RHEL 10.2 paketleri
- OS-IMAGE
- CRI-O
- cri-o 1.35
- cri-o 1.36
- CONTAINER-RUNTIME
- OCI runtime
- crun varsayılan
- crun; runC deprecated
- LAB-09-04 Adım 4
- Teşhis aracı
- toolbox
- Toolbx
- yalnızca anlatım
- Örnek çıktı · oc get nodes -o wide (kısaltılmış; sürüm dizgileri doğrulanmalı)
- NAME  STATUS  ROLES                        VERSION  OS-IMAGE                  CONTAINER-RUNTIME
- crc   Ready   control-plane,master,worker  v1.36.…  Red Hat Enterprise Linux CoreOS 10.2.…  cri-o://1.36.…

**Ana mesaj:** Tek komut farkı gösterir: oc get nodes -o wide.

::: notes
Süre: 3 dk.
H9: iki sürümün tabanını tek komutla görürsünüz. oc get nodes -o wide: VERSION sütunu kubelet'in Kubernetes sürümünü, OS-IMAGE RHCOS'u, CONTAINER-RUNTIME CRI-O sürümünü gösterir. CRI-O'nun alt sürümü Kubernetes'inkiyle aynı numarayı taşır.
4.22'de Kubernetes 1.35 ve RHEL 9.8 paketleri; 5.0'da 1.36 ve RHEL 10.2 paketleri, yeni kurulumlarda varsayılan. 4.22'de RHCOS 10.2 yalnızca Teknoloji Önizlemesi olarak seçilebilir; karışık 9.x ve 10.2 node'lu cluster desteklenmez. Varsayılan OCI runtime iki sürümde de crun; 5.0'da runC kullanımdan kaldırılıyor (deprecated).
Önemli: control plane mimarisi, admission eklenti listesi ve ClusterOperator başvuru listesi iki sürümde aynı; lab komutları da aynı. Node adının crc olması ve sürüm dizgileri OpenShift Local bundle'ında doğrulanmalı.
Soru: Karışık RHCOS 9.x ve 10.2 node'lu cluster neden sorun olur?
:::

## 10. Pod'ları başlatan bileşen kendisi Pod olamaz
<!-- type: compare -->

*Tavuk-yumurta: container'lar çalışmadan önce kubelet ve CRI-O çalışıyor olmalı.*

- Pod olarak çalışanlar
- Console, OAuth, openshift-apiserver
- Deployment: API ayağa kalktıktan sonra
- etcd, kube-apiserver, scheduler
- Statik Pod: kubelet manifest'ten başlatır
- Operator'lar
- Her bileşenin kendi Operator'ı
- Kanıt
- oc get pods -A ile görünür
- systemd servisi olarak çalışanlar
- kubelet
- Pod'ları çalıştıran; önce kendisi çalışmalı
- CRI-O
- Container motoru; kubelet'in istekleri ona gider
- oc get pods listesinde yok
- oc get pods -A | grep kubelet boş döner
- systemctl status kubelet crio (node'da)
- vs

**Ana mesaj:** Node'da bakılacak yer systemctl; kubelet'i oc get pods içinde aramayın.

::: notes
Süre: 2 dk.
Sınıfa sorun: kubelet neden Pod değil? Beklenen cevap: Pod'ları çalıştıran odur; kendisini çalıştıracak bir şey gerekir. Belge açıkça söyler: CRI-O ve kubelet doğrudan host üzerinde systemd servisi olarak çalışmalıdır, çünkü başka container'lar çalışmadan önce onların çalışıyor olması gerekir.
Soldaki sütun Pod olarak çalışanlar: Deployment'lar, statik Pod'lar ve Operator'lar. Sağdaki sütun systemd servisleri: kubelet ve CRI-O. oc get pods -A ile grep kubelet boş döner; LAB-09-04 Adım 2'de systemctl is-active ile kanıtlayacaksınız.
Bu slayt aynı zamanda statik Pod sorusunun kapısı: API sunucusu da bir Pod ise onu kim başlatır? Bir sonraki bölümde cevaplıyoruz.
Soru: Öğrencilerden biri kubelet'i Pod listesinde arasa ne söylersiniz?
:::

## 11. Demo D1: cluster'ın nabzı, dört komut (5 dk)
<!-- type: flow -->

*Bundan sonra her derse bu dört komutla başlıyoruz; arkalarını gün boyu açacağız.*

- oc get clusterversion
- 1 · Sürüm
- Cluster'ın tek bir sürümü var; onu CVO gerçekleştirir.
- oc get co
- 2 · Platform
- Her satır bir Operator; üç sütun True False False.
- oc get nodes -o wide
- 3 · Node
- Rol, Kubernetes, RHCOS ve CRI-O sürümü.
- get --raw readyz
- 4 · API sağlığı
- Alt kontroller tek tek: son satır readyz check passed.

**Ana mesaj:** Dördü de API'ye gider: API yoksa cevap yok; o zaman crc status ve host tarafına bakılır.

::: notes
Süre: 5 dk.
Eğitmen demosu D1, yaklaşık beş dakika, kendi ekranınızdan, öğrenciler izler. Atlanamaz: dört komutla sağlık özeti. Amaç, modülün geri kalanında her şeyin bu dört çıktının arkasını açmak olduğunu göstermek.
oc get clusterversion: VERSION, AVAILABLE, PROGRESSING; cluster'ın tek bir sürümü var ve bunu bir Operator, CVO, gerçekleştiriyor, ikinci gün açacağız. oc get co: satır sayısı ve üç sütunun True False False olması; her satır platformun bir parçasını yöneten Operator. oc get nodes -o wide: tek node, hem control plane hem worker; Kubernetes, RHCOS ve CRI-O sürümü. oc get --raw readyz verbose ve tail: alt kontroller; yük dengeleyiciler tam bu uç noktaya bakar.
Çıktılar örnektir. Cluster kararlı değilse, yani bir satır Progressing ise, beş on dakika bekleyin; D4'ü kararsız cluster'da yapmayın.
Soru: Bu dört komuttan hangisi API sunucusu çalışmıyorsa yine de bir şey söyler? Cevap: hiçbiri, dördü de API'ye gider.
:::

## 12. Bileşen ↔ namespace ↔ Operator haritası
<!-- type: diagram -->

- Operator namespace'i
- Operand namespace'i
- Çalışma biçimi
- CVO
- cluster-version
- kube-apiserver-operator
- kube-apiserver
- Statik Pod
- etcd-operator
- etcd
- kube-scheduler-operator
- kube-scheduler
- kube-controller-manager-operator
- kube-controller-manager
- apiserver-operator
- apiserver
- Deployment
- authentication-operator
- authentication · oauth-apiserver
- controller-manager-operator
- controller-manager

**Ana mesaj:** Namespace adları openshift- ile başlar (kısaltıldı); adı -operator ile biten yöneten taraftır.

::: notes
Süre: 6 dk.
Bu D3, modülün metro haritası; tahtaya çizin. Soldaki dikey kutu CVO, openshift-cluster-version namespace'inde. Ondan yedi hat çıkıyor: her hat bir Operator namespace'inden bir operand namespace'ine gidiyor.
Tüm namespace adları openshift- ile başlar; ekranda yer kazanmak için öneki kestim. Mavi dörtlü statik Pod: kube-apiserver, etcd, kube-scheduler, kube-controller-manager. Mor üçlü Deployment: openshift-apiserver, OAuth bileşenleri (authentication ve oauth-apiserver ikisi aynı Operator'ın), openshift-controller-manager.
Sınıfa söyletin: adında -operator geçen namespace yöneten taraftır; isteklerinize o yanıt vermez. Deployment sütunu LAB-09-01'de Pod sahibine bakarak doğrulanır. Bu bir cluster-admin ve salt okunur keşiftir: oc get pods -n openshift-etcd gibi komutlar.
Soru: openshift-etcd-operator namespace'indeki Pod'u silsek etcd durur mu?
:::

## 13. İki namespace, iki görev: yönetici ve işi yapan
<!-- type: compare -->

*Aynı bileşenin iki namespace'i var; en sık hata ikisini karıştırmaktır.*

- openshift-etcd-operator
- Operator'ın kendisi
- Üyeleri, sertifikaları, yedek altyapısını yönetir
- Gözlemle, karşılaştır, düzelt
- Kendi API nesnesini izler
- İsteğinize yanıt vermez
- API trafiği buradan geçmez
- Adı -operator ile biter
- Hata ayıklama: Operator log'u
- openshift-etcd
- Operand: işi yapan
- etcd üyeleri burada çalışır
- Statik Pod ya da Deployment
- Bileşene göre değişir
- İsteklere bu Pod yanıt verir
- oc get pods -n openshift-etcd
- Bozulursa
- Pod, event ve ClusterOperator mesajı
- ve

**Ana mesaj:** Adında -operator varsa yöneten taraf; operand'a o hat üzerinden inilir.

::: notes
Süre: 4 dk.
Sınıfa sorun: bir bileşenin iki namespace'i var, openshift-etcd ve openshift-etcd-operator. Hangisinde ne var? Cevap: Operator ile operand. Operator yönetir, operand işi yapar.
Soldaki openshift-etcd-operator: Operator'ın kendisi. etcd örneğinde üyeleri ekler ve çıkarır, sertifikaları ve yedekleme altyapısını yönetir; belgedeki ifadeyle gözlemle, karşılaştır, düzelt döngüsünü çalıştırır. Sağdaki openshift-etcd: asıl etcd Pod'ları. İsteklerinize yanıt veren API Pod'u openshift-kube-apiserver içindedir, openshift-kube-apiserver-operator içinde değil.
Öğrencilerin sık hatası LAB-09-01 Adım 2 ve 4'te bu ikisini karıştırmak. Çalışma sayfasında iki ayrı sütun var. Slayttaki hat cümlesini tekrar edin: adında -operator varsa yöneten taraf.
Soru: Console'a istek atınca hangi namespace'teki Pod yanıt verir, Operator'ın mı operand'ın mı?
:::

## 14. API sunucusu bir Pod ise onu kim başlatır? Statik Pod
<!-- type: flow -->

*Pod oluşturmak için API gerekir; ama API'nin kendisi henüz yokken?*

- manifests/ dizini
- 1 · Manifest dosyası
- Node'daki manifests dizininde bir YAML.
- systemd: kubelet
- 2 · kubelet başlatır
- API sunucusuna sormadan Pod'u başlatır, ayakta tutur.
- ownerRef: Node
- 3 · Ayna Pod
- API gelince kubelet API'de bir ayna kayıt açar.
- dosya = gerçek
- 4 · Dosya kazanır
- Pod'u durduran tek şey dosyanın değişmesidir.

**Ana mesaj:** oc get pods'ta gördüğünüz kube-apiserver-NODE ayna kayıttır; sahibi bir ReplicaSet değil Node'dur.

::: notes
Süre: 4 dk.
Sorun: API sunucusu bir Pod'sa onu kim başlatır? Pod oluşturmak için önce API'ye bu Pod'u oluştur demek gerekir; ama API henüz yoksa?
Cevap statik Pod. kubelet, API'ye sormadan node'daki bir dizindeki manifest dosyalarından Pod başlatabilir; OpenShift'te dizin /etc/kubernetes/manifests. Dört adım: dosya, kubelet başlatır ve sürekli ayakta tutar, API erişilebilir olunca kubelet her statik Pod için API'de bir ayna Pod açar, ve Pod'u durduran tek şey dosyanın değişmesi ya da silinmesidir.
Ayna Pod'un sahibi, ownerReferences, bir ReplicaSet değil Node'dur; LAB-09-01 Adım 2'de bunu kendiniz göreceksiniz. Statik Pod yalnızca dört control plane bileşenine özgü değil; MCO her control plane node'una kube-rbac-proxy-crio statik Pod'unu da yazar.
Soru: oc get pods -n openshift-kube-apiserver çıktısındaki kube-apiserver-NODE satırını kim oluşturdu?
:::

## 15. Statik Pod nasıl güncellenir? Operator revizyon üretir
<!-- type: flow -->

*Dosyayı elle yazmak yerine Operator'ın okuduğu nesneyi değiştirirsiniz.*

- APIServer
- 1 · Yapılandırma değişir
- Örneğin APIServer nesnesi.
- revizyon N
- 2 · Operator görür
- Revizyon N: numaralı ConfigMap ve Secret'lar.
- installer-N
- 3 · installer-N Pod'u
- Dosyaları node'a yazar, Completed olur.
- manifest
- 4 · kubelet yeniler
- Manifest değişti: eski Pod durur, yenisi başlar.
- pruner
- 5 · Budama
- Ayna güncellenir; eskiler silinir.

**Ana mesaj:** Manifest'i elle değiştirirseniz sonraki revizyonda installer Pod'u onu yeniden yazar.

::: notes
Süre: 5 dk.
Bu D4: statik Pod yaşam döngüsü. Peki dosyayı kim yazar? Operator modeli devreye girer. Siz bir yapılandırma nesnesini değiştirirsiniz, örneğin APIServer. Bileşenin Operator'ı farkı görür ve yeni bir revizyon üretir: numaralı ConfigMap ve Secret'lar. Sonra installer-N-NODE Pod'u çalışır, root yetkisiyle çünkü /etc/kubernetes dizinine yazar; dosyaları static-pod-resources altına, manifest'i manifests dizinine koyar ve Completed olur. kubelet manifest'in değiştiğini görür, eski Pod'u durdurur, yenisini başlatır. En sonda API'deki ayna güncellenir ve revision-pruner eski revizyonları temizler.
Revizyon numarasını Operator'ın nesnesinden okuyabilirsiniz: kubeapiserver cluster nesnesinde status.latestAvailableRevision. LAB-09-01 Adım 3 bunu node'daki numaralı dizinlerle eşleştirir.
Mesaj: OpenShift'te bir bileşeni değiştirmenin yolu, o bileşenin Operator'ının sunduğu API'yi değiştirmektir; belgedeki ifadeyle global yapılandırma dosyasını değiştirerek değil.
Soru: installer Pod'ları neden root olarak çalışmak zorunda?
:::

## 16. Ayna Pod'u silmek statik Pod'u durdurmaz
<!-- type: compare -->

*Soru: kube-apiserver Pod'unu oc delete ile silsek ne olur?*

- oc delete pod kube-apiserver-NODE
- Yalnızca ayna kayıt silinir
- API'deki nesne gider
- kubelet yeniden oluşturur
- Dosya yerinde; ayna hemen geri gelir
- API sunucusu çalışır
- Kesinti olmaz
- Derste çalıştırılmaz
- Yalnızca sorulur; platforma dokunmayız
- /etc/kubernetes/manifests/ değişirse
- Pod'u durduran tek şey
- Dosyanın değişmesi ya da silinmesi
- Control plane bozulabilir
- Yanlış manifest API'yi düşürür
- Ya da Operator geri alır
- Sonraki revizyonda yeniden yazılır
- Desteklenmez
- Manifest'e elle dokunulmaz
- vs

**Ana mesaj:** İki işlem aynı görünür ama farklıdır: biri aynayı, öteki gerçek Pod'u etkiler.

::: notes
Süre: 4 dk.
Sınıfa sorun, kimse cevap vermeden çalıştırmayın: kube-apiserver Pod'unu oc delete ile silsek ne olur? Beklenen cevap: yalnızca API'deki ayna kayıt silinir; kubelet dosyaya bakar ve aynayı hemen yeniden oluşturur; API sunucusu çalışmaya devam eder, kesinti olmaz. Statik Pod'u gerçekten durduran tek şey /etc/kubernetes/manifests altındaki dosyanın değişmesi ya da silinmesidir.
Ama yine de çalıştırmayın: platform nesnesine gereksiz dokunmak kötü bir alışkanlıktır. Bu modülde statik Pod'lara dokunulmaz, D4'te de statik Pod silme çalıştırılmaz, yalnızca sorulur.
Öğrenci silerse: kısaca kurtarın ve mirror Pod kavramını yeniden anlatmak için fırsat yapın. Sağdaki kutu dosya değişimini gösteriyor: yanlış manifest control plane'i düşürür ya da Operator bir sonraki revizyonda değişikliği siler.
Soru: Peki Pod'u gerçekten durdurmak isteseydik hangi nesneyi değiştirirdik? Cevap: Operator'ın okuduğu yapılandırma nesnesini, M10 ve sonrasında.
:::

## 17. Statik mi, Deployment mı? Elle düzeltme geri alınır
<!-- type: cards -->

- Statik Pod: API'siz başlar
- etcd, kube-apiserver, scheduler ve controller manager; API kesintisinde yerinde kalır.
- Deployment: API'den sonra
- openshift-apiserver ve OAuth; olağan yuvarlanan güncelleme yeterli.
- Elle düzeltme geri alınır
- Console Deployment'ının kopya sayısını elle değiştirirseniz Operator geri yazar.
- Doğru yol: Operator'ın API'si
- Örneğin oc edit console.operator.openshift.io cluster (M10 ve sonrası).

**Ana mesaj:** Bir bileşeni değiştirmek için Operator'ın okuduğu nesneyi değiştirin; bileşenin kendisini değil.

::: notes
Süre: 2 dk.
İki soruyu kapatıyoruz. Neden bazıları statik Pod, bazıları Deployment? Statik Pod'lar API sunucusuna ihtiyaç duymadan başlayabilmesi gereken bileşenlerdir: etcd, API sunucusunun kendisi ve API kesintisinde de yerinde kalması gereken scheduler ile controller manager. openshift-apiserver ve OAuth, kube-apiserver ayağa kalktıktan sonra gelir; normal Deployment yeterli, böylece olağan yuvarlanan güncellemeden yararlanırlar.
Alt iki kart ilkeyi veriyor: Operator'ın yönettiği Deployment'ı elle değiştirirseniz geri alınır. Doğru yol Operator'ın sunduğu API'yi değiştirmek. Bunu bölüm 7'de desteklenmeyenler tablosunda da göreceksiniz.
Şimdi LAB-09-01: bu haritayı kendi cluster'ınızda dolduracaksınız.
Soru: Console Deployment'ında kopya sayısını 2 yapsam ne olur, kim geri alır?
:::

## 18. Çalışma sayfası: bileşen haritası, bozulursa ilk belirti
<!-- type: table -->

*Her satırı kendi cluster'ınızdan dolduracaksınız; son sütunu şimdilik boş bırakın.*

- Bileşen
- Namespace
- Statik / Deployment
- Operator
- Bozulursa ilk belirti
- kube-apiserver
- …
- etcd
- kube-scheduler
- openshift-apiserver
- authentication

**Ana mesaj:** Son sütuna gün sonunda, isteğin yolunu ve arıza haritasını gördükten sonra dönülür.

::: notes
Süre: 5 dk lab.
Lab öncesi çalışma sayfası. Her öğrenci beş satırı doldurur: bileşen, namespace'i, statik Pod ya da Deployment olduğu, yöneten Operator ve bozulursa ilk belirti. Son sütunu şimdilik boş bırakmalarına izin verin; S9'daki arıza haritasında bu sütuna döneceğiz.
Üç sütun komutla bulunur: oc get pods -n openshift-etcd gibi ve ownerReferences ile. İlk iki sütun hızla dolar; ownerReferences'a bakıp statik Pod ile Deployment'ı ayırmak asıl öğrenme.
Uyarı: ayna Pod'lara dokunmayın; yalnızca bakın.
Soru: Hangi satırda statik Pod mu yoksa Deployment mı olduğuna kararsız kalırsınız?
:::

## 19. LAB-09-01 — Control Plane Bileşen Keşfi
<!-- type: lab -->

- LAB-09-01
- Control Plane Bileşen Keşfi
- Süre
- 35 dk
- Ortam
- ENV-01 OpenShift Local
- Yetki
- kubeadmin · salt okunur
- Tür
- Rehberli
- Bu labda
- API'nin nabzı ve cluster tabanı (Adım 1)
- Statik Pod mu, Deployment mı: ownerReferences (Adım 2)
- Revizyonu izleyin: installer Pod'ları (Adım 3)
- Operator ↔ operand ↔ ClusterOperator (Adım 4)
- Liderlik kayıtları, API'yi kimin sunduğu (Adım 6-7)
- Adım 5 (etcd) birlikte, demo D2 ile
- Başarı ölçütü: Bileşen haritası dolu: her bileşen için namespace, çalışma biçimi, Operator ve ilk belirti; statik Pod'a dokunulmadı.

**Ana mesaj:** Bileşen haritası dolu: her bileşen için namespace, çalışma biçimi, Operator ve ilk belirti; statik Pod'a dokunulmadı.

::: notes
Süre: 30 dk lab.
Lab dosyası: labs/LAB-09-01-control-plane-component-discovery.md. Derste Adım 1-4 ve 6-7; Adım 5 (etcd) atlanır ve D2'de birlikte yapılır. Böylece lab tablosundaki 35 dakikadan sınıfta yaklaşık 30 dakika kullanılır; 3 + 3 saat modelinde LAB-09-01 Adım 5 ile Demo D2 birleşir ve yaklaşık 10 dakika kazanılır.
Başlamadan: cluster-admin gerekir; herkes oc whoami çıktısında kubeadmin görsün. LAB-16-05 ile aynı nesnelere bakılır ama soru farklıdır: orada OpenShift Local üretimden nerede ayrılır, burada bileşen ne iş yapar ve onu kim başlatır.
En sık hatalar: openshift-operator namespace'i ile operand namespace'ini karıştırmak; ayna Pod'u silmeyi denemek. Kısaltılabilir: Adım 7 (hangi API'yi hangi sunucu sunuyor). Çıktılar örnektir; Pod adları ve revizyon numaraları ilk provada doğrulanacak.
Soru: Adım 2'de ayna Pod'un sahibi hangi kind çıktı ve bu neyi kanıtlıyor?
:::

## 20. etcd çoğunluğu: üç üye üretim standardıdır
<!-- type: diagram -->

*Çoğunluk = ⌊n/2⌋ + 1; çift sayı dayanıklılığı artırmaz, yalnızca gereken onayı yükseltir.*

- 1 üye
- çoğunluk
- tolere edilen kayıp
- SNO · OpenShift Local
- 2 üye
- Anlamsız: tek üyeden iyi değil
- 3 üye
- Üretim standardı
- 4 üye
- Yalnız bare metal
- 5 üye

**Ana mesaj:** Tolerans 0, 0, 1, 1, 2: dördüncü üye toleransı artırmaz.

::: notes
Süre: 4 dk.
D5'in infografiği; tahtaya da yazdırın. Beş kutu: 1, 2, 3, 4, 5 üye. Her kutuda çoğunluk ve tolere edilen kayıp. Formül: yarısı artı bir. Sonuç: 0, 0, 1, 1, 2.
Çift sayı dayanıklılığı artırmaz: 2 üye 1 üyeden, 4 üye 3 üyeden daha dayanıklı değil; yalnızca çoğunluk için gereken üye sayısını yükseltir. OpenShift belgesi üretimde tam olarak üç control plane node'u kullanılmasını söyler; bare metal'de 4 veya 5'e ölçeklenebilir ama 4 node'lu control plane 3 node'la aynı toleransa sahiptir, iki eşzamanlı arızayı yalnızca 5 tolere eder.
OpenShift Local'da tek üye: çoğunluk 1, hiçbir arızayı tolere etmez. Yavaş disk etcd için en sinsi sorun; ölçüm ve ayar M19 ve M41'de.
Soru: etcd'yi 4 üyeye çıkarmak neden işe yaramaz?
:::

## 21. etcd'ye yalnızca API sunucuları bağlanır
<!-- type: diagram -->

*"API sunucuları" çoğuldur: üçü de etcd'ye doğrudan yazar.*

- oc · Web Console
istemciler
- Controller'lar · scheduler
API'yi watch eder
- kubelet
API'yi watch eder
- kube-apiserver
- Pod, Deployment, ConfigMap…
- openshift-apiserver
- Route, Project, BuildConfig…
- oauth-apiserver
- OAuth token, User…
- etcd
- tek doğruluk kaynağı
- kesikli: toplanmış (aggregated) API
- doğrudan yazar
- Controller, scheduler, kubelet etcd'ye bağlanmaz.
- etcdctl put/del desteklenmez.

**Ana mesaj:** Sınıfta "yalnızca kube-apiserver etcd'ye konuşur" denirse düzeltin.

::: notes
Süre: 3 dk.
Önemli düzeltme noktası. etcd'ye doğrudan bağlananlar yalnızca API sunucularıdır, ve bunlar çoğuldur: kube-apiserver; Route, Project, BuildConfig gibi kendi nesneleri için openshift-apiserver; OAuth token ve User için oauth-apiserver. İkinci ve üçüncü nesnelerini kube-apiserver üzerinden değil kendi etcd bağlantısıyla saklar.
Soldaki istemciler, controller'lar, scheduler ve kubelet etcd'yi API sunucusu üzerinden izler (watch) ve kendilerini istenen duruma getirir; hiçbiri etcd'ye bağlanmaz. Mor kesikli oklar toplanmış API: istemci yine kube-apiserver'a gelir, kimlik doğrulama ve yetkilendirmeden sonra istek arkadaki sunucuya aktarılır.
Gözlem: openshift-apiserver çökerse oc get pods çalışır ama oc get routes hata verir; belirti hangi API sunucusunun sorunlu olduğunu söyler. Uyarı: etcdctl put ve del API'nin doğrulama, admission ve denetim katmanlarını atlar, desteklenmez; bu modülde yalnızca member list, endpoint health ve endpoint status.
Soru: Scheduler etcd'ye nasıl erişir? Doğru cevap: erişmez, API'yi watch eder.
:::

## 22. Raft: tek lider, çoğunluk onayı; B düşerse yazma sürer
<!-- type: diagram -->

- üye A · LİDER
- yazmalar buradan geçer
- üye B
- üye C
- B düşer: A + C = 2/3, yazma sürer
- B ve C düşer: 1/3, yazma durur
- Örnek çıktı · 3 üyeli etcd, kayıtlı örnek (gerçek çalıştırma değil)
- etcdctl endpoint status --cluster -w table
- ENDPOINT                      IS LEADER  RAFT TERM  RAFT INDEX  RAFT APPLIED INDEX
- https://192.168.100.11:2379   false      4          285412      285412
- https://192.168.100.12:2379   true       4          285412      285412
- https://192.168.100.13:2379   false      4          285412      285412
- Term: kaçıncı seçim dönemi. Index: kaçıncı kayıt; üç üyede aynıysa herkes aynı noktada. Üç üyede yalnızca biri IS LEADER true olur.

**Ana mesaj:** Çok node'lu çıktılar kayıtlı örnektir; ENV-07/08 kanıtı gelince gerçekle değişir.

::: notes
Süre: 3 dk.
Raft'ı üç kutuyla anlatın. Bütün yazmalar liderden geçer; lider yazmayı üyelerin çoğunluğu onaylayınca kalıcı sayar. Lider düşerse kalan üyeler yeni lider seçer.
Sağdaki iki kutu sınıfa sorulan soruyu cevaplıyor: bir üye giderse? Üç üyede bir kayıp: A ile C iki, çoğunluk var, yazma sürer. İki üye giderse: çoğunluk yok, yazmalar durur; okumalar ancak API sunucusunun önbelleğinden kısmen yanıtlanabilir; pratikte cluster yönetilemez.
Alttaki pencere örnek çıktıdır, gerçek çalıştırmadan alınmadı ve çok node'lu ortam kurulunca gerçek kanıtla değişecek; bunu mutlaka sesli söyleyin. Üç üyede yalnızca bir satırda IS LEADER true. OpenShift Local'da tek üye var; kendi kendinin lideri.
Soru: Raft term ve index değerlerini üç satırda aynı görürseniz ne anlarsınız?
:::

## 23. Demo D2: etcd'ye bakış, yalnızca okuma (5 dk)
<!-- type: flow -->

*etcd Pod'unun etcdctl container'ında yalnızca okuma alt komutları çalışır.*

- etcdctl member list
- 1 · Üyeler
- OpenShift Local'da tek satır: tolerans sıfır.
- endpoint status
- 2 · Durum
- IS LEADER, RAFT TERM, INDEX, QUOTA sütunları.
- kayıtlı örnek
- 3 · Kayıtlı çıktı
- Üç üyeli örnek: yalnız biri lider.
- quorum tablosu
- 4 · Tahtaya yazın
- 1, 2, 3, 4, 5 üye → tolerans 0, 0, 1, 1, 2.

**Ana mesaj:** put, del, defrag, snapshot restore demo kapsamı dışında: ekranda yazmayın, öğrenciler kopyalar.

::: notes
Süre: 5 dk.
Eğitmen demosu D2, yaklaşık beş dakika; LAB-09-01 Adım 5'in birlikte yapılan halidir. etcd Pod'unu bulun, oc rsh ile etcdctl container'ında member list ve endpoint status komutlarını yazın.
member list tek satır: OpenShift Local'da etcd tek üyeli, tolerans sıfır. endpoint status: IS LEADER true tek üye kendi kendinin lideri; RAFT TERM ve INDEX; QUOTA yaklaşık 8,6 GB, çünkü etcdctl ondalık birimle yazar: 8 GiB sınır. 5.0'da 16 GiB'a kadar artırılabilir; 4.22'de artırma Teknoloji Önizlemesi.
Sonra kayıtlı 3 üyeli çıktıyı gösterin ve bunun bir örnek olduğunu açıkça söyleyin. Tahtaya quorum tablosunu yazdırın: 1, 2, 3, 4, 5 üye için çoğunluk 1, 2, 2, 3, 3 ve tolerans 0, 0, 1, 1, 2.
Uyarı: put, del, defrag, snapshot restore çalıştırmayın.
Soru: Bir üye giderse? İki üye giderse?
:::

## 24. API üç yoldan sunulur; istemci hep kube-apiserver'a gelir
<!-- type: table -->

*Çekirdek grup /api/v1; adlandırılmış gruplar /apis/GRUP/SÜRÜM.*

- Yol
- Kim saklar ve sunar
- Örnek
- Nasıl görülür
- Yerleşik
- kube-apiserver
- v1 Pod, apps/v1 Deployment
- oc get apiservices: Local
- CRD ile genişletme
- kube-apiserver; nesne etcd'de
- config.openshift.io ClusterOperator
- APIService yine Local
- Toplanmış (aggregated)
- Arkadaki API sunucusu; etcd'ye doğrudan
- route.openshift.io → openshift-apiserver
- SERVICE sütunu bir Service

**Ana mesaj:** openshift-apiserver çökerse oc get pods çalışır, oc get routes hata verir.

::: notes
Süre: 3 dk.
5.5'in kısa hali; zaman daralırsa aggregated API kısmı README'ye bırakılır. Kubernetes API'si REST tabanlı; kaynaklar gruplara ve sürümlere ayrılır: çekirdek grup /api/v1 altında Pod, Service, Node; adlandırılmış gruplar /apis/GRUP/SÜRÜM altında, örneğin apps/v1, route.openshift.io/v1, config.openshift.io/v1.
Üç yol var. Yerleşik: kube-apiserver sunar. CRD: kube-apiserver sunar, nesne etcd'de, ClusterOperator gibi. Toplanmış API: arkadaki başka bir API sunucusu sunar ve kendi nesnelerini etcd'de doğrudan saklar; oc get apiservices çıktısında SERVICE sütunu Local değil, openshift-apiserver gibi bir Service gösterir.
İstemci yine kube-apiserver'a gelir; kimlik doğrulama ve yetkilendirmeden sonra istek arkadaki sunucuya aktarılır. Bu yüzden belirti hangi API sunucusunun sorunlu olduğunu söyler. Keşif komutları: oc api-versions, oc api-resources, oc explain.
Soru: oc get routes hata verirken oc get pods çalışıyorsa hangi bileşene bakarsınız?
:::

## 25. Bir isteğin 11 durağı: oc create deployment
<!-- type: diagram -->

- İstemci
- oc · kubeconfig · TLS
- API uç noktası
- api :6443 · yük dengeleyici
- Kimlik doğrulama
- 401 Unauthorized
- Yetkilendirme
- RBAC · 403 cannot
- Admission
- mutating → validating
- etcd'ye yazma
- 201 Created
- Denetleyiciler
- Deployment → RS → Pod
- Scheduler
- filtrele · puanla · bağla
- kubelet
- sandbox · CNI Pod IP
- CRI-O + crun
- Pulled · Created · Started
- Durum raporu
- Running · EndpointSlice
- Her durakta bir kanıt komutu; belirti hangi durakta kesildiğini söyler.

**Ana mesaj:** İstemcinin işi 6. durakta biter: oc create döndüğünde henüz hiçbir container çalışmıyor.

::: notes
Süre: 6 dk.
Bu D6, modülün ana görseli. Komut: oc create deployment journey --image=ubi10/httpd-24 --port=8080. Onbir durak.
1 istemci: oc, kubeconfig'ten sunucuyu ve kimliği okur, TLS ile bağlanır. 2 API uç noktası: api adı 6443'te yük dengeleyiciden kube-apiserver'a; cluster içi bileşenler api-int kullanır. 3 kimlik doğrulama: sertifika, servis hesabı token'ı ya da sha256~ OAuth token'ı; başarısızsa 401. 4 yetkilendirme: RBAC; başarısızsa 403 ve mesajda cannot create resource. 5 admission: önce mutating, şema doğrulama, sonra validating; reddi yine 403 ama mesajı farklı. 6 etcd'ye yazma: istemci 201 Created alır, istemcinin işi biter; istenen durum kaydedilmiştir. 7 denetleyiciler: Deployment denetleyicisi ReplicaSet açar, o da Pod; bu Pod'lar da admission'dan geçer, SCC burada güvenlik bağlamını ekler. 8 scheduler: filtreler, puanlar, nodeName yazar. 9 kubelet: kendi node'una atanmış Pod'u görür, CRI-O'dan sandbox ve container ister, CNI Pod IP'sini verir. 10 CRI-O image çeker, crun ile container'ı oluşturur ve başlatır; conmon izler. 11 kubelet durumu yazar; Service varsa EndpointSlice'a Pod IP'si eklenir.
Renkler fazlar: gri istemci ve uç nokta, mor kimlik, turuncu admission, kırmızı etcd, mavi denetim, yeşil node. Slaydı bu diyagramla açıp kapatın.
Soru: Durak 6'dan sonra oc create komutu döndüğünde Pod çalışıyor mudur?
:::

## 26. Her durakta bir kanıt komutu: LAB-09-02'nin iskeleti
<!-- type: table -->

- Durak
- Kanıt komutu
- Neye bakarsınız
- İstemci → API
- oc create … -v=6
- POST …/deployments … 201 Created
- Yetkilendirme
- oc auth can-i create deployments
- yes ya da no; 403 cannot create
- Admission
- oc get pod POD -o yaml
- openshift.io/scc, runAsUser, limit-ranger
- etcd'ye yazma
- oc get deployment journey -o jsonpath
- metadata.uid ve creationTimestamp
- Denetleyiciler
- oc get rs,pod -l app=journey
- ownerReferences: Deployment → RS → Pod
- Scheduler
- oc get events --field-selector …
- Scheduled event ve nodeName
- kubelet + CRI-O
- crictl pods --name journey
- Pulling → Pulled → Created → Started
- EndpointSlice
- oc get endpointslices -l …
- ENDPOINTS sütununda Pod IP'si

**Ana mesaj:** -v=6 yeterli: -v=8 ve -v=9 gövdeleri yazar, token görünebilir.

::: notes
Süre: 4 dk.
Kanıt tablosu, LAB-09-02'nin iskeleti. Dikkat: bu tablonun sekiz satırlık numaraları, bir önceki slayttaki 11 durağın numaraları değil; ikisini karıştırmayın. Teşhis ipucundaki numaralar 11 durak listesine aittir.
Satır satır: istemciden API'ye -v=6 ile POST ve 201 Created satırı; yetkilendirme için oc auth can-i ve başka kullanıcı adına dash dash as; admission izleri Pod YAML'ında; etcd'ye yazma kanıtı nesnenin uid ve oluşturulma zamanı, etcd'ye doğrudan bakılmaz; denetleyiciler için ownerReferences zinciri; scheduler için Scheduled event ve nodeName; kubelet ve CRI-O için event sırası ve node'da crictl pods; EndpointSlice için ENDPOINTS sütunu.
Güvenlik: -v=6 yalnızca istek satırını ve yanıt kodunu yazar. -v=8 ve -v=9 istek ve yanıt gövdelerini yazar; bir Secret okuyan komutta içerik ekrana dökülür. Başlıklardaki kimlik bilgisinin maskelendiğine güvenmeyin. oc whoami -t de token yazar; ekran paylaşımında ve evidence altında yalnızca -v=6 ve maskelenmiş çıktı.
Soru: Hangi kanıt etcd'ye doğrudan bakmadan etcd'ye yazıldığını gösterir?
:::

## 27. Belirti, isteğin hangi durakta kesildiğini söyler
<!-- type: diagram -->

- Unauthorized
- 3 · kimlik doğrulama
- cannot create resource
- 4 · yetkilendirme (RBAC)
- exceeded quota · maximum … usage
- 5 · admission
- Deployment var
- ReplicaSet'te FailedCreate
- 7 · Pod admission'a takıldı
- Pending
- FailedScheduling event'i
- 8 · scheduler'ın filtresi
- hiç event yok
- 8 · scheduler çalışmıyor olabilir
- ContainerCreating
- uzun sürüyor
- 9-10 · ağ ya da image
- CrashLoopBackOff
- container başladı, çıktı
- uygulama ya da güvenlik bağlamı (M08)

**Ana mesaj:** Numaralar 11 duraklı listeye aittir; belirtiyi gördüğünüzde durağı, durağın bileşenini bilirsiniz.

::: notes
Süre: 4 dk.
Bu D6'nın ikinci yarısı: istek yolu bir teşhis haritasıdır. Soldaki belirti, sağdaki durak.
401 ise 3. durak, kimlik doğrulama. 403 ve mesajda cannot create resource ise 4. durak, RBAC. 403 ve exceeded quota ya da maximum usage ise 5. durak, admission. Deployment var ama ReplicaSet'te FailedCreate varsa, 7. durakta oluşturulan Pod admission'a takılmıştır: hatayı siz görmezsiniz, ReplicaSet denetleyicisi görür. Pod Pending ve FailedScheduling event'i varsa scheduler'ın filtresi; Pending ve hiç event yoksa scheduler çalışmıyor olabilir. ContainerCreating uzun sürüyorsa 9-10, ağ ya da image. CrashLoopBackOff ise container başlamış, uygulama çıkmıştır; bu M08.
Sınıfa sorun: scheduler çökerse çalışan Pod'lara ne olur? Hiçbir şey; yalnızca yeni Pod'lar Pending kalır ve event'leri olmaz.
Bu slayt LAB-09-05 challenge'ının da haritasıdır; bilet çözerken bu sütundan başlayın.
Soru: Pending ve hiç event yoksa ilk komutunuz ne olur? Cevap: oc get co kube-scheduler.
:::

## 28. Demo D3: isteği canlı izlemek, iki terminal (8 dk)
<!-- type: flow -->

*İstemcinin işi bitti; gerisini cluster'ın içindeki bileşenler yaptı.*

- oc get events -w
- 1 · Terminal 1
- Event'leri izleyin: ayrı bir demo projesinde.
- create … -v=6
- 2 · Terminal 2
- oc create deployment; POST ve 201 Created satırı.
- Scheduled · Pulled
- 3 · Event zinciri
- Controller → ReplicaSet → scheduler → kubelet.
- get pod -o yaml
- 4 · Pod YAML'ı
- nodeName, openshift.io/scc, managedFields.

**Ana mesaj:** Yalnızca -v=6; -v=8 ve -v=9 asla: token ve gövde ekrana düşer. Sonunda projeyi silin.

::: notes
Süre: 8 dk.
Eğitmen demosu D3, yaklaşık sekiz dakika. İki terminal: birincide yeni bir demo projesinde oc get events -w; ikincide oc create deployment demo ile -v=6 ve grep POST. Büyük yazı tipi kullanın.
İkinci terminalde POST satırı 201 Created: istemcinin işi bitti. Birinci terminalde ScalingReplicaSet, SuccessfulCreate, Scheduled, Pulling, Pulled, Created, Started; her satırın kaynağını söyleyin: Deployment controller, ReplicaSet controller, scheduler, kubelet. Bu sıra sıra şemasındaki duraklar.
Sonra Ctrl+C ile durdurup Pod YAML'ında üç alan gösterin: nodeName scheduler'ın yazdığı, openshift.io/scc annotation'ı admission'ın yazdığı (restricted-v2 beklenir), runAsUser admission'ın projenin UID aralığından seçtiği. managedFields ile nesneye kimlerin dokunduğunu gösterin: kube-controller-manager, kubelet; siz Pod'a hiç dokunmadınız. Çıktılar örnektir.
Demo sonunda oc delete project ile demo projesini silin. Uyarı: -v=8 veya -v=9 çalıştırmayın.
Soru: Pod'un nodeName alanını kim doldurdu?
:::

## 29. Admission hunisi: geniş girişten dar etcd kapısına
<!-- type: diagram -->

- İstek: POST · PUT · PATCH · DELETE
- Kimlik doğrulama → Yetkilendirme (RBAC)
- MUTATING: LimitRanger · SCC · ServiceAccount · DefaultStorageClass · webhook
- Şema doğrulama
- VALIDATING: ResourceQuota · LimitRanger · SCC · PodSecurity · ValidatingAdmissionPolicy · webhook
- etcd
- 403 cannot … resource
- 403 exceeded quota · maximum … usage · SCC
- Önce değiştirir, sonra reddeder

**Ana mesaj:** Okuma istekleri (GET, LIST, WATCH) admission'dan geçmez; yalnızca yazan istekler geçer.

::: notes
Süre: 5 dk.
Bu D7: admission hunisi. Kabul denetimi, kimliği doğrulanmış ve yetkilendirilmiş bir isteğin, nesne etcd'ye yazılmadan önce cluster politikalarına uyduğunu denetleyen ve gerekirse nesneyi değiştiren aşama. Eklentiler zincir halinde çalışır; biri reddederse bütün zincir durur ve hata döner.
Sıra: kimlik doğrulama, yetkilendirme, mutating evre, şema doğrulama, validating evre, etcd. Üstte geniş giriş: bütün yazan istekler. Altta dar: etcd'ye yazılanlar. İki kırmızı ok iki reddi gösteriyor: yetkilendirmede 403 cannot, validating evrede kota, sınır ya da SCC reddi.
Belgedeki varsayılan eklenti listesi iki sürümde aynı. Ama liste her şeyi kapsamaz: PodSecurity ve ValidatingAdmissionPolicy listede yok ama etkindir. Okuma istekleri admission'dan geçmez.
Webhook'larla ve ValidatingAdmissionPolicy ile kendi kurallarınızı yazmak M33-A'nın konusu. MutatingAdmissionPolicy 4.22'de yalnızca Teknoloji Önizlemesi feature set'inde, 5.0'da varsayılan feature set'te açık; belgedeki resmî destek ifadesi doğrulanamadı.
Soru: Bir GET isteği admission'a takılır mı?
:::

## 30. Mutating değiştirir, validating kabul ya da ret verir
<!-- type: compare -->

*LimitRanger ve SCC iki evrede de yer alır: önce varsayılan ekler, sonra sınırı denetler.*

- MUTATING · değiştirir
- LimitRanger
- Yazılmamış istek ve limit için varsayılan ekler
- SCC
- UID, SELinux etiketi, fsGroup doldurur
- ServiceAccount
- Pod'a servis hesabını ekler
- Webhook
- Dış mutating kuralı çağırır
- VALIDATING · kabul ya da ret
- ResourceQuota
- Kota aşılıyor mu?
- Üst sınır aşılıyor mu?
- Hiçbir SCC'ye uymuyorsa ret
- PodSecurity, VAP
- Pod Security Admission ve ValidatingAdmissionPolicy
- ve

**Ana mesaj:** Şema doğrulaması iki evrenin arasındadır: değişmiş nesne API şemasına uyuyor mu?

::: notes
Süre: 3 dk.
Mutating evre nesneyi değiştirebilir: LimitRanger kaynak yazılmamış container'a varsayılan istek ve limit ekler; SCC eklentisi Pod'a hangi SCC'nin uygulanacağını seçip güvenlik bağlamını, yani UID, SELinux etiketi ve fsGroup'u doldurur; ServiceAccount eklentisi servis hesabını ekler; mutating webhook'lar dış kuralları çağırır.
Validating evre yalnızca kabul ya da ret verir: ResourceQuota kotayı, LimitRanger üst sınırı, SCC uyumu, Pod Security Admission ve ValidatingAdmissionPolicy politikaları denetler. LimitRanger ve SCC iki evrede de yer alır.
Pod Security Admission ve SCC birlikte çalışır: OpenShift'te PSA global olarak enforce privileged, warn ve audit için restricted ile çalışır; namespace etiketleri SCC izinlerine göre otomatik eşitlenir. Asıl ret kararını SCC verir; ayrıntı M10-A.
Soru: Hangi eklenti hem mutating hem validating evrede yer alır?
:::

## 31. İki 403, iki ayrı durak: ayırt eden mesajdır
<!-- type: table -->

*Tam metin ortama göre değişir; ayırt edici kelimelere bakın: cannot ↔ maximum, quota, SCC.*

- Mesajda
- Aşama
- Kim reddetti
- User "…" cannot create resource "pods" …
- Yetkilendirme
- RBAC
- maximum cpu usage per Container is 500m, but limit is 1
- Admission, validating
- LimitRanger
- exceeded quota: …, requested: …, used: …, limited: …
- ResourceQuota
- must specify requests.cpu for: …
- unable to validate against any security context constraint
- SCC

**Ana mesaj:** Deployment'ta ret çıktısını siz görmezsiniz: ReplicaSet event'inde FailedCreate yazar.

::: notes
Süre: 4 dk.
Sınıfa sorun: iki 403 aldınız, hangisi yetki hangisi kural? Cannot create resource içeren RBAC, yetkilendirme. Maximum usage, exceeded quota, must specify requests ya da security context constraint içeren admission.
İlk satırın biçimi Kubernetes RBAC'a, LimitRanger ve ResourceQuota satırları Kubernetes kaynak kodundaki ileti şablonlarına dayanır; tam metin ortama göre değişir.
Kritik nokta: bir Deployment'ın Pod'u admission'a takıldığında hatayı siz görmezsiniz. Pod'u oluşturmaya çalışan ReplicaSet denetleyicisi görür; mesaj ReplicaSet'in event'lerinde, FailedCreate olarak çıkar. LAB-09-05'te bunu avlayacaksınız. LAB-09-02 Bölüm B'de iki reddi yan yana üreteceksiniz, bu yüzden Adım 7 ve 9 atlanamaz.
Sık hata: admission reddini RBAC reddiyle karıştırmak; iki iletiyi yan yana tahtaya yazın.
Soru: Deployment oluştu ama Pod yok, hata da yok. Mesajı nerede ararsınız?
:::

## 32. Pod YAML'ında admission'ın izleri
<!-- type: diagram -->

*Siz yalnızca image ve port yazdınız; örnek çıktı: değerler ve UID ortama göre değişir.*

- Örnek çıktı · oc get pod POD -o yaml (kısaltılmış)
- metadata.annotations:
-   openshift.io/scc: restricted-v2
-   kubernetes.io/limit-ranger: "LimitRanger plugin set: …"
- spec.containers[0]:
-   resources: limits, requests (LimitRange varsayılanı)
-   securityContext.runAsUser: 1000650000
-   securityContext.allowPrivilegeEscalation: false
- openshift.io/scc
- SCC eklentisi ekler
- runAsUser
- Projenin UID aralığından
- limit-ranger
- Yalnızca projede LimitRange varsa
- kubeadmin ile doğrudan oluşturulan Pod anyuid alabilir (doğrulanmalı): lab 02'de --as=developer kullanılır.

**Ana mesaj:** Sıradan bir Deployment'ın Pod'u genellikle restricted-v2 SCC'sini alır.

::: notes
Süre: 3 dk.
Değişikliğin izleri Pod YAML'ındadır. Siz image ve port yazdınız; Pod'a bakınca SCC annotation'ı openshift.io/scc: restricted-v2, projede LimitRange varsa kubernetes.io/limit-ranger annotation'ı ve varsayılan resources, ve namespace'in UID aralığından gelen runAsUser. Hepsi örnek değerlerdir.
Kim oluşturduysa SCC'si odur: SCC eklentisi Pod'u isteği yapan kullanıcı ve Pod'un servis hesabı için izin verilen SCC'ler arasından seçer. Deployment'ın Pod'larını ReplicaSet denetleyicisi oluşturduğu için projenin varsayılan servis hesabıyla değerlendirilir ve genellikle restricted-v2 alır. kubeadmin ile doğrudan oc run ya da oc apply Pod'u yaparsanız cluster-admin'in SCC kümesinde anyuid öncelikli olabilir; bu provada gözlenecek. LAB-09-02'de doğrudan Pod oluşturan adımlarda bu yüzden dash dash as developer var.
restricted-v3 da belgede tanımlı; hostUsers false belirtmeyen sıradan bir Pod restricted-v2 alır.
Soru: Pod YAML'ında hangi üç alan admission'ın eseridir?
:::

## 33. LAB-09-02 — Bir İsteğin Yolculuğu
<!-- type: lab -->

- LAB-09-02
- Bir İsteğin Yolculuğu
- Süre
- 45 dk
- Ortam
- ENV-01 · A: ENV-00 de
- Yetki
- A developer · B-C kubeadmin
- Tür
- Rehberli
- Bu labda
- A: oc create deployment -v=6 ile isteği izleyin
- Pod YAML'ında SCC, UID ve LimitRange izlerini bulun
- B: iki ret üretin, iki 403'ü ayırt edin (--as)
- C: aynı container'ı node'un gözünden görün (crictl)
- Her durak için bir kanıt satırı toplayın
- Temizlik: m09 projesini silin
- Başarı ölçütü: Her durak için kanıt satırı var; iki 403 mesajdan ayırt edildi; -v=8 ve -v=9 kullanılmadı, token ekrana düşmedi.

**Ana mesaj:** Her durak için kanıt satırı var; iki 403 mesajdan ayırt edildi; -v=8 ve -v=9 kullanılmadı, token ekrana düşmedi.

::: notes
Süre: 45 dk lab.
Lab dosyası: labs/LAB-09-02-journey-of-a-request.md. Atlanamaz: Adım 5 (admission izleri), Adım 7 ve 9 (iki 403 farkı). Adım 11 (denetim günlüğü) isteğe bağlı; sınıfta yapmayın.
Uyarı kutusunu sesli okuyun: -v=8 ve -v=9 gövdeleri yazar ve token görünebilir. Olduysa: oc logout ile token'ı geçersiz kılın, yeniden giriş yapın, ekran görüntüsünü silin. Her yeni terminalde PROJECT ve NODE değişken satırlarını yeniden çalıştırın.
Adım 9'u kubeadmin olarak dash dash as olmadan çalıştıran öğrenci farklı bir SCC görür; neden --as=developer olduğunu açıklayın. Bölüm C'de crictl için komutlar tek seferlik dash dash chroot /host biçiminde; oc'nin 'To use host binaries, run chroot /host' satırını ekranda gösterin.
Sandbox öğrencileri yalnızca Bölüm A'yı yapar. Çıktılar örnektir; -v=6 log biçimi ve ret iletilerinin tam metni ilk provada doğrulanacak.
Soru: Bölüm B'deki iki 403'ü mesajındaki hangi kelimeler ayırdı?
:::

## 34. Gün 1 özeti: istek yolu bir teşhis haritasıdır
<!-- type: stack -->

- Control plane
- kube-apiserver · etcd · scheduler · controller-manager
- Operator modeli
- Her bileşenin bir Operator'ı; elle düzeltme geri alınır
- İstek yolu
- 11 durak; belirti kesildiği durağı söyler
- Admission
- Mutating değiştirir, validating reddeder; iki ayrı 403
- Hatırlatma
- Atlanamaz
- Statik Pod'a dokunulmaz · yalnızca API sunucuları etcd'ye bağlanır · -v=6
- Yarın
- CVO, ClusterOperator, OLM; sonra node, RHCOS ve MCO

**Ana mesaj:** Gün 1'in ölçüsü: belirtiyi gördüğünüzde isteğin hangi durakta kesildiğini söyleyebilmek.

::: notes
Süre: 3 dk.
Gün 1'i dört katmanda toplayalım. Control plane: dört Kubernetes bileşeni ve OpenShift servisleri. Operator modeli: her bileşenin bir Operator'ı var ve elle düzeltme geri alınır. İstek yolu: 11 durak, belirti hangi durakta kesildiğini söyler. Admission: mutating değiştirir, validating reddeder; iki ayrı 403.
Sağdaki kutu hatırlatma: statik Pod'a dokunulmaz; yalnızca API sunucuları etcd'ye bağlanır; -v=6 dışına çıkılmaz.
Çalışma sayfasının son sütununa yarın dönülür. Gün 1'in başarı ölçüsü: bir belirtiyi gördüğünüzde isteğin hangi durakta kesildiğini söylemek.
Soru: Bugün öğrendiklerinizden hangisini yarın ekibinize ilk anlatırsınız?
:::

## 35. Yarın için üç iş: temizlik, hazırlık, notlar
<!-- type: diagram -->

- Temizlik
- m09-* projeleri silinsin; openshift-debug-* geçici namespace kalmasın.
- oc get projects -o name | grep m09
- Yarın hazırlığı
- VM ve crc start ders başlamadan 20 dk önce; kubeadmin parolası elinizde.
- crc status
- field-notes.md
- Takıldığınız yeri ve gerçek çıktıyı yazın; token ve parola olmasın.
- ~/m09/ altında not dosyaları

**Ana mesaj:** Her gün sonunda silmeden önce oc whoami ve oc project -q; sonra crc stop.

::: notes
Süre: 2 dk.
Gün 1 bitiyor. Üç iş: temizlik, yarına hazırlık, notlar. Temizlik: oc get projects ile grep m09 ve openshift-debug namespace'lerini kontrol ettirin; LAB-09-02 Temizlik adımını yapmış olsunlar.
Yarın hazırlığı: instance'ı ders başlamadan 20 dakika önce başlatın; crc start 10 ile 25 dakika sürebilir, ölçülmedi. Yarın ilk iş D1'in dört komutunu herkes kendi cluster'ında çalıştıracak.
field-notes.md: sahibinin kendi öğrenirken aldığı not dosyası; takıldığınız yeri, gerçek çıktıyı ve süreleri yazın, sırları değil. Bu notlar materyale geri beslenir.
Gün sonunda crc stop ve VM durdurma: TERMINATED görmeden kimse ayrılmasın.
Soru: Bugün hangi komut sizi en çok şaşırttı?
:::

## 36. Gün 2: D1'in dört komutunu herkes çalıştırsın
<!-- type: flow -->

*Instance yeni açıldıysa Progressing=True görebilirsiniz: arıza değil, bekleyin.*

- oc get clusterversion
- 1 · Sürüm
- AVAILABLE True olmalı.
- oc get co
- 2 · Platform
- Satırlar True False False.
- oc get nodes -o wide
- 3 · Node
- Tek node Ready.
- get --raw readyz
- 4 · API sağlığı
- Son satır readyz check passed.

**Ana mesaj:** Bugünkü sorular: platformu kim ayakta tutuyor, node'un içinde ne var?

::: notes
Süre: 5 dk.
Gün 2 açılışı, beş dakika. D1'in dört komutunu herkes kendi cluster'ında çalıştırsın; bundan sonra her derse bu dört komutla başlıyoruz. Progressing=True gören olursa instance yeni açılmıştır; bekleyin, bu günün ilk dersi olur: Progressing arıza değildir.
Durumu kontrol eden komut: oc get co --no-headers ile awk filtresi; boş çıktı cluster'ın kararlı olduğu anlamına gelir. Kararsız cluster'da D4'ü yapmayın.
Hazırlık: oc debug araç image'ının önceden çekilmesi gerekir; ilk oc debug node çalıştırmasında bekleme olmaması için ders öncesi bir kez oc debug node ile chroot /host true çalıştırın ve openshift-debug namespace'i kalmadığını kontrol edin.
Soru: Dünden bu yana cluster'ınızda değişen bir şey var mı? Kaç ClusterOperator satırınız var?
:::

## 37. Operator modeli ve node'un içi
<!-- type: section -->

- BÖLÜM 02
- Gün 2: platformu kim ayakta tutuyor, node'un içinde ne var ve nasıl yapılandırılıyor?
- Uzlaştırma ve lider seçimi
- CVO, ClusterOperator, OLM
- Node: kubelet, CRI-O, RHCOS
- Ignition ve Machine Config Operator
- Topolojiler ve arıza → bileşen haritası

::: notes
Süre: 2 dk.
Gün 2'nin haritası. Önce Operator modeli: uzlaştırma döngüsü ve lider seçimi, sonra CVO, ClusterOperator ve OLM. Sonra node: kubelet, CRI-O, RHCOS. Sonra Ignition ve MCO. Gün sonunda topolojiler ve arıza haritası ile challenge.
Atlanamaz olan: ClusterOperator koşul matrisi ve elle düzeltmenin geri alındığı. D4 yalnızca sizin instance'ınızda yapılır.
Soru: oc get co çıktısındaki her satırı kim yönetiyor, kim gözlüyor? Tahmin edin.
:::

## 38. Uzlaştırma döngüsü ve lider seçimi
<!-- type: diagram -->

*Aynı döngü: Deployment denetleyicisinden Operator'lara; liderliği bir Lease belirler.*

- İstenen durum
- spec
- Gerçek durum?
- status, nesneler
- En küçük adım
- farkı kapat
- Bekle
- watch
- fark var
- her denetleyici, her Operator
- Lider seçimi: aynı anda tek etkin kopya
- kopya 1 · LİDER
- kopya 2 · bekler
- kopya 3 · bekler
- Lease
- holderIdentity
- oc get lease -n openshift-kube-scheduler
- Node kalp atışı: kube-node-lease namespace'inde her node için bir Lease.

**Ana mesaj:** Operator'ın yönettiği alanı elle değiştirirseniz bir sonraki döngüde geri alınır.

::: notes
Süre: 3 dk.
Bu D8. Kubernetes'teki her denetleyici aynı döngüyü çalıştırır: istenen durumu oku, gerçek durumu oku, farkı kapatacak en küçük adımı at, tekrarla. OpenShift'in Operator'ları aynı döngüyü daha büyük nesneler için çalıştırır: bir API sunucusu, bir etcd kümesi, bir Web Console.
Sonuç iki katmanlı: Operator'ın yönettiği bir Pod'u silerseniz önce ReplicaSet yeni Pod açar; Operator da Deployment'ın kendisini istenen durumda tutar. Operator'ın yönettiği alanı elle değiştirirseniz bir sonraki döngüde geri alınır; bunu D4'te canlı göreceksiniz.
Sağdaki lider seçimi: kube-controller-manager ve kube-scheduler HA cluster'da üç node'da çalışır ama aynı anda tek lider olur; lider bir Lease nesnesini düzenli olarak yeniler, yenileyemezse başka bir kopya liderliği alır. Kanıt: oc get lease openshift-kube-scheduler namespace'inde HOLDER sütunu. kube-node-lease'teki Lease'ler node kalp atışıdır; yenilenmezse node bir süre sonra NotReady olur. Tek node'da lider değişimi gözlenemez; kayıtlı kanıt.
Soru: İki controller'ın aynı ReplicaSet için aynı anda Pod açması neden kabul edilemez?
:::

## 39. İki şerit: CVO platformu, OLM eklentileri yönetir
<!-- type: diagram -->

- CVO
- platform
- OLM
- eklenti
- Release image
- payload
- sürekli uygular
- ClusterOperator'lar
- etcd · console · …
- ClusterVersion
- durum özeti
- oc get co
- Cluster sürümüyle birlikte güncellenir; kaldırılamaz.
- Katalog
- paketler, kanallar
- CSV · abonelik
- Eklenti: Virtualization · GitOps
- kendi kanalıyla güncellenir
- oc get csv -A
- Yönetici kurar; kaldırılabilir.
- OLM de bir ClusterOperator

**Ana mesaj:** OLM, cluster Operator'larını yönetmez; OLM'in kendisi bir ClusterOperator'dır.

::: notes
Süre: 4 dk.
Bu D9: iki şeritli model. Belge OpenShift'teki Operator'ları amaçlarına göre ikiye ayırır ve her grubun ayrı bir sistemle yönetildiğini söyler.
Üst şerit CVO, Cluster Version Operator. Release image bir OpenShift sürümünün bütün bileşen image'larını ve manifest'lerini taşır. CVO manifest'leri belirli bir sırayla uygular, uyguladıklarını sürekli istenen durumda tutar, her ClusterOperator'ın durumunu toplayıp ClusterVersion'da özetler. Kanıt: oc get co. Sürümü cluster'la birliktedir; kaldırılamaz, capability ile hiç kurulmayabilir.
Alt şerit OLM. Katalogdan siz kurarsınız; nesneler Subscription ve ClusterServiceVersion; örnekler OpenShift Virtualization, GitOps, Pipelines; kendi kanalıyla güncellenir; kaldırılabilir. Kanıt: oc get csv -A. OLM'in kendisi ise bir cluster Operator'ı, yani üst şeritte yer alır; OLM v1 için ayrıca olm ClusterOperator'ı vardır. Kurulum ve OLM ayrıntısı M10-B'de.
Sınıfa sorun: CVO durursa cluster durur mu? Hayır, çalışan bileşenler çalışır; ama sürüm güncellemesi ve platform nesnelerinin uzlaştırılması durur, elle değişiklikler geri alınmaz.
Soru: oc get co listesinde görünmeyen bir Operator'ın durumuna nereden bakarsınız?
:::

## 40. ClusterOperator koşul matrisi: dört renk, dört anlam
<!-- type: diagram -->

*Her ClusterOperator Available, Progressing, Degraded taşır; en sık kombinasyonlar:*

- Available
- Progressing
- Degraded
- Anlam
- İlk bakış
- True
- False
- Sağlıklı, kararlı
- Bir şey yapmayın
- Değişiklik ya da güncelleme sürüyor: arıza değil
- Bekleyin; Progressing mesajı
- Çalışıyor ama sağlıksız (örn. 3 Pod'dan biri çöküyor)
- Degraded mesajı → relatedObjects
- Değişiklik sürerken sorun kalıcılaştı
- Mesajlar ve operand Pod'ları
- —
- Bileşen çalışmıyor: hemen müdahale
- Available mesajı, operand, Operator log'u

**Ana mesaj:** Progressing arıza değildir; önce her koşulun message alanını okuyun.

::: notes
Süre: 4 dk.
Bu D10, atlanamaz slayt. Her ClusterOperator dört temel koşul taşır; en sık kombinasyonlar. Yeşil: Available True, Progressing False, Degraded False, sağlıklı ve kararlı. Turkuaz: Available True, Progressing True, Degraded False: bir güncelleme ya da yapılandırma değişikliği sürüyor, arıza değil. Sarı: Available True, Degraded True: çalışıyor ama sağlıksız, örneğin üç Pod'dan biri çöküyor; Progressing de True ise değişiklik sürerken sorun kalıcılaşmıştır. Kırmızı: Available False, bileşenin en azından bir kısmı çalışmıyor ve hemen müdahale gerekir.
Upgradeable ayrı bir koşul: ClusterOperator'da False yalnızca alt sürüm güncellemelerini engeller; koşulun hiç olmaması ya da Unknown olması engellemez.
İlk bakış sırası: koşulun mesajı, relatedObjects, operand namespace'indeki Pod ve event'ler, Operator log'u, gerekirse oc adm inspect clusteroperator. Sık hata: Progressing True'yu arıza sanmak, Degraded True ile Available True'yu çalışmıyor sanmak.
Sınıfa sorun: Degraded True ama Available True, çalışıyor mu? Evet, hizmet veriyor ama istenen durumda değil; önce message'a bakılır.
Soru: Sarı satırdaki iki durumu bir cümleyle ayırt edin.
:::

## 41. Listede bir ClusterOperator yoksa arıza olmayabilir: capability
<!-- type: cards -->

- İsteğe bağlı bileşenler
- Console, ImageRegistry, Build, Insights, Storage… kurulumda seçilir.
- Kapalıysa listede görünmez
- oc get co'da satır yok: arıza değil, kurulum kararı olabilir.
- Tek yönlü
- Sonradan etkinleştirilir; etkin capability devre dışı bırakılamaz.
- spec.overrides desteklenmez
- Güncellemeyi engelleyebilir; OpenShift Local kullanır, siz kullanmayın.

**Ana mesaj:** Beklenen satır yoksa önce enabledCapabilities'e bakın; LAB-16-05 OpenShift Local'ı ayrıntılar.

::: notes
Süre: 1 dk.
Capability kısa bir kutu: bazı platform bileşenleri isteğe bağlı. Console, ImageRegistry, Build, Insights, Storage ve diğerleri kurulumda baselineCapabilitySet ve additionalEnabledCapabilities ile seçilir. İki kural: capability'ler kurulumdan sonra da etkinleştirilebilir; etkinleştirilmiş bir capability devre dışı bırakılamaz.
5.0'ın API kaynak kodu iki yeni capability adı tanımlar: ClusterAPI ve CompatibilityRequirements. Ama OpenShift Local 5.0.0 provasında knownCapabilities listesinde bu ikisi görünmedi; 4.22 ile fark prova edilmedi.
Kapalı bir capability'nin ClusterOperator'ı oc get co'da hiç görünmez. Sık hata: eksik satırı arıza sanmak. OpenShift Local'ın kapalı capability'leri ve override'ları LAB-16-05'te; M16 bu modülden sonra öğretildiği için ileride göreceğiz deyin. spec.overrides üretimde desteklenmez.
Soru: Listede console yok. Cluster bozuk mu?
:::

## 42. Demo D4: uzlaştırma canlı (6 dk)
<!-- type: flow -->

*Yalnızca eğitmenin instance'ında, aynı gün prova edilmiş; öğrencilere yaptırılmaz.*

- get pods -w
- 1 · Terminal 1
- Console Pod'larını izleyin.
- oc delete pod
- 2 · Pod'u silin
- Yalnızca console Pod'u; statik Pod asla.
- Terminating → Running
- 3 · ReplicaSet açar
- İstenen 1, gerçek 0: yeni Pod gelir.
- oc get co console
- 4 · Operator kararlı
- Kısa Progressing görülebilir; sonra True False False.

**Ana mesaj:** Statik Pod silme çalıştırılmaz; yalnızca sorulur: ayna kayıt gider, kubelet geri getirir.

::: notes
Süre: 6 dk.
Eğitmen demosu D4, yaklaşık altı dakika; yalnızca sizin instance'ınızda, aynı gün prova edilmiş ve oc get co'nun hepsi True False False olan kararlı bir cluster'da. Öğrencilere yaptırılmaz. Kayıtlı prova çıktısı yedek olarak açık olsun.
Terminal 1'de console Pod'larını izleyin; terminal 2'de bir console Pod'unu silin ve oc get co console çalıştırın. Eski Pod Terminating, yeni Pod ContainerCreating sonra Running. Söyleyin: Pod'u geri getiren Operator değil, ReplicaSet denetleyicisi; istenen 1, gerçek 0. Operator ise Deployment'ın sağlıklı olup olmadığına bakıyor; kısa bir an Progressing ya da Available False görebiliriz, birkaç saniyede kararlı hale gelir. Provada gözlediğinizi söyleyin.
Sınıfa iki soru: Deployment'ın kopya sayısını elle değiştirseydik? Console Operator kendi istediği değere geri yazardı: ikinci katman uzlaştırma. kube-apiserver-crc Pod'unu oc delete ile silseydik? Yalnızca ayna kayıt silinir, kubelet geri getirir, kesinti olmaz; ama bunu çalıştırmıyoruz.
Yeni Pod 2 dakikada Running olmazsa kayıtlı çıktıyı gösterin ve demoyu bırakın; ders sonunda co/console ve console Pod'larını kontrol edin.
Soru: Pod'u silince onu geri getiren Operator mıydı?
:::

## 43. LAB-09-03 — ClusterVersion ve ClusterOperator Okuma
<!-- type: lab -->

- LAB-09-03
- ClusterVersion ve ClusterOperator Okuma
- Süre
- 30 dk
- Ortam
- ENV-01 OpenShift Local
- Yetki
- kubeadmin · salt okunur
- Tür
- Rehberli
- Bu labda
- ClusterVersion: sürüm, hedef image, geçmiş (Adım 1)
- CVO release image'dan çalışır (Adım 2)
- oc adm release info: bekleme noktası (Adım 3)
- Bir ClusterOperator'ın koşulları ve relatedObjects (Adım 4)
- Capability ve CVO mu OLM mi sınıflandırma (Adım 5-6)
- oc adm inspect ile kanıtı paketleyin (Adım 7)
- Başarı ölçütü: Sürüm ve hedef image okundu; bir ClusterOperator koşulu yorumlandı; operand'a relatedObjects ile inildi; beş bileşen CVO ya da OLM diye sınıflandı.

**Ana mesaj:** Sürüm ve hedef image okundu; bir ClusterOperator koşulu yorumlandı; operand'a relatedObjects ile inildi; beş bileşen CVO ya da OLM diye sınıflandı.

::: notes
Süre: 30 dk lab.
Lab dosyası: labs/LAB-09-03-clusterversion-clusteroperators.md. Adım 3 (oc adm release info) image çekerken bekleme noktasıdır; bu sırada CVO ve OLM şeridini anlatın. Çalışmazsa pull secret fallback'i ve kayıtlı çıktıyı gösterin; pull secret ekranda gösterilmez.
Atlanamaz: bu lab ve S6. Sık hatalar: Progressing True'yu arıza sanmak, Degraded True ile Available True'yu çalışmıyor sanmak, oc get co'da eksik satırı arıza sanmak. Her koşulun message alanını okutun.
LAB-16-05 aynı ClusterVersion nesnesine OpenShift Local'da hangi bileşenler eksik sorusuyla bakar; burada soru platformu kim ayakta tutuyor ve sağlıksız bileşende ilk nereye bakarım. Adım 7'nin yerel çıktısı sertifika içerebilir; gün sonunda silinir.
Çıktılar örnektir; oc adm release info OpenShift Local'da pull secret ile çalışması ve süresi ilk provada doğrulanacak.
Soru: Koşul mesajı kök nedeni söylüyorsa neden önce mesajı okuyoruz?
:::

## 44. Node kesiti: kubelet, CRI-O, conmon, crun
<!-- type: diagram -->

- kube-apiserver
- Node (RHCOS)
- kubelet
- systemd servisi
- CRI-O
- systemd · crio.sock
- CSI sürücüsü: birim bağlama
- CNI: OVN-Kubernetes, Pod IP
- Pod sandbox
- conmon
- crun
- container 1
- container 2
- watch · status · Lease
- CRI
- machine-config-daemon (DaemonSet): rendered config uygular
- systemctl is-active kubelet crio · crictl pods

**Ana mesaj:** kubelet ve CRI-O systemd servisidir: Pod'ları başlatan kendisi Pod olamaz.

::: notes
Süre: 5 dk.
Bu D11, node kesiti. Üstte kube-apiserver: kubelet onunla watch, status ve Lease alışverişi yapar; kendi node'una atanmış Pod'ları izler. kubelet bir systemd servisidir; CRI-O'ya ne yapacağını Container Runtime Interface üzerinden, gRPC ile crio.sock'tan söyler, probe'ları çalıştırır, Pod durumunu ve node'un kalp atışını raporlar. Statik Pod'ları da kubelet başlatır.
CRI-O, belgeye göre OpenShift'te kullanılabilen tek container motoru: image çeker ve /var/lib/containers altında depolar, sandbox ve container oluşturur. Sandbox oluşurken CNI, yani OVN-Kubernetes, Pod'a IP verir; CSI sürücüsü birimleri bağlar. Sağdaki sandbox kutusunda her container için bir conmon izleyicisi ve düşük seviyeli OCI runtime olan crun var; crun namespace ve cgroup'ları kurar ve container sürecini başlatır; conmon çıkış kodunu ve log'u toplar.
Altta MCD DaemonSet'i rendered config'i uygular; yarın göreceğiz. Kanıt: systemctl is-active kubelet crio ve crictl pods. cgroup v2: stat ile cgroup2fs.
Soru: kubelet çökerse node'daki çalışan container'lara ne olur, API'ye ne görünür?
:::

## 45. crun, conmon ve cgroup v2: container sürecini kim kurar?
<!-- type: cards -->

- crun
- Varsayılan OCI runtime; namespace ve cgroup kurar. runC 5.0'da deprecated.
- conmon
- Her container'ın yanında izleyici: çıkış kodu ve log.
- cgroup v2
- 4.22 ve 5.0'da v2; node'da stat -fc %T /sys/fs/cgroup → cgroup2fs.

**Ana mesaj:** Podman'ın M03'te kullandığı runtime ile aynı fikir: OpenShift'te CRI-O kullanır.

::: notes
Süre: 2 dk.
Üç bileşen, üç kart. crun: Linux namespace'lerini ve cgroup'ları kurup container sürecini başlatan küçük program; varsayılan crun, runC'yi ContainerRuntimeConfig ile seçebilirsiniz ama 5.0'da runC kullanımdan kaldırılıyor ve runC kullanan cluster'da RHCOS sürümü güncellenemez; ayrıntı M45. conmon: her container'ın yanında duran izleyici. cgroup v2: belgeler 4.22 ve 5.0'da v2 kullanıldığını yazar; LAB-09-04 Adım 4'te stat çıktısını göreceksiniz.
M03'te Podman'ın da aynı runtime'ı kullandığını gördünüz; fark, container motorunun kim olduğu: OpenShift'te CRI-O.
Soru: Podman ile OpenShift aynı OCI runtime'ı kullanıyorsa container neden aynı şekilde çalışır?
:::

## 46. oc API'nin gözünden, crictl node'un gözünden bakar
<!-- type: table -->

*oc'nin gösterdiği containerID cri-o://64 karakterdir; crictl ilk 13 karakterini gösterir.*

- Soru
- API görünümü (oc)
- Node görünümü (crictl)
- Node'daki Pod'lar
- oc get pods -A --field-selector spec.nodeName=NODE
- crictl pods (sandbox)
- Pod'un container'ları
- oc get pod POD -o jsonpath containerID
- crictl ps --pod SANDBOX
- Ayrıntı
- oc describe pod POD
- crictl inspect KİMLİK
- Log
- oc logs POD -c KAP
- crictl logs KİMLİK
- Örnek çıktı · kimlik eşleştirme (değerler yer tutucu)
- oc get pod POD -o jsonpath='{.status.containerStatuses[*].containerID}'
- cri-o://<64 karakter>
- crictl ps → aynı kimliğin ilk 13 karakteri

**Ana mesaj:** İki çıktıyı containerID ile eşleştirirsiniz: aynı container, iki bakış.

::: notes
Süre: 4 dk.
H6'nın kalbi: oc ve crictl eşlemesi. oc API sunucusunun gözünden, crictl CRI-O'nun gözünden bakar.
Bu node'da hangi Pod'lar var: oc get pods -A ile field-selector spec.nodeName, node tarafında crictl pods; ikincisi sandbox'ları listeler. Pod'un container'ları: oc tarafında jsonpath ile containerID, node tarafında crictl ps ve pod kimliği. Ayrıntı: describe ve inspect. Log: oc logs ve crictl logs.
oc'nin gösterdiği containerID cri-o:// ile başlayan 64 karakterdir; crictl ps aynı kimliğin ilk 13 karakterini gösterir. Eşleştirme yöntemi bu. LAB-09-02 Bölüm C ve LAB-09-04'te yapacaksınız.
API kapalıysa ya da oc debug çalışmıyorsa: oc adm node-logs ile node servis log'larını API üzerinden okursunuz; son çare ssh core@NODE ve belge bunu önermiyor.
Soru: crictl komutu node'da neden oc debug node içinde chroot /host ile çalışır?
:::

## 47. crictl pods ile crictl ps farklı şeyler sayar
<!-- type: compare -->

*Soru: oc get pods ile crictl pods aynı sayıyı verirken crictl ps neden daha fazla?*

- crictl pods · sandbox
- Pod'un kabuğu
- Ağ namespace'i ve cgroup üst düzeyi
- Pod başına bir satır
- API'deki Pod sayısıyla eşleşir
- CNI burada IP verir
- Sandbox oluşurken ağ eklentisi çalışır
- crictl ps · container
- Uygulama container'ları
- Pod başına bir ya da daha fazla
- Satır sayısı daha çok olabilir
- Çok container'lı Pod'lar fazladan satır
- Kimlikle eşleşir
- oc'deki containerID'nin ilk 13 karakteri
- vs

**Ana mesaj:** Sandbox container değildir: bir Pod için bir sandbox, container sayısı kadar ps satırı.

::: notes
Süre: 2 dk.
Sınıfa sorun: crictl pods 30, oc get pods ile field-selector 30 diyor. crictl ps neden daha fazla? Cevap: bir Pod birden çok container içerebilir; crictl ps container, crictl pods sandbox sayar. Sayıları örnek verdim; sizin node'unuzda farklı olabilir.
crictl pods çıktısındaki her satır bir Pod sandbox'ıdır: Pod'un paylaşılan ağ namespace'i ve cgroup üst düzeyi. Uygulama container'ları crictl ps ile listelenir. Sık hata: sandbox'ı container sanmak; tahtaya iki komutu yazın. LAB-09-04 Adım 3'te sandbox ile container ayrımını her masada kontrol edin.
Soru: Bir Pod'da iki container varsa kaç sandbox, kaç ps satırı görürsünüz?
:::

## 48. RHCOS: salt okunur /usr, yazılabilir /etc ve /var
<!-- type: diagram -->

- Salt okunur · rpm-ostree, atomik
- /usr
programlar ve kütüphaneler
değiştirmek desteklenmez
- Yazılabilir · yalnızca MCO değiştirir
- /etc
- /boot
- /var
/var/lib/containers: image deposu
/var/log
- Güncelleme image olarak gelir
- container image
- Diske yazılır
- atomik
- Önyükleyici yeni sürüme
- yeniden başlatma
- Sorun olursa
- tek adım geri alma
- OpenShift Local'da kök dosya sistemi transient-ro kipinde: /usr ayrı bağlama noktası değil, kök rw overlay (findmnt -T /usr; 5.0.0 provası).

**Ana mesaj:** Denetimli değişmezlik: yerel ayar sınırlı, yönetim cluster'dan uzaktan yapılır.

::: notes
Süre: 4 dk.
Bu D12. RHCOS, OpenShift node'larının işletim sistemi: RHEL tabanlı, RPM paketlerinden oluşur, RHEL çekirdeği ve systemd ile açılır. Denetimli değişmezlik: yerel olarak yalnızca birkaç ayar değiştirilebilir, yönetim cluster'dan uzaktan yapılır; böylece OpenShift her node'un son durumunu bilir.
Sol kutu: /usr işletim sistemi programları ve kütüphaneleri, salt okunur ve değiştirilmesi desteklenmez. Sağ kutu: /etc, /boot ve /var yazılabilir ama yalnızca MCO tarafından değiştirilmesi amaçlanır; /var/lib/containers image deposu. Alttaki dört kutu rpm-ostree güncellemesi: işletim sistemi paket paket değil bütün olarak güncellenir; güncelleme container image olarak gelir, diske yazılır, önyükleyici yeni sürüme yönlendirilir ve node yeniden başlar; sorun olursa tek bir geri alma ve yeniden başlatma önceki duruma döndürür. OS güncellemesi MCO ile yapılır, cluster güncellemesinin parçasıdır.
Turuncu kutu: OpenShift Local bundle'ı 99-enable-transient-ro MachineConfig'ini uygular, composefs'i zorunlu kılar ve kök dosya sistemini transient-ro kipine alır; bu standart RHCOS'tan farklı ve üretimde desteklenmeyen bir yapılandırma; 5.0.0 provasında findmnt /usr boş döndü, findmnt -T /usr kökü rw overlay olarak gösterdi, yani ro görünmez. 5.0'da RHCOS 10, güncelleme yolu yine rpm-ostree; bootc yalnızca Teknoloji Önizlemesi.
Soru: /usr'ye bir dosya yazmak neden desteklenmez?
:::

## 49. Neden dnf install yok? Node bir sunucu değil, bir cihazdır
<!-- type: compare -->

*Teşhis aracı lazımsa kurmak yerine bir container içinde çalıştırılır.*

- Sunucu gibi (yapılmaz)
- dnf install ile paket kurmak
- Sonraki OS güncellemesinde kaybolur
- Dosyayı elle düzenlemek
- Node sürüklenir (drift)
- Rutin SSH
- Önerilmez; son çare
- Her node'a ayrı bakım
- Aynı image'dan gelmez
- Cihaz gibi (desteklenen)
- Yapılandırma cluster'da
- MachineConfig: kalıcı değişikliğin yolu
- Aynı image'dan node'lar
- Silinip yeniden üretilebilir
- Erişim: oc debug node
- API'den geçer, denetim günlüğünde kalır
- Teşhis aracı
- toolbox ya da Toolbx container'ında
- vs

**Ana mesaj:** Kalıcı değişiklik gerekiyorsa yol MachineConfig'tir (M45); node'a elle dokunulmaz.

::: notes
Süre: 2 dk.
Neden dnf install yok? Çünkü node bir sunucu değil, bir cihaz gibi yönetilir: hepsi aynı image'dan gelen, yapılandırması cluster'da tutulan, gerektiğinde silinip yeniden üretilebilen birimler. Node'a elle kurulan paket bir sonraki işletim sistemi güncellemesinde kaybolur ve node'u sürüklenmiş duruma sokar.
Sağdaki sütun doğru yollar: kalıcı değişiklik MachineConfig ile; erişim oc debug node ile çünkü API'den geçer ve denetim günlüğünde kalır; SSH anahtarı paylaşmak gerekmez. Teşhis aracı lazımsa toolbox ya da 5.0'da Toolbx; kullanımı RHCOS 9 ve 10'da farklı, image çekimi uzun sürer, bu modülde yalnızca anlatılır.
Mülakat sorusu: bir node'a teşhis aracı kurmanız gerekiyor, RHCOS'ta nasıl yaparsınız, neden dnf install değil?
Soru: Node'a elle kurduğunuz bir paket bir güncellemeden sonra nereye gider?
:::

## 50. Demo D5: node'a güvenli giriş, SSH olmadan (6 dk)
<!-- type: flow -->

*Erişim API'den geçer: kim, ne zaman açtı, denetim günlüğünde kayıtlı.*

- oc debug node/NODE
- 1 · oc debug node
- Ayrıcalıklı geçici Pod; node kökü /host altında.
- chroot /host
- 2 · chroot /host
- Node'un kendi araçlarını kullanırsınız.
- salt okunur
- 3 · Yalnızca bakın
- crictl pods, systemctl status, rpm-ostree status.
- exit · exit
- 4 · Çıkış
- Pod ve geçici namespace silinir; denetim kaydı kalır.

**Ana mesaj:** oc "To use host binaries, run chroot /host" satırını yazar: crictl'i bulamazsanız önce chroot.

::: notes
Süre: 6 dk.
Eğitmen demosu D5, yaklaşık altı dakika. oc debug node ile node'a girin; etkileşimli kabukta chroot /host, crictl pods ve head, systemctl status kubelet crio, rpm-ostree status; sonra iki kez exit.
Ekranda gösterilecekler: Temporary namespace openshift-debug- ile başlayan bir namespace oluşturuldu satırı, etkin projede Pod Security enforce privileged etiketi yoksa; To use host binaries, run chroot /host satırı, oc bunu komut verseniz de yazar; crictl pods sandbox'ları listeler, container'lar crictl ps'te; kubelet ve crio ikisi de systemd servisi, kubelet Pod değil; rpm-ostree status: işletim sistemi bir paket listesi değil, tek parça bir görüntü; node'a dnf install yapmıyoruz, değişiklik MachineConfig ile gelir. Çıkışta Removing debug pod ve geçici namespace silinir; bu erişim API'den geçtiği için denetim günlüğünde de kayıtlıdır.
Toolbx'i demoda çalıştırmayın, image çekimi uzun sürer. Beklemeyi önlemek için ders öncesi araç image'ını çekin. Çıktılar örnektir.
Soru: Node'a bir teşhis aracı lazım. Ne yaparsınız?
:::

## 51. Ignition ilk açılışta bir kez, MCO sonrasında sürekli
<!-- type: compare -->

*Ignition sistemi başlatmak içindir; var olan sistemi değiştirmek için değil.*

- Ignition · ilk açılış
- Disk ve dosya sistemi
- Bölümler oluşturulur
- Dosya, systemd, core kullanıcısı
- Hepsi bildirimsel yazılır
- Ya hep ya hiç
- Yarım kalan makine cluster'a katılmaz
- Nereden gelir
- Worker: machine-config-server :22623
- MCO · sonrası, sürekli
- Bütün yapılandırma
- Kurulumdan sonrasını MCO yapar
- MachineConfig 00 → 99
- Birleştirilir; sonuncusu kazanır
- Sapma denetimi
- Her node'da MCD drift arar
- Gerekirse yeniden başlatır
- Node'u boşaltır, uygular
- ve

**Ana mesaj:** Kurulumdan sonraki bütün node yapılandırmasının sahibi Machine Config Operator'dır.

::: notes
Süre: 4 dk.
Bu D13'ün birinci yarısı. İlk açılış: RHCOS bir makinede ilk kez açıldığında Ignition yapılandırmasını okur ve uygular: diskleri bölümler, dosya sistemlerini oluşturur, dosyaları ve systemd birimlerini yazar, core kullanıcısını oluşturur. Ignition bildirimseldir ve ya hep ya hiç çalışır: yarım yapılandırılmış makine cluster'a katılmaz. Control plane makineleri Ignition dosyalarını kurulumda bootstrap makinesinden, worker'lar bir control plane makinesinden, machine config server üzerinden 22623 portundan alır.
Sağ sütun: makine kurulduktan sonraki bütün yapılandırmayı Machine Config Operator yapar. MCO config'leri adlarına göre 00'dan 99'a sırayla okur; aynı dosya birden çok config'te varsa sonuncusu kazanır. Her node'daki MCD sapmayı denetler.
Ignition'ın node'da bıraktığı iz olan sonuç dosyasının RHCOS ve OpenShift Local bundle'ında varlığı doğrulanmalı; bu yüzden LAB-09-04 Adım 6 isteğe bağlı. Uygulama M45'te.
Soru: Ignition'ı çalıştıktan sonra node yapılandırmasını değiştirmek için kullanabilir miyiz?
:::

## 52. MachineConfig'ten node'a: dört halka
<!-- type: diagram -->

*Aynı havuzdaki node'lar aynı rendered config'e doğru ilerler.*

- 00-master
- 01-master-kubelet
- 99-… (sizin)
- MachineConfig'ler
- machine-config-controller
- rendered-master-…
- MachineConfigPool
- MCD
- birleştirir
- tek birleşik config
- master · worker
- her node'da
- 00 → 99 sırasıyla; aynı dosyada sonuncusu kazanır
- Node annotation'ları
- currentConfig · desiredConfig · state
- oc get mcp · oc get node -o yaml

**Ana mesaj:** Sağlıklı node: currentConfig = desiredConfig = havuzun rendered'ı ve state = Done.

::: notes
Süre: 4 dk.
Bu D13'ün ikinci yarısı; sırayı tahtaya yazın: MC, rendered, MCP, node. Solda birkaç MachineConfig: 00-master, 01-master-kubelet, sizin 99-… config'iniz. machine-config-controller bunları birleştirir; belgeye göre 00'dan 99'a sırayla okunur, aynı dosya birden çok yerdeyse sonuncusu kazanır. Çıktı rendered-master-özet adlı birleşik bir MachineConfig. MachineConfigPool aynı yapılandırmayı paylaşan node grubu; varsayılan iki havuz master ve worker; bir node yalnızca bir havuzda olabilir. Sonra her node'daki MCD, machine-config-daemon, rendered config'i uygular, gerekirse node'u boşaltıp yeniden başlatır.
MCO dört parça: machine-config-operator Deployment, machine-config-controller Deployment, machine-config-server DaemonSet control plane'de, 22623'ten Ignition sunar, ve machine-config-daemon DaemonSet her node'da.
Bu modülde yalnızca okursunuz: MachineConfig oluşturmak, havuzu duraklatmak, kesinti politikaları M45'in konusu. Bir MachineConfig uygulamak node'ları yeniden başlatabilir; OpenShift Local'da tek node yeniden başlarsa cluster'ın tamamı kesintiye girer.
Soru: Rendered config'in adındaki özet ne zaman değişir?
:::

## 53. MCD her node'a üç annotation yazar; elle düzeltme sapmadır
<!-- type: cards -->

- currentConfig
- Node'un şu an uyguladığı rendered config.
- desiredConfig
- Geçmesi istenen rendered config.
- state
- Done · Working · Degraded · Rebooting · Unreconcilable.
- Elle düzeltme = drift
- MCD dosyayı geri yazmaz: node Degraded olur, insan müdahalesi ister.

**Ana mesaj:** Üçü ayrışıyorsa bir değişiklik sürüyor; Degraded ise MCD mesajını okuyun (M45).

::: notes
Süre: 2 dk.
Üç annotation, machine-config-operator kaynak kodunda tanımlı ve 4.22 ile 5.0'da aynı: machineconfiguration.openshift.io currentConfig, desiredConfig ve state. state değerleri Done, Working, Degraded, Rebooting ve Unreconcilable. Sağlıklı, kararlı node'da currentConfig, desiredConfig ve havuzun rendered config'i aynıdır, state Done. Değişiklik sürerken ayrışırlar. Node güncellemesinin ilerleyişi ayrıca MachineConfigNode nesnesinde izlenir; M45.
Sınıfa sorun: node'daki bir dosyayı elle düzeltirsem MCD ne yapar? Yapılandırma kayması olarak algılar, node Degraded olur; dosyayı geri yazmaz, insan müdahalesi ister.
Bu yüzden node'a elle dokunmuyoruz. LAB-09-04 Adım 5'te kendi node'unuzun annotation'larını okuyacaksınız.
Soru: Üç annotation'ın değerleri ayrışıyorsa ne olmaktadır?
:::

## 54. LAB-09-04 — Node'un İçi: kubelet, CRI-O, RHCOS, MCO İzleri
<!-- type: lab -->

- LAB-09-04
- Node'un İçi: kubelet, CRI-O, RHCOS, MCO İzleri
- Süre
- 35 dk
- Ortam
- ENV-01 OpenShift Local
- Yetki
- kubeadmin · node'da salt okunur
- Tür
- Rehberli
- Bu labda
- RHCOS sürümü ve değişmezlik (Adım 1)
- kubelet ve CRI-O: servis, Pod değil (Adım 2)
- Sandbox ve container: oc ↔ crictl (Adım 3)
- OCI runtime ve cgroup sürümü (Adım 4)
- MCO izleri: currentConfig, rendered (Adım 5)
- İsteğe bağlı: Ignition izi (Adım 6)
- Başarı ölçütü: kubelet ve CRI-O servis olarak kanıtlandı; oc ve crictl kimlikleri eşleşti; MCO annotation'ları okundu; node'da hiçbir şey değişmedi.

**Ana mesaj:** kubelet ve CRI-O servis olarak kanıtlandı; oc ve crictl kimlikleri eşleşti; MCO annotation'ları okundu; node'da hiçbir şey değişmedi.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-09-04-inside-the-node-rhcos-crio.md. Adım 6 (Ignition izi) isteğe bağlı; zaman daralırsa atlayın. Adım 3'te sandbox ile container ayrımını her masada kontrol edin.
Uyarı kutusunu sesli okuyun: oc debug node node'un kök dosya sistemine yazma yetkisiyle bağlanır; bu labdaki hiçbir komut node'da bir şey değiştirmez, listede olmayan komut çalıştırmayın. İlk oc debug node araç image'ını çeker; ders öncesi çekilmemişse burada bekleme olur, o sırada statik Pod ile mirror Pod'u ve node'a neden SSH ile girmediğimizi anlatın.
Sık hatalar: chroot /host yazmayı unutup crictl'i bulamamak; crictl pods çıktısındaki sandbox'ı container sanmak; kubelet'i Pod olarak aramak (systemctl is-active). Her yeni terminalde NODE değişkenini yeniden tanımlayın.
OpenShift Local'ın composefs ve transient-ro ayarı yüzünden findmnt -T /usr çıktısı standart RHCOS'tan farklıdır: kök rw overlay, ro yok. Lab 5.0.0'da prova edildi; rpm-ostree status aktif dağıtımı yıldızla ve image adresiyle gösterir, runc programı node'da yok, Adım 3'teki crictl filtreleri çapalıdır (console-operator'ı dışarıda bırakmak için).
Soru: Adım 3'te aynı container kimliğini iki komutta nasıl eşleştirdiniz?
:::

## 55. Aynı bileşenler, farklı yerleşim: altı topoloji
<!-- type: table -->

*Soru hep aynı: bileşenler nerede, kaç kopya, kaç kayıp tolere edilir?*

- Topoloji
- Control plane
- etcd · tolerans
- Uygulama Pod'ları
- Ayrıntı
- HA (3+N)
- 3 node
- Worker'lar
- M16, M18
- Compact
- 3 node (worker de)
- Aynı 3 node
- SNO
- 1 node, her rol
- Aynı node
- M16
- İki node + arbiter
- 2 + küçük arbiter
- 2 control plane
- İki node + fencing
- 2 node
- 2 · fencing ile
- Hosted Control Planes
- Yönetim cluster'ında Pod
- Yönetim cluster'ında
- M38
- HA ve compact: üç etcd üyesi, bir kayıp tolere edilir.
- SNO: tek üye, tolerans sıfır; OpenShift Local burada.
- HCP: control plane yönetim cluster'ında Pod.

**Ana mesaj:** OpenShift Local en çok SNO'ya benzer: HA davranışı burada görülmez.

::: notes
Süre: 5 dk.
D14: topolojiler. HA, üç control plane ve N worker, genel üretim; scheduler ve controller manager üç kopya, bir lider; etcd üç üye, bir kayıp tolere. Compact: üç node hem control plane hem worker; küçük üretim ve sanallaştırma cluster'ı. SNO: tek node, her rol, etcd bir üye, tolerans sıfır; OpenShift Local'a en yakın üretim topolojisi. İki node ve arbiter: iki control plane artı küçük bir arbiter, arbiter etcd üyesidir ama iş yükü çalıştırmaz. İki node ve fencing: iki üye, çoğunluk sorunu BMC fencing ile çözülür; yalnızca baremetal, external ve none. Hosted Control Planes: control plane bileşenleri yönetim cluster'ında Pod olarak çalışır, barındırılan cluster'da control plane node'u yoktur; M38.
İki node'lu iki topoloji de 4.22 ve 5.0'da GA; ayrıntı M16 5.5. Yük dengeleyicinin yeri: HA cluster'da api ve api-int adları yük dengeleyiciye, o da üç kube-apiserver'a gider ve /readyz ile sağlık kontrolü yapar.
Bu modül tek node'da çalıştığı için lider değişimi, bir etcd üyesinin kaybı ve control plane node'u kapandığında API'nin diğer node'dan yanıt vermesi burada görülmez; ENV-07 ve ENV-08 kurulunca kayıtlı kanıtla gösterilecek.
Soru: Compact ile HA arasında etcd toleransı açısından fark var mı?
:::

## 56. Karar ağacı: arıza hangi bileşene gider?
<!-- type: diagram -->

- Arıza
- oc get --raw /readyz yanıt veriyor mu?
- hayır: yanıt yok
- API · etcd · yük dengeleyici: crc status, node'lar
- co: Available=False ya da Degraded
- O ClusterOperator: mesaj → relatedObjects → operand
- node NotReady
- kubelet · CRI-O: oc adm node-logs -u kubelet
- Pod hiç yok
- Admission ya da controller: oc describe rs → FailedCreate
- Pending
- Scheduler: FailedScheduling; event yoksa kube-scheduler
- ContainerCreating
- kubelet · CRI-O · CNI · image: describe pod, crictl
- CrashLoopBackOff
- Uygulama ya da güvenlik bağlamı: logs --previous, scc

**Ana mesaj:** Okuma sırası: API sağlığı → oc get co → node → Pod durumu; tahmin değil, ağaç.

::: notes
Süre: 6 dk.
Bu D15, modülün son diyagramı; quiz'in senaryo soruları bu ağaçtan türetilir. Kök: oc get --raw /readyz yanıt veriyor mu? Yanıt yoksa API, etcd ya da yük dengeleyici: OpenShift Local'da crc status, gerçek cluster'da yük dengeleyici ve control plane node'ları. Yanıt veriyorsa oc get co: Available False ya da Degraded True varsa o ClusterOperator'ın mesajı, relatedObjects, operand. Değilse oc get nodes: NotReady varsa kubelet ve CRI-O, oc adm node-logs. Değilse Pod durumu: Pod hiç yoksa admission ya da controller, oc describe rs ile FailedCreate; Pending ise scheduler, FailedScheduling mesajı, event yoksa kube-scheduler; ContainerCreating ise kubelet, CRI-O, CNI ya da image; CrashLoopBackOff ise uygulama ya da güvenlik bağlamı, logs previous ve openshift.io/scc.
Şimdi LAB-09-01'in çalışma sayfasına dönün ve son sütunu, bozulursa ilk belirti, bu ağaçtan doldurun. Ayrıntılı sorun giderme M36'da.
Soru: Pod'unuz Pending ve hiç event yok. Ağaçta nereye gidersiniz?
:::

## 57. Pazartesi 08:40: konsol açılmıyor ama oc çalışıyor
<!-- type: diagram -->

*Bir bankanın platform ekibi; hiçbir Operator'a elle dokunulmadı.*

- Kapsam
- oc get --raw='/readyz' → ok: API sağlıklı
- Özet
- oc get co → console Available=False, authentication Degraded=True
- Kök neden
- authentication mesajı: OAuth Route'una erişilemiyor
- operand
- relatedObjects: ingress Degraded; router Pod'u Pending
- Node
- Bakım sonrası node SchedulingDisabled kalmış (cordon)
- Çözüm
- oc adm uncordon → ingress, authentication, console kendiliğinden Available

**Ana mesaj:** Kimse console Pod'unu silmedi: okuma sırası kök nedeni buldu.

::: notes
Süre: 6 dk.
Gerçek hayat senaryosu: bir bankanın platform ekibine 08:40'ta bir çağrı gelir: geliştiriciler Web Console'a giremiyor, tarayıcı bir süre bekleyip hata veriyor. oc ile giriş yapmış olanlar sorunsuz. Senaryoyu sınıfla birlikte okuyun; her adımda öğrenciler sıradaki komutu söylesin.
1 Kapsam: readyz ok; sorun API'nin önünde değil, isteğin 1-6. durakları çalışıyor. 2 Özet: oc get co, console Available False, authentication Degraded True, diğerleri sağlıklı. 3 Kök neden: Web Console girişi OAuth sunucusuna yönlendirir; authentication bozuksa console da etkilenir; mesaj OAuth Route'una erişilemediğini söylüyor. 4 relatedObjects ile operand'a iniş: oauth-openshift Pod'ları çalışıyor, Route var; trafik Route'a ulaşamıyor; ingress Degraded, router Pod'larından biri bir node'da Pending. 5 O node hafta sonu bakımından sonra SchedulingDisabled bırakılmış; router başka uygun node bulamamış. 6 oc adm uncordon; router yerleşir, ingress, authentication ve console kendiliğinden Available olur.
Ders: belirtiden kök nedene tahminle değil okuma sırasıyla gidildi. Ekip bakım runbook'una bakım sonrası oc get nodes ve oc get co temiz olmadan pencereyi kapatma maddesini ekledi.
Soru: Konsol açılmıyor ama oc çalışıyor: ilk komutunuz? Cevap: oc get co console authentication ingress.
:::

## 58. Yapılandırma sınırları: desteklenmez, önerilmez, deneysel
<!-- type: table -->

- Yapılandırma
- Durum
- Not
- Statik Pod manifest'ini elle değiştirmek
- Desteklenmez
- Operator geri alır ya da control plane bozulur
- Operator'ın yönettiği nesneyi elle değiştirmek
- Operator'ın API'si değiştirilir
- Node'a paket kurmak, /usr'yi değiştirmek
- /etc ve /var yalnızca MCO'ya
- Node'a rutin SSH
- Önerilmez
- Normal yol oc debug node
- ClusterVersion spec.overrides
- OpenShift Local kullanır
- etcd'ye etcdctl ile doğrudan yazmak
- API katmanlarını atlar
- Üretimde 3'ten farklı control plane
- Yalnızca bare metal'de 4-5
- Tek sayı önerilir
- OpenShift Local'ı GCP VM'inde çalıştırmak
- Deneysel — desteklenmiyor
- Kursun bilinçli tercihi

**Ana mesaj:** Bu modül salt okunurdur: listedeki hiçbir şeyi labda yapmıyoruz.

::: notes
Süre: 3 dk.
Desteklenen ve desteklenmeyen yapılandırmalar. Statik Pod manifest'ini elle değiştirmek ve Operator'ın yönettiği nesneyi elle değiştirmek desteklenmez; Operator geri alır. Node'a paket kurmak ya da /usr'yi değiştirmek desteklenmez; /usr salt okunur, /etc ve /var yalnızca MCO'ya. Node'a rutin SSH önerilmez; yalnızca API ya da kubelet çalışmıyorsa son çare. ClusterVersion overrides desteklenmez ve güncellemeleri engelleyebilir. etcdctl ile doğrudan yazmak desteklenmez. Üretimde 3'ten farklı sayıda control plane yalnızca bare metal'de 4 ya da 5. kubelet'in kube-apiserver'dan yeni olması desteklenmez. 5.0'da karışık RHCOS 9.x ve 10.2 node'lu cluster desteklenmez.
OpenShift Local'ı bulut VM'inde iç içe sanallaştırmayla çalıştırmak desteklenmez, deneyseldir; kursun GCP yolu bilinçli bir tercihtir.
Sürüm farkı: kullanılan komutlar 4.22 ve 5.0'da aynıdır; farklar yalnızca tabanda.
Soru: Bu listeden günlük işinizde hangisini yapma riski en yüksek?
:::

## 59. Challenge haritası: dört bilet, tek yöntem
<!-- type: diagram -->

*Hangisinin neden bozuk olduğu söylenmez; elinizde isteğin 11 durağı ve arıza ağacı var.*

- #1 · case-1-web
- "Kaynak yazmadım ama Pod'umda CPU ve bellek sınırı var. Kim ekledi?"
- #2 · case-2-report
- "Deployment created dedi ama hiç Pod yok. Hata da almadım!"
- #3 · case-3-api
- "Pod 10 dakikadır Pending. Cluster dolu mu?"
- #4 · case-4-legacy
- "Podman'da çalışıyordu; burada başlıyor ve hemen çöküyor."
- Her bilet için
- 1 · Belirti: kendi gözleminiz
- 2 · İsteğin hangi aşaması
- 3 · Kanıt: komut → satır
- 4 · Düzeltme ya da gerekçeli yanıt

**Ana mesaj:** Geliştirici yetkisiyle neyi düzeltebileceğinizi, neyin yönetici kararı olduğunu gerekçelendirin.

::: notes
Süre: 5 dk lab.
Challenge'ın haritası: dört bilet, her biri ayrı bir iş yükü; kullanıcının yazdığı gibi. Neden bozuk olduklarını bu slaytta söylemiyoruz. Sağdaki dört adım her bilet için aynı: belirti, isteğin hangi aşaması, kanıt, düzeltme ya da gerekçeli yanıt.
Kurallar: teşhis geliştirici yetkisiyle yapılır; düzeltilebilecekleri düzeltin, düzeltilemeyenler için gerekçeli yanıt yazın. Sık hatalar: Bilet #1'i sorun sanıp LimitRange'i silmeye çalışmak, #2'de Pod'da hata aramak (Pod yok; olay ReplicaSet'te), #3'te cluster dolu sonucuna varmak, #4'te anyuid SCC'sini çözüm diye önermek: güvenlik istisnası ve yönetici kararı, M10-A; önerilen yol uygulamayı root gerektirmeyecek hale getirmek.
Cevap anahtarı instructor klasöründe; ekranda paylaşmayın. Zaman daralırsa sınıfta yalnızca Bilet #2 birlikte çözülür, en öğretici vaka: hata yok ama Pod yok.
Soru: İlk ayrımı hangi aşamadan başlayarak yaparsınız?
:::

## 60. LAB-09-05 — Challenge: "Pod'umu Kim Değiştirdi, Kim Reddetti?"
<!-- type: lab -->

- LAB-09-05
- Challenge: "Pod'umu Kim Değiştirdi, Kim Reddetti?"
- Süre
- 25 dk
- Ortam
- ENV-01 OpenShift Local
- Yetki
- kurulum kubeadmin · teşhis developer
- Tür
- Challenge
- Bu labda
- Betikle dört vakayı kurun (kubeadmin)
- Developer yetkisiyle her vakayı teşhis edin
- Aşamayı ve kanıtı tabloya yazın
- Geliştirici yetkisiyle düzeltin
- Düzeltilemeyen için gerekçeli yanıt yazın
- Betikle sıfırlayın: reset --yes
- Başarı ölçütü: Dört bilet için aşama, kanıt ve düzeltme ya da gerekçeli yanıt var; LimitRange ve kota silinmedi, SCC gevşetilmedi.

**Ana mesaj:** Dört bilet için aşama, kanıt ve düzeltme ya da gerekçeli yanıt var; LimitRange ve kota silinmedi, SCC gevşetilmedi.

::: notes
Süre: 20 dk lab.
Lab dosyası: labs/LAB-09-05-who-changed-my-pod-challenge.md. Kurulum betiği ders öncesi herkesin instance'ında çalıştırılırsa zaman kazanılır; betik statik olarak doğrulandı (sahte oc ile), gerçek cluster'da henüz çalıştırılmadı, ders öncesi bir kez deneyin. Zaman daralırsa ödev; sınıfta yalnızca Bilet #2.
Süre dağılımı: kurulum 3 dk, teşhis 15 dk, düzeltme ve tablo 5 dk, sıfırlama 2 dk. Öğrenci kubeadmin ile düzeltmeye çalışırsa (kotayı silmek): oc whoami kontrolü, pod-cases.sh reset --yes ve yeniden kurulum; ek gözlem satırına çevirin.
Paylaşımlı cluster'da öğrenci başına dash dash user ile çalıştırın. Challenge çözümleri instructor dosyasında; slayta eklemeyin. Vakaların iki sürümde aynı belirtiyi verdiği ilk provada doğrulanacak.
Soru: Hangi bilette olay Pod'da değil, başka bir nesnede çıktı?
:::

## 61. Mini proje — Bir isteğin yolculuğu: mimari notu
<!-- type: lab -->

- Mini proje
- Bir isteğin yolculuğu: mimari notu
- Teslim
- journey-note.md
- Ölçüt
- Kanıt tablosu · admission izleri
- Bu labda
- Deployment + Service + Route seçin (M07 manifesti olur)
- Mermaid sıra diyagramı: en az 8 durak
- Kanıt tablosu: komut, çıktı satırı, bozulursa belirti
- Pod YAML'ında en az üç admission izi
- Bir "ya şöyle olsaydı": örn. scheduler kapalı
- Token, parola, kubeconfig yok
- Başarı ölçütü: Çıktılar sizin çalıştırmanızdan; çalıştıramadığınız satıra "çalıştırılamadı: neden" yazıldı; harici IP yer tutucu; sır yok.

**Ana mesaj:** Çıktılar sizin çalıştırmanızdan; çalıştıramadığınız satıra "çalıştırılamadı: neden" yazıldı; harici IP yer tutucu; sır yok.

::: notes
Süre: 2 dk.
Mini proje: kendi seçtiğiniz bir uygulama için Deployment, Service ve Route; oc apply isteğinin istemciden çalışan container'a ve oradan Route'a kadar yolunu her bileşende bir kanıtla belgeleyen 2-3 sayfalık bir not. Teslim: journey-note.md.
İçerik: en az 8 duraklı Mermaid sıra diyagramı; kanıt tablosu, sütunlar numara, durak, bileşen, komut, çıktının ilgili satırı ve bu adım bozulursa belirti; admission izleri: Pod YAML'ında en az üç alan ve hangi eklentinin eklediği; bir ya şöyle olsaydı: bir durakta arıza seçin ve neyin çalışmaya devam edip neyin duracağını yazın.
Kurallar: çıktılar sizin çalıştırmanızdan gelir; token, parola, kubeconfig içeriği yok; kişisel adlar yer tutucu. Bu not CAP-02 devir belgesinin mimari özet bölümüne girdi olur. Değerlendirme ölçütleri rubric dosyasında; teslim tarihini bugün duyurun.
Soru: Hangi durakta arıza seçeceksiniz ve neden?
:::

## 62. Tartışma ve mülakat soruları: sınıfla birlikte
<!-- type: cards -->

- Pending, event yok
- Hangi bileşen işini yapmadı? Nasıl kanıtlarsınız?
- etcd çoğunluğu
- 2 üye neden 1'den güvenli değil? 4 üye neden önerilmez?
- CVO ve OLM
- Fark nedir? oc get co'da görünmeyen Operator'a nereden bakarsınız?
- Koşullar
- Available=True, Degraded=True: ne anlama gelir, ilk ne yaparsınız?
- RHCOS
- Node'a teşhis aracı lazım: nasıl, neden dnf install değil?
- Konsol
- Konsol açılmıyor ama oc çalışıyor: ilk komutunuz?

**Ana mesaj:** Önce kendiniz yazın, sonra ikili konuşun; bilmiyorsanız ilgili slayta dönün.

::: notes
Süre: 4 dk.
Altı soru, hepsi bir hedefe bağlı. Pending ve event yok: scheduler henüz işini yapmadı; oc get co kube-scheduler, openshift-kube-scheduler namespace'inde Pod ve Lease. etcd: 2 üye 1 üyeden güvenli değil çünkü çoğunluk 2 olur, tolerans yine 0; 4 üyede çoğunluk 3, tolerans 3 üyeyle aynı. CVO ve OLM: CVO platform, release image'dan, oc get co; OLM eklenti, katalogdan, oc get csv -A ve Subscription. Koşullar: çalışıyor ama istenen durumda değil; önce message, sonra relatedObjects. RHCOS: toolbox ya da Toolbx container'ı ya da oc debug; kalıcı değişiklik MachineConfig; node sunucu değil cihaz. Konsol: oc get co console authentication ingress.
Quiz: 25 puanlı sorular ve 6 sözlü mülakat sorusu, toplam 100 puan, geçme notu 70; cevap anahtarı instructor/quiz-answers.md. Bileşen eşleştirme, istek yolu sıralama, Pod YAML'ından admission izi bulma, oc get co yorumu, CVO mu OLM mi, crictl-oc eşleme, MC-rendered-MCP sıralama, topoloji tolerans tablosu.
Önce herkes kendi cevabını yazsın, sonra ikili konuşsun.
Soru: Hangi soru en çok tartışma çıkardı?
:::

## 63. Gün sonu disiplini: temizlik, crc stop, sonra VM durdurma
<!-- type: flow -->

*VM çalıştığı sürece ücretlidir; eğitmen D4 sonrası co/console'u da kontrol eder.*

- grep m09
- 1 · Temizlik
- m09-* projeleri, openshift-debug-* ve yerel inspect dizini.
- crc stop
- 2 · crc stop
- VM'de OpenShift Local'ı durdurun.
- gcloud … stop
- 3 · VM durdur
- Cloud Shell'den GCP VM'ini durdurun.
- TERMINATED
- 4 · Doğrula
- Durum TERMINATED olmalı; sözlü teyit verin.

**Ana mesaj:** Silmeden önce oc whoami ve oc project -q; ~/m09 altındaki notlar ve mini proje saklanır.

::: notes
Süre: 4 dk.
Gün sonu disiplini. Öğrenci kontrol listesi: kubeadmin ile giriş; oc get projects ile m09 projeleri, LAB-09-02 ve LAB-09-05'ten kalanlar; openshift-debug namespace'leri, oc debug node yarıda kesilirse kalabilir; LAB-09-03 Adım 7'nin yerel inspect çıktısı, sertifika içerebilir, silin. LAB-09-05 için pod-cases.sh reset --yes; seçeneksiz reset yalnızca listeler.
Modül cluster kapsamlı nesne oluşturmaz; instance yeniden kurulmaz. Eğitmen: D4'te silinen Console Pod'unun yerine yenisinin Running ve co/console'un kararlı olduğunu, D3 demo projesinin silindiğini kontrol eder; sınıfta gözlenen gerçek hata metinleri ve süreler field-notes'a işlenir, sırsız.
Sıra kritik: önce crc stop, sonra VM durdurma, durumun TERMINATED olduğunu doğrulayın; her öğrenciden sözlü teyit alın. Maliyet: VM açık kaldıkça ücretlidir; bu materyal fiyat vermez.
Soru: VM'i durdurmadan önce neden crc stop çalıştırıyoruz?
:::

## 64. Özet: M09'da neler öğrendik?
<!-- type: closing -->

- Control plane: etcd'ye yalnızca API sunucuları bağlanır; statik Pod'a dokunulmaz
- İstek yolu 11 durak; belirti kesildiği durağı söyler; iki farklı 403
- Operator'lar platformu ayakta tutar: CVO platformu, OLM eklentileri yönetir
- ClusterOperator: Progressing arıza değil; önce mesaj, sonra relatedObjects
- Node bir cihaz: kubelet ve CRI-O servis, RHCOS değişmez, MCO yapılandırır
- Sıradaki: M10 — OpenShift yönetimi: kimlik, RBAC, SCC, kota ve Operator'lar.

::: notes
Süre: 3 dk.
Bugün platformun kapağını açtık. Control plane: etcd'ye yalnızca API sunucuları bağlanır; ayna Pod'u silmek statik Pod'u durdurmaz, statik Pod'a dokunulmaz. İstek yolu 11 durak; belirti hangi durakta kesildiğini söyler; iki farklı 403: cannot RBAC, maximum ve quota admission; sıradan bir Pod restricted-v2 alır. Operator'lar platformu ayakta tutar; CVO platformu, OLM eklentileri yönetir; elle düzeltme geri alınır. ClusterOperator'da Progressing arıza değildir; Degraded ve Available birlikte True ise çalışıyor ama sağlıksız. Node bir cihaz gibi yönetilir: kubelet ve CRI-O systemd servisi, RHCOS değişmez, MCO yapılandırır; erişim oc debug node ile.
Durum: modül DOCUMENTED; bilgiler 2026-12-08'de belge ve kaynak koddan doğrulandı, lablar henüz sahibi tarafından gerçek bir cluster'da çalıştırılmadı; 3 üyeli etcd ve HA çıktıları kayıtlı örneklerdir. Doğrulanmalı maddeleri field-notes dosyasında.
Sıradaki modül M10: OpenShift yönetimi; bu modülde gördüğünüz admission, SCC, kota ve Operator'lar orada yönetilecek. Önce quiz, cheatsheet ve mini proje.
Soru: Bu modülden yarın işinizde kullanacağınız tek şey ne?
:::

## 65. Kaynaklar
<!-- type: table -->

- Konu
- Kaynak
- Ne için
- Mimari, control plane
- openshift-docs: control-plane, architecture-machine-roles
- Bileşenler, statik Pod, 3/4/5 control plane
- Admission ve SCC
- admission-plug-ins-about, -default; security-context-constraints-about
- Zincir, eklenti listesi, SCC
- Operator modeli
- operators-overview, cluster-capabilities; openshift/api ClusterOperator
- CVO, OLM, koşullar, capability
- Node ve RHCOS
- rhcos-key-features, rhcos-about-ignition, verifying-crio-status
- RHCOS, Ignition, CRI-O, MCO
- Upstream
- kubernetes.io: Admission control, Static Pods; etcd.io FAQ
- Aşamalar, ayna Pod, çoğunluk
- Ders notu
- M09 README, bölüm 15 ve 17
- Tam liste; doğrulama 2026-12-08

**Ana mesaj:** Doğrulama 2026-12-08: belge ve kaynak kod; gerçek cluster'da çalıştırılmadı (DOCUMENTED).

::: notes
Süre: 2 dk.
Kaynakların tam listesi ders notunun 15. bölümünde, resmî doküman eşlemesi 17. bölümünde. Doğrulama tarihi 2026-12-08. docs.redhat.com otomatik erişimde 403 döndürdüğü için belge içerikleri openshift-docs deposunun enterprise-4.22 ve enterprise-5.0 dallarından, komut davranışları oc, openshift/api ve machine-config-operator kaynak kodundan ve kubernetes.io'dan doğrulandı. Birincil kaynak resmî belgelerdir.
Gerçek bir cluster'da çalıştırılmayan her madde doğrulanmalı olarak işaretli: OpenShift Local'da rpm-ostree ve findmnt görünümü, Ignition sonuç dosyası, kubeadmin'in SCC seçimi, oc adm release info süresi. Ders öncesi bir kez deneyip field-notes dosyasına yazın.
Hızlı not sayfası cheatsheet.md, quiz quiz.md; (CA) işareti cluster-admin gerektiren komutları gösterir.
Soru: Takıldığınızda ilk hangi kaynağa bakacaksınız?
:::
