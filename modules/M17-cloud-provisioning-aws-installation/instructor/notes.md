# M17 — Eğitmen Notları

Bu dosya, M17'yi (Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum) sınıfta anlatacak eğitmen içindir. İçinde şunlar var: bölüm bölüm zaman planı, demo özeti, vurgulanacak noktalar, sınıf soruları, sık öğrenci hataları ve nasıl ele alınacakları, ders öncesi ortam ve **maliyet kapısı**, ders sonrası **imha ve maliyet kapanışı**, ortamı olmayan sınıfın gerçekliği ve plan–README–slayt–lab eşlemesi. Öğrencilere dağıtılmaz.

> **Not — Durum:** Modül `DOCUMENTED`. Hiçbir lab henüz gerçek bir AWS hesabında çalıştırılmadı. Kursun onaylı bulut bütçesi **0**'dır; bu yüzden LAB-17-02..08'in ücretli kısımları `BLOCKED` durumundadır. Aşağıdaki süreler tahmindir. Kurulum ve imha süreleri **ölçülmedi**; sahibin `field-notes.md` ölçümleriyle güncellenecektir. Bilgiler 2026-12-08 tarihinde doğrulandı. Her sınıftan önceki hafta bölüm 6.1'deki yeniden doğrulama listesini uygulayın.
>
> **Son doğrulama tarihi (eğitmen doldurur):** `2026-12-08` (ilk yazım) · sonraki: ____

> **Uyarı — Bu modülün tek ücretli kısmı sizin elinizdedir:** Sınıfta AWS kaynağı oluşturan tek kişi eğitmendir (varsayılan düzen, bölüm 8). Onaylı bir bütçe ve yazılı onay kaydı (`environments/ENV-10-aws-bare-metal/aws-ipi.md` Faz 0) yoksa hiçbir ücretli demo yapılmaz. O durumda bölüm 8'deki "bütçe 0 günü" planını uygulayın. Bu dosya hiçbir fiyat vermez.

## İçindekiler

1. Bölüm bazında zaman planı
2. Demo özeti
3. Vurgulanacak noktalar
4. Sınıfa sorulacak sorular
5. Sık yapılan öğrenci hataları ve ele alınışı
6. Ders öncesi ortam hazırlığı ve maliyet kapısı
7. Ders sonrası sıfırlama: imha ve maliyet kapanışı
8. Ortamı olmayan öğrenci, bütçe 0 günü ve sınıf gerçekliği
9. Ek: Plan – README – slayt – lab eşlemesi

---

## 1. Bölüm bazında zaman planı

Modül planı teori 5 saat + lab 8 saat öngörür. README'deki lab süreleri toplamı 535 dakikadır (45 + 45 + 30 + 45 + 60 + 90 + 45 + 45 + 45 + 45 + 40). Bunun yaklaşık 135 dakikası kurulum ve imha beklemesidir; bu beklemelere S5–S6 ve S8–S9 anlatımı yerleştirilir.

Önerilen düzen **iki yoğun gündür**:

- **1. gün — Hesap ve hazırlık:** S1–S4 ile LAB-17-01..05. Cluster yoktur. Ücretli tek kaynak, eğitmenin Route 53 zone'udur (önceden oluşturulmuş olması önerilir, 6.3).
- **2. gün — Kurulum, tur, imha, karşılaştırma:** S5–S10 ile LAB-17-06..11. Cluster yalnızca bu günün ilk yarısında açıktır.

İki günlük süre sıkıştırılmıştır. Daha rahat bir tempo için bu bölümün sonundaki **üç günlük alternatife** bakın.

### 1. gün — Hesap ve hazırlık (~7 sa, öğle arası ve iki mola dahil)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 15 dk | Açılış: M16 haritasının bulut karşılığı; **maliyet kapısı** (kim ne yapacak, kimin bütçesi var); sınıf düzeni (eğitmen tek cluster kurar) | S1 başı | Sınıfa sorun: "Bir bulut hesabını kurulumdan önce düzenlerken hangi altı soruyu sorarsınız?" Yanıtları tahtaya yazın. README 5.1'deki altı soruyla gün sonunda karşılaştırın. |
| 0:15 | 25 dk | 5.1 sorumluluk modeli ve hesap düzeni; kursun GCP düzeni bir vaka | S1 | Paylaşılan sorumluluk tablosunu okuyun. **Atlanamaz:** "Fatura ve kaynak temizliği sizin sorumluluğunuzdur" satırı. |
| 0:40 | 45 dk | `LAB-17-01` | S1 | Adım 4'ü yansıtarak birlikte yapın; "Bu VM'de eksik olan ne?" sorusunu sorun (yanıt: label yok). Öğrencilerin projesi yoksa eğitmen yalnızca `roles/viewer` verir (lab Eğitmen Notu). |
| 1:25 | 10 dk | Mola | | |
| 1:35 | 25 dk | 5.2 AWS yapı taşları; 5.3 kimlik; 5.4 DNS ve delegasyon | S2 | 5.2 tablosunun sağ sütunu = M18'de elle kurulacak her şey. 5.3'teki "çelişki" notunu tartışın (uzun ömürlü anahtar). D: NS ağacını tahtaya çizin. |
| 2:00 | 10 dk | **Demo A** — Hesap kimliği ve DNS (salt okunur) | S2 | `demo-script.md` Demo A. Hesap kimliğini ekranda maskeleyin. |
| 2:10 | 45 dk | `LAB-17-02` (A bölümü öğrencide; B bölümü eğitmen ekranında) | S2 | **Gizli anahtar ekrana gelmeden önce paylaşımı durdurun** (lab Adım 6.5 ve 7). Öğrencilere eğitmen hesabında kullanıcı veya anahtar verilmez. |
| 2:55 | 15 dk | `LAB-17-03` — zone ve delegasyon (eğitmen ekranında) | S2 | Zone önceden oluşturulmuşsa (önerilen) `dig +short NS` ve `dig +trace` ile okuma yapılır. Canlı oluşturulacaksa yayılmayı S3 sırasında bekleyin. |
| 3:10 | 20 dk | 5.5 kota ve maliyet (fiyatsız harita) | S3 | Delegasyon yayılırken. **Atlanamaz:** "Durdurunca durur mu?" sütunu; EIP sınırı bölge başına 5 ve `us-east-1` notu; "bütçe uyarısı fren değildir". |
| 3:30 | 15 dk | `LAB-17-03` — `dig` ile doğrulama, tutma/silme kararı | S2–S3 | 12 saat kuralını ve aylık zone ücretinin bölünmediğini hatırlatın (README 5.4 uyarısı). Tutar söylemeyin. |
| 3:45 | 45 dk | Öğle arası | | |
| 4:30 | 45 dk | `LAB-17-04` | S3 | Çalışma sayfası öğrencide; `aws-preflight.sh` eğitmen ekranında (salt okunur). Öğrenciler kendi hesap kimliklerini değil, Pricing Calculator ekranını paylaşsın. 28 / 20 vCPU hesabını tahtada yapın. |
| 5:15 | 10 dk | Mola | | |
| 5:25 | 25 dk | 5.6 IPI mimarisi; 5.7 `install-config.yaml` | S4 | D5'i yansıtın. Instance tipi çelişkisini (belge ↔ installer kaynak kodu) söyleyin: "Bu yüzden `type` alanını hep açıkça yazıyoruz." |
| 5:50 | 60 dk | `LAB-17-05` | S4 | Çevrimdışı kısım herkeste. `create manifests` kısmı AWS kimliği ister; eğitmen ekranında gösterin. **Atlanamaz:** yedeği önce almak (installer dosyayı tüketir). |
| 6:50 | 10 dk | Kapanış: ertesi günün kapısı (F.0); mini proje tanıtımı; quiz'in ilk yarısı | S4 sonu | Ertesi gün kurulumun ilk 15 dakikada başlayacağını söyleyin. Gün içinde açılan her şey bölüm 7'deki "1. gün sonu" listesiyle kapatılır. |

Dağılım: teori + demo 105 dk, lab 225 dk (LAB-17-03 bölünmüş), mola ve öğle 65 dk, açılış/kapanış 25 dk (toplam 420 dk).

### 2. gün — Kurulum, tur, imha, karşılaştırma (~7 sa 45 dk, öğle arası ve iki mola dahil)

Bu günün düzeni maliyete göre kurulmuştur: **cluster öğle arasından önce imha edilmeye başlanır.** İmha öğle arasında sürer. Böylece kurulumun başlamasından imhanın başlamasına kadar yaklaşık 3 saat geçer; imha süresi buna eklenir (tahmin; kurulum ve imha süreleri ölçülmedi). Onay kaydına bu süreyi ve bir tampon yazın.

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 15 dk | Açılış; **F.0 kapısı** eğitmen ekranında (6.4 listesi) | S5 başı | Kapıdan biri geçmezse kurulum başlamaz. Bölüm 8'deki bütçe 0 planına geçin. |
| 0:15 | 15 dk | `LAB-17-06` — dizin, yedek, `tmux`, `create cluster` başlatma (**Demo B** başlar) | S5 | Kurulum en geç 0:30'da başlamış olmalı. Kurulum dizinini ve `--log-level` seçimini sesli söyleyin. |
| 0:30 | 20 dk | 5.8 kurulum akışı | S5 (B: `create cluster`) | Arada terminale ve AWS Console'a dönün: VPC, subnet'ler, NAT gateway'ler, bootstrap ve control plane instance'ları sırayla görünür. "Started local control plane with envtest" satırını gösterin. |
| 0:50 | 20 dk | 5.9 kimlik bilgisi kipleri; 5.10 Machine API'ye ilk bakış | S6 (B) | D7/T7. Mint kipinde `kube-system/aws-creds` secret'ının ne anlama geldiğini söyleyin ("bunu okuyan, AWS hesabında yönetici olur"). |
| 1:10 | 10 dk | Mola | | Kurulum sürüyor. Eğitmen terminali kontrol eder. |
| 1:20 | 30 dk | `LAB-17-06` devam: `bootstrap-complete`, bootstrap'ın silinmesi, `Install complete!`, erişim doğrulama | S5–S6 | **`kubeadmin` parolasını ve kurulumun son satırlarını ekranda göstermeyin.** Kurulum `--skip-password-print` ile başladıysa parola basılmaz; `wait-for install-complete` ile bitiyorsa basılır. Paylaşımı durdurup bekleyin, sonra `oc whoami` ile devam edin. Kurulum uzarsa bu bölümün sonundaki "Kurulum uzarsa" listesine geçin. |
| 1:50 | 15 dk | 5.11 bulut kaynağı ↔ cluster nesnesi | S7 | "Kim oluşturdu?" tablosunu yansıtın. Öğrenciler Ek A'yı (LAB-17-07) boş haliyle önlerine alsın. |
| 2:05 | 45 dk | `LAB-17-07` (**Demo C**) | S7 | Ek A'yı öğrencilerle birlikte doldurun. Ölçekleme (Adım 7) ek ücretlidir. Onay kaydında yer alıyorsa en sona bırakın ve geri indirmeyi sesli doğrulayın. |
| 2:50 | 20 dk | 5.12 imha disiplini; 5.13 kurulum teşhisi | S8 | D8. **Atlanamaz:** `metadata.json` kopyası; aynı program, aynı dizin; üç bağımsız kanıt (etiket taraması, sayım, fatura). |
| 3:10 | 15 dk | `LAB-17-08` Adım 0–3: kullanıcı LB/PVC kontrolü, `metadata.json` kopyası, ön tarama, `destroy cluster` başlatma (**Demo D** başlar) | S8 (B: `destroy`) | Ön taramanın çıkış kodu `1`'dir; "betik bozuk değil" deyin. `destroy` başladıktan sonra zaman çizelgesine saati yazın. |
| 3:25 | 45 dk | Öğle arası (imha sürüyor) | | Eğitmen arada terminale bakar. Hata varsa aynı komutu aynı dizinle yeniden çalıştırır. |
| 4:10 | 30 dk | `LAB-17-08` Adım 4–9: son tarama, STS (varsa), DNS kararı, IAM, sıfır sayım, anahtarı kapatma | S8 | **`0 leftover item(s)` görmeden devam etmeyin.** Adım 9 (anahtar) her zaman en sondadır. |
| 4:40 | 20 dk | 5.14 karşılaştırmalar | S9 | T5, T6, D9. "Her alternatif varsayılan IPI'nın üstlendiği bir işi size geri verir." Planda S9 imha beklemesine yerleştirilmiştir; imha öğle arasına denk geldiği için burada ayrı anlatılır. İmha uzarsa S9'u bekleme sırasında anlatın. |
| 5:00 | 45 dk | `LAB-17-09` (gruplar, kartlarla) | S8 | Her gruba bir kart; 6 dk sonra 1 dk sunum; kartları döndürün. Kart iletilerinin kaynak koddan **kurgulandığını** açıkça söyleyin. B bölümünü (salt okunur ön kontrol) eğitmen gösterir (**Demo E**). |
| 5:45 | 10 dk | Mola | | |
| 5:55 | 45 dk | `LAB-17-10` (gruplar) | S9 | Her gruba iki sütun; 15 dk sonra ortak matrise yazım; Adım 3'ü herkes yapar. |
| 6:40 | 20 dk | 5.15 Terraform ve Ansible'a giriş | S10 | **Altın kural:** installer'ın kaynağına Terraform ile dokunulmaz. "Bu modülde `apply` yok." |
| 7:00 | 30 dk | `LAB-17-11` Bölüm 2 ve 4 öğrencide; Bölüm 3 eğitmen ekranından (**Demo F**) | S10 | AWS sağlayıcısının indirmesi büyük olduğundan sınıfta herkes `init` yapmasın. Bölüm 1 araç kurulumu ders öncesine bırakılmalı (6.5). |
| 7:30 | 15 dk | Kapanış: bölüm 7 listesinin sesli okunması; quiz; mini proje teslim tarihi; `field-notes.md` hatırlatması | S10 sonu | Eğitmen anahtarının `Inactive` olduğunu ekranda gösterin (Arn maskeli). Ertesi gün fatura kontrolü için takvim hatırlatması kurun. |

Dağılım: teori 115 dk, lab ve demo 255 dk (beklemeler dahil), mola ve öğle 65 dk, açılış/kapanış 30 dk (toplam 465 dk).

### Kurulum uzarsa (2. gün 1:20–1:50 aralığı)

Kurulum süresi ölçülmedi. Belgedeki örnek çıktı `Time elapsed: 36m22s` gösterir, ama bu yalnızca bir örnektir. Kurulum 1:50'de bitmemişse sırayı bozmadan şu ücretsiz işlere geçin, sonra LAB-17-06'ya dönün:

1. `LAB-17-09` Kart 1 ve 2 (kâğıt; 15 dk).
2. `LAB-17-10` Adım 1 (`diff` ile varyant okuma; 10 dk).
3. 5.14'ün ilk yarısı (UPI ve mevcut VPC; 10 dk).

Kurulum **başarısız** olursa ders LAB-17-09'un canlı bir örneğine dönüşür. Sırasıyla şunları yapın:

1. Hatayı sınıfla birlikte dört soruyla okuyun (aşama, kalan kaynak, kök neden, temizlik).
2. Kanıtı toplayın: `gather bootstrap` IPI'da adres istemez. Installer bootstrap aşamasındaki başarısızlıkta logu kendiliğinden toplamayı da dener.
3. **Aynı gün imha edin**: LAB-17-08'e atlayın.
4. LAB-17-07'yi kayıtlı kanıt veya yalnızca Ek A tartışmasıyla yapın.

Başarısız kurulumu "yarın yeniden deneriz" diyerek açık bırakmayın.

### Üç günlük alternatif (önerilen rahat tempo)

| Gün | İçerik | Ücretli kaynak |
|---|---|---|
| 1 | S1–S3, LAB-17-01..04 | Zone (önceden oluşturulmuşsa yalnızca okuma) |
| 2 | S4–S8, LAB-17-05..08 (kurulum sabah, imha öğleden sonra) | Cluster (~3–4 sa, tahmin) |
| 3 (yarım gün) | S9–S10, LAB-17-09..11, mini proje başlangıcı | Yok |

### Kendi kendine çalışma temposu (sahibi ve sınıf dışı öğrenciler için)

| Oturum | İçerik | Tahmini süre | AWS gerekir mi? |
|---|---|---|---|
| 1 | README 1–5.2, `architecture.md` T8 + LAB-17-01 | ~1 sa 45 dk | Hayır (GCP viewer) |
| 2 | README 5.3–5.5 + LAB-17-02 A bölümü + LAB-17-04 çalışma sayfası | ~2 sa | Hayır |
| 3 | README 5.6–5.10, `architecture.md` D5–D7 + LAB-17-05 çevrimdışı kısmı | ~2 sa | Hayır |
| 4 | README 5.12–5.14 + LAB-17-09 + LAB-17-10 | ~2 sa | Hayır |
| 5 | README 5.15 + LAB-17-11 (Bölüm 3 plan isteğe bağlı) | ~1 sa 15 dk | Hayır (araç kurulumu onayı gerekir) |
| 6 (onaylı bütçe varsa) | LAB-17-02 B, LAB-17-03 (zone en az bir gün önce) | ~1 sa + yayılma | **Evet** |
| 7 (onaylı bütçe varsa, tek oturum) | LAB-17-04 ön kontrol → LAB-17-05 → LAB-17-06 → LAB-17-07 → LAB-17-08 | ~4–5 sa (tahmin) | **Evet**. Oturum 7 bölünmez: kurulum ile imha aynı gün yapılır |

### Zaman daralırsa

- **Atlanamaz:**
  - S1'deki sorumluluk tablosu;
  - 5.3'teki uzun ömürlü anahtar gerekçesi;
  - 5.5'teki "durdurunca durur mu?" sütunu;
  - LAB-17-05'te yedeği önce almak;
  - LAB-17-06'da `tmux` ve tek `create cluster` kuralı;
  - LAB-17-07 Ek A'nın ilk altı satırı;
  - **LAB-17-08 Adım 1–9'un tamamı**;
  - LAB-17-09 Kart 4 (kurulum dizinini silmenin bedeli);
  - 5.15 altın kuralı.
- **Kısaltılabilir:**
  - LAB-17-01 Adım 6–7 (kota ve bütçe; README'ye bırakın);
  - LAB-17-07 Adım 6 (S3 ve EBS) ve Adım 7 (ölçekleme: yalnızca anlatım);
  - LAB-17-10 Adım 4 (GCP);
  - LAB-17-11 Bölüm 3.
- **Ödeve kaydırılabilir:**
  - bütün challenge'lar;
  - LAB-17-09 Kart 5 ve B bölümü;
  - LAB-17-10 senaryo C;
  - LAB-17-11'in tamamı (S10 anlatımı yapıldıysa);
  - mini proje.

### Uzun bekleme noktaları (anlatım yerleştirilebilir)

| Bekleme | Yaklaşık | Bu sırada anlatın |
|---|---|---|
| LAB-17-03 NS delegasyonunun yayılması | Dakikalar–saatler (üst alan adındaki NS TTL'sine bağlı; ölçülmedi) | S3 (5.5). Zone önceden oluşturulduysa bekleme yoktur |
| LAB-17-05 `create manifests` (AWS'ye salt okunur doğrulama sorguları) | Kısa (ölçülmedi) | Manifest dosya adları (5.10) |
| LAB-17-06 `create cluster` | Belge örneği ~36 dk; kursun süresi **ölçülmedi** (README'de plan ~45 dk bekleme) | S5 (5.8), S6 (5.9–5.10) |
| LAB-17-07 Adım 7 yeni worker'ın `Running` olması | Birkaç dakika (ölçülmedi) | Adım 4–6 (LB, DNS, S3/EBS) |
| LAB-17-08 `destroy cluster` | **Ölçülmedi**; plana en az 30 dk koyun (tahmin) | S8 sonu / S9 veya öğle arası |
| LAB-17-11 `terraform init` (AWS sağlayıcısı) | İndirme hızına bağlı | Bölüm 0 rol tablosu |

## 2. Demo özeti

Ayrıntılı adımlar ve söylenecekler `demo-script.md` dosyasındadır.

| Demo | Bölüm | Süre | Ortam | Ücret | Ne gösterir |
|---|---|---|---|---|---|
| A — Hesap kimliği ve DNS | S2 | ~10 dk | Eğitmen iş istasyonu + `ocp-installer` profili | Yok (salt okunur) | `aws sts get-caller-identity` (maskeli), `aws configure list`, zone listesi, `dig +short NS`, `dig +trace` |
| B — `create cluster` izleme | S5–S6 | Kurulum boyunca, aralıklarla | Aynı + `tmux` | **Evet (cluster)** | Log satırları, `.clusterapi_output/`, AWS Console'da kaynakların sırayla görünmesi, bootstrap'ın silinmesi |
| C — Kurulum sonrası tur | S7 | ~25 dk (+ isteğe bağlı ölçekleme) | Çalışan cluster | Ölçeklemede **ek** | `providerID` → EC2, `providerSpec`, API NLB'leri ↔ router CLB, `DNSRecord`, registry bucket'ı, `MachineSet` ölçekleme |
| D — İmha ve yetim taraması | S8 | ~15 dk etkin + bekleme | Aynı | İmha ücreti azaltır | `metadata.json` kopyası, ön tarama (`1`), `destroy cluster`, son tarama (`0`), sıfır sayım, anahtarı kapatma |
| E — Kök nedeni salt okunur yeniden üretme | S8 | ~8 dk | Eğitmen iş istasyonu | Yok | `aws-preflight.sh --compute-replicas 40`, `olmayan.$BASE_DOMAIN`, `--cluster-name` |
| F — Terraform `plan` | S10 | ~10 dk | Eğitmen iş istasyonu (+ isteğe bağlı AWS profili) | Yok (`plan` kaynak oluşturmaz) | `init` / `validate` / `plan -out` / `show`; plan sembolleri; "ikinci zone" sorusu |

## 3. Vurgulanacak noktalar

1. **IPI = M16'daki DNS + yük dengeleyici + ağ + sunucu + Ignition sunucusu listesi, bulut API'leriyle.** 5.2 tablosunun sağ sütunu M18'de elle kurulur.
2. **Hesap düzeni kurulumdan önce gelir:** kimlik, en az yetki, ağ, kota, bütçe uyarısı, etiket. Kursun GCP düzeni bir vakadır ve onun da bir eksiği vardır (label yok).
3. **Kök kullanıcının anahtarı olmaz.** Kurulum, `AdministratorAccess` ilkeli ayrı bir IAM kullanıcısının **uzun ömürlü** anahtarıyla yapılır. Bu belgelenmiş bir gereksinimdir. Nedeni mint kipidir. MFA'lı geçici oturumla kurulum yapılmaz.
4. **Route 53'te yetkili bir public zone zorunludur;** yetkiyi NS delegasyonu sağlar. Önerilen yol alt alan adı devridir.
5. **Bütçe uyarısı fren değildir.** AWS'de harcamayı kendiliğinden durduran bir tavan yoktur. Sizi koruyan şey aynı gün imha ve yetim taramasıdır.
6. **Durdurmak ücretsiz yapmaz:** NAT gateway, EIP / public IPv4, yük dengeleyiciler, EBS, Route 53 ve S3 makineler dursa da ücretlenir.
7. **`install-config.yaml` tüketilir ve pull secret içerir.** Yedeği önce, repo dışında ve `600` izniyle alın. `create manifests` AWS kaynağı oluşturmaz, ama kimlik ister.
8. **4.22 ve 5.0 installer'ı AWS altyapısını Cluster API AWS sağlayıcısıyla, iş istasyonunda geçici bir control plane üzerinden oluşturur** (`.clusterapi_output/`). İş istasyonu kurulum boyunca açık kalmalıdır.
9. **Worker'ları installer değil Machine API açar. `*.apps` kaydını Ingress Operator yazar. Registry bucket'ını Image Registry Operator oluşturur.** İmha sonrası kalıntılar çoğunlukla cluster'ın kendi açtığı kaynaklardır.
10. **Kurulum dizini imha bitene kadar kutsaldır.** `metadata.json`'ı imhadan önce kopyalayın. Başarılı bir `destroy` onu siler; yetim taraması ise ona ihtiyaç duyar.
11. **Üç bağımsız kanıt:** etiket taraması, bölge sayımı ve ertesi gün fatura. Anahtarı kapatmak oturumun son AWS komutudur.
12. **Başarısız kurulum da imha ister.** D aşamasındaki hatalar ucuzdur, A/B/K aşamasındakiler kaynak bırakır.
13. **Kimlik kipi bir kurulum yöntemi değildir.** STS diğer seçeneklerle birleşir ve imhada `ccoctl aws delete` ekler. Private, bağlantısız demek değildir. ROSA bir işletim modelidir.
14. **Terraform ve Ansible cluster'ın çevresi içindir.** Installer'ın kaynağı Terraform ile yönetilmez; bu modülde `apply` yoktur.
15. **Sırlar:**
    - AWS erişim anahtarı, pull secret ve `install-config.yaml`;
    - `auth/kubeconfig` ve `auth/kubeadmin-password`;
    - `.openshift_install.log` (bayraksız `create cluster` veya `wait-for install-complete` ile bitişte `kubeadmin` parolasını içerir; her durumda sır sayılır);
    - `ccoctl` çıktısındaki özel anahtar ve SSH özel anahtarı;
    - log paketleri;
    - hesap kimliği ve gerçek alan adı.

## 4. Sınıfa sorulacak sorular

| Ne zaman | Soru | Beklenen yanıtın özü |
|---|---|---|
| S1 | "Bulutta veri merkezinin hangi sorumluluğu size kalır?" | Hesap, kimlik, ağ kararları, cluster işletimi, veri, **fatura ve temizlik** |
| S1 | "Kursun GCP VM'inde gece otomatik durdurma var. AWS'deki cluster'a da koyalım mı?" | Hayır. Cluster bir VM değildir; durdurmak NAT/EIP/LB/EBS ücretini durdurmaz ve cluster'ı bozabilir. Karşılığı aynı gün imhadır |
| S2 | "Kurulumu kök kullanıcıyla yapsak ne kaybederiz?" | Kök kullanıcının anahtarı olmamalıdır. Her şeye yetkilidir, kısıtlanamaz. Sızarsa hesabın tamamı gider |
| S2 | "Neden MFA'lı geçici token ile kurulum yapamıyoruz?" | Cluster verdiğiniz kimliği yaşamı boyunca kullanır (mint kipi); geçici oturum süresi dolunca bileşenler çalışmaz |
| S2 | "Ana alan adımızın e-postası başka sağlayıcıda. Cluster adlarını nasıl yayımlarız?" | Yalnızca bir alt alan adını Route 53'e devredin (NS kaydı); ana alan adına dokunmayın |
| S3 | "Altı AZ'li bir bölgede varsayılan kurulum kaç EIP ister? Kota yeter mi?" | AZ başına bir NAT gateway, yani bir EIP: 6 EIP. Varsayılan sınır bölge başına 5 olduğundan artış gerekir (`us-east-1` örneği) |
| S3 | "Bütçe uyarısı geldi. Harcama durdu mu?" | Hayır. Budgets yalnızca uyarır ve verisi gecikmelidir |
| S4 | "`create manifests` çalıştırdık. AWS faturası başladı mı?" | Hayır. Kaynak oluşturmaz, yalnızca salt okunur doğrulama sorguları yapar. Kaynağı `create cluster` oluşturur |
| S4 | "Instance tipini neden hep açıkça yazıyoruz?" | Belge ile installer kaynak kodu varsayılan tipte çelişiyor; açık yazmak tahmini ve kotayı belirli kılar |
| S5 | "Kurulum sürerken laptopu kapatırsam ne olur?" | 4.22/5.0'da altyapıyı iş istasyonundaki yerel Cluster API ortamı oluşturur; iş istasyonu açık kalmalı (`tmux`). Kesilirse `wait-for`; `create cluster` ikinci kez çalıştırılmaz |
| S6 | "Worker makinelerini kim açtı?" | Cluster içindeki Machine API, kurulum manifest'lerindeki `MachineSet`'lerden |
| S6 | "`kube-system/aws-creds` secret'ını okuyabilen biri ne yapabilir?" | Mint kipinde bu yönetici kimliğidir; AWS hesabında yönetici olur |
| S7 | "AWS Console'dan bir worker instance'ını sonlandırırsak ne olur?" | `Machine` `Failed` olur. Kendiliğinden yerine gelmesi bir `MachineHealthCheck` tanımına bağlıdır. Kalıcı küçültme `replicas` ile yapılır (LAB-17-07 Adım 8) |
| S7 | "`*.apps` kaydını installer mı yazar?" | Hayır. Ingress Operator `DNSRecord` üzerinden yazar; router CLB'sini cloud controller açar |
| S8 | "`destroy cluster` başarıyla bitti. İşimiz bitti mi?" | Hayır. Yetim taraması, (STS) `ccoctl aws delete`, DNS kararı, IAM, sıfır sayım, anahtarı kapatma, ertesi gün fatura |
| S8 | "Kurulum dizinini sildik. Şimdi ne olacak?" | `destroy` neyi sileceğini bilemez. `infraID` etiketlerden bulunur, kalıntılar sahibinden emin olarak elle silinir |
| S9 | "Private cluster internetsiz mi çalışır?" | Hayır. AWS API'lerine erişmek için dışarı çıkar; erişilemeyen şey dışa açık uç noktalardır. Bağlantısız kurulum ayrı bir yöntemdir |
| S9 | "Güvenlik politikası uzun ömürlü anahtarı yasaklıyor. Hangi seçenek?" | `credentialsMode: Manual` + STS (`ccoctl`). Kurulum anında installer yine bir kimlik ister |
| S10 | "Installer'ın VPC'sini Terraform'a import edip subnet ekleyelim mi?" | Hayır. Sahibi installer'dır; dışarıdan değişiklik `destroy`'u bozar, yetim kaynak ve çifte sahiplik üretir |

## 5. Sık yapılan öğrenci hataları ve ele alınışı

| Hata | Nerede | Nasıl ele alınır |
|---|---|---|
| Komutları `crc-host` içinde çalıştırıp "no credentials" almak (GCP) | LAB-17-01 | VM'de bilinçli olarak kimlik yoktur; Cloud Shell veya yerel terminal |
| Ağ etiketi (`tags`) ile label'ı karıştırmak | LAB-17-01 Adım 4 | İkisinin amacını tahtada ayırın: güvenlik duvarı hedefi ↔ faturalandırma/envanter |
| Yanlış profille çalışmak; `:root` görmek | LAB-17-02, her AWS adımı | Her terminalde `source ~/ocp-install/aws-session.env` + `aws sts get-caller-identity --query Arn`. `:root` görülürse dur ve kök anahtarını sil |
| Gizli anahtarı ekran paylaşımında göstermek veya sohbete yapıştırmak | LAB-17-02 | Sızmış sayın: anahtarı hemen `Inactive` yapın, yenisini üretin, CloudTrail'e bakın. Ders sonunda tekrar hatırlatın |
| Zone'u private oluşturmak | LAB-17-03 | Public olmalıdır. LAB-17-09 Kart 2 tam olarak bu hatadır |
| "DNS yayılmadı" ile "zone yanlış" ayrımını yapamamak | LAB-17-03, LAB-17-09 | `dig +trace` zincirin nerede koptuğunu gösterir; `list-hosted-zones` `PrivateZone` alanını gösterir |
| Maliyet çalışma sayfasına tarih ve kaynak URL'si olmadan fiyat yazmak; fiyatı repoya koymak | LAB-17-04 | Rubrik geçit ölçütü. Fiyat yalnızca öğrencinin kendi notunda, tarihli ve kaynaklı durur |
| `install-config.yaml`'ı yedeksiz tüketmek | LAB-17-05 | Yedekten geri alma; yedeğin repo dışında ve `600` izinli olması |
| `install-config.yaml`'ı (pull secret ile) repoya koymak | LAB-17-05 | Sızmış sayın: pull secret'ı yenileyin (M05 5.6.7); commit geçmişinden kaldırın |
| `tmux` olmadan kurulum başlatıp SSH kopunca paniklemek | LAB-17-06 | Aynı dizinle `wait-for bootstrap-complete` / `wait-for install-complete`; `create cluster`'ı ikinci kez çalıştırmak yok |
| `.openshift_install.log`'u ham haliyle paylaşmak | LAB-17-06, LAB-17-09 | Parola içerir. Yalnızca ilgili satırları, maskeli alıntılayın |
| `oc get machines` kısa adıyla yanlış API grubuna bakmak | LAB-17-07 | Tam nitelikli ad: `machines.machine.openshift.io` (Cluster API Tech Preview nedeniyle) |
| Ölçeklemeden sonra geri indirmeyi unutmak; worker'ları sıfıra indirmek | LAB-17-07 Adım 7 | `ORIG_REPLICAS`'ı `field-notes.md`'ye yazdırın. Sıfır, router'ı öldürür ve imha değildir |
| `metadata.json`'ı kopyalamadan imha edip yetim taramasını yapamamak | LAB-17-08 | Taramayı `--infra-id <ID> --region <bölge>` ile çalıştırın (README 5.12 uyarısı). `infraID` etiketlerden bulunur |
| Anahtarı taramadan **önce** kapatmak | LAB-17-08 Adım 9 | Yönetici kimliğiyle anahtarı geçici açın, taramayı bitirin, yeniden kapatın |
| Boş `INSTALL_DIR` ile `rm -rf` | LAB-17-08 Temizlik | Komutu yazmadan önce `echo "$INSTALL_DIR"`; değişken boşsa durun |
| Tagging API gecikmesini gerçek kalıntı sanıp elle silmek | LAB-17-08 Adım 4 | Birkaç dakika bekleyip taramayı yeniden çalıştırın; sayım komutlarıyla (Adım 8) çapraz kontrol |
| Kart 2'ye "DNS yayılmadı", Kart 5'e "kotaydı" demek | LAB-17-09 | Dört soru: aşamayı kanıttan çıkarın (Kart 5'te makineler açılmış, kota değil) |
| Kart 4'te yalnızca DNS kaydını silmek | LAB-17-09 | "AWS'de ne kaldı?" sorusu: NAT, EIP, LB, EBS, instance'lar |
| STS'yi ayrı bir kurulum yöntemi sanmak; private = bağlantısız sanmak | LAB-17-10 | Lab hata tablosu; T5/T6 |
| Matrise veya senaryo yanıtına fiyat yazmak | LAB-17-10 | "Fatura kimden gelir, hangi kalem ek" düzeyinde kalın |
| `--check`'i unutmak; `apply` denemek | LAB-17-11 | Lab kuralı; `apply` istemine `no` / `Ctrl-C`. Bu modülde `apply` yok |
| Ansible'ı `pip` ile kurmaya çalışıp Python sürüm hatası almak | LAB-17-11 | `ansible-core`'un PyPI sürümü yeni bir Python ister; RHEL paketi (`dnf`) önerilir |

## 6. Ders öncesi ortam hazırlığı ve maliyet kapısı

### 6.1 Her sınıftan önceki hafta — yeniden doğrulama

| # | Kontrol | Kaynak | Sonuç / tarih |
|---|---|---|---|
| 1 | `stable-4.22` ve `stable-5.0` son z-sürümleri `versions.yaml`'daki değerlerle aynı mı (4.22.24, 5.0.3)? Değiştiyse sınıfta hangi sürümü kuracağınıza karar verin; installer ve `oc` aynı sürümden olmalı | `mirror.openshift.com/pub/openshift-v4/clients/ocp/`, `versions.yaml` | |
| 2 | AWS kurulum belgelerinde değişiklik var mı (izin listesi, kota tablosu, varsayılan instance tipi, Route 53 gereksinimi)? | `openshift-docs` `enterprise-4.22` / `enterprise-5.0`, README 15 | |
| 3 | AWS EIP varsayılan sınırı hâlâ bölge başına 5 mi? Route 53'te "12 saat içinde silinen zone ücretlenmez" kuralı geçerli mi? | AWS EC2 EIP sayfası, Route 53 fiyat sayfası (tutar yazmadan) | |
| 4 | `scripts/m17/aws-preflight.sh` ve `aws-orphan-scan.sh`'ta bilinen kör noktalar kapandı mı (`field-notes.md`, IAM ad öneki)? | `field-notes.md` | |
| 5 | Terraform ve sağlayıcı sürümleri (LAB-17-11: Terraform 1.17.3, `hashicorp/local` 2.9.1, `hashicorp/aws` 6.75.0) hâlâ güncel mi? | `releases.hashicorp.com`, Terraform Registry | |
| 6 | RHEL 10'da `ansible-core` paketinin adı ve deposu (doğrulanmalı maddesi) | `dnf info ansible-core` | |
| 7 | ROSA ücret modeli ve SLA ifadesi değişti mi (tutar yazmadan) | AWS ROSA kullanıcı kılavuzu | |
| 8 | `field-notes.md` "doğrulanmalı" listesinde kapanan maddeler materyale işlendi mi? | `field-notes.md` | |

### 6.2 Maliyet kapısı — ders haftası (eğitmen)

Bu listenin her maddesi işaretlenmeden 2. günün ücretli demosu yapılmaz.

- [ ] **Onay kaydı** (`ENV-10 (AWS IPI)` Faz 0.1) doldurulmuş. İçinde şunlar yazılı olmalı:
  - tarih, bölge ve `install-config` varyantı;
  - planlanan açık kalma süresi (2. gün ~3–3,5 sa + tampon) ve isteğe bağlı ölçekleme süresi (LAB-17-07 Adım 7);
  - Pricing Calculator tahmini ("oturum başına" ve "unutulursa günlük"); tutar repoya yazılmaz;
  - onaylayanın adı.
- [ ] **AWS Budgets** uyarısı kurulu (Faz 0.2). Hatırlatma: bu yalnızca uyarıdır.
- [ ] **Hesapta artık kaynak yok:** `course` etiketli kaynak sorgusu boş (Faz H.4).
- [ ] **Kota:** `aws-preflight.sh` seçilen bölge ve varyantla `PASS` (Faz C.3). Kota artışı gerekiyorsa en az birkaç gün önce istenmiş olmalı; onay süresi AWS'ye bağlıdır.
- [ ] **DNS:** Public zone en az bir gün önce oluşturulmuş, delegasyon `dig +trace` ile doğrulanmış (Faz B.4). Önceki cluster'dan kayıt kalmamış: `aws-preflight.sh --cluster-name` `PASS`.
- [ ] **Kurulum anahtarı:** Son imhada `Inactive` yapılmıştı. Ders sabahı yönetici kimliğinizle `Active` yapın. Anahtarı ekranda göstermeyin.
- [ ] **Programlar:** Aynı sürümden `openshift-install`, `oc` ve (STS planlıysa) `ccoctl` indirilmiş ve doğrulanmış (Faz D.2).
- [ ] **Pull secret** ve **SSH anahtarı** yerinde; `ssh-agent`'ta anahtar yüklü (Faz D.3–D.4). Bu, `gather bootstrap` için gerekir.
- [ ] **Kurulum dizini:** Yeni ve boş bir dizin. `install-config.yaml` yedeği repo dışında ve `600` izinli (Faz E.2–E.3).
- [ ] **`expires` etiketi** bugünün tarihi; `owner` etiketi sizin tanıtıcınız.
- [ ] **Telefon hatırlatması:** Onay kaydındaki en uzun süre dolmadan 30 dk önce (Faz 0.4).

### 6.3 Eğitmen ortamı (ders günleri)

- [ ] İş istasyonu (`crc-host` veya kendi Linux makineniz) açık. `tmux` kurulu. AWS CLI v2, `dig`, `python3`, `jq` var.
- [ ] Oturum dosyası `~/ocp-install/aws-session.env` güncel (Faz A.6). Her terminalde `source` edilmiş.
- [ ] Ekran paylaşımı için ayrı bir terminal profili kullanın: büyük yazı, komut geçmişinde anahtar veya parola olmasın. `aws sts` çıktısında yalnızca `--query Arn` kullanın ve hesap kimliğini maskeleyin.
- [ ] AWS Console'da yönetici kimliğinizle açık iki sekme hazırlayın: EC2 (Instances, Load Balancers, Elastic IPs) ve VPC (NAT gateways). Bölge doğru seçili olmalı.
- [ ] 1. gün: Demo A ve LAB-17-02 B bölümü için IAM sayfaları. LAB-17-04 için Pricing Calculator.
- [ ] 2. gün: `create cluster` `--skip-password-print` ile başlatılacak (LAB-17-06 Adım 4); log izleme penceresi `install-watch.sh --phases` ile. `kubeadmin` parolasının yine görünebileceği anlar (`wait-for install-complete` ile bitiş, `auth/` dizini) için ekran paylaşımını durdurma planı hazır; kurulumdan sonra `tmux clear-history`.
- [ ] LAB-17-09 kartları yazdırılmış (her gruba bir kart; Kart 5 log satırları dahil).
- [ ] LAB-17-11 için Terraform ve `ansible-core` ders öncesi kurulmuş ve AWS sağlayıcısı önceden indirilmiş (`terraform init` bir kez). Yazılım kurulumu sahibin onayını gerektirir.

### 6.4 2. gün sabahı — F.0 kapısı (sınıfın önünde, 15 dk)

Kapıyı yansıtarak işaretleyin. Bu, öğrencilere kurulum öncesi disiplini gösteren bir demodur:

1. Onay kaydı var mı? Süre ve tahmin yazılı mı?
2. `aws sts get-caller-identity --query Arn --output text`: `user/ocp-installer` (hesap kimliği maskeli).
3. `echo "$AWS_REGION $CLUSTER_NAME $BASE_DOMAIN $INSTALL_DIR"`: Doğru değerler.
4. `aws-preflight.sh` (seçilen varyant): Bütün bölümler `PASS`.
5. Kurulum dizini boş mu? `install-config.yaml` yedeği var mı?
6. `tmux` oturumu açık mı?
7. Bugün aynı gün imha için zaman var mı? Kim, saat kaçta? (Planda 3:10.)

Herhangi bir yanıt "hayır"sa kurulum başlamaz. Bölüm 8'deki bütçe 0 planına geçin.

### 6.5 Öğrenci ortamı (ders öncesi duyuru)

- [ ] Kendi Google Cloud projesine viewer erişimi (veya eğitmenin verdiği viewer). Kendi bilgisayarında `gcloud` çalışıyor. Python hatası varsa `CLOUDSDK_PYTHON` ayarlanır (LAB-17-01).
- [ ] Bir Linux iş istasyonu (WSL2 dahil): `curl`, `tar`, `sha256sum`, `dig`, `python3`.
- [ ] AWS CLI v2 kurulumu (LAB-17-02 A bölümü). Kendi makinesine yazılım kurmak öğrencinin kararıdır.
- [ ] LAB-17-11 için Terraform zip arşivi ve `ansible-core` ders öncesi kurulur (lab Bölüm 1). Sınıfta indirme yapılmaz.
- [ ] Repo klonu güncel (`git pull`): `labs/files/lab-17-04/` ve `labs/files/lab-17-05/` dosyaları gerekir.
- [ ] **Duyuruda açıkça yazın:** "Kendi AWS hesabınızda bu derste hiçbir ücretli işlem yapmayacaksınız. Kendi bütçenizle denemek isterseniz önce `ENV-10 (AWS IPI)` Faz 0'ı doldurun ve aynı gün imha edin."

## 7. Ders sonrası sıfırlama: imha ve maliyet kapanışı

### 7.1 1. gün sonu (eğitmen)

- [ ] Hesapta zone dışında hiçbir kaynak oluşmadı. `create manifests` kaynak oluşturmaz; yine de kontrol edin: `course` etiketli kaynak sorgusu boş.
- [ ] Zone kararı: Ertesi gün kurulum yapılacaksa zone kalır. Yapılmayacaksa ve 12 saat dolmadıysa silmeyi düşünün (README 5.4).
- [ ] Kurulum anahtarı ertesi sabaha kadar `Inactive`.
- [ ] Öğrencilerin `crc-host` VM'leri durdu (`TERMINATED`; LAB-17-01 VM'i başlatmaz, ama başka bir iş için açtılarsa).

### 7.2 2. gün sonu — imha kapanış listesi (eğitmen; sınıfın önünde sesli okunur)

Bu liste LAB-17-08'in "İmha kontrol listesi"yle aynıdır. Dersi bitirmenin koşuludur.

- [ ] `metadata.json` imhadan önce `~/ocp-install/aws-scan/` altına kopyalandı. `infraID` ve `clusterID` not edildi.
- [ ] `destroy cluster` `Uninstallation complete!` ile bitti. Başlangıç ve bitiş saatleri zaman çizelgesinde.
- [ ] `aws-orphan-scan.sh` son taraması `0 leftover item(s), 0 failed query(ies)` verdi, çıkış kodu `0`.
- [ ] (STS) `ccoctl aws delete --name <ad> --region <bölge>` çalıştırıldı. OIDC sağlayıcısı, bucket ve roller yok.
- [ ] Public zone'da yalnızca `NS` + `SOA` var (veya zone bilerek silindi). Cluster'ın private zone'u yok.
- [ ] IAM sorguları boş. Mint kullanıcıları için `infraID`'nin **ilk 20 karakteriyle** de arayın (LAB-17-08 Adım 7; betiğin kör noktası, `field-notes.md`).
- [ ] Sıfır sayım: instance, EBS, EIP, NAT, yük dengeleyici, bucket hep `0` (LAB-17-08 Adım 8).
- [ ] `ocp-installer` anahtarı `Inactive` (oturumun son AWS komutu).
- [ ] İş istasyonu (Faz I.8): Kurulum dizinindeki sırlar (`auth/`, `.openshift_install.log`, log paketleri) imha başarılı olduktan sonra silindi veya şifreli bir yere taşındı. `metadata.json` kopyası ertesi günkü fatura kontrolüne kadar saklandı.
- [ ] Ertesi gün için takvim hatırlatması: fatura kontrolü (LAB-17-08 Adım 10).

### 7.3 Ertesi gün (eğitmen)

- [ ] Cost Explorer / Bills: EC2, VPC (NAT, public IPv4), ELB ve S3 kalemleri artmıyor. Zone tutulduysa Route 53 hariç.
- [ ] Gerçekleşen tutarı onay kaydındaki tahminle karşılaştırın. Farkı ve nedenini `field-notes.md`'ye yazın (para birimi ve tarihle; hesap kimliği olmadan).
- [ ] Bir kalem artıyorsa:
  1. Anahtarı geçici olarak açın.
  2. Taramayı ve sayımı tekrarlayın.
  3. Kalıntıyı sahibinden emin olarak silin.
  4. Anahtarı yeniden kapatın.
- [ ] Kurulum ve imha sürelerini `field-notes.md`'ye işleyin. Bu dosyadaki tahminleri ve README 5.8'i güncelleyin.

### 7.4 Öğrenciler (2. gün sonunda herkes)

- [ ] Kendi AWS hesabında bir şey açtıysa (kursun önermediği bir durum) LAB-17-08'in tamamını kendisi yapar. Eğitmen taramanın `0` çıktısını (maskeli) görmeden öğrenci ayrılmaz.
- [ ] Not dosyalarında hesap kimliği, alan adı, IP, erişim anahtarı kimliği, `kubeadmin` parolası yok.
- [ ] `crc-host` VM'i (LAB-17-11 için açtıysa) durduruldu: `TERMINATED`.
- [ ] Terraform çalışma dizininde `terraform.tfstate` yok (yalnızca `plan` çalıştırıldı). `*.tfplan` dosyaları silindi.

## 8. Ortamı olmayan öğrenci, bütçe 0 günü ve sınıf gerçekliği

**Öğrenci başına ortam:**

| Lab | Öğrenci kendisi yapar | Eğitmen ekranından / kayıtlı kanıttan |
|---|---|---|
| LAB-17-01 | Evet (GCP viewer; erişim yoksa örnek çıktılarla Adım 8) | — |
| LAB-17-02 | A bölümü | B bölümü |
| LAB-17-03 | `dig` ile delegasyon okuma (eğitmenin alan adı üzerinde) | Zone ve delegasyon |
| LAB-17-04 | Çalışma sayfası, Pricing Calculator | `aws-preflight.sh` |
| LAB-17-05 | Çevrimdışı yazım, `explain`, statik kontrol | `create manifests` |
| LAB-17-06..08 | — | Hepsi (varsayılan düzen) |
| LAB-17-09..11 | Evet | LAB-17-09 B bölümü, LAB-17-11 Bölüm 3 |

Paylaşılan AWS hesabı ve paylaşılan kurulum anahtarı **uygun değildir.** Her öğrencinin kendi kurulumu ancak kendi hesabı, kendi yazılı bütçe onayı, kendi alt alan adı ve kendi pull secret'ıyla olur.

**Bütçe 0 günü (eğitmenin de onaylı bütçesi yoksa):**

- 1. gün değişmez. LAB-17-02 B, LAB-17-03 ve LAB-17-04'ün ön kontrol kısmı yerine `ENV-10 (AWS IPI)` rehberinin ilgili fazları yansıtılarak okunur. Komutlar açıklanır, çalıştırılmaz.
- 2. gün molalar hariç yaklaşık 5 saat 40 dakikaya iner:

  | Süre | İçerik |
  |---|---|
  | 15 dk | Açılış |
  | 40 dk | S5–S6 |
  | 30 dk | LAB-17-06 rehber okuması: Faz F'nin komutları, `architecture.md` D6 |
  | 15 dk | S7 |
  | 30 dk | LAB-17-07: Ek A'yı README 5.11 ve `architecture.md` T4'ten doldurma, Adım 8 düşünce deneyi |
  | 20 dk | S8 |
  | 30 dk | LAB-17-08: kontrol listesini bir zaman çizelgesi alıştırmasına çevirme, Challenge 1–2 |
  | 45 dk | LAB-17-09 |
  | 20 dk | S9 |
  | 45 dk | LAB-17-10 |
  | 20 dk | S10 |
  | 30 dk | LAB-17-11 |

- **Kayıtlı kanıt (`evidence/LAB-17-06..08/`) henüz yoktur** (sahibin ilk onaylı provası bekleniyor). O zamana dek ilgili slaytlar "kayıt bekliyor" notu taşır. Örnek çıktılar "örnek" olarak gösterilir, gerçekmiş gibi sunulmaz.
- Bu modülde **Developer Sandbox (`ENV-00`)** ve **OpenShift Local (`ENV-01`)** kurulum lablarında kullanılamaz; ikisi de hazır bir cluster verir. LAB-17-07 Challenge 3 OpenShift Local'ı yalnızca karşıtlık için kullanır.
- **Maliyet gerçeği:** Eğitmen cluster'ı da olsa her sınıf bir faturadır. Sınıf sayısı arttıkça kayıtlı kanıtla çalışmayı (yalnızca ilk sınıfta canlı kurulum) düşünün. Bu karar kursun sahibine aittir.

## 9. Ek: Plan – README – slayt – lab eşlemesi

| Plan bölümü (install-track M17) | README | Mimari | Slayt | Lab | Hedef |
|---|---|---|---|---|---|
| S1 — Bulut hesabı düzeni (GCP vaka, AWS karşılıkları) | 5.1 | T8 | S1 | LAB-17-01 | H1 |
| S2 — AWS yapı taşları, kimlik, DNS | 5.2, 5.3, 5.4 | D5 (ağ katmanı) | S2 | LAB-17-02, LAB-17-03 | H2 |
| S3 — Kota ve maliyet | 5.5 | T4 | S3 | LAB-17-04 | H2, H8 |
| S4 — IPI mimarisi ve `install-config.yaml` | 5.6, 5.7 | D5, T6 | S4 | LAB-17-05 | H3 |
| S5 — Kurulum akışı (B: `create cluster`) | 5.8 | D6 | S5 | LAB-17-06 başlar | H4 |
| S6 — Kimlik bilgisi kipleri ve Machine API (B) | 5.9, 5.10 | D7, T7 | S6 | LAB-17-06 (bekleme) | H3, H5 |
| S7 — Kurulum sonrası: kaynak ↔ nesne | 5.11 | T4 | S7 | LAB-17-07 | H5 |
| S8 — İmha ve teşhis (B: `destroy`) | 5.12, 5.13 | D8 | S8 | LAB-17-08, LAB-17-09 | H6, H7 |
| S9 — Karşılaştırmalar (B) | 5.14 | T5, T6, D9 | S9 | LAB-17-10 | H8 |
| S10 — Terraform ve Ansible'a giriş | 5.15 | — | S10 | LAB-17-11 | H8 |
| Gerçek hayat senaryosu (Anadolu Lojistik) | 12 | — | S9–S10 | — | H1, H6, H8 |
| Mini proje: "AWS kurulum dosyası" | 13 | — | S10 sonu | LAB-17-04, 05, 06, 08 | H2, H3, H4, H6, H8 |
