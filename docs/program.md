# Kurs Programı

Bu sayfa, kursun tüm modüllerini öğretim sırasıyla gösterir: her modülün ne öğrettiğini, tahmini süresini, ön koşulunu ve hangi lab ortamını gerektirdiğini buradan görebilirsiniz.

## İçindekiler

- [Programı nasıl okumalısınız?](#programı-nasıl-okumalısınız)
- [Nasıl ilerlenir?](#nasıl-ilerlenir)
- [Lab ortamları](#lab-ortamları)
- [Seviye 0 — Ön Hazırlık](#seviye-0--ön-hazırlık)
- [Seviye 1 — Başlangıç](#seviye-1--başlangıç)
- [Seviye 2 — Orta / Yönetici](#seviye-2--orta--yönetici)
- [Seviye 3 — İleri](#seviye-3--i̇leri)
- [Seviye 4 — Uzman](#seviye-4--uzman)
- [Bitirme projeleri](#bitirme-projeleri)
- [Konu hatları](#konu-hatları)

## Programı nasıl okumalısınız?

- **Modül kimlikleri sabittir, öğretim sırası farklıdır.** Bir modülün kimliği (`M14` gibi) hiç değişmez; ancak modüller her zaman numara sırasıyla işlenmez. Örneğin Seviye 2'de `M16`–`M18` (kurulum) ve `M45`, `M14` ile `M15`'ten önce gelir. Aşağıdaki tablolarda **"Sıra"** sütununu izleyin.
- **Süreler tahmindir.** "Teori + lab" saatleri planlama tahminidir; lablar gerçek ortamda çalıştırıldıkça ölçülen değerlerle güncellenir.
- **Durum:** "Yayımlandı" modülün ders notu ve lablarının repoda bulunduğunu gösterir. "Hazırlanıyor" modülün planlandığını, içeriğinin henüz eklenmediğini gösterir. Her labın doğrulama durumu lab dosyasının başında ayrıca yazar.
- **Hedef sürümler:** OpenShift Container Platform 4.22 ve 5.0 birlikte anlatılır; iki sürümün ayrıştığı yerler modüllerde ayrı kutularla gösterilir. Doğrulanmış sürüm numaraları `versions.yaml` dosyasındadır.

> **Not:** Hazırlanmakta olan modüllerin kapsamı, resmî dokümantasyonla yapılan doğrulamalara göre değişebilir. Değişiklikler bu sayfaya işlenir.

## Nasıl ilerlenir?

1. **Hazırlığı tamamlayın.** [Buradan Başlayın](../START_HERE.md) sayfasındaki kontrol listesini bitirin; liste `M00` modülündeki lablarla yapılır.
2. **Seviyenizi belirleyin.** Linux, container ve Kubernetes deneyiminiz yoksa Seviye 0'dan başlayın. Deneyiminiz varsa Seviye 0'ı seviye tespit sınavıyla (hazırlanıyor) geçebilirsiniz; emin değilseniz atlamayın.
3. **Seviye içinde sırayı izleyin.** Her modülün ön koşulu tabloda yazar. Ön koşulu tamamlamadan sonraki modüle geçmeyin; lablar önceki modülde kurduğunuz ortamı ve bilgiyi kullanır.
4. **Her modülde aynı akışı uygulayın:** ders notunu okuyun → eğitmen demosunu izleyin veya demo adımlarını kendiniz uygulayın → rehberli labları yapın → challenge labını rehbersiz çözün → quiz ile kendinizi ölçün → mini projeyi tamamlayın.
5. **Seviyeyi bitirme projesiyle kapatın.** Her seviyenin sonunda o seviyedeki modülleri birleştiren bir bitirme projesi (`CAP-NN`) vardır.
6. **Seviye 3'te iki kol vardır.** Sanallaştırma kolu ile platform mühendisliği kolu birbirinden bağımsızdır. Sınıf eğitiminde art arda işlenir; kendi kendinize çalışıyorsanız ilgi alanınıza göre birinden başlayabilirsiniz. Seviye 3 bitirme projesi iki kolu da gerektirir.
7. **Ortamınızı her çalışma sonunda durdurun.** Bulut üzerinde çalışan her labın sonunda "ortamı durdurun" adımı vardır. Bu adımı atlamayın.

> **Uyarı:** Seviye 0 ve Seviye 1 ücretsiz bir yolla tamamlanabilir. Seviye 2 ve sonrasındaki bazı lablar ücretli bulut kaynağı veya fiziksel donanım gerektirir. Bu lablar başlıklarında açıkça işaretlenir ve ortamı olmayanlar için eğitmen demosu ile kayıtlı çıktı yolu sunulur. Maliyet doğuran hiçbir adımı, ne oluşturduğunu ve nasıl sileceğinizi anlamadan çalıştırmayın.

## Lab ortamları

Tablolardaki "Ortam" sütunu aşağıdaki adları kullanır. Ortamların kurulum kılavuzları `environments/` dizinindedir (bir kısmı hazırlanıyor).

| Ad | Ortam | Kısaca |
|---|---|---|
| Bilgisayarınız | Kendi bilgisayarınız | Terminal, Git, Podman ve yerel Kubernetes (`kind`) |
| Linux makinesi | RHEL 10 çalışan bir makine | Bulutta sanal makine, yerel sanal makine veya WSL2 |
| Sandbox | `ENV-00` Red Hat Developer Sandbox | Ücretsiz, paylaşımlı OpenShift; yönetici yetkisi yoktur |
| OpenShift Local | `ENV-01` | Tek node'lu, yönetici yetkili OpenShift; bulut sanal makinesinde veya güçlü bir bilgisayarda |
| 3 sunucu (KVM) | `ENV-03` | Üç Linux sunucusu: KVM/libvirt, NFS, sunucular arası ağ |
| 3 sunucu (KubeVirt) | `ENV-02` | Aynı üç sunucuda Kubernetes ve topluluk sürümü KubeVirt |
| SNO | `ENV-04` | Sıfırdan kurduğunuz tek node'lu OpenShift |
| Çok node'lu cluster | `ENV-07` / `ENV-08` | Üç node'lu compact cluster veya fiziksel sunucularda cluster |
| AWS | `ENV-10` | AWS üzerinde kısa ömürlü OpenShift cluster'ı |

> **Not:** Sanal makine içinde sanallaştırma (nested virtualization) kullanan ortamlar öğrenme amaçlıdır; üretici tarafından desteklenen yapılandırmalar değildir. Bu ortamlarda yapılan her labda "üretimde desteklenen karşılığı" ayrıca açıklanır.

## Seviye 0 — Ön Hazırlık

Linux, ağ, container ve Kubernetes temelleri. Tahmini toplam: 13,5 saat teori + 16,5 saat lab.

| Sıra | Modül | Ne öğrenirsiniz? | Süre (teori + lab) | Ön koşul | Ortam | Durum |
|---|---|---|---|---|---|---|
| 1 | [M00 — Kursa Giriş ve Çalışma Ortamının Hazırlanması](../modules/M00-course-intro-setup/README.md) | Kursun yapısı; terminal, editör, Git ve GitHub; Red Hat hesabı; bilgisayarınızın uygunluk kontrolü | 1,5 + 1,5 | — | Bilgisayarınız | Yayımlandı |
| 2 | [M01 — Linux Temelleri](../modules/M01-linux-fundamentals/README.md) | Dosya sistemi, izinler, kullanıcılar, süreçler, paketler, servisler, SSH, log okuma | 3 + 4 | M00 | Linux makinesi | Yayımlandı |
| 3 | [M02 — Ağ Temelleri](../modules/M02-networking-fundamentals/README.md) | IP ve alt ağlar, yönlendirme, DNS, portlar, HTTP ve TLS; `ip`, `ss`, `dig`, `curl` | 2 + 2 | M01 | Linux makinesi | Yayımlandı |
| 4 | [M03 — Container Temelleri: Podman](../modules/M03-container-fundamentals-podman/README.md) | Image, registry, container çalıştırma, `Containerfile`, rootless çalışma, Pod kavramına geçiş | 3 + 4 | M01, M02 | Bilgisayarınız veya Linux makinesi | Yayımlandı |
| 5 | [M04 — Kubernetes Temel Kavramları](../modules/M04-kubernetes-fundamentals/README.md) | Pod, Deployment, Service, ConfigMap, Secret, probe, istek ve limit, Job, PVC; `kubectl` | 4 + 5 | M03 | Bilgisayarınız (`kind`) | Yayımlandı |
| — | CAP-00 — Seviye 0 bitirme projesi | Küçük bir web uygulamasını paketleyip Kubernetes'te çalıştırma | yaklaşık 3 | M03, M04 | Bilgisayarınız | Hazırlanıyor |

## Seviye 1 — Başlangıç

OpenShift'e geliştirici gözüyle giriş. Tahmini toplam: 10 saat teori + 12 saat lab.

| Sıra | Modül | Ne öğrenirsiniz? | Süre (teori + lab) | Ön koşul | Ortam | Durum |
|---|---|---|---|---|---|---|
| 1 | [M05 — Red Hat Ekosistemi ve OpenShift'e Giriş](../modules/M05-redhat-ecosystem-openshift-intro/README.md) | Red Hat ürün ailesi, abonelikler, sürüm yaşam döngüsü, Kubernetes ile OpenShift farkı | 2 + 1 | M00 (M04 önerilir) | Sandbox | Yayımlandı |
| 2 | M06 — OpenShift ile İlk Adımlar: Web Console, `oc` ve Projeler | Web console, `oc` kurulumu ve giriş, projeler, kaynakları inceleme, proje rolleri ve yetki sınırları | 2 + 3 | M04, M05 | Sandbox ve OpenShift Local | Hazırlanıyor |
| 3 | M07 — Uygulama Dağıtımı: Deployment, Service, Route ve Build | Image'dan ve Git'ten dağıtım; Pod → Service → Route istek yolu; Route TLS türleri; rollout, rollback, dağıtım stratejileri | 3 + 4 | M06 | Sandbox ve OpenShift Local | Hazırlanıyor |
| 4 | M08 — Uygulama Yapılandırması, Kalıcı Veri ve Temel Sorun Giderme | ConfigMap ve Secret, PVC, probe'lar, istek ve limitler, HPA'ya giriş, Helm ve Kustomize'a giriş; Pending, CrashLoopBackOff, ImagePullBackOff teşhisi | 3 + 4 | M07 | Sandbox ve OpenShift Local | Hazırlanıyor |
| — | CAP-01 — Seviye 1 bitirme projesi | Ön yüz + API + veritabanından oluşan uygulamayı OpenShift'e dağıtma ve yayımlama | yaklaşık 4 | M07, M08 | Sandbox veya OpenShift Local | Hazırlanıyor |

## Seviye 2 — Orta / Yönetici

OpenShift mimarisi, yönetimi, altyapı temelleri, kurulum, ağ, depolama ve cluster yaşam döngüsü. Tahmini toplam: 47 saat teori + 70 saat lab.

| Sıra | Modül | Ne öğrenirsiniz? | Süre (teori + lab) | Ön koşul | Ortam | Durum |
|---|---|---|---|---|---|---|
| 1 | M09 — OpenShift Mimarisi | Control plane bileşenleri, etcd, CRI-O, RHCOS, cluster operator'ları; bir isteğin cluster içindeki yolu | 3 + 2 | M04, M08 | OpenShift Local | Hazırlanıyor |
| 2 | M10 — OpenShift Yönetimi | **A bloğu:** yönetici gözüyle `oc`, RBAC ve en az yetki, ServiceAccount, SCC, kota ve limitler, self-servis proje şablonu, Pod yerleşimi. **B bloğu:** Operator'lar (OLM ve OLM v1), Kustomize/Helm/Template, dahili registry, konsol yapılandırması, izleme temelleri, tanılama verisi toplamaya giriş | 6 + 9 | M09 | OpenShift Local (bir kısmı Sandbox) | Hazırlanıyor |
| 3 | M11 — Yöneticiler için İleri Linux | systemd, SELinux, firewalld, LVM ve XFS, çekirdek modülleri, cgroup ve namespace'ler, sistem sorun giderme | 3 + 4 | M01, M02 | 3 sunucu (KVM) | Hazırlanıyor |
| 4 | M12 — Altyapı Ağı | Sunucular arası overlay ağ, VLAN ve bonding, DNS/DHCP/NTP servisleri, HAProxy ile yük dengeleme, VIP, MTU | 3 + 3 | M02, M11 | 3 sunucu (KVM) | Hazırlanıyor |
| 5 | M13 — Depolama Temelleri | Block, file ve object depolama; NFS, iSCSI, LVM, RAID; performans ölçümü; Ceph mimarisi | 3 + 3 | M11 | 3 sunucu (KVM) | Hazırlanıyor |
| 6 | M16 — Kurulum Mimarisi, Yöntemleri ve Yerel Kurulum | Kurulum yöntemlerinin karşılaştırması (IPI, UPI, Agent-based, Assisted, SNO, compact, Hosted Control Planes, disconnected); OpenShift Local'ın derinlemesine kurulumu | 4 + 5,5 | M04, M05 (M09 önerilir) | OpenShift Local | Hazırlanıyor |
| 7 | M17 — Bulut Altyapısı Sağlama ve AWS Üzerinde Kurulum | Bulut hesabı düzeni, kimlik, ağ, kota ve maliyet; AWS üzerinde IPI kurulumu, doğrulama ve imha; yönetilen OpenShift hizmetleriyle karşılaştırma | 5 + 8 | M16, M02 | AWS | Hazırlanıyor |
| 8 | M18 — Sıfırdan Cluster Kurulumu: Bare Metal ve Çok Node | Kurulum planı; yardımcı sunucuda DNS, NTP, HTTP, HAProxy; Agent-based Installer ile SNO ve yüksek erişilebilir cluster; Assisted Installer; kurulum teşhisi | 5 + 11 (isteğe bağlı +7) | M16, M01, M02 (M12 önerilir) | Linux makinesi, SNO, çok node'lu cluster | Hazırlanıyor |
| 9 | M45 — Machine Config Operator ve RHCOS Yönetimi | Node yapılandırmasının MachineConfig ile yönetimi, MachineConfigPool, kesintiyi azaltan politikalar, RHCOS sürüm geçişi | 3 + 4 | M09, M18 | SNO, çok node'lu cluster | Hazırlanıyor |
| 10 | M14 — İleri OpenShift Ağı | OVN-Kubernetes, NetworkPolicy ile mikro segmentasyon, iç TLS, Ingress Controller, MetalLB, Multus, EgressIP, Gateway API, katmanlı ağ sorun giderme | 5 + 8 | M10, M12, M18 | OpenShift Local, SNO | Hazırlanıyor |
| 11 | M15 — Kalıcı Depolama | StorageClass ve CSI, LVMS, RWO ve RWX, genişletme, snapshot, klon, StatefulSet; snapshot ile yedeğin farkı | 3 + 5 | M10, M13, M18 | OpenShift Local, çok node'lu cluster | Hazırlanıyor |
| 12 | M19 — Cluster Yaşam Döngüsü | Güncelleme kanalları ve güncelleme adımları, node işlemleri, sertifikalar ve CSR, etcd yedeği, cluster'ı kapatma ve başlatma, Machine API | 4 + 7 | M18, M45, M10 | SNO, çok node'lu cluster, AWS | Hazırlanıyor |
| — | CAP-02 — Seviye 2 bitirme projesi | Bir cluster'ı sıfırdan kurma, kiracılar için hazırlama ve işletmeye devretme | belirlenecek | Seviye 2 modülleri | SNO veya çok node'lu cluster | Hazırlanıyor |

## Seviye 3 — İleri

İki bağımsız kol: sanallaştırma ve platform mühendisliği. Tahmini toplam: 43 saat teori + 79 saat lab.

### Sanallaştırma kolu

| Sıra | Modül | Ne öğrenirsiniz? | Süre (teori + lab) | Ön koşul | Ortam | Durum |
|---|---|---|---|---|---|---|
| 1 | M20 — KVM, QEMU ve Libvirt | Hypervisor mimarisi, `virt-install` ve `virsh`, diskler ve snapshot, paylaşımlı depolama, sunucular arası canlı taşıma | 4 + 8 | M11, M12, M13 | 3 sunucu (KVM) | Hazırlanıyor |
| 2 | M21 — KubeVirt Mimarisi | Kubernetes üzerinde sanal makine: KubeVirt bileşenleri, `VirtualMachine`, `virtctl`, image içe aktarma, ilk live migration | 3 + 6 | M20, M09 | Sandbox, 3 sunucu (KubeVirt) | Hazırlanıyor |
| 3 | M22 — OpenShift Virtualization Kurulumu | Destek matrisi, Operator kurulumu, `HyperConverged` yapılandırması, kurulum sonrası sağlık kontrolleri | 2 + 3 | M21, M10, M15 | OpenShift Local, çok node'lu cluster | Hazırlanıyor |
| 4 | M23 — Sanal Makine Yaşam Döngüsü | Linux sanal makineleri, cloud-init, instance type, boot source, disk işlemleri, klon, snapshot, konsol ve SSH | 4 + 8 | M22 | 3 sunucu (KubeVirt), çok node'lu cluster, Sandbox | Hazırlanıyor |
| 5 | M24 — İleri VM Ağı | İkincil ağlar, bridge, NMState, sanal makine Service'leri, sanal makine ile container iletişimi, ağ güvenliği | 3 + 5 | M23, M14 | 3 sunucu (KubeVirt), çok node'lu cluster | Hazırlanıyor |
| 6 | M25 — VM Yüksek Erişilebilirliği ve Performansı | Live migration, node bakımı, node arızasından kurtarma, performans ölçümü | 3 + 5 | M23, M19 | 3 sunucu (KubeVirt), çok node'lu cluster | Hazırlanıyor |
| 7 | M26 — Migration Toolkit for Virtualization | Göç planı, ağ ve depolama eşleme, cold ve warm migration, geçiş doğrulaması | 2 + 4 | M23, M24 | Çok node'lu cluster, 3 sunucu (KVM) | Hazırlanıyor |
| 8 | M38 — Hosted Control Planes | Control plane'in Pod olarak barındırıldığı cluster modeli; hosted cluster oluşturma, ölçekleme, güncelleme | 3 + 4 | M18, M19, M22 | Çok node'lu cluster veya AWS | Hazırlanıyor |

### Platform mühendisliği kolu

| Sıra | Modül | Ne öğrenirsiniz? | Süre (teori + lab) | Ön koşul | Ortam | Durum |
|---|---|---|---|---|---|---|
| 1 | M27 — Altyapı Otomasyonu: Terraform ve Ansible | Daha önce elle yaptığınız kurulumların koda dökülmesi; yapılandırma kayması; temizlik | 3 + 6 | M17, M18, M20 | 3 sunucu | Hazırlanıyor |
| 2 | M28 — CI/CD: OpenShift Pipelines ve Tekton | Checkout → build → test → image → dağıtım hattının Tekton ile kurulması; tarama, SBOM, imzalama; Jenkins ile karşılaştırma | 3 + 7 | M07, M10 | OpenShift Local | Hazırlanıyor |
| 3 | M31 — Identity Provider ve SSO | OAuth ve OIDC, Keycloak, LDAP ve grup senkronizasyonu, token yaşam döngüsü, acil durum (break-glass) erişimi | 3 + 5 | M10 | OpenShift Local | Hazırlanıyor |
| 4 | M29 — GitOps: OpenShift GitOps ve Argo CD | Git'in tek doğruluk kaynağı olması; Application ve ApplicationSet; otomatik senkronizasyon, kayma tespiti, geri alma | 3 + 6 | M10, M28, M31 | OpenShift Local | Hazırlanıyor |
| 5 | M30 — Internal Developer Platform | Geliştirici portalı, self-servis şablonlar (golden path), katalog ve teknik dokümantasyon | 3 + 6 | M29, M31 | OpenShift Local veya çok node'lu cluster | Hazırlanıyor |
| 6 | M40 — Uygulama Platformu Hizmetleri: Service Mesh ve Serverless | Servisler arası trafik yönetimi ve mTLS; Knative ile istek ve olay güdümlü iş yükleri | 4 + 6 | M14, M28, M29 | OpenShift Local | Hazırlanıyor |
| — | CAP-03 — Seviye 3 bitirme projesi | Sanal makine ve container iş yüklerinin GitOps, CI/CD, portal ve SSO ile yönetildiği platform | belirlenecek | İki kol | OpenShift Local ve çok node'lu cluster | Hazırlanıyor |

## Seviye 4 — Uzman

SRE, güvenlik, felaket kurtarma, çoklu cluster ve ileri sorun giderme. Tahmini toplam: 37 saat teori + 84 saat lab (final projesi dahil).

| Sıra | Modül | Ne öğrenirsiniz? | Süre (teori + lab) | Ön koşul | Ortam | Durum |
|---|---|---|---|---|---|---|
| 1 | M34 — Observability ve SRE, A bloğu | Yerleşik izleme yığını, PromQL, kullanıcı iş yükü izleme, alarm yönlendirme, SLI/SLO ve burn-rate alarmları | 2 + 3 | M10, M19 | OpenShift Local | Hazırlanıyor |
| 2 | M32 — Autoscaling ve Kapasite Yönetimi | HPA, VPA, olay güdümlü ölçekleme, node ölçekleme, yük testi, kapasite ve maliyet planı | 3 + 5 | M34 (A), M19, M45 | OpenShift Local, AWS | Hazırlanıyor |
| 3 | M33 — Platform Güvenliği | **A bloğu:** kiracı izolasyonu (RBAC, SCC, security context, NetworkPolicy), etcd şifreleme, sertifika yönetimi, denetim logları. **B bloğu:** uyumluluk taraması, sır yönetimi, image imzası doğrulama | 5 + 8 | M10, M14, M31, M28 | OpenShift Local, çok node'lu cluster | Hazırlanıyor |
| 4 | M43 — Tedarik Zinciri ve Çalışma Zamanı Güvenliği: RHACS ve Quay | Image ve çalışma zamanı güvenlik politikaları, CI hattına güvenlik denetimi, kurumsal registry | 3 + 5 | M28, M33 | OpenShift Local veya çok node'lu cluster | Hazırlanıyor |
| 5 | M34 — Observability ve SRE, B bloğu | Red Hat OpenShift Logging ve LokiStack, log iletme, dağıtık izleme (tracing), ağ gözlemlenebilirliği | 3 + 5 | M34 (A), M15 | OpenShift Local, çok node'lu cluster | Hazırlanıyor |
| 6 | M35 — Backup ve Disaster Recovery | **A bloğu:** etcd yedeği ve geri yükleme, control plane kurtarma. **B bloğu:** OADP ile uygulama ve sanal makine yedeği, zamanlanmış yedek, geri yükleme tatbikatı, RPO ve RTO ölçümü | 5 + 12 | M19, M15 (M23 önerilir) | Çok node'lu cluster, SNO | Hazırlanıyor |
| 7 | M39 — Çoklu Cluster Yönetimi: multicluster engine ve RHACM | Geliştirme, test, üretim ve felaket kurtarma cluster'larının tek noktadan yönetimi; politika; çok cluster'lı dağıtım | 3 + 5 | M18, M29, M33 | Çok node'lu cluster veya AWS | Hazırlanıyor |
| 8 | M42 — Edge ve Tek Node Yaşam Döngüsü | Uç (edge) topolojileri, GitOps ile sıfır dokunuşlu kurulum, image tabanlı kurulum ve güncelleme | 3 + 3 | M18, M29, M39 | SNO | Hazırlanıyor |
| 9 | M41 — Performans Mühendisliği ve Düşük Gecikme | CPU ve NUMA yönetimi, performans profilleri, etcd performansı, ölçüm yöntemleri | 3 + 4 | M32, M45, M25 | SNO, çok node'lu cluster | Hazırlanıyor |
| 10 | M44 — Özel İş Yükleri | Windows container'ları, sandboxed container'lar, donanım hızlandırıcılar, toplu iş kuyrukları | 3 + 2 | M32, M19 | Ağırlıklı olarak kavram ve plan | Hazırlanıyor |
| 11 | M36 — İleri Sorun Giderme | Platform düzeyinde arıza senaryoları, tanılama verisi toplama, runbook'lar, olay sonrası inceleme (postmortem) | 2 + 8 | Seviye 2–4 modülleri | Birden çok ortam | Hazırlanıyor |
| 12 | M37 — Final Capstone Projesi (CAP-04) | Müşteri tarzı bir platformun sıfırdan kurulması, güvenceye alınması, izlenmesi, yedeklenmesi ve devredilmesi | 2 + 24 | Tüm modüller | Çok node'lu cluster | Hazırlanıyor |

## Bitirme projeleri

| Proje | Ne zaman? | Ne yaparsınız? |
|---|---|---|
| CAP-00 | Seviye 0 sonunda (M04'ten sonra) | Bir web uygulamasını `Containerfile` ile paketler, registry'ye gönderir ve Kubernetes manifest'leriyle çalıştırırsınız. |
| CAP-01 | Seviye 1 sonunda (M08'den sonra) | Çok bileşenli bir uygulamayı OpenShift'e dağıtır, yapılandırır ve Route ile yayımlarsınız. |
| CAP-02 | Seviye 2 sonunda (M19'dan sonra) | Bir cluster'ı sıfırdan kurar, kiracılar için hazırlar ve işletme devrini belgelersiniz. |
| CAP-03 | Seviye 3 sonunda | Sanal makine ve container iş yüklerini GitOps, CI/CD, geliştirici portalı ve SSO ile yönetirsiniz. |
| CAP-04 | Seviye 4 sonunda (M37) | Tam bir platformu kurar, felaket kurtarma tatbikatı yapar ve devir paketini sunarsınız. |

## Konu hatları

Bazı konular tek bir modülde bitmez; seviyeler boyunca derinleşir. Bir konuyu baştan sona izlemek isterseniz aşağıdaki sırayı kullanabilirsiniz.

| Konu | Modül sırası |
|---|---|
| `oc` komut satırı | M06 → M08 → M10 → M19 → M36 |
| Ağ | M02 → M07 → M12 → M14 → M24 → M40 |
| Depolama ve yedekleme | M04 → M08 → M13 → M15 → M19 → M35 |
| Güvenlik ve erişim kontrolü | M06 → M10 → M14 → M31 → M33 → M43 |
| Sertifikalar | M02 → M07 → M14 → M19 → M33 → M35 |
| Registry ve image | M03 → M07 → M10 → M18 → M33 → M43 |
| CI/CD ve GitOps | M07 → M10 → M28 → M29 → M30 |
| İzleme ve loglama | M08 → M10 → M34 (A) → M34 (B) → M36 |
| Kurulum ve yaşam döngüsü | M16 → M17 → M18 → M45 → M19 → M38 → M42 |
| Yüksek erişilebilirlik ve çoklu cluster | M16 → M18 → M25 → M35 → M39 |
| Sorun giderme | M01 → M08 → M14 → M18 → M19 → M36 |
