# M10 — VM Provası Kanıt Dizini (Blok A)

Bu dizin, M10 Blok A lablarının kursun GCP lab VM'inde (ENV-01, OpenShift Local) yapılan provasının kanıtlarını listeler. Bütün lablar `DOCUMENTED` durumundadır; prova sonucu her labın "Doğrulama Durumu" tablosundaki "Prova" satırında da yazar. Provada önce LAB-10-01 … LAB-10-05, ardından cluster'ı başka çalışma kullanmıyorken ikinci bir geçişte LAB-10-06 … LAB-10-08 çalıştırıldı. İkinci geçişteki cluster genelindeki değişiklikler (proje şablonu, `self-provisioners`, node etiketi, HTPasswd) yalnızca labların öngördüğü kadar yapıldı ve sonunda geri alınıp doğrulandı (aşağıda "Prova sonrası").

| Alan | Değer |
|---|---|
| Tarih | 2026-12-10 |
| Ortam | GCP Compute Engine VM, RHEL 10.3, OpenShift Local (ENV-01 düzeni, [`gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md)) |
| Sürümler | OpenShift Local (CRC) 2.65.0, OpenShift 5.0.0 (Kubernetes 1.36), `oc` 5.0.0, `httpd-tools` 2.4.63 |
| Kullanıcı | Yönetici adımları `oc login -u kubeadmin` yerine `crc-admin` context'inin ayrı bir kubeconfig kopyasıyla çalıştırıldı (paylaşılan kubeconfig'in context'i değişmesin diye; `kubeadmin` parolası hiç kullanılmadı ve yazdırılmadı). LAB-10-01 Bölüm A `developer`'ın ayrı kubeconfig dosyasındaki girişiyle; LAB-10-02/03'te `ayse` ve `denetci`, LAB-10-06'da `can` ve `denetci`, LAB-10-08'de `elif`, `burak`, `deniz` gerçek girişle (ayrı kubeconfig dosyaları); diğer denemeler `--as`/`--as-group` ile |
| Kimlik sağlayıcı | İki geçişte de aynı yöntem. LAB-10-02 öncesi `htpass-secret` Secret'ı ve `OAuth cluster` nesnesi VM'de yedeklendi (yalnızca VM'de, mode 600, hiç yazdırılmadı). Lab kullanıcıları **eklendi**; `developer` ve `kubeadmin` satırlarına dokunulmadı. Blok sonunda Secret yedekten geri yüklendi; Secret verisinin ve `OAuth` `spec`'inin SHA-256 özeti prova öncesindekiyle **aynı** çıktı; `authentication` ClusterOperator'ı `True False False`'a döndü; `developer` ayrı bir kubeconfig ile yeniden giriş yapabildi; yedek dosyaları silindi |
| Maskeleme | Linux kullanıcı adı `/home/kullaniciadi` ve `kullaniciadi` olarak maskelendi. Parola (VM'de `openssl rand` ile üretildi), HTPasswd özetleri, token'lar, kubeconfig içerikleri hiçbir çıktıya ve görüntüye girmedi; token yalnızca uzunluğuyla gösterildi. `oauthaccesstokens` adları `sha256~…` olarak kısaltıldı. `User`/`Identity` UID'leri gizli bilgi olmadığı için bırakıldı |

## Lablar

| Lab | Prova sonucu | Gerçek çıktıların yeri |
|---|---|---|
| LAB-10-01 — Yönetici gözüyle `oc` | geçti (ENV-01; ön kontrol, Adım 1–9, Sonuç Doğrulaması, Temizlik). **Farklı çıkan:** run-level namespace'lerinde `<none>` SCC; `can-i`'nin cluster kapsamlı kaynakta `Warning` satırı; `developer`'ın bürünme reddi `cannot impersonate-on:user-info:list` (Kubernetes 1.36 kısıtlı bürünme). ENV-00 ve Challenge'lar prova edilmedi | Lab metni; `labs/images/LAB-10-01-*.png` |
| LAB-10-02 — HTPasswd, kullanıcılar, gruplar | geçti (ENV-01; Adım 1–9, Sonuç Doğrulaması, Challenge 1 ve 3, Blok sonu tam geri alma). **Farklı çıkan:** Secret'taki HTPasswd dosyası son satır sonu olmadan geliyor, `htpasswd` eklemesi son satırı bozuyor → Adım 2'ye düzeltme eklendi; `User` silindikten sonra token ~121 sn daha kabul edildi ve token kaydı kaldı → Adım 9'a `oc delete oauthaccesstokens` eklendi. Yayılım 1–3 dk. Challenge 2 prova edilmedi | Lab metni; `labs/images/LAB-10-02-*.png`; Challenge: `instructor/images/LAB-10-02-challenge-1-3.png` |
| LAB-10-03 — RBAC rol matrisi | geçti (ENV-01; Adım 1 ve 3–9, Sonuç Doğrulaması, Temizlik, Challenge 2 ve 3). 16 hücre tasarımla aynı (kasıtlı fazla yetkiyle 15/1, düzeltince 16/0). **Farklı çıkan:** `who-can` listesi uzun → Adım 8 komutu `grep -v 'system:serviceaccount:'` olarak değiştirildi. Challenge 1 ve ENV-00 prova edilmedi | Lab metni; `labs/images/LAB-10-03-*.png`; Challenge 3: `instructor/images/LAB-10-03-challenge-3.png` |
| LAB-10-04 — ServiceAccount, token, SCC | geçti (ENV-01; Adım 1–12, Sonuç Doğrulaması, Temizlik, Challenge 2 ve 3). Token 659. saniyede kabul, 669. saniyede ret. **Farklı çıkan:** `oc get sa`'da `SECRETS` sütunu yok; rol bağlandıktan hemen sonra `scc-subject-review` bir kez `<none>` döndü (RBAC önbelleği). Challenge 1 prova edilmedi | Lab metni; `labs/images/LAB-10-04-*.png`; Challenge: `instructor/images/LAB-10-04-challenge-2.png`, `-challenge-3.png` |
| LAB-10-05 — Kota, LimitRange, ClusterResourceQuota | geçti (ENV-01; Adım 1–6, Sonuç Doğrulaması, Temizlik, Challenge 1 ve 2). Bütün ret iletileri kaynak koddan beklenen metinle aynı. Adım 2'ye `oc get pod naked`, Adım 5'e `sleep 10` eklendi. Challenge 3 ve ENV-00 prova edilmedi | Lab metni; `labs/images/LAB-10-05-*.png`; Challenge: `instructor/images/LAB-10-05-challenge-1.png`, `-challenge-2.png` |
| LAB-10-06 — Proje şablonu ve self-servis | geçti (ENV-01; ön kontrol, Adım 1–9, Temizlik, Challenge 3). Varsayılan proje `spec`'i `{}`. Üç `openshift-apiserver` yayılımı 132 / 170 / 180 sn; yayılım sırasında OpenShift API'leri `ServiceUnavailable`. **Farklı çıkan:** Adım 6'nın router sınaması ilk denemede boş döndü, yeniden denemede geçti → komuta `getent hosts "$HOST"` eklendi; Adım 1'in `grep`'i iç içe `kind:` satırlarını da gösteriyor. Challenge 1 ve 2 prova edilmedi | Lab metni; `labs/images/LAB-10-06-*.png`; Challenge 3: `instructor/images/LAB-10-06-challenge-3.png` |
| LAB-10-07 — Pod yerleşimi | geçti (ENV-01; ön kontrol, Adım 1–9'un tek node kısmı, Sonuç Doğrulaması, Temizlik, Challenge 1–3). **Çalıştırılmadı:** taint ve preemption (tek node'da platform Pod'larını etkiler, K-M10A-3); `NoExecute`, cordon ve drain hiç kullanılmadı. **Farklı çıkan:** 1.36 `FailedScheduling` iletisinde `no new claims to deallocate,`; Challenge 2'de 5 kopyada `web-pdb-max` 0 (beklenen 1; doğrulanmalı). `ENV-07` çıktıları örnek kalır | Lab metni; `labs/images/LAB-10-07-*.png`; Challenge: `instructor/images/LAB-10-07-challenge-1.png`, `-2.png`, `-3.png` |
| LAB-10-08 — NaaS v1 challenge | kısmen geçti (ENV-01; çözüm yolu G1–G6, kabul maddeleri 1–13 ve 15, gerçek giriş kontrolü, Challenge 3, Blok A tam sıfırlama). Madde 14 (`ClusterResourceQuota`) prova betiğindeki bir kabuk hatası yüzünden asıl akışta oluşmadı; aynı YAML sıfırlamadan sonra iki boş `team=b` namespace'te ek provada sınandı. Yayılımlar: G1 149 sn, G2 180 sn, sıfırlama 151 sn. G7, Challenge 1 ve 2 prova edilmedi | Lab metni; `labs/images/LAB-10-08-*.png`; çözüm yolu: `instructor/images/LAB-10-08-*.png` |

Prova sırasında elde edilen gözlemler `instructor/field-notes.md` içinde "Prova gözlemi" notlarıyla işaretlidir.

> **Not:** Komut satırı çıktıları doğrudan lab metinlerine "Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10)" başlığıyla işlendi. Terminal görüntüleri bu çıktılardan üretildi; kırmızı çerçeveli numaralar, görüntünün altındaki "Görüntüde neye bakmalısınız?" listesiyle eşleşir. Uzun `last-applied-configuration` annotation'ları `{…}` veya `…`, `oc new-project`'in yardım metni `…`, PSA uyarılarının ayrıntısı `(…)` ile kısaltıldı; kısaltmalar metinde belirtildi.

## Prova sonrası

- Provada açılan bütün projeler (`m10-oc`, `m10-a-dev`, `m10-a-prod`, `m10-sa-scc`, `m10-quota-a`, `m10-quota-b`) labların Temizlik adımlarıyla silindi; `m10-` ile başlayan proje kalmadı.
- Cluster kapsamlı nesneler: `course=m10` etiketli `Group`, `ClusterRole`, `ClusterRoleBinding` ve `ClusterResourceQuota` kalmadı; `system:openshift:scc:*` bağlarında `m10-` projelerinden özne yok; lab kullanıcılarının `User`, `Identity` ve `OAuthAccessToken` kayıtları silindi (`oc get users` yalnızca `developer` ve `kubeadmin`).
- Varsayılan SCC'lere, varsayılan ClusterRole'lere, `self-provisioners` bağına, proje şablonuna (`project.config.openshift.io/cluster` `spec` boş), node'lara ve MachineConfig'lere dokunulmadı.
- VM'deki lab parolası dosyası, kubeconfig kopyaları ve yedek dosyaları silindi. Cluster, VM ve OpenShift Local çalışır durumda bırakıldı.

İkinci geçiş (LAB-10-06 … LAB-10-08) sonrası, lab öncesinde VM'de kaydedilen kopyalarla karşılaştırma (2026-12-10):

| Kontrol | Sonuç |
|---|---|
| `htpass-secret` verisinin SHA-256 özeti | aynı |
| `OAuth cluster` `spec`'inin SHA-256 özeti | aynı |
| `self-provisioners` bağının `roleRef` + `subjects` + etiket + annotation özeti | aynı (`system:authenticated:oauth`, `autoupdate: "true"`) |
| `project.config.openshift.io/cluster` `spec` | `{}` (aynı); `openshift-config`'te şablon yok |
| Node `crc` etiketleri (10) ve taint/`unschedulable` | birebir aynı (taint yok) |
| ClusterOperator'lar | hepsi `True False False` (`authentication`, `kube-apiserver`, `openshift-apiserver` dahil) |
| Kullanıcı, kimlik, grup | yalnızca `developer` ve `kubeadmin`; grup yok; lab kullanıcılarının `OAuthAccessToken` kaydı yok |
| Kurs nesneleri | `course=m10` etiketli cluster kapsamlı nesne yok; `m10-*` namespace yok; `PriorityClass` listesi yalnızca üç hazır sınıf |
| `developer` girişi | ayrı kubeconfig ile giriş ve `oc new-project` çalıştı; yeni projede kota, `LimitRange`, NetworkPolicy yok; test projesi silindi, token geçersiz kılındı |
