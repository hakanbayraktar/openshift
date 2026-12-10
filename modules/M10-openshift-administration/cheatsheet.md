# M10 — Hızlı Not Sayfası

M10 komutları iki bloktur ve her blok tek yazdırılabilir sayfadır. Yalnızca M10'da öğretilen komutlar vardır. **(CA)** = cluster-admin (`kubeadmin`) gerekir; işaretsiz komutlar kendi projenizde developer ile çalışır. Değişkenler: `PROJECT` (proje), `NODE` (node adı), `FILES` (lab manifest dizini), `M10_PW` (lab parolası; yalnızca kabuk belleğinde). OpenShift Local'da `kubeadmin` ile `oc whoami` çıktısı `kubeadmin`'dir (gerçek kurulumda `kube:admin`).

## Blok A — Kiracı Yönetimi

### 1. Çıktı, değişiklik, kimliğe bürünme

| Komut | Ne yapar |
|---|---|
| `oc get pods -A -o custom-columns='NS:.metadata.namespace,POD:.metadata.name,NODE:.spec.nodeName,SCC:.metadata.annotations.openshift\.io/scc'` (CA) | Rapor tablosu; annotation anahtarındaki noktayı `\.` ile kaçırın |
| `oc get deployment web -n "$PROJECT" -o jsonpath='{.spec.replicas}{"\n"}'` | Değişikliği okuyup kanıtlar |
| `oc patch deployment web -n "$PROJECT" --type=merge -p '{"spec":{"replicas":2}}'` | Merge patch; `null` alanı siler |
| `oc patch deployment web -n "$PROJECT" --type=json -p '[{"op":"add","path":"/metadata/annotations/m10.course~1owner","value":"platform-team"}]'` | JSON patch; anahtardaki `/` → `~1` |
| `oc set resources deployment/pause -n "$PROJECT" --requests=cpu=10m,memory=32Mi --limits=cpu=100m,memory=64Mi` | İstek/sınır; yeni rollout başlatır |
| `oc diff -f dosya.yaml` | Cluster ile dosya farkı (`0` = fark yok) |
| `oc get nodes --as=developer` (CA) | Başkasının gözünden bak; `403` kanıtı |

> **Uyarı:** `--as` yetkilendirmeyi sınar, kimlik doğrulamayı sınamaz; yalnızca `system:authenticated` ekler, grup yetkisi için `--as-group` verin. Her kanıtta en az bir kontrol gerçek `oc login` ile yapılır.

### 2. Kimlik: HTPasswd, kullanıcı, grup

| Komut | Ne yapar |
|---|---|
| `oc extract secret/htpass-secret -n openshift-config --keys=htpasswd --to="$HOME/m10/backup" --confirm` (CA) | Yedek (dosya parola özeti taşır; repoya girmez) |
| `[ -n "$(tail -c1 ~/m10/work/users.htpasswd)" ] && echo >> ~/m10/work/users.htpasswd` | Önce son satır sonunu tamamla (OpenShift Local dosyası satır sonsuz gelir; yoksa ekleme son satırı bozar) |
| `printf '%s\n' "$M10_PW" \| htpasswd -B -i ~/m10/work/users.htpasswd ayse` | Kullanıcı ekle; parola standart girdiden |
| `htpasswd -D ~/m10/work/users.htpasswd gecici` | Satırı sil |
| `oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd="$HOME/m10/work/users.htpasswd"` (CA) | Uygula; anahtar adı **`htpasswd`** |
| `oc get pods -n openshift-authentication` · `oc get co authentication` (CA) | Yayılım bitti mi: önce yeni `oauth-openshift` Pod'u, sonra `True False False` (1–3 dk) |
| `oc login -u ayse --server=https://api.crc.testing:6443 --certificate-authority="$HOME/m10/kc/ca.crt" --kubeconfig="$HOME/m10/kc/ayse"` | Gerçek giriş, ayrı kubeconfig |
| `oc adm groups new team-a-dev ayse zeynep` (CA) | Grup; yalnızca ad listesi, yetki vermez |
| `oc adm groups add-users GRUP KULLANICI` · `oc adm groups remove-users GRUP KULLANICI` (CA) | Üye ekle / çıkar |
| `oc delete user gecici` · `oc delete identity developer:gecici` (CA) | Silmenin 2. ve 3. adımı (1. adım dosya) |
| `oc delete oauthaccesstokens --field-selector userName=gecici` (CA) | Kalan token kayıtları (token `User` silindikten sonra ~2 dk daha geçerli kalabilir) |

> **Uyarı:** `htpasswd -c` dosyayı sıfırlar, `kubeadmin` dahil herkesin girişi bozulur. Önce yedek. `User` ilk girişte doğar.

### 3. RBAC: bağla, sor, kanıtla

| Komut | Ne yapar |
|---|---|
| `oc adm policy add-role-to-group edit team-a-dev -n m10-a-dev --rolebinding-name=team-a-dev-edit` | Projede `RoleBinding` (`ClusterRole` + `RoleBinding` = yalnızca o proje) |
| `oc adm policy add-role-to-group deployer team-a-ops -n m10-a-prod --role-namespace=m10-a-prod --rolebinding-name=team-a-ops-deployer` | Projedeki **Role**'e bağla |
| `oc adm policy add-cluster-role-to-group ROL GRUP` (CA) | `ClusterRoleBinding`: **bütün cluster** |
| `oc adm policy remove-role-from-group edit team-a-dev -n m10-a-dev` | Bağdan çıkar |
| `oc create role deployer --verb=get,list,watch,update,patch --resource=deployments.apps -n m10-a-prod` | Proje rolü |
| `oc auth can-i delete deployments -n m10-a-prod --as=zeynep --as-group=team-a-dev` (CA) | Matris hücresini kanıtla |
| `oc auth can-i --list -n m10-a-dev --as=ayse --as-group=team-a-dev` (CA) | Kimliğin projedeki bütün izinleri |
| `oc adm policy who-can delete secrets -n m10-a-prod` (CA) | Bunu kimler yapabilir; listede **kişi adı** = alarm |
| `oc get rolebindings -n m10-a-prod -o wide` · `oc describe clusterrole edit` | Bağları ve rol kurallarını oku |

`admin` kota hariç her şey · `edit` Secret okur, rol/bağ göremez · `view` Secret görmez. `-n` ve `--as-group` unutmak en sık hatadır.

### 4. ServiceAccount ve token

| Komut | Ne yapar |
|---|---|
| `oc create serviceaccount report-reader -n "$PROJECT"` | İş yükü için ayrı SA (`default` kullanmayın) |
| `oc adm policy add-role-to-user view -z report-reader -n "$PROJECT" --rolebinding-name=report-reader-view` | SA'ya rol (`-z` = projedeki SA) |
| `oc set serviceaccount deployment/api-check report-reader -n "$PROJECT"` | Deployment'ı SA ile çalıştır |
| `TOKEN=$(oc create token report-reader -n "$PROJECT" --duration=10m)` | Kısa ömürlü token; en az 10 dk; ekrana basmayın |
| `oc --token="$TOKEN" get pods -n "$PROJECT"` · `unset TOKEN` | Token'la dene; iş bitince sil. Süresi dolan token: `401` |

### 5. SCC (Pod'un node'da yetkisi)

| Komut | Ne yapar |
|---|---|
| `oc get scc` (CA) | SCC listesi; `anyuid` öncelik 10 |
| `oc get pod "$POD" -n "$PROJECT" -o jsonpath='{"scc="}{.metadata.annotations.openshift\.io/scc}{"\n"}'` | Pod hangi SCC ile kabul edildi |
| `oc describe replicaset -l app=legacy-root-app -n "$PROJECT"` | SCC reddi Pod'da değil, ReplicaSet `FailedCreate`'inde |
| `oc adm policy scc-subject-review -n "$PROJECT" -u system:serviceaccount:NS:SA -f pod.yaml` (CA) | Bu Pod'u **bu SA** hangi SCC ile oluşturabilir |
| `oc create role use-scc-anyuid --verb=use --resource=scc --resource-name=anyuid -n "$PROJECT"` (CA) | SCC'yi RBAC `use` ile ver (tercih); ayrı SA'ya bağlayın |
| `oc adm policy add-scc-to-user anyuid -z scc-demo -n "$PROJECT"` (CA) | Kısa yol; **`-n` yoksa `ClusterRoleBinding`** |

> **Uyarı:** `scc-subject-review`'da `-z` kullanmayın (SA kimliğini kurmaz); `-u` olmadan soru sizin (cluster-admin) adınıza sorulur. `default` SA'ya `anyuid`, hiçbir SA'ya `privileged` verilmez. Sıra: image'ı düzelt → özel SA + en dar SCC.

### 6. Kota ve sınırlar

| Komut | Ne yapar |
|---|---|
| `oc describe quota -n m10-quota-a` · `oc describe limitrange -n m10-quota-a` | `Used` / `Hard`; container varsayılan ve `max` |
| `oc apply -n m10-quota-a -f "$FILES/quota-limits.yaml"` (CA) | `ResourceQuota` (proje `admin`'i değiştiremez) |
| `oc create clusterquota m10-team-a --project-label-selector=team=a --hard=pods=8,requests.cpu=1500m` (CA) | Etiketli projelerin **toplamı** |
| `oc describe appliedclusterresourcequota -n m10-quota-b` | Projeden ekip kotasının payı |
| `oc get events -n m10-quota-a --field-selector reason=FailedCreate --sort-by=.lastTimestamp` | Deployment'ta kota reddi (Pod doğrudan oluşturulsaydı ekrana gelirdi) |

Kota izliyor + container değer yazmıyor → `must specify <kaynak> for: <container>`; çözüm `LimitRange` varsayılanı. Kota yalnızca **yeni** oluşturmayı engeller.

### 7. Proje şablonu ve self-servis

| Komut | Ne yapar |
|---|---|
| `oc adm create-bootstrap-project-template -o yaml > ~/m10/lab-10-06/bootstrap.yaml` | Yerleşik şablon (başlangıç noktası) |
| `oc process --local -f "$FILES/project-template.yaml" -p PROJECT_NAME=m10-render-check -p PROJECT_ADMIN_USER=can -p PROJECT_REQUESTING_USER=can -o yaml` | Etkinleştirmeden önce yerelde sına |
| `oc create -f "$FILES/project-template.yaml"` (CA) | Şablonu `openshift-config`'e yükle |
| `oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":{"name":"project-request"}}}'` (CA) | Etkinleştir (`null` = geri al) |
| `oc patch clusterrolebinding.rbac self-provisioners -p '{"subjects": null}'` (CA) | Özneleri boşalt; bağı **silmeyin** |
| `oc patch clusterrolebinding.rbac self-provisioners -p '{"metadata":{"annotations":{"rbac.authorization.kubernetes.io/autoupdate":"false"}}}'` (CA) | Geri doldurulmasını engelle |
| `oc adm policy add-cluster-role-to-group self-provisioner team-a-leads --rolebinding-name=m10-self-provisioners` (CA) | Proje açma yetkisi yalnızca bu gruba |

Şablon yalnızca **yeni** `oc new-project`'lere uygulanır; `oc create namespace` şablonu atlar. Hatalı şablon herkesin `oc new-project`'ini bozar: önce `oc process --local`, ayarın yedeği.

### 8. Pod yerleşimi

| Komut | Ne yapar |
|---|---|
| `oc get events -n m10-sched --field-selector reason=FailedScheduling` | `Pending` Pod neden yerleşemedi |
| `oc label node "$NODE" m10-zone=blue` · `oc label node "$NODE" m10-zone-` (CA) | Node etiketi ekle / kaldır |
| `oc adm new-project m10-sched-ns --node-selector='m10-zone=blue'` (CA) | Proje node seçicisi; kullanıcı kaldıramaz |
| `oc get priorityclasses` · `oc get pdb -n m10-sched` | Öncelik sınıfları; `ALLOWED DISRUPTIONS` |
| `oc describe node "$NODE" \| grep -A3 '^Taints:'` | Node taint'leri (tek node'da taint koymayın) |

Toleration Pod'u **çekmez**, yalnızca izin verir. `required…` anti-affinity filtredir, spread "eşit dağıt" der (tek node'da dağıtmaz). PDB: hazır Pod − `minAvailable` = `ALLOWED DISRUPTIONS`; `0` ise drain bekler.

## Blok B — Platform Servisleri

Blok B sayfası Blok B yazıldığında eklenecek.
