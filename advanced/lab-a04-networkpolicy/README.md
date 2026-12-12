# A04 — NetworkPolicy ile Ağ Güvenliği

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `ghcr.io/hakanbayraktar/hello-web:v3`, `agnhost` | Route (443), Service (8080) |

## Amaç

- Bir projeye gelen bütün trafiği kapatmak ve gerekenleri tek tek açmak.
- Router'ın (Route) trafiğine izin veren politikayı yazmak.
- Başka bir projeden yalnızca belirli Pod'lara, belirli porttan erişim vermek.

## Ön Koşullar

- B05 ve B06 tamamlanmış olmalı (Service ve Route).
- Kendi projelerinizde politika yazmak için yönetici gerekmez; OpenShift Local'da `developer` da olur. Namespace etiketlerini okuduğunuz 5. adım `kubeadmin` ister. Developer Sandbox'ta tek projeniz olduğu için bu lab OpenShift Local'da yapılır.

## Mimari ve Çalışma Modeli

Ağ politikası (NetworkPolicy) yoksa projedeki Pod'lar her yerden bağlantı kabul eder. Bir politika bir Pod'u seçtiği anda o Pod'a yalnızca politikaların izin verdiği trafik ve Pod'un kendi node'undan gelen trafik girebilir; birden fazla politika varsa izinler toplanır. İzin verilmeyen paket reddedilmez, sessizce düşürülür: istemci zaman aşımı görür.

```mermaid
flowchart LR
    C1["client<br/>a04-netpol"] --> W["web Pod'ları<br/>a04-netpol"]
    C2["client<br/>a04-other"] -.-> W
    R["Router<br/>(Route web)"] --> W
```

## Adım Adım Uygulama Rehberi

### 1. Uygulama ve İstemciler

```bash
cd ~/openshift/advanced/lab-a04-networkpolicy
```

```bash
oc new-project a04-netpol
```

```bash
oc create deployment web --image=ghcr.io/hakanbayraktar/hello-web:v3 --replicas=2
```

```bash
oc expose deployment web --port=8080
```

```bash
oc create route edge web --service=web
```

```bash
oc run client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --labels=app=client
```

`agnhost` içinde `curl` olan küçük bir test image'ıdır; varsayılan komutu Pod'u ayakta tutar. `Warning: would violate PodSecurity` uyarısı yalnızca uyarıdır; Pod oluşur.

```bash
oc new-project a04-other --skip-config-write
```

`--skip-config-write` yeni projeyi açar ama sizi `a04-netpol`'de bırakır.

```bash
oc run client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --labels=app=client -n a04-other
```

```bash
oc wait --for=condition=Ready pod/client -n a04-other --timeout=120s
```

```bash
oc wait --for=condition=Ready pod --all --timeout=120s
```

### 2. Politika Yokken

```bash
oc exec client -- curl -s -m 5 -o /dev/null -w '%{http_code}\n' http://web:8080/
```

Aynı projeden `200`.

```bash
oc exec client -n a04-other -- curl -s -m 5 -o /dev/null -w '%{http_code}\n' http://web.a04-netpol.svc:8080/
```

Başka projeden de `200`: Service'in tam adı (`<servis>.<proje>.svc`) her projeden erişilebilir. `-m 5`, en çok 5 saniye bekler.

```bash
curl -sk -m 10 -o /dev/null -w '%{http_code}\n' "https://$(oc get route web -o jsonpath='{.spec.host}')/"
```

Route'tan `200`. Bundan sonra üç denemeyi tek komutla yapacaksınız:

```bash
cat starter/check.sh
```

```bash
bash starter/check.sh
```

Beklenen:

```text
same-namespace:  200
other-namespace: 200
route:           200
```

### 3. Her Şeyi Kapat: deny-all

```bash
cat starter/deny-all.yaml
```

`podSelector: {}` projedeki bütün Pod'ları seçer; `ingress` listesi olmadığı için hiçbir trafiğe izin yoktur.

```bash
oc apply -f starter/deny-all.yaml
```

```bash
bash starter/check.sh
```

Beklenen:

```text
same-namespace:  000
other-namespace: 000
route:           200
```

`000`: 5 saniyede yanıt yok, paketler düşürüldü. Route'un hâlâ `200` vermesi OpenShift Local'a özgüdür: tek node var ve router node'un kendi ağında çalışıyor. Pod'un kendi node'undan gelen trafik her zaman kabul edilir. Router'ın Pod'la aynı node'da olmadığı çok node'lu kümelerde bu istisna işe yaramaz; Route'u açık tutmak için 5. adımdaki politika gerekir.

### 4. Aynı Projeye İzin

```bash
cat starter/allow-same-namespace.yaml
```

```bash
oc apply -f starter/allow-same-namespace.yaml
```

```bash
bash starter/check.sh
```

Aynı proje `200`, başka proje `000`, Route `200`.

### 5. Router'a İzin

Çok node'lu kümede Route'un çalışması için router'a açıkça izin verilir. Router `openshift-ingress` projesinde çalışır; node'un kendi ağını (host network) kullanan router'ların trafiği `openshift-host-network` projesinden geliyormuş gibi değerlendirilir. İki projenin etiketlerine bakın (`kubeadmin` ile):

```bash
oc get namespace openshift-ingress openshift-host-network --show-labels
```

İki projede de `policy-group.network.openshift.io/ingress=` etiketi var; `openshift-host-network` ayrıca `policy-group.network.openshift.io/host-network=` taşır.

```bash
cat starter/allow-from-openshift-ingress.yaml
```

Aynı `from` listesindeki iki madde "veya" ile bağlıdır: router projesinden **veya** host ağından gelen trafik.

```bash
oc apply -f starter/allow-from-openshift-ingress.yaml
```

```bash
bash starter/check.sh
```

Sonuç değişmez: aynı proje `200`, başka proje `000`, Route `200`. OpenShift Local'da Route zaten açıktı; bu politika çok node'lu kümede Route'u açık tutar. Bu kümede `openshift-host-network` `ingress` etiketini de taşıdığı için birinci madde tek başına yeterdi; ikinci madde, etiketi taşımayan kurulumlar içindir.

### 6. Başka Projeden Dar İzin

```bash
cat starter/allow-client-from-other.yaml
```

`namespaceSelector` ve `podSelector` aynı maddede: ikisi birden uymalı (`a04-other` projesindeki `app=client` Pod'ları). Yalnızca `app=web` Pod'larına ve yalnızca TCP 8080'e izin verir.

```bash
oc apply -f starter/allow-client-from-other.yaml
```

```bash
bash starter/check.sh
```

Beklenen:

```text
same-namespace:  200
other-namespace: 200
route:           200
```

Aynı projede etiketi farklı bir Pod deneyin:

```bash
oc run intruder --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0 --labels=app=intruder -n a04-other
```

```bash
oc wait --for=condition=Ready pod/intruder -n a04-other --timeout=120s
```

```bash
oc exec intruder -n a04-other -- curl -s -m 5 -o /dev/null -w '%{http_code}\n' http://web.a04-netpol.svc:8080/
```

`000` ve `command terminated with exit code 28` (`curl` zaman aşımı): Proje doğru ama etiket `app=client` değil.

```bash
oc get networkpolicy
```

Beklenen:

```text
NAME                           POD-SELECTOR   AGE
allow-client-from-other        app=web        21s
allow-from-openshift-ingress   <none>         36s
allow-same-namespace           <none>         53s
deny-all                       <none>         73s
```

`<none>` projedeki bütün Pod'lar demektir. Dört politikanın izinleri toplanır; `deny-all` diğerlerini ezmez.

### 7. Aynısı Web Console'da

Console'da **Networking → NetworkPolicies**'i açın (Project: `a04-netpol`):

![NetworkPolicy listesi](images/01-console-networkpolicies.png)

1. `allow-client-from-other` yalnız `app=web` etiketli Pod'ları seçer.
2. Diğer üçü projedeki bütün Pod'ları seçer: `oc get networkpolicy` çıktısındaki `<none>` burada **All pods within a04-netpol** olarak yazar.

`allow-client-from-other`'a tıklayın; **Ingress rules** bölümü YAML'ı tabloya çevirir:

![Politikanın kuralı](images/02-console-policy-details.png)

1. **Target pods** `app=web`; **From** `a04-other` projesi (**NS selector**) ve o projedeki `app=client` Pod'ları (**Pod selector**), ikisi aynı satırda yani ikisi birden; **To ports** `TCP/8080`.

Politikayı Console'dan da yazabilirsiniz: **Create NetworkPolicy** bir düzenleyici açar; sağdaki **Schema** paneli `oc explain networkpolicy`'nin karşılığıdır.

## Temizlik

```bash
oc delete project a04-netpol a04-other
```
