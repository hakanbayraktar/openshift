# Devir Kaydı — `<CLUSTER_ADI>` — `<YYYY-AA-GG>`

Bu şablon, LAB-18-11 Adım 9'daki devir kaydının boş hâlidir. Cluster'ı işletim ekibine veya müşteriye teslim ederken doldurursunuz. Üst tablo labdaki `{ … } > ~/m18/lab-18-11/devir-kaydi.md` bloğuyla otomatik üretilebilir; alt bölümleri elle doldurursunuz.

> **Uyarı:** Bu dosyaya **hiçbir sır yazılmaz**: parola, token, pull secret, kubeconfig içeriği, `.openshift_install.log` satırı, SSH özel anahtarı. Kimlik bilgileri için yalnızca **nerede saklandığı** ve **kimin sorumlu olduğu** yazılır. Dosyayı doldurduktan sonra labdaki `grep -niE 'password|token|pullSecret|BEGIN CERTIFICATE|client-key-data'` denetimini çalıştırın.

## Cluster özeti

| Alan | Değer |
|---|---|
| API adresi | `https://api.<CLUSTER_ADI>.<BASE_DOMAIN>:6443` |
| Web console | `https://console-openshift-console.apps.<CLUSTER_ADI>.<BASE_DOMAIN>` |
| Sürüm / kanal | `<X.Y.Z>` / `<stable-X.Y>` |
| Kurulum yöntemi | Agent-based / Assisted Installer / UPI |
| Topoloji | 3 + N / compact (3 node) / SNO |
| Platform | `None` / `BareMetal` |
| Yük dengeleyici | V2 HAProxy (helper `<HELPER_IP>`) / V1 VIP (`apiVIPs`, `ingressVIPs`) |
| Ingress alanı | `apps.<CLUSTER_ADI>.<BASE_DOMAIN>` |
| Makine ağı | `<MACHINE_CIDR>` |
| Pod / Service ağı | `<CLUSTER_NETWORK_CIDR>` / `<SERVICE_NETWORK_CIDR>` |
| Control plane node sayısı | `<3>` |
| Yalnızca worker node sayısı | `<2>` |
| Image registry | `Removed` (bare metal varsayılanı) / `Managed` |
| Kurulum tarihi | `<YYYY-AA-GG>` |

## Node envanteri

| Ad | Rol | IP | MAC | Disk | Konum (raf / hipervizör) |
|---|---|---|---|---|---|
| `master0` | control plane | `<IP>` | `<MAC>` | `<AYGIT>` | `<KONUM>` |
| `master1` | control plane | `<IP>` | `<MAC>` | `<AYGIT>` | `<KONUM>` |
| `master2` | control plane | `<IP>` | `<MAC>` | `<AYGIT>` | `<KONUM>` |
| `worker0` | worker | `<IP>` | `<MAC>` | `<AYGIT>` | `<KONUM>` |
| `worker1` | worker | `<IP>` | `<MAC>` | `<AYGIT>` | `<KONUM>` |

Kaynak: LAB-18-01 envanter çalışma sayfası (`labs/files/common/inventory-worksheet.md`).

## Kanıtlar

- `cluster-validate.sh` çıktısı: `~/m18/lab-18-11/cluster-validate.txt` (`<tarih saat>`), sonuç: `<N passed, N warnings, 0 failed>`
- `oc adm wait-for-stable-cluster`: başarılı, süre: `<dk>`
- ClusterOperator'lar: hepsi `Available=True`, `Progressing=False`, `Degraded=False` (`<tarih saat>`)
- Bekleyen CSR: `<0>`

## Kimlik bilgileri (yalnızca konum)

| Kimlik | Saklandığı yer | Sorumlu (rol) |
|---|---|---|
| `auth/kubeconfig` | `<parola yöneticisi / kasa adı>` | `<rol>` |
| `kubeadmin` parolası | `<parola yöneticisi / kasa adı>` | `<rol>` |
| `.openshift_install.log` (parola içerir) | `<kasa adı>` veya silindi (`<tarih>`) | `<rol>` |
| Pull secret | `<kasa adı>` | `<rol>` |
| Node SSH özel anahtarı | `<kasa adı>` | `<rol>` |

## Bilinen durumlar

- Image registry `Removed`: bare metal için beklenen durum; kalıcı depolama eklenince `Managed` yapılacak.
- `<diğer bilinen durum ve açıklaması>`

## İlk hafta yapılacaklar

- [ ] Kimlik sağlayıcı (identity provider) yapılandırması; bir kullanıcıya `cluster-admin`; o kullanıcıyla giriş denemesi; **ardından** `oc delete secret kubeadmin -n kube-system` (M10, M31)
- [ ] etcd yedeği ve geri yükleme provası (M19, M35)
- [ ] Image registry depolaması
- [ ] İzleme ve uyarı yönlendirme (alıcılar, kanal)
- [ ] Güncelleme kanalı ve bakım penceresi kararı (M19)
- [ ] Sertifika ve ilk 24 saat kuralı tamamlandı mı (kurulumdan sonraki ilk gün cluster kapatılmadı)
- [ ] `<diğer madde>`

## Altyapı bağımlılıkları

| Bileşen | Nerede | Not | Sorumlu (rol) |
|---|---|---|---|
| DNS (`api`, `api-int`, `*.apps`, A + PTR) | helper `<HELPER_IP>` / kurumsal DNS | Tek arıza noktası mı? | `<rol>` |
| NTP | helper / kurumsal NTP | | `<rol>` |
| Yük dengeleyici (6443, 22623, 443, 80) | helper HAProxy / VIP | Tek arıza noktası mı? | `<rol>` |
| DHCP / PXE (kullanıldıysa) | helper / kurumsal | Kurulumdan sonra gerekli mi? | `<rol>` |
| İnternet veya mirror registry | `<adres>` | Bağlantısız ise registry yedeği | `<rol>` |
| Güvenlik duvarı kuralları | `<cihaz>` | Port matrisi: `labs/files/common/port-matrix.md` | `<rol>` |

## Teslim

| | Ad / rol | Tarih | Onay |
|---|---|---|---|
| Teslim eden | `<ad, rol>` | `<YYYY-AA-GG>` | `<imza / kayıt no>` |
| Teslim alan | `<ad, rol>` | `<YYYY-AA-GG>` | `<imza / kayıt no>` |
