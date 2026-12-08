# LAB-17-07 dosyaları — Challenge 1 yardımcı betiği

Bu dizin, LAB-17-07 Challenge 1'deki ("Sıfır replica'lı yeni bir havuz") JSON dönüşümünü yapan küçük bir Python betiği içerir.

> **İpucu — Önce elle deneyin:** Challenge'ın amacı hangi alanların neden değişmesi gerektiğini **sizin** bulmanızdır. Betik bir başvuru (reference) çözümüdür: önce dışa aktardığınız `MachineSet`'i elle düzenleyin, sonra sonucunuzu betiğin çıktısıyla karşılaştırın.

| Dosya | Amaç |
|---|---|
| `machineset-to-infra.py` | Dışa aktarılmış bir worker `MachineSet` JSON'unu sıfır replica'lı bir infra `MachineSet`'e çevirir ve standart çıktıya yazar. Cluster'a bağlanmaz |

## Betiğin yaptığı değişiklikler

- `metadata.name` → verdiğiniz yeni ad (ör. `<infraID>-infra-<AZ>`); `spec.replicas` → `0`.
- `status` ve sunucunun atadığı alanlar (`uid`, `resourceVersion`, `creationTimestamp`, `generation`, `managedFields`, `annotations`) silinir.
- `spec.selector.matchLabels` ve şablon etiketlerindeki `machine.openshift.io/cluster-api-machineset` yeni adı alır. Eski ad kalırsa yeni `MachineSet` eski havuzun `Machine`'lerini kendi sayar ve `replicas: 0` yüzünden onları **silmeye** kalkabilir.
- Şablondaki `machine.openshift.io/cluster-api-machine-role` ve `-type` etiketleri `infra` olur; node'lara `node-role.kubernetes.io/infra: ""` etiketi eklenir.

## Kullanım

Gerekli yetki: `openshift-machine-api` namespace'inde `MachineSet` okuma/oluşturma/silme (kursta `kubeadmin` / cluster-admin). Ortam: `ENV-10 (AWS IPI)` cluster'ı.

```bash
source ~/ocp-install/aws-session.env
export KUBECONFIG="$INSTALL_DIR/auth/kubeconfig"
mkdir -p ~/m17
INFRA_ID=$(oc get infrastructure cluster -o jsonpath='{.status.infrastructureName}')
MS=$(oc get machinesets.machine.openshift.io -n openshift-machine-api -o jsonpath='{.items[0].metadata.name}')
NEW="${INFRA_ID}-infra-${MS##*-worker-}"
oc get machinesets.machine.openshift.io "$MS" -n openshift-machine-api -o json > ~/m17/ms-orig.json
python3 "$REPO_DIR/modules/M17-cloud-provisioning-aws-installation/labs/files/lab-17-07/machineset-to-infra.py" \
  "$NEW" ~/m17/ms-orig.json > ~/m17/ms-infra.json
oc apply --dry-run=server -f ~/m17/ms-infra.json
```

**Açıklama:**

- `${MS##*-worker-}`: Kabuk dizgi işlemi; adın `-worker-`'dan sonraki kısmını (AZ) alır.
- `machineset-to-infra.py NEW INPUT`: Yalnızca JSON'u dönüştürür; geçersiz bir Kubernetes adı verilirse hata verip çıkar.
- `oc apply --dry-run=server`: Nesne API sunucusunda doğrulanır ama kaydedilmez. Oluşturma ve silme adımları LAB-17-07 Challenge 1'dedir; `replicas: 0` olduğu için hiçbir EC2 instance'ı açılmaz.

Temizlik: `oc delete machinesets.machine.openshift.io "$NEW" -n openshift-machine-api` (oluşturduysanız) ve `rm -f ~/m17/ms-orig.json ~/m17/ms-infra.json`.

## Doğrulama durumu

| Alan | Değer |
|---|---|
| Durum | `STATICALLY_VALIDATED` — `python3 -m py_compile` ve elle yazılmış örnek bir `MachineSet` JSON'u üzerinde çıktı kontrolü |
| Doğrulanmadı | Gerçek bir cluster'da `oc apply --dry-run=server` (kursun AWS cluster'ı yok, bütçe 0); infra etiket kuralının resmî belgedeki örnekle birebir uyumu |
