# LAB-16-01 — Kurulum Yöntemi Karar Matrisi ve ADR

Bu labda üç kısa senaryo için kısıtları çıkarır, karar ağacıyla aday yöntemleri bulur, ağırlıklı bir karar matrisiyle seçenekleri karşılaştırır ve bir senaryo için kararınızı mimari karar kaydı (ADR) olarak yazarsınız. Hiçbir şey kurulmaz; çıktınız iki Markdown dosyasıdır.

| | |
|---|---|
| **Modül** | M16 — Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~60 dk |
| **Uyumlu ortamlar** | Kâğıt veya herhangi bir metin düzenleyici; isteğe bağlı olarak `crc-host` üzerinde terminal |
| **Gerekli yetki** | Yok (hiçbir sisteme bağlanılmaz) |
| **Öğrenci başına ortam** | Kendi kâğıdı veya kendi Markdown dosyaları; 2–3 kişilik grup da olabilir |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Bir müşteri senaryosundan kurulum kararını etkileyen kısıtları (bağlantı, altyapı sahipliği, ekip becerisi, donanım, destek, bütçe) **ayırt edebileceksiniz**.
- IPI, UPI, Agent-based, Assisted ve yönetilen hizmet seçeneklerini bu kısıtlara göre **karşılaştırabileceksiniz**.
- Bir kurulum yöntemi ve topoloji **seçebilecek** ve kararınızı bir ADR ile **gerekçelendirebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli karar çalışması
- **Dağılım:** Adım 1 ~10 dk · Adım 2 ~10 dk · Adım 3 ~20 dk · Adım 4 ~15 dk · Adım 5 ~5 dk · Challenge (isteğe bağlı) ~15 dk
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 5.3, 5.4, 5.5 ve 5.6 bölümlerini okudunuz.
- [ ] Ortak mimari belgesindeki D0 karar ağacı ve T1, T2 tabloları açık: [`docs/architecture/installation-overview.md`](../../../docs/architecture/installation-overview.md).
- [ ] Şablonlar: [`files/lab-16-01/decision-matrix.md`](files/lab-16-01/decision-matrix.md) ve [`files/lab-16-01/adr-template.md`](files/lab-16-01/adr-template.md).

**İsteğe bağlı — `crc-host` üzerinde çalışacaksanız:**

```bash
mkdir -p ~/m16/lab-16-01
cp ~/openshift/modules/M16-installation-architecture-methods/labs/files/lab-16-01/*.md ~/m16/lab-16-01/
ls ~/m16/lab-16-01
```

**Açıklama:**

- `mkdir -p ~/m16/lab-16-01`: Bu labın çalışma dizinini oluşturur; `-p` ara dizinleri de oluşturur ve dizin zaten varsa hata vermez.
- `cp …`: Kurs reposundaki iki şablonu çalışma dizininize kopyalar. Repoyu `~/openshift` dışında bir yere klonladıysanız yolu ona göre değiştirin. Şablonları repo içinde değil, kopyalarında doldurun.
- `ls`: İki dosyanın (`adr-template.md`, `decision-matrix.md`) geldiğini gösterir.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| Kâğıt / metin düzenleyici | DOCUMENTED | Yok |
| `crc-host` (GCP VM) terminali | DOCUMENTED | Yalnızca dosya düzenleme; VM'in açık olması ücretlidir, bu lab için VM açmanız gerekmez |

## Senaryo

Bir danışmanlık ekibinde yeni işe başladınız. Ekip lideri size üç kısa talep veriyor ve her biri için "hangi kurulum yöntemi, hangi topoloji, neden?" sorusuna yazılı bir yanıt istiyor. Birinci talep tanıdık gelecek: bu kursun kendi ortam kararıdır.

### Senaryo 1 — Kursun bare metal prova ortamı

Kursun sahibi M18'de (bare metal çok node kurulum) kullanacağı ortamı seçecek.

- Kendi bilgisayarı: 8 GB RAM'li bir dizüstü; hiçbir cluster'ı yerelde çalıştıramaz.
- Bulut bütçesi varsayılan olarak **sıfır**; her ücretli kaynak açık onay ister. Google Cloud deneyimi var, AWS hesabı henüz yok.
- Elinde fiziksel sunucu yok; ileride 3–5 sunucu edinebilir (kesin değil).
- Amaç: Agent-based Installer ile 3 control plane + 2 worker kurulumunu en az bir kez gerçekten yapmak ve kaydını almak.
- Seçenekler: `ENV-08` fiziksel sunucular · `ENV-07 (tek host)` tek büyük GCP VM içinde libvirt guest'leri · `ENV-04 (GCP VM)` libvirt içinde yalnızca SNO · `ENV-10 (AWS bare metal)` AWS metal instance'ları.

### Senaryo 2 — Kapalı ağdaki üretim tesisi

**Anadolu Elektronik**, savunma sektörüne parça üreten bir şirket.

- Üretim ağı internete **hiçbir zaman** çıkmıyor; yazılım güncellemeleri, taranmış bir ortamdan taşınabilir disklerle içeri alınıyor.
- Beş fiziksel sunucu var; hepsinde BMC (uzaktan yönetim kartı) bulunuyor.
- Kurumsal DNS'i ve yük dengeleyicileri ağ ekibi yönetiyor; her değişiklik bir talep ve onay sürecinden geçiyor.
- BT ekibi dört kişi; Linux ve VMware biliyorlar, Kubernetes'i yeni öğreniyorlar.
- Denetçiler, kurulumun "tekrarlanabilir ve belgelenmiş" olmasını istiyor.
- Bir OpenShift aboneliği satın alınacak; destekli bir yapılandırma şart.

### Senaryo 3 — Mağaza zinciri

**Kuzey Market**, 30 mağazalı bir perakende zinciri.

- Her mağazada tek bir küçük sunucu barındırılabiliyor; mağazada BT personeli yok.
- Mağazaların internet bağlantısı var ama zaman zaman kesiliyor.
- Merkezde üç kişilik bir platform ekibi var; web arayüzlerini tercih ediyorlar.
- Mağaza uygulaması kesilirse kasalar yerel önbellekle bir süre çalışabiliyor.

## Adımlar

### Adım 1 — Kısıtları çıkarın

Her senaryo için aşağıdaki altı başlığın altına senaryodan bir cümle yazın. Senaryo bir başlık hakkında bir şey söylemiyorsa "belirtilmemiş" yazın ve bunu bir **varsayım** olarak işaretleyin.

| Kısıt | Senaryo 1 | Senaryo 2 | Senaryo 3 |
|---|---|---|---|
| Kurulumda ve işletimde internet | | | |
| Altyapı kimin, nerede (bulut / veri merkezi / uç) | | | |
| Ekip becerisi ve arayüz tercihi | | | |
| Donanım (sayı, BMC, büyüklük) | | | |
| Destek gereksinimi | | | |
| Bütçe ve maliyet modeli | | | |

**Açıklama:** Kurulum kararlarında en sık yapılan hata, önce aracı seçip sonra gerekçe aramaktır. Kısıt tablosu bunu tersine çevirir: önce "neye mecburuz?", sonra "hangi araç buna uyar?". Varsayımları ayrı işaretlemek, ADR'de "bu varsayım değişirse kararı yeniden açarız" diyebilmenizi sağlar.

**Doğrulama:** Her hücrede bir cümle veya "belirtilmemiş (varsayım: …)" var. Senaryo 2'nin internet satırında "hiçbir zaman" ifadesi görünüyor.

### Adım 2 — Karar ağacıyla adayları bulun

Ortak belgedeki D0 karar ağacını her senaryo için kökten yaprağa izleyin. Her senaryo için ağacın sizi götürdüğü **bir veya iki aday yöntemi** ve **bir aday topolojiyi** yazın.

| | Aday yöntem(ler) | Aday topoloji | Ağaçta hangi soruda ayrıldınız? |
|---|---|---|---|
| Senaryo 1 | | | |
| Senaryo 2 | | | |
| Senaryo 3 | | | |

**Açıklama:** Karar ağacı seçenekleri **daraltır**, karar vermez. Topoloji ayrı bir karardır (README 5.5): aynı yöntemle SNO da, compact da, 3+N de kurulabilir. "Ağaçta hangi soruda ayrıldınız?" sütunu, kararınızı belirleyen kısıtı adlandırmanızı ister.

> **İpucu:** Senaryo 1'de "yöntem" sorusu kolaydır (plan Agent-based Installer'ı zaten söylüyor); asıl karar **ortamdır**. Ortam seçenekleri ile topoloji arasındaki ilişkiye bakın: `ENV-04 (GCP VM)` 3+2 topolojisini kurabilir mi?

**Doğrulama:** Her senaryo için en az bir aday yöntem ve bir topoloji var; Senaryo 2'nin adayları arasında Assisted Installer **SaaS** yok (neden olmadığını bir cümleyle not edin). Kurum içi Assisted Service bağlantısız çalışabilir ama önce onu barındıracak bir yönetim cluster'ı (multicluster engine) ister; Anadolu Elektronik'in henüz hiç cluster'ı yoktur.

### Adım 3 — Karar matrisini doldurun

`decision-matrix.md` dosyasını açın. **Senaryo 2** için matrisi tam doldurun; Senaryo 1 ve 3 için yalnızca en iyi iki seçeneği kısa bir tabloyla karşılaştırın.

1. Seçenekleri satırlara yazın. Senaryo 2 için en az dört seçenek: Agent-based Installer, Assisted Installer, IPI (bare metal), UPI.
2. Ölçütleri ve ağırlıkları belirleyin. Şablonda altı ölçüt hazır; ağırlıkların toplamı 100 olmalı. Senaryonun kısıtlarına göre ağırlıkları **siz** dağıtın.
3. Her hücreye 1–5 puan ve **bir cümlelik gerekçe** yazın. Gerekçesiz puan geçersizdir.
4. Ağırlıklı toplamı hesaplayın: her ölçüt için `puan × ağırlık`, satır toplamı.
5. En yüksek iki seçeneğin farkı 10 puandan azsa "yakın sonuç" yazın ve hangi ölçütün kararı belirlediğini not edin.

**Açıklama:**

- **Neden ağırlık?** "Her şey önemli" diyen bir matris karar vermez. Senaryo 2'de bağlantısız çalışabilme bir tercih değil, bir zorunluluktur; böyle bir ölçüt ya çok yüksek ağırlık alır ya da bir **eleme ölçütü** olur (karşılamayan seçenek matrise hiç girmez). Şablon iki yolu da destekler.
- **Gerekçe kaynağı:** Gerekçeler README 5.3–5.7, ortak belgedeki T1 ve T2 tablolarına ve `architecture.md` bölüm 4'teki karşılaştırma tablosuna dayanmalıdır. "Bence daha kolay" bir gerekçe değildir; "belge bağlantısız ortam için Agent-based'i önerir (`installation-process.adoc`)" bir gerekçedir.
- **Destek:** Seçtiğiniz yöntem–platform–topoloji üçlüsünün desteklenen listede olduğunu kontrol edin (README 5.4'teki tablo, 7. bölüm).

**Doğrulama:** Senaryo 2 matrisinde ağırlıklar 100'e tamamlanıyor; her hücrede puan ve gerekçe var; toplamlar doğru hesaplanmış.

### Adım 4 — ADR yazın

`adr-template.md` dosyasını Senaryo 2 için doldurun. Şablonun başlıkları:

- **Bağlam:** Adım 1'deki kısıtlar; varsayımlar ayrı madde.
- **Değerlendirilen seçenekler:** Matristeki seçenekler; her biri için bir artı, bir eksi.
- **Karar:** Seçilen yöntem, topoloji (makine sayısı ve rolleri) ve ağ varyantı (VIP veya kurumun yük dengeleyicisi). Bir cümleyle "neden".
- **Sonuçlar:** Kabul edilen riskler; bu kararın getirdiği ek işler (ör. mirror registry, DNS talepleri); birinci gün kararları; kararın yeniden açılacağı koşul.

**Açıklama:** ADR kısa olmalıdır: bir sayfa yeterlidir. Yazarken şu soruyu sorun: "Altı ay sonra bu ekibe katılan biri, yalnızca bu sayfayı okuyarak neden bu yolu seçtiğimizi ve neyi bilerek kabul ettiğimizi anlayabilir mi?"

> **Uyarı:** ADR'ye fiyat yazmayın. Maliyet etkisini "abonelik gerekir", "ek donanım gerekir", "bulut kaynağı saatlik ücretlenir" düzeyinde ifade edin. Fiyatlar sık değişir ve bu modülde doğrulanmadı.

**Doğrulama:** ADR'nin dört başlığı da dolu; en az bir reddedilen seçenek ve reddedilme gerekçesi var; en az bir kabul edilen risk var; "yeniden açma koşulu" yazılmış.

### Adım 5 — Kendi kendinize kontrol

Aşağıdaki soruları yanıtlayın. Bir soruya "hayır" diyorsanız ilgili adıma dönün.

1. Senaryo 2 kararınız internetsiz kurulum ve işletimi karşılıyor mu? Mirror registry'yi ADR'nin "Sonuçlar" bölümünde andınız mı?
2. Seçtiğiniz topolojide etcd çoğunluğu (quorum) var mı? Beş sunucuyu nasıl dağıttınız (ör. 3 control plane + 2 worker)?
3. Ağ ekibinden hangi DNS kayıtlarını talep edeceğinizi biliyor musunuz (README 5.6)?
4. Senaryo 3'te 30 mağaza için seçtiğiniz topolojinin yüksek erişilebilirlik eksikliğini nasıl karşıladınız?
5. Senaryo 1'deki seçiminiz "bütçe sıfır" kısıtıyla nasıl uzlaşıyor? Hangi adım sahibin onayını gerektiriyor?

## Sonuç Doğrulaması

- [ ] Kısıt tablosu üç senaryo için dolu; varsayımlar işaretli.
- [ ] Senaryo 2 karar matrisi: en az dört seçenek, ağırlıklar toplamı 100, her hücrede puan + gerekçe.
- [ ] Senaryo 1 ve 3 için en iyi iki seçeneğin kısa karşılaştırması.
- [ ] Senaryo 2 ADR'si: dört başlık dolu, reddedilen seçenek, kabul edilen risk, yeniden açma koşulu.
- [ ] Hiçbir dosyada fiyat, hesap bilgisi veya sır yok.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Matriste her seçenek benzer puan aldı | Ağırlıklar eşit dağıtıldı veya zorunlu kısıt ölçüt olarak sulandırıldı | Zorunlu kısıtı eleme ölçütüne çevirin; kalan ağırlıkları senaryoya göre yeniden dağıtın |
| Senaryo 2'de Assisted Installer seçildi | Hybrid Cloud Console'daki Assisted Installer'ın Red Hat'in SaaS'ına bağlandığı gözden kaçtı | README 5.4 ve 5.7: Assisted **SaaS** bağlantısız kullanılamaz; kurum içi Assisted Service mirror ile bağlantısız çalışır ama önce bir yönetim cluster'ı gerektirir |
| Senaryo 2'de "IPI" yazıldı, gerekçe "installer her şeyi kurar" | Bare metal'de IPI'nin de sunucu, ağ ve yük dengeleme hazırlığı istediği unutuldu | README 5.3, istisna paragrafı |
| Senaryo 3'te compact veya 3+N seçildi | Mağaza başına tek sunucu kısıtı atlandı | Kısıt tablosuna geri dönün; SNO ve HA eksikliğinin telafisi |
| ADR uzun bir teknik rehbere dönüştü | ADR ile kurulum kılavuzu karıştırıldı | ADR "ne ve neden"dir; "nasıl" M18'in işidir |
| Senaryo 1'de AWS bare metal "en iyi" çıktı ama bütçe kısıtı yok sayıldı | Ölçüt olarak maliyet eklenmedi | "Bütçe sıfır" bir eleme ölçütüdür veya sahibin onayına bağlanır; ADR'de açıkça yazın |

## Temizlik

Bu lab hiçbir kaynak oluşturmaz. Doldurduğunuz dosyalarda sır yoktur ve mini projede (README 13) yeniden kullanılır; silmeyin. `crc-host` üzerinde çalıştıysanız ve VM'i yalnızca bu lab için açtıysanız VM'i durdurun (ENV-01 H.2).

## Challenge

1. **Duyarlılık analizi:** Senaryo 2'de tek bir kısıtı değiştirin: "Üretim ağı onaylı bir vekil sunucu üzerinden Red Hat adreslerine çıkabilir." Kararınız değişiyor mu? Matrisin hangi ağırlıkları değişir? ADR'nizin "Yeniden açma koşulu" bölümüne bu durumu ekleyin.
2. **Dördüncü senaryo:** Kuzey Market'in merkezi, e-ticaret sitesi için AWS'de bir cluster istiyor; ekip AWS'yi iyi biliyor ama cluster'ı işletecek kişi sayısı az. IPI, mevcut VPC'ye IPI ve ROSA arasında karar verin. Yalnızca bu modülde doğrulanmış bilgileri kullanın (README 5.4, M05 5.3); doğrulanmamış bir bilgiye dayandığınız yeri "doğrulanmalı" diye işaretleyin.

**İpucu:** Challenge 2'de "cluster'ı kim işletecek?" sorusu, D0 ağacının ikinci sorusudur. (Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Kısıt çıkarma ~10 dk, karar ağacı ~10 dk, matris ~20 dk, ADR ~15 dk, kontrol ~5 dk. Sınıfta 2–3 kişilik gruplarla çalıştırın; her grup Senaryo 2'yi tam, diğerlerini kısa yapar.
- **Vurgulanacak noktalar:** (1) Önce kısıt, sonra araç. (2) Zorunlu kısıt eleme ölçütüdür. (3) ADR "ne ve neden"dir, "nasıl" değil. (4) Senaryo 1, kursun kendi kararıdır: öğrencilerin farklı bir sonuca varması hata değildir; gerekçe tutarlıysa tartışmaya değerdir.
- **Takılma noktaları:** Öğrenciler Assisted Installer'ı "en kolay" olduğu için bağlantısız senaryoda seçer; bare metal IPI'yi "her şeyi installer yapar" sanır; Senaryo 3'te 30 mağaza için 3 node önerir. Bu üç hatayı sınıf tartışmasında açın.
- **Tartışma sorusu:** "Senaryo 2'de UPI neden kötü bir seçim değil de ikinci tercih?" (Tam denetim ve denetlenebilirlik sağlar; ama CSR onayı, bootstrap yönetimi ve Ignition sunumu gibi elle adımlar çoktur ve dört kişilik yeni bir ekip için hata yüzeyi büyüktür.)
- **Grup sunumu:** Zaman varsa her grup Senaryo 2 kararını 2 dakikada sunar; tahtaya seçilen yöntem ve topolojiyi yazın, farklı sonuçların hangi ağırlıktan doğduğunu gösterin.
- Model yanıtlar ve puanlama: `instructor/challenge-solutions.md`, `instructor/rubric.md`. Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | Kâğıt / metin düzenleyici (sistem gerektirmez) |
| Kanıt | — (`evidence/LAB-16-01/` henüz yok; sahibin doldurduğu, temizlenmiş örnek karar matrisi ve ADR eklenecek) |
| Açık engeller | Yok. Senaryo 1'deki ortam seçenekleri ADR-0001 taslağına dayanır; ADR-0001 kesinleştiğinde senaryo metni güncellenir. |

## Kaynaklar

- Yöntemler ve belgenin öneri sırası: `openshift-docs` `enterprise-5.0` → `modules/installation-process.adoc`, `modules/installation-overview.adoc` — 2026-12-08
- Desteklenen yöntemler: `modules/installing-preparing-supported-installation-methods-reference.adoc` (iki dal) — 2026-12-08
- Agent-based platform ve topolojileri: `modules/understanding-agent-install.adoc` — 2026-12-08
- Asgari kaynaklar: `modules/installation-minimum-resource-requirements.adoc` — 2026-12-08
- Ortak mimari belgesi (D0, T1, T2): [`docs/architecture/installation-overview.md`](../../../docs/architecture/installation-overview.md)
