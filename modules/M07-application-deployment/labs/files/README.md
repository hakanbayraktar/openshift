# M07 Lab Dosyaları

Bu klasör, M07 lablarında `oc apply -f` ile uygulanan manifest dosyalarını içerir. Lab metinleri her dosyanın tamamını veya önemli bölümünü alıntı olarak gösterir ve satır satır açıklar; uygulanan dosyanın kendisi buradadır.

Lablarda bu klasörü `M07_FILES` değişkeniyle kullanırsınız:

```bash
M07_FILES=~/openshift/modules/M07-application-deployment/labs/files
ls "$M07_FILES"
```

**Açıklama:** Kurs reposu `~/openshift` dizinine klonlanmış olmalıdır (`git clone https://github.com/hakanbayraktar/openshift.git ~/openshift`). Repoyu klonlayamıyorsanız değişkeni web adresi olarak tanımlayın: `M07_FILES=https://raw.githubusercontent.com/hakanbayraktar/openshift/main/modules/M07-application-deployment/labs/files`. `oc apply -f` web adresini de kabul eder; dosyayı okumak için `cat` yerine `curl -s` kullanırsınız.

> **İpucu:** Bir dosyayı uygulamadan önce okuyun (`cat`). Challenge'larda YAML'ı önce kendiniz yazın; hazır kopyayı yalnızca karşılaştırmak için kullanın: `diff -u benim-dosyam.yaml "$M07_FILES/lab-07-04/notes-api-docker.yaml"`.

## Dosyalar

| Klasör | Dosya | Labdaki yer | İçerik | Not |
|---|---|---|---|---|
| `lab-07-02/` | `allow-same-namespace.yaml` | Ek-2 (yalnızca ENV-01) | `NetworkPolicy`: projedeki bütün Pod'lara yalnızca aynı projeden bağlantı | `course-lab: lab-07-02` etiketli; Ek-2 sonunda silinir |
| `lab-07-02/` | `allow-from-openshift-ingress.yaml` | Ek-2 (yalnızca ENV-01) | `NetworkPolicy`: router projesinden (`policy-group.network.openshift.io/ingress`) ve host network'ten (`policy-group.network.openshift.io/host-network`) bağlantı | `course-lab: lab-07-02` etiketli. İkinci seçici, router'ın HostNetwork ile çalıştığı OpenShift Local'da (`platform: none`) gereklidir. ENV-00'da uygulamayın: Sandbox'ın hazır politikalarıyla aynı adı taşır |
| `lab-07-03/` | `tls-app-service.yaml` | Adım 2 | `Service` `tls-app`, `https` adlı 8443 portu | Annotation lab komutuyla (`oc annotate`) ayrıca eklenir |
| `lab-07-03/` | `tls-app-deployment.yaml` | Adım 3 | `Deployment` `tls-app`: `agnhost:2.68.0 netexec` HTTPS sunucusu, `tls-app-cert` Secret'ı `/etc/tls`'e bağlı, `restricted-v2` uyumlu `securityContext` | `tls-app-cert` Secret'ı oluşmadan Pod `ContainerCreating`'de bekler |
| `lab-07-04/` | `notes-api-docker.yaml` | Challenge 1 (çözüm) | `ImageStream` + `BuildConfig` `notes-api-docker`: Docker stratejisi, `dockerfilePath: Containerfile`, `contextDir: applications/notes-app/api` | Challenge çözümüdür; ders notu 5.7.6 aynı `spec`'i alıntılar |

> **Uyarı:** Klasörleri `oc apply -f lab-07-03/` gibi topluca uygulamayın. Labdaki sırayı izleyin: `tls-app-service.yaml` ve `oc annotate` önce gelir, ardından `tls-app-deployment.yaml`.

## Doğrulama durumu

`DOCUMENTED`: Dosyalar 2026-12-08'de lab metinlerindeki önceki satır içi bloklardan bayt bayt aktarıldı ve bir YAML ayrıştırıcısıyla okundu (Ruby Psych). `apiVersion` değerleri (`networking.k8s.io/v1`, `v1`, `apps/v1`, `image.openshift.io/v1`, `build.openshift.io/v1`) OpenShift 4.22 ve 5.0 için geçerlidir (ders notu bölüm 7). `oc apply --dry-run=client/server` ve kubeconform çalıştırılmadı (araçlar inceleme makinesinde kurulu değil); gerçek bir cluster'da uygulanmadı. Lab metni değişirse bu dosyalar da güncellenmelidir.
