# M09 — Demo Senaryosu

Bu dosya M09'daki beş eğitmen demosunun adım adım senaryosudur: çalıştırılacak komut, ekranda gösterilecek şey ve o sırada söylenecek söz. D1 S1'de, D2 S3'te, D3 S4'te (LAB-09-02'den önce), D4 S6'da (LAB-09-03'ten önce), D5 S7'de (LAB-09-04'ten önce) yapılır.

| | |
|---|---|
| **Süre** | D1 ~5 dk · D2 ~5 dk · D3 ~8 dk · D4 ~6 dk · D5 ~6 dk |
| **Ortam** | Eğitmenin `crc-host` VM'i (`ENV-01`), OpenShift Local 2.65.0 / OpenShift 5.0.0 (veya 2.64.0 / 4.22.14) çalışıyor ve kararlı |
| **Yetki** | OpenShift Local'da `kubeadmin`. D3 bir demo projesi oluşturur ve sonunda siler; D4 platformun bir Pod'unu siler (**yalnızca eğitmenin instance'ında**, önceden prova edilmiş). Diğer demolar salt okunurdur |
| **Durum** | DOCUMENTED (prova edilmedi; bütün çıktılar örnektir) |

---

## Demodan önce (ders başlamadan)

- [ ] VM'i ve `crc start`'ı **en az 20 dk önce** başlatın (ENV-01 H.1). `crc status` → iki satırda `Running`.
- [ ] `kubeadmin` olarak giriş yapın (parolayı ekran paylaşımı **kapalıyken** `crc console --credentials` ile alın):

```bash
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
oc whoami
```

- [ ] Cluster kararlı mı? Bütün satırlar `True False False` olmalı:

```bash
oc get co --no-headers | awk '$3!="True" || $4!="False" || $5!="False"' || true
```

  **Açıklama:** `awk` yalnızca `AVAILABLE` sütunu `True` olmayan, `PROGRESSING` veya `DEGRADED` sütunu `False` olmayan satırları yazar. Çıktı boşsa cluster kararlıdır. Boş değilse 5–10 dk bekleyin; D4'ü kararsız bir cluster'da **yapmayın**.

- [ ] `oc debug` araç image'ını önceden çekin (D5 ve LAB-09-04'te bekleme olmasın):

```bash
NODE=$(oc get nodes -o jsonpath='{.items[0].metadata.name}')
oc debug node/"$NODE" -- chroot /host true
oc get ns -o name | grep openshift-debug || echo "no debug namespaces"
```

- [ ] D2 için 3 üyeli etcd kayıtlı çıktısı ve D4 için prova kaydı açık bir sekmede hazır.
- [ ] Ekran paylaşımı için yeni, temiz bir terminal açın; yazı boyutunu büyütün. Paylaşılan terminalde `crc console --credentials`, `oc whoami -t`, `cat ~/.kube/config`, `-v=8` veya `-v=9` **çalıştırmayın**.

---

## D1 — Cluster'ın nabzı (S1, ~5 dk)

**Amaç:** Dört komutla sağlık özeti; modülün geri kalanında her şeyin bu dört çıktının "arkasını" açacağını göstermek.

```bash
oc get clusterversion
oc get co
oc get nodes -o wide
oc get --raw='/readyz?verbose' | tail -5
```

| Komut | Ekranda gösterin | Söyleyin |
|---|---|---|
| `oc get clusterversion` | `VERSION`, `AVAILABLE`, `PROGRESSING` | "Cluster'ın tek bir sürümü var. Bu sürümü bir Operator, CVO, gerçekleştiriyor. 2. gün onu açacağız." |
| `oc get co` | Satır sayısı; üç sütun `True False False` | "Her satır platformun bir parçasını yöneten bir Operator. Bugün sadece okuyacağız: hepsi yeşil mi?" |
| `oc get nodes -o wide` | `ROLES`, `VERSION`, `OS-IMAGE`, `CONTAINER-RUNTIME` | "Tek node; hem control plane hem worker. Kubernetes sürümü, RHCOS sürümü, CRI-O sürümü: 4.22 ile 5.0'ın farkı tam da bu sütunlarda." |
| `/readyz?verbose` | `[+]etcd ok` gibi satırlar ve son satır `readyz check passed` | "API sunucusu kendi bağımlılıklarını tek tek denetliyor. Yük dengeleyiciler tam bu uç noktaya bakar." |

**Örnek çıktı (`/readyz?verbose` sonu):**

```text
[+]poststarthook/apiservice-openapiv3-controller ok
[+]shutdown ok
readyz check passed
```

**Sınıfa soru:** "Bu dört komuttan hangisi API sunucusu çalışmıyorsa yine de bir şey söyler?" (Hiçbiri: dördü de API'ye gider. API yoksa `crc status` ve host tarafına bakılır — M16.)

---

## D2 — etcd'ye bakış (S3, ~5 dk)

**Amaç:** Üye sayısı, lider ve Raft alanlarını göstermek; tek üye ile üç üyeyi karşılaştırmak.

```bash
ETCD_POD=$(oc get pods -n openshift-etcd -l k8s-app=etcd -o jsonpath='{.items[0].metadata.name}')
oc rsh -n openshift-etcd -c etcdctl "$ETCD_POD" etcdctl member list -w table
oc rsh -n openshift-etcd -c etcdctl "$ETCD_POD" etcdctl endpoint status --cluster -w table
```

**Açıklama (sınıfa okuyun):** `oc rsh -c etcdctl`: etcd Pod'undaki `etcdctl` container'ında komut çalıştırır; sertifika ayarları o container'da hazırdır. Yalnızca okuma alt komutları kullanılır.

| Ekranda | Söyleyin |
|---|---|
| `member list`: tek satır | "OpenShift Local'da etcd tek üyelidir: tolerans sıfır. Üretimde üç." |
| `endpoint status`: `IS LEADER true` | "Tek üye kendi kendinin lideri. Üç üyede yalnızca biri `true` olur." |
| `RAFT TERM`, `RAFT INDEX` | "Term: kaçıncı seçim dönemi. Index: kaçıncı kayıt. Üç üyede index'ler aynıysa herkes aynı noktada." |
| `QUOTA` (`8.6 GB`) | "Veritabanının üst sınırı: 8 GiB, `etcdctl` ondalık birimle yazar. 5.0'da 16 GiB'a kadar artırılabilir, 4.22'de artırma Teknoloji Önizlemesi (README 5.14)." |

Ardından kayıtlı 3 üyeli çıktıyı gösterin ve **"Bu bir örnek çıktıdır; çok node'lu ortam (ENV-07/08) kurulduğunda gerçek kanıtla değişecek"** deyin.

**Örnek çıktı (3 üyeli cluster — temsilîdir, LAB-09-01 Adım 5 ile aynı; etcd 3.6 `etcdctl` tablo biçimi, 16 sütun; gerçek bir çalıştırmadan alınmamıştır):**

```text
+-----------------------------+----+---------+-----------------+---------+--------+-----------------------+--------+-----------+------------+-----------+------------+--------------------+--------+--------------------------+-------------------+
|           ENDPOINT          | ID | VERSION | STORAGE VERSION | DB SIZE | IN USE | PERCENTAGE NOT IN USE | QUOTA  | IS LEADER | IS LEARNER | RAFT TERM | RAFT INDEX | RAFT APPLIED INDEX | ERRORS | DOWNGRADE TARGET VERSION | DOWNGRADE ENABLED |
+-----------------------------+----+---------+-----------------+---------+--------+-----------------------+--------+-----------+------------+-----------+------------+--------------------+--------+--------------------------+-------------------+
| https://192.168.100.11:2379 |  … |   3.6.… |           3.6.… |    … MB |   … MB |                    …% | 8.6 GB |     false |      false |         4 |     285412 |             285412 |        |                          |             false |
| https://192.168.100.12:2379 |  … |   3.6.… |           3.6.… |    … MB |   … MB |                    …% | 8.6 GB |      true |      false |         4 |     285412 |             285412 |        |                          |             false |
| https://192.168.100.13:2379 |  … |   3.6.… |           3.6.… |    … MB |   … MB |                    …% | 8.6 GB |     false |      false |         4 |     285412 |             285412 |        |                          |             false |
+-----------------------------+----+---------+-----------------+---------+--------+-----------------------+--------+-----------+------------+-----------+------------+--------------------+--------+--------------------------+-------------------+
```

**Sınıfa soru:** "Bir üye giderse? İki üye giderse?" Tahtaya quorum tablosunu yazdırın: 1/2/3/4/5 üye → çoğunluk 1/2/2/3/3 → tolerans 0/0/1/1/2.

> **Uyarı:** `etcdctl put`, `del`, `defrag`, `snapshot restore` demo kapsamı dışındadır. Ekranda yazmayın; öğrenciler kopyalar.

---

## D3 — İsteği izlemek (S4, ~8 dk)

**Amaç:** Tek bir `oc create` komutunun API'de bir POST, ardından bir event zinciri ürettiğini canlı göstermek.

**Hazırlık (terminal 1):**

```bash
oc new-project m09-demo
oc get events -n m09-demo -w
```

**Terminal 2:**

```bash
oc create deployment demo --image=registry.access.redhat.com/ubi10/httpd-24:10.3 --port=8080 -n m09-demo -v=6 2>&1 | grep -E 'POST|deployment'
```

**Açıklama:** `-v=6` istemcinin yaptığı HTTP çağrılarını (yöntem, URL, yanıt kodu, süre) yazar; başlıkları ve gövdeyi yazmaz, bu yüzden token görünmez. `grep` yalnızca ilgili satırları süzer.

| Ekranda | Söyleyin |
|---|---|
| Terminal 2: `round_trippers.go:632] "Response" verb="POST" url="https://api.crc.testing:6443/apis/apps/v1/namespaces/m09-demo/deployments?fieldManager=kubectl-create&fieldValidation=Ignore" status="201 Created" milliseconds=…` (5.0.0'daki biçim; LAB-09-02 provası) | "İstemcinin işi burada bitti: bir kayıt yazıldı. Gerisini cluster'ın içindeki bileşenler yapacak." |
| Terminal 1: `ScalingReplicaSet` → `SuccessfulCreate` → `Scheduled` → `AddedInterface` (multus) → `Pulling`/`Pulled` → `Created` → `Started`. Image önbellekteyse `Pulling` yoktur, `Pulled` "already present on machine" der (LAB-09-02 provası) | Her satırda kaynağı söyleyin: Deployment controller → ReplicaSet controller → scheduler → kubelet. "Bu sıra, sıra şemasındaki duraklar." |

Ardından terminal 1'i `Ctrl+C` ile durdurun ve Pod YAML'ında üç alanı gösterin:

```bash
POD=$(oc get pods -n m09-demo -l app=demo -o jsonpath='{.items[0].metadata.name}')
oc get pod "$POD" -n m09-demo -o jsonpath='{.spec.nodeName}{"\n"}{.metadata.annotations.openshift\.io/scc}{"\n"}{.spec.containers[0].securityContext.runAsUser}{"\n"}'
oc get pod "$POD" -n m09-demo -o yaml --show-managed-fields | grep -E 'manager:' | sort -u
```

| Alan | Söyleyin |
|---|---|
| `nodeName` | "Bunu scheduler yazdı; biz yazmadık." |
| `openshift.io/scc` → `restricted-v2` | "Bunu admission yazdı: Pod'a hangi güvenlik bağlamının uygulandığı." |
| `runAsUser` | "Bu UID'yi de admission seçti, projenin UID aralığından." |
| `manager:` satırları | "Bu nesneye kimlerin dokunduğu: `kube-controller-manager`, `kubelet` … Biz Pod'a hiç dokunmadık." |

**Temizlik (demo sonunda):**

```bash
oc delete project m09-demo
```

---

## D4 — Uzlaştırma canlı (S6, ~6 dk; yalnızca eğitmenin instance'ı)

**Amaç:** Bir Operator'ın yönettiği iş yükünde elle yapılan değişikliğin geri alındığını göstermek.

> **Uyarı:** Bu demo platformun bir Pod'unu siler. Yalnızca eğitmenin kendi instance'ında, aynı gün prova edilmiş ve kararlı (`oc get co` hepsi `True False False`) bir cluster'da yapılır. Öğrencilere **yaptırılmaz**. Statik Pod (ör. `kube-apiserver-…`) silme **çalıştırılmaz**, yalnızca sorulur.

**Terminal 1:**

```bash
oc get pods -n openshift-console -l app=console -w
```

**Terminal 2:**

```bash
CPOD=$(oc get pods -n openshift-console -l app=console -o jsonpath='{.items[0].metadata.name}')
oc delete pod "$CPOD" -n openshift-console
oc get co console
```

**Açıklama:** `app=console` etiketi console Operator'ının Deployment şablonundandır (`console-operator` kaynak kodu; LAB-09-04 Adım 3 ile aynı). Silme yalnızca bir Pod'u kaldırır; Deployment ve ReplicaSet yerinde kalır.

| Ekranda | Söyleyin |
|---|---|
| Terminal 1: eski Pod `Terminating`, yeni bir Pod `ContainerCreating` → `Running` | "Pod'u geri getiren Operator değil, ReplicaSet controller: istenen 1, gerçek 0." |
| `oc get co console` | "Operator, Deployment'ın sağlıklı olup olmadığına bakıyor. Kısa bir an `Progressing` veya `Available=False` görebiliriz; birkaç saniyede kararlı hale gelir." (Provada gözlediğinizi söyleyin.) |

**Sınıfa soru:** "Deployment'ın kopya (replica) sayısını elle değiştirseydik ne olurdu?" (Console Operator kendi istediği değere geri yazar: ikinci katman uzlaştırma.) "`kube-apiserver-crc` Pod'unu `oc delete` ile silseydik?" (Beklenen yanıt: yalnızca API'deki ayna kayıt silinir; kubelet onu hemen yeniden oluşturur, API sunucusu çalışmaya devam eder, kesinti olmaz. Statik Pod'u gerçekten durduran tek şey `/etc/kubernetes/manifests/` altındaki dosyanın değişmesidir; README 5.3. Ders: Console Pod'unu ReplicaSet geri getirdi, ayna Pod'u kubelet geri getirir; ikisi farklı mekanizmadır. **Yine de çalıştırmayın**: platform nesnelerine gereksiz dokunulmaz.)

**Bozulursa yedek:** Yeni Pod 2 dakikada `Running` olmazsa kayıtlı prova çıktısını gösterin ve demoyu bırakın; ders sonunda `oc get co console` ve `oc get pods -n openshift-console` ile durumu kontrol edin.

---

## D5 — Node'a güvenli giriş (S7, ~6 dk)

**Amaç:** Node'a SSH olmadan, denetlenebilir yoldan girmek; kubelet ve CRI-O'nun servis, container'ların CRI-O nesnesi olduğunu göstermek.

```bash
NODE=$(oc get nodes -o jsonpath='{.items[0].metadata.name}')
oc debug node/"$NODE"
```

Etkileşimli kabuk açılınca (`sh-5.x#`):

```bash
chroot /host
crictl pods | head -5
systemctl status kubelet crio --no-pager | head -20
rpm-ostree status
exit
exit
```

**Açıklama:** `oc debug node` node'da ayrıcalıklı geçici bir Pod başlatır ve node'un kök dosya sistemini `/host` altına bağlar. `chroot /host` ile node'un kendi araçlarını (`crictl`, `systemctl`, `rpm-ostree`) kullanırsınız. İlk `exit` `chroot`'tan, ikincisi debug Pod'undan çıkar; çıkınca Pod ve (açıldıysa) geçici namespace silinir.

| Ekranda | Söyleyin |
|---|---|
| `Temporary namespace openshift-debug-… is created for debugging node...` (etkin projede Pod Security `enforce=privileged` etiketi yoksa) | "`oc` debug Pod'u için geçici bir namespace açtı; çıkışta onu da silecek." |
| ``To use host binaries, run `chroot /host`. Instead, if you need to access host namespaces, run `nsenter -a -t 1`.`` | "Bu satırı okuyun: `chroot` yazmadan `crictl` bulunmaz. `oc` bu satırı komutla çalıştırdığımızda da yazar." |
| `crictl pods` | "Bu satırlar Pod sandbox'ları: ağ ve namespace kabuğu. Container'lar `crictl ps`'te." |
| `systemctl status kubelet crio` | "İkisi de systemd servisi. kubelet Pod değil." |
| `rpm-ostree status` | "İşletim sistemi bir paket listesi değil, tek parça bir görüntü. Node'a `dnf install` yapmıyoruz; değişiklik MachineConfig ile gelir." |
| Çıkıştaki `Removing debug pod ...` ve (varsa) `Temporary namespace … was removed.` | "Arkada iz kalmadı; bu erişim API'den geçtiği için denetim günlüğünde de kaydı var." |

> **Not:** 5.0'da (RHCOS 10) teşhis için ek araçlar gerektiğinde `toolbox` yerine Toolbx kullanılır (README 5.11). Demoda çalıştırmayın: image çekimi uzun sürer.

**Sınıfa soru:** "Node'a bir teşhis aracı lazım. Ne yaparsınız?" (Toolbx/`oc debug` image'ı; kalıcı değişiklik gerekiyorsa MachineConfig. Doğrudan paket kurulumu yok.)

---

## Demo sonrası kontrol

```bash
oc get projects -o name | grep m09-demo || echo "demo project gone"
oc get ns -o name | grep openshift-debug || echo "no debug namespaces"
oc get co console
oc get pods -n openshift-console -l app=console
```

Beklenen: demo projesi yok, debug namespace'i yok, `console` ClusterOperator'ı `True False False`, Console Pod'u `Running`.
