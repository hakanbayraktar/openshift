# M17 — Demo Senaryosu

Bu dosya M17'deki eğitmen demolarını adım adım anlatır: hangi komut çalıştırılır, ekranda ne gösterilir, o sırada ne söylenir. Demolar şu anlarda yapılır:

- Demo A: S2'de (LAB-17-02'den önce).
- Demo B: 2. günün başında, kurulum boyunca aralıklarla (S5–S6).
- Demo C: S7'de (LAB-17-07 ile birlikte).
- Demo D: S8'de (LAB-17-08 ile birlikte).
- Demo E: S8'de (LAB-17-09'un B bölümü).
- Demo F: S10'da (LAB-17-11 Bölüm 3).

| | |
|---|---|
| **Süre** | A ~10 dk · B kurulum boyunca · C ~25 dk · D ~15 dk etkin + bekleme · E ~8 dk · F ~10 dk |
| **Ortam** | Eğitmenin Linux iş istasyonu (`crc-host`, RHEL 10.3 veya kendi makineniz); AWS CLI v2, `dig`, `python3`, `tmux`. `ENV-10 (AWS IPI)` rehberine göre hazırlanmış AWS hesabı, `ocp-installer` profili, `~/ocp-install/aws-session.env` |
| **Yetki** | AWS'de `ocp-installer` (`AdministratorAccess`, uzun ömürlü anahtar); cluster'da `system:admin` (`auth/kubeconfig`). Console için ayrı yönetici kimliğiniz |
| **Ücret** | A, E, F: yok (salt okunur / `plan`). **B, C, D: ücretli cluster**. C'deki ölçekleme **ek** ücretlidir. Onay kaydı (`ENV-10 (AWS IPI)` Faz 0) yoksa bu demolar yapılmaz; `notes.md` bölüm 8 |
| **Durum** | `DOCUMENTED` (prova edilmedi; bütün çıktılar örnektir) |

> **Uyarı — Ekran paylaşımında asla göstermeyin:**
>
> - AWS gizli erişim anahtarı ve erişim anahtarı kimliği (`aws configure list` son dört karakteri gösterir; çalıştırmayın);
> - 12 haneli hesap kimliği;
> - pull secret, `install-config.yaml` içeriği;
> - `auth/kubeconfig`, `auth/kubeadmin-password`;
> - `create cluster` çıktısının son satırları ve `.openshift_install.log` (demo `--skip-password-print` kullanır, ama `wait-for install-complete` ile bitişte ikisi de `kubeadmin` parolasını içerir; logu her durumda sır sayın);
> - `oc config view --raw`;
> - log paketleri.
>
> Bunların görüneceği her anda paylaşımı **önce** durdurun.

---

## Demodan önce (ders başlamadan)

- [ ] `notes.md` 6.2 maliyet kapısı listesi tamam. Onay kaydı yanınızda.
- [ ] Kurulum anahtarını yönetici kimliğinizle Console'dan `Active` yapın (son imhada `Inactive` yapılmıştı).
- [ ] Ekran paylaşımı için yeni bir terminal profili açın: büyük yazı, boş geçmiş.
- [ ] Hesap kimliğini maskeleyen bir kabuk işlevi tanımlayın. Bu işlev yalnızca bu terminal oturumunda geçerlidir:

```bash
mask() { sed -E 's/[0-9]{12}/************/g'; }
source ~/ocp-install/aws-session.env
aws sts get-caller-identity --query Arn --output text | mask
```

  **Açıklama:**

  - `mask() { … }`: Girişteki her 12 haneli sayıyı yıldızla değiştiren küçük bir işlev. AWS hesap kimlikleri 12 hanelidir.
  - `--query Arn`: `get-caller-identity` çıktısının yalnızca kimlik ARN'sini alır. `Account` ve `UserId` alanları ekrana gelmez.

  Beklenen: `arn:aws:iam::************:user/ocp-installer`.

- [ ] AWS Console'u (yönetici kimliğinizle) iki sekmede açın: EC2 → Instances ve VPC → NAT gateways. Bölge `$AWS_REGION` olsun. Hesap menüsünü (sağ üst, hesap kimliği görünür) ekranda açmayın.

---

## Demo A — Hesap kimliği ve DNS (S2, ~10 dk, ücretsiz)

**Amaç:** Kurulumdan önce "kim olarak, hangi bölgede, hangi alan adıyla" sorularının salt okunur yanıtlarını göstermek.

**1. Kimlik ve bölge**

```bash
aws sts get-caller-identity --query Arn --output text | mask
aws configure get region
echo "$AWS_PROFILE $AWS_REGION"
```

**Söyleyin:** "Kurulum programı bu kimliğin yapabildiği her şeyi yapabilir. Sonu `:root` olsaydı burada dururduk: kök kullanıcının anahtarı olmaz. Bölge iki yerde aynı olmalı: CLI profili ve `install-config.yaml`'daki `platform.aws.region`."

**2. Public zone**

```bash
aws route53 list-hosted-zones-by-name --dns-name "$BASE_DOMAIN" --max-items 1 \
  --query 'HostedZones[0].[Name,Config.PrivateZone,ResourceRecordSetCount]' --output text
```

**Açıklama:** `list-hosted-zones-by-name`, adı verilen değerden başlayan zone'ları alfabetik sırayla listeler. İlk satırın adı `BASE_DOMAIN` ile birebir aynı olmalı ve `PrivateZone` değeri `False` olmalıdır.

**Söyleyin:** "İkinci sütun `True` olsaydı installer bu zone'u görmezdi; LAB-17-09 Kart 2'de bunu yaşayacağız."

**3. Delegasyon**

```bash
dig +short NS "$BASE_DOMAIN"
dig +trace NS "$BASE_DOMAIN" | tail -n 12
```

**Gösterin:** İlk komut Route 53'ün dört ad sunucusunu (`awsdns`) verir. `+trace` kökten başlayıp `com.` → üst alan adı → Route 53 zincirini gösterir.

**Sınıfa sorun:** "Üst alan adındaki NS kaydını silersek installer kurulumu yapar mı? Kurulum bittikten sonra `api` adı dışarıdan çözülür mü?" Beklenen yanıt: installer zone'u AWS API'siyle bulur ve kaydı yazar. Ama delegasyon olmadan internetteki çözücüler bu adı bulamaz (README 11).

**4. (İsteğe bağlı) Ön kontrolün ilk bölümleri**

```bash
"$REPO_DIR/scripts/m17/aws-preflight.sh" --region "$AWS_REGION" --base-domain "$BASE_DOMAIN"
echo "exit code: $?"
```

**Söyleyin:** "Betik yalnızca `get`, `list` ve `describe` çağrılarına izin veren bir koruma içerir. Hesap kimliğini kendisi maskeler. Ayrıntısını LAB-17-04'te okuyacağız."

---

## Demo B — `create cluster` izleme (S5–S6, kurulum boyunca, **ücretli**)

**Amaç:** Tek komutun arkasında olanları sırayla göstermek. Installer'ın kaynakları, yerel Cluster API ortamı, bootstrap ve devir.

**0. Kapı (F.0)** — `notes.md` 6.4'teki yedi soruyu yansıtarak işaretleyin. Biri "hayır"sa demo yapılmaz.

**1. `tmux` ve kurulum** (birinci pencere)

```bash
tmux new -s ocp-aws
```

```bash
source ~/ocp-install/aws-session.env
eval "$(ssh-agent -s)" && ssh-add ~/.ssh/ocp-aws
ls -la "$INSTALL_DIR"
openshift-install version
date -u +"start %Y-%m-%dT%H:%M:%SZ" | tee -a ~/ocp-install/aws-timeline.txt
openshift-install create cluster --dir "$INSTALL_DIR" --log-level=info --skip-password-print
```

**Açıklama:**

- `tmux new -s ocp-aws`: SSH bağlantısı kopsa bile süreci yaşatan bir terminal oturumu açar. Kopunca `tmux attach -t ocp-aws` ile dönülür.
- `ssh-agent` + `ssh-add`: Kurulumda verdiğiniz anahtarı belleğe yükler. Bootstrap başarısız olursa `gather bootstrap` bu anahtarla bağlanır.
- `ls -la "$INSTALL_DIR"`: Dizinde yalnızca `install-config.yaml` olmalıdır. **İçeriğini göstermeyin** (pull secret).
- `openshift-install version`: Hangi sürümün kurulacağını gösterir. İmha da aynı programla yapılacak.
- `date … | tee -a`: Zaman çizelgesine başlangıç saatini yazar; maliyet hesabı buna dayanır.
- `--skip-password-print`: Kurulum sonunda parola yerine `auth/kubeadmin-password` dosyasının yolu yazılır (yalnızca `create cluster`'da var; `wait-for install-complete`'te yok).

**Söyleyin:** "Belge bu komutun yalnızca bir kez çalıştırılabileceğini söyler. Komut yarıda kesilirse `wait-for` ile beklemeye devam ederiz; aynı dizinde `create cluster`'ı ikinci kez çalıştırmayız."

**2. AWS tarafını izleme** (ikinci pencere: `Ctrl-b c`)

```bash
source ~/ocp-install/aws-session.env
aws ec2 describe-instances --region "$AWS_REGION" \
  --filters "Name=tag:owner,Values=$OWNER_TAG" "Name=instance-state-name,Values=pending,running" \
  --query 'Reservations[].Instances[].[Tags[?Key==`Name`]|[0].Value,InstanceType,State.Name,Placement.AvailabilityZone]' \
  --output table
ls "$INSTALL_DIR/.clusterapi_output/" 2>/dev/null | head
```

**Açıklama:**

- `--filters "Name=tag:owner,Values=$OWNER_TAG"`: Kursun `userTags` ile eklediği `owner` etiketini taşıyan instance'ları süzer.
- `.clusterapi_output/`: 4.22 ve 5.0 installer'ı iş istasyonunda geçici bir `kube-apiserver` ve `etcd` başlatır, altyapıyı orada çalışan Cluster API AWS denetleyicilerine oluşturtur ve loglarını bu dizine yazar.

Komutu birkaç dakikada bir tekrarlayın. **Beklenen sıra:**

1. Önce instance yok (VPC ve ağ oluşuyor). Console'da VPC → NAT gateways sekmesinde `pending` satırları görünür.
2. Sonra `…-bootstrap-0` ve üç `…-master-N` makinesi gelir (bootstrap, control plane tipinde; `publish: External` olduğu için public subnet'te, public IP ile).
3. Bootstrap tamamlanınca `…-bootstrap-0` makinesi kaybolur.
4. Worker'lar (`…-worker-<AZ>-…`) gelir.

**Söyleyin (3. ve 4. maddede):** "Bootstrap'ı installer sildi. Worker'ları ise installer değil, cluster içindeki Machine API açıyor. Kurulum manifest'lerindeki `MachineSet`'lerden geliyorlar. LAB-17-07'de bunu kanıtlayacağız."

**3. Log satırları** (birinci pencereye dönün)

Şu satırları sırayla gösterin (örnek; metinler sürüme göre değişebilir):

| Satır | Anlamı |
|---|---|
| `Credentials loaded from the AWS config using … provider` | Installer'ın hangi kimlik kaynağını kullandığı |
| `Started local control plane with envtest` | Yerel Cluster API ortamı başladı |
| `Waiting up to 20m0s … for the Kubernetes API` | Bootstrap'taki geçici API bekleniyor |
| `Waiting up to 45m0s … for bootstrapping to complete` | Bootstrap → control plane devri bekleniyor |
| `Destroying the bootstrap resources` | Bootstrap instance'ı ve S3'teki Ignition nesnesi siliniyor |
| `Waiting up to 40m0s … for the cluster at https://api… to initialize` | Worker'lar açılıyor, Operator'lar kuruluyor |
| `Waiting up to 30m0s … to ensure each cluster operator has finished progressing` | ClusterOperator'ların kararlı hale gelmesi bekleniyor |

> **Uyarı:** Son bekleme satırını gördüğünüz anda **ekran paylaşımını durdurun.** Kurulum bitince terminal `kubeadmin` parolasını ve Console adresini yazar. Bitince ekranı temizleyin (`clear`), sonra paylaşımı açıp dördüncü adıma geçin. Log izlemek için ham `tail -f` yerine LAB-17-06 Adım 5'teki `"$REPO_DIR/scripts/m17/install-watch.sh" --dir "$INSTALL_DIR" --phases --until-done` komutunu kullanın; betik parola içeren satırları her zaman `[masked]` ile değiştirir ve hesap numarasını maskeler, ama ekran paylaşımında yine de bu kurala uyun. Kurulum `--skip-password-print` ile başlatıldığı için terminal parolayı basmaz; yarıda kalıp `wait-for install-complete` ile bitirilirse basar. Kurulumdan sonra `tmux clear-history` ile kaydırma geçmişini temizleyin. Tablodaki iletiler ve zaman aşımları LAB-17-06 Adım 5 tablosuyla aynıdır (installer kaynak kodu).

**4. Erişim doğrulama** (paylaşım yeniden açık)

```bash
date -u +"installed %Y-%m-%dT%H:%M:%SZ" | tee -a ~/ocp-install/aws-timeline.txt
chmod 600 "$INSTALL_DIR/auth/kubeconfig" "$INSTALL_DIR/auth/kubeadmin-password" "$INSTALL_DIR/.openshift_install.log"
export KUBECONFIG="$INSTALL_DIR/auth/kubeconfig"
oc whoami
oc get clusterversion
oc get nodes
oc get co | awk 'NR==1 || $3!="True" || $4!="False" || $5!="False"'
```

**Açıklama:**

- `chmod 600`: Üç sır dosyasını yalnızca sizin okuyabileceğiniz hale getirir.
- `oc get co | awk …`: Başlık satırını ve `AVAILABLE=True`, `PROGRESSING=False`, `DEGRADED=False` **olmayan** ClusterOperator'ları gösterir. Yalnızca başlık satırı kalmalıdır.

**Söyleyin:** "`kube-system/aws-creds` secret'ı şu an bu cluster'da. Mint kipinde onu okuyabilen biri AWS hesabımızda yönetici olur. Cluster-admin yetkisini dağıtmıyoruz."

**Kurulum başarısız olursa:** `notes.md` bölüm 1, "Kurulum uzarsa" altındaki adımları izleyin. Hata iletisini sınıfla dört soruyla okuyun ve aynı gün Demo D'ye geçin.

---

## Demo C — Kurulum sonrası tur (S7, ~25 dk, **ücretli**; ölçekleme **ek** ücretli)

**Amaç:** LAB-17-07'nin Ek A tablosunu sınıfla birlikte kanıtla doldurmak. Öğrenciler tabloyu önlerinde tutar; her adımdan sonra bir satır doldurulur.

**Hazırlık (paylaşım açık)**

```bash
source ~/ocp-install/aws-session.env
export KUBECONFIG="$INSTALL_DIR/auth/kubeconfig"
INFRA_ID=$(oc get infrastructure cluster -o jsonpath='{.status.infrastructureName}')
echo "$INFRA_ID"
```

**1. Makineler (LAB-17-07 Adım 1–2)**

```bash
oc get machinesets.machine.openshift.io -n openshift-machine-api
oc get machines.machine.openshift.io -n openshift-machine-api -o wide
MACHINE=$(oc get machines.machine.openshift.io -n openshift-machine-api \
  -l machine.openshift.io/cluster-api-machine-role=worker \
  -o jsonpath='{.items[0].metadata.name}')
INSTANCE_ID=$(oc get machines.machine.openshift.io "$MACHINE" -n openshift-machine-api \
  -o jsonpath='{.spec.providerID}' | awk -F/ '{print $NF}')
aws ec2 describe-instances --region "$AWS_REGION" --instance-ids "$INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].[InstanceType,Placement.AvailabilityZone,State.Name,PrivateDnsName]' \
  --output table
```

**Söyleyin:** "`providerID` cluster nesnesini bulut kaynağına bağlayan tek alandır: `aws:///<AZ>/<instance-id>`. Control plane makineleri `master-0..2`; bunlar `MachineSet`'ten değil `ControlPlaneMachineSet`'ten gelir. Bootstrap listede yok."

Ek A: "EC2 instance — worker" satırı → oluşturan **Machine API**, karşılığı `MachineSet` / `Machine` / `Node`.

**2. `providerSpec` (Adım 3)** — `MachineSet`'in `providerSpec.value` alanını `python3 -m json.tool` ile gösterin. Şu alanları işaretleyin: `instanceType`, `placement`, `ami.id`, `subnet` filtresi (`<infraID>-subnet-private-<AZ>`), `iamInstanceProfile` (`<infraID>-worker-profile`), `securityGroups`, `credentialsSecret` (`aws-cloud-credentials`). Öğrenciler Ek A'daki providerSpec kutusunu doldurur.

**3. Yük dengeleyiciler (Adım 4)**

```bash
aws elbv2 describe-load-balancers --region "$AWS_REGION" \
  --names "${INFRA_ID}-ext" "${INFRA_ID}-int" \
  --query 'LoadBalancers[].[LoadBalancerName,Type,Scheme]' --output table
oc get svc router-default -n openshift-ingress
```

**Söyleyin:** "İki NLB'yi installer açtı: `-ext` dışarıya 6443, `-int` içeriye 6443 ve 22623. 22623'ün yalnızca içte olması M16'daki kuralın bulut karşılığıdır. Router'ın `LoadBalancer` Service'i için açılan Classic LB'yi ise cluster açtı. İmhada kalan yük dengeleyiciler genellikle bu ikinci gruptandır."

**4. DNS (Adım 5)**

```bash
oc get dnsrecords.ingress.operator.openshift.io -n openshift-ingress-operator
```

**Söyleyin:** "`default-wildcard` kaydı Ingress Operator'ın `*.apps` için oluşturduğu nesnedir; Route 53'e o yazdı. `api` kaydını ise installer yazdı."

**5. S3 ve EBS (Adım 6; zaman yoksa atlayın)**

```bash
oc get configs.imageregistry.operator.openshift.io cluster -o jsonpath='{.spec.storage}{"\n"}'
oc get storageclass
```

**6. (İsteğe bağlı, onay kaydında yer alıyorsa) Ölçekleme (Adım 7)** — LAB-17-07 Adım 7.1–7.4'ü aynen uygulayın:

1. `ORIG_REPLICAS`'ı yüksek sesle okuyun ve tahtaya yazın.
2. `+1` yapın ve `-w` ile `Provisioning → Provisioned → Running` aşamalarını gösterin. Beklerken Adım 4–6'ya dönebilirsiniz.
3. Yeni makineyi `machine.openshift.io/delete-machine="true"` ile işaretleyin.
4. `ORIG_REPLICAS`'a dönün.
5. `describe-instances` ile `terminated` görün.

**Söyleyin:** "İşaret olmasaydı varsayılan silme politikası `Random`'dır; uygulamalarımızın çalıştığı eski bir worker gidebilirdi. Worker'ları sıfıra indirmiyoruz: router worker'larda çalışır ve sıfır imha değildir."

**Kapanış sorusu (Adım 8, çalıştırmadan):** "Biri `${INFRA_ID}-ext` NLB'sini Console'dan silerse ne olur? Kim yeniden oluşturur?" Yanıtı `challenge-solutions.md` LAB-17-07 bölümündedir.

---

## Demo D — İmha ve yetim taraması (S8, ~15 dk etkin + bekleme)

**Amaç:** İmhanın bir komut değil bir prosedür olduğunu göstermek. Prosedürün parçaları: kanıt, kopya, ön tarama, imha, son tarama, sayım, anahtar.

**1. Cluster'a bağlı kullanıcı kaynakları (LAB-17-08 Adım 0)**

```bash
oc get svc -A --field-selector spec.type=LoadBalancer
oc get pvc -A
```

**Söyleyin:** "Yalnızca `router-default` görmeliyiz. Kendi açtığımız `LoadBalancer` Service'leri ve PVC'leri imhadan önce siliyoruz. Onların AWS kaynaklarını installer değil cluster açtı."

**2. Kopya ve ön tarama (Adım 1–2)**

```bash
mkdir -p ~/ocp-install/aws-scan && chmod 700 ~/ocp-install/aws-scan
cp "$INSTALL_DIR/metadata.json" ~/ocp-install/aws-scan/
"$REPO_DIR/scripts/m17/aws-orphan-scan.sh" \
  --dir ~/ocp-install/aws-scan \
  --base-domain "$BASE_DOMAIN" \
  --user-tag "owner=$OWNER_TAG" | tee ~/ocp-install/aws-scan/scan-before.txt
echo "exit code: ${PIPESTATUS[0]}"
```

**Söyleyin:** "Çıkış kodu `1`, çünkü cluster hâlâ orada. Betiği önce dolu bir hesapta görüyoruz ki temiz çıktının neye benzediğini anlayalım. `metadata.json`'ı kopyaladık, çünkü başarılı bir `destroy` onu siler; tarama ise ona ihtiyaç duyar."

**3. İmha (Adım 3)** — `tmux` penceresinde:

```bash
date -u +"destroy-start %Y-%m-%dT%H:%M:%SZ" | tee -a ~/ocp-install/aws-timeline.txt
openshift-install destroy cluster --dir "$INSTALL_DIR" --log-level=info
date -u +"destroy-end %Y-%m-%dT%H:%M:%SZ" | tee -a ~/ocp-install/aws-timeline.txt
```

**Söyleyin:** "Aynı program, aynı dizin. Hata verirse aynı komutu aynı dizinle yeniden çalıştırırız." Not: Resmî belgedeki (`installation-uninstall-clouds.adoc`) "üç kereye kadar çalıştırın" notu yalnızca IBM Power Virtual Server içindir; AWS için bir sayı verilmez. Modül ve `ENV-10 (AWS IPI)` rehberi (I.2, Faz J) buna göre yazılmıştır; öğrenciler başka kaynaklarda "üç kez" görürse bu ayrımı açıklayın.

Beklemede S8'in kalanını, S9'u veya öğle arasını kullanın (`notes.md` 2. gün planı).

**4. Son tarama, sayım, anahtar (Adım 4–9)**

```bash
"$REPO_DIR/scripts/m17/aws-orphan-scan.sh" \
  --dir ~/ocp-install/aws-scan \
  --base-domain "$BASE_DOMAIN" \
  --user-tag "owner=$OWNER_TAG" | tee ~/ocp-install/aws-scan/scan-after.txt
echo "exit code: ${PIPESTATUS[0]}"
```

Ardından:

1. LAB-17-08 Adım 7'deki IAM sorgularını çalıştırın; `PREFIX20` ile de arayın.
2. Adım 8'deki `count` sorgularını çalıştırın. Hepsi `0` olmalı.
3. **En son** Adım 9'u yapın: anahtarı `Inactive` yapın. `list-access-keys` çıktısı anahtar kimliğini gösterir; bu komutu paylaşım **kapalıyken** çalıştırın. Sonra paylaşımı açın ve şunu gösterin:

```bash
aws sts get-caller-identity --query Arn --output text 2>&1 | mask
```

**Beklenen:** Kimlik doğrulama hatası (anahtar devre dışı). **Söyleyin:** "Bu hata bu oturumun başarı ölçütüdür. Yarın sabah Cost Explorer'a bakacağız: üçüncü bağımsız kanıt."

---

## Demo E — Kök nedeni salt okunur yeniden üretme (S8, ~8 dk, ücretsiz)

**Amaç:** LAB-17-09 Kart 1, 2 ve 4'ün kök nedenlerini hiçbir kaynak oluşturmadan göstermek. Demo D'den **önce** yapılmalı, çünkü D sonunda anahtar kapanır. Ya da D'den sonra anahtarı geçici olarak açıp sonunda yeniden kapatın.

```bash
"$REPO_DIR/scripts/m17/aws-preflight.sh" \
  --region "$AWS_REGION" --base-domain "$BASE_DOMAIN" \
  --compute-type m6i.xlarge --compute-replicas 40
echo "exit code: $?"
"$REPO_DIR/scripts/m17/aws-preflight.sh" \
  --region "$AWS_REGION" --base-domain "olmayan.$BASE_DOMAIN"
echo "exit code: $?"
```

**Gösterin:**

- Birinci çalıştırma: "6. Service Quotas" bölümünde vCPU satırı `FAIL`; "4. Instance types" bölümünde `vCPUs needed` hesabı.
- İkinci çalıştırma: "5. Route 53" bölümünde `FAIL  no hosted zone named …`.

**Söyleyin:** "Installer da kaynak oluşturmadan önce aynı kontrolleri yapar: kota, zone, mevcut kayıt, izin. Bu hatalar ucuzdur. Pahalı olanlar altyapı oluştuktan sonraki hatalardır, çünkü onlar imha ister."

---

## Demo F — Terraform `plan` (S10, ~10 dk, ücretsiz)

**Amaç:** "Önce önizle" alışkanlığını ve "ikinci zone" tuzağını göstermek.

1. LAB-17-11 Bölüm 2'yi (`local_file`) ekranda çalıştırın: `init`, `fmt`, `validate`, `plan -out`, `show`. `+` sembolünü ve `1 to add` satırını gösterin. `apply` yapmayın.
2. Bölüm 3'ün `main.tf`'ini gösterin ve `terraform validate` çalıştırın.
3. (İsteğe bağlı, AWS profili varken; anahtar o an etkin olmalı) `terraform plan` çalıştırın. `budget_limit` ve `alert_email` değerlerini ekranda yazmayın; repo dışındaki bir `.tfvars` dosyasından `-var-file` ile verin:

```bash
source ~/ocp-install/aws-session.env
cd ~/m17/lab-17-11/tf-aws
terraform plan -var-file="$HOME/m17-private/demo.tfvars" \
  -var "region=$AWS_REGION" -var "owner=$OWNER_TAG" -var "base_domain=$BASE_DOMAIN"
```

**Açıklama:**

- `-var-file=…`: Değişkenleri bir dosyadan okur. Dosya repo dışında durur ve yalnızca `budget_limit` ile `alert_email` satırlarını içerir. İçeriğini ekranda açmayın.
- `-var "ad=değer"`: Kalan değişkenleri komut satırından verir.

**Sınıfa sorun (plan iki `+ create` gösterirken):** "Bu zone'u dün elle oluşturmuştuk. `apply` desem ne olur?" Yanıtı dinleyin, sonra LAB-17-11'deki "İkinci bir zone" uyarısını okuyun. Doğru yol `import`'tur.

**Söyleyin:** "Terraform yalnızca kendi durum dosyasındakini bilir. Installer'ın oluşturduğu VPC'yi, NLB'leri, instance'ları buraya asla almıyoruz. Bu modülde `apply` yok; M27'de onaylı bir bütçeyle konuşacağız."

---

## Demodan sonra temizlik

- [ ] `notes.md` 7.2 imha kapanış listesi sesli okundu ve tamamlandı (yalnızca B/C/D yapıldıysa).
- [ ] Kurulum anahtarı `Inactive`. Demo E veya F için geçici olarak açtıysanız yeniden kapattınız.
- [ ] `tmux kill-session -t ocp-aws` (imha bittikten sonra).
- [ ] Terraform demo dizininde `terraform.tfstate` yok; `*.tfplan` silindi. `~/m17-private/demo.tfvars` repo dışında kaldı.
- [ ] Ekran kaydı yaptıysanız yayımlamadan önce kare kare kontrol edin: hesap kimliği, alan adı, IP adresleri, `kubeadmin` parolası, anahtar kimliği görünmemeli. Temizlenmiş kayıt `evidence/` altına yalnızca bağlantı veya maskeli çıktı olarak girer.
- [ ] Ölçülen süreleri (kurulum, bootstrap, imha, yeni worker) `field-notes.md`'ye yazın.
