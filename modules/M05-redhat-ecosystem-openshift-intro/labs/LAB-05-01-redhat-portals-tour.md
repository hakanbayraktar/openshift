# LAB-05-01 — Red Hat Portallarında Yön Bulma

Bu labda Red Hat'in dört sitesinde (Hybrid Cloud Console, Customer Portal, Ecosystem Catalog, Red Hat Developer) kurs boyunca ihtiyaç duyacağınız on bir sayfayı bulur ve kendi "nerede ne var" tablonuzu doldurursunuz. Hiçbir şey indirmez, hiçbir kaynak oluşturmazsınız; pull secret'ın yalnızca **yerini** bulursunuz.

| | |
|---|---|
| **Modül** | M05 — Red Hat Ekosistemi ve OpenShift'e Giriş |
| **Seviye** | Seviye 1 |
| **Süre** | ~25 dk |
| **Uyumlu ortamlar** | Tarayıcı (cluster gerekmez). Adım 1 için bir terminal: kendi bilgisayarınız veya lab VM'iniz |
| **Gerekli yetki** | Kişisel Red Hat hesabı; cluster yetkisi gerekmez |
| **Öğrenci başına ortam** | Kendi Red Hat hesabı ve kendi tarayıcısı |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Bir ihtiyacın (indirme, pull secret, image bilgisi, yaşam döngüsü, bilgi bankası makalesi) **hangi portalın işi olduğunu** söyleyebileceksiniz.
- `oc` istemcisi, OpenShift Local, kurulum programı ve RHEL ISO'su için kendi işletim sisteminize ve mimarinize uygun paketi **belirleyebileceksiniz** (indirme M06'da).
- Pull secret'ın yerini **indirmeden ve kopyalamadan** gösterebileceksiniz.
- Bir container image'ının resmî katalog sayfasından registry, etiket ve mimari bilgisini **okuyabileceksiniz**.
- Ekran paylaşımında hesap bilgilerinizi **gizleyebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 3 dk · **Uygulama:** 20 dk · **Temizlik:** 2 dk + challenge (isteğe bağlı) 10 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 5.6 ve 5.7 bölümlerini okudunuz.
- [ ] Kişisel Red Hat hesabınızla giriş yapabiliyorsunuz (M00, LAB-00-04).
- [ ] Güncel bir tarayıcı. Açılır pencere engelleyicisi giriş sayfalarını bozabilir.
- [ ] Bir metin düzenleyici (tabloyu doldurmak için) veya kâğıt kalem.

> **Uyarı — Ekran paylaşımı ve kayıt:** Portalların sağ üstündeki hesap menüsü e-posta adresinizi, adınızı, hesap numaranızı veya kuruluş kimliğinizi gösterebilir. Bu labı ekran paylaşarak veya kayıt alarak yapıyorsanız: yalnızca tarayıcı sekmesini paylaşın, hesap menüsünü açmayın, abonelik sayfalarında hesap ve sözleşme numaralarını görünür bırakmayın. Tablonuza **hiçbir hesap numarası, e-posta adresi, telefon numarası veya sır** yazmayın.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| Tarayıcı (herhangi bir işletim sistemi) | DOCUMENTED | Portalların menü adları ve sayfa düzenleri sık değişir; bu lab menü yolu yerine "ne arıyoruz, hangi sitede" diye yazıldı. |
| Kurumsal (şirket) Red Hat hesabı | DOCUMENTED (kısıtlı) | Abonelik listesi ve pull secret sayfası kuruluş yöneticisinin ayarlarına göre farklı görünebilir. Kişisel hesap önerilir. |

## Senaryo

Kurs boyunca sık sık "şunu nereden indiriyorduk?", "pull secret neredeydi?", "bu image hangi registry'de?" sorularıyla karşılaşacaksınız. Bu soruların yanıtlarını labda bir kez, sakin bir zamanda bulup kendi tablonuza yazacaksınız. Tablo, M06 (`oc` kurulumu), ENV-01 (pull secret) ve M18 (kurulum programı) için başvuru kaynağınız olacak.

```mermaid
flowchart LR
    ME["Siz<br/>(tarayıcı)"] --> HCC["console.redhat.com<br/>Hybrid Cloud Console"]
    ME --> CP["access.redhat.com<br/>Customer Portal"]
    ME --> EC["catalog.redhat.com<br/>Ecosystem Catalog"]
    ME --> RHD["developers.redhat.com<br/>Red Hat Developer"]
    HCC --> T1["oc, OpenShift Local,<br/>kurulum programı, pull secret"]
    CP --> T2["yaşam döngüsü, bilgi bankası,<br/>registry service account, abonelikler"]
    EC --> T3["image sayfası:<br/>registry, etiket, mimari"]
    RHD --> T4["RHEL ISO, Sandbox"]
```

Oluşturulacaklar: `~/m05/portal-map.md` (veya kâğıt üzerinde aynı tablo). Red Hat tarafında hiçbir kaynak oluşturulmaz, hiçbir dosya indirilmez.

## Adımlar

> **Not:** Aşağıdaki adımlar size **ne aradığınızı** ve **hangi sitede** aradığınızı söyler, menü yolunu değil. Bir sayfayı bulamazsanız önce sitenin arama kutusunu, sonra ders notunun 5.6.5 ve 5.6.8 bölümlerindeki doğrudan adresleri deneyin. Bulduğunuz menü yolunu tablonuzun "Not" sütununa yazın; menü değiştiğinde bu notu güncellersiniz.

### Adım 1 — Çalışma tablonuzu ve mimari bilginizi hazırlayın

Önce tabloyu oluşturun. Linux veya macOS'ta (veya lab VM'inizde) bir terminal açın:

```bash
mkdir -p ~/m05
cat > ~/m05/portal-map.md <<'EOF'
# Portal haritam (LAB-05-01)

Tarih:
Makinemin işletim sistemi ve mimarisi:

| # | Aradığım şey | Site (portal) | Sayfanın adresi | Not |
|---|---|---|---|---|
| 1 | `oc` CLI indirme sayfası | | | Benim için doğru paket: |
| 2 | OpenShift Local indirme sayfası | | | |
| 3 | Pull secret (yalnızca yeri; indirilmedi, kopyalanmadı) | | | |
| 4 | OpenShift kurulum programı (Cluster Type sayfası) | | | |
| 5 | OpenShift ürün yaşam döngüsü sayfası | | | 4.22 bakım bitişi: / 5.0 tam destek bitişi: |
| 6 | Registry service account sayfası | | | |
| 7 | "How to request pull-secret rotation" makalesi | | | |
| 8 | Abonelik listem | | | Gördüğüm abonelik adları: |
| 9 | `ubi10/httpd-24` image'ının katalog sayfası | | | Registry: / Mimariler: |
| 10 | RHEL ISO indirme sayfası | | | Benim için doğru ISO: |
| 11 | Developer Sandbox sayfası | | | Bitiş tarihim: |
EOF
uname -sm
```

**Açıklama:**

- `mkdir -p ~/m05`: Bu modülün çalışma dizinini oluşturur; `-p` dizin zaten varsa hata vermez.
- `cat > DOSYA <<'EOF' ... EOF`: İki `EOF` satırı arasındaki metni dosyaya yazar (M01'den bildiğiniz "here document"). Tırnaklı `'EOF'`, metindeki özel karakterlerin kabuk tarafından yorumlanmasını engeller.
- `uname -sm`: İşletim sistemi çekirdeğinin adını (`-s`) ve makine mimarisini (`-m`) yazar.

**Örnek çıktı (son komut):**

```text
Linux x86_64
```

Mac'te `Darwin arm64` (Apple Silicon) veya `Darwin x86_64` (Intel) görürsünüz. Windows'ta PowerShell'de `$env:PROCESSOR_ARCHITECTURE` komutu `AMD64` veya `ARM64` yazar.

Bu bilgiyi tablonun "Makinemin işletim sistemi ve mimarisi" satırına yazın. İndirme sayfalarındaki adlarla eşleşmesi şöyledir: `x86_64` ile `amd64` aynı mimariyi, `arm64` ile `aarch64` da aynı mimariyi ifade eder.

> **İpucu:** Kurs reposunu klonladıysanız aynı tablonun hazır kopyası `modules/M05-redhat-ecosystem-openshift-intro/labs/files/lab-05-01/portal-map.md` dosyasındadır: `cp ~/openshift/modules/M05-redhat-ecosystem-openshift-intro/labs/files/lab-05-01/portal-map.md ~/m05/`. Terminal kullanmak istemiyorsanız tabloyu kâğıda çizin.

> **Not — Hangi makine?** `oc` istemcisini **hangi makinede** kullanacaksanız onun mimarisini yazın. Kursun ana yolunda `oc` hem GCP VM'inde (`x86_64`, Linux) hem de isteğe bağlı olarak kendi bilgisayarınızda çalışır (ENV-01 kılavuzu, G.3). İkisi farklıysa iki satır yazın.

**Doğrulama:** `cat ~/m05/portal-map.md` tablonun 11 satırını gösteriyor; mimari satırı dolu.

### Adım 2 — Hybrid Cloud Console: `oc`, OpenShift Local, kurulum programı

**Site:** <https://console.redhat.com> (Red Hat Hybrid Cloud Console). Kişisel hesabınızla giriş yapın.

Aradıklarınız (tablo satırı 1, 2, 4):

1. **`oc` CLI indirme sayfası (satır 1):** OpenShift bölümündeki (OpenShift Cluster Manager) **Downloads** sayfası. Sayfada "OpenShift command-line interface (oc)" benzeri bir başlık arayın. İşletim sistemi ve mimari seçimini kendi değerlerinize göre yapın ve "Benim için doğru paket" notuna paketin adını veya seçtiğiniz kombinasyonu yazın. **İndirmeyin.**
2. **OpenShift Local indirme sayfası (satır 2):** OpenShift Local'ın ("Local" veya "Red Hat OpenShift Local") indirme sayfası. Bu sayfada hem `crc` programının indirme düğmesi hem pull secret bölümü bulunur. **İndirmeyin.**
3. **Kurulum programı (satır 4):** "Create cluster" veya "Cluster Type" sayfası. Burada altyapı türleri (bulut sağlayıcıları, bare metal, sanallaştırma platformları) ve "Run it yourself" (kendiniz kurun) bölümü görünür. Bir altyapı seçtiğinizde "OpenShift Installer" indirme alanının işletim sistemi ve mimari sorduğunu görün. **İndirmeyin, cluster oluşturmayın.**

**Açıklama:** Ders notundaki doğrudan adresler (5.6.8): `https://console.redhat.com/openshift/downloads`, `https://console.redhat.com/openshift/create/local`, `https://console.redhat.com/openshift/install`. Bu adresleri ancak menüden bulamazsanız kullanın; amaç menüde yön bulmayı öğrenmektir.

> **Uyarı:** Cluster Type sayfasındaki yönetilen hizmet seçenekleri (ROSA, ARO, OpenShift Dedicated) bir bulut hesabına bağlanmanızı ve **ücretli** kaynak oluşturmanızı ister. Bu labda hiçbir sihirbazı başlatmayın. Bir deneme (trial) düğmesine de basmayın: 60 günlük OpenShift denemesi etkinleştirildiği anda başlar (ders notu 9, Maliyet).

**Doğrulama:** Tablonun 1, 2 ve 4. satırlarında site ve adres dolu; 1. satırda size uygun paket yazılı.

### Adım 3 — Pull secret'ın yerini bulun (indirmeden)

Aradığınız (satır 3): Pull secret'ın gösterildiği bölüm. İki yerde bulunur: OpenShift Local indirme sayfasında ve OpenShift Cluster Manager'ın ayrı pull secret sayfasında (`https://console.redhat.com/openshift/install/pull-secret`).

Sayfada pull secret için genellikle iki düğme bulunur: biri dosyayı indirir, diğeri içeriği panoya kopyalar (düğme adları doğrulanmadı). **İkisine de basmayın.**

1. Pull secret bölümünü ekranda bulun.
2. Bölümün başlığını ve sayfanın adresini tablonuza yazın.
3. Bu bölümün yanında pull secret'ın ne işe yaradığına dair bir açıklama var mı? Kısa notunu yazın.

> **Uyarı — Neden indirmiyoruz?** Pull secret bir paroladır. Bu labda ihtiyacınız yok; gerektiğinde (ENV-01, Faz F) doğrudan lab VM'ine, `600` izinli bir dosyaya, git deposunun dışına koyacaksınız. Gereksiz yere indirilen bir pull secret, unutulan bir "İndirilenler" klasöründe yıllarca kalabilir. Yanlışlıkla indirdiyseniz Adım 6'daki temizlik adımını uygulayın.

**Doğrulama:** Tablonun 3. satırı dolu; tarayıcınızın indirme geçmişinde pull secret dosyası **yok** (Adım 6'da kontrol edeceksiniz).

### Adım 4 — Customer Portal: yaşam döngüsü, registry service account, bilgi bankası, abonelikler

**Site:** <https://access.redhat.com> (Red Hat Customer Portal).

Aradıklarınız (satır 5–8):

1. **OpenShift ürün yaşam döngüsü sayfası (satır 5):** Red Hat'in "Product Life Cycles" sayfalarından OpenShift Container Platform'unki. Sayfada 4.22 için bakım desteği bitişini ve 5.0 için tam destek bitişini bulup tabloya yazın. Ders notundaki değerlerle (4.22 bakım: 2027-12-31; 5.0 tam destek: 2027-11-30) karşılaştırın. Farklıysa resmî sayfadaki tarih geçerlidir; farkı eğitmeninize bildirin.
2. **Registry service account sayfası (satır 6):** `registry.redhat.io` için hizmet hesabı oluşturulan sayfa ("Registry Service Accounts"). **Yeni hesap oluşturmayın**; yalnızca sayfayı bulun.
3. **Bilgi bankası makalesi (satır 7):** Portalın arama kutusuna `pull-secret rotation` yazın ve "How to request pull-secret rotation" başlıklı makaleyi bulun. Makalenin "Issue" (sorun) bölümünde hangi iki durum yazıyor? Not sütununa yazın.
4. **Abonelik listeniz (satır 8):** Hesabınızdaki abonelikleri gösteren sayfa (Customer Portal'ın abonelik yönetimi veya Hybrid Cloud Console'un abonelik bölümü). Gördüğünüz abonelik **adlarını** yazın (ör. Developer Subscription for Individuals). Hiç abonelik görmüyorsanız "yok" yazın; bu normaldir.

**Açıklama:** Customer Portal, "bir sorunun çözümü" ve "bir politikanın resmî metni" için gittiğiniz yerdir. Bilgi bankası makalelerinin bir kısmı (özellikle "Resolution" bölümü) aboneliği olan hesaplara açıktır; ücretsiz hesapta başlığı ve sorun bölümünü görüp çözümü göremeyebilirsiniz.

> **Uyarı:** Abonelik sayfasında hesap numarası, sözleşme numarası ve abonelik numarası gibi alanlar görünür. Bunları tablonuza yazmayın, ekran görüntüsü almayın.

**Doğrulama:** Tablonun 5–8. satırları dolu; 5. satırda iki tarih yazılı.

### Adım 5 — Ecosystem Catalog ve Red Hat Developer

**Site 1:** <https://catalog.redhat.com> (Red Hat Ecosystem Catalog).

Aradığınız (satır 9): M03 ve M04'te kullandığınız `ubi10/httpd-24` image'ının katalog sayfası. Arama kutusuna `ubi10/httpd-24` veya `httpd-24` yazın ve container image sonuçlarından UBI 10 olanı seçin. Sayfada şunları bulup tabloya yazın:

- Image'ın hangi registry'de olduğu (beklenen: `registry.access.redhat.com`).
- `10.3` etiketinin listede olup olmadığı.
- Desteklenen mimariler (ör. `amd64`, `arm64`).
- Sayfanın gösterdiği çekme (pull) komutu veya talimatı.

**Açıklama:** Ecosystem Catalog, bir image'ın Red Hat tarafından yayımlanıp yayımlanmadığını, hangi etiketlerin bulunduğunu ve güvenlik durumunu gördüğünüz resmî kaynaktır. İnternette bulduğunuz rastgele bir image adını kullanmadan önce burada aramak iyi bir alışkanlıktır. Sayfadaki alanların adları (ör. sağlık notu, "Get this image" sekmesi) **doğrulanmadı**; bulduğunuz adları not edin.

**Site 2:** <https://developers.redhat.com> (Red Hat Developer).

Aradıklarınız (satır 10–11):

1. **RHEL ISO indirme sayfası (satır 10):** RHEL'in indirme sayfası. 2026-12-07 itibarıyla en yeni sürüm RHEL 10.3'tür ve x86_64 ile aarch64 için "Boot ISO" ve "DVD ISO" seçenekleri vardır. Mimarinize uygun DVD ISO'nun adını yazın. **İndirmeyin** (birkaç GB'tır).
2. **Developer Sandbox sayfası (satır 11):** Sandbox'ınızın durumunu gösteren sayfa. Sandbox'ınız etkinse bitiş tarihini (veya kalan gün sayısını) tabloya yazın. LAB-05-02'yi ENV-00'da yapacaksanız sürenin dolmadığından emin olun.

**Doğrulama:** Tablonun 9–11. satırları dolu.

### Adım 6 — Gizlilik kontrolü

Tablonuzda sır olmadığını ve pull secret'ın indirilmediğini kontrol edin:

```bash
grep -n -i -E '@|auths|password|parola|token' ~/m05/portal-map.md || echo "tabloda hassas veri bulunmadi"
ls ~/Downloads 2>/dev/null | grep -i 'pull' || echo "indirilenlerde pull secret yok"
```

**Açıklama:**

- `grep -n -i -E 'DESEN' DOSYA`: Dosyada deseni arar; `-n` satır numarasını gösterir, `-i` büyük/küçük harf ayırmaz, `-E` `a|b` biçimindeki "veya" desenine izin verir. `@` e-posta adreslerini, `auths` pull secret içeriğini yakalar.
- `|| echo "..."`: Soldaki komut hiçbir şey bulamazsa (çıkış kodu 0 değilse) sağdaki mesajı yazar.
- `ls ~/Downloads 2>/dev/null | grep -i 'pull'`: İndirilenler klasöründe adında "pull" geçen dosya var mı bakar. `2>/dev/null`, klasör yoksa çıkan hata mesajını gizler. Tarayıcınız başka bir klasöre indiriyorsa yolu değiştirin.

**Örnek çıktı:**

```text
tabloda hassas veri bulunmadi
indirilenlerde pull secret yok
```

Tabloyu terminal kullanmadan doldurduysanız aynı kontrolü gözle yapın.

## Doğrulama

| Kontrol | Beklenen |
|---|---|
| Tabloda dolu satır sayısı | 11 satırın hepsinde site ve adres yazılı |
| Satır 1 ve 10 | Kendi işletim sisteminize ve mimarinize uygun paket/ISO adı yazılı |
| Satır 3 | Pull secret bölümünün adresi yazılı; dosya **indirilmedi, kopyalanmadı** |
| Satır 5 | 4.22 ve 5.0 için iki tarih yazılı |
| Satır 9 | Registry adı ve mimariler yazılı |
| Adım 6 | İki "bulunmadı/yok" mesajı |
| Sözlü kontrol | "Bir image'ın sertifikalı olup olmadığını nerede ararım?", "Bir çözüm makalesini nerede ararım?", "`oc`'u nereden indiririm?" sorularını tabloya bakmadan yanıtlayabiliyorsunuz |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| console.redhat.com açılınca sürekli giriş sayfasına dönüyor | Çerezler engelli, gizli pencere ayarı, eklenti | `redhat.com` alan adları için çerezlere izin verin; başka bir tarayıcı deneyin |
| Downloads sayfasında beklediğiniz araç yok | Sayfa düzeni değişti veya araç başka bir başlık altında | Sayfa içinde `oc` veya "command-line" arayın (Ctrl+F / Cmd+F); ders notu 5.6.8'deki ayna adresini deneyin |
| Pull secret bölümü "erişim yok" veya boş | Oturum süresi doldu veya kurumsal hesapta kısıt | Çıkış yapıp yeniden girin; kişisel hesabı kullanın |
| Pull secret'ı yanlışlıkla indirdiniz | "Download" düğmesine basıldı | Dosyayı silin (`rm ~/Downloads/pull-secret*` veya dosya yöneticisinden), çöp kutusunu boşaltın. Kopyaladıysanız panoya başka bir metin kopyalayın. Paylaşmadıysanız yenilemek gerekmez. |
| Abonelik sayfasında hiçbir şey yok | Developer programına katılım tamamlanmadı | Normaldir. İsterseniz developers.redhat.com'da RHEL indirme sayfasından programa katılımı tamamlayın (indirme gerekmez) |
| Bilgi bankası makalesinin çözüm bölümü kapalı | Makale aboneliği olan hesaplara açık | Normaldir; başlık ve sorun bölümü bu lab için yeterli |
| Ecosystem Catalog'da çok sayıda `httpd` sonucu | Farklı RHEL sürümleri ve üreticiler | Sonuçlarda "ubi10" ve yayıncı olarak Red Hat olanı seçin |
| Yaşam döngüsü sayfasındaki tarih ders notundan farklı | Red Hat tarihleri güncelledi | Resmî sayfa geçerlidir; farkı eğitmeninize ve `instructor/field-notes.md`'ye bildirin |

## Temizlik

Bu labda Red Hat tarafında hiçbir kaynak oluşturulmadı. Yapılacaklar:

1. Adım 6'daki iki kontrolün temiz olduğundan emin olun.
2. Ortak veya paylaşılan bir bilgisayar kullandıysanız bütün Red Hat sitelerinden **çıkış yapın** (hesap menüsü → Log out) ve tarayıcı geçmişini temizleyin.
3. `~/m05/portal-map.md` dosyasını **silmeyin**; M06'da ve ENV-01'de kullanacaksınız. Kişisel notlar reponuza ekleyebilirsiniz; sır içermediğini Adım 6'da doğruladınız.

**Temizliği doğrulama:** Paylaşılan bilgisayarda <https://console.redhat.com> adresini açtığınızda giriş sayfası geliyor.

## Challenge

Rehbersiz, yalnızca portalları kullanarak yanıtlayın ve tablonuzun altına ekleyin:

1. Red Hat Virtualization 4.4'ün ömür sonu (End of Life) tarihi nedir? Bu bilgiyi hangi portalda buldunuz?
2. Developer Sandbox'ta kesintisiz 12 saat çalışan bir Pod'a ne olur, uygulamanın kendisine ne olur? Yanıtı hangi sayfada buldunuz?
3. Ecosystem Catalog'da Google Cloud'un OpenShift için sertifikalı bir bulut sağlayıcısı olarak listelendiği sayfayı bulun. Hangi kategori altındaydı?

**İpucu 1:** Yaşam döngüsü sayfaları ürün bazındadır; arama kutusuna ürünün tam adını yazın.
**İpucu 2:** Sandbox'ın sık sorulan sorular (FAQ) sayfası.
**İpucu 3:** Katalog ana sayfasındaki kategorilerden biri bulut sağlayıcılarıdır.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1 ~3 dk, Adım 2 ~5 dk, Adım 3 ~3 dk, Adım 4 ~6 dk, Adım 5 ~5 dk, Adım 6 ~2 dk.
- **Canlı tur:** Labdan önce portal turunu projeksiyonda kendiniz yapın. Kendi hesap menünüzü açmayın; abonelik sayfasını göstermeden önce numaraları gizleyin veya o adımı anlatarak geçin. Pull secret bölümünü gösterirken düğmelerin üzerine gelmeyin.
- **Atlanamaz:** Adım 3 (pull secret'ın yeri, indirmeden) ve Adım 6 (gizlilik kontrolü). "Pull secret paroladır" cümlesini sınıfa tekrar ettirin.
- **Takılma noktaları:** Kurumsal hesapla giriş yapan öğrenciler farklı ekranlar görür; onları kişisel hesaba yönlendirin. Bazı öğrenciler Cluster Type sayfasında bir sihirbazı başlatmak ister; deneme veya bulut hesabı bağlama adımlarına geçmeden durdurun.
- **Menü değişikliği:** Bu lab bilerek menü yolu içermez. Ders öncesinde her sayfayı kendi hesabınızla bulun ve değişen adları `instructor/field-notes.md`'ye yazın. Son doğrulama tarihi: 2026-12-07.
- **Tablo bir başvuru kaynağıdır:** Öğrencilere M06'da `oc` indirirken bu tabloya bakacaklarını söyleyin.
- Ayrıntılı zaman planı ve sınıf soruları: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-07 |
| Ortam | — (henüz bir hesapla adım adım çalıştırılmadı) |
| Ürün sürümleri | — (tarayıcı tabanlı) |
| Kanıt | — (`evidence/LAB-05-01/` henüz yok; kanıt olarak yalnızca sır içermeyen, doldurulmuş tablo saklanır) |
| Açık engeller | Portal menü adları ve pull secret düğme adları doğrulanmadı; Ecosystem Catalog image sayfasındaki alan adları doğrulanmadı; bilgi bankası makalesinin ücretsiz hesapta görünen kısmı doğrulanmadı |

## Kaynaklar

- Red Hat Hybrid Cloud Console ve OpenShift Cluster Manager adresleri (`console.redhat.com/openshift`, `/openshift/downloads`, `/openshift/install`, `/openshift/install/pull-secret`): OpenShift belgeleri, `openshift/openshift-docs` `enterprise-5.0` dalı (`_attributes/common-attributes.adoc`, `modules/cli-installing-cli-web-console-linux.adoc`, `modules/installation-obtaining-installer.adoc`) — 2026-12-07
- OpenShift Local indirme ve pull secret: <https://console.redhat.com/openshift/create/local> (giriş gerektirir) — 2026-12-07
- Ürün yaşam döngüsü verisi: <https://access.redhat.com/product-life-cycles/api/v1/products?name=OpenShift%20Container%20Platform> — 2026-12-07
- Registry service account: <https://access.redhat.com/articles/RegistryAuthentication>, <https://access.redhat.com/terms-based-registry/> — 2026-12-07
- Pull secret yenileme makalesi: <https://access.redhat.com/solutions/6992996> — 2026-12-07
- Red Hat Ecosystem Catalog: <https://catalog.redhat.com/> — 2026-12-07
- RHEL indirme: <https://developers.redhat.com/products/rhel/download> — 2026-12-07
- Developer Sandbox ve SSS: <https://developers.redhat.com/developer-sandbox>, <https://developers.redhat.com/developer-sandbox/faq> — 2026-12-07
