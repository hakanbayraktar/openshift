# Buradan Başlayın

Bu sayfa, kursa başlamadan önce bilgisayarınızın ve hesaplarınızın hazır olduğunu tek bir kontrol listesiyle doğrulamanızı sağlar. Kontrol listesinin tek kaynağı bu dosyadır; diğer belgeler buraya bağlantı verir.

## 1. Nereden başlamalıyım?

1. Kursa yeniyseniz [M00 — Kursa Giriş ve Çalışma Ortamının Hazırlanması](modules/M00-course-intro-setup/README.md) modülünü baştan sona çalışın. Aşağıdaki maddelerin her biri M00'daki bir labla yapılır.
2. Sınıf eğitimine katılıyorsanız listeyi **ilk dersten önce** tamamlayın. Eğitmeniniz ilk derste listeyi sizinle birlikte kontrol eder.
3. Linux, container veya Kubernetes deneyiminiz varsa bile listeyi atlamayın; sonraki modüllerin hepsi bu hazırlığa dayanır.

## 2. "Hazırım" kontrol listesi

| # | Madde | Nasıl yapılır | Hangi seviye için |
|---|---|---|---|
| 1 | Bilgisayarınızı tanıdınız: işletim sistemi, CPU mimarisi, RAM, boş disk ve donanım sanallaştırma bilgisini "makine kartı"na yazdınız; kartı seçtiğiniz ortamın gereksinimleriyle karşılaştırdınız. | `LAB-00-01` | Hepsi |
| 2 | Bilgisayarınızda yönetici yetkiniz (Windows'ta yönetici, macOS/Linux'ta `sudo`) var; kurumsal bir kısıt yok. Kısıt varsa alternatif yolu eğitmeninizle belirlediniz. | `LAB-00-01`, `LAB-00-02` | Hepsi |
| 3 | Terminal, metin editörü ve Git kurulu; Git kimliğiniz (ad, e-posta) ayarlı. | `LAB-00-02` | Hepsi |
| 4 | GitHub hesabınız açık; kurs reposunu klonladınız; kişisel reponuza ilk commit'inizi gönderdiniz. | `LAB-00-03` | Hepsi |
| 5 | Red Hat hesabınız açık; Developer Sandbox'ı etkinleştirdiniz ve Web Console'a girdiniz. | `LAB-00-04` | Seviye 1 |
| 6 | Podman kurulu; bir test container'ı çalıştırdınız; `linux-lab` ortamı çalışıyor (veya alternatif Linux ortamınız hazır). | `LAB-00-05` | Seviye 0 |
| 7 | `oc` komut satırı aracı kurulu ve sürümünü görüntülüyor. | M06'da yapılır | Seviye 1 |
| 8 | Seçtiğiniz ortama göre: OpenShift Local (ENV-01) kuruldu ve başlatıldı **veya** eğitmen cluster'ı için giriş bilgilerini aldınız. Bu madde isteğe bağlıdır; Seviye 1'in ücretsiz yolu Developer Sandbox'tır. | ENV-01 kılavuzu (M06 öncesi) | Seviye 1 |
| 9 | Ağ erişimini denediniz: `github.com`, `quay.io`, `registry.access.redhat.com` ve `developers.redhat.com` adreslerine erişebiliyorsunuz; kurumsal proxy veya VPN engeli yok. | `LAB-00-05` | Hepsi |
| 10 | Öğrenci ön kontrol (preflight) betiğini çalıştırdınız ve çıktısını eğitmeninize ilettiniz. Betik hazır olana kadar `LAB-00-05` içindeki elle kontrol tablosunu doldurun. | `LAB-00-05` | Hepsi |

Kendi kopyanızda kutucuk olarak işaretlemek isterseniz:

```text
[ ] 1  Makine kartı dolduruldu ve gereksinimlerle karşılaştırıldı
[ ] 2  Yönetici yetkisi var / kurumsal kısıt çözüldü
[ ] 3  Terminal, editör, Git kurulu; Git kimliği ayarlı
[ ] 4  GitHub hesabı; kurs reposu klonlandı; kişisel repoya ilk commit
[ ] 5  Red Hat hesabı; Developer Sandbox etkin (Seviye 1)
[ ] 6  Podman kurulu; test container'ı çalıştı; linux-lab çalışıyor (Seviye 0)
[ ] 7  oc CLI kurulu (Seviye 1, M06)
[ ] 8  OpenShift Local veya eğitmen cluster'ı (Seviye 1, isteğe bağlı)
[ ] 9  Ağ erişimi denendi (proxy/VPN engeli yok)
[ ] 10 Preflight çıktısı eğitmene iletildi
```

> **Not:** Asgari donanım değerleri bu sayfaya kopyalanmaz. Doğrulanmış değerler ve doğrulama tarihleri `versions.yaml` dosyasında tutulur; ortamların ayrıntılı karşılaştırması `LAB_ENVIRONMENTS.md` dosyasında yer alacaktır (hazırlanıyor). `LAB-00-01` içinde, doğrulanmış gereksinimlerin özeti kaynaklarıyla birlikte verilir.

> **Not:** Ön kontrol betikleri hazırlanıyor: macOS ve Linux için `scripts/preflight/student-preflight.sh`, Windows için `scripts/preflight/student-preflight.ps1`. Betikler yalnızca okuma yapar; bilgisayarınızda hiçbir şeyi değiştirmez.

## 3. Takıldığınızda

1. Hata mesajını sonuna kadar okuyun ve not alın.
2. İlgili labın "Sık Karşılaşılan Hatalar" tablosuna bakın.
3. M00 ders notundaki "Sık Karşılaşılan Sorunlar ve Sorun Giderme" bölümüne bakın.
4. Hata mesajını (kişisel bilgilerinizi çıkararak) arama motorunda aratın.
5. Hâlâ çözülmediyse eğitmeninize; ne yaptığınızı, tam hata mesajını ve makine kartınızı birlikte gönderin.

## 4. Değişmez kurallar (özet)

- Bu kursun Seviye 0 ve Seviye 1 bölümleri **ücretsiz** bir yolla tamamlanabilir. Kredi kartı isteyen bir adımla karşılaşırsanız durun ve eğitmeninize sorun.
- Parola, token, pull secret, kubeconfig ve özel anahtarlar hiçbir zaman paylaşılmaz ve hiçbir repoya eklenmez.
- İçeriğini okumadığınız bir betiği çalıştırmayın.
- "Uyarı (yıkıcı işlem)" kutusuyla işaretli bir komutu, ne sileceğini anlamadan çalıştırmayın.

Ayrıntılar: M00 ders notu, "Lab güvenliği ve maliyet kuralları" bölümü.
