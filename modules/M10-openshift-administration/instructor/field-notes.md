# M10 — Öğrenirken Notlarım (Blok A)

Bu dosya, M10 Blok A'yı öğrenci gözüyle çalışırken aldığım notlar içindir:

- `crc-host` üzerinde gördüğüm gerçek çıktılar (sırsız);
- ölçtüğüm süreler (özellikle `authentication` ve `openshift-apiserver` yayılımları);
- takıldığım yerler;
- materyalde düzeltilmesi gerekenler.

Dosyayı ben doldururum. Her madde modül kapanmadan önce materyale işlenir ve "işlendi → hedef" olarak işaretlenir. Aşağıdaki "Doğrulanmalı listesi", ders notunda ve lablarda "doğrulanmalı" diye işaretlenmiş maddelerin tek yerde toplanmış halidir.

> **Uyarı — Bu blokta parola ve token sızdırma riski yüksektir.** Gerçek komut çıktılarını buraya değil, `evidence/LAB-10-NN/` altına koyun; burada yalnızca bağlantısını verin. Aşağıdakiler **hiçbir zaman** kaydedilmez:
>
> - lab kullanıcılarının parolaları, `M10_PW` değeri;
> - HTPasswd dosyası veya satırları (`~/m10/backup/htpasswd`, `~/m10/work/users.htpasswd`; bcrypt özetleri dahil);
> - `oc whoami -t` çıktısı, `$TOKEN` değeri, `oc create token` çıktısı, `oc login --token=…` satırları;
> - `-v=7`, `-v=8`, `-v=9` çıktıları (`Authorization: Bearer …` başlığı içerir);
> - `kubeadmin` ve `developer` parolaları ile `crc console --credentials` çıktısı;
> - `~/m10/kc/*` kubeconfig dosyaları, `~/.kube/config`, `oc config view --raw` çıktısı, `~/.crc/machines/crc/kubeconfig`;
> - `oc get secret htpass-secret -o yaml` çıktısı.
>
> Kaydetmeden önce şunları yer tutucuyla değiştirin: GCP proje kimliği → `<PROJE_ID>`; VM adı → `<VM_ADI>`; harici IP → `<GENEL_IP>`; Linux kullanıcı adı → `<KULLANICI>`; e-posta → `<E_POSTA>`. Lab kullanıcı adları (`ayse`, `elif` …), OpenShift Local'ın iç adları (`api.crc.testing`), cluster içi IP'ler ve Pod adları kalabilir.

---

## Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih | |
| Lab makinesi | `crc-host` (GCP; bölge, makine türü, vCPU/RAM) / yerel |
| Etkin OpenShift Local | `crc version`: (2.65.0 / 5.0.0 veya 2.64.0 / 4.22.14) |
| `oc` | `oc version` (istemci / sunucu / Kubernetes): |
| Node | `oc get nodes -o wide` → ad, `VERSION`: |
| `htpasswd` | `rpm -q httpd-tools` (RHEL sürümü ve paket adı): |
| İkinci sürüm de denendi mi? | evet / hayır |
| Son yeniden doğrulama | `notes.md` bölüm 6.1 tablosunun doldurulduğu tarih: |

## Ölçtüğüm süreler

| Bölüm / lab | Planlanan | Ölçülen | Bekleme | Not |
|---|---|---|---|---|
| README okuma (1–5.4) | ~45 dk | | — | |
| README okuma (5.5–5.10) | ~60 dk | | — | |
| README okuma (5.11–5.15, 6–14) | ~60 dk | | — | |
| LAB-10-01 | 35 dk | | — | |
| LAB-10-02 | 35 dk | | `authentication` yayılımı: | |
| LAB-10-03 | 55 dk | | — | |
| LAB-10-04 | 45 dk | | Token dolumu (10 dk): | |
| LAB-10-05 | 35 dk | | — | |
| LAB-10-06 | 40 dk | | `openshift-apiserver` yayılımı (Adım 4 / 7 / 9): | |
| LAB-10-07 | 35 dk | | — | |
| LAB-10-08 | 50 dk | | `authentication` + `openshift-apiserver`: | |
| Blok A tam sıfırlama | ~10 dk | | Yayılımlar: | |
| Mini proje | — | | — | |
| Demo D1 / D2 / D3 / D4 provası | ~5 / ~8 / ~8 / ~6 dk | | D4 hazırlığı: | |

> **Not:** Planlanan süreler lab dosyalarındaki ve `notes.md` bölüm 1'deki tahminlerdir. Ölçülen süreler buraya yazıldıktan sonra o iki yer güncellenir.

## Takıldığım yerler

| # | Lab / adım | Ne oldu (birebir hata iletisi, sırsız) | Nasıl çözdüm | Materyale işlenecek mi? → hedef |
|---|---|---|---|---|
| 1 | | | | |
| 2 | | | | |
| 3 | | | | |

## Beklenmeyen çıktılar

Materyaldeki "Örnek çıktı" ile gerçek çıktının farklı olduğu yerler.

| # | Lab / adım | Materyalde yazan | Gerçekte gördüğüm (sırsız, kısa) | `evidence/` bağlantısı |
|---|---|---|---|---|
| 1 | | | | |
| 2 | | | | |

## Materyal düzeltmeleri

| # | Dosya / bölüm | Sorun (yazım, yanlış bilgi, eksik açıklama, akış) | Önerilen düzeltme | Durum (açık / işlendi → hedef) |
|---|---|---|---|---|
| 1 | | | | |
| 2 | | | | |

## Doğrulanmalı listesi

Her maddeyi ilk provada kapatın. "Sonuç" sütununa gözlemi (sırsız), "İşlendi" sütununa materyalde güncellenen yeri yazın.

> **Not — "Kaynaktan kapatıldı" ne demek?** 2026-12-10 yazımında bazı maddeler resmî belge veya kaynak kodla kesinleştirildi (lab "Doğrulama Durumu" tablolarında listeli). Bunlar **çalıştırma kanıtı değildir**: provada gözleminizi ekleyin; kaynakla çelişen bir gözlem olursa gözlem kazanır ve materyal düzeltilir.

### Ortak / ders notu

| # | Madde | Nerede | Nasıl doğrulanır | Sonuç | İşlendi |
|---|---|---|---|---|---|
| D-01 | Kubernetes bürünmesinde (`--as`) OpenShift `Group` üyeliklerinin otomatik eklenip eklenmediği | README 5.2; LAB-10-01 Adım 8 | Gruba bağlı bir yetkiyi `--as=<üye>` ile `--as-group` vermeden sorun | Kaynaktan kapatıldı (`k8s.io/apiserver` `release-1.35` `impersonation.go`): yalnızca `system:authenticated` eklenir; OpenShift `Group` üyelikleri eklenmez. Prova gözlemi: | README 5.2; LAB-10-01 Adım 8 ve Doğrulama Durumu |
| D-02 | Varsayılan SCC listesinin iki sürümdeki dağılımı (`restricted-v3`, `nested-container`) | README 5.9 | `oc get scc` (iki sürüm) | Kaynaktan kapatıldı (cluster-kube-apiserver-operator `bindata/bootkube/scc-manifests/`, `release-4.22` ve `release-5.0`): iki SCC de iki sürümde varsayılan; `restricted-v2`/`-v3` `groups: []`, erişim `system:openshift:scc:<scc>` CRB'si ile; `anyuid` `groups: [system:cluster-admins]`. Prova gözlemi: | README 5.9, 5.15; LAB-10-04 Adım 6; LAB-10-01 Adım 7 |
| D-03 | `FailedScheduling` ileti biçimi (Kubernetes 1.35 ↔ 1.36) | README 5.14; LAB-10-07 | LAB-10-07 Adım 2, 5 | | |
| D-04 | Developer Sandbox'ta kullanıcının proje rolü (`admin` mı `edit` mi) | README 7; LAB-10-03, LAB-10-04 | Sandbox'ta `oc get rolebindings`, `oc auth can-i --list` | | |
| D-05 | `httpd-tools` paket adının RHEL 10'da aynı olması | README 3; notes.md 6.3 | `dnf info httpd-tools` | | |
| D-06 | `remove-role/cluster-role-from-user`'ın boş kalan bağı silmesi | README 5.6; LAB-10-03 Adım 8; demo-script D2 | `oc get clusterrolebinding <ad>` → `NotFound` | Kaynaktan kapatıldı (`openshift/oc` `pkg/cli/admin/policy/modify_roles.go`): özne listesi boşalan bağ silinir; istisna `rbac.authorization.kubernetes.io/autoupdate: "false"` taşıyan bağ (boş haliyle korunur). Prova gözlemi: | LAB-10-03 Adım 8; demo-script D2 |

### Kaynaktan kapatılan ek maddeler (2026-12-10)

Bu maddeler materyalde zaten kesin dille yazılıdır; kaynakları burada toplanır. Provada çelişen bir gözlem olursa gözlem kazanır.

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| E-01 | `add-scc-to-user` ile RoleBinding oluşması | Kaynaktan kapatıldı (`openshift/oc` `pkg/cli/admin/policy/modify_scc.go`, `ExplicitNamespace`): `-n` açıkça verilirse o projede `system:openshift:scc:<scc>` RoleBinding'i, verilmezse aynı adlı ClusterRoleBinding oluşur. Prova gözlemi: | README 5.9; LAB-10-04 |
| E-02 | Bootstrap proje şablonunun parametre sırası | Kaynaktan kapatıldı (`openshift/oc` `release-4.22` `pkg/cli/admin/createbootstrapprojecttemplate/sample_template.go`): `PROJECT_NAME`, `PROJECT_DISPLAYNAME`, `PROJECT_DESCRIPTION`, `PROJECT_ADMIN_USER`, `PROJECT_REQUESTING_USER`. Prova gözlemi: | LAB-10-06 Adım 1 |
| E-03 | `oc adm policy remove-user` komutunun varlığı | Kaynaktan kapatıldı (`openshift/oc` `pkg/cli/admin/policy/`): komut var, öznenin projedeki bütün bağlarını kaldırır. Prova gözlemi: | README 5.6 |
| E-04 | OpenShift Local'da Build, DeploymentConfig, ImageRegistry capability'leri | Kaynaktan kapatıldı (`crc-org/snc` kurulum yapılandırması): üçü de açık. `SECRETS` sütun değeri L4-09'da açık | README 5.8; LAB-10-04 Adım 1 |
| E-05 | OpenShift Local OAuth CR değerleri | Kaynaktan kapatıldı (`crc-org/snc` `oauth_cr.yaml`): `accessTokenMaxAgeSeconds: 31536000`, sağlayıcı adı `developer`, Secret `htpass-secret`. Prova gözlemi: | LAB-10-02 Doğrulama Durumu |

### LAB-10-01

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L1-01 | OpenShift Local'daki Pod → SCC dağılımı | Kısmen kaynaktan kapatıldı: SCC adları varsayılan listeden (D-02). Sayılar açık | LAB-10-01 Adım 7 notu |
| L1-02 | `crc-admin` / `crc-developer` context adları ve sayısı | | |
| L1-03 | `sudoer` cluster rolünün kural metni | | |
| L1-04 | `--as` ile `projectrequests` sorgusunda `--as-group=system:authenticated:oauth` farkı | Kaynaktan kapatıldı (`impersonation.go`; D-01): `self-provisioner` `system:authenticated:oauth`'a bağlı olduğundan `--as-group=system:authenticated:oauth` verilmeden sonuç `no` çıkar. Prova gözlemi: | LAB-10-01 Adım 8 |

### LAB-10-02

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L2-01 | `authentication` yayılım süresi ve `oauth-openshift` Pod etiketi | Etiket kaynaktan kapatıldı (cluster-authentication-operator `bindata/oauth-openshift/deployment.yaml`): `app=oauth-openshift`. Yayılım süresi açık (ölçülmedi) | LAB-10-02 Adım 5 |
| L2-02 | `ca.crt`'nin kubeconfig'ten çıkarılabilmesi (`certificate-authority-data` var mı) | | |
| L2-03 | `User` silinince mevcut token'ın geçersizleşmesi | Kaynaktan kapatıldı (oauth-apiserver `pkg/tokenvalidation/tokenauthenticator.go`, `uidvalidator.go`): token her istekte bağlı `User` nesnesiyle (ad + UID) eşleştirilir; `User` yoksa istek `Unauthorized`. Prova gözlemi: | LAB-10-02 ilgili adım ve Doğrulama Durumu |
| L2-04 | İki sürümde aynı davranış | | |

### LAB-10-03

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L3-01 | Matrisin 16 hücresinin beklenen değerleri (`check-matrix.sh`) | | |
| L3-02 | `oc adm policy` çıktı metinleri (`added:` / `removed:`) | | |
| L3-03 | `who-can` çıktı biçimi | | |
| L3-04 | `custom-columns` `ROLE` ifadesi | Düzeltildi: bir sütun tek JSON yolu alır; `KIND:.roleRef.kind,ROLE:.roleRef.name` olarak ikiye ayrıldı. Prova gözlemi: | LAB-10-03 ilgili adım |

### LAB-10-04

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L4-01 | SCC reddi `FailedCreate` iletisinin tam metni | | |
| L4-02 | PSA uyarısı (`would violate PodSecurity "restricted:latest"`) görünüp görünmediği | | |
| L4-03 | `scc-subject-review` / `scc-review` çıktı biçimi | Davranış kaynaktan kapatıldı (`openshift/oc` `pkg/cli/admin/policy/review.go`, `subject_review.go`): `-u` verilmezse soru çağıran adına sorulur (kubeadmin → `anyuid`); `scc-subject-review -z` tam SA kimliği kurmaz, `-u system:serviceaccount:NS:SA` kullanılır. Çıktı biçimi açık | LAB-10-04 Adım 8; README teşhis komutları; demo-script D3; `docs/oc-quick-reference.md` |
| L4-04 | `anyuid` bağından sonra PSA `warn`/`audit` etiketlerinin yeni değeri | | |
| L4-05 | `agnhost` image'ında `sh` bulunması | | |
| L4-06 | Projected token birim adı ve alanları | | |
| L4-07 | `remove-scc-from-user`'ın boş bağı silmesi | Kaynaktan kapatıldı (`modify_scc.go`, kaldırmayı `modify_roles.go` yapar; D-06): boşalan bağ silinir; `system:openshift:scc:anyuid` ClusterRole'ü varsayılan nesnedir, silinmez. Prova gözlemi: | LAB-10-04 Temizlik |
| L4-08 | 10 dakikalık token'ın dolma zamanlaması (tolerans) | Kaynaktan kapatıldı: TokenRequest en az 10 dk (`kubernetes` `release-1.35` `pkg/apis/authentication/validation/validation.go`, `MinTokenAgeSec`); JWT doğrulamasında ~60 sn saat kayması toleransı var (`pkg/serviceaccount/claims.go`, `jwt.DefaultLeeway`) → en az 11 dk beklenir. Prova gözlemi: | LAB-10-04 Adım 12; notes.md zaman tablosu |
| L4-09 | `oc get sa` `SECRETS` sütunu (ImageRegistry açıkken) | | |
| L4-10 | `ubi-minimal`'da `sleep infinity` | | |

### LAB-10-05

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L5-01 | `must specify …` iletisinde kaynak sırası ve tam metin | Sıra kaynaktan kapatıldı (`kubernetes` `release-1.35` `pkg/quota/v1/evaluator/core/pods.go`: `resources.List()` sıralı döner): alfabetik. Ön ekin tam metni açık | LAB-10-05 Adım 3 ve Doğrulama Durumu |
| L5-02 | `exceeded quota` tam metni | | |
| L5-03 | `describe clusterresourcequota` / `appliedclusterresourcequota` biçimi | | |
| L5-04 | `edit` rolünün `appliedclusterresourcequotas` okuyabilmesi | | |
| L5-05 | `oc run --overrides` ile kaynak değeri verme davranışı | | |

### LAB-10-06

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L6-01 | Şablon ve `projectRequestMessage` değişikliğinde `openshift-apiserver` Pod'larının yeniden yayılıp yayılmadığı ve süresi | Tetikleyici kaynaktan kapatıldı (cluster-openshift-apiserver-operator): iki alanın değişikliği de yayılım başlatır. Süre açık (ölçülmedi) | LAB-10-06 Adım 4, 7; notes.md zaman tablosu |
| L6-02 | Şablondaki `Project` etiketinin (`m10.course/template`) namespace'e geçmesi | | |
| L6-03 | Route trafiğinin `allow-from-openshift-ingress` ile izinli olması (OpenShift Local router'ı, host ağı) | Kaynaktan kapatıldı (cluster-network-operator `ingressconfig_controller.go`, `openshift-host-network-ns.yaml`): router HostNetwork ile çalıştığında trafik `openshift-host-network` namespace'inden gelir; bu namespace `policy-group.network.openshift.io/ingress=""` (eski: `network.openshift.io/policy-group=ingress`) etiketini taşır. Prova gözlemi: | LAB-10-06 Adım 6 ve hata tablosu |
| L6-04 | `Forbidden` + `projectRequestMessage` iletisinin biçimi | | |
| L6-05 | `oc process --local` ve `--dry-run=server` sınamasının sınırları | | |
| L6-06 | OpenShift Local'da `project.config.openshift.io/cluster` varsayılan `spec`'i | | |

### LAB-10-07

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L7-01 | OpenShift Local node'unun taint'siz olması | | |
| L7-02 | Proje seçicisi çakışma iletisi | | |
| L7-03 | Proje `admin`'inin `openshift.io/node-selector` annotation'ını değiştirememesi | | |
| L7-04 | DNS Pod etiket seçicisi ve toleration'ları; DaemonSet listesi | | |
| L7-05 | `typo` (`no PriorityClass with name …`) ret iletisi | | |
| L7-06 | `Preempted` olay metni (`ENV-07`) | | |

### LAB-10-08

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L8-01 | Kabul tablosunun 15 maddesinin beklenen değerleri | | |
| L8-02 | Proje `admin`'inin `deployer` Role'ünü oluşturabilmesi | | |
| L8-03 | Grup değişikliğinin yeniden giriş gerektirip gerektirmediği | Kaynaktan kapatıldı (oauth-apiserver `pkg/tokenvalidation/tokenauthenticator.go`): gruplar her istekte çözülür, yeniden giriş gerekmez. kube-apiserver webhook token önbelleği gecikmesinin süresi açık. Prova gözlemi: | LAB-10-08 hata tablosu ve Not; LAB-10-06 hata tablosu |
| L8-04 | Tam sıfırlama sonrası `oc get users` listesi ve sıfırlamanın süresi | | |

## Örnek çıktıların kanıtla değiştirilmesi

Her lab "Örnek çıktı" blokları taşır. Gerçek çıktı `evidence/` altına (sırsız) kaydedilince ilgili blok "Gerçek çıktı (`evidence/…`, tarih)" olarak güncellenir. Taint, topology spread ve preemption çıktıları `ENV-07` kurulana kadar örnek kalır (K-M10A-3).

| Lab / adım | Örnek çıktı bloğu | `evidence/` dosyası | Tarih | Güncellendi mi? |
|---|---|---|---|---|
| LAB-10-01 | Raporlar, patch, `--as` | `evidence/LAB-10-01/` | | |
| LAB-10-02 | Yayılım, giriş, gruplar (parola ve hash **yok**) | `evidence/LAB-10-02/` | | |
| LAB-10-03 | `check-matrix.sh`, `who-can` | `evidence/LAB-10-03/` | | |
| LAB-10-04 | 200/403, SCC reddi, `anyuid`, PSA etiketleri (token **yok**) | `evidence/LAB-10-04/` | | |
| LAB-10-05 | Ret iletileri, `describe quota` | `evidence/LAB-10-05/` | | |
| LAB-10-06 | Doğan proje, NetworkPolicy sınaması, geri alma | `evidence/LAB-10-06/` | | |
| LAB-10-07 | `FailedScheduling`, PDB | `evidence/LAB-10-07/` | | |
| LAB-10-07 | Taint, spread, preemption | `ENV-07` kanıtı | | |
| LAB-10-08 | Kabul tablosu, sıfırlama doğrulaması | `evidence/LAB-10-08/` | | |
| `demo-script.md` D1–D4 | Demo çıktıları | `evidence/M10-demos/` | | |

## Durum değişikliği

Bir lab baştan sona çalıştırılıp kanıtı `evidence/` altına kaydedildiğinde lab dosyasının "Doğrulama Durumu" bölümünü ben güncellerim (`DOCUMENTED` → `FUNCTIONALLY_VERIFIED`).

| Lab | Tarih | Ortam | Sonuç | Kanıt |
|---|---|---|---|---|
| LAB-10-01 | | | | |
| LAB-10-02 | | | | |
| LAB-10-03 | | | | |
| LAB-10-04 | | | | |
| LAB-10-05 | | | | |
| LAB-10-06 | | | | |
| LAB-10-07 | | | | |
| LAB-10-08 | | | | |
