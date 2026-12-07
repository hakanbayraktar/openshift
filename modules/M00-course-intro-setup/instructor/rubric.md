# M00 — Mini Proje Değerlendirme Ölçütleri: "Makine kartım ve hazırlık raporum"

Bu dosya, M00 mini projesinde öğrencinin kişisel reposuna gönderdiği `hazirlik.md` dosyasını değerlendirmek için kullanılan ölçütleri içerir. Görev tanımı README bölüm 13'tedir.

> **Not:** Kursun geçme ölçütü (K-08) henüz karara bağlanmadı. Aşağıdaki eşik **geçici bir öneridir**; sahibin kararından sonra güncellenecektir.

## Ön koşul (geçit ölçütü)

| Ölçüt | Karşılanmazsa |
|---|---|
| Dosyada **parola, token, pull secret, `oc login` satırı, telefon numarası, seri numarası veya IP adresi yok.** | Teslim değerlendirilmez. Öğrenciye özel olarak bildirin; sızan bir token/parola varsa **önce iptal ettirip yenisini oluşturtun**, sonra dosyayı ve commit'i düzelttirin. Bu bir ceza değil, kursun en önemli kuralının pratiğidir. |

## Ölçütler

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Makine kartının eksiksizliği** | İşletim sistemi, mimari, işlemci/çekirdek, RAM, disk, sanallaştırma alanlarından biri veya birkaçı eksik | Altı alanın hepsi dolu | Altı alan dolu ve değerlerin hangi komutla bulunduğu belirtilmiş |
| 2 | **Araç sürümleri** | `git` veya `podman` sürümü yok | `git --version`, `podman --version` çıktıları ve editör adı var | Ek olarak Podman machine durumu ve `linux-lab` dağıtımı (`/etc/os-release`) yazılmış |
| 3 | **Ortam seçimi ve gerekçesi** | Seçim yok, ya da makine kartıyla çelişiyor (ör. 8 GB RAM ile "ENV-01 yerel" seçilmiş ve çelişki açıklanmamış) | Seviye 0 ve Seviye 1 için seçim var; gerekçe kart değerlerine dayanıyor | Gerekçe README 5.5'teki gereksinimlere açıkça atıf yapıyor; ücretli seçenek seçildiyse maliyet ve "deneysel" durumu fark edilmiş |
| 4 | **Sorun ve çözüm** | Yok veya yalnızca "sorun yaşamadım" | Bir sorun için belirti ve çözüm yazılmış (ya da "en çok neyi merak ettim" sorusu yanıtlanmış) | Belirti → neden → çözüm sırası net; hata mesajı (kişisel bilgilerden arındırılmış) alıntılanmış |
| 5 | **Git kullanımı** | Dosya GitHub'da yok veya yanlış repoda | Dosya kişisel repoda; commit GitHub'da görünüyor; commit mesajı anlamlı | Commit yalnızca ilgili dosyayı içeriyor; repoda `.gitignore` var |
| 6 | **Biçim** | Düz metin, okunması zor | Markdown başlıkları ve en az bir tablo | Düzenli başlık hiyerarşisi; tablo ve listeler doğru işleniyor |

## Geçici geçme eşiği (öneri)

- Geçit ölçütü karşılanmış **ve**
- Altı ölçütün hepsinde en az **Yeterli**.

"İyi" düzeyleri not için değil, geri bildirim için kullanılır.

## Değerlendirme süreci

1. Öğrencinin gönderdiği commit bağlantısını açın. Repo private ise erişim için eğitmenin collaborator olarak eklenmiş olması gerekir; erişemiyorsanız öğrenciden erişim isteyin, teslimi geçersiz saymayın.
2. Önce geçit ölçütünü kontrol edin (dosyanın tamamını ve commit geçmişini gözden geçirin).
3. Ölçütleri tabloya göre işaretleyin.
4. Her öğrenciye en az bir güçlü yan ve bir gelişim önerisi yazın.

## Geri bildirim örnekleri

- **Tutarsız gerekçe:** "Kartınızda 8 GB RAM var ve Seviye 1 için ENV-01'i yerelde seçmişsiniz. OpenShift Local'ın asgari boş bellek gereksinimini README 5.5'ten kontrol edip seçiminizi yeniden değerlendirir misiniz?"
- **Eksik alan:** "Sanallaştırma satırı boş. `LAB-00-01` Adım 6'daki komutla bulup ekleyebilir misiniz? Bu bilgi `LAB-00-05`'te Podman machine için gerekli."
- **İyi örnek:** "Sorunu belirti–neden–çözüm sırasıyla yazmanız çok iyi; bu biçimi kurs boyunca notlarınızda sürdürün."

## Sık görülen zayıflıklar

- Toplam RAM ile boş belleğin karıştırılması (ölçüt 3).
- `podman --version` yerine Podman Desktop sürümünün yazılması (ölçüt 2).
- Makine kartının ekran görüntüsü olarak eklenmesi; görüntüde bilgisayar adı veya kullanıcı adı görünmesi (geçit ölçütü).
- Dosyanın kurs reposunun klonuna yazılıp kişisel repo yerine oraya commit edilmeye çalışılması (ölçüt 5).
