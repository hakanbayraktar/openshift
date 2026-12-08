# M16 — Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum: Hızlı Not Sayfası

Yazdırılabilir tek sayfa. Bilgiler OpenShift 4.22.24 / 5.0.3 ve OpenShift Local 2.64.0 / 2.65.0 için 2026-12-08 tarihinde doğrulanmıştır. Fiyat ve sır içermez.

## Kurulum varlık zinciri ve akış

```text
release image + pull secret + kararlarınız ─► install-config.yaml (tüketilir!) ─► manifests/ ─► Ignition (*.ign, 24s / öneri 12s)
bootstrap (geçici etcd + CP, :6443/:22623) ─► kalıcı CP ×3 ─► CVO + etcd Operator (×3) ─► bootstrap kapatılır ─► worker'lar + Operator'lar
```

- Her `openshift-install` ikilisi tek bir release image digest'ine sabitlidir. 4.22 varsayılan RHCOS: `rhel-9` (9.8); 5.0 varsayılan RHCOS: `rhel-10` (10.2).
- Bağlantısız (disconnected) kurulum: `oc-mirror` v2 (`oc adm release mirror` kullanımdan kaldırıldı) + `install-config.yaml` içinde `additionalTrustBundle` ve `imageDigestSources` (`imageContentSources` kullanımdan kaldırıldı).

## Yöntemler ve sorumluluk

| Yöntem | Altyapı | RHCOS yazımı | Bootstrap | Bağlantısız | Ne zaman |
|---|---|---|---|---|---|
| **IPI** | Installer (bare metal'de ağ/sunucu siz, OS BMC ile) | Installer | Ayrı (installer siler) | Mümkün | Desteklenen bulut (M17), BMC'li bare metal |
| **UPI** | Siz (DNS, LB, HTTP, makineler, CSR onayı) | Siz (`coreos-installer`) | Ayrı (siz çıkarıp kapatırsınız) | Mümkün | Tam denetim, özel kurum süreçleri |
| **Agent-based (ABI)** | Siz (DNS, isteğe bağlı LB, makineler) | Ajan (ISO) | Rendezvous host (CP'lerden biri) | **Tasarlandı** | Bağlantısız ortam, dosya tabanlı tekrarlanabilir kurulum |
| **Assisted** | Siz | Ajan (discovery ISO) | CP host'larından biri | SaaS: hayır (kurum içi: MCE ile) | İnternete bağlı veri merkezi, web arayüzü |
| **ROSA / ARO / HCP** | Sağlayıcı / yönetim cluster'ı | Yönetilen | `openshift-install` yok (ROSA/ARO) | Modele bağlı | Yönetilen hizmet veya çok sayıda cluster |

## Topoloji ve asgari kaynaklar (4.22 = 5.0)

| Topoloji | Makineler | HA | Not / asgari |
|---|---|---|---|
| **OpenShift Local** | 1 VM (önceden kurulmuş bundle) | Yok | 4 vCPU / 10,5 GB (10752 MiB) / 35 GB (`openshift` preset); üretim değil |
| **SNO** | 1 (CP + worker, etcd ×1) | Yok | 4 vCPU / 16 GB / 120 GB (ABI öneri: 8 vCPU); uç şube, lab |
| **İki node + fencing (TNF)** | 2 CP + BMC fencing | Var | 4.22/5.0 GA; `baremetal`, `external`, `none`; ABI öneri 4 vCPU / 16 GB / 120 GB |
| **İki node + arbiter** | 2 CP + 1 küçük arbiter (**3 makine**) | Var | 4.22/5.0 GA; arbiter ABI öneri 2 vCPU / 8 GB / 50 GB (iş yükü yok) |
| **Compact** | 3 CP (iş yükü + router), 0 worker | Var | Ingress LB hedefi CP node'larıdır; ABI öneri 8 vCPU / 16 GB / 120 GB |
| **HA (3+N)** | 3 CP + ≥2 worker (UPI'de 1 worker yok) | Var | Rol asgarisi: Bootstrap/CP 4 vCPU/16 GB/100 GB · Compute 2/8/100 (300 IOPS) |

etcd disk p99 fsync ≤ **10 ms** · Quorum: `⌊n/2⌋ + 1` (1→0, 2→0, 3→1, 5→2 kayıp tolere eder).

## Birinci gün (Day-1) ↔ İkinci gün (Day-2) kararları

| Birinci gün (kurulum anında sabitlenir — sonradan zor/imkânsız) | İkinci gün (kurulum sonrası işletim) |
|---|---|
| `metadata.name` + `baseDomain` (`api`, `api-int`, `*.apps`) | Kimlik sağlayıcısı (OAuth/IdP) ve `kubeadmin` kaldırma |
| `machineNetwork`, `clusterNetwork` (`hostPrefix`), `serviceNetwork` | Worker node ekleme / `MachineSet` ölçekleme |
| `platform` türü (`aws`, `baremetal`, `none`) ve ağ varyantı (`apiVIPs`/`ingressVIPs` ↔ harici LB) | `MachineConfig` ile node yapılandırması, Operator ve depolama ekleme |
| Topoloji (`controlPlane.replicas`), `osImageStream`, mirror (`additionalTrustBundle`, `imageDigestSources`) | `oc adm upgrade` yükseltme, etcd yedekleme, izleme/uyarı |

## Uç noktalar, DNS ve yük dengeleyici

| Ad | Kullanım | Port / Katman | Hedef ve not |
|---|---|---|---|
| `api.<c>.<a>` | Dış (`oc`, CI/CD) ve iç API | `6443` (L4 TCP, `/readyz`) | Control plane (+ kurulumda bootstrap; bitince çıkarılır) |
| `api-int.<c>.<a>` | **Yalnızca cluster içi** | `6443`, `22623` (L4 TCP) | Control plane (+ bootstrap); **`22623` dışarıya açılmaz** |
| `*.apps.<c>.<a>` | Uygulama, Web Console, OAuth | `443`, `80` (L4 TCP) | Router node'ları (HA: worker; compact: CP); joker A/AAAA |

Kendi altyapınızda her node için A/AAAA + **PTR** (CSR ve host adı için). etcd SRV kaydı 4.4+'ta gerekmez. Tekil `apiVIP`/`ingressVIP` 4.21+'da kullanımdan kaldırıldı.

## Komutlar (yalnızca M16)

**Installer ve release doğrulama (LAB-16-02)**
```bash
sha256sum --ignore-missing -c sha256sum.txt                        # indirilen arşivlerin SHA-256 doğrulaması
./openshift-install version                                        # ikilinin sabitlendiği release image digest'i
./openshift-install coreos print-stream-json                       # gömülü varsayılan RHCOS akışı ve canlı ISO adresi
./openshift-install explain installconfig                          # install-config.yaml üst düzey alanları (v1)
./openshift-install explain installconfig.platform                 # desteklenen platform türlerini listele
./openshift-install create manifests --dir <dizin>                 # manifest üret (install-config.yaml tüketilir)
./openshift-install create ignition-configs --dir <dizin>          # Ignition (*.ign) ve auth/ üret (24 saat geçerli)
./openshift-install agent create image --dir <dizin>               # Agent-based Installer ISO üret (M18)
```

**OpenShift Local (`crc`) kurulum, ayar, sürüm geçişi ve yaşam döngüsü (LAB-16-03, LAB-16-06)**
```bash
crc version ; crc status                                           # etkin sürüm; VM ve OpenShift durumu (daemon'dan)
crc config view ; crc config get memory                            # ayarlı değerler (~/.crc/crc.json); tek anahtar
crc config set cpus 6 ; crc config set memory 24576 ; crc config set disk-size 80  # kaynak ayarları (stop+start sonrası etkin)
crc config set pull-secret-file ~/pull-secret.txt                  # pull secret dosya yolu (mod 600, git dışı)
crc setup --check-only                                             # değişiklik yapmadan host ön kontrolleri
crc start ; crc stop                                               # instance aç/oluştur (~4–25 dk); düzgünce kapat
crc delete -f ; crc delete --clear-cache                           # instance'ı sil (önbellek kalır); önbellekle birlikte sil
crc cleanup                                                        # YIKICI: setup'ı geri alır VE instance'ı siler
ln -sfn ~/.local/bin/crc-2.64.0 ~/.local/bin/crc                   # sürüm geçişi: stop → delete -f → bağ → setup → start
eval $(crc oc-env) ; crc console --credentials                     # eşleşen oc'u PATH'e ekle; parolaları göster (ekran paylaşma!)
```

**Host, libvirt, ağ ve ad çözümü inceleme (LAB-16-04, LAB-16-06)**
```bash
virsh -c qemu:///system list --all ; virsh -c qemu:///system dominfo crc   # libvirt VM durumu; vCPU ve bellek
getent hosts api.crc.testing ; dig +short api.crc.testing          # /etc/hosts (127.0.0.1) ↔ DNS (CRC'de boş beklenir)
ss -tlnp | grep -E ':(6443|443|80|2222)\b'                         # 6443/2222: 127.0.0.1 · 80/443: * (tüm arayüzler)
systemctl --user status crc-daemon.service                         # user-mode ağ ve port yönlendirme servisi
curl -sk https://api.crc.testing:6443/readyz                       # API sağlık kontrolü (ok beklenir)
timedatectl ; grep -cwE 'vmx|svm' /proc/cpuinfo ; ls -l /dev/kvm   # saat eşitliği; donanım sanallaştırma ve KVM
```

**Tek node içi inceleme — cluster-admin (LAB-16-05)**
```bash
oc login -u kubeadmin https://api.crc.testing:6443 ; oc whoami     # cluster-admin girişi (kube:admin)
KUBECONFIG=~/.crc/machines/crc/kubeconfig oc whoami                # kırık cam sertifika kimliği (system:admin)
oc get nodes -o wide ; oc get clusterversion ; oc get co           # node rolleri; CVO sürümü; ClusterOperator durumu
oc debug node/"$NODE" -- chroot /host ls -l /etc/kubernetes/manifests       # statik Pod manifest'leri (salt okunur)
oc rsh -n openshift-etcd -c etcdctl "$ETCD_POD" etcdctl member list -w table  # tek üyeli etcd doğrulaması
oc get infrastructure cluster -o jsonpath='{.status.platformStatus.type}{"\n"}'  # platform türü (CRC'de None)
oc get machinesets -A ; oc get machines -A ; oc adm upgrade        # Machine API yok; yükseltme kanalı yok
```

**M16 betikleri (`scripts/m16/`)**
```bash
bash scripts/m16/crc-inspect.sh [--no-cluster]                     # salt okunur 7 katmanlı sağlık raporu (sır okumaz)
bash scripts/m16/break-crc.sh hosts|daemon|version|random [--confirm]  # LAB-16-06 geri alınabilir arıza planı / uygula
bash scripts/m16/restore-crc.sh [--show | --apply [--restart-vm]]  # sağlık denetimi / arızayı geri al ve doğrula
```

> **Güvenlik ve ağ uyarısı:** `~/.crc/machines/crc/` içindeki 4 dosya (`kubeconfig`, `kubeadmin-password`, `developer-password`, `id_ed25519`), `~/.kube/config`, `pull-secret`, `install-config.yaml`, `*.ign` ve `auth/` **sırdır** — repoya, ekran görüntüsüne veya `evidence/` içine girmez. User-mode ağda `80`/`443` host'un tüm arayüzlerinde (`*`) dinlenir; bulut VM'inde dış erişimi engelleyen bulut güvenlik duvarıdır, 80/443/6443'ü internete açmayın.
