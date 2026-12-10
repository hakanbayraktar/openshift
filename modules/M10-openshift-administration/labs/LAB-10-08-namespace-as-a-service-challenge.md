# LAB-10-08 — Challenge: Namespace-as-a-Service v1

Bu challenge'da Blok A'da öğrendiğiniz her şeyi bir araya getirip yeni bir ekip (Team B) için uçtan uca bir "hizmet olarak namespace" (Namespace-as-a-Service, NaaS) kurarsınız: kullanıcılar ve gruplar, şablondan güvenli varsayılanlarla doğan iki proje, gruplara bağlı en az yetkili rol matrisi, ekip toplam kotası, CI için dar yetkili bir ServiceAccount ve varsayılan ağ politikası. Adım adım komut verilmez; **gereksinimler**, **ipuçları** ve **kabul kontrolü** verilir. Sonunda bir tasarım belgesi yazarsınız ve Blok A'nın **tamamını** geri alırsınız.

| | |
|---|---|
| **Modül** | M10 — OpenShift Yönetimi (Blok A) |
| **Seviye** | Seviye 2 |
| **Süre** | ~50 dk (kurulum ~30 dk, kabul kontrolü ~10 dk, belge ~10 dk; tam sıfırlama ayrıca ~10 dk + yayılım beklemeleri) |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` |
| **Gerekli yetki** | **cluster-admin** (`kubeadmin`): kullanıcı, grup, şablon, `self-provisioner`, `ClusterResourceQuota`, proje etiketi. Proje içi işler Team B'nin kendi kullanıcılarıyla (self-servis) |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı. Cluster genelini değiştirir; paylaşımlı cluster'da "Paylaşımlı sınıf varyantı" |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu challenge henüz gerçek bir cluster'da çalıştırılmadı. Kabul kontrolündeki beklenen değerler Blok A lablarının tasarımından türetildi; komut çıktıları **örnektir**. Kabul kontrolünü tek komutla çalıştıran betik (`scripts/m10/verify-naas.sh`) henüz yazılmadı; aşağıdaki el ile kontrol listesi onun yerine geçer.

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

**Örnek çıktı:**

```text
-rw-------. 1 <KULLANICI> <KULLANICI>  122 Dec 10 10:22 htpasswd
-rw-------. 1 <KULLANICI> <KULLANICI>  512 Dec 10 11:20 project-config.yaml
-rw-------. 1 <KULLANICI> <KULLANICI>  620 Dec 10 11:20 self-provisioners.yaml
{}
system:authenticated:oauth
No resources found in openshift-config namespace.
NAME           USERS
auditors       denetci
team-a-dev     ayse, zeynep
team-a-leads   can
team-a-ops     mehmet
NAME                  VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE
authentication        5.0.0     True        False         False      1h
openshift-apiserver   5.0.0     True        False         False      40m
```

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

**Örnek çıktı (madde 3, 7, 14):**

```text
no
yes
(madde 7: çıktı yok)
Name:           m10-team-b
Created:        5 minutes ago
Labels:         course=m10
Annotations:    <none>
Namespace Selector: ["m10-b-dev" "m10-b-prod"]
Label Selector: team=b
AnnotationSelector: map[]
Resource        Used    Hard
--------        ----    ----
pods            1       12
requests.cpu    50m     1500m
```

`describe` çıktısının biçimi örnektir (**doğrulanmalı**).

Son olarak bir gerçek giriş kontrolü yapın (kimliğe bürünme kimlik doğrulamayı sınamaz):

```bash
oc --kubeconfig="$HOME/m10/kc/elif" auth can-i create deployments -n m10-b-dev
oc --kubeconfig="$HOME/m10/kc/elif" new-project m10-b-sneaky
```

**Beklenen:** `yes`, ardından `Forbidden` ve sizin `projectRequestMessage` iletiniz.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `deniz` proje açamıyor | Yayılım bitmedi; `m10-self-provisioners-b` yanlış gruba bağlı; `deniz` gruba henüz eklenmedi veya grup değişikliği kube-apiserver'ın kısa token önbelleği nedeniyle birkaç saniye gecikti (bkz. not) | `oc get co openshift-apiserver`; `oc describe clusterrolebinding m10-self-provisioners-b`; `oc get group team-b-leads`; biraz bekleyip yeniden deneyin |
| `deniz` `admin` bağını sildikten sonra hiçbir şey yapamıyor | Önce kendi bağını sildi, sonra grup bağını kurmaya çalıştı | Sıra: önce `team-b-leads-admin`, sonra `admin` silinir. Kurtarma: `kubeadmin` grup bağını kurar |
| `team=b` etiketi `Forbidden` | Proje `admin`'i namespace etiketini değiştiremez | Etiketi `kubeadmin` koyar (bilinçli: kota seçicisini kiracı değiştirememeli) |
| `deployer` Role'ü `deniz` ile oluşturulamıyor (`escalat…`) | Kural `deniz`'in kendi yetkilerini aşıyor (ör. yanlış `apiGroups`) | Kuralları LAB-10-03'teki dosyayla karşılaştırın; `admin` rolü bu kuralların hepsini içerir |
| `ClusterResourceQuota` projeleri seçmiyor | Projelerde `team=b` yok veya seçici yazımı farklı | `oc get namespace -l team=b` |
| Madde 13'te SA için `yes` yerine `no` | `deployer` bağı SA yerine kullanıcıya verildi; `-z` unutuldu | `oc get rolebinding -n m10-b-prod -o wide` |
| Şablon nesneleri yok | Şablon yeniden etkinleştirilmedi | LAB-10-06 Adım 4 |

> **Not:** OpenShift'te grup üyeliği her istekte `Group` nesnelerinden yeniden çözülür (oauth-apiserver token doğrulayıcısı kullanıcının gruplarını token'a gömmez, istek anında arar); bu yüzden grup değişikliği için yeniden giriş gerekmez. kube-apiserver'ın webhook token önbelleği nedeniyle değişiklik kısa bir gecikmeyle görünebilir; bu sürenin değeri doğrulanmadı. Gözleminizi `field-notes.md`'ye yazın.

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
- 2: Adı `m10-` ile başlayan **bütün** projeler silinir (`xargs -r`: liste boşsa komutu çalıştırmaz). Kurs etiketli `ClusterResourceQuota`, `ClusterRoleBinding`, `ClusterRole` ve `PriorityClass` nesneleri tek komutla gider. Son satır her node'dan `m10-zone` etiketini kaldırır (yoksa sessiz geçer).
- 3: Önce token'lar sunucuda geçersiz kılınır (`logout`), sonra Secret lab öncesi haline döner, gruplar, `User` ve `Identity` nesneleri silinir.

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

**Örnek çıktı:**

```text
NAME                  VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE
authentication        5.0.0     True        False         False      30s
openshift-apiserver   5.0.0     True        False         False      45s
{}
system:authenticated:oauth  autoupdate=true
No resources found in openshift-config namespace.
no m10 projects
No resources found
No resources found
user.user.openshift.io/developer
user.user.openshift.io/kubeadmin
developer
kubeadmin
0
```

Beklenen: kararlı Operator'lar; yedekle aynı proje `spec`'i; varsayılan `self-provisioners`; şablon, proje, kurs nesnesi, grup yok; kullanıcılar yalnızca `developer` ve `kubeadmin` (OpenShift Local'da yalnızca giriş yapmış olanlar listelenir); node etiketi yok; LAB-10-04'ün olası `system:openshift:scc:anyuid` `ClusterRoleBinding`'i yok (boş satır).

**4) Yerel dosyalar (en son):**

```bash
unset M10_PW TOKEN
rm -rf ~/m10/kc ~/m10/work
rm -f ~/m10/backup/htpasswd
ls -la ~/m10
```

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

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Ortam | — (hedef: `ENV-01 (GCP VM)` 5.0.0 ve 4.22.14) |
| Kanıt | — (`evidence/LAB-10-08/` henüz yok) |
| Statik kontrol | Komutlar LAB-10-02 … LAB-10-06'daki doğrulanmış kalıplardan türetildi; kabul tablosu henüz bir cluster'da çalıştırılmadı |
| Gözlenmeli | Kabul tablosunun 15 maddesinin beklenen değerleri; `describe clusterresourcequota` biçimi; proje `admin`'inin `deployer` Role'ünü oluşturabilmesi; sıfırlama sonrası `oc get users` listesi; tam sıfırlamanın süresi; webhook token önbelleği gecikmesinin süresi. Kaynaktan kapatıldı (2026-12-10, prova kanıtı değil): grup üyeliği her istekte yeniden çözülür, yeniden giriş gerekmez (oauth-apiserver `pkg/tokenvalidation/tokenauthenticator.go`) |

## Kaynaklar

- LAB-10-02 … LAB-10-07'nin "Kaynaklar" bölümleri (HTPasswd, RBAC, SA, SCC, kota, şablon, self-provisioning).
- Birden çok projeye kota: `openshift-docs` `enterprise-4.22` → `modules/quotas-selecting-projects.adoc` (5.0 aynı) — 2026-12-10
- Proje yöneticisinin rol verebilmesi ve yetki yükseltme engeli: `modules/rbac-overview.adoc`; Kubernetes "Privilege escalation prevention and bootstrapping" — https://kubernetes.io/docs/reference/access-authn-authz/rbac/ — 2026-12-10
- Grup üyeliğinin her istekte çözülmesi: `openshift/oauth-apiserver` `release-4.22` → `pkg/tokenvalidation/tokenauthenticator.go` — 2026-12-10
