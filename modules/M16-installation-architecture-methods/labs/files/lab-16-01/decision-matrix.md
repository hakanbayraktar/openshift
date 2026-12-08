# Kurulum Yöntemi Karar Matrisi

Bu şablon, bir senaryo için kurulum yöntemi seçeneklerini ağırlıklı ölçütlerle karşılaştırmanızı sağlar (LAB-16-01, M16 mini projesi). Kopyasını doldurun; fiyat, hesap bilgisi veya sır yazmayın.

## Senaryo

- **Senaryo adı:**
- **Hazırlayan / tarih:**

## 1. Eleme ölçütleri

Karşılanmazsa seçeneğin matrise hiç girmediği zorunlu kısıtlar. Örnek: "Kurulum ve işletim internetsiz yapılabilmeli", "Destekli bir yapılandırma olmalı", "Ek bulut bütçesi yok".

| # | Eleme ölçütü | Senaryodaki dayanağı |
|---|---|---|
| E1 | | |
| E2 | | |

Elenen seçenekler ve nedeni:

| Seçenek | Hangi eleme ölçütü | Gerekçe (kaynak: README bölümü / belge) |
|---|---|---|
| | | |

## 2. Ölçütler ve ağırlıklar

Ağırlıkların toplamı **100** olmalıdır. Hazır ölçütleri senaryoya göre değiştirebilir, silebilir veya yenisini ekleyebilirsiniz.

| # | Ölçüt | Ne soruyor | Ağırlık |
|---|---|---|---|
| Ö1 | Bağlantı uyumu | Kurulum ve işletim, senaryonun internet koşullarında yapılabiliyor mu? | |
| Ö2 | Altyapı sorumluluğu | Ekibin sağlaması gereken altyapı (DNS, yük dengeleyici, makineler, Ignition sunumu) kapasitesine uygun mu? (T1) | |
| Ö3 | Ekip becerisi ve arayüz | Ekibin bildiği araçlarla ve tercih ettiği arayüzle (CLI / web) uyumlu mu? | |
| Ö4 | Tekrarlanabilirlik ve denetlenebilirlik | Kurulum dosya tabanlı, sürüm kontrolüne alınabilir ve yeniden üretilebilir mi? | |
| Ö5 | Donanım uyumu | Eldeki makine sayısı, BMC ve kaynaklar seçeneğin gereksinimini karşılıyor mu? (T2) | |
| Ö6 | İşletim yükü | Kurulum sonrası günlük işletim (node ekleme, güncelleme, sorun giderme) ne kadar emek istiyor? | |
| | | **Toplam** | **100** |

## 3. Puanlama

Puan ölçeği: **1** = çok zayıf · **2** = zayıf · **3** = kabul edilebilir · **4** = iyi · **5** = çok iyi. Her hücreye puan ve **bir cümlelik gerekçe** yazın; gerekçesiz puan geçersizdir.

| Seçenek | Ö1 | Ö2 | Ö3 | Ö4 | Ö5 | Ö6 |
|---|---|---|---|---|---|---|
| Seçenek A: | puan — gerekçe | | | | | |
| Seçenek B: | | | | | | |
| Seçenek C: | | | | | | |
| Seçenek D: | | | | | | |

## 4. Ağırlıklı toplam

Her ölçüt için `puan × ağırlık`; satır toplamı en fazla 500'dür.

| Seçenek | Ö1 | Ö2 | Ö3 | Ö4 | Ö5 | Ö6 | **Toplam** |
|---|---|---|---|---|---|---|---|
| A | | | | | | | |
| B | | | | | | | |
| C | | | | | | | |
| D | | | | | | | |

## 5. Sonuç

- **En yüksek iki seçenek ve farkı:**
- **Yakın sonuç mu?** (fark < 10 puan) Evet / Hayır. Evetse kararı belirleyen ölçüt:
- **Önerilen topoloji** (makine sayısı ve rolleri):
- **Varsayımlar** (değişirse karar yeniden açılır):
- **Doğrulanmalı maddeler** (dayandığınız ama doğrulanmamış bilgiler):
