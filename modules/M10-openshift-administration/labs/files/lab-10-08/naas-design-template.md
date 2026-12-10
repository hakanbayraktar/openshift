# Namespace-as-a-Service v1 — Tasarım Belgesi (Team B)

Bu şablon LAB-10-08'in teslim belgesidir. Kopyalayın (`~/m10/lab-10-08/naas-design.md`) ve her bölümü kendi kurduğunuz düzene göre doldurun. Komut çıktılarını kendi çalıştırmanızdan alın; token, parola, kubeconfig içeriği yazmayın.

## 1. Kapsam

- Ekip: Team B
- Projeler: `m10-b-dev`, `m10-b-prod`
- Ortam: `ENV-01` (OpenShift Local sürümü: ……)
- Tarih:

## 2. Personalar ve gruplar

| Persona | Grup | Üyeler | Not |
|---|---|---|---|
| Geliştirici | `team-b-dev` | | |
| Operatör | `team-b-ops` | | |
| Denetçi | `auditors` | | |
| CI otomasyonu | ServiceAccount `ci-deployer` (`m10-b-prod`) | — | |

## 3. Yetki matrisi (persona × kaynak × fiil)

Her hücreye `evet` / `hayır` yazın; son sütuna kanıt komutunu koyun.

| # | Persona | Fiil | Kaynak | Proje | Beklenen | Kanıt (`oc auth can-i …`) | Sonuç |
|---|---|---|---|---|---|---|---|
| 1 | | | | | | | |
| 2 | | | | | | | |
| 3 | | | | | | | |
| 4 | | | | | | | |
| 5 | | | | | | | |
| 6 | | | | | | | |
| 7 | | | | | | | |
| 8 | | | | | | | |
| 9 | | | | | | | |
| 10 | | | | | | | |
| 11 | | | | | | | |
| 12 | | | | | | | |

## 4. Sınırlar

| Sınır | Değer | Nesne | Neden bu değer? |
|---|---|---|---|
| Proje kotası (Pod, CPU, bellek) | | | |
| LimitRange varsayılanları / üst sınır | | | |
| Ekip toplam kotası | | `ClusterResourceQuota` | |
| Ağ | | NetworkPolicy seti | |

## 5. Onboarding / offboarding

1. Yeni bir geliştirici ekibe nasıl eklenir? (komutlar)
2. Ekipten ayrılan bir kullanıcı nasıl çıkarılır? (grup, `User`, `Identity`, token)
3. Yeni bir ekip (Team C) için hangi adımlar tekrarlanır?

## 6. Bilinen açıklar ve bilinçli istisnalar

Bu bölüm zorunludur. Örnek başlıklar:

- Şablonun proje isteyen kullanıcıya verdiği `admin` rol bağlaması (kişiye doğrudan rol bağlaması).
- HTPasswd yerine kurumsal kimlik sağlayıcı ve IdP'den gelen gruplar (M31).
- NetworkPolicy yalnızca giriş (ingress) yönünü sınırlıyor; çıkış (egress) yok (M14).
- Pod Security Admission / SCC sıkılaştırması (M33-A).
- …

## 7. Kabul kontrolü çıktısı

LAB-10-08 "Sonuç Doğrulaması" tablosunun sizin ortamınızdaki sonucunu buraya koyun (PASS/FAIL ve kısa not).
