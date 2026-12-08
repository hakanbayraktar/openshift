# LAB-17-03 — Route 53 Public Hosted Zone ve NS Delegasyonu; `dig` ile Doğrulama

Bu labda OpenShift'in AWS'de istediği DNS temelini kurarsınız: cluster'ın alan adı için yetkili (authoritative) bir Route 53 **public hosted zone** oluşturur, üst alan adından bu zone'a **NS delegasyonu** yapar ve delegasyonu `dig` ile adım adım doğrularsınız. Önce ücretsiz bir bölümde DNS delegasyonunun nasıl okunduğunu herkese açık alan adları üzerinde öğrenirsiniz.

| | |
|---|---|
| **Modül** | M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~30 dk + DNS yayılma beklemesi (süre sağlayıcıya ve TTL'lere bağlı; ölçülmedi) |
| **Uyumlu ortamlar** | `ENV-10 (AWS IPI)` — rehber: [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../../environments/ENV-10-aws-bare-metal/aws-ipi.md) Faz B |
| **Gerekli yetki** | A bölümü: yok (yalnızca internet erişimi ve `dig`). B bölümü: AWS'de Route 53 yönetimi (`ocp-installer` profili veya yönetici kimliğiniz) **ve** üst alan adınızın DNS sağlayıcısında kayıt ekleme yetkisi. Cluster yetkisi gerekmez |
| **Öğrenci başına ortam** | B bölümü için her öğrencinin kendi AWS hesabı ve **kendi** alan adı veya alt alan adı. Aynı alt alan adı iki hesaba devredilemez |
| **Doğrulama durumu** | `DOCUMENTED` (B bölümü gerçek bir hesapta çalıştırılmadı; kursun AWS hesabı ve alan adı yok) |

> **Uyarı — M17'nin ilk ücretli adımı:** B bölümündeki `create-hosted-zone` adımı **para harcatır**. Hosted zone oluşturulduğu anda Route 53'ün zone ücreti işlemeye başlar ve zone'u silene kadar sürer; cluster olmasa da. Bu adım ancak **onaylı bir bütçe** ve onay kaydında "B" işaretliyken yapılır (LAB-17-02, Adım 1). Kursun varsayılan bütçesi 0'dır. Tutar için AWS'nin fiyat sayfasına bakın: <https://aws.amazon.com/route53/pricing/>.

## Amaç

Bu lab sonunda:

- DNS delegasyonunu (kök → TLD → üst alan adı → alt alan adı) `dig +trace` ile **izleyebilecek** ve bir yönlendirmenin (referral) nasıl göründüğünü **açıklayabileceksiniz**.
- OpenShift'in AWS'de neden **ayrılmış ve yetkili bir public hosted zone** istediğini **açıklayabileceksiniz**.
- Route 53'te public hosted zone **oluşturabilecek** ve atanmış ad sunucularını **okuyabileceksiniz**.
- Üst alan adında NS delegasyonunu **yapılandırabilecek** ve önbelleğe takılmadan **doğrulayabileceksiniz**.
- Zone'u kurs boyunca tutma veya silme kararını maliyet ve yeniden kurulum açısından **gerekçelendirebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** A bölümü (`dig` ile okuma) ~10 dk · B bölümü (zone, NS, delegasyon) ~15 dk · doğrulama ~5 dk + yayılma beklemesi
- **Ders akışı önerisi:** Delegasyonu yaptıktan sonra yayılmayı beklerken ders notunun 5.5 bölümüne (kota ve maliyet) geçin; doğrulamayı sonra yapın.
- Süreler tahminidir; ölçülmemiştir.

## Ön Koşullar

- [ ] Ders notunun 5.4 bölümünü okudunuz.
- [ ] `dig` komutu var (`bind-utils` paketi; LAB-17-02 ön kontrolü).
- [ ] B bölümü için: LAB-17-02 tamamlandı (`ocp-installer` profili, `~/ocp-install/aws-session.env`).
- [ ] B bölümü için: kontrolünüzde bir alan adı var (ör. `example.com`) ve onun DNS'ini yöneten sağlayıcının panelinde kayıt ekleyebiliyorsunuz. Kursun önerisi bir **alt alan adı** (ör. `aws.example.com`) devretmektir; üst alan adının e-posta ve web kayıtlarına dokunulmaz.
- [ ] B bölümü için: onay kaydında "B" işaretli ve bütçe onaylı.

> **Not — Alan adı yok mu?** Route 53 üzerinden alan adı da kaydedilebilir; bu **ayrı bir ücrettir** ve bu labın kapsamı dışındadır. Alan adınız yoksa A bölümünü yapın, B bölümünü okuyun veya eğitmen demosunu izleyin.

Ön kontrol:

```bash
dig -v 2>&1 | head -n 1
dig +short NS com. | head -n 2
```

**Açıklama:**

- `dig -v`: `dig` sürümünü yazar (sürüm bilgisini hata akışına yazdığı için `2>&1`).
- `dig +short NS com.`: `.com` alanının ad sunucularından ikisini gösterir; internet ve DNS erişiminizin çalıştığını kanıtlar.

**Örnek çıktı (doğrulanmadı):**

```text
DiG 9.18.x
a.gtld-servers.net.
b.gtld-servers.net.
```

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| Herhangi bir Linux/macOS terminali (A bölümü) | DOCUMENTED | Kurum ağında dış DNS sorguları (özellikle `+trace`) engellenebilir |
| `ENV-10 (AWS IPI)` + kendi alan adı (B bölümü) | DOCUMENTED | Ücretli; onaylı bütçe gerekir |
| Developer Sandbox / OpenShift Local | Uygun değil | Konu bulut DNS'idir |

## Senaryo

Müşteri `example.com` alan adını yıllardır başka bir DNS sağlayıcısında tutuyor; e-postaları ve web siteleri orada. OpenShift'i AWS'ye kurmak için o sağlayıcıyı değiştirmek istemiyorlar. Siz yalnızca `aws.example.com` alt alan adını Route 53'e devredeceksiniz. Installer kurulum sırasında bu zone'a `api.<cluster>.aws.example.com` ve `*.apps.<cluster>.aws.example.com` kayıtlarını kendisi yazacak.

```mermaid
flowchart LR
  ROOT["Kök (.)"] --> TLD[".com sunucuları"]
  TLD --> P["example.com<br/>mevcut DNS sağlayıcısı"]
  P -->|"NS kayıtları (delegasyon)"| Z["aws.example.com<br/>Route 53 public hosted zone"]
  Z --> R["api.ocp.aws.example.com<br/>*.apps.ocp.aws.example.com<br/>(installer yazar)"]
```

## Adımlar

### A bölümü — Delegasyonu okumak (ücretsiz)

#### Adım 1 — Delegasyon zincirini izleyin

```bash
dig +trace +nodnssec NS example.com | grep -E 'IN[[:space:]]+NS|Received'
```

**Açıklama:**

- `dig +trace`: Sorguyu kendi çözücünüze bırakmaz; kök sunuculardan başlar ve her adımda bir sonraki yetkili sunucuya kendisi gider.
- `+nodnssec`: DNSSEC imza kayıtlarını gizler; çıktı sadeleşir.
- `grep -E 'IN[[:space:]]+NS|Received'`: Yalnızca NS satırlarını ve "hangi sunucudan yanıt alındı" satırlarını bırakır.

**Örnek çıktı (doğrulanmadı, kısaltılmış):**

```text
.			518400	IN	NS	a.root-servers.net.
;; Received 239 bytes from 127.0.0.53#53(127.0.0.53) in 0 ms
com.			172800	IN	NS	a.gtld-servers.net.
;; Received 1170 bytes from 198.41.0.4#53(a.root-servers.net) in 20 ms
example.com.		172800	IN	NS	a.iana-servers.net.
;; Received 365 bytes from 192.5.6.30#53(a.gtld-servers.net) in 30 ms
example.com.		86400	IN	NS	a.iana-servers.net.
;; Received 96 bytes from 199.43.135.53#53(a.iana-servers.net) in 90 ms
```

**Okuma:** Her blok "bu ad için şu sunuculara sor" diyen bir **yönlendirmedir** (referral). `.com` sunucuları `example.com` için başka sunucuları gösterir; bu, bir **delegasyondur**. Sizin B bölümünde yapacağınız da aynısıdır: `example.com`'un sunucuları, `aws.example.com` için Route 53 sunucularını gösterecek.

#### Adım 2 — Üst sunucuya doğrudan sorun

```bash
PARENT_NS=$(dig +short NS com. | head -n 1)
echo "$PARENT_NS"
dig +norecurse NS example.com @"$PARENT_NS" | sed -n '/AUTHORITY SECTION/,/^$/p'
```

**Açıklama:**

- `PARENT_NS=$(…)`: `.com` alanının ad sunucularından birini değişkene alır.
- `dig +norecurse … @"$PARENT_NS"`: Soruyu doğrudan o sunucuya sorar ve "bilmiyorsan başkasına sorma" der. Üst sunucu yanıt vermez, **yönlendirme** verir.
- `sed -n '/AUTHORITY SECTION/,/^$/p'`: Yalnızca yönlendirmenin bulunduğu `AUTHORITY SECTION` bölümünü yazdırır.

**Örnek çıktı (doğrulanmadı):**

```text
;; AUTHORITY SECTION:
example.com.		172800	IN	NS	a.iana-servers.net.
example.com.		172800	IN	NS	b.iana-servers.net.
```

> **İpucu:** Bu yöntem önbelleğe takılmaz: üst alan adının yetkili sunucusunun **şu anda** ne söylediğini gösterir. B bölümünde delegasyonunuzu doğrularken aynı yöntemi kullanacaksınız.

### B bölümü — Route 53 zone'u ve delegasyon (ücretli)

#### Adım 3 — Son kontrol (kapı)

```bash
source ~/ocp-install/aws-session.env
grep -E 'Approved budget ceiling|\[.\] B ' ~/ocp-install/aws-session-notes.md
echo "BASE_DOMAIN=$BASE_DOMAIN"
aws route53 list-hosted-zones-by-name --dns-name "$BASE_DOMAIN" \
  --query 'HostedZones[].[Name,Config.PrivateZone,Id]' --output table
```

**Açıklama:**

- `grep …`: Onay kaydında bütçenin dolu ve "B" satırının işaretli (`[x] B`) olduğunu gösterir. Değilse **durun**.
- `echo "BASE_DOMAIN=…"`: Zone adı olacak değeri gösterir. `install-config.yaml`'daki `baseDomain` ile **birebir aynı** olmalı (LAB-17-02 Adım 8'de yazdığınız yer tutucu `aws.example.com` ise önce düzeltin).
- `list-hosted-zones-by-name --dns-name …`: Hesaptaki zone'ları, verilen addan başlayarak DNS adına göre alfabetik sırayla listeler (salt okunur). Süzgeç değildir: tabloda başka adlı zone'lar da görünebilir; yalnızca `Name` sütunu tam olarak `aws.example.com.` (sonda nokta) olan satırlara bakın. Tam ad eşleşmesini sayıyla görmek için Sonuç Doğrulaması'ndaki `--query "length(HostedZones[?Name=='${BASE_DOMAIN}.'])"` biçimini kullanabilirsiniz. Aynı adda bir zone zaten varsa **yeni bir tane oluşturmayın**.

**Örnek çıktı (doğrulanmadı):** Hesap boşsa tablo boş döner.

#### Adım 4 — Public hosted zone'u oluşturun

> **Uyarı — Ücretli adım:** Bu komut çalıştığı anda zone ücreti başlar. Onaylı bütçe yoksa çalıştırmayın. Komutu iki kez çalıştırırsanız **iki ayrı zone** oluşur, ikisi de ücretlenir ve farklı ad sunucuları alır.

```bash
source ~/ocp-install/aws-session.env
aws route53 create-hosted-zone \
  --name "$BASE_DOMAIN" \
  --caller-reference "ocp-$(date +%Y%m%d%H%M%S)" \
  --hosted-zone-config Comment="OpenShift course base domain" \
  --query 'HostedZone.[Id,Name,Config.PrivateZone]' --output text
date -u +"zone-created %Y-%m-%dT%H:%M:%SZ" | tee -a ~/ocp-install/aws-timeline.txt
```

**Açıklama:**

- `create-hosted-zone --name`: Zone'un adı; `baseDomain` ile aynı.
- `--caller-reference`: Aynı isteğin yanlışlıkla iki kez işlenmesini önleyen benzersiz metin; burada tarih-saat.
- `--hosted-zone-config Comment=…`: Açıklama. `PrivateZone` ve `--vpc` verilmediği için zone **public** olur.
- `--query …`: Yanıttan yalnızca kimliği, adı ve private olup olmadığını yazar.
- `date -u … | tee -a aws-timeline.txt`: Zone'un oluşturulma saatini repo dışındaki zaman çizelgesine yazar. Route 53 fiyat sayfasına göre (2026-12-08 tarihinde okundu) oluşturulduktan sonraki **12 saat içinde silinen** zone ücretlendirilmez; aylık zone ücreti ise gün gün bölünmez. Bu saat, Adım 9'daki tut/sil kararında işinize yarar. Kuralı kendi oturumunuzdan önce aynı sayfada yeniden okuyun.

**Örnek çıktı (doğrulanmadı):**

```text
/hostedzone/Z0000000EXAMPLE	aws.example.com.	False
zone-created 2026-12-08T10:15:00Z
```

**Console karşılığı:** **Route 53** → **Hosted zones** → **Create hosted zone** → **Domain name** → **Type: Public hosted zone** → **Create hosted zone**.

#### Adım 5 — Zone kimliğini ve ad sunucularını okuyun

```bash
ZONE_ID=$(aws route53 list-hosted-zones-by-name --dns-name "$BASE_DOMAIN" \
  --query "HostedZones[?Name=='${BASE_DOMAIN}.' && Config.PrivateZone==\`false\`].Id | [0]" --output text)
echo "$ZONE_ID"
aws route53 get-hosted-zone --id "$ZONE_ID" --query 'DelegationSet.NameServers' --output text | tr '\t' '\n'
aws route53 list-resource-record-sets --hosted-zone-id "$ZONE_ID" \
  --query 'ResourceRecordSets[].[Name,Type]' --output text
```

**Açıklama:**

- `--query "HostedZones[?Name=='…' && Config.PrivateZone==\`false\`].Id | [0]"`: Adı **tam olarak** `BASE_DOMAIN.` olan ve **private olmayan** zone'un kimliğini seçer. Aynı adda bir private zone da varsa (ör. eski bir private cluster'dan) yanlış zone'u almamak için bu süzme gerekir. Ters tırnaklar (`` ` ``) JMESPath'in sabit değer yazımıdır; çift tırnak içinde olduğu için `\` ile kaçırılmıştır.
- `get-hosted-zone … DelegationSet.NameServers`: Route 53'ün bu zone'a atadığı dört ad sunucusu; `tr` her birini ayrı satıra koyar.
- `list-resource-record-sets`: Yeni zone'da yalnızca `NS` ve `SOA` kayıtları vardır.

**Örnek çıktı (doğrulanmadı):**

```text
/hostedzone/Z0000000EXAMPLE
ns-111.awsdns-11.com
ns-2222.awsdns-22.co.uk
ns-333.awsdns-33.net
ns-1444.awsdns-44.org
aws.example.com.	NS
aws.example.com.	SOA
```

Dört ad sunucusunu not edin. Zone kimliği gizli değildir ama hesabınızla ilişkilidir; kanıtlarda maskeleyin.

#### Adım 6 — Üst alan adında delegasyon

Üst alan adınızın (ör. `example.com`) DNS sağlayıcısının panelinde, **alt alan adı için** NS kayıtları ekleyin:

| Ad | Tür | Değer | TTL |
|---|---|---|---|
| `aws` (yani `aws.example.com`) | `NS` | Adım 5'teki dört ad sunucusunun her biri (ayrı satır veya tek kayıtta dört değer; sağlayıcıya göre) | Sağlayıcının varsayılanı |

**Dikkat edilecekler:**

- Kayıt **üst alan adının** zone'una eklenir, Route 53'teki yeni zone'a değil.
- Ad sunucularının sonundaki noktayı panel isterse ekleyin, istemezse eklemeyin; sağlayıcıya göre değişir.
- Alan adının **tamamını** Route 53'e taşıyorsanız NS kayıtlarını DNS sağlayıcısında değil, **kayıt şirketinde** (registrar) değiştirirsiniz. Bu labın önerdiği yol bu değildir.

AWS'nin örnek akışı: "Creating a subdomain that uses Amazon Route 53 as the DNS service without migrating the parent domain" (Kaynaklar).

```bash
date -u +"delegation-added %Y-%m-%dT%H:%M:%SZ" | tee -a ~/ocp-install/aws-timeline.txt
```

**Açıklama:** Delegasyonu eklediğiniz saati kaydeder; yayılma süresini ölçmek için (kurs bu süreyi henüz ölçmedi; `field-notes.md`'ye yazın).

#### Adım 7 — Delegasyonu doğrulayın

Önce üst alan adının yetkili sunucusuna doğrudan sorun (önbellek yok):

```bash
PARENT_DOMAIN="${BASE_DOMAIN#*.}"
PARENT_NS=$(dig +short NS "$PARENT_DOMAIN" | head -n 1)
echo "parent: $PARENT_DOMAIN via $PARENT_NS"
dig +norecurse NS "$BASE_DOMAIN" @"$PARENT_NS" | sed -n '/AUTHORITY SECTION/,/^$/p'
```

**Açıklama:**

- `"${BASE_DOMAIN#*.}"`: Değişkenin başından ilk noktaya kadar olan kısmı siler: `aws.example.com` → `example.com`.
- `dig +norecurse … @"$PARENT_NS"`: Üst alan adının sunucusu artık `aws.example.com` için Route 53 sunucularını göstermeli.

Ardından Route 53 sunucusunun zone'u yetkili olarak sunduğunu ve genel çözücülerin delegasyonu gördüğünü kontrol edin:

```bash
R53_NS=$(aws route53 get-hosted-zone --id "$ZONE_ID" --query 'DelegationSet.NameServers[0]' --output text)
dig +short SOA "$BASE_DOMAIN" @"$R53_NS"
dig +short NS "$BASE_DOMAIN" @1.1.1.1
dig +short NS "$BASE_DOMAIN"
```

**Açıklama:**

- `dig +short SOA … @"$R53_NS"`: Route 53 sunucusu zone'un SOA kaydını döndürmeli; zone'un **yetkili** olarak sunulduğunu kanıtlar.
- `@1.1.1.1`: Genel bir çözücü; yerel önbelleği atlar.
- Son komut: Yerel çözücünüz. Eski bir yanıt önbellekte olabilir; TTL dolunca güncellenir.

**Örnek çıktı (doğrulanmadı):**

```text
;; AUTHORITY SECTION:
aws.example.com.	3600	IN	NS	ns-111.awsdns-11.com.
aws.example.com.	3600	IN	NS	ns-1444.awsdns-44.org.
aws.example.com.	3600	IN	NS	ns-2222.awsdns-22.co.uk.
aws.example.com.	3600	IN	NS	ns-333.awsdns-33.net.

ns-111.awsdns-11.com. awsdns-hostmaster.amazon.com. 1 7200 900 1209600 86400
ns-111.awsdns-11.com.
ns-1444.awsdns-44.org.
ns-2222.awsdns-22.co.uk.
ns-333.awsdns-33.net.
```

Beklenen: üç sorgunun üçü de Route 53'ün dört sunucusunu gösteriyor (sıra önemli değil).

#### Adım 8 — Ön kontrol betiğinin DNS bölümü

```bash
source ~/ocp-install/aws-session.env
"$REPO_DIR/scripts/m17/aws-preflight.sh" --region "$AWS_REGION" --base-domain "$BASE_DOMAIN" \
  --cluster-name "$CLUSTER_NAME" | sed -n '/== 5\./,/== 6\./p'
```

**Açıklama:**

- `--cluster-name`: Betik zone'da bu cluster adına ait eski kayıt olmadığını da kontrol eder.
- `sed -n '/== 5\./,/== 6\./p'`: Çıktının yalnızca 5. bölümünü (Route 53) gösterir.

**Örnek çıktı (doğrulanmadı):**

```text
== 5. Route 53 public hosted zone for aws.example.com ==
PASS  public hosted zone aws.example.com. (Z0000000EXAMPLE)
PASS  public NS delegation matches the Route 53 zone (resolvers: 1.1.1.1 8.8.8.8)
PASS  Route 53 name server ns-111.awsdns-11.com answers authoritatively (SOA) for aws.example.com
PASS  no records for ocp.aws.example.com in the zone

== 6. Service Quotas in eu-central-1 ==
```

**Satırların anlamı:**

- `public NS delegation matches …`: Betik, herkese açık çözücülerin (varsayılan `1.1.1.1` ve `8.8.8.8`; `--resolvers "IP IP"` ile değiştirilebilir) `aws.example.com` için döndürdüğü NS kümesini Route 53 zone'unun dört ad sunucusuyla karşılaştırır. Parantezdeki liste, eşleşen yanıtı veren çözücülerdir.
- `answers authoritatively (SOA)`: Betik zone'un ad sunucularından birine doğrudan (`+norecurse`) SOA sorgusu gönderir. Bu satır, Route 53'ün zone'u gerçekten sunduğunu gösterir.

> **Not — Uyuşmazlık `WARN`'dır, `FAIL` değil:** Bir çözücü NS yanıtı vermezse veya farklı ad sunucuları döndürürse betik `WARN  resolver 1.1.1.1: …` satırı yazar ve PASS satırını basmaz; çıkış kodu bu yüzden 1 olmaz. Sebep: delegasyon yeni eklendiyse çözücülerin önbelleği eski yanıtı TTL boyunca tutabilir. Adım 7'de üst alan adının yetkili sunucusu doğru yanıt veriyor ama betik `WARN` diyorsa TTL kadar bekleyip tekrar deneyin. Uyarı kalıcıysa delegasyon başka bir zone'u gösteriyordur (ör. iki kez oluşturulmuş zone); bu durumda kurulum DNS adımında takılır. `WARN  no SOA answer …` ise çoğunlukla iş istasyonundan dışarıya DNS (53/udp) trafiğinin engellendiğini gösterir.

#### Adım 9 — Tut ya da sil kararı

| Seçenek | Ne zaman | Sonuç |
|---|---|---|
| **Tutmak** | Kurs bloğu sürüyor; birkaç gün içinde kurulum yapacaksınız | Zone ücreti her ay işler; delegasyon ve yayılma bir kez yapılır |
| **Silmek** | Bugün kurulum yapılmayacak ve yakında da yapılmayacak; zone 12 saatten yeni | Ücret durur. Yeniden oluşturulan zone **başka** ad sunucuları alır; Adım 4–7 baştan yapılır |

Kararınızı ve gerekçenizi onay kaydına yazın. Cluster kurulduktan sonra bu zone'u **cluster imhası silmez**; LAB-17-08'de aynı karar yeniden verilir.

## Sonuç Doğrulaması

- [ ] (A) `dig +trace` ile bir delegasyon zincirini okudunuz ve yönlendirmeyi açıklayabiliyorsunuz.
- [ ] (B) Route 53'te `BASE_DOMAIN` adında **tek** bir **public** zone var.
- [ ] (B) Üst alan adının yetkili sunucusu, `1.1.1.1` ve yerel çözücü Route 53'ün dört sunucusunu gösteriyor.
- [ ] (B) Ön kontrol betiğinin 5. bölümünde `FAIL` ve `WARN` yok; NS ve SOA satırları `PASS`.
- [ ] (B) `aws-timeline.txt` içinde `zone-created` ve `delegation-added` satırları var; tut/sil kararı onay kaydında.

```bash
aws route53 list-hosted-zones-by-name --dns-name "$BASE_DOMAIN" \
  --query "length(HostedZones[?Name=='${BASE_DOMAIN}.'])" --output text
```

**Açıklama:** Bu adda kaç zone olduğunu sayar. Beklenen: `1`.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `dig +short NS` boş veya eski sunucular | Delegasyon eklenmedi veya henüz yayılmadı | Adım 7'deki üst sunucu sorgusuyla kontrol edin; üst sunucu doğruysa yalnızca önbellek bekleniyor |
| Üst sunucu da Route 53'ü göstermiyor | NS kaydı yanlış zone'a (Route 53'e) eklendi veya ad yanlış (`aws.example.com.aws.example.com` gibi) | Kaydı **üst alan adının** sağlayıcısında, ad alanına yalnızca `aws` yazarak ekleyin |
| İki zone oluştu | `create-hosted-zone` iki kez çalıştırıldı | Delegasyonu yapılan zone'u (NS'leri eşleşen) tutun, diğerini silin (Temizlik) |
| Ön kontrol `FAIL  hosted zone … is PRIVATE only` | Bu adda yalnızca private zone var; `publish: External` public zone ister | Public zone'u oluşturun (Adım 4). İkisi birlikte varsa betik private zone için `WARN` yazar ve public zone'u kullanır |
| Ön kontrol `WARN  resolver …: NS for … != Route 53 zone …` | Delegasyon başka bir zone'u (ör. iki kez oluşturulan zone'un diğerini) gösteriyor veya henüz yayılmadı | Adım 7'deki üst sunucu sorgusuyla hangi NS'lerin yayımlandığına bakın; doğru zone'u tutun, TTL kadar bekleyip betiği yeniden çalıştırın |
| `create-hosted-zone` `HostedZoneAlreadyExists` | Aynı `--caller-reference` tekrar kullanıldı | Komutu yeniden çalıştırmadan önce Adım 3'teki listeyle zone'un zaten var olup olmadığına bakın |
| `+trace` zaman aşımı | Kurum ağı dış DNS'i engelliyor | Başka bir ağdan deneyin; `@1.1.1.1` sorgusunu kullanın |
| Kurulumda "baseDomain zone not found" | `baseDomain` ile zone adı farklı (ör. üst alan adı yazılmış) | `install-config.yaml`'daki `baseDomain` = zone adı (LAB-17-05) |

## Temizlik

**Kurs sürüyorsa:** Zone'u silmeyin; LAB-17-05 ve LAB-17-06 bu zone'a ihtiyaç duyar. Yalnızca değişkenleri temizleyin:

```bash
unset PARENT_NS PARENT_DOMAIN R53_NS
```

**Zone'u silmeye karar verdiyseniz** (Adım 9 veya LAB-17-08): zone'da yalnızca `NS` ve `SOA` kalmış olmalıdır; başka kayıt varsa Route 53 silmeyi reddeder.

```bash
source ~/ocp-install/aws-session.env
aws route53 list-resource-record-sets --hosted-zone-id "$ZONE_ID" \
  --query 'ResourceRecordSets[?Type!=`NS` && Type!=`SOA`].[Name,Type]' --output text
aws route53 delete-hosted-zone --id "$ZONE_ID"
```

**Açıklama:**

- İlk komut `NS` ve `SOA` dışındaki kayıtları listeler; boş olmalı. Kayıt varsa (ör. eski bir cluster'ın `api` kaydı) önce yetim taramasını yapın (LAB-17-08).
- `delete-hosted-zone --id`: Zone'u siler.

> **Uyarı — Geri alınamaz:** Silinen zone geri gelmez. Yeniden oluşturduğunuz zone **başka** ad sunucuları alır; üst alan adındaki delegasyonu yeniden yapmanız ve yayılmayı yeniden beklemeniz gerekir. Silmeden önce `ZONE_ID`'nin doğru zone olduğunu (`echo "$ZONE_ID"`) kontrol edin.

Silmeden sonra üst alan adındaki `aws` NS kayıtlarını da kaldırın; aksi halde alt alan adı var olmayan bir zone'a işaret eder (asılı delegasyon, *dangling delegation*). Bu, başkasının aynı adla zone açıp alan adınızı ele geçirmeye çalışabileceği bilinen bir risk türüdür.

**Temizliği doğrulama:**

```bash
aws route53 list-hosted-zones-by-name --dns-name "$BASE_DOMAIN" \
  --query "length(HostedZones[?Name=='${BASE_DOMAIN}.'])" --output text
```

Beklenen: `0`.

## Challenge

1. **Kendi kaydınız:** Zone'a `m17-test.<BASE_DOMAIN>` adında, TTL'i 60 saniye olan bir `TXT` kaydı ekleyin (`aws route53 change-resource-record-sets`, değişiklik JSON dosyasıyla), genel bir çözücüden `dig` ile okuyun, sonra aynı komutla **silin**. Değişiklik isteğinin `PENDING` → `INSYNC` geçişini `aws route53 get-change` ile izleyin.
2. **Neden ayrılmış zone?** OpenShift belgesi zone'un **ayrılmış** (dedicated) olmasını ister. Müşteri "şirketin ana `example.com` zone'unu kullanalım, zaten Route 53'te" derse ne gibi riskler doğar? Installer ve Ingress Operator o zone'a hangi kayıtları yazar, imhada ne silinir? Üç maddeyle yanıtlayın.

**İpucu:** Değişiklik dosyasında `Action` için önce `UPSERT`, silerken `DELETE` kullanılır; silerken kaydın değeri ve TTL'i ekleme anındakiyle **aynı** olmalıdır. Bu kayıt da zone'un içinde olduğu için silmeden zone silinemez.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Sınıf düzeni:** A bölümünü herkes yapar. B bölümünü eğitmen kendi alt alan adıyla yansıtarak yapar; öğrencilere eğitmenin üst alan adında kayıt yetkisi verilmez. Kendi alan adı ve hesabı olan öğrenci kendi B bölümünü yapabilir; onay kaydını kontrol edin.
- **Yayılma beklemesi:** Delegasyonu dersin başında (veya ders öncesinde) yapın; Adım 7'yi 5.5 bölümünden sonraya bırakın. Yayılma süresi kursta ölçülmedi; ilk gerçek çalıştırmada `aws-timeline.txt`'den hesaplayıp `field-notes.md`'ye yazın.
- **Ders öncesi hazırlık:** Kurs bloğu birkaç gün sürecekse zone'u bir gün önceden oluşturup delegasyonu yapmak, sınıfta bekleme süresini ortadan kaldırır (zone ücreti başlar; onay kaydına yazın).
- **Vurgulanacak noktalar:** (1) Delegasyon **üst** alan adında yapılır. (2) `dig +norecurse @üst-sunucu` önbelleği atlayan doğrulamadır. (3) Zone kurulumdan bağımsızdır; cluster imhası silmez. (4) Zone'u silip yeniden oluşturmak yeni ad sunucusu demektir. (5) Silinen zone'un NS kayıtları üst alan adında bırakılmaz.
- **Takılma noktaları:** NS kaydını Route 53 zone'unun içine eklemek; ad alanına tam adı yazıp `aws.example.com.example.com` üretmek; `create-hosted-zone`'u iki kez çalıştırmak; önbellekteki eski yanıtı "delegasyon çalışmıyor" sanmak.
- Ayrıntılı zaman planı ve demo senaryosu: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (çalıştırılmadı; kursun AWS hesabı ve alan adı yok, bütçe 0) |
| Ürün sürümleri | Hedef: OpenShift 5.0.3 / 4.22.24; AWS CLI v2; BIND `dig` 9.x |
| Kanıt | — (`evidence/LAB-17-03/` henüz yok) |
| Statik kontrol | Route 53 gereksinimi `openshift-docs` `enterprise-4.22` ve `enterprise-5.0` `modules/installation-aws-route53.adoc` ile karşılaştırıldı; Route 53 12 saat kuralı ve aylık ücretin bölünmemesi AWS fiyat sayfasından okundu (2026-12-08) |
| Açık engeller | AWS hesabı, alan adı ve onaylı bütçe yok. Doğrulanmalı: A bölümündeki `dig` çıktılarının biçimi; yayılma süresi; JMESPath süzgecinin (`Name==… && Config.PrivateZone==false`) gerçek hesapta beklenen kimliği döndürmesi |

## Kaynaklar

- OpenShift (`openshift-docs`, `enterprise-5.0` ve `enterprise-4.22`): `modules/installation-aws-route53.adoc`, `modules/private-clusters-about-aws.adoc` — <https://github.com/openshift/openshift-docs/tree/enterprise-5.0/modules> — 2026-12-08
- Kursun ortam rehberi: [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../../environments/ENV-10-aws-bare-metal/aws-ipi.md) Faz B, Faz I.5
- AWS Route 53 — alt alan adı devri: <https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/CreatingNewSubdomain.html>
- AWS Route 53 — hosted zone'larla çalışma ve silme: <https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/hosted-zones-working-with.html>, <https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/DeleteHostedZone.html>
- AWS CLI: <https://docs.aws.amazon.com/cli/latest/reference/route53/create-hosted-zone.html>, <https://docs.aws.amazon.com/cli/latest/reference/route53/delete-hosted-zone.html>
- Route 53 fiyatlandırması (tutar için tek kaynak): <https://aws.amazon.com/route53/pricing/> — 2026-12-08
- Ön kontrol betiği: [`scripts/m17/aws-preflight.sh`](../../../scripts/m17/aws-preflight.sh)
