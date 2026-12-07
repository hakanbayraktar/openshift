# M01 — Mini Proje Değerlendirme Ölçütleri: "Sunucu durum raporu"

Bu dosya, M01 mini projesinde öğrencinin teslim ettiği `komutlar.md` ve `durum-raporu.txt` dosyalarını değerlendirmek için kullanılan ölçütleri, bir referans çözümü ve geri bildirim örneklerini içerir. Görev tanımı README bölüm 13'tedir.

> **Not:** Kursun geçme ölçütü (K-08) henüz karara bağlanmadı. Aşağıdaki eşik **geçici bir öneridir**; sahibin kararından sonra güncellenecektir.

## Ön koşul (geçit ölçütü)

| Ölçüt | Karşılanmazsa |
|---|---|
| Teslim edilen dosyalarda **gerçek IP adresi, makine adı, kullanıcı adı, parola veya özel anahtar içeriği yok**; bunlar `x.x.x.x`, `HOSTNAME`, `KULLANICI` gibi yer tutucularla değiştirilmiş (README 13 "Dikkat" kutusu). | Teslim değerlendirilmez. Öğrenciye özel olarak bildirin ve maskeleyip yeniden göndermesini isteyin (`sed` ile maskeleme örneği aşağıda). Dosya kişisel bir repoya gönderildiyse commit geçmişinde de kaldığını hatırlatın (M00). Bu bir ceza değil, kursun en önemli kuralının pratiğidir. |

## Ölçütler

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Doğruluk — kapsam** | Altı bilgiden biri veya birkaçı eksik | Altı bilginin hepsi raporda var: işletim sistemi, kök dosya sistemi doluluğu, en çok bellek kullanan 3 süreç, çalışan servis sayısı, son 10 hata kaydı, dinlenen TCP portları | Altısı da var ve her bölüm istenen kadar bilgi içeriyor (ör. tam 3 süreç, en fazla 10 kayıt) |
| 2 | **Doğruluk — doğru komut** | Bilgilerden en az biri yanlış kaynaktan alınmış (ör. bellek yerine CPU'ya göre sıralama, `/` yerine başka bir dosya sistemi, bütün servisler yerine yalnızca çalışanlar değil) | Her bilgi doğru komutla alınmış | Ek olarak seçeneklerin anlamı `komutlar.md`'de doğru açıklanmış (ör. `--sort=-%mem`'deki `-`, `-p err`'in hangi düzeyleri kapsadığı, `-b`) |
| 3 | **Pipe kullanımı** | Ara dosyalar ve elle kopyala-yapıştır kullanılmış; çıktı elle düzenlenmiş | Bilgiler `\|` ile süzülmüş, rapor `>` / `>>` ile oluşturulmuş; gereksiz ara dosya yok | Zincirler yalın ve amaca uygun (ör. `head` ile sınırlama, `awk`/`cut` ile yalnızca gereken sütun); `>` ile `>>` farkı doğru kullanılmış (rapor yanlışlıkla ezilmemiş) |
| 4 | **Okunabilirlik (rapor)** | Başlık yok; bilgilerin hangisinin hangisi olduğu anlaşılmıyor | Her bölümün başında okunabilir bir başlık satırı var | Bölümler tutarlı biçimde ayrılmış; gereksiz başlık/özet satırları (ör. `systemctl` göstergeleri) temizlenmiş |
| 5 | **Belgeleme (`komutlar.md`)** | Komutlar yok veya kod bloğu dışında | Her komut kod bloğunda ve kısa açıklamalı | Açıklamalar neden o seçeneğin seçildiğini söylüyor; `sudo` gereken yerler ve nedeni belirtilmiş |
| 6 | **İleri (isteğe bağlı) — betik** | — | — | Aynı iş çalıştırılabilir bir betikte (`durum.sh`): ilk satırda `#!/bin/bash`, `chmod u+x`, çıktı bir dosyaya yönlendirilmiş. Notu düşürmez; yalnızca geri bildirim ve "İyi" düzeyi için kullanılır. |

## Geçici geçme eşiği (öneri)

- Geçit ölçütü karşılanmış **ve**
- 1–5 numaralı ölçütlerin hepsinde en az **Yeterli**.

Ölçüt 6 isteğe bağlıdır. "İyi" düzeyleri not için değil, geri bildirim için kullanılır.

## Değerlendirme süreci

1. Önce geçit ölçütünü kontrol edin: her iki dosyada IP adresi kalıbı, makine adı ve kullanıcı adı arayın.
2. `durum-raporu.txt`'yi açın ve altı bölümü sayın (ölçüt 1).
3. `komutlar.md`'deki her komutu referans çözümle karşılaştırın (ölçüt 2, 3, 5). Farklı ama doğru yollar **kabul edilir**; aşağıdaki "Kabul edilebilir alternatifler" listesine bakın.
4. Şüpheli bir komutu kendi lab makinenizde çalıştırıp çıktı biçimini karşılaştırın.
5. Her öğrenciye en az bir güçlü yan ve bir gelişim önerisi yazın.

## Referans çözüm (yalnızca eğitmen)

Bütün çıktılar örnektir; değerler makineden makineye değişir.

```bash
R=~/durum-raporu.txt
echo "== Isletim sistemi ==" > "$R"
grep '^PRETTY_NAME=' /etc/os-release | cut -d '"' -f 2 >> "$R"
echo "== Kok dosya sistemi (/) doluluk ==" >> "$R"
df -h / | awk 'NR==2 {print $5}' >> "$R"
echo "== En cok bellek kullanan 3 surec ==" >> "$R"
ps -eo comm,%mem --sort=-%mem | head -n 4 >> "$R"
echo "== Calisan servis sayisi ==" >> "$R"
systemctl list-units --type=service --state=running --no-legend | wc -l >> "$R"
echo "== Bu acilistan beri son 10 hata kaydi (err ve daha ciddi) ==" >> "$R"
sudo journalctl -p err -b -n 10 --no-pager >> "$R"
echo "== Dinlenen TCP portlari ==" >> "$R"
ss -tln | awk 'NR > 1 {print $4}' | sort -u >> "$R"
cat "$R"
```

**Açıklama:**

- `R=...` rapor yolunu bir değişkende tutar; ilk satır `>` ile dosyayı **sıfırdan** oluşturur, sonrakiler `>>` ile ekler. Öğrencinin ikinci bir `>` ile raporu ezmesi en sık hatadır.
- `cut -d '"' -f 2` tırnak işaretine göre böler ve tırnak içindeki adı alır.
- `df -h /` yalnızca kök dosya sistemini gösterir; `NR==2` başlık satırını atlar, `$5` "Use%" sütunudur.
- `ps -eo comm,%mem --sort=-%mem` bütün süreçleri komut adı ve bellek yüzdesiyle, belleğe göre azalan sırada listeler; `head -n 4` başlık + 3 süreç.
- `--no-legend` `systemctl`'in başlık ve özet satırlarını gizler; böylece `wc -l` yalnızca servisleri sayar (README 10).
- `sudo journalctl -p err -b -n 10`: `err` ve daha ciddi düzeyler (`emerg`..`err`), bu açılıştan beri, son 10 kayıt. `sudo` olmadan kayıtlar eksik kalır. Yönlendirmeyi (`>>`) normal kullanıcının shell'i yaptığı için rapor dosyası öğrencinin kendisine ait kalır; bu doğru davranıştır.
- `ss -tln` dinlenen TCP soketlerini gösterir; `$4` "Local Address:Port" sütunu, `sort -u` tekrarları atar. `sudo ss -tlnp` de kabul edilir (süreç adlarını da gösterir).

**Maskeleme (teslimden önce):**

```bash
sed -i -E 's/([0-9]{1,3}\.){3}[0-9]{1,3}/x.x.x.x/g' ~/durum-raporu.txt
sed -i "s/$(hostname -s)/HOSTNAME/g; s/$USER/KULLANICI/g" ~/durum-raporu.txt
grep -c 'x.x.x.x\|HOSTNAME\|KULLANICI' ~/durum-raporu.txt
```

**Açıklama:** İlk komut IPv4 adresi biçimindeki her şeyi (`0.0.0.0` ve `127.0.0.1` dahil) `x.x.x.x` yapar. İkinci komut kısa makine adını ve kullanıcı adını yer tutucuyla değiştirir; iki `s` komutu `;` ile ayrılır. Son komut kaç satırda maskeleme yapıldığını sayar. IPv6 adresleri ve tam alan adları (FQDN) için öğrencinin raporu ayrıca gözle kontrol etmesi gerekir.

### Kabul edilebilir alternatifler

| Bilgi | Alternatif |
|---|---|
| İşletim sistemi | `cat /etc/redhat-release`; `hostnamectl \| grep 'Operating System'`; `. /etc/os-release && echo "$PRETTY_NAME"` |
| Disk doluluk | `df -h / \| tail -n 1`; `df --output=pcent / \| tail -n 1` |
| Bellek | `ps aux --sort=-%mem \| head -n 4` (bütün sütunlarla; kabul, ama ölçüt 3'te "İyi" için gereksiz sütunları ayıklaması beklenir) |
| Servis sayısı | `systemctl list-units --type=service --state=running \| grep -c '\.service'` |
| Hata kayıtları | `sudo journalctl -p 3 -b -n 10 --no-pager` (`3` = `err`) |
| Portlar | `sudo ss -tlnp`; `ss -tln \| tail -n +2` |

## Geri bildirim örnekleri

- **Rapor ezilmiş:** "Raporunuzda yalnızca son bölüm var. Her bölümde `>` kullandığınız için dosya her seferinde baştan yazılmış. İlk satır dışında `>>` kullanarak yeniden dener misiniz?"
- **Yanlış sıralama:** "Süreç listeniz CPU'ya göre sıralanmış (`--sort=-%cpu`). Görev bellek kullanımıydı; hangi sütuna göre sıralamanız gerektiğini `LAB-01-04` Adım 2'den kontrol eder misiniz?"
- **Servis sayısı fazla:** "Servis sayınız beklenenden iki-üç fazla görünüyor. `systemctl` çıktısının başlık ve özet satırları da sayılmış olabilir; `--no-legend` seçeneğine bakın."
- **Maskeleme eksik:** "Port listesinde makinenizin iç IP adresi duruyor. README 13'teki uyarıya göre maskeleyip yeniden gönderin; `sed -E` ile tek komutta yapabilirsiniz."
- **İyi örnek:** "`komutlar.md`'de her seçeneğin neden seçildiğini açıklamanız çok iyi; özellikle `-p err`'in hangi düzeyleri kapsadığını doğru yazmışsınız."

## Sık görülen zayıflıklar

- Her bölümde `>` kullanıp raporu ezmek (ölçüt 3).
- `journalctl`'i `sudo` olmadan çalıştırıp neredeyse boş bir hata bölümü üretmek; ya da `-b` veya `-n 10` olmadan binlerce satır eklemek (ölçüt 1, 2).
- `ps aux | head -n 3` ile sıralamadan "ilk 3 süreci" almak (ölçüt 2).
- `systemctl list-units` çıktısını `--no-legend` olmadan saymak (ölçüt 2).
- `df -h` ile bütün dosya sistemlerini yazıp kök dosya sistemini ayırmamak (ölçüt 1).
- IP adresi ve makine adı maskelenmeden teslim (geçit ölçütü).
- `sudo` ile oluşturulan rapor dosyası (`sudo bash -c '... > rapor'`) yüzünden dosyanın sahibinin root olması; öğrenci sonra dosyayı düzenleyemez veya silemez (`LAB-01-02` Adım 10).
