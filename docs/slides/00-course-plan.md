# Eğitim Planı — Sunum Metni ve Konuşmacı Notları

Eğitim planı sunumunun (`00-course-plan.pptx`) slayt metinleri ve konuşmacı notları.

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. OpenShift: Sıfırdan Uzmanlığa
<!-- type: cover -->

- OPENSHİFT EĞİTİMİ · EĞİTİM PLANI
- Linux ve container temelinden OpenShift yönetimine, sanallaştırmaya ve platform mühendisliğine uzanan, lab ağırlıklı Türkçe eğitimin planı.
- Sürümler
- OpenShift 4.22 (EUS) ve 5.0, birlikte
- Kapsam
- 38 modül · 5 seviye · 30 VM labı
- Ortam
- Developer Sandbox · GCP · 3 sunuculu lab
- Uygulama ve VM
- Pod · VirtualMachine · Route
- OpenShift
- Operator · konsol · oc · GitOps
- Kubernetes
- API · scheduler · etcd · CRI-O
- RHEL / RHCOS
- Linux · KVM · SELinux
- Altyapı
- GCP VM · bare metal · bulut

::: notes
Süre: 2 dk.
Bu sunum eğitimin tamamının haritası. Modül içeriklerine girmeden önce şu soruların cevabını veriyoruz: neyi, hangi sırayla, hangi ortamda, hangi sürümle öğreneceğiz ve sonunda elimizde ne olacak?
Sağdaki katmanlar eğitimin omurgası: en altta altyapı, üstünde Linux, onun üstünde Kubernetes, sonra OpenShift ve en üstte uygulamalar ile sanal makineler. Eğitim bu katmanları aşağıdan yukarı çıkıyor.
Soru: Bu katmanlardan hangisinde kendinizi en rahat, hangisinde en yabancı hissediyorsunuz?
:::

## 2. Eğitim bir bakışta
<!-- type: stats -->

*Lab ağırlıklı bir eğitim: sürenin yaklaşık üçte ikisi uygulamada geçiyor.*

- modül
- M00–M37; her modülde ders notu, lab, slayt, quiz ve hızlı not sayfası
- seviye
- Ön hazırlıktan uzmanlığa; her seviye bir capstone ile biter
- ~300
- saat
- Plan tahmini: ~110 saat anlatım, ~190 saat lab
- VM labı
- KVM ile başlar, KubeVirt ile sürer, OpenShift Virtualization ile biter
- 8 uçtan uca proje hattı: mini projeler aynı ürünü büyütür
- Her seviye sonunda capstone: CAP-00 … CAP-04
- Türkçe anlatım; kod, YAML ve komutlar İngilizce

**Ana mesaj:** Az slayt, çok lab: her kavram aynı gün elle uygulanıyor.

::: notes
Süre: 2 dk.
Rakamlar plan tahmini; sahibin labları gerçekten çalıştırmasıyla ölçülen sürelerle güncellenecek.
Vurgulanacak nokta oran: anlatım yaklaşık 110 saat, lab yaklaşık 190 saat. Yani her bir saatlik anlatımın arkasından neredeyse iki saat uygulama geliyor.
Modül mini projeleri birbirinden kopuk değil. Aynı uygulama ya da aynı platform modülden modüle büyüyor; buna proje hattı diyoruz.
Soru: Daha önce aldığınız eğitimlerde anlatım ile uygulama oranı nasıldı?
:::

## 3. Bu eğitimde neler öğreneceğiz?
<!-- type: cards -->

- Linux ve ağ temelleri
- RHEL 10 üzerinde shell, servis, izin; TCP/IP, DNS, TLS. RHCSA ile örtüşür.
- Container ve Kubernetes
- Podman ile image ve container; Pod, Deployment, Service, PVC.
- OpenShift ile uygulama
- Konsol, oc, Route, build, yapılandırma, kalıcı veri, ilk teşhis.
- Yönetim ve kurulum
- Mimari, RBAC, Operator, ağ, depolama; sıfırdan kurulum ve upgrade.
- Sanallaştırma
- KVM ve libvirt ile başlar; KubeVirt ve OpenShift Virtualization ile sürer.
- Platform ve SRE
- Terraform, Ansible, Tekton, GitOps; güvenlik, gözlem, yedek ve DR.

**Ana mesaj:** Altıncı kutuya gelindiğinde aynı platformu kuran, işleten ve kurtaran kişi siz olursunuz.

::: notes
Süre: 3 dk.
Altı alan var ve soldan sağa, yukarıdan aşağı bir sıra izliyor. İlk iki kutu temel: Linux, ağ, container ve Kubernetes. Bunlar olmadan OpenShift ezber olur.
Üçüncü kutu geliştirici bakışı: bir uygulamayı OpenShift'e koymak. Dördüncü kutu yönetici bakışı: platformun kendisini kurmak ve işletmek.
Beşinci kutu eğitimin ayırt edici tarafı: sanallaştırma. Önce KVM'i elle öğreniyoruz, sonra aynı şeyi Kubernetes üzerinde KubeVirt ile, en son OpenShift Virtualization ile yapıyoruz.
Linux kısmı RHEL 10 üzerinde yapıldığı için RHCSA hazırlığıyla da örtüşüyor.
Soru: Sizin işinizde bu altı alandan hangisi en çok karşınıza çıkıyor?
:::

## 4. Beş seviye: sıfırdan uzmanlığa
<!-- type: ladder -->

*Her basamak bir öncekinin üzerine kurulur; "bunu zaten biliyorsunuz" varsayımı yok.*

- Seviye 0
- Ön hazırlık
- M00–M04 · Linux, ağ, Podman, Kubernetes temelleri · CAP-00
- Seviye 1
- Başlangıç
- M05–M08 · OpenShift geliştirici görünümü, uygulama dağıtımı · CAP-01
- Seviye 2
- Orta / Yönetici
- M09–M19 · mimari, yönetim, ağ, depolama, kurulum, yaşam döngüsü · CAP-02
- Seviye 3
- İleri
- M20–M31 · KVM, KubeVirt, OpenShift Virtualization, otomasyon, GitOps · CAP-03
- Seviye 4
- Uzman
- M32–M37 · kapasite, güvenlik, SRE, DR, sorun giderme · CAP-04

**Ana mesaj:** Her seviye bir capstone ile kapanır; capstone geçilmeden üst basamağa çıkılmaz.

::: notes
Süre: 3 dk.
Basamaklar hem içerik hem ortam olarak yükseliyor. Seviye 0 ve 1 ücretsiz ortamlarda yapılabiliyor: kendi bilgisayarınız ve Developer Sandbox. Seviye 2'den itibaren kendi kurduğunuz bir küme gerekiyor.
Seviye 3, eğitimin çıkış noktası olan sanallaştırma seviyesi. Seviye 4 ise üretimde bir platformu ayakta tutmanın konuları: güvenlik, gözlem, yedek ve DR.
Her seviyenin sonunda bir capstone var. Capstone o seviyenin bütün becerilerini tek bir senaryoda birleştiriyor.
Soru: Sizce kendinizi hangi seviyeden başlatmalısınız? Neden?
:::

## 5. Müfredat
<!-- type: section -->

- BÖLÜM 01
- Modüller nasıl sıralanıyor ve her modül hangi ritimle ilerliyor?
- Seviye 0–2 modül haritası
- Seviye 3–4 ve VM lab merdiveni
- Bir modülün ritmi
- Her modülün teslim paketi

::: notes
Süre: 1 dk.
Birinci bölümde müfredatın kendisine bakıyoruz: 38 modül hangi sırayla geliyor, bir modülün içinde zaman nasıl kullanılıyor ve bir modül bittiğinde elimizde hangi dosyalar oluyor.
:::

## 6. Modül haritası: temelden yöneticiliğe
<!-- type: board -->

- Seviye 0
- ön hazırlık · M00–M04
- M00 Kursa giriş ve ortam
- M01 Linux temelleri
- M02 Ağ temelleri
- M03 Container: Podman
- M04 Kubernetes temelleri
- CAP-00 container + Kubernetes
- Seviye 1
- başlangıç · M05–M08
- M05 Red Hat ekosistemi
- M06 İlk adımlar: konsol ve oc
- M07 Uygulama dağıtımı
- M08 Yapılandırma, veri, teşhis
- CAP-01 üç katmanlı uygulama
- Seviye 2 · yönetim
- M09–M13
- M09 OpenShift mimarisi
- M10 OpenShift yönetimi
- M11 İleri Linux
- M12 Altyapı ağı
- M13 Depolama temelleri
- Seviye 2 · kurulum
- M14–M19
- M14 İleri OpenShift ağı
- M15 Kalıcı depolama
- M16 Kurulum yöntemleri
- M17 Bulut ve sağlama
- M18 Sıfırdan kurulum
- M19 Yaşam döngüsü
- CAP-02 sıfırdan küme

**Ana mesaj:** İlk dokuz modül ücretsiz ortamlarda biter; Seviye 2 kendi kümenizi ister.

::: notes
Süre: 3 dk.
Seviye 0'da OpenShift'e hiç dokunmuyoruz. Bu bilinçli bir karar: Linux, ağ ve container bilmeden OpenShift'te yaşanan sorunların çoğu anlaşılamıyor.
Seviye 1 geliştirici gözüyle OpenShift. Seviye 2 iki bloktan oluşuyor: önce yönetici gözüyle platform, sonra platformun altındaki ağ, depolama ve kurulum.
Renkli kutular capstone'lar. CAP-01, PRJ-01 proje hattının ilk iki adımı; aynı uygulama sonraki seviyelerde büyümeye devam ediyor.
Soru: M11 İleri Linux neden Seviye 2'de, M01'in hemen arkasında değil?
:::

## 7. Modül haritası: sanallaştırmadan uzmanlığa
<!-- type: board -->

- Seviye 3 · sanallaştırma
- M20–M26
- M20 KVM, QEMU, libvirt
- M21 KubeVirt mimarisi
- M22 OpenShift Virtualization
- M23 VM yaşam döngüsü
- M24 İleri VM ağı
- M25 VM HA ve performans
- M26 MTV ile göç
- Seviye 3 · platform
- M27–M31
- M27 Terraform ve Ansible
- M28 CI/CD: Tekton
- M29 GitOps: Argo CD
- M30 Geliştirici platformu
- M31 Kimlik ve SSO
- CAP-03 platform + VM iş yükü
- Seviye 4 · uzman
- M32–M37
- M32 Autoscaling, kapasite
- M33 Platform güvenliği
- M34 Observability ve SRE
- M35 Yedek ve DR
- M36 İleri sorun giderme
- M37 Final capstone
- CAP-04 uçtan uca platform
- VM lab merdiveni
- VM-01 … VM-30
- V0 Sandbox'ta ilk VM
- V1 Hypervisor'ı elle (KVM)
- V2 Çok host, live migration
- V3 Kubernetes üzerinde VM
- V4 OpenShift Virtualization
- V5 Desteklenen mimari (teori)

**Ana mesaj:** Sanallaştırma üç kez öğrenilir: libvirt ile elle, KubeVirt'te YAML ile, OpenShift'te ürün olarak.

::: notes
Süre: 3 dk.
Seviye 3'ün ilk bloğu sanallaştırma. Sağdaki turuncu sütun VM lablarının merdiveni: önce Sandbox'ta hazır bir VM ile tanışma, sonra KVM'i elle kurma, sonra üç sunucu arasında canlı taşıma (live migration), sonra aynı işi Kubernetes üzerinde KubeVirt ile yapma, en son OpenShift Virtualization.
Bu sıranın faydası şu: virt-launcher Pod'unun içinde ne olduğunu gördüğünüzde, orada M20'de elle kurduğunuz libvirt ve QEMU'yu tanıyorsunuz.
Seviye 3'ün ikinci bloğu otomasyon ve platform. Önce elle yaptığımız işleri Terraform, Ansible, Tekton ve Argo CD ile koda çeviriyoruz.
Soru: Bir VM'i Kubernetes üzerinde çalıştırmanın, aynı VM'i doğrudan KVM'de çalıştırmaya göre ne kazandırdığını düşünüyorsunuz?
:::

## 8. Her modül aynı ritimle ilerler
<!-- type: chevrons -->

*Etkinliğe bağlanmayan slayt bölümü yazılmaz; her bölümün ardından bir lab gelir.*

- Kavram
- Kısa slayt bölümü: en çok 25 dakika
- Demo
- Aynı ortamda adım adım canlı gösterim
- Rehberli lab
- Komutlar, doğrulama, temizlik, sık hatalar
- Challenge
- Adım verilmeyen görev; çözüm eğitmen notunda
- Quiz
- Öğrenme hedeflerine bağlı sorular
- Mini proje
- Proje hattının bir sonraki adımı

**Ana mesaj:** Anlat, göster, yaptır, zorla, ölç, birleştir.

::: notes
Süre: 2 dk.
Her modül bu altı adımı tekrarlıyor. Slayt bölümleri kısa tutuluyor ve her bölümün son slaytı bir lab geçiş slaytı: lab kimliği, süresi, ortamı, gereken yetki ve beklenen çıktı.
Rehberli labda komutlar ve doğrulama adımları açıkça verilir. Challenge'da yalnızca hedef verilir; yolu siz bulursunuz.
Mini proje modülü bir sonraki modüle bağlar. Örneğin M07'de dağıttığınız uygulama M08'de yapılandırılır, M14'te TLS ile korunur, M28'de pipeline'a bağlanır.
Soru: Sizce challenge labı neden rehberli labdan sonra geliyor, önce değil?
:::

## 9. Bir modül bittiğinde elinizde ne olur?
<!-- type: cards -->

- Ders notu
- README.md: eğitmen olmadan tek başına okunabilen tam Türkçe metin.
- Lablar
- Her labda doğrulama, temizlik, sık hatalar, challenge ve eğitmen notu.
- Slaytlar
- İnfografik destesi; her slaytta konuşmacı notu, süre ve sınıfa soru.
- Quiz ve cevaplar
- Hedeflere bağlı sorular; cevap anahtarı ayrı dosyada.
- Eğitmen notları
- Zaman planı, demo senaryosu, sık hatalar, ders öncesi ve sonrası.
- Öğrenirken notlarım
- Labı çalıştırırken alınan gerçek notlar ve çıktılar; materyale geri döner.

**Ana mesaj:** Notlar birinci sınıf teslimattır: notu olmayan modül bitmiş sayılmaz.

::: notes
Süre: 2 dk.
Her modül aynı klasör düzeninde teslim ediliyor. Bu altı parça olmadan modül tamamlanmış sayılmıyor.
Son kutu özel: "Öğrenirken notlarım" dosyasını labı gerçekten çalıştıran kişi dolduruyor. Takıldığınız yerler, gerçek çıktılar, beklenenden farklı çıkan sonuçlar burada toplanıyor ve materyal bu notlarla düzeltiliyor.
Hızlı not sayfası (cheat sheet) da her modülde var; yazdırılabilir tek sayfa.
Soru: Bir labı ikinci kez yaptığınızda en çok neye ihtiyaç duyarsınız: komut listesine mi, açıklamaya mı?
:::

## 10. Ortamlar
<!-- type: section -->

- BÖLÜM 02
- Ücretsiz Sandbox ile başlayıp GCP üzerinde kendi kümemize kadar giden ortam merdiveni.
- Ortam merdiveni
- Tek GCP VM: OpenShift Local
- Üç GCP sunucusu: KVM ve KubeVirt
- Desteklenen ve deneysel
- Seviyeye göre ortam

::: notes
Süre: 1 dk.
İkinci bölüm ortamlar. Bu eğitimde her lab için "nerede çalışıyor, ne kadar tutuyor, Red Hat bunu destekliyor mu" sorularının cevabı yazılı.
:::

## 11. Ortam merdiveni: ücretsizden gerçek kümeye
<!-- type: ladder -->

*Her ortam yalnızca ihtiyaç duyulan modüllerde açılır; maliyet sınıfı etikette yazılı.*

- ENV-00 · ücretsiz
- Developer Sandbox
- Tarayıcıdan OpenShift; tek namespace, 30 gün. M05–M08, ilk VM.
- ENV-01 · S
- GCP VM: OpenShift Local
- n2-standard-8 içinde tek node OpenShift 5.0 / 4.22. M06–M10, M14–M15, M28–M34.
- ENV-03/02 · S–M
- 3 GCP sunucusu
- Önce KVM ve libvirt, sonra Kubernetes + KubeVirt. M11–M13, M20–M25.
- ENV-04 · M
- SNO, libvirt içinde
- Tek büyük VM içinde tek node OpenShift kurulumu. M18–M19.
- ENV-07 · L
- Compact küme
- 3 node OpenShift (yedek: OKD), kısa ömürlü. M22–M26, M35–M37.

**Ana mesaj:** Ucuz ortamda öğren, pahalı ortamı yalnızca ihtiyaç anında aç ve iş bitince kapat.

::: notes
Süre: 3 dk.
Merdivenin ilk basamağı ücretsiz: Red Hat'in işlettiği Developer Sandbox. Kayıt olup tarayıcıdan kullanıyorsunuz; yetkiler sınırlı, cluster-admin yok.
İkinci basamak eğitimin ana çalışma ortamı: GCP'de bir Linux VM ve onun içinde OpenShift Local. Kendi dizüstünüz yetmiyorsa bu yol kullanılıyor.
Üçüncü basamak üç GCP sunucusu. Aynı üç sunucu önce KVM ve libvirt için, sonra Kubernetes ve KubeVirt için kullanılıyor; böylece kurduğunuz NFS ve overlay ağı boşa gitmiyor.
Son iki basamak kurulum ve çok node'lu senaryolar için. Bunlar kısa ömürlü: oturum başında açılıp oturum sonunda siliniyor.
Etiketteki S, M, L harfleri maliyet sınıfı. Kesin rakamlar her ortam rehberinde, fiyat sayfasından alınmış tarihli değerlerle yazılı.
Soru: Sizce kurulum labları neden en pahalı basamakta?
:::

## 12. Tek GCP VM üzerinde OpenShift Local
<!-- type: diagram -->

*Dizüstü yalnızca terminal ve tarayıcıdır; OpenShift GCP'deki VM'in içinde çalışır.*

- Dizüstü
- gcloud · terminal · tarayıcı
- IAP SSH tüneli
- GCP projesi · europe-west1
- crc-host
- n2-standard-8 · RHEL 10 · nested virtualization
- KVM + libvirt (virtqemud)
- OpenShift Local VM
- tek node OpenShift: konsol + API
- Web konsolu
- oc · API :6443
- crc 2.65.0 → 5.0.0
- crc 2.64.0 → 4.22.14
- Korumalar
- Bütçe alarmı
- krediler hariç
- Otomatik durdurma
- her gün 23:00
- En çok 8 saat
- sonra VM durur
- Yalnızca IAP
- açık port yok

**Ana mesaj:** Zayıf bir dizüstüyle de tam OpenShift; para yalnızca VM açıkken ödenir.

::: notes
Süre: 3 dk.
Bu ortamı bu eğitim için gerçekten kurduk; rehberi ENV-01 klasöründe, her komutu ve ekran görüntüsüyle birlikte.
Soldan okuyalım. Dizüstünde yalnızca gcloud, terminal ve tarayıcı var. Bağlantı Google'ın IAP tüneliyle yapılıyor; VM'in dışarıya açık bir SSH portu yok.
GCP'de n2-standard-8 tipinde bir VM var: 8 vCPU, 32 GiB bellek, işletim sistemi RHEL 10. Intel tabanlı olduğu için nested virtualization açılabiliyor; E2 veya Arm makinelerde bu mümkün değil.
VM'in içinde KVM ve libvirt, onun içinde OpenShift Local'ın kendi VM'i, onun içinde de tek node'lu OpenShift çalışıyor. İki sürüm yan yana kurulu: 2.65.0 OpenShift 5.0'ı, 2.64.0 OpenShift 4.22'yi getiriyor.
Sağdaki korumalar unutulan VM'in fatura çıkarmasını engelliyor. Bu düzen Red Hat tarafından desteklenmiyor; deneysel etiketi bu yüzden var.
Soru: Bu yapıda kaç katman sanallaştırma var? Sayalım.
:::

## 13. Üç GCP sunucusu: önce KVM, sonra KubeVirt
<!-- type: diagram -->

*Aynı üç sunucu iki rolde: Seviye 2'de kurulan ağ ve depo Seviye 3'te yeniden kullanılır.*

- kvm-1
- n2-standard-4 · RHEL 10
- guest VM
- kvm-2
- taşınan VM
- kvm-3
- live migration
- VXLAN overlay ağı + Linux bridge: GCP VPC fiziksel köprüye izin vermediği için ağ elle kurulur (M12)
- NFS paylaşımlı depo: VM diskleri her sunucudan görünür; canlı taşımanın ön koşulu (M13)
- Aşama A
- KVM ve libvirt
- virt-install, virsh, snapshot, live migration · M11–M13, M20
- Aşama B
- Kubernetes + KubeVirt + CDI
- VirtualMachine, DataVolume, virtctl, RWX disk · M21, M23–M25

**Ana mesaj:** Live migration burada gerçekten yapılır: önce virsh ile, sonra KubeVirt ile.

::: notes
Süre: 3 dk.
Üç sunucu, Seviye 2 ve Seviye 3'ün ortak altyapısı. Her biri n2-standard-4: 4 vCPU, 16 GiB.
Önce aşama A: sunucular düz KVM host'u. M12'de üç sunucu arasında VXLAN ile bir overlay ağı kuruyoruz, çünkü GCP'nin VPC ağı bir VM'i fiziksel olarak köprülemeye izin vermiyor. M13'te bir NFS deposu kuruyoruz. M20'de bu ikisinin üzerinde bir guest VM'i bir sunucudan diğerine kapatmadan taşıyoruz.
Sonra aşama B: aynı sunuculara Kubernetes, KubeVirt ve CDI kuruluyor. Aynı canlı taşıma bu kez bir YAML nesnesiyle yapılıyor.
Sürüm numaraları versions.yaml dosyasında, doğrulama tarihleriyle tutuluyor.
Soru: Canlı taşıma için diskin neden paylaşımlı bir depoda olması gerekiyor?
:::

## 14. Desteklenen mi, deneysel mi?
<!-- type: compare -->

*Her lab bir destek etiketi taşır; deneysel labın üretimdeki karşılığı ayrıca anlatılır.*

- DESTEKLENEN · üretimde böyle yapılır
- Müşteride kurulan mimari: destek sözleşmesi bunu kapsar.
- Developer Sandbox
- Red Hat'in işlettiği ücretsiz hizmet; SLA yok
- OpenShift Local, dizüstünde
- Yeterli donanımda doğrudan kurulum
- Bare metal OpenShift Virtualization
- Desteklenen mimari; eğitimde teori ve plan
- DENEYSEL · yalnızca lab
- Bütçeye sığan lab: çalışır, ama destek yoktur.
- OpenShift Local, GCP VM içinde
- Nested virtualization; Red Hat desteklemez
- SNO, libvirt guest olarak
- Kurulum ve upgrade provası için
- Compact kümede OpenShift Virtualization
- Nested; ürün mekaniğini görmek için
- vs

**Ana mesaj:** Deneysel ortam öğrenmek içindir; üretim tasarımı desteklenen mimariye göre yapılır.

::: notes
Süre: 2 dk.
Bu ayrım önemli, çünkü eğitimde öğrendiğiniz bir yöntemi müşteride aynen uygulamamanız gereken durumlar var.
Soldakiler desteklenen yollar. Sağdakiler bütçe nedeniyle seçtiğimiz lab yolları: çalışıyorlar ama Red Hat bunlara destek vermiyor. Özellikle nested virtualization üzerinde OpenShift Virtualization yalnızca öğrenme amaçlı.
Her deneysel labın sonunda "üretimde bu nasıl yapılır" kutusu var.
Soru: Bir müşteriye "bunu bulutta nested ortamda kuralım" denirse ne cevap verirsiniz?
:::

## 15. Hangi seviye hangi ortamda?
<!-- type: table -->

- Seviye
- Modüller
- Ana ortam
- Ek ortam
- M00–M04
- Kendi bilgisayarınız ve RHEL 10 VM
- kind (M04)
- M05–M08
- Developer Sandbox ve ENV-01 (GCP VM)
- OpenShift Local, dizüstünde
- M09–M10, M14–M15
- ENV-01 (GCP VM)
- SNO (L2 ağ), compact (çok node)
- M11–M13
- 3 GCP sunucusu (KVM)
- —
- M16–M19
- SNO (libvirt içinde)
- Compact küme: etcd, node işlemleri
- M20–M21, M23–M25
- 3 GCP sunucusu (KVM → KubeVirt)
- Sandbox (ilk VM)
- M22, M26
- Compact küme (OpenShift Virtualization)
- ENV-01: Operator mekaniği
- M27–M31
- Compact küme (VM GitOps, portal)
- M32–M37
- ENV-01 ve compact küme
- SNO (etcd geri yükleme)

**Ana mesaj:** Ana çalışma alanı ENV-01; büyük ortamlar yalnızca gereken modüllerde açılır.

::: notes
Süre: 2 dk.
Tablo, her modülün ilk doğrulanacağı ortamı gösteriyor. Ayrıntısı ADR-0001 ortam stratejisi taslağında.
Dikkat çekmek istediğim nokta: ENV-01, yani GCP'deki tek VM, eğitimin büyük kısmını taşıyor. Üç sunucu Seviye 2'nin altyapı modüllerinde ve Seviye 3'ün sanallaştırma modüllerinde açılıyor. Compact küme ise yalnızca ürünün kendisini gerektiren modüllerde.
Soru: M16 Kurulum Yöntemleri neden hiçbir ortam gerektirmiyor?
:::

## 16. Sürümler ve yöntem
<!-- type: section -->

- BÖLÜM 03
- OpenShift 4.22 ve 5.0 birlikte; her şey kanıtla.
- İki sürüm birlikte
- Bir lab hangi durumda?
- Maliyet disiplini

::: notes
Süre: 1 dk.
Üçüncü bölümde iki konu var: hangi sürümü öğreteceğiz ve bir labın "çalışıyor" sayılması için ne gerekiyor.
:::

## 17. OpenShift 4.22 ve 5.0 birlikte anlatılır
<!-- type: compare -->

*Lablar 5.0 üzerinde yazılır; 4.22'de farklı olan her adım "Sürüm farkı" kutusunda gösterilir.*

- OPENSHIFT 4.22 · bugün sahada
- Kümemiz 4.22'de; EUS ile bir süre daha burada kalıyoruz.
- EUS sürümü
- 4.x serisinin son sürümü; uzun destek
- Kurumlarda yaygın
- Müşteride karşılaşacağınız sürüm
- OpenShift Local 2.64.0
- OpenShift 4.22.14 ile gelir
- OPENSHIFT 5.0 · yeni ana sürüm
- Yeni kümeyi 5.0 ile kuruyoruz.
- GA: 3 Kasım 2026
- Yeni kurulumların hedefi
- Sürüm farkı kutuları
- Her modülde 4.22 ile farklar ayrıca yazılır
- OpenShift Local 2.65.0
- OpenShift 5.0.0 ile gelir

**Ana mesaj:** 4.22 bugünün sahası, 5.0 yarının kurulumu; M19'da 4.22 → 5.0 upgrade provası var.

::: notes
Süre: 2 dk.
Neden iki sürüm? Çünkü kurumların çoğu bir süre daha 4.22'de kalacak; 4.22 uzun destekli EUS sürümü. Yeni kurulumlar ise 5.0 ile yapılacak.
Uygulamada iki OpenShift Local sürümü aynı GCP VM'ine yan yana kuruluyor; aralarında bir komutla geçiliyor. Bunu ENV-01 rehberinde adım adım gösteriyoruz.
Sürüm numaraları ve tarihler versions.yaml dosyasında, kaynak adresi ve doğrulama tarihiyle tutuluyor. 5.0'a özgü teknik farklar, ilgili modül yazılırken resmî dokümandan doğrulanıp ekleniyor.
Soru: Bir müşteride 4.22'den 5.0'a geçmeden önce neleri kontrol ederdiniz?
:::

## 18. Bir lab hangi durumda?
<!-- type: chevrons -->

*Uydurma çıktı yok: örnek çıktılar "Örnek çıktı" diye işaretlenir.*

- PLANNED
- Planlandı
- Planı ve öğrenme hedefleri yazıldı
- DOCUMENTED
- Yazıldı
- Ders notu ve lab adımları hazır
- STATICALLY
VALIDATED
- Statik doğrulandı
- Lint, --dry-run, sözdizimi kontrolü geçti
- DEPLOYED
- Kuruldu
- Gerçek ortamda kuruldu, henüz uçtan uca denenmedi
- FUNCTIONALLY
VERIFIED
- Çalıştırılıp doğrulandı
- Baştan sona çalıştırıldı; temizlenmiş çıktısı evidence/ altında

**Ana mesaj:** Bir lab, gerçekten çalıştırılıp kanıtı kaydedilene kadar "doğrulandı" sayılmaz.

::: notes
Süre: 2 dk.
Her lab, modül ve betik bu durumlardan birini taşıyor. Statik doğrulama ile fonksiyonel test karıştırılmıyor: bir YAML'ın lint'ten geçmesi, kümede çalıştığı anlamına gelmiyor.
Son durum, yani FUNCTIONALLY VERIFIED, ancak lab gerçekten çalıştırılıp temizlenmiş çıktısı evidence klasörüne konduğunda veriliyor.
Bunların yanında BLOCKED, FAILED ve UNSUPPORTED durumları da var. Bir lab yapılamıyorsa bu gizlenmiyor, gerekçesiyle yazılıyor.
Soru: Bir dokümandaki komutun gerçekten çalıştırılıp çalıştırılmadığını nasıl anlarsınız?
:::

## 19. Maliyet disiplini: VM açık kaldığı sürece para gider
<!-- type: flow -->

*n2-standard-8: ≈0,43 USD/saat + RHEL lisansı (7 Aralık 2026). Durmuş VM'de disk ödenir.*

- gcloud billing budgets create
- 1 · Bütçe alarmı
- İlk gün kurulur; krediler hariç tutulmazsa alarm hiç çalmaz.
- gcloud compute resource-policies
- 2 · Otomatik durdurma
- Instance schedule her akşam 23:00'te VM'i durdurur.
- --max-run-duration=8h
- 3 · Çalışma sınırı
- 8 saat dolunca VM kendiliğinden durur.
- gcloud compute instances stop
- 4 · Ders sonu
- Her lab günü "ortamı durdurun" slaytıyla biter.

**Ana mesaj:** Varsayılan onaylı bütçe sıfırdır; ücretli her adım önce açıkça onaylanır.

::: notes
Süre: 2 dk.
Bulutta en pahalı hata unutulan bir VM. Bu yüzden dört katmanlı bir koruma kuruyoruz.
Bütçe alarmında önemli bir ayrıntı var: deneme kredisi harcamayı sıfırlıyor gibi gösterdiği için krediler hesaba katılırsa alarm hiç tetiklenmiyor. Rehberde bu ayar gerçek kurulumda düzeltildi.
Otomatik durdurma ve en fazla 8 saat sınırı birbirini tamamlıyor: biri akşam unutulan VM'i, diğeri gün içinde unutulanı yakalıyor.
Fiyat, Google'ın fiyat sayfasından tarihiyle alındı ve yalnızca makine ücretidir. GCP'nin RHEL imajı ayrıca saatlik lisans ücreti ekler; güncel tutar fiyat sayfasından kontrol edilir.
Soru: Durdurulmuş bir VM için hâlâ ne ödersiniz?
:::

## 20. Projeler
<!-- type: section -->

- BÖLÜM 04
- Mini projeler aynı ürünü büyütür; her seviye bir capstone ile biter.
- Uçtan uca proje hatları
- Seviye capstone'ları

::: notes
Süre: 1 dk.
Dördüncü bölüm projeler. Projeler, eğitimin sonunda bir portföye dönüşecek somut çıktılar.
:::

## 21. Sekiz uçtan uca proje hattı
<!-- type: table -->

- ID
- Proje
- Adımlar (modül mini projeleri)
- Capstone
- PRJ-01
- Üç katmanlı uygulama
- M07 → M08 → M10 → M14 → M28 → M29 → M34
- CAP-01, 03
- PRJ-02
- Self-servis platform
- M10 (namespace servisi) → M29 (GitOps) → M30 (portal) → M31 (SSO)
- CAP-03
- PRJ-03
- Sıfırdan küme ve yaşam döngüsü
- M12 (DNS, LB, NTP) → M16 → M18 → M19 (upgrade provası)
- CAP-02
- PRJ-04
- VM modernizasyonu
- M20 (eski VM) → M21 → M23 → M25 → M26 (MTV) → M35
- PRJ-05
- SRE olay tatbikatı
- M34 (SLO, alarm) → M36 (arıza, runbook, postmortem)
- CAP-04
- PRJ-06
- Regülasyona uyumlu platform
- M33: tarama, düzeltme, istisna kaydı
- PRJ-07
- Felaket kurtarma tatbikatı
- M35: ölçülmüş RPO ve RTO
- PRJ-08
- 3 sunuculu lab çiftliği
- M11 → M12 → M13 → M17 → M20 → M27 (elle → kod)

**Ana mesaj:** Eğitim bittiğinde elinizde sekiz proje ve beş capstone'dan oluşan bir portföy olur.

::: notes
Süre: 3 dk.
Bir örnekle anlatayım: PRJ-04, VM modernizasyonu. M20'de KVM üzerinde "eski" bir VM kuruyorsunuz. M21'de onu elle KubeVirt'e taşıyorsunuz. M23'te altın imaj hattı yapıyorsunuz. M25'te bakım sırasında kesintisiz taşıyorsunuz. M26'da MTV ile göç ediyorsunuz. M35'te yedeğini alıp geri yüklüyorsunuz.
Yani her mini proje bir öncekinin çıktısını kullanıyor. Bu, gerçek bir müşteri projesinin akışına çok benziyor.
Soru: Bu sekiz projeden hangisi sizin bugünkü işinize en yakın?
:::

## 22. Her seviye bir capstone ile biter
<!-- type: timeline -->

- Seviye 0
- CAP-00
- Ortam: bilgisayarınız + kind
- Container image üret, Kubernetes'te çalıştır.
- Seviye 1
- CAP-01
- Ortam: Sandbox veya ENV-01
- Üç katmanlı uygulama: YAML, konsol ve oc ile.
- Seviye 2
- CAP-02
- Ortam: SNO veya compact küme
- Sıfırdan küme kur, işlet, upgrade provası yap; runbook yaz.
- Seviye 3
- CAP-03
- Ortam: ENV-01 + 3 sunucu
- Pipeline, GitOps, portal ve SSO; yanında bir VM iş yükü.
- Seviye 4
- CAP-04
- Ortam: compact küme
- Güvenlik, gözlem, DR ve sorun giderme ile uçtan uca platform.

**Ana mesaj:** Capstone, seviyenin bütün becerilerini tek bir müşteri senaryosunda birleştirir.

::: notes
Süre: 2 dk.
Capstone'lar seviyenin sınavı gibi düşünülebilir, ama soru cevap değil, iş teslimi şeklinde. Her birinin bir değerlendirme ölçütü (rubric) var.
CAP-02'nin asgari yolu tek node'lu SNO ile yapılabiliyor; yüksek erişilebilirlik kısmı compact küme gerektiriyor. CAP-04 ise final projesi M37 ile birleşiyor.
Soru: Bir capstone'un "geçti" sayılması için sizce ne kanıtlanmalı?
:::

## 23. Yol haritası
<!-- type: section -->

- BÖLÜM 05
- Fazlar, şu anki durum ve sıradaki işler.
- Beş faz
- Şu an neredeyiz?

::: notes
Süre: 1 dk.
Son bölümde eğitimin hangi sırayla üretildiğine ve bugün hangi noktada olduğumuza bakıyoruz.
:::

## 24. Beş fazda üretim
<!-- type: timeline -->

- Faz 0
- Workspace ve araçlar
- Çıkış: repo ve araçlar hazır
- Repo, şablonlar, sözlük, slayt hattı, sürüm kaydı.
- Faz 1
- şu an
- Seviye 0–1 (MVP)
- Çıkış: Seviye 0–1 baştan sona çalışıldı
- M00–M08, CAP-00, CAP-01; Sandbox ve ENV-01.
- Faz 2
- Seviye 2
- Çıkış: bir küme sıfırdan kuruldu
- M09–M19, CAP-02; 3 sunucu, SNO, kurulum.
- Faz 3
- Seviye 3
- Çıkış: VM açıldı, live migration yapıldı
- M20–M31, VM labları, CAP-03; KubeVirt ve otomasyon.
- Faz 4
- Seviye 4 ve kitaplar
- Çıkış: geri yükleme, ölçülmüş RPO/RTO
- M32–M37, CAP-04, DR; Word/PDF kitaplar.

**Ana mesaj:** Bir faz, labları gerçekten çalıştırılıp çıkış ölçütleri sağlanmadan kapanmaz.

::: notes
Süre: 2 dk.
Her faz uçtan uca bitiyor: ders notu, lab, slayt, quiz, eğitmen notu ve doğrulama. Bir sonraki faza geçmek için çıkış ölçütlerinin sağlanması ve onay gerekiyor.
Şu an Faz 1'deyiz: Seviye 0 ve 1, yani M00'dan M08'e kadar. Bu fazın kuralı, labların yalnızca ücretsiz ortamlarda doğrulanması; GCP ortamı ise sahibin kendi çalışma ortamı olarak kullanılıyor.
Soru: Sizce neden önce tüm müfredatı değil, Seviye 0–1'i uçtan uca bitiriyoruz?
:::

## 25. Şu an neredeyiz? (7 Aralık 2026)
<!-- type: board -->

- Tamamlandı
- kanıtı repoda
- Sözlük ve sürüm kaydı
- M00 modülü (DOCUMENTED)
- ENV-01 GCP kurulum rehberi
- GCP VM + crc setup: gerçek koşu
- Devam ediyor
- bu hafta
- M01 Linux temelleri
- M02 Ağ temelleri
- crc start ve ekran görüntüleri
- İnfografik slayt kiti
- Sırada
- Faz 1
- M03 Podman
- M04 Kubernetes temelleri
- M05–M08 OpenShift
- CAP-00 ve CAP-01
- Karar bekleyen
- sahip onayı
- Müfredat revizyonu (öneri)
- ADR-0001 ortam stratejisi
- Proje hatları (PRJ-NN)
- Bütçe üst sınırı

**Ana mesaj:** Rehber önce gerçek kurulumla düzeltilir, sonra lablar o ortam üzerinde yazılır.

::: notes
Süre: 2 dk.
Yeşil sütundaki son kutu önemli: GCP'deki RHEL 10 VM'i gerçekten oluşturuldu ve OpenShift Local'ın kurulum adımı başarıyla tamamlandı. Rehberdeki hatalar bu gerçek koşuda bulunup düzeltiliyor.
Sıradaki adım OpenShift'i başlatmak, giriş yapmak ve ekran görüntülerini rehbere eklemek. Bunun için Red Hat hesabından indirilen pull secret gerekiyor.
Mor sütundakiler henüz karar verilmemiş öneriler; onay gelene kadar varsayılanlarla ilerleniyor ve bu durum kayıtlarda yazılı.
Soru: Bu listede size göre en riskli iş hangisi?
:::

## 26. Özet: plan tek sayfada
<!-- type: closing -->

- 38 modül, 5 seviye: Linux'tan OpenShift Virtualization ve SRE'ye
- Ortam merdiveni: Sandbox → GCP VM → 3 sunucu → SNO → compact küme
- OpenShift 4.22 ve 5.0 birlikte; her farkı ayrı kutuda
- Her lab kanıtla: doğrulanmayan "doğrulandı" sayılmaz
- Mini projeler büyür, capstone'lar birleştirir, sonunda portföy kalır
- Sıradaki adım: M00 ile ortamı hazırlayın, "hazırım" listesini tamamlayın.

::: notes
Süre: 2 dk.
Planı beş cümlede topladık. Bundan sonraki her modül bu planın bir parçası; modül başlarında bu haritaya geri döneceğiz.
İlk iş M00: çalışma ortamınızı hazırlamak. Terminal, Git, Red Hat hesabı ve Developer Sandbox kaydı. M00'ın sonunda "hazırım" kontrol listesini tamamlamış olacaksınız.
Soru: Bu plandan sizin için en heyecan verici kısım hangisi?
:::
