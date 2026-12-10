# LAB-10-08 — Challenge: Namespace-as-a-Service v1

Bu challenge'da Blok A'da öğrendiğiniz her şeyi bir araya getirip yeni bir ekip (Team B) için uçtan uca bir "hizmet olarak namespace" (Namespace-as-a-Service, NaaS) kurarsınız: kullanıcılar ve gruplar, şablondan güvenli varsayılanlarla doğan iki proje, gruplara bağlı en az yetkili rol matrisi, ekip toplam kotası, CI için dar yetkili bir ServiceAccount ve varsayılan ağ politikası. Adım adım komut verilmez; **gereksinimler**, **ipuçları** ve **kabul kontrolü** verilir. Sonunda bir tasarım belgesi yazarsınız ve Blok A'nın **tamamını** geri alırsınız.

| | |
|---|---|
| **Modül** | M10 — OpenShift Yönetimi (Blok A) |
| **Seviye** | Seviye 2 |
| **Süre** | ~50 dk (kurulum ~30 dk, kabul kontrolü ~10 dk, belge ~10 dk; tam sıfırlama ayrıca ~10 dk + yayılım beklemeleri). Provada üç yayılım ölçüldü: G1'de `authentication` ~2,5 dk, G2'de `openshift-apiserver` 3 dk, sıfırlamada ikisi birlikte ~2,5 dk |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` |
| **Gerekli yetki** | **cluster-admin** (`kubeadmin`): kullanıcı, grup, şablon, `self-provisioner`, `ClusterResourceQuota`, proje etiketi. Proje içi işler Team B'nin kendi kullanıcılarıyla (self-servis) |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı. Cluster genelini değiştirir; paylaşımlı cluster'da "Paylaşımlı sınıf varyantı" |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu challenge kursun GCP VM'inde (OpenShift Local 5.0.0, `crc-host`, 2026-12-10) `instructor/challenge-solutions.md` bölüm 8'deki çözüm yoluyla uçtan uca prova edildi. Ön kontrol, kabul kontrolü, gerçek giriş kontrolü ve Blok A tam sıfırlamanın "Gerçek çıktı" blokları ve görüntüleri bu provadan alındı. Provada yönetici adımları `oc login -u kubeadmin` yerine `crc-admin` context'inin ayrı bir kubeconfig kopyasıyla çalıştırıldı; lab parolası `read -rs` yerine VM'de rastgele üretildi ve hiçbir yere yazdırılmadı. Kabul kontrolünün 14. maddesi (ekip kotası), prova betiğindeki bir hata yüzünden asıl akışta oluşturulamadı ve sıfırlamadan sonra ayrı bir ek provada gözlendi (aşağıda). Kabul kontrolünü tek komutla çalıştıran betik (`scripts/m10/verify-naas.sh`) henüz yazılmadı; aşağıdaki el ile kontrol listesi onun yerine geçer.

> **Uyarı:** Bu lab LAB-10-02 (HTPasswd) ve LAB-10-06'daki (şablon, `self-provisioners`) cluster ayarlarını yeniden değiştirir. Aynı yedekler ve aynı geri alma kuralları geçerlidir. Sonundaki **Blok A tam sıfırlama** bölümünü atlamayın.

## Amaç

Bu lab sonunda:

- Çok kiracılı bir proje modelini (kim, hangi rol, hangi sınır) **tasarlayabilecek** ve bir belgeyle **gerekçelendirebileceksiniz** (H10).
- Modeli kullanıcı/grup, şablon, RBAC, SA, kota ve NetworkPolicy ile **kurabilecek** ve her hücresini **kanıtlayabileceksiniz** (H3, H4, H5, H7, H8, H10).
- Bütün değişiklikleri **geri alabilecek** ve cluster'ın özgün haline döndüğünü **gösterebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** challenge
- **Dağılım:** Tasarım (kâğıtta) ~5 dk · Kimlik ~8 dk · Şablon ve self-servis ~8 dk · Rol matrisi ~8 dk · Kota ve SA ~6 dk · Kabul kontrolü ~10 dk · Belge ~5 dk

## Ön Koşullar

- [ ] LAB-10-01 … LAB-10-07 tamamlandı (en azından 02, 03, 04, 05, 06).
- [ ] LAB-10-06'nın geri alma adımı uygulandı (cluster varsayılan proje ayarlarında).
- [ ] `~/m10/backup/htpasswd`, `~/m10/backup/project-config.yaml`, `~/m10/backup/self-provisioners.yaml` duruyor.

**Ön kontrol:**

```bash
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
REPO=~/openshift/modules/M10-openshift-administration/labs/files
mkdir -p ~/m10/lab-10-08
ls -l ~/m10/backup/
oc get project.config.openshift.io cluster -o jsonpath='{.spec}{"\n"}'
oc get clusterrolebinding.rbac self-provisioners -o jsonpath='{.subjects[*].name}{"\n"}'
oc get templates -n openshift-config
oc get groups -l course=m10
oc get co authentication openshift-apiserver
cp "$REPO/lab-10-08/naas-design-template.md" ~/m10/lab-10-08/naas-design.md
```

**Açıklama:** Yedekler duruyor mu, proje yapılandırması varsayılan mı (`{}` veya ön kontroldeki LAB-10-06 değeri), `self-provisioners` yine `system:authenticated:oauth`'ı mı gösteriyor, şablon yok mu, Team A grupları ve `auditors` var mı, iki Operator kararlı mı? Son satır tasarım belgesi şablonunu çalışma klasörünüze kopyalar. Yedeklerden biri yoksa LAB-10-02 Adım 2 ve LAB-10-06 Ön kontrol'deki yedek komutlarını şimdi çalıştırın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
total 12
-rw-------. 1 kullaniciadi kullaniciadi 141 Dec 10 17:01 htpasswd
-rw-------. 1 kullaniciadi kullaniciadi 552 Dec 10 17:06 project-config.yaml
-rw-------. 1 kullaniciadi kullaniciadi 476 Dec 10 17:06 self-provisioners.yaml
{}
system:authenticated:oauth
No resources found in openshift-config namespace.
NAME           USERS
auditors       denetci
team-a-dev     ayse, zeynep
team-a-leads   can
team-a-ops     mehmet
NAME                  VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
authentication        5.0.0     True        False         False      13m
openshift-apiserver   5.0.0     True        False         False      3m30s
```

![LAB-10-08 Ön kontrol: Blok A varsayılanlarda mı?](images/LAB-10-08-adim-0.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Üç yedek dosyası, yalnızca sahibinin okuyabileceği izinlerle (`-rw-------`) duruyor.
2. **2 numaralı çerçeve** — `{}`: Proje yapılandırması varsayılanda (LAB-10-06'nın geri alması uygulanmış).
3. **3 numaralı çerçeve** — `system:authenticated:oauth`: Varsayılan `self-provisioners` bağı geri gelmiş.
4. **4 numaralı çerçeve** — İki Operator `True False False`: Değişikliğe başlamak güvenli.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 veya 4.22.14 | DOCUMENTED | Deneysel — desteklenmiyor |
| `ENV-01 (yerel)` | DOCUMENTED | Aynı |
| `ENV-00` Developer Sandbox | NOT_APPLICABLE | Kimlik sağlayıcı, şablon ve cluster kotası cluster-admin ister |

## Senaryo

Şirkete ikinci bir ürün ekibi (Team B) katılıyor. Platform ekibi olarak sizden "Team A'da elle yaptığımızı bu sefer hizmet olarak verin" isteniyor: Team B'nin lideri iki projeyi **kendisi** açabilmeli, projeler kota, sınır, denetçi erişimi ve ağ izolasyonuyla **hazır doğmalı**, kimse ihtiyacından fazla yetki taşımamalı ve her şey kanıtlanabilir olmalı. Denetim ekibi kurulumdan sonra bir tasarım belgesi ve kabul çıktısı isteyecek.

```mermaid
flowchart TB
    subgraph IdP["HTPasswd (developer)"]
      E["elif"]; B["burak"]; D["deniz"]
    end
    E --> GD["team-b-dev"]; B --> GO["team-b-ops"]; D --> GL["team-b-leads"]
    GL -->|"self-provisioner"| T["project-request şablonu"]
    T --> DEV["m10-b-dev"]; T --> PROD["m10-b-prod"]
    CRQ["ClusterResourceQuota m10-team-b<br/>(team=b)"] -.-> DEV & PROD
    SA["SA ci-deployer<br/>(m10-b-prod)"] -->|"Role deployer"| PROD
```

## Gereksinimler

### G1 — Kimlik

- Yeni kullanıcılar: `elif` (geliştirici), `burak` (operatör), `deniz` (ekip lideri). Parola LAB-10-02'deki gibi: `read -rs` ile değişkene, `htpasswd -B -i` ile dosyaya, `oc set data` ile Secret'a. Mevcut satırlar (Team A, `developer`, `kubeadmin`) korunur.
- Gruplar: `team-b-dev` (`elif`), `team-b-ops` (`burak`), `team-b-leads` (`deniz`). Var olan `auditors` grubu (`denetci`) yeniden kullanılır. Yeni gruplar `course=m10` etiketlidir.
- Üç kullanıcının her biri ayrı kubeconfig ile (`~/m10/kc/<ad>`) **gerçek girişle** en az bir kez giriş yapar.

> **İpucu:** LAB-10-02 Adım 3–7. `~/m10/work/users.htpasswd` LAB-10-02'den kalmış olmalı; yoksa Secret'tan yeniden çıkarın (Adım 2'deki `oc extract`), **asla** `htpasswd -c` kullanmayın.

### G2 — Self-servis

- LAB-10-06'nın şablonu (`$REPO/lab-10-06/project-template.yaml`) yeniden etkin.
- Proje açma yetkisi **yalnızca** `team-b-leads` grubunda (adı `m10-self-provisioners-b` olan, `course=m10` etiketli bir `ClusterRoleBinding`); varsayılan `self-provisioners` `ClusterRoleBinding`'i LAB-10-06'daki gibi boşaltılmış ve `autoupdate=false`.
- Yetkisi olmayanlara bir `projectRequestMessage` gösteriliyor.

> **İpucu:** LAB-10-06 Adım 4 ve 7. Şablonu etkinleştirmeden önce Adım 3'teki sınamayı yeniden yapmak zorunda değilsiniz (dosya değişmedi), ama `openshift-apiserver` yayılımını bekleyin.

### G3 — Projeler

- `deniz` gerçek girişle `m10-b-dev` ve `m10-b-prod` projelerini açar; ikisi de şablondan doğar (kota, LimitRange, `auditors-view`, dört NetworkPolicy).
- İki proje `team=b` etiketini taşır (namespace etiketi; kimin koyabileceğini düşünün).
- **Kişiye bağ yok:** Şablon, isteyen kullanıcıya (`deniz`) doğrudan `admin` rol bağlaması (RoleBinding) verir. İki projede bu bağı `team-b-leads` grubuna verilen `admin` bağıyla (`team-b-leads-admin`) değiştirin. Bunu `deniz`'in kendisi yapabilmeli; sırayı düşünün (önce hangisi?).

### G4 — Rol matrisi

| Persona (grup) | `m10-b-dev` | `m10-b-prod` |
|---|---|---|
| Geliştirici (`team-b-dev`) | `edit` | `view` |
| Operatör (`team-b-ops`) | `view` | `view` + özel `deployer` Role'ü |
| Ekip lideri (`team-b-leads`) | `admin` | `admin` |
| Denetçi (`auditors`) | `view` (şablondan) | `view` (şablondan) |
| CI (`m10-b-prod` içindeki SA `ci-deployer`) | — | yalnızca `deployer` |

- `deployer` Role'ü LAB-10-03'tekiyle aynı kurallara sahip ama `m10-b-prod` namespace'inde.
- Bağlar `--rolebinding-name` ile anlamlı adlar taşır; hepsi **gruplara** veya **SA'ya** verilir.
- Bağları mümkün olduğunca `deniz` (proje `admin`'i) kurar: self-servisin amacı budur. `deniz` neyi yapamaz ve neden?

> **İpucu:** LAB-10-03 Adım 3–4 (`add-role-to-group`, `--role-namespace`), LAB-10-04 Bölüm A (`-z`). `role-deployer.yaml`'daki `namespace:` satırı `m10-a-prod`'dur; ya dosyayı kopyalayıp değiştirin ya da `oc create role` kullanın.

### G5 — Sınırlar

- Ekip toplam kotası: `m10-team-b` adlı, `course=m10` etiketli, `team=b` etiketli projeleri seçen bir `ClusterResourceQuota`: en fazla **12 Pod** ve **1500m** CPU isteği (bu değerler iki projenin şablon kotalarının toplamından (20 Pod / 2 CPU) küçüktür; neden böyle olmalı?).
- `ci-deployer` için 10 dakikalık bir token üretilebiliyor ve bu token'la `m10-b-prod`'daki Deployment okunabiliyor, Secret okunamıyor. Token ekrana veya dosyaya **yazılmaz**; yalnızca kabuk değişkeninde durur.

> **İpucu:** LAB-10-05 Adım 6 (`ClusterResourceQuota`), LAB-10-04 Adım 3–4 (token ve Pod içinden/dışından çağrı). Token'ı denemek için `curl -s -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $TOKEN" --cacert ~/m10/kc/ca.crt https://api.crc.testing:6443/apis/apps/v1/namespaces/m10-b-prod/deployments` kullanabilirsiniz.

### G6 — Ağ

- `m10-b-prod`'da bir sunucu (`$REPO/lab-10-06/netpol-test.yaml`) çalışır. `m10-b-prod` içinden erişilebilir, `m10-b-dev`'den **erişilemez**, Route üzerinden erişilebilir.

### G7 — Tasarım belgesi

- `~/m10/lab-10-08/naas-design.md` doldurulur: kapsam, personalar, yetki matrisi (en az 12 satır, kanıt komutuyla), sınırlar ve gerekçeleri, onboarding/offboarding adımları, **bilinen açıklar** (zorunlu), kabul kontrolü sonucu. Belgeye parola, token, kubeconfig içeriği girmez.

## Kabul Kontrolü (el ile, 15 madde)

Kurulumu bitirince aşağıdaki kontrolleri `kubeadmin` oturumuyla sırayla çalıştırın ve sonuçları belgenin 7. bölümüne yazın. Her madde **PASS** olmalı.

```bash
AS_ELIF="--as=elif --as-group=team-b-dev --as-group=system:authenticated:oauth"
AS_BURAK="--as=burak --as-group=team-b-ops --as-group=system:authenticated:oauth"
AS_DENIZ="--as=deniz --as-group=team-b-leads --as-group=system:authenticated:oauth"
AS_DENETCI="--as=denetci --as-group=auditors --as-group=system:authenticated:oauth"
AS_CI="--as=system:serviceaccount:m10-b-prod:ci-deployer --as-group=system:serviceaccounts --as-group=system:serviceaccounts:m10-b-prod"
```

**Açıklama:** Kimliğe bürünme bayraklarını değişkenlere alır. OAuth kullanıcılarının gerçek oturumda taşıdığı `system:authenticated:oauth` sanal grubu, proje açma yetkisini doğru sınamak için eklendi. SA için kullanıcı adı `system:serviceaccount:<ns>:<ad>` biçimindedir ve SA'lar `system:serviceaccounts` ile `system:serviceaccounts:<ns>` gruplarının üyesidir.

| # | Kontrol | Komut | Beklenen |
|---|---|---|---|
| 1 | Üç kullanıcı giriş yaptı | `oc get user elif burak deniz -o name` | Üç satır |
| 2 | Grup üyelikleri | `oc get group team-b-dev team-b-ops team-b-leads -o custom-columns=NAME:.metadata.name,USERS:.users` | `[elif]`, `[burak]`, `[deniz]` |
| 3 | Yalnızca liderler proje açar | `oc auth can-i create projectrequests $AS_ELIF; oc auth can-i create projectrequests $AS_DENIZ` | `no`, `yes` |
| 4 | Projeler etiketli ve `deniz` istedi | `oc get namespace m10-b-dev m10-b-prod -o yaml \| grep -E 'requester\|team:'` | Her projede `openshift.io/requester: deniz` ve `team: b` |
| 5 | Kota ve LimitRange hazır | `oc get quota,limitrange -n m10-b-dev -o name; oc get quota,limitrange -n m10-b-prod -o name` | Her projede `naas-compute`, `naas-limits` |
| 6 | Dört NetworkPolicy | `for ns in m10-b-dev m10-b-prod; do oc get networkpolicy -n $ns -o name \| wc -l; done` | `4`, `4` |
| 7 | Kişiye bağ yok | `for ns in m10-b-dev m10-b-prod; do oc get rolebindings -n $ns -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.subjects[*].kind}{"\n"}{end}' \| grep -w User; done` | Çıktı yok |
| 8 | Geliştirici dev'de yazar | `oc auth can-i create deployments -n m10-b-dev $AS_ELIF` | `yes` |
| 9 | Geliştirici prod'da yalnızca okur | `oc auth can-i delete deployments -n m10-b-prod $AS_ELIF; oc auth can-i list pods -n m10-b-prod $AS_ELIF` | `no`, `yes` |
| 10 | Operatör prod'da günceller, silmez | `oc auth can-i patch deployments -n m10-b-prod $AS_BURAK; oc auth can-i delete deployments -n m10-b-prod $AS_BURAK` | `yes`, `no` |
| 11 | Operatör Secret okuyamaz | `oc auth can-i get secrets -n m10-b-prod $AS_BURAK` | `no` |
| 12 | Denetçi okur, yazmaz | `oc auth can-i list pods -n m10-b-dev $AS_DENETCI; oc auth can-i create deployments -n m10-b-prod $AS_DENETCI` | `yes`, `no` |
| 13 | CI dar yetkili | `oc auth can-i patch deployments -n m10-b-prod $AS_CI; oc auth can-i get secrets -n m10-b-prod $AS_CI; oc auth can-i create deployments -n m10-b-dev $AS_CI` | `yes`, `no`, `no` |
| 14 | Ekip kotası iki projeyi kapsıyor | `oc describe clusterresourcequota m10-team-b` | `Namespace Selector: ["m10-b-dev" "m10-b-prod"]` (veya eşdeğeri), `pods 12`, `requests.cpu 1500m` |
| 15 | Ağ izolasyonu | G6'daki üç `curl` sınaması | Aynı proje: Pod adı · `m10-b-dev`'den: zaman aşımı · Route: Pod adı |

> **Not:** Madde 7'de `system:image-pullers` gibi OpenShift'in otomatik bağları `Group` öznelidir; `grep -w User` onları göstermez. Şablondan gelen `admin` bağı silinmediyse burada görünür.

> **İpucu:** Matrisin tamamını LAB-10-03'teki `check-matrix.sh` ile de sınayabilirsiniz: `rbac-matrix.tsv` biçiminde bir `~/m10/lab-10-08/team-b-matrix.tsv` yazıp `bash "$REPO/lab-10-03/check-matrix.sh" ~/m10/lab-10-08/team-b-matrix.tsv` çalıştırın. Betik her satıra tek bir `--as-group` verir.

Provadaki kabul kontrolünde 1–13. maddelerin hepsi beklenen değeri verdi (PASS):

![LAB-10-08 Kabul kontrolü: madde 1–7](images/LAB-10-08-kabul-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Madde 1: Üç `User` nesnesi; her kullanıcı en az bir kez gerçek girişle girmiş.
2. **2 numaralı çerçeve** — Madde 2: `[elif]`, `[burak]`, `[deniz]`.
3. **3 numaralı çerçeve** — Madde 3: `elif` için `no` (her `can-i` önce bir `Warning` satırı ve boş satır yazar).
4. **4 numaralı çerçeve** — Madde 3: `deniz` için `yes`.
5. **5 numaralı çerçeve** — Madde 4: İki projede `openshift.io/requester: deniz` ve `team: b`.
6. **6 numaralı çerçeve** — Madde 5: Her projede `naas-compute` ve `naas-limits`.
7. **7 numaralı çerçeve** — Madde 6: `4`, `4`. Görüntünün son satırı madde 7'nin komutudur; altında **hiç çıktı yok**, yani kişiye verilmiş rol bağı kalmamış.

![LAB-10-08 Kabul kontrolü: madde 8–13](images/LAB-10-08-kabul-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Madde 8: `yes`.
2. **2 numaralı çerçeve** — Madde 9: `no`, `yes`.
3. **3 numaralı çerçeve** — Madde 10: `yes`, `no`.
4. **4 numaralı çerçeve** — Madde 11: `no`.
5. **5 numaralı çerçeve** — Madde 12: `yes`, `no`.
6. **6 numaralı çerçeve** — Madde 13: `yes`, `no`, `no`.

**Madde 14 (ek prova):** Prova betiğinde `ClusterResourceQuota`'yı oluşturan blok bir kabuk hatası yüzünden çalışmadı (labın değil, prova düzeneğinin hatası); asıl akışta madde 14 `NotFound` döndü. Kota, sıfırlamadan sonra ayrı bir ek provada `kubeadmin` ile oluşturulan ve `team=b` etiketi verilen iki boş namespace üzerinde aynı YAML ile sınandı; `m10-b-dev`'e 50m CPU isteyen tek bir Pod kondu. Ardından namespace'ler ve kota silindi.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):** (ek prova; `Annotations` satırındaki uzun `last-applied-configuration` değeri kısaltıldı):

```text
Name:           m10-team-b
Created:        11 seconds ago
Labels:         course=m10
Annotations:    kubectl.kubernetes.io/last-applied-configuration=…

Namespace Selector: ["m10-b-prod" "m10-b-dev"]
Label Selector: team=b
AnnotationSelector: map[]
Resource        Used    Hard
--------        ----    ----
pods            1       12
requests.cpu    50m     1500m
```

![LAB-10-08 Kabul kontrolü: madde 14](images/LAB-10-08-kabul-14.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Namespace Selector: ["m10-b-prod" "m10-b-dev"]`: Kota `team=b` etiketli iki projeyi seçti. Sıra sabit değildir.
2. **2 numaralı çerçeve** — `pods 1/12`, `requests.cpu 50m/1500m`: Kullanım iki projenin toplamıdır. Kotayı `oc apply` ile oluşturursanız `Annotations` satırında `last-applied-configuration` görünür; `oc create` ile oluşturursanız `<none>` olur.

Tam akışta (şablonlu projeler, `echo` + iki `client`) `Used` sütununda 3 Pod ve 150m görmeyi bekleyin; bu değer provada **gözlenmedi**.

**Madde 15:** Provada aynı projeden istek `echo-c5c69bbb6-prf6s` Pod adını döndürdü, `m10-b-dev`'den gelen istek `command terminated with exit code 28` ile zaman aşımına uğradı (`blocked`), Route üzerinden istek yine Pod adını döndürdü (PASS).

Son olarak bir gerçek giriş kontrolü yapın (kimliğe bürünme kimlik doğrulamayı sınamaz):

```bash
oc --kubeconfig="$HOME/m10/kc/elif" auth can-i create deployments -n m10-b-dev
oc --kubeconfig="$HOME/m10/kc/elif" new-project m10-b-sneaky
```

**Beklenen:** `yes`, ardından `Forbidden` ve sizin `projectRequestMessage` iletiniz.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
yes
Error from server (Forbidden): Proje acmak icin ekip liderinize basvurun (M10 NaaS).
```

![LAB-10-08 Gerçek giriş kontrolü](images/LAB-10-08-gercek-giris.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `yes`: `elif`'in gerçek token'ı `m10-b-dev`'de Deployment oluşturabilir.
2. **2 numaralı çerçeve** — `Forbidden` ve NaaS iletisi: Proje açma yetkisi yalnızca liderlerde.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `deniz` proje açamıyor | Yayılım bitmedi; `m10-self-provisioners-b` yanlış gruba bağlı; `deniz` gruba henüz eklenmedi veya grup değişikliği kube-apiserver'ın kısa token önbelleği nedeniyle birkaç saniye gecikti (bkz. not) | `oc get co openshift-apiserver`; `oc describe clusterrolebinding m10-self-provisioners-b`; `oc get group team-b-leads`; biraz bekleyip yeniden deneyin |
| `deniz` `admin` bağını sildikten sonra hiçbir şey yapamıyor | Önce kendi bağını sildi, sonra grup bağını kurmaya çalıştı | Sıra: önce `team-b-leads-admin`, sonra `admin` silinir. Kurtarma: `kubeadmin` grup bağını kurar |
| `team=b` etiketi `Forbidden` (`User "deniz" cannot patch resource "namespaces"`) | Proje `admin`'i namespace etiketini değiştiremez (provada gözlendi) | Etiketi `kubeadmin` koyar (bilinçli: kota seçicisini kiracı değiştirememeli) |
| `Error from server (ServiceUnavailable)` (`projects`, `templates`, `routes`) | G2'deki şablon/ileti değişikliği `openshift-apiserver`'ı yeniden yayıyor (provada 3 dk) | `oc get co openshift-apiserver` `True False False` olana kadar bekleyin |
| `deployer` Role'ü `deniz` ile oluşturulamıyor (`escalat…`) | Kural `deniz`'in kendi yetkilerini aşıyor (ör. yanlış `apiGroups`) | Kuralları LAB-10-03'teki dosyayla karşılaştırın; `admin` rolü bu kuralların hepsini içerir |
| `ClusterResourceQuota` projeleri seçmiyor | Projelerde `team=b` yok veya seçici yazımı farklı | `oc get namespace -l team=b` |
| Madde 13'te SA için `yes` yerine `no` | `deployer` bağı SA yerine kullanıcıya verildi; `-z` unutuldu | `oc get rolebinding -n m10-b-prod -o wide` |
| Şablon nesneleri yok | Şablon yeniden etkinleştirilmedi | LAB-10-06 Adım 4 |

> **Not:** OpenShift'te grup üyeliği her istekte `Group` nesnelerinden yeniden çözülür (oauth-apiserver token doğrulayıcısı kullanıcının gruplarını token'a gömmez, istek anında arar); bu yüzden grup değişikliği için yeniden giriş gerekmez. kube-apiserver'ın webhook token önbelleği nedeniyle değişiklik kısa bir gecikmeyle görünebilir; bu sürenin değeri doğrulanmadı. Provada gruplar girişten önce kuruldu ve `deniz`'in iki `oc new-project` komutu, `openshift-apiserver` yayılımı bittikten hemen sonra ilk denemede çalıştı; gecikme gözlenmedi. Gözleminizi `field-notes.md`'ye yazın.

## Temizlik — Blok A tam sıfırlama

Bu bölüm LAB-10-02 … LAB-10-08'in **bütün** kalıntılarını kaldırır ve cluster'ı Blok A öncesine döndürür. Blok B veya sonraki modüllere geçmeden önce uygulayın. Komutlar `--ignore-not-found` ile yazıldı; bir lab atlandıysa hata vermez.

**1) Proje yapılandırması ve self-servis:**

```bash
oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":null,"projectRequestMessage":null}}'
oc delete template project-request -n openshift-config --ignore-not-found
oc delete clusterrolebinding m10-self-provisioners m10-self-provisioners-b --ignore-not-found
oc patch clusterrolebinding.rbac self-provisioners --type=merge -p '{"subjects":[{"apiGroup":"rbac.authorization.k8s.io","kind":"Group","name":"system:authenticated:oauth"}]}'
oc patch clusterrolebinding.rbac self-provisioners -p '{"metadata":{"annotations":{"rbac.authorization.kubernetes.io/autoupdate":"true"}}}'
```

**2) Projeler ve cluster kapsamlı kurs nesneleri:**

```bash
oc get projects -o name | grep '/m10-' | xargs -r oc delete
oc delete clusterresourcequota,clusterrolebinding,clusterrole,priorityclass -l course=m10 --ignore-not-found
oc get nodes -o name | xargs -I{} oc label {} m10-zone- 2>/dev/null
```

**3) Kullanıcılar, kimlikler, gruplar ve HTPasswd:**

```bash
for u in ayse zeynep mehmet can denetci elif burak deniz; do [ -f "$HOME/m10/kc/$u" ] && oc --kubeconfig="$HOME/m10/kc/$u" logout 2>/dev/null; done
oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd="$HOME/m10/backup/htpasswd"
oc delete group -l course=m10
for u in ayse zeynep mehmet can denetci elif burak deniz; do oc delete user "$u" --ignore-not-found; oc delete identity "developer:$u" --ignore-not-found; done
```

**Açıklama:**

- 1: LAB-10-06 Adım 9 ile aynı; ek olarak Team B'nin bağı silinir.
- 2: Adı `m10-` ile başlayan **bütün** projeler silinir (`xargs -r`: liste boşsa komutu çalıştırmaz). Kurs etiketli `ClusterResourceQuota`, `ClusterRoleBinding`, `ClusterRole` ve `PriorityClass` nesneleri tek komutla gider. Son satır her node'dan `m10-zone` etiketini kaldırır. Etiket yoksa `label "m10-zone" not found.` ve `node/crc not labeled` yazar (provada böyle oldu); bu bir hata değildir.
- 3: Önce token'lar sunucuda geçersiz kılınır (`logout`), sonra Secret lab öncesi haline döner, gruplar, `User` ve `Identity` nesneleri silinir. Hiç giriş yapmamış kullanıcılar (provada `zeynep`, `mehmet`) için `--ignore-not-found` sessiz geçer.
- İsteğe bağlı güvenlik ağı: Bir kullanıcının kubeconfig dosyası kaybolduysa `logout` onun token'ını silemez. `kubeadmin` olarak şu döngü kalan OAuth erişim token'larını (`OAuthAccessToken`) siler; provada `logout`'lar token'ları zaten sildiği için her satır `No resources found` verdi:

```bash
for u in ayse zeynep mehmet can denetci elif burak deniz; do oc delete oauthaccesstokens --field-selector userName="$u"; done
```

`authentication` ve `openshift-apiserver` yayılımlarını bekleyin, sonra doğrulayın:

```bash
oc get co authentication openshift-apiserver
oc get project.config.openshift.io cluster -o jsonpath='{.spec}{"\n"}'
oc get clusterrolebinding.rbac self-provisioners -o jsonpath='{.subjects[*].name}{"  autoupdate="}{.metadata.annotations.rbac\.authorization\.kubernetes\.io/autoupdate}{"\n"}'
oc get templates -n openshift-config
oc get projects -o name | grep '/m10-' || echo "no m10 projects"
oc get clusterresourcequotas,clusterrolebindings,clusterroles,priorityclasses -l course=m10
oc get groups -l course=m10
oc get users -o name
oc get secret htpass-secret -n openshift-config -o jsonpath='{.data.htpasswd}' | base64 -d | cut -d: -f1
oc get nodes --show-labels | grep -c m10-zone
oc get clusterrolebindings -o jsonpath='{range .items[?(@.metadata.name=="system:openshift:scc:anyuid")]}{.metadata.name}{"\n"}{end}'
```

Provada 1–3. adımların çıktısı:

![LAB-10-08 Tam sıfırlama 1: proje yapılandırması](images/LAB-10-08-temizlik-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `m10-self-provisioners-b" deleted`: Team B'nin bağı silindi; LAB-10-06'nın `m10-self-provisioners` bağı zaten yoktu (`--ignore-not-found`).
2. **2 numaralı çerçeve** — İlk `self-provisioners patched`: Özne yeniden `system:authenticated:oauth`.
3. **3 numaralı çerçeve** — İkinci `self-provisioners patched`: `autoupdate` yeniden `"true"`.

![LAB-10-08 Tam sıfırlama 2: projeler ve kurs nesneleri](images/LAB-10-08-temizlik-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — İki Team B projesi silindi.
2. **2 numaralı çerçeve** — `No resources found`: Provada ekip kotası asıl akışta oluşturulamadığı için silinecek kurs nesnesi kalmamıştı. Sizde burada `clusterresourcequota… "m10-team-b" deleted` görünmelidir.
3. **3 numaralı çerçeve** — `label "m10-zone" not found.` / `node/crc not labeled`: Etiket LAB-10-07'nin temizliğinde zaten kaldırılmıştı.

![LAB-10-08 Tam sıfırlama 3: kullanıcılar ve HTPasswd](images/LAB-10-08-temizlik-3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Kubeconfig dosyası olan altı kullanıcının token'ı sunucuda geçersiz kılındı.
2. **2 numaralı çerçeve** — `secret/htpass-secret data updated`: Secret yedekteki lab öncesi haline döndü.
3. **3 numaralı çerçeve** — İsteğe bağlı token döngüsü: Kalan token yok.

Sıfırlamadaki iki yayılım (`authentication` ve `openshift-apiserver`) birlikte yürüdü ve provada 151 saniyede bitti. Ardından doğrulama:

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME                  VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE   MESSAGE
authentication        5.0.0     True        False         False      93s
openshift-apiserver   5.0.0     True        False         False      3s
{}
system:authenticated:oauth  autoupdate=true
No resources found in openshift-config namespace.
no m10 projects
No resources found
No resources found
user.user.openshift.io/developer
user.user.openshift.io/kubeadmin
kubeadmin
developer
0
```

![LAB-10-08 Tam sıfırlama: doğrulama](images/LAB-10-08-temizlik-dogrulama.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — İki Operator `True False False`.
2. **2 numaralı çerçeve** — `{}`: Proje `spec`'i yedekle aynı.
3. **3 numaralı çerçeve** — `system:authenticated:oauth  autoupdate=true`: Varsayılan `self-provisioners`.
4. **4 numaralı çerçeve** — Kullanıcılar yalnızca `developer` ve `kubeadmin`.
5. **5 numaralı çerçeve** — `0`: Node'da `m10-zone` etiketi yok. Son komutun boş çıktısı `system:openshift:scc:anyuid` bağının olmadığını gösterir.

HTPasswd Secret'ında satır sırası `kubeadmin`, `developer` olarak geldi (OpenShift Local'ın özgün sırası). Provada ayrıca Secret verisinin ve OAuth `spec`'inin SHA-256 özetleri, `self-provisioners` bağının özeti ve node'un etiket/taint listesi lab öncesi kopyalarla karşılaştırıldı: hepsi **aynı**. `developer` kullanıcısı ayrı bir kubeconfig ile girip bir test projesi açabildi; projede kota, `LimitRange` veya NetworkPolicy yoktu (yalnızca `developer`'a `admin` bağı).

Beklenen: kararlı Operator'lar; yedekle aynı proje `spec`'i; varsayılan `self-provisioners`; şablon, proje, kurs nesnesi, grup yok; kullanıcılar yalnızca `developer` ve `kubeadmin` (OpenShift Local'da yalnızca giriş yapmış olanlar listelenir); node etiketi yok; LAB-10-04'ün olası `system:openshift:scc:anyuid` `ClusterRoleBinding`'i yok (boş satır).

**4) Yerel dosyalar (en son):**

```bash
unset M10_PW TOKEN
rm -rf ~/m10/kc ~/m10/work
rm -f ~/m10/backup/htpasswd
ls -la ~/m10
```

Provada `ls -la ~/m10` yalnızca `backup` (artık yalnızca iki YAML yedeği), `lab-10-06` ve `lab-10-08` klasörlerini gösterdi.

**Açıklama:** Kubeconfig'ler (token taşır), HTPasswd çalışma dosyası ve yedeği (parola özetleri taşır) silinir. `naas-design.md` ve rapor dosyaları `~/m10/lab-10-*` altında kalır; mini projeye taşıyacaksanız oradan alın. Sır içermedikleri için tutabilirsiniz; işiniz bitince `rm -rf ~/m10` ile tamamen kaldırın.

## Paylaşımlı sınıf varyantı

Bu challenge'ın kimlik, şablon, `self-provisioner` ve `ClusterResourceQuota` kısımları cluster geneline dokunur; paylaşımlı cluster'da öğrencilere cluster-admin verilmez. Eğitmen G1, G2 ve G5'in kota kısmını ders öncesi veya ekranından kurar; öğrenciler self-servis yolunu ve proje içi tasarımı kendi kullanıcılarıyla yapar.

- **Eğitmen yapar:** Öğrenci başına üç kullanıcı ve üç grup (`elif-<no>` / `team-b<no>-dev` gibi önekli adlarla) veya öğrenciye tek "lider" kullanıcısı; şablonun etkinleştirilmesi; liderler grubuna `self-provisioner`; projeler açıldıktan sonra `team=b<no>` etiketi ve ekip başına `ClusterResourceQuota`; sınıf sonunda "Blok A tam sıfırlama".
- **Öğrenci yapar (lider kullanıcısıyla):** G3 (iki projeyi açma, `admin` bağını grup bağıyla değiştirme), G4 (rol matrisi, `deployer` Role'ü, SA ve bağı), G5'in token kısmı, G6 ve G7.
- **Kabul kontrolü:** Öğrenci kimliğe bürünemez (`--as` cluster-admin ister); 3–13. maddeleri eğitmen çalıştırır veya öğrenci kendi kullanıcılarının gerçek girişleriyle (`oc --kubeconfig … auth can-i`) sınar.
- **Sıfırlama:** Yalnızca eğitmen.

## Challenge (ek görevler)

1. **Kota profilleri:** "küçük" (mevcut) ve "orta" iki kota profili tanımlayın; `m10-b-prod`'a "orta" profili şablonu değiştirmeden nasıl uygularsınız? Kim uygulayabilir?
2. **Offboarding provası:** `elif` ekipten ayrılıyor. Onu tamamen çıkarın (grup, HTPasswd satırı, `User`, `Identity`, token) ve kabul kontrolünün 1, 2 ve 8. maddelerinin artık ne verdiğini yazın. Sonra geri ekleyin.
3. **Egress'i düşünün:** Şablondaki politikalar yalnızca giriş trafiğini sınırlar. `m10-b-dev`'deki bir Pod `m10-b-prod`'a istek atamıyor ama internete çıkabiliyor mu? Bunu belgeye "bilinen açık" olarak nasıl yazarsınız? (Çözümü M14'te.)

(Çözüm: `instructor/challenge-solutions.md` bölüm 8)

## Eğitmen Notu

- **Süre dağılımı:** Tasarım 5, kimlik 8, şablon 8, matris 8, kota/SA 6, kabul 10, belge 5 dk; tam sıfırlama ~10 dk + yayılım. Gün sonuna sıkışırsa G6 ve G7'yi ödev yapın; sıfırlama sınıfta yapılır.
- **Değerlendirme:** `instructor/rubric.md` — "LAB-10-08" bölümü. En önemli iki ölçüt: kişiye bağ yok, kanıt eksiksiz.
- **Çözüm yolu:** `instructor/challenge-solutions.md` bölüm 8 (tam komut dizisi). Öğrenciye yol dayatmayın; kabul kontrolü yalnızca sonucu denetler.
- **Vurgulanacak noktalar:** (1) Self-servis = lider kendi projelerini açar ve kendi bağlarını kurar; platform ekibi yalnızca çerçeveyi (şablon, kota, kimin açabileceği) sağlar. (2) Kota seçicisi etiketini kiracı değiştirememeli; bu yüzden etiketi cluster-admin koyar. (3) "Bilinen açıklar" bölümü bir zaaf itirafı değil, olgunluk işaretidir; M33-A denetiminin girdisidir.
- **Takılma noktaları:** `deniz`'in önce kendi `admin` bağını silmesi; `team=b` etiketini proje admin'i olarak koymaya çalışmak; SA bağında `-z` unutmak; sıfırlamada `m10-self-provisioners-b`'yi unutmak; `M10_PW` değişkeninin yeni kabukta boş olması.
- **Sınıf ortamı:** "Paylaşımlı sınıf varyantı" (sahip kararı, K-M10A-5).
- **Betikler:** `scripts/m10/verify-naas.sh` ve `scripts/m10/reset-block-a.sh` yazıldığında el ile kontrol listesi ve sıfırlama bölümü onlara işaret edecek şekilde güncellenecek.
- **Provadan:** Çözüm yolu (bölüm 8) baştan sona çalıştı; kabul maddeleri 1–13 ve 15 PASS. Madde 14 ek provada gözlendi (prova betiği hatası; lab metni değil). `deniz` `deployer` Role'ünü kendisi oluşturabildi (yetki yükseltme engeline takılmadı) ve `team=b` etiketini değiştirmeye çalışınca `Forbidden` aldı. Bekleme: G1'de `authentication` 149 sn, G2'de `openshift-apiserver` 180 sn, sıfırlamada ikisi birlikte 151 sn. Challenge 3: `m10-b-dev`'deki Pod `https://registry.k8s.io/v2/` adresinden `401` aldı, yani internete çıkabiliyor (egress açık). Sınıfta bu, "bilinen açık" maddesinin canlı kanıtıdır. Görüntüler: `instructor/images/LAB-10-08-*.png`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): kısmen geçti (ENV-01; çözüm yolu G1–G6, kabul maddeleri 1–13 ve 15, gerçek giriş kontrolü, Challenge 3, Blok A tam sıfırlama ve doğrulaması). Madde 14 (`ClusterResourceQuota`) prova betiği hatası yüzünden asıl akışta oluşmadı; aynı YAML sıfırlamadan sonra ek provada iki boş `team=b` namespace üzerinde sınandı ve beklenen çıktıyı verdi. G7 (belge), Challenge 1 ve 2 prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `oc` 5.0.0; yönetici adımları `crc-admin` context'inin ayrı kubeconfig kopyasıyla; `elif`, `burak`, `deniz` gerçek girişle (ayrı kubeconfig). 4.22.14 prova edilmedi |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları, `images/LAB-10-08-*.png` ve `../instructor/images/LAB-10-08-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | Kabul tablosunun komutları cluster'da çalıştı |
| Provada kapanan maddeler | Kabul maddelerinin beklenen değerleri (1–15); `describe clusterresourcequota` biçimi; proje `admin`'inin `deployer` Role'ünü oluşturabilmesi; proje `admin`'inin namespace etiketini değiştirememesi; sıfırlama sonrası `oc get users` listesi (`developer`, `kubeadmin`); tam sıfırlamanın yayılım süresi (151 sn) |
| Provada farklı çıkan | `describe` çıktısında `Namespace Selector` sırası ve `oc apply`'ın `last-applied-configuration` annotation'ı; sıfırlamanın node etiketi satırı sessiz değil (`label "m10-zone" not found.`); HTPasswd satır sırası `kubeadmin`, `developer`; sıfırlamaya isteğe bağlı `oauthaccesstokens` döngüsü eklendi |
| Gözlenmeli | Tam akışta ekip kotasının `Used` değeri (3 Pod / 150m beklenir); webhook token önbelleği gecikmesinin süresi (provada gecikme gözlenmedi); 4.22.14. Kaynaktan kapatıldı (2026-12-10, prova kanıtı değil): grup üyeliği her istekte yeniden çözülür, yeniden giriş gerekmez (oauth-apiserver `pkg/tokenvalidation/tokenauthenticator.go`) |

## Kaynaklar

- LAB-10-02 … LAB-10-07'nin "Kaynaklar" bölümleri (HTPasswd, RBAC, SA, SCC, kota, şablon, self-provisioning).
- Birden çok projeye kota: `openshift-docs` `enterprise-4.22` → `modules/quotas-selecting-projects.adoc` (5.0 aynı) — 2026-12-10
- Proje yöneticisinin rol verebilmesi ve yetki yükseltme engeli: `modules/rbac-overview.adoc`; Kubernetes "Privilege escalation prevention and bootstrapping" — https://kubernetes.io/docs/reference/access-authn-authz/rbac/ — 2026-12-10
- Grup üyeliğinin her istekte çözülmesi: `openshift/oauth-apiserver` `release-4.22` → `pkg/tokenvalidation/tokenauthenticator.go` — 2026-12-10
