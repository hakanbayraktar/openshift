# Kaynaklar

Bu dosya, eğitim materyalinde kullanılan sürüm, donanım gereksinimi, destek durumu, fiyat ve abonelik bilgilerinin dayandığı resmî kaynakları listeler. Her kaynakta doğrulama tarihi yazar. Sürüm numaralarının makine tarafından okunabilir kaydı repo kökündeki `versions.yaml` dosyasındadır.

## İçindekiler

- [Kullanım kuralları](#kullanım-kuralları)
- [OpenShift Local (CRC)](#openshift-local-crc)
- [Red Hat hesabı ve abonelik](#red-hat-hesabı-ve-abonelik)
- [Google Cloud: nested virtualization ve Compute Engine](#google-cloud-nested-virtualization-ve-compute-engine)
- [Google Cloud: fiyatlandırma ve ücretsiz deneme](#google-cloud-fiyatlandırma-ve-ücretsiz-deneme)
- [Kubernetes](#kubernetes)
- [M05: Red Hat ekosistemi, abonelikler ve portallar](#m05-red-hat-ekosistemi-abonelikler-ve-portallar)
- [Doğrulanamayan kaynaklar](#doğrulanamayan-kaynaklar)

## Kullanım kuralları

- Birincil kaynak resmî dokümantasyondur. Blog ve forum yalnızca ek kaynak olarak, açıkça belirtilerek kullanılır.
- Fiyatlar sık değişir. Materyalde geçen her fiyatın yanında doğrulama tarihi yazar. Spot VM fiyatları günde bir kez değişebilir.
- Erişilemeyen kaynak "doğrulanamadı" olarak işaretlenir. Tahmin yapılmaz.

## OpenShift Local (CRC)

| Kaynak | Ne için kullanıldı | Doğrulama tarihi |
|---|---|---|
| <https://github.com/crc-org/crc/releases/tag/v2.65.0> | Son sürüm (2.65.0) ve paketlenen OpenShift 5.0.0 / MicroShift 5.0.0 / OKD 5.0.0-okd-scos.4 | 2026-12-07 |
| <https://github.com/crc-org/crc/releases/tag/v2.64.0> | Önceki sürüm (2.64.0, OpenShift 4.22.14) | 2026-12-07 |
| <https://developers.redhat.com/content-gateway/rest/mirror/pub/cgw/crc/2.65.0/release-info.json> | Red Hat indirme aynasında sürüm teyidi (`crcVersion`, `openshiftVersion`) | 2026-12-07 |
| <https://developers.redhat.com/content-gateway/rest/mirror/pub/cgw/crc/2.65.0/sha256sum.txt> | İndirilen dosyaların SHA256 doğrulaması | 2026-12-07 |
| <https://mirror.openshift.com/pub/openshift-v4/clients/crc/bundles/openshift/5.0.0/> | OpenShift 5.0.0 bundle dosyaları ve boyutu | 2026-12-07 |
| <https://crc.dev/docs/installing/> | Donanım ve işletim sistemi gereksinimleri, nested virtualization desteklenmiyor ifadesi | 2026-12-07 |
| <https://github.com/crc-org/docs/tree/main/modules/ROOT/pages> | Upstream doküman kaynağı: presetler, `crc setup` / `crc start` / `crc console` / `crc oc-env`, ağ, uzak sunucu, izleme, sertifika süresi, üretim kurulumundan farklar | 2026-12-07 |
| <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/config/settings.go> | `crc config` ayar adları ve varsayılanları | 2026-12-07 |
| <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/constants/constants.go> | Varsayılan CPU, bellek ve disk değerleri | 2026-12-07 |
| <https://github.com/crc-org/crc/blob/v2.65.0/pkg/crc/preflight/preflight_checks_linux.go> | Linux ön kontrolleri (`vmx`/`svm`, `/dev/kvm`, libvirt) | 2026-12-07 |
| <https://github.com/crc-org/crc/issues/4909> | Bulut VM'lerinde ağ regresyonu ve 2.55.1'deki düzeltme; bakımcıların nested kullanım hakkındaki açıklaması | 2026-12-07 |
| <https://console.redhat.com/openshift/create/local> | Pull secret indirme sayfası (giriş gerektirir) | 2026-12-07 |
| <https://redhat.com/en/about/press-releases/red-hat-openshift-5-transforms-hybrid-cloud-operations-real-time-intelligence-and-zero-trust-security> | OpenShift 5'in genel kullanıma sunulması (2026-11-09) | 2026-12-07 |

## Red Hat hesabı ve abonelik

| Kaynak | Ne için kullanıldı | Doğrulama tarihi |
|---|---|---|
| <https://developers.redhat.com/articles/faqs-no-cost-red-hat-enterprise-linux> | Red Hat Developer Subscription for Individuals: ücretsiz, 16 sistem, bulut erişimi (Cloud Access), self-support | 2026-12-07 |
| <https://developers.redhat.com/products/rhel/download> | Developer programı üyeliği ve 1 yıllık abonelik | 2026-12-07 |

## Google Cloud: nested virtualization ve Compute Engine

| Kaynak | Ne için kullanıldı | Doğrulama tarihi |
|---|---|---|
| <https://docs.cloud.google.com/compute/docs/instances/nested-virtualization/overview> | Desteklenen ve desteklenmeyen makine serileri, performans etkisi, kısıtlar | 2026-12-07 |
| <https://docs.cloud.google.com/compute/docs/instances/nested-virtualization/enabling> | `--enable-nested-virtualization` ve doğrulama komutu | 2026-12-07 |
| <https://docs.cloud.google.com/compute/docs/instances/nested-virtualization/managing-constraint> | Organizasyon politikası kısıtının varsayılan durumu | 2026-12-07 |
| <https://docs.cloud.google.com/compute/docs/general-purpose-machines> | N2/N4 CPU platformları ve desteklenen disk türleri | 2026-12-07 |
| <https://docs.cloud.google.com/sdk/gcloud/reference/compute/instances/create> | `gcloud compute instances create` bayrakları | 2026-12-07 |
| <https://docs.cloud.google.com/compute/docs/instances/spot> | Spot VM kesinti (preemption) davranışı | 2026-12-07 |
| <https://docs.cloud.google.com/compute/docs/instances/limit-vm-runtime> | `--max-run-duration` ile çalışma süresi sınırı | 2026-12-07 |
| <https://docs.cloud.google.com/compute/docs/images/os-details> | RHEL, CentOS Stream, AlmaLinux ve Rocky Linux imaj aileleri ve lisans durumu | 2026-12-07 |
| <https://docs.cloud.google.com/compute/docs/instances/create-rhel-byos-vm> | RHEL BYOS (Red Hat Cloud Access) ile VM oluşturma | 2026-12-07 |
| <https://docs.cloud.google.com/iap/docs/using-tcp-forwarding> | IAP üzerinden SSH ve TCP yönlendirme | 2026-12-07 |
| <https://docs.cloud.google.com/compute/resource-usage> | Kota (quota) kuralları; Free Trial hesabında kota artışı istenemez | 2026-12-07 |

## Google Cloud: fiyatlandırma ve ücretsiz deneme

| Kaynak | Ne için kullanıldı | Doğrulama tarihi |
|---|---|---|
| <https://cloud.google.com/products/compute/pricing/general-purpose> | N1/N2/N4/C3 on-demand saatlik fiyatlar (bölge bazında) | 2026-12-07 |
| <https://cloud.google.com/spot-vms/pricing> | Spot VM saatlik fiyatlar (günlük değişir) | 2026-12-07 |
| <https://cloud.google.com/compute/disks-image-pricing> | Balanced Persistent Disk GiB-ay fiyatı, RHEL premium imaj ücreti | 2026-12-07 |
| <https://cloud.google.com/vpc/network-pricing> | Statik ve geçici dış IP ücretleri, giden trafik ücretleri | 2026-12-07 |
| <https://docs.cloud.google.com/compute/docs/sustained-use-discounts> | Sürekli kullanım indirimi (N2 için en fazla %20) | 2026-12-07 |
| <https://docs.cloud.google.com/free/docs/free-cloud-features> | Free Trial: 300 USD kredi, 90 gün, kısıtlar | 2026-12-07 |

## Kubernetes

| Kaynak | Ne için kullanıldı | Doğrulama tarihi |
|---|---|---|
| <https://kubernetes.io/docs/tasks/extend-kubernetes/socks5-proxy-access-api/> | SSH SOCKS5 tüneli ile uzak API sunucusuna erişim (`proxy-url`, `socks5h`) | 2026-12-07 |

## M05: Red Hat ekosistemi, abonelikler ve portallar

docs.redhat.com otomatik erişimde HTTP 403 döndürdüğü için OpenShift belge içerikleri aynı belgelerin kaynak deposundan (`openshift/openshift-docs`, `enterprise-4.22` ve `enterprise-5.0` dalları) doğrulandı.

| Kaynak | Ne için kullanıldı | Doğrulama tarihi |
|---|---|---|
| <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/welcome/openshift-editions.adoc> (4.22 dalında aynı) | OpenShift ürün paketleri (OKE, OCP, Platform Plus, OVE) ve yönetilen hizmetler (ROSA, ARO, OpenShift Dedicated, OpenShift on IBM Cloud) | 2026-12-07 |
| <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/_attributes/common-attributes.adoc> | Resmî ürün adları; Hybrid Cloud Console ve OpenShift Cluster Manager adresleri; pull secret sayfası adresi | 2026-12-07 |
| <https://github.com/openshift/openshift-docs/blob/enterprise-5.0/modules/oke-similarities-and-differences.adoc> | OKE–OCP karşılaştırması; OpenShift Virtualization: OKE ve OCP'de Included; OpenShift Local: OCP'de Included, OKE'de Not Included | 2026-12-07 |
| `openshift-docs` `enterprise-5.0` → `modules/rn-ocp-release-notes-new-features.adoc`, `modules/rn-ocp-release-notes-deprecated-features.adoc`, `modules/rn-ocp-release-notes-deprecated-removed-tables.adoc` | RHCOS 5.0'da RHEL 10.2; RHCOS 9.x'in kullanımdan kaldırılması; DeploymentConfig kullanımdan kaldırılmış; varsayılan katalog etiketi `v5.0` | 2026-12-07 |
| `openshift-docs` `enterprise-4.22` → `modules/rn-ocp-release-notes-new-features.adoc` | RHCOS 4.22'de RHEL 9.8 | 2026-12-07 |
| `openshift-docs` `enterprise-5.0` → `architecture/architecture-rhcos.adoc`, `modules/rhcos-key-features.adoc` | RHCOS: tek desteklenen node işletim sistemi, `rpm-ostree`, MCO | 2026-12-07 |
| `openshift-docs` `enterprise-5.0` → `modules/olm-rh-catalogs.adoc`, `modules/olm-software-catalog-overview.adoc`, `modules/olm-installing-from-software-catalog-using-web-console.adoc` | `redhat-operators`, `certified-operators`, `community-operators`; software catalog; Ecosystem → Software Catalog menüsü (4.22 dalında aynı) | 2026-12-07 |
| `openshift-docs` `enterprise-5.0` → `snippets/snip-unified-perspective-web-console.adoc` | 4.19'dan beri birleşik Web Console görünümü | 2026-12-07 |
| `openshift-docs` `enterprise-5.0` → `modules/security-context-constraints-about.adoc`, `modules/security-context-constraints-example.adoc`, `modules/nodes-pods-user-namespaces-configuring.adoc` | `restricted-v2`, `restricted-v3`, `MustRunAsRange`, `openshift.io/sa.scc.uid-range` | 2026-12-07 |
| <https://github.com/openshift/cluster-kube-apiserver-operator/tree/release-4.22/bindata/bootkube/scc-manifests> | `restricted-v3` 4.20'den beri var (4.22 ve 5.0), yeni kurulumlarda `system:authenticated` grubuna bağlı | 2026-12-08 |
| <https://github.com/openshift/apiserver-library-go/blob/master/pkg/securitycontextconstraints/sccmatching/provider.go> | `restricted-v3`'ün `hostUsers: false` doğrulaması; sıradan Pod'lara `restricted-v2` uygulanması | 2026-12-08 |
| `openshift-docs` `enterprise-5.0` → `modules/nw-route-specific-annotations.adoc` | Route'larda varsayılan yük dengeleme algoritması `random` (TLS passthrough'ta `source`) | 2026-12-08 |
| `openshift-docs` `enterprise-5.0` → `modules/virt-what-you-can-do-with-virt.adoc` | OVE: abone olunan host'larda sınırsız VM, container uygulaması çalıştırılamaz | 2026-12-08 |
| <https://mirror.openshift.com/pub/openshift-v4/clients/ocp/5.0.0/release.txt> | OpenShift 5.0.0'ın Kubernetes sürümü 1.36.5 (LAB-05-02 örnek çıktısı) | 2026-12-08 |
| `openshift-docs` `enterprise-5.0` → `modules/installation-adding-registry-pull-secret.adoc`, `modules/images-update-global-pull-secret.adoc` | Pull secret'taki dört registry; `openshift-config/pull-secret` | 2026-12-07 |
| `openshift-docs` `enterprise-5.0` → `modules/cli-installing-cli-*.adoc`, `modules/oc-usage-kubectl.adoc`, `modules/installation-obtaining-installer.adoc`, `modules/virt-installing-virtctl-binary.adoc` | `oc`, `kubectl`, kurulum programı ve `virtctl` indirme yerleri | 2026-12-07 |
| `openshift-docs` `enterprise-5.0` → `modules/nw-creating-a-route.adoc`, `modules/nw-ne-openshift-ingress.adoc`, `modules/nw-using-cookies-keep-route-statefulness.adoc`, `modules/understanding-idp.adoc` | Route, HAProxy tabanlı Ingress Controller, çerezle oturum yapışkanlığı, yerleşik OAuth sunucusu | 2026-12-07 |
| <https://access.redhat.com/product-life-cycles/api/v1/products?name=Red%20Hat%20Virtualization> | RHV 4.4: bakım desteği 2024-08-31, ömür sonu 2026-08-31 | 2026-12-07 |
| <https://access.redhat.com/product-life-cycles/api/v1/products?name=Red%20Hat%20OpenShift%20Service%20on%20AWS> | ROSA classic'in yaşam döngüsü API'sindeki ürün adı: "Red Hat OpenShift Service on AWS (classic architecture)" | 2026-12-08 |
| <https://docs.aws.amazon.com/rosa/latest/userguide/what-is-rosa.html> | ROSA: AWS ve Red Hat ortak işletim/destek, Red Hat SRE, ücret bileşenleri, HCP | 2026-12-07 |
| <https://learn.microsoft.com/en-us/azure/openshift/intro-openshift> | ARO: Red Hat ve Microsoft ortak işletim, Azure faturası, iki mimari | 2026-12-07 |
| <https://okd.io/>, <https://github.com/okd-project/okd> | OKD tanımı, güncel sürüm 5.0, geliştirme adayı 5.1 | 2026-12-07 |
| <https://okd.io/docs/project/scos-migration-faq> | OKD'nin 4.16'dan itibaren SCOS'a geçişi; Red Hat pull secret'ı ile Red Hat içeriği kullanmanın koşullara aykırılığı | 2026-12-07 |
| <https://www.redhat.com/en/resources/openshift-virtualization-faq> | OpenShift Virtualization: KubeVirt tabanı, ayrı ürün olmaması, OVE | 2026-12-07 |
| <https://www.centos.org/centos-stream/>, <https://fedoraproject.org/coreos/>, <https://almalinux.org/>, <https://rockylinux.org/> | CentOS Stream "midstream"; Fedora CoreOS tanımı; AlmaLinux ve Rocky Linux'un RHEL uyumluluk ifadeleri | 2026-12-07 |
| <https://kubernetes.io/releases/> | Kubernetes alt sürümlerinin ~1 yıl yama desteği, son üç alt sürüm | 2026-12-07 |
| <https://developers.redhat.com/articles/faqs-no-cost-red-hat-enterprise-linux> | Developer Subscription for Individuals: bireysel, 16 sistem, izinli kullanımlar, kendi kendine destek, Teams programı | 2026-12-07 |
| <https://www.redhat.com/en/resources/developer-subscription-for-teams-overview> | Developer Subscription for Teams: Red Hat müşterisi kurumlara ek ücretsiz, satış temsilcisi üzerinden; isteğe bağlı ücretli destek | 2026-12-08 |
| <https://developers.redhat.com/terms-and-conditions/> | Bireysel kullanım, devredilemezlik, kurum adına kullanılamama; eğitim kullanımının ele alınmaması (K-09) | 2026-12-07 |
| <https://developers.redhat.com/articles/renew-your-red-hat-developer-program-subscription> | Developer Subscription yenilemesi (30 gün önce/sonra, e-posta, yenilenmezse sistemden bir şey silinmemesi) | 2026-12-07 |
| <https://developers.redhat.com/products/rhel/download> | Ücretsiz Developer üyeliği, 1 yıllık abonelik, RHEL 10.3 ISO'ları | 2026-12-07 |
| <https://developers.redhat.com/products/openshift/download> | OpenShift Local'ın kullanım amacı; 60 günlük deneme tanımı; Sandbox | 2026-12-07 |
| <https://developers.redhat.com/products/openshift-local/overview> | OpenShift Local'ın eski adı (CodeReady Containers) ve amacı | 2026-12-07 |
| <https://www.redhat.com/en/products/trials> | OCP, OVE, OpenShift Dedicated, RHEL denemeleri (60 gün, 90 gün bekleme); Sandbox (30 gün) | 2026-12-07 |
| <https://developers.redhat.com/developer-sandbox>, <https://developers.redhat.com/developer-sandbox/faq> | Sandbox: 30 gün, kredi kartı yok, telefon doğrulaması, 12 saat Pod sınırı, VM'lerin 1 saatte kapanması, dahil ürünler | 2026-12-07 |
| <https://github.com/codeready-toolchain/host-operator/tree/master/deploy/templates/nstemplatetiers/base1ns> | Sandbox namespace adı (`<kullanıcı>-dev`) ve kota şablonu | 2026-12-07 |
| <https://catalog.redhat.com/> | Red Hat Ecosystem Catalog adı ve kategorileri | 2026-12-07 |
| <https://access.redhat.com/articles/RegistryAuthentication>, <https://access.redhat.com/terms-based-registry/> | Registry'lerin kimlik doğrulama gereksinimi; registry service account | 2026-12-07 |
| <https://access.redhat.com/solutions/6992996> | "How to request pull-secret rotation" (başlık ve sorun bölümü) | 2026-12-07 |
| <https://www.microsoft.com/en-us/evalcenter/evaluate-windows-server-2025> | Windows Server 2025 değerlendirme: 180 gün, ISO/VHD/Azure, 10 günde etkinleştirme | 2026-12-07 |
| <https://github.com/kubernetes/kubernetes/blob/master/test/images/agnhost/Dockerfile> | `agnhost` image'ının Alpine tabanı ve `USER` satırı olmaması (LAB-05-02) | 2026-12-07 |

**M05'te doğrulanamayan maddeler (2026-12-07):**

| Madde | Durum |
|---|---|
| OpenShift değerlendirme aboneliği bitince cluster'ın davranışı | Resmî sayfa bulunamadı. OpenShift Cluster Manager belgesi (`docs.redhat.com/en/documentation/openshift_cluster_manager/1-latest/html/managing_clusters/assembly-cluster-subscriptions_assembly-cluster-subscriptions`) otomatik erişimde 403; 60 günlük değerlendirmenin kendiliğinden atanması yalnızca arama özetinden okundu. |
| Pull secret yenileme adımları | <https://access.redhat.com/solutions/6992996> çözüm bölümü giriş gerektiriyor. |
| OpenShift Dedicated deneme cluster'larının 60 gün sonunda silinmesi | Yalnızca arama özetinden (<https://access.redhat.com/node/6184681>); makale metni okunmadı. Deneme altyapı ücretinin kime ait olduğu doğrulanmadı. |
| Developer Sandbox verisinin süre bitince silinme zamanı; Sandbox'taki OpenShift sürümü | SSS'de yazılı değil. |
| Developer Subscription ve denemelerin ücretli sınıf eğitiminde kullanımı (K-09) | Koşullar metni eğitim kullanımını ele almıyor. |
| Fedora CoreOS'un RHCOS'un doğrudan upstream'i olduğu | Resmî bir ifade bulunamadı; docs.fedoraproject.org otomatik erişimi engelledi. |
| OpenShift Platform Plus'ın içerik listesi, OpenShift Dedicated ve OpenShift on IBM Cloud faturalaması | Bu modülde doğrulanmadı. |
| Portal menü adları ve düğme adları (Import YAML, pull secret düğmeleri, API Explorer, Terminal sekmesi) | Yalnızca gerçek hesapla doğrulanabilir. |

## Doğrulanamayan kaynaklar

| Kaynak | Durum | Tarih |
|---|---|---|
| <https://docs.redhat.com/en/documentation/red_hat_openshift_local/> | Otomatik erişimde HTTP 403 döndü. İçerik upstream kaynaktan (crc.dev, crc-org/docs) doğrulandı; ürün sayfasıyla birebir eşleşme doğrulanamadı. | 2026-12-07 |
