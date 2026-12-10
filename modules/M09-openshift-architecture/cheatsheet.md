# M09 — Hızlı Not Sayfası

OpenShift mimarisini okuma ve kanıt toplama komutları tek sayfada. Yalnızca M09'da öğretilen komutlar vardır. **(CA)** = cluster-admin (`kubeadmin`) gerekir; işaretsiz komutlar kendi projenizde developer ile çalışır. Değişkenler: `NODE` (node adı), `POD`, `PROJECT`, `CO` (ClusterOperator adı), `ETCD_POD`. Bu modülde hiçbir şey değiştirilmez: yalnızca bakılır.

## 1. Cluster sağlığı: ilk dört komut + API

| Komut | Ne yapar |
|---|---|
| `oc get clusterversion` (CA) | Sürüm ve `PROGRESSING`; `True` güncelleme/kurulum sürüyor demektir, arıza değil |
| `oc get co` (CA) | Her ClusterOperator'ın `AVAILABLE` / `PROGRESSING` / `DEGRADED` durumu |
| `oc get nodes -o wide` (CA) | Kubernetes (`VERSION`), RHCOS (`OS-IMAGE`), CRI-O sürümü ve `ROLES` |
| `oc get mcp` (CA) | MachineConfigPool durumu: `UPDATED`, `DEGRADED`, makine sayıları |
| `oc get --raw='/readyz?verbose' \| tail -5` | API sunucusunun hazırlık alt kontrolleri (`[-]` = başarısız) |

## 2. Control plane keşfi

| Komut | Ne yapar |
|---|---|
| `oc get pods -n openshift-kube-apiserver -o custom-columns='NAME:.metadata.name,OWNER:.metadata.ownerReferences[0].kind,PHASE:.status.phase'` (CA) | `OWNER=Node` statik Pod, `ReplicaSet` Deployment, `ConfigMap` installer/pruner |
| `oc get deployments -n openshift-kube-apiserver-operator` (CA) | Operator namespace'i (`-operator`): yöneten taraf; isteklere yanıt vermez |
| `oc get kubeapiserver cluster -o jsonpath='{.status.latestAvailableRevision}'` (CA) | Statik Pod bileşeninin güncel revizyonu |
| `oc get lease -n openshift-kube-scheduler` (CA) | Scheduler liderliği (`HOLDER`) |
| `oc get lease -n kube-node-lease` (CA) | Node kalp atışları |
| `oc get apiservices \| grep -v Local` (CA) | Toplanmış API'ler (openshift-apiserver, oauth-apiserver) |
| `oc api-resources --api-group=route.openshift.io` (CA) | Bir API grubunun kaynakları |

## 3. etcd kontrolleri (yalnızca okuma)

| Komut | Ne yapar |
|---|---|
| `ETCD_POD=$(oc get pods -n openshift-etcd -l k8s-app=etcd -o jsonpath='{.items[0].metadata.name}')` (CA) | etcd Pod adını değişkene alır |
| `oc rsh -n openshift-etcd -c etcdctl "$ETCD_POD" etcdctl endpoint status --cluster -w table` (CA) | Üye sayısı, `IS LEADER`, `RAFT TERM`/`INDEX`, `DB SIZE`, `QUOTA` |

Çoğunluk `⌊n/2⌋+1`: üye 1/2/3/4/5 → tolerans 0/0/1/1/2. Üretimde 3 üye. Yalnızca `member list`, `endpoint health`, `endpoint status` kullanılır; **`put`, `del`, `defrag`, `snapshot restore` kullanılmaz.**

## 4. İsteği izleme (`-v=6`, kanıt zinciri)

| Komut | Ne yapar |
|---|---|
| `oc create deployment journey --image=registry.access.redhat.com/ubi10/httpd-24:10.3 --port=8080 -n "$PROJECT" -v=6 2>&1 \| grep -E 'POST\|deployment'` | `POST … 201 Created` satırı: istemcinin işi biter |
| `oc get deployment,replicaset,pod -l app=journey -n "$PROJECT" -o wide` | Deployment → ReplicaSet → Pod zinciri |
| `oc get events -n "$PROJECT" --field-selector involvedObject.name="$POD" --sort-by=.lastTimestamp` | `Scheduled` (scheduler), `Pulling`/`Created`/`Started` (kubelet) |
| `oc get endpointslices -n "$PROJECT" -l kubernetes.io/service-name=journey` | Hazır Pod IP'si `ENDPOINTS` içinde |

> **Uyarı:** `-v=8` ve `-v=9` istek/yanıt gövdesini yazar; token ve Secret sızar. `oc whoami -t` çıktısını hiçbir yere kopyalamayın. Yalnızca `-v=6`.

## 5. Admission ve SCC kontrolleri

| Komut | Ne yapar |
|---|---|
| `oc auth can-i create deployments -n "$PROJECT" --as=developer` (CA) | Yetkilendirmeyi sorgular (`yes`/`no`); `--as` kimliğe bürünme |
| `oc get pod "$POD" -n "$PROJECT" -o jsonpath='{.metadata.annotations.openshift\.io/scc}{"\n"}'` | Pod'a atanan SCC (sıradan Pod: `restricted-v2`) |
| `oc get limitrange,resourcequota -o yaml` | Projenin kuralları (varsayılan istek/limit, `max`, kota) |
| `oc describe rs -l app=AD` | Pod hiç oluşmadıysa ret `FailedCreate` event'inde (Pod'da değil) |
| `oc apply --dry-run=server -f pod.yaml` | Admission dahil bütün zinciri sınar, etcd'ye yazmaz (`client` sınamaz) |

Ret iletisini okuyun: `cannot create resource` = yetkilendirme · `exceeded quota` / `maximum … usage` / `unable to validate against any security context constraint` = admission · `must specify requests.cpu for: <container>` = kota izliyor, container istek yazmamış · `401` = kimlik doğrulama.

## 6. ClusterVersion, ClusterOperator, capability

| Komut | Ne yapar |
|---|---|
| `oc get co "$CO" -o jsonpath='{range .status.conditions[*]}{.type}={.status}  [{.reason}]  {.message}{"\n"}{end}'` (CA) | Koşullar; kök neden çoğunlukla `message` içindedir |
| `oc get co "$CO" -o jsonpath='{range .status.relatedObjects[*]}{.group}/{.resource}  {.namespace}  {.name}{"\n"}{end}'` (CA) | Operand'a giden yol haritası |
| `oc adm inspect clusteroperator/kube-apiserver --dest-dir ~/m09/lab-09-03/inspect-kube-apiserver` (CA) | Tanılama verisini yerel dizine toplar (Secret değerleri toplanmaz) |
| `oc get clusterversion version -o jsonpath='{.status.desired.image}{"\n"}'` (CA) | CVO'nun hedef release image'ı |
| `oc adm release info` (CA) | Release image'ın içeriği (gerekirse `-a ~/pull-secret.txt`) |
| `oc get clusterversion version -o jsonpath='{.status.capabilities.enabledCapabilities}'` (CA) | Etkin capability'ler; kapalıysa `oc get co`'da satır yoktur |
| `oc get csv -A` · `oc get subscriptions -A` (CA) | OLM ile kurulan eklenti Operator'lar (CVO'nunkiler `oc get co`'da) |

Koşullar: `True/False/False` sağlıklı · `True/True/False` değişiklik sürüyor (arıza değil) · `True/False/True` çalışıyor ama sağlıksız · `Available=False` hemen müdahale. İlk bakış: mesaj → `relatedObjects` → operand Pod/event → Operator log'u → `oc adm inspect`.

## 7. Node: `oc debug node` + `crictl` (hepsi tek seferlik, salt okunur)

| Komut | Ne yapar |
|---|---|
| `oc debug node/"$NODE" -- chroot /host rpm-ostree status` (CA) | RHCOS dağıtımı (atomik, `rpm-ostree`); `chroot /host` unutulmaz |
| `oc debug node/"$NODE" -- chroot /host sh -c 'systemctl is-active kubelet crio'` (CA) | kubelet ve CRI-O systemd servisidir, Pod değil |
| `oc adm node-logs "$NODE" -u kubelet --tail=5` (CA) | kubelet log'u API üzerinden (`-u crio` CRI-O için) |
| `oc debug node/"$NODE" -- chroot /host crictl pods` (CA) | Pod sandbox'ları (`crictl ps` = container'lar) |
| `oc debug node/"$NODE" -- chroot /host sh -c 'stat -fc %T /sys/fs/cgroup'` (CA) | `cgroup2fs` = cgroup v2 |

`oc`'deki `containerID` (`cri-o://…`) ilk 13 karakteriyle `crictl ps` `CONTAINER` sütunuyla eşleşir. Node'a paket kurulmaz, dosya düzenlenmez.

## 8. MCO / MCP

| Komut | Ne yapar |
|---|---|
| `oc get mc --sort-by=.metadata.name \| head -15` (CA) | `00-*` → `99-*` birleştirme sırası; `rendered-*` birleşik sonuç |
| `oc get node "$NODE" -o jsonpath='{.metadata.annotations.machineconfiguration\.openshift\.io/currentConfig}{"\n"}'` (CA) | Node'un şu an uyguladığı rendered config (`desiredConfig`, `state` aynı kalıpla) |
| `oc get mcp master -o jsonpath='{.status.configuration.name}{"\n"}'` (CA) | Havuzun rendered config'i; kararlı node'da `currentConfig` = `desiredConfig` = bu değer, `state=Done` |
| `oc get pods -n openshift-machine-config-operator -o wide` (CA) | MCO parçaları (controller, daemon, server) |

`state`: `Done` · `Working` · `Rebooting` · `Degraded` · `Unreconcilable`. Akış: MachineConfig → rendered → MachineConfigPool → MCD (node). Elle düzenleme sürüklenme (drift) yaratır: node `Degraded`. Uygulama M45'tedir.

## 9. Arıza → bileşen (ilk bakış)

| Belirti | Bileşen |
|---|---|
| `oc` zaman aşımı | kube-apiserver / etcd / yük dengeleyici |
| `oc get routes` hata, `oc get pods` çalışıyor | openshift-apiserver (toplanmış API) |
| Konsol açılmıyor, `oc` çalışıyor | `console`, `authentication`, `ingress` → `oc get co` |
| Pod `Pending` + `FailedScheduling` / event yok | Scheduler filtresi / kube-scheduler çalışmıyor |
| Deployment var, Pod yok | Admission veya controller → `oc describe rs` |
| Node `NotReady` | kubelet / CRI-O → `oc adm node-logs` |
