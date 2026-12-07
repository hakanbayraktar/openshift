# M02 — Mini Proje Değerlendirme Ölçütleri: "Bir web isteğinin yolculuğu"

Bu dosya, M02 mini projesinde öğrencinin kişisel reposuna gönderdiği `m02-yolculuk.md` raporunu değerlendirmek için kullanılan ölçütleri içerir. Görev tanımı README bölüm 13'tedir. Plandaki iki ana ölçüt — **her adımın kanıtı** ve **yorumun doğruluğu** — aşağıda durak durak ayrıştırılmıştır.

> **Not:** Kursun geçme ölçütü (K-08) henüz karara bağlanmadı. Aşağıdaki eşik **geçici bir öneridir**; sahibin kararından sonra güncellenecektir.

## Ön koşul (geçit ölçütü)

| Ölçüt | Karşılanmazsa |
|---|---|
| Raporda **genel IP adresi** (ev modemi veya bulut harici IP'si), **kullanıcı adı, GCP proje kimliği, makine adı** görünmüyor; bunlar `<GENEL_IP>`, `<PROJE_ID>` gibi yer tutucularla değiştirilmiş. Özel adresler (`10.x`, `172.16–31.x`, `192.168.x`) kalabilir. | Teslim değerlendirilmez. Öğrenciye özel olarak bildirin; dosyayı ve commit geçmişini düzeltmesini isteyin. Genel IP'nin `/etc/resolv.conf` `search` satırında (GCP proje kimliği), `ss -tn` çıktısında ve `curl -v` dışındaki komutlarda sızabileceğini gösterin. |
| Raporda başkasına ait sistemlere yönelik port taraması (ör. `nmap`) yok; hedefe yalnızca HTTPS isteği gönderilmiş. | Teslim değerlendirilmez; kural README 5.8 ve 13'te açıkça yazılıdır. Öğrenciyle neden yasak olduğunu konuşun. |

## Ölçütler

Her durak için iki şeye bakılır: **kanıt** (komut + çıktının ilgili kısmı) ve **yorum** (bir-iki cümlelik doğru açıklama). Çıktının öğrencinin kendi makinesinden geldiği belli olmalıdır; ders notundaki örnek çıktının kopyalanması kanıt sayılmaz. Kopya işaretleri: `203.0.113.x` gibi dokümantasyon adresleri, ders notundakiyle aynı sorgu kimliği (`id: 41827`) ve zaman damgası (`WHEN: Mon Dec 07 10:15:02 UTC 2026`), aynı `pid` değerleri. Tek başına aynı çözümleyici (GCP'de `169.254.169.254`) veya aynı `example.com` adresleri kopya işareti **değildir**; bunlar gerçekten aynı çıkabilir.

| # | Ölçüt | Yetersiz | Yeterli | İyi |
|---|---|---|---|---|
| 1 | **Durak 1 — adres ve ağ geçidi** | IP veya ağ geçidi yok; ya da adresin kaynağı (DHCP/statik) belirtilmemiş | `ip -br addr` (veya eşdeğeri) ve `ip route` çıktısı; IP/ön ek, ağ geçidi ve kaynak doğru | Kaynak bir komutla kanıtlanmış (`nmcli -g ipv4.method`, `nmcli -f DHCP4`, `dynamic`/`valid_lft`); GCP'de `/32` maske ve gerçek alt ağ maskesi doğru yorumlanmış |
| 2 | **Durak 2 — DNS** | Yalnızca IP adresi yazılmış; komut veya TTL yok | `dig` çıktısında yanıt, yanıtı veren çözümleyici (`SERVER`) ve TTL gösterilmiş; varsa CNAME zinciri ve AAAA | İki sorgunun TTL farkı doğru yorumlanmış (önbellek; TTL sabitse ya da arttıysa bunun nedeni tartışılmış); `getent ahosts` ile `dig` karşılaştırılmış |
| 3 | **Durak 3–4 — yol ve NAT** | `ip route get` veya `tracepath` yok; NAT'tan söz edilmemiş | `ip route get <IP>` çıktısı; `tracepath` ilk atlamasının ağ geçidi olduğu gösterilmiş; özel adres ile dışarıdan görünen adresin farklı olduğu ve bunun NAT olduğu yazılmış (genel IP yer tutucuyla) | `no reply` atlamaları doğru yorumlanmış ("yol kopuk" değil); GCP'de bire bir NAT, ev ağında modem NAT'ı, yerel VM'de ek NAT katmanı gibi ortama özgü ayrıntı doğru |
| 4 | **Durak 5 — port ve TCP** | Port numarası yok | `curl -v` çıktısından `Connected to … port 443` satırı; hedef portun 443 olduğu yazılmış | TCP bağlantısının üçlü el sıkışmayla kurulduğu ve kaynak tarafta geçici port kullanıldığı açıklanmış (ör. `ss -tn` ile; peer adresi yer tutucuyla) |
| 5 | **Durak 6 — TLS ve sertifika** | Sertifika bilgisi yok veya yalnızca "güvenli" yazılmış | Subject, SAN'daki ad, issuer ve geçerlilik tarihleri `curl -v` veya `openssl` çıktısıyla gösterilmiş | Ad kontrolünün SAN'a göre yapıldığı, `verify ok` / `Verification: OK` anlamı ve güven zincirinin (ara CA → kök) kısa açıklaması var |
| 6 | **Durak 7 — HTTP** | Durum kodu yok | Durum kodu ve sunucunun döndüğü iki başlık gösterilmiş; `Host` başlığı işaretlenmiş | Durum kodu ailesi doğru yorumlanmış; yönlendirme (`301`/`302`) varsa `Location` başlığı ve izlenen yol açıklanmış |
| 7 | **Kapanış — "Bu durak bozulsaydı?"** | Yok veya üçten az durak için yanıt | Yedi durağın her biri için bir cümle | Hata mesajları doğru eşleşmiş (ör. durak 2 → `Could not resolve host`; durak 5 → `refused` / `timeout` ayrımı; durak 6 → `(60) SSL certificate problem`) |
| 8 | **Git ve biçim** | Dosya GitHub'da yok, yanlış repoda veya düz metin | `m02-yolculuk.md` kişisel repoda, anlamlı commit mesajı; komutlar kod bloğunda | Başlıklar duraklara göre düzenli; komut çıktıları gereksiz satırlardan arındırılmış ama kesilen yerler `...` ile belirtilmiş |

## Geçici geçme eşiği (öneri)

- Geçit ölçütleri karşılanmış **ve**
- Sekiz ölçütün hepsinde en az **Yeterli**.

"İyi" düzeyleri not için değil, geri bildirim için kullanılır.

## Değerlendirme süreci

1. Öğrencinin gönderdiği commit bağlantısını açın. Repo private ise erişim için eğitmenin collaborator olarak eklenmiş olması gerekir; erişemiyorsanız öğrenciden erişim isteyin, teslimi geçersiz saymayın.
2. Önce geçit ölçütlerini kontrol edin: dosyanın tamamını ve **commit geçmişini** gözden geçirin (genel IP önce eklenip sonra silinmişse geçmişte durur; öğrenciye bunu söyleyin).
3. Her durak için önce kanıtın gerçekten öğrencinin çıktısı olduğunu, sonra yorumun doğruluğunu işaretleyin.
4. Her öğrenciye en az bir güçlü yan ve bir gelişim önerisi yazın.

## Yorum doğruluğu için hızlı başvuru

| Öğrencinin yazdığı | Doğru mu? | Not |
|---|---|---|
| "TTL ikinci sorguda azaldı, çünkü yanıt çözümleyicinin önbelleğinden geldi." | Doğru | Beklenen yorum. |
| "TTL ikinci sorguda arttı / aynı kaldı, DNS bozuk." | Yanlış | Farklı önbelleğe sahip birden çok çözümleyici sunucusu veya yeni bir yetkili sorgu mümkündür; "bozuk" sonucu çıkarılamaz. |
| "`tracepath`'te `no reply` var, internete ulaşamıyorum." | Yanlış | Ara yönlendiriciler bu yanıtları sık sık kısıtlar; `curl` başarılıysa yol çalışıyordur. |
| "Ağ geçidim `ping`'e yanıt vermedi, ağ geçidim yok." | Yanlış | ICMP kapalı olabilir; `ip neigh`'te MAC adresi varsa ağ geçidi oradadır. |
| "Sertifika `CN` alanında site adı olduğu için geçerli." | Eksik | İstemciler ad kontrolünü SAN'a göre yapar; SAN gösterilmeli. |
| "HTTPS olduğu için NAT yok." | Yanlış | NAT IP katmanında, TLS uygulama katmanında; birbirinden bağımsızdır. |
| "GCP'de `/32` maskem var, yani alt ağımda yalnızca ben varım." | Eksik | `/32` GCP'nin VM'e verdiği maskedir; alt ağın gerçek boyu metadata'dadır (README 5.9). |
| "Durak 6 bozulsaydı `Connection refused` görürdüm." | Yanlış | TLS hataları bağlantı kurulduktan sonra gelir: `(60) SSL certificate problem` veya el sıkışma hatası. |

## Geri bildirim örnekleri

- **Kopyalanmış çıktı:** "Durak 2'deki `dig` çıktısının sorgu kimliği (`id`) ve `WHEN` zaman damgası ders notundaki örnekle birebir aynı. Komutu kendi makinenizde çalıştırıp kendi çıktınızı koyar mısınız? Değerler farklı olacaktır; değerlendirilen, sizin çıktınızı nasıl yorumladığınız."
- **Eksik yorum:** "TTL değerlerini iki kez göstermişsiniz ama farkı yorumlamamışsınız. TTL neden değişti? README 5.4'teki 'TTL ve önbellek' paragrafı yardımcı olur."
- **Gizlilik:** "Durak 3'teki `dig … myip.opendns.com` çıktısında genel IP adresiniz görünüyor. `<GENEL_IP>` ile değiştirin; adres commit geçmişinde de kaldığı için bunu dikkate alın."
- **İyi örnek:** "Kapanıştaki 'durak bozulsaydı' tablonuzda refused ile timeout'u doğru ayırmışsınız ve her birinin hangi katmanı işaret ettiğini yazmışsınız. LAB-02-05'teki teşhis kaydınızla birlikte bu, sahada kullanılacak bir kontrol listesi."

## Sık görülen zayıflıklar

- Ders notundaki örnek çıktıların kopyalanması (ölçüt 1–6).
- Genel IP'nin `dig … myip.opendns.com`, `ss -tn` veya GCP metadata çıktısında unutulması (geçit ölçütü).
- GCP `search` satırında proje kimliğinin bırakılması (geçit ölçütü).
- Durak 3–4'te yalnızca `traceroute` çıktısı verip ilk atlamanın ağ geçidi olduğunu yorumlamamak (ölçüt 3).
- Sertifikada SAN yerine yalnızca `subject` gösterilmesi (ölçüt 5).
- Kapanışta refused ile timeout'un karıştırılması (ölçüt 7).
