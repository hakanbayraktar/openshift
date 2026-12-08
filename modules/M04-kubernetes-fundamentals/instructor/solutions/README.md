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
| Durum | `DOCUMENTED` · VM provası: geçti (2026-12-08) |
| Tarih | 2026-12-08 |
| Kontrol edilenler | RHEL 10.3 GCP VM, `kind` v0.33.0, Kubernetes v1.37.0: `kubectl apply -f lab-04-09/ --dry-run=server` hatasız; bozuk dosyalardan başlayıp beş düzeltme sırayla uygulandı, her aşamada `check-lab-04-09.sh` beklenen sonucu verdi, son durumda `RESULT: all checks passed`. Düzeltilmiş dosyalar bu klasördekilerle yalnızca `# fix N:` yorumlarında farklı (`diff -u`). Hata 1 Kubernetes 1.37'de `strict decoding error: unknown field "spec.template.spec.ports"` ile reddedildi. `agnhost` tag listesi: `2.68.0` var, `2.68` yok (2026-12-07, 2026-12-08). |
| Kanıt | `../../evidence/LAB-04-09.md` |
