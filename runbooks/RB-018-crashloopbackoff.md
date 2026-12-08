# RB-018 — CrashLoopBackOff

Bu arıza el kitabı (runbook), bir Pod'un container'ı sürekli çıkıp yeniden başlatıldığında (`CrashLoopBackOff`) izlenecek teşhis ve çözüm yolunu anlatır. Önce salt okunur komutlarla kanıt toplanır, kök neden bir cümleyle yazılır, sonra tek bir değişiklikle düzeltilir.

| | |
|---|---|
| **Runbook** | RB-018 |
| **Kategori** | İş yükleri |
| **Hedef sürüm** | OpenShift 4.22 (5.0'da komutlar aynı) |
| **İlgili modüller** | M08 (ilk sürüm), M24 (izleme ve uyarılar), M36 (break-and-fix) |
| **İlgili runbook'lar** | RB-019 ImagePullBackOff · RB-017 Pod scheduling hatası (planlandı) · RB-047 SCC admission hatası (planlandı) · RB-008 Node MemoryPressure (planlandı) |
| **Gerekli yetki** | Teşhis: projede `view`; düzeltme: projede `edit`. Node düzeyi adımlar (bölüm 6.4): `cluster-admin` |
| **Durum** | `DOCUMENTED` (ilk sürüm; gerçek bir olayda veya labda çalıştırılarak doğrulanmadı) |
| **Son güncelleme** | 2026-12-08 |

## İçindekiler

1. [Olay tanımı](#1-olay-tanımı)
2. [Belirtiler](#2-belirtiler)
3. [Önem derecesi](#3-önem-derecesi)
4. [Olası nedenler](#4-olası-nedenler)
5. [Bağımlılık haritası](#5-bağımlılık-haritası)
6. [Teşhis komutları](#6-teşhis-komutları)
7. [Çıktı yorumlama](#7-çıktı-yorumlama)
8. [Kök neden analizi](#8-kök-neden-analizi)
9. [Çözüm](#9-çözüm)
10. [Geri alma](#10-geri-alma)
11. [Kurtarma doğrulaması](#11-kurtarma-doğrulaması)
12. [Önleme](#12-önleme)
13. [İzleme önerileri](#13-izleme-önerileri)
14. [Eskalasyon kriterleri](#14-eskalasyon-kriterleri)
15. [Resmî kaynaklar](#15-resmî-kaynaklar)
16. [Eğitim kullanımı](#16-eğitim-kullanımı)

## 1. Olay tanımı

Container başlıyor, bir süre sonra (çoğu zaman saniyeler içinde) çıkıyor veya öldürülüyor. Kubelet, Pod'un `restartPolicy: Always` ayarı gereği container'ı yeniden başlatır ve her başarısızlıktan sonra bir sonraki denemeden önce **artan** bir süre bekler. Bu bekleme sırasında container'ın durumu `Waiting`, nedeni `CrashLoopBackOff`'tur.

Kubernetes belgelerine göre bekleme 10 saniyeden başlar, her seferinde iki katına çıkar ve 5 dakikada sabitlenir; container 10 dakika sorunsuz çalışırsa sayaç sıfırlanır. Bu değerler yeni Kubernetes sürümlerinde özellik kapılarıyla değişebilir.

`CrashLoopBackOff` bir **neden değil, belirtidir**. "Container sürekli bitiyor ve ben bekliyorum" der; neden bittiğini söylemez. Bu runbook'un işi o nedeni bulmaktır.

**Kapsam dışı (benzer görünen durumlar):**

| Durum | Fark | Bakılacak yer |
|---|---|---|
| `ErrImagePull` / `ImagePullBackOff` | Container hiç başlamadı; image çekilemedi | RB-019 |
| `CreateContainerConfigError` | Container hiç oluşturulamadı; ConfigMap/Secret veya anahtarı yok | Bu runbook, bölüm 4 (N4) |
| `Pending` | Pod bir node'a yerleşmedi | RB-017 (planlandı) |
| `Running` ama `0/1` | Container çalışıyor, readiness başarısız; yeniden başlatma yok | Bölüm 7.3 notu |

## 2. Belirtiler

- `oc get pods` çıktısında `STATUS` sütunu `CrashLoopBackOff` veya kısa süreler için `Error`, `Completed`, `OOMKilled`; `RESTARTS` sütunu artıyor; `READY` `0/1`.
- Route `503 Application is not available` döndürüyor (bütün kopyalar bozuksa) veya istekler aralıklı başarısız oluyor (bir kısmı bozuksa).
- Rollout bitmiyor: `oc rollout status` bekliyor veya `progress deadline exceeded` ile bitiyor; eski ReplicaSet'in Pod'ları ayakta kalıyor.
- Console Topology'de Pod halkası kırmızı; Pod listesinde `CrashLoopBackOff`.
- `oc status --suggest` çıktısında `is crash-looping`.
- Platform projelerinde `KubePodCrashLooping` uyarısı (bölüm 13).

## 3. Önem derecesi

| Seviye | Tanım | Bu olay için örnek |
|---|---|---|
| SEV1 | Üretimde kritik bir hizmet tamamen kullanılamıyor; müşteri etkisi var; anında müdahale | Ödeme API'sinin bütün kopyaları `CrashLoopBackOff`; Route `503` |
| SEV2 | Üretimde önemli bir bozulma; yedeklilik kaybı veya kısmi kesinti | Üç kopyadan ikisi çöküyor; kalan Pod yük altında |
| SEV3 | Tek bir kritik olmayan iş yükü etkilenmiş; geçici çözüm var | Gece raporu worker'ı çöküyor; kullanıcı etkisi yok |
| SEV4 | Geliştirme/test ortamı; kullanıcı etkisi yok | Lab projesinde bilerek bozulmuş bir Deployment |

**Not:** Bir platform bileşeninin (`openshift-*` projesi) `CrashLoopBackOff`'u, kullanıcı iş yükünden bağımsız olarak en az SEV2 kabul edilir ve bölüm 14'e göre eskale edilir.

## 4. Olası nedenler

| No | Neden | Ayırt edici iz |
|---|---|---|
| N1 | Uygulama hatası (hatalı sürüm, yakalanmamış istisna) | `oc logs --previous`'ta yığın izi; `Exit Code: 1` veya uygulamaya özgü kod |
| N2 | Eksik veya geçersiz yapılandırma (ortam değişkeni, dosya) | Logda "X must be…", "X is required", "not set"; yeni bir ConfigMap/Secret değişikliğiyle zaman uyumu |
| N3 | Bağımlılığa açılışta ulaşılamaması ve uygulamanın bunu ölümcül sayması | Logda bağlantı hatası (`connection refused`, `timeout`) ve çıkış |
| N4 | ConfigMap/Secret veya anahtarı yok (`valueFrom`) | Container başlamaz: `CreateContainerConfigError`; event'te `couldn't find key` / `not found` |
| N5 | İzin sorunu: image root bekliyor, OpenShift rastgele UID veriyor | Logda `Permission denied`; 1024 altı porta bağlanma (`could not bind to address … :80`); `/var/…`'a yazma |
| N6 | Yanlış komut, giriş noktası, dosya yolu veya mimari | `executable file not found`, `No such file or directory`, `exec format error`; `Exit Code: 126/127/2` |
| N7 | Hatalı liveness probe (yanlış yol/port, çok kısa zaman aşımı, bağımlılığa bakan liveness) | Logda hata yok; event'te `Liveness probe failed`, `will be restarted`; `Exit Code: 137` veya `143` |
| N8 | Bellek limiti düşük | `Last State: Terminated`, `Reason: OOMKilled`, `Exit Code: 137`; logda iz yok |
| N9 | Süreç ön planda kalmıyor (ör. servisi arka plana atan bir betik) | `Reason: Completed`, `Exit Code: 0` |
| N10 | Node düzeyi sorun (disk dolu, container runtime hatası) | Aynı node'daki birçok Pod etkilenmiş; event'lerde `FailedCreatePodSandBox`, runtime hataları |

## 5. Bağımlılık haritası

```mermaid
flowchart LR
    REL["Yayın<br/>(image, Deployment şablonu)"] --> POD["Pod / container"]
    CM["ConfigMap"] -->|env / volume| POD
    SEC["Secret"] -->|env / volume| POD
    SCC["SCC (restricted-v2)<br/>rastgele UID"] --> POD
    RES["resources.limits<br/>(bellek)"] --> POD
    PROBE["liveness / startup probe"] --> KUBELET["kubelet"]
    KUBELET -->|başlatır, öldürür, yeniden dener| POD
    POD -->|bağlanır| DEP["Bağımlılıklar<br/>(veritabanı, API)"]
    NODE["Node<br/>(CRI-O, disk, bellek)"] --> KUBELET
    POD -->|hazır değil| SVC["Service / Route → 503"]
```

Okuma: Container'ın çıkmasına yol açabilecek her şey Pod'a giren oklardır. Teşhis, bu okların hangisinin bozuk olduğunu kanıtla bulmaktır.

## 6. Teşhis komutları

Bütün komutlar **salt okunurdur**; değiştirmeden önce hepsini çalıştırın. `AD` yerine Pod veya Deployment adını, `PROJE` yerine projeyi yazın.

> **Uyarı:** Teşhis bitmeden Pod'u silmeyin, Deployment'ı yeniden başlatmayın. Event'ler ve önceki container'ın logu kanıttır; silinen Pod onları da götürür.

### 6.1 Durum

```bash
oc get pods -o wide
oc get deployment,rs
oc status --suggest
oc rollout history deployment/AD
```

**Açıklama:** Hangi Pod'lar, hangi node'da, kaç yeniden başlatmayla; hangi ReplicaSet (yeni mi eski mi) etkilenmiş; son değişiklik ne zaman yapılmış.

### 6.2 Event'ler ve son durum

```bash
oc describe pod AD
oc get events --sort-by=.lastTimestamp
oc events --for=pod/AD --types=Warning
```

**Açıklama:** `oc describe pod`'da şu satırlara bakın: `State`, `Last State` (`Reason`, `Exit Code`, `Started`, `Finished`), `Restart Count`, `Limits`, `Liveness`, `Environment`, `Mounts` ve en alttaki `Events`. `oc events --for` yalnızca o nesnenin event'lerini, `--types=Warning` yalnızca uyarıları gösterir.

### 6.3 Loglar ve içeri bakma

```bash
oc logs AD --previous
oc logs AD
oc logs AD -c CONTAINER --previous
oc set env deployment/AD --list
oc set volume deployment/AD
oc debug deployment/AD
oc debug deployment/AD -- ls -l /YOL
```

**Açıklama:**

- `--previous`: Çöken **önceki** container'ın logu; asıl kanıt çoğu zaman buradadır.
- `-c CONTAINER`: Birden çok container'lı Pod'larda (init container dahil) hangisinin çöktüğünü seçer.
- `oc set env --list` ve `oc set volume`: Container'a giren yapılandırmayı listeler (Secret değerlerini göstermez). `--list` yalnızca `env` listesini yazar; `envFrom` ile gelen ConfigMap/Secret'lar için `oc describe pod` → `Environment Variables from:`.
- `oc debug deployment/AD`: Aynı image, ortam ve volume'lerle, komutu kabukla değiştirilmiş ve probe'ları kaldırılmış bir **kopya Pod** açar; çöken container'ın ortamını incelemenin yoludur. Kabuktan çıkınca kopya silinir. (Proje üzerinde Pod oluşturma izni ister; mevcut Pod'lara dokunmaz.)

### 6.4 Node düzeyi (yalnızca `cluster-admin`, N10 şüphesinde)

```bash
oc debug node/NODE -- chroot /host crictl ps -a --name CONTAINER
oc debug node/NODE -- chroot /host crictl logs CONTAINER_ID
oc debug node/NODE -- chroot /host journalctl -u crio --since "-30m" --no-pager
oc adm top node NODE
```

**Açıklama:** `oc debug node/…` node'da ayrıcalıklı bir Pod açar; `chroot /host` node'un dosya sistemine geçer. `crictl` container runtime'ın (CRI-O) gözünden container'ları ve loglarını, `journalctl -u crio` runtime'ın kendi logunu gösterir. Proje kullanıcıları bu adımları yapamaz; eskalasyon konusudur (bölüm 14).

### 6.5 Kanıtı toplu almak

```bash
oc adm inspect ns/PROJE --dest-dir=./inspect-PROJE
```

**Açıklama:** Projenin (ad alanının) kaynaklarını, Pod YAML'larını, event'lerini ve container loglarını bir dizine toplar; ticket'a eklenir. `oc adm inspect deployment/AD` **kullanmayın**: tek bir Deployment için yalnızca o Deployment'ın YAML'ını yazar, Pod'ları, logları ve event'leri toplamaz (ilişkili nesneleri yalnızca `status.relatedObjects` alanı olan ClusterOperator gibi nesnelerde izler). Projede yalnızca `edit` yetkiniz varsa bazı kaynaklarda yetki uyarısı görebilirsiniz (hangileri olduğu canlıda doğrulanmadı). Cluster genelinde bir sorun şüphesinde `cluster-admin` `oc adm must-gather` çalıştırır.

> **Uyarı:** `oc adm inspect` Secret'ların `data` değerlerini dökümden çıkarır; ama Deployment ve Pod YAML'larındaki düz `env` değerleri (`value:` ile yazılmış parola, token), ConfigMap içerikleri ve uygulama logları olduğu gibi kalır ve sır içerebilir. Paylaşmadan önce dizini inceleyin ve temizleyin.

## 7. Çıktı yorumlama

### 7.1 `Last State` ve çıkış kodu

**Örnek çıktı (`oc describe pod`):**

```text
    State:          Waiting
      Reason:       CrashLoopBackOff
    Last State:     Terminated
      Reason:       Error
      Exit Code:    1
      Started:      Tue, 08 Dec 2026 13:02:11 +0300
      Finished:     Tue, 08 Dec 2026 13:02:13 +0300
    Ready:          False
    Restart Count:  6
```

| `Reason` / `Exit Code` | Anlamı | Muhtemel neden |
|---|---|---|
| `Error` / `1` | Genel uygulama hatası | N1, N2, N3, N5 → loglar |
| `Error` / `2` | Yorumlayıcı/kabuk kullanım hatası (ör. `python3` dosyayı bulamadı) | N6 |
| `CreateContainerError` / `RunContainerError` (durum `Waiting`; mesajda ör. `executable file not found in $PATH`) | Container runtime (CRI-O) komutu başlatamadı; eski Docker tabanlı kümelerde aynı durum `ContainerCannotRun` olarak görünürdü (CRI-O'daki tam metin doğrulanmadı) | N6 |
| `Error` / `126`, `127` | Bir kabuk betiğinin içinden çağrılan komut çalıştırılamadı / bulunamadı | N6 |
| `Completed` / `0` | Süreç "başarıyla" bitti ama sürekli çalışması gerekiyordu | N9 |
| `OOMKilled` / `137` | Bellek limiti aşıldı, çekirdek öldürdü | N8 |
| `Error` / `137` | SIGKILL; çoğu zaman liveness sonrası zorla öldürme | N7 (event'lere bakın) |
| `Error` / `143` | SIGTERM; liveness sonrası düzgün kapanış | N7 |
| Uygulamaya özgü (ör. `3`) | Uygulamanın belgelediği anlam | Uygulama belgesi (ör. `notes-api`'de gunicorn işçisi başlatılamadı) |

`Started` ile `Finished` arasındaki süre de ipucudur: saniyeler → açılışta hata (N1, N2, N5, N6); dakikalar ve düzenli aralık → liveness (N7) veya bellek büyümesi (N8).

### 7.2 Event'ler

**Örnek çıktı:**

```text
  Warning  Unhealthy  30s (x9 over 2m)  kubelet  Liveness probe failed: HTTP probe failed with statuscode: 404
  Normal   Killing    30s (x3 over 2m)  kubelet  Container web failed liveness probe, will be restarted
  Warning  BackOff    5s (x8 over 2m)   kubelet  Back-off restarting failed container web in pod web-6f9b8c7d5-p4x2w_…
```

- `Liveness probe failed` + `will be restarted`: Container'ı kubelet öldürüyor (N7). Uygulama logunda hata aramayın.
- Yalnızca `BackOff` ve normal `Pulled/Created/Started`: Container kendisi çıkıyor; neden logda (N1, N2, N3, N5, N6, N9).
- `Error: couldn't find key X in ConfigMap/Secret …` veya `configmap "X" not found`: N4; durum `CreateContainerConfigError`.

### 7.3 Loglar

**Örnek çıktı (`oc logs --previous`):**

```text
Traceback (most recent call last):
  ...
ConfigError: LOG_LEVEL must be one of DEBUG, INFO, WARNING, ERROR, got 'VERBOSE'
```

- Yığın izinin **son satırı** asıl hatadır; üstteki satırlar yoldur.
- `Permission denied`, `could not bind to address 0.0.0.0:80`, `mkdir … read-only file system`: N5.
- `No such file or directory` komut veya betik yolu için: N6. `exec format error`: image başka bir işlemci mimarisi için.
- Log tamamen boş ve `OOMKilled`: N8. Log boş ve `Exit Code: 0`: N9.

> **Not:** `Running` ama `0/1` ve `RESTARTS` sabitse bu `CrashLoopBackOff` değildir: readiness başarısızdır. Event'lerde `Readiness probe failed`; Pod'un adresi Service'in EndpointSlice'ında kalır ama `ready: false` taşır (`oc describe endpointslice -l kubernetes.io/service-name=SERVİS` → `Ready: false`), trafik almaz; bütün kopyalar böyleyse Route `503`. Bağımlılığı ve readiness probe'unu inceleyin.

## 8. Kök neden analizi

1. **Zaman:** Sorun ne zaman başladı? `oc rollout history`, ReplicaSet yaşları ve ConfigMap/Secret'ın son değişikliği (`oc get cm CM_ADI -o jsonpath='{.metadata.managedFields[*].time}'`; `CM_ADI` Deployment'ın kullandığı ConfigMap'in adıdır, Deployment adıyla aynı olmak zorunda değildir) aynı zamana denk geliyor mu?
2. **Kapsam:** Yalnızca yeni ReplicaSet'in Pod'ları mı çöküyor (son değişiklik), bütün Pod'lar mı (bağımlılık, ortak yapılandırma), yoksa aynı node'daki farklı uygulamalar da mı (N10)?
3. **Kanıt:** Bölüm 7'deki tablolardan tek bir nedeni gösteren **bir satır** seçin (çıkış kodu, event, log satırı).
4. **Hipotez sınaması:** Mümkünse `oc debug deployment/AD` içinde hipotezi değişiklik yapmadan sınayın (ör. dosyanın doğru yolda olup olmadığı, uygulamayı doğru değişkenle elle başlatmak).
5. **Kök neden cümlesi:** "AD, ... olduğu için ... ile çıkıyor." Bu cümle yazılamıyorsa değişiklik yapılmaz; teşhise dönülür.
6. **"Neden"i bir kez daha sorun:** Yanlış değer nereden geldi (elle değişiklik, otomasyon, eksik inceleme)? Bu, bölüm 12'nin girdisidir.

## 9. Çözüm

> **Uyarı:** Aşağıdaki adımlar iş yükünü değiştirir. Önce bölüm 10'daki geri alma yolunu not edin. Her seferinde **tek** değişiklik yapın ve bölüm 11 ile doğrulayın.

| Neden | Çözüm | Örnek komut |
|---|---|---|
| N1 — hatalı sürüm | Bir önceki çalışan revizyona dönün; hatayı geliştirici ekibine iletin | `oc rollout undo deployment/AD` |
| N2 — yapılandırma | Değeri düzeltin; ortam değişkeni olarak okunuyorsa Pod'ları yenileyin | `oc set data configmap/CM_ADI ANAHTAR=DEĞER` + `oc rollout restart deployment/AD` |
| N3 — bağımlılık | Bağımlılığı düzeltin; uygulamanın açılışta beklemesi/yeniden denemesi için geliştirici ekibine iletin | Bağımlılığın runbook'u |
| N4 — eksik anahtar | Anahtar adını düzeltin veya Secret'ı oluşturun | `oc set env`, `oc create secret` (değer ekrana yazılmadan) |
| N5 — root bekleyen image | OpenShift'e uygun (rastgele UID ile çalışan, 1024 üstü porta bağlanan) bir image seçin veya image'ı düzeltin; Service `targetPort`'unu güncelleyin. **SCC gevşetmek (`anyuid`) varsayılan çözüm değildir.** | `oc set image deployment/AD CONTAINER=YENİ_IMAGE` |
| N6 — komut/yol | Komutu veya bağlama noktasını düzeltin | `oc set volume deployment/AD --add --overwrite --name=VOL --mount-path=/YOL` |
| N7 — liveness | Probe'un yolunu/portunu düzeltin; açılış uzunsa startup probe ekleyin; liveness bağımlılığa bakmasın | `oc set probe deployment/AD --liveness --get-url=http://:8080/healthz` |
| N8 — bellek | Limiti gerçek kullanıma göre artırın; bellek sızıntısı şüphesi geliştirici ekibine | `oc set resources deployment/AD --limits=memory=512Mi` |
| N9 — ön planda kalmayan süreç | Komutu süreç ön planda kalacak şekilde düzeltin | Image/komut düzeltmesi |
| N10 — node | Eskale edin (bölüm 14) | — |

Probe'u silmek veya `restartPolicy`'yi değiştirmek belirtiyi gizler, nedeni düzeltmez.

## 10. Geri alma

- Deployment şablonu değişiklikleri (`oc set image/env/probe/resources/volume`) yeni bir revizyon oluşturur: `oc rollout undo deployment/AD` veya `oc rollout undo deployment/AD --to-revision=N` (`oc rollout history` ile N'yi bulun).
- ConfigMap değişiklikleri revizyonlanmaz. Değiştirmeden önce **yalnızca verisini** kaydedin:

  ```bash
  oc get configmap CM_ADI -o jsonpath='{.data}' > CM_ADI-onceki.json
  ```

  Geri almak için değiştirdiğiniz anahtar(lar)ı bu dosyadaki eski değerlerle `oc set data configmap/CM_ADI ANAHTAR=ESKİ_DEĞER` ile geri yazın ve `oc rollout restart deployment/AD` çalıştırın. Bir anahtarı siz eklediyseniz `oc set data configmap/CM_ADI ANAHTAR-` ile silin.

  > **Not:** `oc get configmap -o yaml` ile alınan tam yedekte `metadata.resourceVersion`, `uid`, `creationTimestamp` ve `managedFields` alanları da vardır. Arada nesne değiştiyse bu dosyayı `oc apply -f` veya `oc replace -f` ile geri yüklemek `resourceVersion` nedeniyle "the object has been modified" çakışmasıyla başarısız olabilir (kaynak koddan; canlıda denenmedi). Tam YAML ile geri yüklemeniz gerekirse önce bu dört alanı dosyadan silin, sonra `oc replace -f` kullanın.
- Helm ile yönetilen iş yüklerinde: `helm rollback RELEASE REVİZYON`. GitOps ile yönetilenlerde değişikliği Git'te yapın; cluster'da yapılan elle değişiklik geri yazılır (M29).

## 11. Kurtarma doğrulaması

```bash
oc rollout status deployment/AD --timeout=300s
oc get pods -l SEÇİCİ
oc logs deployment/AD --tail=20
```

Kurtarma, şu koşulların hepsi sağlandığında tamam sayılır:

- Bütün Pod'lar `READY` (ör. `1/1`) ve `Running`;
- `RESTARTS` en az 10 dakika boyunca artmıyor (back-off sayacının sıfırlandığı süre);
- Route veya Service üzerinden uygulamanın sağlık uç noktası başarılı yanıt veriyor;
- Uygulama logunda açılış satırı var, hata yok;
- Eski ReplicaSet'in Pod'ları kapandı (`oc get rs`).

## 12. Önleme

- **Yayın öncesi denetim:** Yapılandırma değişikliklerini elle değil, Git'te gözden geçirilen Kustomize/Helm ile yapın; aynı yapılandırmayı bir test ortamında deneyin.
- **Uygulama:** Açılışta yapılandırmayı doğrulayıp **anlaşılır** bir hata yazın (`notes-api` örneği); bağımlılık açılışta yoksa çıkmak yerine yeniden deneyin ve readiness ile trafikten çekilin.
- **Probe tasarımı:** Liveness yalnızca sürecin kendisine baksın; yavaş açılan uygulamalara startup probe; readiness bağımlılıklara bakabilir.
- **Kaynaklar:** Bellek limitini ölçülmüş kullanıma göre koyun (`oc adm top pods`, izleme panoları); VPA önerileri (M32).
- **Image'lar:** Rastgele UID ile çalışan, 1024 üstü porta bağlanan image'lar (UBI tabanlı image'lar, M03).
- **Rollout güvenliği:** Readiness probe'u olan Deployment'larda hatalı sürüm eski Pod'ları kapatmaz; `progressDeadlineSeconds` ile takılan rollout'u fark edin.

## 13. İzleme önerileri

OpenShift 4.22'nin varsayılan `KubePodCrashLooping` uyarısı yalnızca platform projelerini (`openshift-.*|kube-.*|default` ad alanı ifadesi) kapsar (kaynak: <https://github.com/openshift/cluster-monitoring-operator/blob/release-4.22/assets/control-plane/prometheus-rule.yaml>, erişim 2026-12-08). Kullanıcı projeleri için kullanıcı iş yükü izlemesi açılmalı ve proje düzeyinde bir `PrometheusRule` yazılmalıdır (M24).

**PromQL (kube-state-metrics metrikleri):**

```text
# CrashLoopBackOff durumunda bekleyen container'lar
max_over_time(kube_pod_container_status_waiting_reason{reason="CrashLoopBackOff", namespace="PROJE"}[5m]) >= 1

# Son 15 dakikada yeniden başlatılan container'lar
increase(kube_pod_container_status_restarts_total{namespace="PROJE"}[15m]) > 0

# Son sonlanma nedeni OOMKilled olan container'lar
kube_pod_container_status_last_terminated_reason{reason="OOMKilled", namespace="PROJE"} == 1
```

**Uyarı önerisi:** İlk ifade 15 dakika boyunca doğruysa `warning`; üretim projelerinde kritik iş yükleri için `critical`. Uyarı açıklamasında bu runbook'a bağlantı verin. (İfadeler ve etiket adları hedef kümede doğrulanmalı; uyarı kurallarının yazımı M24'te.)

## 14. Eskalasyon kriterleri

Şu durumlarda olayı bir üst seviyeye (platform ekibi / cluster yöneticisi / uygulama sahibi) iletin:

- 15 dakika içinde kök neden cümlesi yazılamadıysa (SEV1–SEV2'de 5 dakika).
- Neden uygulama kodundaysa (N1, N3, N8'de sızıntı): **uygulama sahibine**; geçici çözüm olarak geri alma uygulanmışsa bunu belirtin.
- Birden çok projede veya aynı node'daki birçok Pod'da görülüyorsa (N10): **cluster yöneticisine**; node adını ve zaman aralığını verin.
- Bir platform bileşeni (`openshift-*`) etkileniyorsa: **cluster yöneticisine**; Red Hat desteği için `oc adm must-gather` çıktısı hazırlanır.
- Çözüm SCC değişikliği, kota artırımı veya cluster düzeyi bir ayar gerektiriyorsa: **cluster yöneticisine**, gerekçesiyle.

Eskalasyon notunda: belirti, etkilenen nesneler, zaman çizelgesi, çalıştırılan komutlar ve kanıt satırları, yapılan değişiklikler ve geri alma durumu.

## 15. Resmî kaynaklar

- OpenShift 4.22 — Investigating pod issues: `openshift/openshift-docs`, `enterprise-4.22`, `support/troubleshooting/investigating-pod-issues.adoc` (erişim: 2026-12-08)
- OpenShift 4.22 — Monitoring application health: `applications/application-health.adoc` (erişim: 2026-12-08)
- OpenShift 4.22 — Gathering data about your cluster (`oc adm inspect`, `must-gather`): `support/gathering-cluster-data.adoc` (erişim: 2026-12-08)
- `oc adm inspect` davranışı (tek nesne / ad alanı, Secret `data` çıkarma): <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/admin/inspect/resource.go>, `namespace.go`, `secret.go` (erişim: 2026-12-08)
- `oc status --suggest` "is crash-looping" metni: <https://github.com/openshift/oc/blob/release-4.22/pkg/helpers/graph/kubegraph/analysis/pod.go> (erişim: 2026-12-08)
- Varsayılan uyarı kuralları (`KubePodCrashLooping`): <https://github.com/openshift/cluster-monitoring-operator/blob/release-4.22/assets/control-plane/prometheus-rule.yaml> (erişim: 2026-12-08)
- Hazır olmayan Pod'un EndpointSlice'ta `ready: false` ile kalması: <https://github.com/kubernetes/kubernetes/blob/release-1.35/staging/src/k8s.io/endpointslice/reconciler.go> (erişim: 2026-12-08)
- `oc debug` kaynak kodu (kopya Pod davranışı, `--keep-*` bayrakları): <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/debug/debug.go> (erişim: 2026-12-08)
- Kubernetes — Pod lifecycle (container states, restart policy, back-off): <https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/> (erişim: 2026-12-08)
- Kubernetes — Debug running pods: <https://kubernetes.io/docs/tasks/debug/debug-application/debug-running-pod/> (erişim: 2026-12-08)
- kube-state-metrics Pod metrikleri: <https://github.com/kubernetes/kube-state-metrics/blob/main/docs/metrics/workload/pod-metrics.md> (erişim: 2026-12-08)

## 16. Eğitim kullanımı

| | |
|---|---|
| **Modül** | M08 (ilk karşılaşma: ders notu 5.10, LAB-08-03, LAB-08-06, LAB-08-07); M36 (ileri break-and-fix) |
| **Ortam** | ENV-00 Developer Sandbox veya ENV-01 OpenShift Local; öğrencinin kendi projesi. Paylaşımlı bir kümede yalnızca öğrenci başına ayrı projede |
| **Nasıl canlandırılır** | Rehberli: `notes-api`'nin hata anahtarları (`FAULT_MODE=crash`, geçersiz `LOG_LEVEL`) ve LAB-08-03'teki liveness/`OOMKilled` adımları. Gizli: `scripts/m08/break-and-fix.sh --apply` (LAB-08-07). Arıza tanımları ve cevaplar yalnızca `modules/M08-app-config-storage-troubleshooting/instructor/` altındadır |
| **Nasıl sıfırlanır** | `scripts/m08/break-and-fix.sh --delete` (yalnızca `course-lab=lab-08-07` etiketli nesneler); rehberli adımlar için ilgili labın Temizlik bölümü |
| **Sınırlar** | Node düzeyi adımlar (6.4) Sandbox'ta yapılamaz; ENV-01'de `kubeadmin` ile eğitmen demosu olarak gösterilebilir. Arıza senaryoları yalnızca izole lab projelerinde çalıştırılır |
