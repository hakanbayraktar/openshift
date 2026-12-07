# Terimler Sözlüğü

Bu sözlük, eğitim materyalinin tamamında kullanılan terimlerin tek kaynağıdır. Bir terim ilk geçtiğinde Türkçe karşılığı ve parantez içinde İngilizcesi yazılır; sonraki kullanımlarda aşağıdaki "Metinde kullanım" sütunu esas alınır.

Kubernetes ve OpenShift kaynak adları (`Pod`, `Deployment`, `Route` vb.) çevrilmez ve kod biçiminde yazılır.

## Nasıl kullanılır?

- Yeni bir modülde sözlükte olmayan bir terim geçiyorsa önce buraya eklenir, sonra metinde kullanılır.
- Satırlar alfabetik sıradadır (İngilizce terime göre).
- "İlk modül" sütunu, terimin ilk kez açıklandığı modülü gösterir.

## Genel ve Linux

| İngilizce | Türkçe karşılık | Metinde kullanım | İlk modül |
|---|---|---|---|
| command line interface (CLI) | komut satırı arayüzü | CLI | M00 |
| distribution | dağıtım | dağıtım | M01 |
| environment variable | ortam değişkeni | ortam değişkeni | M01 |
| file system | dosya sistemi | dosya sistemi | M01 |
| group | grup | grup | M01 |
| hardware virtualization | donanım sanallaştırma | donanım sanallaştırma | M00 |
| kernel | çekirdek | çekirdek (kernel) | M01 |
| log | günlük kaydı | log | M01 |
| package manager | paket yöneticisi | paket yöneticisi | M01 |
| permission | izin | izin | M01 |
| pipe | boru | pipe | M01 |
| process | süreç | süreç | M01 |
| redirection | yönlendirme | yönlendirme | M01 |
| repository (Git) | depo | repo | M00 |
| service (systemd) | servis | servis | M01 |
| shell | kabuk | shell | M01 |
| terminal | terminal | terminal | M00 |
| user | kullanıcı | kullanıcı | M01 |
| version control | sürüm kontrolü | sürüm kontrolü | M00 |

## Ağ

| İngilizce | Türkçe karşılık | Metinde kullanım | İlk modül |
|---|---|---|---|
| default gateway | varsayılan ağ geçidi | varsayılan ağ geçidi | M02 |
| DNS record | DNS kaydı | DNS kaydı | M02 |
| IP address | IP adresi | IP adresi | M02 |
| network address translation (NAT) | ağ adresi dönüştürme | NAT | M02 |
| port | port | port | M02 |
| protocol | protokol | protokol | M02 |
| routing | yönlendirme (ağ) | routing | M02 |
| subnet | alt ağ | alt ağ (subnet) | M02 |
| TLS certificate | TLS sertifikası | sertifika | M02 |

## Container

| İngilizce | Türkçe karşılık | Metinde kullanım | İlk modül |
|---|---|---|---|
| container | container | container | M03 |
| container image | container imajı | image | M03 |
| Containerfile | Containerfile | `Containerfile` | M03 |
| control group (cgroup) | kontrol grubu | cgroup | M03 |
| layer | katman | katman (layer) | M03 |
| namespace (Linux) | Linux ad alanı | Linux namespace | M03 |
| registry | imaj deposu | registry | M03 |
| rootless | root yetkisi olmadan | rootless | M03 |
| tag | etiket (imaj) | tag | M03 |
| volume | birim | volume | M03 |

## Kubernetes ve OpenShift

| İngilizce | Türkçe karşılık | Metinde kullanım | İlk modül |
|---|---|---|---|
| cluster | küme | cluster | M04 |
| control plane | kontrol düzlemi | control plane | M04 |
| declarative | bildirimsel | bildirimsel (declarative) | M04 |
| imperative | buyurgan | buyurgan (imperative) | M04 |
| label | etiket | label | M04 |
| manifest | bildirim dosyası | manifest | M04 |
| namespace (Kubernetes) | ad alanı | namespace | M04 |
| node | düğüm | node | M04 |
| PersistentVolume (PV) | kalıcı birim | `PersistentVolume` (PV) | M04 |
| PersistentVolumeClaim (PVC) | kalıcı birim talebi | `PersistentVolumeClaim` (PVC) | M04 |
| probe | sağlık kontrolü | probe | M04 |
| project (OpenShift) | proje | project | M06 |
| resource limit | kaynak sınırı | limit | M04 |
| resource request | kaynak isteği | request | M04 |
| rollout | yeni sürümün kademeli devreye alınması | rollout | M07 |
| selector | seçici | selector | M04 |
| Source-to-Image (S2I) | kaynaktan imaja | S2I | M07 |
| workload | iş yükü | iş yükü | M04 |
