# Yardımcı Betikler

Bu klasör, labların kullandığı yardımcı betikleri içerir. Her betiğin başındaki yorum bloğu amacını, kullanımını ve dokunduğu dosyaları listeler; `--help` ile de kullanımı görebilirsiniz.

| Betik | Amaç | Kullanan lab | Doğrulama durumu |
|---|---|---|---|
| [`m01/broken-service.sh`](m01/broken-service.sh) | "Başlamayan servis" challenge'ı için `httpd`'nin sağlıklı halini kurar (`setup`), gizli arıza oluşturur (`break`, `break 2`), düzeltmeyi denetler (`check`) ve arızayı ve lab dosyalarını geri alır (`reset`; `httpd` paketini kaldırmaz). **Root olarak** (`sudo bash ...`) çalışır; container'da ve Debian ailesinde `NOT SUPPORTED` ile çıkar. | [LAB-01-08](../modules/M01-linux-fundamentals/labs/LAB-01-08-broken-service-challenge.md) | `STATICALLY_VALIDATED` |
| [`m02/site-challenge.sh`](m02/site-challenge.sh) | "Siteye erişemiyorum" challenge'ı için küçük bir web sitesi kurar (`setup`), gizli arıza oluşturur (`break`, `break 2`), düzeltmeyi denetler (`check`) ve her şeyi geri alır (`reset`). | [LAB-02-05](../modules/M02-networking-fundamentals/labs/LAB-02-05-site-unreachable-challenge.md) | `STATICALLY_VALIDATED` |

> **Not:** `STATICALLY_VALIDATED`, betiğin yalnızca sözdizimi denetiminden (`bash -n`) geçtiği anlamına gelir. Bu betikler henüz gerçek bir RHEL 10 makinesinde çalıştırılmadı; işlevsel olarak doğrulanmadı.

> **Uyarı:** Her betiği kendi labındaki gibi çalıştırın. `m02/site-challenge.sh` `sudo` ile değil, kendi kullanıcınızla çalışır; `sudo` gereken yerde (yalnızca `/etc/hosts` düzenlenirken) bunu kendisi söyler ve parolanızı ister. `m01/broken-service.sh` ise sistem servisini yönettiği için `sudo bash scripts/m01/broken-service.sh KOMUT` biçiminde root olarak çalışır. Root olarak çalıştıracağınız bir betiği önce okuyun (LAB-01-08'de arıza bölümünü challenge bittikten sonra).
