# I02 — Paketli Uygulamalar: Template, Helm, Kustomize

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `helm`, `curl`, `ghcr.io/hakanbayraktar/hello-web:v3` | Route (443) |

## Amaç

- OpenShift Template'ini parametreyle işleyip (`oc process`) uygulamak.
- Yerel bir Helm chart'ını kurmak, yükseltmek, geri almak ve kaldırmak.
- Kustomize base ve overlay ile aynı uygulamanın ortam farkını yönetmek.

## Ön Koşullar

- I01 tamamlanmış olmalı (Deployment, Service, Route ve `preStop`).
- Helm CLI gerekir; 2. adımda kurulu mu diye bakacaksınız. OpenShift Local'da komutları VM'de, Developer Sandbox'ta kendi bilgisayarınızda çalıştırın.

## Mimari ve Çalışma Modeli

Üç araç da aynı işi yapar: bir kez yazılmış YAML'dan, küçük farklarla, kümeye gidecek nesneleri üretir. Template OpenShift'e özgüdür ve `${PARAMETRE}` yer tutucularını doldurur. Helm şablonları `values.yaml` ile doldurur ve her kurulumu revizyonlu bir release olarak saklar. Kustomize şablon kullanmaz; düz YAML'ın (base) üstüne yalnızca farkları (overlay) yazar.

```mermaid
flowchart LR
    T["template.yaml<br/>+ -p APP_VERSION=v2"] -->|"oc process + oc apply"| K[("Proje<br/>i02-packages")]
    H["chart/hello-web<br/>+ --set replicas=2"] -->|"helm install/upgrade"| K
    B["kustomize/base"] --> O["overlays/prod"] -->|"oc apply -k"| K
```

## Adım Adım Uygulama Rehberi

### 1. Template

```bash
cd ~/openshift/intermediate/lab-i02-templates-helm-kustomize
```

```bash
oc new-project i02-packages
```

Developer Sandbox'ta yeni proje açamazsınız; bu adımı atlayın, kendi projenizde (`<kullanıcı>-dev`) çalışın.

```bash
cat starter/template.yaml
```

`parameters` bölümünde üç parametre, `objects` altında Deployment, Service ve Route var. `${NAME}` metni, `${{REPLICAS}}` sayı olarak yerine konur.

```bash
oc process -f starter/template.yaml --parameters
```

Beklenen:

```text
NAME                DESCRIPTION                GENERATOR           VALUE
NAME                Name of every object                           tpl-web
APP_VERSION         Version shown by the app                       v1
REPLICAS            Number of Pods                                 1
```

`oc process` Template'i doldurup nesne listesini ekrana yazar; kümeye bir şey göndermez. Çıktıyı `oc apply`'a verin:

```bash
oc process -f starter/template.yaml -p APP_VERSION=v1 | oc apply -f -
```

`-p AD=DEĞER` bir parametreyi ezer; `-f -` "dosyayı standart girdiden oku" demektir. Üç nesne `created`.

```bash
oc rollout status deployment/tpl-web --timeout=120s
```

```bash
HOST=$(oc get route tpl-web -o jsonpath='{.spec.host}')
```

```bash
curl -sk "https://$HOST/"
```

`version: v1`. `Application is not available` gelirse birkaç saniye sonra tekrarlayın. Aynı Template'i başka değerlerle yeniden uygulayın:

```bash
oc process -f starter/template.yaml -p APP_VERSION=v2 -p REPLICAS=2 | oc apply -f -
```

Beklenen:

```text
deployment.apps/tpl-web configured
service/tpl-web unchanged
route.route.openshift.io/tpl-web unchanged
```

Yalnızca Deployment değişti. Rollout bitince birkaç saniye bekleyip `curl` komutunu tekrarlayın: `version: v2`. Eski Pod `preStop` beklemesindeyken router onu birkaç saniye daha kullanabilir. Template ile kurulanı yine Template ile silin:

```bash
oc process -f starter/template.yaml | oc delete -f -
```

### 2. Helm CLI

```bash
command -v helm
```

Bir yol yazarsa Helm kurulu; 3. adıma geçin. Hiçbir şey yazmazsa Red Hat'in Helm aynasından indirin (Linux x86_64; macOS Apple Silicon'da dosya adı `helm-darwin-arm64`):

```bash
mkdir -p ~/bin
```

```bash
curl -L -o ~/bin/helm https://mirror.openshift.com/pub/cgw/helm/3.22.1-95/helm-linux-amd64
```

```bash
chmod +x ~/bin/helm
```

```bash
helm version
```

`Version:"v3.22.1+95.el9"` gibi bir sürüm yazar.

### 3. Helm: Install, Upgrade, Rollback

```bash
cat starter/chart/hello-web/values.yaml
```

Chart'ın varsayılan değerleri: `replicas: 1`, `appVersion: v1`, `greeting: Merhaba`. Şablonlar `starter/chart/hello-web/templates/` altında; nesne adları release adından gelir (`{{ .Release.Name }}`). Kurmadan önce chart'ı denetleyin:

```bash
helm lint starter/chart/hello-web
```

`1 chart(s) linted, 0 chart(s) failed`. `icon is recommended` yalnızca bir öneridir.

```bash
helm install helm-web starter/chart/hello-web
```

`helm-web` adlı release kurulur: `STATUS: deployed`, `REVISION: 1`. Projedeki release'leri `helm list` listeler.

```bash
oc rollout status deployment/helm-web --timeout=120s
```

```bash
HOST=$(oc get route helm-web -o jsonpath='{.spec.host}')
```

```bash
curl -sk "https://$HOST/"
```

`version: v1`; `Application is not available` gelirse birkaç saniye sonra tekrarlayın. Helm, release bilgisini projede bir Secret'ta saklar:

```bash
oc get secret -l owner=helm
```

`sh.helm.release.v1.helm-web.v1`: her revizyon bir Secret daha ekler. Şimdi yükseltin:

```bash
helm upgrade helm-web starter/chart/hello-web --set appVersion=v2 --set replicas=2
```

`--set` bir değeri ezer; `REVISION: 2`.

```bash
oc rollout status deployment/helm-web --timeout=120s
```

```bash
curl -sk "https://$HOST/"
```

`version: v2`. Hâlâ `v1` görürseniz 5 saniye sonra tekrarlayın (1. adımdaki gibi).

```bash
helm history helm-web
```

Beklenen:

```text
REVISION  UPDATED                   STATUS      CHART            APP VERSION  DESCRIPTION
1         Thu Dec 10 18:34:03 2026  superseded  hello-web-0.1.0  v3           Install complete
2         Thu Dec 10 18:34:10 2026  deployed    hello-web-0.1.0  v3           Upgrade complete
```

`APP VERSION` sütunu `Chart.yaml`'daki `appVersion`'dır (image sürümü), sizin `--set appVersion` değeriniz değil. Sizin verdiğiniz değerler:

```bash
helm get values helm-web
```

`appVersion: v2`, `replicas: 2`. Revizyon 1'e geri dönün:

```bash
helm rollback helm-web 1
```

```bash
helm history helm-web
```

Üçüncü satır `Rollback to 1`: geri alma geçmişi silmez, yeni bir revizyon ekler. Kopya sayısı yeniden 1 olur; birkaç saniye sonra `curl` yeniden `version: v1` gösterir.

```bash
helm uninstall helm-web
```

```bash
oc get secret -l owner=helm
```

`No resources found`: release ve oluşturduğu nesneler silindi. Pod'lar `preStop` yüzünden birkaç saniye `Terminating` görünebilir.

### 4. Kustomize: Base ve Overlay

```bash
cat starter/kustomize/overlays/prod/kustomization.yaml
```

Overlay base'i `resources` ile alır ve yalnızca farkları ekler: `env: prod` etiketi, 2 kopya ve `env-patch.yaml` yaması.

```bash
cat starter/kustomize/overlays/prod/env-patch.yaml
```

Yama yalnızca `GREETING` ortam değişkenini değiştirir; listedeki öğeler `name` ile eşleşir. `oc kustomize DİZİN` sonucu kümeye göndermeden ekrana yazar; base ile overlay'in çıktısını karşılaştırın:

```bash
diff <(oc kustomize starter/kustomize/base) <(oc kustomize starter/kustomize/overlays/prod)
```

Beklenen (kısaltıldı):

```text
>     env: prod
<   replicas: 1
>   replicas: 2
>           value: Merhaba prod
<           value: Merhaba
```

`<` base'e, `>` overlay'e ait satırlardır. Geri kalan her satır aynı base'den gelir.

```bash
oc apply -k starter/kustomize/overlays/prod
```

`-k`: dizindeki `kustomization.yaml`'ı işleyip sonucu uygular.

```bash
oc rollout status deployment/web --timeout=120s
```

```bash
oc get deployment web --show-labels
```

`READY 2/2`, `LABELS app=web,env=prod`.

```bash
HOST=$(oc get route web -o jsonpath='{.spec.host}')
```

```bash
curl -sk "https://$HOST/"
```

`Merhaba prod` ve `version: v1`: selamlama overlay'den, sürüm base'den geldi. `Application is not available` gelirse birkaç saniye sonra tekrarlayın.

```bash
oc delete -k starter/kustomize/overlays/prod
```

### 5. Aynısı Web Console'da

Console Helm sürümlerini (release) de gösterir. 3. adımda `helm upgrade`'den sonra sol menüden **Ecosystem → Helm**'i açın (Project: `i02-packages`), `helm-web`'e tıklayın ve **Revision history** sekmesine geçin:

![helm-web sürüm geçmişi](images/01-console-helm-history.png)

1. İki revizyon: `1` install, `2` upgrade. `helm history helm-web` çıktısının aynısı. **App version** sütunu `Chart.yaml`'daki `appVersion`'dır (`v3`); `--set appVersion=v2` ise bir değerdir (value) ve bu sütunu değiştirmez.
2. Eski revizyonun menüsünde **Rollback to Revision 1**: `helm rollback helm-web 1` karşılığı.

**Resources** sekmesi release'in oluşturduğu Deployment, Service ve Route'u listeler. Console, `helm` komutunun yazdığı `sh.helm.release.v1.*` Secret'larını okuyarak bu sayfayı oluşturur.

### 6. Kendiniz Deneyin

1. Template'i tanımlı olmayan bir parametreyle (`-p COLOR=red`) işlemeyi deneyin. Hata hangi aşamada çıkıyor, kümeye bir şey gitti mi? Ardından Template'i `NAME=tpl-test` ile kurun ve 1. adımdaki `tpl-web` ile aynı projede yan yana çalıştırın. Bitince ikisini de Template ile silin; silerken `NAME`'i vermeyi unutmayın.
2. `helm-web`'i yeniden kurun, sonra `image` değerini var olmayan bir etikete (`ghcr.io/hakanbayraktar/hello-web:v99`) çevirerek yükseltin. `helm history` neden `deployed` gösteriyor, Pod'lar ne durumda, uygulama neden hâlâ yanıt veriyor? Aynı yükseltmeyi `--wait --timeout 60s` ile tekrarlayın ve farkı açıklayın. Çalışan son revizyona geri dönün, bitince `helm uninstall` çalıştırın.
3. `overlays/prod` klasörünü `overlays/dev` olarak kopyalayın. Kopyada `replicas` ve `patches` bölümlerini silin, etiketi `env: dev` yapın ve `namePrefix: dev-` ekleyin. `oc kustomize` çıktısında nesne adlarına ve Route'un hangi Service'i gösterdiğine bakın. Uygulayıp `curl` ile deneyin: Neden yanıt alamıyorsunuz? Bitince `oc delete -k` ile silin ve `overlays/dev` klasörünü kaldırın.

## Temizlik

```bash
oc delete project i02-packages
```

Developer Sandbox'ta projeyi silmeyin. Adımlardaki `oc delete` ve `helm uninstall` komutları bu labın nesnelerini zaten kaldırdı; kontrol edin:

```bash
oc get deployment,service,route
```
