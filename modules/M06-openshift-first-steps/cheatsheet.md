# M06 — OpenShift ile İlk Adımlar: Hızlı Not Sayfası

Yazdırılabilir tek sayfa. Yalnızca M06'da öğretilen komutları ve yolları içerir (OpenShift 4.22 ve 5.0; doğrulama: 2026-12-08). Token ve kubeconfig içeriği sırdır; paylaşılmaz.

## 1. Giriş, kimlik ve bağlam (context)

```bash
eval $(crc oc-env)                                            # ENV-01 VM'de oc'yi PATH'e ekle
oc version --client ; oc version                              # yalnızca istemci; istemci + sunucu sürümü
read -rs OC_TOKEN                                             # token'ı gizli oku (geçmişe yazma)
oc login --token="$OC_TOKEN" --server=https://API:6443        # token ile giriş (ENV-00 Sandbox)
unset OC_TOKEN                                                # değişkeni bellekten sil
oc login -u developer https://api.crc.testing:6443            # kullanıcı/parola ile giriş (ENV-01)
oc login https://API:6443 --web                               # tarayıcıyla giriş (yerel HTTP callback)
oc whoami ; oc whoami --show-server                           # aktif kullanıcı; API sunucusu
oc whoami --show-context ; oc whoami --show-console           # aktif context; Web Console adresi
oc config get-contexts ; oc config use-context AD             # bağlamları listele; bağlam değiştir
oc config rename-context ESKI_AD YENI_AD                      # uzun bağlam adını kısalt
oc config view --minify                                       # etkin bağlamın özeti (token gizli)
history | grep 'sha256[~]'                                    # bash: geçmişte token kaldı mı kontrol et
history 1 | grep 'sha256[~]'                                  # zsh: geçmişte token kaldı mı kontrol et
oc logout                                                     # token'ı sunucudan ve kubeconfig'ten sil
```

> **Uyarı:** `oc whoami -t` ve `oc config view --raw` token'ı ekrana basar; ekran paylaşımında çalıştırmayın. `oc` ve `kubectl` aynı `~/.kube/config` dosyasını okur.

## 2. Projeler ve proje rolleri

```bash
oc projects ; oc project ; oc project -q                      # projeleri listele; etkin proje; yalnızca ad
oc project PROJE_ADI                                          # etkin projeyi değiştir
oc new-project lab06-a --display-name="Ad" --description="Not" # yeni proje oluştur ve ona geç (ENV-01)
oc get project AD -o yaml ; oc get namespace AD               # aynı nesne, iki API görünümü
oc get rolebindings                                           # projedeki rol bağlamalarını listele
oc get rolebindings -o 'custom-columns=AD:.metadata.name,ROL:.roleRef.name,KIME:.subjects[*].name' # özet tablo
oc describe rolebinding.rbac admin                            # bağlamanın rol ve kullanıcı ayrıntısı
oc adm policy add-role-to-user view KULLANICI -n PROJE        # projede rol ver (en az yetki)
oc adm policy remove-role-from-user view KULLANICI -n PROJE   # verilen rolü kaldır
oc delete project PROJE_ADI                                   # projeyi ve içindeki her şeyi sil (dikkat!)
```

| Rol | Ne yapabilir | Ne yapamaz |
|---|---|---|
| `admin` | Projedeki nesneleri ve rol bağlamalarını yönetir | Proje kotasını değiştiremez |
| `edit` | Çoğu iş yükünü oluşturur, değiştirir, siler | Rol ve rol bağlamalarını göremez/değiştiremez |
| `view` | Çoğu nesneyi yalnızca okur | Hiçbir şeyi değiştiremez; rol bağlamalarını göremez |

## 3. Kaynak inceleme, YAML, `jsonpath` ve `custom-columns`

```bash
oc status ; oc status --suggest                               # proje özeti; sorun önerileriyle
oc get pods -l app=web -o wide                                # etiketle süz; IP ve NODE sütunları
oc get deployment web -o yaml ; oc get pods -o name           # tam YAML; yalnızca tür/ad
oc get pods -w                                                # değişiklikleri canlı izle (Ctrl+C çıkış)
oc get deployment,service,route -l app=web                    # birden çok türü tek komutta listele
oc get pods -o jsonpath='{.items[*].spec.containers[*].image}{"\n"}' # belirli alanı çek
oc get pods -o 'custom-columns=AD:.metadata.name,NODE:.spec.nodeName,IMAGE:.spec.containers[0].image' # özel tablo
oc describe pod POD_ADI ; oc describe deployment AD           # özet, koşullar ve en altta Events
oc get events --sort-by=.lastTimestamp                        # olayları zaman sırasına göre listele
oc explain route.spec.to                                      # alan açıklamasını cluster şemasından oku
oc api-resources --api-group=route.openshift.io               # OpenShift API grubundaki türleri listele
oc api-resources --namespaced=false                           # cluster kapsamlı türleri listele
```

> **Not:** `oc get all` bir kategoridir; `ConfigMap`, `Secret`, `PersistentVolumeClaim`, `RoleBinding` ve `ServiceAccount` türlerini göstermez.

## 4. Loglar ve container içine erişim

```bash
oc logs POD_ADI ; oc logs -f POD_ADI                          # container logu; canlı izle
oc logs POD_ADI --previous                                    # önceki çökmüş container'ın logu (CrashLoopBackOff)
oc logs POD_ADI -c CONTAINER_ADI --tail=20                    # çok container'lı Pod'da belirli container
oc logs deployment/AD ; oc logs -f bc/AD                      # Deployment Pod logu; BuildConfig build logu
oc rsh POD_ADI ; oc rsh -c web POD_ADI                        # container'da etkileşimli kabuk (/bin/sh)
oc exec POD_ADI -- id ; oc exec -it POD_ADI -- sh             # tek komut çalıştır; etkileşimli kabuk
```

## 5. Katalog, uygulama, Route, ölçekleme ve temizlik

```bash
oc get imagestream httpd -n openshift                         # paylaşımlı builder ImageStream'ini kontrol et
oc new-app httpd~https://github.com/sclorg/httpd-ex.git --name=hello-httpd -l app=hello-httpd # S2I uygulama
oc expose service/hello-httpd -l app=hello-httpd              # Service için Route oluştur
oc start-build hello-httpd                                    # yeni build tetikle
oc get builds ; oc get bc,build,is,routes -l app=hello-httpd  # build ve Route zincirini listele
oc get endpointslices -l kubernetes.io/service-name=AD        # Service'in yönlendirdiği Pod IP'leri
oc scale deployment/AD --replicas=2                           # kopya sayısını değiştir
oc apply -f dosya.yaml                                        # manifest uygula
oc delete all -l course-lab=lab-06-04                         # all kategorisindeki etiketli kaynakları sil
oc delete configmap -l course-lab=lab-06-04                   # all dışındaki ConfigMap'leri ayrıca sil
oc get secret | grep hello-httpd                              # kalan webhook Secret'larını kontrol et
```

## 6. Yetki ve kota sorgulama (`can-i`, `ResourceQuota`, `LimitRange`)

```bash
oc auth can-i create deployments ; oc auth can-i list nodes   # işlemi denemeden yetkiyi sor (yes/no)
oc auth can-i create projectrequests                          # yeni proje talep edebilir miyim
oc auth can-i list pods -n openshift-console                  # başka projede yetki sor
oc auth can-i create pods --subresource=exec                  # alt kaynak yetkisi sor
oc auth can-i --list                                          # etkin projede izinli tüm işlemler
oc describe quota ; oc describe limitrange                    # Used/Hard kotalar; varsayılan istek/limit
oc get appliedclusterresourcequota ; oc describe appliedclusterresourcequota # cluster düzeyi nesne kotaları
```

`401 Unauthorized` = kimlik doğrulanamadı (`oc login`) · `403 Forbidden` = yetki yok (veya `exceeded quota` = kota dolu).

## 7. Modül betikleri (`scripts/m06/*`)

```bash
bash scripts/m06/preflight.sh [--context CTX] [--expect-user USER] # salt okunur lab öncesi ortam kontrolü
bash scripts/m06/seed-mini-project.sh                              # mini proje ön izleme (varsayılan dry-run)
bash scripts/m06/seed-mini-project.sh --apply                      # mini proje iş yüklerini projeye kur
bash scripts/m06/seed-mini-project.sh --delete                     # mini proje iş yüklerini temizle
```

## 8. ENV-00 vs ENV-01 ve Web Console (4.19+ birleşik görünüm)

| Konu | ENV-00 — Developer Sandbox | ENV-01 — OpenShift Local (GCP VM) |
|---|---|---|
| Kullanıcı ve proje | Red Hat hesabınız · tek proje (`<KULLANICI>-dev`), `edit` + `rbac-edit` | `developer` (proje açar, `admin`) · `kubeadmin` (yalnızca gözlem) |
| Yeni proje / kota | Yeni proje yok · `ResourceQuota` + `LimitRange` + 12 saat idling | `oc new-project` çalışır · projede varsayılan kota yok |
| Giriş / kapanış | Token ile giriş · 30 gün · ücretsiz | `-u developer` · oturum sonu: `crc stop` → GCP VM durdur (`TERMINATED`) |

**Web Console menüleri (4.22 ve 5.0):** Görünümler 4.19'dan beri birleşiktir (Developer görünümü varsayılan kapalı). **Workloads → Topology** · **Ecosystem → Software Catalog** · **Home → Projects / Search / Events / API Explorer** · **+** (Import YAML / Git / Container images) · **?** → **Command line tools / About** · Kullanıcı menüsü → **Copy login command**.
