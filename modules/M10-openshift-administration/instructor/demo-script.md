# M10 — Demo Senaryosu (Blok A)

Bu dosya Blok A'nın dört eğitmen demosunu (D1–D4) adım adım verir: ne yazılır, ekranda ne beklenir, ne söylenir. Demolar eğitmenin kendi OpenShift Local instance'ında, `kubeadmin` oturumuyla yapılır. Çıktılar **örnektir** (henüz prova yapılmadı); provadan sonra `evidence/` altındaki gerçek çıktılarla karşılaştırın.

> **Uyarı — Paylaşılan ekran:** Demo boyunca `oc whoami -t`, `crc console --credentials`, `cat` ile HTPasswd dosyası, `oc config view --raw` ve `-v=8` çalıştırmayın. Terminal geçmişinde parola veya token kalmadığından emin olun.

## Demodan önce (ders başlamadan)

```bash
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
oc get co --no-headers | awk '$3!="True" || $5!="False"'
DEMO=~/openshift/modules/M10-openshift-administration/labs/files
oc get project.config.openshift.io cluster -o jsonpath='{.spec}{"\n"}'
oc get clusterrolebinding.rbac self-provisioners -o jsonpath='{.subjects[*].name}{"\n"}'
```

**Beklenen:** İlk `awk` çıktı vermez (bütün Operator'lar sağlıklı). Proje yapılandırması varsayılan (`{}`), `self-provisioners` → `system:authenticated:oauth`. D4 için LAB-10-06'nın şablonunu **ders öncesinde** yükleyip etkinleştirmek, `openshift-apiserver` yayılımını sınıfta beklememeyi sağlar (aşağıda D4 "Hazırlık").

Terminal yazı tipini büyütün; uzun `custom-columns` satırlarını önceden bir not dosyasına koyup kopyalayın.

## D1 — Tek satırda rapor (S1, ~5 dk)

**Amaç:** Yöneticinin iki temel aracı: çıktıyı biçimlendirmek ve başkasının gözünden bakmak.

```bash
oc get pods -A -o custom-columns='NS:.metadata.namespace,POD:.metadata.name,SCC:.metadata.annotations.openshift\.io/scc' --sort-by=.metadata.namespace | head -15
oc get pods -A -o jsonpath='{range .items[*]}{.metadata.annotations.openshift\.io/scc}{"\n"}{end}' | sort | uniq -c | sort -rn
oc get nodes --as=developer
oc auth can-i list nodes --as=developer
```

**Örnek çıktı** (sayılar LAB-10-01 provasındaki OpenShift Local 5.0.0 dağılımıdır: 40 `restricted-v2`, 21 annotation'sız, 7 `privileged`; sizin cluster'ınızda farklı olabilir):

```text
NS                                 POD                                      SCC
openshift-apiserver                apiserver-6c8d9f7b5-abcde                privileged
openshift-console                  console-7d9f8b6c5-fghij                  restricted-v2
…
     40 restricted-v2
     21 
      7 privileged
      …
Error from server (Forbidden): nodes is forbidden: User "developer" cannot list resource "nodes" in API group "" at the cluster scope
no
```

**Söylenecekler:**

- "Bu cluster'da 70 civarı Pod var; hangisinin hangi ayrıcalıkla çalıştığını tek satırda gördük. Platform Pod'larının bir kısmı `privileged` veya host erişimli SCC ile çalışır; çoğu ise sizin uygulamalarınız gibi `restricted-v2` ile. Boş satır (annotation'ı olmayan Pod'lar) run-level namespace'lerinden gelir: oradaki Pod'lar SCC kabulünden geçmez."
- "`--as=developer`: Aynı soruyu başkası adına sordum. 403 iletisini okuyalım: kim (`developer`), ne (`list`), hangi kaynak (`nodes`), hangi kapsam (cluster)."
- **Soru:** "`--as` ile 'yes' aldım; kullanıcı gerçekten giriş yapıp bunu yapabilir mi?" (Yanıt: Yetkilendirme evet, ama parola/kimlik sağlayıcı sorunu varsa giremez; bürünme kimlik doğrulamayı sınamaz.)

## D2 — Aynı rol, iki bağ (S3, ~8 dk)

**Amaç:** Yetkinin kapsamını rolün kendisi değil rol bağlaması (RoleBinding; kısaca "bağ") belirler. "Hangisi en az yetki?"

```bash
oc new-project m10-demo-d2
oc adm policy add-role-to-user view demo-auditor -n m10-demo-d2 --rolebinding-name=demo-view
oc auth can-i list pods -n m10-demo-d2 --as=demo-auditor
oc auth can-i list pods -n openshift-console --as=demo-auditor
oc auth can-i list pods -A --as=demo-auditor
oc adm policy add-cluster-role-to-user view demo-auditor --rolebinding-name=demo-view-everywhere
oc auth can-i list pods -n openshift-console --as=demo-auditor
oc auth can-i list pods -A --as=demo-auditor
oc auth can-i list secrets -n openshift-console --as=demo-auditor
oc adm policy remove-cluster-role-from-user view demo-auditor
oc get clusterrolebinding demo-view-everywhere
```

**Örnek çıktı:**

```text
Now using project "m10-demo-d2" on server "https://api.crc.testing:6443".
clusterrole.rbac.authorization.k8s.io/view added: "demo-auditor"
yes
no
no
clusterrole.rbac.authorization.k8s.io/view added: "demo-auditor"
yes
yes
no
clusterrole.rbac.authorization.k8s.io/view removed: "demo-auditor"
Error from server (NotFound): clusterrolebindings.rbac.authorization.k8s.io "demo-view-everywhere" not found
```

**Söylenecekler:**

- "`demo-auditor` diye bir kullanıcı yok; RBAC bunu umursamaz. Bağlar ada göre çalışır." (Bu yüzden yazım hatası tehlikelidir.)
- "Aynı `view` rolü: ilk bağ tek projeye, ikincisi bütün cluster'a, platform namespace'leri dahil. Komutların farkı tek kelime: `add-role-to-user` ↔ `add-cluster-role-to-user`."
- "`view` Secret göremez (son `no`); ama `edit` görür. Bunu LAB-10-03'te kanıtlayacaksınız."
- `remove-cluster-role-from-user` bağı boşaltır; boş kalan bağın silindiğini son komut gösterir (kaynaktan kapatıldı: `oc` `modify_roles.go` boş bağı siler; bağ yine de duruyorsa `oc delete clusterrolebinding demo-view-everywhere`).
- **Soru:** "Hangisi en az yetki? Denetçiye hangisini verirdiniz?"

**Temizlik:** `oc delete project m10-demo-d2`.

## D3 — Root isteyen image (S5, ~8 dk)

**Amaç:** SCC kabulü; kötü çözüm ↔ iyi çözüm.

```bash
oc new-project m10-demo-d3
oc apply -n m10-demo-d3 -f "$DEMO/lab-10-04/legacy-root-app.yaml"
oc get pods -n m10-demo-d3
oc get events -n m10-demo-d3 --field-selector reason=FailedCreate -o custom-columns='MESSAGE:.message' | cut -c1-200
oc adm policy scc-subject-review -n m10-demo-d3 -u system:serviceaccount:m10-demo-d3:default -f "$DEMO/lab-10-04/legacy-root-app.yaml"
```

**Örnek çıktı:**

```text
Warning: would violate PodSecurity "restricted:latest": allowPrivilegeEscalation != false (…), unrestricted capabilities (…), runAsNonRoot != true (…), runAsUser=0 (…), seccompProfile (…)
deployment.apps/legacy-root-app created
No resources found in m10-demo-d3 namespace.
MESSAGE
pods "legacy-root-app-6d8f9c7b5-" is forbidden: unable to validate against any security context constraint: [provider "anyuid": Forbidden: not usable by user or serviceaccount, provider restricted-v2: .containers[0].runAsUser: Invalid value: 0: must be in the ranges: [1000710000, 1000719999], …
RESOURCE                         ALLOWED BY
Deployment/legacy-root-app       <none>
```

İleti biçimi LAB-10-04 provasında (OpenShift Local 5.0.0, 2026-12-10) gerçek çıktıyla aynı çıktı; tam metin LAB-10-04 Adım 7'dedir (`restricted-v3` satırları da görünür). `oc apply`'ın ilk satırı PSA uyarısıdır: yalnızca uyarı, Pod'u reddeden SCC'dir; sınıf bunu sorarsa ayrımı burada yapın. `scc-subject-review`'u `-u` ile SA adına sordunuz; `-u` olmadan sorsaydınız yanıt `kubeadmin`'in gözünden `anyuid` olurdu.

**Söylenecekler:**

- "Deployment oluştu, Pod yok. Neden ekranda hata görmedik? Çünkü Pod'u ben değil ReplicaSet denetleyicisi oluşturuyor; ret onun olaylarında." (M08/M09 bağlantısı.)
- "İleti: hiçbir SCC bu Pod'u doğrulamadı. `restricted-v2` 0 numaralı UID'yi aralık dışı buldu."

Şimdi **kötü çözümü** yalnızca **gösterin, uygulamayın**:

```text
oc adm policy add-scc-to-user anyuid -z default -n m10-demo-d3    # DO NOT RUN
```

- "Bu çalışır, ama projedeki **her** iş yükü artık root olabilir: `default` SA'yı bütün Pod'lar kullanır. Bir de `-n`'i unutursanız `oc` bir `ClusterRoleBinding` kurar."

**İyi çözüm:**

```bash
oc create sa legacy-app -n m10-demo-d3
sed 's/namespace: m10-sa-scc/namespace: m10-demo-d3/; s/name: m10-sa-scc/name: m10-demo-d3/' "$DEMO/lab-10-04/role-use-anyuid.yaml" | oc apply -f -
oc set serviceaccount deployment/legacy-root-app legacy-app -n m10-demo-d3
oc rollout status deployment/legacy-root-app -n m10-demo-d3 --timeout=120s
oc get pods -n m10-demo-d3 -o custom-columns='POD:.metadata.name,SA:.spec.serviceAccountName,SCC:.metadata.annotations.openshift\.io/scc'
oc logs deployment/legacy-root-app -n m10-demo-d3
```

**Örnek çıktı:**

```text
serviceaccount/legacy-app created
role.rbac.authorization.k8s.io/use-scc-anyuid created
rolebinding.rbac.authorization.k8s.io/legacy-app-use-scc-anyuid created
deployment.apps/legacy-root-app serviceaccount updated
deployment "legacy-root-app" successfully rolled out
POD                                SA           SCC
legacy-root-app-7f9d8c6b4-k2m4n    legacy-app   anyuid
running as uid=0
```

**Söylenecekler:**

- "Yetki yalnızca bu projede, yalnızca bu SA'da. YAML olarak Git'e girer, denetlenir."
- "En iyi çözüm ise listenin başında: image'ı düzeltmek. Bu ikinci en iyi çözüm."
- **Soru:** "SCC'yi kime veririz: insana mı, ServiceAccount'a mı? Neden?"

> **Not:** `role-use-anyuid.yaml` dosyası `m10-sa-scc` namespace'ini taşır; demo komutu `sed` ile namespace'i değiştirir. `sed` satırı beklenmedik sonuç verirse `oc create role use-scc-anyuid --verb=use --resource=scc --resource-name=anyuid -n m10-demo-d3` ve `oc create rolebinding legacy-app-use-scc-anyuid --role=use-scc-anyuid --serviceaccount=m10-demo-d3:legacy-app -n m10-demo-d3` kullanın.

**Temizlik:** `oc delete project m10-demo-d3`.

## D4 — "Proje hazır doğdu" (S7, ~6 dk)

**Hazırlık (ders öncesi, ~10 dk + yayılım; LAB-10-06 provasında `openshift-apiserver` yayılımı 2–3 dk sürdü ve bu sırada `oc new-project` `ServiceUnavailable` alabilir):**

```bash
oc get project.config.openshift.io cluster -o yaml > ~/m10-demo-project-config.yaml
oc create -f "$DEMO/lab-10-06/project-template.yaml"
oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":{"name":"project-request"}}}'
oc get co openshift-apiserver -w
```

**Demo:**

```bash
oc new-project m10-demo-team
oc get quota,limitrange,networkpolicy -n m10-demo-team
oc get rolebindings -n m10-demo-team -o custom-columns='NAME:.metadata.name,ROLE:.roleRef.name,SUBJECTS:.subjects[*].name' | grep -v 'system:'
oc create namespace m10-demo-plain
oc get quota,limitrange,networkpolicy -n m10-demo-plain
```

**Örnek çıktı:**

```text
Now using project "m10-demo-team" on server "https://api.crc.testing:6443".
NAME                         REQUEST                                     LIMIT                                   AGE
resourcequota/naas-compute   persistentvolumeclaims: 0/2, pods: 0/10, …   limits.cpu: 0/2, limits.memory: 0/2Gi   3s
NAME                     CREATED AT
limitrange/naas-limits   2026-12-10T09:05:12Z
NAME                                                                  POD-SELECTOR   AGE
networkpolicy.networking.k8s.io/allow-from-kube-apiserver-operator    <none>         3s
networkpolicy.networking.k8s.io/allow-from-openshift-ingress          <none>         3s
networkpolicy.networking.k8s.io/allow-from-openshift-monitoring       <none>         3s
networkpolicy.networking.k8s.io/allow-from-same-namespace             <none>         3s
NAME            ROLE    SUBJECTS
admin           admin   kubeadmin
auditors-view   view    auditors
namespace/m10-demo-plain created
No resources found in m10-demo-plain namespace.
```

**Söylenecekler:**

- "Ben hiçbir şey yazmadım; proje kota, sınır, denetçi erişimi ve ağ izolasyonuyla doğdu. Self-servis = güvenli varsayılanlarla doğan proje."
- "`oc create namespace` Kubernetes yolu: şablon uygulanmaz. Kullanıcılarınız `oc new-project` kullanmalı; `create namespace` zaten cluster-admin ister."
- "Şablonu yarın değiştirsem, bu proje değişmez. Şablon yalnızca yeni projelere uygulanır."
- **Soru:** "Bu şablondaki `admin` bağı kime gidiyor? Bu en az yetkiye uygun mu?" (LAB-10-08'e köprü.)

**Temizlik (demo sonrası hemen):**

```bash
oc delete project m10-demo-team m10-demo-plain
oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":null}}'
oc delete template project-request -n openshift-config
oc get co openshift-apiserver -w
oc get project.config.openshift.io cluster -o jsonpath='{.spec}{"\n"}'
rm -f ~/m10-demo-project-config.yaml
```

Son satırdan önce `spec`'in yedekteki değerle aynı olduğunu (OpenShift Local'da provada `{}`) kontrol edin. Temizliğin yayılımı da 2–3 dk sürer; bir sonraki konuya geçerken `oc get co openshift-apiserver` ile bitişini kontrol edin. Öğrenciler LAB-10-06'da şablonu kendileri kuracağı için demo instance'ında şablon etkin bırakılmaz.

## Demo sonrası kontrol

```bash
oc get projects -o name | grep m10-demo || echo "no demo projects"
oc get clusterrolebindings -o name | grep -E 'demo-view|system:openshift:scc:anyuid' || echo "no demo bindings"
oc get templates -n openshift-config
oc get co --no-headers | awk '$3!="True" || $5!="False"'
```

Beklenen: demo projesi yok, demo bağı yok, şablon yok, sağlıksız Operator yok.
