# M04 Lab Dosyaları

Bu klasör, M04 lablarında `cat > DOSYA <<'EOF'` blokları ile oluşturulan manifest ve yapılandırma dosyalarının hazır kopyalarını içerir. Her dosya, labdaki bloğun içeriğiyle bayt bayt aynıdır.

Lablarda dosyaları yine kendiniz yazmanız önerilir: YAML girintisini elle yazmak öğrenmenin parçasıdır. Bu kopyaları şu durumlarda kullanın:

- Labdaki dosyanızı karşılaştırmak ve girinti hatasını bulmak için (`diff -u ~/m04/web-pod.yaml labs/files/lab-04-02/web-pod.yaml`).
- Sınıfta zaman kazanmak için eğitmeninizin söylediği adımlarda.

## Dosyalar

| Klasör | Dosya | Labdaki yer | Not |
|---|---|---|---|
| `lab-04-01/` | `iptables.conf` | Adım 1a | Kubernetes nesnesi değildir; Linux'ta `/etc/modules-load.d/iptables.conf` olarak `sudo` ile yazılır |
| `lab-04-01/` | `kind-m04.yaml` | Adım 4 | `kind` cluster yapılandırması; `kindest/node` image'ı digest ile sabitlenmiştir (`versions.yaml` → `m04_kind_stack`); kube-proxy `nftables` kipinde (`networking.kubeProxyMode`) |
| `lab-04-02/` | `web-pod.yaml` | Adım 6 | |
| `lab-04-02/` | `duo-pod.yaml` | Adım 8 | `terminationGracePeriodSeconds: 5` (silme 30 saniye beklemesin diye) |
| `lab-04-03/` | `web-deploy.yaml` | Adım 1 | İlk hali (`agnhost:2.67.0`); lab Adım 5'te dosyayı `sed` ile 2.68.0'a günceller |
| `lab-04-04/` | `web-deploy.yaml`, `client-pod.yaml` | Adım 1 | |
| `lab-04-04/` | `web-svc.yaml` | Adım 2 | |
| `lab-04-04/` | `web-nodeport.yaml` | Adım 6 | `nodePort: 30080`, `kind-m04.yaml`'daki port eşlemesiyle eşleşir |
| `lab-04-05/` | `web-page-cm.yaml` | Adım 2 | |
| `lab-04-05/` | `web-deploy.yaml` | Adım 4 | |
| `lab-04-05/` | `broken-pod.yaml` | Adım 7 | Labda dosya olarak değil, `kubectl create -f -` ile standart girdiden verilir; kasıtlı olarak var olmayan bir ConfigMap'e başvurur |
| `lab-04-06/` | `ready-web.yaml` | Adım 1 | |
| `lab-04-06/` | `liveness-pod.yaml` | Adım 3 | |
| `lab-04-06/` | `bad-probe-pod.yaml` | Adım 4 | Kasıtlı olarak yanlış liveness probe'u |
| `lab-04-06/` | `bad-probe-pod-fixed.yaml` | Adım 4 | Labda aynı `bad-probe-pod.yaml` adıyla yeniden yazılan düzeltilmiş hali (`tcpSocket`) |
| `lab-04-06/` | `memhog-pod.yaml` | Adım 7 | Kasıtlı olarak bellek limitini aşar (`OOMKilled`) |
| `lab-04-07/` | `report-job.yaml` | Adım 2 | |
| `lab-04-07/` | `fail-job.yaml` | Adım 3 | Kasıtlı olarak başarısız olur |
| `lab-04-07/` | `tick-cronjob.yaml` | Adım 4 | |
| `lab-04-08/` | `web-data-pvc.yaml` | Adım 2 | |
| `lab-04-08/` | `writer-pod.yaml` | Adım 3 | |
| `lab-04-08/` | `web.yaml` | Adım 5 | |
| `lab-04-08/` | `web-ingress.yaml` | Adım 6 | |
| `lab-04-09/` | `01-configmap.yaml`, `02-deployment.yaml`, `03-service.yaml` | Hazırlık | **Kasıtlı olarak bozuktur** (challenge) |
| `lab-04-09/` | `teshis-kaydi.md` | Teşhis kaydı şablonu | Manifest değildir; `kubectl apply -f DİZİN` bunu atlar |

> **Uyarı:** Aynı klasördeki dosyaları `kubectl apply -f lab-04-06/` gibi topluca uygulamayın. Bazı dosyalar aynı nesnenin farklı hallerini (`bad-probe-pod.yaml` ve `bad-probe-pod-fixed.yaml`) veya kasıtlı olarak hatalı nesneleri içerir. Dosyaları labdaki sırayla, tek tek uygulayın. Tek istisna LAB-04-09'dur: lab, üç dosyayı kendi çalışma dizininizden birlikte uygulatır.

> **Not:** LAB-04-09'un çözümleri bu klasörde değil, eğitmen klasöründedir (`instructor/solutions/`).

## Doğrulama durumu

`STATICALLY_VALIDATED`: Bütün `.yaml` dosyaları 2026-12-07'de `ruby -ryaml` ile ayrıştırıldı ve lab metniyle bayt bayt karşılaştırıldı. Teknik inceleme sonrası değişen `lab-04-01/kind-m04.yaml` ve `lab-04-02/duo-pod.yaml` aynı gün yeniden ayrıştırılıp lab metniyle karşılaştırıldı. `kubectl apply --dry-run` ve gerçek bir cluster'da çalıştırma yapılmadı. Lab metni değişirse bu dosyalar da güncellenmelidir.
