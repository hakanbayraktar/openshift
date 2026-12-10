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
| ENV-01 — OpenShift Local, GCP RHEL 10.3 VM | DOCUMENTED | Her iki terminal de VM'e bağlı SSH oturumu. Adımlar GCP VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0); ikinci terminal provada arka planda çalışan aynı döngüyle taklit edildi. |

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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `oc get pods`):**

```text
NAME                         READY   STATUS        RESTARTS   AGE     IP             NODE   NOMINATED NODE   READINESS GATES
notes-api-5bc55857c8-dlj2c   1/1     Terminating   0          3m15s   10.217.0.117   crc    <none>           <none>
notes-api-6c65b95986-d2zrg   1/1     Running       0          3s      10.217.0.121   crc    <none>           <none>
notes-api-6c65b95986-xmt4c   1/1     Running       0          5s      10.217.0.120   crc    <none>           <none>
```

`oc rollout status` bittiği anda eski Pod henüz kapanıyor olabilir (`Terminating`); birkaç saniye sonra listede yalnızca iki yeni Pod kalır.

**Doğrulama:** İki Pod `1/1 Running`. Probe eklemek Pod şablonunu değiştirdiği için yeni bir revizyon oluştu; ölçekleme oluşturmadı. Kontrol edin:

```bash
oc rollout history deployment/notes-api
```

![LAB-07-05 Adım 1: iki kopya ve readiness probe](images/LAB-07-05-adim-1.png)

**Görüntüde neye bakmalısınız?** (Tekrarlanan `Waiting for …` satırları teke indirildi.)

1. **1 numaralı çerçeve** — `probes updated`: Readiness probe Pod şablonuna eklendi.
2. **2 numaralı çerçeve** — `successfully rolled out`: Şablon değiştiği için kademeli bir geçiş yapıldı ve bitti.
3. **3 numaralı çerçeve** — İki yeni `notes-api-6c65b95986-…` Pod'u `Running`; eski Pod `Terminating`.
4. **4 numaralı çerçeve** — Revizyon `4 readiness probe /readyz`: Probe yeni revizyon oluşturdu; `oc scale` oluşturmadı (1–3, LAB-07-04'ten).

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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; bash, ENV-01):**

```text
14:12:13 000  
14:12:14 200 "version": "v1" "hostname": "notes-api-6c65b95986-d2zrg"
14:12:15 200 "version": "v1" "hostname": "notes-api-6c65b95986-d2zrg"
14:12:16 200 "version": "v1" "hostname": "notes-api-6c65b95986-xmt4c"
```

Provada döngü, Adım 1'in eski Pod'u kapanırken başlatıldı; ilk istek 2 saniyede yanıt alamadı (`000`). Döngüyü Adım 1'deki eski Pod gittikten sonra başlatırsanız bu satırı görmezsiniz.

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

**İkinci terminali izleyin:** `v1` satırları `v2`'ye döner (iki kopyada geçiş birkaç saniye sürer; `v1` ve `v2` satırlarını karışık da görebilirsiniz). Hazır olmayan Pod'a istek gönderilmez; yine de bir eski Pod kapanırken tek tük bir istek yanıtsız kalabilir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; ikinci terminal):**

```text
14:12:19 200 "version": "v1" "hostname": "notes-api-6c65b95986-xmt4c"
14:12:20 200 "version": "v1" "hostname": "notes-api-6c65b95986-d2zrg"
14:12:21 200 "version": "v2" "hostname": "notes-api-86d8db69fb-6nqft"
14:12:22 200 "version": "v2" "hostname": "notes-api-86d8db69fb-6nqft"
14:12:25 000  
14:12:26 200 "version": "v2" "hostname": "notes-api-86d8db69fb-zrvkn"
14:12:27 200 "version": "v2" "hostname": "notes-api-86d8db69fb-zrvkn"
```

> **Prova gözlemi:** Geçiş 4 saniyede bitti (`oc set env` 14:12:19, `rollout status` 14:12:23). Bu sırada bir istek 2 saniyelik süre sınırında yanıt alamadı (`14:12:25 000`; satırlar arasındaki 3 saniyelik boşluk bekleyen isteğin süresidir). İstek tam o anda kapatılan eski Pod'a gitmiş görünüyor: router'ın uç nokta listesi Pod'un kapanmasından biraz sonra güncellenir. Readiness probe yeni Pod'u hazır olmadan trafiğe almamayı sağlar; eski Pod'un kapanırken yeni istek almamasını ise sağlamaz. Bunun çözümü (zarif kapanma, `preStop` beklemesi) M08'in konusudur. Kendi denemenizde hiç `000` görmeyebilirsiniz veya bir tane görebilirsiniz; ikisi de bu düzende beklenen sonuçtur.

![LAB-07-05 Adım 2-3: ikinci terminalde v1'den v2'ye geçiş](images/LAB-07-05-adim-2-3-dongu.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `14:12:13 000`: Döngünün ilk isteği, Adım 1'in eski Pod'u kapanırken gitti.
2. **2 numaralı çerçeve** — `14:12:20` → `14:12:21`: `v1`'den `v2`'ye geçiş; `hostname` yeni ReplicaSet'in (`86d8db69fb`) Pod'unu gösteriyor.
3. **3 numaralı çerçeve** — `14:12:25 000`: Geçişte eski Pod kapanırken yanıtsız kalan tek istek (Prova gözlemi).

Geçmişe ve ReplicaSet'lere bakın:

```bash
oc rollout history deployment/notes-api
oc get rs -l deployment=notes-api
```

**Açıklama:** `oc get rs` her revizyonun ReplicaSet'ini gösterir. Güncel olanın `DESIRED` değeri 2, eskilerinki 0'dır; eski ReplicaSet'ler geri dönüş için saklanır (ders notu 5.9.1).

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
deployment.apps/notes-api 
REVISION  CHANGE-CAUSE
1         <none>
2         <none>
3         <none>
4         readiness probe /readyz
5         APP_VERSION=v2

NAME                   DESIRED   CURRENT   READY   AGE
notes-api-5449bf5cc5   0         0         0       5m6s
notes-api-5bc55857c8   0         0         0       3m32s
notes-api-6c65b95986   0         0         0       22s
notes-api-86d8db69fb   2         2         2       9s
notes-api-dc974fc87    0         0         0       6m11s
```

Revizyon numaraları LAB-07-04'te kaç build yaptığınıza göre sizde farklı olabilir. Burada revizyon 1, `oc new-app`'in yer tutucu image'lı (`" "`) şablonudur ve hiç Pod üretmemiştir (`notes-api-dc974fc87`, LAB-07-04 Adım 7); 2 ve 3 iki build'in image'larıdır. Hızlı kurulumu kullandıysanız (tek build) numaralar bir eksik olur.

![LAB-07-05 Adım 3: v2 yayını, geçmiş ve ReplicaSet'ler](images/LAB-07-05-adim-3.png)

**Görüntüde neye bakmalısınız?** (Tekrarlanan `Waiting for …` satırları teke indirildi.)

1. **1 numaralı çerçeve** — `successfully rolled out`: `v2` yayını bitti.
2. **2 numaralı çerçeve** — `5 APP_VERSION=v2`: Yeni revizyon, `change-cause` annotation'ındaki metinle.
3. **3 numaralı çerçeve** — `notes-api-86d8db69fb 2 2 2`: Güncel ReplicaSet (yeni revizyon). Altındaki `notes-api-dc974fc87 0` revizyon 1'in, hiç Pod üretmemiş yer tutucu ReplicaSet'idir. Eski ReplicaSet'ler geri dönüş için saklanır.

**Doğrulama:** İkinci terminalde artık yalnızca `v2` ve `200`; geçmişte `APP_VERSION=v2` satırı.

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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
NAME                         READY   STATUS             RESTARTS      AGE
notes-api-647cbbf8b5-lzw8k   0/1     CrashLoopBackOff   3 (31s ago)   75s
notes-api-86d8db69fb-6nqft   1/1     Running            0             85s
notes-api-86d8db69fb-zrvkn   1/1     Running            0             83s
NAME        READY   UP-TO-DATE   AVAILABLE   AGE
notes-api   2/2     1            2           7m27s
```

![LAB-07-05 Adım 4: bozuk sürümde rollout takılır](images/LAB-07-05-adim-4a.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `paused`: Deployment duraklatıldı; ardından gelen `oc set env` ve `oc annotate` rollout başlatmadı.
2. **2 numaralı çerçeve** — `resumed`: Birikmiş iki değişiklik tek rollout'la uygulanmaya başladı.
3. **3 numaralı çerçeve** — `error: timed out waiting for the condition`: Beklenen sonuç; yeni Pod 60 saniyede hazır olmadı.
4. **4 numaralı çerçeve** — `0/1 CrashLoopBackOff`, `RESTARTS 3`: Yeni ReplicaSet'in (`647cbbf8b5`) tek Pod'u açılıp kapanıyor. İki eski Pod `Running`.
5. **5 numaralı çerçeve** — `READY 2/2`, `UP-TO-DATE 1`, `AVAILABLE 2`: İstenen 2 kopyanın ikisi de hâlâ eski sürümden hizmet veriyor; yeni şablondan yalnızca bir Pod açıldı.

**İkinci terminali izleyin:** Hâlâ yalnızca `v2` ve `200` geliyor. Kullanıcılar bozuk sürümü **hiç görmedi** (provada 14:12:28–14:13:44 arasındaki bütün istekler `200 v2`).

**Neden?** Kopya sayısı 2 iken `maxUnavailable` 0'dır: yeni bir Pod hazır olmadan hiçbir eski Pod kapatılmaz. `maxSurge` 1 olduğu için yalnızca bir yeni Pod açıldı; o da hiç hazır olmadığı için Service'e eklenmedi ve geçiş orada durdu. Deployment bu durumda kendiliğinden geri dönmez; varsayılan 600 saniye (`progressDeadlineSeconds`) sonra `Progressing` koşulunu `False` (`ProgressDeadlineExceeded`) yapar ve bekler. Karar sizindir.

Çöken Pod'un nedenini bulun. Pod adını yukarıdaki listeden (`CrashLoopBackOff` olan) kopyalayın:

```bash
oc logs <POD_ADI> --previous
oc describe pod <POD_ADI> | grep -A4 'Last State'
```

**Açıklama:** `CrashLoopBackOff`, container'ın tekrar tekrar başlayıp kapandığını ve kubelet'in yeniden başlatmalar arasında giderek daha uzun beklediğini söyler. `oc logs --previous` bir önceki (çöken) çalıştırmanın logunu gösterir; şu anki çalıştırma henüz bir şey yazmamış olabilir. `oc describe pod` çıktısındaki `Last State: Terminated` bölümü çıkış kodunu verir.

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10):**

```text
---> Using gunicorn.conf.py
---> Serving application with gunicorn ...
[2026-12-10 14:13:13 +0000] [1] [INFO] Starting gunicorn 27.0.1
[2026-12-10 14:13:13 +0000] [1] [INFO] Listening at: http://0.0.0.0:8080 (1)
[2026-12-10 14:13:13 +0000] [1] [INFO] Using worker: gthread
[2026-12-10 14:13:13 +0000] [9] [INFO] Booting worker with pid: 9
2026-12-10 14:13:13,542 ERROR notes_api: FAULT_MODE=crash: exiting on purpose to simulate a broken release
[2026-12-10 14:13:13 +0000] [9] [INFO] Worker exiting (pid: 9)
[2026-12-10 14:13:13 +0000] [1] [ERROR] Worker (pid:9) exited with code 3.
[2026-12-10 14:13:13 +0000] [1] [INFO] Control socket listening at /opt/app-root/src/.gunicorn/gunicorn.ctl
[2026-12-10 14:13:13 +0000] [1] [ERROR] Shutting down: Master
[2026-12-10 14:13:13 +0000] [1] [ERROR] Reason: Worker failed to boot.
    Last State:     Terminated
      Reason:       Error
      Exit Code:    3
      Started:      Thu, 10 Dec 2026 14:13:13 +0000
      Finished:     Thu, 10 Dec 2026 14:13:13 +0000
```

Uygulama loglarını `ZAMAN DÜZEY KAYDEDİCİ: MESAJ` biçiminde yazar (`applications/notes-app/api/notes_api/app.py`, `configure_logging`); zaman damgası sizde farklıdır, önemli olan `ERROR notes_api:` önekinden sonraki metindir. Köşeli parantezle başlayan satırlar gunicorn'undur: işçi süreç (worker) 3 koduyla çıkınca ana süreç de `Worker failed to boot` diyerek kapanır ve container biter.

![LAB-07-05 Adım 4: çöken Pod'un nedeni](images/LAB-07-05-adim-4b.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `ERROR notes_api: FAULT_MODE=crash: exiting on purpose ...`: Uygulamanın kendi açıklaması; neden budur.
2. **2 numaralı çerçeve** — `Worker (pid:9) exited with code 3.`: gunicorn işçinin çıkış kodunu bildirir.
3. **3 numaralı çerçeve** — `Exit Code: 3`: Kubelet'in kaydettiği son çıkış kodu; logla aynı.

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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `oc set env --list` ve `oc rollout history`):**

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

`v2` revizyonu 5 iken undo ile 7 numarayı aldı; 5 listeden kalktı. `oc rollout undo`, döndüğü ReplicaSet'in annotation'larını (`kubernetes.io/change-cause` dahil) Deployment'a kopyaladığı için son satırda `APP_VERSION=v2` yazar (kubectl `rollback.go`; provada da böyle çıktı).

`oc rollout status` provada hemen (1 saniyede) bitti: geri dönülen ReplicaSet'in iki Pod'u zaten çalışıyordu; yalnızca çöken Pod silindi (`Terminating`).

![LAB-07-05 Adım 5: oc rollout undo](images/LAB-07-05-adim-5.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `rolled back`: Deployment önceki revizyonun şablonuna döndü.
2. **2 numaralı çerçeve** — Çöken Pod `Terminating`; iki `86d8db69fb` Pod'u hiç kesilmeden çalışmaya devam ediyor.
3. **3 numaralı çerçeve** — `APP_VERSION=v2`: `FAULT_MODE` yok; şablonun tamamı geri geldi.
4. **4 numaralı çerçeve** — `6 APP_VERSION=v3 FAULT_MODE=crash` ve `7 APP_VERSION=v2`: Geri dönüş yeni numara (7) aldı; 5 listeden kalktı.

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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; `oc get endpointslices`):**

```text
NAME              ADDRESSTYPE   PORTS   ENDPOINTS                                AGE
notes-api-cgpm7   IPv4          8080    10.217.0.122,10.217.0.123,10.217.0.125   7m36s
```

İkinci terminalde üçüncü `hostname` (provada `notes-api-86d8db69fb-vjldp`) `oc scale`'den yaklaşık 2 saniye sonra görünmeye başladı.

![LAB-07-05 Adım 4–6: ikinci terminal, bozuk sürüm, geri dönüş ve ölçekleme boyunca](images/LAB-07-05-adim-4-6-dongu.png)

**Görüntüde neye bakmalısınız?** (OpenShift Local 5.0.0, crc-host, 2026-12-10)

1. **1 numaralı çerçeve** — `14:12:28 200 "v2"`: Adım 4'ün başı; iki `v2` Pod'u (`zrvkn`, `6nqft`) yanıt veriyor.
2. **2 numaralı çerçeve** — Kısaltılan bölüm: bozuk sürüm (Adım 4) ve geri dönüş (Adım 5) boyunca bütün istekler `200` ve `v2`.
3. **3 numaralı çerçeve** — `vjldp`: Ölçeklemeden sonra üçüncü Pod trafik almaya başladı (Adım 6).
4. **4 numaralı çerçeve** — `vjldp` yeniden: Router istekleri artık üç Pod arasında dağıtıyor; hâlâ hepsi `200`.

> **Not:** `ENDPOINTS` sütunu hazır olmayan uç noktaları da listeleyebilir. Bir Pod'un trafik alıp almadığını kesin görmek için uç noktanın `conditions.ready` alanına bakın: `oc get endpointslices -l kubernetes.io/service-name=notes-api -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]}{" ready="}{.conditions.ready}{"\n"}{end}'` (Challenge 3).

![LAB-07-05 Adım 6: ölçekleme revizyon oluşturmaz](images/LAB-07-05-adim-6.png)

**Görüntüde neye bakmalısınız?**

1. **1 numaralı çerçeve** — `scaled`: Yalnızca `spec.replicas` değişti.
2. **2 numaralı çerçeve** — Üç IP: Yeni Pod hazır olunca `EndpointSlice`'a eklendi.
3. **3 numaralı çerçeve** — Son revizyon hâlâ `7 APP_VERSION=v2`: Ölçekleme revizyon oluşturmadı. Görüntünün sonunda kopya sayısı 2'ye geri indiriliyor.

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
| Kesintisizlik | İkinci terminal | Bozuk sürüm, geri dönüş ve ölçekleme boyunca yalnızca `200`; `v2` geçişinde eski Pod kapanırken en fazla tek tük `000` (Adım 3, Prova gözlemi) |
| Neden bulma | `oc logs <POD> --previous` (Adım 4) | `… ERROR notes_api: FAULT_MODE=crash: exiting on purpose …` |
| Notlar | Defteriniz | Adım 3'teki "Düşünün" sorusunun yanıtı |

## Sık Karşılaşılan Hatalar

| Belirti | Neden | Çözüm |
|---|---|---|
| `oc get pods -l deployment=notes-api` boş | Deployment `oc new-app` ile oluşturulmadı (Pod'larda bu etiket yok) veya yanlış projedesiniz | `oc project -q`; `-l app=notes-api` kullanın |
| İkinci terminalde `curl: (6) Could not resolve host` veya boş `NOTES_HOST` | Değişkenler ikinci terminalde tanımlı değil veya yanlış projedesiniz | Adım 2'deki ilk iki satırı çalıştırın; `oc project -q` |
| İkinci terminalde `000` | ENV-01'de `CURL_OPTS` eksik veya istek 2 saniyeyi aştı | ENV-01 `CURL_OPTS`'unu kullanın; Pod'ların durumuna bakın |
| `v2` yayınında birkaç `503`/`000` | Readiness probe yok veya yanlış (Adım 1 atlandı) | `oc describe deployment notes-api \| grep -i readiness` |
| Probe olduğu halde geçişte tek bir `000` | Eski Pod kapanırken router o Pod'a son bir istek gönderdi (provada görüldü) | Bu labda kabul edilir; çözümü (`preStop`, zarif kapanma) M08'de |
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

**Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10; devam yolu, Challenge'lardan sonra):**

```text
lab07-notes
deployment.apps/notes-api scaled
NAME        READY   UP-TO-DATE   AVAILABLE   AGE
notes-api   1/1     1            1           9m43s
```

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
| Tarih | 2026-12-10 |
| Prova | VM'de prova edildi (2026-12-10, OpenShift Local 5.0.0): ENV-01 yolu geçti (Adım 1–6, temizliğin devam yolu; Challenge 1, 3 ve 4 de denendi). İkinci terminal aynı döngüyle arka planda çalıştırıldı. ENV-00 (Sandbox) ve PowerShell döngüsü prova edilmedi |
| Ortam | ENV-01, GCP RHEL 10.3 VM, OpenShift Local 2.65.0 / OpenShift 5.0.0, `developer` |
| Ürün sürümleri | `apps/v1` Deployment; `notes-api` (`applications/notes-app/api`, `DEFAULT_APP_VERSION` `v1`; gunicorn 27.0.1) |
| Kanıt | Lab metnindeki "Gerçek çıktı" blokları ve `images/LAB-07-05-*.png`; özet: [`../evidence/README.md`](../evidence/README.md) |
| Statik kontrol | `oc set probe` bayrakları `openshift/oc` `release-4.22` kaynağından; `maxSurge`/`maxUnavailable` varsayılanları ve yuvarlama belgeden; `FAULT_MODE=crash` davranışı (çıkış kodu 3 ve log satırı) uygulama kaynağından doğrulandı |
| Provada kapanan maddeler | Revizyon sırası (1 yer tutucu, 2–3 build, 4 probe, 5 `v2`, 6 bozuk, 7 undo); undo sonrası `CHANGE-CAUSE` `APP_VERSION=v2`; `FAULT_MODE=crash` log satırı ve `Exit Code: 3`; bozuk sürümde kullanıcıların etkilenmemesi; ölçeklemenin revizyon oluşturmaması; Challenge 1'de tetikleyicinin eski image'ı 2 saniyeden kısa sürede `latest`'e geri yazması |
| Provada farklı çıkan | Readiness probe'a rağmen `v2` geçişinde bir istek eski Pod kapanırken yanıtsız kaldı (`000`); metin "hiç 200 dışında kod yok" yerine bu gözleme göre düzeltildi. `ENDPOINTS` sütunu hazır olmayan Pod'un IP'sini de gösterdi (Challenge 3) |
| Açık engeller | Doğrulanmalı (ENV-00): Sandbox kotasının 3 kopyaya yetmesi; PowerShell döngüsünün çıktısı |

## Kaynaklar

- Rolling stratejisi, `maxSurge`/`maxUnavailable`: `openshift/openshift-docs`, `enterprise-4.22`, `modules/deployments-rolling-strategy.adoc` — 2026-12-08
- Geri dönüş ve ölçekleme: `modules/deployments-rolling-back.adoc`, `modules/deployments-scaling-manually.adoc` — 2026-12-08
- `oc rollout`, `oc set probe`: <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/rollout/rollout.go>, <https://github.com/openshift/oc/blob/release-4.22/pkg/cli/set/probe.go> — 2026-12-08
- Deployment ilerleme süresi (`progressDeadlineSeconds`): <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#progress-deadline-seconds> — 2026-12-08
- `oc new-app`'in `deployment=<ad>` seçicisi ve yer tutucu image'ı (`" "`): <https://github.com/openshift/oc/blob/release-4.22/pkg/helpers/newapp/app/app.go> — 2026-12-08
- `rollout undo`'nun hedef ReplicaSet annotation'larını kopyalaması: <https://github.com/kubernetes/kubectl/blob/master/pkg/polymorphichelpers/rollback.go> — 2026-12-08
- Image tetikleyicisinin container image'ı değişince ImageStreamTag'in image'ını geri yazması: <https://github.com/openshift/openshift-controller-manager/blob/release-4.22/pkg/image/trigger/annotations/annotations.go>; `modules/images-triggering-updates-imagestream-changes-kubernetes-about.adoc` — 2026-12-08
- Uygulama: [`applications/notes-app/README.md`](../../../applications/notes-app/README.md), bölüm 4 ve 10; log biçimi `applications/notes-app/api/notes_api/app.py` (`configure_logging`)
