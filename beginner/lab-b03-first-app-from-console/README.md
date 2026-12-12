# B03 — Console'dan İlk Uygulama

| Profil / Araçlar | Açık Portlar |
|---|---|
| Tarayıcı, Web Console, `sclorg/httpd-ex` örneği | Route (80) |

## Amaç

- Hazır bir örneği Console'dan tek formla dağıtmak.
- Build'in ve uygulamanın Topology'de nasıl göründüğünü izlemek.
- Uygulamanın dış adresini (Route) bulup açmak ve uygulamayı silmek.

## Ön Koşullar

- B02 tamamlanmış olmalı.
- Developer Sandbox'ta yeni proje açamazsınız; 1. adımı atlayıp kendi projenizde çalışın.

## Mimari ve Çalışma Modeli

Örnek formu tek seferde beş nesne oluşturur. Build, Git deposundaki kodu bir builder image ile birleştirip yeni bir image üretir; Deployment bu image'ı çalıştırır, Route da uygulamayı dışarı açar.

```mermaid
flowchart LR
    G["GitHub<br/>httpd-ex"] --> B["BuildConfig<br/>(S2I build)"] --> I["ImageStream"]
    I --> D["Deployment"] --> P["Pod"]
    R["Route"] --> S["Service"] --> P
```

## Adım Adım Uygulama Rehberi

### 1. Proje

**Home → Projects → Create Project**, **Name**: `lab06-catalog`, **Create**.

### 2. Örneği Bulma

**Ecosystem → Software Catalog**'da `httpd` arayın:

![Katalogda httpd araması](images/01-katalog-arama.png)

1. Arama: `httpd`.
2. `5 items`: Helm Charts, Templates ve Builder Images.
3. **Helm Charts**: Helm ile kurulum yapar; bu labın örneği değildir.

Örnekler ayrı bir sayfadadır. **Home → Projects → lab06-catalog → Overview** sekmesinde **Getting started resources** kartındaki **View all samples** bağlantısına tıklayın ve `httpd` arayın:

![Samples sayfası](images/02-samples-httpd.png)

1. **Samples** sayfası.
2. Arama: `httpd`.
3. **Httpd** kartı: Tıklayın.

### 3. Örnek Formu

![Create Sample application formu](images/03-sample-form.png)

1. **Name**: `hello-httpd` yazın. Bütün nesneler bu adı alır.
2. **Builder Image version**: `2.4-el8`; değiştirmeyin.
3. **Create**.

Formun alt kısmında kodun nereden geldiği yazar:

![Örnek deposu](images/04-sample-git.png)

1. **Sample repository**: `https://github.com/sclorg/httpd-ex.git`.
2. **Git repo URL**: Salt okunur; örnek formunda değiştirilemez.

### 4. Build'i İzleme

Console sizi **Topology**'ye götürür:

![Topology'de build](images/05-topology-build.png)

1. **Open URL**: Route hemen oluşur.
2. Dönen oklar: Build sürüyor; bitince yeşil onay olur.
3. GitHub simgesi: Kaynak deposu.
4. `APPL sample-app`: Uygulama grubu. Temizlikte bu adı kullanacaksınız.

Daireye tıklayın; sağdaki panelde **Resources** sekmesi:

![Build tamamlandı](images/06-build-complete.png)

1. `Build #1 was complete`: Build bitti (birkaç dakika sürebilir).
2. **View logs**: Build logunu açar. Tıklayın.
3. **Services**: `8080-tcp` ve `8443-tcp`.

![Build logu](images/07-build-log.png)

1. `hello-httpd-1` `Complete`.
2. **Logs** sekmesi.
3. `Successfully pushed ...` ve `Push successful`: Üretilen image iç registry'ye gönderildi.

### 5. Uygulamayı Açma

Topology'de daireye tekrar tıklayın, **Resources** sekmesinde **Routes** bölümüne inin:

![Route adresi](images/08-route-adres.png)

1. **Location**: `http://hello-httpd-lab06-catalog.apps-crc.testing`. Adres biçimi `AD-PROJE.apps-crc.testing`.

Route adına tıklayın:

![Route ayrıntısı](images/09-route-ayrinti.png)

1. **Location**: `http://`; TLS yok.
2. **Status**: `Accepted`; router Route'u kabul etti.
3. `app.kubernetes.io/part-of=sample-app`: Uygulama grubu etiketi.

Topology'ye dönüp **Open URL** simgesine tıklayın:

![Open URL](images/10-open-url.png)

1. **Open URL**: Uygulamayı yeni sekmede açar; "Welcome to OpenShift" sayfası gelir.
2. Yeşil onay: Build başarılı; koyu mavi halka: Pod çalışıyor.

OpenShift Local bir bulut VM'inde çalışıyorsa ve tarayıcınızdan yalnızca 443 portu taşınıyorsa `http://` adresi açılmaz. O durumda sayfayı VM'de kontrol edin:

```bash
curl -s http://hello-httpd-lab06-catalog.apps-crc.testing | grep '<title>'
```

Beklenen:

```text
<title>Welcome to OpenShift</title>
```

### 6. Kendiniz Deneyin

1. Topology'de `hello-httpd` dairesine tıklayın ve sağdaki panelin **Resources** sekmesinden **Start Build** ile ikinci bir build başlatın. Build bitince Pod'un adı değişti mi? Kodda hiçbir şey değişmediği hâlde uygulama neden yeniden dağıtıldı?
2. Route sayfasında **Actions → Edit Route** ile Route'u güvenli hâle getirin (**Secure Route**, TLS termination `Edge`, insecure traffic `Redirect`). **Location** nasıl değişti? Tarayıcınıza yalnızca 443 portu taşınıyorsa sayfa artık tarayıcıda açılıyor mu?
3. Deployment'ı Topology'den 0 Pod'a indirip **Open URL**'e tıklayın. Hangi sayfa geliyor? Route'un **Status** alanı hâlâ `Accepted` mı? Sorunun Route'ta değil Pod'larda olduğunu Console'da nereden anlarsınız? Bitince 1 Pod'a geri çıkın.

## Temizlik

Topology'de `sample-app` grubunun üç nokta menüsü → **Delete application**. Menüye ulaşamıyorsanız önce sağdaki paneli kapatın:

![Delete application](images/11-delete-application.png)

1. **Delete application**.
2. `sample-app` grubunun menüsü.

![Silme onayı](images/12-delete-onay.png)

1. Uyarı: Gruptaki Deployment, Route, Build, Secret ve ConfigMap'ler silinir.
2. Onay kutusuna grubun adını yazın: `sample-app`.
3. **Delete**.

Ardından projeyi silin: **Home → Projects** → `lab06-catalog` → üç nokta → **Delete Project**, adı yazıp onaylayın. Developer Sandbox'ta projeyi silmeyin.
