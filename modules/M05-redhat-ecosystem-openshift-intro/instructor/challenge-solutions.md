# M05 — Challenge Çözümleri ve Cevap Anahtarı

Bu dosya, M05'teki lab challenge'larının örnek çözümlerini, LAB-05-01 tablosunun cevap anahtarını, LAB-05-03'ün model cevaplarını, README bölüm 12'deki gerçek hayat senaryosunun ve bölüm 14'teki mülakat sorularının örnek yanıtlarını içerir. Öğrencilerle paylaşılmaz; önce lablardaki ipuçlarını kullanmalarını isteyin.

Bölüm 4'teki (LAB-05-02 Challenge 1–4) ENV-01 çıktıları 2026-12-10'da kursun GCP VM'inde (OpenShift Local 5.0.0) yapılan provadandır ve "Gerçek çıktı" diye işaretlidir; görüntüler `images/` altındadır (öğrenci dosyasında yoktur). Diğer bütün çıktılar **örnek çıktıdır** (durum: DOCUMENTED). UID'ler, Pod adları, Route adları ve bazı hata metinleri sizin ortamınızda farklı olacaktır. Bütün koşullar (süre, ücret, destek) README'den alınmıştır ve **2026-12-07** tarihinde doğrulanmıştır; ders öncesi yeniden doğrulamada (`notes.md` bölüm 6.1) değişen bir koşul varsa bu dosya da güncellenir. "Doğrulanmalı" diye işaretlenen davranışlar ilk provada `field-notes.md`'ye işlenecektir.

## İçindekiler

1. README bölüm 12 — Gerçek hayat senaryosu: model yanıt
2. README bölüm 14 — Mülakat soruları: model yanıtlar
3. LAB-05-01 — "Nerede ne var" tablosu cevap anahtarı ve challenge
4. LAB-05-02 — Challenge 1–4
5. LAB-05-03 — Karar notu: model cevaplar ve tutarlılık ölçütü
6. LAB-05-03 — Challenge 1–2

---

## 1. README bölüm 12 — Gerçek hayat senaryosu: model yanıt

Sınıfta tartışma olarak işlenir (`notes.md` bölüm 1, 2:55). Üç soruyu sırayla tahtaya yazın, her biri için sınıftan **karar etkeni** toplayın, ardından aşağıdaki özü tamamlayın. Hedef doğru ürünü söyletmek değil, kararın hangi sorulara bağlı olduğunu gösterebilmektir.

**Soru 1 — "OKD ücretsiz; OpenShift'e neden para verelim?"**

- İkisi aynı kod tabanına dayanır; fark üründe değil, **çevresindedir**: OKD topluluk desteklidir (destek hattı yok), node'larında SCOS çalışır, sürüm takvimi topluluğa bağlıdır. OpenShift'te Red Hat aboneliği destek, yayımlanmış yaşam döngüsü (ör. 4.22 EUS), sertifikasyon ve güncellenmiş içerik verir (README 5.1).
- OKD'de Red Hat'e özgü Operator içeriğini Red Hat pull secret'ı ile çekmek Red Hat Hizmet Koşullarının ihlalidir (README 5.3).
- Karar etkenleri: üretimde destek ve yaşam döngüsü ihtiyacı; sertifikalı yazılım ihtiyacı (Ecosystem Catalog); ekibin kendi başına sorun çözme kapasitesi; denetim ve uyumluluk gereksinimleri.
- **Öz:** Laboratuvar, eğitim ve topluluğa katkı için OKD; destekli üretim için OpenShift.

**Soru 2 — "Kendi veri merkezimizde mi, ROSA gibi yönetilen bir hizmet mi?"**

- Kendi yönettiğiniz OpenShift: kurulum, güncelleme, yedekleme ve izleme ekibinizde; veri ve donanım kontrolü tamamen sizde.
- ROSA/ARO: cluster'ı Red Hat ve bulut sağlayıcısı işletir (ROSA'da cluster yönetimi Red Hat SRE ekibindedir); ücret = hizmet ücreti + altyapı ücreti (ROSA) veya Azure faturası (ARO). 7/24 platform ekibi ihtiyacı azalır.
- Karar etkenleri: verinin nerede durması gerektiği, ekip büyüklüğü, mevcut bulut taahhütleri, ağ gecikmesi ve bağlantı gereksinimleri.
- **Öz:** "Kim işletecek?" ve "Veri nerede durmalı?" soruları belirleyicidir; teknik olarak iki yol da aynı OpenShift'tir.

**Soru 3 — "VMware lisans yenilememiz yaklaşıyor; VM'leri de aynı platforma taşıyabilir miyiz?"**

- OpenShift Virtualization ayrı bir ürün değildir; OpenShift aboneliklerine dahildir ve VM'leri container'larla aynı platformda çalıştırır. Yalnızca VM çalıştırılacaksa OpenShift Virtualization Engine (OVE) paketi vardır; OVE ile container olarak uygulama çalıştırılamaz (README 5.3, 5.4).
- Gerçek donanım sanallaştırması gerekir; bulut VM'lerinde iç içe sanallaştırma üzerinde desteklenmez.
- RHV kullanan bir kurum için konu "seçim" değil "zorunluluk"tur: RHV 4.4'ün ömrü 2026-08-31'de bitti.
- **Öz:** VM'ler ve yeni container uygulamaları birlikteyse OpenShift + OpenShift Virtualization; yalnızca VM'ler ise OVE değerlendirilebilir. Taşıma aracı Migration Toolkit for Virtualization (M26).

**Tartışmayı kapatırken söyleyin:** "Doğru ürünü 'hangisi en iyi' sorusu değil; destek, işletim sorumluluğu, veri konumu ve maliyet sorularının bu kurum için cevabı seçer." (README 12, kök nokta.) Bu, LAB-05-03'ün değerlendirme mantığıdır.

**Kabul edilmeyecek yanıtlar:** "OKD de aynı, destek gerekmez" (destek ihtiyacını sormadan); "ROSA ayrı bir Kubernetes ürünü"; "VM'leri RHV'ye taşıyalım"; "Bulutta iç içe sanallaştırmayla VM'leri çalıştırırız" (desteklenmez).

---

## 2. README bölüm 14 — Mülakat soruları: model yanıtlar

İleri seviye bir yanıt beklenmez; aşağıdaki öz, Seviye 1 sonunda "Yeterli" bir yanıttır. Ayrıntı ilgili ileri modüllerde gelir.

| Soru | Model yanıtın özü | Bonus (iyi yanıt) |
|---|---|---|
| "Kubernetes ücretsizken bir kurum neden OpenShift'e para öder?" | Red Hat yazılımı değil aboneliği satar: destek, yayımlanmış yaşam döngüsü (EUS), sertifikasyon, güncellenmiş içerik ve kimlik doğrulamalı registry erişimi. Ayrıca kurulum, güncelleme, Web Console, Route, build, registry, OLM, OAuth ve izleme hazır gelir (README 5.5). | Upstream Kubernetes alt sürümünün ~1 yıl yama aldığını ve aynı anda son üç alt sürümün sürdürüldüğünü söylemek (README 5.1). |
| "OKD ile OpenShift arasındaki fark nedir?" | OKD, OpenShift'e güç veren topluluk dağıtımıdır: topluluk desteği, SCOS node'ları, kendi sürüm takvimi. OpenShift Red Hat aboneliğiyle desteklenir, node'larında RHCOS çalışır. OKD "ücretsiz deneme" değildir. | OKD'de Red Hat pull secret'ı ile Red Hat'e özgü içerik çekmenin koşullara aykırı olduğunu bilmek. |
| "ROSA ile kendi kurduğunuz OpenShift arasında kim neyden sorumludur?" | ROSA'yı AWS ve Red Hat birlikte işletir ve destekler; cluster yönetimi Red Hat SRE ekibindedir; siz uygulamalarınızdan sorumlusunuz. Kendi kurduğunuz OpenShift'te kurulum, güncelleme, yedekleme ve izleme sizdedir. ROSA'da maliyet hizmet ücreti + AWS altyapı ücretidir. | İki mimariyi (hosted control planes ve classic architecture) adıyla anmak. Ayrıntılı sorumluluk matrisi bu modülde verilmedi; "doğrulamam gerekir" demek dürüst bir yanıttır. |
| "OpenShift'te container'lar neden root olarak çalışmaz?" | Varsayılan SCC (`restricted-v2`) container'ı projeye ayrılmış aralıktan rastgele, root olmayan bir UID ile çalıştırır; root isteyen Pod reddedilir. Container root grubunun (`gid=0`) üyesidir; bu yüzden image'da yazılacak dizinler gruba açılır (M03). | `openshift.io/sa.scc.uid-range` açıklamasını ve `restricted-v3`'ün `hostUsers: false` istediğini anmak; SCC gevşetmenin bir güvenlik kararı olduğunu söylemek. |
| "Pull secret sızarsa ne yaparsınız?" | Sızmış kabul ederim; "How to request pull-secret rotation" makalesindeki yoldan yeni bir pull secret isterim; sızdığı yerden (repo, sohbet, belge) kaldırırım; kurduğum cluster'larda güncellerim: OpenShift'te `openshift-config` namespace'indeki `pull-secret` Secret'ı (cluster-admin), OpenShift Local'da `crc config set pull-secret-file`. | Repoya girdiyse silmenin yetmediğini, commit geçmişinde kaldığını bilmek. Yenileme adımlarının bu modülde doğrulanmadığını söylemek. |

---

## 3. LAB-05-01 — "Nerede ne var" tablosu cevap anahtarı ve challenge

### 3.1 Cevap anahtarı

Menü yolları ve bazı sayfa başlıkları **doğrulanmadı**; öğrencinin yazdığı menü yolu farklı olabilir. Değerlendirmede **site** ve **adres** sütunlarına bakın; öğrenci aynı sayfaya başka bir menüden ulaştıysa kabul edin.

| # | Aradığı şey | Site | Beklenen adres (README 5.6.5–5.6.8) | Not sütununda beklenen |
|---|---|---|---|---|
| 1 | `oc` CLI indirme sayfası | Hybrid Cloud Console | `https://console.redhat.com/openshift/downloads` | Kendi işletim sistemi/mimarisine uygun kombinasyon (ör. Linux x86_64; Mac Apple Silicon için macOS arm64). GCP VM'i için Linux x86_64. Ayna: `mirror.openshift.com/pub/openshift-v4/clients/ocp/` da kabul. |
| 2 | OpenShift Local indirme sayfası | Hybrid Cloud Console | `https://console.redhat.com/openshift/create/local` | `crc` indirme alanı ve pull secret bölümü aynı sayfada. |
| 3 | Pull secret (yalnızca yeri) | Hybrid Cloud Console | `https://console.redhat.com/openshift/install/pull-secret` **veya** OpenShift Local sayfası | "İndirilmedi, kopyalanmadı." Açıklama notu varsa kabul. |
| 4 | Kurulum programı (Cluster Type) | Hybrid Cloud Console | `https://console.redhat.com/openshift/install` | Altyapı türleri, "Run it yourself", işletim sistemi/mimari sorusu. Belirli sürüm için ayna adresi de kabul. |
| 5 | OpenShift yaşam döngüsü sayfası | Customer Portal | Customer Portal'ın "Product Life Cycles" sayfalarından OpenShift Container Platform'unki | 4.22 bakım bitişi: **2027-12-31**; 5.0 tam destek bitişi: **2027-11-30** (2026-12-07 değerleri; ders öncesi yeniden doğrulamadaki değer geçerlidir). |
| 6 | Registry service account sayfası | Customer Portal | `https://access.redhat.com/terms-based-registry/` | "Yeni hesap oluşturulmadı." |
| 7 | "How to request pull-secret rotation" | Customer Portal | `https://access.redhat.com/solutions/6992996` | "Issue" bölümündeki durumlardan biri: güvenlik nedeniyle yeni bir pull secret gerekmesi. **İkinci durum bu modülde doğrulanmadı**; ilk provada eğitmen `field-notes.md`'ye yazar ve bu satır güncellenir. Çözüm bölümü kapalıysa "normal" notu kabul. |
| 8 | Abonelik listem | Customer Portal (abonelik yönetimi) veya Hybrid Cloud Console (abonelik bölümü) | Menüden bulunan sayfa | Yalnızca abonelik **adları** (ör. Developer Subscription for Individuals) veya "yok". Hesap/sözleşme numarası yazılmışsa gizlilik hatasıdır (aşağıya bakın). |
| 9 | `ubi10/httpd-24` katalog sayfası | Ecosystem Catalog | `catalog.redhat.com` üzerindeki image sayfası | Registry: `registry.access.redhat.com`; `10.3` etiketi var; mimariler (ör. `amd64`, `arm64`; tam liste doğrulanmadı); çekme talimatı. |
| 10 | RHEL ISO indirme sayfası | Red Hat Developer | `https://developers.redhat.com/products/rhel/download` | RHEL 10.3; kendi mimarisine uygun **DVD ISO** (x86_64 veya aarch64). Dosya adının biçimi doğrulanmadı; "RHEL 10.3 DVD ISO, x86_64" düzeyinde yazım yeterli. |
| 11 | Developer Sandbox sayfası | Red Hat Developer | `https://developers.redhat.com/developer-sandbox` | Bitiş tarihi veya kalan gün sayısı; etkin değilse "etkin değil". |

**Sözlü kontrolün yanıtları:**

- "Bir image'ın sertifikalı olup olmadığını nerede ararım?" → Ecosystem Catalog (catalog.redhat.com).
- "Bir çözüm makalesini nerede ararım?" → Customer Portal (access.redhat.com).
- "`oc`'u nereden indiririm?" → Önerilen: çalıştığınız cluster'ın Web Console'u → **?** → **Command Line Tools** (sürüm eşleşir); ayrıca Hybrid Cloud Console Downloads sayfası ve `mirror.openshift.com`.

**Gizlilik hataları (lab geçmiş sayılmaz, düzeltme istenir):** tabloda e-posta adresi, hesap/sözleşme/abonelik numarası, telefon, pull secret içeriği (`auths` gibi anahtarlar) veya bir kuruluş kimliği. Öğrenciye özel olarak bildirin; dosyayı düzeltmesini, bir repoya koyduysa commit geçmişini de temizlemesini isteyin. Pull secret içeriği yazılmışsa sızmış kabul edilir (bölüm 2, son satır).

### 3.2 Challenge

**1. RHV 4.4'ün ömür sonu tarihi ve portal**

- **Yanıt:** **2026-08-31** (uzatılmış ömür evresi ve ömür sonu). Tam destek 2022-08-31'de, bakım desteği 2024-08-31'de bitti.
- **Portal:** Customer Portal (access.redhat.com) → ürün yaşam döngüsü sayfası (`https://access.redhat.com/support/policy/updates/rhev`). Aynı veri Red Hat'in yaşam döngüsü API'sinde de vardır (README 15).
- **Değerlendirme:** Tarih ve Customer Portal yeterlidir. "Hybrid Cloud Console" veya "Ecosystem Catalog" yanıtı yanlıştır; bu, 5.6.5'teki "politika sayfası → access.redhat.com" kuralının tersidir.

**2. Sandbox'ta 12 saat çalışan Pod**

- **Yanıt:** Kesintisiz 12 saat çalışan Pod silinir; uygulamanın kendisi (Deployment vb.) kalır ve yerine yeni bir Pod açılır. (Ek bilgi: Linux VM'ler 1 saat kesintisiz çalıştıktan sonra kapatılır.)
- **Sayfa:** Developer Sandbox SSS sayfası (`https://developers.redhat.com/developer-sandbox/faq`).
- **Değerlendirme:** "Uygulama silinir" yanıtı yanlıştır; ayrımı (Pod gider, Deployment kalır) M04'teki Deployment–Pod ilişkisine bağlayan öğrenciye "İyi" geri bildirim verin.

**3. Ecosystem Catalog'da Google Cloud**

- **Beklenen:** Katalog ana sayfasındaki bulut sağlayıcıları kategorisinden Google Cloud'un sayfasına ulaşmak. Kategorinin tam adı (İngilizce arayüzdeki başlık) bu modülde **doğrulanmadı**; ilk provada `field-notes.md`'ye yazılacak.
- **Değerlendirme:** Öğrenci Google Cloud'un sağlayıcı sayfasını bulduysa ve gezindiği kategorinin adını yazdıysa kabul edin. Arama kutusundan doğrudan bulduysa da kabul edin, ama kategoriyi de sormasını isteyin.
- **Bağlantı kurun:** README 5.3'e göre OpenShift Dedicated, 4.22 ve 5.0 belgelerinde "Google Cloud üzerinde sunulan yönetilen OpenShift" olarak geçer; kursta kullanılmaz.

---

## 4. LAB-05-02 — Challenge 1–4

Komutlar ENV-01 (`oc`, `developer` kullanıcısı, `lab05` projesi) içindir. ENV-00 karşılıkları her challenge'ın altında.

### 4.1 Challenge 1 — 5 kopya: UID'ler aynı mı?

```bash
oc project lab05
oc scale deployment/web --replicas=5
oc rollout status deployment/web --timeout=120s
oc get pods -l app=web -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.containers[0].securityContext.runAsUser}{"\n"}{end}'
oc get project lab05 -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
```

**Açıklama:**

- `oc scale deployment/web --replicas=5`: Kopya sayısını 5'e çıkarır (buyurgan değişiklik; dosya hâlâ 3 der, M04 LAB-04-03).
- `{range .items[*]}...{end}`: JSONPath'te listedeki her Pod için aradaki şablonu tekrarlar; her satıra Pod adı, sekme (`\t`) ve `runAsUser` yazılır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (ara bekleme satırları çıkarıldı; provada sekme yerine iki boşluk kullanıldı, aralık Adım B4'te okunmuştu: `1001240000/10000`)

```text
deployment.apps/web scaled
deployment "web" successfully rolled out
web-6bb7d85c77-68wtk  1001240000
web-6bb7d85c77-99psw  1001240000
web-6bb7d85c77-rxwd2  1001240000
web-6bb7d85c77-s9d6g  1001240000
web-6bb7d85c77-sg9hg  1001240000
```

![LAB-05-02 Challenge 1: beş Pod, tek UID](images/LAB-05-02-challenge-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Beş Pod satırının hepsinde `1001240000`: Aynı projedeki bütün Pod'lar aynı UID'yi alıyor.

**Beklenen yanıt:** Beş Pod'un UID'si **aynıdır**. SCC (`restricted-v2`) UID'yi Pod'dan Pod'a rastgele seçmez; projenin `openshift.io/sa.scc.uid-range` aralığının **ilk** değerini atar. "Rastgele" sözcüğü projeler arası farkı anlatır (challenge 2). Aynı projedeki bütün Pod'lar aynı UID'yi paylaştığı için, aynı kalıcı birimi kullanan kopyalar dosyalara aynı kullanıcı olarak erişir.

**Geri alma:** `oc scale deployment/web --replicas=3` veya `oc apply -f web-deploy.yaml` (dosyadaki değer geri gelir). Temizlik bölümü zaten Deployment'ı siler.

**ENV-00:** Console'da Deployment sayfasındaki kopya sayısı okları; her Pod'un YAML'ında `runAsUser`. Sandbox kotası 5 kopyaya izin vermeyebilir (`exceeded quota`; doğrulanmalı). O durumda 4 kopya yeterlidir; sonuç aynıdır.

### 4.2 Challenge 2 — İkinci proje (`lab05b`), yalnızca ENV-01

```bash
cd ~/m05/lab-05-02
oc new-project lab05b
oc apply -f web-deploy.yaml
oc rollout status deployment/web --timeout=180s
oc exec "$(oc get pods -l app=web -o jsonpath='{.items[0].metadata.name}')" -- id -u
oc get project lab05b -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
oc get project lab05 -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
oc project lab05
```

**Açıklama:**

- `oc new-project lab05b` yeni projeyi oluşturur **ve sizi ona geçirir**. Bu yüzden sonraki `oc apply` `lab05b`'ye gider.
- `id -u` yalnızca sayısal UID'yi yazar.
- Son satır sizi `lab05`'e geri döndürür. **Öğrencilerin en sık unuttuğu adımdır**; unutulursa labın sonraki komutları ve Temizlik'teki `oc delete -f` yanlış projede çalışır.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (provada `-n lab05b` ile ve bütün Pod'ların `runAsUser` değeriyle; `oc new-project` ipucu metni ve bekleme satırları çıkarıldı)

```text
Now using project "lab05b" on server "https://api.crc.testing:6443".
deployment.apps/web created
deployment "web" successfully rolled out
web-6bb7d85c77-5ghq6  1001270000
web-6bb7d85c77-jrqr2  1001270000
web-6bb7d85c77-w9wjw  1001270000
1001270000/10000
1001240000/10000
Now using project "lab05" on server "https://api.crc.testing:6443".
```

![LAB-05-02 Challenge 2: iki proje, iki aralık](images/LAB-05-02-challenge-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `lab05b`'deki üç Pod `1001270000`: Yeni projenin UID'si.
2. **2 numaralı çerçeve** — `1001270000/10000`: `lab05b`'nin aralığı.
3. **3 numaralı çerçeve** — `1001240000/10000`: `lab05`'in aralığı; ikisi çakışmıyor.

**Beklenen yanıt:** İki projenin UID aralıkları ve dolayısıyla Pod UID'leri **farklıdır**. OpenShift her projeye ayrı, çakışmayan bir aralık ayırır; aynı image farklı projelerde farklı kullanıcılarla çalışır. Bu, projeler arasında dosya sistemi düzeyinde bir yalıtım katmanıdır (ör. paylaşılan bir depolamada bir projenin dosyaları diğerinin UID'sine ait olmaz). Aralıkların ardışık olması garanti değildir: provada `lab05` ile `lab05b` arasında iki aralık (`1001250000`, `1001260000`) atlandı; aynı kümede o sırada başka lab'ların projeleri de oluşturuluyordu.

**Temizlik:** Lab Temizlik bölümündeki `oc delete project lab05b --ignore-not-found` satırı bu projeyi siler.

### 4.3 Challenge 3 — `oc expose` ile ikinci Route

```bash
oc project lab05
oc expose service web --name web-plain
oc get route web web-plain
diff <(oc get route web -o yaml) <(oc get route web-plain -o yaml)
HOST2=$(oc get route web-plain -o jsonpath='{.spec.host}')
curl -s "http://$HOST2/"; echo
curl -sk -o /dev/null -w '%{http_code}\n' "https://$HOST2/"
```

**Açıklama:**

- `oc expose service web --name web-plain`: `web` Service'inden `web-plain` adlı bir Route üretir. TLS bölümü eklenmez.
- `diff <(A) <(B)`: İki komutun çıktısını dosyaymış gibi karşılaştırır (M04'te kullanılan kalıp). Yalnızca farklı satırlar listelenir.
- `curl -s "http://$HOST2/"`: Düz HTTP ile istek.
- `curl -sk -o /dev/null -w '%{http_code}\n' "https://$HOST2/"`: HTTPS ile istek; gövde yerine yalnızca HTTP durum kodunu yazar.
- Ad çözülmezse LAB-05-02 Adım B5'teki yedek yol: `IP=$(getent hosts api.crc.testing | awk '{print $1}')`, ardından HTTP için `curl -s --resolve "$HOST2:80:$IP" "http://$HOST2/"`.

**Beklenen farklar (`diff` çıktısının özü):**

| Alan | `web` | `web-plain` |
|---|---|---|
| `metadata.name` | `web` | `web-plain` |
| `spec.host` | `web-lab05.apps-crc.testing` | `web-plain-lab05.apps-crc.testing` |
| `spec.tls` | `termination: edge`, `insecureEdgeTerminationPolicy: Redirect` | **Yok** |
| `spec.port.targetPort` | `8080` (dosyada yazdık) | `"http"`: `oc expose` Service portunun **adını** yazar (provada gözlendi; `oc get route` `PORT` sütununda `http`) |
| `metadata.labels` | `app: web` (dosyada yazdık) | Service'in label'larının kopyalanması beklenir (**doğrulanmalı**) |
| `metadata.uid`, `resourceVersion`, `creationTimestamp`, `status` | Her nesnede farklı | Her nesnede farklı (anlamlı fark değildir) |

**Beklenen erişim:** `http://web-plain-...` bir `web-...` Pod adı döndürür. `https://web-plain-...` uygulamaya **ulaşmaz**: Route'ta TLS tanımı olmadığı için router bu adı HTTPS için eşlemez ve router'ın `503` hata sayfası döner (provada gözlendi). Karşılaştırma: `web` Route'unda `http://` istekleri `302` ile `https://`'e yönlendirilir.

Provada `diff` yerine iki alan doğrudan okundu ve durum kodları ölçüldü:

```bash
oc get route web web-plain -o jsonpath='{range .items[*]}{.metadata.name}{" tls="}{.spec.tls}{" port="}{.spec.port}{"\n"}{end}'
curl -s -o /dev/null -w '%{http_code}\n' "http://web-plain-lab05.apps-crc.testing/"
curl -sk -o /dev/null -w '%{http_code}\n' "https://web-plain-lab05.apps-crc.testing/"
curl -s -o /dev/null -w '%{http_code} %{redirect_url}\n' "http://web-lab05.apps-crc.testing/"
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (`oc expose`'dan hemen sonra)

```text
route.route.openshift.io/web-plain exposed
NAME        HOST/PORT                          PATH   SERVICES   PORT   TERMINATION     WILDCARD
web         web-lab05.apps-crc.testing                web        8080   edge/Redirect   None
web-plain   web-plain-lab05.apps-crc.testing          web        http                   None
web tls={"insecureEdgeTerminationPolicy":"Redirect","termination":"edge"} port={"targetPort":8080}
web-plain tls= port={"targetPort":"http"}
503
503
302 https://web-lab05.apps-crc.testing/
```

**Dikkat — ilk istekler 503:** `oc expose`'dan hemen sonra `http://web-plain-…` de `503` döndü. Router yeni Route'u yapılandırmasına eklemek için kısa bir süre yeniden yüklenir; birkaç saniye sonra tekrarlanan istekte durum değişti:

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (birkaç saniye sonra)

```text
200
503
```

Yani `http://` → `200` (uygulama yanıtı), `https://` → `503` (TLS tanımı yok). Öğrenci ilk denemede iki `503` görüp "Route çalışmıyor" derse birkaç saniye beklemesini söyleyin.

![LAB-05-02 Challenge 3: oc expose ve erişim](images/LAB-05-02-challenge-3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `web-plain … http  …` (`TERMINATION` boş): TLS'siz Route; port Service portunun adı.
2. **2 numaralı çerçeve** — `web-plain tls= port={"targetPort":"http"}`: `spec.tls` yok.
3. **3 numaralı çerçeve** — `503` (`http://web-plain`): Router henüz yeniden yüklenmedi.
4. **4 numaralı çerçeve** — `503` (`https://web-plain`): HTTPS eşlemesi yok.
5. **5 numaralı çerçeve** — `302 https://web-lab05…/`: `web` Route'unun `Redirect` politikası.

![LAB-05-02 Challenge 3: birkaç saniye sonra](images/LAB-05-02-challenge-3b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `200`: `http://web-plain` artık uygulamaya ulaşıyor.
2. **2 numaralı çerçeve** — `503`: `https://web-plain` hâlâ ulaşmıyor; beklenen davranış.

**Ders:** `oc expose` hızlıdır ama güvenli varsayılan vermez; dosyayla yazılan Route'ta TLS bilinçli bir seçimdir. TLS sonlandırma türleri M07'de.

**Temizlik:** ENV-01'de lab Temizlik bölümündeki `oc delete route web-plain --ignore-not-found` satırı (provada eklendi); `oc delete project lab05` de Route'u siler. ENV-00'da lab Temizlik adım 4.

**ENV-00:** Console → Networking → Services → `web` → Create Route (menü adı doğrulanmalı). Ad `web-plain`, TLS seçeneği işaretsiz. Route sayfasındaki **Location** `http://` ile başlar.

### 4.4 Challenge 4 — PodSecurity uyarısını kaldırmak

Uyarı metni dört eksik alanı sayar: `allowPrivilegeEscalation`, `capabilities.drop`, `runAsNonRoot`, `seccompProfile`. Dördü de container düzeyinde yazılabilir ("pod or container" ifadesi).

```bash
cd ~/m05/lab-05-02
cat > web-deploy-secure.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  labels:
    app: web
spec:
  replicas: 3
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: web
    spec:
      containers:
      - name: web
        image: registry.k8s.io/e2e-test-images/agnhost:2.68.0
        args: ["serve-hostname", "--http=true", "--port=8080"]
        ports:
        - containerPort: 8080
        securityContext:
          allowPrivilegeEscalation: false
          capabilities:
            drop: ["ALL"]
          runAsNonRoot: true
          seccompProfile:
            type: RuntimeDefault
EOF
oc apply -f web-deploy-secure.yaml
oc rollout status deployment/web --timeout=180s
oc exec "$(oc get pods -l app=web -o jsonpath='{.items[0].metadata.name}')" -- id -u
```

**Açıklama:**

- Dosya `web-deploy.yaml`'ın aynısıdır; yalnızca container'a `securityContext` bloğu eklendi. Deployment adı aynı (`web`) olduğu için `oc apply` mevcut Deployment'ı günceller.
- `allowPrivilegeEscalation: false`: Süreç, başladığından daha fazla yetki kazanamaz.
- `capabilities.drop: ["ALL"]`: Linux yeteneklerinin (capabilities) hepsi bırakılır.
- `runAsNonRoot: true`: kubelet, container root (UID 0) olarak başlayacaksa onu çalıştırmaz.
- `seccompProfile.type: RuntimeDefault`: Container çalışma zamanının varsayılan sistem çağrısı filtresi uygulanır.
- `runAsUser` yazılmadı: SCC onu yine projenin aralığından doldurur.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (bekleme satırları çıkarıldı; provada UID en yeni Pod'dan okundu: `oc get pods -l app=web --sort-by=.metadata.creationTimestamp -o jsonpath='{.items[-1:].metadata.name}'`)

```text
deployment.apps/web configured
deployment "web" successfully rolled out
1001240000
```

![LAB-05-02 Challenge 4: securityContext'li Deployment](images/LAB-05-02-challenge-4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `deployment.apps/web configured`: Uyarı satırı yok.
2. **2 numaralı çerçeve** — `successfully rolled out`: Yeni ReplicaSet'le güncelleme bitti.
3. **3 numaralı çerçeve** — `1001240000`: UID değişmedi.

**Beklenen yanıt:**

- `Warning: would violate PodSecurity` satırı **görünmez** (provada görünmedi). Not: Provada ilk uygulamada (Adım B3) da uyarı görünmemişti (lab metnindeki açıklama); bu durumda öğrenci "uyarı kayboldu" diyemez, "uyarı yok ve dört alan yazılı" demesi yeterlidir.
- Pod şablonu değiştiği için Deployment yeni bir ReplicaSet ile yuvarlanan güncelleme yapar; Pod adları değişir.
- UID **değişmez**: hâlâ projenin aralığının ilk değeridir. Güvenlik alanları UID'yi belirlemez; UID'yi SCC belirler.

**Bonus soru (iyi yanıt):** "Bu dosya M04'teki `kind` cluster'ında çalışır mı?" `agnhost` image'ında `USER` satırı yoktur ve `kind`'da UID'yi dolduran bir SCC yoktur; container root olarak başlayacağı için kubelet `runAsNonRoot: true` nedeniyle container'ı başlatmaz ve Pod `CreateContainerConfigError` durumunda kalır (**doğrulanmalı**). Kubernetes'te bu dosyayı çalıştırmak için `runAsUser` ile root olmayan bir UID de yazmak gerekir. Bu, "OpenShift'in varsayılanı bizim yerimize neyi yapıyor?" sorusunun güzel bir yanıtıdır.

**Geri alma:** `oc apply -f web-deploy.yaml`. Temizlikte `oc delete -f web-deploy.yaml` aynı adlı Deployment'ı siler; `web-deploy-secure.yaml` dosyası kalabilir.

**ENV-00:** Deployment sayfasında **YAML** sekmesinden container'a aynı bloğu ekleyip **Save**; uyarı Console'da da sarı bir bildirim olarak görünür veya görünmez (doğrulanmalı).

---

## 5. LAB-05-03 — Karar notu: model cevaplar ve tutarlılık ölçütü

LAB-05-03'te **tek doğru cevap yoktur**. Aşağıda her senaryo için iki model cevap (A: en sık beklenen, B: savunulabilir alternatif) ve "tutarlı bir gerekçe"nin neye benzediği verilmiştir. Puanlama `rubric.md` bölüm A'dadır. Örnek cevapları öğrenciler yazmadan önce paylaşmayın.

### 5.1 Tutarlı bir gerekçe nedir?

Bir gerekçe şu dört koşulu sağlıyorsa tutarlıdır:

1. **Kısıta bağlanır.** Senaryodaki somut bir kısıtı (bütçe, donanım, destek, veri konumu, ekip, süre) adıyla anar. "Daha iyi", "daha popüler", "daha modern" kısıt değildir.
2. **Koşul doğrudur.** Kullandığı süre, ücret, destek veya donanım bilgisi README'deki doğrulanmış koşullarla (5.7 tablosu, 5.3, 5.4, 5.6.4) ya da senaryonun altındaki "Kullanabileceğiniz bilgiler" listesiyle aynıdır; değilse kaynağı yazılmış veya "doğrulanmalı" diye işaretlenmiştir.
3. **Seçimle çelişmez.** Aynı nottaki başka bir satırla çelişmez (ör. "veri şirket dışına çıkmamalı" deyip ROSA seçmek; "kredi kartı yok" deyip ödeme bilgisi isteyen bir yolu risk yazmadan önermek).
4. **Risk gerçektir, reddedilen seçenek makuldür.** Risk satırı seçimin kendi zayıflığını söyler (genel bir "her şey bozulabilir" değil). Reddedilen seçenek, senaryoyu bilen birinin gerçekten düşünebileceği bir alternatiftir ve reddetme nedeni bir kısıta dayanır.

**Fiyat yazan not** kural 2'yi çiğner; içerik iyi olsa da `rubric.md`'deki geçit ölçütüne takılır.

### 5.2 Senaryo 1 — Bütçesiz öğrenci, 8 GB RAM'li dizüstü (Elif)

**Kısıtlar:** para yok, **kredi kartı yok**; 8 GB RAM, 4 çekirdek; 2 ay; hedef: Deployment, Service, Route, build; sonra yönetici tarafı.

**Model cevap A — Developer Sandbox (ana ortam) + Podman ve `kind` (yerel, tamamlayıcı)**

- Seçim: Uygulama geliştirme hedefleri için Developer Sandbox; Kubernetes temellerini çevrimdışı çalışmak için Podman + `kind`.
- Gerekçe 1: Sandbox ücretsizdir ve kredi kartı istemez (yalnızca telefon doğrulaması); Elif'in bütçe ve kredi kartı kısıtına uyar.
- Gerekçe 2: Sandbox gerçek bir OpenShift'tir: Route, Project, Web Console ve build orada denenebilir; 8 GB RAM'e ihtiyaç duymaz, çünkü tarayıcıdan kullanılır.
- Gerekçe 3 (isteğe bağlı): 30 gün dolunca işini dışa aktarıp bir sonraki 30 günlük denemeye aktarabileceği yazılıdır; 2 aylık süre iki deneme dönemiyle karşılanabilir.
- Risk/sınır: Sandbox'ta cluster-admin yoktur; "yönetici tarafı" (node, Operator kurma, cluster ayarları) burada öğrenilemez. Kesintisiz 12 saat çalışan Pod'lar silinir; CV projesi Sandbox'ta "sürekli açık" tutulamaz, manifest'ler bir Git reposunda tutulmalıdır.
- Reddedilen: OpenShift Local'ı dizüstüne kurmak, çünkü `openshift` preset'i en az 10.5 GB bellek ister; 8 GB yetmez.

**Model cevap B — Yönetici tarafı için GCP ücretsiz denemesi üzerinde OpenShift Local (ENV-01), riskleri açıkça yazılmış**

- Bu cevap **ancak** şu iki noktayı açıkça yazıyorsa tutarlıdır: (1) GCP ücretsiz denemesi kayıt için ödeme bilgisi ister ve Elif'in kredi kartı yoktur; bu bir engeldir. (2) Kredi bitince veya 90 gün dolunca ücret doğabilir. Bu engeli çözen bir yol yazmadıysa (ör. "kredi kartı edinene kadar Sandbox, sonra GCP"), öneri senaryoyla çelişir.
- Tutarlı bir B örneği: "Şimdi Sandbox; yönetici tarafına geçtiğinde, ödeme bilgisi sorunu çözülürse GCP denemesinde OpenShift Local (cluster-admin için `kubeadmin`). Risk: deneme sonrası ücret; bütçe uyarısı kurulmalı."

**Kabul edilmeyecek veya düşük puanlı gerekçeler:**

- "OpenShift Local'ı dizüstüne kurar" (donanım alt sınırı atlandı).
- "ROSA'da cluster açar" (ücretli hizmet; bütçesiz öğrenci).
- "OKD'yi kurar, ücretsiz" (OKD'nin donanım ihtiyacı ve kurulumu bu modülde ele alınmadı; 8 GB dizüstünde gerçekçi olduğu iddiası kaynaksız). Öğrenci OKD'yi kaynak göstererek önerirse "doğrulanmalı" işaretini arayın.
- "60 günlük OpenShift denemesini başlatır" (deneme bir abonelik hakkıdır, cluster değildir; cluster'ı kuracak donanım yine gerekir; ayrıca erken başlatmak 90 gün beklemeye yol açar).

> **Not:** `versions.yaml` → `openshift_local.presets` altında `microshift` adlı daha küçük bir preset de listelenir; README bunu anlatmaz. Öğrenci bunu kaynak göstererek önerirse gerekçesini dinleyin, ama "OpenShift'in bütün özellikleri orada var mı?" sorusunun bu modülde yanıtlanmadığını belirtin ("doğrulanmalı" bekleyin).

### 5.3 Senaryo 2 — VMware'den çıkmak isteyen kurum (lojistik şirketi)

**Kısıtlar:** kendi veri merkezi; 150 Linux + 20 Windows VM (vSphere); lisans yenilemesine 18 ay; yeni uygulamalar container; üretimde **destek şart**; **veri şirket dışına çıkmamalı**; ekip Linux'ta orta düzey; yönetim "önce denemek" istiyor.

**Model cevap A — Kendi veri merkezinde, kendi yönettiğiniz OpenShift Container Platform + OpenShift Virtualization; deneme için 60 günlük değerlendirme**

- Seçim: Gerçek donanım (bare metal) üzerinde kendi yönettiğiniz OpenShift Container Platform; VM'ler için OpenShift Virtualization; taşıma için Migration Toolkit for Virtualization (M26).
- Gerekçe 1: Hem VM'ler hem yeni container uygulamaları tek platformda çalışır; OpenShift Virtualization ayrı bir ürün değildir, kendi yönettiğiniz OpenShift aboneliklerine dahildir.
- Gerekçe 2: Destek şartı abonelikle karşılanır (OKD'de yoktur); veri kendi veri merkezinde kalır (yönetilen bulut hizmeti gerekmez).
- Gerekçe 3: "Önce denemek" için 60 günlük, kendi kendine destekli OpenShift Container Platform denemesi var; 18 aylık süre bir kavram kanıtlama (POC) ve taşıma planına zaman bırakır.
- Risk/sınır: Deneme kendi kendine desteklidir (destek vakası açılamaz) ve bitişteki davranış doğrulanmadı; deneme ancak POC donanımı hazır olduğunda başlatılmalı (90 gün bekleme). OpenShift Virtualization gerçek donanım sanallaştırması ister. Ekibin Linux bilgisi orta düzeyde; eğitim gerekir. Windows konuk lisansları Microsoft'un koşullarına bağlıdır.
- Reddedilen: RHV, çünkü RHV 4.4'ün ömrü 2026-08-31'de bitti. Veya: ROSA/ARO, çünkü veri şirket dışına çıkmamalı. Veya: OKD, çünkü üretimde destek şart.

**Model cevap B — VM'ler için OpenShift Virtualization Engine (OVE), container uygulamaları için OpenShift Container Platform**

- Tutarlı olması için şunu yazmalıdır: OVE yalnızca VM çalıştırmak içindir; abone olunan host'larda sınırsız VM çalıştırılabilir ama container olarak uygulama çalıştırılamaz; bu yüzden yeni uygulamalar için ayrıca OpenShift Container Platform gerekir. OVE'nin de 60 günlük, kendi kendine destekli denemesi vardır.
- Risk: İki ayrı abonelik/paket türü ve muhtemelen iki ayrı cluster yönetimi; maliyet karşılaştırması bu modülde yapılmaz (fiyat yok).
- **"Yalnızca OVE" cevabı tutarsızdır:** Senaryo yeni container uygulamalarını da istiyor.

**Kabul edilmeyecek veya düşük puanlı gerekçeler:** RHV önerisi; bulutta iç içe sanallaştırmayla VM çalıştırma (desteklenmez); ROSA/ARO önerisinde veri konumu kısıtını hiç anmamak; "OpenShift Virtualization için ayrı lisans alınır" (yanlış); deneme süresini "90 gün" veya "sınırsız" yazmak; Developer Subscription for Individuals'ı kurumun sunucuları için önermek (bireysel, kurum adına kullanılamaz).

### 5.4 Senaryo 3 — AWS'de hızlı başlamak isteyen girişim

**Kısıtlar:** bütün altyapı AWS'de; 6 kişi, hepsi uygulama geliştirici; platform/Kubernetes yöneticisi **yok**; 3 ayda canlı hizmet; **gece nöbeti tutacak kimse yok**; yatırımcılar kurumsal destekli platform istiyor; OpenShift deneyimi yok.

**Model cevap A — ROSA (+ ekip için bireysel Developer Sandbox hesaplarıyla öğrenme)**

- Seçim: Red Hat OpenShift Service on AWS (ROSA); geliştiriciler OpenShift'i öğrenmek için her biri kendi Developer Sandbox'ını kullanır.
- Gerekçe 1: Ekipte platform yöneticisi ve gece nöbeti yok; ROSA'da cluster yönetimi Red Hat SRE ekibindedir, AWS ve Red Hat birlikte işletir ve destekler.
- Gerekçe 2: Altyapı zaten AWS'de; ROSA aynı bulutta çalışır. "Kurumsal destekli platform" isteğini karşılar.
- Gerekçe 3 (isteğe bağlı): ROSA ayrı bir ürün değil, OpenShift'in yönetilen biçimidir; ekip Sandbox'ta öğrendiği `oc`, Web Console ve API'leri aynen kullanır.
- Risk/sınır: Maliyet = ROSA hizmet ücreti + AWS altyapı ücreti (fiyat yazılmaz); uygulamaların sorumluluğu yine ekiptedir; hosted control planes ile classic architecture arasında seçim yapılmalıdır. Sandbox bireysel bir haktır, ekip hesabı değildir; üretim için kullanılamaz.
- Reddedilen: AWS üzerine kendi yönettiğiniz OpenShift, çünkü kurulum, güncelleme ve işletim ekibin sorumluluğunda olur ve ekipte platform yöneticisi/gece nöbeti yok. Veya: OKD, çünkü yatırımcılar kurumsal destek istiyor.

**Model cevap B — AWS üzerinde kendi yönettiğiniz OpenShift Container Platform**

- Bu cevap senaryonun "yönetici yok, gece nöbeti yok" kısıtıyla çatışır. **Ancak** öğrenci bu çatışmayı açıkça yazıp nasıl çözeceğini söylüyorsa (ör. "bir platform mühendisi işe alınır veya dışarıdan destek alınır; bu olmadan önermem") kısmen tutarlıdır. Kısıtı görmezden geliyorsa tutarsızdır. LAB-05-03 challenge 2 tam olarak bu tartışmayı ister (bölüm 6.2).

**Kabul edilmeyecek veya düşük puanlı gerekçeler:** Developer Sandbox'ı üretim ortamı olarak önermek (30 gün, paylaşımlı, 12 saat Pod sınırı); ROSA'yı "ayrı bir Kubernetes ürünü" diye anlatmak; ROSA'nın maliyetinde AWS altyapı ücretini atlamak; "ROSA ücretsizdir"; ARO önermek ama "bütün altyapı AWS'de" kısıtına değinmemek.

---

## 6. LAB-05-03 — Challenge 1–2

### 6.1 Challenge 1 — İnternetsiz (kapalı ağ) veri merkezinde OpenShift: sorulacak sorular

En az üç soru beklenir. Kapalı ağ kurulumu M16'da anlatılır; aşağıdaki sorular bu modülün bilgisiyle sorulabilecek olanlardır. Yanıtların kendisi beklenmez; doğru **soruyu** sormak değerlendirilir.

| Soru | Neden önemli (README bağlantısı) |
|---|---|
| OpenShift'in sürüm (release) image'ları ve platform image'ları cluster'a nereden gelecek? | Bu image'lar internetteki registry'lerdedir (`quay.io`, `registry.redhat.io`; 5.6.6). Kapalı ağda bir iç registry'ye aktarılmaları gerekir. |
| Operator katalogları ve Operator image'ları nereden gelecek? Hangi Operator'lar gerekli? | Varsayılan katalog image'ları `registry.redhat.io`'dadır (5.6.9). Yalnızca gereken Operator'ların taşınması işi küçültür. |
| Güncellemeler (yeni z-sürümleri, güvenlik düzeltmeleri) içeri nasıl ve hangi sıklıkla taşınacak? | Platform güncellemesi image'larla gelir ve node işletim sistemi bunun parçasıdır (5.5). Taşıma süreci olmadan cluster güncel kalamaz. |
| Pull secret'ın rolü ne olacak; image'ları dışarıdan çeken (aktaran) taraf hangi kimliği kullanacak, iç registry'nin kimlik bilgisi pull secret'a nasıl eklenecek? | Pull secret registry kimlik bilgilerini taşır (5.6.7). Kapalı ağda dış registry'lere erişim yoktur; iç registry için ayrı kimlik gerekir. |
| `cloud.openshift.com` girdisi (uzaktan sağlık bilgisi) kapalı ağda ne olacak? | Pull secret'taki bu girdi telemetri/Insights içindir (5.6.7); internet yoksa çalışmaz. Bunun destek süreçlerine etkisi M16'da. |
| `oc`, kurulum programı ve RHCOS dosyaları içeri nasıl taşınacak? | İndirmeler console.redhat.com ve `mirror.openshift.com` üzerindedir (5.6.8). |
| İç registry'nin sertifikası (kendi CA'sı) cluster'a nasıl güvenilir kılınacak? | Kendinden imzalı sertifika sorunlarını M02 ve OpenShift Local'da gördük. |
| Destek: Red Hat'e vaka açılırken kapalı ağdan log/tanı verisi nasıl çıkarılacak? | Bankanın denetim kuralları ile destek ihtiyacı çatışabilir. |

**İyi yanıt:** Soruları "içeri ne girecek" (image, katalog, güncelleme, araçlar) ve "dışarı ne çıkacak" (telemetri, destek verisi) diye gruplandırmak. "İnternet olmadan kurulamaz" yanıtı yanlıştır; kurulum mümkündür, ama ek hazırlık ister (M16). Ayrıntılı yöntem adları (ör. aynalama araçları) bu modülde beklenmez; öğrenci yazarsa "M16'da doğrulanacak" notu yeterlidir.

### 6.2 Challenge 2 — Rol değişimi (Senaryo 3)

**Öğrenci ROSA önerdiyse, karşı öneri: AWS üzerinde kendi yönettiğiniz OpenShift Container Platform.** İki gerekçe örneği:

1. Kurulum, sürüm seçimi ve güncelleme zamanlaması tamamen ekibin kontrolündedir; yönetilen hizmetin sağladığı seçeneklerle sınırlı kalınmaz (yönetilen hizmette hangi ayarların kullanıcıya açık olduğu bu modülde doğrulanmadı).
2. Aynı kurulum bilgisi ileride başka bir buluta veya kendi veri merkezine taşınabilir; platform bilgisi şirket içinde birikir.

**Bu karşı öneri hangi koşullarda daha doğru olurdu?** Ekip büyüyüp bir platform ekibi (ve nöbet düzeni) kurulduğunda; yönetilen hizmetin karşılamadığı bir düzenleyici veya teknik gereksinim ortaya çıktığında; şirket aynı platformu birden fazla ortamda (bulut + veri merkezi) çalıştırmaya karar verdiğinde; ROSA'nın hizmet ücretinin, kendi işletim maliyetine göre yüksek kaldığı bir ölçeğe ulaşıldığında (bu karşılaştırma fiyat içerir; LAB-05-03 kuralı gereği notta sayı yazılmaz).

**Öğrenci kendi yönettiğiniz OpenShift'i önerdiyse, karşı öneri: ROSA.** Gerekçeler bölüm 5.4 Model A'dadır (platform yöneticisi ve gece nöbeti yokluğu; AWS'de olmak; kurumsal destek).

**Değerlendirme:** Güçlü bir yanıt karşı öneriyi "kötü seçenek" diye çürütmez; onun **hangi koşulda doğru** olacağını gösterir. Bu, README 12'deki "doğru ürünü koşullar seçer" fikrinin uygulamasıdır.
