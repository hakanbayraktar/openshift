# M04 — Kubernetes Temelleri: Hızlı Not Sayfası

Yazdırılabilir tek sayfa. Yalnızca modülde öğretilen komutlar. Teşhis sırası: **get → describe → logs → events**. Yıkıcı işlemden önce: `kubectl config current-context`.

## kubectl: kalıp, context, namespace

```bash
kubectl <eylem> <tür> [ad] [-n NS] [-o wide|yaml|json] [-l app=web] [-A] [-w]
kubectl config get-contexts ; kubectl config current-context   # nerede olduğum
kubectl config use-context kind-m04                            # context değiştir
kubectl config set-context --current --namespace=lab04        # varsayılan namespace
kubectl version                                                # istemci/sunucu sürümü
```

## Oluştur, incele, sil

```bash
kubectl apply -f dosya.yaml ; kubectl apply -f dizin/          # bildirimsel uygula (tekrarlanabilir)
kubectl create deployment web --image=IMG --replicas=3 --dry-run=client -o yaml > web.yaml   # iskelet
kubectl get pods -o wide ; kubectl get pods --show-labels ; kubectl get pods -l app=web
kubectl get deploy,rs,pods -l app=web                          # zincir tek bakışta
kubectl describe pod ADI                                       # ayrıntı + Events (en altta)
kubectl logs ADI [-c KAP] [--previous] ; kubectl logs -f deploy/web
kubectl exec ADI -- komut ; kubectl exec -it ADI -- bash
kubectl port-forward pod/web 18080:8080                        # yerel port -> Pod
kubectl explain pod.spec.containers ; kubectl api-resources    # alan belgesi / kaynak türleri
kubectl get events --sort-by=.lastTimestamp
kubectl delete -f dosya.yaml ; kubectl delete pod ADI
kubectl label pod ADI env=test [--overwrite] ; kubectl label pod ADI env-   # label ekle/değiştir/sil
```

Kısa adlar: `po` `deploy` `rs` `svc` `cm` `ns` `pvc` `ing` `cj`. Bash tamamlama: `source <(kubectl completion bash)`.

## Deployment, Job, depolama

```bash
kubectl scale deployment web --replicas=5
kubectl set image deployment/web web=IMG:TAG                   # yuvarlanan güncelleme
kubectl rollout status|history|undo|restart deployment/web     # izle / geçmiş / geri al / yeniden başlat
kubectl create configmap cm --from-literal=K=V ; kubectl create secret generic s --from-literal=K=V
kubectl get secret s -o jsonpath='{.data.K}' | base64 -d       # Secret şifre değil, base64
kubectl create job j --from=cronjob/ADI ; kubectl logs job/j   # CronJob'u elle çalıştır
kubectl patch cronjob ADI -p '{"spec":{"suspend":true}}'       # CronJob'u durdur
kubectl get storageclass ; kubectl get pvc ; kubectl get endpointslices -l kubernetes.io/service-name=web
```

## Nesne tablosu

| Nesne | apiVersion | Ne için | Not |
|---|---|---|---|
| `Pod` | `v1` | En küçük birim | Geçici; yeni ad, yeni IP |
| `Deployment` | `apps/v1` | Ölçekleme, güncelleme, geri alma | Deployment → ReplicaSet → Pod |
| `Service` | `v1` | Sabit ad + sanal IP | `port` = istemci, `targetPort` = container |
| `Ingress` | `networking.k8s.io/v1` | HTTP: host/yola göre yönlendirme | Denetleyici şart; OpenShift'te Route üretir |
| `ConfigMap` / `Secret` | `v1` | Yapılandırma / hassas veri | env: değişince yeniden başlat; volume: gecikmeli güncellenir |
| `Job` / `CronJob` | `batch/v1` | Bir kez / zamanlanmış iş | `restartPolicy`: `Never` veya `OnFailure` |
| `PVC` | `v1` | Kalıcı depolama talebi | `kind`: `WaitForFirstConsumer` → Pod gelene dek `Pending` |

Service türleri: `ClusterIP` (yalnızca içeri) · `NodePort` (30000–32767) · `LoadBalancer` (`kind`'da `<pending>`) · `ExternalName` (CNAME). Manifest: `apiVersion`, `kind`, `metadata`, `spec` (istenen); `status` (gerçek) cluster yazar.

## Probe, istek/limit, QoS

| | Başarısız olursa |
|---|---|
| readiness | endpoint'ten çıkar (`READY 0/1`), yeniden başlamaz |
| liveness | container yeniden başlar (`RESTARTS` artar); dış bağımlılığa bağlama |
| startup | bitene dek diğerleri çalışmaz |

CPU: `1` = çekirdek, `100m` = 0,1; aşılırsa kısılır. Bellek: `Mi`/`Gi` (`128m` tuzak!); aşılırsa `OOMKilled` (137). `limits >= requests`. QoS (`.status.qosClass`): `Guaranteed` (istek = limit) · `Burstable` · `BestEffort` (ilk çıkarılır).

## Teşhis: duruma göre

| STATUS | İlk bak | Olası neden | Çözüm |
|---|---|---|---|
| `Pending` | `describe pod` (Events), `get pvc` | `Insufficient cpu/memory`; PVC bağlanmadı | `requests` küçült; PVC/Pod durumu |
| `ImagePullBackOff` | `describe pod` (Events) | Yanlış ad/tag (`not found`), `unauthorized`, hız sınırı | Image'ı düzelt; `podman pull` dene |
| `CrashLoopBackOff` | `logs --previous`, `describe` (`Exit Code`) | Uygulama çıkıyor, yanlış liveness, 137 = bellek | Kök nedene göre; probe yol/port |
| `CreateContainerConfigError` | `describe pod` (`not found`) | ConfigMap/Secret veya anahtar yok | Kaynağı oluştur / adı düzelt |
| Service var, `Endpoints: <none>` | `describe svc`, `get pods --show-labels` | Selector ≠ label; Pod hazır değil | Selector/label'ı düzelt; readiness'a bak |
| Endpoint dolu, bağlantı reddedilir | `get svc -o yaml` | `targetPort` ≠ container portu | `targetPort` düzelt (`port` değil) |
| `Running` ama `0/1` | `describe pod` (`Readiness probe failed`) | Readiness başarısız | Probe yolu/portu |

## OpenShift köprüsü ve sürüm

`kubectl` → `oc` (aynı komutlar + `oc login`, `oc new-project`) · `Namespace` → `Project` · `Ingress` → `Route` (Ingress'ten otomatik Route üretilir; `host` zorunlu) · Pod/Deployment/Service/PVC aynı. `kubectl` sunucudan en fazla **±1 alt sürüm** farklı olabilir: OpenShift 4.22 = K8s 1.35, 5.0 = K8s 1.36; `kubectl` v1.37 5.0 ile uyumlu, 4.22 ile değil. Cluster'la eşleşen `oc` kullanın.

> **Hatırlatma:** Kalıcı değişikliği dosyada yapın, `apply` edin; `scale`/`set image` dosyaya yazılmaz. En sık üç hata: yanlış context/namespace · selector–label uyuşmazlığı · YAML girintisi (sekme yok).
