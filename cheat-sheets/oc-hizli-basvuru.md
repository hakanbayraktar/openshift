# oc Hızlı Başvuru

Lablarda en çok kullanılan `oc` komutları, konu sırasıyla. Köşeli parantezli değerleri kendi adlarınızla değiştirin.

## Bağlantı ve Proje

| İş | Komut |
|---|---|
| Giriş (OpenShift Local) | `oc login -u developer https://api.crc.testing:6443` |
| Kim, hangi cluster | `oc whoami` · `oc whoami --show-server` · `oc whoami --show-console` |
| Proje aç / geç / sil | `oc new-project <ad>` · `oc project <ad>` · `oc delete project <ad>` |
| Projeleri listele | `oc projects` |
| Kaynak türleri ve alanlar | `oc api-resources` · `oc explain deployment.spec.strategy` |

## Uygulama Çalıştırma

| İş | Komut |
|---|---|
| Pod | `oc run <ad> --image=<image>` |
| Deployment | `oc create deployment <ad> --image=<image> --port=8080` |
| Git'ten S2I | `oc new-app python~<git-url> --name=<ad>` |
| Service | `oc expose deployment/<ad> --port=8080` |
| HTTP Route | `oc expose service/<ad>` |
| HTTPS Route | `oc create route edge <ad> --service=<ad>` |
| Route adresi | `oc get route <ad> -o jsonpath='{.spec.host}'` |
| YAML uygula / sil | `oc apply -f <dosya>` · `oc delete -f <dosya>` |

## İnceleme

| İş | Komut |
|---|---|
| Her şey | `oc get all` |
| Ayrıntı ve olaylar | `oc describe pod/<ad>` · `oc get events --sort-by=.lastTimestamp` |
| Log | `oc logs deployment/<ad>` · `oc logs -f bc/<ad>` · `oc logs <pod> --previous` |
| Pod içine gir | `oc rsh deployment/<ad>` · `oc exec <pod> -- <komut>` |
| Yerel porta yönlendir | `oc port-forward deployment/<ad> 8080:8080` |
| Çöken Pod'u kopyadan incele | `oc debug deployment/<ad>` |
| İzle | `oc get pods -w` |
| Belirli alanı oku | `oc get pod <ad> -o jsonpath='{.status.phase}'` |

## Sürüm ve Ölçek

| İş | Komut |
|---|---|
| Ölçekle | `oc scale deployment/<ad> --replicas=3` |
| Image değiştir | `oc set image deployment/<ad> <container>=<image>` |
| Rollout izle / geçmiş / geri al | `oc rollout status deployment/<ad>` · `oc rollout history deployment/<ad>` · `oc rollout undo deployment/<ad>` |
| Yeniden başlat | `oc rollout restart deployment/<ad>` |
| HPA | `oc autoscale deployment/<ad> --min=1 --max=5 --cpu=50%` |
| Anlık kullanım | `oc adm top pods` |
| Yeni build | `oc start-build <ad> --follow` |

## Ayar ve Veri

| İş | Komut |
|---|---|
| ConfigMap | `oc create configmap <ad> --from-literal=KEY=value` |
| Secret | `oc create secret generic <ad> --from-literal=KEY=value` |
| Ortam değişkeni olarak ver | `oc set env deployment/<ad> --from=configmap/<ad>` |
| Request / limit | `oc set resources deployment/<ad> --requests=cpu=50m,memory=64Mi --limits=memory=128Mi` |
| Probe | `oc set probe deployment/<ad> --readiness --get-url=http://:8080/healthz` |
| PVC listesi | `oc get pvc` · `oc get storageclass` |

## Image, Build ve Job

| İş | Komut |
|---|---|
| Dış image'ı ImageStream'e al | `oc import-image <is>:<tag> --from=<registry>/<image>:<tag> --confirm` |
| Etiketi taşı (terfi, geri alma) | `oc tag <is>:<kaynak> <is>:<hedef>` |
| ImageStream etiketlerini listele | `oc get istag` |
| Deployment'ı etikete bağla | `oc set triggers deployment/<ad> --from-image=<is>:<tag> -c <container>` |
| Klasörden Containerfile build'i | `oc new-build --name=<ad> --binary --strategy=docker` · `oc start-build <ad> --from-dir=. --follow` |
| Tek seferlik Job | `oc create job <ad> --image=<image> -- <komut>` |
| CronJob'u hemen çalıştır | `oc create job <ad> --from=cronjob/<cronjob>` |
| CronJob'u durdur | `oc patch cronjob <ad> -p '{"spec":{"suspend":true}}'` |
| Job'un bitmesini bekle | `oc wait --for=condition=Complete job/<ad> --timeout=120s` |

## Pipeline, GitOps ve İzleme

| İş | Komut |
|---|---|
| Pipeline'lar ve çalıştırmalar | `tkn pipeline list` · `tkn pipelinerun list` |
| Son çalıştırmanın logu / özeti | `tkn pipelinerun logs --last -f` · `tkn pipelinerun describe --last` |
| Projeyi Argo CD'ye aç | `oc label namespace <proje> argocd.argoproj.io/managed-by=openshift-gitops` |
| Application durumu | `oc get application -n openshift-gitops` |
| Elle senkron | `oc patch application <ad> -n openshift-gitops --type merge -p '{"operation":{"sync":{}}}'` |
| Otomatik senkron + self-heal | `oc patch application <ad> -n openshift-gitops --type merge -p '{"spec":{"syncPolicy":{"automated":{"prune":true,"selfHeal":true}}}}'` |
| CLI ile kurulan Operator'ın Console eklentisi | `oc patch consoles.operator.openshift.io cluster --type=json -p '[{"op":"add","path":"/spec/plugins/-","value":"<eklenti>"}]'` |
| İzleme nesneleri | `oc get servicemonitor,prometheusrule` |

## Yönetici (kubeadmin)

| İş | Komut |
|---|---|
| Node ve operatörler | `oc get nodes` · `oc get clusteroperators` · `oc get clusterversion` |
| Node'a gir (salt okuma) | `oc debug node/<node>` |
| Rol bağla | `oc adm policy add-role-to-user edit <kullanıcı> -n <proje>` |
| Yetki sına | `oc auth can-i create deployments --as=<kullanıcı> -n <proje>` |
| SCC ver (ServiceAccount'a) | `oc adm policy add-scc-to-user anyuid -z <sa> -n <proje>` |
| Pod'un SCC'si | `oc get pod <ad> -o jsonpath='{.metadata.annotations.openshift\.io/scc}'` |
| Kota | `oc describe quota -n <proje>` |

## Sık Görülen Durumlar

| Durum | İlk bakılacak yer |
|---|---|
| `ImagePullBackOff` | `oc describe pod`: image adı ve etiketi |
| `CrashLoopBackOff` | `oc logs <pod> --previous` |
| `Running` ama `0/1` | Readiness probe: `oc describe pod`, Events |
| `Pending` | `oc describe pod`: `FailedScheduling`, kota, PVC |
| `OOMKilled` | Bellek limiti: `oc describe pod`, `Last State` |
| Route "Application is not available" | Service'in endpoint'i var mı: `oc get endpointslices`; birkaç saniye bekleyip yeniden deneyin |
