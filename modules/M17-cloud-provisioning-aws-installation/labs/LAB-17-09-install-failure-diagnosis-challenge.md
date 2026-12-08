# LAB-17-09 — Challenge: Başarısız Kurulumun Teşhisi (Kota, `baseDomain`, Eksik İzin) — Log ve `gather bootstrap`

Bu challenge labında AWS üzerinde başarısız olmuş beş kurulumu teşhis edersiniz. Her vaka bir "kanıt kartı" ile gelir: installer çıktısının son satırları ve birkaç ek bilgi. Her kart için kurulumun **hangi aşamada** durduğunu, **AWS'de ücretli kaynak kalıp kalmadığını**, kök nedeni, düzeltmeyi ve temizlik adımını yazarsınız. İsteğe bağlı B bölümünde, AWS hesabı olanlar ilk üç vakanın kök nedenini **hiçbir kaynak oluşturmadan**, salt okunur ön kontrol betiğiyle yeniden üretir.

| | |
|---|---|
| **Modül** | M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum |
| **Seviye** | Seviye 2 |
| **Süre** | ~45 dk (A bölümü ~35 dk, B bölümü isteğe bağlı ~10 dk) |
| **Uyumlu ortamlar** | A bölümü: kâğıt / herhangi bir bilgisayar (kanıt kartları bu dosyada). B bölümü: `ENV-10 (AWS IPI)` hazırlığı tamamlanmış bir AWS hesabı (cluster gerekmez) |
| **Gerekli yetki** | A: yok. B: AWS'de salt okunur sorgular (`ocp-installer` profili); cluster yetkisi gerekmez |
| **Öğrenci başına ortam** | A bölümü herkes; sınıfta 2–3 kişilik gruplar. B bölümü yalnızca kendi AWS hesabı ve LAB-17-02/03 hazırlığı olanlar |
| **Doğrulama durumu** | `DOCUMENTED` (B bölümü bir AWS hesabında çalıştırılmadı) |

> **Not — Kanıt kartları nereden geliyor:** Bu kurs için henüz gerçek bir başarısız kurulum kaydı (`evidence/`) yoktur. Kartlardaki ileti metinleri, OpenShift installer'ın `release-5.0` kaynak kodundaki **ileti kalıplarından** kurgulanmış **örnek çıktılardır**; değerler (bölge, sayılar, alan adları) uydurma ama tutarlıdır. Satır öneki, zaman damgası ve hata zincirinin tam biçimi gerçek çıktıda farklı olabilir. Sahibin gerçek bir başarısız kurulumu olduğunda kartlar temizlenmiş gerçek çıktılarla değiştirilecektir.

> **Uyarı — B bölümü ücret doğurmaz ama dikkat ister:** B bölümünde `openshift-install create cluster` **çalıştırılmaz**; yalnızca salt okunur `aws-preflight.sh` kullanılır. Kasıtlı olarak hatalı bir `install-config.yaml` ile gerçek installer'ı çalıştırmayı denemeyin: doğrulama beklediğiniz yerde durmazsa installer gerçek ve ücretli kaynaklar oluşturmaya başlar.

## İçindekiler

- [Amaç](#amaç)
- [Seviye & Süre](#seviye--süre)
- [Ön Koşullar](#ön-koşullar)
- [Uyumlu Ortamlar](#uyumlu-ortamlar)
- [Senaryo](#senaryo)
- [Teşhis yöntemi: dört soru](#teşhis-yöntemi-dört-soru)
- [A bölümü — Kanıt kartları](#a-bölümü--kanıt-kartları)
- [B bölümü — (İsteğe bağlı) Kök nedeni salt okunur yeniden üretmek](#b-bölümü--i̇steğe-bağlı-kök-nedeni-salt-okunur-yeniden-üretmek)
- [Sonuç Doğrulaması](#sonuç-doğrulaması)
- [Sık Karşılaşılan Hatalar](#sık-karşılaşılan-hatalar)
- [Temizlik](#temizlik)
- [Challenge (ek)](#challenge-ek)
- [Eğitmen Notu](#eğitmen-notu)
- [Doğrulama Durumu](#doğrulama-durumu)
- [Kaynaklar](#kaynaklar)

## Amaç

Bu lab sonunda:

- Bir AWS IPI kurulumunun hatasını **aşamasına göre sınıflandırabileceksiniz**: doğrulama (kaynak oluşturulmadan önce), altyapı oluşturma, bootstrap, kurulum tamamlama.
- Her aşama için AWS'de ücretli kaynak kalıp kalmadığına ve `destroy cluster` gerekip gerekmediğine **karar verebileceksiniz**.
- `.openshift_install.log`, `openshift-install gather bootstrap` ve `openshift-install analyze` ile kanıt **toplayabileceksiniz**.
- Kota, `baseDomain` ve izin hatalarını salt okunur sorgularla **doğrulayabilecek** ve düzeltmeyi **önerebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** challenge (yönlendirme az)
- **Dağılım:** Teşhis yöntemi ~5 dk · Kart 1–5 ~6 dk/kart (~30 dk) · B bölümü ~10 dk (isteğe bağlı)
- Süreler tahminidir.

## Ön Koşullar

- [ ] LAB-17-04 (kota), LAB-17-03 (Route 53) ve LAB-17-05 (`install-config.yaml`) okundu; LAB-17-06'nın kurulum akışını biliyorsunuz.
- [ ] M16 README'deki kurulum sırasını (bootstrap → control plane → worker → Operator'lar) biliyorsunuz.
- [ ] B bölümü için: `ENV-10 (AWS IPI)` rehberinin Faz A–D'si tamam (AWS CLI profili, public zone, `scripts/m17/aws-preflight.sh`).

## Uyumlu Ortamlar

| Ortam | A bölümü | B bölümü |
|---|---|---|
| Kâğıt / herhangi bir bilgisayar | **Uyumlu** | — |
| `ENV-10 (AWS IPI)` hazırlıklı hesap (cluster yok) | Uyumlu | **Uyumlu** (salt okunur, ücretsiz sorgular) |
| `ENV-00`, `ENV-01` | Uyumlu (kâğıt) | Uyumsuz |

## Senaryo

Bir eğitim kurumunun platform ekibinde nöbetçisiniz. Gece boyunca beş farklı ekip AWS'ye OpenShift kurmayı denedi; hepsi başarısız oldu ve sabah size birer mesaj bıraktılar: "Kurulum çalışmadı, logun sonu bu." Göreviniz her vaka için kısa bir teşhis notu yazmak. Notun en önemli satırı şudur: **"AWS'de şu an para harcayan bir şey var mı?"** Çünkü bütçe sıfır ve bazı ekipler kurulum dizinlerini çoktan silmeyi düşünüyor.

## Teşhis yöntemi: dört soru

Her kart için şu dört soruyu sırayla yanıtlayın. Bu sıra, M16'daki "katman katman" sorun giderme yaklaşımının bulut karşılığıdır.

1. **Hangi aşamada durdu?** Installer'ın işini aşağıdaki aşamalara ayırın:

   | Aşama | Ne olur | Ücretli kaynak var mı? |
   |---|---|---|
   | D — Doğrulama | `install-config.yaml` okunur; kimlik bilgisi, izinler, kota, Route 53 zone'u ve mevcut kayıtlar kontrol edilir | Hayır (henüz oluşturulmadı) |
   | A — Altyapı | VPC, subnet, NAT, yük dengeleyiciler, DNS kayıtları, bootstrap ve control plane makineleri oluşturulur. 4.22 ve 5.0'da installer bunu iş istasyonunda geçici olarak çalıştırdığı bir Cluster API ortamıyla yapar (`.clusterapi_output/`) | **Evet** |
   | B — Bootstrap | Bootstrap makinesi geçici control plane'i çalıştırır, control plane'e devreder | **Evet** |
   | K — Kurulum tamamlama | Bootstrap silinir, worker'lar açılır, Operator'lar hazır olur | **Evet** |

2. **AWS'de ne kaldı?** D aşamasında durduysa beklenen "hiçbir şey"dir; yine de emin olmak için kurulum dizininde `metadata.json` olup olmadığına bakın. A, B veya K aşamasında durduysa **kaynaklar oradadır ve ücretlenir**.
3. **Kök neden ne?** Belirtiyi (logdaki ileti) kök nedenle (neden oldu) karıştırmayın.
4. **Düzeltme ve temizlik ne?** Kural: **Kurulum hangi aşamada durursa dursun, kurulum dizininde `metadata.json` varsa önce kanıtı toplayın, sonra `destroy cluster` + yetim taraması (LAB-17-08) yapın.** Yeniden denemeden önce resmî doküman kurulum dizinini silip yeni bir dizinle başlamanızı söyler; aynı dizinde `create cluster`'ı ikinci kez çalıştırmayın.

**Kanıt toplamanın üç aracı:**

| Araç | Ne zaman | Ne verir |
|---|---|---|
| `.openshift_install.log` (kurulum dizininde, gizli dosya) | Her zaman | Terminaldeki `--log-level`'den bağımsız, ayrıntılı (debug) log. Kurulum başarılı olursa `kubeadmin` parolasını da içerir; paylaşmadan önce maskelenir. Kayıtlı bir logu aşama ve hata satırlarına indirgemek için `"$REPO_DIR/scripts/m17/install-watch.sh" --dir <dizin> --no-follow --from-start --phases` kullanılabilir (salt okunur; parola içeren satırları her zaman gizler, AWS anahtar kimliklerini ve hesap numaralarını maskeler) |
| `openshift-install gather bootstrap --dir <dizin>` | Bootstrap bitmeden başarısız olduysa ve bootstrap makinesi hâlâ çalışıyorsa | Bootstrap ve control plane makinelerinden toplanan `log-bundle-<zaman>.tar.gz`. IPI'da adresleri installer bilir; `--bootstrap`/`--master` gerekmez (onlar UPI içindir). IPI'da installer kendi ürettiği bootstrap SSH anahtarını da kullanır; kurulumda verdiğiniz kendi anahtarınız `ssh-agent`'ta yüklü olursa control plane loglarına erişim kolaylaşır |
| `openshift-install analyze --dir <dizin>` | Bir `log-bundle-*.tar.gz` varsa | Paketteki bootstrap servislerinin (`release-image`, `bootkube`) durumunu yorumlar. `create cluster` bootstrap aşamasında başarısız olursa installer log toplamayı ve bu analizi **kendiliğinden** dener (installer kaynak kodu) |

Çalışan bir cluster'dan log toplamanın aracı farklıdır: `oc adm must-gather`. Kurulum başarısızken o komut işe yaramaz.

**Teşhis notu şablonu (her kart için kopyalayın):**

```text
Kart: __
1. Aşama (D / A / B / K) ve kanıtı:
2. AWS'de ücretli kaynak var mı? metadata.json var mı?
3. Kök neden:
4. Doğrulama komutu (kök nedeni kanıtlayan salt okunur sorgu):
5. Düzeltme:
6. Temizlik (destroy gerekli mi? tarama?):
7. Önleme (bir dahaki sefere hangi ön kontrol bunu yakalardı?):
```

## A bölümü — Kanıt kartları

### Kart 1 — "Hiçbir şey olmadı, hemen hata verdi"

Ekip: varsayılan topoloji (`install-config.aws-default.yaml`), yeni açılmış bir AWS hesabı, `eu-central-1`. `aws-preflight.sh` çalıştırılmamış.

**Örnek çıktı (installer ileti kalıbından kurgulanmıştır):**

```text
INFO Credentials loaded from the AWS config using "SharedConfigCredentials: /home/<KULLANICI>/.aws/credentials" provider
ERROR failed to fetch Cluster: failed to fetch dependency of "Cluster": failed to generate asset "Platform Quota Check": error(MissingQuota): ec2/L-1216C47A is not available in eu-central-1 because the required number of resources (24) is more than remaining quota of 16
```

Ek bilgi: Kurulum dizininde `metadata.json` **yok**.

Sorular: Hangi kota? 24 sayısı nereden geliyor (instance tiplerinin vCPU sayısıyla hesaplayın)? LAB-17-04'te aynı dosya için 28 hesapladınız; aradaki 4 vCPU'nun nedeni ne ve bu fark ekibe neden yine de kota artışı talebinde 28'i (veya daha fazlasını) istetmeli? Kaynak oluşturuldu mu? Üç farklı düzeltme yolu yazın.

### Kart 2 — "Alan adımız var ama installer görmüyor"

Ekip: `baseDomain: aws.ornek-egitim.com.tr`. Public zone'u LAB-17-03'teki gibi oluşturduklarını söylüyorlar.

**Örnek çıktı:**

```text
ERROR failed to fetch Cluster: failed to fetch dependency of "Cluster": failed to generate asset "Platform Provisioning Check": baseDomain: Invalid value: "aws.ornek-egitim.com.tr": cannot find base domain aws.ornek-egitim.com.tr: no public route53 zone found matching name "aws.ornek-egitim.com.tr"
```

Ek bilgi (ekibin kendi gönderdiği, salt okunur sorgu):

```text
$ aws route53 list-hosted-zones --query 'HostedZones[].[Name,Config.PrivateZone]' --output text
aws.ornek-egitim.com.tr.	True
```

Sorular: Kök neden ne? Bu hatanın görülebileceği **başka iki** durum yazın (bu ekip için geçerli olmasa da). Kaynak oluşturuldu mu?

### Kart 3 — "Yönetici değil miyiz?"

Ekip: Güvenlik ekibi, `AdministratorAccess` yerine "yeterli olur" dedikleri bir ilkeyi kurulum kullanıcısına bağlamış.

**Örnek çıktı:**

```text
WARNING Action not allowed with tested creds          action=iam:CreateInstanceProfile
WARNING Action not allowed with tested creds          action=iam:PassRole
WARNING Action not allowed with tested creds          action=route53:ChangeResourceRecordSets
WARNING Tested creds not able to perform all requested actions
ERROR failed to fetch Cluster: failed to fetch dependency of "Cluster": failed to generate asset "Platform Permissions Check": validate AWS credentials: current credentials insufficient for performing cluster installation
```

Sorular: Installer izinleri nasıl kontrol ediyor (bir kaynak oluşturup mu, yoksa başka bir yolla mı)? Kaynak oluşturuldu mu? Kursun önerdiği düzeltme ne, kurumsal bir ortamda alternatif ne olurdu? `--log-level=debug` bu kartta size ne kazandırır?

### Kart 4 — "Dün kurup sildik, bugün yeniden kuramıyoruz"

Ekip: Dün aynı `metadata.name: ocp` ile bir cluster kurmuşlar. "Sildik" diyorlar ama nasıl sildiklerini hatırlamıyorlar. Kurulum dizini dünkü klasörün üzerine kopyalanmış.

**Örnek çıktı:**

```text
ERROR failed to fetch Cluster: failed to fetch dependency of "Cluster": failed to generate asset "Platform Provisioning Check": baseDomain: Invalid value: "aws.example.com": the zone already has record sets for the domain of the cluster: [api.ocp.aws.example.com. (A), *.apps.ocp.aws.example.com. (A)]
```

Ek bilgi: Ekip dünkü kurulum dizinini "yer kaplıyor" diye silmiş; `destroy cluster` çalıştırılmamış.

Sorular: Bu kartta asıl sorun DNS mi? AWS hesabında şu an başka ne kalmış olabilir ve ücretleniyor olabilir? `infraID` elinizde yokken bunu nasıl bulursunuz? Temizlik sırası ne olmalı?

### Kart 5 — "Kırk dakika bekledik, sonra hata"

Ekip: Her şey normal başlamış, VPC ve makineler AWS konsolunda görünmüş. Pull secret dosyasını "yer tutucuları doldururken elle düzelttiklerini" söylüyorlar.

**Örnek çıktı:**

```text
INFO Waiting up to 20m0s (until 03:12AM UTC) for the Kubernetes API at https://api.ocp.aws.example.com:6443...
INFO API v1.36.6 up
INFO Waiting up to 45m0s (until 03:40AM UTC) for bootstrapping to complete...
ERROR Bootstrap failed to complete: timed out waiting for the condition
ERROR Failed to wait for bootstrapping to complete. This error usually happens when there is a problem with control plane hosts that prevents the control plane operators from creating the control plane.
INFO Pulling debug logs from the bootstrap machine
ERROR The bootstrap machine failed to download the release image
INFO Bootstrap gather logs captured here "/home/<KULLANICI>/ocp-install/aws/log-bundle-20261208033955.tar.gz"
```

Ek bilgi: `aws ec2 describe-instances` çıktısında `ocp-…-bootstrap` ve üç `ocp-…-master-N` makinesi `running`.

> **Not:** Bekleme süreleri (API için 20 dakika, bootstrap için 45 dakika) ve `Failed to wait for bootstrapping to complete…` ile `The bootstrap machine failed to download the release image` iletileri installer kaynak kodundandır (`cmd/openshift-install/create.go`, `pkg/gather/service/analyze.go`). Saatler, sürüm numarası ve `timed out waiting for the condition` ifadesi örnektir.

Sorular: Hangi aşama? AWS'de şu an ne ücretleniyor? `log-bundle` dosyası olmasaydı hangi komutla toplardınız, hangi koşullar gerekirdi? Release image'ın indirilememesinin en az iki olası nedenini yazın (biri ekibin söylediğiyle ilgili, biri ağla ilgili). Log paketini incelemeden önce neye dikkat edersiniz? Sonra ne yaparsınız?

## B bölümü — (İsteğe bağlı) Kök nedeni salt okunur yeniden üretmek

Bu bölümde Kart 1, 2 ve 4'ün kök nedenini `scripts/m17/aws-preflight.sh` ile, **hiçbir AWS kaynağı oluşturmadan** görürsünüz. Betik yalnızca `get-*`, `list-*`, `describe-*` çağrılarına izin veren bir koruma içerir.

```bash
source ~/ocp-install/aws-session.env
"$REPO_DIR/scripts/m17/aws-preflight.sh" --help
```

**B.1 — Kart 1'in benzeri: kota.** Gerçekçi olmayan bir worker sayısıyla betiği çalıştırın:

```bash
"$REPO_DIR/scripts/m17/aws-preflight.sh" \
  --region "$AWS_REGION" --base-domain "$BASE_DOMAIN" \
  --compute-type m6i.xlarge --compute-replicas 40
echo "exit code: $?"
```

**Açıklama:**

- `--compute-replicas 40`: 40 worker'lık bir kurulumun ne kadar vCPU isteyeceğini hesaplatır. Hiçbir makine açılmaz; betik yalnızca hesap yapar ve Service Quotas'ı okur.
- Beklenen: "6. Service Quotas" bölümünde `running on-demand standard instances (vCPU)` satırı `FAIL`; "4. Instance types" bölümündeki `INFO vCPUs needed …` satırı hesabı gösterir. Çıkış kodu `1`.
- Betiğin kullandığı kota kodları (`L-1216C47A` vCPU, `L-0263D0A3` Elastic IP, `L-F678F1CE` VPC, `L-A4707A72` internet gateway, `L-FE5A380F` NAT gateway) installer'ın kendi kota kontrolündeki kodlarla aynıdır (installer kaynak kodu, `pkg/asset/quota/aws`).

**B.2 — Kart 2'nin benzeri: zone bulunamıyor.** Hesabınızda olmayan bir alan adıyla:

```bash
"$REPO_DIR/scripts/m17/aws-preflight.sh" \
  --region "$AWS_REGION" --base-domain "olmayan.$BASE_DOMAIN"
echo "exit code: $?"
```

**Açıklama:** "5. Route 53" bölümünde `FAIL  no hosted zone named …` beklenir. Betiğin bu kontrolü, installer'ın "Platform Provisioning Check" adımındaki zone aramasının salt okunur karşılığıdır. (Zone private olsaydı betik ayrıca `hosted zone … is PRIVATE` derdi — Kart 2.)

**B.3 — Kart 4'ün benzeri: kalan kayıtlar.** Cluster'ınızı LAB-17-08'de imha ettiyseniz:

```bash
"$REPO_DIR/scripts/m17/aws-preflight.sh" \
  --region "$AWS_REGION" --base-domain "$BASE_DOMAIN" --cluster-name "$CLUSTER_NAME"
```

**Açıklama:** `--cluster-name` verildiğinde betik, zone'da bu cluster adına ait kayıt kalıp kalmadığına bakar. Temiz bir imhadan sonra `PASS  no records for …` beklenir. `FAIL  records of an earlier cluster remain` görürseniz Kart 4'ün durumundasınız: LAB-17-08 Adım 4 ve 6.

**B.4 — Bir log paketiniz varsa: `analyze`.** Gerçek bir başarısız kurulumdan kalan `log-bundle-*.tar.gz` dosyanız varsa (ör. sahibin provasından), analiz çevrim dışı çalışır ve AWS'ye bağlanmaz:

```bash
openshift-install analyze --dir <KURULUM_DIZINI>
openshift-install analyze --dir <KURULUM_DIZINI> --file log-bundle-<ZAMAN>.tar.gz
```

**Açıklama:**

- `analyze --dir`: Dizinde tek bir `log-bundle-*.tar.gz` varsa onu bulur ve yorumlar; birden fazlaysa `--file` ister (installer kaynak kodu).
- `--file`: Paketin yolu; mutlak ya da dizine göre göreli.
- Log paketi gizli bilgi içerebilir (sertifikalar, iç adresler, yapılandırma). Repoya veya `evidence/` altına **ham haliyle** koymayın; yalnızca ilgili satırları temizleyerek alıntılayın.

## Sonuç Doğrulaması

- [ ] Beş kartın her biri için teşhis notu (yedi satırın hepsi) dolu.
- [ ] Her kartta "AWS'de ücretli kaynak var mı?" sorusu kanıtla yanıtlandı (aşama + `metadata.json`).
- [ ] Kart 4 ve Kart 5 için temizlik sırası LAB-17-08 adımlarına bağlandı.
- [ ] (B bölümü) En az B.1 ve B.2 çalıştırıldı; `FAIL` satırları teşhis notuna "doğrulama komutu" olarak eklendi.

## Sık Karşılaşılan Hatalar

| Hata (öğrencinin yaptığı) | Neden yanlış | Doğrusu |
|---|---|---|
| Her başarısız kurulum için "kurulum dizinini silip baştan başlayalım" | A/B/K aşamasında kaynaklar AWS'de kalır; dizini silmek cluster'ı silmez ve `destroy`'u imkânsız kılar | Önce kanıt (`gather bootstrap`), sonra `destroy cluster`, tarama, **sonra** yeni dizin |
| Aynı dizinde `create cluster`'ı yeniden çalıştırmak | Resmî doküman yeniden kurulum için önce imha ve dizin silme ister | `destroy cluster` → `rm -rf <dizin>` → yedekten yeni `install-config.yaml` |
| Kart 3'te "izinleri tek tek ekleyelim" diyerek ilk üç uyarıyı eklemek | Logda görünen eksik eylemler yalnızca simülasyonun takıldığı ilk eylemler olabilir; kurulumun gerektirdiği izin listesi topolojiye göre değişir | Kurs için `AdministratorAccess`; kurumsal ortamda resmî izin listesi ve gerekirse manual/STS kipi (LAB-17-10) |
| Kart 5'te `log-bundle`'ı olduğu gibi sohbet kanalına yüklemek | Paket sır içerebilir | Önce inceleyin; yalnızca ilgili satırları temizleyerek paylaşın |
| `oc adm must-gather` ile bootstrap logu toplamaya çalışmak | Cluster ayağa kalkmadıysa çalışmaz | `openshift-install gather bootstrap` |
| `aws-preflight.sh` FAIL verdi diye kotayı artırma talebini hemen açmak | Bazen sorun yanlış bölge veya yanlış instance tipidir | Önce `--region` ve tipleri kontrol edin; sonra küçük varyant veya artış talebi (LAB-17-04) |

## Temizlik

- A bölümü hiçbir kaynak oluşturmaz.
- B bölümü salt okunurdur; temizlenecek AWS kaynağı yoktur. Oturumun son AWS komutu olarak kurulum anahtarını kapatmayı unutmayın (LAB-17-08 Adım 9), çünkü bu labdan sonra başka bir AWS işi yapmayacaksanız anahtar açık kalmamalıdır.
- Teşhis notlarınızı `evidence/LAB-17-09/` altına koyacaksanız hesap kimliği, gerçek alan adı ve kullanıcı adı içermediğini kontrol edin.

## Challenge (ek)

1. **Altıncı kart yazın:** Instance tipinin seçilen AZ'de sunulmadığı bir vaka için kendi kanıt kartınızı yazın: hangi aşamada durur, hangi salt okunur sorgu (`aws ec2 describe-instance-type-offerings --location-type availability-zone …`) kök nedeni kanıtlar? İletiyi uydurmayın; "ileti metni doğrulanmalı" diye işaretleyin.
2. **`.clusterapi_output/`:** 4.22 ve 5.0 installer'ı altyapıyı iş istasyonunda geçici olarak çalıştırdığı bir Cluster API ortamıyla oluşturur ve bu ortamın etcd ve kube-apiserver loglarını kurulum dizinindeki `.clusterapi_output/` altına yazar (installer kaynak kodu). A aşamasında (altyapı) başarısız olan bir kurulumda bu dizine neden bakarsınız? Bu dizin repoya girerse ne risk oluşur? (İpucu: repo `.gitignore` dosyasında bu ad neden var?)
3. **Gece boyu kalan kaynak:** Kart 5'teki ekip sabaha kadar hiçbir şey yapmasaydı, AWS'de hangi kaynaklar ücretlenmeye devam ederdi? Fiyat yazmadan, LAB-17-04 kaynak envanterindeki satırlarla listeleyin.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Kullanım:** Bu lab, bütçe olmadan da tam yapılabilen tek "sorun giderme" labıdır. Sınıfı 2–3 kişilik gruplara bölün; her gruba bir kart verin, 6 dakika sonra her grup 1 dakikada "aşama + kaynak kaldı mı + kök neden" üçlüsünü söylesin. Sonra kartları döndürün.
- **Vurgulanacak noktalar:** (1) İlk soru her zaman "para harcayan bir şey kaldı mı?"dır. (2) D aşamasındaki hatalar ucuzdur: installer kaynak oluşturmadan önce kota, zone, mevcut kayıt ve izin kontrolü yapar. (3) A/B/K aşamasındaki her hata `destroy` ister. (4) Kurulum dizini kanıttır ve imhanın anahtarıdır; silinmez. (5) `gather bootstrap` UPI'da adres ister, IPI'da istemez.
- **Kartların gerçekliği:** Kart iletilerinin kaynak koddaki kalıplardan kurgulandığını sınıfa açıkça söyleyin. Öğrenci "gerçek çıktı böyle mi?" diye sorarsa yanıt: "İleti metni kaynak koddan; satırın tam biçimi gerçek çalıştırmada doğrulanacak."
- **B bölümü:** Sınıfta eğitmen tek ekrandan B.1 ve B.2'yi gösterebilir (salt okunur, ücretsiz; yalnızca hesap kimliğini maskeleyin). Öğrencilerin kendi hesaplarında yapması zorunlu değildir.
- **Sık hatalar:** Kart 2'de "DNS yayılmadı" yanıtı (zone private; yayılma sorunu değil); Kart 4'te yalnızca DNS kaydını silip asıl kalıntıları (NAT gateway, yük dengeleyici, EIP) gözden kaçırmak; Kart 5'te "kotaydı" demek (makineler açılmış, kota sorunu değil).
- Cevap anahtarı: `instructor/challenge-solutions.md`. Rubrik: `instructor/rubric.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | A: kâğıt. B: — (çalıştırılmadı; hedef `ENV-10 (AWS IPI)` hazırlıklı hesap) |
| Kanıt | — (gerçek başarısız kurulum kaydı yok; kartlar kurgudur) |
| Statik kontrol | İleti kalıpları installer `release-5.0` kaynak kodundan: kota (`pkg/asset/quota/quota.go`, `pkg/asset/quota/aws/aws.go` — yalnızca control plane ve compute sayılır, bootstrap sayılmaz, `pkg/quota/quota.go`, `pkg/diagnostics/error.go`), `baseDomain` ve mevcut kayıtlar (`pkg/asset/installconfig/aws/basedomain.go`, `route53.go`, `validation.go`, `platformprovisioncheck.go`), izinler (`pkg/asset/installconfig/aws/permissions.go`, `platformpermscheck.go`; uyarı satırları `cloud-credential-operator` `pkg/aws/utils.go`), bootstrap hatası ve otomatik toplama/analiz (`cmd/openshift-install/create.go`, `gather.go`, `analyze.go`, `pkg/gather/service/analyze.go`). `gather bootstrap` IPI kullanımı: `openshift-docs` `installation-bootstrap-gather.adoc` (4.22 = 5.0) |
| Doğrulanmalı | Hata zincirinin ("failed to fetch Cluster: …") ve asset adlarının gerçek çıktıdaki tam biçimi; Kart 5'teki ilk iki `ERROR` satırının metni ve bekleme süreleri; AWS'de bootstrap makinesine `gather bootstrap` için SSH erişimi; B bölümündeki betik çıktıları |

## Kaynaklar

Erişim tarihi 2026-12-08.

- Kurulum sorun giderme, log toplama, yeniden kurulum: `openshift-docs` → `installing/validation_and_troubleshooting/installing-troubleshooting.adoc`; `modules/installation-bootstrap-gather.adoc`, `modules/installing-getting-debug-information.adoc`, `modules/manually-gathering-logs-with-ssh.adoc`, `modules/restarting-installation.adoc` (dal `enterprise-5.0`; `enterprise-4.22` ile aynı)
- Installer kaynak kodu (dal `release-5.0`): <https://github.com/openshift/installer/tree/release-5.0/cmd/openshift-install> (`create.go`, `gather.go`, `analyze.go`), <https://github.com/openshift/installer/tree/release-5.0/pkg/asset/installconfig/aws>, <https://github.com/openshift/installer/tree/release-5.0/pkg/asset/quota>, <https://github.com/openshift/installer/blob/release-5.0/pkg/gather/service/analyze.go>, <https://github.com/openshift/installer/blob/release-5.0/pkg/clusterapi/localcontrolplane.go>
- İzin simülasyonu uyarıları: <https://github.com/openshift/cloud-credential-operator/blob/release-5.0/pkg/aws/utils.go>
- Ön kontrol betiği: [`scripts/m17/aws-preflight.sh`](../../../scripts/m17/aws-preflight.sh)
- Kurulum rehberi: [`environments/ENV-10-aws-bare-metal/aws-ipi.md`](../../../environments/ENV-10-aws-bare-metal/aws-ipi.md) (Faz J)
