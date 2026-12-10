# M09 — VM Provası Kanıt Dizini

Bu dizin, M09 lablarının kursun GCP lab VM'inde (ENV-01, OpenShift Local) yapılan provasının kanıtlarını listeler. Bütün lablar `DOCUMENTED` durumundadır; prova sonucu her labın "Doğrulama Durumu" tablosundaki "Prova" satırında da yazar.

| Alan | Değer |
|---|---|
| Tarih | 2026-12-10 |
| Ortam | GCP Compute Engine VM, RHEL 10.3, OpenShift Local (ENV-01 düzeni, [`gcp-vm-install.md`](../../../environments/ENV-01-openshift-local/gcp-vm-install.md)); tek node `crc`, cluster izleme açık |
| Sürümler | OpenShift Local (CRC) 2.65.0, OpenShift 5.0.0 (Kubernetes v1.36.5), RHCOS 10.2.20261027-0, CRI-O 1.36.6, etcd 3.6.13, `oc` 5.0.0 |
| Kullanıcı | `kubeadmin` gerektiren lablar (LAB-09-01, 03, 04; LAB-09-05 kurulum ve sıfırlama) OpenShift Local'ın `crc-admin` context'iyle, geliştirici adımları (LAB-09-02 Bölüm A–B, LAB-09-05 teşhis) `crc-developer` context'iyle çalıştırıldı; ikisi de `oc login -u …` ile aynı kimliktir. Parola ve token hiçbir yerde yazdırılmadı |
| Paylaşılan küme | Prova sırasında aynı kümede iki başka modülün provası da sürüyordu. Bu provada yalnızca kendi projeleri (`m09-<kullanıcı>`, `m09-lab05-<kullanıcı>`) kullanıldı; cluster genelinde hiçbir ayar değiştirilmedi. Bu labların hiçbir adımı cluster genelinde değişiklik gerektirmedi |
| Maskeleme | Linux kullanıcı adı `kullaniciadi` olarak maskelendi (proje adlarında `m09-kullaniciadi`, `m09-lab05-kullaniciadi`). VM'in IP adresleri, GCP proje kimliği, kubeconfig, sertifika/anahtar içerikleri ve pull secret hiçbir yerde gösterilmedi (LAB-09-03 Adım 3'te pull secret dosyası yalnızca `-a` ile verildi, içeriği açılmadı; `oc adm inspect` dizinindeki sertifikalar açılmadı). Node üzerinde yalnızca okuma komutları çalıştırıldı. OpenShift Local'ın iç Pod/Service adresleri (`10.217.x.x`) ve node IP'si (`192.168.126.11`) her kurulumda aynı olduğu için olduğu gibi bırakıldı |

## Lablar

| Lab | Prova sonucu | Gerçek çıktıların yeri |
|---|---|---|
| LAB-09-01 — Control plane bileşen keşfi | geçti (ön kontrol, Adım 1–7, temizlik; Challenge 1–2). 3 üyeli etcd ve 4.22.14 prova edilmedi. **Gözlenenler:** `oc get co` 25 satır; kube-apiserver revizyonu 11 (scheduler 5, KCM 7, etcd 2); `installer-*` Pod'u kalmamış; 13 toplanmış API; `oc debug` etkin proje `default` olduğu için geçici namespace açmadı; ilk `oc debug` dahil Adım 3 ~28 sn | Lab metni; `labs/images/LAB-09-01-*.png`; challenge: `instructor/images/LAB-09-01-challenge.png` |
| LAB-09-02 — Bir isteğin yolculuğu | geçti (ENV-01; Bölüm A–C, Adım 11, temizlik; Challenge 1–2). ENV-00, Challenge 3 ve 4.22.14 prova edilmedi. **Farklı çıkan:** `-v=6` satırında `fieldValidation=Ignore` (metinde `Strict` yazıyordu); image önbellekte olduğu için `Pulling` olayı yok. `kubeadmin` ile `anyuid`, `developer` ile `restricted-v2` seçildiği gözlendi | Lab metni; `labs/images/LAB-09-02-*.png`; challenge ve SCC karşılaştırması: `instructor/images/LAB-09-02-*.png` |
| LAB-09-03 — ClusterVersion ve ClusterOperator | geçti (ön kontrol, Adım 1–7, temizlik; Challenge 1–2). Challenge 3 (Web Console) ve 4.22.14 prova edilmedi. **Farklı çıkan:** `Upgradeable=False` sebebi `ClusterVersionOverrides` (çözümde `ClusterVersionOverridesSet` yazıyordu); override'lı bileşen sayısı üç (metinde dört); `knownCapabilities`'te `ClusterAPI` ve `CompatibilityRequirements` yok; release image `quay.io/crcont/ocp-release`; `oc adm release info` pull secret'sız ~3 sn | Lab metni; `labs/images/LAB-09-03-*.png`; challenge: `instructor/images/LAB-09-03-challenge.png` |
| LAB-09-04 — Node'un içi | geçti (ön kontrol, Adım 1–6, Adım 1 notu, temizlik; Challenge 2–3). Challenge 1 ve 4.22.14 (RHCOS 9.8) prova edilmedi. **Farklı çıkan:** `os-release`'te `RHEL_VERSION` yok (komuta `VERSION_ID`, `OPENSHIFT_VERSION` eklendi); `rpm-ostree` aktif dağıtımı `*` ile gösteriyor; kök `rw` overlay (`ro` yok, `99-enable-transient-ro`); `runc` programı yok; kubelet birimi `disabled` ama `active`; çapasız `crictl` filtresi `console-operator`'ı da eşledi (komut çapalı filtreyle değişti); bundle MC listesinde `99_master-chronyd-mask` yok, `99-node-sizing-for-crc` var | Lab metni; `labs/images/LAB-09-04-*.png`; challenge: `instructor/images/LAB-09-04-*.png` |
| LAB-09-05 — Challenge: "Pod'umu kim değiştirdi?" | geçti (kurulum, dört bilet, düzeltmeler, ek gözlem, `check`, `reset`, `reset --yes`; ek challenge 1). Ek challenge 2 (düşünce sorusu) ve 4.22.14 prova edilmedi. Kurulumdan hemen sonra `check` `case-4-legacy`'yi bir an `READY` gösterdi (zamanlama); metne ~30 sn bekleme önerisi eklendi | Kurulum, doğrulama ve temizlik: lab metni ve `labs/images/LAB-09-05-*.png`. Vaka çıktıları bilerek öğrenci dosyasında değil: `instructor/challenge-solutions.md` ve `instructor/images/LAB-09-05-*.png` |

Ders betiği: `scripts/m09/pod-cases.sh` gerçek cluster'da ilk kez çalıştı: `setup` 7 PASS (~3 sn, image'lar önbellekteydi), `check` (`developer`) 3 PASS, `reset` (kuru çalıştırma) 2 PASS ve hiçbir şeyi silmedi, `reset --yes` 3 PASS ve projeyi sildi. `reset --yes` etkileşimli terminal ister; provada proje adı betiğe girdi olarak verildi, bu yüzden temizlik görüntüsünde yazılan ad istem satırına yerleştirildi. `scripts/m09/cluster-anatomy.sh` bu provada çalıştırılmadı.

Prova sırasında elde edilen gözlemler `instructor/field-notes.md` içinde "Prova gözlemi" notlarıyla işaretlidir.

> **Not:** Komut satırı çıktıları doğrudan lab metinlerine "Gerçek çıktı (OpenShift Local 5.0.0, crc-host, 2026-12-10)" başlığıyla işlendi. Terminal görüntüleri bu çıktılardan üretildi; kırmızı çerçeveli numaralar, görüntünün altındaki "Görüntüde neye bakmalısınız?" listesiyle eşleşir. Görüntülerde kısaltılan log satırları veya kaydırılan uzun satırlar görüntü başlığında işaretlidir; metinlerde kısaltılan yerler `…` ile gösterilmiştir.

## Prova sonrası

Provada açılan projeler (`m09-<kullanıcı>`, `m09-lab05-<kullanıcı>`) labların Temizlik adımlarıyla silindi ve `NotFound` ile doğrulandı. `oc debug node` Pod'larından ve `openshift-debug-*` namespace'lerinden iz kalmadı. Provada kullanılan geçici kubeconfig kopyaları VM'den silindi. LAB-09-03'ün `oc adm inspect` dizini labın temizlik adımıyla silindi; VM'deki `~/m09/lab-09-0N/` dizinlerinde yalnızca öğrenci not dosyaları kaldı. Cluster, VM ve OpenShift Local çalışır durumda bırakıldı.
