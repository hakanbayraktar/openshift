# Terimler Sözlüğü

Bu sözlük, eğitim materyalinin tamamında kullanılan terimlerin tek kaynağıdır. Bir terim ilk geçtiğinde Türkçe karşılığı ve parantez içinde İngilizcesi yazılır; sonraki kullanımlarda aşağıdaki "Metinde kullanım" sütunu esas alınır.

Kubernetes ve OpenShift kaynak adları (`Pod`, `Deployment`, `Route` vb.) çevrilmez ve kod biçiminde yazılır.

## Nasıl kullanılır?

- Yeni bir modülde sözlükte olmayan bir terim geçiyorsa önce buraya eklenir, sonra metinde kullanılır.
- Satırlar alfabetik sıradadır (İngilizce terime göre).
- "İlk modül" sütunu, terimin ilk kez açıklandığı modülü gösterir.

## Genel ve Linux

| İngilizce | Türkçe karşılık | Metinde kullanım | İlk modül |
|---|---|---|---|
| bring your own subscription (BYOS) | kendi aboneliğini getir | BYOS | M01 |
| command line interface (CLI) | komut satırı arayüzü | CLI | M00 |
| Developer Subscription for Individuals | Bireyler için Developer Subscription | Developer Subscription | M01 |
| distribution | dağıtım | dağıtım | M01 |
| environment variable | ortam değişkeni | ortam değişkeni | M01 |
| file system | dosya sistemi | dosya sistemi | M01 |
| google-sudoers (grup) | google-sudoers | `google-sudoers` grubu | M01 |
| group | grup | grup | M01 |
| guest agent | misafir ajanı | misafir ajanı | M01 |
| hard link | sabit bağ | sabit bağ | M01 |
| hardware virtualization | donanım sanallaştırma | donanım sanallaştırma | M00 |
| inode | dosya düğümü (Kubernetes `node` = düğüm ile karıştırmayın) | inode | M01 |
| journal (journald) | günlük (journal) | journal | M01 |
| kernel | çekirdek | çekirdek (kernel) | M01 |
| log | günlük kaydı | log | M01 |
| octal notation | sekizlik gösterim | sekizlik gösterim | M01 |
| OS Login | OS Login | OS Login | M01 |
| package manager | paket yöneticisi | paket yöneticisi | M01 |
| package repository | paket deposu (Git `repository` = depo/repo ile karıştırmayın) | paket deposu | M01 |
| pay-as-you-go (PAYG) | kullandıkça öde | PAYG | M01 |
| permission | izin | izin | M01 |
| pipe | boru | pipe | M01 |
| process | süreç | süreç | M01 |
| Red Hat Update Infrastructure (RHUI) | Red Hat Update Infrastructure (RHUI) | RHUI | M01 |
| redirection | yönlendirme | yönlendirme | M01 |
| repository (Git) | depo | repo | M00 |
| RHCSA | RHCSA (Red Hat Certified System Administrator) | RHCSA | M01 |
| root cause | kök neden | kök neden | M01 |
| root directory | kök dizin | kök dizin (`/`) | M01 |
| service (systemd) | servis | servis | M01 |
| setgid | setgid biti | setgid | M01 |
| shebang | shebang | shebang | M01 |
| shell | kabuk | shell | M01 |
| signal | sinyal | sinyal | M01 |
| standard streams (stdin, stdout, stderr) | standart girdi, standart çıktı, standart hata | stdin, stdout, stderr | M01 |
| sticky bit | yapışkan bit | sticky bit | M01 |
| subscription-manager | subscription-manager | `subscription-manager` | M01 |
| symbolic link | sembolik bağ | sembolik bağ | M01 |
| systemd unit | systemd birimi (depolama `volume` = birim ile karıştırmayın) | birim, `unit` | M01 |
| terminal | terminal | terminal | M00 |
| user | kullanıcı | kullanıcı | M01 |
| version control | sürüm kontrolü | sürüm kontrolü | M00 |

## Ağ

| İngilizce | Türkçe karşılık | Metinde kullanım | İlk modül |
|---|---|---|---|
| authoritative name server | yetkili ad sunucusu | yetkili sunucu | M02 |
| broadcast address | yayın adresi | yayın adresi | M02 |
| certificate authority (CA) | sertifika otoritesi | CA | M02 |
| CIDR notation | CIDR gösterimi | CIDR | M02 |
| default gateway | varsayılan ağ geçidi | varsayılan ağ geçidi | M02 |
| DNS record | DNS kaydı | DNS kaydı | M02 |
| Domain Name System (DNS) | DNS | DNS | M02 |
| Dynamic Host Configuration Protocol (DHCP) | DHCP | DHCP | M02 |
| encapsulation | kapsülleme | kapsülleme | M02 |
| hop | atlama | atlama | M02 |
| HTTP status code | HTTP durum kodu | durum kodu | M02 |
| IP address | IP adresi | IP adresi | M02 |
| lease (DHCP) | kira | kira | M02 |
| link-local address | yerel bağlantı adresi | link-local adres | M02 |
| loopback | geri döngü | loopback | M02 |
| MAC address | MAC adresi | MAC adresi | M02 |
| masquerade (SNAT) | maskeleme | maskeleme | M02 |
| neighbor table (ARP) | komşu tablosu (ARP) | komşu tablosu | M02 |
| netmask (subnet mask) | ağ maskesi | maske | M02 |
| network address | ağ adresi | ağ adresi | M02 |
| network address translation (NAT) | ağ adresi dönüştürme | NAT | M02 |
| OSI model | OSI modeli | OSI modeli | M02 |
| packet | paket | paket | M02 |
| port | port | port | M02 |
| port forwarding (DNAT) | port yönlendirme | port yönlendirme | M02 |
| prefix length | ön ek uzunluğu | ön ek | M02 |
| private address | özel adres | özel adres | M02 |
| protocol | protokol | protokol | M02 |
| public address | genel adres | genel adres | M02 |
| resolver | çözümleyici | çözümleyici | M02 |
| reverse DNS (PTR) | ters DNS | ters DNS | M02 |
| routing | yönlendirme (ağ) | routing | M02 |
| routing table | routing tablosu | routing tablosu | M02 |
| self-signed certificate | kendinden imzalı sertifika | kendinden imzalı sertifika | M02 |
| Server Name Indication (SNI) | SNI | SNI | M02 |
| socket | soket | soket | M02 |
| Subject Alternative Name (SAN) | SAN | SAN | M02 |
| subnet | alt ağ | alt ağ (subnet) | M02 |
| TCP / UDP | TCP / UDP | TCP, UDP | M02 |
| TCP/IP model | TCP/IP modeli | TCP/IP modeli | M02 |
| three-way handshake | üçlü el sıkışma | el sıkışma | M02 |
| time to live (TTL) | TTL | TTL | M02 |
| TLS | TLS | TLS | M02 |
| TLS certificate | TLS sertifikası | sertifika | M02 |
| trust store | güven deposu | güven deposu | M02 |
| wildcard record | joker kayıt | joker kayıt | M02 |

## Container

| İngilizce | Türkçe karşılık | Metinde kullanım | İlk modül |
|---|---|---|---|
| arbitrary user ID | rastgele kullanıcı kimliği (OpenShift'in container'ı image'daki `USER` yerine rastgele UID ile çalıştırması) | rastgele UID | M03 |
| bind mount | dizin bağlama (ana makine dizinini container'a bağlama) | bind mount | M03 |
| build context | build bağlamı (`podman build`'e verilen dizin) | build bağlamı | M03 |
| container | container | container | M03 |
| container image | container imajı | image | M03 |
| container runtime (OCI runtime) | container çalışma zamanı (ör. `crun`) | container çalışma zamanı, OCI runtime | M03 |
| Containerfile | Containerfile | `Containerfile` | M03 |
| .containerignore | `.containerignore` (build bağlamında hariç tutulacak dosya listesi) | `.containerignore` | M03 |
| control group (cgroup) | kontrol grubu | cgroup | M03 |
| daemon | arka plan servisi (Podman daemon kullanmaz) | daemon | M03 |
| digest | özet (image içeriğinin değişmez SHA-256 özeti) | digest | M03 |
| ENTRYPOINT / CMD | `ENTRYPOINT` (sabit ana komut) / `CMD` (varsayılan komut veya argüman) | `ENTRYPOINT`, `CMD` | M03 |
| exec form / shell form | JSON biçimi / shell biçimi (`CMD ["a", "b"]` ile `CMD a b`) | JSON biçimi, shell biçimi | M03 |
| fully qualified image name | tam nitelikli image adı (registry adresi dahil) | tam ad | M03 |
| image index (multi-arch image) | image dizini (çok mimarili image) | image dizini | M03 |
| image layer cache | katman önbelleği (build'de değişmeyen adımların yeniden kullanılması) | önbellek | M03 |
| infra container | infra container (Podman'da Pod'un namespace'lerini tutan container) | infra container | M03 |
| layer | katman | katman (layer) | M03 |
| multi-stage build | çok aşamalı build | çok aşamalı build | M03 |
| named volume | adlandırılmış volume (Podman'ın yönettiği, adı olan veri alanı) | adlandırılmış volume | M03 |
| namespace (Linux) | Linux ad alanı | Linux namespace | M03 |
| Open Container Initiative (OCI) | OCI (image ve çalışma zamanı standartları) | OCI | M03 |
| pasta | pasta (rootless container ağ aracı) | `pasta` | M03 |
| PID 1 | PID 1 (container'ın ana süreci) | PID 1 | M03 |
| Podman machine | Podman machine (macOS ve Windows'ta Podman'ın kullandığı Linux sanal makinesi) | Podman machine | M03 |
| port publishing | port yayımlama (`-p`) | port yayımlama | M03 |
| registry | imaj deposu | registry | M03 |
| rootless | root yetkisi olmadan | rootless | M03 |
| short name | kısa ad (registry'si yazılmamış image adı) | kısa ad | M03 |
| sidecar | yardımcı container (aynı Pod'daki ikinci container) | yardımcı container (sidecar) | M03 |
| subordinate UID/GID (subuid/subgid) | alt kullanıcı kimliği / alt grup kimliği | alt UID/GID aralığı, `subuid`/`subgid` | M03 |
| tag | etiket (imaj) | tag | M03 |
| tag pinning | tag sabitleme (`latest` yerine sürüm tag'i yazma) | tag sabitleme | M03 |
| Universal Base Image (UBI) | UBI (Red Hat'in serbestçe dağıtılabilen taban image ailesi) | UBI | M03 |
| user namespace | kullanıcı namespace'i (container içi UID'leri ana makine UID'lerine eşler) | kullanıcı namespace'i | M03 |
| volume | depolama birimi (systemd `unit` = birim ile karıştırmayın) | volume | M03 |

## Kubernetes ve OpenShift

| İngilizce | Türkçe karşılık | Metinde kullanım | İlk modül |
|---|---|---|---|
| access mode | erişim modu (`ReadWriteOnce`, `ReadWriteMany` vb.) | erişim modu | M04 |
| actual state | gerçek durum (cluster'da o anda olan; `status` altında görünür) | gerçek durum | M04 |
| annotation | açıklama (seçim için kullanılmayan anahtar–değer bilgisi; metindeki "Açıklama:" paragraflarıyla karıştırmayın) | annotation | M04 |
| API server | API sunucusu | API sunucusu | M04 |
| cluster | küme | cluster | M04 |
| `ClusterIP` | `ClusterIP` (yalnızca cluster içinden erişilen sanal IP'li Service türü; varsayılan) | `ClusterIP` | M04 |
| context | bağlam (kubeconfig'te cluster + kullanıcı + varsayılan namespace üçlüsü) | context | M04 |
| control plane | kontrol düzlemi | control plane | M04 |
| controller | denetleyici | denetleyici | M04 |
| CPU throttling | CPU kısılması (CPU limiti aşılınca container'ın yavaşlatılması; öldürülmez) | CPU throttling | M04 |
| `CrashLoopBackOff` | `CrashLoopBackOff` (sürekli çöken container'ın artan bekleme süreleriyle yeniden başlatılma durumu; çevrilmez) | `CrashLoopBackOff` | M04 |
| `CreateContainerConfigError` | `CreateContainerConfigError` (Pod'un başvurduğu ConfigMap/Secret veya anahtarı bulunamadığında görülen durum; çevrilmez) | `CreateContainerConfigError` | M04 |
| declarative | bildirimsel | bildirimsel (declarative) | M04 |
| desired state | istenen durum (manifest'te `spec` altında yazılan hedef) | istenen durum | M04 |
| dynamic provisioning | dinamik sağlama (PVC'ye göre PV'nin otomatik oluşturulması) | dinamik sağlama | M04 |
| `EndpointSlice` | uç nokta dilimi (Service'in arkasındaki hazır Pod IP'lerinin listesi) | `EndpointSlice` | M04 |
| etcd | etcd (cluster durumunu saklayan anahtar–değer veritabanı) | etcd | M04 |
| `ExternalName` | `ExternalName` (cluster dışındaki bir DNS adına takma ad veren Service türü) | `ExternalName` | M04 |
| Gateway API | Gateway API (Ingress'in halefi olan yeni nesil trafik yönlendirme API'si; çevrilmez) | Gateway API | M04 |
| `ImagePullBackOff` | `ImagePullBackOff` (image çekilemediği için yeniden denemeler arasında beklenen durum; çevrilmez) | `ImagePullBackOff` | M04 |
| imperative | buyurgan | buyurgan (imperative) | M04 |
| Ingress controller | Ingress denetleyicisi (`Ingress` nesnelerini okuyup trafiği taşıyan yazılım) | Ingress denetleyicisi | M04 |
| `IngressClass` | Ingress sınıfı (Ingress'i hangi denetleyicinin işleyeceğini belirler) | `IngressClass` | M04 |
| `Job` / `CronJob` | `Job` (bitip giden, tek seferlik iş) / `CronJob` (zamanlanmış olarak tekrar eden iş) | `Job`, `CronJob` | M04 |
| kind node image | düğüm image'ı (`kind`'ın node container'ını oluşturduğu `kindest/node` image'ı) | düğüm image'ı | M04 |
| kube-proxy | kube-proxy (node üzerinde Service kurallarını kuran bileşen; `iptables` kipi veya `nftables` kipi ile çalışır) | kube-proxy | M04 |
| kubeconfig | kubeconfig (`kubectl`'in hangi cluster'a, hangi kimlikle bağlanacağını tutan dosya) | kubeconfig | M04 |
| kubelet | kubelet (her node'da Pod'ların container'larını başlatan ve izleyen ajan) | kubelet | M04 |
| label | etiket | label | M04 |
| liveness probe | canlılık sağlık kontrolü (başarısız olursa container yeniden başlatılır) | liveness probe | M04 |
| `LoadBalancer` | `LoadBalancer` (harici yük dengeleyici isteyen Service türü) | `LoadBalancer` | M04 |
| manifest | bildirim dosyası | manifest | M04 |
| namespace (Kubernetes) | ad alanı | namespace | M04 |
| node | düğüm | node | M04 |
| `NodePort` | `NodePort` (her node'da 30000–32767 aralığından bir port açan Service türü) | `NodePort` | M04 |
| `OOMKilled` | `OOMKilled` (bellek limitini aşan container'ın çekirdek tarafından öldürülmesi, çıkış kodu 137; çevrilmez) | `OOMKilled` | M04 |
| orchestration | orkestrasyon (container'ları otomatik yerleştirme, izleme, ölçekleme ve güncelleme) | orkestrasyon | M04 |
| PersistentVolume (PV) | kalıcı birim | `PersistentVolume` (PV) | M04 |
| PersistentVolumeClaim (PVC) | kalıcı birim talebi | `PersistentVolumeClaim` (PVC) | M04 |
| port-forward | port tüneli (`kubectl port-forward`; ağdaki "port yönlendirme (DNAT)" ile karıştırmayın) | `port-forward` | M04 |
| probe | sağlık kontrolü | probe | M04 |
| project (OpenShift) | proje | project | M06 |
| QoS class | hizmet kalitesi sınıfı (`Guaranteed`, `Burstable`, `BestEffort`) | QoS sınıfı | M04 |
| readiness probe | hazır olma sağlık kontrolü (başarısız olursa Pod Service'ten çıkarılır, yeniden başlatılmaz) | readiness probe | M04 |
| reclaim policy | geri kazanma ilkesi (`reclaimPolicy`: PVC silinince PV'nin akıbetini belirler) | `reclaimPolicy` | M04 |
| reconciliation loop | uzlaştırma döngüsü (denetleyicinin gerçek durumu istenen duruma yaklaştırma döngüsü) | uzlaştırma döngüsü | M04 |
| `ReplicaSet` | `ReplicaSet` (belirli sayıda özdeş Pod'u ayakta tutan denetleyici nesnesi) | `ReplicaSet` | M04 |
| resource limit | kaynak sınırı | limit | M04 |
| resource request | kaynak isteği | request | M04 |
| rolling update | yuvarlanan güncelleme (Pod'ların yeni sürümle kademeli değiştirilmesi) | yuvarlanan güncelleme | M04 |
| rollout | yeni sürümün kademeli devreye alınması | rollout | M07 |
| scheduler | zamanlayıcı (yeni Pod için node seçen bileşen) | zamanlayıcı | M04 |
| selector | seçici | selector | M04 |
| self-healing | kendini onarma (çöken veya silinen Pod'un yerine otomatik yenisinin konması) | kendini onarma | M04 |
| server-side dry run | sunucu tarafı deneme çalıştırması (`--dry-run=server`: nesne API sunucusunda doğrulanır ama kaydedilmez; `--dry-run=client` yalnızca istemci tarafında üretir) | `--dry-run=server` | M04 |
| service discovery | servis keşfi (uygulamaların birbirini IP yerine adla bulması, cluster içi DNS) | servis keşfi | M04 |
| Source-to-Image (S2I) | kaynaktan imaja | S2I | M07 |
| startup probe | başlangıç sağlık kontrolü (yavaş açılan uygulamalarda diğer probe'ları açılış bitene kadar bekletir) | startup probe | M04 |
| `StorageClass` | depolama sınıfı (PVC'ye göre PV'yi otomatik oluşturan depolama türü tanımı) | `StorageClass` | M04 |
| version skew | sürüm kayması (istemci ile API sunucusu arasındaki alt sürüm farkı; `kubectl` için en fazla 1) | sürüm kayması | M04 |
| workload | iş yükü | iş yükü | M04 |

## Red Hat ekosistemi ve OpenShift platformu

| İngilizce | Türkçe karşılık | Metinde kullanım | İlk modül |
|---|---|---|---|
| `Route` | `Route` (OpenShift'in dış HTTP/HTTPS trafiğini bir Service'e yönlendiren kaynağı; çevrilmez) | `Route` | M05 |
| catalog source | katalog kaynağı (OLM'in Operator listesini okuduğu `CatalogSource` nesnesi) | `CatalogSource` | M05 |
| CentOS Stream | CentOS Stream (Fedora ile RHEL arasındaki "orta akış" dağıtımı) | CentOS Stream | M05 |
| CentOS Stream CoreOS (SCOS) | CentOS Stream CoreOS (OKD node'larının işletim sistemi) | SCOS | M05 |
| certified operator | sertifikalı Operator (yazılım üreticisinin desteklediği, Red Hat ile paketlenen Operator) | sertifikalı Operator | M05 |
| Cluster Version Operator (CVO) | Cluster Version Operator (cluster sürümünü ve güncellemeyi yöneten Operator) | CVO | M05 |
| community operator | topluluk Operator'ı (resmî desteği olmayan Operator) | topluluk Operator'ı | M05 |
| Developer Sandbox | Developer Sandbox (Red Hat'in 30 günlük, ücretsiz, paylaşımlı OpenShift ortamı) | Sandbox | M00 |
| edge TLS termination | edge TLS sonlandırma (TLS router'da sonlanır, Pod'a düz HTTP gider) | edge | M05 |
| edition | ürün paketi (aynı OpenShift'in farklı kapsamla sunulan paketleri: OKE, OCP, Platform Plus, OVE) | ürün paketi | M05 |
| End of Life (EOL) | ömür sonu | ömür sonu (EOL) | M05 |
| evaluation subscription (trial) | değerlendirme aboneliği (süreli deneme hakkı) | değerlendirme, deneme | M05 |
| Extended Update Support (EUS) | uzatılmış güncelleme desteği | EUS | M05 |
| Fedora CoreOS (FCOS) | Fedora CoreOS (otomatik güncellenen, container odaklı minimal işletim sistemi) | Fedora CoreOS | M05 |
| hosted control planes (HCP) | barındırılan control plane (control plane ayrı bir yönetim cluster'ında çalışır) | HCP | M05 |
| Ignition | Ignition (RHCOS'un ilk açılış yapılandırma aracı) | Ignition | M05 |
| immutable operating system | değişmez işletim sistemi (paket paket değil, bütün olarak güncellenen işletim sistemi) | değişmez işletim sistemi | M05 |
| KubeVirt | KubeVirt (Kubernetes üzerinde VM çalıştıran upstream proje) | KubeVirt | M05 |
| lifecycle | yaşam döngüsü (tam destek, bakım desteği, uzatılmış destek, ömür sonu evreleri) | yaşam döngüsü | M05 |
| Machine Config Operator (MCO) | makine yapılandırma Operator'ı (RHCOS node yapılandırmasını yönetir) | MCO | M05 |
| managed service | yönetilen hizmet (cluster'ı Red Hat ve bulut sağlayıcısının işlettiği OpenShift) | yönetilen hizmet | M05 |
| Microsoft Azure Red Hat OpenShift (ARO) | Microsoft Azure üzerinde Red Hat ve Microsoft'un birlikte işlettiği yönetilen OpenShift | ARO | M05 |
| OKD | OKD (OpenShift'e güç veren, topluluk destekli Kubernetes dağıtımı) | OKD | M05 |
| OpenShift Cluster Manager (OCM) | OpenShift Cluster Manager (Hybrid Cloud Console'un OpenShift bölümü) | OpenShift Cluster Manager | M05 |
| OpenShift Dedicated | OpenShift Dedicated (Red Hat'in Google Cloud üzerinde işlettiği yönetilen OpenShift) | OpenShift Dedicated | M05 |
| OpenShift Local (CRC) | OpenShift Local (eski adı CodeReady Containers; tek node'lu yerel OpenShift) | OpenShift Local | M00 |
| OpenShift Virtualization | OpenShift Virtualization (KubeVirt tabanlı, OpenShift'te VM çalıştırma özelliği) | OpenShift Virtualization | M05 |
| OpenShift Virtualization Engine (OVE) | OpenShift Virtualization Engine (yalnızca VM çalıştırmak için OpenShift paketi) | OVE | M05 |
| Operator | Operator (bir yazılımın kurulum ve işletme bilgisini koda döken denetleyici; çevrilmez) | Operator | M05 |
| Operator Lifecycle Manager (OLM) | Operator yaşam döngüsü yöneticisi | OLM | M05 |
| pull secret | pull secret (Red Hat registry'lerinden image çekmeye yarayan, hesaba özel kimlik dosyası; paroladır) | pull secret | M00 |
| Red Hat Customer Portal | Red Hat Customer Portal (`access.redhat.com`) | Customer Portal | M05 |
| Red Hat Ecosystem Catalog | Red Hat Ecosystem Catalog (`catalog.redhat.com`) | Ecosystem Catalog | M05 |
| Red Hat Enterprise Linux CoreOS (RHCOS) | RHCOS (OpenShift node'larının değişmez işletim sistemi) | RHCOS | M05 |
| Red Hat Hybrid Cloud Console | Red Hat Hybrid Cloud Console (`console.redhat.com`) | Hybrid Cloud Console | M05 |
| Red Hat OpenShift Service on AWS (ROSA) | AWS üzerinde AWS ve Red Hat'in birlikte işlettiği yönetilen OpenShift | ROSA | M05 |
| Red Hat Virtualization (RHV) | Red Hat Virtualization (ömrünü tamamlamış KVM tabanlı sanallaştırma ürünü) | RHV | M05 |
| registry service account | registry hizmet hesabı (`registry.redhat.io` için kişisel parola yerine kullanılan kimlik) | registry service account | M05 |
| rpm-ostree | rpm-ostree (RHCOS'ta değişmez, katmanlı işletim sistemi güncellemesi) | `rpm-ostree` | M05 |
| Security Context Constraints (SCC) | güvenlik bağlamı kısıtı (Pod'un hangi kullanıcı ve yetkilerle çalışabileceğini belirleyen OpenShift kuralı) | SCC | M05 |
| self-managed | kendi yönettiğiniz (cluster'ı kendi altyapınızda sizin kurup işlettiğiniz model) | kendi yönettiğiniz | M05 |
| self-support | kendi kendine destek (destek vakası açılamayan destek düzeyi) | kendi kendine destek | M05 |
| session stickiness | oturum yapışkanlığı (Route çerezinin istemciyi aynı Pod'a götürmesi) | oturum yapışkanlığı | M05 |
| software catalog (OperatorHub) | software catalog (Web Console'da Operator'ların bulunup kurulduğu arayüz; eski adı OperatorHub) | software catalog | M05 |
| subscription | abonelik | abonelik | M05 |
| upstream / downstream | üst akış / alt akış (topluluk projesi / ondan türetilen ürün) | upstream, downstream | M05 |
| Web Console | web konsolu (OpenShift'in tarayıcı arayüzü) | Web Console | M05 |