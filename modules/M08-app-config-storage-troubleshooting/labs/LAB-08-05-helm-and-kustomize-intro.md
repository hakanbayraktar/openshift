# LAB-08-05 — Helm ve Kustomize'a Giriş

Bu labda önceki dört labda `oc` komutlarıyla adım adım kurduğunuz uygulamayı siler ve `notes-app`'in üç bileşenini (ön yüz, API, veritabanı) önce tek bir Helm komutuyla, sonra Kustomize overlay'leriyle yeniden kurarsınız. Helm'in revizyon ve geri alma özelliğini, Kustomize'ın ortam farklarını nasıl yamaladığını ve iki aracın ConfigMap değişikliğine farklı tepkisini karşılaştırırsınız.

| | |
|---|---|
| **Modül** | M08 — Uygulama Yapılandırması, Kalıcı Veri ve Temel Sorun Giderme |
| **Seviye** | Seviye 1 |
| **Süre** | ~35 dk (+ iki build turu için ~10 dk bekleme) |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM; yerel kurulum ikincil) |
| **Gerekli yetki** | developer (kendi projeniz) |
| **Öğrenci başına ortam** | Kendi Sandbox projesi veya kendi OpenShift Local'ı; Helm CLI'ın kurulu olduğu bir terminal |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Helm CLI'ı Red Hat'in aynasından **kurabileceksiniz**.
- Bir Helm chart'ını `helm template` ile kurmadan **inceleyebilecek**, `helm install/upgrade/rollback/uninstall` ile bir release'in yaşam döngüsünü **yönetebileceksiniz**.
- `oc kustomize` ile iki overlay'in farkını **gösterebilecek**, `oc apply -k` ile bir overlay'i **uygulayabileceksiniz**.
- ConfigMap içeriği değişince Helm chart'ının Pod'ları neden kendiliğinden yenilediğini, Kustomize yamasının ise neden yenilemediğini **açıklayabileceksiniz**.
- Helm ile Kustomize arasında bir iş için **seçim yapıp gerekçelendirebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 5 dk (Helm CLI ödev olarak kurulduysa 1 dk) · **Bölüm A:** 5 dk · **Bölüm B (Helm):** 13 dk + ~5 dk build · **Bölüm C (Kustomize):** 12 dk + ~5 dk build · **Temizlik:** 2 dk · Challenge (isteğe bağlı): 20 dk

## Ön Koşullar

- [ ] Ders notunun 5.7 ve 5.8 bölümlerini okudunuz.
- [ ] Kurs reposu `~/openshift` dizininde ve güncel (`git -C ~/openshift pull`). Komutların çalıştığı makine, `oc`'nin çalıştığı makinedir: ENV-01'de GCP VM, ENV-00'da kendi bilgisayarınız.
- [ ] `notes-db` Secret'ı projenizde var (LAB-08-01). Yoksa Adım 3'teki komutla oluşturacaksınız.
- [ ] Helm CLI kurulu (Adım 1; eğitmeniniz bunu ders öncesinde ödev olarak vermiş olabilir).
- [ ] Ön kontrol:

```bash
oc whoami
oc project -q
oc get deployment
oc get secret notes-db
ls ~/openshift/applications/notes-app/deploy/helm/notes-app ~/openshift/applications/notes-app/deploy/kustomize/overlays
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ENV-01, LAB-08-04 sonrası; VM'deki ev dizini yolu `/home/kullaniciadi` olarak gizlendi):**

![LAB-08-05 ön kontrol](images/LAB-08-05-on-kontrol.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Elle kurulmuş `notes-api` ve `notes-db` çalışıyor.
2. **2 numaralı çerçeve** — `notes-db` Secret'ı var; Helm ve Kustomize onu kullanacak.
3. **3 numaralı çerçeve** — Kustomize'ın iki overlay'i: `dev` ve `test`.

**Başlangıç durumu:** LAB-08-04 sonrası projede `oc new-app` ile kurulmuş `notes-api` (ve onun `BuildConfig`, `ImageStream`, `Service`, Route'u), elle kurulmuş `notes-db` (Deployment, Service, PVC), `notes-api` ve belki `notes-api-files` ConfigMap'leri ve `notes-db` Secret'ı vardır. LAB-08-01…04'ü yapmadıysanız Bölüm A'yı atlayın; yalnızca projenizde `notes-*` adlı nesne olmadığından emin olun (`oc get all,configmap,pvc`).

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | Helm kendi kimliğinizle kendi projenize kurar; ek izin gerekmemesi beklenir (doğrulanmalı). Helm release bilgileri Secret olarak saklanır ve Secret kotasına sayılır. Builder ImageStream'i `openshift` projesinde olmalı (M07'de kullandınız). |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Helm CLI VM'e kurulur (`~/bin`). İki build turu tek node'da sırayla çalışır. PVC'ler `Retain` ile silinse de PV'ler kalır. Adım 1–11 GCP VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0, Helm 3.22.1-95). |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | Helm CLI'ı kendi işletim sisteminize göre kurun (Adım 1). |

## Senaryo

Notlar uygulamasını şimdiye kadar yaklaşık yirmi `oc` komutuyla kurdunuz. Ekip, uygulamayı iki şekilde dağıtmayı değerlendiriyor: başka ekiplerin kendi projelerine tek komutla kurabileceği bir paket (Helm) ve kendi `dev`/`test` ortamlarının farklarını düz YAML'la yöneten bir yapı (Kustomize). Sizden ikisini de aynı projede, sırayla denemeniz ve ekibe hangisini ne için önerdiğinizi bir cümleyle yazmanız isteniyor.

---

## Adımlar

### Adım 1 — Helm CLI'ı kurun

Önce kurulu olup olmadığına bakın:

```bash
command -v helm && helm version
```

**Açıklama:** `command -v helm` Helm'in `PATH`'te olup olmadığını sorar; varsa yolunu yazar ve `helm version` sürümü gösterir. Çıktıda `Version:"v3.` veya `Version:"v4.` görüyorsanız bu adımı atlayın.

Kurulu değilse, işletim sisteminize uygun bloğu çalıştırın. Bu labda Red Hat'in Helm aynasındaki **3.22.1-95** sürümünü kullanırsınız: OpenShift 4.22 belgeleri Helm v3 ve v4'ün ikisinin de kullanılabileceğini söyler; bu sürüm klasöründe belgelerdeki kurulum yöntemine uygun tek dosyalık ikili (binary) dosyalar vardır.

**Linux (x86_64) — ENV-01 GCP VM dahil:**

```bash
mkdir -p ~/bin
curl -L -o ~/bin/helm https://mirror.openshift.com/pub/cgw/helm/3.22.1-95/helm-linux-amd64
chmod +x ~/bin/helm
helm version
```

**macOS (Apple Silicon):**

```bash
mkdir -p ~/bin
curl -L -o ~/bin/helm https://mirror.openshift.com/pub/cgw/helm/3.22.1-95/helm-darwin-arm64
chmod +x ~/bin/helm
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.zshrc
export PATH="$HOME/bin:$PATH"
helm version
```

Intel işlemcili Mac'te dosya adı `helm-darwin-amd64`'tür.

**Windows:** Tarayıcıda `https://mirror.openshift.com/pub/cgw/helm/3.22.1-95/` adresine gidin, `helm-windows-amd64.exe` dosyasını indirin, adını `helm.exe` yapıp `PATH`'teki bir klasöre koyun (M06'da `oc.exe`'yi koyduğunuz klasör uygundur).

**Açıklama:**

- `mkdir -p ~/bin`: Ev dizininizde bir `bin` klasörü oluşturur (varsa hata vermez). Yönetici yetkisi (`sudo`) gerekmez; Helm yalnızca sizin kullanıcınız için kurulur.
- `curl -L -o ~/bin/helm URL`: Dosyayı indirir. `-L` yönlendirmeleri izler (ayna sizi Red Hat'in indirme sunucusuna yönlendirir), `-o` kaydedilecek dosyanın adıdır.
- `chmod +x`: Dosyayı çalıştırılabilir yapar.
- macOS'te `~/bin` varsayılan olarak `PATH`'te olmadığı için kabuk ayar dosyasına eklenir. RHEL'de `~/bin` varsayılan `PATH`'tedir; `helm version` çalışmazsa yeni bir terminal açın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ENV-01; komutlarda `~` yerine tam yol yazıldı ve `/home/kullaniciadi` olarak gizlendi; sonuna İpucu'daki doğrulama komutları ve `file` eklendi):**

![LAB-08-05 Adım 1: Helm 3.22.1-95 kurulumu ve SHA-256 doğrulaması](images/LAB-08-05-adim-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Helm kurulu değildi: `command -v helm` hiçbir şey yazmadı.
2. **2 numaralı çerçeve** — `Version:"v3.22.1+95.el9"`: Red Hat'in derlediği 3.22.1 (`+95.el9` eki Red Hat paket numarasıdır).
3. **3 ve 4 numaralı çerçeveler** — Aynadaki `sha256sum.txt` özetiyle indirilen dosyanın özeti aynı: dosya bozulmadan indi.

> **İpucu — indirilen dosyayı doğrulamak:** Aynı klasördeki `sha256sum.txt` dosyası her dosyanın SHA-256 özetini içerir. Linux'ta: `curl -sL https://mirror.openshift.com/pub/cgw/helm/3.22.1-95/sha256sum.txt | grep 'helm-linux-amd64$'` ve `sha256sum ~/bin/helm` çıktısındaki özetler aynı olmalıdır (macOS'te `shasum -a 256`).

> **Not — Neden `latest` değil de 3.22.1-95?** Aynadaki `latest` klasörü ve büyük olasılıkla Console'daki **Command Line Tools** bağlantısı, 2026-12-08 itibarıyla daha **eski** bir 3.x sürümünü (3.20.2.4-81) gösterir. Bu lab 3.22.1-95'e sabitlenmiştir. Helm projesinin sürüm uyumu tablosuna göre 3.22.x, Kubernetes 1.34–1.37'yi kapsar; yani hem OpenShift 4.22 (Kubernetes 1.35) hem 5.0 (1.36) için uygundur. 3.20.x ise 1.32–1.35'i kapsar ve 5.0'ı kapsamaz (kaynak: <https://github.com/helm/helm-www/blob/main/versioned_docs/version-3/topics/version_skew.md>, erişim 2026-12-08). OpenShift belgeleri de kesin sürüm klasörünün kullanılmasını önerir. Red Hat Knowledgebase'deki "Helm CLI for Red Hat OpenShift compatibility matrix" makalesine erişilemedi; oradaki resmî eşleşme doğrulanamadı.

> **Not — Helm v4:** Helm v4 kullanmak isterseniz aynadaki `4.x` klasörlerinde dosyalar `.tar.gz`/`.zip` arşivi olarak gelir; arşivi açıp içindeki `helm` dosyasını `~/bin`'e koyarsınız. Bu labdaki komutların v4'te de aynı çalışması beklenir; v4 ile canlı denenmedi (doğrulanmalı).

**Doğrulama:** `helm version` bir sürüm yazıyor.

### Bölüm A — Elle kurulanları kaldırın

#### Adım 2 — Notlarınızı dışa aktarın

```bash
mkdir -p ~/m08
API_HOST=$(oc get route notes-api -o jsonpath='{.spec.host}')
CURL_OPTS=()
curl "${CURL_OPTS[@]}" -s "https://$API_HOST/api/notes" -o ~/m08/notes-export.json
cat ~/m08/notes-export.json
```

ENV-01'de `CURL_OPTS=()` yerine: `CURL_OPTS=(-k --resolve "$API_HOST:443:127.0.0.1")`.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

![LAB-08-05 Adım 2: notların dökümü](images/LAB-08-05-adim-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — LAB-08-02 ve LAB-08-04'te eklenen üç not dosyaya yazıldı.

**Açıklama:** API'nin döndürdüğü not listesini (JSON) bir dosyaya kaydeder. Adım 3'te veritabanının PVC'sini sileceksiniz; bu dosya notlarınızın tek kopyası olacak.

> **Uyarı — Kalıcı depolama yedek değildir.** PVC, Pod'lar silinip yeniden oluştuğunda veriyi korur; **PVC'nin kendisi** silindiğinde korumaz. Bu dosya da gerçek bir yedek değildir: yalnızca not metinlerinin bir dökümüdür, veritabanının şemasını ve kimliklerini geri getirmez. Gerçek yedek `pg_dump` ve geri yükleme provasıyla veya OADP ile alınır (M35).

#### Adım 3 — Eski nesneleri silin

> **Uyarı (yıkıcı işlem):** Aşağıdaki komutlar `notes-api`'yi, `notes-db`'yi ve **veritabanının PVC'sini** siler; PVC'deki notlar geri getirilemez. Önce doğru kullanıcı ve projede olduğunuzu kontrol edin. `notes-db` Secret'ı silinmez; Helm ve Kustomize onu kullanacak.

```bash
oc whoami
oc project -q
oc delete deployment,service,buildconfig,imagestream -l app=notes-api
oc delete route notes-api --ignore-not-found
oc delete configmap notes-api notes-api-files --ignore-not-found
oc delete deployment,service,pvc -l app.kubernetes.io/name=notes-db
oc get all,configmap,pvc
oc get secret notes-db
```

**Açıklama:**

- `-l app=notes-api`: `oc new-app`'in oluşturduğu her nesneye koyduğu etiket (M07). Bu etiketle Deployment, Service, BuildConfig (ve ona bağlı build'ler) ve ImageStream silinir.
- Route ve ConfigMap'ler elle oluşturuldukları için ayrıca, adlarıyla silinir.
- `-l app.kubernetes.io/name=notes-db`: LAB-08-02'de uyguladığınız manifest'lerin etiketi; veritabanının Deployment'ı, Service'i ve PVC'si silinir.
- Neden silmeniz gerekir? Helm, kendi oluşturmadığı aynı adlı bir nesneyi devralmaz ve kurulumu durdurur. Ayrıca `oc new-app`'in Deployment seçicisi (`deployment=notes-api`), chart'taki seçiciden (`app.kubernetes.io/name=notes-api`) farklıdır ve bir Deployment'ın seçicisi sonradan değiştirilemez.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

![LAB-08-05 Adım 3: elle kurulanlar silindi](images/LAB-08-05-adim-3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Veritabanının PVC'si silindi; notlar artık yalnızca Adım 2'deki dosyada.
2. **2 numaralı çerçeve** — `oc get all` OpenShift 5.0'da her seferinde `DeploymentConfig is deprecated` uyarısı yazar: `all` kısaltması `DeploymentConfig`'leri de sorgular. Uyarı bu labla ilgili değildir; görmezden gelebilirsiniz.
3. **3 numaralı çerçeve** — Yalnızca OpenShift'in her projeye koyduğu iki ConfigMap kaldı. `BuildConfig` silinince build'lerin ConfigMap'leri (`notes-api-1-ca` vb.) de gitti. Listede bir süre `Terminating` durumunda eski Pod görebilirsiniz.
4. **4 numaralı çerçeve** — `notes-db` Secret'ı silinmedi.

Proje yalnızca OpenShift'in her projeye koyduğu iki ConfigMap'i ve `notes-db` Secret'ını içermelidir. Sandbox'ta başka modüllerden kalan nesneler görüyorsanız adlarının `notes-` ile başlamadığından emin olun.

`notes-db` Secret'ı yoksa (LAB-08-01'i yapmadıysanız) şimdi oluşturun:

```bash
oc create secret generic notes-db \
  --from-literal=database-user=notes \
  --from-literal=database-password="$(openssl rand -base64 18)" \
  --from-literal=database-name=notes
```

### Bölüm B — Helm

#### Adım 4 — Kurmadan önce bakın: `helm template`

```bash
CHART=~/openshift/applications/notes-app/deploy/helm/notes-app
cat "$CHART/Chart.yaml"
helm template notes "$CHART" | grep '^kind:' | sort | uniq -c
helm template notes "$CHART" --set api.replicas=2 | grep -B3 -A3 'replicas: 2'
```

**Açıklama:**

- `CHART=…`: Chart dizinini bir kabuk değişkenine koyar; sonraki komutlar kısalır.
- `Chart.yaml`: Chart'ın adı (`notes-app`), chart sürümü (`0.1.0`) ve uygulama sürümü (`v1`).
- `helm template notes "$CHART"`: `notes` adlı bir release için şablonları varsayılan değerlerle (`values.yaml`) doldurur ve YAML'ı ekrana yazar. **Kümeye bağlanmaz, hiçbir şey kurmaz.**
- `grep '^kind:' | sort | uniq -c`: Üretilecek nesneleri türüne göre sayar.
- `--set api.replicas=2`: Tek bir değeri ezer; ikinci komut bu değişikliğin üretilen YAML'da nereye düştüğünü gösterir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; sonuna `helm lint "$CHART"` eklendi, uzun bir annotation satırı kısaltıldı):**

![LAB-08-05 Adım 4: helm template ve helm lint](images/LAB-08-05-adim-4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Chart 14 nesne üretir: 2 `BuildConfig`, 2 `ConfigMap`, 3 `Deployment`, 2 `ImageStream`, 1 `PersistentVolumeClaim`, 1 `Route`, 3 `Service`.
2. **2 numaralı çerçeve** — `--set api.replicas=2` yalnızca `notes-api` Deployment'ının `spec.replicas` alanına düştü.
3. **3 numaralı çerçeve** — `helm lint`: chart hatasız (yalnızca simge önerisi, `[INFO]`).

> **İpucu:** `helm lint "$CHART"` chart'ın yapısını ve şablonlarını denetler; kurmadan önce çalıştırmak iyi bir alışkanlıktır.

**Yorum:** Secret listede yok: chart onu bilerek oluşturmaz, `database.secretName` (`notes-db`) ile var olanı kullanır. Parola ne chart'ta ne de `values.yaml`'da bulunur.

**Doğrulama:** Nesne listesini Adım 3'te sildiklerinizle karşılaştırın: aynı uygulama, artı ön yüz.

#### Adım 5 — Kurun: `helm install`

```bash
helm install notes "$CHART"
helm list
oc get secret -l owner=helm
```

**Açıklama:**

- `helm install notes "$CHART"`: `notes` adlı release'i, `oc project -q`'nun gösterdiği projeye kurar ve **revizyon 1**'i oluşturur. Kurulumdan sonra chart'ın `NOTES.txt` dosyasındaki yönergeleri yazar.
- `helm list`: Projedeki release'leri listeler.
- `oc get secret -l owner=helm`: Helm 3 release bilgisini projede `sh.helm.release.v1.notes.v1` adlı bir Secret'ta saklar. Her revizyon bir Secret daha ekler (Sandbox'ta Secret kotasına sayılır).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; sonuna release Secret'ının etiketlerini gösteren `--show-labels` eklendi):**

![LAB-08-05 Adım 5: helm install, helm list, release Secret'ı](images/LAB-08-05-adim-5a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `REVISION: 1`; altında chart'ın `NOTES.txt` yönergeleri.
2. **2 numaralı çerçeve** — `helm list`: release `notes`, proje `lab08-notes`, durum `deployed`.
3. **3 numaralı çerçeve** — Release bilgisi `sh.helm.release.v1.notes.v1` Secret'ında; etiketleri `name=notes,owner=helm,status=deployed,version=1`.

Build'leri izleyin (iki build, toplam ~5 dk; `Ctrl+C` ile çıkın):

```bash
oc get builds -w
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; build izlemesinde her satırın başına saat eklendi; altında build'ler sürerken çalıştırılan `oc get pods`):**

![LAB-08-05 Adım 5: build'ler ve bekleme sırasında ImagePullBackOff](images/LAB-08-05-adim-5-build.png)

**Görüntüde neye bakmalısınız?**

1. **1 ve 2 numaralı çerçeveler** — İki build de yaklaşık bir dakikada `Complete` oldu (`notes-frontend` 59 sn, `notes-api` 1 dk 2 sn). Sizde image önbelleğine ve ağa göre daha uzun sürebilir.
2. **3 ve 4 numaralı çerçeveler** — Build'ler sürerken `notes-api` ve `notes-frontend` Pod'ları `ImagePullBackOff`: image henüz yok. Aşağıda açıklandığı gibi bu beklenen bir durumdur.

Build'ler sürerken başka bir terminalde `oc get pods` çalıştırırsanız `notes-api` ve `notes-frontend` Pod'larını bir süre `ImagePullBackOff` görebilirsiniz. **Bu beklenen bir durumdur:** Deployment, henüz build edilmemiş `notes-api:latest` image'ını bekler; build bitince image tetikleyicisi Deployment'ı günceller (ders notu 5.11). Gerçek bir `ImagePullBackOff`'tan farkı, build bitince kendiliğinden geçmesidir.

Build'ler `Complete` olduktan sonra:

```bash
oc get pods
FRONT_HOST=$(oc get route notes-frontend -o jsonpath='{.spec.host}')
CURL_OPTS=()
curl "${CURL_OPTS[@]}" -s "https://$FRONT_HOST/api/version"; echo
curl "${CURL_OPTS[@]}" -s -X POST -H 'Content-Type: application/json' -d '{"text":"helm ile kuruldu"}' "https://$FRONT_HOST/api/notes"; echo
echo "https://$FRONT_HOST"
```

ENV-01'de `CURL_OPTS=()` yerine: `CURL_OPTS=(-k --resolve "$FRONT_HOST:443:127.0.0.1")`.

**Açıklama:** Bu kurulumda API'nin kendi Route'u yoktur; ön yüz `/api/…` isteklerini `notes-api` Service'ine iletir (proxy). Bu yüzden API'yi ön yüzün adresi üzerinden çağırırsınız. Son komutun yazdığı adresi tarayıcıda açın (ENV-01'de M06'daki SSH tüneli ve `hosts` ayarı gerekir).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

![LAB-08-05 Adım 5: build'ler bitti, uygulama Helm ile çalışıyor](images/LAB-08-05-adim-5b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Beş Pod: iki build Pod'u `Completed`, `notes-api`, `notes-db` ve `notes-frontend` `1/1 Running`. Uygulama Pod'ları build bittikten birkaç saniye sonra doğdu (15–18 sn).
2. **2 numaralı çerçeve** — `"env": "helm"`, `"store": "postgresql"`.
3. **3 numaralı çerçeve** — Not kimliği `1`: yeni ve boş bir veritabanı.

**Doğrulama:** Beş Pod (ikisi `Completed` build Pod'u) hazır; `/api/version` → `"env": "helm"`, `"store": "postgresql"`. Not kimliği 1'den başladı: yeni ve boş bir veritabanı.

#### Adım 6 — Yükseltin: `helm upgrade`

```bash
helm upgrade notes "$CHART" --set api.replicas=2 --set appEnv=helm-v2
oc rollout status deployment/notes-api --timeout=180s
oc get deployment notes-api
helm history notes
helm get values notes
curl "${CURL_OPTS[@]}" -s "https://$FRONT_HOST/api/version"; echo
```

**Açıklama:**

- `helm upgrade notes "$CHART" --set …`: Release'i yeni değerlerle günceller; **revizyon 2** oluşur. Kopya sayısını 2'ye çıkarır ve `APP_ENV`'i `helm-v2` yapar.
- `helm history notes`: Revizyonları, durumlarını ve açıklamalarını listeler.
- `helm get values notes`: Bu release için **sizin verdiğiniz** değerleri gösterir (chart varsayılanlarını değil).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; provada `/api/version` iki kez çağrıldı ve sonuna aşağıdaki `checksum/config` komutu eklendi; `NOTES` bölümü kısaltıldı):**

![LAB-08-05 Adım 6: helm upgrade, revizyon 2](images/LAB-08-05-adim-6.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `REVISION: 2`.
2. **2 numaralı çerçeve** — `notes-api` `2/2`.
3. **3 numaralı çerçeve** — `helm history`: revizyon 2 `deployed`, `Upgrade complete`; revizyon 1 `superseded`.
4. **4 ve 5 numaralı çerçeveler** — `"env": "helm-v2"`. İki istek de aynı Pod'a düştü; sizde iki farklı `hostname` görebilirsiniz.
5. **6 numaralı çerçeve** — `checksum/config` annotation'ının değeri: ConfigMap içeriğinin SHA-256 özeti.

**Yorum:** `/api/version` artık `"env": "helm-v2"` döndürür ve iki farklı `hostname` görülebilir. ConfigMap değiştiği halde `oc rollout restart` yapmadınız; Pod'lar yine de yenilendi. Nedeni chart'taki `checksum/config` annotation'ıdır: değer değişince Pod şablonu değişir ve rollout kendiliğinden başlar (ders notu 5.7). Bunu görmek için:

```bash
oc get deployment notes-api -o jsonpath='{.spec.template.metadata.annotations.checksum/config}{"\n"}'
```

> **Uyarı:** `helm upgrade`'de `--set` ile vermediğiniz değerler chart varsayılanına döner. Bir sonraki upgrade'de yalnızca `--set appEnv=x` derseniz `api.replicas` yeniden 1 olur. Önceki değerleri korumak için `--reuse-values` veya bir values dosyası (`-f`) kullanın.

#### Adım 7 — Geri alın: `helm rollback`

```bash
helm rollback notes 1
oc rollout status deployment/notes-api --timeout=180s
helm history notes
oc get deployment notes-api
curl "${CURL_OPTS[@]}" -s "https://$FRONT_HOST/api/version"; echo
curl "${CURL_OPTS[@]}" -s "https://$FRONT_HOST/api/notes"; echo
```

**Açıklama:** `helm rollback notes 1`, revizyon 1'in manifest'lerini yeniden uygular ve bunu **yeni bir revizyon (3)** olarak kaydeder; geçmiş silinmez.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

![LAB-08-05 Adım 7: helm rollback, revizyon 3](images/LAB-08-05-adim-7.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Revizyon 3: `Rollback to 1`. Geçmiş silinmedi; 1 ve 2 `superseded`.
2. **2 numaralı çerçeve** — Kopya sayısı yeniden 1.
3. **3 numaralı çerçeve** — `"env": "helm"`.
4. **4 numaralı çerçeve** — Adım 5'te eklenen not duruyor.

**Yorum:** Kopya sayısı ve `APP_ENV` geri döndü; **not ise duruyor**. Helm rollback'i Kubernetes nesnelerini geri alır, veritabanındaki veriyi geri almaz. Bir uygulama sürümünü geri almak ile veriyi geri almak ayrı işlerdir.

#### Adım 8 — Kaldırın: `helm uninstall`

```bash
helm uninstall notes
oc get all,configmap,route
oc get pvc
oc get pvc notes-db -o jsonpath='{.metadata.annotations.helm\.sh/resource-policy}{"\n"}'
```

**Açıklama:** `helm uninstall` release'in oluşturduğu nesneleri ve release Secret'larını siler. Son komut PVC'deki `helm.sh/resource-policy` annotation'ını okur (noktalar JSONPath'te `\.` ile kaçırılır).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

![LAB-08-05 Adım 8: helm uninstall, PVC korundu](images/LAB-08-05-adim-8.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Helm, PVC'yi kaynak politikası (`resource policy`) yüzünden bıraktığını açıkça yazıyor.
2. **2 numaralı çerçeve** — PVC `Bound` durumda kaldı. (`CAPACITY` sütunu ENV-01'de istenen boyutu değil, hostpath diskinin boyutunu gösterir; LAB-08-02.)
3. **3 numaralı çerçeve** — Annotation'ın değeri `keep`.

Listede bir süre `Terminating` durumunda Pod'lar ve `DeploymentConfig` uyarısı görürsünüz (Adım 3).

**Yorum:** PVC silinmedi: chart onu `keep` politikasıyla işaretler, böylece `helm uninstall` yanlışlıkla veri silmez. Bu PVC artık Helm'e ait değil; Bölüm C'de Kustomize onu olduğu gibi kullanacak.

### Bölüm C — Kustomize

#### Adım 9 — Overlay'leri karşılaştırın

```bash
KUST=~/openshift/applications/notes-app/deploy/kustomize
cat "$KUST/overlays/dev/kustomization.yaml" "$KUST/overlays/dev/notes-api-configmap-patch.yaml"
oc kustomize "$KUST/overlays/dev" | grep '^kind:' | sort | uniq -c
diff <(oc kustomize "$KUST/overlays/dev") <(oc kustomize "$KUST/overlays/test")
```

**Açıklama:**

- `oc kustomize DİZİN`: Overlay'i base ile birleştirip sonucu ekrana yazar; kümeye dokunmaz (`helm template`'in karşılığı).
- `diff <(…) <(…)`: İki komutun çıktısını karşılaştırır (`<(…)` bash'in süreç yerine koyma özelliğidir; çıktıyı geçici bir dosya gibi verir). `<` ile başlayan satırlar `dev`'e, `>` ile başlayanlar `test`'e aittir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ENV-01):**

![LAB-08-05 Adım 9: dev overlay'i ve yaması](images/LAB-08-05-adim-9a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Overlay, `resources:` altında base'i göreli yolla gösterir.
2. **2 numaralı çerçeve** — Yama yalnızca üç anahtarı değiştirir; geri kalanı base'den gelir.

![LAB-08-05 Adım 9: oc kustomize ve dev/test farkı](images/LAB-08-05-adim-9b.png)

**Görüntüde neye bakmalısınız?**

1. **1 ve 2 numaralı çerçeveler** — ConfigMap farkı: `APP_ENV`, `LOG_LEVEL`, `MAX_NOTE_LENGTH` (`<` satırları `dev`, `>` satırları `test`).
2. **3–6 numaralı çerçeveler** — İki Deployment'ın (`notes-api` ve `notes-frontend`) kopya sayısı: 1 → 2. Nesne listesi Helm'inkiyle aynı (14 nesne).

**Yorum:** İki ortam yalnızca bilinçli farklarla ayrılır; geri kalan her satır aynı base'den gelir. Satır numaraları ve sıra sizin çıktınızda farklı olabilir.

#### Adım 10 — `dev` overlay'ini uygulayın

```bash
oc apply -k "$KUST/overlays/dev"
oc get builds -w
```

**Açıklama:** `oc apply -k DİZİN`, `oc kustomize`'ın ürettiği YAML'ı kümeye uygular. Build'ler yeniden başlar (Helm'in BuildConfig'leri silinmişti); yaklaşık 5 dk bekleyin ve `Ctrl+C` ile çıkın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; uyarının ortası kısaltıldı):**

![LAB-08-05 Adım 10: oc apply -k ve PVC uyarısı](images/LAB-08-05-adim-10a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — PVC `created` değil `configured`: Helm'den kalan PVC devralındı; eksik annotation otomatik eklendi.

![LAB-08-05 Adım 10: build'ler](images/LAB-08-05-adim-10-build.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — İki build de yaklaşık bir dakikada `Complete`. (`FROM` sütunu önce dal adını, kaynak çekildikten sonra commit'in kısa kimliğini gösterir.)

**Yorum:** PVC için çıkan uyarı beklenen bir durumdur: PVC'yi `oc apply` değil Helm oluşturdu. `oc apply` annotation'ı ekler ve PVC'yi olduğu gibi kullanır; silmez, yeniden oluşturmaz.

Build'ler bitince:

```bash
oc get pods
FRONT_HOST=$(oc get route notes-frontend -o jsonpath='{.spec.host}')
curl "${CURL_OPTS[@]}" -s "https://$FRONT_HOST/api/version"; echo
curl "${CURL_OPTS[@]}" -s "https://$FRONT_HOST/api/notes"; echo
```

ENV-01'de Route adresi aynı kaldığı için `CURL_OPTS` değişmez; değiştiyse yeniden tanımlayın.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

![LAB-08-05 Adım 10: dev çalışıyor, veri aynı](images/LAB-08-05-adim-10b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `"env": "dev"`.
2. **2 numaralı çerçeve** — Helm ile eklenen not, Kustomize kurulumunda da var.

**Doğrulama:** `"env": "dev"`; not listesinde Helm ile eklediğiniz **"helm ile kuruldu"** notu var. Uygulamayı kuran araç değişti, veri aynı PVC'de kaldı.

#### Adım 11 — `test` overlay'ine geçin ve karışık durumu gözleyin

```bash
oc apply -k "$KUST/overlays/test"
oc rollout status deployment/notes-api --timeout=180s
oc get deployment notes-api notes-frontend
oc get configmap notes-api -o jsonpath='{.data.APP_ENV}{"\n"}'
for i in $(seq 1 8); do
  curl "${CURL_OPTS[@]}" -s "https://$FRONT_HOST/api/version" | grep -o '"env": *"[^"]*"'
done | sort | uniq -c
```

**Açıklama:** `test` overlay'i kopya sayısını 2 yapar ve ConfigMap'i `APP_ENV: test` olarak günceller. Döngü, API yanıtlarındaki `env` değerlerini sayar.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; sonuna `oc get pods -l app.kubernetes.io/name=notes-api` eklendi):**

![LAB-08-05 Adım 11: test overlay'i, karışık env yanıtları](images/LAB-08-05-adim-11a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — ConfigMap `configured`, geri kalan çoğu nesne `unchanged`.
2. **2 numaralı çerçeve** — ConfigMap artık `test` diyor.
3. **3 numaralı çerçeve** — Yanıtların yarısı `dev`, yarısı `test` (4/4).
4. **4 numaralı çerçeve** — Nedeni Pod yaşlarında: `…-nw6l5` (23 sn) `dev` ortamında başlamıştı, `…-c8b6w` (7 sn) kopya sayısı artınca `test` ConfigMap'iyle doğdu. İkisinin ReplicaSet kısmı (`5677c697b4`) aynı: rollout olmadı.

Aynı anda `notes-frontend` `1/2` görünebilir; ikinci kopya henüz hazır değildir.

**Yorum:** ConfigMap `test` diyor ama yanıtların bir kısmı hâlâ `dev`: eski Pod, ConfigMap'i **başladığı anda** ortam değişkeni olarak okudu ve değişikliği görmez; yalnızca kopya sayısı arttığı için oluşan yeni Pod `test` okudu. Pod şablonu değişmediği için rollout başlamadı (ders notu 5.1.3). Helm'de bunu `checksum/config` önlüyordu; bu Kustomize yaması önlemez. Çözüm:

```bash
oc rollout restart deployment/notes-api
oc rollout status deployment/notes-api --timeout=180s
for i in $(seq 1 8); do
  curl "${CURL_OPTS[@]}" -s "https://$FRONT_HOST/api/version" | grep -o '"env": *"[^"]*"'
done | sort | uniq -c
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; sonuna `oc get deployment` eklendi):**

![LAB-08-05 Adım 11: rollout restart sonrası bütün yanıtlar test](images/LAB-08-05-adim-11b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Sekiz yanıtın sekizi `"env": "test"`.
2. **2 numaralı çerçeve** — `notes-api` 2/2, `notes-db` 1/1, `notes-frontend` 2/2.

**Doğrulama:** Bütün yanıtlar `"env": "test"`; iki `notes-api` ve iki `notes-frontend` Pod'u `1/1`.

> **Not:** Sonuç, tesadüfen ikisi de yeni başlamış Pod'lara düşerse ilk döngüde yalnızca `test` görebilirsiniz; `oc get pods -l app.kubernetes.io/name=notes-api` ile Pod yaşlarına bakın. Karışıklığı görmeseniz bile nedeni aynıdır.

#### Adım 12 — Karar notu

`~/m08/karar-notu.md` dosyasına (veya `field-notes.md`'ye) iki cümle yazın: "Başka ekiplerin kuracağı notes-app paketi için … öneririm, çünkü …" ve "Kendi dev/test ortamlarımızın farkları için … öneririm, çünkü …". Ders notu 5.8'deki tabloya bakabilirsiniz. Bu not mini projede kullanılacak.

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| Helm CLI | `helm version` | v3 veya v4 sürümü |
| Helm yaşam döngüsü | `helm history notes` (Adım 7'de) | 3 revizyon: `Install complete`, `Upgrade complete`, `Rollback to 1` |
| Veri araçtan bağımsız | `curl …/api/notes` (Adım 10) | "helm ile kuruldu" notu Kustomize kurulumunda da var |
| Overlay farkı | `diff <(oc kustomize …/dev) <(oc kustomize …/test)` | Yalnızca `APP_ENV`, `LOG_LEVEL`, `MAX_NOTE_LENGTH`, `replicas` farkları |
| Son durum | `oc get deployment`; `curl …/api/version` | `notes-api` 2/2, `notes-frontend` 2/2, `notes-db` 1/1; `"env": "test"` |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `helm: command not found` | Kurulmadı veya `~/bin` `PATH`'te değil | `ls -l ~/bin/helm`; `export PATH="$HOME/bin:$PATH"` |
| `curl` ile inen dosya çalışmıyor (`cannot execute binary file`, `exec format error`) | Yanlış mimari veya dosya bir HTML hata sayfası | `file ~/bin/helm`; doğru dosya adıyla yeniden indirin (`-L` unutulmasın) |
| `Error: INSTALLATION FAILED: rendered manifests contain a resource that already exists … exists and cannot be imported into the current release` | Bölüm A'da silinmeyen aynı adlı bir nesne | Hata mesajındaki türü ve adı silin; PVC ise önce Adım 2 |
| `Error: INSTALLATION FAILED: cannot re-use a name that is still in use` | `notes` release'i zaten var | `helm list`; `helm uninstall notes` veya `helm upgrade` |
| Pod'lar uzun süre `ImagePullBackOff` | Build başarısız oldu, image hiç oluşmadı | `oc get builds`; `oc logs bc/notes-api`; M07 build hataları |
| `notes-api` `CreateContainerConfigError` | `notes-db` Secret'ı yok | Adım 3'teki `oc create secret` komutu |
| `/readyz` `503`, API `0/1` | Veritabanı henüz açılmadı | `oc get pods`; `oc logs deployment/notes-db` |
| `notes-db` `ImagePullBackOff` | `registry.redhat.io` kimliği yok (OpenShift dışı küme) | `oc describe pod`; RB-019 |
| `oc apply -k`: `error: … field is immutable` (PVC) | PVC farklı bir boyut veya sınıfla oluşturulmuş | `oc get pvc notes-db -o yaml`; Adım 2'deki dökümü alıp PVC'yi silin |
| Adım 11'de hep `dev` | Yalnızca eski Pod yanıt veriyor veya ConfigMap güncellenmedi | `oc get configmap notes-api -o yaml`; `oc rollout restart` |
| `helm upgrade` sonrası kopya sayısı 1'e düştü | `--set` ile verilmeyen değer varsayılana döndü | `--reuse-values` veya values dosyası |

## Temizlik

> **LAB-08-06'ya devam edecekseniz** bu bölümü atlayın: LAB-08-06, projede `notes-api:latest` ImageStreamTag'inin bulunmasını bekler.

> **Uyarı (yıkıcı işlem):** `oc delete -k` **PVC'yi de siler**; notlar kalıcı olarak gider (ENV-01'de PV `Released` kalır ama siz geri alamazsınız). Saklamak istediğiniz not varsa önce Adım 2'deki gibi dışa aktarın.

```bash
oc whoami
oc project -q
oc delete -k ~/openshift/applications/notes-app/deploy/kustomize/overlays/test
oc delete secret notes-db
helm list
rm -f ~/m08/notes-export.json
```

**Açıklama:** `oc delete -k` overlay'in ürettiği listedeki her nesneyi siler (hangi overlay'le kurduğunuz önemli değil; nesne adları aynıdır). `helm list` boş olmalıdır; Bölüm B'de `helm uninstall` yapmadıysanız şimdi `helm uninstall notes` ve `oc delete pvc notes-db`.

**Temizliği doğrulama:** `oc get all,configmap,pvc,route -l app.kubernetes.io/part-of=notes-app` → `No resources found`; `oc get secret -l owner=helm` → boş.

Helm CLI'ı kaldırmak isterseniz `rm ~/bin/helm`. Kursta ileride (M29, M33) yeniden kullanılacağı için silmeniz önerilmez.

## Challenge

1. **Kendi overlay'iniz ve `configMapGenerator`:** Reponun dışında, `~/m08/kustomize/prod/` dizininde bir `prod` overlay'i yazın: `resources:` base'i göstersin (göreli yol), `notes-api` ve `notes-frontend` kopya sayısı 2 olsun, ConfigMap'i yama yerine `configMapGenerator` ile `behavior: merge` kullanarak `APP_ENV=prod`, `LOG_LEVEL=WARNING` değerleriyle üretin. `oc kustomize` çıktısında ConfigMap adının neden değiştiğini ve Deployment'taki başvurunun nasıl güncellendiğini gösterin. Bir değeri değiştirip yeniden uygulayın: `oc rollout restart` gerekmeden Pod'lar yenileniyor mu?
2. **Values dosyası:** Helm kurulumunu `--set` yerine bir values dosyasıyla yapın (`~/m08/values-dev.yaml`: `appEnv: dev-helm`, `api.replicas: 2`, `api.maxNoteLength: 300`). `helm get manifest notes` ile kümeye giden YAML'ı, `helm get values notes` ile değerleri görün. Sonra yalnızca `appEnv`'i değiştirip `--reuse-values` olan ve olmayan iki upgrade'in farkını kopya sayısında gözleyin.
3. **Dökümü geri yükleyin:** Adım 2'de dışa aktardığınız `notes-export.json` dosyasındaki not metinlerini yeni kuruluma API üzerinden geri ekleyen kısa bir kabuk döngüsü yazın. Kimlikler ve tarihler neden aynı olmuyor? Bu deney, "döküm" ile "yedek" arasındaki farkı nasıl gösteriyor?

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Helm kurulumunu ödev verin.** Ders sırasında Helm kurulumu işletim sistemi farkları yüzünden en çok zaman kaybettiren adımdır. Önceki derste "Adım 1'i evde yapın, `helm version` çıktısını getirin" deyin. ENV-01 VM'lerinde kurulum tek komut setidir.
- **Provadan (ENV-01, 2026-12-10):** Bütün adımlar metindeki gibi davrandı. Build'ler yaklaşık 1 dk sürdü (ilk image çekimi önbellekteydi); öğrenci makinelerinde daha uzun olabilir. `oc get all` her seferinde `DeploymentConfig is deprecated` uyarısı yazar; sınıfa baştan söyleyin. Adım 11'de 4 `dev` / 4 `test` görüldü.
- **Süre dağılımı:** Bölüm A 5 dk; Bölüm B 13 dk (build beklemesinde ders notu 5.7'deki tabloyu ve `helm template` çıktısını konuşun); Bölüm C 12 dk (build beklemesinde `diff` çıktısını ve Helm/Kustomize tablosunu konuşun). Build beklemelerini boşa geçirmeyin.
- **En çok takılınan yer:** Bölüm A'da bir nesneyi silmeyi unutup `helm install`'ın `cannot be imported` hatası vermesi. Hata mesajını sınıfla birlikte okuyun: tür ve ad mesajın içindedir.
- **Vurgulanacak noktalar:** (1) Helm rollback nesneleri geri alır, veriyi almaz (Adım 7). (2) `helm uninstall` PVC'yi korudu çünkü chart öyle yazıldı; `oc delete -k` korumaz. (3) Adım 11'deki karışık `env` yanıtları, 5.1.3'ün canlı kanıtıdır. (4) Secret hiçbir araca dahil değildir.
- **Sınıfa sorular:** "Helm rollback'ten sonra not neden duruyor?" "İki ekip aynı projeye `notes` adıyla Helm release'i kurmaya çalışırsa ne olur?" "Adım 11'deki sorunu Kustomize'da kalıcı olarak nasıl önlersiniz?" (Challenge 1.)
- **Zaman daralırsa:** Adım 6–7 birleştirilebilir (yalnızca upgrade + rollback, `helm get values` atlanır); Adım 12 ödev olur. Bölüm C atlanamaz; mini proje ona dayanır.
- **Sandbox'ta:** Helm release Secret'ları ve iki build turu kotaya sayılır; LAB-08-04'teki yük Pod'unun silindiğinden emin olun.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): ENV-01 yolu geçti (ön kontrol, Adım 1–11; Linux bloğu ve İpucu'daki SHA-256 doğrulaması). Adım 12 (karar notu), Challenge'lar, macOS/Windows kurulum blokları ve Helm v4 çalıştırılmadı. Temizlik, LAB-08-06'dan sonra modül sonu temizliğinde yapıldı. ENV-00 prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `developer`; Helm `v3.22.1+95.el9` |
| Ürün sürümleri | Helm chart `apiVersion: v2` (`notes-app` 0.1.0); `kustomize.config.k8s.io/v1beta1`; Helm CLI 3.22.1-95 (Red Hat aynası) |
| Kanıt | Lab metnindeki "Gerçek çıktı" görüntüleri `images/LAB-08-05-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | Helm kurulum yöntemi ve v3/v4 açıklaması `installing-helm.adoc` (`enterprise-4.22`) belgesinden; aynadaki 3.22.1-95 dosyalarının (`helm-linux-amd64`, `helm-darwin-arm64`, `helm-darwin-amd64`, `helm-windows-amd64.exe`) indirme yönlendirmesi 2026-12-08'de kontrol edildi (4.3.0 klasöründe yalnızca arşiv var); `oc` içindeki Kustomize sürümü `openshift/oc` `release-4.22` `go.mod`'undan; chart ve overlay içerikleri `notes-app` reposundan okundu |
| Provada kapanan maddeler | Aynadaki `helm-linux-amd64` indirildi ve SHA-256 özeti `sha256sum.txt` ile eşleşti; chart `helm lint` (0 hata, yalnızca `icon` önerisi) ve `helm template` ile hatasız işlendi (14 nesne, 2 `ConfigMap`); release Secret etiketleri `owner=helm` dahil; `helm uninstall` PVC'yi `resource policy` ile korudu; `oc kustomize` çıktısı ve `diff` biçimi; Helm'in bıraktığı PVC `oc apply -k` ile uyarıyla devralındı (`configured`); Adım 3 sonrası yalnızca iki ConfigMap kaldı; Adım 11'deki karışık `env` yanıtları (4/4) |
| Provada farklı çıkan | Build'ler ENV-01'de ~1 dk sürdü (metindeki ~5 dk tahmini üst sınır olarak kaldı); `oc get all` OpenShift 5.0'da `DeploymentConfig is deprecated` uyarısı yazar; `helm uninstall` korunan PVC'yi ayrıca listeler. Metin bunlara göre güncellendi |
| Açık engeller | Doğrulanmalı: Helm 3.22.1'in Red Hat uyumluluk matrisindeki yeri (KB makalesine erişilemedi); Helm v4 arşiv içeriği ve komutların v4'te çalışması; Sandbox'ta Helm release kurma izni; macOS/Windows kurulum blokları; ENV-00 |

## Kaynaklar

- Helm kurulumu: `openshift/openshift-docs`, `enterprise-4.22`, `applications/working_with_helm_charts/installing-helm.adoc` — 2026-12-08
- Helm'i anlamak ve release'ler: aynı dizinde `understanding-helm.adoc`, `odc-working-with-helm-releases.adoc` — 2026-12-08
- Red Hat Helm aynası: <https://mirror.openshift.com/pub/cgw/helm/> — 2026-12-08
- Kustomize ile nesne yönetimi: <https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/> — 2026-12-08
- Helm komut başvurusu: <https://helm.sh/docs/helm/> — 2026-12-08
- `notes-app` dağıtım yolları: [`applications/notes-app/README.md`](../../../applications/notes-app/README.md), bölüm 8 ve 11
