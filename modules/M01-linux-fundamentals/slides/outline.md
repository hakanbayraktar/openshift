# M01 — Linux Temelleri: Slayt Metni ve Konuşmacı Notları

M01 destesinin (`M01-linux-fundamentals.pptx`) slayt metinleri ve konuşmacı notları.

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. Linux Temelleri
<!-- type: cover -->

- MODÜL 01 · SEVİYE 0 — ÖN HAZIRLIK
- OpenShift ile her gün kullanacağınız Linux: shell, izinler, süreçler, servisler, loglar, metin ve SSH.
- Süre
- Anlatım ~180 dk + lab ~240 dk
- Ön koşul
- M00 tamamlandı; lab makinesine erişim
- Ortam
- RHEL 10 lab makinesi · yedek: linux-lab
- Ağ ve SSH
- ssh · scp · ip · ss · curl
- Metin işleme
- grep · sed · awk · pipe
- Servisler ve loglar
- systemctl · journalctl
- Kullanıcı, izin, süreç
- chmod · useradd · ps · kill · dnf
- Shell ve dosya sistemi
- bash · FHS · cd · ls · cp

::: notes
Süre: 2 dk.
M01'e hoş geldiniz. OpenShift bir Linux platformudur; bu modülde OpenShift ile rahat çalışacak kadar, ama sağlam bir Linux temeli kuruyoruz.
Sağdaki katmanlar aşağıdan yukarı ilerleyeceğimiz sıra: shell ve dosya sistemi, kullanıcılar, izinler ve süreçler, servisler ve loglar, metin işleme, en üstte SSH ve ağ.
Ana ortamımız bir RHEL 10 makinesi. Kurs boyunca Red Hat ekosistemiyle çalışacağımız için dnf, systemd, journald gibi araçları baştan kullanıyoruz.
Soru: Daha önce bir Linux sunucusuna bağlanıp komut çalıştırdınız mı?
:::

## 2. OpenShift'in altında Linux var
<!-- type: cards -->

*oc rsh ile bir Pod'a girdiğiniz anda bu modülde öğrendiğiniz komutlarla çalışırsınız.*

- Her node Linux
- Kümedeki her node RHEL CoreOS çalıştırır. oc debug node ile girdiğinizde karşınızda bir Linux shell'i olur.
- Container bir süreçtir
- Container, çekirdeğin yalıtım özellikleriyle çalışan sıradan bir Linux sürecidir.
- Hatalar Linux dilinde
- "Permission denied", "command not found", SIGTERM: Pod loglarında aynı mesajları görürsünüz.

**Ana mesaj:** Linux'u bilmeden OpenShift'te sorun gidermek, dilini bilmeden bir ülkede yol sormaya benzer.

::: notes
Süre: 3 dk.
Neden bir OpenShift kursu Linux ile başlıyor? Üç sebep var.
Birincisi, kümedeki her node Linux çalıştırır; ileride oc debug node ile bir node'a girdiğinizde karşınızda bir Linux shell'i olacak.
İkincisi, container sihirli bir şey değildir: çekirdeğin yalıtım özellikleriyle çalışan sıradan bir Linux sürecidir. Süreç, kullanıcı, izin kavramları doğrudan Pod'lara taşınır.
Üçüncüsü, hata mesajları Linux dilindedir. Bir Pod "permission denied" ile kapanıyorsa bu bir Linux izin sorusudur.
Soru: "Container bir süreçtir" cümlesi size ne çağrıştırıyor?
:::

## 3. Bu modülün sonunda neler yapabileceksiniz?
<!-- type: cards -->

- H1 · Shell
- Komutu açıklar; man ile yardım bulur.
- H2 · Dosya sistemi
- Ağaçta gezer; dosya işlemleri yapar.
- H3 · İzin ve kullanıcı
- İzin okur, değiştirir; kullanıcı açar.
- H4 · Süreç ve paket
- Süreç bulur, durdurur; paket kurar.
- H5 · Servis ve log
- Servis yönetir; logları süzer.
- H6 · Metin işleme
- grep, sed, awk ve pipe ile bilgi çıkarır.
- H7 · SSH ve ağ
- Anahtarla bağlanır; ağı doğrular.
- Mini proje
- Komut zinciriyle durum raporu.

**Ana mesaj:** Her hedefin kısa adı (H1–H7) quiz sorularına ve mini proje ölçütlerine bağlıdır.

::: notes
Süre: 2 dk.
Yedi öğrenme hedefi ve bir mini proje. H1 ile H7 arasındaki kısa adlar quizde ve değerlendirmede tekrar karşınıza çıkacak; hangi sorunun hangi beceriyi ölçtüğü böylece izlenebiliyor.
Hedeflerin fiillerine dikkat edin: açıklar, yorumlar, değiştirir, süzer. Hepsi elle, terminalde yapılacak işler.
Soru: Bu sekiz karttan hangisi size en yabancı geliyor?
:::

## 4. Sekiz bölüm, sekiz lab
<!-- type: chevrons -->

*Her bölüm kısa bir anlatımla başlar, bir labla biter; son lab bir challenge'dır.*

- Shell, FHS
- LAB-01-01
- İzinler
- LAB-01-02
- Hesaplar
- LAB-01-03
- Süreç, paket
- LAB-01-04
- systemd
- LAB-01-05
- Metin
- LAB-01-06
- SSH, ağ
- LAB-01-07
- Sorun giderme
- LAB-01-08

**Ana mesaj:** Lablar sırayla yapılır; her lab oluşturduğu her şeyi kendi temizlik adımında kaldırır.

::: notes
Süre: 1 dk.
Gündem sekiz bölüm. Her bölümün sonunda bir lab var; sonuncusu LAB-01-08, bir challenge: başlamayan bir servisi kendi başınıza teşhis edeceksiniz.
Lablar birbirinin üzerine kurulu ama her lab kendi temizlik adımıyla bitiyor; bir labı atlarsanız sonrakini yine de yapabilirsiniz.
Toplam süre yaklaşık yedi saat. Sınıfta iki ya da üç oturuma bölüyoruz.
:::

## 5. Labları nerede yapacağız?
<!-- type: compare -->

*Komutların çoğu iki ortamda da aynıdır; fark servislerde ve yetkilerde ortaya çıkar.*

- ANA YOL · RHEL 10 LAB MAKİNESİ
- Gerçek bir sunucu gibi: sudo, servisler, açılış.
- GCP VM (PAYG)
- Depolar RHUI'den gelir; abonelik kaydı gerekmez
- Yerel VM veya WSL2
- Ücretsiz Developer Subscription ile kayıt gerekir
- Bütün lablar
- systemd, SSH ve port 80 gerçek makinede çalışır
- YEDEK YOL · LINUX-LAB CONTAINER'I
- Hızlı deneme için; servis lablarında yetmez.
- M00'da kurduğunuz container
- Saniyeler içinde açılır ve sıfırlanır
- Kısıtlı
- systemctl, ping, ss -p farklı davranabilir
- Bazı lablar yapılamaz
- LAB-01-05, 01-07 ve 01-08 gerçek makine ister
- vs

**Ana mesaj:** Paylaşımlı makinede LAB-01-03 ve LAB-01-05 yapılmaz: sistem genelinde değişiklik yaparlar.

::: notes
Süre: 3 dk.
Ana yolumuz bir RHEL 10 makinesi. GCP'de kursun kendi kurulumunda kullandığımız imaj PAYG, yani kullandıkça öde imajı: Red Hat lisansı saatlik ücrete dahildir, paket depoları Red Hat Update Infrastructure, kısaca RHUI üzerinden gelir ve subscription-manager ile kayıt gerekmez.
Kendi bilgisayarınızda bir VM ya da WSL2 kullanıyorsanız, ücretsiz Red Hat Developer Subscription ile makineyi kaydetmeniz gerekir; yoksa dnf depo bulamaz.
Yedek yol M00'da kurduğunuz linux-lab container'ı. Hızlı deneme için harika ama systemd ve SSH lablarında yetmez.
Soru: Sizin lab makineniz hangisi?
:::

## 6. Bir komutun yolculuğu
<!-- type: diagram -->

*Yazdığınız her komut aynı yolu izler: shell yorumlar, süreç çalışır, çekirdek denetler.*

- Siz
- klavye
- Terminal
- pencere
- Shell (bash)
- yorumlar, açar
- Süreç
- PID · kullanıcı
- Çekirdek
- izin · bellek
- yerleşik komut (cd, echo) süreç açmaz
- sistem çağrısı →
- Dosya sistemi
- /etc · /var · /proc
- Donanım
- CPU · RAM · disk
- systemd
- PID 1 · ilk süreç
- Servisler
- sshd · httpd
- journald
- servis + çekirdek logu
- Container'da da aynı resim: ana süreç kendi görünümünde PID 1'dir, çekirdek node ile paylaşılır (M03).

**Ana mesaj:** "Permission denied" çekirdekten gelir; her süreç bir kullanıcı adına çalışır.

::: notes
Süre: 4 dk.
Bu çizim modülün haritası. Klavyeden yazdığınız komut terminale, oradan shell'e gider. Shell komutu yorumlar: değişkenleri, joker karakterleri açar.
cd ve echo gibi yerleşik komutları shell kendisi yapar. ls, grep, dnf gibi programlar için bir süreç başlatır. Her sürecin bir PID'si ve sahibi olan bir kullanıcı vardır.
Süreç bir dosyayı açmak istediğinde çekirdeğe sistem çağrısı yapar ve çekirdek o kullanıcının izinlerini denetler. "Permission denied" tam burada üretilir.
Alt satırda servis tarafı: systemd açılışta ilk başlayan süreçtir, PID 1; servisleri başlatır. Servislerin ve çekirdeğin mesajları journald'da toplanır.
Container'da da aynı resim geçerli: ana süreç kendi yalıtılmış görünümünde PID 1'dir ve çekirdeği node ile paylaşır. Bunu M03'te göreceğiz.
:::

## 7. EX200 hedefleriyle örtüşme
<!-- type: board -->

*EX200'ün güncel sürümü RHEL 10 tabanlıdır (redhat.com, 7 Aralık 2026).*

- M01'de tam
- bu modülde öğrenilir
- Komut çalıştırma, yönlendirme
- Dosya işlemleri ve bağlar
- ugo/rwx izinleri
- Kullanıcı ve grup yönetimi
- dnf ile paket kurma
- start / enable, scp
- Anahtarla SSH
- M01'de temel
- giriş düzeyi
- grep ve düzenli ifade
- tar ile arşivleme
- journalctl ile log okuma
- umask
- sudo ve wheel
- İzin sorunu teşhisi
- M11'de
- ileri sistem yönetimi
- Depolama, LVM, dosya sistemleri
- Açılış ve hedefler (targets)
- SELinux ve firewall
- Zamanlanmış görevler, nice
- Kalıcı journal
- Shell betikleri

**Ana mesaj:** M01 sınav hazırlık modülü değildir; ama RHCSA yolunun ilk adımını sağlam atar.

::: notes
Süre: 2 dk.
RHCSA, yani EX200 sınavına hazırlananlar için: M01'in hedeflerinin önemli bir kısmı sınav hedefleriyle örtüşüyor. Yeşil sütun bu modülde tam olarak öğrendiklerimiz, sarı sütun giriş düzeyinde değindiklerimiz, mavi sütun ise M11'e bıraktıklarımız.
Ayrıntılı eşleme tablosu ders notunun 2.1 bölümünde. Sınav hedeflerinin resmî ve güncel listesi her zaman Red Hat'in EX200 sayfasıdır; tablo 7 Aralık 2026'da kontrol edildi.
Soru: RHCSA'ya hazırlanan var mı? Hangi konular sizi en çok düşündürüyor?
:::

## 8. Shell ve dosya sistemi
<!-- type: section -->

- BÖLÜM 01
- Komutun anatomisi, yardım kaynakları ve tek kökten açılan ağaç.
- Komut + seçenek + argüman
- Yardım, tamamlama, çıkış kodu
- Dosya sistemi hiyerarşisi (FHS)
- Dosya ve dizin işlemleri

::: notes
Süre: 1 dk.
Birinci bölüm: shell ile konuşmanın kuralları ve Linux dosya sisteminin yapısı.
Soru: Windows'ta C: sürücüsü varsa Linux'ta ne var?
:::

## 9. Bir komutun anatomisi
<!-- type: diagram -->

*Shell satırı boşluktan böler: ilk kelime komut, tireliler seçenek, kalanlar argüman.*

- ls
- komut
- ne yapılacak
- -l -a
- seçenek
- nasıl yapılacak
- /etc
- argüman
- neye yapılacak
- bash
- ls -la /etc
- ls --all -l /etc
- # ikisi aynı işi yapar
- Yardım
- ls --help kısa özet verir; man ls tam kılavuz (q ile çıkılır); man -k parola konuya göre arar.
- Tamamlama ve geçmiş
- Tab adı tamamlar, iki kez Tab seçenekleri gösterir; yukarı ok ve Ctrl+R geçmişte arar.
- Çıkış kodu: $?
- Her komut bir sayıyla biter: 0 başarı, 0 dışı hata. 127 = komut bulunamadı.

**Ana mesaj:** Takıldığınızda önce komut --help, sonra man; tahmin ederek seçenek denemeyin.

::: notes
Süre: 5 dk.
Her komut satırı aynı yapıda: önce komut, sonra seçenekler, en sonda argümanlar. ls -l -a /etc: ls komut, -l ve -a seçenek, /etc argüman.
Tek harfli seçenekler birleştirilebilir: -l -a yerine -la yazabilirsiniz. Uzun seçenekler iki tireyle yazılır: --all.
Yardım için iki kaynak: --help kısa özet, man tam kılavuz. man -k ile adını bilmediğiniz komutu konuya göre arayabilirsiniz.
Tab tuşu en iyi arkadaşınız: yazım hatasını önler. Ctrl+R ile geçmişte geriye doğru arama yaparsınız.
Son olarak çıkış kodu: echo $? bir önceki komutun sonucunu gösterir. Sıfır başarı demektir; betiklerde ve OpenShift'teki sağlık kontrollerinde bu sayı kullanılır.
Soru: Var olmayan bir komut yazarsanız $? ne olur? Cevap: 127.
:::

## 10. Tek kök, tek ağaç: dosya sistemi hiyerarşisi
<!-- type: diagram -->

*Sürücü harfi yoktur; diskler, USB bellekler ve ağ paylaşımları ağaçtaki bir dizine bağlanır.*

- /  kök dizin
- /etc
- yapılandırma
- node ayarları
- /var
- loglar, veri
- image'lar: /var/lib/containers
- /home
- ev dizinleri
- /root
- root'un evi
- /usr
- programlar
- RHCOS'ta salt okunur
- /tmp
- geçici, herkes yazar
- /proc
- sanal: süreçler
- container: /proc/1
- /dev
- aygıtlar
- /run
- çalışma anı
- /srv
- servis verisi

**Ana mesaj:** Yapılandırma /etc'de, değişen veri ve loglar /var'da, programlar /usr'de durur.

::: notes
Süre: 4 dk.
Linux'ta C: veya D: yok. Her şey tek bir ağacın altında ve ağacın kökü eğik çizgi, yani /.
En önemli dizinler: /etc yapılandırma dosyaları, /var değişen veriler ve loglar, /home kullanıcıların ev dizinleri, /usr programlar ve kitaplıklar.
/proc özel: diskte yer kaplamaz, çekirdeğin süreçler hakkında sunduğu sanal dosyalardır.
Kırmızı küp işaretli notlar OpenShift bağlantıları: container image'ları node'da /var/lib/containers altında durur; RHEL CoreOS node'larında /usr değiştirilemez; container içinde /proc/1 ana süreçtir.
Soru: Bir servisin yapılandırma dosyasını hangi dizinde ararsınız?
:::

## 11. Dosya ve dizin işlemleri: sekiz temel araç
<!-- type: cards -->

- mkdir -p
- Ara dizinlerle birlikte oluşturur.
- cp -r
- Kopyalar; dizin için -r gerekir.
- mv
- Taşır ve yeniden adlandırır.
- rm -r
- Çöp kutusu yok; silinen gider.
- Joker: * ? [ ]
- Adları komuttan önce shell açar.
- ln -s
- Sembolik bağ: başka yola kısayol.
- tar -czf / -xzf
- Arşivler ve sıkıştırır; açar.
- nano · vi
- vi'dan çıkış: Esc, :q!, Enter.

**Ana mesaj:** rm -rf öncesi ls ile hedefe bakın: Linux "emin misiniz?" diye sormaz.

::: notes
Süre: 5 dk.
Günlük dosya işlerinin çoğu bu sekiz araçla yapılır.
mkdir -p ara dizinleri de oluşturur. cp bir dizini kopyalamak için -r ister. mv hem taşır hem yeniden adlandırır.
rm kırmızı çünkü geri dönüşüm kutusu yok. rm -rf yazmadan önce aynı yolu ls ile listeleyin.
Joker karakterleri shell açar, komut değil: rm *.log yazdığınızda rm aslında dosya adlarının listesini alır.
ln -s sembolik bağ oluşturur. tar ile arşivleme RHCSA hedeflerinde de var.
Son olarak vi: içine düşerseniz Esc, iki nokta, q ünlem, Enter. Sınıfta herkes bunu bir kez deneyecek.
Soru: rm *.log komutunda yıldızı kim açar, rm mi shell mi?
:::

## 12. LAB-01-01 — Shell ve Dosya Sisteminde Gezinme
<!-- type: lab -->

- LAB-01-01
- Shell ve Dosya Sisteminde Gezinme
- Süre
- 35 dk
- Ortam
- RHEL 10 · linux-lab
- Yetki
- Normal kullanıcı
- Tür
- Rehberli
- Bu labda
- Komut, seçenek, argüman ve yardım
- Çıkış kodunu okuma ($?)
- Mutlak ve göreli yolla gezinme
- Dosya ve dizin oluşturma, kopyalama, silme
- find ile arama ve alias
- Başarı ölçütü: Alıştırma dizini beklenen yapıda; çıkış kodları 0, 2 ve 127 açıklanmış; temizlik sonrası dizin yok.

**Ana mesaj:** Alıştırma dizini beklenen yapıda; çıkış kodları 0, 2 ve 127 açıklanmış; temizlik sonrası dizin yok.

::: notes
Süre: 35 dk lab.
Lab dosyası: modules/M01-linux-fundamentals/labs/LAB-01-01-shell-and-filesystem.md.
Bu lab salt kullanıcı düzeyinde; sudo gerekmiyor. linux-lab container'ında da birebir yapılabilir.
Eğitmen notu: çıkış kodu adımında öğrencilerden 127 ile 2'nin farkını kendi cümleleriyle açıklamalarını isteyin.
:::

## 13. İzinler ve sahiplik
<!-- type: section -->

- BÖLÜM 02
- Kim, neyi, nasıl yapabilir? "Permission denied" mesajını okumayı öğrenmek.
- ls -l çıktısını okumak
- Sekizlik gösterim: 750, 644, 600
- İzin denetim sırası
- chmod 777 neden çözüm değil
- OpenShift: rastgele UID

::: notes
Süre: 1 dk.
İkinci bölüm modülün en önemli konularından biri: izinler. OpenShift'te karşılaşacağınız hataların ciddi bir kısmı buraya dayanıyor.
:::

## 14. ls -l çıktısını okumak
<!-- type: diagram -->

*Her dosyanın bir sahibi, bir grubu vardır; geri kalan herkes "diğerleri"dir.*

- rwx
- r-x
-  ogrenci
-  proje
-  120 Dec 7 10:15
-  betik.sh
- tür
- sahip (u)
- grup (g)
- diğerleri (o)
- sahip
- grup
- boyut ve zaman
- ad
- Dosyada
- Dizinde
- r · 4
- içeriği okuma
- adları listeleme (ls)
- w · 2
- içeriği değiştirme
- oluşturma, silme, ad değiştirme
- x · 1
- çalıştırma
- içine girme (cd)

**Ana mesaj:** Dizinde x izni yoksa içine giremezsiniz; dosya silme hakkı dizinin w izninden gelir.

::: notes
Süre: 5 dk.
ls -l satırını soldan sağa okuyalım. İlk karakter tür: tire dosya, d dizin, l sembolik bağ.
Sonra üç üçlü: sahip için rwx, grup için r-x, diğerleri için hiçbir şey. Noktalı karakter SELinux bağlamı olduğunu gösterir; ayrıntısı M11'de.
Ardından sahip kullanıcı ogrenci, grup proje, boyut, zaman ve ad.
Alttaki tablo kritik: aynı harf dosyada ve dizinde farklı anlama gelir. Dizinde r adları listelemek, x ise içine girmek demek. Bir dosyayı silme hakkı dosyanın kendi izninden değil, bulunduğu dizinin w izninden gelir.
Soru: Bir dizinde r var ama x yoksa ne olur? Adları görürsünüz ama dosyalara erişemezsiniz.
:::

## 15. Sekizlik gösterim: r=4, w=2, x=1
<!-- type: diagram -->

*Her üçlü kendi içinde toplanır; üç rakam üç üçlüyü anlatır.*

- sahip (u)
- r
- w
- x
- grup (g)
- diğerleri (o)
- chmod 750
betik.sh
- Sahip her şeyi yapar, grup okur ve çalıştırır, diğerleri hiçbir şey.
- rw-r--r--
- sıradan dosya
- rw-------
- özel anahtar, gizli
- rwxr-xr-x
- program, dizin
- rwx------
- ~/.ssh dizini

**Ana mesaj:** Ezber üç sayı: 644 sıradan dosya, 600 gizli dosya, 755 program ve dizin.

::: notes
Süre: 4 dk.
Sekizlik gösterim bir toplama işlemi. r dört, w iki, x bir. Her üçlüyü kendi içinde toplarsınız.
rwx dört artı iki artı bir, yedi. r-x dört artı bir, beş. Üç tire sıfır. Yani rwxr-x--- yedi beş sıfır, chmod 750.
Alttaki dört sayıyı ezberleyin: 644 sıradan dosya, 600 özel anahtar gibi gizli dosya, 755 program ve dizin, 700 ise ~/.ssh dizini.
Sembolik gösterim de var: chmod u+x yalnızca sahibe çalıştırma ekler, diğer hakları değiştirmez. Küçük değişiklikler için sembolik, baştan ayar için sekizlik kullanın.
Soru: rw-r----- kaç eder? Cevap: 640.
:::

## 16. Çekirdek izin verirken hangi sırayla bakar?
<!-- type: flow -->

*İlk eşleşen sınıf kazanır: sahip, sonra grup, sonra diğerleri. Root bu denetimi atlar.*

- 1 · Sahip misiniz?
- Evet ise yalnızca sahip hakları uygulanır; grup hakları artık önemli değildir.
- 2 · Grupta mısınız?
- Evet ise yalnızca grup hakları uygulanır.
- 3 · Diğerleri
- İkisi de değilse "diğerleri" hakları uygulanır.
- 4 · SELinux
- İzinler doğruysa ve hâlâ reddediliyorsa: ls -Z, ausearch. Kapatılmaz (M11).

**Ana mesaj:** Yoldaki her dizinde x izni gerekir: namei -l /tam/yol bunu tek seferde gösterir.

::: notes
Süre: 3 dk.
Çekirdek izin verirken sırayla bakar ve ilk eşleşen sınıfta durur. Süreç dosyanın sahibiyse yalnızca sahip hakları uygulanır; grup haklarına bakılmaz bile. İlginç bir sonuç: sahibin hakları grubunkinden az olabilir.
Sahip değilse ve dosyanın grubundaysa grup hakları, ikisi de değilse diğerleri hakları uygulanır. Root bu denetimi atlar.
Dördüncü adım: izinler doğru göründüğü halde hâlâ reddediliyorsa SELinux devrededir. Çözüm SELinux'u kapatmak değildir; M11'de doğru yolu göreceğiz.
namei -l komutu yoldaki her dizinin iznini tek seferde gösterir; "her dizinde x" kuralını kontrol etmenin en hızlı yolu.
:::

## 17. "Permission denied" gördünüz: iki yol
<!-- type: compare -->

- YANLIŞ · chmod 777
- "Çalıştı, geçelim."
- Sorunu kaybettirir
- Hata gider, neden anlaşılmaz
- Herkes yazar
- Dosyayı herkes değiştirip çalıştırabilir
- Yeni risk
- Saldırgan için hazır bir kapı
- DOĞRU · en az yetki
- "Kim, neye, hangi hakla?"
- Kim olarak?
- whoami, id: süreç hangi kullanıcı?
- Ne eksik?
- ls -l, namei -l: hangi hak eksik?
- Tek hakkı ver
- chmod u+x, chgrp + chmod g+w, tek komut sudo
- vs

**Ana mesaj:** Doğru soru "nasıl açarım?" değil, "bu süreç kim ve neye ihtiyacı var?" sorusudur.

::: notes
Süre: 3 dk.
"Permission denied" gördüğünüzde kolay yol chmod 777 yazmak. Hata gider, ama yeni bir sorun doğar: dosyayı artık herkes değiştirebilir ve çalıştırabilir.
Doğru yol üç soru sormak: Hatayı alan süreç hangi kullanıcıyla çalışıyor? Dosyada ve yoldaki dizinlerde hangi hak eksik? O hakkı yalnızca o kullanıcıya ya da gruba nasıl veririm?
Bu alışkanlık OpenShift'te çok değerli olacak. Bir sonraki slayt neden olduğunu gösteriyor.
:::

## 18. Container'da izin hatası: rastgele UID
<!-- type: diagram -->

*OpenShift container'ı rastgele bir UID ve root grubuyla (GID 0) çalıştırır.*

- Container süreci
- uid=1000680000 · gid=0 (root)
- yazmak ister
- drwxr-xr-x  1001  root  /var/cache/app
- Sahip değil (1001), grupta ama grup hakkı r-x: yazamaz → permission denied
- chgrp -R 0 /var/cache/app && chmod -R g=u /var/cache/app
- drwxrwxr-x  1001  root  /var/cache/app
- Grup artık yazabilir: rastgele UID root grubunda olduğu için uygulama çalışır.
- Yanlış çözümler
- • chmod 777 (herkese yazma)
• Container'ı root yapmak için güvenlik ayarını gevşetmek

**Ana mesaj:** Kalıcı çözüm image'dadır: dizin root grubuna verilir, gruba yazma hakkı tanınır.

::: notes
Süre: 4 dk.
Şimdiye kadar öğrendiklerimizi OpenShift'e bağlayalım. OpenShift varsayılan güvenlik ayarlarıyla container'ı image'da yazan kullanıcıyla değil, projeye ayrılmış aralıktan rastgele bir UID ile çalıştırır. Bu kullanıcı root grubunun, yani GID 0'ın üyesidir.
Üstteki dizine bakın: sahibi 1001, grubu root, grup hakkı r-x. Süreç sahip değil, grupta ama grubun yazma hakkı yok. Sonuç: permission denied.
Doğru çözüm image hazırlanırken dizini root grubuna verip grup haklarını sahip haklarına eşitlemek: chgrp 0 ve chmod g=u.
Yanlış çözümler sol altta: herkese yazma vermek ya da container'ı root yapmak için güvenliği gevşetmek. Bu senaryoyu M03 ve M08'de uygulayacağız.
:::

## 19. LAB-01-02 — Dosyalar, İzinler ve Sahiplik
<!-- type: lab -->

- LAB-01-02
- Dosyalar, İzinler ve Sahiplik
- Süre
- 40 dk
- Ortam
- RHEL 10 · linux-lab (kısıtlı)
- Yetki
- Normal kullanıcı + sudo
- Tür
- Rehberli
- Bu labda
- Dosya, bağ ve arşiv işlemleri
- ls -l çıktısını okuma
- chmod: sembolik ve sekizlik
- Çalıştırma izni ve betik
- umask ile varsayılan izin
- chown ve chgrp ile sahiplik
- Başarı ölçütü: İstenen dosyalar 640, 750 ve 600 izinleriyle; stat çıktısı beklenenle aynı; temizlik tamam.

**Ana mesaj:** İstenen dosyalar 640, 750 ve 600 izinleriyle; stat çıktısı beklenenle aynı; temizlik tamam.

::: notes
Süre: 40 dk lab.
Lab dosyası: labs/LAB-01-02-files-permissions-ownership.md.
umask adımında beklenen değerler umask 0022'ye göre yazıldı; önce grep -i umask /etc/login.defs ve umask ile kendi değerinizi kontrol edin.
Eğitmen notu: chown adımı sudo gerektirir; linux-lab'de root olduğunuz için davranış farklı görünebilir.
:::

## 20. Kullanıcılar, gruplar ve sudo
<!-- type: section -->

- BÖLÜM 03
- Kimlik dosyaları, hesap yaşam döngüsü ve en az yetki ilkesi.
- /etc/passwd satırını okumak
- Kullanıcı yaşam döngüsü
- Root ve sudo
- GCP'de sudo

::: notes
Süre: 1 dk.
Üçüncü bölüm: izinlerin "kim" tarafı. Kullanıcılar, gruplar ve yönetici yetkisi.
:::

## 21. /etc/passwd: yedi alan, iki nokta ile ayrılmış
<!-- type: diagram -->

*Parolalar /etc/passwd'de değil, yalnızca root'un okuyabildiği /etc/shadow'dadır.*

- ogrenci1
- 1 · kullanıcı adı
- :
- x
- 2 · parola shadow'da
- 3 · UID
- 4 · GID
- 5 · açıklama
- /home/ogrenci1
- 6 · ev dizini
- /bin/bash
- 7 · shell
- /etc/passwd
- hesaplar (parola yok)
- herkes okur
- /etc/shadow
- parola özetleri, yaşlandırma
- yalnızca root
- /etc/group
- gruplar ve üyeleri

**Ana mesaj:** UID 0 root'tur; normal kullanıcılar 1000'den başlar; her kullanıcıya aynı adda grup açılır.

::: notes
Süre: 4 dk.
Linux kullanıcıları üç metin dosyasında tutulur. /etc/passwd hesapları içerir ve herkes okuyabilir; bu yüzden parola burada değildir, ikinci alandaki x "parola shadow'da" demektir.
Satırın yedi alanı: kullanıcı adı, parola yeri, UID, birincil grup GID, açıklama, ev dizini ve oturum shell'i.
/etc/shadow parola özetlerini tutar ve yalnızca root okuyabilir. /etc/group gruplar ve üyelerini tutar.
RHEL'de her yeni kullanıcı için aynı adda özel bir grup oluşturulur. OpenShift'teki rastgele UID'ler 1000680000 gibi çok büyük sayılardır; hatırlayın.
Soru: Bir kullanıcının hangi gruplarda olduğunu nasıl görürsünüz? Cevap: id.
:::

## 22. Bir kullanıcı hesabının yaşam döngüsü
<!-- type: flow -->

- sudo useradd ogrenci1
- 1 · Oluştur
- Ev dizini ve aynı adda grup ile.
- sudo passwd ogrenci1
- 2 · Parola
- Kendi parolanız için sudo gerekmez.
- sudo usermod -aG proje ogrenci1
- 3 · Gruba ekle
- -a olmadan -G diğer ek grupları siler!
- su - ogrenci1
- 4 · Geçiş
- Tam oturum ortamı; exit ile çıkılır.
- sudo userdel -r ogrenci1
- 5 · Sil
- -r ev dizinini de siler.

**Ana mesaj:** Grup üyeliği oturum açılırken okunur: kendinizi gruba ekledikten sonra oturumu yenileyin.

::: notes
Süre: 3 dk.
Bir hesabın yaşam döngüsü beş adım. useradd oluşturur; RHEL'de ev dizini ve aynı adda grup otomatik gelir. passwd parolayı belirler.
Turuncu adım en sık yapılan hata: usermod -G'yi -a olmadan yazarsanız kullanıcının diğer ek grupları silinir. Her zaman -aG.
su - ile kullanıcıya geçersiniz; tire tam oturum ortamı açar. userdel -r hesabı ve ev dizinini siler.
Bir dikkat noktası: grup üyeliği oturum açılırken okunur. Kendinizi bir gruba eklediyseniz id çıktısında görmek için oturumu kapatıp açmanız gerekir.
:::

## 23. Neden her şeyi root ile yapmıyoruz?
<!-- type: cards -->

*Günlük iş normal kullanıcıyla; yönetici yetkisi gereken tek bir komut için sudo.*

- Hata payı
- Root olarak yanlış yazılan bir rm sistemi bozar; normal kullanıcı yalnızca kendi dosyalarını etkiler.
- İz
- sudo her kullanımı loglar; kimin ne yaptığı /var/log/secure ve journal'da görülür.
- En az yetki
- Ele geçirilen program, çalıştığı kullanıcının yetkisini verir. OpenShift container'ları da bu yüzden root değildir.

**Ana mesaj:** GCP'de kullanıcınız google-sudoers grubundadır: sudo parola sormaz (OS Login: IAM).

::: notes
Süre: 3 dk.
Root her şeyi yapabilir; bu yüzden günlük işler normal kullanıcıyla yapılır ve yalnızca gereken tek komut için sudo kullanılır. Üç sebep: hata payı, iz ve en az yetki ilkesi.
RHEL'de sudo yetkisi genellikle wheel grubu üyeliğinden gelir.
GCP VM'inde durum biraz farklı: Google'ın misafir aracısı (guest agent) sizin kullanıcınızı google-sudoers grubuna ekler ve bu grup parolasız sudo yetkisine sahiptir. Bu kullanıcıların parolası da yoktur. OS Login açıksa sudo yetkisi IAM rollerinden gelir.
Soru: sudo echo metin > /etc/dosya neden çalışmaz? İpucu: yönlendirmeyi kim yapıyor? Metin işleme bölümünde cevaplayacağız.
:::

## 24. LAB-01-03 — Kullanıcılar, Gruplar ve sudo
<!-- type: lab -->

- LAB-01-03
- Kullanıcılar, Gruplar ve sudo
- Süre
- 25 dk
- Ortam
- RHEL 10 · linux-lab (kısmen)
- Yetki
- sudo yetkili kullanıcı
- Tür
- Rehberli
- Bu labda
- Kendi kimliğinizi okuma: id, sudo -l
- Grup ve iki kullanıcı oluşturma
- usermod -aG ile gruba ekleme
- Ortak proje dizini ve izinleri
- Temizlik: kullanıcı ve grubu silme
- Başarı ölçütü: İki kullanıcı ortak dizine yazabiliyor, üçüncü kişi yazamıyor; temizlikten sonra id komutu kullanıcıyı bulamıyor.

**Ana mesaj:** İki kullanıcı ortak dizine yazabiliyor, üçüncü kişi yazamıyor; temizlikten sonra id komutu kullanıcıyı bulamıyor.

::: notes
Süre: 25 dk lab.
Lab dosyası: labs/LAB-01-03-users-groups-sudo.md.
Bu lab sistem genelinde kullanıcı oluşturuyor; paylaşımlı bir makinede birden çok öğrenciyle yapılmaz.
GCP VM'inde sudo -l çıktısında NOPASSWD: ALL göreceksiniz; bu google-sudoers kuralıdır.
:::

## 25. Süreçler ve paketler
<!-- type: section -->

- BÖLÜM 04
- Çalışan programları görmek, durdurmak; yazılımı kurmak ve kaldırmak.
- ps, top ve PID
- Ön plan, arka plan, iş denetimi
- Sinyaller: SIGTERM ve SIGKILL
- dnf ve rpm

::: notes
Süre: 1 dk.
Dördüncü bölüm: süreçler ve paketler. Sinyaller konusu doğrudan Pod kapanışına bağlanıyor; dikkat.
:::

## 26. Ön plan, arka plan ve duraklatma
<!-- type: diagram -->

*Ön plandaki komut shell'i meşgul eder; & ile başlatılan komut arka planda çalışır.*

- Ön plan
- shell bekler
- Arka plan
- shell serbest
- Duraklatılmış
- Stopped
- Sonlandı
- çıkış kodu
- bg
- fg %1
- Ctrl+Z
- Ctrl+C
- sleep 300 &
jobs
- doğrudan arka planda başlatma

**Ana mesaj:** jobs bu shell'in işlerini listeler; diğer bütün süreçler için ps aux ve top kullanılır.

::: notes
Süre: 3 dk.
Normalde bir komut ön planda çalışır ve bitene kadar shell'i meşgul eder. Sonuna & koyarsanız arka planda başlar.
Ön plandaki bir işi Ctrl+Z ile duraklatırsınız; bg ile arka planda sürdürür, fg ile yeniden ön plana alırsınız. Ctrl+C ise ön plandaki işi keser; aslında SIGINT sinyali gönderir.
jobs yalnızca bu shell'in işlerini gösterir. Makinedeki bütün süreçler için ps aux, canlı görünüm için top kullanılır. En çok bellek kullananlar: ps aux --sort=-%mem | head.
Soru: Duraklatılmış bir iş CPU kullanır mı? Cevap: hayır, ama bellekte durur.
:::

## 27. Bir süreci kapatmanın doğru sırası
<!-- type: timeline -->

*kill komutu adının aksine sinyal gönderir; varsayılan sinyal SIGTERM'dir.*

- kill PID
- SIGTERM (15)
- "Lütfen düzgünce kapan." Süreç yakalar, işini bitirip temiz kapanır.
- birkaç saniye
- Bekle
- ps veya pgrep ile hâlâ çalışıyor mu bakılır.
- kill -9 PID
- SIGKILL (9)
- "Hemen öl." Yakalanamaz; açık dosyalar ve yarım işler kaybolabilir.
- Kubernetes
- Pod silinince
- Önce SIGTERM, 30 sn bekleme, sonra SIGKILL: aynı sıra.

**Ana mesaj:** kill -9 son çaredir: önce SIGTERM, bekleyin, ancak süreç hâlâ duruyorsa SIGKILL.

::: notes
Süre: 4 dk.
kill adının aksine süreç öldürmez, sinyal gönderir. Varsayılan sinyal SIGTERM, numarası 15: "lütfen düzgünce kapan". Süreç bu sinyali yakalayabilir, işini bitirip temiz kapanabilir.
Birkaç saniye bekleyip hâlâ çalışıyorsa SIGKILL, numarası 9 gönderilir. Bu sinyal yakalanamaz; çekirdek süreci anında sonlandırır. Süreç açık dosyalarını kapatamaz, veri bozulabilir.
En sağdaki kutu neden bunu öğrendiğimizi gösteriyor: Kubernetes bir Pod'u silerken tam olarak aynı sırayı izler. Önce SIGTERM, varsayılan 30 saniye bekleme süresi, sonra SIGKILL. Uygulamanız SIGTERM'i düzgün işlemiyorsa her dağıtımda bağlantılar kopar.
LAB-01-04'te iki betikle bunu göreceğiz: biri SIGTERM'e uyan, diğeri onu yok sayan.
:::

## 28. dnf depolarla konuşur, rpm yerel veritabanına bakar
<!-- type: diagram -->

*RHEL paketleri .rpm biçimindedir ve iki ana depoda durur: BaseOS ve AppStream.*

- Lab makineniz
- dnf install httpd
- rpm -q httpd
- yerel RPM veritabanı
- internet
- BaseOS
- çekirdek paketler
- AppStream
- uygulamalar, diller
- GCP PAYG imajı
- Depolar RHUI'den gelir; abonelik kaydı yok. Kontrol: dnf repolist
- BYOS veya yerel VM
- subscription-manager register ile ücretsiz Developer Subscription
- dnf search / info
- ara, bilgi
- dnf provides
- dosya hangi pakette?
- dnf history
- işlem geçmişi
- rpm -ql / -qf
- dosyalar / hangi paket?

**Ana mesaj:** Paket kurmadan önce dnf info ile bakın, kurduktan sonra rpm -q ile doğrulayın.

::: notes
Süre: 4 dk.
RHEL'de yazılım rpm paketi olarak kurulur. dnf depolarla konuşur, bağımlılıkları çözer ve paketi kurar; bunun için internet gerekir. rpm -q ise yalnızca bu makinede kurulu paketlerin yerel veritabanına bakar.
İki ana depo var: BaseOS işletim sisteminin çekirdek paketleri, AppStream uygulamalar ve diller.
Depolara erişim makinenin türüne bağlı. GCP'deki PAYG imajında lisans saatlik ücrete dahil; depolar Red Hat Update Infrastructure'dan gelir, kayıt gerekmez. dnf repolist ile depoları görürsünüz; depo adları kayıtlı sistemlerden farklıdır.
Kendi VM'inizde ya da BYOS imajında ise ücretsiz Developer Subscription ile subscription-manager register yapmanız gerekir.
RHEL 10 notu: dnf dosya listesi meta verisini varsayılan olarak indirmez; dnf provides gerektiğinde otomatik indirir, ilk çalıştırma biraz uzun sürebilir.
:::

## 29. LAB-01-04 — Süreçler ve Paket Yönetimi
<!-- type: lab -->

- LAB-01-04
- Süreçler ve Paket Yönetimi
- Süre
- 30 dk
- Ortam
- RHEL 10 · linux-lab (doğrulanmalı)
- Yetki
- sudo yetkili kullanıcı
- Tür
- Rehberli
- Bu labda
- ps, top ve ps --sort ile süreç bulma
- İş denetimi: &, jobs, fg, bg
- SIGTERM'e uyan ve uymayan iki betik
- dnf ile paket arama, kurma, kaldırma
- rpm -q ve dnf history ile doğrulama
- Başarı ölçütü: inatçı betik yalnızca SIGKILL ile kapandı ve nedeni açıklandı; kurulan paket kaldırıldı ve rpm -q bulamıyor.

**Ana mesaj:** inatçı betik yalnızca SIGKILL ile kapandı ve nedeni açıklandı; kurulan paket kaldırıldı ve rpm -q bulamıyor.

::: notes
Süre: 30 dk lab.
Lab dosyası: labs/LAB-01-04-processes-and-packages.md.
dnf adımı internet ve çalışan depolar ister. GCP PAYG makinesinde kayıt gerekmez; yerel VM'de önce kaydı kontrol edin.
Eğitmen notu: inatçı betik adımında öğrencilere Kubernetes'teki 30 saniyelik bekleme süresini hatırlatın.
:::

## 30. systemd ve journald
<!-- type: section -->

- BÖLÜM 05
- Servisleri başlatmak, açılışa bağlamak ve loglarını okumak.
- start ile enable farkı
- systemctl status çıktısı
- journalctl ile süzme
- Birim dosyası

::: notes
Süre: 1 dk.
Beşinci bölüm: servisler ve loglar. Sınavda ve sahada en çok kullanılan iki komut: systemctl ve journalctl.
:::

## 31. start şimdi, enable açılışta: ikisi ayrı şeyler
<!-- type: diagram -->

*İki soru, dört durum: servis şu anda çalışıyor mu? Yeniden açılışta başlayacak mı?*

- Açılışta başlamaz (disabled)
- Açılışta başlar (enabled)
- Şu anda çalışıyor (active)
- Şu anda durmuş (inactive)
- sudo systemctl start
- Şimdi çalışır; yeniden açılışta gelmez.
- sudo systemctl enable --now
- Hem şimdi hem her açılışta. Hedef durum.
- sudo systemctl stop / disable
- Durmuş ve açılışta başlamaz.
- sudo systemctl enable
- Açılışta başlar ama şimdi başlatmaz!
- systemctl is-active httpd     systemctl is-enabled httpd     systemctl --failed

**Ana mesaj:** "Servisi başlattım, sunucu yeniden açılınca gitti" sorununun cevabı: enable yapılmamış.

::: notes
Süre: 4 dk.
Servislerde en sık karışan iki kavram: start ve enable. start servisi şimdi çalıştırır. enable ise açılışta başlayacak şekilde işaretler. Biri diğerini yapmaz.
Dört kutuya bakın. Sol üst: start yaptınız, servis çalışıyor ama sunucu yeniden açılınca gelmeyecek. Sağ alt: enable yaptınız, açılışta gelecek ama şu anda çalışmıyor. Sarı kutular sık yapılan yarım işler.
Hedef durum sağ üst: enable --now ile hem şimdi hem her açılışta.
Alttaki iki komut tek kelimelik cevap verir: is-active ve is-enabled. systemctl --failed başarısız birimleri listeler; bir sunucuya bağlandığınızda ilk bakacağınız komutlardan biri.
Soru: is-active çalışmayan bir servis için hangi çıkış kodunu döndürür? Cevap: sıfır dışı, genellikle 3.
:::

## 32. systemctl status: üç yere bakın
<!-- type: diagram -->

*Çıktı uzundur; teşhis için üç satır yeter.*

- systemctl status httpd · örnek çıktı
- ● httpd.service - The Apache HTTP Server
-    Loaded: loaded (/usr/lib/systemd/system/
-            httpd.service; enabled; preset: disabled)
-    Active: active (running) since Mon 2026-12-07
-            10:20:31 +03; 2min ago
-  Main PID: 4321 (httpd)
- Dec 07 10:20:31 lab01 systemd[1]: Started
-    httpd.service - The Apache HTTP Server.
- 1 · Loaded
- Birim dosyasının yeri ve enabled / disabled.
- 2 · Active
- active (running), inactive (dead) veya failed.
- 3 · Son log satırları
- Hata varsa ilk ipucu buradadır.

**Ana mesaj:** Servis başlamıyorsa: status → journalctl -u → servisin kendi denetimi (sudo httpd -t).

::: notes
Süre: 3 dk.
systemctl status çıktısı uzundur ama üç yere bakmanız yeter.
Birincisi Loaded satırı: birim dosyası nerede ve servis enabled mı disabled mı.
İkincisi Active satırı: active running, inactive dead ya da failed.
Üçüncüsü en alttaki log satırları: hata varsa ilk ipucu burada.
Bu bir örnek çıktı; sizin ekranınızda tarih, PID ve makine adı farklı olacak.
Paketlerin birim dosyaları /usr/lib/systemd/system altındadır; yöneticinin değişiklikleri /etc/systemd/system altına konur ve öncelik ondadır. Birim dosyası yazmayı M11'de göreceğiz.
:::

## 33. journalctl: bütün loglar tek yerde, süzgeçlerle okunur
<!-- type: diagram -->

*journald çekirdekten, servislerden ve uygulamalardan gelen mesajları toplar.*

- Çekirdek
- Servisler
- sshd, sudo
- journald
- tek depo
- -u httpd
- tek servis
- -p err
- önem düzeyi
- --since "10 min ago"
- zaman aralığı
- -b
- bu açılıştan beri
- -f
- canlı izleme
- -n 20 --no-pager
- son satırlar, pipe için
- Önem düzeyleri: -p err, 0–3 arasını gösterir
- emerg
- alert
- crit
- err
- warning
- notice
- info
- debug
- ← journalctl -p err

**Ana mesaj:** Bütün sistem logları için sudo journalctl; journal varsayılan olarak kalıcı değil (M11).

::: notes
Süre: 4 dk.
RHEL'de journald, systemd'nin bir parçası. Çekirdekten, servislerden ve sudo, sshd gibi programlardan gelen mesajları tek bir yerde toplar. Okumak için journalctl kullanırsınız.
Sağdaki altı süzgeç işin çoğunu görür: -u tek bir servis, -p önem düzeyi, --since zaman aralığı, -b bu açılıştan beri, -f canlı izleme, --no-pager ise çıktıyı pipe'a vermek için.
Alttaki ölçek önem düzeyleri: sıfır emerg en ciddi, yedi debug en ayrıntılı. -p err, sıfırdan üçe kadar olanları gösterir.
Klasik dosyalar da var: rsyslog bazı mesajları /var/log/messages ve /var/log/secure dosyalarına da yazar.
Not: Red Hat'in bilgi bankasına göre journal RHEL 7–10'da varsayılan olarak kalıcı değil; /var/log/journal yoksa kayıtlar yeniden açılışta kaybolur. Kalıcı yapmayı M11'de göreceğiz.
:::

## 34. LAB-01-05 — systemd Servisleri ve journalctl
<!-- type: lab -->

- LAB-01-05
- systemd Servisleri ve journalctl
- Süre
- 35 dk
- Ortam
- RHEL 10 (gerçek makine)
- Yetki
- sudo yetkili kullanıcı
- Tür
- Rehberli
- Bu labda
- httpd kurma; kurulu muydu kontrol etme
- start, enable ve is-active ile doğrulama
- curl ile sayfayı görme
- journalctl -u ve -p ile log süzme
- Birim dosyasını systemctl cat ile okuma
- Temizlik: durdurma ve kaldırma
- Başarı ölçütü: curl localhost 200 döndü; is-enabled enabled; temizlik sonrası servis yok ve port 80 boş.

**Ana mesaj:** curl localhost 200 döndü; is-enabled enabled; temizlik sonrası servis yok ve port 80 boş.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-01-05-systemd-and-journald.md.
Bu lab gerçek bir makine ister; linux-lab container'ında systemd yoktur.
Eğitmen notu: httpd labdan önce kuruluysa temizlikte kaldırılmaz; lab başında rpm -q httpd ile kontrol ediliyor. Kaldırmadan sonra httpd paketinin oluşturduğu apache sistem kullanıcısı kalır; bu beklenen davranış.
:::

## 35. Metin işleme
<!-- type: section -->

- BÖLÜM 06
- Küçük araçları pipe ile birleştirip büyük metinden bilgi çıkarmak.
- stdin, stdout, stderr
- Yönlendirme: >, >>, 2>, |
- grep, sed, awk ve arkadaşları
- Log satırından rapora

::: notes
Süre: 1 dk.
Altıncı bölüm: metin işleme. OpenShift'te oc get ve oc logs çıktılarını süzerken her gün bu araçları kullanacaksınız.
:::

## 36. Her sürecin üç kanalı vardır
<!-- type: diagram -->

*stdin (0) klavyeden okur; stdout (1) ve stderr (2) ekrana yazar. Yönlendirme yönü değiştirir.*

- Süreç
- ör. grep, sort
- 0 · stdin
klavye ya da < dosya
- 1 · stdout
normal çıktı
- 2 · stderr
hata mesajları
- > dosya
- stdout'u yaz (siler)
- >> dosya
- sonuna ekle
- 2> dosya
- yalnızca hatalar
- > dosya 2>&1
- ikisi aynı dosyaya
- a | b
- a'nın çıktısı b'nin girdisi
- | tee dosya
- hem ekran hem dosya

**Ana mesaj:** > hedefi sormadan sıfırlar: sort dosya > dosya içeriği siler. Başka dosyaya yazın.

::: notes
Süre: 4 dk.
Her süreç üç kanalla başlar. Standart girdi, sıfır numara: normalde klavye. Standart çıktı, bir numara: normal sonuçlar. Standart hata, iki numara: hata mesajları. İkisi de varsayılan olarak ekrana gider.
Yönlendirme bu yönleri değiştirir. Tek büyüktür dosyaya yazar ama önce dosyayı sıfırlar. Çift büyüktür sonuna ekler. 2> yalnızca hataları yönlendirir. 2>&1 hatayı da çıktının gittiği yere gönderir; sıra önemlidir.
Pipe, yani dikey çizgi, bir komutun çıktısını diğerinin girdisine bağlar. tee hem ekrana hem dosyaya yazar.
Önceki bölümdeki sorunun cevabı: sudo echo metin > /etc/dosya çalışmaz, çünkü yönlendirmeyi sudo değil sizin shell'iniz yapar. Doğrusu: echo metin | sudo tee /etc/dosya.
:::

## 37. Bir log dosyasından "en çok istek atan 5 adres"
<!-- type: diagram -->

*Her araç tek bir iş yapar; pipe onları bir üretim hattına çevirir.*

- awk '{print $1}' access.log | sort | uniq -c | sort -rn | head -n 5
- awk
- IP sütununu al
- → karışık IP listesi
- sort
- aynıları alt alta
- → sıralı IP listesi
- uniq -c
- ardışıkları say
- → sayı + IP
- sort -rn
- sayıya göre ters
- → en büyük üstte
- head -n 5
- ilk 5 satır
- → rapor

**Ana mesaj:** Zinciri parça parça kurun: her | eklemeden önce çıktıya bakın.

::: notes
Süre: 4 dk.
Gerçek bir web sunucusu erişim logunda her satırın ilk sütunu istemci IP adresidir. "En çok istek atan beş adres" sorusunun cevabı tek satırlık bir zincir.
awk yalnızca ilk sütunu alır. sort aynı IP'leri alt alta getirir; bu şart, çünkü uniq yalnızca ardışık tekrarları birleştirir. uniq -c her IP'nin kaç kez geçtiğini sayar. sort -rn sayıya göre büyükten küçüğe sıralar; -n sayısal sıralama demektir ve sayılar için her zaman kullanılmalı. head ilk beşi alır.
LAB-01-06'da bunu kurs reposundaki örnek log dosyasıyla yapacaksınız ve sonuçları kendiniz hesaplayacaksınız.
İpucu: zinciri parça parça kurun. Önce yalnızca awk, çıktıya bakın; sonra sort ekleyin. Hangi adımın beklemediğiniz sonucu ürettiğini hemen görürsünüz.
:::

## 38. Metin işleme araç kutusu
<!-- type: cards -->

- grep
- Kalıba uyan satırlar: -i -v -c -E
- sort
- -n sayısal, -r ters, -k sütun.
- uniq -c
- Ardışık tekrarı sayar; önce sort.
- wc -l
- Satır sayar; -w kelime, -c bayt.
- cut -d -f
- Ayırıcıyla sütun keser.
- awk
- Sütun ve koşul: $9 >= 500
- sed
- s/eski/yeni/g; -i dosyayı değiştirir!
- Regex
- ^ baş, $ son, . herhangi, [0-9]

**Ana mesaj:** grep kalıbı tek tırnakla yazılır; sed -i'den önce -i'siz çalıştırıp çıktıya bakın.

::: notes
Süre: 4 dk.
Sekiz araç, her biri tek bir iş. grep satır seçer; -v uymayanları, -c sayıyı, -E genişletilmiş düzenli ifadeyi verir.
sort, uniq ve wc sayma ve sıralama üçlüsü. cut ve awk sütunlarla çalışır; awk koşul da yazabilir, örneğin dokuzuncu sütun 500'den büyük olan satırlar, yani sunucu hataları.
sed kırmızı, çünkü -i seçeneği dosyayı yerinde değiştirir ve geri alma yoktur. Önce -i olmadan çalıştırıp çıktıya bakın; daha güvenlisi sed -i.yedek ile yedek almak.
Son kart düzenli ifadeler. Dikkat: shell'in yıldızı ile düzenli ifadenin yıldızı farklıdır. Bu yüzden grep kalıplarını tek tırnak içine yazıyoruz; yoksa shell kalıbı dosya adlarına açmaya çalışabilir.
:::

## 39. LAB-01-06 — Metin İşleme: grep, sed, awk, Pipe
<!-- type: lab -->

- LAB-01-06
- Metin İşleme: grep, sed, awk, Pipe
- Süre
- 35 dk
- Ortam
- RHEL 10 · linux-lab
- Yetki
- Normal kullanıcı
- Tür
- Rehberli
- Bu labda
- Yönlendirme ve stderr ayırma
- grep ile hata satırlarını bulma
- awk ile durum kodu ve boyut sütunları
- sort | uniq -c ile en çok istek atan adresler
- sed ile IP adreslerini maskeleme
- Başarı ölçütü: Rapordaki sayılar örnek log dosyasından elle doğrulandı; maskelenmiş dosyada gerçek IP kalmadı.

**Ana mesaj:** Rapordaki sayılar örnek log dosyasından elle doğrulandı; maskelenmiş dosyada gerçek IP kalmadı.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-01-06-text-processing-pipes.md; örnek log: labs/files/access.log.
Lab salt kullanıcı düzeyinde ve linux-lab'de de birebir çalışıyor.
Eğitmen notu: sort -r ile sort -rn farkını sorun; sayılar için her zaman -n kullanılmalı.
:::

## 40. SSH ve temel ağ komutları
<!-- type: section -->

- BÖLÜM 07
- Uzak makineye güvenli bağlanmak ve ağı "bak ve oku" düzeyinde tanımak.
- Parola mı, anahtar mı?
- Anahtar dosyaları ve izinleri
- scp ile dosya aktarma
- ip, ss, ping, curl

::: notes
Süre: 1 dk.
Yedinci bölüm: SSH ve temel ağ komutları. Ağ kavramlarının ayrıntısı M02'de; burada yalnızca okumayı öğreniyoruz.
:::

## 41. SSH anahtar çifti: özel anahtar sizde, genel anahtar sunucuda
<!-- type: diagram -->

*ssh-keygen iki dosya üretir; sunucu özel anahtarın genel anahtarla eşleştiğini doğrular.*

- İstemci (siz)
- ~/.ssh/
- id_ed25519
- 600 · asla paylaşılmaz
- id_ed25519.pub
- 644 · paylaşılır
- known_hosts
- 644 · sunucu parmak izleri
- Sunucu (sshd)
- authorized_keys
- 600 · genel anahtarlar
- Root'un parolayla girişi kapalıdır (PermitRootLogin prohibit-password).
- 1 · genel anahtar kopyalanır
- 2 · ilk bağlantı: parmak izi onayı
- 3 · anahtarla giriş, parola yok

**Ana mesaj:** Özel anahtar paylaşılmaz, repoya girmez; izinler fazla açıksa sshd anahtarı reddeder.

::: notes
Süre: 4 dk.
SSH iki taraflı: bağlantıyı başlatan istemci, yani ssh komutu, ve bağlantıyı kabul eden sunucu, yani sshd servisi.
Parola yerine anahtar çifti kullanıyoruz. ssh-keygen iki dosya üretir: özel anahtar sizde kalır, izni 600; genel anahtar .pub uzantılıdır ve paylaşılabilir. Genel anahtar sunucuda hedef kullanıcının authorized_keys dosyasına eklenir.
İlk bağlantıda sunucunun parmak izi gösterilir; yes derseniz known_hosts dosyasına kaydedilir. Sonraki bağlantılarda parmak izi değişirse SSH sizi uyarır.
"Anahtarı ekledim ama hâlâ reddediliyor" sorununun en sık nedeni izinler: ~/.ssh 700, authorized_keys 600 değilse sshd anahtarı kabul etmez.
Özel anahtar sizin dijital kimliğinizdir: e-postayla göndermeyin, ekran görüntüsünde göstermeyin, hiçbir repoya koymayın.
scp de aynı kanalı kullanır: scp dosya kullanici@sunucu:/yol. RHEL 9 ve 10'da scp arka planda SFTP protokolünü kullanır.
:::

## 42. Ağı okumak: altı komut, altı soru
<!-- type: table -->

*Bu bölüm yalnızca "bak ve oku" düzeyindedir; IP, alt ağ, yönlendirme ve DNS M02'de.*

- Komut
- Hangi soruyu cevaplar?
- Okunacak yer
- hostnamectl
- Doğru makinede miyim?
- Static hostname, Operating System
- ip -br addr
- IP adresim ne?
- lo ve asıl arayüz (eth0, ens4)
- ip route
- Trafik nereden çıkıyor?
- default via ... satırı
- ping -c 3 HEDEF
- Hedefe ulaşabiliyor muyum?
- 0% packet loss, time=
- sudo ss -tlnp
- Hangi portlar dinleniyor?
- LISTEN satırları, :22, :80
- curl -I URL
- Web servisi cevap veriyor mu?
- ilk satırdaki durum kodu

**Ana mesaj:** ping başarısız ama curl başarılıysa ağ çalışıyordur: bazı ağlar ICMP'yi engeller.

::: notes
Süre: 4 dk.
Altı komut, her biri bir soruyu cevaplıyor. hostnamectl doğru makinede olup olmadığınızı söyler. ip -br addr arayüzleri ve IP adreslerini kısa biçimde gösterir. ip route varsayılan ağ geçidini gösterir.
ping hedefe ulaşılıp ulaşılmadığını gösterir; ama bulut ortamları ICMP'yi engelleyebilir. ping başarısız olup curl başarılıysa ağ çalışıyordur.
ss -tlnp dinlenen TCP portlarını ve onları açan süreçleri gösterir; süreç adları için sudo gerekir. curl -I bir web adresinin yalnızca başlıklarını getirir; ilk satırdaki durum kodu 200, 301 ya da 404 olabilir.
Eski kaynaklarda ifconfig ve netstat göreceksiniz; RHEL'de yerlerini ip ve ss aldı.
:::

## 43. LAB-01-07 — SSH ile Uzak Bağlantı ve Temel Ağ Komutları
<!-- type: lab -->

- LAB-01-07
- SSH ile Uzak Bağlantı ve Temel Ağ Komutları
- Süre
- 25 dk
- Ortam
- RHEL 10 (gerçek makine)
- Yetki
- sudo yetkili kullanıcı
- Tür
- Rehberli
- Bu labda
- Ağ bilgilerini okuma: ip, ss, curl
- ssh-keygen ile anahtar çifti
- Genel anahtarı authorized_keys'e ekleme
- Anahtarla bağlanma ve izin hatasını görme
- scp ile dosya aktarma
- Başarı ölçütü: Anahtarla parolasız bağlantı kuruldu; izinler 700/600; özel anahtar hiçbir yere kopyalanmadı.

**Ana mesaj:** Anahtarla parolasız bağlantı kuruldu; izinler 700/600; özel anahtar hiçbir yere kopyalanmadı.

::: notes
Süre: 25 dk lab.
Lab dosyası: labs/LAB-01-07-ssh-and-basic-network.md.
Lab, makinenin kendisine localhost üzerinden SSH ile bağlanarak çalışır; ikinci bir makine gerekmez.
Eğitmen notu: izinleri bilerek bozduğumuz adımda öğrencilerin ssh -v çıktısını okumasını isteyin.
:::

## 44. Sorun giderme ve günlük operasyon
<!-- type: section -->

- BÖLÜM 08
- Üç temel hata akışı, gerçek bir senaryo ve modül challenge'ı.
- Sunucuya bağlanınca ilk beş komut
- Üç temel akış
- Belirti tablosu
- Gerçek hayat senaryosu
- LAB-01-08 ve mini proje

::: notes
Süre: 1 dk.
Son bölüm: öğrendiklerimizi sorun gidermede birleştiriyoruz.
:::

## 45. Bir sunucuya bağlandığınızda ilk beş komut
<!-- type: flow -->

- hostnamectl
- 1 · Doğru makine?
- Ad, işletim sistemi, çekirdek.
- whoami; id
- 2 · Doğru kullanıcı?
- Kim olarak, hangi gruplarla?
- systemctl --failed
- 3 · Çöken servis?
- failed durumdaki birimler.
- df -h
- 4 · Disk dolu mu?
- Kullanım yüzdesine bakın.
- journalctl -p err -b
- 5 · Hata kaydı?
- err ve daha ciddi kayıtlar.

**Ana mesaj:** Değiştirmeden önce gözle: bir yapılandırma dosyasına dokunmadan önce cp dosya dosya.yedek.

::: notes
Süre: 2 dk.
Bunu bir alışkanlık haline getirin. Bir sunucuya bağlandığınızda beş komut: hostnamectl ile doğru makinede misiniz, whoami ve id ile doğru kullanıcı mısınız, systemctl --failed ile başarısız servis var mı, df -h ile disk doluyor mu, journalctl -p err -b ile bu açılıştan beri hata var mı.
Bu beş komut salt okunur; hiçbir şeyi değiştirmez. Mini projede bu bilgileri bir rapora dönüştüreceksiniz.
:::

## 46. Üç hata mesajı, üç teşhis yolu
<!-- type: board -->

- Permission denied
- izin
- 1 · whoami, id
- 2 · ls -l dosya
- 3 · namei -l /tam/yol
- 4 · x izni var mı?
- 5 · SELinux: ls -Z (kapatma!)
- 6 · en az yetkiyle düzelt
- command not found
- komut
- 1 · yazım, büyük-küçük harf
- 2 · type komut
- 3 · dnf provides '*/bin/komut'
- 4 · betik mi? ./betik.sh
- 5 · echo $PATH
- Servis başlamıyor
- systemd
- 1 · systemctl status
- 2 · journalctl -u -n 50
- 3 · sudo httpd -t / sshd -t
- 4 · sudo ss -tlnp: port meşgul mü?
- 5 · /var/log/SERVİS/
- 6 · restart → is-active → curl

**Ana mesaj:** İlk hata mesajı çoğu zaman kök nedene en yakındır: logda son satırı değil, ilk hatayı arayın.

::: notes
Süre: 5 dk.
Bu modülde en çok karşılaşacağınız üç hata ve her biri için bir teşhis yolu.
Permission denied: önce kim olduğunuzu, sonra dosyanın izinlerini, sonra yoldaki dizinleri kontrol edin. İzinler doğruysa SELinux olabilir; kapatmayın, M11'de çözeceğiz. Düzeltirken en az yetki.
command not found: yazım mı, kurulu değil mi, PATH'te değil mi? Bulunduğunuz dizindeki bir betikse başına ./ yazın. Hangi pakette olduğunu dnf provides söyler.
Servis başlamıyor: status, sonra journal, sonra servisin kendi yapılandırma denetimi; port meşgulse ss. Düzelttikten sonra yalnızca is-active'e değil, servisin işini yaptığına da bakın: curl.
LAB-01-08 challenge'ında üçüncü akışı kendi başınıza uygulayacaksınız.
:::

## 47. Sık belirtiler ve hızlı çözümler
<!-- type: table -->

- Belirti
- Olası neden
- Çözüm
- ./betik.sh: Permission denied
- Çalıştırma izni yok
- chmod u+x betik.sh
- Gruba eklendim, erişemiyorum
- Oturum yenilenmedi
- Oturumu kapatıp açın
- Servis açılışta gelmiyor
- enable yapılmadı
- sudo systemctl enable SERVİS
- Address already in use
- Port başka süreçte
- sudo ss -tlnp; süreci durdurun
- > sonrası dosya boş
- Aynı dosyayı okuyup yazdınız
- Farklı hedef dosya
- Anahtar var, giriş reddediliyor
- ~/.ssh izinleri açık
- 700 / 600, doğru sahip
- \r: command not found
- Windows satır sonu (CRLF)
- sed -i 's/\r$//' betik.sh

**Ana mesaj:** Tablonun tamamı ders notunun 11. bölümünde; her satır bir teşhis komutuyla birlikte verilir.

::: notes
Süre: 3 dk.
Bu tablo ders notundaki belirti tablosunun özeti. Her satırı bir kez okuyalım.
En sık görülen ikisi: çalıştırma izni olmayan betik ve grup üyeliği sonrası yenilenmeyen oturum.
Son satır Windows'tan kopyalanan betiklerde çıkar: satır sonları CRLF'tir, bash \r karakterini komutun parçası sanır. file betik.sh ile görürsünüz.
dnf "This system is not registered" hatası yalnızca kayıtlı olması gereken BYOS veya yerel sistemlerde görülür; GCP PAYG imajında depolar RHUI'den gelir.
:::

## 48. Senaryo: container başlıyor, birkaç saniye sonra kapanıyor
<!-- type: flow -->

*Geliştirici "bende çalışıyor" diyor. Siz container'a girip izinlere ve loglara bakıyorsunuz.*

- oc logs
- 1 · Log
- session.db: permission denied.
- id
- 2 · Kim?
- Rastgele UID, grubu root (0).
- ls -ld
- 3 · Dizin?
- Sahibi 1001; grup yazamıyor.
- 4 · Kök neden
- Dizin UID 1001'e ait; OpenShift başka UID ile çalıştırıyor.
- 5 · Çözüm
- Image'da chgrp 0 ve chmod g=u. 777 değil, root değil.

**Ana mesaj:** Sorunun özü bir Linux sorusudur: id, ls -l ve log okumayla çözülür (M03, M08).

::: notes
Süre: 4 dk.
Gerçek bir senaryo. Ekip yeni bir uygulamayı container olarak test ortamına koymuş; container başlıyor, birkaç saniye sonra kapanıyor. Geliştirici "bende çalışıyor" diyor.
Bu modülle nasıl yaklaşırsınız? Önce log: permission denied. Sonra kim olarak çalıştığı: id, rastgele UID ve root grubu. Sonra dizinin izni: sahibi 1001, grubun yazma hakkı yok.
Kök nedeni tek cümleyle yazın: uygulama, sahibi UID 1001 olan ve gruba yazma izni vermeyen bir dizine yazmaya çalışıyor; OpenShift ise container'ı başka bir UID ile çalıştırıyor.
Doğru çözüm image'da. Yanlış çözümler: chmod 777 ve container'ı root yapmak.
Soru: Bu senaryoda geliştiricinin bilgisayarında neden çalışıyordu? Cevap: orada container image'daki kullanıcıyla, UID 1001 ile çalışıyordu.
:::

## 49. LAB-01-08 — Challenge: Başlamayan Servis
<!-- type: lab -->

- LAB-01-08
- Challenge: Başlamayan Servis
- Süre
- 15 dk
- Ortam
- RHEL 10 (gerçek makine)
- Yetki
- sudo yetkili kullanıcı
- Tür
- Challenge; adım adım rehber yok
- Bu labda
- Belirtiyi doğrulayın
- status ve journal ile ilk hatayı bulun
- Kök nedeni tek cümleyle yazın
- En az değişiklikle düzeltin
- Servisin işini yaptığını doğrulayın
- Başarı ölçütü: Servis active ve curl beklenen sayfayı döndürüyor; kök neden cümlesi ve kullanılan komutlar yazılı.

**Ana mesaj:** Servis active ve curl beklenen sayfayı döndürüyor; kök neden cümlesi ve kullanılan komutlar yazılı.

::: notes
Süre: 15 dk.
Lab dosyası: labs/LAB-01-08-broken-service-challenge.md.
Bu bir challenge: adım adım komut verilmiyor; servis başlamıyor akışını kendiniz uyguluyorsunuz.
Eğitmen notu: ipuçlarını kademeli verin; önce "status çıktısının son satırlarını okudunuz mu?", sonra "journal'daki ilk hata ne diyor?". Çözüm instructor/challenge-solutions.md dosyasında.
:::

## 50. Mini proje — Sunucu durum raporu
<!-- type: lab -->

- Mini proje
- Sunucu durum raporu
- Teslim
- komutlar.md + durum-raporu.txt
- Yer
- Kişisel repo
- Ölçüt
- Doğruluk, pipe kullanımı, okunabilirlik
- Bu labda
- İşletim sistemi adı ve sürümü
- Kök dosya sisteminin doluluk oranı
- En çok bellek kullanan 3 süreç
- Çalışan servis sayısı
- Bu açılıştan beri son 10 err kaydı
- Dinlenen TCP portları
- Başarı ölçütü: Her bilgi doğru komutla alınmış; IP, makine ve kullanıcı adları paylaşmadan önce sed ile maskelenmiş.

**Ana mesaj:** Her bilgi doğru komutla alınmış; IP, makine ve kullanıcı adları paylaşmadan önce sed ile maskelenmiş.

::: notes
Süre: 30 dk, ders sonrası da yapılabilir.
Mini proje bütün modülü birleştiriyor: altı bilgiyi komut zincirleriyle, betik yazmadan ~/durum-raporu.txt dosyasına yazıyorsunuz. Her bölümün başına echo ile okunabilir bir başlık ekleyin.
Kullandığınız komutları komutlar.md dosyasında kısa açıklamalarla teslim edin.
Dikkat: rapor IP adresi, makine adı veya kullanıcı adı içerebilir. Paylaşmadan önce sed ile x.x.x.x ve HOSTNAME gibi yer tutucularla değiştirin.
İleri isteyenler için: aynı işi ders notunun 10. bölümündeki örnekten yola çıkarak çalıştırılabilir bir betiğe çevirin.
:::

## 51. Özet: M01'de neler öğrendik?
<!-- type: closing -->

- Shell: komut + seçenek + argüman, $?, --help ve man; tek köklü dosya ağacı
- İzinler: rwx ve sekizlik gösterim; chmod 777 değil, en az yetki
- Kullanıcılar ve süreçler: useradd, -aG, sudo; önce SIGTERM, sonra SIGKILL
- Servisler ve loglar: start ile enable ayrı; journalctl -u, -p, -b
- Metin, SSH ve ağ: pipe zinciri, anahtarla giriş, ip, ss, curl
- Sıradaki: quiz.md, cheatsheet.md ve M02 Ağ temelleri.

::: notes
Süre: 3 dk.
Bugün OpenShift'in altındaki Linux temelini kurduk. Shell ile konuşmayı, dosya ağacında gezmeyi, izinleri okuyup en az yetkiyle düzeltmeyi, kullanıcı ve süreç yönetmeyi, servisleri ve logları, metin işlemeyi, SSH ve temel ağ komutlarını gördük.
Bir alışkanlık: önce gözle, sonra değiştir. Değiştirmeden önce yedek al.
Quiz soruları: rwxr-x--- kaç eder? systemctl enable servisi şimdi başlatır mı? sort ile uniq neden birlikte kullanılır? Özel anahtarın izni ne olmalı?
Kaynaklar ders notunun 15. bölümünde, 7 Aralık 2026'da kontrol edildi. Sıradaki modül M02: ağ temelleri.
:::
