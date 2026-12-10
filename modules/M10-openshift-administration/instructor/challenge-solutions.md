# M10 — Challenge Çözümleri ve Cevap Anahtarı (Blok A)

Bu dosya Blok A lablarının challenge görevleri, LAB-10-08'in tam çözüm yolu ve ders notundaki mülakat sorularının model yanıtları içindir. **Yalnızca eğitmen içindir**; öğrencilere dağıtılmaz. LAB-10-02 (Challenge 1–3), LAB-10-03 (Challenge 2–3), LAB-10-04 (Challenge 2–3), LAB-10-05 (Challenge 1–2), LAB-10-06 (Challenge 3), LAB-10-07 (Challenge 1–3) ve LAB-10-08'in çözüm yolu (G1–G6, Challenge 3) kursun GCP VM'inde prova edildi (OpenShift Local 5.0.0, `crc-host`, 2026-12-10); bu yanıtlarda "Provada" diye geçen ileti ve çıktılar gerçektir, görüntüleri `instructor/images/` altındadır. Diğer yanıtlar prova edilmedi (`DOCUMENTED`); "doğrulanmalı" işaretli maddeler açıktır.

## İçindekiler

1. [LAB-10-01 — `oc` raporları](#1-lab-10-01--oc-raporları)
2. [LAB-10-02 — HTPasswd ve gruplar](#2-lab-10-02--htpasswd-ve-gruplar)
3. [LAB-10-03 — Rol matrisi](#3-lab-10-03--rol-matrisi)
4. [LAB-10-04 — ServiceAccount ve SCC](#4-lab-10-04--serviceaccount-ve-scc)
5. [LAB-10-05 — Kota](#5-lab-10-05--kota)
6. [LAB-10-06 — Proje şablonu](#6-lab-10-06--proje-şablonu)
7. [LAB-10-07 — Pod yerleşimi](#7-lab-10-07--pod-yerleşimi)
8. [LAB-10-08 — Namespace-as-a-Service v1 (tam çözüm)](#8-lab-10-08--namespace-as-a-service-v1-tam-çözüm)
9. [Mülakat soruları (README 14) — model yanıtlar](#9-mülakat-soruları-readme-14--model-yanıtlar)

---

## 1. LAB-10-01 — `oc` raporları

**Challenge 1 — "kim nerede ne kadar istiyor":**

```bash
oc get pods -A -o custom-columns='NS:.metadata.namespace,POD:.metadata.name,CONTAINERS:.spec.containers[*].name,CPU_REQ:.spec.containers[0].resources.requests.cpu' > ~/m10/lab-10-01/report-requests.txt
awk 'NR==1 || $4=="<none>"' ~/m10/lab-10-01/report-requests.txt
```

`custom-columns` sayı hesaplayamaz; container **adlarını** virgülle listelemek kabul edilir (sayıyı öğrenci gözle veya `awk -F, '{print NF}'` ile çıkarır). İstek tanımlamayan Pod'larda sütun `<none>` olur. Tartışma: Platform Pod'larının çoğu istek tanımlar; istek tanımlamayan iş yükleri kota olan projelerde reddedilir (LAB-10-05).

**Challenge 2 — JSON patch ile silmek:**

```bash
oc patch deployment web -n "$PROJECT" --type=json -p '[{"op":"remove","path":"/metadata/annotations/m10.course~1owner"}]'
oc get deployment web -n "$PROJECT" -o jsonpath='{.metadata.annotations.m10\.course/owner}{"\n"}'
```

İkinci komutun çıktısı boş satırdır. Annotation zaten yoksa `remove` hata verir (`the server rejected our request …` / `unable to find`; metin **doğrulanmalı**): JSON patch kesindir, merge patch'in `null`'u ise sessiz geçer.

**Challenge 3 — `Available` olmayan ClusterOperator'lar:**

```bash
oc get co -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.status.conditions[?(@.type=="Available")].status}{"\n"}{end}' | awk '$2!="True"'
```

`kubectl`/`oc` jsonpath'i iç içe süzgeçte (öğe düzeyinde "koşulu şu olanları seç") sınırlıdır; koşul değeri her satıra yazdırılıp `awk` ile süzülür. Sağlıklı cluster'da çıktı boştur. Kabul edilebilir alternatif: `oc get co --no-headers | awk '$3!="True"'`.

## 2. LAB-10-02 — HTPasswd ve gruplar

**Challenge 1:**

```bash
oc adm groups remove-users team-a-dev zeynep
oc adm groups add-users team-a-ops zeynep
oc get groups team-a-dev team-a-ops
oc adm groups remove-users team-a-ops zeynep
oc adm groups add-users team-a-dev zeynep
```

`zeynep`'in giriş yapmış olması **gerekmez**: `Group` yalnızca bir ad listesidir, `User` nesnesinin varlığını denetlemez. Bu aynı zamanda bir tuzaktır: yanlış yazılmış bir ad (`zeynep2`) da hatasız eklenir.

Provada (`zeynep` hiç giriş yapmamışken) iletiler `group.user.openshift.io/team-a-dev removed: "zeynep"` ve `group.user.openshift.io/team-a-ops added: "zeynep"` biçimindeydi; ara durumda `team-a-ops   mehmet, zeynep`, geri alınca `team-a-dev   ayse, zeynep` görüldü (`images/LAB-10-02-challenge-1-3.png`).

**Challenge 2:** Döngü aynıdır: `read -rs` → `printf '%s\n' "$M10_PW" | htpasswd -B -i ~/m10/work/users.htpasswd denetci` → `oc set data …` → yayılım. **Eski token çalışmaya devam eder:** OAuth erişim token'ı parolayla değil, kendi kaydıyla (`OAuthAccessToken`) doğrulanır ve süresi dolana kadar (OpenShift Local'da 365 gün) geçerlidir. Parola değişikliği yalnızca **yeni** girişi etkiler. Token'ı hemen geçersiz kılmak için kullanıcının oturumu kapatılır (`oc --kubeconfig ~/m10/kc/denetci logout`) veya yönetici kullanıcının token'larını siler:

```bash
oc get oauthaccesstokens --field-selector userName=denetci
oc delete oauthaccesstokens --field-selector userName=denetci
```

`userName` alan seçicisi provada (LAB-10-02 Adım 9 ve Temizlik) çalıştı; listede token adları `sha256~…` biçimindedir ve adın kendisi token değildir, yine de ekran paylaşımında göstermeyin. Provadan ek bilgi: Token kaydı silindikten (veya `User` silindikten) sonra da API sunucusu token'ı yaklaşık iki dakika kabul etti (token doğrulama önbelleği; ölçüm: `mehmet`, 121. saniyede `Unauthorized`). Parola değişikliğinin mevcut token'ı etkilemediği belgeye dayanır; provada ayrıca denenmedi (M31'de ayrıntılı).

**Challenge 3:** `oc get identity developer:ayse -o yaml` çıktısında `providerName: developer`, `providerUserName: ayse` ve `user.name: ayse` (ve `user.uid`) bulunur; `oc get user ayse -o yaml` çıktısında `identities: [developer:ayse]`. Provada kısa biçimde: `oc get identity developer:ayse -o jsonpath='{.user}'` → `{"name":"ayse","uid":"…"}`; `oc get user ayse -o jsonpath='{.metadata.uid}{"  "}{.identities}'` → aynı UID ve `["developer:ayse"]`. İki UID'nin aynı olması eşlemenin kanıtıdır. Tek cümle: "`Identity`, `developer` sağlayıcısındaki `ayse` hesabını temsil eder ve OpenShift'in `ayse` adlı `User` kaydına eşlenmiştir; bir `User` birden çok kimliğe eşlenebilir."

## 3. LAB-10-03 — Rol matrisi

**Kâğıt matrisinin beklenen değerleri:** `labs/files/lab-10-03/rbac-matrix.tsv` (16 satır). Kasıtlı fazla yetki (`m10-oops-edit` → `zeynep`) uygulanmışken son satır (`zeynep delete deployments m10-a-prod`) `yes` döner → 15 PASS / 1 FAIL; geri alındıktan sonra 16 PASS.

Öğrencilerin en çok yanıldığı hücreler:

- `ayse get secrets m10-a-dev` → **yes** (`edit` Secret okur).
- `can create resourcequotas m10-a-dev` → **no** (`admin` kotayı değiştiremez).
- `ayse create rolebindings m10-a-dev` → **no** (`edit` bağ kuramaz).
- `denetci list resourcequotas -A` → **yes** (özel `m10-quota-viewer` `ClusterRoleBinding`'i).

**Challenge 1 — "nöbetçi" rolü:**

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: m10-nobetci
  labels:
    course: m10
rules:
- apiGroups: [""]
  resources: ["pods", "pods/log", "events"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["events.k8s.io"]
  resources: ["events"]
  verbs: ["get", "list", "watch"]
```

```bash
oc apply -f nobetci.yaml
oc adm groups new nobetci mehmet && oc label group nobetci course=m10
for ns in m10-a-dev m10-a-prod; do oc adm policy add-role-to-group m10-nobetci nobetci -n $ns --rolebinding-name=nobetci-read; done
oc auth can-i list pods -n m10-a-prod --as=x --as-group=nobetci
oc auth can-i get pods --subresource=log -n m10-a-prod --as=x --as-group=nobetci
oc auth can-i list events -n m10-a-dev --as=x --as-group=nobetci
oc auth can-i create pods --subresource=exec -n m10-a-prod --as=x --as-group=nobetci
oc auth can-i get secrets -n m10-a-prod --as=x --as-group=nobetci
```

Beklenen: `yes yes yes no no`. Kural yalnızca adlandırılmış alt kaynak `pods/log`'u verir; `pods/*` veya `pods/exec` **yazılmaz** (belgedeki uyarı: `get pods/exec` bile komut çalıştırma yetkisi sayılır). Grup bir `ClusterRole`'e `RoleBinding` ile bağlandığı için yetki yalnızca iki projede geçerlidir. Temizlik: `oc delete clusterrole m10-nobetci; oc delete group nobetci` (projeler zaten silinir).

**Challenge 2 — bütün öznelerde kişi avı:**

```bash
oc get clusterrolebindings -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.roleRef.name}{"\t"}{.subjects[*].kind}{"\n"}{end}' | grep -w User
oc get rolebindings -A -o jsonpath='{range .items[*]}{.metadata.namespace}{"/"}{.metadata.name}{"\t"}{.roleRef.name}{"\t"}{.subjects[*].kind}{"\n"}{end}' | grep -w User
```

`{.subjects[*].kind}` her bağın **bütün** özne türlerini tek satıra yazar; `grep -w User` en az birinde `User` olanları seçer. OpenShift Local'da `kubeadmin` `ClusterRoleBinding`'i ve her projede `admin` bağı (proje isteyene verilen) görünür; bunlar bilinçli istisnalardır ve denetim raporunda gerekçesiyle yazılır.

Provada (5.0.0) birinci komut 12 satır verdi: `cluster-admins` (`Group User`), `kubeadmin`, `kube-apiserver` ve geri kalanı `system:` platform kullanıcıları (`system:kube-scheduler`, `system:node-admin`, `system:volume-scheduler` …). İkinci komut lab projelerinde yalnızca `m10-a-dev/admin` ve `m10-a-prod/admin` gösterdi (öğrencinin listesi, cluster'daki diğer projelere göre uzar; `grep -E '^m10-'` ile daraltın). Öğrenciye sorun: "`system:` ile başlayan kullanıcılar kişi mi?" Hayır; platform bileşenlerinin sertifika kimlikleridir ve dokunulmaz.

**Challenge 3 — `admin` kendine `cluster-admin` verebilir mi?**

```bash
oc create rolebinding self-escalate --clusterrole=cluster-admin --user=can -n m10-a-dev --as=can --as-group=team-a-leads
```

Provada ileti:

```text
error: failed to create rolebinding: rolebindings.rbac.authorization.k8s.io "self-escalate" is forbidden: user "can" (groups=["team-a-leads" "system:authenticated"]) is attempting to grant RBAC permissions not currently held:
{APIGroups:["*"], Resources:["*"], Verbs:["*"]}
{NonResourceURLs:["*"], Verbs:["*"]}
```

(`images/LAB-10-03-challenge-3.png`). İleti eksik izinleri tek tek sayar: her API grubunda her kaynakta her fiil ve kaynak dışı her URL. Açıklama: `admin` bağ kurabilir (`rolebindings` üzerinde `create`), ama Kubernetes yetki yükseltme engeli bir bağın verdiği izinlerin, bağı kuranın o kapsamda **zaten sahip olduğu** izinlerin alt kümesi olmasını ister. `cluster-admin`'in kuralları (her kaynakta her fiil, kota dahil) `admin`'in kurallarını aşar; `can`'de `bind` fiili de yoktur. Aynı komut `--clusterrole=edit` ile çalışır: `edit` `admin`'in alt kümesidir (provada `rolebinding.rbac.authorization.k8s.io/self-edit created`; deneme bağı hemen silindi).

## 4. LAB-10-04 — ServiceAccount ve SCC

**Challenge 1 — image'ı düzelt:**

```bash
oc patch deployment legacy-root-app -n m10-sa-scc --type=json -p '[{"op":"remove","path":"/spec/template/spec/containers/0/securityContext/runAsUser"},{"op":"replace","path":"/spec/template/spec/containers/0/args","value":["echo \"running as uid=$(id -u)\"; sleep infinity"]}]'
oc set serviceaccount deployment/legacy-root-app default -n m10-sa-scc
oc get pods -n m10-sa-scc -l app=legacy-root-app -o jsonpath='{.items[0].metadata.annotations.openshift\.io/scc}{"\n"}'
oc logs deployment/legacy-root-app -n m10-sa-scc
```

Beklenen: `restricted-v2` ve projenin aralığından bir UID (`running as uid=1000…`). Gerçek bir uygulamada image'da yapılacaklar (M03, M07): yazılacak dizinlerin sahibini grup 0 yapıp grup izinlerini kullanıcı izinlerine eşitlemek (`chgrp -R 0 … && chmod -R g=u …`), 1024'ten küçük port yerine 8080 gibi bir port dinlemek, `USER` satırında sayısal ve root olmayan bir UID kullanmak, `setuid` ikili dosyalara ve `/etc/passwd` yazmaya dayanmamak.

**Challenge 2 — `nonroot-v2` yeter mi?** Evet: `nonroot-v2` `runAsUser` stratejisi `MustRunAsNonRoot`'tur; 0 dışındaki herhangi bir UID'ye (1001 dahil) izin verir. `restricted-v2` ise `MustRunAsRange` kullanır ve projenin aralığı dışındaki 1001'i reddeder.

```bash
oc create sa fixed-uid -n m10-sa-scc
oc adm policy scc-subject-review -u system:serviceaccount:m10-sa-scc:fixed-uid -n m10-sa-scc -f fixed-uid-pod.yaml
oc create role use-scc-nonroot-v2 --verb=use --resource=scc --resource-name=nonroot-v2 -n m10-sa-scc
oc create rolebinding fixed-uid-use-scc-nonroot-v2 --role=use-scc-nonroot-v2 --serviceaccount=m10-sa-scc:fixed-uid -n m10-sa-scc
oc adm policy scc-subject-review -u system:serviceaccount:m10-sa-scc:fixed-uid -n m10-sa-scc -f fixed-uid-pod.yaml
```

`fixed-uid-pod.yaml`: `runAsUser: 1001` ve `serviceAccountName: fixed-uid` taşıyan bir Pod (provada kullanılan dosya):

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: fixed-uid
spec:
  serviceAccountName: fixed-uid
  containers:
  - name: app
    image: registry.access.redhat.com/ubi10/ubi-minimal:10.3
    command: ["sleep", "infinity"]
    securityContext:
      runAsUser: 1001
```

Provada ilk `scc-subject-review` `Pod/fixed-uid   <none>` döndü. Rol bağlandıktan **hemen sonra** çalıştırılan ikinci sorgu da `<none>` döndü; birkaç saniye sonra yinelenince `Pod/fixed-uid   nonroot-v2` (`images/LAB-10-04-challenge-2.png`). Neden: RBAC yetkilendirme önbelleği yeni bağı birkaç saniye geç görür. Öğrenci "rol bağladım ama işe yaramadı" derse önce 5–10 saniye bekletip yeniden sordurun. `scc-subject-review` için `-z` kullanmayın: `oc` çıplak SA adını gruplarsız bir kullanıcı olarak ekler (`oc` `subject_review.go`); doğru biçim `-u system:serviceaccount:PROJE:SA`'dır. Ders: Sabit UID isteyen uygulamaya `anyuid` değil `nonroot-v2` yeter; en dar SCC seçilir.

**Challenge 3 — Pod'a bağlı token:**

```bash
POD=$(oc get pods -n m10-sa-scc -l app=api-check -o jsonpath='{.items[0].metadata.name}')
TOKEN=$(oc create token report-reader -n m10-sa-scc --duration=10m --bound-object-kind=Pod --bound-object-name="$POD")
curl -s -o /dev/null -w '%{http_code}\n' -H "Authorization: Bearer $TOKEN" --cacert ~/m10/kc/ca.crt https://api.crc.testing:6443/api/v1/namespaces/m10-sa-scc/pods
oc delete pod "$POD" -n m10-sa-scc
curl -s -o /dev/null -w '%{http_code}\n' -H "Authorization: Bearer $TOKEN" --cacert ~/m10/kc/ca.crt https://api.crc.testing:6443/api/v1/namespaces/m10-sa-scc/pods
unset TOKEN
```

Beklenen: `200`, sonra `401`. Bağlı nesne (Pod) silinince API sunucusu token'ı süresi dolmamış olsa bile reddeder; token'ın içindeki Pod adı ve UID'si artık var olan bir nesneyle eşleşmez. Pod içine bağlanan projected token'lar böyle çalışır: Pod giderse token'ı da geçersizleşir.

Provada: Pod silmeden önce `200`; `oc delete pod` döndükten **hemen sonra** hâlâ `200`; 15 saniye sonra `401` (`images/LAB-10-04-challenge-3.png`). Ara durumun olası nedeni (provada ayrıca ölçülmedi): `oc delete` Pod'u önce sonlandırma sürecine sokar ve nesne API'den hemen kalkmaz; token doğrulaması bağlı nesneyi önbellekten okur ve Pod gerçekten silinip önbellek güncellenince reddeder. Sınıfta komutu iki `curl`'ün arasına `sleep 15` koyarak gösterin; aksi halde öğrenci "token hâlâ çalışıyor" sonucuna varır.

## 5. LAB-10-05 — Kota

**Challenge 1 — nesne sayısı kotası:**

```bash
oc create quota m10-objects -n m10-quota-a --hard=configmaps=2,secrets=1
oc describe quota m10-objects -n m10-quota-a
```

Beklenen gözlem: Kota namespace'teki **bütün** nesneleri sayar. OpenShift'in her projeye koyduğu `kube-root-ca.crt` ve `openshift-service-ca.crt` ConfigMap'leri sayıldığı için `configmaps 2/2` dolu başlar ve kullanıcı yeni ConfigMap oluşturamaz. Secret sayısı ImageRegistry capability'sine bağlı olarak (SA `dockercfg` pull secret'ları) baştan sınırı aşmış olabilir; kota mevcut nesneleri silmez, yalnızca yenilerini reddeder. Ders: nesne kotası koymadan önce `oc get configmaps,secrets` ile taban sayısı ölçülür.

Provada (5.0.0, yeni proje): iki sistem ConfigMap'i ve üç `kubernetes.io/dockercfg` Secret'ı (`builder`, `default`, `deployer`) vardı; `oc describe quota m10-objects` → `configmaps 2 2`, `secrets 3 1`. `ayse` adına ConfigMap denemesi: `configmaps "extra" is forbidden: exceeded quota: m10-objects, requested: configmaps=1, used: configmaps=2, limited: configmaps=2`. Kullanımın sınırı aşması (`3/1`) hata değildir: kota sonradan kondu ve mevcut nesnelere dokunmaz (`images/LAB-10-05-challenge-1.png`). "Kullanıcı tanımlı" nesneleri ayrı saymanın yerleşik yolu yoktur; sınır taban sayısının üstüne konur (ör. `configmaps=4` → kullanıcıya 2).

**Challenge 2 — `BestEffort` kapsamı:**

```yaml
apiVersion: v1
kind: ResourceQuota
metadata:
  name: no-besteffort
spec:
  hard:
    pods: "0"
  scopes: ["BestEffort"]
```

`LimitRange` varken etkisi olmaz: `LimitRanger` değiştiren (mutating) kabulde değer yazmayan container'lara varsayılan istek/sınır ekler; kota ise daha sonra çalışan doğrulayan kabulde Pod'u değerlendirir. Pod artık `BestEffort` değil (`Burstable`) olduğu için bu kotanın kapsamına girmez. `LimitRange` olmayan bir projede ise değer yazmayan her Pod reddedilir. İki aracın sırası (M09 5.7) burada görünür.

Provada (LimitRange'li `m10-quota-a`): `oc run be …` (değer yazmadan) → `pod/be created`, `qosClass` → `Burstable`; `oc describe quota no-besteffort` → `Scopes: BestEffort`, `pods 0 0` (`images/LAB-10-05-challenge-2.png`). Burada `Burstable` çıkmasının nedeni LimitRange'in istek (100m) ile sınırı (250m) farklı vermesidir; ikisi eşit olsaydı Pod `Guaranteed` olurdu.

**Challenge 3 — istek sahibine göre ekip kotası:**

```bash
oc create clusterquota m10-can --project-annotation-selector=openshift.io/requester=can --hard=pods=3
oc label clusterresourcequota m10-can course=m10
oc describe clusterresourcequota m10-can
```

LAB-10-06'dan sonra anlamlıdır, çünkü o ana kadar `can`'in **açtığı** hiçbir proje yoktur: LAB-10-03 ve LAB-10-05'in projelerini `kubeadmin` açtı (`openshift.io/requester=kubeadmin`). `can` LAB-10-06'da `oc new-project` ile `m10-tpl-a` ve `m10-tpl-c`'yi açar; ikisi de seçiciye girer ve toplam 3 Pod sınırını paylaşır. Tartışma: Bu yöntem "kişi başına" kota verir; ekip başına kota için proje etiketi (`team=a`) daha uygundur.

## 6. LAB-10-06 — Proje şablonu

**Challenge 1 — şablonda node seçicisi:** Şablondaki `Project` nesnesinin `metadata.annotations` alanına `openshift.io/node-selector: "m10-zone=blue"` eklenirse yeni projelerin bütün Pod'larına bu seçici eklenir. Node'da etiket yoksa her yeni projedeki Pod'lar `Pending` kalır (`FailedScheduling`, node affinity/selector). Eski projeler etkilenmez. Bu, "Team A'nın projeleri yalnızca belirli node'larda" isteğini self-servise taşımanın yoludur; ama tek bir şablon bütün ekipler için ortaktır (Challenge 2 ile aynı sınır).

**Challenge 2 — kota profilleri:** Cluster'da **tek** etkin proje şablonu olabilir (`projectRequestTemplate.name`) ve `ProjectRequest` kullanıcıdan profil parametresi almaz. Seçenekler:

| Yol | Artı | Eksi |
|---|---|---|
| Şablon "küçük" profilde açar; "orta" isteyen projeye platform ekibi sonradan kotayı yamalar | Basit | Elle iş; iz bırakmazsa denetlenemez |
| Projeye etiket (`quota-profile=medium`) + profil başına `ClusterResourceQuota` | Etiketi yalnızca cluster-admin koyar; denetlenebilir | CRQ proje başına değil, seçilen projelerin **toplamına** uygulanır; proje başına profil için uygun değil |
| Self-servisi kapatıp projeleri GitOps ile açmak (Kustomize overlay `small`/`medium`; M10-B, M29) | Tekrarlanabilir, gözden geçirilir, mevcut projelere de uygulanır | Self-servis hızını kaybeder; PR süreci gerekir |

Model yanıt: Kısa vadede birinci yol + kayıt; hedef üçüncü yol.

**Challenge 3 — parametreler:** `oc new-project m10-x --display-name='Ekip X' --description='…'` → `PROJECT_NAME=m10-x`, `PROJECT_DISPLAYNAME='Ekip X'`, `PROJECT_DESCRIPTION='…'`; `PROJECT_ADMIN_USER` ve `PROJECT_REQUESTING_USER` isteği yapan kullanıcıdan doldurulur. Namespace'te `openshift.io/display-name`, `openshift.io/description` ve `openshift.io/requester` annotation'larında görünür (`oc get namespace m10-x -o yaml`).

Provada (`can`, şablon etkin): `oc new-project m10-x --display-name='Ekip X' --description='NaaS deneme projesi'` → namespace annotation'ları `Ekip X | NaaS deneme projesi | can`, `admin` bağının öznesi `can` (`images/LAB-10-06-challenge-3.png`). `m10-x` labın Temizlik komutuna eklenerek silindi; öğrencilere de bunu hatırlatın.

## 7. LAB-10-07 — Pod yerleşimi

**Challenge 1 — yumuşak tercih:**

```yaml
      affinity:
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 100
            podAffinityTerm:
              labelSelector:
                matchLabels:
                  app: spread-me
              topologyKey: kubernetes.io/hostname
```

Provada (`spread-soft` adlı iki kopyalı Deployment): iki kopya da `crc`'de `Running` (`images/LAB-10-07-challenge-1.png`). Tek node'da iki kopya da aynı node'da `Running` olur: tercih filtre değil puandır; tek aday node puanı düşük olsa da seçilir. Çok node'lu cluster'da scheduler kopyaları mümkünse farklı node'lara koyar ama yer yoksa aynı node'a koymaktan çekinmez. "Asla birlikte olmasın" için `required`, "mümkünse ayrı" için `preferred`.

**Challenge 2 — `maxUnavailable`:**

| Kopya (hepsi hazır) | `minAvailable: 2` → ALLOWED | `maxUnavailable: 1` → ALLOWED |
|---|---|---|
| 2 | 0 | 1 |
| 3 | 1 | 1 |
| 5 | 3 | 1 |

Provada (`web-pdb` yanında `web-pdb-max` adıyla ikinci bir PDB): 2 kopyada `web-pdb 0`, `web-pdb-max 1` (tabloyla aynı). 5 kopyaya çıkıp `rollout status` bittikten 5 saniye sonra `web-pdb 3` doğru çıktı, ama `web-pdb-max` **0** gösterdi (beklenen 1; `images/LAB-10-07-challenge-2.png`). Olası neden: PDB denetleyicisinin `maxUnavailable` için Deployment ölçeğini okuduğu durumun gecikmesi; provada birkaç saniye sonra yeniden okunmadı (**doğrulanmalı**). Sınıfta değeri 10–15 saniye sonra bir daha okutun.

`maxUnavailable` kopya sayısıyla birlikte ölçeklenir: aynı anda en fazla bir Pod gider, kalanların hepsi korunur. `minAvailable: 2` ise HPA kopyayı 2'ye düşürdüğünde drain'i tamamen kilitler, 10'a çıkardığında aynı anda 8 Pod'un gitmesine izin verir. Otomatik ölçeklenen iş yükleri için `maxUnavailable` (veya yüzde) daha güvenlidir. Uyarı: `maxUnavailable: 0` drain'i her zaman kilitler.

**Challenge 3 — öncelik kotası:**

```yaml
apiVersion: v1
kind: ResourceQuota
metadata:
  name: m10-high-pods
spec:
  hard:
    pods: "1"
  scopeSelector:
    matchExpressions:
    - operator: In
      scopeName: PriorityClass
      values: ["m10-high"]
```

İkinci `m10-high` Pod'u reddedilir. Provada (Adım 7'nin `important` Pod'u zaten varken): `oc describe quota m10-high-pods` → `pods 1 1`; ikinci deneme `Error from server (Forbidden): pods "important2" is forbidden: exceeded quota: m10-high-pods, requested: pods=1, used: pods=1, limited: pods=1`; `m10-low` sınıflı Pod ise `pod/lowly created` (`images/LAB-10-07-challenge-3.png`). Kapsamın dışındaki Pod'lar (başka sınıf veya sınıfsız) bu kotaya sayılmaz.

## 8. LAB-10-08 — Namespace-as-a-Service v1 (tam çözüm)

Aşağıdaki yol bir modeldir; kabul kontrolü yalnızca sonucu denetler. `kubeadmin` oturumuyla başlayın; `REPO` değişkeni labdaki gibi.

**G1 — kimlik:**

```bash
read -rs -p "Lab password for Team B users: " M10_PW; echo
ls ~/m10/work/users.htpasswd || oc extract secret/htpass-secret -n openshift-config --keys=htpasswd --to="$HOME/m10/work" --confirm
[ -f ~/m10/work/htpasswd ] && mv ~/m10/work/htpasswd ~/m10/work/users.htpasswd
for u in elif burak deniz; do printf '%s\n' "$M10_PW" | htpasswd -B -i ~/m10/work/users.htpasswd "$u"; done
oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd="$HOME/m10/work/users.htpasswd"
oc get pods -n openshift-authentication -w   # wait for new oauth-openshift pods, then Ctrl+C
oc adm groups new team-b-dev elif
oc adm groups new team-b-ops burak
oc adm groups new team-b-leads deniz
oc label group team-b-dev team-b-ops team-b-leads course=m10
for u in elif burak deniz; do oc login -u "$u" --server=https://api.crc.testing:6443 --certificate-authority="$HOME/m10/kc/ca.crt" --kubeconfig="$HOME/m10/kc/$u"; done
```

**G2 — self-servis:**

```bash
oc create -f "$REPO/lab-10-06/project-template.yaml"
oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":{"name":"project-request"},"projectRequestMessage":"Proje acmak icin ekip liderinize basvurun (M10 NaaS)."}}'
oc patch clusterrolebinding.rbac self-provisioners -p '{"subjects": null}'
oc patch clusterrolebinding.rbac self-provisioners -p '{"metadata":{"annotations":{"rbac.authorization.kubernetes.io/autoupdate":"false"}}}'
oc adm policy add-cluster-role-to-group self-provisioner team-b-leads --rolebinding-name=m10-self-provisioners-b
oc label clusterrolebinding m10-self-provisioners-b course=m10
oc get co openshift-apiserver -w   # wait until stable
```

**G3 — projeler (self-servis, `deniz`):**

```bash
KD="--kubeconfig=$HOME/m10/kc/deniz"
oc $KD new-project m10-b-dev
oc $KD new-project m10-b-prod
oc label namespace m10-b-dev m10-b-prod team=b course=m10
for ns in m10-b-dev m10-b-prod; do
  oc $KD adm policy add-role-to-group admin team-b-leads -n $ns --rolebinding-name=team-b-leads-admin
  oc $KD delete rolebinding admin -n $ns
done
```

Provada iki proje de `deniz`'in ilk denemesinde açıldı (G2 yayılımı bittikten sonra); `deniz`'in `oc label namespace m10-b-dev team=x --overwrite` denemesi `Error from server (Forbidden): namespaces "m10-b-dev" is forbidden: User "deniz" cannot patch resource "namespaces" …` ile reddedildi (`images/LAB-10-08-g3.png`). Sıra önemlidir: önce grup bağı, sonra şablonun kişiye verdiği `admin` bağı silinir. Etiketi `kubeadmin` koyar: proje `admin`'i namespace etiketini değiştiremez (kota seçicisi bu yüzden güvenlidir). Not: `oc adm policy` alt komutu proje `admin`'iyle de çalışır; yetki kontrolü API sunucusundadır.

**G4 — rol matrisi (`deniz` kurar):**

```bash
oc $KD adm policy add-role-to-group edit team-b-dev -n m10-b-dev --rolebinding-name=team-b-dev-edit
oc $KD adm policy add-role-to-group view team-b-dev -n m10-b-prod --rolebinding-name=team-b-dev-view
oc $KD adm policy add-role-to-group view team-b-ops -n m10-b-dev --rolebinding-name=team-b-ops-view
oc $KD adm policy add-role-to-group view team-b-ops -n m10-b-prod --rolebinding-name=team-b-ops-view
sed 's/namespace: m10-a-prod/namespace: m10-b-prod/' "$REPO/lab-10-03/role-deployer.yaml" | oc $KD apply -f -
oc $KD adm policy add-role-to-group deployer team-b-ops -n m10-b-prod --role-namespace=m10-b-prod --rolebinding-name=team-b-ops-deployer
oc $KD create sa ci-deployer -n m10-b-prod
oc $KD adm policy add-role-to-user deployer -z ci-deployer -n m10-b-prod --role-namespace=m10-b-prod --rolebinding-name=ci-deployer-deployer
```

`deniz` (`admin`) `deployer` Role'ünü oluşturabilir, çünkü kurallarının hepsi `admin`'de vardır (yetki yükseltme engeline takılmaz). Provada `role.rbac.authorization.k8s.io/deployer created` ve iki bağ da `deniz` ile kuruldu (`images/LAB-10-08-g4.png`). `deniz`'in **yapamadıkları**: kota/`LimitRange` değiştirmek, namespace etiketi, `ClusterResourceQuota`, `self-provisioner` bağı, kullanıcı/grup. `auditors-view` şablondan gelir.

**G5 — sınırlar:**

```bash
cat <<'EOF' | oc apply -f -
apiVersion: quota.openshift.io/v1
kind: ClusterResourceQuota
metadata:
  name: m10-team-b
  labels:
    course: m10
spec:
  selector:
    labels:
      matchLabels:
        team: b
  quota:
    hard:
      pods: "12"
      requests.cpu: 1500m
EOF
TOKEN=$(oc create token ci-deployer -n m10-b-prod --duration=10m)
curl -s -o /dev/null -w '%{http_code}\n' -H "Authorization: Bearer $TOKEN" --cacert ~/m10/kc/ca.crt https://api.crc.testing:6443/apis/apps/v1/namespaces/m10-b-prod/deployments
curl -s -o /dev/null -w '%{http_code}\n' -H "Authorization: Bearer $TOKEN" --cacert ~/m10/kc/ca.crt https://api.crc.testing:6443/api/v1/namespaces/m10-b-prod/secrets
unset TOKEN
```

Beklenen: `200`, `403` (provada aynı: `images/LAB-10-08-g5-token.png`). Provada `ClusterResourceQuota` bloğu prova düzeneğinin bir kabuk hatası yüzünden asıl akışta çalışmadı; aynı YAML sıfırlamadan sonra iki boş `team=b` namespace üzerinde ek provada uygulandı: `Namespace Selector: ["m10-b-prod" "m10-b-dev"]`, tek bir 50m Pod ile `pods 1/12`, `requests.cpu 50m/1500m` (`images/LAB-10-08-g5-crq.png`). Ekip kotası iki projenin şablon kotalarının toplamından (20 Pod, 2 CPU isteği) **küçük** olmalı; aksi halde hiçbir zaman devreye girmez ve "ekip toplamı" sınırı anlamsız kalır.

**G6 — ağ:**

```bash
oc $KD apply -n m10-b-prod -f "$REPO/lab-10-06/netpol-test.yaml"
oc $KD run client -n m10-b-dev --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
oc $KD wait --for=condition=Ready pod/client -n m10-b-dev --timeout=120s
oc $KD rollout status deployment/echo -n m10-b-prod --timeout=180s
oc $KD exec -n m10-b-prod client -- curl -s -m 3 http://echo.m10-b-prod.svc:8080/hostname; echo
oc $KD exec -n m10-b-dev client -- curl -s -m 3 http://echo.m10-b-prod.svc:8080/hostname || echo "blocked"
curl -s -m 5 "http://$(oc get route echo -n m10-b-prod -o jsonpath='{.spec.host}')/hostname"; echo
```

Pod'lar ekip kotasına sayılır (`echo` + iki `client` = 3 Pod; şablon `LimitRange`'i her birine 50m istek ekler). Provada: aynı projeden `echo-c5c69bbb6-prf6s`, `m10-b-dev`'den `command terminated with exit code 28` + `blocked`, Route üzerinden (20 saniye bekledikten sonra) yine Pod adı (`images/LAB-10-08-g6.png`). G1 için `images/LAB-10-08-g1.png`, G2 için `images/LAB-10-08-g2.png`.

**G7 — belge (model "bilinen açıklar"):**

- Şablon isteyen kullanıcıya kişisel `admin` verir; NaaS sürecinde lider bunu grup bağıyla değiştirir (el ile adım; GitOps ile otomatikleşecek, M29).
- Kullanıcılar ve gruplar HTPasswd'de ve cluster içinde elle yönetiliyor; kurumsal IdP ve grup eşitlemesi M31.
- NetworkPolicy yalnızca giriş (ingress) yönünü sınırlıyor; çıkış (egress) ve internete erişim açık (M14).
- PSA `restricted` yalnızca uyarı/denetim modunda; SCC dışında bir Pod sıkılaştırması yok (M33-A).
- `PriorityClass` kullanımı sınırlanmamış (M32).
- Kota profilleri tek ("küçük"); "orta" profil süreci el ile (Challenge 1).

**Ek görevler (labdaki Challenge):**

1. "Orta" profil: `kubeadmin` `m10-b-prod`'daki `naas-compute` kotasını yamalar (`oc patch quota naas-compute -n m10-b-prod --type=merge -p '{"spec":{"hard":{"pods":"20","requests.cpu":"2"}}}'`). Yalnızca cluster-admin (proje `admin`'i kotayı değiştiremez). Ekip kotası (`m10-team-b`) yine üst sınırdır.
2. Offboarding `elif`: `oc --kubeconfig ~/m10/kc/elif logout`; `oc adm groups remove-users team-b-dev elif`; `htpasswd -D ~/m10/work/users.htpasswd elif` + `oc set data …`; `oc delete user elif`; `oc delete identity developer:elif`. Sonra madde 1 → yalnızca `burak`, `deniz`; madde 2 → `team-b-dev` boş; madde 8 `--as=elif --as-group=team-b-dev` hâlâ `yes` döner (bürünme grup üyeliğini sormaz; `--as-group` verildi). Bu, bürünmenin sınırını gösteren iyi bir tartışma noktasıdır: gerçek girişle `elif` artık giremez.
3. Egress: `m10-b-dev`'deki Pod internete çıkabilir (politikalar yalnızca `Ingress` türünde). Provada `oc exec -n m10-b-dev client -- curl -s -m 5 -o /dev/null -w '%{http_code}\n' https://registry.k8s.io/v2/` → `401`: HTTP yanıtı geldi, yani bağlantı kuruldu (401 yalnızca kimlik doğrulama istendiğini gösterir; `images/LAB-10-08-challenge-3.png`). Belgeye "Bilinen açık: çıkış trafiği sınırsız; veri sızdırma riski; M14'te `EgressFirewall`/egress NetworkPolicy ile kapatılacak" diye yazılır.

## 9. Mülakat soruları (README 14) — model yanıtlar

1. **`Role` / `ClusterRole` ve `ClusterRole` + `RoleBinding`:** `Role` bir namespace'te tanımlanır ve yalnızca orada kullanılabilir; `ClusterRole` cluster kapsamlıdır ve hem cluster kapsamlı kaynakları (node, namespace) tanımlayabilir hem de birçok projede tekrar kullanılabilir. Yetkinin kapsamını rolün kendisi değil **rol bağlaması** (RoleBinding) belirler: `ClusterRole` bir `RoleBinding` ile bağlanınca yalnızca o projede geçerlidir. En sık desen budur, çünkü `edit`, `view`, `admin` gibi standart rolleri her projede yeniden yazmadan, yetkiyi namespace'le sınırlı tutarak verir. `ClusterRoleBinding` yalnızca bilinçli cluster geneli yetki için kullanılır.
2. **SCC ve PSA:** SCC OpenShift'in, Pod'u oluşturan kullanıcının ve SA'nın erişebildiği kısıt kümelerinden birini seçip Pod'u doğrulayan **ve gerekirse değiştiren** kabul denetimidir; erişim RBAC `use` fiiliyle verilir. PSA Kubernetes'in namespace etiketleriyle çalışan, Pod'u bir profile göre kabul eden/uyaran/denetleyen denetimidir; değiştirmez. OpenShift'te genel olarak PSA `privileged` enforce, `restricted` warn/audit modundadır; asıl engelleyici SCC'dir ve etiket eşitleyici namespace'in SA'larının SCC izinlerine göre warn/audit etiketlerini ayarlar.
3. **Kota var, Deployment var, Pod yok:** Deployment'ı oluşturmak kotaya takılmaz; Pod'u ReplicaSet denetleyicisi oluşturur ve ret ReplicaSet'in olaylarına düşer. Sıra: `oc get deploy` (READY 0/N) → `oc describe rs -l app=…` veya `oc get events --field-selector reason=FailedCreate` → ileti `exceeded quota` mı (`oc describe quota`), `must specify limits` mi (`LimitRange` yok), SCC reddi mi? Cluster kotası varsa `AppliedClusterResourceQuota`.
4. **SA token'ını dar tutmak:** Kısa ömürlü, hedef kitlesi belirli, mümkünse bir nesneye bağlı sınırlı token (`oc create token --duration --audience --bound-object-…`; Pod'larda projected token); süresiz Secret token'ı oluşturmamak; SA'ya yalnızca hedef projede, yalnızca gereken fiillerle rol (`deployer` gibi); `default` SA'yı kullanmamak, iş yüküne özel SA; token'ı log/ekrana basmamak; gerekmiyorsa `automountServiceAccountToken: false`.
5. **Bir kullanıcı bir işlemi neden yapabiliyor?** `oc auth can-i <fiil> <kaynak> -n <proje> --as=<kullanıcı> --as-group=<gruplar>` ile durumu doğrularsınız; `oc adm policy who-can <fiil> <kaynak> -n <proje>` ile hangi kullanıcı/grupların izinli olduğunu görürsünüz; kullanıcının gruplarını bulur (`oc get groups`), projedeki ve cluster'daki rol bağlamalarını süzer (`oc get rolebindings -n …`, `oc get clusterrolebindings -o jsonpath=…`), ilgili rolü `oc describe clusterrole` ile okursunuz. Sanal grupları (`system:authenticated`, `system:authenticated:oauth`) unutmayın; "kim kurdu" sorusu denetim günlüğüne gider.
6. **Root isteyen üçüncü taraf image'ı:** Önce üreticiden root gerektirmeyen bir sürüm veya Red Hat sertifikalı bir image isteyin; image'ı kendiniz türetebiliyorsanız dosya izinlerini grup 0'a uyarlayın ve rastgele UID ile çalıştırın. Mümkün değilse özel bir SA oluşturun ve yalnızca ona, yalnızca o projede en dar SCC'yi (sabit non-root UID için `nonroot-v2`, gerçekten root gerekiyorsa `anyuid`) RBAC `use` ile verin; kararı ve gerekçesini belgeleyin. Asla `default` SA'ya `anyuid` veya herhangi bir SA'ya `privileged` vermeyin.
