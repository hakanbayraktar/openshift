# M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum: Slayt Metni ve Konuşmacı Notları

M17 destesinin (`M17-cloud-provisioning-aws-installation.pptx`) slayt metinleri ve konuşmacı notları.

> **Not:** Bu dosya sunum kaynak betiğinden üretilir; slayt metinlerinin ve konuşmacı notlarının okunabilir kopyasıdır. Düzenleme sunum betiğinde yapılır.

## 1. Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum
<!-- type: cover -->

- MODÜL 17 · SEVİYE 2 — ORTA / YÖNETİCİ
- Hesap hazırlığından imhaya: IAM, Route 53, kota, install-config, IPI kurulumu, kurulum sonrası tur, imha ve yetim kaynak taraması.
- Süre
- Teori 275 dk · lab 535 dk
- Ön koşul
- M16 · M02
- Ortam
- ENV-10 (AWS IPI) · ücretli
- İmha ve fatura
- destroy · yetim tarama · sıfır sayım
- Cluster
- Machine API · CCO · Ingress
- IPI kurulumu
- create cluster · bootstrap · CVO
- AWS hazırlığı
- IAM · Route 53 · kota · bütçe
- Hesap düzeni
- kimlik · ağ · etiket · sorumluluk

::: notes
Süre: 2 dk.
M17'ye hoş geldiniz. M16'da kurulumun yapı taşlarını ve yöntemlerini haritaladık. Şimdi o haritayı gerçek bir altyapıya, AWS'ye uyguluyoruz. M18'de bunun tersini yapacağız: orada installer'ın konuşacağı bir bulut API'si yok.
Sağdaki katmanlar modülün yolu. En altta hesap düzeni: kimlik, ağ, etiket, sorumluluk. Üstünde AWS hazırlığı: IAM, Route 53, kota, bütçe. Sonra IPI kurulumu, sonra çalışan cluster ve en üstte imha ve fatura.
Plan: iki yoğun gün. Teori 275 dakika (açılış, S1-S10, gün sonu kapanışları); lab süreleri toplamı 535 dakika, bunun yaklaşık 135 dakikası kurulum ve imha beklemesi. Bilgiler 2026-12-08 tarihinde 4.22 ve 5.0 belgelerinin kaynak dosyalarından doğrulandı. Modül durumu DOCUMENTED: hiçbir lab henüz gerçek bir AWS hesabında çalıştırılmadı, kurulum ve imha süreleri ölçülmedi.
Bu modül hiçbir fiyat vermez. Tutar bölgeye ve zamana göre değişir; tahmin her zaman resmî hesaplayıcıdan, tarih ve bölgeyle alınır.
Soru: Bir müşteri 'AWS'ye OpenShift kuracağız' dediğinde kurulum gününden önce ondan hangi bilgileri istersiniz? Yanıtları tahtaya yazın; gün sonunda bu listeye döneceğiz.
:::

## 2. Tek komutun arkasındaki altı soru
<!-- type: diagram -->

*openshift-install create cluster tek komuttur; ama hazırlığı ve bedeli sizindir.*

- Hangi kimlikle?
- Kurulum kimliği ve anahtarın yeri
- Hangi alan adı?
- Route 53 zone ve NS delegasyonu
- Kota yeter mi?
- vCPU, Elastic IP, VPC
- Kaç saat açık?
- Bütçe, onay kaydı, imha saati
- Yarıda kalırsa?
- Ne silinir, kim siler
- Silindiğini nasıl kanıtlarsınız?
- Etiket taraması, sayım, fatura
- Hesap
- LAB-17-01..04
- Dosya
- LAB-17-05
- Kurulum
- LAB-17-06
- Tur
- LAB-17-07
- İmha
- LAB-17-08
- Karar
- LAB-17-09..11

**Ana mesaj:** Bu modül altı sorunun yanıtını sırayla, önce elle sonra installer ile gösterir.

::: notes
Süre: 3 dk.
Bir bulutta IPI kurulumu ilk bakışta tek komuttur: openshift-install create cluster. Komut birkaç on dakikada ağı, sunucuları, yük dengeleyicileri ve DNS kayıtlarını oluşturur. Ama arkasında altı soru var. Hangi kimlikle çalışacağız ve anahtarı nerede duracak? Alan adı hangi zone'da, devredildi mi? Seçilen bölgede kota yeter mi? Kurulum kaç saat açık kalacak, bedeli ne? Kurulum yarıda kalırsa ne silinecek, kim silecek? Ve silindiğini nasıl kanıtlayacağız?
Alttaki altı kutu modülün yolu ve lab kimlikleri. Hesap hazırlığı LAB-17-01 ile 04; install-config LAB-17-05; kurulum LAB-17-06; kurulum sonrası tur LAB-17-07; imha LAB-17-08; teşhis ve karşılaştırmalar LAB-17-09 ile 11.
Vurgu: Kurulum başarılı da olsa başarısız da olsa aynı gün imha zorunludur. Bu modülün en önemli alışkanlığı budur.
Soru: Bu altı sorudan hangisi sizin kurumunuzda en çok es geçilir?
:::

## 3. Bu modülün sonunda neler yapabileceksiniz?
<!-- type: cards -->

- H1 · Açıklar
- Hesap düzeni; GCP ↔ AWS eşler.
- H2 · Hazırlar
- IAM, Route 53, kota kontrolü.
- H3 · Özelleştirir
- install-config.yaml: tip, AZ, ağ, kip.
- H4 · Kurar
- IPI; bootstrap izler, doğrular.
- H5 · İlişkilendirir
- AWS kaynağı ↔ cluster nesnesi.
- H6 · İmha eder
- Yetim ve fatura kontrolü.
- H7 · Sorun giderir
- Başarısız kurulum, loglar.
- H8 · Karşılaştırır
- IPI, UPI, ROSA, metal; maliyet.

**Ana mesaj:** Ölçüm: kota raporu, install-config, kurulum ve imha kaydı, maskeli kanıt.

::: notes
Süre: 3 dk.
Sekiz hedef; fiillere dikkat: açıklar, hazırlar, özelleştirir, kurar, ilişkilendirir, imha eder, sorun giderir, karşılaştırır.
İzlenebilirlik: H1 LAB-17-01'de; H2 LAB-17-02, 03 ve 04'te; H3 LAB-17-05'te; H4 LAB-17-06'da; H5 LAB-17-07'de; H6 LAB-17-08'de; H7 LAB-17-09'da; H8 LAB-17-04, 10 ve 11'de ölçülür. Ders notundaki izlenebilirlik tablosunda quiz ve mini proje bağlantıları da var.
Dürüst kapsam: ücretli adımlar (LAB-17-03 zone, LAB-17-06 cluster, LAB-17-07 ölçekleme) yalnızca onaylı bütçeyle yapılır. Bütçe sıfırken bu lablar BLOCKED kalır ve kayıtlı kanıt veya akış şemasıyla izlenir. Uydurma çıktı göstermeyeceğiz; örnek çıktılar örnek diye işaretlenir.
Soru: Sekiz hedeften hangisi işinizde ilk gün işe yarayacak?
:::

## 4. İki gün: hazırlık, sonra kur-gez-imha et
<!-- type: chevrons -->

*Her kurulum veya imha bekleme süresi anlatımla doldurulur.*

- 1. gün · Hesap ve hazırlık
- S1-S4 · LAB-17-01..05 · yaklaşık 7 sa
- 2. gün sabah · Kurulum ve tur
- S5-S7 · LAB-17-06, 07 · cluster açık
- 2. gün öğleden sonra · İmha ve karar
- S8-S10 · LAB-17-08..11 · yaklaşık 4 sa
- Cluster yok; ücretli tek kaynak eğitmenin zone'u
- Cluster yalnızca bu yarıda açık; kapı F.0
- İmha öğle arasından önce başlar; anahtar kapanır

**Ana mesaj:** Süreler eğitmen planındandır; kurulum ve imha süreleri ölçülmedi, field-notes ile güncellenir.

::: notes
Süre: 2 dk.
Önerilen model iki yoğun gün; daha rahat tempo için üç günlük alternatif ders notunda. Birinci gün hesap ve hazırlık: cluster yoktur, ücretli tek kaynak eğitmenin Route 53 zone'udur. İkinci gün kurulum, tur, imha ve karşılaştırma: cluster yalnızca ilk yarıda açıktır ve öğle arasından önce imha başlar.
Maliyete göre kurulmuş bir düzen bu: kurulumun başlamasından imhanın başlamasına yaklaşık üç saat; imha süresi buna eklenir. İkisi de tahmindir, ölçülmedi.
Kurulum bekleme anları S5-S6'ya, imha beklemesi S8-S9'a yerleştirilmiş.
Soru: Hesabınızda ders sırasında açılan bir şeyi gün sonunda kimin kapatacağını şimdiden söyleyebilir misiniz?
:::

## 5. Kim ne yapar, kimin bütçesi var?
<!-- type: board -->

*Varsayılan düzen: cluster'ı tek kişi, eğitmen kurar ve imha eder.*

- Eğitmen
- tek ücretli kaynak sahibi
- Zone ve cluster'ı yalnızca o açar
- Kurulum ve imhayı ekranda yürütür
- Yazılı onay kaydı olmadan ücretli demo yok
- Anahtarı gün sonunda Inactive yapar
- Öğrenci
- ücretsiz labları kendi yapar
- LAB-17-01, 04 (sayfa), 05 (çevrimdışı), 10, 11
- Kurulum ve imhayı eğitmen ekranından izler
- Kendi hesabında yalnız kendi yazılı onayıyla
- Paylaşılan hesap ve anahtar yok
- Bütçe 0 günü
- onay yoksa
- Ücretli adım yapılmaz
- LAB-17-02 B, 03, 06, 07, 08 BLOCKED kalır
- Kayıtlı kanıt ve akış şemaları izlenir
- Örnek çıktı "örnek" diye işaretlenir

**Ana mesaj:** Onaylı bütçe ve yazılı onay kaydı yoksa hiçbir ücretli adım çalışmaz.

::: notes
Süre: 5 dk.
Bu slaytı atlamayın; modülün güvenlik kemeri budur. Sınıfta AWS kaynağı oluşturan tek kişi eğitmendir. Öğrenciler ücretsiz labları kendileri yapar: LAB-17-01 salt okunur GCP incelemesi, LAB-17-04 çalışma sayfası, LAB-17-05 çevrimdışı kısım, LAB-17-10 ve LAB-17-11. Kurulumu ve imhayı eğitmenin ekranından izlerler.
Kursun varsayılan onaylı bulut bütçesi sıfırdır. Eğitmenin de onaylı bütçesi yoksa bütçe sıfır günü planı uygulanır: ücretli labların komutları açıklanır, çalıştırılmaz; kayıtlı kanıt henüz yok, yani ilgili slaytlar 'kayıt bekliyor' notu taşır.
Kendi AWS hesabında denemek isteyen öğrenci önce kendi onay kaydını doldurur ve aynı gün imha eder. Paylaşılan hesap ve paylaşılan kurulum anahtarı uygun değildir.
Soru: Onay kaydında hangi dört bilgi yazılı olmalı? (Tarih ve bölge, planlanan süre, tahmin iki sayı olarak, onaylayanın adı.)
:::

## 6. Paylaşılan sorumluluk: neyi AWS üstlenir, neyi siz?
<!-- type: stack -->

- Fatura ve temizlik
- Siz · imha disiplini
- Uygulama ve veri
- Siz
- Cluster işletimi
- Siz · ROSA'da Red Hat
- Ağ kararları
- Siz · CIDR, public/private
- Hesap ve kimlik
- Siz · MFA, bütçe uyarısı
- Donanım, hipervizör
- AWS · veri merkezi
- Üç not
- Atlanamaz satır
- Fatura ve kaynak temizliği sizin sorumluluğunuzdur.
- AWS'nin ifadesi
- Bulutun güvenliği AWS'de, buluttaki güvenlik müşteride.
- IPI'da
- Installer ağı sizin adınıza, sizin kararlarınızla kurar.

**Ana mesaj:** Self-managed cluster'da altı katmanın beşi sizdedir; yalnızca donanım AWS'dedir.

::: notes
Süre: 5 dk.
Veri merkezinde kablolardan uygulamaya her şey kurumun sorumluluğundadır. Bulutta alt katman sağlayıcıya geçer. AWS bunu 'bulutun güvenliği AWS'de, buluttaki güvenlik müşteride' diye özetler; Google Cloud aynı modeli paylaşılan sorumluluk ve paylaşılan kader adıyla anlatır.
Alttan okuyun: fiziksel veri merkezi, donanım ve hipervizör AWS'de. Üstündeki her katman sizde: hesap ve kimlikler, ağ kararları (bölge, CIDR, public veya private), cluster işletimi (self-managed'da kurulum, güncelleme, yedek, izleme; ROSA'da bunu Red Hat SRE yapar), uygulamalar ve veri, ve en üstte fatura ile kaynak temizliği.
Bu tablodaki 'fatura ve temizlik sizin' satırı atlanamaz. Bu modülün geri kalanı o satırın pratiğidir.
Soru: Bulutta veri merkezinin hangi sorumluluğu size kalır? Beklenen yanıt: hesap, kimlik, ağ kararları, cluster işletimi, veri ve fatura.
:::

## 7. Her bulutta aynı altı soru
<!-- type: diagram -->

*Cluster kurmadan önce hesabın kimlik, yetki, ağ, kota, uyarı ve etiket düzeni hazır olmalı.*

- 1 · Kimlik
- Kim yönetir, kurulum hangi kimlikle, her şeye yetkili kimlik nasıl kilitlenir?
- 2 · En az yetki
- Her kimlik yalnızca işi kadar yetki taşıyor mu? Kurulum istisnadır.
- 3 · Ağ
- Hangi bölge, hangi CIDR, hangi portlar dışarıya açık?
- 4 · Kota
- Bölgede kurulumun istediği kaynaklar sığıyor mu?
- 5 · Bütçe uyarısı
- Harcama beklenenden yüksekse kim, ne zaman haberdar olur?
- 6 · Etiket
- Her kaynağın sahibi ve silinme tarihi üzerinde yazıyor mu?

**Ana mesaj:** Altı soruya yanıt yoksa kurulum günü sürprizlerle geçer.

::: notes
Süre: 5 dk.
Kurulumdan önce her bulutta aynı altı soru yanıtlanır. Bir, kimlik: kim yönetir, kurulum hangi kimlikle yapılır, her şeye yetkili kimlik nasıl kilitlenir. İki, en az yetki: her kimlik yalnızca işi kadar yetki taşımalı; kurulum bunun belgelenmiş bir istisnasıdır, S2'de göreceğiz. Üç, ağ: bölge, CIDR, hangi portlar açık. Dört, kota: seçilen bölgede kurulumun istediği kaynaklar sığıyor mu. Beş, bütçe uyarısı: harcama beklenenden yüksekse kim haberdar olur. Altı, etiket: her kaynağın sahibi ve silinme tarihi üzerinde yazıyor mu.
Gün sonunda bu altı soruyu, açılışta tahtaya yazdığınız listeyle karşılaştıracağız.
Soru: Sizin kurumunuzda bir bulut kaynağının üzerinde sahibi ve silinme tarihi yazıyor mu?
:::

## 8. Kursun Google Cloud düzeni bir vakadır
<!-- type: table -->

- Soru
- Kursun GCP düzeni (crc-host)
- AWS karşılığı
- Kimlik
- VM'e hizmet hesabı verilmez (--no-service-account)
- Kök kullanıcı kilitli; IAM kullanıcısı veya rol
- En az yetki
- Öğrenci projede yalnızca viewer
- ocp-installer: AdministratorAccess (istisna)
- Ağ
- SSH yalnızca IAP aralığına açık; 80/443/6443 kapalı
- VPC bölgesel; security group, NAT gateway
- Kota
- Bölge kotası gcloud ile okunur
- Service Quotas; aws service-quotas
- Bütçe uyarısı
- Kredileri hariç tutan bütçe uyarısı
- AWS Budgets (uyarır, durdurmaz)
- Etiket
- Yok: VM'de label eksik (LAB-17-01 bulgusu)
- userTags: course, owner, expires

**Ana mesaj:** Vakanın öğrettiği bir şey de eksik olandır: GCP VM'inde etiket yok, AWS dosyalarında zorunlu.

::: notes
Süre: 6 dk.
Kursun prova ortamı crc-host, Google Cloud'da bu altı soruya verilmiş somut yanıtlardır. LAB-17-01'de bunları yalnızca okuyan komutlarla inceleyeceksiniz.
Satır satır: VM'e hiçbir hizmet hesabı verilmemiş. Öğrenci projede yalnızca viewer. SSH yalnızca IAP adres aralığına açık, 80, 443 ve 6443 internete kapalı. Kota gcloud ile okunur. Kredileri hariç tutan bir bütçe uyarısı var. Son satır önemli: VM'in üzerinde etiket yok. Yani 'bu kaynak kimin, ne zaman silinecek' sorusu GCP tarafında yanıtsız. AWS dosyalarında userTags ile course, owner ve expires etiketleri zorunlu.
Sağ sütun AWS karşılığı; tamamı architecture.md T8'de.
LAB-17-01 Adım 4'ü yansıtarak birlikte yapın: 'Bu VM'de eksik olan ne?' sorusunun yanıtı label.
Soru: Etiketsiz bir kaynağı üç ay sonra kim silecek?
:::

## 9. İki bulutta ağ modeli farklıdır
<!-- type: compare -->

- Google Cloud (kursun düzeni)
- VPC küreseldir
- Subnet'ler bölgeseldir
- Güvenlik duvarı VPC düzeyinde
- Ağ etiketiyle hedeflenir
- Çıkış: Cloud NAT
- Kursta kullanılmaz
- Label ve ağ etiketi
- Kursun VM'inde label yok
- AWS
- VPC bölgeseldir
- Subnet tek bir AZ'ye bağlıdır
- Security group arabirime bağlı
- Durumlu; ağ ACL'si ayrıca
- Çıkış: NAT gateway
- AZ başına bir; ücretli
- Tag zorunlu
- userTags: course, owner, expires
- ≠

**Ana mesaj:** Bu yüzden AWS IPI her AZ için ayrı public ve private subnet açar.

::: notes
Süre: 6 dk.
En önemli iki fark. Birincisi: Google Cloud'da VPC küreseldir, subnet'ler bölgeseldir. AWS'de VPC bölgeseldir ve her subnet tek bir erişilebilirlik bölgesinin, AZ'nin içindedir. Bu yüzden AWS IPI her AZ için ayrı bir public ve bir private subnet açar. İkincisi: Google Cloud güvenlik duvarı kuralları VPC düzeyindedir ve ağ etiketiyle hedeflenir; AWS'de security group makinenin ağ arabirimine bağlanır ve durumludur.
Alt satırlar: çıkış için GCP'de Cloud NAT, AWS'de AZ başına bir NAT gateway ve ücretlidir; etiket konusunda kursun GCP VM'inde label yok, AWS dosyalarında tag zorunlu.
Soru: IPI neden üç control plane makinesini üç AZ'ye dağıtır? (M16'daki etcd çoğunluğu kuralının bulut karşılığı.)
:::

## 10. Bölge, AZ, VPC, subnet ve NAT: tek şemada
<!-- type: diagram -->

- Bölge · eu-central-1 gibi
- VPC · yalnızca size ait IP ağı (10.0.0.0/16)
- AZ a
- public subnet
internet gateway yolu · NAT gateway + Elastic IP
- private subnet
makineler: public IP yok
- AZ b
- internet gateway
- Her NAT bir Elastic IP kullanır; saatlik ücretli

**Ana mesaj:** Subnet tek AZ'dedir; control plane'in üç makinesi üç AZ'ye dağılır.

::: notes
Süre: 3 dk.
Bu slayt bu modülün ihtiyaç duyduğu bulut ağ bilgisinin tamamı. Bölge, AWS'nin coğrafi bölgesi, örneğin Frankfurt. İçinde birbirinden elektrik ve ağ bakımından yalıtılmış AZ'ler var; bir AZ çökerse diğerleri çalışır. VPC, hesabınızın içinde yalnızca size ait IP ağı; kursun dosyalarında 10.0.0.0/16.
VPC subnet'lere bölünür ve her subnet tek bir AZ'nin içindedir. Public subnet internet gateway'e çıkar. Private subnet'teki makinelerin public IP'si yoktur; internete NAT gateway üzerinden çıkarlar, yani image çekebilirler ama dışarıdan doğrudan erişilemezler. Her NAT gateway bir sabit public IPv4, yani Elastic IP kullanır ve saat başına ücretlenir.
Kontrol: control plane'in üç makinesini üç AZ'ye koymak M16'daki etcd çoğunluğu kuralının bulut karşılığıdır.
Soru: Private subnet'teki bir makine neden hâlâ internetten image çekebilir?
:::

## 11. LAB-17-01 — Bulut Hesabı Düzeni: GCP Yapısı ve AWS Karşılık Tablosu
<!-- type: lab -->

- LAB-17-01
- Bulut Hesabı Düzeni: GCP Yapısı ve AWS Karşılık Tablosu
- Süre
- 45 dk
- Ortam
- ENV-06 · salt okunur crc-host projesi
- Yetki
- GCP viewer
- Tür
- Rehberli, ücretsiz
- Bu labda
- Oturum değişkenleri ve proje kimliği
- Kimlik ve yetki: kim neyi yapabilir?
- Ağ ve güvenlik duvarı: dışarıya ne açık?
- Makine kararları, zamanlama, kota, bütçe
- AWS karşılık tablosunu doldurun
- Başarı ölçütü: Altı soruya kanıtlı yanıt toplandı ve her yanıtın AWS karşılığı yazıldı; hiçbir şey değiştirilmedi.

**Ana mesaj:** Altı soruya kanıtlı yanıt toplandı ve her yanıtın AWS karşılığı yazıldı; hiçbir şey değiştirilmedi.

::: notes
Süre: 45 dk lab.
Lab dosyası: labs/LAB-17-01-cloud-account-layout-gcp-aws-mapping.md. Yalnızca okuyan komutlar; ücretsiz ve paylaşılabilir. Adım 4'ü yansıtarak birlikte yapın. Öğrencinin projesi yoksa eğitmen yalnızca roles/viewer verir. gcloud Python hatası verirse CLOUDSDK_PYTHON ayarlanır.
Zaman daralırsa Adım 6 ve 7'yi (kota ve bütçe) ders notuna bırakın.
Soru: Hangi kararın AWS karşılığını bulmak en zor oldu?
:::

## 12. IPI hangi AWS hizmetlerini kullanır?
<!-- type: cards -->

- IAM
- Kurulum kimliği, makine rolleri, bileşen kimlikleri.
- VPC · NAT · EIP
- Makine ağı ve internete çıkış. M16: fiziksel ağ.
- EC2 · EBS
- Bootstrap, control plane, worker; kök diskler.
- Elastic Load Balancing
- API için iki NLB; Ingress için CLB.
- Route 53
- api, api-int, *.apps kayıtları.
- S3
- Geçici bootstrap Ignition; registry.
- Service Quotas
- Kurulum sığıyor mu? Kontrol önce.
- Budgets
- Harcama uyarısı; fren değil.

**Ana mesaj:** Tablonun M16 karşılıkları, M18'de elle kuracağınız her şeydir.

::: notes
Süre: 5 dk.
Bir IPI kurulumunun kullandığı sekiz hizmet. IAM: kurulum kimliği, bootstrap, control plane ve worker makinelerinin rolleri, bileşen kimlikleri. VPC, NAT gateway ve Elastic IP: makine ağı ve internete çıkış. EC2 ve EBS: makineler ve kök diskleri. Elastic Load Balancing: API için iki Network Load Balancer, Ingress için bir Classic Load Balancer. Route 53: api, api-int ve joker apps kayıtları. S3: geçici bootstrap Ignition'ı ve image registry. Service Quotas ve Budgets: kurulumun sığıp sığmadığı ve harcama uyarısı.
Asıl mesaj: bu listeyi M16'ya çevirin. DNS, yük dengeleyici, ağ, sunucu, Ignition sunucusu: M16'da bare metal'de sizin kuracağınız her şey. IPI bunları bulut API'leriyle sizin yerinize oluşturur. M18'de aynı listeyi elle kuracaksınız.
Soru: Bu sekiz hizmetten hangisi için en az bilginiz var?
:::

## 13. AWS hesabı: kimlik ve Route 53 delegasyonu
<!-- type: diagram -->

- AWS hesabı
- Kök kullanıcı
MFA açık · erişim anahtarı yok
Günlük işte kullanılmaz
- IAM kullanıcısı ocp-installer
AdministratorAccess · konsol yok
Uzun ömürlü anahtar
- Route 53 public hosted zone · aws.example.com
- NS: dört ad sunucusu
- api → dış NLB
- *.apps → router CLB
- Service Quotas
bölge başına kaynak sınırları
- AWS Budgets
yalnızca uyarır
- Mevcut DNS sağlayıcınız
- example.com. · web, e-posta
- aws  NS  ns-…awsdns-…
(4 kayıt)
- NS delegasyonu: yetki Route 53'e geçer
- İş istasyonu
openshift-install + aws CLI
- anahtarla AWS API'si; zone'a api ve *.apps yazılır

**Ana mesaj:** Kök kilitli; kurulum IAM kullanıcısında; DNS yetkisi NS ile Route 53'e geçer.

::: notes
Süre: 6 dk.
Soldaki turuncu çerçeve AWS hesabınız. İçinde dört şey var. Kök kullanıcı: hesabı açan e-posta; her şeye yetkili; MFA açık, erişim anahtarı yok, günlük işte kullanılmaz. Onun yanında ocp-installer adlı ayrı IAM kullanıcısı: AdministratorAccess ilkesi, konsol erişimi yok, kurulum için uzun ömürlü anahtar. Ortada Route 53 public hosted zone: cluster'ın api ve apps kayıtları buraya yazılır. Altta Service Quotas ve Budgets.
Sağdaki gri kutu mevcut DNS sağlayıcınız. Üst alan adı orada yaşar; web ve e-posta kayıtlarına dokunmayız. Orada tek bir NS kaydı açarsınız: aws alt alan adı Route 53'ün dört ad sunucusunu göstersin. İşte bu NS delegasyonudur; yetkiyi Route 53'e geçirir.
İş istasyonundan anahtarla AWS API'sine konuşulur. Installer zone'a api ve joker apps kayıtlarını yazar.
Vurgu: AWS hesap kimliğini ekranda maskeleyin; gerçek alan adınızı da.
Soru: Neden ana alan adının tamamını Route 53'e taşımak yerine yalnızca bir alt alan adı devrediyoruz?
:::

## 14. AWS geçici kimlik der, OpenShift uzun ömürlü anahtar ister
<!-- type: compare -->

- AWS'nin genel önerisi
- Kök kullanıcı
- Yalnızca ilk kurulum; MFA, anahtar yok
- Geçici kimlik
- Mümkünse kısa ömürlü oturum
- En az yetki
- Yalnızca işin gerektirdiği izinler
- OpenShift IPI'nın gereksinimi
- Ayrı IAM kullanıcısı
- AdministratorAccess; mint kipi bunu ister
- MFA'lı geçici token olmaz
- Cluster kimliği yaşam boyu kullanır
- Kurs önlemi
- Konsolsuz kullanıcı; imhadan sonra anahtar Inactive
- ≠

**Ana mesaj:** Kimlik politikası yöntemi belirler; Manual + STS'te anahtar cluster'a girmez.

::: notes
Süre: 5 dk.
Belgelenmiş bir çelişki; mülakat sorusudur. AWS mümkün olduğunda uzun ömürlü anahtar yerine geçici kimlik önerir. OpenShift'in varsayılan kipi ise ikincil, AdministratorAccess ilkeli bir IAM yönetici kullanıcısı ister ve bunun uzun ömürlü anahtarını cluster içinde kube-system aws-creds secret'ında tutar. Gerekçe: cluster'ın her bileşene yalnızca ihtiyaç duyduğu kimliği üretebilmesi, yani mint kipi.
MFA cihazıyla üretilmiş geçici oturum token'ı kullanılamaz: cluster, verdiğiniz kimliği yaşamı boyunca AWS kaynağı oluşturmak için kullanmaya devam eder.
Kursun riski azaltması: anahtar yalnızca konsol erişimi olmayan ocp-installer kullanıcısında; her imhadan sonra anahtar Inactive yapılır; uzun ömürlü anahtarın cluster'a hiç girmediği yol credentialsMode Manual artı STS olarak S6'da gösterilir. Kök kullanıcıya hiçbir zaman erişim anahtarı üretilmez.
Soru: Güvenlik ekibiniz 'uzun ömürlü anahtar yasak' dese hangi seçeneğe yönlendirirsiniz?
:::

## 15. DNS ağacı: yetki aşağı doğru devredilir
<!-- type: diagram -->

- . (kök)   TLD ad sunucuları
- com.   TLD ad sunucuları
- example.com.   mevcut DNS sağlayıcınız
- aws.example.com.   NS → Route 53 (ns-…awsdns-…)
- api.ocp.aws.example.com.   dış NLB (installer yazar)
- *.apps.ocp.aws.example.com.   router CLB (Ingress Operator yazar)
- Doğrulama (LAB-17-03)
- dig +short NS aws.example.com
- Route 53'ün dört ad sunucusu
- dig +trace NS aws.example.com
- Kökten başlayan delegasyon zinciri
- aws route53 list-hosted-zones
- PrivateZone alanı false olmalı

**Ana mesaj:** dig +short NS dört ad sunucusu, dig +trace kökten başlayan zinciri gösterir.

::: notes
Süre: 5 dk.
Ağacı yukarıdan aşağı okuyun. Kök ve com. ad sunucuları internetin ortak parçası. example.com. sizin mevcut DNS sağlayıcınızda. Orada aws alt alan adı için bir NS kaydı var; bu kayıt dört ad sunucusunu, yani Route 53'ü gösteriyor. Bundan sonra aws.example.com altındaki her şeyin yetkilisi Route 53'tür.
Installer ve cluster o zone'a iki kayıt yazar: api için dış NLB'yi gösteren kayıt, joker apps için router'ın Classic LB'sini gösteren kayıt. Birini installer yazar, ötekini Ingress Operator yazar; S7'de bunu 'kim oluşturdu' tablosunda göreceğiz.
Sağ panel doğrulama: dig +short NS dört ad sunucusunu, dig +trace zincirin nerede koptuğunu gösterir. 'DNS yayılmadı' ile 'zone yanlış' ayrımını bu iki komut yaptırır; LAB-17-09'da kart olarak karşınıza çıkacak.
Tahtaya NS ağacını elle çizin; öğrenciler ezberlemez, çizerek anlar.
Soru: dig +trace aws.example.com alt alan adında koparsa sorun hangi tarafta?
:::

## 16. Alan adını Route 53'e devretmenin üç yolu
<!-- type: board -->

*Hosted zone oluştuğu anda aylık zone ücreti başlar; cluster olmasa da silene kadar sürer.*

- Alt alan adı devri
- önerilen
- Yalnızca aws.example.com devredilir
- Web ve e-posta kayıtlarına dokunulmaz
- Üst DNS'te tek NS kaydı
- Yayılma TTL'ye bağlıdır
- Alan adının tamamını taşımak
- daha kapsamlı
- Tüm kayıtlar Route 53'e taşınır
- E-posta ve web riski
- Kayıtlar önce kopyalanmalı
- Geri dönüş zahmetli
- Route 53'ten yeni alan adı
- ayrı ücret
- Satın alma ücretlidir
- Zone otomatik oluşur
- Kursun yolu değil
- Önce açık onay

**Ana mesaj:** Oluşturulduktan sonra 12 saat içinde silinen zone ücretlendirilmez; ücret bölünmez.

::: notes
Süre: 4 dk.
Alan adını Route 53'e devretmenin üç yolu var. Önerilen: alt alan adı devri. Yalnızca aws.example.com devredilir, üst alan adının e-posta ve web kayıtlarına dokunulmaz, üst DNS'te tek bir NS kaydı yeter. Alan adının tamamını taşımak daha kapsamlı ve e-posta riski taşır. Route 53'ten yeni alan adı almak ayrı ücrettir ve kursun yolu değildir.
Önemli uyarı: ilk ücretli adım hosted zone oluşturmaktır. Zone oluştuğu anda aylık ücret başlar ve siz silene kadar sürer. AWS fiyat sayfasına göre, oluşturulduktan sonraki 12 saat içinde silinen zone ücretlendirilmez; aylık ücret kısmi ay için bölünmez. Yani 'bir deneyip sileyim' ile 'bir ay tutayım' aynı faturayı doğurmaz; kararı bilerek verin. Tutar söylemiyoruz.
Zone önceden oluşturulmuşsa LAB-17-03 yalnızca okuma yapar.
Soru: Zone'u cluster imhasından sonra tutar mısınız, silerseniz mi? Neye göre?
:::

## 17. Demo A: hesap kimliği ve DNS (salt okunur)
<!-- type: diagram -->

- eğitmen terminali · maskeli · örnek çıktı
- aws sts get-caller-identity --query Arn
- arn:aws:iam:::user/ocp-installer
- aws configure list
-   profile   ocp-installer   (env)
- dig +short NS aws.example.com
-   ns-…awsdns-….com.  (dört satır)
- dig +trace NS aws.example.com
-   . → com. → example.com. → aws.…
- Hesap kimliği maskeli
- Ekranda on iki hane görünmez.
- Arn :root değil
- :root görürseniz durun; kök anahtarını silin.
- Dört ad sunucusu
- Zincir kökten Route 53'e iner.

**Ana mesaj:** Ücretsiz: yalnızca okuma; hesap kimliği ekranda maskelenir.

::: notes
Süre: 10 dk.
Demo A, yaklaşık 10 dakika, ücretsiz, salt okunur. Ayrıntılı adımlar demo-script.md'de. Eğitmen ekranında ocp-installer profiliyle dört komut: aws sts get-caller-identity yalnızca Arn alanıyla; aws configure list; zone için dig +short NS ve dig +trace.
Gösterirken söyleyin: hesap kimliğini maskeliyoruz, çünkü gerçek hesap numarası paylaşılmaz. Arn'in sonu user/ocp-installer olmalı; :root görürsek hemen durur ve kök kullanıcı anahtarını sileriz. Yanlış profille çalışmak bu kursun en sık hatasıdır; her terminalde oturum dosyası source edilir ve kimlik doğrulanır.
Sağdaki üç kart öğrenmesi gereken üç şey. Çıktı örnektir, gerçek çalıştırma kanıtı değildir.
Soru: Bir terminalde yanlış profille çalıştığınızı hangi tek komutla anlarsınız?
:::

## 18. LAB-17-02 — AWS Hesabını Hazırlama: IAM, MFA, Bütçe Uyarısı, AWS CLI
<!-- type: lab -->

- LAB-17-02
- AWS Hesabını Hazırlama: IAM, MFA, Bütçe Uyarısı, AWS CLI
- Süre
- 45 dk
- Ortam
- ENV-10 (AWS IPI) · Faz 0, A
- Yetki
- AWS yönetici
- Tür
- Rehberli, A ücretsiz · B eğitmende
- Bu labda
- Onay kaydını doldurun
- AWS CLI v2'yi kullanıcı dizinine kurun
- Kök kullanıcıyı kilitleyin; bütçe uyarısını kurun
- ocp-installer kullanıcısı ve profil (eğitmen)
- Kimliği doğrulayın; ön kontrol betiğini çalıştırın
- Başarı ölçütü: aws sts get-caller-identity user/ocp-installer gösteriyor; hesap kimliği maskeli.

**Ana mesaj:** aws sts get-caller-identity user/ocp-installer gösteriyor; hesap kimliği maskeli.

::: notes
Süre: 45 dk lab.
Lab dosyası: labs/LAB-17-02-aws-account-preparation-iam-cli.md. A bölümü öğrencide: AWS CLI kurulumu ve çevrimdışı adımlar. B bölümü eğitmen ekranında: IAM ve anahtar adımları. Gizli anahtar ekrana gelmeden önce paylaşımı durdurun (Adım 6.5 ve 7). Öğrencilere eğitmen hesabında kullanıcı veya anahtar verilmez.
Yaygın hata: yanlış profil veya :root görmek. Her terminalde source ~/ocp-install/aws-session.env ve aws sts get-caller-identity --query Arn.
Soru: Anahtarı terminale yapıştırmak yerine hangi yolu kullandınız?
:::

## 19. LAB-17-03 — Route 53 Public Hosted Zone ve NS Delegasyonu
<!-- type: lab -->

- LAB-17-03
- Route 53 Public Hosted Zone ve NS Delegasyonu
- Süre
- 30 dk + yayılma
- Ortam
- ENV-10 (AWS IPI) · Faz B
- Yetki
- Route 53 yönetimi
- Tür
- Rehberli · ilk ücretli adım
- Bu labda
- Delegasyon zincirini dig ile izleyin (ücretsiz)
- Public hosted zone oluşturun (ücretli)
- Zone kimliğini ve ad sunucularını okuyun
- Üst alan adında NS delegasyonunu yapın
- Doğrulayın; tut ya da sil kararını verin
- Başarı ölçütü: dig +short NS dört ad sunucusunu veriyor; zone PrivateZone: false.

**Ana mesaj:** dig +short NS dört ad sunucusunu veriyor; zone PrivateZone: false.

::: notes
Süre: 30 dk lab.
Lab dosyası: labs/LAB-17-03-route53-hosted-zone-delegation.md. Bölüm A ücretsiz: delegasyonun nasıl göründüğünü herkese açık bir alan adında dig ile izlersiniz. Bölüm B zone oluşturur ve ücretlidir; eğitmen ekranında yapılır. Zone önceden oluşturulmuşsa dig +short NS ve dig +trace ile okuma yapılır. Canlı oluşturulacaksa yayılmayı S3 sırasında bekleyin.
12 saat kuralını ve aylık zone ücretinin bölünmediğini hatırlatın; tutar söylemeyin. Tut ya da sil kararı Adım 9'da.
Soru: DNS yayılmadı mı, zone mu yanlış? Hangi iki komut ayırır?
:::

## 20. Makineleri durdurunca ne durur?
<!-- type: diagram -->

- Ücret sürücüsü
- Ne zaman ücretlenir
- Durdurunca?
- EC2 instance'ları
- Çalıştıkları sürece, tipe göre
- Evet, durur
- EBS birimleri
- Var oldukları sürece (PVC dahil)
- Hayır, sürer
- NAT gateway (AZ başına)
- Var olduğu her saat + işlenen veri
- Public IPv4 / Elastic IP
- Boşta duran EIP dahil
- Yük dengeleyiciler
- 2 NLB + 1 CLB + her LoadBalancer Service
- Route 53 zone'ları
- Aylık + sorgu (public ve private)
- S3 bucket'ları
- Depolanan veri + istekler
- Veri aktarımı
- İnternete çıkış, AZ'ler arası
- Kullanıma bağlı

**Ana mesaj:** Durdurmak faturayı sıfırlamaz: NAT, EIP, yük dengeleyici, EBS ve zone akmaya devam eder.

::: notes
Süre: 6 dk.
Bu tablo fiyatsız bir haritadır; tutarı bu modül yazmaz. Önemli olan hangi kaynağın ne zaman ücret doğurduğunu bilmektir ve makineleri durdurunca hangilerinin durduğunu.
Yalnızca EC2 instance'ları durunca ücret durur. EBS birimleri var oldukları sürece ücretlenir, instance dursa bile. NAT gateway var olduğu her saat artı işlediği veri kadar. Public IPv4 adresleri, boşta duran Elastic IP dahil, ücretlenir. İki NLB, bir Classic LB ve cluster'da açtığınız her LoadBalancer Service yük dengeleyici ücreti doğurur. Route 53 zone'ları ve S3 bucket'ları da makineler dursa sürer.
Bu tablodaki 'durdurunca durur mu' sütunu atlanamaz. Cluster bir VM değildir; crc stop gibi bir kolaylık yok. Aynı gün kur, aynı gün imha et. Hazırda bekletme belgelenmiş bir prosedürdür ama kurulumdan en az 24 saat sonra yapılabilir, etcd yedeği ister ve EC2 dışındaki ücretleri durdurmaz; kursta kullanılmaz.
Soru: Cumartesi kurdunuz, makineleri durdurup pazartesiyi beklediniz. Faturada hangi kalemler artmaya devam eder?
:::

## 21. vCPU kotası: neden 28, neden 24?
<!-- type: diagram -->

*Aynı kurulum için iki farklı sayı var; hangisini baz almak gerekir?*

- Gerçek tepe
(kurulum anı)
- bootstrap
4
- control plane 3 × 4 = 12
- worker 3 × 4 = 12
- = 28
- Installer'ın kota kontrolü
- sayılmaz
- control plane 12
- worker 12
- = 24
- Küçük dosya
(gerçek tepe)
- bootstrap 4
- worker 2 × 2
- = 20
- Boş kota 24 ile 27 vCPU arasındaysa kontrol GEÇER; ama bootstrap açılırken kurulum takılabilir. Kontrol geçse bile 28'e yetecek boş kota bırakın.

**Ana mesaj:** Planlamada gerçek tepe değeri kullanılır: 28 (varsayılan) ve 20 (küçük dosya).

::: notes
Süre: 6 dk.
Aynı kurulum için iki sayı duyacaksınız; ikisi de doğru, ama farklı şeyi sayıyor. Birinci çubuk kurulum anındaki gerçek tepe: bootstrap 4 vCPU, üç control plane 3 çarpı 4, üç worker 3 çarpı 4; toplam 28. Bootstrap geçici ama control plane tipinde ve kurulum sırasında hepsi aynı anda açık.
İkinci çubuk installer'ın kendi kota kontrolü: yalnızca control plane ve compute havuzlarını sayar, bootstrap'ı saymaz; toplam 24. Sonuç tehlikeli: boş kotanız 24 ile 27 arasındaysa kontrol geçer ama bootstrap açılırken kurulum yine takılabilir.
Üçüncü çubuk kursun küçük dosyası: üç control plane artı iki küçük worker; gerçek tepe 20, installer'ın sayısı 16. Kurs planlamada her zaman gerçek tepeyi kullanır: 28 ve 20. Bu sayılar x86 standart vCPU içindir; kendi hesabınızın kotasını kendiniz kontrol edin, yeni hesap sınırı değişir.
Tahtada 28 ve 20 hesabını birlikte yapın.
Soru: Hesabınızda 26 vCPU boş. Installer kontrolü geçti. Kurulum başlatır mısınız?
:::

## 22. Kursu en çok etkileyen üç sınır
<!-- type: table -->

*Kontrol aws service-quotas ve aws-preflight.sh ile, salt okunur yapılır.*

- Kaynak
- Kurulumun istediği
- Varsayılan sınır
- Dikkat
- Elastic IP
- AZ başına 1 (NAT için)
- Bölge başına 5
- Altı AZ'li bölge ve us-east-1'de artış zorunlu
- vCPU (standart)
- 28 (varsayılan) · 20 (küçük)
- Hesaba göre değişir
- Kendi hesabınızda kontrol edin
- VPC
- Her cluster kendi VPC'sini açar
- NAT gateway
- AZ başına 1
- Hesaba göre
- Küçük dosya: tek AZ, tek NAT
- Yük dengeleyici
- Bölge başına 20
- + her LoadBalancer Service

**Ana mesaj:** EIP kaynağı AWS'nin kendi sayfasıdır: OpenShift tablosundaki "hesap başına" ifadesi ile çelişir.

::: notes
Süre: 4 dk.
Kursu en çok etkileyen üç sınır. Elastic IP: installer her AZ için bir NAT gateway ve her NAT için bir Elastic IP ister; varsayılan sınır bölge başına beş. OpenShift belgesinin kota tablosu 'hesap başına' yazıyor, AWS'nin kendi sayfası bölge başına diyor; birincil kaynak AWS'dir. Beşten fazla AZ'li bölgede ve us-east-1'de kota artışı zorunludur. vCPU: bir önceki slayttaki 28 ve 20. VPC: her cluster kendi VPC'sini açar, bölge başına beş.
Diğer sınırlar: NAT gateway, yük dengeleyici, ENI, güvenlik grubu, S3; tam hesap architecture.md T4'te.
Kontrol salt okunurdur: aws service-quotas ve scripts/m17/aws-preflight.sh. Kota artışı onay süresi AWS'ye bağlı; ders haftasından birkaç gün önce isteyin.
Soru: Altı AZ'li bir bölgede varsayılan dosya kaç NAT gateway ve kaç Elastic IP ister? Varsayılan kota yeter mi?
:::

## 23. Maliyet tahmini: resmî hesaplayıcı, iki sayı
<!-- type: flow -->

*Bu modül tutar vermez; tahmin tarihli ve bölgelidir.*

- 1 · Hesaplayıcı
- AWS Pricing Calculator; bölge ve planlanan saat sayısı.
- 2 · Kalemler
- EC2 (CP, worker), EBS, VPC (NAT, IPv4), ELB, Route 53, S3.
- 3 · İki sayı
- "Oturum başına" ve "unutulursa günlük".
- 4 · Onay kaydı
- Tarih, bölge, süre, onaylayan; tutar repoya yazılmaz.

**Ana mesaj:** AWS Budgets yalnızca uyarır ve gecikmeli güncellenir; frenin adı aynı gün imhadır.

::: notes
Süre: 4 dk.
Maliyet tahmini dört adım. Bir: resmî AWS Pricing Calculator'ı açın; bölgeyi ve planladığınız saat sayısını seçin. İki: kalemleri girin: EC2 control plane ve worker ayrı satırlar, bootstrap kısa süre; EBS makine sayısı çarpı kök disk boyutu; VPC için NAT gateway sayısı ve public IPv4 adresleri; Elastic Load Balancing iki NLB ve bir CLB; Route 53 iki zone; S3 küçük. Üç: sonucu iki sayı olarak yazın: oturum başına ve unutulursa günlük. İkinci sayı imha disiplininin gerekçesidir. Dört: onay kaydına yazın.
Kural: bütçe uyarısı fren değildir. AWS'de harcamayı kendiliğinden durduran bir tavan yoktur; Budgets yalnızca uyarır ve verisi günde birkaç kez güncellenir. Bugünkü maliyet yarın görünebilir. Sizi koruyan şey aynı gün imha ve yetim taramasıdır.
Birim fiyat sayfaları ders notunda listeli; slaytlarda tutar yoktur.
Soru: 'Unutulursa günlük' sayısını finans ekibine nasıl anlatırsınız?
:::

## 24. LAB-17-04 — Kota ve Maliyet Ön Kontrolü
<!-- type: lab -->

- LAB-17-04
- Kota ve Maliyet Ön Kontrolü
- Süre
- 45 dk
- Ortam
- ENV-10 (AWS IPI) · Faz C
- Yetki
- Salt okunur
- Tür
- Rehberli, çalışma sayfası ücretsiz
- Bu labda
- Çalışma sayfalarını repo dışına kopyalayın
- İhtiyacı elle hesaplayın (28 ve 20 vCPU)
- Maliyet çalışma sayfası; Pricing Calculator
- Bölge, AZ, instance tipi, Service Quotas
- aws-preflight.sh ve onaya sunma
- Başarı ölçütü: Kota raporu boş / gerekli / yeterli sütunlarıyla dolu; iki maliyet sayısı onay kaydında.

**Ana mesaj:** Kota raporu boş / gerekli / yeterli sütunlarıyla dolu; iki maliyet sayısı onay kaydında.

::: notes
Süre: 45 dk lab.
Lab dosyası: labs/LAB-17-04-quota-cost-precheck.md. Çalışma sayfası öğrencide; aws-preflight.sh eğitmen ekranında, salt okunur. Öğrenciler kendi hesap kimliklerini değil, Pricing Calculator ekranını paylaşsın. 28 ve 20 vCPU hesabını tahtada yapın.
Mini projenin kota raporu bu labdan çıkar.
Soru: Hangi kota artışını en erken istemeniz gerekir ve neden?
:::

## 25. Varsayılan IPI cluster'ı: AWS'deki görünümü
<!-- type: diagram -->

- İş istasyonu · openshift-install
- Route 53 public zone · api, *.apps
- AWS API'si
- VPC 10.0.0.0/16 · installer açar
- ücretli, durdurunca sürer
- EC2
- Dış NLB
api :6443
- İç NLB
api-int :6443 :22623
- Classic LB
*.apps :80 :443
- AZ a
- public subnet
NAT gateway + EIP
- private subnet
control plane 0
worker
- AZ b
- private subnet
control plane 1
worker
- AZ c
- private subnet
control plane 2
worker
- Private zone
- api, api-int, *.apps
- S3
- bootstrap Ignition (geçici) · registry
- EBS
- kök diskler + PVC'ler
- IAM
- roller ve instance profilleri

**Ana mesaj:** Altı AZ'li bölgede altı NAT gateway ve altı Elastic IP: AZ sayısı kotayı ve faturayı belirler.

::: notes
Süre: 8 dk.
Bu modülün ana mimari diyagramı. Yukarıdan aşağı okuyun. Üstte iş istasyonu: openshift-install ve aws CLI, IAM anahtarıyla AWS API'sini çağırır. Yanında sizin oluşturduğunuz Route 53 public zone: api ve apps kayıtları buraya yazılır.
Ortada installer'ın açtığı VPC, 10.0.0.0/16. Bölgedeki her AZ için bir public ve bir private subnet; her public subnet'e bir NAT gateway ve onun Elastic IP'si. Makineler private subnet'lerde: üç control plane, her biri farklı AZ'de, ve üç worker. Kırmızı çerçeveliler makineler dursa da ücretlenenler: NAT gateway, üç yük dengeleyici, EBS.
Üç yük dengeleyici: dış NLB api için 6443; iç NLB api-int için 6443 ve Ignition için 22623; router için bir Classic LB, 80 ve 443. 22623'ün yalnızca iç NLB'de olması M16'daki 'machine config server dışarı açılmaz' kuralının bulut karşılığıdır.
Sağ sütun: installer'ın oluşturduğu private zone, S3 (geçici bootstrap Ignition ve registry), EBS ve IAM rolleri. Bootstrap makinesi publish External'da public IP ile public subnet'e yerleşir ve kurulumda silinir.
Soru: Altı AZ'li bir bölgede varsayılan kurulum kaç NAT gateway ister ve bu neden kota sorunudur?
:::

## 26. Topoloji seçenekleri ve instance tipi çelişkisi
<!-- type: compare -->

- Topoloji seçenekleri
- HA: 3 control plane + 3 worker
- Kursun yolu; Machine API ve AZ dağılımı
- Compact: compute.replicas 0
- Control plane iş yükü de taşır; ek abonelik
- Tek node (SNO)
- x86_64 ve AArch64 belgelenmiş
- Instance tipi: iki kaynak çelişir
- Belge (kota tablosu)
- Worker m6i.large; control plane m6i.xlarge
- Installer kaynak kodu
- HA'da hepsi m6i.xlarge (yoksa m5.xlarge)
- Kurs: type hep açık yazılır
- Asgari: CP 4 vCPU / 16 GiB; worker 2 / 8
- ≠

**Ana mesaj:** Varsayılan instance tipine güvenmeyin: type alanını her havuza açıkça yazın.

::: notes
Süre: 4 dk.
İki konu. Solda topolojiler. Varsayılan üç control plane artı üç worker: Machine API'yi ve AZ dağılımını göstermek bu modülün amacı olduğu için kurs bunu kullanır. AWS'de üç node'lu compact cluster belgelenmiş: compute.replicas sıfır; control plane iş yükü de çalıştırır ve bu yüzden ek abonelik gerektirir. Tek node'lu OpenShift de belgelenmiş, x86_64 ve AArch64.
Sağda belgelerin çelişkisi. Belgenin kota tablosu worker için m6i.large, control plane ve bootstrap için m6i.xlarge yazar. Installer kaynak kodu 4.22 ve 5.0'da HA topolojide control plane ve worker için m6i.xlarge seçer; yoksa m5.xlarge. İki resmî kaynak çelişiyor. Kurs bu yüzden bütün install-config dosyalarında type alanını açıkça yazar. Installer havuz doğrularken control plane için en az 4 vCPU ve 16 GiB, worker için en az 2 vCPU ve 8 GiB ister.
Soru: Belge ile kaynak kodu çelişiyor. Hangisine güvenirsiniz ve ne yaparsınız? (Hepsini açıkça yazar, gözlemle teyit edersiniz.)
:::

## 27. install-config.yaml: AWS'ye özgü alanlar
<!-- type: diagram -->

- install-config.aws-default.yaml (kısaltılmış)
- baseDomain: aws.example.com
- metadata: {name: ocp}
- controlPlane:
-   replicas: 3
-   platform: {aws: {type: m6i.xlarge}}
- compute:
- - name: worker
- platform:
-   aws:
-     region: eu-central-1
-     userTags: {course: openshift-m17,
-       owner: <OWNER_TAG>, expires: "<DATE>"}
-     propagateUserTags: true
- publish: External
- pullSecret: '<PULL_SECRET_JSON>'
- region
- AWS_REGION ile aynı; installer buradan okur
- type
- Her havuza açıkça yaz; asgariyi karşılamalı
- zones
- AZ listesi; küçük dosyada tek AZ
- userTags
- course, owner, expires; en çok 25 etiket
- propagateUserTags
- Operator'ların açtığı kaynaklara da
- publish
- External veya Internal (private)
- credentialsMode
- Boş: CCO belirler; Manual: STS yolu

**Ana mesaj:** Dosya M16'daki iskeletle aynıdır; fark platform.aws bloğu ve havuzların platform.aws alanıdır.

::: notes
Süre: 6 dk.
Kursun hazır dosyaları labs/files/lab-17-05 altında. Soldaki pencere varsayılan dosyanın kısaltılmış hali. M16'da platform none ile genel bir install-config görmüştünüz; AWS'de iskelet aynı, fark platform.aws bloğu.
Sağdaki yedi alan. region: AWS CLI'nin bölgesiyle aynı olmalı. type: instance tipi, kurs her zaman açıkça yazar. zones: makine havuzunun AZ listesi; küçük dosya her iki havuza tek AZ yazar, amaç tek NAT ve tek EIP; bedeli AZ yedekliliğinin kaybıdır. userTags: installer'ın oluşturduğu her kaynağa eklenir; kurs course, owner ve expires ekler; expires değeri tırnak içinde yazılır, aksi halde YAML tarih türü olarak okuyabilir. propagateUserTags: cluster içinde sonradan oluşan kaynaklara da etiket. publish: External veya Internal. credentialsMode: boşsa CCO belirler; S6'da.
Diğer alanlar: lbType Classic veya NLB; vpc.subnets ile mevcut VPC. pullSecret sır, repoya girmez; dosyada yer tutucu.
Soru: expires değerini tırnaksız yazarsak ne olabilir?
:::

## 28. install-config.yaml tüketilir: yedeği önce alın
<!-- type: diagram -->

- install-config.yaml
(pull secret içerir)
- create manifests
manifests/ · openshift/
AWS kaynağı açmaz; kimlik ister
- create cluster
AWS kaynakları + cluster
auth/ · metadata.json
- Dosya TÜKETİLİR: komuttan sonra dizinde yoktur
- openshift/99_…machines…
…control-plane-machine-set
…worker-machineset
- Önce yedek: cp install-config.yaml ~/yedek/ ve chmod 600. Manifest'leri kopya dizinde üretin; gerçek kurulum dizini bozulmasın.

**Ana mesaj:** Installer dosyayı okuduktan sonra siler; yedek repo dışında, 600 izinli: pull secret içerir.

::: notes
Süre: 4 dk.
Dosyanın yaşam döngüsü M16'dan hatırladığınız şey, ama AWS'de iki komut var. Sol: install-config.yaml. create manifests dosyayı manifest dizinlerine dönüştürür. Dikkat: bu komut AWS'de kaynak oluşturmaz, ama kimlik bilgisi ister ve salt okunur doğrulama sorguları yapar: instance tiplerinin vCPU ve bellek asgarisi, AMI, subnet'ler. Route 53 zone kontrolü ise create cluster sırasında yapılır. Bu, LAB-17-05'te kurulum yapmadan manifest'leri incelemenizi sağlar.
Sağ üst kırmızı kutu en önemli uyarı: installer dosyayı okuduktan sonra siler. Yedeği önce alın, repo dışında ve 600 izniyle; pull secret içerir. Sağ alt manifest dosyaları: master machines, control plane machine set ve worker machineset; S6'da Machine API'yi anlatırken buraya döneceğiz.
Etkileşimli create install-config hesaba bağlanmadan çalışamaz ve instance tiplerini dosyaya açıkça yazmaz; bu yüzden kurs hazır dosyaları kullanır.
Soru: Yedek almadan create manifests çalıştırdınız, dosya kayboldu. Ne yaparsınız? (Yeniden yazarsınız; bu yüzden yedek.)
:::

## 29. Kursun beş install-config dosyası
<!-- type: table -->

- Dosya
- Fark
- VPC'yi kim açar
- Kullanım
- aws-default
- 3 + 3, m6i.xlarge, tüm AZ'ler
- Installer
- LAB-17-05/06 ana yol
- aws-small
- 3 + 2, worker m6i.large, tek AZ
- Dar bütçe; AZ yedekliliği yok
- aws-sts
- credentialsMode: Manual + ccoctl
- İsteğe bağlı
- aws-existing-vpc
- platform.aws.vpc.subnets
- Siz
- LAB-17-10, yalnız okuma
- aws-private
- publish: Internal, private subnet'ler

**Ana mesaj:** Ana yol aws-default; dar bütçe aws-small; diğer üçü okuma ve karşılaştırma içindir.

::: notes
Süre: 3 dk.
Beş dosya. aws-default: üç artı üç, m6i.xlarge, bölgedeki bütün AZ'ler; LAB-17-05 ve 06'nın ana yolu. aws-small: üç artı iki, worker m6i.large, tek AZ; dar bütçe için; AZ yedekliliği yok, AZ kesintisinde cluster tamamen kapanır, yani HA değil bir maliyet tercihi. Router en az iki worker'da çalıştığı için küçük dosyanın iki worker'ı var. aws-sts: Manual kip ve ccoctl; isteğe bağlı. aws-existing-vpc ve aws-private: VPC'yi siz açarsınız; yalnızca okuma ve karşılaştırma için, LAB-17-10'da.
Tek AZ'de tek NAT ve tek EIP kaynak koddan çıkarıldı; ilk gerçek kurulumda gözlemle teyit edilecek, doğrulanmadı olarak işaretli.
Soru: Küçük dosyada hangi sorunu kabul ediyoruz ve neden?
:::

## 30. LAB-17-05 — install-config.yaml: Oluşturma, Özelleştirme, Yedek ve Manifest
<!-- type: lab -->

- LAB-17-05
- install-config.yaml: Oluşturma, Özelleştirme, Yedek ve Manifest
- Süre
- 60 dk
- Ortam
- İş istasyonu · AWS kimliği (B)
- Yetki
- Normal kullanıcı
- Tür
- Rehberli · A çevrimdışı
- Bu labda
- Alan belgesini çevrimdışı okuyun (explain)
- Sahte pull secret ile alıştırma dizini
- Varsayılan ve küçük dosyayı karşılaştırın; özelleştirin
- Yedek alın: installer dosyayı tüketir
- create manifests; makine tanımlarını bulun
- Başarı ölçütü: Dosya statik kontrolden geçti; yedek 600 izinli; makine manifestleri bulundu; hiçbir sır repoda yok.

**Ana mesaj:** Dosya statik kontrolden geçti; yedek 600 izinli; makine manifestleri bulundu; hiçbir sır repoda yok.

::: notes
Süre: 60 dk lab.
Lab dosyası: labs/LAB-17-05-install-config-create-customize.md. A bölümü çevrimdışı ve herkeste. create manifests kısmı AWS kimliği ister; eğitmen ekranında gösterin. Atlanamaz: yedeği önce almak. Pull secret ve SSH anahtarını ekrana basmadan yerleştirin.
Yaygın hata: install-config'i repo içinde bırakmak. Pull secret içerdiği için repo dışında tutulur.
Soru: Bir dosyada hangi iki alan sır içerir?
:::

## 31. F.0 kapısı: kurulumdan önce yedi soru
<!-- type: diagram -->

*Eğitmen ekranında yansıtılır; her madde yüksek sesle işaretlenir. Hiçbir madde tutar içermez.*

- 1 · Onay kaydı
- Süre ve tahmin yazılı
- 2 · Kimlik
- Arn user/ocp-installer (maskeli)
- 3 · Değişkenler
- Bölge, cluster adı, alan adı, dizin
- 4 · Ön kontrol
- aws-preflight.sh: hepsi PASS
- 5 · Kurulum dizini
- Boş; install-config yedeği 600
- 6 · tmux
- Oturum açık; kopma kurulumu bozmaz
- 7 · Aynı gün imha
- Kim, saat kaçta? Plan: 3:10
- Hayır varsa: kurulum yok, bütçe 0 günü planı

**Ana mesaj:** Bir yanıt "hayır" ise kurulum başlamaz; bütçe 0 günü planına geçilir.

::: notes
Süre: 8 dk.
İkinci günün ilk işi kapı. Bu, öğrencilere kurulum öncesi disiplini gösteren bir demodur: kapıyı yansıtarak yedi maddeyi tek tek, sesli işaretleyin. Bir: onay kaydı var mı, süre ve tahmin yazılı mı? İki: aws sts get-caller-identity çıktısı user/ocp-installer; hesap kimliği maskeli. Üç: bölge, cluster adı, alan adı ve kurulum dizini değişkenleri doğru mu? Dört: aws-preflight.sh seçilen varyant için bütün bölümleri PASS mi? Beş: kurulum dizini boş mu, install-config yedeği var mı? Altı: tmux oturumu açık mı? Yedi: bugün aynı gün imha için zaman var mı, kim, saat kaçta?
Hazırlık listesinden bu maddelerin arkasında yatanlar: Budgets uyarısı kurulu, hesapta course etiketli artık kaynak yok, kota yeterli (gerekirse günler önce istenmiş), zone en az bir gün önce oluşturulmuş ve dig +trace ile doğrulanmış, anahtar o sabah Active yapılmış, expires etiketi bugünün tarihi.
Herhangi bir yanıt hayırsa kurulum başlamaz. Bu kapı eğitmenin de kapısıdır.
Soru: Bu yedi maddeden biri hayır çıksaydı, ders günü nasıl devam ederdik?
:::

## 32. Onay yoksa gün şöyle akar: okuma ve kâğıt
<!-- type: flow -->

*Gün molalar hariç yaklaşık 5 saat 40 dakikaya iner.*

- 15 dk
- 1 · Kapıyı okuyun
- F.0 yedi madde; neden gerekli, nasıl çalışır.
- 40 dk
- 2 · S5, S6 anlatımı
- Kurulum akışı, CCO kipleri, Machine API.
- 30 + 30 + 30 dk
- 3 · Lab rehber okuması
- LAB-17-06, 07, 08: komutlar açıklanır, çalıştırılmaz.
- 45 + 45 + 30 dk
- 4 · Ücretsiz labs
- LAB-17-09, 10, 11: kartlar, karşılaştırma, plan.

**Ana mesaj:** Kayıtlı kanıt henüz yok; örnek çıktılar "örnek" diye işaretlenir.

::: notes
Süre: 4 dk.
Eğitmenin de onaylı bütçesi yoksa ikinci gün bu plana geçer. Birinci gün değişmez. İkinci gün: açılış ve kapı okuması; S5-S6 anlatımı; LAB-17-06, 07 ve 08'in rehber okuması, yani komutlar açıklanır ama çalıştırılmaz; LAB-17-08 kontrol listesi bir zaman çizelgesi alıştırmasına dönüşür. Ücretsiz labs aynen yapılır: LAB-17-09 kartları, LAB-17-10 karşılaştırma, LAB-17-11 Terraform ve Ansible planı.
Kayıtlı kanıt henüz yok; sahibin ilk onaylı provası bekleniyor. O zamana dek örnek çıktılar örnek diye gösterilir, gerçekmiş gibi sunulmaz.
Maliyet gerçeği: eğitmen cluster'ı da olsa her sınıf bir faturadır. Sınıf sayısı arttıkça kayıtlı kanıtla çalışmayı düşünün; bu karar kursun sahibine aittir.
Soru: Canlı kurulum yapamadığımız bir günde öğrencilere en çok neyi eksik veririz?
:::

## 33. Cluster yalnızca günün ilk yarısında açıktır
<!-- type: timeline -->

*Saatler eğitmen planındandır; kurulum ve imha süreleri tahmindir.*

- 0:30
- Kurulum başlar
- create cluster; tmux; başlangıç saati zaman çizelgesine yazılır.
- 1:20-1:50
- Bootstrap ve bitiş
- Bootstrap biter, ardından kurulum tamamlanır (süre ölçülmedi).
- 2:05
- Tur ve Demo C
- Machine, LB, DNS, S3; isteğe bağlı ölçekleme.
- 3:10
- destroy başlar
- Öğle arası boyunca imha sürer.
- 4:10
- Sıfır sayım
- LEFT yok, sayım sıfır, anahtar Inactive.

**Ana mesaj:** Başlangıçtan imha başlangıcına yaklaşık üç saat; imha süresi buna eklenir.

::: notes
Süre: 3 dk.
İkinci günün maliyet odaklı çizelgesi. 0:30'a kadar kurulum başlamış olmalı; başlangıç saatini zaman çizelgesi dosyasına yazarız, çünkü toplam açık kalma süresi maliyet hesabının girdisidir. 1:20 ile 1:50 arası bootstrap-complete ve Install complete; bu süre ölçülmedi, belgedeki 36 dakika 22 saniyelik örnek yalnızca bir örnektir. 2:05'te tur ve Demo C. 3:10'da destroy cluster başlar ve öğle arası boyunca sürer; böylece cluster açıkken öğle yemeğine gitmeyiz. 4:10'da son tarama, sıfır sayım ve anahtarın devre dışı bırakılması.
Kurulum 1:50'de bitmemişse sırayı bozmadan ücretsiz işlere geçin: LAB-17-09 Kart 1 ve 2, LAB-17-10 Adım 1, S9'un ilk yarısı. Kurulum başarısız olursa ders LAB-17-09'un canlı örneğine dönüşür ve aynı gün imha edilir; 'yarın yeniden deneriz' denmez.
Soru: Kurulum 1:50'de hâlâ sürüyor. Hangi ücretsiz işe geçersiniz?
:::

## 34. create cluster: beş aşamada kurulum ve bootstrap
<!-- type: timeline -->

*M16'daki on adımlık sıra aynı; değişen, kimin nerede yaptığıdır.*

- iş istasyonu
- Dönüşüm ve doğrulama
- install-config → manifest → Ignition; AWS'ye salt okunur sorgular.
- Yerel Cluster API
- .clusterapi_output/
- Geçici apiserver ve etcd; altyapıyı o kurar.
- AWS
- Altyapı
- VPC, NAT, iki NLB, IAM, S3; sonra bootstrap ve 3 control plane.
- bootstrap
- Bootstrap ve devir
- bootstrap-complete
- Geçici etcd; devir; sonra bootstrap silinir.
- cluster içi
- Worker ve Operator'lar
- Install complete!
- Worker'lar, CLB ve *.apps kaydı oluşur.

**Ana mesaj:** Belgedeki örnek 36 dk 22 sn gösterir; kursun süresi ölçülmedi.

::: notes
Süre: 5 dk.
M16'daki bootstrap sırası AWS'de değişmez; değişen bu adımların kim tarafından ve nerede yapıldığıdır. Soldan sağa beş aşama.
Bir: iş istasyonunda dosya dönüşümü; AWS'ye salt okunur doğrulama sorguları. İki: 4.22 ve 5.0 installer'ı AWS altyapısını Cluster API AWS sağlayıcısıyla oluşturur. Program iş istasyonunda geçici bir kube-apiserver ve etcd başlatır; logta 'Started local control plane with envtest' satırını görürsünüz; altyapıyı bu yerel ortamdaki denetleyicilere oluşturtur ve logları kurulum dizinindeki .clusterapi_output altına yazar. AWS için Terraform dosyaları artık yok. Üç: AWS'de VPC, subnet, NAT gateway, güvenlik grupları, iki NLB, private zone, IAM, geçici S3 nesnesi; ardından bootstrap ve üç control plane instance'ı. Dört: bootstrap geçici etcd ve control plane başlatır; control plane makineleri Ignition'ı api-int 22623 üzerinden alır; kalıcı control plane devralır; bootstrap-complete olduğunda installer bootstrap instance'ını ve S3 nesnesini siler. Beş: worker'ları installer değil, cluster içindeki Machine API açar; Ingress Operator router'ı kurar, Classic LB ve apps kaydı oluşur; registry bucket'ı oluşur; Install complete.
Bu sırada AWS Console'da VPC, NAT gateway'ler, bootstrap ve control plane instance'larının sırayla göründüğünü gösterin.
Soru: Kurulum sürerken iş istasyonunu kapatırsak ne olur? (Yerel kontrol düzlemi gider; bu yüzden tmux.)
:::

## 35. Kurulum sırasında iki yerde iş görülür
<!-- type: diagram -->

- İş istasyonu (geçici, kurulum boyunca açık)
- 1 · dosya dönüşümü
config → manifest → Ignition
- 2 · yerel control plane
kube-apiserver + etcd
- 3 · Cluster API
AWS altyapısını oluşturur
- 4 · wait-for
bootstrap-complete → install-complete
- AWS ve cluster
- Altyapı
VPC · NAT · NLB · IAM · S3
- Bootstrap + 3 CP
geçici etcd, Ignition
- Bootstrap SİLİNİR
instance + S3 nesnesi
- Machine API
worker'lar açılır
- Ingress + registry
CLB · *.apps · S3

**Ana mesaj:** İş istasyonu kurulum boyunca açık kalmalıdır: altyapıyı oluşturan yerel Cluster API orada çalışır.

::: notes
Süre: 5 dk.
Aynı akışı iki şeritle görelim. Üst şerit iş istasyonu: dosya dönüşümü, ardından installer'ın başlattığı geçici yerel control plane, yani kube-apiserver ve etcd; Cluster API denetleyicileri bu yerel ortamda çalışır ve AWS altyapısını oluşturur; installer bu sırada wait-for ile bekler. Alt şerit AWS ve cluster: altyapı, bootstrap artı üç control plane, bootstrap'ın silinmesi, Machine API'nin worker açması, Ingress ve registry kaynakları.
Oklara bakın: üst şeritteki Cluster API altyapıyı oluşturur; bootstrap-complete'ten sonra installer bootstrap'ı siler; worker'ları ise installer değil cluster içindeki Machine API açar. 'Bu kaynağı kim oluşturdu' sorusunun cevabı budur ve S7'de tabloya döneceğiz.
Dikkat: iş istasyonu kapanırsa yerel control plane de gider. Bu yüzden tmux kullanıyoruz.
Soru: Bootstrap makinesi kimin eliyle doğar, kimin eliyle silinir?
:::

## 36. create cluster'ın dört kuralı
<!-- type: cards -->

- Yalnızca bir kez
- Belge: create cluster ilk kurulumda, bir dizin için yalnızca bir kez çalışır.
- tmux içinde
- İş istasyonu kapanırsa yerel control plane kapanır; oturum kopmasın.
- Yarıda kesilirse
- Aynı dizinle wait-for bootstrap-complete, sonra wait-for install-complete.
- Dizin kutsaldır
- Aynı sürüm program ve kurulum dizini, imha bitene kadar saklanır.

**Ana mesaj:** Gerçekten başarısızsa log toplanır ve aynı gün imha edilir.

::: notes
Süre: 3 dk.
Dört kural. Bir: create cluster bir kurulum dizini için yalnızca bir kez çalıştırılır. İki: tmux içinde çalıştırın; iş istasyonu kapanırsa yerel control plane kapanır. Üç: komut yarıda kesilirse aynı dizinle wait-for bootstrap-complete ve wait-for install-complete ile beklemeye devam edilir; kurulum gerçekten başarısızsa log toplanır ve imha edilir. Dört: kurulum dizini ve aynı sürüm openshift-install programı imha bitene kadar silinmez; destroy cluster bunlara ihtiyaç duyar.
Atlanamaz bölümlerden biri LAB-17-06'da tmux ve tek create cluster kuralı. Yaygın öğrenci hatası: ikinci terminalde aynı dizinle yeniden create cluster çalıştırmak.
Soru: Oturum koptu, tmux'ta kurulum sürüyor. Terminale döndüğünüzde ilk ne yaparsınız?
:::

## 37. --skip-password-print yalnızca create cluster'da vardır
<!-- type: diagram -->

- tmux · iş istasyonu · örnek çıktı (maskeli, uyarlanmıştır)
- openshift-install create cluster --dir "$INSTALL_DIR" --log-level=info --skip-password-print
- INFO Install complete!   (parola yerine auth/kubeadmin-password dosya yolu yazılır)
- wait-for install-complete ile bitişte:  password: "••••••••••••"   ← bayrak yok
- create cluster + bayrak
- Parola terminale ve kaydırma geçmişine düşmez.
- wait-for install-complete
- Bayrak yok: parola terminale ve loga yazılır.
- Paylaşımı durdurun
- Install complete yaklaşırken; sonra tmux clear-history.
- Sır sayılanlar
- kubeconfig, kubeadmin-password, .openshift_install.log, anahtarlar.

**Ana mesaj:** Bayrak parolayı yok etmez: auth/kubeadmin-password dosyası sırdır; log her durumda sır sayılır.

::: notes
Süre: 4 dk.
Kurulum bitince installer varsayılan olarak kubeadmin parolasını terminale yazar ve aynı bilgiyi kurulum dizinindeki .openshift_install.log dosyasına kaydeder. Bu kurs create cluster'ı --skip-password-print ile çalıştırır: bitince parolayı basmaz, onun yerine parolanın bulunduğu dosyanın yolunu yazar; böylece parola tmux geçmişine ve ekran paylaşımına düşmez. Bayrak 4.22 ve 5.0'da yalnızca create cluster için vardır.
Kritik nokta: wait-for install-complete komutunda bu bayrak yoktur. Kurulumu yarıda kesilmiş diye o yoldan bitirirseniz parola hem terminale hem loga yazılır. Bu yüzden Install complete yaklaşırken ekran paylaşımını durdurun, bittikten sonra tmux clear-history çalıştırın, oc whoami ile devam edin. Kaynak koda göre bayraklı create cluster parola satırını log dosyasına da yazmaz; bu gerçek kurulumda doğrulanmadı, field-notes'ta C-13 maddesi. Pencerede gösterilen çıktı örnektir ve uyarlanmıştır.
Parola ekranda ve repoda asla görünmez; slaytlarda da maskeliyoruz. Kanıt kaydederken hesap kimliği, alan adı, IP ve anahtar kimlikleri maskelenir.
Soru: Kurulum yarıda kesildi, wait-for install-complete ile bitiriyorsunuz. Ekranda ne yapmalısınız?
:::

## 38. Demo B: kurulum sürerken log ve AWS Console birlikte izlenir
<!-- type: diagram -->

- iş istasyonu · tmux · örnek (maskeli)
- install-watch.sh --dir "$INSTALL_DIR" --phases
- … Started local control plane with envtest
- … Creating infrastructure resources
- … Waiting up to 20m0s for bootstrapping to complete
- … It is now safe to remove the bootstrap resources
- … Waiting up to 40m0s for the cluster to initialize
-   (parola ve son satırlar gösterilmez)
- AWS Console'da görünme sırası
- VPC ve subnet'ler
- NAT gateway + EIP
- Bootstrap + control plane
- Bootstrap silinir
- Worker ve Classic LB

**Ana mesaj:** Parolayı ve son satırları ekranda göstermeyin: yalnızca aşama satırlarını süzün.

::: notes
Süre: 3 dk.
Demo B kurulum boyunca aralıklarla yapılır; ayrıntılı adım demo-script.md'de. İki pencere: solda iş istasyonunda install-watch.sh, parola satırlarını gizleyerek ve hesap numaralarını maskeleyerek logu izler; --phases yalnızca aşama ve hata satırlarını gösterir. Sağda AWS Console'da kaynakların sırayla doğuşu: önce VPC ve subnet'ler, sonra NAT gateway'ler ve Elastic IP'ler, sonra bootstrap ve control plane instance'ları, bootstrap-complete'ten sonra bootstrap'ın silinmesi, en sonda worker'lar ve router'ın Classic LB'si.
Logta 'Started local control plane with envtest' satırını gösterin; Terraform'un olmadığını, yerel Cluster API'nin çalıştığını anlatın. Kurulum süresi ölçülmedi; zaman çizelgesi dosyasındaki saatleri field-notes'a yazın.
Pencerede gösterilen satırlar örnek ve kısaltılmıştır; gerçek kurulum logu değildir.
Soru: Hangi AWS kaynağı en geç görünür ve neden installer değil başka biri oluşturur?
:::

## 39. LAB-17-06 — IPI Kurulumu: create cluster, Bootstrap İzleme, Erişim
<!-- type: lab -->

- LAB-17-06
- IPI Kurulumu: create cluster, Bootstrap İzleme, Erişim
- Süre
- 90 dk (bekleme ~45)
- Ortam
- ENV-10 (AWS IPI) · Faz D-G
- Yetki
- AWS yönetici + cluster-admin
- Tür
- Rehberli · ÜCRETLİ
- Bu labda
- Son kontrol (kapı) ve tmux oturumu
- Kurulum dizinini gerçek sırlarla hazırlayın
- create cluster --skip-password-print
- Aşama mesajlarını ve AWS tarafını izleyin
- Erişim, sağlık, ücretli kaynak sayımı, maskeli kanıt
- Başarı ölçütü: oc get co hazır; ücretli kaynaklar sayıldı; kanıt maskeli. Aynı gün LAB-17-08 zorunludur.

**Ana mesaj:** oc get co hazır; ücretli kaynaklar sayıldı; kanıt maskeli. Aynı gün LAB-17-08 zorunludur.

::: notes
Süre: 90 dk lab.
Lab dosyası: labs/LAB-17-06-ipi-install-create-cluster.md. Varsayılan sınıf düzeni: eğitmen tek cluster kurar, öğrenciler izler. Kurulum en geç 0:30'da başlamış olmalı. Kurulum dizinini ve --log-level seçimini sesli söyleyin. Bekleme sırasında S5-S6 anlatımı yapılır.
kubeadmin parolasını ve kurulumun son satırlarını ekranda göstermeyin; paylaşımı durdurup bekleyin, sonra oc whoami ile devam edin. Başarılı da olsa başarısız da olsa aynı gün LAB-17-08.
Bütçe 0 günü: komutlar açıklanır, çalıştırılmaz; bu lab BLOCKED kalır ve kayıtlı kanıt bekler.
Soru: Kurulum 25. dakikada hata verdi. Kaynaklar silindi mi?
:::

## 40. Dört kimlik bilgisi kipi yan yana
<!-- type: table -->

- Mint
- Passthrough
- Manual
- Manual + STS
- Cluster'da yönetici kimliği
- Var (aws-creds)
- Var; kopyalanır
- Yok
- Bileşen kimliğini kim üretir
- CCO
- Kimse: aynı kimlik
- Siz
- ccoctl
- Bileşen başına en az yetki
- Evet
- Hayır
- Titizliğinize bağlı
- Uzun ömürlü anahtar cluster'da
- İmhada
- destroy siler
- —
- Siz silersiniz
- ccoctl aws delete
- Kursta
- Ana yol
- Kullanılmaz
- İsteğe bağlı

**Ana mesaj:** credentialsMode boşsa CCO önce mint'i, olmazsa passthrough'u dener.

::: notes
Süre: 5 dk.
Cluster kurulduktan sonra da AWS ile konuşmaya devam eder: Machine API makine açar, Ingress yük dengeleyici ister, EBS CSI sürücüsü disk oluşturur, registry S3'e yazar. Bu bileşenler hangi kimliği kullanır? Cevap Cloud Credential Operator, CCO. Her bileşen ihtiyaç duyduğu izinleri bir CredentialsRequest nesnesiyle bildirir; CCO bunları seçilen kipe göre karşılar.
Mint: CCO sizin yönetici kimliğinizle her bileşen için yalnızca gereken izinleri taşıyan yeni kimlikler üretir; yönetici kimliği kube-system aws-creds secret'ında kalır. Passthrough: yönetici kimliği bileşenlere aynen verilir. Manual: bileşen kimliklerini siz üretirsiniz. Manual artı STS: ccoctl aracı OIDC sağlayıcı, bir S3 bucket'ı ve bileşen başına IAM rolleri oluşturur; bileşenler kısa ömürlü token'larla bu rolleri üstlenir; cluster'da uzun ömürlü anahtar kalmaz.
Satırlara bakın: en dikkat edilecek iki satır uzun ömürlü anahtar ve imha: STS'de destroy cluster ccoctl'ün oluşturduklarını silmez. Hesabınızda servis kontrol ilkeleri etkinse credentialsMode'u açıkça yazmak gerekir; kursun tek hesaplı düzeninde yok.
Soru: Güvenlik politikası cluster'da uzun ömürlü anahtar olmasını yasaklıyor. Hangi kip?
:::

## 41. Kimlik bilgisi akışı: kurulum kimliği ve bileşen kimlikleri
<!-- type: diagram -->

- Siz
- IAM kullanıcısı
ocp-installer
AdministratorAccess
- ~/.aws/credentials
AWS_PROFILE
- openshift-install
- Cluster
- Secret
kube-system/aws-creds
(yönetici kimliği)
- Cloud Credential
Operator
- CredentialsRequest
her bileşenin izin listesi
- AWS'de bileşen başına
dar yetkili IAM kullanıcıları (mint)
- Bileşen Secret'ları
machine-api · ingress · registry · ebs-csi
- AWS kaynakları (altyapı)
Kurulum kimliğiyle oluşturulur
- aws-creds'i okuyan AWS hesabında yönetici olur

**Ana mesaj:** Mint: CCO bileşen başına dar yetkili kimlikler üretir; passthrough: yönetici kimliği aynen kopyalanır.

::: notes
Süre: 4 dk.
Varsayılan kipte iki ayrı kimlik var: kurulum kimliği, yani sizin IAM kullanıcınız, ve bileşen kimlikleri. Soldan başlayın: ocp-installer kullanıcısının anahtarı iş istasyonundaki credentials dosyasında; openshift-install onu okur ve AWS altyapısını o kimlikle oluşturur. Installer ayrıca yönetici kimliğini cluster'a koyar: kube-system aws-creds secret'ı.
Cluster'ın içinde CCO bu secret'ı ve her bileşenin CredentialsRequest nesnelerini alır. Mint kipinde AWS'de bileşen başına dar yetkili yeni IAM kullanıcıları üretir ve bileşenlerin secret'larına yazar: machine-api, ingress, image-registry, ebs-csi. Kesikli çizgi passthrough: yönetici kimliğini aynen kopyalar. Mint'te güncellemeyle yeni izin gerekirse CCO onu da üretir; uzlaştırma süreklidir.
Kırmızı kutu güvenlik gerçeği: aws-creds secret'ını okuyabilen herkes AWS hesabınızda yönetici olur; cluster-admin yetkisini dağıtmayın.
Manual artı STS'de bu şemanın yönetici kimliği ve aws-creds kısmı yoktur; S6'nın sonraki slaytı.
Soru: Mint ile passthrough arasındaki pratik güvenlik farkı nedir?
:::

## 42. STS ek ve kalıcı kaynak bırakır
<!-- type: cards -->

- OIDC kimlik sağlayıcısı
- Hesabınızda oluşur; bileşen rolleri token ile bunu kullanır.
- S3 bucket (+ CloudFront)
- OIDC belgeleri için; özel bucket seçilirse herkese açık dağıtım gerekir.
- Bileşen başına IAM rolü
- Kısa ömürlü token ile üstlenilir; cluster'da uzun ömürlü anahtar kalmaz.

**Ana mesaj:** destroy cluster bunları silmez: ccoctl aws delete ayrıca çalıştırılır.

::: notes
Süre: 2 dk.
Manual artı STS yolunda ccoctl aws create-all hesabınızda üç şey oluşturur: bir OIDC kimlik sağlayıcısı, OIDC belgeleri için bir S3 bucket'ı, ve bileşen başına IAM rolleri. Bucket varsayılan olarak herkese açıktır; özel bucket seçilirse bu kez herkese açık bir CloudFront dağıtımı gerekir. Bileşenler kısa ömürlü token'larla bu rolleri üstlenir; cluster'da uzun ömürlü anahtar kalmaz.
Uyarı: bunları destroy cluster silmez, çünkü installer bilmez. ccoctl aws delete ile ayrıca silersiniz; yetim taramasında IAM bölümü bunu yakalar. Kurulum anında installer yine de bir kimlik ister; STS kurulum kimliğini ortadan kaldırmaz.
STS ek bir seçenektir; kursta isteğe bağlı aws-sts dosyasıyla gösterilir.
Soru: STS ile kurulmuş cluster'ı destroy cluster ile sildik. Hesapta ne kaldı?
:::

## 43. Machine API: bulut makineleri Kubernetes nesneleri olarak
<!-- type: diagram -->

*Bir denetleyici nesneyle gerçeği eşitler: worker'ı installer değil Machine API açar.*

- Cluster nesnesi (openshift-machine-api)
- AWS'deki karşılığı
- ControlPlaneMachineSet
- Control plane makinelerinin tamamı
- Üç control plane instance'ı
- MachineSet
- Aynı tanımdan replicas kadar Machine
- Bir AZ'deki worker grubu (AZ başına bir)
- Machine
- Tek makine: tip, AZ, subnet, AMI, SG
- Bir EC2 instance'ı + kök EBS diski
- Node
- Kubernetes'in gördüğü düğüm
- Instance içindeki kubelet

**Ana mesaj:** LAB-17-05'te manifest olarak okur, LAB-17-07'de AWS ile eşlersiniz.

::: notes
Süre: 4 dk.
Bare metal'de bir sunucu rafa takılır; AWS'de bir API çağrısıyla doğar. OpenShift bu farkı Machine API ile kullanır: bulut makinelerini Kubernetes nesneleri olarak tanımlar ve bir denetleyici nesneyle gerçeği eşitler.
Dört nesne, her birinin AWS karşılığıyla. ControlPlaneMachineSet: control plane makinelerinin tamamı; AWS'de üç control plane instance'ı. MachineSet: aynı tanımdan replicas kadar Machine; AWS'de bir AZ'deki worker grubu, kursta AZ başına bir MachineSet. Machine: tek bir makine, yani instance tipi, AZ, subnet, AMI ve güvenlik grupları; AWS'de bir EC2 instance'ı ve kök EBS diski. Node: Kubernetes'in gördüğü düğüm, instance içindeki kubelet.
Kurulum manifest'lerinde master machines, control plane machine set ve worker machineset dosyaları olarak görünür. Derinlik, yani otomatik ölçekleme ve yeni MachineSet yazma, M19 ve M32'de.
Soru: Worker'ı kim oluşturdu, installer mı Machine API mi? Neden bu fark imhada önemlidir?
:::

## 44. Bir worker'ı AWS'den silerseniz ne olur?
<!-- type: diagram -->

- EC2 instance'ı konsoldan sonlandırılır
- İlgili Machine "Failed" aşamasına geçer
- MachineSet replika saymayı sürdürür ve KENDİLİĞİNDEN yeni makine açmaz
- MachineHealthCheck tanımlıysa
- Sağlıksız Machine silinir; MachineSet yenisini açar.
- Failed makineyi elle silin
- oc delete machine <ad> -n openshift-machine-api; MachineSet yenisini açar.
- Kalıcı küçültme
- MachineSet replicas değeriyle yapılır; konsolla değil.
- Kümede MHC var mı? oc get machinehealthchecks -n openshift-machine-api. Installer MHC üretmez; varsayılan kümede çalışma zamanında bir MHC bulunup bulunmadığı doğrulanmadı.

**Ana mesaj:** "Failed" makine otomatik yenilenmez: MachineHealthCheck ya da elle silme gerekir.

::: notes
Süre: 5 dk.
'Worker'ı silsem ne olur?' sorusunun yanıtı Machine API'dedir, ama sanıldığı kadar otomatik değildir. Bir worker instance'ını AWS konsolundan sonlandırırsanız ilgili Machine Failed aşamasına geçer. MachineSet bu Failed makineyi replika saymayı sürdürür ve kendiliğinden yeni makine açmaz.
Yeni makine yalnızca iki durumda açılır. Birincisi: bir MachineHealthCheck tanımlıysa; MHC sağlıksız Machine'i siler, MachineSet yenisini açar. İkincisi: Failed makineyi siz oc delete machine ile silerseniz MachineSet eksik replikayı tamamlar. Kalıcı küçültme MachineSet'in replicas değeriyle yapılır, konsolla değil.
Alttaki uyarı: installer'ın kurulum manifest'leri MHC üretmez; varsayılan kümede çalışma zamanında bir MHC bulunup bulunmadığı doğrulanmadı. Bu yüzden komutla kontrol edin; sonuç field-notes'a yazılır. LAB-17-07 Adım 8 bunu çalıştırmadan tartışır.
Soru: Bir arkadaşınız konsoldan worker'ı kapattı ve 'cluster kendini iyileştirir' dedi. Ne yanıt verirsiniz?
:::

## 45. Hesapta gördüğünüz kaynağı kim oluşturdu?
<!-- type: board -->

*Her kaynağın sahibini bilmek hem sorun gidermenin hem imhanın temelidir.*

- Installer
- yerel Cluster API
- VPC, subnet, NAT, EIP, SG
- API NLB'leri (dış, iç)
- Private zone: api, api-int
- IAM rolleri ve profilleri
- Control plane instance'ları
- Machine API
- cluster içi
- Worker instance'ları
- Kök EBS diskleri
- MachineSet başına AZ
- Ölçekleme: yeni makine
- Cluster bileşenleri
- Operator ve CSI
- Router Classic LB (cloud controller)
- *.apps kayıtları (Ingress Operator)
- Registry S3 bucket'ı
- PVC EBS birimleri
- CCO
- mint kipinde
- Bileşen IAM kullanıcıları
- CredentialsRequest işler
- Adlandırma ve imha: doğrulanmalı

**Ana mesaj:** İmha kalıntıları çoğunlukla cluster'ın kendi açtığı kaynaklardır: LoadBalancer Service, PVC.

::: notes
Süre: 6 dk.
Kurulum bittiğinde hesabınızda onlarca kaynak var. Hangisini kim oluşturdu? Dört sütun. Installer: VPC, subnet'ler, NAT, EIP, güvenlik grupları, API için iki NLB, private zone ve api ile api-int kayıtları, IAM rolleri ve control plane instance'ları. Machine API: worker instance'ları ve kök diskleri; yeni makine ölçeklemeyle. Cluster bileşenleri: router'ın Classic LB'sini cloud controller manager Ingress Operator'ın LoadBalancer Service'i için açar; apps kayıtlarını Ingress Operator yazar, DNSRecord nesneleri olarak; registry S3 bucket'ını Image Registry Operator oluşturur; PVC'lerin EBS birimlerini EBS CSI sürücüsü açar. CCO: mint kipinde bileşen IAM kullanıcıları; adlandırma ve imha davranışı doğrulanmalı olarak işaretli.
Pratik sonuç: cluster'ın kendisinin açtığı kaynaklar, örneğin sizin oluşturduğunuz bir LoadBalancer Service'in yük dengeleyicisi, etiketlerle bulunur ve silinir; etiketsiz kalanlar yetim olabilir. Bu yüzden imhadan önce LoadBalancer Service ve PVC kontrolü var.
Öğrenciler LAB-17-07'nin Ek A tablosunu boş haliyle önlerine alsın.
Soru: Registry bucket'ını installer mı oluşturdu? Kim? Neden önemli?
:::

## 46. Kurulum sonrası tur: cluster nesnesi ↔ AWS kaynağı
<!-- type: diagram -->

- Machine · providerID
- aws:///<AZ>/i-… → EC2 instance
- oc get machines -A
- Service router-default
- Classic LB (*.apps :80 :443)
- oc get svc -n openshift-ingress
- DNSRecord
- Route 53 *.apps kaydı
- oc get dnsrecords -A
- configs.imageregistry …/cluster
- S3 bucket
- oc get co image-registry
- PersistentVolume
- EBS birimi
- oc get pv

**Ana mesaj:** providerID, Machine'i EC2 instance'ına bağlar; diğerleri Service, DNSRecord, PV.

::: notes
Süre: 5 dk.
Kurulum sonrası turun haritası; LAB-17-07'de her satırı çalıştırıp kanıtlayacaksınız. Sol sütun cluster nesnesi, ortada AWS kaynağı, sağda ilgili oc komutu. Machine nesnesinin spec alanındaki providerID, aws üçlü eğik çizgi, AZ ve i- ile başlayan instance kimliği biçimindedir; AWS konsolundan instance'ı aramanın anahtarı budur. router-default Service'i Classic LB'ye karşılık gelir. DNSRecord nesneleri Route 53'e yazılan apps kaydını gösterir. Registry'nin config nesnesi S3 bucket'ını. PersistentVolume bir EBS birimini.
Bu labda AWS tarafında yalnızca okuma yapılır: describe, list, get. Ölçekleme ise ek ücretlidir; onay kaydında yer alıyorsa en sona bırakın ve geri indirmeyi sesli doğrulayın.
Komut sütunu kısaltılmıştır; tam komutlar lab dosyasındadır.
Soru: Bir PV'yi silersek AWS'deki EBS birimi ne olur? (Reclaim ilkesine bağlı; imhada etiketle silinir.)
:::

## 47. Demo C: kurulum sonrası tur, eğitmen ekranında
<!-- type: diagram -->

- eğitmen terminali · örnek komutlar (çıktı gösterilmez)
- oc get machinesets,machines -n openshift-machine-api
- oc get infrastructure cluster -o yaml
- oc get svc -n openshift-ingress
- oc get dnsrecords -n openshift-ingress-operator
- oc get machinehealthchecks -n openshift-machine-api
- # AWS tarafı: yalnızca describe-* / list-*
- providerID → EC2
- Machine'den instance'a
- API NLB'leri ↔ router CLB
- Kim oluşturdu?
- DNSRecord ↔ Route 53
- apps kaydı
- MachineSet ölçekleme
- İsteğe bağlı, ücretli

**Ana mesaj:** Ölçekleme ek ücretlidir: onay yoksa yapılmaz; yapılırsa geri indirilir.

::: notes
Süre: 4 dk.
Demo C yaklaşık 25 dakika sürer ve LAB-17-07'nin kendisidir; bu slayt giriş. Çalışan cluster'da dört durak: bir, providerID'den EC2 instance'ına; MachineSet'in providerSpec alanını okuyun. İki, API NLB'leri ile router CLB'sini yan yana: birini installer, ötekini Ingress Operator'ın Service'i yarattı. Üç, DNSRecord nesneleri ile Route 53 kayıtları. Dört, isteğe bağlı MachineSet ölçekleme: yeni makinenin Running olması birkaç dakika; bu sırada S3 ve EBS adımlarını yapın.
Pencerede çıktı yok, çünkü gerçek kurulum yapılmadı; komutlar lab dosyasından. AWS tarafında yalnızca okuma. Ölçekleme ek EC2 ve EBS ücreti doğurur; geri indirmeyi sesli doğrulayın.
Soru: Yeni worker eklemek için AWS konsolunu mu açarsınız, MachineSet'i mi ölçeklersiniz? Neden?
:::

## 48. LAB-17-07 — Kurulum Sonrası Tur: AWS Kaynakları ↔ Machine, MachineSet, Service, Ingress
<!-- type: lab -->

- LAB-17-07
- Kurulum Sonrası Tur: AWS Kaynakları ↔ Machine, MachineSet, Service, Ingress
- Süre
- 45 dk
- Ortam
- ENV-10 (AWS IPI) yalnızca
- Yetki
- cluster-admin · AWS okuma
- Tür
- Rehberli · ölçekleme ücretli
- Bu labda
- Machine, MachineSet ve node listesi
- Bir makineyi AWS'de bulun (providerID)
- MachineSet providerSpec alanı
- Yük dengeleyiciler ve DNS: kim yazdı?
- S3, EBS ve isteğe bağlı ölçekleme (Ek A)
- Başarı ölçütü: Ek A tablosunun ilk altı satırı kanıtla dolu; ölçeklendiyse geri alındı.

**Ana mesaj:** Ek A tablosunun ilk altı satırı kanıtla dolu; ölçeklendiyse geri alındı.

::: notes
Süre: 45 dk lab.
Lab dosyası: labs/LAB-17-07-post-install-tour-machine-api.md. Ek A'yı öğrencilerle birlikte doldurun; ilk altı satır atlanamaz. Adım 6 (S3 ve EBS) ve Adım 7 (ölçekleme) kısaltılabilir: ölçeklemeyi yalnızca anlatın. Adım 8 düşünce deneyi, çalıştırmayın.
OpenShift Local ve Developer Sandbox bu labda kullanılamaz; yalnızca karşıtlık için.
Bütçe 0 günü: Ek A'yı ders notundaki tablodan doldurma ve Adım 8 tartışması.
Soru: Ek A'nın hangi satırı hâlâ 'doğrulanmalı'?
:::

## 49. İmha akışı: destroy, tarama, sayım, anahtar, fatura
<!-- type: diagram -->

- 1 · Kanıtı al
temizlenmiş çıktılar; imha geri alınamaz
- 2 · metadata.json
imhadan önce ayrı dizine kopyala
- 3 · destroy cluster
aynı sürüm program, aynı dizin
- 4 · aws-orphan-scan.sh
etiket + ad + Route 53; salt okunur
- hata olursa: aynı komut, aynı dizin
- 5 · LEFT satırı var mı?
"0 leftover item(s)" görmeden devam yok
- 6 · STS ise
ccoctl aws delete
- 7 · Bölge sayımı
instance, EBS, EIP, NAT, LB, bucket = 0
- 8 · Anahtar Inactive
oturumun son AWS komutu
- hayır
- 9 · Ertesi gün
Billing / Cost Explorer
- evet
- Her bulguyu doğrula,
sahibinden emin ol, elle sil; tekrar tara
- Tarama yalnızca listeler. Elle silme yıkıcıdır, geri alınamaz.

**Ana mesaj:** Üç bağımsız kanıt: etiket taraması, bölge sayımı, ertesi gün fatura.

::: notes
Süre: 6 dk.
OpenShift Local'ı crc stop ile durdurur, VM'i kapatırsınız. AWS'deki cluster bir VM değildir; birbirine bağlı onlarca kaynaktır ve çoğu makineler dursa da ücretlenir. Kural: aynı gün kur, aynı gün imha et.
Akış sekiz adım artı fatura. Bir: kanıtı alın, temizlenmiş çıktılar; imha geri alınamaz. İki: metadata.json'ı ayrı bir dizine kopyalayın. Başarılı bir destroy cluster kurulum dizinindeki cluster varlıklarını, metadata.json dahil, ve .clusterapi_output dizinini siler; yetim taraması bu dosyaya ihtiyaç duyar. Üç: destroy cluster, aynı sürüm program ve aynı dizinle; hata verirse aynı komutla yeniden çalıştırın. Dört: aws-orphan-scan.sh installer'ın etiketlerini, API yük dengeleyici adlarını, IAM adlarını ve Route 53 kayıtlarını salt okunur tarar. Beş: LEFT satırı varsa her bulguyu describe veya konsolla doğrulayın, sahibinden emin olun, elle silin ve yeniden tarayın. Altı: STS kullandıysanız ccoctl aws delete. Yedi: bölgede sıfır sayım. Sekiz: kurulum anahtarını Inactive yapın; bu oturumun son AWS komutudur. Dokuz: ertesi gün faturaya bakın, çünkü ücretler gecikmeli yansır.
Ön taramanın çıkış kodu 1'dir; betik bozuk değil. 0 leftover item görmeden ilerlemeyin.
Soru: destroy cluster başarıyla bitti. İşiniz bitti mi?
:::

## 50. Installer'ın silmediği veya silemediği şeyler
<!-- type: table -->

- Nokta
- Neden kalır
- Nasıl yakalanır
- Kursun public zone'u
- Installer oluşturmadı: sizin kaynağınız
- Bilinçli karar: tut ya da sil
- Public zone'da eski kayıtlar
- İmha yarıda kaldıysa
- aws-orphan-scan.sh --base-domain
- STS kaynakları
- ccoctl oluşturdu; installer bilmez
- ccoctl aws delete; IAM taraması
- Dışarıdan eklenen bağımlılık
- Security group'u VPC'ye elle bağlamak
- destroy hatası; tarama
- Etiketsiz elle kaynaklar
- Etiket yoksa installer tanımaz
- Konsol; kullanıcı etiketi
- Kurulum dizinini kaybetmek
- destroy neyi sileceğini bilemez
- Tarama --infra-id; elle silme

**Ana mesaj:** Başlıca kalıntılar cluster'ın kendi açtıkları ve sizin eklediğiniz bağımlılıklardır.

::: notes
Süre: 4 dk.
Yetim kaynak noktaları. Kursun public hosted zone'u installer'ın oluşturmadığı bir kaynak; imha sonrası kalır ve tut ya da sil kararı bilinçli verilir. Public zone'da eski api ve apps kayıtları, imha yarıda kaldıysa. STS kaynakları: ccoctl oluşturdu, installer bilmez. Dışarıdan eklenen bağımlılıklar: örneğin bir security group'u cluster VPC'sine elle bağlamak destroy'u bozar. Etiketsiz elle oluşturulan kaynaklar: etiket yoksa installer tanımaz. Kurulum dizinini kaybetmek: destroy neyi sileceğini bilemez; kalıntılar aws-orphan-scan.sh ile infra-id ve bölge verilerek bulunur ve konsoldan elle, sahibinden emin olarak silinir. Mevcut VPC varyantında VPC, subnet ve NAT sizin kaynağınızdır; installer yalnızca shared etiketi ekler.
Uyarı: elle silme yıkıcıdır ve geri alınamaz; betik yalnızca listeler. Atlanamaz: kart 4 'dün kurup sildik, bugün yeniden kuramıyoruz'a bu tablo eşlik eder.
Soru: Kurulum dizinini yanlışlıkla sildiniz. Cluster hâlâ açık. Ne yaparsınız?
:::

## 51. İmhayı üç bağımsız kanıtla kapatın
<!-- type: stats -->

- Etiket taraması
- aws-orphan-scan.sh: 0 leftover item(s). Etiket, ad ve Route 53 taranır.
- Bölge sayımı
- Instance, EBS, EIP, NAT, yük dengeleyici, cluster VPC'si, bucket, private zone.
- D+1
- Ertesi gün fatura
- Ücretler gecikmeli yansır; EC2, VPC, ELB, S3 kalemleri artmıyor.
- Anahtarı Inactive yapmak oturumun son AWS komutudur
- Ertesi gün için takvim hatırlatması kurun

**Ana mesaj:** Hiçbiri tek başına yetmez: tarama etikete, sayım bölgeye, fatura zamana bakar.

::: notes
Süre: 4 dk.
Üç bağımsız kanıt, çünkü her biri farklı bir şeye bakar. Etiket taraması: aws-orphan-scan.sh '0 leftover item(s)' demeli; etiketle, adla ve Route 53 ile bulunan her şeyi tarar. Bölge sayımı: salt okunur sorgularla instance, EBS, Elastic IP, NAT gateway, yük dengeleyici, cluster VPC'si (varsayılan VPC hariç), bucket ve private zone sayısının sıfır olduğunu kanıtlayın. Etiketsiz kalan kaynakları yalnızca sayım yakalar. Ertesi gün fatura: ücretler gecikmeli yansır; Billing ve Cost Explorer'da EC2, VPC, yani NAT ve public IPv4, ELB ve S3 kalemleri artmamalı. Zone tutulduysa Route 53 hariç.
Alttaki iki şerit: anahtarı Inactive yapmak oturumun son AWS komutudur; çünkü destroy cluster aynı kimliği kullanır ve sayım için de erişim gerekir. Ertesi gün fatura kontrolü için takvim hatırlatması kurun.
Rubrik ve mini proje imha kaydı bu üç kanıta göre puanlanır.
Soru: Etiket taraması temiz, sayım sıfır. Faturada yine NAT kalemi görünüyor. Ne olmuş olabilir?
:::

## 52. Başarısız kurulum: dört aşama, dört bakış yeri
<!-- type: chevrons -->

*Erken aşamadaki hatalar ucuzdur; sonraki aşamalar kaynak bırakır ve imha ister.*

- 1 · Başlamadan önce
- Yanlış profil, eksik izin, public zone yok, tip bölgede yok. İlk hata iletisi, aws-preflight.sh. Kaynak açılmadı: ucuz.
- 2 · Altyapı oluşurken
- Kota (vCPU, EIP, VPC), AWS API hataları. .openshift_install.log, .clusterapi_output/, Console. Kaynak kalır.
- 3 · Bootstrap sırasında
- Image çekilemiyor, DNS veya NAT sorunu, Ignition alınamıyor. gather bootstrap --dir; IPI adres istemez.
- 4 · Bootstrap sonrası
- Bir ClusterOperator hazır olmuyor. wait-for install-complete, oc get co, oc adm must-gather.

**Ana mesaj:** Başarısız kurulumun ardından da imha zorunludur: oluşan kaynaklar kendiliğinden silinmez.

::: notes
Süre: 4 dk.
Bir IPI kurulumu en sık dört aşamada başarısız olur. Bir: başlamadan önce, doğrulama aşamasında: yanlış profil veya kimlik, eksik izin, baseDomain için public zone yok veya private, instance tipi bölgede yok, bölge hesapta etkin değil. Bakılacak yer komutun ilk hata iletisi, aws sts get-caller-identity ve aws-preflight.sh. Kaynak açılmadığı için en ucuz aşamadır. İki: altyapı oluşturulurken: kota, AWS API hataları; .openshift_install.log, .clusterapi_output logları ve AWS konsolu. Üç: bootstrap sırasında: node'lar image çekemiyor, DNS ve NAT sorunu, Ignition alınamıyor; openshift-install gather bootstrap; IPI'da adresleri ve bootstrap SSH anahtarını installer bilir, kendi anahtarınızı ssh-agent'a yüklerseniz control plane loglarına erişim kolaylaşır. Dört: bootstrap sonrası: bir ClusterOperator hazır olmuyor; wait-for install-complete, oc get co, oc adm must-gather.
Yetersiz izinle başlayan kurulum erken durur ve eksik izinleri gösterir. Log paketleri ve .openshift_install.log sırdır; paylaşmadan önce maskeleyin. Kart iletileri kaynak koddan kurgulandı: LAB-17-09'da açıkça söyleyin.
Soru: Kırk dakika bekledik, sonra hata. Hangi aşama, ne yapıyoruz?
:::

## 53. Demo D ve E: imha ile tarama, salt okunur kök neden
<!-- type: diagram -->

- Demo D · eğitmen terminali · örnek komutlar
- cp "$INSTALL_DIR/metadata.json" ~/ocp-install/aws-scan/
- aws-orphan-scan.sh        # dolu hesapta: çıkış 1
- openshift-install destroy cluster --dir "$INSTALL_DIR"
- aws-orphan-scan.sh        # temiz hesapta: çıkış 0
- sıfır sayım → anahtar Inactive
- Demo E (ücretsiz): aws-preflight.sh --compute-replicas 40
-   olmayan.$BASE_DOMAIN · --cluster-name
- Saati kaydedin
- destroy başladığında zaman çizelgesine yazın.
- Çıkış kodu 1 normal
- Ön tarama dolu hesapta 1 verir; betik bozuk değil.
- Salt okunur yeniden üretim
- Kota, baseDomain, eksik izin: hatayı kaynak açmadan görün.

**Ana mesaj:** Demo D imha ücretini azaltır; Demo E ücretsizdir ve LAB-17-09 B içinde yapılır.

::: notes
Süre: 2 dk.
Demo D yaklaşık 15 dakika etkin süre artı bekleme; Demo E yaklaşık 8 dakika ve ücretsizdir. Ayrıntılı adımlar demo-script.md'de. Demo D: metadata.json kopyası, dolu hesapta ön tarama, çıkış kodu 1 olduğu için 'betik bozuk değil' deyin; destroy cluster'ı başlatın ve saati yazın; imha sürerken öğle arası; sonra temiz hesapta tarama, çıkış 0; sıfır sayım; anahtarı kapatın.
Demo E LAB-17-09'un B bölümünde: aws-preflight.sh'yi compute-replicas 40 ile çalıştırınca kota hatasını, olmayan bir alan adıyla baseDomain hatasını, cluster-name ile eski kayıt uyarısını kaynak açmadan görürsünüz.
Slayttaki komutlar kısaltılmıştır ve çıktı içermez; gerçek kayıt henüz yok.
Soru: Ön tarama neden çıkış kodu 1 verdi ve bunu iyi mi kötü mü sayarsınız?
:::

## 54. LAB-17-08 — İmha Disiplini: destroy cluster, Yetim Taraması, DNS/IAM Temizliği, Fatura
<!-- type: lab -->

- LAB-17-08
- İmha Disiplini: destroy cluster, Yetim Taraması, DNS/IAM Temizliği, Fatura
- Süre
- 45 dk + ertesi gün 10 dk
- Ortam
- ENV-10 (AWS IPI)
- Yetki
- AWS yönetici
- Tür
- Rehberli · ZORUNLU
- Bu labda
- LB ve PVC kontrolü; metadata.json kopyası
- Ön tarama; destroy cluster
- Son tarama; STS ve DNS kararı; IAM kalıntıları
- Bölge sıfır sayımı
- Anahtarı Inactive yapın; ertesi gün fatura
- Başarı ölçütü: Tarama temiz, sayım sıfır, anahtar Inactive; ertesi gün fatura kontrol edildi.

**Ana mesaj:** Tarama temiz, sayım sıfır, anahtar Inactive; ertesi gün fatura kontrol edildi.

::: notes
Süre: 45 dk lab.
Lab dosyası: labs/LAB-17-08-destroy-orphan-scan-billing.md. LAB-17-06'dan sonra bu lab zorunludur; Adım 1 ile 9'un tamamı atlanamaz. 0 leftover item(s) görmeden devam etmeyin. Adım 9 (anahtar) her zaman en sondadır. Kurulum dizinini imha bitene kadar silmeyin.
Eğitmen demosu izlendiyse öğrenci Adım 4'ün çıktısını ve kontrol listesini eğitmenle birlikte değerlendirir. Kendi hesabında bir şey açtıysa tüm labı kendisi yapar; sıfır çıktısını görmeden öğrenci ayrılmaz.
Bütçe 0 günü: kontrol listesini zaman çizelgesi alıştırmasına çevirin.
Soru: Anahtarı kapatmak neden en sonda?
:::

## 55. LAB-17-09 — Challenge: Başarısız Kurulumun Teşhisi
<!-- type: lab -->

- LAB-17-09
- Challenge: Başarısız Kurulumun Teşhisi
- Süre
- 45 dk (A ~35 · B ~10)
- Ortam
- Kâğıt · kayıtlı kanıt
- Yetki
- Yok · B salt okunur
- Tür
- Challenge, 2-3 kişilik gruplar
- Bu labda
- Her gruba bir kart; 6 dk inceleme
- Dört soru: aşama, kalan kaynak, kök neden, temizlik
- Gruplar 1 dk sunar; kartlar döner
- Kart 4: kurulum dizinini silmenin bedeli
- B: salt okunur ön kontrol (Demo E)
- Başarı ölçütü: Her kart için belirti, aşama, kök neden ve temizlik yazıldı.

**Ana mesaj:** Her kart için belirti, aşama, kök neden ve temizlik yazıldı.

::: notes
Süre: 45 dk lab.
Lab dosyası: labs/LAB-17-09-install-failure-diagnosis-challenge.md. Her gruba bir kart; 6 dakika sonra 1 dakika sunum; kartları döndürün. Kart iletilerinin kaynak koddan kurgulandığını açıkça söyleyin; gerçek kurulum kaydı değil. Atlanamaz: Kart 4, kurulum dizinini silmenin bedeli.
Sık hata: Kart 2'ye 'DNS yayılmadı', Kart 5'e 'kota' demek; dört soruyla aşamayı kanıttan çıkarın. Kart 4'te yalnızca DNS kaydını silmek: 'AWS'de ne kaldı?' sorusu: NAT, EIP, LB, EBS, instance'lar.
Zaman daralırsa Kart 5 ve B bölümü ödeve.
Soru: Hangi kartta yanlış aşamaya baktınız?
:::

## 56. AWS'ye OpenShift getirmenin sekiz yolu
<!-- type: cards -->

- IPI (varsayılan)
- Installer her şeyi kurar; kursun ana yolu.
- IPI, mevcut VPC
- Ağı kurumun ağ ekibi hazırlar; subnet'ler verilir.
- IPI, private
- publish: Internal; mevcut private VPC.
- IPI + Manual/STS
- Uzun ömürlü anahtar cluster'da yok.
- UPI
- CloudFormation ile altyapıyı siz kurarsınız.
- ROSA
- Yönetilen hizmet; AWS ve Red Hat işletir.
- AWS bare metal
- Çalışan cluster'a *.metal worker havuzu.
- GCP IPI (ENV-09)
- Aynı installer; platform.gcp, Cloud DNS.

**Ana mesaj:** Her alternatif, varsayılan IPI'ın üstlendiği bir işi size geri verir.

::: notes
Süre: 5 dk.
AWS'ye OpenShift getirmenin tek yolu IPI değildir; seçim altyapı sahipliği, ağ politikası, kimlik politikası ve işletim modeline bağlıdır. Sekiz kart. IPI varsayılan: hızlı, tekrarlanabilir. Mevcut VPC: kurumsal ağ standardı, paylaşılan VPC. Private: API ve uygulamalar internete açılmamalı. IPI artı Manual ve STS: kimlik politikası uzun ömürlü anahtarı yasaklıyor. UPI: altyapı tamamen kurumun süreçlerinde. ROSA: işletim yükünü devretmek. AWS bare metal: OpenShift Virtualization için metal worker havuzu. GCP IPI: kurumun bulutu Google Cloud ise.
Ana cümle: her alternatif, varsayılan IPI'ın üstlendiği bir işi size geri verir. Kimlik kipi bir kurulum yöntemi değildir; STS diğer seçeneklerle birleşir ve imhada ccoctl aws delete ekler. Private, bağlantısız demek değildir. ROSA bir işletim modelidir.
LAB-17-10 bunları kâğıt üzerinde bir karar çalışmasına dönüştürür.
Soru: Bu sekiz seçenekten hangisi sizin kurumunuz için ilk elemedir ve neden?
:::

## 57. IPI, UPI ve ROSA yan yana
<!-- type: table -->

- Ölçüt
- IPI
- UPI (CloudFormation)
- ROSA
- Altyapıyı kim kurar
- Kurulum programı
- Siz, CloudFormation yığınlarıyla
- AWS ve Red Hat hizmeti
- Kurulum aracı
- openshift-install
- openshift-install + aws cloudformation
- rosa CLI, Hybrid Cloud Console
- Elle adımlar
- Neredeyse yok
- Çok: bootstrap silme, CSR, Ingress DNS
- Hesap hazırlığı
- Kim işletir
- Siz
- Red Hat SRE; SLA %99,95
- Faturalama
- AWS + abonelik
- AWS faturasında hizmet ücreti
- İmha
- destroy cluster
- Yığınları siz silersiniz
- Hizmet komutuyla

**Ana mesaj:** ROSA'da openshift-install kullanılmaz; ücret AWS faturasından gelir. Bu modül tutar yazmaz.

::: notes
Süre: 5 dk.
Üç ana yol, yedi ölçüt. Altyapıyı kim kurar: IPI'da kurulum programı; UPI'da siz, VPC, DNS, güvenlik grubu, bootstrap, control plane ve worker için ayrı CloudFormation yığınlarıyla; ROSA'da AWS ve Red Hat. Kurulum aracı: ROSA'da rosa CLI ve Hybrid Cloud Console; openshift-install kullanılmaz. Elle adımlar: UPI'da infraID çıkarma, RHCOS AMI seçme, bootstrap'ı silme, CSR onayı, Ingress DNS kayıtları ve registry depolaması. Kim işletir: ilk ikisinde siz; ROSA'da Red Hat SRE ve belgelenmiş %99,95 SLA. Faturalama: ROSA'da AWS faturasında worker başına saatlik hizmet ücreti, HCP modelinde ayrıca cluster ücreti, artı altyapı; tutarı yazmıyoruz. İmha: UPI'da yığınları sırayla siz silersiniz.
LAB-17-10 bu tabloyu ve üç müşteri senaryosunu kâğıt üzerinde işler; UPI plan düzeyinde kalır.
Soru: Dört kişilik, Kubernetes deneyimi az bir ekip için IPI mı ROSA mı? Hangi ölçütlere bakarsınız?
:::

## 58. Mevcut VPC ve private cluster: ağı siz belirlersiniz
<!-- type: compare -->

- IPI, mevcut VPC
- Subnet'leri siz verirsiniz
- platform.aws.vpc.subnets
- Ağ ekibi hazırlar
- Kurumsal ağ standardı, paylaşılan VPC
- Installer yalnızca etiketler
- shared etiketi; imhada VPC kalır
- IPI, private cluster
- publish: Internal
- Public subnet, public LB ve public zone yok
- Kurulum VPC'ye erişen yerden
- Bastion, VPN veya Direct Connect
- İnternetsiz değildir
- AWS API'leri için çıkış yine gerekir
- +

**Ana mesaj:** Private cluster için yeni VPC açılmaz: mevcut private VPC ve subnet'ler gerekir.

::: notes
Süre: 4 dk.
İki ağ tabanlı seçenek. Mevcut VPC: platform.aws.vpc.subnets ile subnet'leri siz verirsiniz; ağı kurumun ağ ekibi hazırlar; installer yalnızca shared etiketi ekler, bu yüzden imhada VPC ve subnet'ler sizin kalır. Private cluster: publish Internal; belge mevcut private VPC ve subnet ister; public subnet, public yük dengeleyici ve public zone oluşturulmaz; kurulum programının cluster'ın DNS kayıtlarını çözebilmesi gerekir, yani VPC'ye erişen bir bastion, VPN veya Direct Connect'ten çalıştırırsınız. Ve cluster AWS API'lerine erişmek için yine internete ihtiyaç duyar.
Mülakat sorusu: 'Private cluster internetsiz mi çalışır?' Hayır. Erişilemeyen şey dışa açık uç noktalardır. Bağlantısız kurulum ayrı bir yöntemdir ve bu modülün konusu değildir.
Soru: Private cluster'ı hangi makineden kurarsınız ve neden o makine?
:::

## 59. Desteklenmeyen veya dikkat isteyen dört durum
<!-- type: cards -->

- MFA'lı geçici oturum token'ı
- Kurulumda kullanılamaz: cluster kimliği yaşam boyu kullanır.
- Standart EC2'de Virtualization
- İç içe sanallaştırma belgelenmiş yol değil: desteklenmiyor, deneysel.
- Agent-based ile AWS
- Platform listesinde yok; AWS için IPI veya UPI.
- Makineleri rastgele durdurmak
- Desteklenmez; hazırda bekletme: en az 24 saat sonra, etcd yedeğiyle.

**Ana mesaj:** Red Hat AWS'de OpenShift Virtualization için yalnızca *.metal worker'ları belgeler.

::: notes
Süre: 3 dk.
Dört madde. Bir: kurulumda MFA'lı geçici oturum token'ı kullanılamaz; cluster kurduğunuz kimliği yaşamı boyunca AWS kaynağı oluşturmak için kullanır. İki: standart yani sanal EC2 üzerinde OpenShift Virtualization, iç içe sanallaştırma; AWS bazı sanal instance ailelerinde bunu Şubat 2026'dan beri sunsa da bu belgelenmiş bir yol değil; kursta desteklenmiyor ve deneysel olarak ele alınır. Red Hat AWS'de yalnızca bare metal worker'ları belgeler; Red Hat'in bu kombinasyon için açık destek ifadesi doğrulanmalı. Üç: Agent-based Installer'ın platformları baremetal, vsphere, nutanix, external ve none; AWS yok. Dört: cluster'ın EC2 makinelerini rastgele durdurmak desteklenmez; hazırda bekletme kurulumdan en az 24 saat sonra, etcd yedeğiyle.
Slayttaki sınıflandırma ders notunun 7. bölümündeki destek tablosundan.
Soru: Müşteri 'AWS'de VM çalıştıracağız, sanal instance yeter' diyor. Ne dersiniz?
:::

## 60. Önce kısıt, sonra seçenek: beş soru
<!-- type: diagram -->

- İşletim yükünü devretmek mi istiyorsunuz?
- Evet → ROSA
- Altyapı tamamen kurum süreçlerinde mi?
- Evet → UPI (CloudFormation)
- Ağı ağ ekibi mi hazırlıyor?
- Evet → IPI, mevcut VPC
- API internete kapalı mı olmalı?
- Evet → IPI, private cluster
- Uzun ömürlü anahtar yasak mı?
- Evet → Manual + STS ekle
- Hepsi hayırsa: varsayılan IPI, kursun ana yolu

**Ana mesaj:** Son durak her zaman maliyet ve imha planıdır: hangi seçenek seçilirse seçilsin kayıt tutulur.

::: notes
Süre: 3 dk.
Karar ağacı: önce kısıt, sonra araç. Beş soru yukarıdan aşağı. Bir: işletim yükünü devretmek istiyorsanız ROSA'yı değerlendirin; ölçütler işletim ekibinin büyüklüğü, faturalama modeli ve özelleştirme ihtiyacı. İki: altyapının tamamı kurumun süreçlerinde, installer'ın oluşturamadığı düzenler varsa UPI. Üç: ağı ağ ekibi hazırlıyorsa mevcut VPC. Dört: API ve uygulamalar internete açılmayacaksa private cluster; mevcut private VPC ve VPC'ye erişen bir kurulum noktası gerekir. Beş: kimlik politikası uzun ömürlü anahtarı yasaklıyorsa Manual artı STS eklenir; bu diğerleriyle birleşir ve imhada ccoctl aws delete gerekir. Hepsi hayırsa varsayılan IPI.
Bu bir ağaç değil sıralı filtre; gerçek müşteri birkaçına birden 'evet' diyebilir ve LAB-17-10'daki üç senaryo tam bunu çalıştırır. Hangisi seçilirse seçilsin, maliyet tahmini ve imha planı yazılır.
Soru: Hem private hem STS isteyen bir müşteri için hangi iki ek adımı planlarsınız?
:::

## 61. LAB-17-10 — Karşılaştırma Çalışması: UPI, Mevcut VPC, Private, STS, ROSA, Metal
<!-- type: lab -->

- LAB-17-10
- Karşılaştırma Çalışması: UPI, Mevcut VPC, Private, STS, ROSA, Metal
- Süre
- 45 dk
- Ortam
- Kâğıt / tarayıcı
- Yetki
- Yok
- Tür
- Karar çalışması, 3-4 kişilik gruplar
- Bu labda
- Kursun install-config varyantlarını yan yana okuyun (diff)
- Karşılaştırma matrisini doldurun (iki sütun/grup)
- Üç müşteri senaryosu
- GCP IPI (ENV-09) kontrol listesi
- Ortak matrise yazım
- Başarı ölçütü: Matris dolu; her senaryo için seçenek ve gerekçe yazıldı.

**Ana mesaj:** Matris dolu; her senaryo için seçenek ve gerekçe yazıldı.

::: notes
Süre: 45 dk lab.
Lab dosyası: labs/LAB-17-10-aws-options-comparison.md. Her gruba iki sütun; 15 dakika sonra ortak matrise yazım; Adım 3'ü herkes yapar. Adım 4 (GCP) kısaltılabilir, senaryo C ödeve. Cloud hesabı gerekmez; ücretsiz.
Kurulum beklemesi sürüyorsa bu lab (Adım 1: diff ile varyant okuma) beklemeyi doldurur.
Soru: Hangi senaryoda iki seçeneği birleştirdiniz?
:::

## 62. Installer, Terraform ve Ansible: kim neyi yönetir?
<!-- type: diagram -->

- openshift-install
- Kurulum programı
- Terraform
- Bildirimsel altyapı
- Ansible
- Görev otomasyonu
- Kapsam: VPC, NLB, IAM, makineler ve cluster
- Yaklaşım: Tek komut; geçici yerel Cluster API
- Sahip: Installer ve cluster; destroy ile silinir
- Önizleme: Yok; create manifests dosyaları
- Kapsam: Cluster ÖNCESİ: VPC, zone, IAM, bütçe
- Yaklaşım: Bildirimsel; durum dosyası
- Önizleme: terraform plan
- Bu modülde: apply YOK
- Kapsam: İş istasyonu hazırlığı; kurulum sonrası yapılandırma
- Yaklaşım: Görev sırası, envanter, şablon
- Önizleme: --check --diff
- Bu modülde: yalnızca --check
- Installer'ın VPC'sini Terraform'a import edip subnet eklemek: dışarıdan değişiklik destroy'u bozar ve yetim kaynak üretir.

**Ana mesaj:** Altın kural: installer'ın oluşturduğu kaynağa Terraform ile dokunulmaz; bu modülde apply yoktur.

::: notes
Süre: 7 dk.
Altyapı otomasyonunun bu modüldeki yeri cluster'ın çevresidir. Üç araç, üç sorumluluk. openshift-install: VPC, NLB, IAM, makineler ve cluster'ın tamamı; tek komut, geçici yerel Cluster API; kaynakların sahibi installer ve cluster'dır, destroy ile silinir; önizleme yoktur, yalnızca create manifests dosyaları. Terraform: kurulumdan önce var olması gereken şeyler: mevcut VPC varyantındaki VPC ve subnet'ler, public hosted zone, kurulum IAM kullanıcısı, bütçe uyarısı. Bildirimsel; bir durum dosyası tutar; terraform plan değişiklik önizlemesi, terraform apply kaynak oluşturur ve bu modülde apply yoktur: kurs kuralı, ücretli işlem açık onay ister. Ansible: iş istasyonu hazırlığı, araç indirme, sürüm doğrulama ve kurulum sonrası yapılandırma; --check kipi değişiklik yapmadan ne yapılacağını gösterir.
Altın kural kırmızı şerit: installer'ın oluşturduğu ve yönettiği kaynakları Terraform ile yeniden tanımlamaya veya 'düzeltmeye' çalışmayın; çifte sahiplik doğar.
Önce elle sonra otomasyon: LAB-17-02..06'yı elle yaptınız; tam altyapı otomasyonu M27'de.
Soru: Mevcut VPC varyantında VPC'yi kim kurmalı, Terraform mu installer mı? Peki cluster'ı?
:::

## 63. Terraform döngüsü: dört komut, biri bu modülde yok
<!-- type: chevrons -->

*LAB-17-11 yalnızca yerel bir dosya ve salt okunur plan ile çalışır.*

- init
- Sağlayıcıyı indirir; kaynak oluşturmaz. AWS sağlayıcısı büyüktür, sınıfta herkes yapmasın.
- validate
- Sözdizimi ve tutarlılık denetimi; hesaba bağlanmaz.
- plan
- Değişiklik önizlemesi: + ekle, ~ değiştir, - sil. plan -out ile kaydedilir.
- apply
- Kaynak OLUŞTURUR; ücretli. Bu modülde çalıştırılmaz.

**Ana mesaj:** plan bir önizlemedir ve kaynak oluşturmaz; apply için açık onay kaydı gerekir.

::: notes
Süre: 5 dk.
Terraform'un dört komutu. init sağlayıcıyı indirir; kaynak oluşturmaz. AWS sağlayıcısının indirmesi büyük olduğundan sınıfta herkes init yapmasın; eğitmen ders öncesi bir kez yapar. validate sözdizimi ve tutarlılığı denetler. plan değişiklik önizlemesidir: artı eklenecek, tilde değişecek, eksi silinecek; plan -out ile kaydedilir ve show ile okunur. plan kaynak oluşturmaz. apply ise kaynak oluşturur, ücretlidir ve bu modülde çalıştırılmaz.
Önce elle, sonra otomasyon ilkesi: LAB-17-02 ile 06'da elle kurduğunuz IAM, Route 53 ve kota adımlarının Terraform karşılığı bir sonraki adım olurdu; ama tam otomasyon M27'dedir.
LAB-17-11 Bölüm 2 yerel bir dosyayla bu döngüyü gösterir. Bölüm 1 araç kurulumu ders öncesine bırakılmalı ve sahibin onayını gerektirir.
Soru: plan çıktısında 'ikinci bir zone eklenecek' görürseniz ne yaparsınız?
:::

## 64. Ansible: envanter, şablon ve --check --diff
<!-- type: diagram -->

- ansible-playbook · örnek komut ve yapı
- # inventory.ini
- [workstation]
- localhost ansible_connection=local
- ansible-playbook -i inventory.ini prep.yml --check --diff
- # şablondan üretilecek dosya, değişmeden önce karşılaştırılır
- Envanter
- Hangi makineye: iş istasyonu yerel bağlantıyla.
- Şablon
- Değişkenle üretilen yapılandırma dosyası.
- --check --diff
- Değişiklik yapmaz; ne değişeceğini gösterir.

**Ana mesaj:** --check değişiklik yapmaz; --diff ne değişeceğini gösterir: önce bak, sonra uygula.

::: notes
Süre: 4 dk.
Ansible'ın bu modüldeki yeri iş istasyonu hazırlığı, yani araç indirme ve sürüm doğrulama, ve kurulum sonrası yapılandırma. Üç kavram. Envanter: hangi makineye; LAB-17-11'de iş istasyonu yerel bağlantıyla. Şablon: değişkenlerle üretilen yapılandırma dosyası. Ve --check ile --diff: check kipi değişiklik yapmadan ne yapılacağını gösterir; diff hangi satırların değişeceğini gösterir. Terraform plan'ın Ansible karşılığı budur ama görev sırasına dayanır, durum dosyasına değil.
LAB-17-11 yalnızca plan okuma, envanter ve --check çalıştırır. Ansible paket kurulumu için sudo gerekir ve araç kurulumu sahibin onayını ister; ders öncesine bırakın.
Penceredeki komutlar kısaltılmıştır ve çıktı içermez.
Soru: --check kipinde bir görevin 'changed' görünmesi neyi gösterir?
:::

## 65. Demo F: Terraform plan, kaynak oluşturmadan
<!-- type: diagram -->

- eğitmen iş istasyonu · örnek komutlar (çıktı gösterilmez)
- terraform init
- terraform validate
- terraform plan -out=tfplan
- terraform show tfplan
- # + create   ~ update in-place   - destroy
- # apply çalıştırılmaz
- Plan sembolleri
- Eklenecek, değişecek, silinecek: sembolü okuyun.
- "İkinci zone" sorusu
- Aynı ada ikinci zone eklemek neye yol açar?
- apply yok
- Ücretli işlem açık onay ister; modülde çalıştırılmaz.

**Ana mesaj:** plan kaynak oluşturmaz; yine de AWS sağlayıcısı büyük indirilir: init'i ders öncesi yapın.

::: notes
Süre: 4 dk.
Demo F yaklaşık 10 dakika ve ücretsizdir; plan kaynak oluşturmaz. Eğitmen ekranında dört komut: init, validate, plan -out ve show. Plan çıktısının sembollerini birlikte okuyun: artı oluşturulacak, tilde yerinde değişecek, eksi silinecek. Sonra 'ikinci zone' sorusu: aynı alan adı için ikinci bir hosted zone planı ne anlama gelir, installer'ın zone'u ile çakışır mı? Bu soru S5'te gördüğünüz çifte sahiplik riskinin küçük bir örneği.
İsteğe bağlı AWS profili varsa mevcut bir zone okunur; bu Bölüm 3'tür ve kısaltılabilir. AWS sağlayıcısı büyük indirildiğinden sınıfta herkes init yapmasın. Penceredeki komutlar örnektir; çıktı gösterilmez çünkü gerçek çalıştırma kaydı yok.
Soru: plan çıktısındaki bir 'destroy' satırı sizi ne zaman durdurmalı?
:::

## 66. LAB-17-11 — Terraform ve Ansible'a Giriş: plan Okuma, Envanter, --check
<!-- type: lab -->

- LAB-17-11
- Terraform ve Ansible'a Giriş: plan Okuma, Envanter, --check
- Süre
- 40 dk
- Ortam
- Herhangi bir x86_64 Linux iş istasyonu
- Yetki
- Normal kullanıcı; sudo (paket)
- Tür
- Rehberli · apply YOK
- Bu labda
- İki araç, iki görev (rol tablosu)
- Araçları hazırlayın (onayla)
- Terraform döngüsü: yalnızca yerel dosya
- Bir AWS örneğini okuyun (isteğe bağlı plan)
- Ansible envanter, şablon, --check --diff; kim neyi yönetir?
- Başarı ölçütü: Yerel plan okundu; --check çalıştı; "kim neyi yönetir" tablosu tamam; hiçbir kaynak oluşmadı.

**Ana mesaj:** Yerel plan okundu; --check çalıştı; "kim neyi yönetir" tablosu tamam; hiçbir kaynak oluşmadı.

::: notes
Süre: 40 dk lab.
Lab dosyası: labs/LAB-17-11-terraform-ansible-intro.md. Bölüm 2 ve 4 öğrencide; Bölüm 3 eğitmen ekranından (Demo F). Bölüm 1 araç kurulumu ders öncesine bırakılmalı; yazılım kurulumu sahibin onayını ister. Bölüm 3 kısaltılabilir.
Bu labda apply yoktur; hiçbir AWS kaynağı oluşmaz.
Soru: Hangi araç hangi işi daha iyi yapıyor, tablonuzda?
:::

## 67. Anadolu Lojistik: dört kişi, politika "uzun ömürlü anahtar yok"
<!-- type: diagram -->

- Dört kişilik BT ekibi
- AWS'yi faturalama ve birkaç EC2 düzeyinde biliyor
- Güvenlik politikası
- Hiçbir uzun ömürlü anahtar uygulama sunucusunda saklanmaz
- Alan adı başka yerde
- Ana alan adı başka DNS sağlayıcısında; e-posta orada
- Finans ekibi
- Aylık tahmin ve "unutulursa" senaryosu istiyor
- Model yaklaşım
- Hesap
- Ayrı AWS hesabı; kök MFA'lı, anahtarsız; konsolsuz kurulum kullanıcısı
- DNS
- Yalnızca ocp alt alan adı Route 53'e devredilir
- Kimlik
- Manual + STS; imhada ccoctl aws delete
- Finans
- Pricing Calculator'dan iki tahmin; durdurunca durmayan kalemler listesi
- Her akşam kapatma
- Hazırda bekletme (24 saat, etcd yedeği) ya da her gün yeniden kurulum

**Ana mesaj:** Model yaklaşım: ayrı hesap, alt alan adı devri, Manual + STS, iki tahmin, her akşam yeniden kurulum.

::: notes
Süre: 6 dk.
Kurgusal şirket Anadolu Lojistik: orta ölçekli lojistik firması; kurye takip ve depo uygulamalarını container'a taşıyor; veri merkezi yok, her şey bulutta olacak. BT ekibi dört kişi; AWS'yi faturalama ve birkaç EC2 sunucusu düzeyinde biliyorlar. Güvenlik politikası: hiçbir uzun ömürlü erişim anahtarı uygulama sunucusunda saklanmaz. Finans her projeden aylık maliyet tahmini ve 'unutulursa' senaryosu istiyor. Ana alan adı başka bir DNS sağlayıcısında, e-postalar da orada.
Model yaklaşım: ayrı bir AWS hesabı; kök kullanıcıda MFA, anahtar yok; konsolsuz kurulum kullanıcısı. DNS için yalnızca ocp alt alan adının Route 53'e devri; ana alan adına dokunulmaz. Uzun ömürlü anahtar yasağı Manual artı STS demektir; imhada ccoctl aws delete. Ancak kurulum anında installer yine bir kimlik ister; politika 'uygulama sunucusunda saklama' dediği için kurulum kimliği yalnızca kurulum ve imha sırasında etkinleştirilir. Finans için bölge ve saat bazlı iki tahmin, çalışma saatleri ve 7 gün 24 saat, ve durdurunca durmayan kalemler. 'Her akşam kapatma' yerine hazırda bekletme ya da her gün yeniden kurulum; ikisinin maliyeti karşılaştırılır. ROSA işletim yükü isteniyorsa güçlü aday. Ayrıntılı yanıtlar instructor/challenge-solutions.md'de. Tutar vermiyoruz.
Sınıf çalışması: altı soruyu ikili gruplarda 5 dakika tartıştırın.
Soru: Bu ekiple kurulumun ilk haftasında neyi yanlış yaparsınız?
:::

## 68. Mini proje PRJ-03 adım 2: AWS kurulum dosyası
<!-- type: diagram -->

- 1 · Onaylı maliyet tahmini
- Çalışma sayfası; iki sayı; onaylayan ve tarih. Fiyatlar repoya girmez.
- 2 · Kota raporu
- Seçilen bölge ve dosya için gereken, mevcut, boş; artış kaydı.
- 3 · install-config (sırsız)
- pullSecret ve sshKey yer tutucu; her değişikliğin gerekçesi yorumda.
- 4 · Kurulum ve imha kaydı
- Saatler, temiz tarama (maskeli), ertesi gün fatura notu. Ortamsızlar kayıtlı kanıtı analiz eder.

**Ana mesaj:** Teslim: sır, hesap kimliği ve gerçek alan adı yok; fiyatlar yalnızca tarihli ve kaynaklı.

::: notes
Süre: 4 dk.
Mini proje PRJ-03'ün ikinci adımı, bulut kolu; birinci adım M16'daki yöntem kararıydı. Dört görev. Bir: onaylı maliyet tahmini; LAB-17-04 çalışma sayfası doldurulmuş, Pricing Calculator tahmini tarih, bölge ve saatle, oturum başına ve unutulursa günlük iki sayı, onaylayanın adı ve tarihi. Fiyatlar sizin notunuzda; repoya yalnızca maskeli özet. İki: kota raporu, gereken, mevcut ve boş değerlerle. Üç: özelleştirilmiş install-config.yaml, pullSecret ve sshKey yer tutucu; her değişikliğin gerekçesi yorum satırında. Dört: kurulum ve imha kaydı; başlangıç ve bitiş saatleri, aws-orphan-scan temiz çıktısı maskeli, ertesi gün fatura notu. Ortamı olmayan öğrenci dördüncü madde yerine kayıtlı kanıt üzerinden analiz yapar: bootstrap ne zaman bitti, hangi kaynaklar hangi sırayla oluştu, imha sonrası ne kaldı.
Teslim kriterleri: hiçbir sır, hesap kimliği veya gerçek alan adı yok; her sürüm, kota ve kaynak bilgisi bu modüle veya resmî belgeye dayanıyor. Değerlendirme instructor/rubric.md'de.
Soru: Onay kaydına hangi iki sayıyı yazarsınız?
:::

## 69. OpenShift 4.22 ve 5.0: AWS tarafında ne değişir?
<!-- type: table -->

*Hesap gereksinimleri, kota ve CCO iki dalda birebir aynıdır.*

- Konu
- Son z-sürümü (2026-12-08)
- AWS altyapı motoru
- Cluster API
- Varsayılan RHCOS
- 9.8 (rhel-9)
- 10.2 (rhel-10)
- AWS kullanıcı sağlamalı DNS
- Teknoloji önizlemesi
- GA
- Etkileşimli create install-config
- —
- ec2.us-east-1.amazonaws.com:443 çıkışı
- Kota tablosu, izin listesi, CCO kipleri
- Aynı

**Ana mesaj:** AWS dual-stack durumu belge içinde çelişkili: doğrulanmalı.

::: notes
Süre: 4 dk.
Kurs iki sürüm öğretir: 4.22 ve 5.0. Bilgiler 2026-12-08'de openshift-docs'un enterprise-4.22 ve enterprise-5.0 dallarından ve installer'ın release dallarından doğrulandı. AWS hesap gereksinimleri, kota tablosu, izin listesi, Route 53, IAM kullanıcısı ve CCO kipleri iki dalda birebir aynı. Altyapı motoru ikisinde de Cluster API. Fark: varsayılan RHCOS 4.22'de 9.8, 5.0'da 10.2; AWS'de kullanıcı tarafından sağlanan DNS 4.22'de teknoloji önizlemesi, 5.0'da GA; etkileşimli create install-config 5.0'da bölge listesini almak için iş istasyonundan ec2 us-east-1 uç noktasına çıkış ister.
Doğrulanmayanlar: AWS dual-stack 5.0 sürüm notlarında GA olarak duyuruluyor ama aynı belgenin başka bir maddesi hâlâ teknoloji önizlemesi diyor; belge içi çelişki, doğrulanmalı. Red Hat'in sanal EC2 üzerinde Virtualization için açık destek ifadesi doğrulanmalı. IAM ad örüntüleri, kurulum süresi ve varsayılan MachineHealthCheck gerçek kurulumda kapatılacak.
Her sınıftan önceki hafta ders notunun yeniden doğrulama listesini uygulayın.
Soru: Bir müşteri 5.0'a geçmek istiyor. AWS kurulum hazırlığında neyi değiştirmeniz gerekir? (Büyük ölçüde hiçbir şeyi; tek fark etkileşimli yoldaki çıkış.)
:::

## 70. Tartışma ve mülakat soruları: sınıfla birlikte
<!-- type: cards -->

- IAM kullanıcısı
- Neden ayrı kullanıcı, neden AdministratorAccess?
- MFA'lı token
- Kurulum neden geçici token ile yapılamaz? Riski nasıl azaltırsınız?
- Altı AZ
- Kaç NAT gateway, kaç Elastic IP? Kota yeter mi?
- Durdurmak
- EC2'yi durdurunca fatura sıfırlanır mı?
- destroy bitti
- İşiniz bitti mi? Sonra ne yaparsınız?
- IPI, UPI, ROSA
- Bir müşteri için nasıl seçersiniz?

**Ana mesaj:** Önce kendiniz yazın, sonra ikili konuşun; takıldığınız yerde ilgili slayta dönün.

::: notes
Süre: 4 dk.
Altı soru ders notunun on mülakat sorusundan; hepsi bir hedefe bağlı. Bir: AWS'de IPI için hangi hesap hazırlıkları gerekir, neden ayrı IAM kullanıcısı ve neden AdministratorAccess? İki: kurulum neden MFA'lı geçici token ile yapılamaz, riski nasıl azaltırsınız? Üç: altı AZ'li bölgede varsayılan kurulum kaç NAT gateway ve kaç Elastic IP ister? Dört: cluster'ın EC2 makinelerini durdurursak fatura sıfırlanır mı? Beş: destroy cluster başarıyla bitti, işiniz bitti mi? Altı: IPI, UPI ve ROSA arasında nasıl seçim yaparsınız?
Kalan dört ders notu sorusu: create manifests ile create cluster farkı; mint, passthrough ve Manual artı STS karşılaştırması; worker'ı kim oluşturur ve apps kaydını kim yazar; private cluster neden mevcut VPC ister. Model yanıtlar instructor/challenge-solutions.md'de. Quiz hedef eşlemeli: GCP AWS eşleştirme, bu kaynağı kim oluşturdu eşleştirmesi, install-config okuma, kota hesabı, imha sırası.
Soru: Hangi soru en çok tartışma çıkardı? Açılıştaki tahtadaki listeyi tamamlayın.
:::

## 71. Özet: M17'de neler öğrendik?
<!-- type: closing -->

- Hesap düzeni kurulumdan önce gelir: kimlik, yetki, ağ, kota, bütçe uyarısı, etiket
- Kurulum kimliği: ayrı IAM kullanıcısı, uzun ömürlü anahtar; Route 53'te NS delegasyonu
- IPI AZ başına NAT ve EIP açar; vCPU tepe değeri 28, installer'ın sayısı 24
- Worker'ı Machine API, *.apps'i Ingress Operator açar; CCO kimlikleri dağıtır
- Aynı gün imha: tarama, sıfır sayım, anahtar Inactive, ertesi gün fatura
- Sıradaki: quiz.md, cheatsheet.md ve M18: aynı kurulum, bu kez bare metal.

::: notes
Süre: 4 dk.
İki günde bir bulut hesabından çalışan cluster'a ve oradan iz bırakmayan imhaya gittik. Hesap düzeni kurulumdan önce gelir: kimlik, en az yetki, ağ, kota, bütçe uyarısı, etiket. Kurulum kimliği ayrı bir IAM kullanıcısıdır; uzun ömürlü anahtar belgelenmiş bir gereksinim ve riski imhadan sonra Inactive yaparak azaltıyoruz. DNS için Route 53 public zone ve NS delegasyonu. IPI her AZ için NAT ve Elastic IP açar; vCPU tepe değeri 28, installer kontrolü 24 sayar. Worker'ları Machine API, apps kaydını Ingress Operator açar; CCO bileşen kimliklerini dağıtır. En önemli alışkanlık: kurulum başarılı da olsa başarısız da olsa aynı gün imha, yetim taraması, sıfır sayım, anahtarı kapatma ve ertesi gün fatura. Bu modül hiçbir fiyat vermedi; tahmin her zaman resmî hesaplayıcıdan, tarihli.
Durum: modül DOCUMENTED; hiçbir lab sahibi tarafından FUNCTIONALLY_VERIFIED değil, ücretli labler bütçe 0 iken BLOCKED. Doğrulanmayan noktalar işaretli: kurulum ve imha süreleri, MHC varlığı, IAM ad örüntüleri, dual-stack durumu.
Gün sonu kapanışı: bölüm 7'deki imha ve maliyet kapanış listesini sesli okuyun; eğitmen anahtarının Inactive olduğunu ekranda gösterin (Arn maskeli); quiz, mini proje teslim tarihi, field-notes hatırlatması.
Sıradaki M18: aynı kurulum, installer'ın hiçbir altyapı kurmadığı bare metal ortamda.
Soru: Bu modülden yarın işinizde kullanacağınız tek şey ne? Tahtadaki ilk listeye geri dönün.
:::

## 72. Kaynaklar
<!-- type: table -->

- Konu
- Kaynak
- Ne için
- Hesap ve kota
- openshift-docs · installing-aws-account
- Route 53, kota, IAM, izinler
- IPI kurulumu
- openshift-docs · installing_aws/ipi
- Varsayılan, özelleştirilmiş, private
- Kimlik kipleri
- openshift-docs · cco-mode-about
- Mint, passthrough, Manual, STS
- İmha
- openshift-docs · installation-uninstall-clouds
- destroy ve kalıntılar
- Kurulum kodu
- github.com/openshift/installer · release-5.0
- Cluster API, destroy.go
- AWS
- docs.aws.amazon.com · EIP, NAT, Route 53, Service Quotas
- Kota ve ücret ilkeleri
- Ders notu
- M17 README bölüm 15; architecture.md
- Tam liste, 2026-12-08

**Ana mesaj:** Birincil kaynak resmî belgelerdir; fiyatlar için AWS fiyat sayfaları ve Pricing Calculator.

::: notes
Süre: 3 dk.
Kaynakların tam listesi ders notunun 15. bölümünde, resmî doküman eşlemesi 17. bölümünde. Doğrulama tarihi 2026-12-08. docs.redhat.com otomatik erişime kapalı olduğu için OpenShift belge içerikleri openshift-docs deposunun enterprise-4.22 ve enterprise-5.0 dallarındaki kaynak dosyalardan, installer davranışı kaynak kodundan ve AWS bilgileri docs.aws.amazon.com sayfalarından doğrulandı.
Birincil kaynak resmî belgelerdir. Sürüm numaraları, kota ve abonelik koşulları ve adresler sık değişir: sınıftan önceki hafta yeniden doğrulama listesini uygulayın. Bu modülde fiyat yoktur; fiyat için AWS fiyat sayfaları ve Pricing Calculator.
Ders sonrası: anahtar Inactive, kurulum dizinleri güvenle saklanır veya silinir, ertesi gün fatura kontrolü takvimde.
Soru: Takıldığınızda ilk hangi kaynağa bakacaksınız?
:::
