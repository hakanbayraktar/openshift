# M08 — Uygulama Yapılandırması, Kalıcı Veri ve Temel Sorun Giderme: Slayt Metni ve Konuşmacı Notları

M08 destesinin (`M08-app-config-storage-troubleshooting.pptx`) slayt metinleri ve konuşmacı notları.

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. Uygulama Yapılandırması, Kalıcı Veri ve Sorun Giderme
<!-- type: cover -->

- MODÜL 08 · SEVİYE 1 — BAŞLANGIÇ
- M07'de dağıttığınız notes-api'yi üretime yaklaştırın: yapılandırmayı dışarı alın, veriyi kalıcı yapın, sağlık ve kaynak sınırları ekleyin, ölçekleyin, paketleyin ve bozulduğunda sistemli teşhis edin.
- Süre
- Teori 185 dk + lab 240 dk
- Ön koşul
- M04 · M06 · M07
- Ortam
- ENV-00 Sandbox · ENV-01 OpenShift Local
- Teşhis
- event · log · oc debug · runbook
- Ölçek ve paket
- HPA · Helm · Kustomize
- Sağlık ve kaynak
- probe · istek · limit · kota
- Kalıcı veri
- PVC · StorageClass · PV
- Yapılandırma
- ConfigMap · Secret

::: notes
Süre: 2 dk.
M08'e hoş geldiniz. M07'nin sonunda Git'ten build edilmiş, TLS'li bir Route ile yayımlanan ve rollout ile geri alabildiğiniz bir notes-api vardı. Bugün onu üretime yaklaştıracağız.
Sağdaki katmanlar modülün haritası. En altta yapılandırma, üstünde kalıcı veri, sonra sağlık ve kaynak sınırları, sonra ölçekleme ve paketleme, en üstte teşhis. Her katman bir labla biter; son iki labda kasıtlı olarak bozulmuş uygulamaları siz onaracaksınız.
Süre: teori 185 dakika, lab 240 dakika (LAB-08-05'te build beklemesi için yaklaşık 10 dakika ek). Komutlar ve bayraklar 2026-12-08'de OpenShift 4.22 belgelerinden ve oc kaynak kodundan doğrulandı; lablar henüz gerçek bir cluster'da çalıştırılmadı, çıktılar örnektir.
Soru: Çalışan bir uygulamayı üretime hazır yapmak için sizce neler eksik? Tahminleri tahtaya yazın; altı eksiği birazdan karşılaştıracağız.
:::

## 2. Çalışan uygulama, üretime hazır uygulama demek değildir
<!-- type: compare -->

*Aynı uygulama; fark, onu üretimde tanımanız ve bozulduğunda sırayla bulmanızdır.*

- M07'nin sonunda
- Yapılandırma image'da
- Ortam adı ve log düzeyi kodun içinde
- Veri geçici
- Pod yeniden başlayınca notlar kaybolur
- Sağlık denetimi yok
- Süreç çalışıyorsa Pod hazır sayılır
- Elle kurulum
- Komutlar her ortamda yeniden yazılır
- M08'in sonunda
- Yapılandırma dışarıda
- ConfigMap ve Secret ile
- Veri kalıcı
- PVC ile PostgreSQL
- Sağlık ve sınır
- Probe, istek, limit, HPA
- Sistemli teşhis
- Event, log, oc debug ve runbook

**Ana mesaj:** M04'te kavramları, M07'de dağıtımı gördünüz; bugün işletmeyi öğrenirsiniz.

::: notes
Süre: 2 dk.
M07'nin sonunda uygulamanız çalışıyordu ama üretime hazır değildi. Soldaki dört madde bunu özetliyor: yapılandırma image'ın içinde, veri Pod'un belleğinde ve her kopyada farklı, OpenShift süreç çalıştığı sürece Pod'u hazır sayıyor, ve kurulumu tek tek komutlarla yapıyorsunuz.
Sağdaki sütun bugünün hedefi. Her satır bir bölüme ve bir lab'a karşılık gelir. M04'te ConfigMap, probe ve PVC kavramlarını kind üzerinde görmüştünüz; burada OpenShift komutlarıyla gerçek uygulamaya bağlıyoruz.
Kapsam sınırı: StorageClass yönetimi M15'te, autoscaling'in derinliği M32'de, Helm ve Kustomize'ın GitOps ile kullanımı M29'da, ileri sorun giderme M36'da, oc debug node M10'da.
Soru: M07'deki notes-api'yi bir hafta sonra yeniden başlatırsanız hangi şeyi kaybedersiniz?
:::

## 3. Altı eksik, altı çözüm, yedi lab
<!-- type: cards -->

- 1 · Yapılandırma
- Image'ın dışına taşınır: ConfigMap ve Secret. LAB-08-01
- 2 · Kalıcı veri
- PVC ile PostgreSQL; yedek değildir. LAB-08-02
- 3 · Sağlık ve kaynak
- Probe, istek, limit, kota. LAB-08-03
- 4 · Ölçek
- Elle ölçekleme ve HPA. LAB-08-04
- 5 · Tekrarlanabilirlik
- Helm ve Kustomize. LAB-08-05
- 6 · Teşhis
- Event, log, oc debug. LAB-08-06 ve 07

**Ana mesaj:** Her konu önce elle (oc set), sonra bildirimsel (YAML, Helm, Kustomize) işlenir.

::: notes
Süre: 2 dk.
M07 sonundaki notes-api'nin altı eksiği vardı: yapılandırması image'da, verisi geçici, sağlığı denetlenmiyor, kaynakları belirsiz, kurulumu elle ve bozulduğunda ne yapacağınız belirsiz. Altı karta bakın: her biri bir eksiği kapatıyor ve bir labla ölçülüyor.
Sıra hep aynı: önce elle, oc set komutlarıyla; sonra bildirimsel, YAML ve Helm ve Kustomize ile. Son iki lab kasıtlı olarak bozulmuş uygulamaları onarma: önce rehberli, sonra challenge.
Bu modülün ayırt edici yanı runbook'lar: CrashLoopBackOff için RB-018, ImagePullBackOff için RB-019 ilk kez bu modülle birlikte yazıldı.
Soru: Bu altı başlıktan hangisini bugüne kadar hiç yapmadınız?
:::

## 4. Bu modülün sonunda neler yapabileceksiniz?
<!-- type: diagram -->

- H1 · Yapılandırma
- ConfigMap ve Secret bağlar; değişikliğin ne zaman yansıdığını açıklar.
- H2 · Kalıcı veri
- PVC bağlar, kalıcılığı doğrular; yedek olmadığını açıklar.
- H3 · Sağlık ve kaynak
- Probe, istek, limit kurar; belirtileri ayırt eder.
- H4 · Ölçek
- Elle ölçekler, HPA tanımlar; HPA şartlarını sayar.
- H5 · Paketleme
- Helm kurar, Kustomize overlay uygular; seçimi gerekçelendirir.
- H6 · Teşhis
- CrashLoopBackOff ve ImagePullBackOff kök nedenini bulur, giderir.
- H7 · Yöntem
- Teşhis sırasını uygular; önce oku, sonra değiştir ilkesine uyar.

**Ana mesaj:** Her hedef bir labla ölçülür: H1 → LAB-08-01 ... H6 ve H7 → LAB-08-06, LAB-08-07.

::: notes
Süre: 1 dk.
Yedi hedef, fiillere dikkat edin: bağlar, açıklar, kurar, ayırt eder, ölçekler, seçer, bulur, uygular. Her biri bir labla ölçülüyor ve quizde karşılığı var.
İzlenebilirlik: H1 LAB-08-01'de, H2 LAB-08-02'de, H3 LAB-08-03'te, H4 LAB-08-04'te, H5 LAB-08-05'te, H6 ve H7 LAB-08-06 ve LAB-08-07'de.
Bu modülde cluster-admin gerekmez; her şeyi kendi projenizde developer yetkisiyle yapacaksınız. İki isteğe bağlı ENV-01 adımı kubeadmin ister ve ayrıca işaretlidir.
Soru: Bu yedi hedeften hangisi bugünkü işinizde en çok işinize yarayacak?
:::

## 5. Altı durak, yedi lab
<!-- type: chevrons -->

*Her durak bir lab ile biter; sıra konu anlatımı → demo → lab.*

- Yapılandırma
- ConfigMap, Secret
- Kalıcı veri
- PVC, RWO, yedek
- Sağlık, kaynak
- Probe, limit, kota
- Ölçek
- Elle ve HPA
- Paketleme
- Helm, Kustomize
- Teşhis
- Event, log, debug
- LAB-08-01
- LAB-08-02
- LAB-08-03
- LAB-08-04
- LAB-08-05
- LAB-08-06 · 07

**Ana mesaj:** İki blok: Blok 1 yapılandırma, veri, sağlık; Blok 2 ölçek, paketleme, teşhis.

::: notes
Süre: 1 dk.
Altı durak, yedi lab; iki gün ya da iki uzun yarım gün. Sıra hep aynı: kavram, eğitmen demosu, rehberli lab.
Zamanlama notu: LAB-08-07 kısaltılmaz, modülün en değerli labıdır. LAB-08-05'in iki build beklemesi boşa geçirilmez; ilk build sırasında kalan anlatıma, ikinci build sırasında Helm ve Kustomize tablosuna geçilir.
Hazırlık: ENV-01 öğrencilerinin izlemesi LAB-08-04'ten önce açık olmalı; Sandbox öğrencileri M07 kalıntılarını silmiş olmalı. Helm CLI kurulumu ödev.
Soru: Sandbox mı, OpenShift Local mı kullanıyorsunuz ve M07'den kalan nesneniz var mı?
:::

## 6. ENV-00 mı, ENV-01 mi? Depolama, kota ve metrik farkı
<!-- type: compare -->

*Sandbox değerleri şablondan alındı; kendi projenizde oc describe ile görün.*

- ENV-00 · Developer Sandbox
- StorageClass
- Doğrulanmalı: oc get storageclass
- Kota
- compute-deploy 3 CPU · en çok 10 PVC
- LimitRange
- İstek 10m/64Mi · limit 1000m/1000Mi
- Metrikler
- Beklenir; canlı doğrulanmalı
- ENV-01 · OpenShift Local
- crc-csi-hostpath-provisioner · Retain
- Yok; LAB-08-03 8-B isteğe bağlı
- Yok; resources yazılmazsa sınır yok
- İzleme kapalı; LAB-08-04 için açılır
- ve

**Ana mesaj:** Önce okuyun: kota, LimitRange ve StorageClass ortamdan ortama değişir.

::: notes
Süre: 2 dk.
İki ortamda adımlar aynı, farklar bunlar. Sandbox'ta kota, LimitRange ve PVC sınırı hazır geliyor; değerler Sandbox şablonundan okundu, sizin projenizde oc describe quota ve oc describe limitrange ile görmeniz gerekir. StorageClass adı ve bağlama modu doğrulanmalı olarak işaretli.
ENV-01'de varsayılan sınıf crc-csi-hostpath-provisioner, bağlama modu WaitForFirstConsumer ve geri kazanma politikası Retain. Kota ve LimitRange yok. İzleme varsayılan olarak kapalı; LAB-08-04 için ders öncesi açılmış olmalı ve sonradan kapatılamaz.
Maliyet: GCP VM çalıştığı sürece ücretlidir; gün sonunda önce crc stop, sonra VM durdurma. Bu materyal fiyat vermez.
Soru: Projenizde LimitRange var mı? Pod'unuzun resources alanı bu yüzden dolu olabilir mi?
:::

## 7. ConfigMap: gizli olmayan yapılandırma, dört oluşturma yolu
<!-- type: table -->

*Aynı image farklı ConfigMap ile dev, test ve canlıda çalışır; yapılandırma ortamda tutulur.*

- Yol
- Komut
- Sonuç
- --from-literal
- oc create configmap notes-api --from-literal=APP_ENV=dev
- Her çift bir anahtar
- --from-file
- oc create configmap notes-api-files --from-file=motd.txt
- Dosya adı anahtar, içerik değer
- YAML
- kind: ConfigMap, data: bölümü
- Sayılar tırnaklı yazılır: "200"
- oc set data
- oc set data configmap/notes-api APP_ENV=test
- Ekler, değiştirir, ANAHTAR- siler
- Tırnaksız 200 yazarsanız API sunucusu nesneyi reddeder: ConfigMap değerleri metindir.

**Ana mesaj:** ConfigMap gizli değildir: view rolü olan herkes okur.

::: notes
Süre: 3 dk.
Önce neden: yapılandırmayı image'a gömmek her ortam için ayrı build demektir. On iki faktörlü uygulama yaklaşımının üçüncü ilkesi bunu söyler: yapılandırma ortamda tutulur.
Dört oluşturma yolu var. from-literal komut satırından anahtar değer verir; from-file dosya adını anahtar, içeriği değer yapar; YAML ile aynı nesneyi yazarsınız ve sayı gibi görünen değerleri tırnak içine almak zorundasınız; oc set data OpenShift'e özgüdür, anahtar ekler, değiştirir ya da sonuna tire koyarak siler.
Lab sırasında oc get configmap dash o yaml ile değerlerin düz metin göründüğünü göstereceksiniz. Parolayı ConfigMap'e koymayın: view rolü okur.
Soru: Parolayı ConfigMap'e koysak ne olurdu? Kim okuyabilirdi?
:::

## 8. ConfigMap ve Secret Pod'a iki yoldan girer
<!-- type: diagram -->

*Yol, uygulamanın yapılandırmayı nereden okuduğuna göre seçilir.*

- ConfigMap · Secret
- notes-api · notes-db
- env · envFrom · secretKeyRef
- volume · configmap | secret
- Ortam değişkenleri
- container başlarken okunur
- Dosyalar
- her anahtar bir dosya
- Ortam değişkeni
- Uygulama ayarı env'den okuyorsa
- Volume
- Uygulama bir yapılandırma dosyası okuyorsa
- Secret için dosya
- Genellikle daha güvenli; env sızabilir

**Ana mesaj:** notes-api ayarlarını ortam değişkeninden okur; nginx.conf gibi dosyalar volume ister.

::: notes
Süre: 4 dk.
Bu şema modülün en önemli çizimlerinden biri. Solda kaynak: ConfigMap ve Secret nesneleri. Sağda Pod'un içinde iki farklı sonuç: ortam değişkenleri ve dosyalar.
Üst yol: tek tek valueFrom ile configMapKeyRef ya da secretKeyRef, ya da envFrom ile bütün anahtarlar. Alt yol: volume; her anahtar bağlama dizininde bir dosya olur. OpenShift'te iki komut YAML yazdırmadan yapar: oc set env dash dash from ve oc set volume dash dash add.
Seçim kuralı: notes-api ayarlarını ortam değişkeninden okur, o yüzden env; bir nginx.conf ya da application.properties gibi dosya bekleyen uygulama volume ister. Secret'ta dosya genellikle daha güvenlidir çünkü ortam değişkenleri hata ayıklama çıktılarına ve alt süreçlere sızar; ama PostgreSQL gibi hazır image'lar kimliği ortam değişkeninden bekler.
İki komut da Pod şablonunu değiştirir, yani yeni bir rollout başlatır.
Soru: Uygulamanız parolayı yalnızca ortam değişkeninden okuyorsa hangi yolu seçersiniz?
:::

## 9. ConfigMap değişince Pod yeni değeri ne zaman görür?
<!-- type: diagram -->

*ConfigMap ile ilgili en sık yanlış anlaşılan konu: üç yol, üç farklı davranış.*

- Ortam değişkeni
- env · envFrom
- değişti
- Eski değer sürer
- Yeni değer
- yeniden başlayınca
- oc rollout restart
- Volume
- dosya olarak
- Kubelet eşitler (~1 dk)
- Dosya güncel
- dosyayı okursa
- Okumuyorsa restart
- Volume + subPath
- tek dosya
- Hiç güncellenmez
- restart şart

**Ana mesaj:** Emin olmanın yolu: oc rollout restart; subPath için tek yol budur.

::: notes
Süre: 4 dk.
Bu tablo sınıfa önce tahmin ettirilir. Üç satır, üç davranış.
Ortam değişkeni: çalışan süreçte değişmez. Kubelet değişkenleri her container başlatılışında yeniden üretir; yani container liveness, OOMKilled ya da çökme yüzünden aynı Pod içinde yeniden başlarsa yeni değeri okur. Bu yüzden bazı kopyalar yeni, bazıları eski değerle çalışabilir; tutarlı sonuç için oc rollout restart.
Volume: dosya bir süre sonra kendiliğinden güncellenir; gecikme kubelet eşitleme aralığı artı önbellek süresi kadardır, genellikle bir dakika civarı. Uygulama dosyayı yeniden okumuyorsa yine restart gerekir.
Volume ile subPath: hiç güncellenmez. LAB-08-01 Adım 5'teki iki dakikalık beklemede bu istisnayı anlatın.
İpucu: Helm chart'larında checksum annotation'ı ve Kustomize configMapGenerator bu sorunu çözer; Blok 2'de göreceğiz.
Soru: Test ortamında ConfigMap değişti ama bir kopya hâlâ eski değeri söylüyor. Neden?
:::

## 10. oc set env --from envFrom değildir; immutable kilitler
<!-- type: compare -->

*İkisi de Pod şablonunu etkiler; hangi kapıdan girdiğini bilmek teşhisi kısaltır.*

- oc set env --from=configmap/AD
- Tek tek başvuru
- O anki her anahtar için configMapKeyRef
- Yeni anahtar gelmez
- Komutu yeniden çalıştırmak gerekir
- Ad dönüşümü
- database-user → DATABASE_USER
- Kaynağı görmek
- oc set env --list
- envFrom ve immutable
- envFrom: hepsi birden
- Her anahtar aynı adla değişken olur
- --list göstermez
- oc describe pod: Environment Variables from
- immutable: true
- Veri değişmez; yeni ad, yeni ConfigMap
- Kazanç
- Kubelet izlemeyi bırakır, yanlış değişiklik olmaz
- ve

**Ana mesaj:** ConfigMap'e eklediğiniz yeni anahtar Pod'a gelmediyse önce bu iki tuzağa bakın.

::: notes
Süre: 2 dk.
Soldaki komut sık kullanılıyor ama adı yanıltıcı. oc set env dash dash from, ConfigMap'in o anki anahtarlarının her biri için Deployment'a ayrı bir configMapKeyRef girdisi ekler. Bu envFrom değildir: ConfigMap'e sonradan eklenen anahtar, komutu yeniden çalıştırmadıkça Pod'a gelmez. Değişken adı da anahtardan türetilir: büyük harf, tire ve nokta alt çizgi olur.
Sağda envFrom: bütün anahtarlar toplu gelir ama oc set env list bunları göstermez; onları görmek için oc describe pod içindeki Environment Variables from satırına bakın.
Immutable ConfigMap'te veri değiştirilemez; değiştirmek için yeni adla yeni ConfigMap oluşturup Deployment'ı ona yönlendirirsiniz. Bu modülde kullanılmaz, kavramı bilmeniz yeterli.
Soru: ConfigMap'e yeni bir anahtar ekledim, Pod'da görünmüyor. İlk iki şüphelinizi söyleyin.
:::

## 11. Secret: ConfigMap'in hassas veri için kardeşi
<!-- type: table -->

*Bağlama yolları ConfigMap ile aynıdır; fark erişim denetimi ve gösterimde.*

- Tür (type)
- Komut
- Kullanım
- Opaque
- oc create secret generic AD --from-literal=…
- Uygulama parolası, API anahtarı (notes-db)
- kubernetes.io/tls
- oc create secret tls AD --cert=… --key=…
- TLS sertifikası ve özel anahtar
- …/dockerconfigjson
- oc create secret docker-registry AD …
- Kimlik isteyen registry'den image çekmek
- basic-auth, ssh-auth
- oc create secret generic … --type=…
- Git kaynağı gibi build kimlikleri (M28)
- notes-db anahtarları: database-user, database-password, database-name; aynı Secret API'yi ve veritabanını besler.

**Ana mesaj:** view rolü Secret okuyamaz; volume olarak bağlanırsa node'da diske değil belleğe (tmpfs) yazılır.

::: notes
Süre: 2 dk.
Secret, ConfigMap'in kardeşi. Bağlama yolları aynı: secretKeyRef, envFrom secretRef ya da volume. Farklar: rol tabanlı erişimde ayrı tutulur, yani view rolü Secret okuyamaz; Console'da değerler gizli gösterilir; volume olarak bağlandığında node'da diske değil belleğe, tmpfs'e yazılır.
Dört tür var. Opaque genel amaçlı, notes-db böyle. tls sertifika ve anahtar çifti. dockerconfigjson image çekme kimliği; birazdan göreceğiz. basic-auth ve ssh-auth build kimlikleri için, M28'de.
notes-db Secret'ını openssl rand ile üretilmiş bir parolayla oluşturacaksınız; parola ne ekrana ne kabuk geçmişine düşer. Üç anahtar adı OpenShift'in postgresql şablonuyla aynıdır.
Soru: Secret ile ConfigMap arasındaki iki pratik fark nedir?
:::

## 12. Base64 şifreleme değildir
<!-- type: diagram -->

*Secret okuma yetkisi olan herkes değeri çözer; koruma erişim denetimindedir.*

- Örnek çıktı · yalnızca kullanıcı adı
- oc get secret notes-db -o jsonpath='{.data.database-user}'
- bm90ZXM=
- ... | base64 -d
- notes
- oc extract secret/notes-db --keys=database-user --to=-
- Elle base64 yaparken echo kullanmayın: satır sonu da kodlanır. printf '%s' ya da --from-literal.
- Kodlama, şifreleme değil
- base64 yalnızca ikili veriyi metne çevirir
- Koruma: RBAC
- Erişim rolleri ve yöneticinin etcd şifrelemesi
- Git'e konmaz
- Sırları saklama yolları M33'te
- oc create secret generic notes-db --from-literal=database-password="$(openssl rand -base64 18)"

**Ana mesaj:** Parola ekrana yazdırılmaz, Git'e konmaz, oc get secret -o yaml paylaşılmaz.

::: notes
Süre: 3 dk.
M04'te gördünüz, burada OpenShift'te bir kez daha kanıtlıyoruz. Soldaki terminal örnek çıktıdır ve yalnızca kullanıcı adını çözer: bm90ZXM eşittir, base64 çözülünce notes. Parolayı ekrana yazdırmayın; sınıfta da yazdırmayın.
Mesaj: base64 yalnızca ikili veriyi metin olarak taşımanın bir yoludur. Secret'ın korunması RBAC'a ve cluster yöneticisinin etcd şifrelemesine bağlıdır. Bu yüzden oc get secret dash o yaml çıktısı paylaşılmaz; Secret YAML'ı Git'e konmaz.
Sık hata: parolayı elle base64'lerken echo kullanmak. Echo satır sonunu da kodlar ve uygulama yanlış parola der. Çözüm dash dash from literal ya da stringData; elle base64 gerekiyorsa printf.
Alttaki komut parolayı hiçbir yere yazdırmadan üretir: dolar parantez komutun çıktısını yerinde kullanır.
Soru: Bir arkadaşınız Secret'ı Git'e koydu ve silip yeni commit attı. Parola güvende mi?
:::

## 13. Secret anahtarı ile değişken adı farklıysa secretKeyRef
<!-- type: diagram -->

*PostgreSQL image'ı POSTGRESQL_USER bekler; Secret'ta anahtar database-user.*

- database-user
- POSTGRESQL_USER
- database-password
- POSTGRESQL_PASSWORD
- database-name
- POSTGRESQL_DATABASE
- secretKeyRef
- Secret notes-db
- üç anahtar
- Dosya olarak
- --default-mode=0400; dosyalar -r--r----- görünür
- Değişken adı dönüşümü
- database-user → DATABASE_USER (oc set env --from)

**Ana mesaj:** oc set env --from adı kendisi türetir; farklı ad için YAML'da valueFrom.secretKeyRef yazılır.

::: notes
Süre: 3 dk.
Soldaki üç kutu Secret'taki anahtarlar, sağdakiler PostgreSQL image'ının beklediği değişken adları. Adlar farklı olduğu için oc set env dash dash from burada işe yaramaz; YAML'da valueFrom altında secretKeyRef yazarsınız. LAB-08-02 bu bağlamayı bir yama dosyasıyla yapar.
Alttaki iki kart: Secret'ı dosya olarak bağlarsanız dash dash default mode ile izinleri daraltabilirsiniz. OpenShift Pod'ları rastgele UID ve projenin fsGroup değeriyle çalıştırdığı için dosyalar gruba okunabilir görünür; sıfır dört sıfır sıfır istediğinizde eksi r eksi eksi r eksi eksi eksi eksi eksi görmeniz beklenir. Bu kaynak koddan doğrulandı, canlı kümede henüz görülmedi.
Dosya mı değişken mi: dosya genellikle daha güvenli, ama hazır image'lar çoğu zaman değişken bekler.
Soru: Secret'taki anahtar adını database-pass yazarsanız Pod hangi durumda kalır?
:::

## 14. Özel registry: pull secret ve servis hesabı
<!-- type: diagram -->

*Kimlik eksikse belirti ImagePullBackOff; event'te unauthorized ya da authentication required.*

- Secret
- dockerconfigjson
- ServiceAccount
- default · imagePullSecrets
- Pod
- image çekmeyi dener
- Registry
- quay.io · özel depo
- oc create secret docker-registry my-registry --docker-server=quay.io --docker-username=… --docker-password=…
- oc secrets link default my-registry --for=pull
- registry.redhat.io
- Cluster'ın global pull secret'ı kullanılır
- En az yetki: image çekme secret'ını yalnızca gereken servis hesabına bağlayın; default hesaba her kimliği eklemek projenin tüm Pod'larına verir.

**Ana mesaj:** Gerçek token'ı komut geçmişine yazmayın; salt okunur robot hesabı kullanın.

::: notes
Süre: 3 dk.
Sıra: bir kimlik Secret'ı oluşturursunuz, onu Pod'un servis hesabının imagePullSecrets listesine bağlarsınız, kubelet image çekerken bu kimliği kullanır. Üstteki dört kutu bu zinciri gösteriyor.
Parola yerine registry'nin verdiği robot hesap token'ını kullanın ve gerçek token'ı kabuk geçmişine yazmayın; M06'daki read dash rs yöntemi geçerli. Alternatif: Deployment'ın Pod şablonuna doğrudan imagePullSecrets yazmak.
Kimlik eksikse Pod ImagePullBackOff'a düşer ve event'te unauthorized ya da authentication required görürsünüz; bunu LAB-08-07'de ve RB-019'da tekrar göreceğiz. registry.redhat.io için cluster genelindeki global pull secret kullanılır; notes-db image'ı bu yüzden sizden bir şey istemeden çekilir.
Güvenlik: default servis hesabına her registry kimliğini eklemek projedeki her Pod'a o kimliği verir.
Soru: Pull secret'ı oluşturdunuz ama Pod hâlâ unauthorized alıyor. Hangi halkayı kontrol edersiniz?
:::

## 15. Demo D1: aynı ConfigMap, iki bağlama, iki sonuç (6 dk)
<!-- type: flow -->

*Önce tahmin, sonra kanıt: ortam değişkeni Pod başlarken okunur.*

- oc get cm
- 1 · Tahmin ettirin
- ConfigMap değişince ne olacak? Sınıf yazsın.
- set env · set volume
- 2 · env ve volume
- Aynı ConfigMap iki Deployment'a bağlı.
- oc set data
- 3 · Değeri değiştirin
- Bir dakika bekleyin: dosya yenilenir.
- rollout restart
- 4 · Restart
- Env yalnız yeni Pod ile değişir.

**Ana mesaj:** Demo bitince öğrenciler LAB-08-01'e başlar; oc get secret -o yaml göstermeyin.

::: notes
Süre: 6 dk.
Eğitmen demosu D1, altı dakika. Sınıfa önce tahmin ettirin: ConfigMap'i değiştirirsem hangisi güncellenir?
Sırayla: aynı ConfigMap'i bir Deployment'ta ortam değişkeni, ötekinde volume olarak bağlayın. oc set data ile bir değeri değiştirin; ortam değişkeninin eski kaldığını, bir iki dakika içinde dosyanın güncellendiğini gösterin. Sonra oc rollout restart ile ortam değişkenini yenileyin.
Mesaj: ortam değişkeni Pod başlarken okunur; değişiklik için yeniden başlatma gerekir. D1 ve D2'de oc get secret dash o yaml göstermeyin; ekranda parola ya da kimlik bilgisi olmasın. Çıktılar örnektir.
Soru: Hangi Deployment'ta değer güncellendi ve hangisinde güncellenmedi? Neden?
:::

## 16. LAB-08-01 — Uygulamada ConfigMap ve Secret
<!-- type: lab -->

- LAB-08-01
- Uygulamada ConfigMap ve Secret
- Süre
- 35 dk
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- ConfigMap'i literal ve dosyadan oluşturun
- oc set env ile ortam değişkeni olarak bağlayın
- Değeri değiştirin: env yansımaz, dosya yansır
- oc rollout restart ile uygulayın
- notes-db Secret'ını oluşturun, base64'ü çözün
- Secret'ı 0400 izinle dosya olarak bağlayın
- Başarı ölçütü: API yeni APP_ENV değerini gösterir; env yeniden başlatmadan önce eski kaldı; Secret üç anahtarlı ve değerler ekranda yok.

**Ana mesaj:** API yeni APP_ENV değerini gösterir; env yeniden başlatmadan önce eski kaldı; Secret üç anahtarlı ve değerler ekranda yok.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-08-01-configmap-secret-in-apps.md. Başlangıç durumu bölümü önemli: M07'den kalan kanarya nesneleri varsa ya da M07 temizlenmişse hızlı kurulum bloğu sınıfı aynı noktaya getirir; build 2 ile 5 dakika sürebilir, bu sırada ConfigMap oluşturma yollarını anlatın.
Adım 5'teki iki dakikalık volume beklemesinde subPath istisnasını anlatın. En sık hatalar: ConfigMap'i değiştirip Pod'un kendiliğinden güncellenmesini beklemek, Secret'ı elle base64'leyip satır sonu eklemek.
Kısaltılabilir: Adım 7 (Secret volume). Challenge'lar ödeve kaydırılabilir. ENV-01 öğrencileri bu labta lab08-notes projesini açar.
Soru: Adım 4'te env neden değişmedi ve bunu hangi komutla kanıtladınız?
:::

## 17. Pod geçicidir, veri için PVC gerekir
<!-- type: compare -->

*M03'te gördünüz; notes-api'de durum daha da kötü: not belleğe yazılıyor.*

- Container'ın yazılabilir katmanı
- Geçici
- Pod silinince, yeniden zamanlanınca, rollout'ta gider
- notes-api bellekte tutar
- Süreç yeniden başlayınca notlar kaybolur
- Kopyalar ayrışır
- Her kopyanın notları farklıdır
- Her rollout sıfırlar
- Yeni container, boş dosya sistemi
- PersistentVolumeClaim
- Pod'dan bağımsız
- PVC silinmedikçe veri durur
- volumeMount ile bağlanır
- Container'a bir dizin olarak görünür
- Siz boyut ve mod istersiniz
- 1Gi, ReadWriteOnce
- Disk teknolojisini yönetici seçer
- StorageClass yönetimi M15

**Ana mesaj:** Siz yalnızca “1 GiB, tek node'dan yazılabilir disk” dersiniz; gerisini sağlayıcı yapar.

::: notes
Süre: 2 dk.
M03'te gördünüz: container'ın yazılabilir katmanı geçicidir. Pod silinince, yeniden zamanlanınca ya da yeni bir rollout'ta yeni container doğar ve eski dosyalar gider. notes-api'de durum daha kötü çünkü notları bellekte tutuyor: süreç yeniden başlayınca notlar kayboluyor ve iki kopyanın notları birbirinden farklı.
Çözüm bir kalıcı birim talebi, PVC. Geliştirici gözüyle: bir boyut ve erişim modu istersiniz; varsayılan StorageClass'ın sağlayıcısı bu talebi karşılayan bir PersistentVolume üretip PVC'ye bağlar. Diskin nerede ve hangi teknolojiyle tutulduğunu yönetici seçer; o konu M15'te.
Soru: İki kopyalı bir notes-api'de bellekte tutulan notları kullanıcı nasıl görürdü?
:::

## 18. PVC → StorageClass → PV: bağlanma ve geri kazanma
<!-- type: diagram -->

*PV'yi siz değil sağlayıcı üretir; PVC silinince PV'nin akıbetini reclaimPolicy belirler.*

- Pod
- volumeMount
- PVC notes-db
- 1Gi · ReadWriteOnce
- PV
- sağlayıcı üretir
- Disk
- node üzerinde
- StorageClass (varsayılan)
- provisioner · volumeBindingMode · reclaimPolicy
- sınıfı seçer
- PV üretir
- Pending
- zamanlanınca
- Bound
- PVC silinir
- Retain: PV Released, veri diskte
- Delete: PV ve disk silinir, veri gider

**Ana mesaj:** OpenShift Local'da reclaimPolicy Retain: PVC gider, PV Released kalır, veri diskte durur.

::: notes
Süre: 4 dk.
Bu şema geliştirici bakışıyla depolamanın tamamı. Üst sıra: Pod, PVC'yi volumeMount ile kullanır; PVC bir PV'ye bağlanır; PV bir diskin üzerindedir. Altta StorageClass: PVC'de storageClassName yazmazsanız varsayılan sınıf seçilir, sınıfın sağlayıcısı PV'yi üretir.
Alt sıra yaşam döngüsü. PVC önce Pending olabilir; bağlama modu WaitForFirstConsumer ise PVC'yi kullanan Pod zamanlanınca Bound olur; bu normaldir ve OpenShift Local'ın varsayılanıdır. PVC silinince PV'nin akıbetini reclaimPolicy belirler: Delete ise PV ve disk silinir, veri kalıcı olarak gider; bulut sağlayıcılarında genelde varsayılan budur. OpenShift Local Retain kullanır: PV Released durumunda kalır, veri node'da durur ama yeni PVC ona kendiliğinden bağlanmaz.
Normal kullanıcı StorageClass'ları okuyabilir ama değiştiremez; Sandbox'ta okuma izni doğrulanmalı. Komutlar: oc get pvc, oc describe pvc, oc get storageclass.
Soru: PVC'niz Pending, Pod da Pending. Önce hangisine bakarsınız?
:::

## 19. PVC neden Pending kalır? Event'i okuyun
<!-- type: table -->

*PVC'si Pending olan bir Pod da Pending kalır: önce PVC'ye, sonra Pod'a bakın.*

- Neden
- oc describe pvc event'inde
- Ne yapılır
- WaitForFirstConsumer
- waiting for first consumer to be created
- Normal; Pod zamanlanınca bağlanır
- Varsayılan sınıf yok
- no storage class is set
- storageClassName seçin ya da yöneticiye bildirin
- Kota doldu
- exceeded quota: storage
- Kullanılmayan PVC'leri silin (Sandbox: en çok 10)
- Erişim modu desteklenmiyor
- Sağlayıcı hatası (ör. RWX)
- Desteklenen modu seçin; ayrıntı M15
- Sağlayıcı arızası
- ProvisioningFailed
- Yöneticiye eskale edin

**Ana mesaj:** Pending her zaman hata değildir: WaitForFirstConsumer'da beklenen durumdur.

::: notes
Süre: 3 dk.
Pending her zaman hata değil. Tablo beş nedeni ve event'te aranacak ifadeyi veriyor. Birinci satır normaldir: WaitForFirstConsumer bağlama modunda PVC, onu kullanan Pod zamanlanana kadar Pending kalır; D2'de bunu canlı göstereceğiz.
Diğerleri gerçek sorunlar: varsayılan StorageClass yok, depolama kotası doldu (Sandbox'ta en çok 10 PVC ve toplam 80 GiB istek, şablondan okundu; canlı projede oc describe quota storage ile görün), erişim modu desteklenmiyor, sağlayıcı arızası. Sağlayıcı arızasında kullanıcı yapabileceği bir şey yok; yöneticiye eskale edilir.
Önemli ayrıntı: PVC Pending ise onu kullanan Pod'un event'inde pod has unbound immediate PersistentVolumeClaims görürsünüz. Sıra: önce PVC, sonra Pod.
Soru: PVC Pending ve event'te waiting for first consumer yazıyor. Müdahale gerekir mi?
:::

## 20. RWO volume + RollingUpdate = kilitlenme; çözüm Recreate
<!-- type: diagram -->

- RollingUpdate + RWO
- Node 1: eski Pod · volume bağlı · çalışıyor
- Node 2: yeni Pod · ContainerCreating
- Multi-Attach error
- Yeni Pod hazır olmadan eski kapanmaz; yeni Pod volume'ü bağlayamaz. Rollout kilitlenir.
- Recreate
- 1 · Eski Pod kapanır
- 2 · Volume serbest kalır
- 3 · Yeni Pod başlar ve bağlar
- Bedel: her güncellemede kısa kesinti.
- Aynı node'da iki kopya aynı veri dizinine yazıp veritabanını bozabilir; tek yazar için ReadWriteOncePod (M15).

**Ana mesaj:** Veritabanı Deployment'ı asla birden fazla kopyaya ölçeklenmez: RWO bir node sınırıdır.

::: notes
Süre: 4 dk.
Veritabanı Deployment'ında iki tuzak var. Birincisi RollingUpdate ile çakışma, şemanın solu. RollingUpdate önce yeni Pod'u açar, o hazır olunca eskisini kapatır. Yeni Pod başka bir node'a düşerse RWO volume eski Pod'un node'unda bağlı olduğu için yeni Pod ContainerCreating'de takılır ve event'te Multi-Attach error görürsünüz; eski Pod da yeni Pod hazır olmadan kapanmaz. Rollout kilitlenir.
Çözüm strategy type Recreate, şemanın sağı: önce eski Pod kapanır, volume serbest kalır, sonra yeni Pod açılır. Bedeli kısa bir kesinti; notes-db bu yüzden Recreate kullanır.
İkincisi aynı node'da iki kopya: RWO bir node sınırıdır, Pod sınırı değildir. Tek node'lu OpenShift Local'da iki PostgreSQL Pod'u aynı volume'ü bağlayıp aynı veri dizinine yazabilir. Bir veritabanı Deployment'ını asla birden fazla kopyaya ölçeklemeyin.
Kümelenen veritabanları için doğru nesne StatefulSet: her kopyaya sabit ad ve volumeClaimTemplates ile kendi PVC'si; ama çoğaltmayı veritabanı ya da bir Operator yönetir. Seviye 1'de tek kopyalı Deployment, Recreate ve PVC yeterli.
Soru: Veritabanı Deployment'ını RollingUpdate ile güncellersek ne olur?
:::

## 21. notes-app: üç bileşen, bir ConfigMap, bir Secret, bir PVC
<!-- type: diagram -->

- notes-frontend
- ön yüz · Deployment
- notes-api
- Python API · /healthz · /readyz
- notes-db
- PostgreSQL · Recreate
- HTTP
- SQL
- ConfigMap notes-api
- APP_ENV · LOG_LEVEL · MAX_NOTE_LENGTH · POSTGRESQL_HOST · POSTGRESQL_PORT
- Secret notes-db
- database-user · database-password · database-name
- PVC
- 1Gi · RWO
- Secret'ı hem API hem veritabanı kullanır; frontend yalnızca API'ye konuşur. Frontend LAB-08-05'te gelir.

::: notes
Süre: 3 dk.
Modülün örnek uygulaması notes-app ve üç bileşeni var. notes-frontend ön yüz; notes-api Python API'si, sağlık için healthz, hazır olma için readyz uç noktası var ve notları saklıyor; notes-db PostgreSQL, bir PVC ve Recreate stratejisiyle.
Altta üç yapılandırma nesnesi. ConfigMap notes-api uygulama ayarlarını ve veritabanı adresini taşır. Secret notes-db üç anahtar taşır ve hem API'yi hem veritabanını besler: API bağlanmak için, veritabanı kullanıcıyı ve parolayı oluşturmak için. PVC veritabanının veri dizinidir.
İlerleyiş: LAB-08-01'de ConfigMap ve Secret, LAB-08-02'de veritabanı ve PVC, LAB-08-03'te probe ve kaynaklar, LAB-08-04'te HPA, LAB-08-05'te frontend ve Helm ile Kustomize eklenir.
Soru: Parolayı değiştirmek istesek hangi iki nesneyi ve hangi iki Deployment'ı güncellemek gerekir? (LAB-08-02 Challenge 3'ün ipucu.)
:::

## 22. PVC silmek yıkıcıdır: üç şey bilin
<!-- type: cards -->

- Geri alınamaz
- Delete politikasında PV ve disk de silinir; veri kalıcı gider.
- pvc-protection
- Pod kullanırken silme isteği Terminating bekler; Pod gidince tamamlanır.
- Manifest ve Helm
- oc delete -k PVC'yi de siler; Helm keep annotation'ıyla bırakır.

**Ana mesaj:** Silmeden önce oc whoami ve oc project -q; notları dışarı alın.

::: notes
Süre: 2 dk.
PVC silmek yıkıcı bir işlem. Üç şey bilin. Birincisi geri alınamaz: reclaimPolicy Delete ise PV ve alttaki disk de silinir. OpenShift Local'da Retain olduğu için PV Released kalır, ama geri almak yönetici işidir.
İkincisi, bir Pod PVC'yi kullanırken silme isteği Terminating durumunda bekler; buna pvc-protection sonlandırıcısı denir, Pod gidince silme tamamlanır.
Üçüncüsü araçlar: oc delete dash k ve oc delete dash f manifest dizinindeki PVC'yi de siler. Helm ise notes-app chart'ındaki PVC'yi resource-policy keep annotation'ı sayesinde uninstall sırasında bırakır; LAB-08-05'te göreceksiniz.
Soru: Silmeden önce hangi iki komutu çalıştırırdınız?
:::

## 23. Kalıcı depolama yedek değildir
<!-- type: diagram -->

- PVC Pod'un ölümüne karşı korur; yedek yerine geçmez
- PVC korur
- Pod silinir ya da yeniden oluşur
- Rollout, yeni container
- Yeniden zamanlama
- PVC korumaz
- PVC silinir (Delete politikası)
- DROP TABLE, uygulama hatasıyla bozulan veri
- Depolama arızası, Sandbox hesabının silinmesi
- pg_dump
- veritabanı dökümü
- Volume snapshot
- depolama katmanı
- OADP / Velero
- proje yedeği · M35

**Ana mesaj:** Yedek: verinin başka yerde, zamanda geriye dönülebilir bir kopyasıdır.

::: notes
Süre: 2 dk.
Bu modülün vurgulanması gereken uyarısı. PVC, Pod yeniden başladığında verinin kalmasını sağlar; yedeklemez. Yeşil kutu korunan durumlar: Pod silinir, rollout, yeniden zamanlama. Kırmızı kutu korunmayanlar: aynı PVC'deki bir DROP TABLE, uygulama hatasıyla bozulan veri, yanlışlıkla silinen PVC, depolama arızası, ve Sandbox hesabının süresi dolması; Sandbox'taki verinizin yedeği yoktur.
Yedek, verinin başka bir yerde ve zamanda geriye dönülebilir bir kopyasıdır. Üç yol: veritabanı dökümü pg_dump, volume snapshot, OADP ya da Velero ile proje yedeği; ayrıntı M35. Bu modülde yedek almıyorsunuz; LAB-08-05'te PVC'yi silmeden önce notlarınızı bir JSON dosyasına alarak farkı yaşayacaksınız.
Bu slayt atlanamaz. Helm rollback'in de veriyi geri almadığını Blok 2'de bununla ilişkilendireceğiz.
Soru: PVC'niz var. Yedeğiniz var mı?
:::

## 24. Demo D2: Pending → Bound, veri Pod silinince kalır (5 dk)
<!-- type: flow -->

*Pod geçicidir, PVC kalıcıdır; ama PVC yedek değildir.*

- oc get pvc
- 1 · Pending
- PVC açın; event'i sınıfla birlikte okuyun.
- oc describe pvc
- 2 · Pod gelsin
- Pod zamanlanınca PVC Bound olur.
- oc delete pod
- 3 · Veri yazın
- Pod içinde bir dosya yazın, sonra Pod'u silin.
- oc exec … ls
- 4 · Kalıcılık
- Yeni Pod'da dosya duruyor; PVC yedek değil.

**Ana mesaj:** Event satırını sınıfla birlikte okuyun; demo ardından LAB-08-02.

::: notes
Süre: 5 dk.
Eğitmen demosu D2, beş dakika. PVC'yi oluşturun ve oc get pvc ile Pending olduğunu gösterin; oc describe pvc event'indeki waiting for first consumer satırını sınıfla birlikte okuyun. Sonra PVC'yi kullanan bir Pod başlatın ve Bound olduğunu gösterin.
Pod içine bir dosya yazın, Pod'u silin, yenisi gelince dosyanın durduğunu gösterin. Mesaj: Pod geçicidir, PVC kalıcıdır; ama PVC yedek değildir.
Ekranda Secret ya da parola olmasın. Çıktılar örnektir.
Soru: PVC neden hemen Bound olmadı ve bu bir hata mıydı?
:::

## 25. LAB-08-02 — PVC ile Kalıcı Veri: Veritabanı
<!-- type: lab -->

- LAB-08-02
- PVC ile Kalıcı Veri: Veritabanı
- Süre
- 35 dk
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- Depolama sınıfını, bağlama modunu ve kotayı okuyun
- PVC isteyin: Pending → Bound
- notes-db'yi Recreate stratejisiyle kurun
- API'yi secretKeyRef ile veritabanına bağlayın
- Not ekleyin, Pod'ları silin, notların kaldığını görün
- Recreate stratejisini gözleyin
- Başarı ölçütü: PVC Bound, RWO (ENV-01'de CAPACITY diskin boyutunu gösterir); API store postgresql gösterir; notlar API ve veritabanı Pod'u yenilenince duruyor; strateji Recreate.

**Ana mesaj:** PVC Bound, RWO (ENV-01'de CAPACITY diskin boyutunu gösterir); API store postgresql gösterir; notlar API ve veritabanı Pod'u yenilenince duruyor; strateji Recreate.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-08-02-persistent-data-with-pvc.md. Atlanamaz. Adım 5'teki yama dosyasını sınıfla birlikte yazın: Secret anahtarları POSTGRESQL_USER gibi değişkenlere secretKeyRef ile bağlanır.
Bekleme: PostgreSQL image'ının ilk çekilmesi 1 ile 3 dakika sürebilir (ölçülmedi); bu sırada RWO ve RollingUpdate anlatısını yapın. Sandbox öğrencilerinde image ilk kez çekilir; mola öncesinde başlatmak işe yarar.
Sık hata: PVC'li Deployment'ı iki kopyaya çıkarmak; hemen bire indirin. Parolayı ekrana yazmak. ENV-01'de PV'ler Retain olduğu için PVC silince PV Released kalır; sıfırlama bölümünde ele alınır.
Soru: Veritabanı Pod'unu sildikten sonra notlar neden duruyor ve hangi nesne bunu sağlıyor?
:::

## 26. Üç probe, üç soru
<!-- type: table -->

*M04'te gördünüz; OpenShift'te oc set probe ile ayarlanır.*

- Probe
- Sorusu
- Başarısız olursa
- notes-api
- startup
- Açılış bitti mi?
- Süre dolana kadar diğerleri bekler; dolarsa yeniden başlatılır
- /healthz · 2 sn × 30
- liveness
- Süreç takıldı mı?
- Container yeniden başlatılır
- /healthz · DB'ye bakmaz
- readiness
- Trafik alabilir mi?
- Trafik kesilir; yeniden başlatılmaz
- /readyz · DB'yi dener
- HTTP GET
- --get-url=http://:8080/readyz · 200 ile 399 başarı
- TCP
- --open-tcp=8080 · bağlantı açılabiliyor mu
- Komut
- -- komut · çıkış kodu 0 başarı (notes-db)

**Ana mesaj:** Readiness trafiği keser, liveness yeniden başlatır.

::: notes
Süre: 2 dk.
Üç probe, üç soru. Startup: açılış bitti mi; süre dolana kadar diğer probe'lar çalışmaz, süre dolarsa container yeniden başlatılır. Liveness: süreç takıldı mı; başarısızsa container yeniden başlatılır. Readiness: trafik alabilir mi; başarısızsa Pod'un uç noktası hazır değil işaretlenir, trafik almaz, ama yeniden başlatılmaz.
notes-api'de liveness healthz'e bakar ve veritabanına bakmaz; readiness readyz'e bakar ve veritabanını dener. Bu ayrım bugünün en önemli tasarım kararı.
Altta üç mekanizma: HTTP GET, TCP bağlantısı, container içinde komut. HTTP'de 200 ile 399 arası başarıdır; notes-db komut kullanır.
Soru: Uygulama çalışıyor ama trafik almıyor. Liveness mi readiness mi sorunlu?
:::

## 27. Probe'lar bir container'ın yaşamında sırayla devreye girer
<!-- type: timeline -->

*Startup süresi = failureThreshold × periodSeconds.*

- 0 sn · açılış
- Startup probe
- en çok 2 sn × 30 = 60 sn
- Açılış bitti mi? Liveness ve readiness bekler.
- Açılış biter
- Diğerleri başlar
- startup başarılı
- Startup geçince liveness ve readiness devreye girer.
- Çalışırken
- Readiness
- /readyz · restart yok
- Trafik alabilir mi? Başarısızsa uç nokta hazır değil.
- Takılınca
- Liveness
- /healthz · RESTARTS artar
- Süreç yanıt veriyor mu? Başarısızsa yeniden başlatılır.

**Ana mesaj:** Yavaş açılan uygulamada liveness'a büyük initialDelay vermek yerine startup probe kullanın.

::: notes
Süre: 4 dk.
Zaman çizelgesini soldan sağa okuyun. Container başlar; önce yalnızca startup probe çalışır ve diğer ikisi bekler. notes-api'de healthz, iki saniye arayla en fazla otuz deneme, yani altmış saniye. Startup başarılı olunca liveness ve readiness devreye girer. Startup süresi dolarsa container yeniden başlatılır.
Çalışırken readiness trafik kararını verir; liveness takılmayı yakalar. Yavaş açılan uygulamada liveness'a büyük initialDelaySeconds vermek yerine startup probe kullanın: liveness açılış bitince hemen devreye girer ve takılmayı geç fark etmez.
Komut: oc set probe dash dash readiness dash dash get url ile bayraklar period, timeout, failure threshold. Remove ile kaldırılır.
Soru: Bir uygulama 90 saniyede açılıyorsa startup probe'u nasıl ayarlarsınız?
:::

## 28. Readiness başarısız olunca ne olur? EndpointSlice ve 503
<!-- type: diagram -->

*Pod Running kalır, listede kalır; ama ready: false işaretlenir ve trafik almaz.*

- Pod 1 · READY 1/1
- Pod 2 · READY 0/1
- /readyz 503 döner
- EndpointSlice
- Pod 1 · ready: true
- Pod 2 · ready: false
- Service ve Route
- router trafiği yönlendirir
- Pod 2'ye trafik gitmez
- Hepsi hazır değilse: Route 503 Application is not available; Pod'lar Running görünür.
- Veritabanı geri gelince /readyz 200 olur, Pod kendiliğinden trafiğe döner; yeniden başlatma olmaz.
- oc describe endpointslice -l kubernetes.io/service-name=notes-api    # Conditions: Ready

**Ana mesaj:** Bütün Pod'lar hazır değilse router 503 Application is not available döndürür.

::: notes
Süre: 4 dk.
Bu şema M07'deki 503'ün gerçek bir nedenini gösteriyor. Readiness başarısız olan Pod Running görünür ama READY sütununda 0/1 yazar. Pod, Service'in EndpointSlice nesnesinde kalır ama ready false işaretlenir; Service ve router ona trafik göndermez. oc get endpointslice çıktısı hazır olsun olmasın bütün adresleri gösterir; hazır olma durumunu oc describe endpointslice içinde Conditions Ready satırında görürsünüz.
Projedeki bütün Pod'lar hazır değilse Route'un gönderecek yeri kalmaz ve router 503 Application is not available sayfasını döndürür. notes-api'de bunu gerçek bir nedenle göreceksiniz: veritabanı kapanınca readyz 503 döner, API trafik almaz ama yeniden başlatılmaz, çünkü liveness healthz'e bakar. Veritabanı geri gelince API kendiliğinden döner.
Readiness bir rollout'u da korur: yeni Pod hazır olmazsa RollingUpdate eskisini kapatmaz ve hatalı sürüm kullanıcıya ulaşmaz.
Soru: Route 503 veriyor ama Pod'lar Running. İlk iki kontrolünüz?
:::

## 29. Liveness yalnızca süreci sorar; bağımlılıkları readiness dener
<!-- type: compare -->

*Yanlış liveness sağlıklı uygulamayı sürekli öldürür; belirti RESTARTS artışıdır.*

- İkisi de /readyz'e bağlı
- Veritabanı yavaşlar
- /readyz başarısız olur
- Liveness de başarısız
- Bütün API Pod'ları aynı anda yeniden başlar
- Yeniden başlatma fırtınası
- Sorun büyür, kurtarma gecikir
- Aynı ağır uç nokta
- Yanlış yol ya da kısa zaman aşımı da öldürür
- Doğru ayrım
- Liveness: /healthz
- Süreç yanıt veriyor mu? DB'ye bakmaz
- Readiness: /readyz
- Bağımlılıklar tamam mı? DB'yi dener
- DB kapanınca
- Pod trafik almaz, yeniden başlamaz
- DB gelince
- Pod kendiliğinden hazır olur
- vs

**Ana mesaj:** Kural: liveness yalnızca “süreç yanıt veriyor mu” sorusunu sorar.

::: notes
Süre: 2 dk.
Yanlış bir liveness probe sağlıklı bir uygulamayı sürekli öldürür; belirtiler RESTARTS sayacının artması ve event'lerde Liveness probe failed, will be restarted ifadesi. Yeniden başlatmalar arttıkça Pod CrashLoopBackOff'a düşebilir.
Soldaki senaryo klasik hata: readiness ve liveness'ı aynı ağır uç noktaya, yani veritabanını deneyen readyz'e bağlamak. Veritabanı yavaşladığında bütün API Pod'ları aynı anda yeniden başlar ve sorun büyür. Sağdaki doğru ayrım: liveness healthz ve süreç sağlığı; bağımlılıkları readiness dener.
LAB-08-03 Adım 4'te bu sorunun cevabını canlı görecek ve tekrar soracağız.
Soru: Liveness'ı da readyz'e bağlasaydık veritabanı kapanınca ne olurdu?
:::

## 30. İstek, limit, LimitRange ve kota nasıl ilişkilidir?
<!-- type: diagram -->

*İstek zamanlama garantisidir, limit tavandır; LimitRange varsayılan yazar, kota projeyi sınırlar.*

- LimitRange
- yazılmayana varsayılan
- Container
- istek ve limit
- Pod
- containerların toplamı
- ResourceQuota
- projenin toplamı
- CPU limiti aşılırsa
- Container kısılır (throttling)
- Bellek limiti aşılırsa
- OOMKilled, çıkış kodu 137
- Kota aşılırsa
- Pod hiç oluşmaz
- oc set resources deployment/notes-api --requests=cpu=50m,memory=128Mi --limits=cpu=500m,memory=256Mi
- Sandbox LimitRange varsayılanı: istek 10m / 64Mi, limit 1000m / 1000Mi. ENV-01'de LimitRange yoksa resources yazılmayan Pod sınırsızdır (BestEffort).

**Ana mesaj:** Hangi katman aşıldıysa belirti farklıdır: kısılma, OOMKilled ya da Pod'un hiç oluşmaması.

::: notes
Süre: 4 dk.
Dört katman. LimitRange: projede varsa ve manifest'te resources yoksa, kabul denetimi container'a varsayılan istek ve limiti yazar. Sandbox şablonunda istek 10 milicpu ve 64 Mi, limit 1000 milicpu ve 1000 Mi; kendi projenizde oc describe limitrange ile doğrulayın. M07'de new-app ile kurduğunuz Pod'un resources alanının dolu olmasının nedeni budur. ENV-01'de LimitRange yoktur; resources yazmazsanız istek ve limit olmaz, QoS sınıfı BestEffort olur ve node sıkışınca ilk feda edilenlerden olursunuz.
Container düzeyinde istek zamanlama garantisidir, limit tavan. Pod bunların toplamıdır, ResourceQuota projenin toplamı.
Üç kart üç belirti: CPU limitini aşan container kısılır; bellek limitini aşan çekirdek tarafından öldürülür, OOMKilled ve çıkış kodu 137; kotayı aşan Pod hiç oluşturulmaz.
Komut: oc set resources; 50 milicpu yarım yüzde değil, 0,05 çekirdek; 128 Mi mebibayt.
Soru: Hangi limit türü uygulamayı öldürür, hangisi yalnızca yavaşlatır?
:::

## 31. Kota hatası Pod'da değil, ReplicaSet'te görünür
<!-- type: diagram -->

*oc get pods çıktısında yeni Pod hiç belirmez; bu yüzden kota sorunları sessiz görünür.*

- Örnek çıktı · oc describe rs · Events
- Warning  FailedCreate  replicaset-controller
- Error creating: pods "notes-api-6d9f8b7c5-x7k2q" is forbidden:
-   exceeded quota: compute-deploy,
-   requested: requests.cpu=4,
-   used: requests.cpu=230m,
-   limited: requests.cpu=3
- 1 · Hangi kota
- compute-deploy
- 2 · Hangi kalem
- requests.cpu
- 3 · İstenen ve kullanılan
- istenen 4 · kullanılan 230m
- 4 · Sınır
- 3 CPU
- oc describe rs · oc describe quota
- Çözüm: isteği küçültün, kullanılmayanı silin ya da yöneticiden kota isteyin.
- Kotada requests.cpu varsa resources.requests olmayan Pod must specify requests.cpu ile reddedilir.

**Ana mesaj:** “Yeni Pod gelmiyor” için ilk komut: oc describe rs.

::: notes
Süre: 3 dk.
Bu slaytta bir hata mesajını dört parçaya ayırıyoruz; plan notunda da bu isteniyor, tahtada böyle bölün. Mesaj ReplicaSet'in event'inde: Error creating pods forbidden exceeded quota. Parçalar: bir, hangi kota, compute-deploy; iki, hangi kalem, requests cpu; üç, ne istendi ve ne kullanılıyor, dörde karşı 230 milicpu; dört, sınır, üç. Değerler örnektir.
Neden Pod'da değil? Kota aşılacaksa API sunucusu Pod'u hiç oluşturmaz; hata Pod'u oluşturmaya çalışan ReplicaSet'in event'lerinde. oc get pods'ta iz olmaz; Deployment READY sütunu sıfır. Sıra: oc get deployment, oc get rs, oc describe rs yeni ReplicaSet adı, oc describe quota.
Çözüm: isteği küçültmek, kullanılmayan iş yüklerini silmek, ya da yetkiniz yoksa yöneticiden kota artışı istemek.
Soru: Yeni Pod hiç gelmiyor, oc get pods'ta iz yok. Nereye bakarsınız?
:::

## 32. Dört sık kaynak hatası ve ilk bakılacak yer
<!-- type: table -->

*OOMKilled'ın kanıtı logda değil, describe çıktısındadır.*

- Belirti
- Olası neden
- İlk bakılacak yer
- RESTARTS artıyor, OOMKilled, kod 137
- Bellek limiti düşük ya da sızıntı
- oc describe pod: Last State
- Yavaş uygulama, yeniden başlatma yok
- CPU limiti düşük (kısılma)
- oc adm top pods
- Yeni Pod hiç oluşmuyor
- ResourceQuota aşıldı
- oc describe rs
- Pod Pending: Insufficient cpu
- İstek hiçbir node'a sığmıyor
- oc describe pod: Events
- Süreç bir anda öldürülür; uygulama logunda çoğu zaman hiçbir hata görünmez. Kesin kanıt: Reason OOMKilled, Exit Code 137 (128 + 9).

**Ana mesaj:** Logda iz yoksa kubelet ya da çekirdek öldürmüştür: Events ve Last State'e bakın.

::: notes
Süre: 3 dk.
Dört belirti, dört neden. RESTARTS artıyor, Last State Terminated, Reason OOMKilled, çıkış kodu 137: bellek limiti düşük ya da sızıntı. Uygulama yavaş ve yeniden başlatma yok: CPU limiti düşük, kısılma. Yeni Pod hiç oluşmuyor: kota. Pod Pending ve event'te Insufficient cpu: istek hiçbir node'a sığmıyor; bu durum için RB-017 planlandı.
OOMKilled'ın kanıtı logda değil describe'dadır; çünkü süreç bir anda öldürülür ve uygulama hata yazamaz. Çıkış kodu 137, yüz yirmi sekiz artı dokuz, yani SIGKILL.
Gözlem için oc adm top pods metrik API'sine dayanır; Sandbox'ta beklenir, OpenShift Local'da izleme açık değilse çalışmaz.
Soru: Çıkış kodu 137 bir OOMKilled'ı mı yoksa liveness sonrası öldürmeyi mi gösterir? Nasıl ayırırsınız?
:::

## 33. Demo D3: liveness yolunu canlı bozmak (8 dk)
<!-- type: flow -->

*Logda hata yoksa container'ı öldüren başkasıdır: Events'e bakın.*

- oc get pods
- 1 · Sağlıklı Pod
- Çalışan uygulama; RESTARTS sıfır.
- oc set probe
- 2 · Yolu bozun
- Liveness için var olmayan bir yol verin.
- oc get pods -w
- 3 · RESTARTS artar
- Logda hata yok; sınıf nedeni sorsun.
- oc describe pod
- 4 · Event'te bulun
- Liveness probe failed; yolu düzeltin.

**Ana mesaj:** Nedeni sınıfa buldurun; düzeltme tek değişiklik, ardından rollout status.

::: notes
Süre: 8 dk.
Eğitmen demosu D3, sekiz dakika; planın birinci demo fikri. Çalışan bir uygulamanın liveness yolunu canlı bozun: oc set probe ile var olmayan bir yol. RESTARTS sayacını izleyin; logda hata olmadığını gösterin ve sınıfa nedeni sorun.
Sınıf event'lerden bulsun: Liveness probe failed HTTP probe failed with statuscode 404 ve Container failed liveness probe, will be restarted. Sonra yolu düzeltin ve rollout'un bitmesini bekleyin.
Mesaj: logda hata yoksa container'ı öldüren başkasıdır, Events'e bakın. Ekranı ikiye bölün; terminal yazı boyutu büyük olsun. Çıktılar örnektir.
Soru: Logda neden hiçbir şey yok ve kanıt nerede?
:::

## 34. LAB-08-03 — Probe'lar, İstekler ve Limitler
<!-- type: lab -->

- LAB-08-03
- Probe'lar, İstekler ve Limitler
- Süre
- 35 dk
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- İstek ve limitleri tanımlayın
- Üç probe'u ekleyin
- Veritabanı kapanınca: 0/1, ready false, 503
- Yanlış liveness yolu: RESTARTS artar
- Düşük bellek limiti: OOMKilled, kod 137
- Kotayı aşın: ReplicaSet event'ini okuyun
- Başarı ölçütü: Üç probe tanımlı; her belirti kanıtla ayrıldı; hatalı değişiklikler geri alındı; Pod'lar 1/1, FAULT_MODE ve kota nesnesi kalmadı.

**Ana mesaj:** Üç probe tanımlı; her belirti kanıtla ayrıldı; hatalı değişiklikler geri alındı; Pod'lar 1/1, FAULT_MODE ve kota nesnesi kalmadı.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-08-03-probes-requests-limits.md. Atlanamaz adımlar: 4, 6, 7 ve 8-A. Adım 4 sorusunu tekrar sorun: liveness'ı da readyz'e bağlasaydık ne olurdu?
Kısaltılabilir: Adım 5 (FAULT_MODE readiness), Adım 8-B (ENV-01 kota, kubeadmin ister; demo olarak yapılabilir), Adım 9. Lab bağlam değiştirmez: yönetici komutları oc dash dash context crc-admin ile verilir; adım sonunda herkese oc whoami ve oc project -q yaptırın.
Bekleme: Adım 6'daki liveness döngüsü 2 ile 3 dakika; bu sırada geri çekilme süresinin artışını anlatın. Sık hatalar: limiti çok düşük verip OOMKilled'ı uygulama hatası sanmak; readiness ve liveness'ı aynı uç noktaya bağlamak.
Soru: Logda hata yok ama RESTARTS artıyor; ilk baktığınız komut hangisi?
:::

## 35. Blok 1 özeti: dört katman, tek notes-api
<!-- type: stack -->

- Yapılandırma
- ConfigMap · Secret · env ya da volume · restart
- Kalıcı veri
- PVC · StorageClass · RWO + Recreate · yedek değildir
- Sağlık
- startup · liveness · readiness · EndpointSlice
- Kaynak
- istek · limit · LimitRange · kota · OOMKilled
- Hatırlatma
- Atlanamaz
- ConfigMap yansıma tablosu · Secret'ın base64'ü · yedek uyarısı · veritabanını ölçeklememe
- Hızlı test
- Pod gelmiyor → oc describe rs · log boş → --previous · 503 → EndpointSlice

**Ana mesaj:** Blok 1'de her belirtinin bir kanıtı var: kanıt event, describe ya da log.

::: notes
Süre: 5 dk.
Blok 1'i dört katmanda toplayalım. Yapılandırma: ConfigMap ve Secret, değişken ya da dosya, ne zaman yansıdığı. Kalıcı veri: PVC, StorageClass, RWO artı Recreate ve yedek uyarısı. Sağlık: üç probe ve EndpointSlice ilişkisi. Kaynak: istek, limit, LimitRange, kota ve OOMKilled.
Sağdaki iki kart sık yapılan hatalara karşı hızlı testler. Pod gelmiyorsa oc describe rs; log boşsa dash dash previous; Route 503 ise EndpointSlice.
Bu arada öğrencilerin LAB-08-03 son durumunu kontrol edin: FAULT_MODE değişkeni kalmamalı, kota nesnesi kalmamalı. Sınıfa iki soru sorun ve cevapları oturduğunu görün.
Soru: Bugünkü dört katmandan hangisinin belirtisini en kolay yanlış yorumlarsınız?
:::

## 36. Yarına hazırlık: dört kontrol ve bir ödev
<!-- type: cards -->

- LAB-08-03 son durumu
- Pod'lar 1/1; FAULT_MODE ve kota nesnesi kalmadı.
- Helm CLI ödevi
- LAB-08-05 Adım 1'i yapın; helm version çıktısını getirin.
- ENV-01 izleme
- LAB-08-04 öncesi açık olmalı; geri alınamaz; 14336 MiB bellek önerilir.
- Sandbox kotası
- Eski lab nesnelerini silin; PVC kotasını doldurmayın.

**Ana mesaj:** Ders sırasında izlemeyi açmak 10 ile 20 dakika kaybettirir; önceden yapın.

::: notes
Süre: 5 dk.
Bugünün kapanışı ve yarının hazırlığı. Birincisi LAB-08-03 son durum kontrolü; ikinci günün başında temiz başlamak için. İkincisi ödev: Helm CLI kurulumu, LAB-08-05 Adım 1; kesin sürüm klasörü 3.22.1-95'e sabitlendi çünkü aynadaki latest bağlantısı daha eski bir sürümü gösteriyor. Öğrencilerden helm version çıktısını isteyin.
Üçüncüsü ENV-01: izleme açılmadıysa LAB-08-04'ün HPA bölümü çalışmaz. Açmak bir kez yapılır, yaklaşık 20 dakika sürer ve geri alınamaz: kapatmak için instance'ın silinmesi gerekir. Bellek en az 14336 MiB olmalı.
Dördüncüsü Sandbox kotası: eski nesneleri silin, çünkü yarın build ve ek nesneler kotayı yer.
Soru: Kimin Helm kurulumu hazır değil ve neden?
:::

## 37. oc scale durumsuz API için rahat, veritabanı için yasak
<!-- type: compare -->

*Bellek içi depoda üç kopya farklı notlar gösterirdi; veritabanından sonra aynı notları görür.*

- Durumsuz: notes-api
- oc scale --replicas=3
- Şablon değişmez; rollout başlamaz
- Ortak veri
- Üç kopya aynı PostgreSQL'i görür
- Readiness şart
- Hazır olmayan kopya trafik almaz
- Kota sınırı
- Her kopya istek ve kota harcar
- Durumlu: notes-db
- Kopya artırılmaz
- RWO volume, tek yazar
- Veri bozulabilir
- İki Pod aynı dizine yazabilir
- HPA ile de olmaz
- HPA durumsuz iş yükleri içindir
- Doğru yol
- StatefulSet ve Operator (ileri modüller)
- vs

**Ana mesaj:** Ölçeklenen şey durumsuz bileşendir; durum tek yerde tutulur.

::: notes
Süre: 3 dk.
oc scale, Deployment'ın replicas alanını değiştirir; Pod şablonu değişmediği için rollout başlamaz, yalnızca Pod sayısı değişir. notes-api durumsuz olduğu için rahatça ölçeklenir. Veritabanına bağlandıktan sonra, yani LAB-08-02'den sonra, üç kopya aynı notları görür; bellek içi depoda görmezdi.
Sağdaki sütun: notes-db'yi ölçeklemeyin. RWO volume tek yazar demektir; iki Pod aynı veri dizinine yazarsa veritabanı bozulur; HPA da durumsuz iş yükleri için. Kümelenen veritabanları StatefulSet ve Operator konusu.
Kota hatırlatması: her kopya istek ve kota harcar; Sandbox'ta kopya sayısını kotaya göre seçin.
Soru: HPA'yı notes-db'ye bağlasak ne olurdu?
:::

## 38. HPA döngüsü: ölç, hesapla, ölçekle
<!-- type: diagram -->

*HPA birkaç saniyede bir hesaplar; hedef, isteğin yüzdesi olarak verilir.*

- Metrik API'si
- metrics.k8s.io
- HPA
- formülü hesaplar
- Deployment
- spec.replicas
- Pod'lar
- CPU kullanımı
- ölçüm sürekli döner
- istenen kopya = tavan( şimdiki kopya × şimdiki kullanım / hedef kullanım )
- 1 kopya · kullanım %150 · hedef %50
- tavan(1 × 150 / 50) = 3 kopya
- İstek 50m, hedef %50: ort. 25m
- HPA varken oc scale ile yaptığınız elle ayar HPA tarafından geri alınır.

**Ana mesaj:** Ölçek büyütme hızlıdır; küçültme varsayılan 5 dakikalık dengeleme penceresini bekler.

::: notes
Süre: 5 dk.
Döngü: metrik API'si Pod'ların CPU kullanımını sunar; HPA denetleyicisi birkaç saniyede bir formülü hesaplar; Deployment'ın replicas alanını değiştirir; yeni Pod'lar ölçülür ve döngü sürer.
Formül: istenen kopya eşittir tavan, şimdiki kopya çarpı şimdiki kullanım bölü hedef kullanım. Tahtada hesaplayın: bir kopya, kullanım yüzde yüz elli, hedef yüzde elli; bir çarpı 150 bölü 50 üç eder, yani üç kopya. Hedef isteğin yüzdesidir: CPU isteği 50 milicpu olan Pod için yüzde elli hedef, ortalama 25 milicpu demektir.
Ölçek büyütme hızlıdır; küçültme varsayılan olarak beş dakikalık bir dengeleme penceresi bekler ki kısa yük düşüşlerinde Pod'lar gereksiz kapanmasın. LAB-08-04'te küçülmeyi beklemeyin; anlatıp HPA'yı sildirin.
Soru: CPU isteği 50m yerine 500m olsaydı aynı yükte HPA ne yapardı?
:::

## 39. HPA çalışsın diye üç şart; TARGETS okumak
<!-- type: diagram -->

*Üç şartın biri eksikse TARGETS sütununda <unknown> görürsünüz.*

- 1 · CPU isteği tanımlı
- Yüzde neyin yüzdesi? İstek yoksa hesap yok.
- 2 · Metrik API'si çalışır
- İzleme yığını; ENV-01'de açılmalı.
- 3 · Readiness probe var
- Hazır olmayan Pod 0 CPU sayılır.
- Örnek çıktı · oc get hpa
- NAME       REFERENCE             TARGETS
- notes-api  Deployment/notes-api  cpu: 8%/50%
- MINPODS  MAXPODS  REPLICAS
- Yeni biçim --cpu=50%. Belgelerdeki --cpu-percent bayrağı deprecated; çalışır ama uyarı verir.
- oc autoscale deployment/notes-api --min=1 --max=3 --cpu=50%

**Ana mesaj:** cpu: <unknown>/50% = metrik yok, istek yok ya da HPA yeni (1-2 dk bekleyin).

::: notes
Süre: 4 dk.
HPA'nın üç şartı var ve LAB-08-04'te üçünün de eksikliğini teşhis edeceksiniz. Bir: hedeflenen container'larda CPU isteği tanımlı olmalı, çünkü hedef yüzde isteğin yüzdesi. İki: metrik API'si çalışmalı; OpenShift'te bunu izleme yığınındaki metrics-server sunar; ENV-01'de izleme açılmalı. Üç: Pod'ların readiness probe'u olmalı; hazır olmayan Pod'lar ölçek büyütme hesabında sıfır CPU sayılır, açılış dalgalanmaları yanlış karar doğurmaz.
Sağda örnek bir oc get hpa çıktısı: TARGETS sütunu şimdiki ortalama bölü hedef. Unknown görürseniz üç şüpheli: metrik yok, istek yok, HPA yeni; metriklerin gelmesi bir iki dakika sürebilir.
Not: OpenShift 4.22 belgelerindeki örnekler hâlâ cpu percent bayrağını kullanır; Kubernetes 1.35 bunu deprecated sayar ve uyarı yazar. Bu derste yeni biçim kullanılır. HPA kota ve node kapasitesini aşamaz; maxReplicas'ı kotanıza göre seçin. Özel metrikler, VPA ve cluster autoscaler M32'de.
Soru: HPA kurdunuz ama TARGETS unknown. Hangi üç şeyi kontrol edersiniz?
:::

## 40. LAB-08-04 — Elle Ölçekleme ve HPA'ya Giriş
<!-- type: lab -->

- LAB-08-04
- Elle Ölçekleme ve HPA'ya Giriş
- Süre
- 25 dk
- Ortam
- ENV-00 · ENV-01 (izleme açık)
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- Üç kopyaya ölçekleyin, ortak veriyi görün
- oc autoscale ile HPA kurun
- TARGETS ve Conditions çıktısını okuyun
- Yük üretip ölçek büyütmeyi izleyin
- Elle ayarın HPA ile geri alındığını görün
- HPA'yı silin, tek Pod'a dönün
- Başarı ölçütü: ScalingActive True; REPLICAS 1'den büyük; SuccessfulRescale event'i; HPA silindi, tek notes-api Pod'u kaldı.

**Ana mesaj:** ScalingActive True; REPLICAS 1'den büyük; SuccessfulRescale event'i; HPA silindi, tek notes-api Pod'u kaldı.

::: notes
Süre: 25 dk lab.
Lab dosyası: labs/LAB-08-04-scaling-and-hpa-intro.md. ENV-01'de izleme ders öncesinde açılmış olmalı; ders sırasında açmak 10 ile 20 dakika kaybettirir. Sandbox'ta HPA izni ve metrikler doğrulanmalı: oc auth can-i create horizontalpodautoscalers.autoscaling ve oc adm top pods.
Bekleme: Adım 7'de HPA tepkisi 1 ile 3 dakika; bu sırada formülü anlatın ve ScalingLimited durumunu gösterin. Ölçek küçülmesini beklemeyin; anlatıp HPA'yı sildirin. Bölüm B eğitmen ekranında gösterilebilir.
Sık hata: HPA'yı istek tanımlamadan kurmak; TARGETS unknown ve missing request for cpu çıkar, oc describe hpa Conditions bölümüne bakılır.
Soru: Elle oc scale ile yaptığınız ayar neden kısa sürede geri alındı?
:::

## 41. Helm: chart ve values bir release üretir
<!-- type: diagram -->

*Helm manifest'leri şablon olarak paketler; her değişiklik numaralı bir revizyondur.*

- Chart
- Chart.yaml · templates/ · values.yaml
- Values
- api.replicas · appEnv · secretName
- helm install
- şablonlar doldurulur
- Release notes
- revizyon 1, 2, 3 ...
- Deployment · Service · ConfigMap · PVC
- Secret sh.helm.release.v1.notes.vN
- helm template notes CHART
- helm install notes CHART · helm list
- template kümeye dokunmadan üretilecek YAML'ı yazar; install kurar ve revizyon 1 oluşur.

**Ana mesaj:** Release bilgisi projede Secret olarak saklanır; Sandbox kotasına sayılır.

::: notes
Süre: 4 dk.
Şimdiye kadar notes-api'yi on kadar oc komutuyla adım adım kurdunuz. Helm bir paket yöneticisi: manifest'leri şablon olarak paketler, kurulumu tek komuta indirir, her değişikliği numaralı bir revizyon olarak saklar.
Kavramlar: chart, Chart.yaml, values.yaml ve templates dizininden oluşan paket; values, şablonlara verilen ayarlar; release, chart'ın bir projeye kurulmuş adlandırılmış örneği, bizim örnekte notes; revizyon, her kurulum, yükseltme ya da geri alma ile artan sürüm.
helm template kümeye dokunmadan üretilecek YAML'ı yazar: kurmadan görmenin yolu. helm install kurar ve revizyon bir oluşturur. Helm release bilgisini projede Secret olarak saklar; Sandbox'ta Secret sayısı kotasına girer.
notes-app chart'ının iki özelliği: Secret oluşturmaz, var olan notes-db'yi kullanır; API Pod şablonunda checksum config annotation'ı vardır, değerler değişince Pod'lar kendiliğinden yenilenir.
Soru: Helm'in oluşturduğu Secret'lar neden Sandbox kotasında sorun çıkarabilir?
:::

## 42. Helm yaşam döngüsü: her işlem yeni bir revizyon
<!-- type: timeline -->

*Rollback nesneleri geri alır; PVC'deki veriyi geri almaz.*

- Revizyon 1
- install
- helm install
- Chart kuruldu; release notes oluştu.
- Revizyon 2
- upgrade
- helm upgrade
- Yeni değerler; vermediğiniz değer varsayılana döner.
- Revizyon 3
- rollback 1
- helm rollback notes 1
- Eski revizyon yeni revizyon olarak kaydedilir.
- Sonra
- uninstall
- helm uninstall
- Kaynaklar silinir; PVC keep ile kalır.

**Ana mesaj:** Helm rollback veriyi geri almaz: yedek ayrı bir iştir.

::: notes
Süre: 4 dk.
Her Helm işlemi yeni bir revizyon. Install revizyon bir; upgrade iki; rollback bir, eski revizyonun manifest'lerini yeniden uygular ve bunu yeni bir revizyon olarak kaydeder, yani üç. helm history üç satır gösterir.
Dikkat: upgrade sırasında dash dash set ile vermediğiniz değerler chart varsayılanına döner; önceki set'ler korunmaz, korumak için reuse values. Uninstall release'in kaynaklarını siler; notes-app chart'ında PVC'de resource-policy keep annotation'ı olduğu için PVC silinmez, elle silmeniz gerekir.
Planda tam şu cümleyi burada söyleyin: Helm rollback veriyi geri almaz. LAB-08-05 Adım 7'de bunu yaşayacaksınız: rollback sonrası not hâlâ duruyor, çünkü rollback Kubernetes nesnelerini geri alır, PVC'deki veriyi değil. Bu, yedek uyarısının devamı.
Soru: Helm rollback'ten sonra eklediğiniz not neden duruyor?
:::

## 43. Kustomize: base artı overlay, sonuç düz YAML
<!-- type: diagram -->

*Şablon yok: düz YAML base'e her ortam için küçük yamalar uygulanır; oc içinde gelir.*

- base
- 14 dosya · ortak manifest
- overlays/dev
- replicas: 1 · APP_ENV dev
- overlays/test
- replicas: 2 · APP_ENV test
- Düz YAML
- oc kustomize · oc apply -k
- resources: ../../base
- replicas: count: 2
- patches: yama dosyası
- configMapGenerator

**Ana mesaj:** Ortak olan base'te, ortama özgü fark overlay'de; sonuç yine okunabilir YAML.

::: notes
Süre: 4 dk.
Kustomize şablon kullanmaz. Düz YAML dosyalarından oluşan bir base alır ve her ortam için küçük overlay'lerle yalnızca farkları yamalar. notes-app'te base on dört manifest dosyasıdır; dev overlay'i bir kopya, test overlay'i iki kopya ve farklı ConfigMap değerleri uygular.
Alttaki dört anahtar: resources hangi dosyaların ya da başka bir dizinin alınacağını söyler; replicas kopya sayısını değiştirir; patches bir stratejik birleştirme yaması uygular, yani yalnızca yazdığınız alanlar değişir; configMapGenerator ConfigMap'i üretir ve adına içeriğin özetinden ek koyar, böylece içerik değişince ad değişir ve rollout kendiliğinden başlar.
Komutlar: oc kustomize dizin sonucu yazar, kümeye dokunmaz; helm template'in karşılığıdır. oc apply dash k uygular; oc delete dash k aynı listeyi, PVC dahil siler. İki overlay'in farkını diff ile görebilirsiniz.
Lab'da bilerek yama kullanıyoruz ki ConfigMap'in Pod'u yenilememesi sorununu yaşayıp restart ile çözesiniz; üreteç challenge'da.
Soru: Test overlay'i ile dev overlay'i arasındaki farkı kümeye dokunmadan nasıl görürsünüz?
:::

## 44. Helm mi, Kustomize mi? Rakip değil, farklı iş
<!-- type: compare -->

*Kustomize, bir Helm chart'ının çıktısını da yamalayabilir; Argo CD ikisini de kaynak alır (M29).*

- Helm
- Şablon ve values
- Go şablon dili; okunması zor olabilir
- Revizyon ve rollback
- helm history, helm rollback
- Paylaşım
- Chart repo ya da OCI registry
- Ayrı CLI
- Başkasının yazılımını kurmak için yaygın
- Kustomize
- Düz YAML ve yama
- YAML bilen hemen okur
- Geri alma Git'te
- Revizyon yok; Git geçmişi ve oc apply
- Ortam farkı
- base artı dev ve test overlay'i
- oc içinde
- oc kustomize, oc apply -k; GitOps'a uygun
- vs

**Ana mesaj:** Başkasının yazılımını kuruyorsanız Helm; kendi uygulamanızın ortam farkları için Kustomize.

::: notes
Süre: 4 dk.
Karşılaştırma tablosu planın yazılı hedefi. Helm: şablon artı values, release revizyonları ve helm rollback ile geri alma, chart repo ya da OCI registry ile paylaşım, ayrı CLI; üçüncü taraf yazılımı kurmanın yaygın yolu. Kustomize: düz YAML artı yama, YAML bilen hemen okur, geri alma Git geçmişinde, oc içinde gelir, GitOps'a çok uygun.
ConfigMap değişince rollout: Helm'de chart'ta checksum annotation'ı varsa; Kustomize'da configMapGenerator ile. İkisi birbirinin rakibi değil; Argo CD ikisini de kaynak olarak kullanır, bunu M29'da göreceğiz.
Tipik kullanım: başkalarının kuracağı bir uygulamayı paketlemek ya da üçüncü taraf yazılımı kurmak için Helm; kendi uygulamanızın ortam farklarını yönetmek için Kustomize. Lab'ın 12. adımında kendi kararınızı gerekçelendireceksiniz.
Soru: Test ortamına yalnızca replicas ve ConfigMap farkı uygulayacaksanız hangisini seçersiniz?
:::

## 45. Önce elle, sonra bildirimsel: aynı iş iki dilde
<!-- type: table -->

*Her elle komutun bildirimsel karşılığı vardır; tekrarlanabilirlik buradan gelir.*

- Elle (LAB-08-01 ile 04)
- Bildirimsel (LAB-08-05)
- oc create configmap --from-literal
- templates/api.yaml (Helm) · base + overlay yaması (Kustomize)
- oc set env --from=configmap/…
- envFrom.configMapRef; Secret için valueFrom.secretKeyRef
- oc set probe · oc set resources
- startupProbe, livenessProbe, readinessProbe, resources alanları
- oc scale --replicas=2
- --set api.replicas=2 · overlay'de replicas:
- oc rollout restart (ConfigMap değişince)
- checksum/config · configMapGenerator

**Ana mesaj:** Secret her iki yolda da dışarıda kalır ve elle oluşturulur.

::: notes
Süre: 2 dk.
Otomasyonun ilk adımı: elle yaptığınız her oc set komutunun bildirimsel karşılığı var. ConfigMap oluşturma Helm'de şablon dosyasında, Kustomize'da base ile overlay yamasında; ortam değişkeni bağlama envFrom ve secretKeyRef; probe ve kaynaklar manifest alanları ve values; ölçekleme set ile ya da overlay'deki replicas; ConfigMap değişince rollout checksum ya da configMapGenerator.
Secret her iki yolda da dışarıda kalır, elle oluşturulur; chart ve base Secret içermez. Sırları Git'te güvenle tutmanın yolları M33'te, Helm ve Kustomize'ın GitOps ile Argo CD'den uygulanması M29'da.
Pedagojik kural: önce elle öğrettik; şimdi aynı sonucu bildirimsel olarak veriyoruz.
Soru: Elle yaptığınız hangi adım otomasyona çevrilince en çok hata riskini azaltır?
:::

## 46. LAB-08-05 — Helm ve Kustomize'a Giriş
<!-- type: lab -->

- LAB-08-05
- Helm ve Kustomize'a Giriş
- Süre
- 35 dk + ~10 dk build
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- Helm CLI'ı kurun (ödev)
- Elle kurulanları kaldırın
- helm template, install, upgrade, rollback
- Rollback'in veriyi geri almadığını görün
- oc kustomize ile dev ve test farkını okuyun
- oc apply -k; ConfigMap değişince restart
- Başarı ölçütü: helm history üç revizyon; overlay farkı yalnız beklenen alanlar; notes-api 2/2, notes-frontend 2/2, notes-db 1/1.

**Ana mesaj:** helm history üç revizyon; overlay farkı yalnız beklenen alanlar; notes-api 2/2, notes-frontend 2/2, notes-db 1/1.

::: notes
Süre: 35 dk lab.
Lab dosyası: labs/LAB-08-05-helm-and-kustomize-intro.md. İki build turu yaklaşık 5 ile 5 dakika bekleme ekler (ölçülmedi, ek yaklaşık 10 dakika); boşa geçirmeyin: ilk build sırasında 5.7'nin kalanını, ikinci build sırasında Helm ve Kustomize tablosunu ve diff çıktısını konuşun.
Zaman daralırsa Adım 6 ve 7 birleştirilir (helm get values atlanır). Adım 12 karar notu ödeve kaydırılabilir. Elle kurulanların silinmesi Bölüm A'dadır; bir nesneyi silmeyi unutursanız helm install exists and cannot be imported hatası verir, mesajdaki tür ve adı birlikte okutun.
Helm CLI'ı öğrencilerden ödev olarak kurmaları istenmişti; helm version çıktısını isteyin. Build'i bitmeyen öğrencilere masa başı destek verin. Yedek uyarısı burada somutlaşır: PVC silmeden önce notları dışa aldırın.
Soru: Helm ile kurduğunuz notes-api'yi Kustomize ile uygularken hangi veri araçtan bağımsız kaldı?
:::

## 47. Beş adımlı teşhis sırası: salt okunurdan debug'a
<!-- type: flow -->

*İlk dört adım salt okunurdur: hiçbir şeyi bozmaz.*

- oc get pods
- 1 · Durum
- Ne bozuk? Hangi Pod, hangi durum?
- oc describe
- 2 · Event'ler
- Kubernetes ne denedi? Describe'ın sonu.
- oc logs -p
- 3 · Loglar
- Uygulama ne söyledi? Çökende --previous.
- oc rsh · exec
- 4 · İçeri bakma
- Çalışan container'da dosya, değişken, ağ.
- oc debug
- 5 · oc debug
- Çöken container'ı çökmeden incele.

**Ana mesaj:** Önce oku, sonra değiştir: kök neden bir cümleyle yazılmadan değişiklik yok.

::: notes
Süre: 4 dk.
Her arızada aynı sırayı izleyeceksiniz; ekranda bu kartı bırakın. Bir, durum: oc get pods, oc status, deployment ve rs. İki, event'ler: oc describe pod ve sonundaki Events, oc get events sort by last timestamp, oc events types Warning. Üç, loglar: oc logs, oc logs previous, container için dash c, build için oc logs bc. Dört, içeri bakma: oc rsh ve oc exec; yalnızca çalışan container'a girer. Beş, oc debug: çöken container'ı çökmeden incelemenin yolu.
Console karşılıkları: Topology ve Pods listesi, Pod'un Events, Logs ve Terminal sekmeleri.
Önemli: ilk dört adım salt okunurdur ve hiçbir şeyi bozmaz. Bir şeyi değiştirmeden önce kök nedeni bir cümleyle yazabiliyor olmalısınız.
Soru: Bu beş adımdan hangisi ilk üçüyle bulunamayan sorunlar için ayrılmış?
:::

## 48. Yöntem: belirtiden kalıcı önleme
<!-- type: chevrons -->

*Her adımın çıktısı bir sonrakinin girdisidir; adım atlanmaz.*

- Belirti
- Ne görülüyor? Pod durumu, RESTARTS, kullanıcı şikâyeti.
- Event ve log
- describe, events, logs --previous: kanıtı toplayın.
- Kök neden
- Tek cümle: “Pod, X olduğu için Y yapıyor.”
- Düzeltme
- Tek değişiklik; sonra rollout status ve READY 1/1.
- Kalıcı önlem
- Tekrarlanmasın: probe, kota, overlay, uyarı.

**Ana mesaj:** Her seferinde tek değişiklik: aynı anda iki şey değiştirirseniz hangisinin işe yaradığını bilemezsiniz.

::: notes
Süre: 3 dk.
Teşhis yöntemini akış olarak toparlayalım: belirti, event ve log, kök neden, düzeltme, kalıcı önlem. Belirti kullanıcının ya da oc get pods çıktısının gösterdiği şeydir. Kanıt event ve loglardan gelir. Kök nedeni bir cümleyle yazarsınız: Pod, LOG_LEVEL değeri geçersiz olduğu için açılışta çıkıyor.
Düzeltme tek bir değişikliktir; sonucu oc rollout status ve READY 1/1 ile doğrularsınız. Son adım çoğu zaman unutulur: nedenin tekrar etmemesi için ne yapacağız? Probe, kota, Kustomize overlay, uyarı kuralı.
LAB-08-06'da her hasta için altı alanlı bir teşhis notu dolduracaksınız: belirti, komutlar, kök neden, çözüm, doğrulama, önlem.
Soru: Düzeltmeden sonra READY 1/1 gördünüz; hangi adımı atladıysanız arıza tekrar eder?
:::

## 49. Pod'u silmek bazen belirtiyi geçirir, nedeni yok eder
<!-- type: compare -->

*Event'ler kalıcı değildir; varsayılan olarak yaklaşık bir saat tutulur.*

- Refleks: Pod'u sil
- Event'ler gider
- Kanıt kaybolur
- Önceki log gider
- --previous artık yok
- Aynı hata döner
- Neden yerinde duruyor
- Kök neden bilinmez
- Bir dahaki sefere yine
- Yöntem: önce oku
- Salt okunur dört adım
- get, describe, logs, rsh
- Kök neden cümlesi
- Değişiklikten önce yazın
- Tek değişiklik
- Bir alan, bir değer, bir gözlem
- Doğrulama
- rollout status ve READY 1/1
- vs

**Ana mesaj:** Arızayı hemen inceleyin; silinen Pod, kanıtı da götürür.

::: notes
Süre: 2 dk.
İlk refleks çoğu zaman Pod'u silmek. Bu bazen belirtiyi geçici olarak kaldırır ama nedeni yok eder: event'ler kaybolur, önceki container'ın logu gider ve aynı hata döner. Sağdaki sütun alternatif: salt okunur adımlar, kök neden cümlesi, tek değişiklik, doğrulama.
Event'ler varsayılan olarak yaklaşık bir saat tutulur; arızayı hemen inceleyin. LAB-08-06'nın ilk beş dakikasında Pod silen olursa sınıfa gösterin.
Soru: Son arızanızda Pod'u sildiniz mi? Ne kaybettiniz?
:::

## 50. oc logs boş geldi: log yok mu, yoksa yanlış container mı?
<!-- type: diagram -->

*oc logs şimdiki container'ın logudur; çöken önceki container için --previous gerekir.*

- Örnek çıktı · şimdiki container
- oc logs POD
- (boş olabilir: yeni container henüz bir şey yazmadı)
- Örnek çıktı · önceki container
- oc logs POD --previous
- REPORT_TIMEZONE must be a valid zone,
- got 'Europe/Istanbull'
- describe'da en değerli alanlar
- State · Last State
- Reason · Exit Code
- Restart Count
- Events (en altta)
- Event'ler yaklaşık bir saat tutulur.

**Ana mesaj:** Container hiç başlamadıysa log yoktur; bütün bilgi event'tedir.

::: notes
Süre: 2 dk.
oc logs şimdiki container'ın logudur. CrashLoopBackOff'taki bir Pod'da şimdiki container ya henüz başlamamıştır ya da yeni başlamıştır; log boş olabilir. OpenShift Local 5.0.0 provasında çok hızlı çöken uygulamalarda düz oc logs da son hatayı gösterdi, ama buna güvenmeyin: çöken önceki container'ın logu için dash dash previous, kısaca dash p kullanın. Pod tam o anda Error durumundaysa dash dash previous birkaç saniye unable to retrieve container logs diyebilir; tekrar deneyin. Üstteki pencere şimdiki container'ı, alttaki önceki container'ı gösteriyor; çıktılar örnektir.
Sağdaki kutular describe'ın en değerli satırları: State ve Last State, Reason ve Exit Code, Restart Count ve en alttaki Events.
Container hiç başlamadıysa, örneğin ImagePullBackOff'ta, log yoktur; bütün bilgi event'tedir.
Soru: oc logs boş geldi. Bu uygulamanın bir şey yazmadığı anlamına mı gelir?
:::

## 51. oc debug: çöken uygulamanın ortamına çökmeden girin
<!-- type: diagram -->

*İş yükünün Pod şablonundan kopya bir Pod açar; kabukla birlikte probe'suz çalışır.*

- Deployment
- Pod şablonu
- oc debug
- Kopya Pod
- kabuk açılır
- oc debug deployment/AD
- Aynen kalır
- Image ve ortam değişkenleri
- ConfigMap ve Secret volume'leri
- Güvenlik bağlamı (SCC)
- Değişir
- Komut /bin/sh ile değişir
- Probe'lar kaldırılır
- Etiketler silinir: Service'e karışmaz
- --as-root developer ile çalışmaz: root için SCC gevşetilmez. oc debug node/… cluster-admin ister (M10).

**Ana mesaj:** oc debug uygulamayı değil, ortamı başlatır; kabuktan çıkınca kopya silinir.

::: notes
Süre: 3 dk.
oc rsh yalnızca çalışan container'a girer; container birkaç saniyede bir çöküyorsa giremezsiniz. Burada oc debug devreye girer. Verdiğiniz iş yükünün Pod şablonundan bir kopya Pod başlatır.
Yeşil kutu aynen kalanlar: image, ortam değişkenleri, ConfigMap ve Secret volume'leri, güvenlik bağlamı. Böylece çöken uygulamanın tam ortamında bakarsınız. Sarı kutu değişenler: container'ın komutu kabukla değiştirilir, probe'lar kaldırılır, etiketler silinir ki kopya Pod Service'e ve ReplicaSet'e karışmasın. Kabuktan exit ile çıkınca kopya Pod silinir; dash dash sonrası komut verirseniz kabuk açılmaz, komut çalışır ve Pod silinir.
as root normal kullanıcıda SCC buna izin vermediği için çalışmaz; Sandbox'ta ve ENV-01'de developer ile kullanmayın. oc debug node M10'un konusu ve cluster-admin ister.
Sık hata: oc debug kabuğunda oc komutu çalıştırmaya çalışmak. Şu an container'ın içindesiniz; exit.
Soru: oc rsh neden bu arızada işe yaramaz?
:::

## 52. Kanıtı toplu almak: inspect ve must-gather
<!-- type: cards -->

- oc adm inspect ns/PROJE
- Proje kaynakları, Pod YAML, event ve loglar tek dizinde.
- Sır uyarısı
- Secret değerleri çıkar; düz env, ConfigMap ve loglar kalır: paylaşmadan temizleyin.
- oc adm must-gather
- Bütün cluster verisi; cluster-admin ister, Seviye 2.

**Ana mesaj:** Ekran görüntüsü yerine toplu kanıt gönderin; tek nesne için inspect Pod'ları toplamaz.

::: notes
Süre: 1 dk.
Bir arızayı başka bir ekibe ya da destek birimine iletirken ekran görüntüsü yerine toplu kanıt gönderilir. oc adm inspect ns ve proje adı, projenin kaynaklarını, Pod YAML'larını, event'lerini ve loglarını bir dizine toplar. Tek bir Deployment için inspect yalnızca o Deployment'ın YAML'ını yazar; teşhis kanıtı için ad alanını inceleyin.
Uyarı: Secret değerleri dökümden çıkarılır ama Deployment ve Pod YAML'larındaki düz env değerleri, ConfigMap içerikleri ve loglar sır içerebilir; paylaşmadan önce temizleyin. Must-gather cluster-admin ister ve Seviye 2'de kullanılacak.
Soru: Dizini paylaşmadan önce neye bakarsınız?
:::

## 53. Demo D4: çöken container'a oc debug ile girmek (8 dk)
<!-- type: flow -->

*oc debug uygulamayı değil, ortamı başlatır.*

- oc get pods
- 1 · Çöken iş yükü
- Betik yolu yanlış; Pod CrashLoopBackOff.
- oc rsh
- 2 · oc rsh yetmez
- Container saniyelerde çöker; girilemez.
- oc debug
- 3 · oc debug
- Aynı ortam, kabukla, probe'suz.
- ls -l /yol
- 4 · Eksik dosya
- Yolu içeride görün; kök neden cümlesini yazın.

**Ana mesaj:** LAB-08-06'nın ikinci hastasını kullanmayın; demo için ayrı iş yükü hazırlayın.

::: notes
Süre: 8 dk.
Eğitmen demosu D4, sekiz dakika; planın ikinci demo fikri. Betik yolu yanlış olan, çöken bir iş yükünü gösterin. Önce oc rsh deneyin ve neden başarısız olduğunu sınıfa söyletin. Sonra oc debug deployment ile içeri girin, eksik dosyayı gösterin ve kök neden cümlesini birlikte yazın.
LAB-08-06'nın Hasta 2'sini kullanmayın; öğrenciler onu labda çözecek. Mesaj: oc debug uygulamayı değil, ortamı başlatır. Ekranda Secret ya da token olmasın; çıktılar örnektir.
Soru: Kabuktan çıkınca kopya Pod'a ne olur?
:::

## 54. LAB-08-06 — İlk Teşhis: Event, Log ve oc debug
<!-- type: lab -->

- LAB-08-06
- İlk Teşhis: Event, Log ve oc debug
- Süre
- 30 dk
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Rehberli
- Bu labda
- İki bozuk iş yükünü kurun
- Durum, event, log sırasıyla bakın
- --previous ile son sözleri okuyun
- oc rsh'nin neden yetmediğini görün
- oc debug ile ortamı inceleyin
- Kök nedeni yazın, tek değişiklik yapın
- Başarı ölçütü: İki iş yükü 1/1 Running ve RESTARTS 0; her hasta için kök neden cümlesi ve teşhis notu dolu.

**Ana mesaj:** İki iş yükü 1/1 Running ve RESTARTS 0; her hasta için kök neden cümlesi ve teşhis notu dolu.

::: notes
Süre: 30 dk lab.
Lab dosyası: labs/LAB-08-06-first-diagnosis-events-logs-debug.md. Atlanamaz. Manifest'ler labs/files/lab-08-06 dizinindedir. Adım 1'de çökmenin oluşması için yaklaşık 1 dakika beklenir; bu sırada teşhis sırası kartını ekranda bırakın.
İlk beş dakikada Pod silen olursa sınıfa gösterin. Sık hatalar: oc logs boş gelince log yok demek, oc debug kabuğunda oc komutu çalıştırmak. Adım 11 (oc adm inspect) isteğe bağlıdır; sır uyarısını tekrarlayın.
LAB-08-06, projede notes-api ImageStreamTag'inin bulunmasını bekler; LAB-08-01 ya da LAB-08-05'ten gelir.
Soru: Hasta 1'in kök neden cümlesini söyleyin.
:::

## 55. Pod'un içine giren her şey: arızalar bu oklardan birindedir
<!-- type: diagram -->

- Image
- registry · ImageStream · pull secret
- ConfigMap notes-api
- env · envFrom · volume
- Secret notes-db
- secretKeyRef · volume
- PVC notes-db
- volumeMount
- Pod · container
- beş girdi birleşir
- Probe'lar
- kubelet denetler
- İstek ve limit
- zamanlama · cgroup
- EndpointSlice · Route
- readiness geçince
- Yanlış image: ImagePullBackOff · yanlış ConfigMap: CrashLoopBackOff · yanlış Secret anahtarı: CreateContainerConfigError · PVC Pending: Pod Pending.

**Ana mesaj:** Image dışında beş girdi daha doğru olmalı; belirti hangi okun bozuk olduğunu söyler.

::: notes
Süre: 2 dk.
Bir Pod'un sağlıklı çalışması için image dışında beş girdi daha doğru olmalı: ConfigMap, Secret, PVC birleşiyor; probe'lar ve istek ile limit kubelet ve cgroup üzerinden denetliyor. Arızaların neredeyse tamamı bu altı oktan birindedir.
Alttaki satır belirtileri eşliyor: image adı ya da kimliği yanlışsa ImagePullBackOff; ConfigMap ya da Secret yok ya da anahtar yoksa CreateContainerConfigError; ConfigMap değeri geçersizse uygulama çıkar ve CrashLoopBackOff; PVC Pending ise Pod da Pending; readiness başarısızsa Running ama 0/1 ve Route 503; liveness yanlışsa RESTARTS artar; bellek limiti düşükse OOMKilled; kota aşılıyorsa Pod hiç oluşmaz.
Sağ altta readiness geçince Pod EndpointSlice'a ve oradan Route'a girer.
Soru: Bir Pod CreateContainerConfigError veriyor. Altı oktan hangisini kontrol edersiniz?
:::

## 56. Teşhis karar ağacı: oc get pods → STATUS
<!-- type: diagram -->

- oc get pods
- STATUS?
- Pod yok
- describe rs: kota (exceeded quota), SCC (forbidden)
- Pending
- Events: PVC Pending? Insufficient cpu ya da memory?
- ErrImagePull · ImagePullBackOff
- Events: manifest unknown, unauthorized · RB-019
- CreateContainerConfigError
- Events: eksik ConfigMap, Secret ya da anahtar
- CrashLoopBackOff · Error
- Last State, Exit Code, logs --previous · RB-018
- Running ama READY 0/1
- Readiness probe failed; bağımlılık ayakta mı?
- READY 1/1 ama hata
- oc logs; Service, EndpointSlice, Route (M07)

**Ana mesaj:** İlk ayrım: Pod var mı, container hiç başladı mı, başlayıp çıkıyor mu?

::: notes
Süre: 3 dk.
Genel karar ağacı. Her şey oc get pods ile başlar ve STATUS sütunu yolu seçer. Pod yoksa ReplicaSet ya da Deployment'ın describe çıktısına bakın: kota ve SCC hataları orada. Pending ise Pod'un event'leri: PVC Pending mi, Insufficient cpu ya da memory mi. ImagePullBackOff ise event'lerde image adı ve hata ifadesi; RB-019. CreateContainerConfigError ise eksik ConfigMap, Secret ya da anahtar. CrashLoopBackOff ya da Error ise Last State, çıkış kodu ve önceki log; RB-018. Running ama 0/1 ise readiness; bağımlılık ayakta mı. 1/1 ama hata varsa log, Service, EndpointSlice ve Route, M07'nin istek yolu.
Ağacı ezberletmeyin; ilk ayrımı vurgulayın: container hiç başladı mı?
Soru: Status Running, READY 0/1; ilk komutunuz nedir?
:::

## 57. CrashLoopBackOff karar ağacı (RB-018)
<!-- type: diagram -->

- CrashLoopBackOff
- describe + logs -p
- OOMKilled · kod 137
- Bellek limiti düşük: limiti artırın (N8)
- Error 137 ya da 143, log boş
- Hatalı liveness: probe yolu ve portu (N7)
- Error 1, logda yığın izi
- Uygulama hatası ya da yapılandırma (N1 N2 N3)
- Logda Permission denied
- Root isteyen image: image'ı düzeltin (N5)
- Completed · kod 0
- Süreç ön planda kalmıyor (N9)
- 126, 127, exec format error
- Komut, yol ya da mimari yanlış (N6)
- Container hiç başlamadı
- CreateContainerConfigError: ConfigMap ya da Secret (N4)

**Ana mesaj:** Çıkış kodu ve son log satırı nedeni ayırır; Pod'u silmeyin, anyuid aramayın.

::: notes
Süre: 3 dk.
Bu ağaç RB-018'in dördüncü ve yedinci bölümlerinden. CrashLoopBackOff bir neden değil belirtidir: container başlıyor, çıkıyor, kubelet her başarısızlıktan sonra artan bir süre bekliyor; varsayılan olarak 10 saniyeden başlayıp ikiye katlanır ve beş dakikada sabitlenir, 10 dakika sorunsuz çalışırsa sayaç sıfırlanır.
Satırlar çıkış koduna göre. OOMKilled ve 137: bellek limiti. 137 ya da 143 ve logda hata yok: liveness yanlış, event'e bakın. Çıkış kodu 1 ve yığın izi: uygulama hatası ya da yapılandırma. Permission denied: root isteyen image; çözüm image'ı düzeltmek, anyuid değil. Completed ve 0: süreç ön planda kalmıyor. 126, 127 ya da exec format error: komut, yol ya da mimari. En altta container hiç başlamadıysa CreateContainerConfigError.
notes-api FAULT_MODE crash ile üç kodunu kullanır, gunicorn'un işçi başlatılamadı kodu. Runbook'ta teşhis komutları ve çözüm adımları var; ekranda bölüm 6 ve 7'yi gösterin. N numaraları runbook'un neden tablosuna karşılık gelir.
Soru: Çıkış kodu 3 ile 137'yi nasıl ayırırsınız?
:::

## 58. ImagePullBackOff karar ağacı (RB-019): kanıt event'tedir
<!-- type: diagram -->

- ImagePullBackOff
- describe → Events
- manifest unknown, not found
- Yanlış tag ya da depo: oc set image (N1 N2)
- unauthorized
- Kimlik yok: pull secret ve servis hesabı (N3 N4)
- toomanyrequests
- Hız sınırı: kimlikli çekme ya da başka kaynak (N5)
- no such host, timeout, x509
- Ağ, DNS ya da sertifika: yöneticiye (N6 N7)
- no matching manifest
- Mimari uyumsuz: doğru etiket (N10)
- InvalidImageName
- Geçersiz ad: büyük harf, boşluk (N11)
- Build bitmedi
- ImageStreamTag bekliyor: build'i bekleyin

**Ana mesaj:** Pod'u silmeyin: yeni Pod aynı hatayı alır ve kanıt gider; event'teki tam image adını kopyalayın.

::: notes
Süre: 3 dk.
Bu ağaç RB-019'dan. Container hiç başlamadığı için oc logs boştur; bütün bilgi event'lerdedir. Satırlar event'te aranacak ifade: manifest unknown ya da not found yanlış etiket ya da depo; unauthorized kimlik yok ya da servis hesabına bağlı değil; toomanyrequests Docker Hub anonim hız sınırı; no such host, timeout ve x509 ağ, DNS ya da sertifika ve proje kullanıcısının çözemeyeceği bir şey, yöneticiye eskale edilir; no matching manifest mimari uyumsuzluğu; InvalidImageName geçersiz ad.
Son satır OpenShift'e özgü: image bir ImageStreamTag'den geliyorsa ve build henüz bitmediyse Pod geçici olarak ImagePullBackOff gösterebilir; build bitince tetikleyici düzeltir.
Önemli uyarılar: bazı registry'ler var olmayan depo için de unauthorized döndürür; event metinleri registry'ye göre değişir, anahtar sözcükleri arayın ve gerçek metni field-notes'a yazın. Tag için oc set image; tetikleyicili image'da ImageStream'i düzeltin, aksi halde tetikleyici değişikliğinizi geri yazar.
Soru: ImagePullBackOff'ta Pod'u silmek neden işe yaramaz?
:::

## 59. Yapılandırma sınırları: yapılmaz, önerilmez, desteklenir
<!-- type: table -->

- Yapılandırma
- Durum
- Not
- Veritabanı Deployment'ını çok kopyaya ölçeklemek
- Yapılmaz
- Veri bozulması riski (RWO)
- RWO PVC'li Deployment'ta RollingUpdate
- Önerilmez
- Rollout kilitlenir; Recreate
- HPA ile veritabanı ölçeklemek
- HPA durumsuz iş yükleri içindir
- HPA, CPU isteği olmayan Deployment'ta
- Çalışmaz
- Yüzde isteğe göre hesaplanır
- Root isteyen image ve anyuid SCC
- Cluster-admin ister; Sandbox'ta yapılamaz
- Helm v3
- 4.22'de destekli
- 5.0'da çalışır; sonraki sürümden önce v4
- OpenShift Local'da izleme açmak
- Desteklenir
- En az 14 GiB önerilir; geri alınamaz
- OpenShift Local'ı bulut VM'inde iç içe sanallaştırmayla çalıştırmak
- Desteklenmez / deneysel
- Kursun GCP yolu bilinçli tercih

**Ana mesaj:** Kullanılan API'ler 4.22 ve 5.0'da aynıdır: lablar iki sürümde aynı adımlarla yapılır.

::: notes
Süre: 1 dk.
Desteklenen ve desteklenmeyen yapılandırmalar. Veritabanı Deployment'ını RWO PVC ile çok kopyaya ölçeklemek yapılmaz; RWO ile RollingUpdate önerilmez; HPA veritabanı için kullanılmaz; HPA CPU isteği olmayan Deployment'ta çalışmaz. Root isteyen image'ı anyuid ile çalıştırmak önerilmez ve Sandbox'ta yapılamaz.
Helm v3 4.22'de destekli, 5.0'da çalışır ama sonraki sürümden önce v4'e geçilmeli. OpenShift Local'da izlemeyi açmak desteklenir ama sonradan kapatılamaz. OpenShift Local'ı bulut VM'inde iç içe sanallaştırmayla çalıştırmak desteklenmez, deneyseldir; kursun GCP yolu bilinçli bir tercihtir.
Sürüm farkı: oc set komutları, oc debug ve oc secrets link 4.22 ve 5.0'da aynı; oc kustomize sürümü 4.22'de v5.7.1, 5.0'da v5.8.1.
Soru: Bu listeden günlük işinizde hangisine en çok rastlarsınız?
:::

## 60. Testte çalışan sipariş API'si canlıda CrashLoopBackOff
<!-- type: diagram -->

*Cuma akşamı aynı image canlıya alındı; Pod'ları silmek işe yaramadı.*

- Durum
- Exit Code 1 ve OOMKilled 137: iki Pod, iki iz
- Loglar
- logs --previous: REPORT_TIMEZONE must be a valid zone
- Kaynaklar
- Bellek limiti 512Mi'den 128Mi'ye inmiş; logda iz yok
- Karşılaştır
- diff <(oc get cm … -n test) <(oc get cm … -n canli)
- Düzelt
- ConfigMap ve limit · rollout restart · status
- Önle
- overlay · configMapGenerator · açılışta doğrulama

**Ana mesaj:** Önleme: ortam farkı Kustomize overlay ile, Git'te gözden geçirilerek yönetilir.

::: notes
Süre: 2 dk.
Gerçek hayat senaryosu: bir lojistik şirketinin sipariş takip API'si test projesinde haftalardır sorunsuz. Cuma akşamı aynı image canlıya alınıyor ve birkaç dakika içinde Pod'lar CrashLoopBackOff'a düşüyor. Ekip önce Pod'ları siliyor, yenileri de aynı hale geliyor.
Teşhis: iki Pod'da iki ayrı iz var, biri Error ve 1, öteki OOMKilled ve 137. Birinci Pod'un önceki logunda zaman dilimi değeri geçersiz: canlı ConfigMap elle yazılmış ve yazım hatası içeriyor. İkincisinde biri maliyet düşsün diye bellek limitini 512'den 128 Mi'ye indirmiş; logda iz yok. İki ortamın ConfigMap'lerini diff ile karşılaştırın. Düzeltme: ConfigMap ve limit, restart, status; geri alma planı rollout undo. Önleme: overlay'ler, configMapGenerator, uygulamanın açılışta yapılandırmasını doğrulaması; bu senaryoda zaten yazıyordu, okuyan olmadı.
LAB-08-03, 06 ve 07 bu senaryonun küçük provalarıdır.
Soru: Ekip Pod'ları silerek ne kaybetti?
:::

## 61. Demo D5: var olmayan etiket ve geri alma (6 dk)
<!-- type: flow -->

*Image hatasında kanıt event'tedir; Pod silmek bir şey çözmez.*

- oc set image
- 1 · Olmayan etiket
- oc set image ile var olmayan bir tag verin.
- oc get pods
- 2 · ErrImagePull
- Önce ErrImagePull, sonra ImagePullBackOff.
- oc describe
- 3 · Log boş
- Container başlamadı; kanıt event'te.
- rollout undo
- 4 · Geri alın
- Event'teki ifadeyi okuyun; rollout undo.

**Ana mesaj:** Kısa tutun; LAB-08-07 ile aynı image'ı kullanmayın.

::: notes
Süre: 6 dk.
Eğitmen demosu D5, altı dakika, kısa tutun. oc set image ile var olmayan bir etiket verin; Pod'un ErrImagePull ve sonra ImagePullBackOff'a geçişini gösterin. oc logs'un boş olduğunu, bütün bilginin event'te olduğunu gösterin ve event'teki ifadeyi sınıfla okuyun. Sonra oc rollout undo ile geri alın.
LAB-08-07'nin ilk ticket'ını ele vermeyin: demoda farklı bir image kullanın. Mesaj: image hatasında kanıt event'tedir; Pod silmek bir şey çözmez. Çıktılar örnektir.
Soru: Event'te hangi ifade yanlış etiketi, hangisi kimlik eksikliğini gösterir?
:::

## 62. Challenge haritası: beş ticket, tek yöntem
<!-- type: diagram -->

*Hangisinin neden bozuk olduğu söylenmez; elinizde ticket'lar, teşhis sırası ve iki runbook var.*

- T1 · m08-catalog
- Katalog dünden beri açılmıyor; sabah sürüm yükseltildi.
- T2 · m08-billing
- Fatura servisi hiç ayağa kalkmadı.
- T3 · m08-orders
- Sipariş servisi açılıp kapanıyor.
- T4 · m08-legacy
- Kampanya sayfası podman'da çalışıyor, OpenShift'te çalışmıyor.
- T5 · m08-reports
- Rapor sayfası açılıyor, kesiliyor, yine açılıyor.
- Her ticket için
- 1 · Durum ve event
- 2 · Log ve içeri bakma
- 3 · Kök neden cümlesi
- 4 · En küçük düzeltme
- 5 · Doğrulama: --status

**Ana mesaj:** Pod silmek, anyuid ve Deployment'ı yeniden kurmak düzeltme sayılmaz.

::: notes
Süre: 5 dk lab.
Challenge'ın haritası: beş ticket, her biri ayrı bir uygulama. Ticket metinleri kullanıcının yazdığı gibi; neden bozuk olduklarını bu slaytta söylemiyoruz. Sağdaki beş adım her ticket için aynı: durum ve event, log ve içeri bakma, kök neden cümlesi, en küçük düzeltme, doğrulama.
Kurallar: teşhis sırasıyla ilerleyin; kök nedeni bir cümleyle rapor tablosuna yazmadan değiştirmeyin; en küçük düzeltme tek alan, tek değer; Pod silmek, betiği yeniden çalıştırmak ya da anyuid düzeltme sayılmaz; kimlik bilgisi ve parola yazmayın; betiğin dosyasını challenge bitmeden açmayın. İlk ayrım: container hiç başlamadı mı, başlayıp çıkıyor mu.
Cevaplar instructor klasöründe; ekranda paylaşmayın ve slayta eklemeyin. 25. dakikada 2 dakikalık bir ara toplantı simüle edebilirsiniz.
Soru: İlk ayrımı hangi sütundaki bilgiyle yaparsınız: READY mi, RESTARTS mı?
:::

## 63. LAB-08-07 — Challenge: CrashLoopBackOff ve ImagePullBackOff Avı
<!-- type: lab -->

- LAB-08-07
- Challenge: CrashLoopBackOff ve ImagePullBackOff Avı
- Süre
- 45 dk
- Ortam
- ENV-00 · ENV-01
- Yetki
- developer
- Tür
- Challenge
- Bu labda
- Betikle beş arıza kurun
- Her ticket için teşhis sırasını uygulayın
- Kök nedeni önce yazın, sonra düzeltin
- En küçük düzeltmeyi uygulayın: tek alan
- Rapor tablosunu doldurun, temizleyin
- Başarı ölçütü: --status beş iş yükünü hazır ve 200 gösterir; rapor tablosunda kök neden cümleleri ve kanıtlar var; SCC gevşetilmedi; sır yok.

**Ana mesaj:** --status beş iş yükünü hazır ve 200 gösterir; rapor tablosunda kök neden cümleleri ve kanıtlar var; SCC gevşetilmedi; sır yok.

::: notes
Süre: 40 dk lab.
Lab dosyası: labs/LAB-08-07-break-and-fix-challenge.md. Kısaltılmaz. Önce seçeneksiz önizleme, sonra apply, iki dakika bekleme, sonra status. Betik cluster-admin oturumunu ve sistem projelerini reddeder; önce oc whoami ve oc project -q.
Kotaya yer olsun diye LAB-08-05 nesnelerini önceden temizlettirin. Sık hatalar: ImagePullBackOff'ta Pod silmek; kimlik bilgisi uydurmak; arıza için anyuid aramak; kota dolunca ReplicaSet event'ine bakmamak. Raporda parola ve token olmasın.
Betik ve rapor şablonu hazır; ENV-01 Route adresleri 127.0.0.1 dışına gidiyorsa status için resolve ip seçeneği vardır. Not: betik henüz gerçek bir kümede çalıştırılmadı, ders öncesi bir kez deneyin.
Soru: Hangi ticket'ta event, hangisinde log kanıt oldu?
:::

## 64. Mini proje — notes-app'i üç bileşenle, iki ortam için hazırlayın
<!-- type: lab -->

- Mini proje
- notes-app'i üç bileşenle, iki ortam için hazırlayın
- Teslim
- Markdown dosyası + overlay
- Ölçüt
- Çalışırlık · kalıcılık · teşhis notu
- Bu labda
- Üç bileşeni Kustomize ile kurun
- dev ve test overlay: kopya ve ConfigMap farkı
- Her bileşende probe, istek ve limit
- ConfigMap değişince rollout kendiliğinden
- Kalıcılığı kanıtlayın: not ekle, Pod'u sil
- Bilinçli arıza üretin; teşhis notunu yazın
- Başarı ölçütü: Komutlar, overlay farkı, kalıcılık ve rollout kanıtı, teşhis notu var; parola, token, Secret YAML'ı ve kubeconfig yok.

**Ana mesaj:** Komutlar, overlay farkı, kalıcılık ve rollout kanıtı, teşhis notu var; parola, token, Secret YAML'ı ve kubeconfig yok.

::: notes
Süre: 2 dk.
Mini proje kurs bitirme projesi CAP-01'in doğrudan ön çalışması; CAP-01 buna Git'ten build, TLS'li Route, dağıtım notları ve rubric'li değerlendirme ekler. Üç bileşeni Kustomize ile kurun, dev ve test overlay'lerini farklı kopya sayısı ve ConfigMap değerleriyle yazın, Secret adı aynı kalsın. Her bileşende probe ve istek ile limit olsun, değerleri neden seçtiğinizi bir cümleyle yazın.
ConfigMap değişince rollout'un kendiliğinden başlamasını sağlayın; kalıcılığı kanıtlayın; bir arızayı bilerek üretin ve teşhis sırasıyla bulup düzeltin.
Teslim bir Markdown dosyası; parola, token, oc get secret dash o yaml çıktısı ve kubeconfig içeriği bulunmaz; Sandbox kullanıcı adınız yerine KULLANICI yazın. Değerlendirme rubric dosyasında.
Soru: Teşhis notunuzda hangi arızayı üreteceksiniz?
:::

## 65. Tartışma ve mülakat soruları: sınıfla birlikte
<!-- type: cards -->

- Yapılandırma
- ConfigMap'i değiştirdiniz, uygulama eski değeri kullanıyor. Neden?
- Secret
- Secret ile ConfigMap farkı nedir? Secret gerçekten şifreli mi?
- Probe
- Liveness ile readiness farkı; aynı uca bağlamak neden riskli?
- Veri
- Veritabanı Deployment için strateji? PVC yedek midir?
- HPA
- TARGETS unknown gösteriyor. Neleri kontrol edersiniz?
- Teşhis
- ImagePullBackOff'ta Pod'u silmek neden işe yaramaz?

**Ana mesaj:** Önce kendiniz yazın, sonra ikili konuşun; bilmiyorsanız ilgili slayta dönün.

::: notes
Süre: 1 dk.
Altı soru, hepsi bir hedefe bağlı. Yapılandırma: env Pod başlarken okunur, restart gerekir. Secret: base64 şifreleme değildir, ayrı yetkilendirilir. Probe: liveness yeniden başlatır, readiness trafiği keser; aynı ağır uca bağlamak yeniden başlatma fırtınası doğurur. Veri: Recreate ve PVC, ama yedek değildir. HPA: istek, metrik API'si, readiness. Teşhis: yeni Pod aynı hatayı alır, kanıt gider.
Quiz 15 soru: bağlama yolu, Pending PVC nedeni, RWO ve rolling, belirtiden probe türü, OOMKilled, kota hatası, HPA şartları, Helm ve Kustomize eşleştirme, verilen describe çıktısından kök neden, teşhis komutlarını sıralama.
Önce herkes kendi cevabını yazsın, sonra ikili konuşsun.
Soru: Hangi soru en çok tartışma çıkardı?
:::

## 66. Gün sonu disiplini: önce crc stop, sonra VM durdurma
<!-- type: flow -->

*ENV-01'de VM çalıştığı sürece ücretlidir; Sandbox'ta proje silinmez.*

- oc get all,pvc
- 1 · Temizlik
- Lab nesnelerini ve PVC'leri silin; notları dışa alın.
- crc stop
- 2 · crc stop
- VM'de OpenShift Local'ı durdurun.
- gcloud … stop
- 3 · VM durdur
- Cloud Shell'den GCP VM'ini durdurun.
- TERMINATED
- 4 · Doğrula
- Durum TERMINATED olmalı; sözlü teyit verin.

**Ana mesaj:** Silmeden önce oc whoami ve oc project -q; ENV-01'de PV'ler Released kalır, zarar vermez.

::: notes
Süre: 1 dk.
Gün sonu disiplini. Sandbox öğrencileri lab nesnelerini ve PVC'leri siler; Sandbox'ın size verdiği projeyi silmeyin. Sıra modülün sonundan geriye doğrudur: LAB-08-07, 06, 04, 05, sonra 01 ile 03'ün elle kurulanları. ENV-01 öğrencileri lab08-notes projesini siler; silmeden önce oc whoami ve sunucu adresini kontrol edin.
OpenShift Local'ın sınıfı Retain kullandığı için silinen PVC'lerin PV'leri Released kalır ve VM diskinde yer tutar; zarar vermez. Disk gerçekten gerekiyorsa temizlik yalnızca eğitmen gözetiminde yapılır.
Maliyet: GCP VM'i çalıştığı sürece ücretlidir. Sıra kritik: önce crc stop, sonra VM durdurma, durumun TERMINATED olduğunu doğrulayın; sınıfta her ENV-01 öğrencisinden sözlü teyit alın.
Soru: VM'i durdurmadan önce neden crc stop çalıştırıyoruz?
:::

## 67. Özet: M08'de neler öğrendik?
<!-- type: closing -->

- Yapılandırma dışarıda: env Pod başlarken okunur, volume gecikmeyle yenilenir, subPath hiç
- Kalıcı veri: PVC Pod'u korur, yedek değildir; veritabanı Recreate ve tek kopya
- Readiness trafiği keser, liveness yeniden başlatır; OOMKilled kanıtı describe'dadır
- HPA için istek, metrik ve readiness; Helm paketler, Kustomize yamalar, Secret dışarıda
- Teşhis: belirti, event ve log, kök neden, tek değişiklik, kalıcı önlem
- Sıradaki: quiz.md, cheatsheet.md ve M09: OpenShift mimarisi (control plane, etcd, Operator modeli, node).

::: notes
Süre: 2 dk.
Bugün notes-api'yi üretime yaklaştırdık. Yapılandırma dışarıda: ortam değişkeni Pod başlarken okunur, volume gecikmeyle yenilenir, subPath hiç. Kalıcı veri: PVC Pod'u korur ama yedek değildir; veritabanı Recreate ile ve tek kopyayla çalışır. Readiness trafiği keser, liveness yeniden başlatır; OOMKilled'ın kanıtı logda değil describe'dadır. HPA için istek, metrik API'si ve readiness gerekir; Helm paketler ve revizyon tutar, Kustomize yamalar, Secret iki yolda da dışarıda kalır. Teşhiste belirtiden kalıcı önleme beş adım; ImagePullBackOff'ta kanıt event'tedir.
Durum: modül DOCUMENTED; komutlar belge ve kaynak koddan 2026-12-08'de doğrulandı, lablar henüz sahibi tarafından gerçek bir cluster'da çalıştırılmadı. Doğrulanmalı maddeleri field-notes dosyasında. Sonraki modül numarasını kurs planından teyit edin.
Soru: Bu modülden yarın işinizde kullanacağınız tek şey ne?
:::

## 68. Kaynaklar
<!-- type: table -->

- Konu
- Kaynak
- Ne için
- ConfigMap ve Secret
- openshift-docs: nodes-pods-configmaps, nodes-pods-secrets
- Oluşturma, kullanma, güncelleme
- Depolama
- openshift-docs: understanding-persistent-storage
- PV, PVC, reclaim, erişim modları
- Sağlık ve kota
- application-health, quotas, nodes-cluster-limit-ranges
- Probe, ResourceQuota, LimitRange
- HPA, Helm
- nodes-pods-autoscaling, understanding-helm, installing-helm
- Ölçekleme, release, kurulum
- Teşhis
- investigating-pod-issues; runbook RB-018, RB-019
- Pod durumları, debug, komutlar
- Ders notu
- M08 README, bölüm 15 ve 17
- Tam liste; doğrulama 2026-12-08

**Ana mesaj:** Doğrulama 2026-12-08: belge ve kaynak kod; gerçek cluster'da çalıştırılmadı.

::: notes
Süre: 1 dk.
Kaynakların tam listesi ders notunun 15. bölümünde, resmî doküman eşlemesi 17. bölümünde. Doğrulama tarihi 2026-12-08. docs.redhat.com otomatik erişimde HTTP 403 döndürdüğü için belge içerikleri openshift-docs deposunun enterprise-4.22 dalından, oc bayrakları ve davranışları oc kaynak kodundan doğrulandı; Red Hat Knowledgebase'deki Helm uyumluluk matrisine erişilemedi, doğrulanamadı.
Sandbox kısıtları, yani StorageClass, kota, LimitRange, HPA ve metrikler, doğrulanmalı olarak işaretli; ders öncesi bir kez deneyip field-notes dosyasına yazın. Birincil kaynak resmî belgelerdir.
Soru: Takıldığınızda ilk hangi kaynağa bakacaksınız?
:::
