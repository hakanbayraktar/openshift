# Port Matrisi

Bu sayfa, bare metal kurulumda hangi trafiğin nereye gittiğini ve helper'da hangi firewalld kuralının onu açtığını tek tabloda gösterir. LAB-18-01 Adım 6'da güvenlik ekibine verilecek tablonun kaynağıdır; helper kuralları `lab-18-03/firewalld-services.txt` dosyasındadır.

## Helper'a gelen trafik

| Kaynak → hedef | Port / protokol | Ne için | Ne zaman | Helper'da firewalld |
|---|---|---|---|---|
| Node'lar → helper | 53/UDP+TCP | DNS | Her zaman | `--add-service=dns` |
| Node'lar → helper | 123/UDP | NTP (chronyd) | Her zaman | `--add-service=ntp` |
| Node'lar, BMC'ler → helper | 8080/TCP | ISO, Ignition, PXE dosyaları (httpd) | Kurulumda | `--add-port=8080/tcp` |
| İstemciler, node'lar → helper (HAProxy) | 6443/TCP | Kubernetes API | Her zaman | `--add-port=6443/tcp` |
| Yalnızca node'lar → helper (HAProxy) | 22623/TCP | Machine Config Server | Her zaman | `--add-port=22623/tcp` veya makine ağına sınırlı zengin kural (rich rule) |
| İstemciler → helper (HAProxy) | 443/TCP, 80/TCP | Uygulamalar, Console | Her zaman | `--add-service=https`, `--add-service=http` |
| PXE istemcileri → helper (isteğe bağlı) | 67/UDP, 69/UDP | DHCP, TFTP (LAB-18-05) | Kurulumda | `--add-service=dhcp`, `--add-service=tftp` |

> **Uyarı:** Kurallar, makine ağı arayüzünün **bulunduğu bölgeye** eklenmelidir. Varsayılan bölge her zaman o bölge değildir: bazı bulut imajlarında varsayılan bölge `trusted`, libvirt köprüleri ise `libvirt` bölgesindedir. Önce `sudo firewall-cmd --get-active-zones` ile bakın; gerekirse her komuta `--zone=BÖLGE` ekleyin. Makine ağını başka bir bölgenin kaynağı (source) yapmayın: kaynak bağlaması arayüz bağlamasından önce gelir ve node'ların bütün trafiği o bölgeye düşer.

## Node'lar arasındaki trafik (helper'dan geçmez)

Bu tablo, resmî "user-provisioned infrastructure" ağ gereksinimlerindeki üç tablonun (bütün makineler ↔ bütün makineler, bütün makineler → control plane, control plane ↔ control plane) tam listesidir; ABI'ye özgü 8090 ve internet erişimi satırları eklenmiştir. Node'lar arasındaki bu trafik helper'ın firewalld'sinden geçmez, ama araya bir ağ güvenlik duvarı giriyorsa hepsi açık olmalıdır.

| Kaynak → hedef | Protokol / port | Ne için | Ne zaman |
|---|---|---|---|
| Bütün makineler ↔ bütün makineler | ICMP | Ağ erişilebilirlik testleri | Her zaman |
| Bütün makineler ↔ bütün makineler | 1936/TCP | Metrikler (router) | Her zaman |
| Bütün makineler ↔ bütün makineler | 9000–9999/TCP ve UDP | Host servisleri (node exporter 9100–9101, Cluster Version Operator 9099) | Her zaman |
| Bütün makineler ↔ bütün makineler | 10250–10259/TCP | Kubernetes'in ayırdığı portlar (kubelet vb.) | Her zaman |
| Bütün makineler ↔ bütün makineler | 22623/TCP | Machine Config Server | Her zaman |
| Bütün makineler ↔ bütün makineler | 6081/UDP | Geneve (OVN-Kubernetes overlay ağı) | Her zaman |
| Bütün makineler ↔ bütün makineler | 500/UDP, 4500/UDP | IPsec IKE ve NAT-T | Her zaman (IPsec kullanılıyorsa trafik taşır) |
| Bütün makineler ↔ bütün makineler | ESP (IP protokolü 50) | IPsec Encapsulating Security Payload | Her zaman (IPsec kullanılıyorsa trafik taşır) |
| Bütün makineler ↔ bütün makineler | 123/UDP | NTP (dış bir NTP sunucusu kullanılıyorsa) | Her zaman |
| Bütün makineler ↔ bütün makineler | 30000–32767/TCP ve UDP | Kubernetes NodePort | Her zaman |
| Bütün makineler → control plane | 6443/TCP | Kubernetes API | Her zaman |
| Control plane ↔ control plane | 2379–2380/TCP | etcd sunucu ve eş (peer) portları | Her zaman |
| Bütün host'lar → rendezvous host | 8090/TCP | Assisted Service API (Agent-based Installer) | Yalnızca kurulumda |
| Node'lar → internet | 443/TCP (`quay.io`, `registry.redhat.io` …) | İmaj çekme | Bağlantılı kurulumda |

> **Not:** ESP bir TCP/UDP portu değil, ayrı bir IP protokolüdür. firewalld'de `--add-protocol=esp`, ağ cihazlarında "protocol 50" olarak yazılır. ICMP'yi tümüyle engelleyen bir güvenlik duvarı, kurulum sırasındaki erişilebilirlik testlerini bozar.

## SELinux notu (helper)

| Port | Varsayılan SELinux türü (RHEL 10.3) | Gereken işlem |
|---|---|---|
| 80, 443, 9000 | `http_port_t` | Yok |
| 8080 | `http_cache_port_t` | Yok (httpd bağlanabilir) |
| 6443, 22623 | `unreserved_port_t` | HAProxy için `setsebool -P haproxy_connect_any=1` veya `semanage port -a -t http_port_t` |

Kaynaklar: `agent-install-load-balancing-none.adoc`, `agent-install-networking.adoc`, `installation-network-user-infra.adoc` (openshift-docs, enterprise-4.22; node tabloları 2026-12-08'de bu modülden aktarıldı); SELinux türleri 2026-12-08 helper provasında `semanage port -l` ile okundu.
