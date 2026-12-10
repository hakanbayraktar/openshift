# LAB-10-05 — ResourceQuota, LimitRange ve ClusterResourceQuota

Bu labda iki projeye kaynak kotası (`ResourceQuota`) ve container sınırları (`LimitRange`) koyarsınız, ikisini birlikte kapsayan bir ekip kotası (`ClusterResourceQuota`) tanımlarsınız ve her sınırın **hangi belirtiyle** ortaya çıktığını tek tek görürsünüz: istek yazmayan Pod'un reddi, LimitRange varsayılanının eklenmesi, üst sınırı aşan Pod'un reddi, kota dolunca Deployment'ın yeni Pod'unun sessizce oluşmaması ve iki projenin toplamının ekip kotasına takılması.

| | |
|---|---|
| **Modül** | M10 — OpenShift Yönetimi (Blok A) |
| **Seviye** | Seviye 2 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | `ENV-01 (GCP VM)` (deneysel — desteklenmiyor) · `ENV-01 (yerel)` · `ENV-00` yalnızca okuma (Adım 1'in Sandbox kısmı) |
| **Gerekli yetki** | **cluster-admin** (`kubeadmin`): kota, LimitRange ve `ClusterResourceQuota` oluşturmak (proje `admin`'i kotayı değiştiremez). Denemeler geliştirici kimliğiyle (`--as=ayse --as-group=team-a-dev`) |
| **Öğrenci başına ortam** | Kendi OpenShift Local instance'ı |
| **Doğrulama durumu** | DOCUMENTED |

> **Not — Prova durumu:** Bu lab kursun GCP VM'inde (OpenShift Local 5.0.0, `crc-host`, 2026-12-10) prova edildi. "Gerçek çıktı" blokları ve terminal görüntüleri bu provadan alındı. Provada yönetici adımları `oc login -u kubeadmin` yerine `crc-admin` context'inin ayrı bir kubeconfig kopyasıyla çalıştırıldı; `ayse` adına denemeler yazıldığı gibi `$AS` ile yapıldı. Sayılar OpenShift Local'ın kaynağına göre bilerek küçük tutuldu.

## Amaç

Bu lab sonunda:

- `ResourceQuota` ve `LimitRange` **yapılandırabilecek**, ikisinin birlikte nasıl çalıştığını **açıklayabileceksiniz** (H7).
- Kota nedeniyle oluşmayan bir Pod'u doğrudan ret ve ReplicaSet event'i olarak iki belirtisinden **teşhis edebileceksiniz** (H7).
- Birden çok projeyi kapsayan bir `ClusterResourceQuota` **oluşturabilecek** ve proje içinden `AppliedClusterResourceQuota` ile **okuyabileceksiniz** (H7).

## Seviye & Süre

- **Seviye:** Seviye 2 · **Tür:** rehberli
- **Dağılım:** Okuma ~4 dk · Kota tek başına ~6 dk · LimitRange ~8 dk · Kota dolumu ~7 dk · Ekip kotası ~8 dk · `describe` ve yorum ~2 dk

## Ön Koşullar

- [ ] Ders notunun 5.11 (ResourceQuota, LimitRange) ve 5.12 (ClusterResourceQuota) bölümleri okundu.
- [ ] M08'deki istek/sınır (requests/limits) ve kota aşımı iletisi hatırlanıyor.
- [ ] LAB-10-02 tamamlandı: `ayse` kullanıcısı ve `team-a-dev` grubu var.

**Ön kontrol:**

```bash
eval $(crc oc-env)
oc login -u kubeadmin https://api.crc.testing:6443
FILES=~/openshift/modules/M10-openshift-administration/labs/files/lab-10-05
ls "$FILES"
AS="--as=ayse --as-group=team-a-dev"
mkdir -p ~/m10/lab-10-05
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
clusterquota-team-a.yaml
limitrange.yaml
pause-deploy.yaml
quota-limits.yaml
```

![LAB-10-05 Ön kontrol: lab dosyaları](images/LAB-10-05-adim-0.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — Dört YAML dosyası: proje kotası, LimitRange, deneme Deployment'ı ve ekip kotası. Biri eksikse repo kopyanızı güncelleyin.

**Açıklama:** `AS` değişkeni denemeleri geliştirici `ayse` adına yapmak içindir: kotayı ve sınırları yönetici koyar, geliştirici onlara takılır. `kubeadmin` ile doğrudan Pod oluşturmak SCC seçimini değiştirir (LAB-10-04); bu yüzden Pod denemeleri `ayse` adına yapılır.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| `ENV-01 (GCP VM)` — 5.0.0 veya 4.22.14 | DOCUMENTED | Deneysel — desteklenmiyor |
| `ENV-01 (yerel)` | DOCUMENTED | Aynı |
| `ENV-00` Developer Sandbox | DOCUMENTED (yalnızca Adım 1 Sandbox kısmı) | Sandbox projenizdeki hazır kotayı ve `LimitRange`'i okuyup yorumlarsınız; oluşturamaz/değiştiremezsiniz |

## Senaryo

Ekip A'nın iki projesi var: `m10-quota-a` (uygulama) ve `m10-quota-b` (yardımcı servisler). Platform ekibinin kuralları: her proje en fazla 6 Pod ve 1 CPU istek kullanabilir; her container'ın makul varsayılanı olmalı ve kimse 500m CPU'dan büyük sınır yazamamalı; ekip iki projede **toplam** 8 Pod'u geçmemeli.

```text
┌────────────── ClusterResourceQuota m10-team-a (team=a): pods 8, requests.cpu 1500m ──────────────┐
│ ┌──── m10-quota-a: ResourceQuota pods 6, cpu 1 ────┐   ┌──── m10-quota-b: ResourceQuota … ────┐ │
│ │  LimitRange: varsayılan 100m/250m, max 500m      │   │  LimitRange: aynı                    │ │
│ │   [container] [container] …                      │   │   [container] …                      │ │
│ └──────────────────────────────────────────────────┘   └──────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────────────────────────────────────────┘
```

## Adımlar

#### Adım 1 — Okuyarak başlayın

**`ENV-01`:**

```bash
oc new-project m10-quota-a
oc new-project m10-quota-b
oc label namespace m10-quota-a m10-quota-b team=a course=m10
oc adm policy add-role-to-group edit team-a-dev -n m10-quota-a --rolebinding-name=team-a-dev-edit
oc adm policy add-role-to-group edit team-a-dev -n m10-quota-b --rolebinding-name=team-a-dev-edit
oc get quota,limitrange -n m10-quota-a
oc auth can-i create resourcequotas -n m10-quota-a $AS
oc auth can-i create resourcequotas -n m10-quota-a --as=kubeadmin
```

**Açıklama:**

- `team=a` etiketi Adım 6'daki ekip kotasının seçicisidir.
- `edit` rol bağlaması (`RoleBinding`) `ayse`'nin bu projelerde iş yükü oluşturabilmesi içindir.
- `oc get quota,limitrange`: Yeni projede ikisi de yoktur (şablon henüz özelleştirilmedi; LAB-10-06).
- `can-i create resourcequotas`: `ayse` (`edit`) için `no`. Kota cluster yöneticisinin aracıdır; proje `admin`'i bile değiştiremez (README 5.5).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
Now using project "m10-quota-a" on server "https://api.crc.testing:6443".
…
Now using project "m10-quota-b" on server "https://api.crc.testing:6443".
…
namespace/m10-quota-a labeled
namespace/m10-quota-b labeled
clusterrole.rbac.authorization.k8s.io/edit added: "team-a-dev"
clusterrole.rbac.authorization.k8s.io/edit added: "team-a-dev"
No resources found in m10-quota-a namespace.
no
yes
```

`…` ile kısaltılan kısım `oc new-project`'in "You can add applications…" yardım metnidir.

![LAB-10-05 Adım 1: iki proje, etiket ve yetki](images/LAB-10-05-adim-1.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `labeled`: İki projeye `team=a` etiketi kondu; ekip kotası bu etiketle seçecek.
2. **2 numaralı çerçeve** — `No resources found`: Yeni projede kota da LimitRange de yok.
3. **3 numaralı çerçeve** — `no`: `ayse` (`edit`) kota oluşturamaz.
4. **4 numaralı çerçeve** — `yes`: Kotayı cluster yöneticisi koyar.

**`ENV-00` Sandbox (yalnızca okuma):**

```bash
oc describe quota -n "$(oc project -q)"
oc describe limitrange -n "$(oc project -q)"
```

Hangi kaynaklar sınırlı, ne kadarı kullanılıyor, container varsayılanları ne? Sonuçları `~/m10/lab-10-05/notes.md`'ye yazın; Sandbox'ta lab burada biter.

#### Adım 2 — Kota tek başına: "must specify"

Önce yalnızca kotayı uygulayın, `LimitRange` olmadan:

```bash
oc apply -n m10-quota-a -f "$FILES/quota-limits.yaml"
oc run naked --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 -n m10-quota-a $AS
oc get pod naked -n m10-quota-a
```

**Açıklama:**

- `quota-limits.yaml`: `pods: 6`, `requests.cpu: 1`, `requests.memory: 1Gi`, `limits.cpu: 2`, `limits.memory: 2Gi`.
- Kota bir hesaplama kaynağını (CPU, bellek; istek veya sınır) izliyorsa, o projedeki **her** yeni Pod o kaynak için değer yazmak zorundadır; yoksa kota "ne kadar harcandığını" hesaplayamaz ve Pod reddedilir.
- `oc run naked …`: Kaynak değeri yazmayan tek bir Pod (`kubectl run`'ın OpenShift karşılığı).
- `oc get pod naked`: Reddedilen Pod'un hiç oluşmadığını gösterir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
resourcequota/m10-compute created
Error from server (Forbidden): pods "naked" is forbidden: failed quota: m10-compute: must specify limits.cpu for: naked; limits.memory for: naked; requests.cpu for: naked; requests.memory for: naked
Error from server (NotFound): pods "naked" not found
```

İleti `failed quota: <kota adı>: must specify <kaynak> for: <container>` biçimindedir; eksik kaynaklar alfabetik sırayla listelenir (`limits.cpu`, `limits.memory`, `requests.cpu`, `requests.memory`). Pod `NotFound`: ret admission aşamasında oldu, Pod etcd'ye hiç yazılmadı.

![LAB-10-05 Adım 2: kota var, LimitRange yok](images/LAB-10-05-adim-2.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `failed quota: m10-compute: must specify …`: Kota dört hesaplama kaynağını izliyor; değer yazmayan Pod sayılamadığı için reddedildi.
2. **2 numaralı çerçeve** — `NotFound`: Pod oluşmadı; hatayı doğrudan sizin terminaliniz aldı çünkü Pod'u siz oluşturdunuz.

**Doğrulama:** Ret hangi aşamada oldu (M09 istek yolu)?

#### Adım 3 — LimitRange: varsayılanlar ve üst sınır

```bash
oc apply -n m10-quota-a -f "$FILES/limitrange.yaml"
oc run naked --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 -n m10-quota-a $AS
oc get pod naked -n m10-quota-a -o jsonpath='{.metadata.annotations.kubernetes\.io/limit-ranger}{"\n"}{.spec.containers[0].resources}{"\n"}'
oc run greedy --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 -n m10-quota-a $AS --overrides='{"apiVersion":"v1","spec":{"containers":[{"name":"greedy","image":"registry.k8s.io/e2e-test-images/agnhost:2.68.0","resources":{"limits":{"cpu":"1","memory":"128Mi"}}}]}}'
```

**Açıklama:**

- `limitrange.yaml`: `type: Container` için `defaultRequest` (100m / 64Mi), `default` (250m / 128Mi), `max` (500m / 512Mi), `min` (10m / 16Mi).
- Aynı `naked` Pod'u artık kabul edilir: `LimitRanger` eklentisi mutating evrede eksik değerleri ekler (annotation: `LimitRanger plugin set: …`), sonra `ResourceQuota` validating evrede bu değerleri sayar. **Kota + LimitRange birlikte anlamlıdır:** kota toplamı sınırlar, LimitRange tek container'ı biçimlendirir.
- `greedy`: `--overrides` ile container'a `limits.cpu: 1` yazar. `max` 500m olduğu için `LimitRanger` validating evrede reddeder.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
limitrange/m10-limits created
pod/naked created
LimitRanger plugin set: cpu, memory request for container naked; cpu, memory limit for container naked
{"limits":{"cpu":"250m","memory":"128Mi"},"requests":{"cpu":"100m","memory":"64Mi"}}
Error from server (Forbidden): pods "greedy" is forbidden: maximum cpu usage per Container is 500m, but limit is 1
```

`--overrides` yazıldığı gibi çalıştı: JSON'daki `resources` container'a geçti ve `LimitRanger` reddetti.

![LAB-10-05 Adım 3: LimitRange varsayılanları ve üst sınır](images/LAB-10-05-adim-3.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `LimitRanger plugin set: …` ve `{"limits":{"cpu":"250m",…},"requests":{"cpu":"100m",…}}`: Eklenti eksik dört değeri ekledi ve bunu Pod'a annotation olarak yazdı; istekler `defaultRequest`'ten, sınırlar `default`'tan geldi.
2. **2 numaralı çerçeve** — `maximum cpu usage per Container is 500m, but limit is 1`: Bu ret kotadan değil `LimitRange`'in `max` alanından geliyor; ileti kota adı içermiyor.

**Doğrulama:** `naked` Pod'unun değerleri hangi alandan geldi (`defaultRequest` mi `default` mu)? `greedy`'nin reddi Adım 2'deki retten neden farklı bir iletiyle geldi?

#### Adım 4 — Kotayı doldurun: Deployment'ın sessiz hatası

```bash
oc delete pod naked -n m10-quota-a
oc apply -n m10-quota-a -f "$FILES/pause-deploy.yaml" $AS
oc scale deployment/filler --replicas=8 -n m10-quota-a $AS
sleep 15
oc get deployment filler -n m10-quota-a
oc describe quota m10-compute -n m10-quota-a
oc get events -n m10-quota-a --field-selector reason=FailedCreate --sort-by=.lastTimestamp | tail -2
```

**Açıklama:**

- `pause-deploy.yaml`: Kaynak yazmayan `filler` Deployment'ı; her Pod LimitRange'den 100m istek alır.
- `oc scale --replicas=8`: Komut **başarıyla döner**; çünkü Deployment'ın `replicas` alanını değiştirmek kotaya takılmaz. Pod'ları ReplicaSet denetleyicisi oluşturur ve 7. Pod'da kota (`pods: 6`) dolar.
- `oc get deployment`: `READY 6/8`. Hata sizin terminalinizde **görünmez**.
- `oc describe quota`: Her kaynak için `Used` / `Hard`. `pods 6/6` beklenir.
- `FailedCreate` event'i: Hatayı gören ReplicaSet denetleyicisidir; ileti ReplicaSet'in event'lerindedir (M09 LAB-09-05 Bilet #2 ile aynı belirti).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
pod "naked" deleted from m10-quota-a namespace
deployment.apps/filler created
deployment.apps/filler scaled
NAME     READY   UP-TO-DATE   AVAILABLE   AGE
filler   6/8     6            6           16s
Name:            m10-compute
Namespace:       m10-quota-a
Resource         Used   Hard
--------         ----   ----
limits.cpu       1500m  2
limits.memory    768Mi  2Gi
pods             6      6
requests.cpu     600m   1
requests.memory  384Mi  1Gi
15s         Warning   FailedCreate   replicaset/filler-6dc988557f   Error creating: pods "filler-6dc988557f-8czfz" is forbidden: exceeded quota: m10-compute, requested: pods=1, used: pods=6, limited: pods=6
14s         Warning   FailedCreate   replicaset/filler-6dc988557f   (combined from similar events): Error creating: pods "filler-6dc988557f-llxx6" is forbidden: exceeded quota: m10-compute, requested: pods=1, used: pods=6, limited: pods=6
```

`tail -2` başlık satırını kesti; iki olay satırı kaldı. İkinci satırdaki `(combined from similar events)`: Olay kaydedici (event recorder) art arda gelen benzer olayları tek kayıtta birleştirir; ileti aynıdır. `oc delete pod` iletisi 5.0.0'da `deleted from m10-quota-a namespace` biçimindedir.

![LAB-10-05 Adım 4: kota doldu, ReplicaSet Pod oluşturamıyor](images/LAB-10-05-adim-4.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `filler  6/8`: `oc scale` başarılı döndü ama yalnızca 6 Pod var.
2. **2 numaralı çerçeve** — `pods  6  6`: Kota dolu. 6 × 100m = `600m` istek, 6 × 250m = `1500m` sınır; LimitRange'in verdiği değerler sayıldı.
3. **3 numaralı çerçeve** — `exceeded quota: m10-compute, requested: pods=1, used: pods=6, limited: pods=6`: Hata ReplicaSet'in olayında; iletide hangi kotanın, hangi kaynağın dolduğu yazıyor.

**Doğrulama:** `filler`'ı 4'e indirin ve `Used` değerlerinin düştüğünü görün. Adım 6 için bu projede 4 Pod kalsın:

```bash
oc scale deployment/filler --replicas=4 -n m10-quota-a $AS
sleep 10
oc describe quota m10-compute -n m10-quota-a
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
deployment.apps/filler scaled
Name:            m10-compute
Namespace:       m10-quota-a
Resource         Used   Hard
--------         ----   ----
limits.cpu       1      2
limits.memory    512Mi  2Gi
pods             4      6
requests.cpu     400m   1
requests.memory  256Mi  1Gi
```

![LAB-10-05 Adım 4 doğrulama: 4 replikaya inince kota kullanımı](images/LAB-10-05-adim-4b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `pods 4 6` ve `requests.cpu 400m 1`: Kullanım Pod sayısıyla birlikte düştü (4 × 100m).

#### Adım 5 — İkinci proje

```bash
oc apply -n m10-quota-b -f "$FILES/quota-limits.yaml"
oc apply -n m10-quota-b -f "$FILES/limitrange.yaml"
oc apply -n m10-quota-b -f "$FILES/pause-deploy.yaml" $AS
oc scale deployment/filler --replicas=3 -n m10-quota-b $AS
sleep 10
oc get deployment filler -n m10-quota-b
```

**Açıklama:** Aynı kurallar `m10-quota-b`'ye de uygulanır. `sleep 10`, Pod'ların başlaması için kısa bir beklemedir. Şimdi `m10-quota-a`'da 4, `m10-quota-b`'de 3 Pod var: toplam 7. Her proje kendi kotasının (6) altında.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
resourcequota/m10-compute created
limitrange/m10-limits created
deployment.apps/filler created
deployment.apps/filler scaled
NAME     READY   UP-TO-DATE   AVAILABLE   AGE
filler   3/3     3            3           11s
```

![LAB-10-05 Adım 5: ikinci projede 3 Pod](images/LAB-10-05-adim-5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `filler  3/3`: İkinci projede 3 Pod çalışıyor; iki projenin toplamı 7.

#### Adım 6 — Ekip kotası: `ClusterResourceQuota`

```bash
oc create clusterquota m10-team-a --project-label-selector=team=a --hard=pods=8,requests.cpu=1500m --dry-run=client -o yaml
oc apply -f "$FILES/clusterquota-team-a.yaml"
sleep 5
oc describe clusterquota m10-team-a
oc scale deployment/filler --replicas=5 -n m10-quota-b $AS
sleep 15
oc get deployment filler -n m10-quota-b
oc get events -n m10-quota-b --field-selector reason=FailedCreate --sort-by=.lastTimestamp | tail -1
oc describe appliedclusterresourcequota -n m10-quota-b $AS
```

**Açıklama:**

- `oc create clusterquota AD --project-label-selector=team=a --hard=…`: Etiketi `team=a` olan **bütün projeleri** kapsayan kota (`quota.openshift.io/v1`; belge: `quotas-selecting-projects.adoc`). `--dry-run=client -o yaml` ile ürettiği nesneyi görürsünüz; dosyadaki tanım aynıdır ve `course=m10` etiketini taşır. Proje seçmenin diğer yolu `--project-annotation-selector openshift.io/requester=<kullanıcı>`'dır ("bu kullanıcının açtığı bütün projeler").
- `oc describe clusterquota`: Seçilen namespace'ler ve toplam kullanım (`7/8` Pod).
- `--replicas=5`: `m10-quota-b` kendi kotasında yer var (5 ≤ 6) ama ekip toplamı 4 + 5 = 9 > 8 olur; 8. Pod oluşur, 9. Pod ekip kotasına takılır.
- `oc describe appliedclusterresourcequota -n PROJE`: Proje içinden ekip kotasını okumanın yolu (`ayse` adına). Bu görünüm salt okunurdur.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
apiVersion: quota.openshift.io/v1
kind: ClusterResourceQuota
metadata:
  name: m10-team-a
spec:
  quota:
    hard:
      pods: "8"
      requests.cpu: 1500m
  selector:
    annotations: null
    labels:
      matchLabels:
        team: a
status:
  namespaces: null
  total: {}
clusterresourcequota.quota.openshift.io/m10-team-a created
Name:		m10-team-a
Created:	5 seconds ago
Labels:		course=m10
Annotations:	kubectl.kubernetes.io/last-applied-configuration={…}
		
Namespace Selector: ["m10-quota-b" "m10-quota-a"]
Label Selector: team=a
AnnotationSelector: map[]
Resource	Used	Hard
--------	----	----
pods		7	8
requests.cpu	700m	1500m
deployment.apps/filler scaled
NAME     READY   UP-TO-DATE   AVAILABLE   AGE
filler   4/5     4            4           31s
13s         Warning   FailedCreate   replicaset/filler-6dc988557f   (combined from similar events): Error creating: pods "filler-6dc988557f-l7v6r" is forbidden: exceeded quota: m10-team-a, requested: pods=1, used: pods=8, limited: pods=8
Name:		m10-team-a
Created:	20 seconds ago
Labels:		course=m10
Annotations:	kubectl.kubernetes.io/last-applied-configuration={…}
		
Namespace Selector: ["m10-quota-b" "m10-quota-a"]
Label Selector: team=a
AnnotationSelector: map[]
Resource	Used	Hard
--------	----	----
pods		8	8
requests.cpu	800m	1500m
```

`{…}`: `oc apply`'ın yazdığı `last-applied-configuration` annotation'ı (dosyanın JSON hâli) okunabilirlik için kısaltıldı. Gözlemler: `Namespace Selector` projeleri herhangi bir sırada listeleyebilir; `describe` sütunları sekmeyle hizalar. `ayse` (`edit` rolüyle) `oc describe appliedclusterresourcequota`'yı çalıştırabildi: proje içinden ekip kotası salt okunur olarak görünür.

![LAB-10-05 Adım 6: ekip kotası oluşturuldu ve iki projeyi seçti](images/LAB-10-05-adim-6a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `team: a`: `oc create clusterquota --dry-run` seçiciyi `matchLabels` olarak üretti; dosyadaki tanımla aynı.
2. **2 numaralı çerçeve** — `Namespace Selector: ["m10-quota-b" "m10-quota-a"]`: Etiketi taşıyan iki proje seçildi.
3. **3 numaralı çerçeve** — `pods 7 8`, `requests.cpu 700m 1500m`: İki projenin toplamı tek kotada sayılıyor (4 + 3).

![LAB-10-05 Adım 6: dokuzuncu Pod ekip kotasına takıldı](images/LAB-10-05-adim-6b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `filler  4/5`: `m10-quota-b`'nin kendi kotasında yer var (4/6) ama beşinci Pod oluşmadı.
2. **2 numaralı çerçeve** — `exceeded quota: m10-team-a`: Ret iletisinde proje kotasının değil ekip kotasının adı var.
3. **3 numaralı çerçeve** — `pods 8 8`: `ayse` ekip kotasını proje içinden `AppliedClusterResourceQuota` olarak okuyabiliyor.

**Doğrulama:** Ret iletisindeki kota adı hangisi: proje kotası mı, ekip kotası mı? Bir projenin kendi kotası boşken neden yeni Pod açılamadı?

## Sonuç Doğrulaması

```bash
oc describe quota m10-compute -n m10-quota-a | grep -E 'pods|requests.cpu'
oc describe clusterquota m10-team-a | grep -E 'pods|requests.cpu'
oc get limitrange -n m10-quota-a -o jsonpath='{.items[0].spec.limits[0].max}{"\n"}'
```

- [ ] Adım 2'deki `must specify` reddi, Adım 3'teki LimitRange varsayılanları ve `maximum cpu usage` reddi notlarınızda.
- [ ] Adım 4'te `READY 6/8` ve `FailedCreate` iletisi; iletinin **ReplicaSet**'te olduğu yazılı.
- [ ] Ekip kotasında `pods 8/8`; 9. Pod'un `m10-team-a` kotasına takıldığı yazılı.
- [ ] `oc describe quota` değerleri hesabınızla eşleşiyor (ör. 4 Pod × 100m = 400m istek).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
pods             4      6
requests.cpu     400m   1
Annotations:	kubectl.kubernetes.io/last-applied-configuration={…}
pods		8	8
requests.cpu	800m	1500m
{"cpu":"500m","memory":"512Mi"}
```

İkinci komutun çıktısındaki `Annotations:` satırı beklenmedik bir eşleşmedir: `oc apply`'ın yazdığı annotation JSON'u da `pods` kelimesini içerir. Yalnızca tablo satırlarını görmek isterseniz `grep -E '^(pods|requests.cpu)'` yazabilirsiniz (provada bu biçim çalıştırılmadı).

![LAB-10-05 Sonuç doğrulaması](images/LAB-10-05-sonuc.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `pods 4 6`, `requests.cpu 400m 1`: `m10-quota-a`'nın proje kotası.
2. **2 numaralı çerçeve** — `pods 8 8`, `requests.cpu 800m 1500m`: Ekip kotası Pod sayısında dolu, CPU isteğinde değil.
3. **3 numaralı çerçeve** — `{"cpu":"500m","memory":"512Mi"}`: LimitRange üst sınırı.

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| Her Pod `must specify …` ile reddediliyor | Kota var, LimitRange yok (veya container değer yazmıyor) | LimitRange ekleyin veya manifest'e `resources` yazın |
| `oc scale` başarılı ama Pod sayısı artmıyor | Kota doldu; hata ReplicaSet event'inde | `oc get events --field-selector reason=FailedCreate`; `oc describe quota` |
| `forbidden: User "ayse" cannot create resource "resourcequotas"` | Kota yöneticinin işidir | Kota adımlarını `kubeadmin` ile (`$AS` olmadan) yapın |
| `ClusterResourceQuota` hiçbir projeyi seçmiyor | Etiket yok veya yanlış | `oc get namespace -l team=a`; `oc label namespace … team=a` |
| `limits.cpu` kotası, Pod'ların `requests` toplamıyla karışıyor | `requests.*` ve `limits.*` ayrı sayılır | `oc describe quota` satırlarını ayrı okuyun |
| Kotayı düşürdüm, çalışan Pod'lar silinmedi | Kota yalnızca **yeni** oluşturmayı engeller | Beklenen davranış; Pod'lar kendiliğinden ölçeklenmez |
| Adım 5'te `filler 0/3` veya `1/3` | Pod'lar henüz başlamadı | Birkaç saniye bekleyip tekrar bakın (`sleep 10`) |
| `FailedCreate` satırında `(combined from similar events)` | Olay kaydedici benzer olayları birleştirdi | Beklenen davranış; iletinin geri kalanı aynıdır |
| Yeni projede kota hemen dolu görünüyor (`configmaps 2/2`) | OpenShift'in projeye koyduğu ConfigMap ve Secret'lar da sayılır | Nesne sayısı kotasını bu nesneleri hesaba katarak belirleyin (Challenge 1) |

## Temizlik

```bash
oc delete clusterresourcequota m10-team-a
oc delete project m10-quota-a m10-quota-b
oc get clusterresourcequota -l course=m10
oc get project m10-quota-a m10-quota-b 2>&1 | grep -cE 'NotFound|Terminating'
```

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
clusterresourcequota.quota.openshift.io "m10-team-a" deleted
project.project.openshift.io "m10-quota-a" deleted
project.project.openshift.io "m10-quota-b" deleted
No resources found
2
```

![LAB-10-05 Temizlik: ekip kotası ve projeler silindi](images/LAB-10-05-temizlik.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `m10-team-a deleted`: Cluster kapsamlı kota ayrıca silindi.
2. **2 numaralı çerçeve** — İki proje silindi.
3. **3 numaralı çerçeve** — `No resources found`: `course=m10` etiketli ekip kotası kalmadı.
4. **4 numaralı çerçeve** — `2`: İki proje de `NotFound` veya `Terminating`.

**Açıklama:** `ClusterResourceQuota` cluster kapsamlıdır; projelerle birlikte **silinmez**, ayrıca silinir. `oc get clusterresourcequota -l course=m10` → `No resources found` beklenir. Projelerdeki kota, LimitRange, Deployment ve rol bağlamaları projeyle silinir.

## Challenge

1. **Nesne sayısı kotası:** `m10-quota-a`'ya en fazla 2 `ConfigMap` ve 1 `Secret` (kullanıcı tanımlı) izin veren bir kota ekleyin. OpenShift'in projeye kendisi koyduğu ConfigMap'ler (ör. `kube-root-ca.crt`, `openshift-service-ca.crt`) hesaba katılıyor mu? Gözleminizi yazın.
2. **Kapsamlı kota (scope):** Yalnızca `BestEffort` Pod'ları (hiç istek/sınır yazmayan) sayan ve sayısını 0 yapan bir kota tanımlayın. LimitRange varken bu kotanın etkisi olur mu? Neden?
3. **İstek sahibine göre ekip kotası:** `--project-annotation-selector openshift.io/requester=can` ile `can`'in açtığı bütün projelere toplam 3 Pod sınırı koyan bir `ClusterResourceQuota` tasarlayın (uygulamak LAB-10-06'dan sonra anlamlıdır: neden?).

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Okuma ~4 dk, kota/LimitRange ~14 dk, dolum ~7 dk, ekip kotası ~8 dk. Zaman daralırsa Adım 5–6 (ClusterResourceQuota) eğitmen demosu olur (plan).
- **Vurgulanacak noktalar:** (1) Kota ve LimitRange birlikte anlamlıdır. (2) Kota aşımının iki belirtisi: doğrudan ret (Pod'u siz oluşturduysanız) ↔ ReplicaSet event'i (Pod'u denetleyici oluşturuyorsa). (3) Kota yalnızca yeni oluşturmayı engeller. (4) Ekip kotası projeleri etiket veya istek sahibiyle seçer.
- **Sınıfa soru:** "Kota var, LimitRange yok — ne olur?" (Adım 2'den önce sorun.)
- **Takılma noktaları:** `oc scale`'in "başarılı" dönmesi; ret iletisinde hangi kotanın adının geçtiğini okumamak; `--overrides` JSON'unda tırnak hataları.
- **Sınıf ortamı:** Paylaşımlı cluster'da kotaları eğitmen kurar; öğrenciler Adım 2–4'ü kendi projelerinde gerçek kimlikleriyle yapar (`$AS` yerine kendi oturumları). `ClusterResourceQuota` (Adım 6) eğitmen demosudur.
- Model yanıtlar: `instructor/challenge-solutions.md` bölüm 5.
- **Provadan:** Bütün ret iletileri kaynak koddan beklenen metinle birebir çıktı; lab ~3 dakikada (bekleme süreleri dahil) koştu, sınıfta okuma ve tartışmayla 35 dakika gerçekçi. Öğrencilerin şaşıracağı yerler: `(combined from similar events)` önekli olay satırı, `oc describe clusterquota`'daki uzun `last-applied-configuration` satırı (ve Sonuç Doğrulaması'ndaki `grep`'e takılması), `Namespace Selector`'da projelerin ters sırada görünmesi. Challenge 1'de yeni projede `configmaps 2/2` ve `secrets 3/1` hemen görünür; Challenge 2'de LimitRange varken Pod `Burstable` olur ve `BestEffort` kotası `0/0`'da kalır (`instructor/images/LAB-10-05-challenge-*.png`).

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): geçti (ENV-01; ön kontrol, Adım 1–6, Adım 4 doğrulaması, Sonuç Doğrulaması, Temizlik; Challenge 1 ve 2 de çalıştırıldı). Provada Adım 2'ye `oc get pod naked`, Adım 5'e `sleep 10` eklendi. ENV-00 (Sandbox okuması) ve Challenge 3 prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `oc` 5.0.0; yönetici adımları `crc-admin` context'inin ayrı kubeconfig kopyasıyla, denemeler `--as=ayse --as-group=team-a-dev` ile. 4.22.14 prova edilmedi |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-10-05-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | Manifest'ler `v1` ve `quota.openshift.io/v1` şemasına göre yazıldı ve provada hatasız uygulandı |
| Provada kapanan maddeler | `must specify` iletisinin tam metni ve alfabetik sırası; `maximum cpu usage per Container is 500m, but limit is 1`; `exceeded quota: <ad>, requested: pods=1, used: pods=N, limited: pods=N`; `describe clusterquota` biçimi; `edit` rolüyle `appliedclusterresourcequota` okunabiliyor; `oc run --overrides` yazıldığı gibi çalışıyor; `limit-ranger` annotation metni |
| Provada farklı çıkan | `--dry-run=client -o yaml` çıktısında `creationTimestamp: null` yok, `status.namespaces: null` ve `total: {}` var; `describe` `last-applied-configuration` annotation'ını gösteriyor (Sonuç Doğrulaması'ndaki `grep` bu satırı da yakalıyor); `Namespace Selector` sırası `["m10-quota-b" "m10-quota-a"]`; olay satırlarında `(combined from similar events)` |
| Gözlenmeli | 4.22.14; Sandbox'taki hazır kota ve LimitRange |

## Kaynaklar

- Kota tarafından yönetilen kaynaklar ve kapsamlar: `openshift-docs` `enterprise-4.22` → `modules/quotas-resources-managed.adoc`, `modules/quotas-scopes.adoc` (5.0 aynı) — 2026-12-10
- Birden çok projede kota: `modules/quotas-selecting-projects.adoc`, `modules/quotas-viewing-clusterresourcequotas.adoc` — 2026-12-10
- Kota ret iletileri: `kubernetes/kubernetes` `release-1.35` → `pkg/quota/v1/evaluator/core/pods.go`, `staging/src/k8s.io/apiserver/pkg/admission/plugin/resourcequota/controller.go` — 2026-12-10
- `LimitRanger` iletileri: `plugin/pkg/admission/limitranger/admission.go` — 2026-12-10
