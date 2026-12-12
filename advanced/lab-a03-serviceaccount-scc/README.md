# A03 — ServiceAccount, SCC ve Uygulama Güvenliği

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc` (kubeadmin), `ghcr.io/hakanbayraktar/hello-web:v3` | API (6443) |

## Amaç

- ServiceAccount oluşturmak, ona rol ve kısa ömürlü token vermek.
- Pod'un hangi güvenlik bağlamı kısıtıyla (SecurityContextConstraints, SCC) ve hangi UID ile çalıştığını okumak.
- Root veya sabit UID isteyen bir uygulamaya yalnızca kendi ServiceAccount'u üzerinden en dar SCC'yi vermek.

## Ön Koşullar

- A02 tamamlanmış olmalı (Role, RoleBinding, `oc auth can-i`).
- SCC vermek yönetici ister: OpenShift Local'da `kubeadmin` ile çalışın. Developer Sandbox'ta bu lab yapılamaz.

## Mimari ve Çalışma Modeli

Her Pod bir ServiceAccount (SA) kimliğiyle çalışır; belirtilmezse projenin `default` SA'sı kullanılır. Pod oluşturulurken SCC denetimi, Pod'un SA'sının kullanabildiği SCC'ler arasından isteğe uyan ilkini seçer. Herkesin kullanabildiği `restricted-v2`, projenin aralığından rastgele bir UID atar ve root'a izin vermez. Bir SA'ya başka bir SCC verilince yalnızca o SA ile çalışan Pod'lar etkilenir.

```mermaid
flowchart LR
    D1["web<br/>SA default"] --> R2["restricted-v2<br/>rastgele UID"]
    D2["web-uid1001<br/>SA app-sa"] --> N2["nonroot-v2<br/>UID 1001"]
    D3["web-root<br/>SA root-sa"] --> A["anyuid<br/>UID 0"]
```

## Adım Adım Uygulama Rehberi

### 1. Proje

```bash
cd ~/openshift/advanced/lab-a03-serviceaccount-scc
```

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

```bash
oc new-project a03-scc
```

### 2. ServiceAccount ve Token

```bash
oc get serviceaccounts
```

Her projede üç SA hazır gelir: `builder`, `default`, `deployer`. Bu sürümde çıktıda yalnızca `NAME` ve `AGE` vardır; eski sürümlerdeki `SECRETS` sütunu yoktur, çünkü SA'lar artık kalıcı token Secret'ı taşımaz. OpenShift Pipelines kuruluysa (I10) dördüncü olarak `pipeline` SA'sı da gelir.

```bash
oc create serviceaccount reader
```

```bash
oc adm policy add-role-to-user view -z reader -n a03-scc
```

`-z`, ServiceAccount demektir. `reader` artık bu projeyi okuyabilir.

```bash
TOKEN=$(oc create token reader --duration=10m)
```

`oc create token` 10 dakika geçerli bir token üretir ve değişkene yazar. Token'ı ekrana yazdırmayın.

```bash
oc whoami --token="$TOKEN"
```

`system:serviceaccount:a03-scc:reader`: SA'nın kullanıcı adı `system:serviceaccount:<proje>:<ad>` biçimindedir.

```bash
oc get pods -n a03-scc --token="$TOKEN"
```

`No resources found in a03-scc namespace.`: Okuma yetkisi var. Rolü bağladıktan hemen sonra `Forbidden` alırsanız yetki önbelleği birkaç saniye geride kalmıştır; tekrar deneyin.

```bash
oc get secrets -n a03-scc --token="$TOKEN"
```

`Forbidden ... User "system:serviceaccount:a03-scc:reader" cannot list resource "secrets"`: `view` Secret okumaz.

### 3. Varsayılan: restricted-v2 ve Rastgele UID

```bash
oc create deployment web --image=ghcr.io/hakanbayraktar/hello-web:v3
```

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc exec deploy/web -- id
```

Beklenen:

```text
uid=1002460000(1002460000) gid=0(root) groups=0(root),1002460000
```

Image `USER 1001` ile yazılmıştı, ama `restricted-v2` bunu yok saydı ve projenin aralığından bir UID verdi.

```bash
oc get pods -l app=web -o jsonpath='{.items[0].metadata.annotations.openshift\.io/scc}{"\n"}'
```

`restricted-v2`: Pod'u kabul eden SCC, Pod'un `openshift.io/scc` annotation'ına yazılır.

```bash
oc get namespace a03-scc -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'
```

`1002460000/10000`: Projenin UID aralığı (başlangıç/adet). UID bu aralıktan gelir; her projede farklıdır.

### 4. Sabit UID İsteyen Uygulama

```bash
cat starter/web-uid1001.yaml
```

`runAsUser: 1001` (image'ın kendi kullanıcısı) ve `serviceAccountName: app-sa`.

```bash
oc create serviceaccount app-sa
```

```bash
oc apply -f starter/web-uid1001.yaml
```

`Warning: would violate PodSecurity "restricted:latest": ...` ve `deployment.apps/web-uid1001 created`. Uyarı Pod Security Admission'dan gelir ve yalnızca uyarıdır; asıl kararı SCC verir.

```bash
oc get deployment web-uid1001
```

`READY 0/1`: Deployment var ama Pod oluşamadı. Hata terminalde değil, ReplicaSet olaylarındadır:

```bash
oc describe replicaset -l app=web-uid1001 | grep -o 'provider restricted-v2: [^,]*,[^,]*'
```

Beklenen:

```text
provider restricted-v2: .containers[0].runAsUser: Invalid value: 1001: must be in the ranges: [1002460000, 1002469999]
```

Tam ileti her SCC için bir neden yazar; `grep` yalnızca `restricted-v2` kısmını gösterir: UID 1001 projenin aralığında değil.

```bash
oc adm policy scc-subject-review -z app-sa -f starter/web-uid1001.yaml
```

Beklenen:

```text
RESOURCE                 ALLOWED BY
Deployment/web-uid1001   <none>
```

`scc-subject-review` "bu SA bu dosyadaki Pod'u hangi SCC ile çalıştırabilir?" sorusunu, hiçbir şey oluşturmadan yanıtlar. `<none>`: hiçbiri.

### 5. SA'ya nonroot-v2

```bash
oc adm policy add-scc-to-user nonroot-v2 -z app-sa -n a03-scc
```

`clusterrole.rbac.authorization.k8s.io/system:openshift:scc:nonroot-v2 added: "app-sa"`. SCC'yi kullanma izni de bir RBAC rolüdür (`use` fiili). `-n` ile bağ proje içinde bir RoleBinding olarak oluşur ve projeyle birlikte silinir. `nonroot-v2` root dışındaki her UID'ye izin verir.

```bash
oc adm policy scc-subject-review -z app-sa -f starter/web-uid1001.yaml
```

`ALLOWED BY nonroot-v2`. Hemen sonra `<none>` görürseniz birkaç saniye bekleyip tekrar sorun.

```bash
oc rollout restart deployment/web-uid1001
```

ReplicaSet başarısız denemeleri giderek seyrekleşen aralıklarla tekrarlar; `restart` beklemeden yeni Pod oluşturur.

```bash
oc rollout status deployment/web-uid1001 --timeout=120s
```

```bash
oc exec deploy/web-uid1001 -- id
```

`uid=1001(1001) gid=0(root) groups=0(root)`.

### 6. Root İsteyen Uygulama: anyuid

```bash
cat starter/web-root.yaml
```

```bash
oc create serviceaccount root-sa
```

```bash
oc apply -f starter/web-root.yaml
```

PSA uyarısına bu kez `runAsUser=0` da eklenir; Pod yine oluşamaz. Önce mevcut `app-sa`'nın işe yarayıp yaramadığına bakın:

```bash
oc adm policy scc-subject-review -z app-sa -f starter/web-root.yaml
```

`<none>`: `nonroot-v2` root'a izin vermez. Root gerçekten gerekiyorsa `anyuid` verilir, ama yalnızca bu uygulamanın SA'sına:

```bash
oc adm policy add-scc-to-user anyuid -z root-sa -n a03-scc
```

```bash
oc adm policy scc-subject-review -z root-sa -f starter/web-root.yaml
```

`ALLOWED BY anyuid`.

```bash
oc rollout restart deployment/web-root
```

```bash
oc rollout status deployment/web-root --timeout=120s
```

```bash
oc exec deploy/web-root -- id
```

`uid=0(root) gid=0(root) groups=0(root)`. `web` Pod'u hâlâ `restricted-v2` ile rastgele UID'de: SCC Pod'un SA'sına göre seçilir.

```bash
oc get rolebindings -n a03-scc -o wide
```

Beklenen (kısaltılmış):

```text
NAME                              ROLE                                          SERVICEACCOUNTS
system:openshift:scc:anyuid       ClusterRole/system:openshift:scc:anyuid       a03-scc/root-sa
system:openshift:scc:nonroot-v2   ClusterRole/system:openshift:scc:nonroot-v2   a03-scc/app-sa
view                              ClusterRole/view                              a03-scc/reader
```

Üç izin de bu projede ve yalnızca birer SA'ya bağlı. SCC'yi asla `default` SA'ya vermeyin: projedeki her Pod onu alır.

### 7. Pod Security Etiketleri

```bash
oc get namespace a03-scc --show-labels
```

Beklenen (kısaltılmış):

```text
pod-security.kubernetes.io/audit=baseline,...,pod-security.kubernetes.io/warn=baseline
```

Kubernetes'in Pod Security Admission (PSA) etiketleri. OpenShift bu etiketleri projedeki SA'ların kullanabildiği SCC'lere göre kendisi ayarlar: proje `restricted` ile başladı, `anyuid` verilince uyarı ve denetim düzeyi `baseline`'a indi. Projeyi açtıktan sonra bakarsanız `restricted` görürsünüz.

### 8. Aynısı Web Console'da

6. adımdan sonraki durum. **Workloads → Pods**'ta `web-root` Pod'unu açıp **YAML** sekmesine geçin:

![Pod'u kabul eden SCC](images/01-console-pod-scc.png)

1. Pod `Running`.
2. `openshift.io/scc: anyuid`: Pod'u kabul eden SCC. `web` Pod'unda `restricted-v2`, `web-uid1001`'de `nonroot-v2` yazar. Console'da bir Pod'un neden root çalışabildiğini böyle görürsünüz.

**User Management → ServiceAccounts**:

![Projedeki ServiceAccount'lar](images/02-console-serviceaccounts.png)

1. `app-sa`: `nonroot-v2` izni bu SA'ya bağlı.
2. `root-sa`: `anyuid` izni bu SA'ya bağlı.
3. **Secrets** sütunundaki `1` token değil; her SA'ya otomatik verilen iç registry çekme Secret'ıdır (`<sa>-dockercfg-...`, türü `kubernetes.io/dockercfg`).

SCC'lerin kendisi küme genelindeki nesnelerdir; listeyi yönetici olarak `oc get scc` ile görürsünüz.

### 9. Kendiniz Deneyin

1. Bir arkadaşınız `web-uid1001`'in ServiceAccount'unu `default` yapmış; bunu `oc set serviceaccount deployment/web-uid1001 default` ile canlandırın. Rollout tamamlanmıyor ama eski Pod çalışmaya devam ediyor: neden? Hatayı 4. adımdaki gibi ReplicaSet olaylarından ve `oc adm policy scc-subject-review` ile bulun. Sonra `default` SA'ya hiçbir SCC vermeden düzeltin ve `id` çıktısının yine `uid=1001` olduğunu gösterin.
2. `web`'i `app-sa` ile çalıştırın (`oc set serviceaccount`). Yeni Pod hangi SCC ile ve hangi UID ile başladı? Sonra `app-sa`'ya geçici olarak `anyuid` de verin ve `web`'i yeniden başlatın: SCC ve UID neden değişti, yeni UID nereden geldi? İpucu: SCC'lerin `priority` alanını karşılaştırın (`oc get scc anyuid nonroot-v2 restricted-v2 -o custom-columns=...`). Bitirince `anyuid`'i `oc adm policy remove-scc-from-user ... -n a03-scc` ile geri alın ve bu denemenin `anyuid`'i "geçici kolaylık" diye vermenin neden riskli olduğunu nasıl gösterdiğini tek cümleyle yazın.
3. Yalnızca ölçekleme yapabilen bir otomasyon hesabı kurun: `scaler` adında bir SA oluşturun ve ona yalnızca `oc scale`'in ihtiyaç duyduğu yetkiyi veren bir Role bağlayın (ipucu: `oc create role --verb=... --resource=deployments/scale`). 5 dakikalık bir token'la `web`'i ölçekleyebildiğinizi, ama silemediğinizi ve Pod listeleyemediğinizi gösterin. `oc scale` için `deployments` kaynağında ayrıca `get` yetkisi gerekiyor mu? Deneyerek bulun. Token'ı ekrana yazdırmayın; bitirince değişkeni `unset` ile silin. SA ve Role projeyle birlikte silinir.

## Temizlik

```bash
oc delete project a03-scc
```

```bash
oc get clusterrolebindings -o wide | grep a03-scc
```

Çıktı yok: küme genelinde bu projeye ait bir bağ kalmadı.
