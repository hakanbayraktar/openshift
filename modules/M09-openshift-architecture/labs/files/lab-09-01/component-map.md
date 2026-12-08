# LAB-09-01 Çalışma Sayfası — Control Plane Bileşen Haritası

Bu sayfayı `~/m09/lab-09-01/` altına kopyalayıp kendi cluster'ınızın çıktılarıyla doldurun. Her hücreye **gözlediğiniz** değeri yazın; gözleyemediğiniz hücreye "gözlenemedi: neden" yazın. Token, parola veya kubeconfig içeriği yazmayın.

## Oturum

| Alan | Değer |
|---|---|
| Tarih | |
| OpenShift Local sürümü (`crc version`) | |
| `oc whoami` | |

## Cluster tabanı (Adım 1)

| Alan | Değer | Komut |
|---|---|---|
| Kubernetes sürümü (`VERSION`) | | `oc get nodes -o wide` |
| RHCOS (`OS-IMAGE`) | | `oc get nodes -o wide` |
| CRI-O (`CONTAINER-RUNTIME`) | | `oc get nodes -o wide` |
| `/readyz` sonucu | | `oc get --raw='/readyz?verbose'` |

## Bileşen tablosu (Adım 2 ve 4)

| # | Bileşen | Operand namespace'i | Çalışma biçimi (statik Pod / Deployment) — kanıt: `OWNER` | Operator namespace'i | `ClusterOperator` adı | Bozulursa ilk belirti |
|---|---|---|---|---|---|---|
| 1 | kube-apiserver | | | | | |
| 2 | etcd | | | | | |
| 3 | kube-scheduler | | | | | |
| 4 | kube-controller-manager | | | | | |
| 5 | openshift-apiserver | | | | | |
| 6 | OAuth API server + OAuth server | | | | | |
| 7 | openshift-controller-manager | | | | | |

Kaç bileşen, kaç ClusterOperator satırı? Neden farklı?

>

## Revizyon (Adım 3)

| Kanıt | Değer |
|---|---|
| `kubeapiserver cluster` → `latestAvailableRevision` | |
| `nodeStatuses` → `currentRevision` | |
| Pod etiketi `revision` | |
| Node'daki son `static-pod-resources/kube-apiserver-pod-N` | |

"`/etc/kubernetes/manifests/kube-apiserver-pod.yaml` dosyasını elle düzenleseydim ne olurdu?"

>

## etcd (Adım 5)

| Alan | Değer |
|---|---|
| Üye sayısı | |
| Lider (`IS LEADER=true` olan uç nokta) | |
| Tolerans (README 5.4 tablosu) | |
| `RAFT TERM` | |

Üç üyede bütün satırların `RAFT INDEX` değeri aynıysa bu ne anlama gelir? Lider düşerse `RAFT TERM` ne olur?

>

## Liderlik ve kalp atışı (Adım 6)

| `Lease` | Namespace | `HOLDER` |
|---|---|---|
| kube-scheduler | | |
| kube-controller-manager | | |
| node | `kube-node-lease` | |

Üç control plane'de kaç aday olurdu, lider düşerse ne olur?

>

## Toplanmış API'ler (Adım 7)

| API grubu | Sunan Service (`namespace/ad`) |
|---|---|
| `route.openshift.io` | |
| `oauth.openshift.io` | |
| `user.openshift.io` | |

`openshift-apiserver` Pod'ları çökseydi `oc get pods`, `oc get routes`, `oc get users` çalışır mıydı? Neden?

>
