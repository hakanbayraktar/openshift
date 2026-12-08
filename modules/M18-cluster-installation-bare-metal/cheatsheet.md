# M18 — Bare Metal Kurulum: Hızlı Not Sayfası

Yazdırılabilir tek sayfa. Yalnızca M18 labında öğretilen komutlar. Örnek değerler kurs planındandır (`192.168.100.0/24`, `ocp.lab.example.com`). Sır içermez.

## Helper servisleri ve portlar (V2: HAProxy helper'da)

| Servis | Birim | Port | Not |
|---|---|---|---|
| DNS | `named` (veya `dnsmasq`; ikisi birden olmaz) | 53 UDP+TCP | `api`, `api-int`, `*.apps`, A + PTR |
| NTP | `chronyd` | 123 UDP | `allow 192.168.100.0/24` |
| HTTP | `httpd` | 8080 TCP | HAProxy 80/443'ü tuttuğu için; `mod_ssl` kurulmaz |
| Yük dengeleyici | `haproxy` | 6443, 22623, 80, 443 TCP | L4; API'de oturum kalıcılığı yok; istatistik `127.0.0.1:9000` |
| DHCP/PXE (isteğe bağlı) | `dnsmasq` | 67 UDP, 69 UDP | Yalnızca izole ağda; ikinci DHCP açılmaz |
| Assisted Service | rendezvous host | **8090 TCP** | Host'lardan master0'a; LB'den geçmez; helper açmaz |

`22623` yalnızca makine ağına açılır (dışarıya asla). Hedefler: 6443 ve 22623 → control plane (sağlık: `/readyz`); 443/80 → worker (compact'ta `master0..2`).

## DNS kayıtları (V2)

| Kayıt | Tür | Hedef |
|---|---|---|
| `api.ocp.lab.example.com` | A + PTR | `192.168.100.10` (HAProxy) |
| `api-int.ocp.lab.example.com` | A + PTR | `192.168.100.10` |
| `*.apps.ocp.lab.example.com` | A (joker; PTR yok) | `192.168.100.10` |
| `master0..2` / `worker0..1` | A + PTR | `.11–.13` / `.21–.22` |
| `bootstrap` | A + PTR | `.19` (yalnızca UPI) |

V1 (VIP): `api`, `api-int` → API VIP; `*.apps` → Ingress VIP. Ters bölge: `100.168.192.in-addr.arpa`. etcd SRV kaydı gerekmez. Seri numarasını (`YYYYMMDDnn`) her değişiklikte artırın.

```bash
dig @192.168.100.10 api.ocp.lab.example.com +short     # ileri sorgu (api-int ve rastgele *.apps için de)
dig @192.168.100.10 -x 192.168.100.11 +short           # PTR sorgusu
dig @192.168.100.10 quay.io +short                     # dış ad özyinelemesi
sudo named-checkzone lab.example.com /var/named/lab.example.com.zone   # bölge dosyasını denetle
sudo rndc reload lab.example.com                       # bölgeyi yükle (seriyi artırdıktan sonra)
```

## NTP, HTTP, güvenlik duvarı, SELinux

```bash
chronyc sources -v ; chronyc tracking                  # zaman kaynakları; sapma
sudo chronyc clients                                   # node'lar helper'dan zaman alıyor mu
curl -sI http://192.168.100.10:8080/ocp/hello.txt | head -n 1   # httpd 200 mü
sudo firewall-cmd --permanent --add-port=22623/tcp ; sudo firewall-cmd --reload   # port aç ve etkinleştir
sudo firewall-cmd --list-all                           # etkin kurallar (--zone="${ZONE}" gerekebilir)
getenforce ; getsebool haproxy_connect_any             # SELinux enforcing kalır
sudo setsebool -P haproxy_connect_any=1                # HAProxy 6443/22623 için belgelenmiş çözüm (SELinux'u kapatmayın)
sudo restorecon -Rv /var/www/html/ocp                  # httpd 403: dosya bağlamını düzelt
sudo ausearch -m avc -ts recent                        # SELinux reddini oku
```

## HAProxy denetimi

```bash
sudo haproxy -c -f /etc/haproxy/haproxy.cfg && echo CONFIG-OK     # CONFIG-OK görmeden reload yok
sudo systemctl reload haproxy
sudo ss -ltnp | grep haproxy                           # 6443 22623 80 443 9000 dinleniyor mu
curl -s 'http://127.0.0.1:9000/stats;csv' | cut -d, -f1,2,18     # sunucu durumları (kurulumdan önce DOWN normaldir)
```

## Dosyalar: önemli alanlar

| `install-config.yaml` (cluster) | `agent-config.yaml` (host'lar, `v1beta1`) |
|---|---|
| `controlPlane.replicas` = etcd üye sayısı | `rendezvousIP` (bir `master` host'u) |
| `compute[0].replicas` = beklenen worker | `hosts[]`: `hostname`, `role`, MAC (`interfaces`) |
| `platform: none` (SNO'da zorunlu) / `baremetal` + `apiVIPs`, `ingressVIPs` | `rootDeviceHints` (`by-path`, seri no, WWN) |
| `machineNetwork` (`10.88.0.0/16` ile çakışmaz) | `networkConfig` (NMState), `additionalNTPSources` |
| pull secret, SSH anahtarı, `proxy`; bağlantısızda `additionalTrustBundle`, `imageDigestSources` | `metadata.name` yok sayılır; kayıt sayısı ≤ replikaların toplamı |

Girdi dosyaları ISO üretiminde **tüketilir**: önce yedek. ISO, pull secret ve sertifika taşır: sırdır.

## Kurulum komutları

```bash
cp -p ~/ocp-install/ocp/install-config.yaml ~/ocp-install/ocp/agent-config.yaml ~/ocp-install/backup/
openshift-install agent create image --dir ~/ocp-install/ocp --log-level=info           # agent.x86_64.iso + auth/
openshift-install agent create cluster-manifests --dir ~/ocp-install/preview            # iki dosyadan manifest önizlemesi
openshift-install agent create pxe-files --dir <dizin>                                  # ISO yerine ağdan açılış dosyaları
openshift-install agent wait-for bootstrap-complete --dir ~/ocp-install/ocp --log-level=info   # rendezvous host bitirdi mi
openshift-install agent wait-for install-complete --dir ~/ocp-install/ocp --log-level=info     # tüm ClusterOperator hazır
ssh core@<node-ip> agent-gather -O >agent-gather.tar.xz                                 # başarısız kurulumda teşhis paketi
```

Akış: aynı ISO → `rendezvousIP` host Assisted Service başlatır → ajanlar `:8090` kaydolur → diğerleri diske yazıp yeniden başlar → rendezvous host en son yeniden başlar → CVO.

## Kurulum sonrası ve CSR

```bash
export KUBECONFIG=~/ocp-install/ocp/auth/kubeconfig
oc get clusterversion ; oc get nodes -o wide           # AVAILABLE=True; hepsi Ready
oc get clusteroperators ; oc get machineconfigpools    # hepsi True/False/False; UPDATED=True
oc get csr --no-headers | awk '$NF=="Pending"'         # bekleyen CSR (kurulumda ajan onaylar)
oc adm certificate approve <CSR_ADI>                   # UPI / ikinci gün: önce istemci, sonra sunucu CSR
oc adm node-image create ; oc adm node-image monitor --ip-addresses <adresler>   # ikinci gün worker ekleme
```

Yeni node: DNS A + PTR, (worker ise) HAProxy 443/80 havuzu, güvenlik duvarı.

## Sık hata imzaları

| Belirti | İlk şüpheli |
|---|---|
| TUI: release image denetimi kırmızı | DNS özyineleme (`quay.io`), ağ geçidi, proxy, pull secret |
| Host'lar kaydolmuyor | `:8090` engelli, yanlış `rendezvousIP`, MAC uyuşmuyor |
| Node `localhost` adıyla açıldı | PTR yok/yanlış; `hostname` alanı boş |
| `bootstrap-complete` zaman aşımı | `api-int`/22623, DNS, saat, disk |
| Console açılmıyor, `oc` çalışıyor | `*.apps` kaydı veya Ingress havuzu (compact: `master0..2`) |
| `x509 … not yet valid` | Saat (`chronyc tracking`, `timedatectl`) |
| `named`/`dnsmasq` açılmıyor | İkisi de 53'ü istiyor; yalnızca biri |
| HAProxy `cannot bind socket` | Port dolu veya `haproxy_connect_any` kapalı |
| httpd 403 | Dosya bağlamı (`restorecon`) |
| `agent create image`: dosya bulunamadı | Girdi dosyaları tüketildi; yedekten geri koyun |
| `agent create image`: `nmstatectl` yok | `sudo dnf install /usr/bin/nmstatectl` |
| Ignition/sertifika 24 saat | Dosyaları üretildikten sonra 12 saat içinde kullanın; yeni cluster'ı ilk gün kapatmayın |

> **Uyarı — `kubeadmin` parolası:** `wait-for install-complete` parolayı terminale ve `.openshift_install.log` dosyasına açık metin yazar. Log, `auth/`, ISO, pull secret ve `install-config.yaml` sırdır: repoya, ekrana, destek kaydına eklenmez. Yalnızca maskelenmiş kopya paylaşılır: `sed -E 's/(password: )"[^"]*"/\1"<REDACTED>"/' .openshift_install.log >openshift_install.masked.log`. Kimlik sağlayıcısı kurulunca `kubeadmin` kaldırılır.

> **Not — Önizleme:** Mirror registry for Red Hat OpenShift 3.0.0 Teknoloji Önizlemesidir (GA hattı 2.0.x). Bağlantısız kurulum: `oc-mirror` v2, yerel NTP/DNS. Helper'da SELinux'u kapatmayın. Helper (V2) tek arıza noktasıdır.
