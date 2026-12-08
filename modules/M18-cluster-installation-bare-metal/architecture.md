# M18 — Bare Metal Kurulum Mimarisi

Bu belge M18'in mimari başvurusudur: bare metal referans mimarisini, helper sunucunun servislerini ve port matrisini, DNS kayıt düzenini, Agent-based kurulumun iç akışını, iki yük dengeleme varyantını, compact ile 3+N topolojilerinin farkını, klasik UPI akışını ve `ENV-07 (tek host)` provasının libvirt yerleşimini diyagramlarla anlatır; üç kurulum yolunu bir tabloda karşılaştırır. Ders notu (`README.md`) bu diyagramlara bölüm 6'dan bağlanır. Yöntem karar ağacı (D0), genel kurulum sırası (D1), sorumluluk matrisi (T1) ve kaynak tablosu (T2) üç kurulum modülünün ortak belgesindedir: [`docs/architecture/installation-overview.md`](../../docs/architecture/installation-overview.md).

> **Doğrulama:** Bilgiler OpenShift 4.22 ve 5.0 belgelerinin kaynak deposundan (`openshift/openshift-docs`) ve `openshift/installer` kaynak kodundan **2026-12-08** tarihinde doğrulandı. Belirtilmedikçe iki sürümde aynıdır. **"doğrulanmalı"** yazan maddeler henüz kanıtlanmadı. Örnek değerler: cluster adı `ocp`, temel alan adı `lab.example.com`, makine ağı `192.168.100.0/24`; hepsi [`labs/files/common/cluster.env.example`](labs/files/common/cluster.env.example) dosyasından gelir.

## İçindekiler

1. [Diyagram dizini](#1-diyagram-dizini)
2. [Bare metal referans mimarisi (D10)](#2-bare-metal-referans-mimarisi-d10)
3. [Helper servis haritası ve port matrisi (D11)](#3-helper-servis-haritası-ve-port-matrisi-d11)
4. [DNS kayıt düzeni (D12)](#4-dns-kayıt-düzeni-d12)
5. [Agent-based akış (D13)](#5-agent-based-akış-d13)
6. [V1 VIP ↔ V2 HAProxy (D14)](#6-v1-vip--v2-haproxy-d14)
7. [Compact ↔ 3+N (D15)](#7-compact--3n-d15)
8. [UPI akışı: bootstrap node (D16)](#8-upi-akışı-bootstrap-node-d16)
9. [T6 — Agent-based ↔ Assisted ↔ UPI](#9-t6--agent-based--assisted--upi)
10. [`ENV-07 (tek host)` libvirt yerleşimi (D17)](#10-env-07-tek-host-libvirt-yerleşimi-d17)
11. [4.22 ile 5.0 arasındaki farklar](#11-422-ile-50-arasındaki-farklar)
12. [Slayt tasarımı için notlar](#12-slayt-tasarımı-için-notlar)
13. [Kaynaklar](#13-kaynaklar)

---

## 1. Diyagram dizini

| Kimlik | Başlık | Bölüm | Kullanıldığı yer |
|---|---|---|---|
| D10 | Bare metal referans mimarisi | 2 | README 5.1, S1, LAB-18-01 |
| D11 | Helper servis haritası ve port matrisi | 3 | README 5.2, S2, LAB-18-01..04 |
| D12 | DNS kayıt düzeni | 4 | README 5.2, S2, LAB-18-02 |
| D13 | Agent-based akış | 5 | README 5.5, S5, LAB-18-07, 08 |
| D14 | V1 VIP ↔ V2 HAProxy | 6 | README 5.3, S3, LAB-18-04, 08 |
| D15 | Compact ↔ 3+N | 7 | README 5.8, S8, LAB-18-09 |
| D16 | UPI akışı | 8 | README 5.10, S10, LAB-18-14 |
| T6 | Agent-based ↔ Assisted ↔ UPI | 9 | README 5.9, S9, LAB-18-10 |
| D17 | `ENV-07 (tek host)` libvirt yerleşimi | 10 | Ortam kılavuzu, LAB-18-08 |

## 2. Bare metal referans mimarisi (D10)

Kursun ana yolu: tek bir L2 segmentinde bir RHEL 10 helper, üç control plane ve iki worker; ağ varyantı V2 (helper'daki HAProxy).

```mermaid
flowchart TB
    ADM["Yönetici iş istasyonu<br/>oc · tarayıcı · ssh"]
    INET["İnternet<br/>quay.io · registry.redhat.io<br/>console.redhat.com"]
    RTR["Yönlendirici / güvenlik duvarı<br/>ağ geçidi 192.168.100.1"]
    subgraph MN["Makine ağı 192.168.100.0/24 — tek L2 segment"]
        HLP["helper 192.168.100.10 — RHEL 10<br/>DNS :53 · NTP :123 · httpd :8080<br/>HAProxy :6443 :22623 :80 :443"]
        subgraph CP["Control plane (etcd ×3, API ×3)"]
            M0["master0 .11<br/>rendezvous host"]
            M1["master1 .12"]
            M2["master2 .13"]
        end
        subgraph WK["Compute"]
            W0["worker0 .21"]
            W1["worker1 .22"]
        end
    end
    BMC["BMC ağı (isteğe bağlı)<br/>güç · konsol · sanal medya"]
    ADM --> RTR
    RTR --- MN
    RTR --> INET
    HLP -- "api, api-int<br/>:6443 :22623" --> CP
    HLP -- "*.apps<br/>:80 :443" --> WK
    M1 & M2 & W0 & W1 -. "yalnızca kurulumda<br/>TCP 8090" .-> M0
    ADM -. "yönetim" .-> BMC
```

| Bileşen | Adres | Görev | Kurulumdan sonra |
|---|---|---|---|
| Helper | `192.168.100.10` | DNS, NTP, httpd, HAProxy; `openshift-install` ve `oc` burada çalışır | DNS ve HAProxy kalıcı servistir (V2); httpd kapatılabilir |
| `master0` | `.11` | Control plane; kurulumda rendezvous host (Assisted Service, bootstrap) | Sıradan control plane |
| `master1`, `master2` | `.12`, `.13` | Control plane | — |
| `worker0`, `worker1` | `.21`, `.22` | Compute; router Pod'ları | — |
| Ağ geçidi | `.1` | İnternet çıkışı | — |
| BMC ağı | Ayrı | Uzaktan güç, konsol, sanal medya | Fencing (TNF), donanım izleme |

**Kurallar:**

- Bütün node'lar ve helper aynı L2 segmentindedir. V1 (VIP) için bu zorunludur; V2 için en sade ve sorunu en kolay giderilen tasarımdır.
- `machineNetwork` (`192.168.100.0/24`), Pod ağı (`10.128.0.0/14`), Service ağı (`172.30.0.0/16`) ve Podman'ın varsayılan ağı (`10.88.0.0/16`) çakışmamalıdır.
- Node'lar internete çıkar (doğrudan veya vekil sunucuyla). Çıkamıyorsa kurulum bağlantısızdır ve bir mirror registry eklenir (README 5.12).
- Kalıcı adresler DHCP havuzunun dışındadır; DHCP kullanılıyorsa her node için rezervasyon yapılır (LAB-18-05).

## 3. Helper servis haritası ve port matrisi (D11)

```mermaid
flowchart LR
    subgraph H["helper 192.168.100.10 (RHEL 10, SELinux enforcing)"]
        NAMED["named (BIND)<br/>:53 udp/tcp<br/>ileri + ters bölge<br/>özyineleme → üst çözücü"]
        CHR["chronyd<br/>:123 udp<br/>allow 192.168.100.0/24<br/>local stratum 10"]
        HTTPD["httpd<br/>:8080 tcp<br/>/var/www/html/ocp"]
        HAP["haproxy<br/>:6443 :22623 :80 :443<br/>istatistik 127.0.0.1:9000"]
        DMQ["dnsmasq (isteğe bağlı)<br/>DHCP :67 udp · TFTP :69 udp<br/>port=0 (DNS kapalı)"]
    end
    UP["Üst çözücü / üst NTP<br/>(saha, libvirt .1, GCP meta veri)"]
    N["Node'lar"]
    C["İstemciler"]
    N -- "DNS" --> NAMED
    N -- "NTP" --> CHR
    N -- "Ignition, PXE dosyaları" --> HTTPD
    N -- "api-int :6443 :22623" --> HAP
    C -- "api :6443 · *.apps :443 :80" --> HAP
    N -. "DHCP, PXE" .-> DMQ
    NAMED --> UP
    CHR --> UP
```

**Helper'a gelen trafik** (V2; `labs/files/lab-18-03/firewalld-services.txt`):

| Port | Protokol | Servis (firewalld adı) | Kimden | Not |
|---|---|---|---|---|
| 53 | UDP + TCP | DNS (`dns`) | Node'lar, istemciler | Yalnızca makine ağı sorgulayabilir (`allow-query`) |
| 123 | UDP | NTP (`ntp`) | Node'lar | `chrony.conf` `allow` satırı |
| 8080 | TCP | httpd (port) | Node'lar, BMC'ler | HAProxy 80'i tuttuğu için 8080 |
| 6443 | TCP | HAProxy → API (port) | Node'lar, istemciler | Sağlık kontrolü `/readyz` |
| 22623 | TCP | HAProxy → machine config server (port) | **Yalnızca** node'lar | Makine ağı kaynaklı zengin kuralla (rich rule) sınırlandırılabilir; başka bölgeye kaynak bağlaması kullanılmaz |
| 80, 443 | TCP | HAProxy → Ingress (`http`, `https`) | İstemciler, node'lar | Katman 4, `balance source` |
| 67 / 69 | UDP | DHCP / TFTP (`dhcp`, `tftp`) | PXE istemcileri | Yalnızca LAB-18-05, izole ağda |

**Node'lar arası trafik** (`installation-network-user-infra.adoc`, iki dalda aynı):

| Yön | Protokol | Port | Açıklama |
|---|---|---|---|
| Bütün makineler ↔ bütün makineler | ICMP | — | Erişilebilirlik testleri |
| | TCP | 1936 | Metrikler |
| | TCP | 9000–9999 | Host düzeyi servisler (node exporter 9100–9101, CVO 9099) |
| | TCP | 10250–10259 | Kubernetes'in ayırdığı varsayılan portlar |
| | TCP | 22623 | Machine config server |
| | UDP | 6081 | Geneve (overlay ağ) |
| | UDP | 9000–9999 | Host düzeyi servisler |
| | UDP | 500, 4500; ESP | IPsec |
| | UDP | 123 | NTP (dış NTP sunucusu kullanılıyorsa) |
| | TCP/UDP | 30000–32767 | Kubernetes NodePort |
| Bütün makineler → control plane | TCP | 6443 | Kubernetes API |
| Control plane ↔ control plane | TCP | 2379–2380 | etcd sunucu ve eş portları |
| **Bütün host'lar → rendezvous host (yalnızca kurulumda)** | TCP | **8090** | Assisted Service API (`agent-install-networking.adoc`) |

> **İpucu:** Lab tasarımında makine ağı içinde node'lar arasına filtre koymayın (aynı anahtar, arada güvenlik duvarı yok). Sahada güvenlik ekibi filtre istiyorsa bu tablo kural listesinin girdisidir.

## 4. DNS kayıt düzeni (D12)

```mermaid
flowchart LR
    subgraph FWD["İleri bölge: lab.example.com"]
        A1["api.ocp → .10"]
        A2["api-int.ocp → .10"]
        A3["*.apps.ocp → .10"]
        A4["master0..2.ocp → .11–.13"]
        A5["worker0..1.ocp → .21–.22"]
        A6["bootstrap.ocp → .19 (yalnız UPI)"]
        A7["api / api-int / *.apps .sno → .30<br/>sno0.sno → .30"]
    end
    subgraph REV["Ters bölge: 100.168.192.in-addr.arpa"]
        P1[".10 → api.ocp, api-int.ocp"]
        P2[".11–.13 → master0..2.ocp"]
        P3[".21–.22 → worker0..1.ocp"]
        P4[".19 → bootstrap.ocp"]
        P5[".30 → sno0.sno (yalnızca node adı)"]
    end
    A1 -.-> P1
    A4 -.-> P2
    A5 -.-> P3
```

| Kayıt | Tür | V2 hedefi | V1 hedefi | Kim çözer | Neden |
|---|---|---|---|---|---|
| `api.<c>.<a>` | A + PTR | HAProxy (`.10`) | API VIP (`.5`) | Dış istemciler, bütün node'lar | `oc`, Console'un API çağrıları |
| `api-int.<c>.<a>` | A + PTR | HAProxy (`.10`) | API VIP (`.5`) | Bütün node'lar | Kubelet, Ignition isteği (22623) |
| `*.apps.<c>.<a>` | A (joker) | HAProxy (`.10`) | Ingress VIP (`.7`) | Dış istemciler, bütün node'lar | Bütün `Route`'lar, Console, OAuth |
| `<master><n>.<c>.<a>` | A + PTR | Node IP | Node IP | Node'lar | Host adı, CSR |
| `<worker><n>.<c>.<a>` | A + PTR | Node IP | Node IP | Node'lar, API sunucusu | Host adı, CSR, `oc logs`/`oc exec` |
| `bootstrap.<c>.<a>` | A + PTR | Bootstrap IP | — | Node'lar | Yalnızca UPI, kurulum süresince |

Kaynak: `agent-install-dns-none.adoc`, `installation-dns-user-infra.adoc`. Belgenin `platform: none` örneği de aynı düzeni kullanır: `helper`, `api`, `api-int` ve `*.apps` aynı adrese (yük dengeleyici) çözülür.

**Okuma kılavuzu:**

- **SNO'da yük dengeleyici yoktur:** `api`, `api-int`, `*.apps` doğrudan node'un adresine çözülür. Ters bölgede `.30` için yalnızca node adı (`sno0.sno`) yazılır; aynı adrese ikinci bir PTR (`api.sno`) konursa node bu adı host adı olarak seçebilir (`reverse.zone` içindeki not).
- **Aynı adreste birden çok PTR:** V2'de `.10` hem `api` hem `api-int` için PTR taşır; belgenin örneği de böyledir. `.10` helper'ın da adresidir, ama helper'ın adı için PTR yazılmaz (yalnızca A).
- **Joker kayıt için PTR yoktur.** etcd SRV kaydı yoktur (4.4'ten beri gerekmez).
- **Seri numarası:** Her değişiklikte `YYYYMMDDnn` artırılır; `named-checkzone` ile denetlenip `rndc reload` ile yüklenir.

## 5. Agent-based akış (D13)

```mermaid
sequenceDiagram
    autonumber
    participant W as Helper<br/>(openshift-install)
    participant R as master0<br/>(rendezvous host, node 0)
    participant O as master1, master2,<br/>worker0, worker1
    W->>W: agent create image<br/>(install-config + agent-config → agent.x86_64.iso, auth/)
    Note over R,O: Bütün makineler aynı ISO'dan açılır;<br/>ağ NMState ile MAC eşleşmesiyle kurulur
    R->>R: node-zero.service: "IP'm rendezvousIP"<br/>assisted-service.service başlar
    O->>R: agent.service → kayıt, donanım raporu (TCP 8090)
    R->>R: Doğrulamalar (CPU, RAM, disk, ağ, saat)<br/>beklenen host sayısı tamam → kurulum tetiklenir
    R->>O: RHCOS diske yazılır
    O->>O: Yeniden başlar, diskten açılır,<br/>control plane / worker kurulumuna katılır
    Note over R: Rendezvous host bootstrap rolündedir<br/>(geçici control plane)
    R->>R: Diğer control plane'ler hazır → yeniden başlar,<br/>diskten açılır, cluster'a katılır
    W->>R: agent wait-for bootstrap-complete ✓
    Note over R,O: CVO, Operator'ları kurar
    W->>R: agent wait-for install-complete ✓<br/>(Console adresi, kubeconfig)
```

| Aşama | Nerede | Ne izlenir | Komut |
|---|---|---|---|
| ISO üretimi | Helper | Doğrulama hataları (MAC, rol, VIP, Podman ağı, NMState) | `openshift-install agent create image --dir <dizin>` |
| Açılış ve TUI | Her host | Release image çekme denetimi (yeşil / kırmızı) | Konsol (VNC, BMC) |
| Keşif ve doğrulama | Rendezvous host | Host kayıtları, doğrulama sonuçları | `ssh core@<rendezvous>`; `sudo journalctl -u assisted-service -f` |
| Diske yazma ve yeniden başlatma | Bütün host'lar | Rendezvous host en son | Konsol; `agent wait-for bootstrap-complete` |
| Bootstrap tamam | Cluster | `INFO cluster bootstrap is complete` | Aynı |
| Kurulum tamam | Cluster | `INFO Install complete!` | `agent wait-for install-complete` |
| Hata | Rendezvous host / cluster | Teşhis paketi | `ssh core@<ip> agent-gather -O >agent-gather.tar.xz`; `oc adm must-gather` |

Birim adları `openshift/installer` deposunun `data/data/agent/systemd/units/` dizininden alındı (`release-4.22` ve `release-5.0` aynı).

> **Not — SNO:** Tek node hem rendezvous host hem tek control plane'dir; adım 3–4 ve 6–7'deki "diğer host'lar" boştur.

## 6. V1 VIP ↔ V2 HAProxy (D14)

```mermaid
flowchart TB
    subgraph V1["V1 — platform: baremetal (cluster içi VIP)"]
        direction TB
        c1["İstemci"] --> d1["DNS: api, api-int → 192.168.100.5<br/>*.apps → 192.168.100.7"]
        d1 --> vip1["API VIP .5<br/>(keepalived, sağlıklı bir CP'de)"]
        d1 --> vip2["Ingress VIP .7<br/>(keepalived, router node'unda)"]
        vip1 --> cp1["master0..2 :6443"]
        vip2 --> rt1["router Pod'ları :443 :80"]
    end
    subgraph V2["V2 — platform: none (kullanıcı yönetimli yük dengeleyici)"]
        direction TB
        c2["İstemci"] --> d2["DNS: api, api-int, *.apps → 192.168.100.10"]
        d2 --> hp["helper HAProxy<br/>:6443 :22623 → master0..2<br/>:443 :80 → worker0..1"]
        hp --> cp2["master0..2"]
        hp --> wk2["worker0..1"]
    end
```

| | V1 — VIP | V2 — HAProxy (ana yol) |
|---|---|---|
| `install-config.yaml` | `platform.baremetal.apiVIPs: [192.168.100.5]`, `ingressVIPs: [192.168.100.7]` | `platform: none: {}` |
| Agent-based ön doğrulaması | `apiVIPs` ve `ingressVIPs` zorunlu | — |
| Alternatif | — | `platform: baremetal` + `loadBalancer.type: UserManaged` (varsayılan `OpenShiftManagedDefault`) |
| DNS | `api`/`api-int` → `.5`; `*.apps` → `.7` | Üçü de `.10` |
| Helper HAProxy | **Çalıştırılmaz** | Veri yolunda |
| Ağ şartı | VIP'ler boş, `machineNetwork` içinde, node'larla aynı L2'de | Node'lar helper'a ulaşabilmeli |
| Tek arıza noktası | Yok | Helper |
| Kurs dosyası | `lab-18-08/install-config.ha-vip.yaml` | `lab-18-08/install-config.ha.yaml` |
| Ön kontrol | `preflight-baremetal.sh --variant vip` (LB kontrolleri atlanır; `--check-free-ips` VIP'lere de ping atar) | `--variant haproxy` |

**HAProxy havuzları** (`labs/files/lab-18-04/haproxy.cfg`):

| `listen` bölümü | `bind` | Mod / algoritma | Sağlık kontrolü | Arka uçlar |
|---|---|---|---|---|
| `api-server-6443` | `*:6443` | `tcp` / `roundrobin` | `GET /readyz` → 200 (TLS, sertifika doğrulanmaz), `inter 5s fall 3 rise 2`, `timeout check 5s` | `master0..2:6443` (UPI'de `bootstrap` yedek) |
| `machine-config-server-22623` | `*:22623` | `tcp` / `roundrobin` | TCP, `inter 5s fall 3 rise 2` | `master0..2:22623` (UPI'de `bootstrap` yedek) |
| `ingress-router-443` | `*:443` | `tcp` / `source` | TCP, `inter 5s fall 3 rise 2` | `worker0..1:443` (compact'ta `master0..2`) |
| `ingress-router-80` | `*:80` | `tcp` / `source` | TCP, `inter 5s fall 3 rise 2` | `worker0..1:80` (compact'ta `master0..2`) |
| `stats` | `127.0.0.1:9000` | `http` | — | İstatistik sayfası (yalnızca helper'dan) |

Belgenin kuralları: API'de katman 4, durumsuz algoritma, oturum kalıcılığı yok; 5–10 saniyelik yoklama aralığı; `/readyz` kapandıktan sonra en geç 30 saniyede havuzdan çıkarma; Ingress'te bağlantı veya oturum tabanlı kalıcılık önerilir (`agent-install-load-balancing-none.adoc`). Kurs dosyasında `inter 5s fall 3` arızalı node'u yaklaşık 15–20 saniyede çıkarır.

**Ad çözümü:** Sunucu satırları IP değil host adı taşır (LAB-18-09/12/14 bunları `sed` ile düzenler). Her `default-server` satırındaki `init-addr last,libc,none` sayesinde çözülemeyen tek bir ad HAProxy'nin açılmasını engellemez; o sunucu `MAINT (resolution)` durumunda bekler. `resolvers helperdns` (helper DNS, `127.0.0.1:53`) adları çalışma sırasında yeniden çözer. Helper yeniden başladığında HAProxy'nin DNS servisinden sonra açılması için systemd ek dosyası (drop-in) kullanılır (LAB-18-04 Adım 2). Bu ayarlar olmadan, DNS'teki tek bir eksik kayıt API ve Ingress'i birlikte düşürür ve arıza yük dengeleyicide görünür.

## 7. Compact ↔ 3+N (D15)

```mermaid
flowchart LR
    subgraph C3["Compact — 3 node, compute.replicas: 0"]
        direction TB
        cm0["master0<br/>etcd · API · router · uygulamalar"]
        cm1["master1<br/>etcd · API · router · uygulamalar"]
        cm2["master2<br/>etcd · API · router · uygulamalar"]
        chp["HAProxy :443 :80 → master0..2"]
        chp --> cm0 & cm1 & cm2
    end
    subgraph HA["HA — 3 + 2, compute.replicas: 2"]
        direction TB
        hm["master0..2<br/>etcd · API"]
        hw0["worker0<br/>router · uygulamalar"]
        hw1["worker1<br/>router · uygulamalar"]
        hhp["HAProxy :6443 :22623 → master0..2<br/>:443 :80 → worker0..1"]
        hhp --> hm
        hhp --> hw0 & hw1
    end
```

| | Compact 3 | HA 3 + N |
|---|---|---|
| `controlPlane.replicas` / `compute[0].replicas` | 3 / 0 | 3 / N (kursta 2) |
| `agent-config.yaml` host kaydı | 3 (`master`) | 3 `master` + N `worker` |
| İş yükü | Control plane'de (`mastersSchedulable`) | Worker'larda |
| Ingress hedefi | `master0..2` | `worker0..N` |
| DNS | Worker kayıtları yok | Hepsi |
| Asgari kaynak (resmî) | 3 × (4 vCPU, 16 GB, 100 GB) | + N × (2 vCPU, 8 GB, 100 GB) |
| Kurs dosyası | `lab-18-09/*.compact.yaml` | `lab-18-08/*.ha.yaml` |
| Sonradan büyüme | Worker eklenebilir (`oc adm node-image`); compact'tan çıkınca Ingress havuzunu değiştirin | Worker eklenir |

**İkinci gün worker ekleme akışı** (`nodes-nodes-adding-node-iso.adoc`):

```text
DNS'e yeni node A + PTR ─► (worker ise) HAProxy Ingress havuzuna ekle ─► oc adm node-image create ─► ISO ile aç
   ─► oc adm node-image monitor --ip-addresses <ip> ─► bekleyen CSR'lar ─► oc adm certificate approve ─► node Ready
```

## 8. UPI akışı: bootstrap node (D16)

```mermaid
sequenceDiagram
    autonumber
    participant W as Helper<br/>(openshift-install, httpd, HAProxy)
    participant B as bootstrap .19<br/>(geçici)
    participant C as master0..2
    participant N as worker0..1
    W->>W: create manifests → mastersSchedulable: false (3 + N)
    W->>W: create ignition-configs → *.ign, auth/ (12 saat içinde kullan)
    W->>W: *.ign → /var/www/html/ocp (curl + sha512sum)
    B->>W: canlı ISO + coreos-installer --ignition-url=…/bootstrap.ign
    Note over B: Geçici etcd + control plane<br/>machine config server :22623
    C->>W: coreos-installer …/master.ign
    C->>B: HAProxy :22623/:6443 üzerinden kaynakları al
    W->>B: wait-for bootstrap-complete ✓
    W->>W: bootstrap'ı HAProxy ve DNS'ten çıkar, kapat
    N->>W: coreos-installer …/worker.ign
    W->>C: oc get csr → istemci, sonra sunucu CSR'larını onayla
    W->>C: wait-for install-complete ✓
```

| Adım | Komut | Agent-based'de karşılığı |
|---|---|---|
| Manifest'ler | `openshift-install create manifests` | İç (ajan) |
| Ignition | `openshift-install create ignition-configs` | ISO'nun içinde |
| Dosya sunumu | httpd + `curl`/`sha512sum` | Gerekmez |
| RHCOS'u diske yazma | `coreos-installer install --ignition-url=…` | Ajan yazar |
| Bootstrap | Ayrı makine; sonra siz kaldırırsınız | Rendezvous host |
| CSR | `oc adm certificate approve` (siz) | Ajan |
| Hata | `openshift-install gather bootstrap --dir … --bootstrap … --master …` | `agent-gather` |

Kaynak: research §6; `installing/installing_bare_metal/upi/installing-bare-metal.adoc`, `modules/installation-user-infra-generate-k8s-manifest-ignition.adoc`, `modules/installation-user-infra-machines-pxe.adoc`. Bare metal UPI'de `Machine`/`MachineSet` manifest'lerini silme adımı yoktur (o adım vSphere, Nutanix gibi platformlara özgüdür); yalnızca `mastersSchedulable` kontrol edilir. Ignition sertifikaları 24 saatte dolar; belge 12 saat içinde kullanmayı önerir.

**Ağdan açılış (PXE/iPXE) zinciri** (LAB-18-05):

```text
Makine (ağ kartı ROM'u) ──DHCPDISCOVER──► dnsmasq (rezervasyon: MAC → IP, host adı)
   ◄── DHCPOFFER (IP, ağ geçidi, DNS, "açılış dosyası") ──
Klasik PXE: TFTP :69 ──► undionly.kpxe (BIOS) / ipxe-snponly-x86_64.efi (UEFI) ──► iPXE ──DHCP (seçenek 175)──►
iPXE ──HTTP :8080──► betik (.ipxe) ──► vmlinuz + initrd + rootfs ──► RHCOS canlı ortamı
   Agent-based: agent create pxe-files → boot-artifacts/ (bootArtifactsBaseURL ile aynı adres)
   UPI: coreos print-stream-json → kernel / initramfs / rootfs + coreos.inst.* çekirdek argümanları
```

## 9. T6 — Agent-based ↔ Assisted ↔ UPI

| Ölçüt | Agent-based Installer | Assisted Installer (SaaS) | UPI bare metal |
|---|---|---|---|
| Arayüz | `openshift-install agent …` + iki YAML | Hybrid Cloud Console (web) | `openshift-install create …` + elle adımlar |
| Girdi | `install-config.yaml`, `agent-config.yaml` (veya ZTP manifest'leri) | Konsol formları | `install-config.yaml` |
| Açılış ortamı | Agent ISO veya PXE dosyaları | Discovery ISO | RHCOS canlı ISO veya PXE + Ignition |
| Assisted Service | Rendezvous host'ta (geçici) | Red Hat bulutunda | Yok |
| Bootstrap | Rendezvous host üstlenir | Bir host üstlenir | Ayrı geçici makine |
| İnternet | Gerekmez (mirror registry ile) | Gerekir | Gerekmez (mirror registry ile) |
| Host doğrulaması | ISO öncesi dosya doğrulaması + Assisted Service doğrulamaları + TUI | Konsolda görsel, host başına | Yok; sizin ön kontrolünüz |
| RHCOS'u diske yazma | Ajan | Ajan | Siz (`coreos-installer`) |
| CSR onayı | Ajan | Ajan | Siz |
| DNS / yük dengeleyici | Sizin (V2) veya VIP (V1) | Sizin veya VIP (konsol seçeneği; **doğrulanmalı**) | Sizin |
| Platformlar | `baremetal`, `vsphere`, `nutanix`, `external`, `none` | **doğrulanmalı** (ürün belgesine erişilemedi) | `none` (kursta) |
| Topolojiler | SNO, compact, HA (3–5 CP), iki node + arbiter, TNF | SNO, compact, HA (kesin liste **doğrulanmalı**) | Compact, HA (en az 3 CP + 0 veya ≥ 2 worker) |
| Tekrarlanabilirlik | Yüksek: dosyalar sürüm kontrolünde (sırlar hariç) | Orta: tıklama; API ile otomatikleştirilebilir | Yüksek ama uzun ve hataya açık |
| Teşhis | `agent-gather`, `wait-for … --log-level=debug` | Konsoldaki olaylar ve host logları | `gather bootstrap` |
| Ne zaman | Bağlantısız saha, çok sayıda benzer kurulum, otomasyon | İlk kurulum, görsel doğrulama isteyen ekip, internetli saha | Desteklenen otomasyonun karşılamadığı özel durumlar; akışı öğrenmek |
| Kursta | LAB-18-07, 08, 09 (ana yol) | LAB-18-10 | LAB-18-14 (plan düzeyi) |

Kaynaklar: `understanding-agent-install.adoc`, `validations-before-agent-iso-creation.adoc`, `installing-ocp-agent-gather-log.adoc`, `installing-on-prem-assisted.adoc`, research §5–§6. Assisted Installer SaaS'ın 5.0 desteği ve ücret durumu **doğrulanmadı**.

## 10. `ENV-07 (tek host)` libvirt yerleşimi (D17)

Fiziksel sunucu bulmadan önce aynı planın tek büyük bir Linux host'unun içinde provası. Ayrıntılar ve komutlar: [`environments/ENV-07-three-node-compact/single-host-libvirt.md`](../../environments/ENV-07-three-node-compact/single-host-libvirt.md).

```mermaid
flowchart TB
    ADM["Sizin bilgisayarınız<br/>SSH SOCKS tüneli"]
    subgraph HOST["Linux host (RHEL 10) — KVM / libvirt"]
        subgraph NET["libvirt ağı ocp-lab · köprü virbr-ocp · 192.168.100.1<br/>NAT + libvirt DNS (üst çözücü) · DHCP yok"]
            HLP["helper VM .10<br/>2 vCPU · 4 GiB · 40 GiB<br/>named · chronyd · httpd · haproxy"]
            M0["ocp-master0 .11<br/>MAC 52:54:00:00:64:11"]
            M1["ocp-master1 .12<br/>…:64:12"]
            M2["ocp-master2 .13<br/>…:64:13"]
            W0["ocp-worker0 .21<br/>…:64:21 (yalnız HA)"]
            W1["ocp-worker1 .22<br/>…:64:22 (yalnız HA)"]
        end
        ISO["agent.x86_64.iso<br/>(helper'da üretilir, host'a kopyalanır,<br/>her node'a CD olarak takılır)"]
        DISK["/var/lib/libvirt/images<br/>qcow2, seyrek, 120 GiB/node"]
    end
    INET["İnternet"]
    ADM --> HOST
    NET -- "NAT" --> INET
    ISO -.-> M0 & M1 & M2 & W0 & W1
    DISK -.-> M0 & M1 & M2 & W0 & W1
```

| Konu | `ENV-07 (tek host)` | `ENV-08` (fiziksel) | `ENV-04 (GCP VM)` (SNO köprü) |
|---|---|---|---|
| Helper | Ayrı RHEL 10 VM (`.10`) | Ayrı makine (`.10`) | Host'un kendisi; `.10` libvirt köprüsünde ikinci adres |
| Üst çözücü | libvirt DNS `192.168.100.1` (örnek dosyalar değişmeden) | Sahanın DNS'i | VM'in çözücüsü (Google Cloud meta veri sunucusu); libvirt DNS kapalı |
| DHCP | Yok (statik NMState) | Sahaya bağlı; ikinci DHCP açılmaz | Yok |
| MAC adresleri | `agent-config` örneklerindekiyle aynı (`52:54:00:00:64:xx`) | Sunucuların gerçek MAC'leri | `52:54:00:00:64:30` |
| Kök disk | `/dev/vda` | `/dev/disk/by-path/…`, seri no veya WWN | `/dev/vda` |
| ISO'yu takma | `virt-install --disk …,device=cdrom` | BMC sanal medya veya USB | Aynı (`virt-install`) |
| Destek | Deneysel; bulut host'ta desteklenmiyor | Desteklenen | Deneysel — desteklenmiyor |

**Neden bu düzen:** Ağ, adlar, MAC'ler ve dosyalar `ENV-08` ile aynıdır; burada çalışan her `agent-config.yaml`, yalnızca MAC, NIC adı ve kök disk değiştirilerek fiziksel sahaya taşınır.

## 11. 4.22 ile 5.0 arasındaki farklar

Bu modülün mimarisi (DNS, yük dengeleme, port matrisi, Agent-based akışı, komutlar, `AgentConfig` `v1beta1`, UPI adımları) iki sürümde **aynıdır**; ilgili belge modülleri `diff` ile karşılaştırıldı. Farklar:

| Konu | 4.22 | 5.0 |
|---|---|---|
| Varsayılan node işletim sistemi | RHCOS 9.8 (`osImageStream: rhel-9`) | RHCOS 10.2 (`rhel-10`) |
| ISO öncesi TNF doğrulaması | Fencing kimliğinde `hostName` zorunlu | `hostName` veya `macAddress`; MAC eşleşmezse eksik host kaydı oluşur (uyarı) |
| `understanding-agent-install.adoc` | — | IBM Z için host başına 24 GB bellek notu |
| RHCOS 9.x | Varsayılan | Kullanımdan kaldırıldı (5.3'te çıkarılması planlı); 9.x + 10.2 karışık node desteklenmez |

Hangi sürümün kurulacağını hangi `openshift-install` programını çalıştırdığınız belirler (M16 LAB-16-02).

## 12. Slayt tasarımı için notlar

| Diyagram | Slayt bölümü | İnfografik önerisi |
|---|---|---|
| D10 | S1 | Raf çizimi: helper üstte, üç control plane ortada (biri "rendezvous" rozetli), iki worker altta; kablolar tek anahtara; BMC ağı kesikli |
| D11 | S2 | Helper kutusu dört renkli servis dilimi (DNS mavi, NTP yeşil, HTTP gri, HAProxy turuncu); her dilimden node'lara oklar ve port etiketleri |
| D12 | S2 | İki sütunlu "telefon rehberi": solda ad → IP, sağda IP → ad; PTR'ı unutulan satır kırmızı |
| D13 | S5 | Zaman çizelgesi: ISO → TUI → kayıt (8090) → doğrulama → diske yazma → yeniden başlatmalar (rendezvous en son) → bootstrap-complete → install-complete; bekleme süresi bandı |
| D14 | S3 | Yan yana iki şerit; V1'de "VIP balonu" node'lar arasında yüzer, V2'de helper bir trafik polisi |
| D15 | S8 | İki kart; compact'ta her node'da dört katman (etcd/API/router/uygulama), HA'da katmanlar ayrılmış |
| D16 | S10 | D13 ile aynı zaman çizelgesi biçimi; Agent-based'in otomatikleştirdiği adımlar soluk, UPI'de siz yapıyorsunuz diye vurgulu |
| T6 | S9 | Üç sütunlu karşılaştırma kartı; "internet gerekir mi" satırı vurgulu |
| D17 | Ortam / S7 | İç içe kutular: host ⊃ libvirt ağı ⊃ 6 VM; ISO ve disk simgeleri |

## 13. Kaynaklar

2026-12-08 tarihinde okundu. OpenShift belgeleri: `https://github.com/openshift/openshift-docs/blob/<dal>/modules/<dosya>`, `<dal>` = `enterprise-4.22` veya `enterprise-5.0`.

- Agent-based: `understanding-agent-install.adoc`, `agent-install-networking.adoc`, `agent-install-dns-none.adoc`, `agent-install-load-balancing-none.adoc`, `agent-host-roles.adoc`, `agent-install-ipi-install-root-device-hints.adoc`, `agent-configuration-parameters.adoc`, `installation-bare-metal-agent-installer-config-yaml.adoc`, `validations-before-agent-iso-creation.adoc`, `installing-ocp-agent-boot.adoc`, `installing-ocp-agent-tui.adoc`, `installing-ocp-agent-verify.adoc`, `installing-ocp-agent-gather-log.adoc`, `pxe-assets-ocp-agent.adoc`
- Ağ ve UPI: `installation-network-user-infra.adoc`, `installation-dns-user-infra.adoc`, `installation-load-balancing-user-infra.adoc`, `installation-user-infra-machines-pxe.adoc`, `installation-process-details.adoc`, `ipi-install-network-requirements.adoc`, `nw-osp-configuring-external-load-balancer.adoc`
- İkinci gün: `nodes/nodes/nodes-nodes-adding-node-iso.adoc`, `adding-node-iso-yaml.adoc`
- Assisted: `installing/installing_on_prem_assisted/installing-on-prem-assisted.adoc`; <https://github.com/openshift/assisted-service>
- Installer kaynak kodu: `data/data/agent/systemd/units/` — <https://github.com/openshift/installer/tree/release-5.0/data/data/agent/systemd/units>
- Kurs dosyaları: `labs/files/` (helper dosyaları, `install-config`/`agent-config` örnekleri), `scripts/m18/`
- Ortam kılavuzları: [`ENV-08`](../../environments/ENV-08-physical-bare-metal/README.md), [`ENV-07 (tek host)`](../../environments/ENV-07-three-node-compact/single-host-libvirt.md), [`ENV-04 (GCP VM)`](../../environments/ENV-04-local-sno/gcp-vm.md)
