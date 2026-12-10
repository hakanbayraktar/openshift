# M08 — Demo Senaryosu: Yapılandırma, Kalıcı Veri, Probe'lar, `oc debug` ve Image Hataları

Bu dosya, M08'deki beş eğitmen demosunun adım adım senaryosudur: çalıştırılacak komut, ekranda gösterilecek öğe ve o sırada söylenecek söz. Demolar slayt bölümlerine göre dağıtılır: **D1** S1'de (`LAB-08-01` öncesi), **D2** S2'de (`LAB-08-02` öncesi), **D3** S3'te (`LAB-08-03` öncesi; planın "liveness bozma" demosu), **D4** S6'da (`LAB-08-06` öncesi; planın "`oc debug`" demosu), **D5** S7'de (`LAB-08-07` öncesi).

| | |
|---|---|
| **Süre** | D1 ~6 dk · D2 ~5 dk · D3 ~8 dk · D4 ~8 dk · D5 ~6 dk |
| **Ortam** | Eğitmenin ENV-01 ortamı (GCP RHEL 10.3 VM, OpenShift Local 2.64.0 / OpenShift 4.22.14, izleme açık). Komutlar VM'de çalışır. Yedek: eğitmenin kişisel ENV-00 Developer Sandbox hesabı |
| **Yetki** | `developer` (normal kullanıcı); cluster-admin gerekmez |
| **Proje** | `m08-demo` (öğrencilerin `lab08-*` projeleriyle karışmaz) |
| **Durum** | DOCUMENTED (canlı cluster'da prova edilmedi; bütün çıktılar **örnektir**) |

> **Uyarı — Sır ve ekran paylaşımı:** Demolar boyunca `oc whoami -t`, `oc login --token=…`, `~/.kube/config`, `oc get secret -o yaml` ve `oc extract secret/…` çıktılarını **asla** ekrana yansıtmayın. D1'de Secret gösterilmez; Secret konusu slaytla anlatılır. GCP proje kimliği ve harici IP de ekranda görünmemeli.

> **Not:** D4 ve D5, LAB-08-06'nın Hasta 2'sinden ve LAB-08-07'nin senaryolarından **bilerek farklı** arızalar kullanır. Lab arızalarını demoda çözmeyin.

---

## Demodan önce (ders başlamadan)

- [ ] **ENV-01 VM'ini ve cluster'ı başlatın** (ENV-01 kılavuzu, Faz H.1); `crc status` iki satırda `Running`. İzleme açık olmalı (`oc adm top pods -n openshift-console` bir tablo döndürmeli).
- [ ] **Terminal hazırlığı (VM'de, yazı boyutu büyük, ekran ikiye bölünebilir):**

```bash
eval $(crc oc-env)
oc login -u developer https://api.crc.testing:6443
oc whoami
oc whoami --show-server
oc get project m08-demo 2>/dev/null && echo "WARNING: m08-demo exists, clean it first" || echo "m08-demo not present"
```

  **Açıklama:** `oc login` parolayı sorar; `-p` ile yazmayın. `m08-demo` önceki dersten kaldıysa "Demodan sonra temizlik" bölümünü uygulayın.

- [ ] **Projeyi ve önbelleği hazırlayın:**

```bash
oc new-project m08-demo --display-name="M08 Demo"
oc new-app python:3.12-ubi9~https://github.com/hakanbayraktar/openshift.git --context-dir=applications/notes-app/api --name=notes-api
oc logs -f bc/notes-api
oc rollout status deployment/notes-api --timeout=300s
oc create deployment d5-web --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 -- /agnhost netexec --http-port=8080
oc create deployment warm-ubi --image=registry.access.redhat.com/ubi10/ubi-minimal:10.3 -- sleep infinity
oc rollout status deployment/d5-web --timeout=180s
oc rollout status deployment/warm-ubi --timeout=180s
oc delete deployment warm-ubi
```

  **Açıklama:**

  - `notes-api`: D3'ün uygulaması (M07'deki S2I build; 2–5 dk).
  - `d5-web`: D5'in uygulaması; `agnhost netexec` 8080'de HTTP sunar.
  - `warm-ubi`: `ubi-minimal` image'ını node'a önceden çeker (D1, D2, D4 bekleme yapmasın); sonra silinir.

---

## D1 — ConfigMap: Ortam Değişkeni ve Volume (~6 dk, S1)

**Amaç:** Aynı ConfigMap'in ortam değişkeni ve volume olarak bağlandığında değişikliğe farklı tepki verdiğini göstermek (README 5.1.3).

### D1.1 — Kurulum (2 dk)

```bash
oc create configmap demo-config --from-literal=GREETING=merhaba
oc create deployment d1-config --image=registry.access.redhat.com/ubi10/ubi-minimal:10.3 -- sh -c 'while true; do echo "env=$GREETING file=$(cat /etc/demo/GREETING)"; sleep 5; done'
oc set env deployment/d1-config --from=configmap/demo-config
oc set volume deployment/d1-config --add --name=demo --type=configmap --configmap-name=demo-config --mount-path=/etc/demo
oc rollout status deployment/d1-config --timeout=120s
oc logs -f deployment/d1-config
```

**Söyleyin:** "Bu container her beş saniyede iki şey yazıyor: `GREETING` ortam değişkeninin değeri ve aynı ConfigMap'ten bağlanan dosyanın içeriği. İkisi de aynı ConfigMap'ten geliyor."

**Örnek çıktı:**

```text
env=merhaba file=merhaba
env=merhaba file=merhaba
```

### D1.2 — Değiştirin ve tahmin ettirin (4 dk)

İkinci terminalde:

```bash
oc set data configmap/demo-config GREETING=selam
```

**Sınıfa sorun:** "Şimdi ilk terminalde ne göreceğiz? İkisi de mi değişecek, biri mi, hiçbiri mi?" Cevapları alın. 1–2 dakika bekleyin.

**Örnek çıktı (ilk terminal, bir süre sonra):**

```text
env=merhaba file=merhaba
env=merhaba file=selam
```

**Söyleyin:** "Dosya değişti; kubelet ConfigMap volume'ünü periyodik olarak günceller. Ortam değişkeni değişmedi; süreç başlarken bir kez okunur. Yeni değeri görmek için Pod'u yeniden oluşturmamız gerekir."

```bash
oc rollout restart deployment/d1-config
oc logs -f deployment/d1-config
```

**Örnek çıktı:** `env=selam file=selam`

**Kapanış cümlesi:** "LAB-08-01'de bunu `notes-api` ile kendiniz yapacaksınız. `subPath` ile bağlanan dosya ise hiç güncellenmez."

---

## D2 — PVC: `Pending`, `Bound` ve Pod Silinince Veri (~5 dk, S2)

**Amaç:** `WaitForFirstConsumer` ile PVC'nin neden `Pending` kaldığını ve verinin Pod'dan bağımsız yaşadığını göstermek (README 5.3).

### D2.1 — PVC isteyin (2 dk)

```bash
oc apply -f - <<'EOF'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: d2-data
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 1Gi
EOF
oc get pvc d2-data
oc describe pvc d2-data | sed -n '/Events:/,$p'
```

**Açıklama:** `oc apply -f -` YAML'ı standart girdiden (burada heredoc'tan) okur.

**Örnek çıktı:**

```text
persistentvolumeclaim/d2-data created
NAME      STATUS    VOLUME   CAPACITY   ACCESS MODES   STORAGECLASS                   AGE
d2-data   Pending                                      crc-csi-hostpath-provisioner   2s
  Normal  WaitForFirstConsumer  2s (x2 over 2s)  persistentvolume-controller  waiting for first consumer to be created before binding
```

**Söyleyin:** "`Pending` her zaman hata değildir. Bu sınıf, volume'ü Pod'un yerleşeceği node'da oluşturmak için bir tüketici bekliyor."

### D2.2 — Bağlayın, yazın, Pod'u silin (3 dk)

```bash
oc create deployment d2-data --image=registry.access.redhat.com/ubi10/ubi-minimal:10.3 -- sleep infinity
oc set volume deployment/d2-data --add --name=data --type=pvc --claim-name=d2-data --mount-path=/data
oc rollout status deployment/d2-data --timeout=120s
oc get pvc d2-data
oc exec deployment/d2-data -- sh -c 'date > /data/kanit.txt && cat /data/kanit.txt'
oc delete pod -l app=d2-data
oc rollout status deployment/d2-data --timeout=120s
oc exec deployment/d2-data -- cat /data/kanit.txt
```

**Örnek çıktı (sondan; ENV-01'de `CAPACITY` istenen `1Gi` değil diskin boyutudur — LAB-08-02 VM provasında `79Gi` görüldü; öğrenci sorarsa LAB-08-02 Adım 4 notuna yönlendirin):**

```text
d2-data   Bound    pvc-…   79Gi   RWO   crc-csi-hostpath-provisioner   40s
Tue Dec  8 09:20:11 UTC 2026
pod "d2-data-7c9f6d8b4-q7m2n" deleted
deployment "d2-data" successfully rolled out
Tue Dec  8 09:20:11 UTC 2026
```

**Söyleyin:** "Pod gitti, dosya kaldı. Ama şunu unutmayın: `oc delete pvc d2-data` dersem bu dosya da gider. **Kalıcı depolama yedek değildir.**" (Bu Deployment tek node'da ve tek kopyadadır; çok node'lu bir kümede RWO ile RollingUpdate'in kilitlenebileceğini 5.3.3'e bağlayın.)

> **Not:** Dosya yazma `Permission denied` ile başarısız olursa (hostpath volume izinleri, rastgele UID; doğrulanmalı) bunu bir teşhis anına çevirin: `oc exec deployment/d2-data -- id` ve `ls -ld /data`; sonucu `field-notes.md`'ye yazın.

---

## D3 — Liveness'ı Canlı Bozmak (~8 dk, S3)

**Amaç:** Yanlış bir liveness probe'unun yeniden başlatma döngüsü yarattığını, uygulama logunda iz olmadığını ve nedenin event'lerde olduğunu göstermek. Öğrenciler LAB-08-03 Adım 6'da aynısını yapacak.

### D3.1 — Sağlıklı başlangıç (2 dk)

```bash
oc set probe deployment/notes-api --liveness --get-url=http://:8080/healthz --period-seconds=5 --failure-threshold=2
oc rollout status deployment/notes-api --timeout=120s
oc get pods -l deployment=notes-api
```

**Söyleyin:** "Liveness `/healthz`'e bakıyor; her beş saniyede bir, iki ardışık hata olursa container yeniden başlatılır."

### D3.2 — Bozun ve izletin (4 dk)

Ekranı ikiye bölün. Sağda:

```bash
oc get pods -l deployment=notes-api -w
```

Solda:

```bash
oc set probe deployment/notes-api --liveness --get-url=http://:8080/healthz-yanlis --period-seconds=5 --failure-threshold=2
```

**Söyleyin:** "Probe yolunu yanlış yazdım; bir yazım hatası. Sağdaki `RESTARTS` sütununu izleyin."

**Örnek çıktı (sağ):**

```text
notes-api-6f9b8c7d5-p4x2w   1/1   Running            0            15s
notes-api-6f9b8c7d5-p4x2w   1/1   Running            1 (1s ago)   27s
notes-api-6f9b8c7d5-p4x2w   1/1   Running            2 (1s ago)   40s
notes-api-6f9b8c7d5-p4x2w   0/1   CrashLoopBackOff   2 (1s ago)   52s
```

**Sınıfa sorun:** "Uygulamada sorun var mı? Nereye bakalım?" Önce logu gösterin:

```bash
oc logs deployment/notes-api --tail=5
```

**Söyleyin:** "Logda hata yok; uygulama mutlu. Peki onu kim öldürüyor?"

```bash
oc describe pod -l deployment=notes-api | sed -n '/Events:/,$p'
```

**Örnek çıktı:**

```text
  Warning  Unhealthy  3s (x6 over 33s)  kubelet  Liveness probe failed: HTTP probe failed with statuscode: 404
  Normal   Killing    3s (x3 over 28s)  kubelet  Container notes-api failed liveness probe, will be restarted
```

Sınıftan cevabı alın: "Kubelet öldürüyor, çünkü liveness 404 alıyor."

### D3.3 — Düzeltin (2 dk)

```bash
oc set probe deployment/notes-api --liveness --get-url=http://:8080/healthz --period-seconds=5 --failure-threshold=2
oc rollout status deployment/notes-api --timeout=120s
```

**Kapanış cümlesi:** "`CrashLoopBackOff` bir belirtiydi; neden probe'du. Probe'u silmek düzeltme değildir; yolu düzeltmek düzeltmedir. Logda hata yoksa Events'e bakın."

---

## D4 — `oc debug` ile Çöken Container'ın İçine Bakmak (~8 dk, S6)

**Amaç:** `oc rsh`'nin çöken bir container'da işe yaramadığını ve `oc debug deployment/…`'ın aynı ortamda, uygulamayı başlatmadan kabuk açtığını göstermek.

### D4.1 — Bozuk uygulamayı kurun (2 dk)

```bash
oc create configmap d4-config --from-literal=config.yaml='mode: demo'
oc create deployment d4-app --image=registry.access.redhat.com/ubi10/ubi-minimal:10.3 -- sh -c 'cat /etc/app/config.ini && sleep infinity'
oc set volume deployment/d4-app --add --name=config --type=configmap --configmap-name=d4-config --mount-path=/etc/app
sleep 30
oc get pods -l app=d4-app
```

**Söyleyin:** "Bir ekip bu uygulamayı yeni yapılandırma dosyasıyla yayınlamış. Teşhis sırasını uygulayalım."

### D4.2 — Sıra 1–3 (2 dk)

```bash
oc describe pod -l app=d4-app | sed -n '/Last State/,/Restart Count/p'
oc logs deployment/d4-app --previous
```

**Örnek çıktı:**

```text
    Last State:     Terminated
      Reason:       Error
      Exit Code:    1
...
cat: /etc/app/config.ini: No such file or directory
```

**Söyleyin:** "Log neyin eksik olduğunu söylüyor ama nedenini söylemiyor. Dizinde ne var?"

### D4.3 — Sıra 4 ve 5 (3 dk)

```bash
oc rsh deployment/d4-app
```

**Söyleyin:** "Container çalışmadığı için giremiyoruz (veya girer girmez düşüyoruz)."

```bash
oc debug deployment/d4-app
```

Kabukta:

```bash
ls -l /etc/app
cat /etc/app/config.yaml
exit
```

**Örnek çıktı:**

```text
Starting pod/d4-app-debug-x7k2p, command was: sh -c cat /etc/app/config.ini && sleep infinity
...
lrwxrwxrwx. 1 root 1000690000 18 Dec  8 09:41 config.yaml -> ..data/config.yaml
mode: demo
Removing debug pod ...
```

**Söyleyin:** "Kopya Pod aynı image, aynı volume, aynı ortamla açıldı; sadece komutu kabuk. ConfigMap'in anahtar adı `config.yaml`, uygulama `config.ini` bekliyor. Kök neden cümlesi: 'Uygulama `/etc/app/config.ini` bekliyor, ConfigMap'teki anahtar `config.yaml` olduğu için dosya o adla bağlanıyor.'"

### D4.4 — Düzeltme (1 dk, sözlü)

**Söyleyin:** "İki doğru çözüm var: ConfigMap'e `config.ini` anahtarını eklemek veya uygulamanın komutunu düzeltmek. Hangisi doğru, ekip sözleşmesine bağlı. Düzeltmeyi LAB-08-06'da benzer bir arızada siz yapacaksınız." İsterseniz gösterin:

```bash
oc set data configmap/d4-config config.ini='mode=demo'
oc rollout restart deployment/d4-app
oc rollout status deployment/d4-app --timeout=120s
```

---

## D5 — `ImagePullBackOff` ve Event İfadesi (~6 dk, S7)

**Amaç:** Image hatasında container'ın hiç başlamadığını, logun boş olduğunu, kanıtın event'te olduğunu ve RollingUpdate sırasında eski Pod'un hizmete devam ettiğini göstermek. (`d5-web`'de readiness probe yoktur; eski Pod, yeni Pod hiç başlayamadığı için kalır: tek kopyada varsayılan `maxUnavailable` %25 aşağı yuvarlanınca 0 olur, yani yeni Pod hazır olmadan eskisi kapatılmaz. Readiness'in rollout'u koruduğu durum, yeni container'ın başlayıp hazır olamadığı durumdur; onu LAB-08-03 Adım 5 gösterir.)

### D5.1 — Bozun (2 dk)

```bash
oc get deployment d5-web -o jsonpath='{.spec.template.spec.containers[*].name}{"\n"}'
oc set image deployment/d5-web agnhost=registry.k8s.io/e2e-test-images/agnhost:2.99.0
sleep 20
oc get pods -l app=d5-web
```

**Açıklama:** `oc create deployment` container'a image adının son parçasını (`agnhost`) ad olarak verir; `oc set image` bu adı ister. `2.99.0` var olmayan bir etikettir.

**Örnek çıktı:**

```text
agnhost
deployment.apps/d5-web image updated
NAME                      READY   STATUS             RESTARTS   AGE
d5-web-5c8d7f6b9-zq7rn    0/1     ImagePullBackOff   0          20s
d5-web-7b9c6d5f8-k2m4p    1/1     Running            0          40m
```

**Söyleyin:** "`RESTARTS` 0: container hiç başlamadı. Eski Pod hâlâ çalışıyor."

### D5.2 — Kanıtı okuyun (3 dk)

```bash
oc logs deployment/d5-web
NEW_POD=$(oc get pods -l app=d5-web --sort-by=.metadata.creationTimestamp -o jsonpath='{.items[-1:].metadata.name}')
oc logs "$NEW_POD"
oc describe pod "$NEW_POD" | sed -n '/Events:/,$p'
```

**Söyleyin (ikinci `oc logs` sonrası):** "Log yok; container hiç başlamadı."

**Örnek çıktı (Events, kısaltılmış):**

```text
  Warning  Failed   10s (x2 over 25s)  kubelet  Failed to pull image "registry.k8s.io/e2e-test-images/agnhost:2.99.0": … manifest unknown …
  Warning  Failed   10s (x2 over 25s)  kubelet  Error: ErrImagePull
  Normal   BackOff  2s (x2 over 24s)   kubelet  Back-off pulling image "registry.k8s.io/e2e-test-images/agnhost:2.99.0"
  Warning  Failed   2s (x2 over 24s)   kubelet  Error: ImagePullBackOff
```

**Sınıfa sorun:** "Registry'ye ulaştık mı? Kim olduğumuzu kabul etti mi? İstediğimiz şey orada mı?" (RB-019, bölüm 7 ipucu: ulaştık, kimlik sorunu yok, etiket yok.) Gerçek event metnini `field-notes.md`'ye yazın.

### D5.3 — Geri alın (1 dk)

```bash
oc rollout undo deployment/d5-web
oc rollout status deployment/d5-web --timeout=120s
oc get pods -l app=d5-web
```

**Kapanış cümlesi:** "Pod'u silseydik yeni Pod aynı etiketi isteyecekti. Önce event'i okuyun; RB-019 sizi oradan yürütür."

---

## Bir şey ters giderse (yedek plan)

| Sorun | Ne yapın |
|---|---|
| ENV-01 yanıt vermiyor | D1–D5'i kişisel Sandbox'ınızda yapın (`m08-demo` yerine `<KULLANICI>-dev`). D2'de StorageClass adı ve bağlama modu farklı olabilir; çıktıyı sınıfla birlikte okuyun. |
| `notes-api` build'i başarısız (D3) | D3'ü `d5-web` üzerinde yapın: `oc set probe deployment/d5-web --liveness --get-url=http://:8080/healthz-yanlis …` (agnhost netexec bilinmeyen yollara 404 döndürmesi beklenir; doğrulanmalı). |
| D1'de dosya 2 dakikada değişmedi | Kubelet senkron süresi ortama göre değişir; bir dakika daha bekleyin, olmazsa sonucu açıklayıp `rollout restart`'a geçin. |
| D2'de `Permission denied` | Yukarıdaki nottaki teşhisi yapın; dosyayı `/tmp`'ye yazmak volume'ün kalıcılığını göstermez, onu yapmayın. |
| D3'te `RESTARTS` artmıyor | Yeni Pod henüz gelmedi: `oc rollout status`; `oc describe deployment notes-api \| grep Liveness`. |
| D4'te `oc rsh` kabuk açtı | Container o an çalışıyordu; birkaç saniyede düşer. Bu da bir derstir: "rsh güvenilir değil." |
| D5'te `ErrImagePull` görüldü, `ImagePullBackOff` değil | Aynı anlama gelir; birkaç saniye sonra geçer. |
| Yanlışlıkla ekranda sır göründü | Ekran paylaşımını anında durdurun; token ise `oc logout`; kayıttan ilgili saniyeleri çıkarın. |

---

## Demodan sonra temizlik

> **Uyarı (yıkıcı işlem):** Aşağıdaki komut `m08-demo` projesini ve içindeki bütün demo kaynaklarını (D2'nin PVC'si dahil) kalıcı olarak siler. Önce kullanıcıyı ve cluster'ı doğrulayın.

VM terminalinde (ENV-01):

```bash
oc whoami
oc whoami --show-server
oc delete project m08-demo
oc get projects
```

**Açıklama:** İlk iki komut `developer` kullanıcısında ve `https://api.crc.testing:6443` sunucusunda olduğunuzu doğrular. `oc get projects` çıktısında `m08-demo` olmamalıdır (kısa süre `Terminating` görünebilir). D2'nin PV'si `Retain` nedeniyle `Released` kalır ve verisi node diskinde (`/var/lib/csi-hostpath-data/`) durur. PV nesnesini silmek bu dizini boşaltmaz; disk alanı gerekiyorsa `instructor/notes.md` bölüm 7.2'deki `kubeadmin` adımlarını (yıkıcı, isteğe bağlı) uygulayın.

**Sandbox yedeği kullanıldıysa:** Projenizi **silmeyin**; yalnızca demo nesnelerini silin:

> **Uyarı (yıkıcı işlem):** `oc delete pvc d2-data` D2'nin verisini siler.

```bash
oc delete all -l 'app in (d1-config,d2-data,d4-app,d5-web)'
oc delete deployment,service,buildconfig,imagestream -l app=notes-api
oc delete configmap demo-config d4-config --ignore-not-found
oc delete pvc d2-data --ignore-not-found
oc get all,configmap,pvc
```

**Gün sonu durdurma (ENV-01):** VM'de `crc stop` (`crc status` → `CRC VM: Stopped`); Cloud Shell'de `gcloud compute instances stop "$VM_NAME" --zone="$ZONE"` ve `TERMINATED` teyidi (ENV-01 kılavuzu, Faz H.2); Mac'te SOCKS tünelini kapatın ve tarayıcı proxy ayarını geri alın.
