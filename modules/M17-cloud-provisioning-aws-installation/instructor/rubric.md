# M17 — Değerlendirme Ölçütleri

Bu dosya M17'nin yazılı ve uygulamalı teslimlerini değerlendirmek için kullanılır:

- **1.** LAB-17-01: hesap düzeni karşılık tablosu.
- **2.** LAB-17-07 Ek A: "Bu kaynağı kim oluşturdu?" eşleştirmesi.
- **3.** LAB-17-08: imha kontrol listesi ve zaman çizelgesi (**imha rubriği**).
- **4.** LAB-17-09: teşhis notları.
- **5.** LAB-17-10: karşılaştırma matrisi ve senaryolar.
- **6.** Mini proje: "AWS kurulum dosyası" (README 13).
- **7.** LAB-17-02..06 ve LAB-17-11 kanıtları.

Karar çalışmalarında (LAB-17-10, README 12) **tek doğru yanıt yoktur**. Puanlanan şey, seçimin senaryodaki eleme kısıtlarına ve bu modülde doğrulanmış bilgilere dayanmasıdır. Model yanıtlar: `challenge-solutions.md`.

> **Not:** Kursun geçme ölçütü (K-08) henüz karara bağlanmadı. Aşağıdaki eşikler **geçici öneridir**; sahibin kararından sonra güncellenecektir.

> **Not — Bütçe 0:** Onaylı AWS bütçesi olmayan öğrenciler LAB-17-02..08'in ücretli kısımlarını yapmaz. Onların teslimi kayıtlı kanıt (`evidence/`) veya örnek çıktılar üzerinden yapılan analizdir. Rubrikte bu durumlar "Ortamsız" sütunu veya notuyla ayrıca belirtilmiştir. Ortamsız teslim, ortamlı tesliminden düşük puanlanmaz; ölçülen şey anlamadır.

## İçindekiler

0. Bütün teslimler için geçit ölçütleri
1. LAB-17-01 karşılık tablosu
2. LAB-17-07 Ek A — "Bu kaynağı kim oluşturdu?"
3. LAB-17-08 imha kontrol listesi (imha rubriği)
4. LAB-17-09 teşhis notları
5. LAB-17-10 matris ve senaryolar
6. Mini proje — "AWS kurulum dosyası"
7. LAB-17-02..06 ve LAB-17-11 kanıtları
8. Geri bildirim örnekleri

---

## 0. Bütün teslimler için geçit ölçütleri

| Ölçüt | Karşılanmazsa |
|---|---|
| **Sır yok:** AWS erişim anahtarı veya anahtar kimliği; pull secret; `install-config.yaml`'ın gerçek `pullSecret`/`sshKey` değerleri; `auth/kubeconfig`, `kubeadmin` parolası, token; `.openshift_install.log`'un ham hali; log paketi; `ccoctl` özel anahtarı; SSH özel anahtarı; Terraform state dosyası | Teslim değerlendirilmez. Öğrenciye özel bildirin. Bir repoya veya ortak belgeye koyduysa commit geçmişi dahil kaldırmasını isteyin. Anahtar sızdıysa: hemen `Inactive`, yenisini üretme, CloudTrail kontrolü. Pull secret sızdıysa yenileme (M05 5.6.7). Cluster açıksa `kubeadmin` parolası sızdıysa imha edip yeniden kurmayı önerin |
| **Kişisel ve hesap verisi yok:** 12 haneli AWS hesap kimliği, gerçek alan adı, public/özel IP adresleri, e-posta, GCP proje kimliği/numarası. Yer tutucu kullanılır (`************`, `<BASE_DOMAIN>`, `<GENEL_IP>`, `<PROJE_ID>`) | Düzeltilene kadar bekletilir |
| **Fiyat yalnızca kurala uygun:** Repoya giren teslimlerde sayısal fiyat yoktur. Maliyet çalışma sayfası ve mini proje tahmini öğrencinin kendi notunda **tarihli, bölgeli ve kaynak URL'li** durur; teslime yalnızca maskeli/özet halde girer ("oturum başına: X para birimi, tarih, bölge, kaynak") ve eğitmenle paylaşılır, repoya girmez | Kaynaksız veya tarihsiz fiyat: düzeltilene kadar bekletilir |
| **Uydurma çıktı yok:** Kanıt satırlarındaki çıktılar öğrencinin kendi çalıştırmasından veya açıkça belirtilmiş kayıtlı kanıttan gelir. Çalıştırılamayan satırda "çalıştırılamadı: neden" yazar. Örnek çıktı "örnek" diye işaretlenir | İlgili satır "Yetersiz" |
| **Yıkıcı veya güvenliği gevşeten öneri yok:** Kök kullanıcı anahtarı, güvenlik grubunu `0.0.0.0/0`'a açma, "bütçe uyarısı yeter, imha sonra" gibi öneriler | İlgili ölçüt "Yetersiz" + bireysel geri bildirim |

## 1. LAB-17-01 karşılık tablosu

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **GCP kanıtı** | Satırların yarısından azında komut + bulgu | Altı sorunun her birinde en az bir komut çıktısına dayanan bulgu | Her bulguda hangi alandan okunduğu (ör. `scheduling.maxRunDuration`) yazılı |
| 2 | **Eksiklik tespiti** | Eksiklik yazılmamış | Label eksikliği yazılmış | Ayrıca varsayılan SSH/RDP kuralları (varsa) ve IAM politikasındaki fazlalıklar değerlendirilmiş |
| 3 | **AWS karşılığı** | Yanlış eşleme (ör. "GCP güvenlik duvarı = AWS NACL, VPC düzeyi") | Doğru eşleme, T8 ile tutarlı | VPC küresel ↔ bölgesel, güvenlik grubu ↔ arabirim farkları kendi cümleleriyle |
| 4 | **Maskeleme** | Proje kimliği veya e-posta açık | Maskeli | — |

**Geçici geçme eşiği:** 1, 2 ve 4 "Yeterli" veya üstü.

## 2. LAB-17-07 Ek A — "Bu kaynağı kim oluşturdu?"

Bu teslim README 14'teki "bu kaynağı kim oluşturdu" eşleştirmesinin uygulamalı halidir. Doğru eşleme (model) `challenge-solutions.md` LAB-17-07 bölümündedir.

**Puanlama (11 hazır satır):**

| Sütun | Satır başına | Not |
|---|---|---|
| Oluşturan bileşen | 1 puan | Doğru bileşen: installer / Machine API / cloud controller (Ingress Operator'ın Service'i için) / Ingress Operator / Image Registry Operator / EBS CSI / CCO. "OpenShift" veya "AWS" gibi genel yanıtlar puan almaz |
| Cluster'daki karşılığı | 1 puan | Nesne türü ve namespace'i (ör. `Service router-default`, `openshift-ingress`). VPC satırında `—` veya `infrastructure cluster` kabul |
| Silinirse ne olur? | 1 puan | Adım 8'deki düşünce deneyiyle tutarlı, "doğrulanmalı" işareti olan makul bir yanıt yeterli |
| Adet | Puanlanmaz (ortamsız öğrencide boş kalabilir) | Ortamlı öğrencide adetlerin kendi cluster'ından geldiği görülmeli |

| Düzey | Puan (33 üzerinden) | Ek koşul |
|---|---|---|
| Yetersiz | < 20 | veya "worker'ları installer oluşturur" ya da "`*.apps` kaydını installer yazar" yanıtlarından biri var |
| Yeterli | 20–27 | providerSpec kutusu dolu (ortamsızda `install-config` ve README 5.10'dan çıkarım kabul) |
| İyi | ≥ 28 | En az bir boş satır öğrencinin kendi bulduğu bir kaynakla doldurulmuş (ör. mint IAM kullanıcıları, bootstrap'tan kalan S3 nesnesi yok kanıtı, güvenlik grupları, `kube-system/aws-creds`) |

## 3. LAB-17-08 imha kontrol listesi (imha rubriği)

Bu rubrik hem LAB-17-08 hem mini projenin 4. maddesi için kullanılır. **İmha disiplini bu modülün en önemli davranış hedefidir (H6).** Bu yüzden bazı maddeler "kritik"tir: biri eksikse teslim, diğer maddelerden bağımsız olarak "Yetersiz" olur.

| # | Madde | Kritik mi? | Kanıt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|---|---|
| 1 | `metadata.json` imhadan **önce** ayrı dizine kopyalandı | **Evet** | Komut + `infraID`, `clusterID` (maskeli değil; bunlar sır değildir ama hesap kimliği içermez) | Yok veya imhadan sonra | Var | Kopyanın neden gerektiği bir cümleyle açıklanmış |
| 2 | Kullanıcı `LoadBalancer` Service'leri ve PVC'leri imhadan önce kontrol edildi | Hayır | `oc get svc -A --field-selector …`, `oc get pvc -A` | Yok | Var | Bulunan kaynakların neden yetim kalabileceği açıklanmış |
| 3 | Ön tarama (`scan-before.txt`, çıkış kodu `1`) | Hayır | Maskeli çıktı özeti | Yok | Var | Ön taramada görülen kaynak türleri Ek A ile eşlenmiş |
| 4 | `destroy cluster` aynı program ve aynı dizinle; `Uninstallation complete!` | **Evet** | Zaman çizelgesi (`destroy-start`, `destroy-end`) + son satır | Yok, yarım veya farklı dizin/sürüm | Var | Hata olduysa yeniden çalıştırma ve nedeni kayıtlı |
| 5 | Son tarama `0 leftover item(s), 0 failed query(ies)`, çıkış kodu `0` | **Evet** | `scan-after.txt` özeti | Yok veya `failed query` > 0 iken "temiz" denmiş | Var | Kalıntı çıktıysa karar tablosuyla (LAB-17-08 Adım 4) ele alınmış, elle silinenin sahipliği etiketle gösterilmiş |
| 6 | (STS varyantı) `ccoctl aws delete` | **Evet (STS'de)** | Komut ve sonuç | STS kullanılmış ama yok | Var | OIDC sağlayıcısı, bucket ve rollerin yokluğu ayrıca sorgulanmış |
| 7 | DNS: public zone'da yalnızca `NS` + `SOA`; private zone yok; tutma/silme kararı gerekçeli | Hayır | Sorgu çıktısı | Cluster kaydı kalmış veya karar yok | Var | Karar maliyet kuralıyla (12 saat, aylık ücret) gerekçelendirilmiş; tutar yazılmadan |
| 8 | IAM sorguları boş (`PREFIX20` dahil) | Hayır | Sorgu çıktısı | Yok | Var | Betiğin 20 karakter kör noktası fark edilmiş (Challenge 2) |
| 9 | Sıfır sayım: instance, EBS, EIP, NAT, ELB/ELBv2, cluster bucket'ı | **Evet** | `count` çıktıları | Yok veya sıfır olmayan değer açıklamasız | Hepsi `0` veya sıfır olmayan değerin kursa ait olmadığı kanıtlı | Sayım ile etiket taramasının neden ikisinin de gerektiği açıklanmış |
| 10 | Kurulum anahtarı `Inactive` (son AWS komutu) | **Evet** | `get-caller-identity` hatası (maskeli) veya Console ekran açıklaması | Yok veya taramadan önce yapılmış ve tarama yarım kalmış | Var | — |
| 11 | Ertesi gün fatura kontrolü | Hayır | Tarih + "artan kalem yok / var: …" (tutar repoya yazılmadan) | Yok | Var | Tahminle gerçekleşen arasındaki fark süre ve kaynak adedi üzerinden yorumlanmış (Challenge 4) |
| 12 | Zaman çizelgesi ve açık kalma süresi | Hayır | `aws-timeline.txt` satırları | Yok | `start`, `installed`, `destroy-start`, `destroy-end` var | Süre hesabı onay kaydındaki süreyle karşılaştırılmış |

**Geçici geçme eşiği:** Bütün kritik maddeler "Yeterli" veya üstü **ve** kritik olmayan maddelerin en az 4'ü "Yeterli" veya üstü.

**Ortamsız öğrenci:** Aynı listeyi bir **zaman çizelgesi alıştırması** olarak teslim eder:

- her madde için hangi komutun çalıştırılacağı;
- beklenen çıktı ve neden o sırada yapıldığı;
- "kritik" maddelerin her biri için "atlanırsa ne olur?".

Puanlama aynı tablo üzerinden yapılır; "Kanıt" sütunu yerine "gerekçe" aranır.

**Sözlü kontrol (sınıf sonunda, 2 dk):** Öğrenci şu üç soruya doğru yanıt verirse imha disiplini "Yeterli" kabul edilir:

1. "`metadata.json`'ı neden kopyaladık?"
2. "`destroy` başarılıysa neden tarama yapıyoruz?"
3. "Anahtarı neden en son kapatıyoruz?"

## 4. LAB-17-09 teşhis notları

Her kart notu ayrı puanlanır. Şablon: lab "Teşhis notu şablonu" (7 satır).

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Aşama (D/A/B/K)** | Yanlış aşama (ör. Kart 5'e "D") | Doğru aşama | Doğru aşama + logdaki hangi satırın bunu kanıtladığı (asset adı, bekleme satırı) |
| 2 | **Kalan ücretli kaynak** | Soru yanıtlanmamış veya Kart 4/5'te "yok" denmiş | Doğru (D: yok; A/B/K: var, `metadata.json` durumu) | Kalan kaynak türleri listelenmiş (NAT, EIP, NLB, instance, EBS…) |
| 3 | **Kök neden** | Belirti kök neden diye yazılmış (ör. "installer hata verdi") | Doğru kök neden | Kök neden salt okunur bir sorguyla kanıtlanmış (komut yazılı) |
| 4 | **Düzeltme** | Güvenliği gevşeten veya yanlış düzeltme (ör. Kart 3'te kök kullanıcı anahtarı; Kart 2'de private zone'u "public yap" diye değiştirmeye çalışmak — AWS'de zone türü değiştirilemez, yeni public zone gerekir; bkz. çözüm) | Doğru düzeltme | İki alternatif ve hangisinin neden tercih edildiği |
| 5 | **Temizlik** | A/B/K kartında `destroy` yok; Kart 4'te yalnızca DNS kaydı silinmiş | `destroy` (veya dizin yoksa etiketle tarama + elle silme) + tarama | Temizlik sırası bağımlılıklara göre doğru (Kart 4) |
| 6 | **Önleme** | Yok | Bir ön kontrol (ör. `aws-preflight.sh`) | Ön kontrolün hangi bölümünün bu hatayı yakalayacağı yazılmış |

**Geçici geçme eşiği:** Her kartta 1, 2 ve 3 "Yeterli" veya üstü. Ölçüt 2'de "Yetersiz" (para harcayan kaynağı fark etmemek) tek başına bireysel geri bildirim gerektirir.

**Grup sunumu (1 dk):** "Aşama + kaynak kaldı mı + kök neden" üçlüsü doğruysa "Yeterli". Sınıftan gelen "bunu hangi ön kontrol yakalardı?" sorusuna yanıt verirse "İyi".

## 5. LAB-17-10 matris ve senaryolar

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Matris doluluğu** | Hücrelerin dörtte birinden fazlası boş | Bütün hücreler dolu | Her hücrede kısa kaynak notu |
| 2 | **Teknik doğruluk** | Şu yanlışlardan biri var: "private = internetsiz", "private cluster installer VPC'siyle kurulur", "STS ayrı bir kurulum yöntemi", "UPI'da worker'ları Machine API getirir", "ROSA `openshift-install` ile kurulur", "standart (sanal) EC2'de iç içe sanallaştırma OpenShift Virtualization için destekli bir yol" (not: AWS bazı sanal instance'larda iç içe sanallaştırma sunar; yanlış olan, bunu Red Hat'in belgelediği/desteklediği yol gibi önermektir. "EC2 sanallaştırma uzantısı vermez" ifadesi de güncel değildir ama tek başına puan kırdırmaz) | Yanlış yok | STS sütununda yalnızca değişen hücreler + `ccoctl aws delete`; bare metal sütununda "plan düzeyi" notu |
| 3 | **Senaryo A** | Uzun ömürlü anahtar yasağı veya internete kapalılık kısıtından biri ihlal edilmiş | Mevcut VPC + private + STS (veya gerekçeli eşdeğeri) | Kurulum anında installer'ın yine bir kimlik istediği ve bunun nasıl yönetileceği (geçici etkinleştirme, ayrı kurulum hesabı) tartışılmış; installer'ın VPC'ye erişen bir yerden çalıştırılması belirtilmiş |
| 4 | **Senaryo B** | İşletim deneyimi olmayan ekibe gerekçesiz self-managed IPI | ROSA, gerekçeli | Self-managed IPI'nin hangi koşulda yine de seçilebileceği ve ROSA'nın riski (özelleştirme sınırları, faturalama modeli) yazılmış |
| 5 | **Senaryo C** | Standart (sanal) EC2 instance'larında iç içe sanallaştırma **destekli bir yol** olarak önerilmiş | IPI + `*.metal` worker havuzu (plan düzeyi) ve bütçe onayı | Bütçe süreci için aşamalı plan (önce standart cluster + container, metal havuz onaydan sonra) ve AWS bare metal'in "plan düzeyi" olduğu belirtilmiş |
| 6 | **GCP kontrol listesi** | Boş | Dolu, "Durum" sütunu işaretli | Farklar (proje ↔ hesap, hizmet hesabı, API'ler) ayrıca vurgulanmış |
| 7 | **Fiyat kuralı** | Fiyat yazılmış | Fiyat yok; "fatura kimden gelir / ek kalem" düzeyi | — |

**Geçici geçme eşiği:** 2, 3 ve 7 "Yeterli" veya üstü; diğerlerinin en az ikisi "Yeterli" veya üstü.

## 6. Mini proje — "AWS kurulum dosyası"

README 13'teki dört teslim. Her biri ayrı puanlanır.

| # | Teslim | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Onaylı maliyet tahmini** (`cost-worksheet.md`) | Tarih, bölge veya kaynak URL'si eksik; tek sayı; onaylayan yok | Pricing Calculator tahmini: tarih, bölge, planlanan saat; "oturum başına" ve "unutulursa günlük" iki sayı; onaylayanın adı ve tarihi. Repoya giden kopyada tutar yok | "Durdurunca durmayan" kalemler ayrı satırlarda; ölçekleme (LAB-17-07) ve STS gibi ek kalemler ayrı; tahmin ile ertesi gün faturası karşılaştırılmış |
| 2 | **Kota raporu** (`quota-checklist.md`) | Gereken değerler hesaplanmamış | Seçilen bölge ve varyant için vCPU, EIP, VPC, NAT, IGW: gereken / mevcut / boş | vCPU hesabı instance tiplerinden adım adım (bootstrap dahil); AZ sayısının EIP'ye etkisi; gerekiyorsa artış talebi kaydı |
| 3 | **Özelleştirilmiş `install-config.yaml` (sırsız)** | `pullSecret`/`sshKey` gerçek değer içeriyor (**geçit**); veya `type` alanı yok; veya `userTags` yok | Varyant seçilmiş; yer tutucular yerinde; her değişiklik için İngilizce yorum satırı gerekçesi | Seçim kota raporu ve maliyet tahminiyle tutarlı; `credentialsMode` kararı gerekçeli; `create manifests` ile (veya statik olarak) denetlendiği yazılı |
| 4 | **Kurulum ve imha kaydı** | Kayıt yok | Zaman çizelgesi, maskeli temiz tarama, ertesi gün fatura notu (bölüm 3 rubriği: kritik maddeler) | Kurulum sırasında gözlenen olaylar (bootstrap süresi, worker'ların gelişi) ve beklenmeyen bir durumun teşhisi |
| 4' | **Ortamsız alternatif:** kayıtlı kanıt analizi | Analiz yok veya kanıtla çelişiyor | "Bootstrap ne zaman bitti, kaynaklar hangi sırayla oluştu, imha sonrası ne kaldı?" sorularının kanıta dayalı yanıtı | Kanıttaki eksik bir kontrolü (ör. ertesi gün fatura) fark edip önermiş |

**Geçici geçme eşiği:** 4 teslimin hepsi "Yeterli" veya üstü. Teslim 3'teki sır içeren dosya **geçit** ihlalidir (bölüm 0).

**Model yanıt özeti:** `challenge-solutions.md` bölüm 2 (README 13).

## 7. LAB-17-02..06 ve LAB-17-11 kanıtları

| Teslim | Yeterli | İyi | Ortamsız |
|---|---|---|---|
| LAB-17-02 | Maskeli `get-caller-identity` (`user/ocp-installer`), MFA ve kök anahtarı yokluğu beyanı, bütçe uyarısının varlığı | Challenge 1 tablosu (`simulate-principal-policy`) | A bölümü: AWS CLI sürümü, kavram soruları |
| LAB-17-03 | `dig +short NS` (dört `awsdns` sunucusu), `dig +trace` özeti; alan adı maskeli | Delegasyon kopukluğunun nasıl görüneceği açıklanmış | Eğitmenin alan adı üzerinde `dig` okuması |
| LAB-17-04 | Doldurulmuş çalışma sayfası ve kota listesi (bölüm 6 madde 1–2 ile aynı) | — | Pricing Calculator ile tahmin (tutar repoya girmeden) |
| LAB-17-05 | Yer tutucu doldurma, yedek (`600`), `explain` çıktıları; (ortamlıysa) `create manifests` sonrası dosya listesi | Manifest dosya adlarının README 5.10 ile eşlenmesi | Elle yazım + statik kontrol |
| LAB-17-06 | Zaman çizelgesi, `oc get clusterversion/nodes/co` özeti; parola yok | Kurulum aşamalarının log satırlarıyla eşlenmesi | Kayıtlı kanıt veya Faz F okuması |
| LAB-17-11 | `terraform version`, `sha256sum` `OK`, Bölüm 2 plan özeti (`1 to add`), `--syntax-check` temiz, `--check --diff` `changed=1`, `assert` hatası, Bölüm 5 tablosu | Challenge 1 ve 4'ün gerekçeli yanıtı | Aynı (AWS gerekmez) |

## 8. Geri bildirim örnekleri

- **İyi:** "Kart 4'te ilk sorunuz 'AWS'de ne kaldı?' olmuş ve DNS kaydından önce NAT gateway'leri, EIP'leri ve yük dengeleyicileri listelemişsiniz. Tam istediğimiz refleks bu."
- **İyi:** "Ek A'da mint IAM kullanıcılarını kendiniz bulup 'oluşturan: CCO' diye eklemeniz, imhadan sonra IAM sorgusunu neden yaptığımızı anladığınızı gösteriyor."
- **Geliştirilecek:** "İmha kontrol listenizde anahtarı taramadan önce kapatmışsınız. Bu yüzden tarama `failed query` verdi ve 'temiz' sonucu geçersiz. Anahtar her zaman son komuttur."
- **Geliştirilecek:** "Senaryo A'da ROSA seçmişsiniz ama senaryo 'platform ekibi kendi işletmek istiyor' diyor. Eleme kısıtını tekrar okuyun."
- **Geliştirilecek:** "Maliyet çalışma sayfanızda fiyat var ama tarih ve kaynak URL'si yok. Fiyat bölgeye ve zamana göre değişir. Tarih, bölge ve URL olmadan tahmin denetlenemez."
- **Geçit:** "Teslim ettiğiniz `install-config.yaml`'da gerçek pull secret var. Dosyayı düzeltin, pull secret'ınızı yenileyin (M05 5.6.7). Bir repoya yüklediyseniz commit geçmişinden de kaldırın. Düzelttiğinizde değerlendireceğim."
- **Geçit:** "Ekran görüntünüzde 12 haneli hesap kimliğiniz görünüyor. Görüntüyü maskeleyip yeniden gönderin."
