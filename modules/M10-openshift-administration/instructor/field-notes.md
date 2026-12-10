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
| LAB-10-01 | 35 dk | | — | Provada (betikle, okuma süresi yok) birkaç dakika |
| LAB-10-02 | 35 dk | | `authentication` yayılımı: | Provada her yayılım 1–3 dk (yeni Pod ~27 sn, Operator 62–181 sn; geri yüklemede 80/97 sn) |
| LAB-10-03 | 55 dk | | — | |
| LAB-10-04 | 45 dk | | Token dolumu (10 dk): | Provada token 659. sn kabul, 669. sn ret |
| LAB-10-05 | 35 dk | | — | Provada betikle ~3 dk (bekleme dahil) |
| LAB-10-06 | 40 dk | | `openshift-apiserver` yayılımı (Adım 4 / 7 / 9): | Provada eski Pod 121 / 159 / 170 sn'de gitti, Operator 132 / 170 / 180 sn'de oturdu; yayılım sırasında OpenShift API'leri `ServiceUnavailable` |
| LAB-10-07 | 35 dk | | — | Provada bekleme yok; `picky` etiketten 3 sn sonra `Running` |
| LAB-10-08 | 50 dk | | `authentication` + `openshift-apiserver`: | Provada G1 `authentication` 149 sn, G2 `openshift-apiserver` 180 sn |
| Blok A tam sıfırlama | ~10 dk | | Yayılımlar: | Provada iki yayılım birlikte 151 sn (`openshift-apiserver` 151, `authentication` 138) |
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
| 1 | LAB-10-02 Adım 2 | Dosyaya `htpasswd -B -i` ile ekleme | Secret'taki dosya son satır sonu olmadan geliyor; ekleme son satırı bozuyor (sahte dosyada denendi). Adım 2'ye satır sonu düzeltmesi eklendi | Lab metni (Adım 2 Gerçek çıktı) |
| 2 | LAB-10-02 Adım 9 | `User` silinince token hemen geçersiz | ~121 sn sonra `Unauthorized`; `OAuthAccessToken` kaydı kalıyor | Lab metni (Adım 9) |
| 3 | LAB-10-01 Adım 8 | `cannot impersonate` iletisi | `cannot impersonate-on:user-info:list resource "nodes"` (Kubernetes 1.36) | Lab metni (Adım 8) |
| 4 | LAB-10-03 Adım 8 | `who-can … \| sed -n '1,25p'` `zeynep`'i gösterir | İlk 25 satır SA'larla doldu; komut değiştirildi | Lab metni (Adım 8) |
| 5 | LAB-10-04 Adım 1 | `oc get sa` `SECRETS` sütunu | Sütun yok | Lab metni (Adım 1) |
| 6 | LAB-10-04 Challenge 2 | Rol bağlanınca `scc-subject-review` hemen `nonroot-v2` | İlk sorgu `<none>`, birkaç sn sonra `nonroot-v2` | `instructor/images/LAB-10-04-challenge-2.png` |
| 7 | LAB-10-05 Adım 6 | `describe clusterquota` `Annotations: <none>` | `last-applied-configuration` satırı; Sonuç Doğrulaması'ndaki `grep` bu satırı da yakalıyor | Lab metni (Adım 6, Sonuç Doğrulaması) |
| 8 | LAB-10-06 Adım 4, 7, 9 | Yayılım süresi ölçülmedi | Her yayılım 2–3 dk; yeni Pod eskisi gidene kadar `Pending`; bu sırada `routes`/`projects`/`templates` `ServiceUnavailable` | Lab metni (uyarı kutusu, Adım 4, hata tablosu) |
| 9 | LAB-10-06 Adım 6 | Router sınaması Pod adını döndürür | İlk denemede boş satır; iki dakika sonra `getent` satırıyla geçti. Olası neden Route adının `/etc/hosts`'a geç eklenmesi (kanıtlanmadı) | `labs/images/LAB-10-06-adim-6.png`, `-adim-6b.png` |
| 10 | LAB-10-06 Adım 1 | `grep -E '^\s+kind:'` yalnızca nesneleri gösterir | İç içe `roleRef.kind`/`subjects[].kind` satırları da çıkıyor | Lab metni (Adım 1) |
| 11 | LAB-10-07 Adım 2, 5 | `FailedScheduling` 1.35 biçimi | 1.36'da `no new claims to deallocate,` parçası | Lab metni (Adım 2, 5) |
| 12 | LAB-10-07 Challenge 2 | 5 kopyada `maxUnavailable: 1` → ALLOWED 1 | `rollout status`'tan 5 sn sonra 0 (gecikme olabilir; doğrulanmalı) | `instructor/images/LAB-10-07-challenge-2.png` |
| 13 | LAB-10-08 Sıfırlama 2 | Node etiketi satırı sessiz geçer | `label "m10-zone" not found.` ve `node/crc not labeled` yazıyor | Lab metni (Temizlik açıklaması) |

## Materyal düzeltmeleri

| # | Dosya / bölüm | Sorun (yazım, yanlış bilgi, eksik açıklama, akış) | Önerilen düzeltme | Durum (açık / işlendi → hedef) |
|---|---|---|---|---|
| 1 | | | | |
| 2 | | | | |

## Doğrulanmalı listesi

Her maddeyi ilk provada kapatın. "Sonuç" sütununa gözlemi (sırsız), "İşlendi" sütununa materyalde güncellenen yeri yazın.

> **Not — "Kaynaktan kapatıldı" ne demek?** 2026-12-10 yazımında bazı maddeler resmî belge veya kaynak kodla kesinleştirildi (lab "Doğrulama Durumu" tablolarında listeli). Bunlar **çalıştırma kanıtı değildir**: provada gözleminizi ekleyin; kaynakla çelişen bir gözlem olursa gözlem kazanır ve materyal düzeltilir.

> **Not — VM provası (2026-12-10):** LAB-10-01 … LAB-10-05 kursun GCP VM'inde (OpenShift Local 5.0.0, `crc-host`) prova edildi; ilgili maddelerin "Sonuç" sütununa "Prova gözlemi" notu eklendi ve işlendiği yer yazıldı. LAB-10-06 … LAB-10-08 ikinci geçişte, cluster'ı başka çalışma kullanmıyorken aynı VM'de prova edildi; bütün cluster değişiklikleri sonunda geri alındı ve özetle (SHA-256) doğrulandı. D-04, L2-04 (4.22.14), L7-06 (`ENV-07`) ve LAB-10-07 Challenge 2'nin `web-pdb-max` değeri açık kalır. Prova, bu dosyanın sahibinin kendi çalıştırmasının yerini tutmaz: kendi notlarınızı yukarıdaki tablolara ekleyin.

### Ortak / ders notu

| # | Madde | Nerede | Nasıl doğrulanır | Sonuç | İşlendi |
|---|---|---|---|---|---|
| D-01 | Kubernetes bürünmesinde (`--as`) OpenShift `Group` üyeliklerinin otomatik eklenip eklenmediği | README 5.2; LAB-10-01 Adım 8 | Gruba bağlı bir yetkiyi `--as=<üye>` ile `--as-group` vermeden sorun | Kaynaktan kapatıldı (`k8s.io/apiserver` `release-1.35` `impersonation.go`): yalnızca `system:authenticated` eklenir; OpenShift `Group` üyelikleri eklenmez. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `oc auth can-i create projectrequests --as=developer` → `no`; `--as-group=system:authenticated:oauth` eklenince `yes` (LAB-10-01 Adım 8). Grup yetkileri LAB-10-03'te yalnızca `--as-group` ile sınandı. Kaynakla aynı. | README 5.2; LAB-10-01 Adım 8 ve Doğrulama Durumu |
| D-02 | Varsayılan SCC listesinin iki sürümdeki dağılımı (`restricted-v3`, `nested-container`) | README 5.9 | `oc get scc` (iki sürüm) | Kaynaktan kapatıldı (cluster-kube-apiserver-operator `bindata/bootkube/scc-manifests/`, `release-4.22` ve `release-5.0`): iki SCC de iki sürümde varsayılan; `restricted-v2`/`-v3` `groups: []`, erişim `system:openshift:scc:<scc>` CRB'si ile; `anyuid` `groups: [system:cluster-admins]`. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 16 SCC listelendi; `restricted-v3` ve `nested-container` var (LAB-10-04 Adım 6). Kaynakla aynı. | README 5.9, 5.15; LAB-10-04 Adım 6; LAB-10-01 Adım 7 |
| D-03 | `FailedScheduling` ileti biçimi (Kubernetes 1.35 ↔ 1.36) | README 5.14; LAB-10-07 | LAB-10-07 Adım 2, 5 | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 1.36.5'te: `0/1 nodes are available: 1 node(s) didn't match Pod's node affinity/selector. no new claims to deallocate, preemption: 0/1 nodes are available: 1 Preemption is not helpful for scheduling.`; anti-affinity için `… didn't match pod anti-affinity rules. no new claims to deallocate, preemption: … 1 No preemption victims found for incoming pod.` 1.35 (4.22.14) gözlenmedi. | LAB-10-07 Adım 2, 5 |
| D-04 | Developer Sandbox'ta kullanıcının proje rolü (`admin` mı `edit` mi) | README 7; LAB-10-03, LAB-10-04 | Sandbox'ta `oc get rolebindings`, `oc auth can-i --list` | | |
| D-05 | `httpd-tools` paket adının RHEL 10'da aynı olması | README 3; notes.md 6.3 | `dnf info httpd-tools` | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `crc-host`'ta (RHEL 10.3) `htpasswd` hazırdı, paket `httpd-tools` 2.4.63-13.el10_2.8. Paket adı aynı. | README 3; LAB-10-02 ön kontrol |
| D-06 | `remove-role/cluster-role-from-user`'ın boş kalan bağı silmesi | README 5.6; LAB-10-03 Adım 8; demo-script D2 | `oc get clusterrolebinding <ad>` → `NotFound` | Kaynaktan kapatıldı (`openshift/oc` `pkg/cli/admin/policy/modify_roles.go`): özne listesi boşalan bağ silinir; istisna `rbac.authorization.kubernetes.io/autoupdate: "false"` taşıyan bağ (boş haliyle korunur). Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): LAB-10-03'te `remove-cluster-role-from-user` sonrası bağ `NotFound`; LAB-10-04 Adım 11'de `remove-scc-from-user` sonrası RoleBinding `NotFound`. Kaynakla aynı. | LAB-10-03 Adım 8; demo-script D2 |

### Kaynaktan kapatılan ek maddeler (2026-12-10)

Bu maddeler materyalde zaten kesin dille yazılıdır; kaynakları burada toplanır. Provada çelişen bir gözlem olursa gözlem kazanır.

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| E-01 | `add-scc-to-user` ile RoleBinding oluşması | Kaynaktan kapatıldı (`openshift/oc` `pkg/cli/admin/policy/modify_scc.go`, `ExplicitNamespace`): `-n` açıkça verilirse o projede `system:openshift:scc:<scc>` RoleBinding'i, verilmezse aynı adlı ClusterRoleBinding oluşur. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `add-scc-to-user anyuid -z scc-demo -n PROJE` → `ClusterRole/system:openshift:scc:anyuid -> scc-demo` RoleBinding'i; cluster kapsamlı bağda proje öznesi yok. `-n`'siz biçim denenmedi. | README 5.9; LAB-10-04 |
| E-02 | Bootstrap proje şablonunun parametre sırası | Kaynaktan kapatıldı (`openshift/oc` `release-4.22` `pkg/cli/admin/createbootstrapprojecttemplate/sample_template.go`): `PROJECT_NAME`, `PROJECT_DISPLAYNAME`, `PROJECT_DESCRIPTION`, `PROJECT_ADMIN_USER`, `PROJECT_REQUESTING_USER`. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `oc adm create-bootstrap-project-template` aynı beş parametreyi aynı sırayla üretti; kurs şablonuyla karşılaştırma `same parameters`. | LAB-10-06 Adım 1 |
| E-03 | `oc adm policy remove-user` komutunun varlığı | Kaynaktan kapatıldı (`openshift/oc` `pkg/cli/admin/policy/`): komut var, öznenin projedeki bütün bağlarını kaldırır. Prova gözlemi: | README 5.6 |
| E-04 | OpenShift Local'da Build, DeploymentConfig, ImageRegistry capability'leri | Kaynaktan kapatıldı (`crc-org/snc` kurulum yapılandırması): üçü de açık. `SECRETS` sütun değeri L4-09'da açık | README 5.8; LAB-10-04 Adım 1 |
| E-05 | OpenShift Local OAuth CR değerleri | Kaynaktan kapatıldı (`crc-org/snc` `oauth_cr.yaml`): `accessTokenMaxAgeSeconds: 31536000`, sağlayıcı adı `developer`, Secret `htpass-secret`. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `htpass-secret` ve sağlayıcı adı `developer` doğrulandı (`oc get users` → `developer:developer`, `developer:kubeadmin` kimlikleri). 365 günlük token ömrü değeri ayrıca okunmadı. | LAB-10-02 Doğrulama Durumu |

### LAB-10-01

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L1-01 | OpenShift Local'daki Pod → SCC dağılımı | Kısmen kaynaktan kapatıldı: SCC adları varsayılan listeden (D-02). Sayılar açık Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Dağılım: 40 `restricted-v2`, 21 `<none>` (run-level namespace'leri), 7 `privileged` ve diğerleri (`restricted-v3`, `nonroot-v2`, `hostpath-provisioner`, `node-exporter` …); `hostmount-anyuid` görülmedi. Sayılar kuruluma göre değişir. | LAB-10-01 Adım 7 ve Doğrulama Durumu |
| L1-02 | `crc-admin` / `crc-developer` context adları ve sayısı | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): İki hazır context: `crc-admin` (`kubeadmin/api-crc-testing:6443`) ve `crc-developer`; her `oc login`/`oc new-project` `<proje>/api-crc-testing:6443/<kullanıcı>` biçiminde yeni context ekler. | LAB-10-01 Adım 6 |
| L1-03 | `sudoer` cluster rolünün kural metni | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): İki kural: `users` `impersonate` `resourceNames: [system:admin]` ve `groups` `impersonate` `resourceNames: [system:masters]`. | LAB-10-01 Adım 9 |
| L1-04 | `--as` ile `projectrequests` sorgusunda `--as-group=system:authenticated:oauth` farkı | Kaynaktan kapatıldı (`impersonation.go`; D-01): `self-provisioner` `system:authenticated:oauth`'a bağlı olduğundan `--as-group=system:authenticated:oauth` verilmeden sonuç `no` çıkar. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Kaynakla aynı: `--as=developer` `projectrequests` için `no`, `--as-group=system:authenticated:oauth` eklenince `yes`. Ek gözlem: `developer`'ın kendi bürünme reddi `cannot impersonate-on:user-info:list resource "nodes"` biçiminde (Kubernetes 1.36 kısıtlı bürünme, KEP-5284). | LAB-10-01 Adım 8 |

### LAB-10-02

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L2-01 | `authentication` yayılım süresi ve `oauth-openshift` Pod etiketi | Etiket kaynaktan kapatıldı (cluster-authentication-operator `bindata/oauth-openshift/deployment.yaml`): `app=oauth-openshift`. Yayılım süresi açık (ölçülmedi) Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Yeni `oauth-openshift` Pod'u ~27 sn'de; Operator 62–181 sn arasında `True False False`. Tek kopya yüzünden ~25 sn yeni giriş yok. `oc set data`'dan hemen sonra `oc get co` eski durumu (`True False False`) gösterdi; önce Pod değişimini beklemek gerekir. Blok sonu geri yüklemede eski Pod 80 sn'de gitti, Operator 97 sn'de oturdu. | LAB-10-02 Adım 5, Temizlik; README 5.4 |
| L2-02 | `ca.crt`'nin kubeconfig'ten çıkarılabilmesi (`certificate-authority-data` var mı) | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Yöntem çalıştı: 8246 baytlık CA paketi; `oc login` sertifika sorusu sormadı. | LAB-10-02 Adım 6 |
| L2-03 | `User` silinince mevcut token'ın geçersizleşmesi | Kaynaktan kapatıldı (oauth-apiserver `pkg/tokenvalidation/tokenauthenticator.go`, `uidvalidator.go`): token her istekte bağlı `User` nesnesiyle (ad + UID) eşleştirilir; `User` yoksa istek `Unauthorized`. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `User` silindikten sonra eski token **hemen reddedilmedi**: 10 sn aralıklı denemede 121. saniyede `Unauthorized` (token doğrulama önbelleği). Token kaydı (`OAuthAccessToken`) `User` silinince kalıyor → `oc delete oauthaccesstokens --field-selector userName=…` eklendi. | LAB-10-02 ilgili adım ve Doğrulama Durumu |
| L2-04 | İki sürümde aynı davranış | | |

### LAB-10-03

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L3-01 | Matrisin 16 hücresinin beklenen değerleri (`check-matrix.sh`) | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 16 hücre tasarımla aynı: kasıtlı fazla yetkiyle 15 PASS / 1 FAIL, geri alınca 16 PASS. | LAB-10-03 Adım 7–9 |
| L3-02 | `oc adm policy` çıktı metinleri (`added:` / `removed:`) | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `clusterrole.rbac.authorization.k8s.io/edit added: "team-a-dev"`, `role.rbac.authorization.k8s.io/deployer added: …`, `… removed: …`; kullanıcı yoksa `Warning: User 'zeynep' not found`. | LAB-10-03 Adım 4–6, 8 |
| L3-03 | `who-can` çıktı biçimi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): İlk satır `resourceaccessreviewresponse.authorization.openshift.io/<unknown>`, sonra `Namespace:`, `Verb:`, `Resource: deployments.apps` satırları ve `Users:` / `Groups:` blokları; liste çok uzun (SA'lar) ve `Error during evaluation … crc-hostpath-external-health-monitor-controller-runner not found` satırı var. Komut `grep -v 'system:serviceaccount:'` ile süzülecek biçimde değiştirildi. | LAB-10-03 Adım 8 |
| L3-04 | `custom-columns` `ROLE` ifadesi | Düzeltildi: bir sütun tek JSON yolu alır; `KIND:.roleRef.kind,ROLE:.roleRef.name` olarak ikiye ayrıldı. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Ayrık sütunlar çalıştı. | LAB-10-03 ilgili adım |

### LAB-10-04

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L4-01 | SCC reddi `FailedCreate` iletisinin tam metni | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Tam metin LAB-10-04 Adım 7'de: `unable to validate against any security context constraint: [provider "anyuid": Forbidden: not usable by user or serviceaccount, provider restricted-v2: .containers[0].runAsUser: Invalid value: 0: must be in the ranges: […], provider restricted-v3: …]`. Kullanılabilen SCC'ler tırnaksız, kullanılamayanlar tırnaklı. | LAB-10-04 Adım 7 |
| L4-02 | PSA uyarısı (`would violate PodSecurity "restricted:latest"`) görünüp görünmediği | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Göründü: `Warning: would violate PodSecurity "restricted:latest": …` (beş ihlal); Deployment yine oluştu. | LAB-10-04 Adım 7 |
| L4-03 | `scc-subject-review` / `scc-review` çıktı biçimi | Davranış kaynaktan kapatıldı (`openshift/oc` `pkg/cli/admin/policy/review.go`, `subject_review.go`): `-u` verilmezse soru çağıran adına sorulur (kubeadmin → `anyuid`); `scc-subject-review -z` tam SA kimliği kurmaz, `-u system:serviceaccount:NS:SA` kullanılır. Çıktı biçimi açık Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `scc-subject-review` (çağıran adına) → `Deployment/legacy-root-app   anyuid`; `-u system:serviceaccount:…:default` → `<none>`; `scc-review -z default` yalnızca başlık satırı. Challenge 2'de rol bağlandıktan hemen sonra bir kez `<none>`, birkaç sn sonra `nonroot-v2` (RBAC önbelleği). | LAB-10-04 Adım 8; README teşhis komutları; demo-script D3; `docs/oc-quick-reference.md` |
| L4-04 | `anyuid` bağından sonra PSA `warn`/`audit` etiketlerinin yeni değeri | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `warn` ve `audit` → `baseline` (Adım 9'dan ~20 sn sonra bakıldı). | LAB-10-04 Adım 10; README 5.10 |
| L4-05 | `agnhost` image'ında `sh` bulunması | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `agnhost:2.68.0`'da `sh` ve `curl` var; Adım 4 yazıldığı gibi çalıştı. | LAB-10-04 Adım 4 |
| L4-06 | Projected token birim adı ve alanları | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Birim adı `kube-api-access-…` (projected), token `expirationSeconds: 3607`. | LAB-10-04 Adım 4 |
| L4-07 | `remove-scc-from-user`'ın boş bağı silmesi | Kaynaktan kapatıldı (`modify_scc.go`, kaldırmayı `modify_roles.go` yapar; D-06): boşalan bağ silinir; `system:openshift:scc:anyuid` ClusterRole'ü varsayılan nesnedir, silinmez. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Kaynakla aynı (RoleBinding `NotFound`). | LAB-10-04 Temizlik |
| L4-08 | 10 dakikalık token'ın dolma zamanlaması (tolerans) | Kaynaktan kapatıldı: TokenRequest en az 10 dk (`kubernetes` `release-1.35` `pkg/apis/authentication/validation/validation.go`, `MinTokenAgeSec`); JWT doğrulamasında ~60 sn saat kayması toleransı var (`pkg/serviceaccount/claims.go`, `jwt.DefaultLeeway`) → en az 11 dk beklenir. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Token 659. saniyede kabul, 669. saniyede ret (tolerans ~60 sn ile uyumlu). | LAB-10-04 Adım 12; notes.md zaman tablosu |
| L4-09 | `oc get sa` `SECRETS` sütunu (ImageRegistry açıkken) | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 5.0.0'da `oc get sa` çıktısında `SECRETS` sütunu **yok** (yalnızca `NAME`, `AGE`); `…-dockercfg-…` Secret'ları `oc get secrets`'ta görünüyor. | LAB-10-04 Adım 1 |
| L4-10 | `ubi-minimal`'da `sleep infinity` | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `legacy-root-app` Pod'u `anyuid` ile `Running` kaldı. | LAB-10-04 Adım 9 |

### LAB-10-05

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L5-01 | `must specify …` iletisinde kaynak sırası ve tam metin | Sıra kaynaktan kapatıldı (`kubernetes` `release-1.35` `pkg/quota/v1/evaluator/core/pods.go`: `resources.List()` sıralı döner): alfabetik. Ön ekin tam metni açık Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Tam metin: `pods "naked" is forbidden: failed quota: m10-compute: must specify limits.cpu for: naked; limits.memory for: naked; requests.cpu for: naked; requests.memory for: naked`. | LAB-10-05 Adım 3 ve Doğrulama Durumu |
| L5-02 | `exceeded quota` tam metni | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `exceeded quota: m10-compute, requested: pods=1, used: pods=6, limited: pods=6`; ekip kotasında `exceeded quota: m10-team-a, …`; olay satırlarında `(combined from similar events)` öneki görülebilir. | LAB-10-05 Adım 4, 6 |
| L5-03 | `describe clusterresourcequota` / `appliedclusterresourcequota` biçimi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `Name`, `Created`, `Labels`, `Annotations` (`last-applied-configuration`), `Namespace Selector: ["m10-quota-b" "m10-quota-a"]`, `Label Selector`, `AnnotationSelector`, sekmeyle hizalı `Resource Used Hard` tablosu; `appliedclusterresourcequota` aynı biçim. | LAB-10-05 Adım 6 |
| L5-04 | `edit` rolünün `appliedclusterresourcequotas` okuyabilmesi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `edit` rolüyle (`--as=ayse --as-group=team-a-dev`) `oc describe appliedclusterresourcequota` çalıştı. | LAB-10-05 Adım 6 |
| L5-05 | `oc run --overrides` ile kaynak değeri verme davranışı | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `--overrides` JSON'u container'a geçti; ret `maximum cpu usage per Container is 500m, but limit is 1`. | LAB-10-05 Adım 3 |

### LAB-10-06

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L6-01 | Şablon ve `projectRequestMessage` değişikliğinde `openshift-apiserver` Pod'larının yeniden yayılıp yayılmadığı ve süresi | Tetikleyici kaynaktan kapatıldı (cluster-openshift-apiserver-operator): iki alanın değişikliği de yayılım başlatır. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Üç değişikliğin üçü de yayılım başlattı (Adım 4: eski Pod 121 sn, Operator 132 sn; Adım 7: 159/170; Adım 9: 170/180; LAB-10-08 G2: 175/180, sıfırlama: 140/151). Yayılım `oc patch`'ten birkaç sn sonra başlıyor; tek kopya olduğundan yeni Pod eskisi gidene kadar `Pending` ve bu sırada OpenShift API'leri `ServiceUnavailable` döndürüyor. | LAB-10-06 uyarı kutusu, Adım 4, 7, 9, hata tablosu; LAB-10-08 Süre ve hata tablosu; notes.md zaman tablosu |
| L6-02 | Şablondaki `Project` etiketinin (`m10.course/template`) namespace'e geçmesi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Geçti: `m10-tpl-a` namespace'inde `m10.course/template=naas-v1`. | LAB-10-06 Adım 5 |
| L6-03 | Route trafiğinin `allow-from-openshift-ingress` ile izinli olması (OpenShift Local router'ı, host ağı) | Kaynaktan kapatıldı (cluster-network-operator `ingressconfig_controller.go`, `openshift-host-network-ns.yaml`): router HostNetwork ile çalıştığında trafik `openshift-host-network` namespace'inden gelir; bu namespace `policy-group.network.openshift.io/ingress=""` (eski: `network.openshift.io/policy-group=ingress`) etiketini taşır. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `openshift-host-network` iki etiketi de taşıyor; router Pod'u `hostNetwork: true`; Route üzerinden istek Pod adını döndürdü (ilk deneme boş, ikinci deneme geçti; bkz. Beklenmeyen çıktılar 9). Kaynakla aynı. | LAB-10-06 Adım 6 ve hata tablosu |
| L6-04 | `Forbidden` + `projectRequestMessage` iletisinin biçimi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `Error from server (Forbidden): Proje acmak icin ekip liderinize basvurun veya platform ekibine talep acin (M10 lab).` Önekten sonra yalnızca ileti metni. | LAB-10-06 Adım 8; LAB-10-08 gerçek giriş kontrolü |
| L6-05 | `oc process --local` ve `--dry-run=server` sınamasının sınırları | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `oc process --local` + `oc apply --dry-run=client` dokuz nesneyi hatasız üretti; `oc create --dry-run=server` şablonu kabul etti (`created (server dry run)`). Sınamalar şema/sözdizimi düzeyinde; NetworkPolicy'nin anlamını trafik sınaması gösterdi. | LAB-10-06 Adım 3 |
| L6-06 | OpenShift Local'da `project.config.openshift.io/cluster` varsayılan `spec`'i | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `{}`. | LAB-10-06 ön kontrol, Adım 9 |

### LAB-10-07

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L7-01 | OpenShift Local node'unun taint'siz olması | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `Taints: <none>`, `Unschedulable: false`. | LAB-10-07 ön kontrol |
| L7-02 | Proje seçicisi çakışma iletisi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `Error from server (Forbidden): pods "green" is forbidden: pod node label selector conflicts with its project node label selector` (belgeyle aynı). | LAB-10-07 Adım 3 |
| L7-03 | Proje `admin`'inin `openshift.io/node-selector` annotation'ını değiştirememesi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `ayse`'ye `admin` verilip `oc annotate namespace … --overwrite` denendi: `User "ayse" cannot patch resource "namespaces" …`; `can-i patch namespaces/m10-sched-ns` → `no`. LAB-10-08'de `deniz` için aynı ret (namespace etiketi). | LAB-10-07 Adım 3 |
| L7-04 | DNS Pod etiket seçicisi ve toleration'ları; DaemonSet listesi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Seçici `dns.operator.openshift.io/daemonset-dns=default` çalıştı; toleration'lar `node-role.kubernetes.io/master Exists`, `not-ready`/`unreachable` `NoExecute`, `disk-pressure`/`memory-pressure` `NoSchedule` … Toplam 15 DaemonSet; ilk 11'de `csi-hostpathplugin` (seçicisiz), `machine-config-server` (`node-role.kubernetes.io/master:`), diğerleri `kubernetes.io/os: linux`; `tuned` ilk 11'de yok. | LAB-10-07 Adım 4, 9 |
| L7-05 | `typo` (`no PriorityClass with name …`) ret iletisi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `Error from server (Forbidden): pods "typo" is forbidden: no PriorityClass with name m10-urgent was found`. | LAB-10-07 Adım 7 |
| L7-06 | `Preempted` olay metni (`ENV-07`) | Tek node'da bilerek çalıştırılmadı (K-M10A-3); açık. | — |

### LAB-10-08

| # | Madde | Sonuç | İşlendi |
|---|---|---|---|
| L8-01 | Kabul tablosunun 15 maddesinin beklenen değerleri | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 1–13 ve 15 beklenen değerleri verdi. Madde 14 prova betiği hatası yüzünden asıl akışta oluşmadı; ek provada aynı CRQ iki boş `team=b` namespace'te: `Namespace Selector: ["m10-b-prod" "m10-b-dev"]`, `pods 1/12`, `requests.cpu 50m/1500m`. Tam akıştaki `Used` (3 Pod / 150m) gözlenmedi. | LAB-10-08 Kabul Kontrolü |
| L8-02 | Proje `admin`'inin `deployer` Role'ünü oluşturabilmesi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `deniz` → `role.rbac.authorization.k8s.io/deployer created`; iki bağ da kuruldu. | LAB-10-08 Eğitmen Notu; challenge-solutions bölüm 8 |
| L8-03 | Grup değişikliğinin yeniden giriş gerektirip gerektirmediği | Kaynaktan kapatıldı (oauth-apiserver `pkg/tokenvalidation/tokenauthenticator.go`): gruplar her istekte çözülür, yeniden giriş gerekmez. kube-apiserver webhook token önbelleği gecikmesinin süresi açık. Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Gruplar girişten önce kurulduğu için gecikme sınanmadı; `deniz`'in proje açması ilk denemede çalıştı. Süre açık. | LAB-10-08 hata tablosu ve Not; LAB-10-06 hata tablosu |
| L8-04 | Tam sıfırlama sonrası `oc get users` listesi ve sıfırlamanın süresi | Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `developer`, `kubeadmin`; yayılımlar birlikte 151 sn. Secret verisi ve OAuth `spec` özetleri lab öncesiyle aynı. | LAB-10-08 Temizlik |

## Örnek çıktıların kanıtla değiştirilmesi

Her lab "Örnek çıktı" blokları taşır. Gerçek çıktı `evidence/` altına (sırsız) kaydedilince ilgili blok "Gerçek çıktı (`evidence/…`, tarih)" olarak güncellenir. Taint, topology spread ve preemption çıktıları `ENV-07` kurulana kadar örnek kalır (K-M10A-3).

| Lab / adım | Örnek çıktı bloğu | `evidence/` dosyası | Tarih | Güncellendi mi? |
|---|---|---|---|---|
| LAB-10-01 | Raporlar, patch, `--as` | lab metni + `labs/images/LAB-10-01-*.png`; özet `evidence/README.md` | 2026-12-10 | evet (VM provası) |
| LAB-10-02 | Yayılım, giriş, gruplar (parola ve hash **yok**) | lab metni + `labs/images/LAB-10-02-*.png`; özet `evidence/README.md` | 2026-12-10 | evet (VM provası) |
| LAB-10-03 | `check-matrix.sh`, `who-can` | lab metni + `labs/images/LAB-10-03-*.png`; özet `evidence/README.md` | 2026-12-10 | evet (VM provası) |
| LAB-10-04 | 200/403, SCC reddi, `anyuid`, PSA etiketleri (token **yok**) | lab metni + `labs/images/LAB-10-04-*.png`; özet `evidence/README.md` | 2026-12-10 | evet (VM provası) |
| LAB-10-05 | Ret iletileri, `describe quota` | lab metni + `labs/images/LAB-10-05-*.png`; özet `evidence/README.md` | 2026-12-10 | evet (VM provası) |
| LAB-10-06 | Doğan proje, NetworkPolicy sınaması, geri alma | lab metni + `labs/images/LAB-10-06-*.png`; özet `evidence/README.md` | 2026-12-10 | evet (VM provası) |
| LAB-10-07 | `FailedScheduling`, anti-affinity, spread (tek node), PDB | lab metni + `labs/images/LAB-10-07-*.png`; özet `evidence/README.md` | 2026-12-10 | evet (VM provası) |
| LAB-10-07 | Taint, spread (çok node), preemption | `ENV-07` kanıtı | | hayır (örnek kalır) |
| LAB-10-08 | Kabul tablosu, sıfırlama doğrulaması | lab metni + `labs/images/LAB-10-08-*.png`, `instructor/images/LAB-10-08-*.png`; özet `evidence/README.md` | 2026-12-10 | evet (VM provası) |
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
