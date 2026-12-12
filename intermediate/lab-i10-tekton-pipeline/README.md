# I10 — Tekton ile CI Pipeline: Test, Build, Dağıtım

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `tkn`, `curl`, `git`; OpenShift Pipelines 1.24; `applications/notes-app/api` | 443 (uygulama Route'u), 80 (EventListener Route'u) |

## Amaç

- OpenShift Pipelines'ı (Tekton) kurmak ve hazır gelen Task'ları tanımak.
- Kendi Task'ınızı yazmak: notes-api'nin birim testleri.
- Kodu çeken, test eden, image'ı build eden ve dağıtan bir Pipeline kurmak.
- Pipeline'ı elle, `tkn` ile ve bir Git push olayıyla (EventListener) başlatmak.
- Başarısız bir çalıştırmada sonraki adımların atlandığını görmek.

## Ön Koşullar

- I09 tamamlanmış olmalı (Containerfile, iç registry).
- 1. adım küme yöneticisi ister (`kubeadmin`) ve kümede bir kez yapılır. Lab'ın geri kalanı `developer` ile çalışır.
- `git` (depoyu indirirken kullandınız).
- Developer Sandbox'ta OpenShift Pipelines kurulu gelir: 1. adımı atlayın, proje açmadan kendi projenizde çalışın.

## Mimari ve Çalışma Modeli

I09'da build'i `oc start-build` ile siz başlattınız ve sonucu gözle kontrol ettiniz. Sürekli entegrasyonda (Continuous Integration, CI) bu iş bir hatta (Pipeline) bağlanır: Her değişiklikte aynı adımlar aynı sırayla çalışır. Bir adım başarısız olursa sonrakiler çalışmaz; testi geçmeyen kod image'a dönüşmez.

Tekton'da her adım (Task) ayrı bir Pod'da çalışır. Task'lar arasındaki dosyalar ortak bir çalışma alanında (workspace), burada bir PVC'de durur.

```mermaid
flowchart LR
    G["GitHub<br/>new-openshift"] -->|push olayı| EL["EventListener"]
    U["oc create / tkn"] --> PR["PipelineRun"]
    EL --> PR
    PR --> F["fetch<br/>git-clone"] --> T["test<br/>unit-test"] --> B["build<br/>buildah"] --> D["deploy<br/>openshift-client"]
    F -.-> W[("PVC source")]
    T -.-> W
    B -.-> W
    B --> IS["ImageStream<br/>notes-api"]
    D --> DEP["Deployment notes-api<br/>image@sha256:..."]
```

| Nesne | Ne yapar |
|---|---|
| `Task` | Sırayla çalışan adımlar (step); her adım bir container |
| `Pipeline` | Task'ların sırası, parametreleri ve ortak workspace'i |
| `PipelineRun` / `TaskRun` | Bir çalıştırmanın kaydı: parametreler, durum, loglar, sonuçlar |
| `EventListener` | HTTP uç noktası; gelen olaydan PipelineRun üretir |

## Adım Adım Uygulama Rehberi

### 1. OpenShift Pipelines'ı Kurma (yönetici, bir kez)

```bash
oc login -u kubeadmin https://api.crc.testing:6443
```

```bash
cd ~/openshift/intermediate/lab-i10-tekton-pipeline
```

```bash
oc apply -f setup/pipelines-operator.yaml
```

Kurulum birkaç dakika sürer. Bu komut, Pipelines hazır olana kadar bekler:

```bash
oc wait tektonconfig/config --for=condition=Ready --timeout=600s
```

Beklenen:

```text
tektonconfig.operator.tekton.dev/config condition met
```

Operator'ü CLI'dan kurduğunuz için Console eklentisini kendiniz açın (Console'dan kurarken bu, kurulum formundaki **Console plugin: Enable** seçeneğidir):

```bash
oc patch consoles.operator.openshift.io cluster --type=json -p '[{"op":"add","path":"/spec/plugins/-","value":"pipelines-console-plugin"}]'
```

Console Pod'u yeniden başlar; açık oturumunuz düşer ve tekrar giriş yaparsınız.

Pipelines'ın getirdiği hazır Task'lar `openshift-pipelines` projesindedir:

```bash
oc get tasks -n openshift-pipelines | grep -E '^(git-clone|buildah|openshift-client|s2i-python) '
```

Beklenen (yaşlar farklı olur):

```text
buildah                     64m
git-clone                   64m
openshift-client            64m
s2i-python                  64m
```

`tkn` istemcisini cluster'ın kendisinden indirin:

```bash
mkdir -p ~/bin && curl -sSLk https://tkn-cli-serve-openshift-pipelines.apps-crc.testing/tkn/tkn-linux-amd64.tar.gz | tar xzf - -C ~/bin ./tkn
```

macOS'ta adres `tkn-macos-arm64.tar.gz` (Apple Silicon) ya da `tkn-macos-amd64.tar.gz`'dir. Aynı bağlantılar Console'da sağ üstteki **?** → **Command Line Tools** sayfasında da vardır.

```bash
tkn version
```

Beklenen:

```text
Client version: 0.46.3
Chains version: v0.29.9
Pipeline version: v1.15.5
Triggers version: v0.37.3
Operator version: v0.81.3
```

```bash
oc login -u developer https://api.crc.testing:6443
```

### 2. Proje ve Çalışma Alanı

```bash
oc new-project i10-pipelines
```

Pipelines, her yeni projede `pipeline` adında bir ServiceAccount oluşturur. Build'i bu hesap yapar; image push ve dağıtım yetkileri ona verilmiştir. Hesabın oluşmasını bekleyin:

```bash
until oc get sa pipeline >/dev/null 2>&1; do sleep 2; done; oc get sa pipeline
```

Task'ların paylaşacağı PVC'yi oluşturun:

```bash
oc apply -f manifests/pvc.yaml
```

### 3. Kendi Task'ınız: Birim Testleri

```bash
cat manifests/task-unit-test.yaml
```

Task tek adımlıdır: Python image'ında, workspace'teki kodun klasöründe `unittest` çalıştırır. Test başarısız olursa komut sıfırdan farklı kodla çıkar ve Task başarısız sayılır.

```bash
oc apply -f manifests/task-unit-test.yaml
```

### 4. Pipeline

```bash
cat manifests/pipeline.yaml
```

Dikkat edilecekler:

- `resolver: cluster`: `git-clone`, `buildah` ve `openshift-client` sizin projenizde değil, `openshift-pipelines` projesinde durur. Pipeline onları oradan çağırır.
- `runAfter`: Sıra bununla kurulur. `runAfter` olmayan Task'lar aynı anda başlar.
- `$(context.pipelineRun.namespace)`: Projenin adı. Image adresi projeden projeye değişse de Pipeline aynı kalır.
- `$(tasks.build.results.IMAGE_DIGEST)`: `buildah` Task'ının ürettiği sonuç (result). Deploy, image'ı etiketle değil özetle (`@sha256:...`) kullanır. Böylece çalışan Pod'un hangi build'den geldiği kesin bellidir.

```bash
oc apply -f manifests/pipeline.yaml
```

```bash
tkn pipeline list
```

### 5. İlk Çalıştırma

```bash
cat manifests/pipelinerun.yaml
```

`generateName` her çalıştırmaya yeni bir ad verir; bu yüzden `apply` değil `create` kullanılır:

```bash
oc create -f manifests/pipelinerun.yaml
```

Logları canlı izleyin. İlk çalıştırma image'ları çektiği için 3 dakika kadar sürer:

```bash
tkn pipelinerun logs --last -f
```

Beklenen (son satırlar):

```text
[deploy : oc] Running Script /scripts/oc-client.sh
[deploy : oc] deployment.apps/notes-api created
[deploy : oc] Waiting for deployment "notes-api" rollout to finish: 0 of 1 updated replicas are available...
[deploy : oc] deployment "notes-api" successfully rolled out
```

```bash
tkn pipelinerun describe --last
```

Beklenen (son bölüm):

```text
Taskruns

 NAME                     TASK NAME   STARTED          DURATION   STATUS
 notes-api-mvnhx-deploy   deploy      18 seconds ago   18s        Succeeded
 notes-api-mvnhx-build    build       1 minute ago     1m31s      Succeeded
 notes-api-mvnhx-test     test        1 minute ago     6s         Succeeded
 notes-api-mvnhx-fetch    fetch       2 minutes ago    57s        Succeeded
```

Her Task bir Pod'da çalıştı ve işini bitirip kapandı:

```bash
oc get pods
```

Testin çıktısı `test` TaskRun'ının logundadır. `-t` ile yalnız o Task'ın logunu alın:

```bash
tkn pipelinerun logs --last -t test | tail -4
```

Beklenen:

```text
[test : unittest] Ran 45 tests in 0.012s
[test : unittest] 
[test : unittest] OK

```

### 6. Dağıtılan Uygulama

```bash
oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

Beklenen (özet farklı olur):

```text
image-registry.openshift-image-registry.svc:5000/i10-pipelines/notes-api@sha256:bf92590ad18543e9397e47c15b7db79243b83499889edee64a84631f1a0376f6
```

Özet, `build` TaskRun'ının sonucu (`IMAGE_DIGEST`) ile aynıdır:

```bash
oc get taskrun -l tekton.dev/pipelineTask=build -o custom-columns=NAME:.metadata.name,DIGEST:.status.results[0].value
```

Beklenen:

```text
NAME                    DIGEST
notes-api-mvnhx-build   sha256:bf92590ad18543e9397e47c15b7db79243b83499889edee64a84631f1a0376f6
```

Uygulamayı dışarı açın:

```bash
oc expose deployment notes-api --port=8080
```

```bash
oc create route edge notes-api --service=notes-api
```

```bash
curl -s https://$(oc get route notes-api -o jsonpath='{.spec.host}')/api/version -k; echo
```

Beklenen:

```text
{"app": "notes-api", "version": "v1", "env": "local", "hostname": "notes-api-59c8564dbf-ns57r", "store": "memory"}
```

### 7. Başarısız Çalıştırma

Pipeline'ı `tkn` ile, var olmayan bir dalla başlatın:

```bash
tkn pipeline start notes-api -p git-revision=no-such-branch -w name=source,claimName=source -s pipeline --use-param-defaults --showlog
```

`fetch` hata verir. Sonucu okuyun:

```bash
tkn pipelinerun describe --last | sed -n '/Taskruns/,$p'
```

Beklenen:

```text
Taskruns

 NAME                        TASK NAME   STARTED         DURATION   STATUS
 notes-api-run-9cxbx-fetch   fetch       8 seconds ago   8s         Failed(StepFailed)

Skipped Tasks

 NAME
 test
 build
 deploy
```

`test`, `build` ve `deploy` hiç çalışmadı. Çalışan uygulamaya dokunulmadı:

```bash
oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

Özet 6. adımdakiyle aynı. Test başarısız olsaydı da sonuç aynı olurdu: bozuk kod image'a dönüşmez, dağıtılmaz.

### 8. Push Olayıyla Başlatma

Gerçek bir depoda Pipeline'ı kimse elle başlatmaz; Git sunucusu her push'ta bir webhook gönderir.

```bash
cat manifests/triggers.yaml
```

- `TriggerBinding`: Olayın JSON gövdesinden değer alır. `body.after` push edilen commit'tir.
- `TriggerTemplate`: Bu değerlerle yeni bir PipelineRun oluşturur.
- `EventListener`: Olayları dinleyen Service ve Pod. CEL filtresi yalnız `new-openshift` dalına gelen push'ları geçirir.

```bash
oc apply -f manifests/triggers.yaml
```

```bash
oc get pods -l eventlistener=notes-api -w
```

`el-notes-api-...` Pod'u `Running` olunca `Ctrl+C` ile çıkın. EventListener'ı dışarı açın:

```bash
oc expose service el-notes-api
```

```bash
EL=http://$(oc get route el-notes-api -o jsonpath='{.spec.host}')
```

OpenShift Local'a GitHub'dan webhook gelemez. GitHub'ın göndereceği olayın küçük bir örneğini kendiniz gönderin:

```bash
cat manifests/push-event.json
```

Önce başka bir daldan gelmiş gibi:

```bash
COMMIT=$(git ls-remote https://github.com/hakanbayraktar/openshift.git refs/heads/new-openshift | cut -f1); echo $COMMIT
```

```bash
sed -e "s/COMMIT/$COMMIT/" -e 's/new-openshift/main/' manifests/push-event.json | curl -s -X POST -H 'Content-Type: application/json' -d @- $EL; echo
```

```bash
tkn pipelinerun list
```

EventListener olayı kabul etti (`eventID` döndü), ama yeni PipelineRun yok: CEL filtresi `main`'i geçirmedi. Şimdi `new-openshift`'ten:

```bash
sed "s/COMMIT/$COMMIT/" manifests/push-event.json | curl -s -X POST -H 'Content-Type: application/json' -d @- $EL; echo
```

```bash
tkn pipelinerun list
```

Beklenen:

```text
NAME                   STARTED          DURATION   STATUS
notes-api-push-dnzrs   5 seconds ago    ---        Running
notes-api-run-9cxbx    3 minutes ago    8s         Failed
notes-api-mvnhx        6 minutes ago    2m53s      Succeeded
```

```bash
tkn pipelinerun logs --last -f | grep -E 'parsed revision|deploy : oc'
```

Beklenen:

```text
[fetch : prepare-and-run] ---> Phase: Reporting parsed revision SHA '63d435050829a8d86a05a874fd68576392188d6b'...
[deploy : oc] Running Script /scripts/oc-client.sh
[deploy : oc] deployment.apps/notes-api configured
[deploy : oc] deployment "notes-api" successfully rolled out
```

Pipeline, olaydaki commit'i çekti; yeni image yeni bir özetle dağıtıldı:

```bash
oc get deployment notes-api -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

> **Not:** Gerçek bir GitHub deposunda EventListener'ın Route adresini deponun **Settings → Webhooks** sayfasına yazarsınız. Bunun için küme internetten erişilebilir olmalıdır. Webhook'u bir gizli anahtarla (secret) doğrulamak için CEL yerine `github` interceptor'ı kullanılır.

### 9. Aynısı Web Console'da

Console'da sol menüden **Pipelines → Pipelines**'ı açın (Project: `i10-pipelines`) ve `notes-api`'ye tıklayın:

![notes-api Pipeline'ı](images/01-console-pipeline.png)

1. Task'ların sırası: `fetch → test → build → deploy`.
2. **Actions → Start**: Pipeline'ı formdan başlatır. Parametreleri ve workspace'i form sorar.
3. **TriggerTemplates**: Bu Pipeline'ı başlatan tetikleyici ve EventListener'ın adresi (8. adım).

Üstteki **PipelineRuns** sekmesine geçin:

![PipelineRun listesi](images/02-console-pipelineruns.png)

1. Elle (`notes-api-...`, `notes-api-run-...`) ve push olayıyla (`notes-api-push-...`) başlatılan çalıştırmalar; 7. adımdaki başarısız çalıştırma `Failed`.
2. **Task status** çubuğu: Her Task'ın sonucu bir renk. Başarısız çalıştırmada yalnız `fetch` çalıştı.

Başarılı bir PipelineRun'ı açıp **Logs** sekmesinde `test`'i seçin:

![test Task'ının logu](images/03-console-test-log.png)

1. Soldaki Task listesi: Her Task'ın logu ayrı.
2. `unittest` adımının çıktısı: `Ran ... tests` ve `OK`.

### 10. Kendiniz Deneyin

1. Pipeline'ı `tkn` ile `context-dir` parametresini yanlış yazarak (`applications/notes-app/apii`) başlatın. Hangi Task başarısız oldu, hangileri atlandı, logda hata ne diyor? Çalışan uygulamanın image özeti değişti mi?
2. `unit-test` Task'ını örnek alarak, aynı image ve klasörde `python3 -m compileall -q .` çalıştıran bir `compile` Task'ı yazın. `manifests/pipeline.yaml`'ın bir kopyasında bu Task'ı `fetch`'ten sonra `test` ile aynı anda çalıştırın; `build` ikisini de beklesin (`runAfter`). `tkn pipelinerun describe --last` çıktısında iki Task'ın başlama zamanlarını karşılaştırın. Bitince `compile` Task'ını silin ve asıl Pipeline'ı `manifests/pipeline.yaml`'dan yeniden uygulayın.
3. `oc rollout undo deployment/notes-api` ile önceki image özetine dönün ve özeti not edin. Sonra Pipeline'ı yeniden çalıştırın. Hangi özet yayında kaldı, neden? Gerçek bir projede geri almanın kalıcı olması için ne yapardınız?

## Temizlik

```bash
oc delete project i10-pipelines
```

Developer Sandbox'ta projeyi silmeyin; bu lab'ın nesnelerini silin:

```bash
oc delete -f manifests/triggers.yaml -f manifests/pipeline.yaml -f manifests/task-unit-test.yaml
```

```bash
oc delete pipelinerun --all; oc delete route el-notes-api notes-api; oc delete service notes-api; oc delete deployment notes-api; oc delete is notes-api; oc delete pvc source
```

OpenShift Pipelines'ı kümede bırakın; P02 de kullanır.
