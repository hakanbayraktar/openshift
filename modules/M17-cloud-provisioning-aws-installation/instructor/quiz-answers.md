# M17 — Değerlendirme Cevap Anahtarı

Bu belge, `quiz.md` sorularının doğru cevaplarını, çeldirici gerekçelerini, ilgili öğrenme hedefini ve README/lab bölümünü içerir. Yalnızca eğitmene aittir.

**Toplam:** 100 puan · **Önerilen geçme notu:** 70 · Bölüm D'den en az 10 puan alma koşulu önerilir.

| Bölüm | Soru | Puan/soru | Toplam |
|---|---|---|---|
| A — Çoktan seçmeli | 12 | 2 | 24 |
| B — Doğru / Yanlış | 4 | 3 | 12 |
| C — Komut yazma | 4 | 5 | 20 |
| D — Sorun giderme | 2 | 10 | 20 |
| E — Mülakat | 6 | 4 | 24 |
| **Toplam** | **28** | | **100** |

## İçindekiler

- Bölüm A — Çoktan Seçmeli
- Bölüm B — Doğru / Yanlış
- Bölüm C — Komut Yazma
- Bölüm D — Sorun Giderme Senaryoları
- Bölüm E — Mülakat Soruları
- Hedef kapsama tablosu

---

## Bölüm A — Çoktan Seçmeli (her soru 2 puan)

| Soru | Doğru | Hedef | Kaynak |
|---|---|---|---|
| A1 | b | H1 | README 5.1 |
| A2 | c | H1 | README 5.1; LAB-17-01 |
| A3 | d | H2 | README 5.3; LAB-17-02 |
| A4 | a | H2 | README 5.4, 5.13; LAB-17-03; `aws-preflight.sh` bölüm 5 |
| A5 | c | H2, H8 | README 5.5; LAB-17-04 Adım 2 ve 9; LAB-17-09 Kart 1 |
| A6 | b | H2, H8 | README 5.5, 5.6; LAB-17-04; mülakat 3 |
| A7 | d | H3 | README 5.7; LAB-17-05 |
| A8 | a | H3 | README 5.7; LAB-17-05 |
| A9 | b | H4 | README 5.8; LAB-17-06 |
| A10 | c | H5 | README 5.8, 5.10; LAB-17-07 |
| A11 | d | H6 | README 5.12; LAB-17-08 Adım 1 |
| A12 | a | H7 | README 5.13; LAB-17-09 |

**A1 — b.** Fiziksel veri merkezi, donanım ve hipervizör sağlayıcının katmanıdır. (a) hesap kimlikleri, anahtarlar ve MFA müşteridedir. (c) Fatura ve kaynak temizliği müşteridedir (imha disiplini). (d) Self-managed cluster'ın kurulum, güncelleme ve yedeği müşteridedir; ROSA'da bu Red Hat SRE'ye geçer ama soruda self-managed IPI vardır.

**A2 — c.** Google Cloud VPC'si küreseldir, AWS VPC'si bölgeseldir ve AWS subnet'i tek AZ'ye bağlıdır; bu yüzden IPI her AZ için ayrı public ve private subnet açar. (a) Yönler ters yazılmıştır. (b) Ağ etiketiyle hedefleme Google Cloud'un özelliğidir; AWS güvenlik grupları makinenin ağ arabirimine bağlanır. (d) AWS subnet'i birden çok AZ'ye yayılmaz.

**A3 — d.** Cluster verilen kimliği yaşamı boyunca kaynak oluşturmak için kullandığından (Machine API, Ingress, EBS CSI vb.) geçici token süresi dolunca bozulur; anahtar tabanlı kimlik gerekir. (a) AWS CLI MFA'yı destekler; sorun CLI değil, cluster'ın kimliği sürekli kullanmasıdır. (b) Kök kullanıcı önerilmez; ikincil IAM yönetici kullanıcısı istenir. (c) Route 53 yazımı token türüne bağlı değildir.

**A4 — a.** `publish: External` için yetkili bir public hosted zone gerekir; installer `api` ve `*.apps` kayıtlarını oraya yazar. (b) Betik ad sunucu sayısını değil, zone türünü denetlemiştir. (c) IPI public zone ister; betik doğru uyarmıştır. (d) `--check-iam` IAM simülasyonu içindir ve zone silmez; betik zaten salt okunurdur.

**A5 — c.** Installer'ın kota kontrolü bootstrap'ı saymaz (varsayılan dosyada 24); kurulum anında bootstrap da çalıştığı için bootstrap 4 + control plane 3x4 + worker 3x4 = 28 vCPU gerekir. (a) Installer control plane'i de sayar (24 = 3x4 + 3x4). (b) Hyperthreading bu sayımı değiştirmez; sayımdaki fark bootstrap'tır. (d) EBS birimleri vCPU kotasına girmez.

**A6 — b.** Varsayılan düzende her AZ için bir NAT gateway ve onun EIP'si açılır; altı AZ altı EIP demektir ve varsayılan bölge sınırı 5'tir, bu yüzden kota artışı zorunludur. (a) Tek NAT yalnızca `aws-small` gibi tek AZ'li düzende olur. (c) Installer bölgedeki uygun AZ'leri kullanır; üçle sınırlı değildir. (d) Her NAT gateway bir EIP kullanır.

**A7 — d.** Tırnaksız tarih YAML'da tarih türü olarak okunabilir; etiket değerleri metin olmalıdır. (a) Tırnak şifreleme yapmaz. (b) Etiketler metin olabilir. (c) Dosya okunur; sorun ayrıştırma hatası değil, tür farkıdır.

**A8 — a.** `create manifests` kaynak oluşturmaz ama kimlik ister ve salt okunur doğrulama sorguları yapar; installer dosyayı okuduktan sonra siler, yedek önce alınır. (b) VPC ve NAT oluşturan komut `create cluster`'dır. (c) Platform doğrulaması AWS'ye sorgu yapar. (d) Dosya tüketilir.

**A9 — b.** 4.22 ve 5.0 installer'ı altyapıyı iş istasyonunda geçici bir `kube-apiserver` ve `etcd` ile çalışan yerel Cluster API ortamıyla oluşturur; süreç kesilirse kurulum yarıda kalır. (a) Anahtar geçerliliği `tmux`'a bağlı değildir. (c) Bootstrap bir AWS EC2 instance'ıdır. (d) Route 53 yayılımı iş istasyonundan bağımsızdır.

**A10 — c.** Worker'ları installer değil, cluster içindeki Machine API `MachineSet`'lerden açar. (a) AWS altyapısı için Terraform artık kullanılmaz. (b) CCO kimlik dağıtır. (d) Ingress Operator `*.apps` kaydını ve router yük dengeleyicisini yönetir.

**A11 — d.** Başarılı `destroy cluster` kurulum dizinindeki küme varlıklarını (`metadata.json` dahil) siler; yetim taraması bu dosyadaki `infraID`'ye ihtiyaç duyar. (a) Böyle bir bozulma yoktur. (b) Betik `--dir`, `--metadata` veya `--infra-id` ile çalışır; sorun dosyanın silinmesidir. (c) Dosya `infraID`, `clusterID` ve bölge tutar, erişim anahtarı değil.

**A12 — a.** `gather bootstrap` bootstrap ve control plane makinelerinden `log-bundle-<zaman>.tar.gz` toplar. (b) `oc adm must-gather` çalışan cluster içindir; kurulum başarısızken işe yaramaz. (c) İmha kanıt toplamaz. (d) Yetim taraması imha sonrası içindir.

---

## Bölüm B — Doğru / Yanlış (her soru 3 puan: 1 puan doğru/yanlış, 2 puan gerekçe)

| Soru | Cevap | Hedef | Kaynak |
|---|---|---|---|
| B1 | Yanlış | H6, H8 | README 5.5 tablosu, 5.12 |
| B2 | Yanlış | H3, H4 | README 5.8 "İki kural", bölüm 7 |
| B3 | Yanlış | H5 | README 5.10 İpucu; LAB-17-07 |
| B4 | Yanlış | H6, H8 | README 5.9 Uyarı; LAB-17-08 |

**B1 — Yanlış.** Durdurmak yalnızca EC2 instance ücretini durdurur. EBS birimleri, NAT gateway, public IPv4/EIP, yük dengeleyiciler, Route 53 zone'ları ve S3 bucket'ları var oldukları sürece ücretlenir. Bu yüzden kural "aynı gün kur, aynı gün imha et"tir.

**B2 — Yanlış.** Belgeye göre `create cluster` yalnızca bir kez, ilk kurulumda çalıştırılır. Komut yarıda kesilirse aynı dizinle `wait-for bootstrap-complete` ve `wait-for install-complete` ile beklenir; kurulum gerçekten başarısızsa log toplanır ve imha edilir.

**B3 — Yanlış.** İlgili `Machine` `Failed` aşamasına geçer; `MachineSet` bu makineyi replika saymayı sürdürür ve kendiliğinden yeni makine açmaz. Yeni makine bir `MachineHealthCheck` varsa veya Failed `Machine` `oc delete machine` ile silinirse açılır. Kalıcı küçültme `MachineSet`'in `replicas` değeriyle yapılır. Varsayılan kümede çalışma zamanında MHC bulunup bulunmadığı README'de "doğrulanmalı" işaretlidir; komutla kontrol edilir.

**B4 — Yanlış.** `ccoctl aws create-all` OIDC sağlayıcısı, S3 bucket'ı ve IAM rolleri oluşturur; bunları `destroy cluster` silmez. `ccoctl aws delete` ile ayrıca silinir. Silinmezse yetim kaynak olarak kalır.

---

## Bölüm C — Komut Yazma (her soru 5 puan; alt madde başına 1,25 puan)

Puanlama: Komut ve seçenekler lab içeriğiyle birebir uyuşuyorsa tam puan; küçük bir seçenek eksiği (ör. `--query` yok) yarım puan; yanlış komut 0. Değişken adı yerine gerçek değer yazmak kabul edilir.

**C1 (H2; LAB-17-02 Adım 6 CLI karşılığı ve Adım 9)**

```bash
aws iam create-user --user-name ocp-installer --tags Key=course,Value=openshift-m17 --profile <yonetici-profiliniz>
aws iam attach-user-policy --user-name ocp-installer \
  --policy-arn arn:aws:iam::aws:policy/AdministratorAccess --profile <yonetici-profiliniz>
aws sts get-caller-identity --query Arn --output text
aws iam list-attached-user-policies --user-name ocp-installer --query 'AttachedPolicies[].PolicyName' --output text
```

Sık hatalar: `--profile` unutmak (kimliksiz kullanıcı oluşturulamaz); `attach-user-policy`'de kendi tanımladığı bir ilke adı yazmak; (c) için `aws sts get-caller-identity` çıktısındaki hesap kimliğini paylaşmak (maskelenmelidir).

**C2 (H2; LAB-17-03 Adım 7–8, LAB-17-04 Adım 7 ve 9, LAB-17-02 Adım 10)**

```bash
dig +short NS "$BASE_DOMAIN" @1.1.1.1
dig +short SOA "$BASE_DOMAIN" @"$R53_NS"
aws service-quotas get-service-quota --region "$AWS_REGION" \
  --service-code ec2 --quota-code L-1216C47A \
  --query 'Quota.[ServiceCode,QuotaCode,Value,QuotaName]' --output text
"$REPO_DIR/scripts/m17/aws-preflight.sh" --region "$AWS_REGION" --base-domain "$BASE_DOMAIN" \
  --cluster-name "$CLUSTER_NAME"
```

Notlar: (a) ve (b) sonuçlarının anlamı: (a) çıktısı Route 53 zone'unun dört ad sunucusuyla eşleşmelidir; (b) Route 53 ad sunucusunun alan adı için yetkili yanıt verdiğini gösterir. (d) Betik salt okunurdur; çıkış kodu 0 başarısız kontrol yok, 1 en az bir kontrol başarısız, 2 kullanım hatasıdır.

**C3 (H4, H7; LAB-17-06 Adım 4–5 ve sorun giderme bölümü; LAB-17-09)**

```bash
openshift-install create cluster --dir "$INSTALL_DIR" --log-level=info --skip-password-print
openshift-install wait-for bootstrap-complete --dir "$INSTALL_DIR" --log-level=info
"$REPO_DIR/scripts/m17/install-watch.sh" --dir "$INSTALL_DIR" --phases --until-done
openshift-install gather bootstrap --dir "$INSTALL_DIR"
```

Notlar: `--skip-password-print` yalnızca `create cluster` ile verilir; `wait-for install-complete` ile biten kurulumda parola terminale ve `.openshift_install.log` dosyasına yazılabilir, bu yüzden her durumda log sır sayılır. `install-watch.sh` parola içeren satırları her zaman `[masked]` bildirimiyle gizler. IPI'da `gather bootstrap` için `--bootstrap`/`--master` gerekmez (UPI içindir).

**C4 (H5, H6; LAB-17-07 Adım 1 ve Adım 8, LAB-17-08 Adım 1 ve 3)**

```bash
oc get machinesets.machine.openshift.io -n openshift-machine-api
oc get machines.machine.openshift.io -n openshift-machine-api -o wide
oc get machinehealthchecks.machine.openshift.io -n openshift-machine-api
cp "$INSTALL_DIR/metadata.json" ~/ocp-install/aws-scan/metadata.json
openshift-install destroy cluster --dir "$INSTALL_DIR" --log-level=info
```

(d) iki komuttur: `cp` önce, `destroy cluster` sonra. Sıra ters olursa yetim taraması `infraID`'siz kalır. Lab'da kopyalama `cp "$INSTALL_DIR/metadata.json" ~/ocp-install/aws-scan/` biçiminde de yazılmıştır; ikisi de kabul edilir.

---

## Bölüm D — Sorun Giderme Senaryoları (her soru 10 puan)

### D1 — Kota hatası (H7, H2, H8; README 5.5, 5.13; LAB-17-04; LAB-17-09 Kart 1 ve B.1)

Puanlama: a) 2 puan, b) 3 puan, c) 2 puan, d) 3 puan.

- **a)** Kota `L-1216C47A` (Running On-Demand Standard (A, C, D, H, I, M, R, T, Z) instances); değeri vCPU sayısıdır. Varsayılan dosya `m6i.xlarge` (4 vCPU) kullanır: control plane 3 x 4 + worker 3 x 4 = 24.
- **b)** Fark bootstrap makinesidir (4 vCPU; control plane tipindedir). Installer'ın kota kontrolü bootstrap'ı saymaz; ama kurulum anında bootstrap da çalışır, gerçek zirve 4 + 12 + 12 = 28'dir. Kontrol geçse bile 28'e yetecek boş kota bırakılmalı; kota artışı talebinde 28 (veya daha fazlası) istenmelidir.
- **c)** Hayır. Hata "Platform Quota Check" doğrulama aşamasındadır ve kurulum dizininde `metadata.json` yoktur; altyapı oluşturma başlamamıştır.
- **d)** Üç yoldan herhangi üçü: (1) Service Quotas'tan vCPU kotası artışı istemek; (2) kullanılan vCPU'yu azaltmak (çalışan gereksiz instance'ları kapatmak); (3) `aws-small` gibi daha küçük dosyaya veya daha az replica'ya geçmek (küçük dosya kurulum anında 20 vCPU ister); (4) başka bölge denemek. Önleme: aynı topolojiyle `aws-preflight.sh` (vCPU ihtiyacını bootstrap dahil hesaplar ve boş kotayla karşılaştırır).

### D2 — Silinmiş kurulum dizini ve yetim kaynaklar (H6, H7; README 5.12, 5.13; LAB-17-08; LAB-17-09 Kart 4)

Puanlama: a) 3 puan, b) 3 puan, c) 2 puan, d) 2 puan.

- **a)** Hayır, DNS yalnızca belirtidir: dünkü cluster'ın `api` ve `*.apps` kayıtları public zone'da kalmıştır. Hesapta kalmış ve ücretlenen olabilecekler (en az dördü): EC2 instance'ları, EBS birimleri, NAT gateway'ler ve Elastic IP'ler, yük dengeleyiciler (NLB/CLB), VPC, installer'ın private zone'u, S3 bucket'ları, IAM rolleri/kullanıcıları/instance profile'ları.
- **b)** `infraID`, kaynakların `kubernetes.io/cluster/<infraID>` etiket anahtarında ve adlarında geçer (AWS konsolundan veya etiket sorgusundan bulunur). Yetim taraması: `aws-orphan-scan.sh --infra-id <ID> --region <bölge>` (isteğe bağlı `--cluster-id`, `--cluster-domain`, `--base-domain`, `--user-tag owner=...` ile genişletilebilir). Betik yalnızca listeler, silmez.
- **c)** Kalıntılar konsoldan elle ve sahibinden emin olarak silinir; IAM'de ad eşleşmesi yalnızca ipucudur (aynı adlı başka cluster olabilir), silmeden önce etiketlere bakılır. Sonra `aws-orphan-scan.sh` yeniden çalıştırılır (temiz çıktı), bölgedeki sayımlar sıfırlanır ve ertesi gün fatura kontrol edilir.
- **d)** Kurulum dizinini imha bitene kadar silmemek ("kutsaldır"); `destroy cluster` öncesi `metadata.json`'ı repo dışında `~/ocp-install/aws-scan/` altına kopyalamak; kurulumdan sonra aynı gün LAB-17-08'i uygulamak.

---

## Bölüm E — Mülakat Soruları (her soru 4 puan)

Puanlama: Aşağıdaki anahtar kavramların en az dördü (1 puan/kavram) = tam puan. Model yanıtlar için `instructor/challenge-solutions.md` ve README 14. bölüme bakın.

**E1 — (H1, H2; README 5.1–5.5, mülakat 1).** Anahtar kavramlar: (1) Kimlik: kök kullanıcıda MFA açık, anahtar yok, günlük işte kullanılmaz; (2) kurulum için ayrı, konsol erişimsiz IAM kullanıcısı (`ocp-installer`) ve programatik anahtar; (3) `AdministratorAccess`: cluster'ın her bileşen için yalnızca gereken kimliği üretebilmesi (mint); özel ilke mümkün ama tercih edilmez, bütün bileşenler aynı kimliği kullanır; (4) Route 53 public hosted zone ve NS delegasyonu (`dig` ile doğrulama); (5) Service Quotas kontrolü (vCPU, EIP, VPC); (6) bütçe uyarısı ve etiketler (`course`, `owner`, `expires`); (7) bütçe uyarısı fren değildir, asıl önlem aynı gün imhadır.

**E2 — (H2, H8; README 5.5, 5.6, mülakat 3).** Anahtar kavramlar: (1) AZ başına bir NAT gateway ve bir EIP; altı AZ = 6 NAT + 6 EIP; (2) varsayılan EIP kotası bölge başına 5 → yetmez, artış gerekir (`us-east-1`'de de zorunlu); (3) alternatif: `zones` ile AZ sayısını sınırlamak (`aws-small` tek NAT/tek EIP, bedeli AZ yedekliliğinin kaybı); (4) vCPU: installer kontrolü bootstrap'ı saymaz (24), gerçek zirve 28; `aws-preflight.sh` bunu hesaba katar; (5) kontrol `aws service-quotas` ve `aws-preflight.sh` ile salt okunur yapılır.

**E3 — (H3, H6, H8; README 5.9, mülakat 6).** Anahtar kavramlar: (1) Mint: CCO yönetici kimliğiyle bileşen başına yalnızca gereken izinli kimlikler üretir; yönetici kimliği `kube-system/aws-creds`; (2) Passthrough: yönetici kimliği bileşenlere aynen verilir; (3) Manual + STS: `ccoctl` OIDC sağlayıcı, S3 bucket'ı ve bileşen başına IAM rolü oluşturur, kısa ömürlü token; cluster'da uzun ömürlü anahtar kalmaz; (4) imhadan sonra OIDC sağlayıcı, bucket ve roller kalır (herkese açık olabilir); `destroy cluster` silmez, `ccoctl aws delete` gerekir; (5) `credentialsMode` boşsa CCO önce mint'e, yetmezse passthrough'a bakar.

**E4 — (H5; README 5.8, 5.10, 5.11, mülakat 7).** Anahtar kavramlar: (1) Worker'ları installer değil, Machine API `MachineSet`'lerden açar (kursta AZ başına bir `MachineSet`); (2) control plane'i installer açar, `ControlPlaneMachineSet` yönetir; (3) `*.apps` kaydını Ingress Operator yazar (`DNSRecord` nesneleri); router'ın Classic LB'sini `router-default` `LoadBalancer` Service'i için cloud controller manager açar; (4) konsoldan sonlandırılan worker'ın `Machine`'i `Failed` olur, `MachineSet` kendiliğinden yeni makine açmaz; MHC veya `oc delete machine` gerekir; (5) kalıcı küçültme `replicas` değeriyle yapılır.

**E5 — (H6; README 5.12, mülakat 8).** Anahtar kavramlar: (1) hayır, imha sonrası doğrulama yapılır; (2) `metadata.json` kopyasıyla `aws-orphan-scan.sh` (etiket, yük dengeleyici adı, IAM adı, Route 53) ve çıktının temiz olması; (3) STS kullanıldıysa `ccoctl aws delete`; (4) bölgede instance, EBS, EIP, NAT, yük dengeleyici, cluster VPC'si, bucket ve private zone sayısının sıfır olduğunu salt okunur sorgularla kanıtlamak; (5) kurulum erişim anahtarını `Inactive` yapmak; (6) ertesi gün faturaya bakmak (ücretler gecikmeli yansır).

**E6 — (H8; README 5.14, mülakat 9–10).** Anahtar kavramlar: (1) IPI: hızlı, tekrarlanabilir, installer her şeyi kurar; (2) UPI (CloudFormation): altyapı kurumun süreçlerinde; bootstrap'ı silme, CSR onayı, Ingress DNS elle; (3) ROSA: yönetilen hizmet, Red Hat SRE kurulum/bakım/yükseltme, `rosa` CLI, fatura AWS'den; karar ölçütleri: işletim ekibinin büyüklüğü, faturalama modeli, özelleştirme ihtiyacı; (4) private cluster: `publish: Internal`, yeni VPC açılmaz, mevcut private VPC ve subnet gerekir; public subnet, public LB ve public zone yoktur; (5) installer, VPC'ye erişen bir yerden (ağ bağlantısı olan bir makine) çalıştırılır.

---

## Hedef kapsama tablosu

Tablo, her hedefi ölçen soruları gösterir. Her hedef en az iki soru ile ölçülür.

| Hedef | Konu | Sorular | Soru sayısı |
|---|---|---|---|
| H1 | Hesap düzeni, GCP ↔ AWS eşleme | A1, A2, E1 | 3 |
| H2 | AWS hesap hazırlığı: IAM, Route 53, kota | A3, A4, A5, A6, C1, C2, D1, E1, E2 | 9 |
| H3 | `install-config.yaml` oluşturma ve özelleştirme, kimlik bilgisi kipi | A7, A8, B2, E3 | 4 |
| H4 | IPI kurulumu, bootstrap izleme, doğrulama | A9, B2, C3 | 3 |
| H5 | AWS kaynakları ↔ cluster nesneleri (Machine API) | A10, B3, C4, E4 | 4 |
| H6 | İmha, yetim kaynak ve fatura kontrolü | A11, B1, B4, C4, D2, E3, E5 | 7 |
| H7 | Başarısız kurulumu sorun giderme | A12, C3, D1, D2 | 4 |
| H8 | Seçenek karşılaştırması ve maliyet/kota hesabı | A5, A6, B1, B4, D1, E2, E3, E6 | 8 |

**Tür dağılımı:** Çoktan seçmeli 12 · Doğru/Yanlış 4 · Komut yazma 4 · Sorun giderme 2 · Mülakat 6 · **Toplam 28**.

> **Not:** H8'in "kurulum maliyetini resmî fiyat sayfasından hesaplar" kısmı fiyat gerektirdiği için sınavda ölçülmez; README fiyat vermez. Bu kısım LAB-17-04 çalışma sayfası ve mini projedeki "onaylı maliyet tahmini" ile değerlendirilir (`instructor/rubric.md`). Sınav H8'de kota ve ücret sürücüsü bilgisini ölçer.

> **Eğitmen notu:** C4(c) ve B3 için README, varsayılan kümede çalışma zamanında bir `MachineHealthCheck` bulunup bulunmadığını "doğrulanmalı" olarak işaretler. Öğrencinin yanıtı "komutla kontrol ederim" ise doğru kabul edin; "her zaman vardır" veya "hiç yoktur" yanıtı kanıtsızdır.
