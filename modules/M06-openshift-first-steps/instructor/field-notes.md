# M06 — Öğrenirken Notlarım

Bu dosya, M06'yı (OpenShift ile İlk Adımlar: Web Console, `oc` ve Projeler) öğrenci gözüyle çalışırken aldığım notlar içindir: Developer Sandbox ve OpenShift Local'da gördüğüm gerçek sürümler, menü yolları, komut çıktıları, takıldığım yerler, ölçtüğüm süreler ve materyalde düzeltilmesi gerekenler. Dosyayı ben doldururum; her madde modül kapanmadan önce materyale işlenir ve "işlendi → hedef" olarak işaretlenir. Aşağıdaki "Doğrulanmalı listesi", ders notu (`README.md`), yedi lab (`LAB-06-01`–`LAB-06-07`), `scripts/m06/preflight.sh` ve `demo-script.md` içinde "doğrulanmalı" veya "doğrulanmadı" diye işaretlenmiş her maddeyi tek yerde toplar; ilk provada bu liste kapatılır.

> **Not — Bu modülde token ve kimlik bilgisi riski yüksektir.** Gerçek komut çıktılarını buraya değil, `evidence/LAB-06-NN/` altına koyun; burada yalnızca bağlantısını verin. Kaydetmeden önce şunları yer tutucuyla değiştirin veya silin:
>
> - **OAuth erişim token'ı (`sha256~...`), `oc login --token=...` satırı, `oc whoami -t` çıktısı, `kubeadmin` parolası, `crc console --credentials` çıktısı, `~/.kube/config` içeriği, pull secret:** hiçbir zaman kaydedilmez.
> - **GCP bilgileri:** proje kimliği, VM adı, harici IP, Linux kullanıcı adı (`/home/<KULLANICI>/...`) → `<PROJE_ID>`, `<VM_ADI>`, `<GENEL_IP>`, `<KULLANICI>`.
> - **Developer Sandbox bilgileri:** kullanıcı adı, proje adı (`<KULLANICI>-dev`), API sunucu adresi ve Route alan adı → `<KULLANICI>`, `<SANDBOX_NS>`, `<SANDBOX_API>`, `<SANDBOX_APPS_DOMAIN>`.
> - **Ekran görüntüleri:** mümkünse ekran görüntüsü yerine metin/menü yolu kaydedin; ekran görüntüsü alınırsa sağ üst kullanıcı adı, hesap bilgisi ve adres çubuğundaki gerçek alan adı kırpılır.
>
> Pod adları, UID'ler, proje UID aralıkları, kota sayıları ve OpenShift Local'ın yerel adları (`api.crc.testing`, `*.apps-crc.testing`) kalabilir.

---

## Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih | |
| İstemci bilgisayar | işletim sistemi (`uname -s`): · mimari (`uname -m`): · kabuk (`$SHELL`): |
| Tarayıcı | ad ve sürüm: (ENV-01 SOCKS tüneli için kullanılan profil dahil) |
| Developer Sandbox (ENV-00) | etkin mi? · bitiş tarihi: · Console **?** → **About** OpenShift / Kubernetes sürümü: |
| Sandbox görünüm düzeni | Birleşik mi? · Sol üstte "Developer" görünüm seçicisi var mı? · Web terminali (`>_`) var mı? |
| ENV-01 makinesi | GCP RHEL 10.3 VM (bölge, makine türü, vCPU/RAM) / yerel |
| ENV-01 host işletim sistemi | `cat /etc/redhat-release`: · `uname -m`: |
| OpenShift Local | `crc version`: (2.65.0 / OpenShift 5.0.0 veya 2.64.0 / OpenShift 4.22.14) |
| `crc config` | `memory`: · `cpus`: · `enable-cluster-monitoring`: |
| `oc` (yerel bilgisayar) | `oc version --client`: · kurulum yolu (`command -v oc`): |
| `oc` (ENV-01 VM) | `oc version` (istemci / sunucu / Kubernetes): · `command -v oc`: |
| `preflight.sh` sonucu | ENV-00: (pass / warn / fail) · ENV-01: (pass / warn / fail) |

## Ölçtüğüm süreler

| Bölüm / lab | Planlanan | Ölçülen (ENV-00) | Ölçülen (ENV-01) | Bekleme (`crc start`, image çekme, build) | Not |
|---|---|---|---|---|---|
| README okuma (1–5.3, 6) | ~45 dk | | | — | |
| README okuma (5.4–5.8, 7–14) | ~55 dk | | | — | |
| `crc start` (mevcut instance) | birkaç dakika | — | | | |
| `LAB-06-07` — OpenShift Local'a ilk bağlantı | ~20 dk (bekleme hariç) | — (atlanır) | | VM başlatma + `crc start`: | |
| `LAB-06-01` — Web Console turu | ~30 dk (+5 dk Adım 10) | | | image çekme / Console yeniden başlama: | |
| `LAB-06-02` — `oc` kurulumu ve giriş | ~30 dk | | | indirme: | |
| `LAB-06-03` — Project ve Namespace | ~25 dk | | | — | |
| `LAB-06-04` — `oc` ile kaynakları inceleme | ~35 dk | | | image çekme + `crashy` ilk çökme: | |
| `LAB-06-05` — Katalogdan ilk uygulama | ~30 dk | | | `hello-httpd-1` S2I build: | |
| `LAB-06-06` — Challenge: yetki ve kota sınırları | ~30 dk (+10 dk Görev 6) | | | — | |
| Mini proje ("Proje keşif raporu") | — | | | — | |
| Demo D1–D5 provası (`demo-script.md`) | ~34 dk (+4 dk D1-ek) | | | — | |
| Ders sonrası sıfırlama ve durdurma (`notes.md` §7) | — | | | `crc stop` + VM `TERMINATED`: | |

> **Not:** Planlanan süreler lab dosyalarındaki ve `notes.md` bölüm 1'deki tahminlerdir; ölçülen süreler buraya yazıldıktan sonra materyal güncellenir.

## Web Console ve ortam gözlemleri (LAB-06-01, LAB-06-05)

| # | Gözlem konusu | ENV-00 (Sandbox) | ENV-01 (OpenShift Local) | Tarih |
|---|---|---|---|---|
| 1 | OpenShift ve Kubernetes sürümü (**?** → **About**) | | | |
| 2 | Sol üstte görünüm seçici (Administrator / Developer) var mı? | | | |
| 3 | Sol menüde görünen bölümler (`developer` / Sandbox) | | | |
| 4 | **Home → Overview** ve **Metrics** durumu | | | |
| 5 | Üst çubukta Web Terminal (`>_`) simgesi | | | |
| 6 | **?** → **Command line tools** indirilen arşiv adı | | | |
| 7 | Topology'de ölçekleme okunun ve **Resources** sekmesinin tam adı | | | |
| 8 | **User preferences** sekme / bölüm adları | | | |
| 9 | Katalog yolu ve `Httpd` örnek kartı / form başlığı | | | |
| 10 | ENV-01 Console giriş sayfasında sağlayıcı seçimi (`developer` / `kube:admin`) | — | | |

## Takıldığım yerler

| # | Lab / adım | Ortam | Ne oldu? | Nasıl çözdüm? | İşlendi → hedef |
|---|---|---|---|---|---|
| 1 | | | | | |

## Beklenmedik çıktılar ve hatalar

| # | Lab / adım | Ortam | Komut veya ekran | Beklenen | Gördüğüm (özet; tam çıktı `evidence/`) | İşlendi → hedef |
|---|---|---|---|---|---|---|
| 1 | | | | | | |

## "Keşke baştan söylenseydi" dediklerim

- 

## Aklıma gelen sorular

- 

## Malzemede düzeltilmesi gerekenler

| # | Dosya / bölüm | Sorun | Önerilen düzeltme | İşlendi → hedef |
|---|---|---|---|---|
| 1 | | | | |

---

## Doğrulanmalı listesi

İşaretlemeden önce sonucu kısa bir notla yazın; sonuç materyaldekinden farklıysa "Malzemede düzeltilmesi gerekenler" tablosuna da satır ekleyin. Canlı kanıtları arındırılmış biçimde `evidence/LAB-06-NN/` altına kaydedin.

### Web Console ve `LAB-06-01` (README 5.1, `LAB-06-01`)

- [ ] Developer Sandbox'ın çalıştırdığı OpenShift ve Kubernetes sürümü (**?** → **About**). Sonuç:
- [ ] Developer Sandbox'ta Developer görünümünün (görünüm seçici) açık olup olmadığı. Sonuç:
- [ ] Developer Sandbox'ta üst çubukta Web Terminal (`>_`) özelliğinin (Web Terminal Operator) bulunup bulunmadığı. Sonuç:
- [ ] OpenShift Local'da izleme kapalıyken **Home → Overview** sayfasının ve Pod **Metrics** sekmesinin durumu (boş mu, gizli mi?). Sonuç:
- [ ] OpenShift 5.0 (PatternFly "Project Felt") ve 4.22'de menü yollarının canlı teyidi (**Workloads → Topology**, **Ecosystem → Software Catalog**, **Home → Search**, **Home → API Explorer**, **Home → Events**). Sonuç:
- [ ] Topology yan panelindeki sekme adları (**Details**, **Resources**) ve ölçekleme yukarı/aşağı okunun konumu. Sonuç:
- [ ] **User preferences** sayfasındaki bölüm adları (**General**, **Language**, yüksek kontrast kipi). Sonuç:
- [ ] Silme menü adları (**Actions → Delete Deployment**, **Delete Project**). Sonuç:
- [ ] `ubi10/httpd-24:10.3` Pod'unun Logs sekmesindeki açılış satırları; eski CPU'da x86-64-v3 hata metni (gerekirse). Sonuç:
- [ ] `LAB-06-01` Adım 10 (ENV-01, `kubeadmin`): `oc patch ... visibility.state: Enabled` sonrası Console Pod'unun yeniden başlama süresi ve `Disabled` ile görünümün geri gizlenmesi. Sonuç:

### `oc` kurulumu, giriş, token ve `LAB-06-02` (README 5.2–5.3, `LAB-06-02`)

- [ ] Console → **?** → **Command line tools** sayfasındaki gerçek arşiv adları (`oc.zip`, `oc.tar`, `openshift-client-...`) ve arşiv içi yerleşim (`oc` mi `./oc` mı?). Sonuç:
- [ ] `mirror.openshift.com/pub/openshift-v4/clients/ocp/<sürüm>/` altında Linux x86_64 dosya adı (`openshift-client-linux.tar.gz` mi, RHEL 8/9 ayrımı var mı?). Sonuç:
- [ ] Sandbox **Display Token** sayfasının düzeni ve başlıkları ("Your API token is", "Log in with this token"). Sonuç:
- [ ] Developer Sandbox'ta token ömrü (varsayılan 24 saat mi, farklı mı?). Sonuç:
- [ ] `oc login --web` komutunun Developer Sandbox'ta, OpenShift Local'da ve Windows'ta çalışması. Sonuç:
- [ ] `oc login` sonrası kubeconfig context adının tam biçimi (`proje/sunucu:port/kullanıcı`). Sonuç:
- [ ] `oc version` çıktısındaki `Kustomize Version` ve `Kubernetes Version` gerçek değerleri. Sonuç:
- [ ] ENV-01 VM'de `eval $(crc oc-env)` sonrası `command -v oc` çıktısı (`~/.crc/bin/oc/oc`?). Sonuç:
- [ ] ENV-01'de `oc logout` çalıştırıldığında `crc-admin` ve `crc-developer` bağlamlarındaki kimlik bilgilerinin nasıl etkilendiği. Sonuç:
- [ ] Windows PowerShell kurulum adımları ve ZIP engelleme davranışı (Özellikler → Engellemeyi kaldır). Sonuç:

### Project, Namespace, roller ve `LAB-06-03` (README 5.4, `LAB-06-03`)

- [ ] Sandbox'ta `oc get namespace "$NS"` ile kendi tek namespace'ini adıyla okuyabilme (listeleme `Forbidden` iken). Sonuç:
- [ ] Sandbox'ta `oc auth can-i create projectrequests` sonucu (`no`?) ve `oc new-project` denemesinin tam hata metni. Sonuç:
- [ ] Sandbox'ta `oc get rolebindings` çıktısındaki gerçek bağlama adları (`<KULLANICI>-edit`, `<KULLANICI>-rbac-edit`, `crtadmin-*`, `system:*`). Sonuç:
- [ ] ENV-01'de `oc project default` ve `oc new-project openshift-lab06` komutlarının tam hata metinleri. Sonuç:
- [ ] ENV-01'de `oc get clusterrolebinding self-provisioners` çıktısındaki grup adı (`system:authenticated:oauth`?). Sonuç:
- [ ] ENV-01'de `kubeadmin` ile toplam namespace / project sayısı (`oc get namespaces --no-headers | wc -l`). Sonuç:

### Kaynakları inceleme ve `LAB-06-04` (README 5.5–5.6, `LAB-06-04`)

- [ ] `oc status` çıktısının gerçek biçimi ve `crashy` için `crash-looping` uyarı satırı. Sonuç:
- [ ] İki container'lı `inspect-web` Pod'unda `-c` vermeden `oc logs "$POD"` davranışı (varsayılan container mı seçer, hata mı verir?). Sonuç:
- [ ] OpenShift Local node adı (`crc`?) ve Sandbox worker node ad biçimi. Sonuç:
- [ ] `ubi10/ubi-minimal:10.3` içinde `date -u +%H:%M:%S` komutunun çalışması. Sonuç:
- [ ] Sandbox'ta `oc get limitrange` nesne adı (`resource-limits`?) ve `inspect-web` Pod'una atanan gerçek `requests`/`limits` değerleri. Sonuç:

### Katalogdan ilk uygulama ve `LAB-06-05` (README 5.7, `LAB-06-05`)

- [ ] `oc get imagestream httpd -n openshift` komutunun normal kullanıcıyla (`developer` ve Sandbox) çalışması ve listelenen gerçek etiketler. Sonuç:
- [ ] ENV-00 ve ENV-01'de **Ecosystem → Software Catalog** içinde **Samples** süzgecinin ve **Httpd** örneğinin varlığı, kart ve form başlığı. Sonuç:
- [ ] Örnek formunda Route oluşturmanın varsayılan olarak açık olması ve oluşan Route'un TLS (`TERMINATION`) durumu. Sonuç:
- [ ] `hello-httpd-1` S2I build süresi (ENV-00 ve ENV-01). Sonuç:
- [ ] Console'un `hello-httpd` nesnelerine eklediği gerçek etiketler (`app`, `app.kubernetes.io/part-of` vb.) ve Pod'larda `deployment=hello-httpd` etiketinin varlığı. Sonuç:
- [ ] Oluşan webhook Secret'larının `app=hello-httpd` etiketini taşıyıp taşımadığı (`oc get secret -l app=hello-httpd` vs `grep`). Sonuç:
- [ ] Topology'de **Delete application** seçeneğinin webhook Secret'ları dahil bütün bağlı nesneleri silip silmediği. Sonuç:
- [ ] ENV-01 GCP VM'inde Route adının (`/etc/hosts` veya `getent hosts`) otomatik çözülüp çözülmediği vs `--resolve` yedeği gerekliliği. Sonuç:

### Yetki, kota sınırları ve `LAB-06-06` (README 5.8, `LAB-06-06`)

- [ ] Görev 1'deki 10 `oc auth can-i` sorusunun canlı Sandbox ve ENV-01 `developer` sonuçları (özellikle: `create projectrequests`, `create rolebindings`, `get imagestreams -n openshift`, `create pods --subresource=exec`). Sonuç:
- [ ] Görev 2: Sandbox'ta `oc describe quota` ve `oc describe limitrange` canlı değerlerinin `codeready-toolchain` şablonuyla (README 5.8.2) karşılaştırması. Sonuç:
- [ ] Görev 2: `oc get/describe appliedclusterresourcequota` komutunun Sandbox kullanıcısıyla okunabilip okunamadığı (`Forbidden` mı, değerler mi dönüyor?). Sonuç:
- [ ] Görev 4: `oc create service loadbalancer lb-test --tcp=80:8080` komutunun Sandbox'taki tam hata metni (`exceeded quota` ifadesi). Sonuç:

### OpenShift Local ilk bağlantı ve `LAB-06-07` (README 3.1, `LAB-06-07`)

- [ ] `crc start` süresi (mevcut instance) ve `crc status` çıktı biçimi. Sonuç:
- [ ] `crc start` sonrası kubeconfig'te oluşan context adları (`crc-admin`, `crc-developer`) ve `oc login -u developer` sonrası eklenen context adı. Sonuç:
- [ ] `kubeadmin` ile `oc get clusteroperators` çıktısında OpenShift Local'da görünen/görünmeyen veya kapalı Operator'lar. Sonuç:
- [ ] ENV-01 Web Console giriş sayfasında kimlik sağlayıcı seçiminin görünüp görünmediği (`developer` / `kube:admin`). Sonuç:

### Betik ve demolar (`scripts/m06/preflight.sh`, `demo-script.md`, Mini Proje)

- [ ] `bash scripts/m06/preflight.sh` gerçek ENV-00 (Sandbox) ve ENV-01 (VM + Mac) oturumlarında çalıştırıldı; PASS/WARN/FAIL satırları beklenenle uyumlu mu? Sonuç:
- [ ] Demo D3'te Console Topology ↔ `oc scale` ↔ YAML senkronizasyon gecikmesi ve canlı davranış. Sonuç:
- [ ] `scripts/m06/seed-mini-project.sh` betiği ENV-00 ve ENV-01'de ön izleme, `--apply` ve `--delete` döngüsüyle denendi mi? Sonuç:

---

## Gerçek çıktıyla değiştirilecek örnek çıktılar

Labları çalıştırdıktan sonra aşağıdaki "Örnek çıktı" bloklarının yerine (arındırılmış) gerçek çıktı konabilir. Kanıt dosyasının yolunu sağ sütuna yazın; materyal güncellenirken blok başlığı "Örnek çıktı"dan "Gerçek çıktı (ortam, tarih)" biçimine çevrilir.

| # | Yer | Blok | Kanıt dosyası |
|---|---|---|---|
| 1 | `LAB-06-07` Adım 1–2 | `gcloud ... value(status)` (`RUNNING`), `crc status` | |
| 2 | `LAB-06-07` Adım 3–4 | `oc version --client`, `oc login`, `oc whoami --show-*`, `oc config get-contexts`, `oc get nodes` (`Forbidden`) | |
| 3 | `LAB-06-07` Adım 5 | `kubeadmin`: `oc get nodes`, `oc get clusterversion`, `oc get clusteroperators` | |
| 4 | `LAB-06-07` Adım 7 | `gcloud ... value(status)` (`TERMINATED`) | |
| 5 | `LAB-06-01` Adım 7, 10 | Pod Terminal `id` & `hostname`; `oc patch console.operator.openshift.io/cluster` | |
| 6 | `LAB-06-02` Adım A3–A6 | `oc version --client`, `oc login` (tokensız), `oc whoami --show-*`, `oc version`, `oc config get-contexts` | |
| 7 | `LAB-06-02` Adım B2 | ENV-01 `oc version` | |
| 8 | `LAB-06-03` Adım A1–A5 | Sandbox `oc projects`, `oc get project/namespace`, `oc get namespaces` (`Forbidden`), `oc new-project`, `oc get rolebindings` | |
| 9 | `LAB-06-03` Adım B1–B7, Temizlik | ENV-01 `oc new-project`, `oc get projects`, `oc describe rolebinding.rbac admin`, `oc project default`, `kubeadmin` sayımları, `oc delete project` | |
| 10 | `LAB-06-04` Adım 1–3 | `oc apply`, `oc status`, `oc get all`, S1–S8 (özellikle S1 `Forbidden`, S5 `describe pod crashy`, S7 `logs --previous`) | |
| 11 | `LAB-06-05` Adım 0, 3–5 | `oc get is httpd -n openshift`, `oc logs -f bc/hello-httpd`, `curl`, `oc get all -l app=hello-httpd` | |
| 12 | `LAB-06-06` Görev 1–5 | Arındırılmış `report.md` (10 `can-i`, kota/LimitRange tablosu, `Forbidden` parçaları, `LoadBalancer` kota reddi) | |
| 13 | `demo-script.md` D1–D5 | `preflight.sh`, D3 üç yoldan ölçekleme, D5 `developer` vs `kubeadmin` | |
| 14 | `README.md` | Bölüm 5.2, 5.3.2, 5.3.3, 5.4.2, 5.4.4, 5.8.4 örnek çıktıları | |
