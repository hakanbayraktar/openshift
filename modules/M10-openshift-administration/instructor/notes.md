# M10 — Eğitmen Notları (Blok A: Kiracı Yönetimi)

Bu dosya, M10 Blok A'yı sınıfta anlatacak eğitmen için bölüm bölüm zaman planını, demo özetini, vurgulanacak noktaları, sınıf sorularını, sık öğrenci hatalarını ve ele alınışını, ders öncesi ortam hazırlığını, ders sonrası sıfırlamayı ve plan–README–slayt–lab eşlemesini içerir. Öğrencilere dağıtılmaz. Blok B'nin eğitmen notları Blok B yazıldığında bu dosyaya ayrı bir bölüm olarak eklenecektir.

> **Not — Durum:** Blok A `DOCUMENTED`. LAB-10-01 … LAB-10-08 kursun GCP VM'inde prova edildi (OpenShift Local 5.0.0, `crc-host`, 2026-12-10; özet: `../evidence/README.md`). LAB-10-07'nin taint ve preemption kısımları tek node'da bilerek çalıştırılmadı. Lab süreleri tahminidir (prova betikle yapıldığı için okuma ve tartışma süresini ölçmez); sahibin `field-notes.md` ölçümleriyle güncellenecektir. `authentication` ve `openshift-apiserver` yayılımları provada ölçüldü (aşağıdaki tablo). Taint, topology spread ve preemption çıktıları `ENV-07` kanıtı gelene kadar "Örnek çıktı"dır (K-M10A-3). Bilgiler 2026-12-10 tarihinde `openshift-docs` `enterprise-4.22` ve `enterprise-5.0` dallarından ve ilgili kaynak kodundan doğrulandı.
>
> **Son doğrulama tarihi (eğitmen doldurur):** `2026-12-10` (ilk yazım) · sonraki: ____

## İçindekiler

1. Bölüm bazında zaman planı
2. Demo özeti
3. Vurgulanacak noktalar
4. Sınıfa sorulacak sorular
5. Sık yapılan öğrenci hataları ve ele alınışı
6. Ders öncesi ortam hazırlığı
7. Ders sonrası sıfırlama
8. Sınıf gerçekliği: paylaşımlı cluster ve ortamı olmayan öğrenci
9. Ek: Plan – README – slayt – lab eşlemesi

---

## 1. Bölüm bazında zaman planı

Plan teori 180 dk (S1–S9, demolar dahil) ve lab 330 dk (LAB-10-01…08) öngörür; toplam 510 dk ≈ 8,5 saat, molalar ve Operator beklemeleri hariç. Blok tek ders gününe sığmaz; önerilen düzen **iki gün** (plan önerisi, K-07 ile hizalı): 1. gün S1–S5 + LAB-10-01…04, 2. gün S6–S9 + LAB-10-05…08 + tam sıfırlama. Her öğrenci kendi OpenShift Local instance'ında `kubeadmin` olarak çalışır.

> **Önemli:** 1. günün sonunda lab kullanıcıları ve grupları **silinmez**; 2. gün onlara dayanır. Tam sıfırlama 2. günün sonunda, LAB-10-08 "Blok A tam sıfırlama" bölümüyle yapılır.

### 1. gün — Kim, ne yapabilir, nasıl çalışır (~5 sa 40 dk, molalar dahil)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 10 dk | Açılış: "Sandbox'ta size verilen kotayı, rolü ve sınırları bugün siz tasarlıyorsunuz." Ön kontrol: `oc whoami` → `kubeadmin`, `oc get co` kararlı, `htpasswd -h` çalışıyor | S1 başı | `htpasswd` yoksa öğrenci şimdi kurar (bölüm 6.3); kuramayan LAB-10-02'de eşine bakar. |
| 0:10 | 15 dk | 5.1 kiracı zinciri, en az yetki; 5.2 yönetici gözüyle `oc` + **Demo D1** | S1 | Zincir diyagramını (README 6) tahtaya çizin; bütün blok boyunca ona döneceksiniz. |
| 0:25 | 35 dk | `LAB-10-01` | S1 | Bölüm B'nin `oc extract`/context adımları zaman daralırsa atlanır (plan). `--as` adımı **atlanamaz**. |
| 1:00 | 20 dk | 5.3 kimlik modeli, 5.4 HTPasswd | S2 | "`User` ilk girişte doğar" ve "`htpasswd -c` asla" tahtaya. |
| 1:20 | 35 dk | `LAB-10-02` | S2 | **Atlanamaz** (sonraki bütün lablar bağlı). `authentication` yayılımı sırasında (bekleme bölümü) User ↔ Identity ↔ Group şemasını anlatın ve S3'e giriş yapın. Adım 9 (silme döngüsü) zaman daralırsa demo. |
| 1:55 | 10 dk | Mola | | Yayılımı bitmeyen öğrenciler mola sonunda `oc get co authentication` ile kontrol eder. |
| 2:05 | 30 dk | 5.5 RBAC modeli ve varsayılan roller, 5.6 işletmek, 5.7 en az yetki + **Demo D2** | S3 | RBAC dörtgenini (4 kombinasyon, biri geçersiz) çizin. "`edit` Secret okur" cümlesini söyletin. |
| 2:35 | 55 dk | `LAB-10-03` | S3 | **En değerli lab; kısaltılmaz.** Kâğıt matrisini önce doldurtun (Adım 2), sonra kanıtlatın. Kasıtlı fazla yetki adımında herkesin FAIL'i görmesini bekleyin. |
| 3:30 | 30 dk | Uzun mola | | |
| 4:00 | 15 dk | 5.8 ServiceAccount ve token | S4 | "Token paroladır; ekrana basılmaz" — LAB-10-04'te `TOKEN` değişkeninin neden `echo` edilmediğini söyleyin. |
| 4:15 | 30 dk | 5.9 security context ve SCC, 5.10 PSA + **Demo D3** | S5 | "RBAC API'de, SCC node'da" iki eksen. Karar ağacı: image'ı düzelt → özel SA + dar SCC → asla `default`'a `anyuid`. |
| 4:45 | 45 dk | `LAB-10-04` | S4–S5 | SCC kısmı (Bölüm B) **atlanamaz**. Token süresinin dolmasını (10 dk) beklerken PSA etiketlerini okutun. |
| 5:30 | 10 dk | Kapanış: kullanıcılar ve gruplar **kalıyor**; `unset M10_PW`; `crc stop` + VM durdurma; 2. gün için "instance'ı 20 dk önce başlatın" | | Proje temizlikleri (LAB-10-01, 03, 04) yapıldı mı kontrol edin; cluster kapsamlı `course=m10` nesneleri (LAB-10-03) silinmiş olmalı. |

Dağılım: teori + demo 110 dk, lab 170 dk, mola 40 dk, açılış/kapanış 20 dk (toplam 340 dk).

### 2. gün — Ne kadar, nerede, hazır proje (~4 sa 45 dk, molalar dahil)

| Saat | Süre | Bölüm | Slayt | Not |
|---|---|---|---|---|
| 0:00 | 10 dk | Açılış: `oc get groups -l course=m10` (dünkü gruplar duruyor mu?), `oc get co` | S6 başı | Gruplar yoksa (instance yeniden kurulmuşsa) LAB-10-02 Adım 3–7'yi hızlıca tekrarlatın veya `scripts/m10/seed-users.sh` (yazıldığında). |
| 0:10 | 20 dk | 5.11 `ResourceQuota` ve `LimitRange`, 5.12 `ClusterResourceQuota` | S6 | Kota katmanları diyagramı. "Kota var, LimitRange yok → ne olur?" sorusuyla başlayın. |
| 0:30 | 35 dk | `LAB-10-05` | S6 | `ClusterResourceQuota` adımı zaman daralırsa demo (plan). |
| 1:05 | 10 dk | Mola | | |
| 1:15 | 20 dk | 5.13 self-servis: proje şablonu + **Demo D4** | S7 | D4'ün şablonu ders öncesi yüklenmiş olmalı (demo-script "Hazırlık"); demodan hemen sonra geri alın. |
| 1:35 | 40 dk | `LAB-10-06` | S7 | **En riskli ve en değerli ikinci lab; kısaltılmaz.** `openshift-apiserver` yayılımı sırasında (bekleme bölümü) montaj hattı diyagramını anlatın. **Adım 9 (geri alma) herkesle birlikte yapılır**; her öğrencinin doğrulama çıktısını görün. |
| 2:15 | 10 dk | Mola | | |
| 2:25 | 20 dk | 5.14 Pod yerleşimi | S8 | Zamanlama hunisi. "Toleration çekmez" ve "anti-affinity ≠ spread". Çok node çıktılarını `ENV-07` örneği olarak gösterin. |
| 2:45 | 35 dk | `LAB-10-07` | S8 | Taint ve preemption **yalnızca okunur**; kimse tek node'da çalıştırmasın. Preemption ve PDB kısmı zaman daralırsa demo (plan). |
| 3:20 | 10 dk | S9: çok kiracılı tasarım özeti, README 11 sorun giderme, 12 gerçek hayat senaryosu, NaaS v1 tanıtımı | S9 | "14 kullanıcıda cluster-admin" senaryosunu sınıfla 3 dakikada konuşun; sonra challenge. |
| 3:30 | 50 dk | `LAB-10-08` (challenge) | S9 | Yol dayatmayın; kabul tablosunu herkes kendi doldursun. G6–G7 zaman daralırsa ödev. |
| 4:20 | 15 dk | **Blok A tam sıfırlama** (LAB-10-08 Temizlik) — sınıfça birlikte | | Her öğrencinin doğrulama çıktısını görün: `{}`, `system:authenticated:oauth autoupdate=true`, kullanıcılar yalnızca `developer`/`kubeadmin`. |
| 4:35 | 10 dk | Kapanış: quiz, mini proje (NaaS v1) teslim tarihi, `crc stop` + VM durdurma | S9 sonu | `TERMINATED` görmeden kimse ayrılmasın. |

Dağılım: teori + demo 70 dk, lab 160 dk, sıfırlama 15 dk, mola 20 dk, açılış/kapanış 20 dk (toplam 285 dk).

### Kendi kendine çalışma temposu (sahibi ve sınıf dışı öğrenciler için)

| Oturum | İçerik | Tahmini süre |
|---|---|---|
| 1 | README 1–5.4 + LAB-10-01 + LAB-10-02 | ~2 sa |
| 2 | README 5.5–5.7 + LAB-10-03 | ~1 sa 45 dk |
| 3 | README 5.8–5.10 + LAB-10-04 | ~1 sa 30 dk |
| 4 | README 5.11–5.13 + LAB-10-05 + LAB-10-06 | ~2 sa 15 dk |
| 5 | README 5.14–5.15 + LAB-10-07 | ~1 sa 15 dk |
| 6 | README 11–13 + LAB-10-08 + tam sıfırlama + mini proje | ~2 sa 30 dk |

Oturumlar arasında lab kullanıcıları ve gruplar kalır; her oturum başında `read -rs` ile `M10_PW` yeniden girilir (yalnızca yeni kullanıcı ekleyecekseniz gerekir). Her oturum sonunda `crc stop` ve VM'i durdurma.

### Zaman daralırsa

- **Atlanamaz:** LAB-10-02 (sonraki lablar ona bağlı), LAB-10-03, LAB-10-04'ün SCC kısmı, LAB-10-06 (özellikle geri alma).
- **Demo olabilir:** LAB-10-07'nin preemption ve PDB kısmı; LAB-10-01 Bölüm B'nin `oc extract` ve context adımları; LAB-10-05'in `ClusterResourceQuota` adımı; LAB-10-02 Adım 9.
- **Ödeve kaydırılabilir:** Bütün challenge görevleri; LAB-10-08'in G6–G7'si; mini proje. **Tam sıfırlama ödeve kaydırılmaz.**

### Uzun bekleme noktaları (anlatım yerleştirilebilir)

| Bekleme | Yaklaşık | Bu sırada anlatın |
|---|---|---|
| `authentication` yayılımı (LAB-10-02 Adım 5, LAB-10-08 G1, tam sıfırlama) | Provada 1–3 dk (yeni `oauth-openshift` Pod'u ~27–80 sn, Operator 62–181 sn içinde `True False False`); tek kopya yüzünden ~25 sn giriş yapılamaz | User ↔ Identity ↔ Group şeması; "neden `kubeadmin` geçici?" |
| `openshift-apiserver` yayılımı (LAB-10-06 Adım 4, 7, 9; LAB-10-08 G2 ve tam sıfırlama; D4 hazırlığı) | Provada her biri 2–3 dk: eski Pod 121–175 sn'de gitti, Operator 132–180 sn'de `True False False`. Tek kopya: yeni Pod eskisi gidene kadar `Pending`; bu sırada `routes`, `projects`, `templates` API'leri `ServiceUnavailable` döner. LAB-10-06'da üç yayılım toplam ~8 dk | Proje şablonu montaj hattı; "şablon geçmişe uygulanmaz"; README 5.13 |
| 10 dakikalık token'ın dolması (LAB-10-04) | En az 11 dk (10 dk + ~60 sn saat kayması toleransı; provada 659. sn kabul, 669. sn ret) | PSA etiketleri ve eşitleyici; SCC ↔ PSA şeridi |
| İlk `agnhost` / `ubi-minimal` image çekimi | Ölçülmedi (provada image'lar önbellekteydi) | Ders öncesi önceden çekin (6.2) |

## 2. Demo özeti

Ayrıntılı adımlar ve söylenecekler `demo-script.md` dosyasındadır.

| Demo | Bölüm | Süre | Mesaj | Risk |
|---|---|---|---|---|
| D1 — Tek satırda rapor | S1 | 5 dk | Çıktıyı biçimlendirmek ve başkasının gözünden bakmak | Yok (salt okunur) |
| D2 — Aynı rol, iki bağ | S3 | 8 dk | Kapsamı rol değil bağ belirler | Cluster geneli `view` bağı demo sonunda **mutlaka** kaldırılır |
| D3 — Root isteyen image | S5 | 8 dk | SCC kabulü; kötü ↔ iyi çözüm | Kötü çözüm (`default`'a `anyuid`) yalnızca gösterilir, **çalıştırılmaz** |
| D4 — "Proje hazır doğdu" | S7 | 6 dk | Self-servis = güvenli varsayılanlar; `create namespace` farkı | Şablon demodan hemen sonra geri alınır |

## 3. Vurgulanacak noktalar

Plan'ın beş ana fikri; her birini en az iki kez, farklı bir lab üzerinden söyleyin:

1. **Kişiye değil gruba, cluster'a değil namespace'e bağlayın.** (LAB-10-03 Adım 3, LAB-10-08 G3)
2. **RBAC "API'de ne yapabilirsiniz?" sorusunu, SCC "Pod, node'da ne yapabilir?" sorusunu yanıtlar** — iki ayrı eksen. (D3, LAB-10-04)
3. **Kanıtlanmamış yetki modeli model değildir:** her hücre `can-i` ile, en az bir kontrol gerçek girişle. (LAB-10-03, LAB-10-08)
4. **Kota ve `LimitRange` birlikte anlamlıdır.** (LAB-10-05 Adım 2–3)
5. **Self-servis = güvenli varsayılanlarla doğan proje.** (D4, LAB-10-06)

Ek vurgular:

- `--as` yetkilendirmeyi sınar, kimlik doğrulamayı sınamaz; grup yetkisi için `--as-group`.
- HTPasswd: önce yedek, `-c` asla, silmede `User` + `Identity` + token.
- `oc adm policy add-scc-to-user`'da `-n` unutulursa `ClusterRoleBinding` oluşur.
- Varsayılan rolleri ve SCC'leri düzenlemeyin; yenisini yazın.
- Tek node gerçeği: taint ve preemption tek node'da çalıştırılmaz.

Provadan gelen vurgular (OpenShift Local 5.0.0):

- **HTPasswd dosyasının son satır sonu yok.** `htpasswd` eklemesi son satırı bozar; LAB-10-02 Adım 2'deki satır sonu düzeltmesini atlatmayın. Bu, "önce yedek" kuralının neden önemli olduğunu gösteren gerçek bir örnektir.
- **`oc set data`'dan hemen sonra `oc get co authentication` yalan söyler** (eski `True False False`). Önce `oauth-openshift` Pod'unun değiştiğini gösterin, sonra Operator'a bakın.
- **Silinen kullanıcının token'ı ~2 dk daha çalışır** ve token kaydı kalır; offboarding = `User` + `Identity` + `oauthaccesstokens`.
- **`cannot impersonate-on:user-info:list`**: Kubernetes 1.36'nın kısıtlı bürünme iletisi; eski belgelerdeki `cannot impersonate resource "users"` biçiminden farklıdır (LAB-10-01 Adım 8).
- **RBAC önbelleği:** Rol bağlandıktan hemen sonraki `scc-subject-review` / `can-i` birkaç saniye eski yanıtı verebilir.
- **Kota iletileri iki yerde:** `oc run` doğrudan ret alır; Deployment'ta ret yalnızca ReplicaSet olayındadır ve `(combined from similar events)` önekiyle görünebilir.
- **`openshift-apiserver` yayılımı OpenShift API'lerini kısa süre kapatır** (LAB-10-06, LAB-10-08): Yayılım sırasında `oc get route` / `oc new-project` `ServiceUnavailable` alabilir. Öğrenciye önceden söyleyin; "bozuldu" diye bir şeyi geri almaya kalkmasınlar.
- **Forbidden iletisi yalnızca sizin metninizdir:** `Error from server (Forbidden): <projectRequestMessage>`. İletiye "kime başvurulacağını" yazın.
- **Router sınaması ilk denemede boş dönebilir** (LAB-10-06 Adım 6): `getent hosts "$HOST"` ile adın çözülüp çözülmediğine baktırın, birkaç saniye sonra yeniden denetin.
- **1.36 `FailedScheduling` iletisinde `no new claims to deallocate,`** parçası var (DRA eklentisi); öğrencinin dikkatini dağıtırsa "bu labda önemsiz" deyin.
- **Proje `admin`'i namespace etiketini/annotation'ını değiştiremez** (LAB-10-07 Adım 3, LAB-10-08 G3): Kota seçicisinin ve proje node seçicisinin güvenliği buna dayanır.
- **NaaS'ta egress açık:** LAB-10-08 Challenge 3'te `m10-b-dev`'deki Pod `registry.k8s.io`'ya ulaştı (`401` yanıtı). "Bilinen açıklar" tartışmasını canlı gösterin.

## 4. Sınıfa sorulacak sorular

| Soru | Ne zaman | Beklenen yanıt |
|---|---|---|
| "`edit` rolü Secret okuyabilir mi? Bu neden önemli?" | S3 / LAB-10-03 Adım 2 | Evet; prod'da `edit` = prod parolaları. Bu yüzden `deployer` rolü. |
| "Bir geliştirici kendi projesinde kendine `admin` verebilir mi?" | S3 | `edit` ise hayır (bağ kuramaz); `admin` ise zaten admin; `cluster-admin`'i veremez (yetki yükseltme engeli; LAB-10-03 Challenge 3). |
| "Kota var, `LimitRange` yok — ne olur?" | S6 | Değer yazmayan Pod reddedilir (`must specify …`). |
| "SCC'yi kime veririz: insana mı, ServiceAccount'a mı?" | S5 / D3 | SA'ya; Deployment Pod'larını ReplicaSet denetleyicisi SA ile oluşturur. |
| "`--as` ile 'yes' aldım; kullanıcı bunu gerçekten yapabilir mi?" | S1 / D1 | Yetki evet; ama giriş (parola, IdP) ayrı; gerçek girişle sınayın. |
| "Şablonu değiştirdim; dünkü projeler değişir mi?" | S7 / D4 | Hayır; yalnızca yeni `ProjectRequest`'ler. |
| "Bir node'u yalnızca bir ekibe ayırmak için hangi iki araç gerekir?" | S8 | Taint (başkalarını uzak tut) + `nodeSelector`/affinity (ekibi çek). |
| "Ekip kotası neden proje kotalarının toplamından küçük olmalı?" | LAB-10-08 G5 | Yoksa hiç devreye girmez. |

## 5. Sık yapılan öğrenci hataları ve ele alınışı

| Hata | Nerede | Belirti | Ele alınışı |
|---|---|---|---|
| `add-cluster-role-to-user` ile `add-role-to-user`'ı karıştırmak | LAB-10-03 | Kullanıcı başka projelerde de yazabiliyor | D2'yi hatırlatın; `oc get clusterrolebindings -o wide \| grep <ad>`; `remove-cluster-role-from-user` |
| `-n`'i unutup rolü yanlış projeye bağlamak | LAB-10-03, 04 | `can-i` beklenenin tersi | `oc get rolebindings -A -o wide \| grep <ad>`; komutta `-n`'i yüksek sesle okutun |
| `ClusterRole`'ün tek başına yetki verdiğini sanmak | LAB-10-03 | `quota-viewer` oluşturuldu ama `no` | "Rol bir listedir; bağ olmadan kimseye bir şey vermez" |
| `Role`'e cluster kapsamlı kaynak (node, namespace) yazmak | LAB-10-03 Challenge | Rol oluşur ama işe yaramaz | Cluster kapsamlı kaynak → `ClusterRole` + `ClusterRoleBinding` |
| `--as` ile sınayıp gerçek girişte farklı sonuç almak | LAB-10-01, 03, 06 | Proje açma `yes` → gerçek girişte farklı | `--as-group` (özellikle `system:authenticated:oauth`) |
| HTPasswd Secret'ını `--from-file` ile yeniden oluşturup mevcut kullanıcıları silmek | LAB-10-02 | `developer`/`kubeadmin` giremiyor | `system:admin` kubeconfig'iyle yedeği geri yükleyin (LAB-10-02 Sık hatalar) |
| `htpasswd -c` ile dosyayı sıfırlamak | LAB-10-02 | Herkes giremiyor | Aynı kurtarma; "`-c` asla" tahtada kalsın |
| Secret anahtar adını yanlış vermek (`users.htpasswd`) | LAB-10-02 | `authentication` `Degraded` | `--from-file=htpasswd=…` biçimi; yedekten geri yükleme |
| Yayılım bitmeden giriş deneyip "çalışmadı" demek | LAB-10-02, 08 | `Login failed` | Önce yeni `oauth-openshift` Pod'u `Running` ve eskisi gitmiş olmalı, sonra `oc get co authentication` `True False False`; hemen bakılan `co` yanıltır |
| HTPasswd dosyasına satır sonu düzeltmesi yapmadan eklemek | LAB-10-02 Adım 2–4 | Son kullanıcı (`developer`) giremiyor veya yeni kullanıcının satırı bozuk | `wc -l` kullanıcı sayısına eşit mi? Değilse yedekten yeniden başlatın; Adım 2'deki `tail -c1` satırı |
| Kullanıcıyı silince token'ın hemen öldüğünü sanmak | LAB-10-02 Adım 9 | `oc whoami` silinen kullanıcıyla hâlâ çalışıyor | ~2 dk bekleyin; `oc delete oauthaccesstokens --field-selector userName=<ad>` |
| Sonuç Doğrulaması'ndaki `grep` çıktısında `Annotations:` satırını hata sanmak | LAB-10-05 | Uzun JSON satırı | `last-applied-configuration` içinde `pods` kelimesi geçer; `grep -E '^(pods\|requests.cpu)'` |
| Silinen kullanıcının `Identity`'sini bırakıp aynı adla yeniden açmak | LAB-10-02 Adım 9 | Giriş hatası | `oc delete identity developer:<ad>` |
| SCC'yi kullanıcıya verip Pod'un SA ile çalıştığını unutmak | LAB-10-04 | Deployment Pod'u yine reddediliyor | `oc get pod -o jsonpath='{.spec.serviceAccountName}'`; SCC'yi SA'ya |
| `anyuid`'i `default` SA'ya vermek | LAB-10-04, D3 | Çalışır ama yanlış | Temizlikte `default` kontrolü; karar ağacını tekrar edin |
| Kota koyup `LimitRange` koymamak | LAB-10-05 Adım 2 | "Pod oluşmuyor" | Beklenen öğrenme anı; Adım 3'te çözülür |
| Deployment `Available` değilken olayı Pod'da aramak | LAB-10-05, D3 | "Event yok" | `oc describe rs -l app=…`; `FailedCreate` |
| Şablonu yükleyip `projectRequestTemplate`'i ayarlamamak | LAB-10-06 | Yeni proje boş | `oc get project.config.openshift.io cluster -o jsonpath='{.spec}'` |
| `self-provisioners` bağını silmek veya `autoupdate`'i unutmak | LAB-10-06 | Özneler geri geliyor | Bağ silinmez, öznesi boşaltılır + `autoupdate: "false"` |
| `oc create namespace` ile açıp şablonun uygulanmamasına şaşırmak | LAB-10-06 | Boş namespace | Bilerek gösterilen karşı örnek; `oc new-project` |
| Geri almayı (LAB-10-06 Adım 9) atlamak | LAB-10-06 | Sonraki labda beklenmedik davranış | Sınıfça birlikte yapın; LAB-10-08 ön kontrolü yakalar |
| Tek node'da taint/preemption denemek | LAB-10-07 | Platform Pod'ları `Pending` | Hemen `oc adm taint nodes "$NODE" <anahtar>-`; `oc get co` |
| Temizlikte cluster kapsamlı nesneleri unutmak | Bütün lablar | Sonraki derste beklenmedik yetki/kota | `oc get clusterroles,clusterrolebindings,clusterresourcequotas,priorityclasses -l course=m10` |
| `deniz`'in önce kendi `admin` bağını silmesi | LAB-10-08 G3 | `deniz` hiçbir şey yapamıyor | `kubeadmin` grup bağını kurar; sırayı tartışın |

## 6. Ders öncesi ortam hazırlığı

### 6.1 Her sınıftan önceki hafta — yeniden doğrulama

| # | Kontrol | Kaynak | Sonuç / tarih |
|---|---|---|---|
| 1 | OpenShift Local sürümleri hâlâ 2.64.0 (4.22.14) ve 2.65.0 (5.0.0) mı? | `versions.yaml`, `github.com/crc-org/crc/releases` | |
| 2 | OpenShift Local'ın OAuth düzeni (sağlayıcı adı `developer`, `htpass-secret`, `kubeadmin` satırı, token ömrü) değişti mi? | `crc-org/snc` `oauth_cr.yaml`, `snc.sh` | |
| 3 | HTPasswd güncelleme, self-provisioning ve proje şablonu belge modülleri değişti mi? | `openshift-docs` (README 15'teki modüller, iki dal) | |
| 4 | Varsayılan SCC listesi ve PSA genel ayarı değişti mi? | `modules/security-context-constraints-about.adoc`, `security-context-constraints-psa-about.adoc`, `cluster-kube-apiserver-operator` `bindata/bootkube/scc-manifests/` | |
| 5 | `agnhost:2.68.0` ve `ubi10/ubi-minimal:10.3` hâlâ çekilebiliyor mu? | `registry.k8s.io`, `registry.access.redhat.com` | |
| 6 | `scripts/m10/` betikleri yazıldı mı, durumları nedir? | `scripts/README.md` | |
| 7 | `field-notes.md` "doğrulanmalı" listesinde kapanan maddeler materyale işlendi mi? | `field-notes.md` | |

### 6.2 Eğitmen ortamı (ders günü)

- [ ] Eğitmen instance'ı ders başlamadan **en az 20 dk önce** başlatılmış; `oc get co` kararlı.
- [ ] `htpasswd` aracı `crc-host`'ta çalışıyor (`htpasswd -h`).
- [ ] `system:admin` kubeconfig yolu (`~/.crc/machines/crc/kubeconfig`) not edilmiş ve bir kez denenmiş: `oc --kubeconfig ~/.crc/machines/crc/kubeconfig whoami` → `system:admin`. Dosya ekranda **gösterilmez**.
- [ ] Lab image'ları önceden çekilmiş: eğitmen instance'ında bir kez `oc run pre-pull --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 -n default --restart=Never` ve `ubi-minimal` için benzeri; ardından Pod'lar silinir.
- [ ] D4 hazırlığı (2. gün): şablon ders öncesi yüklenmiş ve etkin, `openshift-apiserver` kararlı (demo-script "Hazırlık").
- [ ] 3 node'lu yerleşim kayıtlı çıktıları (taint, topology spread, preemption) slaytta hazır; `ENV-07` kanıtı yoksa "Örnek çıktı" etiketi görünür.
- [ ] `scripts/m10/seed-users.sh` ve `reset-block-a.sh` (yazıldığında) o gün eğitmen instance'ında denenmiş.
- [ ] Ekran paylaşımı için ayrı terminal profili: büyük yazı, geçmişte parola/token yok. Paylaşılan terminalde `crc console --credentials`, `oc whoami -t`, `cat users.htpasswd`, `-v=8/9`, `oc config view --raw` **çalıştırılmaz**.

### 6.3 Öğrenci ortamı (ders öncesi duyuru)

- [ ] ENV-01 kurulumu tamam; `crc start` başarılı; `kubeadmin` girişi var (`crc console --credentials`, ekran paylaşımı kapalıyken).
- [ ] `crc-host`'ta `htpasswd` aracı kurulu: `sudo dnf install -y httpd-tools` (RHEL; M01 paket yönetimi). Paket adı RHEL 10'da aynıdır (provada kursun VM'inde `httpd-tools` 2.4.63 kurulu bulundu). Bu kurulum öğrencinin kendi VM'inde yapılır; kurs sahibinin Mac'ine hiçbir şey kurulmaz.
- [ ] Kurs deposu `~/openshift` altında güncel (`git pull`).
- [ ] Ders günü: "VM'i ve `crc start`'ı ders başlamadan 20 dk önce başlatın."
- [ ] Öğrenci lab kullanıcıları için kendi parolasını belirleyecek; parolayı hiçbir yere yazmayacak.

## 7. Ders sonrası sıfırlama

### 1. gün sonunda (öğrenci)

```bash
oc login -u kubeadmin https://api.crc.testing:6443
oc get projects -o name | grep -E '/m10-' || echo "no m10 projects"
oc get clusterroles,clusterrolebindings -l course=m10
oc get groups -l course=m10
unset M10_PW TOKEN
crc stop
```

**Açıklama:** 1. günün projeleri (`m10-oc`, `m10-a-dev`, `m10-a-prod`, `m10-sa-scc`) silinmiş olmalı; `course=m10` etiketli cluster rolü/bağı kalmamalı (LAB-10-03 temizliği). **Gruplar kalmalı** (2. gün kullanılır). Kalan proje varsa `oc delete project <ad>`. Ardından VM'i durdurun ve `TERMINATED` durumunu görün (ENV-01 H.2).

### 2. gün sonunda (öğrenci)

LAB-10-08 "Temizlik — Blok A tam sıfırlama" bölümünün dört adımı ve doğrulaması. Beklenen son durum: varsayılan proje yapılandırması, varsayılan `self-provisioners`, şablon yok, `m10-` projesi yok, `course=m10` nesnesi yok, kullanıcılar yalnızca `developer` ve `kubeadmin`, node'da `m10-zone` etiketi yok, `~/m10/kc` ve `~/m10/work` silinmiş, HTPasswd yedeği silinmiş.

### Eğitmen

- [ ] Her öğrencinin tam sıfırlama doğrulama çıktısı görüldü (özellikle `self-provisioners` ve `project.config`).
- [ ] D2 bağı, D3 ve D4 projeleri ve D4 şablonu kaldırıldı (demo-script "Demo sonrası kontrol").
- [ ] Sınıfta gözlenen gerçek hata metinleri, yayılım süreleri ve davranışlar `field-notes.md`'ye işlendi (sırsız).
- [ ] Öğrenci teslimlerinde (`naas-design.md`, raporlar, mini proje) parola, token, kubeconfig içeriği veya harici IP yok.
- [ ] Bozulmuş bir instance için son çare: `crc delete` + yeniden kurulum (ENV-01 kılavuzu; süre `field-notes.md`'den).
- [ ] Eğitmen instance'ı `crc stop`; VM durduruldu, `TERMINATED`.

## 8. Sınıf gerçekliği: paylaşımlı cluster ve ortamı olmayan öğrenci

**Paylaşımlı cluster (sahip kararı, K-M10A-5):** Cluster genelini değiştiren lablarda (LAB-10-02 HTPasswd, LAB-10-04'ün SCC kısmı, LAB-10-06 proje şablonu, LAB-10-08 NaaS) her labın sonundaki **"Paylaşımlı sınıf varyantı"** uygulanır: cluster genelindeki adımı eğitmen kendi ekranından demo olarak yapar, öğrenciler yalnızca kendilerine atanmış namespace'te proje kapsamlı kısmı yapar, **öğrencilere cluster-admin verilmez**. Bu düzen için ders öncesi:

- Eğitmen öğrenci başına kullanıcıları ve grupları (önekli adlarla, ör. `ayse-07`, `team-a07-dev`) oluşturur ve parolaları güvenli kanaldan iletir.
- Her öğrenciye bir veya iki proje açılır, öğrencinin "lider" kullanıcısına `admin` verilir; projelere eğitmen kota ve `LimitRange` koyar (kaynak adaletini sağlar).
- LAB-10-03, LAB-10-05 ve LAB-10-07'nin proje içi adımları öğrenci kendi projesinde yapar; `--as` gerektiren kanıtlar eğitmen tarafından toplu çalıştırılır veya öğrenci kendi kullanıcılarının gerçek girişleriyle (`oc --kubeconfig … auth can-i`) sınar.
- Node etiketi ve `PriorityClass` (LAB-10-07) eğitmen tarafından bir kez oluşturulur.
- Sınıf sonunda eğitmen tam sıfırlamayı uygular.

**Developer Sandbox (`ENV-00`):** Yalnızca LAB-10-01 Bölüm A ile LAB-10-03 ve LAB-10-05'in okuma adımları yapılabilir. Öğrencinin Sandbox'taki rolü (`admin` mı `edit` mi) **doğrulanmalı** (M06 ile ortak açık madde).

**Instance'ı açılmayan öğrenci:** Eşiyle çalışır veya eğitmenin ekranını izler; LAB-10-03'ün kâğıt matrisini ve LAB-10-08'in tasarım belgesini yine bireysel olarak doldurur (sonuçları eğitmenin kayıtlı kanıtıyla karşılaştırır).

**Maliyet:** Öğrenci VM'leri 1. gün ~6 saat, 2. gün ~5 saat açık kalır. Ders sonunda `TERMINATED` kontrolü zorunludur.

## 9. Ek: Plan – README – slayt – lab eşlemesi

| Plan bölümü | README | Slayt | Lab / Demo | Hedef |
|---|---|---|---|---|
| Kiracı zinciri; yönetici gözüyle `oc` | 1, 5.1, 5.2 | S1 | D1, LAB-10-01 | H1 |
| Kimlik modeli; HTPasswd | 5.3, 5.4 | S2 | LAB-10-02 | H2 |
| RBAC modeli, varsayılan roller, işletme, en az yetki | 5.5–5.7 | S3 | D2, LAB-10-03 | H3, H4 |
| ServiceAccount ve token | 5.8 | S4 | LAB-10-04 Bölüm A | H5 |
| Security context, SCC, PSA | 5.9, 5.10 | S5 | D3, LAB-10-04 Bölüm B | H6 |
| `ResourceQuota`, `LimitRange`, `ClusterResourceQuota` | 5.11, 5.12 | S6 | LAB-10-05 | H7 |
| Proje şablonu, `self-provisioner`, varsayılan NetworkPolicy | 5.13 | S7 | D4, LAB-10-06 | H8 |
| Pod yerleşimi | 5.14 | S8 | LAB-10-07 | H9 |
| Çok kiracılı tasarım, sorun giderme, gerçek hayat, NaaS v1 | 11, 12, 13 | S9 | LAB-10-08, mini proje | H10 |
| OpenShift Local'a özgü durumlar, 4.22 ↔ 5.0 | 5.15 | S2, S9 | LAB-10-02 Adım 1 | — |
