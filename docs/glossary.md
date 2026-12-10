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
| Architecture Decision Record (ADR) | mimari karar kaydı | ADR | M16 |
| baseboard management controller (BMC) | sunucu uzaktan yönetim kartı | BMC | M16 |
| bring your own subscription (BYOS) | kendi aboneliğini getir | BYOS | M01 |
| command line interface (CLI) | komut satırı arayüzü | CLI | M00 |
| composefs | composefs (RHCOS'ta salt okunur kök dosya sistemini içerik doğrulamalı biçimde bağlayan Linux mekanizması; çevrilmez) | `composefs` | M09 |
| cost allocation tag | maliyet ayırma etiketi (bulut maliyetlerini proje veya ekip bazında gruplamak için kaynaklara eklenen etiket) | maliyet ayırma etiketi | M17 |
| day 1 / day 2 | birinci gün / ikinci gün (kurulum anı kararları ile kurulum sonrası işletim işleri) | day 1 / day 2, birinci gün / ikinci gün | M16 |
| destroy (cluster) | imha (`openshift-install destroy cluster` ile cluster'ın bulut kaynaklarıyla birlikte silinmesi) | imha (destroy) | M17 |
| Developer Subscription for Individuals | Bireyler için Developer Subscription | Developer Subscription | M01 |
| distribution | dağıtım | dağıtım | M01 |
| drop-in (systemd) | systemd ek dosyası (bir birimin tanımını özgün dosyasına dokunmadan genişleten veya değiştiren küçük yapılandırma dosyası) | ek dosyası (drop-in) | M18 |
| dump | döküm (verinin metin olarak dışa aktarılmış hali, ör. `pg_dump` çıktısı; yedekten (backup) farklı olarak tek başına geri yükleme planı değildir) | döküm (dump) | M08 |
| environment variable | ortam değişkeni | ortam değişkeni | M01 |
| exit code | çıkış kodu (bir sürecin bitince döndürdüğü sayı; `0` başarı, `137` SIGKILL/`OOMKilled`, `1` uygulama hatası) | çıkış kodu | M08 |
| fencing | sağlıksız node'u (genellikle BMC üzerinden) güvenle kapatma | fencing | M16 |
| file system | dosya sistemi | dosya sistemi | M01 |
| google-sudoers (grup) | google-sudoers | `google-sudoers` grubu | M01 |
| group | grup | grup | M01 |
| guest agent | misafir ajanı | misafir ajanı | M01 |
| hard link | sabit bağ | sabit bağ | M01 |
| hardware virtualization | donanım sanallaştırma | donanım sanallaştırma | M00 |
| hibernation | hazırda bekletme (cluster makinelerinin kapatılıp sonradan yeniden açılması) | hazırda bekletme (hibernation) | M17 |
| inode | dosya düğümü (Kubernetes `node` = düğüm ile karıştırmayın) | inode | M01 |
| journal (journald) | günlük (journal) | journal | M01 |
| kernel | çekirdek | çekirdek (kernel) | M01 |
| least privilege | en az yetki (bir kimliğe yalnızca işini yapmaya yetecek kadar izin verme ilkesi) | en az yetki | M10 |
| log | günlük kaydı | log | M01 |
| octal notation | sekizlik gösterim | sekizlik gösterim | M01 |
| orphan resource | yetim kaynak (cluster silindikten sonra bulutta kalıp ücretlenmeye devam eden kaynak) | yetim kaynak | M17 |
| OS Login | OS Login | OS Login | M01 |
| package manager | paket yöneticisi | paket yöneticisi | M01 |
| package repository | paket deposu (Git `repository` = depo/repo ile karıştırmayın) | paket deposu | M01 |
| pay-as-you-go (PAYG) | kullandıkça öde | PAYG | M01 |
| permission | izin | izin | M01 |
| pipe | boru | pipe | M01 |
| process | süreç | süreç | M01 |
| quorum | çoğunluk (dağıtık bir sistemin karar alabilmesi için ayakta olması gereken üye çoğunluğu) | quorum (çoğunluk) | M16 |
| Raft | Raft (dağıtık üyelerin bir lider seçip her yazmayı çoğunluk onayıyla kalıcı kıldığı uzlaşma algoritması; etcd bunu kullanır) | Raft | M09 |
| Red Hat Update Infrastructure (RHUI) | Red Hat Update Infrastructure (RHUI) | RHUI | M01 |
| redirection | yönlendirme | yönlendirme | M01 |
| repository (Git) | depo | repo | M00 |
| RHCSA | RHCSA (Red Hat Certified System Administrator) | RHCSA | M01 |
| rich rule (firewalld) | zengin kural (firewalld'da kaynak adresi, port ve protokol gibi koşulları birlikte tanımlayan kural) | zengin kural (rich rule) | M18 |
| root cause | kök neden | kök neden | M01 |
| root directory | kök dizin | kök dizin (`/`) | M01 |
| service (systemd) | servis | servis | M01 |
| Service Control Policy (SCP) | hizmet denetim ilkesi (AWS Organizations'ta hesapların kullanabileceği en yüksek izinleri sınırlayan ilke) | hizmet denetim ilkesi (SCP) | M17 |
| Service Quotas | Service Quotas (AWS'de hizmet kotalarının görüldüğü ve artırım isteğinin açıldığı hizmet; çevrilmez) | Service Quotas | M17 |
| setgid | setgid biti | setgid | M01 |
| shared responsibility model | paylaşılan sorumluluk modeli (bulut sağlayıcı, Red Hat ve müşteri arasındaki sorumluluk paylaşımı) | paylaşılan sorumluluk modeli | M17 |
| shebang | shebang | shebang | M01 |
| shell | kabuk | shell | M01 |
| signal | sinyal | sinyal | M01 |
| stack trace / traceback | yığın izi (bir programın hata anında hangi fonksiyon çağrılarının içinde olduğunu gösteren döküm) | yığın izi (stack trace) | M08 |
| standard streams (stdin, stdout, stderr) | standart girdi, standart çıktı, standart hata | stdin, stdout, stderr | M01 |
| state (Terraform) | durum dosyası (Terraform'un yönettiği kaynakların kayıtlı durumunu tutan dosya; sırdır, repoya girmez) | durum dosyası (state) | M17 |
| sticky bit | yapışkan bit | sticky bit | M01 |
| subscription-manager | subscription-manager | `subscription-manager` | M01 |
| symbolic link | sembolik bağ | sembolik bağ | M01 |
| symptom / root cause | belirti / kök neden (`CrashLoopBackOff` gibi durumlar belirtidir; teşhis kök nedeni arar) | belirti, kök neden | M08 |
| systemd unit | systemd birimi (depolama `volume` = birim ile karıştırmayın) | birim, `unit` | M01 |
| terminal | terminal | terminal | M00 |
| ticket | destek talebi (bir arızanın veya isteğin kayıt altına alındığı iş kaydı) | destek talebi (ticket) | M08 |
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
| Elastic IP | Elastic IP (AWS'de bir kaynağa bağlanıp ayrılabilen sabit genel IPv4 adresi; çevrilmez) | Elastic IP | M17 |
| encapsulation | kapsülleme | kapsülleme | M02 |
| hop | atlama | atlama | M02 |
| HTTP status code | HTTP durum kodu | durum kodu | M02 |
| IP address | IP adresi | IP adresi | M02 |
| lease (DHCP) | kira | kira | M02 |
| link-local address | yerel bağlantı adresi | link-local adres | M02 |
| loopback | geri döngü | loopback | M02 |
| MAC address | MAC adresi | MAC adresi | M02 |
| masquerade (SNAT) | maskeleme | maskeleme | M02 |
| NAT gateway | NAT gateway (AWS'de özel alt ağdaki kaynakların internete çıkışını sağlayan yönetilen ağ adresi dönüştürme hizmeti; çevrilmez) | NAT gateway | M17 |
| neighbor table (ARP) | komşu tablosu (ARP) | komşu tablosu | M02 |
| netmask (subnet mask) | ağ maskesi | maske | M02 |
| network address | ağ adresi | ağ adresi | M02 |
| network address translation (NAT) | ağ adresi dönüştürme | NAT | M02 |
| network namespace | ağ ad alanı (kendi arayüzleri, adresleri ve routing tablosu olan yalıtılmış ağ yığını; container ağ yalıtımının dayandığı Linux çekirdek özelliği) | ağ ad alanı | M18 |
| NS delegation | NS delegasyonu (bir alt alanın yönetiminin NS kayıtlarıyla başka bir ad sunucusuna devredilmesi) | NS delegasyonu | M17 |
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
| user-mode networking | user-mode ağ kipi (OpenShift Local'da VM ağ yığınının host'taki kullanıcı servisinde çalışması) | user-mode ağ kipi | M16 |
| virtual IP (VIP) | sanal IP (belirli bir makineye bağlı olmayan, cluster içinde sağlıklı bir node'a taşınan IP adresi) | VIP | M16 |
| wildcard certificate | joker sertifika (`*.apps.<alan>` gibi bir alt alan adındaki bütün adlara geçerli TLS sertifikası; OpenShift router'ının varsayılan sertifikası) | joker sertifika | M07 |
| wildcard record | joker kayıt | joker kayıt | M02 |

## Container

| İngilizce | Türkçe karşılık | Metinde kullanım | İlk modül |
|---|---|---|---|
| arbitrary user ID | rastgele kullanıcı kimliği (OpenShift'in container'ı image'daki `USER` yerine rastgele UID ile çalıştırması) | rastgele UID | M03 |
| bind mount | dizin bağlama (ana makine dizinini container'a bağlama) | bind mount | M03 |
| build context | build bağlamı (`podman build`'e verilen dizin) | build bağlamı | M03 |
| conmon | conmon (CRI-O'nun her container için başlattığı, container'ın çıktısını ve çıkış kodunu izleyen küçük izleme süreci) | `conmon` | M09 |
| container | container | container | M03 |
| container image | container imajı | image | M03 |
| container runtime (OCI runtime) | container çalışma zamanı (ör. `crun`) | container çalışma zamanı, OCI runtime | M03 |
| Containerfile | Containerfile | `Containerfile` | M03 |
| .containerignore | `.containerignore` (build bağlamında hariç tutulacak dosya listesi) | `.containerignore` | M03 |
| control group (cgroup) | kontrol grubu | cgroup | M03 |
| CRI-O | CRI-O (kubelet'in Container Runtime Interface üzerinden konuştuğu, OpenShift node'larındaki container motoru; container'ı başlatmak için OCI runtime'ı çağırır) | CRI-O | M09 |
| `crictl` | `crictl` (node'da CRI-O'ya doğrudan soran komut satırı aracı: `pods`, `ps`, `inspect`, `logs`; yalnızca teşhis için) | `crictl` | M09 |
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
| Pod sandbox | Pod sandbox'ı (CRI-O'nun bir Pod için oluşturduğu ağ ve Linux namespace kabuğu; container'lar bunun içinde çalışır. `crictl pods` sandbox, `crictl ps` container listeler) | Pod sandbox'ı | M09 |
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
| access token | erişim token'ı (kimlik doğrulama sonrası API isteklerinde kullanılan gizli belirteç; OpenShift OAuth token'ları `sha256~` ile başlar; paroladır) | erişim token'ı, token | M06 |
| actual state | gerçek durum (cluster'da o anda olan; `status` altında görünür) | gerçek durum | M04 |
| admission control | kabul denetimi (kimlik doğrulama ve yetkilendirme sonrası isteği doğrulayan veya değiştiren API sunucusu aşaması; kota, `LimitRange`, SCC burada devreye girer) | kabul denetimi (admission control) | M06 |
| affinity / anti-affinity | yakınlık / karşıt yakınlık (Pod'un belirli node'lara veya başka Pod'ların yanına yerleşmesini isteme ya da bundan kaçınma kuralı) | affinity, anti-affinity | M10 |
| aggregated API (`APIService`) | toplanmış API (kube-apiserver'ın bir API grubunu kendisi sunmak yerine başka bir API sunucusuna yönlendirmesi; `oc get apiservices`'te `Local` olmayan satırlar, ör. `route.openshift.io` → `openshift-apiserver`) | toplanmış API | M09 |
| annotation | açıklama (seçim için kullanılmayan anahtar–değer bilgisi; metindeki "Açıklama:" paragraflarıyla karıştırmayın) | annotation | M04 |
| API group | API grubu (ilgili kaynakların sürümlendiği ad alanı; `apps/v1`, `route.openshift.io/v1`; çekirdek grup boş adla yazılır: `v1`) | API grubu | M09 |
| API server | API sunucusu | API sunucusu | M04 |
| audit log | denetim günlüğü (API sunucusuna gelen her isteğin kim, ne, ne zaman kaydı; `oc adm node-logs --path=kube-apiserver/audit.log`) | denetim günlüğü (audit log) | M09 |
| authentication / authorization | kimlik doğrulama ("kimsiniz?"; başarısızsa HTTP 401) / yetkilendirme ("bunu yapabilir misiniz?", RBAC; başarısızsa HTTP 403 "cannot …") | kimlik doğrulama (authn), yetkilendirme (authz) | M09 |
| back-off | geri çekilme beklemesi (başarısız bir denemeden sonra yeniden denemeden önce beklenen, her seferinde artan süre; `CrashLoopBackOff` ve `ImagePullBackOff` adındaki "BackOff") | back-off | M08 |
| base (Kustomize) | temel (overlay'lerin üzerine yama yaptığı ortak manifest dizini) | base | M08 |
| blue-green deployment | mavi-yeşil dağıtım (yeni sürümü eskisinin yanında tam kapasiteyle hazırlayıp trafiği tek hamlede çevirme; geri dönüş de tek hamledir) | mavi-yeşil | M07 |
| bound service account token | sınırlı ServiceAccount token'ı (`oc create token` ile üretilen, süresi ve hedef kitlesi sınırlı token; sırdır) | sınırlı SA token'ı | M10 |
| canary release | kanarya yayını (yeni sürüme trafiğin önce küçük bir payını verip ölçerek kademeli artırma) | kanarya | M07 |
| certificate signing request (CSR) | sertifika imzalama isteği (node'un kubelet sertifikası için API'ye gönderdiği istek) | CSR | M16 |
| chart (Helm) | Helm paketi (`Chart.yaml`, `values.yaml` ve `templates/` dizininden oluşan şablonlu manifest paketi) | chart | M08 |
| cluster | küme | cluster | M04 |
| `ClusterIP` | `ClusterIP` (yalnızca cluster içinden erişilen sanal IP'li Service türü; varsayılan) | `ClusterIP` | M04 |
| `ConfigMap` | yapılandırma nesnesi (gizli olmayan yapılandırmayı anahtar–değer olarak tutan nesne; Pod'a ortam değişkeni veya dosya olarak bağlanır; çevrilmez) | `ConfigMap` | M04 |
| `configMapGenerator` | ConfigMap üreteci (Kustomize'ın ConfigMap'i değerlerden veya dosyalardan, adına içerik özeti ekleyerek üretmesi; içerik değişince ad ve dolayısıyla rollout değişir) | `configMapGenerator` | M08 |
| configuration drift | yapılandırma sapması (çalışan sistemin, tanımlı/istenen yapılandırmadan elle değişiklikler yüzünden uzaklaşması) | yapılandırma sapması (drift) | M09 |
| context | bağlam (kubeconfig'te cluster + kullanıcı + varsayılan namespace üçlüsü) | context | M04 |
| controller | denetleyici | denetleyici | M04 |
| control plane | kontrol düzlemi | control plane | M04 |
| CPU throttling | CPU kısılması (CPU limiti aşılınca container'ın yavaşlatılması; öldürülmez) | CPU throttling | M04 |
| `CrashLoopBackOff` | `CrashLoopBackOff` (sürekli çöken container'ın artan bekleme süreleriyle yeniden başlatılma durumu; çevrilmez) | `CrashLoopBackOff` | M04 |
| `CreateContainerConfigError` | `CreateContainerConfigError` (Pod'un başvurduğu ConfigMap/Secret veya anahtarı bulunamadığında görülen durum; çevrilmez) | `CreateContainerConfigError` | M04 |
| CustomResourceDefinition (CRD) | özel kaynak tanımı (API'ye yeni bir kaynak türü ekleyen nesne; Operator'ların API'si genellikle CRD'dir) | CRD | M09 |
| declarative | bildirimsel | bildirimsel (declarative) | M04 |
| desired state | istenen durum (manifest'te `spec` altında yazılan hedef) | istenen durum | M04 |
| downtime | kesinti (uygulamanın istek karşılayamadığı süre; Recreate stratejisinde eski Pod'lar kapanıp yeniler hazır olana kadar oluşur) | kesinti | M07 |
| dynamic provisioning | dinamik sağlama (PVC'ye göre PV'nin otomatik oluşturulması) | dinamik sağlama | M04 |
| `EndpointSlice` | uç nokta dilimi (Service'in arkasındaki hazır Pod IP'lerinin listesi) | `EndpointSlice` | M04 |
| `envFrom` / `valueFrom` | `envFrom` (bir ConfigMap veya Secret'ın bütün anahtarlarını ortam değişkeni yapar) / `valueFrom` (tek bir ortam değişkenini tek bir anahtardan alır: `configMapKeyRef`, `secretKeyRef`) | `envFrom`, `valueFrom` | M04 |
| `ErrImagePull` | `ErrImagePull` (image çekme denemesinin başarısız olduğu ilk durum; yeniden denemeler arasında `ImagePullBackOff`'a geçer; çevrilmez) | `ErrImagePull` | M04 |
| etcd | etcd (cluster durumunu saklayan anahtar–değer veritabanı) | etcd | M04 |
| event | olay kaydı (bir nesnede olan şeyi kısa süreliğine kaydeden `Event` nesnesi; `oc get events`, `oc describe` sonundaki `Events:` bölümü) | olay kaydı (event), event | M08 |
| `ExternalName` | `ExternalName` (cluster dışındaki bir DNS adına takma ad veren Service türü) | `ExternalName` | M04 |
| `Forbidden` (HTTP 403) / `Unauthorized` (HTTP 401) | `Forbidden` (kimlik doğrulandı ama işlem için yetki veya kota yok, HTTP 403) / `Unauthorized` (kimlik doğrulanamadı veya token süresi doldu, HTTP 401) | `Forbidden` (403), `Unauthorized` (401) | M06 |
| Gateway API | Gateway API (Ingress'in halefi olan yeni nesil trafik yönlendirme API'si; çevrilmez) | Gateway API | M04 |
| Helm | Helm (Kubernetes için paket yöneticisi; manifest'leri şablon olarak paketler ve kurulumları revizyonlarla yönetir; çevrilmez) | Helm | M08 |
| Helm release | Helm kurulumu (bir chart'ın bir projeye adlandırılmış kurulumu; her `install`, `upgrade` ve `rollback` revizyonu artırır; OpenShift'in "release image" kavramıyla karıştırmayın) | release | M08 |
| `HorizontalPodAutoscaler` (HPA) | yatay Pod otomatik ölçekleyici (CPU, bellek gibi metriklere göre bir iş yükünün kopya sayısını değiştiren nesne) | `HorizontalPodAutoscaler` (HPA) | M08 |
| identity provider (IdP) | kimlik sağlayıcı (OpenShift OAuth sunucusuna kullanıcıları doğrulatan kaynak: HTPasswd, LDAP, OIDC) | kimlik sağlayıcı | M10 |
| `ImagePullBackOff` | `ImagePullBackOff` (image çekilemediği için yeniden denemeler arasında beklenen durum; çevrilmez) | `ImagePullBackOff` | M04 |
| image pull secret | image çekme secret'ı (özel bir registry'nin kimliğini tutan `kubernetes.io/dockerconfigjson` türünde Secret; servis hesabına `oc secrets link … --for=pull` ile bağlanır) | image çekme secret'ı, pull secret | M08 |
| immutable ConfigMap / Secret | değişmez ConfigMap / Secret (`immutable: true`; verisi değiştirilemez, ancak silinip yeniden oluşturulur) | değişmez ConfigMap | M08 |
| imperative | buyurgan | buyurgan (imperative) | M04 |
| impersonation | kimliğe bürünme (`--as` / `--as-group` ile bir isteği başka bir kullanıcı veya grup adına yapma; yalnızca `system:authenticated` eklenir, OpenShift grupları eklenmez) | kimliğe bürünme | M10 |
| `IngressClass` | Ingress sınıfı (Ingress'i hangi denetleyicinin işleyeceğini belirler) | `IngressClass` | M04 |
| Ingress controller | Ingress denetleyicisi (`Ingress` nesnelerini okuyup trafiği taşıyan yazılım) | Ingress denetleyicisi | M04 |
| `Job` / `CronJob` | `Job` (bitip giden, tek seferlik iş) / `CronJob` (zamanlanmış olarak tekrar eden iş) | `Job`, `CronJob` | M04 |
| kind node image | düğüm image'ı (`kind`'ın node container'ını oluşturduğu `kindest/node` image'ı) | düğüm image'ı | M04 |
| kube-proxy | kube-proxy (node üzerinde Service kurallarını kuran bileşen; `iptables` kipi veya `nftables` kipi ile çalışır) | kube-proxy | M04 |
| kubeconfig | kubeconfig (`kubectl`'in hangi cluster'a, hangi kimlikle bağlanacağını tutan dosya) | kubeconfig | M04 |
| kubelet | kubelet (her node'da Pod'ların container'larını başlatan ve izleyen ajan) | kubelet | M04 |
| Kustomize | Kustomize (şablonsuz, yama tabanlı manifest özelleştirme aracı; `oc kustomize` ve `oc apply -k` ile `oc` içinde gelir; çevrilmez) | Kustomize | M08 |
| label | etiket | label | M04 |
| leader election (`Lease`) | lider seçimi (aynı denetleyicinin birden çok kopyasından yalnızca birinin çalışması için `Lease` nesnesini tutma ve süresi içinde yenileme; node kalp atışları da `kube-node-lease` namespace'indeki `Lease`'lerdir) | lider seçimi, `Lease` | M09 |
| `LimitRange` | `LimitRange` (bir projede container başına varsayılan CPU/bellek isteği ve sınırı ile en küçük/en büyük sınırları belirleyen nesne; çevrilmez) | `LimitRange` | M06 |
| liveness probe | canlılık sağlık kontrolü (başarısız olursa container yeniden başlatılır) | liveness probe | M04 |
| `LoadBalancer` | `LoadBalancer` (harici yük dengeleyici isteyen Service türü) | `LoadBalancer` | M04 |
| load balancing algorithm | yük dengeleme algoritması (router'ın istekleri hedefler arasında dağıtma yöntemi: `random`, `roundrobin`, `source`, `leastconn`) | yük dengeleme algoritması | M07 |
| manifest | bildirim dosyası | manifest | M04 |
| `maxSurge` / `maxUnavailable` | RollingUpdate ayarları: geçişte istenen kopya sayısının üstünde açılabilecek en fazla Pod (`maxSurge`, yukarı yuvarlanır) ve altına düşülebilecek en fazla Pod (`maxUnavailable`, aşağı yuvarlanır); varsayılan ikisi de %25 | `maxSurge`, `maxUnavailable` | M07 |
| metrics API | metrik API'si (`metrics.k8s.io`; Pod ve node'ların anlık CPU ve bellek kullanımını sağlar; `oc adm top` ve HPA kullanır) | metrik API'si | M08 |
| mirror pod | ayna Pod (kubelet'in statik Pod'u API'de görünür kılmak için oluşturduğu salt okunur kopya; sahibi `Node`'dur, silinince kubelet yeniden oluşturur) | mirror Pod | M09 |
| must-gather | must-gather (`oc adm must-gather`; cluster genelinde teşhis verisi toplayan araç; cluster-admin ister) | must-gather | M08 |
| mutating admission / validating admission | değiştiren kabul denetimi (isteği değiştirir, ör. `LimitRanger` varsayılan kaynak yazar; önce çalışır) / doğrulayan kabul denetimi (isteği kabul eder veya reddeder, ör. `ResourceQuota`; sonra çalışır) | mutating admission, validating admission | M09 |
| namespace (Kubernetes) | ad alanı | namespace | M04 |
| Namespace-as-a-Service (NaaS) | hizmet olarak namespace (ekiplere kota, rol ve ağ politikası hazır gelen projelerin self-servis sunulması) | NaaS | M10 |
| `NetworkPolicy` | ağ politikası (seçilen Pod'lara hangi Pod ve projelerden bağlantı gelebileceğini belirleyen nesne; politikalar toplanır, bir Pod seçildiği anda yalnızca izin verilen bağlantıları kabul eder) | `NetworkPolicy` | M07 |
| node | düğüm | node | M04 |
| `NodePort` | `NodePort` (her node'da 30000–32767 aralığından bir port açan Service türü) | `NodePort` | M04 |
| `oc debug` | `oc debug` (bir iş yükünün Pod şablonundan, komutu kabukla değiştirilmiş ve probe'ları kaldırılmış bir kopya Pod açan komut; `oc debug node/…` cluster-admin ister) | `oc debug` | M08 |
| `OOMKilled` | `OOMKilled` (bellek limitini aşan container'ın çekirdek tarafından öldürülmesi, çıkış kodu 137; çevrilmez) | `OOMKilled` | M04 |
| orchestration | orkestrasyon (container'ları otomatik yerleştirme, izleme, ölçekleme ve güncelleme) | orkestrasyon | M04 |
| overlay (Kustomize) | katman (bir base'i ortama özgü farklarla yamalayan kustomization dizini; ör. `dev`, `test`) | overlay | M08 |
| PersistentVolume (PV) | kalıcı birim | `PersistentVolume` (PV) | M04 |
| PersistentVolumeClaim (PVC) | kalıcı birim talebi | `PersistentVolumeClaim` (PVC) | M04 |
| placeholder | yer tutucu (gerçek değer gelene kadar alana yazılan geçici değer; ör. `oc new-app`'in tetikleyicili Deployment'ta image alanına yazdığı `" "`) | yer tutucu | M07 |
| PodDisruptionBudget (PDB) | kesinti bütçesi (gönüllü kesintilerde, ör. node boşaltmada, aynı anda en az kaç kopyanın ayakta kalacağını belirleyen nesne) | PDB | M10 |
| Pod Security Admission (PSA) | Pod güvenlik kabulü (namespace etiketleriyle `privileged`/`baseline`/`restricted` düzeyini uygulayan Kubernetes kabul denetimi; OpenShift'te SCC ile birlikte çalışır) | PSA | M10 |
| Pod template | Pod şablonu (Deployment gibi iş yükü nesnelerinin `spec.template` alanı; değişince yeni rollout başlar) | Pod şablonu | M08 |
| port-forward | port tüneli (`kubectl port-forward`; ağdaki "port yönlendirme (DNAT)" ile karıştırmayın) | `port-forward` | M04 |
| PriorityClass / preemption | öncelik sınıfı / önalım (Pod'a öncelik veren nesne; yer yoksa düşük öncelikli Pod'ların çıkarılması) | `PriorityClass`, önalım (preemption) | M10 |
| probe | sağlık kontrolü | probe | M04 |
| project (OpenShift) | proje | project | M06 |
| project request template | proje şablonu (`oc new-project` ile açılan her projeye kota, rol bağlaması ve ağ politikası ekleyen `Template`) | proje şablonu | M10 |
| PSA label syncer | PSA etiket eşitleyici (namespace'teki SCC kullanımına göre PSA `warn`/`audit` etiketlerini yazan OpenShift denetleyicisi) | etiket eşitleyici | M10 |
| QoS class | hizmet kalitesi sınıfı (`Guaranteed`, `Burstable`, `BestEffort`) | QoS sınıfı | M04 |
| readiness probe | hazır olma sağlık kontrolü (başarısız olursa Pod Service'ten çıkarılır, yeniden başlatılmaz) | readiness probe | M04 |
| `ReadWriteOncePod` (RWOP) | tek Pod yazma erişim modu (volume'ü aynı anda yalnızca tek bir Pod'un bağlayabildiği erişim modu) | `ReadWriteOncePod` | M04 |
| reclaim policy | geri kazanma ilkesi (`reclaimPolicy`: PVC silinince PV'nin akıbetini belirler) | `reclaimPolicy` | M04 |
| reconciliation loop | uzlaştırma döngüsü (denetleyicinin gerçek durumu istenen duruma yaklaştırma döngüsü) | uzlaştırma döngüsü | M04 |
| Recreate strategy | yeniden oluşturma stratejisi (önce bütün eski Pod'ları kapatıp sonra yenilerini açan Deployment stratejisi; arada kesinti olur) | Recreate | M07 |
| replica | kopya (bir iş yükünün özdeş Pod'larından her biri; `replicas` alanı kod biçiminde kalır) | kopya | M04 |
| `ReplicaSet` | `ReplicaSet` (belirli sayıda özdeş Pod'u ayakta tutan denetleyici nesnesi) | `ReplicaSet` | M04 |
| resource limit | kaynak sınırı | limit | M04 |
| `ResourceQuota` | kaynak kotası (bir projedeki toplam CPU, bellek, depolama veya nesne sayısına konan üst sınır) | `ResourceQuota`, kota | M06 |
| resource request | kaynak isteği | request | M04 |
| revision | revizyon (Deployment'ın Pod şablonundaki her değişiklikte oluşan, bir ReplicaSet'e karşılık gelen numaralı sürüm; kopya sayısını değiştirmek revizyon oluşturmaz) | revizyon | M07 |
| Role-Based Access Control (RBAC) | rol tabanlı erişim denetimi (kimlerin hangi kaynaklarda hangi işlemleri yapabileceğini roller ve rol bağlamalarıyla belirleyen yetkilendirme modeli) | RBAC | M06 |
| `Role` / `RoleBinding` | rol (bir proje içindeki izin listesi) / rol bağlaması (bir rolü kullanıcıya, gruba veya servis hesabına bağlayan nesne) | `Role`, `RoleBinding`, rol bağlaması (ilk kullanımdan sonra kısaca "bağ") | M06 |
| rollback | geri dönüş (bir Deployment'ı önceki revizyonuna döndürme; `oc rollout undo`) | geri dönüş | M07 |
| rolling update | yuvarlanan güncelleme (Pod'ların yeni sürümle kademeli değiştirilmesi) | yuvarlanan güncelleme | M04 |
| rollout | yeni sürümün kademeli devreye alınması | rollout | M07 |
| runbook | arıza el kitabı (bir olay türü için adım adım teşhis, çözüm, geri alma ve eskalasyon yönergesi; kursta `RB-NNN`) | runbook | M08 |
| scheduler | zamanlayıcı (yeni Pod için node seçen bileşen) | zamanlayıcı | M04 |
| `Secret` | gizli bilgi nesnesi (parola, token, sertifika gibi verileri base64 kodlu tutan nesne; base64 şifreleme değildir; çevrilmez) | `Secret` | M04 |
| selector | seçici | selector | M04 |
| self-healing | kendini onarma (çöken veya silinen Pod'un yerine otomatik yenisinin konması) | kendini onarma | M04 |
| server-side dry run | sunucu tarafı deneme çalıştırması (`--dry-run=server`: nesne API sunucusunda doğrulanır ama kaydedilmez; `--dry-run=client` yalnızca istemci tarafında üretir) | `--dry-run=server` | M04 |
| `ServiceAccount` | servis hesabı (Pod'ların API'ye ve registry'ye kimlikle erişmesi için kullanılan proje içi hesap; her projede `default` hesabı vardır) | `ServiceAccount`, servis hesabı | M08 |
| service discovery | servis keşfi (uygulamaların birbirini IP yerine adla bulması, cluster içi DNS) | servis keşfi | M04 |
| Source-to-Image (S2I) | kaynaktan imaja | S2I | M07 |
| stabilization window | dengeleme penceresi (HPA'nın kopya sayısını değiştirmeden önce geriye dönük baktığı süre; ölçek küçültmede varsayılan 5 dakika) | dengeleme penceresi | M08 |
| startup probe | başlangıç sağlık kontrolü (yavaş açılan uygulamalarda diğer probe'ları açılış bitene kadar bekletir) | startup probe | M04 |
| `StatefulSet` | `StatefulSet` (her Pod'a kalıcı bir ad ve kendi PVC'sini veren iş yükü nesnesi; veritabanı gibi durumlu uygulamalar için; çevrilmez) | `StatefulSet` | M08 |
| static pod | statik Pod (API sunucusu yerine kubelet'in node'daki manifest dosyasından doğrudan başlattığı Pod) | statik Pod | M16 |
| `StorageClass` | depolama sınıfı (PVC'ye göre PV'yi otomatik oluşturan depolama türü tanımı) | `StorageClass` | M04 |
| strategic merge patch | stratejik birleştirme yaması (yalnızca yazılan alanları değiştiren, listeleri anahtar alanla birleştiren yama türü; `oc patch` ve Kustomize yamalarının varsayılanı) | stratejik birleştirme yaması | M08 |
| taint / toleration | leke / tolerans (node'u belirli Pod'lara kapatan işaret ve Pod'un bu işarete katlanma izni) | taint, toleration | M10 |
| tenant | kiracı (aynı cluster'ı paylaşan, birbirinden yalıtılması gereken ekip veya müşteri) | kiracı | M10 |
| topology spread constraints | topoloji yayılım kısıtları (kopyaların node veya bölge gibi alanlara dengeli dağıtılması kuralı) | topology spread | M10 |
| `ValidatingAdmissionPolicy` | `ValidatingAdmissionPolicy` (webhook yazmadan, CEL ifadeleriyle API sunucusunun içinde doğrulama kuralı tanımlayan kaynak; Kubernetes 1.30'dan beri kararlı) | `ValidatingAdmissionPolicy` | M09 |
| values (Helm) | değerler (chart şablonlarına verilen ayarlar; varsayılanları `values.yaml`'dadır; `--set` veya `-f` ile ezilir) | values | M08 |
| version skew | sürüm kayması (istemci ile API sunucusu arasındaki alt sürüm farkı; `kubectl` için en fazla 1) | sürüm kayması | M04 |
| virtual group | sanal grup (`system:authenticated` gibi, üyesi tek tek yazılmayan ve kimlik doğrulamada otomatik eklenen grup) | sanal grup | M10 |
| `volumeBindingMode` | bağlama modu (`StorageClass` alanı; `Immediate`: PV hemen oluşturulur; `WaitForFirstConsumer`: PVC'yi kullanan Pod zamanlanınca oluşturulur) | `volumeBindingMode` | M04 |
| workload | iş yükü | iş yükü | M04 |

## Red Hat ekosistemi ve OpenShift platformu

| İngilizce | Türkçe karşılık | Metinde kullanım | İlk modül |
|---|---|---|---|
| `Route` | `Route` (OpenShift'in dış HTTP/HTTPS trafiğini bir Service'e yönlendiren kaynağı; çevrilmez) | `Route` | M05 |
| `admin` / `edit` / `view` (project roles) | OpenShift varsayılan proje rolleri (`admin` projeyi ve rol bağlamalarını yönetir, kota değiştiremez; `edit` uygulama kaynaklarını yönetir, rolleri göremez; `view` yalnızca okur) | `admin`, `edit`, `view` | M06 |
| Agent-based Installer (ABI) | Agent tabanlı kurulum programı (ISO üreterek bağlantısız ortamlarda da çalışan yerel kurulum yöntemi) | Agent-based Installer | M16 |
| `alternateBackends` | Route'un ek hedefleri (birincil Service'e ek olarak en fazla 3 Service; her biri 0–256 arası göreli ağırlık alır; `oc set route-backends` ile yönetilir) | `alternateBackends` | M07 |
| `api-int` | yalnızca cluster içinden kullanılan API sunucusu adı (`api-int.<cluster>.<alan>`) | `api-int` | M16 |
| arbiter node | iki node'lu topolojide etcd çoğunluğunu sağlayan, iş yükü çalıştırmayan küçük üçüncü node | arbiter node | M16 |
| Assisted Installer | Hybrid Cloud Console üzerinden web arayüzüyle yürütülen kurulum hizmeti | Assisted Installer | M16 |
| bootstrap-in-place | tek node'lu OpenShift'te (SNO) ayrı bootstrap makinesi olmadan kurulumun node'un kendi üzerinde yapılması | bootstrap-in-place | M16 |
| bootstrap machine | bootstrap makinesi (kurulum sırasında geçici etcd ve geçici control plane'i taşıyan, işi bitince kapatılan makine) | bootstrap makinesi | M16 |
| `Build` | `Build` (bir `BuildConfig`'in tek bir çalıştırması; bir build Pod'u ile yürür, `BUILDCONFIG-NUMARA` adını alır; çevrilmez) | `Build` | M07 |
| `BuildConfig` | `BuildConfig` (OpenShift'te kaynak koddan veya Containerfile'dan imaj üretim tarifini tanımlayan nesne; çevrilmez) | `BuildConfig` | M06 |
| builder image | builder image'ı (S2I'da kaynak kodu derleyip çalıştırılabilir image'a dönüştüren `assemble`/`run` betiklerini içeren dil image'ı, ör. `openshift/python:3.12-ubi9`) | builder image | M07 |
| bundle (OpenShift Local) | OpenShift Local'ın önceden kurulmuş cluster disk görüntüsünü ve meta verisini taşıyan arşiv (`.crcbundle`) | bundle | M16 |
| catalog source | katalog kaynağı (OLM'in Operator listesini okuduğu `CatalogSource` nesnesi) | `CatalogSource` | M05 |
| CentOS Stream | CentOS Stream (Fedora ile RHEL arasındaki "orta akış" dağıtımı) | CentOS Stream | M05 |
| CentOS Stream CoreOS (SCOS) | CentOS Stream CoreOS (OKD node'larının işletim sistemi) | SCOS | M05 |
| certified operator | sertifikalı Operator (yazılım üreticisinin desteklediği, Red Hat ile paketlenen Operator) | sertifikalı Operator | M05 |
| cluster capabilities | cluster yetenekleri (kurulumda isteğe bağlı platform bileşenlerinin etkinleştirilmesi) | cluster yetenekleri (capabilities) | M16 |
| Cluster Version Operator (CVO) | Cluster Version Operator (cluster sürümünü ve güncellemeyi yöneten Operator) | CVO | M05 |
| `ClusterOperator` | OpenShift platform bileşenlerinden her birini yöneten Operator ve API kaynağı (`oc get co`) | `ClusterOperator` | M16 |
| `ClusterResourceQuota` / `AppliedClusterResourceQuota` | birden çok projeyi kapsayan cluster düzeyinde OpenShift kotası (`ClusterResourceQuota`) ve bunun tek bir projeye yansıyan salt okunur görünümü (`AppliedClusterResourceQuota`) | `ClusterResourceQuota`, `AppliedClusterResourceQuota` | M06 |
| `ClusterVersion` | `ClusterVersion` (cluster'ın sürümünü, hedef release image'ını, güncelleme geçmişini ve CVO'nun durumunu tutan tekil nesne; adı `version`) | `ClusterVersion` | M09 |
| community operator | topluluk Operator'ı (resmî desteği olmayan Operator) | topluluk Operator'ı | M05 |
| compact cluster | üç control plane node'unun iş yükü de çalıştırdığı, worker'sız üç node'lu topoloji | compact cluster | M16 |
| `ControlPlaneMachineSet` | `ControlPlaneMachineSet` (control plane Machine nesnelerinin sayısını ve şablonunu bildirimsel olarak yöneten Machine API kaynağı; çevrilmez) | `ControlPlaneMachineSet` | M17 |
| `CredentialsRequest` | `CredentialsRequest` (bir cluster bileşeninin bulut sağlayıcıda ihtiyaç duyduğu izinleri bildiren, Cloud Credential Operator'ın okuduğu nesne; çevrilmez) | `CredentialsRequest` | M17 |
| debug pod (`oc debug node`) | teşhis Pod'u (node'da ayrıcalıklı, geçici bir Pod başlatıp node'un kök dosya sistemini `/host` altına bağlayan erişim yolu; `chroot /host` ile node araçları kullanılır, çıkınca silinir) | debug Pod'u | M09 |
| `DeploymentConfig` | `DeploymentConfig` (OpenShift'e özgü eski dağıtım nesnesi; 4.14'ten beri kullanımdan kaldırılmış (deprecated) durumda, yeni uygulamalarda `Deployment` kullanılır; çevrilmez) | `DeploymentConfig` | M07 |
| Developer Sandbox | Developer Sandbox (Red Hat'in 30 günlük, ücretsiz, paylaşımlı OpenShift ortamı) | Sandbox | M00 |
| disconnected installation (restricted network) | bağlantısız kurulum (internete erişmeden iç ağdaki mirror registry ile yapılan kurulum) | bağlantısız kurulum | M16 |
| discovery ISO | Assisted Installer'ın host'ları tanıyıp kuruluma hazırlamak için ürettiği açılış görüntüsü | discovery ISO | M16 |
| display name | görünen ad (projenin Web Console'da gösterilen, değiştirilebilir adı; `openshift.io/display-name` annotation'ında tutulur) | görünen ad (display name) | M06 |
| edge TLS termination | edge TLS sonlandırma (TLS router'da sonlanır, Pod'a düz HTTP gider) | edge | M05 |
| edition | ürün paketi (aynı OpenShift'in farklı kapsamla sunulan paketleri: OKE, OCP, Platform Plus, OVE) | ürün paketi | M05 |
| End of Life (EOL) | ömür sonu | ömür sonu (EOL) | M05 |
| evaluation subscription (trial) | değerlendirme aboneliği (süreli deneme hakkı) | değerlendirme, deneme | M05 |
| Extended Update Support (EUS) | uzatılmış güncelleme desteği | EUS | M05 |
| Fedora CoreOS (FCOS) | Fedora CoreOS (otomatik güncellenen, container odaklı minimal işletim sistemi) | Fedora CoreOS | M05 |
| hosted control planes (HCP) | barındırılan control plane (control plane ayrı bir yönetim cluster'ında çalışır) | HCP | M05 |
| idling | boşta bekletme (kullanılmayan uygulamaların kaynak tüketmemesi için ölçeğinin sıfıra indirilmesi; Developer Sandbox'ta 12 saat kesintisiz çalışan Pod'lar durdurulur) | boşta bekletme (idling) | M06 |
| Ignition | Ignition (RHCOS'un ilk açılış yapılandırma aracı) | Ignition | M05 |
| image change trigger | image değişikliği tetikleyicisi (bir `ImageStreamTag` yeni image'a işaret edince Deployment'ı veya build'i kendiliğinden güncelleyen tetikleyici; Deployment'ta `image.openshift.io/triggers` annotation'ı ile tanımlanır) | image tetikleyicisi | M07 |
| `ImageStream` | `ImageStream` (OpenShift'in container image'larına soyut ad, etiket izleme ve otomatik tetikleme katmanı ekleyen nesnesi; çevrilmez) | `ImageStream` | M06 |
| `ImageStreamTag` | `ImageStreamTag` (bir `ImageStream`'in belirli bir image digest'ine işaret eden etiketi, ör. `notes-api:v1`; kısaca istag; çevrilmez) | `ImageStreamTag`, istag | M07 |
| immutable operating system | değişmez işletim sistemi (paket paket değil, bütün olarak güncellenen işletim sistemi) | değişmez işletim sistemi | M05 |
| infraID | altyapı kimliği (cluster adından ve rastgele bir sonekten oluşan, bulut kaynaklarının ad ve etiketlerinde kullanılan kimlik) | altyapı kimliği (infraID) | M17 |
| `insecureEdgeTerminationPolicy` | güvensiz istek politikası (TLS'li bir Route'a düz HTTP ile gelen isteğe ne yapılacağı: `None` (varsayılan), `Allow`, `Redirect`) | `insecureEdgeTerminationPolicy` | M07 |
| `install-config.yaml` | kurulum yapılandırma dosyası (cluster adı, alan adı, ağ, platform ve makine sayılarını tutan, kurulumda tüketilen YAML) | `install-config.yaml` | M16 |
| installation program (`openshift-install`) | kurulum programı (kurulum dosyalarını adım adım cluster'a dönüştüren, tek bir release image'a sabitli Go programı) | kurulum programı, `openshift-install` | M16 |
| installer-provisioned infrastructure (IPI) | installer tarafından sağlanan altyapı (sunucu, ağ, DNS ve yük dengeleyiciyi kurulum programının oluşturduğu yöntem) | IPI | M16 |
| internal registry | dahili registry (cluster'ın içinde çalışan, build çıktılarının gönderildiği imaj deposu: `image-registry.openshift-image-registry.svc:5000`) | dahili registry | M07 |
| KubeVirt | KubeVirt (Kubernetes üzerinde VM çalıştıran upstream proje) | KubeVirt | M05 |
| lifecycle | yaşam döngüsü (tam destek, bakım desteği, uzatılmış destek, ömür sonu evreleri) | yaşam döngüsü | M05 |
| Machine Config Daemon (MCD) | makine yapılandırma ajanı (her node'da çalışan, node'u rendered yapılandırmaya getiren ve durumunu node annotation'larına yazan MCO parçası) | MCD | M09 |
| Machine Config Operator (MCO) | makine yapılandırma Operator'ı (RHCOS node yapılandırmasını yönetir) | MCO | M05 |
| machine config server | node'lara Ignition yapılandırmasını sunan, yalnızca cluster içinden erişilen servis (port 22623) | machine config server | M16 |
| `MachineConfig` / rendered config | `MachineConfig` (node'a dosya, systemd birimi veya çekirdek ayarı veren nesne) / rendered yapılandırma (bir havuzun bütün `MachineConfig`'lerinin MCO tarafından birleştirilmiş hali, `rendered-<havuz>-<özet>`) | `MachineConfig`, rendered config | M09 |
| `MachineConfigPool` (MCP) | makine yapılandırma havuzu (aynı yapılandırmayı alan node grubu; varsayılanlar `master` ve `worker`) | MCP | M09 |
| `MachineHealthCheck` | `MachineHealthCheck` (sağlıksız bir Machine'i izleyip yenilenmesi için silen nesne; çevrilmez) | `MachineHealthCheck` | M17 |
| managed service | yönetilen hizmet (cluster'ı Red Hat ve bulut sağlayıcısının işlettiği OpenShift) | yönetilen hizmet | M05 |
| Microsoft Azure Red Hat OpenShift (ARO) | Microsoft Azure üzerinde Red Hat ve Microsoft'un birlikte işlettiği yönetilen OpenShift | ARO | M05 |
| mirror registry | bağlantısız kurulum için release ve Operator image'larının kopyalandığı iç ağ imaj deposu | mirror registry | M16 |
| OAuth server | OAuth sunucusu (OpenShift'in yerleşik kimlik doğrulama bileşeni; kimlik sağlayıcıyı doğrulayıp `sha256~` erişim token'ı üretir) | OAuth sunucusu | M06 |
| `oc` (OpenShift CLI) | OpenShift komut satırı aracı (`kubectl` işlevlerine ek olarak `login`, `new-project`, `project`, `status`, `new-app`, `rsh` gibi OpenShift komutlarını içerir) | `oc` | M06 |
| `oc adm inspect` / `oc adm must-gather` | hedefli kanıt toplama (belirli nesnelerin YAML'ını ve Pod loglarını bir dizine yazar; Secret değerlerini gizler) / destek için cluster çapında teşhis verisi toplama (M10-B) | `oc adm inspect`, `must-gather` | M09 |
| `oc-mirror` | release ve Operator image'larını bağlantısız ortam için bir mirror registry'ye kopyalayan araç (v2 önerilir) | `oc-mirror` | M16 |
| OIDC provider | OIDC sağlayıcısı (bulut IAM'in cluster'ın hizmet hesabı token'larına güvenmesini sağlayan OpenID Connect kimlik sağlayıcısı) | OIDC sağlayıcısı | M17 |
| OKD | OKD (OpenShift'e güç veren, topluluk destekli Kubernetes dağıtımı) | OKD | M05 |
| OpenShift Cluster Manager (OCM) | OpenShift Cluster Manager (Hybrid Cloud Console'un OpenShift bölümü) | OpenShift Cluster Manager | M05 |
| OpenShift Dedicated | OpenShift Dedicated (Red Hat'in Google Cloud üzerinde işlettiği yönetilen OpenShift) | OpenShift Dedicated | M05 |
| OpenShift Local (CRC) | OpenShift Local (eski adı CodeReady Containers; tek node'lu yerel OpenShift) | OpenShift Local | M00 |
| OpenShift Virtualization | OpenShift Virtualization (KubeVirt tabanlı, OpenShift'te VM çalıştırma özelliği) | OpenShift Virtualization | M05 |
| OpenShift Virtualization Engine (OVE) | OpenShift Virtualization Engine (yalnızca VM çalıştırmak için OpenShift paketi) | OVE | M05 |
| operand | operand (bir Operator'ın kurup yönettiği iş yükü; ör. `openshift-etcd`'deki etcd Pod'ları, `openshift-etcd-operator`'daki Operator'ın operand'ıdır) | operand | M09 |
| Operator | Operator (bir yazılımın kurulum ve işletme bilgisini koda döken denetleyici; çevrilmez) | Operator | M05 |
| Operator Lifecycle Manager (OLM) | Operator yaşam döngüsü yöneticisi | OLM | M05 |
| override (CVO) | CVO istisnası (`ClusterVersion` `spec.overrides` ile bir bileşenin CVO tarafından yönetilmemesi; desteklenmez, güncellemeleri engeller) | override | M09 |
| passthrough TLS termination | passthrough TLS sonlandırma (router TLS'i çözmez, bağlantıyı SNI'deki ada göre Pod'a olduğu gibi geçirir; istemci Pod'un sertifikasını görür) | passthrough | M07 |
| perspective | görünüm, perspektif (Web Console'daki rol odaklı menü düzeni; OpenShift 4.19'dan itibaren birleşiktir ve Developer perspektifi varsayılan olarak kapalıdır) | görünüm, perspektif | M06 |
| platform type | platform türü (`install-config.yaml`'daki `platform:` alanı; installer'ın altyapıyla bütünleşme düzeyini belirler) | platform türü | M16 |
| preset (OpenShift Local) | OpenShift Local'ın çalıştıracağı ürün profili (`openshift`, `microshift`, `okd`) | preset | M16 |
| `ProjectRequest` | proje talebi (normal bir kullanıcının yeni OpenShift projesi açmak için API sunucusuna gönderdiği istek; `oc new-project` bu kaynağı kullanır) | `ProjectRequest` | M06 |
| pull secret | pull secret (Red Hat registry'lerinden image çekmeye yarayan, hesaba özel kimlik dosyası; paroladır) | pull secret | M00 |
| Quick create | hızlı oluşturma menüsü (Web Console üst çubuğundaki **+** simgesi: **Import YAML**, **Import from Git**, **Container images**) | Quick create | M06 |
| re-encrypt TLS termination | yeniden şifrelemeli TLS sonlandırma (router istemciyle kendi sertifikasıyla TLS konuşur, Pod'a yeni bir TLS bağlantısı açar) | re-encrypt | M07 |
| Red Hat Customer Portal | Red Hat Customer Portal (`access.redhat.com`) | Customer Portal | M05 |
| Red Hat Ecosystem Catalog | Red Hat Ecosystem Catalog (`catalog.redhat.com`) | Ecosystem Catalog | M05 |
| Red Hat Enterprise Linux CoreOS (RHCOS) | RHCOS (OpenShift node'larının değişmez işletim sistemi) | RHCOS | M05 |
| Red Hat Hybrid Cloud Console | Red Hat Hybrid Cloud Console (`console.redhat.com`) | Hybrid Cloud Console | M05 |
| Red Hat OpenShift Service on AWS (ROSA) | AWS üzerinde AWS ve Red Hat'in birlikte işlettiği yönetilen OpenShift | ROSA | M05 |
| Red Hat Virtualization (RHV) | Red Hat Virtualization (ömrünü tamamlamış KVM tabanlı sanallaştırma ürünü) | RHV | M05 |
| registry service account | registry hizmet hesabı (`registry.redhat.io` için kişisel parola yerine kullanılan kimlik) | registry service account | M05 |
| `relatedObjects` | ilgili nesneler (`ClusterOperator` durumunda Operator'ın yönettiği namespace ve kaynakların listesi; operand'a ve `oc adm inspect`'e giden yol) | `relatedObjects` | M09 |
| release image | sürüm imajı (bir OpenShift sürümünün bütün bileşen image'larını ve manifest'lerini tek digest altında toplayan image) | release image | M16 |
| rendezvous host | Agent-based kurulumda Assisted Service'i çalıştıran ve bootstrap rolünü üstlenen control plane host'u | rendezvous host | M16 |
| revision (static pod) / installer pod | revizyon (statik Pod Operator'ının bileşen yapılandırmasının her değişikliğinde ürettiği numaralı ConfigMap/Secret kümesi) / installer Pod'u (bir revizyonu node'a `/etc/kubernetes/manifests` altına yazan kısa ömürlü Pod). Deployment revizyonuyla karıştırmayın | revizyon, installer Pod'u | M09 |
| router | router (OpenShift'in HAProxy tabanlı Ingress Controller'ı; `*.apps` adlarına gelen trafiği Route'lara göre Pod'lara iletir) | router | M07 |
| rpm-ostree | rpm-ostree (RHCOS'ta değişmez, katmanlı işletim sistemi güncellemesi) | `rpm-ostree` | M05 |
| sample | örnek uygulama (Software Catalog içinde hazır Git deposu ve builder image ile gelen, hızlıca dağıtılabilen örnek şablon) | örnek uygulama (sample) | M06 |
| Security Context Constraints (SCC) | güvenlik bağlamı kısıtı (Pod'un hangi kullanıcı ve yetkilerle çalışabileceğini belirleyen OpenShift kuralı) | SCC | M05 |
| self-managed | kendi yönettiğiniz (cluster'ı kendi altyapınızda sizin kurup işlettiğiniz model) | kendi yönettiğiniz | M05 |
| `self-provisioner` | kullanıcının `ProjectRequest` (`oc new-project`) ile kendi projesini açmasına izin veren varsayılan cluster rolü | `self-provisioner` | M06 |
| self-support | kendi kendine destek (destek vakası açılamayan destek düzeyi) | kendi kendine destek | M05 |
| service serving certificate | servis sertifikası (bir Service'e annotation eklenince OpenShift'in service CA'sının `<servis>.<proje>.svc` adına ürettiği ve Secret olarak verdiği TLS sertifikası; kendiliğinden yenilenir) | service serving certificate | M07 |
| session stickiness | oturum yapışkanlığı (Route çerezinin istemciyi aynı Pod'a götürmesi) | oturum yapışkanlığı | M05 |
| Single Node OpenShift (SNO) | tek node'lu OpenShift (control plane ve worker rollerinin tek makinede olduğu, HA'sız topoloji) | SNO | M16 |
| software catalog | software catalog (Web Console'da Operator'ların, örnek uygulamaların (sample), builder image'ların, Helm chart'larının ve şablonların bulunup kurulduğu katalog; eski adları OperatorHub ve Developer Catalog) | software catalog | M05 |
| subscription | abonelik | abonelik | M05 |
| Technology Preview | Teknoloji Önizlemesi (üretim SLA'sı olmayan, Red Hat'in tam desteklemediği erken erişim düzeyi) | Teknoloji Önizlemesi (Technology Preview) | M18 |
| Toolbx (`toolbox`) | Toolbx (RHCOS node'unda paket kurmadan teşhis araçları kullanmak için açılan araç container'ı; 4.22'de `toolbox`, 5.0'da Toolbx) | Toolbx | M09 |
| Topology view | Topology görünümü (Web Console'da bir projedeki uygulamaları, Pod durumlarını, Route bağlantılarını ve ilişkileri grafik ya da liste olarak gösteren görünüm) | Topology görünümü | M06 |
| Two Node OpenShift with Fencing (TNF) | iki node + fencing topolojisi (iki control plane node'u ve BMC fencing ile yüksek erişilebilirlik) | TNF, iki node + fencing | M16 |
| upstream / downstream | üst akış / alt akış (topluluk projesi / ondan türetilen ürün) | upstream, downstream | M05 |
| user-provisioned infrastructure (UPI) | kullanıcı tarafından sağlanan altyapı (tüm altyapıyı sizin hazırladığınız, installer'ın yalnızca Ignition ürettiği yöntem) | UPI | M16 |
| Web Console | web konsolu (OpenShift'in tarayıcı arayüzü) | Web Console | M05 |
| web terminal | web terminali (Web Console üst çubuğundan açılan, kendi Pod'u içinde `oc` kurulu tarayıcı tabanlı komut satırı; Web Terminal Operator gerektirir) | web terminali (web terminal) | M06 |
| webhook trigger | webhook tetikleyicisi (Git sağlayıcısı bir push olayını BuildConfig'in webhook adresine bildirdiğinde build başlatan tetikleyici; adres gizli bir değer içerir) | webhook tetikleyicisi | M07 |
