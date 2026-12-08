# OpenShift Sıfırdan Uzmanlığa

Lab ve proje temelli, Türkçe bir Red Hat OpenShift eğitim programı. Hiçbir ön bilgi varsaymadan Linux ve container temellerinden başlar; OpenShift yönetimi, cluster kurulumu, OpenShift Virtualization (KubeVirt), platform mühendisliği, güvenlik, gözlemlenebilirlik ve felaket kurtarmaya kadar ilerler.

Materyal hem **kendi kendine çalışma** hem de **eğitmen eşliğinde sınıf eğitimi** için tasarlanmıştır.

> **Durum:** Hazırlık aşaması (Faz 0). İçerik modül modül eklenmektedir. Her lab, gerçek bir ortamda çalıştırılıp doğrulandıktan sonra "doğrulandı" olarak işaretlenir.

## Kimler için?

- OpenShift'e sıfırdan başlamak isteyen sistem yöneticileri ve geliştiriciler
- Kubernetes bilen ve OpenShift yönetimine geçmek isteyenler
- Sanal makine iş yüklerini OpenShift Virtualization üzerinde çalıştırmak isteyen altyapı ekipleri
- Platform mühendisliği ve SRE pratiklerini öğrenmek isteyenler

## Seviyeler

| Seviye | Odak | Modüller |
|---|---|---|
| Seviye 0 — Ön Hazırlık | Linux, ağ, container (Podman), Kubernetes temel kavramları | M00–M04 |
| Seviye 1 — Başlangıç | OpenShift'e giriş, web console ve `oc`, uygulama dağıtımı | M05–M08 |
| Seviye 2 — Orta / Yönetici | OpenShift mimarisi ve yönetimi, ağ, depolama, kurulum, cluster yaşam döngüsü | M09–M19 |
| Seviye 3 — İleri | KVM, KubeVirt, OpenShift Virtualization, otomasyon, CI/CD, GitOps, Developer Platform, SSO | M20–M31 |
| Seviye 4 — Uzman | Autoscaling, güvenlik, observability ve SRE, yedekleme ve DR, sorun giderme, capstone | M32–M37 |

## Modül listesi

Tablo modülleri kimlik sırasıyla listeler; öğretim sırası farklıdır. Öğretim sırası, süreler, ön koşullar ve lab ortamları için [Kurs Programı](docs/program.md) sayfasına bakın.

| ID | Modül | Seviye |
|---|---|---|
| M00 | Kursa Giriş ve Çalışma Ortamının Hazırlanması | 0 |
| M01 | Linux Temelleri | 0 |
| M02 | Ağ Temelleri | 0 |
| M03 | Container Temelleri: Podman | 0 |
| M04 | Kubernetes Temel Kavramları | 0 |
| M05 | Red Hat Ekosistemi ve OpenShift'e Giriş | 1 |
| M06 | OpenShift ile İlk Adımlar: Web Console, `oc` ve Projeler | 1 |
| M07 | Uygulama Dağıtımı: Deployment, Service, Route ve Build | 1 |
| M08 | Uygulama Yapılandırması, Kalıcı Veri ve Temel Sorun Giderme | 1 |
| M09 | OpenShift Mimarisi | 2 |
| M10 | OpenShift Yönetimi | 2 |
| M11 | Yöneticiler için İleri Linux | 2 |
| M12 | Altyapı Ağı | 2 |
| M13 | Depolama Temelleri | 2 |
| M14 | İleri OpenShift Ağı | 2 |
| M15 | Kalıcı Depolama | 2 |
| M16 | Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum | 2 |
| M17 | Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum | 2 |
| M18 | Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node | 2 |
| M19 | Cluster Yaşam Döngüsü | 2 |
| M20 | KVM, QEMU ve Libvirt | 3 |
| M21 | KubeVirt Mimarisi | 3 |
| M22 | OpenShift Virtualization Kurulumu | 3 |
| M23 | Sanal Makine Yaşam Döngüsü | 3 |
| M24 | İleri VM Ağı | 3 |
| M25 | VM Yüksek Erişilebilirliği ve Performansı | 3 |
| M26 | Migration Toolkit for Virtualization | 3 |
| M27 | Altyapı Otomasyonu: Terraform ve Ansible | 3 |
| M28 | CI/CD: OpenShift Pipelines ve Tekton | 3 |
| M29 | GitOps: OpenShift GitOps ve Argo CD | 3 |
| M30 | Internal Developer Platform | 3 |
| M31 | Identity Provider ve SSO | 3 |
| M32 | Autoscaling ve Kapasite Yönetimi | 4 |
| M33 | Platform Güvenliği | 4 |
| M34 | Observability ve SRE | 4 |
| M35 | Backup ve Disaster Recovery | 4 |
| M36 | İleri Sorun Giderme | 4 |
| M37 | Final Capstone Projesi | 4 |
| M38 | Hosted Control Planes | 3 |
| M39 | Çoklu Cluster Yönetimi: multicluster engine ve RHACM | 4 |
| M40 | Uygulama Platformu Hizmetleri: Service Mesh ve Serverless | 3 |
| M41 | Performans Mühendisliği ve Düşük Gecikme | 4 |
| M42 | Edge ve Tek Node Yaşam Döngüsü | 4 |
| M43 | Tedarik Zinciri ve Çalışma Zamanı Güvenliği: RHACS ve Quay | 4 |
| M44 | Özel İş Yükleri | 4 |
| M45 | Machine Config Operator ve RHCOS Yönetimi | 2 |

Planlanan ek içerik: 30 sanal makine labı (`VM-01`–`VM-30`), seviye sonu capstone projeleri ve 53 sorun giderme runbook'u.

## Her modülde neler var?

- **Ders notu** — eğitmen olmadan tek başına okunabilen Türkçe konu anlatımı
- **Lablar** — adım adım, her komutu açıklanmış uygulamalar; doğrulama ve temizlik adımlarıyla
- **Challenge** — rehbersiz ek görevler
- **Quiz** ve **cheat sheet** — değerlendirme ve tek sayfalık komut özeti
- **Eğitmen notları** — zaman planı, demo senaryosu, sık yapılan hatalar

## İlkeler

- **Önce yerel ve ücretsiz:** Ücretsiz ve yerel ortamlarla başlanır; bulut yalnızca gerektiğinde ve maliyet kontrolüyle kullanılır.
- **Önce elle, sonra otomasyon:** Her işlem otomasyondan önce elle öğretilir.
- **Önce tek node, gerektiğinde ölçek:** Çok node'lu ve yüksek erişilebilir senaryolar ayrı ortam profilleriyle ele alınır.
- **Doğrulanmış bilgi:** Sürümler, gereksinimler ve destek durumları resmî dokümantasyondan doğrulanır ve doğrulama tarihiyle kaydedilir.

## Lisans

Lisans henüz belirlenmedi. Karar verilene kadar tüm hakları saklıdır.
