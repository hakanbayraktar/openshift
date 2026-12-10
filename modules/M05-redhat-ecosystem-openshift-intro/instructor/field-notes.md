# M05 — Öğrenirken Notlarım

Bu dosya, M05'i öğrenci gözüyle çalışırken aldığım notlar içindir: portallarda bulduğum gerçek menü adları, Sandbox ve OpenShift Local'da gördüğüm gerçek çıktılar, takıldığım yerler, ölçtüğüm süreler ve materyalde düzeltilmesi gerekenler. Dosyayı ben doldururum; her madde modül kapanmadan önce materyale işlenir ve "işlendi → hedef" olarak işaretlenir. Aşağıdaki "Doğrulanmalı listesi", ders notu, lablar ve `docs/references.md` (M05 bölümü) içinde "doğrulanmalı" veya "doğrulanmadı" diye işaretlenmiş her maddeyi tek yerde toplar; ilk provada bu liste kapatılır.

> **Not — Bu modülde sır riski yüksektir.** Gerçek komut çıktılarını buraya değil, `evidence/LAB-05-NN/` altına koyun; burada yalnızca bağlantısını verin. Kaydetmeden önce şunları yer tutucuyla değiştirin veya silin:
>
> - **Pull secret içeriği**, `kubeadmin` parolası, `oc login --token=...` satırı, `~/.kube/config`: hiçbir zaman kaydedilmez.
> - **Portal ekran görüntüleri:** hesap menüsü, e-posta, ad, Red Hat hesap/kuruluş numarası, abonelik ve sözleşme numaraları görünüyorsa kaydedilmez veya kırpılır. Mümkünse ekran görüntüsü yerine menü yolunu yazıyla not edin.
> - GCP proje kimliği, VM adı, harici IP, kullanıcı adı (`/home/<KULLANICI>/...`) → `<PROJE_ID>`, `<VM_ADI>`, `<GENEL_IP>`, `<KULLANICI>`
> - Developer Sandbox kullanıcı adı ve proje adı (`<KULLANICI>-dev`) ve Route adresindeki cluster alan adı → `<SANDBOX_NS>`, `<SANDBOX_APPS_DOMAIN>`
>
> Pod adları, UID'ler, proje UID aralıkları ve OpenShift Local'ın iç adları (`*.apps-crc.testing`, `api.crc.testing`) kalabilir.

---

## Oturum bilgisi

| Alan | Değer |
|---|---|
| Tarih | |
| Red Hat hesabı türü | kişisel / kurumsal (yalnızca tür; e-posta veya numara yazmayın) |
| Developer programı | katılım tamamlandı mı? · Developer Subscription for Individuals görünüyor mu? |
| Developer Sandbox | etkin mi? · bitiş tarihi: · Console'da görünen OpenShift sürümü: |
| Lab makinesi (ENV-01) | GCP VM (bölge, makine türü, vCPU/RAM) / yerel |
| Host işletim sistemi | `cat /etc/redhat-release`: · `uname -m`: |
| OpenShift Local | `crc version`: (2.65.0 / OpenShift 5.0.0 veya 2.64.0 / OpenShift 4.22.14) |
| `oc` | `oc version` (istemci / sunucu / Kubernetes): |
| `crc config` | `crc config get memory`: · `crc config get cpus`: · `crc config get enable-cluster-monitoring`: |
| Tarayıcı | ad ve sürüm (portal menüleri tarayıcıya göre değişmez ama giriş sorunları değişebilir) |
| Son yeniden doğrulama | `notes.md` bölüm 6.1 tablosunun doldurulduğu tarih: |

## Ölçtüğüm süreler

| Bölüm / lab | Planlanan | Ölçülen | Bekleme (`crc start`, image çekme, Sandbox açılışı) | Not |
|---|---|---|---|---|
| README okuma (1–5.4, 5.6–5.7, 6, 7) | ~60 dk (kendi kendine tempo, oturum 1) | | | |
| README okuma (5.5, 8–14) | ~30 dk (oturum 2) | | | |
| `crc start` (mevcut instance) | birkaç dakika | | | |
| LAB-05-01 | 25 dk (Adım 1 ~3, 2 ~5, 3 ~3, 4 ~6, 5 ~5, 6 ~2) | | | |
| LAB-05-01 challenge | 10 dk | | | |
| LAB-05-02 ENV-01 | 25 dk (ön kontrol ~3, B1–B3 ~6, B4 ~4, B5 ~4, B6 ~2, B7 ~2, temizlik ~4) | | `agnhost` ilk çekme: | Prova gözlemi (2026-12-10): B3 rollout ~2 sn (image önbellekteydi) |
| LAB-05-02 ENV-00 | 25 dk ("biraz daha uzun") | | Sandbox açılışı: | |
| LAB-05-02 challenge | 10 dk | | | |
| LAB-05-03 | 15 dk (okuma ~3, yazma ~10, kontrol ~2) | | — | |
| LAB-05-03 challenge | 10 dk | | — | |
| Mini proje | — | | — | |
| Demo A provası (portal turu) | ~8 dk | | | |
| Demo B provası (OpenShift Local) | ~12 dk (+ `kind` ~4 dk) | | | |
| Ders sonrası sıfırlama (`notes.md` bölüm 7) | — | | | |

> **Not:** Planlanan süreler lab dosyalarındaki ve `notes.md` bölüm 1'deki tahminlerdir; ölçülen süreler buraya yazıldıktan sonra o iki yer güncellenir.

## Portallarda bulduğum gerçek menü yolları (LAB-05-01)

Lab bilerek menü yolu vermez. Bulduğum yolları buraya yazarım; menü değişince bu tablo güncellenir. Hesap bilgisi yazmayın.

| # | Aradığım şey | Bulduğum menü yolu | Sayfa başlığı | Tarih |
|---|---|---|---|---|
| 1 | `oc` CLI indirme | | | |
| 2 | OpenShift Local indirme | | | |
| 3 | Pull secret bölümü (düğme adları) | | | |
| 4 | Cluster Type sayfası | | | |
| 5 | OpenShift yaşam döngüsü sayfası | | | |
| 6 | Registry service account sayfası | | | |
| 7 | "How to request pull-secret rotation" | | | |
| 8 | Abonelik listesi | | | |
| 9 | `ubi10/httpd-24` katalog sayfası | | | |
| 10 | RHEL ISO indirme | | | |
| 11 | Developer Sandbox sayfası | | | |
| 12 | (challenge 3) Ecosystem Catalog'da Google Cloud'un kategorisi | | | |

## Takıldığım yerler

| # | Lab / adım | Ne oldu? | Nasıl çözdüm? | İşlendi → hedef |
|---|---|---|---|---|
| 1 | | | | |

## Beklenmedik çıktılar ve hatalar

| # | Lab / adım | Komut veya ekran | Beklenen | Gördüğüm (özet; tam çıktı `evidence/`) | İşlendi → hedef |
|---|---|---|---|---|---|
| 1 | | | | | |

## "Keşke baştan söylenseydi" dediklerim

- 

## Aklıma gelen sorular

- 

## Malzemede düzeltilmesi gerekenler

| # | Dosya / bölüm | Sorun | Önerilen düzeltme | İşlendi → hedef |
|---|---|---|---|---|
| 1 | | | | |

---

## Doğrulanmalı listesi

İşaretlemeden önce sonucu kısa bir notla yazın; sonuç materyaldekinden farklıysa "Malzemede düzeltilmesi gerekenler" tablosuna da satır ekleyin. Koşul maddeleri (abonelik, deneme, ürün) için kaynak URL'sini ve tarihi de yazın; sonuç `docs/references.md` M05 bölümüne ve `versions.yaml` → `unverified` listesine işlenir.

### Ürün ailesi ve koşullar (README 5.1–5.6, `docs/references.md` "M05'te doğrulanamayan maddeler")

- [ ] Fedora CoreOS'un RHCOS'un doğrudan upstream'i olduğuna dair resmî bir ifade var mı? (README 5.2; docs.fedoraproject.org otomatik erişimi engelledi) Sonuç:
- [ ] OpenShift Platform Plus'ın içerik listesi (README 5.3). Sonuç:
- [ ] OpenShift Dedicated ve OpenShift on IBM Cloud faturalaması (README 5.3). Sonuç:
- [ ] Yeni kurulan OpenShift cluster'ının Cluster Manager'a kendiliğinden kaydedilip 60 günlük değerlendirme aboneliğine bağlanması (README 5.6.4; yalnızca arama özetinden okundu, OCM belgesi 403 verdi). Sonuç:
- [ ] OpenShift değerlendirme aboneliği bitince cluster ve iş yüklerinin davranışı: çalışmaya devam ediyor mu, güncelleme alabiliyor mu? (README 5.6.4, 5.7) Sonuç:
- [ ] OpenShift Dedicated deneme cluster'larının 60 gün sonunda tam aboneliğe geçirilmezse otomatik silinmesi (README 5.6.4; yalnızca arama özetinden, <https://access.redhat.com/node/6184681>). Sonuç:
- [ ] OpenShift Dedicated denemesinde Google Cloud altyapı ücretinin denemeye dahil olup olmadığı. Sonuç:
- [ ] Developer Sandbox süresi bitince verinin ne zaman silindiği (README 5.6.4; SSS'de yazılı değil). Sonuç:
- [ ] Developer Sandbox'ta çalışan OpenShift sürümü (README 5.6.4; `versions.yaml` → `developer_sandbox.openshift_version: unverified`). Sonuç:
- [ ] Developer Subscription ve denemelerin ücretli, eğitmen eşliğinde sınıf eğitiminde kullanımı (K-09; README 5.6.12; koşullar metni eğitim kullanımını ele almıyor). Sonuç ve kaynak:
- [ ] Windows Server 2025 değerlendirmesinin lablarda kullanımı (lisans koşulları, sınıf kullanımı) — karar bekleniyor; Windows içeren lablar `BLOCKED` (README 5.6.11). Sonuç:

### Pull secret (README 5.6.7)

- [ ] "How to request pull-secret rotation" makalesinin çözüm adımları (<https://access.redhat.com/solutions/6992996>; çözüm bölümü giriş gerektiriyor). Sonuç:
- [ ] Aynı makalenin "Issue" bölümündeki **ikinci** durum (LAB-05-01 Adım 4; `challenge-solutions.md` bölüm 3.1 satır 7 güncellenecek). Sonuç:
- [ ] Mevcut bir OpenShift Local instance'ının, `crc config set pull-secret-file` ile gösterilen yeni dosyayı yeniden başlatmada kullanıp kullanmadığı (README 5.6.7). Sonuç:
- [ ] Pull secret sayfasında düğme adları ("Download" / "Copy" benzeri) ve düğmelere basılmadan içeriğin ekranda görünüp görünmediği (LAB-05-01 Adım 3; ENV-01 F.1; Demo A bunu varsayar). Sonuç:

### Portallar (LAB-05-01)

- [ ] Portal menü adları (Hybrid Cloud Console Downloads, OpenShift Local sayfası, Cluster Type; Customer Portal abonelik yönetimi). Sonuç: (yukarıdaki "gerçek menü yolları" tablosu)
- [ ] Ecosystem Catalog image sayfasındaki alan adları (sağlık notu, "Get this image" sekmesi vb.) ve `ubi10/httpd-24` için listelenen mimariler. Sonuç:
- [ ] `ubi10/httpd-24` sayfasında `10.3` etiketinin bulunması. Sonuç:
- [ ] Bilgi bankası makalelerinin ücretsiz hesapta görünen kısmı (başlık + "Issue"; "Resolution" kapalı mı?). Sonuç:
- [ ] RHEL 10.3 DVD ISO dosya adının biçimi (LAB-05-01 satır 10). Sonuç:
- [ ] OpenShift yaşam döngüsü sayfasındaki tarihler: 4.22 bakım bitişi 2027-12-31, 5.0 tam destek bitişi 2027-11-30. Sonuç:
- [ ] Ecosystem Catalog'da bulut sağlayıcıları kategorisinin tam adı ve Google Cloud'un sayfası (LAB-05-01 challenge 3). Sonuç:
- [ ] Registry service account sayfasının mevcut hesapları listeleyip listelemediği (Demo A'da açılmaması gerekçesi). Sonuç:

### LAB-05-02 — ENV-01 (OpenShift Local)

> **Not — VM provası (2026-12-10):** Yol B, kursun GCP VM'inde (OpenShift Local 5.0.0, `crc-host`, `developer`) baştan sona prova edildi. Aşağıdaki maddelerin sonundaki "Prova gözlemi" notları provanın kaydıdır ve işlendiği yer (→) yazılıdır. `[x]` yalnızca gözlemin maddeyi tamamen kapattığı yerlerde konmuştur; 4.22.14 ve ENV-00 açık kalır. Kendi çalışmanızda farklı bir sonuç görürseniz "Sonuç:" kısmına yazın. Prova özeti: `../evidence/README.md`.

- [ ] `oc apply` sırasında `Warning: would violate PodSecurity "restricted:latest"` uyarısı görünüyor mu; tam metin? Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Görünmedi. Manifest'ler proje oluşturulduktan ~2 sn sonra uygulandı; projede daha sonra `pod-security.kubernetes.io/warn`/`audit` etiketleri vardı. Olası neden etiket eşitleyicisinin henüz etiketlememiş olması (doğrulanmadı). Uyarının hangi koşulda göründüğü açık. → LAB-05-02 Adım B3
- [x] Pod'a uygulanan SCC `restricted-v2` mi (`openshift.io/scc`)? `restricted-v3` 4.20'den beri var ve `hostUsers: false` istiyor. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `restricted-v2`. → LAB-05-02 Adım B4
- [x] `oc exec ... -- id` çıktısının biçimi: `uid=1000680000(1000680000)` mi, parantezsiz mi? Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `uid=1001240000(1001240000) gid=0(root) groups=0(root),1001240000` (parantezli, ad yerine sayı). → LAB-05-02 Adım B4
- [x] `runAsUser` değerinin projenin `openshift.io/sa.scc.uid-range` aralığının ilk değeri olması. Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `1001240000`, aralık `1001240000/10000`. → LAB-05-02 Adım B4
- [x] Node adı `crc` mi (`oc get pods -o wide`)? Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Evet, `crc`. → LAB-05-02 Adım B3
- [x] Route adı (`web-lab05.apps-crc.testing`) GCP VM'inde çözülüyor mu; çözülmüyorsa `--resolve` yedeği çalışıyor mu (`getent hosts api.crc.testing` → `127.0.0.1`?) Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Ad doğrudan çözüldü: OpenShift Local Route adlarını VM'in `/etc/hosts` dosyasına `127.0.0.1` olarak ekliyor (yeni Route'un adı `oc apply`'dan hemen sonra çözülüyordu). `--resolve` yedeği de çalıştı. → LAB-05-02 Adım B5, Uyumlu Ortamlar
- [x] `curl` döngüsünde birden fazla Pod adı görülüyor mu (varsayılan algoritma `random`)? Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Altı istekte iki farklı Pod (üçüncüsü hiç seçilmedi). → LAB-05-02 Adım B5
- [x] `root-test` Pod'unun hata metni (SCC listesi, `restricted-v3` satırı, sıra). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): Alan `.containers[0].runAsUser` (Pod düzeyinde yazılmasına rağmen); `restricted-v3` iki kez: `hostUsers` ve `must be in the ranges: [1000, 65534]`; 16 SCC listeleniyor (`nested-container` dahil). → LAB-05-02 Adım B7
- [x] Silinmiş projeye `developer` olarak `oc get project lab05`: `NotFound` mu `Forbidden` mı? Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `Forbidden` (`User "developer" cannot get resource "projects" … in the namespace "lab05"`). → LAB-05-02 Temizlik, Sık Karşılaşılan Hatalar
- [ ] `oc version` örnek çıktısındaki Kubernetes sürümü (5.0.0 → v1.36.5; 4.22.14 → v1.35.x). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): 5.0.0 → `v1.36.5`. `developer` için `Server Version` satırı **yok** (`kubeadmin` ile var). 4.22.14 prova edilmedi. → LAB-05-02 ön kontrol

### LAB-05-02 — ENV-00 (Developer Sandbox)

- [ ] **Quick create → Import YAML** menü adı; Developer görünümünde **+Add → Import YAML** var mı? Sonuç:
- [ ] Pod sayfasında **Terminal** sekmesi ve `id` çıktısı. Sonuç:
- [ ] **Home → API Explorer** menü adı ve Group filtresi. Sonuç:
- [ ] Projenin `openshift.io/sa.scc.uid-range` açıklamasının Sandbox'ta görünür olması. Sonuç:
- [ ] Sandbox'ta SCC'nin `restricted-v2` olması. Sonuç:
- [ ] Sandbox'ta yeni proje oluşturmanın `Forbidden` vermesi (tam metin). Sonuç:
- [ ] Sandbox kotası 5 kopyaya izin veriyor mu (challenge 1; `exceeded quota`)? Sonuç:
- [ ] Console'da Service → Create Route menüsü (challenge 3). Sonuç:

### Challenge çözümlerindeki varsayımlar (`challenge-solutions.md`)

- [ ] `oc expose service web --name web-plain` Route'unda `spec.port.targetPort` değeri (Service port adı `http` mı?) ve Service label'larının kopyalanması (bölüm 4.3). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `targetPort: "http"` (port adı). Label kopyalanması gözlenmedi (bakılmadı). → `challenge-solutions.md` 4.3
- [x] TLS'siz Route'a `https://` ile istekte dönen yanıt ve durum kodu (bölüm 4.3). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `503`. `oc expose`'dan hemen sonra `http://` de `503` döndü; birkaç saniye sonra `200` (router yeniden yükleniyor). `web` Route'una `http://` → `302 https://…/`. → `challenge-solutions.md` 4.3
- [ ] Challenge 4'teki `securityContext` eklenince PodSecurity uyarısının kaybolması ve UID'nin değişmemesi (bölüm 4.4). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `configured`, uyarı yok, UID `1001240000` (değişmedi). İlk uygulamada da uyarı görünmediği için "kaybolma" gözlenemedi. → `challenge-solutions.md` 4.4
- [ ] Aynı `web-deploy-secure.yaml` dosyasının `kind`'da `CreateContainerConfigError` vermesi (`runAsNonRoot` + root image) (bölüm 4.4, bonus). Sonuç:
- [x] İki projenin UID aralıklarının farklı olması (challenge 2). Sonuç: Prova gözlemi (VM, OpenShift Local 5.0.0, 2026-12-10): `lab05` `1001240000/10000`, `lab05b` `1001270000/10000`; Pod'lar `1001270000`. → `challenge-solutions.md` 4.2

### Demolar (`demo-script.md`)

- [ ] Image'ın CRC node'unda önceden çekilip silindikten sonra yerel depoda kalması (Demo B hazırlığı). Sonuç:
- [ ] `kind` tarafında `kubectl apply -f web-route.yaml` hata metni (`no matches for kind "Route"`). Sonuç:
- [ ] `kind` tarafında `kubectl exec deploy/web -- id` çıktısı (`uid=0(root)`). Sonuç:

---

## Gerçek çıktıyla değiştirilecek örnek çıktılar

Labları çalıştırdıktan sonra aşağıdaki "Örnek çıktı" bloklarının yerine (arındırılmış) gerçek çıktı konabilir. Kanıt dosyasının yolunu sağ sütuna yazın; materyal güncellenirken blok başlığı "Örnek çıktı"dan "Gerçek çıktı (ortam, tarih)" biçimine çevrilir.

| # | Yer | Blok | Kanıt dosyası |
|---|---|---|---|
| 1 | LAB-05-01 Adım 1 | `uname -sm` | (sır yok; kanıt olarak doldurulmuş, arındırılmış `portal-map.md`) |
| 2 | LAB-05-01 Adım 6 | Gizlilik kontrolü | |
| 3 | LAB-05-02 ön kontrol | `oc whoami`, `oc version` | İşlendi (prova 2026-12-10): lab metni + `labs/images/LAB-05-02-onkontrol.png` |
| 4 | LAB-05-02 Adım B1 | `oc new-project`, `oc get project` | İşlendi: `LAB-05-02-adim-b1.png` |
| 5 | LAB-05-02 Adım B3 | `oc apply` (PodSecurity uyarısı), `rollout status`, `get pods -o wide` | İşlendi: `LAB-05-02-adim-b3.png` (uyarı görünmedi) |
| 6 | LAB-05-02 Adım B4 | `id`, `runAsUser`, `openshift.io/scc`, UID aralığı | İşlendi: `LAB-05-02-adim-b4.png` |
| 7 | LAB-05-02 Adım B5 | `oc get route`, `curl` döngüsü (ve gerekirse `--resolve`) | İşlendi: `LAB-05-02-adim-b5.png`, `LAB-05-02-adim-b5-yedek.png` |
| 8 | LAB-05-02 Adım B6 | `oc get projects`, `oc api-resources` | İşlendi: `LAB-05-02-adim-b6.png` |
| 9 | LAB-05-02 Adım B7 | Root Pod `Forbidden` metni | İşlendi: `LAB-05-02-adim-b7.png` |
| 10 | LAB-05-02 Temizlik | `oc delete project`, `oc get projects` | İşlendi: `LAB-05-02-temizlik.png`, `LAB-05-02-temizlik-2.png` |
| 11 | LAB-05-02 Yol A (Sandbox) | `id` (Console Terminal), Pod YAML'ındaki `runAsUser` ve `openshift.io/scc` (ekran görüntüsü yerine metin; `<SANDBOX_NS>`) | |
| 12 | LAB-05-03 | Arındırılmış örnek karar notu | `evidence/LAB-05-03/` |
| 13 | `challenge-solutions.md` | Bölüm 4.1–4.4 örnek çıktıları | İşlendi (prova 2026-12-10): `instructor/images/LAB-05-02-challenge-*.png` |
| 14 | `demo-script.md` | Demo B örnek çıktısı | |
