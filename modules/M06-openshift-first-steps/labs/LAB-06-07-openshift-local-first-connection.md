# LAB-06-07 — (ENV-01 kullananlar için) OpenShift Local'a İlk Bağlantı ve Sağlık Kontrolü

Bu labda kurulu bir OpenShift Local cluster'ını günlük çalışma düzeniyle açar, `developer` ve `kubeadmin` kullanıcılarının farkını görür, cluster'ın sağlıklı olduğunu kontrol eder ve oturumu doğru sırayla kapatırsınız. Lab kurulum yapmaz; kurulum ENV-01 kılavuzundadır.

| | |
|---|---|
| **Modül** | M06 — OpenShift ile İlk Adımlar |
| **Seviye** | Seviye 1 |
| **Süre** | ~20 dk (tahmin; `crc start` bekleme süresi ve kurulum hariç) |
| **Uyumlu ortamlar** | ENV-01 OpenShift Local — GCP RHEL 10.3 VM (kursun prova ortamı, ana yol) · ENV-01 OpenShift Local — kendi bilgisayarınız (ikincil) |
| **Gerekli yetki** | VM'de kendi Linux kullanıcınız (root değil); OpenShift'te `developer`; Adım 5'teki gözlem için `kubeadmin` (cluster-admin) |
| **Öğrenci başına ortam** | Kendi OpenShift Local'ı (kendi GCP VM'i veya kendi bilgisayarı). Yalnızca ENV-00 kullanan öğrenci bu labı **atlar** |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- OpenShift Local oturumunu ENV-01 kılavuzundaki sırayla **açabilecek** ve `crc status` çıktısını **yorumlayabileceksiniz**.
- `developer` ile **giriş yapabilecek**, `oc whoami` ve `--show-server` ile nerede olduğunuzu **doğrulayabileceksiniz**.
- `developer` ile `kubeadmin` arasındaki yetki farkını tek bir komutla **gösterebileceksiniz**.
- Cluster'ın sağlığını (node, cluster sürümü, cluster Operator'ları) `kubeadmin` ile **kontrol edebilecek** ve yeniden `developer`'a **dönebileceksiniz**.
- Oturumu maliyet üretmeyecek şekilde **kapatabileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** VM başlatma ~2 dk · `crc start` birkaç dakika (ölçülmedi) · **Uygulama:** ~15 dk · **Kapanış:** ~3 dk
- Süreler tahminidir. Sınıfta bu lab **diğer M06 lablarından önce** yapılır; `crc start` ders başlamadan bitmiş olmalıdır.

## Ön Koşullar

- [ ] ENV-01 kılavuzunun ([`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md)) Faz A–F'si tamamlandı: VM var, OpenShift Local kurulu, cluster en az bir kez `crc start` ile oluşturuldu.
- [ ] Cloud Shell'de oturum değişkenleri (`~/crc-env.sh`: `VM_NAME`, `ZONE`) hazır (kılavuz A.5).
- [ ] Web Console adımları için: Mac'te SOCKS tüneli ve tarayıcı ayarı (kılavuz G.2 ve G.5). Tünel olmadan da labın `oc` kısmı yapılabilir.
- [ ] Ders notunun 3.1 (ortamlar) ve 5.3 (giriş) bölümlerini okudunuz.

> **Uyarı — Maliyet:** VM'i başlattığınız anda saatlik makine ücreti başlar. Bu labın son adımı (Adım 7) oturumu kapatır; derse devam edecekseniz yalnızca dersin sonunda uygulayın, ama **mutlaka** uygulayın.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | NOT_APPLICABLE | Bu lab yalnızca OpenShift Local içindir. Sandbox kullanan öğrenci doğrudan LAB-06-01'e geçer. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Komutlar VM'in terminalinde çalışır; Console Mac'ten SOCKS tüneliyle açılır. Adımlar GCP VM'de prova edilecek; çıktılar örnektir. |
| ENV-01 — OpenShift Local, kendi bilgisayarınız | DOCUMENTED | Adım 1 (GCP VM'i başlatma) ve Adım 7'nin GCP kısmı atlanır; Console doğrudan tarayıcınızda açılır. macOS/Windows'ta `crc oc-env` çıktısı farklı kabuk sözdizimi kullanır (`crc oc-env` ne yazdırıyorsa onu uygulayın). |

## Senaryo

Kursun ENV-01 ortamı her derste kapalıdır (maliyet için). Her çalışma oturumunda aynı sırayla açıp aynı sırayla kapatırsınız. Bu labda bu düzeni bir kez bilinçli olarak yapacak ve OpenShift'teki iki kimliği tanıyacaksınız: günlük işlerin kullanıcısı `developer` ve yalnızca gözlem için kullanacağınız `kubeadmin`.

```mermaid
flowchart LR
    CS["Cloud Shell<br/>gcloud"] -->|"1 VM'i başlat"| VM["GCP VM<br/>RHEL 10.3"]
    VM -->|"2 crc start"| CRC["CRC VM<br/>OpenShift 5.0 / 4.22"]
    MAC["Mac<br/>ssh -D 1080"] -->|"SOCKS tüneli"| VM
    VM -->|"oc (crc oc-env)"| API["api.crc.testing:6443"]
    MAC -->|"tarayıcı, tünelden"| CON["console-openshift-console<br/>.apps-crc.testing"]
    API --- CRC
    CON --- CRC
```

Oluşturulacaklar: Hiçbir kalıcı OpenShift nesnesi oluşturulmaz. kubeconfig'e giriş kayıtları eklenir (sır içerir; paylaşılmaz).

---

## Adımlar

### Adım 1 — GCP VM'i başlatın (Cloud Shell'de)

> **Uyarı — Ücretli adım:** Bu komuttan sonra saatlik ücret başlar.

```bash
source ~/crc-env.sh
gcloud compute instances start "$VM_NAME" --zone="$ZONE"
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="value(status)"
```

**Açıklama:**

- `source ~/crc-env.sh`: Kılavuz A.5'te kaydettiğiniz `VM_NAME`, `ZONE` gibi değişkenleri bu oturuma yükler.
- `gcloud compute instances start`: Durdurulmuş VM'i başlatır.
- `describe ... --format="value(status)"`: VM'in durumunu tek kelimeyle yazar.

**Örnek çıktı (son satır):**

```text
RUNNING
```

Mac'ten `ssh crc-gcp` ile bağlanıyorsanız (kılavuz G.2, Yol A) VM'in yeni dış IP'sini `~/.ssh/config` dosyasına yazın; IP her başlatmada değişir (kılavuz H.1).

**Doğrulama:** Durum `RUNNING`.

### Adım 2 — VM'e bağlanın ve OpenShift Local'ı başlatın (VM'de)

VM'e Cloud Shell'den `gcloud compute ssh "$VM_NAME" --zone="$ZONE" --tunnel-through-iap` ile veya Mac'ten `ssh crc-gcp` ile bağlanın. Ardından VM'de:

```bash
crc version
crc start
crc status
```

**Açıklama:**

- `crc version`: Etkin OpenShift Local sürümünü ve içindeki OpenShift sürümünü yazar (2.65.0 → OpenShift 5.0.0; 2.64.0 → 4.22.14). Hangi sürümle çalıştığınızı her oturumda bilin; lablarda iki sürümün farkı yoktur ama `field-notes.md`'ye sürümü yazarsınız.
- `crc start`: Mevcut cluster'ı başlatır. İlk oluşturmadan kısadır ama yine birkaç dakika sürer. Cluster'ı betiklerle kurduysanız (pull secret `crc config`'e kaydedilmediyse) bunun yerine `~/crc-gcp/30-start-crc.sh ~/pull-secret.txt --yes` kullanın (kılavuz H.1).
- `crc status`: CRC VM'inin ve OpenShift'in durumunu, bellek ve disk kullanımını gösterir.

> **Uyarı — Sır:** `crc start` çıktısının sonunda `kubeadmin` parolası görünebilir. Ekran paylaşıyorsanız bu sırada paylaşımı durdurun; çıktıyı bir dosyaya kaydetmeyin.

**Örnek çıktı (`crc status`):**

```text
CRC VM:          Running
OpenShift:       Running (v5.0.0)
RAM Usage:       9.8GB of 24.5GB
Disk Usage:      21.4GB of 85.3GB (Inside the CRC VM)
Cache Usage:     27.2GB
Cache Directory: /home/<KULLANICI>/.crc/cache
```

**Doğrulama:** İki satırda da `Running` var. `OpenShift: Starting` görüyorsanız bir dakika bekleyip tekrar çalıştırın.

### Adım 3 — `oc`'u hazırlayın ve `developer` ile girin (VM'de)

```bash
eval $(crc oc-env)
oc version --client
oc login -u developer https://api.crc.testing:6443
oc whoami
oc whoami --show-server
oc whoami --show-console
```

**Açıklama:**

- `eval $(crc oc-env)`: OpenShift Local'ın, çalışan cluster sürümüyle eşleşen `oc` programını bu terminalin `PATH`'ine ekler. `crc oc-env` yalnızca bir `export PATH=...` satırı yazdırır; `eval` onu çalıştırır. Her yeni SSH oturumunda tekrarlayın (veya kılavuz G.1'deki gibi `~/.bashrc`'ye ekleyin).
- `oc version --client`: Kullanacağınız `oc`'un sürümünü yazar; cluster sürümüyle aynı olmalıdır.
- `oc login -u developer URL`: `developer` kullanıcısıyla API sunucusuna girer. Parola sorulunca `developer` yazın (ekranda görünmez). Parolayı `-p` ile komut satırına yazmayın; komut geçmişine kaydolur.
- `oc whoami`, `--show-server`, `--show-console`: Kullanıcı, API adresi ve Console adresi.

İlk girişte sertifika sorusu gelirse lab ortamı olduğu için `y` yazın (ders notu 5.3.4).

**Örnek çıktı:**

```text
Client Version: 5.0.0
Kustomize Version: v5.6.0
Login successful.

You don't have any projects. You can try to create a new project, by running

    oc new-project <projectname>

developer
https://api.crc.testing:6443
https://console-openshift-console.apps-crc.testing
```

**Doğrulama:** `oc whoami` çıktısı `developer`.

### Adım 4 — Bağlamları görün; `developer` neyi yapamaz? (VM'de)

```bash
oc config get-contexts
oc whoami --show-context
oc get nodes
oc auth can-i list nodes
oc auth can-i create projectrequests
```

**Açıklama:**

- `oc config get-contexts`: kubeconfig'teki bütün bağlamları listeler. OpenShift Local `crc start` sırasında `crc-admin` (kubeadmin) ve `crc-developer` bağlamlarını ekler; Adım 3'teki girişiniz ayrıca bir bağlam ekleyebilir. M04'ü bu VM'de yaptıysanız `kind-m04` bağlamını da görürsünüz.
- `oc get nodes`: `developer` için **reddedilmesi beklenir**: node'lar cluster kapsamlıdır.
- `oc auth can-i list nodes`: Aynı soruyu, işlemi denemeden sorar: `no`.
- `oc auth can-i create projectrequests`: `developer` proje açabilir mi? OpenShift'in varsayılan ayarında `yes` (`self-provisioner` rolü).

**Örnek çıktı:**

```text
CURRENT   NAME                                CLUSTER                AUTHINFO                         NAMESPACE
          crc-admin                           api-crc-testing:6443   kubeadmin/api-crc-testing:6443   default
          crc-developer                       api-crc-testing:6443   developer/api-crc-testing:6443
*         /api-crc-testing:6443/developer     api-crc-testing:6443   developer/api-crc-testing:6443
          kind-m04                            kind-m04               kind-m04
/api-crc-testing:6443/developer
Error from server (Forbidden): nodes is forbidden: User "developer" cannot list resource "nodes" in API group "" at the cluster scope
no
yes
```

**Yorum:** Bağlam adları ve sırası örnektir (doğrulanmalı). `Forbidden` mesajının beş parçası (kim, fiil, kaynak, API grubu, kapsam) ders notunun 5.8.6 bölümünde açıklanır.

**Doğrulama:** `oc get nodes` reddedildi; `can-i list nodes` → `no`.

### Adım 5 — `kubeadmin` ile sağlık kontrolü (VM'de, yalnızca gözlem)

> **Uyarı — cluster-admin:** Bu adımda cluster'ın tamamına yetkili kullanıcıya geçersiniz. Yalnızca aşağıdaki **okuma** komutlarını çalıştırın; hiçbir şey oluşturmayın, değiştirmeyin, silmeyin. Adımın sonunda `developer`'a dönmek zorunludur.

```bash
oc config use-context crc-admin
oc whoami
oc project
oc get nodes
oc get clusterversion
oc get clusteroperators
oc config use-context crc-developer
oc whoami
```

**Açıklama:**

- `oc config use-context crc-admin`: `kubeadmin` bağlamına geçer. Bu bağlam yoksa (bağlam adları doğrulanmalı) `oc login -u kubeadmin https://api.crc.testing:6443` ile girin; parolayı VM'de `crc console --credentials` ile görün ve **sorulduğunda** yazın. Parolayı komut satırına yazmayın, ekranda paylaşmayın.
- `oc project`: `kubeadmin` bağlamının varsayılan projesi `default`'tur. Bu, yanlışlıkla `default` projesine bir şey oluşturmanın en kolay yoludur (ders notu 5.4.3).
- `oc get nodes`: OpenShift Local'da tek node vardır; rolleri `control-plane,master,worker`, durumu `Ready` olmalıdır.
- `oc get clusterversion`: OpenShift sürümü ve güncelleme durumu. `AVAILABLE True`, `PROGRESSING False` beklenir.
- `oc get clusteroperators` (kısaca `oc get co`): OpenShift'i oluşturan platform Operator'larının durumu. Her biri için `AVAILABLE`, `PROGRESSING`, `DEGRADED` sütunları vardır. Sağlıklı bir cluster'da çoğu `True False False`'tur. OpenShift Local izlemeyi (monitoring) ve bazı bulut Operator'larını kapalı tuttuğu için bunlar farklı görünebilir veya listede bulunmayabilir.
- `oc config use-context crc-developer` ve `oc whoami`: Günlük kullanıcıya döndüğünüzü doğrular.

**Örnek çıktı (kısaltılmış):**

```text
Switched to context "crc-admin".
kubeadmin
Using project "default" on server "https://api.crc.testing:6443".
NAME   STATUS   ROLES                         AGE   VERSION
crc    Ready    control-plane,master,worker   12d   v1.36.5
NAME      VERSION   AVAILABLE   PROGRESSING   SINCE   STATUS
version   5.0.0     True        False         10m     Cluster version is 5.0.0
NAME                       VERSION   AVAILABLE   PROGRESSING   DEGRADED   SINCE
authentication             5.0.0     True        False         False      8m
console                    5.0.0     True        False         False      9m
dns                        5.0.0     True        False         False      10m
ingress                    5.0.0     True        False         False      10m
kube-apiserver             5.0.0     True        False         False      10m
openshift-samples          5.0.0     True        False         False      9m
...
Switched to context "crc-developer".
developer
```

**Doğrulama:** Node `Ready`; `clusterversion` `AVAILABLE True`; `authentication`, `console`, `ingress`, `kube-apiserver` `AVAILABLE True`; son satır `developer`.

> **Not — Yeni başladıysa:** `crc start` yeni bittiyse bazı Operator'lar birkaç dakika `PROGRESSING True` görünebilir. `oc get co` komutunu iki-üç dakika sonra tekrarlayın.

### Adım 6 — Web Console'u açın (Mac'te, isteğe bağlı ama önerilir)

1. Mac'te ayrı bir terminalde SOCKS tünelini açın: `ssh -N -D 127.0.0.1:1080 crc-gcp` (veya kılavuz G.2 Yol B / `04-tunnel.sh`).
2. Tüneli kullanan tarayıcıda (kılavuz G.5: Firefox SOCKS ayarı veya ayrı Chrome profili) Adım 3'teki `--show-console` adresini açın.
3. Kendinden imzalı sertifika uyarısını (Console ve giriş sayfası için ayrı ayrı) lab ortamında kabul edin.
4. Giriş sayfasında `developer` / `developer` ile girin.
5. Sayfanın en üstünde kırmızı bir bant görmelisiniz: OpenShift Local'ın yalnızca geliştirme ve test için olduğunu söyler.

**Açıklama:** OpenShift Local'ın kimlik sağlayıcısı `developer` adlı tek bir htpasswd sağlayıcısıdır; `kubeadmin` kullanıcısı da bu sağlayıcıdadır (kaynak: `crc-org/snc` `oauth_cr.yaml`). Bu yüzden giriş sayfasında bir sağlayıcı seçimi görürseniz `developer`'ı seçin. Kılavuzun G.5 bölümünde geçen `kube:admin` seçeneğinin bu sürümde görünüp görünmediği **doğrulanmalı**.

**Doğrulama:** Console açıldı; sağ üstte kullanıcı adı `developer`; üstte geliştirme/test bandı görünüyor.

> **Not:** Console ayrıntısı LAB-06-01'dedir. Bu adımda yalnızca erişimi doğrulayın.

### Adım 7 — Oturumu kapatın (ders veya çalışma sonunda)

> **Uyarı — Maliyet:** Bu adımı atlarsanız VM ücret üretmeye devam eder. Sıra önemlidir: önce `crc stop`, sonra VM.

VM'de:

```bash
crc stop
```

Cloud Shell'de:

```bash
gcloud compute instances stop "$VM_NAME" --zone="$ZONE"
gcloud compute instances describe "$VM_NAME" --zone="$ZONE" --format="value(status)"
```

Mac'te: tünel penceresinde `Ctrl+C`; Firefox'ta proxy ayarını **No proxy** konumuna geri alın.

**Açıklama:**

- `crc stop`: CRC VM'ini düzgünce kapatır. GCP VM'ini önce kapatmak cluster'ı bozabilir.
- `gcloud compute instances stop`: GCP VM'ini durdurur. Disk ve veriler korunur; yalnızca disk ücreti devam eder.
- Betikle: `./05-stop-vm.sh --yes` önce SSH ile `crc stop` çalıştırır, sonra VM'i durdurur (kılavuz H.2).

**Örnek çıktı (son satır):**

```text
TERMINATED
```

**Doğrulama:** Durum `TERMINATED` (bu, VM'in silindiği anlamına gelmez).

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| Cluster çalışıyor | `crc status` | `CRC VM: Running`, `OpenShift: Running (v5.0.0)` veya `(v4.22.14)` |
| `developer` girişi | `oc whoami`; `oc whoami --show-server` | `developer`; `https://api.crc.testing:6443` |
| Yetki farkı | `oc auth can-i list nodes` (`developer`) | `no` |
| Sağlık (kubeadmin) | `oc get nodes`; `oc get clusterversion` | `Ready`; `AVAILABLE True` |
| Günlük kullanıcıya dönüş | `oc whoami` | `developer` |
| Console | Mac tarayıcısı | Giriş yapıldı, geliştirme/test bandı görünüyor |
| Kapanış | `gcloud ... describe ... value(status)` | `TERMINATED` |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `crc: command not found` | Yanlış kullanıcıyla bağlandınız veya `~/.local/bin` `PATH`'te değil | VM'de OpenShift Local'ı kurduğunuz kullanıcıyla bağlanın; kılavuz E.3 |
| `oc: command not found` | Bu SSH oturumunda `eval $(crc oc-env)` çalıştırılmadı | `eval $(crc oc-env)` |
| `The connection to the server api.crc.testing:6443 was refused` | Cluster çalışmıyor veya henüz açılmadı | `crc status`; gerekirse `crc start` |
| `crc start` pull secret istiyor | Cluster betiklerle kuruldu, pull secret kayıtlı değil | `~/crc-gcp/30-start-crc.sh ~/pull-secret.txt --yes` (kılavuz F.5, H.1) |
| `error: You must be logged in to the server (Unauthorized)` | Oturum yok veya cluster yeniden oluşturuldu (sürüm geçişi sonrası token geçersiz) | `oc login -u developer https://api.crc.testing:6443` |
| `error: no context exists with the name: "crc-admin"` | Bağlam adı bu sürümde farklı | `oc config get-contexts` ile gerçek adı bulun veya `oc login -u kubeadmin ...` |
| Bazı `clusteroperators` `PROGRESSING True` | Cluster yeni açıldı | 2–3 dk bekleyip tekrar bakın; `DEGRADED True` sürerse ENV-01 kılavuzu Faz I |
| IAP hatası 4003 | VM henüz tam açılmadı | ~1 dk bekleyip tekrar deneyin (kılavuz H.1) |
| Tarayıcı Console'u açmıyor | Tünel kapalı, tarayıcı proxy ayarı yok veya "Proxy DNS" işaretli değil | Kılavuz G.5 |
| `kubeadmin` ile yanlışlıkla `default` projesinde nesne oluşturuldu | `crc-admin` bağlamının varsayılan projesi `default` | Oluşturduğunuz nesneyi silin (`oc delete -n default TÜR/AD`); bundan sonra `kubeadmin` ile yalnızca okuyun |

## Temizlik

Bu lab OpenShift'te kalıcı nesne oluşturmaz. Temizlik, oturumun doğru kapatılmasıdır (Adım 7). Ek olarak:

- Adım 5'te `crc-admin` bağlamında kaldıysanız: `oc config use-context crc-developer`.
- `kubeadmin` parolasını bir dosyaya yazdıysanız silin.

**Temizliği doğrulama:** VM'de (bir sonraki oturumda) `oc whoami` → `developer`; Cloud Shell'de VM durumu `TERMINATED`.

## Challenge

1. `crc status` çıktısındaki bellek kullanımını `crc config get memory` değeriyle karşılaştırın. CRC VM'ine ayrılan belleğin ne kadarını OpenShift kullanıyor?
2. `kubeadmin` ile `oc get clusteroperators` çıktısında `AVAILABLE` sütunu `True` olmayan veya listede beklediğiniz hâlde bulunmayan bir Operator var mı? OpenShift Local'ın bilinçli olarak kapattığı bileşenlerle (izleme gibi) ilişkilendirin.
3. `developer` bağlamında `oc get clusterversion` çalıştırın. Sonuç ne? Bu bilgiyi `developer` olarak başka nereden öğrenebilirsiniz?

**İpucu 1:** `crc config view` bütün ayarları gösterir. **İpucu 2:** ENV-01 kılavuzunda izlemenin varsayılan durumu yazılıdır. **İpucu 3:** `oc version` ve Console'daki **?** → **About**.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Ne zaman:** ENV-01 kullanılan sınıfta bu lab M06'nın **ilk** labıdır. `crc start` derste başlatılırsa 5–10 dakika boşa gider; öğrencilerden derse 15 dakika önce Adım 1–2'yi yapmalarını isteyin.
- **Süre dağılımı:** Adım 1–2 ~4 dk (bekleme hariç), Adım 3 ~3 dk, Adım 4 ~3 dk, Adım 5 ~4 dk, Adım 6 ~4 dk, Adım 7 ~2 dk (ders sonunda).
- **Vurgulanacak:** (1) Günlük kullanıcı `developer`'dır; `kubeadmin` yalnızca gözlem içindir. (2) `crc-admin` bağlamı `default` projesindedir. (3) Kapanış sırası: `crc stop` → VM durdurma → `TERMINATED`.
- **Takılma noktaları:** Yeni SSH oturumunda `crc oc-env` unutulur. Mac'te `HTTPS_PROXY` ayarlı terminalde Sandbox'a bağlanmaya çalışan öğrenci "connection refused" alır. Spot VM kullanan öğrencinin VM'i ders ortasında durabilir (kılavuz H.4).
- **Sınıf ortamı:** Her öğrenci kendi VM'ini kullanır; paylaşımlı VM yoktur. Ders sonunda bütün öğrencilerin `TERMINATED` gördüğünü kontrol edin (ekran görüntüsü yerine sözlü teyit; proje kimliği paylaşılmasın).
- **Eğitmenin yedek ortamı:** Sınıfta ENV-01'i açamayan öğrenci LAB-06-01'e ENV-00 ile devam eder; bu lab zorunlu değildir.
- Ayrıntılı zaman planı: `instructor/notes.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0; isteğe bağlı 2.64.0 / 4.22.14) |
| Kanıt | — (`evidence/LAB-06-07/` henüz yok) |
| Statik kontrol | Komutlar ENV-01 kılavuzu Faz F–H ile karşılaştırıldı; `oc whoami --show-console` bayrağı `openshift/oc` kaynak kodunda (`release-4.22`, `release-5.0`) doğrulandı |
| Açık engeller | Pull secret bekleniyor (ENV-01 Faz F–H henüz gerçek koşuda uygulanmadı). Doğrulanmalı: bağlam adları (`crc-admin`, `crc-developer`, giriş sonrası eklenen bağlamın adı); `oc get co` listesinde OpenShift Local'da görünen/görünmeyen Operator'lar; giriş sayfasındaki sağlayıcı seçimi (`developer` / `kube:admin`); `crc start` süresi |

## Kaynaklar

- ENV-01 kılavuzu, Faz F (başlatma, kullanıcılar), G (giriş, tünel, Console), H (günlük düzen, kapanış): [`environments/ENV-01-openshift-local/gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md)
- OpenShift Local belgeleri: <https://crc.dev/docs/installing/> — 2026-12-07
- OpenShift Local kimlik sağlayıcısı, token ömrü, geliştirme/test bandı: <https://github.com/crc-org/snc> (`oauth_cr.yaml`, `security-notice.yaml`) — 2026-12-08
- `oc whoami` bayrakları: <https://github.com/openshift/oc/blob/release-5.0/pkg/cli/whoami/whoami.go> — 2026-12-08
- Giriş ve sertifika sorusu: `openshift/openshift-docs`, `enterprise-5.0`, `modules/cli-logging-in.adoc` — 2026-12-08
