# M04 — VM Provası Kanıt Dizini

Bu dizin, M04 lablarının kursun GCP lab VM'inde yapılan provasının kanıtlarını listeler. Bütün lablar `DOCUMENTED` durumundadır; prova sonucu her labın "Doğrulama Durumu" tablosunda da yazar.

| Alan | Değer |
|---|---|
| Tarih | 2026-12-08 |
| Ortam | GCP Compute Engine VM, RHEL 10.3 PAYG image, SELinux `Enforcing`, rootless Podman 6.1.4 (ENV-02 düzeni) |
| Sürümler | `kind` v0.33.0, `kindest/node:v1.37.0` (containerd 2.3.4), `kubectl` v1.37.3, kube-proxy `nftables` |
| Kullanıcı | Çıktılarda `kullaniciadi` olarak maskelendi |

## Lablar

| Lab | Prova sonucu | Gerçek çıktıların yeri |
|---|---|---|
| LAB-04-01 — Yerel cluster ve kubectl | geçti | Lab metnindeki "Gerçek çıktı" blokları |
| LAB-04-02 — Pod, namespace, YAML | geçti | Lab metni |
| LAB-04-03 — Deployment, ReplicaSet | geçti | Lab metni; bozuk güncellemede 3 eski Pod çalışır kaldı (`3/4`) |
| LAB-04-04 — Service, label, selector | geçti | Lab metni |
| LAB-04-05 — ConfigMap, Secret | geçti | Lab metni; ConfigMap volume güncellemesi ~80 sn |
| LAB-04-06 — Probe, request, limit | geçti | Lab metni; `OOMKilled` rootless `kind`'da çalıştı |
| LAB-04-07 — Job, CronJob | geçti | Lab metni |
| LAB-04-08 — PVC ve Ingress | geçti; isteğe bağlı Adım 7 (Ingress) `FAILED` (rootless Podman, proxy aşaması) | Lab metni |
| LAB-04-09 — Bozuk manifest'ler (challenge) | geçti | [`LAB-04-09.md`](LAB-04-09.md) |

Challenge çözümlerinin gerçek çıktıları `instructor/challenge-solutions.md` içinde "Gerçek çıktı (RHEL 10.3 GCP VM, 2026-12-08)" başlıklı bloklardadır.

> **Not:** LAB-04-01..08 provasının çıktıları doğrudan lab metinlerine işlendi; bu labların "Doğrulama Durumu" tablosundaki "Kanıt" satırı bu sayfaya bağlanır. Ayrı kanıt dosyası şu an yalnızca LAB-04-09 için vardır.

## Prova sonrası

Prova bitince `m04` cluster'ı silindi (`kind delete cluster --name m04`) ve Podman'da container bırakılmadı. Kendi ortamınızda cluster'ı CAP-00 için tutmanız önerilir (LAB-04-09 Temizlik bölümü).
