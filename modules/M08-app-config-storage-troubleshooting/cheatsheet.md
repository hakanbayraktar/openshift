# M08 — Hızlı Not Sayfası

Yapılandırma, kalıcı veri, probe, ölçekleme, Helm/Kustomize ve ilk teşhis komutları tek sayfada. Yalnızca M08'de öğretilen komutlar vardır. `AD` = Deployment/Pod adı. Ayrıntı: ders notu bölüm 5, `RB-018`, `RB-019`.

## 1. ConfigMap ve Secret

| Komut | Ne yapar |
|---|---|
| `oc create configmap notes-api --from-literal=APP_ENV=dev --from-literal=LOG_LEVEL=INFO` | Anahtar–değerden ConfigMap oluşturur |
| `oc create configmap notes-api-files --from-file=motd.txt` | Dosya adı anahtar, içeriği değer olur |
| `oc set data configmap/notes-api APP_ENV=test` | Tek anahtarı ekler/değiştirir (`ANAHTAR-` siler) |
| `oc create secret generic notes-db --from-literal=database-user=notes --from-literal=database-password="$(openssl rand -base64 18)"` | Parolayı ekrana yazmadan Secret oluşturur |
| `oc set env deployment/AD --from=configmap/notes-api` | Anahtar başına `configMapKeyRef` ekler (`envFrom` DEĞİL: sonradan eklenen anahtar gelmez) |
| `oc set env deployment/AD --list` | Yalnızca `env` listesini gösterir; `envFrom`'u gizler (onun için `oc describe pod` → `Environment Variables from:`) |
| `oc set volume deployment/AD --add --name=motd --type=configmap --configmap-name=notes-api-files --mount-path=/etc/notes-api` | ConfigMap'i dosya olarak bağlar |
| `oc set volume deployment/AD --add --name=db-secret --type=secret --secret-name=notes-db --mount-path=/etc/notes-db --default-mode=0400` | Secret'ı dosya olarak, dar izinle bağlar |
| `oc rollout restart deployment/AD` | Ortam değişkeni değişikliğini Pod'lara taşır (env çalışan süreçte değişmez) |
| `oc extract secret/notes-db --keys=database-user --to=-` | Secret değerini çözer: base64 şifreleme değildir |

## 2. Kalıcı depolama

| Komut | Ne yapar |
|---|---|
| `oc get storageclass` | Varsayılan sınıf, bağlama modu, `reclaimPolicy` (CRC: `WaitForFirstConsumer`, `Retain`) |
| `oc apply -f notes-db-pvc.yaml` | PVC ister (`ReadWriteOnce`, 1Gi) |
| `oc get pvc` / `oc describe pvc notes-db` | `Pending`/`Bound` durumu ve event'ler |
| `oc set volume deployment/notes-db --add --name=data --type=pvc --claim-name=notes-db --claim-size=1Gi --claim-mode=rwo --mount-path=/var/lib/pgsql/data` | PVC'yi oluşturup bağlar |

`WaitForFirstConsumer` ile `Pending` normaldir. Veritabanı Deployment'ı: `Recreate`, tek kopya. PVC yedek değildir; `oc delete pvc` geri alınamaz.

## 3. Probe, istek/limit, kota

| Komut | Ne yapar |
|---|---|
| `oc set probe deployment/AD --readiness --get-url=http://:8080/readyz --period-seconds=5 --timeout-seconds=5 --failure-threshold=3` | Readiness: trafik alır mı (başarısızsa yeniden başlatmaz) |
| `oc set probe deployment/AD --liveness --get-url=http://:8080/healthz --period-seconds=10 --timeout-seconds=2 --failure-threshold=3` | Liveness: takıldıysa yeniden başlatır |
| `oc set probe deployment/AD --startup --get-url=http://:8080/healthz --period-seconds=2 --failure-threshold=30` | Startup: açılışa 60 sn tanır |
| `oc set resources deployment/AD --requests=cpu=50m,memory=128Mi --limits=cpu=500m,memory=256Mi` | İstek (zamanlama) ve limit (tavan) |
| `oc describe limitrange` / `oc describe quota` | Varsayılan istek/limit ve kota kullanımını okur |
| `oc get rs -l deployment=AD` → `oc describe rs RS_ADI` | Kota hatası (`exceeded quota`) Pod'da değil ReplicaSet event'inde |

## 4. Ölçekleme

| Komut | Ne yapar |
|---|---|
| `oc scale deployment/AD --replicas=3` | Elle kopya sayısı (rollout başlatmaz) |
| `oc autoscale deployment/AD --min=1 --max=3 --cpu=50%` | CPU tabanlı HPA (`--cpu-percent` kullanımdan kalkıyor) |
| `oc get hpa AD` / `oc describe hpa AD` | `TARGETS`, Conditions, Events; `<unknown>` = istek/metrik yok |
| `oc adm top pods` | Anlık CPU/bellek (metrik API'si gerekir) |

HPA şartları: CPU **isteği** tanımlı, metrik API'si çalışıyor, readiness probe var. HPA varken elle `oc scale` geri alınır.

## 5. Helm (CLI 3.22.1-95'e sabit)

| Komut | Ne yapar |
|---|---|
| `curl -L -o ~/bin/helm https://mirror.openshift.com/pub/cgw/helm/3.22.1-95/helm-linux-amd64` | Sabit sürümü indirir (`latest` eski sürüme işaret eder); sonra `chmod +x ~/bin/helm` |
| `helm template notes "$CHART"` | Kurmadan YAML üretir |
| `helm install notes "$CHART"` | Kurar (revizyon 1) |
| `helm upgrade notes "$CHART" --set api.replicas=2` | Yükseltir; verilmeyen değer varsayılana döner (`--reuse-values` / `-f`) |
| `helm history notes` / `helm get values notes` | Revizyonlar / verdiğiniz değerler |
| `helm rollback notes 1` | Nesneleri geri alır, yeni revizyon yazar; veriyi geri almaz |
| `helm uninstall notes` | Kaldırır; PVC `keep` ile kalır |

## 6. Kustomize (`oc` içinde)

| Komut | Ne yapar |
|---|---|
| `oc kustomize "$KUST/overlays/dev"` | Birleşik YAML'ı yazar, kümeye dokunmaz |
| `diff <(oc kustomize …/dev) <(oc kustomize …/test)` | İki overlay'in farkı |
| `oc apply -k "$KUST/overlays/test"` | Uygular (yama ConfigMap değişince rollout başlatmaz) |
| `oc delete -k "$KUST/overlays/test"` | Siler, PVC dahil |

## 7. Teşhis sırası: önce oku, sonra değiştir

| Sıra | Komut |
|---|---|
| 1 Durum | `oc get pods` · `oc status --suggest` · `oc get deployment,rs` |
| 2 Event | `oc describe pod AD` (Events, `Last State`, `Exit Code`) · `oc get events --sort-by=.lastTimestamp` · `oc events --for=pod/AD --types=Warning` |
| 3 Log | `oc logs AD` · `oc logs AD --previous` · `oc logs AD -c CONTAINER` · `oc logs bc/AD` |
| 4 İçeri | `oc rsh AD` · `oc exec AD -- komut` (yalnızca çalışan container) |
| 5 Debug | `oc debug deployment/AD` · `oc debug deployment/AD -- env` (kopya Pod, probe'suz) |
| Kanıt | `oc adm inspect ns/$(oc project -q) --dest-dir=./inspect-notes` (`inspect deployment/AD` yalnızca YAML yazar; sır taraması yapın) |
| Geri al | `oc rollout undo deployment/AD` · `oc rollout status deployment/AD` |

**EndpointSlice hazır mı?** `ENDPOINTS` sütunu hazır olmayanı da gösterir; bunu kullanın:

```bash
oc get endpointslice -l kubernetes.io/service-name=notes-api -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]}{"\t"}ready={.conditions.ready}{"\n"}{end}'
```

## 8. Belirti → olası neden

| Belirti | Neden / ilk bakış |
|---|---|
| `Running`, `0/1`, `RESTARTS` sabit, Route `503` | Readiness başarısız → `oc describe pod`, EndpointSlice `ready=false`, bağımlılık |
| `CrashLoopBackOff` | Belirtidir: `Last State`, `Exit Code`, `oc logs --previous` (RB-018) |
| `OOMKilled`, kod `137`, log boş | Bellek limiti düşük → `oc set resources … --limits=memory=…` |
| `Liveness probe failed` + `will be restarted`, logda hata yok | Yanlış liveness yolu/portu → `oc set probe … --liveness` |
| `CreateContainerConfigError` | Eksik ConfigMap/Secret veya anahtar adı |
| `ErrImagePull` → `ImagePullBackOff` | Log yok, bilgi Events'te (RB-019): `manifest unknown` etiket; `unauthorized` kimlik; `no such host`/`i/o timeout` ağ; `toomanyrequests` hız sınırı |
| `Permission denied`, port 80 | Image root bekliyor; `anyuid` değil, OpenShift'e uygun image seç |
| Yeni Pod hiç oluşmuyor | Kota: `oc describe rs` → `exceeded quota` |
| PVC `Pending` | `WaitForFirstConsumer` (normal), sınıf yok veya kota |

Çıkış kodları: `0` ön planda kalmadı · `1` uygulama hatası · `126/127` komut · `137` SIGKILL/OOM · `143` SIGTERM.

## 9. Challenge betiği (LAB-08-07)

| Komut | Ne yapar |
|---|---|
| `bash ~/openshift/scripts/m08/break-and-fix.sh` | Salt okunur ön izleme (varsayılan) |
| `… break-and-fix.sh --apply` | Beş bozuk iş yükünü kurar |
| `… break-and-fix.sh --status` | Hazır Pod, `RESTARTS`, HTTP kodu tablosu |
| `… break-and-fix.sh --delete` | Yalnızca `course-lab=lab-08-07` etiketlileri siler |
| `… break-and-fix.sh --help` | Seçenekler (`--legacy-image`, `--resolve-ip`) |

Kurallar: Pod silme, `anyuid`/root, gerçek kimlik bilgisi yok; her arıza için kök neden cümlesi + en küçük düzeltme.
