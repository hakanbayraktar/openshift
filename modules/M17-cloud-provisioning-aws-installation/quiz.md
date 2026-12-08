# M17 — Değerlendirme

Bu belge, M17 Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum modülünün öğrenme hedeflerini (H1–H8) ölçen soruları içerir. Cevaplar, çeldirici açıklamaları ve puanlama anahtarı eğitmen dosyasındadır: `instructor/quiz-answers.md`.

**Seviye:** Seviye 2 — Orta / Yönetici · **Süre:** ~75 dakika (Bölüm A–D: ~55 dk; Bölüm E sözlü: ~20 dk) · **Soru sayısı:** 28 · **Toplam puan:** 100 · **Önerilen geçme notu:** 70
**Not:** Soru başındaki `(H2)` gibi etiketler sorunun ölçtüğü öğrenme hedefini gösterir (hedefler `README.md` bölüm 2'dedir). Alan adı, bölge ve cluster adı değerleri lablardaki yer tutuculardır (`aws.example.com`, `eu-central-1`, `ocp`). Çıktı blokları temsilîdir (Örnek çıktı). Bu sınavda hiçbir gerçek parola, erişim anahtarı, pull secret, kubeconfig veya AWS hesap kimliği kullanılmaz ve istenmez. Hiçbir soru fiyat bilgisi gerektirmez.

## İçindekiler

- Bölüm A — Çoktan Seçmeli (12 soru × 2 puan = 24)
- Bölüm B — Doğru / Yanlış, Gerekçesiyle (4 soru × 3 puan = 12)
- Bölüm C — Komut Yazma (4 soru × 5 puan = 20)
- Bölüm D — Sorun Giderme Senaryoları (2 soru × 10 puan = 20)
- Bölüm E — Mülakat Soruları (6 soru × 4 puan = 24)

**Önerilen değerlendirme:** 70 puan ve üzeri geçer. Bölüm D'den en az 10 puan alma koşulu önerilir; çünkü imha ve teşhis disiplini ücretli kaynak bırakmamak için kritiktir.

---

## Bölüm A — Çoktan Seçmeli

Her soru için yalnızca **bir** doğru seçenek vardır.

**A1.** (H1) Bir AWS IPI kurulumunda paylaşılan sorumluluk modeline göre aşağıdakilerden hangisi **bulut sağlayıcının** sorumluluğundadır?

- a) Hesaptaki kimlikler, erişim anahtarları ve MFA.
- b) Fiziksel veri merkezi, donanım ve hipervizör.
- c) Cluster silindikten sonra hesapta kaynak kalmadığından emin olmak.
- d) Self-managed cluster'ın güncellenmesi ve yedeklenmesi.

**A2.** (H1) Kursun Google Cloud düzenini AWS'ye eşlerken, AWS IPI'ın her AZ için ayrı bir public ve bir private subnet açmasını hangi fark açıklar?

- a) Google Cloud VPC'si bölgeseldir, AWS VPC'si küreseldir.
- b) AWS güvenlik duvarı kuralları VPC düzeyindedir ve ağ etiketiyle hedeflenir.
- c) Google Cloud VPC'si küreseldir; AWS VPC'si bölgeseldir ve AWS subnet'i tek bir AZ'ye bağlıdır.
- d) AWS'de bir subnet birden çok AZ'ye yayılabilir, Google Cloud'da yayılamaz.

**A3.** (H2) Kurulum kimliğinin MFA cihazıyla üretilmiş geçici oturum token'ı olması neden **kullanılamaz**?

- a) AWS CLI sürüm 2 MFA'yı desteklemez.
- b) Installer yalnızca kök kullanıcı kimliğiyle çalışabilir.
- c) Geçici token'lar Route 53 kayıtlarını yazamaz.
- d) Cluster, verilen kimliği yaşamı boyunca AWS kaynağı oluşturmak için kullanmaya devam eder; bu yüzden anahtar tabanlı, uzun ömürlü kimlik gerekir.

**A4.** (H2) `aws-preflight.sh` çıktınızda şu satır var:

```text
FAIL  hosted zone aws.example.com. is PRIVATE only; IPI with publish External needs a public zone
```

Bu satırın anlamı hangisidir?

- a) `publish: External` ile IPI için yetkili bir **public** hosted zone gerekir; yalnızca VPC içinden çözülen private zone yetmez.
- b) Hosted zone'un ad sunucu sayısı dörtten azdır.
- c) IPI yalnızca private zone ile çalışır; script yanlış uyarı vermiştir.
- d) Private zone'u silmek için `--check-iam` seçeneği gerekir.

**A5.** (H2, H8) `install-config.aws-default.yaml` için LAB-17-04'te kurulum anı vCPU ihtiyacını 28 hesapladınız; installer'ın kendi kota kontrolü ise 24 gösteriyor. Fark neden vardır?

- a) Installer yalnızca worker'ları sayar.
- b) Installer, hyperthreading'i kapalı sayar.
- c) Installer'ın kota kontrolü bootstrap makinesini saymaz; kurulum anında bootstrap da çalıştığı için gerçek zirve 28'dir.
- d) 28, EBS birimlerinin vCPU karşılığını da içerir.

**A6.** (H2, H8) Altı AZ'li bir bölgede varsayılan düzende kurulum yapacaksınız. Hangi ifade doğrudur?

- a) Installer tek bir NAT gateway açar; EIP kotası sorun olmaz.
- b) Her AZ için bir NAT gateway ve bir Elastic IP gerekir; 6 EIP, bölge başına varsayılan 5 sınırını aştığı için kota artışı gerekir.
- c) Üç AZ'den fazlası kullanılmaz; kota sorunu yoktur.
- d) NAT gateway'ler EIP kullanmaz; yalnızca VPC kotası etkilenir.

**A7.** (H3) `install-config.yaml` içinde `platform.aws.userTags` altında `expires` değeri neden `"2026-12-09"` biçiminde **tırnak içinde** yazılır?

- a) Tırnak, değeri AWS'ye şifreli gönderir.
- b) Etiketler yalnızca sayısal olabilir.
- c) Tırnaksız tarih YAML'da bir tarih ayrıştırma hatası üretir ve dosya hiç okunmaz.
- d) Tırnaksız bir tarih YAML'da metin değil tarih türü olarak okunabilir; etiket değerleri ise metin olmalıdır.

**A8.** (H3) `openshift-install create manifests` hakkında hangisi doğrudur?

- a) AWS'de kaynak oluşturmaz; ama kimlik bilgisi ister, salt okunur doğrulama sorguları yapar ve `install-config.yaml` dosyasını tüketir, bu yüzden yedeği önce alınır.
- b) VPC ve NAT gateway'leri oluşturur, makineleri açmaz.
- c) Kimlik bilgisi istemez; tamamen çevrimdışı çalışır.
- d) `install-config.yaml` dosyasını değiştirmeden bırakır; yedek gerekmez.

**A9.** (H4) LAB-17-06'da kurulum sürerken iş istasyonunun (ve `tmux` oturumunun) açık kalması neden önerilir?

- a) `tmux` kapanırsa AWS kimlik anahtarı geçersiz olur.
- b) 4.22 ve 5.0 installer'ı AWS altyapısını iş istasyonunda çalışan geçici bir yerel Cluster API ortamıyla (geçici `kube-apiserver` ve `etcd`) oluşturur; bu süreç kesilirse kurulum yarıda kalır.
- c) Bootstrap makinesi iş istasyonunda çalışır.
- d) Route 53 kayıtları yalnızca iş istasyonu açıkken yayılır.

**A10.** (H5) Çalışan cluster'daki worker EC2 instance'larını kim oluşturur?

- a) Installer, Terraform ile kurulum sırasında.
- b) Cloud Credential Operator.
- c) Cluster içindeki Machine API; kurulum manifest'lerindeki `MachineSet`'lerden.
- d) Ingress Operator.

**A11.** (H6) LAB-17-08'de `destroy cluster` çalıştırmadan önce `metadata.json` neden ayrı bir dizine kopyalanır?

- a) Dosya, `destroy cluster` tarafından salt okunur açıldığı için bozulabilir.
- b) `aws-orphan-scan.sh` yalnızca kopyadan okuyabilir, orijinal dosyayı okuyamaz.
- c) `metadata.json` AWS erişim anahtarını içerir ve silinmesi gerekir.
- d) Başarılı bir `destroy cluster` kurulum dizinindeki `metadata.json` dahil küme varlıklarını siler; yetim taraması `infraID` bilgisine ihtiyaç duyar.

**A12.** (H7) Kurulum bootstrap aşamasında zaman aşımına uğradı ve bootstrap makinesi hâlâ çalışıyor. Log paketi toplamak için hangi komut kullanılır?

- a) `openshift-install gather bootstrap --dir <dizin>`
- b) `oc adm must-gather`
- c) `openshift-install destroy cluster --dir <dizin>`
- d) `aws-orphan-scan.sh --dir <dizin>`

---

## Bölüm B — Doğru / Yanlış (Gerekçesiyle)

Her ifade için **"Doğru"** veya **"Yanlış"** yazın ve **1–2 cümleyle gerekçelendirin**.

**B1.** (H6, H8) Cluster'ın EC2 makinelerini durdurursanız AWS faturası sıfırlanır.

**B2.** (H3, H4) `openshift-install create cluster` komutu yarıda kesilirse aynı kurulum dizininde tekrar çalıştırılarak kaldığı yerden sürdürülür.

**B3.** (H5) Bir worker instance'ını AWS konsolundan sonlandırırsanız `MachineSet` yerine kendiliğinden yeni makine açar.

**B4.** (H6, H8) `credentialsMode: Manual` ile `ccoctl aws create-all` kullandıysanız, `openshift-install destroy cluster` OIDC sağlayıcısını, S3 bucket'ını ve IAM rollerini de siler.

---

## Bölüm C — Komut Yazma

Yalnızca M17 modülünde öğretilen komut ve seçenekleri yazın. Prompt işareti (`$`) kullanmayın. Oturum dosyası kaynaklanmış (`source ~/ocp-install/aws-session.env`) ve `AWS_REGION`, `BASE_DOMAIN`, `CLUSTER_NAME`, `INSTALL_DIR`, `REPO_DIR` değişkenleri tanımlı kabul edin.

**C1.** (H2) Kurulum kimliğini hazırlıyorsunuz. Komutları yazın:
- (a) `ocp-installer` IAM kullanıcısını `course=openshift-m17` etiketiyle oluşturan komut (yönetici profili `<yonetici-profiliniz>`);
- (b) bu kullanıcıya `AdministratorAccess` ilkesini bağlayan komut;
- (c) etkin kimliğin ARN değerini kısa çıktıyla gösteren komut;
- (d) `ocp-installer` kullanıcısına bağlı ilkelerin adlarını listeleyen komut.

**C2.** (H2) Route 53 ve kota kontrolleri için komutları yazın:
- (a) `$BASE_DOMAIN` için NS kayıtlarını `1.1.1.1` genel çözücüsünden kısa çıktıyla sorgulayan;
- (b) `$R53_NS` değişkenindeki Route 53 ad sunucusundan `$BASE_DOMAIN` SOA kaydını kısa çıktıyla sorgulayan;
- (c) `ec2` hizmetinin `L-1216C47A` kotasının uygulanan değerini `$AWS_REGION` bölgesinde `Quota.[ServiceCode,QuotaCode,Value,QuotaName]` alanlarıyla metin olarak gösteren;
- (d) `aws-preflight.sh` betiğini `--region`, `--base-domain` ve `--cluster-name` ile çalıştıran.

**C3.** (H4, H7) Kurulum dizini `$INSTALL_DIR`. Komutları yazın:
- (a) `--log-level=info` ve parola basılmasını engelleyen bayrakla cluster'ı kuran;
- (b) bootstrap'ın bitmesini `--log-level=info` ile bekleyen;
- (c) kurulum logunu yalnızca aşama ve hata satırlarıyla, "Install complete!" veya fatal satırında duracak şekilde izleyen (`install-watch.sh`);
- (d) bootstrap aşamasında takılan kurulum için log paketi toplayan.

**C4.** (H5, H6) Kurulumdan sonra ve imhadan önce. Komutları yazın:
- (a) `openshift-machine-api` namespace'indeki `MachineSet` nesnelerini (`machinesets.machine.openshift.io`) listeleyen;
- (b) aynı namespace'teki `Machine` nesnelerini (`machines.machine.openshift.io`) `-o wide` ile listeleyen;
- (c) aynı namespace'te `MachineHealthCheck` tanımlı olup olmadığını `machinehealthchecks.machine.openshift.io` ile gösteren;
- (d) `metadata.json` dosyasını `~/ocp-install/aws-scan/metadata.json` konumuna kopyalayan ve ardından cluster'ı `--log-level=info` ile imha eden iki komut.

---

## Bölüm D — Sorun Giderme Senaryoları

Her alt soruyu gerekçesi ve ilgili kontrol/çözüm adımlarıyla yanıtlayın.

**D1.** (H7, H2, H8) Yeni açılmış bir AWS hesabında, `eu-central-1` bölgesinde `install-config.aws-default.yaml` ile kurulum başlatıyorsunuz. `aws-preflight.sh` çalıştırılmamıştı. Hemen şu hata geliyor (Örnek çıktı):

```text
ERROR failed to fetch Cluster: failed to fetch dependency of "Cluster": failed to generate asset "Platform Quota Check": error(MissingQuota): ec2/L-1216C47A is not available in eu-central-1 because the required number of resources (24) is more than remaining quota of 16
```

Kurulum dizininde `metadata.json` yoktur.

Yanıtlayın:
- a) Hangi kota ve hangi hesapla 24 çıkar (varsayılan dosyadaki instance tiplerini ve replica sayılarını kullanın)?
- b) LAB-17-04'te aynı dosya için 28 hesaplanmıştı; 4 vCPU'luk fark nedir ve bu fark kota artışı talebinde neden önemlidir?
- c) AWS'de ücretli bir kaynak oluşturuldu mu? Bunu hangi bilgiden anlarsınız?
- d) Üç farklı düzeltme yolu yazın ve bir dahaki sefere hangi betikle bu hata kurulumdan önce yakalanırdı?

**D2.** (H6, H7) Bir ekip dün `metadata.name: ocp` ile cluster kurmuş ve "sildik" diyor; ama `destroy cluster` çalıştırılmamış, kurulum dizinini "yer kaplıyor" diye silmişler. Bugün aynı adla yeniden kurmak istiyorlar ve şu hatayı alıyorlar (Örnek çıktı):

```text
ERROR failed to fetch Cluster: failed to fetch dependency of "Cluster": failed to generate asset "Platform Provisioning Check": baseDomain: Invalid value: "aws.example.com": the zone already has record sets for the domain of the cluster: [api.ocp.aws.example.com. (A), *.apps.ocp.aws.example.com. (A)]
```

Yanıtlayın:
- a) Asıl sorun DNS midir? Hesapta başka neler kalmış ve ücretleniyor olabilir (en az dört kaynak türü yazın)?
- b) `metadata.json` elinizde yokken `infraID`'yi nasıl bulursunuz ve yetim kaynakları hangi betik ve seçeneklerle listelersiniz?
- c) Bulunan kalıntıları nasıl silersiniz? Silmeden önce hangi güvenlik adımını uygularsınız?
- d) Bu durumun tekrarını önleyen iki alışkanlık yazın.

---

## Bölüm E — Mülakat Soruları

Her soruya 1–2 dakikalık sözlü teknik mülakat cevabı verir gibi, somut kavram ve gerekçelerle yanıtlayın.

**E1.** (H1, H2) "AWS'de IPI kurulumu için hangi hesap hazırlıkları gerekir? Neden ayrı bir IAM kullanıcısı ve neden `AdministratorAccess`?"

**E2.** (H2, H8) "Altı AZ'li bir bölgede varsayılan kurulum kaç NAT gateway ve kaç Elastic IP ister? Varsayılan kota yeter mi? vCPU kotası için installer'ın kontrolü ile gerçek zirve arasındaki fark nedir?"

**E3.** (H3, H6, H8) "Mint, passthrough ve Manual + STS kiplerini karşılaştırın. STS'de imhadan sonra ne kalır ve nasıl temizlenir?"

**E4.** (H5) "Worker makinelerini installer mı oluşturur? `*.apps` kaydını kim yazar? Bir worker instance'ını konsoldan sonlandırırsak ne olur?"

**E5.** (H6) "`destroy cluster` başarıyla bitti. İşiniz bitti mi? Sonra ne yaparsınız?"

**E6.** (H8) "Bir müşteri için IPI, UPI ve ROSA arasında nasıl seçim yaparsınız? Private cluster neden mevcut bir VPC ister ve installer'ı nereden çalıştırırsınız?"
