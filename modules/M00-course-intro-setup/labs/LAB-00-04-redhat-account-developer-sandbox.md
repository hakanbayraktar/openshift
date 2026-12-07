# LAB-00-04 — Red Hat Hesabı ve Developer Sandbox

Bu labda ücretsiz bir Red Hat hesabı açar, Developer Sandbox'ı (ENV-00) etkinleştirir ve OpenShift Web Console'a ilk kez girersiniz. Sandbox'ta hiçbir kaynak oluşturmazsınız; yalnızca girişin çalıştığını doğrular ve etrafa bakarsınız.

| | |
|---|---|
| **Modül** | M00 — Kursa Giriş ve Çalışma Ortamının Hazırlanması |
| **Seviye** | Seviye 0 |
| **Süre** | ~15 dk (Sandbox hazırlanma beklemesi hariç) |
| **Uyumlu ortamlar** | Tarayıcı, ENV-00 (Red Hat Developer Sandbox) |
| **Gerekli yetki** | Red Hat hesabı (Sandbox'ta developer düzeyi; cluster-admin yok) |
| **Öğrenci başına ortam** | Kendi Red Hat hesabı ve kendi Sandbox alanı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Bir Red Hat hesabı **açabileceksiniz**.
- Developer Sandbox'ı **etkinleştirip** OpenShift Web Console'a **giriş yapabileceksiniz**.
- Web Console'da kullanıcı adınızı ve size atanmış projeyi **bulabileceksiniz**.
- Sandbox'ın sınırlarını (30 gün, cluster-admin yok, 12 saatlik Pod sınırı) **listeleyebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 0 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** 12 dk · **Temizlik:** 0 dk
- **Uzun bekleme:** Sandbox ilk kez etkinleştirilirken ortamın hazırlanması birkaç dakika sürebilir (süre doğrulanmalı).
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Güncel bir web tarayıcısı (Chrome, Firefox, Edge, Safari). Açılır pencere (pop-up) engelleyicisi giriş adımlarını bozabilir.
- [ ] Erişebildiğiniz bir e-posta adresi.
- [ ] SMS alabilen bir telefon numarası. Red Hat, sahte hesapları engellemek için Sandbox kaydında geçerli bir telefon numarası ister.
- [ ] Kredi kartı **gerekmez**. Bir adımda ödeme bilgisi istenirse durun ve eğitmeninize sorun.

> **Not:** Sandbox erişimi **30 gün** sürer. Bu modülde etkinleştiriyorsunuz; Seviye 1'e (M05–M08) gelmeniz kendi hızınızda 30 günden uzun sürerse süre dolmuş olabilir. Resmî SSS'ye göre bir deneme bittikten sonra yeni bir 30 günlük deneme başlatılabilir (güncel koşullar doğrulanmalı). Etkinleştirme tarihinizi notlarınıza yazacaksınız (Adım 5).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | cluster-admin yok; 30 günlük erişim; kesintisiz 12 saat çalışan Pod'lar silinir; paylaşımlı, çok kiracılı cluster. Kayıt ekranlarının ve düğme adlarının güncel hali doğrulanmalı. Türkiye'den kayıt ve SMS doğrulaması doğrulanmalı. |

## Senaryo

Seviye 1'de OpenShift'e uygulama dağıtırken ücretsiz ana ortamınız Developer Sandbox olacak. Bu labda o ortamın kapısını açıyorsunuz: hesabınızı oluşturup Sandbox'ı etkinleştiriyor ve Web Console'a girebildiğinizi doğruluyorsunuz. Web Console'u ve `oc` komut satırı aracını asıl olarak M06'da öğreneceksiniz.

```mermaid
flowchart LR
    A[Red Hat hesabı<br/>sso.redhat.com] --> B[Developer Sandbox<br/>etkinleştirme<br/>telefon doğrulama]
    B --> C[OpenShift Web Console<br/>size ayrılmış proje]
```

Oluşturulacaklar: Red Hat hesabı; Sandbox erişimi. Sandbox'ta hiçbir uygulama veya kaynak oluşturulmaz.

## Adımlar

> **Not:** Web sitelerinin ekranları ve düğme adları zamanla değişebilir. Aşağıdaki düğme adları 2026-12-07 tarihinde Red Hat'in İngilizce sayfalarında görülen adlardır; sizin ekranınızda farklıysa anlamca en yakın düğmeyi seçin ve farkı eğitmeninize bildirin.

### Adım 1 — Red Hat hesabı açın

1. <https://developers.redhat.com/> adresine gidin.
2. Sağ üstteki **Log in or register** (Giriş yap veya kaydol) bağlantısına tıklayın. Red Hat'in ortak giriş sayfasına (`sso.redhat.com`) yönlendirilirsiniz.
3. Hesap oluşturma (register) seçeneğini seçin ve formu doldurun. Hesap türü sorulursa **kişisel (personal)** hesap seçin.
4. Red Hat'in gönderdiği e-postadaki doğrulama adımını tamamlayın (e-posta doğrulamasının zorunlu olup olmadığı doğrulanmalı; gelirse mutlaka tamamlayın).

> **Not:** Zaten bir Red Hat hesabınız varsa (örneğin daha önce bir Red Hat ürününü indirdiyseniz) yenisini açmayın; aynı hesapla devam edin. Kurumsal bir Red Hat hesabı yerine kişisel hesap kullanmanız önerilir; kurumsal hesaplar şirket politikalarına bağlı olabilir.

> **Dikkat:** Hesap parolanızı kimseyle paylaşmayın ve hiçbir dosyaya yazmayın. Bu hesap ileride OpenShift Local için gereken pull secret'a da erişim sağlayacak.

**Doğrulama:** <https://developers.redhat.com/> sayfasında sağ üstte adınızı veya hesap simgenizi görüyorsunuz.

### Adım 2 — Developer Sandbox'ı başlatın

1. <https://developers.redhat.com/developer-sandbox> adresine gidin.
2. **Start your sandbox for free** düğmesine tıklayın. Giriş yapmadıysanız Red Hat hesabınızla giriş yapmanız istenir.
3. İlk kez etkinleştiriyorsanız **telefon doğrulaması** istenir: ülke kodunu (Türkiye için **+90**) seçin, numaranızı girin ve SMS ile gelen kodu yazın.
4. Sandbox ortamınız hazırlanırken birkaç dakika bekleyin.

> **Not:** Red Hat, telefon numarasının yalnızca sahte hesapları önlemek için istendiğini, başka amaçla kullanılmayacağını ve bu nedenle sizi aramayacağını belirtir.

> **Not:** Bazı hesaplarda doğrulamadan sonra kısa bir onay süreci olabilir (doğrulanmalı). "Beklemede" benzeri bir mesaj görürseniz birkaç dakika sonra sayfayı yenileyin.

**Doğrulama:** Sandbox sayfasında OpenShift dahil ürünlerin listelendiği ve her birinin yanında **Launch** (başlat) düğmesi bulunan bir görünüm açıldı.

### Adım 3 — OpenShift Web Console'u açın

1. Ürün listesinde **OpenShift** kartındaki **Launch** düğmesine tıklayın. OpenShift Web Console yeni bir sekmede açılır.
2. Bir giriş yöntemi seçmeniz istenirse Sandbox'a ait seçeneği (ekranda **DevSandbox** olarak görünmesi beklenir; doğrulanmalı) seçin ve gerekirse Red Hat hesabınızla yeniden giriş yapın.
3. İlk girişte bir tanıtım turu (guided tour) önerilebilir. İsterseniz izleyin; isterseniz atlayın.

**Doğrulama:** Tarayıcıda OpenShift Web Console açık; sol tarafta bir gezinme menüsü ve üst çubukta kullanıcı adınız görünüyor.

### Adım 4 — Kullanıcı adınızı ve projenizi bulun

Hiçbir şey oluşturmadan yalnızca iki bilgiyi bulacaksınız.

1. **Kullanıcı adı:** Web Console'un sağ üst köşesindeki kullanıcı menüsünde yazan adı not edin. Bu, Sandbox'taki kullanıcı adınızdır; Red Hat hesap e-postanızla aynı olmayabilir.
2. **Proje (project):** OpenShift'te uygulamalar **proje** adı verilen alanlarda çalışır (Kubernetes'teki namespace kavramının OpenShift karşılığı; ayrıntısı M04 ve M06'da). Web Console'da bulunduğunuz projenin adı genellikle sayfanın üst kısmındaki **Project** açılır listesinde görünür. Sandbox size bir proje ayırır; adının kullanıcı adınızla başlayıp `-dev` ile bitmesi beklenir (doğrulanmalı).

> **İpucu:** Web Console'un menü düzeni OpenShift sürümüne göre değişebilir. Proje listesini bulamazsanız sol menüde **Home → Projects** (veya benzeri) bağlantısını arayın.

> **Dikkat:** Bu labda **hiçbir şey oluşturmayın**: uygulama, proje veya katalog öğesi eklemeyin. Sandbox paylaşımlı bir cluster'dır ve kaynak kotası sınırlıdır; dağıtım işlerini M06–M08'de yapacaksınız.

**Doğrulama:** Kullanıcı adınızı ve projenizin adını not ettiniz.

### Adım 5 — Notlarınızı alın

Kişisel reponuzdaki notlara (`openshift-notlarim`) veya kendi not defterinize şunları yazın:

```text
DEVELOPER SANDBOX
Etkinleştirme tarihi     :
Tahmini bitiş (+30 gün)  :
Sandbox kullanıcı adı    :
Proje adı                :
Giriş adresi             : https://developers.redhat.com/developer-sandbox
```

> **Dikkat:** Bu notlara **parola, token veya giriş komutu (`oc login ...` satırı)** yazmayın. Telefon numaranızı da yazmayın. Kullanıcı adı ve proje adı sır değildir; ancak public bir repoya koymak istemiyorsanız bu satırları yalnızca kendi not defterinizde tutun.

**Doğrulama:** Etkinleştirme ve tahmini bitiş tarihleri notlarınızda.

## Doğrulama

Lab başarıyla tamamlandıysa:

- [ ] Red Hat hesabınızla giriş yapabiliyorsunuz.
- [ ] Developer Sandbox'tan OpenShift Web Console'u açabiliyorsunuz.
- [ ] Web Console'da kullanıcı adınızı ve size atanmış projenin adını görebiliyorsunuz.
- [ ] Sandbox'ın üç sınırını sayabiliyorsunuz: 30 günlük erişim, cluster-admin yetkisinin olmaması, kesintisiz 12 saat çalışan Pod'ların silinmesi.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Doğrulama SMS'i gelmiyor | Ülke kodu yanlış, numara başında fazladan `0` var, operatör gecikmesi veya bölgesel kısıt | Ülke kodunu (+90) seçip numarayı başında `0` olmadan girin; birkaç dakika bekleyip yeniden deneyin. Sorun sürerse eğitmeninize bildirin (bölgesel davranış doğrulanmalı). |
| Giriş sonrası boş sayfa veya sonsuz yönlendirme | Tarayıcı eklentisi, çerez engeli veya pop-up engelleyici | Gizli/özel pencerede veya başka bir tarayıcıda deneyin; `redhat.com` alan adları için çerezlere izin verin. |
| "Hesabınızı doğrulayın" uyarısı | E-posta doğrulaması tamamlanmadı | Gelen kutunuzu ve istenmeyen (spam) klasörünü kontrol edip doğrulama bağlantısına tıklayın. |
| Kurumsal hesapla girişte farklı bir şirket giriş sayfası açılıyor | Kurumsal kimlik (SSO) yönlendirmesi | Kişisel e-postanızla açtığınız kişisel Red Hat hesabını kullanın. |
| Web Console'da "Forbidden" veya yetki hatası | Sandbox'ta yetkiniz olmayan bir sayfaya (ör. cluster ayarları) girmeye çalıştınız | Normaldir: Sandbox'ta cluster-admin yetkisi yoktur. Kendi projenize dönün. |
| Sandbox sayfası "expired" (süresi doldu) diyor | 30 günlük süre doldu | Resmî SSS sayfasındaki yönergeyle yeni deneme başlatın (koşullar doğrulanmalı); M06 öncesindeyseniz sorun değil. |

## Temizlik

Bu labda Sandbox'ta hiçbir kaynak oluşturulmadı; silinecek bir şey yoktur.

- Red Hat hesabınızı ve Sandbox erişiminizi **silmeyin**; Seviye 1'de kullanılacak.
- Paylaşımlı veya ortak bir bilgisayar kullandıysanız Web Console'dan ve Red Hat sitesinden **çıkış yapın** (sağ üst kullanıcı menüsü → **Log out**).

**Temizliği doğrulama:** Ortak bir bilgisayardaysanız <https://developers.redhat.com/> sayfasını yenilediğinizde sağ üstte yeniden **Log in or register** bağlantısını görmelisiniz.

## Challenge

Web Console'da hiçbir şey oluşturmadan, yalnızca menüleri inceleyerek şu üç soruyu yanıtlayın ve notlarınıza ekleyin:

1. Sandbox'ta çalışan **OpenShift sürümü** nedir?
2. M06'da `oc` komut satırı aracıyla bu cluster'a bağlanırken kullanacağınız **giriş komutunu** Web Console'un neresinden alabilirsiniz? (Yalnızca yerini bulun; komutun kendisini hiçbir yere kopyalamayın.)
3. Size ayrılmış projede şu anda çalışan bir Pod var mı?

**İpucu 1:** Birçok web uygulamasında sürüm bilgisi bir "Yardım" (`?`) menüsünün altındaki "Hakkında" sayfasında durur.
**İpucu 2:** Giriş komutu, kişisel bir token içerdiği için kullanıcı menüsünün altında saklanır.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre:** Telefon doğrulaması ve Sandbox hazırlanma beklemesi değişkendir. Sınıfta bu labı ders öncesi ödev olarak vermeniz önerilir; ilk derste yalnızca "Web Console açılıyor mu?" kontrolü yapın.
- Öğrencilerin bir kısmında SMS gecikebilir. Bekleyen öğrencileri `LAB-00-05`'e geçirin, sonra geri dönün.
- Sandbox'ın 30 günlük süresini sınıf takvimine göre planlayın: Seviye 1 dersleri M00'dan 30 günden daha sonraysa öğrencilere süre dolunca ne yapacaklarını hatırlatın.
- "Sandbox = ücretsiz ama sınırlı" mesajını vurgulayın; cluster-admin olmadığını M06'da ayrıca göstereceğinizi söyleyin.
- Ekranı yansıtırken kendi kullanıcı menünüzdeki giriş komutunu (token içerir) **göstermeyin**.
- Web Console'un görünümü OpenShift sürümüne göre değişir; ders öncesinde kendi Sandbox'ınızda ekranları kontrol edin ve lab metniyle fark varsa `instructor/field-notes.md`'ye yazın.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-07 |
| Ortam | — (henüz çalıştırılmadı) |
| Ürün sürümleri | — (Sandbox'taki OpenShift sürümü doğrulanmalı) |
| Kanıt | — (`evidence/LAB-00-04/` henüz yok) |

## Kaynaklar

- Developer Sandbox tanıtım sayfası: <https://developers.redhat.com/developer-sandbox> (2026-12-07)
- Developer Sandbox SSS (30 gün, telefon numarası, kredi kartı gerekmemesi, 12 saatlik Pod sınırı): <https://developers.redhat.com/developer-sandbox/FAQ> (2026-12-07)
- Developer Sandbox başlangıç sayfası: <https://developers.redhat.com/developer-sandbox/get-started> (2026-12-07)
