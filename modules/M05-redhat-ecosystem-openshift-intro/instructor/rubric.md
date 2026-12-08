# M05 — Değerlendirme Ölçütleri: LAB-05-03 Karar Notu ve Mini Proje

Bu dosya iki teslimi değerlendirmek için kullanılır:

- **A.** LAB-05-03 karar notu (`~/m05/decision-note.md` veya kâğıt). Üç senaryonun her biri için seçim, en az iki gerekçe, bir risk ve reddedilen bir seçenek. Model cevaplar ve "tutarlı gerekçe" tanımı: `challenge-solutions.md` bölüm 5.
- **B.** M05 mini projesi "Kişisel ürün haritam" (görev tanımı README bölüm 13).

LAB-05-03'te **tek doğru cevap yoktur**. Aynı senaryoya farklı ürünler seçen iki öğrenci, gerekçeleri tutarlıysa ikisi de tam puan alabilir. Puanlanan şey seçim değil, seçimin senaryodaki kısıtlara ve README'deki doğrulanmış koşullara dayanmasıdır.

> **Not:** Kursun geçme ölçütü (K-08) henüz karara bağlanmadı. Aşağıdaki eşikler **geçici öneridir**; sahibin kararından sonra güncellenecektir.

## İçindekiler

- A. LAB-05-03 karar notu
  - A.1 Geçit ölçütleri
  - A.2 Ölçütler
  - A.3 Geçici geçme eşiği
  - A.4 Değerlendirme süreci
  - A.5 Hızlı başvuru: öğrencinin yazdığı doğru mu?
  - A.6 Grup sunumu varyantı
  - A.7 Geri bildirim örnekleri
- B. Mini proje: "Kişisel ürün haritam"

---

## A. LAB-05-03 karar notu

### A.1 Geçit ölçütleri

| Ölçüt | Karşılanmazsa |
|---|---|
| Notta **hesap bilgisi yok**: e-posta, Red Hat hesap/kuruluş numarası, abonelik veya sözleşme numarası, telefon, pull secret içeriği, token, parola. | Not değerlendirilmez. Öğrenciye özel olarak bildirin; dosyayı düzeltmesini, bir repoya veya ortak belgeye koyduysa oradan da (commit geçmişi dahil) kaldırmasını isteyin. Pull secret içeriği varsa sızmış kabul edilir (`challenge-solutions.md` bölüm 2). |
| Notta **fiyat yok** (sayısal ücret, saatlik/aylık bedel, indirim oranı). Lab kuralı 2: "ücretsiz", "abonelik", "bulut faturası" düzeyinde kalınır. Senaryonun kendisinde verilen "300 USD kredi" bilgisinin aktarılması fiyat sayılmaz. | Düzeltilene kadar değerlendirme bekletilir. Neden: fiyatlar sık değişir ve bu modülde doğrulanmadı (README 9 Maliyet). |
| Üç senaryonun üçü de var. | Eksik senaryo "Yetersiz" sayılır; eşik A.3'e göre değerlendirilir. |

### A.2 Ölçütler

Her senaryo ayrı puanlanır (ölçüt 1–5); ölçüt 6 not genelinde bir kez değerlendirilir.

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Kısıt uyumu** | Seçim senaryodaki açık bir kısıtla çelişiyor ve bu çelişki notta hiç anılmıyor (ör. veri şirket dışına çıkmamalı → ROSA; 8 GB → OpenShift Local; kredi kartı yok → ödeme bilgisi isteyen yol; destek şart → OKD) | Seçim senaryonun kısıtlarının hepsine uyuyor; uymadığı bir kısıt varsa risk satırında açıkça yazılmış | Seçim kısıtlara uyuyor ve öğrenci senaryodaki **örtük** kısıtları da görmüş (ör. Senaryo 2'de "önce denemek" → değerlendirme süresinin ne zaman başlatılacağı; Senaryo 3'te "OpenShift'i hiç kullanmadı" → öğrenme yolu) |
| 2 | **Gerekçe kalitesi** | İkiden az gerekçe; ya da gerekçeler genel ("daha iyi", "popüler", "endüstri standardı") ve hiçbir kısıta bağlanmıyor | En az iki gerekçe; her biri senaryodaki somut bir kısıta (bütçe, donanım, destek, veri konumu, ekip, süre) bağlanıyor | Gerekçeler birbirini tekrar etmiyor, farklı boyutlara dayanıyor (ör. biri maliyet, biri işletim sorumluluğu); her gerekçe README'deki bir koşula veya bölüme dayandırılmış |
| 3 | **Ürün adları ve koşulların doğruluğu** | En az bir temel yanlış: OKD = OpenShift denemesi; ROSA/ARO ayrı Kubernetes ürünü; OpenShift Virtualization için ayrı lisans; RHV önerisi; Developer Subscription for Individuals'ın kurumda kullanımı; yanlış süre (ör. Sandbox 60 gün) | Ürün adları resmî adlarıyla veya README'deki kısaltmalarla doğru; süreler ve koşullar README 5.7 tablosuyla ve senaryonun "Kullanabileceğiniz bilgiler" listesiyle aynı | Ek olarak ince ayrımlar doğru: OVE ile container çalıştırılamaması; ROSA'da maliyetin iki bileşeni; denemenin kendi kendine destekli olması; Sandbox'ın bireysel hak olması |
| 4 | **Risk / sınır** | Risk satırı boş ya da genel ("sorun çıkabilir") | Seçimin kendisine özgü, gerçek bir risk yazılmış (ör. Sandbox'ta cluster-admin yok; deneme kendi kendine destekli; ROSA'da altyapı ücreti) | Risk ile birlikte azaltma yolu da yazılmış (ör. "manifest'leri Git'te tutar", "denemeyi POC donanımı hazır olunca başlatır", "bütçe uyarısı kurar") |
| 5 | **Reddedilen seçenek** | Boş; ya da senaryoyla ilgisiz bir seçenek reddedilmiş (kolay hedef: ör. bütçesiz öğrenci için "ROSA'yı seçmedim çünkü pahalı") | Makul bir alternatif reddedilmiş ve neden bir kısıta dayanıyor | Reddedilen seçeneğin hangi koşulda doğru olacağı da yazılmış (challenge 2'nin düşünme biçimi) |
| 6 | **Dürüstlük ve kaynak** (not geneli) | README'de olmayan bir koşul kaynaksız ve kesin dille kullanılmış (ör. "OKD 8 GB'ta çalışır", "deneme bitince cluster silinir") | README dışı koşullar ya kaynaklı ya "doğrulanmalı" diye işaretli; doğrulanmamış maddeler (deneme bitişindeki davranış) kesin bilgi gibi yazılmamış | Öğrenci doğrulanmamış bir maddeyi fark edip kararını ona göre temkinli kurmuş (ör. "deneme bitince ne olduğu doğrulanmadığı için POC'yi 60 günde bitirecek bir plan") |

### A.3 Geçici geçme eşiği (öneri)

- Bütün geçit ölçütleri karşılanmış **ve**
- Üç senaryonun her birinde ölçüt 1 (kısıt uyumu) ve ölçüt 3 (doğruluk) en az **Yeterli** **ve**
- Toplam 15 senaryo hücresinden (5 ölçüt × 3 senaryo) en fazla üçü **Yetersiz** **ve**
- Ölçüt 6 en az **Yeterli**.

"İyi" düzeyleri not için değil, geri bildirim için kullanılır.

### A.4 Değerlendirme süreci

1. Önce geçit ölçütlerini kontrol edin. Dosya olarak teslim edildiyse:

   ```bash
   grep -n -i -E '@|auths|password|parola|token|[0-9]+ *(USD|TL|EUR|\$)' decision-note.md || echo "no gate violation pattern found"
   ```

   **Açıklama:** `@` e-posta adreslerini, `auths` pull secret içeriğini, `password|parola|token` sırları, son desen para birimiyle yazılmış sayıları yakalar. Eşleşme varsa satırı gözle kontrol edin: senaryodan aktarılan "300 USD kredi" geçit ihlali değildir. Desen her şeyi yakalamaz (ör. "on dolar" gibi yazıyla fiyat); kısa bir göz kontrolü yine gerekir.

2. Her senaryoyu ayrı okuyun. Önce **kısıt listesini** (`challenge-solutions.md` bölüm 5.2–5.4 başındaki "Kısıtlar" satırı) yanınıza alın; sonra öğrencinin seçimini ve gerekçelerini bu listeyle eşleyin. Seçimin model cevaplardan biriyle aynı olup olmadığına **bakmayın**; gerekçenin tutarlılığına bakın (`challenge-solutions.md` bölüm 5.1'deki dört koşul).
3. Her koşul ifadesini (süre, ücret, destek, donanım) README 5.7 tablosuyla karşılaştırın. Ders öncesi yeniden doğrulamada bir koşul değiştiyse (`notes.md` 6.1) güncel değeri esas alın; öğrencinin README'deki eski değeri kullanması hata sayılmaz.
4. Kontrol kutularının (şablonun sonundaki üç kutu) işaretli olduğuna bakın; işaretsizse öğrenciye öz değerlendirmenin bir parçası olduğunu hatırlatın (puan etkisi yok).
5. Her öğrenciye en az bir güçlü yan ve bir gelişim önerisi yazın (A.7).

### A.5 Hızlı başvuru: öğrencinin yazdığı doğru mu?

| Öğrencinin yazdığı | Doğru mu? | Not |
|---|---|---|
| "Elif OpenShift Local'ı dizüstüne kurar." | Yanlış (kısıt) | `openshift` preset'i en az 10.5 GB bellek ister; dizüstünde 8 GB var. |
| "Elif GCP ücretsiz denemesini kullanır, ücretsizdir." | Eksik | Kayıt için ödeme bilgisi gerekir, Elif'in kredi kartı yok; kredi bitince veya 90 gün dolunca ücret doğabilir. Risk yazılmadıysa ölçüt 1 "Yetersiz". |
| "Sandbox 30 gün sonra biter, Elif'in işi kaybolur." | Eksik | SSS, işinizi dışa aktarıp bir sonraki 30 günlük denemeye aktarabileceğinizi yazar; sürenin bitiminde verinin ne zaman silindiği doğrulanmadı. |
| "Sandbox'ta yönetici konularını da öğrenir." | Yanlış | Sandbox'ta cluster-admin yoktur; yalnızca kendi projesinde çalışır. |
| "Kurum OVE alır; hem VM'leri hem yeni uygulamaları çalıştırır." | Yanlış | OVE ile container olarak uygulama çalıştırılamaz. |
| "OpenShift Virtualization için ayrıca lisans alınır." | Yanlış | Ayrı ürün değildir; kendi yönettiğiniz OpenShift aboneliklerine, OVE'ye ve ROSA'ya dahildir. |
| "VM'ler RHV'ye taşınır, VMware'den ucuzdur." | Yanlış | RHV 4.4'ün ömrü 2026-08-31'de bitti; fiyat karşılaştırması da kural dışı. |
| "Kurum OKD ile başlar, ücretsizdir." | Kısıtla çelişir | Senaryo üretimde destek şart diyor; OKD topluluk desteklidir. "POC için OKD" önerisi, üretimde OpenShift'e geçişi ve OKD'de Red Hat pull secret'ı kullanılamayacağını yazıyorsa savunulabilir. |
| "Kurum 60 günlük denemeyi hemen başlatır." | Zayıf | Süre etkinleştirmeyle başlar; 90 gün bekleme var. POC donanımı hazır olunca başlatılmalı. "İyi" yanıt bunu fark eder. |
| "Kurum, VM'leri AWS'deki bulut VM'lerinde OpenShift Virtualization ile çalıştırır." | Yanlış (iki kez) | Veri şirket dışına çıkmamalı; ayrıca bulut VM'lerinde iç içe sanallaştırma üzerinde desteklenmez. |
| "Girişim ROSA kullanır; Red Hat her şeyi yönetir, ekibin işi kalmaz." | Eksik | Cluster yönetimi Red Hat SRE ekibindedir; uygulamalar yine ekibin sorumluluğundadır. |
| "ROSA'nın maliyeti yalnızca Red Hat aboneliğidir." | Yanlış | ROSA hizmet ücreti + AWS altyapı ücreti. |
| "Girişim üretimde Developer Sandbox kullanır." | Yanlış | 30 gün, paylaşımlı, 12 saat Pod sınırı; üretim için değildir; bireysel haktır. |
| "Girişim ekibi için bir Sandbox hesabı açılır." | Yanlış | Sandbox bireysel haktır; her geliştirici kendi hesabıyla açar. |
| "Girişim ARO kullanır." | Kısıtla çelişir | Bütün altyapı AWS'de; ARO Azure'dadır. Azure'a taşınma gerekçesi yazılmadıysa ölçüt 1 "Yetersiz". |
| "ROSA ve ARO ayrı Kubernetes ürünleridir." | Yanlış | OpenShift'in yönetilen biçimleridir; aynı `oc`, aynı API'ler. |

### A.6 Grup sunumu varyantı

LAB-05-03 sınıfta 2–3 kişilik gruplarla yapılıp her gruptan bir senaryonun 1 dakikada sunulması istenebilir (LAB-05-03 Eğitmen Notu; +10 dk).

- Sunumda yalnızca **seçim + en güçlü gerekçe + risk** istenir.
- Aynı senaryoya farklı seçim yapan iki grubu art arda sunturun; sınıfa "İkisi de tutarlı mı? Hangi kısıt kararı değiştirdi?" diye sorun. Bu, "tek doğru cevap yok" mesajını en iyi veren andır.
- Grup notu yazılı teslim edilirse A.2 aynen uygulanır; grubun bütün üyeleri aynı notu alır. Gruplar notlarını ortak bir belgeye yazıyorsa geçit ölçütlerini (hesap bilgisi yok) sunumdan önce hatırlatın.

### A.7 Geri bildirim örnekleri

- **Kısıt çelişkisi:** "Senaryo 1'de GCP denemesini önermişsiniz; senaryo Elif'in kredi kartı olmadığını söylüyor ve GCP denemesi kayıt için ödeme bilgisi istiyor. Bu kısıtı risk satırında ele alırsanız (ör. 'şimdilik Sandbox, ödeme bilgisi sorunu çözülünce GCP') öneriniz tutarlı hale gelir."
- **Genel gerekçe:** "Senaryo 3'te 'ROSA daha iyidir' gerekçesi hiçbir kısıta bağlanmıyor. Senaryoda 'gece nöbeti tutacak kimse yok' yazıyor; ROSA'da cluster yönetiminin Red Hat SRE ekibinde olmasını bu kısıta bağlarsanız gerekçe güçlenir."
- **Kolay hedef:** "Senaryo 2'de reddettiğiniz seçenek 'Developer Sandbox'. Bir kurumun üretimi için Sandbox'ı kimse önermez; daha makul bir alternatif seçin (ör. OVE veya ROSA) ve onu hangi kısıtın elediğini yazın."
- **Doğrulanmamış koşul:** "Deneme bitince cluster'ın silineceğini yazmışsınız. OpenShift Container Platform denemesi için bu davranış doğrulanmadı (README 5.6.4); silinme bilgisi OpenShift Dedicated denemesi içindir ve o da yalnızca arama özetinden okundu. 'Doğrulanmalı' diye işaretleyin."
- **Güçlü yan örneği:** "Senaryo 2'de denemeyi 'POC donanımı hazır olunca' başlatmayı önermeniz ve 90 günlük bekleme süresini gerekçe olarak yazmanız çok iyi; README 9'daki maliyet uyarısını doğru uygulamışsınız."

---

## B. Mini proje: "Kişisel ürün haritam"

Öğrenci tek sayfalık bir Markdown dosyası (`~/m05/urun-haritam.md` veya kişisel notlar reposunda) ya da elle çizilmiş bir şemanın fotoğrafını teslim eder. README 13'teki üç ölçüt (doğruluk, eksiksizlik, sır içermeme) aşağıda ayrıntılandırılmıştır.

### B.1 Geçit ölçütü

| Ölçüt | Karşılanmazsa |
|---|---|
| Haritada **sır ve kişisel tanımlayıcı yok**: e-posta, hesap/kuruluş numarası, abonelik veya sözleşme numarası, telefon, pull secret, token, parola. Fotoğraf teslimlerinde arka planda ekran, not kâğıdı veya belge görünmüyor. | Harita, içeriği ne kadar iyi olursa olsun **geçmez** (README 13). Öğrenciye özel olarak bildirin; dosyayı ve varsa repo geçmişini temizlemesini isteyin. Pull secret içeriği varsa sızmış kabul edilir. |

Dosya teslimlerinde hızlı kontrol:

```bash
grep -n -i -E '@|auths|password|parola|token|\+90|[0-9]{8,}' urun-haritam.md || echo "no gate violation pattern found"
```

**Açıklama:** `@` e-postayı, `auths` pull secret içeriğini, `password|parola|token` sırları, `\+90` Türkiye telefon önekini, `[0-9]{8,}` sekiz veya daha uzun rakam dizilerini (hesap/abonelik numarası olabilir) yakalar. Tarih (`2026-12-08`) bu deseni tetiklemez; tireler rakam dizisini böler. Eşleşmeleri gözle kontrol edin.

### B.2 Ölçütler

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Ürün aileleri** (README 13, madde 1) | Beş aileden ikisi veya daha fazlası eksik; ya da ürünler yanlış aileye konmuş (ör. ROSA "ürün paketi", OKD "Red Hat ürünü", Sandbox "üretim ortamı") | Beş aile var (işletim sistemleri, OpenShift paketleri, yönetilen hizmetler, sanallaştırma, öğrenme ortamları) ve ürünler doğru ailede | RHV'nin ömrünü tamamladığı ayrıca işaretlenmiş; OKE/OCP/Platform Plus/OVE farkı tek cümleyle yazılmış |
| 2 | **Upstream karşılıkları** (madde 2) | İkiden fazla çift yanlış veya eksik; ya da "OKD = OpenShift'in deneme sürümü" | README 5.1'deki dört çift doğru: Fedora → CentOS Stream → RHEL; SCOS → RHCOS; Kubernetes + OKD → OpenShift Container Platform; KubeVirt → OpenShift Virtualization | Çiftler kendi cümleleriyle açıklanmış; FCOS ile RHCOS ilişkisinin "aynı teknolojiyi kullanan kardeş sistemler" olduğu ve doğrudan upstream olduğunun doğrulanmadığı belirtilmiş |
| 3 | **Kendi ücretsiz kaynakları** (madde 3) | Yok ya da öğrencinin durumuna uymuyor (ör. 8 GB dizüstüyle "OpenShift Local'ı kendi bilgisayarımda") | Kullanacağı ücretsiz kaynaklar ve **neden** onları seçtiği yazılmış; donanımıyla tutarlı | Ücretli olabilecek kısım (ör. GCP VM) ayrıca işaretlenmiş ve maliyet kontrolü (VM'i durdurma, bütçe uyarısı) yazılmış |
| 4 | **Hesap ve abonelik adımları** (madde 4) | Yok; ya da hesap bilgisi içeriyor (geçit ölçütü) | Her adım için yalnızca "tamamlandı / tamamlanmadı" ve tarih (Red Hat hesabı, Developer programı, Sandbox, ENV-01 kullanıyorsa pull secret'ın VM'e konması) | Sandbox bitiş tarihi ve Developer Subscription yenileme tarihi gibi takip edilecek tarihler de var (yalnızca tarih) |
| 5 | **Karıştırılan iki ürün** (madde 5) | Yok; ya da yazılan fark yanlış | İki ürün ve aralarındaki fark doğru (ör. OKD ile OpenShift denemesi; ROSA ile kendi yönettiğiniz OpenShift; RHEL ile RHCOS) | Fark README'deki bir bölüme dayandırılmış ve "bunu nasıl ayırt ederim" ipucu yazılmış |

### B.3 Geçici geçme eşiği (öneri)

- Geçit ölçütü karşılanmış **ve**
- Ölçüt 1 ve 2 (doğruluk) en az **Yeterli** **ve**
- Ölçüt 3–5'ten en fazla biri **Yetersiz**.

### B.4 Cevap anahtarı: sık karışan noktalar

| Öğrencinin yazdığı | Doğru mu? | Not |
|---|---|---|
| "Fedora CoreOS, RHCOS'un upstream'idir." | Doğrulanmadı | README 5.2: resmî bir ifade bulunamadı; "kardeş sistemler" olarak düşünülür. README 5.1'deki upstream çifti SCOS → RHCOS'tur. Hata saymayın, geri bildirimde belirtin. |
| "OKD, Fedora CoreOS üzerinde çalışır." | Eski bilgi | OKD 4.16'dan beri SCOS kullanır (README 5.2). |
| "OpenShift Local = Developer Sandbox." | Yanlış | Sandbox Red Hat'in paylaşımlı cluster'ında, tarayıcıdan; OpenShift Local kendi makinenizde tek node'lu cluster (README 5.3 tablosu). |
| "ROSA = AWS'nin Kubernetes'i." | Yanlış | ROSA, AWS üzerinde yönetilen OpenShift'tir; AWS ve Red Hat birlikte işletir. |
| "OpenShift Virtualization ayrı bir ürün." | Yanlış | Aboneliklere dahildir; yalnızca VM için OVE paketi vardır. |
| "OpenShift Dedicated → AWS." | Yanlış | README'ye göre 4.22 ve 5.0 belgeleri onu Google Cloud üzerinde sunulan yönetilen OpenShift olarak anar. |
| "AlmaLinux ve Rocky Linux Red Hat ürünüdür." | Yanlış | Kendi topluluk vakıflarınca yönetilen, RHEL uyumlu topluluk dağıtımlarıdır; Red Hat desteği yoktur (README 5.6.10). |
| "CentOS Stream, RHEL'in ücretsiz kopyasıdır." | Yanlış | CentOS Stream kendini Fedora ile RHEL arasında, RHEL geliştirmesinin hemen önünden giden "orta akış" olarak tanımlar (README 5.1). |

### B.5 Geri bildirim örnekleri

- **Geçit ihlali:** "Haritanızın 'Hesap adımları' bölümünde Red Hat hesap numaranız görünüyor. Bu bölümde yalnızca 'tamamlandı' ve tarih olmalı. Lütfen numarayı silin; dosyayı bir repoya koyduysanız commit geçmişinden de kaldırın. Düzeltince yeniden değerlendireceğim."
- **Upstream çifti:** "RHCOS'un upstream'i olarak Fedora CoreOS yazmışsınız. Ders notu bunun resmî olarak doğrulanmadığını, OKD tarafındaki karşılığın SCOS olduğunu söylüyor (5.1, 5.2). FCOS'u 'aynı teknolojiyi kullanan kardeş sistem' olarak yazarsanız harita doğru olur."
- **Güçlü yan örneği:** "GCP VM'ini 'ücretli' diye ayrıca işaretlemeniz ve her oturum sonunda durdurma adımını haritaya eklemeniz çok iyi; maliyeti kendi öğrenme planınızın parçası yapmışsınız."
