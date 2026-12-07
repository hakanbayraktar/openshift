# M04 — Öğrenirken Notlarım

Bu dosya, M04'ü öğrenci gözüyle RHEL 10 lab makinemde (rootless Podman + `kind`) çalışırken aldığım notlar içindir: takıldığım yerler, beklenmedik çıktılar, ölçtüğüm süreler ve materyalde düzeltilmesi gerekenler. Dosyayı ben doldururum; her madde modül kapanmadan önce materyale işlenir ve "işlendi → hedef" olarak işaretlenir. Aşağıdaki "Doğrulanmalı" listesi, ders notu ve lablarda henüz denenmemiş olarak işaretlenmiş her davranışı tek yerde toplar; ilk provada bu liste kapatılır.

> **Not:** Gerçek komut çıktılarını buraya değil, `evidence/LAB-04-NN/` altına koyun; burada yalnızca bağlantısını verin. Kaydetmeden önce şunları yer tutucuyla değiştirin veya silin:
>
> - **kubeconfig içeriği** (`~/.kube/config`, `kind get kubeconfig`, `kubectl config view --raw`): hiçbir zaman kaydedilmez. `kubectl config view` (raw olmadan) çıktısında da sunucu adresi dışında bilgi tutmayın.
> - Token'lar, Secret değerleri (`kubectl get secret -o yaml` çıktısındaki `data` alanı; labdaki deneme parolası bile) → `<SECRET>`
> - GCP proje kimliği, VM adı, harici IP, kullanıcı adı (`/home/<KULLANICI>/...` yolları, `podman info` çıktısı) → `<PROJE_ID>`, `<VM_ADI>`, `<GENEL_IP>`, `<KULLANICI>`
> - Developer Sandbox kullanıcı adı ve namespace adı (`<KULLANICI>-dev`) → `<SANDBOX_NS>`
>
> Pod ve cluster içi IP'ler (`10.244.x`, `10.96.x`) kalabilir. Image arşivleri (`*.tar`) `evidence/` altına konmaz.

---

## Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih | |
| Lab makinesi | (ör. GCP VM, bölge, makine türü, vCPU/RAM / yerel VM / macOS / WSL2) |
| İşletim sistemi ve çekirdek | `cat /etc/redhat-release`: · `uname -r`: |
| CPU düzeyi | `ld.so --help \| grep supported` (x86-64-v3 var mı?): |
| `kernel-modules-extra` | `rpm -q kernel-modules-extra`: · yüklü modüller `lsmod \| grep -E 'ip_tables\|iptable_nat\|ip6_tables\|ip6table_nat\|nft_compat\|xt_CT'`: |
| SELinux | `getenforce`: |
| Linger | `loginctl show-user "$USER" -p Linger`: |
| cgroup | `podman info --format '{{.Host.CgroupsVersion}}'`: · `podman info --format '{{.Host.CgroupControllers}}'`: |
| Araç sürümleri | `podman --version`: · `kind version`: · `kubectl version --client`: |
| Cluster | `kubectl version` (sunucu): · node image digest'i `versions.yaml` ile aynı mı?: |
| kube-proxy modu | `kubectl -n kube-system get cm kube-proxy -o jsonpath='{.data.config\.conf}' \| grep mode`: (nftables / iptables yedeğine geçtim mi?) |
| inotify sınırları | `sysctl fs.inotify.max_user_watches fs.inotify.max_user_instances`: |
| cloud-provider-kind | sürüm: · çalıştırma biçimi (binary / container): |

## Ölçtüğüm süreler

| Bölüm / lab | Planlanan | Ölçülen | Bekleme (image indirme, cluster oluşturma) | Not |
|---|---|---|---|---|
| README okuma (bölüm 1–5) | ~220 dk (teori + demo) | | | |
| `prepull.sh --pull` | — | | indirme: | |
| LAB-04-01 | 35 dk | | `kind create cluster`: | |
| LAB-04-02 | 35 dk | | | |
| LAB-04-03 | 35 dk | | | |
| LAB-04-04 | 35 dk | | | |
| LAB-04-05 | 30 dk | | ConfigMap'in dosyaya yansıması: | |
| LAB-04-06 | 35 dk | | `OOMKilled` görülme süresi: | |
| LAB-04-07 | 20 dk | | CronJob ilk çalışma: | |
| LAB-04-08 | 35 dk | | PVC bağlanma: | cloud-provider-kind bölümü: |
| LAB-04-09 | 40 dk (+5 dk modül sonu temizliği) | | | Hata 1–5 sırası: |
| Mini proje | — | | | |
| Demo A provası | `notes.md`'deki süre | | | |
| Demo B provası | `notes.md`'deki süre | | | |
| Demo C provası (cloud-provider-kind) | `notes.md`'deki süre | | | |
| Ders sonrası sıfırlama (`notes.md` bölüm 7) | — | | | |

> **Not:** Planlanan süreler lab dosyalarındaki ve `notes.md` bölüm 1'deki tahminlerdir; ölçülen süreler buraya yazıldıktan sonra o iki yer güncellenir.

## Takıldığım yerler

| # | Lab / adım | Ne oldu? | Nasıl çözdüm? | İşlendi → hedef |
|---|---|---|---|---|
| 1 | | | | |

## Beklenmedik çıktılar ve hatalar

| # | Lab / adım | Komut | Beklenen | Gördüğüm (özet; tam çıktı `evidence/`) | İşlendi → hedef |
|---|---|---|---|---|---|
| 1 | | | | | |

## "Keşke baştan söylenseydi" dediklerim

- 

## Aklıma gelen sorular

- 

## Malzemede düzeltilmesi gerekenler

| # | Dosya / bölüm | Sorun | Önerilen düzeltme | İşlendi → hedef |
|---|---|---|---|---|
| 1 | LAB-04-03 Challenge 2 | Adım 7'de Deployment silindiği için Challenge 1 dosyadan yeniden kurulursa 2.67.0 revizyonu kalmıyor (eğitmen tarafında tespit edildi, provada teyit edilecek) | Challenge metnine "Adım 7'den önce yapın" notu | |

---

## Doğrulanmalı listesi

İşaretlemeden önce sonucu kısa bir notla yazın; sonuç materyaldekinden farklıysa "Malzemede düzeltilmesi gerekenler" tablosuna da satır ekleyin.

### Ortam ve kurulum (LAB-04-01, ön hazırlık)

- [ ] `kind` v0.33.0, rootless Podman ile RHEL 10'da (SELinux `Enforcing`) cluster oluşturabiliyor. Sonuç:
- [ ] `kubeProxyMode: nftables` RHEL 10'da çalışıyor; `iptables` yedeğine gerek kaldı mı? (`versions.yaml` → `m04_kind_stack.kube_proxy_mode_status`) Sonuç:
- [ ] `kernel-modules-extra` + `/etc/modules-load.d/iptables.conf` (ip_tables, iptable_nat, ip6_tables, ip6table_nat) yeterli mi; `nft_compat` ve `xt_CT` de gerekiyor mu (RHEL 10.2)? Sonuç:
- [ ] `loginctl enable-linger` olmadan oturum kapanınca cluster duruyor mu; linger ile duruyor mu? Sonuç:
- [ ] VM yeniden başlatıldıktan sonra cluster kendiliğinden geri geliyor mu (`podman start m04-control-plane` gerekiyor mu)? Sonuç:
- [ ] `prepull.sh --pull` sonrası `kind create cluster`, `tag@digest` biçimindeki node image'ını yeniden indirmeden kullanıyor mu? Sonuç:
- [ ] `prepull.sh --save DIR` + `kind load image-archive FILE --name m04` Podman sağlayıcısıyla çalışıyor mu; yüklenen image'lar `podman exec m04-control-plane crictl images` listesinde mi? Sonuç:
- [ ] ubi10 image'ları CPU x86-64-v3 değilse gerçekten başlamıyor mu; `--ubi9` yedeği sorunsuz mu? Sonuç:
- [ ] inotify varsayılanları tek node'lu ve üç node'lu (LAB-04-01 challenge) cluster için yeterli mi? Sonuç:
- [ ] macOS'ta Podman machine rootless/rootful farkı; `kind` hangisiyle çalışıyor? (`podman machine inspect` alan adları) Sonuç:
- [ ] Windows/WSL2'de Podman bağlantısı, `.wslconfig` bellek ayarı ve `localhost:30080` erişimi. Sonuç:
- [ ] macOS'ta `localhost:30080` (`extraPortMappings`) Podman machine üzerinden erişilebiliyor mu? Sonuç:
- [ ] `podman info` çıktısındaki alan adları (`rootless`, `cgroupVersion`) labdaki `--format` şablonlarıyla aynı mı? Sonuç:
- [ ] `oc` istemci arşivinde `kubectl` de geliyor mu (ENV-00/ENV-01 için)? Sonuç:

### Developer Sandbox ve OpenShift (alternatif ortam yolları)

- [ ] `kubectl create namespace` / `oc new-project` Sandbox'ta `Forbidden` veriyor mu; tam metin? Sonuç:
- [ ] Sandbox kotası 5 kopyalı ölçeklemede (`scale --replicas=5`) sorun çıkarıyor mu? Sonuç:
- [ ] Sandbox'ta `NodePort` ve `LoadBalancer` Service türleri reddediliyor mu? Sonuç:
- [ ] Sandbox'ta `LimitRange` varsayılanları `resources` yazılmayan Pod'lara ne atıyor? Sonuç:
- [ ] Sandbox'ta Ingress oluşturulunca otomatik Route üretiliyor mu (LAB-04-08)? Sonuç:
- [ ] Sandbox'taki varsayılan StorageClass ve erişim modları (RWX denemesi). Sonuç:
- [ ] Sandbox'ta rastgele UID: httpd ve agnhost image'ları sorunsuz çalışıyor mu? Sonuç:
- [ ] kubectl 1.37'nin OpenShift 4.22 (Kubernetes 1.35, skew dışı) ile kullanılınca verdiği uyarı. Sonuç:

### Kubernetes 1.37 mesaj ve davranışları (LAB-04-02…07)

- [ ] Pod `spec` değişikliği reddinin tam metni (`pod updates may not change fields ...`). Sonuç:
- [ ] Deployment selector'ı değiştirildiğinde `field is immutable` metni. Sonuç:
- [ ] `strict decoding error: unknown field ...` metni ve `kubectl apply` çıktısındaki satır sırası (LAB-04-09 başlangıç). Sonuç:
- [ ] `kubectl rollout status` ilerleme ve zaman aşımı mesajları (LAB-04-03, bozuk 9.99.9 sürümü). Sonuç:
- [ ] `kubectl rollout undo` sonrası `kubectl diff -f` gerçekten fark gösteriyor mu, change-cause geri kopyalanıyor mu? Sonuç:
- [ ] `kubectl create deployment --dry-run=client -o yaml` çıktısında `creationTimestamp: null` hâlâ var mı? Sonuç:
- [ ] `CreateContainerConfigError` ve Events'teki `configmap "..." not found` metni. Sonuç:
- [ ] Probe olay metinleri (`Readiness probe failed: HTTP probe failed with statuscode: 404`, `Startup probe failed`, `failed startup probe, will be restarted`). Sonuç:
- [ ] Rootless Podman altında bellek limiti uygulanıyor mu: `memhog` gerçekten `OOMKilled` (137) oluyor mu? (cgroup v2 bellek denetleyicisi kullanıcıya devredilmiş olmalı) Sonuç:
- [ ] ConfigMap güncellemesinin volume'daki dosyaya yansıma süresi (LAB-04-05 Adım 6). Sonuç:
- [ ] httpd'nin salt okunur `/var/www/html` ile ve `emptyDir` ile sorunsuz başlaması (LAB-04-05, LAB-04-06, mini proje referans çözümü). Sonuç:
- [ ] Secret volume `defaultMode: 0400` iken UID 1001 ile `cat` `Permission denied` veriyor mu? (challenge-solutions bölüm 6) Sonuç:
- [ ] `kubectl create deployment ... -- ARGS` gerçekten `command`'ı dolduruyor mu (challenge-solutions bölüm 4)? Sonuç:
- [ ] Job koşul adları ve nedenleri (`Complete`, `Failed`, `BackoffLimitExceeded`, `DeadlineExceeded`) ve `kubectl wait --for=condition=Failed`. Sonuç:
- [ ] CronJob `timeZone: Europe/Istanbul` kabul ediliyor mu (kube-controller-manager'da tzdata)? Sonuç:
- [ ] Komutla eklenen label'ın sonraki istemci tarafı `kubectl apply` ile silinmediği (challenge-solutions bölüm 3). Sonuç:
- [ ] `kubectl get endpointslices` boş slice'ta `PORTS` ve `ENDPOINTS` sütunlarında ne gösteriyor (`<unset>`?). Sonuç:
- [ ] `kubectl describe svc` endpoint yokken `Endpoints:` satırını nasıl yazıyor? Sonuç:

### Ingress, depolama ve cloud-provider-kind (LAB-04-08, Demo C)

- [ ] cloud-provider-kind v0.12.0 rootless Podman ile çalışıyor mu; `--enable-lb-port-mapping` ile ana makine portu nasıl bulunuyor (`podman ps` satır biçimi, `INGRESS_PORT` ayrıştırması)? Sonuç:
- [ ] Node'dan `node.kubernetes.io/exclude-from-external-load-balancers` label'ı kaldırılmadan LoadBalancer adresi alınamıyor mu; label'ın **özgün değeri** neydi (geri koyarken aynı değer)? Sonuç:
- [ ] Tanımsız host'a istek `404` mü dönüyor? Sonuç:
- [ ] cloud-provider-kind'ın iki yollu Ingress'i HTTPRoute'a doğru çevirmesi (challenge-solutions bölüm 9). Sonuç:
- [ ] cloud-provider-kind durdurulunca `kindccm-*` proxy container'ları kalıyor mu? Sonuç:
- [ ] Ingress namespace'indeki `kind-ingress-gateway` Gateway'inin finalizer'ı namespace silmeyi bekletiyor mu? Sonuç:
- [ ] `kubectl get ingressclass,gatewayclass` ve `kubectl get gateway -A` çıktı biçimleri. Sonuç:
- [ ] `local-path` RWX talebinde `ProvisioningFailed` mesajının tam metni. Sonuç:
- [ ] `Retain` sonrası `/var/local-path-provisioner/` altındaki dizin adı biçimi (`PV_namespace_PVC`). Sonuç:

### LAB-04-09 ve betikler

- [ ] Hataların gerçekten A → B → C katman sırasıyla ortaya çıkması; hata 2 düzelmeden hata 3'ün görünmemesi. Sonuç:
- [ ] `check-lab-04-09.sh`'nin her ara durumda verdiği sonuç `challenge-solutions.md` bölüm 10.10 tablosuyla aynı mı (5 → 5 → 5 → 2 → 2 → 0)? Sonuç:
- [ ] Betik `--method port-forward` ile (client Pod'u yokken) çalışıyor mu? Sonuç:
- [ ] `kubectl apply --validate=false` hata 1'i sessizce geçiyor mu (kabul edilmeyen düzeltme)? Sonuç:
- [ ] `podman pull registry.k8s.io/e2e-test-images/agnhost:2.68` ana makinede `not found` veriyor mu? Sonuç:

---

## Gerçek çıktıyla değiştirilecek örnek çıktılar

Labları çalıştırdıktan sonra aşağıdaki "Örnek çıktı" bloklarının yerine (arındırılmış) gerçek çıktı konabilir. Kanıt dosyasının yolunu sağ sütuna yazın; materyal güncellenirken blok başlığı "Örnek çıktı"dan "Gerçek çıktı (RHEL 10, tarih)" biçimine çevrilir.

| # | Yer | Blok | Kanıt dosyası |
|---|---|---|---|
| 1 | LAB-04-01 | `kind create cluster` çıktısı, `kubectl get nodes`, `kubectl get pods -A`, kube-proxy modu | |
| 2 | LAB-04-02 | Pod oluşturma, `describe` Events, `spec` değişikliği reddi | |
| 3 | LAB-04-03 | `rollout status`, bozuk sürümde zaman aşımı, `rollout history`, `undo` | |
| 4 | LAB-04-04 | `get endpointslices`, DNS (`resolv.conf`, `nslookup`), `targetPort` hatası | |
| 5 | LAB-04-05 | ConfigMap/Secret `get -o yaml` (Secret değeri `<SECRET>`), dosyaya yansıma, `CreateContainerConfigError` | |
| 6 | LAB-04-06 | Probe olayları, `OOMKilled` `describe` çıktısı | |
| 7 | LAB-04-07 | Job tamamlanma, `BackoffLimitExceeded`, CronJob listesi | |
| 8 | LAB-04-08 | PVC `WaitForFirstConsumer` → `Bound`, Ingress, cloud-provider-kind ile `curl` | |
| 9 | LAB-04-09 | Her katmanın belirtisi ve betiğin ara/son çıktıları | |
| 10 | `challenge-solutions.md` | Bölüm 2–10'daki örnek çıktılar | |
| 11 | `demo-script.md` | Demo A/B/C örnek çıktıları | |
