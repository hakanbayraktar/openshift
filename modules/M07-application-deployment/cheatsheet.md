# M07 — Hızlı Not Sayfası: Uygulama Dağıtımı

Yazdırılabilir tek sayfa. Yalnızca M07'de öğretilen komutlar. Kurs image'ı: `ghcr.io/hakanbayraktar/hello-web:v3` (adı tag'iyle yazın). Çıktılar örnektir; ayrıntı için ders notunun bölüm numaraları verilmiştir.

## 1. Dağıtım ve Service (5.1–5.3, 5.6)

| Komut | Ne yapar |
|---|---|
| `oc create deployment AD --image=IMAGE --port=8080` | Yalnızca Deployment oluşturur |
| `oc expose deployment AD --port=8080` | Deployment'ın seçicisiyle ClusterIP Service oluşturur |
| `oc new-app IMAGE --name=AD` | ImageStream + Deployment + Service + tetikleyici; **Route yok** |
| `oc new-app IMAGE --name=AD -o yaml` | Oluşturmadan nesneleri YAML olarak gösterir |
| `oc get endpointslices -l kubernetes.io/service-name=AD` | Service'in arkasındaki hazır Pod IP'leri (boşsa sorun var) |

## 2. Route ve TLS (5.4–5.5)

| Komut | Ne yapar |
|---|---|
| `oc expose service AD` | TLS'siz (HTTP) Route |
| `oc create route edge AD --service=SVC --insecure-policy=Redirect` | TLS router'da biter; HTTP'yi HTTPS'e yönlendirir |
| `oc create route passthrough AD --service=SVC --port=https` | Router çözmez; istemci Pod'un sertifikasını görür |
| `oc create route reencrypt AD --service=SVC --port=https` | Router çözer, Pod'a yeni TLS açar |
| `oc annotate service SVC service.beta.openshift.io/serving-cert-secret-name=SECRET` | Pod için `<svc>.<proje>.svc` sertifikası üretir |
| `openssl s_client -connect HOST:443 -servername HOST </dev/null 2>/dev/null \| openssl x509 -noout -subject -issuer` | Sunulan sertifikayı gösterir |

**Seçim:** edge = varsayılan tercih · passthrough = uygulama TLS'i/mTLS'i kendisi yönetir · re-encrypt = uçtan uca şifreleme + router'da HTTP özellikleri. `insecureEdgeTerminationPolicy` varsayılanı `None`: düz HTTP Route'a eşlenmez (503 sayfası). Passthrough'ta `Allow` desteklenmez.

## 3. Build ve ImageStream (5.7–5.8)

| Komut | Ne yapar |
|---|---|
| `oc new-app python:3.12-ubi9~GIT_URL --context-dir=DİZİN --name=AD` | Git'ten S2I: BuildConfig, ImageStream, Deployment, Service |
| `oc new-build GIT_URL --strategy=docker` | Yalnızca `Dockerfile` adını tanır; `Containerfile` için BuildConfig YAML'ı |
| `oc start-build AD --follow` | Yeni build başlatır ve logu izler (`--wait`: bitene kadar bekler) |
| `oc logs -f bc/AD` · `oc get builds` · `oc describe build AD-N` | Build logu, durumu ve olayları |
| `oc cancel-build AD-N` | Çalışan build'i durdurur |
| `oc get is` · `oc describe is AD` · `oc get istag` | ImageStream, etiket ve önceki digest'ler |
| `oc tag AD:latest AD:v1` | `v1`'i şu anki image'a sabitler |
| `oc import-image AD:ETİKET` | Harici image bilgisini yeniler |
| `oc set triggers deployment/AD` | Image tetikleyicilerini listeler |

## 4. Rollout, geri dönüş, ölçekleme (5.9–5.10)

| Komut | Ne yapar |
|---|---|
| `oc set env deployment/AD AD=DEĞER` | Ortam değişkeni ekler (yeni revizyon) |
| `oc set probe deployment/AD --readiness --get-url=http://:8080/readyz` | Readiness probe ekler (kesintisiz geçişin ön koşulu) |
| `oc rollout status deployment/AD --timeout=120s` | Rollout bitene kadar bekler |
| `oc rollout history deployment/AD [--revision=N]` | Revizyon listesi / bir revizyonun şablonu |
| `oc rollout undo deployment/AD [--to-revision=N]` | Pod şablonunun tamamını geri alır; **yeni numara** alır |
| `oc rollout pause\|resume\|restart deployment/AD` | Duraklat / sürdür / kademeli yeniden başlat |
| `oc scale deployment/AD --replicas=3` | Kopya sayısı; **revizyon oluşturmaz** |
| `oc patch deployment/AD --type=merge -p '{"spec":{"strategy":{"type":"Recreate","rollingUpdate":null}}}'` | Stratejiyi Recreate yapar |
| `oc set route-backends ROUTE A=90 B=10` | Ağırlıklı bölme (göreli; ilk Service birincil; listeyi yeniden yazar) |
| `oc set route-backends ROUTE [--adjust B=+40% \| --equal]` | Ağırlıkları gösterir / ayarlar |

RollingUpdate varsayılanı: `maxSurge` %25 (yukarı yuvarlanır), `maxUnavailable` %25 (aşağı yuvarlanır). `replicas: 4` → en çok 5 Pod, en az 3 hazır. Ağırlıklı Route'ta router zaten `roundrobin` kullanır; tarayıcı çerezi yüzünden hep aynı sürümü görebilir, `curl` ile ölçün. `oc new-app` Deployment'ında revizyon 1 yer tutucudur (Pod üretmez); geri dönmeden önce `--revision=N` ile image'ı okuyun.

## 5. İsteğin yolu ve NetworkPolicy (5.4.6–5.4.7)

```bash
oc get pods -l app=AD -o wide
oc get svc AD
oc get endpointslices -l kubernetes.io/service-name=AD
oc get route AD
oc exec m07-client -- curl -s -o /dev/null -w '%{http_code}\n' http://AD:8080/
oc get networkpolicy
```

İçten dışa: Pod → Service → EndpointSlice → Route → DNS/router. Pod `Running` ama Route 503 ise önce `EndpointSlice`'a bakın. Router'ı HostNetwork olan cluster'da (OpenShift Local) `allow-from-openshift-ingress` için **iki** seçici yazın:

```yaml
ingress:
- from:
  - namespaceSelector:
      matchLabels:
        policy-group.network.openshift.io/ingress: ""
  - namespaceSelector:
      matchLabels:
        policy-group.network.openshift.io/host-network: ""
```

## 6. Etiketle temizlik

```bash
oc delete all -l app=hello-app
oc delete deployment,service,buildconfig,imagestream -l app=notes-api
oc delete route notes-api
oc delete networkpolicy -l course-lab=lab-07-02
```

`all` Secret, ConfigMap ve NetworkPolicy'yi kapsamaz. Silmeden önce `oc whoami` ve `oc project -q`.

## 7. Sık hata belirtileri

| Belirti | İlk bakılacak yer |
|---|---|
| Route 503 "Application is not available" | `EndpointSlice` boş mu, `targetPort` doğru mu, seçici eşleşiyor mu |
| `CrashLoopBackOff` + `Permission denied` | Image root varsayıyor; `oc logs --previous POD`; OpenShift'e hazır image kullanın, `anyuid` vermeyin |
| `ImagePullBackOff` | Image adı/tag'i, private depo, Docker Hub hız sınırı (`oc describe pod`) |
| Build `Failed` + `fatal: unable to access` | Git adresi yanlış veya depo özel; `oc logs bc/AD` |
| `oc new-app` → `unable to locate any images ... "python:3.12-ubi9"` | Builder etiketi yok: `oc get istag -n openshift` |
| `oc rollout status` bitmiyor | Yeni Pod hazır değil: `oc get pods`, `oc logs --previous`, gerekirse `oc rollout undo` |
| Değişiklik var, rollout başlamıyor | Deployment duraklatılmış: `oc rollout resume deployment/AD` |
| NetworkPolicy sonrası Route 503 | Router HostNetwork ve `openshift-host-network`'te `ingress` etiketi yok (eski sürüm); `host-network` seçicisini ekleyin |
| `exceeded quota` | `oc describe quota`; eski nesneleri silin |
