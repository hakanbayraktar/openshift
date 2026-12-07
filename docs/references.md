# Kaynaklar

Bu dosya, eğitim materyalinde kullanılan sürüm, donanım gereksinimi, destek durumu, fiyat ve abonelik bilgilerinin dayandığı resmî kaynakları listeler. Her kaynakta doğrulama tarihi yazar. Sürüm numaralarının makine tarafından okunabilir kaydı repo kökündeki `versions.yaml` dosyasındadır.

## İçindekiler

- [Kullanım kuralları](#kullanım-kuralları)
- [OpenShift Local (CRC)](#openshift-local-crc)
- [Red Hat hesabı ve abonelik](#red-hat-hesabı-ve-abonelik)
- [Google Cloud: nested virtualization ve Compute Engine](#google-cloud-nested-virtualization-ve-compute-engine)
- [Google Cloud: fiyatlandırma ve ücretsiz deneme](#google-cloud-fiyatlandırma-ve-ücretsiz-deneme)
- [Kubernetes](#kubernetes)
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

## Doğrulanamayan kaynaklar

| Kaynak | Durum | Tarih |
|---|---|---|
| <https://docs.redhat.com/en/documentation/red_hat_openshift_local/> | Otomatik erişimde HTTP 403 döndü. İçerik upstream kaynaktan (crc.dev, crc-org/docs) doğrulandı; ürün sayfasıyla birebir eşleşme doğrulanamadı. | 2026-12-07 |
