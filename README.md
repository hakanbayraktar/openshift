# OpenShift Labları

Red Hat OpenShift'i temel nesnelerden uygulama dağıtımına, sorun gidermeye, küme mimarisine ve yönetici işlerine kadar sırayla uygulatan lab serisidir. Her lab kendi klasöründedir, kendi projesini açar ve kendi temizliğini yapar. Lablar üç seviyededir ve her seviye bir öncekinin konularını kullanır. Seviyelerden sonra gelen projeler, öğrendiklerinizi tek bir gerçek uygulamada birleştirir:

```text
Beginner → Intermediate → Advanced → Projects
```

Katalogda `*` ile işaretli lablar eğitimde mutlaka yapılması gereken çekirdek lablardır. Diğerleri zaman kaldıkça veya eğitimden sonra yapılabilir.

## 1. Ortam

Lablar OpenShift Local 2.65.0 (OpenShift 5.0.0) üzerinde yazılmış ve çalıştırılmıştır. İki seçeneğiniz var:

| Ortam | Kimler için | Kısıt |
|---|---|---|
| OpenShift Local | Bütün lablar | En az 4 vCPU, 10.5 GB bellek, 35 GB disk; izleme için 14 GiB bellek |
| Developer Sandbox | Beginner labları ve bazı Intermediate lablar | Yönetici yetkisi yok, tek proje; her lab farkı kendi içinde bir cümleyle söyler |

OpenShift Local'ı kurduktan sonra izlemeyi (monitoring) ilk başlatmadan önce açın. B12 (HPA), A11, P03 ve Observe ekranları buna ihtiyaç duyar:

```bash
crc config set memory 14336
```

```bash
crc config set enable-cluster-monitoring true
```

```bash
crc setup
```

```bash
crc start
```

`oc` komutunu kabuğa ekleyin ve cluster'ın hazır olduğunu görün:

```bash
eval $(crc oc-env)
```

```bash
crc status
```

Beklenen: `OpenShift: Running`.

Giriş bilgileri (`developer` ve `kubeadmin`) şu komutla görünür:

```bash
crc console --credentials
```

Kurulumun ayrıntıları için [ENV-01 — OpenShift Local](environments/ENV-01-openshift-local/README.md) sayfasına bakın.

## 2. Depoyu İndirme

Lab klasörlerine `cd ~/openshift/...` ile geçilir; depoyu ev dizininize `openshift` adıyla indirin:

```bash
git clone -b new-openshift https://github.com/hakanbayraktar/openshift.git ~/openshift
```

```bash
cd ~/openshift
```

## 3. Lab Kataloğu

### Beginner

| Lab | Konu | Öğrenilenler |
|---|---|---|
| **B01\*** | [Bağlantı, Proje ve oc Temelleri](beginner/lab-b01-connect-projects-oc/README.md) | `oc login`, `whoami`, proje açma ve silme, `get`, `describe`, `api-resources`, `explain` |
| B02 | [Web Console Turu](beginner/lab-b02-web-console-tour/README.md) | Menüler, proje seçici, arayüzden Deployment, Pod logları, olayları ve terminali (görsellerle) |
| **B03\*** | [Console'dan İlk Uygulama](beginner/lab-b03-first-app-from-console/README.md) | Hazır örnekten uygulama, Topology'de build izleme, Route'u açma (görsellerle) |
| **B04\*** | [Pod Çalıştırma ve İnceleme](beginner/lab-b04-pods/README.md) | `run`, `describe`, `logs`, `exec`, `rsh`, `port-forward`, çekilemeyen image'ı bulma |
| **B05\*** | [Deployment ve Service](beginner/lab-b05-deployment-service/README.md) | Kendini yenileme, `expose`, EndpointSlice, Service adıyla erişim |
| **B06\*** | [Route ve TLS](beginner/lab-b06-route-tls/README.md) | HTTP Route, `edge`, `passthrough` ve `reencrypt` farkı |
| **B07\*** | [Rollout, Ölçekleme ve Geri Alma](beginner/lab-b07-rollout-rollback/README.md) | Kesintisiz sürüm yayınlama, bozuk sürüm, `rollout undo` |
| **B08\*** | [Git'ten S2I Build](beginner/lab-b08-s2i-build/README.md) | Containerfile'sız build, BuildConfig, ImageStream, yeni build ile otomatik rollout |
| **B09\*** | [ConfigMap ve Secret](beginner/lab-b09-configmap-secret/README.md) | `env`, `envFrom`, dosya olarak bağlama, ayar değişince rollout |
| **B10\*** | [PVC ile Kalıcı Veri](beginner/lab-b10-pvc-storage/README.md) | Kaybolan veri, PVC bağlama, Pod ve Deployment silinince verinin kalması |
| **B11\*** | [Probe ve Kaynak İstekleri/Limitleri](beginner/lab-b11-probes-resources/README.md) | Request, limit, QoS, startup/readiness/liveness, `OOMKilled` |
| B12 | [Ölçekleme ve HPA](beginner/lab-b12-scaling-hpa/README.md) | HorizontalPodAutoscaler, yük altında ölçeklenme, `oc adm top` |
| B13 | [ImageStream, Etiket ve Image Tetikleyicisi](beginner/lab-b13-imagestreams/README.md) | `import-image`, `oc tag`, image lookup, etiketle yayınlama ve geri dönme |
| B14 | [Job ve CronJob](beginner/lab-b14-jobs-cronjobs/README.md) | `completions`, `parallelism`, `backoffLimit`, zamanlama, elle tetikleme, askıya alma |

### Intermediate

| Lab | Konu | Öğrenilenler |
|---|---|---|
| **I01\*** | [Deployment Stratejileri](intermediate/lab-i01-deployment-strategies/README.md) | Recreate ve RollingUpdate kesinti ölçümü, blue-green, ağırlıklı canary |
| I02 | [Template, Helm ve Kustomize](intermediate/lab-i02-templates-helm-kustomize/README.md) | `oc process`, Helm install/upgrade/rollback, Kustomize overlay |
| **I03\*** | [Sorun Giderme: Event, Log ve oc debug](intermediate/lab-i03-troubleshooting/README.md) | Üç bozuk uygulama, `logs --previous`, `oc debug`, Console'da aynı iz (görsellerle) |
| **I04\*** | [Cluster Mimarisi](intermediate/lab-i04-cluster-architecture/README.md) | Node rolleri, control plane, ClusterOperator, ClusterVersion |
| I05 | [Bir İsteğin Yolculuğu](intermediate/lab-i05-journey-of-a-request/README.md) | API istekleri, Pod oluşma sırası, admission |
| I06 | [Node İçi: RHCOS, CRI-O ve crictl](intermediate/lab-i06-inside-the-node/README.md) | `oc debug node`, değişmez işletim sistemi, kubelet, `crictl` |
| I07 | [HTTP Olmayan Uygulamayı Dışarı Açma](intermediate/lab-i07-non-http-exposure/README.md) | Redis, `port-forward`, NodePort, SNI ile passthrough Route |
| **I08\*** | [Veritabanlı Çok Katmanlı Uygulama](intermediate/lab-i08-multi-tier-app/README.md) | notes-app: PostgreSQL + PVC, iki S2I katmanı, ortak Secret, readiness, veri kalıcılığı (görselli) |
| **I09\*** | [Uygulamayı Container'a Çevirme ve Dağıtma](intermediate/lab-i09-containerize-deploy/README.md) | Containerfile yazma, podman build/run, binary Docker build, rastgele UID, yeni sürüm, iç registry'ye push |
| **I10\*** | [Tekton ile CI Pipeline](intermediate/lab-i10-tekton-pipeline/README.md) | OpenShift Pipelines kurulumu, kendi Task'ınız, fetch → test → build → deploy, `tkn`, başarısız çalıştırma, push olayıyla tetikleme (görselli) |

### Advanced

Advanced lablar küme yöneticisi (`kubeadmin`) ister ve OpenShift Local'da yapılır.

| Lab | Konu | Öğrenilenler |
|---|---|---|
| A01 | [HTPasswd ile Kullanıcı ve Grup](advanced/lab-a01-htpasswd-users-groups/README.md) | Kimlik sağlayıcıya kullanıcı ekleme, User, Identity, Group, eksiksiz silme ve geri yükleme |
| **A02\*** | [RBAC ve En Az Yetki](advanced/lab-a02-rbac/README.md) | `view`, `edit`, `admin`, özel Role, `auth can-i --as`, yetki matrisi |
| **A03\*** | [ServiceAccount, SCC ve Uygulama Güvenliği](advanced/lab-a03-serviceaccount-scc/README.md) | ServiceAccount token, `restricted-v2`, UID aralığı, en dar SCC'yi verme |
| **A04\*** | [NetworkPolicy ile Ağ Güvenliği](advanced/lab-a04-networkpolicy/README.md) | Deny-all, aynı proje, router trafiği, projeler arası seçici erişim |
| **A05\*** | [Quota, LimitRange ve ClusterResourceQuota](advanced/lab-a05-quota-limitrange/README.md) | Proje bütçesi, varsayılan limitler, etiketle çok projeli kota |
| A06 | [Proje Şablonu ve Self-Servis](advanced/lab-a06-project-template/README.md) | Kota, LimitRange ve NetworkPolicy ile doğan projeler, self-provisioning'i kısıtlama, geri alma |
| A07 | [Pod Yerleşimi: nodeSelector, Affinity, Taint](advanced/lab-a07-pod-placement/README.md) | Node etiketi, required ve preferred affinity, anti-affinity, taint, toleration, cordon |
| A08 | [Operator Kurulumu ve Yönetimi](advanced/lab-a08-operators/README.md) | Software Catalog, Subscription, InstallPlan, CSV, CR ile uygulama, elle onaylı kurulum, iz bırakmadan kaldırma (görsellerle) |
| **A09\*** | [Capstone: Namespace as a Service](advanced/lab-a09-capstone-naas/README.md) | Grup, şablondan proje, rol bağlamaları, kota, ağ izolasyonu, yetki matrisi |
| **A10\*** | [Argo CD ile GitOps](advanced/lab-a10-gitops-argocd/README.md) | OpenShift GitOps kurulumu, Application, elle ve otomatik senkron, sapmayı geri alma, prune (görselli) |
| **A11\*** | [Kendi Uygulamanızı İzleme](advanced/lab-a11-user-workload-monitoring/README.md) | Kullanıcı iş yükü izleme, `ServiceMonitor`, PromQL (`rate`, `histogram_quantile`), `PrometheusRule`, alarm tatbikatı (görselli) |

### Projects

Projeler birkaç labın konusunu tek bir gerçek uygulamada birleştirir ve bir kabul testiyle (`verify.sh`) biter.

| Proje | Konu | Öğrenilenler |
|---|---|---|
| **P01\*** | [Notlar Uygulamasını Üretime Hazırlama](projects/p01-notes-production/README.md) | İki Containerfile'dan cluster içinde build, PostgreSQL + PVC + Secret, probe, kaynak, edge Route, HPA, NetworkPolicy, kabul testi (görselli) |
| **P02\*** | [Notlar Uygulaması için CI/CD](projects/p02-notes-cicd/README.md) | Argo CD ile Git'ten dağıtım, Tekton ile paralel build, image tetikleyicisi, `ignoreDifferences`, image özetinin izlenmesi, kabul testi (görselli) |
| **P03\*** | [Notlar Uygulamasını İşletmek](projects/p03-notes-operations/README.md) | ServiceMonitor, uygulama ve yedek alarmları, CronJob ile `pg_dump` yedeği, alarmdan arıza analizi (NetworkPolicy), kazadan geri yükleme, RPO/RTO, kabul testi (görselli) |

## 4. Hızlı Başvuru

Sık kullanılan komutlar için [oc hızlı başvuru kılavuzuna](cheat-sheets/oc-hizli-basvuru.md) bakın.
