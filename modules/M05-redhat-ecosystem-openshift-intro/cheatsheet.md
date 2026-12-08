# M05 — Red Hat Ekosistemi ve OpenShift'e Giriş: Hızlı Not Sayfası

Yazdırılabilir tek sayfa. Koşullar 2026-12-07'de doğrulanmıştır; ürün adları ve koşullar sık değişir, güncel hal resmî sayfadadır. Fiyat yoktur.

## Hangisi ne?

| Ad | Ne | Upstream / not |
|---|---|---|
| RHEL | Genel amaçlı sunucu işletim sistemi (`dnf`, `systemd`) | Fedora → CentOS Stream → RHEL |
| RHCOS | OpenShift node işletim sistemi; değişmez, cluster güncellemesiyle gelir (MCO) | Node'a elle paket/yama yok |
| SCOS / FCOS | OKD node işletim sistemi (güncel: SCOS) / Fedora tabanlı kardeş | Topluluk |
| OpenShift (OKE · OCP · Platform Plus · OVE) | Kendi yönettiğiniz Kubernetes platformu paketleri | OCP = Kubernetes + OKD'nin ürün hali |
| OKD | OpenShift'e güç veren topluluk dağıtımı | Deneme sürümü **değil**; destek yok |
| ROSA · ARO | AWS / Azure üzerinde yönetilen OpenShift (Red Hat dahil işletir) | Hizmet + altyapı ücreti |
| OpenShift Virtualization | VM'ler Kubernetes kaynağı olarak (Operator) | KubeVirt; OpenShift aboneliğine dahil |
| RHV | Eski sanallaştırma ürünü | 4.4 ömür sonu: 2026-08-31 |
| Developer Sandbox · OpenShift Local | Öğrenme ortamları (ENV-00 · ENV-01), üretim değil | 30 gün paylaşımlı · tek node yerel |

## Ücretsiz mi?

| Durum | Örnekler |
|---|---|
| Ücretsiz | Red Hat hesabı, Developer programı, Sandbox (30 gün, kart yok, telefon doğrulaması), OpenShift Local indirmesi, `oc`/`kubectl`, UBI image'ları (`registry.access.redhat.com`) |
| Ücretsiz, bireysel | Developer Subscription for Individuals: yalnızca bireyler, 16 sistem, 1 yıl (yenilenir), kendi kendine destek, kurum adına kullanılmaz |
| Değerlendirme | OCP, OVE, RHEL: 60 gün, kendi kendine destek, 90 gün bekleme. Windows Server 2025 (Microsoft): 180 gün |
| Abonelik | OCP, OKE, Platform Plus, ticari RHEL |
| Topluluk (destek yok) | OKD, Fedora, CentOS Stream, AlmaLinux, Rocky, upstream Kubernetes/KubeVirt |
| Ücretli hizmet | ROSA, ARO, kursun GCP VM'i |

Ekipler için: Developer Subscription for Teams (uygun Red Hat müşterisi kurumlara, ek ücret olmadan). Deneme bitişindeki davranış ve sınıf kullanımı: doğrulanmadı.

## Portaller: ne nerede?

| Site | Ne için |
|---|---|
| `console.redhat.com` | Cluster Manager, **pull secret**, OpenShift Local ve kurulum programı indirmeleri |
| `access.redhat.com` | Bilgi bankası, yaşam döngüsü, destek vakası, abonelikler, registry service account |
| `catalog.redhat.com` | Sertifikalı image ve yazılım, image sağlık notu |
| `developers.redhat.com` | Developer programı, RHEL ISO, Sandbox |
| `docs.redhat.com` | Ürün belgeleri (4.22 ve 5.0) |

Registry: `registry.access.redhat.com` kimlik doğrulamasız (UBI) · `registry.redhat.io` giriş veya registry service account ister.

## Pull secret güvenliği

- Bir paroladır (`auths`: `cloud.openshift.com`, `quay.io`, `registry.connect.redhat.com`, `registry.redhat.io`).
- Repoya, sohbete, e-postaya, ekran görüntüsüne, `evidence/` dosyasına girmez.
- Ev dizininde, izin `600`, git çalışma ağacının dışında. `cat` ile basmayın.
- Yardım isterken hata mesajını paylaşın, dosyayı asla. Sızarsa: Red Hat'in pull-secret yenileme makalesiyle yenisini isteyin (`access.redhat.com/solutions/6992996`).
- OKD'de Red Hat pull secret'ı ile OpenShift'e özgü içerik çekmek koşullara aykırıdır.

## Kubernetes ile OpenShift

| Konu | Kubernetes | OpenShift |
|---|---|---|
| CLI | `kubectl` | `oc` (`kubectl` komutları + `oc login`, `oc new-project`) |
| Çalışma alanı | `Namespace` | `Project` |
| Dışa açma | `Ingress` + ayrı denetleyici | `Route` + yerleşik HAProxy router (Ingress'ten Route üretir) |
| Güvenlik | Pod'u imajdaki kullanıcıyla (çoğunlukla root) çalıştırır | SCC `restricted-v2`: rastgele UID, `gid=0`; root isteyen Pod reddedilir |
| Arayüz, build, registry | Çekirdekte yok | Web Console, `BuildConfig`/S2I/`ImageStream`, yerleşik registry |
| Kimlik, izleme, Operator | Ayrı kurulur | OAuth sunucusu, izleme yığını, OLM + software catalog hazır |
| Node OS | Herhangi bir Linux | RHCOS |

M04 manifest'leri OpenShift'te değişmeden çalışır. `restricted-v3` (4.20+) `hostUsers: false` ister; sıradan Pod'a `restricted-v2` uygulanır.

## İlk `oc` komutları (LAB-05-02)

```bash
eval $(crc oc-env)                                          # oc'yi PATH'e ekle (ENV-01)
oc login -u developer https://api.crc.testing:6443          # developer olarak giriş
oc whoami ; oc version                                      # kullanıcı; istemci/sunucu sürümü
oc new-project lab05 ; oc project                           # proje oluştur; hangi projedeyim
oc apply -f web-deploy.yaml -f web-svc.yaml                 # K8s manifest'i değişmeden uygula
oc rollout status deployment/web --timeout=180s             # hazır olana dek bekle
oc get pods -l app=web -o wide                              # Pod'ları listele
oc exec "$POD" -- id                                        # Pod hangi UID ile çalışıyor
oc get pod "$POD" -o jsonpath='{.spec.containers[0].securityContext.runAsUser}{"\n"}'   # SCC'nin yazdığı UID
oc get pod "$POD" -o jsonpath='{.metadata.annotations.openshift\.io/scc}{"\n"}'         # uygulanan SCC
oc get project lab05 -o jsonpath='{.metadata.annotations.openshift\.io/sa\.scc\.uid-range}{"\n"}'  # UID aralığı
oc apply -f web-route.yaml ; oc get route web               # Route oluştur / adresi gör
oc get projects                                             # Project nesneleri
oc api-resources --api-group=route.openshift.io             # OpenShift'e özgü API grupları (project/build/image.openshift.io de)
oc delete -f web-route.yaml -f web-svc.yaml -f web-deploy.yaml ; oc delete project lab05   # temizlik (önce oc whoami, oc project)
uname -m                                                    # makine mimarisi (indirme sayfaları için)
```

> **Hatırlatma:** Lab'da `kubeadmin` değil `developer` kullanın. `Warning: would violate PodSecurity` hata değildir. SCC'yi gevşetmek (`anyuid`) varsayılan çözüm değildir. Pull secret'ı paylaşmayın.
