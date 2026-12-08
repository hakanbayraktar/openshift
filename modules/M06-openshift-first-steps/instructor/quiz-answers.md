# M06 — Quiz Cevap Anahtarı

Bu belge `quiz.md` sorularının doğru cevaplarını, çeldiricilerin neden yanlış olduğunu, ilgili ders notu bölümünü ve lab adımını verir. **Öğrencilere dağıtılmaz.**

## Hedef kapsama özeti

| Hedef | Sorular | Adet |
|---|---|---|
| H1 — Web Console birleşik görünüm, durum/log/event/YAML bulma | A1, A2, B1, D2 | 4 |
| H2 — `oc` kurulumu, giriş yöntemleri, token güvenliği ve context | A3, A4, B2, C1, D1, E3 | 6 |
| H3 — Project ve Namespace ilişkisi, proje komutları, `admin`/`edit`/`view` | A5, A6, B3, C2, D1, E1 | 6 |
| H4 — `oc` ile `kubectl`, kaynak inceleme (`get`, `describe`, `logs`, `rsh`, `exec`, `explain`) | A7, A8, B4, C3, D2, E1, E2 | 7 |
| H5 — Katalogdan uygulama dağıtımı ve oluşan kaynak zinciri | A9, A10, B4, C4, D2 | 5 |
| H6 — Developer Sandbox yetki/kota sınırları, `can-i`, `Forbidden` yorumu, ortam seçimi | A11, A12, B5, C4, D1, D2, E2 | 7 |

Her öğrenme hedefi Bölüm A'da en az iki kez, genel toplamda ise en az dört kez ölçülür. Toplam 26 soru: A 12, B 5, C 4, D 2, E 3. (Birden fazla hedefi ölçen sorular tabloda ilgili hedeflerin hepsinde sayılır.)

**Puanlama önerisi (toplam 100 puan):**

- Bölüm A: soru başına 2 puan (12 × 2 = 24)
- Bölüm B: soru başına 4 puan, gerekçe dahil (5 × 4 = 20). Yalnızca "Doğru/Yanlış" yazıp gerekçe vermeyen öğrenciye yarım puan (2 puan) verin.
- Bölüm C: soru başına 7 puan (4 × 7 = 28). Alt maddeler kendi içinde eşit dağıtılır.
- Bölüm D: senaryo başına 14 puan (2 × 14 = 28). Alt maddeler: a 4, b 3, c 3, d 4 puan.
- Bölüm E: puanlanmaz; sözlü değerlendirme veya sınıf tartışmasında kullanılır (0).
- Toplam: 24 + 20 + 28 + 28 = 100. Geçme notu önerisi: 70.

> **Not — Sürüm ve ortam doğrulaması:** Ders notu ve lablar OpenShift 4.22 ve 5.0 kaynak kodu ile dokümantasyonuna göre hazırlanmıştır (`DOCUMENTED`). Canlı Sandbox provasında değişen bir davranış (ör. Sandbox'ta Developer görünümünün açık olması veya kota değerleri) fark edilirse ilgili açıklama sınıfla paylaşılır; sınav soruları ders notundaki doğrulanmış kavram ve komutları ölçer.

---

## Bölüm A — Çoktan Seçmeli

**A1. Doğru: b)** OpenShift 4.19'dan başlayarak (4.22 ve 5.0 dahil) Administrator ve Developer görünümleri tek bir birleşik görünümde toplanmıştır; Developer görünümü varsayılan olarak kapalıdır ve yalnızca cluster-admin açabilir. **Workloads → Topology** ve **Ecosystem → Software Catalog** birleşik menüdedir.
Çeldiriciler: a) 4.19 öncesi eski davranıştır; c) 5.0'da görsel tema (PatternFly "Project Felt") yenilenmiştir ancak yerleşim ve menüler aynı kalmıştır; d) Developer görünümünü açmak `console.operator.openshift.io/cluster` üzerinde cluster düzeyinde bir ayardır, **User preferences**'tan yapılamaz.
Hedef: H1 · Ders notu 5.1.2, 7 · LAB-06-01 Adım 2, 10.

**A2. Doğru: c)** Web Console bir API istemcisidir; Topology panelindeki ölçekleme oku Deployment'ın `spec.replicas` alanını güncelleyerek `oc scale` ile aynı API nesnesini değiştirir. Pod logları **Workloads → Pods → Pod → Logs** sekmesindedir.
Çeldiriciler: a) Topology, Deployments sayfası ve YAML aynı API nesnesinin farklı görünümleridir; b) Console size `oc`'tan fazla yetki vermez, node listeleme yetkisi olmayan kullanıcı **Compute** bölümünü görmez; d) Pod sayfasındaki **Terminal** sekmesi `pods/exec` yetkisiyle doğrudan container içinde çalışır; Web Terminal Operator yalnızca üst çubuktaki bağımsız web terminali için gerekir.
Hedef: H1 · Ders notu 5.1.1, 5.1.5, 5.1.6 · LAB-06-01 Adım 5–7.

**A3. Doğru: b)** Bağlandığınız cluster'ın Web Console'undaki **?** → **Command line tools** sayfası her zaman o cluster sürümüyle uyumlu `oc` sürümünü sunar; sürüm uyumu için önerilen yoldur.
Çeldiriciler: a) `oc` ile `kubectl` aynı dosya değildir, `oc` OpenShift'e özgü komutları ve API desteğini ekler; c) M04'teki `kubectl` (v1.37.3) OpenShift 4.22 (Kubernetes 1.35) ile iki alt sürüm farklıdır, desteklenen farkın dışındadır; d) `oc` ev dizinine (`~/bin/oc` veya `%USERPROFILE%\bin\oc.exe`) yönetici yetkisi olmadan kurulabilir.
Hedef: H2 · Ders notu 3.2, 5.2 · LAB-06-02 Adım A2, A3.

**A4. Doğru: b)** `read -rs OC_TOKEN` token'ı ekranda göstermeden okur, `oc login --token="$OC_TOKEN" --server=...` ile geçmişe yalnızca değişken adı yazılır ve `unset OC_TOKEN` değişkeni temizler. `oc logout` token'ı hem kubeconfig'ten hem sunucudan siler.
Çeldiriciler: a) Komutu doğrudan yapıştırmak token'ı `~/.bash_history` veya `~/.zsh_history` dosyasına kaydeder; c) Varsayılan OpenShift token ömrü 24 saattir (OpenShift Local'da 365 gün) ve token bir parola gibi korunur; d) `oc logout` token'ı sunucudan da siler.
Hedef: H2 · Ders notu 5.3.1, 5.3.5, 9 · LAB-06-02 Adım A4.

**A5. Doğru: c)** `Project` (`project.openshift.io/v1`), ek annotation'ları (`openshift.io/display-name`, `openshift.io/description`, `openshift.io/requester`, `openshift.io/sa.scc.uid-range`) ve erişim kurallarıyla sunulan bir `Namespace` görünümüdür. `oc get projects` yalnızca erişiminiz olan projeleri döndürür; `oc get namespaces` cluster kapsamlı listeleme istediği için normal kullanıcıda `Forbidden` döner.
Çeldiriciler: a) Aynı nesnenin iki görünümüdür; b) Normal kullanıcı `oc create namespace` için `Forbidden` alır, proje oluşturma `self-provisioner` rolüyle `oc new-project` (`ProjectRequest`) üzerinden yapılır; d) `openshift-` ve `kube-` ile başlayan adlar `oc new-project` ile açılamaz.
Hedef: H3 · Ders notu 5.4.1, 5.4.3 · LAB-06-03 Adım A2–A3, B2, B4, B6.

**A6. Doğru: a)** OpenShift'in varsayılan proje rollerinde `admin` projeyi ve rol bağlamalarını yönetir ancak proje kotasını değiştiremez; `edit` çoğu nesneyi değiştirir ama rol/rol bağlamalarını göremez ve değiştiremez; `view` yalnızca okur (rolleri ve bağlamaları göremez).
Çeldiriciler: b) `admin` kotayı değiştiremez, `edit` rol bağlaması veremez (Sandbox'ta bunu sağlayan ek `rbac-edit` rolüdür), `view` hiçbir şeyi değiştiremez; c) İki rol arasında rol bağlaması yönetimi farkı vardır; d) `view` rolü rol bağlamalarını göremez.
Hedef: H3 · Ders notu 5.4.4, 12 · LAB-06-03 Adım A5, B5.

**A7. Doğru: b)** `oc`, `kubectl`'in üst kümesidir ve her ikisi de aynı `~/.kube/config` (veya `KUBECONFIG`) dosyasını okur. `oc get all` bir kategori olduğu için `ConfigMap`, `Secret`, `PersistentVolumeClaim`, `ServiceAccount`, `RoleBinding`, `NetworkPolicy` gibi türleri kapsamaz.
Çeldiriciler: a) İkisi aynı kubeconfig'i okuduğu için `oc login` sonrası `kubectl config current-context` de değişir; c) `oc delete all -l ...` sonrası `ConfigMap`, `Secret` ve `PVC` kalabilir; d) `oc status` OpenShift'e özgüdür, `kubectl`'de yoktur.
Hedef: H4 · Ders notu 5.3.3, 5.5, 5.6.1, 5.6.6 · LAB-06-02 Adım A6, LAB-06-04 Adım 2.

**A8. Doğru: b)** `--previous` bayrağı, yeniden başlamış bir Pod'un bir önceki çökmüş container'ına ait logu gösterir; `CrashLoopBackOff` teşhisinde çökme nedeni buradan okunur.
Çeldiriciler: a) `-f` o anki container'ı canlı izler, önceki çöküşün logunu getirmez; c) `CrashLoopBackOff` anında container beklemede olduğu için `oc rsh` bağlanamaz; d) `oc explain` alan şemasını gösterir, Pod'un logunu vermez.
Hedef: H4 · Ders notu 5.6.3 · LAB-06-04 Adım 3 (S7).

**A9. Doğru: b)** `Httpd` katalog örneği S2I ile `BuildConfig` → `Build` → `ImageStream` → `Deployment` → `ReplicaSet` → `Pod` zincirini, ayrıca `Service`, `Route` ve webhook Secret'larını oluşturur. Dış trafik tarayıcı → `Route` → `Service` → `Pod` yolunu izler.
Çeldiriciler: a) Örnek dağıtımı `BuildConfig`, `ImageStream`, `Service` ve `Route` da üretir; c) `DeploymentConfig` 4.14'ten beri kullanımdan kaldırılacak (deprecated) durumdadır (4.22 ve 5.0'da mevcuttur ancak yeni uygulamalarda `Deployment` kullanılır); d) Build Pod'u işi bitince `Completed` durumuna geçer, uygulamanın çalışması için `Running` kalması gerekmez.
Hedef: H5 · Ders notu 5.7, 7 · LAB-06-05 Adım 2–6.

**A10. Doğru: a)** Hazır image'dan (**+** → **Container images**) dağıtımda kaynak koddan derleme yapılmadığı için `BuildConfig` ve `Build` oluşmaz; yalnızca `Deployment`, `Service` (ve seçiliyse `Route`) oluşur. `oc new-app` ise `BuildConfig`, `ImageStream`, `Deployment` ve `Service` oluşturur fakat `Route` oluşturmaz; dış erişim için `oc expose service/...` gerekir.
Çeldiriciler: b) `oc new-app` Route oluşturmaz; c) Hazır image'da S2I build yapılmaz; d) `oc new-app` normal geliştirici yetkisiyle kendi projesinde çalışır.
Hedef: H5 · Ders notu 5.7 · LAB-06-05 Adım 2 (yedek yol), Adım 7, Challenge 3.

**A11. Doğru: c)** Mesaj `is forbidden` ile başlasa da devamındaki `exceeded quota: compute-deploy` ifadesi sorunun RBAC yetkisi değil, proje kotasının dolması olduğunu gösterir. `oc describe quota` ile `Used`/`Hard` sütunlarına bakılır ve kullanılmayan iş yükleri silinir veya ölçeği düşürülür.
Çeldiriciler: a) RBAC yetkisi vardır; ayrıca `admin` rolü de kotayı değiştiremez; b) Token süresi dolsaydı `Unauthorized` (401) alınırdı; d) Sandbox'ta node listeleme ve ekleme yetkisi yoktur, sorun cluster donanımı değil proje kotasıdır.
Hedef: H6 · Ders notu 5.8.4, 5.8.6, 11 · LAB-06-06 Görev 2, 4.

**A12. Doğru: c)** Developer Sandbox tek proje verir (`oc new-project` reddedilir) ve `cluster-admin` yetkisi yoktur. Birden çok proje açmak (`self-provisioner`) ve `kubeadmin` ile node, `ClusterOperator` veya `console.operator.openshift.io/cluster` gözlemi/değişikliği yapmak için OpenShift Local (ENV-01) gerekir.
Çeldiriciler: a), b) ve d) işlemlerinin tamamı Sandbox'ta kendi projenizde (`developer`/Sandbox kullanıcısı yetkisiyle) yapılabilir.
Hedef: H6 · Ders notu 3.1, 5.8.3 · LAB-06-01 Adım 10, LAB-06-03, LAB-06-06 Görev 5, LAB-06-07 Adım 5.

---

## Bölüm B — Doğru / Yanlış

**B1. Yanlış.** Web Console'daki Project seçici ile terminaldeki `oc project` birbirinden tamamen bağımsızdır; Console tarayıcı oturumunda seçili projeyi, `oc` ise `~/.kube/config` dosyasındaki etkin context'in namespace'ini kullanır. İkisini ayrı ayrı doğrulamak gerekir.
Hedef: H1 · Ders notu 5.1.4 (Uyarı).

**B2. Yanlış.** Kendinden imzalı sertifika uyarısını `y` ile geçmek yalnızca OpenShift Local gibi lab ortamlarında kabul edilebilir. Kurumsal veya üretim cluster'larında `--insecure-skip-tls-verify` kalıcı çözüm değildir; BT/platform ekibinden CA sertifika dosyası alınıp `--certificate-authority=DOSYA` ile doğrulanmalıdır.
Hedef: H2 · Ders notu 5.3.4, 9, 11 · LAB-06-02 Sık Karşılaşılan Hatalar.

**B3. Doğru.** `oc new-project` arka planda bir `ProjectRequest` gönderir; API sunucusu projeyi proje şablonuna göre oluşturur, talep eden kullanıcıya `admin` rol bağlamasını atar ve `oc` etkin projeyi yeni projeye geçirir ("Now using project ...").
Hedef: H3 · Ders notu 5.4.2, 5.4.3 · LAB-06-03 Adım B3.

**B4. Yanlış.** `all` bir kaynak türü değil kategoridir (`Pod`, `Service`, `Deployment`, `ReplicaSet`, `Route`, `ImageStream`, `BuildConfig`, `Build` vb.). `ConfigMap`, `Secret` (webhook Secret'ları dahil) ve `PersistentVolumeClaim` bu kategoride değildir; `oc delete all` sonrası ayrıca listelenip silinmelidir.
Hedef: H4, H5 · Ders notu 5.6.1 (Uyarı) · LAB-06-04 Adım 2 ve Temizlik, LAB-06-05 Adım 5 ve Temizlik.

**B5. Yanlış.** `oc auth can-i` yalnızca RBAC yetkisini sorgular; kabul denetimi (admission) aşamasında uygulanan `ResourceQuota`, `ClusterResourceQuota` veya SCC kurallarını denetlemez. Sandbox'ta `services.loadbalancers` kotası `0` olduğu için `oc create service loadbalancer ...` isteği kota aşımıyla reddedilir.
Hedef: H6 · Ders notu 5.8.2, 5.8.3, 6 · LAB-06-06 Görev 4.

---

## Bölüm C — Komut Yazma

**C1.** (7 puan: a 3, b 2, c 2)

a)
```bash
read -rs OC_TOKEN
oc login --token="$OC_TOKEN" --server=https://api.sandbox.example.com:6443
unset OC_TOKEN
```

b) `bash` için:
```bash
history | grep 'sha256[~]'
```
`zsh` için:
```bash
history 1 | grep 'sha256[~]'
```
*(Not: `history | grep 'sha256[~]'` bash'te tüm geçmişi arar; `zsh`'de `history` yalnızca son satırları gösterdiği için `history 1` ile baştan aranır. `[~]` yazımı `grep`'in kendi komut satırını eşleştirmesini önler.)*

c)
```bash
oc whoami
oc whoami --show-server
oc whoami --show-context
oc whoami --show-console
```
*(`oc whoami -c` de `--show-context` için kabul edilir.)*
Hedef: H2 · Ders notu 5.3.1, 5.3.2 · LAB-06-02 Adım A4, A5, Doğrulama.

**C2.** (7 puan: a 2, b 2, c 3)

a)
```bash
oc new-project lab06-a --display-name="LAB-06 Proje A" --description="M06 lab projesi"
```

b)
```bash
oc projects
oc project -q
```
*(`oc get projects` de ilk komut için kabul edilir.)*

c)
```bash
oc get rolebindings -o 'custom-columns=AD:.metadata.name,ROL:.roleRef.name,KIME:.subjects[*].name'
```
*(Not: `custom-columns` değerinin tek tırnak içinde yazılması `zsh`'de `[*]` karakterinin dosya adı genişletmesine (glob) takılmasını önler. Tek tırnak unutulduysa puanın küçük bir kısmı kırılır ve öğrenciye gerekçesi not edilir.)*
Hedef: H3 · Ders notu 5.4.2 · LAB-06-03 Adım A1, A5, B3.

**C3.** (7 puan: a 1,5, b 2, c 1,5, d 2)

a)
```bash
oc get pods -l course-lab=lab-06-04 -o wide
```

b)
```bash
oc exec "$POD" -c web -- id
oc rsh -c web "$POD"
```
*(İkinci komut için `oc exec -it "$POD" -c web -- sh` da kabul edilir.)*

c)
```bash
oc logs crashy --previous
```

d)
```bash
oc get events --sort-by=.lastTimestamp
oc explain route.spec.to
```
Hedef: H4 · Ders notu 5.6.1–5.6.6 · LAB-06-04 Adım 3 (S1, S5, S6, S7) ve Adım 5.

**C4.** (7 puan: a 2,5, b 3, c 1,5)

a)
```bash
oc new-app httpd~https://github.com/sclorg/httpd-ex.git --name=hello-httpd -l course-lab=lab-06-05
oc expose service/hello-httpd -l course-lab=lab-06-05
```

b)
```bash
oc auth can-i create projectrequests
oc auth can-i list nodes
oc auth can-i list pods -n openshift-console
```

c)
```bash
oc describe quota
oc describe limitrange
```
*(`oc describe resourcequota` da ilk komut için kabul edilir.)*
Hedef: H5, H6 · Ders notu 5.7, 5.8.4, 5.8.5 · LAB-06-05 Adım 7, LAB-06-06 Görev 1 ve 2.

---

## Bölüm D — Sorun Giderme Senaryosu

**D1.** (14 puan: a 4, b 3, c 3, d 4)

a) **Kök nedenler:**
1. Etkin kubeconfig context'i M04'ün yerel `kind-m04` Kubernetes cluster'ında kalmıştır. Upstream Kubernetes'te `Route` (`route.openshift.io`) kaynağı olmadığı için API sunucusu bu türü tanımaz; `oc` istemcisi sağlamdır, yanlış sunucuya bağlıdır.
2. Oturum token'ının süresi dolmuş, `oc logout` yapılmış veya ilgili bağlamda hiç giriş yapılmamıştır; sunucu kimliği doğrulayamaz.
3. `ayse` kullanıcısının kimliği doğrulanmıştır ancak `team-shop` projesinde `Route` silme RBAC yetkisi yoktur (örneğin `view` rolündedir veya o projede yetkisi yoktur).

b) **`Unauthorized` (401) ile `Forbidden` (403) farkı:**
- `401 Unauthorized`: Kimliğiniz doğrulanamadı (kim olduğunuz bilinmiyor; giriş yok veya token süresi doldu). Çözüm kullanıcıdadır: yeniden `oc login`.
- `403 Forbidden`: Kimliğiniz doğrulandı (kim olduğunuz biliniyor) ancak istediğiniz işlem için yetkiniz (veya kotanız) yok. Yeniden giriş yapmak sorunu çözmez; rol değişikliği veya farklı bir yöntem gerekir.

c) **3. mesajın beş parçası:**
- **Kim:** `User "ayse"` — isteği yapan kimlik
- **Fiil:** `cannot delete` — silme işlemi
- **Kaynak:** `resource "routes"` — hedef kaynak türü
- **API grubu:** `in API group "route.openshift.io"` — OpenShift'e özgü Route API grubu
- **Kapsam:** `in the namespace "team-shop"` — proje (namespace) kapsamı (cluster genelinde değil)

d) **Teşhis ve çözüm:**
1. Teşhis: `oc whoami --show-server` ve `oc config get-contexts`. Çözüm: `oc config use-context <OPENSHIFT_CONTEXT>` ile OpenShift bağlamına geçmek (veya yeniden `oc login`).
2. Teşhis: `oc whoami` ve `oc whoami --show-server`. Çözüm: Yeniden `oc login` (Sandbox'ta **Copy login command** ile yeni token alıp geçmişe yazmadan giriş; ENV-01'de `oc login -u developer https://api.crc.testing:6443`).
3. Teşhis: `oc whoami` (doğru kullanıcı mı?), `oc auth can-i delete routes -n team-shop` ve `oc get rolebindings -n team-shop` (görme izni varsa). Çözüm: `team-shop` projesinin yöneticisinden (`admin`) uygun rolü (`edit` veya `admin`) talep etmek ya da silme işlemini yetkili kullanıcıya yaptırmak.

Hedef: H2, H3, H6 · Ders notu 5.3.3, 5.8.5, 5.8.6, 11 · LAB-06-02 Adım A6/B3, LAB-06-06 Görev 3 (3c).

**D2.** (14 puan: a 4, b 3, c 3, d 4)

a) **`api-worker` teşhisi:**
- `oc` sırası (get → describe → logs → events):
  1. `oc describe pod api-worker` (`State`, `Last State: Terminated`, `Reason`, `Exit Code`, `Restart Count` ve en alttaki `Events`)
  2. `oc logs api-worker --previous` (çökmeden hemen önceki çıktı)
  3. Gerekirse `oc get events --sort-by=.lastTimestamp`
- Web Console karşılığı: **Workloads → Pods → api-worker** sayfasında **Details**, **Events** ve **Logs** (varsa önceki log seçeneği) sekmeleri; proje geneli olaylar için **Home → Events**.
- Neden `--previous`? `CrashLoopBackOff` durumunda mevcut container ya beklemededir ya da yeni başlamıştır; hatayı yazıp kapanan bir önceki container'ın çıktısını ancak `--previous` gösterir.

b) **`LimitRange` etkisi:**
- Manifest'te `resources` yazılmasa bile Developer Sandbox projesinde tanımlı `LimitRange` nesnesi her container'a otomatik varsayılan istek ve limit ekler (şablona göre varsayılan limit `1 CPU / 1000Mi`, varsayılan istek `10m / 64Mi`).
- Doğrulama komutu: `oc describe limitrange` (veya Pod/Deployment üzerinde `oc get limitrange`).

c) **Yetki değil, kota:**
- Mesajdaki `exceeded quota: compute-deploy` ifadesi sorunun RBAC yetkisi olmadığını, kabul denetimindeki kaynak kotası sınırı olduğunu gösterir (`limits.memory` kotası 30Gi/30Gi dolmuştur).
- İnceleme komutu: `oc describe quota` (ek olarak nesne sayıları için `oc describe appliedclusterresourcequota`).
- Çözüm: Projede kullanılmayan Deployment/Pod'ları silmek veya kopya sayısını düşürmek (`oc scale deployment/AD --replicas=...` veya `oc delete ...`). Normal kullanıcı (`edit` veya `admin`) kotayı kendi başına artıramaz.

d) **`oc delete all` sonrası kalabilecek türler:**
- `all` kategorisi `ConfigMap`, `Secret` (ör. katalog/build webhook Secret'ları), `PersistentVolumeClaim` (`PVC`), `ServiceAccount`, `RoleBinding` ve `NetworkPolicy` türlerini kapsamaz. Özellikle `PVC` kalmışsa depolama kotasını (en fazla 10 PVC / 80 GiB) tüketmeye devam eder. Ayrı ayrı kontrol edilip (ör. `oc get configmap,secret,pvc -l app=old-demo` veya `oc get secret | grep old-demo`) temizlenmelidir.

Hedef: H1, H4, H5, H6 · Ders notu 5.1.6, 5.6.1–5.6.3, 5.8.2, 5.8.4, 5.8.6 · LAB-06-01 Adım 7, LAB-06-04 Adım 2–3 (S5, S7, S8), LAB-06-05 Temizlik, LAB-06-06 Görev 2, 4.

---

## Bölüm E — Kısa Tartışma Soruları (Model Yanıtlar)

Puanlanmaz; Seviye 1 düzeyinde aşağıdaki çekirdek noktalar aranır.

**E1. `Project`–`Namespace` ve `oc`–`kubectl`:**
- `Project`, ek annotation'ları (`openshift.io/display-name`, `openshift.io/description`, `openshift.io/requester`, `openshift.io/sa.scc.uid-range`) ve erişim sarmalayıcısı bulunan bir Kubernetes `Namespace` görünümüdür. Normal kullanıcı `oc get namespaces` veya `oc create namespace` için `Forbidden` alırken, `oc get projects` ile kendi erişebildiği projeleri görür ve `self-provisioner` yetkisi varsa `oc new-project` (`ProjectRequest`) ile proje açıp o projenin `admin`'i olur.
- `oc`, `kubectl`'in üst kümesidir ve aynı `~/.kube/config` dosyasını okur. `kubectl`'in bütün komutlarını destekler; üstüne `oc login`/`logout`/`whoami`, `oc new-project`/`project`, `oc status`, `oc rsh`, `oc new-app`, `oc expose` ve `Route`/`BuildConfig`/`ImageStream` gibi OpenShift kaynakları için tam destek ekler. OpenShift'te günlük işte `oc` kullanılır; yalnızca standart Kubernetes nesneleriyle taşınabilir betik yazarken (cluster sürümüne uygun) `kubectl` tercih edilebilir.
Hedef: H3, H4 · Ders notu 5.4.1, 5.5, 14.

**E2. `Forbidden`–`Unauthorized` ve `oc get all`:**
- `Unauthorized` (401): Kimlik doğrulanamadı (giriş yapılmadı veya token süresi doldu) → çözüm `oc login`. `Forbidden` (403): Kimlik doğrulandı ama yetki yok (veya `exceeded quota` yazıyorsa kota doldu) → mesajın 5 parçası okunur, `oc auth can-i` veya `oc describe quota` ile doğrulanır.
- `all` bir kaynak türü değil kategoridir; Pod, Service, Deployment, ReplicaSet, Route, ImageStream, BuildConfig, Build gibi türleri listeler ama `ConfigMap`, `Secret`, `PersistentVolumeClaim`, `RoleBinding`, `ServiceAccount` gibi türleri göstermez. Temizlikte ve incelemede bunlara ayrıca bakılır.
Hedef: H4, H6 · Ders notu 5.6.1, 5.8.6, 14.

**E3. Token sızıntısında ilk adımlar:**
- İlk iş `oc logout` çalıştırmak: bu komut token'ı yalnızca kubeconfig'ten değil **sunucudan da siler** (Console'dan **Log out** da oturumu kapatır).
- Kabuk geçmişini kontrol etmek: bash'te `history | grep 'sha256[~]'`, zsh'de `history 1 | grep 'sha256[~]'`; satır varsa `~/.bash_history` veya `~/.zsh_history` dosyasından temizlemek. Token bir dosyaya veya Git reposuna girdiyse sızmış sayıp oradan da temizlemek.
- Önleme: Token'ı `read -rs OC_TOKEN` ile okuyup `oc login --token="$OC_TOKEN" --server=...` ve `unset OC_TOKEN` kullanmak (veya uygun ortamda `--web`), projeksiyonda **Display Token** açmamak ve `oc whoami -t` çalıştırmamak, `~/.kube/config` dosyasını paylaşmamak.
Hedef: H2 · Ders notu 5.3.1, 5.3.5, 9, 14 · LAB-06-02 Adım A4, Doğrulama.
