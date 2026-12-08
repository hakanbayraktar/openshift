# Kurulum Envanteri Çalışma Sayfası

Bu sayfa LAB-18-01'de doldurulur: her makinenin adını, rolünü, adresini ve kurulum bilgilerini tek yerde toplarsınız. Değerler sonra `cluster.env`, DNS bölge dosyaları ve `agent-config.yaml` dosyasına aynen taşınır. İlk satırlar kursun örnek planıdır (`cluster.env.example`); kendi sahanızın değerlerini boş satırlara yazın.

> **Uyarı:** Bu sayfaya parola, BMC kimlik bilgisi veya pull secret yazmayın. BMC parolası ayrı ve güvenli bir yerde tutulur.

## 1. Cluster kimliği

| Alan | Örnek plan | Sizin planınız |
|---|---|---|
| Cluster adı (`metadata.name`) | `ocp` | |
| Temel alan adı (`baseDomain`) | `lab.example.com` | |
| Topoloji | 3 control plane + 2 worker | |
| Yük dengeleme varyantı | V2 — helper'da HAProxy | |
| Rendezvous host | `master0` (`192.168.100.11`) | |

## 2. Düğüm envanteri

| Ad (FQDN) | Rol | IP | Kurulum NIC'inin MAC'i | RHCOS NIC adı | Kök disk (kalıcı tanım) | BMC adresi |
|---|---|---|---|---|---|---|
| `helper.lab.example.com` | Helper | `192.168.100.10` | — | — | — | — |
| `master0.ocp.lab.example.com` | Control plane, rendezvous | `192.168.100.11` | `52:54:00:00:64:11` | `enp1s0` | `/dev/vda` | — |
| `master1.ocp.lab.example.com` | Control plane | `192.168.100.12` | `52:54:00:00:64:12` | `enp1s0` | `/dev/vda` | — |
| `master2.ocp.lab.example.com` | Control plane | `192.168.100.13` | `52:54:00:00:64:13` | `enp1s0` | `/dev/vda` | — |
| `worker0.ocp.lab.example.com` | Compute | `192.168.100.21` | `52:54:00:00:64:21` | `enp1s0` | `/dev/vda` | — |
| `worker1.ocp.lab.example.com` | Compute | `192.168.100.22` | `52:54:00:00:64:22` | `enp1s0` | `/dev/vda` | — |
| | | | | | | |
| | | | | | | |

> **Not:** `/dev/vda` sanal makine diskidir. Fiziksel sunucuda `/dev/disk/by-path/…`, seri numarası veya WWN kullanın; açılıştan açılışa değişen `/dev/sda` gibi adlara güvenmeyin.

## 3. Ağ blokları

| Blok | Örnek plan | Sizin planınız | Çakışma denetlendi mi? |
|---|---|---|---|
| Makine ağı (`machineNetwork`) | `192.168.100.0/24` | | |
| Ağ geçidi | `192.168.100.1` | | |
| Pod ağı (`clusterNetwork`) | `10.128.0.0/14`, `hostPrefix: 23` | | |
| Service ağı (`serviceNetwork`) | `172.30.0.0/16` | | |
| Podman varsayılan ağı (çakışmamalı) | `10.88.0.0/16` | — | |

## 4. DNS kayıtları

Joker kayıt dışındaki her A kaydının bir PTR karşılığı olmalıdır.

| Kayıt | Tür | V2 hedefi (örnek) | Sizin hedefiniz |
|---|---|---|---|
| `api.<cluster>.<alan>` | A + PTR | `192.168.100.10` | |
| `api-int.<cluster>.<alan>` | A + PTR | `192.168.100.10` | |
| `*.apps.<cluster>.<alan>` | A (joker) | `192.168.100.10` | |
| Her node | A + PTR | `.11–.13`, `.21–.22` | |

## 5. Helper servisleri

| Servis | Örnek değer | Sizin değeriniz |
|---|---|---|
| DNS sunucusu | `192.168.100.10` (BIND) | |
| Üst DNS (yönlendirici) | `192.168.100.1` | |
| NTP sunucusu | `192.168.100.10` (chronyd) | |
| HTTP dosya sunucusu | `http://192.168.100.10:8080/ocp` | |
| firewalld bölgesi (makine ağı arayüzü) | `public` | |

Port gereksinimleri için: [`port-matrix.md`](port-matrix.md).
