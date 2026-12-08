# LAB-05-03 — Vaka Çalışması: Hangi Ürün, Hangi Ortam?

Bu labda üç kısa senaryo için Red Hat ailesinden (ve topluluk alternatiflerinden) uygun ürünü ve öğrenme ortamını seçer, her seçimi en az iki gerekçeyle savunan kısa bir karar notu yazarsınız. Hiçbir cluster ve hesap işlemi yoktur; tek doğru cevap da yoktur. Değerlendirilen, gerekçelerinizin doğruluğu ve tutarlılığıdır.

| | |
|---|---|
| **Modül** | M05 — Red Hat Ekosistemi ve OpenShift'e Giriş |
| **Seviye** | Seviye 1 |
| **Süre** | ~15 dk (+ isteğe bağlı 10 dk challenge) |
| **Uyumlu ortamlar** | Ortam gerekmez: kâğıt veya bir Markdown dosyası |
| **Gerekli yetki** | — |
| **Öğrenci başına ortam** | Yok (bireysel veya 2–3 kişilik gruplar) |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Verilen bir senaryo için uygun ürünü ve öğrenme ortamını **seçebileceksiniz** (H6).
- Seçiminizi destek, işletim sorumluluğu, maliyet ve donanım gibi somut etkenlerle **gerekçelendirebileceksiniz**.
- Ürün adlarını ve koşullarını (ücretsiz, abonelikli, değerlendirme, topluluk) doğru **kullanabileceksiniz** (H1, H3).

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** challenge (karar çalışması)
- **Okuma:** 3 dk · **Yazma:** 10 dk · **Kendi kendine kontrol:** 2 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 5.3, 5.4, 5.6.4, 5.7 ve 12. bölümlerini okudunuz.
- [ ] LAB-05-01'deki portal tablonuz elinizin altında (kaynak göstermek için).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| Kâğıt / herhangi bir metin düzenleyici | DOCUMENTED | Yok |

## Senaryo

Bir eğitim ve danışmanlık ekibinde stajyer olarak çalışıyorsunuz. Ekip lideri size aynı gün gelen üç talebi veriyor ve her biri için "ne önerirsin, neden?" diye soruyor. Her talep için bir ürün veya ortam seçecek, en az iki gerekçe, bir risk ve seçmediğiniz bir seçeneğin gerekçesini yazacaksınız.

> **Not — Kurallar:** (1) Yalnızca ders notunda doğrulanmış koşulları kullanın; emin olmadığınız bir koşulu "doğrulanmalı" diye işaretleyin. (2) Fiyat yazmayın; "ücretsiz", "abonelik", "bulut faturası" düzeyinde kalın. (3) Bir öneri birden fazla ürün içerebilir (ör. "öğrenme için X, üretim için Y").

## Adımlar

### Adım 1 — Karar notu dosyasını oluşturun

```bash
mkdir -p ~/m05
cat > ~/m05/decision-note.md <<'EOF'
# Karar notu (LAB-05-03)

Tarih:

## Senaryo 1 — Bütçesiz öğrenci, 8 GB RAM'li dizüstü

- Seçtiğim ürün / ortam:
- Gerekçe 1:
- Gerekçe 2:
- Bu seçimin riski veya sınırı:
- Seçmediğim bir seçenek ve nedeni:

## Senaryo 2 — VMware'den çıkmak isteyen kurum

- Seçtiğim ürün / ortam:
- Gerekçe 1:
- Gerekçe 2:
- Bu seçimin riski veya sınırı:
- Seçmediğim bir seçenek ve nedeni:

## Senaryo 3 — AWS'de hızlı başlamak isteyen girişim

- Seçtiğim ürün / ortam:
- Gerekçe 1:
- Gerekçe 2:
- Bu seçimin riski veya sınırı:
- Seçmediğim bir seçenek ve nedeni:

## Kontrol

- [ ] Her senaryoda en az iki gerekçe var.
- [ ] Kullandığım her koşul (süre, ücret, destek) ders notundaki "Ücretsiz mi?" tablosuna veya resmî bir kaynağa dayanıyor.
- [ ] Notta hesap bilgisi, e-posta adresi veya sır yok.
EOF
```

**Açıklama:** `cat > DOSYA <<'EOF' ... EOF`, iki `EOF` satırı arasındaki şablonu dosyaya yazar. Terminal kullanmak istemiyorsanız şablonu kâğıda veya herhangi bir düzenleyiciye kopyalayın. Şablonun hazır kopyası kurs reposunda `modules/M05-redhat-ecosystem-openshift-intro/labs/files/lab-05-03/decision-note.md` dosyasındadır.

**Doğrulama:** `cat ~/m05/decision-note.md` üç senaryo başlığını gösteriyor.

### Adım 2 — Senaryoları okuyun ve karar verin

Her senaryonun altında, karar verirken kullanabileceğiniz **doğrulanmış bilgiler** vardır. Bunların dışında bir koşul kullanırsanız kaynağını yazın.

#### Senaryo 1 — Bütçesiz öğrenci, 8 GB RAM'li dizüstü

Elif bilgisayar mühendisliği son sınıf öğrencisi. 8 GB RAM'li, 4 çekirdekli bir dizüstü bilgisayarı var. Kredi kartı yok; para harcayamaz. İki ay içinde OpenShift'te uygulama dağıtmayı (Deployment, Service, Route, build) öğrenmek ve CV'sine bir proje eklemek istiyor. Sonraki aşamada "yönetici tarafını" da merak ediyor.

Kullanabileceğiniz bilgiler:

- Developer Sandbox: ücretsiz, kredi kartı istemez, telefon doğrulaması ister; 30 gün; işinizi deneme bitmeden dışa aktarıp bir sonraki 30 günlük denemede içe aktarabileceğiniz belirtilir; cluster-admin yok; kesintisiz 12 saat çalışan Pod'lar silinir.
- OpenShift Local: indirme ücretsiz (Red Hat Developer üyeliği + pull secret); `openshift` preset'i en az 4 fiziksel CPU çekirdeği ve **10.5 GB** bellek ister (`versions.yaml`). `kubeadmin` ile cluster-admin yetkisi verir.
- Podman + `kind` (M04): ücretsiz, hafif; ama OpenShift değil, upstream Kubernetes.
- Google Cloud ücretsiz deneme: 90 gün geçerli 300 USD kredi (`versions.yaml`); kayıt için ödeme bilgisi ister (bu kursun ENV-01 kılavuzuna bakın); kredi bitince veya süre dolunca ücret doğabilir.

#### Senaryo 2 — VMware'den çıkmak isteyen kurum

Bir lojistik şirketinin kendi veri merkezinde yaklaşık 150 Linux ve 20 Windows sanal makinesi var; hepsi VMware vSphere üzerinde. Lisans yenilemesi 18 ay sonra. Aynı ekip, yeni geliştirilen uygulamaları container olarak çalıştırmak da istiyor. Üretim için **destek şart**; veri şirket dışına çıkmamalı. Ekipte Linux bilgisi orta düzeyde. Yönetim "önce denemek" istiyor.

Kullanabileceğiniz bilgiler:

- OpenShift Virtualization: upstream KubeVirt tabanlı; ayrı bir ürün değil, kendi yönettiğiniz OpenShift aboneliklerine dahil.
- OpenShift Virtualization Engine (OVE): yalnızca VM çalıştırmak için paket; abone olunan host'larda sınırsız VM, ama container olarak uygulama çalıştırma hakkı yok. 60 günlük, kendi kendine destekli denemesi var.
- OpenShift Container Platform: 60 günlük, kendi kendine destekli denemesi var; deneme bitişindeki davranış doğrulanmadı.
- Red Hat Virtualization (RHV) 4.4: ömür sonu 2026-08-31.
- OpenShift Virtualization gerçek donanım sanallaştırması ister; bulut VM'lerinde iç içe sanallaştırma üzerinde desteklenmez.
- VM'leri taşımak için Migration Toolkit for Virtualization kursta M26'da anlatılır.
- Windows konuk işletim sistemlerinin lisansı Microsoft'un koşullarına bağlıdır; bu modülde ayrıntılı ele alınmaz.

#### Senaryo 3 — AWS'de hızlı başlamak isteyen girişim

Altı kişilik bir girişimin bütün altyapısı zaten AWS'de. Ekipte platform veya Kubernetes yöneticisi yok; hepsi uygulama geliştirici. Üç ay içinde ilk müşteriye canlı bir hizmet açmaları gerekiyor; gece nöbeti tutacak kimse yok. Yatırımcılar "kurumsal destekli bir platform" istiyor. Ekip OpenShift'i hiç kullanmadı.

Kullanabileceğiniz bilgiler:

- Red Hat OpenShift Service on AWS (ROSA): AWS ve Red Hat tarafından birlikte işletilir ve desteklenir; cluster yönetimi Red Hat SRE ekibince yapılır; maliyet ROSA hizmet ücreti + AWS altyapı ücretinden oluşur; hosted control planes ve classic architecture seçenekleri var.
- Kendi yönettiğiniz OpenShift Container Platform: AWS üzerine kendiniz kurabilirsiniz (M18); kurulum, güncelleme ve işletim sizin sorumluluğunuzda.
- OKD: topluluk destekli; Red Hat destek hattı yok.
- Developer Sandbox: ekipteki her geliştirici kendi hesabıyla, ücretsiz, 30 günlük öğrenme ortamı açabilir; bireysel haktır, ekip hesabı değildir.

### Adım 3 — Notunuzu kendiniz kontrol edin

Şablonun sonundaki üç kutuyu işaretleyin. Ardından her senaryo için şu soruları sorun:

1. Önerim senaryodaki **kısıtların hepsine** uyuyor mu (bütçe, donanım, destek, veri konumu, ekip)?
2. Kullandığım her koşul ders notunda var mı? Yoksa kaynağını yazdım mı veya "doğrulanmalı" dedim mi?
3. "Seçmediğim seçenek" satırında gerçekten **makul** bir alternatifi mi reddettim, yoksa kolay bir hedefi mi?

**Doğrulama:** Üç senaryonun her birinde: seçim + en az iki gerekçe + bir risk + reddedilen bir seçenek. Kontrol kutuları işaretli.

## Doğrulama

| Ölçüt | Beklenen |
|---|---|
| Eksiksizlik | Üç senaryonun beş satırı da dolu |
| Doğruluk | Ürün adları resmî adlarıyla veya ders notundaki kısaltmalarla doğru kullanılmış; koşullar ders notuyla tutarlı |
| Tutarlılık | Gerekçeler senaryodaki kısıtlara doğrudan bağlanıyor (ör. "8 GB bellek, OpenShift Local'ın 10.5 GB alt sınırının altında") |
| Dürüstlük | Doğrulanmamış bir koşul "doğrulanmalı" diye işaretli; fiyat yok |
| Gizlilik | Notta hesap bilgisi, e-posta veya sır yok |

Notunuz eğitmen tarafından bir değerlendirme ölçeğiyle (rubric) puanlanır (`instructor/rubric.md`). Tek doğru cevap aranmaz; aynı senaryoya farklı seçimler, gerekçeleri tutarlıysa tam puan alabilir.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| "OKD, OpenShift'in ücretsiz deneme sürümüdür" gerekçesi | OKD ile değerlendirme aboneliği karıştırılıyor | Ders notu 5.1 ve 5.3: OKD ayrı bir topluluk dağıtımıdır; OpenShift denemesi 60 günlük değerlendirme aboneliğidir |
| Bütçesiz öğrenciye ROSA veya GCP önerip maliyeti yazmamak | Ücretli hizmetin maliyeti gözden kaçıyor | "Ücretsiz mi?" tablosu (5.7); ücretli bir seçenek öneriyorsanız riski açıkça yazın |
| 8 GB'lık bilgisayara OpenShift Local önermek | Donanım alt sınırı kontrol edilmedi | `openshift` preset'i en az 10.5 GB bellek ister |
| VMware senaryosunda RHV önermek | RHV'nin ömür sonu atlandı | RHV 4.4: 2026-08-31 |
| VMware senaryosunda bulut VM'lerinde iç içe sanallaştırma önermek | Destek durumu kontrol edilmedi | OpenShift Virtualization iç içe sanallaştırma üzerinde desteklenmez |
| ROSA'yı "ayrı bir Kubernetes ürünü" olarak anlatmak | Yönetilen hizmet ile ürün karıştırılıyor | ROSA, OpenShift'in AWS'de yönetilen biçimidir; aynı `oc`, aynı API'ler |
| Developer Sandbox'ı girişimin üretim ortamı olarak önermek | Sandbox'ın amacı ve sınırları atlandı | 30 gün, paylaşımlı, 12 saat Pod sınırı; üretim için değildir |
| Developer Subscription'ı kurumun üretim sunucuları için önermek | Bireysel abonelik koşulları atlandı | Koşullar: bireysel kullanım, kurum adına kullanılamaz |

## Temizlik

Bu labda hiçbir kaynak oluşturulmadı. `~/m05/decision-note.md` dosyasını saklayın; mini projede (kişisel ürün haritası) ve quiz hazırlığında işinize yarar. Bir repoya koyacaksanız Adım 3'teki gizlilik kutusunun işaretli olduğundan emin olun.

## Challenge

1. **Dördüncü senaryoyu kendiniz yazın:** Bir bankanın internet bağlantısı olmayan (kapalı ağ) bir veri merkezinde OpenShift kurmak istediğini düşünün. Bu senaryo için hangi ek soruları sorardınız? En az üç soru yazın (ipucu: image'lar ve Operator katalogları nereden gelecek, güncellemeler nasıl taşınacak, pull secret'ın rolü ne olur).
2. **Rol değişimi:** Senaryo 3'teki girişim için önerinizin tam tersini (ör. ROSA önerdiyseniz kendi yönettiğiniz OpenShift'i) savunan iki gerekçe yazın. Hangi koşullar altında bu karşı öneri daha doğru olurdu?

**İpucu 1:** Ders notu 5.6.6 (registry'ler) ve 5.6.9 (katalog image'ları `registry.redhat.io`'dadır). Kapalı ağ kurulumu M16'da anlatılır.
**İpucu 2:** Ders notu 12, ikinci madde: veri konumu, ekip büyüklüğü, mevcut bulut taahhütleri.

(Çözüm ve örnek cevaplar: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Okuma ~3 dk, yazma ~10 dk, kontrol ~2 dk. Sınıfta 2–3 kişilik gruplarla yapıp her gruptan bir senaryoyu 1 dakikada sunmasını isteyebilirsiniz (+10 dk).
- **Tek doğru cevap yok:** Bunu baştan söyleyin. Puanlama gerekçe kalitesine göredir (`instructor/rubric.md`). Örnek cevaplar `instructor/challenge-solutions.md` dosyasındadır; öğrenciler yazmadan önce paylaşmayın.
- **Tartışma sorusu:** "Kubernetes ücretsizken bir kurum neden OpenShift'e para verir?" Senaryo 2 ve 3'ün cevaplarını bu soruya bağlayın: destek, yaşam döngüsü, işletim sorumluluğu.
- **Beklenen yanılgılar:** OKD = ücretsiz OpenShift; ROSA/ARO ayrı ürün; Developer Subscription'ın kurumda kullanılabileceği; 8 GB ile OpenShift Local; RHV önerisi. Bunları sunumlar sırasında yakalayın ve ders notundaki ilgili bölüme yönlendirin.
- **Gizlilik:** Gruplar notlarını ortak bir belgeye yazıyorsa içinde hesap bilgisi olmadığını hatırlatın.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-07 |
| Ortam | Gerekmez |
| Ürün sürümleri | — |
| Kanıt | — (bir öğrenci notu örneği, sırlardan arındırılmış olarak `evidence/LAB-05-03/` altına eklenebilir) |
| Açık engeller | Değerlendirme ölçeği (`instructor/rubric.md`) ve örnek cevaplar (`instructor/challenge-solutions.md`) henüz yazılmadı |

## Kaynaklar

- Ders notu bölüm 5.3, 5.4, 5.6.4, 5.7, 12 ve bunların kaynakları (bölüm 15) — 2026-12-07
- OpenShift Local preset'lerinin bellek ve CPU alt sınırları: `versions.yaml` → `openshift_local.presets`; <https://crc.dev/docs/installing/> — 2026-12-07
- Google Cloud ücretsiz deneme: `versions.yaml` → `gcp_account_facts`; <https://docs.cloud.google.com/free/docs/free-cloud-features> — 2026-12-07
- ROSA: <https://docs.aws.amazon.com/rosa/latest/userguide/what-is-rosa.html> — 2026-12-07
- OpenShift Virtualization SSS: <https://www.redhat.com/en/resources/openshift-virtualization-faq> — 2026-12-07
- Red Hat denemeleri: <https://www.redhat.com/en/products/trials> — 2026-12-07
