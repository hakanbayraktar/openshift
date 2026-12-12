# A04 — NetworkPolicy ile Ağ Güvenliği

| Profil / Araçlar | Açık Portlar |
|---|---|
| `oc`, `curl`, `ghcr.io/hakanbayraktar/hello-web:v3`, `agnhost` | Route (443), Service (8080) |

## Amaç

- Bir projeye gelen bütün trafiği kapatmak ve gerekenleri tek tek açmak.
- Router'ın (Route) trafiğine izin veren politikayı yazmak.
- Başka bir projeden yalnızca belirli Pod'lara, belirli porttan erişim vermek.
- Pod'ların çıkış trafiğini (egress) kapatmak ve DNS'e çıkışı açık bırakmanın neden zorunlu olduğunu görmek.
- `curl` hata mesajından sorunun ad çözümlemede mi yoksa bağlantıda mı olduğunu ayırt etmek.

## Ön Koşullar

- B05 ve B06 tamamlanmış olmalı (Service ve Route).
- Kendi projelerinizde politika yazmak için yönetici gerekmez; OpenShift Local'da `developer` da olur. Namespace etiketlerini okuduğunuz 5. adım `kubeadmin` ister. Developer Sandbox'ta tek projeniz olduğu için bu lab OpenShift Local'da yapılır.

## Mimari ve Çalışma Modeli

Ağ politikası (NetworkPolicy) yoksa projedeki Pod'lar her yerden bağlantı kabul eder. Bir politika bir Pod'u seçtiği anda o Pod'a yalnızca politikaların izin verdiği trafik ve Pod'un kendi node'undan gelen trafik girebilir; birden fazla politika varsa izinler toplanır. İzin verilmeyen paket reddedilmez, sessizce düşürülür: istemci zaman aşımı görür. Aynı kurallar `policyTypes` içinde `Egress` olan politikalarda Pod'dan çıkan bağlantılara uygulanır (7–9. adımlar).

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

### 7. Dışarı Çıkışı Kapatmak (Egress)

Bir güvenlik denetimi "Pod'lar istedikleri yere bağlanamasın" der ve ekip çıkış trafiğini (egress) kapatır. Şimdiye kadarki dört politika yalnızca gelen trafiği (ingress) düzenliyordu.

```bash
cat starter/deny-egress.yaml
```

`policyTypes` içinde `Egress` var ama `egress` listesi yok: seçilen Pod'lar hiçbir yere bağlantı açamaz.

```bash
oc apply -f starter/deny-egress.yaml
```

```bash
oc exec client -- curl -sS -m 5 -o /dev/null -w '%{http_code}\n' http://web:8080/
```

`-sS` ilerleme çıktısını gizler ama hata mesajını gösterir.

Beklenen:

```text
000
curl: (28) Resolving timed out after 5002 milliseconds
command terminated with exit code 28
```

`Resolving timed out`: `curl` `web` adını IP adresine bile çeviremedi. DNS sorgusu da Pod'dan çıkan bir bağlantıdır ve o da kapandı. Web Pod'larının ingress izinleri burada işe yaramaz; paket `client`'tan hiç çıkmıyor. Gerçek kümelerde NetworkPolicy kaynaklı kesintilerin en sık nedeni budur: egress kapatılır, DNS unutulur ve uygulama her yere "bağlanamıyor" görünür.

### 8. DNS'e İzin

```bash
cat starter/allow-dns-egress.yaml
```

Küme DNS'i `openshift-dns` projesinde çalışır; politika bu projeye yalnızca DNS portlarından çıkışa izin verir. Neden hem 53 hem 5353? Pod'lar `dns-default` Service'ine 53 portundan sorar; Service sorguyu DNS Pod'larının dinlediği 5353 portuna iletir. Politika bu iletimden sonra, yani Pod'un portuna göre denetlenir. Bu lab hazırlanırken yalnızca 53'e izin veren bir politika denendi ve sonuç değişmedi: yine `Resolving timed out`.

```bash
oc apply -f starter/allow-dns-egress.yaml
```

```bash
oc exec client -- curl -sS -m 5 -o /dev/null -w '%{http_code}\n' http://web:8080/
```

Beklenen:

```text
000
curl: (28) Connection timed out after 5001 milliseconds
command terminated with exit code 28
```

Hata değişti: `Connection timed out`. Ad çözüldü, ama `web` Pod'una giden bağlantı hâlâ kapalı. Bu iki mesajın farkı, sorunun DNS'te mi yoksa hedefe giden yolda mı olduğunu söyler.

### 9. Aynı Projeye Çıkış

```bash
cat starter/allow-egress-same-namespace.yaml
```

`egress.to` altındaki `podSelector: {}` aynı projedeki bütün Pod'lar demektir.

```bash
oc apply -f starter/allow-egress-same-namespace.yaml
```

```bash
oc exec client -- curl -sS -m 5 -o /dev/null -w '%{http_code}\n' http://web:8080/
```

Beklenen:

```text
200
```

Bağlantı için iki izin birlikte gerekir: `client`'ın çıkışı (`allow-egress-same-namespace`) ve `web`'in girişi (`allow-same-namespace`). İnternete deneyin:

```bash
oc exec client -- curl -sS -m 5 -o /dev/null -w '%{http_code}\n' https://quay.io/
```

Beklenen:

```text
curl: (28) Connection timed out after 5001 milliseconds
000
command terminated with exit code 28
```

`quay.io` adı çözüldü (DNS açık) ama bağlantı düştü: internet kapalı kalır, çünkü izin yalnızca DNS'e ve aynı projeye. `a04-other`'daki `client` bundan etkilenmez; politikalar yalnızca kendi projelerindeki Pod'ları seçer.

### 10. Aynısı Web Console'da

Console'da **Networking → NetworkPolicies**'i açın (Project: `a04-netpol`):

![NetworkPolicy listesi](images/01-console-networkpolicies.png)

1. `allow-client-from-other` yalnız `app=web` etiketli Pod'ları seçer.
2. Diğerleri projedeki bütün Pod'ları seçer: `oc get networkpolicy` çıktısındaki `<none>` burada **All pods within a04-netpol** olarak yazar. Görüntü 7. adımdan önce alındı; sizin listenizde `deny-egress`, `allow-dns-egress` ve `allow-egress-same-namespace` de vardır.

`allow-client-from-other`'a tıklayın; **Ingress rules** bölümü YAML'ı tabloya çevirir:

![Politikanın kuralı](images/02-console-policy-details.png)

1. **Target pods** `app=web`; **From** `a04-other` projesi (**NS selector**) ve o projedeki `app=client` Pod'ları (**Pod selector**), ikisi aynı satırda yani ikisi birden; **To ports** `TCP/8080`.

Politikayı Console'dan da yazabilirsiniz: **Create NetworkPolicy** bir düzenleyici açar; sağdaki **Schema** paneli `oc explain networkpolicy`'nin karşılığıdır.

### 11. Kendiniz Deneyin

1. İnternete çıkışı açan `allow-internet-egress` adlı bir politika yazın: `to` altında `ipBlock` ile `cidr: 0.0.0.0/0`, `except` ile kümenin Pod ve Service ağları. Ağları `kubeadmin` ile `oc get network.config.openshift.io cluster -o jsonpath='{.spec.clusterNetwork} {.spec.serviceNetwork}'` gösterir. `https://quay.io/` denemesini tekrarlayın. Politikaya neden `quay.io` adını yazamıyorsunuz?
2. Çıkış kısıtını yalnızca `app=client` Pod'larına uygulayın. `app=tester` etiketli yeni bir `agnhost` Pod'u açın ve `quay.io`'ya `client`'tan ulaşılamazken `tester`'dan ulaşıldığını gösterin. Yalnızca `deny-egress`'in `podSelector`'ını değiştirmek neden yetmez?
3. `allow-egress-same-namespace`'i daraltın: yalnızca `app=web` Pod'larına ve yalnızca TCP 8080'e çıkış. `client`'tan `web`'e hâlâ `200` aldığınızı gösterin.

## Temizlik

```bash
oc delete project a04-netpol a04-other
```
