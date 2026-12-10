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

> **Not — Prova durumu:** Bu lab henüz gerçek bir cluster'da çalıştırılmadı. Bütün çıktılar **örnektir**. SCC seçim kuralları, `add-scc-to-user`'ın oluşturduğu nesneler ve token'ın asgari ömrü belge ve kaynak koddan doğrulandı; ret iletilerinin tam metni provada kesinleşecek.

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

**Örnek çıktı:**

```text
NAME       SECRETS   AGE
builder    1         5s
default    1         5s
deployer   1         5s
NAME                       TYPE
builder-dockercfg-x7k2p    kubernetes.io/dockercfg
default-dockercfg-q2w3e    kubernetes.io/dockercfg
deployer-dockercfg-a1b2c   kubernetes.io/dockercfg
```

Secret adlarındaki rastgele ekler örnektir. OpenShift Local'da Build, DeploymentConfig ve ImageRegistry capability'leri açık olduğu için üç SA'nın ve üç `dockercfg` Secret'ının görünmesi beklenir (kaynaktan doğrulandı: `crc-org/snc` kurulum yapılandırması; prova kanıtı değil). `SECRETS` sütunundaki sayının değeri **doğrulanmalı**.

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

**Örnek çıktı:**

```text
serviceaccount/report-reader created
clusterrole.rbac.authorization.k8s.io/view added: "report-reader"
yes
no
no
```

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

**Örnek çıktı:**

```text
token length: 1003
10:52:14
system:serviceaccount:m10-sa-scc:report-reader
No resources found in m10-sa-scc namespace.
Error from server (Forbidden): secrets is forbidden: User "system:serviceaccount:m10-sa-scc:report-reader" cannot list resource "secrets" in API group "" in the namespace "m10-sa-scc"
```

#### Adım 4 — Pod içinden API'ye: iş yükünün kendi kimliği

```bash
oc apply -n "$PROJECT" -f "$FILES/api-check.yaml"
oc rollout status deployment/api-check -n "$PROJECT" --timeout=180s
oc get pod -l app=api-check -n "$PROJECT" -o jsonpath='{.items[0].spec.serviceAccountName}{"  "}{.items[0].spec.volumes[0].projected.sources[0].serviceAccountToken.expirationSeconds}{"\n"}'
```

**Açıklama:**

- `api-check.yaml`: `serviceAccountName: report-reader` olan, `agnhost` image'ını (içinde `curl` var; M04) boşta çalıştıran bir Deployment.
- Son komut Pod'un SA adını ve kubelet'in Pod'a bağladığı **projected** token birimindeki süreyi okur. Bu token Pod'a `/var/run/secrets/kubernetes.io/serviceaccount/token` yoluyla bağlanır; kubelet onu süresi dolmadan yeniler. Birim adı ve sıra **doğrulanmalı**; alan boşsa `oc get pod … -o yaml | grep -A5 serviceAccountToken` ile bakın.

**Örnek çıktı:**

```text
deployment.apps/api-check created
deployment "api-check" successfully rolled out
report-reader  3607
```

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

**Örnek çıktı:**

```text
pods: 200
secrets: 403
```

`agnhost` image'ında `sh` bulunması **doğrulanmalı**; yoksa `oc exec … -- curl …` biçiminde tek komut kullanın ve token'ı Pod içinden okumak için hata tablosuna bakın.

#### Adım 5 — `default` SA neden kullanılmaz?

```bash
oc get pod -l app=api-check -n "$PROJECT" -o jsonpath='{.items[0].spec.automountServiceAccountToken}{"\n"}'
oc get rolebindings -n "$PROJECT" -o custom-columns='NAME:.metadata.name,ROLE:.roleRef.name,SUBJECTS:.subjects[*].name'
```

**Açıklama:** `default` SA'ya verdiğiniz her yetki, projede SA belirtmeyen **bütün** Pod'lara geçer (belgedeki "Important" kutusu). Bu yüzden iş yükü başına ayrı SA açılır ve rol ona bağlanır. API'ye hiç gitmeyecek Pod'larda token bağlanmasını kapatmak için `automountServiceAccountToken: false` kullanılır (ilk satır boş çıkar: ayar yapılmamış, varsayılan bağlanır). RoleBinding listesinde `default`'a bağlı lab rolü olmamalı.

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

**Örnek çıktı:**

```text
NAME               PRIV    CAPS                   SELINUX     RUNASUSER          FSGROUP     SUPGROUP    PRIORITY     READONLYROOTFS   VOLUMES
anyuid             false   <no value>             MustRunAs   RunAsAny           RunAsAny    RunAsAny    10           false            [...]
…
restricted-v2      false   ["NET_BIND_SERVICE"]   MustRunAs   MustRunAsRange     MustRunAs   RunAsAny    <no value>   false            [...]
restricted-v3      …
runAsUser=MustRunAsRange  priority=  groups=[]
runAsUser=RunAsAny  priority=10  groups=["system:cluster-admins"]
NAME                                  ROLE                                              AGE   USERS   GROUPS                 SERVICEACCOUNTS
system:openshift:scc:restricted-v2    ClusterRole/system:openshift:scc:restricted-v2   3d            system:authenticated
1000670000/10000
pod-security.kubernetes.io/audit=restricted
pod-security.kubernetes.io/audit-version=latest
pod-security.kubernetes.io/warn=restricted
pod-security.kubernetes.io/warn-version=latest
```

Etiket değerleri ve `-o wide` sütun düzeni örnektir. `groups` alanları ve `system:openshift:scc:restricted-v2` bağı kaynaktan kapatıldı (`cluster-kube-apiserver-operator` `release-4.22`/`release-5.0` `bindata/bootkube/scc-manifests/`).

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

**Örnek çıktı:**

```text
deployment.apps/legacy-root-app created
NAME                              READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/legacy-root-app   0/1     0            0           12s
NAME                                         DESIRED   CURRENT   READY   AGE
replicaset.apps/legacy-root-app-5f7c9d8b6c   1         0         0       12s
  Warning  FailedCreate  …  replicaset-controller  Error creating: pods "legacy-root-app-5f7c9d8b6c-" is forbidden: unable to validate against any security context constraint: [provider "anyuid": Forbidden: not usable by user or serviceaccount, spec.containers[0].securityContext.runAsUser: Invalid value: 0: must be in the ranges: [1000670000, 1000679999], provider "restricted-v2": Forbidden: …]
```

İletinin tam metni örnektir; `unable to validate against any security context constraint` ifadesi ve sağlayıcı listesi biçimi provada kesinleşecek. `kubectl apply` sırasında Pod Security uyarısı (`Warning: would violate PodSecurity "restricted:latest" …`) görüp görmediğinizi not edin (**doğrulanmalı**).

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

**Örnek çıktı:**

```text
RESOURCE                     ALLOWED BY
Deployment/legacy-root-app   anyuid
RESOURCE                     ALLOWED BY
Deployment/legacy-root-app   <none>
RESOURCE                     SERVICE ACCOUNT   ALLOWED BY
```

Çıktı biçimi örnektir (**doğrulanmalı**). Birinci ve ikinci satırın farkı bu adımın dersidir: SCC seçiminde isteği yapanın SCC kümesi de dikkate alınır ve `cluster-admin` her SCC'yi kullanabilir (README 5.9; M09 5.7 notu). Yetki tasarlarken soruyu her zaman iş yükünün SA'sı adına sorun.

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

**Örnek çıktı:**

```text
serviceaccount/legacy-app created
role.rbac.authorization.k8s.io/use-scc-anyuid created
rolebinding.rbac.authorization.k8s.io/legacy-app-use-scc-anyuid created
deployment.apps/legacy-root-app serviceaccount updated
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

#### Adım 10 — Etkisi: PSA etiketleri ve "kayan" SCC

```bash
oc get namespace "$PROJECT" --show-labels | tr ',' '\n' | grep pod-security
oc get pod -l app=api-check -n "$PROJECT" -o jsonpath='{.items[0].metadata.annotations.openshift\.io/scc}{"\n"}'
```

**Açıklama:**

- PSA etiketleri: Projede artık `anyuid` kullanabilen bir SA var. Etiket eşitleyici `warn` ve `audit` etiketlerini projedeki **en ayrıcalıklı** SA'nın SCC'sine göre ayarlar; `anyuid` root'a izin verdiği için `restricted` → `baseline` görmeniz beklenir. Belgeye göre global `enforce` düzeyi `privileged`'dır ve eşitleyici yalnızca `warn`/`audit`'i değiştirir; asıl ret kararını SCC verir. Gözlediğiniz değeri not edin (**doğrulanmalı**).
- `api-check` Pod'u hâlâ `restricted-v2`'dedir: SCC Pod başına, Pod'un SA'sına göre seçilir. Ama `legacy-app` SA'sını kullanan **her** Pod artık `anyuid` alır (öncelik 10), root istemese bile. İstisna "kayar"; bu yüzden SA'yı yalnızca o iş yüküne ayırırsınız.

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

**Örnek çıktı:**

```text
serviceaccount/scc-demo created
clusterrole.rbac.authorization.k8s.io/system:openshift:scc:anyuid added: "scc-demo"
ClusterRole/system:openshift:scc:anyuid -> scc-demo
[{"apiGroups":["security.openshift.io"],"resourceNames":["anyuid"],"resources":["securitycontextconstraints"],"verbs":["use"]}]
clusterrole.rbac.authorization.k8s.io/system:openshift:scc:anyuid removed: "scc-demo"
Error from server (NotFound): rolebindings.rbac.authorization.k8s.io "system:openshift:scc:anyuid" not found
```

#### Adım 12 — Token süresi doldu mu?

Adım 3'ten bu yana **en az 11 dakika** geçtiyse:

```bash
cat ~/m10/lab-10-04/token-issued-at.txt; date -u +%H:%M:%S
oc --token="$TOKEN" get pods -n "$PROJECT"
unset TOKEN
```

**Açıklama:** Süresi dolan bound token reddedilir: kimlik doğrulama aşamasında `401 Unauthorized` (yetkilendirmeye hiç gelinmez). API sunucusu süre denetiminde kısa bir saat kayması toleransı (yaklaşık 60 saniye) uygular; bu yüzden token tam 10. dakikada değil biraz sonra reddedilir. Henüz 11 dakika dolmadıysa bekleyin veya Adım 12'yi lab sonuna bırakın. `unset TOKEN` değişkeni bellekten siler.

**Örnek çıktı:**

```text
10:52:14
11:04:40
error: You must be logged in to the server (Unauthorized)
```

Saatler örnektir. 10 dakikalık asgari süre kaynaktan kapatıldı (Kubernetes `release-1.35` TokenRequest doğrulaması); reddin tam olarak hangi saniyede geldiğini `field-notes.md`'ye yazın.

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

## Temizlik

```bash
unset TOKEN
oc delete project "$PROJECT"
oc get clusterrolebinding system:openshift:scc:anyuid -o jsonpath='{.subjects}' 2>/dev/null | grep "$PROJECT" && echo "WARNING: cluster-scoped SCC grant left for $PROJECT" || echo "no cluster-scoped SCC grant for $PROJECT"
oc get project "$PROJECT" 2>&1 | grep -E 'NotFound|Terminating'
rm -f ~/m10/lab-10-04/legacy.yaml
```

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

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Ortam | — (hedef: `ENV-01 (GCP VM)` 5.0.0 ve 4.22.14) |
| Kanıt | — (`evidence/LAB-10-04/` henüz yok) |
| Statik kontrol | Manifest'ler `apps/v1` ve `rbac.authorization.k8s.io/v1` şemasına göre yazıldı; cluster'a uygulanmadı |
| Gözlenmeli | `FailedCreate` SCC ret iletisi; PSA uyarısı; `scc-subject-review`/`scc-review` çıktı biçimi; PSA `warn`/`audit` etiketinin `baseline`'a dönmesi; `agnhost`'ta `sh`; projected token birim alanı; token reddinin tam saniyesi. Kaynaktan kapatıldı (2026-12-10): 10 dk asgari token ömrü (+ ~60 sn tolerans, "en az 11 dakika bekleyin"); `remove-scc-from-user`'ın boş bağı silmesi; `restricted-v2` `groups: []` + `system:openshift:scc:restricted-v2` CRB; `scc-subject-review`'un `-u` olmadan çağıranı değerlendirmesi; `add-scc-to-user`'ın ClusterRole + (RoleBinding / `-n` yoksa ClusterRoleBinding) üretmesi; SCC sıralaması (öncelik → kısıtlayıcılık → ad); `anyuid` önceliği 10; 4.16+ uzun ömürlü SA token Secret'ı yok |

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
