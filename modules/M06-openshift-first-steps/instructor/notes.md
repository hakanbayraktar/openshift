# M06 — Eğitmen Notları

Bu dosya, M06'yı (OpenShift ile İlk Adımlar: Web Console, `oc` ve Projeler) sınıfta anlatacak eğitmen için bölüm bölüm zaman planını, demo özetlerini, vurgulanacak noktaları, sınıfa sorulacak soruları, öğrencilerin sık yaptığı hataları ve çözümlerini, Developer Sandbox (ENV-00) ve OpenShift Local (ENV-01) ortam hazırlığı ile ders sonrası sıfırlama adımlarını ve plan–README–demo–slayt–lab–hedef eşleme tablosunu içerir. Öğrencilere dağıtılmaz.

> **Not — Doğrulama ve sürüm notu:** Bu modüldeki Web Console menü yolları ve `oc` bayrakları, OpenShift 4.22 ve 5.0 belgelerinin kaynak deposu (`openshift/openshift-docs`) ile `openshift/console` ve `openshift/oc` kaynak kodundan **2026-12-08** tarihinde doğrulandı; gerçek bir cluster'da henüz çalıştırılmadı. Özellikle OpenShift 4.19'dan beri Web Console görünümlerinin birleşik olduğu ve Developer görünümünün varsayılan olarak kapalı geldiği unutulmamalıdır. Her sınıftan önce bölüm 6'daki hazırlık listesini uygulayın ve Developer Sandbox sürümü ile katalog durumunu aşağıya not edin.
>
> **Son doğrulama tarihi (eğitmen doldurur):** `2026-12-08` (kaynak kod / belge) · canlı prova: ____

## İçindekiler

1. Bölüm bazında zaman planı
2. Demo senaryoları özeti
3. Vurgulanacak noktalar
4. Sınıfa sorulacak sorular
5. Sık yapılan öğrenci hataları ve çözümleri
6. Ders öncesi ortam hazırlığı (ENV-00 ve ENV-01)
7. Ders sonrası sıfırlama ve gün sonu durdurma disiplini
8. Ek: Plan – README – demo – slayt – lab – hedef eşlemesi

---

## 1. Bölüm bazında zaman planı

Modül planı **teori 2 saat (120 dk) + lab 3 saat (180 dk)** öngörür. ENV-01 (OpenShift Local) kullanan sınıflarda `LAB-06-07` (~20 dk, `crc start` beklemesi hariç) diğer labların **önüne** eklenir. README'deki 6 ana labın süre toplamı 180 dakikadır (`LAB-06-01` 30 dk, `LAB-06-02` 30 dk, `LAB-06-03` 25 dk, `LAB-06-04` 35 dk, `LAB-06-05` 30 dk, `LAB-06-06` 30 dk).

> **Not — En kritik zamanlama kararı:** `LAB-06-02` (`oc` kurulumu ve giriş), işletim sistemi farkları (macOS karantinası, Apple silicon ↔ Intel mimarisi, Windows `Path`, kurumsal proxy/x509) nedeniyle sınıfta en çok vakit tüketen labdır. Yol A'yı (indirme ve `~/bin` kurulumu) bir önceki dersin sonunda **ödev** olarak verin; derste yalnızca `oc version`, token ile güvenli giriş ve context doğrulamasını (Adım A4–A6) birlikte yapın. ENV-01 kullanılan sınıfta ise öğrencilerden derse 15 dakika önce VM'i ve `crc start`'ı başlatmalarını isteyin.

**Önerilen sınıf modeli: iki yarım gün (veya tek tam gün, iki blok — toplam ~5 sa 55 dk, molalar dahil; ENV-01 için +20 dk).**

### Blok 1 — Giriş, Web Console, `oc` ve Projeler (~3 sa 00 dk, molalar dahil)

| Saat | Süre | Bölüm | Demo / Lab | Slayt | Not |
|---|---|---|---|---|---|
| 0:00 | 10 dk | Açılış ve ortam seçimi: M04'ten M06'ya köprü (README 1, 3.1–3.2). ENV-00 ve ENV-01 farkı | — | S1 | "M04'te cluster-admin'diniz; bugün günlük kullanıcı gibi çalışıyoruz." |
| 0:10 | (20 dk) | *(Yalnızca ENV-01 kullanan sınıfta)* OpenShift Local ilk bağlantı ve sağlık kontrolü | `LAB-06-07` | S1 | Yalnızca ENV-00 kullanan sınıf bu satırı atlar. `crc start` dersten önce bitmiş olmalı. |
| 0:10 | 15 dk | Web Console: 4.19+ birleşik görünüm, üst çubuk, Project seçici, Topology, kaynak sekmeleri (5.1) | — | S1 | Eski videolardaki "Developer perspektifi" farkını baştan açıklayın. |
| 0:25 | 6 dk | **Demo D1** — Web Console'da yön bulma (+ isteğe bağlı Developer görünümü aç/kapa, +4 dk) | `D1` | S1 | **Copy login command / Display Token açılmaz.** |
| 0:31 | 30 dk | Web Console turu (Import YAML, Topology ölçekleme, Pod Logs/Events/Terminal, Search, API Explorer) | `LAB-06-01` | S1 | ENV-01'de Adım 10'u demo olarak gösterip labda atlatabilirsiniz. |
| 1:01 | 15 dk | Mola | — | — | `oc` kurulumunu ödev olarak yapamayan öğrencilerle konuşun. |
| 1:16 | 20 dk | `oc` kurulumu, `oc login`, token güvenliği, kubeconfig ve context'ler, mimari (5.2, 5.3, 6) | — | S2 | **Atlanamaz:** token paroladır, `read -rs OC_TOKEN`, `oc logout` sunucudan siler, `kind-m04` tuzağı. |
| 1:36 | 7 dk | **Demo D2** — Güvenli giriş, context ayrımı ve `scripts/m06/preflight.sh` | `D2` | S2 | `kubectl config current-context` ile aynı dosyayı okuduklarını kanıtlayın. |
| 1:43 | 30 dk | `oc` kurulumu ve giriş (`LAB-06-02` Yol A / Yol B) | `LAB-06-02` | S2 | **Atlanamaz.** Ödev olarak kurulum yapıldıysa ~15 dk'da biter; artan süre LAB-06-04'e aktarılır. |
| 2:13 | 10 dk | Mola | — | — | — |
| 2:23 | 12 dk | Project ve Namespace, `ProjectRequest`, `self-provisioner`, `admin`/`edit`/`view`, varsayılan proje tuzağı (5.4) | — | S3 | "Project = ek annotation'lı Namespace + erişim sarmalayıcısı." |
| 2:35 | 25 dk | Project ve Namespace (`LAB-06-03` Yol A / Yol B) | `LAB-06-03` | S3 | Sandbox ve ENV-01 öğrencilerini eşleştirip `oc new-project` sonucunu karşılaştırtın. |

### Blok 2 — Kaynak İnceleme, Katalog ve Sınırları Keşfetme (~2 sa 55 dk, molalar dahil)

| Saat | Süre | Bölüm | Demo / Lab | Slayt | Not |
|---|---|---|---|---|---|
| 0:00 | 15 dk | `oc` ile `kubectl` ilişkisi ve kaynakları inceleme: `get`, `describe`, `logs --previous`, `rsh`/`exec`, `explain`, `api-resources`, `events`, `status` (5.5, 5.6) | — | S4 | **Atlanamaz:** `oc get all` her şeyi göstermez; `spec` vs `status`. |
| 0:15 | 10 dk | **Demo D3** — Üç yoldan aynı değişiklik (Console Topology ↔ `oc scale` ↔ YAML) | `D3` | S4 | Modülün ana demosu: üçü de aynı API nesnesini değiştirir. |
| 0:25 | 35 dk | `oc` ile kaynakları inceleme: sekiz soru (`LAB-06-04`) | `LAB-06-04` | S4 | **Atlanamaz.** S1 (node adı vs `oc get nodes`) ve S8 (`LimitRange`) LAB-06-06'ya köprüdür. |
| 1:00 | 15 dk | Mola | — | — | `LAB-06-05` için katalog örneğinin çalıştığını bir kez daha doğrulayın. |
| 1:15 | 10 dk | Katalogdan ilk uygulama: Software Catalog, S2I kaynak zinciri, Route → Service → Pod (5.7) | — | S5 | Build/S2I ve Route ayrıntısı M07'de; burada tanışma düzeyinde kalın. |
| 1:25 | 5 dk | **Demo D4** — Katalogdan hızlı ön izleme (`openshift/httpd` ImageStream'i ve kaynak zinciri) | `D4` | S5 | Build beklememek için `m06-demo` projesi önceden hazır olabilir (bkz. `demo-script.md`). |
| 1:30 | 30 dk | Katalogdan ilk uygulama (`LAB-06-05`) | `LAB-06-05` | S5 | Build beklemesi (~2–5 dk) sırasında 5.7 diyagramını sınıfla üzerinden geçin. |
| 2:00 | 15 dk | Developer Sandbox yetki/kota sınırları, `oc auth can-i`, "Forbidden" okuma, güvenlik ve sorun giderme (5.8, 9, 11, 12) | — | S6 | "Forbidden" mesajının 5 parçasını tahtada birlikte ayırın. |
| 2:15 | 6 dk | **Demo D5** — *(Yalnızca ENV-01)* `developer` vs `kubeadmin`: cluster kapsamlı görünüm | `D5` | S6 | "M09–M10'da buradasınız." `crc-admin`'in `default` projesini gösterip hemen `developer`'a dönün. |
| 2:21 | 30 dk | Challenge: Yetki ve kota sınırlarını keşfedin (`LAB-06-06`) | `LAB-06-06` | S6 | **Atlanamaz.** Önce tahmin sütununu doldurtun, sonra `can-i` ile kanıtlatın. |
| 2:51 | 8 dk | Kapanış: mini proje tanıtımı (13), quiz yönlendirmesi, `field-notes.md` ve gün sonu durdurma disiplini | — | S6 | ENV-01 öğrencileriyle `crc stop` ve VM durdurmayı birlikte teyit edin (bölüm 7). |

Dağılım (ENV-00 sınıfı): teori ve demolar ~125 dk (açılış/kapanış dahil), lablar 180 dk, molalar 40 dk (toplam ~5 sa 45 dk). ENV-01 kullanan sınıfta `LAB-06-07` (+20 dk) eklenir.

### Kendi kendine çalışma temposu (eğitmen / kendi kendine çalışanlar için)

Üç oturum önerilir. ENV-01 kullanıyorsanız her oturumun başında `crc start`, sonunda `crc stop` ve VM durdurma uygulanır.

| Oturum | İçerik | Tahmini süre |
|---|---|---|
| 1 | *(ENV-01: LAB-06-07)* + README 1–5.3, 6 + LAB-06-01 + LAB-06-02 | ~2 sa (+20 dk ENV-01) |
| 2 | README 5.4–5.6 + LAB-06-03 + LAB-06-04 | ~1 sa 45 dk |
| 3 | README 5.7–5.8, 7–14 + LAB-06-05 + LAB-06-06 + mini proje | ~2 sa |

### Profil bazlı hız

- **Kubernetes / `kubectl` deneyimi olanlar (M04'ü hızlı geçenler):** 5.5 ve 5.6'da temel komutları hızlı geçerler. Onları `LAB-06-04` challenge'larına (özellikle Challenge 3: OpenShift'in eklediği 4 alan) ve `LAB-06-06` Görev 6'ya (ENV-00 ↔ ENV-01 karşılaştırması) yönlendirin.
- **Hiç CLI kullanmamış / tarayıcı odaklı yeni başlayanlar:** `LAB-06-02`'de `PATH`, `tar`/`unzip` ve `read -rs` adımlarında takılırlar. `LAB-06-01`'i eksiksiz yaptırın, ardından `LAB-06-02`'de işletim sistemine göre masa başı destek verin; kabuk tamamlamayı (Adım C) ödeve bırakın.
- **Yönetici geçmişi olanlar (Linux/sistem yöneticisi):** Sandbox'ta `oc get nodes` ve `oc new-project` reddedilince "bozuk" sanabilirler. Sandbox'ın çok kiracılı geliştirici deneyimi olduğunu vurgulayın; D5 demosuyla M09–M10'da görecekleri yönetici görünümünü gösterin.

### Zaman daralırsa

- **Atlanamaz:** `LAB-06-02` (`oc` giriş, token güvenliği, context), `LAB-06-04` (`oc` ile inceleme, `all` kapsamı, `--previous`), `LAB-06-06` Görev 1–5 (`oc auth can-i`, kota/LimitRange, "Forbidden" yorumu, ortam seçimi); 4.19+ birleşik görünüm uyarısı (5.1.2); Demo D3.
- **Kısaltılabilir veya atlanabilir:** `LAB-06-02` Adım C (kabuk tamamlama); `LAB-06-01` Adım 9 (User preferences) ve Adım 10 (Developer görünümü aç/kapa — demo olarak geçin); `LAB-06-03` ENV-01 kısmı / Adım B7 (`kubeadmin` okuma); `LAB-06-05` Adım 7 (`oc new-app`, M07'de ayrıntılı işlenecek); `LAB-06-06` Görev 6 (ENV-01 karşılaştırması — ödeve bırakılabilir).
- **Ödeve kaydırılabilir:** `LAB-06-02` Yol A kurulumu (ders öncesi ödev); bütün lab challenge'ları; mini proje ("Proje keşif raporu").

### Uzun bekleme noktaları (anlatım yerleştirilebilir)

| Bekleme | Yaklaşık | Bu sırada anlatın |
|---|---|---|
| ENV-01: `crc start` (cluster kapalıysa) | Birkaç dakika (ölçülmedi) | Ders öncesinde başlatılmalı; derste kaldıysa 3.1 ortam karşılaştırmasını veya 6. bölümdeki OAuth → API mimarisini anlatın. |
| `LAB-06-01` Adım 4 / `LAB-06-04` Adım 1: ilk image çekilmesi | 15–60 sn (ölçülmedi) | `PodSecurity` sarı uyarısının neden hata olmadığı; `ubi10` image'ının neden root olmadan 8080 portunda çalıştığı. |
| `LAB-06-01` Adım 10: Developer görünümü açıldıktan sonra Console Pod'u yeniden başlaması | 1–3 dk (ölçülmedi) | Console'un kendisinin de `openshift-console` projesinde Pod olarak çalıştığını ve Console Operator tarafından yönetildiğini (5.1.1). |
| `LAB-06-04` Adım 1: `crashy` Pod'unun ilk kez çöküp `CrashLoopBackOff`'a geçmesi | ~30–60 sn | `restartPolicy: Always`, artan geri çekilme (backoff) süresi ve `--previous` bayrağının neden gerektiği. |
| `LAB-06-05` Adım 3: `hello-httpd-1` S2I build'i | ~2–5 dk (ölçülmedi) | 5.7'deki kaynak zinciri diyagramı: `BuildConfig` → `Build` → `ImageStream` → `Deployment` → `Service` → `Route`. |

Süreler tahminidir; eğitmen / kendi kendine çalışanların `field-notes.md` ölçümleriyle güncellenecektir.

---

## 2. Demo senaryoları özeti

Ayrıntılı, adım adım komutlar, beklenen çıktılar ("Örnek çıktı"), yedek plan ve temizlik adımları [`demo-script.md`](demo-script.md) dosyasındadır.

- **D1 — Web Console'da yön bulma ve birleşik görünüm (~6 dk, S1, `LAB-06-01` öncesi):** Üst çubuk (**+**, **?**, kullanıcı menüsü — **Display Token** açılmadan), **?** → **About**, sol menüde **Compute**'un olmaması, Project seçici, **Workloads → Topology**. *(İsteğe bağlı D1-ek, +4 dk, yalnızca ENV-01 `kubeadmin`: Developer görünümünü `oc patch` ile açıp kapatma.)*
- **D2 — Güvenli `oc login`, context ayrımı ve `preflight.sh` (~7 dk, S2, `LAB-06-02` öncesi):** `read -rs OC_TOKEN` deseninin anlatımı, ENV-01'de `oc login -u developer https://api.crc.testing:6443`, `oc whoami` bayrakları, `oc version`, `oc config get-contexts` (`kind-m04` ile OpenShift ayrımı + `kubectl config current-context` kanıtı), `bash scripts/m06/preflight.sh` salt okunur ön kontrolü.
- **D3 — Üç yoldan aynı değişiklik: Console ↔ `oc scale` ↔ YAML (~10 dk, S4, `LAB-06-04` öncesi — ana demo):** `m06-demo` projesindeki 1 kopyalık `demo-web` Deployment'ını sırasıyla (1) Console Topology panelinden 1→2'ye çıkarma, (2) terminalde `oc scale deployment/demo-web --replicas=3` ile 3'e çıkarma ve (3) Console YAML sekmesinde `spec.replicas: 2` yaparak kaydetme. Üçünün aynı API nesnesini değiştirdiğini iki ekranda eşzamanlı gösterme + kısa `oc status`, `oc get pods -o wide`, `oc exec`/`oc rsh`.
- **D4 — Katalog ön izlemesi ve kaynak zinciri (~5 dk, S5, `LAB-06-05` öncesi):** `oc get imagestream httpd -n openshift`, **Ecosystem → Software Catalog** üzerinde `Httpd` örneğinin yeri, önceden dağıtılmış (veya canlı başlatılan) uygulama üzerinde `oc get all -l app=...` ile oluşan nesne zincirini ve `all` dışında kalan webhook Secret'larını gösterme.
- **D5 — Yönetici gözüyle cluster: `developer` vs `kubeadmin` (~6 dk, S6, yalnızca ENV-01):** `developer` ile `oc get nodes` (`Forbidden` beş parçasının okunması) ve `oc auth can-i list nodes` (`no`) → `oc config use-context crc-admin` ile `oc project` (`default` proje tuzağı!), `oc get nodes`, `oc get clusterversion`, `oc get clusteroperators`, `oc get namespaces --no-headers | wc -l` ("M09–M10'da buradasınız") → `oc config use-context crc-developer` ve `oc whoami` ile dönüş.

**Yedek plan:** ENV-01 o gün yanıt vermezse D1–D4 Sandbox'ta yapılır (D1-ek ve D5 yalnızca ENV-01'e özgüdür; `LAB-06-07` Adım 5'teki örnek çıktılar üzerinden "örnek çıktı" olduğu belirtilerek anlatılır). Ayrıntı `demo-script.md` yedek plan tablosundadır.

---

## 3. Vurgulanacak noktalar

1. **Console bir sihir değil, bir API istemcisidir.** Console'da tıkladığınız her düğme, `oc` ile gönderdiğiniz aynı API sunucusuna, aynı token'la istek atar. Console size `oc`'tan fazla yetki vermez; ikisi aynı nesneleri değiştirir (Demo D3).
2. **OpenShift 4.19'dan beri görünümler birleşiktir.** Eski kurslarda ve kitaplarda geçen "Developer perspektifine geçin" adımı 4.22 ve 5.0'da varsayılan olarak kapalıdır. Yeni yollar **Workloads → Topology** ve **Ecosystem → Software Catalog**'dur.
3. **Token bir paroladır.** Projeksiyonda **Display Token** açılmaz, `oc whoami -t` çalıştırılmaz, token komut geçmişine yazılmaz (`read -rs OC_TOKEN`), kubeconfig paylaşılmaz. Sızıntı şüphesinde ilk iş `oc logout` (token'ı sunucudan siler).
4. **`oc` ve `kubectl` aynı kubeconfig'i okur.** İkisi ayrı cluster'lara bağlı değildir. M04'ün `kind-m04` context'inde kalıp OpenShift komutu çalıştırmak en sık hatadır; her oturumun başında üç saniyelik kontrol: `oc whoami`, `oc whoami --show-server`, `oc project`.
5. **Console'daki Project seçici ile terminaldeki `oc project` birbirinden bağımsızdır.** Birinde değiştirdiğiniz proje diğerini değiştirmez; "uygulamam kayboldu" sorununun bir numaralı nedenidir.
6. **Project = ek annotation'lı Namespace + erişim sarmalayıcısı.** Normal kullanıcı `oc get namespaces` veya `oc create namespace` çalıştıramaz (`Forbidden`), ama `oc get projects` (yalnızca kendi projeleri) ve `self-provisioner` rolü varsa `oc new-project` (`ProjectRequest`) çalıştırabilir. `oc new-project` sizi **sessizce** yeni projeye geçirir.
7. **`oc get all` her şeyi göstermez.** `all` bir kaynak türü değil kategoridir; `ConfigMap`, `Secret`, `PVC`, `RoleBinding`, `NetworkPolicy` bu kategoride değildir. Temizlikte yalnızca `oc delete all` çalıştırmak projede kalıntı bırakır (`LAB-06-04` ConfigMap, `LAB-06-05` webhook Secret'ları).
8. **Yetki (RBAC) ile kota (ResourceQuota/LimitRange) iki ayrı kapıdır.** `oc auth can-i create services` yanıtı `yes` olsa bile `services.loadbalancers: 0` kotası isteği `Forbidden: exceeded quota` ile durdurur (`LAB-06-06` Görev 4).
9. **"Forbidden" (403) ≠ "Unauthorized" (401).** 403 kimliğin tanındığını ama rolün yetmediğini (5 parçayı okuyun); 401 kimliğin doğrulanamadığını (token süresi dolmuş veya giriş yok → yeniden `oc login`) söyler.
10. **En az yetki ve varsayılan proje tuzağı.** Günlük işler her zaman `developer` ile yapılır. `kubeadmin` (`crc-admin`) yalnızca gözlem adımlarında açılır, varsayılan projesi `default`'tur (`default`, `openshift-*`, `kube-*` projelerinde iş yükü çalıştırılmaz) ve iş bitince `crc-developer`'a dönülür.
11. **Maliyet disiplini (ENV-01 GCP VM).** Her oturumun sonunda önce VM'de `crc stop`, sonra Cloud Shell'de VM durdurma ve `TERMINATED` teyidi zorunludur.

---

## 4. Sınıfa sorulacak sorular

| Soru | Ne zaman | Beklenen yanıtın özü |
|---|---|---|
| "Topology'deki yukarı oka bastığınızda arka planda hangi nesnenin hangi alanı değişti?" | 5.1 / `LAB-06-01` (S1) | `Deployment` nesnesinin `spec.replicas` alanı; `oc scale` ile aynı API çağrısı. |
| "Sol menüde neden **Compute** (Nodes) bölümü görünmüyor?" | `LAB-06-01` Adım 2 (S1) | Menü yetkiye göre çizilir; `developer` ve Sandbox kullanıcısının node listeleme yetkisi yoktur. |
| "Console'da `lab06-a` seçiliyken terminalde `oc get pods` çalıştırdım, başka proje çıktı. Neden?" | 5.1.4 (S1) | Console'daki Project seçici ile terminaldeki `oc project` birbirinden bağımsızdır. |
| "`oc`'u neden internetten rastgele bir sürümden değil de Console → **?** → **Command line tools** sayfasından indiriyoruz?" | 5.2 (S2) | Bağlandığınız cluster'ın tam sürümüyle uyumlu `oc`'u verir; istemci–sunucu sürüm kayması önlenir. |
| "`oc login --token=...` komutunu terminale doğrudan yapıştırmanın riski nedir?" | 5.3.1 (S2) | Token kabuk geçmişine (`~/.zsh_history`, `~/.bash_history`, PSReadLine) düz metin olarak yazılır. |
| "Ekran paylaşırken token'ınız yanlışlıkla göründü. İlk komutunuz ne?" | 5.3.1 / `LAB-06-02` (S2) | `oc logout` — token'ı yalnızca kubeconfig'ten değil, **sunucudan da** siler. |
| "`kubectl config current-context` neden Sandbox'ı gösteriyor? Biz `kubectl` ile hiç giriş yapmadık." | Demo D2 / `LAB-06-02` (S2) | `oc` ve `kubectl` aynı `~/.kube/config` dosyasını okur; `oc login` etkin context'i değiştirdi. |
| "Sandbox'ta `oc get namespaces` `Forbidden` veriyor ama `oc get projects` çalışıyor. İkisi aynı nesneyse neden?" | 5.4 / `LAB-06-03` (S3) | `get namespaces` cluster'daki bütün namespace'leri ister (cluster kapsamlı yetki); `get projects` API sunucusu tarafından yalnızca erişiminiz olanlarla süzülür. |
| "`oc new-project lab06-b` çalıştırdıktan sonra bir Deployment uyguladım. Hangi projeye gitti?" | `LAB-06-03` Adım B3 (S3) | `lab06-b`'ye; `oc new-project` etkin projeyi otomatik olarak yeni projeye geçirir. |
| "Kurumunuzda her geliştirici kendi projesini açabilmeli mi (`self-provisioner`)?" | 5.4.3 / `LAB-06-03` (S3) | Tartışma: küçük/test ortamında kolaylık; büyük kurumda kota, maliyet ve ağ izolasyonu için genellikle kısıtlanır, proje şablonu ve talep süreci kullanılır (M10'a köprü). |
| "Console'dan, `oc scale` ile ve YAML düzenleyerek kopya sayısını değiştirdik. En doğru yol hangisi?" | Demo D3 (S4) | Üçü de aynı API nesnesini değiştirir; tek seferlik kontrol için Console/CLI hızlıdır, ama tekrarlanabilir ve sürüm kontrollü işler için YAML dosyası (`oc apply`, Git) tercih edilir. |
| "Bir Pod'un `CrashLoopBackOff` olduğunu gördünüz. İlk üç komutunuz ne?" | 5.6 / `LAB-06-04` (S4) | `oc get pods` → `oc describe pod AD` (Events, Exit Code) → `oc logs AD --previous`. |
| "`oc delete all -l course-lab=lab-06-04` çalıştırdım. Projede ne kalmış olabilir?" | `LAB-06-04` Adım 2 (S4) | `ConfigMap`, `Secret`, `PVC`, `RoleBinding`, `NetworkPolicy` (`all` kategorisinde olmayan türler). |
| "Pod'unuzun hangi node'da çalıştığını `-o wide` ile görebildiniz, ama `oc get nodes` yasak. Çelişki var mı?" | `LAB-06-04` S1 (S4) | Hayır: `spec.nodeName` kendi projenizdeki Pod nesnesinin bir alanıdır; `nodes` ise cluster kapsamlı ayrı bir kaynaktır. |
| "Build bitti, `hello-httpd-1-build` Pod'u neden `Completed` durumunda hâlâ listede?" | `LAB-06-05` Adım 5 (S5) | Build loglarını sonradan okuyabilmeniz için tamamlanan build Pod'ları saklanır (M07). |
| "`oc new-app` ile uygulama oluşturduk, tarayıcıdan neden ulaşamadık?" | `LAB-06-05` Adım 7 (S5) | `oc new-app` Deployment ve Service oluşturur ama `Route` oluşturmaz; `oc expose service/...` gerekir. |
| "`oc auth can-i create services` `yes` dedi; `LoadBalancer` Service neden reddedildi?" | 5.8 / `LAB-06-06` Görev 4 (S6) | RBAC izni var ama `services.loadbalancers: 0` kotası kabul denetiminde (admission) engelledi; yetki ≠ kota. |
| "Hata mesajında `User "ayse" cannot delete resource "routes" in API group "route.openshift.io" in the namespace "team-shop"` yazıyor. Ayşe ne yapmalı?" | `LAB-06-06` Görev 3c (S6) | Doğru kullanıcı (`oc whoami`) ve doğru projede olup olmadığını kontrol etmeli; yetkisi gerçekten `view` ise proje `admin`'inden uygun rol istemeli veya işlemi yetkili biri yapmalı. |
| "Kurumunuzda bir geliştiriciye projede `admin` mi, `edit` mi verirsiniz?" | `LAB-06-06` (S6) | En az yetki ilkesi: çoğu geliştiriciye `edit` (uygulamayı yönetir ama proje erişimini başkalarına açamaz); `admin` yalnızca ekip/proje sorumlularına (M10). |

---

## 5. Sık yapılan öğrenci hataları ve çözümleri

Önce ipucu sorusuyla öğrenciyi teşhis komutuna yönlendirin; cevabı doğrudan söylemeyin.

| Belirti | Olası neden | Eğitmenin yaklaşımı (önce ipucu) |
|---|---|---|
| Ekran paylaşırken **Display Token** sayfasını açmak veya `oc login --token=sha256~...` satırını sohbete yapıştırmak | Token'ın parola olduğunu içselleştirmemek | Paylaşımı hemen durdurun / mesajı sildirin. Öğrenciye anında `oc logout` çalıştırtın ("token sunucudan da silindi") ve `read -rs OC_TOKEN` ile yeni token aldırın. |
| `oc get routes` → `error: the server doesn't have a resource type "routes"` | Etkin context M04'ün `kind-m04` cluster'ında kalmış | "`oc whoami --show-server` ne gösteriyor?" → `oc config get-contexts` ve `oc config use-context ...`. |
| "Az önce oluşturduğum uygulama yok" / Topology boş | Terminalde veya Console'da yanlış proje seçili (veya biri diğerinden farklı) | "`oc project -q` ne diyor? Console'un üstündeki Project seçicide ne seçili?" |
| `oc` ile `kubectl`'i iki ayrı cluster'a bağlı sanmak | kubeconfig paylaşımını fark etmemek | "`kubectl config current-context` çalıştırın; aynı dosya mı?" (Demo D2). |
| `oc get all` / `oc delete all` sonrası her şeyin silindiğini sanmak | `all`'ı bütün API türleri sanmak | "`oc get configmap` veya `oc get secret` ne gösteriyor?" (`LAB-06-04` Adım 2, `LAB-06-05` Temizlik). |
| Sandbox'ta `oc new-project` deneyip hata alınca ortamın bozuk olduğunu düşünmek | Sandbox'ın tek proje kısıtını bilmemek | "`oc auth can-i create projectrequests` ne diyor? Hata mesajında ne yazıyor?" (`LAB-06-03` Adım A4). |
| macOS: "oc cannot be opened because the developer cannot be verified" | Tarayıcı indirmesinde macOS karantina işareti | "Dosyayı Console'dan mı indirdiniz? `xattr -l ~/bin/oc` ne diyor?" Resmî kaynaksa `xattr -d com.apple.quarantine ~/bin/oc`. |
| macOS: `bad CPU type in executable` | Apple silicon'a x86_64 veya Intel'e arm64 paketi indirilmiş | "`uname -m` ne diyor? Hangi arşivi indirdiniz?" |
| Windows: `'oc' is not recognized` | `Path` güncellendi ama eski PowerShell penceresi kapatılmadı, veya ZIP engelli | Yeni PowerShell penceresi açtırın; `Get-Command oc`. ZIP için Özellikler → Engellemeyi kaldır. |
| Kurumsal ağda `x509: certificate signed by unknown authority` (Sandbox) | Kurumsal TLS inceleyen proxy araya giriyor | `--insecure-skip-tls-verify` kalıcı çözüm olarak **önerilmez**. BT'den CA dosyasını (`--certificate-authority`) kullanın veya derste ev/mobil ağından bağlanın. |
| Mac'ten Sandbox'a bağlanırken `proxyconnect tcp: 127.0.0.1:1080: connection refused` | ENV-01 SOCKS tüneli için ayarlanan `HTTPS_PROXY` terminalde kalmış | "`echo $HTTPS_PROXY` ne diyor?" → `unset HTTPS_PROXY` (veya Sandbox için ayrı terminal). |
| ENV-01 VM'de `oc: command not found` | Yeni SSH oturumunda `eval $(crc oc-env)` çalıştırılmadı | "Bu yeni terminalde `crc oc-env` çalıştırdınız mı?" |
| ENV-01'de `oc auth can-i` her şeye `yes` diyor veya `default` projesine nesne oluşturuldu | `kubeadmin` (`crc-admin`) bağlamında unutulmuş | "`oc whoami` ve `oc project` ne diyor?" → `default`'taki nesneyi temizletip `oc config use-context crc-developer`. |
| `oc logs crashy --previous` → `previous terminated container "main" not found` | `crashy` ilk 20 saniyelik beklemesini bitirip henüz çökmedi | "`oc get pod crashy` çıktısında `RESTARTS` kaç?" En az `1` olana kadar bekleyin. |
| İki container'lı Pod'da `oc logs` / `oc exec` uyarısı veya yanlış container | `-c CONTAINER_ADI` unutulmuş | "`oc get pod $POD -o jsonpath='{.spec.containers[*].name}'` kaç container gösteriyor?" |
| Sandbox'ta `LAB-06-06` sınırlarını görmek için döngüyle çok sayıda Pod/Deployment üretmeye çalışmak | Paylaşımlı ortam kuralını atlamak | Hemen durdurun; "denemeden önce `can-i` ve `describe quota`" kuralını hatırlatın. Tek `LoadBalancer` denemesi (Görev 4) yeterlidir. |
| Import YAML yaparken `namespaces "..." is forbidden` | Console'da **All Projects** veya erişimsiz bir proje seçili | Üstteki Project seçiciden kendi projesini seçtirin. |
| `LAB-06-05` ENV-01'de `curl: (6) Could not resolve host` | Route adı VM'de çözülmüyor | "`getent hosts $HOST` boş mu?" → Adım 4'teki `--resolve "$HOST:80:127.0.0.1"` yedeğini kullandırın. |
| Sandbox'ta `exceeded quota` | Önceki lablardan (M05 veya LAB-06-01/04/05) kalıntılar silinmemiş | "`oc describe quota` ve `oc get deployments` ne gösteriyor?" Kullanılmayanları temizletin. |

---

## 6. Ders öncesi ortam hazırlığı (ENV-00 ve ENV-01)

### 6.1 Bir hafta önce

- [ ] **Öğrencilere hazırlık duyurusu gönderin:**
  - **ENV-00 (herkes):** Kişisel Red Hat hesabının ve Developer Sandbox'ın etkin olduğunu, 30 günlük süresinin dolmadığını doğrulayın (<https://developers.redhat.com/developer-sandbox> → **Launch**). Süresi dolduysa yeniden başlatın (telefon doğrulaması ders gününe kalmasın).
  - **Ön ödev (`LAB-06-02` Yol A):** Öğrencilerden kendi bilgisayarlarına `oc`'u kurmalarını (Console → **?** → **Command line tools** → `~/bin/oc`) ve `oc version --client` çalıştırmalarını isteyin. Kurumsal bilgisayar kullananlar IT/proxy engelini önceden fark eder.
  - **ENV-01 kullananlar:** ENV-01 kılavuzunun ([`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md)) Faz A–G'si tamamlanmış olsun; `~/crc-env.sh` ve Mac SOCKS tüneli (Firefox profili) hazır olsun.
  - **Hesap ve abonelik kuralı:** Her öğrenci kendi Red Hat hesabını, kendi Sandbox'ını ve/veya kendi OpenShift Local VM'ini kullanır; hesap, token veya pull secret paylaşılmaz.
- [ ] **Mini proje hazırlığı:** README bölüm 13'te anılan `scripts/m06/seed-mini-project.sh` betiğini önceden inceleyin (varsayılan salt okunur ön izleme, `--apply` ile kurulum, `--delete` ile yalnızca `course-lab=m06-mini-project` kaynaklarının silinmesi); kendi projenizde deneyip sonucu `field-notes.md`'ye not edin.

### 6.2 Bir gün önce

- [ ] **ENV-00 (Sandbox) kontrolü:**
  - Kendi kişisel Sandbox'ınızda Console'a girin; **?** → **About** ile güncel OpenShift sürümünü not edin (`field-notes.md`).
  - Sol üstte Developer görünüm seçicisi var mı kontrol edin (varsa LAB-06-01 ve D1 anlatımını buna göre ayarlayın).
  - **Ecosystem → Software Catalog** içinde `Httpd` örneğinin bulunduğunu ve build'in (`sclorg/httpd-ex`) başarıyla tamamlandığını deneyin; sonra temizleyin. Çalışmıyorsa sınıfta `LAB-06-05` için baştan yedek yolu (`+ → Container images`, `registry.access.redhat.com/ubi10/httpd-24:10.3`) kullanacağınızı not edin.
  - Kendi bilgisayarınızda `bash scripts/m06/preflight.sh` çalıştırıp çıktıyı kontrol edin.
- [ ] **ENV-01 (eğitmenin demo / yedek GCP VM'i) kontrolü:**
  - VM'i başlatın, `crc start`, `crc status` (iki satır `Running`), `eval $(crc oc-env)`, `oc login -u developer https://api.crc.testing:6443`.
  - `oc get imagestream httpd -n openshift` ile builder image'ı ve `LAB-06-05` build'ini deneyin; Route çözümlemesini (`getent hosts`) kontrol edin.
  - `demo-script.md` → "Demodan önce" adımlarını hazırlayın (`m06-demo` projesi, `ubi10/httpd-24:10.3` image önbelleği).
  - İşiniz bitince `crc stop` ve VM durdurma (maliyet).

### 6.3 Ders günü, başlamadan önce (15–20 dk önce)

- [ ] **ENV-01 demo VM'i:** Cloud Shell'de VM'i başlatın, SSH ile bağlanıp `crc start` çalıştırın; `crc status` iki `Running` göstersin.
- [ ] **Mac SOCKS tüneli ve tarayıcı:** Ayrı bir tarayıcı profili açın (yer imleri ve geçmiş önerileri kapalı, yazı boyutu %125–150). Tüneli açın (`ssh -N -D 127.0.0.1:1080 crc-gcp` veya `04-tunnel.sh`), Console'da `developer` / `developer` ile giriş yapıp hazır bırakın.
- [ ] **Eğitmen ön kontrolü (VM'de ve/veya Sandbox terminalinde):**

```bash
eval $(crc oc-env)
oc login -u developer https://api.crc.testing:6443
bash ~/openshift/scripts/m06/preflight.sh --expect-user developer
```

  **Açıklama:** `preflight.sh` salt okunurdur; `oc`'un yolunu, giriş kimliğini, API sunucusunu, OpenShift API grubunu (`route.openshift.io`), istemci–sunucu sürüm uyumunu, cluster-admin olmadığınızı, etkin projeyi ve `HTTPS_PROXY` durumunu tek seferde denetler; token yazdırmaz.

- [ ] **Registry ve GitHub erişim kontrolü (sınıf ağından / VM'den):**

```bash
curl -sI https://registry.access.redhat.com/v2/ | head -1
curl -sI https://registry.k8s.io/v2/ | head -1
curl -sI https://github.com/sclorg/httpd-ex | head -1
```

  **Açıklama:** İlk iki adres `LAB-06-01` ve `LAB-06-04` image'ları (`401` veya `200` erişimin olduğunu gösterir), üçüncü adres `LAB-06-05` örnek deposu (`200` veya `301`/`302`) içindir. GitHub erişilemiyorsa `LAB-06-05` için yedek yolu (`+ → Container images`) kullanın.

- [ ] **Projeksiyona asla yansıtmayacağınız şeyler:** **Display Token** sayfası, `oc whoami -t`, `oc login --token=...`, `crc start` sonundaki `kubeadmin` parolası, `crc console --credentials`, `~/.kube/config`, `~/pull-secret.txt`, GCP proje kimliği ve harici IP.

---

## 7. Ders sonrası sıfırlama ve gün sonu durdurma disiplini

Bu modülde paylaşımlı cluster yoktur; her öğrenci kendi Sandbox'ında ve/veya kendi OpenShift Local ortamında çalışır. Ders sonunda iki şeyin temizlenmesi zorunludur: **proje/sır kalıntıları** ve **ENV-01 maliyetinin durdurulması**.

### 7.1 Öğrenci tarafı — ENV-00 (Developer Sandbox) temizliği

> **Uyarı:** Sandbox'ta size verilen `<KULLANICI>-dev` projesini **silmeyin**; yalnızca labların oluşturduğu nesneleri silin.

```bash
oc whoami
oc project -q
oc delete all -l course-lab=lab-06-01
oc delete all,configmap -l course-lab=lab-06-04
oc delete all -l app=hello-httpd
oc delete all -l course-lab=lab-06-05
oc delete service lb-test --ignore-not-found
oc get all,configmap,secret -l 'course-lab in (lab-06-01,lab-06-04,lab-06-05)'
oc get secret | grep hello-httpd || echo "no hello-httpd secrets"
```

**Açıklama:**

- İlk iki komut doğru kullanıcıda ve Sandbox projesinde olduğunuzu doğrular.
- Her labın etiketli kaynakları ve `all` dışındaki ConfigMap/Secret kalıntıları temizlenir; `hello-httpd` webhook Secret'ı kaldıysa `oc delete secret AD` ile silinir.
- Sonraki modüller (M07) için Sandbox kotası boş bırakılır.
- **Sır kontrolü (kendi bilgisayarında):**

```bash
history | grep 'sha256[~]' || echo "no token in history"
rm -f ~/.kube/config.before-m06
```

  **Açıklama:** Kabuk geçmişinde token kalmadığını denetler (`zsh`'te `history 1 | grep 'sha256[~]'`; `[~]` kalıbı `grep` satırının kendiyle eşleşmesini önler); `LAB-06-02` başında alınan kubeconfig yedeğini siler. Ortak/paylaşılan bir bilgisayar kullanan öğrenci `oc logout` çalıştırır ve tarayıcıda Console'dan **Log out** yapar.

### 7.2 Öğrenci tarafı — ENV-01 (OpenShift Local, GCP VM) temizliği ve gün sonu durdurma

> **Uyarı (yıkıcı işlem):** `oc delete project` geri alınamaz. Silmeden önce `oc whoami` (`developer`) ve `oc whoami --show-server` (`https://api.crc.testing:6443`) komutlarını mutlaka çalıştırtın.

VM'de:

```bash
oc config use-context crc-developer
oc whoami
oc whoami --show-server
oc get projects
```

**Açıklama:** Önce `developer` bağlamına dönüldüğünü doğrular. `lab06-console`, `lab06-a`, `lab06-b`, `lab06-inspect`, `lab06-catalog`, `lab06-limits` projelerinden kalan varsa `oc delete project AD` ile silinir (`default` veya `openshift-*` projelerine dokunulmaz).

> **Uyarı — Maliyet (gün sonu durdurma disiplini):** GCP VM'i çalıştığı sürece saatlik makine ve RHEL lisansı ücreti üretir. Sıra kritik önemdedir: **önce `crc stop`, sonra VM durdurma.** VM'i `crc stop` olmadan durdurmak cluster'ı bozabilir.

1. **VM'de OpenShift Local'ı durdurun:**

```bash
crc stop
crc status
```

   **Açıklama:** `crc stop` CRC VM'ini düzgünce kapatır. `crc status` çıktısında `CRC VM: Stopped` görünmelidir.

2. **Cloud Shell'de GCP VM'ini durdurun:**

```bash
source ~/crc-env.sh
gcloud compute instances stop "$VM_NAME" --zone="$ZONE"
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="value(status)"
```

   *(Betikle: `./05-stop-vm.sh --yes` önce SSH ile `crc stop` çalıştırır, sonra VM'i durdurur; ENV-01 kılavuzu H.2.)*

   **Doğrulama:** Son satır `TERMINATED` olmalıdır. Sınıfta her ENV-01 öğrencisinden `TERMINATED` gördüğüne dair **sözlü teyit** alın (GCP proje kimliği/IP içerebileceği için ekran görüntüsü paylaşmayın).

3. **Mac / yerel bilgisayar tarafı:**
   - SOCKS tüneli penceresinde `Ctrl+C`.
   - Firefox proxy ayarını **No proxy** konumuna geri alın.
   - `HTTPS_PROXY` ayarlanmış bir terminalde `unset HTTPS_PROXY`.
   - `LAB-06-05`'te geçici `/etc/hosts` satırı eklendiyse kaldırın.

**Kalmasında sakınca olmayanlar:** `~/bin/oc` (sonraki bütün modüllerde kullanılır), `~/m06/` altındaki sır içermeyen manifest ve rapor dosyaları (`<KULLANICI>` yer tutuculu), `~/pull-secret.txt` (`600` izinli, git dışında), durdurulmuş OpenShift Local instance'ı ve Sandbox projesi.

### 7.3 Eğitmen tarafı

- [ ] `demo-script.md` → "Demodan sonra temizlik" adımlarını uygulayın (`m06-demo` projesi; D1-ek yapıldıysa Developer görünümünün `Disabled` olduğu; `oc config use-context crc-developer`).
- [ ] Demo tarayıcı profilinde Console'dan çıkış yapın ve proxy ayarını sıfırlayın; SOCKS tünelini kapatın.
- [ ] Demo GCP VM'inde `crc stop` → Cloud Shell'de VM durdurma → `TERMINATED` teyidi.
- [ ] Toplanan `LAB-06-06` raporlarında veya mini proje teslimlerinde token, parola, kubeconfig veya gerçek Sandbox kullanıcı adı/IP varsa saklamayın.
- [ ] Sınıfta gözlemlenen yeni hataları, süre sapmalarını, Sandbox sürümünü ve "doğrulanmalı" sonuçlarını `field-notes.md`'ye işleyin.

---

## 8. Ek: Plan – README – demo – slayt – lab – hedef eşlemesi

Slayt taslağı (`slides/outline.md`) henüz hazırlanmamıştır; slayt sütunu modül planındaki S1–S6 bölümlemesidir.

| Plan bölümü | README bölümü | Demo | Slayt | Lab / etkinlik | Öğrenme hedefi |
|---|---|---|---|---|---|
| 1 Genel bakış | 1, 2 | — | S1 | Açılış: M04 → M06 köprüsü | H1–H6 (giriş) |
| 2 Ortamınız (ENV-00, ENV-01) | 3.1, 3.2 | — | S1 | `LAB-06-07` (ENV-01) | H2, H6 |
| 3 Web Console | 5.1 (5.1.1–5.1.8) | `D1` (+ `D1-ek`) | S1 | `LAB-06-01` | H1 |
| 4 `oc` CLI kurulumu | 5.2 | `D2` | S2 | `LAB-06-02` (A1–A3, B1, C) | H2 |
| 5 `oc login` (token, kubeconfig, context) | 5.3 (5.3.1–5.3.5) | `D2` | S2 | `LAB-06-02` (A4–A6, B2–B4), `LAB-06-07` | H2 |
| 11 Mimari (Console/`oc` → OAuth → API) | 6 | `D2`, `D3` | S2 / S4 | `LAB-06-01`, `LAB-06-02` | H1, H2 |
| 6 Project ve Namespace (+ roller) | 5.4 (5.4.1–5.4.4) | — | S3 | `LAB-06-03` | H3 |
| 7 `oc` ile `kubectl` ilişkisi | 5.5 | `D2`, `D3` | S4 | `LAB-06-04` | H4 |
| 8 Kaynakları inceleme | 5.6 (5.6.1–5.6.6) | `D3` | S4 | `LAB-06-04` | H4 |
| 9 Katalogdan ilk uygulama | 5.7 | `D4` | S5 | `LAB-06-05` | H5 |
| 10 Developer Sandbox yetki/kota kısıtları | 5.8 (5.8.1–5.8.6) | `D5` | S6 | `LAB-06-06` (challenge) | H6 |
| — (planda yok) Desteklenen/desteklenmeyen ve 4.22 ↔ 5.0 | 7 | — | S1 / S6 | — | H1, H6 |
| 12 Güvenlik (ve günlük operasyon) | 9 | `D2`, `D5` | S2 / S6 | `LAB-06-02`, `LAB-06-06`, `LAB-06-07` | H2, H6 |
| 13 Sorun giderme | 11 | — | S6 | Tüm labların "Sık Karşılaşılan Hatalar" tabloları | H1–H6 |
| 14 Gerçek hayat senaryosu & Mini proje | 12, 13 | — | S6 | Mini proje ("Proje keşif raporu") | H2–H6 |
| Uygulanmayan (Otomasyon, HA, Yedekleme, Performans) | 9 (son), 10 | — | — | `scripts/m06/preflight.sh` (salt okunur ön kontrol) | — |

**Plandan bilinçli güncellemeler:**

- Plan "Developer ve Administrator perspektifleri" başlığını koruyordu; README ve `LAB-06-01`, OpenShift 4.19+ ile birleşik görünümü ana yol olarak anlatır, Developer görünümünü (açıksa veya `kubeadmin` ile açılırsa) ikincil yol olarak verir.
- Plan "Developer Catalog" ifadesini anıyordu; 4.22 ve 5.0 kaynak koduna uygun olarak **Ecosystem → Software Catalog** adı esas alındı (eski ad not düşüldü).
- `LAB-06-03` ve README 5.4.4, `admin`/`edit`/`view` rolleri ve `oc get rolebindings` konusunu giriş düzeyinde kapsar (ayrıntılı RBAC yönetimi M10'dadır).
- README bölüm 13'te anılan `scripts/m06/seed-mini-project.sh` betiği repoda yer alır (`STATICALLY_VALIDATED`); ders öncesi ENV-00 ve ENV-01'de ön izleme, `--apply` ve `--delete` döngüsüyle doğrulanması önerilir.
