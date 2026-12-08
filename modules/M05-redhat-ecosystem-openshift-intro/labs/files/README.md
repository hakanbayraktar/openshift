# M05 Lab Dosyaları

Bu klasör, M05 lablarında kullanılan manifest ve şablon dosyalarının hazır kopyalarını içerir. Her dosya, labdaki kod bloğunun içeriğiyle bayt bayt aynıdır.

Lablarda dosyaları yine kendiniz yazmanız önerilir. Bu kopyaları şu durumlarda kullanın:

- Kendi dosyanızı karşılaştırmak ve girinti hatasını bulmak için (`diff -u ~/m05/lab-05-02/web-route.yaml labs/files/lab-05-02/web-route.yaml`).
- Developer Sandbox'ta (ENV-00) Web Console'un **Import YAML** ekranına yapıştırmak için.
- Sınıfta zaman kazanmak için eğitmeninizin söylediği adımlarda.

## Dosyalar

| Klasör | Dosya | Labdaki yer | Not |
|---|---|---|---|
| `lab-05-01/` | `portal-map.md` | Adım 1 | "Nerede ne var" tablosu şablonu; manifest değildir. İçine hesap bilgisi veya sır yazmayın. |
| `lab-05-02/` | `web-deploy.yaml` | Adım A2 / B2 | M04 `labs/files/lab-04-04/web-deploy.yaml` ile bayt bayt aynı (`agnhost:2.68.0`, 3 kopya) |
| `lab-05-02/` | `web-svc.yaml` | Adım A2 / B2 | M04 `labs/files/lab-04-04/web-svc.yaml` ile bayt bayt aynı |
| `lab-05-02/` | `web-route.yaml` | Adım A5 / B5 | `route.openshift.io/v1`, edge TLS; Kubernetes'te (`kind`) uygulanamaz |
| `lab-05-02/` | `root-pod.yaml` | Adım A7 / B7 (isteğe bağlı) | **Kasıtlı olarak reddedilir** (`runAsUser: 0`); OpenShift'te oluşturulamaz |
| `lab-05-03/` | `decision-note.md` | Adım 1 | Karar notu şablonu; manifest değildir |

> **Uyarı:** `lab-05-02/` klasörünü `oc apply -f lab-05-02/` ile topluca uygulamayın: `root-pod.yaml` kasıtlı olarak reddedilen bir Pod içerir ve komut hata verir. Dosyaları labdaki sırayla, tek tek uygulayın.

## Doğrulama durumu

`STATICALLY_VALIDATED` değil, `DOCUMENTED`: Dosyalar 2026-12-07'de lab metnindeki bloklarla bayt bayt karşılaştırıldı ve `.yaml` dosyaları bir YAML ayrıştırıcısıyla okundu. `oc apply --dry-run=server` ve gerçek bir cluster'da çalıştırma yapılmadı. Lab metni değişirse bu dosyalar da güncellenmelidir.
