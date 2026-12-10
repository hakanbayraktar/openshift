# `oc` Hızlı Başvuru

Bu sayfa kurs boyunca kullanılan `oc` komutlarını konu başlıklarına göre tek yerde toplar. Bir komutun ayrıntılı açıklaması ve neden öyle kullanıldığı, sağ sütunda verilen modülün ders notundadır. Sayfa M10 Blok A ile birlikte yazıldı; sonraki modüller yeni başlıklar ekler.

- Komutlar OpenShift 4.22 ve 5.0 (`oc` istemcisi cluster sürümüyle eşleşmeli: `eval $(crc oc-env)`) için yazılmıştır.
- **(CA)** işaretli komutlar cluster-admin yetkisi ister; Developer Sandbox'ta çalışmaz.
- Büyük harfli sözcükler (`PROJE`, `AD`, `KULLANICI`) yer tutucudur.
- Parola ve token içeren hiçbir çıktı paylaşılan ekranda gösterilmez, dosyaya veya kanıta yazılmaz.

## İçindekiler

1. Bağlanma, kimlik ve bağlamlar
2. Keşif: API ve kaynaklar
3. Okuma ve çıktı biçimleri
4. Seçiciler ve sıralama
5. Değiştirme
6. Teşhis
7. Yetki: RBAC ve kimliğe bürünme
8. Kullanıcılar, gruplar, kimlik sağlayıcı
9. ServiceAccount ve token
10. SCC ve Pod güvenliği
11. Kota ve sınırlar
12. Projeler ve self-servis
13. Pod yerleşimi
14. Cluster sağlığı

---

## 1. Bağlanma, kimlik ve bağlamlar

| Komut | Ne yapar | Modül |
|---|---|---|
| `oc login -u KULLANICI https://api.crc.testing:6443` | Parolayı sorar, token alır, kubeconfig'e yazar | M06 |
| `oc login -u KULLANICI --server=URL --certificate-authority=ca.crt --kubeconfig=DOSYA` | Girişi ayrı bir kubeconfig dosyasına yazar; mevcut oturum değişmez | M10 |
| `oc whoami` · `oc whoami --show-server` · `oc whoami --show-context` | Kim, hangi sunucu, hangi bağlam | M06 |
| `oc logout` | Token'ı sunucuda geçersiz kılar (dosyayı silmek kılmaz) | M06, M10 |
| `oc config get-contexts` · `oc config use-context AD` | Bağlamları listeler / değiştirir | M06, M10 |
| `oc config current-context` | Etkin bağlam | M10 |
| `oc project` · `oc project PROJE` · `oc project -q` | Etkin proje / değiştir / yalnızca adı | M06 |
| `oc --kubeconfig=DOSYA …` | Komutu başka bir kubeconfig ile çalıştırır | M10 |
| `oc completion bash > ~/.oc-completion && echo 'source ~/.oc-completion' >> ~/.bashrc` | Sekme tamamlama | M10 |

> **Uyarı:** `oc whoami -t` token'ı yazar; token paroladır. `oc config view --raw` kubeconfig'i sertifika ve token'larıyla yazar.

## 2. Keşif: API ve kaynaklar

| Komut | Ne yapar | Modül |
|---|---|---|
| `oc api-resources` · `oc api-resources --api-group=apps` | Kaynak türleri, kısa adları, namespace'li mi | M09 |
| `oc api-resources --namespaced=false` | Cluster kapsamlı kaynaklar | M09, M10 |
| `oc explain deployment.spec.template.spec.securityContext` | Alanın belgesi (şemadan) | M04, M09 |
| `oc api-versions` | API grupları ve sürümleri | M09 |

## 3. Okuma ve çıktı biçimleri

| Komut | Ne yapar | Modül |
|---|---|---|
| `oc get KAYNAK -o wide` | Ek sütunlar (node, IP, rol bağlaması özneleri) | M04 |
| `oc get KAYNAK AD -o yaml` · `-o json` | Nesnenin tamamı | M04 |
| `oc get KAYNAK -o name` | `tür/ad` listesi (betiklerde) | M08 |
| `oc get pods -o custom-columns='POD:.metadata.name,NODE:.spec.nodeName'` | Kendi sütunlarınız | M10 |
| `oc get pods -o jsonpath='{.items[*].metadata.name}'` | Serbest biçimli şablon | M06, M10 |
| `oc get pods -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.phase}{"\n"}{end}'` | Her öğe için satır | M10 |
| `-o jsonpath='{.metadata.annotations.openshift\.io/scc}'` | Noktalı anahtar adını kaçırma | M10 |
| `-o jsonpath='{.items[?(@.spec.nodeName=="crc")].metadata.name}'` | Süzgeç | M10 |
| `-o jsonpath='{.status.conditions[?(@.type=="Available")].status}'` | Koşul okuma | M09, M10 |
| `oc get KAYNAK --show-labels` · `-L anahtar` | Etiketleri gösterir / etiketi sütun yapar | M04, M10 |
| `oc describe KAYNAK AD` | İnsan için özet + olaylar | M04, M08 |
| `oc get all` | Yaygın iş yükü kaynakları (her şey **değil**) | M04 |

## 4. Seçiciler ve sıralama

| Komut | Ne yapar | Modül |
|---|---|---|
| `-l app=web` · `-l 'team in (a,b)'` · `-l '!course'` | Etiket seçici | M04, M10 |
| `--field-selector status.phase=Pending` | Alan seçici (yalnızca desteklenen alanlar) | M08, M10 |
| `--field-selector reason=FailedScheduling` (olaylarda) | Belirli nedenli olaylar | M10 |
| `-A` · `--all-namespaces` | Bütün namespace'ler **(CA veya geniş okuma yetkisi)** | M09, M10 |
| `--sort-by=.metadata.creationTimestamp` | Sıralama | M08, M10 |
| `oc get events --sort-by=.lastTimestamp` | Olayları zamana göre | M08 |

## 5. Değiştirme

| Komut | Ne yapar | Modül |
|---|---|---|
| `oc apply -f dosya.yaml` · `oc apply -k dizin/` | Bildirimsel uygula (Kustomize: `-k`) | M04, M08 |
| `oc diff -f dosya.yaml` | Cluster ↔ dosya farkı | M10 |
| `oc apply -f dosya.yaml --dry-run=server` | Sunucuda (admission dahil) sına, kaydetme | M09, M10 |
| `oc create deployment AD --image=… --dry-run=client -o yaml` | YAML iskeleti üret | M04, M10 |
| `oc patch KAYNAK AD --type=merge -p '{"spec":{"replicas":2}}'` | Birleştirme yaması; `null` alanı siler | M10 |
| `oc patch KAYNAK AD --type=json -p '[{"op":"add","path":"/metadata/labels/a~1b","value":"x"}]'` | JSON yaması (`/` → `~1`) | M10 |
| `oc set resources deployment/AD --requests=cpu=100m,memory=64Mi --limits=cpu=200m,memory=128Mi` | İstek/sınır | M08, M10 |
| `oc set env deployment/AD ANAHTAR=değer` · `--from=secret/AD` | Ortam değişkeni | M08 |
| `oc set serviceaccount deployment/AD SA` | Pod şablonuna SA yaz | M10 |
| `oc set data secret/AD --from-file=ANAHTAR=dosya` | Secret'ın tek anahtarını değiştir | M10 |
| `oc label KAYNAK AD anahtar=değer` · `anahtar-` | Etiket ekle / kaldır | M04, M10 |
| `oc annotate KAYNAK AD anahtar=değer` · `anahtar-` | Annotation ekle / kaldır | M08 |
| `oc scale deployment/AD --replicas=3` | Kopya sayısı | M04 |
| `oc rollout status\|history\|undo\|restart deployment/AD` | Rollout yönetimi | M07 |
| `oc delete KAYNAK -l course=m10 --ignore-not-found` | Etiketle toplu silme | M10 |

> **Uyarı:** `oc get … -o yaml | oc apply -f -` sunucu alanlarını (`status`, `resourceVersion`, `managedFields`) taşır; kalıcı tanım için temiz YAML yazın.

## 6. Teşhis

| Komut | Ne yapar | Modül |
|---|---|---|
| `oc logs POD` · `-c CONTAINER` · `--previous` · `-f` | Container logları | M08 |
| `oc logs deployment/AD` | Deployment'ın bir Pod'unun logu | M08 |
| `oc exec POD -- komut` · `oc rsh POD` | Pod içinde komut / kabuk | M08 |
| `oc debug deployment/AD` | Pod'un hata ayıklama kopyası | M08 |
| `oc debug node/AD -- chroot /host komut` **(CA)** | Node'da teşhis | M09 |
| `oc describe rs -l app=AD` | Pod oluşmuyorsa (kota/SCC reddi) | M08, M10 |
| `oc get events --field-selector reason=FailedCreate` | ReplicaSet'in Pod oluşturma retleri | M10 |
| `oc extract secret/AD --keys=ANAHTAR --to=DİZİN --confirm` · `--to=-` | Secret/ConfigMap içeriğini dosyaya / ekrana | M10 |
| `oc adm inspect co/AD --dest-dir=DİZİN` **(CA)** | Tanılama verisi topla | M09 |
| `oc adm top pods` · `oc adm top nodes` | Kaynak tüketimi (metrik gerekir) | M10-B |

## 7. Yetki: RBAC ve kimliğe bürünme

| Komut | Ne yapar | Modül |
|---|---|---|
| `oc auth can-i FİİL KAYNAK -n PROJE` | Bu işlemi yapabilir miyim? | M06, M10 |
| `oc auth can-i get pods --subresource=log -n PROJE` | Alt kaynak | M10 |
| `oc auth can-i --list -n PROJE` | Projedeki bütün izinlerim | M06, M10 |
| `oc auth can-i FİİL KAYNAK -n PROJE --as=KULLANICI --as-group=GRUP` | Başkası adına sor **(CA: `impersonate`)** | M10 |
| `--as=system:serviceaccount:PROJE:SA` | SA adına sor | M10 |
| `oc adm policy who-can FİİL KAYNAK -n PROJE` | Bunu kimler yapabilir? | M10 |
| `oc adm policy add-role-to-user ROL KULLANICI -n PROJE` | Projede `RoleBinding` | M06, M10 |
| `oc adm policy add-role-to-group ROL GRUP -n PROJE --rolebinding-name=AD` | Gruba, adlandırılmış rol bağlaması | M10 |
| `oc adm policy add-role-to-group ROL GRUP -n PROJE --role-namespace=PROJE` | `ClusterRole` değil projedeki `Role` | M10 |
| `oc adm policy add-role-to-user ROL -z SA -n PROJE` | SA'ya rol | M10 |
| `oc adm policy add-cluster-role-to-user\|group ROL ÖZNE` **(CA)** | `ClusterRoleBinding`: **bütün cluster** | M10 |
| `oc adm policy remove-role-from-user\|group ROL ÖZNE -n PROJE` | Rol bağlamasından çıkar | M10 |
| `oc adm policy remove-cluster-role-from-user\|group ROL ÖZNE` **(CA)** | Cluster rol bağlamasından çıkar | M10 |
| `oc create role AD --verb=get,list --resource=pods -n PROJE` | Proje rolü | M10 |
| `oc create clusterrole AD --verb=get,list --resource=resourcequotas` **(CA)** | Cluster rolü | M10 |
| `oc create rolebinding AD --clusterrole=view --group=GRUP -n PROJE` | Rol bağlaması (doğrudan) | M10 |
| `oc get roles,rolebindings -n PROJE -o wide` | Projedeki roller ve rol bağlamaları | M06, M10 |
| `oc get clusterroles,clusterrolebindings` **(CA)** | Cluster rolleri ve rol bağlamaları | M10 |
| `oc describe clusterrole edit` | Rolün kuralları | M10 |
| `oc create clusterrolebinding AD --clusterrole=sudoer --user=KULLANICI` **(CA)** | `system:admin`'e bürünme izni | M10 |

> **Not:** `--as` yetkilendirmeyi sınar, kimlik doğrulamayı sınamaz. Kubernetes bürünülen kullanıcıya yalnızca `system:authenticated` grubunu ekler; grup yetkisi için `--as-group` verin.

## 8. Kullanıcılar, gruplar, kimlik sağlayıcı

| Komut | Ne yapar | Modül |
|---|---|---|
| `oc get users` · `oc get identities` · `oc get groups` **(CA)** | Kimlik nesneleri (`User` yalnızca ilk girişten sonra) | M10 |
| `oc adm groups new GRUP KULLANICI…` **(CA)** | Grup oluştur | M10 |
| `oc adm groups add-users\|remove-users GRUP KULLANICI…` **(CA)** | Üye ekle / çıkar | M10 |
| `oc delete user AD` · `oc delete identity SAĞLAYICI:AD` **(CA)** | Silinen kullanıcının kalıntıları | M10 |
| `oc get oauth cluster -o yaml` **(CA)** | Kimlik sağlayıcı yapılandırması | M10 |
| `oc extract secret/htpass-secret -n openshift-config --keys=htpasswd --to=DİZİN` **(CA)** | HTPasswd yedeği (dosya parola özeti taşır) | M10 |
| `printf '%s\n' "$PAROLA_DEGISKENI" \| htpasswd -B -i DOSYA KULLANICI` | Kullanıcı ekle/güncelle (parola stdin'den) | M10 |
| `htpasswd -D DOSYA KULLANICI` | Kullanıcı sil | M10 |
| `oc set data secret/htpass-secret -n openshift-config --from-file=htpasswd=DOSYA` **(CA)** | HTPasswd'yi uygula (anahtar adı `htpasswd`) | M10 |
| `oc get co authentication` | Yayılım bitti mi | M10 |

> **Uyarı:** `htpasswd -c` dosyayı sıfırlar; mevcut kullanıcıları siler. Parolayı komut satırı argümanı olarak (`-b`) vermeyin.

## 9. ServiceAccount ve token

| Komut | Ne yapar | Modül |
|---|---|---|
| `oc create sa AD -n PROJE` | ServiceAccount | M04, M10 |
| `oc get sa -n PROJE` | SA'lar | M10 |
| `TOKEN=$(oc create token SA -n PROJE --duration=10m)` | Kısa ömürlü token (en az 10 dk); ekrana basmayın | M10 |
| `oc create token SA --audience=AD --bound-object-kind=Pod --bound-object-name=POD` | Hedef kitleli / nesneye bağlı token | M10 |
| `curl -s -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $TOKEN" --cacert ca.crt https://api.crc.testing:6443/api/v1/namespaces/PROJE/pods` | Token'la API çağrısı (yalnızca durum kodu) | M10 |
| `unset TOKEN` | İş bitince değişkeni sil | M10 |

## 10. SCC ve Pod güvenliği

| Komut | Ne yapar | Modül |
|---|---|---|
| `oc get scc` **(CA)** | SCC listesi, öncelik, stratejiler | M10 |
| `oc get pod AD -o jsonpath='{.metadata.annotations.openshift\.io/scc}'` | Pod hangi SCC ile kabul edildi | M07, M10 |
| `oc get namespace PROJE -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}'` | Projenin UID aralığı | M07, M10 |
| `oc adm policy scc-subject-review -u system:serviceaccount:PROJE:SA -f pod.yaml` | Bu Pod'u bu SA hangi SCC ile oluşturabilir? (`-u` olmadan soru sizin adınıza sorulur) | M10 |
| `oc adm policy scc-review -z SA -f pod.yaml` | Hangi SA bu Pod'u oluşturabilir? | M10 |
| `oc create role use-scc-anyuid --verb=use --resource=scc --resource-name=anyuid -n PROJE` **(CA)** | SCC'yi RBAC ile verme (tercih) | M10 |
| `oc adm policy add-scc-to-user SCC -z SA -n PROJE` **(CA)** | Kısa yol; `-n` yoksa `ClusterRoleBinding` | M10 |
| `oc get namespace PROJE --show-labels \| tr ',' '\n' \| grep pod-security` | PSA etiketleri | M10 |

> **Uyarı:** `default` SA'ya SCC vermeyin; `privileged` SCC'yi uygulama SA'larına vermeyin.

## 11. Kota ve sınırlar

| Komut | Ne yapar | Modül |
|---|---|---|
| `oc get quota,limitrange -n PROJE` | Proje sınırları | M06, M10 |
| `oc describe quota -n PROJE` | Kullanılan / sınır | M06, M10 |
| `oc create quota AD --hard=pods=10,requests.cpu=1 -n PROJE` **(CA)** | Proje kotası | M10 |
| `oc create clusterquota AD --project-label-selector=team=a --hard=pods=8` **(CA)** | Ekip toplam kotası | M10 |
| `oc create clusterquota AD --project-annotation-selector=openshift.io/requester=KULLANICI --hard=pods=10` **(CA)** | Kullanıcı başına toplam | M10 |
| `oc get clusterresourcequota` **(CA)** · `oc describe appliedclusterresourcequota -n PROJE` | Cluster kotası / projedeki yansıması | M10 |

## 12. Projeler ve self-servis

| Komut | Ne yapar | Modül |
|---|---|---|
| `oc new-project AD --display-name='…' --description='…'` | `ProjectRequest` (şablon uygulanır) | M06, M10 |
| `oc adm new-project AD --node-selector='anahtar=değer'` **(CA)** | Doğrudan proje, varsayılan node seçicili | M10 |
| `oc create namespace AD` **(CA)** | Kubernetes yolu: şablon **uygulanmaz** | M10 |
| `oc adm create-bootstrap-project-template -o yaml > template.yaml` | Yerleşik proje şablonu | M10 |
| `oc process --local -f template.yaml -p PROJECT_NAME=x -o yaml` | Şablonu yerelde işle (sınama) | M10 |
| `oc create -f template.yaml -n openshift-config` **(CA)** | Şablonu yükle | M10 |
| `oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":{"name":"project-request"}}}'` **(CA)** | Şablonu etkinleştir | M10 |
| `oc patch project.config.openshift.io cluster --type=merge -p '{"spec":{"projectRequestTemplate":null}}'` **(CA)** | Şablonu devre dışı bırak | M10 |
| `oc describe clusterrolebinding.rbac self-provisioners` **(CA)** | Kim proje açabilir | M10 |

## 13. Pod yerleşimi

| Komut | Ne yapar | Modül |
|---|---|---|
| `oc label node AD anahtar=değer` · `anahtar-` **(CA)** | Node etiketi ekle / kaldır | M10 |
| `oc adm taint nodes AD anahtar=değer:NoSchedule` · `…:NoSchedule-` **(CA)** | Taint ekle / kaldır (tek node'da yapmayın) | M10 |
| `oc describe node AD \| grep -A3 '^Taints:'` | Node taint'leri | M10 |
| `oc get events --field-selector reason=FailedScheduling` | Neden `Pending`? | M08, M10 |
| `oc get priorityclasses` | Öncelik sınıfları | M10 |
| `oc get pdb -n PROJE` · `oc get poddisruptionbudget -A` | `ALLOWED DISRUPTIONS` | M10, M19 |
| `oc adm cordon\|uncordon\|drain NODE` **(CA)** | Node bakımı (tek node'da drain yapmayın) | M19 |

## 14. Cluster sağlığı

| Komut | Ne yapar | Modül |
|---|---|---|
| `oc get clusterversion` | Sürüm ve güncelleme durumu | M09 |
| `oc get co` · `oc get co --no-headers \| awk '$3!="True" \|\| $5!="False"'` | ClusterOperator'lar / yalnızca sağlıksızlar | M09, M10 |
| `oc get nodes -o wide` | Node'lar | M04, M09 |
| `oc get --raw '/readyz?verbose'` **(CA)** | API sunucusu hazırlık denetimleri | M09 |
| `oc adm node-logs NODE --path=…` **(CA)** | Node günlükleri | M09 |
| `oc --kubeconfig ~/.crc/machines/crc/kubeconfig whoami` | OpenShift Local acil erişim (`system:admin`); dosyayı paylaşmayın | M10 |

---

Kaynak: `openshift-docs` CLI başvurusu (`cli_reference/openshift_cli/`) ve `openshift/oc` `release-4.22` kaynak kodu; komutların ayrıntılı doğrulama durumu ilgili modülün "Kaynaklar" ve lab "Doğrulama Durumu" bölümlerindedir. Son güncelleme: 2026-12-10 (M10 Blok A).
