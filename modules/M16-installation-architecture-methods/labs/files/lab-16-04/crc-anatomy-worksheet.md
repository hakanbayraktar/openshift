# OpenShift Local Anatomi Çalışma Sayfası (LAB-16-04)

Bu sayfa, LAB-16-04'te OpenShift Local'da gözlemlediklerinizi gerçek bir OpenShift cluster'ındaki karşılıklarıyla eşlemeniz içindir. Kopyasını `~/m16/lab-16-04/` altına alıp doldurun. **Parola, token, özel anahtar, pull secret içeriği, GCP proje kimliği veya IP adresi yazmayın.**

- **Tarih:**
- **OpenShift Local sürümü / OpenShift sürümü:**
- **Ortam:** `ENV-01 (GCP VM)` / `ENV-01 (yerel)`

## 1. Dosya düzeni (Adım 1)

| OpenShift Local'daki yol | Ne işe yarıyor | Sır mı? | Gerçek kurulumdaki karşılığı |
|---|---|---|---|
| `~/.crc/crc.json` | | | |
| `~/.crc/crc.log` | | | (ör. kurulum dizinindeki `.openshift_install.log`) |
| `~/.crc/cache/` | | | |
| `~/.crc/machines/crc/kubeconfig` | | | |
| `~/.crc/machines/crc/kubeadmin-password` | | | |
| `~/.crc/machines/crc/developer-password` | | | |
| `~/.crc/machines/crc/id_ed25519` | | | |
| `~/.kube/config` (`crc-admin`, `crc-developer` bağlamları) | | | |

## 2. Bundle meta verisi (Adım 2)

| Alan | Değer | Gerçek cluster'da nereden gelir? |
|---|---|---|
| `clusterInfo.openshiftVersion` | | |
| `clusterInfo.clusterName` | | `install-config.yaml` → |
| `clusterInfo.baseDomain` | | `install-config.yaml` → |
| `clusterInfo.appsDomain` | | |
| `buildInfo.openshiftInstallerVersion` | | |
| `nodes[].kind` | | `controlPlane` / `compute` replicas |

Bu bulgular "OpenShift Local bir kurulum değil, önceden kurulmuş bir görüntüdür" cümlesini nasıl destekliyor? (2–3 cümle)

## 3. libvirt'teki VM (Adım 3)

| Gözlem | Değer | `crc config` ile aynı mı? | Gerçek bare metal karşılığı |
|---|---|---|---|
| Domain adı ve durumu | | — | |
| vCPU | | | |
| Bellek | | | |
| Disk dosyası | | — | |
| (İsteğe bağlı) Diskin backing file'ı | | — | |
| libvirt ağları | | — | |

## 4. Adlar, portlar ve API yolu (Adım 4)

| Gerçek cluster'da | OpenShift Local'da (gözleminiz) |
|---|---|
| `api.<cluster>.<alan>` → API yük dengeleyici :6443 | |
| `api-int.<cluster>.<alan>` (yalnız iç) | |
| `*.apps.<cluster>.<alan>` joker DNS → Ingress yük dengeleyici :443/:80 | |
| DNS sunucusu (`dig` yanıt verir) | |
| Yük dengeleyici sağlık kontrolü `/readyz` | |
| 22623 machine config server (yalnız iç) | |

`getent hosts` ile `dig` neden farklı yanıt veriyor? (1–2 cümle)

API isteğinin yolu (ad → adres → host'taki dinleyici → CRC VM): 

## 5. Kimlikler (Adım 5)

| Kimlik | Nasıl doğrulanır (parola/token/sertifika) | Nerede saklanır | Yetki | Gerçek cluster'daki karşılığı ve yaşam döngüsü |
|---|---|---|---|---|
| `kube:admin` | | | | |
| `developer` | | | | |
| `system:admin` | | | | |

## 6. Sorularım ve beklenmedik gözlemler

-
