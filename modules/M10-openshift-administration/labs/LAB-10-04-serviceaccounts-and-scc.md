# LAB-10-04 — ServiceAccount, Token ve SCC

Bu labın iki bölümü vardır. **Bölüm A**'da bir iş yükü için kendi ServiceAccount'unuzu oluşturursunuz, ona yalnızca okuma yetkisi verirsiniz, kısa ömürlü bir token üretirsiniz ve bir Pod'un içinden API'ye kendi kimliğiyle gidip izinli kaynakta `200`, izinsizde `403` alırsınız. **Bölüm B**'de root olarak çalışmak isteyen bir "eski" uygulamanın neden reddedildiğini SCC açısından okursunuz, `scc-subject-review` ile hangi SCC'nin gerektiğini bulursunuz ve en dar çözümü (yalnızca o uygulamanın ServiceAccount'una, yalnızca o projede, yalnızca `anyuid`) uygularsınız. `default` ServiceAccount'a SCC **verilmez**; `privileged` SCC hiçbir adımda verilmez.

| | |
|---|---|
| **Modül** | M10 — OpenShift Yönetimi (Blok A) |
| **Seviye** | Seviye 2 |
| **Süre** | ~45 dk (token süresinin dolmasını beklemek için en az 10 dk; Bölüm B bu süreyi doldurur) |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` |
| **Gerekli yetki** | **cluster-admin** (`kubeadmin`): SCC kullanım yetkisi vermek (proje `admin`'i bile veremez), `scc-subject-review`. İş yükü adımları bir proje kullanıcısının yapabileceği adımlardır |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı. SCC adımı paylaşımlı cluster'da eğitmen tarafından yapılır (aşağıdaki "Paylaşımlı sınıf varyantı") |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu lab kursun GCP VM'inde (OpenShift Local 5.0.0, `crc-host`, 2026-12-10) prova edildi. "Gerçek çıktı" blokları ve terminal görüntüleri bu provadan alındı; token hiçbir çıktıda yoktur (yalnızca uzunluğu yazdırıldı). Provada yönetici adımları `oc login -u kubeadmin` yerine `crc-admin` context'inin ayrı bir kubeconfig kopyasıyla çalıştırıldı.

> **Uyarı — Token bir paroladır:** Bu labda ürettiğiniz token'ı yalnızca bir kabuk değişkeninde tutarsınız; ekrana yazdırmazsınız, dosyaya ve `evidence/` altına koymazsınız. Komutlar bunu gözeterek yazıldı (`echo "$TOKEN"` yok).

## Amaç

Bu lab sonunda:

- Bir iş yükü için ServiceAccount **oluşturabilecek**, ona proje içinde rol **bağlayabilecek** ve kısa ömürlü bir token **üretebileceksiniz** (H5).
- Bir Pod'un içinden API'ye ServiceAccount kimliğiyle erişimi **doğrulayabileceksiniz** (H5).
- Bir Pod'un hangi SCC ile kabul edildiğini veya neden reddedildiğini **açıklayabilecek**, `scc-subject-review` ile gereken SCC'yi **bulabileceksiniz** (H6).
- Root isteyen bir iş yükü için "image'ı düzelt / ayrı SA'ya dar SCC ver" seçeneklerini **gerekçelendirip** seçileni RBAC `use` fiiliyle **uygulayabileceksiniz** (H6).

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Bölüm A (Adım 1–5) ~18 dk · Bölüm B (Adım 6–11) ~22 dk · token süresi denetimi (Adım 12) ~5 dk

## Ön Koşullar

- [ ] Ders notunun 5.8 (ServiceAccount), 5.9 (SCC) ve 5.10 (PSA) bölümleri okundu.
- [ ] M07 bölüm 5.2 (rastgele UID, "root isteyen image") ve M09 LAB-09-05 Bilet #4 hatırlanıyor.
- [ ] LAB-10-01 tamamlandı (`jsonpath`).

**Ön kontrol:**

```bash
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
FILES=~/openshift/modules/M10-openshift-administration/labs/files/lab-10-04
ls "$FILES"
PROJECT=m10-sa-scc
mkdir -p ~/m10/lab-10-04
```

**Açıklama:** `PROJECT` bütün adımlarda kullanılır; manifest'lerdeki `namespace` alanları bu adla yazılmıştır (`role-use-anyuid.yaml`). Yeni terminal açarsanız `FILES` ve `PROJECT` satırlarını tekrarlayın.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 veya 4.22.14 | DOCUMENTED | Deneysel — desteklenmiyor |
| `ENV-01 (yerel)` | DOCUMENTED | Aynı |
| `ENV-00` Developer Sandbox | NOT_APPLICABLE (Bölüm A kısmen) | Kendi projenizde SA oluşturup `view` bağlayabilirsiniz (proje `admin`'iyseniz; **doğrulanmalı**); SCC adımları yapılamaz |

## Senaryo

İki talep var. Raporlama ekibi, kendi projesindeki Pod'ların listesini çeken küçük bir araç çalıştırmak istiyor: "API'ye erişsin ama yalnızca okusun; bir şey sızarsa zarar sınırlı olsun." Bir başka ekip de eski bir uygulamayı taşıyor: uygulama root olmadan açılmıyor ve tedarikçisi image'ı yakında düzeltmeyecek. Sizden "en dar" istisna isteniyor.

```mermaid
flowchart TD
    Q{"Root isteyen image"} -->|"önce"| F["Image'ı düzelt<br/>(M03, M07: root grubu, 8080, USER)"]
    Q -->|"düzeltilemiyorsa"| N["Ayrı SA + yalnızca o SA'ya,<br/>yalnızca o projede anyuid<br/>(RBAC use fiili)"]
    Q -.->|"ASLA"| X["default SA'ya anyuid<br/>veya privileged"]
```

## Adımlar

### Bölüm A — ServiceAccount ve token

#### Adım 1 — Proje ve varsayılan ServiceAccount'lar

```bash
oc new-project "$PROJECT"
oc label namespace "$PROJECT" course=m10
oc get serviceaccounts -n "$PROJECT"
oc get secrets -n "$PROJECT" -o custom-columns='NAME:.metadata.name,TYPE:.type'
```

**Açıklama:**

- Her projede OpenShift üç ServiceAccount oluşturur (belge: `service-accounts-default.adoc`): `default` (başka SA belirtmeyen bütün Pod'lar bunu kullanır), `builder` (build Pod'ları; `Build` capability kapalıysa oluşmaz), `deployer` (DeploymentConfig Pod'ları; `DeploymentConfig` capability kapalıysa oluşmaz). OpenShift Local'da iki capability de açıktır (`crc-org/snc` `install-config.yaml`).
- `oc get secrets`: 4.16'dan beri her SA için **uzun ömürlü API token Secret'ı oluşturulmaz**; yalnızca dahili image registry için `…-dockercfg-…` türünde image çekme Secret'ları oluşur (`ImageRegistry` capability açıksa; belge: `service-account-auto-secret-removed.adoc`). Token gerektiğinde kısa ömürlü olarak istenir (Adım 3).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Now using project "m10-sa-scc" on server "https://api.crc.testing:6443".
…
namespace/m10-sa-scc labeled
NAME       AGE
builder    0s
default    0s
deployer   0s
NAME                       TYPE
builder-dockercfg-gn2jj    kubernetes.io/dockercfg
default-dockercfg-7nrhz    kubernetes.io/dockercfg
deployer-dockercfg-7kgf6   kubernetes.io/dockercfg
```

Üç SA ve üç `dockercfg` Secret'ı provada da göründü (Build, DeploymentConfig ve ImageRegistry capability'leri açık). `oc get serviceaccounts` çıktısında 5.0.0'da **`SECRETS` sütunu yoktur**; yalnızca `NAME` ve `AGE` gelir. Eski belgelerde ve 4.x ekran görüntülerinde gördüğünüz `SECRETS` sütunu, SA'ya bağlı token Secret'larının sayısını gösteriyordu; bu Secret'lar artık otomatik oluşmadığı için sütun da kalktı. Secret adlarındaki rastgele ekler sizde farklı olur.

![LAB-10-04 Adım 1: varsayılan ServiceAccount'lar ve image çekme Secret'ları](images/LAB-10-04-adim-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `builder`, `default`, `deployer` ve yalnızca `NAME`/`AGE` sütunları: Her projede kendiliğinden oluşan üç SA.
2. **2 numaralı çerçeve** — Üç `kubernetes.io/dockercfg` Secret'ı: Dahili registry'den image çekmek için. Uzun ömürlü token Secret'ı (`kubernetes.io/service-account-token`) yok.

#### Adım 2 — Kendi ServiceAccount'unuz ve dar rolü

```bash
oc create serviceaccount report-reader -n "$PROJECT"
oc adm policy add-role-to-user view -z report-reader -n "$PROJECT" --rolebinding-name=report-reader-view
oc auth can-i list pods -n "$PROJECT" --as=system:serviceaccount:$PROJECT:report-reader
oc auth can-i list secrets -n "$PROJECT" --as=system:serviceaccount:$PROJECT:report-reader
oc auth can-i list pods -n default --as=system:serviceaccount:$PROJECT:report-reader
```

**Açıklama:**

- `oc create serviceaccount`: Proje içi bir kimlik oluşturur. SA'nın tam kullanıcı adı `system:serviceaccount:<proje>:<ad>` biçimindedir; grupları `system:serviceaccounts` ve `system:serviceaccounts:<proje>`'dir.
- `add-role-to-user view -z report-reader`: `-z` "bu projedeki ServiceAccount" demektir; belge yazım hatasını önlemek için `-z` kullanılmasını önerir (`service-accounts-granting-roles.adoc`). Rol bağlaması yalnızca bu projede geçerlidir.
- Üç `can-i`: Pod listeleme `yes`, Secret `no` (`view` Secret görmez), başka proje `no`.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
serviceaccount/report-reader created
clusterrole.rbac.authorization.k8s.io/view added: "report-reader"
yes
no
no
```

![LAB-10-04 Adım 2: report-reader ve view rolünün kapsamı](images/LAB-10-04-adim-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `view added: "report-reader"`: `-z` sayesinde ad, projedeki SA olarak çözüldü.
2. **2 numaralı çerçeve** — `yes`: Projede Pod listeleyebilir.
3. **3 ve 4 numaralı çerçeveler** — `no`, `no`: Secret göremez; başka projede hiçbir şey göremez.

> **Not — `oc policy` mi `oc adm policy` mi?** 5.0.0'da `oc policy` komutu da vardır (provada `oc policy --help` çalıştı) ve proje düzeyindeki `add-role-to-user`/`add-role-to-group` gibi alt komutları taşır. Bu kurs tutarlılık için her yerde `oc adm policy` yazar; cluster düzeyindeki komutlar (`add-cluster-role-to-*`, `add-scc-to-user`, `scc-subject-review`) yalnızca `oc adm policy` altındadır.

#### Adım 3 — Kısa ömürlü token

```bash
TOKEN=$(oc create token report-reader -n "$PROJECT" --duration=10m)
echo "token length: ${#TOKEN}"
date -u +%H:%M:%S | tee ~/m10/lab-10-04/token-issued-at.txt
oc --token="$TOKEN" whoami
oc --token="$TOKEN" get pods -n "$PROJECT"
oc --token="$TOKEN" get secrets -n "$PROJECT"
```

**Açıklama:**

- `oc create token SA --duration=10m`: TokenRequest API'siyle SA için **zamana bağlı** (time-bound) ve hedef kitleye bağlı (audience-bound) bir token ister (belge: `bound-sa-tokens-about.adoc`). Hiçbir Secret oluşmaz; token yalnızca bu komutun çıktısıdır ve `TOKEN` değişkenine alınır.
- **10 dakika asgari süredir:** API sunucusu 10 dakikadan kısa süre isteyen TokenRequest'i reddeder ("may not specify a duration less than 10 minutes"; Kubernetes `release-1.35` doğrulama kodu). Süre dolumunu Adım 12'de, Bölüm B bittikten sonra sınayacaksınız.
- `echo "token length: …"`: Token'ın kendisini değil, uzunluğunu yazar.
- `oc --token="$TOKEN" …`: Komutu kubeconfig'teki kimlik yerine bu token'la çalıştırır (sunucu adresi kubeconfig'ten gelir). `whoami` SA'nın tam adını yazar.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
token length: 1258
15:21:15
system:serviceaccount:m10-sa-scc:report-reader
No resources found in m10-sa-scc namespace.
Error from server (Forbidden): secrets is forbidden: User "system:serviceaccount:m10-sa-scc:report-reader" cannot list resource "secrets" in API group "" in the namespace "m10-sa-scc"
```

![LAB-10-04 Adım 3: kısa ömürlü token, değeri ekrana gelmeden](images/LAB-10-04-adim-3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `token length: 1258`: Token'ın kendisi değil yalnızca uzunluğu yazıldı (JWT; uzunluk ortama göre değişir).
2. **2 numaralı çerçeve** — `system:serviceaccount:m10-sa-scc:report-reader`: Token SA'nın tam kimliğini taşıyor.
3. **3 numaralı çerçeve** — `No resources found`: Okuma izinli; projede henüz Pod yok.
4. **4 numaralı çerçeve** — `secrets is forbidden`: `view` Secret göstermez.

#### Adım 4 — Pod içinden API'ye: iş yükünün kendi kimliği

```bash
oc apply -n "$PROJECT" -f "$FILES/api-check.yaml"
oc rollout status deployment/api-check -n "$PROJECT" --timeout=180s
oc get pod -l app=api-check -n "$PROJECT" -o jsonpath='{.items[0].spec.serviceAccountName}{"  "}{.items[0].spec.volumes[0].projected.sources[0].serviceAccountToken.expirationSeconds}{"\n"}'
```

**Açıklama:**

- `api-check.yaml`: `serviceAccountName: report-reader` olan, `agnhost` image'ını (içinde `curl` var; M04) boşta çalıştıran bir Deployment.
- Son komut Pod'un SA adını ve kubelet'in Pod'a bağladığı **projected** token birimindeki süreyi okur. Bu token Pod'a `/var/run/secrets/kubernetes.io/serviceaccount/token` yoluyla bağlanır; kubelet onu süresi dolmadan yeniler. Provada Pod'un tek birimi vardı (`kube-api-access-<ek>`), yani `volumes[0]` bu birimdir ve `sources[0]` token kaynağıdır. Alan boşsa `oc get pod … -o yaml | grep -A5 serviceAccountToken` ile bakın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
deployment.apps/api-check created
Waiting for deployment "api-check" rollout to finish: 0 of 1 updated replicas are available...
deployment "api-check" successfully rolled out
report-reader  3607
```

`3607` saniye, bir saatlik token artı yedi saniyelik paydır; kubelet token'ı süresi dolmadan yeniler.
Şimdi Pod'un içinden API'yi çağırın:

```bash
oc exec -n "$PROJECT" deploy/api-check -- sh -c 'SA=/var/run/secrets/kubernetes.io/serviceaccount; NS=$(cat $SA/namespace); for r in pods secrets; do printf "%s: " "$r"; curl -s -o /dev/null -w "%{http_code}\n" --cacert $SA/ca.crt -H "Authorization: Bearer $(cat $SA/token)" https://kubernetes.default.svc/api/v1/namespaces/$NS/$r; done'
```

**Açıklama:**

- Komut tek tırnak içinde olduğu için `$SA`, `$NS`, `$(cat …)` **Pod'un içinde** açılır; token sizin terminalinize gelmez.
- `$SA/namespace`, `$SA/ca.crt`, `$SA/token`: Her Pod'a bağlanan üç dosya: proje adı, API sunucusunu doğrulamak için CA, kimlik token'ı.
- `curl -s -o /dev/null -w "%{http_code}\n"`: Yanıt gövdesini atar, yalnızca HTTP kodunu yazar.
- `https://kubernetes.default.svc`: Cluster içinden API sunucusunun Service adı.
- Beklenen: `pods: 200`, `secrets: 403`. Uygulama, bir insanın değil kendi SA'sının yetkisiyle çalışıyor.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
pods: 200
secrets: 403
```

`agnhost:2.68.0` image'ında hem `sh` hem `curl` var; komut yazıldığı gibi çalıştı.

![LAB-10-04 Adım 4: Pod içinden API'ye kendi SA kimliğiyle](images/LAB-10-04-adim-4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `report-reader  3607`: Pod `report-reader` SA'sıyla çalışıyor; bağlanan token bir saatlik.
2. **2 numaralı çerçeve** — `pods: 200`, `secrets: 403`: İş yükü bir insanın değil, kendi SA'sının yetkisiyle API'ye gidiyor; izinli kaynakta `200`, izinsizde `403`.

#### Adım 5 — `default` SA neden kullanılmaz?

```bash
oc get pod -l app=api-check -n "$PROJECT" -o jsonpath='{.items[0].spec.automountServiceAccountToken}{"\n"}'
oc get rolebindings -n "$PROJECT" -o custom-columns='NAME:.metadata.name,ROLE:.roleRef.name,SUBJECTS:.subjects[*].name'
```

**Açıklama:** `default` SA'ya verdiğiniz her yetki, projede SA belirtmeyen **bütün** Pod'lara geçer (belgedeki "Important" kutusu). Bu yüzden iş yükü başına ayrı SA açılır ve rol ona bağlanır. API'ye hiç gitmeyecek Pod'larda token bağlanmasını kapatmak için `automountServiceAccountToken: false` kullanılır (ilk satır boş çıkar: ayar yapılmamış, varsayılan bağlanır). RoleBinding listesinde `default`'a bağlı lab rolü olmamalı.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text

NAME                    ROLE                   SUBJECTS
admin                   admin                  kubeadmin
report-reader-view      view                   report-reader
system:deployers        system:deployer        deployer
system:image-builders   system:image-builder   builder
system:image-pullers    system:image-puller    system:serviceaccounts:m10-sa-scc
```

![LAB-10-04 Adım 5: automount ayarı ve projedeki bağlar](images/LAB-10-04-adim-5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Boş satır: `automountServiceAccountToken` ayarlanmamış; token varsayılan olarak bağlanıyor.
2. **2 numaralı çerçeve** — `report-reader-view → report-reader`: Tek lab bağı iş yükünün kendi SA'sına. `system:` bağları projeyle gelir; `default` SA'ya hiçbir rol bağlanmadı.

### Bölüm B — Root isteyen uygulama ve SCC

#### Adım 6 — SCC'leri okuyun

```bash
oc get scc
oc get scc restricted-v2 -o jsonpath='{"runAsUser="}{.runAsUser.type}{"  priority="}{.priority}{"  groups="}{.groups}{"\n"}'
oc get scc anyuid -o jsonpath='{"runAsUser="}{.runAsUser.type}{"  priority="}{.priority}{"  groups="}{.groups}{"\n"}'
oc get clusterrolebinding system:openshift:scc:restricted-v2 -o wide
oc get namespace "$PROJECT" -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
oc get namespace "$PROJECT" --show-labels | tr ',' '\n' | grep pod-security
```

**Açıklama:**

- `oc get scc`: Varsayılan SCC'ler; `RUNASUSER` ve `PRIORITY` sütunlarına bakın (belgedeki örnek: `anyuid` `RunAsAny`, öncelik `10`; `restricted-v2` `MustRunAsRange`, öncelik yok).
- `restricted-v2`: SCC nesnesinin `groups` alanı **boştur**; erişim RBAC ile verilir: kurulumla gelen `system:openshift:scc:restricted-v2` `ClusterRoleBinding`'i, aynı adlı `ClusterRole`'ü (`use` fiili) `system:authenticated` grubuna bağlar. Bu yüzden kimliği doğrulanmış her kullanıcı ve her SA bunu kullanabilir. UID'yi projenin aralığından atar (`MustRunAsRange`), bütün Linux yeteneklerini düşürür. `restricted-v3` de aynı yolla `system:authenticated`'a açıktır.
- `anyuid`: Herhangi bir UID'ye (0 dahil) izin verir; önceliği 10'dur, yani kullanabilen biri için listenin **başına** sıralanır (README 5.9). `groups` alanında yalnızca `system:cluster-admins` vardır.
- `openshift.io/sa.scc.uid-range`: Bu projeye ayrılmış UID aralığı.
- `pod-security.kubernetes.io/…` etiketleri: Pod Security Admission etiketleri. OpenShift `warn` ve `audit` etiketlerini projedeki SA'ların SCC yetkisine göre **otomatik eşitler** (belge: `security-context-constraints-psa-synchronization.adoc`). Değerleri not edin; Adım 10'da tekrar bakacaksınız.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `VOLUMES` sütunu kısaltıldı):**

```text
NAME                              PRIV    CAPS                   SELINUX     RUNASUSER          FSGROUP     SUPGROUP    PRIORITY     READONLYROOTFS   VOLUMES
anyuid                            false   <no value>             MustRunAs   RunAsAny           RunAsAny    RunAsAny    10           false            [...]
hostaccess                        false   <no value>             MustRunAs   MustRunAsRange     MustRunAs   RunAsAny    <no value>   false            [...]
hostmount-anyuid                  false   <no value>             MustRunAs   RunAsAny           RunAsAny    RunAsAny    <no value>   false            [...]
hostmount-anyuid-v2               false   <no value>             RunAsAny    RunAsAny           RunAsAny    RunAsAny    <no value>   false            [...]
hostnetwork                       false   <no value>             MustRunAs   MustRunAsRange     MustRunAs   MustRunAs   <no value>   false            [...]
hostnetwork-v2                    false   ["NET_BIND_SERVICE"]   MustRunAs   MustRunAsRange     MustRunAs   MustRunAs   <no value>   false            [...]
hostpath-provisioner              true    <no value>             RunAsAny    RunAsAny           RunAsAny    RunAsAny    <no value>   false            ["*"]
machine-api-termination-handler   false   <no value>             MustRunAs   RunAsAny           MustRunAs   MustRunAs   <no value>   false            [...]
nested-container                  false   ["SETUID","SETGID"]    MustRunAs   MustRunAsRange     MustRunAs   MustRunAs   <no value>   false            [...]
node-exporter                     true    <no value>             RunAsAny    RunAsAny           RunAsAny    RunAsAny    <no value>   false            ["*"]
nonroot                           false   <no value>             MustRunAs   MustRunAsNonRoot   RunAsAny    RunAsAny    <no value>   false            [...]
nonroot-v2                        false   ["NET_BIND_SERVICE"]   MustRunAs   MustRunAsNonRoot   RunAsAny    RunAsAny    <no value>   false            [...]
privileged                        true    ["*"]                  RunAsAny    RunAsAny           RunAsAny    RunAsAny    <no value>   false            ["*"]
restricted                        false   <no value>             MustRunAs   MustRunAsRange     MustRunAs   RunAsAny    <no value>   false            [...]
restricted-v2                     false   ["NET_BIND_SERVICE"]   MustRunAs   MustRunAsRange     MustRunAs   RunAsAny    <no value>   false            [...]
restricted-v3                     false   ["NET_BIND_SERVICE"]   MustRunAs   MustRunAsRange     MustRunAs   MustRunAs   <no value>   false            [...]
runAsUser=MustRunAsRange  priority=null  groups=[]
runAsUser=RunAsAny  priority=10  groups=["system:cluster-admins"]
NAME                                 ROLE                                             AGE   USERS   GROUPS                 SERVICEACCOUNTS
system:openshift:scc:restricted-v2   ClusterRole/system:openshift:scc:restricted-v2   39d           system:authenticated
1001380000/10000
pod-security.kubernetes.io/audit-version=latest
pod-security.kubernetes.io/audit=restricted
pod-security.kubernetes.io/warn-version=latest
pod-security.kubernetes.io/warn=restricted
```

Provada 16 SCC listelendi. Varsayılan listeye ek olarak `hostpath-provisioner` (OpenShift Local'ın depolama sağlayıcısı) ve `node-exporter` (izleme yığını) gibi bileşenlerin getirdiği SCC'ler de görünür. `restricted-v2`'nin önceliği tanımsızdır; `jsonpath` bunu `null` yazar. `groups` alanları ve `system:openshift:scc:restricted-v2` bağı kaynakla aynı çıktı (`cluster-kube-apiserver-operator` `bindata/bootkube/scc-manifests/`).

![LAB-10-04 Adım 6: SCC listesi, restricted-v2 ve anyuid ayrıntıları](images/LAB-10-04-adim-6.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `anyuid … RunAsAny … 10`: Her UID'ye (0 dahil) izin verir; öncelik 10.
2. **2 numaralı çerçeve** — `restricted-v2 … MustRunAsRange … <no value>`: Varsayılan SCC; UID'yi projenin aralığından atar, önceliği yok.
3. **3 ve 4 numaralı çerçeveler** — `groups=[]` ve `groups=["system:cluster-admins"]`: SCC nesnesinin kendi `groups` alanı; `anyuid`'i varsayılan olarak yalnızca cluster-admin'ler kullanabilir.
4. **5 numaralı çerçeve** — `system:authenticated`: `restricted-v2`'ye erişim SCC'nin içinden değil, bu `ClusterRoleBinding`'den gelir.

#### Adım 7 — Root isteyen uygulamayı `default` SA ile dağıtın

```bash
oc apply -n "$PROJECT" -f "$FILES/legacy-root-app.yaml"
sleep 10
oc get deployment,replicaset,pod -l app=legacy-root-app -n "$PROJECT"
oc describe replicaset -l app=legacy-root-app -n "$PROJECT" | grep -A3 -E 'FailedCreate|Warning' | head -8
```

**Açıklama:**

- `legacy-root-app.yaml`: `securityContext.runAsUser: 0` ile root olarak çalışmak isteyen, `ubi-minimal` tabanlı bir Deployment. Komutu ayrıca UID'yi denetler ve root değilse çıkar (M09 LAB-09-05 Bilet #4'teki vaka).
- Pod'u **ReplicaSet denetleyicisi** oluşturur; SCC eklentisi Pod'u, Pod'un SA'sı (`default`) için izin verilen SCC'ler arasından değerlendirir. `default` yalnızca `restricted-v2`'yi (ve `system:authenticated`'a açık diğerlerini) kullanabilir; hiçbiri `runAsUser: 0`'a izin vermez → Pod **admission'da reddedilir**, hiç oluşmaz.
- Hata sizin terminalinizde değil, ReplicaSet'in event'lerindedir (`FailedCreate`; M09 5.7).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Warning: would violate PodSecurity "restricted:latest": allowPrivilegeEscalation != false (container "app" must set securityContext.allowPrivilegeEscalation=false), unrestricted capabilities (container "app" must set securityContext.capabilities.drop=["ALL"]), runAsNonRoot != true (pod or container "app" must set securityContext.runAsNonRoot=true), runAsUser=0 (container "app" must not set runAsUser=0), seccompProfile (pod or container "app" must set securityContext.seccompProfile.type to "RuntimeDefault" or "Localhost")
deployment.apps/legacy-root-app created
NAME                              READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/legacy-root-app   0/1     0            0           10s

NAME                                         DESIRED   CURRENT   READY   AGE
replicaset.apps/legacy-root-app-56f89d786b   1         0         0       10s
  ReplicaFailure   True    FailedCreate
Events:
  Type     Reason        Age                From                   Message
  ----     ------        ----               ----                   -------
  Warning  FailedCreate  5s (x11 over 11s)  replicaset-controller  Error creating: pods "legacy-root-app-56f89d786b-" is forbidden: unable to validate against any security context constraint: [provider "anyuid": Forbidden: not usable by user or serviceaccount, provider restricted-v2: .containers[0].runAsUser: Invalid value: 0: must be in the ranges: [1001380000, 1001389999], provider restricted-v3: .spec.hostUsers: Invalid value: null: Host Users must be set to false, provider restricted-v3: .containers[0].runAsUser: Invalid value: 0: must be in the ranges: [1000, 65534], provider "restricted": Forbidden: not usable by user or serviceaccount, provider "nested-container": Forbidden: not usable by user or serviceaccount, … provider "privileged": Forbidden: not usable by user or serviceaccount]
```

İletiyi okumanın yolu: SCC eklentisi her SCC'yi tek tek denedi. `"…": Forbidden: not usable by user or serviceaccount` diyenler bu SA'nın **kullanamadığı** SCC'lerdir (`anyuid` dahil). Kullanabildiği iki SCC asıl nedeni söyler: `restricted-v2` "UID 0 projenin aralığında değil" der; `restricted-v3` hem `hostUsers: false` ister hem UID'yi kullanıcı namespace'i aralığında (`1000–65534`) ister. Provada bu iki SCC tırnaksız, kullanılamayanlar tırnaklı yazıldı.

`oc apply` sırasında Pod Security uyarısı da göründü: PSA `warn` düzeyi `restricted` olduğu için Deployment'ın Pod şablonu beş noktada `restricted` profilini çiğniyor. Bu yalnızca **uyarıdır** (OpenShift'te PSA `enforce` etkin değil); Pod'u reddeden SCC'dir. `x11 over 11s`: ReplicaSet denetleyicisi Pod'u 11 saniyede 11 kez oluşturmaya çalıştı ve her seferinde reddedildi.

![LAB-10-04 Adım 7: PSA uyarısı, oluşmayan Pod ve SCC reddi](images/LAB-10-04-adim-7.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `Warning: would violate PodSecurity "restricted:latest"`: PSA'nın uyarısı; Deployment yine oluştu.
2. **2 numaralı çerçeve** — `DESIRED 1  CURRENT 0`: ReplicaSet bir Pod istiyor ama hiç oluşturamadı. Pod listesi boş, hata Pod'da değil.
3. **3 numaralı çerçeve** — `unable to validate against any security context constraint` … `provider "anyuid": Forbidden` … `provider restricted-v2:`: Ret ReplicaSet'in olayında; `default` SA `anyuid`'i kullanamıyor, kullanabildiği `restricted-v2` UID 0'a izin vermiyor.

> **Not — `runAsUser` yazmasaydı?** M07 ve M09'daki vakalarda Pod spec'i root istemez; `restricted-v2` kabul eder, projenin aralığından bir UID atar ve uygulama **çalışırken** çöker (`CrashLoopBackOff`, logda `Permission denied` veya "must run as root"). Burada `runAsUser: 0` ile isteği açıkça yazdığınız için kararı uygulama değil SCC verir. İkisi aynı kök nedenin iki belirtisidir.

#### Adım 8 — Hangi SCC gerekiyor? `scc-subject-review`

```bash
oc get deployment legacy-root-app -n "$PROJECT" -o yaml > ~/m10/lab-10-04/legacy.yaml
oc adm policy scc-subject-review -n "$PROJECT" -f ~/m10/lab-10-04/legacy.yaml
oc adm policy scc-subject-review -n "$PROJECT" -u system:serviceaccount:$PROJECT:default -f ~/m10/lab-10-04/legacy.yaml
oc adm policy scc-review -n "$PROJECT" -z default -f ~/m10/lab-10-04/legacy.yaml
```

**Açıklama:**

- `scc-subject-review -f DOSYA` (`-u`/`-z` olmadan): `oc` bir `PodSecurityPolicySelfSubjectReview` gönderir; soru **sizin adınıza** sorulur. Sunucu çağıranı (`kubeadmin`) ve şablondaki SA'yı birlikte değerlendirir. `kubeadmin` cluster-admin olduğu için `anyuid` kullanabilir; birinci satırda `ALLOWED BY` sütununda `anyuid` görürsünüz. Bu, "uygulama bu SCC'yi alır" demek **değildir**; yalnızca sizin gözünüzden yanıttır.
- `-u system:serviceaccount:PROJE:SA`: Soruyu SA'nın kimliğiyle sorar; Deployment Pod'larını SA kimliğiyle değerlendiren gerçek durum budur. `default` için `<none>` beklenir. `-g` ile grup da eklenebilir.
- `scc-subject-review -z SA` kullanmayın: `oc` bu bayrağı tam SA kimliğine çevirmez, çıplak adı gruplarsız bir kullanıcı adı olarak gönderir (`oc` `subject_review.go`); sonuç yanıltıcı olur. SA için `-u system:serviceaccount:…` yazın.
- `scc-review -z SA -f DOSYA`: Verilen SA'ların her biri için şablonu kabul edecek SCC'yi listeler. Varsayılan SA'larla ret görmek beklenir.
- Bu komutlar hiçbir şeyi değiştirmez; yetki vermeden **önce** etkiyi görmenin yoludur.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
RESOURCE                     ALLOWED BY
Deployment/legacy-root-app   anyuid
RESOURCE                     ALLOWED BY
Deployment/legacy-root-app   <none>
RESOURCE   SERVICE ACCOUNT   ALLOWED BY
```

`scc-review` yalnızca başlık satırını yazdı: `default` SA ile şablonu kabul eden SCC yok, bu yüzden satır da yok. Birinci ve ikinci satırın farkı bu adımın dersidir: SCC seçiminde isteği yapanın SCC kümesi de dikkate alınır ve `cluster-admin` her SCC'yi kullanabilir (README 5.9; M09 5.7 notu). Yetki tasarlarken soruyu her zaman iş yükünün SA'sı adına sorun.

![LAB-10-04 Adım 8: scc-subject-review'un iki yanıtı ve boş scc-review](images/LAB-10-04-adim-8.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `anyuid`: Soru `kubeadmin` adına soruldu; cluster-admin her SCC'yi kullanabildiği için yanıt iş yükü hakkında bir şey söylemiyor.
2. **2 numaralı çerçeve** — `<none>`: Aynı soru `default` SA adına; gerçek durum bu.
3. **3 numaralı çerçeve** — Yalnızca başlık: `scc-review` `default` için uygun SCC bulamadı.

#### Adım 9 — En dar çözüm: ayrı SA + RBAC `use` fiiliyle yalnızca `anyuid`

```bash
oc create serviceaccount legacy-app -n "$PROJECT"
oc apply -f "$FILES/role-use-anyuid.yaml"
oc set serviceaccount deployment/legacy-root-app legacy-app -n "$PROJECT"
oc rollout status deployment/legacy-root-app -n "$PROJECT" --timeout=180s
POD=$(oc get pod -l app=legacy-root-app -n "$PROJECT" -o jsonpath='{.items[0].metadata.name}')
oc get pod "$POD" -n "$PROJECT" -o jsonpath='{"scc="}{.metadata.annotations.openshift\.io/scc}{"  sa="}{.spec.serviceAccountName}{"\n"}'
oc logs "$POD" -n "$PROJECT"
oc adm policy scc-subject-review -n "$PROJECT" -u system:serviceaccount:$PROJECT:legacy-app -f ~/m10/lab-10-04/legacy.yaml
```

**Açıklama:**

- `legacy-app`: Yalnızca bu uygulamanın kullanacağı SA. İstisna bu kimliğe verilir; projedeki diğer Pod'lar etkilenmez.
- `role-use-anyuid.yaml`: Belgede önerilen yol (`security-context-constraints-rbac.adoc`): `security.openshift.io` grubundaki `securitycontextconstraints` kaynağı için, `resourceNames: [anyuid]` ile **tek** SCC'ye `use` fiili veren bir `Role` ve onu **yalnızca** `legacy-app` SA'sına bağlayan `RoleBinding`. Elle eşdeğeri: `oc create role use-scc-anyuid --verb=use --resource=scc --resource-name=anyuid -n "$PROJECT"`. Belgeye göre RBAC yetki yükseltmeyi engellediği için proje `admin`'i bile bu bağı **veremez**; cluster yöneticisi verir.
- `oc set serviceaccount deployment/AD SA`: Deployment'ın Pod şablonuna `serviceAccountName` yazar; yeni rollout başlar.
- Pod'un `openshift.io/scc` annotation'ı artık `anyuid`; log `running as uid=0`. Son komut aynı soruyu `legacy-app` için sorar: `ALLOWED BY anyuid`.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
serviceaccount/legacy-app created
role.rbac.authorization.k8s.io/use-scc-anyuid created
rolebinding.rbac.authorization.k8s.io/legacy-app-use-scc-anyuid created
deployment.apps/legacy-root-app serviceaccount updated
Waiting for deployment "legacy-root-app" rollout to finish: 0 of 1 updated replicas are available...
deployment "legacy-root-app" successfully rolled out
scc=anyuid  sa=legacy-app
running as uid=0
RESOURCE                     ALLOWED BY
Deployment/legacy-root-app   anyuid
```

**Doğrulama — `default` SA temiz mi?**

```bash
oc adm policy scc-subject-review -n "$PROJECT" -u system:serviceaccount:$PROJECT:default -f ~/m10/lab-10-04/legacy.yaml
oc get rolebindings -n "$PROJECT" -o jsonpath='{range .items[*]}{.metadata.name}{" -> "}{.subjects[*].name}{"\n"}{end}'
```

Beklenen: `default` için hâlâ `<none>`; `anyuid` bağının öznesi yalnızca `legacy-app`.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
RESOURCE                     ALLOWED BY
Deployment/legacy-root-app   <none>
admin -> kubeadmin
legacy-app-use-scc-anyuid -> legacy-app
report-reader-view -> report-reader
system:deployers -> deployer
system:image-builders -> builder
system:image-pullers -> system:serviceaccounts:m10-sa-scc
```

![LAB-10-04 Adım 9: legacy-app SA'sı anyuid ile çalışıyor, default temiz](images/LAB-10-04-adim-9.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `legacy-app-use-scc-anyuid created`: Tek SCC'ye `use` veren bağ yalnızca `legacy-app`'e kuruldu.
2. **2 numaralı çerçeve** — `scc=anyuid  sa=legacy-app`: Yeni Pod `anyuid` ile kabul edildi.
3. **3 numaralı çerçeve** — `running as uid=0`: Uygulamanın kendi denetimi geçti.
4. **4 numaralı çerçeve** — `default` için `<none>`: İstisna projeye yayılmadı.
5. **5 numaralı çerçeve** — `legacy-app-use-scc-anyuid -> legacy-app`: SCC bağının tek öznesi.

#### Adım 10 — Etkisi: PSA etiketleri ve "kayan" SCC

```bash
oc get namespace "$PROJECT" --show-labels | tr ',' '\n' | grep pod-security
oc get pod -l app=api-check -n "$PROJECT" -o jsonpath='{.items[0].metadata.annotations.openshift\.io/scc}{"\n"}'
```

**Açıklama:**

- PSA etiketleri: Projede artık `anyuid` kullanabilen bir SA var. Etiket eşitleyici `warn` ve `audit` etiketlerini projedeki **en ayrıcalıklı** SA'nın SCC'sine göre ayarlar; provada iki etiket de `restricted` → `baseline` oldu (Adım 9'dan ~20 saniye sonra bakıldı). Belgeye göre global `enforce` düzeyi `privileged`'dır ve eşitleyici yalnızca `warn`/`audit`'i değiştirir; asıl ret kararını SCC verir.
- `api-check` Pod'u hâlâ `restricted-v2`'dedir: SCC Pod başına, Pod'un SA'sına göre seçilir. Ama `legacy-app` SA'sını kullanan **her** Pod artık `anyuid` alır (öncelik 10), root istemese bile. İstisna "kayar"; bu yüzden SA'yı yalnızca o iş yüküne ayırırsınız.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
pod-security.kubernetes.io/audit-version=latest
pod-security.kubernetes.io/audit=baseline
pod-security.kubernetes.io/warn-version=latest
pod-security.kubernetes.io/warn=baseline
restricted-v2
```

![LAB-10-04 Adım 10: PSA etiketleri baseline'a döndü, api-check değişmedi](images/LAB-10-04-adim-10.png)

**Görüntüde neye bakmalısınız?**

1. **1 ve 2 numaralı çerçeveler** — `audit=baseline`, `warn=baseline`: Eşitleyici, `anyuid`'i kullanabilen bir SA olduğu için uyarı düzeyini gevşetti; bu projede root isteyen Pod artık uyarı üretmez.
2. **3 numaralı çerçeve** — `restricted-v2`: `report-reader` SA'sıyla çalışan `api-check` etkilenmedi.

#### Adım 11 — Alternatif yol: `oc adm policy add-scc-to-user` ne üretir?

Aynı yetkiyi tek komutla veren yol yaygındır; ne oluşturduğunu görün ve geri alın:

```bash
oc create serviceaccount scc-demo -n "$PROJECT"
oc adm policy add-scc-to-user anyuid -z scc-demo -n "$PROJECT"
oc get rolebinding system:openshift:scc:anyuid -n "$PROJECT" -o jsonpath='{.roleRef.kind}/{.roleRef.name}{" -> "}{.subjects[*].name}{"\n"}'
oc get clusterrole system:openshift:scc:anyuid -o jsonpath='{.rules}{"\n"}'
oc adm policy remove-scc-from-user anyuid -z scc-demo -n "$PROJECT"
oc get rolebinding system:openshift:scc:anyuid -n "$PROJECT" 2>&1 | tail -1
```

**Açıklama:**

- `add-scc-to-user anyuid -z scc-demo -n PROJE`: `oc` kaynak koduna göre (iki sürümde aynı) önce `system:openshift:scc:anyuid` adlı bir **ClusterRole** (yoksa) oluşturur (`use` fiili, `resourceNames: [anyuid]`), sonra aynı adla bir bağ oluşturur. `-n` açıkça verildiğinde bağ projedeki bir **RoleBinding**'tir.
- **Dikkat:** `-n` verilmezse aynı komut bir **ClusterRoleBinding** oluşturur (kaynak kodda `ExplicitNamespace` denetimi). Özne yine tek SA'dır, ama bağ cluster kapsamındadır ve denetimde gözden kaçar. Belge de doğrudan SCC'ye kullanıcı/grup atamanın cluster kapsamlı kaldığını yazar. Bu lab, RBAC dosyasıyla gelen yolu bu yüzden tercih eder: ne oluştuğu açıktır, Git'e girer, kapsamı bellidir.
- `remove-scc-from-user … -n PROJE`: Özneyi aynı bağdan çıkarır; boş kalan bağ silinir (kaynaktan kapatıldı: `oc` `modify_scc.go` kaldırmayı `modify_roles.go`'ya devreder; bağ `autoupdate: "false"` taşıyorsa silinmez).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
serviceaccount/scc-demo created
clusterrole.rbac.authorization.k8s.io/system:openshift:scc:anyuid added: "scc-demo"
ClusterRole/system:openshift:scc:anyuid -> scc-demo
[{"apiGroups":["security.openshift.io"],"resourceNames":["anyuid"],"resources":["securitycontextconstraints"],"verbs":["use"]}]
clusterrole.rbac.authorization.k8s.io/system:openshift:scc:anyuid removed: "scc-demo"
Error from server (NotFound): rolebindings.rbac.authorization.k8s.io "system:openshift:scc:anyuid" not found
```

![LAB-10-04 Adım 11: add-scc-to-user'ın oluşturduğu RoleBinding ve geri alınması](images/LAB-10-04-adim-11.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `system:openshift:scc:anyuid added: "scc-demo"`: Komut, kurulumla gelen ClusterRole'ü kullandı.
2. **2 numaralı çerçeve** — `ClusterRole/system:openshift:scc:anyuid -> scc-demo`: `-n` verildiği için bağ projede bir **RoleBinding** oldu.
3. **3 numaralı çerçeve** — `"verbs":["use"]` ve `resourceNames":["anyuid"]`: Lab dosyasındaki Role ile aynı kural.
4. **4 numaralı çerçeve** — `NotFound`: Tek özne çıkarılınca bağ silindi.

#### Adım 12 — Token süresi doldu mu?

Adım 3'ten bu yana **en az 11 dakika** geçtiyse:

```bash
cat ~/m10/lab-10-04/token-issued-at.txt; date -u +%H:%M:%S
oc --token="$TOKEN" get pods -n "$PROJECT"
unset TOKEN
```

**Açıklama:** Süresi dolan bound token reddedilir: kimlik doğrulama aşamasında `401 Unauthorized` (yetkilendirmeye hiç gelinmez). API sunucusu süre denetiminde kısa bir saat kayması toleransı (yaklaşık 60 saniye) uygular; bu yüzden token tam 10. dakikada değil biraz sonra reddedilir. Henüz 11 dakika dolmadıysa bekleyin veya Adım 12'yi lab sonuna bırakın. `unset TOKEN` değişkeni bellekten siler.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
15:21:15
15:32:24
error: You must be logged in to the server (Unauthorized)
```

Provada token'ın kabul edildiği son anı bulmak için 600. saniyeden sonra her 10 saniyede bir aynı istek gönderildi: token **659. saniyede hâlâ kabul edildi, 669. saniyede reddedildi** (yaklaşık 11 dakika). Bu, 10 dakikalık ömrün üstüne gelen yaklaşık 60 saniyelik toleransla uyumludur; "en az 11 dakika bekleyin" kuralı bu yüzdendir. Siz 10. dakikada denerseniz token'ın hâlâ çalışması bir hata değildir.

![LAB-10-04 Adım 12: süresi dolan token reddedildi](images/LAB-10-04-adim-12.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `15:21:15` ve `15:32:24`: Token'ın verildiği saat ve şimdiki saat; aradan 11 dakikadan fazla geçti.
2. **2 numaralı çerçeve** — `Unauthorized`: Süresi dolan token kimlik doğrulamada reddedildi; istek yetkilendirmeye hiç gelmedi.

## Sonuç Doğrulaması

```bash
oc exec -n "$PROJECT" deploy/api-check -- sh -c 'SA=/var/run/secrets/kubernetes.io/serviceaccount; curl -s -o /dev/null -w "%{http_code}\n" --cacert $SA/ca.crt -H "Authorization: Bearer $(cat $SA/token)" https://kubernetes.default.svc/api/v1/namespaces/$(cat $SA/namespace)/secrets'
oc get pod -l app=legacy-root-app -n "$PROJECT" -o jsonpath='{.items[0].metadata.annotations.openshift\.io/scc}{"\n"}'
oc get rolebindings -n "$PROJECT" -o jsonpath='{range .items[*]}{.metadata.name}{" -> "}{.subjects[*].name}{"\n"}{end}' | grep -w default || echo "no binding for the default SA"
oc get clusterrolebinding system:openshift:scc:anyuid -o jsonpath='{.subjects}' 2>/dev/null | grep -c "$PROJECT" || true
```

- [ ] Pod içinden `secrets` → `403` (ve Adım 4'te `pods` → `200`).
- [ ] Süresi dolan token ile `Unauthorized`.
- [ ] `legacy-root-app` Pod'u `anyuid` ile çalışıyor; `default` SA ile reddedilmişti (`FailedCreate` iletisi notlarınızda).
- [ ] `default` SA'ya hiçbir bağ yok; `system:openshift:scc:anyuid` `ClusterRoleBinding`'inde bu projeden özne yok (son satır `0` veya boş).
- [ ] `privileged` SCC hiçbir yerde verilmedi.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
403
anyuid
no binding for the default SA
0
```

![LAB-10-04 Sonuç doğrulaması](images/LAB-10-04-sonuc.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `403`: İş yükünün SA'sı `secrets`'ı okuyamıyor; yalnızca `view` var.
2. **2 numaralı çerçeve** — `anyuid`: `legacy-root-app` Pod'u yalnızca kendi SA'sına verilen SCC ile çalışıyor.
3. **3 numaralı çerçeve** — `no binding for the default SA`: `default` SA'ya hiçbir rol bağlanmadı.
4. **4 numaralı çerçeve** — `0`: Cluster kapsamlı `anyuid` bağında bu projeden özne yok.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `may not specify a duration less than 10 minutes` | `--duration` 10 dakikadan kısa | `--duration=10m` veya daha uzun |
| Pod içinden `401` | Yanlış token yolu veya `automountServiceAccountToken: false` | `oc exec … -- ls /var/run/secrets/kubernetes.io/serviceaccount` |
| Pod içinden her şeye `403` | Rol yanlış SA'ya veya yanlış projeye bağlandı | `oc get rolebinding report-reader-view -n "$PROJECT" -o yaml`; `-z` ve `-n` |
| `sh: not found` (Adım 4) | Image'da kabuk yok | Eğitmen notundaki tek komutluk `curl` alternatifi; `field-notes.md`'ye yazın |
| `anyuid` verdim, Pod hâlâ reddediliyor | SCC'yi **kullanıcıya** (veya `default`'a değil başka SA'ya) verdiniz; Pod başka bir SA ile çalışıyor | `oc get deploy legacy-root-app -o jsonpath='{.spec.template.spec.serviceAccountName}'`; `oc set serviceaccount` |
| `anyuid` verdim, eski Pod değişmedi | SCC Pod oluşturulurken seçilir | `oc rollout restart deployment/legacy-root-app -n "$PROJECT"` |
| Proje `admin`'i Role'ü uygulayamıyor (`forbidden: … attempting to grant RBAC permissions not currently held`) | RBAC yetki yükseltme engeli; `admin` SCC `use` yetkisine sahip değil | Beklenen davranış; cluster yöneticisi uygular |
| Pod `kubeadmin` ile doğrudan oluşturulunca `anyuid` aldı | İsteği yapanın SCC kümesi de sayılır; `cluster-admin` her SCC'yi kullanabilir | Doğrudan Pod denemelerini `--as=<kullanıcı>` ile yapın (M09 LAB-09-02 Adım 9) |
| `add-scc-to-user` sonrası `ClusterRoleBinding` oluştu | `-n` verilmedi | `oc adm policy remove-scc-from-user anyuid -z SA` (`-n` olmadan) ile geri alın |
| Rolü bağladıktan hemen sonra `scc-subject-review` hâlâ `<none>` diyor | RBAC yetkilendirme önbelleği birkaç saniye geride kalır (provada Challenge 2'de gözlendi; birkaç saniye sonra doğru SCC göründü) | 5–10 saniye bekleyip yeniden sorun; Pod'u hemen yeniden başlatmak yerine önce `scc-subject-review` ile doğrulayın |
| 10. dakikada token hâlâ çalışıyor | Süre denetiminde ~60 saniyelik tolerans var (provada 659. saniyede kabul, 669. saniyede ret) | 11 dakikayı doldurup yeniden deneyin |
| `oc apply` sırasında `Warning: would violate PodSecurity "restricted:latest"` | PSA `warn` düzeyi `restricted`; Pod şablonu root istiyor | Yalnızca uyarı; ret kararını SCC verir (Adım 7) |

## Temizlik

```bash
unset TOKEN
oc delete project "$PROJECT"
oc get clusterrolebinding system:openshift:scc:anyuid -o jsonpath='{.subjects}' 2>/dev/null | grep "$PROJECT" && echo "WARNING: cluster-scoped SCC grant left for $PROJECT" || echo "no cluster-scoped SCC grant for $PROJECT"
oc get project "$PROJECT" 2>&1 | grep -E 'NotFound|Terminating'
rm -f ~/m10/lab-10-04/legacy.yaml
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
project.project.openshift.io "m10-sa-scc" deleted
no cluster-scoped SCC grant for m10-sa-scc
Error from server (NotFound): namespaces "m10-sa-scc" not found
```

![LAB-10-04 Temizlik: proje silindi, cluster kapsamlı SCC bağı yok](images/LAB-10-04-temizlik.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `deleted`: Proje ve içindeki SA, Role, RoleBinding ve Deployment'lar silindi.
2. **2 numaralı çerçeve** — `no cluster-scoped SCC grant`: Adım 11 cluster kapsamında iz bırakmadı.
3. **3 numaralı çerçeve** — `NotFound`: Proje silme işlemi provada birkaç saniyede tamamlandı (`Terminating` görülmedi).

**Açıklama:**

- Proje silinince SA'lar, `Role`, `RoleBinding`'ler (SCC bağı dahil) ve Deployment'lar silinir.
- İkinci satır, Adım 11'de yanlışlıkla `-n` olmadan çalıştırılmış bir `add-scc-to-user`'ın bıraktığı **cluster kapsamlı** bağı arar. Uyarı görürseniz: `oc adm policy remove-scc-from-user anyuid -z scc-demo` (proje silindiyse `oc edit clusterrolebinding system:openshift:scc:anyuid` ile ilgili özneyi kaldırın; bağı başka özneler de kullanıyorsa **silmeyin**).
- `system:openshift:scc:anyuid` ClusterRole'ü silinmez: Kurulumla gelen varsayılan bir nesnedir (her varsayılan SCC için `system:openshift:scc:<scc>` adlı bir `ClusterRole` vardır) ve başka bağlar onu kullanıyor olabilir.

## Paylaşımlı sınıf varyantı

Paylaşımlı cluster'da öğrenciler proje `admin`'idir, cluster-admin değildir. Bölüm A'nın tamamı öğrencinin kendi projesinde yapılabilir; Bölüm B'deki SCC yetkisi ise yetki yükseltme engeli nedeniyle yalnızca cluster yöneticisi tarafından verilebilir.

- **Öğrenci yapar (kendi projesinde, kendi kullanıcısıyla):** Adım 1–5 (SA, `view` rol bağlaması, `oc create token`, Pod içinden çağrı), Adım 7 (reddi gözlemek), Adım 12.
- **Eğitmen yapar:** Adım 6'daki SCC listesini ve `scc-subject-review`'u (Adım 8) ekranından gösterir; her öğrenci projesi için `role-use-anyuid.yaml`'ı (namespace alanı değiştirilerek) uygular (Adım 9). Adım 11 yalnızca demo.
- **Öğrenci devam eder:** Eğitmen rol bağlamasını verdikten sonra `oc set serviceaccount` ve `rollout status` ile Pod'un `anyuid` aldığını kendisi doğrular.
- **Sıfırlama:** Eğitmen sınıf sonunda öğrenci projelerini siler ve `system:openshift:scc:anyuid` `ClusterRoleBinding`'inde öğrenci SA'sı kalmadığını denetler.

## Challenge

1. **Image'ı düzelt seçeneği:** `legacy-root-app`'in komutunu root gerektirmeyecek biçimde değiştirip (`id -u` denetimini kaldırarak, `runAsUser` olmadan) `default` SA ile `restricted-v2` altında çalıştırın. Gerçek bir uygulamada bunun için image'da neler değişir (M03, M07)?
2. **`nonroot-v2` yeter mi?** Uygulama root değil ama sabit bir UID (`1001`) istiyorsa hangi SCC yeterlidir? `runAsUser: 1001` yazan bir Pod şablonu için `scc-subject-review` ile kanıtlayın; SCC'yi verecek Role'ü yazın (uygulamak isteğe bağlı).
3. **Token'ı belirli bir nesneye bağlamak:** `oc create token --bound-object-kind=Pod --bound-object-name=<pod>` ile üretilen token, Pod silinince ne olur? Deneyin ve açıklayın.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Bölüm A ~18 dk, Bölüm B ~22 dk, Adım 12 ~5 dk. Token'ın 10 dakikalık asgari ömrü bir avantajdır: Bölüm B bitince süre dolmuş olur.
- **Demo D3 ile başlayın:** Root isteyen image; kötü çözüm (`default` SA'ya `anyuid`) yalnızca **sözle ve slaytla** anlatılır, uygulanmaz; iyi çözüm canlı (demo-script D3).
- **Atlanamaz:** Bölüm B (SCC). Zaman daralırsa Adım 11 demo olur, Adım 5 sözlü geçilir.
- **Vurgulanacak noktalar:** (1) RBAC "API'de ne yapabilirsiniz?" sorusunu, SCC "Pod node'da ne yapabilir?" sorusunu yanıtlar — iki ayrı eksen. (2) SCC'yi insana değil SA'ya verirsiniz; Pod SA ile çalışır. (3) `default` SA'ya asla. (4) Önce image'ı düzeltin. (5) `add-scc-to-user`'da `-n` yoksa bağ cluster kapsamlıdır.
- **Sınıfa soru:** "SCC'yi kime veririz: insana mı, ServiceAccount'a mı?" — "`anyuid` en hızlı çözüm; neden yanlış?"
- **Takılma noktaları:** Hatayı Pod'da aramak (Pod yok; ReplicaSet event'i); `kubeadmin` ile doğrudan Pod oluşturup `anyuid` görmek; `oc set serviceaccount`'u unutmak.
- **Güvenlik:** `echo "$TOKEN"` yazdırılmaz; `-v=8/9` kullanılmaz. Öğrenci token'ı ekrana döktüyse: 10 dakika içinde süresi dolar; yine de not alın.
- **Sınıf ortamı:** "Paylaşımlı sınıf varyantı" (sahip kararı, K-M10A-5).
- Model yanıtlar: `instructor/challenge-solutions.md` bölüm 4.
- **Provadan:** Bütün adımlar yazıldığı gibi çalıştı; `agnhost:2.68.0`'da `sh` ve `curl` var. Öğrencilere önceden söyleyin: (1) `oc get sa` çıktısında `SECRETS` sütunu yok (5.0.0'da yalnızca `NAME`, `AGE`); (2) `oc apply` PSA uyarısı verir ama Deployment oluşur; (3) `FailedCreate` iletisi çok uzundur, tırnaksız yazılan `restricted-v2`/`restricted-v3` satırları asıl nedeni söyler; (4) `scc-review` uygun SCC yoksa yalnızca başlık yazar; (5) rolü bağladıktan hemen sonra `scc-subject-review` birkaç saniye `<none>` diyebilir. Token 659. saniyede kabul, 669. saniyede ret edildi. Challenge 3: Pod silindikten hemen sonra token hâlâ `200` döndü, 15 saniye sonra `401` (`instructor/images/LAB-10-04-challenge-3.png`).

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): geçti (ENV-01; Adım 1–12, Sonuç Doğrulaması, Temizlik; Challenge 2 ve 3 de çalıştırıldı). ENV-00 ve Challenge 1 prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `oc` 5.0.0; yönetici adımları `crc-admin` context'inin ayrı kubeconfig kopyasıyla. 4.22.14 prova edilmedi |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-10-04-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | Manifest'ler `apps/v1` ve `rbac.authorization.k8s.io/v1` şemasına göre yazıldı ve provada hatasız uygulandı |
| Provada kapanan maddeler | `FailedCreate` SCC ret iletisinin tam biçimi; PSA uyarısı (`restricted:latest`, beş ihlal); `scc-subject-review` (çağıran adına `anyuid`, `default` SA adına `<none>`) ve `scc-review` (yalnızca başlık) biçimi; PSA `warn`/`audit` → `baseline`; `agnhost`'ta `sh` ve `curl`; projected token birimi `kube-api-access-…`, `expirationSeconds: 3607`; token reddi 659–669. saniye arasında; `add-scc-to-user … -n` RoleBinding üretti, `remove-scc-from-user` boş bağı sildi; Pod'a bağlı token Pod silindikten hemen sonra hâlâ `200`, 15 saniye sonra `401` |
| Provada farklı çıkan | `oc get sa` çıktısında `SECRETS` sütunu yok; varsayılan SCC sayısı 16; rol bağlandıktan hemen sonra `scc-subject-review` bir kez `<none>` döndü (RBAC önbelleği), birkaç saniye sonra `nonroot-v2` |
| Gözlenmeli | 4.22.14. Kaynaktan kapatıldı (2026-12-10): 10 dk asgari token ömrü (+ ~60 sn tolerans, "en az 11 dakika bekleyin"); `remove-scc-from-user`'ın boş bağı silmesi; `restricted-v2` `groups: []` + `system:openshift:scc:restricted-v2` CRB; `scc-subject-review`'un `-u` olmadan çağıranı değerlendirmesi; `add-scc-to-user`'ın ClusterRole + (RoleBinding / `-n` yoksa ClusterRoleBinding) üretmesi; SCC sıralaması (öncelik → kısıtlayıcılık → ad); `anyuid` önceliği 10; 4.16+ uzun ömürlü SA token Secret'ı yok |

## Kaynaklar

- Varsayılan ServiceAccount'lar: `openshift-docs` `enterprise-4.22` → `modules/service-accounts-default.adoc` (5.0 aynı) — 2026-12-10
- Otomatik token Secret'larının kaldırılması (4.16+): `modules/service-account-auto-secret-removed.adoc` — 2026-12-10
- SA'ya rol verme (`-z`): `modules/service-accounts-granting-roles.adoc` — 2026-12-10
- Bound SA token: `modules/bound-sa-tokens-about.adoc` — 2026-12-10
- TokenRequest asgari süre: `kubernetes/kubernetes` `release-1.35` → `pkg/apis/authentication/validation/validation.go` (`MinTokenAgeSec`) — 2026-12-10
- SCC tablosu, öncelik ve sıralama: `modules/security-context-constraints-about.adoc` — 2026-12-10
- SCC'ye RBAC ile erişim: `modules/security-context-constraints-rbac.adoc` — 2026-12-10
- SCC komut başvurusu: `modules/security-context-constraints-command-reference.adoc` — 2026-12-10
- PSA ve etiket eşitleme: `modules/security-context-constraints-psa-about.adoc`, `modules/security-context-constraints-psa-synchronization.adoc` — 2026-12-10
- `add-scc-to-user` uygulaması: `openshift/oc` `release-4.22` → `pkg/cli/admin/policy/modify_scc.go` (`release-5.0` aynı) — 2026-12-10
- `scc-subject-review`, `scc-review` örnekleri: `pkg/cli/admin/policy/subject_review.go`, `review.go` — 2026-12-10
