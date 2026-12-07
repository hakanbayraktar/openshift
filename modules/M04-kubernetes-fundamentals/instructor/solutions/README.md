# M04 Çözüm Dosyaları (Eğitmen)

Bu klasör, M04 challenge lablarının düzeltilmiş manifest'lerini içerir. Öğrencilerle challenge bitmeden paylaşmayın.

## LAB-04-09 — Bozuk Manifest'leri Onarın

`lab-04-09/` altındaki üç dosya, `labs/files/lab-04-09/` altındaki bozuk dosyaların düzeltilmiş halidir. Her düzeltilen satırda İngilizce kısa bir `# fix N:` yorumu vardır.

| # | Katman | Dosya | Bozuk hali | Düzeltme |
|---|---|---|---|---|
| 1 | A — API sunucusu reddeder | `02-deployment.yaml` | `ports:` Pod spec düzeyinde (`spec.template.spec.ports`, bilinmeyen alan) | `ports:` container'ın altına taşındı |
| 2 | B — Pod başlamaz | `02-deployment.yaml` | `agnhost:2.68` (registry'de bu tag yok) | `agnhost:2.68.0` |
| 3 | B — Pod başlamaz | `02-deployment.yaml` | `configMapRef.name: shop-config` (`CreateContainerConfigError`) | `shop-settings` (Kural 2: ConfigMap'in adı değişmez) |
| 4 | C — trafik ulaşmaz | `03-service.yaml` | `selector: app: shop-web` (EndpointSlice boş) | `app: shop` |
| 5 | C — trafik ulaşmaz | `03-service.yaml` | `targetPort: 80` (bağlantı reddedilir) | `targetPort: 8080` |

`01-configmap.yaml` hatasızdır; klasör tek başına uygulanabilsin diye aynen kopyalandı.

Farkı görmek için:

```bash
diff -u labs/files/lab-04-09/02-deployment.yaml instructor/solutions/lab-04-09/02-deployment.yaml
diff -u labs/files/lab-04-09/03-service.yaml instructor/solutions/lab-04-09/03-service.yaml
```

Komutları modül klasöründen (`modules/M04-kubernetes-fundamentals/`) çalıştırın.

Ders öncesi provada çözümü uygulayıp otomatik denetimi çalıştırabilirsiniz:

```bash
kubectl apply -f instructor/solutions/lab-04-09/
kubectl run client --image=registry.k8s.io/e2e-test-images/agnhost:2.68.0
../../scripts/m04/check-lab-04-09.sh
```

## Doğrulama durumu

| Alan | Değer |
|---|---|
| Durum | `STATICALLY_VALIDATED` (yalnızca YAML sözdizimi, `ruby -ryaml` ile ayrıştırıldı) |
| Tarih | 2026-12-07 |
| Kontrol edilenler | `agnhost` tag listesi `registry.k8s.io/v2/e2e-test-images/agnhost/tags/list` üzerinden okundu: `2.68.0` var, `2.68` yok (2026-12-07) |
| Kontrol edilmeyenler | `kubectl apply --dry-run` ve gerçek cluster'da çalıştırma; Kubernetes 1.37'nin hata 1'i `strict decoding error` ile reddettiği doğrulanmadı |
