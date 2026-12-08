# LAB-07-05 — Rollout, Rollback ve Ölçekleme

Bu labda LAB-07-04'te build ettiğiniz `notes-api` uygulamasını iki kopyaya çıkarır, ikinci bir terminalde sürekli istek gönderirken yeni bir sürüm (`v2`) yayımlarsınız. Sonra bilerek bozuk bir sürüm yayımlar, rollout'un takıldığını ve kullanıcıların bundan etkilenmediğini görür, `oc rollout undo` ile geri dönersiniz. Son olarak ölçeklemenin revizyon oluşturmadığını gösterirsiniz.

| | |
|---|---|
| **Modül** | M07 — Uygulama Dağıtımı |
| **Seviye** | Seviye 1 |
| **Süre** | ~35 dk |
| **Uyumlu ortamlar** | ENV-00 Developer Sandbox · ENV-01 OpenShift Local (GCP RHEL 10.3 VM) |
| **Gerekli yetki** | developer (kendi projeniz) |
| **Öğrenci başına ortam** | Kendi Sandbox projesi veya kendi OpenShift Local'ı; **iki terminal** |
| **Doğrulama durumu** | DOCUMENTED |

## Amaç

Bu lab sonunda:

- Bir Deployment'ı `oc scale` ile **ölçekleyebilecek** ve ölçeklemenin revizyon oluşturmadığını **açıklayabileceksiniz**.
- `oc set env` ile yeni bir sürüm **yayımlayabilecek**, `oc rollout status` ve `oc rollout history` ile **izleyebileceksiniz**.
- Bozuk bir sürümde rollout'un neden takıldığını ve kullanıcıların neden etkilenmediğini `maxSurge`/`maxUnavailable` ile **açıklayabileceksiniz**.
- `CrashLoopBackOff` durumundaki bir Pod'un nedenini `oc logs --previous` ile **bulabileceksiniz**.
- `oc rollout undo` ile önceki sürüme **dönebilecek** ve dönüşün Pod şablonunun tamamını geri aldığını **gösterebileceksiniz**.

## Seviye & Süre

- **Seviye:** Seviye 1 · **Tür:** rehberli
- **Hazırlık:** 5 dk · **Uygulama:** ~25 dk · **Temizlik:** 5 dk · challenge (isteğe bağlı) 15 dk

## Ön Koşullar

- [ ] Ders notunun 5.9 bölümünü ve 5.10.1'i okudunuz.
- [ ] LAB-07-04 tamamlandı ve temizlenmedi: `notes-api` Deployment'ı, Service'i, `notes-api` edge Route'u ve `notes-api:v1` etiketi var.
- [ ] İki terminal açabiliyorsunuz (ENV-01'de VM'e iki ayrı SSH oturumu).
- [ ] Ön kontrol:

```bash
oc whoami
oc project -q
oc get deployment,route notes-api
oc get istag notes-api:v1
oc set env deployment/notes-api --list
```

**Açıklama:** Son komut Deployment'taki ortam değişkenlerini listeler. Bu labın başında `APP_VERSION` ve `FAULT_MODE` **tanımlı olmamalıdır** (çıktıda yalnızca `# deployments/notes-api, container notes-api` başlığı). Tanımlıysa `oc set env deployment/notes-api APP_VERSION- FAULT_MODE-` ile kaldırın.

**Hızlı kurulum (LAB-07-04'ü yapmadıysanız):**

```bash
oc new-app python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api
oc logs -f bc/notes-api
oc rollout status deployment/notes-api --timeout=180s
oc create route edge notes-api --service=notes-api --insecure-policy=Redirect
oc tag notes-api:latest notes-api:v1
```

**Açıklama:** LAB-07-04'ün Adım 2, 3, 5 ve 6'sının özetidir. Builder etiketi yoksa LAB-07-04 Adım 2'deki yedek komutu kullanın. ENV-01'de önce `oc new-project lab07-notes` (veya `oc project lab07-notes`) çalıştırın.

## Uyumlu Ortamlar

| Ortam | Durum | Bilinen kısıtlar |
|---|---|---|
| ENV-00 — Developer Sandbox | DOCUMENTED | Kopya sayısı kotayı tüketir; 3'ü aşmayın. İkinci terminal kendi bilgisayarınızda; Windows için PowerShell döngüsü verilmiştir. |
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Her iki terminal de VM'e bağlı SSH oturumu. Adımlar GCP VM'de prova edilecek. |

## Senaryo

`notes-api` canlıda. Ürün ekibi `v2`'yi istiyor; şirket kuralı "yayın sırasında kullanıcı hata görmeyecek". Ertesi gün bir geliştirici açılışta çöken bir sürüm gönderiyor. Bu labda hem başarılı hem başarısız bir yayını, kullanıcı gözünden (döngüdeki `curl`) ve operatör gözünden (`oc rollout`) aynı anda izleyecek ve geri dönüşü yapacaksınız.

```mermaid
flowchart LR
    R1["rev: v1<br/>(LAB-07-04)"] --> R2["rev: + readiness probe"] --> R3["rev: APP_VERSION=v2"] --> R4["rev: v3 + FAULT_MODE=crash<br/>(takılır)"]
    R4 -.->|"oc rollout undo"| R5["rev: v2 şablonu<br/>yeni numarayla"]
```

Değiştirilecekler: `notes-api` Deployment'ının kopya sayısı, readiness probe'u ve ortam değişkenleri. Yeni nesne oluşturulmaz.

---

## Adımlar

### Adım 1 — İki kopyaya çıkın ve hazır olma kontrolü ekleyin

```bash
oc scale deployment/notes-api --replicas=2
oc set probe deployment/notes-api --readiness --get-url=http://:8080/readyz --period-seconds=2
oc annotate deployment/notes-api kubernetes.io/change-cause="readiness probe /readyz" --overwrite
oc rollout status deployment/notes-api --timeout=180s
oc get pods -l deployment=notes-api -o wide
```

**Açıklama:**

- `oc scale --replicas=2`: Kopya sayısını 2 yapar. Yayın sırasında en az bir kopyanın çalışmaya devam etmesi için gereklidir.
- `oc set probe … --readiness --get-url=http://:8080/readyz`: Pod şablonuna bir hazır olma kontrolü (readiness probe) ekler. Kubelet her 2 saniyede bir (`--period-seconds=2`) Pod'un kendi IP'sinde `8080/readyz` adresini ister; `200` dönene kadar Pod "hazır" sayılmaz ve Service'e eklenmez. Bu, kesintisiz yayının ön koşuludur (ders notu 5.10.1; probe'lar M08'de ayrıntılı).
- `oc annotate … kubernetes.io/change-cause=…`: Bu değişikliğin nedenini kaydeder; `oc rollout history`'nin `CHANGE-CAUSE` sütununda görünür.
- `-l deployment=notes-api`: `oc new-app`, Deployment'ın Pod seçicisine ve Pod şablonuna `deployment=<ad>` etiketini koyar (`openshift/oc` `release-4.22`, `pkg/helpers/newapp/app/app.go`); bu etiket yalnızca bu Deployment'ın Pod'larını seçer. Deployment'ı başka bir yolla oluşturduysanız ve liste boş gelirse bu labın her yerinde `-l app=notes-api` kullanın.

**Örnek çıktı (`oc get pods`):**

```text
NAME                         READY   STATUS    RESTARTS   AGE   IP            NODE
notes-api-6f8b9c7d4b-7hx2m   1/1     Running   0          40s   10.217.0.81   crc
notes-api-6f8b9c7d4b-q9lzt   1/1     Running   0          25s   10.217.0.82   crc
```

**Doğrulama:** İki Pod `1/1 Running`. Probe eklemek Pod şablonunu değiştirdiği için yeni bir revizyon oluştu; ölçekleme oluşturmadı. Kontrol edin:

```bash
oc rollout history deployment/notes-api
```

### Adım 2 — İkinci terminalde trafik döngüsünü başlatın

**İkinci terminali** açın. Değişkenler terminale özgü olduğu için yeniden tanımlayın ve döngüyü başlatın.

**bash / zsh (ENV-01 VM'i, macOS, Linux):**

```bash
CURL_OPTS=()
NOTES_HOST=$(oc get route notes-api -o jsonpath='{.spec.host}')
while true; do
  out=$(curl "${CURL_OPTS[@]}" -s -m 2 -w ' %{http_code}' "https://$NOTES_HOST/api/version")
  echo "$(date +%T) ${out##* } $(echo "$out" | grep -o '"version": *"[^"]*"') $(echo "$out" | grep -o '"hostname": *"[^"]*"')"
  sleep 1
done
```

ENV-01'de ilk satırı `CURL_OPTS=(-k --connect-to ::127.0.0.1:)` olarak yazın.

**Açıklama:**

- `while true; do … done`: Siz durdurana kadar (Ctrl+C) her saniye bir istek gönderir.
- `-m 2`: Bir isteği en çok 2 saniye bekler; asılı kalan istekler döngüyü durdurmaz.
- `-w ' %{http_code}'`: Yanıt gövdesinin sonuna bir boşluk ve HTTP durum kodunu ekler. `${out##* }` bu son parçayı (durum kodunu) ayırır.
- `grep -o '"version": *"[^"]*"'`: Yanıttan yalnızca sürüm alanını, ikinci `grep` yanıt veren Pod'un adını çıkarır.

**PowerShell (ENV-00, Windows):**

```powershell
$NotesHost = oc get route notes-api -o jsonpath='{.spec.host}'
while ($true) {
  $out = curl.exe -s -m 2 -w " %{http_code}" "https://$NotesHost/api/version"
  "{0} {1}" -f (Get-Date -Format HH:mm:ss), $out
  Start-Sleep -Seconds 1
}
```

**Açıklama:** PowerShell'de `curl` bir takma ad olabileceği için gerçek programı `curl.exe` ile çağırırsınız. Döngü her turda yanıtın tamamını (JSON + durum kodu) yazar.

**Örnek çıktı (bash):**

```text
10:41:02 200 "version": "v1" "hostname": "notes-api-6f8b9c7d4b-7hx2m"
10:41:03 200 "version": "v1" "hostname": "notes-api-6f8b9c7d4b-q9lzt"
10:41:04 200 "version": "v1" "hostname": "notes-api-6f8b9c7d4b-7hx2m"
```

**Doğrulama:** Her saniye bir `200` satırı; iki farklı `hostname` görüyorsunuz (istekler iki Pod'a dağılıyor). Bu terminali lab boyunca açık bırakın ve **birinci terminale** dönün.

### Adım 3 — Yeni sürümü yayımlayın (`v2`)

```bash
oc set env deployment/notes-api APP_VERSION=v2
oc annotate deployment/notes-api kubernetes.io/change-cause="APP_VERSION=v2" --overwrite
oc rollout status deployment/notes-api --timeout=180s
```

**Açıklama:**

- `oc set env … APP_VERSION=v2`: Pod şablonuna bir ortam değişkeni ekler. Uygulama `/api/version`'da bu değeri gösterir (`applications/notes-app/README.md` bölüm 4). Şablon değiştiği için yeni bir revizyon ve kademeli bir geçiş (rolling update) başlar.
- `oc rollout status`: Geçiş bitene kadar ilerlemeyi yazar.

> **Not:** Gerçek bir sürüm değişikliği yeni bir image ile gelir (yeni build). Burada süreyi kısaltmak için sürümü ortam değişkeniyle değiştirirsiniz; Deployment için ikisi de aynı şeydir: Pod şablonu değişir, yeni revizyon oluşur. Kodla sürüm değiştirmek LAB-07-04 Challenge 2'de.

**İkinci terminali izleyin:** Bir süre `v1` ve `v2` satırları karışık gelir, sonra yalnızca `v2` kalır. Hiç `200` dışında kod görmemelisiniz.

**Örnek çıktı (ikinci terminal):**

```text
10:43:10 200 "version": "v1" "hostname": "notes-api-6f8b9c7d4b-q9lzt"
10:43:11 200 "version": "v2" "hostname": "notes-api-5d7c8f9b6c-r4ntk"
10:43:12 200 "version": "v1" "hostname": "notes-api-6f8b9c7d4b-q9lzt"
10:43:13 200 "version": "v2" "hostname": "notes-api-5d7c8f9b6c-r4ntk"
10:43:15 200 "version": "v2" "hostname": "notes-api-5d7c8f9b6c-m8wfd"
```

Geçmişe ve ReplicaSet'lere bakın:

```bash
oc rollout history deployment/notes-api
oc get rs -l deployment=notes-api
```

**Açıklama:** `oc get rs` her revizyonun ReplicaSet'ini gösterir. Güncel olanın `DESIRED` değeri 2, eskilerinki 0'dır; eski ReplicaSet'ler geri dönüş için saklanır (ders notu 5.9.1).

**Örnek çıktı:**

```text
deployment.apps/notes-api
REVISION  CHANGE-CAUSE
1         <none>
2         <none>
3         <none>
4         readiness probe /readyz
5         APP_VERSION=v2
NAME                   DESIRED   CURRENT   READY   AGE
notes-api-5d7c8f9b6c   2         2         2       1m
notes-api-5f6b7c8d9    0         0         0       35m
notes-api-6f8b9c7d4b   0         0         0       6m
notes-api-7c9d5b8f6d   0         0         0       32m
notes-api-84c6d9f7b5   0         0         0       14m
```

Revizyon numaraları LAB-07-04'te kaç build yaptığınıza göre sizde farklı olabilir. Örnekte revizyon 1, `oc new-app`'in yer tutucu image'lı (`" "`) şablonudur ve hiç Pod üretmemiştir (LAB-07-04 Adım 7); 2 ve 3 iki build'in image'larıdır. Hızlı kurulumu kullandıysanız (tek build) numaralar bir eksik olur.

**Doğrulama:** İkinci terminalde yalnızca `v2` ve `200`; geçmişte `APP_VERSION=v2` satırı.

**Düşünün:** Kopya sayısı 2 iken varsayılan `maxSurge` (%25 → yukarı yuvarlanır → 1) ve `maxUnavailable` (%25 → aşağı yuvarlanır → 0) ne demek? Geçiş sırasında aynı anda en çok kaç Pod vardı, en az kaçı hazırdı? (Ders notu 5.10.1.)

### Adım 4 — Bozuk bir sürüm yayımlayın

Şimdi açılışta çöken bir sürümü yayımlayacaksınız. Uygulamadaki `FAULT_MODE=crash` ayarı, süreci açılışta bilerek kapatır (`applications/notes-app/README.md` bölüm 10). Değişikliği ve nedenini **tek bir** revizyonda toplamak için Deployment'ı önce duraklatın:

```bash
oc rollout pause deployment/notes-api
oc set env deployment/notes-api APP_VERSION=v3 FAULT_MODE=crash
oc annotate deployment/notes-api kubernetes.io/change-cause="APP_VERSION=v3 FAULT_MODE=crash" --overwrite
oc rollout resume deployment/notes-api
oc rollout status deployment/notes-api --timeout=60s
```

**Açıklama:**

- `oc rollout pause`: Deployment'ı duraklatır; şablon değişiklikleri birikir ama rollout başlamaz.
- `oc set env … APP_VERSION=v3 FAULT_MODE=crash`: İki değişkeni birden değiştirir.
- `oc rollout resume`: Birikmiş değişiklikleri **tek** bir rollout ile uygular.
- `oc rollout status --timeout=60s`: 60 saniye bekler. Yeni Pod hiç hazır olmayacağı için komut zaman aşımıyla **başarısız** olur. Bu beklenen sonuçtur.

**Örnek çıktı:**

```text
deployment.apps/notes-api paused
deployment.apps/notes-api updated
deployment.apps/notes-api annotated
deployment.apps/notes-api resumed
Waiting for deployment "notes-api" rollout to finish: 1 out of 2 new replicas have been updated...
error: timed out waiting for the condition
```

Durumu inceleyin:

```bash
oc get pods -l deployment=notes-api
oc get deployment notes-api
```

**Örnek çıktı:**

```text
NAME                         READY   STATUS             RESTARTS      AGE
notes-api-5d7c8f9b6c-m8wfd   1/1     Running            0             4m
notes-api-5d7c8f9b6c-r4ntk   1/1     Running            0             4m
notes-api-9b4f6d8c7a-zt5qp   0/1     CrashLoopBackOff   3 (20s ago)   75s
NAME        READY   UP-TO-DATE   AVAILABLE   AGE
notes-api   2/2     1            2           30m
```

**İkinci terminali izleyin:** Hâlâ yalnızca `v2` ve `200` geliyor. Kullanıcılar bozuk sürümü **hiç görmedi**.

**Neden?** Kopya sayısı 2 iken `maxUnavailable` 0'dır: yeni bir Pod hazır olmadan hiçbir eski Pod kapatılmaz. `maxSurge` 1 olduğu için yalnızca bir yeni Pod açıldı; o da hiç hazır olmadığı için Service'e eklenmedi ve geçiş orada durdu. Deployment bu durumda kendiliğinden geri dönmez; varsayılan 600 saniye (`progressDeadlineSeconds`) sonra `Progressing` koşulunu `False` (`ProgressDeadlineExceeded`) yapar ve bekler. Karar sizindir.

Çöken Pod'un nedenini bulun. Pod adını yukarıdaki listeden (`CrashLoopBackOff` olan) kopyalayın:

```bash
oc logs <POD_ADI> --previous
oc describe pod <POD_ADI> | grep -A4 'Last State'
```

**Açıklama:** `CrashLoopBackOff`, container'ın tekrar tekrar başlayıp kapandığını ve kubelet'in yeniden başlatmalar arasında giderek daha uzun beklediğini söyler. `oc logs --previous` bir önceki (çöken) çalıştırmanın logunu gösterir; şu anki çalıştırma henüz bir şey yazmamış olabilir. `oc describe pod` çıktısındaki `Last State: Terminated` bölümü çıkış kodunu verir.

**Örnek çıktı:**

```text
2026-12-08 10:46:31,402 ERROR notes_api: FAULT_MODE=crash: exiting on purpose to simulate a broken release
    Last State:     Terminated
      Reason:       Error
      Exit Code:    3
```

Uygulama loglarını `ZAMAN DÜZEY KAYDEDİCİ: MESAJ` biçiminde yazar (`applications/notes-app/api/notes_api/app.py`, `configure_logging`); zaman damgası sizde farklıdır, önemli olan `ERROR notes_api:` önekinden sonraki metindir. Bu satırın öncesinde gunicorn'un açılış satırları da görünebilir.

**Doğrulama:** Yeni Pod `CrashLoopBackOff`; logda neden yazıyor; ikinci terminalde kesinti yok.

### Adım 5 — Geri dönün

```bash
oc rollout undo deployment/notes-api
oc rollout status deployment/notes-api --timeout=120s
oc get pods -l deployment=notes-api
oc set env deployment/notes-api --list
oc rollout history deployment/notes-api
```

**Açıklama:**

- `oc rollout undo`: Bir önceki revizyonun (`APP_VERSION=v2`) **Pod şablonunun tamamına** döner: hem `APP_VERSION=v2` hem de `FAULT_MODE`'un olmaması. Çöken Pod silinir.
- `oc set env --list`: Şu anki değişkenleri gösterir; `APP_VERSION=v2` olmalı, `FAULT_MODE` olmamalı.
- `oc rollout history`: Geri dönüş **yeni bir revizyon numarası** alır; döndüğünüz eski numara listeden kalkar (ders notu 5.9.2).

**Örnek çıktı (`oc set env --list` ve `oc rollout history`):**

```text
# deployments/notes-api, container notes-api
APP_VERSION=v2
deployment.apps/notes-api
REVISION  CHANGE-CAUSE
1         <none>
2         <none>
3         <none>
4         readiness probe /readyz
6         APP_VERSION=v3 FAULT_MODE=crash
7         APP_VERSION=v2
```

Örnekte `v2` revizyonu 5 iken undo ile 7 numarayı aldı; 5 listeden kalktı. `oc rollout undo`, döndüğü ReplicaSet'in annotation'larını (`kubernetes.io/change-cause` dahil) Deployment'a kopyaladığı için son satırda `APP_VERSION=v2` yazar (kubectl `rollback.go`).

`CHANGE-CAUSE` sütununda son satırda hangi metni gördüğünüzü not edin; beklenen `APP_VERSION=v2`'dir.

**Doğrulama:** İki Pod `1/1 Running`; değişkenler `v2`'nin değerleri; ikinci terminalde baştan sona `200`.

> **Not:** Bu labdaki geri dönüş image değiştirmedi (bütün revizyonlar aynı image'ı kullanıyor), bu yüzden image tetikleyicisi devreye girmedi. Farklı image'lı bir revizyona dönmenin tuzağını Challenge 1'de inceleyeceksiniz (ders notu 5.8.4, Uyarı).

### Adım 6 — Ölçekleyin ve revizyon oluşmadığını gösterin

```bash
oc scale deployment/notes-api --replicas=3
oc rollout status deployment/notes-api --timeout=120s
oc get endpointslices -l kubernetes.io/service-name=notes-api
oc rollout history deployment/notes-api
```

**Açıklama:** `oc scale` yalnızca `spec.replicas`'ı değiştirir. Yeni Pod hazır olunca Service'in `EndpointSlice`'ına eklenir (`ENDPOINTS` sütununda üç IP) ve ikinci terminalde üçüncü bir `hostname` görünmeye başlar. `oc rollout history` çıktısı Adım 5'tekiyle **aynıdır**: ölçekleme revizyon oluşturmaz.

**Örnek çıktı (`oc get endpointslices`):**

```text
NAME              ADDRESSTYPE   PORTS   ENDPOINTS                             AGE
notes-api-5kz8w   IPv4          8080    10.217.0.85,10.217.0.86,10.217.0.90   32m
```

Geri indirin:

```bash
oc scale deployment/notes-api --replicas=2
```

**Doğrulama:** Üç uç nokta görüldü; revizyon listesi değişmedi; geri 2 kopya.

---

## Doğrulama

| Kontrol | Komut | Beklenen |
|---|---|---|
| Kopya sayısı | `oc get deployment notes-api` | `2/2` |
| Ortam değişkenleri | `oc set env deployment/notes-api --list` | `APP_VERSION=v2`, `FAULT_MODE` yok |
| Geçmiş | `oc rollout history deployment/notes-api` | `v2`, bozuk sürüm ve geri dönüş satırları |
| Kesintisizlik | İkinci terminal | Yayın, bozuk sürüm ve geri dönüş boyunca yalnızca `200` |
| Neden bulma | `oc logs <POD> --previous` (Adım 4) | `… ERROR notes_api: FAULT_MODE=crash: exiting on purpose …` |
| Notlar | Defteriniz | Adım 3'teki "Düşünün" sorusunun yanıtı |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `oc get pods -l deployment=notes-api` boş | Deployment `oc new-app` ile oluşturulmadı (Pod'larda bu etiket yok) veya yanlış projedesiniz | `oc project -q`; `-l app=notes-api` kullanın |
| İkinci terminalde `curl: (6) Could not resolve host` veya boş `NOTES_HOST` | Değişkenler ikinci terminalde tanımlı değil veya yanlış projedesiniz | Adım 2'deki ilk iki satırı çalıştırın; `oc project -q` |
| İkinci terminalde `000` | ENV-01'de `CURL_OPTS` eksik veya istek 2 saniyeyi aştı | ENV-01 `CURL_OPTS`'unu kullanın; Pod'ların durumuna bakın |
| `v2` yayınında birkaç `503`/`000` | Readiness probe yok veya yanlış (Adım 1 atlandı) | `oc describe deployment notes-api \| grep -i readiness` |
| `oc set env` yaptım ama rollout başlamıyor | Deployment duraklatılmış (`pause` sonrası `resume` unutuldu) | `oc rollout resume deployment/notes-api` |
| `oc logs <POD> --previous` → `previous terminated container … not found` | Container henüz bir kez bile kapanmadı veya Pod adı yanlış | Birkaç saniye bekleyin; Pod adını yeniden kopyalayın |
| `oc rollout undo` sonrası `FAULT_MODE` hâlâ var | Bozuk sürümü iki ayrı revizyonda yaptınız (`pause` olmadan); undo yalnızca bir adım geri gitti | `oc rollout history` ile `APP_VERSION=v2` revizyonunu bulun; `oc rollout undo deployment/notes-api --to-revision=N` |
| `oc scale` → `exceeded quota` (ENV-00) | Kota dolu | Diğer uygulamaları silin; 3 yerine 2 ile devam edin |

## Temizlik

1. **İkinci terminaldeki döngüyü** Ctrl+C ile durdurun.

2. **LAB-07-06 ve LAB-07-07'ye devam edecekseniz** `notes-api`'yi silmeyin; kotadan tasarruf için tek kopyaya indirin:

```bash
oc project -q
oc scale deployment/notes-api --replicas=1
```

**Açıklama:** LAB-07-06 aynı image ile iki yeni Deployment açar; ENV-00'da kotanızı korumak için `notes-api`'yi küçültürsünüz. Probe ve `APP_VERSION=v2` kalabilir; LAB-07-07 başında sıfırlanacak.

3. **M07'yi burada bitiriyorsanız:** LAB-07-04'ün Temizlik bölümünü uygulayın (`oc delete deployment,service,buildconfig,imagestream -l app=notes-api` ve `oc delete route notes-api`).

**Temizliği doğrulama:** Devam ediyorsanız `oc get deployment notes-api` → `1/1`; bitiriyorsanız `oc get all,buildconfig,imagestream,route -l app=notes-api` → `No resources found`.

## Challenge

1. **Farklı image'lı revizyona dönmek.** `oc rollout history deployment/notes-api` ile LAB-07-04'teki **ilk** build'in revizyonunu bulun. Numarayı tahmin etmeyin: her revizyonun image'ını `--revision=N` ile okuyun; aradığınız revizyonun image'ı bir digest'tir ve şimdikinden farklıdır. Revizyon 1'in image'ı boştur (`oc new-app`'in yer tutucusu, LAB-07-04 Adım 7); ona dönmek Pod üretmez. `oc rollout undo deployment/notes-api --to-revision=N` yapın ve birkaç dakika boyunca `oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'` ile image alanını izleyin. Image eski digest'te kalıyor mu, yoksa tetikleyici onu `notes-api:latest`'e geri mi yazıyor? Kalıcı olarak eski image'da kalmak için ne yapmanız gerekir? Probe'a ve `APP_VERSION`'a ne oldu?
2. **Hesap.** `replicas: 10` ve varsayılan ayarlarla bir geçişte aynı anda en çok kaç Pod olur, en az kaçı hazır kalır? `maxSurge: 0, maxUnavailable: 0` neden geçersizdir?
3. **Hazır olmayan sürüm.** Bu kez `FAULT_MODE=readiness` ile bir sürüm yayımlayın. Pod'lar hangi durumda (`STATUS`, `READY`)? `CrashLoopBackOff`'tan farkı nedir? Kullanıcılar etkilendi mi? Geri dönün.
4. **Yeniden başlatma.** `oc rollout restart deployment/notes-api` ile bütün Pod'ları yeniden başlatın. Yeni revizyon oluştu mu? Şablonda ne değişti?

**İpucu 1:** `for r in 1 2 3; do echo "rev $r"; oc rollout history deployment/notes-api --revision=$r | grep -i image; done`. Ders notu 5.8.4 Uyarı; `oc set triggers deployment/notes-api --from-image=notes-api:latest -c notes-api --manual`. **İpucu 2:** Yuvarlama yönlerine dikkat. **İpucu 3:** `oc get pods` ve `oc describe pod` olayları; `oc get endpointslices`. **İpucu 4:** `oc rollout history --revision=N` ile son iki şablonu karşılaştırın; `kubectl.kubernetes.io/restartedAt`.

(Çözüm: `instructor/challenge-solutions.md`)

## Eğitmen Notu

- **Süre dağılımı:** Adım 1 ~5 dk, Adım 2 ~5 dk, Adım 3 ~5 dk, Adım 4 ~7 dk, Adım 5 ~4 dk, Adım 6 ~3 dk, temizlik ~2 dk.
- **İki terminal düzeni:** Sınıfta ekranı ikiye bölün (sol: komutlar, sağ: döngü). Öğrencilerin de aynısını yapmasını isteyin; labın değeri döngüde "hiç kesinti olmadığını" görmektir.
- **En çok takılınan yer:** İkinci terminalde değişkenleri tanımlamamak; Adım 4'te `oc rollout status`'un hata vermesini "lab bozuldu" sanmak. Önceden söyleyin: "Bu hata beklenen sonuçtur."
- **Vurgulanacak noktalar:** (1) Ölçekleme revizyon değildir. (2) Readiness probe olmadan "kesintisiz" geçiş yoktur. (3) Deployment bozuk sürümde kendiliğinden geri dönmez; durur ve bekler. (4) Undo tüm şablonu geri alır. (5) Değişiklik nedenini (`change-cause`) yazma alışkanlığı.
- **Sınıfa sorular:** "Kopya sayısı 1 olsaydı Adım 4'te kullanıcılar etkilenir miydi?" "Undo sonrası `v2` neden eski numarasında kalmadı da yeni bir numara aldı?" "Revizyon 1 neden hiç Pod üretmedi?" Yanıtlar: `instructor/notes.md` bölüm 4 ve `instructor/challenge-solutions.md`.
- **Kapsam notu:** Probe türleri ve `CrashLoopBackOff` sorun giderme ayrıntısı M08'de; burada yalnızca gözlem.
- Ayrıntılı zaman planı ve demo (D5): `instructor/notes.md`, `instructor/demo-script.md`.

## Doğrulama Durumu

| Alan | Değer |
|---|---|
| Durum | `DOCUMENTED` |
| Tarih | 2026-12-08 |
| Ortam | — (henüz çalıştırılmadı; hedef: ENV-00 ve ENV-01, OpenShift Local 2.64.0 / OpenShift 4.22.14) |
| Ürün sürümleri | `apps/v1` Deployment; `notes-api` (`applications/notes-app/api`, `DEFAULT_APP_VERSION` `v1`) |
| Kanıt | — (`evidence/LAB-07-05/` henüz yok) |
| Statik kontrol | `oc set probe` bayrakları `openshift/oc` `release-4.22` kaynağından; `maxSurge`/`maxUnavailable` varsayılanları ve yuvarlama belgeden; `FAULT_MODE=crash` davranışı (çıkış kodu 3 ve log satırı) uygulama kaynağından doğrulandı |
| Açık engeller | Bütün çıktılar örnektir. Doğrulanmalı: revizyon numaralarının canlı ortamdaki sırası (yer tutucu revizyon 1 dahil); Challenge 1'de tetikleyicinin eski image'ı geri yazma süresi; Sandbox kotasının 3 kopyaya yetmesi. Kaynakla kapandı: `deployment=notes-api` etiketi (`oc` `app.go`); undo sonrası `CHANGE-CAUSE`'un `APP_VERSION=v2` olması (kubectl `rollback.go`); tetikleyicinin farklı image'ı geri yazması (`openshift-controller-manager` image trigger; belge `images-triggering-updates-imagestream-changes-kubernetes-about.adoc`) |

## Kaynaklar

- Rolling stratejisi, `maxSurge`/`maxUnavailable`: `openshift/openshift-docs`, `enterprise-4.22`, `modules/deployments-rolling-strategy.adoc` — 2026-12-08
- Geri dönüş ve ölçekleme: `modules/deployments-rolling-back.adoc`, `modules/deployments-scaling-manually.adoc` — 2026-12-08
- `oc rollout`, `oc set probe`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/rollout/rollout.go>, <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/probe.go> — 2026-12-08
- Deployment ilerleme süresi (`progressDeadlineSeconds`): <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#progress-deadline-seconds> — 2026-12-08
- `oc new-app`'in `deployment=<ad>` seçicisi ve yer tutucu image'ı (`" "`): <https://github.com/openshift/oc/blob/release-4.22/pkg/helpers/newapp/app/app.go> — 2026-12-08
- `rollout undo`'nun hedef ReplicaSet annotation'larını kopyalaması: <https://github.com/kubernetes/kubectl/blob/master/pkg/polymorphichelpers/rollback.go> — 2026-12-08
- Image tetikleyicisinin container image'ı değişince ImageStreamTag'in image'ını geri yazması: <https://github.com/openshift/openshift-controller-manager/blob/release-4.22/pkg/image/trigger/annotations/annotations.go>; `modules/images-triggering-updates-imagestream-changes-kubernetes-about.adoc` — 2026-12-08
- Uygulama: [`applications/notes-app/README.md`](../../../applications/notes-app/README.md), bölüm 4 ve 10; log biçimi `applications/notes-app/api/notes_api/app.py` (`configure_logging`)
