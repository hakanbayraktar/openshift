# M03 — Container Temelleri: Podman: Slayt Metni ve Konuşmacı Notları

M03 destesinin (`M03-container-fundamentals-podman.pptx`) slayt metinleri ve konuşmacı notları.

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. Container Temelleri: Podman
<!-- type: cover -->

- MODÜL 03 · SEVİYE 0 — ÖN HAZIRLIK
- OpenShift'te çalışan her iş yükünün paketlenme biçimi: image, registry, Containerfile, rootless ve Pod.
- Süre
- Anlatım ~180 dk + lab ~215 dk
- Ön koşul
- M00 (Podman), M01, M02
- Ortam
- RHEL 10 lab makinesi · Podman machine
- Pod ve Kubernetes YAML
- podman pod · kube generate · play
- Registry
- registry.access.redhat.com · quay.io
- Image ve Containerfile
- katman · tag · digest · build
- Podman · rootless
- run · exec · logs · volume
- Linux çekirdeği
- namespace · cgroup · SELinux

::: notes
Süre: 2 dk.
M03'e hoş geldiniz. Bu modül kursun geri kalanının temeli: OpenShift'te çalışan her şey bir container image'ından başlar.
Sağdaki katmanlar modülün haritası: en altta Linux çekirdeği ve namespace ile cgroup, onun üstünde Podman, sonra image ve Containerfile, registry ve en üstte Pod ile Kubernetes YAML'ına ilk bakış.
Ders yaklaşık 180 dakika anlatım, 215 dakika lab; sekiz lab var ve sonuncusu bir challenge.
RHCSA'ya hazırlananlar için not: EX200'ün güncel hedef listesinde container başlığı yok (kontrol: 2026-12-07); ama Podman RHEL'de her gün karşınıza çıkar.
Soru: Daha önce hiç container çalıştırdınız mı, Docker mı kullandınız?
:::

## 2. "Benim makinemde çalışıyordu" sorununun çözümü
<!-- type: diagram -->

*Image, uygulamayı gereken her şeyle paketler; her yerde aynı image çalışır.*

- Python 3.12 ↔ 3.9
- kütüphane eksik
- yapılandırma /etc ↔ /opt
- Sorun: farklı çevre
- Container image
- uygulama + çalışma zamanı + kütüphane + yapılandırma
- Dizüstü
- geliştirici
- Test sunucusu
- aynı image
- OpenShift
- oc new-app
- Kaynak koddan bile önce image üretilir.
- ImagePullBackOff
- Image çekilemiyor: ad, tag veya yetki.
- CrashLoopBackOff
- Ana süreç sürekli bitiyor; önce log.

**Ana mesaj:** OpenShift'te her iş yükü bir image'dan başlar; oc new-app bile arkada önce image üretir.

::: notes
Süre: 3 dk.
Yazılım dünyasının en eski cümlesi: "Benim makinemde çalışıyordu." Geliştiricide Python 3.12 var, sunucuda 3.9; bir kütüphane eksik; yapılandırma bir yerde /etc altında, başka yerde /opt altında. Uygulama aynı ama çevresi farklı.
Container bu sorunu uygulamayı gereken her şeyle birlikte tek pakete koyarak çözer: bu pakete container image'ı denir. Bir kez oluşturulur; dizüstünde, test sunucusunda ve OpenShift'te aynı image çalışır.
Alttaki üç kutu OpenShift tarafı: oc new-app ile kaynak koddan uygulama oluşturduğunuzda bile arkada önce image üretilir. ImagePullBackOff ve CrashLoopBackOff gördüğünüzde bu modülün kavramlarıyla düşüneceksiniz.
Soru: Sizin deneyiminizde "bende çalışıyor" sorununun en son nedeni neydi?
:::

## 3. Bu modülün sonunda neler yapabileceksiniz?
<!-- type: cards -->

- H1 Kavram
- Container ve VM farkı; namespace, cgroup.
- H2 Image
- Katman, tag, registry; arar, çeker.
- H3 Döngü
- Çalıştırır, durdurur; exec, logs.
- H4 Ayar
- Port, ortam değişkeni, volume.
- H5 Build
- Containerfile yazar; push eder.
- H6 Rootless
- USER, küçük image; gerekçelendirir.
- H7 Pod
- podman pod; Podman ve Docker.
- Proje
- Kendi hello-web image'ınız.

**Ana mesaj:** H1–H7 kısa adları quiz sorularına ve mini proje ölçütlerine bağlıdır.

::: notes
Süre: 2 dk.
Yedi öğrenme hedefi ve bir mini proje. H1'den H7'ye her hedef ders notunda, bir labda ve quizde izlenebilir: H1 container ve VM farkı, H2 image ve registry, H3 yaşam döngüsü, H4 port-ortam-volume, H5 Containerfile ve push, H6 rootless ve küçük image, H7 Pod.
Fiillere dikkat: açıklar, çalıştırır, yapılandırır, oluşturur, gerekçelendirir. Hepsi terminalde yapılacak işler.
Soru: Bu sekiz karttan hangisi size en yabancı geliyor?
:::

## 4. Yedi bölüm, sekiz lab
<!-- type: chevrons -->

*Her bölüm kısa bir anlatımla başlar, bir labla biter; son lab bir challenge'dır.*

- Container
- LAB-03-01
- Image
- LAB-03-02
- Port, volume
- LAB-03-03
- Build, push
- LAB-03-04, 05
- Rootless
- LAB-03-06
- Pod
- LAB-03-07
- Challenge
- LAB-03-08
- 30 dk
- 25 dk
- 35 dk
- LAB-03-04
- 40 dk
- LAB-03-05
- 20 dk
- 20 dk · challenge

**Ana mesaj:** Lablar sırayla yapılır: LAB-03-04'te oluşan hello-web image'ı sonraki labların girdisidir.

::: notes
Süre: 1 dk.
Gündem yedi bölüm, sekiz lab. İlk bölüm container kavramı ve yaşam döngüsü; sonra image ve registry; port, ortam değişkeni ve volume; Containerfile ve registry'ye gönderme; rootless ve küçük image; Pod; son olarak sorun giderme ve challenge.
Önemli bağımlılık: LAB-03-04'te oluşturduğunuz hello-web image'ı LAB-03-05, 06 ve 08'de kullanılır; bu yüzden LAB-03-04'ün temizliği image'ı silmez. Diğer her lab kendi container, Pod ve volume'larını temizler.
Bütün lab dosyalarınız ~/m03 altında durur.
Soru: Hangi bölümün sizin işinize en çok yarayacağını düşünüyorsunuz?
:::

## 5. Podman'ı nerede çalıştıracağız?
<!-- type: compare -->

*Bütün lablar rootless yazıldı: podman komutlarının başına sudo koymayın.*

- ANA YOL · RHEL 10 LAB MAKİNESİ
- Normal kullanıcı, sudo yok.
- GCP VM (PAYG image)
- Depolar RHUI'den; abonelik kaydı gerekmez
- Kurulum
- sudo dnf install -y container-tools
- VM ücretlidir
- Her oturumun sonunda VM'i durdurun
- macOS · WINDOWS · PODMAN MACHINE
- Komutlar aynı; çekirdek VM'de.
- Küçük bir Linux VM
- Container'lar bu VM'in çekirdeğini paylaşır
- Her oturumda başlatın
- podman machine start
- Bind mount farkı
- Ev dizini VM'e paylaşılır; :Z hatası olabilir
- vs

**Ana mesaj:** Komutları linux-lab içinde değil, Podman'ın kurulu olduğu sistemde çalıştırın.

::: notes
Süre: 3 dk.
Ana yol M01 ve M02'de kullandığınız RHEL 10 makinesi, yani GCP'deki PAYG image. Depolar RHUI üzerinden gelir, subscription-manager kaydı gerekmez. Podman'ı container-tools paketiyle kurarsınız. VM saatlik ücretlidir; çalışma bitince durdurun. Bu ders notu fiyat vermez.
macOS ve Windows'ta container bir Linux çekirdeği ister; Podman arka planda küçük bir Linux VM'i, yani Podman machine çalıştırır. Her oturumun başında podman machine start. Bind mount edilen dizin önce VM'e paylaşılır; macOS'ta :Z bazen lsetxattr hatası verir.
Kritik uyarı: M01 ve M02'de kullandığınız linux-lab kendisi bir container'dır. M03 komutlarını onun içinde değil, Podman'ın kurulu olduğu sistemde çalıştırın. Container içinde Podman iç içe container demektir ve bu kursta desteklenmez.
Soru: Sizin ortamınız hangisi? macOS'taki arkadaşlar podman machine list çıktısını görebiliyor mu?
:::

## 6. Her lab aynı ön kontrolle başlar
<!-- type: diagram -->

*Üç komut: Podman var mı, rootless mı, alt UID aralığınız tanımlı mı?*

- bash · RHEL 10 lab makinesi
- podman --version || sudo dnf install -y container-tools
- podman version 6.1.1        # örnek
- podman info --format 'rootless={{.Host.Security.Rootless}}'
- rootless=true               # örnek
- grep "^$(id -un):" /etc/subuid /etc/subgid
- /etc/subuid:ogrenci:524288:65536   # örnek
- /etc/subgid:ogrenci:524288:65536
- rootless=true
- sudo'suz çalışıyorsunuz
- cgroup=v2 · runtime=crun
- RHEL 10'da tek runtime crun
- subuid / subgid satırı
- kullanıcıya ayrılmış alt UID aralığı
- /etc/subuid boşsa image çekerken "potentially insufficient UIDs or GIDs" hatası gelir.
- echo "$(id -un):524288:65536" | sudo tee -a /etc/subuid /etc/subgid
- Çakışmayan aralık; sonra podman system migrate. OS Login: doğrulanmalı.

**Ana mesaj:** Beklenen: rootless=true, cgroup=v2 ve /etc/subuid ile /etc/subgid'de birer satır.

::: notes
Süre: 3 dk.
Her lab bu ön kontrolle başlıyor; lablarda kısa hali tekrar edilecek. Podman kurulu değilse || sayesinde container-tools paketi kurulur; container-tools Podman, Buildah ve Skopeo'yu birlikte getirir.
İkinci komut Go şablonuyla podman info çıktısından tek alanı seçer; kursta --format seçeneğini sık kullanacağız. Beklenen rootless=true.
Üçüncü komut kullanıcınızın alt kullanıcı kimliği aralığını gösterir. Rootless Podman container içindeki kullanıcıları bu aralığa eşler; bunu 5. bölümde göreceğiz.
Sürüm numarası ve aralık değerleri örnektir; sizde farklı olabilir. RHEL 10.3'ün Podman 6.1 serisiyle geleceği bir RHEL türevinin sürüm notlarından okundu; RHEL'in kendi notlarından doğrulanmalı.
GCP'de OS Login kullanıyorsanız subuid satırları eklenmemiş olabilir; elle ekleme yöntemi OS Login'de doğrulanmalı olarak işaretli.
Soru: Çıktınızda rootless=true görüyor musunuz? Görmeyenler bana söylesin.
:::

## 7. Sanal makine donanımı, container çekirdeği paylaşır
<!-- type: diagram -->

*Container taklit edilen donanım değil, çekirdeği paylaşan sıradan bir Linux sürecidir.*

- SANAL MAKİNELER
- CONTAINER'LAR
- Uygulama A
- Konuk OS
- kendi çekirdeği
- + kütüphaneleri
- Uygulama B
- Hipervizör
- donanımı taklit eder
- Donanım
- Container aracı (Podman)
- daemon yok
- Ana makinenin çekirdeği
- namespace + cgroup
- iki uygulama = iki ayrı çekirdek
- iki uygulama = tek paylaşılan çekirdek

**Ana mesaj:** Container çekirdeği paylaşır: başlaması bir süreç başlatmak kadar kısa, yalıtımı VM'den zayıftır.

::: notes
Süre: 4 dk.
Sanal makine, hipervizörün taklit ettiği bir bilgisayardır: her VM'in kendi sanal CPU'su, belleği, diski ve kendi çekirdeği vardır. On VM, on çekirdek ve on açılış süreci demektir.
Container'da taklit edilen donanım yok. Container, ana makinenin çekirdeğini paylaşan sıradan bir Linux sürecidir; çekirdek ona sistemin yalnızca bir kısmını gösterir ve kaynaklarını sınırlar.
Sonuçlar: container bir süreç başlatmak kadar hızlı başlar, image MB'larla ölçülür, aynı sunucuya yüzlerce sığar. Karşılığında yalıtım daha zayıf, çünkü çekirdek ortak; SELinux ve seccomp gibi ek katmanlarla güçlendirilir. Linux container'ı Linux çekirdeği ister: Linux üzerinde Windows container çalışmaz.
Soru: Bir Linux sunucuda Windows VM çalıştırabilirsiniz, ama Windows container çalıştıramazsınız. Neden? Cevap: çekirdek paylaşılıyor.
:::

## 8. Container küçük bir VM değildir
<!-- type: compare -->

*M00–M02'de kullandığınız linux-lab bir container'dı: dosyalar image'dan, çekirdek ana makinenin.*

- YANLIŞ BEKLENTİ · "KÜÇÜK VM"
- SSH ile bağlanmak
- Container'a SSH ile girilmez
- systemd ile onlarca servis
- Bir container, tek ana süreç içindir
- İçine paket kurup güncellemek
- Elle yapılan değişiklik kalıcı olmaz
- DOĞRU MODEL · TEK ANA SÜREÇ
- Tek ana süreç
- Container'ın ömrü ana sürecin ömrüdür
- Değişiklik = yeni image
- Yeniden oluşturun, container'ı yenileyin
- Yeniden başlatmak olağan
- Kubernetes ve OpenShift bu varsayıma dayanır
- vs

**Ana mesaj:** uname -r, linux-lab içinde de ana makinenin (veya Podman machine'in) çekirdeğini gösterir.

::: notes
Süre: 3 dk.
En sık yanlış mental model: container küçük bir VM'dir. Değildir. Container'a SSH ile bağlanılmaz, içinde systemd ile onlarca servis çalıştırılmaz, içine girip paket kurarak güncellenmez.
Doğru model: bir container tek bir ana süreç için tasarlanır; değişiklik gerektiğinde yeni image oluşturulur ve container yeniden başlatılır. Bu düşünce biçimi Kubernetes ve OpenShift'in temelidir.
M00'dan beri kullandığınız linux-lab'in kendisi bir container'dı. İçinde cat /etc/os-release RHEL yazıyordu çünkü dosya sistemi RHEL tabanlı image'dan geliyordu; ama uname -r ana makinenin çekirdeğini gösteriyordu. systemctl veya ping'in orada farklı davranması bundandı.
Soru: linux-lab içinde uname -r çalıştırdığınızda hangi çekirdeği görürsünüz? Cevap: ana makinenin.
:::

## 9. Namespace görüş alanını, cgroup kaynağı sınırlar
<!-- type: diagram -->

*İki çekirdek özelliği container'ı mümkün kılar; ayrıntısı M09 ve M11'de.*

- Namespace: "neyi görebilirim?"
- PID
- ana süreç PID 1
- Ağ
- kendi IP ve localhost
- Mount
- image = kök dizin /
- UTS
- kendi makine adı
- Kullanıcı
- root → yetkisiz UID
- IPC
- ayrı paylaşımlı bellek
- cgroup: "ne kadar kullanabilirim?"
- CPU
- Bellek
- Süreç sayısı
- podman run --memory 256m
- Sınır aşılırsa çekirdek süreci sonlandırır (OOM); RHEL 10'da yalnızca cgroup v2.
- OpenShift'te Pod limits değerleri aynı mekanizmayla uygulanır (M04).

**Ana mesaj:** Container = namespace ile yalıtılmış, cgroup ile sınırlanmış sıradan bir Linux süreci.

::: notes
Süre: 5 dk.
Namespace "neyi görebilirim?" sorusunun cevabı. Container içindeki süreç kendi namespace'lerinde yalnız olduğunu sanır. Altı tür: PID, container içinde ana süreç PID 1'dir ve ana makinenin süreçleri görünmez; ağ, kendi IP'si ve kendi localhost'u vardır, iki container aynı portu dinleyebilir; mount, image'daki dosya sistemini kök olarak görür; UTS, kendi makine adı; kullanıcı, container içindeki root ana makinede yetkisiz bir kullanıcıya eşlenir; IPC, paylaşımlı bellek gibi kaynakları ayırır.
Container içinde localhost container'ın kendisidir, ana makine değil. Öğrencilerin en sık karıştırdığı konu bu.
cgroup "ne kadar kullanabilirim?" sorusunun cevabı: CPU, bellek, süreç sayısı. podman run --memory 256m bir cgroup oluşturur; sınır aşılırsa çekirdek süreci sonlandırır. OpenShift'teki limits aynı mekanizma.
Soru: Container içinden curl localhost:5432 yazarsam ana makinedeki veritabanına mı ulaşırım? Cevap: hayır, container'ın kendi 5432 portuna.
:::

## 10. Aynı süreç, iki görünüm
<!-- type: diagram -->

*Container içinde PID 1 olan süreç, ana makinede başka bir PID ile görünür.*

- bash
- podman run -d --name m03-sleep IMAGE sleep 600
- podman exec m03-sleep cat /proc/1/comm
- sleep                       # örnek
- podman top m03-sleep pid user huser args
- ps -ef | grep '[s]leep 600'
- podman rm -f m03-sleep
- Container içinden
- PID 1 · sleep · user = container kullanıcısı
- Ana makineden
- PID ≠ 1 · huser = ana makinedeki kullanıcı
- aynı süreç
- macOS ve Windows'ta ps bilgisayarınızda bir şey bulmaz: süreç Podman machine içindedir. Bakmak için: podman machine ssh "ps -ef | grep '[s]leep 600'". UBI image'ında ps kurulu değildir; /proc aynı bilgiyi verir.

**Ana mesaj:** Aynı süreç, iki farklı PID: PID namespace'inin kanıtı budur (LAB-03-01 Adım 6).

::: notes
Süre: 4 dk.
Bu slayt namespace'in canlı kanıtı; LAB-03-01'in 6. adımında kendiniz yapacaksınız. IMAGE yerine tam ad olan registry.access.redhat.com/ubi10/ubi:10.3 yazılır.
İlk komut arka planda sleep 600 çalıştıran bir container başlatır. İkinci komut container'ın içinde PID 1'in adını okur: sleep. UBI image'ında ps kurulu olmadığı için /proc altındaki sanal dosyaları kullanıyoruz; M01'de /proc'u görmüştük.
Üçüncü komut podman top: user container içindeki kullanıcı, huser ana makinedeki karşılığı. Dördüncü komut ana makinede aynı süreci bulur ve PID 1 değildir.
macOS ve Windows'ta dördüncü komut bir şey bulmaz, çünkü süreç Podman machine VM'inde çalışıyor; podman machine ssh ile bakılır. Çıktıdaki sleep satırı örnektir.
Soru: Aynı süreç neden iki farklı PID ile görünüyor? Cevap: PID namespace; container kendi süreç numaralandırmasını görür.
:::

## 11. Podman Linux'ta: daemon yok, komut bitince çıkar
<!-- type: diagram -->

- Siz
- podman run ...
- podman (CLI)
- daemon yok; işi yapıp çıkar
- containers/storage
- image ve katmanlar · ~/.local/share/containers
- containers/image
- registry ile konuşur · auth.json
- conmon
- container başına izleyici: log, çıkış kodu
- Registry
- quay.io
- crun
- OCI runtime
- Linux çekirdeği
- namespace · cgroup v2 · SELinux · seccomp → container süreci
- Ağ
- netavark + pasta (rootless)

**Ana mesaj:** "Daemon çöktü, bütün container'lar gitti" durumu yok: container'ı conmon ayakta tutar.

::: notes
Süre: 4 dk.
Linux'ta Podman'ın mimarisi. Siz podman run yazarsınız; podman bir CLI'dır, arka planda sürekli çalışan bir daemon yoktur, işini yapıp çıkar.
CLI üç kütüphaneyi kullanır: containers/storage image ve katmanları diskte yönetir, rootless için ~/.local/share/containers/storage; containers/image registry ile konuşur ve kimlik bilgilerini okur; conmon container başına bir küçük izleyici süreçtir, log ve çıkış kodunu tutar. Container'ı ayakta tutan şey conmon'dur, bu yüzden daemon çöktü senaryosu yok.
Container'ı çekirdek düzeyinde OCI runtime oluşturur: RHEL 10'da varsayılan ve tek desteklenen runtime crun; runc RHEL 10.0'da kaldırıldı. Ağı netavark ve rootless'ta pasta sağlar.
Bağlantı: OpenShift'in container motoru CRI-O da aynı kütüphaneleri kullanır; M01'de node'larda image'ların /var/lib/containers altında durduğunu söylemiştik.
Soru: Podman'da podman komutu bitince container neden kapanmaz? Cevap: conmon container'ı izlemeyi sürdürür.
:::

## 12. Container yaşam döngüsü: durumlar ve geçişler
<!-- type: diagram -->

*Container'ın ömrü ana sürecinin (PID 1) ömrüdür; süreç biterse Exited olur.*

- podman create
- Created
- podman start
- Running
- ana süreç çalışıyor
- podman run
- ana süreç bitti / podman stop
- Exited
- çıkış kodu
- podman rm
- Paused
- süreçler dondurulur
- podman pause
- podman unpause
- Exited (0)
- ana süreç işini bitirdi: hata değil
- rm -f
- çalışanı önce durdurur, sonra siler

**Ana mesaj:** podman rm yazılabilir katmanı ve içindeki veriyi siler; start/stop silmez.

::: notes
Süre: 4 dk.
Durum diyagramını soldan sağa okuyun. podman create container'ı Created durumunda oluşturur ama başlatmaz; podman run oluşturur ve başlatır, yani doğrudan Running'e gider; start ile Created, Running olur.
Running'den Exited'a iki yolla geçilir: ana süreç kendi biter ya da podman stop. Exited bir container podman start ile yeniden başlar; yeni container oluşturmaz. Running ile Paused arasında pause ve unpause var.
Silme: podman rm durmuş container'ı siler, çalışanı silmek için rm -f gerekir. Silinince yazılabilir katman da gider.
Sol alttaki not önemli: echo merhaba çalıştıran container hemen Exited (0) olur; ana süreç işini bitirmiştir, bu bir hata değildir.
Soru: Bir web sunucusu container'ı neden ön planda çalışmalı? Cevap: kendini arka plana atarsa PID 1 biter ve container kapanır.
:::

## 13. Günlük sekiz komut
<!-- type: cards -->

- run
- Yeni container oluşturur, başlatır.
- ps -a
- Durmuşlar dahil listeler.
- stop/start
- SIGTERM, 10 sn sonra SIGKILL.
- rm
- Durmuşu siler; -f çalışanı da.
- exec
- Çalışan container'da komut çalıştırır.
- logs
- Ana sürecin çıktısı; -f canlı.
- inspect
- JSON ayrıntı; --format ile süz.
- top/port
- Süreçler ve yayımlanan portlar.

**Ana mesaj:** Her zaman --name verin: lab container'ları m03- ile başlar, temizlik tek filtreyle olur.

::: notes
Süre: 4 dk.
Sekiz komut günlük işin çoğunu karşılar. run yeni container oluşturur ve başlatır, image yoksa önce indirir; -d arka plan, -it etkileşimli terminal, --name ad, --rm bitince sil.
ps çalışanları listeler, -a ile durmuşlar da gelir. stop ana sürece SIGTERM gönderir, 10 saniye içinde kapanmazsa SIGKILL. start durmuş container'ı yeniden başlatır. rm durmuşu siler, rm -f çalışanı önce durdurur.
exec çalışan container'ın içinde ek komut çalıştırır; -it ile etkileşimli shell. logs ana sürecin çıktısını verir. inspect JSON döker; --format ile tek alan seçilir. top ve port süreçleri ve yayımlanan portları gösterir.
Alışkanlık: her container'a --name verin; verilmezse quirky_turing gibi rastgele ad gelir. Bu kursta lab container'larının adı m03- ile başlar, temizlik podman ps -a --filter name=m03- ile yapılır.
Soru: -it aslında iki seçenek; hangileri? Cevap: -i standart girdiyi açık tutar, -t terminal ayırır.
:::

## 14. Container neden çıktı? Çıkış kodunu okuyun
<!-- type: diagram -->

*podman inspect --format '{{.State.ExitCode}}' AD veya podman ps -a STATUS sütunu.*

- Başarı
- ana süreç işini bitirdi
- Hata
- uygulama hatası: podman logs
- Podman
- container oluşturulamadı
- Çalışmadı
- komut çalıştırılamadı
- Yok
- komut bulunamadı
- SIGKILL
- 128 + 9: öldürüldü
- PID 1 kendi sinyal işleyicisini tanımlamadıkça SIGTERM'i yok sayar: podman stop 10 saniye bekler, sonra SIGKILL gönderir; çıkış kodu 137 olur.

**Ana mesaj:** İlk bakılacak yer podman logs; hatanın kaynağı çoğu zaman ilk hata satırıdır.

::: notes
Süre: 4 dk.
Container'ın çıkış kodunu podman ps -a çıktısındaki STATUS sütunundan, örneğin Exited (137), ya da podman inspect --format '{{.State.ExitCode}}' ile okursunuz.
0 işi bitti. 1 uygulama hatası: neden podman logs ile görülür. 125 Podman'ın kendisi container'ı oluşturamadı. 126 komut çalıştırılamadı, 127 komut bulunamadı; bunlar M01'deki shell çıkış kodlarıyla aynı. 137 = 128 + 9, yani SIGKILL: süreç öldürüldü veya bellek sınırı aşıldı.
PID 1 ve sinyaller: Linux'ta PID 1 süreç kendi sinyal işleyicisini tanımlamadıkça SIGTERM'i yok sayar. Bu yüzden bazı container'larda podman stop 10 saniye bekler, sonra SIGKILL gönderir ve çıkış kodu 137 olur. LAB-03-04'teki hello-web SIGTERM'i yakalar.
Ön bilgi: Kubernetes'te ana süreci sürekli hatayla biten container yeniden başlatılır ve Pod CrashLoopBackOff gösterir; teşhis yöntemi aynı: önce loglar.
Soru: Çıkış kodu 137 görürseniz hangi iki olasılığı düşünürsünüz?
:::

## 15. LAB-03-01 — İlk Container'lar: Çalıştırma, İnceleme, Silme
<!-- type: lab -->

- LAB-03-01
- İlk Container'lar: Çalıştırma, İnceleme, Silme
- Süre
- 30 dk
- Ortam
- RHEL 10 · Podman machine
- Yetki
- Normal kullanıcı
- Tür
- Rehberli
- Bu labda
- İlk container: çalış ve bit (Exited 0)
- Etkileşimli shell: -it
- Arka planda web sunucusu: -d
- exec, logs, inspect, top, port
- Aynı süreç, iki görünüm (PID)
- Durdur, başlat, sil, yeniden oluştur
- Başarı ölçütü: m03-web Up; m03-hello ve m03-shell Exited (0); m03-sleep ve m03-web-yeni yok.

**Ana mesaj:** m03-web Up; m03-hello ve m03-shell Exited (0); m03-sleep ve m03-web-yeni yok.

::: notes
Süre: 30 dk lab.
Lab dosyası: labs/LAB-03-01-run-first-containers.md. İlk image indirmesi bekleme süresine dahil değil.
Adım 6, bu bölümün PID namespace gözlemi. Adım 7'de yaşam döngüsünün tamamı: çalışan container'ı silmenin neden reddedildiğini sınıfa açıklatın.
Eğitmen notu: paylaşımlı Linux makinesinde 8080 ve 8081 portları çakışır; her öğrenciye ayrı port verin. Öğrenci başına ortam: kendi Podman'ı.
Soru: podman rm çalışan container'da neden hata verir, ne yapmalı?
:::

## 16. Image salt okunur katmanlardan oluşur
<!-- type: diagram -->

*Container başlayınca image'ın üstüne yazılabilir ince bir katman eklenir.*

- Yazılabilir katman
- yalnızca bu container'a ait; silinince gider
- Katman 3 · COPY app.py
- salt okunur
- Katman 2 · RUN dnf install ...
- Katman 1 · taban image (ubi10/ubi)
- Paylaşım
- Ortak taban katmanı diskte ve indirmede bir kez
- Önbellek
- Değişmeyen build adımları yeniden kullanılır
- Geçicilik
- Yazılabilir katman container ile silinir; kalıcı veri için volume

**Ana mesaj:** Image diskte duran şablon, container çalışan örneğidir: image bir sınıf, container nesne.

::: notes
Süre: 5 dk.
Image container'ın başlatılacağı salt okunur şablondur: bir dosya sistemi ve nasıl çalıştırılacağı bilgisi. İstediğiniz kadar container başlatabilirsiniz. Benzetme: image sınıf, container nesne; ya da image kalıp, container dökülmüş parça.
Image tek parça değil, üst üste binen katmanlardan oluşur. Podman container'ı başlatırken bu salt okunur katmanların üstüne yazılabilir ince bir katman ekler; container'ın çalışırken yazdığı her şey oraya gider.
Üç sonuç: paylaşım, yani on image aynı tabanı kullanıyorsa o katman bir kez saklanır ve indirilir; önbellek, build'de değişmeyen adımların katmanı yeniden kullanılır; geçicilik, yazılabilir katman container'la birlikte silinir.
Not: bir image silinmeden önce ondan oluşturulmuş container'lar silinmelidir. podman images ile podman ps -a farklı şeyleri listeler.
Soru: İki container aynı image'dan başladı; birinde dosya yazarsam diğeri görür mü? Cevap: hayır, her birinin kendi yazılabilir katmanı var.
:::

## 17. Image adının anatomisi
<!-- type: diagram -->

*Tam ad dört parçadan oluşur: registry, ad alanı, depo, tag veya digest.*

- registry.access.redhat.com
- registry
- ubi10
- ad alanı
- ubi
- depo
- :
- tag
- @sha256:7985bb…
- digest (tag yerine)
- registry.access.redhat.com/ubi10/ubi:10.3
- Red Hat'in herkese açık UBI image'ı
- quay.io/KULLANICI/hello-web:v1
- quay.io'daki kendi deponuz
- localhost:5050/hello-web:v2
- yerel registry (LAB-03-05)
- localhost/hello-web:v1
- yerelde build edildi, registry yok

**Ana mesaj:** Registry yazılmayan ad (localhost/...) "bu makinede oluşturuldu" demektir, registry değildir.

::: notes
Süre: 4 dk.
Bir image adını soldan sağa okuyun. registry.access.redhat.com sunucunun adresi, gerekirse port ile birlikte, örneğin localhost:5050. ubi10 ad alanı, yani hesap veya ürün grubu. ubi depo: aynı image'ın sürümlerini barındıran ad. Sonra iki nokta ve tag, ya da at işareti ve digest.
Aşağıdaki dört örnek LAB-03-02 ve LAB-03-05'te karşınıza çıkacak. podman build ile oluşturduğunuz ve registry adı vermediğiniz image'lar localhost/ önekiyle görünür; bu bir registry değil, yerelde oluşturuldu işaretidir.
Registry'ye göndermek için image'ı o registry'nin adını taşıyacak şekilde etiketlersiniz; podman push hedefi adından okur.
Soru: localhost/hello-web:v1 adındaki localhost bir sunucu mu? Cevap: hayır, yerel image işareti.
:::

## 18. Kısa ad nereye gider? Her zaman tam ad yazın
<!-- type: diagram -->

*Registry yazılmayan kısa ad, registries.conf'taki arama listesiyle çözülür.*

- podman pull ubi
- kısa ad
- registries.conf
- arama listesinde birden fazla aday
- enforcing
- terminal varsa sorar; betik, CI: hata verir
- permissive
- terminal varsa sorar; yoksa sırayla dener
- disabled
- sormadan sırayla dener
- short-name-mode ayarı; iki risk
- • Belirsizlik: aynı ad birkaç registry'de farklı içerikle bulunabilir
• Taklit (squatting): popüler adı başka registry'de biri yayımlayabilir
- grep -rh short-name-mode /etc/containers/
- RHEL'de enforcing beklenir; kendi sisteminizde kontrol edin (doğrulanmalı).

**Ana mesaj:** Kural: image'ları her zaman tam adla ve sürüm tag'iyle yazın; OpenShift'te de aynı ad geçerlidir.

::: notes
Süre: 4 dk.
podman pull ubi gibi kısa bir ad yazarsanız Podman hangi registry'de arayacağını registries.conf dosyasındaki unqualified-search-registries listesinden öğrenir. Birden fazla aday varsa iki risk doğar: belirsizlik, yani aynı ad farklı registry'lerde farklı içerikle olabilir; ve taklit, yani biri popüler bir adı başka bir registry'de yayımlayabilir.
short-name-mode üç değer alır. enforcing: terminal açıksa size sorar, terminal yoksa, yani betik veya CI'da, hata verir. permissive: terminal varsa sorar, yoksa listedeki registry'leri sırayla dener; ayar boşsa varsayılan bu. disabled: sormadan sırayla dener.
RHEL'de enforcing geldiği bilinir ama doğrulanmalı olarak işaretli; kendi sisteminizde grep ile bakın. Podman 6 ile dağıtım varsayılanları /usr/share/containers altına taşındı; /etc/containers sizin yerel ayarınızdır.
Bu yüzden kursun kuralı: her zaman tam ad. Hata mesajı: "short-name ... did not resolve" veya "cannot prompt without a TTY".
Soru: CI betiğinde podman pull nginx yazsaydık enforcing modda ne olurdu? Cevap: TTY olmadığı için hata.
:::

## 19. Tag bir işaretçidir, digest değişmez kimliktir
<!-- type: diagram -->

*latest "en yeni" demek değildir; yalnızca tag yazılmadığında kullanılan addır.*

- TAG (işaretçi: yarın başka image'a taşınabilir)
- ubi10/ubi:latest
- ubi10/ubi:10.3
- Image
- digest sha256:7985bb…
- Yeni sürüm çıkınca
- latest yeni image'a kayar
- ÇOK MİMARİLİ IMAGE (image index)
- tek ad, çoklu image
- amd64
- arm64
- s390x
- ppc64le
- Podman makinenizin mimarisine uygun olanı seçer.
- Kontrol 2026-12-07: ubi10/ubi:latest ve :10.3 aynı digest'i gösteriyordu. IMAGE ID, registry digest'i değildir.

**Ana mesaj:** Lablarda ve üretimde sürüm tag'i kullanın (10.3, v1.4.2); daha katı çözüm digest.

::: notes
Süre: 5 dk.
Tag bir işaretçidir, içeriğin kendisi değil. Yayımlayan kişi aynı tag'i yarın başka bir image'a taşıyabilir. 2026-12-07 itibarıyla ubi10/ubi:latest ile :10.3 aynı image'ı, yani aynı digest'i gösteriyordu; yeni bir RHEL sürümü çıkınca latest kayacak. Bu yüzden bugün çalışan podman pull latest yarın farklı bir image indirebilir: "dün çalışıyordu, bugün bozuldu" sorunlarının sık nedeni.
Digest ise image içeriğinden hesaplanan SHA-256 özetidir; bir bayt değişirse digest değişir. Okunaksızdır ama değişmez; OpenShift'in kendi bileşenleri sıkça digest ile belirtilir.
Dikkat: podman images'taki IMAGE ID, registry digest'i değildir; yerel yapılandırma özetinin kısaltmasıdır.
Alt şerit çok mimarili image'ı gösteriyor: ubi10/ubi:10.3 arkasında amd64, arm64, s390x ve ppc64le için ayrı image'lar var (registry API'sinden kontrol edildi). Apple Silicon'da arm64, GCP'deki x86 VM'de amd64 iner. Image biçimi OCI standardıdır: Podman'la oluşturduğunuz image Docker'da ve OpenShift'te de çalışır.
Soru: Üretimde FROM ...:latest yazmak neden riskli?
:::

## 20. Hangi registry'den ne çekilir?
<!-- type: table -->

*Lablarda Docker Hub kullanılmaz: sınıfta aynı çıkış IP'si hız sınırına takılır (toomanyrequests).*

- Registry
- Ne bulunur
- Kimlik doğrulama
- registry.access.redhat.com
- Red Hat'in herkese açık image'ları: UBI ailesi
- Çekmek için gerekmez
- registry.redhat.io
- Red Hat ürün image'larının çoğu
- Red Hat hesabı gerekir (M05)
- quay.io
- Red Hat'in genel registry'si; açık kaynak ve kişisel hesaplar
- Göndermek için hesap
- docker.io
- Topluluk ve resmî image'lar
- Anonim çekmede hız sınırı
- ghcr.io
- GitHub'ın registry'si
- Herkese açık için gerekmez
- Kurum içi registry
- Red Hat Quay, OpenShift dahili registry
- Kurum kuralları

**Ana mesaj:** Image'ları tarayıcıda aramak için Red Hat Ecosystem Catalog: catalog.redhat.com.

::: notes
Süre: 3 dk.
Registry'ler image'ların saklandığı ve indirildiği sunuculardır. registry.access.redhat.com'dan UBI image'ları hesapsız çekilir; registry.redhat.io ürün image'ları için Red Hat hesabı ister, M05'te göreceğiz. quay.io Red Hat'in işlettiği genel registry; çekmek için hesap gerekmez, göndermek için gerekir.
Docker Hub anonim çekmeleri IP başına sınırlar. Bir sınıf aynı genel IP'den çektiğinde sınıra hızla ulaşılır ve toomanyrequests hatası gelir. Güncel sınır değeri Docker'ın belgesinde; bu ders notu sayı vermez. Bu nedenle lablarda Red Hat ve GitHub image'ları kullanılıyor.
Red Hat Ecosystem Catalog image açıklamasını, tag'lerini, mimarilerini ve güvenlik durumunu gösterir.
Soru: Sınıfta herkes aynı Wi-Fi'dan docker.io'dan çekerse ne olur?
:::

## 21. LAB-03-02 — Image, Katman, Tag ve Registry'de Arama
<!-- type: lab -->

- LAB-03-02
- Image, Katman, Tag ve Registry'de Arama
- Süre
- 25 dk
- Ortam
- RHEL 10 · Podman machine
- Yetki
- Normal kullanıcı
- Tür
- Rehberli
- Bu labda
- Yereldeki image'lar; registry'de tag listesi
- ubi, ubi-minimal, ubi-micro: üç boyut
- Ek tag: aynı image, ikinci ad
- inspect ile meta veri; history ile katmanlar
- Digest ve latest tuzağı; digest ile çalıştırma
- Başarı ölçütü: İki tag aynı IMAGE ID'yi gösterir; history CMD ve USER satırları içerir; digest sha256: ile başlar.

**Ana mesaj:** İki tag aynı IMAGE ID'yi gösterir; history CMD ve USER satırları içerir; digest sha256: ile başlar.

::: notes
Süre: 25 dk lab.
Lab dosyası: labs/LAB-03-02-images-layers-tags.md.
Öğrenciler üç boyuttaki UBI image'ını indirip karşılaştıracak; boyut farkını kendi gözleriyle görsünler. Adım 4'te podman tag'in kopya oluşturmadığını IMAGE ID ile kanıtlıyorlar.
Eğitmen notu: image indirmeleri sınıf ağında yavaşlayabilir; önceden bir öğrencide indirip sınıfın ağ kullanımını izleyin.
Soru: İki tag aynı IMAGE ID'yi gösteriyorsa diskte kaç kopya var?
:::

## 22. Port yayımlama: önce ana makine, sonra container
<!-- type: diagram -->

*Container'ın kendi ağ namespace'i vardır; yayımlamadıkça dışarıdan erişilemez.*

- Ana makine
- curl 127.0.0.1:8081
- port 8081
- -p 8081:8080
- pasta
- rootless yönlendirme
- istemcinin gerçek adresini container'a iletir
- Container
- uygulama :8080
- port 8080
- 127.0.0.1:8080:8080
- Yalnızca ana makinenin kendisinden erişilir.
- EXPOSE yayımlamaz
- Yalnızca belgeler; yayımlama podman run -p ile.
- Aynı port bir kez
- address already in use; rootless'ta 1024 altı yok.

**Ana mesaj:** Sıra "dışarıdan içeriye": -p 8081:8080 = ana makinenin 8081'i, container'ın 8080'i.

::: notes
Süre: 5 dk.
Container içinde 8080'i dinleyen bir web sunucusu, siz yayımlamadıkça ana makineden erişilemez. -p ana makinedeki bir portu container'daki bir porta yönlendirir; M02'deki NAT mantığı.
Sıra her zaman önce ana makine, sonra container: dışarıdan içeriye. curl 127.0.0.1:8081 isteği ana makinenin 8081 portuna gelir ve container'ın 8080 portuna iletilir. Rootless'ta bu yönlendirmeyi varsayılan olarak pasta yapar ve istemcinin gerçek kaynak adresini korur. Neden localhost değil de 127.0.0.1: localhost önce IPv6 adresine, ::1'e gider; pasta bu bağlantıyı kabul eder ama container içindeki Python sunucusu yalnızca IPv4 dinlediği için curl boş yanıt alır, hata 56. Apache iki protokolü de dinlediği için orada localhost da çalışır.
Alttaki üç kart: 127.0.0.1 önekiyle yalnızca yerel erişim; EXPOSE satırı portu yayımlamaz, yalnızca bu uygulama 8080'i dinliyor diye belgeler; aynı ana makine portu aynı anda yalnızca bir container'a verilebilir ve rootless'ta 1024'ün altı kullanılamaz, bunu 5. bölümde göreceğiz.
Soru: -p 8080:8081 yazsaydık ve uygulama 8080 dinliyorsa ne olurdu? Cevap: curl bağlanır ama yanıt gelmez; ters yazım.
:::

## 23. Aynı image, farklı ayar: ortam değişkeni
<!-- type: cards -->

*podman exec AD env | grep -E 'GREETING|APP_VERSION' ile container içinde doğrulanır.*

- -e AD=DEĞER
- Değer çalışırken verilir; build gerekmez.
- --env-file dosya.env
- Çok değişken için; satır: AD=DEĞER.
- ENV (Containerfile)
- Varsayılan değer; -e ile ezilir.
- podman inspect açık gösterir
- -e ile verilen parola okunabilir.
- podman secret
- Gerçek sırlar için (Podman).
- OpenShift Secret
- Aynı ilke OpenShift'te (M07).

**Ana mesaj:** Sırları asla image'a gömmeyin: ne ENV ile ne dosya olarak.

::: notes
Süre: 3 dk.
Aynı image'ı test ve üretimde farklı ayarlarla çalıştırmanın en yaygın yolu ortam değişkeni. -e AD=DEĞER ile verilir; birden fazla -e yazılabilir. Çok sayıda değişken için --env-file. Containerfile'daki ENV yalnızca varsayılandır ve -e ile ezilir.
Uyarı: parola ve token gibi sırları -e ile vermek yaygındır ama podman inspect çıktısında açıkça görünür. Gerçek sırlar için Podman'da podman secret, OpenShift'te Secret kaynağı kullanılır; M07'de işleyeceğiz. Sırları asla image'ın içine gömmeyin; bunu 5. bölümde ayrıca göreceğiz.
LAB-03-03 Adım 3'te aynı image'ı iki farklı karşılama metniyle çalıştıracaksınız.
Soru: ENV GREETING="Merhaba" olan image'ı -e GREETING=Selam ile çalıştırırsanız hangisi geçerli olur?
:::

## 24. Container silinince yazılan veri de gider
<!-- type: diagram -->

*Yazılabilir katman container ile birlikte silinir; kalıcı veri volume'a yazılır.*

- YAZILABİLİR KATMAN
- VOLUME
- 1 · run
- dosya yazılır
- 2 · stop / start
- veri korunur
- 3 · rm
- veri gider
- 4 · yeni run
- image'ın temiz hali
- 1 · run -v
- volume'a yazılır
- volume durur
- aynı -v: veri geri gelir

**Ana mesaj:** stop ve start veriyi korur; rm siler. Kubernetes'te Pod'lar sık silinir, volume bu yüzden şart.

::: notes
Süre: 3 dk.
Üst sıra yazılabilir katman. Container çalışırken yazdığınız her şey oradadır. podman stop ve start ile veri korunur, çünkü aynı container devam eder. Ama podman rm ile container silindiğinde veri de gider; aynı image'dan yeni container başlattığınızda image'ın temiz hali gelir.
Alt sıra volume: container silinse bile volume durur ve aynı volume'u -v ile yeni container'a bağlarsanız veri geri gelir. LAB-03-03 Adım 4 ve 5'te bunu iki kez silme sonrasında göstereceksiniz.
Kubernetes'te Pod'lar sık silinip yeniden oluşturulur; bu davranış orada daha da önemli.
Soru: Bir veritabanı container'ını volume olmadan çalıştırırsak ne olur?
:::

## 25. Kalıcı veri: volume mı, bind mount mu?
<!-- type: compare -->

*-v KAYNAK:HEDEF: kaynak bir ad ise volume; / veya ./ ile başlıyorsa bind mount.*

- ADLANDIRILMIŞ VOLUME
- Podman yönetir
- -v m03-data:/srv/site; podman volume create/ls/rm
- Veritabanı, üretilen dosyalar
- Uygulamanın kendi yazdığı veri
- İzinler genelde sorunsuz
- Podman depolama dizininde durur
- BIND MOUNT
- Sizin seçtiğiniz dizin
- -v "$HOME/m03/site":/srv/site:Z; dizin önceden var
- Geliştirme
- Kaynak kod veya yapılandırmayı container'a vermek
- Sık hata kaynağı
- Sahiplik ve SELinux etiketine bağlı
- vs

**Ana mesaj:** Veriyi yedeklemek gerekirse image'ı değil, volume'daki veriyi yedeklersiniz.

::: notes
Süre: 4 dk.
İki kalıcılık yöntemi. Adlandırılmış volume'u Podman yönetir; rootless'ta ~/.local/share/containers/storage/volumes altında durur. Veritabanı verisi ve uygulamanın ürettiği dosyalar için uygundur; izinleri genelde sorunsuzdur.
Bind mount ana makinedeki sizin seçtiğiniz bir dizini container'a bağlar; dizin önceden var olmalıdır. Geliştirirken kaynak kodu veya yapılandırmayı vermek için iyidir. Ana makinedeki sahipliğe ve SELinux etiketine bağlı olduğu için sık hata kaynağıdır; sonraki slaytta göreceğiz.
Kaynak kısmında / veya ./ ile başlayan yol bind mount, düz bir ad volume demektir.
Not: Podman 6'da podman volume prune varsayılan olarak yalnızca adsız volume'ları siler; adlandırılmışlar için --all gerekir.
Soru: Bir web sitesinin HTML dosyalarını düzenlerken hangisini seçersiniz?
:::

## 26. Bind mount'ta Permission denied: SELinux
<!-- type: flow -->

*RHEL'de SELinux açıktır; çözüm onu kapatmak değil, bağlamayı etiketlemektir.*

- -v ~/m03/site:/srv/site
- 1 · Bind mount verilir
- Ev dizinindeki klasör container'a bağlanır.
- ls -Z ~/m03/site
- 2 · SELinux reddeder
- Dosya izinleri doğru olsa bile Permission denied.
- -v ~/m03/site:/srv/site:Z
- 3 · :Z ile yeniden etiket
- :Z yalnızca bu container; :z birden fazla container.

**Ana mesaj:** :Z yalnızca lab alt dizinlerine; /home, /etc, /usr ve ev dizininin tamamına asla.

::: notes
Süre: 3 dk.
RHEL'de SELinux açık ve container süreçleri yalnızca container için etiketlenmiş dosyalara erişebilir. Ev dizininizdeki bir klasörü bind mount ile verdiğinizde, dosya izinleri doğru olsa bile container içinde Permission denied alırsınız.
Çözüm bağlamanın sonuna :Z eklemek: Podman dizini uygun etiketle yeniden etiketler. :Z dizini yalnızca bu container için etiketler, :z birden fazla container paylaşabilsin diye.
Uyarı: :Z'yi sistem dizinlerine veya ev dizininin tamamına uygulamayın; etiketi değiştirir ve sistemi bozabilir. SELinux'u kapatmak çözüm değildir; M11'de doğru teşhisi göreceğiz.
macOS'ta :Z bazen lsetxattr operation not supported hatası verir; macOS dosyalarında SELinux etiketi yoktur, :Z'yi kaldırın. Windows'ta yol yazımı ve :Z davranışı doğrulanmalı.
Soru: Dosya izni 777 olsa bile SELinux erişimi engeller mi? Cevap: evet.
:::

## 27. LAB-03-03 — Port, Ortam Değişkeni ve Volume
<!-- type: lab -->

- LAB-03-03
- Port, Ortam Değişkeni ve Volume
- Süre
- 35 dk
- Ortam
- RHEL 10 · Podman machine
- Yetki
- Normal kullanıcı
- Tür
- Rehberli
- Bu labda
- Port yayımlama; ters sıranın sonucu
- -e ve --env-file ile farklı içerik
- Container dosya sistemi geçicidir
- Adlandırılmış volume: iki silme sonrası veri
- Bind mount ve SELinux (:Z)
- Hangisi ne zaman?
- Başarı ölçütü: curl, volume'daki iki satırı gösterir; printenv MESAJ ortam değişkenini döner.

**Ana mesaj:** curl, volume'daki iki satırı gösterir; printenv MESAJ ortam değişkenini döner.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-03-03-ports-env-volumes.md.
Adım 6'da macOS ve Windows farkları var: ev dizini altında çalışın, :Z hatası alırsanız kaldırın. Paylaşımlı makinede 8000 ve 8080-8082 portları çakışır.
Doğrulama bloğu container'ı yeniden kurarak yapılır, çünkü lab container'ları adım adım siler.
Soru: Adım 4'te silinen dosya neden Adım 5'te kaybolmuyor?
:::

## 28. Containerfile: image'ın tarifi
<!-- type: diagram -->

*Biçim Dockerfile ile aynıdır; Podman iki adı da tanır (önce Containerfile).*

- Containerfile · hello-web v1
- FROM registry.access.redhat.com/ubi10/ubi:10.3
- RUN dnf install -y procps-ng && dnf clean all
- WORKDIR /app
- COPY app.py /app/app.py
- RUN mkdir -p /app/data
- ENV GREETING="Merhaba" APP_VERSION="v1"
- EXPOSE 8080
- CMD ["python3", "/app/app.py"]
- Katman üretir
- FROM
- RUN
- COPY
- Yalnızca meta veri
- WORKDIR
- ENV
- EXPOSE
- USER
- CMD
- ENTRYPOINT
- LABEL
- ARG: yalnızca build sırasında geçerli
- podman build -t localhost/hello-web:v1 .
- Sondaki . build bağlamıdır: COPY yalnızca bu dizinden dosya alır.

**Ana mesaj:** Her RUN, COPY ve FROM bir katman üretir; diğer yönergeler yalnızca meta veridir.

::: notes
Süre: 5 dk.
Kendi uygulamanızın image'ını oluşturmak için bir Containerfile yazarsınız: taban image'dan başlayarak hangi adımlarla son image'a varılacağını anlatan tarif. Biçim Dockerfile ile aynı; podman build arka planda Buildah kütüphanesini kullanır.
Örnek, modülün lablarında paketleyeceğiniz küçük Python uygulaması hello-web: 8080'i dinler, GREETING ortam değişkenindeki metni ve bir ziyaret sayacını döndürür, /healthz adresinde ok yanıtı verir; M04'te sağlık kontrolü için kullanılacak.
Turkuaz satırlar katman üretir: FROM taban katmanları getirir, RUN ve COPY yeni katman ekler. Sarı satırlar yalnızca meta veri: WORKDIR, ENV, EXPOSE, USER, CMD, ENTRYPOINT, LABEL. ARG yalnızca build sırasında geçerli.
Debug araçları için kurulan procps-ng'nin gerçekten gerekli olup olmadığını LAB-03-06'da soracağız.
Soru: EXPOSE 8080 portu yayımlar mı? Cevap: hayır, yalnızca belgeler.
:::

## 29. podman build: bağlamdan image'a
<!-- type: diagram -->

- Containerfile
- + bağlam dizini (.)
- podman build
- -t ad:tag
- Katmanlar
- FROM · RUN · COPY
- Image
- hello-web:v1
- Container
- podman run
- COPY bağlamla sınırlı
- COPY ../baska/dosya çalışmaz; yalnızca bağlam dizininden alır.
- .containerignore
- .git, notlar, gizli dosyalar image'a girmesin; .gitignore benzeri.
- Çıktıyı okuyun
- Her adım bir katman; değişmeyenlerde "Using cache" görünür.

**Ana mesaj:** localhost/ öneki: image yerelde oluşturuldu, henüz hiçbir registry'de değil.

::: notes
Süre: 4 dk.
Akışı soldan sağa okuyun. Containerfile ve build bağlamı podman build'e girer. Sondaki nokta bağlam dizinidir: Podman bu dizindeki dosyaları build'e gönderir ve COPY yalnızca bu dizinin içinden dosya alabilir.
Build her yönergeyi bir katman olarak işler ve sonunda localhost/hello-web:v1 adıyla bir image çıkarır. -t image'a ad verir; -f ile farklı yerde bir Containerfile belirtilebilir. Sonra podman run ile container başlatırsınız.
Build bağlamında image'a girmemesi gereken dosyalar için .containerignore dosyası kullanılır, biçimi .gitignore'a benzer; yoksa .dockerignore da okunur. LAB-03-08'de kötü image'ın bir sorunu tam bu.
Soru: COPY ../baska/dosya . neden çalışmaz? Cevap: build bağlamının dışında.
:::

## 30. Sık değişen adım sona: önbellek sırası
<!-- type: diagram -->

*Bir adım değişince o adım ve sonraki bütün adımlar yeniden çalışır.*

- KÖTÜ SIRA
- FROM ubi
- cache
- COPY app.py
- değişti
- RUN dnf install ...
- her seferinde baştan
- Her kod değişikliğinde paket kurulumu: dakikalar
- İYİ SIRA
- Using cache
- yeniden çalışır
- Yalnızca COPY ve sonrası: saniyeler

**Ana mesaj:** Kurulum ve temizlik aynı RUN'da: ayrı satırda silinen dosya önceki katmanda kalır.

::: notes
Süre: 4 dk.
Podman her yönergenin sonucunu bir katman olarak saklar. Bir sonraki build'de bir yönerge ve ondan önceki hepsi değişmemişse katman önbellekten gelir; çıktıda Using cache yazar. Bir adım değiştiği anda o adım ve sonraki bütün adımlar yeniden çalışır.
Sol sütun kötü sıra: önce uygulama kodu kopyalanıyor, sonra paket kuruluyor. Kod her değiştiğinde COPY katmanı değişir ve altındaki paket kurulumu baştan çalışır, yani dakikalar.
Sağ sütun iyi sıra: seyrek değişen paket kurulumu başta, sık değişen kod sonda. Kod değişince yalnızca COPY ve sonrası çalışır.
İkinci kural: dnf install ve dnf clean all aynı RUN satırında olmalı; ayrı satırlarda silinen dosyalar önceki katmanda durmaya devam eder ve image küçülmez. LAB-03-04 Adım 7'de v2 build'inde RUN dnf install adımında Using cache göreceksiniz.
Soru: Container'a kodun yalnızca bir satırını değiştirdik; hangi katmanlar yeniden oluşur?
:::

## 31. CMD mi, ENTRYPOINT mi?
<!-- type: diagram -->

*ENTRYPOINT "her zaman bu program"; CMD "varsayılan budur ama değiştirilebilir".*

- YALNIZCA CMD
- CMD ["python3", "/app/app.py"]
- podman run IMAGE
- python3 /app/app.py
- run IMAGE python3 --version
- python3 --version (CMD ezilir)
- ENTRYPOINT + CMD
- ENTRYPOINT ["python3"] + CMD ["/app/app.py"]
- python3 python3 --version (hata)
- EXEC FORM · JSON
- PID 1 = uygulama; SIGTERM alır
- SHELL FORM
- CMD python3 /app/app.py
- PID 1 = /bin/sh -c; sinyal ulaşmayabilir

**Ana mesaj:** JSON (exec) biçimi: uygulama PID 1 olur ve SIGTERM'i alır.

::: notes
Süre: 4 dk.
Üstteki satır yalnızca CMD kullanıyor: podman run IMAGE komutsuz çalışınca CMD çalışır; sonuna komut yazarsanız CMD tamamen ezilir.
Alttaki satır ENTRYPOINT artı CMD: ENTRYPOINT sabit program, CMD ona varsayılan argüman. Siz komut yazarsanız argümanlar ENTRYPOINT'in sonuna eklenir; python3 python3 --version gibi bir hata çıkabilir.
Kural: "bu image her zaman şu programı çalıştırır" diyorsanız ENTRYPOINT; "varsayılan budur ama değiştirilebilir" diyorsanız CMD. Başlangıçta yalnızca CMD kullanmak hata ayıklamayı kolaylaştırır: podman run -it IMAGE bash ile içine bakabilirsiniz. ENTRYPOINT'i geçici değiştirmek için --entrypoint.
Önemli: CMD ["python3", "/app/app.py"] JSON biçimi komutu doğrudan çalıştırır; uygulama PID 1 olur ve podman stop'un SIGTERM'ini alır. CMD python3 /app/app.py shell formu /bin/sh -c içinde çalıştırır; PID 1 shell olur ve sinyaller uygulamaya ulaşmayabilir. Kötü challenge image'ında tam bu hata var.
Soru: Shell formunda podman stop neden 10 saniye bekler?
:::

## 32. LAB-03-04 — Containerfile ile Image Oluşturma
<!-- type: lab -->

- LAB-03-04
- Containerfile ile Image Oluşturma
- Süre
- 40 dk
- Ortam
- RHEL 10 · Podman machine
- Yetki
- Normal kullanıcı
- Tür
- Rehberli
- Bu labda
- Build bağlamı ve app.py (~/m03/hello-web)
- İlk Containerfile ve .containerignore
- podman build -t localhost/hello-web:v1
- Image'dan container; ENV ve komutu ezme
- Build bağlamı kontrolü; düzgün kapanma
- v2 build: önbellek (Using cache)
- Başarı ölçütü: localhost/hello-web:v1 ve v2 listelenir; curl / "Merhaba" ve "version: v2"; /healthz "ok (v2)".

**Ana mesaj:** localhost/hello-web:v1 ve v2 listelenir; curl / "Merhaba" ve "version: v2"; /healthz "ok (v2)".

::: notes
Süre: 40 dk lab.
Lab dosyası: labs/LAB-03-04-build-image-containerfile.md. Build sırasında internet (UBI paket deposu) gerekir.
Bu labın temizliği hello-web image'larını silmez: LAB-03-05, 06 ve 08 onları kullanır. Öğrencilere bunu özellikle söyleyin.
Adım 6'da SIGTERM davranışı: hello-web düzgün kapanır. Adım 7'de katman önbelleği: ikinci build'de dnf adımında Using cache aranır.
Soru: Build çıktısında hangi satır önbelleğin çalıştığını gösterir?
:::

## 33. tag, push, pull: yerel registry akışı
<!-- type: diagram -->

*Gönderme adresi image adından okunur: önce hedef registry adıyla etiketlenir.*

- localhost/hello-web:v2
- LAB-03-04'ten
- tag
- localhost:5050/hello-web:v2
- aynı IMAGE ID (kopya yok)
- push
- m03-registry
- ana makine :5050 → container :5000
- pull
- m03-from-registry
- registry'den çekilen image
- quay.io/KULLANICI/hello-web
- isteğe bağlı: tag + login + push
- push --tls-verify=false
(yalnızca lab registry'si)
- Registry HTTP konuşur, TLS yoktur: yalnızca kendi makinenizde. podman login → auth.json (base64): --password-stdin kullanın, iş bitince podman logout; dosyayı Git'e koymayın.

**Ana mesaj:** Kimlik bilgisi auth.json'a yazılır, şifrelenmez; parolayı komut satırına yazmayın.

::: notes
Süre: 4 dk.
Akış: kendi image'ınız localhost/hello-web:v2. podman push hedefi image adından okur, bu yüzden önce hedef registry'nin adıyla etiketlersiniz: localhost:5050/hello-web:v2. podman tag kopya oluşturmaz, aynı image'a ikinci bir ad verir; IMAGE ID aynı kalır.
Yerel registry CNCF Distribution image'ı ile bir container olarak çalışır: container içinde 5000, ana makinede 5050. Neden 5000 değil 5050: macOS'un yeni sürümlerinde 5000 portu AirPlay alıcısı tarafından kullanılabiliyor. Veriler m03-registry-data volume'unda durur.
İlk push bayraksız denendiğinde "server gave HTTP response to HTTPS client" hatası beklenir: Podman varsayılan olarak HTTPS konuşur, bizim registry HTTP. --tls-verify=false yalnızca bu lab registry'si için; gerçek bir registry'de TLS hatasının çözümü doğrulamayı kapatmak değil, sertifikayı düzeltmektir.
Geri çekip m03-from-registry olarak çalıştırınca döngü tamamlanır. quay.io bölümü isteğe bağlı ve ücretsiz hesap ister; koşulları doğrulanmalı. CAP-00 için quay.io önerilir.
Kimlik bilgisi: podman login başarılı olunca kullanıcı adı ve parola auth.json'a yazılır; Linux'ta varsayılan yer ${XDG_RUNTIME_DIR}/containers/auth.json. Şifrelenmez, base64 ile kodlanır. Parolayı -p ile yazmayın; shell geçmişine düşer. Mümkünse token veya robot hesabı kullanın.
Soru: auth.json dosyası bir Git reposuna girerse ne olur?
:::

## 34. LAB-03-05 — Image'ı Registry'ye Gönderme
<!-- type: lab -->

- LAB-03-05
- Image'ı Registry'ye Gönderme
- Süre
- 20 dk (+10 quay.io)
- Ortam
- RHEL 10 · Podman machine
- Yetki
- Normal kullanıcı
- Tür
- Rehberli
- Bu labda
- Yerel registry: ghcr.io/distribution/distribution:3.1.3
- hello-web:v2 hedef adla etiketlenir
- İlk push HTTPS hatası; sonra --tls-verify=false
- Yerel kopya silinir; registry'den geri çekilir
- İsteğe bağlı: quay.io, --password-stdin ile giriş
- Başarı ölçütü: Registry tag listesi {"name":"hello-web","tags":["v2"]}; m03-from-registry Up; /healthz "ok (v2)".

**Ana mesaj:** Registry tag listesi {"name":"hello-web","tags":["v2"]}; m03-from-registry Up; /healthz "ok (v2)".

::: notes
Süre: 20 dk lab (quay.io bölümü +10 dk, isteğe bağlı).
Lab dosyası: labs/LAB-03-05-push-to-registry.md. Ön koşul: LAB-03-04 tamamlandı ve localhost/hello-web:v2 yerelde.
Paylaşımlı makinede 5050 portu çakışır. Registry image'ının ilk indirilmesi küçük ama boyutu doğrulanmalı. macOS'ta push Podman machine içinde çalışır; localhost:5050'nin VM içinde de çözüldüğü doğrulanmalı.
Eğitmen notu: quay.io bölümünde öğrencilerin parolayı ekrana veya shell geçmişine düşürmediğini kontrol edin; --password-stdin ve read -rs yöntemini gösterin.
Soru: İlk push neden hata verdi ve bunu çözmenin yanlış yolu nedir?
:::

## 35. Rootless Podman ile USER aynı şey değildir
<!-- type: compare -->

*En sık karıştırılan ikili: biri ana makineyi, diğeri container'ın içini ilgilendirir.*

- (a) ROOTLESS PODMAN
- Soru
- Podman'ı ve container'ları ana makinede kim çalıştırıyor?
- Nasıl belirlenir
- Podman'ı sudo'suz çalıştırmak
- Neyi korur
- Ana makineyi: kaçan saldırgan yalnızca sizin yetkilerinize sahip olur
- (b) IMAGE İÇİNDE USER
- Container içindeki süreç hangi UID ile çalışıyor?
- Containerfile'da USER veya podman run --user
- Container'ı; OpenShift rastgele UID kullanır
- ≠

**Ana mesaj:** İkisi de gerekli: rootless ana makineyi, USER container'ın içini korur.

::: notes
Süre: 4 dk.
Bu bölümde birbirine çok karıştırılan iki ayrı kavram var. Soldaki rootless Podman: Podman'ı ve container'ları ana makinede kim çalıştırıyor? Podman'ı sudo'suz çalıştırdığınızda rootless'sınız. Container'dan kaçan bir saldırgan yalnızca sizin yetkilerinize sahip olur.
Sağdaki image içindeki kullanıcı: container içindeki süreç hangi UID ile çalışıyor? Containerfile'daki USER veya podman run --user belirler. Rootless'ta container içindeki root ana makinede yetkisizdir; yine de uygulamanın container içinde root çalışması iyi bir uygulama değildir, çünkü uygulamadaki bir açık container içindeki her dosyayı değiştirmeye izin verir.
OpenShift karşılığı: ilki node'da CRI-O ve güvenlik politikaları, M09 ve M33; ikincisi rastgele UID, birazdan göreceğiz.
Soru: Rootless Podman kullanıyorsam image içinde USER yazmama gerek var mı? Cevap: yine de var.
:::

## 36. Rootless: container UID'leri ana makinede eşlenir
<!-- type: diagram -->

*Container içindeki root, ana makinede sizin kendi UID'nizdir; yetkili değildir.*

- Container içi UID
- Ana makine UID (ogrenci = 1000)
- 0 (root)
- sizin UID'niz: 1000
- 1 … 65536
- 524288 … 589823 (/etc/subuid)
- kullanıcı namespace'i
- bash
- podman unshare cat \
-         /proc/self/uid_map
- 0   1000      1       # örnek
- 1   524288    65536   # beklenen biçim
- podman run --rm IMAGE id
- uid=0(root) ...      # örnek
- id container içinde uid=0(root) yazsa da süreç ana makinede sizin kullanıcınızla çalışır (LAB-03-06 Adım 1).

**Ana mesaj:** Eşleme /etc/subuid ve /etc/subgid satırlarından gelir; satır yoksa image çekilemez.

::: notes
Süre: 5 dk.
Rootless çalışmanın anahtarı kullanıcı namespace'i: container içindeki UID'ler ana makinedeki başka UID'lere eşlenir. Diyagramda ogrenci kullanıcısı UID 1000.
Container içinde 0, yani root, ana makinede sizin 1000 UID'nize eşlenir. Container içindeki 1'den 65536'ya kadar UID'ler ana makinede /etc/subuid'de tanımlı alt aralığa, örnekte 524288'den 589823'e eşlenir. Bu yüzden container içinde id komutu uid=0(root) yazsa da süreç ana makinede sizin kullanıcınızla çalışır ve sizin yapamadığınız hiçbir şeyi yapamaz.
Sağdaki terminal: podman unshare cat /proc/self/uid_map eşlemeyi gösterir. Çıktı satırları örnektir ve eşlemenin beklenen biçimini yansıtır; kendi aralığınız farklı olabilir.
/etc/subuid boşsa image çekerken "potentially insufficient UIDs or GIDs" hatası gelir; ön kontroldeki düzeltmeyi hatırlayın.
Soru: Container içindeki root ana makinede neden tehlikeli değil?
:::

## 37. Rootless'ın dört pratik sonucu
<!-- type: cards -->

*Hata metninin tam hali sürüme göre değişir (doğrulanmalı).*

- Kullanıcıya özel depo
- ~/.local/share/containers/storage; sudo podman başka listedir.
- 1024 altı port yok
- -p 80:8080 hata verir (pasta: Failed to bind port 80). Yüksek port kullanın.
- Ağ: pasta
- Varsayılan rootless ağ; slirp4netns Podman 6'da kaldırıldı.
- Oturuma bağlı
- SSH kapanınca ne olacağı systemd ayarına bağlı (linger, M11).

**Ana mesaj:** "Image'ım kayboldu" çoğunlukla bir kez sudo podman, bir kez podman çalıştırmaktır.

::: notes
Süre: 3 dk.
Rootless çalışmanın dört pratik sonucu. Birincisi image'lar ve container'lar kullanıcıya özel: rootless image'lar ~/.local/share/containers/storage altında; sudo podman images başka, root'un listesini gösterir. "Image'ım kayboldu" diyen öğrencilerin çoğu bir kez sudo podman, bir kez podman çalıştırmıştır.
İkincisi Linux'ta normal kullanıcılar 1024 altı portu dinleyemez; -p 80:8080 rootless'ta hata verir. Varsayılan ağ kipinde portu pasta açar ve hata "pasta failed ... Failed to bind port 80 (Permission denied)" benzeridir; kullanıcı tanımlı köprü ağında rootlessport cannot expose privileged port hatası gelir. Tam metin doğrulanmalı. Çözüm yüksek port; sistem genelinde ayarı değiştirmeyeceğiz.
Üçüncüsü ağ: varsayılan rootless ağ aracı pasta; eski slirp4netns desteği Podman 6'da kaldırıldı.
Dördüncüsü kalıcılık: rootless container'lar oturumunuza bağlı süreçler; SSH oturumu kapanınca çalışıp çalışmaması systemd oturum ayarlarına, loginctl enable-linger'a bağlı; ayrıntısı M11.
Soru: Rootless'ta -p 80:8080 hata verir; OpenShift'te dışarıya 80 ve 443'ü kim sunar? Cevap: Route, M06.
:::

## 38. OpenShift'te Permission denied: rastgele UID, root grubu
<!-- type: diagram -->

*OpenShift, image'daki USER'ı değil, projeye ayrılmış aralıktan rastgele bir UID kullanır.*

- Container süreci
- rastgele UID · GID 0 (root grubu)
- yazmak ister
- drwxr-xr-x  root  root  /app/data
- Sahip değil; grupta ama grup hakkı r-x: PermissionError → CrashLoopBackOff
- RUN chgrp -R 0 /app && chmod -R g=u /app
- drwxrwxr-x  root  root  /app/data   # örnek
- Grup yazabilir; USER 1001 ile birlikte uygulama çalışır.
- Yerelde taklit
- podman run --user 12345:0
- 12345: image'da tanımsız, aralık içinde bir UID. 1000680000 rootless'ta kullanılamaz.

**Ana mesaj:** Kalıcı çözüm image'dadır: yazılan dizin root grubuna verilir, gruba sahiple aynı hak tanınır.

::: notes
Süre: 5 dk.
OpenShift varsayılan güvenlik ayarlarıyla, restricted-v2 SCC, M09, container'ı image'daki USER ile değil projeye ayrılmış aralıktan rastgele bir UID ile çalıştırır; örneğin 1000680000. Bu UID image'ın /etc/passwd dosyasında yoktur; CRI-O başlarken ona bir satır ekler. Kullanıcı root grubunun, GID 0, üyesidir.
Üst kutuda image root varsayıyor: /app/data root'a ait ve grubun yazma hakkı yok. Süreç sahip değil, grupta ama r-x: PermissionError. Pod CrashLoopBackOff'a düşer.
Doğru çözüm image hazırlanırken: uygulamanın yazdığı dizinleri root grubuna verip gruba sahiple aynı hakları tanımak, chgrp -R 0 ve chmod -R g=u. Hangi UID ile çalışırsa çalışsın root grubunun üyesi olarak yazabilir. Alt kutudaki ls çıktısı örnektir.
Yerelde taklit: podman run --user 12345:0. Rootless Podman'da yalnızca kullanıcı namespace'inde eşlenmiş UID'ler kullanılabilir; 1000680000 gibi aralık dışı bir UID ile başlatılamaz. Aralık içinde image'da tanımlı olmayan herhangi bir UID yeter.
Neden image'lar 8080 dinler: root olmayan süreçler 1024 altını dinleyemez; dışarıya 80 ve 443 olarak sunmak Route'un işi, M06. Red Hat'in belgesi bu kuralı "rastgele kullanıcı kimliklerini destekleme" başlığında anlatır.
Soru: Image USER 1001 diyor ve dizin yalnızca 1001'e açık; OpenShift'te neden yine çöker?
:::

## 39. Taban image seçimi: UBI 10 ailesi
<!-- type: diagram -->

*Boyutlar amd64 10.3 katmanlarından okundu (2026-12-07); podman images biraz farklı gösterir.*

- ubi
- bash, dnf, python3 (3.12), curl, vi
- ~220 MB
- ubi-minimal
- bash, curl · microdnf · Python yok
- ~88 MB
- ubi-micro
- bash, temel komutlar · paket yöneticisi yok
- ~24 MB
- httpd-24
- Apache HTTP Server · USER 1001 · port 8080
- ~285 MB
- UBI hesapsız çekilir ve kendi image'ınızın tabanı olarak dağıtılabilir.

UBI deposu RHEL paketlerinin bir alt kümesidir; abonelik gerektirmez.

Dördü de amd64 ve arm64 için yayımlanır.

**Ana mesaj:** Gerekmeyen her paket, bir gün güvenlik açığı çıkabilecek yazılımdır: küçük taban seçin.

::: notes
Süre: 4 dk.
UBI, Universal Base Image: RHEL paketlerinden oluşan, Red Hat hesabı olmadan çekilebilen ve kendi image'ınızın tabanı olarak serbestçe dağıtılabilen image ailesi. Dört image: ubi standart, yaklaşık 220 MB; bash, dnf, python3 3.12, curl ve vi içerir. ubi-minimal yaklaşık 88 MB; bash ve curl, paket yöneticisi microdnf, Python yok. ubi-micro yaklaşık 24 MB; paket yöneticisi bile yok. httpd-24 yaklaşık 285 MB; Apache, USER 1001 ve 8080 portu, yani OpenShift kurallarına göre hazırlanmış örnek.
Boyutlar registry'deki 10.3 image'larının katmanlarından okundu, yalnızca amd64; podman images'ın göstereceği boyut biraz farklı olabilir.
UBI deposu RHEL paketlerinin alt kümesidir; yalnızca UBI depolarından kurulan paketlerle oluşturulan image serbestçe dağıtılabilir. GCP PAYG makinesinde build sırasında yalnızca UBI depolarının kullanılması beklenir; doğrulanmalı.
Soru: Python uygulaması için hangi tabanı seçerdiniz ve neden?
:::

## 40. Üç aşamalı ubi-micro build: rpmdb korunur
<!-- type: diagram -->

*Build araçları son image'a girmez; yalnızca COPY --from ile alınan dosyalar girer.*

- 1 · micro
- ubi-micro:10.3 AS micro
- COPY --from=micro
/ /rootfs/
- 2 · build
- ubi:10.3 · dnf --installroot=/rootfs python3
- COPY --from=build
/rootfs/ /
- 3 · son image
- ubi-micro:10.3 + /rootfs
- Boş dizine kurulsaydı
- Yeni rpmdb ubi-micro'nunkini ezer; paketler dururken veritabanı yalnızca sonradan kurulanları bilir, tarayıcılar görmez.
- ubi-micro kopyasına kurunca
- dnf mevcut paketleri tanır, yalnızca eksikleri ekler; /usr/lib/sysimage/rpm/rpmdb.sqlite eksiksiz kalır.
- Tam hali LAB-03-06'da; gerçek ortamda henüz build edilmedi (doğrulanmalı)

**Ana mesaj:** Sonuç: daha küçük image ve paket yöneticisi olmadığı için daha küçük saldırı yüzeyi.

::: notes
Süre: 5 dk.
Bir uygulamayı oluşturmak için gereken araçlar, derleyici ve paket yöneticisi, onu çalıştırmak için gerekmez. Çok aşamalı build bu iki işi ayırır.
Aşama 1: ubi-micro yalnızca bir ad, micro. Aşama 2: dnf'i olan tam ubi image'ı; ubi-micro'nun dosya sistemi buraya /rootfs olarak kopyalanır ve dnf --installroot=/rootfs ile python3 bu dizine kurulur. Aşama 3: yine ubi-micro'dan başlar ve hazırlanan dosya sistemini üstüne kopyalar. İkinci aşamadaki dnf ve build araçları son image'a girmez.
Neden boş bir dizine değil de ubi-micro'nun kopyasına? Her RHEL tabanlı image'da paketlerin listesini tutan bir RPM veritabanı var. Boş dizine kurup sonucu ubi-micro'nun üstüne kopyalasaydınız yeni veritabanı eskisinin üzerine yazılırdı: ubi-micro'dan gelen paketler dururken veritabanı onları bilmez ve güvenlik tarayıcıları, M33, göremez. Kopyaya kurunca dnf mevcut paketleri tanır.
Red Hat'in RHEL 10 belgesindeki "Using the UBI micro images" yöntemini izler. Red Hat örneğinde son aşama FROM micro yazılır; biz tam adı yazıyoruz çünkü LAB-03-08'deki kontrol her FROM satırında sürüm tag'i arar. Gerçek ortamda henüz build edilmedi: doğrulanmalı.
Soru: Son image'da dnf neden olmaması iyidir?
:::

## 41. Silinen sır silinmez: katmanlar okunabilir
<!-- type: diagram -->

*Ayrı satırda silinen dosya önceki katmanda durmaya devam eder.*

- RUN rm parola.txt
- dosya bu katmanda görünmez
- COPY parola.txt
- dosya BU KATMANDA durur
- FROM taban image
- salt okunur
- katman dışa aktarılır
- Herkes parola.txt'yi okur
- katmanı dışa aktaran her kullanıcı
- ENV DB_PASSWORD=...
- podman inspect ve podman history çıktısında görünür
- Doğru yol: sırrı çalışırken verin (podman secret, OpenShift Secret).

**Ana mesaj:** Sır image'a bir kez girdiyse o image'ı yayımlanmış sayın ve sırrı değiştirin.

::: notes
Süre: 3 dk.
Containerfile'da COPY parola.txt yazıp sonraki satırda RUN rm parola.txt yazarsanız dosya önceki katmanda durmaya devam eder. Katmanı dışa aktaran herkes okuyabilir.
ENV DB_PASSWORD=... ise doğrudan podman inspect ve podman history çıktısında görünür. Image bir registry'ye gidince herkes görür.
Sır image'a bir kez girdiyse o image'ı yayımlanmış sayın ve sırrı değiştirin. Doğru yol sırrı çalışırken vermek: Podman'da podman secret, OpenShift'te Secret kaynağı. LAB-03-08'de kötü image'da bu hatayı bulacaksınız; oradaki parola ve anahtar sahtedir.
Soru: Katmanları görmek için hangi komutu kullanırdınız? Cevap: podman history --no-trunc.
:::

## 42. Image kontrol listesi: sekiz kural
<!-- type: cards -->

- Küçük taban
- ubi-minimal, ubi-micro, çok aşamalı.
- Az paket
- vim, gcc, git: saldırı yüzeyi.
- Kur + temizle
- Aynı RUN: install && clean all.
- Sır gömme
- podman secret, OpenShift Secret.
- USER root değil
- USER 1001; chgrp 0, chmod g=u.
- Güvenilir kaynak
- Resmî yayımcı, Ecosystem Catalog.
- Tag sabit
- FROM ...:10.3; katı: digest.
- Ignore dosyası
- .git ve notlar image dışı.

**Ana mesaj:** Tarama araçları (Advanced Cluster Security vb.) M33'te; burada temel alışkanlıklar.

::: notes
Süre: 4 dk.
Image'ın her baytı indirilir, saklanır ve taranır; her paket bir gün güvenlik açığı çıkabilecek yazılımdır. Sekiz kural.
Küçük taban: ubi-minimal, ubi-micro, çok aşamalı build. Gereksiz paket kurmama: "belki lazım olur" diye kurulan vim, gcc, git saldırı yüzeyidir; hata ayıklama araçlarını image'a değil, gerektiğinde geçici bir container'a koyun. Kurulum ve temizlik aynı RUN'da. Sırları gömmeme. Root olmayan kullanıcı. Güvenilir kaynak. Tag sabitleme. .containerignore.
Bu liste LAB-03-08 challenge'ının kontrol listesinin ders notu karşılığıdır.
Soru: Bu sekiz kuralın hangisini bugün kendi projenizde ihlal ediyorsunuz?
:::

## 43. LAB-03-06 — Rootless, Root Olmayan Kullanıcı ve Küçük Image
<!-- type: lab -->

- LAB-03-06
- Rootless, Root Olmayan Kullanıcı ve Küçük Image
- Süre
- 25 dk
- Ortam
- RHEL 10 · Podman machine
- Yetki
- Normal kullanıcı
- Tür
- Rehberli
- Bu labda
- Rootless gözlemi: container'daki root kimdir?
- v1'i --user 12345:0 ile çalıştırıp hatayı üretme
- 1024 altı port: rootless hatası
- Çok aşamalı, USER tanımlı Containerfile.v3
- v3'ü normal ve rastgele UID ile çalıştırma
- Boyut ve içerik karşılaştırması
- Başarı ölçütü: m03-v3 UID 1001, rastgele UID 12345; curl 200; v3 boyutu v1'den küçük.

**Ana mesaj:** m03-v3 UID 1001, rastgele UID 12345; curl 200; v3 boyutu v1'den küçük.

::: notes
Süre: 25 dk lab.
Lab dosyası: labs/LAB-03-06-rootless-nonroot-slim-image.md. Build sırasında internet erişimi gerekir. Önkoşul: LAB-03-04 tamamlandı.
Adım 3'te macOS'ta Podman machine ile 1024 altı port davranışı farklı olabilir; doğrulanmalı. Adım 4'teki çok aşamalı build gerçek ortamda henüz çalıştırılmadı; öğrencilerden geri bildirim isteyin.
Bu lab tek başına bir senaryo: OpenShift'te CrashLoopBackOff'a yol açan hatayı yerelde üretip düzeltiyorsunuz.
Soru: v3 neden v1'den küçük ve bu neden güvenlik açısından da iyi?
:::

## 44. Pod: ortak ağ namespace'i, tek IP
<!-- type: diagram -->

*Sıkı bağlı container'lar aynı ağ namespace'ini paylaşan bir grup olarak çalışır.*

- curl 127.0.0.1:8080
- ana makine
- -p 8080:8080
- Pod: m03-pod · ortak ağ namespace'i · tek IP · tek localhost
- infra container
- namespace'leri tutar; iş yapmaz
- web
- httpd :8080
- client
- curl localhost:8080
- localhost
- Ağ paylaşılır
- Aynı IP ve localhost; iki container aynı portu dinleyemez.
- Dosya sistemi ayrı
- Her container'ın kendi image'ı; paylaşım için volume.
- Infra = pause
- Kubernetes'teki karşılığı "pause" container'ı.

**Ana mesaj:** Ad Kubernetes'ten gelir ve anlamı aynıdır: en küçük çalıştırma birimi.

::: notes
Süre: 5 dk.
Bazen iki container birbirine çok sıkı bağlıdır: bir web uygulaması ve logları toplayan yardımcı süreç, ya da uygulama ve önündeki küçük bir vekil. Onları ağ üzerinden konuşturmak yerine aynı ağ namespace'ini paylaşan bir grup olarak çalıştırabilirsiniz: Pod.
Pod içindeki container'lar aynı IP'yi ve aynı localhost'u paylaşır; client container'ı localhost:8080 ile web'e ulaşır. Bu yüzden iki container aynı portu dinleyemez. Port yayımlama container'a değil Pod'a yapılır: podman pod create -p.
Podman her Pod için küçük bir infra container başlatır; namespace'leri o tutar ve diğerleri ona katılır. Kubernetes'teki karşılığı pause container'ı. Dosya sistemleri paylaşılmaz.
Komutlar: podman pod create --name m03-pod -p 8080:8080; podman run -d --pod m03-pod; podman pod ps; podman ps -a --pod.
Soru: Pod'da web ve client aynı portu dinleyebilir mi? Cevap: hayır, tek ağ namespace'i.
:::

## 45. Pod'dan Kubernetes YAML'ına ve geri
<!-- type: diagram -->

*Bildirimsel yaklaşımın ilk örneği: "şu komutları çalıştır" yerine "istediğim durum budur".*

- Pod: m03-pod
- çalışan 2 container + infra
- podman kube generate m03-pod
-f m03-pod.yaml
- m03-pod.yaml
- Kubernetes YAML
- podman kube play m03-pod.yaml
silmek: podman kube down m03-pod.yaml
- Pod yeniden oluşur
- aynı dosyadan
- m03-pod.yaml · örnek, kısaltılmış
- apiVersion: v1
- kind: Pod
- metadata:
-   name: m03-pod
- spec:
-   containers:
-   - name: ...   # web
-   - name: ...   # client
- Infra container YAML'da yer almaz. Eski ad: podman generate kube; güncel belgelerde podman kube generate.

**Ana mesaj:** M04'te bu dosyayı okumayı ve yazmayı öğreneceksiniz; Kubernetes aynı yöntemi kullanır.

::: notes
Süre: 4 dk.
Podman çalışan bir Pod'un Kubernetes YAML tanımını üretebilir: podman kube generate m03-pod -f m03-pod.yaml. Çıkan dosyada apiVersion: v1, kind: Pod ve spec.containers altında iki container görürsünüz; infra container YAML'da yer almaz. Sağdaki pencere örnektir ve kısaltılmıştır.
Bu, Kubernetes'in bildirimsel çalışma biçiminin ilk örneği: komut dizisi yerine istediğim durumu tarif eden bir dosya. Podman aynı dosyadan Pod'u yeniden oluşturur: podman kube play m03-pod.yaml; silmek için podman kube down.
Not: eski Podman sürümlerinde komut podman generate kube biçimindeydi; güncel belgelerde podman kube generate kullanılır, eski biçim hâlâ alt komut olarak listelenir. Bu kurs yeni biçimi kullanır.
Otomasyon bağlantısı: "önce elle, sonra otomasyon". Elle yazdığınız Containerfile M28'de CI/CD hattında aynı kalacak; build ve push adımları orada otomatikleşecek.
Soru: YAML dosyası komut listesinden neden daha iyi bir tarif olabilir?
:::

## 46. Docker ve Podman: komutlar aynı, mimari farklı
<!-- type: diagram -->

- Docker Engine
- Podman
- Mimari
- istemci + root yetkili dockerd servisi
- daemon yok; conmon + crun
- Rootless
- destekler; varsayılan root daemon
- varsayılan olarak rootless
- Komutlar
- docker run · build · ps
- aynı; alias docker=podman çoğu işte çalışır
- Tarif dosyası
- Dockerfile
- Containerfile veya Dockerfile
- Pod
- yok
- var; Kubernetes YAML üretir ve oynatır
- RHEL'de
- Red Hat dağıtmaz
- RHEL ile gelir, Red Hat destekler

**Ana mesaj:** Image biçimi aynı (OCI): Podman'la oluşturduğunuz image Docker'da da çalışır.

::: notes
Süre: 4 dk.
Mimari fark: Docker bir istemci ve root yetkili arka plan servisi, dockerd, kullanır; Podman'da daemon yok, her podman komutu container'ı doğrudan başlatır; conmon ve crun devreye girer. Docker rootless'ı destekler ama varsayılan kurulum root daemon'dur; Podman varsayılan olarak rootless.
Komutlar büyük ölçüde aynı; alias docker=podman çoğu durumda çalışır. Dockerfile ve Containerfile aynı biçim. Pod Docker'da yok, Podman'da var ve Kubernetes YAML üretip oynatır. RHEL'de Podman gelir ve Red Hat tarafından desteklenir; Docker dağıtılmaz.
Compose: Docker Compose birden fazla container'ı bir YAML ile tanımlar; podman compose harici bir sağlayıcıyı çağırır. Bu kursta Compose kullanılmaz; çok container'lı uygulamalar Kubernetes YAML'ı ile tanımlanacak, M04.
Lisans notu: bazı container araçlarının masaüstü sürümleri kurum büyüklüğüne göre ticari lisansa tabi olabilir; iş bilgisayarına kurmadan önce kurumunuzun yazılım kurallarını kontrol edin. Podman ve Podman Desktop açık kaynaktır.
Soru: alias docker=podman her durumda yeterli mi? Neden doğrulanmadı diyoruz?
:::

## 47. LAB-03-07 — podman pod ve Kubernetes YAML'ına İlk Bakış
<!-- type: lab -->

- LAB-03-07
- podman pod ve Kubernetes YAML'ına İlk Bakış
- Süre
- 20 dk
- Ortam
- RHEL 10 · Podman machine
- Yetki
- Normal kullanıcı
- Tür
- Rehberli
- Bu labda
- Pod oluşturma; container'ı Pod'a katma
- İkinci container localhost ile erişir
- Neler paylaşılır, neler paylaşılmaz?
- podman kube generate: YAML'ı okuma
- podman kube play ile yeniden oluşturma
- Başarı ölçütü: Probe logu healthz: 200; YAML apiVersion: v1 ve kind: Pod; container sayısı 2.

**Ana mesaj:** Probe logu healthz: 200; YAML apiVersion: v1 ve kind: Pod; container sayısı 2.

::: notes
Süre: 20 dk lab.
Lab dosyası: labs/LAB-03-07-podman-pod-to-kube-yaml.md. M04'teki Kubernetes'e köprü.
Paylaşımlı makinede 8080 portu çakışır. Doğrulama bloğu Pod'u kube play ile yeniden oluşturarak yapılır, çünkü Adım 6'dan sonra Pod silinmiştir.
Eğitmen notu: YAML'daki container sayısının 2 çıkması, infra container'ın YAML'da olmadığını gösterir; öğrencilerden bunu açıklamalarını isteyin.
Soru: Pod'daki iki container neden aynı portu dinleyemez?
:::

## 48. "Container çalışmıyor": altı adımlı teşhis
<!-- type: chevrons -->

*Sırayı atlamayın: önce durum, sonra log, sonra çıkış kodu.*

- Durum ne?
- podman ps -a --filter name=AD
- Süreç ne dedi?
- podman logs AD: ilk hata satırı
- Çıkış kodu
- inspect ExitCode
- Komut, kullanıcı
- inspect Cmd, User
- İçine bakın
- exec -it AD bash
- Ağ mı?
- podman port; ss -tlnp
- 0 · bitti
- 1 · hata
- 125 · Podman
- 126 · çalışmadı
- 127 · komut yok
- 137 · SIGKILL

**Ana mesaj:** Uygulama 127.0.0.1 yerine 0.0.0.0 dinlemelidir; aksi halde -p çalışmaz.

::: notes
Süre: 4 dk.
Altı adımlı teşhis akışı; ders notunun 11. bölümü. Bir: durum ne, Up, Exited (N) veya Created. İki: ana süreç ne dedi, podman logs; son satırlar değil ilk hata satırı çoğu zaman köke yakındır. Üç: çıkış kodu; 0 işi bitti, 1 uygulama hatası, 125 Podman oluşturamadı, 126 çalıştırılamadı, 127 bulunamadı, 137 SIGKILL.
Dört: hangi komutla ve hangi kullanıcıyla başladı. Beş: içine bakmak; çalışıyorsa exec, çıkıyorsa aynı image'ı shell ile başlatın: podman run --rm -it --entrypoint bash IMAGE. Altı: ağ; podman port, ana makinede ss -tlnp ve uygulamanın hangi adreste dinlediği.
Bu akış OpenShift'te oc logs ve oc describe ile aynı mantıkta işleyecek.
Soru: Container çalışıyor ama curl cevap vermiyor; hangi adımdan başlarsınız?
:::

## 49. Sık hatalar: belirti, neden, çözüm
<!-- type: table -->

- Belirti
- Neden
- Çözüm
- bind: address already in use
- Port başka süreçte
- Diğerini durdurun veya -p 8081:8080
- container name ... already in use
- Aynı adlı durmuş container
- podman rm AD veya podman start AD
- Hemen Exited (0)
- Ana süreç işini bitirdi
- Uzun süren süreç veya -it
- short-name did not resolve
- Kısa image adı
- Tam ad: registry.access.redhat.com/ubi10/ubi:10.3
- Bind mount: Permission denied
- SELinux etiketi
- :Z (yalnızca lab dizinine)
- Failed to bind port 80
- Rootless 1024 altı port
- Yüksek port: -p 8080:...
- Cannot connect to Podman
- Podman machine kapalı
- podman machine start
- insufficient UIDs or GIDs
- /etc/subuid girişi yok
- usermod --add-subuids; OS Login: elle (doğrulanmalı)
- HTTP response to HTTPS client
- Yerel registry HTTP
- --tls-verify=false (yalnızca lab)

**Ana mesaj:** Tam tablo ders notunun 11. bölümünde; "doğrulanmalı" maddeler ilk çalıştırmada denenir.

::: notes
Süre: 4 dk.
Dokuz sık hata. Tabloyu ezberletmeyin; öğrenciler lablarda zaten çoğuyla karşılaşacak.
Dikkat çekilecekler: address already in use, paylaşımlı makinede port çakışması; hemen Exited (0) hata değil; short-name hatası tam adla çözülür; bind mount Permission denied SELinux demek, :Z çözer; 1024 altı port rootless'ta yok; Cannot connect to Podman macOS ve Windows'ta makinenin kapalı olduğunu söyler.
insufficient UIDs or GIDs: yerel kullanıcı için usermod --add-subuids ve --add-subgids, sonra podman system migrate. GCP OS Login kullanıcısında usermod başarısız olur, çünkü kullanıcı /etc/passwd'de değildir; çakışmayan bir aralığı elle eklemek gerekir, bu OS Login'de doğrulanmalı.
Soru: Aynı adlı container hatasında podman rm mi yoksa podman start mı seçersiniz ve neden?
:::

## 50. Docker'da çalışan uygulama OpenShift'te CrashLoopBackOff
<!-- type: flow -->

*Kök neden: image /app/data'yı yalnızca root'a açmış; OpenShift rastgele UID kullanıyor.*

- 1 · Belirti
- Pod açılıp birkaç saniye sonra kapanıyor.
- 2 · Log
- İzin hatası: /app/data yolu.
- --user 12345:0
- 3 · Yerelde üret
- Aynı hata yerelde de çıkıyor.
- image inspect
- 4 · İncele
- User boş; /app/data root:root.
- chgrp -R 0 /app
- 5 · Düzelt
- chgrp 0, chmod g=u ve USER 1001.

**Ana mesaj:** Yanlış çözümler: chmod 777, anyuid ile root çalıştırmak, "bizde çalışıyor" deyip Docker'a dönmek.

::: notes
Süre: 5 dk.
Durum: bir ekip kendi bilgisayarlarında Docker ile sorunsuz çalışan bir web uygulamasını OpenShift'e taşıdı; image Docker Hub'daki bir topluluk image'ını taban alıyor. Pod başlıyor, birkaç saniye sonra kapanıyor, durum CrashLoopBackOff. Ekip "OpenShift'te bir sorun var" diyor.
Bu modülle yaklaşım: bir, loga bakarsınız; PermissionError ve visits.txt yolu bir dosya izni sorunu. İki, yerelde yeniden üretirsiniz: podman run --rm --user 12345:0 -p 8080:8080 ve aynı hata çıkar; artık sorun OpenShift'te değil, image'da. Üç, image'ı incelersiniz: Config.User boş, yani root varsayıyor; ls -ld /app/data dizinin root'a ait olduğunu ve grubun yazma hakkı olmadığını gösterir. Dört, kök neden tek cümle. Beş, doğru çözüm: Containerfile'a chgrp -R 0 ve chmod -R g=u ile USER 1001 eklemek, mümkünse tabanı Red Hat UBI ile değiştirmek, düzeltilmiş image'ı --user 12345:0 ile test edip göndermek.
Yanlış çözümler: chmod 777, container'ı root çalıştırmak için OpenShift'te güvenlik kısıtlarını gevşetmek, anyuid, ve Docker'a dönmek. OpenShift tarafının karşılığını M07 ve M08'de göreceksiniz.
Soru: Kök nedeni tek cümlede kim söyleyebilir?
:::

## 51. LAB-03-08 — Challenge: Bozuk ve Şişkin Image'ı Onarın
<!-- type: lab -->

- LAB-03-08
- Challenge: Bozuk ve Şişkin Image'ı Onarın
- Süre
- 20 dk
- Ortam
- RHEL 10 · Podman machine
- Yetki
- Normal kullanıcı
- Tür
- Challenge
- Bu labda
- Kurulum: kötü image'ı build edin (bad)
- İnceleyin: history, image inspect, run --user
- Aynı Containerfile'ı düzeltin: m03-challenge:fixed
- scripts/m03/check-image.sh ile K1–K6'yı doğrulayın
- RAPOR.md: her sorun, tek cümle gerekçe
- Başarı ölçütü: check-image.sh bütün ölçütler için TAMAM yazar; chmod 777 ve root çalıştırma kabul edilmez.

**Ana mesaj:** check-image.sh bütün ölçütler için TAMAM yazar; chmod 777 ve root çalıştırma kabul edilmez.

::: notes
Süre: 20 dk lab (kurulum 3, inceleme ve düzeltme 13, rapor 2, temizlik 2).
Lab dosyası: labs/LAB-03-08-harden-image-challenge.md. Önkoşul: LAB-03-04 ve LAB-03-06 tamamlandı.
Bu bir challenge; adım adım çözüm verilmez. Yalnızca kontrol listesi, yöntem ve kademeli ipuçları var; ipuçlarına bakmadan önce en az beş dakika kendi başlarına denesinler. Kötü image'ın build'i gereksiz paketler kurduğu için birkaç dakika sürer; bekleme sırasında incelemeye başlayabilirler.
Kontrol bloğu ya da scripts/m03/check-image.sh her ölçüt için TAMAM veya EKSIK yazar. Kural: chmod 777, container'ı root çalıştırmaya zorlamak veya kontrolleri değiştirmek kabul edilmez.
Soru: Kötü Containerfile'daki en az yedi sorundan kaçını bulabildiniz?
:::

## 52. Challenge kontrol listesi: K1–K6
<!-- type: table -->

*Hedef image localhost/m03-challenge:fixed; app.py değişmez, yalnızca Containerfile ve bağlam.*

- #
- Ölçüt
- Nasıl kontrol edilir
- K1
- Container root olmayan kullanıcıyla çalışır
- Image User alanı boş, root veya 0 değil
- K2
- OpenShift'in rastgele UID'siyle çalışır
- --user 23456:0 ile / isteği HTTP 200
- K3
- Image küçüktür
- Kötü image'ın üçte birinden küçük
- K4
- Image'da sır yoktur
- history --no-trunc, image inspect, /app içeriği
- K5
- Taban image sabit sürümlüdür
- Her FROM satırında :latest değil, sürüm tag'i
- K6
- Uygulama çalışır
- /healthz ok; GREETING varsayılanı Merhaba
- Bonus
- İyi uygulamalar
- .containerignore, JSON CMD, paket yöneticisi yok

**Ana mesaj:** Ölçütleri chmod 777 ile değil, image'ı düzelterek karşılayın.

::: notes
Süre: 3 dk.
Challenge'ın beklenen doğru durumu: düzeltilmiş image localhost/m03-challenge:fixed adını taşır ve K1'den K6'ya her ölçütü karşılar. Uygulamanın davranışı, yani app.py değişmez; yalnızca Containerfile ve build bağlamı düzeltilir.
K1 root olmayan kullanıcı. K2 rastgele UID, --user 23456:0 ile HTTP 200. K3 boyut: kötü image'ın üçte birinden küçük. K4 sır yok: history, inspect ve /app içeriği temiz; kötü image'daki parola ve anahtar sahtedir. K5 her FROM satırında sürüm tag'i. K6 uygulama çalışır. Bonus: .containerignore, JSON biçiminde CMD, son image'da paket yöneticisi yok.
Eşleştirme: K1 ve K2 ders notu 5.8; K3 ve K4 5.9; K5 5.3; JSON CMD ve .containerignore 5.7.
Soru: K3'ü karşılamak için üç farklı yol sayabilir misiniz? Cevap: ubi-minimal, çok aşamalı build, gereksiz paketleri kaldırmak.
:::

## 53. Mini proje: kendi hello-web'iniz
<!-- type: cards -->

*Seviye 0 bitirme projesi CAP-00'ın ilk yarısı; ikinci yarısı M04'te Kubernetes manifest'leri.*

- Kişiselleştirin
- Karşılama metni ve içerik size ait olsun.
- Çok aşamalı build
- Son aşamada USER; dizin root grubuna açık.
- Rastgele UID ile çalışır
- --user 12345:0; /healthz ok dönsün.
- Sürüm tag'i
- v1.0.0, latest değil; registry'ye push.
- README.md
- Tam ad, run komutu, boyut, kontroller.
- Teslim
- Containerfile, app.py, .containerignore.

**Ana mesaj:** Repoya auth.json, parola, token veya robot hesabı bilgisi koymayın.

::: notes
Süre: 3 dk.
LAB-03-04 ve LAB-03-06'da oluşturduğunuz hello-web'i kişiselleştirip yayımlanabilir hale getirin. Beş gereksinim ve bir teslim kalemi var.
Değerlendirme ölçütleri: çalışırlık, yani image başlıyor ve / ile /healthz yanıt veriyor; root olmama, yani rastgele UID ile çalışıyor; tag disiplini, yani sürüm tag'i ve FROM satırında sabit tag; README'nin açıklığı. Ayrıntılı ölçütler eğitmende.
Teslimleri kişisel GitHub reponuza koyabilirsiniz. Registry kullanıcı adınızın README'de görünmesi sorun değil; parola ve token asla.
Temizlik: proje bittikten sonra yerel kopyaları podman rmi ile silebilirsiniz; registry'deki kopyayı CAP-00 için saklayın. Prune komutlarına dikkat: podman image prune -a ve system prune yalnızca bu kursa ait olanları değil, kullanıcınıza ait bütün kullanılmayan nesneleri siler; çalıştırmadan önce podman ps -a, podman images ve podman volume ls ile bakın.
Soru: README'nizde image boyutunu hangi komutla bulacaksınız?
:::

## 54. Özet: sekiz cümlede M03
<!-- type: cards -->

- Süreç
- Container çekirdeği paylaşır.
- Image
- Şablon; container çalışan örnek.
- Tag
- Tam ad + sürüm tag; digest sabit.
- Ömür
- PID 1 biterse container biter.
- Port
- Önce host, sonra container.
- Build
- Sık değişen adım sona.
- Rootless
- Rootless ≠ USER; chgrp 0.
- Pod
- Ortak localhost, tek IP.

**Ana mesaj:** Sırada M04: Pod ve Kubernetes YAML'ı; bu modülün hello-web image'ı orada kullanılacak.

::: notes
Süre: 3 dk.
Sekiz cümle. Container bir süreçtir. Image şablon, container çalışan örnek. Tam ad ve sürüm tag'i. Ömür PID 1'in ömrü. -p önce ana makine, sonra container; kalıcı veri volume'da. Containerfile'da sık değişen adım sona. Rootless ve USER iki ayrı kavram. Pod ortak localhost demek ve Kubernetes YAML'ına köprü.
Her karta bir lab bağlayabilirsiniz: 1 ve 4 LAB-03-01, 2 ve 3 LAB-03-02, 5 LAB-03-03, 6 LAB-03-04, 7 LAB-03-06, 8 LAB-03-07.
Soru: Bu sekizden hangisini bir meslektaşınıza iki cümleyle anlatabilirsiniz?
:::

## 55. Tartışma soruları: kendinizi sınayın
<!-- type: cards -->

*Quiz 36 sorudur (quiz.md); yanıtlar eğitmen dosyalarında.*

- Neden hemen çıktı?
- echo'dan sonra Exited (0): hata mı?
- -p 8081:8080
- curl hangi porta gider? Ters yazılırsa?
- latest güvenli mi?
- Dünkü pull bugün neden bozulur?
- Rootless ≠ USER
- Hangisi OpenShift uyumunu belirler?
- chmod 777?
- Neden yanlış? Doğru çözüm ne?
- Pod'da localhost
- Aynı portu iki container dinler mi?

**Ana mesaj:** Mülakat soruları Seviye 0'da yok; quiz hedefleri H1–H7 ile eşleşir.

::: notes
Süre: 4 dk.
Altı tartışma sorusu; çiftler halinde ya da sınıfça. Her biri bir hedefe bağlı: Neden hemen çıktı H3; -p yönü H4; latest H2; rootless ve USER H6; chmod 777 H6 ve M01 bağlantısı; Pod'da localhost H7.
Quiz 36 soru ve yaklaşık 60 dakikadır; beş pratik görev ve beş mülakat sorusu içerir. Yanıt anahtarı instructor/quiz-answers.md dosyasında.
Soru: Hangi soruda takıldınız ve bunu hangi lab adımıyla tekrar edebilirsiniz?
:::

## 56. Kaynaklar
<!-- type: table -->

*Ders notu bölüm 15; UBI tag ve boyutları registry API'sinden, 7 Aralık 2026'da okundu.*

- Konu
- Kaynak
- RHEL 10: container oluşturma ve çalıştırma
- docs.redhat.com, RHEL 10 "Building, running, and managing containers"
- UBI micro ile yazılım ekleme
- docs.redhat.com, "Adding software to a UBI container"
- Rastgele kullanıcı kimlikleri
- docs.redhat.com, OpenShift 4.22 "Creating images" (yol doğrulanmalı)
- Podman belgeleri ve sürümler
- docs.podman.io · github.com/containers/podman/releases
- registries.conf ve auth.json
- containers/container-libs: containers-registries.conf(5), containers-auth.json(5)
- Yerel registry image'ı
- github.com/distribution/distribution
- Image arama
- catalog.redhat.com (Red Hat Ecosystem Catalog)
- Docker Hub çekme sınırları
- docs.docker.com/docker-hub/usage
- RHCSA EX200 hedefleri
- redhat.com, EX200 sınav sayfası (container başlığı yok, 2026-12-07)

**Ana mesaj:** Durum DOCUMENTED: lablar henüz gerçek RHEL 10 makinesinde çalıştırılmadı.

::: notes
Süre: 1 dk.
Kaynakların tam listesi ve bağlantıları ders notunun 15. bölümünde; doğrulama tarihi 2026-12-07. UBI image tag'leri, mimarileri, içerikleri ve boyutları doğrudan registry API'sinden okundu.
Dürüstlük notu: docs.redhat.com sayfalarının bir kısmı otomatik erişime kapalı olduğundan bazı Red Hat içerikleri arama sonucu özetlerinden doğrulandı; bu maddeler ilk gerçek çalıştırmada kontrol edilmeli. Özellikle: RHEL 10.3'teki Podman sürümü 6.1.x, short-name-mode varsayılanı, çok aşamalı UBI micro build'i, Git Bash, quay.io koşulları ve OS Login'de subuid yöntemi.
Modül durumu DOCUMENTED. Tüm lablar sahibi tarafından RHEL 10 makinesinde ve en az bir tur macOS Podman machine'de çalıştırılıp kanıtı evidence klasörüne işlendiğinde FUNCTIONALLY_VERIFIED olacak; field-notes.md bu doğrulamayı besleyecek.
Soru: Hangi doğrulanmamış maddeyi ilk siz deneyip kayda geçirmek istersiniz?
:::

## 57. Sırada: M04 · Kubernetes temelleri
<!-- type: closing -->

- Container: çekirdeği paylaşan, namespace ve cgroup ile yalıtılmış süreç
- hello-web: sürüm tag'li, rastgele UID uyumlu, registry'ye gönderilmiş image
- Podman Pod ve kube generate: Kubernetes YAML'ına ilk bakış
- Sonraki adım: aynı image'ı Pod, Deployment ve Service olarak tanımlamak
- Mini proje: kendi hello-web'iniz (CAP-00'ın ilk yarısı). Bütün lablar sırayla tekrarlanabilir.

::: notes
Süre: 1 dk.
Kapanış. Bugün container'ın ne olduğunu, image ve registry'yi, yaşam döngüsünü, port ve volume'u, Containerfile ile build'i, rootless ve rastgele UID'yi ve Pod ile Kubernetes YAML'ını gördük.
Elinizde sürüm tag'li, root olmayan kullanıcıyla çalışan ve registry'ye gönderilmiş bir hello-web image'ı olmalı. Sırada M04: aynı image'ı Pod, Deployment ve Service olarak tanımlamayı öğreneceğiz.
Ödev: mini projeyi tamamlayın; field-notes.md dosyanıza takıldığınız yerleri ve gerçek çıktıları not edin.
Soru: Sorusu olan?
:::
