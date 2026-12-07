# M00 — Demo Senaryosu: İlk Repo ve `.gitignore` ile Sır Koruma

Bu dosya, S4 slayt bölümünden sonra (README 5.8) yapılacak 8 dakikalık canlı demonun adım adım senaryosudur: çalıştırılacak komut, ekranda gösterilecek şey ve o sırada söylenecek söz.

| | |
|---|---|
| **Süre** | ~8 dk (+2 dk soru) |
| **Ortam** | Eğitmen bilgisayarı (macOS veya Linux terminali; Windows'ta PowerShell + editör) + GitHub |
| **Yetki** | Eğitmenin kendi GitHub hesabı |
| **Hazırlık** | GitHub'da **README'siz, boş, private** `m00-demo` reposu; demo için kısa süreli token veya GCM oturumu; büyük terminal yazı boyutu; bildirimler kapalı |
| **Durum** | DOCUMENTED (prova edilmedi) |

Komutlar `bash`/`zsh` içindir. Windows'ta dosya oluşturma adımlarını editörle yapın; `git` komutları aynıdır.

---

## Adım 0 — Ortamı göster (30 sn)

**Söyleyin:** "Şimdi boş bir klasörden başlayıp bir Git reposu kuracağız, onu GitHub'a göndereceğiz ve sonra kasıtlı olarak bir hata yapacağız: bir parola dosyasını repoya sokmaya çalışacağız."

```bash
git config --global user.name
git config --global user.email
```

**Gösterin:** Kimliğin ayarlı olduğunu. (E-posta adresiniz ekranda görünecekse önceden GitHub noreply adresine geçin.)

## Adım 1 — Repo oluştur (1 dk)

```bash
mkdir ~/m00-demo
cd ~/m00-demo
git init -b main
git status
```

**Söyleyin:** "`git init` bu klasörü bir Git reposuna çevirdi. `-b main`, ilk dalın adını `main` yapıyor. Gizli bir `.git` klasörü oluştu; bütün geçmiş orada duracak. `git status` henüz hiç commit olmadığını söylüyor."

**Sınıfa sorun:** "`.git` klasörünü silersem ne olur?" (Beklenen: Klasör sıradan bir klasöre döner, bütün geçmiş kaybolur.)

## Adım 2 — İlk dosya ve commit (2 dk)

```bash
echo "# M00 demo notları" > notlar.md
git status
```

**Gösterin:** `Untracked files: notlar.md`. **Söyleyin:** "Git dosyayı görüyor ama henüz izlemiyor."

```bash
git add notlar.md
git status
```

**Gösterin:** `Changes to be committed`. **Söyleyin:** "Dosya şimdi hazırlık alanında. Bir sonraki commit'e girecek olanlar burada toplanıyor."

```bash
git commit -m "Add demo notes"
git log --oneline
```

**Söyleyin:** "Commit, açıklamalı bir anlık görüntü. Her commit'in bir kimliği var; şu baştaki kısa karakter dizisi. Bu commit şu an yalnızca benim bilgisayarımda."

## Adım 3 — GitHub'a gönder (2 dk)

Tarayıcıda boş `m00-demo` reposunu gösterin; GitHub'ın "…or push an existing repository from the command line" kutusundaki komutları işaret edin.

```bash
git remote add origin https://github.com/EGITMEN-KULLANICI-ADI/m00-demo.git
git remote -v
git push -u origin main
```

**Söyleyin:** "`git remote add origin` bu repoya GitHub'daki kopyasının adresini öğretiyor; `origin` o adresin kısa adı. `git push -u origin main` commit'lerimi gönderiyor; `-u` bundan sonra yalnızca `git push` yazmamı sağlıyor."

Kimlik doğrulama istenirse: **Söyleyin:** "Burada GitHub parolamı **yazmıyorum**; GitHub artık parolayı kabul etmiyor. Token veya tarayıcı girişi kullanıyorum." (Token'ı ekranda göstermeyin; GCM penceresi açılırsa projeksiyonu kısa süre dondurun.)

**Gösterin:** Tarayıcıyı yenileyip `notlar.md` ve commit mesajını.

## Adım 4 — Kasıtlı hata: parola dosyası (2 dk)

```bash
echo "DB_PASSWORD=bu-gercek-bir-parola-degil" > db.env
git status
```

**Gösterin:** `Untracked files: db.env`. **Sınıfa sorun:** "Şimdi `git add .` yazıp commit ve push yapsam ne olur?" (Beklenen: Parola GitHub'a gider; repo private olsa bile risklidir.)

**Söyleyin:** "Bunu önlemenin yolu `.gitignore`."

```bash
echo "*.env" > .gitignore
git status
```

**Gösterin:** `db.env` listeden kayboldu, yerine `.gitignore` geldi. **Söyleyin:** "Git artık adı `.env` ile biten dosyaları görmezden geliyor. Peki neden görmezden geldiğini nasıl kanıtlarım?"

```bash
git check-ignore -v db.env
```

**Gösterin:** Çıktıda `.gitignore:1:*.env db.env` benzeri bir satır. **Söyleyin:** "Hangi dosyanın hangi satırındaki hangi kural yüzünden yok sayıldığını gösteriyor."

```bash
git add .gitignore
git commit -m "Ignore env files"
git push
```

## Adım 5 — Asıl ders (30 sn)

**Söyleyin (yavaş ve net):** "`.gitignore` yalnızca **henüz commit edilmemiş** dosyaları korur. Bir parolayı bir kez commit edip push ettiyseniz, sonradan `.gitignore`'a eklemek onu geçmişten silmez. O durumda yapılacak ilk iş o parolayı veya token'ı **geçersiz kılıp yenisini oluşturmaktır**. Geçmişi temizlemek ikinci iştir ve ileri bir konudur."

**Sınıfa sorun:** "Bu kursta repoya asla girmeyecek dört şey sayın." (Beklenen: parola, token, pull secret, kubeconfig, özel anahtar, bulut kimlik bilgisi.)

---

## Bir şey ters giderse (yedek plan)

| Sorun | Ne yapın |
|---|---|
| Ağ yok / GitHub'a erişilemiyor | Adım 3'ü atlayın; yerel adımlarla (1, 2, 4, 5) devam edin. "Push'u labda siz yapacaksınız" deyin. |
| Push "Authentication failed" | Bunu öğretim anına çevirin: hatayı okuyun, "parola yerine token" konusunu gösterin, `LAB-00-03` Adım 4'e bağlayın. Token'ı ekranda göstermeyin. |
| `git init -b` tanınmıyor (çok eski Git) | `git init` ve ardından `git branch -M main` kullanın. |
| `m00-demo` reposu README ile oluşturulmuş, push reddediliyor | `git pull --rebase origin main` ve yeniden `git push -u origin main`; ya da yeni boş repo açın. |
| Projeksiyon çalışmıyor | Komutları tahtaya yazın; `LAB-00-03` aynı akışı içeriyor. |

## Demodan sonra temizlik

Ders sonunda (bkz. `notes.md` bölüm 7): GitHub'daki `m00-demo` reposunu silin, demo token'ını iptal edin, yerel klasörü kaldırın.

> **Uyarı (yıkıcı işlem):** Aşağıdaki komut klasörü içindekilerle birlikte onay sormadan siler; yolun doğru olduğunu kontrol edin.

```bash
rm -rf ~/m00-demo
```
