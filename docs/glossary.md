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
| container | container | container | M03 |
| container image | container imajı | image | M03 |
| Containerfile | Containerfile | `Containerfile` | M03 |
| control group (cgroup) | kontrol grubu | cgroup | M03 |
| layer | katman | katman (layer) | M03 |
| namespace (Linux) | Linux ad alanı | Linux namespace | M03 |
| registry | imaj deposu | registry | M03 |
| rootless | root yetkisi olmadan | rootless | M03 |
| tag | etiket (imaj) | tag | M03 |
| volume | depolama birimi (systemd `unit` = birim ile karıştırmayın) | volume | M03 |

## Kubernetes ve OpenShift

| İngilizce | Türkçe karşılık | Metinde kullanım | İlk modül |
|---|---|---|---|
| cluster | küme | cluster | M04 |
| control plane | kontrol düzlemi | control plane | M04 |
| declarative | bildirimsel | bildirimsel (declarative) | M04 |
| imperative | buyurgan | buyurgan (imperative) | M04 |
| label | etiket | label | M04 |
| manifest | bildirim dosyası | manifest | M04 |
| namespace (Kubernetes) | ad alanı | namespace | M04 |
| node | düğüm | node | M04 |
| PersistentVolume (PV) | kalıcı birim | `PersistentVolume` (PV) | M04 |
| PersistentVolumeClaim (PVC) | kalıcı birim talebi | `PersistentVolumeClaim` (PVC) | M04 |
| probe | sağlık kontrolü | probe | M04 |
| project (OpenShift) | proje | project | M06 |
| resource limit | kaynak sınırı | limit | M04 |
| resource request | kaynak isteği | request | M04 |
| rollout | yeni sürümün kademeli devreye alınması | rollout | M07 |
| selector | seçici | selector | M04 |
| Source-to-Image (S2I) | kaynaktan imaja | S2I | M07 |
| workload | iş yükü | iş yükü | M04 |
