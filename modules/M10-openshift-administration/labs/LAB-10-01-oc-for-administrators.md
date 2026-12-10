# LAB-10-01 — Yönetici Gözüyle `oc`: Çıktı Biçimleri, `oc adm`, `patch`, Kimliğe Bürünme

Bu labda `oc` çıktısını tablo ve rapor biçimine sokmayı (`-o custom-columns`, `-o jsonpath`, `--sort-by`, seçiciler), bir nesneyi düzenleyici açmadan değiştirmeyi (`oc patch`, `oc set`) ve başka bir kullanıcının gözünden bakmayı (`--as`, `--as-group`) öğrenirsiniz. Lab sonunda üç küçük yönetici raporu üretmiş ve bir `403` kanıtı toplamış olacaksınız. Bu komutlar M10'un geri kalan bütün lablarında kullanılır.

| | |
|---|---|
| **Modül** | M10 — OpenShift Yönetimi (Blok A) |
| **Seviye** | Seviye 2 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` · Bölüm A ayrıca `ENV-00` Developer Sandbox |
| **Gerekli yetki** | Bölüm A: **developer** (kendi projeniz). Bölüm B: **cluster-admin** (`kubeadmin`): bütün namespace'leri okumak, `ClusterOperator` listesi, başka kullanıcı adına istek (`--as`) |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı; Bölüm A için kendi Sandbox hesabı da olur |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu lab henüz gerçek bir cluster'da çalıştırılmadı. Bütün çıktılar **örnektir**; sütun genişlikleri, Pod adları ve sürüm dizgileri ortama göre değişir.

## Amaç

Bu lab sonunda:

- `oc get` çıktısını `-o custom-columns`, `-o jsonpath`, `--sort-by`, `-l` ve `--field-selector` ile **biçimlendirebileceksiniz** (H1).
- Bir nesneyi `oc patch` (merge ve JSON patch) ve `oc set` ile **değiştirip** değişikliği `jsonpath` ile **doğrulayabileceksiniz** (H1).
- `--as` ve `--as-group` ile başka bir kullanıcının yetkisini **sınayabilecek**, kimliğe bürünmenin neyi sınamadığını **açıklayabileceksiniz** (H1, H4).

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Ön kontrol ~3 dk · Bölüm A (Adım 1–5) ~17 dk · Bölüm B (Adım 6–9) ~15 dk
- Süreler tahminidir; ilk image çekimi ölçülmedi.

## Ön Koşullar

- [ ] Ders notunun 5.1 ve 5.2 bölümleri okundu.
- [ ] M06 LAB-06-03 (proje, `oc get -o yaml`) ve M09 LAB-09-02 (`oc auth can-i`, `--as`) yapıldı.
- [ ] `ENV-01`: OpenShift Local çalışıyor; `developer` ve `kubeadmin` ile giriş yapabiliyorsunuz.

**Ön kontrol (`ENV-01`):**

```bash
mkdir -p ~/m10/lab-10-01
eval $(crc oc-env)
oc login -u developer https://api.crc.testing:6443
oc whoami
oc version --client
```

**Açıklama:**

- `mkdir -p ~/m10/lab-10-01`: Bu labda üreteceğiniz raporlar bu dizine yazılır. `-p` dizin varsa hata vermez.
- `eval $(crc oc-env)`: OpenShift Local'ın getirdiği, cluster sürümüyle eşleşen `oc`'yi `PATH`'e ekler.
- `oc login -u developer …`: Bölüm A'yı sıradan bir kullanıcı gibi yaparsınız. Parola sorulunca yazın; `-p` ile komut satırına yazmayın (kabuk geçmişine girer).

**Ön kontrol (`ENV-00` Sandbox):**

```bash
oc whoami
PROJECT=$(oc project -q)
echo "$PROJECT"
```

**Açıklama:** Sandbox'ta yeni proje açamazsınız; size verilen projeyi kullanırsınız. Adım 1'i atlayıp `PROJECT` değişkeniyle devam edin.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 veya 4.22.14 | DOCUMENTED | Deneysel — desteklenmiyor. Bütün bölümler |
| `ENV-01 (yerel)` | DOCUMENTED | Aynı |
| `ENV-00` Developer Sandbox | DOCUMENTED (yalnızca Bölüm A) | Proje açılamaz; `-A`, `oc get co`, `--as` yapılamaz (cluster-admin yok). `oc get users`/`groups` da cluster-admin ister |

## Senaryo

Yeni katıldığınız platform ekibinde ilk göreviniz üç küçük rapor: "Hangi Pod hangi node'da, hangi SCC ile çalışıyor?", "Hangi projeyi kim açtı?", "Platform Operator'ları hangi sürümde?" Ekip lideri ayrıca şunu istiyor: "Bir geliştirici bir şeyi yapamadığını söylediğinde, onun şifresini istemeden onun gözünden bakabilmelisin." Raporlarınızı `~/m10/lab-10-01/` altına kaydedeceksiniz. Bu komutların derli toplu hali kursun [`docs/oc-quick-reference.md`](../../../docs/oc-quick-reference.md) sayfasındadır.

## Adımlar

### Bölüm A — Çıktıyı biçimlendirmek ve değiştirmek (developer; `ENV-00`'da da yapılır)

#### Adım 1 — Çalışma projesi ve iki iş yükü

```bash
PROJECT=m10-oc
oc new-project "$PROJECT"
oc create deployment web --image=registry.access.redhat.com/ubi10/httpd-24:10.3 --port=8080 -n "$PROJECT"
oc create deployment pause --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 -n "$PROJECT"
oc label deployment web tier=frontend -n "$PROJECT"
oc rollout status deployment/web -n "$PROJECT" --timeout=180s
oc rollout status deployment/pause -n "$PROJECT" --timeout=180s
```

**Açıklama:**

- `oc new-project`: Projeyi açar ve sizi projenin `admin`'i yapar (M06). `ENV-00`'da bu satırı atlayın.
- İki Deployment: UBI 10 httpd (M04–M09'daki image) ve `agnhost` (varsayılan komutu `pause`; hiçbir şey yapmadan ayakta kalır, M04).
- `oc label deployment web tier=frontend`: Deployment nesnesine etiket ekler (Pod'lara değil). Adım 2'de etiketle süzeceksiniz.
- `oc rollout status`: Pod'lar hazır olana kadar bekler.

**Örnek çıktı:**

```text
Now using project "m10-oc" on server "https://api.crc.testing:6443".
deployment.apps/web created
deployment.apps/pause created
deployment.apps/web labeled
deployment "web" successfully rolled out
deployment "pause" successfully rolled out
```

#### Adım 2 — Seçiciler ve sıralama

```bash
oc get deployments -l tier=frontend -n "$PROJECT"
oc get pods --field-selector=status.phase=Running -n "$PROJECT"
oc get pods --sort-by=.metadata.creationTimestamp -n "$PROJECT"
oc get events --sort-by=.lastTimestamp -n "$PROJECT" | tail -5
```

**Açıklama:**

- `-l tier=frontend` (etiket seçici, label selector): Yalnızca bu etiketi taşıyan nesneler. `-l 'tier!=frontend'`, `-l 'tier in (frontend,backend)'` da geçerlidir.
- `--field-selector=status.phase=Running` (alan seçici): Etiket değil, nesnenin **alanına** göre süzer. Her alan desteklenmez; Pod için `status.phase`, `spec.nodeName`, `metadata.name` gibi birkaç alan çalışır.
- `--sort-by=.metadata.creationTimestamp`: Çıktıyı bir alana göre sıralar (eskiden yeniye). İfade `jsonpath` sözdizimindedir ama süslü parantez gerekmez.
- `oc get events --sort-by=.lastTimestamp | tail -5`: En yeni beş olay (M08).

**Örnek çıktı:**

```text
NAME   READY   UP-TO-DATE   AVAILABLE   AGE
web    1/1     1            1           60s
NAME                     READY   STATUS    RESTARTS   AGE
pause-7c9d8f6b5-k2m4n    1/1     Running   0          58s
web-6d8f7c9b5d-x7k2p     1/1     Running   0          60s
…
```

#### Adım 3 — `custom-columns` ve `jsonpath` ile rapor

İlk raporunuz: Pod → node → SCC → UID.

```bash
oc get pods -n "$PROJECT" -o custom-columns='POD:.metadata.name,NODE:.spec.nodeName,SCC:.metadata.annotations.openshift\.io/scc,UID:.spec.containers[0].securityContext.runAsUser' | tee ~/m10/lab-10-01/report-pods.txt
oc get pods -n "$PROJECT" -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.podIP}{"\t"}{.spec.serviceAccountName}{"\n"}{end}'
```

**Açıklama:**

- `-o custom-columns='BAŞLIK:alan,BAŞLIK:alan'`: Kendi sütunlarınızla tablo. Her alan `.` ile başlayan bir yol ifadesidir.
- `openshift\.io/scc`: Annotation anahtarındaki noktalar `\.` ile kaçırılır; yoksa `oc` onları yol ayırıcısı sanar.
- `.spec.containers[0]…`: Dizinin ilk elemanı. Bütün elemanlar için `[*]` kullanılır.
- `| tee dosya`: Çıktıyı hem ekrana hem dosyaya yazar.
- `-o jsonpath='{range .items[*]}…{end}'`: Liste üzerinde döngü. `{"\t"}` sekme, `{"\n"}` satır sonu ekler. `custom-columns` tablo için, `jsonpath` başka araçlara (betik, `awk`) veri vermek için daha uygundur.

**Örnek çıktı:**

```text
POD                     NODE   SCC             UID
pause-7c9d8f6b5-k2m4n   crc    restricted-v2   1000660000
web-6d8f7c9b5d-x7k2p    crc    restricted-v2   1000660000
pause-7c9d8f6b5-k2m4n   10.217.0.91   default
web-6d8f7c9b5d-x7k2p    10.217.0.90   default
```

Değerler örnektir; UID projenin `openshift.io/sa.scc.uid-range` aralığından gelir (M07, M09).

**Doğrulama:** `report-pods.txt` dört sütun taşıyor mu? `SCC` sütunu neden `restricted-v2` (README 5.9)?

#### Adım 4 — `oc patch` ve `oc set`: düzenleyici açmadan değiştirmek

```bash
oc patch deployment web -n "$PROJECT" --type=merge -p '{"spec":{"replicas":2}}'
oc patch deployment web -n "$PROJECT" --type=json -p '[{"op":"add","path":"/metadata/annotations/m10.course~1owner","value":"platform-team"}]'
oc set resources deployment/pause -n "$PROJECT" --requests=cpu=10m,memory=32Mi --limits=cpu=100m,memory=64Mi
oc set env deployment/web -n "$PROJECT" GREETING=merhaba
oc get deployment web -n "$PROJECT" -o jsonpath='{.spec.replicas}{"  "}{.metadata.annotations.m10\.course/owner}{"  "}{.spec.template.spec.containers[0].env}{"\n"}'
oc get deployment pause -n "$PROJECT" -o jsonpath='{.spec.template.spec.containers[0].resources}{"\n"}'
```

**Açıklama:**

- `--type=merge -p '{…}'`: JSON merge patch. Verdiğiniz parça nesneyle birleştirilir; burada yalnızca `replicas` değişir. En okunur patch türüdür. (Varsayılan `--type=strategic`'tir; listelerde `name` gibi anahtarlara göre birleştirir.)
- `--type=json -p '[{…}]'`: JSON patch (RFC 6902). Her işlem `op` (`add`, `replace`, `remove`), `path` ve `value` taşır. Yoldaki `/` karakteri `~1` ile kaçırılır: `m10.course~1owner` → `m10.course/owner` anahtarı. Bir alanı silmek veya listenin belirli elemanını değiştirmek için en kesin yoldur.
- `oc set resources`, `oc set env`: Sık yapılan değişiklikler için hazır komutlar. İkisi de Pod şablonunu değiştirdiği için yeni bir rollout başlatır (M07).
- Son iki komut değişiklikleri `jsonpath` ile okur: "değiştirdim" demek yetmez, okuyup kanıtlarsınız.

**Örnek çıktı:**

```text
deployment.apps/web patched
deployment.apps/web patched
deployment.apps/pause resource requirements updated
deployment.apps/web updated
2  platform-team  [{"name":"GREETING","value":"merhaba"}]
{"limits":{"cpu":"100m","memory":"64Mi"},"requests":{"cpu":"10m","memory":"32Mi"}}
```

> **Uyarı — `oc get -o yaml | oc apply -f -` tuzağı:** Bir nesneyi `oc get -o yaml` ile alıp düzenleyip `oc apply` ile geri vermek cazip görünür. Ama çıktıda `status`, `metadata.resourceVersion`, `uid`, `managedFields`, `creationTimestamp` gibi sunucunun yazdığı alanlar vardır. Eski `resourceVersion` ile `oc replace` çatışma (`Conflict`) hatası verir; `oc apply` ise nesnede `last-applied` kaydı yoksa uyarı verir ve sunucunun alanlarını sizin "istediğiniz durum" olarak kaydedebilir. Küçük değişiklik için `oc patch` / `oc set`, kalıcı tanım için Git'teki temiz YAML (`oc apply -f dosya.yaml`) kullanın.

#### Adım 5 — `oc extract` ve `--dry-run=client`

```bash
oc create configmap app-config -n "$PROJECT" --from-literal=LOG_LEVEL=info --from-literal=FEATURE_X=on
mkdir -p ~/m10/lab-10-01/extract
oc extract configmap/app-config -n "$PROJECT" --to="$HOME/m10/lab-10-01/extract" --confirm
ls ~/m10/lab-10-01/extract
oc create deployment draft --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --dry-run=client -o yaml | head -15
```

**Açıklama:**

- `oc extract configmap/AD --to=DİZİN`: ConfigMap'in (veya Secret'ın) her anahtarını dizinde ayrı bir dosyaya yazar. `--confirm` var olan dosyaların üzerine yazmaya izin verir. `--to=-` standart çıktıya yazar. Secret'larda dikkatli olun: içerik açık metin olarak diske yazılır.
- `--dry-run=client -o yaml`: Nesneyi oluşturmaz, YAML'ını üretir. Temiz bir başlangıç manifest'i almanın en kısa yoludur (`managedFields` yok).

**Örnek çıktı:**

```text
configmap/app-config created
/home/<KULLANICI>/m10/lab-10-01/extract/FEATURE_X
/home/<KULLANICI>/m10/lab-10-01/extract/LOG_LEVEL
FEATURE_X
LOG_LEVEL
apiVersion: apps/v1
kind: Deployment
metadata:
  labels:
    app: draft
  name: draft
spec:
  replicas: 1
…
```

`ENV-00`'da Bölüm A burada biter; Temizlik bölümündeki Sandbox komutlarına geçin.

### Bölüm B — Cluster çapında rapor ve kimliğe bürünme (cluster-admin)

#### Adım 6 — `kubeadmin`'e geçin, context'leri tanıyın

```bash
oc login -u kubeadmin https://api.crc.testing:6443
oc whoami
oc config get-contexts
oc whoami --show-context
```

**Açıklama:**

- `oc login -u kubeadmin`: Parolayı ekran paylaşımı **kapalıyken** `crc console --credentials` ile görün ve sorulduğunda yazın. Parolayı hiçbir dosyaya, nota, ekran görüntüsüne koymayın.
- `oc whoami`: OpenShift Local'da `kubeadmin` bir HTPasswd kullanıcısıdır ve ona `kubeadmin` adlı bir `ClusterRoleBinding` ile `cluster-admin` verilmiştir (`crc-org/snc` kurulum betiği). Bu yüzden çıktı `kubeadmin` olur. Gerçek bir kurulumda `kubeadmin` geçici bir kullanıcıdır ve `oc whoami` çıktısı `kube:admin`'dir (README 5.3).
- `oc config get-contexts`: kubeconfig'teki context'ler; `*` etkin olanı gösterir. Her `oc login` bir context ekler. M06'da OpenShift Local'ın oluşturduğu `crc-admin` ve `crc-developer` context'lerini gördünüz; `oc config use-context crc-developer` ile parola sormadan kullanıcı değiştirebilirsiniz (token geçerliyse).

**Örnek çıktı:**

```text
Login successful.
…
kubeadmin
CURRENT   NAME                                         CLUSTER                  AUTHINFO                           NAMESPACE
          crc-admin                                    api-crc-testing:6443     kubeadmin/api-crc-testing:6443     default
          crc-developer                                api-crc-testing:6443     developer/api-crc-testing:6443
*         m10-oc/api-crc-testing:6443/kubeadmin        api-crc-testing:6443     kubeadmin/api-crc-testing:6443     m10-oc
default/api-crc-testing:6443/kubeadmin
```

Context adları ve sayısı örnektir (**doğrulanmalı**).

#### Adım 7 — Üç yönetici raporu

```bash
oc get pods -A -o custom-columns='NS:.metadata.namespace,POD:.metadata.name,NODE:.spec.nodeName,SCC:.metadata.annotations.openshift\.io/scc' --sort-by=.metadata.namespace > ~/m10/lab-10-01/report-scc.txt
awk 'NR>1 {print $4}' ~/m10/lab-10-01/report-scc.txt | sort | uniq -c | sort -rn
oc get projects -o custom-columns='PROJECT:.metadata.name,REQUESTER:.metadata.annotations.openshift\.io/requester,CREATED:.metadata.creationTimestamp' | grep -v '^openshift' | tee ~/m10/lab-10-01/report-projects.txt
oc get co -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.versions[?(@.name=="operator")].version}{"\n"}{end}' | tee ~/m10/lab-10-01/report-co.txt
```

**Açıklama:**

- `-A` (`--all-namespaces`): Bütün namespace'ler. Cluster-admin ister.
- `awk 'NR>1 {print $4}' … | sort | uniq -c | sort -rn`: Başlık satırını atlar, dördüncü sütunu (SCC) sayar. Hangi SCC'nin kaç Pod'da kullanıldığını gösterir; `privileged` ve `hostnetwork` satırları platform Pod'larıdır.
- `openshift.io/requester`: Projeyi `oc new-project` ile isteyen kullanıcı. `oc create namespace` ile açılan namespace'lerde bu annotation yoktur (LAB-10-06).
- `grep -v '^openshift'`: Platform projelerini gizler.
- `{.status.versions[?(@.name=="operator")].version}`: `jsonpath` süzgeci; `versions` listesinde `name` alanı `operator` olan elemanın `version`'ını alır.

**Örnek çıktı (kısaltılmış):**

```text
     38 restricted-v2
     21 privileged
      9 hostnetwork-v2
      4 hostmount-anyuid
      2 anyuid
PROJECT   REQUESTER   CREATED
default   <none>      2026-11-13T09:12:44Z
m10-oc    developer   2026-12-10T10:02:11Z
authentication          5.0.0
console                 5.0.0
…
```

Sayılar örnektir; sizin cluster'ınızdaki dağılım farklı olacaktır. SCC adları 4.22 ve 5.0'ın varsayılan SCC listesindendir (kaynaktan doğrulandı; README 5.9).

**Doğrulama:** Üç rapor dosyası da dolu mu? `report-projects.txt`'te `m10-oc` projesinin `REQUESTER` sütunu kim?

#### Adım 8 — Başkasının gözünden: `--as` ve `--as-group`

```bash
oc get nodes --as=developer
oc auth can-i list nodes --as=developer
oc auth can-i --list -n "$PROJECT" --as=developer | head -15
oc auth can-i create projectrequests --as=developer
oc auth can-i create projectrequests --as=developer --as-group=system:authenticated:oauth
```

**Açıklama:**

- `--as=developer`: İstek `developer` **adına** yapılır (kimliğe bürünme, impersonation). Bunu yapabilmek için çağıranın `impersonate` yetkisi olmalıdır; `cluster-admin`'de vardır. `developer`'ın parolasını bilmeniz gerekmez.
- `oc get nodes --as=developer`: Node'lar cluster kapsamlıdır; `developer`'ın onları listeleme yetkisi yoktur → `403 Forbidden`.
- `oc auth can-i --list -n PROJE`: Kullanıcının bu projede yapabildiği her şeyin listesi (kaynak × fiil).
- Son iki satırın farkı önemli: Kubernetes, bürünülen kullanıcıya yalnızca `system:authenticated` grubunu kendiliğinden ekler (`k8s.io/apiserver` kaynak kodu, `release-1.35`). Proje açma yetkisi (`self-provisioner`) ise varsayılan olarak `system:authenticated:oauth` grubuna bağlıdır (README 5.13). `--as-group` vermediğinizde gerçek girişte olacak sonucu görmeyebilirsiniz.

**Örnek çıktı:**

```text
Error from server (Forbidden): nodes is forbidden: User "developer" cannot list resource "nodes" in API group "" at the cluster scope
no
Resources                                       Non-Resource URLs   Resource Names   Verbs
*.*                                             []                  []               [*]
…
no
yes
```

`--list` çıktısının ilk satırı örnektir (`developer` bu projenin `admin`'idir, satırlar çok uzundur). Dördüncü satırın `no` olması beklenir: bürünmede API sunucusu yalnızca `system:authenticated` grubunu ekler; `developer`'ın OpenShift `Group` üyelikleri ve `system:authenticated:oauth` grubu kendiliğinden gelmez. Bu davranış kaynaktan doğrulanmıştır (`impersonation.go`, `release-1.35`); prova kanıtı değildir, kendi çıktınızı `field-notes.md`'ye yazın.

> **Uyarı — `--as` yetkilendirmeyi sınar, kimlik doğrulamayı sınamaz.** `--as` ile "bu kullanıcı bunu yapabilir mi" sorusunu yanıtlarsınız; kullanıcının giriş yapıp yapamadığını, hangi gruplarla geldiğini sınamazsınız. Bu modülün her labında en az bir doğrulama gerçek `oc login` ile yapılır (LAB-10-02'den itibaren).

#### Adım 9 — `system:admin`'e bürünme

```bash
oc get nodes --as=system:admin -o name
oc get nodes --context=crc-developer --as=system:admin 2>&1 | head -2
oc get clusterrole sudoer -o jsonpath='{.rules}{"\n"}'
```

**Açıklama:**

- `--as=system:admin`: Cluster-admin'in sertifikayla tanımlanan süper kullanıcıya bürünmesi. Belge, sıradan bir kullanıcıya bu bürünme iznini vermek için `sudoer` ClusterRole'ünü önerir: `oc create clusterrolebinding <ad> --clusterrole=sudoer --user=<kullanıcı>` (`impersonation-system-admin-user.adoc`, 4.22 = 5.0). Böylece kullanıcı her gün kendi kimliğiyle çalışır, yalnızca gerektiğinde `--as=system:admin` ile yetki yükseltir ve bu her istek denetim günlüğünde iz bırakır (Linux'taki `sudo` gibi).
- `--context=crc-developer`: Komutu bir kez `developer` context'iyle çalıştırır. `developer`'da `sudoer` yok → `cannot impersonate`. (Token süresi dolmuşsa `Unauthorized` görürsünüz; o zaman bu satırı atlayın.)
- Bu labda `sudoer` **vermezsiniz**; yalnızca rolün kuralına bakarsınız.

**Örnek çıktı:**

```text
node/crc
Error from server (Forbidden): users "system:admin" is forbidden: User "developer" cannot impersonate resource "users" in API group "" at the cluster scope
[{"apiGroups":[""],"resourceNames":["system:admin"],"resources":["systemusers","users"],"verbs":["impersonate"]}, …]
```

`sudoer` kural metni örnektir (**doğrulanmalı**).

> **İpucu — Tamamlama:** `source <(oc completion bash)` komutu o kabuk oturumu için sekme tamamlamayı açar; kalıcı yapmak için satırı `~/.bashrc` sonuna ekleyin. `oc get pod/<Tab>` gibi kaynak adlarını da tamamlar.

## Sonuç Doğrulaması

```bash
wc -l ~/m10/lab-10-01/report-*.txt
head -2 ~/m10/lab-10-01/report-pods.txt
```

- [ ] `report-pods.txt`, `report-scc.txt`, `report-projects.txt`, `report-co.txt` dolu (`ENV-00`'da yalnızca ilki).
- [ ] Adım 4'teki üç değişiklik (`replicas`, annotation, `env`) `jsonpath` ile okundu.
- [ ] `--as=developer` ile alınmış bir `403` iletisi ve `--as-group` olan/olmayan iki `can-i` sonucu not edildi.
- [ ] Raporlarda token, parola, kubeconfig içeriği yok.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `SCC` sütunu `<none>` | Annotation anahtarındaki noktalar kaçırılmadı | `openshift\.io/scc` yazın; tek tırnak içinde kalsın |
| `error: error parsing jsonpath …` | Kabuk `{`, `"` veya `$` karakterlerini yorumladı | İfadenin tamamını tek tırnak içine alın |
| `field label not supported` | `--field-selector` o alanı desteklemiyor | Etiket seçici (`-l`) veya `jsonpath` süzgeci kullanın |
| JSON patch `doesn't exist` hatası | `add` işlemi var olmayan bir üst yola (`/metadata/annotations` yok) yazıyor | Önce merge patch ile annotation ekleyin veya yolun var olduğunu kontrol edin |
| `--as` ile `cannot impersonate` | Komutu `developer` ile çalıştırdınız | `oc whoami` → `kubeadmin` olmalı |
| `-A` ile `Forbidden` | Sandbox'ta veya `developer` ile çalıştırıldı | Bölüm B cluster-admin ister |
| `oc get co` boş veya eksik | Capability kapalı veya OpenShift Local override'ı (M09 LAB-09-03) | Arıza değildir |

## Temizlik

**`ENV-01`:**

```bash
oc delete project m10-oc
oc get project m10-oc 2>&1 | grep -E 'NotFound|not found|Terminating' || echo "project still exists"
rm -rf ~/m10/lab-10-01/extract
```

**Açıklama:** Proje ve içindeki her şey (iki Deployment, ConfigMap) silinir. `extract` dizini ConfigMap içeriğini taşıyordu. Rapor dosyaları kalır; Secret içeriği taşımazlar. Bu lab cluster kapsamlı hiçbir nesne oluşturmadı.

**`ENV-00` Sandbox:**

```bash
oc delete deployment web pause -n "$PROJECT"
oc delete configmap app-config -n "$PROJECT"
oc get deployment,configmap -n "$PROJECT"
```

## Challenge

1. **Tek satırda "kim nerede ne kadar istiyor":** Bütün namespace'lerdeki Pod'lar için namespace, Pod, container sayısı ve ilk container'ın CPU isteğini gösteren bir `custom-columns` raporu yazın ve CPU isteği olmayan Pod'ları bulun.
2. **JSON patch ile silmek:** Adım 4'te eklediğiniz `m10.course/owner` annotation'ını JSON patch `remove` işlemiyle kaldırın.
3. **Etiketsiz rapor:** `oc get co` çıktısından yalnızca `AVAILABLE` sütunu `True` olmayan satırları yazan bir `jsonpath` ifadesi yazın (`?(@.type=="Available")` süzgeci).

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Bölüm A ~17 dk, Bölüm B ~15 dk. Zaman daralırsa Adım 5 (`oc extract`) ve Adım 6'daki context incelemesi kısaltılır.
- **Demo D1 ile başlayın:** `oc get pods -A -o custom-columns` + `oc get nodes --as=developer` (demo-script D1). Öğrenciler Adım 3 ve 7'yi daha hızlı yapar.
- **Vurgulanacak noktalar:** (1) Çıktıyı biçimlendirmek ve başkasının gözünden bakmak yöneticinin iki temel aracıdır. (2) Değişiklik "yaptım" değil "okudum" ile kanıtlanır. (3) `--as` grup üyeliğini kendiliğinden getirmez; `--as-group` verilir. (4) OpenShift Local'da `kubeadmin` bir HTPasswd kullanıcısıdır; gerçek cluster'da `kube:admin`.
- **Takılma noktaları:** Tek/çift tırnak; annotation anahtarında `\.`; JSON patch'te `~1`. Hata tablosunu tahtaya yazın.
- **Güvenlik:** `kubeadmin` parolası ekrana gelmez; `oc config view --raw` paylaşılan ekranda çalıştırılmaz.
- **Sınıf ortamı:** Bölüm A paylaşımlı cluster'da öğrencinin kendi projesinde yapılabilir. Bölüm B cluster-admin ister; paylaşımlı sınıfta eğitmen demosudur.
- Model yanıtlar: `instructor/challenge-solutions.md` bölüm 1.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Ortam | — (hedef: `ENV-01 (GCP VM)` 5.0.0 ve 4.22.14; Bölüm A için `ENV-00`) |
| Kanıt | — (`evidence/LAB-10-01/` henüz yok) |
| Statik kontrol | Komut sözdizimi `oc` `release-4.22` kaynak kodu ve kubectl başvurusuyla karşılaştırıldı; çalıştırılmadı |
| Gözlenmeli | SCC dağılımı (sayılar); context adları; `sudoer` kural metni. Kaynaktan kapatıldı (2026-12-10, prova kanıtı değil): `--as` yalnızca `system:authenticated` ekler, OpenShift `Group` üyelikleri ve `system:authenticated:oauth` için `--as-group` gerekir (`impersonation.go`); varsayılan SCC adları (cluster-kube-apiserver-operator `scc-manifests`) |

## Kaynaklar

- Kimliğe bürünme gruplarının eklenmesi: `kubernetes/kubernetes` `release-1.35` → `staging/src/k8s.io/apiserver/pkg/endpoints/filters/impersonation/impersonation.go` — 2026-12-10
- `system:admin`'e bürünme (`sudoer`): `openshift-docs` `enterprise-4.22` → `modules/impersonation-system-admin-user.adoc` (5.0 aynı içerik) — 2026-12-10
- `oc extract`, `oc set data` örnekleri: `openshift/oc` `release-4.22` → `pkg/cli/extract/extract.go`, `pkg/cli/set/data.go` — 2026-12-10
- OpenShift Local'da `kubeadmin` kullanıcısı: `crc-org/snc` `release-5.0` ve `release-4.22` → `snc.sh` (HTPasswd + `ClusterRoleBinding kubeadmin`) — 2026-12-10
- kubectl JSONPath başvurusu: <https://kubernetes.io/docs/reference/kubectl/jsonpath/> — 2026-12-10
