# M07 — Değerlendirme Ölçütleri: LAB-07-07 Yayın Raporu ve Mini Proje

Bu belge, M07 modülündeki iki yazılı teslimi değerlendirmeniz için hazırlanmıştır:

- **A.** `LAB-07-07` yayın raporu: kanarya yayınının (%10 → %50 → %100), hatalı `v3` denemesinin ve geri çekmenin ölçümlerle kaydı. Model çözüm ve örnek rapor: `instructor/challenge-solutions.md`, LAB-07-07 bölümü.
- **B.** M07 mini projesi "notes-api'yi yayına alın: build, TLS, kanarya ve geri dönüş notu" (görev tanımı README bölüm 13). Ölçütler modül planındaki beş başlıktır: **çalışırlık, TLS, sürümleme, geri dönüş kanıtı, notların açıklığı**.

> **Not:** Aşağıdaki geçme eşikleri modül düzeyinde önerilen değerlendirme eşikleridir; sınıfınızın genel değerlendirme politikasına göre uyarlayabilirsiniz.

## İçindekiler

- A. LAB-07-07 — Kanarya Yayını Raporu
  - A.1 Geçit ölçütleri (sır hijyeni dahil)
  - A.2 Ölçüt tablosu
  - A.3 Geçme eşiği önerisi
  - A.4 Canlı kontrol (eğitmen, isteğe bağlı)
  - A.5 Geri bildirim örnekleri
- B. Mini Proje — Dağıtım Notu (README bölüm 13)
  - B.1 Geçit ölçütleri (sır hijyeni dahil)
  - B.2 Ölçüt tablosu (beş başlık)
  - B.3 Geçme eşiği önerisi
  - B.4 Hızlı kontrol listesi
  - B.5 Geri bildirim örnekleri

---

## A. LAB-07-07 — Kanarya Yayını Raporu

### A.1 Geçit ölçütleri

Herhangi bir geçit ölçütü sağlanmazsa raporu puanlamadan önce düzeltme isteyin.

| Ölçüt | Karşılanmazsa |
|---|---|
| **Sır hijyeni:** Raporda erişim token'ı (`sha256~`), parola, kubeconfig içeriği, `oc get bc -o yaml` çıktısı (webhook sırları, `secret:` alanları), `oc get secret -o yaml` çıktısı veya e-posta adresi bulunmaz. Sandbox kullanıcı adı yerine `<KULLANICI>` yazılır. | Rapor **geçmez**. Öğrenciye özel olarak bildirin. Webhook sırrı sızdıysa ilgili BuildConfig'i silip yeniden oluşturmasını, token sızdıysa `oc logout` yapmasını isteyin. |
| **Son durum:** Trafiğin %100'ü sağlıklı sürümde (`notes-api-v2`); `v3` Route'tan çıkarılmış ve silinmiş. | Eksik görev; A.3'e göre yeniden teslim. |
| **Ölçüm zorunluluğu:** Her aşama için `oc set route-backends` tablosu ve en az bir sayım (sürüm veya durum kodu) yazılı. | Yalnızca "yaptım" diyen satırlar kabul edilmez; geri gönderin. |

Hızlı sır hijyeni taraması (teslim edilen dosyada):

```bash
grep -n -i -E 'sha256[~]|password|parola|secret:|client-key-data|certificate-authority-data|BEGIN (RSA |EC )?PRIVATE KEY|@' rapor.md || echo "no gate violation pattern found"
```

**Açıklama:** Desen token önekini, parola sözcüklerini, BuildConfig'teki `secret:` alanlarını, kubeconfig anahtar alanlarını, özel anahtar başlıklarını ve e-posta adreslerini yakalar. Eşleşme çıkarsa satırı gözle inceleyin ("webhook sırrını yazmadım" gibi bir cümle ihlal değildir).

### A.2 Ölçüt tablosu

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Kademeli geçiş (Görev 3–4)** | Aşamalardan biri atlanmış (ör. doğrudan %100) veya ağırlıklar yanlış Service'e verilmiş | %10, %50, %100 aşamalarının her biri `oc set route-backends` tablosu ve sürüm sayımıyla kanıtlanmış | Sayımların ağırlıklarla neden tam örtüşmediği (rastgele seçim, örneklem büyüklüğü) kısaca açıklanmış |
| 2 | **v2'nin build'i ve hazırlığı (Görev 2)** | `v2` Route'a bağlanmadan önce doğrulanmamış veya readiness probe yok | `notes-api-v2` build'i `Complete`, 2 kopya, probe var; seçilen yol (A/B) yazılmış | Yol A (fork) uygulanmış veya Yol B seçilmişse üretimde neden A'nın doğru olduğu gerekçelendirilmiş |
| 3 | **Hatalı sürümün tespiti (Görev 5)** | `500`'ler ölçülmemiş veya "Pod çalışıyor, sorun yok" denmiş | `count_codes` ile `500` oranı ölçülmüş ve yaklaşık olarak ağırlıkla (%10) ilişkilendirilmiş | Sağlık kontrollerinin bu hatayı neden yakalamadığı (`FAULT_MODE=errors` yalnızca `/api/notes*`) net açıklanmış |
| 4 | **Geri çekme (Görev 6)** | `v3` silinmeden önce Route'tan çıkarılmamış veya geri çekme sonrası ölçüm yok | Önce Route'tan çıkarılmış, sonra silinmiş; geri çekme sonrası `count_codes` yalnızca `200` | Sıranın neden önemli olduğu yazılmış (Route'ta asılı kalan referans, aynı adla sonradan açılan bir Service'in sessizce pay alması, süren bağlantılar; router uç noktası olmayan Service'i ağırlık hesabından çıkarır) |
| 5 | **Rapor soruları (1–5)** | İkiden fazla soru yanıtsız veya yanlış | Beş soru da yanıtlanmış; geri dönüş komutu doğru ve tek satır | Soru 4 ve 5'te kanaryanın etkiyi nasıl sınırladığı ve otomasyon önerisi somut (hata oranı eşiği, metrik kaynağı) |

### A.3 Geçme eşiği önerisi

- A.1 geçit ölçütlerinin **tamamı** sağlanmış olmalı **ve**
- Ölçüt 1, 3 ve 4 en az **Yeterli** olmalı **ve**
- Beş ölçütten en fazla biri **Yetersiz** olabilir.

### A.4 Canlı kontrol (eğitmen, isteğe bağlı)

Öğrencinin ortamında (ENV-00'da öğrenci ekranını paylaşarak) son durumu doğrulayın:

```bash
oc set route-backends notes-api
oc get all -l app=notes-api-v3
for i in $(seq 1 20); do curl -s -o /dev/null -w '%{http_code}\n' "https://$(oc get route notes-api -o jsonpath='{.spec.host}')/api/notes"; done | sort | uniq -c
```

**Beklenen:** `notes-api-v2` `100%` (varsa `notes-api` `0`); `No resources found`; yalnızca `200`. ENV-01'de `curl`'e `-k --connect-to ::127.0.0.1:` ekleyin.

### A.5 Geri bildirim örnekleri

- **Sır hijyeni geçidi:** "Raporunuzun Görev 2 bölümüne `oc get bc notes-api-v2 -o yaml` çıktısını eklemişsiniz; içinde webhook sırları var. Raporu bu haliyle puanlayamıyorum. Lütfen BuildConfig'i silip yeniden oluşturun (`oc delete bc notes-api-v2` ve Görev 2), rapordan YAML'ı çıkarıp yerine `oc describe bc` çıktısının ilgili satırlarını koyun ve yeniden teslim edin."
- **Eksik ölçüm:** "%50 aşamasında yalnızca ağırlık tablosu var. `count_versions 50` sayımını da ekleyin; karar sütunundaki 'devam' kararınız ölçüme dayanmalı."
- **Güçlü yan:** "Görev 5'te `v3` Pod'unun `1/1 Running` olduğunu ama `/api/notes`'ta %9 hata verdiğini yan yana koymanız, sağlık kontrolü ile kullanıcı deneyimi farkını çok iyi gösteriyor."

---

## B. Mini Proje — Dağıtım Notu (README bölüm 13)

Öğrenci kurs reposunu fork eder, `notes-api`'yi kendi deposundan S2I ile build eder, edge TLS + Redirect ile yayımlar, `v1` etiketini verir, kod değişikliğiyle `v2`'yi ayrı bir Deployment ve Service olarak build edip kanarya ile devreye alır, geri dönüşü bir kez gerçekten uygular ve bir Markdown dağıtım notu teslim eder.

### B.1 Geçit ölçütleri

| Ölçüt | Karşılanmazsa |
|---|---|
| **Sır hijyeni (zorunlu geçit):** Token, parola, kubeconfig içeriği, `oc get bc -o yaml` çıktısı (webhook sırları), Secret içeriği, e-posta adresi yok. | **Geçmez.** Öğrenciye özel bildirin; sızan sır türüne göre `oc logout` veya BuildConfig'in yeniden oluşturulması; fork'a commit edildiyse geçmişin temizlenmesi. |
| **Kendi deposundan build:** BuildConfig'in kaynağı öğrencinin fork'u (`oc describe bc` çıktısındaki `URL` satırı). | Kurs reposundan build edilmişse ölçüt 1 ve 3 en çok "Yeterli" olabilir; fork adımının tamamlanmasını isteyin. |
| **Geri dönüş en az bir kez uygulanmış** ve kanıtı (komut + önce/sonra ölçüm) notta. | Ölçüt 4 "Yetersiz"; yeniden teslim. |

Hızlı sır hijyeni taraması: A.1'deki `grep` komutunu teslim dosyası için çalıştırın.

### B.2 Ölçüt tablosu (beş başlık)

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Çalışırlık** | Build başarısız veya Route yanıt vermiyor; komut listesi eksik ve tekrarlanamaz | Build `Complete`; Route'tan `/api/version` yanıtı alınıyor; komutlar sırasıyla ve her birinin amacıyla yazılmış | Karşılaşılan bir sorun (build hatası, 503, kota) log/event kanıtıyla teşhis edilip çözümü yazılmış (H6) |
| 2 | **TLS** | Route TLS'siz veya edge ama Redirect yok; HTTP→HTTPS kanıtı yok | Edge + `Redirect`; `curl -sI http://…` çıktısında `3xx` ve `location: https://…` kanıtı | TLS türü seçiminin gerekçesi (neden passthrough/re-encrypt değil) bir cümleyle yazılmış; sertifikanın kime ait olduğu (`openssl` veya `curl -v`) gösterilmiş |
| 3 | **Sürümleme** | `v1` etiketi yok veya `v1`/`v2` digest'leri karıştırılmış | `notes-api:v1` etiketi var; `oc describe is` / `oc get istag` ile `v1` ve `v2` digest'leri ayrı ayrı yazılmış; `v2` koddaki değişiklikten (fork commit'i) geliyor | Commit SHA'sı build ile eşleştirilmiş (`oc describe build`); sürümün neden ortam değişkeniyle değil kodla değiştirildiği açıklanmış |
| 4 | **Geri dönüş kanıtı** | Geri dönüş yalnızca anlatılmış, uygulanmamış | Geri dönüş tek komut olarak yazılmış, gerçekten uygulanmış ve önce/sonra sürüm sayımıyla kanıtlanmış; ardından tekrar `v2`'ye geçilmiş | Alternatif geri dönüş yolları (Route ağırlığı ↔ `oc rollout undo` ↔ `oc tag notes-api:v1 notes-api:latest`) karşılaştırılmış |
| 5 | **Notların açıklığı** | Dağınık, ham çıktı yığını; kanarya sayımları yok | README 13'teki başlıkların hepsi var; kanarya her adımının sayımı (`90/10`, `50/50`, `0/100`) tablo halinde; yalnızca ilgili çıktı satırları | Not, başka bir ekip üyesinin aynı yayını tekrarlayabileceği netlikte; Route adresi ve kişisel veri riski değerlendirilmiş (Sandbox'ta adres herkese açık) |

### B.3 Geçme eşiği önerisi

- B.1 geçit ölçütlerinin **tamamı** sağlanmış olmalı **ve**
- Ölçüt 1, 2 ve 4 en az **Yeterli** olmalı **ve**
- Beş ölçütten en fazla biri **Yetersiz** olabilir.

### B.4 Hızlı kontrol listesi

| Kontrol | Öğrencinin notunda aranacak kanıt | Gerekirse canlı komut |
|---|---|---|
| Fork'tan build | `oc describe bc` → `URL: https://github.com/<KULLANICI>/openshift.git` | `oc get bc -o jsonpath='{range .items[*]}{.metadata.name}{"  "}{.spec.source.git.uri}{"\n"}{end}'` |
| Build tamam | `oc get builds` → `Complete` | `oc get builds` |
| Edge + Redirect | `oc get route` → `edge/Redirect`; `curl -sI http://…` → `3xx` | `oc get route -o custom-columns=NAME:.metadata.name,TLS:.spec.tls.termination,INSECURE:.spec.tls.insecureEdgeTerminationPolicy` |
| `v1` etiketi | `oc get istag` → `notes-api:v1` | `oc get istag` |
| Kanarya sayımları | Üç aşamanın sayım tablosu | `oc set route-backends <ROUTE>` |
| Geri dönüş | Komut + önce/sonra sayım | — |
| Sır yok | `grep` taraması temiz | — |

**Not:** `oc get bc -o jsonpath='{…spec.source.git.uri…}'` yalnızca kaynak adresini yazar; sır içermez. BuildConfig'i `-o yaml` ile göstermeyin.

### B.5 Geri bildirim örnekleri

- **TLS kanıtı eksik:** "Route'unuz edge ve Redirect ile doğru kurulmuş ama notta HTTP isteğinin yönlendiğini gösteren bir çıktı yok. `curl -sI http://<ROUTE>/` çıktısındaki `location:` satırını eklerseniz ölçüt tam sağlanır."
- **Geri dönüş anlatılmış ama uygulanmamış:** "Geri dönüş komutunuz doğru, ancak uygulandığına dair önce/sonra sayım yok. Lütfen `%100 v2 → %100 v1 → %100 v2` geçişini ölçümleriyle ekleyin; mini projenin ana amacı geri dönüşü bir kez gerçekten yapmaktır."
- **Güçlü yan:** "Üç geri dönüş yolunu (Route ağırlığı, `rollout undo`, `oc tag v1 latest`) karşılaştırıp hangisinin yalnızca image'ı, hangisinin bütün şablonu geri aldığını yazmanız, CAP-01 için çok iyi bir temel."
