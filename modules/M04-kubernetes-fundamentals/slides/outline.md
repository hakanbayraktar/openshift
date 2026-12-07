# M04 — Kubernetes Temel Kavramları: Slayt Metni ve Konuşmacı Notları

M04 destesinin (`M04-kubernetes-fundamentals.pptx`) slayt metinleri ve konuşmacı notları.

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. Kubernetes Temel Kavramları
<!-- type: cover -->

- MODÜL 04 · SEVİYE 0 — ÖN HAZIRLIK
- OpenShift'in çekirdeği: cluster, bildirimsel model, kubectl, YAML, Pod, Deployment, Service ve depolama.
- Süre
- Teori ~240 dk + lab ~300 dk
- Ön koşul
- M00–M03 tamamlandı
- Ortam
- kind · rootless Podman · RHEL 10 VM
- Uygulama nesneleri
- Deployment · Service · PVC
- API ve denetleyiciler
- kubectl · uzlaştırma döngüsü
- Control plane
- API sunucusu · etcd · scheduler
- Node
- kubelet · kube-proxy · runtime
- Lab ortamı
- kind · Podman · RHEL 10

::: notes
Süre: 3 dk.
M04'e hoş geldiniz. Bugüne kadar tek makinede, elle container çalıştırdık. Bu modülde aynı işi cluster ölçeğinde, otomatik yapan sistemi öğreniyoruz: Kubernetes.
Sağdaki katmanlar modülün haritası: en altta lab ortamımız, üstünde node, control plane, API ve denetleyiciler, en üstte sizin yazacağınız uygulama nesneleri.
Süre yaklaşık dokuz saat: 240 dakika anlatım, 300 dakika lab. İki güne bölmenizi öneriyoruz: birinci gün Pod, Deployment ve Service; ikinci gün yapılandırma, probe, depolama ve challenge.
Soru: Daha önce bir Kubernetes cluster'ı gördünüz mü, ya da yalnızca adını mı duydunuz?
:::

## 2. OpenShift, Kubernetes'in üstüne kuruludur
<!-- type: stack -->

*OpenShift'te dağıttığınız her uygulama arka planda bir Deployment, Pod ve Service'tir.*

- OpenShift ekleri
- Route · Project · oc · build
- Kubernetes API nesneleri
- Pod · Deployment · Service
- Container çalışma zamanı
- containerd veya CRI-O
- Linux
- RHEL · M01–M03 temeli
- Köprü: Kubernetes'ten OpenShift'e
- Aynen geçerli
- Bu modüldeki her kavram M06 ve sonrasında birebir aynıdır.
- kubectl → oc
- oc, kubectl komutlarının hepsini içerir; ek komutlar getirir.
- Namespace → Project
- Project, ek açıklama ve erişim kurallarıyla gelen namespace'tir.

**Ana mesaj:** Önce temeli öğrenin: farklar (Route, Project, build) M06 sonrasında eklenir.

::: notes
Süre: 5 dk.
Neden OpenShift kursunda önce saf Kubernetes öğreniyoruz? Çünkü OpenShift, Kubernetes'in üzerine kurulmuş bir platform. OpenShift'te bir uygulama dağıttığınızda arka planda çalışan şey bir Deployment, bir Pod, bir Service.
Soldaki katmanlara bakın: en altta Linux, üstünde container çalışma zamanı: kind'da containerd, OpenShift'te CRI-O. Üstünde Kubernetes API nesneleri. En üstte OpenShift'in kendi eklentileri: Route, Project, oc istemcisi, build'ler, web console.
Sağdaki üç kutu köprü: kubectl komutları oc ile de çalışır; Namespace'in OpenShift'teki yüzü Project; bu modüldeki her nesne OpenShift'te birebir aynı.
Bir uyarı: OpenShift'te container'lar rastgele, root olmayan bir kullanıcı kimliğiyle çalışır. M01 ve M03'te gördük; bu yüzden lab image'ları root gerektirmeyecek şekilde seçildi.
Soru: Daha önce OpenShift'te uygulama dağıtan oldu mu? Orada hangi nesneleri gördünüz?
:::

## 3. Bu modülün sonunda neler yapabileceksiniz?
<!-- type: cards -->

- H1 · Mimari
- Parçaları ve uzlaştırmayı açıklar.
- H2 · YAML
- Manifest yazar; kaynak yönetir.
- H3 · Dağıtım
- Dağıtır, ölçekler, günceller.
- H4 · Service
- Selector ile Service yapılandırır.
- H5 · Config
- Config bağlar; probe, limit tanımlar.
- H6 · Veri
- Job çalıştırır; kalıcı veri ister.
- H7 · Teşhis
- Kök nedeni describe ve logs ile bulur.
- Mini proje
- Uygulamayı tek apply ile kurar.

**Ana mesaj:** H1–H7 quiz sorularına ve mini proje ölçütlerine bağlıdır; her hedef bir labla ölçülür.

::: notes
Süre: 3 dk.
Yedi öğrenme hedefi ve bir mini proje. Fiillere dikkat edin: açıklar, yazar, yapılandırır, tanımlar, teşhis eder. Hepsi elle, terminalde yapılacak işler.
Hedef izlenebilirlik tablosu ders notunda: H1 LAB-04-01 ve 03'te, H2 LAB-04-01 ve 02'de, H4 LAB-04-04'te, H7 bütün labların hata bölümlerinde ve LAB-04-09'da ölçülür.
Soru: Bu sekiz karttan hangisi size en yabancı geliyor? Cevapları not alın; o başlıkta biraz daha yavaş gideriz.
:::

## 4. Dokuz lab, altı durak
<!-- type: chevrons -->

*Her durak kısa bir anlatımla başlar, bir labla biter; son lab bir challenge'dır.*

- Cluster, kubectl
- LAB-04-01
- YAML, Pod
- LAB-04-02
- Deployment
- LAB-04-03
- Service, label
- LAB-04-04
- Config, probe, limit
- LAB-04-05, 06
- Job, depolama, challenge
- LAB-04-07, 08, 09
- İki ders günü önerisi
- Gün 1
- Ders notu 5.1–5.10 · LAB-04-01…04
- Gün 2
- 5.11–5.16 · LAB-04-05…09

**Ana mesaj:** Lablar sırayla yapılır: ilk iki lab cluster'ı ve lab04 namespace'ini kurar.

::: notes
Süre: 3 dk.
Gündem altı durak, dokuz lab. LAB-04-01 cluster'ı, LAB-04-02 lab04 namespace'ini kurar; sonraki lablar ikisini de kullanır. Her lab kendi oluşturduğu iş yüklerini kendi temizlik adımında siler.
İki gün önerisi: birinci gün Deployment ve Service dahil LAB-04-01'den 04'e; ikinci gün Ingress, ConfigMap, probe, depolama ve LAB-04-05'ten 09'a.
Son lab, LAB-04-09, bir challenge: beş kasıtlı hatayı rehbersiz bulacaksınız.
Soru: Hangi durak sizin işinizde en çok işe yarayacak?
:::

## 5. Labları nerede yapacağız?
<!-- type: board -->

*Her öğrenci kendi cluster'ını kurar; paylaşımlı cluster gerekmez.*

- Ana yol · Linux
- RHEL 10 GCP VM (PAYG)
- Podman dnf ile RHUI'den; kayıt gerekmez
- Cluster rootless: sudo yalnızca kurulumda
- VM ücretlidir: oturum sonunda durdurun
- OpenShift Local aynı VM'deyse crc stop
- macOS · Windows
- Podman machine
- macOS: en az 4 GB bellek, 2 CPU (öneri)
- Windows: komutlar WSL2 içinde, bash
- Windows: machine rootful olmalı
- Rootless/rootful ve WSL2 yolu: doğrulanmalı
- Yedek yollar
- Developer Sandbox · OpenShift Local
- Sandbox: cluster kurulmaz, kendi projeniz
- Node görme, namespace oluşturma yok
- NodePort, LoadBalancer kısıtlı (doğrulanmadı)
- OpenShift Local: uyumlu ama ağır

**Ana mesaj:** Ana yol: RHEL 10 üzerinde rootless Podman ile kind; yedek: Developer Sandbox.

::: notes
Süre: 4 dk.
Ana yolumuz kind: Kubernetes IN Docker. Her Kubernetes node'unu bir container olarak çalıştırır; biz Podman ile kullanacağız. Tek container'lık, tam yetkili, saf Kubernetes cluster'ı birkaç dakikada kurulur, saniyeler içinde silinir.
Birinci sütun kursun ana yolu: GCP'deki RHEL 10 VM'i. PAYG imajında Podman dnf ile RHUI depolarından kurulur, kayıt gerekmez. VM saatlik ücretlidir; oturum sonunda durdurun. Bu ders notunda fiyat vermiyoruz.
İkinci sütun macOS ve Windows. Windows'ta bütün komutlar bir WSL2 Linux dağıtımında çalışır; Podman machine rootful olmalı. Sarı kutular doğrulanmamış noktalar; kendi makinenizde denerken not alın.
Üçüncü sütun yedek yollar: Developer Sandbox'ta cluster kurmazsınız, hazır bir projeye bağlanırsınız; node göremez, namespace oluşturamazsınız.
Lab image'ları üç tane: agnhost, ubi10 httpd-24 ve ubi-minimal. Çok eski x86 işlemcide UBI 10 açılmaz; o durumda ubi9 yedeklerini kullanın.
Soru: Sizin lab makineniz hangisi? Podman çalışıyor mu?
:::

## 6. kind: tüm cluster tek bir Podman container'ında
<!-- type: diagram -->

*kind, her node'u bir container yapar; cluster rootless Podman ile sudo olmadan çalışır.*

- RHEL 10 lab VM (kernel-modules-extra yüklü)
- Rootless Podman (normal kullanıcı)
- m04-control-plane: node = bir container
- kube-apiserver
- etcd
- kube-scheduler
- controller-manager
- kube-proxy (nftables)
- CoreDNS
- kube-system Pod'ları
- lab04 namespace'indeki Pod'larınız
- web
- client
- hepsi aynı node'da
- Rootless kurulum ön kontrolü
- cgroup v2 ve systemd 252+
- kernel-modules-extra: iptables modülleri
- kube-proxy nftables kipinde
- sudo yalnızca kurulumda

**Ana mesaj:** kind tek container'dır; üretimde control plane en az üç makinede çalışır.

::: notes
Süre: 5 dk.
Bu çizim lab ortamımızın haritası. En dışta RHEL 10 lab makinesi. İçinde, normal kullanıcı olarak çalışan rootless Podman. Onun içinde tek bir container: m04-control-plane. Kubernetes node'unun kendisi bir Podman container'ı.
Node'un içinde control plane bileşenleri birer Pod olarak çalışır: kubectl get pods -n kube-system ile hepsini LAB-04-01'de göreceksiniz. Kendi Pod'larınız da aynı node'da, lab04 namespace'inde.
Sağdaki dört kutu rootless kurulumun ön koşulları. RHEL 10'da kind'ın ağ bileşenleri için iptables çekirdek modülleri gerekir ve bu modüller kernel-modules-extra paketindedir; paket çalışan çekirdekle aynı sürümde olmalı. Kursun kind yapılandırması kube-proxy'yi nftables kipinde çalıştırır. nftables kipi ve SELinux birlikteyken davranış RHEL 10'da henüz doğrulanmadı; field-notes'a not düşün.
Uyarı: kind öğrenme ortamıdır. Tek node, yedeksiz etcd; üretimde kullanılmaz. Ama öğrendiğiniz nesneler üretimde aynıdır.
Soru: Node'un bir container olması size ne düşündürüyor? Cluster'ı silmek neden saniyeler sürer?
:::

## 7. Sürüm kayması: kubectl ± 1 minor
<!-- type: diagram -->

*kubectl, API sunucusundan en fazla bir alt sürüm (minor) eski veya yeni olabilir.*

- Kubernetes sürümü
- Cluster (API sunucusu)
- kubectl v1.37.3
- v1.35
- v1.36
- v1.37
- v1.38
- OpenShift 4.22
- Kubernetes 1.35
- OpenShift 5.0
- Kubernetes 1.36
- kind v0.33.0
- varsayılan v1.37.0
- desteklenen aralık: v1.36 · v1.37 · v1.38
- fark 2: kural dışı
- OpenShift'e bağlanırken web console → ? → Command Line Tools sayfasından cluster'la eşleşen oc (ve kubectl) indirilir.

**Ana mesaj:** kubectl v1.37: OpenShift 5.0 ile uyumlu, 4.22 ile değil; eşleşen oc kullanın.

::: notes
Süre: 4 dk.
Sürüm kuralı basit: kubectl, bağlandığı API sunucusundan en fazla bir alt sürüm eski ya da yeni olabilir.
Üstte Kubernetes sürümleri. Kırmızı OpenShift kutuları: OpenShift 4.22 Kubernetes 1.35'e, OpenShift 5.0 Kubernetes 1.36'ya dayanır. kind v0.33.0'ın varsayılan düğüm image'ı Kubernetes 1.37.0.
Kursun kubectl'i v1.37.3, yani yeşil aralık 1.36, 1.37 ve 1.38. OpenShift 5.0 bu aralığın içinde, fark bir. OpenShift 4.22 dışında, fark iki.
Bunu doğru okuyun: kurala göre desteklenmiyor demek, hemen bozulur demek değil. Ama kural bu ve ENV-00, ENV-01'de kendi cluster'ınıza uygun istemciyi kullanın: web console'daki Command Line Tools sayfası ya da kubectl yerine oc yazmak.
Sürümler 7 Aralık 2026'da doğrulandı; versions.yaml güncel kaynaktır.
Soru: Elinizdeki kubectl'in sürümünü nasıl öğrenirsiniz? (kubectl version)
:::

## 8. Altı iş: elle yaparsanız ne olur?
<!-- type: cards -->

*Bir makinede bir container kolaydır; yüz container ve on makine elle yönetilemez.*

- Zamanlama
- Boş CPU ve belleğe göre node seçilir.
- Kendini onarma
- Çöken container yeniden başlar; Pod taşınır.
- Ölçekleme
- replicas: 5 yazın veya tek komut çalıştırın.
- Servis keşfi
- Service sabit ad ve IP verir.
- Yuvarlanan güncelleme
- Kademeli güncelleme, kolay geri alma.
- Yapılandırma ve sırlar
- ConfigMap ve Secret Pod'a bağlanır.

**Ana mesaj:** Kubernetes bu altı işi otomatikleştirir; siz yalnızca istenen durumu yazarsınız.

::: notes
Süre: 7 dk.
M03'te podman run ile bir container başlattınız. Bir makine, bir container için mükemmel. Şimdi aynı işi yüz container ve on makine için düşünün: gece üçte bir container çöktüğünde kim yeniden başlatacak? Bir makine bozulunca container'lar nereye taşınacak? Yeni sürüm kesintisiz nasıl yayılacak? Container'lar birbirini nasıl bulacak?
Altı kart bu soruların cevabı. Zamanlama: boş yeri olan node'u zamanlayıcı seçer. Kendini onarma: kubelet çöken container'ı yeniden başlatır, denetleyici eksik Pod'un yerine yenisini başka node'da açar. Ölçekleme: replicas değerini değiştirmek yeter. Servis keşfi: IP değişir, Service'in adı ve sanal IP'si sabit kalır. Güncelleme: image'ı değiştirirsiniz, Pod'lar kademeli değişir. Yapılandırma: ConfigMap ve Secret merkezde.
Kubernetes ne değildir? Uygulamanızı derlemez, image üretmez, veritabanı ya da izleme sistemi içermez. Bir platform yapı taşıdır; OpenShift gibi ürünler üstüne geliştirici araçları, güvenlik varsayılanları ve işletim kolaylığı ekler.
Soru: Bu altı işten hangisini bugün elle yapıyorsunuz ve en çok hangisinde zorlanıyorsunuz?
:::

## 9. Control plane karar verir, node işi yapar
<!-- type: diagram -->

*Bileşenler birbirine emir vermez; hepsi yalnızca API sunucusuyla konuşur.*

- kubectl
- siz
- CONTROL PLANE · karar verir
- API sunucusu · kube-apiserver
- kimlik, yetki, doğrulama; tek kapı
- etcd
- durum deposu
- Scheduler
- node seçer
- Controller
- denetleyiciler
- Yeni Pod'u görür, node seçer, durumu etcd'ye yazar: hepsi API sunucusunun üzerinden.
- NODE · işi yapar
- kubelet
- Pod'ları başlatır, probe çalıştırır
- Runtime
- containerd · CRI-O
- kube-proxy
- Service kuralları
- Pod

**Ana mesaj:** API sunucusu tek doğruluk kaynağıdır; durum etcd'de, işi kubelet yapar.

::: notes
Süre: 8 dk.
Bir Kubernetes cluster'ı iki tür parçadan oluşur: kararları veren control plane ve işi yapan node'lar.
Soldan başlayın: siz kubectl ile yalnızca API sunucusuyla konuşursunuz. API sunucusu her isteği karşılar: kimliği ve yetkiyi denetler, nesneyi doğrular, etcd'ye yazar. etcd cluster'ın bütün durumunu, yani her nesnenin spec ve status'unu saklayan anahtar-değer veritabanı. Scheduler, henüz node'a atanmamış Pod'ları görür ve kaynak durumuna göre bir node seçer. Controller manager, ReplicaSet, Deployment, Job gibi kaynakların denetleyicilerini çalıştırır.
Sağdaki node: kubelet kendisine atanan Pod'ların container'larını çalışma zamanına başlattırır, probe'ları çalıştırır, durumu API sunucusuna bildirir. Container çalışma zamanı container'ları fiilen çalıştırır: kind'da genellikle containerd, OpenShift'te CRI-O. kube-proxy Service'lerin sanal IP'lerine gelen trafiği Pod'lara yönlendiren ağ kurallarını node'da kurar.
En önemli cümle: bileşenler birbirine doğrudan emir vermez, hepsi API sunucusunu izler ve ona yazar.
Kapsam sınırı: control plane iç yapısı, etcd, zamanlayıcı algoritması M09'da; CNI M14'te. Bugün haritayı öğreniyoruz.
Soru: kubectl sonuç vermiyorsa, hangi iki parçadan şüphelenirsiniz? (API sunucusu ve kubeconfig)
:::

## 10. Uzlaştırma döngüsü: istenen ve gerçek durum
<!-- type: diagram -->

*Siz istenen durumu yazarsınız; denetleyiciler gerçek durumu durmadan ona yaklaştırır.*

- İstenen durum
- spec: replicas: 3
- Gerçek durum
- status: 2 Pod çalışıyor
- Denetleyici
- istenen = gerçek mi?
- Eylem
- 1 Pod oluştur
- Bekle
- izlemeye devam et
- fark var
- fark yok
- eylem sonrası yeni gerçek durum: 3 Pod
- Pod'u elle silerseniz fark yine görülür ve döngü yeni Pod açar.

**Ana mesaj:** Kendini onarma ayrı bir özellik değil; bu döngünün doğal sonucudur.

::: notes
Süre: 7 dk.
Bildirimsel modelin kalbi bu döngü. Siz "3 kopya çalışsın" yazarsınız: bu istenen durum, manifest'te spec altında durur. Cluster'da o an ne varsa gerçek durum; status altında görünür.
Denetleyici sürekli sorar: istenen ile gerçek aynı mı? Örnekte istenen üç, gerçek iki. Fark var; denetleyici bir Pod oluşturur. Gerçek durum üç olur, döngü yine sorar; bu kez fark yok, izlemeye devam eder.
Bir Pod'u elle silerseniz denetleyici "istenen üç, gerçek iki" farkını görür ve yenisini oluşturur. Kendini onarma ayrı bir özellik değil, bu döngünün sonucu. kubectl apply'ın tekrar tekrar güvenle çalıştırılabilmesinin nedeni de bu: zaten istenen durumdaysa yapılacak bir şey yok.
M01'deki systemd ile karşılaştırın: systemctl enable ile "bu servis açılışta çalışsın" demiştiniz. Kubernetes aynı fikri bütün cluster'a ve her kaynak türüne uygular.
Soru: Bir Pod'u sildiğinizde ne olacağını tahmin edin; LAB-04-03'te göreceğiz.
:::

## 11. kubectl apply'dan çalışan Pod'a: kim ne yapar?
<!-- type: diagram -->

*Hiçbir bileşen diğerine emir vermez; hepsi API sunucusunu izler ve ona yazar.*

- Siz
- kubectl
- API sunucusu
- tek kapı
- etcd
- durum
- Denetleyici
- Deployment, RS
- Scheduler
- node seçer
- kubelet
- node
- Deployment x3
- kaydet
- ReplicaSet ve 3 Pod oluştur
- her Pod için node seç
- bana atanan Pod'lar?
- kubelet: image çeker, container başlatır, probe'ları çalıştırır
- status: Running, Ready

**Ana mesaj:** Bir bileşen durursa istenen durum etcd'de kalır; geri gelince uzlaştırma sürer.

::: notes
Süre: 7 dk.
Bu sıra diyagramı bir kubectl apply komutunun Pod'lara dönüşümü. Soldan sağa katılımcılar, yukarıdan aşağıya zaman.
Bir: siz Deployment'ı gönderirsiniz. İki: API sunucusu nesneyi etcd'ye kaydeder. Üç: Deployment ve ReplicaSet denetleyicileri yeni Deployment'ı görür, ReplicaSet oluşturur; sonra ReplicaSet "istenen üç, gerçek sıfır" der ve üç Pod oluşturur. Dört: scheduler atanmamış üç Pod'u görür ve her birine bir node seçer. Beş: ilgili node'daki kubelet bana atanmış Pod var mı diye bakar. Altı: image'ı çeker, container'ı başlatır, probe'ları çalıştırır. Yedi: durumu Running ve Ready olarak API sunucusuna yazar.
Her denetleyici yalnızca kendi işini yapar: Deployment denetleyicisi ReplicaSet oluşturur, ReplicaSet denetleyicisi Pod oluşturur, scheduler node atar, kubelet çalıştırır.
Bir parça geçici durursa istenen durum etcd'de kalır; geri geldiğinde kaldığı yerden devam eder.
Soru: Scheduler durursa mevcut Pod'lara ne olur, yeni Pod'a ne olur? (Mevcutlar çalışmaya devam eder; yeni Pod Pending kalır.)
:::

## 12. Buyurgan ve bildirimsel: hangisi ne zaman?
<!-- type: compare -->

*Kubernetes'te her şey bir API kaynağıdır; oluşturmak "şu nesneyi kaydet" demektir.*

- BUYURGAN · "şunu yap"
- Komutla anlatır
- kubectl create deployment web --replicas=3
- Tekrar çalıştırınca
- Çoğu zaman hata: "already exists"
- Kayıt
- Yalnızca komut geçmişinizde kalır
- Ne zaman?
- Hızlı deneme, iskelet üretme
- BİLDİRİMSEL · "böyle olsun"
- YAML ile anlatır
- replicas: 3 yazılır, kubectl apply -f
- Zaten istenen durumdaysa unchanged
- YAML Git'te durur; kim neyi değiştirdi görülür
- Kalıcı her şey: uygulama, ortam
- vs

**Ana mesaj:** Kalıcı olan her şey YAML'da ve Git'te durur; buyurgan komut denemeler içindir.

::: notes
Süre: 5 dk.
Kubernetes'te her şey bir API kaynağıdır: Pod, Service, Namespace, hatta node'un kendisi. Bir şey oluşturmak API sunucusuna "şu nesneyi kaydet" demektir.
İki çalışma biçimi var. Buyurgan: ne yapılacağını söylersiniz, kubectl create deployment web ve seçenekler. Bildirimsel: ne istediğinizi bir YAML'da tarif edersiniz ve kubectl apply -f ile uygularsınız.
Farkı tekrar çalıştırınca görürsünüz: buyurgan komut ikinci seferde çoğu zaman "already exists" der; apply ise zaten istenen durumdaysa unchanged der. Bildirimsel yolun YAML'ı Git'te durur; kim neyi ne zaman değiştirdi görülür. Yarın GitOps'un girdisi de bugün Git'te tuttuğunuz manifest'ler.
Buyurgan komutun iyi olduğu yer hızlı deneme ve iskelet üretme: --dry-run=client -o yaml. Bunu YAML slaytında göreceğiz.
Soru: Bir kopya sayısını acil değiştirmeniz gerekirse hangisini kullanırsınız, sonra ne yaparsınız? (Komut; sonra dosyaya yansıtırım.)
:::

## 13. kubectl kalıbı ve kubeconfig: nereye, kim olarak?
<!-- type: diagram -->

*Her komut aynı kalıptadır; hangi cluster'a gideceğini kubeconfig belirler.*

- kubectl
- istemci
- get
- eylem
- pods
- kaynak türü
- web
- ad
- -n lab04
- namespace
- -o wide
- çıktı
- Kısa adlar: po, deploy, rs, svc, cm, ns, pvc, ing (kubectl api-resources, SHORTNAMES sütunu)
- kubeconfig
- ~/.kube/config
- cluster
- API adresi + sertifika
- kullanıcı
- kimlik bilgisi
- context
- kind-m04
- lab04
- kubeconfig cluster'a tam erişim verir: paylaşmayın, repoya koymayın; OpenShift Local varsa onun context'leri de çıkar.

**Ana mesaj:** Yıkıcı bir komuttan önce her zaman: kubectl config current-context.

::: notes
Süre: 7 dk.
Üstte kubectl komutunun kalıbı: kubectl, eylem, kaynak türü, isteğe bağlı ad ve seçenekler. kubectl get pods web -n lab04 -o wide. Kısa adlar işi hızlandırır: po, deploy, rs, svc, cm, ns, pvc, ing. Tam liste kubectl api-resources çıktısında.
Altta kubeconfig: kubectl hangi cluster'a hangi kimlikle bağlanacağını bu dosyadan okar. Üç liste var: cluster'lar, kullanıcılar ve bunları eşleyen context'ler. Her context'in bir varsayılan namespace'i olabilir. Komutlar: kubectl config get-contexts, current-context, use-context kind-m04 ve set-context --current --namespace=lab04. Bundan sonra -n yazmanız gerekmez.
Kırmızı uyarı iki parçalı: en sık ve en tehlikeli hata yanlış context'te çalışmak; silmeden önce current-context'e bakın. İkincisi kubeconfig'in bir anahtar gibi olması.
Tablodaki hata: "No resources found" ama kaynağı oluşturdunuz: genellikle yanlış namespace ya da yanlış context. "connection to localhost:8080 refused": kubectl kubeconfig bulamıyor.
Soru: Bir cluster'da silme komutu yazmadan önce hangi iki şeye bakarsınız? (context ve namespace)
:::

## 14. Sekiz komutla günlük işlerin çoğu
<!-- type: cards -->

*Komutlar tek kalıpta: kubectl eylem tür ad seçenekler.*

- get
- Listeler: -o wide, -w, -l.
- describe
- Ayrıntı ve Events gösterir.
- apply -f
- İstenen durumu uygular.
- delete
- Kaynağı siler.
- logs
- Container çıktısı; --previous.
- exec
- Container'da komut çalıştırır.
- Tünel
- port-forward: Pod'a yerel port.
- explain
- Alan belgesi: explain pod.spec.

**Ana mesaj:** OpenShift'te aynı komutlar oc ile çalışır; oc kubectl'i kapsar, ek komutlar getirir.

::: notes
Süre: 5 dk.
Sekiz komut günlük işlerin çoğunu karşılar. get listeler; -o wide ek sütun, -o yaml nesnenin tamamını, -w canlı izlemeyi, -l label'a göre süzmeyi sağlar. describe bir kaynağın ayrıntısını ve en altta Events bölümünü gösterir; teşhise buradan başlarız.
apply -f dosyadaki istenen durumu uygular, bir dizin de verebilirsiniz. delete siler. logs container'ın standart çıktısını verir; container yeniden başladıysa --previous ile bir önceki çalışmanın logunu görürsünüz. exec çalışan container'da komut çalıştırır. port-forward yerel bir portu Pod'a ya da Service'e tüneller. explain bir alanın belgesini cluster'dan okur: kubectl explain deployment.spec.replicas.
İki ipucu: YAML'ı ezbere yazmayın, iskelet üretin: kubectl create deployment web --image=... --replicas=3 --dry-run=client -o yaml. Ve komut tamamlamayı açın: source <(kubectl completion bash).
OpenShift bağlantısı: aynı komutlar oc ile de çalışır; oc giriş, proje ve build için ek komutlar getirir.
Soru: Bir Pod'un neden başlamadığını görmek için hangi komutla başlarsınız? (describe)
:::

## 15. LAB-04-01 — Yerel Cluster ve kubectl ile İlk Temas
<!-- type: lab -->

- LAB-04-01
- Yerel Cluster ve kubectl ile İlk Temas
- Süre
- 35 dk
- Ortam
- ENV-02 kind · ENV-00/01 giriş
- Yetki
- sudo (kurulum) · cluster-admin
- Tür
- Rehberli
- Bu labda
- Ana makineyi hazırlayın: cgroup v2, systemd, modüller
- kind ve kubectl'i kurun, sürümleri doğrulayın
- Yapılandırma dosyasıyla cluster oluşturun
- Node'un bir Podman container'ı olduğunu görün
- kube-system Pod'larını, context'i ve API'yi keşfedin
- Başarı ölçütü: Node Ready, kube-system Pod'ları Running, context kind-m04; sürüm uyumu kontrol edilmiş.

**Ana mesaj:** Node Ready, kube-system Pod'ları Running, context kind-m04; sürüm uyumu kontrol edilmiş.

::: notes
Süre: 35 dk lab (ilk düğüm image'ı indirmesi hariç).
Lab dosyası: labs/LAB-04-01-local-cluster-and-kubectl.md.
Adım 1a RHEL 10 için kritik: kernel-modules-extra paketini çalışan çekirdekle aynı sürümde kurun ve iptables modüllerini açılışta yüklenecek şekilde ayarlayın; yoksa cluster içi ağ bileşenleri çalışmaz.
ENV-00 ve ENV-01'de cluster kurmuyorsunuz: "Alternatif yol" bölümünde mevcut cluster'a girişi yapıyorsunuz.
Eğitmen notu: lab öncesi ortam hazırlığını bir gün önce isteyin; düğüm image'ı ilk indirmede zaman alır ve sınıfta tek IP'den çok sayıda indirme hız sınırına takılabilir.
Soru: kubectl get nodes komutunun çıktısında kaç node görmeyi bekliyorsunuz?
:::

## 16. Her manifest dört üst alan taşır
<!-- type: diagram -->

*Beşinci alan olan status'u siz yazmazsınız; cluster yazar ve gerçek durumu gösterir.*

- web-pod.yaml
- apiVersion: v1
- kind: Pod
- metadata:
-   name: web
-   labels:
-     app: web
- spec:
-   containers:
-   - name: web
-     image: …/agnhost:2.68.0
-     ports:
-     - containerPort: 8080
- # status: cluster yazar
- apiVersion
- API grubu ve sürümü: v1, apps/v1, batch/v1
- kind
- Nesnenin türü: Pod, Deployment, Service
- metadata
- Kimlik: name, namespace, labels, annotations
- spec
- İSTENEN DURUM: container'lar, kopya sayısı, portlar
- status
- GERÇEK DURUM: IP, node, hazır kopya (cluster yazar)

**Ana mesaj:** Hangi tür hangi apiVersion'da? Ezberlemeyin: kubectl api-resources ve explain.

::: notes
Süre: 7 dk.
Her Kubernetes manifest'i dört üst düzey alan taşır; soldaki dosyada renklerle ayrıldı. Mavi apiVersion: nesnenin ait olduğu API grubu ve sürümü. Çekirdek grup için v1: Pod, Service, ConfigMap, Secret, Namespace, PVC. Deployment ve ReplicaSet için apps/v1, Job ve CronJob için batch/v1, Ingress için networking.k8s.io/v1.
Yeşil kind: nesnenin türü. Sarı metadata: kimlik bilgisi: ad, namespace, label'lar, annotation'lar. Kırmızı spec: istenen durum; container'lar, kopya sayısı, portlar.
Mor status: bunu siz yazmazsınız, cluster yazar: Pod'un IP'si, hangi node'da olduğu, kaç kopyanın hazır olduğu. kubectl get pod web -o yaml çıktısında spec'in altında status'u görürsünüz; LAB-04-02 adım 4'te tam bunu okuyacağız.
Pratik ipucu: hangi türün hangi apiVersion'da olduğunu ezberlemeyin. kubectl api-resources çıktısında APIVERSION sütunu var; kubectl explain deployment en üstte GROUP ve VERSION gösterir; noktayla alt alanlara inebilirsiniz.
Soru: Bir Deployment'ın apiVersion'ı nedir ve bunu cluster'a nasıl sorarsınız?
:::

## 17. YAML: beş kural ve bir tuzak
<!-- type: cards -->

*YAML insan okuması içindir; kuralları az, hataları sinsidir.*

- Girinti anlam taşır
- İki boşluk; hiyerarşiyi girinti belirler.
- Tab yasak
- Girinti yalnızca boşlukla yapılır.
- Eşleme
- anahtar: değer; iki noktadan sonra boşluk.
- Liste
- Her öğe "- " ile başlar.
- Belge ayırıcı
- Üç tire, dosyadaki nesneleri ayırır.
- Tırnak tuzağı
- yes, no, 8080: tırnak kullanın.

**Ana mesaj:** İskeleti elle yazmayın: kubectl create ... --dry-run=client -o yaml ile üretin.

::: notes
Süre: 5 dk.
Manifest hatalarının büyük kısmı bu beş kuralı çiğnemekten çıkar. Bir: girinti anlam taşır, iki boşluk. İki: Tab karakteri yasak; editörünüzü "Tab tuşu boşluk eklesin" diye ayarlayın. Üç: eşleme anahtar iki nokta boşluk değer. Dört: liste öğeleri tireyle başlar; öğe bir eşlemeyse ilk anahtar tirenin yanına yazılır, sonrakiler onunla aynı hizada. Beş: tek dosyada birden çok nesne üç tireyle ayrılır.
Tuzak: yes, no, on, off ve sayılar YAML'da metin değil sayı ya da mantıksal değer olarak okunabilir. Ortam değişkeni ve label değerleri metin olmalı; şüphede tırnak kullanın.
Hata mesajları: "error parsing x.yaml: yaml: line N" sözdizimi; "strict decoding error: unknown field" alan yanlış düzeyde. Tab arıyorsanız grep -n $'\t' dosya.yaml satır numarasını gösterir.
Soru: ports alanını yanlış girintiyle yazarsanız hangi hata türünü görürsünüz? (strict decoding error: unknown field)
:::

## 18. Pod: ortak ağı ve depolaması olan container grubu
<!-- type: diagram -->

*Kubernetes container'ı doğrudan değil, bir Pod'un içinde çalıştırır.*

- Pod · tek IP · aynı node
- web
- ana uygulama (agnhost)
- sidecar
- log taşıyan yardımcı
- ortak ağ: tek IP, birbirine localhost ile erişir
- ortak volume (tanımlanmışsa)
- Yanlış örnek: web ve veritabanını aynı Pod'a koymak; bağımsız ölçeklenmeleri gerekir.
- Pod geçicidir
- IP'ye güvenmeyin
- Yeni Pod, yeni ad ve yeni IP gelir: Service kullanın.
- Dosyalar kaybolur
- Container içinde yazılanlar gider: volume ve PVC kullanın.
- Tek tek yönetmeyin
- Deployment veya Job ile çalıştırın.

**Ana mesaj:** M03'teki podman pod ile aynı fikir; Pod'ları tek tek değil, denetleyiciyle yönetin.

::: notes
Süre: 7 dk.
Pod, Kubernetes'te çalıştırabileceğiniz en küçük birimdir. Kubernetes container'ı doğrudan çalıştırmaz, bir Pod'un içine koyar.
Bir Pod'daki bütün container'lar aynı ağ namespace'ini paylaşır: tek bir IP adresleri vardır ve birbirlerine localhost üzerinden ulaşırlar. Tanımlanmışsa aynı volume'ları bağlayabilirler. Aynı node'da birlikte zamanlanır, birlikte başlar, birlikte silinir. M03'te podman pod ve podman kube generate ile bunu görmüştünüz.
Çoğu Pod tek container'lıdır. Çok container'lı Pod, sıkı bağlı süreçler içindir: ana uygulama ve log taşıyan yan container, yani sidecar. Web ve veritabanını aynı Pod'a koymak yanlış: bağımsız ölçeklenmeleri ve güncellenmeleri gerekir.
Sağ taraf en önemli mesaj: Pod geçicidir. Silinince, node bozulunca yeni bir Pod gelir: yeni ad, yeni IP, içeride yazılan dosyalar kayıp. Bu yüzden IP'ye değil Service'e, container dosyasına değil volume'a güvenin, Pod'ları da Deployment ya da Job gibi bir denetleyiciyle yönetin.
containerPort bilgi amaçlıdır: container'ın hangi portu dinlediğini belgeler, portu dışarı açmaz.
Soru: Bir Pod'u silip aynı adla yeniden oluşturduğunuzda IP'si aynı olur mu? (Genelde hayır.)
:::

## 19. Pod aşamaları (phase) ve restartPolicy
<!-- type: timeline -->

*Beşinci değer Unknown: node ile iletişim kopunca görülür.*

- 1 · başlangıç
- Pending
- STATUS: ContainerCreating
- Kabul edildi; node veya image bekleniyor.
- 2 · çalışıyor
- Running
- READY: 1/1
- Node'a atandı; container çalışıyor.
- 3 · başarıyla bitti
- Succeeded
- STATUS: Completed
- Hepsi çıkış kodu 0 ile bitti.
- 4 · hatayla bitti
- Failed
- STATUS: Error
- En az biri sıfırdan farklı kodla bitti.

**Ana mesaj:** restartPolicy: Always (varsayılan), OnFailure, Never; hep çökerse CrashLoopBackOff olur.

::: notes
Süre: 5 dk.
Pod'un aşaması, kubectl get pod web -o jsonpath='{.status.phase}' ile okunur. Pending: Pod kabul edildi ama container'lar henüz çalışmıyor; node bekleniyor ya da image iniyor. Running: bir node'a atandı ve en az bir container çalışıyor, ya da başlıyor veya yeniden başlıyor. Succeeded: hepsi sıfır koduyla bitti. Failed: hepsi bitti ve en az biri hatayla bitti. Unknown: durum alınamıyor, çoğunlukla node ile iletişim kopmuş.
Dikkat: kubectl get pods çıktısındaki STATUS sütunu aşamadan ayrıntılıdır: ContainerCreating, CrashLoopBackOff, ImagePullBackOff, Completed, Error, OOMKilled gibi değerler container düzeyindeki nedenleri gösterir. Bunları sorun giderme bölümünde çözeceğiz.
restartPolicy: container bittiğinde kubelet ne yapsın? Always varsayılan; hangi kodla biterse bitsin yeniden başlatır ve Deployment yalnızca bunu kabul eder. OnFailure yalnızca hatayla biterse; Never hiç. Job'larda OnFailure ya da Never kullanılır.
Hep çöken bir container her seferinde biraz daha uzun bir beklemeden sonra yeniden başlatılır; bu bekleme durumuna CrashLoopBackOff denir. M03'teki kuralı hatırlayın: ana süreç, PID 1 biterse container biter.
Soru: Bir Job'un Pod'u hangi aşamada kalır? (Succeeded.)
:::

## 20. Namespace: cluster'ı mantıksal bölmelere ayırır
<!-- type: diagram -->

*Ad kapsamı verir: lab04/web ve default/web aynı anda var olabilir; yalıtım sağlamaz.*

- cluster
- default
- namespace verilmezse buraya gider
- kube-system
- API sunucusu, DNS, kube-proxy
- kube-node-lease
- node'ların "hayattayım" sinyali
- lab04
- sizin lab nesneleriniz: web, client
- Namespace'siz kaynaklar
- Node
- Namespace'in kendisi
- PersistentVolume
- StorageClass
- OpenShift: Namespace'in yüzü Project'tir. Normal kullanıcı oc new-project ile proje ister; Sandbox'ta yeni proje açılamaz.

**Ana mesaj:** Yalıtım için RBAC, kota ve ağ politikası gerekir (M10, M14); namespace düzen içindir.

::: notes
Süre: 5 dk.
Namespace, cluster'ı mantıksal bölmelere ayırır: ekipler, ortamlar ya da uygulamalar kendi namespace'lerinde çalışır. Ad kapsamı verir: bir namespace içinde aynı türden iki nesnenin adı aynı olamaz ama farklı namespace'lerde olabilir: lab04/web ve default/web.
Hazır gelen namespace'ler: default, namespace vermezseniz nesneler buraya gider. kube-system Kubernetes'in kendi bileşenleri. kube-public herkesin okuyabildiği küçük bilgiler, nadiren kullanılır. kube-node-lease node'ların hayattayım sinyalleri. kind'a özgü local-path-storage varsayılan depolama sağlayıcısı.
Turuncu kutu: bazı kaynaklar bir namespace'e ait değildir: node, namespace'in kendisi, PV ve StorageClass. kubectl api-resources çıktısındaki NAMESPACED sütunu bunu gösterir.
Önemli yanlış anlama: namespace tek başına ağ ya da güvenlik yalıtımı sağlamaz; RBAC, ResourceQuota ve ağ politikaları namespace'e bağlanır, onları M10 ve M14'te göreceğiz.
OpenShift: aynı namespace, ama Project olarak ek açıklamalar ve proje şablonuyla gelir. Developer Sandbox'ta size hazır bir proje verilir.
Soru: İki ekip aynı cluster'ı paylaşıyorsa namespace tek başına yeterli mi? Neden?
:::

## 21. LAB-04-02 — İlk Pod, Namespace ve YAML Manifest
<!-- type: lab -->

- LAB-04-02
- İlk Pod, Namespace ve YAML Manifest
- Süre
- 35 dk
- Ortam
- ENV-02 · ENV-00 · ENV-01
- Yetki
- cluster-admin, sonra namespace
- Tür
- Rehberli
- Bu labda
- lab04 namespace'ini oluşturun, varsayılan yapın
- Pod: buyurgan (kubectl run) ve YAML ile
- describe, logs, exec ile Pod'un içine bakın
- spec ve status farkını okuyun
- port-forward ve çok container'lı Pod
- Pod aşamaları ve geçiciliği
- Başarı ölçütü: Elle yazdığınız manifest Pod'u Running yapıyor; spec ile status farkı ve Pod'un geçiciliği açıklanabiliyor.

**Ana mesaj:** Elle yazdığınız manifest Pod'u Running yapıyor; spec ile status farkı ve Pod'un geçiciliği açıklanabiliyor.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-04-02-pods-namespaces-yaml.md.
Developer Sandbox'ta Namespace oluşturma adımı atlanır; size verilen projeyi kullanırsınız. OpenShift Local'da namespace yerine oc new-project kullanılır.
Eğitmen notu: önce kubectl run ile buyurgan Pod, sonra --dry-run=client -o yaml ile iskelet üretip buyurgan Pod'u silmek, ardından elle YAML yazmak sırası bilinçli: önce elle, sonra otomasyon.
Soru: Buyurgan Pod ile YAML Pod'u arasındaki farkı kendi cümlenizle anlatın.
:::

## 22. Deployment → ReplicaSet → Pod: sahiplik zinciri
<!-- type: diagram -->

*Deployment ReplicaSet'i, ReplicaSet Pod'ları yönetir; adlar bu zinciri gösterir.*

- Deployment web
- siz yönetirsiniz: image, replicas
- ReplicaSet
- web-7c9f8d6b5c: şablonun bir sürümü
- sahibi
- web-7c9f8d6b5c-abcde
- Pod · app=web · Running
- web-7c9f8d6b5c-fghij
- web-7c9f8d6b5c-klmno
- Adlandırma
- ReplicaSet adı = Deployment adı + şablon özeti; Pod adı = ReplicaSet adı + rastgele ek.
- ownerReferences alanı sahibi gösterir; üstteki silinince alttakiler de silinir.

**Ana mesaj:** Pod'u değil Deployment'ı düzenleyin: Pod'a yapılan değişiklik silinince kaybolur.

::: notes
Süre: 7 dk.
ReplicaSet "bu şablondan her zaman N tane Pod çalışsın" der; Pod sayısı azalırsa yenisini oluşturur, fazlaysa siler. Ama ReplicaSet'i neredeyse hiç elle yazmazsınız; onu bir Deployment yönetir.
Deployment, ReplicaSet'in üstüne sürüm yönetimi ekler: image'ı değiştirdiğinizde yeni bir ReplicaSet oluşturur, yeni Pod'ları kademeli artırıp eskileri azaltır ve eski ReplicaSet'i geri alma için saklar.
Adlara dikkat edin: ReplicaSet adı Deployment adı artı şablonun özet değeri; Pod adı ReplicaSet adı artı rastgele ek. Her Pod'un metadata.ownerReferences alanı ReplicaSet'i, ReplicaSet'inki Deployment'ı gösterir. Bu yüzden Deployment'ı silerseniz zincirleme silme olur; LAB-04-03 adım 7'de göreceğiz.
Not: kubectl edit pod ile bir Pod'u düzenlemek kalıcı değildir. Pod silinince ReplicaSet onu şablondaki haliyle yeniden oluşturur. Değişikliği Deployment'ta yapın.
Soru: Üç Pod'dan birini silerseniz ReplicaSet ne yapar ve Pod'un adı aynı mı olur? (Yenisi açılır, adı farklıdır.)
:::

## 23. Deployment YAML'ında üç kritik yer
<!-- type: diagram -->

*Kopya sayısı, selector ve şablon label'ları: ikisi birbirine kilitlidir.*

- web-deployment.yaml
- apiVersion: apps/v1
- kind: Deployment
- metadata:
-   name: web
- spec:
-   replicas: 3
-   selector:
-     matchLabels:
-       app: web
-   template:
-     metadata:
-       labels:
-         app: web
-     spec:
-       containers:
-       - name: web
- replicas: 3
- İstenen Pod sayısı.
- selector.matchLabels
- Hangi Pod'ların kendisinin olduğunu seçer.
- template
- Oluşturulacak Pod'un şablonu: metadata + spec.
- selector ile şablon label'ları aynı olmalı
- "selector does not match template labels"

**Ana mesaj:** selector ile şablon label'ı eşleşmezse API sunucusu nesneyi reddeder.

::: notes
Süre: 5 dk.
Deployment manifest'inde üç yere bakmanız yeter. Yeşil replicas: istenen Pod sayısı. Mavi selector.matchLabels: Deployment'ın hangi Pod'ları kendisinin sayacağı. Mor template: oluşturulacak Pod'ların şablonu; içi, Pod slaytındaki metadata ve spec ile aynı.
Kural: selector, şablonun label'larıyla eşleşmek zorunda. Soldaki dosyada iki mavi bölüm app: web. Eşleşmezse API sunucusu nesneyi "selector does not match template labels" hatasıyla reddeder. Bu, LAB-04-09'daki challenge'da da karşınıza çıkabilecek türden bir hata.
Güncelleme stratejileri, RollingUpdate, Recreate, maxSurge ve maxUnavailable, M07'de ayrıntılanır; bugün yalnızca kavramı görüyoruz.
Soru: Deployment'ın selector'ı app: web, şablonun label'ı app: site olursa ne olur? (API reddeder.)
:::

## 24. Image değişince ne olur?
<!-- type: timeline -->

*Kullanıcı kesintisiz hizmet alır: Pod'lar bir anda değil, kademeli değişir.*

- Başlangıç
- eski RS: 3 Pod
- Eski RS üç Pod çalıştırır.
- set image
- yeni RS: 0 Pod
- Yeni bir ReplicaSet oluşur.
- Kademeli geçiş
- örnek: eski 2 · yeni 1
- Yeni Pod artar, eski azalır.
- Tamam
- rollout status bekler
- Yeni RS üç Pod; eski RS saklanır.
- Sorun varsa
- rollout history
- undo önceki sürüme döner.

**Ana mesaj:** Readiness probe sayesinde hazır olmayan yeni Pod trafik almaz (LAB-04-06).

::: notes
Süre: 7 dk.
Güncellemenin beş adımı. Bir: başlangıçta eski ReplicaSet üç Pod çalıştırıyor. İki: kubectl set image deployment/web web=... komutuyla image'ı değiştirirsiniz; Deployment yeni bir ReplicaSet oluşturur, henüz sıfır Pod'la. Üç: yeni Pod'lar kademeli artar, eskiler kademeli azalır. Alttaki "eski 2, yeni 1" yalnızca örnek bir ara durum; gerçek ara sayılar stratejiye göre değişir, onu M07'de göreceğiz. Dört: yeni ReplicaSet üç Pod'a ulaşınca güncelleme biter; eski ReplicaSet sıfır Pod'la geri alma için saklanır. kubectl rollout status güncelleme bitene kadar bekler.
Beş: bir sorun çıkarsa kubectl rollout undo bir önceki sürüme döner; rollout history sürüm geçmişini gösterir. LAB-04-03 adım 6'da kasıtlı bozuk bir image ile bunu deneyeceksiniz.
Anahtar fikir: yeni Pod hazır olmadan eski Pod'lar kapatılmaz; hazır olma bilgisini readiness probe verir. Probe'u birazdan göreceğiz.
Soru: Yeni image yanlış yazılmışsa güncelleme ne olur? (Yeni Pod'lar açılmaz; eski Pod'lar çalışmaya devam eder, undo ile dönülür.)
:::

## 25. Değişikliği nerede yapıyorsunuz: komutta mı, dosyada mı?
<!-- type: compare -->

*İkisi de çalışır; ama yalnızca dosyadaki değişiklik bir sonraki apply'dan sağ çıkar.*

- KOMUTLA · deneme ve acil durum
- kubectl scale
- Kopya sayısını anında değiştirir
- kubectl set image
- Yeni yuvarlanan güncelleme başlatır
- Dosyada yok
- Sonraki apply eski değeri geri getirir
- DOSYADA · kalıcı değişiklik
- YAML'ı düzenleyin
- replicas veya image alanını değiştirin
- kubectl apply -f
- Fark uygulanır; Git'te iz kalır
- rollout undo
- Bir önceki ReplicaSet'e dönüş
- vs

**Ana mesaj:** Buyurgan komutlar deneme içindir; kalıcı değişikliği dosyada yapıp apply edin.

::: notes
Süre: 4 dk.
Bildirimsel tutarlılık uyarısı: kubectl scale ya da kubectl set image ile yaptığınız değişiklik YAML dosyanızda yoktur. Bir sonraki kubectl apply -f dosyadaki değeri geri getirir.
Kural: deneme ve acil durumda komut kullanın; kalıcı değişikliği dosyada yapın, sonra apply edin. LAB-04-03 adım 4'te ölçeklemeyi hem komutla hem dosyayla yapıp bu farkı bizzat göreceksiniz.
kubectl diff -f dosya.yaml ile uygulamadan önce önizleme yapabilirsiniz; günlük operasyon alışkanlığı olarak önerilir.
Soru: Üretimde birisi acil durumda kubectl scale yaptı; sonraki deploy'da ne olabilir?
:::

## 26. LAB-04-03 — Deployment, ReplicaSet ve Kendini Onarma
<!-- type: lab -->

- LAB-04-03
- Deployment, ReplicaSet ve Kendini Onarma
- Süre
- 35 dk
- Ortam
- ENV-02 · ENV-00 · ENV-01
- Yetki
- Namespace düzeyi
- Tür
- Rehberli
- Bu labda
- Deployment manifest'ini yazıp dağıtın
- Deployment → ReplicaSet → Pod zincirini inceleyin
- Bir Pod'u silin: kendini onarmayı izleyin
- Komutla ve dosyayla ölçekleyin
- Image güncelleyin; bozuk güncellemeyi geri alın
- Deployment'ı silin: zincirleme silme
- Başarı ölçütü: Silinen Pod'un yerine yenisi geliyor; güncelleme yeni ReplicaSet açıyor; undo çalışıyor.

**Ana mesaj:** Silinen Pod'un yerine yenisi geliyor; güncelleme yeni ReplicaSet açıyor; undo çalışıyor.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-04-03-deployments-replicasets.md.
Bu lab H1'in kendini onarma ölçütünü karşılar: bir terminalde kubectl get pods -w çalışırken diğerinde bir Pod'u silin.
Eğitmen notu: sık hata kubectl scale sonrası apply ile değeri geri almak; adım 4'te bilinçli gösterin. Bozuk güncelleme adımında yeni Pod'ların ImagePullBackOff'a düşmesini ve eski Pod'ların çalışmaya devam ettiğini vurgulayın.
Soru: Pod'u sildiğiniz anda get -w çıktısında hangi satırları gördünüz?
:::

## 27. Nesneler birbirini adla değil, label ile bulur
<!-- type: diagram -->

*Selector label'lara göre seçer; Service yalnızca eşleşen ve hazır Pod'lara trafik verir.*

- Service web
- selector: app=web
- EndpointSlice
- hazır Pod IP'leri
- Pod · app=web
- sayılır, trafik alır
- Pod · app=debug
- sayılmaz, trafik almaz
- X
- Deployment
- sayar ve yönetir (kesikli)

**Ana mesaj:** LAB-04-04: bir Pod'un label'ını değiştirin; Service'ten düşer, ReplicaSet yenisini açar.

::: notes
Süre: 7 dk.
Label, nesneye iliştirdiğiniz anahtar-değer çiftidir: app=web, tier=frontend, env=test. Kubernetes label'ların anlamını bilmez; siz anlamlandırırsınız. Selector ise label'lara göre nesne kümesi seçer.
Çizimde Service ve Deployment'ın ikisinin de selector'ı app=web. Deployment, bu selector'a uyan Pod'ları "benim Pod'larım" diye sayar; Service, bu selector'a uyan ve hazır olan Pod'lara trafik gönderir. Service'in arkasındaki hazır Pod IP'leri EndpointSlice nesnesinde tutulur. Eski Endpoints API'si 1.33'ten beri uyarı yazdırır; EndpointSlice kullanın, ama kubectl describe service çıktısındaki Endpoints satırı hızlı bakış için yeterli.
Alttaki Pod'un label'ı app=debug: ne Deployment'ın sayısına girer ne de Service'ten trafik alır. LAB-04-04 adım 4'te bir Pod'un label'ını değiştirip bunu canlı göreceksiniz: Pod Service'ten düşer ve ReplicaSet eksik kalan sayıyı tamamlamak için yeni bir Pod açar.
Label ile annotation farkı: annotation de anahtar-değerdir ama seçimde kullanılmaz; değişikliğin nedeni, sahibin bilgisi gibi bilgi taşır.
Soru: Service'in Endpoints'i boşsa ilk neye bakarsınız? (selector ve label'lara, sonra Pod'ların Ready olup olmadığına.)
:::

## 28. Service: sabit ad, sabit IP ve port eşlemesi
<!-- type: diagram -->

*Pod'lar gelip gider; Service ClusterIP ve cluster içi DNS adıyla sabit kalır.*

- İstemci Pod
- curl http://web
- Service web
- ClusterIP 10.96.x.x (örnek)
- Pod'lar
- container: 8080
- port: 80
- targetPort: 8080
- Cluster içi DNS adı
- web
- aynı namespace
- .lab04
- başka namespace'ten
- .svc.cluster.local
- tam ad
- targetPort yanlışsa
- Service var, endpoint'ler var, ama bağlantı reddedilir: curl: (7) Failed to connect.

**Ana mesaj:** port ile targetPort'u karıştırmak en sık hatadır: ikincisi uygulamanın dinlediği porttur.

::: notes
Süre: 7 dk.
Pod'lar gelip gider, IP'leri değişir. Service bir Pod grubuna sabit bir ad ve sabit bir sanal IP, ClusterIP verir; gelen trafiği selector'a uyan hazır Pod'lara dağıtır.
Çizimin iki sayısı: port, istemcilerin Service'e bağlandığı port: http://web:80. targetPort, trafiğin iletildiği container portu: uygulamanın gerçekten dinlediği 8080. Bu ikisini karıştırmak en sık yapılan hatalardan: targetPort yanlışsa Service de endpoint'ler de vardır ama bağlantı reddedilir. LAB-04-04 adım 5'te bunu kasıtlı yapacaksınız.
Her Service için cluster içi DNS'te bir ad oluşur: servis.namespace.svc.cluster.local. Aynı namespace'ten kısa ad, başka namespace'ten web.lab04. DNS sunucusu kube-system namespace'indeki CoreDNS. Bu, M02'de öğrendiğiniz DNS'in cluster içindeki karşılığı.
Çizimdeki 10.96.x.x yalnızca örnek bir ClusterIP aralığıdır; sizin cluster'ınızda farklı olabilir.
Soru: Aynı namespace'teki bir Pod'dan Service'e hangi adla ulaşırsınız? Başka namespace'ten?
:::

## 29. Dört Service türü: kim, nereden erişir?
<!-- type: ladder -->

*Her tür öncekinin üstüne ekler; ExternalName ayrı bir iştir.*

- VARSAYILAN
- ClusterIP
- Yalnızca cluster içi: sanal IP ve DNS adı.
- DIŞARIYA
- NodePort
- ClusterIP'ye ek: her node'da 30000–32767 arası bir port.
- BULUT
- LoadBalancer
- NodePort'a ek: harici IP. kind'da EXTERNAL-IP <pending>.
- DNS TAKMA ADI
- ExternalName
- Pod seçmez; dış DNS adına CNAME verir.

**Ana mesaj:** OpenShift'te dışa açmanın olağan yolu NodePort veya LoadBalancer değil, Route'tur (M07).

::: notes
Süre: 5 dk.
Dört Service türü merdiven gibi. ClusterIP varsayılan: yalnızca cluster içinden erişilir; uygulamalar arası iletişim için, web'den API'ye, API'den veritabanına. NodePort ClusterIP'ye ek olarak her node'da 30000 ile 32767 arasında bir port açar; basit test ya da kendi yük dengeleyicinizin arkası için. LoadBalancer NodePort'a ek olarak bulut sağlayıcısından ya da ortamdaki bir denetleyiciden harici yük dengeleyici ister.
kind'da bulut sağlayıcısı olmadığı için type: LoadBalancer'da EXTERNAL-IP pending kalır; bu beklenen davranış, hata değil. kind bunun için cloud-provider-kind adlı ayrı bir araç önerir; bu modülde yalnızca LAB-04-08'in isteğe bağlı adımında kullanılıyor.
ExternalName Pod seçmez; cluster dışındaki bir DNS adına takma ad verir, mesela dış veritabanına cluster içi adla erişmek için.
OpenShift bağlantısı: Service'ler aynı; ama uygulamayı dışa açmanın olağan yolu OpenShift router'ı üzerinden çalışan Route. Developer Sandbox'ta NodePort ve LoadBalancer kısıtlı olabilir; doğrulanmadı.
Soru: Test için hızlıca dışarıdan erişmek istiyorsanız hangi türü seçersiniz, üretimde neyi?
:::

## 30. Ingress: kuralı siz yazarsınız, trafiği denetleyici taşır
<!-- type: diagram -->

*HTTP katmanında tek dış girişten host adı ve URL yoluna göre Service'lere yönlendirir.*

- İstemci
- web.m04.test
- Ingress denetleyicisi
- proxy: kuralları okur
- Service web
- port 80
- Pod'lar
- app=web
- Ingress kaynağı
- host + yol kuralları (YAML)
- okur
- Siz yazarsınız
- Ingress nesnesi: hangi host, hangi yol, hangi Service.
- Cluster yöneticisi kurar
- Ingress denetleyicisi: kuralları okuyup trafiği taşıyan proxy. Yoksa trafik akmaz (LAB-04-08).
- Service türleri 4. katmanda (TCP/UDP), Ingress 7. katmanda (HTTP) çalışır; pathType: Prefix önekle, Exact tam eşleşir.

**Ana mesaj:** Denetleyici yoksa Ingress nesnesi oluşur ama hiçbir şey olmaz: ADDRESS boş kalır.

::: notes
Süre: 5 dk.
Service türleri dördüncü katmanda, TCP ve UDP düzeyinde çalışır. Web uygulamalarında genellikle tek bir dış giriş noktasından host adına ve URL yoluna göre farklı uygulamalara yönlendirmek istersiniz: shop.example.com mağaza, shop.example.com/api API. Bunu HTTP katmanında, M02'deki yedinci katmanda, Ingress yapar.
İki ayrı parça var. Ingress kaynağı kuralları tarif eden YAML nesnesi; onu siz yazarsınız. Ingress denetleyicisi, kuralları okuyup trafiği gerçekten taşıyan proxy; onu cluster yöneticisi kurar. Cluster'da denetleyici yoksa Ingress oluşturulur ama ADDRESS boş kalır, trafik akmaz. Bunu LAB-04-08'de bizzat göreceksiniz.
Manifest'te spec.rules altında host ve http.paths var; pathType Prefix önekle başlayan yollar, Exact tam eşleşme demektir. İsteğe bağlı ingressClassName hangi denetleyicinin işleyeceğini seçer.
Soru: Ingress nesnesi oluştu ama sayfa açılmıyor: ilk hangi iki şeyi kontrol edersiniz? (Denetleyici var mı, ADDRESS dolu mu.)
:::

## 31. Ingress, Gateway API ve OpenShift Route
<!-- type: board -->

*Aynı iş için üç isim: Kubernetes'te Ingress ve Gateway API, OpenShift'te Route.*

- Ingress
- Kubernetes · networking.k8s.io/v1
- Genel kullanımda; kaldırılması planlanmıyor
- API dondurulmuş: yeni özellik eklenmiyor
- Ingress NGINX denetleyicisi Mart 2026'da emekli
- Çok sayıda mevcut sistem kullanır
- Gateway API
- Yeni özelliklerin gittiği yer
- Ingress'in halefi olarak gelişiyor
- İleri ağ modülünde işlenir (M14)
- Bu modülde uygulanmaz
- OpenShift Route
- OpenShift'in kendi kaynağı
- Ingress'ten önce vardı; M07'de ayrıntı
- Router (HAProxy tabanlı) hazır kurulu gelir
- Ingress yazarsanız Route otomatik üretilir
- host alanı zorunludur
- TLS: route.openshift.io/termination

**Ana mesaj:** Ingress'i öğrenmek yine önemlidir: OpenShift onu destekler ve ondan Route üretir.

::: notes
Süre: 5 dk.
Aynı iş için üç isim. Ingress: genel kullanımda, kaldırılması planlanmıyor ama Kubernetes projesi API'yi dondurulmuş olarak işaretledi, yeni özellik eklenmiyor. Yaygın kullanılan Ingress NGINX denetleyicisi Kubernetes projesi tarafından Mart 2026'da emekliye ayrıldı: artık güncelleme ve güvenlik düzeltmesi yok. Yine de çok sayıda mevcut sistem Ingress kullanıyor ve OpenShift onu destekliyor.
Gateway API: yeni özellikler oraya geliyor; ileri ağ modülü M14'te.
OpenShift Route: OpenShift'in kendi HTTP dışa açma kaynağı, Ingress'ten önce vardı. OpenShift router'ı, HAProxy tabanlı bir Ingress denetleyicisi, hazır kurulu gelir. OpenShift'te bir Ingress oluşturduğunuzda otomatik olarak bir Route üretir ve yaşam döngüsünü yönetir; bunun için spec.rules'daki host zorunludur. TLS türü route.openshift.io/termination açıklamasıyla seçilir. Developer Sandbox'ta host adı küme alan adı altında olmalıdır; doğrulanmadı.
Soru: Elinizde mevcut bir Ingress varsa OpenShift'e taşırken ne olur? (Otomatik Route üretilir.)
:::

## 32. LAB-04-04 — Service, Label ve Selector
<!-- type: lab -->

- LAB-04-04
- Service, Label ve Selector
- Süre
- 35 dk
- Ortam
- kind · Sandbox kısıtlı
- Yetki
- Namespace düzeyi
- Tür
- Rehberli
- Bu labda
- Üç kopyalı uygulama ve test istemcisi
- ClusterIP Service oluşturun
- Service adı ve DNS ile cluster içinden erişin
- Pod label'ını değiştirin: trafikten çıkış
- targetPort hatasını teşhis edin
- NodePort deneyin; LoadBalancer pending
- Başarı ölçütü: Endpoint listesi Pod IP'leriyle eşleşiyor; label ve targetPort hatalarının nedeni açıklanabiliyor.

**Ana mesaj:** Endpoint listesi Pod IP'leriyle eşleşiyor; label ve targetPort hatalarının nedeni açıklanabiliyor.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-04-04-services-labels-selectors.md.
NodePort adımı LAB-04-01'deki kind yapılandırmasındaki port eşlemesine dayanır; cluster'ı o yapılandırmayla oluşturmayan öğrenci localhost:30080'e bağlanamaz. Sandbox ve OpenShift Local'da NodePort ve LoadBalancer adımları kısıtlıdır.
Eğitmen notu: adım 4'te label değişince Pod'un Service'ten düşmesi ve ReplicaSet'in yeni Pod açması, label'ın gücünü gösterir; sınıfa önce tahmin ettirin.
Soru: Label'ı değiştirilen Pod'a ne oldu ve ReplicaSet neden yeni Pod açtı?
:::

## 33. Yapılandırma image'dan ayrılır
<!-- type: diagram -->

*Gizli değilse ConfigMap, hassassa Secret; ikisi de Pod'a env veya dosya olarak bağlanır.*

- ConfigMap web-config
- GREETING, LOG_LEVEL
- Secret db-secret
- DB_USER, DB_PASSWORD
- Pod web
- Ortam değişkeni
- env, envFrom: printenv GREETING
- Dosya (volume)
- /etc/web-config/GREETING
- Neden ayrı?
- Geliştirme, test, üretim aynı image'ı kullanır; yalnızca yapılandırma değişir.
- Ortam değişkeni: değişmez
- Çalışan container'da eski değer kalır; yeni değer için rollout restart gerekir.
- Dosya: bir süre sonra güncellenir
- kubelet günceller (anında değil); subPath dosyaları güncellenmez.

**Ana mesaj:** Aynı image her ortamda çalışır; değişen yalnızca ConfigMap ve Secret'tır.

::: notes
Süre: 7 dk.
Aynı image'ı geliştirme, test ve üretimde kullanmak istersiniz; değişen yalnızca yapılandırmadır: veritabanı adresi, karşılama metni, özellik bayrakları. Yapılandırmayı image'a gömmek her ortam için ayrı image demektir. Kubernetes'te yapılandırma image'dan ayrılır: ConfigMap gizli olmayan veri için, Secret parola, token, sertifika gibi hassas veri için.
Bir Pod bunları iki yolla kullanır. Ortam değişkeni olarak: tek anahtar için valueFrom ile configMapKeyRef ya da secretKeyRef, bütün anahtarlar için envFrom. Dosya olarak: volume bağlarsınız, her anahtar bir dosya olur.
Fark değişince ortaya çıkar. Ortam değişkeni çalışan container'da değişmez; Pod yeniden oluşturulunca, örneğin kubectl rollout restart ile, yeni değer gelir. Dosya ise kubelet tarafından bir süre sonra güncellenir, anında değil; subPath ile bağlanan dosyalar güncellenmez; uygulamanın dosyayı yeniden okuması gerekir. LAB-04-05 adım 6'da ikisini yan yana göreceksiniz.
Soru: Karşılama metnini değiştirdiniz ama sayfa eski kalıyor. Metin env mi dosya mı idi, bu neden önemli?
:::

## 34. Secret şifreli değildir: yalnızca base64
<!-- type: diagram -->

*Değer tek komutla çözülür; Secret'ın farkı değerin korunma biçimindedir.*

- terminal · örnek
- kubectl get secret db-secret \
-   -o jsonpath='{.data.DB_PASSWORD}' | base64 -d
- lab-parolasi-123
- # örnek çıktı: lab parolası, gerçek değil
- base64 bir şifreleme değil, kodlamadır
- Okuma yetkisi olan herkes değeri çözer. stringData kullanmak dosyayı güvenli yapmaz.
- Secret yine de ConfigMap'ten farklıdır
- Ayrı erişim yetkisi
- Okuma hakkı ayrıca verilir veya kısıtlanır.
- describe değeri göstermez
- kubectl describe çıktısında değerler yazılmaz.
- etcd'de şifrelenebilir
- Yönetici yapılandırırsa (encryption at rest).

**Ana mesaj:** Secret değerlerini Git'e koymayın, loglara yazmayın; okuma yetkisini kısıtlayın.

::: notes
Süre: 5 dk.
En yaygın yanlış anlama: Secret şifreli sanılır. Değildir. Değerler varsayılan olarak yalnızca base64 ile kodlanır; base64 bir şifreleme değildir, tek komutla çözülür. Soldaki terminalde örnek bir çıktı var: lab parolası, gerçek bir değer değil.
Peki Secret neden ConfigMap'ten farklı? Üç sebep: ayrı erişim yetkileriyle korunabilir; kubectl describe çıktısında değerler gösterilmez; ve cluster yöneticisi yapılandırırsa etcd'de şifreli saklanabilir.
Kurallar: Secret değerlerini Git'e koymayın, loglara yazmayın, okuma yetkisini kısıtlayın. İpucu: manifest'te değerleri elle base64'e çevirmek yerine stringData alanını kullanabilirsiniz; ama o dosya düz metin parola içerir, repoya koymayın. Harici sır yönetimi, Vault ve External Secrets, ileri modüllerde.
Soru: Bir arkadaşınız "Secret'a koydum, güvende" diyor. Ne cevap verirsiniz?
:::

## 35. LAB-04-05 — ConfigMap ve Secret
<!-- type: lab -->

- LAB-04-05
- ConfigMap ve Secret
- Süre
- 30 dk
- Ortam
- ENV-02 · ENV-00 · ENV-01
- Yetki
- Namespace düzeyi
- Tür
- Rehberli
- Bu labda
- ConfigMap: komutla ve YAML ile
- Secret oluşturun; base64'ün çözülebildiğini görün
- Deployment: env ve volume olarak bağlayın
- Pod içinde doğrulayın
- Değer değişince: rollout restart
- Eksik başvuru: CreateContainerConfigError
- Başarı ölçütü: Env ve dosya değişince farklı davranıyor; Secret'ın yalnızca base64 olduğu gösterildi; eksik başvuru teşhis edildi.

**Ana mesaj:** Env ve dosya değişince farklı davranıyor; Secret'ın yalnızca base64 olduğu gösterildi; eksik başvuru teşhis edildi.

::: notes
Süre: 30 dk lab.
Lab dosyası: labs/LAB-04-05-configmap-secret.md.
Bu lab ubi10/httpd-24 image'ını kullanır: UID 1001, port 8080, içerik dizini /var/www/html; sayfa içeriği ConfigMap'ten bağlanır.
Eğitmen notu: adım 7'de eksik ConfigMap adı CreateContainerConfigError üretir; Events'te "not found" yazar. Bu, LAB-04-09'a hazırlık.
Soru: Pod neden ContainerCreating'de takılı kalmadı da CreateContainerConfigError verdi?
:::

## 36. Üç probe: kubelet container'a ne soruyor?
<!-- type: board -->

*Yöntemler: httpGet (200–399 başarı), tcpSocket, exec (çıkış kodu 0) ve grpc.*

- Readiness
- Hazır olma
- Soru: trafik almaya hazır mısın?
- Başarısızsa: Pod endpoint'lerden çıkar
- Yeniden başlatılmaz; hazır olunca döner
- READY sütunu 0/1 olur
- Liveness
- Canlılık
- Soru: yaşıyor musun, kilitlendin mi?
- Başarısızsa: container yeniden başlar
- RESTARTS sayısı artar
- Dış bağımlılığa bağlamayın
- Startup
- Başlangıç
- Soru: açılışını bitirdin mi?
- Başarılı olana kadar diğer ikisi çalışmaz
- Süre dolarsa yeniden başlatılır
- Yavaş açılan uygulamalar için

**Ana mesaj:** Readiness trafiği, liveness yeniden başlatmayı yönetir; ikisini karıştırmayın.

::: notes
Süre: 5 dk.
Container'ın süreci çalışıyor diye uygulama sağlıklı değildir: kilitlenmiş, veritabanına bağlanamamış ya da henüz ısınmamış olabilir. Probe'lar kubelet'in container'ı düzenli sınamasını sağlar.
Readiness, hazır olma: "trafik almaya hazır mısın?" Başarısızsa Pod Service endpoint'lerinden çıkarılır ama yeniden başlatılmaz; hazır olunca geri eklenir. READY sütunu 0/1 olur.
Liveness, canlılık: "hâlâ yaşıyor musun, kilitlendin mi?" Başarısızsa container yeniden başlatılır ve RESTARTS artar.
Startup, başlangıç: başarılı olana kadar diğer iki probe çalışmaz; yavaş açılan uygulamalar içindir.
Sınama yöntemleri: httpGet, 200 ile 399 arası kod başarıdır; tcpSocket; exec, çıkış kodu sıfır başarıdır; grpc. Ayarlar: initialDelaySeconds, periodSeconds varsayılan 10, timeoutSeconds varsayılan 1, failureThreshold varsayılan 3.
Altın kural: readiness "şu an trafik verebilir miyim?", liveness "kendimi yeniden başlatmadan düzelemeyecek kadar bozuk muyum?"
Soru: Veritabanına bağlanamayan uygulamada hangi probe başarısız olmalı?
:::

## 37. Bir Pod'un probe'larla yaşamı (örnek akış)
<!-- type: timeline -->

*Readiness trafiği açıp kapatır; liveness yalnızca kilitlenen container'ı yeniden başlatır.*

- başlangıç
- Pod başlar
- READY 0/1
- Container çalışır, hazır değil.
- sınama geçti
- Readiness başarılı
- READY 1/1
- Endpoint'lere eklenir.
- sınama düştü
- Readiness başarısız
- Endpoint'ten çıkar; ayakta kalır.
- toparlandı
- Yeniden hazır
- Endpoint'e geri döner.
- kilitlendi
- Liveness başarısız
- RESTARTS artar
- Eşik dolunca yeniden başlar.

**Ana mesaj:** Yanlış liveness probe sağlıklı container'ı öldürür ve Pod CrashLoopBackOff'a düşer.

::: notes
Süre: 5 dk.
Bu bir örnek akış; sırayı LAB-04-06'da kendiniz üreteceksiniz. Pod başlar, container çalışıyor ama READY sıfır bölü bir. Readiness başarılı olunca Pod endpoint'lere eklenir, READY bir bölü bir olur ve trafik almaya başlar.
Sonra uygulama geçici olarak hazır olmaz: readiness başarısız, Pod endpoint'ten çıkar ama yeniden başlatılmaz, container ayakta kalır. Sınama yeniden geçince geri eklenir.
Son adım liveness: uygulama kilitlenir, art arda failureThreshold kadar sınama başarısız olur, kubelet container'ı yeniden başlatır ve RESTARTS artar.
Uyarı: liveness probe'u yanlış yola, yanlış porta ya da çok kısa zaman aşımına ayarlarsanız kubelet sağlıklı container'ı sürekli öldürür; Pod CrashLoopBackOff'a düşer. LAB-04-06 adım 4'te bunu bilerek yapacaksınız. Liveness'ı veritabanı gibi dış bağımlılıklara bağlamayın: veritabanı yavaşlayınca bütün Pod'larınız aynı anda yeniden başlar.
Soru: Readiness probe başarısızken kubectl get pods çıktısında hangi sütun değişir?
:::

## 38. requests zamanlamayı, limits üst sınırı belirler
<!-- type: compare -->

*CPU: 100m = 0,1 çekirdek. Bellek: Mi ve Gi; 128m yazmak neredeyse sıfır bayttır.*

- REQUESTS · garanti tabanı
- Zamanlama içindir
- Zamanlayıcı, isteği karşılayan node'u seçer
- Yer yoksa
- Pod Pending kalır: Insufficient cpu
- Üstüne çıkılabilir
- İstek tabandır; limit varsa limite kadar
- LIMITS · üst sınır
- CPU aşılırsa
- Kısılır (throttling): yavaşlar, ölmez
- Bellek aşılırsa
- OOMKilled, çıkış kodu 137; yeniden başlar
- limit < request
- API sunucusu böyle Pod'u reddeder
- vs

**Ana mesaj:** Her container'a istek ve limit yazın; OpenShift projelerinde kota ve LimitRange vardır.

::: notes
Süre: 5 dk.
Her container için CPU ve bellek iki değerle tarif edilir. requests zamanlama içindir: scheduler, istekleri karşılayacak boş kapasitesi olan node'u seçer. Hiçbir node'da yer yoksa Pod Pending kalır ve describe Events'inde "Insufficient cpu" yazar. İstek bir garanti tabanıdır; container daha fazla kullanabilir.
limits üst sınırdır. CPU limiti aşılırsa container kısılır, yavaşlar ama öldürülmez. Bellek limiti aşılırsa çekirdek container'ı öldürür: OOMKilled, çıkış kodu 137; sonra restartPolicy'ye göre yeniden başlatılır.
Birimler: 1 CPU bir çekirdek, 100m yüz milicore yani 0,1 çekirdek. Bellekte Mi ve Gi 1024 tabanlı, M ve G 1000 tabanlı; karıştırmamak için Mi ve Gi kullanın. Sık yazım hatası: 128m bellek yazmak neredeyse sıfır bayt demektir. limits, requests'ten küçük olamaz; yalnızca limits yazarsanız requests aynı değere eşitlenir.
OpenShift projelerinde ve Developer Sandbox'ta çoğu zaman ResourceQuota ve LimitRange bulunur; istek ve limiti alışkanlık olarak yazın. kubectl top metrics-server ister, kind'da hazır gelmez, bu modülde gerekmez.
Soru: Bellek limitini aşan container'a ne olur? CPU limitini aşana?
:::

## 39. Kaynak tanımına göre üç hizmet kalitesi sınıfı
<!-- type: stack -->

*Kubernetes her Pod'a istek ve limit tanımına bakarak bir sınıf atar.*

- Guaranteed
- Her container'da istek = limit
- Burstable
- En az bir istek veya limit var
- BestEffort
- Hiçbir istek veya limit yok
- Bellek daralınca çıkarılma sırası
- 1 · BestEffort
- Node'da bellek daralınca ilk çıkarılır.
- 2 · Burstable
- Sonra bu sınıftan Pod'lar çıkarılır.
- 3 · Guaranteed
- En son çıkarılır; en güvenli sınıf.

**Ana mesaj:** Sınıfı görmek için: kubectl get pod NAME -o jsonpath='{.status.qosClass}'.

::: notes
Süre: 4 dk.
Hizmet kalitesi sınıfı, QoS: Kubernetes her Pod'a istek ve limit tanımına göre bir sınıf verir. Guaranteed: her container'da istek limite eşit. Burstable: en az bir istek ya da limit var. BestEffort: hiçbiri yok.
Önemi: node'da bellek daraldığında ilk önce BestEffort Pod'lar, en son Guaranteed Pod'lar çıkarılır. Bu yüzden istek ve limit yazmak yalnızca zamanlama değil, hayatta kalma meselesidir.
Sınıfı görmek için kubectl get pod ADI -o jsonpath='{.status.qosClass}'.
Soru: İstek ve limit yazmadığınız bir Pod hangi sınıfa girer ve bellek daralınca ne olur?
:::

## 40. LAB-04-06 — Probe'lar ve Kaynak İstek/Limitleri
<!-- type: lab -->

- LAB-04-06
- Probe'lar ve Kaynak İstek/Limitleri
- Süre
- 35 dk
- Ortam
- ENV-02 · ENV-00 · ENV-01
- Yetki
- Namespace düzeyi
- Tür
- Rehberli
- Bu labda
- Readiness: Pod'u hazır yapın, geri alın
- Liveness: kilitlenen uygulama yeniden başlar
- Yanlış liveness: sağlıklı uygulamayı öldürmek
- Kaynak tanımlarını okuyun
- Karşılanamayan istek: Pending
- Bellek limiti aşımı: OOMKilled
- Başarı ölçütü: Readiness'ta endpoint'ten çıkış, liveness'ta yeniden başlatma gösterildi; Pending ve OOMKilled nedeni açıklanıyor.

**Ana mesaj:** Readiness'ta endpoint'ten çıkış, liveness'ta yeniden başlatma gösterildi; Pending ve OOMKilled nedeni açıklanıyor.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-04-06-probes-requests-limits.md.
agnhost'un liveness alt komutu kasıtlı kilitlenme için kullanılır. Adım 6'daki kubectl describe node yerelde cluster-admin ister; Sandbox'ta atlanır.
Eğitmen notu: adım 4'te yanlış probe'un Pod'u CrashLoopBackOff'a sokmasını sınıfla birlikte izleyin ve kök nedeni Events'ten okutun.
Soru: Aşırı yüksek bir CPU isteği neden Pending'e yol açtı, node gerçekte boş olsa bile?
:::

## 41. Job: bir kez çalışıp biten iş
<!-- type: diagram -->

*Deployment sürekli çalışan uygulamalar içindir; biten iş için Job, zamanlı iş için CronJob.*

- CronJob
- zamanı gelince Job üretir
- Job
- iş tamamlanana kadar çalışır
- Pod 1 · Completed
- Pod 2 · Completed
- Pod 3 · Completed
- completions
- kaç başarılı Pod: Job bitti sayılır
- parallelism
- aynı anda en çok kaç Pod
- backoffLimit
- kaç yeniden deneme (varsayılan 6)
- restartPolicy
- Never veya OnFailure; Always olmaz

**Ana mesaj:** ttlSecondsAfterFinished bitmiş Job'ı otomatik siler (isteğe bağlı, önerilir).

::: notes
Süre: 5 dk.
Deployment sürekli çalışan uygulamalar içindir; container bitse bile yeniden başlatılır. Bir kez çalışıp bitmesi gereken işler için, örneğin veritabanı göçü, rapor üretimi, yedek alma, Job kullanılır. Düzenli tekrar eden işler için CronJob, belirlenen zamanlarda Job oluşturur.
Job'un dört alanı: completions kaç başarılı Pod tamamlanınca Job bitmiş sayılır, varsayılan bir. parallelism aynı anda en çok kaç Pod çalışır. backoffLimit Job başarısız sayılmadan önce kaç yeniden deneme yapılır, varsayılan altı. restartPolicy Job'da Never ya da OnFailure olmalı; Always kabul edilmez. Bitmiş Job'u otomatik silmek için ttlSecondsAfterFinished önerilir.
LAB-04-07'de önce komutla Job, sonra completions ve parallelism, sonra bilerek başarısız bir iş ve backoffLimit'i deneyeceksiniz.
Soru: Job'un Pod'u bitince neden Completed görünür ve silinmez? (Loglarına bakabilmeniz için.)
:::

## 42. CronJob: beş alanlı cron ifadesi
<!-- type: diagram -->

*Linux cron'daki ifade aynen geçerlidir; CronJob her tetiklenişte bir Job üretir.*

- *
- dakika
- 0–59
- saat
- 0–23
- ayın günü
- 1–31
- ay
- 1–12
- haftanın günü
- 0–6 (0 = pazar)
- */5 * * * *
- her beş dakikada
- 0 2 * * *
- her gece 02:00'de
- 0 9 * * 1
- her pazartesi 09:00'da
- timeZone
- Europe/Istanbul gibi
- successfulJobsHistoryLimit
- varsayılan 3
- failedJobsHistoryLimit
- varsayılan 1
- suspend: true
- geçici durdurur

**Ana mesaj:** Zaman dilimini yazın: timeZone belirtmezseniz denetleyicinin saat dilimi kullanılır.

::: notes
Süre: 5 dk.
CronJob, zamanı Linux cron'undaki beş alanlı ifadeyle yazar: dakika, saat, ayın günü, ay, haftanın günü; haftanın gününde sıfır pazardır. Üç örnek: yıldız bölü beş ve dört yıldız her beş dakikada; sıfır iki ve üç yıldız her gece saat iki; sıfır dokuz, iki yıldız ve bir her pazartesi dokuz.
jobTemplate her tetiklenişte oluşturulacak Job'un şablonudur. timeZone yazmazsanız zaman, control plane'deki denetleyicinin saat dilimine göre yorumlanır; bu yüzden Europe/Istanbul gibi açıkça yazın. successfulJobsHistoryLimit varsayılan üç, failedJobsHistoryLimit varsayılan bir; kaç eski Job saklanacağını belirler. Geçici durdurmak için spec.suspend: true.
LAB-04-07 adım 4 ve 5'te her dakika çalışan bir CronJob kuracak, elle tetikleyecek ve askıya alacaksınız.
Soru: Her gün sabah 07:30 için ifade nedir? (30 7 * * *)
:::

## 43. LAB-04-07 — Job ve CronJob
<!-- type: lab -->

- LAB-04-07
- Job ve CronJob
- Süre
- 20 dk
- Ortam
- ENV-02 · ENV-00 · ENV-01
- Yetki
- Namespace düzeyi
- Tür
- Rehberli
- Bu labda
- Job: komutla çalıştırın
- completions ve parallelism etkisini izleyin
- Başarısız iş: backoffLimit ile sınırlayın
- Her dakika çalışan CronJob kurun
- Elle tetikleyin ve askıya alın
- Başarı ölçütü: Job tamamlanma ve paralellik sayıları beklenenle aynı; backoffLimit aşılınca iş Failed; CronJob tetiklenip askıya alındı.

**Ana mesaj:** Job tamamlanma ve paralellik sayıları beklenenle aynı; backoffLimit aşılınca iş Failed; CronJob tetiklenip askıya alındı.

::: notes
Süre: 20 dk lab (CronJob'un ilk çalışmasını beklerken 1 ila 2 dakika bekleme dahil).
Lab dosyası: labs/LAB-04-07-jobs-cronjobs.md.
Job ve CronJob lablarında ubi-minimal image'ı kullanılır: sh, date, sleep mevcut; hostname komutu yok, $HOSTNAME kullanılır.
Eğitmen notu: bekleme sırasında sınıfa cron ifadesi soruları sorun; yarım dakika boşlukları soruyla doldurun.
Soru: backoffLimit aşıldığında Pod'lar neden silinmeden kalır?
:::

## 44. PVC → PV → StorageClass: disk talep edilir
<!-- type: diagram -->

*Uygulama disk istemez, talep eder; StorageClass uygun PV'yi otomatik üretir.*

- Pod
- volumes: claimName
- PVC web-data
- 100Mi · ReadWriteOnce
- PV
- otomatik oluşur
- Depolama
- kind: node içi dizin
- StorageClass
- standard (varsayılan)
- dinamik sağlama
- Bound
- geliştirici: Pod ve PVC
- yönetici veya otomatik: PV, StorageClass
- 1 · PVC oluştu: Pending
- 2 · Pod oluşturuldu
- 3 · PVC Bound, Pod Running

**Ana mesaj:** kind'da PVC Pod gelene kadar Pending kalır; bu bir hata değildir.

::: notes
Süre: 7 dk.
Container'ın dosya sistemi geçicidir: Pod silinince içinde yazılan her şey kaybolur. Kalıcı veri için Kubernetes depolamayı üç nesneye ayırır. PersistentVolume, PV: depodaki bir disk. PersistentVolumeClaim, PVC: uygulama geliştiricisinin "bana şu boyutta, tek node'dan yazılabilir disk lazım" talebi. StorageClass: disk türü ve onu otomatik üretecek sağlayıcı; dinamik sağlama.
Akış: Pod bir PVC'yi volume olarak bağlar. PVC, varsayılan StorageClass üzerinden uygun bir PV'ye bağlanır, yani Bound olur; StorageClass PV'yi gerekirse kendisi oluşturur. Gerçek depolama kind'da node container'ının içindeki bir dizindir.
Alt şerit kind'a özgü: standard StorageClass'ın bağlama kipi WaitForFirstConsumer. Yani PVC, onu kullanan bir Pod oluşturulana kadar Pending görünür. Bu bir hata değildir: describe pvc "waiting for first consumer" der.
Not: reclaimPolicy Delete, PVC silinince veri de silinir; cluster'ı silerseniz bütün veri gider. Bu bir öğrenme ortamı. Erişim modları: ReadWriteOnce tek node'dan okuma-yazma, ReadOnlyMany çok node'dan salt okuma, ReadWriteMany çok node'dan okuma-yazma, ReadWriteOncePod yalnızca tek Pod; hangisinin desteklendiği sağlayıcıya bağlıdır, kind'ın local-path'i yalnızca ReadWriteOnce destekler. Derinlik M15'te.
Soru: PVC Pending görüyorsunuz; panik yapmadan önce hangi soruyu sorarsınız? (Bu PVC'yi kullanan bir Pod var mı?)
:::

## 45. LAB-04-08 — PersistentVolumeClaim ve Ingress'e Giriş
<!-- type: lab -->

- LAB-04-08
- PersistentVolumeClaim ve Ingress'e Giriş
- Süre
- 35 dk (+10 isteğe bağlı)
- Ortam
- kind · Sandbox: Route
- Yetki
- Namespace düzeyi
- Tür
- Rehberli
- Bu labda
- StorageClass'a bakın; PVC oluşturun
- Pod'a bağlayıp veri yazın
- Pod'u silin: veri PVC'de kalır, container dosyası gider
- Veriyi web sunucusuyla yayımlayın
- Ingress yazın: denetleyicisiz ADDRESS boş
- İsteğe bağlı: cloud-provider-kind; Ingress → Route
- Başarı ölçütü: PVC verisi Pod silinince duruyor; Ingress kaynağı ile denetleyici farkı açıklanabiliyor.

**Ana mesaj:** PVC verisi Pod silinince duruyor; Ingress kaynağı ile denetleyici farkı açıklanabiliyor.

::: notes
Süre: 35 dk lab (isteğe bağlı Ingress denetleyicisi adımı artı 10 dk).
Lab dosyası: labs/LAB-04-08-pvc-and-ingress.md.
İsteğe bağlı adım 7 ana makineye ek bir program, cloud-provider-kind, ve yerelde cluster-admin ister; zorunlu değildir. Sandbox ve OpenShift Local'da Ingress'ten otomatik Route üretildiğini gözlersiniz; host adı küme alan adı altında olmalıdır, doğrulanmadı.
Eğitmen notu: PVC Pending'i hata sanan öğrencilere describe pvc çıktısındaki "waiting for first consumer" satırını okutun.
Soru: Pod'u sildiğinizde container içinde yazdığınız dosya ile PVC'ye yazdığınız dosyadan hangisi kaldı?
:::

## 46. Dört adımda teşhis: get → describe → logs → events
<!-- type: flow -->

*Neredeyse her sorun aynı dört adımla çözülür; tahmin etmeden sırayla bakın.*

- kubectl get pods
- 1 · get
- STATUS, READY, RESTARTS sütunları ne diyor?
- kubectl describe pod POD
- 2 · describe
- En alttaki Events: zamanlama, image, probe, bağlama hataları.
- kubectl logs POD --previous
- 3 · logs
- Uygulama ne diyor? Yeniden başladıysa önceki çalışmanın logu.
- kubectl get events
- 4 · events
- Namespace'in son olayları; Pod'u olmayan sorunlar için de.

**Ana mesaj:** Önce neye baktığınızı bilin: durum, olaylar, log, namespace olayları.

::: notes
Süre: 5 dk.
Neredeyse her sorun aynı dört adımla çözülür. Bir: kubectl get pods, STATUS, READY ve RESTARTS sütunları ne diyor? İki: kubectl describe pod, en alttaki Events bölümü; zamanlama, image çekme, probe ve bağlama hatalarının çoğu orada yazar. Üç: kubectl logs, uygulama ne diyor; container yeniden başladıysa --previous ile bir önceki çalışmanın logu. Dört: kubectl get events --sort-by=.lastTimestamp, namespace'teki bütün son olaylar; Pod'u olmayan sorunlar için de.
Günlük alışkanlık: bir cluster'a bağlandığınızda önce kubectl config current-context, sonra varsayılan namespace, sonra get pods, sonra son olaylar. Değişiklikleri dosyada yapın, kubectl diff ile önizleyin, sonra apply edin.
Soru: Bir Pod'un başlamamasının nedenini ilk hangi komutla arar, ikinci olarak neye bakarsınız?
:::

## 47. STATUS sütunundan kök nedene
<!-- type: board -->

*Her durumun ilk bakış noktası farklıdır; hata mesajını tam okuyun.*

- Pending
- describe → Events
- Insufficient cpu/memory: requests'i küçültün
- PVC Pending: get pvc, describe pvc
- Node Ready mi? kubectl get nodes
- ImagePullBackOff
- not found: ad veya tag yanlış
- unauthorized: özel registry
- toomanyrequests: hız sınırı
- Ana makinede podman pull deneyin
- CrashLoopBackOff
- logs --previous
- Exit Code 137: genelde bellek limiti
- Events: Liveness probe failed var mı?
- CreateContainerConfigError
- Service erişilemiyor
- describe svc
- Pod'lar Ready mi?
- Endpoints boşsa: selector ≠ label
- targetPort = container portu mu?
- İstemci Pod'dan curl ile deneyin

**Ana mesaj:** Yanıt çoğu zaman describe'ın Events bölümünde yazar; önce orayı okuyun.

::: notes
Süre: 8 dk.
Dört temel akış. Pending: describe pod, Events'te FailedScheduling var mı? Insufficient cpu ya da memory ise istekleri küçültün ya da kapasite ekleyin. PVC bağlanmamışsa get pvc ve describe pvc. kind'da node Ready mi diye kubectl get nodes.
ImagePullBackOff ve ErrImagePull: describe'daki tam hatayı okuyun. not found yanlış ad ya da tag; unauthorized özel registry ve kimlik bilgisi yok; toomanyrequests hız sınırı, sınıfta tek IP'den çok indirmede olur; zaman aşımı ağ sorunu. Image adını karakter karakter kontrol edin; ana makinede podman pull deneyin. Orada da çekilemiyorsa sorun cluster'da değil.
CrashLoopBackOff: logs --previous ile uygulamanın neden çıktığına bakın. describe'da Last State, Reason ve Exit Code: 137 genellikle bellek limiti ya da SIGKILL, 1 uygulama hatası. Events'te Liveness probe failed var mı? Eksik ConfigMap ya da Secret farklı bir durum verir: CreateContainerConfigError ve Events'te not found.
Service'e erişilemiyor: Pod'lar Ready mi, Endpoints boş mu, selector ile label yan yana mı, targetPort doğru mu, cluster içinden curl ile deneyin.
Hepsinin ortak noktası: tahmin etmeyin, Events'i okuyun. Developer Sandbox'ta Forbidden görürseniz o işlem için yetkiniz yoktur; kubectl auth can-i ile bakın.
Soru: Pod Running ama READY 0/1. Hangi probe, hangi komutla bakarsınız?
:::

## 48. "Üç kopyalı, kendini onaran" uygulama
<!-- type: compare -->

*Podman ile tek container çalıştıran ekipten, üç kopyalı kendini onaran hale getirmeniz isteniyor.*

- ÖNCE · tek container
- Haftada birkaç kez kilitlenir
- Biri fark edip podman restart yapana kadar site kapalı
- Her güncelleme kesinti
- Container durdurulur; birkaç dakika kapalı
- Yapılandırma image'ın içinde
- Karşılama metni ve API anahtarı gömülü
- SONRA · Kubernetes
- Liveness kendini onarır
- Kilitlenen container yeniden başlar; diğer iki kopya trafiği taşır
- Kesintisiz güncelleme
- Readiness hazır olmadan trafik vermez; sorunda rollout undo
- ConfigMap ve Secret
- Yapılandırma image'dan ayrı; Secret Git'e girmez
- vs

**Ana mesaj:** Kök neden: izleyen ve çoğaltan bir denetleyici yoktu; her kilitlenme kesintiye dönüşüyordu.

::: notes
Süre: 7 dk.
Gerçek bir senaryo. Küçük bir ekip, M03'teki gibi Podman ile bir sunucuda tek container olarak çalışan bir web uygulamasına sahip. Uygulama haftada birkaç kez kilitleniyor; biri fark edip podman restart yapana kadar site kapalı. Yeni sürüm çıkarmak için container durduruluyor: birkaç dakika kesinti. Yapılandırma image'ın içine gömülü. Sizden "üç kopyalı, kendini onaran" hale getirmeniz isteniyor.
Bu modülle yedi adımda yaklaşırsınız. Bir: image'ı hazırlayın; root olmadan, tag'li. İki: yapılandırmayı ayırın; karşılama metni ConfigMap, API anahtarı Secret, Secret Git'e girmez. Üç: Deployment, replicas üç, requests ve limits, readiness probe ve dikkatle ayarlanmış liveness. Dört: Service, selector app: web, port 80, targetPort 8080. Beş: dışa açın; Kubernetes'te Ingress, OpenShift'te Route. Altı: yeni tag ile apply, yuvarlanan güncelleme; sorun varsa rollout undo. Yedi: kanıtlayın; bir terminalde get pods -w, diğerinde bir Pod'u silin, curl döngüsünün kesilmediğini gösterin.
Kök neden tek cümle: izleyen ve çoğaltan bir denetleyici olmadan tek container çalıştığı için her kilitlenme ve her güncelleme doğrudan kesintiye dönüşüyordu.
OpenShift karşılığını M07 ve M08'de yapacağız.
Soru: Bu yedi adımın hangisini atlarsanız hangi sorun geri gelir?
:::

## 49. Beş hata, üç katman: manifest'ten belirtiye
<!-- type: diagram -->

*Üç manifest (ConfigMap, Deployment, Service) kasıtlı hata içerir; çözüm sunulmaz.*

- A
- API sunucusu nesneyi reddeder
- Nerede görürsünüz: kubectl apply çıktısı
- kasıtlı hata
- ?
- B
- Pod'lar oluşur ama çalışmaz veya hazır olmaz
- get pods, describe pod, olaylar
- C
- Pod'lar hazır ama Service yanıt vermez
- get endpointslices, istemci Pod'dan curl

**Ana mesaj:** Bir katmandaki hata sonrakini gizler: birini düzeltince yenisi görünürse bu normaldir.

::: notes
Süre: 4 dk.
LAB-04-09'da size içinde beş kasıtlı hata olan üç manifest verilecek: bir ConfigMap, bir Deployment, bir Service. Ekip arkadaşınız "çalışmıyor" notuyla izne çıkmış; servisi ayağa kaldırıp teşhis kaydı bırakacaksınız.
Hatalar üç katmanda ortaya çıkar. A: API sunucusu nesneyi reddeder; kubectl apply çıktısında görürsünüz; bir hata. B: Pod'lar oluşur ama çalışmaz ya da hazır olmaz; get pods, describe pod ve olaylar; iki hata. C: Pod'lar hazırdır ama Service'ten yanıt gelmez; endpointslices ve istemci Pod'dan curl; iki hata.
Kurallar: hataları dosyaları düzelterek giderin ve apply edin; kubectl edit, patch, set, label ile canlı nesneyi değiştirmek bu challenge'da sayılmaz. ConfigMap adını ve image deposunu değiştirmeyin. Bir katmandaki hata sonrakini gizleyebilir; birini düzeltince yenisi görünürse bu normal.
Çözümü bu slaytta vermiyoruz; hatalar bilerek gösterilmiyor. Cevaplar instructor/challenge-solutions.md içinde.
Soru: Dosya düzeltmek yerine kubectl edit kullanmak neden bildirimsel çalışmaya aykırıdır?
:::

## 50. LAB-04-09 — Challenge: Bozuk Manifest'leri Onarın
<!-- type: lab -->

- LAB-04-09
- Challenge: Bozuk Manifest'leri Onarın
- Süre
- 40 dk (+5 dk temizlik)
- Ortam
- ENV-02 · ENV-00 · ENV-01
- Yetki
- Namespace düzeyi
- Tür
- Challenge: rehbersiz
- Bu labda
- Bozuk dosyaları apply -f ile uygulayın
- Çıktının her satırını okuyun: hangi katman?
- get, describe, logs ve olaylarla kanıt toplayın
- Dosyaları düzeltin ve yeniden apply edin
- Teşhis kaydı: belirti, kanıt, kök neden, düzeltme
- Başarı ölçütü: Servis 2 Pod ile yanıt veriyor; teşhis kaydında beş hatanın kök nedeni yazılı; hiç canlı nesne elle değiştirilmedi.

**Ana mesaj:** Servis 2 Pod ile yanıt veriyor; teşhis kaydında beş hatanın kök nedeni yazılı; hiç canlı nesne elle değiştirilmedi.

::: notes
Süre: 40 dk lab, artı 5 dk modül sonu temizliği.
Lab dosyası: labs/LAB-04-09-fix-broken-manifests-challenge.md. Bozuk dosyalar labs/files/lab-04-09/ altında hazır.
Ön koşul: LAB-04-01'den 08'e tamamlanmış; en az 03, 04, 05 ve 06. Kullanabileceğiniz komutların hepsini modül boyunca gördünüz; --dry-run=server yeni: dosyaları API sunucusuna doğrulatır ama kaydetmez.
Eğitmen notu: ipuçlarını kademeli verin; önce "apply çıktısının her satırını okudunuz mu?", sonra "describe'ın Events bölümünde ne yazıyor?", sonra "Service'in endpoint'i var mı?". Cevap anahtarı instructor/challenge-solutions.md dosyasında.
Developer Sandbox'ta proje kotası nedeniyle ek bir FailedCreate olayı görülebilir; bu kasıtlı hatalardan biri değildir.
Soru: Teşhis kaydında "kök neden" ile "belirti" arasındaki fark nedir?
:::

## 51. Mini proje — Uygulamanızı Kubernetes'e taşıyın
<!-- type: lab -->

- Mini proje
- Uygulamanızı Kubernetes'e taşıyın
- Teslim
- ~/m04/mini-proje/ dizini
- Yer
- CAP-00 bitirme projesinin yarısı
- Ölçüt
- Çalışırlık, bildirimsel bütünlük, label, probe
- Bu labda
- 01-configmap.yaml: karşılama metni
- 02-deployment.yaml: 2 kopya, sabit tag, requests/limits, iki probe
- 03-service.yaml: ClusterIP, port 80
- Her nesnede tutarlı label (app: mini-proje)
- README: kurulum, doğrulama ve silme komutu
- Başarı ölçütü: Tek kubectl apply -f ile Pod'lar Ready; test Pod'undan curl yanıt veriyor; elle yapılmış değişiklik yok.

**Ana mesaj:** Tek kubectl apply -f ile Pod'lar Ready; test Pod'undan curl yanıt veriyor; elle yapılmış değişiklik yok.

::: notes
Süre: 30 dk, ders sonrası da yapılabilir.
M03 mini projesinde hazırladığınız image'ı, hello-web ya da kendi image'ınızı, yerel cluster'a taşıyıp tek apply ile kurulabilen bir dizin hazırlıyorsunuz. Image'ı latest değil, sabit tag'le kullanın.
M03 image'ınız yoksa registry.access.redhat.com/ubi10/httpd-24:10.3 kullanın ve karşılama metnini ConfigMap'ten /var/www/html/index.html olarak bağlayın; LAB-04-05'teki yöntem.
Yalnızca yerelde duran image'ı kind'a yüklemek için podman save ve kind load image-archive kullanılır; manifest'te image adını aynen yazın ve imagePullPolicy: IfNotPresent ekleyin. Bu akışın Podman sağlayıcısıyla çalışması henüz denenmedi; doğrulanmadı.
Değerlendirme: çalışırlık, bildirimsel bütünlük (dizin silinip yeniden uygulanınca aynı sonuç), label tutarlılığı, probe doğruluğu (liveness bir dış bağımlılığa bağlı değil). Temizlik: kubectl delete -f ~/m04/mini-proje/; dizini CAP-00 için saklayın.
Soru: Dizini silip yeniden apply ettiğinizde sonuç aynı mı? Neden önemli?
:::

## 52. Tartışma soruları: sınıfla birlikte
<!-- type: cards -->

*Her soru bir hedefe bağlıdır; cevapları defterinize yazın, quiz.md ile karşılaştırın.*

- Pod silinince
- Pod silinince ne olur, neden?
- Boş Endpoints
- Endpoints boşsa ilk iki bakış noktası?
- Probe seçimi
- Liveness veritabanına bağlanır mı? Neden?
- scale sonrası apply
- scale sonrası apply ne yapar?
- Secret güvenliği
- Secret neden şifreli değildir?
- PVC Pending
- PVC Pending hata mı? Nasıl anlarsınız?

**Ana mesaj:** Cevabı bilmiyorsanız ilgili slayt ve lab adımına dönün: hepsi bu deck'te var.

::: notes
Süre: 8 dk.
Altı tartışma sorusu. Önce herkes kendi cevabını yazsın, sonra ikili konuşsun, sonra sınıfla.
Pod silinince: denetleyici istenen ile gerçek farkını görür, yeni Pod açar; uzlaştırma döngüsü. Boş Endpoints: selector ve label uyuşmazlığı, ya da hazır Pod yok. Liveness ve veritabanı: veritabanı yavaşlayınca bütün Pod'lar aynı anda yeniden başlar. scale sonrası apply: dosyadaki değer geri gelir. Secret: base64 kodlamadır; ayrı yetki, describe'da gizlenme ve etcd'de şifreleme olanağı sağlar. PVC Pending: kind'da WaitForFirstConsumer, describe pvc'de "waiting for first consumer".
Quiz: quiz.md 15 soru: bileşen eşleştirme, manifest'te hata bulma, Deployment senaryosu, Service türü seçimi, Secret doğru-yanlış, readiness-liveness, requests-limits, Job-CronJob, PV-PVC-StorageClass ve describe çıktısından kök neden. Hazırlanıyor; sınıf öncesinde eğitmen anahtarını kontrol edin.
Soru: Hangi soru en çok tartışma çıkardı? Bir sonraki dersin başında o konuya geri dönün.
:::

## 53. Özet: M04'te neler öğrendik?
<!-- type: closing -->

- Mimari: control plane karar verir, node işi yapar; her şey API sunucusundan geçer
- Bildirimsel model: spec ve status, uzlaştırma döngüsü; kalıcı olan YAML'dadır
- Pod → ReplicaSet → Deployment; label ve selector ile Service ve EndpointSlice
- ConfigMap, Secret, probe, requests/limits; Job, CronJob ve PVC
- Teşhis: get → describe → logs → events; Route ve oc OpenShift'te karşılığınız
- Sıradaki: quiz.md, cheatsheet.md, M05 ve OpenShift'e geçiş.

::: notes
Süre: 4 dk.
Bugün OpenShift'in çekirdeğini öğrendik. Cluster iki parçadan oluşur ve her şey API sunucusundan geçer. Bildirimsel modelde siz istenen durumu yazarsınız, denetleyiciler gerçeği ona yaklaştırır; kendini onarma bunun sonucu. Pod geçicidir, Deployment ReplicaSet üzerinden Pod'ları yönetir, Service label ile Pod'ları bulur. Yapılandırma image'dan ayrılır, probe ve limitler sağlığı ve kaynağı belirler, Job ve PVC ile iş ve veri yönetilir. Sorun çıktığında get, describe, logs, events.
Önümüzdeki modüllerde: kubectl yerine oc, namespace yerine Project, Ingress yerine Route ve OpenShift'in kendi güvenlik varsayılanları. Bu modüldeki her nesne orada aynen geçerli.
Durum: bu materyal DOCUMENTED aşamasında; labların hiçbiri henüz sahibi tarafından çalıştırılıp doğrulanmadı. Field-notes'taki "doğrulanmalı" maddeleri gerçek çalıştırmada kontrol edilecek.
Soru: Bu modülden bir şeyi yarın işinizde kullanacaksanız ne olurdu?
:::

## 54. Kaynaklar
<!-- type: table -->

- Konu
- Kaynak
- Ne için
- Kubernetes belgeleri
- kubernetes.io/docs
- Bileşenler, Pod, Deployment, Service, Ingress, probe, PV
- kind
- kind.sigs.k8s.io
- Hızlı başlangıç, rootless, yapılandırma, depolama
- Sürüm kayması
- kubernetes.io/releases/version-skew-policy
- kubectl ± 1 minor kuralı
- RHEL 10 ağ planlaması
- docs.redhat.com (RHEL 10)
- iptables modülleri: kernel-modules-extra
- cloud-provider-kind
- github.com/kubernetes-sigs/cloud-provider-kind
- Yerel LoadBalancer ve Ingress (isteğe bağlı)
- Ders notu
- M04 README, bölüm 15
- Tam bağlantı listesi; doğrulama 7 Aralık 2026

**Ana mesaj:** Birincil kaynak resmî belgelerdir; doğrulanmamış noktalar ders notunda işaretlidir.

::: notes
Süre: 3 dk.
Kaynakların tam listesi ders notunun 15. bölümünde, URL'leriyle birlikte. Doğrulama tarihi 7 Aralık 2026; Kubernetes belgelerinin içerik doğrulamaları kubernetes/website deposunun ana dalındaki kaynaklardan yapıldı.
Birincil kaynak resmî belgelerdir: kubernetes.io, kind.sigs.k8s.io, docs.redhat.com. Blog ve forumlar yalnızca ek kaynak.
Bir hatırlatma: sürüm, fiyat ve donanım bilgileri değişir; versions.yaml güncel kaynaktır. Ders notundaki "doğrulanmalı" maddeleri gerçek çalıştırmada kontrol edilecek.
Soru: Takıldığınızda ilk hangi kaynağa bakacaksınız?
:::
