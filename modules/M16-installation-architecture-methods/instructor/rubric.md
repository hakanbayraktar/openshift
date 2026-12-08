# M16 — Değerlendirme Ölçütleri

Bu dosya M16'nın dört yazılı teslimini değerlendirmek için kullanılır:

- **1.** LAB-16-01: karar matrisi ve ADR (her öğrenci veya grup, en az Senaryo 2).
- **2.** Mini proje PRJ-03 adım 1: Ege Sağlık Grubu (README 13).
- **3.** LAB-16-03..05 kanıtları: `standard.md`, LAB-16-04 çalışma sayfası, LAB-16-05 kanıt tablosu.
- **4.** LAB-16-06 teşhis notları.

Karar çalışmalarında **tek doğru yanıt yoktur**. Puanlanan şey seçimin kendisi değil; seçimin senaryodaki kısıtlara ve bu modülde doğrulanmış bilgilere dayanmasıdır. Model yanıtlar: `challenge-solutions.md`.

> **Not:** Kursun geçme ölçütü (K-08) henüz karara bağlanmadı. Aşağıdaki eşikler **geçici öneridir**; sahibin kararından sonra güncellenecektir.

## İçindekiler

0. Bütün teslimler için geçit ölçütleri
1. LAB-16-01 karar matrisi ve ADR
2. Mini proje PRJ-03 adım 1
3. LAB-16-03..05 kanıtları
4. LAB-16-06 teşhis notları
5. Geri bildirim örnekleri

---

## 0. Bütün teslimler için geçit ölçütleri

| Ölçüt | Karşılanmazsa |
|---|---|
| **Sır yok:** pull secret içeriği, `kubeadmin`/`developer` parolası, token, kubeconfig içeriği, `~/.crc/machines/crc/` dosyalarının içeriği, `.openshift_install_state.json` veya `auth/` içeriği, Ignition dosyası, SSH özel anahtarı | Teslim değerlendirilmez. Öğrenciye özel bildirin; bir repoya veya ortak belgeye koyduysa commit geçmişi dahil kaldırmasını isteyin. Pull secret sızmışsa yenileme süreci (M05 5.6.7). Cluster parolası sızmışsa OpenShift Local için `crc delete` + yeniden oluşturma önerin |
| **Fiyat yok:** sayısal ücret, saatlik/aylık bedel. "Ücretli kaynak", "abonelik gerekir", "maliyet modeli farklı" düzeyinde kalınır | Düzeltilene kadar bekletilir |
| **Kişisel veri yok:** GCP proje kimliği, harici IP, kullanıcı adı, e-posta. Yer tutucu kullanılır (`<PROJE_ID>`, `<GENEL_IP>`) | Düzeltilene kadar bekletilir |
| **Uydurma çıktı yok:** Kanıt tablolarında yer alan çıktılar öğrencinin kendi çalıştırmasından gelir; çalıştıramadığı satıra "çalıştırılamadı: neden" yazar | İlgili satır "Yetersiz" |

## 1. LAB-16-01 karar matrisi ve ADR

Her senaryo ayrı değerlendirilir; Senaryo 2 zorunludur, 1 ve 3 sınıf süresine göre.

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Kısıtların çıkarılması** | Kısıtlar yazılmamış veya senaryoda olmayan kısıtlar eklenmiş | Senaryodaki kısıtların çoğu listelenmiş | Bütün kısıtlar listelenmiş; eleme ölçütü olanlar (ör. "internet hiçbir zaman yok", "destekli yapılandırma şart") ayrıca işaretlenmiş |
| 2 | **Eleme** | Elenmesi gereken bir seçenek seçilmiş (ör. Senaryo 2'de Assisted SaaS) | Eleme doğru ama gerekçesiz | Her elenen seçenek için hangi kısıtla elendiği yazılmış |
| 3 | **Matris** | Ağırlık yok veya ölçütler kısıtlarla ilgisiz | Ağırlıklı en az 4 ölçüt; puanlar tutarlı | Ağırlıkların neden öyle seçildiği bir cümleyle açıklanmış; sonuç ile karar uyumlu |
| 4 | **Yöntem + topoloji kararı** | Yalnızca yöntem veya yalnızca topoloji | İkisi de var, kısıtlarla tutarlı | Ek bileşenler de yazılmış (mirror registry, VIP veya LB, DNS kayıtları) |
| 5 | **ADR yapısı** | Bağlam / karar / sonuçlar / alternatifler başlıklarından biri eksik | Dört başlık var | Ek olarak "kabul edilen riskler" ve "yeniden açma koşulu" var |
| 6 | **Teknik doğruluk** | Yanlış bilgi (ör. "bare metal IPI'de DNS gerekmez", "OpenShift Local üretime uygun") | Bilgiler README/mimari dosyasıyla tutarlı | Doğrulanmamış bilgiye dayanılan yer "doğrulanmalı" diye işaretlenmiş |
| 7 | **Kapsam disiplini** | ADR adım adım kurulum kılavuzuna dönüşmüş | ADR "ne ve neden" düzeyinde | Uygulama ayrıntıları ilgili modüle (M17/M18) yönlendirilmiş |

**Geçici geçme eşiği:** 7 ölçütün en az 5'i "Yeterli" veya üstü; 2 ve 6 numaralı ölçütler "Yetersiz" olamaz.

**Grup sunumu (2 dk):** Kararı, bir eleme gerekçesini ve bir kabul edilen riski söyleyebiliyorlarsa sunum "Yeterli". Sınıftan gelen bir "ya şu kısıt değişirse?" sorusuna ADR'deki yeniden açma koşuluyla yanıt verebiliyorlarsa "İyi".

## 2. Mini proje PRJ-03 adım 1 (Ege Sağlık Grubu)

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Karar matrisi** | 4'ten az seçenek veya 5'ten az ölçüt | ≥4 seçenek, ≥5 ağırlıklı ölçüt | Yasal kısıt (veri kurum dışına çıkamaz) eleme ölçütü olarak ele alınmış; AWS yalnız merkez ofis uygulaması için ayrıca değerlendirilmiş |
| 2 | **ADR** | Reddedilen seçenek veya kabul edilen risk yok | En az bir reddedilen seçenek ve bir risk | "Yönetilen hizmet aboneliği bütçesi yok" kısıtının ROSA'yı nasıl etkilediği; güncelleme penceresinin bağlantısız/vekil kararına etkisi |
| 3 | **Topoloji taslağı** | Makine listesi veya DNS listesi eksik | Makine listesi (rol, sayı, asgari kaynak T2'den), DNS kayıtları, LB/VIP kararı | Port matrisi (6443/22623/443/80) ve PTR'ler; iki hastane için aynı kalıbın nasıl tekrarlanacağı |
| 4 | **Birinci gün kararları** | Liste yok veya yanlış kalem (ör. "uygulama sayısı") | Cluster adı/alan adı, ağ aralıkları, topoloji, platform | Her kalem için "neden şimdi" notu; kurum ağıyla çakışma kontrolü |
| 5 | **Kaynak disiplini** | Kaynaksız sürüm/kaynak bilgisi | Bilgiler modüle dayanıyor | Doğrulanmamış her şey "doğrulanmalı" diye işaretli |

**Geçici geçme eşiği:** 5 ölçütün en az 4'ü "Yeterli" veya üstü.

**Model yanıt özeti:**

- **Hastaneler:** Agent-based Installer, bare metal, 3 control plane + N worker.
- **Bağlantı:** Mirror registry. Güncelleme penceresi vekil üzerinden mirror'ı doldurmak için kullanılır.
- **Merkez ofis randevu uygulaması:** Hasta verisi işlemiyorsa AWS'de IPI. Ekip küçük ama abonelik bütçesi yoksa ROSA elenir veya "bütçe onayı gerekir" diye işaretlenir.
- **Hasta verisi dokunuyorsa:** Yasal kısıt AWS'yi eler.

## 3. LAB-16-03..05 kanıtları

| Teslim | Yeterli | İyi |
|---|---|---|
| `standard.md` (LAB-16-03) | Host gereksinim tablosu, `crc config` ayarları ve gerekçeleri, ön kontrol eşleme tablosu, başarı ölçütleri | Challenge 3: yeni bir geliştiricinin tek başına kurabileceği belge; sır kuralları ve geçiş prosedürü dahil |
| Çalışma sayfası (LAB-16-04) | Beş veri bölümü ve 6. gözlem/soru bölümü doldurulmuş; sır içeren dosyalar "içerik okunmadı" diye işaretli | `dig` ↔ `getent` farkı ve `/readyz`'nin LB sağlık kontrolüyle ilişkisi kendi cümleleriyle açıklanmış |
| Kanıt tablosu (LAB-16-05) | 10 satırın en az 8'inde komut + gözlenen sonuç | Her satırda "gerçek cluster'da nasıl olurdu" sütunu dolu; quorum hesabı doğru |

## 4. LAB-16-06 teşhis notları

Her senaryo notu ayrı puanlanır (Senaryo 1a, 2, 3, 4 uygulamalı; 1b, 5, 6 kâğıt). Şablon: lab "Senaryo" bölümü.

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Belirti** | Yorumlanmış ("DNS bozuk") | Birebir ileti | Birebir ileti + hangi komutla alındığı |
| 2 | **Katman sırası** | Doğrudan bir çözüm denenmiş (ör. ilk adım `crc delete`) | Host → servisler → libvirt → ad → cluster sırası izlenmiş | Her katmanda "sağlıklı" referansla (LAB-16-04 çalışma sayfası) karşılaştırma |
| 3 | **Kök neden** | Belirti kök neden diye yazılmış | Doğru kök neden | Kök neden kanıtla (komut çıktısıyla) gösterilmiş; Senaryo 5'te "before" ↔ "after" farkı açık |
| 4 | **Çözüm ve doğrulama** | Yıkıcı veya güvenlik kontrolünü kapatan çözüm (SELinux/firewall kapatma, saat elle değiştirme, gereksiz `crc delete`) | Doğru ve en az yıkıcı çözüm; doğrulama komutu | Alternatif çözüm ve neden tercih edilmediği |
| 5 | **Önleme** | Yok | Bir önleme kuralı | Önleme, standart belgesine (LAB-16-03) eklenmiş |
| 6 | **Gerçek cluster karşılığı** | Yok veya yanlış | Doğru bir karşılık | M18'deki ilgili adım veya kayıtla bağlanmış (ör. `api-int`, NTP, CSR) |

**Geçici geçme eşiği:** Uygulamalı senaryoların her birinde 2, 3 ve 4 numaralı ölçütler "Yeterli" veya üstü; kâğıt senaryolarında 3 numaralı ölçüt "Yeterli" veya üstü. Ölçüt 4'te "Yetersiz" (yıkıcı/güvenliği kapatan çözüm) tek başına bireysel geri bildirim gerektirir.

## 5. Geri bildirim örnekleri

- **İyi:** "Senaryo 2'de Assisted'ı 'internet hiçbir zaman yok' kısıtıyla elemeniz ve bunu matriste ağırlık değil eleme olarak göstermeniz tam istediğimiz şey."
- **Geliştirilecek:** "ADR'nin 'Karar' bölümü bir kurulum kılavuzuna dönüşmüş. Komutları M18'e bırakın; burada yalnızca neyi ve neden seçtiğinizi yazın."
- **Geliştirilecek:** "Senaryo 3'te önce `crc delete` denemişsiniz. Sorun çözüldü ama kök nedeni bilmiyorsunuz ve instance'ı kaybettiniz. Katman sırasını izleyip `ss` ve `systemctl --user status` ile başlamalıydınız."
- **Geçit:** "Teslimde `kubeadmin` parolası görünüyor. Dosyayı düzeltin; parolayı bir yere yüklediyseniz cluster'ı yeniden oluşturmayı düşünün. Tesliminizi düzelttiğinizde değerlendireceğim."
