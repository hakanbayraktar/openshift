# B02 — Web Console Turu

| Profil / Araçlar | Açık Portlar |
|---|---|
| Tarayıcı, OpenShift Web Console | 443 |

## Amaç

- Web Console'da menüleri, proje seçiciyi ve sürüm bilgisini bulmak.
- Arayüzden proje ve Deployment oluşturup ölçeklemek.
- Bir Pod'un ayrıntılarını, loglarını, olaylarını ve terminalini incelemek.

## Ön Koşullar

- B01 tamamlanmış olmalı.
- OpenShift Local: `https://console-openshift-console.apps-crc.testing` adresine `developer` / `developer` ile girin. Developer Sandbox: Sandbox sayfasındaki **OpenShift** bağlantısıyla girin.
- Görüntüler yönetici (`kubeadmin`) oturumuyla alındı. `developer` ile girdiyseniz sol menüde **Compute**, **User Management** ve kullanıcı menüsünde **Impersonate user** görünmez.

## Mimari ve Çalışma Modeli

Web Console, `oc` ile aynı API'yi kullanan bir arayüzdür. Console'da yaptığınız her işlem bir API isteğidir; aynı nesneyi `oc get` ile de görürsünüz.

```mermaid
flowchart LR
    B["Tarayıcı"] --> C["Web Console"] --> A["API sunucusu"]
    T["oc"] --> A
```

## Adım Adım Uygulama Rehberi

### 1. Console'a Giriş

Giriş yaptıktan sonra ilk sayfa:

![Girişten sonraki ilk sayfa](images/01-ilk-sayfa.png)

1. Kırmızı bant: Bu küme yalnızca geliştirme ve test içindir (Sandbox'ta yoktur).
2. Üst çubuk: uygulama başlatıcı, bildirimler, **+** (hızlı oluşturma) ve **?** (yardım).
3. Oturum açan kullanıcı.
4. Sol menü: Bütün sayfalara buradan gidersiniz.

### 2. Sürüm Bilgisi

**?** simgesine tıklayın:

![Yardım menüsü](images/02-yardim-menusu.png)

1. **?**: Yardım menüsü.
2. **Command line tools**: `oc` istemcisinin indirileceği sayfa.
3. **About**: Sürüm bilgisi. Tıklayın.

![About penceresi](images/03-about.png)

1. **Cluster update available**: Yeni sürüm önerisi. **Update cluster**'a tıklamayın.
2. **OpenShift version**: `5.0.0`.
3. **Kubernetes version**: `v1.36.5`.
4. **Channel**: Güncellemelerin geldiği kanal (`stable-5.0`).

Pencereyi kapatın.

### 3. Üst Çubuk ve Sol Menü

**+** simgesine tıklayın:

![Hızlı oluşturma menüsü](images/04-arti-menusu.png)

1. **+**: Hızlı oluşturma menüsü.
2. **Import YAML**, **Import from Git**, **Container images**. 5. adımda **Import YAML**'ı kullanacaksınız.

Sağ üstte kullanıcı adınıza tıklayın:

![Kullanıcı menüsü](images/05-kullanici-menusu.png)

1. Kullanıcı adı.
2. **Copy login command**: `oc login` için token'lı komutu verir.
3. **Impersonate user**: Yalnızca yöneticide görünür.
4. **User preferences**: 10. adımda açacaksınız.
5. **Log out**: Şimdi tıklamayın.

Sol menünün bölümleri:

![Sol menü](images/06-sol-menu.png)

1. **Workloads**, **Networking**, **Storage**, **Builds**, **Observe**: Her kullanıcının gördüğü bölümler.
2. **Compute**: Node'lar; yalnızca yönetici görür.
3. **User Management** ve **Administration**: Yönetici bölümleri.

### 4. Proje Oluşturma

Sol menüden **Home → Projects → Create Project**:

![Create Project formu](images/07-proje-olustur.png)

1. **Name**: `lab06-console`. Küçük harf, rakam ve tire; sonradan değişmez.
2. **Display name**: `LAB-06-01 Console`.
3. **Description**: `M06 web console tour`.
4. **Create**.

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayıp kendi projenizi (`<kullanıcı>-dev`) seçin.

Proje sayfasının **Details** sekmesi:

![Proje ayrıntıları](images/08-proje-requester.png)

1. `pod-security.kubernetes.io/...` etiketleri: OpenShift proje açılınca kendisi ekler.
2. **Requester**: Projeyi açan kullanıcı.

### 5. Import YAML ile Deployment

Kullanacağınız YAML:

```bash
cat ~/openshift/beginner/lab-b02-web-console-tour/starter/hello-console.yaml
```

Repo bilgisayarınızda değilse içeriği bu klasördeki `starter/hello-console.yaml` dosyasından kopyalayın.

Üst çubukta **+ → Import YAML**:

![Import YAML editörü](images/09-import-yaml.png)

1. **Project**: `lab06-console` seçili olmalı. YAML'da namespace olmadığı için nesne burada oluşur.
2. Editör: YAML'ı yapıştırın.
3. **Create**.

![Deployment ayrıntı sayfası](images/10-deployment-olustu.png)

1. Console sizi yeni Deployment'ın sayfasına getirdi.
2. Sekmeler: **Details**, **YAML**, **ReplicaSets**, **Pods**, **Events**.
3. Pod halkası: `1 Pod`; mavi halka Pod'un çalıştığını gösterir.

### 6. Topology'de Ölçekleme

Sol menüden **Workloads → Topology**. `hello-console` dairesine tıklayın, sağdaki panelde **Details** sekmesinde yukarı oka bir kez tıklayın:

![Topology'de ölçekleme](images/11-topology-olcekle.png)

1. `hello-console` dairesi.
2. **Details** sekmesi.
3. `2 Pods`: Yukarı ok Pod sayısını 2 yaptı.

Aynı panelde **Resources** sekmesi:

![Resources sekmesi](images/12-topology-resources.png)

1. **Pods**: İki Pod `Running`.
2. **Services**: Yok.
3. **Routes**: Yok; uygulamanın dışarıdan adresi yok.

### 7. İstenen ve Gerçek Durum

**Workloads → Deployments → hello-console → YAML** sekmesi:

![spec.replicas](images/13-deployment-yaml-spec.png)

1. `spec.replicas: 2`: Sizin istediğiniz sayı. Topology'deki ok bu satırı değiştirdi.

Sayfayı aşağı kaydırın:

![status](images/14-deployment-yaml-status.png)

1. `securityContext: {}`: Şablonda güvenlik ayarı boş.
2. `status`: `replicas: 2`, `readyReplicas: 2`. OpenShift'in gördüğü gerçek durum istenenle aynı.

YAML'da hiçbir şeyi değiştirmeden çıkın.

### 8. Pod Sayfası

Deployment sayfasında **Pods** sekmesinden bir Pod'a tıklayın:

![Pod sekmeleri](images/15-pod-sekmeler.png)

1. **Details**, **Metrics**, **YAML**, **Environment**, **Logs**, **Events**, **Terminal**.

![Pod IP ve Node](images/16-pod-node-ip.png)

1. **Pod IP**: Pod'un küme içindeki adresi.
2. **Node**: Pod'un çalıştığı node (OpenShift Local'da tek node: `crc`).

**YAML** sekmesinde `runAsUser` alanını arayın (Ctrl+F / Cmd+F):

![runAsUser](images/17-pod-yaml-runasuser.png)

1. `nodeName: crc`.
2. `runAsUser`: Sizin yazmadığınız bu değeri OpenShift atadı; sayı her projede farklıdır.
3. `runAsNonRoot: true` ve `allowPrivilegeEscalation: false`: Container root olamaz.

**Logs** sekmesi:

![Logs](images/18-pod-logs.png)

1. Container seçici: Pod'da birden çok container olsaydı buradan seçerdiniz.
2. Son satırlar: Apache HTTP Server açıldı.

**Events** sekmesi:

![Events](images/19-pod-events.png)

1. Pod'a ağ arayüzü ve IP verildi.
2. Image node'da zaten vardı.

**Terminal** sekmesinde şu iki komutu çalıştırın:

```bash
id
```

```bash
hostname
```

![Terminal](images/20-pod-terminal.png)

1. Kabuk container'ın içinde açıldı.
2. `uid`: YAML'daki `runAsUser` ile aynı sayı; root (`0`) değil.
3. `hostname`: Pod'un adı.

### 9. Arama ve API Explorer

**Home → Search**. **Resources** listesinden `Deployment` ve `Pod` seçin, **Label** kutusuna `course-lab=lab-06-01` yazın:

![Search filtreleri](images/21-search-filtre.png)

1. **Resources (2)**: Aranan türler.
2. Seçili türler: `Deployment`, `Pod`.
3. **Label**: Etiket süzgeci.

![Search sonuçları](images/22-search-sonuc.png)

1. Deployment: `2 of 2 pods`.
2. **Pods**: Aşağı kaydırınca iki Pod listelenir.

**Home → API Explorer**. Arama kutusuna `Route` yazın:

![API Explorer](images/23-api-explorer.png)

1. `Route` – `route.openshift.io` – `v1`: Tıklayacağınız satır. Arama 13 tür getirir; doğrusunu **Group** sütunundan bulun.

**Schema** sekmesinde `spec` → `to`:

![Route şeması](images/24-route-schema.png)

1. `to`: Route'un trafiği gönderdiği hedef (bir Service). `oc explain route.spec.to` aynı açıklamayı verir.

### 10. Kullanıcı Tercihleri

Kullanıcı adınız → **User preferences**:

![User preferences](images/25-tercihler.png)

1. **General** bölümü.
2. **Language**, **Notifications**, **Applications**.
3. **Project**: Açılışta gelecek proje. Tema (**Color scheme**) da bu bölümdedir.

Hiçbir ayarı değiştirmeden çıkın.

### 11. Kendiniz Deneyin

1. `hello-console` Deployment'ının **YAML** sekmesinde image etiketini var olmayan bir değere (`10.99`) çevirip kaydedin. Deployment sayfasındaki Pod halkası ve yeni Pod'un **Events** sekmesi ne gösteriyor? Etiketi `10.3`'e geri alarak düzeltin.
2. Deployment'ın **Environment** sekmesinden `GREETING` adlı, değeri `Merhaba` olan bir ortam değişkeni ekleyin. Pod'un **Terminal** sekmesinde `printenv GREETING` ile doğrulayın. Pod'un adı neden değişti?
3. **Home → Search**'te `course-lab=lab-06-01` etiketiyle bu kez `ReplicaSet` türünü de arayın. Kaç ReplicaSet görüyorsunuz, hangisinin Pod'u var? Sayıyı ilk iki görevde yaptıklarınızla ilişkilendirin.

## Temizlik

**Workloads → Deployments → hello-console → Actions → Delete Deployment**:

![Delete Deployment](images/26-delete-deployment-menu.png)

1. **Delete Deployment**: **Actions** menüsünün en altında.

![Silme onayı](images/27-delete-deployment-onay.png)

1. Silinecek nesne ve proje. **Delete dependent objects** işaretli kalsın.
2. **Delete**.

**Home → Projects** → `lab06-console` satırındaki üç nokta → **Delete Project**:

![Proje silme onayı](images/28-delete-project-onay.png)

1. İşlem geri alınamaz.
2. Proje adını (`lab06-console`) aynen yazın.
3. **Delete**.

Developer Sandbox'ta projeyi silmeyin; yalnızca Deployment'ı silmeniz yeterli.
